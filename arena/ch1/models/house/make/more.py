"""Hs_More, Hs_MoreB: what the plan of the mansion asks for (maps/Map_M6): island of the kitchen, linen shelf, coats and boots of the men, and the things Vargo took from shops
that could not pay: counter, empty gun rack, barber chair, rolled rugs. Sizes are the ones of maps/Map_M6/layout.py"""
from kit import *; from parts import *; import surfs, painter
surf('islandpaint', like='greenpaint', col=(74, 92, 84), foot=.6); surf('block', like='oak', col=(150, 112, 72), wear=.7, wearcol=(184, 152, 110), big=.2, grime=.9); surf('pine', like='oak', col=(148, 112, 72), wear=.5, gain=.7)
surf('oilskin', col=(52, 56, 46), rough=.50, bump=.25, grime=.8, big=.22, bigs=1.2, wear=.35, wearcol=(92, 92, 76), weard=0, chips=0, ao=.65); surf('duster', like='saddle', col=(104, 72, 46), rough=.62, gain=.6); surf('wool', like='blanket', col=(66, 58, 52)); surf('boot', like='saddle', col=(60, 38, 25), foot=.35, footcol=(120, 104, 80), rough=.4); surf('bootb', like='boot', col=(34, 30, 28)); surf('sole', col=(26, 23, 21), rough=.85, dust=.3)
surf('sheet', like='linen', col=(206, 202, 188), stripe=((194, 189, 174), .05, 1), grime=.12, ao=.5, aod=.35); surf('towel', like='linen', col=(116, 134, 138), stripe=((106, 123, 128), .05, 1), grime=.12, ao=.5, aod=.35); surf('basket', like='canvas', col=(150, 116, 74), gain=1.6, tile=.7); surf('rope', col=(150, 128, 92), rough=.95, stripe=((104, 84, 58), .03), grime=.5); surf('black', col=(18, 18, 19), rough=.7)
surf('rugred', col=(122, 48, 38), photo='hessian_230', tile=1.1, gain=1.1, chroma=0, rgain=0, rough=.95, bump=.4, grime=.4, big=.14, stripe=((146, 116, 80), .42)); surf('rugblue', like='rugred', col=(50, 64, 84), stripe=((136, 128, 108), .27)); surf('rugsand', like='rugred', col=(134, 108, 76), stripe=((92, 56, 42), .55)); surf('rugback', col=(120, 102, 78), photo='hessian_230', tile=.9, gain=1.0, chroma=0, rough=.95, stripe=((70, 56, 40), .07, 1), grime=.5)
reset(); A = Atlas('Hs_More', 1024)
def ring3(s, x, y, z, out): s.box((x, y + .05, z), (.34, .12, .03), 'iron', .012, skip='Z' if out < 0 else 'z', share='plate3', twin='z'); s.tube([(x + .14 * math.cos(a), y + .03 + .15 * math.sin(a), z + .04 * out) for a in [math.pi + math.pi * i / 4 for i in range(5)]], .022, 'iron', 4, share='ring3', caps=False)
# ---- kitchen island 7 x 3.2 x 3: painted body like the kitchen row, thick block on top, both long sides closed (cover)
s = Shape(); W, H, D = 7.0, 3.2, 3.0; bw, bd = 6.5, 2.5; s.box((0, H - .15, 0), (W, .30, D), 'block', .045, dim='y'); s.box((0, .14, 0), (bw - .2, .28, bd - .3), 'black', skip='yY', px=.5, twin='xz')
for sg in (1, -1): # frames: uprights, rails, fields. +z side has a row of drawers above
    z = sg * (bd / 2 - .06); sk = 'z' if sg > 0 else 'Z'; xs = [-bw / 2, -bw / 6, bw / 6, bw / 2]
    for i, x in enumerate(xs): w = .22 if i in (0, 3) else .20; s.box((x + (.11 if i == 0 else -.11 if i == 3 else 0), 1.59, z), (w, 2.62, .12), 'islandpaint', .012, skip=sk + 'yY', twin='z', grain='y', share='istile%d' % (i in (0, 3)))
    for y in ((.38, 2.02, 2.80) if sg > 0 else (.38, 2.80)): s.box((0, y, z - sg * .008), (bw - .4, .20, .10), 'islandpaint', skip=sk + 'xX', twin='z', share='irail')
    for i in range(3):
        x0, x1 = xs[i] + (.22 if i == 0 else .10), xs[i + 1] - (.22 if i == 2 else .10)
        if sg > 0: panel(s, x0, .48, x1, 1.92, .12, 'islandpaint', z=z, both=False, share='ip%d' % (i % 2)); s.box(((x0 + x1) / 2, 2.41, z + .02), (x1 - x0 - .03, .54, .12), 'islandpaint', .02, skip='z', share='idraw%d' % (i % 2)); ring3(s, (x0 + x1) / 2, 2.40, z + .09, 1); knob(s, (x1 - .16 if i != 2 else x0 + .16, 1.55, z + .05), .06, .11, 'iron')
        else:
            q = Shape(); panel(q, -x1, .48, -x0, 2.70, .12, 'islandpaint', z=-z, both=False, share='x'); s.join(q, rot=RY(180), share=False)
