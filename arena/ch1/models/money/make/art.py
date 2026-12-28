#!/usr/bin/env python3
"""Pictures drawn by us (signs, dials, notes, keys): they are baked into the big pictures as decals. python3 art.py [name ..]
Only free fonts of the system (OFL): Carlito, Inter, JetBrains Mono, DejaVu."""
import math, os, random, sys
from PIL import Image, ImageDraw, ImageFont, ImageFilter, ImageChops
WORK = os.environ.get('HIT_WORK_MONEY', '/tmp/claude-0/s/397983799441/scratchpad/work_models/money')
ART = WORK + '/art'
os.makedirs(ART, exist_ok=True)
import subprocess
_F = {}


def font(name, size):
    if name not in _F:
        _F[name] = subprocess.run(['fc-match', '-f', '%{file}', name], capture_output=True, text=True).stdout
    return ImageFont.truetype(_F[name], int(size))


CARLITO, INTER, BLACK, MONO = 'Carlito:bold', 'Inter:bold', 'Inter:weight=210', 'JetBrains Mono:bold'
DO = {}


def fractal(w, h, seed, first=4, octaves=7, rough=.6, sx=1, sy=1):
    """cloudy noise 0..1 as an array, sx and sy stretch it"""
    import numpy as np
    g = np.random.default_rng(seed); t = np.zeros((h, w), np.float32); k = 1
    for i in range(octaves):
        n = first * 2 ** i; a = g.random((max(2, min(h, int(n * h / max(w, h) / sy) + 1)), max(2, min(w, int(n * w / max(w, h) / sx) + 1))), np.float32); t += k * np.asarray(Image.fromarray(a).resize((w, h), Image.BICUBIC)); k *= rough
    t -= t.min(); return t / t.max()


def step(v, a, b): import numpy as np; q = np.clip((v - a) / (b - a), 0, 1); return q * q * (3 - 2 * q)
def grey(v): import numpy as np; return Image.fromarray((np.clip(v, 0, 1) * 255 + .5).astype('uint8'))


def art(f): DO[f.__name__] = f; return f
def new(w, h, col=(0, 0, 0, 0)): return Image.new('RGBA', (w, h), col)
def save(im, n): im.save(f'{ART}/{n}.png'); print(n, im.size)


def text(d, xy, s, f, fill, anchor='mm', rot=0, im=None, gap=0):
    """one word, turned or with wider gaps"""
    if gap:
        w = sum(d.textlength(c, f) + gap for c in s) - gap; x = xy[0] - w / 2
        for c in s: d.text((x, xy[1]), c, font=f, fill=fill, anchor='lm'); x += d.textlength(c, f) + gap
        return
    if not rot: d.text(xy, s, font=f, fill=fill, anchor=anchor); return
    n = int(max(d.textlength(s, f), f.size) * 1.6); t = Image.new('L', (n, n)); ImageDraw.Draw(t).text((n / 2, n / 2), s, font=f, fill=255, anchor='mm')
    t = t.rotate(rot, resample=Image.BICUBIC); im.paste(Image.new('RGBA', (n, n), fill), (int(xy[0] - n / 2), int(xy[1] - n / 2)), t)


# ------------------------------------------------------------------ safe
@art
def scratch():
    """scratches for all metal and paint, the picture repeats"""
    n = 1024; k = 2; im = Image.new('L', (n * k, n * k)); d = ImageDraw.Draw(im); r = random.Random(8); N = n * k
    def line(x, y, a, l, w, c):
        p = []; b = r.uniform(-.25, .25)
        for i in range(9): q = i / 8; p.append((x + l * q * math.cos(a + b * q), y + l * q * math.sin(a + b * q)))
        for ox in (-N, 0, N):
            for oy in (-N, 0, N):
                if any(-9 < px + ox < N + 9 and -9 < py + oy < N + 9 for px, py in p): d.line([(px + ox, py + oy) for px, py in p], fill=c, width=w)
    for i in range(420): line(r.random() * N, r.random() * N, r.uniform(0, math.tau), 20 + 500 * r.random() ** 4, r.choice((1, 2, 2, 3)), r.randint(50, 180))
    for i in range(16):   # things that scraped along: some lines side by side
        x, y, a, l = r.random() * N, r.random() * N, r.uniform(0, math.tau), r.uniform(120, 620)
        for j in range(r.randint(3, 8)): line(x + r.uniform(-26, 26), y + r.uniform(-26, 26), a + r.uniform(-.05, .05), l * r.uniform(.5, 1), r.choice((1, 2, 3, 4)), r.randint(90, 255))
    for i in range(500): x, y = r.random() * N, r.random() * N; m = r.choice((1, 1, 2, 2, 3, 5)); d.ellipse([x - m, y - m * r.uniform(.5, 1), x + m, y + m], fill=r.randint(80, 255))
    im = im.resize((n, n), Image.LANCZOS); im.convert('RGB').save(f'{ART}/scratch.png'); print('scratch', im.size)


@art
def dial():
    """100 strokes, a number every 10, 0 at the top, numbers run with the clock"""
    n = 1024; im = new(n, n); d = ImageDraw.Draw(im); c = n / 2; W = (226, 222, 210, 255); f = font(CARLITO, 92)
    for i in range(100):
        a = math.radians(i * 3.6 - 90); r1 = 500; r0 = 424 if i % 10 == 0 else 446 if i % 5 == 0 else 464; w = 9 if i % 10 == 0 else 6 if i % 5 == 0 else 4
        d.line([(c + r0 * math.cos(a), c + r0 * math.sin(a)), (c + r1 * math.cos(a), c + r1 * math.sin(a))], fill=W, width=w)
        if i % 10 == 0: text(d, (c + 366 * math.cos(a), c + 366 * math.sin(a)), str(i), f, W, rot=-(i * 3.6), im=im)
    save(im, 'dial')


@art
def pinstripe():
    """old gold line round the door: thick and thin, corners cut in"""
    w, h = 1000, 1266; im = new(w, h); d = ImageDraw.Draw(im); g = (172, 136, 68, 255)
    def frame(m, k, t):
        p = [(m + k, m), (w - m - k, m), (w - m - k, m + k), (w - m, m + k), (w - m, h - m - k), (w - m - k, h - m - k), (w - m - k, h - m), (m + k, h - m), (m + k, h - m - k), (m, h - m - k), (m, m + k), (m + k, m + k), (m + k, m)]
        d.line(p, fill=g, width=t, joint='curve')
    frame(20, 74, 9); frame(40, 74, 4)
    for x, y in ((20, 20), (w - 20, 20), (20, h - 20), (w - 20, h - 20)):
        sx, sy = (1 if x < w / 2 else -1), (1 if y < h / 2 else -1); cx, cy = x + sx * 34, y + sy * 34
        d.ellipse([cx - 17, cy - 17, cx + 17, cy + 17], outline=g, width=5); d.ellipse([cx - 5, cy - 5, cx + 5, cy + 5], fill=g)
    save(im, 'pinstripe')


@art
def plate():
    """a maker's plate somebody has scratched empty"""
    w, h = 512, 200; im = new(w, h); d = ImageDraw.Draw(im); r = random.Random(4)
    d.rounded_rectangle([14, 14, w - 14, h - 14], 60, outline=(70, 52, 26, 255), width=7)
    for k in (60, 100, 140): d.rectangle([90 + r.randint(0, 50), k - 9, w - 90 - r.randint(0, 60), k + 9], fill=(84, 64, 34, 150))
    for i in range(120): x, y = r.randint(60, w - 120), r.randint(34, h - 34); a = r.uniform(-.4, .3); l = r.randint(40, 150); d.line([(x, y), (x + l * math.cos(a), y + l * math.sin(a))], fill=(206, 176, 112, 235), width=r.choice((2, 3, 5)))
    save(im, 'plate')

