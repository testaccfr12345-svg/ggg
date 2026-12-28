"""M6_Front: windows, bars, shutters, curtains, kitchen canopy: everything that stands on the bays of the house front. Bays 10 wide, 12 high."""
from mk import *
reset(); A = Atlas('M6_Front', 1024)
def surround(s, x, y0, y1, w=.62, d=.34, sill=True, key=True):
    """stone round a hole from -x to x, y0 to y1"""
    pr = [(0, -.45), (0, d - .10), (.10, d), (w - .12, d), (w, d - .12), (w, 0)]; s.sweep([(-x, y0, 0), (-x, y1, 0), (x, y1, 0), (x, y0, 0)], pr, 'basalt', up=(0, 0, 1), share='sur')
    if sill: s.box((0, y0 - .16, .10), (2 * x + 2 * w + .3, .34, 1.1), 'basalt', .05, skip='z'); [s.prism([(0, 0), (.44, 0), (.40, -.34), (.12, -.62), (0, -.66)], -.17, .17, 'basalt', .03, at=(sx * (x - .1), y0 - .33, 0), plane='zy', share='brk', skip='z') for sx in (-1, 1)]
    if key: s.box((0, y1 + w + .16, .28), (2 * x + 2 * w + .5, .32, .80), 'basalt', .07, skip='z'); s.box((0, y1 + w + .38, .24), (2 * x + 2 * w + .1, .14, .56), 'basalt', .03, skip='z')
def sash(s, x, y0, y1, z=-.24, cols=2, rows=4):
    t = .12
    for sx in (-1, 1): s.box((sx * (x - .13), (y0 + y1) / 2, z), (.26, y1 - y0, t), 'sashwood', skip='z', grain='y', share='st'); s.box((sx * .13, (y0 + y1) / 2, z + .02), (.24, y1 - y0, t), 'sashwood', skip='z', grain='y', share='st')
    for y in (y0 + .16, y1 - .15): s.box((0, y, z), (2 * x, .30, t), 'sashwood', skip='zxX', share='sr')
    for j in range(1, rows): s.box((0, y0 + (y1 - y0) * j / rows, z), (2 * x, .09, t * .8), 'sashwood', skip='zxX', share='sr2')
def drape(s, x, y0, y1, k=0): # two curtains, not drawn the same way: he never closes them himself
    for sx, w in ((-1, .62 if k == 0 else .95), (1, .92 if k == 0 else .5)):
        def fn(u, v): f = u * 3; q = w * x * (1 - .22 * math.sin(math.pi * min(1, v * 1.3))) ; return (sx * (x - .05 - u * q), y0 + (y1 - y0) * v, -.36 + .045 * math.sin(2 * math.pi * f))
        s.grid(fn, 9, 3, 'drape', flip=sx > 0, px=.55, share='dr')
