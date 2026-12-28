# Quay and ways: bollard with rope, tyre fender, mooring chain, slewing crane, pier, fishing boat, steel stairs, catwalks, fence with gate. Picture set DK_Quay (1024); wire = our old picture M1T_Wire
import os, sys, math, random
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import base
from base import np
from surf import *
import fam
BL = [m for m in sys.argv[1:] if m != 'paint'] or len(sys.argv) < 2
if BL: from kit import *


def bollard(S):
    S.box((0, .06, 0), (2.0, .12, 1.7), 'iron', skip='y', k=.9); [S.cyl((x, .17, z), .10, .12, 'iron', 'y', 6, k=.8, tag='nut') for x in (-.8, .8) for z in (-.62, .62)]; S.lathe((0, .10, 0), [(.72, 0), (.58, .14), (.50, .34), (.48, .86)], 'iron', 14); S.lathe((0, .96, 0), [(.48, 0), (.70, .14), (.86, .32), (.84, .50), (.62, .64), (.30, .70), (0, .71)], 'bolly', 14)


def rope(S):
    """three turns around the bollard and an end over the edge of the quay (+z)"""
    p = []; n = 40
    for i in range(n + 1): t = i / n; a = t * 3 * 2 * math.pi - math.pi / 2; r = .60 + .02 * math.sin(a * 3); p.append((r * math.cos(a), .42 + .42 * t + .02 * math.sin(a * 2), r * math.sin(a)))
    S.tube(p, .085, 'rope', 6, k=.9); S.tube([p[-1], (.45, .62, .70), (.62, .25, 1.4), (.72, .10, 2.3), (.78, .08, 3.1), (.80, -.10, 3.5), (.82, -1.1, 3.7), (.84, -3.0, 3.9)], .085, 'rope', 6, k=.9)
    S.tube([p[0], (.25, .34, -.75), (.55, .10, -1.05), (1.15, .07, -1.0), (1.45, .07, -.5), (1.1, .08, -.15), (.95, .10, -.55), (1.3, .08, -1.1)], .085, 'rope', 6, k=.9)


def fender(S):
    """hangs at the quay wall (z 0), hook at y 0"""
    S.lathe((0, -2.35, .52), [(.72, -.34), (1.10, -.40), (1.24, -.24), (1.24, .24), (1.10, .40), (.72, .34), (.66, .20), (.66, -.20), (.72, -.34)], 'tyreq', 18, 'z', k=1.0)
    for x in (-1, 1): S.box((x * .5, .0, .05), (.30, .42, .10), 'iron', skip='z', k=.8, tag='pl'); linkrow(S, (x * .50, -.05, .16), (x * .42, -1.35, .30), 5, .30, .042, k=.9)


def link(S, c, d, l, w, r, turn, k, tag, mat='chain'):
    """one link of a chain: oval ring"""
    d = Vector(d).normalized(); u = d.cross(Vector((0, 0, 1)) if abs(d.z) < .9 else Vector((1, 0, 0))).normalized(); u = Matrix.Rotation(math.radians(turn), 3, d) @ u; h = l / 2 - w / 2; o = []
    for a in (-90, -35, 35, 90): o.append(d * (h + w / 2 * math.cos(math.radians(a))) + u * (w / 2 * math.sin(math.radians(a))))
    for a in (90, 145, 215, 270): o.append(d * (-h + w / 2 * math.cos(math.radians(a))) + u * (w / 2 * math.sin(math.radians(a))))
    S.tube([Vector(c) + p for p in o], r, mat, 4, closed=True, k=k, tag=tag)


def linkrow(S, a, b, n, l, r, k=1.):
    a, b = Vector(a), Vector(b)
    for i in range(n): link(S, a.lerp(b, (i + .5) / n), b - a, (b - a).length / n + r * 2.2, l * .62, r, 90 * (i % 2) + 8, k, f'lk{l}{i % 2}')


def chain(S): linkrow(S, (0, 0, 0), (0, -6.0, 0), 13, .56, .062, k=1.0); S.lathe((0, .06, 0), [(.10, -.04), (.14, 0), (.10, .04)], 'chain', 8, 'x'); S.tube([(0, -6.0, 0), (0, -6.25, 0), (.20, -6.45, 0), (.24, -6.75, 0), (0, -6.92, 0), (-.24, -6.76, 0), (-.22, -6.55, 0)], [.07, .08, .10, .11, .11, .09, .05], 'chain', 6)


