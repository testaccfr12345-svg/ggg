"""Hs_DoorsB: the doors of the hacienda. Thick mesquite, forged nails, no gold. DoorHacienda fits 4.5 x 7.5, DoorDouble and DoorBalcony fit 8 x 10, wall 1 thick."""
from kit import *; from parts import *; import surfs
surf('hdoor', like='mesquite', col=(80, 50, 33), foot=.7, footcol=(60, 48, 38), wear=.45); surf('hpan', like='carved', foot=.7); surf('hframe', like='mesquite', col=(70, 43, 28), foot=.5)
surf('sashwood', like='mesquite', col=(76, 48, 32), foot=.6, wear=.5); surf('black', col=(16, 16, 17), rough=.6)
reset(); A = Atlas('Hs_DoorsB', 1024); D = 1.0; J = .20; ZF = D / 2 - .03
HC = [(0, 0), (0, .10), (.06, .14), (.44, .14), (.50, .10), (.50, 0)]                     # a plain thick casing
def strap(s, y, l, t, x=0): # strap hinge that ends in a spear
    for sg in (1, -1): z = sg * (t / 2 + .02); s.prism([(x, y - .09), (x + l * .72, y - .07), (x + l * .78, y - .15), (x + l * .9, y - .1), (x + l, y), (x + l * .9, y + .1), (x + l * .78, y + .15), (x + l * .72, y + .07), (x, y + .09)], z - .02, z + .02, 'iron', skip='z' if sg > 0 else 'Z', twin='z', share='strap')
# ---- one leaf of planks: nails in rows
W, H = 4.5, 7.5; lw, lh, lt = W - 2 * J - .03, H - J - .03, .24; s = Shape(); n = 5
for i in range(n): s.box((lw / n * (i + .5), lh / 2 + .015, 0), (lw / n - .015, lh - .03, lt), 'hdoor', .03, twin='z', grain='y', edges='yx', share='plank%d' % (i % 4))
for y in (1.1, 5.9): strap(s, y, 3.2, lt)
for y in (.35, 3.0, 4.4, 6.95):
    for i in range(n):
        for sg in ('z', '-z'): rivet(s, (lw / n * (i + .5), y, (1 if sg == 'z' else -1) * lt / 2), .085, sg)
A.add('leaf', s, floating=True, moving=True)
s = Shape(); frame(s, W, H, D, 'hframe', J, stop=(-D / 2 + .22, ZF - lt - .01), cas=HC); hinges(s, -W / 2 + J, ZF + .02, (1.1, 5.9), 'iron', .06, .42); A.add('frame', s)
# ---- double door: the right leaf (x > 0), its fields are the salt pans of the desk again. Hinge at x = +3.8
W2, H2 = 8.0, 10.0; w2, h2, t2 = W2 / 2 - J - .015, H2 - J - .03, .28; s = Shape(); a, b, c, e = framed(s, w2, h2, t2, 'hdoor', (1,), (1, 1.9), stile=.52, top=.55, foot=.95, mid=.62, panels=False)[0], None, None, None
hol = framed(Shape(), w2, h2, t2, 'hdoor', (1,), (1, 1.9), stile=.52, top=.55, foot=.95, mid=.62, panels=False)
def pans(s, box, cells, t):
    x0, y0, x1, y1 = box
    for a, b, c, d in cells: panel(s, x0 + (x1 - x0) * a, y0 + (y1 - y0) * b, x0 + (x1 - x0) * c, y0 + (y1 - y0) * d, t - .02, 'hpan', deep=.10, field=0, rim=.05, slope=.05)
pans(s, hol[0], [(0, 0, .58, .55), (.58, 0, 1, .55), (0, .55, .36, 1), (.36, .55, 1, 1)], t2); pans(s, hol[1], [(0, 0, 1, .22), (0, .22, .42, .62), (.42, .22, 1, .46), (.42, .46, 1, .62), (0, .62, .62, 1), (.62, .62, 1, 1)], t2)
for y in (.55, 3.62, h2 - .3):
    for i in range(5):
        for sg in ('z', '-z'): rivet(s, (.30 + (w2 - .60) * i / 4, y, (1 if sg == 'z' else -1) * t2 / 2), .10, sg)
s.box((w2 + .02, h2 / 2, t2 / 2 + .04), (.26, h2 - .1, .08), 'hframe', .02, skip='z', grain='y'); A.add('leaf2', s, floating=True, moving=True)
s = Shape(); frame(s, W2, H2, D, 'hframe', J, stop=(-D / 2 + .2, ZF - t2 - .01), cas=[(x * 1.15, y * 1.2) for x, y in HC]); hinges(s, -W2 / 2 + J, ZF + .02, (1.2, 4.6, 8.4), 'iron', .07, .5); hinges(s, W2 / 2 - J, ZF + .02, (1.2, 4.6, 8.4), 'iron', .07, .5); A.add('frame2', s)
# ---- glazed leaf for the balcony: slim bars, a wooden foot
s = Shape(); t3 = .22; g = framed(s, w2, h2, t3, 'sashwood', (1,), (1, 2.6), stile=.36, top=.38, foot=.5, mid=.34, panels=True, skip=(1,)); x0, y0, x1, y1 = g[1]
s.box(((x0 + x1) / 2, (y0 + y1) / 2, 0), (.10, y1 - y0, .14), 'sashwood', .02, skip='yY', twin='z', grain='y')
for i in (1, 2, 3): s.box(((x0 + x1) / 2, y0 + (y1 - y0) * i / 4, 0), (x1 - x0, .10, .13), 'sashwood', .02, skip='xX', twin='z', share='gbar')
A.add('leaf3', s, floating=True, moving=True); glass3 = (x0, y0, x1, y1)
s = Shape(); frame(s, W2, H2, D, 'sashwood', J, stop=(-D / 2 + .2, ZF - t3 - .01), cas=[(x * 1.1, y) for x, y in HC]); hinges(s, -W2 / 2 + J, ZF + .02, (1.2, 4.6, 8.4), 'iron', .05, .4); hinges(s, W2 / 2 - J, ZF + .02, (1.2, 4.6, 8.4), 'iron', .05, .4); A.add('frame3', s)
# ---- handles: big ring, iron latch with a bar
s = Shape()
for sg in (1, -1):
    s.lathe((0, 0, 0), [(.24, 0), (.24, .02), (.16, .05), (.07, .07), (0, .10)], 'iron', 10, 'z', RX(180) if sg < 0 else None, share='rose')
    s.tube([(.30 * math.cos(math.pi * 2 * i / 12), -.30 + .30 * math.sin(math.pi * 2 * i / 12), sg * .09) for i in range(12)], .038, 'iron', 6, closed=True, share='bigring')