# ---- ground floor window: hole 4 x 7.6, sill 1.9, forged bars with a belly
X, Y0, Y1 = 2.0, 1.9, 9.5
s = Shape(); surround(s, X, Y0, Y1); sash(s, X, Y0, Y1); drape(s, X, Y0, Y1)
for y in (Y0 + .5, 5.2, Y1 - .55): s.box((0, y, .52), (4.5, .13, .07), 'forged', share='fb'); [s.box((sx * 2.25, y, .32), (.07, .13, .46), 'forged', skip='zZ', share='fe') for sx in (-1, 1)]
for i in range(7): x = -2.04 + 4.08 * i / 6; s.tube([(x, Y0 + .1, .62), (x, Y0 + .5, .95), (x, Y0 + 1.3, .92), (x, Y0 + 2.3, .55), (x, Y1 - .15, .52)], .055, 'forged', 4, share='bar%d' % (i % 2), caps=False, turn=0)
s.box((0, Y0 + .5, .93), (4.5, .13, .07), 'forged', share='fb'); A.add('low', s, floating=True, group='low')
# ---- kitchen: wide low window, steel hood of the oven, clay pipe
s = Shape(); surround(s, 2.6, 4.2, 7.8, w=.45, d=.24, key=False); sash(s, 2.6, 4.2, 7.8, rows=2); s.grid(lambda u, v: (-2.5 + 5.0 * u, 4.25 + 1.75 * v, -.36 + .05 * math.sin(2 * math.pi * 9 * u)), 27, 1, 'linen', px=.6); s.tube([(-2.6, 6.0, -.36), (2.6, 6.0, -.36)], .03, 'brass', 4, caps=False)
for i in range(9): x = -2.4 + 4.8 * i / 8; s.tube([(x, 4.25, .16), (x, 7.75, .16)], .05, 'forged', 4, share='kb', caps=False, turn=0)
for y in (4.9, 7.1): s.box((0, y, .16), (5.1, .12, .07), 'forged', skip='xX', share='fb')
for i in range(4): s.cyl((4.3, 1.55 + 2.95 * i, .24), .19, 2.9, 'tile_', 'y', 7, caps='', share='pipe%d' % (i % 2)); s.cyl((4.3, 2.9 + 2.95 * i, .24), .235, .22, 'tile_', 'y', 7, share='sleeve')
s.tube([(4.3, .3, .24), (4.3, .16, .30), (4.3, .1, .55)], .19, 'tile_', 7); s.box((-3.9, 8.9, .12), (1.1, 1.1, .24), 'forged', .03, skip='z'); [s.box((-3.9, 8.55 + .23 * i, .27), (.9, .04, .16), 'forged', rot=RX(35), share='slat', skip='z') for i in range(4)]; A.add('kwin', s, floating=True)
# ---- kitchen door: stone frame, little roof on two arms, bell on a chain
s = Shape(); pr = [(0, -.1), (0, .20), (.08, .28), (.60, .28), (.70, .18), (.70, 0)]; s.sweep([(-2.78, 0, 0), (-2.78, 8.05, 0), (2.78, 8.05, 0), (2.78, 0, 0)], pr, 'basalt', up=(0, 0, 1), share='kf'); s.box((0, .11, .75), (6.4, .22, 1.5), 'basalt', .05, skip='y')
for sx in (-1, 1): s.box((sx * 2.9, 9.05, 1.10), (.30, .34, 2.2), 'beam', .04, share='arm', skip='z'); s.tube([(sx * 2.9, 7.5, .1), (sx * 2.9, 8.2, .55), (sx * 2.9, 8.9, 1.55)], .15, 'beam', 4, share='brace'); s.box((sx * 2.9, 8.2, .09), (.34, 1.9, .18), 'beam', .03, skip='z', share='post')
R = RX(24); s.box((0, 9.78, 1.12), (7.0, .14, 2.75), 'beam', rot=R, grain='z'); s.box((0, 9.30, 2.2), (6.6, .26, .24), 'beam', .03); s.tube([(3.95, 6.9, .1), (3.95, 7.0, .5), (3.95, 6.86, .56)], .04, 'forged', 4); s.lathe((3.95, 6.28, .54), [(0, .06), (.24, .02), (.29, 0), (.20, .16), (.15, .40), (.10, .55), (0, .56)], 'brass', 9); s.tube([(3.95, 6.30, .54), (3.97, 5.6, .54), (3.95, 4.7, .55)], .025, 'forged', 4); A.add('kdoor', s, floating=True, group='kdoor')
# ---- upper window: like a door, hole 3.4 x 8, stone step, iron rail, two louvred shutters
X2, Y2, Y3 = 1.7, .7, 8.7
s = Shape(); surround(s, X2, Y2, Y3, w=.55, d=.28, sill=False); s.box((0, Y2 - .22, .52), (5.4, .42, 1.6), 'basalt', .07, skip='z'); s.prism([(0, 0), (.9, 0), (.8, -.2), (.3, -.42), (0, -.44)], -1.9, 1.9, 'basalt', at=(0, Y2 - .43, 0), plane='zy', skip='z', grain='x'); sash(s, X2, Y2, Y3); drape(s, X2, Y2, Y3, 1); A.add('high', s, floating=True, group='high')
s = Shape(); [s.box((0, y, 1.14), (4.7, .10, .10), 'forged', share='rb') for y in (Y2 + .35, Y2 + 2.75)]; [s.box((sx * 2.32, y, .62), (.09, .10, 1.0), 'forged', skip='zZ', share='rs') for sx in (-1, 1) for y in (Y2 + .35, Y2 + 2.75)]
for i in range(11): x = -2.32 + 4.64 * i / 10; s.tube([(x, Y2 + .0 if i in (0, 10) else Y2 + .35, 1.14), (x, Y2 + 2.8, 1.14)], .045, 'forged', 4, share='rbar', caps=False, turn=0)
A.add('rail', s, floating=True, group='high2', cull=False)
s = Shape(); w, h = 1.70, 7.9; [s.box((w / 2 + sx * (w / 2 - .13), h / 2, 0), (.26, h, .16), 'shutwood', skip='', grain='y', twin='z', share='us') for sx in (-1, 1)]; [s.box((w / 2, y, 0), (w - .52, .34, .16), 'shutwood', skip='xX', twin='z', share='ur') for y in (.17, h * .52, h - .17)]
for a, b in ((.34, h * .52 - .17), (h * .52 + .17, h - .34)): n = 11; [s.box((w / 2, a + (b - a) * (i + .5) / n, 0), (w - .52, .05, .30), 'shutwood', rot=RX(38), skip='xX', share='ul%d' % (i % 3)) for i in range(n)]
s.box((.2, 1.3, .1), (.5, .12, .05), 'forged', skip='z', share='uh'); s.box((.2, h - 1.3, .1), (.5, .12, .05), 'forged', skip='z', share='uh'); A.add('shutter', s, floating=True, cull=False)
s = Shape(); surround(s, 2.02, 1.5, 9.5, w=.70, d=.30, sill=False); s.box((0, 1.02, .16), (5.6, .46, .60), 'basalt', .06, skip='z'); A.add('hole4', s, floating=True)
s = Shape(); s.box((0, 10.95, .25), (9.6, .62, .56), 'basalt', .06, skip='z'); s.box((0, 11.35, .33), (9.9, .22, .74), 'basalt', .05, skip='z'); [s.prism([(0, 0), (.5, 0), (.42, -.5), (.12, -.95), (0, -1)], -.22, .22, 'basalt', .03, at=(sx * 4.72, 11.24, 0), plane='zy', skip='z', share='hb') for sx in (-1, 1)]; A.add('hole8', s, floating=True)
def rt(name, r0, r1, l, n=4): # one tile, laid with the round side up, narrow end at the back
    s = Shape(); s.grid(lambda u, v: ((r0 + (r1 - r0) * v) * math.cos(math.pi * (1 - u)), (r0 + (r1 - r0) * v) * math.sin(math.pi * u) * .9, l * v), n, 1, 'tile_', flip=True); s.add([((r1 * k) * math.cos(math.pi * (1 - i / n)), r1 * k * math.sin(math.pi * i / n) * .9, l) for k in (.8, 1) for i in range(n + 1)], [(i, i + 1, n + 2 + i, n + 1 + i) for i in range(n)], [[(.2 * i, 0), (.2 * i + .2, 0), (.2 * i + .2, .1), (.2 * i, .1)] for i in range(n)], 'tile_', px=.7); s.add([(r1 * .82 * math.cos(math.pi * (1 - i / n)), r1 * .82 * math.sin(math.pi * i / n) * .9, l - .07) for i in range(n + 1)], [tuple(range(n, -1, -1))], [[(.1 * i, .5) if i % 2 else (.1 * i, .6) for i in range(n, -1, -1)]], 'mortar', px=.5); A.add(name, s, floating=True, cull=False)
