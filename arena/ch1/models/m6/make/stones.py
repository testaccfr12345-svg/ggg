"""M6_Stone, M6_Stone2: corners, mouldings, eave, roof walk, balcony, portal, garden wall and gate pillar"""
from mk import *
surf('lime2', col=(182, 181, 170), photo='plastered_wall_03', tile=9, gain=.5, chroma=.4, rough=.88, bump=.3, grime=.7, grimecol=(70, 72, 62), drip=.4, big=.14, ao=.6, wear=.3, wearcol=(140, 128, 110), dust=.3, dustcol=(100, 104, 82), chips=0); surf('boards', like='oldwood', col=(86, 70, 56), vary=.2, drip=.15)
def rt(A, name, r0, r1, l, n=4):
    s = Shape(); s.grid(lambda u, v: ((r0 + (r1 - r0) * v) * math.cos(math.pi * (1 - u)), (r0 + (r1 - r0) * v) * math.sin(math.pi * u) * .9, l * v), n, 1, 'tile_', flip=True); s.add([((r1 * k) * math.cos(math.pi * (1 - i / n)), r1 * k * math.sin(math.pi * i / n) * .9, l) for k in (.8, 1) for i in range(n + 1)], [(i, i + 1, n + 2 + i, n + 1 + i) for i in range(n)], [[(.2 * i, 0), (.2 * i + .2, 0), (.2 * i + .2, .1), (.2 * i, .1)] for i in range(n)], 'tile_', px=.7); s.add([(r1 * .82 * math.cos(math.pi * (1 - i / n)), r1 * .82 * math.sin(math.pi * i / n) * .9, l - .07) for i in range(n + 1)], [tuple(range(n, -1, -1))], [[(.1 * i, .5) if i % 2 else (.1 * i, .6) for i in range(n, -1, -1)]], 'mortar', px=.5); A.add(name, s, floating=True, cull=False)
def shield(s, x, y, z, k=1.0):
    """coat of arms, field left empty: he bought the house and never had it carved"""
    o = [(-1.0, 1.25), (-.55, 1.12), (0, 1.32), (.55, 1.12), (1.0, 1.25), (1.06, .2), (.86, -.65), (.42, -1.22), (0, -1.5), (-.42, -1.22), (-.86, -.65), (-1.06, .2)][::-1]; q = [(a * k, b * k) for a, b in o]; N = len(q)
    s.prism([(a * 1.22, b * 1.18) for a, b in q], 0, .16 * k, 'basaltdark', .03, at=(x, y, z), skip='z'); s.sweep([(x + a, y + b, z + .16 * k) for a, b in q], [(-.12 * k, -.02), (-.10 * k, .16 * k), (0, .22 * k), (.10 * k, .16 * k), (.10 * k, .0)], 'basalt', closed=True, soft=True); s.add([(x + a * .95, y + b * .95, z + .20 * k) for a, b in q], [tuple(range(N))], [[(a, b) for a, b in q]], 'basalt')
    for sx in (-1, 1): s.cyl((x + sx * 1.16 * k, y + 1.18 * k, z + .20 * k), .34 * k, .40 * k, 'basalt', 'z', 10, bev=.05, share='roll'); s.cyl((x + sx * 1.16 * k, y + 1.18 * k, z + .42 * k), .14 * k, .10 * k, 'basaltdark', 'z', 8, share='rolle')
reset(); A = Atlas('M6_Stone', 1024)
s = Shape()
for i in range(8): a, b = (2.0, 1.25) if i % 2 == 0 else (1.25, 2.0); s.box((-a / 2 + .15, .75 + 1.5 * i, -b / 2 + .15), (a, 1.44, b), 'basalt', .06, skip='xz', share='q%d' % i if i < 5 else 'q%d' % (i - 4))
A.add('corner', s, floating=True, cull=False)
s = Shape(); s.prism([(-.05, .55), (.62, .55), (.66, .30), (.50, .24), (.44, .02), (.26, -.08), (.22, -.34), (.10, -.42), (.08, -.60), (-.05, -.60)], -5, 5, 'basalt', plane='zy', skip='xXz', grain='x'); A.add('band', s, floating=True, cull=False)
def under(s, x0, x1): # soffit, moulding, rafter ends
    s.prism([(-.05, .30), (.42, .30), (.46, .02), (.30, -.08), (.22, -.40), (.08, -.48), (-.05, -.55)], x0, x1, 'basalt', plane='zy', skip='xXz', grain='x')
