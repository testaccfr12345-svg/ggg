"""Hs_Windows: windows for walls 1 thick, bars in front of them, blinds, radiator, switches, sockets.
0,0,0 of a window = lower edge of the hole, middle, on the room side of the wall (+z = room). 'hole' in models.json = the hole in the wall."""
from kit import *; from parts import *; import surfs
surf('wwhite', like='whitepaint', col=(194, 190, 177), wear=.6, drip=.35, grime=.8); surf('wsteel', col=(96, 104, 104), rough=.42, rust=.34, wear=.45, wearcol=(140, 138, 130), drip=.4, grime=.7, bump=.2, chips=.45); surf('wood_h', like='mesquite', col=(78, 49, 32), wear=.5); surf('shut', like='greenpaint', col=(70, 92, 84), wear=.65, drip=.3)
surf('sillstone', col=(150, 142, 128), photo='granular_concrete', tile=5, gain=.8, chroma=.3, rough=.62, wear=.3, wearcol=(176, 168, 152), grime=.7, drip=.3); surf('bars', like='iron', rust=.38, drip=.4); surf('black', col=(16, 16, 17), rough=.6)
surf('radiator', col=(178, 172, 156), rough=.40, rust=.30, wear=.5, wearcol=(92, 74, 58), grime=.9, grimecol=(48, 40, 32), foot=.4, drip=.2, bump=.15, chips=.45); surf('bakelite', col=(190, 180, 154), rough=.34, grime=.9, grimecol=(60, 48, 34), wear=.2, wearcol=(206, 200, 182), big=.05, bump=.06, spots=[(0, 0, .1, .34, (150, 128, 100), .5, .05)]); surf('blind', col=(176, 168, 146), rough=.46, grime=.7, dust=.5, vary=.05, big=.08, bump=.08)
reset(); A = Atlas('Hs_Windows', 1024); D = 1.0
def sash(name, mat, w, h, cols, rows, t=.16, st=.24, bar=.07):
    s = Shape(); a, b, c, d = framed(s, w, h, t, mat, (1,), (1,), stile=st, top=st, foot=st + .05, y0=0, panels=False)[0]
    for i in range(1, cols): s.box((a + (c - a) * i / cols, (b + d) / 2, 0), (bar, d - b, t * .7), mat, .015, skip='yY', twin='z', grain='y', share='vb')
    for j in range(1, rows): s.box(((a + c) / 2, b + (d - b) * j / rows, 0), (c - a, bar, t * .66), mat, .015, skip='xX', twin='z', share='hb')
    A.add(name, s, floating=True, moving=True); return (a, b, c, d)
def lining(name, mat, w, h, jamb, stop, sill=None, casing=True, cas=None):
    s = Shape()
    for sx in (-1, 1): s.box((sx * (w / 2 - jamb / 2), h / 2, 0), (jamb, h, D + .02), mat, skip=('x' if sx < 0 else 'X') + 'yY', grain='y', share='jamb', twin='x')
    s.box((0, h - jamb / 2, 0), (w - 2 * jamb, jamb, D + .02), mat, skip='xXY'); s.box((0, jamb / 2, 0), (w - 2 * jamb, jamb, D + .02), mat, skip='xXy')
    z = (stop[0] + stop[1]) / 2; q = stop[1] - stop[0]
    s.sweep([(-w / 2 + jamb + .08, jamb + .06, z - q / 2), (-w / 2 + jamb + .08, h - jamb - .08, z - q / 2), (w / 2 - jamb - .08, h - jamb - .08, z - q / 2), (w / 2 - jamb - .08, jamb + .06, z - q / 2)], [(0, 0), (0, q), (.09, q)], mat, closed=True, px=.7); s.sweep([(w / 2 - jamb - .08, jamb + .06, z - q / 2), (w / 2 - jamb - .08, h - jamb - .08, z - q / 2), (-w / 2 + jamb + .08, h - jamb - .08, z - q / 2), (-w / 2 + jamb + .08, jamb + .06, z - q / 2)], [(-.09, 0), (0, 0)], mat, up=(0, 0, -1), closed=True, px=.5)
    if casing:
        c = cas or [(0, 0), (0, .07), (.05, .10), (.30, .10), (.36, .07), (.36, 0)]
        s.sweep([(-w / 2, 0, D / 2), (-w / 2, h, D / 2), (w / 2, h, D / 2), (w / 2, 0, D / 2)], c, mat)
        s.box((0, -.06, D / 2 + .16), (w + .95, .14, .42), sill or mat, .04, skip='z'); s.box((0, -.24, D / 2 + .05), (w + .62, .24, .09), mat, .02, skip='zY')
    s.prism([(-D / 2 - .30, -.22), (-D / 2 - .30, -.05), (-D / 2 + .3, .02), (-D / 2 + .3, -.22)], -w / 2 - .28, w / 2 + .28, sill or 'sillstone', .03, plane='zy', grain='x'); A.add(name, s, floating=True)
