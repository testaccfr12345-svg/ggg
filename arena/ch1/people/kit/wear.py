"""wear.py: the tools of the tailor.
THE LAW (owner, 28 Dec 2026): PURE CLASSIC R6. Straight blocks with crisp corners for men AND women. Clothes = tight shells 0.02 to 0.04 over the
block, details lie flat on them. No waist, no round shoulders, no modelled folds, no toes, no skirt over both legs. Cloth lives in the picture only.
Block space, see core.py: studs, y up, front = -z, his right hand = +x. LEFT arm and leg are built (inner side = +x), the right ones are their mirror picture."""
import numpy as np
import cloth as cl
from cloth import Folds, col, smooth, rect
from core import F, Chart, Grid, Mesh, chart_for, arc, normals
from shape import slab, disc, rope

EDGE = 0.011  # how much a corner is broken, so that light finds it


def sh(c, k):
    """darker or lighter colour"""
    return tuple(float(np.clip(v * k, 0, 255)) for v in c)


def light(c):
    return 0.3 * c[0] + 0.59 * c[1] + 0.11 * c[2]


def thread(c, k=None):
    """colour of a yarn that is seen, but only just"""
    return sh(c, 1.75) if light(c) < 70 else sh(c, 1.3) if light(c) < 150 else sh(c, 0.72)


# ================================================================ geometry
def earclip(P):
    """outline (counter clockwise) -> triangles"""
    P = np.asarray(P, float)
    idx, T = list(range(len(P))), []
    cr = lambda a, b, c: (b[0] - a[0]) * (c[1] - a[1]) - (b[1] - a[1]) * (c[0] - a[0])
    guard = 0
    while len(idx) > 3 and guard < 999:
        guard += 1
        best = None
        for k in range(len(idx)):
            i, j, l = idx[k - 1], idx[k], idx[(k + 1) % len(idx)]
            a, b, c = P[i], P[j], P[l]
            q = cr(a, b, c)
            if q <= 1e-12:
                continue
            if any(cr(a, b, P[o]) >= -1e-12 and cr(b, c, P[o]) >= -1e-12 and cr(c, a, P[o]) >= -1e-12 for o in idx if o not in (i, j, l)):
                continue
            e = [np.linalg.norm(a - b), np.linalg.norm(b - c), np.linalg.norm(c - a)]
            s = q / max(e) ** 2  # fat triangles first
            if best is None or s > best[0]:
                best = (s, k, (i, j, l))
        if best is None:
            break
        T.append(best[2])
        idx.pop(best[1])
    if len(idx) == 3:
        T.append(tuple(idx))
    return np.array(T)


class Land:
    """where things are on the unrolled picture of a shell: front(x), back(x), side(s, z) -> A"""

    def __init__(self, m, fx, fz, c, L):
        self.m, self.L, self.fx, self.fz, self.open = m, L, fx, fz, False
        self.q = fx + c * 2 ** 0.5 + fz  # from the middle of the front to the middle of a side

    def front(self, x):
        return -(x - self.m)

    def back(self, x):
        x = x - self.m
        return -self.L / 2 + x if x > 0 else self.L / 2 + x

    def side(self, s, z=0.0):
        """middle of the side s (+1 his right), z forward (-) or back (+)"""
        return -s * (self.q + z)