[rt('t%d' % k, .33, .40, 1.5) for k in range(3)]
A.bake()
# ------------------------------------------------------------------------------------------------ bays
def wall(half, top, holes=(), deep=.45):
    """the lime wash with holes (x0, y0, x1, y1). half 0 = A, 1 = B"""
    xs = sorted({-5, 5, *[h[0] for h in holes], *[h[2] for h in holes]}); ys = sorted({0, 12, *[h[1] for h in holes], *[h[3] for h in holes]}); s = Shape()
    for a, b in zip(xs, xs[1:]):
        for c, d in zip(ys, ys[1:]):
            if any(h[0] <= a and b <= h[2] and h[1] <= c and d <= h[3] for h in holes): continue
            s.add([(a, c, 0), (b, c, 0), (b, d, 0), (a, d, 0)], [(0, 1, 2, 3)], [[(a, c), (b, c), (b, d), (a, d)]], 'basalt', k=0)
    for x0, y0, x1, y1 in holes if deep else ():
        for p, q, nx in (((x0, y0), (x0, y1), 1), ((x1, y1), (x1, y0), 1), ((x0, y1), (x1, y1), 0), ((x1, y0), (x0, y0), 0)):
            if q[1] == p[1] == 0: continue
            m = (deep, 0) if nx else (0, deep); s.add([(*p, 0), (*q, 0), (*q, -deep), (*p, -deep)], [(3, 2, 1, 0)], [[(p[0] + m[0], p[1] + m[1]), (q[0] + m[0], q[1] + m[1]), q, p]], 'basalt', k=0)
    return flat(s, 'M6_Wall2' if top else 'M6_Wall1', lambda u: np.stack([(u[:, 0] + 5) / 20 + half * .5, u[:, 1] / 12], 1))
