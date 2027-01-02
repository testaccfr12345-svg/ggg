"""extras.py: small things a person wears, flat on the blocks: chains, watch, bracelet, rings, glasses, keys, rag, tie, name patch"""
import numpy as np
import cloth as cl
from cloth import col, smooth
from core import F, Grid, Mesh, chart_for, normals
from shape import rope, slab, disc
import heads
import wear as w

METAL = {"gold": (206, 158, 66), "steel": (150, 150, 152), "brass": (170, 132, 72), "silver": (178, 178, 180), "dull": (120, 104, 78)}


def metal_chart(p, m):
    return p.chart("metal_" + m, 0.14, 0.08, lambda x: cl.metal(x, METAL[m]), 1)


def chain(p, e):
    """low = height of the lowest point, wide = half width at the neck, on = 'inner' (on what he wears under it) or 'outer'. hangs = nut, ring, medal"""
    m = e.get("metal", "steel")
    z = -(p.inner_z if e.get("on", "inner") == "inner" else p.outer.z) - 0.010 - e.get("off", 0.0)
    low, wide = e.get("low", 0.45), e.get("wide", 0.24)
    t = np.linspace(-1, 1, e.get("points", 13))
    y = low + (1.02 - low) * np.abs(t) ** 1.30
    q = np.stack([-np.sign(t) * wide * np.abs(t) ** 0.80, y, np.full(len(t), z)], 1)
    r = e.get("r", 0.0125)
    piece = "Extra_Chain" if e.get("own") else "Clothes_Torso"  # own = the film can take it off

    def paint(x):
        cl.metal(x, METAL[m], 0.32)
        k = np.abs(((x.B / 0.036) % 1) - 0.5) * 2
        x.mul(0.45 + 0.75 * k)
        x.z += k * 0.006
    p.add(piece, chart_for("chain", rope(q, r, 4), paint, 0.8), "Torso")
    pts = [(float(a), float(b)) for a, b, _ in q if b < 0.98]
    if not e.get("own"):
        p.outer.steps.append(("front", pts + pts[::-1], 0.012))
    h = e.get("hangs")
    if h == "ring":  # a thin wedding ring
        r = 0.054
        a = np.linspace(0, 2 * np.pi, 13)
        o = np.stack([-np.cos(a) * r, low - r + np.sin(a) * r, np.full(13, z) - 0.010 * np.cos(a)], 1)
        p.add(piece, Grid(rope(o, 0.0125, 4, closed=True, up=(0, 0, 1)), metal_chart(p, e.get("hang_metal", "gold"))), "Torso")
    elif h == "nut":  # a brass hex nut
        a = np.linspace(0, 2 * np.pi, 7)
        rows = [np.stack([-np.cos(a) * r, low - 0.085 + np.sin(a) * r, np.full(7, z + 0.02) + d], 1) for r, d in ((0.040, 0.0), (0.088, 0.0), (0.090, -0.030), (0.082, -0.042), (0.048, -0.042), (0.040, -0.034), (0.040, 0.0))]
        p.add(piece, Grid(np.stack(rows, 1), metal_chart(p, e.get("hang_metal", "brass"))), "Torso")
    elif h == "medal":
        P = disc([0, low - 0.085, z + 0.010], [0, 0, -1], 0.100, 0.030, 16, 0.25)

        def pm(x):
            cl.metal(x, METAL[e.get("hang_metal", "gold")], 0.30)
            rr = np.hypot(x.X, x.Y - low + 0.085)
            x.mul(1 - 0.45 * np.exp(-(((rr - 0.076) / 0.006) ** 2)))
            x.z -= 0.005 * np.exp(-(((rr - 0.076) / 0.006) ** 2))
            an = np.arctan2(x.X, x.Y - low + 0.085)
            x.mul(1 - 0.22 * (np.sin(an * 12) > 0.3) * (rr < 0.066) * (rr > 0.030))
        p.add(piece, chart_for("medal", P, pm, 1.3), "Torso")


