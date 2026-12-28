"""Hs_Stone: dressed stone of the mansion: fireplace, columns, arches, stairs with painted risers and forged rail, balustrade of the balcony, pedestal"""
from kit import *; from parts import *; import surfs, painter, tiles
surf('tilewhite', col=(255, 255, 255), rough=.25, grime=.4, big=.05, ao=.5, wear=.0, bump=.05); surf('fire', col=(40, 28, 22), rough=.9)
reset(); A = Atlas('Hs_Stone', 1024)
# ---- fireplace: 10.4 wide, 13 high to the ceiling. Two jambs, a beam as thick as a man, a lime hood that has gone black over the fire
s = Shape(); W = 10.4; op = 6.0; oh = 4.6; dp = 2.3
for y, h, d in ((.45, .9, 2.5), (1.75, 1.66, 2.24), (3.40, 1.60, 2.30), (4.55, .66, 2.5)): s.box((op / 2 + .95, y, d / 2), (1.9 if d > 2.4 else 1.7, h - .02, d), 'cantera', .06, skip='z' + ('y' if y < 1 else ''))
A.add('fjamb', s, mirror=True, group='fire')
s = Shape(); s.box((0, 5.35, 1.36), (W + .2, .98, 2.76), 'mesquite', .10, seg=2, skip='z', dim='Y'); [s.box((x, 5.35, 2.76), (.26, 1.02, .05), 'iron', .015, skip='z', share='fstrap') for x in (-3.6, 3.6)]; [rivet(s, (x, y, 2.785), .075) for x in (-3.6, 3.6) for y in (5.02, 5.35, 5.68)]
v = [(-4.6, 5.84, 2.3), (4.6, 5.84, 2.3), (4.6, 5.84, 0), (-4.6, 5.84, 0), (-3.0, 13.0, 1.5), (3.0, 13.0, 1.5), (3.0, 13.0, 0), (-3.0, 13.0, 0)]; n = 5; hood = Shape()
def side(a, b, c, d, nu, k): s.grid(lambda u, w: tuple(Vector(a).lerp(Vector(b), u).lerp(Vector(d).lerp(Vector(c), u), w) + Vector((0, 0, 0 if k else -.32 * math.sin(math.pi * w)))), nu, 5, 'limewall', px=.8)
side(v[0], v[1], v[5], v[4], 4, 0); side(v[1], v[2], v[6], v[5], 1, 1); side(v[3], v[0], v[4], v[7], 1, 1)
s.box((0, .16, 2.0), (W + .4, .32, 4.0), 'hearth', .05, skip='yz'); s.box((0, .34, 1.2), (op, .06, 2.3), 'soot', skip='xXyzZ')
q = [(-op / 2, 0), (op / 2, 0), (op / 2, oh + .4), (-op / 2, oh + .4)]; k = [(-op / 2 + .7, 0), (op / 2 - .7, 0), (op / 2 - .7, oh), (-op / 2 + .7, oh)]; s.add([(x, y, 2.2) for x, y in q] + [(x, y, .06) for x, y in k], [(0, 3, 7, 4)[::-1], (1, 5, 6, 2)[::-1], (4, 5, 6, 7), (2, 6, 7, 3)[::-1]], [[(0, 0), (2, 0), (2, 4.6), (0, 4.6)]] * 4, 'soot', False, px=.7); A.add('fbody', s, group='fire', cull=False)
s = Shape(); # fire dogs and logs
for x in (-1.3, 1.3): s.tube([(x, .37, 2.35), (x, .62, 2.1), (x, .62, .6), (x, .37, .5)], .06, 'iron', 6, share='dog'); s.lathe((x, .37, 2.35), [(.05, 0), (.06, .9), (.14, 1.0), (.14, 1.12), (0, 1.2)], 'iron', 8, share='dogh')
for i, (a, b, r) in enumerate((((-1.9, .85, 1.55), (1.9, .85, 1.4), .24), ((-1.7, .85, .95), (1.8, .88, 1.0), .22), ((-1.4, 1.22, 1.35), (1.5, 1.26, 1.1), .19), ((-.9, 1.45, .9), (.6, .95, 2.0), .13))): s.tube([a, tuple((Vector(a) + Vector(b)) / 2 + Vector((0, .05, .05))), b], [r, r * 1.08, r * .95], 'char', 8)
A.add('flogs', s, group='logs'); s = Shape(); s.box((0, .8, 0), (1.9, 1.6, 1.9), 'cantera', .06, skip='yY'); s.box((0, .20, 0), (2.3, .40, 2.3), 'cantera', .07, skip='y'); s.box((0, 1.72, 0), (2.3, .30, 2.3), 'cantera', .07); A.add('pedestal', s)
# ---- column 9 high: square foot, round shaft that swells, square head. Used under the arches and in the hall
s = Shape(); s.box((0, .35, 0), (2.0, .70, 2.0), 'cantera', .06, skip='y'); s.lathe((0, .70, 0), [(.92, 0), (.98, .12), (.92, .26), (.80, .32), (.74, .42), (.76, 2.8), (.74, 4.6), (.68, 6.9), (.74, 6.96), (.74, 7.10), (.68, 7.16), (.72, 7.28), (.94, 7.56)], 'cantera', 14); s.box((0, 8.63, 0), (2.0, .74, 2.0), 'cantera', .07, dim='Y'); A.add('column', s)
# ---- arch stones for a span of 8 (column to column 10) and for a passage of 5
def ring_(name, r, d, n, w=.75):
    s = Shape()
    for i in range(n): a0, a1 = math.pi * i / n + .006, math.pi * (i + 1) / n - .006; kk = 1.12 if i == n // 2 else 1.0; m = 3; o = [(r * math.cos(a0 + (a1 - a0) * j / m), r * math.sin(a0 + (a1 - a0) * j / m)) for j in range(m + 1)] + [((r + w * kk) * math.cos(a1 - (a1 - a0) * j / m), (r + w * kk) * math.sin(a1 - (a1 - a0) * j / m)) for j in range(m + 1)]; s.prism(o, -d / 2, d / 2, 'cantera', .03, twin='z', share='vs%d' % (i % 4), grain='x', dim='Y')
    A.add(name, s, floating=True)
