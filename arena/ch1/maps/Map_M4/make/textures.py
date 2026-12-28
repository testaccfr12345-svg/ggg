#!/usr/bin/env python3
"""Pictures of the garage: python3 textures.py SRC. Writes assets/files/M4_*.jpg/png and make/cells.json (places in the two sheets).
SRC = folder with the CC0 pictures of Poly Haven (concrete_floor_worn_001, concrete_wall_007, wood_textured_concrete, painted_concrete: Diffuse nor_gl Rough 1k)."""
import json, math, random, sys
from pathlib import Path
import numpy as np
from PIL import Image, ImageDraw, ImageFont, ImageFilter
HERE = Path(__file__).resolve().parent; CH1 = HERE.parents[2]; OUT = CH1 / 'assets/files'; SRC = Path(sys.argv[1]); FONT = str(CH1.parents[1] / 'arena/ui/mockups/Oswald.ttf')
N = 1024; rng = np.random.default_rng(4)


def noise(scale, seed, n=N, ax=1.0, ay=1.0, beta=2.0):
    """seamless clouds, mean 0, spread 1. scale = size of the biggest blob in pictures' widths"""
    r = np.random.default_rng(seed); f = np.fft.fftfreq(n) * n; u, v = np.meshgrid(f * ay, f * ax); k = np.hypot(u, v); k0 = 1 / scale
    a = np.where(k >= .5, 1 / np.maximum(k, k0) ** beta, 0) * (k > 0); q = np.fft.ifft2(np.fft.fft2(r.normal(size=(n, n))) * a).real; return (q - q.mean()) / q.std()


step = lambda x, a, b: np.clip((x - a) / (b - a), 0, 1) ** 2 * (3 - 2 * np.clip((x - a) / (b - a), 0, 1))
def load(n, k, grey=False): return np.asarray(Image.open(SRC / n / (k + '.jpg')).convert('L' if grey else 'RGB').resize((N, N))).astype(float)
def tone(a, mean, sat=.15, con=1.0):
    """photo -> wanted middle colour, its own light and dark kept"""
    l = a @ [.3, .59, .11]; m = l.mean(); rel = (a / a.mean((0, 1))) * sat + (l / m)[..., None] * (1 - sat); return np.clip(np.array(mean) * (1 + (rel - 1) * con), 0, 255)
def norm(h, k):
    """height (px) -> normal picture (GL: green up), seamless"""
    dx = (np.roll(h, -1, 1) - np.roll(h, 1, 1)) * k; dy = (np.roll(h, 1, 0) - np.roll(h, -1, 0)) * k; return np.stack([-dx, -dy, np.ones_like(h)], -1)
def mixn(photo, add, k=1.0):
    p = photo / 127.5 - 1; q = np.stack([p[..., 0] * k + add[..., 0], p[..., 1] * k + add[..., 1], p[..., 2]], -1); q /= np.linalg.norm(q, axis=-1, keepdims=True); return (q + 1) * 127.5
def save(name, c, n, r):
    Image.fromarray(np.clip(c, 0, 255).astype(np.uint8)).save(OUT / f'M4_{name}_C.jpg', quality=90); Image.fromarray(np.clip(n, 0, 255).astype(np.uint8)).save(OUT / f'M4_{name}_N.jpg', quality=90)
    Image.fromarray(np.clip(r * 255, 0, 255).astype(np.uint8)).resize((512, 512)).save(OUT / f'M4_{name}_R.png', optimize=True); print(name, c.mean((0, 1)).round(), round(float(r.mean()), 2))


