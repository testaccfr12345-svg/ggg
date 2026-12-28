# Paints the picture sets of the dock models: takes the buffers of kit.py (place, direction, chart, shadow, edges of every pixel) and lays
# surfaces over each other like in real life: material, paint, chips, rust that runs down, scratches, grime, salt dust, stencils.
# The grain comes from CC0 photos (CREDITS_docks.md). Colours are given like in a paint program (0..255).
import os, sys
import base
from base import SRC, TEX, WORK, np
import fastlib as fl
from PIL import Image, ImageDraw, ImageFont
import scipy.ndimage as nd
from scipy.spatial import cKDTree

lin = lambda c: np.where(np.asarray(c, float) / 255 <= .04045, np.asarray(c, float) / 255 / 12.92, ((np.asarray(c, float) / 255 + .055) / 1.055) ** 2.4).astype(np.float32)
srgb = lambda a: np.where(a <= .0031308, a * 12.92, 1.055 * np.clip(a, 1e-9, None) ** (1 / 2.4) - .055)
step = lambda x, a, b: (lambda t: t * t * (3 - 2 * t))(np.clip((x - a) / np.where(np.abs(np.asarray(b - a, float)) < 1e-9, 1e-9, np.asarray(b - a, float)), 0, 1))
LUM = np.array([.2126, .7152, .0722], np.float32)
PH = lambda a, k='diff': f'{SRC}/{a}/{a}_{k}_1k.jpg'
ACG = lambda a, k='Color': f'{SRC}/acg_{a}/{a}_1K-JPG_{k}.jpg'
_pic = {}


class Pic:
    """a photo with its smaller copies, so that it does not flicker. data = numbers, not colours"""
    def __init__(s, a): s.lv = [a.astype(np.float32)]
    def level(s, i):
        while len(s.lv) <= i:
            a = s.lv[-1]
            if min(a.shape[:2]) <= 8: return a
            h, w = a.shape[0] // 2 * 2, a.shape[1] // 2 * 2; a = a[:h, :w]; s.lv.append((a[::2, ::2] + a[1::2, ::2] + a[::2, 1::2] + a[1::2, 1::2]) / 4)
        return s.lv[i]
    def mean(s): return s.level(5).mean((0, 1))


def pic(path, data=False, blur=0, fn=None, turn=0):
    k = (path, data, blur, fn.__code__.co_code if fn else None, turn)
    if k not in _pic:
        im = Image.open(path); a = np.asarray(im.convert('L' if data else 'RGB'), np.float32); a = a / 255 if data else lin(a)
        if fn: a = fn(a).astype(np.float32)
        if blur: a = nd.gaussian_filter(a, (blur, blur) + (0,) * (a.ndim - 2), mode='wrap')
        _pic[k] = Pic(np.rot90(a, turn).copy())
    return _pic[k]


h01 = lambda x, s: (np.sin(x * 12.9898 + s * 78.233) * 43758.5453) % 1.0


class Ctx:
    """the pixels of one surface"""
    def __init__(s, T, i): s.T, s.i = T, i; s.P, s.N, s.L, s.ch, s.ao, s.cav, s.edge, s.dens, s.obj = (a[i] for a in (T.P, T.N, T.L, T.ch, T.ao, T.cav, T.edge, T.dens, T.obj)); s.n = len(i); s.px = float(np.median(s.dens)) if s.n else 50
    def fbm(s, freq, oct=4, seed=0, gain=.5, at=None): return fl.fbm(s.P if at is None else s.P + np.float32(at), freq, oct, gain, seed)
    def lvl(s, p, tile): return p.level(max(0, int(round(np.log2(max(1., p.lv[0].shape[1] / tile / s.px))))))
    def tri(s, p, tile, seed=0, at=None):
        """photo thrown on from three sides, y stays up"""
        P = s.P if at is None else s.P + np.float32(at); a = s.lvl(p, tile); w = np.abs(s.N) ** 6; w /= w.sum(1, keepdims=True); out = np.zeros((s.n,) + a.shape[2:], np.float32); o1, o2 = seed * .371 % 1, seed * .713 % 1
        for ax, (u, v) in enumerate(((2, 1), (0, 2), (0, 1))):
            k = np.nonzero(w[:, ax] > .03)[0]
            if len(k): q = fl.sample(a, P[k, u] / tile + o1 + ax * .31, P[k, v] / tile + o2); out[k] += q * (w[k, ax][:, None] if q.ndim > 1 else w[k, ax])
        return out / np.maximum(1 - np.where(w <= .03, w, 0).sum(1), .5).reshape((-1,) + (1,) * (out.ndim - 1))
    def loc(s, p, tile, seed=0, rnd=True, sw=False):
        """photo along the part: every chart gets its own piece of it. sw: photo grain runs up, so u and v change"""
        a = s.lvl(p, tile if np.isscalar(tile) else tile[0]); t = (tile, tile) if np.isscalar(tile) else tile; u, v = s.L[:, 0] / t[0], s.L[:, 1] / t[1]
        if rnd: u = u + h01(s.ch, 1.3 + seed); v = v + h01(s.ch, 2.9 + seed)
        return fl.sample(a, v, u) if sw else fl.sample(a, u, v)
    def rnd(s, k=0): return h01(s.ch, 5.1 + k).astype(np.float32)


