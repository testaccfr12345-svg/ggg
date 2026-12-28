"""Hs_Doors: the doors of ordinary houses (money house, stairwells, shops, offices). All fit a hole of 4.5 x 7.5 in a wall 1 thick.
0,0,0 = hinge, foot. The door opens towards +z. 'hole' in models.json says where the hole of the wall has to be."""
from kit import *; from parts import *; import surfs
HAND = (3.55, 3.45, .1, 1.1, (120, 104, 84), .55, -.06)                       # greasy place round the handle
KICK = (2.1, .2, .1, 1.7, (96, 84, 70), .6, .1)
surf('dwood', like='walnut', col=(104, 68, 42), foot=.7, spots=[HAND, KICK], wear=.42, drip=.12); surf('dwhite', like='whitepaint', col=(192, 187, 173), foot=.9, spots=[HAND, KICK], wear=.62, drip=.25)
surf('dgreen', like='greenpaint', col=(74, 98, 86), foot=.8, spots=[HAND, KICK], wear=.6, drip=.2)
surf('dsteel', col=(82, 90, 92), photo='green_metal_rust', tile=7, gain=.6, chroma=.1, rough=.44, bump=.22, rust=.30, wear=.5, wearcol=(138, 134, 126), foot=1.0, drip=.35, grime=.7, spots=[HAND, KICK], ao=.5, chips=.45)
surf('jambwood', like='dwood', foot=.5, spots=()); surf('jambwhite', like='dwhite', foot=.5, spots=()); surf('jambgreen', like='dgreen', foot=.5, spots=()); surf('jambsteel', like='dsteel', foot=.7, spots=()); surf('black', col=(16, 16, 17), rough=.6, grime=.2)
reset(); A = Atlas('Hs_Doors', 1024)
W, H, D = 4.5, 7.5, 1.0; J = .17; lw, lh, lt = W - 2 * J - .03, H - J - .03, .17; HX, ZF = W / 2 - J, D / 2 - .03   # hinge line: left edge of the leaf, its front face
def leafshape(kind):
    s = Shape(); m = 'd' + kind; z = 0
    if kind == 'wood': framed(s, lw, lh, lt, m, (1, 1), (1.0, 1.55, .62), stile=.52, top=.5, foot=.8, mid=.40, mun=.34)
    if kind == 'white': framed(s, lw, lh, lt, m, (1,), (1, 1.25), stile=.60, top=.58, foot=1.0, mid=.72)
    if kind == 'green':
        h = framed(s, lw, lh, lt, m, (1,), (1, 1.5), stile=.56, top=.52, foot=.9, mid=.62, skip=(1,)); a, b, c, d = h[1]; bw = .10     # bars between the panes
        for i in (1, 2): s.box((a + (c - a) * i / 3, (b + d) / 2, 0), (bw, d - b, .12), m, .02, skip='yY', twin='z', grain='y', share='bar')
        s.box(((a + c) / 2, (b + d) / 2, 0), (c - a, bw, .11), m, .02, skip='xX', twin='z')
    if kind == 'steel':
        s.box((lw / 2, lh / 2 + .015, 0), (lw, lh - .03, lt), m, .02, twin='z', grain='y')
        for sg in (1, -1):
            for y in (.16, 2.55, 4.95, lh - .13): s.box((lw / 2, y, sg * (lt / 2 + .025)), (lw - .1, .20, .05), m, .015, skip='z' if sg > 0 else 'Z', twin='z', share='srail')
            for x in (.13, lw - .13): s.box((x, lh / 2, sg * (lt / 2 + .025)), (.18, lh - .35, .05), m, .015, skip='z' if sg > 0 else 'Z', twin='z', share='sstile', grain='y')
            for y in (.16, 2.55, 4.95, lh - .13):
                for x in (.13, lw - .13): rivet(s, (x, y, sg * (lt / 2 + .05)), .05, 'z' if sg > 0 else '-z', m)
        for sg, q in ((1, 'z'), (-1, 'Z')): # sight slot with its slide, and the lock case: here he picks
            s.box((lw / 2, 5.75, sg * (lt / 2 + .03)), (1.3, .42, .06), 'jambsteel', .02, skip=q, twin='z', share='slot1'); s.box((lw / 2, 5.75, sg * (lt / 2 + .075)), (1.0, .20, .04), 'black', .01, skip=q, twin='z', share='slot2')
            s.box((lw - .42, 3.4, sg * (lt / 2 + .06)), (.62, .86, .12), 'jambsteel', .025, skip=q, twin='z', share='case'); s.cyl((lw - .42, 3.28, sg * (lt / 2 + .13)), .085, .03, 'steel', 'z', 10, share='keyring'); s.box((lw - .42, 3.28, sg * (lt / 2 + .147)), (.02, .09, .006), 'black', skip=q, share='keyslit', twin='z')
    return s
