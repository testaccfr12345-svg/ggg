# Parts of the salt hall: corrugated walls 10 x 10 (plain, window, door hole), sliding door, roller gate, truss, column, skylight, guard hut. Picture set DK_Hall (1024)
# The sheet is zinc, not paint: salt air made it white and brown from below. Inside one sees the bare back of it, the rails it hangs on and the bolts.
import os, sys, math
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import base
from base import np
from surf import *
import fam
BL = [m for m in sys.argv[1:] if m != 'paint'] or len(sys.argv) < 2
if BL: from kit import *
N, PI = 13, 10 / 13   # waves of one wall, their width
DP = .16


def prof(x):
    """depth of the trapeze sheet at x (0 outside, DP inside)"""
    t = (x / PI) % 1; return DP * (0 if t < .30 else (t - .30) / .14 if t < .44 else 1 if t < .74 else (1 - (t - .74) / .14) if t < .88 else 0)


XS = sorted({round(i * PI + q * PI, 5) for i in range(N) for q in (0, .30, .44, .74, .88)} | {10.})
XU = {}; _u = 0.
for a, b in zip([0] + XS, XS): _u += math.hypot(b - a, prof(b - 1e-6) - prof(a + 1e-6)) if b > a else 0; XU[b] = _u


def cladding(S, spans, z=0., inside=False, x0=-5., k=1.):
    """corrugated sheet as pieces [(x0, x1, y0, y1)] of one wall, x from 0 to 10. All pieces use the same picture place"""
    v = []; f = []; uv = []
    for a, b, y0, y1 in spans:
        xs = sorted({x for x in XS if a - 1e-6 <= x <= b + 1e-6} | {a, b}); u = [np.interp(x, [0] + XS, [0] + [XU[q] for q in XS]) for x in xs]; n0 = len(v); m = len(xs); dz = -.012 if inside else 0
        v += [(x0 + x, y0, z - prof(min(x, 9.99999)) + dz) for x in xs] + [(x0 + x, y1, z - prof(min(x, 9.99999)) + dz) for x in xs]
        for i in range(m - 1): q = (n0 + i, n0 + i + 1, n0 + m + i + 1, n0 + m + i); w = [(u[i], y0), (u[i + 1], y0), (u[i + 1], y1), (u[i], y1)]; f.append(q[::-1] if inside else q); uv.append(w[::-1] if inside else w)
    return S.add(v, f, 'zincin' if inside else 'zinc', False, uv, k, 'inside' if inside else 'sheet')


def girts(S, spans, ys=(.35, 3.6, 6.9, 9.6)):
    for y in ys:
        for a, b in spans: S.box(((a + b) / 2, y, -.34), (b - a, .34, .34), 'steel', skip='xXZ', k=.8, tag=('girt', round(b - a, 2)))


def wall(S): cladding(S, [(0, 10, 0, 10)]); cladding(S, [(0, 10, 0, 10)], inside=True); girts(S, [(-5, 5)])


WIN = (2.0, 8.0, 5.2, 8.4)   # window: x0 x1 y0 y1


def wallwin(S):
    a, b, c, d = WIN; sp = [(0, a, 0, 10), (b, 10, 0, 10), (a, b, 0, c), (a, b, d, 10)]; cladding(S, sp); cladding(S, sp, inside=True); girts(S, [(-5, 5)], (.35, 3.6, 9.6)); girts(S, [(-5, a - 5), (b - 5, 5)], (6.9,))
    x0, x1 = a - 5, b - 5
    for y in (c, d): S.box((0, y, -.14), (x1 - x0 + .24, .14, .46), 'frame', skip='', k=.9, tag='wf')
    for x in (x0, x1): S.box((x, (c + d) / 2, -.14), (.14, d - c, .46), 'frame', skip='yY', k=.9, tag='wv')
    for i in range(1, 4): S.box((x0 + i * (x1 - x0) / 4, (c + d) / 2, -.12), (.09, d - c - .1, .12), 'frame', skip='yY', k=.9, tag='wm')
    S.box((0, (c + d) / 2 + .25, -.12), (x1 - x0 - .1, .09, .12), 'frame', skip='xX', k=.9, tag='wh'); S.box((0, c - .10, .10), (x1 - x0 + .4, .05, .30), 'frame', skip='', rot=RX(12), k=.8)


