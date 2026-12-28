"""core.py: shapes made of grids, one picture for all of them, painted directly in numpy.

Everything lives in the space of its R6 block, Roblox axes: studs, y up, FRONT = -z, his right hand = +x, 0 = middle of the block.
A Grid is a sheet P[n, m, 3]: n goes to the RIGHT as you look at it from outside, m goes UP. So the outside is d/dn x d/dm.
A Chart is a rectangle of the picture that belongs to one grid (or to several equal or mirrored ones) + the function that paints it.
Painting needs no slow bake: a chart knows for every pixel where it lies on the body."""
import numpy as np
from PIL import Image, ImageFilter

F = np.float32
SS = 2  # painted two times bigger than the final picture


def hexmix(a, b, t):
    return np.asarray(a, F) * (1 - t) + np.asarray(b, F) * t


def col(c):
    return np.asarray(c, F) / 255


def smooth(x, a, b):
    t = np.clip((x - a) / (b - a), 0, 1)
    return t * t * (3 - 2 * t)


def blur(x, r):
    """gauss, r in pixels. Big radii are done on a small copy"""
    if r < 0.3:
        return x
    k = int(max(1, r // 4))
    h, w = x.shape
    im = Image.fromarray(x.astype(F))
    if k > 1:
        im = im.resize((max(2, w // k), max(2, h // k)), Image.BOX)
    lo, hi = float(x.min()), float(x.max())
    if hi - lo < 1e-9:
        return x.astype(F)
    # Pillow only blurs 8 bit pictures well: three box runs by hand
    q = np.asarray(im, F)
    s = r / k
    b = max(1, int(round(s * 1.0)))
    for ax in (0, 1):
        for _ in range(3):
            q = _box(q, b, ax)
    if k > 1:
        q = np.asarray(Image.fromarray(q).resize((w, h), Image.BICUBIC), F)
    return q


def _box(q, b, ax):
    n = 2 * b + 1
    pad = [(0, 0), (0, 0)]
    pad[ax] = (b + 1, b)
    c = np.cumsum(np.pad(q, pad, mode="edge").astype(np.float64), axis=ax)
    if ax == 0:
        return ((c[n:] - c[:-n]) / n).astype(F)
    return ((c[:, n:] - c[:, :-n]) / n).astype(F)


_TAB = np.random.default_rng(77).random((32, 32, 32)).astype(F)


def noise3(P, freq, seed=0):
    """soft value noise 0..1 of points P[..., 3]"""
    q = P * freq + np.array([13.7, 5.3, 9.1], F) * (seed * 1.37 + 1)
    i = np.floor(q).astype(np.int32)
    f = (q - i).astype(F)
    f = f * f * (3 - 2 * f)
    i &= 31
    j = (i + 1) & 31
    x0, y0, z0, x1, y1, z1 = i[..., 0], i[..., 1], i[..., 2], j[..., 0], j[..., 1], j[..., 2]
    fx, fy, fz = f[..., 0], f[..., 1], f[..., 2]
    T = _TAB
    a = T[x0, y0, z0] * (1 - fx) + T[x1, y0, z0] * fx
    b = T[x0, y1, z0] * (1 - fx) + T[x1, y1, z0] * fx
    c = T[x0, y0, z1] * (1 - fx) + T[x1, y0, z1] * fx
    d = T[x0, y1, z1] * (1 - fx) + T[x1, y1, z1] * fx
    return (a * (1 - fy) + b * fy) * (1 - fz) + (c * (1 - fy) + d * fy) * fz


# ---------------------------------------------------------------- charts and grids
class Chart:
    """w, h in studs. paint(ctx) fills ctx.c / ctx.z / ctx.r. weight = more or fewer pixels per stud"""

    def __init__(self, name, w, h, paint, weight=1.0, squeeze=None):
        self.name, self.w, self.h, self.paint, self.weight = name, float(w), float(h), paint, weight
        # long bands (belt, hat band) may be stored shorter: nobody sees it and the picture has more room for the rest
        long_ = self.w / max(self.h, 1e-6)
        self.squeeze = squeeze or (0.5 if long_ > 12 else 0.62 if long_ > 7 else 1.0)
        self.grid = None  # the grid that gives the places for painting
        self.rect = None
        self.box = None  # the wall it belongs to: knows what lies on it (contact shadows)


class Grid:
    def __init__(self, P, chart, U=None, V=None, mirror=False, A0=0.0, B0=0.0, smooth=46, own=True, flip=False):
        P = np.asarray(P, np.float64)
        self.P, self.chart, self.mirror, self.smooth, self.flip = P, chart, mirror, smooth, flip
        n, m = P.shape[:2]
        if U is None:
            U = arc(P, 0)
        if V is None:
            V = arc(P, 1)
        self.U = (U - U[0]) / max(1e-9, U[-1] - U[0])
        self.V = (V - V[0]) / max(1e-9, V[-1] - V[0])
        self.A0, self.B0 = A0, B0
        if own and chart.grid is None:
            chart.grid = self

    def copy(self, P=None, mirror=None):
        g = Grid.__new__(Grid)
        g.__dict__.update(self.__dict__)
        if P is not None:
            g.P = P
        if mirror is not None:
            g.mirror = mirror
        return g

    def moved(self, M=None, t=(0, 0, 0)):
        P = self.P if M is None else self.P @ np.asarray(M, float).T
        return self.copy(P + np.asarray(t, float))

    def mirrored(self):
        """the same thing for the other arm or leg"""
        return self.copy(self.P * np.array([-1, 1, 1.0]), not self.mirror)

    def tris(self):
        return (self.P.shape[0] - 1) * (self.P.shape[1] - 1) * 2


class Mesh:
    """free triangles on a chart: V[k, 3] places, T[t, 3], UV[k, 2] 0..1 on the picture of the chart"""

    def __init__(self, V, T, UV, chart, mirror=False, smooth=46):
        self.V, self.T, self.UV, self.chart, self.mirror, self.smooth = np.asarray(V, np.float64), np.asarray(T, np.int64), np.asarray(UV, np.float64), chart, mirror, smooth

    def moved(self, M=None, t=(0, 0, 0)):
        V = self.V if M is None else self.V @ np.asarray(M, float).T
        return Mesh(V + np.asarray(t, float), self.T, self.UV, self.chart, self.mirror, self.smooth)

    def mirrored(self):
        return Mesh(self.V * np.array([-1, 1, 1.0]), self.T, self.UV, self.chart, not self.mirror, self.smooth)

    def tris(self):
        return len(self.T)


def arc(P, ax):
    d = np.linalg.norm(np.diff(P, axis=ax), axis=2)
    L = d.mean(1 - ax)
    return np.concatenate([[0], np.cumsum(L)])


def chart_for(name, P, paint, weight=1.0, **k):
    """grid + chart of the right size in one go"""
    c = Chart(name, arc(P, 0)[-1], arc(P, 1)[-1], paint, weight)
    return Grid(P, c, **k)


# ---------------------------------------------------------------- the canvas of one chart
class Ctx:
    """A, B = studs along the picture (A = 0 in the middle, B = 0 at the bottom), P = place on the body, N = outside,
    c colour 0..1, z height in studs, r roughness, px = pixels per stud"""

    def __init__(self, chart, w, h, seed):
        g = chart.grid
        if g is None:  # a small shared picture that lies nowhere: a flat sheet, seen from the front
            a, b = chart.w / 2, chart.h
            g = Grid(np.array([[[a, 0, 0], [a, b, 0]], [[-a, 0, 0], [-a, b, 0]]]), chart)
        self.chart, self.w, self.h = chart, w, h
        self.px = w / chart.w
        self.rng = np.random.default_rng(seed)
        a = (np.arange(w) + 0.5) / w
        b = 1 - (np.arange(h) + 0.5) / h
        self.A = np.broadcast_to(((a - 0.5) * chart.w + g.A0).astype(F)[None], (h, w))
        self.B = np.broadcast_to((b * chart.h + g.B0).astype(F)[:, None], (h, w))
        self.u = np.broadcast_to(a.astype(F)[None], (h, w))
        self.v = np.broadcast_to(b.astype(F)[:, None], (h, w))
        n = normals(g.P)
        self.P = self._lift(g.P, g.U, g.V, a, b)
        N = self._lift(n, g.U, g.V, a, b)
        self.N = N / np.maximum(np.linalg.norm(N, axis=2, keepdims=True), 1e-6)
        self.X, self.Y, self.Z = self.P[..., 0], self.P[..., 1], self.P[..., 2]
        self.c = np.zeros((h, w, 3), F)
        self.z = np.zeros((h, w), F)
        self.r = np.full((h, w), 0.8, F)
        self.shade = 1.0  # how much of the folds is also painted as light and dark
        self.L = chart.w

    @staticmethod
    def _lift(Q, U, V, a, b):
        i = np.clip(np.searchsorted(U, a, "right") - 1, 0, len(U) - 2)
        j = np.clip(np.searchsorted(V, b, "right") - 1, 0, len(V) - 2)
        s = np.clip((a - U[i]) / np.maximum(U[i + 1] - U[i], 1e-9), 0, 1)
        t = np.clip((b - V[j]) / np.maximum(V[j + 1] - V[j], 1e-9), 0, 1)[:, None, None]
        R = Q[i] * (1 - s)[:, None, None] + Q[i + 1] * s[:, None, None]  # (w, m, 3)
        R = R.transpose(1, 0, 2)
        return (R[j] * (1 - t) + R[j + 1] * t).astype(F)

    def noise(self, freq, seed=0, oct=1, warp=None):
        """noise on the body, 0..1, middle .5"""
        out, amp, tot = 0, 1.0, 0
        for o in range(oct):
            f = freq * 2 ** o
            k = int(max(1, min(self.px / (f * 4.5), 32)))
            Q = self.P[k // 2 :: k, k // 2 :: k]
            if warp is not None:
                Q = Q * np.asarray(warp, F)
            n = noise3(Q, f, seed + o * 7)
            if k > 1:
                n = np.asarray(Image.fromarray(n).resize((self.w, self.h), Image.BICUBIC), F)
            out = out + n * amp
            tot += amp
            amp *= 0.5
        return out / tot

    def grain(self, sx, sy, seed=0):
        """fine random grain, blurred sx, sy pixels: threads. middle 0, about -1..1"""
        g = np.random.default_rng(seed + 5).standard_normal((self.h, self.w)).astype(F)
        for s, ax in ((sx, 1), (sy, 0)):
            if s >= 1:
                g = _box(g, int(s), ax)
        return g / max(1e-6, float(g.std()))

    def bl(self, x, studs):
        return blur(x, studs * self.px)

    def tint(self, m, c, k=1.0):
        """paint colour c where mask m"""
        m = np.clip(m * k, 0, 1)[..., None]
        self.c = self.c * (1 - m) + np.asarray(c, F) * m

    def mul(self, m):
        self.c = self.c * (m[..., None] if np.ndim(m) == 2 else m)

    # distances: all in studs
    def window(self, pts, reach):
        """the part of the picture where a line can be seen, None when it lies outside"""
        q = np.asarray(pts, float)
        A0, B0 = float(self.A[0, 0]), float(self.B[-1, 0])
        x0, x1 = int((q[:, 0].min() - reach - A0) * self.px), int((q[:, 0].max() + reach - A0) * self.px) + 2
        y1, y0 = self.h - int((q[:, 1].min() - reach - B0) * self.px), self.h - int((q[:, 1].max() + reach - B0) * self.px) - 2
        x0, y0, x1, y1 = max(0, x0), max(0, y0), min(self.w, x1), min(self.h, y1)
        return None if x1 <= x0 or y1 <= y0 else np.s_[y0:y1, x0:x1]

    def near(self, pts, reach):
        """(window, d, s, side): distance to a line of points, way along it, side. only inside of its window, 9 = far"""
        V = self.window(pts, reach)
        if V is None:
            return None
        pts = np.asarray(pts, F)
        A, B = self.A[V], self.B[V]
        d, s, side = np.full(A.shape, 9.0, F), np.zeros(A.shape, F), np.zeros(A.shape, F)
        y00, x00 = V[0].start, V[1].start
        run = 0.0
        for p, q in zip(pts[:-1], pts[1:]):
            L = float(np.hypot(*(q - p)))
            if L < 1e-6:
                continue
            W = self.window([p, q], reach)
            if W is not None:
                W = np.s_[W[0].start - y00 : W[0].stop - y00, W[1].start - x00 : W[1].stop - x00]
                a, b = A[W] - p[0], B[W] - p[1]
                e = (q - p) / L
                t = np.clip(a * e[0] + b * e[1], 0, L)
                da, db = a - t * e[0], b - t * e[1]
                dd = np.sqrt(da * da + db * db)
                m = dd < d[W]
                d[W] = np.where(m, dd, d[W])
                s[W] = np.where(m, run + t, s[W])
                side[W] = np.where(m, np.sign(e[0] * b - e[1] * a), side[W])
            run += L
        return V, d, s, side

    def path(self, pts, reach=0.12):
        """the same for the whole picture"""
        d, s, side = np.full((self.h, self.w), 9.0, F), np.zeros((self.h, self.w), F), np.zeros((self.h, self.w), F)
        q = self.near(pts, reach)
        if q:
            d[q[0]], s[q[0]], side[q[0]] = q[1:]
        return d, s, side

    def tint_in(self, W, m, c, k=1.0):
        m = np.clip(m * k, 0, 1)[..., None]
        self.c[W] = self.c[W] * (1 - m) + np.asarray(c, F) * m

    def inside(self, pts, soft=0.006):
        """mask of a closed outline (A, B), 1 inside"""
        from PIL import ImageDraw
        A0, B1 = float(self.A[0, 0]), float(self.B[0, 0])
        im = Image.new("L", (self.w, self.h))
        ImageDraw.Draw(im).polygon([((p[0] - A0) * self.px, (B1 - p[1]) * self.px) for p in pts], fill=255)
        m = np.asarray(im, F) / 255
        return blur(m, soft * self.px) if soft else m


def normals(P):
    """outside direction at every point of a grid (closed grids are welded)"""
    n, m = P.shape[:2]
    fn = np.cross(P[1:, :-1] - P[:-1, :-1], P[:-1, 1:] - P[:-1, :-1]) + np.cross(P[1:, 1:] - P[:-1, 1:], P[1:, 1:] - P[1:, :-1])
    N = np.zeros_like(P)
    N[:-1, :-1] += fn
    N[1:, :-1] += fn
    N[:-1, 1:] += fn
    N[1:, 1:] += fn
    if np.abs(P[0] - P[-1]).max() < 1e-6:
        s = N[0] + N[-1]
        N[0] = N[-1] = s
    L = np.linalg.norm(N, axis=2, keepdims=True)
    return N / np.maximum(L, 1e-12)


# ---------------------------------------------------------------- triangles of a piece
def triangles(grids, size):
    """all grids of a piece -> vertices, faces, uv per corner. welded inside a grid, no empty triangles"""
    VV, FF, UV, SM = [], [], [], []
    base = 0
    for g in grids:
        if isinstance(g, Mesh):
            x, y, w, h, turned = g.chart.rect
            U, V = g.UV[:, 0], g.UV[:, 1]
            if turned:
                U, V = 1 - V, U
            uv = np.stack([(x + U * w) / size, 1 - (y + (1 - V) * h) / size], 1)
            T = g.T[:, ::-1] if g.mirror else g.T
            key = np.round(g.V / 2e-5).astype(np.int64)
            _, first, inv = np.unique(key, axis=0, return_index=True, return_inverse=True)
            VV.append(g.V[first])
            FF.append(inv.reshape(-1)[T] + base)
            UV.append(uv[T])
            SM.append(np.full(len(T), g.smooth))
            base += len(first)
            continue
        P = g.P
        n, m = P.shape[:2]
        flat = P.reshape(-1, 3)
        key = np.round(flat / 2e-5).astype(np.int64)
        _, first, inv = np.unique(key, axis=0, return_index=True, return_inverse=True)
        inv = inv.reshape(-1)
        x, y, w, h, turned = g.chart.rect
        U, V = np.meshgrid(g.U, g.V, indexing="ij")
        if turned:
            U, V = 1 - V, U
        uv = np.stack([(x + U * w) / size, 1 - (y + (1 - V) * h) / size], 2).reshape(-1, 2)
        i = np.arange(n - 1)[:, None] * m + np.arange(m - 1)[None]
        a, b, c, d = i, i + m, i + m + 1, i + 1
        # the shorter diagonal
        s1 = np.linalg.norm(flat[a] - flat[c], axis=-1) <= np.linalg.norm(flat[b] - flat[d], axis=-1) + 1e-9
        t1 = np.where(s1[..., None], np.stack([a, b, c], -1), np.stack([a, b, d], -1)).reshape(-1, 3)
        t2 = np.where(s1[..., None], np.stack([a, c, d], -1), np.stack([b, c, d], -1)).reshape(-1, 3)
        T = np.concatenate([t1, t2])
        q = inv[T]
        ok = (q[:, 0] != q[:, 1]) & (q[:, 1] != q[:, 2]) & (q[:, 0] != q[:, 2])
        ar = np.linalg.norm(np.cross(flat[T[:, 1]] - flat[T[:, 0]], flat[T[:, 2]] - flat[T[:, 0]]), axis=1)
        T, q = T[ok & (ar > 1e-8)], q[ok & (ar > 1e-8)]
        if g.mirror != g.flip:
            T, q = T[:, ::-1], q[:, ::-1]
        VV.append(flat[first])
        FF.append(q + base)
        UV.append(uv[T])
        SM.append(np.full(len(T), g.smooth))
        base += len(first)
    return np.concatenate(VV), np.concatenate(FF), np.concatenate(UV), np.concatenate(SM)


# ---------------------------------------------------------------- the picture
def pack(charts, size, gap=3):
    """places all charts, biggest scale that fits. returns pixels per stud. rect = x, y, w, h, turned"""
    W = lambda c: (c.w * c.weight * c.squeeze, c.h * c.weight)
    orders = [lambda c: -max(W(c)), lambda c: -W(c)[0] * W(c)[1], lambda c: -min(W(c)), lambda c: -sum(W(c)), lambda c: -max(W(c)) - 2 * min(W(c))]
    res = [_pack(charts, size, gap, o) for o in orders]
    k, best = max(res, key=lambda r: r[0])
    for c in charts:
        c.rect = best[c.name]
    return k


def _pack(charts, size, gap, order):
    def attempt(k):
        free = [(0, 0, size, size)]
        out = {}
        todo = sorted(charts, key=order)
        for c in todo:
            w, h = int(np.ceil(c.w * c.weight * c.squeeze * k)) + 2 * gap, int(np.ceil(c.h * c.weight * k)) + 2 * gap
            w, h = max(w, 8 + 2 * gap), max(h, 8 + 2 * gap)
            best = None
            for x, y, fw, fh in free:
                for t, (a, b) in enumerate(((w, h), (h, w))):
                    if a <= fw and b <= fh:
                        sc = (min(fw - a, fh - b), y + b, x)
                        if best is None or sc < best[0]:
                            best = (sc, x, y, a, b, t)
            if best is None:
                return None
            _, x, y, a, b, t = best
            out[c.name] = (x + gap, y + gap, a - 2 * gap, b - 2 * gap, bool(t))
            nf = []
            for fx, fy, fw, fh in free:
                if x >= fx + fw or x + a <= fx or y >= fy + fh or y + b <= fy:
                    nf.append((fx, fy, fw, fh))
                    continue
                if x > fx: nf.append((fx, fy, x - fx, fh))
                if x + a < fx + fw: nf.append((x + a, fy, fx + fw - x - a, fh))
                if y > fy: nf.append((fx, fy, fw, y - fy))
                if y + b < fy + fh: nf.append((fx, y + b, fw, fy + fh - y - b))
            free = [r for i, r in enumerate(nf) if not any(j != i and (r[0] >= s[0] and r[1] >= s[1] and r[0] + r[2] <= s[0] + s[2] and r[1] + r[3] <= s[1] + s[3]) and (r != s or j < i) for j, s in enumerate(nf))]
        return out

    lo, hi, best = 20.0, 700.0, None
    for _ in range(12):
        k = (lo + hi) / 2
        o = attempt(k)
        if o:
            lo, best = k, o
        else:
            hi = k
    return lo, best


def paint_all(charts, size, seed, log=None):
    """C, N, R pictures (without the soft shadow of the shape, that comes from Blender)"""
    import time
    C = np.zeros((size, size, 3), F)
    N = np.zeros((size, size, 3), F)
    N[...] = (0.5, 0.5, 1)
    R = np.full((size, size), 0.8, F)
    g = 3
    for i, c in enumerate(charts):
        t0 = time.time()
        x, y, w, h, turned = c.rect
        cw, ch = (h, w) if turned else (w, h)
        ctx = Ctx(c, int(round(cw / c.squeeze)) * SS, ch * SS, seed * 101 + i)
        c.paint(ctx)
        if c.box is not None:
            c.box.shadows(ctx)
        cc, nn, rr = finish(ctx)
        cc, nn, rr = (down(q, cw, ch) for q in (cc, nn, rr))
        nn /= np.maximum(np.linalg.norm(nn, axis=2, keepdims=True), 1e-6)
        if turned:  # a quarter to the left: right becomes up
            cc, rr = np.rot90(cc), np.rot90(rr)
            nn = np.rot90(nn)
            nn = np.stack([-nn[..., 1], nn[..., 0], nn[..., 2]], 2)
        W = np.s_[y - g : y + h + g, x - g : x + w + g]
        C[W] = np.pad(cc, ((g, g), (g, g), (0, 0)), mode="edge")
        N[W] = np.pad(nn * 0.5 + 0.5, ((g, g), (g, g), (0, 0)), mode="edge")
        R[W] = np.pad(rr, g, mode="edge")
        if log:
            log(f"  {c.name:<16} {cw} x {ch}  {time.time() - t0:.1f} s")
    return C, N, R


def down(q, w, h):
    if q.shape[:2] == (h * SS, w * SS):
        return q.reshape(h, SS, w, SS, *q.shape[2:]).mean((1, 3))
    r = lambda x: np.asarray(Image.fromarray(x.astype(F)).resize((w, h), Image.BOX), F)
    return r(q) if q.ndim == 2 else np.stack([r(q[..., i]) for i in range(q.shape[2])], 2)


def finish(x):
    """height -> normal picture, and a little of the light of the folds into the colour (phones on low graphics show no normals)"""
    z = x.z
    gu = np.gradient(z, axis=1) * x.px
    gv = -np.gradient(z, axis=0) * x.px
    n = np.stack([-gu, -gv, np.ones_like(z)], 2)
    n /= np.linalg.norm(n, axis=2, keepdims=True)
    # where is up on this chart: light from above and a little from the front
    e = 1.0 / x.px
    dU = np.gradient(x.P, axis=1)
    dV = -np.gradient(x.P, axis=0)
    dU /= np.maximum(np.linalg.norm(dU, axis=2, keepdims=True), 1e-9)
    dV /= np.maximum(np.linalg.norm(dV, axis=2, keepdims=True), 1e-9)
    wy = n[..., 0] * dU[..., 1] + n[..., 1] * dV[..., 1] + (n[..., 2] - 1) * x.N[..., 1]
    wx = n[..., 0] * dU[..., 0] + n[..., 1] * dV[..., 0]
    lit = np.clip(wy * 0.62 + wx * 0.22, -0.55, 0.55)
    cav = np.clip((z - x.bl(z, 0.05)) / 0.012, -1, 1) * 0.16 + np.clip((z - x.bl(z, 0.014)) / 0.005, -1, 1) * 0.10
    k = 1 + x.shade * (lit + cav) * (1 - 0.35 * np.clip((float(x.c.mean()) - 0.55) / 0.25, 0, 1))  # white cloth: softer
    c = np.clip(x.c * k[..., None], 0, 1)
    return c, n, np.clip(x.r, 0.05, 1)
