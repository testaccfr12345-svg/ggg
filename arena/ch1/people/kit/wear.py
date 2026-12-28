"""wear.py: the wardrobe. every function gets the Person p (person.py) and a dict of wishes, and adds grids to his pieces.
Block space, see core.py. LEFT arm and leg are built, the right ones are their mirror picture."""
import numpy as np
import cloth as cl
from cloth import Folds, col, smooth, rect
from core import F, Chart, Grid, chart_for, arc, normals
from shape import Prof, ring, tube, slab, disc, rope, ball

Y = [-1.05, -0.8, -0.5, -0.1, 0.35, 0.75, 0.95]
BODY = {  # the body under the clothes
    "m": Prof(Y, hx=[0.985, 0.985, 0.965, 0.965, 0.985, 0.985, 0.97], hz=[0.485, 0.485, 0.47, 0.475, 0.505, 0.49, 0.455], r=0.17, bow=[0.0, 0.01, 0.015, 0.02, 0.03, 0.02, 0.0]),
    "f": Prof(Y, hx=[0.905, 0.905, 0.825, 0.795, 0.875, 0.925, 0.90], hz=[0.465, 0.465, 0.415, 0.405, 0.455, 0.435, 0.40], r=0.20, bow=[0.0, 0.01, 0.01, 0.015, 0.03, 0.02, 0.0]),
}


def sh(c, k):
    """darker or lighter colour"""
    return tuple(float(np.clip(v * k, 0, 255)) for v in c)


def light(c):
    return 0.3 * c[0] + 0.59 * c[1] + 0.11 * c[2]


def thread(c, k=None):
    """colour of a yarn that is seen, but only just"""
    return sh(c, 1.75) if light(c) < 70 else sh(c, 1.3) if light(c) < 150 else sh(c, 0.72)


class Land:
    """where things are on the picture of a torso shell: front(x), back(x), side(s) -> A"""

    def __init__(self, q, L, open_, thick=0.045, gap=0.0):
        self.hx, self.hz, self.r, self.L, self.open, self.t, self.g = q["hx"], q["hz"], q["r"], L, open_, thick, gap
        r = self.r
        self.q = (self.hx - r) + r * np.pi / 2 + (self.hz - r)

    def front(self, x):
        if not self.open:
            return -x
        s = 1 if x > 0 else -1
        return s * (self.L / 2 - self.t - (abs(x) - self.g))

    def back(self, x):
        return x if self.open else (-self.L / 2 + x if x > 0 else self.L / 2 + x)

    def side(self, s, z=0.0):
        """middle of the side s (+1 his right), z forward (-) or back (+)"""
        return s * (self.q - z) if self.open else -s * (self.q + z)


# ================================================================ torso
def shell(p, name, prof, y0, gap=None, lower=None, folds=None, paint=None, weight=1.0, thick=0.045, nf=6, nc=2, ns=2, step=0.27, hem_in=0.05, fold_k=1.0, piece="Clothes_Torso", neck=0.0, lining=False, points=0.0, dive=False):
    """the skin of a jacket or shirt: from the hem y0 up over the shoulders into the neck. gap(y) = half width of the slit in front"""
    top = 0.88
    ys = np.linspace(y0, top, int(max(3, round((top - y0) / step))) + 1)
    a = prof.at(y0)
    b = prof.at(top)
    G = (lambda y: {"gap": gap(y)}) if gap else (lambda y: {})
    inn = dict(a, hx=a["hx"] - hem_in, hz=a["hz"] - hem_in, **G(y0))
    before = [(y0 + 0.004, inn)]
    base = p.body.at(y0)
    clo = dict(base, belly=0, bow=0, **G(y0))  # closes the hem against the trousers: no look into it from below
    before = [(y0 + 0.006 if not lining else y0 + 0.32, clo)] + before
    if lining:
        inn2 = dict(prof.at(y0 + 0.30), **G(y0))
        inn2["hx"] -= hem_in + 0.02
        inn2["hz"] -= hem_in + 0.02
        before = [before[0], (y0 + 0.30, inn2)] + before[1:]
    d = p.lift + neck
    nr = 0.40
    hz_n = min(0.50, b["hz"] - 0.06)
    after = [(0.965, dict(b, hx=b["hx"] - 0.015, hz=b["hz"] - 0.018, r=b["r"], bow=b.get("bow", 0) * 0.6, belly=0, **G(0.965))),
             (1.022 + d * 0.5, dict(b, hx=b["hx"] - 0.075, hz=b["hz"] - 0.075, r=b["r"], bow=0, belly=0, **G(1.0))),
             (1.058 + d, dict(b, hx=0.63, hz=hz_n, r=nr, bow=0, belly=0, **G(1.05))),
             (1.062 + d, dict(b, hx=0.52, hz=min(0.46, hz_n - 0.03), r=nr, bow=0, belly=0, **G(1.05))),
             (0.97, dict(b, hx=0.42, hz=0.40, r=0.36, bow=0, belly=0, **G(1.05)))]
    q2 = Prof(prof.y, **prof.k)

    class PG:  # rings of the wall carry the slit too
        def at(self, y):
            return dict(q2.at(y), **G(y))
    P = tube(PG(), ys, before, after, folds, fold_k, nf=nf, nc=nc, ns=ns, thick=thick, limit=-0.02)
    V = arc(P, 1)
    B0 = y0 - V[len(before)]
    if dive:  # the hem of the upper half of a long coat sinks into the lower half: no step
        j = len(before)
        N = normals(P)
        P[:, j - 1 : j + 1] -= N[:, j : j + 1] * 0.035
    if points:  # the two points of a waistcoat
        k = np.clip(1 - np.abs(np.abs(P[..., 0]) - 0.27) / 0.27, 0, 1) * (P[..., 2] < -0.2) * np.clip(1 - (P[..., 1] - y0) / 0.45, 0, 1)
        P[..., 1] -= points * k
    g = chart_for(name, P, None, weight, B0=B0)
    land = Land(prof.at(0.0), g.chart.w, gap is not None, thick, gap(0.0) if gap else 0.0)
    g.chart.paint = lambda x: paint(x, land)
    p.add(piece, g)
    return g, land


def torso_folds(p, land, kind, seed, y0=-1.0):
    """how cloth lies on a chest: pulled from the arm pits, pushed together over the belt or hanging"""
    f = Folds(land.L, seed)
    k = {"soft": 1.0, "stiff": 0.75, "coat": 0.85, "tight": 0.6}.get(kind, 1.0)
    for s in (-1, 1):
        a = land.front(s * 0.80)
        inw = np.sign(land.front(s * 0.3) - a)
        f.fan(a + inw * 0.22, 0.50, 3, 142 if inw > 0 else 38, 16, 0.62, 0.060, 0.022 * k, 0.06, 0.18)
        f.fan(land.front(s * 0.55), -0.30, 3, 160 if inw > 0 else 20, 14, 0.55, 0.055, 0.018 * k, 0.15, 0.22)
        b = land.back(s * 0.78)
        inb = np.sign(land.back(s * 0.3) - b)
        f.fan(b + inb * 0.20, 0.45, 3, 142 if inb > 0 else 38, 16, 0.70, 0.065, 0.022 * k, 0.06, 0.2)
        f.fan(land.side(s), -0.15, 4, 0, 16, 0.6, 0.055, 0.022 * k, 0.05, 0.35)
    f.drape(-0.15, 5, 0.8, 0.10, 0.016 * k, land.back(-0.7), land.back(0.7))
    f.drape(y0 + 0.35, 11, 0.42, 0.055, 0.018 * k)
    return f


def finish_cloth(x, p, land, spec, y0, top=True):
    """dirt and wear that every garment gets at the end"""
    d, w = spec.get("dirt", 0.35), spec.get("worn", 0.45)
    cl.crest_wear(x, 0.30 * w)
    m = smooth(y0 + 0.30 - x.B, 0, 0.35) * 0.8 + 0.25
    cl.dirt(x, m, spec.get("dirtcol", (70, 58, 44)), 0.55 * d)
    if top:  # sun and dust on the shoulders, darker under the arms
        x.mul(1 + 0.05 * w * np.clip(x.N[..., 1], 0, 1))
        side = np.exp(-(((np.abs(x.X) - land.hx) / 0.10) ** 2)) * smooth(x.Y, 0.35, 0.75) * (1 - smooth(x.Y, 0.86, 0.98))
        x.mul(1 - 0.22 * side)