DR = (2.6, 7.4, 0, 7.7)


def walldoor(S):
    a, b, c, d = DR; sp = [(0, a, 0, 10), (b, 10, 0, 10), (a, b, d, 10)]; cladding(S, sp); cladding(S, sp, inside=True); girts(S, [(-5, 5)], (9.6,)); girts(S, [(-5, a - 5), (b - 5, 5)], (.35, 3.6, 6.9))
    for x in (a - 5 + .07, b - 5 - .07): S.box((x, d / 2, -.16), (.16, d, .52), 'frame', skip='yY', k=.9, tag='dv')
    S.box((0, d, -.16), (b - a, .16, .52), 'frame', skip='xX', k=.9)


def slab(S, x0, x1, y0, y1, z0, z1, mat, k=1., tag='slab'):
    """door leaf: front and back use the same place of the picture"""
    w, h = x1 - x0, y1 - y0; p = lambda z: [(x0, y0, z), (x1, y0, z), (x1, y1, z), (x0, y1, z)]; S.sheet(p(z1), mat, [(0, 0), (w, 0), (w, h), (0, h)], k, tag, look=(0, 0, 1)); S.sheet(p(z0), mat, [(w, 0), (0, 0), (0, h), (w, h)], k, tag, look=(0, 0, -1))
    if z1 - z0 > .02: S.rim([(x0, y0), (x1, y0), (x1, y1), (x0, y1)], lambda a, b: (a, b, z0), lambda a, b: (a, b, z1), mat, look='out', k=k)


def sidedoor(S):
    """steel door of the hole in SteelWallDoor: 4.5 x 7.55, hinge at x -2.27"""
    slab(S, -2.23, 2.23, .03, 7.57, -.20, -.04, 'doorp')
    for sg, z in ((1, -.03), (-1, -.21)): S.box((1.92, 3.55, z), (.22, .70, .04), 'handle', skip='z' if sg > 0 else 'Z', k=1.2, tag='pl'); S.tube([(1.92, 3.62, z), (1.92, 3.62, z + sg * .16), (1.45, 3.62, z + sg * .16)], .035, 'handle', 5, k=1.2, tag='hd')
    S.box((0, .42, -.032), (4.2, .80, .02), 'handle', skip='z', k=.8); [S.cyl((-2.26, y, -.02), .05, .36, 'handle', 'y', 6, k=.8, tag='hg') for y in (1.0, 3.8, 6.7)]


def bigdoor(S):
    """leaf of the sliding door 10.6 x 10.6, hangs outside in front of the wall"""
    v = [(.3, 10.3 - 0, .35, 10.2)]; cladding(S, [(.3, 9.7, .30, 10.0)], z=.42, x0=-5.0); S.box((0, 5.3, .13), (10.4, 10.4, .02), 'steel', skip='xXyYZ', k=.35)
    for x in (-4.98, 4.98): S.box((x, 5.25, .28), (.62, 10.5, .34), 'frame', k=.8, tag='lv')
    for y in (.18, 10.35): S.box((0, y, .28), (9.4, .40, .34), 'frame', skip='xX', k=.8, tag='lh')
    S.tube([(-4.2, .4, .47), (4.2, 10.1, .47)], 0, 'frame', flat=(.30, .10), k=.7); S.tube([(4.05, 4.2, .46), (4.05, 4.2, .72), (4.05, 5.7, .72), (4.05, 5.7, .46)], .06, 'handle', 6); [S.box((x, 10.72, .28), (.5, .5, .10), 'handle', k=.8, tag='ro') for x in (-3.8, 3.8)]


def rail(S): S.box((0, 11.0, .30), (20, .12, .62), 'frame', skip='', k=.5); S.box((0, 10.82, .58), (20, .36, .07), 'frame', k=.5); S.box((0, 10.80, .28), (19.6, .14, .12), 'handle', k=.5); [S.box((x, 11.0, .05), (.34, .8, .12), 'handle', skip='z', k=.5, tag='rb') for x in (-9.2, -4.6, 0, 4.6, 9.2)]


