#!/usr/bin/env python3
"""glass.py: the dark around the picture of the scope and of the binoculars. python3 glass.py [OUT folder]
Ui_ScopeTube  1024: black with a round hole (radius 0.45 of the width), a soft dark edge as in a real sight, a breath of the inside of the tube on the black
Ui_ScopeVeil  1024: the dark that grows in from the edge while he holds his breath, drawn at full strength
Ui_GlassTwo   1024 x 640: the same edge for two circles that lie over each other (radius 0.45 of the height, middles 0.27 of the width apart)"""
import sys
from pathlib import Path
import numpy as np
from PIL import Image

OUT = Path(sys.argv[1]) if len(sys.argv) > 1 else Path(__file__).resolve().parents[1] / "pics"
OUT.mkdir(parents=True, exist_ok=True)
SS = 2  # drawn twice as big, then halved: clean edges


def smooth(a, b, x):
    t = np.clip((x - a) / (b - a), 0, 1)
    return t * t * (3 - 2 * t)


def grid(w, h):
    y, x = np.mgrid[0:h * SS, 0:w * SS].astype(np.float32)
    return (x + .5) / SS, (y + .5) / SS


def save(name, rgb, a):
    im = np.dstack([np.broadcast_to(rgb, a.shape + (3,)), np.clip(a, 0, 1)[..., None] * 255]).clip(0, 255).astype(np.uint8)
    h, w = a.shape
    Image.fromarray(im, "RGBA").resize((w // SS, h // SS), Image.LANCZOS).save(OUT / f"{name}.png", optimize=True)
    print(name, w // SS, h // SS, (OUT / f"{name}.png").stat().st_size // 1024, "KB")


def edge(d):
    """d = distance to the edge of the glass as a part of its radius (0 = edge, 1 = middle): how dark. A narrow soft shade, then the hard black of the tube"""
    shade = .30 * np.clip(1 - d / .16, 0, 1) ** 2.2 + .34 * np.clip(1 - d / .035, 0, 1) ** 1.4
    return np.where(d <= 0, 1, np.maximum(shade, 1 - smooth(0, .006, d)))


def tube(d, ang):
    """what is seen of the tube outside of the glass: black, two thin turned rings catch a little light from above on the left"""
    lit = .5 + .5 * np.cos(ang - np.radians(-128))
    ring = np.exp(-((d + .030) / .006) ** 2) * 30 * lit ** 2 + np.exp(-((d + .075) / .010) ** 2) * 13 * lit
    v = 3 + ring
    return np.dstack([v, v, v * 1.03])


W = 1024
x, y = grid(W, W)
r = np.hypot(x - W / 2, y - W / 2) / (.45 * W)
d = 1 - r
save("Ui_ScopeTube", tube(d, np.arctan2(y - W / 2, x - W / 2)), edge(d))
save("Ui_ScopeVeil", np.zeros(3), smooth(.28, 1.0, r) ** 1.25)

W, H = 1024, 640
x, y = grid(W, H)
R, off = .45 * H, .27 * W / 2
d1, d2 = 1 - np.hypot(x - W / 2 + off, y - H / 2) / R, 1 - np.hypot(x - W / 2 - off, y - H / 2) / R
k = 26  # both circles run softly into each other at the two corners
d = np.log(np.exp(k * d1) + np.exp(k * d2)) / k
d = np.where(np.maximum(d1, d2) > .12, np.maximum(d1, d2), d)
v = np.full(d.shape, 3.0)
save("Ui_GlassTwo", np.dstack([v, v, v]), edge(d))