s = Shape(); under(s, -5, 5); R = RX(22); s.box((0, .62, 1.10), (10, .10, 2.55), 'boards', rot=R, skip='xXYz', grain='x'); s.box((0, .60, -.03), (10, 1.0, .06), 'lime2', skip='xXzy')
for i in range(5): x = -4 + 2 * i; s.prism([(-.02, .62), (2.0, -.22), (2.0, -.42), (1.86, -.50), (1.70, -.44), (1.55, -.34), (-.02, .26)], -.17, .17, 'beam', .02, at=(x, .20, .05), plane='zy', skip='z', share='raf%d' % (i % 2))
s.box((0, .10, 2.26), (10, .16, .08), 'boards', skip='xX'); A.add('eave', s, floating=True, cull=False)
s = Shape(); s.box((0, .22, 0), (10, .44, 1.16), 'basalt', .06, skip='y', edges='x', twin='zx'); s.box((0, 2.98, 0), (10, .34, 1.24), 'basalt', .07, edges='x', twin='zx')
for x, w in ((-4.55, .9), (0, 1.1), (4.55, .9)): s.box((x, 1.62, 0), (w, 2.4, .84), 'lime2', skip='yY', twin='zx', share='pp%d' % (abs(x) > 1))
for y, h in ((.62, .40), (2.62, .40)): s.box((0, y, 0), (10, h, .80), 'lime2', skip='xX', twin='z', grain='x', share='pr')
s2 = Shape(); s2.grid(lambda u, v: (.42 * math.cos(math.pi * u), .40 * math.sin(math.pi * u), .5 - v), 4, 1, 'tile_', flip=True); s2.grid(lambda u, v: (.35 * math.cos(math.pi * u), .33 * math.sin(math.pi * u), .5 - v), 4, 1, 'tile_', flip=False); [s2.add([(r * math.cos(math.pi * i / 4), r * .95 * math.sin(math.pi * i / 4), z) for r in (.35, .42) for i in range(5)], [((i, i + 1, i + 6, i + 5)[::-1] if z > 0 else (i, i + 1, i + 6, i + 5)) for i in range(4)], [[(.2 * i, 0)] * 2 + [(.2 * i, .1)] * 2 for i in range(4)], 'tile_', px=.5) for z in (.38, -.38)] # clay tiles stacked on edge: one sees light through
s2.v = [(x, y, max(-.38, min(.38, z))) for x, y, z in s2.v]
for sx in (-1, 1):
    for j in range(4):
        for i in range(4 + j % 2): s.join(s2, (sx * 2.32 + (i - (3 + j % 2) / 2) * .84, .82 + .40 * j, 0), share=True)
