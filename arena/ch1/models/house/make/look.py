#!/usr/bin/env python3
"""look.py: pictures of finished models in a blink, without an engine: reads the FBX like the game does (tools/meshes.py) and the pictures of models.json.
look.py OUT.png Name[:yaw[:pitch]] ..  [--cols 4] [--size 400x340] [--pitch 14] [--zoom 1] [--noman] [--open .6] [--back] [--at x,y,z --dist 8] [--group "3 rich"] [--night]
--open = doors open by this share, --back = faces seen from behind are magenta, --at/--dist = close look at one point"""
import argparse, ctypes, json, math, os, subprocess, sys
import numpy as np
from PIL import Image, ImageDraw, ImageFont
from paths import HERE, OUT, WORK
sys.path.insert(0, os.path.join(OUT, '../../tools')); import meshes
SO = WORK + '/fast.so'
if not os.path.exists(SO) or os.path.getmtime(SO) < os.path.getmtime(HERE + '/fast.c'): subprocess.run(['gcc', '-O3', '-march=native', '-shared', '-fPIC', '-o', SO, HERE + '/fast.c', '-lm'], check=True)
lib = ctypes.CDLL(SO); V = lambda a: a.ctypes.data_as(ctypes.c_void_p); lin = lambda a: np.where(a <= .04045, a / 12.92, ((a + .055) / 1.055) ** 2.4); srgb = lambda a: np.where(a <= .0031308, a * 12.92, 1.055 * np.clip(a, 1e-9, None) ** (1 / 2.4) - .055)
T_, G_ = {}, {}
def tex(f, colour):
    if f not in T_:
        a = np.asarray(Image.open(f'{OUT}/{f}')); a = a[..., None] if a.ndim == 2 else a; a = a.astype(np.float32) / 255
        if colour: a = np.concatenate([lin(a[..., :3]), a[..., 3:]], -1).astype(np.float32)
        m = [a]
        while m[-1].shape[0] > 8: b = m[-1]; m.append((b[::2, ::2] + b[1::2, ::2] + b[::2, 1::2] + b[1::2, 1::2]) / 4)
        T_[f] = m
    return T_[f]
def sample(m, u, v, lv):
    """soft sampling with smaller copies of the picture. v counts from above"""
    lv = np.clip(lv, 0, len(m) - 1); o = np.zeros((len(u), m[0].shape[2]), np.float32)
    for l in range(int(lv.min()), int(lv.max()) + 1):
        k = np.nonzero(np.round(lv) == l)[0]
        if not len(k): continue
        b = m[l]; S = b.shape[0]; x = (u[k] % 1) * S - .5; y = (v[k] % 1) * S - .5; i, j = np.floor(x).astype(int), np.floor(y).astype(int); fx, fy = (x - i)[:, None], (y - j)[:, None]; o[k] = (b[j % S, i % S] * (1 - fx) + b[j % S, (i + 1) % S] * fx) * (1 - fy) + (b[(j + 1) % S, i % S] * (1 - fx) + b[(j + 1) % S, (i + 1) % S] * fx) * fy
    return o
def rot(axis, deg): a = np.array(axis, float) / np.linalg.norm(axis); t = math.radians(deg); K = np.array([[0, -a[2], a[1]], [a[2], 0, -a[0]], [-a[1], a[0], 0]]); return np.eye(3) + math.sin(t) * K + (1 - math.cos(t)) * K @ K
def cube(at, size):
    c = np.array([[x, y, z] for x in (-.5, .5) for y in (-.5, .5) for z in (-.5, .5)]) * size + np.array(at); f = [(0, 1, 3), (0, 3, 2), (4, 6, 7), (4, 7, 5), (0, 4, 5), (0, 5, 1), (2, 3, 7), (2, 7, 6), (0, 2, 6), (0, 6, 4), (1, 5, 7), (1, 7, 3)]; p = np.array([[c[i] for i in q] for q in f]); n = np.cross(p[:, 1] - p[:, 0], p[:, 2] - p[:, 0]); n /= np.linalg.norm(n, axis=1, keepdims=True); return p, np.repeat(n[:, None], 3, 1), np.zeros((12, 3, 2))
