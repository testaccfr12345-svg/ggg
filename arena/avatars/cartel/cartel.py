import sys, math
sys.path.insert(0, '/tmp/claude-0/s/616169558719/scratchpad/av')
import numpy as np
from PIL import Image, ImageDraw
import bake as B
from tat import Ink

A = B.A
SIDES = B.SIDES
GOLD = (214, 172, 64)


def setup():
    B.reset()
    B.HIGH.clear()
    B.MATS.clear()
    T = B.Part('T', (0, 0, 0), (2, 1, 2), B.TORSO)
    R = B.Part('RA', (-4, 0, 0), (1, 1, 2), B.RA)
    L = B.Part('LA', (4, 0, 0), (1, 1, 2), B.LA)
    return T, R, L, [T, R, L]


def rect(M, p, k, a0, b0, a1, b1, c):
    M.poly(p, k, [(a0, b0), (a1, b0), (a1, b1), (a0, b1)], c)


def sleeve_folds(M, p, inner, b0=0.0, b1=2.0):
    for k in SIDES:
        for b, amp, n, ph, w, s in ((1.02, 0.04, 3, 0, 0.06, 1.0), (0.9, 0.03, 4, 2.0, 0.05, 0.8), (0.58, 0.03, 4, 0.7, 0.06, 0.9), (1.4, 0.03, 3, 1.2, 0.05, 0.6)):
            if b0 < b < b1:
                M.fold(p, k, B.wavy(0, 1, b, amp, n, ph), w, s)
    if b1 > 1.6:
        M.fold(p, inner, [(0.1, 1.95), (0.5, 1.55), (0.7, 1.4)], 0.06, 0.9)
        M.seam(p, inner, [(0.5, max(b0, 0.3)), (0.5, 2)])


def torso_folds(M, T, top=2.0):
    M.fold(T, 'F', [(0.15, 0.85), (0.5, 0.62), (0.85, 0.5)], 0.05, 0.5)
    M.fold(T, 'F', [(1.85, 0.85), (1.5, 0.62), (1.15, 0.5)], 0.05, 0.5)
    M.fold(T, 'B', [(0.15, 1.4), (0.5, 1.0), (0.75, 0.7)], 0.07, 0.7)
    M.fold(T, 'B', [(1.85, 1.4), (1.5, 1.0), (1.25, 0.7)], 0.07, 0.7)
    for k in SIDES:
        w, _ = T.dims(k)
        M.fold(T, k, B.wavy(0, w, 0.36, 0.03, 5), 0.07, 1.0)
        M.seam(T, k, B.wavy(0, w, 0.27, 0.02, 7, 0.5), 0.03, 0.7)


def chain(T, k, a0, a1, top, low, r=0.026, pendant=True):
    n = int((a1 - a0) / 0.045) + 1
    for i in range(n + 1):
        u = i / n
        a = a0 + (a1 - a0) * u
        b = top - (top - low) * (1 - (2 * u - 1) ** 2)
        B.disc(T, k, a, b, r * (1.0 if i % 2 else 0.8), 0.022, GOLD, 0.04)
    if pendant:
        c = (a0 + a1) / 2
        B.disc(T, k, c, low - 0.1, 0.085, 0.03, GOLD, 0.04)
        B.disc(T, k, c, low - 0.1, 0.05, 0.012, B.mul(GOLD, 0.7), 0.07)


def sleeve_tats(ink, R, L):
    sd = 1
    for p in (R, L):
        for k in SIDES:
            ink.shade(p, k, 0, 0.36, 1, 1.72, sd, 55)
            sd += 1
    ink.skull(R, 'F', 0.5, 0.7, 0.3)
    ink.rose(R, 'F', 0.5, 1.4, 0.2)
    ink.dagger(R, 'R', 0.5, 0.95, 0.9, 0.0)
    ink.rose(R, 'R', 0.5, 1.42, 0.17)
    ink.web(R, 'B', 0.5, 1.0, 0.38)
    ink.star(R, 'B', 0.5, 1.5, 0.13)
    ink.text(R, 'L', 0.5, 1.0, 'Sicario', 0.22, 90)
    ink.text(L, 'F', 0.5, 1.0, 'Plata o Plomo', 0.2, 90)
    ink.skull(L, 'L', 0.5, 1.3, 0.27)
    ink.flames(L, 'L', 0.0, 1.0, 0.36, 0.55)
    ink.rose(L, 'B', 0.5, 0.72, 0.2)
    ink.dagger(L, 'B', 0.5, 1.35, 0.55, 0.0)
    ink.text(L, 'R', 0.5, 1.0, 'Familia', 0.22, 90)
    for p in (R, L):
        for k in SIDES:
            ink.wire(p, k, 0, 1, 1.8, 0.045)
            ink.band(p, k, 0.3, 0.36)


