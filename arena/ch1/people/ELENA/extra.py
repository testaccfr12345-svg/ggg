"""Elena: two long front locks, lighter than the rest (caramel), and big gold hoops"""
import numpy as np
import extras as ex
from core import Grid
from heads import strands
from shape import rope


def build(p):
    ch = p.chart("front_lock", 0.22, 0.9, lambda x: strands(x, x.A * 1.8 + 3, (92, 60, 40), 77, 0.9, 0.6), 1)
    t = np.linspace(0, 1, 12)
    for s in (-1, 1):
        k = np.clip(t * 2.6, 0, 1)
        d = np.clip((t - 0.30) / 0.70, 0, 1)  # the part that hangs down
        a = 0.06 + 0.80 * k ** 0.85
        r = 0.640 + 0.05 * np.sin(np.pi * k)
        x = np.sin(a) * r + 0.05 * np.sin(d * np.pi) - 0.06 * d
        y = 0.505 - 0.13 * k ** 2 - 1.42 * d ** 1.05
        z = -np.cos(a) * r - 0.31 * np.clip(d * 1.5, 0, 1) ** 1.2
        q = np.stack([s * x, y, z], 1)
        p.add("Hair", Grid(rope(q, 0.105, 6, taper=[0.3, 0.75, 1.0, 1.15, 1.2, 1.15, 0.95, 0.15], flat=0.55, up=(0, 0, 1)), ch), "Head")
        m = ex.metal_chart(p, "gold")
        b = np.linspace(0, 2 * np.pi, 19)
        c = np.stack([np.full(19, s * 0.70), -0.30 + 0.13 * np.sin(b), -0.16 + 0.13 * np.cos(b)], 1)
        p.add("Extra_Earrings", Grid(rope(c, 0.017, 4, closed=True, up=(1, 0, 0)), m), "Head")