def gateframe(S):
    """roller gate, hole 12 x 10: guides and the box above, wall at z -.6"""
    for x in (-1, 1): S.box((x * 6.18, 5.0, -.12), (.42, 10.0, .16), 'frame', skip='yY', k=.8, tag='g1'); S.box((x * 6.36, 5.0, .06), (.08, 10.0, .40), 'frame', skip='yY', k=.8, tag='g2'); S.box((x * 6.18, 5.0, .22), (.42, 10.0, .08), 'frame', skip='yY', k=.8, tag='g3')
    S.box((0, 10.75, .30), (13.0, 1.55, 1.7), 'gatebox', .05, k=.55); S.box((6.75, 10.75, .30), (.34, 1.2, 1.2), 'frame', k=.8); S.cyl((6.62, 10.5, 1.0), .26, .5, 'handle', 'x', 9, k=.8)
    S.box((6.95, 4.35, -.15), (.62, 1.0, .30), 'button', skip='z', k=1.6); [S.cyl((6.95, 4.35 + q, .03), .11, .10, 'btn' + str(i), 'z', 9, k=1.6) for i, q in enumerate((.26, 0, -.26))]; S.tube([(6.95, 4.85, -.15), (6.95, 10.2, -.15)], .05, 'handle', 5, caps=False, k=.6)


CU, CY, CH = 7, .14, 9.92 / 7   # the curtain is cut into 7 pieces that vanish one after the other inside of the box


def curtain(i):
    def f(S):
        y0, y1 = CY + i * CH, CY + (i + 1) * CH; slab(S, -6.1, 6.1, y0, y1, .045, .055, 'slats', .80, 'cu')
        if i == 0: S.box((0, .12, .05), (12.2, .24, .16), 'frame', skip='xX', k=.7); [S.box((x, .40, .14), (.5, .16, .10), 'handle', k=.8, tag='gr') for x in (-2.4, 2.4)]
    return f


def truss(S):
    """span 20, foot of the lower beam at y 0"""
    for y, h in ((.14, .28), (3.2, .28)): [S.box((0, y, z), (20, h, .10), 'steel2', skip='xX', k=.44, tag=('ch', y, z)) for z in (-.12, .12)]
    n = 8; w = 19.34 / n
    for i in range(n + 1): S.box((-9.67 + i * w, 1.67, 0), (.16, 2.9, .13), 'steel2', skip='yY', k=.46, tag='st')
    for i in range(n): a, b = (-9.67 + i * w, .2), (-9.67 + (i + 1) * w, 3.15); (a, b) = (a, b) if i < n / 2 else ((a[0], 3.15), (b[0], .2)); S.tube([(a[0], a[1], 0), (b[0], b[1], 0)], 0, 'steel2', flat=(.12, .16), caps=False, k=.46, tag='dg')
    for i in range(n + 1): S.box((-9.67 + i * w, .22, 0), (.62, .56, .16), 'steel2', k=.46, tag='gu')


def column(S): S.box((0, 7, 0), (.14, 14, .92), 'steel2', skip='yYzZ', k=.62, tag='w'); [S.box((0, 7, z), (.95, 14, .12), 'steel2', skip='yY', k=.62, tag='f') for z in (-.44, .44)]; S.box((0, .07, 0), (1.7, .14, 1.7), 'steel2', skip='y', k=.62); [S.cyl((x, .20, z), .08, .14, 'handle', 'y', 6, k=.62, tag='bo') for x in (-.62, .62) for z in (-.62, .62)]; S.box((0, 1.6, .51), (.97, 2.6, .02), 'hazard', skip='zyY', k=.8, tag='hz'); S.box((0, 1.6, -.51), (.97, 2.6, .02), 'hazard', skip='ZyY', k=.8, tag='hz')


