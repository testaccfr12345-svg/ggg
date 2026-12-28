"""Hs_Kitchen: kitchen row of an ordinary house, 2.9 high, 2.2 deep, faded green paint, terrazzo top. Pieces stand side by side, back at z 0 is the wall, +z = room."""
from kit import *; from parts import *; import surfs
reset(); A = Atlas('Hs_Kitchen', 1024); H, D, TOP = 2.9, 2.2, .16
def carcass(s, w, sides=True): # box with a kick, front stays open for doors
    s.box((0, .16, D / 2 - .14), (w, .32, D - .42), 'black', skip='xXyYz', px=.5); s.box((0, (.32 + H - TOP) / 2, D / 2 - .05), (w, H - TOP - .32, D - .14), 'kpaint', .01, skip='zY', dim='y', twin='x'); s.box((0, H - TOP / 2, D / 2 + .02), (w, TOP, D + .06), 'ktop', .025, skip='yz' , edges='x')
def kdoor(name, w, h, right=False): # a flat door with a rim, hinge at x 0
    s = Shape(); s.box((w / 2, h / 2, 0), (w, h, .10), 'kpaint', .02, grain='y'); s.sweep([(.10, .10, .05), (.10, h - .10, .05), (w - .10, h - .10, .05), (w - .10, .10, .05)], [(-.07, 0), (-.05, .025), (0, .025), (.02, 0)], 'kedge', closed=True); x = w - .22; s.tube([(x, h - .95 if h > 1.4 else h / 2 - .2, .05), (x, h - .92 if h > 1.4 else h / 2 - .17, .15), (x, h - .52 if h > 1.4 else h / 2 + .17, .15), (x, h - .49 if h > 1.4 else h / 2 + .2, .05)], .026, 'chrome', 6, caps=False, share='kgrip'); A.add(name, s, floating=True, moving=True)
def kfront(name, w, h): s = Shape(); s.box((0, 0, 0), (w, h, .10), 'kpaint', .02, grain='x'); s.tube([(-.3, 0, .05), (-.27, 0, .15), (.27, 0, .15), (.3, 0, .05)], .026, 'chrome', 6, caps=False); s.box((0, -.02, -.85), (w - .2, h - .12, 1.6), 'kedge', skip='ZY', dim='xXyz'); A.add(name, s, floating=True, moving=True)
surf('black', col=(20, 19, 18), rough=.7)
s = Shape(); carcass(s, 3.0); A.add('base', s); s = Shape(); carcass(s, 1.8); A.add('draw', s)
dw, dh = 1.47, H - TOP - .36; kdoor('door', dw, dh); kfront('front', 1.74, .78)
# sink unit 3.6: the top has a hole, steel bowl, tap
s = Shape(); w = 3.6; s.box((0, .16, D / 2 - .14), (w, .32, D - .42), 'black', skip='xXyYz', px=.5); s.box((0, (.32 + H - TOP) / 2, D / 2 - .05), (w, H - TOP - .32, D - .14), 'kpaint', .01, skip='zY', dim='y', twin='x'); a, b, z0, z1 = -1.45, .45, .42, 1.86; y = H - TOP / 2
s.box(((a - w / 2) / 2, y, D / 2 + .02), (a + w / 2, TOP, D + .06), 'ktop', skip='yzX'); s.box(((b + w / 2) / 2, y, D / 2 + .02), (w / 2 - b, TOP, D + .06), 'ktop', skip='yzx'); s.box(((a + b) / 2, y, (z1 + D + .05) / 2), (b - a, TOP, D + .05 - z1), 'ktop', skip='xXyz'); s.box(((a + b) / 2, y, (z0 - .01) / 2), (b - a, TOP, z0 + .01), 'ktop', skip='xXyzZ')
r = [(a - .05, z0 - .05), (b + .05, z0 - .05), (b + .05, z1 + .05), (a - .05, z1 + .05)]; q = [(a + .04, z0 + .04), (b - .04, z0 + .04), (b - .04, z1 - .04), (a + .04, z1 - .04)]; g = [(a + .16, z0 + .16), (b - .16, z0 + .16), (b - .16, z1 - .16), (a + .16, z1 - .16)]; v = [(x, H + .02, z) for x, z in r] + [(x, H + .02, z) for x, z in q] + [(x, H - .72, z) for x, z in g]; f = [(j, 4 + j, 4 + (j + 1) % 4, (j + 1) % 4) for j in range(4)] + [(4 + j, 8 + j, 8 + (j + 1) % 4, 4 + (j + 1) % 4) for j in range(4)] + [(11, 10, 9, 8)]
gg = [[(v[c][0], v[c][2]) for c in t] for t in f[:4]] + [[(j * 3, 9), (j * 3, 10), (j * 3 + 1.8, 10), (j * 3 + 1.8, 9)] for j in range(4)] + [[(v[c][0] + 20, v[c][2]) for c in f[8]]]; s.add(v, f, gg, 'steel', False); s.cyl(((a + b) / 2, H - .71, 1.1), .11, .02, 'black', 'y', 8, caps='b')
for i in range(6): s.box((.62 + i * .17, H + .012, 1.12), (.05, .03, 1.35), 'steel', .01, skip='y', share='rib')
s.lathe((-.5, H, .24), [(.12, 0), (.12, .05), (.06, .09), (.06, .34)], 'chrome', 8); s.tube(curve([(-.5, H + .3, .24), (-.5, H + .85, .24), (-.5, H + 1.05, .45), (-.5, H + .95, .72), (-.5, H + .80, .78)], 3), .042, 'chrome', 7)
for sx in (-1, 1): s.lathe((-.5 + sx * .30, H, .24), [(.07, 0), (.06, .12), (.11, .14), (.11, .24), (0, .27)], 'chrome', 6, share='tapknob')
A.add('sink', s); kdoor('doorw', 1.77, dh)
s = Shape(); carcass(s, 2.2); A.add('corner', s)
# wall cupboard 3.0 x 2.4 x 1.15, hangs
s = Shape(); s.box((0, 1.2, .55), (3.0, 2.4, 1.10), 'kpaint', .012, skip='z', twin='x'); A.add('wall', s, floating=True); kdoor('wdoor', 1.47, 2.34)
# fridge: round shoulders, heavy handle, 5.9 high
s = Shape(); W, F, Z = 2.5, 5.9, 2.1
def shell(s, y0, y1, z0, z1, mat, r=.22, open_front=False, **k):
    o = [(-W / 2, y0), (W / 2, y0)] + [(W / 2 - r + r * math.cos(a), y1 - r + r * math.sin(a)) for a in [math.pi / 2 * i / 3 for i in range(4)]] + [(-W / 2 + r - r * math.sin(a), y1 - r + r * math.cos(a)) for a in [math.pi / 2 * i / 3 for i in range(4)]]; s.prism(o, z0, z1, mat, .05 if not open_front else 0, skip='Z' if open_front else '', **k)