def man(x, z): return [(*cube((x + a, b, z), s), {'color': c}) for a, b, s, c in ((0, 3, (2, 2, 1), (70, 74, 80)), (-1.5, 3, (.98, 2, .98), (196, 158, 128)), (1.5, 3, (.98, 2, .98), (196, 158, 128)), (-.5, 1, (.98, 2, .98), (52, 54, 62)), (.5, 1, (.98, 2, .98), (52, 54, 62)), (0, 4.55, (1.1, 1.0, 1.1), (196, 158, 128)))]
def model(e, sets, open_=0):
    if e['file'] not in G_: G_[e['file']] = meshes.read_fbx(f"{OUT}/{e['file']}")
    out = []
    for q in G_[e['file']]:
        h = e['meshes'][q['name']]; p, n = q['pos'].copy(), q['nrm'].copy(); lo, hi = p.reshape(-1, 3).min(0), p.reshape(-1, 3).max(0); assert np.abs((lo + hi) / 2 - h['offset']).max() < .01 and np.abs(hi - lo - h['size']).max() < .01, (e['name'], q['name'], 'place or size is wrong')
        for k in e.get('hinges', []) if open_ else []:
            if q['name'] == k['mesh'] or q['name'] in k.get('with', []):
                if k['kind'] == 'slide': p = p + np.array(k['axis'], float) * k['open'][1] * open_
                elif k['kind'] == 'turn': R = rot(k['axis'], k['open'][1] * open_); p = (p - k['at']) @ R.T + k['at']; n = n @ R.T
        out.append((p, n, q['uv'], h))
    return out