A.add('para', s, cull=False)
s = Shape(); s.box((0, .22, 0), (1.76, .44, 1.76), 'basalt', .06, skip='y'); s.box((0, 1.75, 0), (1.36, 2.64, 1.36), 'lime2', skip='yY', grain='y'); s.box((0, 3.05, 0), (1.76, .38, 1.76), 'basalt', .07); s.box((0, 3.46, 0), (1.30, .46, 1.30), 'basalt', .05, skip='y'); s.box((0, 3.90, 0), (.86, .44, .86), 'basalt', .05, skip='y'); s.lathe((0, 4.12, 0), [(.42, 0), (0, .46)], 'basalt', 4, turn=45); A.add('ppost', s)
s = Shape(); s.box((0, .4, 0), (2.7, .8, 2.7), 'basalt', .06, skip='y'); s.box((0, 2.9, 0), (2.2, 4.3, 2.2), 'lime2', skip='yY', grain='y'); s.box((0, 5.15, 0), (2.7, .30, 2.7), 'basalt', .06); [s.box((sx * .92, 5.75, sz * .92), (.36, .94, .36), 'lime2', skip='yY', grain='y', share='cp') for sx in (-1, 1) for sz in (-1, 1)]; s.box((0, 5.33, 0), (1.9, .04, 1.9), 'soot', skip='y'); s.box((0, 6.28, 0), (2.7, .16, 2.7), 'boards', .02); A.add('chim', s)
s = Shape(); s.prism([(0, 0), (3.5, 0), (3.5, -.42), (3.36, -.60), (3.1, -.58), (2.95, -.82), (2.4, -1.05), (1.7, -1.35), (1.15, -1.95), (.95, -2.6), (.98, -2.95), (.78, -3.4), (.42, -3.58), (0, -3.5)], -.5, .5, 'basalt', .05, plane='zy', skip='z', grain='y'); s.box((0, -.02, 1.75), (1.2, .30, 3.6), 'basalt', .05, skip='z'); A.add('corbel', s, floating=True)
s = Shape(); s.box((0, .25, 0), (2.0, .5, 2.0), 'basalt', .06, skip='y'); s.lathe((0, .5, 0), [(.95, 0), (.98, .14), (.88, .28), (.76, .36), (.74, .52)], 'basalt', 14); s.lathe((0, 1.02, 0), [(.70, 0), (.72, 2.6), (.68, 5.4), (.60, 8.0)], 'basalt', 14); s.lathe((0, 9.02, 0), [(.68, 0), (.70, .14), (.60, .22), (.62, .40), (.90, .74), (.94, .80)], 'basalt', 14); s.box((0, 10.1, 0), (2.0, .58, 2.0), 'basalt', .06); A.add('column', s)
[rt(A, 'rt%d' % k, .33, .40, 1.5) for k in range(3)]; rt(A, 'ridge', .36, .43, 1.75); A.bake()
B = Atlas('M6_Stone2', 1024)
s = Shape()
for sx in (-1, 1):
    x = sx * 5.45; s.box((x, .75, .36), (1.9, 1.5, .84), 'basalt', .06, skip='yz', share='pa'); s.box((x, 1.62, .32), (1.7, .26, .72), 'basalt', .08, skip='z', share='pb'); s.box((x, 5.9, .25), (1.3, 8.4, .5), 'basalt', .06, skip='yYz', grain='y', share='pc'); s.box((x, 5.9, .51), (.72, 7.2, .06), 'basaltdark', .03, skip='z', grain='y', share='pd'); s.box((x, 10.25, .30), (1.55, .32, .62), 'basalt', .08, skip='z', share='pe'); s.box((x, 10.62, .36), (1.85, .46, .76), 'basalt', .06, skip='z', share='pf')
    s.sweep([(sx * 5.9, 12.3, .3), (sx * 5.6, 12.95, .3), (sx * 4.6, 13.65, .3), (sx * 3.3, 14.05, .3), (sx * 2.2, 14.0, .3)][::-sx], [(-.42, -.3), (-.42, .32), (-.2, .44), (0, .46), (.10, .36), (.10, -.3)], 'basalt', up=(0, 0, 1), soft=True, caps=True); s.cyl((sx * 2.15, 13.78, .22), .42, .62, 'basalt', 'z', 10, bev=.05, share='volute'); s.cyl((sx * 2.15, 13.78, .55), .18, .10, 'basaltdark', 'z', 8, share='volute2')