class Box:
    """a tight shell round a block: four flat walls, crisp corners. x0 x1 = its two ends, z = half depth, y0 .. y1.
    inner = (x0, x1, z) closes the lower edge against what lies below. hole = columns that are left out ("front", "inside")"""

    def __init__(s, p, piece, name, x0, x1, z, y0, y1, paint, inner=None, upper=None, weight=1.0, c=EDGE, hole=(), pair=False, chart=None):
        s.p, s.piece, s.pair = p, piece, pair
        s.x0, s.x1, s.z, s.y0, s.y1, s.c = x0, x1, z, y0, y1, c
        s.m = (x0 + x1) / 2

        def ring(x0, x1, z, y, c=c):
            m = (x0 + x1) / 2
            Q = [(m, z), (x1 - c, z), (x1, z - c), (x1, -z + c), (x1 - c, -z), (x0 + c, -z), (x0, -z + c), (x0, z - c), (x0 + c, z), (m, z)]
            return np.array([(a, y, b) for a, b in Q])
        rows = []
        if inner:
            rows.append(ring(*inner, y0 + 0.001))
        k = len(rows)
        rows += [ring(x0, x1, z, y0), ring(x0, x1, z, y1)]
        if upper:
            rows.append(ring(*upper, y1 - 0.001))
        P = np.stack(rows, 1)
        V = arc(P, 1)
        s.B0, s.H = y0 - V[k], V[-1]
        ch = chart or Chart(name, arc(P, 0)[-1], V[-1], None, weight)
        g = Grid(P, ch, B0=s.B0)
        s.g, s.chart, s.L, s.steps = g, ch, ch.w, []
        s.land = Land(s.m, (x1 - x0) / 2 - c, z - c, c, s.L)
        if chart is None:
            ch.paint = lambda x: paint(x, s.land)
            ch.box = s
        if not hole:
            s.add(g)
        else:
            cut = {"front": 4, "inside": 2}
            drop = {cut[h] for h in hole}
            run = []
            for i in range(9):
                if i in drop:
                    if run:
                        s.add(s.part(run[0], run[-1] + 1))
                    run = []
                else:
                    run.append(i)
            if run:
                s.add(s.part(run[0], run[-1] + 1))

    def part(s, i, j):
        q = s.g.copy(s.g.P[i : j + 1])
        q.U = s.g.U[i : j + 1]
        return q

    def add(s, g, piece=None):
        piece = piece or s.piece
        (s.p.add_pair if s.pair else s.p.add)(piece, g)
        return g

    def shadows(s, x):
        """soft dark lines where something lies on this wall: pockets, belt, collar ... (h = how high it stands)"""
        for face, pts, h in s.steps:
            r = 4.5 * h + 0.012
            if face == "band":  # all round, from height to height
                lo, hi = pts
                d = np.maximum(np.maximum(lo - x.B, x.B - hi), 0)
                x.mul(1 - np.where(d > 0, 0.62 * (1 - d / np.sqrt(d * d + h * h)) * (d < r * 2), 0).astype(F))
                continue
            # the back is cut in the middle on the picture: draw it at both ends
            for Q in ([(e + a - s.m, y) for a, y in pts] for e in (-s.L / 2, s.L / 2)) if face == "back" else ([(s.A(face, a), y) for a, y in pts],):
                q = x.near(Q + [Q[0]], r)
                if q:
                    W, d = q[:2]
                    x.c[W] *= (1 - 0.62 * (1 - d / np.sqrt(d * d + h * h)) * (1 - smooth(d, r * 0.6, r)))[..., None]

    # ------------------------------------------------ places on the walls. (a, y): a = x on front and back, z on the sides
    def at(s, face, a, y, h=0.0):
        if face == "front":
            return (a, y, -s.z - h)
        if face == "back":
            return (a, y, s.z + h)
        if face == "right":
            return (s.x1 + h, y, a)
        if face == "left":
            return (s.x0 - h, y, a)
        return (a, s.y1 + h, y)  # top: a = x, y = z

    def A(s, face, a):
        if face == "front":
            return s.land.front(a)
        if face == "back":
            return s.land.back(a)
        return s.land.side(1 if face == "right" else -1, a)

    def seen(s, face, a, y):
        """to the right and up, as one looks at that wall"""
        return {"front": (-a, y), "back": (a, y), "right": (-a, y), "left": (a, y), "top": (a, -y)}[face]

    def uv(s, face, a, y):
        return ((s.A(face, a) + s.L / 2) / s.L, (y - s.B0) / s.H)

    def plate(s, face, pts, h=0.018, base=0.0, chart=None, edges=None, paint=None, name="plate", weight=1.0, sink=0.0, both=False, piece=None, add=True, slope=0.0):
        """a flat piece of cloth or metal with straight edges lying on a wall. chart None = it carries the picture of the wall below it (pattern and stitches go on);
        paint = own small picture. edges = numbers of the edges that get a side wall (all). both = the same on his other side"""
        P, edges0 = np.asarray(pts, float), edges
        if base + h > 0.003 and face != "top" and add and piece is None:  # a piece that can be hidden leaves no shadow behind
            s.steps.append((face, [tuple(q) for q in P], base + h))
            if both and paint is not None or both and chart is not None:
                s.steps.append((face, [(-a, b) for a, b in P], base + h))
        Q = np.array([s.seen(face, *q) for q in P])
        area = 0.5 * np.sum(Q[:, 0] * np.roll(Q[:, 1], -1) - np.roll(Q[:, 0], -1) * Q[:, 1])
        if area < 0:
            P, Q = P[::-1], Q[::-1]
            if edges is not None:
                n = len(P)
                edges = [(n - 2 - e) % n for e in edges]
        n = len(P)
        lo, hi = Q.min(0), Q.max(0)
        own = None
        if paint is not None:
            chart = own = Chart(name, hi[0] - lo[0], hi[1] - lo[1], paint, weight)
            m = (lo[0] + hi[0]) / 2
            sg = 1 if s.seen(face, 1, 0)[0] > 0 else -1
            y = (lambda b: b) if face != "top" else (lambda b: -b)
            G = np.array([[s.at(face, sg * a, y(b), base + h) for b in (lo[1], hi[1])] for a in (lo[0], hi[0])])
            Grid(G, chart, A0=0.0, B0=lo[1])
            uv = (Q - lo) / np.maximum(hi - lo, 1e-9)
        elif chart is not None:
            uv = (Q - lo) / np.maximum(hi - lo, 1e-9)
        else:
            chart = s.chart
            uv = np.array([s.uv(face, *q) for q in P])
        top = np.array([s.at(face, a, b, base + h + slope * b) for a, b in P])
        low = np.array([s.at(face, a, b, base - sink) for a, b in P])
        V, UV, T = [*top], [*uv], [*earclip(Q)]
        cen = uv.mean(0)
        for i in range(n) if edges is None else edges:
            j = (i + 1) % n
            k = len(V)
            e = [uv[i] + (cen - uv[i]) * 0.02, uv[j] + (cen - uv[j]) * 0.02]
            V += [top[i], top[j], low[j], low[i]]
            UV += [e[0], e[1], e[1], e[0]]
            T += [(k, k + 3, k + 2), (k, k + 2, k + 1)]
        g = Mesh(V, T, UV, chart)
        if add:
            s.add(g, piece)
            if both and own is None and chart is s.chart:  # the other side has its own place on the picture
                s.plate(face, [(-a, b) for a, b in pts], h, base, None, None if edges0 is None else edges0, None, name, weight, sink, False, piece, True, slope)
            elif both:
                s.add(g.mirrored(), piece)
        return g

    def lid(s, paint=None, pts=None, name="lid", weight=0.6, y=None, chart=None):
        """the flat top"""
        c = s.c
        pts = pts or [(s.x0, -s.z), (s.x1, -s.z), (s.x1, s.z), (s.x0, s.z)]
        return s.plate("top", pts, 0.0, 0.0, edges=[], paint=paint, name=name, weight=weight, chart=chart)

    def floor(s, color, x0=None, x1=None):
        """closes it from below, plain"""
        a, b, z = s.x0 if x0 is None else x0, s.x1 if x1 is None else x1, s.z
        V = [(a, s.y0, -z), (b, s.y0, -z), (b, s.y0, z), (a, s.y0, z)]
        ch = s.p.chart("floor" + str([int(v) for v in color]), 0.12, 0.12, lambda x: cl.plain(x, color, 0.9), 1)
        return s.add(Mesh(V, [(0, 1, 2), (0, 2, 3)], [(0.2, 0.2), (0.8, 0.2), (0.8, 0.8), (0.2, 0.8)], ch))


