"""town.py: house pieces 10 studs wide and 10 high. Walls use the repeating plaster (Wall and Band get a tint), everything else one sheet.
Front +z, wall at z 0, foot at y 0, middle at x 0. Five houses are recipes out of these pieces (models.json: about.houses)."""
import sys
import mats, ph
from atlas import *
from book import Book, Part, load as book_
from draw import *
from geo import *
from items import scuffs
from mats import T, add, like, surf, grooves, folds, weave, worn, ribs, bands
from square import blob

A = Atlas('SQ_TownTrim', 1024, seed=131, rsize=512)
PL, BK = 'SQ_Plaster', 'SQ_BackWall'
uvd = lambda t: t['uv']
add('trimstone', col=(192, 170, 146), photo='sandstone_cracks', pmix=.5, tile=6, by='p', rough=.88, bump=.016, big=.16, speck=.10, wear=.5, wearcol=(212, 194, 170), weard=.06, grime=.6, grimecol=(80, 68, 54), drip=.6, dust=.25, fine=.003)
add('sashwood', col=(96, 62, 46), rough=.6, photo='rough_wood', tile=2, pmix=.8, bump=.008, wear=.5, wearcol=(150, 122, 94), weard=.03, grime=.45, drip=.3, dust=.2, sun=.10)
add('shutwood', col=(104, 118, 106), rough=.7, photo='rough_wood', tile=2, pmix=.6, bump=.006, wear=.5, wearcol=(150, 134, 108), weard=.03, grime=.5, drip=.35, dust=.2, sun=.15, layers=(worn((150, 132, 106), .35, 1.6, 55, -.003, .58),))
like('louver', 'shutwood', layers=(ribs(1, .26, .05, q=False, dark=.55), worn((150, 132, 106), .3, 1.6, 55, -.003, .60)))
add('bariron', col=(34, 35, 36), rough=.5, rust=.36, wear=.35, wearcol=(92, 80, 68), weard=.02, grime=.4, drip=.2, dust=.3)
add('housedoor', col=(86, 58, 40), rough=.62, photo='rough_wood', tile=2.4, pmix=.95, bump=.014, wear=.45, wearcol=(146, 116, 84), weard=.04, grime=.55, drip=.25, dust=.15, foot=.7, layers=(grooves(0, .75, .035, .03, .7, .37),))
add('roller', col=(118, 126, 122), rough=.46, rust=.26, wear=.2, wearcol=(156, 158, 154), grime=.5, drip=.5, dust=.2, foot=.9, layers=(ribs(1, .33, .05, q=False, dark=.42), scuffs(.6, (160, 160, 152))))
add('rollbox', col=(104, 112, 108), rough=.5, rust=.36, wear=.4, grime=.5, drip=.6, dust=.3)
add('steeldoor', col=(84, 96, 104), rough=.5, rust=.34, wear=.4, wearcol=(132, 124, 114), weard=.03, grime=.5, drip=.5, dust=.2, foot=.8, layers=(worn((128, 120, 108), .3, 1.2, 57, -.002, .60),))
add('pipepvc', col=(188, 180, 160), rough=.55, grime=.5, drip=.5, dust=.3, big=.1); add('pipeiron', col=(110, 104, 98), rough=.6, rust=.5, grime=.5, drip=.4, dust=.3); add('meter', col=(150, 150, 142), rough=.5, rust=.3, grime=.5, drip=.5, dust=.3)
add('band', col=(206, 202, 194), rough=.78, photo='plastered_wall', tile=4, by='p', pmix=.7, bump=.014, big=.14, grime=.2, drip=.35, dust=.1, foot=.75, footcol=(128, 104, 76), layers=(worn((178, 160, 136), .5, .9, 61, -.03, .56, .9),))
add('frost', col=(150, 166, 164), rough=.35, grime=.5, drip=.4, dust=.2, layers=(ribs(1, .30, .04, q=False, dark=.4),)); add('stairconc', col=(158, 152, 142), rough=.9, photo='concrete_wall_008', tile=5, by='p', pmix=.8, bump=.014, wear=.6, wearcol=(184, 178, 166), weard=.06, grime=.5, drip=.4, dust=.35)


def m_clay(g):
    """old roof tiles: each a little different, lime at the overlap"""
    a, b = g.q[:, 0], g.q[:, 1]; i, j = np.floor(a / 1.0), np.floor(b / 1.05); r = np.modf(np.sin(i * 12.99 + j * 78.23) * 43758.5)[0]; r = np.abs(r); c, h, _, m = g.photo('concrete_wall_008', 3); B = L3((168, 92, 60)) * (.70 + .55 * r)[:, None] * (.6 + .4 * lum(c) / lum(m))[:, None]; e = (b / 1.05) % 1; k = 1 - step(e, .02, .12); st = step(g.noise(1.6, 5, 3), .52, .72); B = mix(B, L3((92, 78, 62)), st * .7); B = mix(B, L3((196, 180, 156)), step(g.noise(3, 4, 5), .62, .72) * .5); B = B * (1 - .55 * k)[:, None]; return B * (.45 + .55 * g.ao)[:, None], np.full(g.size, .85, F), (h - .5) * .02 + e * .05, None


T['claytile'] = m_clay


# ================================================================ walls with direct picture places
def face_(s, outer, holes=(), z=0.0, back=False, fd=(0, 0), tile=20):
    """flat wall. Plaster: one picture = 20 studs = four fields with the same edges, fd says which one. Raw blocks: 10 studs"""
    P = cut_holes(outer, [list(h) for h in holes]) if holes else np.array(outer if area2(outer) > 0 else outer[::-1]); n0 = s._pts([(q[0], q[1], z) for q in P], (0, 0, 0), None); uv = lambda q: ((q[0] * (-1 if back else 1) + 5) / tile + fd[0] * .5, q[1] / tile + fd[1] * .5)
    for t in ears_fast(P): t = t[::-1] if back else t; s.face([n0 + i for i in t], [uv(P[i]) for i in t], -1, 'w')
    return s


