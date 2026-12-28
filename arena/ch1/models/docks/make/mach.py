# Machines of the salt hall: forklift, pallet rack with loads, loading ramp. Picture set DK_Machine (1024)
# The forklift is old machine green, second hand, with a hand painted 2: the only green thing in the hall, so everybody finds it again. Salt has eaten the forks bright.
import os, sys, random
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import base
from base import np
from surf import *
import fam, math
BL = [m for m in sys.argv[1:] if m != 'paint'] or len(sys.argv) < 2
if BL: from kit import *
FA, RA, FR, RR = -2.45, 2.55, .92, .78   # axles, wheel radius


def rr(x, z0, z1, r, y, n=3):
    """plan outline with round corners at the back (z1): half width x"""
    o = [(-x, y, z0), (x, y, z0)]
    for s in (1, -1): o += [(s * (x - r + r * math.cos(math.radians(a if s > 0 else 90 - a))), y, z1 - r + r * math.sin(math.radians(a if s > 0 else 90 - a))) for a in [90 * i / n for i in range(n + 1)]]
    return o


def truck(B):
    g, d = 'green', 'dark'
    B.box((0, 1.28, .1), (2.7, .72, 3.6), d, k=.6); B.loft([rr(1.72, 1.95, 4.10, .55, .72), rr(1.80, 1.95, 4.22, .60, 1.1), rr(1.80, 1.95, 4.22, .60, 2.75), rr(1.62, 2.02, 4.02, .60, 3.12)], 'weight')   # counterweight
    B.prism([(-1.75, 1.62), (.35, 1.62), (.35, 1.50), (-1.75, 1.50)], -1.70, 1.70, 'plate', plane='zy', k=.9); B.box((0, 2.25, 1.28), (2.55, 1.45, 1.95), g, .10, skip='y'); B.box((0, 3.02, 1.22), (2.2, .10, 1.9), g, k=.8)   # floor, engine cover
    for x in (-1, 1): B.prism([(-1.75, .95), (2.0, .95), (2.0, 2.1), (.45, 2.1), (.25, 1.62), (-1.2, 1.62), (-1.75, 1.62)], x * 1.42, x * 1.74, g, plane='zy', k=.95, tag='fr'); B.box((x * 1.60, 1.12, -.6), (.42, .08, 1.0), 'plate', k=.8)
    B.prism([(-1.80, 1.55), (-1.36, 1.55), (-1.30, 3.30), (-1.52, 3.62), (-1.80, 3.62)], -1.45, 1.45, g, plane='zy'); B.box((0, 3.50, -1.42), (1.7, .26, .10), d, rot=RX(-30), k=1.0); B.sheet([(-.75, 3.40, -1.33), (.75, 3.40, -1.33), (.75, 3.60, -1.45), (-.75, 3.60, -1.45)], 'dials', k=1.5, look=(0, .5, 1))
    c = Vector((0, 3.98, -.92)); Q = RX(-28); q = lambda x, y, z: tuple(c + Q @ Vector((x, y, z))); B.tube([q(.52 * math.cos(6.2832 * i / 12), 0, .52 * math.sin(6.2832 * i / 12)) for i in range(12)], .042, 'black', 4, closed=True); B.tube([q(0, -.02, 0), q(0, -.95, 0)], .06, 'black', 5, k=.7); B.box(q(0, 0, 0), (.95, .035, .08), 'black', rot=Q, k=.7); B.box(q(0, 0, .22), (.08, .035, .45), 'black', rot=Q, k=.7); B.lathe(q(-.36, .02, .30), [(.03, 0), (.055, .10), (0, .16)], 'black', 5, k=.7)
    for i in range(3): B.tube([(.95 + i * .16, 3.35, -1.40), (.97 + i * .16, 3.95, -1.18)], .022, 'steel', 4, k=.7); B.lathe((.97 + i * .16, 3.95, -1.18), [(.03, -.02), (.055, .04), (0, .11)], 'red' if i == 0 else 'black', 5, k=.7)
    B.box((0, 3.28, 1.18), (1.55, .38, 1.55), 'seat', .10, skip='y'); B.box((0, 4.18, 1.92), (1.45, 1.55, .32), 'seat', .10, rot=RX(10)); B.box((0, 3.62, 2.02), (1.0, .5, .10), d, k=.6)
    # roof guard
    for x in (-1, 1):
        B.tube([(x * 1.52, 3.55, -1.62), (x * 1.42, 6.92, -1.05)], 0, d, flat=(.17, .20)); B.tube([(x * 1.50, 3.05, 2.35), (x * 1.46, 5.2, 2.62), (x * 1.42, 6.92, 2.30)], 0, d, flat=(.17, .20)); B.box((x * 1.42, 6.96, .62), (.18, .16, 3.55), d, skip='', k=.9)
    for i in range(9): B.box((0, 6.98, -1.10 + i * .425), (2.7, .10, .10), d, skip='xX', k=.8, tag='gbar')
    B.box((0, 6.96, -1.10), (2.7, .16, .16), d, skip='xX', k=.8, tag='gb2'); B.box((0, 6.96, 2.34), (2.7, .16, .16), d, skip='xX', k=.8, tag='gb2')
    B.lathe((0, 3.98, 3.12), [(0, -1.35), (.32, -1.33), (.54, -1.10), (.54, 1.02), (.32, 1.25), (0, 1.27)], 'tank', 12, 'x'); [B.lathe((x, 3.98, 3.12), [(.56, -.07), (.58, 0), (.56, .07)], 'steel', 12, 'x', k=.7, tag='strap') for x in (-.62, .62)]; B.cyl((1.42, 3.98, 3.12), .15, .30, 'brass', 'x', 7, k=.8); B.tube([(1.55, 3.98, 3.12), (1.78, 3.9, 3.0), (1.72, 3.2, 2.4), (1.2, 2.9, 2.1)], .035, 'black', 4, k=.7); [B.box((x, 3.36, 3.12), (.16, .5, .9), d, k=.7, tag='cradle') for x in (-.62, .62)]
    for x in (-1, 1): B.box((x * 1.42, 5.75, -1.52), (.34, .34, .26), d, .04); B.box((x * 1.40, 2.35, 4.20), (.42, .22, .05), 'tail', skip='z', k=1.2)
    B.cyl((-1.1, 7.10, 2.1), .16, .10, d, 'y', 8, k=.8)


