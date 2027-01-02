# PressOld: stop cylinder press (hero). The table with the letters runs to and fro under the drum, the flyer lays the sheets on the pile.
# Sets Press (frame) and PressMove (all that runs). python press.py uv|C|N|R|write [move|frame]
from surfs5 import *
CX, CY, CR = .2, 4.36, 1.20             # drum
SX, SY = 3.45, 2.05                     # shaft of the flywheel
BT = 3.02                               # upper side of the bed
FZ = 1.85; FT = .30                     # side frames: middle, thickness
R1, R2, R3 = 1.32, 1.12, .46            # drum gear, middle gear, small gear
_d = math.hypot(SX - CX, SY - CY); _a = ((R1 + R2) ** 2 - (R2 + R3) ** 2 + _d ** 2) / (2 * _d); _h = -math.sqrt(max(0, (R1 + R2) ** 2 - _a ** 2)); _u = ((SX - CX) / _d, (SY - CY) / _d)
IX, IY = CX + _u[0] * _a - _u[1] * _h, CY + _u[1] * _a + _u[0] * _h
FP = (-3.55, 3.86)                      # flyer
FA = (2.35, 6.62)                       # feed arm
LV = (-1.35, 1.75)                      # lever
MX, MY = 5.75, .86                      # motor
F = {}; F2 = {}; M = {}
fd = lambda c, n: 3.6 if n[2] > .9 and abs(c[0] + .55) < .02 and abs(c[1] - 2.72) < .02 and c[2] > 2.08 else (1.25 if n[2] > .6 else .30 if n[2] < -.6 else .7 if n[1] > .6 else .25 if n[1] < -.6 else .6) * (.55 if c[2] < -1.2 else 1)


def sup(cx, cy, a, b, n, p=4.0):
    """soft square opening, point i in the direction i / n (partner of rectn)"""
    o = []
    for x, y in rectn(n, 2 * a, 2 * b): k = (abs(x / a) ** p + abs(y / b) ** p) ** (-1 / p); o.append((cx + x * k, cy + y * k))
    return o


def bay(s, x0, x1, y0, y1, z, t, mat, rim=.24, n=24):
    """one field of a cast frame with a rounded opening and a bead round it"""
    cx, cy = (x0 + x1) / 2, (y0 + y1) / 2; O = rectn(n, x1 - x0, y1 - y0, cx, cy); a, b = (x1 - x0) / 2 - rim, (y1 - y0) / 2 - rim; I = sup(cx, cy, a, b, n); J = sup(cx, cy, a + .07, b + .07, n); K = sup(cx, cy, a - .01, b - .01, n); f = z + t / 2; g = z - t / 2; e = .05
    s.ring(O, J, f, mat); s.ring(O, J, g, mat, back=True); s.loft([(J, g), (K, g - e), (I, g), (I, f), (K, f + e), (J, f)][::-1], mat)


def quad5(s, T, R, u, v):
    a, b = 1.165, 1.35; c = Vector((*T(u, v), 0)); s.add([c + R @ Vector(p) for p in ((-a, 0, b), (a, 0, b), (a, 0, -b), (-a, 0, -b))], [(0, 1, 2, 3)], 'paper5')


surf('tape5', col=(176, 160, 128), rough=.8, photo='rough_linen', pmix=.3, psat=0, tile=.5, hd=.001, prough=0, grime=.5, drip=0, round=0, ao=.4)