for sx in (-1, 1): s.box((sx * (bw / 2 - .03), 1.59, 0), (.06, 2.62, bd - .04), 'islandpaint', skip='yYzZ' + ('x' if sx > 0 else 'X'), twin='x', grain='y')
s.tube([(3.24, 2.60, -.8), (3.40, 2.60, -.76), (3.40, 2.60, .76), (3.24, 2.60, .8)], .035, 'steel', 6, caps=False)
s.grid(lambda u, v: (3.40 + .05 * math.cos(math.pi * v) + (.02 * math.sin(u * 11) * abs(2 * v - 1)), 2.64 - abs(2 * v - 1) ** 1.0 * (1.25 if v < .5 else 1.05) + .05 * max(0, 1 - abs(2 * v - 1) * 6), -.45 + .85 * u), 6, 8, 'towel'); A.add('island', s, cull=False)
# ---- linen shelf 8 x 7 x 2: folded sheets, towels, a basket, boxes
s = Shape(); W, H, D = 8.0, 7.0, 1.9
for i, x in enumerate((-W / 2 + .08, 0, W / 2 - .08)): s.box((x, H / 2 - .05, 0), (.16, H - .1, D), 'pine', .015, skip='yY', grain='y', twin='x', share='lup')
s.box((0, H - .06, 0), (W, .12, D + .1), 'pine', .02, skip='', dim='yY'); s.box((0, 3.6, -D / 2 + .02), (W - .3, 6.7, .04), 'pine', skip='xXyY', grain='y', px=.4, tint=(.72, .70, .68), dim='z'); ys = [.36, 2.0, 3.62, 5.26]
for y in ys:
    for x in (-1.98, 1.98): s.box((x, y - .06, .02), (W / 2 - .24, .12, D - .10), 'pine', .012, skip='xXz', dim='y', share='lboard')
def stack(s, x, y, n, w, mat, k, d=1.35):
    """folded cloth: round folds at the front, one layer = .2"""
    h = .20; o = []; r = [(rand(i, k) - .5) * .10 for i in range(n)]
    for i in range(n): o += [(d / 2 + r[i] - .035, y + i * h + .012), (d / 2 + r[i], y + (i + .5) * h), (d / 2 + r[i] - .035, y + (i + 1) * h - .012)]
    o += [(-d / 2, y + n * h - .02), (-d / 2, y)]; s.prism(o, x - w / 2, x + w / 2, mat, plane='zy', skip='yz', grain='x', share='st%s%d%d' % (mat, n, k % 2), twin='x', dim='x', px=1.4)