def draw(parts, sets, W, H, yaw, pitch, zoom=1, at=None, dist=None, back=False, night=False, ground=0.0, frame=None, ss=2):
    w, h = W * ss, H * ss; P = np.concatenate([p for p, *_ in parts]); N = np.concatenate([n for _, n, *_ in parts]); U = np.concatenate([u for *_, u, _ in parts]).astype(np.float32); K = np.concatenate([np.full(len(p), i) for i, (p, *_) in enumerate(parts)]); hw = [x[3] for x in parts]; glass = np.array([(q.get('transparency') or 0) > .05 for q in hw])[K]
    y, p = math.radians(yaw), math.radians(pitch); d = np.array([math.sin(y) * math.cos(p), math.sin(p), math.cos(y) * math.cos(p)]); f = -d; r = np.cross(f, [0, 1, 0]); r /= np.linalg.norm(r); u = np.cross(r, f); tx = .31; ty = tx * h / w; pts = frame if frame is not None else P.reshape(-1, 3)
    if at is not None: c = np.array(at, float); D = dist
    else:
        c = (pts.min(0) + pts.max(0)) / 2
        for _ in range(4): q = pts - c; X, Y, Z = q @ r, q @ u, q @ f; D = max((np.abs(X) / tx - Z).max(), (np.abs(Y) / ty - Z).max()) * 1.05; sx, sy = X / (D + Z), Y / (D + Z); c = c + r * (sx.max() + sx.min()) / 2 * D + u * (sy.max() + sy.min()) / 2 * D
        D /= zoom
    e = c + d * D; g = 90.0; q = np.array([[-g, ground, -g], [-g, ground, g], [g, ground, g], [g, ground, -g]]) + np.array([c[0], 0, c[2]]); fl = 24; cells = [(i, j) for i in range(fl) for j in range(fl)]; gp = []
    for i, j in cells: a, b = q[0] + (q[2] - q[0]) * np.array([i / fl, 0, j / fl]), q[0] + (q[2] - q[0]) * np.array([(i + 1) / fl, 0, (j + 1) / fl]); A_, B_, C_, D_ = a, np.array([a[0], ground, b[2]]), b, np.array([b[0], ground, a[2]]); gp += [[A_, B_, C_], [A_, C_, D_]]
    gp = np.array(gp); P2 = np.concatenate([P, gp]); alph = sorted({s for q_ in hw for s in [q_.get('set')] if s and q_.get('alpha')}); AS = 1024; Apic = np.zeros((max(1, len(alph)), AS, AS), np.uint8)
    for i, s in enumerate(alph): Apic[i] = np.asarray(Image.open(f"{OUT}/{sets[s]['C']}"))[..., 3]
    al = np.array([alph.index(q_['set']) if q_.get('alpha') else -1 for q_ in hw] + [-1], np.int32)[np.concatenate([K, np.full(len(gp), len(hw))])]; U2 = np.ascontiguousarray(np.concatenate([U, np.zeros((len(gp), 3, 2), np.float32)]), np.float32)
    def cast(w_, h_, xy, iz, sel): id_ = np.full((h_, w_), -1, np.int32); b1, b2, zb = (np.zeros((h_, w_), np.float32) for _ in range(3)); xy, iz = np.ascontiguousarray(xy[sel], float), np.ascontiguousarray(iz[sel], float); a_, u_ = np.ascontiguousarray(al[sel]), np.ascontiguousarray(U2[sel]); lib.raster(w_, h_, len(xy), V(xy), V(iz), V(u_), V(a_), V(Apic), AS, V(id_), V(b1), V(b2), V(zb)); return id_, b1, b2, zb
    q = P2 - e; dz = q @ f; iz = np.where(dz > .05, 1 / np.maximum(dz, .05), -1); sc = w / 2 / tx; xy = np.stack([w / 2 + q @ r * iz * sc, h / 2 - q @ u * iz * sc], -1); gl2 = np.concatenate([glass, np.zeros(len(gp), bool)])
    # shadow picture from the lamp
    L = np.array([-.52, .80, .60]); L /= np.linalg.norm(L); lr = np.cross([0, 1, 0], L); lr /= np.linalg.norm(lr); lu = np.cross(L, lr); q3 = P2 - c; ext = float(np.abs((P.reshape(-1, 3) - c) @ np.stack([lr, lu], 1)).max()) * 1.05 + .2; SM = 1100; sxy = np.stack([SM / 2 + q3 @ lr / ext * SM / 2, SM / 2 - q3 @ lu / ext * SM / 2], -1); sz = (q3 @ L) + 500; sel = np.nonzero(~gl2)[0]; ns = sel[sel < len(P)]; _, _, _, smap = cast(SM, SM, sxy, sz, ns)
    L2 = np.array([.8, .35, .5]); L2 /= np.linalg.norm(L2); sky = np.array([.52, .60, .74]) * (.12 if night else 1); warm = np.array([1.0, .93, .82]) * (.35 if night else 1)
    def shade(sel_):
        id_, b1, b2, zb = cast(w, h, xy, iz, sel_); m = id_ >= 0; t = sel_[id_[m]]; q1, q2 = b1[m][:, None], b2[m][:, None]; q0 = 1 - q1 - q2; pos = P2[t, 0] * q0 + P2[t, 1] * q1 + P2[t, 2] * q2; isg = t >= len(P); tt = np.where(isg, 0, t); n = N[tt, 0] * q0 + N[tt, 1] * q1 + N[tt, 2] * q2; n[isg] = (0, 1, 0); uv = U[tt, 0] * q0 + U[tt, 1] * q1 + U[tt, 2] * q2; k = np.where(isg, -1, K[tt]); fn = np.cross(P2[t, 1] - P2[t, 0], P2[t, 2] - P2[t, 0]); vd = e - pos; dist_ = np.linalg.norm(vd, axis=1); vd /= dist_[:, None]; away = (fn * vd).sum(1) < 0; n /= np.maximum(np.linalg.norm(n, axis=1, keepdims=True), 1e-6)
        col = np.zeros((len(t), 3), np.float32) + lin(np.array([.44, .45, .47])); rough = np.full(len(t), .7, np.float32); emit = np.zeros(len(t), np.float32); alpha = np.ones(len(t), np.float32)
        for i, hh in enumerate(hw):
            s = np.nonzero(k == i)[0]
            if not len(s): continue
            c0 = hh.get('color')
            if hh.get('set'):
                S_ = sets[hh['set']]; ti = t[s]; E1, E2 = P[ti, 1] - P[ti, 0], P[ti, 2] - P[ti, 0]; D1, D2 = U[ti, 1] - U[ti, 0], U[ti, 2] - U[ti, 0]; det = D1[:, 0] * D2[:, 1] - D2[:, 0] * D1[:, 1]; det = np.where(np.abs(det) < 1e-12, 1e-12, det); a3 = np.linalg.norm(np.cross(E1, E2), axis=1); dens = np.sqrt(np.abs(det) / np.maximum(a3, 1e-9)); m0 = tex(S_['C'], True); lv = np.log2(np.maximum(dens * m0[0].shape[0] * dist_[s] / sc, 1e-6)); x_ = sample(m0, uv[s, 0], uv[s, 1], lv); col[s] = x_[:, :3] * (lin(np.array(c0) / 255) if c0 else 1)
                if 'R' in S_: rough[s] = sample(tex(S_['R'], False), uv[s, 0], uv[s, 1], lv - 1)[:, 0]
                if 'N' in S_: # v counts from above here, so the second axis is turned
                    tn = (E1 * D2[:, 1:2] - E2 * D1[:, 1:2]) / det[:, None]; bn = -(E2 * D1[:, 0:1] - E1 * D2[:, 0:1]) / det[:, None]; ns_ = n[s]; tn = tn - ns_ * (tn * ns_).sum(1, keepdims=True); tn /= np.maximum(np.linalg.norm(tn, axis=1, keepdims=True), 1e-6); b_ = np.cross(ns_, tn); b_ *= np.sign((b_ * bn).sum(1, keepdims=True) + 1e-12); nm = sample(tex(S_['N'], False), uv[s, 0], uv[s, 1], lv)[:, :3] * 2 - 1; q_ = tn * nm[:, 0:1] + b_ * nm[:, 1:2] + ns_ * np.maximum(nm[:, 2:3], .05); n[s] = q_ / np.maximum(np.linalg.norm(q_, axis=1, keepdims=True), 1e-6)
            else: col[s] = lin(np.array(c0 or (150, 150, 150)) / 255); rough[s] = .2 if hh.get('material') == 'Glass' else .5
            if hh.get('material') == 'Neon': emit[s] = 1
            if hh.get('transparency'): alpha[s] = 1 - hh['transparency']
        sx_ = SM / 2 + (pos - c) @ lr / ext * SM / 2; sy_ = SM / 2 - (pos - c) @ lu / ext * SM / 2; zz = (pos - c) @ L + 500; lit = np.zeros(len(t), np.float32); o_ = [(-1.6, -.6), (.6, -1.6), (1.6, .6), (-.6, 1.6), (0, 0)]
        for a_, b_ in o_: i_, j_ = np.clip(sx_ + a_, 0, SM - 1).astype(int), np.clip(sy_ + b_, 0, SM - 1).astype(int); lit += (smap[j_, i_] <= zz + .05 + .10 * (1 - np.clip(n @ L, 0, 1)))
        lit /= len(o_); lit[(np.abs(sx_ - SM / 2) > SM / 2 - 2) | (np.abs(sy_ - SM / 2) > SM / 2 - 2)] = 1; dif = np.clip(n @ L, 0, 1) * lit; amb = (.62 + .38 * n[:, 1:2]) * sky * .72; hv = L + vd; hv /= np.linalg.norm(hv, axis=1, keepdims=True); gl_ = np.clip(1 - rough, .02, 1); pw = 4 + 180 * gl_ ** 3; spec = np.clip((n * hv).sum(1), 0, 1) ** pw * gl_ ** 2 * .7 * lit; fres = .04 + .5 * gl_ ** 2 * (1 - np.clip((n * vd).sum(1), 0, 1)) ** 5
        o = col * (amb + dif[:, None] * warm * 1.75 + np.clip(n @ L2, 0, 1)[:, None] * np.array([.16, .19, .25])) + (spec[:, None] * warm + fres[:, None] * sky * .8); o = np.where(emit[:, None] > 0, col * 1.6 + .25, o); fog = np.clip((dist_ - D * 1.5) / (D * 6), 0, 1)[:, None] * isg[:, None]; o = o * (1 - fog) + sky * .55 * fog
        if back: o = np.where((away & ~isg)[:, None], np.array([1., 0, 1.]), o)
        return m, o, alpha, zb
    gy = np.linspace(0, 1, h)[:, None, None]; I = np.broadcast_to(sky * .62 * (1 - gy * .25), (h, w, 3)).copy(); m, o, _, zb0 = shade(sel); I[m] = o
    if gl2.any(): m, o, a, zb1 = shade(np.nonzero(gl2)[0]); ok = zb1[m] > zb0[m]; a = np.where(ok, a, 0)[:, None]; I[m] = I[m] * (1 - a) + o * a
    I = srgb(np.clip(I, 0, 1)); I = I.reshape(H, ss, W, ss, 3).mean((1, 3)); return Image.fromarray((I * 255 + .5).astype(np.uint8))