s.box((0, 11.35, .28), (12.4, 1.0, .56), 'basalt', .05, skip='z'); s.prism([(0, -.2), (.60, -.2), (.80, .06), (.92, .12), (.92, .34), (0, .34)], -6.6, 6.6, 'basalt', plane='zy', at=(0, 12.0, 0), skip='z', grain='x')
for i in range(9): s.box((-5.2 + 1.3 * i, 11.35, .6), (.5, .66, .10), 'basaltdark', .03, skip='z', share='tri%d' % (i % 2))
s.sweep([(-4.62, 0, 0), (-4.62, 10.62, 0), (4.62, 10.62, 0), (4.62, 0, 0)], [(-.10, 0), (-.10, .30), (.0, .36), (.30, .36), (.30, 0)], 'basalt', up=(0, 0, 1)); shield(s, 0, 13.6, .10, 1.25); s.box((0, 12.9, .1), (3.4, 1.3, .2), 'basalt', .04, skip='z'); B.add('portal', s, floating=True)
s = Shape(); shield(s, 0, 0, 0, 1.15); B.add('shield', s, floating=True)
s = Shape(); s.box((0, -.18, 6), (10, .34, 12), 'boards', skip='zY', grain='x'); s.add([(-5, 0, 0), (5, 0, 0), (5, 0, 12), (-5, 0, 12)], [(3, 2, 1, 0)], [[(0, 12), (10, 12), (10, 0), (0, 0)]], 'basalt', px=.45)
for i in range(4): s.box((-3.75 + 2.5 * i, -.72, 5.9), (.62, .76, 11.8), 'beam', .06, skip='zY', edges='z', share='bm%d' % (i % 2), grain='z')
s.prism([(0, 0), (.42, 0), (.46, -.26), (.30, -.36), (.24, -.86), (.10, -1.0), (0, -1.0)], -5, 5, 'basalt', plane='zy', at=(0, 0, 11.55), grain='x'); s.box((0, -1.24, 11.0), (10, .52, .8), 'beam', .06, edges='x'); B.add('balc', s, floating=True, cull=False)
s = Shape(); s.box((0, .60, 0), (2.8, 1.2, 2.8), 'basaltdark', .06, skip='y'); s.box((0, 10.35, 0), (2.9, .34, 2.9), 'basalt', .06); s.box((0, 10.72, 0), (2.5, .44, 2.5), 'basalt', .10); s.box((0, 11.14, 0), (1.7, .44, 1.7), 'basalt', .06, skip='y'); s.lathe((0, 11.36, 0), [(1.1, 0), (0, 1.1)], 'basalt', 4, turn=45); B.add('pillar', s)
s = Shape(); s.box((0, .55, 0), (10, 1.1, 1.62), 'basaltdark', .05, skip='y', edges='x', twin='zx'); B.add('plinth', s, cull=False); B.bake()
# ------------------------------------------------------------------------------------------------ models
def simple(name, unit, pivot, note, g=G1, solids=(), **k):
    M = Model(name, pivot, note, kind='Stone', group=g, **k); M.part('Body', unit if isinstance(unit, list) else put(unit)); [M.solid(*q) for q in solids]; M.write()
simple('VillaCorner', A['corner'], 'foot, exactly on the outer corner of the house; the walls run to -x (facing +z) and to -z (facing +x)', 'corner stones, 12 high: put a second one on it for the upper floor')
simple('VillaBand', A['band'], 'middle, on the outside face, at y 12', 'moulding between the floors, 10 long')
def slope(L, z0, rows, yy, seed, l=1.30, pitch=.77, ang=22):
    o = []; n = round(L / pitch); c, t = math.cos(math.radians(ang)), math.sin(math.radians(ang))
    for i in range(n):
        for j in range(rows): d = z0 + j * l * .92; o.append(put(A['rt%d' % (int(rand(i, j + seed) * 3))], at(-L / 2 + L * (i + .5) / n, yy - d * t / c + .02 * (rand(i, j) - .5), d) @ at(rot=RX(ang)) @ at(0, 0, 0, (rand(i + 7, j) - .5) * 5)))
    return o
