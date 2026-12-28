#!/usr/bin/env python3
"""the four pictures of this map that no set has: rooms behind lit windows (M4b_Lit, 8 rooms in 4 x 2), chain link (M4b_Fence), the black water (M4b_Water_C _N _R). Drawn here with numpy, nothing is taken from anybody.
  python3 arena/ch1/maps/Map_M4b/make_pictures.py"""
import sys
from pathlib import Path
import numpy as np
from PIL import Image, ImageDraw, ImageFilter

CH1 = Path(__file__).resolve().parents[2]
sys.path.insert(0, str(CH1 / "tools"))
OUT = CH1 / "assets/files"
rng = np.random.default_rng(7)


def soft(shape, k):
    a = Image.fromarray((rng.random((max(2, shape[0] // k), max(2, shape[1] // k))) * 255).astype("u1")).resize((shape[1], shape[0]), Image.BICUBIC)
    return np.asarray(a, float) / 255


def room(kind):
    n = 256
    y, x = np.mgrid[0:n, 0:n] / n
    lamp = {0: (.62, .5), 1: (.3, .8), 2: (.2, .75), 3: (.5, .12), 4: (.75, .45), 5: (.35, .2), 6: (.7, .65), 7: (.5, .3)}[kind]
    base = {0: (255, 196, 120), 1: (250, 178, 98), 2: (120, 168, 220), 3: (206, 232, 218), 4: (255, 206, 150), 5: (240, 160, 84), 6: (244, 176, 142), 7: (196, 206, 214)}[kind]
    d = np.hypot((x - lamp[0]) * 1.1, y - lamp[1])
    light = 0.16 + 0.95 * np.exp(-(d / 0.42) ** 2)
    img = np.array(base)[None, None] * light[..., None]
    img = img * (0.86 + 0.28 * soft((n, n), 40)[..., None])
    im = Image.fromarray(np.clip(img, 0, 255).astype("u1"))
    dr = ImageDraw.Draw(im, "RGBA")
    dark = lambda a: (18, 12, 8, a)
    if kind in (0, 4, 6):  # curtains, pulled more or less
        w = {0: 74, 4: 112, 6: 46}[kind]
        for s in (0, 1):
            for i in range(w):
                f = 0.5 + 0.5 * np.sin(i * 0.42 + s) * np.cos(i * 0.11)
                a = int(120 + 90 * f)
                px = i if s == 0 else n - 1 - i
                if i < w - 10 * np.sin(i):
                    dr.line([(px, 0), (px + (4 if s else -4), n)], fill=(int(base[0] * .34), int(base[1] * .25), int(base[2] * .2), a))
    if kind in (1, 7):  # blind half down
        for i in range(0, 150 if kind == 1 else 210, 9):
            dr.rectangle([0, i, n, i + 6], fill=(int(base[0] * .5), int(base[1] * .44), int(base[2] * .38), 225))
    if kind == 2:  # the light of a television on the ceiling
        dr.rectangle([150, 90, 250, 256], fill=(10, 14, 24, 190)); dr.rectangle([20, 176, 72, 214], fill=(226, 240, 255, 230))
    if kind == 3:  # kitchen
        dr.rectangle([24, 26, 232, 34], fill=(255, 255, 250, 255))
        for i in range(5):
            dr.rectangle([26 + i * 42, 96, 60 + i * 42, 150], fill=(80, 98, 92, 160))
        dr.rectangle([0, 150, 256, 156], fill=(40, 48, 46, 200)); dr.rectangle([150, 196, 214, 256], fill=(30, 36, 36, 170))
    if kind == 5:  # a bulb and a coat on the wall
        dr.ellipse([82, 40, 98, 58], fill=(255, 244, 210, 255)); dr.line([(90, 0), (90, 42)], fill=dark(255), width=2); dr.polygon([(170, 90), (206, 90), (220, 220), (160, 220)], fill=dark(150))
    if kind in (0, 6):
        dr.rectangle([0, 212, 256, 256], fill=dark(150)); dr.ellipse([150, 160, 196, 222], fill=dark(130))
        for i in range(7):
            dr.line([(172, 190), (172 + (i - 3) * 13, 146 - abs(i - 3) * -7)], fill=dark(190), width=5)
    a = np.asarray(im.filter(ImageFilter.GaussianBlur(1.6)), float)
    streaks = 0.84 + 0.16 * soft((n, n), 6) * soft((n, n), 3)  # wet glass
    edge = np.clip(np.minimum(np.minimum(x, 1 - x), np.minimum(y, 1 - y)) * 14, 0.35, 1)
    return np.clip(a * streaks[..., None] * edge[..., None], 0, 255)


def lit():
    rows = [np.concatenate([room(i) for i in r], 1) for r in ((0, 1, 2, 3), (4, 5, 6, 7))]
    Image.fromarray(np.concatenate(rows).astype("u1")).save(OUT / "M4b_Lit.png")


def fence():
    n, k = 512, 4
    im = Image.new("L", (n * k, n * k), 0)
    d = ImageDraw.Draw(im)
    step = n * k // 8
    for i in range(-10, 20):
        for s in (1, -1):
            x = i * step
            pts = [(x + s * t * step + (10 if (t % 2) else 0), t * step) for t in range(0, 10)]
            d.line(pts, fill=255, width=26)
    a = im.resize((n, n), Image.LANCZOS)
    v = (120 + 70 * soft((n, n), 9)).astype("u1")
    Image.merge("RGBA", (Image.fromarray(v), Image.fromarray((v * 1.02).clip(0, 255).astype("u1")), Image.fromarray((v * 1.06).clip(0, 255).astype("u1")), a)).save(OUT / "M4b_Fence.png")


def water():
    n = 512
    y, x = np.mgrid[0:n, 0:n] / n * 2 * np.pi
    h = np.zeros((n, n))
    for i in range(60):  # whole numbers of waves: it joins on all sides
        a, k = rng.normal(0.4, 0.55), rng.integers(2, 24)
        kx, ky = round(k * np.cos(a)), round(k * np.sin(a))
        h += np.sin(kx * x + ky * y + rng.uniform(0, 6.28)) / (1 + k) ** 0.9
    h = np.sign(h) * np.abs(h) ** 1.15
    h /= np.abs(h).max()
    gx, gy = (np.roll(h, -1, 1) - np.roll(h, 1, 1)) * 5, (np.roll(h, -1, 0) - np.roll(h, 1, 0)) * 5
    nn = np.stack([-gx, gy, np.ones_like(h)], 2)
    nn /= np.linalg.norm(nn, axis=2, keepdims=True)
    Image.fromarray(((nn * 0.5 + 0.5) * 255).astype("u1")).save(OUT / "M4b_Water_N.png")
    c = np.array((13, 21, 27))[None, None] + (h[..., None] * 0.5 + 0.5) ** 3 * np.array((24, 36, 42))
    Image.fromarray(c.clip(0, 255).astype("u1")).save(OUT / "M4b_Water_C.png")
    Image.fromarray((58 + 40 * (h * 0.5 + 0.5)).astype("u1")).resize((256, 256)).save(OUT / "M4b_Water_R.png")


if __name__ == "__main__":
    lit(); fence(); water()
    import assets
    print("\n".join(assets.add([OUT / f"M4b_{n}.png" for n in ("Lit", "Fence", "Water_C", "Water_N", "Water_R")])))
