#!/usr/bin/env python3
"""all pictures of Map_Church (assets/files/Church_*): photo surfaces (CC0, sources.py) toned for this church, dirt with alpha, the leaded glass, the papers of the parish.
    python3 surfaces.py [name ..]     then the new ones go into the table of assets by themselves"""
import math, random, sys
from pathlib import Path
import numpy as np
from PIL import Image, ImageDraw, ImageFilter, ImageFont

sys.dont_write_bytecode = True
HERE = Path(__file__).resolve().parent
CH1 = HERE.parents[2]
sys.path.insert(0, str(HERE)); sys.path.insert(0, str(CH1 / "tools"))
from sources import SRC
OUT = CH1 / "assets/files"
made = []


def load(n, k, size=1024):
    im = Image.open(f"{SRC}/{n}/{k}.jpg").convert("RGB" if k != "Rough" and k != "AO" else "L")
    return np.asarray(im.resize((size, size), Image.LANCZOS), np.float32) / 255


def save(name, a, mode="jpg"):
    a = np.clip(a * 255 + .5, 0, 255).astype(np.uint8)
    p = OUT / f"{name}.{mode}"
    Image.fromarray(a).save(p, **(dict(quality=91, subsampling=0) if mode == "jpg" else dict(optimize=True)))
    made.append(p)


def noise(size, cells, seed, octaves=4):
    """soft tiling noise 0..1"""
    r = np.random.default_rng(seed); out = np.zeros((size, size), np.float32); amp, total = 1, 0
    for o in range(octaves):
        c = cells * 2 ** o
        g = r.random((c, c), np.float32); x = np.arange(size) * c / size; i = x.astype(int); f = x - i; f = f * f * (3 - 2 * f); j = (i + 1) % c
        row = g[i][:, i] * (1 - f)[None] + g[i][:, j] * f[None]; row2 = g[j][:, i] * (1 - f)[None] + g[j][:, j] * f[None]
        out += amp * (row * (1 - f)[:, None] + row2 * f[:, None]); total += amp; amp *= .5
    return out / total


def step(a, b, x):
    t = np.clip((x - a) / (b - a), 0, 1); return t * t * (3 - 2 * t)


def surface(name, src, mean, size=1024, contrast=1.0, keep=.25, rough=(.6, .9), bump=1.0, spots=None, seed=1, big=.10, ao=.6):
    """photo -> the colour `mean` (0..255) with the light and dark of the photo; keep = how much of its own colour stays; rough = darkest..brightest of the roughness"""
    c = load(src, "Diffuse", size); l = c.mean(2, keepdims=True); m = np.array(mean, np.float32) / 255
    blur = np.asarray(Image.fromarray((l[..., 0] * 255).astype(np.uint8)).filter(ImageFilter.GaussianBlur(size / 7)), np.float32)[..., None] / 255
    d = (l / np.maximum(blur, .02)) ** contrast  # without the big light and dark of the photo: no visible repeat
    tone = c / np.maximum(l, .02); tone = 1 + (tone / tone.mean((0, 1)) - 1) * keep
    n = noise(size, 3, seed)[..., None]
    a = m * d * tone * (1 - big + 2 * big * n)
    try:
        a *= 1 - ao * (1 - load(src, "AO", size)[..., None])
    except FileNotFoundError:
        pass
    r = load(src, "Rough", size); r = (r - r.min()) / max(1e-3, r.max() - r.min()); r = rough[0] + (rough[1] - rough[0]) * r
    if spots:
        a, r = spots(a, r, size)
    N = load(src, "nor_gl", size) * 2 - 1; N[..., :2] *= bump; N /= np.linalg.norm(N, axis=2, keepdims=True)
    save(f"Church_{name}_C", a); save(f"Church_{name}_N", N * .5 + .5); save(f"Church_{name}_R", np.asarray(Image.fromarray((r * 255).astype(np.uint8)).resize((512, 512), Image.LANCZOS), np.float32) / 255)