CHIP = lambda: pic(ACG('PaintedMetal010', 'Roughness'), True, 0, lambda a: step(a, .45, .75) * .55 + nd.gaussian_filter(step(a, .45, .75), 7, mode='wrap') * .6)
CHIP2 = lambda: pic(ACG('PaintedMetal014', 'Roughness'), True, 0, lambda a: step(a, .5, .8) * .5 + nd.gaussian_filter(step(a, .5, .8), 6, mode='wrap') * .5)
SCUFF = lambda: pic(ACG('PaintedMetal004', 'Opacity'), True)
SCR2, SCR3 = lambda: pic(ACG('Scratches002', 'Opacity'), True), lambda: pic(ACG('Scratches003', 'Opacity'), True)
STREAK = lambda: pic(ACG('SurfaceImperfections003', 'Opacity'), True); BLOT = lambda: pic(ACG('SurfaceImperfections015', 'Opacity'), True); SPOTS = lambda: pic(ACG('SurfaceImperfections013', 'Opacity'), True)
RUST = lambda i=9: pic(ACG({6: 'Rust006', 9: 'Rust009', 10: 'Rust010'}[i]))
SALT = (206, 203, 194)


class Coat:
    """layers on one surface: C colour (light values), R roughness, H height in studs"""
    def __init__(s, c, col, rough=.5): s.c = c; s.C = np.tile(lin(col), (c.n, 1)) if np.ndim(col) == 1 else np.array(col, np.float32); s.R = np.full(c.n, rough, np.float32); s.H = np.zeros(c.n, np.float32); s.F = None
    def mul(s, k): s.C *= k if np.ndim(k) != 1 or len(np.shape(k)) == 0 or len(k) == 3 else np.asarray(k)[:, None]; return s
    def over(s, m, col, rough=None, dh=0):
        m = np.asarray(m, np.float32); col = lin(col) if np.ndim(col) == 1 and len(col) == 3 else col; s.C += (col - s.C) * m[:, None]
        if rough is not None: s.R += (rough - s.R) * m
        s.H += m * dh; return s
    def photo(s, p, tile, mix=.7, seed=0, local=False, colour=False, sw=False, h=0, rnd=True):
        """grain of a photo, its own mean taken out, so the colour stays"""
        q = (s.c.loc(p, tile, seed, rnd, sw) if local else s.c.tri(p, tile, seed)); m = p.mean()
        if colour: k = q / m
        else: k = (q @ LUM / float(m @ LUM))[:, None] if q.ndim > 1 else (q / float(m))[:, None]
        s.C *= 1 - mix + mix * k
        if h: s.H += h * ((k.mean(1) if k.shape[1] > 1 else k[:, 0]) - 1)
        return s
    def clouds(s, a=.12, freq=.5, seed=1, tint=None):
        f = s.c.fbm(freq, 4, seed) * 2 - 1
        if tint is None: s.C *= (1 + a * 1.8 * f)[:, None]
        else: s.over(np.clip(f * 1.6, 0, 1) * a, tint)
        s.R += .10 * a / .12 * f * .5; return s
    def field(s, seed, tile, edge, at=None, patch=1.5):
        c = s.c; v = .5 * c.tri(CHIP(), tile, seed, at) + .5 * c.tri(CHIP2(), tile * 1.37, seed + 5, at) + patch * (c.fbm(.42, 4, seed + 11, at=at) - .5)
        return v + edge * c.edge * (.35 + 1.1 * c.fbm(3.1, 3, seed + 4, at=at)) if edge else v
    def chips(s, amount=.3, seed=0, tile=5.5, edge=.9, under='rust', run=.6, halo=.5, drop=.010, primer=None, patch=1.5, runs=(.12, .28, .5, .8, 1.2)):
        """paint that came off: rust (or steel) under it, a brown halo, and rust water that ran down from it"""
        c = s.c; T = 1.02 - amount * .85; v = s.field(seed, tile, edge, patch=patch); m = step(v, T, T + .05); s.chip = m
        if halo: s.over(step(v, T - .22, T) * halo * .55, s.rustcol(seed + 1, .75), .6)
        if run:
            q = np.zeros(c.n, np.float32); up = 1 - np.abs(c.N[:, 1])
            for k in runs: q = np.maximum(q, step(s.field(seed, tile, edge * .5, (0, k, 0), patch), T, T + .08) * np.exp(-k / .75))
            q *= up * (.25 + 1.2 * c.fbm((5.5, .25, 5.5), 3, seed + 8)); s.over(np.clip(q * run, 0, .8), s.rustcol(seed + 2, .62), .62)
        if primer is not None: s.over(step(v, T - .06, T - .01), primer, .6)
        if under == 'rust': u = s.rustcol(seed, 1.0); ur = .82
        else: u = np.tile(lin(under), (c.n, 1)) * (.75 + .5 * c.fbm(6, 3, seed + 9))[:, None]; ur = .42
        s.C += (u - s.C) * m[:, None]; s.R += (ur - s.R) * m; s.H -= drop * m; s.H += drop * .7 * step(v, T - .05, T) * (1 - m)
        if under == 'rust': s.H += m * .006 * (c.fbm(14, 3, seed + 6) - .5)
        return s
    def rustcol(s, seed=0, k=1.):
        c = s.c; a = c.tri(RUST(6), 3.1, seed) * .5 + c.tri(RUST(9), 4.3, seed + 3) * .28; g = (a @ LUM)[:, None]; return ((a - g) * .72 + g) * (np.array([.80, .74, .74], np.float32) * k * (.55 + .8 * c.fbm(1.7, 3, seed + 2))[:, None])
    def rust(s, amount=.5, seed=0, rough=.85, h=.008):
        """thin rust all over, patchy"""
        v = s.c.fbm(1.1, 6, seed + 21, .6); m = step(v + .25 * s.c.edge + .2 * (1 - s.c.cav), .74 - amount * .5, .86 - amount * .42); s.over(m * .92, s.rustcol(seed), rough); s.H += h * m * (s.c.fbm(9, 4, seed + 3) - .4); s.rm = m; return s
    def bare(s, amount=.5, col=(132, 134, 134), seed=0, rough=.34, w=(.25, .75)):
        """edges rubbed down to metal"""
        m = np.clip(s.c.edge * (.2 + 1.5 * s.c.fbm(3.7, 3, seed + 31)), 0, 1); s.over(step(m, w[0] + .3 * (1 - amount), w[1] + .3 * (1 - amount)) * min(1, .5 + amount), col, rough); return s
    def scratch(s, a=.4, col=(150, 150, 148), tile=5, seed=0, rough=.4, scuff=.5, h=-.003):
        c = s.c; k = step(c.fbm(.55, 3, seed + 41), .38, .68); m = np.clip(step(c.tri(SCR2(), tile, seed), .16, .5) * .9 + step(c.tri(SCR3(), tile * .7, seed + 2), .10, .4) * .8, 0, 1) * (.3 + .9 * k)
        if scuff: m = np.maximum(m, step(c.tri(SCUFF(), tile * 1.2, seed + 4), .35, .8) * k * scuff)
        s.over(np.clip(m * a, 0, 1), col, rough); s.H += h * m * a; return s
    def grime(s, a=.5, col=(30, 27, 24), seed=0, streak=.35):
        """dirt in corners and water marks"""
        c = s.c; q = np.clip((1 - c.cav) * 1.1 + (1 - c.ao) * .55, 0, 1) * (.35 + 1.1 * c.fbm(2.3, 4, seed + 51)); s.over(np.clip(q * a * 1.25, 0, .92), col); s.R += np.clip(q * a, 0, 1) * (.72 - s.R) * .8
        if streak: up = 1 - np.abs(c.N[:, 1]); q = c.tri(STREAK(), 6, seed) * up * (.3 + 1.2 * c.fbm(.6, 3, seed + 53)); s.over(np.clip(q * streak * a * 1.6, 0, .8), np.asarray(col) * 1.15); s.R += q * streak * .2
        return s
    def dust(s, a=.5, col=SALT, seed=0, lo=.35, corners=.4):
        """lies on what looks up, thicker in corners. In this warehouse it is salt"""
        c = s.c; u = step(c.N[:, 1], lo, .95); f = c.fbm(1.3, 5, seed + 61, .6); g = c.fbm(17, 2, seed + 62); q = u * step(f + .12 * g + corners * (1 - c.ao), .60 - .42 * a, .95 - .30 * a) * min(1, .35 + a) * (.60 if tuple(col) == SALT else 1); s.over(np.clip(q * (.62 + .5 * g), 0, .95), col, .93); s.H += q * .010 * g; return s
    def foot(s, h=.8, a=.7, col=SALT, seed=0, crust=True, y0=0.):
        """crust that climbs up from the ground"""
        c = s.c; t = (c.P[:, 1] - y0) / h + 1.5 * (c.fbm((1.6, .9, 1.6), 5, seed + 71, .6) - .5); q = step(1 - t, .05, .75); f = c.fbm(11, 3, seed + 72); q *= .62 * step(c.fbm((.55, .9, .55), 3, seed + 73) + .35 * step(-t, -.35, 0), .40, .70) if tuple(col) == SALT else 1; m = np.clip(q * a * (.35 + 1.1 * f), 0, .95); s.over(m, col, .92)   # salt: thin and broken
        if crust: s.H += m * .014 * f
        return s
    def shade(s, a=.55): s.C *= (1 - a * (1 - s.c.ao) - a * .35 * (1 - s.c.cav))[:, None]; return s
    def spots(s, a=.4, col=(60, 52, 44), tile=5, seed=0): s.over(step(s.c.tri(SPOTS(), tile, seed), .25, .7) * a, col); return s
    def grease(s, at, r, a=.6, col=(22, 20, 19), rough=.35):
        d = np.sqrt(((s.c.P - np.float32(at)) ** 2).sum(1)) / r; q = step(1 - d + .5 * (s.c.fbm(3, 4, 81) - .5), 0, .6); s.over(q * a, col, rough); return s


