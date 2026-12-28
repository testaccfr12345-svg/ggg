#!/usr/bin/env python3
"""Pictures drawn by us for this set (plates, cards, calendars, names). python3 art5.py [name ..]"""
import os, sys
import kit_paths; os.environ['HIT_WORK_MONEY'] = kit_paths.WORK; sys.path.insert(0, kit_paths.MONEY)
import art as A; from art import *; import numpy as np
F5 = kit_paths.WORK + '/fonts/'; ff = lambda n, s: ImageFont.truetype(F5 + n + '.ttf', int(s)); ONLY = {}
tau = 2 * math.pi
def art5(f): ONLY[f.__name__] = f; return f


def rag(im, seed, lo=.34, hi=.42, cell=8):
    """ink that did not take everywhere"""
    a = np.asarray(im).copy(); n = A.fractal(im.width, im.height, seed, cell, 6, .7); a[..., 3] = (a[..., 3] * A.step(n, lo, hi)).astype('uint8'); return Image.fromarray(a)


def hand(d, xy, s, f, fill, r, wob=2.2, tilt=0):
    """a line written by hand: every letter a little off"""
    x, y = xy; x -= d.textlength(s, f) / 2
    for i, c in enumerate(s): d.text((x, y + r.uniform(-wob, wob) + tilt * (x - xy[0])), c, font=f, fill=fill, anchor='lm'); x += d.textlength(c, f) * r.uniform(.96, 1.03)


@art5
def pressplate():
    im = new(1400, 260); d = ImageDraw.Draw(im); c = (34, 26, 14, 255); d.rectangle((14, 14, 1386, 246), outline=c, width=8); text(d, (700, 96), 'STOP CYLINDER PRESS   No. 3', ff('Oswald', 104), c, gap=6); text(d, (700, 200), '1100 SHEETS AN HOUR', ff('Oswald', 62), c, gap=6); save(im, 'pressplate')


@art5
def dplus():
    """scratched into the paint with a nail: D + E"""
    im = new(420, 240); d = ImageDraw.Draw(im); r = random.Random(4); c = (178, 176, 166, 255)
    def ln(p):
        for w, dx in ((7, 0), (3, 5)): d.line([(x + dx + r.uniform(-2, 2), y + r.uniform(-2, 2)) for x, y in p], fill=c, width=w, joint='curve')
    ln([(50, 40), (46, 196)]); ln([(40, 48), (96, 62), (130, 110), (112, 168), (44, 200)]); ln([(176, 122), (240, 116)]); ln([(208, 84), (210, 156)]); ln([(296, 44), (290, 198)]); ln([(288, 46), (368, 38)]); ln([(292, 118), (350, 112)]); ln([(290, 196), (376, 188)])
    save(im, 'dplus')


@art5
def forme():
    """the last form that stood on the bed, seen from above: letters are mirrored. The head of the shop's own letter"""
    w, h = 1180, 900; im = new(w, h, (70, 70, 72, 255)); d = ImageDraw.Draw(im); r = random.Random(7)
    y = 20
    while y < h - 20:       # furniture and slugs around the text
        x = 20; hh = r.choice((26, 34, 46))
        while x < w - 20: ww = r.randint(60, 260); g = r.randint(84, 128); d.rectangle((x, y, min(x + ww, w - 20) - 4, y + hh - 4), fill=(g, g - 2, g - 6, 255) if r.random() < .75 else (112, 84, 58, 255)); x += ww
        y += hh
    t = new(w, h); q = ImageDraw.Draw(t); q.rectangle((130, 170, w - 130, 560), fill=(52, 52, 55, 255)); lt = (166, 172, 186, 255); q.text((w / 2, 270), 'DANIEL & ELENA', font=ff('AbrilFatface', 104), fill=lt, anchor='mm'); q.rectangle((170, 348, w - 170, 356), fill=lt)
    q.text((w / 2, 410), 'PRINTING  ·  ENVELOPES  ·  CARDS', font=ff('Oswald', 46), fill=lt, anchor='mm'); q.text((w / 2, 490), 'READY ON FRIDAY', font=ff('Oswald', 40), fill=lt, anchor='mm')
    im.alpha_composite(t.transpose(Image.FLIP_LEFT_RIGHT)); save(im, 'forme')