def seams_torso(x, land, y0, yoke=True, front_dart=False, k=1.0):
    for s in (-1, 1):
        cl.seam(x, [(land.side(s), y0), (land.side(s), 0.93)], 0.010 * k, 0.011, 0.34)
    if yoke:
        a0, a1 = land.back(-0.92), land.back(0.92)
        if land.open:
            cl.seam(x, [(a0, 0.62), (a1, 0.62)], 0.010 * k)
        else:
            cl.seam(x, [(land.back(0.92), 0.62), (-land.L / 2 - 0.02, 0.62)], 0.010 * k)
            cl.seam(x, [(land.back(-0.92), 0.62), (land.L / 2 + 0.02, 0.62)], 0.010 * k)


def buttons(p, prof, xs, ys, c, r=0.034, off=0.0, piece="Clothes_Torso", k=6, name="button", metal=False):
    """buttons on the front. all share one tiny chart"""
    ch = None
    for y in ys:
        for xx in xs:
            c0 = prof.front(xx, y, off)
            n = prof.front(xx, y, off + 0.1) - c0
            P = disc(c0, n, r, 0.022, k)

            def paint(x, c=c):
                (cl.metal if metal else cl.plain)(x, c, 0.4)
                v = x.v
                x.mul(1 - 0.35 * np.exp(-(((v - 0.62) / 0.05) ** 2)))
                for q in (0.12, 0.37, 0.62, 0.87):
                    m = np.exp(-(((x.u - q) / 0.05) ** 2) - (((v - 0.86) / 0.05) ** 2))
                    x.mul(1 - 0.7 * m * (0 if metal else 1))
            if ch is None:
                ch = p.chart(name + str(c), 2 * np.pi * r * 0.9, r * 1.5, paint, 1.0)
            p.add(piece, Grid(P, ch))


def strip(p, prof, x0, y0, y1, w, paint, h=0.02, off=0.0, n=7, piece="Clothes_Torso", name="strip", weight=1.0, lean=0.0):
    """a band of cloth down the front (button band, zip)"""
    ys = np.linspace(y0, y1, n)
    xs = [x0 + w / 2, x0 - w / 2]
    top = np.stack([[prof.front(xx + lean * (y - y0), y, off + h) for y in ys] for xx in xs])
    g = chart_for(name, slab(top, h, 0.02), paint, weight, B0=y0)
    p.add(piece, g)
    return g


def neck_arc(a0, n):
    """angles round the neck from his left front (a0) over the back to his right front. 0 = front, x = -sin. closer together at the two ends"""
    u = np.linspace(-1, 1, n)
    return np.pi + np.sign(u) * (1 - (1 - np.abs(u)) ** 1.45) * (np.pi - a0)


def collar_shirt(p, spec, a0=0.30, size=1.0, spread=0.10, up=0.0, paint=None, name="collar", weight=1.0, off=0.0, point=0.0, h_back=0.0):
    """a stand and a fallen leaf with two points. a0 = how far open in front"""
    n = 14
    a = neck_arc(a0, n)
    f = np.abs((a - np.pi) / (np.pi - a0))  # 0 at the back, 1 at the points
    d = p.lift
    ytop = 1.175 - 0.115 * f ** 1.6 + up + d
    RX, RZ = 0.615 + off, 0.590 + off

    def row(r, y, dz=0.0):
        return np.stack([-np.sin(a) * (RX + r), y, -np.cos(a) * (RZ + r) + dz], 1)
    fall = (0.165 + 0.085 * f ** 3) * size + point * f ** 4
    out = 0.055 + 0.035 * (1 - f)
    tip = spread * smooth(f, 0.62, 1.0)  # the points go to the outside
    e = row(out + 0.012, ytop - fall)
    e[:, 0] += np.sign(e[:, 0]) * tip
    lie = p.front_z(e[:, 1]) - 0.045  # the points lie on the chest
    k = smooth(f, 0.50, 0.92) * (e[:, 2] < 0)
    e[:, 2] = e[:, 2] * (1 - k) + np.minimum(e[:, 2], lie) * k
    m = row(out + 0.002, ytop - fall * 0.5)
    m[:, 0] += np.sign(m[:, 0]) * tip * 0.35
    under = e.copy()
    under[:, 1] += 0.012
    under[:, [0, 2]] *= 0.955
    rows = [row(-0.105, np.full(n, 1.0 + d)), row(-0.012, ytop - 0.012), row(0.012, ytop + 0.004), row(0.034, ytop - 0.022), m, e, under]
    P = np.stack(rows[::-1], 1)
    g = chart_for(name, P, paint, weight)
    p.add("Clothes_Torso", g)
    return g


def paint_collar(spec, band=True):
    def f(x):
        cl.cloth(x, spec["cloth"], spec["color"])
        if spec.get("pattern"):
            cl.pattern(x, *spec["pattern"])
        H, W = x.chart.h, x.chart.w
        t = spec.get("thread") or thread(spec["color"])
        cl.stitch(x, [(-W / 2 + 0.03, 0.075), (W / 2 - 0.03, 0.075)], t, k=0.7)
        for s in (-1, 1):
            cl.stitch(x, [(s * (W / 2 - 0.035), 0.05), (s * (W / 2 - 0.035), H * 0.45)], t, k=0.7)
        cl.crest_wear(x, 0.25)
        cl.edge_wear(x, np.exp(-(((x.B - 0.03) / 0.03) ** 2)) + np.exp(-(((x.B - H * 0.55) / 0.03) ** 2)), None, 0.35 * spec.get("worn", 0.4))
        x.mul(1 - 0.35 * smooth(x.B, H * 0.66, H * 0.9))
        cl.dirt(x, 0.35 + smooth(x.B, H * 0.5, H * 0.62) * 0.4, (96, 74, 52), 0.35 * spec.get("dirt", 0.3))
    return f


def collar_ring(p, spec, h=0.14, r=0.0, a0=0.0, thick=0.05, name="stand", paint=None, weight=1.0, flare=0.02, base=1.0, zoff=0.0, lean=0.0):
    """a band that stands round the neck: turtleneck, track jacket, round neck of a T-shirt. a0 > 0 = open in front"""
    n = 17
    closed = a0 <= 0
    a = np.linspace(-np.pi, np.pi, n) if closed else neck_arc(a0, n)
    d = p.lift
    RX, RZ = 0.605 + r, 0.575 + r
    fr = np.cos(a) * 0.5 + 0.5  # 1 in front
    def row(q, y):
        return np.stack([-np.sin(a) * (RX + q), base + d + y - fr * lean * (y > 0.02), -np.cos(a) * (RZ + q) + zoff], 1)
    rows = [row(thick * 0.9, -0.05 + 0 * a), row(thick, 0.02 + 0 * a), row(thick + flare * 0.7, h * 0.6 + 0 * a), row(thick * 0.8 + flare, h * 0.95 + 0 * a), row(thick * 0.35 + flare, h + 0.012 + 0 * a), row(flare * 0.5 - 0.005, h * 0.9 + 0 * a), row(-0.07, -0.02 + 0 * a)]
    if not closed:
        rows = [np.concatenate([[q[0] * [0.93, 1, 0.93]], q, [q[-1] * [0.93, 1, 0.93]]]) for q in rows]
    P = np.stack(rows, 1)
    g = chart_for(name, P, paint, weight)
    p.add("Clothes_Torso", g)
    return g


