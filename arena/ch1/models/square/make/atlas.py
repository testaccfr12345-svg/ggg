"""atlas.py: one picture sheet (colour, normal, roughness) for a family of things: packs the charts, finds place, light and edges of every pixel, paints."""
import hashlib, json, math, os, sys, time
import numpy as np
HERE = os.path.dirname(os.path.abspath(__file__))
DRY = bool(os.environ.get('SQ_DRY'))   # only shapes and packing, to find mistakes quickly
WORK = os.environ.get('SQ_WORK', '/tmp/claude-0/s/397983799441/scratchpad/work_models/square')
sys.path.append(WORK + '/lib')
sys.dont_write_bytecode = True
import fast
from geo import Shape, unit as nz
from scipy import ndimage as ndi
from PIL import Image

OUT = os.path.dirname(HERE)
SRC = WORK + '/src'
F = np.float32
lin = lambda c: np.where(np.asarray(c, F) <= .04045, np.asarray(c, F) / 12.92, ((np.asarray(c, F) + .055) / 1.055) ** 2.4).astype(F)
srgb = lambda c: np.where(c <= .0031308, c * 12.92, 1.055 * np.clip(c, 0, None) ** (1 / 2.4) - .055)
L3 = lambda c: lin(np.asarray(c, F) / 255)
lum = lambda c: c @ np.array([.2126, .7152, .0722], F)


def step(x, a, b):
    t = np.clip((x - a) / (b - a), 0, 1); return t * t * (3 - 2 * t)


def mix(a, b, k):
    k = np.asarray(k, F); return a + (np.asarray(b, F) - a) * (k[..., None] if k.ndim and np.ndim(a) == k.ndim + 1 else k)


# ---------------------------------------------------------------- photos (CC0)
UPRIGHT = {'rough_wood', 'weathered_planks', 'old_planks_02', 'worn_planks', 'japanese_camphor_bark', 'worn_corrugated_iron', 'rusty_corrugated_iron'}   # grain runs up in the photo, along the part in our charts
_ph = {}


def photo(name):
    """colour (light values), height 0..1, roughness 0..1"""
    if name not in _ph:
        kind, a = name.split(':') if ':' in name else ('pht', name)
        if kind == 'pht': f = {k: f'{SRC}/pht/{a}/{k}.jpg' for k in 'CHR'}
        elif kind == 'acg': f = {k: f'{SRC}/acg/{a}/{a}_1K-JPG_{q}.jpg' for k, q in (('C', 'Color'), ('H', 'Displacement'), ('R', 'Roughness'))}
        elif kind == 'file': f = {'C': a, 'H': '', 'R': ''}
        g = {}
        for k in 'CHR':
            if os.path.exists(f[k]): im = Image.open(f[k]).convert('RGB' if k == 'C' else 'L'); g[k] = np.asarray(im.resize((1024, 1024), Image.LANCZOS) if im.size[0] != 1024 or im.size[1] != 1024 else im, F) / 255
        c = lin(g['C']); h = g.get('H'); h = lum(c) if h is None else h; r = g.get('R'); r = np.full(h.shape, .6, F) if r is None else r
        lo, hi = np.percentile(h, [1, 99]); _ph[name] = np.dstack([c, np.clip((h - lo) / max(hi - lo, 1e-4), 0, 1), r]).astype(F), c.reshape(-1, 3).mean(0)
    return _ph[name]