def band(p, e, name, y, h, o, paint, weight=0.8):
    """a flat ring round the arm block, on one side only"""
    left = e.get("side", "left") == "left"
    b = w.Box(p, "Clothes_LeftArm", name, -0.5 - o, 0.5 + o * 0.3, 0.5 + o, y - h / 2, y + h / 2, lambda x, L: paint(x), inner=(-0.49, 0.49, 0.49), upper=(-0.49, 0.49, 0.49), weight=weight)
    if not left:  # built on the left, moved over
        q = p.pieces["Clothes_LeftArm"]["grids"].pop()
        p.add("Clothes_RightArm", q.mirrored())
    return b


def put(p, e, g):
    left = e.get("side", "left") == "left"
    p.add("Clothes_LeftArm" if left else "Clothes_RightArm", g if left else g.mirrored())


def watch(p, e):
    y = e.get("y", -0.86)
    sc = e.get("strap", (52, 40, 32))
    band(p, e, "strap", y, 0.10, 0.014, lambda x: cl.leather(x, sc) if e.get("strap_cloth", "leather") == "leather" else cl.metal(x, METAL["steel"]))
    D = disc(np.array([-0.512, y, 0.0]), np.array([-1.0, 0, 0]), 0.115, 0.036, 16, 0.18)

    def face_(x):
        rr = np.hypot(x.Y - y, x.Z)
        cl.metal(x, METAL[e.get("metal", "steel")], 0.3)
        m = smooth(0.086 - rr, -0.002, 0.003)
        x.tint(m, col(e.get("dial", (24, 24, 28))), 1)
        an = np.arctan2(x.Z, x.Y - y)
        tick = (np.abs(((an / (np.pi / 6)) % 1) - 0.5) > 0.44) * (rr > 0.064) * (rr < 0.078)
        x.tint(tick.astype(F), col((206, 202, 190)), 0.9)
        for a, l in ((1.0, 0.045), (4.2, 0.062)):
            d = np.abs((x.Y - y) * np.sin(a) - x.Z * np.cos(a))
            t = (x.Y - y) * np.cos(a) + x.Z * np.sin(a)
            x.tint(((d < 0.0045) & (t > 0) & (t < l)).astype(F), col((206, 202, 190)), 0.9)
        x.r = x.r * (1 - m) + 0.14 * m
    put(p, e, chart_for("dial", D, face_, 1.6))
    if e.get("glow"):  # the green dial is a piece of its own in plain colour: SoldierAnim lets it shine (part "Dial")
        left = e.get("side", "left") == "left"
        G = Grid(disc(np.array([-0.546, y, 0.0]), np.array([-1.0, 0, 0]), 0.084, 0.006, 16, 0.0), p.chart("dialglow", 0.1, 0.1, lambda x: cl.plain(x, e["dial"], 0.4), 0.5))
        p.glow["Dial"] = list(e["dial"])
        p.add("Dial", G if left else G.mirrored(), "Left Arm" if left else "Right Arm")


def bracelet(p, e):
    m = METAL[e.get("metal", "gold")]

    def pt(x):
        cl.metal(x, m)
        k = np.abs(((x.A / 0.05) % 1) - 0.5) * 2
        x.mul(0.5 + 0.7 * k)
        x.z += k * 0.006
    band(p, e, "bracelet", e.get("y", -0.84), 0.042, 0.016, pt)


def ring_(p, e):
    """a finger ring on a hand without fingers: a small flat band on the front of the block. square = a heavy signet ring"""
    x0, m = e.get("x", -0.12), e.get("metal", "gold")
    z = -0.516
    if e.get("square"):
        b = w.Box.__new__(w.Box)
        b.p, b.piece, b.pair, b.x0, b.x1, b.z, b.y0, b.y1, b.c, b.m, b.steps = p, "Clothes_LeftArm", False, -0.5, 0.5, 0.5, -1, 1, 0, 0, []

        def pr(x):
            cl.metal(x, METAL[m], 0.3)
            q = np.maximum(np.abs(x.A), np.abs(x.B + 0.93))
            x.tint(1 - smooth(q, 0.034, 0.038), col(e.get("stone", (28, 26, 30))), 0.95)
        g = b.plate("front", cl.rect(x0 - 0.055, -0.985, x0 + 0.055, -0.875)[:-1], 0.030, 0.0, paint=pr, name="signet", add=False, weight=1.6)
        g2 = b.plate("front", cl.rect(x0 - 0.075, -0.950, x0 + 0.075, -0.910)[:-1], 0.012, 0.0, paint=lambda x: cl.metal(x, METAL[m], 0.3), name="signetband", add=False)
        put(p, e, g)
        put(p, e, g2)
        return
    top = np.array([[[x0 + a, -0.950 + b, z] for b in (-0.022, 0.022)] for a in (0.050, -0.050)])
    put(p, e, Grid(slab(top, 0.016, 0.02), metal_chart(p, m)))


