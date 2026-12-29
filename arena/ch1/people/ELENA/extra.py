"""Elena: a long black leather coat with brown fake fur down the front and round the cuffs, a high pony tail, two front locks, big gold hoops"""
import numpy as np
import cloth as cl
import extras as ex
from core import Grid, chart_for
from heads import noise1, strands
from shape import rope

FUR = (150, 118, 90)


def fur(x):
    """soft long hairs that lie across the edge, light tips, dark where the tufts part"""
    clump = x.noise(7, 5, 2)
    x.c[...] = cl.col(FUR)
    hair = 0.5 * x.noise(34, 8, 2) + 0.5 * noise1(x.B * 46 + 7 * x.A + 2.2 * x.noise(9, 3, 2), 12)
    x.mul(0.50 + 0.55 * hair + 0.42 * clump)
    x.tint(np.clip((hair - 0.52) * 3, 0, 1) * np.clip((clump - 0.35) * 2.5, 0, 1), cl.col((232, 212, 184)), 0.55)
    x.z += hair * 0.02 + clump * 0.02
    x.r[...] = 0.95


def tufts(q, r, k, seed, closed=False, **a):
    """a rope that is not smooth: every ring and every corner a little thicker or thinner"""
    P = rope(q, r, k, closed=closed, **a)
    g = np.random.default_rng(seed)
    j = g.uniform(-1, 1, P.shape[:2])
    j[-1] = j[0]
    if closed:
        j[:, -1] = j[:, 0]
    mid = np.asarray(q, float)[None]
    return mid + (P - mid) * (1 + 0.17 * j[..., None])


def smooth_path(pts, n):
    pts = np.array(pts, float)
    t = np.concatenate([[0], np.cumsum(np.linalg.norm(np.diff(pts, axis=0), axis=1))])
    s = np.linspace(0, t[-1], n)
    q = np.stack([np.interp(s, t, pts[:, i]) for i in range(3)], 1)
    for _ in range(2):
        q[1:-1] = (q[:-2] + 2 * q[1:-1] + q[2:]) / 4
    return q


def build(p):
    # fur: from behind the neck over the shoulders down both edges of the coat
    for s in (-1, 1):
        q = smooth_path([(0, 1.08, 0.60), (s * 0.42, 1.09, 0.50), (s * 0.66, 1.08, 0.10), (s * 0.62, 1.05, -0.36), (s * 0.50, 0.90, -0.56), (s * 0.38, 0.40, -0.575), (s * 0.30, -0.10, -0.575), (s * 0.27, -0.96, -0.575)], 26)
        P = tufts(q, 0.205, 8, 5 + s, flat=0.52, up=(1, 0, 0), taper=[1.0, 1.05, 1.1, 1.15, 1.05, 0.95, 0.9, 0.85])
        p.add("Clothes_Torso", chart_for("fur%d" % s, P, fur, 1.0), "Torso")
    a = np.linspace(0, 2 * np.pi, 21)
    f = lambda v: np.sign(v) * np.abs(v) ** 0.45
    c = np.stack([-0.03 + 0.485 * f(np.cos(a)), np.full(21, -0.70), 0.515 * f(np.sin(a))], 1)
    C = chart_for("furcuff", tufts(c, 0.135, 7, 9, closed=True, up=(0, 1, 0)), fur, 0.9)
    p.add("Clothes_LeftArm", C)
    p.add("Clothes_RightArm", C.mirrored())
    # hair
    col = p.d["hair"]["color"]
    t = np.linspace(0, 1, 13)
    tail = np.stack([0.05 * np.sin(t * 5.5), 0.40 + 0.10 * np.sin(np.clip(t * 4, 0, 1) * np.pi) - 1.62 * np.clip(t - 0.10, 0, 1) ** 1.05, 0.56 + 0.36 * np.sin(np.clip(t * 2.2, 0, 1) * np.pi / 2) + 0.04 * np.sin(t * 9)], 1)
    P = rope(tail[::-1], 0.215, 9, taper=[0.06, 0.55, 0.9, 1.08, 1.12, 1.0, 0.95, 0.72, 0.45], flat=0.72, up=(1, 0, 0))
    p.add("Hair", chart_for("pony", P, lambda x: strands(x, x.A * 1.5 + 5 + 0.12 * np.sin(x.B * 5), col, 91, 0.9, 1.3), 0.9), "Head")
    ch = p.chart("front_lock", 0.22, 0.9, lambda x: strands(x, x.A * 1.8 + 3, col, 77, 0.9, 0.6), 1)
    m = ex.metal_chart(p, "gold")
    for s in (-1, 1):
        k = np.clip(t * 2.4, 0, 1)
        d = np.clip((t - 0.28) / 0.72, 0, 1)
        an = 0.05 + 0.80 * k ** 0.8
        r = 0.645 + 0.05 * np.sin(np.pi * k)
        q = np.stack([s * (np.sin(an) * r + 0.05 * np.sin(d * 6.0) + 0.02 * d), 0.50 - 0.10 * k ** 2 - 1.50 * d, -np.cos(an) * r - 0.40 * np.clip(d * 1.5, 0, 1) ** 1.3], 1)
        p.add("Hair", Grid(rope(q, 0.105, 6, taper=[0.35, 0.8, 1.05, 1.2, 1.3, 1.3, 1.15, 0.15], flat=0.55, up=(0, 0, 1)), ch), "Head")
        b = np.linspace(0, 2 * np.pi, 19)
        c = np.stack([np.full(19, s * 0.665), -0.27 + 0.155 * np.sin(b), 0.02 + 0.155 * np.cos(b)], 1)
        p.add("Extra_Earrings", Grid(rope(c, 0.022, 5, closed=True, up=(1, 0, 0)), m), "Head")