@unit(F, 'Frame', floor=True, dens=fd)
def _(s):
    # drip pan with oil in it
    s.box((-.2, .05, 0), (10.4, .10, 4.3), 'pcast', .03, skip='y'); quad(s, (-.2, .104, 0), 10.1, 4.0, 'oiltray', '+y')
    xs = (-4.95, -1.75, 1.45, 4.65)
    for sz in (1, -1):
        z = sz * FZ
        s.box((-.15, .33, z), (9.9, .46, FT + .16), 'pblue', .05)
        for a, b in zip(xs, xs[1:]): bay(s, a, b, .52, 2.62, z, FT, 'pblue')
        s.box((-.15, 2.70, z), (9.9, .18, FT + .14), 'pblue', .04); s.box((-.15, 2.92, z), (9.8, .26, FT - .04), 'pblue', .03)
        for x in xs: s.box((x, 1.55, z + sz * .03), (.26, 2.1, FT + .10), 'pblue', .04)
        for x in (-4.95, 4.65): s.box((x, .12, z), (.7, .24, .7), 'pblue', .05, skip='y')
        # cheek that carries the drum
        ch = [(-1.45, 3.03), (1.75, 3.03), (1.62, 3.35), (1.22, 4.2), (1.0, 4.95), (.72, 5.28), (-.32, 5.28), (-.62, 4.95), (-.86, 4.2), (-1.22, 3.35)]
        s.prism(ch, z - FT / 2 + .02, z + FT / 2 - .02, 'pblue', bev=.035); q = inset(ch, .16)
        s.prism(inset(ch, -.03), z - .05, z + .05, 'pblue', caps='none')
        o = z + sz * (FT / 2 - .02); c1 = [(.50, 0), (.50, .10), (.42, .16), (.24, .16), (.24, .30), (.17, .34), (0, .34)]
        if sz < 0: s.lathe((CX, CY, o), c1, 'pcast', 20, rot=RX(-90)); s.cyl((CX, CY, o - .36), .13, .1, 'bright', 'z', 12)
        else: s.lathe((CX, CY, o), [(.50, 0), (.50, .04)], 'pcast', 20, axis='z')
        for k in range(6):
            a = tau * k / 6 + .3
            if sz < 0: s.cyl((CX + .43 * math.cos(a), CY + .43 * math.sin(a), o - .13), .05, .08, 'steel5', 'z', 6, caps='foot')
        # screw on top that presses the drum down, oil cup
        s.cyl((CX, 5.42, z), .15, .30, 'steel5', n=8, bev=.02); s.cyl((CX, 5.62, z), .24, .12, 'pcast', n=6, bev=.02); s.cyl((CX, 5.74, z), .08, .16, 'bright', n=8)
        # plates of the ink works
        ink = [(1.78, 3.03), (4.15, 3.03), (4.15, 4.35), (3.95, 5.05), (3.05, 5.05), (2.45, 4.55), (1.78, 4.05)]; s.prism(ink, z - .10, z + .10, 'pblue', bev=.03)
        for x, y, r in ((1.98, 3.40, .15), (2.68, 3.40, .15), (2.33, 3.96, .19), (2.94, 4.42, .15), (3.46, 4.63, .17)):
            s.lathe((x, y, z + sz * .10), [(r, 0), (r, .05), (r * .55, .08), (r * .5, .15), (0, .15)], 'steel5', 10, rot=RX(90 * sz))
        # feet of the feeding board
        s.prism([(4.18, 3.03), (4.62, 3.03), (4.62, 4.4), (4.92, 6.26), (4.62, 6.24), (4.22, 4.4)], z - .08, z + .08, 'pblue', bev=.025)
        s.prism([(.90, 5.10), (1.10, 5.05), (1.62, 5.46), (1.42, 5.58)], z - .07, z + .07, 'pblue', bev=.02)
    # cross bars, rails of the bed, shaft
    for x in (-4.6, -1.75, 1.45, 4.3): s.box((x, 1.75, 0), (.34, .5, 2 * FZ - FT + .02), 'pblue', .04, skip='zZ')
    for x in (-3.2, .0, 3.0): s.cyl((x, .75, 0), .11, 2 * FZ - FT + .02, 'steel5', 'z', 8, caps='none')
    for z in (-1.15, 1.15): s.box((-.15, 2.22, z), (9.5, .44, .22), 'pcast', .03); s.box((-.15, 2.47, z), (9.5, .07, .13), 'bright', .015)
    s.cyl((SX, SY, .60), .15, 5.35, 'steel5', 'z', 12)       # shaft of the wheel, through both frames
    for sz in (1, -1): s.lathe((SX, SY, sz * (FZ + FT / 2 - .01)), [(.42, 0), (.42, .06), (.30, .12), (0, .12)], 'pcast', 14, rot=RX(90 * sz))
    s.prism(gear(.42, 14, .10, SX, SY), -.22, .22, 'pcast'); s.cyl((IX, IY, FZ + .22), .12, .66, 'steel5', 'z', 10)
    f = FZ + FT / 2
    s.box((-.55, 2.72, f + .085), (1.5, .30, .02), 'brass5', .006, skip='z')
    s.lathe((LV[0], LV[1], f - .02), [(.34, 0), (.34, .06), (.20, .12), (.12, .12), (.12, .30), (0, .30)], 'pcast', 14, axis='z')
    s.lathe((LV[0], LV[1] + 1.02, f + .07), [(.0, 0), (.06, .0)], 'hole5', 8, axis='z')
    for x, y in ((-4.45, 2.92), (-2.4, 2.92), (1.6, 2.92), (4.2, 2.92), (CX - .55, 5.28), (3.0, 5.05)):
        for sz in (1, -1): s.lathe((x, y + (.13 if y < 5 else .0), sz * FZ), [(.05, 0), (.05, .06), (.10, .08), (.10, .20), (.07, .24), (0, .25)], 'brass5', 8)
    for x in xs:
        for y in (.75, 2.35): s.cyl((x, y, f + .10), .075, .07, 'steel5', 'z', 6, caps='top')
    for x in (-4.2, -2.5, -1.0, .7, 2.2, 3.9): s.cyl((x, .33, f + .11), .07, .07, 'steel5', 'z', 6, caps='top')
    s.decal('pressplate', (-.55, 2.72, f + .095), (1.46, .27), only=['brass5'], depth=.03); s.decal('dplus', (-2.05, 2.92, f), (.36, .20), only=['pblue'], depth=.06, k=.95); s.touch((-1.3, 3.3, f), .9, .6, ['pblue']); s.touch((-.2, 5.0, f), .7, .35, ['pblue'])