# ------------------------------------------------------------------ money: notes of no country. No face, no words, only patterns and a number
def rosette(im, cx, cy, rx, ry, k, col, w=2, turns=1, r0=.35):
    """turned engine pattern: many thin waves laid over each other"""
    d = ImageDraw.Draw(im)
    for j in range(k):
        p = []
        for i in range(0, 721):
            a = math.radians(i / 2 * turns); q = r0 + (1 - r0) * (.5 + .5 * math.sin(a * 12 + j * math.tau / k)) * (.86 + .14 * math.sin(a * 5 - j * math.tau / k)); p.append((cx + rx * q * math.cos(a), cy + ry * q * math.sin(a)))
        d.line(p, fill=col, width=w)


def waves(im, box, n, amp, lam, col, w=2, ph=0):
    d = ImageDraw.Draw(im); x0, y0, x1, y1 = box
    for j in range(n):
        y = y0 + (y1 - y0) * (j + .5) / n; d.line([(x, y + amp * math.sin(x / lam + ph + j * .55) * (1 + .4 * math.sin(x / lam / 3.3 + j))) for x in range(int(x0), int(x1), 6)], fill=col, width=w)


def one_note(num, ink, ink2, paper, seed):
    """1680 x 720"""
    w, h = 1680, 720; im = new(w, h, (*paper, 255)); r = random.Random(seed); d = ImageDraw.Draw(im); A = lambda c, a: (*c, a)
    waves(im, (70, 70, w - 70, h - 70), 58, 9, 60, A(ink, 90), 3, seed); waves(im, (70, 70, w - 70, h - 70), 40, 13, 95, A(ink2, 60), 3, seed + 2)
    d.rectangle([52, 52, w - 52, h - 52], outline=A(ink, 255), width=16); d.rectangle([80, 80, w - 80, h - 80], outline=A(ink, 200), width=5)
    for x in range(100, w - 100, 34): d.line([(x, 56), (x + 17, 78)], fill=A(ink, 190), width=5); d.line([(x + 17, h - 78), (x, h - 56)], fill=A(ink, 190), width=5)
    cx, cy = w * .50, h / 2; d.ellipse([cx - 330, cy - 262, cx + 330, cy + 262], fill=(*paper, 235)); rosette(im, cx, cy, 322, 254, 11, A(ink, 235), 4); rosette(im, cx, cy, 190, 150, 7, A(ink2, 235), 4, r0=.1)
    d.ellipse([cx - 330, cy - 262, cx + 330, cy + 262], outline=A(ink, 255), width=9)
    cx = w * .845; d.ellipse([cx - 118, cy - 118, cx + 118, cy + 118], fill=A(ink2, 150)); rosette(im, cx, cy, 128, 128, 6, A(ink2, 255), 4, r0=.5)
    f = font(CARLITO, 210 if len(num) < 3 else 158); g = font(CARLITO, 330 if len(num) < 3 else 250)
    for x, y in ((210, 190), (w - 210, h - 180)): d.rounded_rectangle([x - 128, y - 98, x + 128, y + 98], 22, fill=(*paper, 255), outline=A(ink, 255), width=8); text(d, (x, y + 6), num, f, A(ink, 255))
    text(d, (w * .185, h * .66), num, g, A(ink, 120))
    # used: middle fold, soft corners, dirt
    s = Image.new('L', (w, h)); q = ImageDraw.Draw(s)
    for x in (w * r.uniform(.47, .53), w * r.uniform(.22, .3), w * r.uniform(.70, .78)): q.line([(x + r.randint(-9, 9), 0), (x, h * .5), (x + r.randint(-9, 9), h)], fill=r.randint(90, 170), width=7)
    for i in range(16): x, y = r.randint(0, w), r.randint(0, h); a = r.uniform(0, 6.3); l = r.randint(60, 300); q.line([(x, y), (x + l * math.cos(a), y + l * math.sin(a))], fill=r.randint(40, 100), width=5)
    for i in range(14): x, y = r.randint(0, w), r.randint(0, h); m = r.randint(40, 190); q.ellipse([x - m, y - m, x + m, y + m], fill=r.randint(14, 44))
    s = s.filter(ImageFilter.GaussianBlur(5)); im = Image.composite(new(w, h, (92, 80, 58, 255)), im, s.point(lambda v: int(v * .62))); return im


NOTES = {'n20': ('20', (62, 92, 78), (120, 104, 62), (205, 200, 178), 1), 'n50': ('50', (120, 66, 44), (74, 88, 92), (212, 198, 170), 2), 'n100': ('100', (54, 72, 100), (128, 92, 58), (204, 200, 184), 3),
         'm20': ('20', (66, 94, 74), (126, 104, 60), (192, 184, 156), 7), 'm50': ('50', (128, 74, 48), (78, 88, 88), (198, 182, 152), 8), 'm100': ('100', (58, 74, 98), (122, 92, 62), (194, 188, 170), 9)}


@art
def notes():
    for n, (num, a, b, c, s) in NOTES.items():
        im = one_note(num, a, b, c, s); save(im.resize((840, 360), Image.LANCZOS), n)


HAND = '/tmp/claude-0/s/397983799441/scratchpad/rig/home/.local/share/rustudio/studio/content/fonts/'


def pen(size, name='Kalam-Regular.ttf'):
    """hand writing: Kalam and Indie Flower, both OFL"""
    p = os.environ.get('HIT_PEN', HAND) + '/' + name
    return ImageFont.truetype(p, int(size)) if os.path.exists(p) else font('Carlito:italic', size)


@art
def bands():
    """paper bands: what street, how much, in pen. One picture per band, 160 x 360 (it lies across the bundle)"""
    r = random.Random(12)
    for i, (a, b, col) in enumerate((('ALDER', '2000', (150, 66, 52)), ('HOLLIS', '1000', (66, 84, 110)), ('FRI', '2000', (150, 66, 52)), ('RAMOS', '500', (84, 108, 70)), ('5TH ST', '1000', (66, 84, 110)), ('FRI', '500', (84, 108, 70)))):
        im = new(160, 360, (204, 194, 168, 255)); d = ImageDraw.Draw(im); d.rectangle([5, 0, 12, 360], fill=(*col, 255)); d.rectangle([148, 0, 155, 360], fill=(*col, 255)); ink = r.choice(((28, 34, 64, 235), (30, 28, 30, 235)))
        text(d, (62, 178 + r.randint(-14, 14)), a, pen(62 if len(a) < 6 else 54), ink, rot=90 + r.uniform(-5, 5), im=im); text(d, (114, 182 + r.randint(-14, 14)), b, pen(46), ink, rot=90 + r.uniform(-4, 4), im=im); save(im, f'band{i}')


@art
def envelopes():
    """brown pay envelopes, one per shop and week"""
    r = random.Random(5)
    for i, (a, b) in enumerate((('FRI', 'ALDER 9'), ('FRI', 'HOLLIS 22'), ('FRI', 'late'), ('FRI', 'RAMOS'))):
        im = new(720, 320); d = ImageDraw.Draw(im); ink = (26, 28, 48, 240) if i % 2 else (34, 28, 26, 240); text(d, (170 + r.randint(-20, 30), 110), a, pen(118), ink, rot=r.uniform(-4, 6), im=im); text(d, (380 + r.randint(-20, 40), 218), b, pen(92), ink, rot=r.uniform(-3, 5), im=im)
        if b == 'late': d.line([(250, 262), (520, 254)], fill=ink, width=7); d.line([(262, 276), (500, 270)], fill=ink, width=6)
        save(im, f'env{i}')