shell(s, .22, F, 0, Z - .30, 'enamelw', open_front=True); s.box((0, .13, Z / 2 - .1), (W - .2, .22, Z - .6), 'black', skip='yYz', px=.6); iw, ih, id_ = W - .34, F - .62, 1.45
s.add([(-iw / 2, .40, Z - .32), (iw / 2, .40, Z - .32), (iw / 2, .40 + ih, Z - .32), (-iw / 2, .40 + ih, Z - .32)] + [(-iw / 2 + .05, .44, Z - .32 - id_), (iw / 2 - .05, .44, Z - .32 - id_), (iw / 2 - .05, .36 + ih, Z - .32 - id_), (-iw / 2 + .05, .36 + ih, Z - .32 - id_)], [(1, 0, 4, 5), (2, 1, 5, 6), (3, 2, 6, 7), (0, 3, 7, 4), (5, 4, 7, 6)], [[(0, 0), (iw, 0), (iw, id_), (0, id_)], [(9, 0), (9 + ih, 0), (9 + ih, id_), (9, id_)], [(0, 3), (iw, 3), (iw, 3 + id_), (0, 3 + id_)], [(9, 3), (9 + ih, 3), (9 + ih, 3 + id_), (9, 3 + id_)], [(0, 6), (iw, 6), (iw, 6 + ih), (0, 6 + ih)]], 'opal', False, px=.7)
fr = [(-W / 2 + .01, .23), (W / 2 - .01, .23), (W / 2 - .01, F - .02), (-W / 2 + .01, F - .02)]; inn = [(-iw / 2, .40), (iw / 2, .40), (iw / 2, .40 + ih), (-iw / 2, .40 + ih)]; s.add([(x, y, Z - .315) for x, y in fr + inn], [(j, (j + 1) % 4, 4 + (j + 1) % 4, 4 + j) for j in range(4)], [[((fr + inn)[c][0], (fr + inn)[c][1]) for c in (j, (j + 1) % 4, 4 + (j + 1) % 4, 4 + j)] for j in range(4)], 'enamelw', False, px=.6)
for y in (1.5, 2.6, 3.7): s.box((0, y, Z - 1.05), (iw - .06, .05, 1.35), 'chrome', skip='xXz', share='fshelf', px=.7)
A.add('fridge', s, cull=False); s = Shape(); shell(s, .24, F - .01, 0, .30, 'enamelw'); s.box((0, 3.0, -.05), (iw - .1, ih - .3, .10), 'opal', .03, skip='Z', px=.6)
for y in (1.2, 2.4): s.box((0, y, -.20), (iw - .3, .34, .28), 'opal', .03, skip='Z', share='rack', px=.6)
s.box((W / 2 - .26, 3.7, .33), (.20, 1.05, .05), 'chrome', .02, skip='z', grain='y'); s.tube([(W / 2 - .26, 3.28, .33), (W / 2 - .26, 3.34, .48), (W / 2 - .26, 4.06, .48), (W / 2 - .26, 4.12, .33)], .05, 'chrome', 6, caps=False); s.box((0, 5.25, .31), (.9, .06, .02), 'chrome', .008, skip='z'); A.add('fdoor', s, floating=True, moving=True)
A.bake()
def unit(name, note, body, w, parts=(), foot=0, deep=D, h=H, tags=('cover',), solid=True):
    M = Model(name, 'at the wall, middle, foot (+z = room)', note, kind='Wood', tags=list(tags), group='9 kitchen'); M.part('Body', put(A[body]))
    for n, u, T, hinge in parts:
        M.part(n, put(A[u], T))
        if hinge: M.hinge(n, *hinge)
    if solid: M.solid((0, h / 2, deep / 2), (w, h, deep))
    return M
