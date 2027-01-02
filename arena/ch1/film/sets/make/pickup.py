# The old pickup in Marco's shop, clean and burnt. No make: a small work truck of the seventies. Front = -z, middle on the ground = 0, 5.3 wide, 13.4 long, 5.2 high.
# It belongs to somebody who sells fruit from it: roof painted white by hand against the sun, sides made higher with the boards of old crates.
# The bonnet is off: the engine is what the film looks at. The nut Marco turns sits at (0.9, 3.02, -5.15).
import os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import base
from base import np
from surf import *
import fam
BL = [m for m in sys.argv[1:] if m != 'paint'] or len(sys.argv) < 2
if BL: from kit import *
import math
NUT = (.9, 3.02, -5.15)
AX, WR, WX = (-4.45, 4.15), 1.0, 2.18
interp = lambda x, *p: float(np.interp(x, [q[0] for q in p], [q[1] for q in p]))


def hw(z, y): # half width of the sheet metal
    b = interp(y, (1.0, 2.44), (1.5, 2.55), (2.2, 2.63), (2.62, 2.61), (3.05, 2.53), (3.4, 2.49))
    if z < -5.85: b -= .50 * ((-5.85 - z) / .85) ** 2.3
    if z > 6.35: b -= .05 * ((z - 6.35) / .35) ** 2
    return b
def arch(zc, r=1.30, y0=1.12, n=9): a0 = math.asin((y0 - WR) / r); return [(zc + r * math.cos(math.pi - a0 - (math.pi - 2 * a0) * i / n), WR + r * math.sin(math.pi - a0 - (math.pi - 2 * a0) * i / n)) for i in range(n + 1)]
S = lambda sx: (lambda z, y: (sx * hw(z, y), y, z))
F0, F1, C1, B0, B1 = -6.66, -1.98, 1.62, 1.78, 6.7   # nose, cowl, end of the cab, bed


def shoulder(B, sx, z0, z1, n, y0=3.05, top=3.34, x1=1.98, mat='paint', back=False): # rounded upper edge of the fenders
    def f(u, v):
        z = z0 + (z1 - z0) * u; a = v * math.pi / 2; w = hw(z, y0); k = max(0, (-5.85 - z) / .85); t = top - .16 * k ** 1.6
        return (sx * (min(x1, w - .1) + (w - min(x1, w - .1)) * math.cos(a) ** .55), y0 + (t - y0) * math.sin(a) ** .75, z)
    B.grid(f if sx > 0 else (lambda u, v: f(1 - u, v)), n, 6, mat, back=back)


def lamp(B, sx): # round head lamp in a chrome ring
    x, y, z = sx * 1.92, 2.52, F0 - .02
    B.lathe((x, y, z), [(.50, .10), (.52, -.02), (.47, -.07), (.42, -.03)], 'chrome', 18, 'z', tag='ring'); B.lathe((x, y, z), [(.42, -.02), (.34, -.09), (.18, -.13), (0, -.145)], 'lampglass', 18, 'z', tag='lamp')
    B.box((x, 1.80, F0 - .03), (.62, .24, .10), 'amber', .03, tag='amber')