for x, y, n, w, m, k in ((-3.15, 0, 6, 1.3, 'sheet', 1), (-1.7, 0, 5, 1.3, 'sheet', 2), (.75, 0, 3, 1.2, 'towel', 3), (-3.1, 1, 5, 1.3, 'towel', 4), (-1.6, 1, 6, 1.35, 'sheet', 1), (2.95, 1, 5, 1.3, 'sheet', 2), (-2.95, 2, 6, 1.3, 'sheet', 1), (.85, 2, 5, 1.3, 'towel', 4), (2.4, 2, 3, 1.25, 'towel', 3), (-1.35, 3, 4, 1.3, 'sheet', 2), (3.05, 3, 6, 1.3, 'sheet', 1)): stack(s, x, ys[y], n, w, m, k)
s.lathe((2.65, ys[0], .05), [(0, 0), (.62, 0), (.74, .95), (.80, 1.0), (.74, 1.02), (.66, .92), (0, .88)], 'basket', 12, sz=.95); s.box((1.0, ys[1] + .42, .05), (1.5, .84, 1.4), 'kraft', .02, rot=RY(5), skip='y'); s.box((-2.85, ys[3] + .36, .05), (1.4, .72, 1.4), 'kraft', .02, rot=RY(-4), skip='y'); s.box((1.0, ys[3] + .30, .05), (1.7, .60, 1.4), 'kraft', .02, rot=RY(3), skip='y'); A.add('linen', s)
# ---- coats of the men: panelled wall, shelf, forged hooks, three long coats, one hook stays empty
s = Shape(); W = 6.0; n = 8
for i in range(n): s.box((-W / 2 + W * (i + .5) / n, 2.75, .05), (W / n - .02, 5.5, .10), 'islandpaint', .015, skip='zyY', grain='y', edges='y', share='wb%d' % (i % 3))
s.box((0, 5.62, .10), (W, .50, .20), 'mesquite', .03, skip='z'); s.box((0, 6.52, .48), (W, .12, .96), 'mesquite', .02, skip='z', dim='Y'); s.box((0, .22, .09), (W, .44, .18), 'mesquite', .03, skip='zy')
for x in (-2.75, 2.75): s.prism([(.20, 5.88), (.20, 6.46), (.86, 6.46), (.86, 6.36), (.44, 6.16), (.32, 5.88)], x - .06, x + .06, 'mesquite', .01, plane='zy', twin='x', share='cbr')
HX = (-2.3, -.78, .74, 2.26)
for x in HX: s.tube(curve([(x, 5.72, .20), (x, 5.60, .42), (x, 5.70, .58), (x, 5.86, .60)], 2), .035, 'iron', 5, share='chook')
def coat(s, x, top, h, mat, k, w=.62, flare=.24):
    def f(u, v):
        t = -math.pi * .5 + math.pi * u; a = w * min(1, .30 + v * 9) * (1 - .08 * math.exp(-((v - .42) / .16) ** 2)) + flare * v * v; b = .16 + .16 * min(1, v * 7) + .10 * v; fold = .07 * v * math.sin(u * 19 + k) + .03 * math.sin(u * 7 + v * 5 + k); y = top - h * v - .34 * abs(math.sin(t)) * max(0, 1 - v * 5) + (.05 * math.sin(u * 9 + k) if v > .95 else 0); z = .16 + (b + fold) * math.cos(t) - .07 * math.exp(-((u - .52) / .045) ** 2) * min(1, v * 4); return (x + a * math.sin(t) + .02 * k * v, y, max(.13, z))
    s.grid(f, 14, 7, mat, px=.9, flip=True)
    for sx in (-1, 1): s.tube([(x + sx * (w - .08), top - .36, .26), (x + sx * (w + .07), top - h * .30, .30), (x + sx * (w + .02), top - h * .55, .40), (x + sx * (w - .02), top - h * .60, .42)], [.15, .17, .14, .15], mat, 7, px=.9, share='slv%d%d' % (k, sx > 0))
    s.sweep([(x - .22, top - .12, .20), (x - .16, top + .04, .34), (x, top - .16, .46), (x + .16, top + .04, .34), (x + .22, top - .12, .20)], [(0, -.10), (.05, -.10), (.06, .07), (0, .08)], mat, up=(0, 1, 0), soft=True, px=.8)