def skylight(S):
    """8 x 5, sits on the roof, slightly raised to one side. foot y 0"""
    for x in (-4.0, 4.0): S.prism([(-2.5, 0), (2.5, 0), (2.5, .55), (-2.5, .95)], x - .07, x + .07, 'frame', plane='zy', k=.5)
    S.box((0, .275, 2.5), (8, .55, .14), 'frame', skip='xX', k=.5); S.box((0, .475, -2.5), (8, .95, .14), 'frame', skip='xX', k=.5); a = math.degrees(math.atan2(.4, 5))
    for i in range(1, 4): S.box((-4 + i * 2, .78, 0), (.10, .12, 5.0), 'frame', rot=RX(a), k=.5, tag='sb')
    S.box((0, .78, 0), (8, .10, .10), 'frame', rot=RX(a), k=.5)


def hut(S):
    """guard hut 6.4 x 5.6, 8.2 high, door hole at +x, windows on three sides, floor y .3. Front +z"""
    w, d, y0, y1 = 3.2, 2.8, .30, 7.5; S.box((0, .15, 0), (6.5, .30, 5.7), 'steel2', skip='y', k=.45); S.box((0, 7.72, .15), (7.4, .34, 6.7), 'roofh', skip='', k=.40)
    def side(p0, p1, holes): # wall from p0 to p1 (x, z) with holes [(a, b, y0, y1)] along it, both sides
        A, B = Vector((p0[0], 0, p0[1])), Vector((p1[0], 0, p1[1])); L = (B - A).length; D = (B - A) / L; O = D.cross(Vector((0, 1, 0))); fn = lambda a, y: tuple(A + D * a + Vector((0, y, 0))); S.panel([(0, y0), (L, y0), (L, y1), (0, y1)], fn, 'panel', -O, [[(a, c), (b, c), (b, e), (a, e)] for a, b, c, e in holes], smooth=False, k=.72); S.panel([(0, y0), (L, y0), (L, y1), (0, y1)], fn, 'panelin', O, [[(a, c), (b, c), (b, e), (a, e)] for a, b, c, e in holes], inside=-.16, smooth=False, k=.40)
        for a, b, c, e in holes: S.rim([(a, c), (b, c), (b, e), (a, e)], lambda a, y: tuple(Vector(fn(a, y)) - O * .05), lambda a, y: tuple(Vector(fn(a, y)) + O * .20), 'frame', k=.6)
    side((-w, d), (w, d), [(.5, 5.9, 3.55, 6.5)]); side((w, -d), (-w, -d), [(1.6, 4.8, 3.9, 6.3)]); side((-w, -d), (-w, d), [(.6, 5.0, 3.55, 6.5)]); side((w, d), (w, -d), [(.55, 5.05, .32, 7.2)])
    S.sheet([(-3.1, .31, -2.7), (3.1, .31, -2.7), (3.1, .31, 2.7), (-3.1, .31, 2.7)], 'floorh', k=.42, look=(0, 1, 0)); S.sheet([(-3.1, 7.45, -2.7), (3.1, 7.45, -2.7), (3.1, 7.45, 2.7), (-3.1, 7.45, 2.7)], 'panelin', k=.34, look=(0, -1, 0)); S.box((-.1, 3.25, 2.0), (5.9, .12, 1.35), 'shelfh', k=.75); [S.box((x, 2.9, 2.2), (.08, .6, .9), 'steel2', k=.6, tag='kn') for x in (-2.4, 2.4)]
    for x in (-w, w): [S.box((x, 3.9, z), (.20, 7.2, .20), 'frame', skip='yY', k=.6, tag='cor') for z in (-d, d)]


def hutdoor(S):
    """hinge at x 3.2, z -2.25, opens outwards"""
    D = Shape(); slab(D, -2.21, 2.21, .34, 7.14, -.06, .06, 'panel', .72); slab(D, -1.35, 1.35, 4.15, 6.45, -.075, .075, 'glassh', .55, 'gl'); D.rim([(-1.35, 4.15), (1.35, 4.15), (1.35, 6.45), (-1.35, 6.45)], lambda a, b: (a, b, .06), lambda a, b: (a, b, .075), 'frame', look='out', k=.6) if 0 else None
    [D.box((-1.85, 3.6, s * .10), (.5, .16, .05), 'handle', k=1.0, tag='hh') for s in (1, -1)]; S.join(D, (3.16, 0, 0), RY(90))


