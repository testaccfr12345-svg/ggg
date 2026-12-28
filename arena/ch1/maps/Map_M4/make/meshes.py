#!/usr/bin/env python3
"""Paint, dirt and ceiling of the garage as few big meshes: python (bpy) meshes.py, then tools/assets.py add assets/files/M4_Marks.fbx M4_Ceil.fbx
One flat picture = one quad with a cell of the sheet M4_Paint or M4_Dirt (cells.json). Numbers of the place come out of ../layout.json."""
import json, math, random, sys
from pathlib import Path
import bpy
from mathutils import Vector as Ve
HERE = Path(__file__).resolve().parent; OUT = HERE.parents[2] / 'assets/files'; L = json.load(open(HERE.parent / 'layout.json')); C = json.load(open(HERE / 'cells.json')); R = random.Random(11)
Y = Ve((0, 1, 0)); X0, X1, Z1 = -45, 45, 110; PX, PZ = (-27, -9, 9, 27), (14, 41, 68, 95); CEIL = 11.2
sin, cos, rad = lambda a: math.sin(math.radians(a)), lambda a: math.cos(math.radians(a)), math.radians
ground = lambda x, z: 0 if z >= -10 else 15 * (-10 - z) / 60 if z > -70 else 15.0
Q = {}          # (region, sheet) -> [quads]
lay = 0


def region(p, n):
    if p.z < -1: return 'Way'
    k = 'W' if abs(n.y) < .5 else 'F' if n.y > 0 else 'C'
    if k == 'C': return 'C'
    return k + ('A' if p.x < -9.5 else 'B' if p.x < 12 else 'C') + ('1' if p.z < 55 else '2')


def quad(cell, c, u, r, w, h, flip=False, part=None):
    """cell on a plane: c = middle, u = up of the picture, r = right of it. part = (x0, x1) share of the cell"""
    tag, a, b, e, f = C[cell]; c = Ve(c); hu, hr = u * h / 2, r * w / 2
    if part: a, e = a + (e - a) * part[0], a + (e - a) * part[1]
    if flip: a, e = e, a
    p = [c - hr - hu, c + hr - hu, c + hr + hu, c - hr + hu]; uv = [(a, f), (e, f), (e, b), (a, b)]; Q.setdefault((region(c, r.cross(u)), tag), []).append((p, [(q / 1024, 1 - t / 1024) for q, t in uv]))


def floor(cell, x, z, w, h, turn=0, flip=False, part=None):
    """turn 0: read by somebody who walks to +z, 180: to -z, 90: to +x"""
    global lay; lay = (lay + 1) % 5; up = Ve((sin(turn), 0, cos(turn))); right = up.cross(Y); lift = (.018 if C[cell][0] == 'P' else .035) + lay * .0022; a, b = z - abs(up.z) * h / 2 - abs(right.z) * w / 2, z + abs(up.z) * h / 2 + abs(right.z) * w / 2
    if -70 < z < -10: s = -15 / 60; f = Ve((0, s, 1)).normalized(); fix = lambda v: Ve((v.x, 0, 0)) + f * v.z; up, right = fix(up), fix(right)
    quad(cell, (x, ground(x, z) + lift, z), up, right, w, h, flip, part)


def wall(cell, p, n, w, h, turn=0, flip=False, part=None, off=.02):
    """p = middle on the wall, n = where the wall looks"""
    n = Ve(n); right = (-n).cross(Y); up = Y * cos(turn) + right * sin(turn); right = right * cos(turn) - Y * sin(turn); global lay; lay = (lay + 1) % 5; quad(cell, Ve(p) + n * (off + lay * .002), up, right, w, h, flip, part)


def under(cell, x, z, w, h, turn=0, y=CEIL): up = Ve((sin(turn), 0, cos(turn))); quad(cell, (x, y - .02, z), up, Y.cross(up), w, h)


def number(n, put, x, w, gap=.78):     # digits side by side: put(cell, shift, width)
    t = str(n); [put('d' + q, x + (i - (len(t) - 1) / 2) * w * gap) for i, q in enumerate(t)]


