# Goods of the salt hall: pallet, stack of pallets, salt sacks, sack pallet, gun crate, cartons, notice board. Picture set DK_Goods (1024)
import random, sys, os
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import base
from base import np
from surf import *
import fam
BL = [m for m in sys.argv[1:] if m != 'paint'] or len(sys.argv) < 2
if BL: from kit import *
R = random.Random


def sack(l=2.04, w=1.36, h=.47, n=14, st=9, seed=1, sag=0.):
    """25 kg woven sack that lies flat: round long sides, sewn ends. foot at y 0"""
    s = Shape(); r = R(seed); ph = [r.uniform(0, 6.28) for _ in range(6)]; us = [-1, -.97, -.86] + [-.62 + 1.24 * i / (st - 7) for i in range(st - 6)] + [.86, .97, 1] if st > 7 else [-1, -.93, -.62, 0, .62, .93, 1][:st]; rings = []
    for u in us:
        e = max(0, 1 - abs(u) ** 3.2) ** .5; hh = h * (.10 + .90 * e) * (1 + .06 * math.sin(3 * u + ph[0])); ww = w * (1.03 - .07 * e) * (1 + .02 * math.sin(4 * u + ph[1])); q = []
        for j in range(n):
            a = 2 * math.pi * (j + .5) / n; c, d = math.cos(a), math.sin(a); z = ww / 2 * math.copysign(abs(c) ** .62, c); y = hh / 2 * math.copysign(abs(d) ** .8, d); y += .025 * e * math.sin(5 * a + 4 * u + ph[2]) + .02 * e * math.sin(9 * u + 2 * a + ph[3]); y = y + hh / 2 if d > 0 else (y + hh / 2) * .5
            q.append((u * l / 2 * (1 - .012 * math.cos(2 * a)), y - sag * (u * l / 2) ** 2, z + .02 * math.sin(4 * u + ph[4])))
        rings.append(q)
    v = [p for q in rings for p in q]; f = []; uv = []; per = [0]
    for j in range(n): a = rings[len(us) // 2]; per.append(per[-1] + math.dist(a[j], a[(j + 1) % n]))
    for i in range(len(us) - 1):
        for j in range(n): f.append((i * n + j, i * n + (j + 1) % n, (i + 1) * n + (j + 1) % n, (i + 1) * n + j)); x0, x1 = us[i] * l / 2, us[i + 1] * l / 2; uv.append([(x0, per[j]), (x0, per[j + 1]), (x1, per[j + 1]), (x1, per[j])])
    s.add(v, [q[::-1] for q in f], 'sack', True, [q[::-1] for q in uv]); return s


def pallet():
    s = Shape(); r = R(4); W = [.42, .30, .42, .30, .42, .30, .42]; z = -1.67; gap = (3.34 - sum(W)) / 6
    for i, w in enumerate(W):
        y = .4425; m = 'board'; j = r.uniform(-.5, .5)
        if i == 5: s.prism([(-2, -w / 2), (1.12, -w / 2), (1.30, -w / 2 + .10), (1.22, -.02), (1.46, .05), (1.36, w / 2), (-2, w / 2)], .405, .48, m, (0, 0, z + w / 2), RY(j), plane='xz')   # broken board
        else: s.box((r.uniform(-.02, .02), y, z + w / 2), (4, .075, w), m, rot=RY(j))
        z += w + gap
    for x in (-1.79, 0, 1.79):
        s.box((x, .3675, 0), (.42, .075, 3.34), 'board', skip='Y' if 0 else ''); s.box((x, .0375, 0), (.36, .075, 3.34), 'board')
        for q in (-1.46, 0, 1.46): s.box((x, .2025, q), (.40, .255, .42), 'board', skip='yY')
    return s


GUN = [(-1.72, -.24, .05, .05), (-1.66, -.31, .10, .11), (-1.12, -.20, .11, .12), (-.74, -.15, .13, .13), (-.66, -.44, .13, .12), (-.46, -.47, .14, .12), (-.36, -.17, .15, .14), (-.20, -.18, .15, .14), (-.12, -.62, .15, .12), (.12, -.70, .15, .11), (.22, -.17, .15, .13), (.92, -.12, .12, .11), (1.02, -.07, .06, .07), (1.62, -.06, .05, .05), (1.68, -.03, .02, .02)]   # x, both sides, height: stock, grip, magazine, barrel


def wrapped(f, Q, o, k):
    """a long gun in oiled cloth that lies on its side in the straw: only what looks out. k = -1: the other way round"""
    def ring(x, a, b, h): w = b - a; e = min(.08, w * .3); return [(k * x, y, k * z) for z, y in ((a - .02, -.05), (a + e * .3, h * .72), (a + e * 1.3, h), (b - e * 1.3, h), (b - e * .3, h * .72), (b + .02, -.05))]
    R_ = [ring(*g) for g in GUN]; v = [tuple(o + Q @ Vector(p)) for r in R_ for p in r]; n = 6; F, U = [], []
    for i in range(len(R_) - 1):
        for j in range(n - 1): F.append((i * n + j, i * n + j + 1, (i + 1) * n + j + 1, (i + 1) * n + j)); U.append([(R_[q][m][0] * k, -R_[q][m][2] * k - (.04 if m == n - 1 else -.04 if m == 0 else 0)) for q, m in ((i, j), (i, j + 1), (i + 1, j + 1), (i + 1, j))])
    f.add(v, F, 'wrap', True, U)
    for x, a, b, h in ((-1.42, -.27, .11, .125), (-.88, -.17, .125, .135), (.36, -.165, .148, .135), (1.22, -.07, .06, .07)): f.tube([o + Q @ Vector(p) for p in ring(x, a, b, h)], .020, 'cord', 4, caps=False, k=.8)


def crate():
    """transport crate 4.7 x 1.35 x 1.75, opens to +z, hinge at the back (z -.88)"""
    b, l, f = Shape(), Shape(), Shape(); L, W, t = 4.7, 1.75, .09
    for z in (-1, 1):
        for i in range(2): b.box((0, .14 + .265 + i * .54, z * (W / 2 - t / 2)), (L, .525, t), 'crate')
        for x in (-1.6, 1.6): b.box((x, .66, z * (W / 2 + .045)), (.24, 1.10, .09), 'crate')
    for x in (-1, 1):
        for i in range(2): b.box((x * (L / 2 - t / 2 - .02), .14 + .265 + i * .54, 0), (t, .525, W - 2 * t), 'crate', skip='zZ')
        b.box((x * (L / 2 + .03), .30, 0), (.09, .20, W - .1), 'crate'); b.box((x * (L / 2 + .03), 1.00, 0), (.09, .20, W - .1), 'crate')
        b.tube([(x * (L / 2 + .07), .92, -.42), (x * (L / 2 + .13), .80, -.36), (x * (L / 2 + .16), .70, -.12), (x * (L / 2 + .16), .70, .12), (x * (L / 2 + .13), .80, .36), (x * (L / 2 + .07), .92, .42)], .045, 'cord', 6)
        b.box((x * 1.6, .07, 0), (.26, .14, W - .02), 'crate')
        for z in (-1, 1): b.box((x * (L / 2 - .10), .66, z * (W / 2 + .012)), (.24, 1.0, .025), 'band', skip='z' if z > 0 else 'Z'); b.box((x * (L / 2 + .002), .66, z * (W / 2 - .09)), (.025, 1.0, .22), 'band', skip='x' if x > 0 else 'X')
    b.box((0, .17, 0), (L - .2, .06, W - .2), 'crate', skip='xXyzZ')
    for x in (-1.15, 1.15): b.box((x, 1.02, W / 2 + .02), (.22, .30, .035), 'band', skip='z'); b.box((x, 1.02, W / 2 + .06), (.10, .16, .05), 'band', skip='z')
    for i in range(3): l.box((0, 1.265, -W / 2 + .295 + i * .58), (L + .04, .09, .565), 'crate')
    for x in (-1.6, 1.6): l.box((x, 1.345, 0), (.24, .07, W - .06), 'crate', skip='y'); l.box((x * .62, 1.19, 0), (.22, .06, W - .34), 'crate', skip='Y')
    for x in (-1.15, 1.15): l.box((x, 1.205, W / 2 + .035), (.16, .22, .03), 'band'); l.box((x, 1.318, -W / 2 + .30), (.16, .022, .62), 'band', skip='y'); l.box((x, 1.20, -W / 2 - .02), (.16, .24, .03), 'band')
    r = R(3); bump = [[r.uniform(-.07, .07) for _ in range(8)] for _ in range(16)]; f.grid(lambda u, v: ((u - .5) * (L - .19), .66 + bump[int(u * 14)][int(v * 6)] + (.13 if v in (0, 1) or u in (0, 1) else 0), (.5 - v) * (W - .19)), 14, 6, 'straw')
    for i, (z, a, k) in enumerate(((-.44, 2.0, 1), (.12, -1.6, -1), (.60, 1.2, 1))): wrapped(f, RY(a), Vector((.10 * k, .745 + .012 * i, z)), k)
    return b, l, f


def cartons():
    o = {}
    for n, (x, y, z) in {'CartonA': (1.7, 1.35, 1.25), 'CartonB': (2.3, .95, 1.5), 'CartonC': (1.15, 1.6, 1.15)}.items(): s = Shape(); s.box((0, y / 2, 0), (x, y, z), 'carton', skip='y'); s.box((0, y + .006, .012), (x - .02, .012, .02), 'carton', skip='yxX', k=.5); o[n] = s
    return o


def notice():
    """4.4 x 3 board, wall at z 0"""
    s = Shape(); s.sheet([(-2.1, -1.4, .06), (2.1, -1.4, .06), (2.1, 1.4, .06), (-2.1, 1.4, .06)], 'cork')
    for y in (-1.45, 1.45): s.box((0, y, .06), (4.4, .12, .12), 'frame', skip='z')
    for x in (-2.15, 2.15): s.box((x, 0, .06), (.12, 2.78, .12), 'frame', skip='zyY')
    for i, (x, y, w, h, a, lift) in enumerate(PAPER): # papers that stand off a little at the lower corners
        g = [(-w / 2, h / 2, .075), (-w / 2, -h * .2, .08), (-w / 2, -h / 2, .08 + lift), (w / 2, -h / 2, .08 + lift * .4), (w / 2, -h * .2, .08), (w / 2, h / 2, .075)]; p = [Vector((x, y, 0)) + RZ(a) @ Vector(q) for q in g]; u = [(q[0], q[1]) for q in g]
        s.add(p, [(0, 1, 4, 5), (1, 2, 3, 4)], f'paper{i}', False, [[u[0], u[1], u[4], u[5]], [u[1], u[2], u[3], u[4]]], 1.25)
    s.box((1.55, -1.18, .14), (.9, .10, .16), 'frame', skip='z')
    for i in range(3): s.tube([(1.25 + i * .3, -1.20, .20), (1.25 + i * .3, -1.27, .24), (1.25 + i * .3, -1.24, .27)], .012, 'band', 4, k=.7); s.box((1.25 + i * .3, -1.42, .245), (.09, .20, .015), 'band', rot=RZ(6 * i - 5), k=.8)
    return s


PAPER = [(-1.38, .28, 1.15, 1.62, -1.2, .05), (-.12, .52, .98, 1.30, .8, .09), (.98, .62, .92, 1.16, -2.0, .03), (-.10, -.80, 1.05, .72, 1.6, .06), (1.72, .92, .52, .66, 3.0, .02), (-1.45, -.98, .70, .50, -3.5, .03), (1.05, -.55, .62, .80, 2.4, .11)]
UNITS = ('Pallet', 'SackA', 'SackB', 'SackC', 'CrateBox', 'CrateLid', 'CrateFill', 'CartonA', 'CartonB', 'CartonC', 'Notice', 'Spill')


def shape():
    reset(); o = {}; o['Pallet'] = cull(pallet().obj('Pallet'), n=120)
    for i, n in enumerate(('SackA', 'SackB', 'SackC')): o[n] = sack(seed=i + 3, h=(.47, .45, .49)[i], sag=(.0, .0, .05)[i]).obj(n, 60)
    b, l, f = crate(); o['CrateBox'] = b.obj('CrateBox'); cull(o['CrateBox'], n=120); o['CrateLid'] = l.obj('CrateLid'); o['CrateFill'] = f.obj('CrateFill', 50); cull(o['CrateFill'], n=60)
    for n, s in cartons().items(): o[n] = s.obj(n)
    o['Notice'] = notice().obj('Notice')
    s = Shape(); r = R(9); s.grid(lambda u, v: (lambda a, q: (q * 1.25 * math.cos(a) * (1 + .22 * math.sin(3 * a + 1)), .34 * max(0, 1 - q) ** 1.15 + (.0 if q >= .99 else .012), q * .95 * math.sin(a) * (1 + .18 * math.sin(2 * a))))(-u * 2 * math.pi, 1 - v * .999), 14, 4, 'salt', k=.8); o['Spill'] = s.obj('Spill', 70)
    print({n: tris(q) for n, q in o.items()}); pack([o[n] for n in UNITS], 1024, 3, weights={'Notice': 1.25, 'CrateFill': .9}); save('goods')


def bake():
    O = load('goods'); buffers('goods', [[O[n]] for n in UNITS[:4]] + [[O['CrateBox'], O['CrateFill']]] + [[O[n]] for n in UNITS[5:]], ground=True)


def paint():
    T = Set('goods')
    T.paint({'board': lambda c: wood(c, 'raw_plank_wall', sat=.34, keep=1, vary=.34, wear=.45, grime=.7, salt=.45, foot=.25).clouds(.1, 1, 3), 'crate': lambda c: wood(c, 'wood_planks', (150, 128, 98), sat=.75, keep=.95, vary=.22, wear=.5, grime=.65, salt=.55, foot=.35, seed=3), 'frame': lambda c: wood(c, 'wood_planks', (92, 74, 56), keep=.9, wear=.6, salt=.15, grime=.6),
             'sack': lambda c: sacking(c), 'cord': lambda c: cloth(c, (128, 112, 84), ACG('Rope001'), .5, .8, h=.02, fold=0), 'band': lambda c: steel(c, (78, 80, 80), rust=.75, bare=.4, dust=.3), 'straw': straw, 'wrap': lambda c: cloth(c, (84, 80, 66), PH('hessian_380'), 1.4, .55, rough=.8, fold=.05, stain=.7, grime=.7, dust=.05, h=.004),
             'carton': carton, 'cork': cork, 'salt': raw_salt, **{f'paper{i}': (lambda c: flat(c, (206, 200, 184), .85, .15, 0)) for i in range(7)}})
    white = lambda *a, **k: text(*a, **k)
    for n in ('SackA', 'SackB', 'SackC'): # print of the salt works: two blue bands, faded and rubbed. Nobody's brand
        a = [T.objs.index(n)]; y = float(T.P[T.obj == a[0]][:, 1].max()); blue = (58, 84, 112); k = {'SackA': .42, 'SackB': .50, 'SackC': .47}[n]
        T.stamp(white([('COARSE SALT', 1.)], 120, 'sans', track=4), (0, y, -.20), (1, 0, 0), (0, 0, -1), 1.42, None, 1, blue, .85, only=n, worn=k, seed=a[0]); T.stamp(white(['25 KG   KEEP DRY'], 90, 'sans'), (0, y, .10), (1, 0, 0), (0, 0, -1), 1.05, None, 1, blue, .85, only=n, worn=k, seed=a[0] + 2)
        i = np.nonzero(T.obj == a[0])[0]; P = T.P[i]; m = np.zeros(len(i), np.float32)
        for x in (-.86, .86): m = np.maximum(m, step(-np.abs(P[:, 0] - x), -.055, -.045)); m = np.maximum(m, step(-np.abs(P[:, 0] - x * .92 ), -.022, -.014) if 0 else m)
        T.C[i] += (lin(blue) - T.C[i]) * (m * .7 * step(fl.fbm(P, 3.1, 5, .6, 4), k - .06, k + .1))[:, None]
        for x in (-.955, .955): T.groove([(x, 0, -.7), (x, .25, 0), (x, 0, .7)], .012, .004, .25, only=n)
    T.stamp(white([('CRANE PARTS', 1.)], 130, 'sans', stencil=True, track=10), (0, .93, .9), (1, 0, 0), (0, 1, 0), 2.35, None, .2, (34, 32, 30), .8, .82, only='CrateBox', worn=.44); T.stamp(white([('OF 12', 1.)], 130, 'sans', stencil=True, track=10), (.30, .42, .9), (1, 0, 0), (0, 1, 0), .92, None, .2, (34, 32, 30), .8, .82, only='CrateBox', worn=.40)
    T.stamp(arrows(), (-.72, 1.32, .52), (1, 0, 0), (0, 0, -1), .62, None, .12, (34, 32, 30), .75, .82, only='CrateLid', worn=.46)
    nails = [(x + dx, 1.345 + .04, z + dz) for x in (-1.6, 1.6) for z in (-.58, 0, .58) for dx in (-.06, .06) for dz in (-.14, .14)]; T.bumps(nails, .022, .008, .5, (58, 50, 44), 'CrateLid', .5, .8); T.bumps([(x + dx, y, z * .97) for x in (-1.6, 1.6) for dx in (-.06, .06) for y in (.28, .52, .80, 1.06) for z in (-1, 1)], .022, .008, .5, (58, 50, 44), 'CrateBox', .5, .8)
    T.bumps([(x + dx, .48, z) for x in (-1.79, 0, 1.79) for z in (-1.46, -.98, -.50, .0, .50, .98, 1.46) for dx in (-.08, .08)], .024, .006, .5, (52, 46, 42), 'Pallet', .5, 1)
    for n, (x, y, z, big, small) in {'CartonA': (1.7, 1.35, 1.25, 'GLOVES', '200 PAIRS'), 'CartonB': (2.3, .95, 1.5, 'BULBS 230V', 'FRAGILE'), 'CartonC': (1.15, 1.6, 1.15, 'TWINE', '12 ROLLS')}.items():
        tape(T, n, x, y, z)
        for sg in (1, -1): T.stamp(white([(big, 1.), (small, .55)], 110, 'sans'), (0, y * .56, sg * z / 2), (sg, 0, 0), (0, 1, 0), x * .52, None, .1, (52, 40, 32), .85, .85, only=n, worn=.36, seed=sg + 2)
    for i, (x, y, w, h, a, l) in enumerate(PAPER):
        q = np.radians(a); T.stamp(sheets()[i], (x, y, .09), (np.cos(q), np.sin(q), 0), (-np.sin(q), np.cos(q), 0), w, h, .2, None, 1, .82, only='Notice', face=.2, surf=f'paper{i}')
    T.bumps([(x + dx, y + h / 2 - .06, .08) for (x, y, w, h, a, l) in PAPER for dx in (0,)], .032, .03, .5, (150, 40, 30), 'Notice', .35)
    T.save('DK_Goods', rsize=512); numbers(T)


NUM = (-.44, .42, .42, 28)   # the number of a crate: place on its front, size in studs, pixels


def places(ok, n=12, w=NUM[3]):
    """free corners of the picture for the twelve numbers"""
    ok = ok.copy(); o = []
    for _ in range(n): I = np.pad(ok.astype(np.int64).cumsum(0).cumsum(1), ((1, 0), (1, 0))); y, x = np.nonzero(I[w:, w:] - I[:-w, w:] - I[w:, :-w] + I[:-w, :-w] == 0); o.append((int(x[0]), int(y[0]))); ok[y[0]:y[0] + w, x[0]:x[0] + w] = True
    return o


def numbers(T):
    """a pale painted field with the number of the crate, 1 to 12. Round it lies the wood of exactly that place, so nobody sees the border"""
    x0, y0, q, w = NUM; C, N, R = (Image.open(f'{TEX}/DK_Goods_{k}.png') for k in 'CNR'); a = np.asarray(C.convert('RGB'), np.float32); i = np.nonzero((T.obj == T.objs.index('CrateBox')) & (T.N[:, 2] > .8) & (np.abs(T.P[:, 0] - x0) < .5) & (T.P[:, 1] < .70) & (T.P[:, 2] > .86))[0]; tree = cKDTree(T.P[i][:, :2]); px = a[T.ok][i]; S = 8; k = w * S; g = (np.arange(k) + .5) / k; xx, yy = np.meshgrid(x0 + (g - .5) * q, y0 + (.5 - g) * q); wood_ = px[tree.query(np.stack([xx, yy], -1).reshape(-1, 2))[1]].reshape(k, k, 3)
    for n, (fx, fy) in enumerate(places(T.ok), 1):
        z = np.stack([xx * 9 + n * 7, yy * 9, xx * 0], -1).reshape(-1, 3).astype(np.float32); f = fl.fbm(z, 1., 5, .6, n).reshape(k, k); brush = fl.fbm(z * np.float32((.5, 4, 1)), 1., 4, .6, n + 20).reshape(k, k); e = np.maximum(np.abs(xx - x0), np.abs(yy - y0)) / (q / 2); m = step(-e + .16 * (f - .5) + .12 * (brush - .5), -.80, -.74) * (1 - .55 * step(brush, .60, .72)); im = Image.new('L', (k, k), 0); d = ImageDraw.Draw(im); t = ImageFont.truetype(FONT['sans'], int(k * (.74 if n < 10 else .56))); b = d.textbbox((0, 0), str(n), font=t); d.text(((k - b[0] - b[2]) / 2, (k - b[1] - b[3]) / 2), str(n), fill=255, font=t); ink = np.asarray(im, np.float32) / 255 * (1 - .7 * step(f, .60, .70)); c = wood_ + (np.float32((206, 199, 178)) * (.86 + .22 * brush)[..., None] - wood_) * m[..., None]; c = c + (np.float32((38, 35, 32)) - c) * (ink * m)[..., None]
        C.paste(Image.fromarray(np.clip(c, 0, 255).astype(np.uint8)).resize((w, w), Image.LANCZOS), (fx, fy)); N.paste((128, 128, 255), (fx, fy, fx + w, fy + w)); u = R.size[0] / 1024; R.paste(int(.72 * 255), (int(fx * u), int(fy * u), int((fx + w) * u), int((fy + w) * u)))
    for k_, im in (('C', C), ('N', N), ('R', R)): base.save_png(im, f'{TEX}/DK_Goods_{k_}.png')
    print('numbers at', places(T.ok))


def sacking(c):
    s = Coat(c, (196, 194, 184), .62); w = c.loc(pic(PH('hessian_230')), .9, 0, False); g = (w @ LUM) / float(pic(PH('hessian_230')).mean() @ LUM); s.mul((.80 + .20 * g)[:, None]); s.H += .004 * g
    f = c.fbm((1.3, 1.0, 1.7), 4, 9, .55); r = np.abs(f - .5) * 2; s.H += .035 * r; s.mul((.80 + .28 * step(r, 0, .5))[:, None]); s.over(step(c.fbm(.8, 5, 12, .6), .56, .8) * .35, (150, 132, 104)); return s.grime(.55, (72, 62, 50), streak=0).dust(.35, corners=.2).shade(.62)


def straw(c):
    p = pic(ACG('ThatchedRoof001A')); a = c.tri(p, 1.5, 1); q = np.stack([c.P[:, 0] * .55 + c.P[:, 2] * .8, c.P[:, 1], c.P[:, 2] * .6 - c.P[:, 0] * .8], 1); n = fl.fbm(q * np.float32([1.2, 1, 22]), 1., 4, .6, 3); n2 = fl.fbm(q[:, ::-1] * np.float32([1.4, 1, 19]), 1., 4, .6, 8); s = Coat(c, (176, 150, 96), .9); s.mul((.45 + .9 * step(np.maximum(n, n2), .42, .68))[:, None] * (.6 + .4 * a / p.mean())); s.H += .04 * np.maximum(n, n2); return s.grime(.5).shade(.75)


def carton(c):
    s = Coat(c, (156, 124, 86), .86).photo(pic(ACG('Cardboard004')), 3, .8, colour=False).clouds(.10, .9); r = np.sin(c.L[:, 0] * 2 * np.pi / .055 / 2); s.mul((1 + .03 * r)[:, None]); m = c.edge * c.fbm(4, 3, 2); s.over(np.clip(m, 0, 1) * .5, (186, 160, 122)); s.over(step(c.fbm(.9, 5, 5, .6), .58, .8) * .35, (110, 84, 58)); return s.grime(.5).foot(.3, .5).dust(.6).shade(.5)


def cork(c):
    s = Coat(c, (142, 108, 74), .92); a, _, r = fl.worley(c.P, 13, 3); s.mul((.78 + .4 * r)[:, None]); s.H += .006 * a; s.clouds(.14, .8); m = step(-fl.worley(c.P, 3.1, 9)[0], -.05, -.03); s.over(m, (52, 36, 24)); return s.grime(.7).shade(.6)


def tape(T, n, x, y, z):
    i = np.nonzero(T.obj == T.objs.index(n))[0]; P, N = T.P[i], T.N[i]; m = step(-np.abs(P[:, 2]), -.13, -.115) * ((N[:, 1] > .5) | ((np.abs(N[:, 0]) > .5) & (P[:, 1] > y - .34 - .05 * np.sin(P[:, 2] * 50)))); T.C[i] += (lin((132, 98, 58)) - T.C[i]) * (m * .8)[:, None]; T.R[i] += (.32 - T.R[i]) * m * .8; T.groove([(-x / 2, y, 0), (x / 2, y, 0)], .02, .01, .6, only=n)


def arrows():
    from PIL import Image, ImageDraw; im = Image.new('L', (300, 220)); d = ImageDraw.Draw(im)
    for x in (30, 170): d.polygon([(x, 90), (x + 50, 12), (x + 100, 90), (x + 66, 90), (x + 66, 170), (x + 34, 170), (x + 34, 90)], fill=255)
    d.rectangle([14, 188, 286, 204], fill=255); return im


_S = []


def sheets():
    """papers on the board: month with every Friday crossed out in red, tide table, shift list, map of the quay, two notes"""
    if _S: return _S
    from PIL import Image, ImageDraw, ImageFont; import paint; f = lambda s, k='sans': ImageFont.truetype(paint.FONT[k], s); r = R(5); ink, red = (44, 44, 52), (176, 34, 28)
    def new(w, h, col=(214, 208, 192)): im = Image.new('RGBA', (w, h), col + (255,)); return im, ImageDraw.Draw(im)
    def scrawl(d, x, y, w, h=16, col=ink, t=3):
        p = [(x, y)]; q = x
        while q < x + w: q += r.uniform(3, 9); p.append((q, y + r.uniform(-h, h * .5) * (.4 + .6 * (r.random() > .6))))
        d.line(p, fill=col, width=t, joint='curve')
    im, d = new(460, 650); d.rectangle([0, 0, 460, 96], fill=(60, 78, 92))
    for i, t in enumerate('MTWTFSS'): d.text((36 + i * 58, 112), t, ink, font=f(34))
    k = 1
    for w in range(5):
        for q in range(7):
            if (w == 0 and q < 2) or k > 30: continue
            x, y = 30 + q * 58, 170 + w * 90; d.rectangle([x - 6, y - 8, x + 50, y + 76], outline=(150, 146, 138), width=2); d.text((x, y), str(k), ink, font=f(30, 'reg')); k += 1
            if q == 4 and w < 4: d.line([(x - 2, y - 2), (x + 46, y + 70)], fill=red, width=8); d.line([(x + 44, y), (x + 2, y + 68)], fill=red, width=8)
            if q == 4 and w == 4: d.ellipse([x - 12, y - 14, x + 56, y + 80], outline=red, width=8)
    _S.append(im)
    im, d = new(400, 530, (198, 210, 206)); d.text((24, 18), 'TIDES', ink, font=f(54)); d.line([(20, 84), (380, 84)], fill=ink, width=4); h = 3.2
    for i in range(12): a, b = h % 24, (h + 6.2) % 24; d.text((24, 100 + i * 34), f'{i + 1:2d}   {int(a):02d}:{int(a % 1 * 60):02d}   {int(b):02d}:{int(b % 1 * 60):02d}', ink, font=f(27, 'mono')); h += .82
    _S.append(im)
    im, d = new(370, 466); d.text((22, 16), 'NIGHT SHIFT', ink, font=f(40))
    for i in range(8): y = 92 + i * 44; d.line([(18, y + 20), (352, y + 20)], fill=(150, 146, 138), width=2); scrawl(d, 26, y + 6, r.uniform(90, 150)); (d.line([(300, y - 6), (312, y + 10), (336, y - 18)], fill=(40, 60, 110), width=5) if i not in (2, 5) else None)
    _S.append(im)
    im, d = new(420, 288, (196, 200, 196)); d.rectangle([20, 24, 250, 170], outline=ink, width=5); d.rectangle([48, 50, 110, 78], outline=ink, width=3); d.rectangle([48, 96, 110, 124], outline=ink, width=3); d.line([(0, 220), (420, 206)], fill=(60, 90, 110), width=7); d.ellipse([288, 150, 324, 186], outline=ink, width=5); d.line([(306, 168), (374, 96)], fill=ink, width=6); d.line([(140, 60), (236, 60), (236, 140)], fill=red, width=5); scrawl(d, 290, 40, 100); scrawl(d, 60, 254, 180)
    _S.append(im)
    im, d = new(210, 266, (188, 178, 160)); d.rectangle([14, 14, 196, 214], fill=(74, 80, 84)); d.rectangle([14, 130, 196, 214], fill=(52, 58, 60)); d.polygon([(40, 150), (170, 150), (156, 176), (56, 176)], fill=(150, 146, 138)); d.rectangle([92, 112, 128, 150], fill=(170, 166, 156)); d.line([(110, 112), (110, 60)], fill=(30, 30, 30), width=4)   # photo of a boat
    _S.append(im)
    im, d = new(280, 200, (206, 190, 120)); scrawl(d, 26, 50, 200); scrawl(d, 26, 92, 220); scrawl(d, 26, 134, 120); _S.append(im)
    im, d = new(250, 322, (214, 206, 190)); d.text((20, 16), 'KEEP GATE\nCLOSED\nAFTER 22:00', ink, font=f(32), spacing=10); d.line([(20, 160), (228, 160)], fill=red, width=7); scrawl(d, 40, 240, 150, 22, (40, 60, 110), 5); _S.append(im); return _S


def write_():
    O = load('goods'); S = {'set': 'DK_Goods'}; ONLY = [n for a in sys.argv if a.startswith('only=') for n in a[5:].split(',')]; want = lambda n: not ONLY or n in ONLY; W = lambda n, *a, **k: write(n, *a, **k) if want(n) else None; r = R(2); free = places(np.load(f'{base.WORK}/goods.npz')['ok'])
    def no(n): # field with the number, stands just before the front of a crate
        x, y, q, w = NUM; o = Shape(); o.sheet([(x - q / 2, y - q / 2, .882), (x + q / 2, y - q / 2, .882), (x + q / 2, y + q / 2, .882), (x - q / 2, y + q / 2, .882)], 'number', [(0, 0), (1, 0), (1, 1), (0, 1)], look=(0, 0, 1)); o = o.obj(f'No{n}', wn=False); u = np.empty(8, np.float32); o.data.uv_layers['L'].data.foreach_get('uv', u); u = u.reshape(-1, 2); fx, fy = free[n - 1]; o.data.uv_layers['UVMap'].data.foreach_set('uv', np.stack([(fx + 1 + u[:, 0] * (w - 2)) / 1024, 1 - (fy + 1 + (1 - u[:, 1]) * (w - 2)) / 1024], 1).astype(np.float32).ravel()); return o
    No = {n: no(n) for n in range(1, 13)}
    def only(o, surfs, n): # the part of an object that has these surfaces
        c = dup(o, n); k = np.empty(len(c.data.polygons), np.int32); c.data.attributes['surf'].data.foreach_get('value', k); return drop(c, ~np.isin(k, [MATS.index(m) for m in surfs]))
    straw_, guns_ = only(O['CrateFill'], ['straw'], 'StrawO'), only(O['CrateFill'], ['wrap', 'cord'], 'GunsO')
    W('Pallet', {'Pallet': (O['Pallet'], S)}, 'boards run along x', [BOX(0, .24, 0, 4, .48, 3.34)], tags=['wood'], kind='wood')
    stack = lambda y=0: [(O['Pallet'], r.uniform(-.06, .06), y + i * .4535, r.uniform(-.05, .05), (180 if i % 2 else 0) + r.uniform(-2.5, 2.5)) for i in range(7)]; p = together(None, stack(), 'PS'); cull(p, n=90, res=800) if want('PalletStack') else None; W('PalletStack', {'Pallets': (p, S)}, 'seven pallets, 3.2 high: cover for a crouching man', [BOX(0, 1.6, 0, 4.05, 3.2, 3.4)], tags=['cover', 'wood'], kind='wood')
    for n in 'ABC': W('SaltSack' + n, {'Sack': (O['Sack' + n], S)}, 'lies flat, 25 kg. A, B, C = three different ones, put them down at random turns', [BOX(0, .23, 0, 1.95, .44, 1.3)], tags=['breakable'], kind='salt')
    def slims(ratio): # the same sacks with fewer triangles, for the big stacks
        o = []
        for i, n in enumerate(('SackA', 'SackB', 'SackC')): q = sack(seed=i + 3, h=(.47, .45, .49)[i], sag=0, n=14, st=9).obj(n + 'l', 60); adopt(q, O[n]); d = q.modifiers.new('d', 'DECIMATE'); d.ratio = ratio; d.use_collapse_triangulate = True; apply(q); o.append(q)
        return o
    def sacks(low, y, layers): # five in a layer, turned round in every second one
        o = []
        for l in range(layers):
            f = 1 if l % 2 else -1
            for x, z, a in ((-1.01, 1.0 * f, 0), (1.01, 1.0 * f, 0), (-1.34, -.67 * f, 90), (0, -.67 * f, 90), (1.34, -.67 * f, 90)): o.append((low[r.randrange(3)], x + r.uniform(-.05, .05), y + .475 + l * .449, z + r.uniform(-.05, .05), a + (180 if r.random() > .5 else 0) + r.uniform(-3, 3)))
        return o
    low, tiny = slims(.32), slims(.145); a = together(None, [(O['Pallet'], 0, 0, 0, 0)], 'PA'); b = together(None, sacks(low, 0, 6), 'SK'); want('SaltPallet') and (cull(b, [a], n=120, res=850), cull(a, [b], n=90, res=800)); W('SaltPallet', {'Sacks': (b, S), 'Pallet': (a, S)}, 'pallet with 30 sacks, 3.2 high: cover for a crouching man', [BOX(0, 1.72, 0, 4.1, 2.96, 3.45), BOX(0, .24, 0, 4, .48, 3.34)], tags=['cover'], kind='salt')
    a = together(None, [(O['Pallet'], 0, 0, 0, 0), (O['Pallet'], .06, 3.19, -.04, 181.5)], 'PA2'); b = together(None, sacks(tiny, 0, 6) + sacks(tiny, 3.19, 6), 'SK2'); want('SaltTower') and (cull(b, [a], n=130, res=950), cull(a, [b], n=90, res=800)); W('SaltTower', {'Sacks': (b, S), 'Pallets': (a, S)}, 'two loaded pallets on each other, 6.4 high', [BOX(0, 3.2, 0, 4.1, 6.4, 3.45)], tags=['cover'], kind='salt')
    fall = [(low[i % 3], x, y, z, RY(a) @ RZ(t) @ RX(u)) for i, (x, y, z, a, t, u) in enumerate(((-.62, 0, .52, 8, 0, 0), (.80, 0, .42, -14, 0, 0), (-.70, 0, -.55, 174, 0, 0), (.62, 0, -.62, 24, 0, 0), (-.20, .43, .30, 78, 2, 3), (.55, .42, -.25, -8, -3, 2), (-.55, .44, -.50, 40, 3, -3), (.10, .84, .05, 12, 4, 3), (-.12, 1.24, -.05, 66, -4, 2), (.02, 1.62, .05, -20, 3, 4), (1.18, .20, .85, 62, -24, 10)))]; b = together(None, fall, 'SH'); want('SackHeap') and cull(b, n=110, res=800); W('SackHeap', {'Sacks': (b, S)}, 'eleven sacks thrown on a heap', [BOX(0, .65, 0, 3.2, 1.3, 2.3), BOX(0, 1.65, 0, 1.9, .8, 1.5)], tags=['cover'], kind='salt')
    W('SaltSpill', {'Salt': (O['Spill'], S), 'Sack': (moved(O['SackC'], 'sp', -.55, .0, -.1, RY(24) @ RZ(-4)), S)}, 'torn sack with the salt that ran out', [BOX(-.55, .22, -.1, 1.9, .42, 1.3, 24)], kind='salt')
    H = [{'mesh': 'Lid', 'at': [0, 1.22, -.89], 'axis': [1, 0, 0], 'open': -104}]; C = [BOX(0, .69, 0, 4.7, 1.38, 1.85)]; core = Shape(); core.box((0, .69, 0), (4.50, 1.09, 1.58), 'band'); core = core.obj('Core')   # core: what is inside of a shut crate, nobody can see it
    W('GunCrate', {'Box': (O['CrateBox'], S), 'Lid': (O['CrateLid'], S), 'Straw': (straw_, S), 'Guns': (guns_, S), 'Number': (dup(No[3], 'n3'), S)}, 'closed as it stands. Open: turn Lid at its hinge. Guns = three long things in cloth on the Straw. Opens to +z. Other numbers: CrateNumbers', C, H, tags=['wood'], kind='wood', poses={'closed': {'Lid': 0}, 'open': {'Lid': 1}}, spots={'inside': [0, .85, 0]})
    W('CrateNumbers', {f'No{n}': (No[n], S) for n in range(1, 13)}, 'twelve painted numbers. Each lies where it belongs on a GunCrate (same pivot): take the mesh of one number', kind='wood', pivot='the pivot of the GunCrate')
    nails = Shape()
    for x, z in [(-2.25 + i * .75, sg * .80) for i in range(7) for sg in (-1, 1)] + [(sg * 2.28, z) for z in (-.4, 0, .4) for sg in (-1, 1)]: nails.cyl((x, 1.316, z), .034, .014, 'new', 'y', 5, caps='b')
    up = lambda o, n: moved(o, n, 0, .48, 0); W('NailCrate', {'Pallet': (dup(O['Pallet'], 'pA'), S), 'Box': (join([up(O['CrateBox'], 'b9'), up(No[9], 'n9')], 'Box9'), S), 'Lid': (up(O['CrateLid'], 'l9'), S), 'Nails': (up(nails.obj('Nails'), 'nn'), {'color': [198, 200, 202], 'material': 'Metal', 'rough': .25}), 'Straw': (up(straw_, 's9'), S), 'Guns': (up(guns_, 'g9'), S)}, 'crate 9 on a pallet: new bright nails in the old lid. Lid opens (Nails go with it). Take Guns away when real rifles lie on the Straw', [BOX(0, .24, 0, 4, .48, 3.34), BOX(0, 1.17, 0, 4.7, 1.38, 1.85)], [{'mesh': 'Lid', 'at': [0, 1.70, -.89], 'axis': [1, 0, 0], 'open': -104, 'with': ['Nails']}, {'mesh': 'Nails', 'at': [0, 1.70, -.89], 'axis': [1, 0, 0], 'open': -104}], tags=['cover', 'wood'], kind='wood', poses={'closed': {}, 'open': {'Lid': 1, 'Nails': 1}}, spots={'inside': [0, 1.33, 0]})
    shut = lambda x, y, z, a, n: [(O['CrateBox'], x, y, z, a), (O['CrateLid'], x, y, z, a), (No[n], x, y, z, a)]; four = ((.02, .48, .96, 0), (-.03, .48, -.96, 180.6), (.05, 1.86, .97, .8), (-.02, 1.86, -.94, 179.2))
    for nm, nr, t in (('GunStack', (1, 2, 3, 4), 'gun crates 1 to 4 on a pallet, 3.24 high'), ('GunStackB', (6, 5, 8, 7), 'gun crates 5 to 8'), ('GunStackC', (11, 10, 12), 'gun crates 10, 11 and 12. On top at the back one place is empty: there stood crate 9')):
        b = together(None, [(O['Pallet'], 0, 0, 0, 0)] + [q for c, n in zip(four, nr) for q in shut(*c, n)], nm + '_'); cull(b, [moved(core, f'c{i}', x, y, z, RY(a)) for i, (x, y, z, a) in enumerate(four[:len(nr)])], n=120, res=900); W(nm, {'Crates': (b, S)}, t, [BOX(0, 1.62, 0, 5.1, 3.24, 3.9)] if len(nr) == 4 else [BOX(0, .93, 0, 5.1, 1.86, 3.9), BOX(.05, 2.55, .97, 5.1, 1.38, 1.9)], tags=['cover', 'wood'], kind='wood')
    cs = [O['CartonA'], O['CartonB'], O['CartonC']]; q = together(None, [(cs[1], x, 0, z, 90 + a) for x, z, a in ((-1.45, .02, 2), (.02, -.05, -3), (1.47, .03, 1))] + [(cs[0], x, .955, z, 90 + a) for x, z, a in ((-1.42, .14, -4), (-.02, -.12, 3), (1.40, .08, -2))] + [(cs[1], x, 2.31, z, 90 + a) for x, z, a in ((-1.44, -.04, 182), (.05, .05, 4), (1.43, -.02, -3))], 'CW'); cull(q, n=100); W('CartonWall', {'Cartons': (q, S)}, 'nine cartons, 3.26 high', [BOX(0, 1.6, 0, 4.4, 3.2, 2.2)], tags=['cardboard', 'cover'], kind='cardboard')
    b = together(None, stack() + [(O['Pallet'], 0, 3.18, 0, 1)] + [(cs[i], x, y, z, a) for i, x, y, z, a in ((0, -1.0, 3.66, .85, 3), (0, .95, 3.66, .9, -4), (1, -.75, 3.66, -.82, 178), (2, 1.05, 3.66, -.75, 9), (1, -.8, 5.01, .75, -5), (2, 1.2, 5.01, .8, 12) if 0 else (0, -.9, 4.61, -.8, 5), (0, 1.0, 5.01, .85, 2))], 'HS'); want('HoistStack') and cull(b, n=110, res=850); W('HoistStack', {'Stack': (b, S)}, 'seven pallets, on top of them one with cartons, 6 high', [BOX(0, 1.6, 0, 4.1, 3.2, 3.5), BOX(0, 4.6, 0, 3.9, 2.8, 3.5)], tags=['cover', 'wood'], kind='wood')
    cs = [O['CartonA'], O['CartonB'], O['CartonC']]; q = together(None, [(cs[0], -1.0, 0, .1, 4), (cs[1], 1.05, 0, -.1, -7), (cs[2], -1.05, 1.35, .05, 12), (cs[0], .95, .95, -.05, 3)], 'Ca'); cull(q, n=80); W('Cartons', {'Cartons': (q, S)}, '', [BOX(-1, 1.45, 0, 1.7, 2.9, 1.3), BOX(1.05, 1.1, -.1, 2.3, 2.2, 1.5)], tags=['cardboard'], kind='cardboard')
    for n in 'ABC': W('Carton' + n, {'Carton': (O['Carton' + n], S)}, '', [BOX(0, {'A': .675, 'B': .475, 'C': .8}[n], 0, *{'A': (1.7, 1.35, 1.25), 'B': (2.3, .95, 1.5), 'C': (1.15, 1.6, 1.15)}[n])], tags=['cardboard', 'breakable'], kind='cardboard')
    W('NoticeBoard', {'Board': (O['Notice'], S)}, 'month with all Fridays crossed out in red, tide table, night shift, plan of the quay, keys on hooks', [BOX(0, 0, .1, 4.4, 3, .2)], pivot='middle of the back, wall at z 0', kind='wood')


if __name__ == '__main__': fam.run(shape if BL else None, bake if BL else None, paint, write_ if BL else None)