def buttons(box, xs, ys, c, r=0.034, base=0.0, k=8, metal=False, face="front", name="button"):
    """round buttons on a wall. all share one tiny chart"""
    p = box.p
    P0 = disc((0, 0, 0), (0, 0, -1), r, 0.022, k, sink=0.004)

    def paint(x):
        (cl.metal if metal else cl.plain)(x, c, 0.4)
        v = x.v
        x.mul(0.96 - 0.30 * np.exp(-(((v - 0.60) / 0.05) ** 2)))
        for q in (0.12, 0.37, 0.62, 0.87):
            m = np.exp(-(((x.u - q) / 0.05) ** 2) - (((v - 0.86) / 0.05) ** 2))
            x.mul(1 - 0.7 * m * (0 if metal else 1))
    ch = p.chart(name + str([int(v) for v in c]) + str(k), 2 * np.pi * r * 0.9, r * 1.5, paint, 1.0)
    M = np.eye(3) if face == "front" else np.diag([-1.0, 1, -1.0])
    o = np.linspace(0, 2 * np.pi, 9)[:-1]
    for y in ys:
        for x in xs:
            box.add(Grid(P0, ch).moved(M, box.at(face, x, y, base)))
            box.steps.append((face, [(x + r * np.cos(t), y + r * np.sin(t)) for t in o], 0.022))


# ================================================================ calm cloth
def soft_folds(x, L, y0, seed, k=1.0, arms=True):
    """a few broad soft folds, only light and shadow: from the arm pits and over the belt"""
    f = Folds(x.L, seed)
    for s in (-1, 1):
        a, b = L.front(s * 0.72), L.back(s * 0.74)
        ia, ib = np.sign(L.front(s * 0.2) - a), np.sign(L.back(s * 0.2) - b)
        f.fan(a, 0.55, 2, 90 + ia * 48, 10, 0.75, 0.11, 0.0095 * k, 0.05, 0.14, 0.05)
        f.fan(b, 0.50, 2, 90 + ib * 48, 10, 0.80, 0.12, 0.0095 * k, 0.05, 0.14, 0.05)
        f.fan(L.side(s), 0.0, 2, 90, 14, 0.8, 0.12, 0.008 * k, 0.05, 0.3, 0.04)
    f.drape(y0 + 0.30, 7, 0.45, 0.085, 0.0075 * k)
    f.paint(x)
    return f


def limb_folds(x, y0, y1, seed, k=1.0, joint=0.0):
    """arm or leg: some soft diagonal folds round the elbow or knee, two above the hem"""
    f = Folds(x.L, seed)
    f.fan(0.05, joint, 3, 10, 22, 0.8, 0.10, 0.0085 * k, 0.12, 0.26, 0.06)
    f.fan(x.L * 0.48, joint, 2, -8, 18, 0.8, 0.11, 0.0075 * k, 0.12, 0.22, 0.06)
    f.fan(-x.L * 0.25, joint + 0.05, 2, 20, 18, 0.6, 0.10, 0.0065 * k, 0.1, 0.25, 0.05)
    f.fan(x.L * 0.25, joint + 0.05, 2, -20, 18, 0.6, 0.10, 0.0065 * k, 0.1, 0.25, 0.05)
    f.rings(y0 + 0.08, y0 + 0.34, 2, 0.085, 0.0065 * k, 0.9)
    f.paint(x)
    return f


def edges(x, box, k=1.0, hem=True):
    """light catches the corners of the block, the lower edge is a little darker"""
    L = box.land
    d = np.full_like(x.A, 9.0)
    for s in (-1, 1):
        for a in (L.q - L.fz - box.c * 0.7, L.q + L.fz + box.c * 0.7):
            d = np.minimum(d, np.abs(x.A - s * a))
    t = np.minimum(d, np.abs(x.B - box.y1))
    x.mul(1 + 0.16 * k * np.exp(-((t / 0.012) ** 2)) + 0.05 * k * np.exp(-((t / 0.05) ** 2)))
    if hem:
        x.mul(1 - 0.12 * k * smooth(box.y0 + 0.35 - x.B, 0, 0.35))


def tidy_cloth(x, box, spec, low=True):
    """what every garment gets at the end: a little wear on the edges, a little dust at the hem"""
    w, d = spec.get("worn", 0.45), spec.get("dirt", 0.35)
    edges(x, box, 0.6 + 0.5 * w)
    cl.edge_wear(x, np.exp(-(((x.B - box.y0) / 0.02) ** 2)), None, 0.5 * w)
    cl.dirt(x, 0.10 + 0.75 * smooth(box.y0 + 0.40 - x.B, 0, 0.40) * low, spec.get("dirtcol", (78, 66, 52)), 0.42 * d)


# ================================================================ collars. round the lower end of the real head: tight as well
def neck_ring(box, name, r0, r1, y0, y1, paint, a0=0.0, weight=0.9, n=24, lean=0.0, piece=None):
    """a band round the neck. r0 inside (touches the head), r1 outside. a0 = open in front (angle)"""
    a = np.linspace(-np.pi, np.pi, n + 1) if not a0 else np.pi + np.linspace(-1, 1, n + 1) * (np.pi - a0)
    fr = np.cos(a) * 0.5 + 0.5

    def row(r, y):
        return np.stack([-np.sin(a) * r, y - lean * fr * (y > 1.0) * np.ones_like(a), -np.cos(a) * r], 1)
    rows = [row(r0 - 0.06, y0), row(r1, y0), row(r1 + 0.003, y1), row(r0 - 0.03, y1 + 0.004)]
    if a0:
        rows = [np.concatenate([[q[0] * [r0 / r1 * 0.97, 1, r0 / r1 * 0.97]], q, [q[-1] * [r0 / r1 * 0.97, 1, r0 / r1 * 0.97]]]) for q in rows]
    P = np.stack(rows, 1)
    g = chart_for(name, P, paint, weight)
    box.add(g, piece)
    return g