def line(x0, z0, x1, z1, cell='line', w=.42):
    n = max(1, round(math.hypot(x1 - x0, z1 - z0) / 11)); t = math.degrees(math.atan2(x1 - x0, z1 - z0))
    for i in range(n): a, b = i / n, (i + 1) / n; m = (a + b) / 2; floor(cell if R.random() < .7 else 'lineb' if cell == 'line' else cell, x0 + (x1 - x0) * m, z0 + (z1 - z0) * m, math.hypot(x1 - x0, z1 - z0) / n + .02, w, t - 90, R.random() < .5)


# ------------------------------------------------------------ paint on the floor
BAY = {'HerCar': 2, 'Car5': 5, 'Car8': 8, 'Car11': 11, 'HatCar': 1, 'CarW1': 9, 'CarW2': 10, 'CarW3': 12, 'CarE1': 3, 'CarE2': 4, 'CarC1': 6, 'CarC2': 7}
for c in L['cars']:
    a = rad(c['yaw']); d = Ve((-math.sin(a), 0, -math.cos(a))); p = Ve((c['x'], 0, c['z'])) + d * 9.9; r = d.cross(Y) * -1; turn = math.degrees(math.atan2(-d.x, -d.z))     # read by somebody who comes to the nose
    if c['id'] != 'HatCar':
        side = Ve((-math.cos(math.radians(turn)), 0, math.sin(math.radians(turn))))
        number(BAY[c['id']], lambda q, s: floor(q, p.x + side.x * s, p.z + side.z * s, 2.3, 3.3, turn), 0, 2.3)
    floor('oil', c['x'] - d.x * 3.4 + R.uniform(-.7, .7), c['z'] - d.z * 3.4, 3.2, 3.0, R.uniform(0, 360))
    if R.random() < .6: floor('ring', c['x'] + d.x * 8 + R.uniform(-2, 2), c['z'] + d.z * 8, 2.6, 2.6, R.uniform(0, 360))
for z in (14, 23, 32, 43, 52.5, 61.5): line(29, z, 44, z)
line(-38, 22, -38, 86)
for z in (22, 43, 64.5, 86): line(-45, z, -38, z)
for x, z0, z1 in ((-29.2, 4, 20), (-37.8, 4, 20), (-22.6, 89, 105), (-13.4, 89, 105), (13.4, 4, 20), (22.6, 4, 20)): line(x, z0, x, z1)
for z in (15.4, 22.6, 71.4, 78.6, 84.4, 91.6): line(-8, z, 8, z)
for x, z, t in ((-18, 24, 0), (-18, 58, 0), (18, 84, 180), (18, 34, 180), (-33, 40, 180), (33.5, 70, 180)): floor('arrow', x, z, 2.5, 5.0, t)
floor('turn', -18, 76, 3.2, 4.8, 0, True); floor('turn', 18, 100, 3.2, 4.8, 90, True)
floor('slow', -18, -5.2, 7.6, 3.8, 0); floor('slow', -21, -92, 6.4, 3.2, 0); floor('out', -18, 8.5, 8.6, 2.7, 180); line(-28, 1.6, -8, 1.6, 'line', .7)
floor('clear', 41.6, 38.5, 5.0, 1.3, 90); floor('clear', 41.6, 71.5, 5.0, 1.3, 90); floor('hatch', 42.6, 38.5, 4.8, 4.4, 90); floor('hatch', 42.6, 71.5, 4.8, 4.4, 90); floor('hatch', 36.2, 87.4, 5.4, 4.2, 0); floor('hatch', 2, 7, 13, 5, 0) if False else None
line(-9.6, 12.2, 9.6, 12.2, 'yellow'); line(9.2, 14.2, 9.2, 40, 'yellow'); line(-9.2, 43, -9.2, 66, 'yellow'); line(-14, -69.6, -14, -11, 'yellow', .5); line(-14, -95, -14, -88.6, 'yellow', .5); line(-14, -75.4, -14, -70.5, 'yellow', .5)
for z in (-60, -30): floor('arrow', -21.5, z, 2.4, 4.8, 0)
# ------------------------------------------------------------ wheels: every night the same ways
def wheels(x, z0, z1, cell='track', gauge=4.3, w=1.0, n=12.5):
    k = max(1, round((z1 - z0) / n)); h = (z1 - z0) / k
    for s in (-gauge / 2, gauge / 2):
        for i in range(k): floor(cell, x + s + .06 * math.sin(i * 1.7), z0 + h * (i + .5), w, h * 1.18, R.choice((0, 180)))