class G:
    """all pixels of one material"""
    def __init__(s, a, m):
        s.a, s.m = a, m; s.p, s.n, s.q = a.P[m], a.N[m], a.Q[m]; s.ao, s.ex, s.cv = a.AO[m], a.EX[m], a.CV[m]; s.ch, s.un = a.CH[m], a.UN[m]
        s.s = a.seeds[s.ch]; s.size = len(s.p); s.sc = a.usc[s.un]; s.w = a.cw[s.ch]; s.h = a.ch_h[s.ch]

    def noise(s, f, o=4, seed=0, st=(1, 1, 1), q=False):
        k = 1 / s.sc[:, None]                                                  # small things have small spots
        if q: p = np.concatenate([s.q * k, s.s[:, None] * 91], 1).astype(np.float64)
        else: p = (s.p * k).astype(np.float64)
        return fast.fbm(p, f * st[0], f * st[1], f * st[2], o, seed)

    def cells(s, f, seed=0, q=False):
        p = np.concatenate([s.q, s.s[:, None] * 91], 1) if q else s.p; return fast.cells(p.astype(np.float64), f, seed)

    def seams(s, f, seed=0, st=(1, 1, 1), q=False):
        k = 1 / s.sc[:, None]; p = np.concatenate([s.q * k, s.s[:, None] * 91], 1) if q else s.p * k; return fast.seams((p * np.array(st)).astype(np.float64), f, seed)

    def photo(s, name, tile, by='q', turn=False, st=(1, 1)):
        """by q: along the chart (grain runs along the long side), by p: around the thing in space"""
        im, mean = photo(name); tile = tile * s.sc
        if by == 'q':
            u, v = s.q[:, 0] / tile / st[0] + s.s * 7.31, s.q[:, 1] / tile / st[1] + s.s * 3.17
            if turn != (name in UPRIGHT): u, v = v, u
            r = fast.sample(im, u.astype(np.float64), -v.astype(np.float64), True)
        else:
            w = np.abs(s.n) ** 5; w /= w.sum(1, keepdims=True); r = 0
            for k, (a, b) in enumerate(((2, 1), (0, 2), (0, 1))): r = r + fast.sample(im, (s.p[:, a] / tile + .13 * k).astype(np.float64), (-s.p[:, b] / tile + .29 * k).astype(np.float64), True) * w[:, k:k + 1]
        return r[:, :3], r[:, 3], r[:, 4], mean