def collar_paint(spec):
    def f(x):
        cl.cloth(x, spec["cloth"], spec["color"])
        if spec.get("pattern"):
            cl.pattern(x, *spec["pattern"])
        cl.dirt(x, np.full_like(x.A, 0.25), (96, 80, 60), 0.3 * spec.get("dirt", 0.3))
        x.mul(1 - 0.10 * smooth(x.v, 0.55, 0.95))
    return f


def wing_paint(spec, pts, face="front"):
    """collar leaf: stitched along its edge"""
    Q = [(-a, b) for a, b in pts] if face == "front" else list(pts)
    lo = np.min(Q, 0)
    hi = np.max(Q, 0)
    Q = [(a - (lo[0] + hi[0]) / 2, b) for a, b in Q]
    Q = Q + [Q[0]]

    def f(x):
        cl.cloth(x, spec["cloth"], spec["color"])
        if spec.get("pattern"):
            cl.pattern(x, *spec["pattern"])
        d, s, _ = x.path(Q, 0.12)
        cl.stitch(x, cl.inset(Q, 0.030), spec.get("thread") or thread(spec["color"]), 0.006, 0.040, 0.55)
        x.mul(1 + 0.10 * np.exp(-((d / 0.012) ** 2)) - 0.05 * smooth(d, 0.0, 0.10))
        cl.edge_wear(x, np.exp(-((d / 0.012) ** 2)), None, 0.30 * spec.get("worn", 0.4))
    return f


def wings(box, spec, kind="closed", base=0.0, h=0.020, k=1.0):
    """the two points of a shirt collar, flat on the chest, and the band below the head"""
    t = box.y1 + base + 0.004
    P = {"closed": [(0.012, t), (0.42 * k, t), (0.365 * k, 0.72), (0.300 * k, 0.70), (0.030, 0.90)],
         "open": [(0.275, t), (0.62 * k, t), (0.50 * k, 0.62), (0.40 * k, 0.60), (0.085, 0.66)],
         "camp": [(0.30, t), (0.72 * k, t), (0.60 * k, 0.60), (0.24, 0.50), (0.035, 0.44)],
         "small": [(0.235, t), (0.50 * k, t), (0.42 * k, 0.78), (0.34 * k, 0.77), (0.105, 0.80)],
         "jacket": [(0.30, t), (0.74 * k, t), (0.66 * k, 0.60), (0.55 * k, 0.57), (0.215, 0.66)]}[kind]
    g = box.plate("front", P, h, base, paint=wing_paint(spec, P), name="wing", both=True, sink=0.02, weight=1.0)
    neck_ring(box, "stand", 0.555, 0.572, 0.99, 1.062, collar_paint(spec), 0.0 if kind == "closed" else 0.46)
    # it lies over the shoulders and behind: a flat strip
    B = [(-0.62 * k, t), (0.62 * k, t), (0.56 * k, 0.86), (-0.56 * k, 0.86)]
    box.plate("back", B, h * 0.8, base, paint=wing_paint(spec, B, "back"), name="wingb", sink=0.02, weight=0.8)
    return g


def lapels(box, spec, gap, vee, vw, k=1.0, h=0.022):
    """coat and suit: turned-over front edges with a notch, then the collar"""
    t = box.y1 + 0.004
    e = lambda y: gap + (vw - gap) * (y - vee) / (box.y1 - vee)
    yn = 0.60  # height of the notch
    w = 0.26 * k
    P = [(e(vee) - 0.004, vee - 0.02), (e(0.25) + w * 0.72, 0.25), (e(yn) + w * 1.12, yn - 0.02), (e(yn) + w * 0.42, yn + 0.035), (e(yn + 0.05) - 0.004, yn + 0.06)]
    c = dict(spec, color=spec.get("collar_color", spec["color"]))
    box.plate("front", P, h, 0.0, paint=wing_paint(c, P), name="lapel", both=True, sink=0.03)
    Q = [(e(yn - 0.04) - 0.004, yn - 0.05), (e(yn) + w * 0.52, yn + 0.045), (e(yn) + w * 1.02, yn + 0.10), (e(yn) + w * 1.10, t), (vw - 0.004, t)]
    box.plate("front", Q, h + 0.010, 0.0, paint=wing_paint(c, Q), name="lapelc", both=True, sink=0.03)
    B = [(-0.70 * k, t), (0.70 * k, t), (0.62 * k, 0.80), (-0.62 * k, 0.80)]
    box.plate("back", B, h, 0.0, paint=wing_paint(c, B, "back"), name="lapelb", sink=0.02, weight=0.8)
    neck_ring(box, "stand", 0.560, 0.585, 0.99, 1.066, collar_paint(c), 0.62)


def turtle(box, spec, y1=1.135):
    def paint(x):
        cl.knit(x, spec["color"], 0.050, depth=0.7)
        x.mul(1 - 0.22 * smooth(x.v, 0.72, 0.9) + 0.0)
        cl.seam(x, [(-9, x.chart.h * 0.50), (9, x.chart.h * 0.50)], 0.008, 0.012, 0.30)
    neck_ring(box, "turtle", 0.588, 0.624, 0.975, y1, paint, n=26, lean=0.030)