@unit(F2, 'Tables', floor=True, dens=fd)
def _(s):
    # tie rods over the drum, tapes
    for x, y in ((-.35, 5.10), (.78, 5.10)): s.cyl((x, y, 0), .07, 2 * FZ - FT + .02, 'steel5', 'z', 8, caps='none')
    # delivery: rollers, tapes, table with the pile of finished sheets
    for x, y in ((-1.16, 4.72), (-3.18, 4.02)): s.cyl((x, y, 0), .11, 2 * FZ - FT + .02, 'steel5', 'z', 10, caps='none')
    for z in (-1.2, -.4, .4, 1.2): s.prism([(-1.16, 4.83), (-3.18, 4.13), (-3.18, 4.11), (-1.16, 4.81)], z - .05, z + .05, 'tape5'); s.prism([(-1.16, 4.62), (-3.18, 3.92), (-3.18, 3.90), (-1.16, 4.60)], z - .05, z + .05, 'tape5')
    for sz in (1, -1):
        z = sz * FZ; s.prism([(-1.40, 3.03), (-.95, 3.55), (-.98, 4.82), (-1.26, 4.86), (-1.36, 4.55), (-1.40, 3.6)], z - .07, z + .07, 'pblue', bev=.02)
        s.prism([(-3.95, 3.03), (-2.95, 3.03), (-3.02, 4.12), (-3.32, 4.16), (-3.75, 4.02)], z - .07, z + .07, 'pblue', bev=.02)
        s.prism([(-4.95, 2.4), (-4.7, 3.02), (-4.85, 3.30), (-6.95, 3.30), (-6.95, 3.16), (-5.3, 3.02), (-5.1, 2.3)], z - .06, z + .06, 'pblue', bev=.02)
        s.box((-6.72, 1.62, z), (.14, 3.24, .14), 'pblue', .02, skip='y'); s.cyl((-6.72, .06, z), .17, .12, 'pcast', n=8, caps='top')
    s.box((-6.72, .8, 0), (.10, .10, 3.6), 'pblue', .02)
    for i in range(5): s.box((-6.72 + .53 * i, 3.36, 0), (.52, .11, 3.95), 'wood5', .012)
    s.box((-7.0, 3.62, 0), (.08, .42, 3.6), 'wood5', .012)
    # feeding board with a pile of clean sheets
    A = math.atan2(6.40 - 5.60, 5.25 - .95); T = lambda u, v: (.95 + u * math.cos(A) - v * math.sin(A), 5.60 + u * math.sin(A) + v * math.cos(A)); R = RZ(math.degrees(A)); L = 4.75
    for i, z in enumerate((-1.44, -.72, 0, .72, 1.44)): s.box((*T(L / 2, .0), z), (L, .11, .71), 'wood5', .012, rot=R)
    for z in (-1.82, 1.82): s.box((*T(L / 2 + .15, .05), z), (L - .3, .24, .08), 'wood5', .015, rot=R)
    s.box((*T(L - .02, .10), 0), (.08, .32, 3.72), 'wood5', .015, rot=R)
    for u in (.9, 3.3): s.box((*T(u, -.12), 0), (.16, .14, 3.9), 'pcast', .02, rot=R)
    n = 5
    for i in range(n): r = random.Random(i); s.box((*T(3.25 + r.uniform(-.03, .03), .055 + .07 + i * .14), r.uniform(-.04, .04)), (2.35, .138, 2.72), 'paperside', rot=R @ RY(r.uniform(-1.2, 1.2)), skip='' if i else 'y')
    quad5(s, T, R, 3.25, .055 + n * .14 + .004)
    s.box((*T(1.05, .064), .04), (1.55, .012, 2.70), 'paper5', rot=R @ RY(1.5))
    # bearings of the feed arm
    for sz in (1, -1): s.prism([(2.10, 5.78), (2.62, 5.88), (2.50, 6.74), (2.20, 6.74)], sz * 1.94 - .05, sz * 1.94 + .05, 'pblue', bev=.015)
    # ink trough
    s.prism([(3.20, 4.98), (3.42, 4.62), (3.98, 4.80), (4.04, 5.22), (3.94, 5.24), (3.86, 4.92), (3.48, 4.80), (3.32, 5.02)], -1.68, 1.68, 'pcast', caps='none'); s.prism([(3.36, 4.93), (3.48, 4.80), (3.86, 4.92), (3.90, 5.08)], -1.66, 1.66, 'inkblue', caps='none')
    for i in range(6): s.cyl((4.10, 5.0, -1.4 + i * .56), .055, .20, 'brass5', 'x', 8, caps='top'); s.cyl((4.21, 5.0, -1.4 + i * .56), .09, .05, 'brass5', 'x', 8)
    # step for the man, plate, oil cups, bolts
    for i in range(3): s.box((-.55, .60, 2.32 + i * .43), (3.5, .12, .41), 'wood5', .015)
    for x in (-2.1, 1.0): s.box((x, .32, 2.62), (.10, .46, 1.25), 'pcast', .02, skip='y')
    # oil pipe, rag over the frame
    s.tube([(-4.3, 3.02, 1.95), (-4.3, 2.55, 2.10), (-4.0, 2.42, 2.12), (-2.2, 2.42, 2.12), (-1.95, 2.55, 2.10)], .035, 'brass5', 6)
    s.grid(lambda u, v: (-3.6 + (u - .5) * .85 + .04 * math.sin(v * 9) * (abs(v - .42) > .2), (3.085 if abs(v - .42) < .15 else 3.085 - (abs(v - .42) - .15) * 1.7) + .015 * math.sin(u * 8), 1.86 + max(-1, min(1, (v - .42) / .15)) * (.17 + .13 * min(1, max(0, abs(v - .42) - .15) / .12)) + .025 * math.sin(u * 14) * (abs(v - .42) > .2)), 9, 10, 'rag5', back=True)
    # motor on its foot
    mz = 2.95; s.box((MX, .10, mz - .35), (1.3, .20, 1.3), 'pcast', .03, skip='y'); s.lathe((MX, MY, mz - .95), [(0, 0), (.30, 0), (.48, .08), (.52, .16), (.52, .86), (.46, .96), (.16, .98), (.12, 1.0), (.12, 1.04)], 'pblue', 18, axis='z')
    for k in range(9): a = tau * k / 9; s.box((MX + .53 * math.cos(a), MY + .53 * math.sin(a), mz - .44), (.05, .035, .62), 'pblue', rot=RZ(math.degrees(a)))
    s.box((MX, .30, mz - .43), (.7, .3, .6), 'pcast', .03); s.box((MX + .25, MY + .58, mz - .45), (.36, .26, .42), 'black5', .03); s.tube([(MX + .42, MY + .58, mz - .45), (MX + .72, MY + .40, mz - .45), (MX + .75, .3, mz - .5), (MX + .70, .05, mz - .8), (MX + .2, .05, mz - 1.8)], .05, 'black5', 6)
    s.touch((3.0, 6.0, 1.8), 1.2, .4, ['wood5'])