def mast(M):
    for x in (-1, 1): M.box((x * .78, 3.72, -3.02), (.20, 6.75, .46), 'dark', skip='y', tag='mo'); M.box((x * .56, 3.72, -3.02), (.14, 6.75, .30), 'rail', skip='y', k=.8, tag='mi'); M.tube([(x * .30, .9, -2.86), (x * .30, 6.6, -2.86)], .085, 'chrome', 6, k=.8); M.tube([(x * .30, .7, -2.86), (x * .30, 4.0, -2.86)], .14, 'dark', 6, k=.8); M.box((x * .16, 5.2, -3.10), (.09, 3.0, .05), 'chain', k=.9, tag='chain'); M.tube([(x * 1.0, 1.75, -1.85), (x * .95, 2.55, -2.82)], .10, 'chrome', 5, k=.7)
    for y in (.62, 6.98, 3.6): M.box((0, y, -2.94), (1.75, .30, .26), 'dark', k=.8)
    M.box((0, 1.0, -2.55), (1.9, .5, .5), 'dark', k=.6)


def forks(F):
    for y in (.72, 1.95): F.box((0, y, -3.36), (3.15, .34, .16), 'dark')
    for x in (-1, 1):
        F.box((x * .55, 1.35, -3.26), (.22, 1.5, .12), 'dark', k=.7); X = x * .78; w = .22; pr = [(-3.44, 2.10), (-3.60, 2.08), (-3.62, .42), (-3.72, .30), (-7.05, .20), (-7.12, .14), (-3.62, .10), (-3.46, .20)]; F.prism(pr, X - w, X + w, 'fork', plane='zy')
    for x in (-1.5, 1.5): F.box((x, 2.9, -3.38), (.12, 3.6, .12), 'dark', k=.9)
    F.box((0, 4.66, -3.38), (3.12, .12, .12), 'dark', k=.9); [F.box((-.9 + i * .6, 3.4, -3.38), (.08, 2.5, .08), 'dark', skip='yY', k=.8, tag='grid') for i in range(4)]


