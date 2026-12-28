# Small things of the film: wrench, brass nut, chain, torch, paper bag, can, rag, envelope, sockets, keys, the hand with the ring, main switch, calendar, newspaper, tyres, steel cabinet, tool board, the old wires.
# bits.py shape bake paint write [small]: small = only the set FilmBits, tool board and tyres stay as they are
# Picture sets FilmBits (small things and papers, 1024) and FilmWall (tool board, cabinet, tyres, wires, 1024)
import os, sys, random
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import base
from base import np
from surf import *
import fam
SMALL = 'small' in sys.argv; sys.argv = [a for a in sys.argv if a != 'small']
BL = [m for m in sys.argv[1:] if m != 'paint'] or len(sys.argv) < 2
if BL: from kit import *
import math
from PIL import Image, ImageDraw, ImageFont
TAU = 2 * math.pi


def hexa(r, n=6, a0=0): return [(r * math.cos(a0 + TAU * i / n), r * math.sin(a0 + TAU * i / n)) for i in range(n)]
def ringprism(s, outer, inner, z0, z1, mat, k=1.0, tag=None): # flat ring: outer and inner outline with the same number of points
    n = len(outer); O0, O1, I0, I1 = ([(x, y, z) for x, y in q] for q, z in ((outer, z0), (outer, z1), (inner, z0), (inner, z1))); w = [0]; h = z1 - z0; J = [(i, (i + 1) % n) for i in range(n)]; t = lambda x: None if tag is None else (tag, x)
    for i, j in J: w.append(w[-1] + math.dist(outer[i], outer[j]))
    s.add(O0 + O1, [(i, j, n + j, n + i) for i, j in J], mat, False, [[(w[i], 0), (w[i + 1], 0), (w[i + 1], h), (w[i], h)] for i, _ in J], k, t(0)); s.add(I0 + I1, [(j, i, n + i, n + j) for i, j in J], mat, False, [[(w[i + 1], 0), (w[i], 0), (w[i], h), (w[i + 1], h)] for i, _ in J], k * .7, t(1))
    s.add(O1 + I1, [(i, j, n + j, n + i) for i, j in J], mat, False, [[outer[i], outer[j], inner[j], inner[i]] for i, j in J], k, t(2)); s.add(O0 + I0, [(j, i, n + i, n + j) for i, j in J], mat, False, [[outer[j], outer[i], inner[i], inner[j]] for i, j in J], k, t(3)); return s


def wrench(): # jaws at 0, handle along +z, flat side up
    s = Shape(); o = [(.050, .02), (.050, -.13), (.095, -.17), (.150, -.12), (.165, .0), (.135, .12), (.075, .20), (.055, .34), (.055, 1.42), (-.055, 1.42), (-.055, .34), (-.075, .20), (-.135, .12), (-.165, .0), (-.150, -.12), (-.095, -.17), (-.050, -.13), (-.050, .02), (0, .05)]
    s.prism(o, -.035, .035, 'tool', plane='xz', smooth=False); s.prism([(-.026, .42), (.026, .42), (.026, 1.34), (-.026, 1.34)], .035, .040, 'tooldark', plane='xz')
    r = Shape(); ringprism(r, hexa(.155, 12), hexa(.088, 12, .26), -.045, .045, 'tool'); s.join(r, (0, 0, 1.54), RX(90)); return s


def nut(): s = Shape(); return ringprism(s, hexa(.150), hexa(.070, 6, 0), -.052, .052, 'brass', 1.5, 'nut')


def link(L=.084, W=.052, r=.0085, n=6, m=5): # one link along y
    s = Shape(); a, b = L / 2 - W / 2, W / 2 - r; p = [(b * math.cos(t), a + b * math.sin(t), 0) for t in np.linspace(0, math.pi, n)] + [(b * math.cos(t), -a + b * math.sin(t), 0) for t in np.linspace(math.pi, TAU, n)]; return s.tube(p, r, 'steelchain', m, closed=True, tag='link', k=1.4)
def strand(n=22, pitch=.0635): # hangs from the nut (0) upwards
    s = Shape(); l = link()
    for i in range(n): s.join(l, (0, pitch * (i + .55), 0), RY(45 if i % 2 else -45), share=True)
    return s
def lying(): # the chain in the ashes: an open loop, the nut in front, the clasp torn
    s = Shape(); l = link(); r = random.Random(5); pts = [(.05, .16), (.22, .34), (.52, .42), (.80, .30), (.92, .02), (.80, -.26), (.50, -.36), (.24, -.30), (.06, -.42), (-.24, -.52), (-.44, -.36)]
    Q = []
    for i in range(len(pts) - 1):
        a, b, c, d = [np.array(pts[max(0, min(len(pts) - 1, j))]) for j in (i - 1, i, i + 1, i + 2)]
        for t in np.linspace(0, 1, 12, endpoint=False): Q.append(.5 * (2 * b + (c - a) * t + (2 * a - 5 * b + 4 * c - d) * t * t + (3 * b - a - 3 * c + d) * t ** 3))
    dist = [0]; [dist.append(dist[-1] + float(np.linalg.norm(q - p))) for p, q in zip(Q, Q[1:])]; n = int(dist[-1] / .0635)
    for i in range(n):
        d = i * .0635; j = min(len(Q) - 2, int(np.searchsorted(dist, d, 'right') - 1)); p = Q[j] + (Q[j + 1] - Q[j]) * ((d - dist[j]) / max(1e-6, dist[j + 1] - dist[j])); w = Q[j + 1] - Q[j]
        s.join(l, (p[0], .02 + r.uniform(0, .02), p[1]), RY(math.degrees(math.atan2(w[0], w[1]))) @ RX(90) @ RY(50 if i % 2 else -35), share=True)
    s.join(nut(), (0, .055, .06), RX(82) @ RZ(12)); return s