yy, xx = np.mgrid[0:N, 0:N] / N
blob, blob2, fine = noise(.5, 1), noise(.25, 2, beta=1.6), noise(.05, 3, beta=1.2)
# ---- floor of the deck: power-trowelled concrete, polished by tyres, damp in clouds
c = tone(load('concrete_floor_worn_001', 'Diffuse'), (122, 127, 125), .1, 1.9); damp = step(blob + .35 * blob2, .1, 1.5); c *= (1 + .07 * blob2)[..., None]; c *= (1 - .30 * damp)[..., None]
speck = step(fine + .3 * blob2, 2.0, 2.8); c = c * (1 - .35 * speck[..., None])
j = np.zeros((N, N)); w = 2.6
for s, a in ((0, xx), (0, yy)): d = np.minimum(np.abs(a - .5), 1) * N + noise(.2, 7) * .5; j = np.maximum(j, 1 - step(d, w * .4, w))     # saw cuts, filled with dirt
c *= (1 - .55 * j)[..., None]; r = load('concrete_floor_worn_001', 'Rough', True) / 255; r = .50 + (r - r.mean()) * .6 - .27 * damp + .05 * blob2 + .3 * j
save('Floor', c, mixn(load('concrete_floor_worn_001', 'nor_gl'), norm(-j * 1.6, .5), .8), np.clip(r, .16, .9))
# ---- the way of the cars, wet from the ramp: darker, smooth, grooves across against sliding
c = tone(load('concrete_floor_worn_001', 'Diffuse'), (80, 87, 90), .1, 1.6); c *= (1 + .10 * blob2)[..., None]; wet = step(blob2 + .6 * blob, -.5, .9)
g = .5 + .5 * np.cos(yy * 2 * np.pi * 14); g = step(g + .05 * fine, .80, .97); c *= (1 - .42 * g)[..., None]; c *= (1 - .16 * wet)[..., None]
save('Ramp', c, mixn(load('concrete_floor_worn_001', 'nor_gl'), norm(-g * 3.0, .5), .6), np.clip(.44 - .30 * wet + .05 * fine * .5 + .12 * g, .10, .8))
# ---- walls: cast against steel panels, joints, holes of the ties, water that ran out of them
a = load('concrete_wall_007', 'Diffuse'); c = tone(a, (150, 156, 152), .12, 1.35); c *= (1 + .07 * blob)[..., None]; h = np.zeros((N, N))
for v in (0, .5): d = np.abs((yy - v + .5) % 1 - .5) * N; q = 1 - step(d + .6 * noise(.1, 9), 1.5, 4.5); h -= q; c *= (1 - .38 * q)[..., None]
for v in (0,): d = np.abs((xx - v + .5) % 1 - .5) * N; q = 1 - step(d + .6 * noise(.1, 8), 1.5, 4.5); h -= q; c *= (1 - .38 * q)[..., None]
run = noise(.16, 11, ax=1, ay=.06, beta=1.5)
for hx in (.25, .75):
    for hy in (.12, .38, .62, .88):
        d = np.hypot(xx - hx, yy - hy) * N; q = 1 - step(d, 7, 11); h -= 2 * q; c *= (1 - .6 * q)[..., None]; rim = (1 - step(np.abs(d - 13), 2, 6)) * .10; c *= (1 + rim)[..., None]
        s = np.clip(1 - np.abs(xx - hx) * N / (9 + 5 * rng.random()), 0, 1) * step(yy, hy, hy + .012) * (1 - step(yy, hy + .05, hy + .10 + .13 * rng.random())); c *= (1 - .34 * s)[..., None]