def wheel(W, r, w, m='tyre'):
    W.lathe((0, 0, 0), [(r * .60, -w / 2), (r * .95, -w / 2), (r, -w / 2 + .08), (r, w / 2 - .08), (r * .95, w / 2), (r * .60, w / 2), (r * .55, w / 2 - .14)], m, 16, 'x'); W.lathe((0, 0, 0), [(r * .56, w / 2 - .12), (r * .30, w / 2 - .20), (r * .26, w / 2 - .02), (0, w / 2)], 'hub', 16, 'x'); W.lathe((0, 0, 0), [(0, -w / 2 + .02), (r * .62, -w / 2 + .02)], 'hub', 12, 'x', k=.5)


def rack(R):
    """10.2 wide, 12 high, 3.6 deep, front +z. Shelves at y .55, 4.1, 7.8"""
    for x in (-5.0, 5.0):
        for z in (-1.68, 1.68): R.box((x, 6, z), (.30, 12, .26), 'upright', skip='y', tag='up', k=.9); R.box((x, .04, z), (.55, .08, .5), 'upright', skip='y', k=.7, tag='foot')
        for i in range(4): a, b = (x, .8 + i * 2.9, -1.6), (x, 3.4 + i * 2.9, 1.6); R.tube([a, b] if i % 2 == 0 else [(x, a[1], 1.6), (x, b[1], -1.6)], 0, 'upright', flat=(.10, .14), k=.7, tag='brace', caps=False); 
        for y in (.75, 11.6): R.box((x, y, 0), (.10, .14, 3.1), 'upright', skip='zZ', k=.7, tag='tie')
    for y in (4.1, 7.8, .55):
        for z in (-1.68, 1.68): R.box((0, y - .22, z), (9.7, .44, .22), 'beam', skip='xX', tag='beam'); [R.box((x * 4.86, y - .22, z), (.08, .72, .34), 'beam', k=.8, tag='hook') for x in (-1, 1)]
        for i in range(3): R.box((-3.2 + i * 3.2, y - .05, 0), (3.1, .10, 3.2), 'deck', k=.9, tag='deck')


def ramp(R):
    """rolls against a truck: foot at z 7.4, top y 3.9 at z -7.0, 5.8 wide"""
    a = math.degrees(math.atan2(3.86, 14.2)); Q = RX(a); L = math.hypot(3.86, 14.2); c = (0, 1.96, .28)
    q = lambda x, y, z: tuple(Vector((0, 1.93, .30)) + Q @ Vector((x, y, z))); [R.sheet([q(-2.75, sg * .07, -L / 2), q(2.75, sg * .07, -L / 2), q(2.75, sg * .07, L / 2), q(-2.75, sg * .07, L / 2)], 'deck' if sg > 0 else 'dark2', k=1.0 if sg > 0 else .28, look=(0, sg, 0)) for sg in (1, -1)]
    for x in (-1, 1): R.prism([(7.5, .02), (-6.85, 3.92), (-6.85, 4.22), (-6.6, 4.32), (7.2, .60), (7.5, .30)], x * 2.75, x * 2.93, 'yellow', plane='zy', k=.95, tag='yr'); R.prism([(5.0, .30), (-6.8, 3.55), (-6.8, 2.95), (3.0, .30)], x * 2.45, x * 2.62, 'dark2', plane='zy', k=.6, tag='sb')
    for z, y in ((4.5, .75), (1.8, 1.4), (-1.0, 2.1), (-3.8, 2.85), (-6.5, 3.55)): R.box((0, y - .20, z), (4.9, .26, .20), 'dark2', skip='xX', k=.6, tag='cross')
    R.box((0, 3.90, -7.35), (5.0, .09, 1.1), 'deck', rot=RX(-6), k=.8); R.box((0, .06, 7.65), (5.5, .06, .7), 'deck', rot=RX(5), k=.8)
    for x in (-1, 1): R.box((x * 2.2, 1.45, -6.2), (.30, 2.9, .30), 'dark2', skip='Y', k=.8); R.box((x * 2.2, .06, -6.2), (.8, .12, .8), 'dark2', skip='y', k=.7); R.lathe((x * 2.05, .62, -1.2), [(.18, -.19), (.55, -.19), (.62, -.10), (.62, .10), (.55, .19), (.18, .19), (0, .16)], 'tyre2', 12, 'x', k=.9, tag='rw'); R.box((x * 1.75, 1.1, -1.2), (.12, 1.2, .3), 'dark2', k=.6)
    R.tube([(-2.05, .62, -1.2), (2.05, .62, -1.2)], .10, 'dark2', 6, k=.5); R.tube([(1.2, 3.2, -6.7), (1.25, 2.4, -7.1), (1.3, 1.6, -7.0)], .05, 'chain', 4, k=.7)