def torch(): # held in the fist at 0, shines to -z
    s = Shape(); s.lathe((0, 0, 0), [(.064, -.334), (.066, -.355), (.080, -.362), (.082, -.34), (.082, -.25), (.060, -.19), (.050, -.17), (.050, .20), (.056, .215), (.056, .285), (.044, .30), (0, .30)], 'torch', 18, 'z', k=1.3); s.lathe((0, 0, 0), [(0, -.336), (.064, -.340)], 'lens', 18, 'z'); s.box((0, .052, -.10), (.030, .018, .075), 'rubber', .006); return s


def bag(): # kraft paper bag with a rolled edge, middle at 0
    s = Shape(); w, h, d = 1.08, 1.22, .74; r = random.Random(2); n = 5
    for k, (ax, sg) in enumerate((('z', 1), ('x', 1), ('z', -1), ('x', -1))):
        W_, off = (w, d / 2) if ax == 'z' else (d, w / 2)
        def fn(u, v, ax=ax, sg=sg, W_=W_, off=off, k=k):
            a = (u - .5) * W_ * (1 if (ax == 'z') == (sg > 0) else -1); bulge = .05 * math.sin(math.pi * u) * math.sin(math.pi * min(1, v * 1.1)) * (1 if ax == 'z' else -1.2) + .02 * math.sin(9 * u + 5 * v + k) * math.sin(math.pi * u); y = -h / 2 + v * h + .02 * math.sin(7 * u + k) * (v > .9)
            return (a, y, sg * (off + bulge)) if ax == 'z' else (sg * (off + bulge), y, -a if False else (a if sg < 0 else a))
        s.grid(fn, n, 6, 'kraft', back=False, k=.8)
    s.box((0, -h / 2 + .01, 0), (w, .02, d), 'kraft', skip='Y', k=.6); s.sheet([(-w / 2 + .02, h / 2 - .10, -d / 2 + .02), (w / 2 - .02, h / 2 - .10, -d / 2 + .02), (w / 2 - .02, h / 2 - .10, d / 2 - .02), (-w / 2 + .02, h / 2 - .10, d / 2 - .02)], 'kraftin', look=(0, 1, 0), k=.5); return s


def can(): s = Shape(); return s.lathe((0, 0, 0), [(0, -.33), (.205, -.33), (.225, -.35), (.24, -.34), (.235, -.32), (.235, .32), (.24, .34), (.225, .35), (.205, .33), (0, .33)], 'can', 18, 'x', k=.9)


def rag(): # a dirty cloth, hanging over the hands
    s = Shape(); f = lambda u, v: (.52 * (u - .5) + .05 * math.sin(6 * v), .16 * math.cos(3.1 * (u - .5) * 2) - .10 + .05 * math.sin(8 * u + 3 * v), .62 * (v - .5) + .05 * math.sin(7 * u)); s.grid(f, 7, 7, 'rag', back=True, k=.8); return s


def envelope(): # soft, used, FRI written on it. Lies flat, writing up, upper edge to -z
    s = Shape(); f = lambda u, v: (1.05 * (u - .5), .045 + .012 * math.sin(math.pi * u) * math.sin(math.pi * v) + .006 * math.sin(9 * u + 4 * v), .62 * (.5 - v)); s.grid(f, 6, 4, 'envelope', k=1.5)
    s.box((0, .022, 0), (1.05, .044, .62), 'envside', skip='yY', k=.6); return s


def sockets(): # five sockets and the ratchet, as he always lays them down
    s = Shape()
    for i, r in enumerate((.075, .085, .098, .11, .125)): s.lathe((-.62 + i * .29, 0, 0), [(r, 0), (r, .20), (r * .8, .22), (r * .62, .22), (r * .62, .10), (0, .10)], 'tool', 12, 'y', tag='so%d' % i)
    s.tube([(.86, .06, -.10), (1.0, .06, -.62)], .05, 'tool', 8); s.lathe((.84, .02, -.02), [(.12, 0), (.12, .10), (.10, .13), (0, .13)], 'tool', 12); return s


def keys():
    s = Shape(); s.tube([(.13 * math.cos(a), .03, .13 * math.sin(a)) for a in np.linspace(0, TAU, 13)[:-1]], .012, 'tool', 5, closed=True)
    for a, l in ((-20, .42), (18, .36)): k = Shape(); k.prism([(-.02, .1), (-.09, .14), (-.10, .22), (-.03, .27), (-.03, l + .22), (.02, l + .24), (.04, l + .10), (.02, l + .04), (.04, l - .02), (.03, .27), (.10, .22), (.09, .14), (.02, .1)], 0, .02, 'brass', plane='xz', smooth=False); s.join(k, (0, .02 + (.02 if a > 0 else 0), 0), RY(a))
    s.lathe((.02, .015, -.30), [(.13, 0), (.14, .01), (.13, .02), (0, .02)], 'redtag', 14); return s