def font(s):
    try: return ImageFont.truetype('/usr/share/fonts/truetype/dejavu/DejaVuSans.ttf', s)
    except OSError: return ImageFont.load_default()
def tile(e, sets, W, H, yaw=28, pitch=14, with_man=True, open_=0, label=True, **k):
    ps = model(e, sets, open_); pts = np.concatenate([p.reshape(-1, 3) for p, *_ in ps]); low = float(pts[:, 1].min()); gr = low if low < -.02 else 0.0
    if with_man: side = 1 if math.sin(math.radians(yaw)) >= 0 else 1; x = pts[:, 0].min() - 2.7; z = pts[:, 2].max() - .5 if e['size'][2] < 8 else 0; mn = [(p + np.array([0, gr, 0]), n, u, h) for p, n, u, h in man(x, z)]; ps = ps + mn; pts = np.concatenate([pts, [[x - 2, gr, z], [x - 2, gr + 5.05, z]]])
    im = draw(ps, sets, W, H, yaw, pitch, ground=gr - .004, frame=pts, **k)
    if label: D = ImageDraw.Draw(im); D.text((5, 3), e['name'], fill=(255, 255, 255), font=font(12), stroke_width=2, stroke_fill=(0, 0, 0)); D.text((5, H - 16), '%s   %d tris' % (' x '.join('%.1f' % v for v in e['size']), e['triangles']), fill=(255, 236, 150), font=font(10), stroke_width=2, stroke_fill=(0, 0, 0))
    return im
