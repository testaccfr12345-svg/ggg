"""square.py: the sunny square of a town that pays every Friday: nothing is new, everything is mended by hand."""
import sys
import leaves, mats, ph
from atlas import *
from book import Book, Part
from draw import *
from geo import *
from hide import seam_layer, beam
from items import scuffs, r4_
from mats import T, add, like, surf, grooves, folds, weave, worn, ribs, bands

LEAF = {}


# ================================================================ helpers
def cards(s, f, pts, size, seed=1, up=.35, center=(0, 0, 0), two=True):
    """leaf pictures round a crown: every card looks outwards, light comes as on a ball. pts = [(place, field)]"""
    r = random.Random(seed); c0 = np.asarray(center, float)
    for p, n in pts:
        p = np.asarray(p, float); o = unit(p - c0); n_ = unit(o + np.array([r.uniform(-.5, .5), r.uniform(-.1, .5), r.uniform(-.5, .5)])); u = unit(np.array([0, 1., 0]) * up + o * .5 + np.array([r.uniform(-.8, .8), r.uniform(-.2, .8), r.uniform(-.8, .8)])); x = unit(np.cross(u, n_)); u = np.cross(n_, x); k = size * r.uniform(.85, 1.15); q = [p - x * k / 2 - u * k * .35, p + x * k / 2 - u * k * .35, p + x * k / 2 + u * k * .65, p - x * k / 2 + u * k * .65]; m = s.atlas.c[f[n]]['mat']; i0 = s._pts(q, (0, 0, 0), None); nr = [tuple(unit(unit(v - c0) * .8 + np.array([0, .45, 0]))) for v in q]; uv = [(0, 0), (1, 0), (1, 1), (0, 1)]
        s.face([i0, i0 + 1, i0 + 2, i0 + 3], uv, f[n], m, nr=nr)
        if two: i1 = s._pts(q, (0, 0, 0), None); s.face([i1 + 3, i1 + 2, i1 + 1, i1], uv[::-1], f[n], m, nr=nr[::-1])
    return s


def blob(s, at, r_, chart, seed, n=9, m=6, squash=.9):
    """dark leafy inside of a crown, every facet shows another window of the leaf picture"""
    r = np.random.RandomState(seed); mt = s.atlas.c[chart]['mat']; V = {}; a = np.asarray(at, float)
    for j in range(m + 1):
        for i in range(n):
            t, w = pi * j / m, 2 * pi * i / n; k = r_ * r.uniform(.84, 1.12); V[(i, j)] = a + np.array([k * sin(t) * cos(w), -k * cos(t) * squash, -k * sin(t) * sin(w)])
    for j in range(m):
        for i in range(n):
            q = [V[(i, j)], V[((i + 1) % n, j)], V[((i + 1) % n, j + 1)], V[(i, j + 1)]]
            if j == 0: q[1] = q[0] = V[(0, 0)]
            if j == m - 1: q[2] = q[3] = V[(0, m)]
            u0, v0, z = r.uniform(.02, .58), r.uniform(.02, .58), .40; uv = [(u0, v0), (u0 + z, v0), (u0 + z, v0 + z), (u0, v0 + z)]; i0 = s._pts(q, (0, 0, 0), None); ids = [i0, i0 + 1, i0 + 2, i0 + 3]
            if j == 0: ids, uv = ids[1:], uv[1:]
            elif j == m - 1: ids, uv = ids[:3], uv[:3]
            s.face(ids, uv, chart, mt, nr=[tuple(unit(np.asarray(s.v[k]) - a + np.array([0, .2, 0]))) for k in ids])
    return s