coat(s, HX[0], 5.62, 4.3, 'oilskin', 1); coat(s, HX[1], 5.62, 3.2, 'wool', 2, .58, .10); coat(s, HX[3], 5.62, 4.0, 'duster', 3)
s.box((-1.9, 6.82, .5), (1.5, .48, .8), 'kraft', .02, rot=RY(4), skip='y'); s.cushion((1.5, 6.74, .5), (1.7, .34, .8), 'blanket', .03, .12, 3, rot=RY(-3), skip='y'); A.add('coats', s)
# ---- bench with boots under it
s = Shape(); s.box((0, 1.51, 0), (5.0, .18, 1.6), 'mesquite', .035, dim='y'); s.box((0, 1.33, .62), (4.6, .18, .08), 'mesquite', skip='xXY', twin='z', share='brail'); s.box((0, 1.33, -.62), (4.6, .18, .08), 'mesquite', skip='xXY', twin='z', share='brail')
for sx in (-1, 1): s.box((sx * 2.28, .71, 0), (.16, 1.42, 1.4), 'mesquite', .02, skip='yY', grain='y', twin='x', share='bside')
for i in range(3): s.box((0, .30, -.44 + i * .44), (4.4, .08, .34), 'mesquite', .01, skip='xX', dim='y', share='bslat')
def boot(s, x, z, yaw, mat, h=.80, k=0):
    M = RY(yaw); o = [(-.33, .07), (.62, .07), (.68, .14), (.60, .27), (.34, .36), (.13, .48), (.10, h), (-.30, h - .03), (-.31, .30)]; p = Vector((x, .34, z)); s.prism(o, -.16, .16, mat, .05, at=p, rot=M, plane='zy', skip='y', grain='y', share='bt%s%d' % (mat, k), twin='x'); s.box(p + M @ Vector((0, .035, .16)), (.36, .07, 1.04), 'sole', .015, rot=M, skip='', share='sole'); s.box(p + M @ Vector((0, h - .008, -.10)), (.24, .012, .32), 'black', rot=M, skip='xXyzZ', share='bhole', px=.6)
for x, z, y, m, h in ((-1.75, .05, 8, 'boot', .80), (-1.32, .02, -3, 'boot', .80), (-.35, .0, 5, 'bootb', .72), (.08, .06, 12, 'bootb', .72), (1.35, -.05, -6, 'boot', .66), (1.80, .06, 2, 'boot', .66)): boot(s, x, z, y, m, h, int(h * 100))
A.add('bench', s)
# ---- three rolled rugs, tied up: 6 long, two below, one on top
s = Shape()
def roll(s, x, y, r, L, mat, k, turn=0):
    m = 14; R = RX(90) @ RY(turn); s.lathe((x, y, -L / 2), [(r, 0), (r, L)], mat, m, 'z', smooth=True, sx=1.0, sz=.95)
    for e in (0, 1): s.lathe((x, y, -L / 2 + (L if e else 0)), [(r, 0), (r * .86, -.03), (r * .80, .01), (r * .62, -.03), (r * .56, .01), (r * .36, -.03), (r * .30, .01), (0, -.03)], 'rugback', m, 'z', RY(180) if not e else None, sx=1.0, sz=.95, share='rend%d' % int(r * 100))
    a = math.radians(turn); s.box((x + (r + .01) * math.cos(a), y + (r * .95 + .01) * math.sin(a), 0), (.36, .06, L), mat, .02, rot=RZ(turn - 90 + 4), skip='yzZ', px=.8)
    for z in (-L * .30, L * .28): s.lathe((x, y, z), [(r * .99, -.06), (r + .045, -.03), (r + .045, .03), (r * .99, .06)], 'rope', m, 'z', sx=1.0, sz=.95, share='tie')
roll(s, -.60, .57, .60, 6.0, 'rugred', 1, 60); roll(s, .60, .55, .58, 5.7, 'rugblue', 2, 130); roll(s, .02, 1.56, .58, 5.9, 'rugsand', 3, 35); A.add('rolls', s); A.bake()
G = '11 plan of the mansion'
def one(A, name, u, piv, note, kind, solid, tags=()):
    M = Model(name, piv, note, kind=kind, tags=list(tags), group=G); M.part('Body', put(A[u])); [M.solid(*q) for q in solid]; M.write()