def cap(): # his washed out red cap, lies on its edge, peak to -z. The spy will wear it later
    s = Shape(); s.lathe((0, 0, 0), [(.64, 0), (.655, .10), (.63, .26), (.54, .42), (.38, .535), (.18, .59), (0, .605)], 'capred', 20); s.lathe((0, 0, 0), [(.62, .0), (.625, .10), (.60, .25), (.50, .40)], 'capdark', 20); s.lathe((0, .595, 0), [(.05, 0), (.045, .03), (0, .045)], 'capred', 8)
    def f(u, v): a = (u - .5) * 2.05; r = .635 + v * .66 * (1 - .50 * abs(2 * u - 1) ** 2.4); return (math.sin(a) * r * (1 - .10 * v), .075 + .03 * v - .13 * (a / 1.02) ** 2 * v - .02 * v * v, -math.cos(a) * r)
    s.grid(f, 9, 4, 'capred', back=True, k=1.6); return s


def handnear(): # what we see of Vargo in the insert: slim like our own arms. +z runs up the arm
    s = Shape(); s.box((0, 0, .26), (.340, .352, .52), 'skin', .035, skip='Z', k=1.3); s.box((0, 0, 1.45), (.415, .425, 1.9), 'shirt', .03, skip='z'); s.box((0, 0, .60), (.440, .450, .22), 'shirt', .025); s.lathe((.222, .02, .60), [(.034, 0), (.03, .015), (0, .02)], 'pearl', 10, 'x')
    for i in range(22): a = TAU * i / 22; c = lambda v: math.copysign(min(1, abs(v) * 1.35), v); s.box((.186 * c(math.cos(a)), .192 * c(math.sin(a)), .44), (.040, .040, .036), 'gold', .01, tag='bead')
    s.box((0, 0, .085), (.362, .374, .055), 'gold', .012); s.box((0, .205, .085), (.13, .05, .11), 'gold', .015); s.box((0, .235, .085), (.09, .02, .075), 'onyx', .006); return s


def switch(): # main switch on the wall: steel box, red lever that is on
    s = Shape(); s.box((0, 0, .13), (.62, .92, .26), 'greybox', .03); s.box((0, .02, .27), (.44, .62, .03), 'greybox', .01); s.box((.27, .16, .30), (.07, .40, .07), 'redlever', .02, RX(-14)); s.lathe((.27, .36, .345), [(0, -.05), (.045, -.04), (.055, 0), (.045, .04), (0, .05)], 'redlever', 10); s.lathe((-.02, .30, .285), [(0, .03), (.04, .028), (.05, .0)], 'amber', 10, 'z')
    for x in (-.12, .12): s.tube([(x, .46, .12), (x, 1.2, .12), (x, 5.2, .12)], .055, 'pipe', 6, k=.4)
    return s


def sheet_(w, h, mat, curl=.03): s = Shape(); return s.grid(lambda u, v: ((u - .5) * w, (.5 - v) * h, .02 + curl * (v ** 3) * (.6 + .4 * math.sin(5 * u))), 4, 6, mat, back=True)


def tyre_(s, at, rot, tag='tyre', r=1.0, w=.33): s.join(_tyre(r, w), at, rot, share=True); return s
_T = {}
def _tyre(r, w):
    if (r, w) not in _T: s = Shape(); _T[(r, w)] = s.lathe((0, 0, 0), [(.56 * r, w * .8), (.60 * r, 0), (.56 * r, -w * .8), (.88 * r, -w), (.97 * r, -w * .8), (r, -w * .45), (r, w * .45), (.97 * r, w * .8), (.88 * r, w), (.56 * r, w * .8)], 'tyre', 20)
    return _T[(r, w)]
def tyres(): # a stack on the floor, two more on a hook over it. wall at x 0
    s = Shape(); r = random.Random(4)
    for i in range(4): tyre_(s, (1.12 + r.uniform(-.06, .06), .33 + i * .66, r.uniform(-.06, .06)), RY(r.uniform(0, 90)))
    for i in range(2): tyre_(s, (.36 + i * .62, 4.55 - .05 * i, .10 * i), RZ(90 + 2 * i))
    s.box((.45, 5.02, 0), (.95, .09, .09), 'pipe', .02); return s


def cabinet(): # steel cupboard for overalls, 2.3 wide, 6.4 high, its front looks to +z. Hides you
    s = Shape(); s.box((0, 3.25, 0), (2.3, 6.3, 1.5), 'greycab', .04); [s.box((x, 3.25, .77), (1.10, 6.0, .04), 'greycab', .015) for x in (-.565, .565)]; [s.box((x * .12, 3.4, .81), (.05, .34, .05), 'tool', .015) for x in (-1, 1)]; s.box((-.35, 6.62, .1), (1.1, .42, .9), 'kraftbox', .02); s.box((.62, 6.55, -.1), (.7, .30, .8), 'redbox', .03); return s