def spin(s, at, prof, rfun, angs, mat, sym=1, dens=1.0, share=None, R0=1.0):
    """like lathe, but the outline seen from above is rfun(angle). prof = [(offset from the outline, height)], offset <= -900: the middle"""
    if share: s.share(share)
    n = len(angs); rf = np.array([rfun(a) for a in angs]); rows = []
    for d, h in prof: rows.append(s._pts([((max(0, r + d) if d > -900 else 0) * cos(a), h, -(max(0, r + d) if d > -900 else 0) * sin(a)) for a, r in zip(angs, rf)], at, None))
    arc = np.concatenate([[0], np.cumsum([math.hypot(rf[i] * cos(angs[i]) - rf[(i + 1) % n] * cos(angs[(i + 1) % n]), rf[i] * sin(angs[i]) - rf[(i + 1) % n] * sin(angs[(i + 1) % n])) for i in range(n)])]); per = n // sym; W = arc[per]; groups, cur = [], [0]
    for i in range(1, len(prof) - 1):
        d1, d2 = np.subtract(prof[i], prof[i - 1]), np.subtract(prof[i + 1], prof[i]); cur.append(i)
        if max(abs(d1[0]), abs(d2[0])) > 900 or unit(d1) @ unit(d2) < .82: groups.append(cur); cur = [i]
    groups.append(cur + [len(prof) - 1])
    for g in groups:
        ln = [0]
        for a, b in zip(g, g[1:]): da = float(rf.mean()) if prof[b][0] < -900 else abs(prof[b][0] - prof[a][0]); ln.append(ln[-1] + math.hypot(da, prof[b][1] - prof[a][1]))
        ch = s.chart(max(ln[-1], 1e-3), W, mat, dens)
        for j, (a, b) in enumerate(zip(g, g[1:])):
            for i in range(n):
                k = (i + 1) % n; q = i % per; w0, w1 = arc[q], arc[q + 1]; ids = [rows[a] + i, rows[a] + k, rows[b] + k, rows[b] + i]; uv = [(ln[j], w0), (ln[j], w1), (ln[j + 1], w1), (ln[j + 1], w0)]
                if prof[b][0] < -900: ids, uv = ids[:3], [uv[0], uv[1], (ln[j + 1], (w0 + w1) / 2)]
                s.face(ids, uv, ch, mat)
    s._share = None; return s


# ================================================================ stone, iron, trees
A = Atlas('SQ_Plaza', 1024, seed=91, rsize=512)


def lime(line=1.55, k=.8, col=(168, 164, 150)):
    """old water line and lime below it"""
    def fn(g, B, R, H, M): y = g.p[:, 1] + (g.noise(.9, 5, 21) - .5) * .5; q = (1 - step(y, line - .08, line + .06)) * k * (.5 + .7 * g.noise(2.4, 5, 22)); e = np.exp(-((y - line) / .06) ** 2) * .7; return mix(mix(B, L3(col), np.clip(q, 0, 1)), L3((92, 80, 62)), e), R, H, M
    return fn