one(A, 'KitchenIsland', 'island', 'middle of the foot, drawers look to +z', 'work table in the middle of the kitchen, closed on all sides', 'Wood', [((0, 1.6, 0), (6.7, 3.2, 2.7))], ['cover']); one(A, 'LinenShelf', 'linen', 'middle of the foot, looks to +z', 'open shelf with folded sheets, towels, boxes', 'Wood', [((0, 3.5, 0), (8, 7, 1.9))], ['cover'])
M = Model('CoatRow', 'at the wall, middle, foot (+z = room)', 'boards, shelf and hooks with three long coats, one hook is empty', kind='Cloth', group=G); M.part('Body', put(A['coats'])); M.solid((0, 3.3, .3), (6, 6.6, .6)); M.write()
one(A, 'ShoeBench', 'bench', 'middle of the foot', 'low bench, boots under it', 'Wood', [((0, .8, 0), (5, 1.6, 1.6))]); one(A, 'RolledRugs', 'rolls', 'middle of the foot, 6 long along z', 'three rugs, rolled and tied: taken from a shop', 'Cloth', [((0, .57, 0), (2.36, 1.14, 5.8)), ((0, 1.56, 0), (1.1, 1.1, 5.8))], ['cover'])
# =============================================================== things of the shops
surf('counter', like='walnut', col=(104, 68, 42), foot=.6, wear=.6); surf('countertop', like='walnut', col=(120, 82, 52), wear=.7, rough=.34, big=.25); surf('barber', like='saddle', col=(98, 34, 28), wear=.6, wearcol=(140, 78, 62)); surf('felt2', col=(44, 60, 46), rough=.95, bump=.2, fine=.6, grime=.4, big=.12); surf('oxblood', like='saddle', col=(82, 38, 27), wearcol=(140, 84, 58)); surf('rackwood', like='walnut', col=(92, 60, 38))
reset(); B = Atlas('Hs_MoreB', 1024)
# ---- shop counter 8 x 3.2 x 2.6: buyers stand at +z. Glass case above (empty), wood below, back with drawers
s = Shape(); W, H, D = 8.0, 3.2, 2.6; s.box((0, H - .08, 0), (W, .16, D), 'countertop', .03, dim='y'); s.box((0, H - .08, D / 2 + .01), (W - .1, .06, .02), 'brass', skip='zxXyY', px=.8); s.box((0, .14, 0), (W - .3, .28, D - .4), 'black', skip='yY', px=.5, twin='xz')
s.box((0, 1.0, .62), (W - .2, 1.46, 1.16), 'counter', skip='zyY', dim='Y', twin='x'); nf = 4; fw = (W - .4) / nf
for i in range(nf): x0 = -W / 2 + .2 + fw * i; q = Shape(); panel(s, x0 + .10, .46, x0 + fw - .10, 1.54, .06, 'counter', deep=.05, field=.03, z=D / 2 - .10 + .04, both=False, share='cp%d' % (i % 2))
for x in [-W / 2 + .2 + fw * i for i in range(nf + 1)]: s.box((x, 1.0, D / 2 - .06), (.20, 1.46, .10), 'counter', .01, skip='zyY', grain='y', share='cst')
for y in (.36, 1.64): s.box((0, y, D / 2 - .06), (W - .4, .20, .09), 'counter', skip='zxX', share='crl')
# the case: floor, back, two ends, four posts, one empty glass shelf
y0, y1 = 1.74, H - .16; s.box((0, y0 + .02, .62), (W - .2, .04, 1.16), 'felt2', skip='yxXzZ'); s.box((0, (y0 + y1) / 2, .06), (W - .2, y1 - y0, .06), 'counter', skip='zxXyY', grain='x'); [s.box((sx * (W / 2 - .13), (y0 + y1) / 2, .62), (.06, y1 - y0, 1.16), 'counter', skip='yYzZ', twin='x', share='cend', grain='y') for sx in (-1, 1)]
for x in (-W / 2 + .13, -W / 6, W / 6, W / 2 - .13): s.box((x, (y0 + y1) / 2, D / 2 - .08), (.09, y1 - y0, .09), 'brass', skip='yY', twin='xz', share='cpost', px=.9)
s.box((0, y0 + .04, D / 2 - .08), (W - .3, .08, .10), 'brass', skip='yxX', share='cbar', px=.9); s.box((0, y1 - .03, D / 2 - .08), (W - .3, .06, .10), 'brass', skip='YxXz', px=.9)
# back: body, three drawers, open bays with a shelf
s.box((0, 1.66, -.06), (W - .2, 2.76, .10), 'counter', skip='Zz', px=.3, dim='xy'); s.box((0, 2.66, -.60), (W - .2, .76, 1.10), 'counter', skip='ZyY', twin='x', dim='z')
for i in range(3): x = (i - 1) * 2.6; s.box((x, 2.66, -1.17), (2.44, .62, .06), 'counter', .02, skip='Z', share='cdr%d' % (i % 2)); ring3(s, x, 2.66, -1.20, -1)
for x in (-W / 2 + .16, -1.3, 1.3, W / 2 - .16): s.box((x, 1.29, -.60), (.12, 2.0, 1.10), 'counter', .01, skip='yYZ', twin='x', grain='y', share='cbay')
for y in (.32, 1.30): s.box((0, y, -.58), (W - .3, .08, 1.02), 'counter', skip='xXZ', dim='y', share='cbd')
s.box((0, 1.27, -.115), (W - .2, 2.0, .01), 'counter', skip='ZxXyY', px=.5, tint=(.6, .6, .6)); B.add('counter', s, cull=False)
# ---- gun rack 7 x 6.6 x 1.6, empty: the wood is pale where the guns stood for years
s = Shape(); W, H, D = 7.0, 6.6, 1.6; s.box((0, 1.0, 0), (W, 1.92, D), 'rackwood', .02, skip='yY', twin='x', dim='z'); s.box((0, 1.98, .02), (W + .1, .12, D + .1), 'rackwood', .025, skip='y'); s.box((0, .10, .02), (W + .06, .20, D + .06), 'rackwood', .02, skip='yY', twin='x')
for sx in (-1, 1): s.box((sx * 1.72, 1.08, D / 2 + .03), (3.2, 1.44, .08), 'rackwood', .02, skip='z', share='gdr'); [ring3(s, sx * 1.72 + d, 1.10, D / 2 + .09, 1) for d in (-.8, .8)]; s.box((sx * (W / 2 - .08), 4.2, -.25), (.16, 4.4, 1.05), 'rackwood', .015, skip='yY', twin='x', grain='y', share='gup')
s.box((0, 6.48, -.22), (W + .14, .22, 1.24), 'rackwood', .05, dim='yz'); s.box((0, 6.28, .26), (W - .3, .26, .08), 'rackwood', .01, skip='xXY'); NG = 8; gx = [-2.94 + 5.88 * i / (NG - 1) for i in range(NG)]
def rail(y, z0, z1, r, mat):
    o = [(-W / 2 + .16, z0), (W / 2 - .16, z0), (W / 2 - .16, z1)]
    for x in gx[::-1]: o += [(x + r, z1), (x + r * .72, z1 - r * .72), (x, z1 - r), (x - r * .72, z1 - r * .72), (x - r, z1)]
    o += [(-W / 2 + .16, z1)]; s.prism(o, y - .08, y + .08, mat, plane='xz', skip='xXz', grain='x', dim='y')