surf('formes', col=(96, 96, 98), rough=.4, grime=.4, drip=0, round=.01)


@unit(M, 'Flywheel', dens=lambda c, n: 1.0 if n[2] > .5 else .6)
def _(s):
    z = 2.95; W = 1.76
    s.lathe((SX, SY, z), [(W - .30, -.13), (W - .24, -.19), (W - .05, -.19), (W, -.14), (W, .14), (W - .05, .19), (W - .24, .19), (W - .30, .13), (W - .30, -.13)], 'pblue', 40, axis='z')
    s.lathe((SX, SY, z), [(W + .002, .10), (W + .002, -.10)][::-1], 'bright', 40, axis='z')
    s.lathe((SX, SY, z), [(0, -.30), (.30, -.30), (.34, -.24), (.34, .20), (.28, .28), (.21, .30), (.21, .36), (0, .36)], 'pcast', 16, axis='z')
    for k in range(6):       # curved spokes
        a0 = tau * k / 6; p = []
        for i in range(6): t = i / 5; r = .28 + (W - .50) * t; a = a0 + .55 * math.sin(math.pi * t) * .8; p.append((SX + r * math.cos(a), SY + r * math.sin(a), z))
        s.tube(p, [.135, .115, .10, .095, .10, .125], 'pblue', 6, caps=False)
    s.lathe((SX, SY, z + .42), [(.74, -.13), (.80, -.12), (.82, 0), (.80, .12), (.74, .13), (.74, .10), (.3, .06), (.21, .10), (.21, .14), (0, .14)], 'pcast', 28, axis='z'); s.lathe((SX, SY, z + .42), [(0, -.12), (.3, -.10), (.74, -.10), (.74, -.13)], 'pcast', 28, axis='z')
    s.prism(gear(R3, 12, .11, SX, SY), 2.06, 2.27, 'pcast', bev=0); s.cyl((SX + .10, SY + .10, z + .57), .04, .05, 'steel5', 'z', 6); s.box((SX, SY, 2.20), (.3, .3, 1.2), 'steel5', skip='zZ')