def frameshape(kind):
    s = Shape(); m = 'jamb' + kind; frame(s, W, H, D, m, J, stop=(-D / 2 + .25, ZF - lt - .01), cas=[(0, 0), (0, .06), (.30, .06), (.30, 0)] if kind == 'steel' else None); hinges(s, -HX, ZF + .02, (.9, lh / 2, lh - .7), 'steel' if kind in ('white', 'steel') else 'brass'); return s
for k in ('wood', 'white', 'green', 'steel'): A.add('leaf_' + k, leafshape(k), floating=True, moving=True); A.add('frame_' + k, frameshape(k))
s = Shape(); doorknob(s, 0, 0, lt); A.add('knob', s, floating=True, cull=False)
s = Shape(); lever(s, 0, 0, lt, 'steel', -1); A.add('lever', s, floating=True, cull=False)
s = Shape()
for sg in (1, -1): s.tube([(0, -.42, sg * (lt / 2 + .02)), (0, -.36, sg * (lt / 2 + .24)), (0, .36, sg * (lt / 2 + .24)), (0, .42, sg * (lt / 2 + .02))], .045, 'steel', 6, share='grip', caps=False)
A.add('grip', s, floating=True, cull=False); A.bake()
def door(name, kind, handle, hy, hx, note, tags=(), glass=None, mat='Wood'):
    for R in (False, True):
        sx = -1 if R else 1; M = Model(name + ('R' if R else ''), 'hinge, foot. The leaf turns to +z', note + (' Hinge on the right.' if R else ' Hinge on the left (seen from +z).'), kind=mat, tags=['door', *tags], group='2 doors')
        T = lambda x=0, y=0, z=0: at(x * sx, y, z, mx=R)
        M.part('Frame', put(A['frame_' + kind], T(HX, 0, -ZF))); M.part('Leaf', put(A['leaf_' + kind], T(.015, 0, -lt / 2))); M.part('Handle', put(A[handle], T(hx, hy, -lt / 2)))
        w = ['Handle']
        if glass:
            g = Shape(); x0, y0, x1, y1 = glass; g.box(((x0 + x1) / 2, (y0 + y1) / 2, 0), (x1 - x0, y1 - y0, .035), 'black', skip='xXyY'); M.part('Glass', put(plain(g), T(.015, 0, -lt / 2)), color=(196, 210, 204), material='Glass', transparency=.45, reflectance=0); w.append('Glass'); M.e['breaks'] = ['Glass']
        M.hinge('Leaf', (0, 0, 0), (0, 1, 0), (0, -105 if not R else 105), with_=w); M.hin[-1]['with'] = M.hin[-1].pop('with_')
        if handle != 'grip': M.hinge('Handle', ((hx + .0) * sx, hy, -lt / 2), (0, 0, 1), (0, (35 if handle == 'lever' else 70) * sx))
        M.solid(((lw / 2 + .015) * sx, lh / 2, -lt / 2), (lw, lh, lt), mesh='Leaf')
        for x in (HX - W / 2 + J / 2, HX + W / 2 - J / 2): M.solid((x * sx, H / 2, -ZF), (J, H, D))
        M.solid((HX * sx, H - J / 2, -ZF), (W, J, D)); M.e['hole'] = {'at': r4((HX * sx, H / 2, -ZF)), 'size': [W, H, D]}; M.write()
door('DoorWood', 'wood', 'knob', 3.35, lw - .26, 'six panels, brown varnish, brass knob.')
door('DoorWhite', 'white', 'lever', 3.45, lw - .30, 'old white paint, kicked at the foot, lever handle.')
gx = [.56, .03 + .9 + (lh - .03 - .9 - .52 - .62) * 1 / 2.5 + .62, lw - .56, lh - .52]; door('DoorGlass', 'green', 'lever', 3.15, lw - .28, 'six panes over a panel, the glass is one own mesh that can break.', glass=gx)
door('DoorSteel', 'steel', 'grip', 3.4, lw - 1.02, 'welded steel door with sight slot and lock case (lock at x 3.7, y 3.28): money house, cellar, generator room.', mat='Metal')