ring_('arch8', 4.0, 1.7, 13); ring_('arch5', 2.5, 1.7, 9, .7)
s = Shape()
for i, (y, h) in enumerate(((.9, 1.8), (2.55, 1.46), (4.1, 1.6), (5.45, 1.06))): s.box((0, y, 0), (.72 if i % 2 else .95, h - .02, 1.7), 'cantera', .035, skip='y' if i == 0 else '', share='js%d' % i, twin='z')
s.box((-.06, 6.12, 0), (1.05, .28, 1.9), 'cantera', .05); A.add('jamb5', s)
A.bake()
B = Atlas('Hs_StoneB', 1024)
# ---- stairs: stone treads, painted risers. rise .636, tread .95, 7 wide
R, T, WS = 7 / 11, .95, 7.0; s = Shape(); s.box((0, R - .09, .04), (WS + .06, .18, T + .14), 'cantera', .045, dim='yz', skip='z'); B.add('tread', s, floating=True, cull=False)
for k in range(2): s = Shape(); s.add([(-WS / 2 + .02, 0, T / 2 - .02), (WS / 2 - .02, 0, T / 2 - .02), (WS / 2 - .02, R - .17, T / 2 - .02), (-WS / 2 + .02, R - .17, T / 2 - .02)], [(0, 1, 2, 3)], [[(0, 0), (WS - .04, 0), (WS - .04, R - .17), (0, R - .17)]], 'tilewhite'); B.add('riser%d' % k, s, floating=True, cull=False); C, _, _ = tiles.talavera(14, 1, 64, 40 + k, lambda i, j: [0, 1, 0, 2][i % 4]); B.paint('riser%d' % k, C, .12, .22)
s = Shape(); s.box((0, -.10, 0), (7.1, .20, 7.1), 'clay', .03, dim='y'); s.box((0, -.42, 0), (6.9, .46, 6.9), 'limewall', .03, skip='Y', dim='y'); B.add('landing', s, floating=True)
# forged rail: bars, a flat top with wood on it. One field of a flight (3 bars) and of the level
def field(name, dz, dy, n):
    s = Shape()
    for i in range(n):
        t = (i + .5) / n; x = 0; y = dy * t; z = -dz * t; s.tube([(0, y - .02, z), (0, y + 3.15, z)], .045, 'iron', 4, caps=False, turn=0, share='rbar')
        if i % 2 == 1: s.lathe((0, y + 1.6, z), [(.045, -.20), (.11, -.10), (.13, 0), (.11, .10), (.045, .20)], 'iron', 6, share='rknot')
    s.tube([(0, .42, 0), (0, dy + .42, -dz)], .04, 'iron', 4, caps=False, turn=.5); s.tube([(0, 3.15, 0), (0, dy + 3.15, -dz)], .05, 'iron', 4, caps=False, turn=.5); s.sweep([(0, 3.18, 0), (0, dy + 3.18, -dz)], [(-.15, 0), (-.18, .07), (-.12, .17), (.12, .17), (.18, .07), (.15, 0), (-.15, 0)][::-1], 'mesquite_top', up=(0, 1, 0), soft=True, caps=True); B.add(name, s, floating=True, cull=False)