def forearm_tats(ink, R, L):
    sd = 31
    for p in (R, L):
        for k in SIDES:
            ink.shade(p, k, 0, 0.36, 1, 0.98, sd, 50)
            sd += 1
    ink.skull(R, 'F', 0.5, 0.64, 0.22)
    ink.dagger(R, 'R', 0.5, 0.64, 0.5, 0.0)
    ink.web(R, 'B', 0.5, 0.66, 0.26)
    ink.text(L, 'F', 0.5, 0.66, 'Lealtad', 0.17, 90)
    ink.rose(L, 'L', 0.5, 0.64, 0.16)
    ink.flames(L, 'B', 0.0, 1.0, 0.36, 0.4)
    ink.star(L, 'R', 0.5, 0.66, 0.12)
    ink.star(R, 'L', 0.5, 0.66, 0.12)
    for p in (R, L):
        for k in SIDES:
            ink.band(p, k, 0.3, 0.35)


def finish(M, ink, parts, cfg, seed):
    M.alb = B.mottle(M.alb, seed, 0.05)
    if ink:
        ink.apply(M.alb)
    hm = M.height()
    path = cfg['out'] + '_salb.png'
    M.alb.save(path)
    for p in parts:
        B.shell(p, hm, path)


def shirt_cut(T):
    cut = np.zeros((B.PH, B.PW), bool)
    for k in SIDES:
        x0, y0, x1, y1 = [int(v) for v in T.rect(k)]
        yb = int(T.pix(k, 0, 0.22)[1])
        cut[yb:y1, x0:x1] = True
    x0, y0, x1, y1 = [int(v) for v in T.rect('D')]
    cut[y0:y1, x0:x1] = True
    return cut


def bake_out(M, T, parts, cfg, kind, cut):
    tgt, tex = B.target(parts)
    alb = B.bake(tgt, tex, 'DIFFUSE', 1)
    nrm = B.bake(tgt, tex, 'NORMAL', 1, True)
    ao = B.bake(tgt, tex, 'AO', cfg.get('ao_samples', 32))
    B.compose(M, alb, ao, nrm, parts, cfg['out'] + kind, cut)


def hands(M, R, L, skin, top=0.3):
    for p in (R, L):
        M.fill(p, 'D', skin)
        for k in SIDES:
            rect(M, p, k, 0, 0, 1, top, skin)