def rev_(s, hole, d, z=0.0, skip=(), tile=20):
    """sides of an opening, looking into it"""
    H = np.array(hole if area2(hole) > 0 else hole[::-1], float); n = len(H); ln = 0
    for i in range(n):
        a, b = H[i], H[(i + 1) % n]; L = float(np.linalg.norm(b - a))
        if i not in skip: i0 = s._pts([(*a, z), (*b, z), (*b, z - d), (*a, z - d)], (0, 0, 0), None); u = lambda q, k: ((q[0] if abs(b[1] - a[1]) < 1e-6 else q[1]) / tile + .3, k / tile + .5); s.face([i0, i0 + 1, i0 + 2, i0 + 3], [u(a, 0), u(b, 0), u(b, d), u(a, d)], -1, 'w')
        ln += L
    return s


rect = lambda x0, y0, x1, y1: [(x0, y0), (x1, y0), (x1, y1), (x0, y1)]
FULL = rect(-5, 0, 5, 10)


def panes():
    """what one sees in a window by day: dark room, curtain, blind, paper"""
    out = {}
    for i, n in enumerate(('lace', 'blind', 'dark', 'cloth')):
        w, h = 104, 160; c = Can(w, h, (20, 23, 25, 255), seed=70 + i); y = np.mgrid[0:h, 0:w][0] / h
        if n == 'lace': [c.poly([(x, 0), (x + 22, 0), (x + 20 + 5 * sg, h), (x + 3 * sg, h)], (150, 146, 132, 170)) for x, sg in ((-4, 1), (16, 1), (62, -1), (84, -1))]; [c.line([(x, 0), (x + (4 if x < 50 else -4), h)], 1.4, (90, 88, 80, 160)) for x in (2, 9, 15, 24, 31, 66, 74, 82, 90, 98)]
        elif n == 'blind': [c.rect(0, 6 + 9 * k, w, 6.5, (128, 122, 106, 255)) for k in range(12)]; [c.line([(x, 0), (x, 112)], 1, (70, 66, 58, 255)) for x in (22, 82)]; c.poly([(0, 114), (w, 108), (w, 114), (0, 120)], (128, 122, 106, 255))
        elif n == 'cloth': c.rect(0, 0, w, h, (96, 58, 48, 255)); [c.line([(x, 0), (x + 3 * math.sin(x), h)], 4, (70, 40, 34, 255)) for x in range(4, w, 11)]; [c.line([(x + 5, 0), (x + 5 + 3 * math.sin(x), h)], 2, (122, 78, 64, 255)) for x in range(4, w, 11)]
        else: c.poly([(0, 40), (w, 10), (w, 34), (0, 70)], (44, 50, 52, 255)); c.rect(58, 96, 30, 64, (30, 30, 30, 255)); c.oval(73, 88, 13, 15, (34, 36, 34, 255))
        q = c.out()[..., :3]; q = q * (1.05 - .30 * y)[..., None]; g = noise2(h, w, 40, i + 3); q = q * .92 + (np.clip((g - .5) / .3, 0, 1) * .10)[..., None]; out[n] = A.pic('pane_' + n, w, lin(np.clip(q, 0, 1)), None, .10 + .30 * g, py=h, )
    return out


PN = {}


def window(w, h, kind='lace', mat='sashwood', z=-.52):
    """two wings with cross bars and the room behind"""
    s = Shape(A, 'win'); f = .17; s.box((0, h - f / 2, z), (w, f, .16), mat, bev=.012, skip='zY', share='w1%.1f' % w); s.box((0, f / 2, z), (w, f, .16), mat, bev=.012, skip='zy', share='w1%.1f' % w); [s.box((sg * (w / 2 - f / 2), h / 2, z), (f, h - 2 * f, .16), mat, skip='zyY' + ('x' if sg < 0 else 'X'), share='w2%.1f' % h) for sg in (-1, 1)]; s.box((0, h / 2, z + .02), (.20, h - 2 * f, .16), mat, skip='zyY', share='w3%.1f' % h)
    [s.box((sg * (w / 4), h * k, z - .01), (w / 2 - .25, .09, .10), mat, skip='zxX', share='w4%.1f' % w) for sg in (-1, 1) for k in ((.36, .68) if h > 4 else (.5,))]
    for sg in (-1, 1): s.grid(lambda u, v, sg=sg: (sg * w / 4 + (u - .5) * (w / 2 - .28), f + v * (h - 2 * f), z - .05), 1, 1, '', chart=PN[kind])
    return s


def sill(s, w, y): s.box((0, y - .12, .16), (w + .7, .24, .62), 'trimstone', bev=.03, skip='z', share='sill%.1f' % w)


def cage(s, w, h, y):
    """iron bars in front of a window, pushed out"""
    d = .62
    for i in range(int(w / .46) + 1): x = -w / 2 + i * w / int(w / .46); s.box((x, y + h / 2, d), (.06, h, .06), 'bariron', skip='yY', share='bar%.1f' % h, dens=.5)
    for yy in (y + .02, y + h * .5, y + h - .02): s.box((0, yy, d), (w + .06, .09, .09), 'bariron', share='bh%.1f' % w, dens=.5); [s.box((sg * w / 2, yy, d / 2), (.07, .09, d), 'bariron', skip='z', share='bs', dens=.5) for sg in (-1, 1)]
    for sg in (-1, 1): s.box((sg * w / 2, y + h / 2, d * .5), (.06, h, .06), 'bariron', skip='yY', share='bar%.1f' % h, dens=.5)


