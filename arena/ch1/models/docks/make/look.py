# Looks at finished models without an engine: the FBX files as tools/meshes.py reads them for the game, the pictures of models.json, one lamp with shadow.
# look.py OUT.jpg [w=900 h=600 cols=1 ss=1.5 man night check open clay dist=1 fov=30] Name[~pose][@skin][:yaw[:pitch[:zoom]]] ...      check: faces seen from behind are magenta. Name!x,y,z,lx,ly,lz[,fov] = free camera
import math, os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import base
from base import OUT, TOOLS, np
import fastlib as fl
from PIL import Image, ImageDraw
sys.path.insert(0, TOOLS)
import meshes as MS
lin = lambda a: np.where(a <= .04045, a / 12.92, ((a + .055) / 1.055) ** 2.4)
srgb = lambda a: np.where(a <= .0031308, a * 12.92, 1.055 * np.clip(a, 1e-9, None) ** (1 / 2.4) - .055)
_t, _g = {}, {}
OLD = os.environ.get('OLD_PICTURES', '/tmp/claude-0/s/397983799441/scratchpad/maps_tools/up/assets/upload')   # where M1T_*.png lie
REG = {'M1T_Wire': {'C': 'old:M1T2_Wire_C.png', 'N': 'old:M1T2_Wire_N.png', 'R': 'old:M1T_Wire_R.png'}}


def tex(f, colour):
    k = f
    if k not in _t:
        if f.startswith('old:'): f = f'{OLD}/{f[4:]}'   # one of our pictures that was uploaded long ago
        a = np.asarray(Image.open(f if f[0] == '/' else f'{OUT}/{f}')); a = a[..., None] if a.ndim == 2 else a; a = a.astype(np.float32) / 255
        if colour: a = np.concatenate([lin(a[..., :3]), a[..., 3:]], -1).astype(np.float32)
        _t[k] = [a]
        while min(_t[k][-1].shape[:2]) > 16: b = _t[k][-1]; _t[k].append((b[::2, ::2] + b[1::2, ::2] + b[::2, 1::2] + b[1::2, 1::2]) / 4)
    return _t[k]


def turn(axis, deg):
    a = np.array(axis, float) / np.linalg.norm(axis); t = math.radians(deg); K = np.array([[0, -a[2], a[1]], [a[2], 0, -a[0]], [-a[1], a[0], 0]]); return np.eye(3) + math.sin(t) * K + (1 - math.cos(t)) * K @ K


def model(name, open_=0., skin=None, pose=None):
    """[(pos, nrm, uv, how)] in model space. open_ = how far doors are open (0..1)"""
    if name[0] == '#':
        z = np.load(f'{base.WORK}/draft_{name[1:]}.npz'); n = sorted({k.split('|')[0] for k in z}); c = [(150, 150, 150), (120, 140, 160), (160, 135, 110), (120, 150, 125), (150, 120, 130)]; T = [(z[k + '|pos'], z[k + '|nrm'], z[k + '|uv'], {'color': (40, 60, 70) if k.startswith('Glass') else c[i % 5], 'rough': .45, 'mesh': k, 'surf': z[k + '|surf']}) for i, k in enumerate(n)]; lo, hi = box_of(T); return T, {'size': (hi - lo).tolist(), 'triangles': sum(len(t[0]) for t in T)}
    d = base.load_list(); e = next(m for m in d['models'] if m['name'] == name); f = f"{OUT}/{e['file']}"
    if f not in _g: _g[f] = MS.read_fbx(f)
    out = []; H = {h['mesh']: h for h in e.get('hinges', [])}; sk = (e.get('skins') or {}).get(skin, {}) if skin else {}
    if not skin and e.get('skins'): sk = list(e['skins'].values())[0]
    for p in _g[f]:
        how = dict(e['meshes'][p['name']]); pos, nrm = p['pos'].copy(), p['nrm'].copy(); o = (pos.reshape(-1, 3).min(0) + pos.reshape(-1, 3).max(0)) / 2; err = np.abs(o - how['offset']).max(); assert err < .01, (name, p['name'], 'place in file and list differ', o, how['offset'])
        if how.get('set') in sk: how['set'] = sk[how['set']]
        gone = False; h = H.get(p['name']); k = (pose or {}).get(p['name'], 0.) if pose else open_
        if h and k and not h.get('spin'):
            if h.get('slide'): pos += np.array(h['axis'], float) * h['open'] * k; gone = 'hide' in h and pos[..., 1].reshape(-1).min() + pos[..., 1].reshape(-1).max() > 2 * h['hide']
            else: R = turn(h['axis'], h['open'] * k); a = np.array(h['at'], float); pos = (pos - a) @ R.T + a; nrm = nrm @ R.T
        if gone: continue
        how['tex'] = REG.get(how.get('set')) or d['textures'].get(how.get('set'), {}); how['mesh'] = p['name']; out.append((pos, nrm, p['uv'] * [1, -1] + [0, 1], how))   # v up
    return out, e