M = Model('VillaEave', 'middle, on the outside face, at the top of the wall (y 24). The roof walk lies 1.0 over it (y 25)', 'moulding, rafter ends, boards, two rows of tiles; seen from below too', kind='Stone', group=G1, attrs={'DoubleSided': True}); M.part('Body', put(A['eave'])); M.part('Tiles', slope(10, -.12, 2, 1.03, 1)); M.solid((0, .6, 1.1), (10, .9, 2.4)); M.write()
s = Shape(); D_ = 2.36; y0, y1 = 1.08, .13
for m in (0, 1): f = (lambda p: p) if not m else (lambda p: (p[2], p[1], p[0])); q = [f(p) for p in ((0, y0, 0), (D_, y1, D_), (0, y1, D_))]; s.add(q, [(2, 1, 0) if m else (0, 1, 2)], [[(0, 0), (2.4, 2.4), (0, 2.4)]], 'boards'); s.add([(x, y + .08, z) for x, y, z in q], [(0, 1, 2) if m else (2, 1, 0)], [[(0, 0), (2.4, 2.4), (0, 2.4)]], 'boards')
C = Atlas('M6_EaveC', 256, 256); s.tube([(.05, .62, .05), (2.1, -.18, 2.1)], .17, 'beam', 4); C.add('c', s, floating=True, cull=False); C.bake(); o = []
for m in (0, 1):
    for i in range(3):
        p = .40 + .77 * i; l = 2.46 - p; g = at(p, 1.09 - p * math.tan(math.radians(22)), p) @ at(rot=RX(22)) @ at(scale=(1, 1, l / math.cos(math.radians(22)) / 1.5)); o.append(put(A['rt%d' % i], np.array([[0, 0, 1, 0], [0, 1, 0, 0], [1, 0, 0, 0], [0, 0, 0, 1.0]]) @ g if m else g))
for j in range(2): o.append(put(A['ridge'], at(1.02 * j + .02, 1.20 - .415 * j, 1.02 * j + .02, 45) @ at(rot=RX(math.degrees(math.atan(math.tan(math.radians(22)) / math.sqrt(2)))))))
M = Model('VillaEaveCorner', 'outer corner of the house, y 24 (walls run to -x and -z)', 'outer corner between two VillaEave', kind='Stone', group=G1, attrs={'DoubleSided': True}); M.part('Body', put(C['c'])); M.part('Tiles', o); M.solid((1.2, .6, 1.2), (2.4, .9, 2.4)); M.write()
simple('VillaParapet', A['para'], 'middle of the foot, on the roof walk (y 25), long side along x', 'low wall of the roof walk: clay tiles stacked on edge, light shines through. Cover 3.2', solids=[((0, 1.6, 0), (10, 3.2, .9))], tags=['cover'])
simple('VillaParapetPost', A['ppost'], 'middle of the foot', 'stepped pier for ends and corners of VillaParapet', solids=[((0, 1.75, 0), (1.5, 3.5, 1.5))], tags=['cover'])
s = Shape(); s.box((0, 0, -5.3), (10, .1, 11.1), 'boards', rot=I3, skip='y'); ang = math.degrees(math.atan(.5)); o = []
for i in range(13):
    for j in range(8): d = j * 1.40; o.append(put(A['rt%d' % int(rand(i, j) * 3)], at(-5 + 10 * (i + .5) / 13, 5.02 - d * .4472 + .03 * (rand(i, j + 3) - .5), -10 + d * .8944) @ at(rot=RX(ang)) @ at(0, 0, 0, (rand(i + 5, j) - .5) * 5)))