# ---- what makes them this church
def lime(a, r, s):  # painted over again and again, by whoever had a brush: broad square patches in slightly other whites, fine cracks of the photo stay
    rnd = random.Random(4); im = Image.new("L", (s, s), 128); d = ImageDraw.Draw(im)
    for _ in range(16):
        x, y, w, h = rnd.randrange(s), rnd.randrange(s), rnd.randint(70, 240), rnd.randint(60, 300)
        for ox in (-s, 0, s):
            for oy in (-s, 0, s):
                d.rounded_rectangle((x + ox, y + oy, x + ox + w, y + oy + h), 14, fill=rnd.choice((112, 118, 138, 146)))
    p = np.asarray(im.filter(ImageFilter.GaussianBlur(5)), np.float32)[..., None] / 128
    st = np.asarray(Image.fromarray((np.random.default_rng(8).random((s, s)) * 255).astype(np.uint8)).filter(ImageFilter.BoxBlur(0)).resize((s, s)), np.float32) / 255
    st = np.apply_along_axis(lambda v: np.convolve(np.r_[v[-24:], v, v[:24]], np.ones(49) / 49, "valid"), 1, st)[..., None]  # strokes of the brush
    g = step(.56, .74, noise(s, 4, 31))[..., None]
    return a * (1 + (p - 1) * .55) * (1 + (st - .5) * .55) * (1 - g * np.array((.05, .06, .10), np.float32)), r


def dado(a, r, s):  # oxblood paint, rubbed pale at the height of shoulders and bags, flaked down to the lime
    f = step(.60, .66, noise(s, 5, 12) * .75 + noise(s, 24, 13, 3) * .25)[..., None]
    edge = step(.565, .60, noise(s, 5, 12) * .75 + noise(s, 24, 13, 3) * .25)[..., None] - f
    rub = noise(s, 6, 14)[..., None]
    a = a * (1 - edge * .35) * (.88 + .3 * rub)
    return a * (1 - f) + f * np.array((.47, .44, .39), np.float32) * (.7 + .5 * noise(s, 16, 15)[..., None]), r * (1 - f[..., 0]) + .92 * f[..., 0]


def floor(a, r, s):  # every slab its own grey; dirt in the joints
    k = noise(s, 5, 44)[..., None]
    return a * np.array((1.0, 1.0, 1.0), np.float32) * (.9 + .2 * k), r


def wet(a, r, s):  # rain stands between the stones
    w = noise(s, 4, 71); m = step(.45, .7, w)
    return a * (1 - .28 * m[..., None]), r * (1 - .5 * m)


def boards(a, r, s):
    return a * (.8 + .4 * noise(s, 3, 9)[..., None]), r


SURF = {
    "Lime": dict(src="white_plaster_02", mean=(192, 188, 176), contrast=.55, keep=.35, rough=(.74, .95), bump=.55, spots=lime, seed=3),
    "Dado": dict(src="red_plaster_weathered", mean=(74, 54, 48), contrast=1.2, keep=.15, rough=(.45, .8), bump=1.0, spots=dado, seed=5),
    "Floor": dict(src="large_floor_tiles_02", mean=(118, 113, 104), contrast=1.1, keep=.35, rough=(.42, .85), bump=.9, spots=floor, seed=6, big=.14),
    "Cobble": dict(src="cobblestone_floor_08", mean=(92, 95, 98), contrast=1.0, keep=.4, rough=(.22, .7), bump=1.0, spots=wet, seed=7),
    "Oak": dict(src="wood_table_worn", mean=(58, 46, 37), contrast=1.25, keep=.15, rough=(.38, .72), bump=1.0, seed=8, big=.12),
    "Boards": dict(src="roof_planks", mean=(74, 60, 48), contrast=1.0, keep=.15, rough=(.7, .95), bump=1.0, spots=boards, seed=9),
    "Tiles": dict(src="clay_roof_tiles_02", mean=(94, 66, 56), contrast=.9, keep=.2, rough=(.35, .8), bump=1.0, seed=10),
    "Stone": dict(src="white_plaster_02", mean=(146, 141, 128), contrast=1.2, keep=.25, rough=(.7, .95), bump=.9, seed=11),
    "Outside": dict(src="worn_mossy_plasterwall", mean=(132, 132, 125), contrast=.72, keep=.3, rough=(.4, .85), bump=1.0, seed=12),
}