c *= (1 - .16 * step(run, .5, 2))[..., None]; r = load('concrete_wall_007', 'Rough', True) / 255
save('Wall', c, mixn(load('concrete_wall_007', 'nor_gl'), norm(h * 1.6, .5), .9), np.clip(.72 + (r - r.mean()) * .6 - .14 * step(run, .5, 2), .35, .95))
# ---- ceiling: cast against boards, white lime where the joints weep
a = load('wood_textured_concrete', 'Diffuse'); c = tone(a, (140, 146, 143), .1, 1.6); h = np.zeros((N, N)); k = 7; cell = np.floor(xx * k); t = rng.normal(size=k)[cell.astype(int) % k]; c *= (1 + .05 * t)[..., None]
d = np.abs((xx * k + .5) % 1 - .5) / k * N; q = 1 - step(d, 1.2, 3.6); h -= q; c *= (1 - .35 * q)[..., None]; lime = step(noise(.2, 21, ax=1, ay=.3, beta=1.5), 1.5, 2.4) * .35; c = c * (1 - lime[..., None]) + np.array((186, 190, 182)) * lime[..., None]
c *= (1 - .22 * step(blob, .6, 1.8))[..., None]; save('Ceil', c, mixn(load('wood_textured_concrete', 'nor_gl'), norm(h * 1.8, .5), .8), np.clip(.8 - .2 * step(blob, .6, 1.8), .4, .95))
# ---- the green paint up to the height of a door handle: many layers, chipped by doors and bumpers
a = load('painted_concrete', 'Diffuse'); s = a[..., 1] - a[..., 0]; g = step(s / s.std(), .3, 1.1)[..., None]; l = (a @ [.3, .59, .11]); l = (l / l.mean())[..., None]
c = np.array((66, 86, 79)) * np.clip(1 + (l - 1) * .30, .6, 1.18) * g + np.array((146, 150, 143)) * (1 + (l - 1) * .45) * (1 - g); c *= (1 + .06 * blob)[..., None]; r = .42 + .3 * (1 - g[..., 0]) + .05 * blob2
save('Band', c, load('painted_concrete', 'nor_gl'), np.clip(r, .25, .95))

# ================================================================= two sheets with alpha: paint and dirt
CELLS = {}
def sheet(): return np.zeros((N, N, 4))
def put(S, name, x, y, pic, tag):
    h, w = pic.shape[:2]; assert x + w <= N and y + h <= N, (name, x, y, w, h); S[y:y + h, x:x + w] = pic; CELLS[name] = [tag, x + 1, y + 1, x + w - 1, y + h - 1]
def rgba(al, col, var=None):
    q = np.zeros((*al.shape, 4)); q[..., :3] = np.array(col) if var is None else np.clip(np.array(col) * var[..., None], 0, 255); q[..., 3] = np.clip(al, 0, 1) * 255; return q
def crop(a, w, h, s=0): r = np.random.default_rng(s); x, y = r.integers(0, N - w + 1), r.integers(0, N - h + 1); return a[y:y + h, x:x + w]
WEAR = noise(.12, 31, beta=1.3) + .35 * noise(.02, 32, beta=.8); LONG = noise(.3, 33, ax=.15, ay=1, beta=1.2)
def paint(mask, seed, worn=.0, col=(206, 210, 198)):
    """old stencil paint: worn through where wheels run, thin at the edges of the sprayer"""
    h, w = mask.shape; e = crop(WEAR, w, h, seed); keep = 1 - step(e, 1.25 - worn, 1.75 - worn); thin = .80 + .20 * step(-e, -1, 1); return rgba(mask * keep * thin * .95, col, 1 + .05 * crop(blob2, w, h, seed))
def words(text, w, h, size, stencil=True, gap=0):
    im = Image.new('L', (w * 2, h * 2)); d = ImageDraw.Draw(im); f = ImageFont.truetype(FONT, size * 2)
    try: f.set_variation_by_axes([700])
    except Exception: pass
    b = d.textbbox((0, 0), text, font=f); d.text((w - (b[0] + b[2]) / 2, h - (b[1] + b[3]) / 2), text, font=f, fill=255)
    if stencil:      # the bridges of the sheet of tin
        y = h; d.rectangle((0, y - 5, w * 2, y + 5), fill=0) if len(text) == 1 else None
    im = im.filter(ImageFilter.GaussianBlur(1.6)); return np.asarray(im.resize((w, h), Image.LANCZOS)).astype(float) / 255