class Atlas:
    def __init__(s, name, size=1024, pad=2, maxd=120, rsize=512, metal=False, alpha=False, seed=1, nsize=None, maps='CNR'):
        s.name, s.size, s.pad, s.maxd, s.rsize, s.metal, s.alpha, s.seed = name, size, pad, maxd, rsize, metal, alpha, seed; s.nsize = nsize or size
        s.maps = maps; s.c = []; s.shared = {}; s.units = {}; s.dec = []; s.pics = {}; s.done = False; s.lit = {}

    # ---- called by the shapes
    def new_chart(s, w, h, mat, d, shape): s.c.append(dict(w=max(float(w), 1e-3), h=max(float(h), 1e-3), mat=mat, d=d, kind='c')); return len(s.c) - 1

    def swatch(s, mat, shape):
        k = ('sw', mat)
        if k not in s.shared: s.c.append(dict(w=1., h=1., mat=mat, d=1, kind='sw', px=(10, 10))); s.shared[k] = len(s.c) - 1
        return s.shared[k]

    def pic(s, name, px, C, N=None, R=None, M=None, A=None, py=None, at=None):
        """a finished picture (h,w,3 light values) in its own field; its faces use coordinates 0..1"""
        s.c.append(dict(w=1., h=1., mat='pic:' + name, d=1, kind='pic', px=(px, py or px), C=C, N=N, R=R, M=M, A=A, at=at)); s.pics[name] = len(s.c) - 1; return len(s.c) - 1

    def unit(s, name, w=1.0, crease=42, ground=None, reach=2.5, sc=1.0):
        u = Shape(s, name, w, crease); u.ground = ground; u.reach = reach; u.sc = sc; s.units[name] = u; return u

    def part(s, w=1.0, crease=42): return Shape(s, '', w, crease)

    def decal(s, unit, img, at, right, up, size, **k):
        """a drawn picture laid on a unit: img = (h,w,4) sRGB 0..1 with alpha; k: rough, h (height in studs), depth, side, mode"""
        s.dec.append(dict(unit=unit, img=img, at=np.asarray(at, float), r=nz(right), u=nz(up), size=size, **k))

    # ---- picture places
    def pack(s):
        S = s.size; n = len(s.c)
        used = np.zeros(n, bool)
        for u in s.units.values(): used[np.unique(u.ch)] = True
        ids = [i for i in range(n) if used[i]]
        def rects(d):
            w = np.zeros(n, int); h = np.zeros(n, int)
            for i in ids:
                c = s.c[i]
                if 'px' in c: w[i], h[i] = c['px']
                else: w[i] = min(S - 2 * s.pad, max(3, round(c['w'] * d * c['d']))); h[i] = min(S - 2 * s.pad, max(3, round(c['h'] * d * c['d'])))
            return w, h
        def fit(d):
            w, h = rects(d); W, H = w[ids] + 2 * s.pad, h[ids] + 2 * s.pad
            if (W * H).sum() > S * S: return None
            best = None
            for key in (np.maximum(W, H) * 10000 + np.minimum(W, H), np.minimum(W, H) * 10000 + np.maximum(W, H), W * H):
                o = np.argsort(-key, kind='stable'); a = np.maximum(W, H)[o]; b = np.minimum(W, H)[o]; X, Y, T = fast.pack(a, b, S)
                if (X >= 0).all(): return w, h, o, X, Y, T
            return best
        if all(s.c[i].get('at') for i in ids):   # places given by hand
            s.dens = 1.; s.used = used; w, h = rects(1); s.pw, s.ph = w, h; s.x = np.array([(c.get('at') or (0, 0))[0] for c in s.c], float); s.y = np.array([(c.get('at') or (0, 0))[1] for c in s.c], float); s.rot = np.zeros(n, bool); s.cw = np.ones(n, F); s.ch_h = np.ones(n, F); s.kx = w.astype(float); s.ky = h.astype(float); s.seeds = np.random.RandomState(s.seed).rand(n).astype(F); s.fill = float((w * h).sum()) / S / S; return s
        lo, hi = .5, s.maxd; r = fit(hi)
        if r: lo = hi
        else:
            for _ in range(11):
                m = math.sqrt(lo * hi); q = fit(m)
                if q: lo, r = m, q
                else: hi = m
        if not r: raise RuntimeError(s.name + ': does not fit')
        s.dens = lo; w, h, o, X, Y, T = r; s.used = used; s.x = np.zeros(n); s.y = np.zeros(n); s.rot = np.zeros(n, bool); s.pw, s.ph = w, h
        for k, j in enumerate(o):
            i = ids[j]; big = w[i] >= h[i]; t = T[k]                       # a >= b was given to the packer
            s.x[i], s.y[i] = X[k] + s.pad, Y[k] + s.pad; s.rot[i] = (not big) if t == 0 else big
        s.cw = np.array([c['w'] for c in s.c], F); s.ch_h = np.array([c['h'] for c in s.c], F); s.kx = np.array([w[i] / s.c[i]['w'] if used[i] else 1 for i in range(n)]); s.ky = np.array([h[i] / s.c[i]['h'] if used[i] else 1 for i in range(n)])
        s.seeds = np.random.RandomState(s.seed).rand(n).astype(F); s.fill = float((w[ids] * h[ids]).sum()) / S / S; return s

    def px(s, uv, ch):
        """chart coordinates -> pixel place (y down)"""
        a = uv[..., 0] * s.kx[ch][..., None]; b = uv[..., 1] * s.ky[ch][..., None]; r = s.rot[ch][..., None]; x = s.x[ch][..., None]; y = s.y[ch][..., None]; H = s.ph[ch][..., None]
        return np.stack([np.where(r, x + b, x + a), np.where(r, y + a, y + H - b)], -1)

    def uv(s, t):
        """final picture coordinates 0..1, v up"""
        p = s.px(t['uv'], t['chart']) / s.size; return np.stack([p[..., 0], 1 - p[..., 1]], -1)

    # ---- place, direction, edges, light of every pixel
    def survey(s, rays=40, verbose=True):
        if DRY:
            big = sorted([(c['w'] * c['h'] * c['d'] ** 2, i) for i, c in enumerate(s.c) if s.used[i] and c['kind'] == 'c'], reverse=True); tot = sum(a for a, _ in big); print('   most room: ' + ', '.join(f"{s.c[i]['mat']} {s.c[i]['w']:.1f}x{s.c[i]['h']:.1f} {a / tot * 100:.0f}%" for a, i in big[:16]))
        if DRY: print(f'{s.name}: {len(s.units)} units, {int(s.used.sum())} charts, {s.dens:.0f} px per stud, {s.fill * 100:.0f} % full', flush=True); return s
        t0 = time.time(); S = s.size; s.P = np.zeros((S, S, 3), F); s.N = np.zeros((S, S, 3), F); s.N[..., 1] = 1; s.Q = np.zeros((S, S, 2), F); s.CH = np.full((S, S), -1, np.int32); s.MT = np.full((S, S), -1, np.int16); s.UN = np.full((S, S), -1, np.int16); s.EX = np.full((S, S), 9, F); s.CV = np.full((S, S), 9, F); s.AO = np.ones((S, S), F)
        s.usc = np.array([getattr(u, 'sc', 1.0) for u in s.units.values()] + [1.0], F); s.mats = sorted({c['mat'] for c in s.c}); mi = {m: i for i, m in enumerate(s.mats)}; s.tri = {}
        for k, (nm, u) in enumerate(s.units.items()):
            if not u.f: continue
            t = u.tris(); s.tri[nm] = t; es, ee, e0, e1, ek = edges(u)
            px = s.px(t['uv'], t['chart']); keep = np.array([s.c[c]['kind'] != 'sw' for c in t['chart']])
            if not keep.any(): continue
            fast.raster(px[keep], t['pos'][keep], t['nrm'][keep], t['uv'][keep], t['chart'][keep].astype(np.int32), np.array([mi[m] for m in t['mat']], np.int16)[keep], np.full(keep.sum(), k, np.int16), t['face'][keep], es, ee, e0, e1, ek, s.P, s.N, s.Q, s.CH, s.MT, s.UN, s.EX, s.CV)
        for i, c in enumerate(s.c): # swatches and pictures fill their whole field
            if not s.used[i] or c['kind'] == 'c': continue
            x, y = int(s.x[i]), int(s.y[i]); w, h = c['px']; w, h = (h, w) if s.rot[i] else (w, h); free = s.CH[y:y + h, x:x + w] < 0; s.CH[y:y + h, x:x + w] = i; s.MT[y:y + h, x:x + w] = mi[c['mat']]
            yy, xx = np.mgrid[0:h, 0:w]; s.Q[y:y + h, x:x + w] = np.stack([(xx + .5) / w, 1 - (yy + .5) / h], -1) if not s.rot[i] else np.stack([(yy + .5) / h, (xx + .5) / w], -1)
            s.P[y:y + h, x:x + w][free] = 1e6
            if c['kind'] == 'sw': s.P[y:y + h, x:x + w] = np.stack([xx * .31, np.full(xx.shape, 1.5), yy * .31], -1) + i; s.N[y:y + h, x:x + w] = (0, 0, 1); s.AO[y:y + h, x:x + w] = .85
        ln = np.linalg.norm(s.N, axis=2, keepdims=True); s.N /= np.maximum(ln, 1e-6)
        key = hashlib.md5(b''.join([s.CH.tobytes(), s.P.tobytes()] + [np.asarray([u.ground if u.ground is not None else -1e9, u.reach]).tobytes() + (np.asarray(u.shade.v).tobytes() if getattr(u, 'shade', None) else b'') for u in s.units.values()]) + bytes([rays])).hexdigest(); f = f'{WORK}/cache/ao_{key}.npy'
        if os.path.exists(f): s.AO = np.load(f)
        else:
            os.makedirs(WORK + '/cache', exist_ok=True)
            for k, (nm, u) in enumerate(s.units.items()):
                if nm not in s.tri: continue
                m = (s.UN == k) & (s.CH >= 0) & (s.MT >= 0); m[1::2, :] = False; m[:, 1::2] = False
                m |= False; yy, xx = np.nonzero(m)
                if not len(yy): continue
                pos = s.tri[nm]['pos']
                if getattr(u, 'shade', None) is not None: pos = np.concatenate([pos, u.shade.tris()['pos']])
                s.AO[yy, xx] = fast.ao(fast.bvh(pos), s.P[yy, xx].astype(np.float64), s.N[yy, xx].astype(np.float64), rays, u.reach, -1e9 if u.ground is None else u.ground, 7)
            s.AO = spread(s.AO, s.CH); np.save(f, s.AO)
        if verbose: print(f'{s.name}: {len(s.units)} units, {int(s.used.sum())} charts, {s.dens:.0f} px per stud, {s.fill * 100:.0f} % full, {time.time() - t0:.0f} s', flush=True)
        return s

    # ---- colour
    def paint(s, table):
        miss = [m for m in s.__dict__.get('mats', sorted({c['mat'] for c in s.c})) if not m.startswith('pic:') and m not in table]
        if miss: raise KeyError(f'{s.name}: no surface called {miss}')
        if DRY: return s
        t0 = time.time(); S = s.size; s.C = np.full((S, S, 3), .2, F); s.R = np.full((S, S), .6, F); s.H = np.zeros((S, S), F); s.M = np.zeros((S, S), F); s.A = np.zeros((S, S), F) if s.alpha else None; NP = {}
        for i, m in enumerate(s.mats):
            k = (s.MT == i) & (s.CH >= 0)
            if not k.any(): continue
            if m.startswith('pic:'):
                c = s.c[s.pics[m[4:]]]; j = s.pics[m[4:]]; x, y = int(s.x[j]), int(s.y[j]); w, h = c['px']; r = s.rot[j]
                fit = lambda a: np.asarray(a) if a.shape[1] == w and a.shape[0] == h else resize(a, w, h)
                tr = (lambda a: np.ascontiguousarray(np.swapaxes(a[::-1], 0, 1))) if r else (lambda a: a)
                W, H_ = (h, w) if r else (w, h); s.C[y:y + H_, x:x + W] = tr(fit(c['C']))
                if c['R'] is not None: s.R[y:y + H_, x:x + W] = tr(fit(c['R']))
                if c['M'] is not None: s.M[y:y + H_, x:x + W] = tr(fit(c['M']))
                if c['N'] is not None:
                    n = tr(fit(c['N'])) * 2 - 1; n = np.stack([n[..., 1], -n[..., 0], n[..., 2]], -1) if r else n; NP[(y, x, H_, W)] = n   # quarter turn
                if s.alpha: s.A[y:y + H_, x:x + W] = 1 if c['A'] is None else tr(fit(c['A']))
                continue
            g = G(s, k); fn = table[m]; o = fn(g) if callable(fn) else table['surf'](g, **fn); s.C[k] = o[0]; s.R[k] = o[1]; s.H[k] = o[2]
            if len(o) > 3 and o[3] is not None: s.M[k] = o[3]
            if s.alpha: s.A[k] = o[4] if len(o) > 4 and o[4] is not None else 1
        names = list(s.units)
        for d in s.dec: s._decal(d, names.index(d['unit']) if isinstance(d['unit'], str) else names.index(d['unit'].name))
        sx = np.where(s.rot, s.ky, s.kx); sy = np.where(s.rot, s.kx, s.ky); X, Y = fast.slopes(s.H, s.CH, sx.astype(F), sy.astype(F)); X = np.clip(X, -2.2, 2.2); Y = np.clip(Y, -2.2, 2.2); s.NM = np.dstack([-X, Y, np.ones((S, S), F)])
        for (y, x, h, w), n in NP.items(): s.NM[y:y + h, x:x + w] = n
        s.NM /= np.linalg.norm(s.NM, axis=2, keepdims=True); print(f'{s.name}: painted in {time.time() - t0:.0f} s', flush=True); return s

    def _decal(s, d, k):
        m = (s.UN == k) & (s.CH >= 0); p = s.P[m] - d['at'].astype(F); nn = np.cross(d['r'], d['u']); a, b, c = p @ d['r'].astype(F), p @ d['u'].astype(F), p @ nn.astype(F); w, h = d['size']
        ok = (np.abs(a) <= w / 2) & (np.abs(b) <= h / 2) & (np.abs(c) <= d.get('depth', .12)) & (s.N[m] @ nn.astype(F) > d.get('side', .45))
        if not ok.any(): print('   decal hits nothing on', d['unit']); return
        yy, xx = np.nonzero(m); yy, xx = yy[ok], xx[ok]; im = d['img'].astype(F); q = fast.sample(im, (a[ok] / w + .5).astype(np.float64), (.5 - b[ok] / h).astype(np.float64), False); al = q[:, 3] * d.get('alpha', 1)
        col = lin(np.clip(q[:, :3], 0, 1)); sh = .55 + .45 * s.AO[yy, xx]
        if d.get('mode') == 'mul': s.C[yy, xx] *= 1 - al[:, None] * (1 - col)
        else: s.C[yy, xx] = mix(s.C[yy, xx], col * sh[:, None], al)
        if 'rough' in d: s.R[yy, xx] = s.R[yy, xx] * (1 - al) + d['rough'] * al
        if 'metal' in d: s.M[yy, xx] = s.M[yy, xx] * (1 - al) + d['metal'] * al
        if 'h' in d: s.H[yy, xx] += d['h'] * al
        if im.shape[2] > 4: s.H[yy, xx] += q[:, 4] * d.get('relief', .02)

    # ---- files
    def save(s, folder=None):
        if DRY: return s
        folder = folder or OUT + '/tex'; os.makedirs(folder, exist_ok=True); bad = s.CH < 0; ij = ndi.distance_transform_edt(bad, return_distances=False, return_indices=True); f = lambda a: a[ij[0], ij[1]]
        C = np.clip(srgb(f(s.C)), 0, 1); rnd = np.random.RandomState(3).rand(*C.shape[:2], 1) - .5; C8 = np.clip(C * 255 + .5 + rnd * .6, 0, 255).astype(np.uint8)
        if s.alpha: C8 = np.dstack([C8, (np.clip(np.where(bad, 0, s.A), 0, 1) * 255 + .5).astype(np.uint8)])
        N = f(s.NM); N /= np.linalg.norm(N, axis=2, keepdims=True); N8 = ((N * .5 + .5) * 255 + .5).astype(np.uint8); R8 = (np.clip(f(s.R), .04, 1) * 255 + .5).astype(np.uint8); n = f'{folder}/T_{s.name}_'
        put(Image.fromarray(C8), n + 'C.png'); i = Image.fromarray(N8)
        if 'N' in s.maps: put(i.resize((s.nsize,) * 2, Image.LANCZOS) if s.nsize != s.size else i, n + 'N.png')
        if 'R' in s.maps: put(Image.fromarray(R8).resize((s.rsize, s.rsize), Image.LANCZOS), n + 'R.png')
        if s.metal: put(Image.fromarray((np.clip(f(s.M), 0, 1) * 255 + .5).astype(np.uint8)).resize((s.rsize, s.rsize), Image.LANCZOS), n + 'M.png')
        return s