@art5
def sheetprint():
    """a printed sheet: six letter heads, blue ink"""
    w, h = 900, 760; im = new(w, h, (226, 220, 204, 255)); d = ImageDraw.Draw(im); c = (44, 66, 104, 255)
    for i in range(2):
        for j in range(3):
            x, y = 225 + i * 450, 60 + j * 250; d.text((x, y + 14), 'DANIEL & ELENA', font=ff('AbrilFatface', 38), fill=c, anchor='mm'); d.rectangle((x - 160, y + 42, x + 160, y + 45), fill=c); d.text((x, y + 64), 'PRINTING  ·  ENVELOPES  ·  CARDS', font=ff('Oswald', 18), fill=c, anchor='mm')
    save(rag(im, 3, .0, .01), 'sheetprint')


@art5
def mainplate():
    im = new(560, 260); d = ImageDraw.Draw(im); c = (30, 24, 14, 255); d.rectangle((12, 12, 548, 248), outline=c, width=6); text(d, (280, 84), 'MAIN SWITCH', ff('Oswald', 78), c, gap=4); d.rectangle((60, 136, 500, 140), fill=c); text(d, (280, 192), 'PRESS  LIGHT  WALL SOCKETS', ff('Oswald', 40), c); save(im, 'mainplate')


@art5
def onoff():
    im = new(200, 700); d = ImageDraw.Draw(im); c = (214, 206, 184, 255); text(d, (100, 70), 'ON', ff('Oswald', 96), c); text(d, (100, 630), 'OFF', ff('Oswald', 96), c); d.line((100, 150, 100, 550), fill=c, width=10); d.polygon([(100, 140), (76, 190), (124, 190)], fill=c); d.polygon([(100, 560), (76, 510), (124, 510)], fill=c); save(rag(im, 5, .26, .34), 'onoff')


@art5
def meter():
    im = new(512, 512); d = ImageDraw.Draw(im); d.ellipse((4, 4, 508, 508), fill=(226, 218, 196, 255)); c = (28, 26, 24, 255)
    for i in range(31):
        a = math.radians(210 - i * 8); r0 = 168 if i % 5 else 146; d.line((256 + r0 * math.cos(a), 290 - r0 * math.sin(a), 256 + 196 * math.cos(a), 290 - 196 * math.sin(a)), fill=c, width=8 if i % 5 == 0 else 4)
        if i % 5 == 0: text(d, (256 + 116 * math.cos(a), 290 - 116 * math.sin(a)), str(i * 2), ff('Oswald', 40), c)
    d.arc((60, 94, 452, 486), 210 + 120, 390 - 60 + 30, fill=(150, 40, 30, 255), width=12); text(d, (256, 372), 'AMPERE', ff('Oswald', 40), c); a = math.radians(210 - 11 * 8); d.line((256, 290, 256 + 178 * math.cos(a), 290 - 178 * math.sin(a)), fill=(120, 26, 20, 255), width=9); d.ellipse((236, 270, 276, 310), fill=c); save(im, 'meter')


@art5
def cambox():
    """paper tape on the lid of the camera box, written with a marker"""
    im = new(620, 300); d = ImageDraw.Draw(im); r = random.Random(3); d.polygon([(10, 26), (606, 10), (612, 272), (18, 290)], fill=(206, 196, 160, 255)); f = ff('PermanentMarker', 74); hand(d, (310, 92), 'EYES 1 + 2', f, (30, 30, 36, 255), r); hand(d, (310, 200), 'corridor', f, (30, 30, 36, 255), r); save(im, 'cambox')