add('stone', col=(176, 146, 124), photo='sandstone_cracks', pmix=.6, tile=7, by='p', rough=.88, bump=.02, big=.2, speck=.14, wear=.55, wearcol=(206, 182, 160), weard=.07, grime=.8, grimecol=(70, 60, 48), drip=.55, foot=.45, footcol=(120, 100, 76), dust=.3, fine=.004)
like('stonewet', 'stone', layers=(lime(1.55),), foot=0); like('stonebowl', 'stone', layers=(lambda g, B, R, H, M: (mix(B, L3((166, 162, 148)), step(g.noise(3.0, 5, 31, (1, .12, 1)), .50, .68) * .75), R, H, M),))
add('castiron', col=(48, 74, 62), rough=.45, rust=.30, wear=.6, wearcol=(104, 92, 78), weard=.03, grime=.55, drip=.3, dust=.35)
add('slatold', col=(128, 78, 46), rough=.62, photo='rough_wood', tile=2.0, pmix=.9, bump=.010, grime=.45, drip=.1, dust=.25, wear=.5, wearcol=(158, 136, 108), weard=.04, layers=(worn((140, 124, 104), .5, 1.4, 55, -.002, .54, .85),))
add('slatnew', col=(196, 160, 108), rough=.7, photo='rough_wood', tile=2.0, pmix=.6, bump=.006, grime=.25, drip=0, dust=.15, wear=0)
add('concpost', col=(166, 160, 148), rough=.88, photo='concrete_wall_008', tile=3.5, by='p', pmix=.7, bump=.012, wear=.5, wearcol=(190, 184, 170), weard=.05, grime=.5, drip=.3, dust=.3, foot=.5, speck=.10, layers=(bands(1, 2.05, .34, (182, 146, 52), .02),))
add('soil', col=(84, 62, 44), rough=.96, big=.3, speck=.35, grime=.4, drip=0, dust=.25, fine=.02, bump=.02, photo='concrete_debris', tile=1.6, pmix=.8)
add('tyrepaint', col=(196, 196, 186), rough=.7, wear=.6, wearcol=(34, 33, 32), weard=.05, grime=.6, drip=.3, dust=.3, foot=.35, layers=(worn((36, 35, 34), .55, 2.4, 57, -.004, .56),))
add('tinblue', col=(74, 110, 128), rough=.5, rust=.45, wear=.5, grime=.5, drip=.4, dust=.2); add('tinraw', col=(156, 152, 142), rough=.42, rust=.42, wear=.3, grime=.5, drip=.4, dust=.2); add('bucket', col=(206, 200, 184), rough=.6, grime=.6, drip=.5, dust=.25, wear=.2, wearcol=(160, 154, 140))


def m_bark(g):
    """grey bark, the foot painted white with lime against ants, as everywhere in this town"""
    c, h, r, mean = g.photo('japanese_camphor_bark', 1.7, 'q'); B = c * .55 * (1 + (g.noise(1.2, 4, 2) - .5) * .5)[:, None]; H = (h - .5) * .05; y = g.p[:, 1] + (g.noise(3.2, 4, 3) - .5) * .5; k = 1 - step(y, 3.0, 3.10); chip = step(g.noise(3.0, 6, 4) + (h - .5) * .25, .57, .63); W = L3((206, 202, 188)) * (.80 + .35 * g.noise(1.6, 4, 5))[:, None]; W = mix(W, L3((150, 126, 92)), np.clip(1 - g.p[:, 1] / .8, 0, 1) * .6); B = mix(B, W, k * (1 - .85 * chip)); return B * (.5 + .5 * g.ao)[:, None], np.full(g.size, .9, F), H, None


T['bark'] = m_bark