# ---- dirt with alpha
def rgba(col, al):
    s = al.shape; c = np.broadcast_to(np.asarray(col, np.float32) / 255 if np.ndim(col) == 1 else col, (*s, 3)); return np.concatenate([c, np.clip(al, 0, 1)[..., None]], 2)


def fractal_line(n, seed, amp, cells=4):
    return (noise(n, cells, seed, 3)[0] - .5) * 2 * amp


def damp():  # water climbs out of the ground: grey-green under it, a pale salt line on top. tiles sideways
    w, h = 1024, 512; y = np.arange(h)[::-1, None] / h  # 0 = foot
    line = .50 + fractal_line(w, 3, .34, 4)[None]; n = np.tile(noise(512, 6, 21), (1, 2)); q = line + (n - .5) * .16 - y
    body = step(0, .05, q) * (.20 + .5 * step(0, .5, q)) * (.7 + .6 * n) * step(0, .02, y + .01)
    salt = np.exp(-((q - .03) / .035) ** 2) * step(.35, .75, n) * .8
    c = np.array((62, 62, 52), np.float32) / 255 * np.ones((h, w, 1), np.float32); c = c * (1 - salt[..., None]) + salt[..., None] * np.array((208, 204, 192), np.float32) / 255
    save("Church_Damp", rgba(c, np.maximum(body * .72, salt * .5)), "png")


def leak():  # rain that found its way: runs from the top, thin and long
    w, h = 512, 1024; a = np.zeros((h, w), np.float32); r = random.Random(6); y = np.arange(h) / h
    for i in range(34):
        x0 = r.gauss(w / 2, 70); wd = r.uniform(2, 13); ln = r.uniform(.25, .98); k = r.uniform(.12, .5); xs = np.arange(w)
        drift = np.cumsum(np.random.default_rng(i).normal(0, .35, h)); fade = np.clip(1 - y / ln, 0, 1) ** .6
        a = np.maximum(a, np.exp(-((xs[None] - (x0 + drift)[:, None]) / wd) ** 2) * (fade * k)[:, None])
    a += np.exp(-((np.arange(w) - w / 2) / 95) ** 2)[None] * (np.clip(1 - y / .16, 0, 1) ** 2 * .55)[:, None]
    a *= .75 + .5 * np.tile(noise(512, 10, 7), (2, 1))
    save("Church_Leak", rgba((72, 56, 38), a), "png")


def soot():  # years of candles: black smoke on lime, strongest low, thin arms going up
    s = 512; y = np.arange(s)[::-1, None] / s; x = (np.arange(s) / s - .5)[None]; n = noise(s, 5, 55); n2 = noise(s, 14, 56)
    a = np.exp(-(x / (.30 + .10 * (1 - y))) ** 4) * (1 - y) ** 1.3 * (.45 + .9 * n) * (.7 + .6 * n2) * step(0, .10, y)
    a *= step(.5, .38, np.abs(x) + (n - .5) * .1)
    save("Church_Soot", rgba((26, 23, 20), a * .95), "png")


def blob():  # what makes a thing stand on the floor
    s = 256; g = np.abs((np.arange(s) + .5) / s * 2 - 1); d = np.maximum(np.maximum(g[None], g[:, None]), ((g[None] ** 5 + g[:, None] ** 5) ** .2)); a = step(1.0, .55, d)
    save("Church_Blob", rgba((10, 9, 9), a * .8), "png")


def worn():  # the way of eighty years: paler and smoother in the middle of the slabs, tiles along v
    s = 512; x = np.abs((np.arange(s) + .5) / s * 2 - 1)[None]; n = noise(s, 5, 91); n2 = noise(s, 26, 92, 3)
    a = step(1.0, .15, x + (n - .5) * .7) * (.30 + .55 * n2)
    save("Church_Worn", rgba((190, 182, 166), a * .62), "png")