@art5
def warn():
    im = new(400, 360); d = ImageDraw.Draw(im); d.polygon([(200, 14), (388, 344), (12, 344)], fill=(28, 27, 26, 255)); d.polygon([(200, 52), (354, 324), (46, 324)], fill=(204, 170, 62, 255)); d.polygon([(214, 104), (150, 224), (196, 220), (178, 304), (250, 186), (204, 190)], fill=(28, 27, 26, 255)); save(rag(im, 8, .22, .30), 'warn')


@art5
def board():
    """a green circuit board"""
    w, h = 700, 460; im = new(w, h, (32, 72, 52, 255)); d = ImageDraw.Draw(im); r = random.Random(12)
    for _ in range(60):
        x, y = r.randrange(20, w), r.randrange(20, h); p = [(x, y)]
        for _ in range(4): x, y = (x + r.choice((-90, 90, 50)), y) if r.random() < .5 else (x, y + r.choice((-60, 60))); p.append((x, y))
        d.line(p, fill=(74, 124, 88, 255), width=5)
    for _ in range(26): x, y = r.randrange(30, w - 100), r.randrange(30, h - 70); ww, hh = r.choice(((90, 40), (40, 24), (56, 56), (24, 14))); d.rectangle((x, y, x + ww, y + hh), fill=r.choice(((22, 22, 24, 255), (40, 38, 36, 255), (150, 120, 70, 255), (170, 172, 170, 255)))); d.rectangle((x + 3, y - 4, x + ww - 3, y), fill=(180, 180, 172, 255))
    save(im, 'board')


@art5
def phonedial():
    im = new(512, 512); d = ImageDraw.Draw(im); d.ellipse((2, 2, 510, 510), fill=(206, 196, 170, 255)); c = (30, 28, 26, 255)
    for i, t in enumerate('1234567890'): a = math.radians(62 + i * 29); text(d, (256 + 214 * math.cos(a), 256 - 214 * math.sin(a)), t, ff('Oswald', 52), c)
    d.ellipse((166, 166, 346, 346), fill=(232, 226, 208, 255)); f = ff('KalamB', 38); r = random.Random(1); hand(d, (256, 236), 'don\'t', f, (44, 60, 100, 255), r); hand(d, (256, 280), 'pick up', f, (44, 60, 100, 255), r); save(im, 'phonedial')


NAMES = ['BAKER', 'KEYS', 'BARBER', 'FISH', 'TAILOR', 'ICE', 'FLOWERS',
         'RADIO', 'SHOE MAN', 'TYRES', 'CLOCKS', 'GLASS', 'ROOMS', 'BUTCHER',
         'FRUIT', 'LAUNDRY', 'PAINT', 'PRINT SHOP', 'SAL', 'GARAGE', 'BIKES',
         'PIANOS', 'TAXI 4', 'TAXI 9', 'BIRDS', 'TEETH', 'BOATS', 'PHONES',
         'WINDOWS', 'SOUP', 'PAPERS', 'SHIRTS', 'LAMPS', 'KNIVES', 'FRUIT 2']