BOARD = (8.0, 3.7)
def toolboard(): # left wall. In here: wall at -z, front +z, x along the wall
    s = Shape(); s.box((0, 0, .06), (*BOARD, .12), 'ply', .02, skip='z'); r = random.Random(8); O = []
    def flat(out, x, y, mat, rot=0, th=.06, z=.13): s.prism(out, 0, th, mat, (x, y, z), RZ(rot), smooth=False); O.append((x, y, rot, out)); return s
    def spanner(l): return [(.05, -.02), (.05, l - .1), (.10, l), (.10, l + .10), (.04, l + .14), (.03, l + .04), (-.03, l + .04), (-.04, l + .14), (-.10, l + .10), (-.10, l), (-.05, l - .1), (-.05, -.02), (-.11, -.08), (-.11, -.20), (0, -.27), (.11, -.20), (.11, -.08)]
    for i in range(7): flat(spanner(1.35 - i * .13), -3.55 + i * .36, .15 + i * .05, 'tool', r.uniform(-1.5, 1.5))
    for i in range(5): x = -.75 + i * .30; l = .85 - .08 * i; flat([(-.025, 0), (.025, 0), (.025, l), (-.025, l)], x, .30, 'tool', 180); s.lathe((x, .30, .17), [(0, .52), (.05, .52), (.075, .46), (.07, .1), (.04, 0)], 'redgrip' if i % 2 == 0 else 'yellowgrip', 8); O.append((x, .30, 0, [(-.08, 0), (.08, 0), (.08, .54), (-.08, .54)]))
    for x, m in ((1.15, 'redgrip'), (1.70, 'redgrip'), (2.20, 'blackgrip')): # pliers
        for sg in (1, -1): s.tube([(x, .55, .17), (x + sg * .13, .20, .17), (x + sg * .15, -.42, .17)], .05, m, 7); s.prism([(0, 0), (sg * .10, .05), (sg * .06, .42), (0, .46)] if sg > 0 else [(0, .46), (-.06, .42), (-.10, .05), (0, 0)], 0, .06, 'tool', (x, .55, .14))
        O.append((x, 0, 0, [(-.22, -.46), (.22, -.46), (.14, .6), (.08, 1.02), (-.08, 1.02), (-.14, .6)]))
    for x, w in ((2.85, .30), (3.45, .22)): s.box((x, -.15, .20), (.10, 1.5, .10), 'wood', .02); s.box((x, .70, .20), (w * 2, .26, .22), 'iron', .04); O.append((x, 0, 0, [(-.08, -.95), (.08, -.95), (.08, .55), (w + .04, .55), (w + .04, .87), (-w - .04, .87), (-w - .04, .55), (-.08, .55)]))
    flat([(-.95, .10), (-.35, .26), (.95, .26), (.95, .20), (-.35, -.05), (-.95, -.12)], -2.75, -1.25, 'tool', 0, .03); s.box((-3.75, -1.22, .17), (.36, .50, .09), 'redgrip', .04)     # saw
    s.tube([(-1.45, -.70, .16), (-1.40, -1.35, .20), (-.95, -1.62, .22), (-.50, -1.35, .20), (-.45, -.80, .16), (-.80, -.62, .2), (-1.1, -1.2, .24), (-.7, -1.5, .24)], .055, 'blackgrip', 6)   # cable
    s.tube([(.35 + .42 * math.cos(a) * (1 + .15 * math.sin(2 * a)), -1.10 + .50 * math.sin(a), .16) for a in np.linspace(0, TAU, 17)[:-1]], .035, 'blackgrip', 5, closed=True, flat=(.05, .11))   # fan belt on a nail
    for i in range(6): flat([(-.03, 0), (.03, 0), (.03, .62 - i * .06), (-.03, .62 - i * .06)], 1.35 + i * .22, -.75, 'tool', 180, .04)
    s.box((3.15, -1.45, .32), (1.3, .52, .42), 'redbox', .03); s.box((1.55, 1.52, .14), (4.1, .10, .12), 'wood', .01); return s, O


def wires(): # between two beams, z 0 .. 8.1, hang under the ceiling (y 0 = beam). One was mended with tape. +y up
    s = Shape(); r = random.Random(3); c = lambda a, b, sag, n=9: [(a[0] + (b[0] - a[0]) * t, a[1] + (b[1] - a[1]) * t - sag * 4 * t * (1 - t), a[2] + (b[2] - a[2]) * t) for t in np.linspace(0, 1, n)]
    for i, (x0, x1, sag, m, w) in enumerate(((0, .15, .55, 'wire', .035), (.12, .30, .72, 'wire', .030), (.26, -.10, .42, 'wirered', .024), (.5, .62, .30, 'wire', .035))): s.tube(c((x0, 0, 0), (x1, .02, 8.1), sag), w, m, 6, k=.8)
    s.tube(c((.12, 0, 0), (.30, .02, 8.1), .72, 33)[9:13], .062, 'tape', 7); s.tube([(.17, -.62, 2.7), (.24, -.74, 2.86), (.21, -.84, 2.9)], .012, 'brass', 5); s.tube([(.17, -.62, 2.75), (.10, -.72, 2.95), (.14, -.80, 3.02)], .012, 'brass', 5)
    s.box((.2, .12, -.02), (.8, .55, .30), 'greybox', .03); s.box((.62, -.26, .12), (.76, .50, .03), 'greybox', .01, RX(38)); return s