def boxes(parts, col=(120, 104, 92)):
    q = []
    for at, s in parts:
        a = np.array(at, float); s = np.array(s, float) / 2; v = np.array([[x, y, z] for x in (-1, 1) for y in (-1, 1) for z in (-1, 1)]) * s + a
        for f in ((0, 1, 3, 2), (4, 6, 7, 5), (0, 4, 5, 1), (2, 3, 7, 6), (0, 2, 6, 4), (1, 5, 7, 3)): q += [[v[f[0]], v[f[1]], v[f[2]]], [v[f[0]], v[f[2]], v[f[3]]]]
    pos = np.array(q); n = np.cross(pos[:, 1] - pos[:, 0], pos[:, 2] - pos[:, 0]); n /= np.linalg.norm(n, axis=1, keepdims=True); return pos, np.repeat(n[:, None], 3, 1), np.zeros((len(pos), 3, 2)), {'color': list(col), 'rough': .8}


def man(x=0, y=0, z=0, col=(74, 78, 84)):
    """a Roblox man: 5 studs high"""
    o = lambda a: (x + a[0], y + a[1], z + a[2]); return [boxes([(o((0, 3, 0)), (2, 2, 1)), (o((-1.5, 3, 0)), (.98, 2, 1)), (o((1.5, 3, 0)), (.98, 2, 1))], col), boxes([(o((0, 4.5, 0)), (1.15, 1.0, 1.1))], (176, 140, 116)), boxes([(o((-.5, 1, 0)), (.98, 2, 1)), (o((.5, 1, 0)), (.98, 2, 1))], (50, 52, 58))]


def clip(pos, att, eye, f, near=.12):
    d = (pos - eye) @ f; ok = (d > near).all(1); part = (d > near).any(1) & ~ok; P, A, I = [pos[ok]], [[a[ok] for a in att]], [np.nonzero(ok)[0]]
    for t in np.nonzero(part)[0]:
        q = [(pos[t, i], [a[t, i] for a in att], d[t, i]) for i in range(3)]; o = []
        for a, b in zip(q, q[1:] + q[:1]):
            if a[2] > near: o.append(a)
            if (a[2] > near) != (b[2] > near): k = (near - a[2]) / (b[2] - a[2]); o.append((a[0] + (b[0] - a[0]) * k, [x + (y - x) * k for x, y in zip(a[1], b[1])], near))
        for i in range(1, len(o) - 1): tr = [o[0], o[i], o[i + 1]]; P.append(np.array([[v[0] for v in tr]])); A.append([np.array([[v[1][j] for v in tr]]) for j in range(len(att))]); I.append([t])
    return np.concatenate(P), [np.concatenate([a[j] for a in A]) for j in range(len(att))], np.concatenate(I).astype(int)