@art5
def cards():
    """the name cards of the shelf, all in one picture: 7 x 5. Two people wrote them; PRINT SHOP is the oldest card, GARAGE is struck out"""
    w, h = 292, 112; im = new(w * 7, h * 5); d = ImageDraw.Draw(im); r = random.Random(21)
    for i, n in enumerate(NAMES):
        x, y = i % 7 * w, i // 7 * h; old = n == 'PRINT SHOP'; g = r.randint(-12, 8); paper = (188, 170, 128, 255) if old else (222 + g, 214 + g, 194 + g, 255); d.rectangle((x, y, x + w, y + h), fill=paper); c = (44, 62, 104, 255) if r.random() < .55 or old else (34, 32, 34, 255)
        fn = 'KalamB' if i % 3 else 'PermanentMarker'; z = 58
        while d.textlength(n, ff(fn, z)) > w - 44: z -= 2
        d.rectangle((x, y, x + w - 1, y + h - 1), outline=(150, 136, 104, 255), width=3)
        for _ in range(r.randint(0, 3)): u, v, q = x + r.randint(20, w - 20), y + r.randint(16, h - 16), r.randint(4, 12); d.ellipse((u - q, v - q, u + q, v + q), fill=tuple(int(t * .90) for t in paper[:3]) + (255,))
        hand(d, (x + w / 2, y + h / 2 + (8 if i % 3 else 0)), n, ff(fn, z), c, r, 3, r.uniform(-.03, .03))
        if n == 'GARAGE':
            for k in (0, 1): d.line((x + 22, y + 74 + k * 10, x + 150, y + 58 + k * 7, x + w - 22, y + 66 + k * 5), fill=(158, 34, 28, 255), width=8, joint='curve')
    # laid out like the field of the shelf (paper.py: 1.16 x 1.06 studs a field, a card .78 x .30)
    k = 292 / .78; W, H = int(7 * 1.16 * k), int(5 * 1.06 * k); O = new(W, H)
    for i in range(35): O.paste(im.crop((i % 7 * w, i // 7 * h, i % 7 * w + w, i // 7 * h + h)), (int((i % 7 + .5) * 1.16 * k - w / 2), int((i // 7 + .5) * 1.06 * k - h / 2)))
    save(O, 'cards')


@art5
def envfront():
    """front of an envelope from Daniel's shelf: shop's print in the corner, no name (the name stands on the card)"""
    im = new(980, 620, (214, 200, 164, 255)); d = ImageDraw.Draw(im); c = (52, 72, 108, 255); d.text((40, 38), 'DANIEL & ELENA', font=ff('AbrilFatface', 42), fill=c); d.line((40, 96, 372, 96), fill=c, width=3); d.text((40, 102), 'PRINTING', font=ff('Oswald', 26), fill=c); hand(d, (560, 360), 'FRI', ff('PermanentMarker', 150), (30, 30, 36, 255), random.Random(3), 6, -.04); save(im, 'envfront')


@art5
def envback():
    im = new(980, 620, (214, 200, 164, 255)); d = ImageDraw.Draw(im); s = (178, 162, 124, 255); d.line((0, 0, 470, 350, 510, 350, 980, 0), fill=s, width=7, joint='curve'); d.line((0, 620, 420, 316), fill=s, width=5); d.line((980, 620, 560, 316), fill=s, width=5); save(im, 'envback')


@art5
def guncard():
    im = new(700, 420, (226, 220, 206, 255)); d = ImageDraw.Draw(im); r = random.Random(2); f = ff('Kalam', 92); c = (26, 28, 40, 255); hand(d, (350, 150), '20 years.', f, c, r, 2); hand(d, (350, 272), 'Thank you.', f, c, r, 2); save(im, 'guncard')


@art5
def reamlabel():
    im = new(700, 420, (232, 228, 214, 255)); d = ImageDraw.Draw(im); c = (54, 76, 116, 255); d.rectangle((0, 0, 700, 96), fill=c); text(d, (350, 48), 'LETTER PAPER', ff('Oswald', 60), (232, 228, 214, 255), gap=6); text(d, (350, 214), '500', ff('AbrilFatface', 170), c); text(d, (350, 356), 'SHEETS   70 g   WHITE', ff('Oswald', 48), c); save(im, 'reamlabel')


@art5
def rolltag():
    im = new(700, 390, (228, 222, 206, 255)); d = ImageDraw.Draw(im); r = random.Random(6); c = (54, 76, 116, 255); d.rectangle((14, 14, 686, 376), outline=c, width=8); text(d, (350, 110), 'WHITE  70 g', ff('Oswald', 110), c); hand(d, (350, 270), 'keep dry!', ff('KalamB', 130), (34, 36, 48, 255), r, 4, -.03); save(im, 'rolltag')


@art5
def rollend():
    """end of a paper roll: rings, dents, cardboard core"""
    n = 900; im = new(n, n); d = ImageDraw.Draw(im); r = random.Random(4); d.ellipse((0, 0, n, n), fill=(204, 194, 170, 255))
    for i in range(70): q = 446 - i * 5; g = r.randint(-22, 10); d.ellipse((450 - q, 450 - q, 450 + q, 450 + q), outline=(200 + g, 190 + g, 166 + g, 255), width=5)
    for _ in range(9): a = r.uniform(0, tau); q = r.uniform(150, 420); x, y = 450 + q * math.cos(a), 450 + q * math.sin(a); b = r.uniform(12, 40); d.ellipse((x - b, y - b * .5, x + b, y + b * .5), fill=(190, 179, 154, 255))
    d.ellipse((340, 340, 560, 560), fill=(128, 98, 64, 255)); d.ellipse((364, 364, 536, 536), fill=(16, 14, 12, 255)); save(im, 'rollend')


def month(d, x0, y0, w, h, c, red, fnt):
    """a month that begins on a Thursday and has 30 days: its Fridays are 2 9 16 23 30. Gives back the middle of every day"""
    cw, ch = w / 7, h / 6; at = {}
    for i, t in enumerate('MTWTFSS'): d.text((x0 + cw * (i + .5), y0 + ch * .5), t, font=ff(fnt, ch * .52), fill=red if i == 4 else c, anchor='mm')
    for q in range(1, 31): k = q + 2; x, y = x0 + cw * (k % 7 + .5), y0 + ch * (k // 7 + 1.5); at[q] = (x, y, cw, ch); d.text((x, y), str(q), font=ff(fnt, ch * .62), fill=red if k % 7 == 4 else c, anchor='mm')
    return at


@art5
def calfriday():
    """hung up by Vargo's people: every Friday crossed out but the 30th"""
    w, h = 700, 1000; im = new(w, h, (226, 220, 202, 255)); d = ImageDraw.Draw(im); r = random.Random(9); a = A.fractal(w, 420, 31, 3, 6); b = np.zeros((420, w, 4), 'uint8'); yy = np.linspace(0, 1, 420)[:, None]
    sky = np.stack([150 + 60 * yy + 26 * a, 160 + 44 * yy + 24 * a, 166 + 22 * yy + 20 * a], -1); wall = yy > .66 + .02 * (a - .5); salt = np.stack([206 + 30 * a, 204 + 28 * a, 200 + 26 * a], -1); q = np.where(wall[..., None], salt, sky); b[..., :3] = np.clip(q, 0, 255); b[..., 3] = 255; im.paste(Image.fromarray(b), (0, 40))      # salt pans, morning
    for i in range(5): x = 90 + i * 128; d.polygon([(x - 50, 340 - i % 2 * 14), (x, 268 - i % 2 * 20), (x + 54, 340 - i % 2 * 14)], fill=(224, 222, 216, 255)); d.polygon([(x, 268 - i % 2 * 20), (x + 54, 340 - i % 2 * 14), (x + 6, 340 - i % 2 * 14)], fill=(168, 172, 178, 255))
    d.rectangle((0, 0, w, 44), fill=(70, 72, 76, 255)); d.text((w / 2, 500), 'SALT WORKS', font=ff('Oswald', 52), fill=(60, 62, 66, 255), anchor='mm'); at = month(d, 40, 540, w - 80, 430, (52, 50, 48, 255), (154, 40, 34, 255), 'Oswald')
    for q in (2, 9, 16, 23):
        x, y, cw, ch = at[q]
        for sx in (1, -1): d.line([(x - sx * 36 + r.uniform(-5, 5), y - 32 + r.uniform(-4, 4)), (x + r.uniform(-4, 4), y), (x + sx * 36 + r.uniform(-5, 5), y + 32 + r.uniform(-4, 4))], fill=(26, 26, 30, 255), width=9, joint='curve')
    save(im, 'calfriday')


@art5
def calshop():
    """the shop's own calendar, printed on the press in this room. Somebody struck out every day in blue pencil, up to the eighth"""
    w, h = 700, 1000; im = new(w, h, (206, 192, 158, 255)); d = ImageDraw.Draw(im); r = random.Random(5); c = (56, 76, 112, 255); d.rectangle((28, 28, w - 28, 420), outline=c, width=5); text(d, (350, 130), 'DANIEL', ff('AbrilFatface', 122), c); text(d, (350, 228), '&', ff('AbrilFatface', 84), c); text(d, (350, 328), 'ELENA', ff('AbrilFatface', 122), c); text(d, (350, 462), 'PRINTING  ·  ENVELOPES  ·  CARDS', ff('Oswald', 36), c)
    im = rag(im, 6, .0, .01); d = ImageDraw.Draw(im); at = month(d, 40, 510, w - 80, 450, c, c, 'Oswald')
    for q in range(1, 9): x, y, cw, ch = at[q]; d.line([(x - 34 + r.uniform(-5, 5), y + 26 + r.uniform(-5, 5)), (x + r.uniform(-5, 5), y + r.uniform(-4, 4)), (x + 34 + r.uniform(-5, 5), y - 26 + r.uniform(-5, 5))], fill=(30, 48, 92, 230), width=7, joint='curve')
    n = np.asarray(im).astype(float); f = A.fractal(w, h, 77, 2, 6)[..., None]; n[..., :3] *= .82 + .22 * f; save(Image.fromarray(np.clip(n, 0, 255).astype('uint8')), 'calshop')


@art5
def cancan():
    im = new(600, 300, (40, 60, 98, 255)); d = ImageDraw.Draw(im); c = (222, 214, 192, 255); d.rectangle((0, 24, 600, 34), fill=c); d.rectangle((0, 266, 600, 276), fill=c); text(d, (300, 116), 'PRESS INK', ff('AbrilFatface', 92), c); text(d, (300, 214), 'BLUE  No. 9', ff('Oswald', 58), c); save(im, 'cancan')


@art5
def lettercase():
    """a type case from above: compartments of many sizes full of small metal letters"""
    w, h = 1500, 900; im = new(w, h, (52, 38, 28, 255)); d = ImageDraw.Draw(im); r = random.Random(33)
    def cell(x0, y0, x1, y1):
        d.rectangle((x0, y0, x1, y1), fill=(34, 26, 22, 255)); k = r.uniform(.1, .95) * (x1 - x0) * (y1 - y0) / 120
        for _ in range(int(k)): x, y = r.uniform(x0 + 6, x1 - 12), r.uniform(y0 + 6, y1 - 12); g = r.randint(92, 184); l = r.uniform(10, 24); a = r.uniform(0, 3.14); d.line((x, y, min(x1 - 4, max(x0 + 4, x + l * math.cos(a))), min(y1 - 4, max(y0 + 4, y + l * math.sin(a)))), fill=(g, g, g + 6, 255), width=r.choice((5, 6, 8)))
    def split(x0, y0, x1, y1, n):
        if n == 0 or (n < 3 and r.random() < .2): cell(x0 + 5, y0 + 5, x1 - 5, y1 - 5); return
        if x1 - x0 > (y1 - y0) * 1.1: m = x0 + (x1 - x0) * r.choice((.33, .5, .5, .66)); split(x0, y0, m, y1, n - 1); split(m, y0, x1, y1, n - 1)
        else: m = y0 + (y1 - y0) * r.choice((.33, .5, .5)); split(x0, y0, x1, m, n - 1); split(x0, m, x1, y1, n - 1)
    split(12, 12, w / 2 - 6, h - 12, 6); split(w / 2 + 6, 12, w - 12, h - 12, 6); save(im, 'lettercase')


if __name__ == '__main__':
    if not os.path.exists(A.ART + '/scratch.png'): A.DO['scratch']()
    for n in sys.argv[1:] or ONLY: ONLY[n]()
