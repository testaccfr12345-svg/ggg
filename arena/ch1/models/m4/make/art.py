#!/usr/bin/env python3
"""Pictures drawn by us (plates, letters, dial, ticket, notes): baked into the big pictures as decals or used as alpha sheets. python3 art.py [name ..]
Fonts: Carlito, Liberation, Kalam (OFL)."""
import math, os, random, subprocess, sys
import numpy as np
from PIL import Image, ImageChops, ImageDraw, ImageFilter, ImageFont
WORK = os.environ.get('HIT_WORK_M4', '/tmp/claude-0/s/397983799441/scratchpad/work_models/m4'); ART = WORK + '/art'; os.makedirs(ART, exist_ok=True)
TEX = os.path.dirname(os.path.dirname(os.path.abspath(__file__))) + '/tex'
_F = {}


def font(name, size):
    if name not in _F: _F[name] = subprocess.run(['fc-match', '-f', '%{file}', name], capture_output=True, text=True).stdout
    return ImageFont.truetype(_F[name], int(size))


BOLD, SANS, MONO, SERIF = 'Carlito:bold', 'Liberation Sans:bold', 'Liberation Mono:bold', 'Liberation Serif:bold'
DO = {}
def art(f): DO[f.__name__] = f; return f
def new(w, h, col=(0, 0, 0, 0)): return Image.new('RGBA', (w, h), col)
def save(im, n): im.save(f'{ART}/{n}.png'); print(n, im.size)
def text(d, xy, t, f, col, sp=0, anchor='mm'):
    """letters with own spacing"""
    w = sum(d.textlength(c, font=f) for c in t) + sp * (len(t) - 1); x = xy[0] - (w / 2 if anchor[0] == 'm' else 0)
    for c in t: d.text((x, xy[1]), c, font=f, fill=col, anchor='l' + anchor[1]); x += d.textlength(c, font=f) + sp
    return w


