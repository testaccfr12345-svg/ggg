"""VargoDesk: the old paymaster's desk of the salt works. Visitors stand at +z in front of a blank wall of wood (cover, 3.6 high),
Vargo sits at -z and looks at his pigeonholes: one envelope for every shop, one hole is empty."""
from kit import *; import surfs
reset(); A = Atlas('Hs_Desk', 1024)
def rivet(s, p, r=.055, axis='z', mat='iron', rot=None): s.lathe(p, [(r, 0), (r * .85, r * .4), (0, r * .62)], mat, 6, axis, rot, share='rivet' + mat, px=.8)
W, D, T = 10.0, 4.3, 2.82                       # width, depth, height of the writing top
F = D / 2                                       # front at +F
# ---- right half (x > 0) of everything that is the same on both sides
s = Shape()
for z, h, n in ((F - .32, 3.36, 'pf'), (-F + .32, 2.6, 'pb')):   # posts with iron shoes
    s.box((W / 2 - .32, h / 2 + .02, z), (.56, h - .04, .56), 'mesquite', .05, skip='yY', grain='y'); s.box((W / 2 - .32, .17, z), (.62, .34, .62), 'iron', .03, skip='yY', px=.8)
s.box((W / 2 - .24, .62, -.0), (.2, .5, D - 1.1), 'mesquite', .03, skip='zZ'); s.box((W / 2 - .24, 2.42, -.0), (.2, .36, D - 1.1), 'mesquite', .03, skip='zZ')      # side: rails and two raised fields
for z in (-.86, .72): s.box((W / 2 - .33, 1.55, z + .07), (.16, 1.5, 1.42), 'carved', .09, skip='xyYzZ', grain='y')
s.box((W / 2 - .27, 1.55, -.07), (.2, 1.42, .18), 'mesquite', .02, skip='yY', grain='y'); s.box((W / 2 - .36, 1.55, 0), (.05, 1.5, D - 1.1), 'mesquite_in', skip='xyYzZ', grain='y', px=.6)
# drawers: three, on Vargo's side
x0, x1 = 2.05, W / 2 - .6; xm, xw = (x0 + x1) / 2, x1 - x0
s.box((x0 - .06, 1.42, -.12), (.14, 2.34, D - .5), 'mesquite_in', .02, skip='yYZ', px=.6)                                            # wall of the knee hole
s.box((xm, .38, -F + .30), (xw, .2, .2), 'mesquite', .02, skip='xX')
for i, (y, h) in enumerate(((.92, .86), (1.72, .66), (2.30, .42))):
    if i < 2:
        s.box((xm, y, -F + .24), (xw - .05, h - .05, .12), 'mesquite', .035, skip='Z'); s.box((xm, y, -F + .17), (xw - .42, h - .30, .05), 'carved', .022, skip='Z')
    s.box((xm, y + h / 2 + .01, -F + .33), (xw, .07, .1), 'mesquite_in', skip='xXZ', px=.5)
def pull(s, y, z): # iron ring that hangs down
    s.box((xm, y + .05, z), (.34, .12, .03), 'iron', .012, skip='Z', share='pullplate'); s.tube([(xm + .14 * math.cos(a), y + .05 + .15 * math.sin(a) - .02, z - .04) for a in [math.pi + math.pi * i / 5 for i in range(6)]], .022, 'iron', 5, share='pullring', caps=False)
pull(s, 1.0, -F + .135); pull(s, 1.8, -F + .135)
A.add('half', s, mirror=True, group='desk')
# ---- the drawer that opens (upper right one, seen from Vargo: his left hand)
s = Shape(); s.box((xm, 2.30, -F + .24), (xw - .05, .37, .12), 'mesquite', .035); s.box((xm, 2.30, -F + .17), (xw - .42, .14, .05), 'carved', .022, skip='Z'); pull(s, 2.33, -F + .135)
for x in (x0 + .1, x1 - .1): s.box((x, 2.27, -F + 1.45), (.08, .28, 2.3), 'mesquite_in', skip='yzZ', px=.5)
s.box((xm, 2.15, -F + 1.45), (xw - .2, .05, 2.3), 'mesquite_in', skip='xXzZ', px=.5); s.box((xm, 2.27, -F + 2.58), (xw - .2, .28, .06), 'mesquite_in', skip='xXy', px=.5)
A.add('drawer', s, group='desk', moving=True)
# ---- the front wall: frame, and in the middle the salt pans, cut into the wood as one sees them from the hill
s = Shape(); z = F - .30
s.box((0, .50, z), (W - 1.1, .56, .34), 'mesquite', .05, skip='xXy', dim='z'); s.box((0, 3.02, z), (W - 1.1, .40, .34), 'mesquite', .05, skip='xX', dim='z')
s.box((0, 1.8, z - .10), (W - 1.1, 2.1, .06), 'mesquite_in', skip='xXyY', px=.6)
for x in (-2.86, 2.86): s.box((x, 1.80, z), (.44, 2.08, .32), 'mesquite', .04, skip='yY', grain='y', dim='z')
for sx in (-1, 1): s.box((sx * 3.76, 1.80, z + .02), (1.22, 1.86, .12), 'carved', .11, skip='z', grain='y')
cells = [(-2.62, .84, -1.34, 1.74), (-2.62, 1.74, -1.34, 2.76), (-1.34, .84, -.36, 1.36), (-1.34, 1.36, -.36, 2.02), (-1.34, 2.02, .42, 2.76), (-.36, .84, .92, 2.02), (.42, 2.02, .92, 2.76), (.92, .84, 2.62, 1.58), (.92, 1.58, 1.74, 2.76), (1.74, 1.58, 2.62, 2.12), (1.74, 2.12, 2.62, 2.76)]
pans = [(a, b, c - a, d - b) for a, b, c, d in cells]
for i, (x, y, w, h) in enumerate(pans): # every pan: a flat field with sloping dams round it
    a = .045; b = .13; q = [(x, y), (x + w, y), (x + w, y + h), (x, y + h)]; k = [(x + a, y + a), (x + w - a, y + a), (x + w - a, y + h - a), (x + a, y + h - a)]; m = [(x + b, y + b), (x + w - b, y + b), (x + w - b, y + h - b), (x + b, y + h - b)]; zz = z + .15; d = .10 + .035 * rand(i)
    v = [(*p, zz) for p in q] + [(*p, zz) for p in k] + [(*p, zz - d) for p in m]; f = [(j, (j + 1) % 4, 4 + (j + 1) % 4, 4 + j) for j in range(4)] + [(4 + j, 4 + (j + 1) % 4, 8 + (j + 1) % 4, 8 + j) for j in range(4)] + [(8, 9, 10, 11)]
    s.add(v, f, [[(v[c][0], v[c][1]) for c in t] for t in f], 'carved', smooth=False)