g1 = sash('sash1', 'wwhite', 1.80, 4.68, 1, 3); lining('lin1', 'wwhite', 4.0, 5.0, .16, (-.12, .10))
g2 = sash('sash2', 'wsteel', 2.52, 4.76, 2, 4, .11, .13, .05); lining('lin2', 'wsteel', 8.0, 5.0, .12, (-.12, .04), casing=False)
g3 = sash('sash3', 'wood_h', 1.78, 7.60, 1, 4, .18, .26, .09); lining('lin3', 'wood_h', 4.0, 8.0, .20, (-.30, -.06), cas=[(0, 0), (0, .10), (.06, .14), (.42, .14), (.48, .10), (.48, 0)])
s = Shape(); framed(s, 1.80, 7.56, .15, 'shut', (1,), (1, 1, 1), stile=.30, top=.32, foot=.36, mid=.28, y0=0); s.box((1.62, 3.7, .10), (.12, .5, .06), 'iron', .015, skip='z'); A.add('shutter', s, floating=True, moving=True)
s = Shape(); s.box((0, .30, 0), (3.72, .045, .07), 'black', skip='xX'); w = 2.40
for x in (-1.1, 1.1): s.box((x, .3, 0), (.05, .02, .02), 'black')
# ---- bars: forged, with a belly at the foot, set into the wall outside
def bars(name, w, h, n):
    s = Shape()
    for y in (.32, h * .5, h - .32): s.box((0, y, -.26 if y > 1 else -.5), (w, .16, .05), 'bars', .01, share='flat%d' % int(y > 1))
    for sx in (-1, 1):
        for y in (h * .5, h - .32): s.box((sx * w / 2, y, -.12), (.05, .16, .30), 'bars', skip='zZ', share='ear')
        s.box((sx * w / 2, .32, -.24), (.05, .16, .54), 'bars', skip='zZ', share='ear2')
    for i in range(n): x = -w / 2 + w * (i + .5) / n; s.tube([(x, .05, -.42), (x, .32, -.5), (x, .95, -.5), (x, 1.5, -.26), (x, h - .05, -.26)], .048, 'bars', 4, share='bar%d' % (i % 3), caps=False, turn=0)
    for i in range(1, n - 2, 2): x = -w / 2 + w * (i + 1) / n; s.tube([(x + .235 * math.cos(math.pi * j / 4), h * .5 + .31 + .235 * math.sin(math.pi * j / 4), -.26) for j in range(8)], .03, 'bars', 4, closed=True, share='ringlet')
    A.add(name, s, floating=True)