UNITS = {'Wrench': wrench, 'Nut': nut, 'Strand': strand, 'ChainLying': lying, 'Torch': torch, 'Bag': bag, 'Can': can, 'Rag': rag, 'Envelope': envelope, 'Sockets': sockets, 'Keys': keys, 'HandNear': handnear, 'Switch': switch, 'Cap': cap, 'Calendar': lambda: sheet_(1.5, 2.2, 'cal'), 'CalendarRoom': lambda: sheet_(1.5, 2.2, 'calroom', .05), 'News': lambda: sheet_(2.3, 1.8, 'news', .02)}
WALL = {'Tyres': tyres, 'Cabinet': cabinet, 'ToolBoard': lambda: toolboard()[0], 'Wires': wires}
W_ = {'Wrench': 1.5, 'Nut': 2.6, 'Strand': 2.2, 'ChainLying': 2.0, 'Torch': 2.4, 'Bag': .8, 'Can': 1.1, 'Rag': .9, 'Envelope': 1.7, 'Sockets': 1.2, 'Keys': 1.6, 'HandNear': 1.8, 'Switch': .55, 'Cap': 1.2, 'Calendar': 1.5, 'CalendarRoom': 1.5, 'News': 1.7}


def shape():
    reset(); o = {n: f().obj(n, 35) for n, f in UNITS.items()}; print({n: tris(q) for n, q in o.items()}); pack(list(o.values()), 1024, 3, weights=W_); save('bits')
    if SMALL: return
    reset(); o = {n: f().obj(n, 38) for n, f in WALL.items()}; print({n: tris(q) for n, q in o.items()}); pack(list(o.values()), 1024, 3, weights={'ToolBoard': 1.35, 'Wires': .8, 'Tyres': .8, 'Cabinet': .8}); save('wallbits')
def bake():
    O = load('bits'); buffers('film_bits', [[O[n]] for n in UNITS], ground=False, wear=.03, round_=.018, ao=.5, cav=.08, rays=18)
    if SMALL: return
    O = load('wallbits'); buffers('film_wall', [[O[n]] for n in WALL], ground=False, wear=.05, round_=.03, ao=.8, rays=18)


FT = '/usr/share/fonts/truetype/'; HERE_ = os.path.dirname(os.path.abspath(__file__))
def font(n, size): return ImageFont.truetype({'sans': FT + 'liberation/LiberationSans-Bold.ttf', 'reg': FT + 'liberation/LiberationSans-Regular.ttf', 'narrow': FT + 'liberation/LiberationSansNarrow-Bold.ttf', 'serif': FT + 'liberation/LiberationSerif-Bold.ttf', 'serifreg': FT + 'liberation/LiberationSerif-Regular.ttf'}[n], size)
def cross(d, x, y, s, r, col=(196, 44, 34)): # drawn by hand with a thick marker
    for sg in (1, -1):
        a = [(x - s + r.uniform(-3, 3), y - sg * s + r.uniform(-4, 4)), (x + r.uniform(-3, 3), y + r.uniform(-3, 3)), (x + s + r.uniform(-3, 3), y + sg * s + r.uniform(-4, 4))]; d.line(a, fill=col, width=9, joint='curve'); [d.ellipse([p[0] - 4, p[1] - 4, p[0] + 4, p[1] + 4], fill=col) for p in a]
def desert(W, H, seed=4): # the picture of a cheap calendar: a road into dry hills, printed long ago, the colours have gone soft
    y, x = np.mgrid[0:H, 0:W].astype(np.float32); u = x / W; g = np.random.default_rng(seed); k = (y / H)[..., None]
    im = np.array([92, 128, 138], np.float32) * (1 - k * 1.5).clip(0, 1) + np.array([226, 190, 142], np.float32) * (k * 1.5).clip(0, 1); s = np.exp(-(((x - .74 * W) ** 2 + (y - .40 * H) ** 2) / (2 * 26 ** 2)))[..., None]; im = im + (np.array([255, 236, 190]) - im) * s * .9
    line = lambda base, amp, f: base * H - amp * H * sum(np.sin(u[0] * TAU * f * 1.9 ** o + g.uniform(0, 6.3)) / 1.7 ** o for o in range(6)) / 2.2
    for base, amp, f, c in ((.60, .10, 1.1, (150, 136, 128)), (.68, .09, 1.7, (150, 112, 86)), (.79, .035, 1.2, (138, 98, 62))):
        h = line(base, amp, f); m = np.clip(y - h[None], 0, 1)[..., None]; shade = 1 + .22 * np.sin(x * .11 + 5 * np.sin(x * .023) + (y - h[None]) * .30)[..., None] * np.exp(-(y - h[None]).clip(0) / 22)[..., None]; im = im * (1 - m) + np.array(c, np.float32) * shade * m
    v = ((y / H - .775) / .225).clip(0, 1); mid = (.46 + .05 * np.sin(v * 2.4)) * W; road = (np.abs(x - mid) < 3 + 74 * v ** 1.4) & (v > 0); im[road] = np.array([86, 82, 78]); im[road & (np.abs(x - mid) < .6 + 2.4 * v) & (np.sin(18 / (v + .12)) > .1)] = (206, 184, 120)
    q = im.mean(2, keepdims=True); im = q + (im - q) * .72; im = im * .88 + 26 + g.normal(0, 5, im.shape); return Image.fromarray(im.clip(0, 255).astype(np.uint8))
