#!/usr/bin/env python3
"""Whole surfaces painted flat (no Blender): the wall DANIEL & ELENA in three states and the plastic of the painters. python3 flat.py [names|plastic|ghost]"""
import os, sys, math, random
import kit_paths; os.environ['HIT_WORK_MONEY'] = kit_paths.WORK; sys.path.insert(0, kit_paths.MONEY)
import numpy as np, art as A
from PIL import Image, ImageDraw, ImageFont, ImageFilter
SET = os.path.dirname(os.path.dirname(os.path.abspath(__file__))); TEX = SET + '/tex/'; SRC = kit_paths.WORK + '/src/'; F5 = kit_paths.WORK + '/fonts/'
os.makedirs(TEX, exist_ok=True); step, fr = A.step, A.fractal
BLUE = np.array((58, 82, 114.)); CREAM = np.array((198, 186, 158.)); LIME = np.array((208, 207, 199.))
def g2(a, r):
    """soft: gaussian of r pixels"""
    if not r: return a
    p = int(r * 3) + 1; b = np.pad(a, p, mode='edge'); f = np.fft.rfft2(b); y = np.fft.fftfreq(b.shape[0])[:, None]; x = np.fft.rfftfreq(b.shape[1])[None]; return np.fft.irfft2(f * np.exp(-2 * (math.pi * r) ** 2 * (x * x + y * y)), b.shape)[p:-p, p:-p].astype('float32')


save = lambda a, n: Image.fromarray(np.clip(a + .5, 0, 255).astype('uint8')).save(TEX + n + '.png', optimize=True)


def normal(h, k):
    """height -> normal picture (y up, like the other sets)"""
    gx = (np.roll(h, -1, 1) - np.roll(h, 1, 1)) * k; gy = (np.roll(h, -1, 0) - np.roll(h, 1, 0)) * k; n = np.dstack([-gx, gy, np.ones_like(h)]); n /= np.linalg.norm(n, axis=2, keepdims=True); return n * 127.5 + 127.5


def lettering(W, H, size, y=.5, spread=1.0, wob=5, seed=3):
    """DANIEL & ELENA painted on by hand: letters are a printer's, edges are a brush's. Gives back 0..1"""
    im = Image.new('L', (W, H)); d = ImageDraw.Draw(im); f = ImageFont.truetype(F5 + 'AbrilFatface.ttf', int(size)); r = random.Random(seed); s = 'DANIEL & ELENA'; w = sum(d.textlength(c, f) * spread for c in s); x = W / 2 - w / 2
    for c in s: d.text((x, H * y + r.uniform(-.012, .012) * size), c, font=f, fill=255, anchor='lm'); x += d.textlength(c, f) * spread
    a = np.asarray(im).astype('float32') / 255; yy, xx = np.mgrid[0:H, 0:W].astype('float32'); dx = (fr(W, H, seed + 1, 6, 5, .5) - .5) * wob * 2; dy = (fr(W, H, seed + 2, 6, 5, .5) - .5) * wob * 2; a = a[np.clip(yy + dy, 0, H - 1).astype(int), np.clip(xx + dx, 0, W - 1).astype(int)]; return g2(a, .9)