UNITS = {'Wall': wall, 'WallWin': wallwin, 'WallDoor': walldoor, 'SideDoor': sidedoor, 'Leaf': bigdoor, 'Rail': rail, 'Gate': gateframe, **{f'Curtain{i + 1}': curtain(i) for i in range(CU)}, 'Truss': truss, 'Column': column, 'Sky': skylight, 'Hut': hut, 'HutDoor': hutdoor}


def panes(S, x0, x1, y0, y1, nx, z, look=(1, -1), fn=None):
    for i in range(nx): a, b = x0 + (x1 - x0) * i / nx, x0 + (x1 - x0) * (i + 1) / nx; [S.sheet([fn(a, y0, k), fn(b, y0, k), fn(b, y1, k), fn(a, y1, k)] if fn else [(a, y0, z + .01 * k), (b, y0, z + .01 * k), (b, y1, z + .01 * k), (a, y1, z + .01 * k)], 'glass', look=(0, 0, k) if not fn else (0, k, 0)) for k in look]


def shape():
    reset(); O = {}; ch = {}
    for n, f in UNITS.items(): s = Shape(); f(s); O[n] = s.obj(n); ch[n] = dict(s.tags)
    s = Shape(); a, b, c, d = WIN; panes(s, a - 5, b - 5, c, d, 4, -.12); O['WinGlass'] = s.obj('WinGlass'); s = Shape(); fn = lambda x, z, k: (x, .75 + (2.5 - z) * .08 - .20 + .01 * k, z); panes(s, -3.93, 3.93, -2.43, 2.43, 4, 0, fn=fn); O['SkyGlass'] = s.obj('SkyGlass')
    s = Shape()
    for x0, x1, y0, y1, at in ((-2.7, 2.7, 3.55, 6.5, 'F'), (-1.6, 1.6, 3.9, 6.3, 'B')): z = 2.72 if at == 'F' else -2.72; [s.sheet([(x0, y0, z + .01 * k), (x1, y0, z + .01 * k), (x1, y1, z + .01 * k), (x0, y1, z + .01 * k)], 'glass', look=(0, 0, k)) for k in (1, -1)]
    [s.sheet([(-3.12 + .01 * k, 3.55, -2.2), (-3.12 + .01 * k, 3.55, 2.2), (-3.12 + .01 * k, 6.5, 2.2), (-3.12 + .01 * k, 6.5, -2.2)], 'glass', look=(k, 0, 0)) for k in (1, -1)]; O['HutGlass'] = s.obj('HutGlass')
    s = Shape(); s.box((0, 7.38, 0), (.7, .12, 2.2), 'lamp', skip='Y'); O['HutLamp'] = s.obj('HutLamp'); print({n: tris(o) for n, o in O.items()})
    W_ = O['Wall']; fit = [(O[n], ch[n][t], W_, ch['Wall'][t]) for n in ('WallWin', 'WallDoor', 'Leaf') for t in ('sheet', 'inside') if t in ch[n]] + [(O[n], c_, W_, ch['Wall'][t]) for n in ('WallWin', 'WallDoor') for t, c_ in ch[n].items() if t in ch['Wall'] and t not in ('sheet', 'inside')]; fit.append((W_, ch['Wall']['inside'], W_, ch['Wall']['sheet'])); fit = [f for f in fit if not (f[1] == ch.get(f[0].name, {}).get('inside') and f[0].name != 'Wall')] + [(O[n], ch[n]['inside'], W_, ch['Wall']['sheet']) for n in ('WallWin', 'WallDoor')]
    pack([O[n] for n in UNITS], 1024, 3, fit=fit); save('hall')


def bake(): O = load('hall'); buffers('hall', [[O[n]] for n in ('Wall', 'WallWin', 'WallDoor', 'SideDoor', 'Leaf', 'Rail', 'Gate', 'Truss', 'Column', 'Sky')] + [[O[f'Curtain{i + 1}'] for i in range(CU)], [O['Hut']], [O['HutDoor']]], wear=.09)