M = Model('VillaRoof', 'middle of the lower edge; rises to -z', 'tiled slope 10 wide, 10 deep, 5 high. Lay a dark Part under it (rot x 26.57)', kind='Stone', group=G1, attrs={'DoubleSided': True}); M.part('Tiles', o); M.solid((0, 2.45, -5), (10, .3, 11.2), pitch=26.57); M.write()
M = Model('VillaChimney', 'middle of the foot', 'chimney, open at the top under four tiles', kind='Stone', group=G1, attrs={'DoubleSided': True}); M.part('Body', [put(A['chim'])] + [put(A['rt%d' % (i % 3)], at(-1.12 + .75 * i, 6.42, .0 if q > 0 else 0, 0 if q > 0 else 180) @ at(rot=RX(14))) for i in range(4) for q in (1, -1)]); M.solid((0, 3.2, 0), (2.5, 6.4, 2.5)); M.write()
simple('VillaPortal', B['portal'], 'foot, middle, on the outside face of the wall', 'stone round the front door (hole 8 x 10): two pilasters, broken gable, a coat of arms with an EMPTY field: nobody ever carved it. Covers VillaBand in the middle (13.2 wide, 15.1 high)', solids=[((sx * 5.45, 5.4, .4), (1.8, 10.8, .8)) for sx in (-1, 1)])
simple('VillaShield', B['shield'], 'middle, at the wall (+z = away from the wall)', 'empty coat of arms, 2.8 x 3.3')
simple('VillaBalcony', B['balc'], 'upper side of the floor, middle, at the outside face of the wall; reaches to z 12', 'balcony floor 10 wide 12 deep, boards and beams underneath. Lay Hs_T_FloorClay on it. House: Balustrade, BalustradePost at z 11.4', solids=[((0, -.5, 6), (10, 1.0, 12))])
simple('VillaCorbel', A['corbel'], 'upper edge, at the wall (+z = away)', 'stone arm under the balcony beams (upper edge at floor -1.1)', solids=[((0, -1, 1.5), (1, 2, 3))])
simple('VillaColumn', A['column'], 'middle of the foot', 'stone column 10.4 high under the balcony edge', solids=[((0, 5.2, 0), (1.6, 10.4, 1.6))], tags=['cover'])
def lime(s, x0): return flat(s, 'M6_Wall1', lambda u: np.stack([(u[:, 0] % 20.0 + x0) / 20, u[:, 1] / 12], 1))
def face(s, a, b, h0, h1, z, u0): s.add([(a[0], h0, a[1]), (b[0], h0, b[1]), (b[0], h1, b[1]), (a[0], h1, a[1])], [(0, 1, 2, 3)], [[(u0, h0), (u0 + math.dist(a, b), h0), (u0 + math.dist(a, b), h1), (u0, h1)]], 'basalt', k=0)
s = Shape(); face(s, (-5, .65), (5, .65), 1, 9.45, 0, 0); face(s, (5, -.65), (-5, -.65), 1, 9.45, 0, 10); s.add([(-5, 9.45, .65), (5, 9.45, .65), (5, 9.80, 0), (-5, 9.80, 0), (-5, 9.45, -.65), (5, 9.45, -.65)], [(0, 1, 2, 3), (3, 2, 5, 4)], [[(0, 9), (10, 9), (10, 9.6), (0, 9.6)]] * 2, 'basalt', k=0); face(s, (5, .65), (5, -.65), 1, 9.47, 0, 4); face(s, (-5, -.65), (-5, .65), 1, 9.47, 0, 6)
def cap(L):
    o = []; n = round(L / .77)
    for i in range(n):
        for sg in (1, -1): o.append(put(A['rt%d' % ((i * 2 + (sg > 0)) % 3)], at(-L / 2 + L * (i + .5) / n, 9.74 + .03 * (rand(i, sg) - .5), .02 * sg, 0 if sg > 0 else 180) @ at(rot=RX(20)) @ at(0, 0, 0, (rand(i, sg + 4) - .5) * 5, scale=(1, 1, .9))))
    return o + [put(A['ridge'], at(-L / 2 + i * L / 6 - .02, 9.86, 0, 90) @ at(scale=(1, 1, 1.0))) for i in range(6)]
M = Model('GardenWall', 'middle of the foot, long side along x', 'wall round the garden, 10 long, 10.3 high, 1.3 thick, painted foot band, tiles on top', kind='Stone', tags=['cover'], group=G2, attrs={'DoubleSided': True}); M.part('Wall', lime(s, 0)); M.part('Plinth', put(B['plinth'])); M.part('Tiles', cap(10)); M.solid((0, 4.9, 0), (10, 9.8, 1.4)); M.write()
s = Shape(); w = 1.2; [face(s, a, b, 1.1, 10.25, 0, u) for a, b, u in (((-w, w), (w, w), 3.6), ((w, w), (w, -w), 14.4), ((w, -w), (-w, -w), 12.6), ((-w, -w), (-w, w), 5.4))]
M = Model('GardenPillar', 'middle of the foot', 'gate pillar, 12.5 high. Gate: pillars at x -6.25 and +6.25. WallLantern (house) fits at 7.5 high', kind='Stone', tags=['cover'], group=G2); M.part('Wall', lime(s, 0)); M.part('Stone', put(B['pillar'])); M.solid((0, 5.45, 0), (2.6, 10.9, 2.6)); M.write()