def inner_front(p, spec, w=0.62, y0=-0.70, off=0.02, name="inner", weight=0.95, folds=True):
    """the front of what he wears under an open jacket: only what can be seen"""
    prof = p.body.grow(off)
    ys = list(np.linspace(y0, 0.90, 6))
    xs = np.linspace(w, -w, 9)
    P = np.stack([[prof.front(xx, y) for y in ys] + [prof.front(xx, 0.93) + [0, 0.065 + p.lift, 0.03], prof.front(xx * 0.9, 0.93) * [1, 1, 0] + [0, 0.12 + p.lift, -0.36], prof.front(xx * 0.8, 0.93) * [1, 1, 0] + [0, 0.0, -0.25]] for xx in xs])
    f = Folds(None, p.seed + 5)
    if folds:
        f.drape(-0.35, 6, 0.55, 0.05, 0.016, -w * 0.8, w * 0.8)
        f.fan(0.25, 0.2, 3, 25, 14, 0.5, 0.05, 0.012, 0.1, 0.3)
        f.fan(-0.25, 0.15, 3, 155, 14, 0.5, 0.05, 0.012, 0.1, 0.3)
    U, V = arc(P, 0), arc(P, 1)
    z = f.at((U - U[-1] / 2)[:, None] + 0 * V[None], V[None] + y0 + 0 * U[:, None], 0.045)
    z[:, 6:] = 0
    P = P + normals(P) * z[..., None]

    def paint(x):
        skin = spec["type"] == "skin"
        cl.cloth(x, "plain" if skin else spec["cloth"], spec["color"])
        if spec.get("pattern"):
            cl.pattern(x, *spec["pattern"])
        if skin:
            x.z *= 0
            return
        f.paint(x)
        t = spec.get("thread") or thread(spec["color"])
        if spec["type"] == "shirt":
            pb = rect(-0.065, y0 - 0.1, 0.065, 1.2)
            cl.patch(x, pb, 0.012, t, 0.28)
        if spec["type"] == "hoodie":
            cl.seam(x, [(0, y0), (0, 1.1)], 0.012)
        finish_cloth(x, p, None, spec, y0, top=False)
        x.mul(1 - 0.20 * smooth(np.abs(x.A), w * 0.45, w))  # in the shadow of the jacket
    g = chart_for(name, P, paint, weight, B0=y0)
    p.add("Clothes_Torso", g)
    return prof


def under(p, spec, open_=-9):
    """collar of the inner layer. open_ = below this height nobody sees it"""
    t = spec["type"]
    if t == "shirt":
        a0 = {"open": 0.36, "closed": 0.13}.get(spec.get("collar", "closed"), 0.2)
        collar_shirt(p, spec, a0, 0.80, 0.02, 0.0, paint_collar(spec), "ucollar", off=-0.02)
        ys = [y for y in np.arange(-0.52, 0.80, 0.235) if y > open_]
        if a0 > 0.3:
            ys = ys[:-1]
        buttons(p, p.body.grow(0.02), [0.0], ys, spec.get("buttons", (224, 218, 204)), 0.028, 0.012)
    elif t in ("tee", "sweater"):
        collar_ring(p, spec, 0.030, 0.012, 0, 0.035, "crew", lambda x: rib(x, spec), base=1.03)
    elif t == "turtle":
        turtle(p, spec)


def rib(x, spec, r=0.045):
    cl.knit(x, spec["color"], r, depth=0.55)
    x.mul(0.94)


def turtle(p, spec):
    def paint(x):
        cl.knit(x, spec["color"], 0.052, depth=0.8)
        f = Folds(x.L, 3)
        f.rings(0.05, 0.19, 3, 0.035, 0.012, 0.9, 6)
        f.paint(x)
        x.mul(1 - 0.35 * smooth(x.B, x.chart.h * 0.62, x.chart.h * 0.8))
    collar_ring(p, spec, 0.185, 0.004, 0, 0.045, "turtle", paint, flare=0.028, base=1.0, lean=0.05)


def hips(p, spec, belt=None, y1=-0.56):
    """the part of the trousers that sits on the torso, with belt loops and buckle"""
    prof = p.body.grow(0.028)
    q = prof.at(-1.0)
    ys = [-1.01, -0.80, y1]
    inn = dict(prof.at(y1), hx=0.62, hz=0.30)
    bot = dict(q, hx=q["hx"] - 0.10, hz=q["hz"] - 0.08)
    mid = dict(q, hx=0.45, hz=0.10, r=0.09)
    P = tube(prof, ys, [(-1.02, mid), (-1.055, bot)], [(y1 + 0.02, inn)], None, nf=4, nc=2, ns=1)
    V = arc(P, 1)
    c, th = spec["color"], spec.get("thread") or thread(spec["color"])

    def paint(x):
        L = Land(prof.at(-0.8), x.chart.w, False)
        cl.cloth(x, spec["cloth"], c)
        f = Folds(x.L, p.seed + 31)
        for s in (-1, 1):
            f.fan(L.front(s * 0.22), -0.93, 3, 25 * s, 16, 0.42, 0.040, 0.014, 0.05, 0.08)
        f.rings(-0.97, -0.80, 3, 0.035, 0.008, 0.7)
        f.paint(x)
        cl.seam(x, [(0, -1.1), (0, -0.60)], 0.012)
        cl.stitch(x, [(-0.075, -0.62), (-0.07, -0.90), (0.0, -0.985)], th)
        for s in (-1, 1):
            cl.seam(x, [(L.side(s), -1.1), (L.side(s), -0.55)], 0.010)
            pk = [(L.front(s * 0.50), -0.64), (L.front(s * 0.62), -0.80), (L.front(s * 0.92), -0.93)] if spec.get("style") == "jeans" else [(L.front(s * 0.66), -0.64), (L.front(s * 0.86), -1.0)]
            cl.seam(x, pk, 0.014)
            cl.stitch(x, [(a + s * 0.028, b - 0.012) for a, b in pk], th)
        if spec.get("style") == "jeans":
            for s in (-1, 1):
                cl.seam(x, [(L.back(s * 0.95), -0.66), (L.back(s * 0.02), -0.76)], 0.010)
        finish_cloth(x, p, L, spec, -1.0, top=False)
        x.mul(1 - 0.25 * np.exp(-(((x.B + 0.60) / 0.06) ** 2)))
    g = chart_for("hips", P, paint, 0.9, B0=-1.01 - V[2])
    p.add("Clothes_Torso", g)
    if belt:
        add_belt(p, belt, prof, spec)
    return prof


def add_belt(p, spec, prof, trousers=None, y=-0.655, w=0.125):
    b = prof.grow(0.030)
    qs = [(y - w / 2, prof.at(y)), (y - w / 2, b.at(y)), (y + w / 2, b.at(y)), (y + w / 2, prof.at(y))]
    P = tube(prof, [], qs, [], None, nf=4, nc=2, ns=1)

    def paint(x):
        cl.leather(x, spec.get("color", (46, 32, 24)), 0.42, 0.7, 0.8)
        h = x.chart.h
        for q in (h / 2 - 0.045, h / 2 + 0.045):
            cl.stitch(x, [(-x.L / 2, q), (x.L / 2, q)], thread(spec.get("color", (46, 32, 24))), 0.006, 0.036)
        for k in range(4):
            m = np.exp(-((np.hypot(x.A + 0.30 + k * 0.075, x.B - h / 2) / 0.012) ** 4))
            x.mul(1 - 0.8 * m)
            x.z -= m * 0.01
        cl.edge_wear(x, np.exp(-(((np.abs(x.B - h / 2) - w / 2 + 0.01) / 0.012) ** 2)), (150, 118, 86), 0.5)
    p.add("Clothes_Torso", chart_for("belt", P, paint, 0.9))
    bc = {"gold": (176, 134, 62), "steel": (138, 138, 140), "brass": (150, 118, 66)}[spec.get("buckle", "steel")]
    bw, bh = spec.get("size", (0.27, 0.185))
    # frame of the buckle: a ring with a rectangular outline
    q = b.at(y)
    k = 12
    t = np.linspace(0, 2 * np.pi, k + 1) + np.pi / k
    sq = lambda c: np.sign(c) * np.minimum(1, np.abs(c) * 1.30)
    zf = b.front(0, y)[2]
    rows = []
    for s, z in ((1.0, 0.004), (1.0, -0.030), (0.90, -0.042), (0.66, -0.042), (0.60, -0.026), (0.60, 0.004)):
        rows.append(np.stack([-sq(np.cos(t)) * bw / 2 * s, y + sq(np.sin(t)) * bh / 2 * (s if s > 0.8 else s * 0.92), np.full(k + 1, zf + z)], 1))
    p.add("Clothes_Torso", chart_for("buckle", np.stack(rows, 1), lambda x: buckle_paint(x, bc), 1.2))
    pin = np.array([[bw * 0.40, y, zf - 0.040], [0.0, y, zf - 0.036], [-bw * 0.46, y, zf - 0.050]])
    p.add("Clothes_Torso", Grid(rope(pin, 0.012, 4), p.chart("metal_" + spec.get("buckle", "steel"), 0.14, 0.08, lambda x: cl.metal(x, bc), 1)))
    if trousers and trousers.get("loops", True) and not p.belt_hidden:
        th = trousers.get("thread") or thread(trousers["color"])

        def lp(x):
            cl.cloth(x, trousers["cloth"], trousers["color"])
            for s in (-1, 1):
                cl.stitch(x, [(s * x.chart.w * 0.24, 0), (s * x.chart.w * 0.24, x.chart.h)], th, 0.006, 0.034)
            cl.edge_wear(x, np.abs(x.A) / x.chart.w, None, 0.4)
        ch = None
        for xx, face in ((0.40, 0), (-0.40, 0), (0.74, 0), (-0.74, 0), (0.0, 1), (0.62, 1), (-0.62, 1)):
            f = b.back if face else b.front
            s = -1 if face else 1
            top = np.stack([[f(xx + s * d, yy, 0.016) for yy in (y - w / 2 - 0.03, y + w / 2 + 0.028)] for d in (0.032, -0.032)])
            P = slab(top, 0.016, 0.02)
            if ch is None:
                g = chart_for("loop", P, lp, 1.0)
                ch = g.chart
            else:
                g = Grid(P, ch)
            p.add("Clothes_Torso", g)