def fountain(b):
    a, rr, cc = 4.75, 3.05, 4.55       # square with four half rounds
    def rf(t): c, s_ = abs(cos(t)), abs(sin(t)); r1 = a / max(c, s_); m = max(c, s_); n = min(c, s_); d = rr * rr - (cc * n) ** 2; return max(r1, cc * m + sqrt(d)) if d > 0 else r1
    q = [pi / 2 * i / 16 for i in range(16)]; lim = math.asin(min(1, rr / cc)); k = [t for t in np.linspace(0, .56, 7)]; quarter = sorted(set([round(x, 5) for x in k + [pi / 4, .62, .70] + [pi / 2 - x for x in k + [.62, .70]]])); quarter = [x for x in quarter if x < pi / 2 - 1e-4]; angs = [x + pi / 2 * j for j in range(4) for x in quarter]
    s = A.unit('basin', ground=0, w=.86, reach=3); s.crease = 50
    spin(s, (0, 0, 0), [(.42, 0), (.42, .26), (.30, .36), (.30, 1.62), (.52, 1.76), (.52, 2.02), (.44, 2.10), (-.30, 2.10), (-.38, 2.02), (-.38, 1.80), (-.12, 1.70)], rf, angs, 'stone', sym=4); spin(s, (0, 0, 0), [(-.12, 1.70), (-.12, .42), (-999, .36)], rf, angs, 'stonewet', sym=4)
    p = A.unit('pillar', ground=.38, w=.95, reach=2.5); p.lathe((0, 0, 0), [(1.45, .36), (1.45, .80), (1.25, .92), (1.05, 1.0), (.92, 1.5), (.62, 1.9), (.52, 2.6), (.62, 3.3), (.80, 3.62), (.66, 3.80), (.95, 4.05)], 'stonewet', n=16, sym=4)
    p.lathe((0, 0, 0), [(.95, 4.05), (2.1, 4.35), (2.75, 4.82), (2.90, 5.06), (2.78, 5.12), (2.60, 5.02), (1.9, 4.66), (.55, 4.52)], 'stonebowl', n=24, sym=8); p.lathe((0, 0, 0), [(.55, 4.52), (.50, 4.8), (.38, 5.3), (.36, 6.1), (.50, 6.5), (.40, 6.62), (.55, 6.76)], 'stonebowl', n=12, sym=4); p.lathe((0, 0, 0), [(.55, 6.76), (1.1, 6.92), (1.48, 7.22), (1.55, 7.36), (1.44, 7.38), (1.0, 7.10), (.3, 7.04)], 'stonebowl', n=20, sym=5); p.lathe((0, 0, 0), [(.3, 7.04), (.26, 7.4), (.36, 7.62), (.24, 7.74), (.34, 7.95), (.44, 8.25), (.34, 8.6), (.14, 8.85), (0, 8.9)], 'stonebowl', n=12, sym=4)
    def wave(v): r = hypot_(v[0], v[2]); t = math.atan2(v[2], v[0]); k = 1 + (.035 * cos(12 * t) if 2.4 < r < 3 and 4.7 < v[1] < 5.2 else .03 * cos(10 * t) if 1.3 < r < 1.6 and 7.1 < v[1] < 7.5 else 0); return np.array([v[0] * k, v[1], v[2] * k])
    p.bend(wave); pp = A.unit('spouts', reach=1); [pp.tube([(1.0 * cos(t), 3.60, 1.0 * sin(t) * -1), (1.35 * cos(t), 3.66, -1.35 * sin(t)), (1.62 * cos(t), 3.52, -1.62 * sin(t))], .075, 'castiron', n=6, sw=True) for t in (pi / 4 + pi / 2 * i for i in range(4))]
    w = Shape(A); w.poly([((rf(t) - .13) * cos(t), 0, -(rf(t) - .13) * sin(t)) for t in angs], 'stone', sw=True); w.bend(lambda v: v + np.array([0, 1.30, 0])); st = 'SQ_Plaza'; col = [((0, 1.05, z), (7.0, 2.1, .8), 0) for z in (-7.1, 7.1)] + [((x, 1.05, 0), (.8, 2.1, 7.0), 0) for x in (-7.1, 7.1)]
    d = 5.05; col += [((sx * d, 1.05, sz * d), (3.4, 2.1, .8), 45 * (1 if sx * sz > 0 else -1)) for sx in (-1, 1) for sz in (-1, 1)] + [((0, 2.6, 0), (1.6, 5.2, 1.6), 0), ((0, .2, 0), (12, .4, 12), 0)]
    b.model('Sq_Fountain', {'Basin': Part(s, st), 'Pillar': Part(p, st), 'Spouts': Part(pp, st), 'Water': Part(w, None, color=(92, 112, 100), clear=.35, material='Glass', rough=.05)}, 'plaza', 'cut stone, lime up to the old water line. Without Water it is the dry fountain of a town that has no money left', collide=col, spots={'spout%d' % (i + 1): (1.66 * cos(t), 3.5, -1.66 * sin(t)) for i, t in enumerate(pi / 4 + pi / 2 * i for i in range(4))}, kind='stone', cover=True)


def hypot_(a, b): return math.hypot(a, b)


