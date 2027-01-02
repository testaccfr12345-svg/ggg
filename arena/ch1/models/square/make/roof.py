"""roof.py: what stands on the flat roofs of the town: water, gas, washing, pigeons, old antennas, iron rods for the floor that was never built."""
import sys
import mats, ph
from atlas import *
from book import Book, Part
from draw import *
from geo import *
from items import scuffs, r4_
from mats import T, add, like, surf, grooves, folds, weave, worn, ribs, bands
from town import face_, rev_, rect, uvd, PL

A = Atlas('SQ_RoofA', 1024, seed=151, rsize=512)
B_ = Atlas('SQ_RoofB', 1024, seed=161, rsize=512)
S1, S2 = 'SQ_RoofA', 'SQ_RoofB'
hyp = math.hypot
# ---- surfaces
add('tankblack', col=(46, 45, 43), rough=.55, grime=.3, drip=.55, dust=.75, big=.14, layers=(scuffs(.5, (96, 92, 84)),), fine=.002, sun=.10)
add('block', col=(150, 147, 139), rough=.92, photo='concrete_wall_008', tile=3, by='p', pmix=.9, bump=.014, wear=.5, wearcol=(176, 172, 160), weard=.05, grime=.5, drip=.35, dust=.3, speck=.12, fine=.004, layers=(lambda g, B, R, H, M: _joints(g, B, R, H, M),))
add('concrete2', col=(156, 150, 140), rough=.88, photo='concrete_wall_008', tile=5, by='p', pmix=.8, bump=.012, wear=.5, wearcol=(182, 176, 162), weard=.06, grime=.55, drip=.5, dust=.35)
add('coolerbeige', col=(178, 168, 142), rough=.52, rust=.34, wear=.4, wearcol=(110, 92, 74), weard=.03, grime=.5, drip=.6, dust=.35)
like('coolerlouver', 'coolerbeige', layers=(ribs(1, .20, .06, q=False, dark=.6),)); add('coolerpad', col=(120, 102, 72), rough=.95, big=.3, speck=.3, grime=.6, drip=.4, dust=0, fine=.02)
add('gaswhite', col=(196, 194, 184), rough=.45, rust=.24, wear=.35, wearcol=(110, 98, 84), weard=.03, grime=.45, drip=.55, dust=.35); add('ductgalv', col=(140, 144, 144), rough=.45, rust=.24, grime=.5, drip=.4, dust=.4, wear=.2)
add('loftwood', col=(140, 128, 108), rough=.85, photo='rough_wood', tile=2.4, pmix=1, bump=.016, wear=.3, wearcol=(166, 152, 126), grime=.5, drip=.35, dust=.25)
like('loftblue', 'loftwood', col=(92, 122, 128), layers=(worn((146, 130, 106), .7, 1.6, 55, -.004, .52),)); like('loftgreen', 'loftwood', col=(104, 124, 92), layers=(worn((146, 130, 106), .7, 1.6, 56, -.004, .52),))
add('dirtfloor', col=(140, 130, 112), rough=.95, big=.3, speck=.3, grime=.4, drip=0, dust=.2, fine=.012); add('steelwhite', col=(190, 188, 178), rough=.5, rust=.36, wear=.4, grime=.5, drip=.6, dust=.3, foot=.4)
add('wireglass', col=(104, 122, 118), rough=.25, grime=.5, drip=.4, dust=.55, layers=(lambda g, B, R, H, M: (lambda k: (B * (1 - .45 * k)[:, None], R, H + .004 * k, M))(1 - step(np.minimum(np.abs((g.q[:, 0] / .16) % 1 - .5), np.abs((g.q[:, 1] / .16) % 1 - .5)) * .16, .004, .010)),))
add('scaf', col=(150, 96, 44), rough=.5, rust=.5, wear=.5, wearcol=(112, 98, 84), weard=.03, grime=.5, drip=.2, dust=.25); add('deckplank', col=(150, 130, 100), rough=.88, photo='rough_wood', tile=2.6, pmix=1, bump=.018, grime=.5, drip=.1, dust=.3, wear=.4, wearcol=(178, 158, 126), weard=.04, layers=(lambda g, B, R, H, M: (lambda k: (mix(B, L3((178, 172, 158)), k * .8), R, H + .006 * k, M))(step(g.noise(2.2, 5, 81), .64, .70)),))
add('rebar', col=(112, 66, 42), rough=.8, rust=.85, grime=.4, drip=0, dust=.1); add('alu', col=(158, 160, 160), rough=.42, grime=.35, drip=.2, dust=.3, rust=.04)
add('dishgrey', col=(176, 174, 166), rough=.6, rust=.20, wear=.3, grime=.5, drip=.6, dust=.3); add('meshrust', col=(116, 96, 78), rough=.7, rust=.55, grime=.4, drip=.2, dust=.2)
add('boardback', col=(150, 142, 126), rough=.8, photo='plywood', tile=5, pmix=.8, bump=.006, grime=.5, drip=.7, dust=.1, layers=(grooves(0, 2.45, .05, .03, .7),))
add('pvcwhite', col=(186, 178, 158), rough=.5, grime=.5, drip=.4, dust=.35); add('lead', col=(96, 96, 94), rough=.6, grime=.5, drip=.3, dust=.35, rust=.1)
add('soap', col=(206, 160, 170), rough=.6, grime=.2, drip=0, dust=0); add('bulbglass', col=(230, 224, 204), rough=.2, grime=.2, drip=0, dust=0)


def _joints(g, B, R, H, M):
    """blocks 1.32 x .66, joints in the picture"""
    n = np.abs(g.n); u = np.where(n[:, 0] > n[:, 2], g.p[:, 2], g.p[:, 0]); y = g.p[:, 1]; r = np.floor(y / .66); x = u + (r % 2) * .66; j = np.minimum(np.minimum(y % .66, .66 - y % .66), np.minimum(x % 1.32, 1.32 - x % 1.32)); k = (1 - step(j, .020, .045)) * (n[:, 1] < .5); return mix(B, L3((122, 116, 104)), k * .75), R, H - k * .03, M


def m_cells(g):
    """solar cells under dusty glass"""
    a, b = (g.q[:, 0] / .52) % 1, (g.q[:, 1] / .52) % 1; e = np.minimum(np.minimum(a, 1 - a), np.minimum(b, 1 - b)); B = np.repeat(L3((26, 34, 58))[None], g.size, 0) * (.8 + .5 * g.noise(3, 3, 2))[:, None]; B = mix(B, L3((150, 152, 152)), (1 - step(e, .01, .03)) * .7); f = 1 - step(np.abs(b - .5) , .008, .02); B = mix(B, L3((130, 134, 138)), f * .5); d = step(g.noise(.9, 5, 5) + (1 - g.q[:, 1] / np.maximum(g.h, .1)) * .18, .46, .86); B = mix(B, L3((160, 142, 114)), d * .55); return B, .12 + .5 * d, np.zeros(g.size, F), None