def pane(x, y0, y1, z): s = Shape(); s.box((0, (y0 + y1) / 2, z), (2 * x, y1 - y0, .03), 'basalt', skip='zxXyY'); return plain(s)
LIT = dict(color=(224, 192, 156), material='Neon'); DARK = dict(color=(20, 25, 32), material='Glass')
PV = 'lower edge, middle, on the OUTSIDE face of the wall. +z = garden; the room wall (1 thick) lies behind it at z -1..0'; UP = ' Upper floor: stands at y 12.'
def bay(name, w, trim, note, win=None, kind='Stone', up=False, holes=None, light=None):
    M = Model(name, PV + (UP if up else ''), note, kind=kind, group=G1, attrs={'DoubleSided': True} if 'KitchenDoor' in name else None); M.part('Wall', w); trim and M.part('Trim', trim)
    if win: x, y0, y1 = win; M.part('Lit', pane(x, y0, y1, -.43), **LIT); M.part('Dark', pane(x, y0, y1, -.27), **DARK); M.e['either'] = ['Lit', 'Dark']; M.e['litNote'] = 'keep ONE of the two meshes: Lit = lamp on, Dark = black window'; M.e['breaks'] = ['Dark']
    for h in holes or (): M.e['hole'] = {'at': r4(((h[0] + h[2]) / 2, (h[1] + h[3]) / 2, -.5)), 'size': [round(h[2] - h[0], 3), round(h[3] - h[1], 3), 1.0]}
    if not holes: M.solid((0, 6, -.5), (10, 12, 1))
    else:
        x0, y0, x1, y1 = holes[0]; M.solid(((x0 - 5) / 2, 6, -.5), (5 + x0, 12, 1)); M.solid(((x1 + 5) / 2, 6, -.5), (5 - x1, 12, 1)); M.solid(((x0 + x1) / 2, (y1 + 12) / 2, -.5), (x1 - x0, 12 - y1, 1)); y0 > 0 and M.solid(((x0 + x1) / 2, y0 / 2, -.5), (x1 - x0, y0, 1))
    M.write()
hl, hh_ = (-X, Y0, X, Y1), (-X2, Y2, X2, Y3)
bay('VillaLowPlain', wall(0, 0), None, 'ground floor bay without window. Hang a VillaShield, a WallLantern or nothing on it')
bay('VillaLowWindow', wall(1, 0, [hl], 0), put(A['low']), 'ground floor bay, tall window behind forged bars, night blue curtains', (X, Y0, Y1))
bay('VillaLowHole8', wall(0, 0, [(-4, 0, 4, 10)], 0), put(A['hole8']), 'ground floor bay with a REAL hole 8 x 10 for DoorDouble, DoorBalcony; VillaPortal can stand round it', holes=[(-4, 0, 4, 10)])
bay('VillaKitchenDoor', wall(1, 0, [(-2.25, 0, 2.25, 7.5)], 0), [put(A['kdoor'])] + [put(A['t%d' % ((i + j) % 3)], at(-3.34 + .74 * i, 10.32 - .60 * j, .02 + 1.30 * j) @ at(rot=RX(24), yaw=0) @ at(0, 0, 0, (rand(i, j) - .5) * 4)) for i in range(10) for j in range(2)], 'kitchen side: REAL hole 4.5 x 7.5 for DoorHacienda; stone frame, little tiled roof on two arms, bell on a chain', holes=[(-2.25, 0, 2.25, 7.5)])
bay('VillaKitchenWindow', wall(0, 0, [(-2.6, 4.2, 2.6, 7.8)], 0), put(A['kwin']), 'kitchen side: wide low window with bars, air grille, clay rain pipe', (2.6, 4.2, 7.8))
bay('VillaHighPlain', wall(0, 1), None, 'upper floor bay without window', up=True)
sh = lambda x, a, m: put(A['shutter'], at(x, Y2 + .05, .32) @ at(yaw=a) @ at(mx=m))
bay('VillaHighWindow', wall(1, 1, [hh_], 0), [put(A['high']), put(A['rail']), sh(-X2 - .5, 188, False), sh(X2 + .5, -8, False)], 'upper floor bay, window down to the floor, shutters open, narrow iron rail', (X2, Y2, Y3), up=True)
bay('VillaHighShut', wall(0, 1, [hh_], 0), [put(A['high']), put(A['rail']), sh(-X2 + .02, 0, False), sh(X2 - .02, 7, True)], 'upper floor bay, shutters closed, one stands off a little: a room nobody uses. Lit = light through the slats', (X2, Y2, Y3), up=True)
bay('VillaHighHole4', wall(1, 1, [(-2, 1.5, 2, 9.5)], 0), put(A['hole4']), 'upper floor bay, REAL hole 4 x 8 for WindowHacienda, lower edge of the hole at 1.5', up=True, holes=[(-2, 1.5, 2, 9.5)])
bay('VillaHighHole8', wall(0, 1, [(-4, 0, 4, 10)], 0), put(A['hole8']), 'upper floor bay, REAL hole 8 x 10 at floor height for DoorBalcony', up=True, holes=[(-4, 0, 4, 10)])