def buckle_paint(x, c):
    cl.metal(x, c, 0.30)
    v = x.v
    x.mul(0.75 + 0.45 * smooth(v, 0.25, 0.5) - 0.45 * smooth(v, 0.72, 0.9))
    s = np.clip(x.grain(8, 1, 3) - 1.2, 0, 1)
    x.mul(1 + 0.25 * s)


def lapels(p, prof, spec, y_break, gap, w=0.24, notch=0.80, h=0.034, off=0.0, paint=None, weight=1.0, top=0.93):
    """the turned-over front edges of a coat or jacket"""
    ch = None
    ys = np.linspace(y_break, top, 9)
    t = (ys - y_break) / (top - y_break)
    wd = w * np.interp(t, [0, 0.25, 0.62, 0.74, 0.76, 1.0], [0.10, 0.52, 0.96, 1.0, 0.70, 0.62])
    pk = 0.05 * np.interp(t, [0, 0.6, 0.74, 0.76, 1], [0, 0, 1, 0, 0])  # the point looks up
    rows = []
    for u in (1.0, 0.5, 0.0):  # from the outer edge to the slit: his left side is built (x < 0), seen from outside: slit is on the left
        rows.append([prof.front(-(gap(y) - 0.012 + wd[i] * (1 - u)), y + pk[i] * (1 - u), off + h * (0.8 + 0.5 * (u == 0.5))) for i, y in enumerate(ys)])
    P = slab(np.array(rows), h, 0.02)

    def pt(x):
        cl.cloth(x, spec["cloth"], spec.get("collar_color", spec["color"]))
        th = spec.get("thread") or thread(spec["color"])
        W = x.chart.w
        cl.stitch(x, [(W / 2 - 0.055, 0.0), (W / 2 - 0.055, x.chart.h)], th, k=0.55)
        cl.edge_wear(x, smooth(np.abs(x.A), W / 2 - 0.07, W / 2 - 0.02), None, 0.4 * spec.get("worn", 0.4))
        cl.dirt(x, np.full_like(x.A, 0.2), k=0.3 * spec.get("dirt", 0.3))
    g = chart_for("lapel", P, paint or pt, weight, B0=0)
    p.add("Clothes_Torso", g)
    p.add("Clothes_Torso", g.mirrored())
    return g


def flap(p, prof, xx, y, w, h, paint, off=0.0, thick=0.03, name="flap", tilt=0.0, both=True, piece="Clothes_Torso"):
    """a pocket flap or a pocket as a real piece of cloth on the front"""
    xs = np.linspace(xx + w / 2, xx - w / 2, 4)
    ys = np.linspace(y - h, y, 3)
    top = np.stack([[prof.front(a, b + tilt * (a - xx), off + thick * (1.0 if j else 1.15)) for j, b in enumerate(ys)] for a in xs])
    g = chart_for(name, slab(top, thick, 0.02), paint, 1.0, B0=0)
    p.add(piece, g)
    if both:
        p.add(piece, g.mirrored())
    return g


def flap_paint(spec, button=None):
    def f(x):
        cl.cloth(x, spec["cloth"], spec["color"])
        W, H = x.chart.w, x.chart.h
        th = spec.get("thread") or thread(spec["color"])
        e = 0.055
        cl.stitch(x, [(-W / 2 + e, H), (-W / 2 + e, e), (W / 2 - e, e), (W / 2 - e, H)], th, k=0.65)
        cl.edge_wear(x, smooth(np.maximum(np.abs(x.A) - W / 2, -x.B) + 0.06, 0, 0.05), None, 0.45 * spec.get("worn", 0.4))
        cl.dirt(x, np.full_like(x.A, 0.3), k=0.4 * spec.get("dirt", 0.3))
        if button:
            m = 1 - smooth(np.hypot(x.A, x.B - H * 0.42), 0.022, 0.030)
            x.z += m * 0.01
            x.tint(m, col(button))
    return f


# ================================================================ arms
def arm_prof(p, o=0.055):
    """sleeve of the LEFT arm: its inner side is +x and touches the chest"""
    if p.woman:
        y = [-1.0, -0.72, -0.35, 0.0, 0.45, 0.80, 0.95]
        hx = np.array([0.30, 0.305, 0.325, 0.345, 0.365, 0.370, 0.355]) + o * 0.8
        hz = np.array([0.31, 0.315, 0.345, 0.365, 0.385, 0.390, 0.37]) + o * 0.8
        cx = 0.60 - hx  # inner side stays at the chest
        return Prof(y, hx=hx, hz=hz, r=0.20, cx=cx * np.array([0.55, 0.62, 0.72, 0.85, 1, 1, 1]), bow=0.012)
    y = [-1.0, -0.72, -0.35, 0.0, 0.45, 0.80, 0.95]
    k = p.arm_k
    hx = np.array([0.5, 0.5, 0.505, 0.51, 0.515, 0.515, 0.508]) + o
    hz = np.array([0.5, 0.5, 0.505, 0.51, 0.515, 0.515, 0.508]) + o
    return Prof(y, hx=hx * k, hz=hz * k, r=0.16, cx=-(hx * k - 0.525), bow=0.015)