def cranebase(S):
    S.box((0, .5, 0), (4.4, 1.0, 4.4), 'conc', .12, skip='y', k=.9); S.lathe((0, 1.0, 0), [(1.25, 0), (1.25, .18), (.82, .22), (.72, 6.6), (1.10, 6.9), (1.15, 7.2)], 'crane', 14, k=.7); [S.box((math.cos(a) * 1.0, 1.55, math.sin(a) * 1.0), (.10, .8, .5), 'crane', rot=RY(90 - math.degrees(a)), k=.7, tag='rib') for a in [i * math.pi / 3 for i in range(6)]]
    for i in range(12): S.tube([(-.30, 1.7 + i * .52, .92), (.30, 1.7 + i * .52, .92)], .03, 'iron', 4, caps=False, k=.6, tag='rung')
    for x in (-.32, .32): S.box((x, 4.4, .90), (.06, 6.4, .10), 'iron', k=.6, tag='rs')


def cranejib(S):
    """turns about y at 0. Boom to -z, rises to y 17"""
    S.lathe((0, 8.2, 0), [(1.18, 0), (1.18, .30), (.95, .34)], 'crane', 14, k=.51); S.box((0, 8.75, .5), (2.3, .5, 4.2), 'crane', .04, k=.51); S.box((0, 10.0, 1.9), (2.0, 2.0, 1.5), 'crane', .08, k=.51); S.box((0, 9.5, 3.0), (2.4, 1.6, .9), 'iron', .06, k=.45)   # turntable, motor house, weight
    a, b = Vector((0, 9.2, -1.2)), Vector((0, 17.0, -12.6)); D = (b - a).normalized(); U = Vector((1, 0, 0)).cross(D); q = lambda t, x, y: a.lerp(b, t) + Vector((x, 0, 0)) + U * y; w = lambda t: .62 - .34 * t; h = lambda t: .30 + .50 * math.sin(math.pi * min(1, .12 + t * .88)) - .12 * t
    for x in (-1, 1):
        for y in (-1, 1): S.tube([q(t, x * w(t), y * h(t)) for t in (0, .45, 1)], 0, 'crane', flat=(.15, .15), k=.51)
    n = 9
    for i in range(n):
        t0, t1 = i / n, (i + 1) / n
        for x in (-1, 1): S.tube([q(t0, x * w(t0), -h(t0)), q(t1, x * w(t1), h(t1))] if i % 2 else [q(t0, x * w(t0), h(t0)), q(t1, x * w(t1), -h(t1))], 0, 'crane', flat=(.08, .08), caps=False, k=.45, tag='dia')
        for y in (-1, 1): S.tube([q(t1, -w(t1), y * h(t1)), q(t1, w(t1), y * h(t1))], 0, 'crane', flat=(.08, .08), caps=False, k=.45, tag='tra')
    S.lathe(q(1.0, 0, 0), [(0, -.12), (.46, -.10), (.38, 0), (.46, .10), (0, .12)], 'iron', 12, 'x', k=.51); [S.box((x, 12.2, .9), (.14, 5.2, .14), 'crane', rot=RX(-24), k=.45, tag='af') for x in (-.7, .7)]; S.box((0, 14.55, -.15), (1.6, .2, .2), 'crane', k=.45)
    for x in (-.35, .35): S.tube([(x, 14.55, -.15), q(.96, x * .6, .1)], .035, 'cable', 3, k=.32)
    S.tube([(0, 10.9, 1.6), q(1.0, 0, .46)], .03, 'cable', 3, k=.32); S.box((-1.35, 10.0, -.6), (.10, 2.4, 1.9), 'crane', k=.45) if 0 else None; S.box((1.75, 10.55, -.2), (1.5, 3.0, 2.2), 'cabin', .05, k=.58); S.box(q(.97, 0, -.55), (.5, .26, .4), 'iron', k=.45)


def cranehook(S): S.tube([(0, 0, 0), (0, -7.6, 0)], .035, 'cable', 4, caps=False, k=.5); S.box((0, -7.9, 0), (.34, .75, .55), 'crane', .05); S.lathe((0, -7.85, 0), [(0, -.22), (.30, -.20), (.30, .20), (0, .22)], 'iron', 10, 'x', k=.8); S.tube([(0, -8.25, 0), (0, -8.55, 0), (.22, -8.78, 0), (.26, -9.10, 0), (0, -9.32, 0), (-.28, -9.14, 0), (-.26, -8.92, 0)], [.08, .09, .11, .13, .13, .10, .05], 'iron', 6)