UNITS = {'Truck': truck, 'Mast': mast, 'Forks': forks, 'WheelF': lambda s: wheel(s, FR, .74), 'WheelR': lambda s: wheel(s, RR, .60), 'Rack': rack, 'Ramp': ramp}


def shape():
    reset(); O = {}
    for n, f in UNITS.items(): s = Shape(); f(s); O[n] = s.obj(n)
    s = Shape(); [s.box((x * 1.42, 5.75, -1.665), (.26, .26, .05), 'lamp', skip='Z') for x in (-1, 1)]; O['Lamps'] = s.obj('Lamps'); s = Shape(); s.lathe((-1.1, 7.14, 2.1), [(.14, 0), (.14, .20), (.08, .30), (0, .32)], 'beacon', 8); O['Beacon'] = s.obj('Beacon')
    cull(O['Truck'], n=140, res=900); cull(O['Mast'], n=80); cull(O['Forks'], n=80, down=True); cull(O['Ramp'], n=80); print({n: tris(o) for n, o in O.items()}); pack(list(O.values()), 1024, 3); save('mach')


def bake(): O = load('mach'); buffers('mach', [[O['Truck']], [O['Mast']], [O['Forks']], [O['WheelF']], [O['WheelR']], [O['Rack']], [O['Ramp']], [O['Lamps']], [O['Beacon']]], wear=.085)