def calendar(room=False): # eight weeks on one sheet, no month, no make. Fridays crossed. today (row 5) is not. In the room three more crosses came after it
    W, H = 600, 880; im = Image.new('RGB', (W, H), (226, 218, 198)); d = ImageDraw.Draw(im); r = random.Random(11)
    im.paste(desert(W - 48, 226), (24, 24)); d.rectangle([24, 24, W - 24, 250], outline=(84, 80, 68), width=2)
    f = font('sans', 34); X = [70 + i * 77 for i in range(7)]
    for i, c in enumerate('MTWTFSS'): d.text((X[i] - f.getlength(c) / 2, 274), c, fill=(176, 52, 40) if i == 4 else (60, 58, 54), font=f)
    d.line([(30, 320), (W - 30, 320)], fill=(120, 114, 100), width=2); f = font('reg', 31); n = -2 # the first Friday is the 2nd, the month has 30 days: so the fire was on Friday the 30th
    for w in range(8):
        for i in range(7):
            t = str((n - 1) % 30 + 1) if n > 0 else ''; d.text((X[i] - f.getlength(t) / 2, 336 + w * 64), t, fill=(150, 60, 48) if i == 4 else (84, 80, 74), font=f); n += 1
        if w < 4 or (room and w in (5, 6, 7)): cross(d, X[4], 353 + w * 64, 24, r)
    if room: # it hung in the fire: one corner is gone, the edge brown
        a = np.asarray(im, np.float32).copy(); y, x = np.mgrid[0:H, 0:W]; q = ((W - x) * .9 + (H - y) * .55) / 260 + .10 * np.sin(x * .07) * np.sin(y * .05) + .05 * np.sin(x * .19 + y * .13); k = np.clip((q - .62) / .5, 0, 1)[..., None]; a = a * (k * .75 + .25 * k) + np.array([64, 42, 26]) * (1 - k) * (q[..., None] > .62); a[q <= .62] = (18, 15, 13); im = Image.fromarray(a.astype(np.uint8))
    return im
def news():
    W, H = 920, 720; im = Image.new('RGB', (W, H), (204, 198, 184)); d = ImageDraw.Draw(im); r = random.Random(5); ink = (44, 42, 40)
    d.line([(30, 34), (W - 30, 34)], fill=ink, width=3); d.line([(30, 44), (W - 30, 44)], fill=ink, width=1)
    for i, t in enumerate(('GARAGE FIRE:', 'OLD WIRING TO BLAME')): f = font('serif', next(s for s in range(118, 20, -1) if font('serif', s).getlength(t) < W - 72)); d.text((34, 52 + i * 124), t, fill=ink, font=f)
    px = [430, 300, 884, 640]; shot = HERE_ + '/firephoto.png' # the photo: our own picture 2 out of the engine (film/tools/preview.py stills S18@2.2), printed with dots
    if os.path.exists(shot):
        a = np.asarray(Image.open(shot).convert('L').resize((px[2] - px[0], px[3] - px[1])), np.float32) / 255; a = ((a - a.min()) / (np.percentile(a, 99.5) - a.min())).clip(0, 1) ** .62; y, x = np.mgrid[0:a.shape[0], 0:a.shape[1]]; dots = .5 + .25 * (np.cos((x + y) * 1.05) + np.cos((x - y) * 1.05)); a = np.clip((a - dots) * 2.4 + .5, 0, 1) * .55 + a * .45
        im.paste(Image.fromarray((np.array([38, 36, 35]) + a[..., None] * np.array([166, 160, 146])).astype(np.uint8)), px[:2])
    else: d.rectangle(px, fill=(70, 68, 64))
    q = im.crop(px); e = ImageDraw.Draw(q); e.rectangle([-30, 214, 26, 330], fill=(24, 23, 24)); e.ellipse([-4, 192, 26, 228], fill=(22, 21, 22)); e.pieslice([-74, 122, 78, 262], 180, 360, fill=(11, 11, 12)); [e.pieslice([-74 + i * 38, 182, -36 + i * 38, 203], 180, 360, fill=(116, 112, 104)) for i in range(4)]; e.line([(12, 124), (12, 262)], fill=(11, 11, 12), width=4); im.paste(q, px[:2]) # at the left edge, cut off by the frame, somebody stands under a black umbrella. Nobody mentions it
    for x0, x1, y0, y1 in ((36, 220, 300, 690), (232, 416, 300, 690), (430, 884, 658, 690)): # the columns: lines made of words, too small to read
        for y in range(y0, y1, 14):
            x = x0; end = x0 + (x1 - x0) * (1 if r.random() > .14 else r.uniform(.3, .8))
            while x < end - 8: l = r.uniform(12, 46); d.line([(x, y), (min(x + l, end), y)], fill=(96, 92, 86), width=5); x += l + 8
    return im