def pier(S):
    """10 x 10 of wooden pier, deck at y 0, boards along x"""
    r = random.Random(11); z = -5.0; i = 0
    while z < 4.95:
        w = min(r.uniform(.62, .80), 5.0 - z); S.box((r.uniform(-.10, .10), -.10 + r.uniform(-.015, .015), z + w / 2), (10 + r.uniform(-.25, .25), .20, w - .07), 'deckw', skip='y', k=1.0, rot=RY(r.uniform(-.35, .35)), tag=('b', i % 6)); z += w; i += 1
    for x in (-3.9, 0, 3.9): S.box((x, -.46, 0), (.46, .54, 10), 'beamw', skip='Yy', k=.55, tag='jo')
    for z_ in (-3.4, 3.4): S.box((0, -1.02, z_), (10, .58, .50), 'beamw', skip='y', k=.6, tag='cr')
    for x in (-3.9, 3.9):
        for z_ in (-3.4, 3.4): S.lathe((x + (.42 if x < 0 else -.42), -9, z_ + .0), [(.40, 0), (.42, 3.5), (.36, 6.2), (.38, 8.3), (.36, 9.6), (.0, 9.66)], 'pile', 9, k=.62, tag='pile'); S.box((x + (.42 if x < 0 else -.42), -1.0, z_), (.95, .16, .95), 'iron', k=.6, tag='st')
        S.tube([(x, -6.6, -3.3), (x, -1.5, 3.3)], 0, 'beamw', flat=(.18, .42), k=.45, tag='br')
    S.box((-4.75, .16, 0), (.34, .32, 9.6), 'beamw', k=.7); S.tube([(-4.7, .34, 2.0), (-4.7, .70, 2.0), (-4.7, .70, 2.5), (-4.7, .34, 2.5)], .06, 'iron', 5, k=.9)


def ladder(S): [S.box((x, -3.6, .16), (.16, 8.4, .22), 'beamw', k=.6, tag='sd') for x in (-.8, .8)]; [S.tube([(-.8, .2 - i * .95, .16), (.8, .2 - i * .95, .16)], .07, 'iron', 5, caps=False, k=.7, tag='rg') for i in range(9)]


def boat(S):
    """fishing boat for the distance: 19 long, bow to -z, waterline y 0"""
    st = [(-9.4, .10, 3.3, 1.9), (-8.2, .95, 3.0, .7), (-6.4, 1.95, 2.6, -.2), (-3.5, 2.75, 2.25, -.8), (0, 3.0, 2.05, -1.0), (4, 2.95, 2.05, -1.0), (7.4, 2.65, 2.2, -.8), (9.3, 2.35, 2.35, -.2)]
    prof_ = lambda w, t, b: [(-w, t), (-w * .97, t * .62), (-w * .86, .12), (-w * .60, b * .7), (0, b), (w * .60, b * .7), (w * .86, .12), (w * .97, t * .62), (w, t)]
    R = [[(x, y, z) for x, y in prof_(w, t, b)] for z, w, t, b in st]; S.loft(R, 'hull', closed=False, caps=(False, True), k=.39, smooth=True)
    d = [(-w * .96, t - .55, z) for z, w, t, b in st[1:]] + [(w * .96, t - .55, z) for z, w, t, b in st[:0:-1]]; n = len(st) - 1
    for i in range(n - 1): S.sheet([d[i], d[i + 1], d[2 * n - 2 - i], d[2 * n - 1 - i]], 'boatdeck', k=.24, look=(0, 1, 0))
    for sg in (1, -1): v = [(sg * w * k_, y, z) for z, w, t, b in st for k_, y in ((1.0, t), (.94, t), (.96, t - .56))]; f = [(3 * i + j, 3 * i + j + 1, 3 * i + j + 4, 3 * i + j + 3)[::-sg] for i in range(len(st) - 1) for j in range(2)]; S.add(v, f, 'rail_', True, [[(0, 0), (.3, 0), (.3, 2), (0, 2)]] * len(f), .4, ('bul', 0))
    S.box((0, 3.1, 3.7), (3.6, 3.5, 4.6), 'house', .10, skip='y', k=.42); S.box((0, 4.95, 3.55), (4.0, .22, 5.4), 'house', .05, k=.35); S.box((0, 3.75, 1.34), (3.2, 1.05, .06), 'boatwin', skip='zxXyY', k=.49) if 0 else S.sheet([(-1.6, 3.3, 1.39), (1.6, 3.3, 1.39), (1.6, 4.4, 1.39), (-1.6, 4.4, 1.39)], 'boatwin', k=.49, look=(0, 0, -1))
    S.tube([(0, 4.9, 4.6), (0, 11.4, 4.9)], [.16, .09], 'mastw', 6, k=.35); S.tube([(0, 5.6, 4.6), (0, 8.6, 9.2)], [.10, .07], 'mastw', 5, k=.35); S.tube([(0, 2.4, -4.6), (0, 8.8, -4.2)], [.15, .08], 'mastw', 6, k=.35); [S.tube([p, q], .025, 'cable', 3, k=.21) for p, q in (((0, 11.2, 4.9), (0, 3.4, -9.2)), ((0, 11.2, 4.9), (0, 8.5, 9.1)), ((0, 11.2, 4.9), (2.4, 2.2, 6.5)), ((0, 11.2, 4.9), (-2.4, 2.2, 6.5)), ((0, 8.7, -4.2), (0, 11.0, 4.9)))]
    S.lathe((0, 2.35, 7.3), [(0, -1.3), (.85, -1.28), (.85, -1.15), (.45, -1.1), (.45, 1.1), (.85, 1.15), (.85, 1.28), (0, 1.3)], 'net', 10, 'x', k=.35); S.box((-1.4, 2.1, -1.6), (1.6, 1.0, 1.3), 'net', .06, k=.32); S.box((1.2, 1.95, -2.4), (1.3, .7, 1.6), 'house', .05, k=.32)
    [S.lathe((sg * 2.98, 1.6, z), [(.25, -.10), (.42, -.12), (.42, .12), (.25, .10)], 'tyreq', 8, 'x', k=.28, tag='tf') for sg in (1, -1) for z in (-2.2, 1.4, 5.0)]


