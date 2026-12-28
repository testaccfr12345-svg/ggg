"""paint.py: bakes the pictures of a set without a renderer: every pixel knows its place on the model, fast.c finds corner shadow and worn edges by rays,
the recipe of the surface (surfs.py) mixes photo grain, wear, rust, runs of dirt, grime, foot dirt and dust. 5 to 10 seconds a set."""
import ctypes, os, subprocess, numpy as np
from paths import HERE, WORK
SO = WORK + '/fast.so'
if not os.path.exists(SO) or os.path.getmtime(SO) < os.path.getmtime(HERE + '/fast.c'): subprocess.run(['gcc', '-O3', '-march=native', '-fopenmp', '-shared', '-fPIC', '-o', SO, HERE + '/fast.c', '-lm'], check=True, stderr=subprocess.DEVNULL)
lib = ctypes.CDLL(SO); lib.tree.restype = ctypes.c_void_p; V = lambda a: a.ctypes.data_as(ctypes.c_void_p); F = ctypes.c_float; f32 = lambda a: np.ascontiguousarray(a, np.float32)
class Tree:
    def __init__(s, tri): s.t = f32(tri).reshape(-1, 9); s.p = ctypes.c_void_p(lib.tree(len(s.t), V(s.t)))
    def __del__(s): lib.fell(s.p)
    def corner(s, P, N, R, rays, low): P, N, R = f32(P), f32(N), f32(R); o = np.empty(len(P), np.float32); lib.corner(s.p, len(P), V(P), V(N), V(R), rays, F(low), V(o)); return o
    def rim(s, P, N, w, steps): P, N, w = f32(P), f32(N), f32(w); o = np.empty(len(P), np.float32); lib.rim(s.p, len(P), V(P), V(N), V(w), steps, V(o)); return o
    def visible(s, P, N, D, low): P, N, D = f32(P), f32(N), f32(D); a, b = np.empty(len(P), np.float32), np.empty(len(P), np.float32); lib.visible(s.p, len(P), V(P), V(N), len(D), V(D), F(low), V(a), V(b)); return a, b