if __name__ == '__main__':
    q = argparse.ArgumentParser(); q.add_argument('out'); q.add_argument('names', nargs='*'); q.add_argument('--cols', type=int, default=4); q.add_argument('--size', default='400x340'); q.add_argument('--pitch', type=float, default=14); q.add_argument('--yaw', type=float, default=28); q.add_argument('--zoom', type=float, default=1); q.add_argument('--noman', action='store_true'); q.add_argument('--open', type=float, default=0); q.add_argument('--back', action='store_true'); q.add_argument('--night', action='store_true'); q.add_argument('--at'); q.add_argument('--dist', type=float); q.add_argument('--group'); a = q.parse_args()
    d = json.load(open(OUT + '/models.json')); E = {e['name']: e for e in d['models']}; sets = {**d['sets'], **d.get('surfaces', {})}; names = a.names or [e['name'] for e in d['models'] if not a.group or e['group'] == a.group]; W, H = map(int, a.size.split('x')); T = []
    for n in names:
        b = n.split(':'); T.append(tile(E[b[0]], sets, W, H, float(b[1]) if len(b) > 1 else a.yaw, float(b[2]) if len(b) > 2 else a.pitch, not a.noman, a.open, zoom=a.zoom, at=[float(v) for v in a.at.split(',')] if a.at else None, dist=a.dist, back=a.back, night=a.night))
    c = min(a.cols, len(T)); sh = Image.new('RGB', (c * W, -(-len(T) // c) * H), (60, 60, 62))
    for i, im in enumerate(T): sh.paste(im, ((i % c) * W, (i // c) * H))
    sh.save(a.out, quality=90); print(a.out, sh.size)