def boss_shirt(cfg):
    T, R, L, parts = setup()
    skin = tuple(cfg['skin'])
    wh = (234, 232, 226)
    vest = (24, 24, 27)
    satin = (52, 52, 58)
    M = B.Maps()
    for p in parts:
        for k in ('F', 'B', 'L', 'R', 'U', 'D'):
            M.fill(p, k, wh)
    for k in ('L', 'R'):
        rect(M, T, k, 0, 0, 1, 1.75, vest)
    rect(M, T, 'B', 0, 0, 2, 1.75, satin)
    rect(M, T, 'F', 0, 0, 2, 2, vest)
    M.poly(T, 'F', [(0.58, 2.0), (1.0, 1.0), (1.42, 2.0)], wh)
    M.poly(T, 'F', [(0.84, 2.0), (1.0, 1.72), (1.16, 2.0)], skin)
    hands(M, R, L, skin, 0.28)
    torso_folds(M, T)
    M.seam(T, 'B', [(0, 1.75), (2, 1.75)])
    for k in ('L', 'R'):
        M.seam(T, k, [(0.5, 0), (0.5, 1.75)])
    for p, inner in ((R, 'L'), (L, 'R')):
        sleeve_folds(M, p, inner, 0.4)
        M.seam(p, 'U', [(0, 0.5), (1, 0.5)])
    ink = Ink((B.PW, B.PH), skin)
    finish(M, ink, parts, cfg, 5)
    for sgn in (1, -1):
        X = (lambda a: a) if sgn == 1 else (lambda a: 2 - a)
        poly = [(X(0.03), 0.1), (X(1.0), 0.0), (X(1.0), 1.0), (X(0.58), 2.0), (X(0.03), 2.0)]
        B.slab(T, 'F', poly if sgn == 1 else poly[::-1], 0.03, vest, 0.0, 0.012)
        cp = [(X(0.6), 2.0), (X(0.84), 2.0), (X(0.98), 1.74), (X(0.8), 1.62)]
        B.slab(T, 'F', cp if sgn == 1 else cp[::-1], 0.02, wh, 0.0, 0.008)
    for b in (0.22, 0.42, 0.62, 0.82):
        B.disc(T, 'F', 1.07, b, 0.035, 0.016, (60, 58, 56), 0.03)
    for c in (0.42, 1.58):
        B.box(T, 'F', c - 0.2, 0.55, c + 0.2, 0.6, 0.01, B.mul(vest, 1.3), 0.03, 0.003)
    B.box(T, 'F', 0.22, 1.32, 0.52, 1.36, 0.01, B.mul(vest, 1.3), 0.03, 0.003)
    B.box(T, 'B', 0.6, 0.5, 1.4, 0.62, 0.02, satin, 0.0, 0.006)
    chain(T, 'F', 0.6, 1.4, 2.0, 1.05, 0.026, True)
    for p, outer in ((R, 'R'), (L, 'L')):
        B.band(p, 0.28, 0.46, 0.035, B.mul(wh, 0.97))
        B.disc(p, outer, 0.5, 0.37, 0.03, 0.015, (190, 190, 186), 0.035)
    B.band(L, 0.46, 0.52, 0.04, GOLD, 0.01)
    bake_out(M, T, parts, cfg, '_shirt.png', shirt_cut(T))


def guard_shirt(cfg):
    T, R, L, parts = setup()
    skin = tuple(cfg['skin'])
    fab = tuple(cfg['shirt'])
    M = B.Maps()
    for p in parts:
        for k in ('F', 'B', 'L', 'R', 'U', 'D'):
            M.fill(p, k, fab)
    M.poly(T, 'F', [(0.56, 2.0), (1.0, 1.3), (1.44, 2.0)], skin)
    hands(M, R, L, skin)
    for p in (R, L):
        for k in SIDES:
            rect(M, p, k, 0, 0, 1, 0.98, skin)
    torso_folds(M, T)
    M.seam(T, 'B', [(0, 1.55), (2, 1.55)])
    for k in ('L', 'R'):
        M.seam(T, k, [(0.5, 0), (0.5, 2)])
    for p, inner in ((R, 'L'), (L, 'R')):
        sleeve_folds(M, p, inner, 1.15)
        M.seam(p, 'U', [(0, 0.5), (1, 0.5)])
    ink = Ink((B.PW, B.PH), skin)
    forearm_tats(ink, R, L)
    ink.text(T, 'F', 1.0, 1.84, 'Muerte', 0.12)
    ink.skull(T, 'F', 1.0, 1.55, 0.09)
    finish(M, ink, parts, cfg, 7)
    for sgn in (1, -1):
        X = (lambda a: a) if sgn == 1 else (lambda a: 2 - a)
        poly = [(X(0.56), 2.0), (X(0.3), 2.0), (X(0.5), 1.58), (X(0.98), 1.3)]
        B.slab(T, 'F', poly if sgn == 1 else poly[::-1], 0.03, B.mul(fab, 1.1), 0.0, 0.012)
    B.box(T, 'B', 0.55, 1.86, 1.45, 2.0, 0.035, B.mul(fab, 1.1))
    B.box(T, 'F', 0.95, 0.22, 1.07, 1.3, 0.016, B.mul(fab, 1.05), 0.0, 0.006)
    for b in (1.1, 0.8, 0.5):
        B.disc(T, 'F', 1.01, b, 0.03, 0.016, (200, 196, 186), 0.016)
    chain(T, 'F', 0.66, 1.34, 2.0, 1.4, 0.024, True)
    for p in (R, L):
        B.band(p, 0.98, 1.2, 0.04, B.mul(fab, 1.12), 0.02)
        B.band(p, 1.06, 1.1, 0.045, B.mul(fab, 0.8), 0.006)
    B.band(L, 0.36, 0.44, 0.03, GOLD, 0.01)
    bake_out(M, T, parts, cfg, '_shirt.png', shirt_cut(T))