def round_neck(x, L, skin, spec, ry=0.150, rx=0.40, top=1.03):
    """T-shirt and sweater: the round neck is painted, skin above it"""
    q = np.hypot((x.A - L.front(0)) / rx, np.minimum(x.B - top, 0) / ry)
    d = (q - 1) * ry
    fr = (np.abs(x.A) < L.fx).astype(F)
    m = smooth(-d, -0.003, 0.003) * fr
    x.c = x.c * (1 - m[..., None]) + col(skin) * 0.90 * m[..., None]
    x.z = x.z * (1 - m)
    b = smooth(d, -0.002, 0.003) * (1 - smooth(d, 0.046, 0.051)) * fr
    an = np.arctan2(np.minimum(x.B - top, 0) / ry, (x.A - L.front(0)) / rx)
    rb = np.abs(((an * 34 / np.pi) % 1) - 0.5) * 2
    x.mul(1 - b * (0.10 + 0.20 * (1 - rb)))
    x.z += b * (0.006 + 0.004 * rb)
    x.mul(1 - 0.35 * np.exp(-(((d - 0.052) / 0.007) ** 2)) * fr - 0.30 * np.exp(-(((d + 0.004) / 0.010) ** 2)) * fr)


# ================================================================ hips, belt, legs, shoes
def hips(p, spec, belt=None, y1=-0.56):
    """the part of the trousers that sits on the torso"""
    c, th = spec["color"], spec.get("thread") or thread(spec["color"])
    o = 0.020

    def paint(x, L):
        cl.cloth(x, spec["cloth"], c)
        if spec.get("pattern"):
            cl.pattern(x, *spec["pattern"])
        if spec.get("style") != "skirt":
            cl.seam(x, [(L.front(0), -1.1), (L.front(0), -0.5)], 0.010)
            cl.stitch(x, [(-0.080, -0.5), (-0.075, -0.90), (0.0, -0.99)], th, k=0.6)
        for s in (-1, 1):
            cl.seam(x, [(L.side(s), -1.1), (L.side(s), -0.5)], 0.010)
            if spec.get("style") == "jeans":
                cl.seam(x, [(L.back(s * 0.99), -0.80), (L.back(s * 0.02), -0.90)], 0.009)
        x.mul(1 - 0.22 * np.exp(-(((x.B + 0.75) / 0.07) ** 2)))
        edges(x, b, 0.8, False)
    b = Box(p, "Clothes_Torso", "hips", -1 - o * 0.6, 1 + o * 0.6, 0.5 + o, -1.0, y1, None, upper=(-0.98, 0.98, 0.48), weight=0.9)
    b.chart.paint = lambda x: paint(x, b.land)
    b.floor(sh(c, 0.72))
    if belt:
        add_belt(p, belt, b, spec)
    return b


BUCKLE = {"gold": (206, 158, 66), "steel": (150, 150, 152), "brass": (170, 132, 72), "dull": (120, 104, 78), "black": (44, 42, 42)}


def add_belt(p, spec, hip, trousers=None, y=-0.665, w=0.135):
    o = 0.018 if not p.belt_hidden else 0.005  # under an open jacket it lies flatter: nothing may come through the cloth
    c = spec.get("color", (46, 32, 24))

    def paint(x, L):
        cl.leather(x, c, 0.42, 0.5, 0.6)
        for q in (y - w / 2 + 0.022, y + w / 2 - 0.022):
            cl.stitch(x, [(-9, q), (9, q)], thread(c), 0.005, 0.036, 0.55)
        for k in range(4):
            x.mul(1 - 0.75 * np.exp(-((np.hypot(x.A + 0.30 + k * 0.075, x.B - y) / 0.011) ** 4)))
        cl.edge_wear(x, np.exp(-(((np.abs(x.B - y) - w / 2) / 0.012) ** 2)), (150, 118, 86), 0.35)
        edges(x, b, 0.8, False)
    b = Box(p, "Clothes_Torso", "belt", hip.x0 - o * 0.4, hip.x1 + o * 0.4, hip.z + o, y - w / 2, y + w / 2, paint, inner=(hip.x0 + 0.01, hip.x1 - 0.01, hip.z - 0.01), upper=(hip.x0 + 0.01, hip.x1 - 0.01, hip.z - 0.01), weight=0.85)
    b.chart.paint = lambda x: paint(x, b.land)
    hip.steps.append(("band", (y - w / 2, y + w / 2), o))
    bc = BUCKLE[spec.get("buckle", "steel")]
    bw, bh = spec.get("size", (0.30, 0.20))
    if p.belt_hidden:
        bw = min(bw, 2 * p.belt_gap - 0.02)
    zf = -b.z
    P = []
    for k, h in ((1.0, 0.0), (1.0, -0.030), (0.90, -0.038), (0.62, -0.038), (0.56, -0.030), (0.56, 0.0)):
        kx, ky = (bw / 2 * k, bh / 2 * k) if k > 0.8 else (bw / 2 - (1 - k) * bh / 2 * 0.95, bh / 2 * k)
        P.append([(sx * kx, y + sy * ky, zf + h) for sx, sy in ((1, 1), (1, -1), (-1, -1), (-1, 1), (1, 1))])
    for q in (b, hip):
        q.steps.append(("front", [(-bw / 2, y - bh / 2), (bw / 2, y - bh / 2), (bw / 2, y + bh / 2), (-bw / 2, y + bh / 2)], 0.034))
    P = np.array(P).transpose(1, 0, 2)
    if normals(P)[0, 2][2] > 0:
        P = P[::-1]
    p.add("Clothes_Torso", chart_for("buckle", P, lambda x: buckle_paint(x, bc), 1.0))
    pin = np.array([[bw * 0.36, y, zf - 0.040], [-bw * 0.46, y, zf - 0.046]])
    p.add("Clothes_Torso", Grid(rope(pin, 0.012, 4), p.chart("metal_" + spec.get("buckle", "steel"), 0.14, 0.08, lambda x: cl.metal(x, bc), 1)))
    if trousers and trousers.get("loops", True) and not p.belt_hidden:
        ch = None
        for xx, face in ((0.45, "front"), (-0.45, "front"), (0.84, "front"), (-0.84, "front"), (0.0, "back"), (0.70, "back"), (-0.70, "back")):
            q = [(xx - 0.034, y - 0.105), (xx + 0.034, y - 0.105), (xx + 0.034, y + 0.100), (xx - 0.034, y + 0.100)]
            if ch is None:
                ch = b.plate(face, q, 0.014, paint=lambda x: loop_paint(x, trousers), name="loop", sink=0.03).chart
            else:
                b.plate(face, q, 0.014, chart=ch, sink=0.03)
    return b


