"""more parts: worn enamel discs, a ring of one stroke, a painted arrow, soft shadow, solid dabs"""
import glob, os
import numpy as np
from PIL import Image, ImageFilter
D = os.path.dirname(os.path.abspath(__file__)) + "/"; A = D + "a/"
rng = np.random.default_rng(3)
g = lambda p, s=None: np.asarray((lambda im: im.resize(s, Image.LANCZOS) if s else im)(Image.open(glob.glob(D + p)[0]).convert("L")), float) / 255
def save(rgb, a, n): Image.fromarray(np.dstack([np.clip(rgb, 0, 255), np.clip(a * 255, 0, 255)[..., None]]).astype(np.uint8)).save(A + n)
chip, dirt, scr = g("t/PaintedMetal004/*Opacity.jpg", (1400, 1400)), g("t/SurfaceImperfections001/*Color.jpg", (1400, 1400)), g("t/Scratches004/*Color.jpg", (1400, 1400))
N = 380; yy, xx = np.mgrid[0:N, 0:N]; r = np.hypot(xx - N / 2, yy - N / 2) / (N / 2); th = np.arctan2(yy - N / 2, xx - N / 2)
def disc(col, n, at, bare=(168, 160, 146)):
    c, d, s = (t[at[0]:at[0] + N, at[1]:at[1] + N] for t in (chip, dirt, scr))
    wob = sum(np.sin(th * k + rng.uniform(0, 6)) * 0.0035 / k ** 0.5 for k in range(2, 14, 3))
    edge = 0.95 + wob - np.clip(c - 0.35, 0, 1) * 0.10 * (r > 0.8)
    a = np.clip((edge - r) * N / 2, 0, 1)
    worn = np.clip((r - (0.915 + wob * 1.5 - d * 0.045)) * 70, 0, 1) * 0.9          # the rim is rubbed down to the metal
    hurt = np.clip((c - 0.45) * 3, 0, 1) * np.clip((r - 0.45) * 2.2, 0, 1)            # chips, few in the middle: there lies the picture
    m = np.maximum(worn, hurt)[..., None]
    light = 1 + 0.16 * (-(yy - N / 2) / (N / 2)) + (d - d.mean()) * 0.25
    base = np.array(col)[None, None] * light[..., None] + s[..., None] * 60
    metal = np.array(bare)[None, None] * (0.75 + 0.5 * d)[..., None]
    save(base * (1 - m) + metal * m, a, n)
for i, at in enumerate(((60, 700), (500, 100), (900, 820), (300, 420), (700, 300), (980, 60))): disc((27, 26, 27), f"disc_dark{i}.png", at)
disc((158, 24, 22), "disc_red1.png", (120, 60)); disc((206, 150, 34), "disc_gold2.png", (760, 640))
# one stroke bent into a ring
line = g("t/Smear005/*Color.jpg")[620:690, 40:800]; line = np.asarray(Image.fromarray((line * 255).astype(np.uint8)).resize((1600, 90), Image.LANCZOS), float) / 255
def ring(col, n, turn):
    u = ((th + turn) / (2 * np.pi)) % 1.0; v = (r - 0.78 - 0.045 * u) / 0.2
    ok = (v > 0) & (v < 1); X = np.clip((u * 1599), 0, 1599).astype(int); Y = np.clip(v * 89, 0, 89).astype(int)
    a = np.where(ok, np.clip((line[Y, X] - 0.08) * 2.6, 0, 1), 0)
    soft = np.clip(1 - r / 0.98, 0, 1) ** 0.6 * 0.42
    al = np.maximum(a, soft); rgb = np.array(col)[None, None] * a[..., None] + np.array((8, 7, 7))[None, None] * (1 - a[..., None])
    save(rgb, al, n)
for i in range(6): ring((236, 230, 216), f"ring_dark{i}.png", i * 1.07)
ring((206, 40, 34), "ring_red1.png", 2.2)
# solid dabs: the same smear, but full
s = g("t/Smear001/*Roughness.jpg")[120:900, 40:960]
def solid(col, n, rot, a0=0.93):
    k = np.asarray(Image.fromarray((s * 255).astype(np.uint8)).filter(ImageFilter.GaussianBlur(9)), float) / 255
    a = np.maximum(np.clip((s - 0.05) * 5, 0, 1), np.clip((k - 0.16) * 6, 0, 1)) * a0
    im = Image.fromarray(np.dstack([np.clip(np.array(col)[None, None] * (0.7 + 0.75 * s)[..., None] + s[..., None] * (26 if sum(col) < 120 else 0), 0, 255), (a * 255)[..., None]]).astype(np.uint8)).rotate(rot, expand=True, resample=Image.BICUBIC)
    im.crop(im.getbbox()).resize((360, 350), Image.LANCZOS).save(A + n)
for i, t in enumerate((0, 90, 180, 270, 24, -35)): solid((16, 15, 15), f"solid_dark{i}.png", t)
solid((168, 26, 24), "solid_red1.png", 90)
# an arrow painted with three strokes, pointing up
def stroke(w, h, y0, y1, x0, x1, col=(220, 163, 42)):
    c = g("t/Smear005/*Color.jpg")[y0:y1, x0:x1]; c = np.asarray(Image.fromarray((c * 255).astype(np.uint8)).resize((w, h), Image.LANCZOS), float) / 255
    return Image.fromarray(np.dstack([np.repeat(np.array(col)[None, None], h, 0).repeat(w, 1) * (0.85 + 0.25 * c)[..., None], (np.clip((c - 0.08) * 3, 0, 1) * 255)[..., None]]).clip(0, 255).astype(np.uint8))
ar = Image.new("RGBA", (300, 300))
for (w, h, y0, y1, x0, x1), rot, pos in (((250, 60, 620, 690, 40, 800), 90, (150, 165)), ((170, 58, 530, 610, 100, 900), -47, (208, 92)), ((170, 58, 620, 690, 40, 800), 227, (96, 92))):
    k = stroke(w, h, y0, y1, x0, x1).rotate(rot, expand=True, resample=Image.BICUBIC); ar.alpha_composite(k, (max(0, pos[0] - k.width // 2), max(0, pos[1] - k.height // 2)))
ar.crop((0, 0, 262, 300)); ar = ar.crop((0, 0, 262, 300)); ar.crop(ar.getbbox()).save(A + "arrow_gold.png")
print("ok")
