"""cloth.py: the cloth library and the tailor's tools (folds, seams, stitches, pockets, dirt). Colours 0..255."""
import numpy as np
from core import F, col, smooth

CALM = 0.22  # the owner wants calm cloth: small creases are only a hint


# ---------------------------------------------------------------- folds
class Folds:
    """a list of single folds on a sheet (A, B in studs). wrap = way round the body, so a fold may cross the seam.
    the same folds bend the mesh (at) and are painted (paint)"""

    def __init__(self, wrap=None, seed=0):
        self.s, self.wrap, self.r = [], wrap, np.random.default_rng(seed)

    def add(self, a, b, ang, len_, w, amp, bend=0.0, sharp=1.0):
        self.s.append((a, b, np.radians(ang), len_, w, amp, bend, sharp))
        return self

    def fan(self, a, b, n, ang, spread, len_=0.6, w=0.05, amp=0.02, da=0.08, db=0.2, bend=0.08):
        """n folds that come from one place (elbow, knee, arm pit)"""
        r = self.r
        for i in range(n):
            t = (i + 0.5) / n * 2 - 1
            self.add(a + r.uniform(-da, da), b + t * db + r.uniform(-0.03, 0.03), ang + t * spread + r.uniform(-7, 7),
                     len_ * r.uniform(0.6, 1.2), w * r.uniform(0.7, 1.35), amp * r.uniform(0.55, 1.15), bend * r.uniform(-1, 1.4))
        return self

    def rings(self, b0, b1, n, w=0.045, amp=0.02, len_=1.5, tilt=9, at=None):
        """cloth pushed together: short folds lying round the arm or leg"""
        r = self.r
        L = self.wrap or 4.0
        for i in range(n):
            b = b0 + (b1 - b0) * (i + r.uniform(0.1, 0.9)) / n
            for k in range(2):
                a = r.uniform(-L / 2, L / 2) if at is None else at + r.uniform(-0.3, 0.3)
                self.add(a, b + r.uniform(-0.02, 0.02), r.uniform(-tilt, tilt), len_ * r.uniform(0.55, 1.15), w * r.uniform(0.8, 1.3), amp * r.uniform(0.6, 1.1), r.uniform(-0.09, 0.09))
        return self

    def drape(self, b, n, len_=1.0, w=0.09, amp=0.02, a0=None, a1=None, tilt=8):
        """long folds that hang down"""
        r = self.r
        L = self.wrap or 2.0
        a0, a1 = (-L / 2 if a0 is None else a0), (L / 2 if a1 is None else a1)
        for i in range(n):
            self.add(a0 + (a1 - a0) * (i + r.uniform(0.15, 0.85)) / n, b + r.uniform(-0.12, 0.12), 90 + r.uniform(-tilt, tilt), len_ * r.uniform(0.6, 1.25), w * r.uniform(0.7, 1.4), amp * r.uniform(0.5, 1.15), r.uniform(-0.06, 0.06))
        return self

    def at(self, A, B, wmin=0.0, wfull=None):
        z = np.zeros(np.broadcast(A, B).shape, F)
        for a, b, an, L, w, amp, bend, sharp in self.s:
            if w < wmin:
                continue
            da = A - a
            if self.wrap:
                da = (da + self.wrap / 2) % self.wrap - self.wrap / 2
            db = B - b
            near = (np.abs(da) < L * 0.6 + 4 * w) & (np.abs(db) < L * 0.6 + 4 * w)
            if not near.any():
                continue
            da, db = da[near], db[near]
            c, s = np.cos(an), np.sin(an)
            t = (da * c + db * s) / (L / 2)
            d = (-da * s + db * c) - bend * (t * t - 0.4)
            e = np.clip(1 - t * t, 0, 1) ** 1.3
            wt = w * (0.55 + 0.45 * e)
            q = d / wt
            f = np.exp(-np.abs(q) ** (2 - 0.35 * sharp)) - 0.55 * np.exp(-((q + 1.75) / 1.2) ** 2) - 0.35 * np.exp(-((q - 2.0) / 1.3) ** 2)
            z[near] += (amp * e * f).astype(F)
        return z

    def paint(self, x, B=None, k=1.0):
        # half size is enough for folds
        A, B = x.A[::3, ::3], (x.B if B is None else B)[::3, ::3]
        z = self.at(A, B) * k
        from PIL import Image
        z = np.asarray(Image.fromarray(z.astype(F)).resize((x.w, x.h), Image.BICUBIC), F)
        x.z = x.z + z
        x.fold = z
        return z