S = sheet()
for i in range(10): put(S, f'd{i}', i * 102, 0, paint(words(str(i), 102, 150, 118), 40 + i, .25 if i in (3, 5, 9) else .05), 'P')
for i, q in enumerate('ABCD'): put(S, q, i * 102, 150, paint(words(q, 102, 150, 118), 60 + i, .2), 'P')
put(S, 'slow', 408, 150, paint(words('SLOW', 300, 150, 112, False), 70, .30), 'P'); put(S, 'out', 708, 150, paint(words('WAY OUT', 316, 100, 74, False), 71, .1), 'P')
put(S, 'moved', 0, 300, paint(words('WE MOVE THE CARS', 560, 96, 68, False), 72, .25, (196, 202, 188)), 'P'); put(S, 'clear', 560, 300, paint(words('KEEP CLEAR', 400, 96, 72, False), 73, .3, (206, 172, 78)), 'P')
def shape(w, h, poly): im = Image.new('L', (w * 2, h * 2)); d = ImageDraw.Draw(im); [d.polygon([(x * w * 2, y * h * 2) for x, y in p], fill=255) for p in poly]; return np.asarray(im.filter(ImageFilter.GaussianBlur(2)).resize((w, h), Image.LANCZOS)).astype(float) / 255
put(S, 'arrow', 0, 400, paint(shape(150, 300, [[(.5, .01), (.98, .36), (.66, .36), (.66, .99), (.34, .99), (.34, .36), (.02, .36)]]), 80, .25), 'P')
put(S, 'turn', 150, 400, paint(shape(200, 300, [[(.12, .99), (.12, .42), (.30, .27), (.62, .27), (.62, .10), (.98, .40), (.62, .70), (.62, .53), (.40, .53), (.38, .56), (.38, .99)]]), 81, .2), 'P')
hz = ((np.mgrid[0:96, 0:512][1] + np.mgrid[0:96, 0:512][0]) % 96 < 48).astype(float); e = crop(WEAR, 512, 96, 3); q = rgba((1 - step(e, 1.0, 1.5)) * .96, (196, 160, 52)); q[hz < .5, :3] = (30, 31, 32); put(S, 'hazard', 350, 400, q, 'P')
put(S, 'line', 350, 500, paint(np.pad(np.ones((26, 660)), 3), 82, .15), 'P'); put(S, 'lineb', 350, 536, paint(np.pad(np.ones((26, 660)), 3), 83, .75), 'P'); put(S, 'yellow', 350, 572, paint(np.pad(np.ones((26, 660)), 3), 84, .4, (200, 160, 60)), 'P')
u = np.mgrid[0:250, 0:400]; put(S, 'hatch', 350, 608, paint((((u[1] + u[0]) % 70) < 32).astype(float), 85, .35, (200, 160, 60)), 'P')
put(S, 'two', 752, 608, paint(words('2', 270, 410, 330, False), 86, -.05), 'P')
put(S, 'two2', 0, 704, paint(words('2', 200, 300, 236), 87, .1), 'P')
# a chalk stroke for every car the men have moved tonight, five and five
im = Image.new('L', (300, 120)); d = ImageDraw.Draw(im); R = random.Random(3); x = 14
for n in range(17):
    if n % 5 == 4: d.line((x - 58 + R.randint(-3, 3), 82 + R.randint(-6, 6), x - 2, 30 + R.randint(-6, 6)), fill=230, width=4); x += 14
    else: d.line((x + R.randint(-3, 3), 24 + R.randint(-5, 5), x + R.randint(-3, 3), 92 + R.randint(-6, 6)), fill=235, width=4); x += 14
m = np.asarray(im.filter(ImageFilter.GaussianBlur(.8))).astype(float) / 255 * np.clip(.75 + .35 * crop(fine, 300, 120, 1), 0, 1); put(S, 'tally', 350, 880, rgba(m, (222, 224, 218)), 'P')
put(S, 'pmark', 660, 880, paint(words('P', 90, 130, 104), 88, .2), 'P')
Image.fromarray(S.astype(np.uint8), 'RGBA').save(OUT / 'M4_Paint_C.png', optimize=True)

