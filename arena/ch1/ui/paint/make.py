"""real paint, chips and paper -> the parts of the new UI (all sources CC0 scans from ambientCG)"""
import glob, os
import numpy as np
from PIL import Image, ImageFilter, ImageOps
D = os.path.dirname(os.path.abspath(__file__)) + "/"
A = D + "a/"
os.makedirs(A, exist_ok=True)
rng = np.random.default_rng(7)
def grey(p, size=None):
    im = Image.open(glob.glob(D + p)[0]).convert("L")
    return np.asarray(im.resize(size, Image.LANCZOS) if size else im, float) / 255
def rgba(color, alpha, shade=None):
    h, w = alpha.shape
    o = np.zeros((h, w, 4), np.uint8)
    for i in range(3):
        o[..., i] = np.clip(color[i] * (shade if shade is not None else 1), 0, 255)
    o[..., 3] = np.clip(alpha * 255, 0, 255)
    return Image.fromarray(o)
GOLD, BONE, RED, BLACK = (214, 158, 38), (236, 230, 216), (150, 26, 24), (10, 9, 9)
# ---- one dab of paint: under the buttons
s = grey("t/Smear001/*Roughness.jpg")
s = s[120:900, 40:960]
alpha = np.clip((s - 0.06) * 3.2, 0, 1)
shade = 0.72 + 0.5 * s
for n, (rot, flip) in enumerate(((0, 0), (90, 0), (180, 1), (270, 1), (24, 0), (-35, 1))):
    for name, col, k in (("dark", BLACK, 1), ("red", RED, 1.12), ("gold", GOLD, 1.0)):
        im = rgba(col, alpha, shade * k if name != "dark" else 1 + s * 1.4)
        if flip: im = ImageOps.mirror(im)
        im = im.rotate(rot, expand=True, resample=Image.BICUBIC)
        im.crop(im.getbbox()).resize((360, 340), Image.LANCZOS).save(A + f"dab_{name}{n}.png")
# ---- a long stroke: behind a line of words and behind the chosen word
long_ = np.asarray(Image.fromarray((s * 255).astype(np.uint8)).resize((1500, 260), Image.LANCZOS), float) / 255
al = np.clip((long_ - 0.05) * 3.4, 0, 1)
rgba(BLACK, al, 1 + long_ * 1.5).save(A + "long_dark.png")
rgba(GOLD, al, 0.72 + 0.5 * long_).save(A + "long_gold.png")
rgba(RED, al, 0.8 + 0.5 * long_).save(A + "long_red.png")
# ---- thin strokes one by one: under a word, the loading line
t = grey("t/Smear005/*Color.jpg")
for n, (y0, y1, x0, x1) in enumerate(((120, 190, 90, 540), (530, 610, 100, 960), (620, 690, 20, 820), (680, 760, 20, 640), (750, 850, 40, 760))):
    c = t[y0:y1, x0:x1]
    for name, col in (("gold", GOLD), ("bone", BONE), ("red", RED)):
        rgba(col, np.clip((c - 0.1) * 2.6, 0, 1), 0.8 + 0.3 * c).save(A + f"line_{name}{n}.png")
# ---- chips of car paint: a mask that eats the big letters
chip = grey("t/PaintedMetal004/*Opacity.jpg", (1400, 1400))
dirt = grey("t/SurfaceImperfections001/*Color.jpg", (1400, 1400))
eat = np.clip(1 - np.clip((chip - 0.16) * 3.4, 0, 1) - np.clip((dirt - 0.52) * 2.2, 0, 0.55), 0, 1)
rgba((255, 255, 255), eat).save(A + "chips.png")
less = np.clip(1 - np.clip((chip - 0.42) * 2.2, 0, 0.9) - np.clip((dirt - 0.5) * 1.6, 0, 0.35), 0, 1)
rgba((255, 255, 255), less).save(A + "chips_small.png")
# ---- paper torn by hand: ragged line, white fibres along it, creases of the scan
def ragged(n, amp, rough=0.62):
    x = np.zeros(n); f = 2
    while f < n:
        pts = rng.normal(size=f + 2); x += np.interp(np.linspace(0, f, n), np.arange(f + 2), pts) * amp; amp *= rough; f *= 2
    return x