def body(burnt):
    B = Shape()
    for sx in (1, -1):
        out = (sx, 0, 0); s = S(sx); lo = 1.12
        fender = [(F0 + .02, 1.35), (F0 + .10, lo)] + arch(AX[0]) + [(F1, lo), (F1, 2.2), (F1, 3.05), (-3.5, 3.05), (-5.0, 3.05), (-5.85, 3.05), (-6.3, 3.05), (F0, 3.0), (F0, 2.2)]
        L = B.panel(fender, s, 'paint', out, lines=[[(-7, 2.2), (-1.9, 2.2)], [(-7, 2.62), (-1.9, 2.62)], [(-5.85, 1.2), (-5.85, 3.0)], [(-6.3, 1.2), (-6.3, 3.0)]])
        B.rim(arch(AX[0]), s, lambda z, y, sx=sx: (sx * (hw(z, y) - .16), y, z), 'paint', k=.6, closed=False); shoulder(B, sx, F0, F1, 10)
        cab = [(F1 + .02, 1.05), (C1, 1.05), (C1, 2.2), (C1, 3.05), (F1 + .02, 3.05), (F1 + .02, 2.2)]; B.panel(cab, s, 'paint', out, lines=[[(-2, 2.2), (2, 2.2)], [(-2, 2.62), (2, 2.62)]])
        bed = [(B0, 1.25)] + arch(AX[1], y0=1.25) + [(B1, 1.25), (B1, 2.2), (B1, 3.22), (B0, 3.22), (B0, 2.2)]; B.panel(bed, s, 'paint', out, lines=[[(1.7, 2.2), (6.8, 2.2)], [(1.7, 2.62), (6.8, 2.62)]])
        B.rim(arch(AX[1], y0=1.25), s, lambda z, y, sx=sx: (sx * (hw(z, y) - .16), y, z), 'paint', k=.6, closed=False)
        # bed wall: top rail and inner side
        B.box((sx * 2.42, 3.25, (B0 + B1) / 2), (.22, .09, B1 - B0), 'paint', .03); B.sheet([(sx * 2.33, 3.2, B0), (sx * 2.33, 3.2, B1), (sx * 2.33, 1.95, B1), (sx * 2.33, 1.95, B0)], 'bedin', look=(-sx, 0, 0), k=.6)
        B.box((sx * 2.05, 2.25, AX[1]), (.56, .62, 2.5), 'bedin', .06, k=.5, skip='yX' if sx > 0 else 'yx')
        # inner fender beside the engine, folded edge with bolts
        B.sheet([(sx * 1.98, 3.30, F0 + .5), (sx * 1.98, 3.30, F1), (sx * 1.98, 3.16, F1), (sx * 1.98, 3.16, F0 + .5)], 'bay', look=(-sx, 0, 0)); B.box((sx * 1.90, 3.15, (F0 + F1) / 2 + .2), (.18, .04, F1 - F0 - .5), 'bay', skip='X' if sx > 0 else 'x')
        B.sheet([(sx * 1.82, 3.14, F0 + .4), (sx * 1.82, 3.14, F1), (sx * 1.66, 1.35, F1), (sx * 1.66, 1.35, F0 + .4)], 'bay', look=(-sx, 0, 0)); B.box((sx * 1.60, 2.0, AX[0] + .1), (.50, 1.2, 2.3), 'bay', .12, skip='yX' if sx > 0 else 'yx')
        # door handle, mirror, step, hinge covers
        if not burnt: B.box((sx * (hw(.9, 2.78) + .05), 2.80, .75), (.06, .10, .42), 'chrome', .02, tag='handle')
        if not burnt: B.tube([(sx * 2.50, 3.36, -1.45), (sx * 2.86, 3.72, -1.62), (sx * 2.88, 3.95, -1.62)], .025, 'chrome', 5); B.box((sx * 2.92, 4.02, -1.62), (.42, .58, .07), 'chrome', .03, RY(sx * -12), tag='mirror')
        B.box((sx * 2.36, 1.0, -.15), (.30, .12, 3.5), 'black', .03, k=.5)
    # nose: mask with lamps, grille, bumper
    f = lambda x, y: (x, y, F0 + .30 * (abs(x) / 2.1) ** 6); o = [(-2.12, 1.35), (-1.2, 1.35), (0, 1.35), (1.2, 1.35), (2.12, 1.35), (2.13, 2.2), (2.10, 2.95), (1.6, 3.10), (0, 3.12), (-1.6, 3.10), (-2.10, 2.95), (-2.13, 2.2)]
    g = rounded(-1.32, 2.02, 1.32, 2.98, .10, 2); L = B.panel(o, f, 'paint', (0, 0, -1), [g], [[(-2.3, 2.2), (2.3, 2.2)]] + [[(x, 1.3), (x, 3.2)] for x in (-1.9, 1.9)]); B.rim(L[1], f, lambda x, y: (x, y, F0 + .22), 'black', k=.6)
    B.box((0, 2.5, F0 + .20), (2.7, 1.0, .03), 'black', skip='ZxXyY', k=.4); [B.box((0, 2.12 + i * .125, F0 + .06), (2.60, .045, .09), 'chrome' if not burnt else 'black', skip='ZxX', tag='bar', k=.7) for i in range(7)]; [B.box((x, 2.5, F0 + .08), (.05, .94, .07), 'black', skip='ZyY', k=.5, tag='bar2') for x in (-.66, 0, .66)]
    [lamp(B, s) for s in (1, -1)] if not burnt else [B.lathe((s * 1.92, 2.52, F0), [(.50, .06), (.46, .14), (.20, .26), (0, .28)], 'black', 14, 'z', tag='hole') for s in (1, -1)]
    B.box((0, 3.14, F0 + .34), (4.0, .10, .62), 'bay', .03); B.box((0, 3.20, F0 + .22), (.50, .10, .16), 'steel', .03)   # cross bar with the bonnet lock
    for z, y in ((F0 - .20, 1.38), (B1 + .22, 1.42)): B.prism([(-.10, -.20), (.0, -.24), (.09, -.18), (.09, .18), (0, .24), (-.10, .20)], -2.55, 2.55, 'chrome', (0, y, z), RY(180) if z > 0 else None, 'zy', smooth=False); [B.box((s * 1.5, y, z + (.18 if z < 0 else -.18)), (.24, .22, .34), 'black', k=.4) for s in (1, -1)]
    B.box((0, 1.30, F0 - .06), (4.3, .30, .05), 'paint', skip='Z', k=.7)
    # cab: posts, roof with gutter, windscreen frame, back wall
    ww = lambda y: interp(y, (3.05, 2.50), (3.42, 2.44), (4.98, 2.08), (5.2, 2.0)); zf = lambda y: interp(y, (3.42, -1.95), (4.98, -.92)); zb = lambda y: interp(y, (3.05, 1.62), (4.98, 1.42))
    B.box((0, 3.24, -1.98), (4.98, .30, .10), 'bay', skip='Z', k=.7); B.grid(lambda u, v: ((u * 2 - 1) * 2.46, 3.36 + .06 * math.sin(v * math.pi / 2), -2.0 + v * .10), 4, 2, 'paint')
    for sx in (1, -1):
        w = lambda z, y, sx=sx: (sx * ww(y), y, z); q = [(-1.94, 3.05), (C1, 3.05), (1.44, 4.98), (-.90, 4.98), (-1.94, 3.42)]; win = [(-1.52, 3.50), (1.24, 3.50), (1.16, 4.78), (-.70, 4.78)]; L = B.panel(q, w, 'paint', (sx, .2, 0), [win], [[(.42, 3.0), (.42, 5.0)]]); B.rim(L[1], w, lambda z, y, sx=sx: (sx * (ww(y) - .09), y, z), 'rubber', k=.6)
        if not burnt: B.box((sx * 2.30, 4.14, .50), (.07, 1.32, .09), 'black', rot=RZ(sx * 13), k=.5)
    wf = lambda x, y: (x, y, zf(y) - .10 * (1 - (x / 2.4) ** 2)); fo = [(-2.44, 3.42), (0, 3.42), (2.44, 3.42), (2.08, 4.98), (0, 4.98), (-2.08, 4.98)]; wi = [(-2.16, 3.56), (0, 3.54), (2.16, 3.56), (1.88, 4.82), (0, 4.84), (-1.88, 4.82)]; L = B.panel(fo, wf, 'paint', (0, .4, -1), [wi]); B.rim(L[1], wf, lambda x, y: (x, y, wf(x, y)[2] + .10), 'rubber', k=.6)
    bf = lambda x, y: (x, y, zb(y)); bo = [(-2.50, 3.05), (2.50, 3.05), (2.08, 4.98), (-2.08, 4.98)]; bi = rounded(-1.55, 3.62, 1.55, 4.70, .12, 2); L = B.panel(bo, bf, 'paint', (0, 0, 1), [bi]); B.rim(L[1], bf, lambda x, y: (x, y, zb(y) - .08), 'rubber', k=.6); B.sheet([(-2.44, 3.05, 1.64), (2.44, 3.05, 1.64), (2.44, 1.3, 1.64), (-2.44, 1.3, 1.64)], 'paint', look=(0, 0, 1), k=.6)
    B.grid(lambda u, v: ((u * 2 - 1) * 2.13 * (1 - .03 * (2 * v - 1) ** 4), 4.98 + .20 * (1 - abs(u * 2 - 1) ** 3.2) ** .7 * (1 - abs(v * 2 - 1) ** 4) ** .6, -1.02 + v * 2.52), 10, 10, 'roof'); B.box((0, 4.965, .24), (4.34, .05, 2.62), 'roof', skip='Y')
    # bed: floor with ribs, front wall, tailgate, the boards of old crates on top
    B.sheet([(-2.33, 1.95, B0), (2.33, 1.95, B0), (2.33, 1.95, B1), (-2.33, 1.95, B1)], 'bedin', look=(0, 1, 0), k=.8); [B.box((x, 1.97, (B0 + B1) / 2), (.16, .06, B1 - B0 - .1), 'bedin', .02, skip='yzZ', tag='rib', k=.6) for x in (-1.8, -1.2, -.6, 0, .6, 1.2, 1.8)]
    B.box((0, 2.60, B0 + .05), (4.7, 1.36, .10), 'bedin', skip='y', k=.7); B.box((0, 2.24, B1 - .06), (4.62, 1.96, .12), 'paint', .03); B.box((0, 1.05, B1 - .12), (4.4, .3, .1), 'black', k=.4)
    if not burnt:
        for sx in (1, -1): B.box((sx * 2.15, 2.0, B1 + .02), (.30, .62, .08), 'tail', .03, tag='tail')
        import random; r = random.Random(3)
        for sx in (1, -1):
            for i, y in enumerate((3.62, 4.02, 4.42)): B.box((sx * (2.42 + r.uniform(-.01, .01)), y, 4.24 + r.uniform(-.06, .06)), (.07, .32, 4.85 + r.uniform(-.12, .1)), 'board', rot=RX(r.uniform(-.5, .5)))
            for z in (2.05, 4.24, 6.45): B.box((sx * 2.33, 3.70, z), (.10, 1.85, .24), 'post', skip='y')
        for y in (3.62, 4.02, 4.42): B.box((r.uniform(-.03, .03), y, B0 + .16), (4.62, .32, .07), 'board', rot=RZ(r.uniform(-.4, .4)))
    else:
        for sx, z, h in ((1, 2.05, .55), (1, 6.45, .30), (-1, 2.05, .75), (-1, 4.24, .22)): B.box((sx * 2.33, 3.28 + h / 2, z), (.10, h, .20), 'char', rot=RZ(sx * 3))
    # floor of the truck, chassis, inside of the cab
    B.box((0, 1.05, 0), (3.6, .22, 12.4), 'under', skip='Y', k=.3); B.sheet([(-2.4, 1.18, -1.95), (2.4, 1.18, -1.95), (2.4, 1.18, 1.6), (-2.4, 1.18, 1.6)], 'inside', look=(0, 1, 0), k=.4); B.box((0, 3.10, -1.55), (4.6, .42, .62), 'inside', .06, k=.7, skip='z')
    if burnt:
        for x in np.linspace(-1.9, 1.9, 9): B.tube([(x, 1.7, .7), (x + .05, 2.5, 1.2), (x, 3.5, 1.35)], .025, 'rustbare', 4, k=.5)
        B.box((0, 1.55, .5), (4.2, .10, 1.4), 'rustbare', .03, k=.6); B.lathe((1.0 * -1, 3.35, -.95), [(.52, .02), (.55, 0), (.52, -.03)], 'rustbare', 14, 'y', RX(62))
    else:
        B.box((0, 1.95, .45), (4.3, .62, 1.5), 'seat', .14, k=.6); B.box((0, 3.05, 1.12), (4.3, 1.75, .42), 'seat', .14, RX(-9), k=.6); B.lathe((-1.0, 3.42, -.85), [(.50, .03), (.55, .03), (.56, 0), (.55, -.03), (.50, -.03), (.50, .03)], 'black', 18, 'y', RX(62)); B.tube([(-1.0, 3.42, -.85), (-1.0, 3.05, -1.5)], .06, 'black', 6)
    return B