def steps():  # wet shoes: one woman, short steps, she came in from the rain and went to the third row. One picture = two steps
    s = 512; im = Image.new("L", (256, s), 0); d = ImageDraw.Draw(im)
    for cx, cy, t in ((82, 120, -7), (174, 376, 8)):
        sh = Image.new("L", (256, s), 0); q = ImageDraw.Draw(sh)
        q.ellipse((cx - 21, cy - 56, cx + 21, cy + 18), fill=255); q.rounded_rectangle((cx - 15, cy + 34, cx + 15, cy + 62), 10, fill=255); im.paste(255, (0, 0), sh.rotate(t, center=(cx, cy)))
    a = np.asarray(im.filter(ImageFilter.GaussianBlur(3)), np.float32) / 255; n = noise(512, 18, 66)[:, :256]; a *= .45 + .8 * step(.3, .6, n)
    r = random.Random(3); im = Image.new("L", (256, s), 0); d = ImageDraw.Draw(im)
    for _ in range(26):
        x, y, k = r.randrange(20, 236), r.randrange(s), r.uniform(1.5, 5); d.ellipse((x - k, y - k, x + k, y + k), fill=200)
    a = np.maximum(a, np.asarray(im.filter(ImageFilter.GaussianBlur(1)), np.float32) / 255 * .8)
    save("Church_Steps", rgba((24, 24, 27), a * .7), "png")


def pool():  # wet patch under the open door and round the bucket
    s = 512; g = (np.arange(s) + .5) / s * 2 - 1; d = np.hypot(g[None], g[:, None]) + (noise(s, 4, 33) - .5) * .75; a = step(.72, .62, d) * .62 + step(.95, .6, d) * .18
    save("Church_Pool", rgba((22, 23, 26), a), "png")


def ghost():  # a picture hung here for years: the wall behind it stayed white
    s = 256; im = Image.new("L", (s, s), 0); ImageDraw.Draw(im).rounded_rectangle((34, 26, 222, 230), 3, fill=255); a = np.asarray(im.filter(ImageFilter.GaussianBlur(2.2)), np.float32) / 255
    im = Image.new("L", (s, s), 0); ImageDraw.Draw(im).rectangle((24, 14, 232, 240), fill=255); o = np.asarray(im.filter(ImageFilter.GaussianBlur(9)), np.float32) / 255
    c = np.where(a[..., None] > .5, np.array((226, 221, 206), np.float32), np.array((70, 62, 50), np.float32)) / 255
    save("Church_Ghost", rgba(c, np.where(a > .5, a * .42, np.clip(o - a, 0, 1) * .4) * (.7 + .5 * noise(s, 6, 3))), "png")