def wheel(s, cx, cy, r, n, z0, z1, a0, mat, web):
    g = gear(r, n, .11, cx, cy, a0); I = [(cx + (r - .22) * math.cos(a0 + tau * (i - .8) / len(g)), cy + (r - .22) * math.sin(a0 + tau * (i - .8) / len(g))) for i in range(len(g))]
    s.loft([(g, z0), (g, z1)], mat); s.ring(g, I, z1, mat); s.ring(g, I, z0, mat, back=True); m = 24
    s.lathe((cx, cy, 0), [(r - .20, z1), (r - .23, z1 - .06), (.34, z1 - .06), (.30, z1 + .05), (0, z1 + .05)], web, m, axis='z'); s.lathe((cx, cy, 0), [(0, z0 + .06), (r - .20, z0 + .06), (r - .20, z0)], web, m, axis='z')
    for k in range(5): a = a0 + tau * k / 5; s.lathe((cx + (r * .5 + .06) * math.cos(a), cy + (r * .5 + .06) * math.sin(a), z1 - .06), [(.20 * r, .035), (.185 * r, .035), (.175 * r, .004)], web, 9, axis='z'); s.prism([(cx + (r * .5 + .06) * math.cos(a) + .18 * r * math.cos(tau * i / 9), cy + (r * .5 + .06) * math.sin(a) + .18 * r * math.sin(tau * i / 9)) for i in range(9)], z1 - .06, z1 - .052, 'hole5', caps='top')


@unit(M, 'Cylinder', dens=lambda c, n: 1.0 if c[2] < 1.9 else 1.1)
def _(s):
    n = 40; g0, g1 = -.16, .16; pts = [(CX + CR * math.cos(a), CY + CR * math.sin(a)) for a in [g1 + (tau - .32) * i / n for i in range(n + 1)]]; notch = [(CX + .92 * math.cos(g0), CY + .92 * math.sin(g0)), (CX + .92 * math.cos(g1), CY + .92 * math.sin(g1))]
    s.prism(pts + notch, -1.62, 1.62, 'steel5', bev=.02)
    s.prism([(CX + (CR + .012) * math.cos(a), CY + (CR + .012) * math.sin(a)) for a in [g1 + .02 + 4.2 * i / 28 for i in range(29)]] + [(CX + (CR - .03) * math.cos(a), CY + (CR - .03) * math.sin(a)) for a in [g1 + .02 + 4.2 * i / 28 for i in range(28, -1, -1)]], -1.50, 1.50, 'tympan')
    s.cyl((CX + 1.04, CY, 0), .05, 3.2, 'bright', 'z', 8, caps='none')
    for i in range(8): s.box((CX + 1.13, CY + .05, -1.32 + i * .377), (.20, .05, .12), 'brass5', .01, rot=RZ(20))
    s.cyl((CX, CY, 0), .24, 2 * (FZ + .36), 'steel5', 'z', 14); wheel(s, CX, CY, R1, 36, 2.06, 2.27, 0, 'pcast', 'pblue')
    s.cyl((CX, CY, 2.38), .16, .12, 'bright', 'z', 10)
    s.decal('sheetprint', (CX, CY + 1.0, 0), (2.3, 1.94), face='+y', rot=90, only=['tympan'], depth=.6, k=.30, worn=.4)