T['cells'] = m_cells


def m_poster(g):
    """front of the big board: paint of an old picture, bleached: orange sun over blue hills, no words"""
    u, v = g.q[:, 0] / g.w, g.q[:, 1] / g.h; n = g.noise(.35, 5, 3); sky = mix(np.repeat(L3((206, 170, 120))[None], g.size, 0), L3((150, 170, 176)), step(v, .35, 1)); s = 1 - step(np.hypot((u - .70) * 1.8, v - .62), .17, .175); B = mix(sky, L3((220, 122, 62)), s * .85)
    for h, c, k in ((.42, (104, 124, 134), 3.0), (.30, (78, 98, 96), 5.0), (.16, (96, 84, 62), 7.0)): e = h + .09 * np.sin(u * k * 2 + k) + .04 * np.sin(u * k * 5); B = mix(B, L3(c), 1 - step(v, e - .006, e + .006))
    j = np.minimum(np.abs((u * 8 + .5) % 1 - .5) / 8 * g.w, np.abs((v * 4 + .5) % 1 - .5) / 4 * g.h); k = 1 - step(j, .02, .05); B = B * (1 - .4 * k)[:, None]; B = (lum(B)[:, None] * .45 + B * .55) * 1.18 + .03; p = step(g.noise(.6, 6, 7), .62, .66); B = mix(B, L3((184, 172, 150)), p); st = step(g.noise(1.6, 4, 8, (1, .07, 1)), .55, .8); B = B * (1 - .35 * st)[:, None]; return B * (.85 + .3 * n)[:, None], np.full(g.size, .8, F), -.01 * k - .006 * p, None


T['poster'] = m_poster


# ================================================================ water, gas, air, sun
def tank(b):
    s = A.unit('stand', ground=0, w=.95, reach=2)
    for sg in (-1, 1): s.box((sg * 1.55, .99, 0), (.70, 1.98, 3.96), 'block', bev=.02, skip='yY', share='bw')
    s.box((0, 2.10, 0), (4.5, .24, 4.5), 'concrete2', bev=.03, dens=.6); t = A.unit('tank', ground=0, w=.85, reach=2); y0 = 2.22; pr = [(0, 0), (1.72, 0), (1.92, .10), (1.96, .35)]
    for i in range(5): y = .55 + i * .72; pr += [(1.96, y), (2.04, y + .09), (2.04, y + .26), (1.96, y + .35)]
    pr += [(1.96, 4.25), (1.80, 4.55), (1.10, 4.98), (.86, 5.06), (.86, 5.24), (.94, 5.26), (.94, 5.38), (.80, 5.44), (0, 5.50)]; t.lathe((0, y0, 0), pr, 'tankblack', n=22, sym=2, cut=60); t.tube([(1.9, y0 + .35, .4), (2.35, y0 + .35, .4), (2.35, .12, .4), (2.35, .12, 1.6)], .07, 'pvcwhite', n=6, sw=True); t.tube(bez([(-1.0, y0 + 4.95, .6), (-1.9, y0 + 5.0, .7), (-2.3, y0 + 4.2, .8), (-2.35, 2.0, .8), (-2.35, .1, .8)], 3), .06, 'pvcwhite', n=5, sw=True)
    b.model('Rf_WaterTank', {'Tank': Part(t, S1), 'Stand': Part(s, S1)}, 'roof', 'black water tank on a block stand (2.2 high, one can look and shoot under it)', collide=[((0, y0 + 2.5, 0), (3.7, 5.0, 3.7), 0), ((-1.55, 1, 0), (.7, 2, 4), 0), ((1.55, 1, 0), (.7, 2, 4), 0), ((0, 2.1, 0), (4.5, .25, 4.5), 0)], spots={'drip': (2.35, 1.2, .4)}, kind='plastic', cover=True); lo = Shape(A); lo.join(t, (0, -y0 + .02, 0)) if False else None


def cooler(b):
    s = A.unit('cooler', ground=0, w=.95, reach=2); [s.box((x, .16, 0), (.34, .32, 3.9), 'loftwood', bev=.02, share='bm') for x in (-1.25, 1.25)]; s.box((0, .42, 0), (3.6, .22, 3.6), 'coolerbeige', bev=.03, skip='y', dens=.6); s.box((0, 3.62, 0), (3.6, .24, 3.6), 'coolerbeige', bev=.05, skip='y')
    for x in (-1, 1):
        for z in (-1, 1): s.box((x * 1.66, 2.0, z * 1.66), (.24, 3.0, .24), 'coolerbeige', skip='yY', share='cp')
    for a in (0, 90, 180): R = ry(a); q = Shape(A); q.box((0, 2.0, 1.66), (3.1, 3.0, .08), 'coolerlouver', skip='zxXyY', share='lv'); s.join(q, (0, 0, 0), R)
    s.box((-1.66, 2.0, 0), (.08, 3.0, 3.1), 'coolerbeige', skip='XyYzZ'); s.loft([ring(rect(-.75, -.75, .75, .75), p, ry(-90) @ rx(e)) for p, e in (((-1.68, 2.0, 0), 0), ((-2.3, 2.0, 0), 0), ((-2.75, 1.80, 0), 30), ((-3.0, 1.35, 0), 60), ((-3.05, .8, 0), 90), ((-3.05, .02, 0), 90))], 'ductgalv', caps=''); s.tube(bez([(1.5, .5, 1.9), (2.1, .3, 2.2), (2.2, .05, 1.0), (2.4, .05, -.6)], 3), .05, 'rubber', n=5, sw=True)
    b.model('Rf_Cooler', {'Cooler': Part(s, S1)}, 'roof', 'swamp cooler, the big box of every hot border town; duct goes into the roof at -x', collide=[((0, 1.87, 0), (3.6, 3.74, 3.6), 0), ((-2.8, 1.2, 0), (1.6, 2.4, 1.5), 0)], spots={'hum': (0, 2, 0)}, kind='metal', cover=True)