def boatlamps(S): S.lathe((0, 11.4, 4.9), [(.13, 0), (.13, .22), (0, .30)], 'lampw', 6); S.sheet([(-1.5, 3.4, 1.36), (-.1, 3.4, 1.36), (-.1, 4.3, 1.36), (-1.5, 4.3, 1.36)], 'lampw', look=(0, 0, -1))


def tread(S, y, z, w=4.5): S.box((0, y - .05, z), (w, .10, .80), 'grate', skip='xX', k=.85, tag='tr'); S.box((0, y - .03, z + .39), (w, .14, .05), 'edge', skip='xXy', k=.8, tag='no')


def railing(S, pts, posts, h=3.4, mid=1.75, tag='rl'):
    """handrail, middle rail and foot plate along points; posts = share of the way"""
    p = [Vector(q) for q in pts]; up = Vector((0, 1, 0)); S.tube([q + up * h for q in p], .075, 'tubey', 6, k=.75, tag=tag + 'a'); S.tube([q + up * mid for q in p], .05, 'tubey', 5, k=.7, tag=tag + 'b')
    for a, t in posts: q = p[a].lerp(p[a + 1], t); S.tube([q + up * -.25, q + up * h], .06, 'tubey', 5, caps=False, k=.7, tag=tag + 'p')


def stairs(S):
    """foot at z 0, climbs to -z: 10 up, 10.6 long, 4.8 wide"""
    n = 15
    for i in range(1, n): tread(S, i * 10 / n, -.35 - (i - .5) * 10.6 / n)
    for x in (-2.35, 2.35): S.prism([(.25, 0), (-.75, 0), (-10.95, 9.62), (-10.95, 10.0), (-10.4, 10.0), (.25, .45)], x - .07, x + .07, 'stringer', plane='zy', k=.7); railing(S, [(x, .35, -.1), (x, 10.0, -10.5)], [(0, t) for t in (.02, .34, .66, .98)], tag='st')
    S.box((0, 9.93, -10.62), (4.8, .14, .62), 'grate', k=.8)


def deck(S, l, w, hole=None):
    h = w / 2 - .15; g = [(-l / 2, -h), (l / 2, -h), (l / 2, h), (-l / 2, h)]; [S.sheet([(x, y, z) for x, z in g], 'grate', [(x, -z * sg) for x, z in g], k=.92, tag='dk', look=(0, sg, 0)) for y, sg in ((0, 1), (-.12, -1))]; S.rim(g, lambda x, z: (x, 0, z), lambda x, z: (x, -.12, z), 'stringer', look='out', k=.6)
    for z in (-1, 1): S.box((0, -.22, z * (w / 2 - .09)), (l, .56, .16), 'stringer', k=.7, tag='sb')
    for x in np.arange(-l / 2 + .4, l / 2, 2.3): S.box((float(x), -.26, 0), (.14, .28, w - .34), 'stringer', skip='zZY', k=.55, tag='cb')


def catwalk(two=True):
    def f(S): deck(S, 10, 4.6); [railing(S, [(-5, 0, z * 2.21), (5, 0, z * 2.21)], [(0, t) for t in (.01, .335, .665, .99)], tag='cw') for z in ((1, -1) if two else (1,))]
    return f


def corner(S): deck(S, 4.6, 4.6); railing(S, [(-2.3, 0, 2.21), (2.21, 0, 2.21), (2.21, 0, -2.3)], [(0, .02), (0, .52), (0, 1), (1, .5), (1, .98)], tag='co')
def bracket(S): S.box((0, -1.6, .10), (.34, 3.2, .20), 'stringer', skip='z', k=.7); S.box((0, -.62, 2.3), (.30, .30, 4.5), 'stringer', skip='z', k=.7); S.tube([(0, -3.0, .2), (0, -.72, 3.9)], 0, 'stringer', flat=(.22, .26), k=.7)