def fractal(w, h, seed, first=4, octaves=7, rough=.6):
    g = np.random.default_rng(seed); t = np.zeros((h, w), np.float32); k = 1
    for i in range(octaves):
        n = first * 2 ** i; a = g.random((max(2, min(h, n * h // max(w, h) + 1)), max(2, min(w, n * w // max(w, h) + 1))), np.float32); t += k * np.asarray(Image.fromarray(a).resize((w, h), Image.BICUBIC)); k *= rough
    t -= t.min(); return t / t.max()


def eat(im, seed, share, fine=24, soft=.05):
    """paint that has come off in flakes: takes alpha away"""
    a = np.asarray(im).copy().astype(np.float32); n = fractal(im.width, im.height, seed, fine, 5, .75); q = np.quantile(n, share) if share else -1; a[..., 3] *= np.clip((n - q) / soft, 0, 1); return Image.fromarray(a.astype(np.uint8), 'RGBA')


@art
def scratch():
    """scratches for all metal and paint, the picture repeats (same as in set money)"""
    n = 1024; k = 2; im = Image.new('L', (n * k, n * k)); d = ImageDraw.Draw(im); r = random.Random(8); N = n * k
    def line(x, y, a, l, w, c):
        p = []; b = r.uniform(-.25, .25)
        for i in range(9): q = i / 8; p.append((x + l * q * math.cos(a + b * q), y + l * q * math.sin(a + b * q)))
        for ox in (-N, 0, N):
            for oy in (-N, 0, N):
                if any(-9 < px + ox < N + 9 and -9 < py + oy < N + 9 for px, py in p): d.line([(px + ox, py + oy) for px, py in p], fill=c, width=w)
    for i in range(420): line(r.random() * N, r.random() * N, r.uniform(0, math.tau), 20 + 500 * r.random() ** 4, r.choice((1, 2, 2, 3)), r.randint(50, 180))
    for i in range(16):
        x, y, a, l = r.random() * N, r.random() * N, r.uniform(0, math.tau), r.uniform(120, 620)
        for j in range(r.randint(3, 8)): line(x + r.uniform(-26, 26), y + r.uniform(-26, 26), a + r.uniform(-.05, .05), l * r.uniform(.5, 1), r.choice((1, 2, 3, 4)), r.randint(90, 255))
    for i in range(500): x, y = r.random() * N, r.random() * N; m = r.choice((1, 1, 2, 2, 3, 5)); d.ellipse([x - m, y - m * r.uniform(.5, 1), x + m, y + m], fill=r.randint(80, 255))
    im = im.resize((n, n), Image.LANCZOS); im.convert('RGB').save(f'{ART}/scratch.png'); print('scratch', im.size)


# one sheet for everything glued on the three cars. cell = (x, y, w, h) in 1024 (from the top)
CELLS = {'plateH': (8, 8, 328, 88), 'plateW': (344, 8, 328, 88), 'plateD': (680, 8, 328, 88), 'ice': (8, 104, 632, 300), 'ghost': (8, 412, 632, 210), 'keyed': (8, 632, 1008, 90), 'plateW2': (8, 936, 250, 67), 'plateD2': (264, 936, 250, 67), 'streakA': (652, 104, 116, 300), 'streakB': (780, 104, 116, 300), 'round': (908, 104, 108, 108), 'permit': (908, 220, 108, 140), 'rub': (652, 412, 364, 210), 'moon': (8, 730, 500, 200), 'leaf': (520, 730, 240, 286), 'chips': (770, 730, 246, 286)}


@art
def carmarks():
    S = new(1024, 1024); r = random.Random(4)
    def put(n, im): x, y, w, h = CELLS[n]; S.paste(im.resize((w, h), Image.LANCZOS), (x, y))
    for n, t, ground, ink, low in (('plateH', 'KLD 417', (226, 224, 206), (28, 58, 44), 'COAST STATE'), ('plateW', '60 BFR 2', (222, 224, 222), (34, 38, 66), 'COAST STATE'), ('plateD', 'TR 88 146', (206, 184, 92), (30, 30, 30), 'COMMERCIAL'), ('plateW2', '41 HMN 7', (222, 224, 222), (34, 38, 66), 'COAST STATE'), ('plateD2', 'TR 51 903', (206, 184, 92), (30, 30, 30), 'COMMERCIAL')):
        im = new(1312, 352); d = ImageDraw.Draw(im); d.rounded_rectangle([6, 6, 1306, 346], 40, fill=(*ground, 255), outline=(*ink, 255), width=12); text(d, (656, 170), t, font(BOLD, 285 if len(t) < 9 else 245), (*ink, 255), 16); text(d, (656, 308), low, font(BOLD, 52), (*ink, 255), 14); text(d, (656, 40), 'HOLLIS HARBOUR' if not n.startswith('plateD') else 'GOODS', font(BOLD, 38), (*ink, 255), 12)
        [d.ellipse([x - 16, 32, x + 16, 64], fill=(70, 66, 60, 255)) for x in (230, 1082)]; g = fractal(1312, 352, 5 + len(t), 5); a = np.asarray(im).astype(np.float32).copy(); yy = np.linspace(0, 1, 352)[:, None]; k = np.clip(1 - .55 * np.clip(g - .42, 0, 1) - .25 * yy * g, 0, 1); a[..., :3] *= k[..., None]; put(n, Image.fromarray(a.astype(np.uint8), 'RGBA'))
    # ice man: blue on pale paint, a block of ice with a hook, letters painted by hand with a shade
    im = new(1896, 900); d = ImageDraw.Draw(im); B, L = (32, 74, 104, 255), (138, 172, 184, 255)
    f = font(SERIF, 300)
    for o, c in ((12, L), (0, B)): text(d, (990 + o, 250 + o), 'MORALES', f, c, 18)
    f = font(BOLD, 430)
    for o, c in ((14, L), (0, B)): text(d, (1290 + o, 585 + o), 'ICE', f, c, 70)
    p = [(150, 480), (520, 420), (760, 500), (760, 700), (400, 780), (150, 680)]; d.polygon(p, fill=(170, 200, 208, 255)); d.polygon([(150, 480), (520, 420), (760, 500), (400, 575)], fill=(206, 224, 226, 255)); d.polygon([(400, 575), (760, 500), (760, 700), (400, 780)], fill=(128, 166, 180, 255)); d.line(p + [p[0]], fill=B, width=12); d.line([(150, 480), (400, 575), (760, 500)], fill=B, width=12); d.line([(400, 575), (400, 780)], fill=B, width=12)
    for a in ((210, 540, 300, 640), (470, 610, 600, 720), (640, 560, 700, 660)): d.line(a, fill=(236, 244, 244, 255), width=14)
    d.arc([300, 210, 560, 500], 150, 400, fill=B, width=26); d.line([(300, 390), (250, 300), (180, 300)], fill=B, width=26)
    text(d, (948, 848), 'BLOCK & CRUSHED   MARKET ROAD 8', font(BOLD, 86), B, 9); put('ice', eat(im, 3, .10, 30))
    # her car: the letters are gone, only the paint under them has kept its colour, and some glue
    im = new(1264, 420); d = ImageDraw.Draw(im); d.rounded_rectangle([20, 20, 1244, 400], 26, fill=(150, 120, 58, 64)); text(d, (632, 170), 'PRINT & COPY', font(BOLD, 172), (112, 84, 34, 190), 6); text(d, (632, 330), 'CARDS  STAMPS  PAPERS', font(BOLD, 92), (112, 84, 34, 150), 10)
    a = np.asarray(im).astype(np.float32).copy(); n = fractal(1264, 420, 9, 5, 6, .7); a[..., 3] *= np.clip((n - .28) / .3, .12, 1); im = Image.fromarray(a.astype(np.uint8), 'RGBA').filter(ImageFilter.GaussianBlur(1.6)); d = ImageDraw.Draw(im)
    for i in range(26): x, y = r.uniform(60, 1200), r.uniform(60, 370); w = r.uniform(14, 70); d.polygon([(x + w * math.cos(q) * r.uniform(.5, 1), y + w * .35 * math.sin(q) * r.uniform(.5, 1)) for q in np.linspace(0, 6.1, 9)], fill=(96, 88, 74, r.randint(50, 130)))
    put('ghost', im)
    im = new(2016, 180); d = ImageDraw.Draw(im); y = 96; pts = []
    for x in range(20, 2000, 24): y += r.uniform(-5, 5) + (90 - y) * .06; pts.append((x, y))
    for w, c in ((9, (60, 40, 34, 170)), (4, (186, 178, 166, 255))): d.line(pts, fill=c, width=w)
    for q in range(3): x0 = r.uniform(100, 1200); d.line([(x0, 60 + 30 * q), (x0 + r.uniform(200, 700), 70 + 26 * q)], fill=(176, 168, 156, 190), width=2)
    put('keyed', im)
    for n, sd in (('streakA', 11), ('streakB', 23)):   # rust that ran down from a seam
        w, h = 348, 900; q = random.Random(sd); al = np.zeros((h, w), np.float32); xs = np.arange(w)
        for i in range(13): cx = q.uniform(50, 298); wd = q.uniform(6, 26); ln = h * q.uniform(.25, .95); yy = np.arange(h)[:, None]; al = np.maximum(al, np.exp(-((xs - cx - 6 * np.sin(yy / 90 + i)) / (wd * (1 - .6 * yy / h))) ** 2) * np.clip(1 - yy / ln, 0, 1) ** .8 * q.uniform(.4, 1))
        al *= .55 + .6 * fractal(w, h, sd, 8, 6, .7); a = np.zeros((h, w, 4), np.float32); m = np.clip(al * 1.4, 0, 1)[..., None]; a[..., :3] = np.array((116, 74, 46)) * (1 - m) + np.array((66, 40, 28)) * m; a[..., 3] = np.clip(al, 0, 1) * 235; put(n, Image.fromarray(a.astype(np.uint8), 'RGBA'))
    im = new(432, 432); d = ImageDraw.Draw(im); d.ellipse([10, 10, 422, 422], fill=(44, 96, 74, 255)); d.ellipse([40, 40, 392, 392], fill=(214, 212, 196, 255)); text(d, (216, 170), 'TESTED', font(BOLD, 84), (30, 60, 48, 255), 4); text(d, (216, 270), '12', font(BOLD, 150), (30, 60, 48, 255)); put('round', im)
    im = new(432, 560); d = ImageDraw.Draw(im); d.rounded_rectangle([8, 8, 424, 552], 22, fill=(204, 210, 206, 255)); d.rectangle([8, 60, 424, 190], fill=(38, 60, 92, 255)); text(d, (216, 126), 'LEVEL 2', font(BOLD, 104), (226, 226, 214, 255), 3); text(d, (216, 290), 'MONTHLY', font(BOLD, 74), (40, 44, 52, 255), 2); text(d, (216, 410), '0114', font(MONO, 130), (40, 44, 52, 255)); put('permit', im)
    # somebody scraped along a pillar: yellow of the pillar in the scratch
    im = new(1092, 630); d = ImageDraw.Draw(im)
    for i in range(70): y = r.gauss(315, 120); x0 = r.uniform(20, 420); x1 = x0 + r.uniform(150, 620); d.line([(x0, y), (x1, y + r.uniform(-14, 14))], fill=r.choice(((186, 146, 60, 170), (92, 88, 82, 200), (150, 146, 138, 200), (60, 46, 40, 220), (54, 44, 40, 200))), width=r.choice((2, 3, 5, 9, 14)))
    put('rub', eat(im.filter(ImageFilter.GaussianBlur(1)), 31, .22, 20, .2))
    # dust: a hand has leaned on the boot, and half a moon left by a bucket
    w, h = 1000, 572; n = fractal(w, h, 41, 4, 7, .62); a = np.zeros((h, w, 4), np.float32); a[..., :3] = (142, 136, 122); X, Y = np.meshgrid(np.linspace(-1, 1, w), np.linspace(-1, 1, h)); e = np.clip((1 - np.maximum(abs(X), abs(Y))) / .4, 0, 1); al = np.clip((n - .30) * 2.2, 0, 1) * e * 150; a[..., 3] = al; im = Image.fromarray(a.astype(np.uint8), 'RGBA'); m = Image.new('L', (w, h), 255); d = ImageDraw.Draw(m)
    d.ellipse([420, 240, 560, 400], fill=0)
    for i, (dx, dy, l) in enumerate(((-86, -70, 90), (-46, -150, 130), (4, -170, 146), (52, -150, 130))): d.line([(490 + dx * .6, 290 + dy * .35), (490 + dx, 290 + dy - 20)], fill=0, width=34)
    d.line([(560, 330), (640, 280)], fill=0, width=38); im.putalpha(ImageChops.multiply(im.getchannel('A'), m.filter(ImageFilter.GaussianBlur(5)))); put('moon', im)
    im = new(480, 572); d = ImageDraw.Draw(im)
    for i in range(13):
        x, y, a = r.uniform(50, 430), 560 - abs(r.gauss(0, 170)), r.uniform(0, 6.28); l = r.uniform(22, 44); p = [(x + l * math.cos(a) * u + v * math.sin(a), y + l * math.sin(a) * u - v * math.cos(a)) for u, v in ((-1, 0), (-.3, l * .34), (.5, l * .28), (1, 0), (.5, -l * .28), (-.3, -l * .34))]; c = r.choice(((92, 74, 44), (70, 60, 40), (112, 92, 52))); d.polygon(p, fill=(*c, 255)); d.line([p[0], p[3]], fill=(48, 38, 26, 255), width=3)
    put('leaf', im)
    im = new(492, 572); d = ImageDraw.Draw(im)
    for i in range(46): x, y = min(480, max(10, r.gauss(246, 110))), min(560, max(10, r.gauss(400, 110))); m = r.choice((4, 5, 7, 10, 16)); q = [(x + m * r.uniform(.6, 1.2) * math.cos(t), y + m * r.uniform(.6, 1.2) * math.sin(t)) for t in np.linspace(0, 5.6, 7)]; d.polygon(q, fill=(88, 56, 42, 255)); d.line(q[:4], fill=(196, 188, 172, 255), width=2)
    put('chips', im)
    S.save(f'{TEX}/M4_CarMarks_C.png', optimize=True); Image.new('L', (64, 64), 150).save(f'{TEX}/M4_CarMarks_R.png'); print('carmarks')


if __name__ == '__main__':
    for n in sys.argv[1:] or DO: DO[n]()
