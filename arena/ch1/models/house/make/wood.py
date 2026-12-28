"""Hs_Wood: bookshelf full of books, loose books, wardrobe, and the lamps of ordinary rooms and of the mansion"""
from kit import *; from parts import *; import surfs
surf('shelfwood', like='oak', col=(118, 82, 50)); surf('wardrobe', like='walnut', col=(88, 58, 38), wear=.45); surf('black', col=(20, 19, 18), rough=.7); surf('candle', col=(214, 204, 178), rough=.6, grime=.4)
reset(); A = Atlas('Hs_Wood', 1024)
# ---- ten books (cloth and leather, gold lines, no words)
B = [(.20, 1.30, (.42, .16, .12)), (.26, 1.46, (.14, .20, .28)), (.16, 1.18, (.52, .42, .26)), (.30, 1.52, (.20, .15, .10)), (.18, 1.36, (.16, .26, .20)), (.23, 1.24, (.58, .52, .42)), (.14, 1.10, (.36, .20, .14)), (.28, 1.40, (.30, .10, .09)), (.19, 1.44, (.24, .24, .26)), (.22, 1.20, (.44, .32, .16))]
def book(s, i, p, rot=None, d=.92):
    t, h, c = B[i]; R = rot or I3; o = Vector(p); s.box(o + R @ Vector((0, h / 2, 0)), (t, h, d), 'book', .012, rot=R, skip='y', grain='y', share='bk%d' % i, tint=c, edges='y'); s.box(o + R @ Vector((0, h + .001, -.02)), (t - .05, .012, d - .06), 'pages', rot=R, skip='yxXzZ', share='pg%d' % i)
    for y in ((.16, .84) if i % 3 else (.12, .2, .80, .88)): s.box(o + R @ Vector((0, h * y, d / 2 + .002)), (t * .92, .022 if i % 2 else .035, .004), 'goldline', rot=R, skip='xXyYz', share='gl%d' % (i % 4), px=.7)
def row(s, x0, x1, y, z, seed):
    x = x0; k = 0
    while True:
        i = int(rand(seed, k) * 10); t, h, c = B[i]; k += 1
        if x + t > x1: break
        if rand(seed, k + 50) > .93 and x + .7 < x1: a = 12 + 10 * rand(seed, k + 9); w = h * math.sin(math.radians(a)); book(s, i, (x + t / 2 + w, y, z), RZ(a)); x += t + w + .03; continue
        if rand(seed, k + 80) > .95: x += .35; continue
        book(s, i, (x + t / 2, y, z + (rand(seed, k + 20) - .7) * .10)); x += t + .012