def render(things, W, H, eye, look, fov=30, ss=1.5, night=False, check=False, ground=True, clay=False, lamps=(), sun=(-.55, .85, .60), amb=1., expo=1., back=(58, 61, 66), ground_col=(92, 92, 90), shadow=1400):
    w, h = int(W * ss), int(H * ss); eye = np.array(eye, float); f = np.array(look, float) - eye; f /= np.linalg.norm(f); r = np.cross(f, [0, 1, 0]); r /= np.linalg.norm(r); u = np.cross(r, f); foc = h / 2 / math.tan(math.radians(fov / 2))
    if ground: g = 90.; q = np.array([[[-g, 0, -g], [-g, 0, g], [g, 0, g]], [[-g, 0, -g], [g, 0, g], [g, 0, -g]]]); things = things + [(q, np.tile([0, 1., 0], (2, 3, 1)), np.zeros((2, 3, 2)), {'color': list(ground_col), 'rough': .85, 'ground': 1})]
    thin = lambda t: t[3].get('transparency') or t[3].get('alpha'); solid = [t for t in things if not thin(t)]; glass = [t for t in things if thin(t)]; cat = lambda L: ([np.concatenate([t[i] for t in L]) for i in range(3)] + [np.concatenate([np.full(len(t[0]), k) for k, t in enumerate(L)])]) if L else None
    sunv = np.array(sun, float); sunv /= np.linalg.norm(sunv); S = cat(solid); lx = np.cross([0, 1, 0], sunv); lx /= np.linalg.norm(lx); ly = np.cross(sunv, lx); real = [t for t in solid if not t[3].get('ground')]; pp = np.concatenate([t[0] for t in real]).reshape(-1, 3); c = (pp.min(0) + pp.max(0)) / 2; R = np.linalg.norm(pp.max(0) - pp.min(0)) * .62 + .5; sm = shadow; proj = lambda p: np.stack([(p - c) @ lx / R * sm / 2 + sm / 2, sm / 2 - (p - c) @ ly / R * sm / 2], -1); zz = lambda p: (p - c) @ sunv + 50 * R
    n0 = np.cross(S[0][:, 1] - S[0][:, 0], S[0][:, 2] - S[0][:, 0]); smap = fl.raster(sm, sm, proj(np.concatenate([t[0] for t in real])), zz(np.concatenate([t[0] for t in real])))['zb'] if not night else None
    sky = lin(np.array(back) / 255.) * (.25 if night else 1); img = np.zeros((h, w, 3), np.float32) + sky; Z = np.zeros((h, w), np.float32)
    def layer(L, things_, zb=None):
        pos, nrm, uv, part = L; g = np.cross(pos[:, 1] - pos[:, 0], pos[:, 2] - pos[:, 0]); face = ((eye - pos[:, 0]) * g).sum(1) > 0
        if not check: pos, nrm, uv, part, g = pos[face], nrm[face], uv[face], part[face], g[face]
        e1, e2 = pos[:, 1] - pos[:, 0], pos[:, 2] - pos[:, 0]; a, b = uv[:, 1] - uv[:, 0], uv[:, 2] - uv[:, 0]; det = a[:, 0] * b[:, 1] - a[:, 1] * b[:, 0]; k = np.where(np.abs(det) < 1e-12, 0, 1 / np.where(np.abs(det) < 1e-12, 1, det)); T = (e1 * b[:, 1:2] - e2 * a[:, 1:2]) * k[:, None]; B = (e2 * a[:, :1] - e1 * b[:, :1]) * k[:, None]; dens = np.sqrt(np.abs(det) / np.maximum(np.linalg.norm(g, axis=1), 1e-12))
        if check: keep_ = np.argsort(face, kind='stable')[::-1]; pos, nrm, uv, part, g, T, B, dens, face = (a[keep_] for a in (pos, nrm, uv, part, g, T, B, dens, face))   # faces that look at us win when two lie in one place
        P, (N_, U), src = clip(pos, [nrm, uv], eye, f); D = (P - eye) @ f; xy = np.stack([(P - eye) @ r / D * foc + w / 2, h / 2 - (P - eye) @ u / D * foc], -1); q = fl.raster(w, h, xy, 1 / D); m = q['id'] >= 0
        if zb is not None: m &= q['zb'] > zb
        i = q['id'][m]; b1, b2 = q['b1'][m][:, None], q['b2'][m][:, None]; mixv = lambda A: A[i, 0] * (1 - b1 - b2) + A[i, 1] * b1 + A[i, 2] * b2; p = mixv(P); n = mixv(N_); n /= np.maximum(np.linalg.norm(n, axis=1, keepdims=True), 1e-9); uvp = mixv(U); s = src[i]; pt = part[s]; v = eye - p; dist = np.linalg.norm(v, axis=1); v /= dist[:, None]; bf = (g[s] * v).sum(1) < 0
        C = np.zeros((len(i), 3), np.float32); A = np.ones(len(i), np.float32); Ro = np.full(len(i), .5, np.float32); Em = np.zeros(len(i), np.float32)
        for j in np.unique(pt):
            k = np.nonzero(pt == j)[0]; how = things_[j][3]; t = how.get('tex') or {}; C[k] = lin(np.array(how.get('color', (150, 150, 150))) / 255.); Ro[k] = how.get('rough', how.get('roughness', .5)); A[k] = 1 - (how.get('transparency') or 0)
            if how.get('material') == 'Neon': Em[k] = how.get('glow', 3)
            if t.get('C') and not clay:
                lod = np.log2(np.maximum(1e-6, dens[s[k]] * tex(t['C'], True)[0].shape[0] * dist[k] / foc)); lv = tex(t['C'], True); o = np.zeros((len(k), lv[0].shape[2]), np.float32); li = np.clip(np.round(lod - .1).astype(int), 0, len(lv) - 1); mul = C[k] if 'color' in how else 1
                for l in np.unique(li): z = li == l; o[z] = fl.sample(lv[l], uvp[k][z, 0], uvp[k][z, 1])
                C[k] = o[:, :3] * mul
                if o.shape[1] > 3 and how.get('alpha'): A[k] = np.where(o[:, 3] > .5, 1, 0)
                if t.get('R'): Ro[k] = fl.sample(tex(t['R'], False)[0], uvp[k][:, 0], uvp[k][:, 1])[:, 0]
            if t.get('N'):
                lv = tex(t['N'], False); lod = np.log2(np.maximum(1e-6, dens[s[k]] * lv[0].shape[0] * dist[k] / foc)); li = np.clip(np.round(lod - .1).astype(int), 0, len(lv) - 1); o = np.zeros((len(k), 3), np.float32)
                for l in np.unique(li): z = li == l; o[z] = fl.sample(lv[l], uvp[k][z, 0], uvp[k][z, 1])[:, :3]
                o = o * 2 - 1; tt = T[s[k]]; nn = n[k]; tt = tt - nn * (tt * nn).sum(1, keepdims=True); tt /= np.maximum(np.linalg.norm(tt, axis=1, keepdims=True), 1e-9); bb = np.cross(nn, tt); bb *= np.sign((bb * B[s[k]]).sum(1, keepdims=True)); q_ = tt * o[:, :1] + bb * o[:, 1:2] + nn * o[:, 2:3]; n[k] = q_ / np.maximum(np.linalg.norm(q_, axis=1, keepdims=True), 1e-9)
        al = Ro * Ro + 1e-3; out = np.zeros_like(C)
        def lamp(l, col, vis):
            hv = l + v; hv /= np.maximum(np.linalg.norm(hv, axis=1, keepdims=True), 1e-9); nl = np.clip((n * l).sum(1), 0, 1); nh = np.clip((n * hv).sum(1), 0, 1); nv = np.clip((n * v).sum(1), .05, 1); vh = np.clip((v * hv).sum(1), 0, 1); d = al * al / (np.pi * ((nh * nh) * (al * al - 1) + 1) ** 2); g_ = .5 / np.maximum(nl * np.sqrt(nv * nv * (1 - al * al) + al * al) + nv * np.sqrt(nl * nl * (1 - al * al) + al * al), 1e-4); F = .04 + .96 * (1 - vh) ** 5
            return (C + np.minimum(d * g_ * F * np.pi, 6)[:, None]) * (nl * vis)[:, None] * col
        if not night:
            qx = proj(p + n * .03); x, y = np.clip(qx[:, 0].astype(int), 1, sm - 2), np.clip(qx[:, 1].astype(int), 1, sm - 2); z = zz(p) + .05 + 2.2 * R / sm; vis = np.zeros(len(p), np.float32); inside = (qx > 1).all(1) & (qx < sm - 2).all(1)
            for dx, dy in ((0, 0), (1, 0), (-1, 0), (0, 1), (0, -1)): vis += (smap[y + dy, x + dx] < z) / 5
            vis = np.where(inside, vis, 1.); out += lamp(np.broadcast_to(sunv, p.shape), np.array([2.3, 2.2, 2.05]), vis); fv = -sunv * [1, -.4, 1]; fv = fv / np.linalg.norm(fv); out += lamp(np.broadcast_to(fv, p.shape), np.array([.42, .47, .55]), 1.)
            up = n[:, 1] * .5 + .5; out += C * (np.array([.34, .38, .44]) * up[:, None] + np.array([.20, .19, .18]) * (1 - up[:, None])) * amb
        else: up = n[:, 1] * .5 + .5; out += C * (np.array([.050, .060, .080]) * up[:, None] + np.array([.020, .022, .026]) * (1 - up[:, None])) * amb
        for lp in lamps:
            l = np.array(lp['at'], float) - p; ds = np.linalg.norm(l, axis=1); l /= ds[:, None]; a_ = np.clip(1 - (ds / lp['range']) ** 2, 0, 1) ** 2
            if lp.get('dir'): dd = np.array(lp['dir'], float) / np.linalg.norm(lp['dir']); a_ *= step_(-(l @ dd), math.cos(math.radians(lp['angle'] / 2)), math.cos(math.radians(lp['angle'] / 2 * .7)))
            out += lamp(l, lin(np.array(lp['color']) / 255.) * lp['bright'], a_)
        rv = 2 * (n * v).sum(1, keepdims=True) * n - v; F = .04 + (np.maximum(1 - Ro, .04) - .04) * (1 - np.clip((n * v).sum(1), 0, 1)) ** 5; sk = np.clip(rv[:, 1] * .5 + .5, 0, 1); out += (F * (1 - Ro * .7) * (.55 if not night else .05))[:, None] * (.2 + .8 * sk[:, None]); out = out * expo; out = np.where(Em[:, None] > 0, C * np.maximum(Em, 1)[:, None], out)
        if check:
            out[bf] = [1.5, 0, 1.2]; cnt = {}; off = np.cumsum([0] + [len(t[0]) for t in things_]); own = keep_[s[bf]]; pp_ = pt[bf]
            for a_, b_ in zip(own, pp_): t_ = things_[b_][3]; k_ = t_.get('mesh', '?') + '/' + (str(t_['surf'][a_ - off[b_]]) if 'surf' in t_ else ''); cnt[k_] = cnt.get(k_, 0) + 1
            print('   seen from behind:', {k_: v_ for k_, v_ in sorted(cnt.items(), key=lambda q: -q[1])[:8] if v_ > 60})
        O = img[m]; img[m] = O * (1 - A[:, None]) + out * A[:, None]
        if zb is None: Z[m] = q['zb'][m]
    layer(S, solid)
    if glass: layer(cat(glass), glass, Z)
    o = srgb(np.clip(img / (1 + .18 * img), 0, 1)); return Image.fromarray((np.clip(o, 0, 1) * 255 + .5).astype(np.uint8)).resize((W, H), Image.LANCZOS)