field('railslope', 11 * T, 7, 21); field('rail7', 6.7, 0, 13); s = Shape(); s.box((0, 1.75, 0), (.24, 3.5, .24), 'iron', .03, skip='y', grain='y'); s.lathe((0, 3.5, 0), [(.12, 0), (.10, .08), (.24, .26), (.26, .38), (.16, .56), (0, .62)], 'brass', 10); B.add('railpost', s)
# ---- balustrade 10 long, 3.4 high
s = Shape(); s.box((0, .20, 0), (10, .40, 1.05), 'cantera', .05, skip='yxX', edges='x', twin='z'); s.box((0, 3.18, 0), (10, .44, 1.15), 'cantera', .07, seg=2, skip='xX', edges='x', twin='z', dim='y'); B.add('blong', s)
s = Shape(); s.box((0, .52, 0), (.62, .24, .62), 'cantera', skip='y'); s.lathe((0, .64, 0), [(.26, 0), (.20, .18), (.33, .58), (.34, .80), (.18, 1.52), (.25, 1.68), (.19, 1.80), (.27, 2.04)], 'cantera', 8); s.box((0, 2.82, 0), (.62, .30, .62), 'cantera', skip='Y'); B.add('baluster', s)
s = Shape(); s.box((0, .25, 0), (1.7, .50, 1.7), 'cantera', .06, skip='y'); s.box((0, 1.82, 0), (1.4, 2.66, 1.4), 'cantera', .05, skip='yY', grain='y'); s.box((0, 3.34, 0), (1.75, .40, 1.75), 'cantera', .08); s.lathe((0, 3.54, 0), [(.42, 0), (.30, .10), (.62, .46), (.66, .70), (.56, .98), (.30, 1.18), (0, 1.24)], 'cantera', 14); B.add('bpost', s); B.bake()
G1, G3, G5 = '1 hero', '3 rich', '5 rooms'
s = Shape(); [s.lathe((x, .72, z), [(0, 0), (r, .05), (r * .7, .22), (0, .30)], 'fire', 6) for x, z, r in ((-1.0, 1.2, .3), (-.2, 1.4, .36), (.6, 1.15, .32), (1.2, 1.4, .24), (.1, .8, .28))]; emb = plain(s)
M = Model('Fireplace', 'middle, foot, at the wall (+z = room)', 'big fireplace of the study: stone, one mesquite beam, lime hood to 13 high. Hearth stands out 4. Embers = Neon, fire particles at the light', kind='Stone', tags=['cover'], group=G1); M.part('Body', [put(A['fjamb']), put(A['fjamb'], at(mx=True)), put(A['fbody'])]); M.part('Logs', put(A['flogs'])); M.part('Embers', emb, color=(255, 112, 40), material='Neon'); [M.solid((sx * 3.95, 2.45, 1.25), (1.9, 4.9, 2.5)) for sx in (-1, 1)]; M.solid((0, 5.35, 1.36), (10.6, 1, 2.8)); M.solid((0, 9.4, .9), (8, 7.2, 1.8)); M.solid((0, .16, 2), (10.8, .32, 4)); M.solid((0, 2.4, .1), (6, 4.8, .3)); M.light((0, 1.6, 2.4), 'fire', (255, 150, 72), 30, 2.4, flicker='fire'); M.write()
M = Model('Pedestal', 'middle of the foot', 'stone block for HorseHead, 1.9 high; two on each other work too', kind='Stone', tags=['cover'], group=G3); M.part('Body', put(A['pedestal'])); M.solid((0, .93, 0), (2.3, 1.87, 2.3)); M.write()
M = Model('Column', 'middle of the foot', 'stone column 9 high, carries ArchWide', kind='Stone', tags=['cover'], group=G5); M.part('Body', put(A['column'])); M.solid((0, 4.5, 0), (1.6, 9, 1.6)); M.solid((0, .35, 0), (2, .7, 2)); M.write()
def archwall(name, r, spring, w, top, d, ring, jambs, note):
    n = 16; pts = [(-w / 2, spring), (-r, spring)] + [(-r * math.cos(math.pi * i / n), spring + r * math.sin(math.pi * i / n)) for i in range(1, n)] + [(r, spring), (w / 2, spring), (w / 2, top), (-w / 2, top)]; s = Shape()
    for sg in (1, -1):
        a = [(-r * math.cos(math.pi * i / n) * 1.0, spring + r * math.sin(math.pi * i / n)) for i in range(n + 1)]; b = [(-w / 2 + w * i / n, top) for i in range(n + 1)]; v = [(x, y, sg * d / 2) for x, y in a + b]; f = [(i, i + 1, n + 2 + i, n + 1 + i) for i in range(n)]; v += [(-w / 2, spring, sg * d / 2), (w / 2, spring, sg * d / 2)]; f += [(2 * n + 2, 0, n + 1), (n, 2 * n + 3, 2 * n + 1)]
        if spring > 0 and jambs: v += [(-w / 2, 0, sg * d / 2), (-r, 0, sg * d / 2), (r, 0, sg * d / 2), (w / 2, 0, sg * d / 2)]; k = 2 * n + 4; f += [(k, k + 1, 0, 2 * n + 2), (k + 2, k + 3, 2 * n + 3, n)]
        f = f if sg > 0 else [q[::-1] for q in f]; s.add(v, f, [[(v[c][0] * sg, v[c][1]) for c in q] for q in f], 'limewall', share='w')
    v = [(x, y, z) for z in (d / 2, -d / 2) for x, y in [(-r * math.cos(math.pi * i / n), spring + r * math.sin(math.pi * i / n)) for i in range(n + 1)]]; f = [(i, n + 1 + i, n + 2 + i, i + 1) for i in range(n)]; s.add(v, f, [[(r * math.pi * (c % (n + 1)) / n, v[c][2]) for c in q] for q in f], 'limewall')
    M = Model(name, 'middle of the opening, floor' if jambs else 'middle, upper side of the columns', note, kind='Stone', group=G5); M.part('Wall', tiled(s, 'Hs_T_Lime', 13)); p = [put(A[ring], (0, spring, 0))]
    if jambs: p += [put(A['jamb5'], at(sx * (r + .38), 0, 0, mx=sx > 0)) for sx in (-1, 1)]
    M.part('Stones', p); sw = (w / 2 - r) or .1
    if jambs: [M.solid((sx * (w / 2 + r) / 2, spring / 2, 0), (w / 2 - r, spring, d)) for sx in (-1, 1)]
    M.solid((0, (spring + r + top) / 2, 0), (w, top - spring - r, d)); [M.solid((sx * (w / 2 - (w / 2 - r * .72) / 2), spring + r * .5, 0), (w / 2 - r * .72, r, d), note='shoulder') for sx in (-1, 1)]; M.write()