def fence(S, w=10, h=8.2, arm=True):
    for x in (-w / 2, w / 2): post(S, x, 0, h, arm)
    for y in (.45, 4.2, h - .15): S.tube([(-w / 2, y, 0), (w / 2, y, 0)], .055, 'zincq', 5, caps=False, k=.6, tag='fr')
    if arm: barbs(S, -w / 2, w / 2, h)


def post(S, x, z, h, arm=True): S.cyl((x, .08, z), .42, .16, 'conc', 'y', 9, caps='b', k=.7, tag='ft'); S.lathe((x, 0, z), [(.125, 0), (.125, h), (.0, h + .06)], 'zincq', 8, k=.7, tag='po'); (S.tube([(x, h, z), (x, h + 1.0, z + .72)], 0, 'zincq', flat=(.10, .06), k=.7, tag='arm') if arm else None)
def barbs(S, x0, x1, h):
    for i in range(3):
        t = .30 + .32 * i; n = 9; p = [(x0 + (x1 - x0) * q / n, h + 1.0 * t - .05 * math.sin(math.pi * q / n * 1), .72 * t) for q in range(n + 1)]; S.tube([p[0], p[4], p[-1]], .018, 'iron', 3, caps=False, k=.5, tag='bw')
        for q in range(1, n): x, y, z = p[q]; S.tube([(x - .05, y - .10, z - .04), (x + .05, y + .10, z + .04)], .014, 'iron', 3, caps=False, k=.5, tag='ba')


def leaf(S, sg):
    """gate leaf 6 wide from the hinge at 0 to -sg * 5.9"""
    x1 = -sg * 5.85; S.tube([(0, .30, 0), (0, 8.0, 0), (x1, 8.0, 0), (x1, .30, 0)], .085, 'zincq', 6, closed=True, k=.7); S.tube([(0, 4.1, 0), (x1, 4.1, 0)], .06, 'zincq', 5, caps=False, k=.6); S.tube([(0, .4, 0), (x1, 4.1, 0)], .05, 'zincq', 5, caps=False, k=.6); [S.box((-sg * .02 + sg * .10, y, 0), (.26, .22, .22), 'iron', k=.7, tag='hi') for y in (1.2, 7.0)]
    if sg > 0: S.box((x1 + .35, 4.1, .02), (.7, .40, .20), 'iron', k=.9); S.tube([(x1 + .6, .2, .12), (x1 + .6, 3.4, .12)], .045, 'iron', 5, k=.7); S.box((-3, 5.6, .09), (2.4, 1.5, .03), 'signq', skip='z', k=1.3); S.box((-3, 5.6, .07), (2.4, 1.5, .02), 'iron', skip='ZxXyY', k=.4)


UNITS = {'Bollard': bollard, 'Rope': rope, 'Fender': fender, 'Chain': chain, 'CraneBase': cranebase, 'CraneJib': cranejib, 'CraneHook': cranehook, 'Pier': pier, 'Ladder': ladder, 'Boat': boat, 'Stairs': stairs, 'Cat2': catwalk(True), 'Cat1': catwalk(False), 'CatC': corner, 'Bracket': bracket, 'Fence': fence, 'LeafL': lambda s: leaf(s, -1), 'LeafR': lambda s: leaf(s, 1)}


def wire(n, x0, x1, y0, y1, z=0.):
    """chain link: both sides, picture 6.4 x 7.8 studs, cut where the picture ends"""
    s = Shape(); x = x0
    while x < x1 - 1e-6:
        b = min(x + 6.4, x1); y = y0
        while y < y1 - 1e-6: t = min(y + 7.8, y1); [s.sheet([(x, y, z + .01 * k), (b, y, z + .01 * k), (b, t, z + .01 * k), (x, t, z + .01 * k)], 'wire', [((x_ - x) / 6.4, (y_ - y) / 7.8) for x_, y_ in ((x, y), (b, y), (b, t), (x, t))], look=(0, 0, k)) for k in (1, -1)]; y = t
        x = b
    o = s.obj(n); U = np.array([p for q in s.uv for p in q], np.float32); o.data.uv_layers['UVMap'].data.foreach_set('uv', (U * .999 + .0005).ravel()); return o


def shape():
    reset(); O = {}; ch = {}
    for n, f in UNITS.items(): s = Shape(); f(s); O[n] = s.obj(n, 42); ch[n] = dict(s.tags)
    s = Shape(); boatlamps(s); O['BoatLamps'] = s.obj('BoatLamps'); O['FenceWire'] = wire('FenceWire', -5, 5, .45, 8.05); O['WireL'] = wire('WireL', .05, 5.8, .35, 7.95); O['WireR'] = wire('WireR', -5.8, -.05, .35, 7.95)
    print({n: tris(o) for n, o in O.items()}); C2 = ch['Cat2']; fit = [(O[n], c, O['Cat2'], C2[t]) for n in ('Cat1', 'CatC') for t, c in ch[n].items() if t in C2]; fit = [f for f in fit if not isinstance(f[1], tuple)]
    pack([O[n] for n in UNITS], 1024, 3, fit=fit); save('quay')