def put(im, f): im.save(f, optimize=True)


def resize(a, w, h):
    a = np.asarray(a, F); q = [np.asarray(Image.fromarray(a[..., k] if a.ndim == 3 else a, 'F').resize((w, h), Image.LANCZOS if w < a.shape[1] else Image.BICUBIC)) for k in range(a.shape[2] if a.ndim == 3 else 1)]
    return np.stack(q, -1) if a.ndim == 3 else q[0]


def spread(A, CH):
    """light was measured on every fourth pixel: fill the rest softly inside of each chart"""
    S = A.shape[0]; know = np.zeros(CH.shape, bool); know[::2, ::2] = CH[::2, ::2] >= 0; val = np.where(know, A, 0).astype(F); ws = np.zeros(CH.shape, F); vs = np.zeros(CH.shape, F)
    for dy in range(-2, 3):
        for dx in range(-2, 3):
            w = math.exp(-(dx * dx + dy * dy) / 3.0); a = np.roll(np.roll(val, dy, 0), dx, 1); k = np.roll(np.roll(know, dy, 0), dx, 1) & (np.roll(np.roll(CH, dy, 0), dx, 1) == CH); ws += w * k; vs += a * k * w
    ok = ws > 0; out = np.where(ok, vs / np.maximum(ws, 1e-6), 1).astype(F); no = ~ok & (CH >= 0)
    if no.any(): ij = ndi.distance_transform_edt(~ok, return_distances=False, return_indices=True); out[no] = out[ij[0], ij[1]][no]
    return out