bars('bars4', 4.4, 5.5, 7); bars('bars8', 8.4, 5.5, 14)
# ---- blinds: slats that let stripes of light in, half open; second one shut
def blinds(name, w, h, tilt, n):
    s = Shape(); s.box((0, h - .08, 0), (w, .16, .22), 'blind', .02); R = RX(tilt)
    for i in range(n): y = .14 + (h - .36) * i / (n - 1); s.box((0, y, 0), (w - .06, .012, .22), 'blind', rot=R @ RZ((rand(i) - .5) * .5), skip='xXzZ', share='slat%d' % (i % 5))
    s.box((0, .05, 0), (w - .04, .07, .16), 'blind', .015)
    for x in (-w * .32, w * .32): s.box((x, h / 2, .115), (.05, h - .2, .008), 'bakelite', skip='xXyYz', grain='y', share='tape', px=.6)
    s.tube([(w / 2 - .16, h - .1, .13), (w / 2 - .16, h * .42, .15)], .012, 'bakelite', 4, px=.5); A.add(name, s, floating=True, cull=False)
blinds('blindopen', 4.1, 5.1, 22, 22); blinds('blindshut', 4.1, 5.1, 68, 24)
# ---- radiator: ten cast ribs
s = Shape(); r = Shape()
for x in (-.052, .052): r.tube([(x, .22, 0), (x, .30, 0), (x, 2.05, 0), (x, 2.16, 0)], [.05, .075, .075, .05], 'radiator', 6, caps=False)
r2 = Shape(); r2.tube(curve([(0, .18, -.20), (0, .10, 0), (0, .18, .20), (0, .50, .23), (0, 1.75, .23), (0, 2.12, .20), (0, 2.24, 0), (0, 2.12, -.20), (0, 1.75, -.23), (0, .50, -.23)], 1)[:-1], .088, 'radiator', 6, closed=True)
r2.tube([(0, .2, 0), (0, 2.2, 0)], .07, 'radiator', 6, caps=False)
for i in range(10): s.join(r2, ((i - 4.5) * .30, .06, .46), share=True)
for y in (.32, 2.12): s.tube([(-1.5, y, .46), (1.5, y, .46)], .06, 'radiator', 6)
for sx in (-1, 1): s.box((sx * 1.36, .09, .46), (.10, .18, .5), 'radiator', .02, skip='y', share='rf')
s.tube([(1.5, .32, .46), (1.78, .32, .46), (1.78, .0, .46)], .055, 'radiator', 6, caps=False); s.tube([(1.5, 2.12, .46), (1.74, 2.12, .46), (1.74, 2.12, .02)], .055, 'radiator', 6, caps=False); s.lathe((1.78, .32, .46), [(.09, 0), (.10, .05), (.10, .16), (.06, .20), (0, .20)], 'bakelite', 8, 'x'); A.add('radiator', s)
# ---- switches and sockets, a bit bigger than life so that one finds them
def plate(name, w, h, fn): s = Shape(); s.box((0, 0, .025), (w, h, .05), 'bakelite', .02, skip='z', px=2.2); fn(s); A.add(name, s, floating=True)
plate('switch', .30, .44, lambda s: (s.box((0, 0, .055), (.12, .20, .02), 'bakelite', skip='z', px=2), s.cyl((0, .17, .053), .018, .01, 'steel', 'z', 6, px=2), s.cyl((0, -.17, .053), .018, .01, 'steel', 'z', 6, px=2)))
s = Shape(); s.box((0, .035, .075), (.07, .11, .05), 'bakelite', .012, rot=RX(-24), skip='z', px=2.2); A.add('toggle', s, floating=True, cull=False)
def sock(s):
    for y in (-.12, .12):
        s.lathe((0, y, .05), [(.105, 0), (.10, .015), (.0, .015)], 'bakelite', 12, 'z', share='face', px=2.2)
        for x in (-.035, .035): s.box((x, y + .015, .067), (.016, .055, .006), 'black', skip='z', share='slit', px=1.5)
        s.cyl((0, y - .045, .066), .015, .008, 'black', 'z', 6, share='earth', px=1.5)