S = sheet(); DARK, LIME, RUST = (30, 32, 32), (196, 200, 190), (110, 62, 36)
def fall(w, h, seed, end=.7, ax=1.0, thr=.2):
    """what runs down a wall: strong at the top, thin fingers below"""
    n = crop(noise(.10, seed, ax=ax, ay=.05, beta=1.4), w, h, seed); y = np.linspace(0, 1, h)[:, None]; x = np.linspace(-1, 1, w)[None]; a = step(n + .5 - y * 1.9 / end * .8, thr, thr + 1.4); return a * (1 - x ** 6) * (1 - step(y, .82, 1)) * step(y, 0, .02)
put(S, 'drip', 0, 0, rgba(fall(256, 400, 41) * .72, DARK), 'D'); put(S, 'drip2', 256, 0, rgba(fall(256, 400, 42, 1.0) * .55, DARK), 'D'); put(S, 'lime', 512, 0, rgba(fall(128, 400, 43, .8) * .65, LIME), 'D'); put(S, 'rust', 640, 0, rgba(fall(128, 400, 44, .8) * .8, RUST), 'D')
def spot(w, h, seed, k=1.0, edge=False):
    y, x = np.mgrid[0:h, 0:w]; d = np.hypot((x / w - .5) * 2, (y / h - .5) * 2); n = crop(noise(.3, seed, beta=1.7), w, h, seed); q = d + .20 * n; a = 1 - step(q, .55, .78); a *= 1 - step(d, .85, .98)
    if edge: a = a * .35 + np.exp(-((q - .62) / .035) ** 2) * .8 * (1 - step(d, .85, .98))
    return a * k
put(S, 'damp', 768, 0, rgba(spot(256, 256, 51, .55), (24, 28, 30)), 'D'); put(S, 'ring', 768, 256, rgba(spot(256, 256, 52, .75, True), (52, 48, 40)), 'D')
put(S, 'oil', 768, 512, rgba(spot(256, 256, 53, .85) * np.clip(.75 + .3 * crop(noise(.08, 54), 256, 256), 0, 1), (18, 17, 17)), 'D')
def tread(w, h, seed, k=.62):
    """the way of one tyre: four ribs, stronger and weaker"""
    y, x = np.mgrid[0:h, 0:w]; u = x / w; rib = step(np.sin(u * math.pi) , .05, .5) * (.72 + .28 * np.sign(np.sin(u * 2 * math.pi * 3.5 + .6))); n = crop(noise(.25, seed, ax=1, ay=.25, beta=1.5), w, h, seed) if h <= N else 0
    return rib * np.clip(.62 + .34 * n, 0, 1) * k * step(y / h, 0, .10) * (1 - step(y / h, .88, 1))
put(S, 'track', 0, 400, rgba(tread(64, 600, 61), (20, 21, 22)), 'D'); put(S, 'wet', 64, 400, rgba(tread(64, 600, 62, .70), (26, 32, 36)), 'D')
y, x = np.mgrid[0:384, 0:384] / 384.; r = np.hypot(x, y); a = np.zeros((384, 384)); th = np.arctan2(y, x) / (math.pi / 2)      # a quarter turn, both wheels
for r0 in (.52, .90): u = np.clip((r - r0 + .035) / .07, 0, 1); a = np.maximum(a, np.where((u > 0) & (u < 1), np.sin(u * math.pi) ** .4 * (.75 + .25 * np.sign(np.sin(u * 21))), 0))
a *= step(th, .02, .18) * (1 - step(th, .80, .98)) * np.clip(.6 + .35 * noise(.3, 63, 384), 0, 1) * .6; put(S, 'arc', 128, 400, rgba(a, (20, 21, 22)), 'D')
q = noise(.5, 64, ax=.06, ay=1, beta=1.2)[:96, :640]; yb = np.linspace(-1, 1, 96)[:, None]; xb = np.linspace(-1, 1, 640)[None]; put(S, 'scuff', 128, 784, rgba(step(q + .35 - 1.6 * np.abs(yb) ** 2, .1, 1.1) * (1 - np.abs(xb) ** 8) * .62, (26, 27, 28)), 'D')
def crack(w, h, seed):
    im = Image.new('L', (w * 2, h * 2)); d = ImageDraw.Draw(im); R = random.Random(seed)
    def go(x, y, a, l, t):
        while l > 0 and 6 < x < w * 2 - 6 and 6 < y < h * 2 - 6: s = R.uniform(6, 16); a += R.uniform(-.5, .5); a *= .9; nx, ny = x + math.cos(a) * s, y + math.sin(a) * s; d.line((x, y, nx, ny), fill=255, width=max(1, int(t * R.uniform(.6, 1.3)))); x, y = nx, ny; l -= s; (go(x, y, a + R.choice((-1, 1)) * R.uniform(.5, 1), l * R.uniform(.2, .5), t * .6) if R.random() < .10 and t > 1.3 else None)
    go(10, h, 0, w * 2, 4); return np.asarray(im.filter(ImageFilter.GaussianBlur(1.0)).resize((w, h), Image.LANCZOS)).astype(float) / 255