def fingercaps(p, e):
    """rubber caps on two fingers of each hand (people who count money): small blocks at the lower front edge"""
    c = e.get("color", (188, 150, 96))
    ch = p.chart("rubber", 0.2, 0.2, lambda x: (cl.plain(x, c, 0.7), x.mul(1 - 0.35 * (np.abs(((x.B / 0.05) % 1) - 0.5) < 0.12)))[1], 1)
    o = 0.012
    for x0 in (-0.34, -0.10):
        V, T, UV = [], [], []
        X, Y, Z = (x0 - 0.085, x0 + 0.085), (-1.0 - o, -0.87), (-0.5 - o, -0.36)
        for (u, v, n, k) in ((0, 1, 2, 0), (2, 1, 0, 0), (2, 1, 0, 1), (0, 2, 1, 0)):
            B = (X, Y, Z)
            q = np.zeros((4, 3))
            for i, (a, b) in enumerate(((0, 0), (1, 0), (1, 1), (0, 1))):
                q[i, u], q[i, v], q[i, n] = B[u][a], B[v][b], B[n][k]
            out = np.zeros(3)
            out[n] = 1 if k else -1
            f = [(0, 1, 2), (0, 2, 3)]
            if np.cross(q[1] - q[0], q[2] - q[0]) @ out < 0:
                f = [t[::-1] for t in f]
            T += [tuple(i + len(V) for i in t) for t in f]
            V += list(q)
            UV += [(0.1, 0.1), (0.9, 0.1), (0.9, 0.9), (0.1, 0.9)]
        p.add_pair("Clothes_%sArm", Mesh(V, T, UV, ch))


def keys(p, e):
    """a bunch of keys at the belt"""
    x0, z = e.get("x", 0.62), -p.outer.z - 0.030
    m = metal_chart(p, "steel")
    y0 = -0.74
    a = np.linspace(0, 2 * np.pi, 11)
    p.add("Clothes_Torso", Grid(rope(np.stack([x0 + 0.05 * np.cos(a), y0 + 0.05 * np.sin(a), z + 0 * a], 1), 0.008, 4, closed=True, up=(0, 0, 1)), m))
    for i, q in enumerate((-0.32, 0.02, 0.30)):
        d = np.array([np.sin(q), -np.cos(q)])
        e1 = np.array([d[1], -d[0]])
        rows = [[[x0 + d[0] * l + e1[0] * s * wd, y0 + d[1] * l + e1[1] * s * wd, z - 0.004 - 0.008 * i] for s in (1, -1)] for l, wd in ((0.03, 0.028), (0.075, 0.030), (0.085, 0.011), (0.20, 0.011))]
        top = np.array(rows).transpose(1, 0, 2)
        if normals(top)[0, 1][2] > 0:
            top = top[::-1]
        p.add("Clothes_Torso", Grid(slab(top, 0.010, 0.0), m))


def rag(p, e):
    """a cloth that looks out of the back pocket, flat on the leg"""
    c, x0 = e.get("color", (120, 116, 108)), e.get("x", 0.02)
    left = e.get("side", "left") == "left"

    def pt(x):
        cl.cotton(x, c)
        for k in (-0.05, 0.02, 0.07):
            cl.seam(x, [(k, -3), (k * 1.3, 3)], 0.008, 0.016, 0.25)
        cl.dirt(x, np.full_like(x.A, 0.9), (44, 38, 32), 0.8)
    b = p.leg_box
    P = [(x0 - 0.10, 0.80), (x0 + 0.11, 0.80), (x0 + 0.13, 0.52), (x0 + 0.05, 0.40), (x0 - 0.03, 0.47), (x0 - 0.12, 0.43)]
    g = b.plate("back", P, 0.022, 0.012, paint=pt, name="rag", add=False)
    p.add("Clothes_LeftLeg" if left else "Clothes_RightLeg", g if left else g.mirrored())