def engine(burnt):
    E = Shape(); J = lambda pts, r, m='hose', n=7, **k: E.tube(pts, r, m, n, **k)
    # radiator with its cap, cowl of the fan, fan, belt
    E.box((0, 2.22, -6.02), (2.70, 1.62, .22), 'core', skip='z' if 0 else ''); E.box((0, 3.06, -6.02), (2.62, .20, .30), 'brass' if not burnt else 'rustbare', .05); E.lathe((-.75, 3.19, -6.02), [(.0, .05), (.17, .05), (.18, 0), (.15, -.05)], 'steel', 10); [E.box((s * 1.40, 2.25, -6.02), (.12, 1.8, .34), 'bay', .02) for s in (1, -1)]
    if not burnt:
        E.lathe((0, 2.18, -5.78), [(.92, -.10), (.98, .12), (.98, .16)], 'plastic', 20, 'z'); [E.sheet([(.10 * c - .13 * s, 2.18 + .10 * s + .13 * c, -5.62), (.10 * c + .13 * s, 2.18 + .10 * s - .13 * c, -5.72), (.86 * c + .20 * s, 2.18 + .86 * s - .20 * c, -5.76), (.86 * c - .20 * s, 2.18 + .86 * s + .20 * c, -5.60)], 'plastic', look=(0, 0, 1), k=.7) for c, s in [(math.cos(i * 1.2566), math.sin(i * 1.2566)) for i in range(5)]]
    E.lathe((0, 2.18, -5.40), [(0, -.10), (.30, -.10), (.34, 0), (.30, .10), (0, .10)], 'steel', 14, 'z'); E.lathe((0, 1.62, -5.32), [(0, -.08), (.36, -.08), (.38, 0), (.36, .08)], 'steel', 14, 'z')
    if not burnt: E.tube([(-.36, 2.2, -5.36), (-.05, 2.53, -5.36), (.78, 2.98, -5.36), (1.18, 2.86, -5.36), (1.16, 2.5, -5.36), (.40, 1.45, -5.36), (-.05, 1.24, -5.36), (-.38, 1.5, -5.36)], .05, 'rubber', closed=True, flat=(.05, .15))
    # block, head, cover, sump
    E.box((0, 1.72, -3.92), (1.02, 1.10, 2.62), 'iron', .05); E.box((.02, 2.42, -3.92), (.90, .34, 2.58), 'alu', .04); E.box((0, 1.0, -3.9), (.8, .4, 2.3), 'black', .08, k=.5); [E.box((s * .56, 1.55 + .28 * j, -4.75 + i * .54), (.10, .10, .34), 'iron', .03, tag='webs', k=.6) for s in (1, -1) for i in range(4) for j in (0, 1)]
    q = [(-.33, 0), (.33, 0), (.33, .20), (.24, .33), (-.24, .33), (-.33, .20)]; E.prism(q, -1.22, 1.22, 'cover', (0, 2.60, -3.92)); E.box((0, 2.605, -3.92), (.80, .045, 2.58), 'cover', .015)
    for z in (-4.8, -3.92, -3.04): E.lathe((0, 2.95, z), [(0, .09), (.045, .09), (.045, .04), (.09, .03), (.09, 0)], 'steel', 6, tag='capnut')
    E.lathe((.0, 2.97, -4.40), [(0, .16), (.10, .16), (.20, .13), (.21, .03), (.16, 0)], 'black', 12)
    # exhaust side (toward the camera), inlet side
    for i, z in enumerate((-4.82, -4.22, -3.62, -3.02)): E.tube([(.42, 2.42, z), (.72, 2.40, z), (.88, 2.22, z * .8 - .78), (.90, 1.9, -3.9)], .115, 'manifold', 8, k=.8, tag='pipes' if i else None)
    E.tube([(.90, 2.0, -3.9), (.94, 1.5, -3.8), (.8, 1.1, -3.0)], .15, 'manifold', 8); E.box((.80, 2.62, -3.92), (.46, .03, 1.9), 'shield', .01, RZ(-16)); E.box((.66, 2.52, -3.92), (.05, .22, 1.9), 'shield')
    for z in (-4.6, -3.95, -3.3): E.tube([(-.42, 2.38, z), (-.78, 2.42, z), (-.96, 2.50, -3.95)], .11, 'alu', 8, k=.8, tag='inlet')
    E.lathe((-.98, 2.42, -3.95), [(.20, 0), (.20, .28), (.26, .30), (.26, .44), (.18, .46)], 'alu', 12); E.box((-1.18, 2.56, -4.05), (.26, .28, .34), 'alu', .04)
    # air filter: the round pan everybody knows, with its snout
    E.lathe((-.86, 2.90, -3.85), [(0, .40), (.10, .40), (.14, .34), (.60, .33), (.70, .28), (.72, .22), (.72, .06), (.66, 0), (.3, 0)], 'pan', 24); E.lathe((-.86, 3.29, -3.85), [(0, .10), (.05, .10), (.05, .05), (.12, .04), (.12, 0)], 'steel', 8); E.tube([(-1.30, 3.02, -4.35), (-1.52, 3.0, -4.75), (-1.55, 2.98, -5.20)], .19, 'pan', 9, flat=None)
    # alternator, its arm and THE NUT
    E.lathe((.95, 2.52, -5.02), [(0, -.30), (.22, -.30), (.30, -.24), (.30, .16), (.24, .24), (0, .24)], 'alu', 16, 'z'); E.lathe((.95, 2.52, -5.36), [(0, -.09), (.17, -.09), (.19, -.05), (.14, 0), (.19, .05), (.17, .07)], 'steel', 12, 'z'); [E.box((.95 + .24 * math.cos(a), 2.52 + .24 * math.sin(a), -5.27), (.05, .09, .05), 'black', rot=RZ(math.degrees(a)), k=.6, tag='slits') for a in np.linspace(0, 5.5, 8)]
    E.box((.62, 2.86, -5.13), (.80, .06, .16), 'steel', .02, RZ(9)); E.box((.92, 2.80, -5.14), (.20, .30, .14), 'alu', .03)
    E.lathe((NUT[0], 2.90, NUT[2]), [(.13, 0), (.13, .03), (0, .03)], 'steel', 14); E.lathe((NUT[0], 2.93, NUT[2]), [(.105, 0), (.112, .015), (.112, .105), (.095, .12), (0, .12)], 'nut', 6, tag='nut'); E.lathe((NUT[0], 3.04, NUT[2]), [(.052, 0), (.052, .06), (.03, .075), (0, .075)], 'steel', 10)
    # water: thermostat, hoses
    E.lathe((.20, 2.60, -5.24), [(.18, 0), (.18, .22), (.14, .26), (0, .27)], 'alu', 12)
    if not burnt:
        J([(.20, 2.80, -5.28), (.24, 2.98, -5.45), (.36, 3.04, -5.72), (.50, 3.04, -5.90)], .125, 'hose', 10); E.lathe((.27, 3.0, -5.52), [(.142, -.03), (.142, .03)], 'steel', 12, 'z', RX(-20)); J([(-.5, 1.6, -5.2), (-.9, 1.7, -5.6), (-1.0, 1.75, -5.85)], .12, 'hose', 8, k=.6)
        J([(.80, 3.03, -4.62), (.62, 3.12, -4.0), (.66, 3.10, -3.0), (.92, 3.02, -2.4), (.95, 2.98, -2.06)], .062, 'hose', 7); J([(.98, 2.90, -4.62), (.86, 2.98, -4.0), (.90, 2.96, -3.0), (1.18, 2.92, -2.5), (1.2, 2.90, -2.06)], .062, 'hose', 7); [E.box((.84, 3.02, z), (.34, .15, .05), 'black', .01, k=.7, tag='clip') for z in (-3.9, -2.9)]
        # spark leads, coil, wires
        E.lathe((-.52, 2.30, -4.98), [(.15, 0), (.15, .30), (.20, .34), (.20, .50), (.12, .56), (0, .56)], 'black', 10)
        for i, z in enumerate((-4.74, -4.16, -3.58, -3.0)): J([(-.52, 2.86, -4.98), (-.42, 3.04, -4.8 + i * .1), (-.40, 2.98, z - .2), (-.37, 2.62, z)], .032, 'lead', 5, k=1.1, tag='leads' if i else None)
        E.lathe((1.45, 2.62, -2.35), [(0, .62), (.05, .62), (.14, .55), (.17, .5), (.17, 0), (0, 0)], 'coil', 12); J([(-.52, 2.88, -4.98), (-.1, 3.22, -4.3), (.8, 3.28, -3.2), (1.42, 3.24, -2.4)], .032, 'lead', 5)
        J([(-1.6, 3.0, -5.6), (-1.75, 3.05, -4.4), (-1.72, 3.04, -3.0), (-1.2, 3.12, -2.15), (0, 3.10, -2.1), (1.3, 3.08, -2.12)], .045, 'loom', 6, k=.8); J([(1.70, 3.04, -5.7), (1.74, 3.06, -4.4), (1.70, 3.04, -2.6), (1.3, 3.08, -2.12)], .035, 'loom', 5, k=.8); J([(.95, 2.66, -4.8), (1.30, 2.86, -4.5), (1.68, 3.02, -4.2)], .03, 'red', 5)
    # battery with its poles, brake pump, bottle, box of the regulator
    E.box((-1.42, 2.52, -5.42), (.62, .62, .86), 'batt' if not burnt else 'char', .03); E.box((-1.42, 2.18, -5.42), (.74, .08, 1.0), 'steel', .02)
    if not burnt:
        E.box((-1.42, 2.85, -5.42), (.60, .05, .84), 'batttop', .02); [E.lathe((-1.42 + .18, 2.87, -5.42 + s * .28), [(.06, 0), (.05, .11), (0, .11)], 'lead2', 8, tag='pole') for s in (1, -1)]; J([(-1.24, 2.95, -5.14), (-1.0, 3.06, -5.0), (-.9, 2.8, -4.6), (-.6, 2.0, -4.4)], .055, 'red', 6); J([(-1.24, 2.95, -5.70), (-1.5, 3.05, -5.95), (-1.75, 2.8, -5.8)], .05, 'black', 6)
        E.box((1.52, 2.62, -2.95), (.42, .66, .50), 'bottle', .08); E.lathe((1.52, 2.95, -2.95), [(.13, 0), (.14, .08), (.10, .11), (0, .11)], 'cap', 10)
    E.lathe((-1.28, 2.62, -2.12), [(0, -.30), (.30, -.30), (.44, -.16), (.46, -.08), (.40, 0)], 'black', 18, 'z'); E.box((-1.28, 2.66, -2.72), (.20, .22, .55), 'iron', .05); [E.lathe((-1.28, 2.80, z), [(.10, 0), (.11, .20), (.09, .24), (0, .24)], 'bottle' if not burnt else 'char', 10, tag='res') for z in (-2.86, -2.60)]
    E.box((.25, 3.02, -2.12), (.52, .36, .12), 'steel', .03); E.box((0, 2.35, -2.02), (3.7, 1.9, .06), 'bay', skip='ZxXyY'); E.box((0, 1.15, -4.1), (3.4, .05, 4.0), 'under', skip='y', k=.35)
    return E