def tank_shirt(cfg):
    T, R, L, parts = setup()
    skin = tuple(cfg['skin'])
    fab = tuple(cfg['shirt'])
    M = B.Maps()
    for p in parts:
        for k in ('F', 'B', 'L', 'R', 'U', 'D'):
            M.fill(p, k, skin)
    for k in ('F', 'B'):
        M.poly(T, k, [(0, 0), (2, 0), (2, 1.5), (1.72, 1.62), (1.6, 2.0), (1.3, 2.0), (1.22, 1.7), (1.0, 1.6), (0.78, 1.7), (0.7, 2.0), (0.4, 2.0), (0.28, 1.62), (0, 1.5)], fab)
    for k in ('L', 'R'):
        M.poly(T, k, [(0, 0), (1, 0), (1, 1.5), (0.5, 1.38), (0, 1.5)], fab)
    rect(M, T, 'U', 0.4, 0, 0.7, 1, fab)
    rect(M, T, 'U', 1.3, 0, 1.6, 1, fab)
    torso_folds(M, T)
    for k in ('F', 'B'):
        for a in np.arange(0.1, 2.0, 0.12):
            M.seam(T, k, [(a, 0.05), (a, 1.45)], 0.012, 0.35)
    ink = Ink((B.PW, B.PH), skin)
    sleeve_tats(ink, R, L)
    ink.text(T, 'F', 1.0, 1.84, 'Familia', 0.15)
    ink.star(T, 'F', 0.14, 1.76, 0.08)
    ink.star(T, 'F', 1.86, 1.76, 0.08)
    ink.skull(T, 'B', 1.0, 1.82, 0.12)
    ink.rose(T, 'L', 0.5, 1.62, 0.09)
    ink.rose(T, 'R', 0.5, 1.62, 0.09)
    finish(M, ink, parts, cfg, 9)
    chain(T, 'F', 0.74, 1.26, 2.0, 1.55, 0.026, True)
    bake_out(M, T, parts, cfg, '_shirt.png', shirt_cut(T))


def carrier_shirt(cfg):
    T, R, L, parts = setup()
    skin = tuple(cfg['skin'])
    cc = tuple(cfg['shirt'])
    M = B.Maps()
    for p in parts:
        for k in ('F', 'B', 'L', 'R', 'U', 'D'):
            M.fill(p, k, skin)
    rect(M, T, 'F', 0.28, 0.56, 1.72, 1.88, cc)
    rect(M, T, 'B', 0.28, 0.56, 1.72, 1.88, cc)
    for k in SIDES:
        w, _ = T.dims(k)
        rect(M, T, k, 0, 0.6, w, 0.98, cc)
    for k, x in (('U', 0.3), ('U', 1.4)):
        rect(M, T, k, x, 0, x + 0.3, 1, cc)
    ink = Ink((B.PW, B.PH), skin)
    sleeve_tats(ink, R, L)
    ink.text(T, 'F', 1.0, 0.44, 'Lealtad', 0.2)
    ink.skull(T, 'F', 0.13, 1.3, 0.11)
    ink.skull(T, 'F', 1.87, 1.3, 0.11)
    ink.text(T, 'F', 1.0, 1.94, 'Sangre Fria', 0.09)
    for k in ('L', 'R'):
        ink.rose(T, k, 0.5, 1.35, 0.2)
        ink.star(T, k, 0.5, 0.42, 0.09)
    ink.web(T, 'B', 0.14, 1.55, 0.24)
    ink.web(T, 'B', 1.86, 1.55, 0.24)
    ink.text(T, 'B', 1.0, 0.42, 'Plata o Plomo', 0.16)
    finish(M, ink, parts, cfg, 13)
    dk = B.mul(cc, 0.8)
    B.box(T, 'F', 0.28, 0.56, 1.72, 1.88, 0.09, cc, 0.0, 0.03)
    B.box(T, 'B', 0.28, 0.56, 1.72, 1.88, 0.09, cc, 0.0, 0.03)
    B.band(T, 0.6, 0.98, 0.05, cc, 0.03)
    for k in ('F', 'B'):
        for b in (1.2, 1.38, 1.56):
            B.box(T, k, 0.34, b - 0.025, 1.66, b + 0.025, 0.012, dk, 0.09, 0.004)
    for c in (0.6, 1.0, 1.4):
        B.box(T, 'F', c - 0.18, 0.6, c + 0.18, 1.08, 0.1, B.mul(cc, 1.08), 0.09, 0.02)
        B.box(T, 'F', c - 0.19, 0.96, c + 0.19, 1.12, 0.03, B.mul(cc, 1.15), 0.19, 0.01)
        B.box(T, 'F', c - 0.05, 0.98, c + 0.05, 1.04, 0.012, (24, 24, 24), 0.22, 0.004)
    B.box(T, 'F', 0.75, 1.62, 1.25, 1.82, 0.05, B.mul(cc, 1.05), 0.09, 0.012)
    for x in (0.3, 1.4):
        B.box(T, 'U', x, 0.05, x + 0.3, 0.95, 0.06, cc, 0.0, 0.02)
        B.box(T, 'F', x, 1.88, x + 0.3, 2.0, 0.06, cc, 0.0, 0.01)
        B.box(T, 'B', 2 - x - 0.3, 1.88, 2 - x, 2.0, 0.06, cc, 0.0, 0.01)
    B.box(T, 'F', 1.45, 1.4, 1.68, 1.6, 0.03, (30, 30, 30), 0.09, 0.01)
    bake_out(M, T, parts, cfg, '_shirt.png', shirt_cut(T))