def bench(b):
    s = A.unit('bench', ground=0, w=1.0, reach=1.5); L = 5.8; leg = Shape(A, 'leg', 1.0)
    def tb(p, r=.055, n=6, st=2): leg.tube(bez([(0, y, z) for z, y in p], st), r, 'castiron', n=n)
    tb([(-.86, 0), (-.80, .18), (-.62, .55), (-.66, 1.05), (-.74, 1.45), (-.92, 2.2), (-1.12, 3.0), (-1.24, 3.10), (-1.26, 2.98)], .06); tb([(.86, 0), (.80, .16), (.58, .50), (.62, .95), (.80, 1.32), (.84, 1.52)], .06); tb([(-.74, 1.42), (-.2, 1.30), (.4, 1.34), (.84, 1.50)], .05, st=1); tb([(-.62, .60), (-.2, .92), (.2, .92), (.58, .56)], .045, st=2); tb([(-.92, 2.12), (-.3, 2.26), (.45, 2.22), (.72, 2.02), (.66, 1.82), (.52, 1.90)], .05); tb([(.50, 2.16), (.62, 1.80), (.78, 1.52)], .045, st=1)
    leg.box((0, .05, -.86), (.20, .10, .30), 'castiron', bev=.02, share='ft'); leg.box((0, .05, .86), (.20, .10, .30), 'castiron', bev=.02, share='ft')
    for x in (-L / 2 + .45, 0, L / 2 - .45): s.join(leg, (x, 0, 0))
    seat = [(-.62, 1.40, 4), (-.32, 1.36, 2), (-.02, 1.365, 0), (.28, 1.40, -4), (.58, 1.47, -10)]; back = [(-.82, 1.78, 78), (-.92, 2.14, 77), (-1.02, 2.50, 76), (-1.12, 2.86, 75)]
    for i, (z, y, a) in enumerate(seat + back): m = 'slatnew' if i == 6 else 'slatold'; s.box((0, y + .05, z), (L if i != 6 else L - .16, .085, .24), m, bev=.014, rot=rx(a if i < 5 else a), share='slat%s' % ('n' if i == 6 else i % 3))
    b.model('Sq_Bench', {'Bench': Part(s, 'SQ_Plaza')}, 'plaza', 'iron and wood, one slat was replaced with a raw board. Front +z, seat at y 1.45', collide=[((0, .75, .0), (5.8, 1.5, 1.6), 0), ((0, 2.2, -.95), (5.8, 1.7, .4), 0)], spots={'sit1': (-1.8, 1.45, .1), 'sit2': (0, 1.45, .1), 'sit3': (1.8, 1.45, .1)}, kind='wood', cover=True)