@unit(M, 'Idler')
def _(s): wheel(s, IX, IY, R2, 30, 2.06, 2.27, .06, 'pcast', 'pblue'); s.lathe((IX, IY, 2.32), [(.15, 0), (.15, .08), (.10, .12), (0, .12)], 'bright', 10, axis='z')


@unit(M, 'Bed', dens=lambda c, n: 1.7 if n[1] > .6 and c[1] > 2.9 else .5)
def _(s):
    s.box((CX, 2.80, 0), (4.7, .28, 3.24), 'pcast', .03); s.box((CX, 2.945, 0), (4.6, .03, 3.14), 'steel5', skip='y')
    for z in (-.62, .62):     # rack under the table
        t = []; n = 34
        for i in range(n): x = CX - 2.2 + 4.4 * i / n; w = 4.4 / n; t += [(x, 2.50), (x + w * .25, 2.42), (x + w * .5, 2.42), (x + w * .75, 2.50)]
        s.prism(t + [(CX + 2.2, 2.50), (CX + 2.2, 2.67), (CX - 2.2, 2.67)], z - .10, z + .10, 'steel5')
    for z in (-1.15, 1.15):
        s.box((CX, 2.585, z), (4.6, .16, .30), 'pcast', .02, skip='Y')
    O = rrect(4.1, 3.0, .06, 2, CX, 0); I = rrect(3.78, 2.68, .03, 2, CX, 0); s.loft([(I, 2.96), (I, 3.09), (O, 3.09), (O, 2.96)][::-1], 'steel5', plane='xz'); quad(s, (CX, 3.055, 0), 3.78, 2.68, 'formes', '+y'); s.decal('forme', (CX, 3.055, 0), (3.78, 2.68), face='+y', rot=0, only=['formes'], depth=.03)
    for x in (CX - 1.2, CX + .9): s.cyl((x, 3.08, 1.18), .07, .05, 'bright', n=8)
    s.box((CX + 2.36, 2.80, 0), (.05, .16, 2.4), 'bright', .01); s.box((CX - 2.36, 2.80, 0), (.05, .16, 2.4), 'bright', .01)


@unit(M, 'Flyer')
def _(s):
    x, y = FP; s.cyl((x, y, 0), .085, 3.62, 'steel5', 'z', 10); a = math.radians(70); d = (math.cos(a), math.sin(a))
    for i in range(8):
        z = -1.40 + i * .4; s.box((x + d[0] * 1.32, y + d[1] * 1.32, z), (2.62, .06, .10), 'wood5', .012, rot=RZ(70)); s.box((x + d[0] * .06, y + d[1] * .06, z), (.30, .20, .16), 'brass5', .02, rot=RZ(70))
    s.box((x + d[0] * 1.5, y + d[1] * 1.5 , 0), (.10, .05, 3.0), 'wood5', .01, rot=RZ(70)); s.box((x + .10, y - .16, 1.70), (.12, .42, .08), 'pcast', .02)


@unit(M, 'FeedArm')
def _(s):
    x, y = FA; s.cyl((x, y, 0), .075, 3.98, 'steel5', 'z', 10); e = (1.02, 5.86)
    for z in (-1.5, 1.5): s.box((*lp((x, y), e, .5), z), (math.dist((x, y), e), .10, .07), 'pblue', .02, rot=RZ(math.degrees(math.atan2(y - e[1], x - e[0]))))
    s.cyl((*e, 0), .055, 3.2, 'bright', 'z', 8)
    for i in range(6): z = -1.2 + i * .48; s.cyl((e[0], e[1] - .09, z), .05, .16, 'brass5', n=8); s.cyl((e[0], e[1] - .175, z), .075, .035, 'rubber5', n=8)
    for i in range(5): z = -1.2 + i * .48; s.tube([(e[0], e[1] + .02, z), (e[0] + .12, e[1] + .16, z + .12), (e[0] + .14, e[1] + .15, z + .34), (e[0], e[1] + .02, z + .48)], .022, 'rubber5', 5, caps=False)