wheels(-18.6, 0, 86, 'wet'); wheels(-17.4, 2, 74); wheels(18.4, 20, 92); wheels(-33.2, 22, 70); wheels(-19.4, -9.5, 1, 'wet'); wheels(-21, -68, -12, 'wet'); wheels(-20.4, -96, -71, 'wet')
for x, z, t, s in ((-10.5, 74, 90, 11), (11, 96, 180, 11), (12, 14, 270, 11), (-24, 26, 0, 10), (-29, 30, 180, 9), (24, 30, 270, 10), (27, 62, 90, 9), (9, 58, 0, 8)): floor('arc', x, z, s, s, t, R.random() < .5)
# ------------------------------------------------------------ bays that stood full for years and are empty tonight. Somebody moved the cars
for x, z, t in ((36.8, 18.6, 90), (-41.4, 15, 0), (25.5, 104.6, 90), (-36.5, 101, 90), (10.6, 47.5, 0)): floor('ghost', x, z, 7.6, 15.4, t)
# ------------------------------------------------------------ whoever parked the grey car went to the stair on foot, out of the rain
P = [Ve((-14.6, 0, 97.5)), Ve((-11.6, 0, 94.0)), Ve((-3, 0, 92.6)), Ve((9, 0, 92.4)), Ve((22, 0, 91.2)), Ve((31, 0, 88.6)), Ve((36, 0, 88))]; i = 0
for a, b in zip(P, P[1:]):
    d = (b - a).normalized(); n = max(1, round((b - a).length / 2.5)); t = math.degrees(math.atan2(d.x, d.z))
    for k in range(n): q = a + (b - a) * ((k + .5) / n) + d.cross(Y) * (.34 if i % 2 else -.34); floor('foot', q.x, q.z, .52, 1.2, t + R.uniform(-6, 6), i % 2 == 0); i += 1
# ------------------------------------------------------------ damp, cracks, papers
for x, z, s in ((12, 34, 2.6), (-31, 90, 2.6), (-24, 6, 9), (-14, 3, 8), (-10.5, 43, 7), (2, 34, 8), (-31, 89, 7), (12, 33.6, 5), (29.6, 72, 5), (40, 65, 6), (-43, 60, 6), (20, 107, 7), (-12, 107, 6), (4, 55, 6), (30, 5, 6)): floor('damp', x, z, s, s * R.uniform(.8, 1.1), R.uniform(0, 360))
for x, z, s, t in ((-3, 50, 14, 20), (22, 72, 12, -35), (-30, 62, 11, 70), (30, 99, 10, 10), (-8, 28, 12, 100), (14, 24, 9, 40)): floor('crack', x, z, s, s / 4, t)
for x, z, t, i in ((-7.6, -91.5, 30, 0), (-6.2, -90.4, 80, 1), (-12.6, 32, 200, 2), (10.6, 65.4, 40, 1), (31, 94, 160, 0), (-10.4, 97, 70, 2), (-10.4, -40, 10, 0)): floor(f'paper{i}', x, z, .85, 1.15, t)
# ------------------------------------------------------------ pillars: number on a green field, letter of the lane, chalk, scratches of doors
for ix, x in enumerate(PX):
    for iz, z in enumerate(PZ):
        n = ix * 4 + iz + 1; e = 1.17
        for d in ((0, 0, 1), (0, 0, -1), (1, 0, 0), (-1, 0, 0)):
            nv = Ve(d); right = (-nv).cross(Y); c = Ve((x, 0, z)) + nv * e
            number(n, lambda q, s: wall(q, c + right * s + Y * 6.35, d, 1.15, 1.75, off=.02), 0, 1.15)
            if d[2] == -1: wall('ABCD'[ix], c + Y * 8.4, d, .95, 1.3)
            if R.random() < .55: wall('scuff', c + Y * R.uniform(1.3, 2.4), d, 2.1, .7, 0, R.random() < .5, (R.uniform(0, .5), 1))
            if R.random() < .45: wall(R.choice(('drip', 'drip2')), c + Y * 8.7, d, 2.0, 2.5)
        if z == 14 and x in (-27, -9): [wall('hazard', Ve((x, 1.7, z)) + Ve(d) * e, d, 2.2, .8) for d in ((0, 0, -1),)]