def paint():
    T = Set('hall')
    def zinc(c):
        s = galv(c, (138, 144, 146), .44, .10, .4, 0, 0, 3, .6, .6); y = c.P[:, 1]; s.H += .03 * (c.fbm((.6, .25, .6), 2, 5) - .5); s.over(step(c.fbm((.9, .10, .9), 4, 6), .50, .74) * .35, (170, 172, 168), .7)
        v = c.fbm((1.4, .22, 1.4), 5, 8, .6) + .34 * step(-y, -4.2, -.2) + .10 * step(y, 9.0, 10); m = step(v, .72, .92); s.over(m * .92, s.rustcol(2, .95), .84); s.H += .006 * m * (c.fbm(9, 3, 4) - .5); s.over(step(v, .60, .76) * .35 * (1 - m), s.rustcol(3, .8), .7); s.foot(1.5, .9, SALT, 5); return s.scratch(.25, (170, 172, 172), 5, 4).shade(.5)
    en = lambda col, ch=.4, seed=1, **k: (lambda c: painted(c, col, .45, ch, 4.6, seed, .4, dust=.35, run=.6, foot=k.get('foot', 0), grime=.6))
    T.paint({'zinc': zinc, 'zincin': zinc, 'steel': lambda c: steel(c, (96, 100, 102), .45, .5, .2, .6, .5, seed=4), 'frame': en((52, 74, 78), .42, 3, foot=1.4), 'doorp': en((58, 82, 84), .34, 5, foot=1.6), 'handle': lambda c: steel(c, (124, 126, 126), .36, .45, .5, .5, .2), 'gatebox': en((120, 122, 116), .40, 6), 'button': en((176, 150, 56), .36, 7), 'btn0': lambda c: plastic(c, (46, 110, 62), .4), 'btn1': lambda c: plastic(c, (150, 34, 26), .4), 'btn2': lambda c: plastic(c, (40, 42, 44), .4), 'slats': slats, 'steel2': lambda c: painted(c, (86, 80, 74), .6, .50, 4, 8, .2, dust=.6, run=.4, foot=1.5), 'hazard': hazard_, 'roofh': en((92, 96, 94), .45, 9), 'panel': en((150, 150, 136), .30, 10, foot=1.8), 'panelin': lambda c: flat(c, (150, 146, 130), .7, .7, 0), 'floorh': lambda c: rubber(c, (56, 54, 50), .85, .6), 'shelfh': lambda c: wood(c, 'wood_planks', (120, 98, 72), keep=.9, salt=.1), 'glassh': lambda c: Coat(c, (26, 32, 36), .08).clouds(.1, 2).spots(.5, (120, 116, 106)).grime(.8, (90, 86, 76)).shade(.3)})
    T.put(painted(T.on('frame', obj='Sky'), (52, 74, 78), .45, .42, 4.6, 3, .4, dust=.12, run=.6, grime=.7)); T.put(painted(T.on('steel2', obj='Truss'), (86, 80, 74), .6, .50, 4, 8, .2, dust=.25, run=.4))   # these two hang high up: no salt climbs up on them
    pts = [(-5 + (i + .15) * PI, y, 0) for i in range(N) for y in (.35, 3.6, 6.9, 9.6)]; T.bumps(pts, .05, .03, .5, (112, 104, 96), 'Wall', .5, .7)
    for y in (4.98,): T.groove([(-5, y, 0), (5, y, 0)], .025, .015, .4, only='Wall')   # two sheets over each other
    for s, z in ((1, -.04), (-1, -.20)): [T.groove([(-1.7, a, z), (1.7, a, z), (1.7, b, z), (-1.7, b, z)], .05, .03, .35, True, 'SideDoor') for a, b in ((1.1, 3.4), (4.2, 7.1))]
    T.stamp(text(['NO ENTRY', 'STAFF ONLY'], 90, 'sans', align='mid'), (0, 5.7, -.04), (1, 0, 0), (0, 1, 0), 2.1, None, .06, (206, 200, 180), .85, .6, .001, 'SideDoor', .28, 3); T.stamp(text('2', 400, 'sans', stencil=True), (-2.6, 7.2, .42), (1, 0, 0), (0, 1, 0), 1.9, None, .3, (206, 204, 192), .85, .6, 0, 'Leaf', .30, 4) if 0 else None
    T.stamp(text('KEEP CLEAR', 160, 'sans', track=10), (0, 6.6, .08), (1, 0, 0), (0, 1, 0), 6.2, None, .06, (166, 134, 52), .85, .6, 0, [f'Curtain{i + 1}' for i in range(CU)], .36, 6); T.save('DK_Hall')