def paint():
    T = Set('mach'); G = (62, 98, 86)
    def green(c): return painted(c, G, .44, .40, 4.6, 2, .5, (150, 150, 142), foot=1.6, dust=.55, run=.6, primer=(120, 112, 98), grime=.6)
    T.paint({'green': green, 'weight': lambda c: painted(c, (58, 92, 82), .52, .46, 5, 4, .6, foot=1.8, dust=.5, bare=.3, grime=.6), 'dark': lambda c: painted(c, (40, 42, 43), .5, .42, 3.6, 5, .4, dust=.4, foot=.8), 'plate': lambda c: checker(c), 'dials': lambda c: Coat(c, (16, 16, 17), .3), 'black': lambda c: plastic(c, (32, 32, 33), .55, .3, .4, .4), 'red': lambda c: plastic(c, (150, 36, 28), .4), 'seat': seat, 'tank': lambda c: painted(c, (176, 174, 164), .4, .34, 2.6, 6, .5, dust=.35, run=.8), 'steel': lambda c: steel(c, (112, 114, 114), .4, .5, .4), 'brass': lambda c: steel(c, (150, 124, 70), .35, .1, .3), 'tail': lambda c: lens(c, (130, 20, 16)), 'rail': lambda c: grease(c), 'chrome': lambda c: steel(c, (150, 154, 156), .2, .1, .2, .6, 0), 'chain': lambda c: chainlinks(c),
             'fork': fork, 'tyre': lambda c: solid_tyre(c), 'tyre2': lambda c: rubber(c, (40, 40, 40), .85, .5), 'hub': lambda c: painted(c, (150, 146, 132), .5, .5, 2.4, 7, dust=.3, foot=0, grime=.8), 'upright': lambda c: galv(c, (112, 118, 122), .46, .34, .5, .5, 1.2, 3), 'beam': lambda c: painted(c, (146, 78, 46), .5, .38, 4, 8, .5, dust=.6, run=.3), 'deck': lambda c: deckplate(c), 'yellow': lambda c: painted(c, (170, 132, 46), .5, .52, 4, 9, .6, dust=.5, foot=1.0), 'dark2': lambda c: painted(c, (62, 64, 64), .6, .55, 4, 11, .3, dust=.4), 'lamp': lambda c: lens(c, (214, 210, 194), .12, .01), 'beacon': lambda c: lens(c, (196, 104, 24), .18, .01)})
    def dials(): im = Image.new('RGBA', (600, 80), (18, 18, 19, 255)); d = ImageDraw.Draw(im); [(d.ellipse([x, 8, x + 64, 72], fill=(30, 30, 31), outline=(110, 108, 100), width=4), d.line([(x + 32, 40), (x + 50, 24)], fill=(206, 70, 40), width=5)) for x in (30, 120, 210)]; [d.ellipse([330 + i * 44, 26, 356 + i * 44, 52], fill=c) for i, c in enumerate(((120, 30, 24), (120, 90, 24), (40, 90, 40), (120, 30, 24), (60, 60, 60)))]; return im
    T.stamp(dials(), (0, 3.50, -1.39), (1, 0, 0), (0, 1, -.6), 1.48, .22, .08, None, 1, .3, 0, 'Truck', 0, 0, .2)
    for sg in (1, -1): T.stamp(text('2', 300, 'sans'), (sg * 1.80, 2.0, 3.0), (0, 0, -sg), (0, 1, 0), .62, None, .25, (206, 200, 180), .9, .6, .002, 'Truck', .30, 3)
    T.stamp(text('MAX 2500 KG', 90, 'sans'), (0, 2.02, 4.25), (1, 0, 0), (0, 1, 0), 1.5, None, .2, (206, 200, 180), .8, .6, 0, 'Truck', .34, 4); T.groove([(-1.2, 1.55, 4.24), (1.2, 1.55, 4.24), (1.2, 2.5, 4.24), (-1.2, 2.5, 4.24)], .03, .03, .5, True, 'Truck')
    for x in (-1.28, 1.28): [T.groove([(x, 2.0 + i * .13, .75), (x, 2.0 + i * .13, 1.85)], .035, .03, .8, only='Truck') for i in range(5)]
    T.tint(lambda P, N: (step(np.abs(np.sin(P[:, 1] * 8.4)), .985, .995) * (np.abs(N[:, 2]) > .5) * 1., (14, 14, 14), .9), 'Rack')
    i = T.on('upright'); P = i.P; m = step(-np.hypot((P[:, 0] - np.round(P[:, 0] / 5) * 5) / .07, ((P[:, 1] % .42) - .21) / .10), -1.1, -.9) * (np.abs(i.N[:, 2]) > .5); T.C[i.i] *= (1 - .85 * m)[:, None]; T.H[i.i] -= .03 * m
    i = T.on('yellow'); z = (i.P[:, 2] + i.P[:, 1]) / .9; k = step(np.abs(z % 1 - .5), .24, .26) * .9; T.C[i.i] += (lin((34, 32, 30)) - T.C[i.i]) * (k * step(i.fbm(1.7, 5, 8, .6), .34, .46))[:, None]
    T.save('DK_Machine')


def checker(c, dust=.26): from_ = pic(ACG('DiamondPlate008C', 'Displacement'), True); s = steel(c, (92, 94, 94), .45, .5, .3, .6, dust, foot=0); h = c.tri(from_, 1.5); s.H += .028 * h; s.mul(.8 + .4 * h); return s
def deckplate(c): s = checker(c, .12); w = step(-np.abs(np.abs(c.P[:, 0]) - 1.35), -.75, -.2) * (.4 + .7 * c.fbm(1.2, 4, 5)); s.over(np.clip(w, 0, 1) * .45, (150, 150, 146), .32); return s
def grease(c): s = steel(c, (74, 76, 76), .3, .25, .3, .4, 0); s.over(step(c.fbm((3, .6, 3), 4, 4), .4, .65) * .7, (26, 23, 19), .28); return s
def chainlinks(c): s = steel(c, (70, 70, 68), .35, .4, .3, .6, .1); y = c.P[:, 1]; s.mul(.55 + .45 * step(np.abs(np.sin(y * 24)), .2, .5)); s.H += .02 * np.abs(np.sin(y * 24)); return s