def loop_paint(x, t):
    cl.cloth(x, t["cloth"], t["color"])
    x.mul(0.94 + 0.14 * smooth(np.abs(x.A), 0.018, 0.034))


def buckle_paint(x, c):
    cl.metal(x, c, 0.30)
    v = x.v
    x.mul(0.86 + 0.34 * smooth(v, 0.22, 0.40) - 0.42 * smooth(v, 0.70, 0.88))
    x.mul(1 + 0.12 * (x.P[..., 1] - float(x.P[..., 1].mean())) / 0.1)


def trousers(p, spec, y0=-0.62):
    """spec: cloth, color, style jeans / trousers / work / track / shorts / skirt, turnup (rolled edge), crease. a skirt is one tight shell on EACH leg"""
    c, th, style = spec["color"], spec.get("thread") or thread(spec["color"]), spec.get("style", "trousers")
    o = 0.022 if style != "work" else 0.030
    b = None

    def paint(x, L):
        cl.cloth(x, spec["cloth"], c)
        if spec.get("pattern"):
            cl.pattern(x, *spec["pattern"])
        out, inn = L.side(-1), L.side(1)  # his left leg: the outer side is -x
        if style == "skirt":  # hangs straight, no pockets
            f = Folds(x.L, p.seed + 61)
            f.drape(y0 + 0.45, 7, 0.9, 0.10, 0.009)
            f.paint(x)
            cl.seam(x, [(out, y0), (out, 1.05)], 0.008, dark=0.25)
            cl.hem(x, y0, th if spec["cloth"] == "denim" else None, 0.007, 0.055)
            tidy_cloth(x, b, spec)
            return
        limb_folds(x, y0, 1.0, p.seed + 61, spec.get("folds", 1.0), 0.05)
        for a in (out, inn):
            cl.seam(x, [(a, y0), (a, 1.05)], 0.010)
        if style in ("jeans", "work"):
            for d in (-0.026, 0.026):
                cl.stitch(x, [(out + d, y0), (out + d, 1.05)], th, 0.0065, k=0.6)
        for s in (-1, 1):  # the pocket behind crosses the end of the picture: painted in two halves
            a0 = s * x.L / 2
            if style in ("jeans", "work"):
                w = 0.215
                pk = [(a0, 0.82), (a0 - s * w, 0.82), (a0 - s * w, 0.48), (a0, 0.42), (a0 + s * 0.05, 0.42), (a0 + s * 0.05, 0.82), (a0, 0.82)]
                cl.patch(x, pk, 0.012, th, 0.34, 1.03)
                cl.stitch(x, [(a0 - s * w, 0.755), (a0 + s * 0.05, 0.755)], th, k=0.7)
            elif style == "trousers":
                cl.seam(x, [(a0 - s * 0.24, 0.74), (a0 + s * 0.02, 0.74)], 0.014, 0.010, 0.55)
                x.mul(1 - 0.5 * np.exp(-((np.hypot(x.A - a0, x.B - 0.69) / 0.016) ** 4)))
        # slanted pocket in front
        cl.seam(x, [(out - 0.30, 1.05), (out + 0.01 - L.fz * 0.98, 0.78)] if out < 0 else [(out - L.fz - 0.30, 1.03), (out - L.fz - 0.01, 0.76)], 0.012, dark=0.5)
        if style == "jeans":
            fade = np.exp(-((x.A / 0.26) ** 2)) * smooth(x.B, -0.5, 0.0) * (1 - smooth(x.B, 0.45, 0.95))
            cc = col(c) * 0.55 + col((158, 172, 196)) * 0.45
            n = x.noise(1.6, 91, 2)
            x.tint(fade * (0.45 + 0.6 * n), cc, 0.50 * spec.get("worn", 0.5))
        if style == "work":
            q = [(out - 0.30, 0.04), (out + 0.26, 0.04), (out + 0.26, 0.50), (out - 0.30, 0.50), (out - 0.30, 0.04)]
            cl.patch(x, q, 0.012, th, 0.36, 1.03)
            cl.stitch(x, [(out - 0.30, 0.40), (out + 0.26, 0.40)], th, k=0.7)
        if style == "trousers" and spec.get("crease", True):
            for a0 in (0.0, -x.L / 2, x.L / 2):
                d = x.A - a0
                m = np.exp(-((d / 0.012) ** 2)) * smooth(x.B, y0, y0 + 0.1) * (1 - smooth(x.B, 0.55, 0.95))
                x.z += m * 0.006
                x.mul(1 + 0.10 * m - 0.05 * np.exp(-(((d - 0.028) / 0.018) ** 2)) * smooth(x.B, y0, y0 + 0.1) * (1 - smooth(x.B, 0.55, 0.95)))
        if style == "track" or spec.get("stripes"):
            for i in range(spec.get("stripes", 2)):
                m = smooth(0.026 - np.abs(x.A - out - (i - 0.5) * 0.10), -0.003, 0.003)
                x.tint(m, col(spec.get("stripe_color", (176, 178, 176))), 0.9)
        cl.hem(x, y0, th if style in ("jeans", "work") else None, 0.008, 0.07)
        tidy_cloth(x, b, spec)
        x.mul(1 - 0.14 * smooth(x.B, 0.90, 1.0))
    b = Box(p, "Clothes_%sLeg", "leg", -0.5 - o, 0.5, 0.5 + o, y0, 1.0, paint, inner=(-0.49, 0.49, 0.49), weight=1.0, pair=True)
    b.chart.paint = lambda x: paint(x, b.land)
    b.lid(lambda x: cl.plain(x, sh(c, 0.72), 0.9), weight=0.12, name="leglid")
    if style in ("jeans", "work") and p.d["bottom"].get("flaps"):
        b.plate("left", [(-0.30, 0.38), (0.26, 0.38), (0.26, 0.54), (-0.30, 0.54)], 0.018)
    if spec.get("turnup"):
        h, q = spec["turnup"], 0.022

        def pt(x, L):
            cl.cloth(x, spec["cloth"], np.minimum(255, col(c) * 255 * 1.12))
            f = Folds(x.L, p.seed + 63)
            f.rings(y0, y0 + h, 3, 0.05, 0.004, 0.8)
            f.paint(x)
            cl.stitch(x, [(-9, y0 + h - 0.028), (9, y0 + h - 0.028)], th, k=0.5)
            edges(x, r, 1.0, False)
        r = Box(p, "Clothes_%sLeg", "turnup", b.x0 - q, 0.5 + 0.004, b.z + q, y0 - 0.004, y0 + h, pt, inner=(-0.49, 0.49, 0.49), upper=(b.x0 + 0.01, 0.49, b.z - 0.01), weight=0.9, pair=True)
        r.chart.paint = lambda x: pt(x, r.land)
        b.steps.append(("band", (y0, y0 + h), q))
    return b


