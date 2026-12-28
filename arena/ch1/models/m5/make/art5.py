#!/usr/bin/env python3
"""Pictures drawn by us for this set (plates, cards, calendars, names). python3 art5.py [name ..]"""
import os, sys
import kit_paths; os.environ['HIT_WORK_MONEY'] = kit_paths.WORK; sys.path.insert(0, kit_paths.MONEY)
import art as A; from art import *; import numpy as np
F5 = kit_paths.WORK + '/fonts/'; ff = lambda n, s: ImageFont.truetype(F5 + n + '.ttf', int(s)); ONLY = {}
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
    im = new(640, 300); d = ImageDraw.Draw(im); c = (34, 26, 14, 255); d.rounded_rectangle((14, 14, 626, 286), 22, outline=c, width=7)
    text(d, (320, 74), 'STOP CYLINDER PRESS', ff('Oswald', 46), c, gap=4); text(d, (320, 146), 'No. 3', ff('AbrilFatface', 74), c); text(d, (320, 212), '1100 SHEETS AN HOUR', ff('Oswald', 38), c, gap=3); text(d, (320, 258), 'KEEP HANDS OFF THE FLYER', ff('Oswald', 26), c, gap=3); save(im, 'pressplate')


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


if __name__ == '__main__':
    if not os.path.exists(A.ART + '/scratch.png'): A.DO['scratch']()
    for n in sys.argv[1:] or ONLY: ONLY[n]()
