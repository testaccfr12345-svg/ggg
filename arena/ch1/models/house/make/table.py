"""Hs_Table: Vargo's chair, the long table, its chairs, the console. One house, one carpenter: mesquite, saddle leather, brass nails, forged iron.
The big chair is a friar's chair (leather slung between posts), not an office throne: he is a calm man who sits straight."""
from kit import *; from parts import *; import surfs
surf('blackmarble', col=(46, 47, 50), photo='acg_Marble016', tile=3.6, gain=1.1, chroma=.2, rough=.14, rgain=.3, bump=.05, grime=.35, big=.08, speck=.02, wear=.15, wearcol=(110, 110, 112), ao=.4)
surf('travertine', col=(176, 156, 126), photo='acg_Travertine009', tile=4, gain=1.2, chroma=.7, rough=.55, bump=.35, grime=.7, grimecol=(70, 58, 44), big=.1, wear=.3, wearcol=(200, 184, 156), ao=.55)
reset(); A = Atlas('Hs_Table', 1024)
def sling(s, x, a, b, sag, mat, n=5, m=3, thick=.05, back=True):
    """leather hung between two sides at x and -x, from point a to point b (y, z), hanging through by sag"""
    d = Vector((0, b[0] - a[0], b[1] - a[1])); nr = Vector((0, -d.z, d.y)).normalized(); fn = lambda o: (lambda u, v: Vector((x * (2 * u - 1), a[0], a[1])) + d * v + nr * (o - sag * (1 - (2 * u - 1) ** 2) * (.45 + .55 * math.sin(math.pi * v))))
    s.grid(fn(thick), n, m, mat)
    if back: s.grid(fn(0), n, m, mat, px=.6, flip=True)
    for v in (0, 1): s.add([fn(o)(i / n, v) for o in (0, thick) for i in range(n + 1)], [(i, i + 1, n + 2 + i, n + 1 + i) if not v else (i + 1, i, n + 1 + i, n + 2 + i) for i in range(n)], [[(i, 0), (i + 1, 0), (i + 1, .06), (i, .06)] for i in range(n)], mat, px=.5)
def friar(w, d, seat, back, arm, rake, big):
    """half chair (x > 0) and its leather. looks to +z"""
    s = Shape(); t = .30 if big else .24; x = w / 2 - t / 2; zf, zb = d / 2 - t / 2, -d / 2 + t / 2; top = lambda y: zb - max(0, y - seat) * rake
    s.box((x, (arm or seat + .16) / 2, zf), (t, arm or seat + .16, t), 'mesquite', .035, skip='y' + ('Y' if arm else ''), grain='y')
    L = back - seat; q = math.degrees(math.atan(rake)); s.box((x, seat / 2 + .05, zb), (t, seat + .1, t), 'mesquite', .035, skip='yY', grain='y'); s.box((x, seat + L / 2, top(seat + L / 2)), (t, L * 1.02, t), 'mesquite', .035, rot=RX(-q), skip='y', grain='y')
    s.lathe((x, back + .0, top(back)), [(t * .36, 0), (t * .30, .06), (t * .52, .16), (t * .46, .28), (0, .36)], 'brass' if big else 'mesquite', 8)                    # finial
    s.box((x, seat - .02, 0), (t * .62, .24, d - 2 * t), 'mesquite', .02, skip='zZ'); s.box((x, .42, 0), (t * .62, .2, d - 2 * t), 'mesquite', .025, skip='zZ')
    if arm: s.box((x + .02, arm + .06, .06), (.44, .15, d + .16), 'mesquite_top', .05, seg=2, dim='y')
    A.add(('big' if big else 'small') + 'half', s, mirror=True, group='big' if big else 'small')
    s = Shape(); xi = w / 2 - t
    s.box((0, .86 if big else .80, zf), (2 * xi, .62 if big else .40, t * .5), 'carved', .03, skip='xX', dim='z')                                                         # broad board in front, as on every friar's chair
    if big:
        for a, b in ((-.95, -.30), (-.24, .36), (.42, .95)): s.box(((a + b) / 2 * xi, .86, zf + t * .25 + .012), ((b - a) * xi, .40, .05), 'mesquite', .024, skip='z')
    s.box((0, .5, zb), (2 * xi, .2, t * .6), 'mesquite', .025, skip='xX', dim='z')
    leather = 'saddle' if big else 'saddledark'
    sling(s, w / 2 - .02, (seat + .10, d / 2 + .01), (seat + .10, -d / 2 + t * .4), .13, leather); y0, y1 = back - (1.95 if big else 1.32), back - .18; zz = lambda y: top(y) + t / 2
    sling(s, w / 2 - .02, (y0, zz(y0)), (y1, zz(y1)), .10, leather, m=4); n = 6 if big else 4
    s.box((0, seat - .02, zf + t / 2 + .012), (w - .04, .22, .03), leather, .012, skip='z')                                                                                 # leather folded down over the front
    nails(s, (-w / 2 + .12, seat - .02, zf + t / 2 + .028), (w / 2 - .12, seat - .02, zf + t / 2 + .028), 9 if big else 6, .045)
    for sx in (-1, 1): nails(s, (sx * (w / 2 - t / 2), y0 + .1, zz(y0 + .1) + .05), (sx * (w / 2 - t / 2), y1 - .1, zz(y1 - .1) + .05), n, .045)
    A.add(('big' if big else 'small') + 'mid', s, group='big' if big else 'small')