s = Shape(); W, H, D = 4.4, 7.7, 1.25
for sx in (-1, 1): s.box((sx * (W / 2 - .07), H / 2, 0), (.14, H, D), 'shelfwood', .02, skip='y', grain='y', twin='x', share='side')
s.box((0, H - .05, 0), (W + .10, .14, D + .08), 'shelfwood', .03, dim='y'); s.box((0, H / 2, -D / 2 + .03), (W - .2, H - .2, .04), 'shelfwood', skip='xXyYz', grain='y', px=.6, tint=(.6, .6, .6)); s.box((0, .16, D / 2 - .08), (W - .28, .32, .08), 'shelfwood', .01, skip='xXyz')
ys = [.36, 2.16, 3.96, 5.70]
for y in ys: s.box((0, y - .05, 0), (W - .28, .11, D - .06), 'shelfwood', .012, skip='xXz', dim='y')
row(s, -2.0, 1.95, ys[0], .02, 3); row(s, -2.0, .9, ys[1], .02, 11); row(s, -2.0, 1.6, ys[2], .02, 7); row(s, -1.2, 2.0, ys[3], .02, 23)
for i, (b, a) in enumerate(((3, 4), (1, -7), (7, 2))): s.box((1.45, ys[1] + .15 + i * .29 - .02, .02), (1.30, .26, .92), 'book', .012, rot=RY(a), skip='', share='flat%d' % i, tint=B[b][2])
s.box((-1.65, ys[3] + .36, 0), (.6, .72, .6), 'kraft', .02, rot=RY(12), skip='y'); A.add('shelf', s)
s = Shape(); row(s, -1.55, 1.55, 0, 0, 31); A.add('row', s); s = Shape()
for i, (b, a) in enumerate(((7, 5), (3, -12), (1, 20), (9, -4))): s.box((.02 * i, .13 + i * .262, 0), (1.35 - .05 * i, .25, .95), 'book', .012, rot=RY(a), skip='y' if i == 0 else '', share='stk%d' % i, tint=B[b][2]); s.box(Vector((.02 * i, .13 + i * .262, 0)) + RY(a) @ Vector((0, 0, -.478)), (1.24 - .05 * i, .18, .01), 'pages', rot=RY(a), skip='xXyYZ', share='pge%d' % i)
A.add('stack', s)
# ---- wardrobe: two doors with an old mirror stripe, drawer below
s = Shape(); W, H, D = 5.0, 7.8, 2.1
for sx in (-1, 1): s.box((sx * (W / 2 - .08), H / 2, 0), (.16, H - .2, D), 'wardrobe', .02, skip='y', grain='y', twin='x', share='wside')
s.box((0, H - .10, .03), (W + .30, .20, D + .22), 'wardrobe', .06, dim='y'); s.box((0, H - .28, .0), (W + .10, .16, D + .10), 'wardrobe', .03, skip='Y'); s.box((0, .20, 0), (W + .12, .40, D + .10), 'wardrobe', .04, skip='y'); s.box((0, H / 2, -D / 2 + .05), (W - .3, H - .6, .05), 'wardrobe', skip='xXyYz', px=.5, tint=(.5, .5, .5)); s.box((0, 1.62, 0), (W - .3, .12, D - .1), 'wardrobe', skip='xXz', dim='y'); s.tube([(-W / 2 + .15, 6.6, 0), (W / 2 - .15, 6.6, 0)], .06, 'steel', 6, caps=False, px=.6); A.add('ward', s, cull=False)
s = Shape(); w, h = 2.32, 5.68; framed(s, w, h, .16, 'wardrobe', (1,), (1, 1.7), stile=.34, top=.34, foot=.36, mid=.3, y0=0); knob(s, (w - .17, 2.7, .08), .07, .14, 'brass'); A.add('wdoor', s, floating=True, moving=True)
s = Shape(); s.box((0, .56, 0), (W - .36, 1.10, .16), 'wardrobe', .025); s.box((0, .56, .08), (W - 1.0, .62, .05), 'wardrobe', .03, skip='z'); [ring(s, (x, .58, .12), out=1, mat='brass') for x in (-1.3, 1.3)]; s.box((0, .5, -.95), (W - .5, .9, 1.7), 'wardrobe', skip='ZY', px=.4); A.add('wdrawer', s, floating=True, moving=True)
# ---- lamps. Shade is an own mesh (it glows when the lamp is on), Bulb = Neon
def shade(s, y, r0, r1, h, t=.02, n=14): s.lathe((0, y, 0), [(r0 - t, 0), (r0, 0), (r1, h), (r1 - t, h), (r0 - t, .001)], 'lampshade', n)
s = Shape(); s.lathe((0, 0, 0), [(.42, 0), (.44, .05), (.40, .10), (.18, .16), (.30, .30), (.46, .62), (.42, .95), (.22, 1.18), (.10, 1.26), (.10, 1.34)], 'glaze', 14); s.lathe((0, 1.34, 0), [(.05, 0), (.05, .30), (.08, .30), (.08, .42), (0, .42)], 'brass', 8); A.add('tl', s); s = Shape(); shade(s, 1.52, .86, .56, .95); A.add('tls', s, floating=True, cull=False)
s = Shape(); s.lathe((0, 0, 0), [(.72, 0), (.74, .06), (.66, .11), (.12, .16), (.06, .24), (.055, 2.4), (.10, 2.44), (.10, 2.52), (.05, 2.56), (.045, 4.70)], 'brass', 12); A.add('fl', s); s = Shape(); shade(s, 4.55, 1.05, .72, 1.05, n=16); A.add('fls', s, floating=True, cull=False)
s = Shape(); s.lathe((0, 0, 0), [(.62, -.10), (.60, -.02), (.46, 0)], 'brass', 16); A.add('cl', s, floating=True, cull=False); s = Shape(); s.lathe((0, 0, 0), [(0, -.62), (.34, -.58), (.62, -.44), (.80, -.24), (.84, -.12), (.62, -.08)], 'opal', 18); A.add('cls', s, floating=True, cull=False)
s = Shape(); s.box((0, 0, .03), (.34, .62, .06), 'brass', .02, skip='z'); s.tube(curve([(0, -.10, .05), (0, -.22, .22), (0, -.12, .42), (0, .02, .44)], 3), .035, 'brass', 6, caps=False); s.lathe((0, 0, .44), [(.0, 0), (.10, .02), (.10, .06), (.05, .08), (.05, .20)], 'brass', 8); A.add('wl', s, floating=True); s = Shape(); s.lathe((0, .16, .44), [(.40, 0), (.42, 0), (.27, .52), (.25, .52), (.40, .001)], 'lampshade', 12); A.add('wls', s, floating=True, cull=False)
# mansion: forged bracket with two candles
s = Shape(); s.prism([(-.16, -.75), (.16, -.75), (.22, -.45), (.12, 0), (.22, .45), (0, .80), (-.22, .45), (-.12, 0), (-.22, -.45)], 0, .06, 'iron', .015, skip='z'); 
for sx in (-1, 1): s.tube(curve([(0, -.30, .05), (sx * .20, -.52, .30), (sx * .50, -.40, .46), (sx * .56, -.12, .48)], 3), .036, 'iron', 6, caps=False, share='sarm'); s.lathe((sx * .56, -.12, .48), [(.03, 0), (.16, .03), (.20, .09), (.18, .10), (.09, .06), (.085, .05)], 'iron', 10, share='sdish'); s.lathe((sx * .56, -.07, .48), [(.075, 0), (.075, .52), (.05, .55), (0, .54)], 'candle', 8, share='scandle')
A.add('sconce', s, floating=True); A.bake()
GLOW = dict(color=(255, 210, 146), material='Neon')
def bulb(p, r=.12, sy=1.3): s = Shape(); s.lathe(p, [(0, -r * sy), (r * .8, -r * sy * .6), (r, 0), (r * .8, r * sy * .6), (0, r * sy)], 'black', 8); return plain(s)
M = Model('BookShelf', 'middle of the foot, looks to +z', 'full of old books, 7.8 high', kind='Wood', tags=['cover'], group='7 rooms'); M.part('Body', put(A['shelf'])); M.solid((0, 3.88, 0), (4.4, 7.76, 1.25)); M.write()
M = Model('BooksRow', 'middle, on the shelf', 'a row of books 3.1 long for any shelf', kind='Paper', group='7 rooms'); M.part('Body', put(A['row'])); M.write(); M = Model('BooksStack', 'middle, on the table', 'four books on each other', kind='Paper', group='7 rooms'); M.part('Body', put(A['stack'])); M.write()
M = Model('Wardrobe', 'middle of the foot, looks to +z', 'two doors, a drawer, empty: a man fits in', kind='Wood', tags=['cover'], group='7 rooms'); M.part('Body', put(A['ward'])); [(M.part('Door' + c, put(A['wdoor'], at(sx * 2.33, 1.72, D / 2 - .06, mx=sx > 0))), M.hinge('Door' + c, (sx * 2.33, 1.72, D / 2 - .06), (0, 1, 0), (0, 110 * sx))) for c, sx in (('L', -1), ('R', 1))]; M.part('Drawer', put(A['wdrawer'], (0, .44, D / 2 - .06))); M.hinge('Drawer', (0, 1.0, D / 2), (0, 0, 1), (0, 1.4), 'slide'); M.solid((0, 3.9, 0), (5.1, 7.8, 2.1)); M.write()
def lamp(name, pivot, note, body, sh, b, light, solid=None, group='8 lamps', kind='bulb'):
    M = Model(name, pivot, note, kind='Metal', tags=['breakable'], group=group); M.part('Body', put(A[body]))
    if sh: M.part('Shade', put(A[sh]))
    M.part('Bulb', b, **GLOW); M.light(*light); solid and M.solid(*solid); M.write()