wall('tally', (9 + 1.18, 4.1, 14.1), (1, 0, 0), 1.9, .8); wall('tally', (9.1, 4.4, 95 - 1.18), (0, 0, -1), 1.7, .7); wall('paper1', (-9.2, 4.5, 41 + 1.18), (0, 0, 1), .85, 1.15, 3); wall('paper0', (27 - 1.18, 4.6, 68.3), (-1, 0, 0), .85, 1.15, -4)
# ------------------------------------------------------------ walls of the deck: water from above, bumpers at 2, the big 2
wall('two', (-18, 7.0, Z1), (0, 0, -1), 4.9, 7.4, off=.05); wall('two2', (9.2, 7.2, 0), (0, 0, 1), 2.6, 3.9); wall('two2', (45, 7.2, 55), (-1, 0, 0), 2.6, 3.9); wall('arrow', (45, 7.2, 60), (-1, 0, 0), 1.7, 3.4, -90)
wall('moved', (45, 6.2, 22), (-1, 0, 0), 14, 2.4); wall('out', (-4, 6.6, 0), (0, 0, 1), 7, 2.2); wall('arrow', (-9.6 + 1.6 + 7.2, 6.6, 0), (0, 0, 1), 1.4, 2.8, -90) if False else None
def run(ax, fixed, a, b, n, lim=0):
    t = a + 3
    while t < b - 2:
        p = (lambda y: (t, y, fixed)) if ax == 'x' else (lambda y: (fixed, y, t)); k = R.random(); h = R.uniform(4, 7.5); w = R.uniform(2.5, 5)
        cell = 'lime' if k < .22 else 'rust' if k < .38 else R.choice(('drip', 'drip2')); wall(cell, p(CEIL - h / 2), n, w * (.5 if cell in ('lime', 'rust') else 1), h, flip=R.random() < .5)
        if R.random() < .6: wall('scuff', p(R.uniform(1.4, 2.6)), n, R.uniform(5, 9), R.uniform(.7, 1.1), flip=R.random() < .5)
        if R.random() < .35: wall('damp', p(.9), n, R.uniform(4, 7), 2.6)
        t += R.uniform(4.5, 9)
run('z', X0, 0, Z1, (1, 0, 0)); run('x', Z1, X0, -22, (0, 0, -1)); run('x', Z1, -13, 33, (0, 0, -1)); run('x', 0, X0, -28, (0, 0, 1)); run('x', 0, -8, X1, (0, 0, 1)); [run('z', X1, a, b, (-1, 0, 0)) for a, b in ((0, 35), (42, 68), (75, 84))]
# ------------------------------------------------------------ under the ceiling, the ramp, the entrance
for i in range(26): under(R.choice(('damp', 'ring', 'damp', 'drip2')), R.uniform(-42, 42), R.choice((27, 54, 81, 6, 103)) + R.uniform(-8, 8), R.uniform(5, 9), R.uniform(5, 9), R.uniform(0, 360))
def side(cell, x, z, up, n, w, h): wall(cell, (x, ground(x, z) + up, z), n, w, h, -math.degrees(math.atan(.25)) * (1 if n[0] > 0 else -1), R.random() < .5)
for x, n in ((-28, (1, 0, 0)), (-8, (-1, 0, 0))):
    for z in range(-66, -10, 7): side(R.choice(('drip', 'drip2', 'lime', 'drip')), x, z + R.uniform(-2, 2), 11.6 - 2.6, n, R.uniform(2.5, 4.5), 5.2)
    for z in range(-64, -12, 9): side('scuff', x, z, R.uniform(1.6, 2.4), n, 7.5, .9) if x < -20 else None