step_ = lambda x, a, b: (lambda t: t * t * (3 - 2 * t))(np.clip((x - a) / (b - a), 0, 1))


def box_of(things): p = np.concatenate([t[0].reshape(-1, 3) for t in things]); return p.min(0), p.max(0)


def orbit(things, W, H, yaw=35, pitch=16, zoom=1., fov=30, at=None):
    lo, hi = box_of(things); c = (lo + hi) / 2 if at is None else np.array(at, float); y, p = math.radians(yaw), math.radians(pitch); d = np.array([math.sin(y) * math.cos(p), math.sin(p), -math.cos(y) * math.cos(p)]); f = -d; r = np.cross(f, [0, 1, 0]); r /= np.linalg.norm(r); u = np.cross(r, f); P = np.concatenate([t[0].reshape(-1, 3) for t in things]) - c; t = math.tan(math.radians(fov / 2)); need = np.maximum(np.abs(P @ u) / t, np.abs(P @ r) / (t * W / H)) + P @ d; return c + d * need.max() * 1.06 / zoom, c


if __name__ == '__main__':
    out = sys.argv[1]; o = dict(w=900, h=600, cols=1, ss=1.5, fov=30, dist=1); flags = set(); names = []
    for a in sys.argv[2:]:
        k, _, v = a.partition('=')
        if v and k in o: o[k] = float(v)
        elif a in ('man', 'night', 'check', 'open', 'clay', 'noground'): flags.add(a)
        else: names.append(a)
    W, H, n = int(o['w']), int(o['h']), int(o['cols']); S = Image.new('RGB', (W * n, H * ((len(names) + n - 1) // n)))
    for i, a in enumerate(names):
        a, _, free = a.partition('!'); free = [float(x) for x in free.split(',')] if free else None; q = a.split(':'); nm, _, skin = q[0].partition('@'); nm, _, po = nm.partition('~'); op = nm.endswith('+'); nm = nm.rstrip('+'); po = next(m for m in base.load_list()['models'] if m['name'] == nm)['poses'][po.replace('_', ' ')] if po else None; v = [float(x) for x in q[1:]]; T, e = model(nm, 1. if op or 'open' in flags else 0., skin or None, po); lo, hi = box_of(T); T2 = T + (man(hi[0] + 1.8, 0 if lo[1] > -.5 else lo[1], (lo[2] + hi[2]) / 2) if 'man' in flags else []); shift = -min(0, lo[1])
        if shift > .01 or lo[1] > .3: T2 = [(p - [0, lo[1], 0], a_, b, c) for p, a_, b, c in T2]
        eye, c = orbit(T2, W, H, *(v + [35, 16, 1.][len(v):]), fov=o['fov']); eye, c, fo = (np.array(free[:3]), np.array(free[3:6]), (free + [70])[6]) if free else (eye, c, o['fov']); lamps = [dict(at=c + np.array([-.5, 1.1, -.9]) * np.linalg.norm(hi - lo), range=60, color=(255, 214, 170), bright=2.4)] if 'night' in flags else ()
        im = render(T2, W, H, eye, c, fo, o['ss'], 'night' in flags, 'check' in flags, 'noground' not in flags, 'clay' in flags, lamps); d = ImageDraw.Draw(im); d.text((6, 4), f"{nm}  {' x '.join('%.1f' % x for x in e['size'])}  {e['triangles']} tri", fill=(255, 235, 150)); S.paste(im, ((i % n) * W, (i // n) * H))
    S.save(out, quality=90); print(out, S.size)