def gas(b):
    s = A.unit('gas', ground=0, w=.95, reach=2); r_, L, y = .98, 4.7, 1.55; s.lathe((-L / 2, y, 0), [(0, 0), (.45, .07), (.80, .24), (.98, .52), (.98, L - .52), (.80, L - .24), (.45, L - .07), (0, L)], 'gaswhite', n=20, axis='x', sym=2, cut=60); [s.prism([(-.72, 0), (.72, 0), (.60, .9), (-.60, .9)], -.09, .09, 'concrete2', plane='zy', at=(x, 0, 0), bev=.02, share='sd') for x in (-1.45, 1.45)]; s.lathe((0, y + .92, 0), [(.40, 0), (.40, .34), (.34, .42), (0, .46)], 'gaswhite', n=14); s.tube([(.3, y + 1.15, 0), (.8, y + 1.15, .4), (.8, .15, 1.15), (.8, .10, 2.0)], .04, 'copper_', n=5, sw=True); c = Can(200, 130); c.poly([(100, 8), (190, 65), (100, 122), (10, 65)], (190, 62, 40, 255)); c.poly([(100, 20), (170, 65), (100, 110), (30, 65)], (214, 208, 192, 255)); c.poly([(100, 34), (116, 58), (112, 84), (100, 92), (88, 84), (84, 62)], (190, 62, 40, 255)); [A.decal(s, c.out(), (-1.1, y + .15, sg * .97), (sg, 0, 0), (0, 1, 0), (1.0, .65), depth=.12, side=.3) for sg in (-1, 1)]
    b.model('Rf_GasTank', {'Tank': Part(s, S1)}, 'roof', 'house gas tank, 2.5 high', collide=[((0, 1.5, 0), (4.6, 2.1, 1.9), 0), ((0, 2.6, 0), (.8, .8, .8), 0)], kind='metal', cover=True); s = A.unit('bottle', ground=0, w=1.0, reach=1); s.lathe((0, 0, 0), [(.42, 0), (.44, .14), (.50, .20), (.50, 2.5), (.38, 2.86), (.14, 3.0), (.14, 3.14), (0, 3.14)], 'gaswhite', n=14); s.lathe((0, 2.78, 0), [(.40, 0), (.40, .50), (.37, .50), (.37, 0)], 'gaswhite', n=12, sw=True, arc=250); b.model('Rf_GasBottle', {'Bottle': Part(s, S1)}, 'roof', 'tall gas bottle', collide=[((0, 1.6, 0), (1.0, 3.2, 1.0), 0)], kind='metal')


add('copper_', col=(150, 96, 62), rough=.5, grime=.5, drip=0, dust=0)


def sun(b):
    s = B_.unit('heater', ground=0, w=.9, reach=2); s.lathe((-2.7, 3.7, -1.35), [(0, 0), (.70, .03), (.78, .10), (.78, 5.3), (.70, 5.37), (0, 5.4)], 'gaswhite', n=16, axis='x', sym=2, cut=60)
    for i in range(14): x = -2.35 + i * .36; s.cyl((x, 3.35, -.95), (x, .42, 1.95), .105, 'tubeglass', n=7, share='tb', caps='b', dens=.7)
    for x in (-2.55, 2.55): s.tube([(x, 0, 1.95), (x, 3.0, -1.15), (x, 0, -1.6)], .055, 'alu', n=5, share='hf'); s.tube([(x, .9, 1.05), (x, .9, -1.45)], .045, 'alu', n=4, sw=True)
    s.box((0, .42, 2.0), (5.3, .14, .16), 'alu', bev=.01); s.box((0, 1.9, .55), (5.3, .08, .10), 'alu', sw=True); b.model('Rf_SolarHeater', {'Heater': Part(s, S2)}, 'roof', 'water heater with glass tubes, front +z', collide=[((0, 3.7, -1.35), (5.4, 1.6, 1.6), 0), ((0, 1.7, .4), (5.2, 3.0, 1.6), 0)], kind='glass', cover=True)
    s = B_.unit('panel', ground=0, w=.9, reach=2); R = rx(-62); C = np.array([0, 1.95, 0])
    for sg in (-1, 1): q = Shape(B_); q.box((0, 0, 0), (3.1, 5.0, .02), 'cells', skip='xXyYz', share='cel'); q.box((0, 0, -.06), (3.1, 5.0, .02), 'alu', skip='xXyYZ', share='celb', dens=.3); [q.box((e * 1.58, 0, -.02), (.08, 5.12, .14), 'alu', share='fr', dens=.6) for e in (-1, 1)]; [q.box((0, e * 2.53, -.02), (3.1, .08, .14), 'alu', share='fs', dens=.6) for e in (-1, 1)]; s.join(q, (sg * 1.68, 1.95, 0), R)
    for x in (-3.0, 0, 3.0): s.tube([(x, .05, 2.2), (x, 3.05, -2.05), (x, .05, -2.05), (x, .05, 2.2)], .05, 'alu', n=4, sw=True); s.box((x, .12, -2.05), (.5, .24, .5), 'block', skip='y', share='bk'); s.box((x, .12, 2.2), (.5, .24, .5), 'block', skip='y', share='bk')
    b.model('Rf_SolarPanel', {'Panels': Part(s, S2)}, 'roof', 'two panels on a frame, front +z', collide=[((0, 1.5, -.2), (6.6, 2.9, 1.6), 0)], kind='glass')


add('tubeglass', col=(28, 30, 40), rough=.12, grime=.2, drip=0, dust=.55, wear=0)