for z in (-93, -84, -75): wall(R.choice(('drip', 'drip2')), (-28, 23, z), (1, 0, 0), 5, 6)
for z in (-92, -73): wall('drip', (0, 23, z), (-1, 0, 0), 4, 6)
wall('hazard', (-23, 10.6, -.02), (0, 0, -1), 10, 1.1, off=.04); wall('hazard', (-13, 10.6, -.02), (0, 0, -1), 10, 1.1, off=.04); wall('pmark', (-28, 20.5, -78), (1, 0, 0), 3.4, 4.9); wall('moved', (-28, 20.6, -88), (1, 0, 0), 10, 1.8)
for x, z, s in ((-20, -90, 9), (-24, -80, 8), (-6, -93, 6), (-11, -72, 5)): floor('damp', x, z, s, s, R.uniform(0, 360))


# ------------------------------------------------------------ the ceiling: what hangs there. name -> Shape
class S:
    def __init__(s): s.v, s.f = [], []
    def box(s, x0, x1, y0, y1, z0, z1, skip=''):
        n = len(s.v); s.v += [(x, y, z) for x in (x0, x1) for y in (y0, y1) for z in (z0, z1)]; F = dict(x=(0, 1, 3, 2), X=(4, 6, 7, 5), y=(0, 4, 5, 1), Y=(2, 3, 7, 6), z=(0, 2, 6, 4), Z=(1, 5, 7, 3)); s.f += [tuple(n + i for i in q) for k, q in F.items() if k not in skip]
    def bar(s, a, b, r, k=7, ends=False):
        a, b = Ve(a), Ve(b); d = (b - a).normalized(); u = d.cross(Y if abs(d.y) < .9 else Ve((1, 0, 0))).normalized(); w = d.cross(u); n = len(s.v)
        for p in (a, b): s.v += [tuple(p + u * r * math.cos(math.tau * i / k) + w * r * math.sin(math.tau * i / k)) for i in range(k)]
        s.f += [(n + i, n + (i + 1) % k, n + k + (i + 1) % k, n + k + i) for i in range(k)]
        if ends: s.f += [tuple(n + i for i in range(k))[::-1], tuple(n + k + i for i in range(k))]
    def flange(s, p, d, r, w=.10): p, d = Ve(p), Ve(d); s.bar(p - d * w / 2, p + d * w / 2, r, 8, True)


T = {k: S() for k in ('Tray', 'TrayB', 'Red', 'RedB', 'Duct', 'Black', 'Wire')}
for zr, k in (((1, 55), 'Tray'), ((55, 108), 'TrayB')):          # cable tray along the left row of pillars, half full
    x, y = -11.9, 9.35; t = T[k]
    for s in (-.7, .7): t.box(x + s - .03, x + s + .03, y, y + .34, *zr)
    z = zr[0] + .5
    while z < zr[1]: t.box(x - .7, x + .7, y, y + .05, z - .07, z + .07, 'xX'); z += 1.5
    for z in PZ:
        if zr[0] < z < zr[1]: [t.bar((x + s, y + .3, z), (x + s, 10.02, z), .035, 5) for s in (-.78, .78)]; t.box(x - .85, x + .85, y - .08, y, z - .08, z + .08)
w = T['Wire']
for i, (o, r) in enumerate(((-.45, .12), (-.2, .09), (.02, .14), (.3, .08), (.5, .10))):
    z = 1.
    while z < 107: a, b = o + .06 * math.sin(z + i), o + .06 * math.sin(z + 9 + i); w.bar((-11.9 + a, 9.42 + r, z), (-11.9 + b, 9.42 + r, min(108, z + 9)), r, 5); z += 9