A.add('ring', s, floating=True, cull=False)
s = Shape()
for sg in (1, -1): s.box((0, 0, sg * .015), (.20, 1.25, .03), 'iron', .012, skip='z' if sg > 0 else 'Z', twin='z', share='lp'); s.tube(curve([(0, -.42, sg * .02), (0, -.30, sg * .20), (0, .30, sg * .20), (0, .42, sg * .02)], 3), .045, 'iron', 6, share='bow', caps=False)
A.add('latch', s, floating=True, cull=False); A.bake()
for R in (False, True):
    sx = -1 if R else 1; T = lambda x=0, y=0, z=0: at(x * sx, y, z, mx=R); HX = W / 2 - J
    M = Model('DoorHacienda' + ('R' if R else ''), 'hinge, foot. The leaf turns to +z', 'thick planks with forged nails and strap hinges.' + (' Hinge on the right.' if R else ' Hinge on the left (seen from +z).'), kind='Wood', tags=['door'], group='2 doors')
    M.part('Frame', put(A['frame'], T(HX, 0, -ZF))); M.part('Leaf', put(A['leaf'], T(.015, 0, -lt / 2)))
    lat = [put(A['latch'], T(lw - .42, 3.5, z) if z == 0 else T(lw - .42, 3.5, z)) for z in ()]
    M.part('Handle', [dict(put(A['latch'], T(lw - .42, 3.5, -lt / 2)))]); v = M.parts['Handle'][0]; v['p'] = v['p'] + np.where(v['p'][..., 2:] > -lt / 2, 1, -1) * np.array([0, 0, lt / 2]); M.hinge('Leaf', (0, 0, 0), (0, 1, 0), (0, 105 if R else -105)); M.hin[-1]['with'] = ['Handle']
    M.solid(((lw / 2 + .015) * sx, lh / 2, -lt / 2), (lw, lh, lt), mesh='Leaf')
    for x in (HX - W / 2 + J / 2, HX + W / 2 - J / 2): M.solid((x * sx, H / 2, -ZF), (J, H, D))
    M.solid((HX * sx, H - J / 2, -ZF), (W, J, D)); M.e['hole'] = {'at': r4((HX * sx, H / 2, -ZF)), 'size': [W, H, D]}; M.write()
def double(name, leaf, fr, t, handle, hy, note, glass=None, tags=()):
    M = Model(name, 'middle of the hole, foot, on the +z face of the wall', note + ' Two leaves, both turn to +z.', kind='Wood', tags=['door', *tags], group='2 doors'); M.part('Frame', put(A[fr], (0, 0, -ZF)))
    for side, sx in (('L', -1), ('R', 1)):
        hx = sx * (W2 / 2 - J); T = lambda x=0, y=0, z=0: at(hx - sx * (x), y, z, mx=sx > 0); M.part('Leaf' + side, put(A[leaf], T(.0, 0, -t / 2))); q = put(A[handle], T(w2 - .30, hy, -t / 2)); q['p'] = q['p'] + np.where(q['p'][..., 2:] > -t / 2, 1, -1) * np.array([0, 0, t / 2]); M.part('Handle' + side, q); w = ['Handle' + side]
        if glass: g = Shape(); a, b, c, d = glass; g.box(((a + c) / 2, (b + d) / 2, 0), (c - a, d - b, .035), 'black', skip='xXyY'); M.part('Glass' + side, put(plain(g), T(0, 0, -t / 2)), color=(188, 204, 206), material='Glass', transparency=.6); w.append('Glass' + side)
        M.hinge('Leaf' + side, (hx, 0, 0), (0, 1, 0), (0, 105 * sx)); M.hin[-1]['with'] = w; M.solid((hx - sx * w2 / 2, h2 / 2, -t / 2), (w2, h2, t), mesh='Leaf' + side); M.solid((sx * (W2 / 2 - J / 2), H2 / 2, -ZF), (J, H2, D))
    if glass: M.e['breaks'] = ['GlassL', 'GlassR']
    M.solid((0, H2 - J / 2, -ZF), (W2, J, D)); M.e['hole'] = {'at': r4((0, H2 / 2, -ZF)), 'size': [W2, H2, D]}; M.write()
double('DoorDouble', 'leaf2', 'frame2', t2, 'ring', 3.95, 'the door of the mansion: hall, study.')
double('DoorBalcony', 'leaf3', 'frame3', t3, 'latch', 3.9, 'glazed door to balcony or patio.', glass=glass3)