crease = grey("t/Paper003/*Color.jpg", (1800, 1800)); crease = (crease - crease.mean()) / crease.std()
fibre = grey("t/Paper001/*Roughness.jpg", (1800, 1800)); fibre = (fibre - fibre.mean()) / fibre.std()
def paper(w, h, color, sides, name, amp=16, slant=0, rim=9):
    yy, xx = np.mgrid[0:h, 0:w]
    dist = np.full((h, w), 1e9); inner = np.full((h, w), 1e9)
    for side in sides:
        n = h if side in "lr" else w
        a, b = ragged(n, amp), np.abs(ragged(n, rim * 0.55)) + rim * 0.5
        lean = np.linspace(0, slant, n) if side == "r" else 0
        m = 34 + a + lean
        e = {"l": xx - m[:, None], "r": (w - 1 - xx) - m[:, None], "t": yy - m[None, :], "b": (h - 1 - yy) - m[None, :]} if False else None
        d = (xx - m[:, None]) if side == "l" else ((w - 1 - xx) - m[:, None]) if side == "r" else (yy - m[None, :]) if side == "t" else ((h - 1 - yy) - m[None, :])
        i = d - (b[:, None] if side in "lr" else b[None, :])
        dist, inner = np.minimum(dist, d), np.minimum(inner, i)
    al, face = np.clip(dist + 0.5, 0, 1), np.clip(inner + 0.5, 0, 1)
    tex = 1 + 0.045 * crease[:h, :w] + 0.035 * fibre[:h, :w]
    white = np.array((226, 221, 208))
    o = np.zeros((h, w, 4), np.uint8)
    for i in range(3):
        o[..., i] = np.clip((color[i] * face + white[i] * (1 - face)) * tex, 0, 255)
    o[..., 3] = al * 255
    Image.fromarray(o).save(A + name)
paper(860, 900, GOLD, "r", "slab_gold.png", slant=250)
paper(860, 900, (17, 16, 16), "r", "slab_dark.png", slant=-90)
paper(1792, 330, (17, 16, 16), "tb", "band_dark.png", amp=9)
# ---- photos: black and white, hard light, grain. The torn ones get their own ragged edge
def photo(src, name, c=1.5, lift=0.0, torn=None, crop=None, blur=0, k=1.0, top=98.5):
    im = Image.open(D + src).convert("RGB")
    if crop: im = im.crop(crop)
    if torn: im = im.resize(torn, Image.LANCZOS)
    if blur: im = im.filter(ImageFilter.GaussianBlur(blur))
    a = np.asarray(im, float) / 255
    g = a[..., 0] * 0.42 + a[..., 1] * 0.42 + a[..., 2] * 0.16
    lo, hi = np.percentile(g, 2), np.percentile(g, top)
    g = np.clip((g - lo) / (hi - lo), 0, 1); g = np.clip((g - 0.5) * c + 0.5 + lift, 0, 1); g = g * g * (3 - 2 * g)
    h, w = g.shape
    n = rng.normal(size=(h // 2 + 1, w // 2 + 1)); n = np.asarray(Image.fromarray(n.astype(np.float32)).resize((w, h), Image.BICUBIC))
    g = np.clip(g * k + n * 0.045 * (0.35 + g), 0, 1)
    yy, xx = np.mgrid[-1:1:h * 1j, -1:1:w * 1j]
    g *= 1 - 0.38 * np.clip(xx ** 2 * 0.8 + yy ** 2 * 0.9 - 0.25, 0, 1)
    o = np.zeros((h, w, 4), np.uint8)
    for i, t in enumerate((1.0, 0.975, 0.93)): o[..., i] = np.clip(8 + g * 240 * t, 0, 255)
    o[..., 3] = 255
    if torn:
        d = np.full((h, w), 1e9); yy, xx = np.mgrid[0:h, 0:w]
        for v in (xx - (12 + ragged(h, 6))[:, None], (w - 1 - xx) - (12 + ragged(h, 6))[:, None], yy - (12 + ragged(w, 6))[None, :], (h - 1 - yy) - (12 + ragged(w, 6))[None, :]): d = np.minimum(d, v)
        rimw = 5 + 2.2 * np.abs(crease[:h, :w]); f = np.clip(d - rimw, 0, 1)
        for i, t in enumerate((226, 221, 208)): o[..., i] = o[..., i] * f + t * (1 - f)
        o[..., 3] = np.clip(d + 0.5, 0, 1) * 255
    Image.fromarray(o).save(A + name)
N = "../newui/bg/"
photo(N + "gang.jpg", "bw_gang.png", 1.45)
photo(N + "gang.jpg", "bw_vargo.png", 1.5, torn=(700, 470), crop=(700, 160, 1400, 630))
photo(N + "shopn.jpg", "bw_shop.png", 1.15, 0.12, top=99.9)
photo(N + "shopn.jpg", "bw_shop_torn.png", 1.15, 0.13, torn=(1120, 474), crop=(300, 90, 1500, 598), top=99.9)
photo(N + "shopn.jpg", "bw_shop_wide.png", 1.15, 0.13, torn=(1790, 420), crop=(100, 90, 1700, 465), top=99.9)
photo(N + "gun.jpg", "bw_gun.png", 1.3, blur=7, k=0.5)
photo(N + "marco.jpg", "bw_marco.png", 1.5, torn=(620, 470), crop=(560, 200, 1240, 716))
for k in ("1a", "1b", "1c", "2a", "2b"):  # the strip behind the talking: his approved one, black
    im = np.asarray(Image.open(D + f"bg/Ui_Say{k}.png").convert("RGBA")).copy(); im[..., :3] = (8, 7, 7); im[..., 3] = (im[..., 3] * 0.86).astype(np.uint8); Image.fromarray(im).save(A + f"say{k}.png")
print(len(os.listdir(A)), "parts")