def slats(c):
    s = Coat(c, (126, 130, 128), .46).clouds(.10, .5, 2); y = c.P[:, 1]; t = ((y - CY) / (CH / 4)) % 1; s.H += .07 * np.sin(np.pi * np.clip(t * 1.12, 0, 1)); s.mul((.55 + .45 * step(np.minimum(t, 1 - t), .02, .12))[:, None]); d = c.fbm((.45, .45, .45), 3, 7); s.H += .16 * (d - .5); s.scratch(.5, (160, 162, 160), 5, 3); s.chips(.32 + .25 * step(-y, -1.6, -.2), 3, 4.6, 0, 'rust', .7, runs=(.2, .5, .9, 1.4)); s.over(step(-np.abs(np.hypot(c.P[:, 0] - 3.6, y - 2.2)), -1.3, -.3) * .25, (60, 58, 54)); s.grime(.5, streak=.6).foot(1.2, .8); return s.shade(.5)


def hazard_(c): k = step(np.abs(((c.P[:, 1] + c.P[:, 0]) / .8) % 1 - .5), .24, .26)[:, None]; s = painted(c, (172, 138, 46), .5, .55, 3.6, 4, .5, dust=0, foot=1.4); s.C += (lin((36, 34, 32)) - s.C) * k * .9 * (1 - s.chip[:, None] if hasattr(s, 'chip') else 1); return s