def wheels(burnt):
    W = Shape(); w = Shape()
    if not burnt: w.lathe((0, 0, 0), [(.60, .30), (.90, .30), (.97, .24), (1.0, .14), (1.0, -.14), (.97, -.24), (.90, -.30), (.60, -.30)], 'tyre', 22, 'x', k=.8); y = WR
    else: y = .66
    w.lathe((0, 0, 0), [(0, .20), (.12, .20), (.16, .15), (.30, .10), (.44, .14), (.54, .08), (.58, .26), (.62, .29), (.62, .24)], 'rimw', 20, 'x'); w.lathe((0, 0, 0), [(.62, .24), (.60, -.29), (.50, -.2), (0, -.2)], 'black', 14, 'x', k=.5)
    for i, zc in enumerate(AX):
        for sx in (1, -1): W.join(w, (sx * (WX - .02), y, zc), RY(0 if sx > 0 else 180) @ RX(23 * i + 40 * sx), share=True)
    return W


def glass(): # thin panes, the material of the game makes them clear
    G = Shape(); zf = lambda y: interp(y, (3.42, -1.95), (4.98, -.92)); ww = lambda y: interp(y, (3.42, 2.44), (4.98, 2.08))
    G.grid(lambda u, v: (lambda y, x: (x, y, zf(y) + .05 - .10 * (1 - (x / 2.4) ** 2)))(3.52 + 1.34 * v, (1 - 2 * u) * (2.20 - .30 * v)), 6, 1, 'glass')
    for s in (1, -1): G.sheet([(s * (ww(3.48) - .06), 3.48, -1.55), (s * (ww(3.48) - .06), 3.48, 1.26), (s * (ww(4.80) - .06), 4.80, 1.18), (s * (ww(4.80) - .06), 4.80, -.72)], 'glass', look=(s, 0, 0))
    G.sheet([(-1.57, 3.60, 1.50), (1.57, 3.60, 1.50), (1.57, 4.72, 1.40), (-1.57, 4.72, 1.40)], 'glass', look=(0, 0, 1)); return G


