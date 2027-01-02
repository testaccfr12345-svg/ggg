"""Hs_Rugs: rugs woven by painter.py. They lie .02 over the floor, soft waves, one corner that never lies flat."""
from kit import *; from parts import *; import surfs, painter
surf('pile', col=(255, 255, 255), rough=.93, grime=.0, ao=.35, big=.10, bigs=.6, speck=.06, bump=.5, fine=.6); surf('back', col=(96, 84, 68), rough=.95, grime=.4); surf('fringe', col=(186, 174, 148), rough=.95, vary=.25, grime=.4)
reset(); A = Atlas('Hs_Rugs', 1024, ground=False)
def rug(name, w, d, pic, nu=9, nv=6, wave=.05, curl=.0, fr=0, seed=0, relief=.18, t=.05):
    def fn(u, v): x, y = (u - .5) * w, (v - .5) * d; h = wave * max(0, math.sin(u * 7 + seed) * math.sin(v * 5 + seed * 2)) + curl * max(0, (u + v - 1.62)) ** 2 * 6; return (x, t + h, -y)
    s = Shape(); s.grid(fn, nu, nv, 'pile'); A.add(name, s); A.paint(name, pic, relief); e = Shape(); N = [(i / nu, 0) for i in range(nu)] + [(1, j / nv) for j in range(nv)] + [(1 - i / nu, 1) for i in range(nu)] + [(0, 1 - j / nv) for j in range(nv)]; m = len(N)
    top = [fn(*q) for q in N]; low = [(x * 1.004, 0, z * 1.004) for x, _, z in top]; e.add(top + low, [(i, m + i, m + (i + 1) % m, (i + 1) % m) for i in range(m)], [[(i, .1), (i, 0), (i + 1, 0), (i + 1, .1)] for i in range(m)], 'back', px=.35)
    if fr:
        n = int(d / .16)
        for sx in (-1, 1):
            for i in range(n): z = -d / 2 + d * (i + .5) / n; a = (rand(i, sx + seed) - .5) * .22; l = fr * (.75 + .5 * rand(i, 3)); y = fn(0 if sx < 0 else 1, .5 - z / d)[1] * .5; p = [(sx * w / 2, y, z - .055), (sx * w / 2, y, z + .055), (sx * (w / 2 + l), .015, z + a + .035), (sx * (w / 2 + l), .015, z + a - .035)]; q = (0, 1, 2, 3) if sx > 0 else (3, 2, 1, 0); e.add(p, [q[::-1] if False else q], [[[(0, 0), (.11, 0), (.09, .3), (.02, .3)][k] for k in q]], 'fringe', share='fr%d' % (i % 5))
    A.add(name + '_e', e, cull=False)
rug('sarape', 10, 6.4, painter.sarape(), fr=.42, curl=.10, seed=1); rug('runner', 14, 3.13, painter.runner(), 12, 3, fr=.0, seed=2); rug('household', 6.6, 4.4, painter.household(), 7, 5, curl=.16, seed=4); rug('mat', 3.0, 1.8, painter.coir(), 3, 2, wave=0, relief=.5, t=.09)
# cow hide: neck at the top, four legs, soft outline
half = [(0, 3.12), (.62, 3.10), (1.02, 2.62), (1.55, 2.38), (2.45, 2.80), (3.10, 2.66), (3.18, 2.22), (2.56, 1.62), (2.42, .85), (2.62, -.1), (2.52, -1.0), (2.76, -1.62), (3.36, -2.20), (3.30, -2.72), (2.70, -2.78), (1.85, -2.36), (.95, -2.52), (.22, -2.70), (0, -3.25)]
q = [(p[0], p[1]) for p in curve([(x, y, 0) for x, y in half], 2)]; R = [(x * (1 + .035 * math.sin(i * 1.7)), y) for i, (x, y) in enumerate(q)] + [(-x * (1 + .04 * math.sin(i * 1.3 + 2)), y + .06 * math.sin(i * .9)) for i, (x, y) in list(enumerate(q))[-2:0:-1]]; R = R[::-1]; n = len(R); v = [(0, .05, 0)]; f = []
for k, q in ((1, .5), (2, 1.0)): v += [(x * q, .045 + (.05 * max(0, math.sin(i * .9)) if k == 2 else .02 * math.sin(i)), -y * q) for i, (x, y) in enumerate(R)]
for i in range(n): j = (i + 1) % n; f += [(0, 1 + i, 1 + j), (1 + i, 1 + n + i, 1 + n + j), (1 + i, 1 + n + j, 1 + j)]
s = Shape(); s.add(v, f, [[(v[c][0], -v[c][2]) for c in q] for q in f], 'pile'); A.add('hide', s); A.paint('hide', painter.hide(), .12)
s = Shape(); m = len(v); s.add([v[1 + n + i] for i in range(n)] + [(v[1 + n + i][0] * .99, 0, v[1 + n + i][2] * .99) for i in range(n)], [(i, n + i, n + (i + 1) % n, (i + 1) % n) for i in range(n)], [[(i * .3, .1), (i * .3, 0), (i * .3 + .3, 0), (i * .3 + .3, .1)] for i in range(n)], 'back', px=.3); A.add('hide_e', s, cull=False); A.bake()
for name, u, note in (('RugSarape', 'sarape', 'woven wool with fringe: study, hall of the mansion'), ('RugRunner', 'runner', 'long rug for a corridor'), ('RugHousehold', 'household', 'worn machine carpet for ordinary rooms'), ('DoorMat', 'mat', 'coir mat'), ('CowHide', 'hide', 'hide under Vargo\'s desk')): M = Model(name, 'middle, on the floor', note, kind='Cloth', group='6 cloth', attrs={'NoCollide': True}); M.part('Rug', [put(A[u]), put(A[u + '_e'])]); M.write()