# ================================================================ signals
def signals(b):
    s = B_.unit('antenna', ground=0, w=.9, reach=1); s.lathe((0, 0, 0), [(.30, 0), (.30, .06), (.07, .14)], 'galv', n=10, sw=True); s.cyl((0, .1, 0), (0, 9.6, 0), .055, 'galv', n=6, vs=1) if False else s.tube([(0, .1, 0), (.03, 5, 0), (0, 9.6, 0)], .055, 'galv', n=6, dens=.5); s.tube([(-2.3, 8.7, 0), (2.4, 9.0, 0)], .04, 'alu', n=4, dens=.6)
    for i in range(9): x = -2.1 + i * .54; L = 1.75 - .10 * i; y = 8.72 + (x + 2.1) * .064; s.tube([(x, y, -L), (x, y, L if i != 5 else L * .3)], .022, 'alu', n=4, sw=True)
    s.tube([(-.6, 9.35, -.5), (-.6, 9.5, 0), (-.6, 9.35, .5)], .022, 'alu', n=4, sw=True); [s.tube([(0, 7.6, 0), (4.2 * cos(a), .05, 4.2 * sin(a))], .016, 'galv', n=3, sw=True, caps=False) for a in (.5, 2.6, 4.7)]; s.tube(bez([(.06, 8.6, .04), (.12, 6, .05), (.08, 3, .06), (.2, .1, .1), (1.6, .04, .6)], 4), .022, 'rubber', n=4, sw=True, caps=False); b.model('Rf_Antenna', {'Antenna': Part(s, S2)}, 'roof', 'TV antenna with three wires, one rod is broken off', collide=[((0, 4.8, 0), (.2, 9.6, .2), 0)], kind='metal')
    s = B_.unit('dish', w=.9, ground=None, reach=1.5); R_ = 3.5
    def bowl(u, v): a = 2 * pi * u; r = R_ * v; return (r * cos(a), .20 * r * r / R_ * 1.15 / 1, r * sin(a))
    s.grid(lambda u, v: bowl(1 - u, .12 + .88 * v), 24, 5, 'meshrust', two=True, thick=.05, dens=.62, back='meshrust'); [s.tube([bowl(i / 12, .1 + .18 * k) for k in range(6)], .035, 'galv', n=3, sw=True, caps=False) for i in range(12)]; s.tube([bowl(i / 24, 1) for i in range(24)], .05, 'galv', n=4, closed=True, sw=True); [s.tube([bowl(i / 3 + .08, 1), (0, 3.1, 0)], .035, 'galv', n=4, sw=True) for i in range(3)]; s.cyl((0, 2.75, 0), (0, 3.35, 0), .20, 'steelwhite', n=10); d = Shape(B_); d.join(s, (0, 5.1, .55), rx(52)); p = B_.unit('dishpost', ground=0, w=.9); p.cyl((0, 0, 0), (0, 4.8, 0), .24, 'steelwhite', n=10, dens=.7); p.box((0, .06, 0), (1.5, .12, 1.5), 'steel', bev=.02, skip='y'); p.box((0, 4.75, .2), (.5, .5, .9), 'steel', bev=.03, rot=rx(20)); [p.tube([(0, 2.8, 0), (1.5 * cos(a), .1, 1.5 * sin(a))], .06, 'steelwhite', n=5, sw=True) for a in (.6, 2.7, 4.8)]
    b.model('Rf_DishBig', {'Dish': Part(d, S2), 'Post': Part(p, S2)}, 'roof', 'old wire dish out of the eighties, 7 wide, looks to +z and up', collide=[((0, 2.4, 0), (.6, 4.8, .6), 0), ((0, 5.4, .8), (6.4, 5.0, 1.6), 0)], hinges={'Dish': {'at': [0, 4.8, .2], 'axis': 'y', 'min': -60, 'max': 60}}, kind='metal'); s = B_.unit('dish2', w=1.0, reach=1)
    s.lathe((0, 0, 0), [(0, -.04), (.45, .02), (.80, .16), (.97, .30), (.95, .32), (.80, .20), (.45, .06), (0, 0)], 'dishgrey', n=18, axis='z', cut=170); d = B_.units['dish2_'] = Shape(B_); d.join(s, (0, 2.0, .35), rx(-34) @ ry(8), (1, 1.1, 1)); d.tube([(0, 1.15, .45), (0, 1.35, 1.25), (0, 1.95, 1.55)], .035, 'galv', n=5, sw=True); d.box((0, 2.0, 1.55), (.16, .16, .34), 'dishgrey', bev=.02, rot=rx(-30), sw=True); d.tube([(0, 0, 0), (0, 1.5, 0), (0, 1.95, .22)], .06, 'galv', n=6, sw=True); d.box((0, .04, 0), (.7, .08, .7), 'galv', skip='y', sw=True); b.model('Rf_DishSmall', {'Dish': Part(d, S2)}, 'roof', 'small dish', kind='metal', tags=['breakable'])


# ================================================================ ways over the gaps
def ways(b):
    s = B_.unit('planks', w=.95, reach=.8)
    for i, (z, L, y) in enumerate(((-.93, 12.6, 0), (0, 12.2, .02), (.93, 12.8, .01))): s.box((.1 * (i - 1), y + .09, z), (L, .17, .86), 'deckplank', bev=.015, rot=rz((-.35, .2, .1)[i]) @ ry((.5, -.4, .3)[i]), share='dk%d' % i, dens=.8)
    [s.box((x, .24, 0), (.26, .12, 2.7), 'deckplank', bev=.01, share='cr') for x in (-4.9, 4.7)]; b.model('Rf_PlankBridge', {'Planks': Part(s, S2)}, 'ways', 'three scaffold planks over a gap up to 11 wide, y 0 = roof edge', collide=[((0, .09, 0), (12.4, .18, 2.72), 0)], kind='wood')
    s = B_.unit('ladder', w=.95, reach=.8); L = 11.8; [s.tube([(-L / 2, 0, z), (L / 2, 0, z)], .085, 'loftwood', n=5, share='ls') for z in (-.72, .72)]; [s.tube([(-L / 2 + .45 + i * .95, 0, -.78), (-L / 2 + .45 + i * .95, 0, .78)], .055, 'loftwood', n=5, share='rung') for i in range(12)]; w = Shape(B_); w.join(s, (0, .09, 0)); w.box((.2, .24, .05), (12.0, .13, .82), 'deckplank', bev=.012, share='dk1', dens=.8); b.model('Rf_LadderBridge', {'Bridge': Part(w, S2)}, 'ways', 'ladder with one plank on it, laid across: narrow way for the chase, 12 long', collide=[((0, .16, 0), (11.8, .30, 1.7), 0)], kind='wood')
    q = Shape(B_); q.join(s, (0, 0, 0), rz(90)); v = Shape(B_); v.join(q, (0, L / 2, 0)); b.model('Rf_LadderWood', {'Ladder': Part(v, S2)}, 'ways', 'home made ladder, 11.8 long, stands upright; lean it by hand', collide=[((0, L / 2, 0), (1.7, L, .3), 0)], kind='wood') if False else None; r = Shape(B_); r.join(s, (0, L / 2, 0), rz(90) @ rx(90)); b.model('Rf_LadderWood', {'Ladder': Part(r, S2)}, 'ways', 'home made ladder, 11.8 long, upright, seen from +z; lean it with a turn about x', collide=[((0, L / 2, 0), (1.7, L, .25), 0)], kind='wood')
    s = B_.unit('wallladder', w=.9, reach=1); H = 11.6; [s.box((x, H / 2 - .3 + .3, .62), (.10, H, .16), 'galv', share='wl', dens=.6, skip='') for x in (-.72, .72)]; [s.tube([(-.72, .5 + i * .84, .62), (.72, .5 + i * .84, .62)], .045, 'galv', n=5, sw=True) for i in range(13)]; [s.box((x, y, .30), (.09, .09, .62), 'galv', sw=True) for x in (-.72, .72) for y in (.9, 5.0, 9.2)]
    for i in range(5): y = 4.6 + i * 1.6; s.tube([(-.72, y, .66), (-1.0, y, 1.5), (-.62, y, 2.3), (0, y, 2.55), (.62, y, 2.3), (1.0, y, 1.5), (.72, y, .66)], .035, 'galv', n=4, sw=True)
    [s.box((x, 7.9, z), (.05, 6.8, .07), 'galv', sw=True) for x, z in ((-1.0, 1.5), (0, 2.55), (1.0, 1.5))]; b.model('Rf_LadderWall', {'Ladder': Part(s, S2)}, 'ways', 'steel ladder on a wall with cage, 11.6 high, wall at z 0', pivot='wall, foot, middle', collide=[((0, 5.8, .62), (1.6, 11.6, .2), 0)], kind='metal')
    s = B_.unit('scaffold', ground=0, w=.9, reach=2); W, D, H = 7.6, 3.6, 7.6
    for x in (-W / 2, W / 2):
        for z in (-D / 2, D / 2): s.cyl((x, .12, z), (x, H, z), .085, 'scaf', n=6, caps='b', share='sl'); s.box((x, .06, z), (.5, .12, .5), 'steel', skip='y', share='sf')
        [s.tube([(x, y, -D / 2), (x, y, D / 2)], .065, 'scaf', n=5, share='sx', caps=False) for y in (1.0, 2.6, 4.2, 5.8, 7.4)]
    for z in (-D / 2, D / 2): s.tube([(-W / 2, .9, z), (W / 2, 6.9, z)], .05, 'scaf', n=5, share='sd', caps=False); s.tube([(-W / 2, 6.9, z), (W / 2, .9, z)], .05, 'scaf', n=5, share='sd', caps=False)
    [s.box((0, H - .06, -1.2 + i * .82), (W + .8, .15, .78), 'deckplank', bev=.012, share='dk%d' % (i % 3), dens=.8) for i in range(4)]; b.model('Rf_Scaffold', {'Scaffold': Part(s, S2)}, 'ways', 'one bay, 7.6 high, stacks on itself; planks on top at y 7.6', collide=[((0, H - .06, 0), (8.4, .18, 3.4), 0)] + [((x, H / 2, z), (.2, H, .2), 0) for x in (-W / 2, W / 2) for z in (-D / 2, D / 2)], kind='metal')


