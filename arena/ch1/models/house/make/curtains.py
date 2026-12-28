"""Hs_Cloth: curtains. Ordinary house: thin striped cotton, bleached by the sun. Mansion: heavy night blue wool, so that the cream hat is the brightest thing in the room.
Closed and drawn back are the same cloth on the same picture. Every wing hangs on a hinge along the rod: wind = a few degrees."""
from kit import *; from parts import *; import surfs
surf('check', sq=1, col=(178, 164, 132), stripe=((140, 92, 68), .13), photo='rough_linen', tile=1.2, gain=1.0, chroma=0, rough=.86, bump=.15, grime=.35, drip=.10, foot=.5, footcol=(96, 86, 70), big=.12, bigs=.7, ao=.55, aod=.9)
surf('wool', sq=1, col=(70, 84, 112), photo='poly_wool_herringbone', tile=1.1, gain=1.5, chroma=.0, rough=.9, bump=.2, grime=.4, foot=.6, footcol=(60, 54, 46), dust=.0, big=.18, bigs=.5, ao=.55, aod=.8)
surf('sheer', sq=1, col=(226, 219, 202), photo='rough_linen', tile=1.0, gain=1.2, chroma=0, rough=.85, bump=.12, grime=.25, foot=.4, big=.07, ao=.5, aod=.8)
surf('rodwood', like='mesquite', wear=.3)
reset(); A = Atlas('Hs_Cloth', 1024)
def cloth(W, H, n, mat, seg=4, nv=4, amp=.17, tie=None, w1=None, seed=0, lift=0):
    """a wing: x 0..W (hangs at x 0), foot at y 0. tie = (height share, width there) held back by a band"""
    w1 = w1 or W
    def fn(u, v):
        k = .55 + .45 * (1 - v) + .10 * math.sin(v * 5 + seed); f = u * n; a = amp * (.75 + .5 * rand(int(f + .5) + seed * 13)); ph = 2 * math.pi * f + .5 * math.sin(v * 2.4 + seed) * (1 - v); w = w1
        if tie: t = tie[0]; d = (v - t) / (1 - t) if v > t else (t - v) / t; w = tie[1] + (w1 * (1 if v > t else .78) - tie[1]) * (d ** .75); a *= .45 + .75 * d
        x = u * w + .06 * math.sin(ph * 1 + 1.2) * (1 - v); return (x, H * v + (.05 * math.sin(f * 2.1 + seed) * (1 - v) ** 4 if not lift else 0), a * k * math.sin(ph) + (.10 * (1 - v) ** 2) + (0 if not tie else .10 * (1 - abs(v - tie[0]))))
    s = Shape(); s.grid(fn, n * seg, nv, mat, share='cloth'); return s
A.add('short', cloth(2.25, 5.9, 6, 'check', amp=.12), floating=True, cull=False); A.add('tall', cloth(4.4, 11.0, 9, 'wool', amp=.22, nv=5, seed=3), floating=True, cull=False); A.add('sheer', cloth(4.2, 10.7, 9, 'sheer', amp=.13, nv=4, seed=5), floating=True, cull=False)
def rod(l, r, mat): s = Shape(); s.tube([(-l / 2, 0, 0), (l / 2, 0, 0)], r, mat, 7, caps=False); [s.lathe((sx * l / 2, 0, 0), [(r, 0), (r * 1.9, r * .8), (r * 2.1, r * 2), (r * 1.3, r * 3.4), (0, r * 4.2)], mat, 7, 'x', RY(180) if sx < 0 else None, share='end') for sx in (-1, 1)]; [s.box((sx * (l / 2 - .3), -.02, -.17), (.07, .16, .34), 'iron', skip='z', share='hook') for sx in (-1, 1)]; return s
A.add('rod4', rod(5.4, .05, 'steel'), floating=True); A.add('rod8', rod(10.4, .10, 'rodwood'), floating=True); A.add('rod8t', rod(9.6, .045, 'iron'), floating=True)
s = Shape(); s.lathe((0, 0, 0), [(.33, -.13), (.36, 0), (.33, .13)], 'saddledark', 12, 'y', RZ(12), sz=.72); A.add('band', s, floating=True, cull=False); A.bake()
def curtain(name, note, unit, rodu, W, H, y0, z, parts, how={}, mat='Fabric', extra=None):
    M = Model(name, 'lower edge of the hole / floor, middle, at the wall (+z = room)', note, kind='Cloth', group='6 cloth', attrs={'NoCollide': True}); M.part('Rod', put(A[rodu], (0, y0 + H - .02, z)))
    for n, u, x, mx in parts: M.part(n, put(u, at(x, y0, z, mx=mx), back=True), **how); M.hinge(n, (0, y0 + H, z), (1, 0, 0), (-12, 14), 'wind')
    if extra: extra(M)
    M.write()
curtain('CurtainShortClosed', 'thin cotton for a hole 4 x 5, drawn', 'short', 'rod4', 4.5, 5.9, -.55, .34, [('WingL', A['short'], -2.21, False), ('WingR', A['short'], 2.21, True)])
o = reuse(A, 'short', cloth(2.25, 5.9, 6, 'check', amp=.21, w1=.95, seed=1)); curtain('CurtainShortOpen', 'thin cotton for a hole 4 x 5, pushed aside', 'short', 'rod4', 4.5, 5.9, -.55, .34, [('WingL', o, -2.45, False), ('WingR', o, 2.45, True)])
curtain('CurtainTallClosed', 'heavy wool to the floor, 11 high, for holes up to 8 wide', 'tall', 'rod8', 8.8, 11.0, .03, .42, [('WingL', A['tall'], -4.32, False), ('WingR', A['tall'], 4.32, True)])
o2 = reuse(A, 'tall', cloth(4.4, 11.0, 9, 'wool', amp=.30, nv=5, seed=3, tie=(.4, .55), w1=1.9))
def bands(M): M.part('Bands', [put(A['band'], (sx * 4.52, .03 + 11 * .4, .50)) for sx in (-1, 1)])
curtain('CurtainTallOpen', 'heavy wool held back by leather bands, 11 high, for holes up to 8 wide', 'tall', 'rod8', 8.8, 11.0, .03, .42, [('WingL', o2, -4.80, False), ('WingR', o2, 4.80, True)], extra=bands)
curtain('CurtainSheer', 'thin white linen that lets light through and moves in the storm: hang it behind CurtainTallOpen', 'sheer', 'rod8t', 8.4, 10.7, .10, .16, [('WingL', A['sheer'], -4.14, False), ('WingR', A['sheer'], 4.14, True)], how=dict(transparency=.28))