def shoes(p, spec, hem=-0.62):
    """the lowest part of the leg block: flat sides. boots (laces), chelsea (plain), sneakers, dress"""
    kind = spec.get("type", "boots")
    c = spec.get("color", (64, 46, 34))
    sc = spec.get("sole", (30, 27, 25) if kind != "sneakers" else (196, 190, 178))
    o = 0.012
    sh_ = {"boots": 0.085, "chelsea": 0.060, "sneakers": 0.105, "dress": 0.050}[kind]
    ys = -1.0 + sh_
    top = min(hem + 0.03, spec.get("top", -0.58))
    bare = hem > top  # the leg above it is skin

    def paint(x, L):
        mat = spec.get("cloth", "leather")
        if mat == "leather":
            cl.leather(x, c, 0.42 if kind != "dress" else 0.26, 0.35, spec.get("worn", 0.6))
        else:
            cl.cloth(x, mat, c)
        th = spec.get("thread") or thread(c)
        fr = (np.abs(x.A) < L.fx).astype(F)
        # toe cap: a line over the front and a little round the corners
        yt = ys + (0.135 if kind != "sneakers" else 0.115)
        w = L.fx + 0.30
        if kind in ("boots", "sneakers", "dress"):
            q = [(-w, ys - 0.02), (-L.fx - 0.06, yt - 0.01), (-L.fx * 0.5, yt + 0.012), (0, yt + 0.018), (L.fx * 0.5, yt + 0.012), (L.fx + 0.06, yt - 0.01), (w, ys - 0.02)]
            m = x.inside(q + [q[0]], 0.004)
            if kind == "sneakers":
                x.tint(m, col(sc) * 0.96, 0.95)
            x.z += m * 0.006
            cl.seam(x, q, 0.008, 0.009, 0.45)
            if kind == "boots":
                cl.stitch(x, [(a * 0.985, b - 0.024) for a, b in q[1:-1]], th, 0.006, 0.036, 0.7)
        if kind == "chelsea":
            for s in (-1, 1):  # elastic at both sides
                a0 = L.side(s)
                el = smooth(0.15 - np.abs(x.A - a0) - 0.12 * (1 - smooth(x.B, ys + 0.07, top)), -0.004, 0.006) * smooth(x.B, ys + 0.075, ys + 0.085)
                rb = np.abs(((x.A / 0.022) % 1) - 0.5) * 2
                x.tint(el, col(sh(c, 0.62)), 0.9)
                x.z += el * (rb * 0.004 - 0.006)
                x.mul(1 - 0.22 * el * (1 - rb))
            cl.seam(x, [(-L.fx - 0.25, ys + 0.13), (0, ys + 0.150), (L.fx + 0.25, ys + 0.13)], 0.005, 0.008, 0.25)
        # heel counter
        for s in (-1, 1):
            cl.seam(x, [(L.side(s, 0.18), ys), (L.side(s, 0.24), ys + 0.18), (L.side(s, 0.45), ys + 0.22)], 0.007, 0.009, 0.35)
        cl.seam(x, [(-x.L / 2 + 0.004, ys), (-x.L / 2 + 0.004, top)], 0.006)
        cl.edge_wear(x, np.exp(-(((x.B - ys - 0.03) / 0.05) ** 2)) * fr * 0.6, (150, 120, 92) if light(c) < 140 else None, 0.40 * spec.get("worn", 0.6))
        cl.dirt(x, 0.10 + 0.75 * smooth(ys + 0.14 - x.B, 0, 0.14), (104, 90, 70), 0.42 * spec.get("dirt", 0.5))
        edges(x, b, 1.0, False)
        if not bare:
            x.mul(1 - 0.40 * smooth(x.B, hem - 0.05, hem + 0.01))  # under the hem
        x.mul(1 - 0.35 * np.exp(-(((x.B - ys) / 0.012) ** 2)))
    b = Box(p, "Clothes_%sLeg", "shoe", -0.5 - o, 0.5, 0.5 + o, ys, top, paint, upper=(-0.49, 0.49, 0.49) if bare else None, weight=1.05, pair=True)
    b.chart.paint = lambda x: paint(x, b.land)
    d = 0.026 if kind != "dress" else 0.020

    def ps(x, L):
        cl.plain(x, sc, 0.85)
        x.mul(1 - 0.16 * (np.abs(((x.B / 0.024) % 1) - 0.5) < 0.14) * (kind != "dress"))
        if kind in ("boots", "dress"):
            t = np.abs(((x.A / 0.036) % 1) - 0.5)
            x.tint(np.exp(-(((x.B - ys + 0.012) / 0.006) ** 2)) * (t < 0.33), col((158, 134, 96)), 0.7 if kind == "boots" else 0.3)
        if kind == "sneakers":
            x.tint(np.exp(-(((x.B - ys + 0.050) / 0.008) ** 2)), col(sh(c, 0.9)), 0.8)
        # heel: a step in the side
        for s in (-1, 1):
            m = smooth(np.abs(x.A - L.side(s, 0.02)), 0.06, 0.07)
            x.mul(1 - (1 - m) * 0.45 * (x.B < -1 + 0.022))
        cl.dirt(x, np.full_like(x.A, 0.7), (92, 78, 60), 0.40 * spec.get("dirt", 0.5), 3)
        edges(x, s_, 0.8, False)
    s_ = Box(p, "Clothes_%sLeg", "sole", -0.5 - d, 0.5 + 0.002, 0.5 + d, -1.0, ys, ps, upper=(-0.5, 0.49, 0.5), weight=0.8, pair=True)
    s_.chart.paint = lambda x: ps(x, s_.land)
    s_.floor(sh(sc, 0.75))
    if spec.get("socks") and bare:
        sc_ = spec["socks"]

        def pk(x, L):
            cl.knit(x, sc_, 0.030, depth=0.4)
        Box(p, "Clothes_%sLeg", "sock", -0.506, 0.5, 0.506, top - 0.01, top + spec.get("sock_h", 0.14), pk, upper=(-0.49, 0.49, 0.49), weight=0.7, pair=True)
    if kind in ("boots", "sneakers") and spec.get("laces", True) and min(hem, top) - ys > 0.24:  # tongue and laces lie flat on the front
        lc = spec.get("lace", sh(c, 0.42) if kind != "sneakers" else (206, 202, 192))
        y0, y1 = ys + 0.150, min(hem, top) - 0.012
        tw = 0.165

        def pt(x):
            cl.cloth(x, "leather" if kind == "boots" else spec.get("cloth", "leather"), sh(c, 0.62))
            for sd in (-1, 1):
                n_ = max(2, int(round((y1 - y0) / 0.075)))
                for i in range(n_):
                    e = np.hypot(x.A - sd * (tw - 0.028), x.B - y0 - (i + 0.5) * (y1 - y0) / n_)
                    x.tint(1 - smooth(e, 0.015, 0.020), col((170, 158, 134)), 0.95)
                    x.tint(1 - smooth(e, 0.006, 0.009), (0.05, 0.05, 0.05), 1)
        b.plate("front", rect(-tw, y0, tw, y1)[:-1], 0.010, paint=pt, name="tongue")
        n_ = max(2, int(round((y1 - y0) / 0.075)))
        ch = p.chart("lace", 0.30, 0.05, lambda x: (cl.plain(x, lc, 0.9), x.mul(0.80 + 0.35 * ((((x.A + x.B) / 0.018) % 1) > 0.5)))[1], 1)
        for i in range(n_):
            yy = y0 + (i + 0.5) * (y1 - y0) / n_
            up = 0.5 * (y1 - y0) / n_ * (1 if i % 2 else -1)
            a, bb = np.array([-tw + 0.030, yy - up * 0.5]), np.array([tw - 0.030, yy + up * 0.5])
            q = (bb - a) / np.linalg.norm(bb - a)
            v = np.array([-q[1], q[0]]) * 0.0125
            b.plate("front", [a - v, bb - v, bb + v, a + v], 0.012, 0.010, chart=ch)
    return b