s.box((0, .80, z + .02), (5.28, .06, .28), 'mesquite', skip='xXz'); s.box((0, 2.80, z + .02), (5.28, .06, .28), 'mesquite', skip='xXz')
for x in (-2.86, 2.86): # iron straps over the two stiles, with nails
    s.box((x, 1.80, z + .175), (.20, 2.5, .035), 'iron', .012, skip='z', share='strap', px=.8)
    for y in (.68, 1.36, 2.24, 2.92): rivet(s, (x, y, z + .19), .062)
A.add('front', s, group='desk')
# ---- the top: four thick planks, the crest that everybody has leaned on, leather to write on
s = Shape(); zb, zl0, zl1, zf = -F + .02, -1.74, .50, F - .58
s.box((0, T - .12, (zb + zl0) / 2), (W + .16, .24, zl0 - zb), 'mesquite_top', .035, dim='y'); s.box((0, T - .12, (zl1 + zf) / 2), (W + .10, .24, zf - zl1), 'mesquite_top', .03, skip='zZ', dim='y')
for sx in (-1, 1): # boards across at both ends, the leather lies between them
    for i in range(3): s.box((sx * (W / 2 + .06 - .38 - i * .765), T - .12, (zl0 + zl1) / 2), (.755, .24, zl1 - zl0 - .01), 'mesquite_top', .03, skip='zZ' if i else 'zZ' + ('x' if sx > 0 else 'X'), grain='z', dim='y')
s.box((0, T - .20, (zl0 + zl1) / 2), (5.6, .06, zl1 - zl0), 'mesquite_in', skip='xXYzZ', px=.4)
s.box((0, 3.46, F - .30), (W + .24, .30, .78), 'mesquite_top', .07, seg=2, dim='y')
s.box((0, T - .015, (zl0 + zl1) / 2), (5.54, .05, zl1 - zl0), 'saddle', .02, skip='y', grain='x')
for i in range(15):
    for z in (zl0 + .09, zl1 - .09): rivet(s, (-2.66 + i * .38, T + .008, z), .036, 'y', 'brass')
for i in range(5):
    for x in (-2.66, 2.66): rivet(s, (x, T + .008, -1.36 + i * .37), .036, 'y', 'brass')
A.add('top', s, group='desk')
# ---- pigeonholes under the crest, open to Vargo, with the envelopes
s = Shape(); z0, z1 = F - 1.04, F - .42; n = 11; y0, y1 = T, 3.32; ww = (W - 1.3) / n
s.box((0, y1 - .02, (z0 + z1) / 2), (W - 1.2, .06, z1 - z0), 'mesquite', .015, skip='Zy'); s.box((0, (y0 + y1) / 2, z1), (W - 1.2, y1 - y0, .04), 'mesquite_in', skip='xXyYZ', px=.6)
for i in range(n + 1): s.box((-(W - 1.3) / 2 + i * ww, (y0 + y1) / 2 - .02, (z0 + z1) / 2 + .03), (.07, y1 - y0 - .04, z1 - z0 - .06), 'mesquite', .012, skip='yYZ', grain='z', share='wall%d' % (i % 3), px=.8)
for i in range(n):
    if i == 7: continue                      # the empty one
    k = 1 + (i * 5) % 3
    for j in range(k): s.box((-(W - 1.3) / 2 + (i + .5) * ww + (rand(i, j) - .5) * .12, y0 + .045 + j * .05, z0 + .30 + rand(i, j + 5) * .08), (.56, .036, .52), 'kraft', rot=RY((rand(i, j + 9) - .5) * 16), skip='y', share='env%d' % ((i + j) % 4))
A.add('holes', s, group='desk')
A.bake()
M = Model('VargoDesk', 'middle of the foot. Visitors stand at +z, Vargo sits at -z', 'hero, cover for the boss fight: crest 3.6 high, writing top 2.82. One pigeonhole is empty', kind='Wood', tags=['cover'], group='1 hero')
M.part('Body', [put(A['half']), put(A['half'], at(mx=True)), put(A['front']), put(A['top']), put(A['holes']), put(A['drawer'])])
M.part('Drawer', put(A['drawer'], at(mx=True))); M.hinge('Drawer', (-3.2, 2.3, -F + .24), (0, 0, -1), (0, 1.7), 'slide')
M.solid((0, 1.8, F - .5), (10.2, 3.6, 1.0)); M.solid((0, 1.41, -.5), (10.2, 2.82, 3.3)); M.write()