def tie(p, e):
    """long tie over the shirt, flat"""
    c = e.get("color", (60, 30, 34))
    b = p.inner_box or p.outer
    lo = e.get("low", -0.45)

    def pt(x):
        cl.cotton(x, c)
        if e.get("stripes"):
            m = smooth(np.abs((((x.A + x.B) / 0.13) % 1) - 0.5), 0.34, 0.36)
            x.tint(m, col(e["stripes"]), 0.8)
        x.mul(1 - 0.12 * smooth(np.abs(x.A), 0.02, 0.10))
    q = [(-0.050, 0.80), (0.050, 0.80), (0.105, lo + 0.10), (0.0, lo), (-0.105, lo + 0.10)]
    b.plate("front", q, 0.014, 0.012, paint=pt, name="tie")
    b.plate("front", [(-0.085, 0.93), (0.085, 0.93), (0.052, 0.79), (-0.052, 0.79)], 0.026, 0.012, paint=pt, name="knot")


def patch(p, e):
    """a small sewn-on name patch without any words"""
    c = e.get("color", (206, 198, 180))
    x0, y0 = e.get("x", -0.60), e.get("y", 0.505)

    def pt(x):
        cl.cotton(x, c)
        cl.stitch(x, cl.rect(-0.150, y0 - 0.036, 0.150, y0 + 0.036), (120, 50, 44), 0.006, 0.024)
        cl.stitch(x, [(-0.10, y0), (0.08, y0)], (74, 70, 70), 0.010, 0.026)
    p.outer.plate("front", cl.rect(x0 - 0.165, y0 - 0.048, x0 + 0.165, y0 + 0.048)[:-1], 0.008, paint=pt, name="patch")


def back_belt(p, e):
    """a wide work belt round the waist (loader)"""
    c = e.get("color", (40, 38, 38))
    b0 = p.outer
    y = e.get("y", -0.52)

    def pt(x, L):
        cl.canvas(x, c)
        for q in (y - 0.13, y + 0.13):
            cl.stitch(x, [(-9, q), (9, q)], thread_(c), 0.006, 0.04)
        x.tint(smooth(0.10 - np.abs(x.A), -0.003, 0.003), col(w.sh(c, 1.3)), 0.8)
    from wear import thread as thread_
    o = 0.018
    w.Box(p, "Clothes_Torso", "backbelt", b0.x0 - 0.004, b0.x1 + 0.004, b0.z + o, y - 0.15, y + 0.15, pt, inner=(b0.x0 + 0.02, b0.x1 - 0.02, 0.5), upper=(b0.x0 + 0.02, b0.x1 - 0.02, 0.5))


def scarf(p, e):
    """a cloth round the neck, tight, with flat ends on the chest"""
    c = e.get("color", (60, 84, 66))
    b = p.outer

    def pt(x):
        cl.cloth(x, e.get("cloth", "wool"), c)
        for k in (0.30, 0.62):
            cl.seam(x, [(-9, x.chart.h * k), (0, x.chart.h * (k + 0.05)), (9, x.chart.h * k)], 0.008, 0.016, 0.30)
        x.mul(1 - 0.12 * smooth(x.v, 0.75, 1.0))
    piece = "Extra_Scarf"  # a piece of its own: scripts can hide it
    p.pieces.setdefault(piece, dict(block="Torso", grids=[]))
    w.neck_ring(b, "scarf", 0.590, 0.640, 0.965, 1.120, pt, n=24, lean=0.02, piece=piece)

    def pe(x):
        cl.cloth(x, e.get("cloth", "wool"), c)
        cl.seam(x, [(0.03, -9), (0.03, 9)], 0.008, 0.016, 0.28)
        lo = float(x.B[-1, 0])
        t = np.abs(((x.A / 0.026) % 1) - 0.5)
        x.mul(1 - 0.45 * smooth(lo + 0.07 - x.B, 0, 0.005) * (t < 0.18))  # fringe
    lo = e.get("low", 0.30)
    b.plate("front", [(0.02, 1.03), (0.27, 1.03), (0.24, lo), (-0.01, lo)], 0.030, 0.004, paint=pe, name="scarfend", sink=0.02, piece=piece)
    b.plate("front", [(-0.24, 1.03), (0.03, 1.03), (-0.02, lo + 0.24), (-0.25, lo + 0.24)], 0.020, 0.002, paint=pe, name="scarfend2", sink=0.02, piece=piece)