surf('steelink', 'steel5', col=(70, 84, 108), rough=.16, chrome=.35, big=.25, grime=.4, rust=0)
for nm, x, y, r, mt in (('RollA', 1.98, 3.40, .27, 'inkblue'), ('RollB', 2.68, 3.40, .27, 'inkblue'), ('RollC', 2.33, 3.96, .36, 'steelink'), ('RollD', 2.94, 4.42, .24, 'inkblue'), ('RollE', 3.46, 4.63, .27, 'steelink')):
    def f(s, x=x, y=y, r=r, mt=mt): s.lathe((x, y, 0), [(.09, -1.72), (.09, -1.60), (r - .02, -1.60), (r, -1.57), (r, 1.57), (r - .02, 1.60), (.09, 1.60), (.09, 1.72)], mt, 14, axis='z')
    unit(M, nm)(f)


@unit(M, 'Belt')
def _(s):
    z = 2.95 + .42; r1, r2 = .825, .305; dx, dy = MX - SX, MY - SY; D = math.hypot(dx, dy); g = math.atan2(dy, dx); b = math.acos((r1 - r2) / D); o = []
    for i in range(19): a = g + b + (tau - 2 * b) * i / 18; o.append((SX + r1 * math.cos(a), SY + r1 * math.sin(a)))
    n1 = len(o); p = (o[-1], (MX + r2 * math.cos(g - b), MY + r2 * math.sin(g - b))); o += [lp(*p, t) for t in (.33, .67)]
    for i in range(9): a = g - b + 2 * b * i / 8; o.append((MX + r2 * math.cos(a), MY + r2 * math.sin(a)))
    p = (o[-1], o[0]); o += [lp(*p, t) for t in (.33, .67)]; c = (lp((SX, SY), (MX, MY), .4)); i2 = [(x - (x - c[0]) / max(.01, math.dist((x, y), c)) * .035, y - (y - c[1]) / max(.01, math.dist((x, y), c)) * .035) for x, y in o]
    w = .10; s.loft([(o, z - w), (o, z + w)], 'belt5'); s.loft([(i2, z + w), (i2, z - w)], 'belt5'); s.ring(o, i2, z + w, 'belt5'); s.ring(o, i2, z - w, 'belt5', back=True)
    q = lp(o[n1 - 1], o[n1 + 2], .42); a = math.degrees(math.atan2(o[n1 + 2][1] - o[n1 - 1][1], o[n1 + 2][0] - o[n1 - 1][0])); s.box((q[0], q[1] - .0, z), (.30, .055, .205), 'steel5', .01, rot=RZ(a))


@unit(M, 'Pulley')
def _(s): s.lathe((MX, MY, 2.95 + .42), [(0, -.38), (.10, -.38), (.10, -.15), (.33, -.15), (.33, -.12), (.295, -.10), (.295, .10), (.33, .12), (.33, .15), (.12, .15), (.10, .20), (0, .20)], 'steel5', 16, axis='z'); s.box((MX + .19, MY, 2.95 + .575), (.10, .05, .02), 'hole5', skip='z')


@unit(M, 'Lever', dens=lambda c, n: 1.6)
def _(s):
    x, y = LV; z = FZ + FT / 2 + .20; s.lathe((x, y, z - .07), [(.21, 0), (.24, .03), (.24, .12), (.21, .15), (0, .15)], 'pcast', 14, axis='z')
    s.prism([(x - .13, y), (x - .075, y + 1.9), (x + .075, y + 1.9), (x + .13, y), (x + .07, y - .5), (x - .07, y - .5)], z - .05, z + .05, 'steel5', bev=.02); s.lathe((x, y + 1.85, z), [(.07, 0), (.085, .08), (.075, .20), (.105, .42), (.11, .60), (.08, .74), (0, .78)], 'bright', 12); s.box((x + .15, y + 1.62, z), (.06, .62, .05), 'steel5', .01, rot=RZ(-6)); s.cyl((x, y, z + .10), .08, .06, 'bright', 'z', 6)


PL = {}


@unit(M, 'Pile', dens=lambda c, n: 1.9 if n[1] > .6 else .7)
def _(s):
    for i in range(4): r = random.Random(i + 9); s.box((-5.62 + r.uniform(-.03, .03), 3.42 + .055 + i * .11, r.uniform(-.04, .04)), (2.1, .108, 2.55), 'paperside', rot=RY(r.uniform(-1.4, 1.4)), skip='' if i else 'y')
    quad(s, (-5.62, 3.42 + .444, 0), 2.1, 2.55, 'paper5', '+y'); s.decal('sheetprint', (-5.62, 3.864, 0), (2.5, 2.06), face='+y', rot=90, only=['paper5'], depth=.02)