z = D - .08; Lh = lambda x, y, right: ((x, y, z), (0, 1, 0), (0, 110 if right else -110))
unit('KitchenBase', 'cupboard with two doors, 3 wide', 'base', 3.0, [('DoorL', 'door', at(-1.485, .34, z), Lh(-1.485, .34, 0)), ('DoorR', 'door', at(1.485, .34, z, mx=True), Lh(1.485, .34, 1))]).write()
unit('KitchenDrawers', 'three drawers, 1.8 wide', 'draw', 1.8, [('Drawer%d' % (i + 1), 'front', at(0, .75 + i * .805, z), ((0, .75 + i * .805, z), (0, 0, 1), (0, 1.3), 'slide')) for i in range(3)]).write()
unit('KitchenSink', 'steel sink and tap, 3.6 wide', 'sink', 3.6, [('DoorL', 'doorw', at(-1.785, .34, z), Lh(-1.785, .34, 0)), ('DoorR', 'doorw', at(1.785, .34, z, mx=True), Lh(1.785, .34, 1))]).write()
unit('KitchenCorner', 'closed corner piece, 2.2 wide, next unit turned by 90 degrees fits at its front', 'corner', 2.2).write()
M = Model('KitchenWall', 'at the wall, middle, lower edge (+z = room)', 'wall cupboard, 3 wide, hang it 4.6 high', kind='Wood', group='9 kitchen'); M.part('Body', put(A['wall'])); [(M.part('Door' + c, put(A['wdoor'], at(sx * 1.485, .03, 1.15, mx=sx > 0))), M.hinge('Door' + c, (sx * 1.485, .03, 1.15), (0, 1, 0), (0, 110 * sx))) for c, sx in (('L', -1), ('R', 1))]; M.solid((0, 1.2, .55), (3, 2.4, 1.1)); M.write()
M = Model('Fridge', 'middle of the foot, back at the wall (+z = room)', 'old round fridge, empty inside, shelves; light behind the door', kind='Metal', tags=['cover'], group='9 kitchen'); M.part('Body', put(A['fridge'])); M.part('Door', put(A['fdoor'], (0, 0, 2.1 - .30))); M.hinge('Door', (-1.25, 0, 1.8), (0, 1, 0), (0, -105)); M.solid((0, 2.95, .9), (2.5, 5.9, 1.8)); M.solid((0, 3.05, 1.95), (2.5, 5.7, .3), mesh='Door'); M.light((0, 5.2, 1.2), 'bulb', (226, 240, 255), 8, .8, note='only with open door'); M.write()