rail(5.35, -.72, -.10, .15, 'rackwood'); rail(2.12, -.72, .34, .26, 'rackwood'); s.box((0, 2.07, -.2), (W - .34, .05, 1.0), 'felt2', skip='xXyzZ'); s.box((0, 5.44, -.36), (W - .4, .012, .30), 'felt2', skip='xXyzZ', px=.8); B.add('rack', s, cull=False)
s = Shape(); s.add([(-W / 2 + .16, 2.04, -.72), (W / 2 - .16, 2.04, -.72), (W / 2 - .16, 6.38, -.72), (-W / 2 + .16, 6.38, -.72)], [(0, 1, 2, 3)], [[(0, 0), (6.68, 0), (6.68, 4.34), (0, 4.34)]], 'rackwood', tint=(1.25, 1.22, 1.18)); B.add('rackback', s, floating=True, cull=False); s = Shape(); s.box((0, 4.2, -.755), (W - .2, 4.4, .05), 'rackwood', skip='ZxXyY', px=.4); B.add('rackrear', s, cull=False)
def ghosts(w=668, h=434):
    from PIL import Image, ImageDraw, ImageFilter
    I = Image.new('L', (w, h), 150); d = ImageDraw.Draw(I)
    for i, x in enumerate(gx): X = (x + W / 2 - .16) / 6.68 * w; t = [0, 14, 4, 22, 10, 0, 26, 8][i]; d.polygon([(X - 5, 40 + t), (X + 5, 40 + t), (X + 7, 210), (X + 11, 235), (X + 12, 290), (X + 20, 330), (X + 24, h - 8), (X - 16, h - 8), (X - 12, 330), (X - 9, 290), (X - 8, 210)], fill=246)
    a = np.asarray(I.filter(ImageFilter.GaussianBlur(3.0))).astype(np.float32) / 255; n = painter.noise(h, w, 9, 3); a = np.clip(a * (.92 + .16 * n), 0, 1); return np.repeat(a[..., None], 3, 2)
