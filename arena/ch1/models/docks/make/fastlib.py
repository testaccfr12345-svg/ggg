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