def trees(b):
    f = LEAF['f']; fill = {'cit': A.pic('fillc', 224, *leaffill('LeafSet022', 5, (.50, .56, .42))), 'jac': A.pic('fillj', 200, *leaffill('jac', 6, (.62, .72, .46)))}; st = 'SQ_Plaza'
    def tree(name, seed, H, trunk, limbs, balls, cardn, size, fields, fc, note, col):
        t = A.unit(name + '_trunk', ground=0, w=.62, reach=2); r = random.Random(seed); rings = []
        for x, y, z, w in trunk: rings.append(np.array([(x + w * cos(-a) * (1 + .13 * sin(3 * a + y)), y, z + w * sin(-a) * (1 + .12 * cos(2 * a + y * .7))) for a in [2 * pi * i / 9 for i in range(9)]]))
        t.loft([q[::-1] for q in rings], 'bark', caps='')
        for p, r0 in limbs: p = bez(p, 2); t.tube(p, [r0 * (1 - .62 * i / (len(p) - 1)) for i in range(len(p))], 'bark', n=6, caps=False, dens=.7, share='limb')
        inner = Shape(A); lv = Shape(LEAF['a']); c0 = np.mean([q[0] for q in balls], 0)
        for i, (c, rad) in enumerate(balls): blob(inner, c, rad * .74, fill[fc], seed + i, 8, 5)
        P = []
        for c, rad in balls:
            for _ in range(int(cardn * rad ** 2)):
                while True:
                    d = unit([r.gauss(0, 1), r.gauss(.12, .85), r.gauss(0, 1)]); q = np.array(c) + d * rad * r.uniform(.72, .98)
                    if all(np.linalg.norm(q - np.array(c2)) > r2 * .66 for c2, r2 in balls if c2 is not c): break
                P.append((q, r.choice(fields)))
        cards(lv, f, P, size, seed, center=c0 - np.array([0, 1.2, 0])); LEAF['a'].units[name] = lv; b.model('Sq_' + name, {'Trunk': Part(t, st), 'Inner': Part(inner, st), 'Leaves': Part(lv, 'SQ_Leaf', alpha=True)}, 'plants', note, collide=col, kind='wood')
        return lv
    tree('TreeOrange', 4, 11, [(0, 0, 0, .78), (.04, .35, 0, .58), (.10, 1.6, .04, .46), (.05, 3.0, -.05, .42), (0, 4.3, 0, .44)], [([(0, 4.1, 0), (-1.0, 5.6, .4), (-2.2, 7.0, .6)], .26), ([(0, 4.1, 0), (1.0, 5.8, .3), (2.0, 7.4, -.2)], .26), ([(0, 4.1, 0), (.1, 5.9, -1.0), (-.2, 7.4, -2.0)], .24), ([(0, 4.0, 0), (.3, 6.0, 1.0), (.8, 7.2, 1.9)], .24)], [((-1.5, 7.3, .5), 2.4), ((1.6, 7.6, -.2), 2.5), ((-.1, 8.7, -1.3), 2.5), ((.4, 7.4, 1.6), 2.2)], 3.1, 2.9, ['citrusA', 'citrusB', 'citrusB'], 'cit', 'orange tree, trunk painted with lime. Crown 4.2 to 11.4, shade about 8 wide', [((0, 2.2, 0), (1.0, 4.4, 1.0), 0)])
    tree('TreeJacaranda', 9, 17, [(0, 0, 0, 1.0), (.05, .4, .05, .72), (.25, 2.2, .1, .56), (.15, 4.2, -.1, .52), (0, 6.0, 0, .56)], [([(0, 5.7, 0), (-1.8, 8.4, .5), (-3.6, 11.2, 1.0)], .36), ([(0, 5.7, 0), (1.7, 8.6, .6), (3.6, 11.4, .4)], .36), ([(0, 5.7, 0), (.2, 8.8, -1.8), (.2, 12.2, -3.2)], .34), ([(0, 5.8, 0), (.5, 9.0, 1.4), (.8, 12.6, 3.0)], .32)], [((-3.4, 11.4, .9), 3.2), ((3.4, 11.6, .4), 3.3), ((.1, 12.6, -2.9), 3.1), ((.6, 12.8, 2.7), 3.0), ((0, 14.4, 0), 2.9)], 1.75, 4.3, ['jacB', 'jacB', 'jacB', 'jacA'], 'jac', 'jacaranda in blossom. Crown 7.5 to 17.5, about 14 wide; blossom on the ground: Sq_Litter', [((0, 3, 0), (1.2, 6, 1.2), 0)])


def leaffill(name, seed, tone):
    """thick wall of leaves without gaps"""
    q = leaves.cuts(name); c = leaves.Card(256, 256, seed); n = 260 if name != 'jac' else 60
    for i in range(n): x, y = c.r.uniform(-10, 266), c.r.uniform(-10, 266); c.leaf(c.r.choice(q[1:] if name != 'jac' else [q[0], q[-1]]), x, y, c.r.uniform(44, 62) if name != 'jac' else c.r.uniform(130, 190), c.r.uniform(0, 360), .22 + .62 * i / n, tone, foot=False)
    a = np.asarray(c.im, F) / 255; a = (a[..., :3] * a[..., 3:4] + np.array([.05, .07, .03], F) * (1 - a[..., 3:4])).reshape(256, 2, 256, 2, 3).mean((1, 3)); return lin(a), None, np.full((256, 256), .7, F)


