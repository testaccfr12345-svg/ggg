"""shape.py: rings, tubes and slabs in block space (see core.py for the directions)"""
import numpy as np
from core import Grid, Chart, chart_for, arc, normals


def _corner(cx, cz, r, a0, a1, n):
    t = np.radians(np.linspace(a0, a1, n + 2)[1:-1]) if n else np.zeros(0)
    return [(cx + r * np.sin(q), cz - r * np.cos(q)) for q in t]


def ring(hx, hz, r, nf=6, nc=2, ns=3, gap=None, thick=0.045, bow=0.0, cx=0.0, cz=0.0, belly=0.0):
    """points round a block, seen from above. closed (gap None): starts and ends at the middle of the back, the front is in the middle.
    open (gap = half width of the slit in front): starts at his left edge of the slit, goes round the back, ends at his right edge; both edges are turned in"""
    r = min(r, hx - 1e-3, hz - 1e-3)
    fx, fz = hx - r, hz - r
    # angle: 0 = front, 90 = his right (+x)
    right_side = [(hx, z) for z in np.linspace(fz, -fz, ns + 1)]  # from back to front
    left_side = [(-hx, z) for z in np.linspace(-fz, fz, ns + 1)]
    RF = _corner(fx, -fz, r, 90, 0, nc)
    LF = _corner(-fx, -fz, r, 0, -90, nc)
    LB = _corner(-fx, fz, r, -90, -180, nc)
    RB = _corner(fx, fz, r, 180, 90, nc)
    if gap is None:
        h = max(1, nf // 2)
        back_r = [(x, hz) for x in np.linspace(0, fx, h + 1)]
        back_l = [(x, hz) for x in np.linspace(-fx, 0, h + 1)]
        front = [(x, -hz) for x in np.linspace(fx, -fx, nf + 1)]
        P = back_r + RB + right_side + RF + front + LF + left_side + LB + back_l
    else:
        g = float(np.clip(gap, 0.0, max(0.002, fx - 0.03)))
        h = max(2, nf // 2)
        t = np.linspace(0, 1, h + 1)
        lf = [(-(g + (fx - g) * q), -hz) for q in t]
        rf = [(g + (fx - g) * q, -hz) for q in t[::-1]]
        back = [(x, hz) for x in np.linspace(-fx, fx, nf + 1)]
        inl, inr = (-(g + 0.012), -hz + thick), (g + 0.012, -hz + thick)
        P = [inl] + lf + LF + left_side + LB + back + RB + right_side + RF + rf + [inr]
    P = np.array(P, float)
    if bow or belly:
        k = 1 - np.clip(np.abs(P[:, 0]) / hx, 0, 1) ** 2.4
        P[:, 1] += np.sign(P[:, 1]) * bow * k * (np.abs(P[:, 1]) > fz * 0.9)
        P[:, 1] -= belly * k * (P[:, 1] < -fz * 0.9)
    return np.stack([P[:, 0] + cx, np.zeros(len(P)), P[:, 1] + cz], 1)


class Prof:
    """the outline of a body part over the height: y -> hx, hz, r ... every value a list over the same ys"""

    def __init__(self, y, **k):
        self.y = np.array(y, float)
        self.k = {n: np.broadcast_to(np.asarray(v, float), self.y.shape) for n, v in k.items()}

    def at(self, y):
        return {n: float(np.interp(y, self.y, v)) for n, v in self.k.items()}

    def grow(self, d, dz=None):
        k = dict(self.k)
        k["hx"] = k["hx"] + d
        k["hz"] = k["hz"] + (d if dz is None else dz)
        k["r"] = k["r"] + d * 0.6
        return Prof(self.y, **k)

    def front(self, x, y, off=0.0):
        """point on the front, off studs outside of it"""
        q = self.at(y)
        return self._pt(q, x, y, off, -1)

    def back(self, x, y, off=0.0):
        return self._pt(self.at(y), x, y, off, 1)

    def _pt(self, q, x, y, off, s):
        hx, hz, r = q["hx"], q["hz"], q["r"]
        fx = hx - r
        cx, cz = q.get("cx", 0), q.get("cz", 0)
        xx = x - cx
        k = 1 - min(1, abs(xx) / hx) ** 2.4
        push = q.get("bow", 0) * k + (q.get("belly", 0) * k if s < 0 else 0)
        if abs(xx) <= fx:
            return np.array([x, y, cz + s * (hz + push + off)])
        a = min((abs(xx) - fx) / r, 1.45)
        return np.array([cx + np.sign(xx) * (fx + (r + off) * np.sin(a)), y, cz + s * (hz - r + push + (r + off) * np.cos(a))])


def tube(prof, ys, before=(), after=(), folds=None, fold_k=1.0, fmin=0.05, B0=None, limit=None, **rk):
    """rings at the heights ys. before / after = more rings: (y, dict of values) for hems and caps. returns P"""
    rows = []
    for y, q in before:
        rows.append((y, q, False))
    for y in ys:
        rows.append((y, prof.at(y), True))
    for y, q in after:
        rows.append((y, q, False))
    S = []
    for y, q, _ in rows:
        q = dict(q)
        k = dict(rk)
        k.update({n: q[n] for n in ("bow", "cx", "cz", "belly") if n in q})
        if "gap" in q:
            k["gap"] = q["gap"]
        p = ring(q["hx"], q["hz"], q["r"], **k)
        p[:, 1] = y
        S.append(p)
    P = np.stack(S, 1)
    if folds is not None:
        U, V = arc(P, 0), arc(P, 1)
        A = (U - U[-1] / 2)[:, None] * np.ones(len(V))[None]
        B = np.ones(len(U))[:, None] * (V + ((ys[0] - V[len(before)]) if B0 is None else B0))[None]
        z = folds.at(A, B, fmin) * fold_k
        w = np.array([1.0 if q else 0.0 for _, _, q in rows])
        z = z * w[None]
        if "gap" in rk or any("gap" in q for _, q, _ in rows):
            z[0] = z[-1] = 0
            z[1] *= 0.6
            z[-2] *= 0.6
        if limit is not None:
            z = np.maximum(z, limit)
        N = normals(P)
        P = P + N * z[..., None]
        if np.abs(S[0][0] - S[0][-1]).max() < 1e-6:
            P[-1] = P[0]
    return P


def slab(top, h=0.03, sink=0.012):
    """a flat piece of cloth or metal lying on something: top[n, m, 3] = its upper side. gets rounded edges that go down into the ground"""
    n = normals(top)
    n_, m_ = top.shape[:2]
    P = np.zeros((n_ + 2, m_ + 2, 3))
    P[1:-1, 1:-1] = top
    base = top - n * (h + sink)
    P[1:-1, 0], P[1:-1, -1] = base[:, 0], base[:, -1]
    P[0, 1:-1], P[-1, 1:-1] = base[0], base[-1]
    P[0, 0], P[0, -1], P[-1, 0], P[-1, -1] = base[0, 0], base[0, -1], base[-1, 0], base[-1, -1]
    return P


def disc(c, n, r, h, k=8, dome=0.3, sink=0.01):
    """a button: middle c, looking along n"""
    n = np.asarray(n, float) / np.linalg.norm(n)
    up = np.array([0, 1.0, 0]) if abs(n[1]) < 0.9 else np.array([0, 0, 1.0])
    e1 = np.cross(up, n)
    e1 /= np.linalg.norm(e1)
    e2 = np.cross(n, e1)
    a = np.linspace(0, 2 * np.pi, k + 1)
    rows = [(r * 1.03, -sink), (r * 0.94, h), (0.0, h * 0.86)] if k < 10 else [(r, -sink), (r, h * (1 - dome)), (r * 0.80, h), (0.0, h * 0.9)]
    return np.stack([np.asarray(c, float) + np.outer(np.cos(a) * q, e1) + np.outer(np.sin(a) * q, e2) + n * z for q, z in rows], 1)


def rope(pts, r, k=6, closed=False, taper=None, flat=1.0, up=(0, 1, 0)):
    """a round line through points: chains, laces, strands of hair"""
    pts = np.asarray(pts, float)
    t = np.gradient(pts, axis=0)
    if closed:
        t[0] = t[-1] = pts[1] - pts[-2]
    t /= np.maximum(np.linalg.norm(t, axis=1, keepdims=True), 1e-9)
    u = np.asarray(up, float)
    e1 = np.cross(np.broadcast_to(u, t.shape), t)
    e1 /= np.maximum(np.linalg.norm(e1, axis=1, keepdims=True), 1e-9)
    e2 = np.cross(t, e1)
    a = np.linspace(0, 2 * np.pi, k + 1)
    rr = np.full(len(pts), r) if taper is None else r * np.interp(np.linspace(0, 1, len(pts)), np.linspace(0, 1, len(taper)), taper)
    # n goes round, m goes along: outside = d/dn x d/dm
    P = pts[None] + (np.cos(a)[:, None, None] * e1[None] + np.sin(a)[:, None, None] * e2[None] * flat) * rr[None, :, None]
    return P


def ball(c, rx, ry, rz, n=10, m=6, f=None):
    a = np.linspace(-np.pi, np.pi, n + 1)
    b = np.linspace(-np.pi / 2, np.pi / 2, m + 1)
    P = np.zeros((n + 1, m + 1, 3))
    P[..., 0] = c[0] - np.sin(a)[:, None] * np.cos(b)[None] * rx
    P[..., 1] = c[1] + np.sin(b)[None] * ry
    P[..., 2] = c[2] - np.cos(a)[:, None] * np.cos(b)[None] * rz
    return P if f is None else f(P)
