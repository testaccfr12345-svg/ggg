"""extras.py: small things a person wears: chains, watch, rings, glasses, keys, rag"""
import numpy as np
import cloth as cl
from cloth import col, smooth
from core import Grid, chart_for, normals
from shape import rope, slab, disc, ball, tube
import heads
import wear as w

METAL = {"gold": (172, 130, 60), "steel": (142, 142, 144), "brass": (146, 114, 64), "silver": (170, 170, 172), "dull": (112, 100, 84)}


def metal_chart(p, m):
    return p.chart("metal_" + m, 0.14, 0.08, lambda x: cl.metal(x, METAL[m]), 1)


def chain(p, e):
    """low = height of the lowest point, on = 'inner' (on what he wears under it) or 'outer'. hangs = nut, ring, medal"""
    m = e.get("metal", "steel")
    pr = p.body.grow(e.get("off", 0.03)) if e.get("on", "inner") == "inner" else p.front_prof
    low, wide = e.get("low", 0.45), e.get("wide", 0.24)
    n = e.get("points", 13)
    t = np.linspace(-1, 1, n)
    q = []
    for a in t:
        y = low + (0.99 - low) * abs(a) ** 1.25
        x = -np.sign(a) * wide * abs(a) ** 0.85
        c = pr.front(x, min(y, 0.93), 0.012 + (0.02 if e.get("on", "inner") == "inner" else -0.035) * smooth(np.array(y), 0.80, 0.97))
        c[1] = y
        q.append(c)

    def paint(x):
        cl.metal(x, METAL[m], 0.32)
        k = np.abs(((x.B / 0.034) % 1) - 0.5) * 2
        x.mul(0.45 + 0.75 * k)
        x.z += k * 0.006
    L = rope(q, e.get("r", 0.0125), 4)
    p.add("Clothes_Torso", chart_for("chain", L, paint, 0.8))
    c = pr.front(0, low, 0.026)
    h = e.get("hangs")
    if h == "ring":  # a thin wedding ring
        r = 0.052
        a = np.linspace(0, 2 * np.pi, 13)
        o = np.stack([-np.cos(a) * r, low - r + np.sin(a) * r, np.full(13, c[2]) - 0.012 * np.cos(a)], 1)
        p.add("Clothes_Torso", Grid(rope(o, 0.0105, 4, closed=True, up=(0, 0, 1)), metal_chart(p, e.get("hang_metal", "gold"))))
    elif h == "nut":  # a brass hex nut
        a = np.linspace(0, 2 * np.pi, 7)
        rows = []
        for r, z in ((0.040, 0.0), (0.085, 0.004), (0.088, -0.020), (0.080, -0.036), (0.048, -0.036), (0.040, -0.028), (0.040, 0.0)):
            rows.append(np.stack([-np.cos(a) * r, low - 0.085 + np.sin(a) * r, np.full(7, c[2]) + z], 1))
        p.add("Clothes_Torso", Grid(np.stack(rows, 1), metal_chart(p, e.get("hang_metal", "brass"))))
    elif h == "medal":
        P = disc([0, low - 0.085, c[2] + 0.012], [0, 0, -1], 0.098, 0.030, 14, 0.25)

        def pm(x):
            cl.metal(x, METAL[e.get("hang_metal", "gold")], 0.30)
            rr = np.hypot(x.X, x.Y - low + 0.085)
            x.mul(1 - 0.45 * np.exp(-(((rr - 0.074) / 0.006) ** 2)))
            x.z -= 0.006 * np.exp(-(((rr - 0.074) / 0.006) ** 2))
            an = np.arctan2(x.X, x.Y - low + 0.085)
            x.mul(1 - 0.22 * (np.sin(an * 12) > 0.3) * (rr < 0.066) * (rr > 0.030))
        p.add("Clothes_Torso", chart_for("medal", P, pm, 1.3))


def wrist(p, e, y=-0.80, h=0.085, o=0.020):
    """ring round the wrist of one side: list of rings for tube"""
    if p.woman:
        q = dict(hx=0.290, hz=0.302, r=0.16, cx=0.09, bow=0)
    else:
        q = dict(hx=0.5, hz=0.5, r=0.055, cx=0, bow=0)
    g = lambda d: dict(q, hx=q["hx"] + d, hz=q["hz"] + d, r=q["r"] + d)
    return tube(None, [], [(y - h / 2, g(-0.01)), (y - h / 2, g(o)), (y + h / 2, g(o)), (y + h / 2, g(-0.01))], [], None, nf=2, nc=2, ns=1), q


def put(p, e, g):
    left = e.get("side", "left") == "left"
    p.add("Clothes_LeftArm" if left else "Clothes_RightArm", g if left else g.mirrored())