def fork(c): # bare and bright underneath and at the tip, paint only at the top
    s = steel(c, (134, 134, 132), .32, .42, .5, .4, .25, seed=4); t = step(c.P[:, 1], .55, 1.6); p = painted(c, (44, 46, 46), .5, .55, 3, 6, .5, dust=.2); k = (t * step(c.fbm(1.6, 5, 3, .6) + .5 * t, .5, .62))[:, None]; s.C += (p.C - s.C) * k; s.R += (p.R - s.R) * k[:, 0]; s.H += (p.H - s.H) * k[:, 0]; return s


def solid_tyre(c):
    P = c.P; r = np.hypot(P[:, 1], P[:, 2]); a = np.arctan2(P[:, 2], P[:, 1]); s = rubber(c, (44, 43, 41), .85, 0, .2); R = r.max(); tr = step(r, R * .96, R * .99); m = step(np.abs(np.sin(a * 11 + np.sign(P[:, 0]) * .8)), .80, .93) * step(np.abs(P[:, 0]), .05, .10) * tr; s.H -= .05 * m; s.mul(1 - .5 * m); s.over(np.clip(c.fbm(1.8, 5, 6, .6) * 1.5 - .45, 0, 1) * .45, SALT, .94); return s


def seat(c): s = plastic(c, (40, 38, 36), .5, .4, .5, .3); s.photo(pic(PH('brown_leather')), 1.4, .4); s.over(step(c.fbm(1.5, 5, 9, .62) + .1 * c.edge, .70, .72), (156, 138, 100), .9, -.012); t = step(-np.abs(c.P[:, 0] + .25 + .12 * c.P[:, 2]), -.13, -.115) * step(c.N[:, 1], .5, .8); s.over(t, (120, 122, 120), .5, .006); return s


def lowrack(o):
    """the rack without its upper shelf: uprights pushed down to 8.3"""
    q = dup(o, 'RackL'); bm = bmesh.new(); bm.from_mesh(q.data)
    for v in bm.verts:
        if v.co.z > 11.9: v.co.z -= 3.7
        elif 11.5 < v.co.z < 11.7: v.co.z -= 3.6
    bad = [f for f in bm.faces if min(v.co.z for v in f.verts) > 6.5 and not all(8.25 < v.co.z < 8.35 for v in f.verts) and not all(7.88 < v.co.z < 8.12 for v in f.verts)]; bmesh.ops.delete(bm, geom=bad, context='FACES'); bm.to_mesh(q.data); bm.free()
    activate(q); bpy.ops.mesh.customdata_custom_splitnormals_clear(); q.data.set_sharp_from_angle(angle=math.radians(38)); q.modifiers.new('wn', 'WEIGHTED_NORMAL').keep_sharp = True; apply(q); return q