def write_():
    O = load('hall'); S = {'set': 'DK_Hall'}; G = {'color': [120, 136, 138], 'material': 'Glass', 'transparency': .62, 'rough': .12}; w = lambda *a, **k: write(*a, pivot=k.pop('pivot', 'middle of the foot, outside at z 0'), **k)
    w('SteelWall', {'Wall': (O['Wall'], S)}, 'x -5..5, seamless beside another one. Outside +z, rails inside up to z -.51', [BOX(0, 5, -.22, 10, 10, .5)], tags=['wall'], kind='metal'); a, b, c, d = WIN
    w('SteelWallWin', {'Wall': (O['WallWin'], S), 'Glass': (O['WinGlass'], G)}, 'window x -3..3, y 5.2..8.4', [BOX(0, 2.6, -.22, 10, 5.2, .5), BOX(0, 9.2, -.22, 10, 1.6, .5), BOX(-4, 6.8, -.22, 2, 3.2, .5), BOX(4, 6.8, -.22, 2, 3.2, .5), BOX(0, 6.8, -.12, 6, 3.2, .1, part='Glass')], tags=['wall'], kind='metal', attrs={'Breakable': 'Glass'})
    w('SteelWallDoor', {'Wall': (O['WallDoor'], S), 'Door': (O['SideDoor'], S)}, 'door 4.5 x 7.55 in it. Hinge left, opens to the outside', [BOX(-3.7, 5, -.22, 2.6, 10, .5), BOX(3.7, 5, -.22, 2.6, 10, .5), BOX(0, 8.85, -.22, 4.8, 2.3, .5), BOX(0, 3.8, -.12, 4.5, 7.6, .2, part='Door')], [{'mesh': 'Door', 'at': [-2.26, 3.8, -.02], 'axis': [0, 1, 0], 'open': -100}], tags=['wall'], kind='metal', poses={'shut': {}, 'open': {'Door': 1}})
    w('SlideDoor', {'Rail': (O['Rail'], S), 'Leaf': (O['Leaf'], S)}, 'hangs outside in front of a hole up to 10 x 10.3. The leaf covers x -5.3..5.3 when shut, slides 9.6 to +x; put the model so that the rail (20 long, middle x 0) lies between', [BOX(0, 5.3, .28, 10.6, 10.6, .4, part='Leaf')], [{'mesh': 'Leaf', 'slide': True, 'axis': [1, 0, 0], 'open': 4.7, 'note': 'Leaf stands in the middle of the rail; -4.7 = shut at the left, +4.7 = open at the right'}], kind='metal', poses={'middle': {}, 'right': {'Leaf': 1}}, pivot='middle of the rail, floor, wall at z 0')
    w('RollerGate', {'Frame': (O['Gate'], S), **{f'Curtain{i + 1}': (O[f'Curtain{i + 1}'], S) for i in range(CU)}}, 'hole 12 x 10. The curtain is 7 pieces (1 = lowest) that all go up together by 9.6. Hide a piece when its middle gets over y 10.8 (hinge.hide): then it is inside of the box. Push buttons at (6.95, 4.35, .05): green up, red stop, black down', [BOX(0, 5, .05, 12.4, 10, .2, part='Curtain'), BOX(0, 10.75, .3, 13, 1.55, 1.7), BOX(-6.2, 5, 0, .5, 10, .5), BOX(6.2, 5, 0, .5, 10, .5)], [{'mesh': f'Curtain{i + 1}', 'slide': True, 'axis': [0, 1, 0], 'open': 9.6, 'hide': 10.8, **({'with': [f'Curtain{j + 1}' for j in range(1, CU)]} if i == 0 else {})} for i in range(CU)], kind='metal', pivot='middle of the foot, wall at z -.2', poses={'shut': {}, 'half': {f'Curtain{i + 1}': .45 for i in range(CU)}})
    write('RoofTruss', {'Truss': (O['Truss'], S)}, 'span 20, beams on both sides fit to the next one', [BOX(0, 1.7, 0, 20, 3.4, .4)], kind='metal', pivot='middle, lower edge'); write('SteelColumn', {'Column': (O['Column'], S)}, '14 high, hazard stripes up to y 2.9', [BOX(0, 7, 0, .96, 14, 1.0)], tags=['cover'], kind='metal')
    write('HallSkylight', {'Frame': (O['Sky'], S), 'Glass': (O['SkyGlass'], G)}, 'hole in the roof 7.8 x 4.8. Moonlight falls through', [BOX(0, .5, 0, 8.2, 1, 5.2)], kind='glass', tags=['breakable'], attrs={'Breakable': 'Glass'}, lights=[{'name': 'Moon', 'at': [0, .6, 0], 'dir': [0, -1, 0], 'kind': 'spot', 'angle': 50, 'range': 40, 'color': [170, 190, 230]}])
    C = [BOX(0, .15, 0, 6.5, .3, 5.7), BOX(0, 7.7, .15, 7.4, .4, 6.7), BOX(0, 1.95, 2.72, 6.4, 3.3, .2), BOX(0, 7, 2.72, 6.4, 1, .2), BOX(0, 5, 2.72, 5.4, 3, .1, part='Glass'), BOX(0, 2.1, -2.72, 6.4, 3.6, .2), BOX(0, 6.9, -2.72, 6.4, 1.2, .2), BOX(-3.12, 1.95, 0, .2, 3.3, 5.6), BOX(-3.12, 7, 0, .2, 1, 5.6), BOX(3.12, 3.8, 2.55, .2, 7, .5), BOX(3.12, 3.8, -2.55, .2, 7, .5), BOX(3.16, 3.74, 0, .15, 6.8, 4.4, part='Door'), BOX(-.1, 3.2, 2, 5.9, .2, 1.35)]
    write('GuardHut', {'Hut': (O['Hut'], S), 'Door': (O['HutDoor'], S), 'Glass': (O['HutGlass'], G), 'Lamp': (O['HutLamp'], {'color': [255, 236, 200], 'material': 'Neon', 'glow': 3})}, 'front +z, door at +x (4.4 x 6.8), counter inside at y 3.3, floor y .3', C, [{'mesh': 'Door', 'at': [3.2, 3.74, -2.21], 'axis': [0, 1, 0], 'open': 100}], [{'name': 'Lamp', 'at': [0, 7.2, 0], 'dir': [0, -1, 0], 'kind': 'point', 'range': 18, 'color': [255, 232, 190], 'mesh': 'Lamp'}], ['cover'], 'metal', poses={'shut': {}, 'open': {'Door': 1}})


if __name__ == '__main__': fam.run(shape if BL else None, bake if BL else None, paint, write_ if BL else None)