def shape():
    for burnt, n in ((False, 'pickup'), (True, 'pickupburnt')):
        reset(); b = body(burnt).obj('Body', 40); e = engine(burnt).obj('Engine', 42); w = wheels(burnt).obj('Wheels', 45); o = [b, e, w]
        if not burnt: g = glass().obj('Glass', 60)
        print(n, {q.name: tris(q) for q in o})
        if burnt: pack([b, e, w], 1024, 3, weights={'Engine': 1.5, 'Wheels': .8})
        else: pack([b, w], 1024, 3, weights={'Wheels': .9}); pack([e], 1024, 3)
        save(n)


def bake():
    O = load('pickup'); buffers('film_pickup', [[O['Body'], O['Wheels']]], extra={0: [O['Engine']]}, wear=.09); O = load('pickup'); buffers('film_engine', [[O['Engine']]], extra={0: [O['Body']]}, ground=False, wear=.05, round_=.03, ao=.9)
    O = load('pickupburnt'); buffers('film_burnt', [[O['Body'], O['Engine'], O['Wheels']]], wear=.09)


SEA, WHITE = (86, 120, 106), (196, 190, 174)
DUST = (150, 132, 108)
def sheetmetal(c, col=SEA, seed=1, rough=.44, chips=.30): return painted(c, col, rough, chips=chips, tile=4.4, seed=seed, scratch=.3, fade=.22, grime=.35, streak=.4, dust=.30, foot=.55, footc=(112, 96, 78), run=.55, edge=1.0, primer=(120, 86, 70), clouds=.16)
def ashy(s, k=.7, seed=0): # what a fire leaves: white and grey ash on top, black below
    c = s.c; s.over(step(c.fbm(1.1, 5, seed + 5, .6), .46, .72) * .7, (24, 22, 21), .95); u = step(c.N[:, 1], .3, .95) * step(c.fbm(1.7, 5, seed + 9, .6), .35, .7); s.over(u * k, (132, 127, 120), .98, .012); return s.shade(.6)