def clouds(P, scale, oct=3, off=0, stretch=(1, 1, 1), seed=0): P = f32(P); o = np.empty(len(P), np.float32); q = [scale * k for k in stretch]; lib.clouds(len(P), V(P), F(q[0]), F(q[1]), F(q[2]), F((off * 3.1 + seed * 7.7) * scale % 97 + 11.3), F(off * 1.7 * scale % 89 + 5.1), F(off * .9 * scale % 83 + 3.7), oct, V(o)); return o
def rng(v, a, b, c=0., d=1., smooth=False): t = np.clip((v - a) / (b - a), 0, 1); t = t * t * (3 - 2 * t) if smooth else t; return c + (d - c) * t
def bake(A, kit, files):
    from PIL import Image
    from look import sample
    S = A.size // 2 if A.quick else A.size; lin = lambda c: np.array(kit.lin(c), np.float32); L = {}; row = []; mats = []; dens_all = []
    for g in dict.fromkeys(A.grp.values()):
        N_ = [n for n in A.obs if A.grp[n] == g]; al = []
        for n in N_:
            a = A._arrays(A.obs[n]); L[n] = a; al.append(a['p'])
            if n in A.mirror: al.append(a['p'][:, ::-1] * np.array([-1, 1, 1]))
        T = Tree(np.concatenate(al)); low = float(min(p[..., 1].min() for p in al)) - .01 if A.ground and not any(n in A.float for n in N_) else -1e9
        for n in N_:
            me = A.obs[n].data; m = len(me.polygons); mi = np.empty(m, np.int32); me.polygons.foreach_get('material_index', mi); ids = []
            for q in me.materials:
                if q.name not in mats: mats.append(q.name)
                ids.append(mats.index(q.name))
            G = np.empty(m * 6, np.float32); me.uv_layers['G'].data.foreach_get('uv', G); t = np.empty(m * 12, np.float32); me.color_attributes['tint'].data.foreach_get('color', t); row.append(dict(p=L[n]['p'], n=L[n]['n'], u=L[n]['u'], g=G.reshape(m, 3, 2), t=t.reshape(m, 3, 4)[:, 0], m=np.array(ids)[mi], T=np.full(m, len(dens_all)))); dens_all.append((T, low))
    J = lambda k: np.concatenate([r[k] for r in row]); p, nr, u, gg, ti, mi, tr = (J(k) for k in ('p', 'n', 'u', 'g', 't', 'm', 'T')); u = f32(u); idp = np.full((S, S), -1, np.int32); b1, b2 = np.zeros((S, S), np.float32), np.zeros((S, S), np.float32); lib.cover(S, len(u), V(u), ctypes.c_double(A.margin * S / A.size + .4), V(idp), V(b1), V(b2)); K = idp >= 0; t = idp[K]; q1, q2 = b1[K][:, None], b2[K][:, None]; q0 = 1 - q1 - q2; mixv = lambda a: a[t, 0] * q0 + a[t, 1] * q1 + a[t, 2] * q2
    P = mixv(p).astype(np.float32); N = mixv(nr); fn = np.cross(p[:, 1] - p[:, 0], p[:, 2] - p[:, 0]); ar = np.linalg.norm(fn, axis=1); fn /= np.maximum(ar[:, None], 1e-12); N /= np.maximum(np.linalg.norm(N, axis=1, keepdims=True), 1e-6); N = N.astype(np.float32); Ng = fn[t].astype(np.float32); G = mixv(gg); G3 = np.concatenate([G, np.zeros((len(G), 1))], 1).astype(np.float32); e1, e2 = u[:, 1] - u[:, 0], u[:, 2] - u[:, 0]; dens = np.sqrt(np.abs(e1[:, 0] * e2[:, 1] - e2[:, 0] * e1[:, 1]) / np.maximum(ar, 1e-9)) * S; dpx = dens[t]; med = float(np.median(dpx)); tint = ti[t]; M = mi[t]; cfg = []
    for nme in mats: c = dict(kit.BASE); c.update(kit.LIB[nme]); cfg.append(c)
    get = lambda k: np.array([c[k] for c in cfg], np.float32)[M]; AO = np.ones(len(P), np.float32); ED = np.zeros(len(P), np.float32); aod, ww = get('aod'), get('wearw'); need = np.array([bool(c['wear'] or c['rust']) for c in cfg])[M]
    yy, xx = np.nonzero(K); sub = (xx % 2 == 0) & (yy % 2 == 0); chk = (xx + yy) % 2 == 0; which = tr[t]; Nm = Ng * .5 + N * .5      # rays cost most: only every fourth / second pixel sends some, the others ask their neighbours
    def spread(v, sel, r): # mean of the pixels round it that know
        im = np.zeros((S, S), np.float32); w = np.zeros((S, S), np.float32); im[yy[sel], xx[sel]] = v[sel]; w[yy[sel], xx[sel]] = 1
        for ax in (0, 1):
            a_, b_ = im.copy(), w.copy()
            for k in range(1, r + 1): a_[tuple(slice(k, None) if q == ax else slice(None) for q in (0, 1))] += im[tuple(slice(None, -k) if q == ax else slice(None) for q in (0, 1))]; a_[tuple(slice(None, -k) if q == ax else slice(None) for q in (0, 1))] += im[tuple(slice(k, None) if q == ax else slice(None) for q in (0, 1))]; b_[tuple(slice(k, None) if q == ax else slice(None) for q in (0, 1))] += w[tuple(slice(None, -k) if q == ax else slice(None) for q in (0, 1))]; b_[tuple(slice(None, -k) if q == ax else slice(None) for q in (0, 1))] += w[tuple(slice(k, None) if q == ax else slice(None) for q in (0, 1))]
            im, w = a_, b_
        return im[yy, xx] / np.maximum(w[yy, xx], 1), w[yy, xx] > 0
    rays, steps = (10, 7) if A.quick else (18, 9)
    for i, (T, low) in enumerate(dens_all):
        s = np.nonzero((which == i) & sub)[0]; AO[s] = T.corner(P[s], Nm[s], aod[s], rays, low); s = np.nonzero((which == i) & chk & need)[0]; ED[s] = T.rim(P[s], Ng[s], ww[s], steps)
    v, ok = spread(AO, sub, 2)
    for i, (T, low) in enumerate(dens_all):
        s = np.nonzero((which == i) & ~ok)[0]
        if len(s): v[s] = T.corner(P[s], Nm[s], aod[s], rays, low)
    AO = v; v, ok = spread(ED, chk, 1); ED = np.where(chk, ED, np.where(ok, v, 0))
    C = np.zeros((len(P), 3), np.float32); R = np.zeros(len(P), np.float32); H = np.zeros(len(P), np.float32); lum = np.array([.2126, .7152, .0722], np.float32); pics = {}; asp = {}
    def photo(name, uv, tile, data=False):
        k = (name, data)
        if k not in pics:
            im = Image.open(name).convert('RGB'); asp[name] = im.size[1] / im.size[0]; im = im if im.size[0] == im.size[1] else im.resize((im.size[0],) * 2, Image.BICUBIC)      # the sampler wants squares, some photos are not
            a = np.asarray(im).astype(np.float32) / 255; a = a if data else np.where(a <= .04045, a / 12.92, ((a + .055) / 1.055) ** 2.4); m = [a]
            while m[-1].shape[0] > 4: b = m[-1][:m[-1].shape[0] // 2 * 2, :m[-1].shape[1] // 2 * 2]; m.append((b[::2, ::2] + b[1::2, ::2] + b[::2, 1::2] + b[1::2, 1::2]) / 4)
            pics[k] = m
        m = pics[k]; lv = max(0., float(np.log2(m[0].shape[0] / tile / med)) - .3); return sample(m, uv[:, 0] / tile, -uv[:, 1] / tile / asp[name], np.full(len(uv), lv)), m[0].reshape(-1, 3).mean(0)
    for i, c in enumerate(cfg):
        s = np.nonzero(M == i)[0]
        if not len(s): continue
        x, n, ao, uv, g3, edge = P[s], N[s], AO[s], G[s], G3[s], ED[s]; sd = c['seed']; cl = lambda sc, o=3, off=0, st=(1, 1, 1), g=False: clouds(g3 if g else x, sc, o, off, st, sd)
        if c['turn']: uv = np.stack([uv[:, 1], -uv[:, 0]], 1); g3 = np.concatenate([uv, np.zeros((len(uv), 1))], 1).astype(np.float32)
        base = np.broadcast_to(lin(c['col']), (len(s), 3)).copy(); r = np.full(len(s), c['rough'], np.float32); h = np.zeros(len(s), np.float32); mx = lambda w, a, b: a + (b - a) * w[:, None]
        if c['stripe']: ax = c['stripe'][2] if len(c['stripe']) > 2 else 0; fr = (G[s][:, ax] / (2 * c['stripe'][1])) % 1; w = np.clip((np.abs(fr - .5) - .25) * -2 * c['stripe'][1] * med + .5, 0, 1); base = mx(w, base, lin(c['stripe'][0]))
        if c['photo']:
            a, mv = photo(kit.src(c['photo']), uv, c['tile']); g = float(mv @ lum); q = (a @ lum)[:, None] / g * (1 - c['chroma']) + a / mv * c['chroma']; base = base * np.maximum(q, 1e-3) ** c['gain']; f = kit.src(c['photo'], 'disp')
            if os.path.exists(f): a, mv = photo(f, uv, c['tile'], True); h = a[:, 0] - mv[0]
            f = kit.src(c['photo'], 'rough')
            if os.path.exists(f) and c['rgain']: a, mv = photo(f, uv, c['tile'], True); r = r + (a[:, 0] - mv[0]) * c['rgain']
        base = base * tint[s][:, :3]
        if c['vary']: base = base * (1 - c['vary'] + 2 * c['vary'] * tint[s][:, 3:4])
        base = base * (rng(cl(c['bigs'], 4, 1), .3, .7, 1 - c['big'], 1 + c['big']) * rng(cl(26, 2, 2), .3, .7, 1 - c['speck'], 1 + c['speck']))[:, None]; edge = rng(edge, .10, .42) * rng(ao, .35, .62)
        if c.get('mirror'): k = c['mirror']; q = n[:, 1]; base = base * (1 - k + k * (.50 + .80 * rng(q, .15, .8, smooth=True) + .30 * rng(-q, .15, .7, smooth=True) + .16 * np.cos(np.arctan2(n[:, 0], n[:, 2]) * 2 + .9) * (1 - np.abs(q))))[:, None]      # bare metal: a little of sky and floor painted in, because metal maps turn black in the game
        if c['wear']:
            k = c['wear']; w = edge * rng(cl(4.5, 5, 3), .64 - k * .45, .72 - k * .35); cp = k * .22 if c['chips'] is None else c['chips']
            if cp: w = np.maximum(w, rng(cl(2.6, 7, 8, (.45, 1, 1), True), .70 - cp * .06, .73 - cp * .05) * min(1, cp * 1.6))
            base = mx(w, base, lin(c['wearcol'])); r = r + w * c.get('wearr', .1); h = h - w * c.get('weard', .25)
        if c['rust']:
            k = c['rust']; rn = cl(1.3, 7, 4); a_, b_ = .74 - k * .30, .80 - k * .28; w = rng(rn + edge * .16, a_, b_, smooth=True); a, _ = photo(kit.src('acg_Rust006'), uv, 2.6); base = mx(w * .9, base, a * np.array([.42, .36, .34], np.float32)); r = r + w * .28; h = h + rng(rn, a_, b_) * .6
            if c['drip']: base = mx(rng(cl(3.2, 3, 6, (1, .10, 1)), .60, .74) * k * .55, base, lin((74, 48, 34)))
        for X, Y, Z, rad, col, k, dr in c['spots']: d = np.linalg.norm(x - np.array([X, Y, Z], np.float32), axis=1) + (cl(1.6, 5, 13) - .5) * rad * 1.4; w = np.clip((rad - d) / (rad * .65), 0, 1); w = w * w * (3 - 2 * w) * k; base = base * (1 + (lin(col) - 1) * w[:, None]); r = r + w * dr
        gc = lin(c['grimecol'])
        if c['drip']: w = rng(cl(4.0, 4, 5, (1, .07, 1)), .54, .76) * c['drip']; base = mx(w, base, gc); r = r + w * .1
        if c['grime']: w = (1 - rng(ao, .35, .92)) * rng(cl(2.6, 5, 7), .25, .7, .35, 1) * c['grime']; base = mx(w, base, gc); r = r + w * .18
        if c['foot']: f = c['foot']; w = np.clip((f * .35 - (x[:, 1] - cl(2.2, 5, 9) * f * 1.1)) / (f * .7), 0, 1) * .7; base = mx(w, base, lin(c['footcol'])); r = r + w * .2
        if c['dust']: w = rng(n[:, 1], .55, .95) * rng(cl(1.4, 6, 10), .30, .75, .15, 1) * c['dust']; base = mx(w, base, lin(c['dustcol'])); r = r + w * .3
        base = base * (1 - c['ao'] + c['ao'] * ao)[:, None]; r = r + rng(cl(1.7, 4, 11), .3, .7, -.05, .05); C[s] = base; R[s] = np.clip(r, .06, .97); H[s] = (h + (cl(36, 3, 12) - .5) * c['fine'] * (1 if c['photo'] else 1.6)) * c['bump'] * c['depth'] * 4 * 1.5
    full = lambda v: (lambda o: (o.__setitem__(K, v), o)[1])(np.zeros((S, S) + v.shape[1:], np.float32)); hi = full(H); dn = full(dpx); mk = K.astype(np.float32); o = full(np.concatenate([np.where(C <= .0031308, C * 12.92, 1.055 * np.maximum(C, 1e-9) ** (1 / 2.4) - .055), np.ones((len(C), 1))], 1))
    def grad(ax): # only between pixels that both belong to a piece
        a, b = np.roll(hi, -1, ax), np.roll(hi, 1, ax); ma, mb = np.roll(mk, -1, ax), np.roll(mk, 1, ax); return np.where((ma > 0) & (mb > 0), (a - b) / 2, np.where(ma > 0, a - hi, np.where(mb > 0, hi - b, 0))) * mk
    nx, ny = -grad(1) * dn, -grad(0) * dn; ln = np.sqrt(nx * nx + ny * ny + 1); nn = np.dstack([nx / ln * .5 + .5, ny / ln * .5 + .5, .5 / ln + .5, mk]); rr = full(np.concatenate([np.repeat(R[:, None], 3, 1), np.ones((len(R), 1))], 1)); out = {}
    for mode, a, f in (('C', o, files[0]), ('N', nn, files[1]), ('R', rr, files[2])):
        a = kit.bleed(A._paint(a[::-1].copy().astype(np.float32), mode)); a = (np.clip(a[..., :3], 0, 1) * 255 + .5).astype(np.uint8); pic = Image.fromarray(a)
        if mode == 'R': pic = pic.convert('L').resize((A.rsize,) * 2, Image.BOX if S >= A.rsize else Image.BILINEAR)
        pic.save(f, **(dict(quality=93, subsampling=0) if f.endswith('.jpg') else dict(optimize=True)))
    print('  painted', A.name, S, flush=True)
def cull(A, kit):
    """gives {name: (worth of every triangle, numbers of hidden ones)}"""
    g = np.pi * (3 - np.sqrt(5)); i = np.arange(48); y = 1 - (i + .5) / 24; D = np.stack([np.sqrt(1 - y * y) * np.cos(g * i), y, np.sqrt(1 - y * y) * np.sin(g * i)], 1); out = {}; B = np.array([[.34, .33, .33], [.8, .1, .1], [.1, .8, .1], [.1, .1, .8]])
    for gr in dict.fromkeys(A.grp.values()):
        N = [n for n in A.obs if A.grp[n] == gr]; arr = {n: A._arrays(A.obs[n])['p'] for n in N}; al = [q for n in N if n not in A.moving for q in ([arr[n]] + ([arr[n][:, ::-1] * np.array([-1, 1, 1])] if n in A.mirror else []))]; T = Tree(np.concatenate(al) if al else np.zeros((0, 3, 3)))
        for n in N:
            p = arr[n]; low = -1e9 if n in A.float or not A.ground else float(p[..., 1].min()); fn = np.cross(p[:, 1] - p[:, 0], p[:, 2] - p[:, 0]); ar = np.linalg.norm(fn, axis=1); fn = fn / np.maximum(ar[:, None], 1e-12); pts = np.einsum('kj,tjc->tkc', B, p); seen, up = T.visible(pts.reshape(-1, 3), np.repeat(fn, 4, 0), D, low); seen = seen.reshape(-1, 4).sum(1); w = np.clip(.42 + 1.5 * up.reshape(-1, 4).mean(1), 0, 1); dead = []
            if n not in A.open and n not in A.moving:
                for t in np.nonzero(seen == 0)[0]: k = min(18, int(np.sqrt(ar[t] / 2) / .16) + 1); q = np.array([((i_ + .5) / (k + 1), (j + .5) / (k + 1)) for i_ in range(k + 1) for j in range(k + 1 - i_)]); x = q[:, :1] * p[t, 0] + q[:, 1:] * p[t, 1] + (1 - q.sum(1, keepdims=True)) * p[t, 2]; s, _ = T.visible(x, np.repeat(fn[t][None], len(x), 0), D, low); s.sum() == 0 and dead.append(int(t))
            out[n] = (w, dead)
    return out