# ---------------------------------------------------------------- the cloths
def weave(x, period, tw, seed=0):
    """plain weave: over and under, 0..1"""
    f = 2 * np.pi / period
    a, b = np.sin(x.A * f), np.sin(x.B * f)
    return 0.5 + 0.25 * (np.sign(a * b) * (np.abs(a) - np.abs(b))) + 0


def cotton(x, c, rough=0.86, coarse=1.0):
    x.c[...] = col(c)
    g = x.grain(1, 7) * 0.5 + x.grain(7, 1, 3) * 0.5
    w = weave(x, 0.024 * coarse, 1)
    x.mul(1 + 0.024 * g * coarse + 0.045 * (w - 0.5))
    x.z += (w - 0.5) * 0.0016 * coarse + g * 0.0005
    x.r[...] = rough
    crumple(x, 0.0055, 2.6)


def denim(x, c, rough=0.88, fade=0.5):
    c = col(c)
    x.c[...] = c
    p = 0.030
    q = (x.A * 1.0 + x.B * 1.0) / p
    t = q - np.floor(q)
    tw = np.clip(1 - np.abs(t - 0.5) * 2.6, 0, 1)  # the diagonal thread
    slub = x.grain(1, 40, 1) * 0.6 + x.grain(1, 12, 2) * 0.5
    x.mul(0.93 + 0.12 * tw + 0.022 * slub)
    white = np.clip((x.grain(1, 3, 4) - 1.1) * 0.8, 0, 1) * (1 - tw)
    x.tint(white, c * 0.4 + col((190, 198, 212)) * 0.6, 0.16)
    x.z += tw * 0.0020 + slub * 0.0006
    x.r[...] = rough
    crumple(x, 0.0050, 3.4)
    n = x.noise(1.6, 31, 3)
    fd = np.clip((n - 0.42) * 1.6, 0, 1) * 0.5 * fade
    x.tint(fd, c * 0.55 + col((150, 164, 190)) * 0.45, 0.8)


def wool(x, c, rough=0.95, mix=1.0):
    """thick coat cloth: soft, a little mixed in colour, tiny hairs"""
    c = col(c)
    x.c[...] = c
    n = x.grain(2, 2, 1) * 0.55 + x.grain(1, 5, 2) * 0.45 + x.grain(5, 1, 6) * 0.35
    p = 0.05
    q = x.B / p + np.where(np.floor(x.A / 0.16) % 2 > 0, 1, -1) * x.A / p
    tw = np.abs(q - np.floor(q) - 0.5) * 2
    x.mul(1 + 0.045 * n * mix + 0.05 * (tw - 0.5))
    hair = np.clip((x.grain(4, 1, 9) - 1.9) * 0.6, 0, 1)
    x.tint(hair, c * 0.4 + 0.42, 0.14 * mix)
    x.z += n * 0.0010 + tw * 0.0012
    x.r[...] = rough
    crumple(x, 0.0030, 2.0)


def canvas(x, c, rough=0.9):
    cotton(x, c, rough, 1.55)
    c = col(c)
    n = x.noise(2.2, 5, 3)
    x.tint(np.clip((n - 0.5) * 2, 0, 1), c * 0.6 + 0.62 * 0.4, 0.35)
    crumple(x, 0.0065, 4.2, 8)


def nylon(x, c, rough=0.46):
    x.c[...] = col(c)
    g = x.grain(1, 3) * 0.5 + x.grain(3, 1, 2) * 0.5
    x.mul(1 + 0.02 * g)
    x.z += g * 0.0002
    x.r[...] = rough
    crumple(x, 0.0090, 3.4)
    crumple(x, 0.0050, 7.5, 4)