def paint():
    T = Set('film_bits'); tool = lambda col=(132, 134, 134), rust=.25, seed=0: (lambda c: steel(c, col, .34, rust=rust, bare=.55, dust=.05, grime=.6, tile=1.1, scratch=.6, seed=seed)); paper = lambda col, g=.35: (lambda c: flat(c, col, .9, g, 0))
    T.paint({'tool': tool(), 'tooldark': tool((86, 87, 88), .3), 'brass': lambda c: steel(c, (190, 142, 62), .26, rust=0, bare=0, dust=0, grime=.7, scratch=.3, tile=.7).bare(.75, (232, 194, 108), rough=.22).over(step(c.fbm(6, 4, 3), .5, .8) * .35, (112, 78, 34)), 'steelchain': tool((158, 158, 154), .08, 3), 'torch': lambda c: plastic(c, (30, 31, 33), .42, scratch=.7, grime=.4, dust=.1), 'lens': lambda c: lens(c, (222, 218, 204), .1), 'rubber': lambda c: rubber(c, (70, 24, 20), .6, dust=.1),
             'kraft': lambda c: cloth(c, (166, 128, 86), None, 2.2, .35, .92, .25, .1, h=.004, fold=.05, stain=.25), 'kraftin': lambda c: flat(c, (104, 80, 56), .95), 'can': lambda c: painted(c, (172, 40, 32), .34, chips=.05, tile=1.5, dust=.1, grime=.2, scratch=.3, under=(150, 150, 148), run=0, fade=0), 'rag': lambda c: cloth(c, (120, 112, 100), None, .9, .7, .95, .7, 0, stain=1.0, fold=.03), 'envelope': paper((206, 188, 150)), 'envside': paper((176, 158, 124)),
             'redtag': lambda c: plastic(c, (160, 40, 32), .5), 'capred': lambda c: cloth(c, (126, 42, 34), None, 1.6, .5, .95, .5, .1, stain=.5, fold=.02), 'capdark': lambda c: cloth(c, (46, 24, 22), None, 1.6, .5, .95, .3, .1), 'skin': lambda c: (lambda s: (s.clouds(.10, 3.0, 2), s)[1])(flat(c, (150, 102, 72), .62, .12, 0, shade=.35)), 'shirt': lambda c: cloth(c, (230, 225, 212), None, .45, .3, .9, .12, 0, stain=.08, fold=.02, shade=.5), 'pearl': lambda c: lens(c, (238, 234, 224), .2), 'gold': lambda c: steel(c, (208, 158, 64), .22, rust=0, bare=0, dust=0, grime=.6, scratch=.2, tile=.6).bare(.8, (244, 208, 124), rough=.18), 'onyx': lambda c: lens(c, (16, 15, 17), .08),
             'greybox': lambda c: painted(c, (104, 110, 108), .5, chips=.35, tile=2, grime=.7, dust=.3), 'redlever': lambda c: painted(c, (168, 38, 30), .45, chips=.3, tile=1.2, grime=.5), 'amber': lambda c: lens(c, (220, 140, 50), .2), 'pipe': lambda c: steel(c, (112, 112, 108), .5, rust=.4, tile=2), 'cal': paper((226, 218, 198), .1), 'calroom': paper((226, 218, 198), .1), 'news': paper((204, 198, 184), .1)})
    T.stamp(calendar(), (0, 0, .03), (1, 0, 0), (0, 1, 0), 1.5, 2.2, .3, only='Calendar', face=.1, alpha=.96); T.stamp(calendar(True), (0, 0, .03), (1, 0, 0), (0, 1, 0), 1.5, 2.2, .3, only='CalendarRoom', face=.1); T.stamp(news(), (0, 0, .03), (1, 0, 0), (0, 1, 0), 2.3, 1.8, .3, only='News', face=.1)
    im = Image.new('L', (520, 260)); d = ImageDraw.Draw(im); pen = lambda p: d.line(p, fill=255, width=26, joint='curve'); pen([(40, 226), (46, 40), (170, 30)]); pen([(44, 126), (140, 120)]); pen([(214, 228), (210, 44), (290, 40), (312, 84), (276, 124), (216, 130)]); pen([(256, 130), (326, 226)]); pen([(410, 36), (402, 224)]); T.stamp(im, (-.05, .06, .02), (1, 0, 0), (0, 0, -1), .62, .31, .1, (30, 28, 30), .94, .6, only='Envelope', worn=.12)
    im = Image.new('L', (200, 260)); d = ImageDraw.Draw(im); d.ellipse([20, 20, 180, 240], fill=235); [d.arc([100 - 14 * i, 130 - 20 * i, 100 + 14 * i, 130 + 20 * i], 0, 360, fill=120, width=4) for i in range(1, 6)]; T.stamp(im, (.20, .10, -1.0), (1, 0, .12), (.12, 0, -1), .25, .33, .2, (17, 15, 15), .94, .5, only='Cap') # a black thumb, oil that never came out
    [T.groove([(0, .605, 0)] + [(math.sin(a) * r, y, -math.cos(a) * r) for r, y in ((.18, .59), (.38, .535), (.54, .42), (.63, .26), (.655, .10), (.64, 0))], .012, .003, .30, only='Cap') for a in np.linspace(0, TAU, 7)[:-1]]
    T.groove([(-.5, .06, -.30), (0, .06, -.02), (.5, .06, -.30)], .012, .004, .22, only='Envelope'); i = np.nonzero(T._near('Can'))[0]; x = T.P[i][:, 0]; m = np.maximum(step(-np.abs(np.abs(x) - .335), -.03, -.015), 0); T.C[i] += (lin((168, 168, 164)) - T.C[i]) * m[:, None]; T.R[i] += (.3 - T.R[i]) * m; m = step(-np.abs(x - .02), -.10, -.092); T.C[i] += (lin((224, 214, 190)) - T.C[i]) * (m * .9)[:, None]
    T.bumps([(0, 0, z) for z in np.linspace(-.14, .18, 14)], .09, .0, 0, only='Torch') if 0 else None; T.height(lambda P, N: .004 * (np.sin(P[:, 2] * 210) > 0) * ((P[:, 2] > -.10) & (P[:, 2] < .19)), 'Torch'); T.save('FilmBits', rsize=512)
    if SMALL: return
    T = Set('film_wall'); g = lambda col: (lambda c: plastic(c, col, .45, scratch=.6, grime=.6, dust=.15))
    T.paint({'ply': lambda c: painted(wood_(c), (0, 0, 0)) if 0 else wood(c, 'wood_planks', (108, 112, 92), sat=.4, keep=.8, vary=.05, wear=.5, grime=.8, salt=0, split=0), 'tool': tool(), 'iron': tool((74, 76, 78), .4), 'wood': lambda c: wood(c, 'raw_plank_wall', (150, 116, 76), sat=.6, keep=.9, wear=.5, grime=.6, salt=0), 'redgrip': g((172, 36, 28)), 'yellowgrip': g((190, 140, 40)), 'blackgrip': g((32, 32, 34)), 'redbox': lambda c: painted(c, (150, 36, 28), .45, chips=.35, tile=1.6, grime=.6, dust=.3), 'tyre': lambda c: rubber(c, (32, 32, 33), dust=.6), 'pipe': lambda c: steel(c, (96, 96, 94), .5, rust=.5),
             'greycab': lambda c: painted(c, (88, 98, 96), .5, chips=.34, tile=3.5, grime=.6, dust=.4, foot=.5, footc=(80, 72, 62), scratch=.5), 'kraftbox': lambda c: flat(c, (150, 116, 78), .9, .5, .3), 'wire': lambda c: cloth(c, (34, 31, 29), None, .5, .6), 'wirered': lambda c: cloth(c, (96, 36, 28), None, .5, .6), 'tape': lambda c: plastic(c, (24, 24, 26), .4), 'brass': tool((190, 120, 60), 0), 'greybox': lambda c: painted(c, (104, 110, 108), .5, chips=.35, tile=2, grime=.8, dust=.4)})
    # the white outline behind every tool: he always knew what was missing
    O = toolboard()[1] if BL else __import__('json').load(open(base.WORK + '/outlines.json')); i = np.nonzero(T._near('ToolBoard'))[0]; P = T.P[i]; ok = (np.abs(P[:, 2] - .12) < .02) & (T.N[i][:, 2] > .8); q = np.full(len(i), 9., np.float32)
    for x, y, rot, out in O:
        a = math.radians(rot); R = np.array([[math.cos(a), -math.sin(a)], [math.sin(a), math.cos(a)]]); pts = [R @ np.array(p) + [x, y] for p in out]; mid = np.mean(pts, 0)
        for p0, p1 in zip(pts, pts[1:] + pts[:1]): v = p1 - p0; w = P[:, :2] - p0; t = np.clip(w @ v / max(v @ v, 1e-9), 0, 1); q = np.minimum(q, np.linalg.norm(w - t[:, None] * v, axis=1))
    m = ok * step(-np.abs(q - .045), -.026, -.014) * step(fl.fbm(P, 5, 4, .6, 7), .30, .5); T.C[i] += (lin((206, 202, 188)) - T.C[i]) * (m * .85)[:, None]; T.save('FilmWall', rsize=512)


def write_():
    O = load('bits'); S = {'set': 'FilmBits'}
    for n in UNITS: write(n if n.startswith('Calendar') or n == 'News' else 'Film' + n, {n: (O[n], S)}, family='film', pivot='see bits.py')
    if SMALL: return
    O = load('wallbits'); S = {'set': 'FilmWall'}
    for n in WALL: write('Film' + n, {n: (O[n], S)}, family='film', pivot='see bits.py')


if __name__ == '__main__':
    if BL: __import__('json').dump(toolboard()[1], open(base.WORK + '/outlines.json', 'w'))
    fam.run(shape if BL else None, bake if BL else None, paint, write_ if BL else None)