def writer(o):
    for s, dd in (('Press', F), ('PressTable', F2), ('PressMove', M)):
        if o and list(dd)[0] in o: continue
        with bpy.data.libraries.load(f'{BL}/{s}.blend') as (a, b): b.objects = [n for n in dd]
        for q in b.objects: bpy.context.scene.collection.objects.link(q); o[q.name] = finish(q, s)
    A, B = {'set': 'Press'}, {'set': 'PressMove'}; ax = [0, 0, 1]; k2 = R1 / R2; k3 = R1 / R3
    cyc = 2.4       # seconds of one sheet
    H = [{'mesh': 'Cylinder', 'at': (CX, CY, 0), 'axis': ax, 'spin': -360 / cyc, 'note': 'one turn = one sheet'}, {'mesh': 'Idler', 'at': (IX, IY, 0), 'axis': ax, 'spin': round(360 / cyc * 36 / 30, 2)}, {'mesh': 'Flywheel', 'at': (SX, SY, 0), 'axis': ax, 'spin': round(-360 / cyc * 3, 2), 'note': 'three turns for one of the drum'},
         {'mesh': 'Pulley', 'at': (MX, MY, 0), 'axis': ax, 'spin': round(-360 / cyc * 3 * .825 / .305, 2)}]
    for nm, x, y, r, d in (('RollA', 1.98, 3.40, .27, 1), ('RollB', 2.68, 3.40, .27, 1), ('RollC', 2.33, 3.96, .36, -1), ('RollD', 2.94, 4.42, .24, 1), ('RollE', 3.46, 4.63, .27, -1)): H.append({'mesh': nm, 'at': (x, y, 0), 'axis': ax, 'spin': round(d * 360 / cyc * .5 / r, 2)})
    H += [{'mesh': 'Bed', 'at': (0, 0, 0), 'slide': [2.2, 0, 0], 'note': f'runs to and fro: x = -.2 + 2.2 * cos(turn), one way and back in {cyc} s; -2.4 to +2.0 is the whole way'},
          {'mesh': 'Flyer', 'at': (*FP, 0), 'axis': ax, 'open': 101, 'note': 'lays the sheet on the pile: quick (.25 s) at the end of every turn, slow back (.6 s)'},
          {'mesh': 'FeedArm', 'at': (*FA, 0), 'axis': ax, 'open': -24, 'note': 'dips once in every turn'}, {'mesh': 'Lever', 'at': (*LV, 0), 'axis': ax, 'open': -26, 'note': 'START: pull it over to the right'}]
    U5 = {n: (o[n], A) for n in F}; U5.update({n: (o[n], {'set': 'PressTable'}) for n in F2}); U5.update({n: (o[n], B) for n in M})
    write('PressOld', U5, colliders=[((-.15, 1.55, 0), (10, 3.1, 4.1)), ((.2, 4.2, 0), (3.4, 2.4, 4.2)), ((3.4, 5.0, 0), (4.4, 3.4, 4.0)), ((-5.85, 1.95, 0), (2.4, 3.9, 4.0)), ((3.45, 2.0, 2.95), (3.6, 3.7, 1.0)), ((5.8, .75, 2.65), (1.4, 1.5, 1.6)), ((-.55, .33, 2.75), (3.5, .66, 1.3))], hinges=H, tags=['cover'], attrs={'Kind': 'metal', 'Cycle': cyc},
          note='The old press. Front (+z) = flywheel, gears, lever, step. Sheets go in on the right, over the drum, out on the left. cycle attribute = seconds for one sheet. Belt has no movement of its own: let it shiver .01. Use point for START: (-1.35, 4.2, 2.3). Hidden thing: D + E scratched beside the lever. Sound place (0, 3, 0)')


if __name__ == '__main__':
    w = [a for a in sys.argv[1:] if a in ('frame', 'move', 'table')]; sys.argv = [a for a in sys.argv if a not in w]
    if 'write' in sys.argv: reset(); writer({})
    else:
        if not w or 'frame' in w: steps('Press', F, {}, None, margin=.003)
        if not w or 'table' in w: steps('PressTable', F2, {}, None, margin=.003)
        if not w or 'move' in w: steps('PressMove', M, {'Lever': 1.3, 'Belt': .8}, None, margin=.003)
