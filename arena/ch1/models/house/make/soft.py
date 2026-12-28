"""Hs_Soft: things one sits and lies on in ordinary rooms: sofa and armchair of the eighties, bed, folding cot (the bed in Marco's shop)."""
from kit import *; from parts import *; import surfs, painter
surf('throw', col=(255, 255, 255), rough=.95, grime=.2, ao=.45, big=.1, bump=.4, fine=.5); surf('frame', like='walnut', col=(82, 54, 36), wear=.5); surf('tube', col=(70, 82, 74), rough=.42, wear=.6, wearcol=(150, 148, 140), rust=.2, grime=.6); surf('beige', like='velour', col=(120, 106, 82))
reset(); A = Atlas('Hs_Soft', 1024)
def piping(s, a, b, mat, r=.03): s.tube(curve([a, tuple((Vector(a) + Vector(b)) / 2 + Vector((0, .03, .02))), b], 3), r, mat, 4, caps=False, px=.8)
def couch(seats, name, w0=2.5):
    """seats side by side, looks to +z. sagging in the middle, arms worn at the front"""
    s = Shape(); W = seats * w0; H = 1.55
    s.box((0, .62, -.05), (W + .3, .62, 2.7), 'velour', .04, skip='yY'); s.box((0, .20, -.05), (W + 1.3, .24, 2.6), 'frame', .03, skip='Y')
    for sx in (-1, 1):
        for z in (-1.15, 1.05): s.lathe((sx * (W / 2 + .35), 0, z), [(.10, 0), (.12, .06), (.09, .12)], 'frame', 8, share='foot', px=.6)
        s.cushion((sx * (W / 2 + .42), 1.42, 0), (.86, 2.2, 3.0), 'velour', .05, .22, 5, skip='y', fn=lambda p: (p.x + .05 * math.sin(p.z * 2) * (p.y > .2), p.y + (.10 if p.z > .8 and p.y > .6 else 0) * (p.z - .8), p.z), grain='z', share=None)
        s.box((sx * (W / 2 + .42), 1.2, 1.50), (.62, 1.6, .06), 'frame', .03, skip='z', grain='y', share='front')
    for i in range(seats):
        x = (i - (seats - 1) / 2) * w0; sag = .14 if i == (seats // 2) else .07
        s.cushion((x, 1.28, .25), (w0 - .05, .62, 2.35), 'velour', .10, .16, 5, skip='y', fn=lambda p, sag=sag, i=i: (p.x, p.y - (sag * (1 - (p.x / 1.25) ** 2) * (1 - ((p.z - .1) / 1.2) ** 2) if p.y > 0 else 0) + .03 * math.sin(p.x * 3 + i), p.z + .04 * math.sin(p.x * 2 + i * 2)), grain='x')
        s.cushion((x + .02 * (-1) ** i, 2.42, -.98), (w0 - .08, 1.95, .72), 'velour', .16, .2, 5, rot=RX(-11 - 2 * rand(i)), skip='yz', fn=lambda p, i=i: (p.x, p.y - .10 * (1 - (p.x / 1.3) ** 2) * (p.y > .5), p.z), grain='x'); piping(s, (x - w0 / 2 + .16, 1.60, 1.40), (x + w0 / 2 - .16, 1.60, 1.40), 'beige')
    s.cushion((0, 2.02, -1.42), (W + .4, 2.7, .42), 'velour', .04, .16, 4, rot=RX(-6), skip='y', grain='x'); A.add(name, s, group=name)
couch(3, 'sofa', 2.35); couch(1, 'chair', 2.45)
def drape(w, l, top, hang, mat, seed=0, amp=.10, nu=14, nv=8, thick=.02, z0=0):
    """a blanket over a bed: x across, hangs over both long sides"""
    tot = w + 2 * hang
    def fn(u, v):
        q = (u - .5) * tot; e = abs(q) - w / 2; wob = amp * math.sin(v * 9 + seed) * math.sin(u * 5 + seed); z = l * (v - .5) + z0
        if e <= 0: return (q, top + .04 * math.sin(q * 1.7 + v * 5 + seed) + .05 * math.sin(v * 13 + q) * .6 + .03, -z)
        r = .14; a = min(1, e / (r * 1.57)); return (math.copysign(w / 2 + r * math.sin(a * 1.57) + (.04 + .10 * max(0, math.sin(v * 17 + seed + (q > 0)))) * min(1, e), q), top + .03 - r * (1 - math.cos(a * 1.57)) - max(0, e - r * 1.57) + wob * .5 * min(1, e), -z)
    s = Shape(); s.grid(fn, nu, nv, mat); return s
def pillow(s, at_, w, h, t, rot=None, mat='linen', seed=0):
    def f(p): x, y = p.x / (w / 2), p.z / (h / 2); k = max(0, 1 - abs(x) ** 3) ** .5 * max(0, 1 - abs(y) ** 3) ** .5; return (p.x * (1 - .06 * (1 - abs(y))), math.copysign(t / 2 * k, p.y) - .10 * math.exp(-(x * x + y * y) * 4) * (p.y > 0) + .02 * math.sin(x * 9 + seed) * k, p.z * (1 - .06 * (1 - abs(x))))
    s.cushion(at_, (w, .1, h), mat, 0, .02, 6, rot=rot, fn=f, grain='x')
# ---- bed: 5 wide, 7.6 long, head at -z
s = Shape()
for sx in (-1, 1):
    for z, h in ((-3.75, 3.7), (3.75, 2.1)): s.box((sx * 2.42, h / 2, z), (.26, h, .26), 'frame', .03, skip='y', grain='y'); s.lathe((sx * 2.42, h, z), [(.10, 0), (.07, .05), (.13, .15), (.09, .26), (0, .30)], 'frame', 8, share='ball')
    s.box((sx * 2.42, 1.05, 0), (.14, .42, 7.24), 'frame', .02, skip='zZ')
for z, y0, y1, n in ((-3.75, 1.3, 3.42, 3), (3.75, .95, 1.90, 3)):
    s.box((0, y1, z), (4.6, .24, .16), 'frame', .03, skip='xX', twin='z'); s.box((0, y0 - .1, z), (4.6, .24, .14), 'frame', .02, skip='xX', twin='z')
    for i in range(n + 1): s.box((-2.3 + 4.6 * i / n, (y0 + y1) / 2, z), (.16 if 0 < i < n else .05, y1 - y0 - .2, .13), 'frame', .01, skip='yY', twin='z', grain='y', share='mun%d%d' % (z > 0, 0 < i < n))
    for i in range(n): panel(s, -2.3 + 4.6 * i / n + .06, y0, -2.3 + 4.6 * (i + 1) / n - .06, y1 - .1, .12, 'frame', deep=.04, z=z, share='bedpan%d%d' % (z > 0, i % 2))
s.cushion((0, 1.42, 0), (4.66, .78, 7.2), 'ticking', .04, .18, 4, skip='y', grain='z'); pillow(s, (-1.12, 1.98, -2.85), 2.1, 1.35, .55, RY(6) @ RX(8), seed=1); pillow(s, (1.14, 1.96, -2.80), 2.1, 1.35, .52, RY(-9) @ RX(8), seed=4); A.add('bed', s, group='bed')
A.add('bedcover', drape(4.7, 4.9, 1.86, .78, 'throw', 2, nu=14, nv=9, z0=-1.12), group='bed', cull=False); s = drape(4.72, .75, 1.93, .60, 'linen', 5, nu=12, nv=2, z0=1.62); A.add('bedsheet', s, group='bed', cull=False)
small = np.asarray(painter.sarape(480, 330)); A.paint('bedcover', np.rot90(np.concatenate([small, small[:, ::-1]], 1)[:, 60:900]) * .92, .10)
# ---- cot: tubes, canvas, a rolled up blanket. Head at -z
s = Shape(); W, L, H = 3.1, 6.9, 1.45
for sx in (-1, 1): s.tube([(sx * W / 2, H, -L / 2), (sx * W / 2, H, L / 2)], .065, 'tube', 6)
for z in (-2.7, 0, 2.7):
    for sx in (-1, 1): s.tube([(sx * W / 2, H - .02, z), (sx * W * .18, .62, z + .02 * sx), (-sx * W * .42, .06, z)], .05, 'tube', 6, share='xleg'); s.box((-sx * W * .42, .045, z), (.5, .09, .13), 'tube', .02, skip='y', share='xfoot')
s.grid(lambda u, v: ((u - .5) * (W + .16), H + .05 - .17 * (1 - (2 * u - 1) ** 2) * (.55 + .45 * abs(math.sin(v * math.pi * 3))), L / 2 - .08 - (L - .16) * v), 6, 9, 'canvas'); s.grid(lambda u, v: ((u - .5) * (W + .10), H - .02 - .17 * (1 - (2 * u - 1) ** 2) * (.55 + .45 * abs(math.sin(v * math.pi * 3))), L / 2 - .08 - (L - .16) * v), 4, 4, 'canvas', flip=True, px=.5)
for sx in (-1, 1): s.grid(lambda u, v: (sx * (W / 2 + .085 * math.cos(u * 3.6 - .9)), H + .085 * math.sin(u * 3.6 - .9), (L / 2 - .08 - (L - .16) * v) * sx), 4, 1, 'canvas', flip=True, px=.7)
pillow(s, (.05, 1.62, -2.7), 2.0, 1.2, .42, RY(5), 'linen', 2); A.add('cot', s, group='cot')
A.add('cotblanket', drape(2.75, 3.7, 1.50, .55, 'blanket', 7, amp=.16, nu=12, nv=8, z0=-1.35), group='cot', cull=False); A.bake()
M = Model('SofaOld', 'middle of the foot, looks to +z', 'three seats, sagging. seat 1.6 high', kind='Cloth', tags=['cover'], group='7 rooms'); M.part('Body', put(A['sofa'])); M.solid((0, .8, .1), (8.4, 1.6, 2.9)); M.solid((0, 2.2, -1.2), (8.4, 2.4, .9)); [M.solid((x, 1.3, 0), (.9, 2.6, 3.0)) for x in (-3.95, 3.95)]; M.write()
M = Model('ArmchairOld', 'middle of the foot, looks to +z', 'goes with SofaOld', kind='Cloth', group='7 rooms'); M.part('Body', put(A['chair'])); M.solid((0, .8, .1), (4.0, 1.6, 2.9)); M.solid((0, 2.2, -1.2), (4.0, 2.4, .9)); [M.solid((x, 1.3, 0), (.9, 2.6, 3.0)) for x in (-1.64, 1.64)]; M.write()
M = Model('Bed', 'middle of the foot, head at -z', 'wide bed with a woven cover, lying height 1.9', kind='Wood', group='7 rooms'); M.part('Body', put(A['bed'])); M.part('Cover', [put(A['bedcover']), put(A['bedsheet'])]); M.solid((0, .95, 0), (5.1, 1.9, 7.7)); M.solid((0, 1.85, -3.75), (5.1, 3.7, .3)); M.write()
M = Model('Cot', 'middle of the foot, head at -z', 'folding bed of Marco\'s shop (sleep = next mission), lying height 1.5', kind='Cloth', tags=['use'], group='7 rooms'); M.part('Body', put(A['cot'])); M.part('Blanket', put(A['cotblanket'], back=True)); M.solid((0, .8, 0), (3.2, 1.6, 7.0)); M.write()