put(S, 'crack', 128, 880, rgba(crack(512, 128, 5) * .85, (22, 23, 23)), 'D')
def foot(w, h):      # one wet shoe
    y, x = np.mgrid[0:h, 0:w]; u = (x / w - .5) * 2; v = y / h; wide = np.where(v < .55, .86 * np.sqrt(np.clip(1 - ((v - .30) / .31) ** 2, 0, 1)) , .60 * np.sqrt(np.clip(1 - ((v - .80) / .19) ** 2, 0, 1))); bridge = ((v > .5) & (v < .68)) * .42; a = 1 - step(np.abs(u), np.maximum(wide, bridge) - .12, np.maximum(wide, bridge)); return a * np.clip(.7 + .3 * noise(.4, 71, 128)[:h, :w], 0, 1)
put(S, 'foot', 640, 880, rgba(foot(52, 128) * .62, (22, 27, 31)), 'D')
def ghost(w, h):     # where a car has stood for years: clean floor, a rim of dust, four tyres, one drop of oil
    y, x = np.mgrid[0:h, 0:w]; u, v = (x / w - .5) * 2, (y / h - .5) * 2; d = np.maximum(np.abs(u) ** 1.2, np.abs(v)) + .05 * noise(.2, 72)[:h, :w]; rim = np.exp(-((d - .84) / .07) ** 2); q = rgba(rim * .55, (170, 166, 152))
    for sx in (-1, 1):
        for sy in (-1, 1): t = np.exp(-(((u - sx * .60) / .13) ** 4 + ((v - sy * .56) / .075) ** 4)); al = np.maximum(q[..., 3], t * 190); q[t > .3, :3] = (24, 24, 25); q[..., 3] = al
    return q
put(S, 'ghost', 832, 768, ghost(192, 256), 'D')
def paper(w, h, seed, head):
    im = Image.new('L', (w, h), 226); d = ImageDraw.Draw(im); R = random.Random(seed); d.rectangle((10, 10, w - 10, 10 + head), fill=40); y = head + 24
    while y < h - 14: d.line((12, y, w - 12 - R.choice((0, 0, 10, 40)), y), fill=120, width=3); y += 9
    a = np.asarray(im).astype(float) * (1 + .05 * noise(.3, seed, 128)[:h, :w]); q = np.ones((h, w, 4)) * 255; q[..., :3] = a[..., None] * np.array((.96, .95, .88)); return q
for i, (hd) in enumerate((22, 40, 12)): put(S, f'paper{i}', 512 + i * 84, 640, paper(80, 108, i, hd), 'D')
Image.fromarray(np.clip(S, 0, 255).astype(np.uint8), 'RGBA').save(OUT / 'M4_Dirt_C.png', optimize=True)
json.dump(CELLS, open(HERE / 'cells.json', 'w'), indent=0)