lamp('TableLamp', 'middle of the foot', 'glazed foot, linen shade', 'tl', 'tls', bulb((0, 1.95, 0)), ((0, 1.95, 0), 'bulb', (255, 206, 146), 16, 1.2)); lamp('FloorLamp', 'middle of the foot', 'brass, linen shade', 'fl', 'fls', bulb((0, 5.0, 0)), ((0, 5.0, 0), 'bulb', (255, 206, 146), 22, 1.4), ((0, 2.4, 0), (.5, 4.8, .5)))
lamp('CeilingLamp', 'at the ceiling, middle', 'opal glass bowl', 'cl', None, dict(A['cls']), ((0, -.7, 0), 'bulb', (255, 216, 168), 26, 1.5)) if False else None
M = Model('CeilingLamp', 'at the ceiling, middle', 'opal glass bowl of ordinary rooms. Bowl: Neon when it is on', kind='Glass', tags=['breakable'], group='8 lamps'); M.part('Ring', put(A['cl'])); M.part('Bowl', put(A['cls'])); M.light((0, -.75, 0), 'bulb', (255, 216, 168), 26, 1.5); M.write()
lamp('WallLampHome', 'at the wall (+z = room)', 'brass arm, small shade. Hang it 5.4 high', 'wl', 'wls', bulb((0, .40, .44), .08), ((0, .40, .44), 'bulb', (255, 206, 146), 14, 1.0))
fl = Shape(); [fl.lathe((sx * .56, .47, .48), [(0, 0), (.055, .06), (.045, .14), (0, .26)], 'black', 6) for sx in (-1, 1)]; lamp('WallCandles', 'at the wall (+z = room)', 'forged bracket with two electric candles for the mansion. Hang it 6 high', 'sconce', None, plain(fl), ((0, .56, .5), 'candle', (255, 186, 112), 18, 1.2))