def photo(n, kind, W, H, tile):
    im = Image.open(f'{SRC}{n}/{kind}'); im = im.convert('L') if kind.startswith('Diff') else im; a = np.asarray(im).astype('float32'); a /= 65535. if a.max() > 256 else 255.; a = np.asarray(Image.fromarray(a, 'F').resize((tile, tile), Image.LANCZOS)); return np.tile(a, (H // tile + 1, W // tile + 1))[:H, :W]


def rubs(W, H, area, n, seed, wide):
    """where a wet cloth went: bows of the arm, side by side. area = (x0, y0, x1, y1) in shares"""
    im = Image.new('L', (W, H)); r = random.Random(seed)
    for i in range(n):
        cx = W * (area[0] + (area[2] - area[0]) * (i + .5) / n) + r.uniform(-30, 30); cy = H * r.uniform(area[1], area[3]); q = Image.new('L', (W, H)); d = ImageDraw.Draw(q); p = []; R = r.uniform(.20, .34) * H; a0 = r.uniform(-.5, .5)
        for k in range(26): t = k / 25; p.append((cx + R * 1.0 * math.sin(t * math.pi * 2.2 + a0) + (t - .5) * W * .05, cy + (t - .5) * H * .62 + R * .35 * math.cos(t * math.pi * 2.2 + a0)))
        d.line(p, fill=r.randint(200, 255), width=int(wide * r.uniform(.8, 1.15)), joint='curve'); im = Image.fromarray(np.maximum(np.asarray(im), np.asarray(q)))
    return np.asarray(im).astype('float32') / 255


def names():
    W, H = 2048, 1024; w, h = 1024, 512       # 12 x 4.5 studs
    L = lettering(W, H, 262, .47, 1.0); ph = photo('worn_plaster_wall', 'Diffuse.jpg', W, H, 1024); ph = ph / ph.mean(); dh = photo('worn_plaster_wall', 'Displacement.png', W, H, 1024); dh = dh - dh.mean(); n1, n2, n3 = fr(W, H, 5, 4, 7), fr(W, H, 6, 10, 6, .7), fr(W, H, 7, 3, 7, .6)
    streak = fr(W, H, 8, 40, 4, .6, sy=14); yy = np.linspace(0, 1, H)[:, None]
    # thin rule and a dot under the name, painted by the same hand
    line = np.zeros((H, W), 'float32'); yb = (H * .74 + 5 * np.sin(np.arange(W) / 170)).astype(int)
    for x in range(int(W * .15), int(W * .85)): line[yb[x] - 5:yb[x] + 5, x] = 1
    L = np.maximum(L, g2(line, 1.2)); worn = step(n2, .20, .34) * step(ph, .72, .86)
    sign = CREAM * (ph[..., None] ** .8) * (.86 + .26 * n1[..., None]); sign = sign * (1 - .35 * (streak * step(yy, .2, 1))[..., None]); a = (L * (.55 + .45 * worn))[..., None]; sign = sign * (1 - a) + BLUE * (.8 + .4 * n1[..., None]) * (ph[..., None] ** .5) * a
    chips = (step(n2 * .6 + (1 - ph) * .5, .52, .60))[..., None]; sign = sign * (1 - chips) + np.array((120, 112, 100.)) * ph[..., None] * chips
    ghost = g2(L, 3); lime = LIME * (.80 + .22 * n1[..., None]) * (ph[..., None] ** .55); brush = fr(W, H, 11, 60, 3, .5, sx=16); lime = lime * (.95 + .10 * brush[..., None]); lime = lime * (1 - ghost[..., None] * np.array((.125, .095, .055)) * (.55 + .9 * n3[..., None])); lime *= (1 - .30 * step(streak, .55, .85) * step(yy, .0, .9))[..., None]
    grime = step(yy + .3 * (n3 - .5), .80, 1.05)[..., None]; dirt = np.array((96, 88, 74.))
    def out(name, k, wetness=0):        # k = how much limewash is still there
        c = sign * (1 - k[..., None]) + lime * k[..., None]; e = np.abs(np.gradient(g2(k, 1.0))[0]) + np.abs(np.gradient(g2(k, 1.0))[1]); c = c * (1 - np.clip(e * 1.2, 0, .22))[..., None]; c = c * (1 - .55 * grime) + dirt * .55 * grime; pic = Image.fromarray(np.clip(c, 0, 255).astype('uint8')).resize((w, h), Image.LANCZOS); pic.save(f'{TEX}P5_Name{name}_C.png', optimize=True); print(name, round(float(k.mean()), 2))
    full = 1 - .45 * step(n2 * .7 + n3 * .3, .70, .78); out('Painted', full)
    cloth = fr(W, H, 13, 90, 3, .6, sx=.25, sy=.25)
    def wiped(areas, seed, rest):
        m = np.zeros((H, W), 'float32')
        for i, (ar, n, wd) in enumerate(areas): m = np.maximum(m, rubs(W, H, ar, n, seed + i, wd))
        m = g2(m, 7); m = step(m + (cloth - .5) * .55 + (n2 - .5) * .35, .38, .62); hold = step(1 - ph, .10, .26); left = full * (1 - m) + m * (rest + .55 * hold * (n2 > .45) + .30 * step(cloth, .62, .75)); return np.clip(left, 0, 1)
    half = wiped([((.12, .36, .56, .60), 5, 150)], 40, .20); out('Half', half)
    smear = step(fr(W, H, 15, 18, 4, .6, sx=7), .60, .80) * .30
    read = wiped([((.05, .30, .95, .55), 10, 215), ((.07, .5, .93, .74), 9, 190)], 60, .07); read = np.clip(read * (1 - .5 * step(L, .1, .6)) + smear * .5 * (1 - L), 0, 1); out('Readable', read)
    # one relief for all three: plaster, brush, a hair of thickness at the letters
    hh = dh * 9 + L * .55 + brush * .25 + n2 * .6; N = normal(np.asarray(Image.fromarray(hh.astype('float32'), 'F').resize((w, h), Image.LANCZOS)), .55); save(N, 'P5_NamePainted_N')
    ro = np.clip(.80 + .10 * (n2 - .5) - .08 * g2(L, 2), 0, 1); Image.fromarray((np.asarray(Image.fromarray(ro.astype('float32'), 'F').resize((512, 256))) * 255).astype('uint8')).save(TEX + 'P5_NamePainted_R.png', optimize=True)


def ghost():
    """the name under the white of the shop front: a picture for the bake (alpha = how far it comes through)"""
    W, H = 2400, 330; L = lettering(W, H, 236, .5, 1.12, 5, 9); n = fr(W, H, 21, 5, 7); q = fr(W, H, 22, 24, 5, .7); al = g2(L, 1.5) * (.26 + .42 * step(n, .35, .75)); al = np.maximum(al, L * step(q * .6 + n * .4, .64, .69) * .95); a = np.zeros((H, W, 4)); a[..., :3] = BLUE * 1.02; a[..., 3] = al * 255; Image.fromarray(np.clip(a, 0, 255).astype('uint8')).save(A.ART + '/ghost.png')


def whitewash():
    """window of a closed shop: chalk white rubbed on from the inside in circles, thin places show the dark room"""
    W, H = 1100, 760; r = random.Random(17); t = np.zeros((H, W), 'float32'); yy, xx = np.mgrid[0:H, 0:W].astype('float32')
    for _ in range(120):
        cx, cy, R = r.uniform(-40, W + 40), r.uniform(-40, H + 40), r.uniform(60, 130); d = np.hypot(xx - cx, (yy - cy) * 1.1) + 14 * np.sin(np.arctan2(yy - cy, xx - cx) * 3 + cx); ring = np.exp(-((d - R) / 26) ** 2) * (.7 + .3 * np.sin(d * .55)); t = np.maximum(t * .985, ring * r.uniform(.6, 1))
    n = fr(W, H, 18, 6, 6); k = np.clip(.52 + .5 * t * (.6 + .7 * n), 0, 1)[..., None]; c = np.array((44, 48, 52.)) * (1 - k) + np.array((196, 197, 190.)) * k; Image.fromarray(np.dstack([np.clip(c, 0, 255), np.full((H, W), 255)]).astype('uint8')).save(A.ART + '/whitewash.png')


def folds(W, H):
    """height of the hanging sheet, 0..1, long folds that wander and die out"""
    yy, xx = np.mgrid[0:H, 0:W].astype('float32'); u = xx / W; v = yy / H; a = fr(W, H, 31, 3, 3, .5, sy=6); s = np.zeros((H, W), 'float32')
    for f, k, p in ((5, 1, .4), (9, .55, 2.1), (16, .30, 4.0), (29, .14, 1.0)): s += k * (1 - np.abs(np.sin(math.pi * f * (u + .05 * (a - .5) * (1 + v)) + p))) ** 2.2
    s += .35 * step(fr(W, H, 32, 7, 5, .6), .55, .8); return s / s.max()


def plastic():
    W = H = 1024; h = folds(W, H); n = fr(W, H, 33, 5, 7); q = fr(W, H, 34, 30, 5, .7); v = np.linspace(0, 1, H)[:, None] * np.ones((1, W)); r = random.Random(35)
    al = .30 + .42 * step(h, .30, .95) + .10 * (n - .5) + .30 * step(v + .12 * (n - .5), .84, 1.0); c = np.array((176, 184, 186.)) * (.74 + .42 * h[..., None]) * (.92 + .16 * n[..., None]); dust = step(v + .2 * (n - .5), .72, 1.0)[..., None] * .6; c = c * (1 - dust) + np.array((150, 143, 128.)) * dust
    sp = Image.new('L', (W * 2, H * 2)); d = ImageDraw.Draw(sp)      # splashes of the white paint that covered the name
    for _ in range(26):
        x, y, R = r.uniform(0, W * 2), H * 2 * r.betavariate(2, 1.6), r.uniform(5, 30)
        for _ in range(r.randint(3, 12)): a = r.uniform(0, 6.3); e = R * r.uniform(.2, 2.6); s = R * r.uniform(.1, .5); d.ellipse((x + e * math.cos(a) - s, y + e * math.sin(a) - s, x + e * math.cos(a) + s, y + e * math.sin(a) + s), fill=255)
        d.ellipse((x - R * .6, y - R * .7, x + R * .6, y + R * .7), fill=255)
        if r.random() < .7: d.line((x, y, x + r.uniform(-3, 3), y + r.uniform(60, 320)), fill=255, width=r.randint(4, 9))
    s = np.asarray(sp.resize((W, H), Image.LANCZOS)).astype('float32') / 255; al = np.maximum(al, s * .97); c = c * (1 - s[..., None]) + np.array((214, 212, 202.)) * s[..., None]
    top = step(v, .012, .006)[..., None]; c = c * (1 - top) + np.array((168, 150, 104.)) * top; al = np.maximum(al, top[..., 0] * .98)       # tape along the upper edge
    al = np.clip(al, .16, .98); save(np.dstack([c, al * 255]), 'P5_Plastic_C'); save(normal(g2(h, 1.5) * 30 + q * .6, .28), 'P5_Plastic_N'); save((.24 + .22 * n + .4 * dust[..., 0] + .3 * s)[::2, ::2] * 255, 'P5_Plastic_R')


if __name__ == '__main__':
    for n in sys.argv[1:] or ('names', 'ghost', 'whitewash', 'plastic'): globals()[n]()
