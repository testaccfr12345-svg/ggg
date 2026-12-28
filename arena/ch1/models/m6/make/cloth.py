"""M6_Sheer: the thin curtains of the balcony door in the storm (same linen as CurtainSheer of the house set), and the plastic that is still on his mattress"""
from mk import *
surf('sheer_', col=(214, 210, 198), photo='rough_linen', tile=2.6, gain=.5, chroma=0, rough=.85, bump=.12, grime=.25, foot=1.6, footcol=(120, 116, 104), big=.07, ao=.5, aod=.8)
reset(); A = Atlas('M6_Sheer', 1024, 256, ground=False); W, H = 4.1, 10.7
def wing(a0, a1, seed, folds=8, sway=.0, nu=30, nv=9, lift=.12):
    """cloth hangs at v = 1 from the rod and is blown to +z: angle to the vertical grows from a0 at the rod to a1 at the hem, the hem whips back"""
    P = [(0.0, H)]; n = 60 # line of the middle, top to bottom
    for i in range(n): t = (i + .5) / n; a = math.radians(a0 + (a1 - a0) * t ** 1.3 - 46 * lift * 10 * max(0, t - .82)); z, y = P[-1]; P.append((z + math.sin(a) * H / n, y - math.cos(a) * H / n))
    def fn(u, v):
        t = 1 - v; k = min(int(t * n), n - 1); f = t * n - k; z = P[k][0] * (1 - f) + P[k + 1][0] * f; y = P[k][1] * (1 - f) + P[k + 1][1] * f; ph = 2 * math.pi * folds * u + seed; am = .13 * (1 + 1.6 * t) * (1 - .45 * t * t)
        belly = 1 + .16 * math.sin(math.pi * u + .4 * seed) - .30 * (u - .5) * math.sin(seed) * t; x = u * W * (1 - .10 * t) + sway * t * t + .10 * math.sin(ph * .5 + 3 * t); return (x, max(.06, y + .22 * t * t * math.sin(2.2 * u * math.pi + seed)), z * belly + am * math.sin(ph))
    s = Shape(); s.grid(fn, nu, nv, 'sheer_', share='w', size=(W * 1.35, H)); return s
A.add('w', wing(12, 74, .8, sway=.5), floating=True, cull=False); s = Shape(); s.tube([(-4.7, 0, 0), (4.7, 0, 0)], .045, 'forged', 6); [s.cyl((-4.5 + 1.0 * i, 0, 0), .10, .035, 'forged', 'x', 8, share='rg') for i in range(10)]; [s.box((sx * 4.4, -.02, -.09), (.07, .16, .20), 'forged', skip='z', share='hk') for sx in (-1, 1)]; A.add('rod', s, floating=True, cull=False); A.bake()
def cur(name, note, a, b):
    M = Model(name, 'floor, middle of the hole, at the wall (+z = room)', note, kind='Cloth', group=G3, attrs={'NoCollide': True}); M.part('Rod', put(A['rod'], (0, H + .06, .20)))
    for n, q, x, mx in (('WingL', a, -4.35, False), ('WingR', b, 4.35, True)): M.part(n, put(reuse(A, 'w', wing(*q[0], **q[1])), at(x, 0, .20, mx=mx), back=True), transparency=.22); M.hinge(n, (0, H, .20), (1, 0, 0), (-14, 10), 'wind')
    M.write()
cur('CurtainBlownA', 'gust: thin wet curtains of the open balcony door (DoorBalcony, hole 8 x 10), blown far into the room. Swap A and B or let the wind hinge swing them', ((14, 78, .8), dict(sway=.5)), ((8, 58, 2.1), dict(sway=-.3)))
cur('CurtainBlownB', 'between two gusts: the same curtains, half fallen back', ((4, 40, 2.6), dict(sway=.2)), ((9, 30, 4.4), dict(sway=.3)))
def film(u, v): # clear plastic over a mattress 5 x 7.6, wrinkles, loose at the corners
    x, z = (u - .5) * 5.4, (v - .5) * 8.0; e = max(abs(x) - 2.45, abs(z) - 3.72, 0); return (min(2.58, max(-2.58, x)), .74 - min(.62, e * 4.2) + .025 * math.sin(x * 7 + z * 3) * math.sin(z * 4.1 - x) + .02 * math.sin(z * 9), min(3.86, max(-3.86, z)))
s = Shape(); s.grid(film, 14, 20, 'opal', flip=True); m = Shape(); m.cushion((0, .40, 0), (5.0, .62, 7.5), 'opal', puff=.04, r=.16, n=6)
M = Model('MattressPlastic', 'middle, lower side of the mattress; long side along z', 'new mattress, the plastic of the shop is still on it. On a bed frame or on the floor', kind='Cloth', group=G3); M.part('Mattress', plain(m, angle=80), color=(196, 194, 186), material='Fabric'); M.part('Plastic', plain(s, angle=80), color=(214, 224, 228), material='Glass', transparency=.68); M.solid((0, .4, 0), (5, .75, 7.5)); M.write()