archwall('ArchWide', 4.0, 0.0, 10.0, 5.0, 1.5, 'arch8', False, 'arch from column to column (distance 10, put it on Column, 9 high): arcade of the patio, together 14 high. Wall 1.5 thick, wears Hs_T_Lime'); archwall('ArchDoor', 2.5, 6.25, 10.0, 14.0, 1.5, 'arch5', True, 'piece of wall 10 x 14 x 1.5 with an open passage 5 wide and 8.7 high, stones round it. Wears Hs_T_Lime')
def flight(p=(0, 0, 0), yaw=0): M0 = at(*p, yaw); o = []; [o.extend([put(B['tread'], M0 @ at(0, i * R, -i * T - T / 2)), put(B['riser%d' % (i % 2)], M0 @ at(0, i * R, -i * T - T / 2))]) for i in range(11)]; return o
def cheek(p=(0, 0, 0), yaw=0): # walls under the steps, both sides
    s = Shape(); n = 11; pr = [(0, 0)] + [(-(i // 2) * T - (T if i % 2 else 0) * 0, 0) for i in ()]; pts = [(0, 0)]
    for i in range(n): pts += [(-i * T, (i + 1) * R - .16), (-(i + 1) * T, (i + 1) * R - .16)]
    pts += [(-n * T, 0)]
    for sx in (-1, 1): v = [(sx * WS / 2, y, z) for z, y in pts]; m = len(v); f = []; k = 0; base = [(sx * WS / 2, 0, -i * T) for i in range(n + 1)]; v = []; f = []; [(v.extend([(sx * WS / 2, 0, -i * T), (sx * WS / 2, 0, -(i + 1) * T), (sx * WS / 2, (i + 1) * R - .16, -(i + 1) * T), (sx * WS / 2, (i + 1) * R - .16, -i * T)]), f.append((4 * i, 4 * i + 1, 4 * i + 2, 4 * i + 3) if sx > 0 else (4 * i + 3, 4 * i + 2, 4 * i + 1, 4 * i))) for i in range(n)]; s.add(v, f, [[(-v[c][2], v[c][1]) for c in q] for q in f], 'limewall', share='c%d' % sx)
    s.add([(-WS / 2, 0, -n * T), (WS / 2, 0, -n * T), (WS / 2, n * R - .1, -n * T), (-WS / 2, n * R - .1, -n * T)], [(3, 2, 1, 0)], [[(0, 7), (7, 7), (7, 0), (0, 0)]], 'limewall'); return put(tiled(s, 'Hs_T_Lime', 13), at(*p, yaw))
def ramp(M, a, b, w): M.sol.append({'ramp': {'low': r4(a), 'high': r4(b), 'width': w}, 'note': 'slope over the steps, one tilted box'})
L = 11 * T; M = Model('StairStoneFlight', 'middle of the lowest step, front edge, foot. Goes up towards -z', 'one flight: 7 up, 10.45 long, 7 wide, painted risers. Two of them and StairLanding make 14', kind='Stone', tags=['cover'], group=G5); M.part('Steps', flight()); M.part('Walls', cheek()); ramp(M, (0, 0, .2), (0, 7, -L), WS); M.write()
M = Model('StairLanding', 'middle of the upper side', 'landing 7 x 7, .65 thick, clay tiles', kind='Stone', group=G5); M.part('Body', put(B['landing'])); M.solid((0, -.33, 0), (7.1, .66, 7.1)); M.write()
M = Model('RailFlight', 'edge of the lowest step, foot; goes up towards -z with StairStoneFlight (x = +-3.3)', 'forged rail for one flight', kind='Metal', group=G5); M.part('Rail', [put(B['railslope'], (0, .30, 0)), put(B['railpost'], (0, 0, .12)), put(B['railpost'], (0, 7, -L - .05))]); M.solid((0, 5.3, -L / 2), (.3, 3.6, L * 1.2), pitch=round(math.degrees(math.atan(7 / L)), 1)); M.write()
M = Model('RailLevel', 'one end, foot; runs towards -z', 'forged rail 6.7 long for landings and galleries', kind='Metal', group=G5); M.part('Rail', [put(B['rail7']), put(B['railpost'], (0, 0, 0)), put(B['railpost'], (0, 0, -6.7))]); M.solid((0, 1.75, -3.35), (.3, 3.5, 6.9)); M.write()
z1 = -L; p2 = (-3.5, 7, z1 - 3.5); M = Model('StairStoneTurn', 'middle of the lowest step, front edge, foot. Goes up towards -z, then to the left (-x)', 'the stairs of the hall, ready: 7 up, landing, quarter turn, 7 up = 14. Rails on the open side', kind='Stone', tags=['cover'], group=G5); M.part('Steps', flight()); M.part('Steps2', flight(p2, 90)); M.part('Walls', cheek()); M.part('Walls2', cheek(p2, 90)); M.part('Landing', put(B['landing'], (0, 7, z1 - 3.5)))
M.part('Rail', [put(B['railslope'], (-3.3, .30, 0)), put(B['railpost'], (-3.3, 0, .12)), put(B['railpost'], (-3.3, 7, z1 - .12))]); M.part('Rail2', [put(B['railslope'], at(*p2, 90) @ at(-3.3, .30, 0)), put(B['railpost'], at(*p2, 90) @ at(-3.3, 7, -L - .05))]); ramp(M, (0, 0, .2), (0, 7, z1), WS); ramp(M, p2, (p2[0] - L, 14, p2[2]), WS); M.solid((0, 6.67, z1 - 3.5), (7.1, .66, 7.1)); M.solid((0, 3.17, z1 - 3.5), (7, 6.35, 7), note='only when the room under the landing is closed'); M.write()
M = Model('Balustrade', 'middle of the foot, long side along x', 'balcony balustrade, 10 long, 3.4 high: half cover', kind='Stone', tags=['cover'], group=G1); M.part('Rail', put(B['blong'])); M.part('Balusters', [put(B['baluster'], at(-4.45 + 1.1125 * i, 0, 0, 37 * i)) for i in range(9)]); M.solid((0, 1.7, 0), (10, 3.4, 1.0)); M.write()
M = Model('BalustradePost', 'middle of the foot', 'pier with a stone ball, at ends and corners', kind='Stone', tags=['cover'], group=G1); M.part('Body', put(B['bpost'])); M.solid((0, 1.75, 0), (1.6, 3.5, 1.6)); M.write()
