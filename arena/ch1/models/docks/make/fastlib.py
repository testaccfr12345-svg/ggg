# numpy front of fast.c (compiled into the work folder when it is missing or older)
import ctypes, os, subprocess
from base import HERE, WORK, np
SO, C = WORK + '/fast.so', HERE + '/fast.c'
if not os.path.exists(SO) or os.path.getmtime(SO) < os.path.getmtime(C):
    subprocess.run(['gcc', '-O3', '-march=native', '-ffast-math', '-fopenmp', '-shared', '-fPIC', '-o', SO, C, '-lm'], check=True)
lib = ctypes.CDLL(SO); V = lambda a: a.ctypes.data_as(ctypes.c_void_p); I, F, D, U = ctypes.c_int, ctypes.c_float, ctypes.c_double, ctypes.c_uint32


def raster(W, H, xy, iz, grow=0.):
    """xy (n,3,2) pixels, iz (n,3) 1/depth or any number that is bigger when nearer, None = flat (first triangle wins)"""
    n = len(xy); xy = np.ascontiguousarray(xy, float); flat = iz is None; z = np.zeros((n, 3)) if flat else np.ascontiguousarray(iz, float); t = np.full((H, W), -1, np.int32); b1, b2, zb = (np.zeros((H, W), np.float32) for _ in range(3))
    lib.raster(I(W), I(H), I(n), V(xy), V(z), I(int(flat)), D(grow), V(t), V(b1), V(b2), V(zb)); return dict(id=t, b1=b1, b2=b2, zb=zb)


def fbm(p, freq, oct=4, gain=.5, seed=0):
    """about 0..1, middle .5"""
    p = np.ascontiguousarray(p, np.float32); f = (freq,) * 3 if np.isscalar(freq) else freq; o = np.empty(len(p), np.float32); lib.fbm(I(len(p)), V(p), F(f[0]), F(f[1]), F(f[2]), I(oct), F(gain), U(seed), V(o)); return np.clip(o * .85 + .5, 0, 1)


def worley(p, freq, seed=0):
    p = np.ascontiguousarray(p, np.float32); f = (freq,) * 3 if np.isscalar(freq) else freq; a, b, r = (np.empty(len(p), np.float32) for _ in range(3)); lib.worley(I(len(p)), V(p), F(f[0]), F(f[1]), F(f[2]), U(seed), V(a), V(b), V(r)); return a, b, r


def sample(img, u, v):
    img = np.ascontiguousarray(img, np.float32); H, W = img.shape[:2]; ch = 1 if img.ndim == 2 else img.shape[2]; u, v = np.ascontiguousarray(u, np.float32), np.ascontiguousarray(v, np.float32); o = np.empty((len(u), ch), np.float32)
    lib.sample(I(len(u)), V(u), V(v), V(img), I(H), I(W), I(ch), V(o)); return o[:, 0] if img.ndim == 2 else o


def shadow(tri, P, N, rays=24, R=1.3, r=.22):
    tri, P, N = (np.ascontiguousarray(a, np.float32) for a in (tri, P, N)); a, b = np.empty(len(P), np.float32), np.empty(len(P), np.float32); lib.shadow(I(len(tri)), V(tri), I(len(P)), V(P), V(N), I(rays), F(R), F(r), V(a), V(b)); return a, b


def border(P, g, first, seg):
    P, seg = np.ascontiguousarray(P, np.float32), np.ascontiguousarray(seg, np.float32); g, first = np.ascontiguousarray(g, np.int32), np.ascontiguousarray(first, np.int32); n = len(P); d, d2 = np.empty(n, np.float32), np.empty(n, np.float32); w, w2 = np.empty(n, np.int32), np.empty(n, np.int32)
    lib.border(I(n), V(P), V(g), V(first), V(seg), V(d), V(w), V(d2), V(w2)); return d, w, d2, w2


def pack(pieces, S=1024, margin=3, start=None, show=True):
    """pieces = [triangles (n,3,2) in studs]. Returns (scale, [(quarter turns, x, y)]): pixel = turned(p) * scale + (x, y). Big pieces first, small ones fall into the gaps"""
    lib.place_piece.restype = I; W = (S + 63) // 64; full = lambda t: float((raster(*(np.ceil(np.ptp(t.reshape(-1, 2), axis=0) * 24).astype(int) + 2).tolist(), (t - t.reshape(-1, 2).min(0)) * 24 + 1, None)['id'] >= 0).sum()) / 576   # pieces that lie on each other count once
    area = [full(t) for t in pieces]
    turned = lambda t, q: t if q == 0 else np.stack([-t[..., 1], t[..., 0]], -1) if q == 1 else -t if q == 2 else np.stack([t[..., 1], -t[..., 0]], -1)
    ext = [np.ptp(t.reshape(-1, 2), axis=0) for t in pieces]; order = sorted(range(len(pieces)), key=lambda i: -(max(ext[i]) * 1.0 + min(ext[i]) * 2.0)); pad = margin / 2

    def mask(t, k, q):
        p = turned(t, q) * k; lo = p.reshape(-1, 2).min(0) - pad; w, h = np.ceil(p.reshape(-1, 2).max(0) + pad - lo).astype(int) + 1
        if w > S or h > S: return None
        r = raster(int(w), int(h), p - lo, None, grow=pad)['id'] >= 0; b = np.zeros((h, W * 64), np.uint8); b[:, :w] = r; m = np.packbits(b, axis=1, bitorder='little').view(np.uint64).reshape(h, W).copy(); return m, int(w), int(h), lo

    def attempt(k):
        occ = np.zeros((S, W), np.uint64); out = [None] * len(pieces); x, y = ctypes.c_int(), ctypes.c_int()
        for i in order:
            best = None
            for q in ((0, 1, 2, 3) if area[i] * k * k > 1500 else (0, 1)):
                m = mask(pieces[i], k, q)
                if m is None: continue
                if lib.place_piece(I(S), V(occ), I(m[1]), I(m[2]), V(m[0]), ctypes.byref(x), ctypes.byref(y), I(0)):
                    c = (y.value + m[2]) * 1.0 + x.value * .02
                    if best is None or c < best[0]: best = (c, q, m)
            if best is None: return None
            _, q, m = best; lib.place_piece(I(S), V(occ), I(m[1]), I(m[2]), V(m[0]), ctypes.byref(x), ctypes.byref(y), I(1)); out[i] = (q, x.value - m[3][0], y.value - m[3][1])
        return out
    k = start or (S * S * .80 / max(sum(area), 1e-9)) ** .5; good = None; lo, hi = 0, None
    for _ in range(14):
        o = attempt(k)
        if o: good = (k, o); lo = k; k = k * 1.07 if hi is None else (lo + hi) / 2
        else: hi = k; k = k * .95 if not lo else (lo + hi) / 2
        if lo and hi and hi / lo < 1.012: break
    if show: print('packed', len(pieces), 'pieces, filled', round(sum(area) * good[0] ** 2 / S / S, 3), 'scale', round(good[0], 1), flush=True)
    return good