def write_():
    O = load('mach'); S = {'set': 'DK_Machine'}; m = {'Body': (O['Truck'], S), 'Mast': (O['Mast'], S), 'Forks': (O['Forks'], S)}
    for n, w, x, y, z in (('WheelFL', 'WheelF', -1.42, FR, FA), ('WheelFR', 'WheelF', 1.42, FR, FA), ('WheelRL', 'WheelR', -1.32, RR, RA), ('WheelRR', 'WheelR', 1.32, RR, RA)): m[n] = (moved(O[w], n + '_', x, y, z, ID3 if x > 0 else RY(180)), S)
    m['Lamps'] = (O['Lamps'], S); m['Beacon'] = (O['Beacon'], S)
    H = [{'mesh': 'Forks', 'slide': True, 'axis': [0, 1, 0], 'open': 3.6, 'max': 5.2, 'note': 'lifts. The tyres and the mast stay'}] + [{'mesh': n, 'at': [x, y, z], 'axis': [1, 0, 0], 'spin': True} for n, x, y, z in (('WheelFL', -1.42, FR, FA), ('WheelFR', 1.42, FR, FA), ('WheelRL', -1.32, RR, RA), ('WheelRR', 1.32, RR, RA))]
    write('Forklift', m, 'forks point to -z. Lamps and Beacon become Neon when they burn', [BOX(0, 2.0, 1.4, 3.6, 3.4, 5.6), BOX(0, 5.2, .5, 3.1, 3.7, 3.9), BOX(0, 3.6, -3.0, 2.0, 7, .7), BOX(-.78, .2, -5.3, .45, .3, 3.7, part='Forks'), BOX(.78, .2, -5.3, .45, .3, 3.7, part='Forks')], H, [{'name': 'Lamp', 'at': [s * 1.42, 5.75, -1.75], 'dir': [0, -.35, -1], 'kind': 'spot', 'angle': 80, 'range': 40, 'color': [255, 236, 200], 'mesh': 'Lamps'} for s in (-1, 1)] + [{'name': 'Beacon', 'at': [-1.1, 7.4, 2.1], 'kind': 'point', 'range': 22, 'color': [255, 150, 40], 'mesh': 'Beacon'}],
          ['vehicle', 'cover'], 'metal', 'middle on the ground', {'Seats': {'Driver': [0, 3.5, 1.1]}}, poses={'down': {}, 'lifted': {'Forks': 1}})
    write('LoadRamp', {'Ramp': (O['Ramp'], S)}, 'foot at z 7.9, lip at y 3.9, z -7.9. Two walkable slopes: use the pitch of the collider or a wedge', [BOX(0, 1.86, .3, 5.9, .3, 14.7, 0, pitch=15.2), BOX(0, 1.6, -6.2, 5, 3.2, .8)], tags=['cover'], kind='metal')
    g = borrow('goods', ['Pallet', 'SackA', 'SackB', 'SackC', 'CartonA', 'CartonB', 'CartonC', 'CrateBox', 'CrateLid']); G = {'set': 'DK_Goods'}; r = random.Random(7); rc = [BOX(x, 6, 0, .4, 12, 3.7) for x in (-5, 5)]; A, B_, C_ = g['CartonA'], g['CartonB'], g['CartonC']
    def fewer(o, ratio, n): q = dup(o, n); d = q.modifiers.new('d', 'DECIMATE'); d.ratio = ratio; d.use_collapse_triangulate = True; apply(q); return q
    lite = dup(g['Pallet'], 'lite'); drop(lite, np.array([p.normal.z < -.5 or (p.normal.z > .5 and p.center.z < .3) for p in lite.data.polygons])); g['Pallet'] = lite   # stands on a steel shelf: nobody sees it from below
    write('RackEmpty', {'Rack': (dup(O['Rack'], 'r0'), S)}, 'pallet rack 10.2 wide, 12 high. Shelves (upper side) y .55, 4.1, 7.8', rc + [BOX(0, y - .2, 0, 10, .5, 3.6) for y in (.55, 4.1, 7.8)], kind='metal')
    def pile(y, x, rows, items, sp): # boxes in rows on a pallet
        o = [(g['Pallet'], x, y, 0, 0)]; yy = y + .48
        for l in range(rows):
            h = 0
            for i, (it, hh, w) in enumerate(items): o.append((it, x + sp[i][0] + r.uniform(-.05, .05), yy, sp[i][1] + r.uniform(-.05, .05), r.uniform(-3, 3) + (180 if r.random() > .5 else 0))); h = max(h, hh)
            yy += h
        return o
    P1 = pile(.55, -2.6, 2, [(A, 1.35, 0)] * 4, [(-.95, -.75), (.95, -.75), (-.95, .75), (.95, .75)]); P2 = pile(4.1, 2.6, 2, [(B_, .95, 0)] * 2 + [(C_, 1.6, 0)], [(-.75, -.8), (-.75, .8), (1.2, .2)]); P3 = pile(4.1, -2.5, 1, [(C_, 1.6, 0)] * 3 + [(A, 1.35, 0)], [(-1.2, .5), (.1, -.7), (1.2, .7), (.0, .72)]); P4 = pile(7.8, .2, 1, [(A, 1.35, 0), (B_, .95, 0), (C_, 1.6, 0)], [(-.9, 0), (1.0, .7), (1.1, -.8)])
    P3 = pile(4.1, -2.5, 2, [(A, 1.35, 0)] * 3 + [(B_, .95, 0)], [(-.95, -.75), (.95, -.70), (-.95, .75), (1.0, .8)]); P4 = pile(7.8, -2.55, 2, [(B_, .95, 0)] * 2 + [(A, 1.35, 0)], [(-.75, -.8), (-.75, .8), (1.2, .2)]) + pile(7.8, 2.5, 2, [(C_, 1.6, 0)] * 3 + [(A, 1.35, 0)], [(-1.2, .5), (.1, -.7), (1.2, .7), (.0, .72)])
    b = together(None, P1 + P2 + P3 + P4, 'bx'); cull(b, [O['Rack']], n=100, res=800); write('RackBoxes', {'Rack': (dup(O['Rack'], 'r1'), S), 'Goods': (b, G)}, 'the right place below is empty: one can look through', rc + [BOX(0, y - .2, 0, 10, .5, 3.6) for y in (.55, 4.1, 7.8)] + [BOX(-2.6, 2.2, 0, 4.2, 3.3, 3.4), BOX(0, 5.8, 0, 9.4, 3.6, 3.4), BOX(0, 9.6, 0, 9.4, 3.6, 3.4)], tags=['cover'], kind='metal')
    Q1 = pile(.55, 2.55, 2, [(A, 1.35, 0)] * 4, [(-.95, -.75), (.95, -.75), (-.95, .75), (.95, .75)])
    b = together(None, P1 + Q1 + P2 + P3 + P4, 'bf'); cull(b, [O['Rack']], n=100, res=800); write('RackFull', {'Rack': (dup(O['Rack'], 'r3'), S), 'Goods': (b, G)}, 'every place is full: tall cover', [BOX(0, 6, 0, 10.2, 12, 3.6)], tags=['cover'], kind='metal')
    b = together(None, Q1 + P2 + P3, 'bl'); lw = lowrack(O['Rack']); cull(b, [lw], n=100, res=800); write('RackLow', {'Rack': (lw, S), 'Goods': (b, G)}, 'only two shelves, 8.3 high. The left place below is empty: one can look through', [BOX(x, 4.15, 0, .4, 8.3, 3.7) for x in (-5, 5)] + [BOX(0, .4, 0, 10, .5, 3.6), BOX(2.6, 2.2, 0, 4.1, 3.3, 3.4), BOX(0, 5.6, 0, 9.6, 4.1, 3.5)], tags=['cover'], kind='metal')
    low, top = [fewer(g['Sack' + c], .08, 'lo' + c) for c in 'ABC'], [fewer(g['Sack' + c], .16, 'to' + c) for c in 'ABC']
    def sacks(y, x, n): # layers of five, like on the big pallet. The upper layer is finer
        o = [(g['Pallet'], x, y, 0, 0)]
        for l in range(n):
            f = 1 if l % 2 else -1
            for a, z, t in ((-1.01, 1.0 * f, 0), (1.01, 1.0 * f, 0), (-1.34, -.67 * f, 90), (0, -.67 * f, 90), (1.34, -.67 * f, 90)): o.append(((top if l == n - 1 else low)[r.randrange(3)], x + a + r.uniform(-.04, .04), y + .475 + l * .462, z + r.uniform(-.04, .04), t + (180 if r.random() > .5 else 0) + r.uniform(-3, 3)))
        return o
    a = together(None, sacks(.55, 2.6, 5) + sacks(4.1, -2.5, 5) + sacks(4.1, 2.5, 4) + sacks(7.8, 2.4, 3) + sacks(7.8, -2.6, 2), 'sk'); cull(a, [O['Rack']], n=100, res=800)
    write('RackSacks', {'Rack': (dup(O['Rack'], 'r2'), S), 'Goods': (a, G)}, 'five pallets with salt sacks. The left place below is empty: one can look through', rc + [BOX(0, y - .2, 0, 10, .5, 3.6) for y in (.55, 4.1, 7.8)] + [BOX(2.6, 1.95, 0, 4.1, 2.8, 3.4), BOX(0, 5.5, 0, 9.4, 2.8, 3.4), BOX(0, 9.0, 0, 9.4, 2.4, 3.4)], tags=['cover'], kind='metal')


if __name__ == '__main__': fam.run(shape if BL else None, bake if BL else None, paint, write_ if BL else None)