def dashes(M, p, k, pts, col):
    d = M.ad
    P = [p.pix(k, a, b) for a, b in pts]
    for (x0, y0), (x1, y1) in zip(P, P[1:]):
        L = math.hypot(x1 - x0, y1 - y0)
        t = 0.0
        while t < L:
            e = min(L, t + 6)
            d.line([(x0 + (x1 - x0) * t / L, y0 + (y1 - y0) * t / L), (x0 + (x1 - x0) * e / L, y0 + (y1 - y0) * e / L)], fill=col, width=2)
            t += 10


def legs_setup():
    B.reset()
    B.HIGH.clear()
    B.MATS.clear()
    T = B.Part('T', (0, 0, 0), (2, 1, 2), B.TORSO)
    R = B.Part('RL', (-4, 0, 0), (1, 1, 2), B.RA)
    L = B.Part('LL', (4, 0, 0), (1, 1, 2), B.LA)
    return T, R, L, [T, R, L]


def trousers(cfg, jeans):
    T, R, L, parts = legs_setup()
    fab = tuple(cfg['pants'])
    belt = tuple(cfg.get('belt', (22, 20, 19)))
    boot = tuple(cfg.get('boot', (20, 19, 18)))
    st = tuple(cfg.get('stitch', (196, 150, 72)))
    M = B.Maps()
    for p in parts:
        for k in ('F', 'B', 'L', 'R', 'U', 'D'):
            M.fill(p, k, fab)
    for p in (R, L):
        M.fill(p, 'D', (14, 13, 12))
    if jeans:
        lt = B.mul(fab, 1.28)
        im = Image.new('L', (B.PW, B.PH), 0)
        dd = ImageDraw.Draw(im)
        for p in (R, L):
            for k in ('F', 'B'):
                x0, y0 = p.pix(k, 0.18, 1.75)
                x1, y1 = p.pix(k, 0.82, 0.95)
                dd.ellipse([x0, y0, x1, y1], fill=120)
                x0, y0 = p.pix(k, 0.25, 0.95)
                x1, y1 = p.pix(k, 0.75, 0.6)
                dd.ellipse([x0, y0, x1, y1], fill=90)
        from PIL import ImageFilter
        im = im.filter(ImageFilter.GaussianBlur(18))
        M.alb.paste(Image.new('RGB', (B.PW, B.PH), lt), (0, 0), im)
    for p, outer, inner in ((R, 'R', 'L'), (L, 'L', 'R')):
        oa = 0.0 if outer == 'R' else 1.0
        ia = 1 - oa
        M.seam(p, inner, [(0.5, 0.45), (0.5, 2)])
        M.seam(p, outer, [(0.5, 0.45), (0.5, 2)])
        M.seam(p, 'F', [(oa, 1.55), (abs(oa - 0.2), 1.8), (abs(oa - 0.32), 2.0)], 0.025, 1.0)
        if jeans:
            dashes(M, p, inner, [(0.44, 0.45), (0.44, 2)], st)
            dashes(M, p, outer, [(0.56, 0.45), (0.56, 2)], st)
            dashes(M, p, 'F', [(abs(oa - 0.04), 1.55), (abs(oa - 0.23), 1.78), (abs(oa - 0.36), 1.97)], st)
            for i in range(4):
                b = 1.62 + i * 0.07
                M.fold(p, 'F', [(ia, b), (abs(ia - 0.22), b - 0.06), (abs(ia - 0.38), b - 0.05)], 0.035, 0.7)
        else:
            M.fold(p, 'F', [(0.5, 0.46), (0.5, 1.95)], 0.025, 0.9)
        for k in SIDES:
            M.fold(p, k, B.wavy(0, 1, 0.98, 0.04, 3), 0.06, 0.9)
            M.fold(p, k, B.wavy(0, 1, 0.55, 0.03, 5), 0.06, 1.1)
            M.fold(p, k, B.wavy(0, 1, 0.64, 0.03, 4, 2.0), 0.06, 0.9)
        M.fold(p, 'B', B.wavy(0, 1, 1.0, 0.05, 2), 0.07, 1.0)
        if jeans:
            dashes(M, p, 'B', [(0.21, 1.83), (0.21, 1.4), (0.5, 1.33), (0.79, 1.4), (0.79, 1.83)], st)
    for k in SIDES:
        w, _ = T.dims(k)
        M.seam(T, k, [(0, 0.03), (w, 0.03)])
    M.seam(T, 'F', [(1.0, 0), (1.0, 0.32)])
    if jeans:
        dashes(M, T, 'F', [(1.06, 0.0), (1.06, 0.26), (0.98, 0.34)], st)
    M.alb = B.mottle(M.alb, 23, 0.08 if jeans else 0.05)
    hm = M.height()
    path = cfg['out'] + '_palb.png'
    M.alb.save(path)
    for p in parts:
        B.shell(p, hm, path)
    B.band(T, 0.04, 0.26, 0.03, belt, 0.012)
    B.box(T, 'F', 0.82, 0.03, 1.18, 0.27, 0.03, GOLD, 0.03, 0.01)
    B.box(T, 'F', 0.88, 0.08, 1.12, 0.22, 0.01, B.mul(GOLD, 0.75), 0.06, 0.004)
    for k, cs in (('F', (0.32, 1.68)), ('B', (0.3, 1.0, 1.7)), ('L', (0.5,)), ('R', (0.5,))):
        for c in cs:
            B.box(T, k, c - 0.035, 0.0, c + 0.035, 0.3, 0.012, fab, 0.03, 0.004)
    for p in (R, L):
        if jeans:
            B.slab(p, 'B', [(0.18, 1.86), (0.18, 1.4), (0.5, 1.3), (0.82, 1.4), (0.82, 1.86)][::-1], 0.025, fab)
        else:
            B.box(p, 'B', 0.22, 1.66, 0.78, 1.7, 0.01, B.mul(fab, 0.7), 0.0, 0.003)
        B.band(p, 0.0, 0.4, 0.05, boot, 0.025)
        B.band(p, 0.0, 0.07, 0.07, (10, 10, 9), 0.015)
        B.box(p, 'F', 0.12, 0.07, 0.88, 0.2, 0.02, B.mul(boot, 1.2), 0.05, 0.02)
        if cfg.get('boot_stitch'):
            for k in SIDES:
                M.stitch(p, k, [(0.05, 0.3), (0.5, 0.22), (0.95, 0.3)])
    tgt, tex = B.target(parts)
    alb = B.bake(tgt, tex, 'DIFFUSE', 1)
    nrm = B.bake(tgt, tex, 'NORMAL', 1, True)
    ao = B.bake(tgt, tex, 'AO', cfg.get('ao_samples', 32))
    cut = np.zeros((B.PH, B.PW), bool)
    for k in SIDES:
        x0, y0, x1, y1 = [int(v) for v in T.rect(k)]
        yb = int(T.pix(k, 0, 0.32)[1])
        cut[y0:yb, x0:x1] = True
    x0, y0, x1, y1 = [int(v) for v in T.rect('U')]
    cut[y0:y1, x0:x1] = True
    B.compose(M, alb, ao, nrm, parts, cfg['out'] + '_pants.png', cut)


if __name__ == '__main__':
    {'boss': boss_shirt, 'guard': guard_shirt, 'tank': tank_shirt, 'carrier': carrier_shirt}[A['style']](A)
    pk = A.get('pants_style', 'slacks')
    if A.get('shirt_only'):
        pass
    elif pk == 'cargo':
        B.pants(A)
    else:
        trousers(A, pk == 'jeans')