def leather(x, c, rough=0.46, crease=1.0, worn=0.5):
    c = col(c)
    x.c[...] = c
    k = max(1, int(round(x.px / 96)))
    n = 0.5 + 0.13 * x.grain(k, k, 3) + 0.06 * x.grain(max(1, k // 2), max(1, k // 2), 8)  # small pebbles
    pores = smooth(n, 0.30, 0.62)
    fine = x.grain(2, 2, 4)
    x.z += pores * 0.0024 + fine * 0.0002
    x.mul(0.90 + 0.13 * pores + 0.02 * fine)
    x.r[...] = rough + 0.12 * (1 - pores)
    crumple(x, 0.0075 * crease, 3.0)
    crumple(x, 0.0045 * crease, 6.5, 4)
    big = x.noise(1.5, 9, 3)
    x.mul(0.93 + 0.14 * big)
    wear = np.clip((x.noise(5, 12, 3) - 0.52) * 3, 0, 1) * np.clip((big - 0.45) * 3, 0, 1)
    x.tint(wear, c * 0.70 + col((176, 142, 108)) * 0.30, 0.40 * worn)
    x.r += 0.10 * wear * worn


def knit(x, c, rib=0.055, rough=0.95, depth=1.0):
    """ribs with small stitches"""
    x.c[...] = col(c)
    q = x.A / rib
    t = np.abs(q - np.floor(q) - 0.5) * 2  # 0 in the valley side, 1 on the rib
    s = np.sin((x.B / 0.030 + t * 0.9) * 2 * np.pi) * 0.5 + 0.5
    x.z += (np.sqrt(np.clip(1 - (1 - t) ** 2, 0, 1)) * 0.013 + s * 0.0022) * depth
    x.mul(0.62 + 0.40 * t + 0.10 * s + 0.045 * x.grain(1, 2))
    x.r[...] = rough


def felt(x, c, rough=0.92):
    c = col(c)
    x.c[...] = c
    x.mul(1 + 0.035 * x.grain(2, 2) + 0.03 * x.grain(1, 1, 2))
    x.mul(0.965 + 0.07 * x.noise(2.4, 3, 3))
    x.z += x.grain(2, 2, 7) * 0.0004
    x.r[...] = rough


def metal(x, c, rough=0.34):
    x.c[...] = col(c)
    x.mul(0.80 + 0.40 * x.noise(6, 2, 2))
    x.mul(1 + 0.05 * x.grain(6, 1))
    x.r[...] = rough


def plain(x, c, rough=0.6):
    x.c[...] = col(c)
    x.mul(1 + 0.03 * x.grain(2, 2))
    x.r[...] = rough


CLOTH = dict(cotton=cotton, denim=denim, wool=wool, canvas=canvas, nylon=nylon, leather=leather, knit=knit, felt=felt, metal=metal, plain=plain)


def cloth(x, kind, c):
    CLOTH[kind](x, c)


# ---------------------------------------------------------------- the tailor's tools
def crumple(x, amp, freq, seed=0):
    """the small sharp creases that worn cloth keeps: many short lines in all directions, more in some places than in others"""
    amp *= CALM
    r = np.random.default_rng(int(x.rng.integers(1 << 30)) + seed)
    w, h = x.chart.w, x.chart.h
    n = int(min(60, 0.7 * w * h * freq))
    f = Folds(None, 0)
    A0, B0 = float(x.A[0, 0]), float(x.B[-1, 0])
    spots = [(r.uniform(0, w), r.uniform(0, h), r.uniform(0, 180)) for _ in range(max(1, n // 6))]
    for i in range(n):
        a, b, an = spots[i % len(spots)]
        f.add(A0 + a + r.normal(0, 0.22), B0 + b + r.normal(0, 0.16), an + r.normal(0, 28), r.uniform(0.5, 1.5) / freq, r.uniform(0.045, 0.085) / freq ** 0.6, amp * r.uniform(0.35, 1.0) * (1 if r.random() < 0.7 else -1), r.uniform(-0.05, 0.05))
    old = getattr(x, "fold", None)
    f.paint(x)
    x.fold = old


def seam(x, pts, depth=0.010, w=0.012, dark=0.38, reach=0.10):
    """two pieces of cloth sewn together: a groove, and a little light beside it"""
    q = x.near(pts, reach)
    if q is None:
        return
    W, d, s, side = q
    g = np.exp(-((d / w) ** 2))
    x.z[W] -= g * depth
    pk = np.exp(-((d - 0.035) / 0.03) ** 2) * np.sin(s * 62 + 6 * np.sin(s * 9.3 + 2))
    x.z[W] += pk * depth * 0.20
    x.c[W] *= ((1 - dark * g) * (1 + 0.07 * np.exp(-(((d - 0.022) / 0.016) ** 2))))[..., None]


def stitch(x, pts, c, w=0.0085, step=0.046, k=0.85, reach=0.05):
    """a row of single stitches"""
    q = x.near(pts, reach)
    if q is None:
        return
    W, d, s, _ = q
    t = s / step
    t = np.abs(t - np.floor(t) - 0.5)
    m = np.clip((w - d) / (1.2 / x.px) + 0.5, 0, 1) * np.clip((0.33 - t) * step / (1.2 / x.px) + 0.5, 0, 1)
    x.z[W] += m * 0.005 - np.exp(-((d / (w * 2)) ** 2)) * 0.003
    x.c[W] *= (1 - 0.10 * np.exp(-((d / (w * 2.2)) ** 2)))[..., None]
    x.tint_in(W, m, col(c), k)


def rect(a0, b0, a1, b1):
    return [(a0, b0), (a1, b0), (a1, b1), (a0, b1), (a0, b0)]


def inset(pts, d):
    """a closed outline moved to the inside by d (boxes and simple shapes)"""
    p = np.array(pts[:-1], float)
    c = p.mean(0)
    out = []
    n = len(p)
    area = sum(p[i][0] * p[(i + 1) % n][1] - p[(i + 1) % n][0] * p[i][1] for i in range(n))
    sg = 1 if area > 0 else -1
    for i in range(n):
        a, b, q = p[i - 1], p[i], p[(i + 1) % n]
        e1, e2 = (b - a) / np.linalg.norm(b - a), (q - b) / np.linalg.norm(q - b)
        n1, n2 = np.array([-e1[1], e1[0]]) * sg, np.array([-e2[1], e2[0]]) * sg
        m = n1 + n2
        m /= max(0.35, (m @ m) / 2)
        out.append(tuple(b + m * d))
    return out + [out[0]]


def patch(x, pts, h=0.014, thread=None, dark=0.30, tone=1.0, soft=0.007):
    """a sewn-on piece (pocket, elbow patch): higher than the ground, dark line round it, stitches inside"""
    m = x.inside(pts, soft)
    x.z += m * h
    q = x.near(pts, 0.09)
    if q:
        W, d = q[:2]
        x.c[W] *= (1 - dark * np.exp(-((d / 0.012) ** 2)) * (1 - 0.35 * m[W]))[..., None]
        if tone != 1:
            x.c[W] *= (1 + (tone - 1) * m[W])[..., None]
    if thread is not None:
        stitch(x, inset(pts, 0.030), thread)
    return m


def hem(x, b, thread=None, h=0.012, up=0.09, side=1):
    """a turned-over edge at height b (side 1: hem lies above b). thick, with a stitch line"""
    t = (x.B - b) * side
    m = smooth(t, -0.004, 0.006) * (1 - smooth(t, up - 0.008, up + 0.008))
    x.z += m * h
    x.mul(1 - 0.26 * np.exp(-(((t - up) / 0.012) ** 2)))
    if thread is not None:
        L = x.L / 2 + 0.1
        stitch(x, [(-L, b + side * (up - 0.022)), (L, b + side * (up - 0.022))], thread)


def edge_wear(x, m, c=None, k=0.4, seed=0):
    """rubbed-off colour where mask m is"""
    n = x.noise(9, 60 + seed, 2)
    w = np.clip(m * 1.5 + (n - 0.75) * 1.4, 0, 1) * np.clip(m * 3, 0, 1)
    base = x.c * 0.5 + (0.62 if c is None else col(c)) * 0.5
    a = (w * k)[..., None]
    x.c = x.c * (1 - a) + base * a


def crest_wear(x, k=0.25):
    """the tops of folds lose their colour first"""
    z = x.z - x.bl(x.z, 0.07)
    edge_wear(x, np.clip(z / 0.022, 0, 1), None, k, 3)


def dirt(x, m, c=(74, 60, 44), k=0.5, seed=0):
    """dust and dirt where mask m is: spots, not an even veil"""
    n = x.noise(3.2, 70 + seed, 3)
    f = x.noise(14, 80 + seed)
    q = np.clip((n - 0.62 + 0.42 * m) * 2.6, 0, 1) * (0.55 + 0.7 * f) * np.clip(m * 2, 0, 1)
    low = np.clip(0.5 - (x.z - x.bl(x.z, 0.03)) / 0.01, 0, 1)
    q = q * (0.65 + 0.6 * low)
    a = np.clip(q * k, 0, 0.85)[..., None]
    x.c = x.c * (1 - a) + (col(c) * (0.55 + 0.45 * x.c.mean(2, keepdims=True) / max(0.05, float(x.c.mean())))) * a
    x.r += 0.12 * a[..., 0]


_DROPS = {}


def drops(size=768):
    """one tile of paisley drops: how much of the drop, its outline, its small dots. 5 x 5 drops, every second row moved by half"""
    if "t" in _DROPS:
        return _DROPS["t"]
    from PIL import Image, ImageDraw
    r = np.random.default_rng(3)
    S = size * 2
    ims = [Image.new("L", (S, S)) for _ in range(3)]
    D = [ImageDraw.Draw(i) for i in ims]
    a = np.radians(np.arange(20, -201, -8))
    bez = lambda p, q, s: [((1 - t) ** 2 * p[0] + 2 * (1 - t) * t * q[0] + t * t * s[0], (1 - t) ** 2 * p[1] + 2 * (1 - t) * t * q[1] + t * t * s[1]) for t in np.linspace(0, 1, 16)]
    arc_ = list(zip(np.cos(a), np.sin(a)))
    T = (0.85, 2.3)
    tear = np.array(arc_ + bez(arc_[-1], (-1.0, 1.7), T)[1:] + bez(T, (1.35, 1.15), arc_[0])[1:-1])
    n = 5
    for gy in range(n):
        for gx in range(n):
            cx, cy = (gx + 0.5 + (0.5 if gy % 2 else 0)) * S / n + r.uniform(-20, 20), (gy + 0.5) * S / n + r.uniform(-20, 20)
            rot, sc = r.uniform(0, 2 * np.pi), 0.051 * S * r.uniform(0.85, 1.1)
            M = np.array([[np.cos(rot), -np.sin(rot)], [np.sin(rot), np.cos(rot)]])
            put = lambda P: (np.asarray(P) * sc) @ M.T + [cx, cy]
            for ox in (-S, 0, S):
                for oy in (-S, 0, S):
                    if not (-0.2 * S < cx + ox < 1.2 * S and -0.2 * S < cy + oy < 1.2 * S):
                        continue
                    f = lambda P: [(float(u) + ox, float(v) + oy) for u, v in put(P)]
                    D[0].polygon(f(tear), fill=255)
                    o = f(tear)
                    D[1].line(o + [o[0]], fill=255, width=max(2, S // 330))
                    i_ = f(tear * 0.62 - [0.05, 0.12])
                    D[1].line(i_ + [i_[0]], fill=255, width=max(2, S // 420))
                    for k in range(0, len(tear), 3):
                        u, v = f([tear[k] * 0.82])[0]
                        q = S / 620
                        D[2].ellipse((u - q, v - q, u + q, v + q), fill=255)
                    u, v = f([(-0.05, -0.15)])[0]
                    q = S / 260
                    D[2].ellipse((u - q, v - q, u + q, v + q), fill=255)
    _DROPS["t"] = [np.asarray(i.resize((size, size), Image.LANCZOS), F) / 255 for i in ims]
    return _DROPS["t"]


def pattern(x, kind, c, size=0.2, k=0.5):
    """check, stripe, pin (thin stripe), dots, paisley (size = one tile of 25 drops)"""
    if kind == "paisley":  # quiet drops, a little lighter than the cloth, thin warm outline, dots in colour c
        base = x.c.copy()
        n = drops()[0].shape[0]
        u, v = ((x.A / size) % 1 * n).astype(np.int32) % n, ((-x.B / size) % 1 * n).astype(np.int32) % n
        a, b, d = (q[v, u] for q in drops())
        x.c = base * (1 + 0.55 * a[..., None] * k) + 0.03 * a[..., None] * k
        x.tint(b, col((78, 72, 68)), 0.80 * k)
        x.tint(d, col(c), 0.75 * k)
        return
    c = col(c)
    if kind == "check":
        s = lambda q, w: smooth(np.abs(((q / size) % 1) - 0.5), 0.5 - w - 0.02, 0.5 - w + 0.02)
        a, b = s(x.A, 0.26), s(x.B, 0.26)
        t = (np.sin((x.A + x.B) * 2 * np.pi / 0.03) > 0) * 0.35 + 0.65
        x.tint(a * 0.5 * t, c, k)
        x.tint(b * 0.5 * t, c, k)
        x.tint(np.clip(s(x.A + size * 0.5, 0.035) + s(x.B + size * 0.5, 0.035), 0, 1), np.clip(c * 0.4 + 0.5, 0, 1), k * 0.35)
    elif kind in ("stripe", "pin"):
        w = 0.25 if kind == "stripe" else 0.06
        a = smooth(np.abs(((x.A / size) % 1) - 0.5), 0.5 - w - 0.015, 0.5 - w + 0.015)
        x.tint(a, c, k)
    elif kind == "dots":
        q = np.hypot(((x.A / size) % 1) - 0.5, ((x.B / size) % 1) - 0.5)
        x.tint(1 - smooth(q, 0.10, 0.14), c, k)