@art
def ledger():
    """the open book of the Fridays: streets, shops, sums. One line is crossed out"""
    w, h = 1400, 960; im = new(w, h, (212, 204, 180, 255)); d = ImageDraw.Draw(im); blue = (120, 146, 164, 255); red = (184, 108, 96, 255); r = random.Random(3); p = [(27, 32, 62, 255), (32, 30, 34, 255)]
    for y in range(130, h - 30, 58): d.line([(20, y), (w - 20, y)], fill=blue, width=3)
    for x in (96, 430, 560, w // 2 + 96, w // 2 + 430, w // 2 + 560): d.line([(x, 20), (x, h - 20)], fill=red, width=3)
    L = [('Alder 4', '800', 1), ('Alder 9', '450', 1), ('Hollis 12', '650', 1), ('Hollis 22', '650', 1), ('Shoe shop', '300', 1), ('Diner', '600', 1), ("Marco's", '900', 2), ('Ramos', '500', 1), ('Phones', '400', 1), ('5th St 3', '250', 0), ('Laundry', '-', 1), ('Hollis 31', '700', 0)]
    R = [('Alder 4', '800', 1), ('Alder 9', '450', 1), ('Hollis 12', '700', 1), ('Hollis 22', '700', 1), ('Shoe shop', '300', 1), ('Diner', '600', 1), ('Ramos', '500', 0), ('Phones', '400', 1), ('5th St 3', '250', 0), ('Hollis 31', '700', 1)]
    for x0, rows, head in ((0, L, 'Fri 7'), (w // 2, R, 'Fri 14')):
        text(d, (x0 + 230, 66), head, pen(74), p[0], rot=r.uniform(-1, 2), im=im)
        for i, (a, b, ok) in enumerate(rows):
            y = 156 + i * 58; ink = p[i % 3 == 0]; d.text((x0 + 112 + r.randint(-4, 8), y - 4 + r.randint(-4, 4)), a, font=pen(52), fill=ink, anchor='lm'); d.text((x0 + 548 + r.randint(-6, 4), y - 4), b, font=pen(52), fill=ink, anchor='rm')
            if ok == 1: d.line([(x0 + 588, y - 4), (x0 + 602, y + 14), (x0 + 640 + r.randint(-6, 8), y - 30)], fill=ink, width=6, joint='curve')
            if ok == 2:
                for k in range(3): d.line([(x0 + 100, y - 8 + k * 9 + r.randint(-3, 3)), (x0 + 560, y - 14 + k * 9 + r.randint(-5, 5))], fill=(26, 24, 28, 255), width=8)
    im = Image.composite(new(w, h, (120, 104, 78, 255)), im, _smudge(w, h, 6)); d = ImageDraw.Draw(im); save(im, 'ledger')


def _smudge(w, h, seed, k=44, n=26):
    r = random.Random(seed); s = Image.new('L', (w, h)); q = ImageDraw.Draw(s)
    for i in range(n): x, y = r.randint(0, w), r.randint(0, h); m = r.randint(20, w // 6); q.ellipse([x - m, y - m * .7, x + m, y + m * .7], fill=r.randint(10, k))
    return s.filter(ImageFilter.GaussianBlur(w / 60))

# ------------------------------------------------------------------ machines
def keycap(d, x0, y0, x1, y1, col, s='', f=None, ink=(40, 40, 42, 255), im=None):
    c = lambda k: tuple(max(0, min(255, int(v * k))) for v in col[:3]) + (255,)
    d.rounded_rectangle([x0, y0, x1, y1], 7, fill=c(.62)); d.rounded_rectangle([x0 + 5, y0 + 3, x1 - 5, y1 - 10], 6, fill=c(1)); d.line([(x0 + 9, y0 + 5), (x1 - 9, y0 + 5)], fill=c(1.14), width=3)
    if s: d.text((x0 + 13, y0 + 9), s, font=f, fill=ink)


def board(w, h, col, ink, back, rows, num=True, seed=1):
    """keys of a keyboard: rows = list of (letters, wide keys left, wide keys right)"""
    im = new(w, h, back); d = ImageDraw.Draw(im); f = font(CARLITO, h / 5 * .36); r = random.Random(seed); u = (w * (.80 if num else 1)) / 15; v = h / 5
    for j, (let, a, b) in enumerate(rows):
        x = 0
        keys = [('', a)] + [(c, 1) for c in let] + [('', b)]
        for c, k in keys:
            if k <= 0: continue
            t = 1 - .16 * (r.random() < .25) + r.uniform(-.03, .03); keycap(d, x + 2, j * v + 2, x + k * u - 2, (j + 1) * v - 2, tuple(q * t for q in col), c, f, ink); x += k * u
    if num:
        for j in range(5):
            for i in range(3): x = w * .825 + i * u; keycap(d, x + 2, j * v + 2, x + u - 2, (j + 1) * v - 2, col, ('/*-', '789', '456', '123', '0.+')[j][i], f, ink)
    return im


ROWS = [('1234567890-=', 1, 2), ('QWERTYUIOP[]', 1.5, 1.5), ("ASDFGHJKL;'", 1.8, 2.2), ('ZXCVBNM,./', 2.3, 2.7), ('', 1.3, 0)]


@art
def keyboard():
    im = board(1360, 420, (168, 160, 138), (44, 42, 40, 255), (78, 72, 60, 255), ROWS); d = ImageDraw.Draw(im); u = 1360 * .8 / 15; x = 0
    for k, l in ((1.4, ''), (1.2, ''), (1.4, ''), (6, ''), (1.4, ''), (1.2, ''), (2.4, '')): keycap(d, x + 2, 338, x + k * u - 2, 418, (160, 152, 130) if k < 5 else (172, 164, 142)); x += k * u
    save(im, 'keyboard')


@art
def lapkeys():
    im = board(1200, 430, (40, 41, 44), (150, 150, 148, 255), (12, 12, 13, 255), ROWS, False, 3); d = ImageDraw.Draw(im); u = 1200 / 15; x = 0
    for k in (1.2, 1.2, 1.2, 6, 1.2, 1.2, 3): keycap(d, x + 2, 346, x + k * u - 2, 428, (40, 41, 44) if k < 5 else (52, 53, 55)); x += k * u
    save(im, 'lapkeys')


@art
def padkeys():
    """12 keys of the door: four of them are rubbed bare (1 4 7 0)"""
    w, h = 480, 640; im = new(w, h); d = ImageDraw.Draw(im); f = font(CARLITO, 104)
    for i, c in enumerate('123456789*0#'):
        x, y = 80 + (i % 3) * 160, 80 + (i // 3) * 160; worn = c in '1470'; text(d, (x, y + 4), c, f, (150, 146, 134, 90) if worn else (226, 224, 214, 255))
        if worn:
            r = random.Random(i)
            for k in range(9): m = r.randint(22, 46); ox, oy = r.randint(-14, 14), r.randint(-14, 14); d.ellipse([x + ox - m, y + oy - m, x + ox + m, y + oy + m], fill=(164, 160, 148, 46))
    save(im, 'padkeys')


@art
def counterpanel():
    """front of the counting machine: window of the display, keys with signs, an empty label"""
    w, h = 1000, 380; im = new(w, h, (44, 46, 50, 255)); d = ImageDraw.Draw(im); d.rounded_rectangle([34, 40, 560, 230], 14, fill=(9, 11, 11, 255), outline=(84, 86, 88, 255), width=5); f = font(CARLITO, 40)
    for i, c in enumerate(('START', 'CLEAR', 'ADD', 'BATCH')): x = 40 + i * 132; d.rounded_rectangle([x, 270, x + 116, 342], 12, fill=((112, 40, 34, 255) if i == 1 else (52, 92, 66, 255) if i == 0 else (150, 148, 138, 255))); text(d, (x + 58, 307), c, font(CARLITO, 30), (232, 230, 220, 255) if i < 2 else (34, 34, 36, 255))
    for i in range(12): x, y = 640 + i % 3 * 112, 44 + i // 3 * 78; d.rounded_rectangle([x, y, x + 96, y + 62], 10, fill=(158, 154, 142, 255)); text(d, (x + 48, y + 32), '123456789C0='[i], f, (30, 30, 32, 255))
    save(im, 'counterpanel')


def srv(w, h, col):
    im = new(w, h, (*col, 255)); return im, ImageDraw.Draw(im)


def holes(d, x0, y0, x1, y1, s=11, r=4, c=(6, 6, 7, 255)):
    for j, y in enumerate(range(int(y0), int(y1), int(s * .87))):
        for x in range(int(x0 + (j % 2) * s / 2), int(x1), s): d.ellipse([x - r, y - r, x + r, y + r], fill=c)


@art
def servers():
    """faces of the machines in the rack, 1720 wide. srv0: 12 drives, srv1: vents and two drives, srv2: switch, srv3: power, srv4: blank"""
    im, d = srv(1720, 320, (30, 31, 33))
    for i in range(12):
        x, y = 60 + (i % 4) * 400, 18 + (i // 4) * 96; d.rounded_rectangle([x, y, x + 386, y + 86], 6, fill=(46, 47, 50, 255), outline=(12, 12, 13, 255), width=4); holes(d, x + 110, y + 18, x + 350, y + 74); d.rounded_rectangle([x + 16, y + 14, x + 84, y + 72], 6, fill=(70, 72, 75, 255)); d.rectangle([x + 26, y + 58, x + 74, y + 64], fill=(14, 14, 15, 255))
    save(im, 'srv0')
    im, d = srv(1720, 160, (40, 41, 43)); holes(d, 420, 20, 1300, 145, 13, 5)
    for i in range(2): x = 60 + i * 170; d.rounded_rectangle([x, 22, x + 156, 138], 6, fill=(60, 61, 64, 255), outline=(12, 12, 13, 255), width=4); d.rectangle([x + 20, 104, x + 130, 112], fill=(16, 16, 17, 255))
    d.rounded_rectangle([1360, 30, 1650, 130], 8, fill=(18, 18, 19, 255)); d.rectangle([1384, 58, 1470, 74], fill=(150, 150, 140, 255)); d.rectangle([1384, 88, 1440, 98], fill=(110, 110, 104, 255)); save(im, 'srv1')
    im, d = srv(1720, 160, (52, 56, 60)); d.rounded_rectangle([50, 16, 1480, 144], 6, fill=(20, 21, 22, 255))
    for i in range(24): x = 64 + i * 59; d.rectangle([x, 30, x + 48, 76], fill=(6, 6, 7, 255), outline=(110, 108, 96, 255), width=3); d.rectangle([x, 86, x + 48, 130], fill=(6, 6, 7, 255), outline=(110, 108, 96, 255), width=3)
    save(im, 'srv2')
    im, d = srv(1720, 320, (24, 25, 26)); holes(d, 60, 30, 620, 300, 16, 6); d.rounded_rectangle([700, 60, 1040, 200], 10, fill=(44, 60, 52, 255), outline=(90, 92, 92, 255), width=6); d.ellipse([1130, 80, 1230, 180], fill=(60, 62, 64, 255), outline=(12, 12, 12, 255), width=6); holes(d, 1300, 30, 1680, 300, 16, 6)
    for i in range(4): d.ellipse([720 + i * 80, 236, 746 + i * 80, 262], fill=(12, 13, 13, 255))
    save(im, 'srv3')
    im, d = srv(1720, 160, (34, 35, 37)); [d.ellipse([x - 10, y - 10, x + 10, y + 10], fill=(96, 96, 94, 255)) for x in (30, 1690) for y in (36, 124)]; save(im, 'srv4')


@art
def vents():
    """slots of a plastic case"""
    im = new(600, 300); d = ImageDraw.Draw(im)
    for i in range(11): d.rounded_rectangle([20, 14 + i * 26, 580, 26 + i * 26], 6, fill=(14, 13, 12, 245))
    save(im, 'vents')


@art
def slots():
    """holes of an angle iron"""
    im = new(64, 2960); d = ImageDraw.Draw(im)
    for i in range(18): y = 110 + i * 160; d.rounded_rectangle([22, y, 42, y + 56], 9, fill=(9, 9, 10, 255))
    save(im, 'slots')


@art
def cctvpanel():
    """right side of a camera monitor: knobs' marks and a paper strip with the number"""
    im = new(260, 760); d = ImageDraw.Draw(im); f = font(CARLITO, 34); W = (196, 196, 188, 255)
    for i, s in enumerate(('BRIGHT', 'CONT', 'V-HOLD')):
        y = 320 + i * 152; text(d, (130, y + 74), s, f, W)
        for k in range(9): a = math.radians(150 + k * 30); d.line([(130 + 48 * math.cos(a), y + 48 * math.sin(a)), (130 + 58 * math.cos(a), y + 58 * math.sin(a))], fill=W, width=4)
    holes(d, 40, 40, 230, 250, 24, 8, (8, 8, 8, 255)); save(im, 'cctvpanel')


@art
def camlabels():
    """strips of tape with pen: what the camera sees"""
    r = random.Random(2)
    for i, s in enumerate(('FRONT', 'MACHINES', 'BACK DOOR', 'STAIRS', 'COUNT', 'SAFE', 'LANE', 'ROOF', 'HALL')):
        im = new(420, 84, (196, 188, 160, 245)); d = ImageDraw.Draw(im); text(d, (210 + r.randint(-20, 20), 42), s, pen(66), (28, 28, 34, 255), rot=r.uniform(-2, 2), im=im); save(im, f'cam{i}')

# ------------------------------------------------------------------ laundry
@art
def washpanel():
    w, h = 1100, 260; im = new(w, h, (150, 152, 150, 255)); d = ImageDraw.Draw(im); f = font(CARLITO, 34); K = (36, 38, 40, 255)
    d.rounded_rectangle([20, 18, 400, 242], 16, fill=(40, 58, 62, 255))
    for i, s in enumerate(('HOT', 'WARM', 'COLD')): d.ellipse([52, 48 + i * 64, 84, 80 + i * 64], fill=((150, 52, 40, 255), (176, 130, 60, 255), (62, 98, 132, 255))[i], outline=(200, 200, 194, 255), width=4); d.text((104, 64 + i * 64), s, font=f, fill=(220, 220, 212, 255), anchor='lm')
    for i in range(3): d.line([(250, 64 + i * 64), (370, 64 + i * 64)], fill=(96, 112, 114, 255), width=8)
    for k in range(12): a = math.radians(k * 30 - 90); d.line([(560 + 78 * math.cos(a), 130 + 78 * math.sin(a)), (560 + 96 * math.cos(a), 130 + 96 * math.sin(a))], fill=K, width=6)
    d.rounded_rectangle([720, 40, 850, 220], 10, fill=(52, 54, 56, 255)); d.rounded_rectangle([774, 66, 796, 150], 8, fill=(6, 6, 7, 255)); text(d, (785, 190), 'COINS', font(CARLITO, 32), (214, 212, 204, 255)); d.rounded_rectangle([890, 40, 1080, 220], 10, outline=K, width=5); text(d, (985, 92), 'START', f, K); save(im, 'washpanel')


@art
def drypanel():
    w, h = 1100, 160; im = new(w, h, (46, 60, 62, 255)); d = ImageDraw.Draw(im); f = font(CARLITO, 40); W = (214, 212, 202, 255)
    for i, s in enumerate(('LOW', 'MED', 'HIGH')): x = 90 + i * 150; d.ellipse([x - 26, 30, x + 26, 82], fill=(140, 138, 128, 255), outline=(20, 22, 22, 255), width=5); text(d, (x, 116), s, f, W)
    d.rounded_rectangle([560, 34, 700, 126], 8, fill=(8, 10, 10, 255), outline=(120, 122, 120, 255), width=5); d.rounded_rectangle([800, 24, 960, 136], 10, fill=(150, 150, 146, 255)); d.rounded_rectangle([872, 40, 888, 100], 6, fill=(6, 6, 7, 255)); save(im, 'drypanel')


@art
def cards():
    """hand written cards in the laundry"""
    for n, s, sz in (('nochange', ('NO', 'CHANGE'), 150), ('broken', ('OUT OF', 'ORDER'), 140), ('back', ('BACK', 'AT 6'), 150)):
        w, h = 640, 440; im = new(w, h); d = ImageDraw.Draw(im); d.polygon([(22, 26), (w - 26, 18), (w - 18, h - 24), (28, h - 20)], fill=(206, 200, 180, 255)); r = random.Random(n)
        for i, q in enumerate(s): text(d, (w / 2 + r.randint(-14, 14), 150 + i * 150), q, pen(sz), (24, 26, 40, 255) if n != 'broken' else (128, 34, 28, 255), rot=r.uniform(-3, 3), im=im); text(d, (w / 2 + r.randint(-10, 14) + 3, 151 + i * 150), q, pen(sz), (24, 26, 40, 160) if n != 'broken' else (128, 34, 28, 150), rot=r.uniform(-3, 3), im=im)
        for x, y, a in ((60, 24, -38), (w - 60, 24, 40)): t = new(170, 64, (188, 170, 116, 175)).rotate(a, expand=True, resample=Image.BICUBIC); im.alpha_composite(t, (max(0, int(x - t.width / 2)), max(0, int(y - t.height / 2))))
        save(im, 'card_' + n)


@art
def boxmarks():
    """pen and print on cardboard boxes"""
    ink = (36, 30, 26, 235)
    for n, s in (('hangers', 'HANGERS'), ('sheets', 'SHEETS 12'), ('towels', 'TOWELS'), ('fri', 'FRI  2/3')):
        im = new(640, 200); d = ImageDraw.Draw(im); text(d, (320, 100), s, pen(140), ink, rot=random.Random(n).uniform(-4, 4), im=im); save(im, 'mark_' + n)
    im = new(420, 200); d = ImageDraw.Draw(im)
    for k in (0, 1): x = 90 + k * 110; d.polygon([(x, 20), (x + 44, 70), (x + 20, 70), (x + 20, 150), (x - 20, 150), (x - 20, 70), (x - 44, 70)], fill=ink)
    d.rectangle([30, 164, 370, 176], fill=ink); save(im, 'mark_up')

# ------------------------------------------------------------------ garage
@art
def hazard():
    """slanted black stripes, the rest is empty"""
    w, h = 512, 512; im = new(w, h); d = ImageDraw.Draw(im)
    for i in range(-3, 6): x = i * 256; d.polygon([(x, h), (x + 128, h), (x + 128 + h, 0), (x + h, 0)], fill=(22, 22, 23, 255))
    save(im, 'hazard')
    im = new(128, 832, (22, 22, 23, 255)); d = ImageDraw.Draw(im)
    for i in range(-1, 9): y = i * 104; d.polygon([(0, y + 78), (128, y), (128, y + 52), (0, y + 130)], fill=(186, 142, 48, 255))
    save(im, 'hazardy'); im = new(200, 144); ImageDraw.Draw(im).polygon([(0, 144), (60, 0), (200, 0), (140, 144)], fill=(150, 34, 28, 255)); save(im, 'redbar')


@art
def tires():
    """two dark tracks of rubber, along v"""
    import numpy as np
    w, h = 900, 700; al = np.zeros((h, w), np.float32); st = fractal(w, h, 9, 60, 5, .8, 1, 9)
    for x0, k in ((90, 1), (630, .9), (132, .5), (596, .45)):
        for i in range(5): al[:, x0 + i * 34:x0 + i * 34 + 27] += (.62, .42, .34, .44, .60)[i] * k * step(st[:, x0 + i * 34:x0 + i * 34 + 27], .15, .75)
    im = new(w, h, (22, 21, 21, 255)); im.putalpha(grey(al * .7).filter(ImageFilter.GaussianBlur(2))); save(im, 'tires')


@art
def scrapes():
    """where cars touched: long level scratches in strange colours"""
    r = random.Random(3)
    for k, cols in enumerate((((196, 200, 202), (60, 84, 112)), ((150, 40, 34), (206, 206, 200)))):
        w, h = 900, 300; im = new(w, h); d = ImageDraw.Draw(im)
        for i in range(90):
            y = r.gauss(h / 2, h / 7); x = r.uniform(0, w * .6); l = r.uniform(60, w * .7) * (1 - abs(y - h / 2) / h * 1.6); c = r.choice(cols + ((26, 25, 25),)); d.line([(x, y), (min(w, x + max(20, l)), y + r.uniform(-7, 7))], fill=(*c, r.randint(70, 230)), width=r.choice((1, 2, 3, 5)))
        save(im, f'scrape{k}')


@art
def ticketface():
    w, h = 700, 1500; im = new(w, h, (52, 60, 64, 255)); d = ImageDraw.Draw(im); f = font(CARLITO, 64); W = (222, 220, 210, 255)
    d.rounded_rectangle([70, 70, w - 70, 430], 22, fill=(10, 12, 13, 255), outline=(120, 124, 124, 255), width=9); d.rounded_rectangle([70, 520, w - 70, 900], 22, fill=(150, 116, 44, 255)); text(d, (w / 2, 600), 'TICKET', font(CARLITO, 92), (28, 28, 28, 255))
    d.polygon([(w / 2 - 40, 820), (w / 2 + 40, 820), (w / 2, 870)], fill=(28, 28, 28, 255)); d.rounded_rectangle([170, 960, w - 170, 1010], 12, fill=(6, 6, 7, 255), outline=(150, 152, 150, 255), width=8); text(d, (w / 2, 1066), 'TAKE TICKET', f, W)
    holes(d, 190, 1160, w - 190, 1330, 36, 11, (8, 8, 9, 255)); text(d, (w / 2, 1400), 'HELP', f, W); save(im, 'ticketface')


@art
def exitface():
    """running man, door and arrow, no word. 1400 x 460"""
    w, h = 1400, 460; g = (26, 116, 72, 255); W = (226, 236, 226, 255); im = new(w, h, g); d = ImageDraw.Draw(im); d.rectangle([14, 14, w - 14, h - 14], outline=W, width=8)
    d.polygon([(690, 60), (930, 60), (930, 400), (690, 400)], fill=W); d.polygon([(736, 92), (900, 92), (900, 400), (736, 400)], fill=g)
    # man: thick lines with round ends
    def limb(p, t):
        d.line(p, fill=W, width=t, joint='curve')
        for x, y in p: d.ellipse([x - t / 2, y - t / 2, x + t / 2, y + t / 2], fill=W)
    x = 512; d.ellipse([x + 54, 66, x + 122, 134], fill=W); limb([(x + 62, 164), (x + 18, 256)], 62); limb([(x + 72, 160), (x + 128, 214), (x + 180, 190)], 30); limb([(x + 48, 158), (x - 24, 176), (x - 58, 236)], 30); limb([(x + 26, 268), (x + 92, 318), (x + 84, 396)], 36); limb([(x + 8, 270), (x - 30, 344), (x - 112, 352)], 36)
    d.polygon([(1010, 200), (1200, 200), (1200, 130), (1340, 230), (1200, 330), (1200, 260), (1010, 260)], fill=W); im2 = im.copy(); save(im, 'exit_r')
    left = new(w, h, g); m = ImageDraw.Draw(left); m.rectangle([14, 14, w - 14, h - 14], outline=W, width=8); left.paste(im2.crop((360, 30, 960, 430)).transpose(Image.FLIP_LEFT_RIGHT), (w - 960, 30)); left.paste(im2.crop((1000, 110, 1360, 350)).transpose(Image.FLIP_LEFT_RIGHT), (w - 1360, 110)); save(left, 'exit_l')


@art
def marks():
    """sheet with alpha for the set Marks: worn road paint. Cells are written into marks.json (studs are chosen by garage.py)"""
    import json
    n = 1024; im = new(n, n, (206, 200, 184, 0)); d = ImageDraw.Draw(im); W = (206, 200, 184, 255); Y = (178, 138, 56, 255); cell = {}
    for i, c in enumerate('0123456789BE'):
        x, y = (i % 6) * 128, (i // 6) * 192; f = font(CARLITO, 236); d.text((x + 64, y + 98), c, font=f, fill=W, anchor='mm'); cell[c] = (x, y, x + 128, y + 192)
    x = 768; d.polygon([(x + 128, 6), (x + 236, 170), (x + 160, 170), (x + 160, 378), (x + 96, 378), (x + 96, 170), (x + 20, 170)], fill=W); cell['arrow'] = (x, 0, x + 256, 384)
    y = 392; d.rectangle([0, y + 8, 512, y + 40], fill=W); cell['line'] = (0, y + 4, 512, y + 44); d.rectangle([0, y + 56, 512, y + 88], fill=Y); cell['lineY'] = (0, y + 52, 512, y + 92)
    for i in range(-2, 6): x = i * 128; d.polygon([(x, 768), (x + 52, 768), (x + 52 + 256, 512), (x + 256, 512)], fill=W)
    d.rectangle([512, 500, 1024, 1024], fill=(206, 200, 184, 0)); d.rectangle([0, 770, 512, 1024], fill=(206, 200, 184, 0)); d.rectangle([0, 496, 512, 511], fill=(206, 200, 184, 0)); cell['hatch'] = (0, 512, 512, 768)
    x, y = 520, 400; d.polygon([(x + 40, y + 360), (x + 40, y + 190), (x + 60, y + 130), (x + 110, y + 100), (x + 170, y + 96), (x + 170, y + 30), (x + 300, y + 130), (x + 170, y + 230), (x + 170, y + 166), (x + 130, y + 170), (x + 110, y + 196), (x + 110, y + 360)], fill=W); cell['turn'] = (x + 20, y + 10, x + 320, y + 370)
    # worn: the paint has gone where the ground is high, wheels rubbed it thin
    import numpy as np
    r = random.Random(11); al = np.asarray(im.split()[3]).astype(np.float32) / 255; f1, f2 = fractal(n, n, 3, 5, 8, .68), fractal(n, n, 4, 40, 5, .75); q1 = np.quantile(f1, .20); left = step(f1 * .62 + f2 * .38, float(np.quantile(f1 * .62 + f2 * .38, .16)), float(np.quantile(f1 * .62 + f2 * .38, .27))); mixd = f1 * .62 + f2 * .38; soft = step(mixd, float(np.quantile(mixd, .07)), float(np.quantile(mixd, .15))); left[:384, :768] = soft[:384, :768]; thin = .62 + .38 * step(f1, .35, .7)
    e = Image.new('L', (n, n), 255); q = ImageDraw.Draw(e)
    for i in range(260): x, y = r.random() * n, r.random() * n; l = r.uniform(10, 150); t = r.uniform(0, 6.3); q.line([(x, y), (x + l * math.cos(t), y + l * math.sin(t))], fill=r.randint(0, 150), width=r.choice((1, 1, 2)))
    al = al * left * thin * (np.asarray(e.filter(ImageFilter.GaussianBlur(.6))) / 255); rgb = np.asarray(im.convert('RGB')).astype(np.float32) * (.80 + .25 * f1[..., None])
    # rubber from hard braking, oil: own places in the lower rows
    sk = np.zeros((234, 260), np.float32); st = fractal(260, 234, 6, 40, 5, .8, 1, 14); fade = np.sin(np.linspace(0, 1, 234) * math.pi) ** .6
    for x0 in (20, 150): rib = np.zeros(260, np.float32); [rib.__setitem__(slice(x0 + k * 17, x0 + k * 17 + 13), (.95, .7, .55, .72, .9)[k]) for k in range(5)]; sk += (rib[None] * step(st, .25, .62)) * fade[:, None]
    sk = np.asarray(grey(sk).filter(ImageFilter.GaussianBlur(1.3))) / 255; al[790:, 540:800] = sk * .85; rgb[790:, 540:800] = (21, 20, 20); cell['skid'] = (540, 790, 800, 1024)
    y, x = np.mgrid[0:240, 0:246] / 120.0 - 1; d0 = np.sqrt(x * x + y * y)
    for k, (x0, s1) in enumerate(((0, 21), (252, 22))): f = fractal(246, 240, s1, 3, 6, .6); v = step(1.02 - d0 + (f - .5) * (.9 if k == 0 else 1.5), .25, .95) * (.55 + .5 * fractal(246, 240, s1 + 5, 8, 5)); v *= step(1 - d0, .0, .12); al[782:1022, x0:x0 + 246] = v * .9; rgb[782:1022, x0:x0 + 246] = (24, 21, 18); cell[f'oil{k}'] = (x0, 782, x0 + 246, 1022)
    im = Image.fromarray(np.dstack([np.clip(rgb, 0, 255), np.clip(al, 0, 1) * 255]).astype(np.uint8))
    im.save(f'{ART}/marks.png'); json.dump(cell, open(f'{ART}/marks.json', 'w')); print('marks', im.size)

# ------------------------------------------------------------------ church
GW, GH = 640, 2048      # one window: 3.44 x 11 studs, round top


def window_mask(w=GW, h=GH):
    m = Image.new('L', (w, h)); d = ImageDraw.Draw(m); d.ellipse([0, 0, w, w], fill=255); d.rectangle([0, w // 2, w, h], fill=255); return m


def leaded(panes, seed, spare, name):
    """panes = [(polygon, colour)]. Hand set glass: every pane its own tone and tilt, some were broken and put back in plain glass. Writes colour, normal"""
    import numpy as np
    r = random.Random(seed); J = {}
    def jit(p):
        k = (round(p[0] / 6), round(p[1] / 6))
        if k not in J: J[k] = (p[0] + r.uniform(-3.5, 3.5), p[1] + r.uniform(-3.5, 3.5))
        return J[k]
    im = Image.new('RGB', (GW, GH), (24, 25, 27)); d = ImageDraw.Draw(im); T = Image.new('RGB', (GW, GH), (128, 128, 255)); td = ImageDraw.Draw(T); L = Image.new('L', (GW, GH)); ld = ImageDraw.Draw(L)
    for i, (p, c) in enumerate(panes):
        q = [jit(v) for v in p]; k = r.uniform(.72, 1.18); hue = [r.uniform(.94, 1.06) for _ in range(3)]
        if r.random() < spare: c = r.choice(((150, 164, 154), (168, 168, 150), (132, 150, 150))); k = r.uniform(.8, 1.0)
        d.polygon(q, fill=tuple(int(max(0, min(255, v * k * j))) for v, j in zip(c, hue))); td.polygon(q, fill=(int(128 + r.gauss(0, 9)), int(128 + r.gauss(0, 9)), 252)); ld.polygon(q, fill=0); ld.line(q + [q[0]], fill=255, width=11, joint='curve')
        for x, y in q: ld.ellipse([x - 8, y - 8, x + 8, y + 8], fill=255)
    for y in range(300, GH, 300): ld.line([(0, y), (GW, y + r.randint(-3, 3))], fill=255, width=19)
    a = np.asarray(im).astype(np.float32); f = fractal(GW, GH, seed, 6, 7, .62, 1, 2.4); s = fractal(GW, GH, seed + 1, 40, 4, .7, .5, 3); gy, gx = np.mgrid[0:GH, 0:GW]; glow = np.exp(-(((gx - GW * .62) / (GW * .9)) ** 2 + ((gy - GH * .52) / (GH * .42)) ** 2)); a *= (.55 + .55 * f + .22 * (s - .5))[..., None] * (.52 + .70 * glow)[..., None]
    m = np.asarray(L.filter(ImageFilter.GaussianBlur(1.2))).astype(np.float32) / 255; dirt = np.asarray(L.filter(ImageFilter.GaussianBlur(14))).astype(np.float32) / 255; a *= (1 - .45 * np.clip(dirt * 1.4, 0, 1))[..., None]
    lead = np.array((30, 32, 34), np.float32) * (.7 + .8 * fractal(GW, GH, seed + 2, 60, 3))[..., None]; a = a * (1 - m[..., None]) + lead * m[..., None]; mask = np.asarray(window_mask()).astype(np.float32)[..., None] / 255; a = a * mask + 14 * (1 - mask)
    H = np.asarray(L.filter(ImageFilter.GaussianBlur(3))).astype(np.float32) / 255 * 9 + s * 2.2 + f * 5; dx = np.gradient(H, axis=1); dy = np.gradient(H, axis=0); n = np.asarray(T.filter(ImageFilter.GaussianBlur(1))).astype(np.float32) / 127.5 - 1; n[..., 0] -= dx; n[..., 1] += dy; n[..., 2] = 1; n /= np.linalg.norm(n, axis=2, keepdims=True)
    return Image.fromarray(np.clip(a, 0, 255).astype(np.uint8)), Image.fromarray(np.clip((n * .5 + .5) * 255, 0, 255).astype(np.uint8)), m


@art
def glass():
    """three windows side by side in one picture 1024 x 1024: no figures, only panes"""
    import numpy as np
    B = 62; r = random.Random(1); W3 = []
    amber, honey, ox, petrol, smoke, straw, moss, rose = (206, 146, 58), (214, 176, 96), (128, 40, 34), (42, 92, 112), (112, 126, 116), (200, 188, 140), (84, 108, 70), (150, 92, 84)
    def border(c1, c2, n=17):
        out = []; h = (GH - GW / 2) / n
        for i in range(n):
            y = GW / 2 + i * h
            for x0, x1 in ((0, B), (GW - B, GW)): out.append(([(x0, y), (x1, y), (x1, y + h), (x0, y + h)], c1 if i % 2 else c2))
        k = 11
        for i in range(k):
            a0, a1 = math.pi + math.pi * i / k, math.pi + math.pi * (i + 1) / k; R, q = GW / 2, GW / 2 - B; out.append(([(R + R * math.cos(a0), R + R * math.sin(a0)), (R + R * math.cos(a1), R + R * math.sin(a1)), (R + q * math.cos(a1), R + q * math.sin(a1)), (R + q * math.cos(a0), R + q * math.sin(a0))], c1 if i % 2 else c2))
        return out
    # A: slanted panes with three round lights
    P = []; dx, dy = (GW - 2 * B) / 4, 118
    for j in range(-2, 40):
        for i in range(-1, 6): x = B + i * dx + (j % 2) * dx / 2; y = j * dy / 2 * 1.0; P.append(([(x, y), (x + dx / 2, y + dy / 2), (x, y + dy), (x - dx / 2, y + dy / 2)], r.choice((honey, honey, straw, straw, amber, smoke))))
    for cy in (520, 1080, 1640):
        R = 176
        for k in range(8): a0, a1 = math.tau * k / 8, math.tau * (k + 1) / 8; P.append(([(GW / 2 + R * math.cos(a0), cy + R * math.sin(a0)), (GW / 2 + R * 1.05 * math.cos((a0 + a1) / 2), cy + R * 1.05 * math.sin((a0 + a1) / 2)), (GW / 2 + R * math.cos(a1), cy + R * math.sin(a1)), (GW / 2 + 78 * math.cos(a1), cy + 78 * math.sin(a1)), (GW / 2 + 78 * math.cos(a0), cy + 78 * math.sin(a0))], petrol if k % 2 else ox))
        P.append(([(GW / 2 + 78 * math.cos(math.tau * k / 8), cy + 78 * math.sin(math.tau * k / 8)) for k in range(8)], amber))
    W3.append(leaded(P + border(ox, petrol), 21, .07, 'A'))
    # B: upright panes in blue and green, a chain of long lozenges in the middle
    P = []; w = (GW - 2 * B) / 5
    for j in range(-1, 17):
        for i in range(5): y = j * 132 + (i % 2) * 66; P.append(([(B + i * w, y), (B + i * w + w, y), (B + i * w + w, y + 132), (B + i * w, y + 132)], r.choice((petrol, petrol, smoke, smoke, moss, (72, 110, 120)))))
    for j in range(5): cy = 380 + j * 350; P += [([(GW / 2, cy - 165), (GW / 2 + 84, cy), (GW / 2, cy + 165), (GW / 2 - 84, cy)], amber if j % 2 else honey), ([(GW / 2, cy - 70), (GW / 2 + 36, cy), (GW / 2, cy + 70), (GW / 2 - 36, cy)], ox)]
    W3.append(leaded(P + border(moss, amber), 22, .10, 'B'))
    # C: round scales laid over each other like roof tiles, warm grey and rose
    P = []; R = (GW - 2 * B) / 4; e = 96
    for j in range(23, -2, -1):
        for i in range(-1, 6): cx, cy = B + i * R + (j % 2) * R / 2, j * e; P.append(([(cx - R / 2, cy - 70), (cx - R / 2, cy)] + [(cx + R / 2 * math.cos(math.pi - math.pi * k / 7), cy + 104 * math.sin(math.pi * k / 7)) for k in range(1, 7)] + [(cx + R / 2, cy), (cx + R / 2, cy - 70)], r.choice((rose, straw, straw, (176, 150, 120), smoke, honey, rose))))
    for cy in (640, 1340):
        for k in range(12): a0, a1 = math.tau * k / 12, math.tau * (k + 1) / 12; P.append(([(GW / 2, cy), (GW / 2 + 150 * math.cos(a0), cy + 150 * math.sin(a0)), (GW / 2 + 150 * math.cos(a1), cy + 150 * math.sin(a1))], (petrol, honey, ox, honey)[k % 4]))
    W3.append(leaded(P + border(rose, smoke), 23, .08, 'C'))
    C = Image.new('RGB', (1024, 1024), (14, 14, 15)); N = Image.new('RGB', (1024, 1024), (128, 128, 255)); R_ = Image.new('L', (512, 512), 60)
    for i, (c, n, m) in enumerate(W3): C.paste(c.resize((320, 1024), Image.LANCZOS), (8 + i * 340, 0)); N.paste(n.resize((320, 1024), Image.LANCZOS), (8 + i * 340, 0)); R_.paste(grey(.16 + .45 * m).resize((160, 512)), (4 + i * 170, 0))
    C.save(f'{ART}/glass_C.png'); N.save(f'{ART}/glass_N.png'); R_.save(f'{ART}/glass_R.png'); print('glass', C.size)


@art
def altarcloth():
    """border of the cloth: small crosses and lines in old thread"""
    im = new(1024, 160); d = ImageDraw.Draw(im); g = (150, 118, 62, 255); o = (112, 44, 38, 255)
    for y, t in ((14, 5), (26, 3), (134, 3), (146, 5)): d.line([(0, y), (1024, y)], fill=g, width=t)
    for i in range(8):
        x = 64 + i * 128; d.rectangle([x - 5, 48, x + 5, 114], fill=o); d.rectangle([x - 26, 66, x + 26, 76], fill=o)
        d.polygon([(x + 64, 58), (x + 86, 81), (x + 64, 104), (x + 42, 81)], outline=g, width=4); d.ellipse([x + 58, 75, x + 70, 87], fill=g)
    save(im, 'altarcloth')

# ------------------------------------------------------------------ doors
@art
def kicks():
    """where boots pushed the door: dark half moons and streaks"""
    import numpy as np
    r = random.Random(6); w, h = 700, 420; im = Image.new('L', (w, h)); d = ImageDraw.Draw(im)
    for i in range(46):
        x, y = r.gauss(w / 2, w / 6), r.gauss(h / 2, h / 6); a = r.uniform(180, 340); s = r.uniform(20, 60); d.arc([x - s, y - s * .6, x + s, y + s * .6], a, a + r.uniform(20, 70), fill=r.randint(60, 200), width=r.choice((3, 5, 8)))
        if r.random() < .5: l = r.uniform(30, 130); d.line([(x, y), (x + l, y + r.uniform(-18, 18))], fill=r.randint(50, 150), width=r.choice((2, 3, 6)))
    n = np.asarray(im.filter(ImageFilter.GaussianBlur(1.6))).astype(np.float32) / 255 * (.4 + .8 * fractal(w, h, 2, 8, 5)); o = new(w, h, (20, 19, 18, 255)); o.putalpha(grey(n)); save(o, 'kicks')


@art
def stairs():
    im = new(760, 532); d = ImageDraw.Draw(im); c = (206, 202, 188, 255); text(d, (380, 130), 'STAIRS', font(CARLITO, 210), c); text(d, (380, 370), 'B2', font(CARLITO, 300), c); save(im, 'stairs')


@art
def stonework():
    """joints of cut stone: voussoir = a quarter of the arch (5.5 x 5.6 studs, middle of the arch at the lower left), stonejoint = one side of a window (1 x 11), lattice = wooden lattice"""
    k = 180; w, h = int(5.5 * k), int(5.6 * k); im = new(w, h); d = ImageDraw.Draw(im); c = (52, 44, 34, 255); r = random.Random(2); P = lambda rad, a: (rad * k * math.cos(a), h - rad * k * math.sin(a))
    for i in range(1, 9): a = math.pi / 2 * i / 8.0 - math.pi / 32; d.line([P(4.04, a), P(4.78, a)], fill=c, width=5)
    d.arc([-4.78 * k, h - 4.78 * k, 4.78 * k, h + 4.78 * k], 270, 360, fill=c, width=4)
    for j in range(1, 5):   # courses of the wall over it
        y = h - j * 1.4 * k
        x0 = math.sqrt(max(0, 4.78 ** 2 - (j * 1.4) ** 2)) * k; d.line([(x0, y + r.randint(-3, 3)), (w, y + r.randint(-3, 3))], fill=c, width=5)
        for x in range(int(x0 + r.randint(60, 200)), w, 330): yy = y + 1.4 * k; d.line([(x + (j % 2) * 120, y), (x + (j % 2) * 120 + r.randint(-3, 3), min(h, yy))], fill=c, width=5) if (x + (j % 2) * 120) ** 2 + (h - (y + yy) / 2) ** 2 > (4.9 * k) ** 2 else None
    save(im, 'voussoir'); im = new(100, 1100); d = ImageDraw.Draw(im)
    for y in (140, 330, 520, 720, 905): d.line([(0, y), (100, y + r.randint(-3, 3))], fill=c, width=5)
    save(im, 'stonejoint'); im = new(500, 400, (18, 12, 9, 255)); d = ImageDraw.Draw(im)
    for i in range(-10, 14):
        for s in (1, -1): x = i * 50; d.line([(x, 0), (x + s * 400, 400)], fill=(112, 78, 50, 255), width=15); d.line([(x - 5, 0), (x - 5 + s * 400, 400)], fill=(140, 100, 66, 255), width=3)
    d.rectangle([0, 0, 499, 399], outline=(88, 60, 38, 255), width=26); d.rectangle([22, 22, 477, 377], outline=(40, 27, 18, 255), width=5); save(im, 'lattice')


@art
def pickmarks():
    """fine scratches round a key hole: somebody missed it many times"""
    r = random.Random(8); im = new(600, 600); d = ImageDraw.Draw(im)
    for i in range(130): a = r.uniform(0, math.tau); q = 60 + abs(r.gauss(0, 60)); x, y = 300 + q * math.cos(a), 300 + q * math.sin(a); t = r.uniform(-.5, .5) + math.pi / 2; l = r.uniform(14, 70); d.line([(x, y), (x + l * math.cos(t), y + l * math.sin(t))], fill=(212, 200, 164, r.randint(60, 200)), width=r.choice((1, 1, 2)))
    save(im, 'pickmarks')


@art
def zipper():
    """teeth of a zip along u"""
    w, h = 1900, 96; im = new(w, h); d = ImageDraw.Draw(im); r = random.Random(1)
    for i in range(0, w, 12): d.rectangle([i, 32 if (i // 12) % 2 else 44, i + 7, 52 if (i // 12) % 2 else 64], fill=(142 + r.randint(-16, 12), 138, 126, 255))
    for y in (10, 86): [d.line([(x, y), (x + 12, y)], fill=(70, 70, 74, 255), width=3) for x in range(0, w, 20)]
    save(im, 'zipper')


if __name__ == '__main__':
    for n in sys.argv[1:] or list(DO): DO[n]()