class Set:
    """one picture set"""
    def __init__(s, name):
        z = np.load(f'{WORK}/{name}.npz'); s.name = name; s.ok = z['ok']; s.size = s.ok.shape[0]; s.P, s.N, s.L, s.surf, s.ch, s.obj, s.dens = (z[k] for k in ('P', 'N', 'L', 'surf', 'chart', 'obj', 'dens')); s.names = [str(n) for n in z['names']]; s.objs = [str(n) for n in z['objs']]
        s.ao, s.cav, s.edge, s.bn, s.patch = (z[k] for k in ('ao', 'cav', 'edge', 'bn', 'patch')); s.edge = s.edge * step(s.cav, .45, .75); n = len(s.P); s.C = np.zeros((n, 3), np.float32) + np.float32([.5, 0, .5]); s.R = np.full(n, .6, np.float32); s.H = np.zeros(n, np.float32); s.todo = np.ones(n, bool)
        # soft shadow comes with grain from few rays: calm it a little inside of the picture
        for k, r in (('ao', 1.7), ('cav', .9)): b = np.zeros(s.ok.shape, np.float32); b[s.ok] = getattr(s, k); w = nd.gaussian_filter(s.ok.astype(np.float32), r); setattr(s, k, (nd.gaussian_filter(b, r) / np.maximum(w, .05))[s.ok])
    def on(s, *surf, obj=None, where=None):
        m = np.isin(s.surf, [s.names.index(q) for q in surf if q in s.names])
        if obj is not None: m &= np.isin(s.obj, [i for i, n in enumerate(s.objs) if n in ([obj] if isinstance(obj, str) else obj)])
        if where is not None: m &= where(s.P)
        return Ctx(s, np.nonzero(m)[0])
    def put(s, k): i = k.c.i; s.C[i], s.R[i], s.H[i] = k.C, k.R, k.H; s.todo[i] = False
    def paint(s, table):
        for n, fn in table.items():
            c = s.on(n)
            if c.n: s.put(fn(c))
        left = {s.names[i] for i in np.unique(s.surf[s.todo])}
        if left: print('NOT PAINTED', s.name, left)
    def _near(s, only):
        return np.ones(len(s.P), bool) if only is None else np.isin(s.obj, [i for i, n in enumerate(s.objs) if n in ([only] if isinstance(only, str) else only)])
    def stamp(s, img, at, right, up, w, h=None, depth=.3, col=None, alpha=1., rough=None, dh=0, only=None, worn=0, seed=0, face=.35, surf=None):
        """a picture (RGBA) or a mask (L) + colour, laid on the surface at `at`. right, up = its directions. worn = how much of it is gone"""
        a = np.asarray(img, np.float32) / 255; h = h or w * a.shape[0] / a.shape[1]; r, u = np.float32(right) / np.linalg.norm(right), np.float32(up) / np.linalg.norm(up); n = np.cross(r, u); d = s.P - np.float32(at); x, y = d @ r / w + .5, d @ u / h + .5
        i = np.nonzero((x > 0) & (x < 1) & (y > 0) & (y < 1) & (np.abs(d @ n) < depth) & (s.N @ n > face) & s._near(only) & (True if surf is None else s.surf == s.names.index(surf)))[0]
        if not len(i): print('stamp hits nothing', at); return s
        c = Ctx(s, i); p = Pic(a); q = fl.sample(p.level(max(0, int(round(np.log2(max(1, a.shape[1] / w / c.px) + 1e-6) - .2)))), x[i], y[i]); m = q if q.ndim == 1 else (q[:, 3] if q.shape[1] == 4 else np.ones(len(i), np.float32))
        if worn: m = m * step(c.fbm(2.6, 5, seed + 91, .62) * .55 + .45 * (1 - c.tri(CHIP2(), 3.3, seed)), worn - .10, worn + .12)
        if col is not None or q.ndim > 1: k = lin(col) if col is not None else lin(q[:, :3] * 255); s.C[i] += (k - s.C[i]) * (m * alpha)[:, None]
        if rough is not None: s.R[i] += (rough - s.R[i]) * m
        s.H[i] += dh * m; return s   # alpha is only for the colour
    def seg(s, pts, closed=False, only=None, pad=.3):
        """distance of every pixel to a line through points (pixels far away get 9)"""
        d = np.full(len(s.P), 9., np.float32); ok = s._near(only); q = [np.float32(p) for p in pts]; q = q + q[:1] if closed else q
        for a, b in zip(q, q[1:]):
            i = np.nonzero(ok & ((s.P > np.minimum(a, b) - pad) & (s.P < np.maximum(a, b) + pad)).all(1))[0]; v = b - a; t = np.clip((s.P[i] - a) @ v / max(v @ v, 1e-9), 0, 1); d[i] = np.minimum(d[i], np.linalg.norm(s.P[i] - a - t[:, None] * v, axis=1))
        return d
    def groove(s, pts, w=.045, deep=.03, dark=.75, closed=False, only=None, dirt=.35):
        """gap between two sheets: dark line with a dirty border"""
        d = s.seg(pts, closed, only, .5); m = step(-d, -w, -w * .45); s.H -= m * deep; s.C *= (1 - m * dark)[:, None]; s.R += (.85 - s.R) * m; q = step(-d, -w * 5, -w) * dirt * .6; s.C *= (1 - q * (.4 + .6 * fl.fbm(s.P, 4, 3, .5, 7)))[:, None]; return s
    def weld(s, pts, w=.05, h=.02, only=None):
        d = s.seg(pts, False, only); m = step(-d, -w, 0); s.H += m * h * (.6 + .8 * fl.fbm(s.P, 12, 2, .5, 3)); return s
    def bumps(s, pts, r=.05, h=.02, ring=.4, col=None, only=None, rough=None, rust=0):
        """rivets, screws, bolts"""
        d, _ = cKDTree(np.float32(pts)).query(s.P, distance_upper_bound=r * 4); d = np.where(np.isfinite(d), d, 9) / r; ok = s._near(only); d = np.where(ok, d, 9); m = step(-d, -1.05, -.9); s.H += h * np.sqrt(np.clip(1 - d * d * .9, 0, 1)) * m
        s.C *= (1 - ring * step(-np.abs(d - 1.15), -.35, 0))[:, None]
        if rust: q = step(-d, -3.2, -.9) * rust * fl.fbm(s.P, 5, 3, .5, 9); s.C += (lin((92, 58, 40)) - s.C) * q[:, None]
        if col is not None: s.C += (lin(col) - s.C) * m[:, None]
        if rough is not None: s.R += (rough - s.R) * m
        return s
    def height(s, fn, only=None): i = np.nonzero(s._near(only))[0]; s.H[i] += fn(s.P[i], s.N[i]).astype(np.float32); return s
    def tint(s, fn, only=None):
        """fn(P, N) -> (mask, colour, roughness or None)"""
        i = np.nonzero(s._near(only))[0]; m, col, r = fn(s.P[i], s.N[i]); m = m.astype(np.float32); s.C[i] += (lin(col) - s.C[i]) * m[:, None]
        if r is not None: s.R[i] += (r - s.R[i]) * m
        return s
    def save(s, out=None, rsize=512, bump=1., csize=None, only='CNR', quiet=False):
        ok = s.ok; sz = s.size; _, (iy, ix) = nd.distance_transform_edt(~ok, return_indices=True); full = lambda a: (lambda b: b[iy, ix])((lambda b: (b.__setitem__(ok, a), b)[1])(np.zeros((sz, sz) + a.shape[1:], np.float32))); out = out or s.name; files = {}
        C = np.clip(srgb(full(s.C)), 0, 1); H = full(s.H); D = full(s.dens)
        gx = (np.roll(H, -1, 1) - np.roll(H, 1, 1)) / 2 * D * bump; gy = (np.roll(H, -1, 0) - np.roll(H, 1, 0)) / 2 * D * bump; b = full(s.bn); bz = np.maximum(b[..., 2], .25); n = np.dstack([b[..., 0] / bz - gx, b[..., 1] / bz + gy, np.ones_like(H)]); n /= np.linalg.norm(n, axis=2, keepdims=True); R = np.clip(full(s.R), .05, 1)
        im = lambda a: Image.fromarray((np.clip(a, 0, 1) * 255 + .5).astype(np.uint8)); os.makedirs(TEX, exist_ok=True)
        for k, a, q in (('C', C, csize or sz), ('N', n * .5 + .5, sz), ('R', R, rsize)):
            if k in only: p = im(a); p = p if q == sz else p.resize((q, q), Image.LANCZOS); f = f'{out}_{k}.png'; p.save(f'{TEX}/{f}', optimize=True); files[k] = 'tex/' + f
        old = base.load_list()['textures'].get(out, {}); base.put_textures(out, {**old, **files})
        if not quiet: print('painted', out, {k: os.path.getsize(f'{OUT_}/{v}') // 1024 for k, v in files.items()}, 'KB, mean colour', np.round(C[ok].mean(0) * 255).astype(int), flush=True)


OUT_ = base.OUT
FONT = {'sans': '/usr/share/fonts/truetype/liberation/LiberationSans-Bold.ttf', 'narrow': '/usr/share/fonts/truetype/liberation/LiberationSansNarrow-Bold.ttf', 'mono': '/usr/share/fonts/truetype/liberation/LiberationMono-Bold.ttf', 'reg': '/usr/share/fonts/truetype/liberation/LiberationSans-Regular.ttf'}


def text(lines, size=90, font='sans', gap=.25, align='left', stencil=False, pad=8, track=0, slant=0):
    """white letters on black (a mask). lines = 'A' or ['A', 'B'] or [('A', scale)]. stencil: bridges cut through the letters"""
    L = [(l, 1.) if isinstance(l, str) else l for l in ([lines] if isinstance(lines, str) else lines)]; p = FONT[font] if os.path.exists(FONT[font]) else FONT['sans']; F = [ImageFont.truetype(p, int(size * k)) for _, k in L]
    wide = lambda t, f: sum(f.getlength(c) + track for c in t) if track else f.getlength(t); W = int(max(wide(t, f) for (t, _), f in zip(L, F))) + pad * 2; y = pad; pos = []
    for (t, k), f in zip(L, F): pos.append(y); y += int(size * k * (.76 + gap))
    H = int(y - size * L[-1][1] * gap + pad); im = Image.new('L', (W, H)); d = ImageDraw.Draw(im)
    for (t, k), f, y in zip(L, F, pos):
        x = pad if align == 'left' else (W - wide(t, f)) / 2 if align == 'mid' else W - pad - wide(t, f); top = y - f.getbbox('H')[1]
        if track:
            for c in t: d.text((x, top), c, 255, font=f); x += f.getlength(c) + track
        else: d.text((x, top), t, 255, font=f)
        if stencil:
            x = pad if align == 'left' else (W - wide(t, f)) / 2
            for c in t:
                w = f.getlength(c) + track
                if c in 'ABDOPQRGC0689': d.rectangle([x + w * .46, y - 4, x + w * .46 + size * k * .075, y + size * k * .8], fill=0)
                x += w
    return im