def plants(b):
    f = LEAF['f']; st = 'SQ_Plaza'
    def leaf(name, P, size, seed, c): s = Shape(LEAF['a']); cards(s, f, P, size, seed, center=c); LEAF['a'].units[name] = s; return Part(s, 'SQ_Leaf', alpha=True)
    s = A.unit('ringpot', ground=0, w=.85, reach=2); s.lathe((0, 0, 0), [(2.30, 0), (2.34, .12), (2.22, .24), (2.22, 1.36), (2.42, 1.48), (2.42, 1.78), (2.34, 1.86), (1.90, 1.86), (1.84, 1.78), (1.84, 1.50)], 'stone', n=28, sym=4); s.lathe((0, 0, 0), [(1.84, 1.52), (1.0, 1.66), (0, 1.70)], 'soil', n=14, dens=.8); r = random.Random(5); P = [((1.15 * cos(a) * k, 2.2 + r.uniform(0, 1.6) * (1.2 - .4 * k), 1.15 * sin(a) * k), r.choice(('boug', 'boug', 'citrusB'))) for a, k in [(r.uniform(0, 6.28), r.uniform(.2, 1.25)) for _ in range(19)]]
    b.model('Sq_PlanterRound', {'Pot': Part(s, st), 'Leaves': leaf('pl1', P, 2.3, 3, (0, 1.2, 0))}, 'plants', 'stone ring with bougainvillea, people sit on the rim (y 1.86)', collide=[((0, .93, 0), (4.3, 1.86, 3.2), 0), ((0, .93, 0), (3.2, 1.86, 4.3), 0), ((0, 2.7, 0), (2.4, 1.8, 2.4), 0)], kind='stone', cover=True)
    s = A.unit('tyrepot', ground=0, w=.95, reach=1); s.lathe((0, 0, 0), [(.72, .02), (1.02, .0), (1.12, .16), (1.12, .52), (1.02, .68), (.72, .66), (.68, .58), (.68, .44)], 'tyrepaint', n=20, sym=2); s.lathe((0, 0, 0), [(.70, .50), (0, .58)], 'soil', n=12, sw=False, dens=.7); P = [((.42 * cos(a), .95 + .22 * (i % 2), .42 * sin(a)), 'geran') for i, a in enumerate([2 * pi * i / 6 for i in range(6)])] + [((0, 1.25, 0), 'geran')]
    b.model('Sq_PlanterTyre', {'Pot': Part(s, st), 'Leaves': leaf('pl2', P, 1.35, 4, (0, .1, 0))}, 'plants', 'old tyre painted with the rest of the lime, geraniums', collide=[((0, .45, 0), (2.0, .9, 2.0), 0)], kind='rubber')
    s = A.unit('cans', ground=0, w=1.1, reach=1); P = []
    for i, (x, z, rad, h, m) in enumerate(((-.95, .05, .34, .72, 'tinblue'), (-.15, -.10, .42, .86, 'bucket'), (.62, .10, .30, .62, 'tinraw'), (1.20, -.08, .26, .56, 'tinraw'), (.30, .58, .26, .50, 'tinblue'))):
        s.lathe((x, 0, z), [(rad * (.92 if m != 'bucket' else .80), 0), (rad * (.95 if m != 'bucket' else .82), .03), (rad, h - .03), (rad * 1.05, h), (rad * .95, h), (rad * .93, h - .08)], m, n=12); s.lathe((x, h - .09, z), [(rad * .94, 0), (0, .03)], 'soil', n=8, sw=True); P += [((x + .08, h + .28 + .1 * (i % 2), z), 'geran' if i != 2 else 'citrusB'), ((x - .06, h + .22, z + .06), 'geran' if i in (0, 3, 4) else 'boug')]
    b.model('Sq_PlantCans', {'Cans': Part(s, st), 'Leaves': leaf('pl3', P, 1.05, 6, (0, -.6, 0))}, 'plants', 'plants in old tins and a paint bucket, for door steps and window sills', collide=[((.1, .4, .15), (2.8, .8, 1.3), 0)], kind='metal')
    q = Shape(LEAF['a']); q.grid(lambda u, v: ((u - .5) * 5.2, .025 + .01 * sin(u * 9) * sin(v * 5), (.5 - v) * 1.38), 1, 1, '', chart=f['litter']); LEAF['a'].units['litter'] = q; b.model('Sq_Litter', {'Leaves': Part(q, 'SQ_Leaf', alpha=True)}, 'plants', 'leaves and blossom blown into a line, lies on the ground', kind='paper')