def gloves(p, spec):
    """a tight shell over the hands: driving gloves, black gloves, or only skin with oil or ink on it (type stains)"""
    kind, c = spec.get("kind", "leather"), spec.get("color", (30, 27, 26))
    stain = kind == "stains"
    o, y1 = (0.004, -0.74) if stain else (0.014, spec.get("y", -0.76))

    def paint(x, L):
        if stain:
            cl.plain(x, p.skin, 0.55)
            x.z *= 0
            m = np.clip((x.noise(7, 3, 2) - 0.46) * 3.2, 0, 1) * smooth(-0.80 - x.B, 0, 0.16) * 0.7
            if spec.get("where") == "fingers":  # ink on two fingers of the right hand: a small spot near the front edge
                m = np.exp(-(((x.A - L.front(-0.30)) / 0.10) ** 2) - (((x.B + 0.95) / 0.07) ** 2)) * (0.6 + 0.6 * x.noise(14, 5, 2))
            x.tint(np.clip(m, 0, 1), col(c), 0.75)
            return
        (cl.leather if kind == "leather" else cl.cloth)(x, *((c, 0.42, 0.4, 0.4) if kind == "leather" else (kind, c)))
        for s in (-1, 0, 1):  # where the fingers would part
            a = L.front(s * 0.25)
            cl.seam(x, [(a, -1.1), (a, -0.90)], 0.006, 0.008, 0.35)
            cl.seam(x, [(L.side(-1, s * 0.25), -1.1), (L.side(-1, s * 0.25), -0.90)], 0.006, 0.008, 0.35)
        cl.stitch(x, [(-9, y1 - 0.025), (9, y1 - 0.025)], thread(c), 0.006, 0.036, 0.6)
        if spec.get("knuckles"):  # driving gloves: holes over the knuckles
            for s in (-1.5, -0.5, 0.5, 1.5):
                x.tint(1 - smooth(np.hypot(x.A - L.side(-1, s * 0.20), x.B + 0.86), 0.028, 0.034), col(p.skin), 1)
        edges(x, b, 1.0, False)
    b = Box(p, "Clothes_%sArm", "glove", -0.5 - o, 0.5 + o * 0.2, 0.5 + o, -1.0 - o * 0.4, y1, paint, upper=(-0.49, 0.49, 0.49), weight=0.9, pair=True)
    b.chart.paint = lambda x: paint(x, b.land)
    b.floor(sh(c, 0.8) if not stain else p.skin)
    return b