def bake(): O = load('quay'); buffers('quay', [[O[n]] for n in UNITS], ground=False, wear=.085)


def paint():
    T = Set('quay'); en = lambda col, ch=.42, seed=1, **k: (lambda c: painted(c, col, .48, ch, 4.2, seed, .4, dust=k.get('dust', .4), run=.7, foot=k.get('foot', 0), grime=.6, shade=.6))
    def iron(c): return steel(c, (66, 60, 56), .55, .72, .35, .6, .3, seed=5)
    def bolly(c): s = painted(c, (178, 140, 50), .45, .48, 3, 3, .6, dust=.35, grime=.5); y = c.P[:, 1]; s.over(step(-np.abs(y - 1.12), -.14, -.05) * .8, (128, 126, 120), .28); return s
    def hull(c): s = painted(c, (44, 74, 84), .5, .42, 5, 4, .3, dust=0, grime=.6); y = c.P[:, 1]; s.over(step(-y, -.45, -.38), (112, 46, 36), .7); s.over(step(-np.abs(y - 1.95), -.10, -.06), (190, 184, 166), .6); s.over(step(-y, -.9, -.1) * .6 * step(c.fbm(1.2, 5, 5, .6), .35, .65), (62, 70, 52), .9); return s
    def pile(c): s = wood(c, 'wood_planks_grey', (96, 84, 70), .5, .9, .25, .4, .7, 0, 0, 7); y = c.P[:, 1]; s.over(step(-y, 3.2, 5.0) * step(c.fbm(2.2, 5, 5, .6), .30, .52), (52, 62, 42), .55, .02); s.over(step(-y, 5.0, 6.4) * step(fl.worley(c.P, 4.5, 3)[0] * -1, -.45, -.2) * .8, (156, 150, 136), .9, .03); return s
    def grate(c): u, v = c.L[:, 0] / c.T.k if 0 else c.L[:, 0], c.L[:, 1]; s = galv(c, (116, 122, 124), .5, .45, .4, 0, 0, 8); n = np.abs(c.N[:, 1]) > .6; a = step(np.abs(np.sin(c.P[:, 0] * 2 * np.pi / .30 / 2)), .25, .5); b = step(np.abs(np.sin(c.P[:, 2] * 2 * np.pi / .10 / 2)), .30, .6); h = np.minimum(a, b); s.over((1 - np.maximum(1 - a, 1 - b)) * 0 + h * n * .82, (18, 19, 20), .9); s.H -= .05 * h * n; return s
    T.paint({'iron': iron, 'bolly': bolly, 'rope': lambda c: ropy(c), 'tyreq': lambda c: tyreq(c), 'chain': lambda c: steel(c, (78, 70, 64), .5, .7, .5, .6, .2, seed=6), 'conc': lambda c: conc(c), 'crane': en((156, 112, 48), .50, 7), 'cabin': cabin, 'cable': lambda c: flat(c, (44, 44, 44), .5), 'deckw': lambda c: wood(c, 'wood_planks_grey', (138, 126, 110), .45, .95, .30, .6, .6, .45, 0, 3), 'beamw': lambda c: wood(c, 'weathered_planks', (108, 96, 82), .5, .95, .25, .5, .7, .30, 0, 4), 'pile': pile,
             'hull': hull, 'boatdeck': lambda c: wood(c, 'wood_planks', (120, 104, 80), .5, .9, .2, .3, .5, .1), 'rail_': en((186, 180, 162), .3, 9), 'house': en((184, 180, 164), .36, 10), 'boatwin': lambda c: Coat(c, (22, 28, 32), .1).clouds(.1, 2), 'mastw': lambda c: wood(c, 'wood_planks', (128, 104, 72), .6, .9), 'net': lambda c: cloth(c, (58, 92, 84), PH('hessian_230'), 1.0, .9, h=.05, fold=.08), 'grate': grate, 'edge': lambda c: painted(c, (170, 134, 48), .5, .55, 3, 6, .6, dust=.2), 'stringer': en((78, 84, 84), .46, 11), 'tubey': en((160, 126, 48), .46, 12), 'zincq': lambda c: galv(c, (128, 134, 136), .45, .34, .5, .2, 1.2, 9), 'signq': lambda c: painted(c, (188, 182, 164), .5, .42, 2.6, 13, .4, dust=.2)})
    T.stamp(text(['PRIVATE', 'QUAY'], 120, 'sans', align='mid'), (-3, 5.75, .10), (1, 0, 0), (0, 1, 0), 1.55, None, .1, (150, 34, 28), .9, .5, 0, 'LeafR', .24, 3); T.stamp(text('NO TRESPASSING', 80, 'sans'), (-3, 5.10, .10), (1, 0, 0), (0, 1, 0), 1.9, None, .1, (40, 40, 40), .9, .5, 0, 'LeafR', .24, 4)
    T.stamp(text('MAX 3 T', 120, 'sans'), (0, 10.1, 2.66), (1, 0, 0), (0, 1, 0), 1.4, None, .12, (40, 38, 34), .85, .6, 0, 'CraneJib', .26, 5); T.save('DK_Quay')


