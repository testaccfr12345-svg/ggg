"""extras.py: small things a person wears, flat on the blocks: chains, watch, bracelet, rings, glasses, keys, rag, tie, name patch"""
import numpy as np
import cloth as cl
from cloth import col, smooth
from core import F, Grid, chart_for, normals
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

    def paint(x):
        cl.metal(x, METAL[m], 0.32)
        k = np.abs(((x.B / 0.036) % 1) - 0.5) * 2
        x.mul(0.45 + 0.75 * k)
        x.z += k * 0.006
    p.add("Clothes_Torso", chart_for("chain", rope(q, r, 4), paint, 0.8))
    h = e.get("hangs")
    if h == "ring":  # a thin wedding ring
        r = 0.054
        a = np.linspace(0, 2 * np.pi, 13)
        o = np.stack([-np.cos(a) * r, low - r + np.sin(a) * r, np.full(13, z) - 0.010 * np.cos(a)], 1)
        p.add("Clothes_Torso", Grid(rope(o, 0.0125, 4, closed=True, up=(0, 0, 1)), metal_chart(p, e.get("hang_metal", "gold"))))
    elif h == "nut":  # a brass hex nut
        a = np.linspace(0, 2 * np.pi, 7)
        rows = [np.stack([-np.cos(a) * r, low - 0.085 + np.sin(a) * r, np.full(7, z + 0.02) + d], 1) for r, d in ((0.040, 0.0), (0.088, 0.0), (0.090, -0.030), (0.082, -0.042), (0.048, -0.042), (0.040, -0.034), (0.040, 0.0))]
        p.add("Clothes_Torso", Grid(np.stack(rows, 1), metal_chart(p, e.get("hang_metal", "brass"))))
    elif h == "medal":
        P = disc([0, low - 0.085, z + 0.010], [0, 0, -1], 0.100, 0.030, 16, 0.25)

        def pm(x):
            cl.metal(x, METAL[e.get("hang_metal", "gold")], 0.30)
            rr = np.hypot(x.X, x.Y - low + 0.085)
            x.mul(1 - 0.45 * np.exp(-(((rr - 0.076) / 0.006) ** 2)))
            x.z -= 0.005 * np.exp(-(((rr - 0.076) / 0.006) ** 2))
            an = np.arctan2(x.X, x.Y - low + 0.085)
            x.mul(1 - 0.22 * (np.sin(an * 12) > 0.3) * (rr < 0.066) * (rr > 0.030))
        p.add("Clothes_Torso", chart_for("medal", P, pm, 1.3))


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


def bracelet(p, e):
    m = METAL[e.get("metal", "gold")]

    def pt(x):
        cl.metal(x, m)
        k = np.abs(((x.A / 0.05) % 1) - 0.5) * 2
        x.mul(0.5 + 0.7 * k)
        x.z += k * 0.006
    band(p, e, "bracelet", e.get("y", -0.84), 0.042, 0.016, pt)


def ring_(p, e):
    """a finger ring on a hand without fingers: a small flat band on the front of the block"""
    x0 = e.get("x", -0.12)
    top = np.array([[[x0 + a, -0.950 + b, -0.516] for b in (-0.022, 0.022)] for a in (0.050, -0.050)])
    put(p, e, Grid(slab(top, 0.016, 0.02), metal_chart(p, e.get("metal", "gold"))))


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
    x0, y0 = e.get("x", -0.60), e.get("y", 0.60)

    def pt(x):
        cl.cotton(x, c)
        cl.stitch(x, cl.rect(-0.155, -9, 0.155, 9), (120, 50, 44), 0.008, 0.03)
        for k in (-0.02, 0.02):
            cl.stitch(x, [(-0.10, y0 + k), (0.08 if k > 0 else 0.03, y0 + k)], (74, 70, 70), 0.008, 0.02)
    p.outer.plate("front", cl.rect(x0 - 0.18, y0 - 0.07, x0 + 0.18, y0 + 0.07)[:-1], 0.008, paint=pt, name="patch")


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


EXTRAS = dict(chain=chain, watch=watch, bracelet=bracelet, ring=ring_, glasses=heads.glasses, mask=heads.cloth_mask, keys=keys, rag=rag, tie=tie, patch=patch, backbelt=back_belt)