def sleeve(p, spec, y0, folds, paint, name="sleeve", o=0.055, nf=4, step=0.20, weight=0.92, cuff_in=0.07, close=False):
    prof = arm_prof(p, o)
    top = 0.86 if not p.woman else 0.80
    ys = np.linspace(y0, top, int(max(3, round((top - y0) / step))) + 1)
    a, b = prof.at(y0), prof.at(top)
    inn = dict(a, hx=a["hx"] - cuff_in, hz=a["hz"] - cuff_in, r=max(0.05, a["r"] - 0.03))
    d = p.lift
    r = b["r"]
    after = [(0.955, dict(b, hx=b["hx"] - 0.018, hz=b["hz"] - 0.018, r=r, cx=b["cx"] + 0.012)),
             (1.025 + d, dict(b, hx=b["hx"] - 0.085, hz=b["hz"] - 0.080, r=r, bow=0, cx=b["cx"] + 0.045)),
             (1.054 + d, dict(b, hx=b["hx"] - 0.21, hz=b["hz"] - 0.20, r=r * 0.8, bow=0, cx=b["cx"] + 0.07)),
             (1.056 + d, dict(b, hx=0.03, hz=0.03, r=0.02, bow=0, cx=b["cx"] + 0.08))]
    if p.woman:
        after = [(0.915, dict(b, hx=b["hx"] - 0.035, hz=b["hz"] - 0.030, r=r, cx=b["cx"] + 0.03)), (0.985, dict(b, hx=b["hx"] - 0.105, hz=b["hz"] - 0.10, r=r * 0.9, bow=0, cx=b["cx"] + 0.08)), (1.025, dict(b, hx=b["hx"] - 0.22, hz=b["hz"] - 0.21, r=r * 0.7, bow=0, cx=b["cx"] + 0.15)), (1.032, dict(b, hx=0.03, hz=0.03, r=0.02, bow=0, cx=b["cx"] + 0.18))]
    before = [(y0 + 0.005, inn)]
    if spec.get("gather") and spec.get("cuff"):  # a shirt sleeve is wide and is gathered into a narrow cuff
        c = spec["cuff"]
        n = lambda q, d: dict(q, hx=q["hx"] + d, hz=q["hz"] + d)
        before = [(y0 + 0.005, n(inn, 0.0)), (y0, n(a, -0.030)), (y0 + c - 0.01, n(prof.at(y0 + c), -0.030)), (y0 + c - 0.005, n(prof.at(y0 + c), 0.012))]
        ys = np.linspace(y0 + c + 0.055, top, int(max(3, round((top - y0 - c) / step))) + 1)
    P = tube(prof, ys, before, after, folds, 1.0, nf=nf, nc=1, ns=nf // 2, limit=-0.012 if not p.woman else -0.03)
    V = arc(P, 1)
    g = chart_for(name, P, paint, weight, B0=ys[0] - V[len(before)])
    p.add_pair("Clothes_%sArm", g)
    return g


def sleeve_folds(p, L, seed, y0, k=1.0, soft=1.0):
    """an arm that is used: the elbow is bent often, the cloth is pushed together above the cuff"""
    f = Folds(L, seed)
    if y0 < -0.3:
        f.fan(0.10, 0.02, 5, 8, 30, 0.95, 0.055, 0.030 * k, 0.10, 0.24, 0.10)  # inner bend, in front
        f.fan(-L * 0.25, -0.02, 4, -16, 22, 0.70, 0.055, 0.024 * k, 0.12, 0.24)
        f.fan(L * 0.25, 0.0, 4, 18, 22, 0.70, 0.055, 0.024 * k, 0.12, 0.24)
        f.fan(L * 0.48, 0.02, 3, 0, 14, 0.6, 0.07, 0.018 * k, 0.12, 0.20)
        f.rings(y0 + 0.10, y0 + 0.36, 4, 0.045 * soft, 0.021 * k, 1.05)
    f.fan(-0.2, 0.62, 3, 58, 14, 0.62, 0.065, 0.020 * k, 0.2, 0.14)
    f.fan(L * 0.42, 0.60, 3, 122, 14, 0.62, 0.065, 0.020 * k, 0.2, 0.14)
    f.fan(L * 0.2, 0.55, 2, 84, 12, 0.6, 0.075, 0.016 * k, 0.1, 0.1)
    return f


def sleeve_paint(p, spec, f, y0, cuff=0.0, extra=None):
    def paint(x):
        cl.cloth(x, spec["cloth"], spec.get("sleeve_color", spec["color"]))
        if spec.get("pattern"):
            cl.pattern(x, *spec["pattern"])
        f.paint(x)
        th = spec.get("thread") or thread(spec["color"])
        L = x.L
        cl.seam(x, [(-L * 0.25, y0), (-L * 0.25, 0.95)], 0.009, dark=0.30)
        if cuff:
            ch = cuff
            cl.hem(x, y0, th, 0.014, ch)
            a = L * 0.30
            cl.seam(x, [(a, y0), (a, y0 + ch)], 0.012)
            m = 1 - smooth(np.hypot(x.A - a + 0.05, x.B - y0 - ch * 0.5), 0.022, 0.030)
            x.z += m * 0.012
            x.tint(m, col(spec.get("buttons", sh(spec["color"], 0.6))))
        else:
            cl.hem(x, y0, th, 0.010, 0.075)
        if extra:
            extra(x, y0, th)
        cl.crest_wear(x, 0.34 * spec.get("worn", 0.45))
        cl.edge_wear(x, np.exp(-(((x.B - y0) / 0.025) ** 2)), None, 0.6 * spec.get("worn", 0.45))
        el = np.exp(-(((np.abs(x.A) - L * 0.5) / 0.35) ** 2) - (((x.B + 0.02) / 0.22) ** 2))
        cl.edge_wear(x, el * 0.6, None, 0.35 * spec.get("worn", 0.45), 4)
        cl.dirt(x, 0.25 + 0.6 * smooth(y0 + 0.30 - x.B, 0, 0.3) + 0.4 * el, spec.get("dirtcol", (70, 58, 44)), 0.6 * spec.get("dirt", 0.35))
        x.mul(1 - 0.22 * np.exp(-(((x.X - 0.52) / 0.16) ** 2)) * smooth(x.B, -0.4, 0.6))  # beside the chest
    return paint


def sleeves(p, spec, extra=None):
    """long, short or rolled up"""
    how = spec.get("sleeves", "long")
    long_ = {"long": -0.70, "short": 0.12, "rolled": -0.08, "none": None}[how]
    o = spec.get("thick", 0.055)
    if how == "none":
        return
    if p.woman and how == "long":
        long_ = -0.74
    prof = arm_prof(p, o)
    q = prof.at(0)
    L = 2 * ((q["hx"] - q["r"]) * 2 + (q["hz"] - q["r"]) * 2) + 2 * np.pi * q["r"]
    f = sleeve_folds(p, L, p.seed + 41, long_, {"leather": 0.95, "canvas": 0.9, "wool": 0.9, "nylon": 1.05}.get(spec["cloth"], 1.0) * spec.get("folds", 1.0))
    cuff = spec.get("cuff", 0.0)
    if how != "long":
        cuff = 0
    sleeve(p, spec, long_, f, sleeve_paint(p, spec, f, long_, cuff, extra), o=o, step=0.245 if how == "long" else 0.25)
    if how == "rolled":
        y = long_
        a, b = prof.at(y), prof.at(y + 0.17)
        gr = lambda q, d: dict(q, hx=q["hx"] + d, hz=q["hz"] + d, r=q["r"] + d)
        rows = [(y + 0.01, gr(a, -0.06)), (y - 0.015, gr(a, 0.012)), (y + 0.02, gr(a, 0.038)), (y + 0.095, gr(a, 0.036)), (y + 0.105, gr(a, 0.022)), (y + 0.115, gr(a, 0.034)), (y + 0.185, gr(b, 0.028)), (y + 0.20, gr(b, -0.01))]
        fr = Folds(L, p.seed + 43)
        fr.rings(y + 0.02, y + 0.17, 4, 0.03, 0.010, 0.7, 14)
        P = tube(prof, [], rows, [], None, nf=4, nc=2, ns=2)

        def paint(x):
            c = spec.get("roll_color", spec["color"])
            cl.cloth(x, spec["cloth"], c)
            fr.paint(x, x.B + y)
            cl.edge_wear(x, np.clip((x.z - x.bl(x.z, 0.05)) / 0.02, 0, 1), None, 0.4)
            cl.dirt(x, np.full_like(x.A, 0.4), k=0.4 * spec.get("dirt", 0.3))
        p.add_pair("Clothes_%sArm", chart_for("roll", P, paint, 0.85))


def cuff_ring(p, spec, y0=-0.80, y1=-0.66, o=0.02, name="cuffring", paint=None):
    """knitted band or shirt cuff that looks out of the sleeve"""
    prof = arm_prof(p, o)
    a, b = prof.at(y0), prof.at(y1)
    gr = lambda q, d: dict(q, hx=q["hx"] + d, hz=q["hz"] + d)
    rows = [(y0 + 0.02, gr(a, -0.055)), (y0, gr(a, -0.012)), (y0 + 0.02, gr(a, 0.0)), (y1, gr(b, 0.0))]
    P = tube(prof, [], rows, [], None, nf=4, nc=2, ns=2)
    p.add_pair("Clothes_%sArm", chart_for(name, P, paint or (lambda x: rib(x, spec)), 0.8))


def hands(p, skin):
    """what one sees of hands and bare arms: a piece in the plain skin colour, without a picture. so the arm blocks stay invisible and never look through a sleeve.
    men: exactly the block with a soft edge, women: slimmer"""
    if not p.woman:
        y1 = -0.45 if p.long_sleeves else 0.45
        g = lambda d: dict(hx=(0.5 - d) * p.arm_k, hz=(0.5 - d) * p.arm_k, r=0.055 if d < 0.04 else 0.03)
        rows = [(-1.0, dict(hx=0.02, hz=0.02, r=0.01)), (-1.0, g(0.045)), (-0.986, g(0.014)), (-0.95, g(0.0)), (y1, g(0.0)), (y1, dict(hx=0.02, hz=0.02, r=0.01))]
        P = tube(Prof([0, 1], hx=1, hz=1, r=0.1), [], rows, [], None, nf=1, nc=1, ns=1)
        p.add_pair("Skin_%sArm", Grid(P, p.chart("skin", 0.1, 0.1, lambda x: cl.plain(x, skin), 1), smooth=60))
        return
    q = [(-1.0, 0.205, 0.215, 0.12), (-0.985, 0.262, 0.272, 0.15), (-0.90, 0.290, 0.302, 0.16), (-0.6, 0.290, 0.302, 0.16)]
    y1 = -0.45 if p.long_sleeves else 1.0
    rows = [(-1.0, dict(hx=0.02, hz=0.02, r=0.01, cx=0.09))] + [(y, dict(hx=a, hz=b, r=r, cx=0.09)) for y, a, b, r in q]
    if y1 > 0:
        rows += [(-0.2, dict(hx=0.315, hz=0.33, r=0.17, cx=0.14)), (0.4, dict(hx=0.345, hz=0.36, r=0.18, cx=0.22)), (0.9, dict(hx=0.32, hz=0.335, r=0.18, cx=0.25)), (0.96, dict(hx=0.24, hz=0.26, r=0.16, cx=0.30))]
    rows += [(y1, dict(hx=0.02, hz=0.02, r=0.01, cx=rows[-1][1]["cx"]))]
    P = tube(Prof([0, 1], hx=1, hz=1, r=0.1), [], rows, [], None, nf=2, nc=1, ns=1)
    ch = p.chart("skin", 0.1, 0.1, lambda x: cl.plain(x, skin), 1)
    p.add_pair("Skin_%sArm", Grid(P, ch))


# ================================================================ legs
def leg_prof(p, o=0.03, wide=1.0):
    """LEFT leg: its inner side is +x. a little air between the shins"""
    y = [-1.0, -0.66, -0.3, 0.1, 0.6, 1.0]
    if p.woman:
        hx = np.array([0.385, 0.385, 0.385, 0.405, 0.435, 0.445]) + o * 0.6
        hz = np.array([0.40, 0.40, 0.395, 0.415, 0.45, 0.465]) + o * 0.6
        inner = np.array([0.46, 0.46, 0.468, 0.478, 0.488, 0.492])
    else:
        hx = np.array([0.462, 0.462, 0.468, 0.478, 0.482, 0.478]) + o
        hz = np.array([0.475, 0.475, 0.475, 0.485, 0.49, 0.485]) + o
        inner = np.array([0.475, 0.475, 0.482, 0.49, 0.494, 0.496])
    return Prof(y, hx=hx * wide, hz=hz * wide, r=0.17, cx=inner - hx * wide, bow=0.012)


def trousers(p, spec, boots_y=-0.66):
    """spec: cloth, color, style jeans / trousers / work, turnup, crease"""
    prof = leg_prof(p, 0.035 if spec.get("cloth") != "denim" else 0.032, spec.get("wide", 1.0))
    y0 = boots_y
    q = prof.at(0)
    L = 2 * ((q["hx"] - q["r"]) * 2 + (q["hz"] - q["r"]) * 2) + 2 * np.pi * q["r"]
    f = Folds(L, p.seed + 61)
    k = spec.get("folds", 1.0)
    f.fan(0.0, 0.16, 4, 0, 20, 0.70, 0.055, 0.016 * k, 0.08, 0.20)
    f.fan(L * 0.5, 0.10, 5, 0, 24, 0.95, 0.050, 0.026 * k, 0.08, 0.24)
    f.fan(-L * 0.25, 0.12, 3, 14, 16, 0.6, 0.055, 0.020 * k, 0.1, 0.22)
    f.fan(L * 0.25, 0.12, 3, -14, 16, 0.6, 0.055, 0.020 * k, 0.1, 0.22)
    f.rings(y0 + 0.07, y0 + 0.36, 4, 0.048, 0.030 * k, 1.05, 11)
    f.fan(-0.05, y0 + 0.17, 3, 0, 12, 0.85, 0.050, 0.030 * k, 0.06, 0.10)
    f.fan(-0.28, 0.80, 4, 28, 18, 0.60, 0.050, 0.018 * k, 0.06, 0.16)
    f.fan(-L * 0.42, 0.78, 3, -30, 18, 0.55, 0.050, 0.016 * k, 0.06, 0.16)
    ys = np.concatenate([np.linspace(y0, y0 + 0.36, 4), np.linspace(y0 + 0.36, 0.95, 6)[1:]])
    a, b = prof.at(y0), prof.at(0.95)
    before = [(y0 + 0.14, dict(a, hx=a["hx"] - 0.10, hz=a["hz"] - 0.10)), (y0 + 0.01, dict(a, hx=a["hx"] - 0.045, hz=a["hz"] - 0.045))]
    after = [(1.015, dict(b, hx=b["hx"] - 0.03, hz=b["hz"] - 0.03)), (1.03, dict(b, hx=0.03, hz=0.03, r=0.02))]
    if getattr(p, "coat_ring", None):  # under a long coat only the lowest part is seen
        ys = np.array([y0, y0 + 0.14, y0 + 0.32, 0.95])
        before = before[1:]
    P = tube(prof, ys, before, after, f, 1.0, nf=4, nc=1, ns=2, limit=-0.05)
    # the hem lies on the shoe: higher in front
    V = arc(P, 1)
    c, th = spec["color"], spec.get("thread") or thread(spec["color"])
    style = spec.get("style", "trousers")

    def paint(x):
        cl.cloth(x, spec["cloth"], c)
        if spec.get("pattern"):
            cl.pattern(x, *spec["pattern"])
        f.paint(x)
        L = x.L
        out, inn = L * 0.25, -L * 0.25  # his left leg: outer side is -x = to the right of the picture
        cl.seam(x, [(out, y0), (out, 1.05)], 0.012)
        cl.seam(x, [(inn, y0), (inn, 1.05)], 0.012)
        if style != "trousers":
            for d in (-0.028, 0.028):
                cl.stitch(x, [(inn + d, y0), (inn + d, 1.05)], th)
            cl.stitch(x, [(out - 0.028, 0.6), (out - 0.028, 1.05)], th)
        bk = lambda xx: (L / 2 + xx if xx < 0 else -L / 2 + xx)
        if style == "jeans":
            w = 0.21
            for wx in (0.0,):
                pts = [(L / 2 - w - 0.02, 0.88), (L / 2 - w - 0.02, 0.50), (L / 2 - 0.05, 0.42)]
            # the pocket behind crosses the end of the picture: painted in two halves
            for s in (-1, 1):
                a0 = s * L / 2
                pk = [(a0 - s * 0.0, 0.875), (a0 - s * w, 0.875), (a0 - s * w * 0.94, 0.50), (a0, 0.425), (a0 + s * 0.05, 0.43), (a0 + s * 0.05, 0.875), (a0, 0.875)]
                cl.patch(x, pk, 0.016, th, 0.34, 1.04)
                cl.stitch(x, [(a0 - s * w * 0.97, 0.815), (a0 + s * 0.05, 0.815)], th)
            fade = np.exp(-((x.A / (L * 0.15)) ** 2)) * smooth(x.B, -0.55, -0.1) * (1 - smooth(x.B, 0.55, 0.95))
            cc = col(c) * 0.52 + col((158, 172, 196)) * 0.48
            n = x.noise(2.4, 91, 3)
            x.tint(fade * (0.35 + 0.8 * n), cc, 0.55 * spec.get("worn", 0.5))
            kb = np.exp(-(((np.abs(x.A) - L / 2) / 0.28) ** 2) - (((x.B - 0.1) / 0.3) ** 2))
            x.tint(kb * (0.3 + 0.8 * n), cc, 0.30 * spec.get("worn", 0.5))
        if style == "work":
            pk = rect(out - 0.30, -0.02, out + 0.22, 0.46)
            cl.patch(x, pk, 0.020, th, 0.36, 1.03)
            cl.patch(x, rect(out - 0.32, 0.36, out + 0.24, 0.52), 0.016, th, 0.36, 0.97)
            cl.patch(x, rect(-0.30, -0.28, 0.30, 0.36), 0.010, th, 0.26, 0.98)
        if style == "trousers":
            if spec.get("crease", True):
                for a0 in (0.0, -L / 2 + 0.004, L / 2 - 0.004):
                    d = np.abs(x.A - a0)
                    m = np.exp(-((d / 0.018) ** 2)) * smooth(x.B, y0, y0 + 0.2) * (1 - smooth(x.B, 0.55, 0.9))
                    x.z += m * 0.010
                    x.mul(1 + 0.07 * m)
            for s in (-1, 1):
                a0 = s * L / 2
                cl.seam(x, [(a0 - s * 0.22, 0.72), (a0 + s * 0.02, 0.72)], 0.018, 0.012, 0.5)
        cl.seam(x, [(0.02 + out * 0.45, 1.05), (out, 0.80)] if style != "work" else [(out * 0.5, 1.05), (out * 0.98, 0.84)], 0.014)
        cl.hem(x, y0, th if style != "trousers" else None, 0.014, spec.get("turnup", 0.075))
        cl.crest_wear(x, 0.40 * spec.get("worn", 0.45))
        cl.edge_wear(x, np.exp(-(((x.B - y0) / 0.025) ** 2)), None, 0.7 * spec.get("worn", 0.45), 2)
        knee = np.exp(-((x.A / 0.32) ** 2) - (((x.B - 0.08) / 0.26) ** 2))
        cl.dirt(x, 0.15 + 0.85 * smooth(y0 + 0.42 - x.B, 0, 0.42) + 0.35 * knee, spec.get("dirtcol", (82, 70, 54)), 0.62 * spec.get("dirt", 0.4))
        x.mul(1 - 0.16 * np.exp(-(((x.X - 0.5) / 0.22) ** 2)))  # between the legs
        x.mul(1 - 0.20 * smooth(x.B, 0.86, 1.02))
    g = chart_for("leg", P, paint, 0.92, B0=y0 - V[len(before)])
    p.add_pair("Clothes_%sLeg", g)
    return prof


def shoes(p, spec, hem_y=-0.66):
    """boots (work), chelsea (smooth ankle boot), sneakers, dress"""
    kind = spec.get("type", "boots")
    W = 0.445 if p.woman else 0.485
    cx = 0.46 - W if p.woman else 0.478 - W
    toe = {"boots": 0.655, "chelsea": 0.65, "sneakers": 0.665, "dress": 0.685}[kind] - (0.05 if p.woman else 0)
    zb = 0.475 if p.woman else 0.50
    sole_h = {"boots": 0.105, "chelsea": 0.075, "sneakers": 0.12, "dress": 0.06}[kind]
    ys_ = -1.0 + sole_h
    top = hem_y + 0.16
    e = {"boots": 0.030, "chelsea": 0.016, "sneakers": 0.016, "dress": 0.022}[kind]
    zt = 0.80 if kind in ("dress", "chelsea") else 1.0

    def sec(y, zf, w, r, zback=zb):
        return (y, dict(hx=w, hz=(zf + zback) / 2, cz=(zback - zf) / 2, r=r, cx=cx + (W - w) * 0.55, bow=0.02 if zf > 0.56 else 0.008))
    rt = 0.27 if kind != "dress" else 0.31
    h = [sec(-0.995, toe + e - 0.01, W + e * 0.5 - 0.005, rt), sec(ys_ - 0.012, toe + e, W + e * 0.5, rt), sec(ys_, toe - 0.004, W - 0.012, rt - 0.01),
         sec(ys_ + 0.095, toe - 0.012, W - 0.006, rt - 0.01), sec(-0.775, 0.590, W - 0.03, 0.22), sec(-0.70, 0.50, W - 0.045, 0.19), sec(top, 0.455, W - 0.055, 0.17, 0.44)]
    hs = [q for q in h]
    P = tube(None, [], hs, [], None, nf=4, nc=2, ns=2)
    c = spec.get("color", (64, 46, 34))
    sc = spec.get("sole", (34, 30, 28) if kind != "sneakers" else (196, 190, 178))
    V = arc(P, 1)
    Bs = float(V[2])  # where the sole ends on the picture
    lace = spec.get("lace", sh(c, 0.45) if kind != "sneakers" else (206, 202, 192))

    def paint(x):
        mat = spec.get("cloth", "leather")
        if mat == "leather":
            cl.leather(x, c, 0.42 if kind != "dress" else 0.28, 0.45 if kind != "dress" else 0.25, spec.get("worn", 0.6))
        else:
            cl.cloth(x, mat, c)
        th = spec.get("thread") or thread(c)
        L = x.L
        up = x.B - Bs
        zf = -x.Z
        n = x.noise(4, 21, 3)
        if kind in ("boots", "sneakers", "dress"):
            # toe cap: a line across the foot
            zc = 0.36 if kind != "sneakers" else 0.42
            d = zf - zc - 0.05 * np.clip(np.abs(x.X - cx) / W, 0, 1) ** 2
            on = (up > 0).astype(F) * (x.Y < -0.70)
            m = np.exp(-((d / 0.010) ** 2)) * on
            x.z -= m * 0.010
            x.mul(1 - 0.45 * m)
            cap = smooth(d, 0, 0.01) * on
            x.z += cap * 0.010
            if kind == "sneakers":
                x.tint(cap, col(sc) * 0.96, 0.95)
            if kind == "boots":
                for o in (0.026, 0.046):
                    t = np.abs(((x.X * 1.0) / 0.044) % 1 - 0.5)
                    st = np.exp(-(((d - o) / 0.006) ** 2)) * on * (t < 0.33)
                    x.tint(st, col(th), 0.8)
                    x.z += st * 0.003
        if kind != "chelsea" :
            # tongue with laces in the middle of the front
            half = 0.105
            on = smooth(x.B, Bs + 0.15, Bs + 0.17)
            tg = smooth(half - np.abs(x.A), -0.004, 0.006) * on
            x.z -= tg * 0.016
            x.mul(1 - 0.42 * tg)
            e_ = np.exp(-(((np.abs(x.A) - half - 0.008) / 0.012) ** 2)) * on
            x.z += e_ * 0.012
            k = 0
            b = Bs + 0.185
            while b < x.chart.h - 0.02:
                for s in (-1, 1):
                    q = [(s * (half + 0.045), b), (-s * (half + 0.045), b + 0.052)]
                    dd, ss, _ = x.path(q, 0.05)
                    m = smooth(0.0135 - dd, -0.002, 0.004)
                    x.z = np.maximum(x.z, m * (0.018 + 0.004 * (s > 0)))
                    tw = 0.82 + 0.3 * (np.sin(ss * 2 * np.pi / 0.03) * 0.5 + 0.5)
                    x.tint(m, col(lace), 0.96)
                    x.c = x.c * (1 - m[..., None]) + np.clip(x.c * tw[..., None], 0, 1) * m[..., None]
                    x.mul(1 - 0.5 * np.exp(-(((dd - 0.020) / 0.008) ** 2)))
                    ey = np.hypot(x.A - s * (half + 0.045), x.B - b)
                    r_ = np.exp(-(((ey - 0.020) / 0.007) ** 2))
                    x.tint(r_, col((132, 122, 104)), 0.9)
                    x.z += r_ * 0.006
                b += 0.060
                k += 1
        else:  # chelsea: elastic on both sides
            for s in (-1, 1):
                a0 = s * L * 0.25
                el = smooth(0.13 - np.abs(x.A - a0) - 0.10 * (1 - smooth(up, 0.10, 0.34)), -0.004, 0.006) * smooth(up, 0.17, 0.20)
                rb = np.abs(((x.A / 0.022) % 1) - 0.5) * 2
                x.tint(el, col(sh(c, 0.45)), 0.9)
                x.z += el * (rb * 0.006 - 0.008)
                x.mul(1 - 0.25 * el * (1 - rb))
        # heel piece and side seam
        for s in (-1, 1):
            q = [(s * L * 0.36, Bs), (s * L * 0.35, Bs + 0.24), (s * L * 0.38, Bs + 0.50)]
            if kind != "chelsea":
                cl.seam(x, q, 0.008)
                cl.stitch(x, [(a + s * 0.022, b) for a, b in q], th, k=0.7)
        # creases where the toes bend
        f = Folds(L, p.seed + 71)
        for s in (-1, 1):
            f.fan(s * 0.42, Bs + 0.12, 3, 90 + s * 20, 16, 0.22, 0.016, 0.010, 0.05, 0.02)
            f.fan(s * 0.30, Bs + 0.30, 3, s * 12, 14, 0.30, 0.022, 0.010, 0.06, 0.05)
        if mat == "leather":
            f.paint(x)
        # scuffed toe and dust
        w = spec.get("worn", 0.6)
        cl.edge_wear(x, smooth(zf, 0.42, 0.68) * (up > 0) * 0.8, (150, 120, 92) if light(c) < 140 else None, 0.55 * w)
        cl.crest_wear(x, 0.35 * w)
        cl.dirt(x, 0.2 + 0.8 * smooth(0.22 - up, 0, 0.22), (104, 90, 70), 0.55 * spec.get("dirt", 0.5))
        # sole
        s = smooth(-up, -0.004, 0.004)
        x.tint(s, col(sc), 1)
        x.r = x.r * (1 - s) + 0.85 * s
        x.mul(1 - s * 0.18 * (np.abs(((x.B / 0.024) % 1) - 0.5) < 0.16) * (kind != "dress"))
        x.mul(1 - 0.6 * np.exp(-((up / 0.010) ** 2)))
        if kind in ("boots", "dress"):
            wl = np.exp(-(((up + 0.012) / 0.007) ** 2))
            t = np.abs(((x.A / 0.036) % 1) - 0.5)
            x.tint(wl * (t < 0.34), col((158, 134, 96)), 0.75 if kind == "boots" else 0.4)
        if kind == "sneakers":
            x.tint(np.exp(-(((up + 0.055) / 0.010) ** 2)), col(sh(c, 0.9)), 0.8)
        cl.dirt(x, s, (92, 78, 60), 0.75 * spec.get("dirt", 0.5), 3)
        x.mul(1 - 0.45 * smooth(x.Y, hem_y - 0.10, hem_y + 0.02))  # under the hem
    g = chart_for("shoe", P, paint, 1.05)
    p.add_pair("Clothes_%sLeg", g)
    # the sole from below
    R = P[:, 0]
    S = np.stack([R * [1, 1, 1] + (np.array([cx, 0, (zb - toe) / 2]) - R) * [q, 0, q] for q in (0.0, 0.999)], 1)
    S = S[::-1]
    S[..., 1] = -0.995

    def under_paint(x):
        cl.plain(x, sh(sc, 0.8), 0.9)
        a, b = x.X, x.Z
        t = np.abs((((np.abs(a - cx) * 0.7 + b) / 0.085) % 1) - 0.5) * 2
        ed = np.hypot((a - cx) / W, (b + (toe - zb) / 2) / ((toe + zb) / 2))
        tr = smooth(t, 0.35, 0.55) * (ed < 0.93)
        gap = smooth(np.abs(b - 0.10), 0.05, 0.07)
        x.z += tr * gap * 0.02
        x.mul(0.62 + 0.45 * tr * gap)
        cl.dirt(x, np.full_like(a, 0.8), (98, 84, 64), 0.8)
    p.add_pair("Clothes_%sLeg", chart_for("sole", S, under_paint, 0.35))


def coat_legs(p, spec, y1, folds=True, o=0.125, y_top=1.0):
    """the lower half of a long coat: it is sewn to the legs, so it opens in front and behind when he walks or sits. LEFT half"""
    prof = leg_prof(p, 0.03)
    hx = float(prof.at(0.6)["hx"])
    qt, qb = p.coat_ring, 0.05  # outline of the torso part at its hem: outer x, front z, back z
    ys = np.linspace(y1, y_top, 7)
    nodes = []
    L = []
    for y in ys:
        t = (y_top - y) / 1.0
        ox = qt[0] - 0.5 - 0.004 + 0.030 * t  # outer side in leg space (his left = -x)
        fz, bz = qt[1] - 0.002 + 0.020 * t, qt[2] - 0.002 + 0.030 * t
        r = 0.20
        gf, gb = p.coat_gap + 0.03 * t, 0.012 + 0.02 * t  # slit in front and behind (distance to the middle line)
        xi = 0.5
        pts = [(xi - gf - 0.01, -fz + 0.05), (xi - gf, -fz)]
        fx = -ox + r
        for q in (0.35, 0.7, 1.0):
            pts.append((xi - gf + (fx - (xi - gf)) * q, -fz))
        for a in (30, 60, 90):
            a = np.radians(a)
            pts.append((fx - r * np.sin(a), -fz + r - r * np.cos(a)))
        for q in (0.5, 1.0):
            pts.append((-ox, (-fz + r) + (bz - r + fz - r) * q))
        for a in (30, 60, 90):
            a = np.radians(a)
            pts.append((-ox + r - r * np.cos(a), bz - r + r * np.sin(a)))
        for q in (0.4, 0.75, 1.0):
            pts.append((fx + (xi - gb - fx) * q, bz))
        pts.append((xi - gb - 0.008, bz - 0.05))
        L.append(np.array([(a, y, b) for a, b in pts]))
    P = np.stack(L, 1)
    U, V = arc(P, 0), arc(P, 1)
    f = Folds(None, p.seed + 81)
    f.drape(y1 + 0.35, 9, 1.0, 0.085, 0.030, -U[-1] / 2 + 0.15, U[-1] / 2 - 0.15, 6)
    z = f.at((U - U[-1] / 2)[:, None] + 0 * V[None], V[None] + y1 + 0 * U[:, None], 0.05) * np.interp(ys, [y1, y_top - 0.25, y_top], [1.15, 0.7, 0.0])[None]
    z[0] = z[-1] = 0
    P = P + normals(P) * z[..., None]
    # hem: thickness, then the dark inside up again
    N = normals(P)
    e = P[:, 0] - N[:, 0] * 0.035 + [0, 0.004, 0]
    e[0], e[-1] = P[0, 0], P[-1, 0]
    P2 = np.concatenate([e[:, None], P], 1)
    V2 = arc(P2, 1)

    def paint(x):
        cl.cloth(x, spec["cloth"], spec["color"])
        f.paint(x)
        th = spec.get("thread") or thread(spec["color"])
        W = x.chart.w
        cl.seam(x, [(0.02, y1), (0.02, 1.1)], 0.010)
        cl.hem(x, y1, None, 0.012, 0.10)
        for s in (-1, 1):
            cl.stitch(x, [(s * (W / 2 - 0.10), y1), (s * (W / 2 - 0.10), 1.05)], th, k=0.45)
        cl.crest_wear(x, 0.3 * spec.get("worn", 0.4))
        cl.edge_wear(x, np.exp(-(((x.B - y1) / 0.03) ** 2)) + smooth(np.abs(x.A), W / 2 - 0.09, W / 2 - 0.05), None, 0.4 * spec.get("worn", 0.4))
        cl.dirt(x, 0.15 + 0.9 * smooth(y1 + 0.45 - x.B, 0, 0.45), (92, 82, 68), 0.6 * spec.get("dirt", 0.35))
    g = chart_for("coatleg", P2, paint, 0.92, B0=y1 - V2[1])
    p.add_pair("Clothes_%sLeg", g)
    # the lining
    I = P - N * 0.032
    I[0], I[-1] = P[0], P[-1]
    I = I[::-1][:, [0, 2, 4, 6]]
    ch = p.chart("lining", 0.3, 0.3, lambda x: (cl.plain(x, sh(spec.get("lining_color", spec["color"]), 0.42), 0.8), None)[1], 0.5)
    p.add_pair("Clothes_%sLeg", Grid(I, ch))