# ================================================================ houses on the roof
def houses(b):
    W, D, H = 6.6, 7.6, 8.9; w = Shape(); hole = rect(-2.25, .0005, 2.25, 7.5); X = W / 2; face_(w, rect(-X, 0, X, H), [hole], z=D / 2); rev_(w, rect(-2.25, 0, 2.25, 7.5), .55, z=D / 2, skip=(0,))
    def side(x, yaw, L, holes=()): q = Shape(); face_(q, rect(-L / 2, 0, L / 2, H), holes); [rev_(q, h, .5) for h in holes]; w.join(q, x, ry(yaw))
    side((0, 0, -D / 2), 180, W); side((X, 0, 0), 90, D, [rect(-1.0, 5.4, 1.0, 6.9)]); side((-X, 0, 0), -90, D); t = A.unit('hut', ground=0, w=.9, reach=2.5); t.box((0, H + .16, .1), (W + 1.0, .36, D + 1.0), 'concrete2', bev=.04, dens=.5); t.box((0, .10, D / 2 + .30), (5.0, .20, 1.3), 'concrete2', bev=.03, skip='y'); [t.box((sg * 2.33, 3.75, D / 2 - .10), (.16, 7.5, .34), 'steelgreen', skip='yY', share='jm') for sg in (-1, 1)]; t.box((0, 7.42, D / 2 - .10), (4.5, .16, .34), 'steelgreen', skip='xX'); [t.box((X - .32, 5.62 + i * .32, 0), (.05, .26, 1.96), 'frost_', rot=rz(28), share='fl') for i in range(4)]; t.box((0, 3.75, D / 2 - .54), (4.5, 7.5, .02), 'black', skip='zxXyY', sw=True); t.tube([(-1.6, 8.0, D / 2), (-1.6, 8.0, D / 2 + .5), (-1.6, 7.86, D / 2 + .62)], .04, 'galv', n=5, sw=True); t.lathe((-1.6, 7.55, D / 2 + .62), [(.42, 0), (.30, .16), (.10, .28), (0, .30)], 'steelgreen', n=12, sw=True); [t.cyl((x, H + .3, z), (x + .03, H + .3 + h, z), .045, 'rebar_', n=5, sw=True) for x, z, h in ((-2.8, -3.2, 1.7), (-2.5, -3.3, 1.4), (2.6, -3.2, 1.6), (2.9, -3.0, 1.9))]
    g = Shape(A); g.ball((-1.6, 7.50, D / 2 + .62), .13, 'bulbglass', n=8, m=6, sw=True); d = A.unit('hutdoor', ground=0, w=.95, reach=1.5); d.box((2.20, 3.70, 0), (4.36, 7.36, .14), 'steelgreen', bev=.012, skip='z'); d.box((2.20, 3.70, -.06), (4.36, 7.36, .02), 'steelgreen', skip='ZxXyY', dens=.35); [d.box((2.20, y, .09), (4.0, .14, .06), 'steelgreen', skip='z', share='st') for y in (.8, 3.7, 6.6)]; [d.box((x, 3.7, .09), (.14, 5.8, .06), 'steelgreen', skip='zyY', share='su') for x in (.30, 4.10)]; d.box((4.0, 3.4, .16), (.12, .55, .16), 'galv', sw=True); d.box((3.7, 4.1, .10), (.5, .3, .08), 'galv', sw=True); q = Shape(A); q.join(d, (-2.18, .06, D / 2 - .12))
    b.model('Rf_StairHouse', {'Wall': Part(w, PL, uv=uvd), 'Trim': Part(t, S1), 'Door': Part(q, S1), 'Bulb': Part(g, None, color=(236, 228, 204), rough=.2, material='SmoothPlastic')}, 'roof', 'little house over the stairs with a door 4.5 x 7.5. Wall takes the tint of the house', collide=[((0, H / 2, -D / 2 + .3), (W, H, .6), 0), ((X - .3, H / 2, 0), (.6, H, D), 0), ((-X + .3, H / 2, 0), (.6, H, D), 0), ((-2.78, H / 2, D / 2 - .3), (1.05, H, .6), 0), ((2.78, H / 2, D / 2 - .3), (1.05, H, .6), 0), ((0, 8.2, D / 2 - .3), (4.5, 1.4, .6), 0), ((0, H + .16, .1), (7.6, .4, 8.6), 0)], hinges={'Door': {'at': [-2.18, 0, D / 2 - .12], 'axis': 'y', 'closed': 0, 'open': -105}}, lights=[{'at': [-1.6, 7.4, D / 2 + .62], 'kind': 'Point', 'color': [255, 210, 150], 'range': 18, 'when': 'night'}], kind='stone', cover=True)
    # pigeon loft out of doors and boards that were left over
    s = A.unit('loft', ground=0, w=.92, reach=2); W, D, H, y0 = 6.4, 3.8, 6.6, 1.2; [s.box((x, .6, z), (.32, 1.2, .32), 'block', skip='yY', share='lp') for x in (-2.9, 0, 2.9) for z in (-1.6, 1.6)]; s.box((0, y0 + .08, 0), (W, .16, D), 'loftwood', dens=.55); m3 = ['loftblue', 'loftgreen', 'loftwood', 'loftblue', 'loftwood', 'loftgreen']
    for i in range(6): w_ = W / 6; x = -W / 2 + w_ * (i + .5); s.box((x, y0 + .16 + 2.45, -D / 2 + .06), (w_ - .03, 4.9, .10), m3[i], skip='yY', share='bb%s' % m3[i])
    for sg in (-1, 1):
        for i in range(4): w_ = D / 4; z = -D / 2 + w_ * (i + .5); s.box((sg * (W / 2 - .05), y0 + .16 + 2.45, z), (.10, 4.9, w_ - .03), m3[(i + 2) % 6], skip='yY', share='ss%s' % m3[(i + 2) % 6])
    s.box((-2.2, y0 + 2.61, D / 2 - .05), (2.0, 4.9, .10), 'loftgreen', skip='yY'); s.box((1.0, y0 + .75, D / 2 - .05), (4.4, 1.2, .10), 'loftwood', skip=''); s.box((1.0, y0 + 4.75, D / 2 - .05), (4.4, .66, .10), 'loftwood'); [s.box((-1.05 + i * .305, y0 + 2.85, D / 2 - .05), (.05, 3.1, .05), 'loftwood', skip='yY', sw=True) for i in range(14)]; s.box((1.0, y0 + 1.42, D / 2 + .45), (4.4, .09, 1.0), 'loftblue', bev=.01); [s.box((x, y0 + 1.15, D / 2 + .4), (.10, .5, .7), 'loftwood', rot=rx(-32), sw=True) for x in (-.9, 2.9)]
    s.box((0, H - .22, .10), (W + .9, .12, D + 1.1), 'corru_', rot=rx(7), dens=.6); [s.box((-2.2 + 1.45 * i, y0 + 2.0 + 1.35 * j, -D / 2 + .55), (1.40, 1.25, .9), 'loftwood', mats={'Z': 'nest'}, share='nst', dens=.8) for i in range(4) for j in range(3)] if False else [s.box((.6, y0 + .9 + 1.3 * j, -D / 2 + .55), (4.8, .07, .95), 'loftwood', share='nsh', dens=.7) for j in range(4)]; [s.box((-1.75 + 1.2 * i, y0 + 2.85, -D / 2 + .55), (.06, 4.0, .95), 'loftwood', skip='yY', share='nsv', dens=.7) for i in range(5)]; s.box((0, y0 + .17, 0), (W - .3, .02, D - .3), 'dirtfloor', skip='yxXzZ', dens=.6)
    b.model('Rf_PigeonLoft', {'Loft': Part(s, S1)}, 'roof', 'pigeon loft out of old doors, landing board in front (+z)', collide=[((0, 3.8, -1.75), (6.4, 5.2, .3), 0), ((-3.1, 3.8, 0), (.2, 5.2, 3.8), 0), ((3.1, 3.8, 0), (.2, 5.2, 3.8), 0), ((0, 3.8, 1.85), (6.4, 5.2, .15), 0), ((0, .7, 0), (6.4, 1.4, 3.8), 0), ((0, 6.4, .1), (7.2, .3, 4.8), 0)], spots={'bird1': (-.4, y0 + 1.47, D / 2 + .5), 'bird2': (1.2, y0 + 1.47, D / 2 + .6), 'bird3': (2.5, y0 + 1.47, D / 2 + .4), 'sound': (0, 3.6, 0)}, kind='wood', cover=True)
    # light from above
    s = A.unit('sky', ground=0, w=.95, reach=1.5); W, D = 6.4, 4.4; w = Shape(A); [s.box((0, .5, sg * (D / 2 - .15)), (W, 1.0, .30), 'concrete2', bev=.03, skip='y', share='sk1') for sg in (-1, 1)]; [s.box((sg * (W / 2 - .15), .5, 0), (.30, 1.0, D - .6), 'concrete2', bev=.03, skip='yzZ', share='sk2') for sg in (-1, 1)]; rid = 2.15; a = math.degrees(math.atan2(rid - 1.0, D / 2 - .1)); L = hyp(rid - 1.0, D / 2 - .1); s.box((0, rid + .03, 0), (W - .1, .12, .20), 'steelgreen', bev=.01)
    for sg in (-1, 1): [s.box((-W / 2 + .12 + i * (W - .24) / 5, (rid + 1.0) / 2 + .02, sg * (D / 4 - .02)), (.09, .12, L), 'steelgreen', rot=rx(sg * a), share='skb', dens=.8) for i in range(6)]
    [s.prism([(-D / 2 + .12, 1.0), (D / 2 - .12, 1.0), (0, rid)], sg * (W / 2 - .12) - .03, sg * (W / 2 - .12) + .03, 'wireglass', plane='zy', share='gab') for sg in (-1, 1)]; parts = {'Frame': Part(s, S1)}
    for k, sg in enumerate((-1, 1)):
        for i in range(5): x0 = -W / 2 + .12 + i * (W - .24) / 5; x1 = x0 + (W - .24) / 5; q = Shape(A); p = [(x0, 1.03, sg * (D / 2 - .12)), (x1, 1.03, sg * (D / 2 - .12)), (x1, rid, 0), (x0, rid, 0)]; p = p if sg > 0 else [p[1], p[0], p[3], p[2]]; q.poly(p, 'wireglass', two=True, share='pane'); A.units['pane%d%d' % (k, i)] = q; parts['Glass%d' % (k * 5 + i + 1)] = Part(q, S1)
    b.model('Rf_Skylight', parts, 'roof', 'roof light with ten wired panes, every pane is an own mesh and can break', collide=[((0, .5, 0), (6.4, 1.0, 4.4), 0), ((0, 1.5, 0), (6.2, 1.0, 2.4), 0)], kind='glass', tags=['breakable'])
    s = A.unit('dome', ground=0, w=.95, reach=1); [s.box((0, .4, sg * 1.45), (3.2, .8, .30), 'concrete2', bev=.03, skip='y', share='dm1') for sg in (-1, 1)]; [s.box((sg * 1.45, .4, 0), (.30, .8, 2.6), 'concrete2', bev=.03, skip='yzZ', share='dm2') for sg in (-1, 1)]; g = Shape(A); f = lambda u, v: ((u - .5) * 3.0, .82 + .85 * (max(0, sin(pi * u) * sin(pi * v))) ** .55, (.5 - v) * 3.0); g.grid(f, 8, 8, 'domeglass', two=True); A.units['domeg'] = g; b.model('Rf_Dome', {'Frame': Part(s, S1), 'Glass': Part(g, S1)}, 'roof', 'milky plastic dome over a bath', collide=[((0, .8, 0), (3.2, 1.6, 3.2), 0)], kind='plastic')