def burntsteel(c, seed=0, hot=.6): # paint is gone: blue black scale, orange rust, grey patches
    s = Coat(c, (58, 52, 50), .82).clouds(.25, .8, seed); s.over(step(c.fbm(.9, 5, seed + 2, .6), .42, .66) * hot, s.rustcol(seed, .95), .9); s.over(step(c.fbm(1.6, 5, seed + 3, .6), .58, .75) * .55, (108, 104, 100), .9); s.over(step(c.fbm(.55, 4, seed + 4), .55, .75) * .6, (26, 25, 26), .85); s.H += .010 * (c.fbm(9, 4, seed) - .5); return ashy(s, .55, seed)


def paint():
    T = Set('film_pickup'); mt = lambda col, r=.4, **k: (lambda c: steel(c, col, r, rust=.35, bare=.35, dust=.25, grime=.4, **k))
    T.paint({'paint': lambda c: sheetmetal(c), 'roof': lambda c: painted(c, WHITE, .62, chips=.42, tile=3.4, seed=7, scratch=.2, fade=.1, grime=.4, streak=.5, dust=.45, run=.7, primer=SEA, clouds=.14), 'bedin': lambda c: painted(c, (70, 96, 86), .6, chips=.62, tile=3.4, seed=4, scratch=.8, grime=.7, dust=.6, foot=0, run=.4, primer=(120, 86, 70)),
             'bay': lambda c: painted(c, (62, 84, 74), .6, chips=.25, seed=5, grime=1.0, dust=.3), 'chrome': lambda c: steel(c, (150, 150, 146), .24, rust=.35, bare=.1, scratch=.4, grime=.4, dust=.25, photo=.2), 'black': lambda c: plastic(c, (30, 30, 31), .6, dust=.4), 'steel': mt((110, 110, 108)), 'rubber': lambda c: rubber(c, dust=.35),
             'lampglass': lambda c: lens(c, (196, 194, 184), .10, .006), 'amber': lambda c: lens(c, (176, 92, 30), .2), 'tail': lambda c: lens(c, (120, 20, 16), .2), 'under': lambda c: flat(c, (26, 24, 23), .9), 'inside': lambda c: flat(c, (40, 36, 33), .85, dust=.5), 'seat': lambda c: cloth(c, (92, 66, 48), ACG('Fabric030'), 1.3, .6, .6, stain=.5),
             'board': lambda c: wood(c, 'raw_plank_wall', (146, 122, 92), sat=.6, keep=.95, vary=.5, wear=.6, grime=.5, salt=0), 'post': lambda c: wood(c, 'raw_plank_wall', (120, 98, 74), sat=.5, keep=.95, vary=.2, wear=.5, grime=.6, salt=0), 'tyre': lambda c: rubber(c, (34, 34, 34), dust=.6, foot=.5, dustc=(120, 104, 86)), 'rimw': lambda c: painted(c, (170, 164, 148), .5, chips=.4, tile=2.5, seed=8, grime=.8, dust=.3, scratch=.2)})
    # gaps between the sheets, trim line, screws, a hand painted number plate without a number
    for sx in (1, -1):
        x = lambda z, y: sx * hw(z, y); T.groove([(x(F1, y), y, F1 + .01) for y in np.linspace(1.1, 3.05, 7)], .05, .03, .85); T.groove([(x(1.05, y), y, 1.05) for y in np.linspace(1.1, 3.05, 7)], .045, .03, .85); T.groove([(x(z, 1.16), 1.16, z) for z in np.linspace(F1, 1.05, 7)], .045, .03, .8)
        T.groove([(x(z, 2.20), 2.20, z) for z in np.linspace(F0 + .1, B1, 40)], .035, .012, .30); T.groove([(x(z, 2.62), 2.62, z) for z in np.linspace(F0 + .1, B1, 40)], .035, .012, .30)
    T.groove([(-1.95, 3.12, B1), (-1.95, 1.4, B1), (1.95, 1.4, B1), (1.95, 3.12, B1)], .045, .03, .8); T.bumps([(s * 1.98, 3.36, z) for s in (1, -1) for z in np.linspace(-6.0, -2.3, 6)], .05, .02, .5, (120, 118, 112), 'Body', .4)
    T.save('Pickup', rsize=512)
    T = Set('film_engine'); oily = lambda s, k=.8, seed=3: s.over(step(s.c.fbm(1.8, 5, seed, .6), .45, .75) * k * .6, (26, 22, 18), .38)
    T.paint({'core': lambda c: (lambda s: (s.mul((.55 + .75 * (np.abs(np.sin(c.P[:, 0] * 46)) > .35))[:, None] * (.8 + .4 * (np.abs(np.sin(c.P[:, 1] * 90)) > .5))[:, None]), s)[1])(steel(c, (52, 52, 52), .7, rust=.3, bare=0, scratch=0, dust=.2)), 'brass': lambda c: steel(c, (126, 100, 58), .42, rust=.15, bare=.4, dust=.3), 'steel': lambda c: steel(c, (128, 128, 126), .36, rust=.45, bare=.5, dust=.2, tile=1.4),
             'nut': lambda c: steel(c, (172, 170, 164), .28, rust=.10, bare=.9, dust=0, grime=.2, scratch=.9, tile=.9), 'bay': lambda c: oily(painted(c, (74, 100, 88), .55, chips=.34, tile=2.4, seed=5, grime=1.0, dust=.35, scratch=.3, primer=(120, 86, 70)), .7), 'iron': lambda c: oily(painted(c, (62, 66, 70), .6, chips=.35, tile=1.6, seed=2, grime=1.1, dust=.3, scratch=.1), 1.), 'alu': lambda c: oily(steel(c, (138, 138, 134), .45, rust=.05, bare=.4, grime=.9, dust=.3, tile=1.5), .7, 6),
             'cover': lambda c: oily(painted(c, (158, 74, 40), .5, chips=.45, tile=1.8, seed=9, grime=.9, dust=.25, scratch=.3, under=(150, 148, 142), run=.1), .55), 'black': lambda c: plastic(c, (32, 32, 33), .55, grime=.6, dust=.4), 'plastic': lambda c: plastic(c, (38, 40, 42), .5, grime=.7, dust=.5), 'rubber': lambda c: rubber(c, dust=.2), 'manifold': lambda c: steel(c, (96, 76, 62), .85, rust=1.0, bare=.05, scratch=0, dust=.15, tile=1.2), 'shield': lambda c: steel(c, (150, 146, 138), .45, rust=.5, bare=.3, dust=.3, tile=1.2),
             'pan': lambda c: painted(c, (52, 78, 104), .42, chips=.34, tile=1.7, seed=11, grime=.6, dust=.35, scratch=.5, under=(140, 138, 132), run=.1), 'hose': lambda c: rubber(c, (34, 34, 35), .6, dust=.35), 'lead': lambda c: rubber(c, (112, 44, 32), .5, dust=.3), 'coil': lambda c: painted(c, (46, 60, 88), .4, chips=.2, tile=1.2, grime=.6), 'loom': lambda c: cloth(c, (40, 38, 36), None, .5, .5), 'red': lambda c: rubber(c, (140, 30, 24), .5, dust=.25), 'batt': lambda c: plastic(c, (36, 36, 38), .5, dust=.5), 'batttop': lambda c: plastic(c, (188, 170, 60), .5, dust=.4, grime=.8), 'lead2': lambda c: steel(c, (150, 152, 150), .5, rust=.2),
             'bottle': lambda c: plastic(c, (188, 184, 166), .35, dust=.3, grime=.6), 'cap': lambda c: plastic(c, (40, 70, 120), .4), 'under': lambda c: flat(c, (22, 20, 19), .9)})
    T.bumps([(s * .40, 2.63, z) for s in (1, -1) for z in np.linspace(-5.05, -2.8, 6)], .035, .02, .5, (120, 118, 112), 'Engine', .4); T.bumps([(-1.62 + .13 * i, 2.88, -5.42 + .13 * j) for i in (1, 2) for j in (-2, 0, 2)], .045, .012, .4, (60, 58, 40), 'Engine')
    T.save('PickupEngine', rsize=512)
    T = Set('film_burnt'); sc = lambda seed, hot=.6: (lambda c: burntsteel(c, seed, hot)); ch = lambda c: ashy(Coat(c, (30, 28, 27), .95).clouds(.3, 1.4, 3), .5, 3)
    T.paint({n: sc(i, h) for i, (n, h) in enumerate({'paint': .62, 'roof': .75, 'bedin': .7, 'bay': .45, 'chrome': .3, 'steel': .5, 'under': .2, 'inside': .3, 'core': .5, 'iron': .35, 'cover': .5, 'manifold': 1., 'shield': .6, 'pan': .55, 'rimw': .6, 'rustbare': 1.2, 'alu': .15, 'nut': .4, 'brass': .3}.items())} | {n: ch for n in ('black', 'rubber', 'char', 'plastic', 'lead2', 'post')})
    for sx in (1, -1): x = lambda z, y: sx * hw(z, y); T.groove([(x(F1, y), y, F1 + .01) for y in np.linspace(1.1, 3.05, 7)], .06, .03, .85); T.groove([(x(1.05, y), y, 1.05) for y in np.linspace(1.1, 3.05, 7)], .06, .03, .85)
    T.save('PickupBurnt', rsize=512)


def write_():
    O = load('pickup'); write('Pickup', {'Body': (O['Body'], {'set': 'Pickup'}), 'Wheels': (O['Wheels'], {'set': 'Pickup'}), 'Engine': (O['Engine'], {'set': 'PickupEngine'}), 'Glass': (O['Glass'], {'color': [18, 24, 26], 'material': 'Glass', 'transparency': .4})}, 'old pickup without its bonnet, engine to look at', family='film')
    O = load('pickupburnt'); write('PickupBurnt', {'Body': (O['Body'], {'set': 'PickupBurnt'}), 'Wheels': (O['Wheels'], {'set': 'PickupBurnt'}), 'Engine': (O['Engine'], {'set': 'PickupBurnt'})}, 'the same truck after the fire', family='film')


if __name__ == '__main__': fam.run(shape if BL else None, bake if BL else None, paint, write_ if BL else None)