B.paint('rackback', ghosts(), .0)
# ---- barber chair: enamel foot, chrome, cracked red leather
s = Shape(); s.lathe((0, 0, 0), [(1.02, 0), (1.02, .10), (.92, .20), (.42, .34), (.30, .50), (.28, 1.02), (.40, 1.10)], 'enamelw', 16); s.lathe((0, .10, 0), [(1.03, -.02), (1.05, .02), (1.03, .06)], 'chrome', 16, px=.7); B.add('bfoot', s)
s = Shape(); s.box((0, 1.22, .05), (1.9, .24, 1.9), 'enamelw', .05, dim='y'); s.cushion((0, 1.52, .10), (2.0, .46, 2.0), 'barber', .08, .14, 4, skip='y', grain='x')
s.cushion((0, 2.62, -1.02), (1.96, 1.95, .44), 'barber', .08, .14, 4, rot=RX(-12), grain='y'); [s.tube([(sx * .30, 3.45, -1.24), (sx * .30, 3.86, -1.32)], .035, 'chrome', 6, caps=False, share='hbar') for sx in (-1, 1)]; s.cushion((0, 3.92, -1.26), (.96, .46, .30), 'barber', .05, .12, 3, rot=RX(-14), grain='x')
for sx in (-1, 1):
    s.prism([(-1.12, 1.26), (.92, 1.26), (1.02, 1.42), (.92, 1.62), (.70, 1.70), (.78, 2.30), (.66, 2.42), (-.92, 2.42), (-1.16, 2.24), (-1.02, 1.80)], sx * 1.04 - .07 + sx * .10, sx * 1.04 + .07 + sx * .10, 'enamelw', .025, plane='zy', twin='x', grain='z', share='barm'); s.cushion((sx * 1.20, 2.52, -.12), (.34, .22, 1.45), 'barber', .03, .10, 3, share='bpad')
    s.tube([(sx * .72, 1.16, .95), (sx * .72, 1.00, 1.30), (sx * .72, .52, 1.66), (sx * .72, .42, 1.72)], .05, 'chrome', 6, share='bleg')