plate('socket', .32, .56, sock); A.bake()
GL = dict(color=(190, 206, 206), material='Glass', transparency=.6)
def pane(g, T, t=.03): q = Shape(); a, b, c, d = g; q.box(((a + c) / 2, (b + d) / 2, 0), (c - a, d - b, t), 'black', skip='xXyY'); return put(plain(q), T)
def window(name, lin, sashes, w, h, jamb, note, extra=()):
    """sashes: [(mesh, unit, glass, hinge x, side, z, angle)]"""
    M = Model(name, 'lower edge of the hole, middle, room side of the wall', note, kind='Wood', tags=['window'], group='4 windows'); M.part('Frame', put(A[lin], (0, 0, -D / 2))); br = []
    for n, u, g, hx, sx, z, an in sashes:
        T = at(hx, jamb + .02, z - D / 2, mx=sx < 0); M.part(n, put(A[u], T)); w_ = []
        if g: M.part('Glass' + n[-1], pane(g, T), **GL); w_ = ['Glass' + n[-1]]; br += w_
        if an: M.hinge(n, (hx, 0, z - D / 2), (0, 1, 0), (0, an)); w_ and M.hin[-1].update({'with': w_})
    M.e['breaks'] = br; M.e['hole'] = {'at': r4((0, h / 2, -D / 2)), 'size': [w, h, D]}; M.solid((0, h / 2, -D / 2), (w, h, .3), note='closed window'); M.write()
z1 = .10 + .08; window('WindowWood', 'lin1', [('SashL', 'sash1', g1, -1.83, 1, z1, -100), ('SashR', 'sash1', g1, 1.83, -1, z1, 100)], 4.0, 5.0, .16, 'white wooden window of an ordinary house, hole 4 x 5, two wings.')
window('WindowSteel', 'lin2', [('SashA', 'sash2', g2, -3.87, 1, .04, 0), ('SashB', 'sash2', g2, -1.26, 1, .10, 0), ('SashC', 'sash2', g2, 1.35, 1, .04, 0)], 8.0, 5.0, .12, 'wide steel window of the money house, hole 8 x 5, plaster reveal without casing.')
window('WindowHacienda', 'lin3', [('SashL', 'sash3', g3, -1.79, 1, .04, -100), ('SashR', 'sash3', g3, 1.79, -1, .04, 100), ('ShutterL', 'shutter', None, -1.79, 1, .44, -170), ('ShutterR', 'shutter', None, 1.79, -1, .44, 170)], 4.0, 8.0, .20, 'tall window of the mansion, hole 4 x 8, with inner shutters that bang in the storm. Shutters are built shut.')
for n, u, w, note in (('WindowBars', 'bars4', 4.4, 'forged bars for a hole 4 x 5'), ('WindowBarsWide', 'bars8', 8.4, 'forged bars for a hole 8 x 5')): M = Model(n, 'lower edge of the hole minus .25, middle, outside of the wall; bars stand out to -z', note, kind='Metal', group='4 windows'); M.part('Bars', put(A[u], (0, -.25, 0))); M.solid((0, 2.5, -.3), (w, 5.5, .3), note='bullets go through'); M.write()
for n, u, note in (('BlindOpen', 'blindopen', 'slats half open: throws stripes of light'), ('BlindShut', 'blindshut', 'slats shut')): M = Model(n, 'lower edge, middle, room side of the wall', note + ', for a hole 4 x 5', kind='Plastic', group='4 windows', attrs={'DoubleSided': True}); M.part('Blind', put(A[u], (0, -.05, .22), back=False)); M.write()
M = Model('Radiator', 'foot, middle, at the wall (+z = room)', 'ten cast iron ribs', kind='Metal', group='5 rooms'); M.part('Body', put(A['radiator'])); M.solid((0, 1.15, .46), (3.4, 2.3, .55)); M.write()
M = Model('LightSwitch', 'middle of the plate, at the wall', 'hang it 3.7 high. Toggle down = off', kind='Plastic', tags=['use'], group='5 rooms'); M.part('Plate', put(A['switch'])); M.part('Toggle', put(A['toggle'])); M.hinge('Toggle', (0, 0, .05), (1, 0, 0), (0, 48)); M.write()
M = Model('Socket', 'middle of the plate, at the wall', 'hang it 1.0 high', kind='Plastic', group='5 rooms'); M.part('Plate', put(A['socket'])); M.write()