# ---- glass: old, pale, most panes nearly without colour; the few new ones are what was cheap. Layout of the kit: three windows side by side, 320 wide from x 8, 348, 688
def glass():
    C = Image.new("RGB", (1024, 1024), (12, 13, 15)); H = Image.new("L", (1024, 1024), 128); R = Image.new("L", (1024, 1024), 70); r = random.Random(17)
    pale = [(118, 126, 128), (126, 131, 128), (108, 117, 121), (134, 136, 128), (112, 120, 116), (122, 128, 134)]
    for w in range(3):
        k = 2; W, HH = 320 * k, 1024 * k; im = Image.new("RGB", (W, HH), (120, 126, 128)); hi = Image.new("L", (W, HH), 128); d = ImageDraw.Draw(im); dh = ImageDraw.Draw(hi)
        nx = 4; ny = 15 if w != 1 else 12; pw, ph = W / nx, HH / ny; shift = pw / 2 if w == 2 else 0
        for j in range(-1, ny + 1):
            for i in range(-1, nx + 1):
                x = i * pw + (shift if j % 2 else 0); y = j * ph; c = r.choice(pale); q = r.random()
                if w == 0:  # A: lozenges
                    y = j * ph; p = [(x + pw / 2, y - ph / 2), (x + pw, y + ph / 2), (x + pw / 2, y + ph * 1.5), (x, y + ph / 2)] if j % 2 else [(x, y - ph / 2), (x + pw / 2, y + ph / 2), (x, y + ph * 1.5), (x - pw / 2, y + ph / 2)]
                else:
                    p = [(x, y), (x + pw, y), (x + pw, y + ph), (x, y + ph)]
                if q < .05: c = (92, 104, 96)      # greenish pane from another house
                elif q < .085: c = (146, 138, 116)  # straw
                elif q < .10: c = (74, 80, 86)      # wood behind it, the glass is gone
                f = r.uniform(.82, 1.12); d.polygon(p, fill=tuple(int(v * f) for v in c)); dh.polygon(p, fill=r.randint(112, 146))
                for a, b in zip(p, p[1:] + p[:1]):
                    m = ((a[0] + b[0]) / 2 + r.uniform(-1.5, 1.5), (a[1] + b[1]) / 2 + r.uniform(-1.5, 1.5)); d.line((a, m, b), fill=(26, 27, 28), width=9); dh.line((a, m, b), fill=230, width=9)
        for j in range(1, 6):  # iron bars
            y = HH * j / 6; d.line((0, y, W, y), fill=(16, 16, 17), width=15); dh.line((0, y, W, y), fill=255, width=15)
        a = np.asarray(im.resize((320, 1024), Image.LANCZOS), np.float32) / 255; s = 1024
        run = noise(s, 40, 90 + w, 2)[:, :320]; run = np.apply_along_axis(lambda v: np.convolve(np.r_[v[-60:], v, v[:60]], np.ones(121) / 121, "valid"), 0, run); run = (run - run.mean()) / run.std()  # dirt that rain has washed into stripes
        low = np.linspace(1.12, .74, 1024)[:, None]; a = a * np.clip(1 + run * .10, .7, 1.3)[..., None] * low[..., None] * (.86 + .28 * noise(s, 5, 70 + w)[:, :320, None])
        x0 = 8 + w * 340; C.paste(Image.fromarray((np.clip(a, 0, 1) * 255).astype(np.uint8)), (x0, 0)); H.paste(hi.resize((320, 1024), Image.LANCZOS), (x0, 0))
    h = np.asarray(H.filter(ImageFilter.GaussianBlur(1.5)), np.float32) / 255 + noise(1024, 60, 5, 2) * .05
    gx, gy = np.roll(h, 1, 1) - np.roll(h, -1, 1), np.roll(h, 1, 0) - np.roll(h, -1, 0); N = np.stack([gx * 3, -gy * 3, np.ones_like(h)], 2); N /= np.linalg.norm(N, axis=2, keepdims=True)
    save("Church_Glass_C", np.asarray(C, np.float32) / 255); save("Church_Glass_N", N * .5 + .5); save("Church_Glass_R", np.asarray(R, np.float32)[::2, ::2] / 255)