def pieces(b):
    PN.update(panes()); A.unit('panesall').join(window(3.4, 5.2)); st = 'SQ_TownTrim'; tn = lambda s, set_=PL: Part(s, set_, uv=uvd, paint='wall' if set_ == PL else None); done = {}
    def make(name, wall, trim=None, group='front', note='', extra=None, collide=None, band=None, set_=PL, **k):
        parts = {'Wall': tn(wall, set_)} if wall else {}
        if band: parts['Band'] = Part(band, st, paint='band')
        if trim: parts['Trim'] = Part(trim, st)
        parts.update(extra or {}); b.model(name, parts, group, note, collide=collide or [((0, 5, -.4), (10, 10, .8), 0)], pivot='wall, foot, middle', kind='stone', **k)
    def bandof(holes=()):
        """lower strip in the second colour of the house, 3 high"""
        s = Shape(A, 'band', .68); xs = [-5]; [xs.extend([a, c]) for a, c in holes]; xs.append(5); ch = s.chart(10, 3.0, 'band') if False else None
        for a, c in zip(xs[::2], xs[1::2]):
            if c - a > .02: s.share('band'); q = A.shared.get(('band', 0)); ch = q if q is not None else A.new_chart(10, 3.06, 'band', .68, s); A.shared[('band', 0)] = ch; s._share = None; n0 = s._pts([(a, 0, .035), (c, 0, .035), (c, 3.0, .035), (a, 3.0, .035), (c, 3.0, 0), (a, 3.0, 0)], (0, 0, 0), None); s.face([n0, n0 + 1, n0 + 2, n0 + 3], [(a + 5, 0), (c + 5, 0), (c + 5, 3.0), (a + 5, 3.0)], ch, 'band'); s.face([n0 + 3, n0 + 2, n0 + 4, n0 + 5], [(a + 5, 3.0), (c + 5, 3.0), (c + 5, 3.05), (a + 5, 3.05)], ch, 'band')
        return s
    # the painted strip is measured once on a full wall
    bu = A.unit('bandfull', ground=0, w=.68); bu.join(bandof())
    make('Tn_Wall', face_(Shape(), FULL, fd=(1, 0)), None, 'front', 'plain wall, ground floor', band=bandof()); make('Tn_WallB', face_(Shape(), FULL, fd=(0, 0)), None, 'front', 'plain wall, ground floor, other marks: put it beside Tn_Wall', band=bandof()); make('Tn_WallUp', face_(Shape(), FULL, fd=(0, 1)), None, 'front', 'plain wall, upper floor'); make('Tn_WallUpB', face_(Shape(), FULL, fd=(1, 1)), None, 'front', 'plain wall, upper floor, other marks')
    # window upstairs with shutters
    H = rect(-1.7, 2.6, 1.7, 7.8); w = face_(Shape(), FULL, [H], fd=(1, 1)); rev_(w, H, .55); t = A.unit('t_winup', w=.95, reach=1.5); t.join(window(3.4, 5.2, 'lace'), (0, 2.6, 0)); sill(t, 3.4, 2.6); sh = Shape(A, 'shut', .95); sh.box((0, 2.6, 0), (1.62, 5.1, .11), 'louver', bev=0, share='shut'); [sh.box((x, 2.6, .065), (.20, 5.1, .05), 'shutwood', skip='z', share='shf') for x in (-.71, .71)]; [sh.box((0, y, .065), (1.3, .22, .05), 'shutwood', skip='zxX', share='shg') for y in (.16, 2.6, 5.0)]
    t.join(sh, (-2.62, 2.62, .14), ry(9)); t.join(sh, (2.58, 2.58, .10), ry(-5) @ rz(-1.3)); make('Tn_WindowUp', w, t, 'front', 'window with shutters, upper floor')
    # the same without shutters, blind half down
    t = Shape(A); t.join(window(3.4, 5.2, 'blind'), (0, 2.6, 0)); sill(t, 3.4, 2.6); t.box((0, 8.02, .08), (4.3, .44, .30), 'trimstone', bev=.04, skip='z', share='lint'); w = face_(Shape(), FULL, [H], fd=(0, 1)); rev_(w, H, .55); A.units['t_win2'] = t; make('Tn_WindowUpB', w, t, 'front', 'window with stone lintel, blind, upper floor')
    # ground floor window behind bars
    H = rect(-1.7, 3.0, 1.7, 7.6); w = face_(Shape(), FULL, [H], fd=(1, 0)); rev_(w, H, .55); t = A.unit('t_wing', w=.95, reach=1.5); t.join(window(3.4, 4.6, 'cloth'), (0, 3.0, 0)); sill(t, 3.4, 3.0); cage(t, 3.7, 5.0, 2.85); make('Tn_Window', w, t, 'front', 'ground floor window behind iron bars', band=bandof(), collide=[((0, 5, -.4), (10, 10, .8), 0), ((0, 5.35, .33), (3.8, 5.1, .66), 0)])
    # house door 4.5 x 7.5
    H = rect(-2.25, 0, 2.25, 7.5); w = face_(Shape(), rect(-5, 0, 5, 10), [rect(-2.25, .0005, 2.25, 7.5)]); rev_(w, H, .6, skip=(0,)); t = A.unit('t_door', ground=0, w=.95, reach=2); [t.box((sg * 2.52, 3.75, .06), (.54, 7.5, .22), 'trimstone', bev=.03, skip='zy', share='dj') for sg in (-1, 1)]; t.box((0, 7.82, .10), (5.9, .64, .34), 'trimstone', bev=.05, skip='z'); t.box((0, .06, .1), (5.0, .12, 1.3), 'trimstone', bev=.02, skip='yz'); t.box((0, 3.75, -.60), (4.5, 7.5, .02), 'black', skip='zxXyY', sw=True)
    d = A.unit('leaf', ground=0, w=.95, reach=1.5); d.box((2.22, 3.72, 0), (4.40, 7.40, .20), 'housedoor', bev=.02, skip='z'); d.box((2.22, 3.72, -.11), (4.40, 7.40, .02), 'housedoor', skip='ZxXyY', dens=.3); [d.box((2.22, y, .12), (4.0, .46, .06), 'housedoor', bev=.015, skip='z', share='rail') for y in (.6, 3.4, 6.9)]; [d.box((1.75 + i * .31, 5.15, .13), (.05, 1.5, .05), 'bariron', skip='z', sw=True) for i in range(4)]; d.box((2.22, 5.15, .102), (1.3, 1.5, .02), 'black', skip='z', sw=True); d.cyl((4.05, 3.35, .10), (4.05, 3.35, .26), .10, 'bariron', n=10, sw=True); d.ball((4.05, 3.35, .30), .11, 'keybrass_', n=8, m=5, sw=True); D = Shape(A); D.join(d, (-2.22, .02, -.40)); make('Tn_Door', w, t, 'front', 'house door, opening 4.5 x 7.5', band=bandof([(-2.8, 2.8)]), extra={'Door': Part(D, st)}, collide=[((-3.6, 5, -.4), (2.8, 10, .8), 0), ((3.6, 5, -.4), (2.8, 10, .8), 0), ((0, 8.75, -.4), (4.5, 2.5, .8), 0), ((0, 3.75, -.4), (4.5, 7.5, .2), 0)], hinges={'Door': {'at': [-2.22, 0, -.40], 'axis': 'y', 'closed': 0, 'open': 100}})
    # shop with roller shutter and the tin that counts Fridays
    H = rect(-3.7, 0, 3.7, 8.1); w = face_(Shape(), FULL, [rect(-3.7, .0005, 3.7, 8.1)]); rev_(w, H, .7, skip=(0,)); t = A.unit('t_shop', ground=0, w=.95, reach=2); t.box((0, 8.55, .22), (7.9, .95, .55), 'rollbox', bev=.04, skip='z'); [t.box((sg * 3.62, 4.05, -.22), (.18, 8.1, .30), 'rollbox', skip='zyY', share='guide') for sg in (-1, 1)]; t.box((0, .05, -.1), (7.5, .10, 1.0), 'trimstone', skip='yz', dens=.7); t.box((-4.35, 4.4, .04), (.62, .86, .05), 'meter', bev=.01, skip='z'); c = Can(120, 166, seed=8); [([c.line([(16 + 30 * (k % 3) + 6 * q, 20 + 34 * (k // 3)), (17 + 30 * (k % 3) + 6 * q, 44 + 34 * (k // 3))], 2.4, (226, 222, 210, 245)) for q in range(4)], c.line([(12 + 30 * (k % 3), 40 + 34 * (k // 3)), (40 + 30 * (k % 3), 24 + 34 * (k // 3))], 2.4, (226, 222, 210, 245))) for k in range(11)]; A.decal(t, c.out(), (-4.35, 4.4, .066), (1, 0, 0), (0, 1, 0), (.58, .82), depth=.02)
    r_ = A.unit('roll', ground=0, w=.78, reach=1.5); [r_.box((sg * 1.8, 4.05, -.25), (3.6, 8.1, .08), 'roller', skip='yYxXz', share='rollh') for sg in (-1, 1)]; r_.box((0, .14, -.20), (7.2, .26, .12), 'rollbox', bev=.02, skip='xX'); r_.box((0, .34, -.12), (.44, .12, .10), 'bariron', sw=True); make('Tn_Shop', w, t, 'front', 'shop, shutter down. The tin plate beside it counts the paid Fridays', band=bandof([(-3.75, 3.75)]), extra={'Shutter': Part(r_, st)}, collide=[((-4.35, 5, -.4), (1.3, 10, .8), 0), ((4.35, 5, -.4), (1.3, 10, .8), 0), ((0, 9.05, -.4), (7.4, 1.9, .8), 0), ((0, 4.05, -.25), (7.4, 8.1, .2), 0)], hinges={'Shutter': {'slide': [0, 7.6, 0], 'at': [0, 0, 0], 'axis': 'y'}})
    # balcony
    H = rect(-1.9, .30, 1.9, 7.8); w = face_(Shape(), FULL, [H], fd=(0, 0)); rev_(w, H, .55); t = A.unit('t_balc', w=.95, reach=2.5); t.join(window(3.8, 7.5, 'dark', 'sashwood'), (0, .30, 0)); t.box((0, .10, .95), (6.0, .36, 1.95), 'trimstone', bev=.05, skip='z'); [t.prism([(0, -.08), (0, -1.0), (.5, -.95), (1.5, -.14), (1.5, -.08)], -.16, .16, 'trimstone', plane='zy', at=(x, 0, 0), bev=.02, share='cons') for x in (-2.2, 2.2)]
    for y, h in ((3.25, .10), (.52, .08)): t.box((0, y, 1.80), (5.8, h, .10), 'bariron', share='rf%.2f' % h, dens=.5); [t.box((sg * 2.85, y, .92), (.10, h, 1.75), 'bariron', skip='z', share='rs%.2f' % h, dens=.5) for sg in (-1, 1)]
    for i in range(15): x = -2.85 + i * 5.7 / 14; t.box((x, 1.88, 1.80), (.055, 2.7, .055), 'bariron', skip='yY', share='rb', dens=.5)
    for sg in (-1, 1): [t.box((sg * 2.85, 1.88, .38 + .47 * i), (.055, 2.7, .055), 'bariron', skip='yY', share='rb', dens=.5) for i in range(3)]
    t.box((0, 8.02, .08), (4.7, .44, .30), 'trimstone', bev=.04, skip='z', share='lint2'); make('Tn_Balcony', w, t, 'front', 'balcony with iron railing, floor of the balcony at y 0.28', collide=[((0, 5, -.4), (10, 10, .8), 0), ((0, .10, .95), (6, .36, 1.95), 0), ((0, 1.8, 1.8), (5.8, 3.0, .12), 0), ((-2.85, 1.8, .9), (.12, 3, 1.8), 0), ((2.85, 1.8, .9), (.12, 3, 1.8), 0)])
    # arcade
    n = 12; arch = [(-3.7, 0), (3.7, 0), (3.7, 5.5)] + [(3.7 * cos(pi * i / n), 5.5 + 3.7 * sin(pi * i / n)) for i in range(1, n)] + [(-3.7, 5.5)]; hole = [(x, max(y, .0005)) for x, y in arch]; d = 1.5; w = face_(Shape(), FULL, [hole]); face_(w, FULL, [hole], z=-d, back=True); rev_(w, arch, d, skip=(0,)); t = A.unit('t_arc', ground=0, w=.9, reach=2)
    for sg in (-1, 1): t.box((sg * 4.36, .45, -d / 2), (1.42, .90, d + .22), 'trimstone', bev=.05, skip='y' + ('x' if sg < 0 else 'X'), share='ped'); t.box((sg * 4.36, 5.45, -d / 2), (1.46, .34, d + .26), 'trimstone', bev=.06, skip='x' if sg < 0 else 'X', share='cap')
    for z0, back in ((0, False), (-d, True)):
        for i in range(n): a0, a1 = pi * i / n, pi * (i + 1) / n; q = [(3.68 * cos(a0), 5.62 + 3.6 * sin(a0)), (4.20 * cos(a0), 5.62 + 4.12 * sin(a0)), (4.20 * cos(a1), 5.62 + 4.12 * sin(a1)), (3.68 * cos(a1), 5.62 + 3.6 * sin(a1))]; t.prism([(x, min(y, 9.96)) for x, y in q], z0 - (.10 if back else 0), z0 + (0 if back else .10), 'trimstone', ends='a' if back else 'b', share='vou%d' % (i % 3), dens=.8)
    make('Tn_Arcade', w, t, 'front', 'arcade, 1.5 thick, open underneath: way 7.4 wide, both sides finished', collide=[((-4.35, 5, -.75), (1.3, 10, 1.5), 0), ((4.35, 5, -.75), (1.3, 10, 1.5), 0), ((0, 9.6, -.75), (7.4, .8, 1.5), 0)])
    # tops
    prof = [(0, 0), (.16, 0), (.16, .22), (.34, .40), (.34, .58), (.62, .86), (.70, .90), (.70, 1.10), (0, 1.14)]; t = A.unit('t_corn', w=.85, reach=1); [t.prism([(z, y) for z, y in prof], -2.5, 2.5, 'trimstone', plane='zy', ends='', at=(sg * 2.5, 0, 0), share='cornh') for sg in (-1, 1)]; make('Tn_Cornice', None, t, 'top', 'cornice, 10 wide, 1.14 high, sits on the wall edge', collide=[((0, .57, .3), (10, 1.14, .7), 0)]); c_ = A.unit('t_cornc', w=.85, reach=1)
    for a, m in ((0, False), (90, True)): pass
    cc = [(z, y) for z, y in prof[1:-1]]; o = [[(sx * z if ax == 'x' else 0, y, 0) for z, y in cc] for ax, sx in (('x', 1),)]
    for i, ((z0, y0), (z1, y1)) in enumerate(zip(cc, cc[1:])): # outer corner: both arms 1 long
        c_.poly([(0, y0, z0), (z0, y0, z0), (z1, y1, z1), (0, y1, z1)], 'trimstone', share='cc%d' % i); c_.poly([(z0, y0, z0), (z0, y0, 0), (z1, y1, 0), (z1, y1, z1)], 'trimstone', share='cc%d' % i)
    c_.poly([(0, 1.12, .70), (.70, 1.12, .70), (.70, 1.12, 0), (0, 1.12, 0)], 'trimstone'); c_.poly([(0, 0, 0), (.16, 0, 0), (.16, 0, .16), (0, 0, .16)], 'trimstone', sw=True); make('Tn_CorniceCorner', None, c_, 'top', 'outer corner of the cornice, pivot on the corner edge of the house', collide=[((.35, .57, .35), (.7, 1.14, .7), 0)])
    P = [('Tn_Parapet', 10, 2.6), ('Tn_ParapetHalf', 5, 2.6), ('Tn_ParapetLow', 10, 1.3), ('Tn_ParapetHigh', 10, 4.0)]
    cop = A.unit('t_cop', w=.8, reach=1); cop.box((0, .10, 0), (10.0, .24, .95), 'trimstone', bev=.05, skip='xX')
    for nm, L, h in P:
        f1, f2 = {'Tn_ParapetHigh': ((0, 1), (1, 1)), 'Tn_ParapetHalf': ((0, 1), (0, 0))}.get(nm, ((0, 0), (0, 1))); w = face_(Shape(), rect(-L / 2, 0, L / 2, h), fd=f1); face_(w, rect(-L / 2, 0, L / 2, h), z=-.7, back=True, fd=f2); t = Shape(A); q = Shape(A); q.box((0, .10, 0), (L, .24, .95), 'trimstone', bev=.05, skip='xX', share='cop%d' % L); t.join(q, (0, h, -.35))
        if h > 2: [t.tube([(x, .35, -.75), (x, .28, .55)], .13, 'clay_', n=7, share='spout', caps=False) for x in ((-2.5, 2.5) if L == 10 else (0,))]
        A.units['t_' + nm] = t; make(nm, w, t, 'roof', 'wall round the flat roof, %.1f high with the coping, wall side +z, roof side -z' % (h + .22), collide=[((0, h / 2 + .1, -.35), (L, h + .2, .75), 0)], cover=h > 2)
    w = Shape(); edge = [(-5, 0), (5, 0), (5, 1.0), (4.1, 1.15), (3.6, .75), (2.9, .82), (2.3, 1.5), (1.4, 1.62), (1.0, 2.2), (.2, 2.28), (-.3, 2.6), (-5, 2.6)]; face_(w, edge, fd=(1, 1)); face_(w, edge, z=-.7, back=True, fd=(1, 1)); rg = [np.array(q) for q in edge[2:]]; [(lambda i0: w.face([i0, i0 + 1, i0 + 2, i0 + 3], [(a[0] / 20 + .3, .5), (a[0] / 20 + .3, .535), (c[0] / 20 + .3, .535), (c[0] / 20 + .3, .5)], -1, 'w'))(w._pts([(*a, 0), (*a, -.7), (*c, -.7), (*c, 0)], (0, 0, 0), None)) if a[1] < 2.55 or c[1] < 2.55 else None for a, c in zip(rg, rg[1:])]; t = Shape(A); q = Shape(A); q.box((0, .10, 0), (4.6, .24, .95), 'trimstone', bev=.05, skip='x', share='copb'); t.join(q, (-2.7, 2.6, -.35)); [t.box((x, y, z), (.42, .34, .5), 'trimstone', rot=ry(a) @ rz(a), bev=.04, share='bro') for x, y, z, a in ((3.2, .17, .5, 20), (2.2, .14, .75, 70), (3.9, .15, -1.1, 40), (1.6, .17, -1.2, 10))]; A.units['t_pb'] = t; make('Tn_ParapetBroken', w, t, 'roof', 'broken piece, a gap to climb through on the +x side', collide=[((-2.6, 1.3, -.35), (4.8, 2.6, .75), 0), ((2.4, .6, -.35), (5.2, 1.2, .75), 0)], cover=True)
    t = A.unit('t_pcorn', w=.9, reach=1); t.box((0, 1.5, 0), (1.05, 3.0, 1.05), 'trimstone', bev=.04, skip='y'); t.box((0, 3.10, 0), (1.35, .24, 1.35), 'trimstone', bev=.05); t.lathe((0, 3.2, 0), [(.30, 0), (.22, .14), (.44, .42), (.40, .70), (.16, .92), (0, .98)], 'trimstone', n=12, sym=2); make('Tn_ParapetPost', None, t, 'roof', 'post for the corners of the parapet', collide=[((0, 1.6, 0), (1.05, 3.2, 1.05), 0)])
    # corner stones, eave of roof tiles
    t = A.unit('t_quoin', ground=0, w=.9, reach=1); [t.box((.02 if i % 2 else -.10, .625 + 1.25 * i, -.10 if i % 2 else .02), (1.0 if i % 2 else 1.26, 1.18, 1.26 if i % 2 else 1.0), 'trimstone', bev=.05, share='q%d' % (i % 4)) for i in range(8)]; t.box((-.25, 5, -.25), (.8, 10, .8), 'trimstone', skip='yY', dens=.3); make('Tn_Quoin', None, t, 'corner', 'corner stones, 10 high. Pivot 0.45 inside of the house corner', collide=[((-.1, 5, -.1), (1.2, 10, 1.2), 0)])
    t = A.unit('t_eave', w=.9, reach=1.5); f = lambda u, v: ((u - .5) * 10, 0.10 + (1 - v) * -1.35 + .13 * abs(cos(pi * u * 10)) ** .7 + .06 * (1 - ((v * 3) % 1)) * (v < 1), .05 + (1 - v) * 3.0); t.grid(f, 40, 3, 'claytile', dens=.75); t.box((0, -.72, 1.55), (10, .10, 3.2), 'sashwood', rot=rx(-24.2), skip='', dens=.45); [t.box((x, -.95, 1.35), (.24, .34, 2.9), 'sashwood', rot=rx(-24.2), skip='Y', share='raft', dens=.7) for x in (-4.5, -2.25, 0, 2.25, 4.5)]; make('Tn_Eave', None, t, 'top', 'small roof of old clay tiles over the ground floor, 10 wide, hangs at y -1.5 to 0.3, 3 deep', collide=[((0, -.6, 1.5), (10, .3, 3.1), 0)])
    # backs: nobody paints what nobody sees
    make('Tn_Back', face_(Shape(), FULL, tile=10), None, 'back', 'raw block wall', set_=BK); H = rect(-1.1, 5.2, 1.1, 7.6); w = face_(Shape(), FULL, [H], tile=10); rev_(w, H, .5, tile=10); t = A.unit('t_bwin', ground=0, w=.95, reach=1.5); t.box((0, 6.4, -.42), (2.2, 2.4, .10), 'frost', skip='zxXyY'); [t.box((sg * 1.03, 6.4, -.36), (.14, 2.4, .12), 'steeldoor', skip='zyY', share='bf') for sg in (-1, 1)]; [t.box((0, y, -.36), (2.0, .14, .12), 'steeldoor', skip='z', share='bg') for y in (5.27, 7.53)]; t.tube([(2.6, 0, .22), (2.6, 10, .22)], .20, 'pipepvc', n=8, caps=False, vs=1.6); t.tube([(1.0, 4.4, .12), (1.8, 4.2, .16), (2.45, 4.0, .22)], .10, 'pipepvc', n=6, caps=False); [t.box((2.6, y, .16), (.56, .10, .34), 'pipeiron', skip='z', sw=True) for y in (1.5, 5.4, 8.9)]; t.tube([(-3.2, 0, .10), (-3.2, 8.4, .10), (-.9, 8.5, .10), (-.9, 10, .10)], .05, 'pipeiron', n=5, sw=True, caps=False); make('Tn_BackWindow', w, t, 'back', 'bath window with frosted slats, waste pipe', set_=BK)
    H = rect(-2.25, 0, 2.25, 7.5); w = face_(Shape(), FULL, [rect(-2.25, .0005, 2.25, 7.5)], tile=10); rev_(w, H, .5, skip=(0,), tile=10); t = A.unit('t_bdoor', ground=0, w=.95, reach=1.5); [t.box((sg * 2.15, 3.75, -.30), (.20, 7.5, .24), 'steeldoor', skip='zyY', share='bj') for sg in (-1, 1)]; t.box((0, 7.38, -.30), (4.1, .24, .24), 'steeldoor', skip='zxX'); t.box((-3.5, 5.0, .24), (1.1, 1.5, .46), 'meter', bev=.03, skip='z'); t.lathe((-3.5, 5.15, .47), [(.36, 0), (.36, .10), (.30, .16), (0, .17)], 'frost', n=14, rot=rx(90)); t.tube([(-3.5, 5.7, .15), (-3.5, 10, .15)], .07, 'pipeiron', n=5, sw=True, caps=False); t.box((0, 8.7, .9), (5.2, .12, 1.9), 'pipeiron', rot=rx(10), dens=.8); t.box((0, .10, .7), (5.0, .20, 1.5), 'stairconc', skip='yz', bev=.03); d = A.unit('bleaf', ground=0, w=.95, reach=1); d.box((2.04, 3.63, 0), (4.08, 7.22, .12), 'steeldoor', bev=.01, skip='z'); d.box((2.04, 3.63, -.05), (4.08, 7.22, .02), 'steeldoor', skip='ZxXyY', dens=.35); [d.box((2.04, y, .08), (3.7, .12, .05), 'steeldoor', skip='z', share='bst') for y in (1.2, 3.6, 6.0)]; d.box((3.74, 3.3, .10), (.10, .5, .14), 'bariron', sw=True); D = Shape(A); D.join(d, (-2.04, .02, -.30)); make('Tn_BackDoor', w, t, 'back', 'steel door, opening 4.5 x 7.5, meter, small tin roof', set_=BK, extra={'Door': Part(D, st)}, collide=[((-3.63, 5, -.4), (2.75, 10, .8), 0), ((3.63, 5, -.4), (2.75, 10, .8), 0), ((0, 8.75, -.4), (4.5, 2.5, .8), 0), ((0, 3.75, -.3), (4.5, 7.5, .2), 0)], hinges={'Door': {'at': [-2.04, 0, -.30], 'axis': 'y', 'closed': 0, 'open': 100}})
    t = A.unit('t_bpipe', ground=0, w=.9, reach=1.5); t.tube([(-2.8, 0, .24), (-2.8, 10, .24)], .22, 'pipepvc', n=8, caps=False, vs=1.6, share='pvc'); t.tube([(1.6, 0, .12), (1.6, 6.8, .12), (3.4, 7.1, .12), (3.4, 10, .12)], .07, 'pipeiron', n=5, sw=True, caps=False); t.tube([(1.95, 0, .12), (1.95, 6.6, .12), (3.75, 6.9, .12), (3.75, 10, .12)], .05, 'pipeiron', n=5, sw=True, caps=False); t.box((.2, 3.6, .22), (1.5, 1.9, .42), 'meter', bev=.03, skip='z'); t.box((.2, 6.6, .30), (1.1, 1.1, .55), 'pipeiron', bev=.03, skip='z'); make('Tn_BackPipes', face_(Shape(), FULL, tile=10), t, 'back', 'raw wall with pipes and boxes', set_=BK)
    # stair to the roof
    s = A.unit('t_stair', ground=0, w=.8, reach=2); N_ = 16; W = 3.4; q = 10.0 / N_
    for i in range(N_): s.box((-5 + q * (i + .5), q * (i + .5), W / 2 + .02), (q, q, W - .04), 'stairconc', bev=0, skip='yXzZ', share='st%d' % (i % 4))
    for i in range(6): x = -4.4 + i * 1.85; y = (x + 5) / 10 * 10 + .6; s.box((x, y + 1.35, W - .12), (.08, 2.9, .08), 'bariron', skip='y', sw=True)
    s.tube([(-4.6, 3.1, W - .12), (5.0, 12.7, W - .12)], .06, 'bariron', n=6, sw=True); s.tube([(-4.6, 1.8, W - .12), (5.0, 11.4, W - .12)], .04, 'bariron', n=5, sw=True)
    prf = [(-5, 0)] + [k for i in range(N_) for k in ((-5 + q * i, q * (i + 1)), (-5 + q * (i + 1), q * (i + 1)))] + [(5, 8.9), (-3.7, 0)]; w = Shape(); face_(w, prf, z=W); i0 = w._pts([(5, 8.9, W), (5, 8.9, 0), (-3.7, 0, 0), (-3.7, 0, W)], (0, 0, 0), None); w.face([i0, i0 + 3, i0 + 2, i0 + 1], [(1, .34), (0, .34), (0, 0), (1, 0)], -1, 'w'); i0 = w._pts([(5, 8.9, W), (5, 8.9, 0), (5, 10, 0), (5, 10, W)], (0, 0, 0), None); w.face([i0, i0 + 1, i0 + 2, i0 + 3], [(.34, .89), (0, .89), (0, 1), (.34, 1)], -1, 'w')
    make('Tn_BackStair', w, s, 'back', 'stair along the back wall, rises 10 from -x to +x, 3.4 wide, open below. Lay an invisible ramp over the steps', set_=BK, collide=[((0, 5.0, 1.7), (14.14, .3, 3.4), 0)], attrs={'ramp': [[-5, 0, 1.7], [5, 10, 1.7]]})
    A.pack().survey(rays=28).paint(T).save()


like('clay_', 'clay'); add('keybrass_', col=(170, 132, 66), rough=.35, grime=.5, drip=0, dust=0)

HOUSES = {   # rows from the ground up; front, back. tint of wall, tint of the painted strip
 'A_ochre': dict(rows=[['Tn_Shop', 'Tn_Door', 'Tn_Window'], ['Tn_WindowUp', 'Tn_Balcony', 'Tn_WindowUp']], back=[['Tn_BackDoor', 'Tn_BackPipes', 'Tn_BackWindow'], ['Tn_Back', 'Tn_BackWindow', 'Tn_Back']], wall=(226, 186, 120), band=(140, 92, 66), top=['Tn_Cornice', 'Tn_Parapet'], quoin=True),
 'B_brick': dict(rows=[['Tn_Door', 'Tn_Shop'], ['Tn_Balcony', 'Tn_Balcony'], ['Tn_WindowUpB', 'Tn_WindowUpB']], back=[['Tn_BackPipes', 'Tn_BackDoor'], ['Tn_BackWindow', 'Tn_Back'], ['Tn_Back', 'Tn_BackWindow']], wall=(206, 138, 108), band=(120, 74, 60), top=['Tn_Cornice', 'Tn_ParapetLow'], quoin=True),
 'C_lime': dict(rows=[['Tn_Window', 'Tn_Door', 'Tn_Shop']], back=[['Tn_BackWindow', 'Tn_BackDoor', 'Tn_Back']], wall=(240, 234, 216), band=(96, 122, 134), top=[None, 'Tn_Parapet'], quoin=False),
 'D_rose': dict(rows=[['Tn_Shop', 'Tn_Window'], ['Tn_WindowUp', 'Tn_WindowUpB']], back=[['Tn_BackDoor', 'Tn_BackWindow'], ['Tn_Back', 'Tn_BackPipes']], wall=(216, 164, 146), band=(150, 116, 92), top=[None, 'Tn_Parapet'], quoin=False, eave=True),
 'E_arcade': dict(rows=[['Tn_Arcade'] * 4, ['Tn_WindowUpB', 'Tn_Balcony', 'Tn_Balcony', 'Tn_WindowUpB']], back=[['Tn_BackDoor', 'Tn_BackPipes', 'Tn_Back', 'Tn_BackWindow'], ['Tn_BackWindow', 'Tn_Back', 'Tn_BackWindow', 'Tn_Back']], wall=(176, 188, 172), band=(120, 126, 110), top=['Tn_Cornice', 'Tn_Parapet'], quoin=True)}


def recipe(n):
    """list of [piece, x, y, z, yaw] of a house, 20 deep, front at z 0"""
    h = HOUSES[n]; W = 10 * len(h['rows'][0]); D = 20; out = []; H = 10 * len(h['rows'])
    for j, (r, q) in enumerate(zip(h['rows'], h['back'])):
        for i, m in enumerate(r): out.append([m, -W / 2 + 5 + 10 * i, 10 * j, 0, 0])
        for i, m in enumerate(q): out.append([m, W / 2 - 5 - 10 * i, 10 * j, -D, 180])
        for k in range(2): p = ('Tn_WallUp' if j else 'Tn_Wall') + 'B' * ((k + j) % 2); out += [[p, W / 2, 10 * j, -5 - 10 * k, 90], [p, -W / 2, 10 * j, -15 + 10 * k, -90]]
        if h['quoin']: out += [['Tn_Quoin', W / 2 - .45, 10 * j, -.45, 0], ['Tn_Quoin', -W / 2 + .45, 10 * j, -.45, -90]]
    if h.get('eave'): out += [['Tn_Eave', -W / 2 + 5 + 10 * i, 10.2, 0, 0] for i in range(W // 10)]
    corn, par = h['top']; y = H
    if corn: out += [[corn, -W / 2 + 5 + 10 * i, H - .02, 0, 0] for i in range(W // 10)] + [['Tn_CorniceCorner', W / 2, H - .02, 0, 0], ['Tn_CorniceCorner', -W / 2, H - .02, 0, -90]]
    out += [[par, -W / 2 + 5 + 10 * i, y, 0, 0] for i in range(W // 10)] + [['Tn_Parapet', W / 2 - 5 - 10 * i, y, -D, 180] for i in range(W // 10)] + [['Tn_Parapet', W / 2, y, -5 - 10 * k, 90] for k in range(2)] + [['Tn_Parapet', -W / 2, y, -5 - 10 * k, -90] for k in range(2)]
    return dict(size=[W, H, D], wall=list(h['wall']), band=list(h['band']), pieces=out)


if __name__ == '__main__':
    b = Book('town'); pieces(b); d = book_(); W_ = d['textures']; 
    b.write([A], {'houses': {n: recipe(n) for n in HOUSES}, 'tiles': {n: dict(studs=20 if n == PL else 10, C=f'tex/{n}_C.png', N=f'tex/{n}_N.png', R=f'tex/{n}_R.png') for n in ('SQ_Plaster', 'SQ_BackWall', 'SQ_RoofTar', 'SQ_RoofRed', 'SQ_RoofSlab', 'SQ_Paving')}})
    if DRY: sys.exit()
    d = book_(); [d['textures'].update({n: dict(C=f'tex/{n}_C.png', N=f'tex/{n}_N.png', R=f'tex/{n}_R.png', size=1024, px_per_stud=51.2 if n == PL else 102.4, repeats=True)}) for n in ('SQ_Plaster', 'SQ_BackWall', 'SQ_RoofTar', 'SQ_RoofRed', 'SQ_RoofSlab', 'SQ_Paving')]; json.dump(d, open(OUT + '/models.json', 'w'), indent=1)