for z in PZ:                                              # a pipe along every beam feeds the tubes
    w.bar((-43, 10.35, z - 1.18), (32 if z > 84 else 43, 10.35, z - 1.18), .06, 5); [w.box(x - .22, x + .22, 10.13, 10.57, z - 1.34, z - 1.1) for x in (-36, -18, 0, 18, 30)]
a, b = Ve((-11.5, 9.55, 60)), Ve((-9.5, 6.4, 61.6)); w.bar((-11.4, 9.5, 60), (-11.0, 8.3, 60.3), .045, 5); w.bar((-11.0, 8.3, 60.3), (-10.6, 7.2, 60.1), .04, 5)     # one that came loose
for zr, k in (((2, 55), 'Red'), ((55, 107), 'RedB')):            # sprinklers: main, branches between the beams, heads
    t = T[k]; x, y = 11.9, 9.45; t.bar((x, y, zr[0]), (x, y, zr[1]), .20, 9)
    for z in np_range(zr[0] + 4, zr[1], 9) if False else [zr[0] + 4 + 9 * i for i in range(6)]: t.flange((x, y, z), (0, 0, 1), .29, .22)
    for z in (6.5, 27.5, 47.5) if zr[0] < 50 else (61, 81.5, 102.5):
        t.bar((x, y, z), (x, 10.75, z), .12, 7); e = 31 if z > 84 else 43; t.bar((-43, 10.75, z), (e, 10.75, z), .11, 7)
        for xx in range(-40, 44, 10):
            if xx < e and abs(xx - x) > 2: t.bar((xx, 10.75, z), (xx, 10.42, z), .06, 6); t.flange((xx, 10.38, z), (0, 1, 0), .16, .04)
    for z in PZ:
        if zr[0] < z < zr[1]: t.bar((x, y, z), (x, 10.02, z), .03, 4); t.flange((x, y, z), (0, 0, 1), .25, .10)
t = T['Red']; t.bar((11.9, 9.45, 4), (11.9, .3, 4), .20, 9); [t.flange((11.9, q, 4), (0, 1, 0), .30, .16) for q in (.35, 4.4, 8.8)]; t.flange((11.9, 4.0, 4.55), (0, 0, 1), .55, .07); t.bar((11.9, 4, 4), (11.9, 4, 4.6), .06, 5)      # riser with its wheel at pillar 9
g = T['Guard'] = S()                                          # steel angles on the corners of the pillars, bent and painted over
for x in PX:
    for z in PZ:
        for sx in (-1, 1):
            for sz in (-1, 1): h = 3.3 + R.uniform(-.06, .06); X_, Z_ = x + sx * 1.17, z + sz * 1.17; g.box(min(X_ - sx * .34, X_ + sx * .05), max(X_ - sx * .34, X_ + sx * .05), 0, h, min(Z_, Z_ + sz * .05), max(Z_, Z_ + sz * .05), 'y'); g.box(min(X_, X_ + sx * .05), max(X_, X_ + sx * .05), 0, h, min(Z_ - sz * .34, Z_ + sz * .05), max(Z_ - sz * .34, Z_ + sz * .05), 'y')