# ---- papers: what a poor parish writes down. 4 x 3 fields of 256
HAND = "/usr/share/fonts/truetype/liberation/LiberationSerif-Italic.ttf"; TYPE = "/usr/share/fonts/truetype/liberation/LiberationMono-Bold.ttf"; SANS = "/usr/share/fonts/truetype/liberation/LiberationSans-Bold.ttf"
def papers():
    S = 1024; im = Image.new("RGBA", (S, 768), (0, 0, 0, 0)); r = random.Random(5)
    P = [("SOUP\nTHURSDAY\n12 to 2", SANS, 44, (216, 208, 184), "bring a bowl"), ("CLEANING\nMon  Ines\nTue  Pilar\nWed  -\nThu  Ines\nFri  Teo\nSat  Pilar", TYPE, 24, (206, 204, 194), ""), ("The roof.\nWe need 40\nmore tiles.\nWho can\nclimb?", HAND, 34, (198, 188, 150), "ask at the shelf"), ("LIGHT\nONE COIN", SANS, 40, (190, 182, 160), "ask for change"),
         ("Bucket full?\nYou saw it,\nyou empty it.", HAND, 36, (212, 208, 196), ""), ("TAKE\nWHAT YOU\nNEED", SANS, 42, (186, 170, 136), "leave what you can"), ("Found\none glove\none key\none umbrella", TYPE, 26, (204, 198, 178), ""), ("Big door\nstays shut.\nUse the\nside.", HAND, 38, (196, 192, 180), ""),
         ("14\n203\n77", SANS, 74, (178, 172, 156), ""), ("LAMP PAID\nI I I I  I I I I\nI I I I  I I", TYPE, 26, (210, 204, 184), "since May"), ("Choir\nneeds a\nlow voice", HAND, 38, (190, 200, 196), ""), ("BUS 9\nlast 22:40", SANS, 38, (200, 200, 200), "from the bridge")]
    for i, (t, f, z, c, foot) in enumerate(P):
        pg = Image.new("RGBA", (244, 244), (0, 0, 0, 0)); d = ImageDraw.Draw(pg); w, h = r.choice(((176, 232), (200, 210), (230, 180))); x0, y0 = (244 - w) // 2, (244 - h) // 2; h = max(h, 232 if t.count("\n") > 4 else h); y0 = (244 - h) // 2
        d.polygon([(x0 + r.randint(0, 3), y0 + r.randint(0, 3)), (x0 + w - r.randint(0, 3), y0 + r.randint(0, 3)), (x0 + w - r.randint(0, 9), y0 + h - r.randint(0, 3)), (x0 + r.randint(0, 3), y0 + h - r.randint(0, 9))], fill=c + (255,))
        ink = r.choice(((30, 34, 60), (32, 30, 28), (84, 30, 26))); font = ImageFont.truetype(f, z); y = y0 + 16
        while max(d.textlength(q, font=font) for q in t.split("\n")) > w - 18: z -= 1; font = ImageFont.truetype(f, z)
        lines = t.split("\n"); gap = min(z * 1.18, (h - 40) / len(lines)); y = y0 + (h - gap * len(lines) - (20 if foot else 0)) / 2
        for q in lines: d.text((x0 + (w - d.textlength(q, font=font)) / 2 + r.uniform(-3, 3), y + r.uniform(-1, 1)), q, font=font, fill=ink + (225,)); y += gap
        if foot: g = ImageFont.truetype(HAND, 21); d.text((x0 + (w - d.textlength(foot, font=g)) / 2, y + 2), foot, font=g, fill=ink + (210,))
        d.ellipse((x0 + w / 2 - 4, y0 + 5, x0 + w / 2 + 4, y0 + 13), fill=(120, 60, 50, 255)); im.paste(pg, (i % 4 * 256 + 6, i // 4 * 256 + 6))
    a = np.asarray(im, np.float32) / 255; n = np.concatenate([noise(1024, 8, 2)], 0)[:768]; f = np.asarray(Image.fromarray((a[..., 3] * 255).astype(np.uint8)).filter(ImageFilter.GaussianBlur(9)), np.float32) / 255
    a = a.copy(); a[..., :3] *= ((.72 + .42 * n) * (.62 + .38 * np.clip(f * 1.4 - .3, 0, 1)))[..., None]
    p = OUT / "Church_Papers.png"; Image.fromarray((np.clip(a, 0, 1) * 255).astype(np.uint8)).save(p, optimize=True); made.append(p)


EXTRA = dict(damp=damp, leak=leak, soot=soot, blob=blob, worn=worn, steps=steps, pool=pool, ghost=ghost, glass=glass, papers=papers)
if __name__ == "__main__":
    go = sys.argv[1:]
    for n, k in SURF.items():
        if not go or n in go: surface(n, **k); print(n, flush=True)
    for n, f in EXTRA.items():
        if not go or n in go: f(); print(n, flush=True)
    import assets
    for l in assets.add(made): print(l)