def bolo(p, e):
    """bolo tie: a cord with a clasp below the collar and two metal tips"""
    m, c = METAL[e.get("metal", "silver")], e.get("color", (36, 28, 24))
    z = -(p.inner_z + 0.012)
    lo = e.get("low", 0.18)
    ch = p.chart("cord", 0.08, 0.8, lambda x: (cl.plain(x, c, 0.6), x.mul(0.8 + 0.3 * (((x.B + x.A) / 0.03) % 1 > 0.5)))[1], 0.8)
    for s, l in ((-1, lo), (1, lo + 0.05)):
        q = [(s * 0.055, 0.90, z), (s * 0.018, 0.76, z - 0.004), (s * 0.040, 0.50, z), (s * 0.050, l, z)]
        p.add("Clothes_Torso", Grid(rope(q, 0.013, 5), ch))
        p.add("Clothes_Torso", Grid(rope([(s * 0.050, l + 0.01, z), (s * 0.050, l - 0.075, z)], 0.019, 5, taper=[1, 0.7]), p.chart("metal_" + e.get("metal", "silver"), 0.14, 0.08, lambda x: cl.metal(x, m), 1)))
    a = np.linspace(0, 2 * np.pi, 9) + np.pi / 8
    rows = [np.stack([-np.cos(a) * r * 0.062 * 1.1, 0.775 + np.sin(a) * r * 0.080 * 1.1, np.full(9, z + d)], 1) for r, d in ((1.0, 0.0), (1.0, -0.028), (0.80, -0.040), (0.0, -0.040))]
    P = np.stack(rows, 1)

    def pc(x):
        cl.metal(x, m, 0.30)
        x.tint(smooth(x.v, 0.70, 0.74), col(e.get("stone", (32, 74, 74))), 0.95)
    p.add("Clothes_Torso", chart_for("clasp", P, pc, 1.3))


def earphone(p, e):
    """one ear plug with its cable down into the collar"""
    c = e.get("color", (214, 212, 206))
    s = 1 if e.get("side", "left") == "right" else -1
    ch = p.chart("plastic" + str(list(c)), 0.1, 0.1, lambda x: cl.plain(x, c, 0.4), 1)
    p.add("Extra_Earphone", Grid(disc([s * 0.604, -0.02, -0.02], [s, 0, 0], 0.040, 0.030, 8), ch), "Head")
    a = np.array([[s * 0.622, -0.05, -0.02], [s * 0.624, -0.18, -0.05], [s * 0.616, -0.34, -0.10], [s * 0.580, -0.50, -0.20]])
    p.add("Extra_Earphone", Grid(rope(a, 0.009, 4, up=(0, 0, 1)), ch), "Head")


def earrings(p, e):
    m = metal_chart(p, e.get("metal", "gold"))
    for s in (-1, 1):
        p.add("Extra_Earrings", Grid(disc([s * 0.602, -0.13, 0.02], [s, 0, 0], e.get("r", 0.026), 0.022, 8), m), "Head")


def suspenders(p, e):
    """two straps over the shirt, in front and behind"""
    c = e.get("color", (46, 40, 36))
    b = p.outer

    def pt(x):
        cl.cotton(x, c)
        for s in (-1, 1):
            cl.stitch(x, [(s * 0.045, -9), (s * 0.045, 9)], w.thread(c), 0.005, 0.03, 0.6)
    ch = None
    for s in (-1, 1):
        q = [(s * 0.50, -0.60), (s * 0.62, -0.60), (s * 0.56, b.y1), (s * 0.44, b.y1)]
        g = b.plate("front", q, 0.010, chart=ch, paint=pt if ch is None else None, name="strap")
        ch = g.chart
        b.plate("back", [(s * 0.16, -0.60), (s * 0.28, -0.60), (s * 0.56, b.y1), (s * 0.44, b.y1)], 0.010, chart=ch)
        b.plate("top", [(s * 0.44, -b.z), (s * 0.56, -b.z), (s * 0.56, b.z), (s * 0.44, b.z)], 0.010, chart=ch)