def ropy(c): s = Coat(c, (150, 136, 108), .93); u, v = c.L[:, 0], c.L[:, 1]; w = np.sin((u + v * 1.4) * 2 * np.pi / .16); s.H += .03 * np.abs(w); s.mul((.62 + .45 * np.abs(w))[:, None]); s.clouds(.12, 1.4); return s.over(step(c.fbm(1.2, 5, 4, .6), .5, .8) * .4, (92, 84, 66)).grime(.5, streak=0).dust(.25).shade(.6)


def tyreq(c): P = c.P - np.float32((0, -2.35, .52)) if c.T.objs[int(c.obj[0])] == 'Fender' else c.P; r = np.hypot(P[:, 0], P[:, 1]); a = np.arctan2(P[:, 1], P[:, 0]); s = rubber(c, (40, 40, 40), .86, .5, .3); m = np.maximum(step(-np.abs(np.abs(P[:, 2]) - .12), -.03, -.012), step(np.abs(np.sin(a * 22)), .84, .95) * step(np.abs(P[:, 2]), .1, .15)) * step(r, 1.17, 1.21); s.H -= .045 * m; s.mul(1 - .5 * m); s.over(step(c.fbm(1.5, 5, 5, .6), .48, .72) * .55, (72, 80, 60), .8); return s


def conc(c): s = Coat(c, (142, 138, 128), .86).photo(pic(ACG('Concrete034')), 4, .8, h=.01).clouds(.12, .6); s.over(step(c.fbm((.8, .3, .8), 5, 4, .6), .55, .78) * .4, (92, 84, 72)); return s.grime(.6, streak=.5).foot(.8, .7).dust(.4).shade(.55)


def cabin(c): s = painted(c, (156, 112, 48), .48, .42, 4, 8, .4, dust=.4); P, N = c.P, c.N; m = step(P[:, 1], 10.5, 10.52) * step(-P[:, 1], -11.72, -11.70); x = step(-np.abs(P[:, 2] + .2), -.90, -.88) * (np.abs(N[:, 0]) > .5) + step(-np.abs(P[:, 0] - 1.75), -.58, -.56) * (N[:, 2] < -.5); s.over(m * x, (20, 26, 30), .08); return s