def flags(b):
    f = LEAF['f']
    def line(name, L, n, sagy, seed, miss, note):
        s = Shape(LEAF['a']); r = random.Random(seed); c = Shape(A); y = lambda t: -sagy * 4 * t * (1 - t); c.tube([((t - .5) * L, y(t), 0) for t in np.linspace(0, 1, 13)], .018, 'ropegrey', n=4, sw=True, caps=False); k = 0
        for i in range(n):
            t0, t1 = (i + .12) / n, (i + .88) / n
            if r.random() < miss: continue
            w = L / n * .76; h = w * 1.22 * r.uniform(.94, 1.04); a = Shape(LEAF['a']); tl = r.uniform(-.34, .34); p0, p1 = np.array([(t0 - .5) * L, y(t0), 0]), np.array([(t1 - .5) * L, y(t1), 0]); s.grid(lambda u, v, p0=p0, p1=p1, h=h, tl=tl: p0 * (1 - u) + p1 * u + np.array([0, -(1 - v) * h * .97, (1 - v) * h * tl + .07 * sin((1 - v) * 3) * sin(u * 5 + i)]), 2, 2, '', chart=f['flag%d' % ((i * 5 + seed) % 6)], two=True); k += 1
        LEAF['a'].units[name] = s; A.units[name + 'c'] = c; b.model('Sq_' + name, {'Flags': Part(s, 'SQ_Leaf', alpha=True), 'Line': Part(c, 'SQ_Plaza')}, 'plaza', note, pivot='middle between both hooks', kind='paper')
    line('Flags16', 16, 13, 1.1, 2, .20, 'cut paper of the last feast, bleached and torn, flags are missing. Line 16 long, hooks at x -8 and 8'); line('Flags20', 19.8, 16, 1.7, 5, .28, 'the same, 19.8 long')


add('ropegrey', col=(120, 112, 96), rough=.9, grime=.3, drip=0, dust=0)


def plaza(b):
    LEAF['a'], LEAF['f'] = leaves.sheet(); fountain(b); bench(b); trees(b); plants(b); flags(b); s = A.unit('bollard', ground=0, w=1.1, reach=1); s.lathe((0, 0, 0), [(.52, 0), (.52, .16), (.42, .24), (.40, 2.42), (.48, 2.52), (.48, 2.62), (.30, 2.70)], 'concpost', n=16, sym=2); s.ball((0, 3.02, 0), .42, 'concpost', n=14, m=8, sym=2); b.model('Sq_Bollard', {'Post': Part(s, 'SQ_Plaza')}, 'plaza', 'concrete post, yellow band', collide=[((0, 1.7, 0), (.84, 3.4, .84), 0)], kind='stone'); A.pack().survey(rays=32).paint(T).save(); a = LEAF['a']; a.pack().survey(rays=1).paint(T).save(); return [A, a]


if __name__ == '__main__':
    w = sys.argv[1:] or ['plaza', 'market', 'street']
    if 'plaza' in w: b = Book('sq_plaza'); r = plaza(b); b.write(r)