s.box((0, .46, 1.70), (1.7, .07, .62), 'chrome', .02, rot=RX(-16)); s.box((0, .50, 1.71), (1.42, .03, .44), 'black', rot=RX(-16), skip='y'); s.tube([(1.02, 1.30, -.30), (1.42, 1.22, -.30), (1.50, 1.24, -.28)], .035, 'chrome', 6); s.lathe((1.46, 1.24, -.28), [(0, 0), (.07, .02), (.07, .16), (0, .20)], 'black', 7, 'x'); B.add('bseat', s, cull=False)
# ---- wing chair in ox blood leather: worn arms, brass nails, turned feet
s = Shape(); s.box((0, .80, .02), (2.5, .60, 2.3), 'oxblood', .06, skip='yY'); s.cushion((0, 1.30, .22), (1.92, .56, 2.1), 'oxblood', .08, .15, 4, skip='y', grain='x', fn=lambda p: (p.x, p.y - .08 * (1 - (p.x / .96) ** 2) * (p.y > 0), p.z)); s.cushion((0, 2.75, -1.02), (2.05, 2.95, .52), 'oxblood', .10, .20, 5, rot=RX(-9), grain='y', skip='y')
for sx in (-1, 1):
    s.cushion((sx * 1.22, 1.62, .10), (.52, 1.32, 2.4), 'oxblood', .03, .20, 4, skip='y', grain='z'); s.prism([(-1.25, 2.1), (-.10, 2.1), (-.02, 2.6), (-.18, 3.3), (-.52, 3.92), (-.98, 4.12), (-1.42, 4.02), (-1.36, 3.0)], sx * 1.14 - .13, sx * 1.14 + .13, 'oxblood', .07, plane='zy', twin='x', grain='y', share='wing')
    nails(s, (sx * 1.22 - .17, 1.05, 1.325), (sx * 1.22 - .17, 2.0, 1.325), 5, .03); nails(s, (sx * 1.22 + .17, 1.05, 1.325), (sx * 1.22 + .17, 2.0, 1.325), 5, .03)
    for z in (-1.0, 1.0): turned(s, (sx * 1.05, 0, z), .52, [(.07, 0), (.11, .15), (.08, .35), (.13, .7), (.13, 1)], 'mesquite', 8, share='wfoot')
nails(s, (-1.0, .56, 1.18), (1.0, .56, 1.18), 9, .03); B.add('wing', s); B.bake()
M = Model('ShopCounter', 'middle of the foot, buyers stand at +z', 'old shop counter: glass case (empty), drawers and open bays at the back. CaseGlass breaks', kind='Wood', tags=['cover', 'breakable'], group=G); M.part('Body', put(B['counter'])); g = Shape(); g.box((0, 2.41, 1.21), (7.72, 1.10, .03), 'black', skip='xXyY'); M.part('CaseGlass', plain(g), color=(190, 206, 206), material='Glass', transparency=.65); M.solid((0, 1.6, 0), (8, 3.2, 2.6)); M.e['breaks'] = ['CaseGlass']; M.write()
M = Model('GunRackEmpty', 'middle of the foot, looks to +z', 'rack for eight long guns, empty. The boards are pale where they stood', kind='Wood', tags=['cover'], group=G); M.part('Body', [put(B['rack']), put(B['rackback']), put(B['rackrear'])]); M.solid((0, 1.0, 0), (7, 2.0, 1.6)); M.solid((0, 4.2, -.5), (7, 4.6, .6)); M.write()
M = Model('BarberChair', 'middle of the foot, looks to +z', 'barber chair, Seat turns on its foot', kind='Metal', tags=['cover'], group=G); M.part('Foot', put(B['bfoot'])); M.part('Seat', put(B['bseat'])); M.hinge('Seat', (0, 1.1, 0), (0, 1, 0), (0, 180)); M.solid((0, .55, 0), (1.4, 1.1, 1.4)); M.solid((0, 1.6, .05), (2.5, 1.0, 2.2)); M.solid((0, 3.0, -1.1), (2.0, 2.2, .6)); M.write()
one(B, 'GrandfatherChair', 'wing', 'middle of the foot, looks to +z', 'wing chair in ox blood leather, worn at the arms', 'Cloth', [((0, .9, .1), (2.9, 1.8, 2.5)), ((0, 2.9, -1.0), (2.4, 2.5, .7))])