def edges(u, sharp=28):
    """sharp edges of every face: +1 sticks out (gets worn), -1 goes in (gets dirty)"""
    v = np.asarray(u.v, float); span = max(float(np.ptp(v, axis=0).max()), 1e-6); _, w = np.unique(np.round(v / span * 40000).astype(np.int64), axis=0, return_inverse=True); w = w.reshape(-1); nn, cc = [], []
    for f in u.f:
        q = v[list(f)]; n = np.zeros(3)
        for i in range(1, len(q) - 1): n += np.cross(q[i] - q[0], q[i + 1] - q[0])
        nn.append(n / max(np.linalg.norm(n), 1e-12)); cc.append(q.mean(0))
    by = {}; es, ee, a, b, own = [], [], [], [], []
    for k, f in enumerate(u.f):
        es.append(len(a))
        for i in range(len(f)): p, q = f[i], f[(i + 1) % len(f)]; a.append(p); b.append(q); own.append(k); by.setdefault((min(w[p], w[q]), max(w[p], w[q])), []).append(len(a) - 1)
        ee.append(len(a))
    ek = np.zeros(len(a), np.int8); cs = math.cos(math.radians(sharp))
    for l in by.values():
        if len(l) == 1: ek[l[0]] = 1; continue
        for x in l:
            back = True
            for y in l:
                if own[x] == own[y] or w[a[x]] != w[b[y]]: continue   # neighbours run along the edge the other way round
                i, j = own[x], own[y]; c = nn[i] @ nn[j]
                if c < -.95: continue                                 # the back of a thin sheet
                back = False
                if c < cs:
                    d = nn[i] @ (cc[j] - v[a[x]]); s_ = 1 if d < 0 else -1
                    ek[x] = s_ if ek[x] == 0 else max(ek[x], s_)
            if back: ek[x] = 1
    return np.array(es), np.array(ee), v[a], v[b], ek