add('steelgreen', col=(70, 92, 80), rough=.5, rust=.36, wear=.45, wearcol=(122, 112, 98), weard=.03, grime=.5, drip=.5, dust=.25, foot=.7); add('frost_', col=(150, 166, 164), rough=.35, grime=.5, drip=.4, dust=.2); add('rebar_', col=(112, 66, 42), rough=.8, rust=.85, grime=.4, drip=0, dust=.1); add('corru_', col=(150, 152, 148), rough=.5, rust=.5, grime=.5, drip=.5, dust=.4, layers=(ribs(0, .36, .05, dark=.3),)); add('domeglass', col=(196, 194, 180), rough=.4, grime=.4, drip=.5, dust=.6)


# ================================================================ washing, pipes, stones, board
def rest(b):
    s = A.unit('sink', ground=0, w=1.0, reach=1.2); s.box((0, 1.30, 0), (3.6, 2.60, 1.9), 'concrete2', bev=.04, skip='Yy'); s.plate([(-1.8, -.95), (1.8, -.95), (1.8, .95), (-1.8, .95)], [[(-1.6, -.75), (.1, -.75), (.1, .75), (-1.6, .75)]], 2.60, 'concrete2'); s.pit([(-1.6, -.75), (.1, -.75), (.1, .75), (-1.6, .75)], 2.60, 1.2, 'concrete2', 'concrete2'); s.grid(lambda u, v: (.22 + u * 1.45, 2.64 + .05 * abs(sin(u * 22)), .75 - v * 1.5), 14, 1, 'concrete2'); s.tube([(-.75, 2.5, -.95), (-.75, 3.5, -.95), (-.75, 3.5, -.5), (-.75, 3.3, -.45)], .06, 'galv', n=6, sw=True); s.box((-.75, 3.62, -.7), (.30, .05, .08), 'galv', sw=True); s.box((1.35, 2.74, -.6), (.42, .16, .24), 'soap', bev=.03, sw=True); s.lathe((2.35, 0, .3), [(.38, 0), (.40, .04), (.50, .95), (.54, 1.0), (.47, .97), (.44, .7), (0, .7)], 'pvcwhite', n=12); b.model('Rf_WashSink', {'Sink': Part(s, S1)}, 'roof', 'concrete sink with washboard and a bucket, 2.6 high', collide=[((0, 1.3, 0), (3.6, 2.6, 1.9), 0)], spots={'drip': (-.75, 3.25, -.45)}, kind='stone', cover=True)
    k = Shape(A, 'blk', 1.0); k.box((0, .33, 0), (1.32, .64, .66), 'concrete2', bev=.02, share='blk', skip=''); st = A.unit('blocks', ground=0, w=.95, reach=1.5); r = random.Random(4)
    for y in range(5):
        for z in range(3):
            for x in range(3):
                if y == 4 and (x + z > 2 or r.random() < .35): continue
                if 0 < y < 4 and z == 1 and x == 1: continue
                a = 90 if (y % 2) and False else 0; st.join(k, ((x - 1) * 1.36 + r.uniform(-.03, .03), y * .655, (z - 1) * .72 + r.uniform(-.03, .03)), ry(r.uniform(-2, 2)))
    st.join(k, (2.7, 0, .5), ry(38)); st.join(k, (2.55, 0, -.75), ry(-70) @ rx(90)) if False else None; b.model('Rf_BlockStack', {'Blocks': Part(st, S1)}, 'roof', 'blocks for the floor that was never built, 2.7 to 3.3 high', collide=[((0, 1.35, 0), (4.1, 2.65, 2.1), 0), ((-.6, 2.95, -.3), (2.6, .65, 1.4), 0)], kind='stone', cover=True)
    s = A.unit('column', ground=0, w=.95, reach=1.2); s.box((0, .85, 0), (1.05, 1.7, 1.05), 'concrete2', bev=.04, skip='y'); [s.tube([(x, 1.6, z), (x + .02, 3.4, z), (x + bx, 4.7 + 4 * abs(bx), z + bz)], .05, 'rebar_', n=5, share='rb') for x, z, bx, bz in ((-.34, -.34, -.06, -.02), (.34, -.34, .04, .05), (.34, .34, .32, .06), (-.34, .34, -.02, .08))]; [s.tube([(-.38, y, -.38), (.38, y, -.38), (.38, y, .38), (-.38, y, .38)], .028, 'rebar_', n=4, closed=True, sw=True) for y in (2.0, 2.7, 3.4)]; b.model('Rf_RebarColumn', {'Column': Part(s, S1)}, 'roof', 'stump of a column with iron rods: the owner hopes for a second floor', collide=[((0, .85, 0), (1.05, 1.7, 1.05), 0)], kind='stone')
    s = B_.unit('dryrack', ground=0, w=.9, reach=1.5); [s.cyl((x, 0, 0), (x, 7.4, 0), .10, 'galv', n=7, caps='b', share='dp') for x in (-7, 7)]; [s.box((x, 7.0, 0), (.14, .14, 4.4), 'galv', share='dq') for x in (-7, 7)]; [s.box((x, .10, 0), (.9, .20, .9), 'concrete2_', skip='y', share='dz') for x in (-7, 7)]; [s.tube([(-7, 7.05, z), (0, 6.72, z), (7, 7.05, z)], .022, 'galv', n=4, sw=True, caps=False) for z in (-1.9, 0, 1.9)]; b.model('Rf_DryRack', {'Rack': Part(s, S2)}, 'roof', 'two posts with three lines, 14 wide: hang Sq_WashLineSheets on spots.line1 to line3', collide=[((-7, 3.7, 0), (.3, 7.4, .3), 0), ((7, 3.7, 0), (.3, 7.4, .3), 0)], spots={'line1': (0, 7.0, -1.9), 'line2': (0, 7.0, 0), 'line3': (0, 7.0, 1.9)}, kind='metal')
    s = B_.unit('pipes', ground=0, w=.95, reach=1); s.tube([(-5, .42, 0), (5, .42, 0)], .20, 'pvcwhite', n=8, caps=False, vs=1.5); s.tube([(-5, .34, .52), (5, .34, .52)], .11, 'lead', n=7, caps=False, vs=1.5); s.tube([(-5, .30, .84), (5, .30, .84)], .07, 'copper_', n=6, caps=False, sw=True); [s.box((x, .11, .4), (.34, .22, 1.5), 'concrete2_', skip='y', share='ps') for x in (-3.6, 0, 3.6)]; [s.lathe((x, .42, 0), [(.20, 0), (.26, .02), (.26, .30), (.20, .32)], 'pvcwhite', n=8, axis='x', sw=True) for x in (-1.8, 2.6)]; b.model('Rf_Pipes', {'Pipes': Part(s, S2)}, 'roof', 'three pipes along x, 10 long, fit to each other', collide=[((0, .32, .3), (10, .64, 1.2), 0)], kind='metal')
    s = B_.unit('pipecorner', ground=0, w=.95, reach=1); s.tube([(-2, .42, 0), (-.35, .42, 0), (-.10, .52, 0), (0, .8, 0), (0, 3.4, 0), (.14, 3.75, 0), (.45, 3.88, 0), (.78, 3.72, 0), (.86, 3.35, 0)], .20, 'pvcwhite', n=8, dens=.9); s.tube([(-2, .34, .52), (1.2, .34, .52), (1.35, .50, .52), (1.35, 1.6, .52)], .11, 'lead', n=7); s.lathe((1.35, 1.35, .62), [(0, 0), (.26, 0), (.26, .05), (.05, .06), (.05, .10), (0, .10)], 'redwheel', n=12, axis='z', sw=True); b.model('Rf_PipeVent', {'Pipes': Part(s, S2)}, 'roof', 'end of the pipes: vent with a goose neck, valve', collide=[((0, 2.0, 0), (.5, 4.0, .5), 0), ((-.6, .3, .3), (3.0, .6, 1.0), 0)], kind='metal')
    s = B_.unit('turb', ground=0, w=.95, reach=1); s.lathe((0, 0, 0), [(.95, 0), (.95, .10), (.62, .30), (.60, 1.3), (.70, 1.36), (.70, 1.44)], 'ductgalv_', n=16, sym=2); h = B_.unit('turbh', w=1.0, reach=.6); h.lathe((0, 0, 0), [(.68, 0), (.70, .06), (.50, .10)], 'alu', n=14, sw=True); h.lathe((0, 1.14, 0), [(.46, 0), (.30, .12), (0, .18)], 'alu', n=14, sw=True)
    for i in range(14):
        def fin(u, v, a0=2 * pi * i / 14): y = .06 + 1.10 * v; r = .62 + .34 * sin(pi * (v * .9 + .05)) - .10 * u; a = a0 + u * .52; return (r * cos(a), y, -r * sin(a))
        h.grid(fin, 1, 4, 'alu', two=True, share='fin')
    hh = Shape(B_); hh.join(h, (0, 1.42, 0)); b.model('Rf_VentTurbine', {'Base': Part(s, S2), 'Head': Part(hh, S2)}, 'roof', 'wind vent, Head turns all the time', hinges={'Head': {'at': [0, 1.42, 0], 'axis': 'y', 'free': True, 'speed': 160}}, collide=[((0, 1.4, 0), (1.7, 2.8, 1.7), 0)], kind='metal', attrs={'spin': 160})
    s = B_.unit('board', ground=0, w=.80, reach=2.5); W, H0, H1 = 19.4, 4.2, 14.6; [s.box((x, H1 / 2, -.35), (.34, H1, .34), 'steelwhite', skip='yY', share='bp', dens=.6) for x in (-8.1, -2.7, 2.7, 8.1)]; [s.box((x, 4.4, -2.5), (.22, 10.0, .22), 'steelwhite', rot=rx(26), share='bs', dens=.5) for x in (-8.1, -2.7, 2.7, 8.1)]; [s.box((0, y, -.12), (W, .24, .20), 'steelwhite', share='bh', dens=.5) for y in (H0 + .5, 7.6, 10.6, H1 - .5)]
    for i in range(3): x = -5.4 + 5.4 * i; s.box((x, 9.4, -.36), (7.9, .12, .12), 'steelwhite', rot=rz(44 if i % 2 else -44), share='bd', dens=.5)
    s.box((0, H0 - .3, -1.4), (W, .14, 1.9), 'deckplank_', dens=.45); s.tube([(-W / 2, H0 + 2.8, -2.3), (W / 2, H0 + 2.8, -2.3)], .05, 'steelwhite', n=4, sw=True); [s.box((x, H0 + 1.25, -2.3), (.08, 3.1, .08), 'steelwhite', sw=True) for x in np.linspace(-W / 2 + .1, W / 2 - .1, 7)]; f = Shape(B_, 'front', .46); [None for _ in ()]; [s.grid(lambda u, v, o=o: ((.5 - u) * W / 2 + o, H0 + v * (H1 - H0), .0), 1, 1, 'boardback', dens=.62, share='bback') for o in (-W / 4, W / 4)]; f.grid(lambda u, v: ((u - .5) * W, H0 + v * (H1 - H0), .10), 1, 1, 'poster'); B_.units['front'] = f; f.ground, f.reach = None, 1; [s.box((0, y, .05), (W, .12, .16), 'steelwhite', share='be', dens=.5) for y in (H0 - .04, H1 + .04)]; [s.box((sg * W / 2, (H0 + H1) / 2, .05), (.12, H1 - H0, .16), 'steelwhite', skip='yY', share='bf', dens=.5) for sg in (-1, 1)]
    b.model('Rf_Billboard', {'Frame': Part(s, S2), 'Front': Part(f, S2)}, 'roof', 'big board, one stands behind it (-z): walkway at y 4, struts, the picture on the front is bleached and has no words', collide=[((0, 9.4, 0), (19.4, 10.4, .3), 0), ((0, 3.9, -1.4), (19.4, .2, 1.9), 0)] + [((x, 2, -.35), (.4, 4, .4), 0) for x in (-8.1, -2.7, 2.7, 8.1)], kind='metal', cover=True)


like('concrete2_', 'concrete2'); like('ductgalv_', 'ductgalv'); like('deckplank_', 'deckplank'); add('redwheel', col=(140, 48, 36), rough=.5, rust=.3, grime=.4, drip=0, dust=0); add('nest', col=(60, 50, 40), rough=.9)


if __name__ == '__main__':
    b = Book('roof'); [f(b) for f in (tank, cooler, gas, sun, signals, ways, houses, rest)]; A.pack().survey(rays=28).paint(T).save(); B_.pack().survey(rays=28).paint(T).save(); b.write([A, B_])