d = T['Duct']; z = 4                                            # air: along the far wall to the big fan
while z < 100: d.box(-44.4, -41.0, 8.1, 9.85, z, min(z + 8, 100) - .05); d.box(-44.5, -40.9, 8.0, 9.95, z - .12, z + .06); z += 8
d.box(-44.5, -40.9, 8.0, 9.95, 99.9, 100.1); [d.box(-41.0, -40.93, 8.45, 9.5, z, z + 3) for z in (18, 42, 66, 90)]; [[d.box(-40.95, -40.86, 8.5 + q * .24, 8.62 + q * .24, z, z + 3) for q in range(5)] for z in (18, 42, 66, 90)]
k = T['Black']                                                   # waste water of the houses above, with drops at its joints
k.bar((29.6, 9.75, 2), (29.6, 9.1, 71.9), .30, 9); k.bar((29.6, 9.1, 71.9), (29.6, .2, 71.9), .30, 9); [k.flange((29.6, 9.75 - (z - 2) * .0093, z), (0, 0, 1), .39, .34) for z in (10, 26, 42, 58, 71.4)]; [k.flange((29.6, q, 71.9), (0, 1, 0), .39, .34) for q in (.4, 4.6, 8.6)]
k.bar((-43, 10.2, 96.6), (24, 9.9, 96.6), .22, 8); [k.flange((x, 10.05, 96.6), (1, 0, 0), .29, .3) for x in (-38, -24, -6, 12)]
up = lambda z, h: ground(0, z) + h                               # ramp: a red pipe and two cables go down with it
for z in range(-70, -10, 10): T['Wire'].bar((-8.35, up(z, 9.6), z), (-8.35, up(z + 10, 9.6), z + 10), .10, 6); T['Wire'].bar((-8.35, up(z, 9.2), z), (-8.35, up(z + 10, 9.2), z + 10), .07, 5); T['Red'].bar((-8.5, up(z, 10.6), z), (-8.5, up(z + 10, 10.6), z + 10), .20, 8); T['Red'].flange((-8.5, up(z + 5, 10.6), z + 5), (0, -.24, .97), .28, .2)
T['Red'].bar((-8.5, 10.6, -10), (-8.5, 9.45, 2), .20, 8); T['Red'].bar((-8.5, 9.45, 2), (11.9, 9.45, 2), .20, 8)
for z in (-90, -80): T['Wire'].bar((-28, 25.7, z), (0, 25.7, z), .07, 5)
T['Red'].bar((-1, 25.3, -95), (-1, 25.3, -71), .20, 8); T['Red'].bar((-8.5, 25.6, -70), (-1, 25.3, -71), .20, 8); [T['Duct'].box(x - .2, x + .2, 25.2, 26, -95, -70.2) for x in (-25, -17, -9)]


# ------------------------------------------------------------ files
def obj(name, v, f, uv=None, smooth=False):
    me = bpy.data.meshes.new(name); me.from_pydata([(-x, z, y) for x, y, z in v], [], f); me.update(); o = bpy.data.objects.new(name, me); bpy.context.scene.collection.objects.link(o); l = me.uv_layers.new(name='UVMap').data
    if uv: l.foreach_set('uv', [c for q in uv for c in q])
    else:       # from three sides, 4 studs a picture
        for p in me.polygons:
            n = max(range(3), key=lambda i: abs(p.normal[i])); a, b = [i for i in range(3) if i != n]
            for li in p.loop_indices: q = me.vertices[me.loops[li].vertex_index].co; l[li].uv = (q[a] / 4, q[b] / 4)
    for p in me.polygons: p.use_smooth = smooth
    if smooth: me.set_sharp_from_angle(angle=.7)
    me.materials.append(bpy.data.materials.get('m') or bpy.data.materials.new('m')); return o
def save(name, obs):
    bpy.ops.object.select_all(action='DESELECT'); [o.select_set(True) for o in obs]; bpy.context.view_layer.objects.active = obs[0]; bpy.ops.object.origin_set(type='ORIGIN_GEOMETRY', center='BOUNDS')
    bpy.ops.export_scene.fbx(filepath=str(OUT / f'{name}.fbx'), use_selection=True, apply_unit_scale=True, global_scale=1.0, object_types={'MESH'}, mesh_smooth_type='FACE', use_tspace=False, add_leaf_bones=False, bake_anim=False, path_mode='STRIP')
    print(name, {o.name: len(o.data.polygons) for o in obs}, 'tris', sum(sum(len(p.vertices) - 2 for p in o.data.polygons) for o in obs))
bpy.ops.wm.read_factory_settings(use_empty=True); obs = []
for (reg, tag), qs in sorted(Q.items()):
    v = [tuple(p) for q in qs for p in q[0]]; obs.append(obj(f'{reg}_{tag}', v, [tuple(range(i * 4, i * 4 + 4)) for i in range(len(qs))], [u for q in qs for u in q[1]]))
save('M4_Marks', obs); obs = [obj(n, s.v, s.f, None, True) for n, s in T.items()]; save('M4_Ceil', obs)