def umbrella(p, e):
    """a big black umbrella in the right hand, a piece of its own (Prop_Umbrella). it stands along -Z of the arm: arm raised to the front = umbrella upright"""
    c, y = e.get("color", (24, 24, 27)), -0.86
    piece = "Prop_Umbrella"
    p.pieces.setdefault(piece, dict(block="Right Arm", grids=[]))
    n, R, top, z0 = 8, e.get("r", 1.95), e.get("length", 2.62), 0.0
    a = np.linspace(0, 2 * np.pi, n * 2 + 1)  # a rib, then the middle of the cloth that hangs through a little
    rib = np.arange(n * 2 + 1) % 2 == 0
    prof = [(0.0, 0.0), (0.30, 0.055), (0.62, 0.21), (0.86, 0.42), (1.0, 0.62)]  # share of the radius, how far below the tip

    def pt(q):  # along the pole = -Z, round it = X and Y
        return np.stack([q[..., 0], y + q[..., 1], -q[..., 2]], -1)
    rows = []
    for f, d in prof:
        r = R * f * np.where(rib, 1.0, np.cos(np.pi / n) * (1 - 0.035 * f))
        h = top - d * 0.95 - np.where(rib, 0.0, 0.035 * np.sin(np.pi * min(f, 0.999)))
        rows.append(np.stack([np.cos(a) * r, np.sin(a) * r, z0 + h], 1))
    rows[-1][~rib, 2] += 0.05  # the edge is cut in a bow between the ribs
    Q = pt(np.stack(rows, 1))
    if (normals(Q)[3, 2] @ np.array([0, 0, -1.0])) < 0:
        Q = Q[::-1]

    def pc(x):
        cl.nylon(x, c, 0.5)
        s = np.abs(((x.A / x.chart.w * n) % 1) - 0.0)
        s = np.minimum(s, 1 - s) * x.chart.w / n
        x.mul(1 + 0.35 * np.exp(-((s / 0.016) ** 2)))
        x.mul(1 - 0.18 * np.exp(-(((s - 0.05) / 0.04) ** 2)))
    g = chart_for("canopy", Q, pc, 0.16)
    p.add(piece, g)
    p.add(piece, Grid(Q[::-1] + np.array([0, 0, 0.02]), p.chart("canopyin", 0.3, 0.3, lambda x: cl.plain(x, w.sh(c, 0.62), 0.9), 0.5)))
    m = p.chart("upole", 0.10, 0.5, lambda x: cl.metal(x, (64, 64, 68), 0.35), 0.8)
    p.add(piece, Grid(rope(pt(np.array([[0, 0, z0 + 0.20], [0, 0, z0 + top + 0.02]])), 0.030, 6, up=(1, 0, 0)), m))
    p.add(piece, Grid(rope(pt(np.array([[0, 0, z0 + top - 0.02], [0, 0, z0 + top + 0.16]])), 0.026, 6, taper=[1, 0.35], up=(1, 0, 0)), m))
    for i in range(n):  # ribs from the slide to the cloth
        q = a[i * 2]
        p.add(piece, Grid(rope(pt(np.array([[0, 0, z0 + top - 0.85], [np.cos(q) * R * 0.60, np.sin(q) * R * 0.60, z0 + top - 0.235]])), 0.011, 3, up=(1, 0.3, 0)), m))
    wd = p.chart("uhandle", 0.16, 0.6, lambda x: cl.leather(x, (58, 38, 28), 0.35, 0.3, 0.2), 0.8)
    t = np.linspace(0, np.pi * 1.05, 7)
    q = np.concatenate([[[0, 0, z0 + 0.30], [0, 0, z0 - 0.42]], np.stack([0 * t, 0.12 - 0.12 * np.cos(t), z0 - 0.42 - 0.12 * np.sin(t)], 1)[1:]])
    p.add(piece, Grid(rope(pt(q), 0.050, 7, up=(1, 0, 0)), wd))


EXTRAS = dict(umbrella=umbrella, fingercaps=fingercaps, scarf=scarf, bolo=bolo, earphone=earphone, earrings=earrings, suspenders=suspenders, gloves=w.gloves, chain=chain, watch=watch, bracelet=bracelet, ring=ring_, glasses=heads.glasses, mask=heads.cloth_mask, keys=keys, rag=rag, tie=tie, patch=patch, backbelt=back_belt)