friar(3.1, 2.7, 1.55, 4.75, 2.72, .11, True); friar(2.2, 2.15, 1.5, 3.85, None, .12, False)
# ---- long table, half (x > 0): three planks, a board across the end, trestle, forged brace
L, W, H = 14.0, 4.4, 2.86; s = Shape(); w = W / 3
for i, sh in ((0, 'pl'), (1, 'pm'), (2, 'pl2')): s.box((L / 4 - .3, H - .13, -W / 2 + w * (i + .5)), (L / 2 - .6, .26, w - .012), 'mesquite_top', .025, skip='xX', share=sh, dim='y', edges='x')
s.box((L / 2 - .30, H - .13, 0), (.60, .27, W + .04), 'mesquite_top', .04, seg=2, dim='y')
for z in (-1.45, 1.45): s.prism([(z - .26, .30), (z + .26, .30), (z * 1.0 + .15, 1.0), (z + .22, 1.7), (z + .26, H - .5), (z - .26, H - .5), (z - .22, 1.7), (z - .15, 1.0)], 4.75, 5.15, 'mesquite', .04, plane='zy', skip='yY', grain='y', share='leg')
s.box((4.95, .16, 0), (.56, .32, 3.7), 'mesquite', .05, skip='y'); s.box((4.95, H - .38, 0), (.50, .26, 3.7), 'mesquite', .04, skip='yY'); s.box((4.95, 1.42, 0), (.26, .36, 2.6), 'mesquite', .03, skip='zZ')
A.add('tablehalf', s, mirror=True, group='table')
s = Shape()
for z in (-.62, .62): s.tube(curve([(4.9, 1.2, z), (3.6, .98, z * .9), (2.0, 1.55, z * .6), (.6, 2.35, z * .45), (0, 2.62, z * .4)], 3), .055, 'iron', 6, share='brace', caps=False)
s.lathe((3.6, 1.0, .558), [(.02, -.09), (.10, -.05), (.11, 0), (.10, .05), (.02, .09)], 'iron', 7, 'x', share='bead'); s.lathe((3.6, 1.0, -.558), [(.02, -.09), (.10, -.05), (.11, 0), (.10, .05), (.02, .09)], 'iron', 7, 'x', share='bead')
A.add('brace', s, mirror=True, group='table')
# ---- console: a slab of black marble on two feet of travertine, iron bar between them
s = Shape(); s.box((0, 2.92, 0), (6.0, .24, 1.75), 'blackmarble', .05, seg=2, dim='y'); s.tube([(-2.0, .95, 0), (2.0, .95, 0)], .06, 'iron', 6, caps=False)
for x in (-.55, .55): s.tube(curve([(x - .55, .95, 0), (x, 1.75, 0), (x + .55, .95, 0)], 4), .045, 'iron', 6, share='ironarc', caps=False)
s.lathe((0, .95, 0), [(.05, -.13), (.13, -.06), (.14, 0), (.13, .06), (.05, .13)], 'iron', 8, 'x'); A.add('slab', s, group='console')
s = Shape(); s.box((2.2, .19, 0), (1.0, .38, 1.36), 'travertine', .05, skip='y'); s.box((2.2, 2.68, 0), (1.0, .24, 1.36), 'travertine', .05, skip='Y')
s.prism([(1.80, .38), (2.60, .38), (2.46, .85), (2.40, 1.5), (2.52, 2.2), (2.60, 2.56), (1.80, 2.56), (1.88, 2.2), (2.0, 1.5), (1.94, .85)], -.52, .52, 'travertine', .05, skip='yY', grain='y'); A.add('foot', s, mirror=True, group='console')
A.bake()
M = Model('VargoChair', 'middle of the foot, looks to +z', 'seat 1.65 high, armrests 2.86', kind='Wood', group='1 hero'); M.part('Body', [put(A['bighalf']), put(A['bighalf'], at(mx=True)), put(A['bigmid'])]); M.solid((0, .85, 0), (3.1, 1.7, 2.7)); M.solid((0, 3.2, -1.35), (3.1, 3.2, .5)); M.write()
M = Model('DiningChair', 'middle of the foot, looks to +z', 'goes with LongTable, seat 1.6 high', kind='Wood', group='3 rich'); M.part('Body', [put(A['smallhalf']), put(A['smallhalf'], at(mx=True)), put(A['smallmid'])]); M.solid((0, .8, 0), (2.2, 1.6, 2.15)); M.solid((0, 2.7, -1.05), (2.2, 2.4, .4)); M.write()
M = Model('LongTable', 'middle of the foot, long side along x', 'eight to ten DiningChair fit: x -5.2 -2.6 0 2.6 5.2 at z +-3', kind='Wood', group='3 rich'); M.part('Body', [put(A['tablehalf']), put(A['tablehalf'], at(mx=True))]); M.part('Iron', [put(A['brace']), put(A['brace'], at(mx=True))]); M.solid((0, H - .15, 0), (L, .3, W)); M.solid((4.95, 1.3, 0), (.6, 2.6, 3.7)); M.solid((-4.95, 1.3, 0), (.6, 2.6, 3.7)); M.write()
M = Model('MarbleConsole', 'middle of the foot', 'stands with its long side to the wall', kind='Stone', group='3 rich'); M.part('Body', [put(A['slab']), put(A['foot']), put(A['foot'], at(mx=True))]); M.solid((0, 1.52, 0), (6, 3.04, 1.75)); M.write()