def watch(p, e):
    y = e.get("y", -0.83)
    P, q = wrist(p, e, y, 0.10, 0.018)
    sc = e.get("strap", (52, 40, 32))
    put(p, e, chart_for("strap", P, lambda x: (cl.leather(x, sc) if e.get("strap_cloth", "leather") == "leather" else cl.metal(x, METAL["steel"])), 0.8))
    n = np.array([-1.0, 0, 0])
    c = np.array([q["cx"] - q["hx"] - 0.014, y, 0.0])
    D = disc(c, n, 0.115, 0.040, 14, 0.18)

    def face_(x):
        rr = np.hypot(x.Y - y, x.Z)
        cl.metal(x, METAL[e.get("metal", "steel")], 0.3)
        m = smooth(0.084 - rr, -0.002, 0.003)
        x.tint(m, col(e.get("dial", (24, 24, 28))), 1)
        an = np.arctan2(x.Z, x.Y - y)
        tick = (np.abs(((an / (np.pi / 6)) % 1) - 0.5) > 0.44) * (rr > 0.064) * (rr < 0.078)
        x.tint(tick.astype(np.float32), col((206, 202, 190)), 0.9)
        for a, l in ((1.0, 0.045), (4.2, 0.062)):
            d = np.abs((x.Y - y) * np.sin(a) - x.Z * np.cos(a))
            t = (x.Y - y) * np.cos(a) + x.Z * np.sin(a)
            x.tint(((d < 0.0045) & (t > 0) & (t < l)).astype(np.float32), col((206, 202, 190)), 0.9)
        x.z -= m * 0.004
        x.r = x.r * (1 - m) + 0.14 * m
    put(p, e, chart_for("dial", D, face_, 1.6))


def bracelet(p, e):
    P, q = wrist(p, e, e.get("y", -0.80), 0.045, 0.022)
    m = METAL[e.get("metal", "gold")]

    def pt(x):
        cl.metal(x, m)
        k = np.abs(((x.A / 0.05) % 1) - 0.5) * 2
        x.mul(0.5 + 0.7 * k)
        x.z += k * 0.008
    put(p, e, chart_for("bracelet", P, pt, 0.8))


def ring_(p, e):
    """a finger ring on a hand without fingers: a small band at the front edge of the block"""
    s = 0.5 if not p.woman else 0.30
    y = -0.955
    x0 = e.get("x", -0.12)
    top = np.array([[[x0 + a, y + b, -s - 0.016 - 0.012 * (abs(a) < 0.01)] for b in (-0.022, 0.022)] for a in (0.045, 0.0, -0.045)])
    put(p, e, Grid(slab(top, 0.016, 0.02), metal_chart(p, e.get("metal", "gold"))))


def keys(p, e):
    """a bunch of keys at the belt"""
    pr = p.front_prof if e.get("over") else p.body.grow(0.06)
    x0 = e.get("x", 0.62)
    m = metal_chart(p, "steel")
    c = pr.front(x0, -0.74, 0.03)
    a = np.linspace(0, 2 * np.pi, 11)
    p.add("Clothes_Torso", Grid(rope(np.stack([c[0] + 0.05 * np.cos(a), c[1] + 0.05 * np.sin(a), c[2] + 0 * a], 1), 0.008, 4, closed=True, up=(0, 0, 1)), m))
    for i, q in enumerate((-0.32, 0.02, 0.30)):
        d = np.array([np.sin(q), -np.cos(q)])
        e1 = np.array([d[1], -d[0]])
        rows = []
        for l, wd in ((0.03, 0.028), (0.075, 0.030), (0.085, 0.011), (0.20, 0.011)):
            rows.append([[c[0] + d[0] * l + e1[0] * s * wd, c[1] + d[1] * l + e1[1] * s * wd, c[2] - 0.012 - 0.008 * i] for s in (1, -1)])
        top = np.array(rows).transpose(1, 0, 2)
        if normals(top)[0, 1][2] > 0:
            top = top[::-1]
        p.add("Clothes_Torso", Grid(slab(top, 0.010, 0.0), m))


def rag(p, e):
    """a cloth that hangs out of the back pocket"""
    pr = p.body.grow(0.05)
    x0 = e.get("x", 0.48)
    c = e.get("color", (120, 116, 108))
    xs = np.linspace(-0.12, 0.12, 6)
    ys = np.linspace(-1.22, -0.70, 6)
    top = np.stack([[pr.back(x0 + a * (1 + 0.25 * (-(b) - 0.7)), max(b, -1.0), 0.05 + 0.025 * np.sin(a * 42 + b * 4)) * [1, 0, 1] + [0, b + 0.05 * a, 0] for b in ys] for a in xs])

    def pt(x):
        cl.cotton(x, c)
        cl.crest_wear(x, 0.3)
        cl.dirt(x, np.full_like(x.A, 0.9), (44, 38, 32), 0.9)
    p.add("Clothes_Torso", chart_for("rag", slab(top, 0.03, 0.01), pt, 0.8))


EXTRAS = dict(chain=chain, watch=watch, bracelet=bracelet, ring=ring_, glasses=heads.glasses, mask=heads.cloth_mask, keys=keys, rag=rag)