def write_():
    O = load('quay'); S = {'set': 'DK_Quay'}; Wi = {'set': 'M1T_Wire', 'alpha': True}; X = lambda *a, **k: write(*a, **k)
    if 'M1T_Wire' not in base.load_list()['textures']: base.put_textures('M1T_Wire', {'C': 'registered', 'N': 'registered', 'R': 'registered'})
    X('Bollard', {'Bollard': (O['Bollard'], S)}, '', [BOX(0, .85, 0, 1.6, 1.7, 1.6)], tags=['cover'], kind='metal'); X('MooringRope', {'Rope': (O['Rope'], S)}, 'three turns for the Bollard at the same place, the end hangs over the edge of the quay at z 3.5', kind='cloth', pivot='middle of the bollard')
    X('TyreFender', {'Fender': (O['Fender'], S)}, 'hangs at the quay wall', [BOX(0, -2.35, .55, 2.5, 2.5, .8)], kind='rubber', pivot='hook plates, wall at z 0'); X('MooringChain', {'Chain': (O['Chain'], S)}, 'hangs down 6.9 with its hook', kind='metal', pivot='upper end')
    X('QuayCrane', {'Base': (O['CraneBase'], S), 'Jib': (O['CraneJib'], S), 'Hook': (moved(O['CraneHook'], 'hk', 0, 16.8, -12.75), S)}, 'Jib turns with Hook about y. Hook goes up and down. 17.5 high, reaches 12.8', [BOX(0, .5, 0, 4.4, 1, 4.4), BOX(0, 4.6, 0, 1.6, 7.2, 1.6), BOX(0, 9.8, .8, 3.6, 3, 4.4, part='Jib')], [{'mesh': 'Jib', 'at': [0, 8, 0], 'axis': [0, 1, 0], 'open': 40, 'max': 360, 'with': ['Hook']}, {'mesh': 'Hook', 'at': [0, 8, 0], 'axis': [0, 1, 0], 'open': 40, 'lift': [-1.5, 6]}], [{'name': 'Tip', 'at': [0, 16.2, -12.0], 'dir': [0, -1, 0], 'kind': 'spot', 'angle': 70, 'range': 40, 'color': [255, 226, 180]}], ['landmark'], 'metal')
    X('PierPiece', {'Pier': (O['Pier'], S)}, '10 x 10, put one behind the other along z. Water about y -4.5, piles go down to -9', [BOX(0, -.1, 0, 10, .2, 10)] + [BOX(x, -4.6, z, .8, 8.8, .8) for x in (-3.5, 3.5) for z in (-3.4, 3.4)], kind='wood', pivot='middle of the deck, upper side'); X('PierLadder', {'Ladder': (O['Ladder'], S)}, 'at the edge of the pier, wall at z 0', [BOX(0, -3.6, .2, 1.8, 8.4, .4)], kind='wood', pivot='upper end at deck height')
    X('FishingBoat', {'Boat': (O['Boat'], S), 'Lamps': (O['BoatLamps'], {'color': [255, 214, 150], 'material': 'Neon', 'glow': 3})}, 'only for the distance (20 to 30 pixels per stud). Waterline y 0, bow to -z', [BOX(0, 1, 0, 5.8, 3, 18)], lights=[{'name': 'Mast', 'at': [0, 11.6, 4.9], 'kind': 'point', 'range': 20, 'color': [255, 214, 150], 'mesh': 'Lamps'}], kind='wood', pivot='middle at the waterline')
    X('SteelStairs', {'Stairs': (O['Stairs'], S)}, 'foot at z 0, climbs to -z, 10 up and 10.95 long, 4.8 wide. Collider = slope (pitch) or a wedge', [BOX(0, 4.75, -5.45, 4.6, .3, 14.6, 0, pitch=43.3)] + [BOX(x, 6.8, -5.4, .2, 3.6, 14.6, 0, pitch=43.3) for x in (-2.35, 2.35)], kind='metal', pivot='middle of the lowest step, floor')
    F = [BOX(0, -.2, 0, 10, .5, 4.6)]; rl = lambda z, l=10: BOX(0, 1.7, z, l, 3.4, .15); X('Catwalk', {'Walk': (O['Cat2'], S)}, '10 long along x, 4.6 wide, rails on both sides. Joins SteelStairs (turn by 90)', F + [rl(2.21), rl(-2.21)], kind='metal', pivot='middle of the deck, upper side'); X('CatwalkOne', {'Walk': (O['Cat1'], S)}, 'rail only at +z: the other side lies at a wall or in front of a door', F + [rl(2.21)], kind='metal', pivot='middle of the deck, upper side')
    X('CatwalkCorner', {'Walk': (O['CatC'], S)}, '4.6 x 4.6, rails at +z and +x', [BOX(0, -.2, 0, 4.6, .5, 4.6), rl(2.21, 4.6), BOX(2.21, 1.7, 0, .15, 3.4, 4.6)], kind='metal', pivot='middle of the deck, upper side'); X('CatwalkBracket', {'Bracket': (O['Bracket'], S)}, 'carries a catwalk at the wall: upper edge at y -.47, 4.5 deep', kind='metal', pivot='wall at z 0, deck height')
    X('DockFence', {'Frame': (O['Fence'], S), 'Wire': (O['FenceWire'], Wi)}, '10 long, posts at both ends (leave one away where two meet is not needed, they cover each other). Barbed wire leans to +z = outside', [BOX(0, 4.6, 0, 10, 9.2, .3)], tags=['seethrough'], kind='wire')
    X('DockGate', {'LeafL': (moved(O['LeafL'], 'gl', -5.95), S), 'WireL': (moved(O['WireL'], 'gwl', -5.95), Wi), 'LeafR': (moved(O['LeafR'], 'gr', 5.95), S), 'WireR': (moved(O['WireR'], 'gwr', 5.95), Wi)}, 'two leaves, 11.9 between the posts of the fences beside it. Sign on the right leaf', [BOX(-2.98, 4.1, 0, 5.9, 8.2, .3, part='LeafL'), BOX(2.98, 4.1, 0, 5.9, 8.2, .3, part='LeafR')], [{'mesh': n, 'at': [x, 4, 0], 'axis': [0, 1, 0], 'open': a} for n, x, a in (('LeafL', -5.95, -95), ('WireL', -5.95, -95), ('LeafR', 5.95, 95), ('WireR', 5.95, 95))], tags=['seethrough'], kind='wire', poses={'shut': {}, 'open': {k: 1 for k in ('LeafL', 'WireL', 'LeafR', 'WireR')}, 'half': {'LeafR': .5, 'WireR': .5}})


if __name__ == '__main__': fam.run(shape if BL else None, bake if BL else None, paint, write_ if BL else None)
