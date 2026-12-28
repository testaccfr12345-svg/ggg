"""square.py: the sunny square of a town that pays every Friday: nothing is new, everything is mended by hand."""
import sys
import leaves, mats, ph
from atlas import *
from book import Book, Part
from draw import *
from PIL import ImageFont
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
    f = LEAF['f']; fill = {'cit': A.pic('fillc', 224, *leaffill('LeafSet022', 5, (.60, .66, .50))), 'jac': A.pic('fillj', 200, *leaffill('jac', 6, (.80, .92, .60)))}; st = 'SQ_Plaza'
    def tree(name, seed, H, trunk, limbs, balls, cardn, size, fields, fc, note, col):
        t = A.unit(name + '_trunk', ground=0, w=.62, reach=2); r = random.Random(seed); rings = []
        for x, y, z, w in trunk: rings.append(np.array([(x + w * cos(-a) * (1 + .13 * sin(3 * a + y)), y, z + w * sin(-a) * (1 + .12 * cos(2 * a + y * .7))) for a in [2 * pi * i / 9 for i in range(9)]]))
        t.loft(rings, 'bark', caps='')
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
        cards(lv, f, P, size, seed, center=c0 - np.array([0, 1.2, 0])); LEAF['a'].units[name] = lv; inner.atlas.units[name + 'in'] = inner; b.model('Sq_' + name, {'Trunk': Part(t, st), 'Inner': Part(inner, st), 'Leaves': Part(lv, 'SQ_Leaf', alpha=True)}, 'plants', note, collide=col, kind='wood')
        return lv
    tree('TreeOrange', 4, 11, [(0, 0, 0, .78), (.04, .35, 0, .58), (.10, 1.6, .04, .46), (.05, 3.0, -.05, .42), (0, 4.3, 0, .44)], [([(0, 4.1, 0), (-1.0, 5.6, .4), (-2.2, 7.0, .6)], .26), ([(0, 4.1, 0), (1.0, 5.8, .3), (2.0, 7.4, -.2)], .26), ([(0, 4.1, 0), (.1, 5.9, -1.0), (-.2, 7.4, -2.0)], .24), ([(0, 4.0, 0), (.3, 6.0, 1.0), (.8, 7.2, 1.9)], .24)], [((-1.5, 7.3, .5), 2.4), ((1.6, 7.6, -.2), 2.5), ((-.1, 8.7, -1.3), 2.5), ((.4, 7.4, 1.6), 2.2)], 3.6, 3.3, ['citrusA', 'citrusB', 'citrusB'], 'cit', 'orange tree, trunk painted with lime. Crown 4.2 to 11.4, shade about 8 wide', [((0, 2.2, 0), (1.0, 4.4, 1.0), 0)])
    tree('TreeJacaranda', 9, 17, [(0, 0, 0, 1.0), (.05, .4, .05, .72), (.25, 2.2, .1, .56), (.15, 4.2, -.1, .52), (0, 6.0, 0, .56)], [([(0, 5.7, 0), (-1.8, 8.4, .5), (-3.6, 11.2, 1.0)], .36), ([(0, 5.7, 0), (1.7, 8.6, .6), (3.6, 11.4, .4)], .36), ([(0, 5.7, 0), (.2, 8.8, -1.8), (.2, 12.2, -3.2)], .34), ([(0, 5.8, 0), (.5, 9.0, 1.4), (.8, 12.6, 3.0)], .32)], [((-3.4, 11.4, .9), 3.2), ((3.4, 11.6, .4), 3.3), ((.1, 12.6, -2.9), 3.1), ((.6, 12.8, 2.7), 3.0), ((0, 14.4, 0), 2.9)], 2.3, 4.9, ['jacB', 'jacB', 'jacB', 'jacB', 'jacA'], 'jac', 'jacaranda in blossom. Crown 7.5 to 17.5, about 14 wide; blossom on the ground: Sq_Litter', [((0, 3, 0), (1.2, 6, 1.2), 0)])


def leaffill(name, seed, tone):
    """thick wall of leaves without gaps"""
    q = leaves.cuts(name); c = leaves.Card(256, 256, seed); n = 260 if name != 'jac' else 60
    for i in range(n): x, y = c.r.uniform(-10, 266), c.r.uniform(-10, 266); c.leaf(c.r.choice(q[1:] if name != 'jac' else [q[0], q[-1]]), x, y, c.r.uniform(44, 62) if name != 'jac' else c.r.uniform(130, 190), c.r.uniform(0, 360), .34 + .66 * i / n, tone, foot=False)
    a = np.asarray(c.im, F) / 255; a = (a[..., :3] * a[..., 3:4] + np.array([.10, .13, .06], F) * (1 - a[..., 3:4])).reshape(256, 2, 256, 2, 3).mean((1, 3)); return lin(a), None, np.full((256, 256), .7, F)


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


# ================================================================ market
M_ = Atlas('SQ_Market', 1024, seed=101, rsize=512)


class Pile:
    """fruit in a crate: real balls, so every one is round in the picture"""
    def __init__(s, w, d, r_, cols, seed, long=1.0, mound=.22, name=''):
        r = np.random.RandomState(seed); s.r, s.cols, s.long, C = r_, np.array([lin(np.array(c, F) / 255) for c in cols]), long, []
        for lay in range(3):
            k = 1 - .30 * lay
            for z in np.arange(-d / 2 * k + r_, d / 2 * k, r_ * 1.72):
                for i, x in enumerate(np.arange(-w / 2 * k + r_ * long, w / 2 * k, r_ * 1.95 * long)): C.append((x + r.uniform(-.22, .22) * r_ + (r_ * .9 if int(round(z / r_ / 1.72)) % 2 else 0), mound * (1 - (2 * x / w) ** 2) * (1 - (2 * z / d) ** 2) + r_ * (1.18 * lay - .2) + r.uniform(-.14, .14) * r_, z + r.uniform(-.2, .2) * r_, r.uniform(0, pi), r.randint(len(cols)), r.uniform(.78, 1.12)))
        s.c = np.array([c for c in C if abs(c[0]) < w / 2 - r_ * .55 and abs(c[2]) < d / 2 - r_ * .5])
    def at(s, x, z):
        """height, number of the ball"""
        x, z = np.asarray(x, float), np.asarray(z, float); best = np.full(x.shape, -9.); num = np.zeros(x.shape, int)
        for i, (cx, cy, cz, a, *_) in enumerate(s.c): dx, dz = x - cx, z - cz; u, v = (dx * cos(a) + dz * sin(a)) / s.long, -dx * sin(a) + dz * cos(a); q = s.r ** 2 - u * u - v * v; h = np.where(q > 0, cy + np.sqrt(np.maximum(q, 0)), -9); m = h > best; best = np.where(m, h, best); num = np.where(m, i, num)
        return best, num


PILES = {'orange': Pile(1.46, .96, .165, [(222, 122, 26), (214, 108, 20), (228, 140, 40)], 1), 'lime': Pile(1.46, .96, .115, [(98, 140, 44), (82, 124, 38), (132, 158, 60)], 2, 1.15), 'avocado': Pile(1.46, .96, .150, [(46, 52, 34), (56, 64, 38), (38, 38, 30)], 3, 1.38), 'tomato': Pile(1.46, .96, .150, [(196, 44, 28), (208, 62, 34), (188, 76, 38)], 4, 1.05), 'potato': Pile(1.46, .96, .150, [(166, 130, 84), (150, 116, 74), (178, 144, 98)], 5, 1.35), 'onion': Pile(1.46, .96, .145, [(210, 196, 172), (150, 70, 92), (216, 204, 186)], 6)}


def m_pile(p, gloss):
    def fn(g):
        x, z = g.p[:, 0], g.p[:, 2]; h, n = p.at(x, z); C = p.c[n]; B = p.cols[C[:, 4].astype(int)] * C[:, 5:6].astype(F); e = h - (C[:, 1]); k = np.clip(e / p.r, 0, 1); pore = g.noise(60, 2, 3); sp = step(g.noise(7, 4, 5), .60, .72); B = B * (.90 + .2 * pore)[:, None]; B = mix(B, B * .45 + L3((70, 54, 30)) * .25, sp * .55); st_ = np.hypot(x - C[:, 0] - .3 * p.r, z - C[:, 2]) < p.r * .13; B[st_] = L3((92, 96, 52)); dark = np.clip(.16 + 1.0 * k, 0, 1) ** 1.2; low = h < -5; B = B * dark[:, None]; B[low] = L3((22, 18, 13)); d = step(g.noise(1.6, 4, 9), .5, .8) * .16; return mix(B, L3((158, 140, 112)), d * k), np.clip(gloss + .25 * (1 - k) + .15 * sp, 0, 1), np.where(low, -.10, h - g.p[:, 1]).astype(F), None
    return fn


for n_, p_ in PILES.items(): T['pile_' + n_] = m_pile(p_, {'orange': .42, 'lime': .30, 'avocado': .55, 'tomato': .18, 'potato': .85, 'onion': .5}[n_])
STEM = [(.64, .77, 0), (.97, .26, 0), (0, -1, 0)]    # where the stem looks, for the three kinds of every fruit


def m_fruit(kind, col, gloss, k_):
    """one fruit by itself: pores, stem, a bad spot, dark underneath where it touches the others"""
    def fn(g):
        r = PILES[kind].r; p = g.p / np.maximum(np.linalg.norm(g.p, axis=1), 1e-6)[:, None]; sd = np.array(STEM[k_], F); sd = sd / np.linalg.norm(sd); d = np.arccos(np.clip(p @ sd, -1, 1)); e1 = np.cross(sd, [0, 0, 1.]).astype(F); e1 /= np.linalg.norm(e1); e2 = np.cross(sd, e1).astype(F); a = np.arctan2(p @ e2, p @ e1)
        n1 = g.noise(5, 4, 3 + k_); po = g.noise(46, 2, 5); B = np.repeat(L3(col)[None], g.size, 0) * (.84 + .32 * n1)[:, None]; H = np.zeros(g.size, F); R = np.full(g.size, gloss, F)
        if kind in ('orange', 'lime'): B = B * (.92 + .14 * po)[:, None]; H -= step(po, .58, .70) * .0025; q = 1 - step(d, .11, .17); B = mix(B, L3((86, 98, 48)), q); H -= (1 - step(d, .12, .30)) * .006
        elif kind == 'tomato': st_ = d < .62 * (.42 + .58 * np.abs(np.cos(a * 2.5)) ** 2.2); B = mix(B, L3((74, 98, 44)), st_ * 1.0); H += st_ * .006 - (1 - step(d, .1, .5)) * .012; B = mix(B, L3((206, 120, 52)), (1 - step(d, .5, 1.1)) * (~st_) * .35)
        elif kind == 'avocado': b = g.noise(26, 3, 6); B = B * (.62 + .75 * b)[:, None]; H += (b - .5) * .010; R += .2 * (1 - b)
        elif kind == 'potato': ey = step(g.noise(9, 2, 7), .72, .80); B = mix(B, L3((92, 70, 44)), ey * .7); H -= ey * .008; B = mix(B, L3((120, 98, 68)), step(n1, .5, .8) * .5)
        else: ln = .5 + .5 * np.sin(a * 13 + n1 * 3); B = B * (.80 + .26 * ln)[:, None]; tp = 1 - step(d, .10, .24); B = mix(B, L3((150, 120, 74)), tp); H += tp * .012
        sp = step(g.noise(4, 5, 8 + k_), .64, .74) * .45; B = mix(B, B * .5, sp); B = mix(B, L3((158, 140, 112)), step(p[:, 1], .3, 1) * step(g.noise(3, 4, 9), .5, .8) * .10); return B * (.26 + .74 * step(p[:, 1], -.30, .55))[:, None], np.clip(R + .15 * sp, 0, 1), H, None
    return fn


GL = {'orange': .42, 'lime': .30, 'avocado': .55, 'tomato': .18, 'potato': .85, 'onion': .5}
for n_, p_ in PILES.items():
    for k_ in range(3): T[f'fr_{n_}{k_}'] = m_fruit(n_, tuple((srgb(p_.cols[k_]) * 255).tolist()), GL[n_], k_)


def fruitpile(n, most):
    """the uppermost fruits are real, what lies under them is a low mound with the same picture"""
    p = PILES[n]; q = Shape(M_); bn = 5 if p.r < .13 else 6
    for k in range(3):
        nm = f'fr_{n}{k}'
        if nm not in M_.units: u = M_.unit(nm, w=1.5, reach=.3); u.lathe((0, 0, 0), [(p.r * cos(a), p.r * sin(a)) for a in (radians(-24), radians(30))] + [(0, p.r)], nm, n=bn, cut=400)
    if 'pile_' + n not in M_.units:
        f = lambda u, v: (lambda x, z, e: (x, max(-.02, float(np.mean([max(float(p.at(np.array([x + a]), np.array([z + c]))[0][0]), -.02) for a in (-.12, 0, .12) for c in (-.12, 0, .12)])) - .55 * p.r) * min(1, .4 + e * 4), z))((u - .5) * 1.44, (.5 - v) * .94, min(u, 1 - u, v, 1 - v)); M_.unit('pile_' + n, w=.8, reach=.5).grid(f, 6, 4, 'pile_' + n)
    q.join(M_.units['pile_' + n]); X, Z = np.meshgrid(np.linspace(-.72, .72, 90), np.linspace(-.47, .47, 60)); h, w = p.at(X.ravel(), Z.ravel()); cnt = np.bincount(w[h > -5], minlength=len(p.c)) * (1.44 / 90) * (.94 / 60) / (pi * p.r ** 2 * p.long); r = random.Random(3)
    for i in sorted(np.argsort(-cnt)[:most]):
        if cnt[i] < .22: continue
        x, y, z, a, c, sz = p.c[i]; q.join(M_.units[f'fr_{n}{int(c)}'], (x, y, z), ry(-math.degrees(a)) @ rz(r.uniform(-14, 14)) @ rx(r.uniform(-14, 14)), (p.long, 1, 1))
    return q


def m_melon(g):
    a = np.arctan2(g.n[:, 2], g.n[:, 0]); w = a * 11 / (2 * pi) + (g.noise(3.0, 4, 3) - .5) * 1.5; s_ = np.abs((w % 1) - .5) * 2; k = step(s_ + (g.noise(9, 3, 4) - .5) * .5, .42, .62); B = mix(np.repeat(L3((120, 150, 74))[None], g.size, 0), L3((36, 62, 34)), k); y = step(-g.n[:, 1], .55, .85); B = mix(B, L3((196, 180, 104)), y * .7); return B * (.5 + .5 * g.ao)[:, None] * (.85 + .3 * g.noise(2, 3, 6))[:, None], np.full(g.size, .28, F), np.zeros(g.size, F), None


T['melon'] = m_melon
add('slat', col=(182, 148, 104), rough=.8, photo='rough_wood', tile=1.6, pmix=.8, bump=.010, grime=.45, drip=.1, dust=.12, wear=.2, wearcol=(206, 178, 138), weard=.02, big=.2)
like('slatbox', 'slat', layers=(lambda g, B, R, H, M: (lambda k: (B * (1 - .86 * k)[:, None], R, H - .05 * k, M))(step(np.abs(((g.p[:, 1] - .03) / .225 + .5) % 1 - .5) * .225, .018, .010) * (g.p[:, 1] > .06)),))
add('tubeblue', col=(58, 88, 112), rough=.45, rust=.34, wear=.4, wearcol=(110, 98, 84), weard=.03, grime=.45, drip=.3, dust=.2)
add('trestle', col=(130, 104, 74), rough=.8, photo='rough_wood', tile=2.0, pmix=.95, bump=.012, grime=.55, drip=.2, dust=.15, foot=.4)


def m_tarp(col, seed, patch, stripe=None):
    """plastic tarpaulin: woven, folded for years, patched with a piece of another one"""
    def fn(g):
        x, z = g.q[:, 0], g.q[:, 1]; base = L3(col); B = np.repeat(base[None], g.size, 0)
        if stripe: B = mix(B, L3(stripe), ((x / 1.15) % 1 > .5) * 1.0)
        gx, gz = np.abs((x / 1.5 + .5) % 1 - .5) * 1.5, np.abs((z / 1.7 + .5) % 1 - .5) * 1.7; cr = np.exp(-(np.minimum(gx, gz) / .035) ** 2); n = g.noise(.7, 5, seed); B = B * (.80 + .42 * n)[:, None]; B = mix(B, lum(B)[:, None] * 1.5 + .06, cr * .32 + step(n, .55, .85) * .30); H = (g.noise(1.4, 4, seed + 1) - .5) * .06 - cr * .012; t = np.minimum(g.w - x, x) < .09; t |= np.minimum(g.h - z, z) < .09; B[t] *= .82; H[t] += .012; hole = (np.abs((x / .9) % 1 - .5) * .9 < .035) & (np.minimum(g.h - z, z) < .075) & (np.minimum(g.h - z, z) > .02); B[hole] = L3((150, 146, 132))
        for px, pz, w, h, c in patch:
            m = (np.abs(x - px) < w / 2) & (np.abs(z - pz) < h / 2); e = m & ((np.abs(np.abs(x - px) - w / 2) < .05) | (np.abs(np.abs(z - pz) - h / 2) < .05)); B[m] = L3(c) * (.8 + .4 * n[m])[:, None]; H[m] += .014; st_ = e & (((x + z) * 12) % 1 < .5); B[st_] = L3((40, 38, 36))
        w = step(g.noise(.9, 5, seed + 5), .56, .72); B = mix(B, L3((112, 98, 74)), w * .45); a = g.q[:, 0] * 22, g.q[:, 1] * 22; H += .0012 * (np.sin(a[0] * pi) * np.sin(a[1] * pi)); return B * (.55 + .45 * g.ao)[:, None], np.clip(.42 + .3 * w, 0, 1), H, None
    return fn


T['tarpblue'] = m_tarp((52, 96, 142), 3, [(2.2, 1.6, 1.1, .8, (150, 134, 92)), (6.3, 4.1, .7, 1.3, (96, 120, 92)), (7.6, 1.2, .8, .6, (52, 60, 66))]); T['tarpgreen'] = m_tarp((92, 122, 98), 7, [(5.0, 3.6, 1.3, .9, (52, 96, 142)), (1.4, 4.4, .6, .8, (188, 180, 160))], (186, 182, 164)); T['skirt'] = m_tarp((150, 64, 48), 9, [(3.0, .8, .7, .6, (120, 116, 96))])
FAB = {'white': (204, 202, 192), 'grey': (116, 118, 118), 'blue': (62, 84, 118), 'red': (140, 48, 42), 'mustard': (176, 134, 62), 'green': (74, 96, 72), 'denim': (62, 78, 102), 'pink': (186, 128, 124), 'black': (42, 42, 46)}
for n_, c_ in FAB.items(): add('fab_' + n_, col=c_, rough=.93, photo='denim_fabric' if n_ == 'denim' else 'cotton_jersey', pmix=.5 if n_ == 'denim' else .3, tile=1.1, bump=.005, grime=.3, drip=0, dust=0, big=.12, wear=.25 if n_ in ('denim', 'black', 'blue') else 0, wearcol=tuple(min(255, int(q * 1.35)) for q in c_), weard=.03, layers=(folds(1.6, .07, (1, .45, 1)),), ao=.45)
like('fab_check', 'fab_white', layers=(lambda g, B, R, H, M: (lambda a, b: (mix(mix(B, L3((150, 54, 46)), a * .75), L3((52, 56, 74)), b * .75), R, H, M))(((g.q[:, 0] / .22) % 1 < .42) * 1., ((g.q[:, 1] / .22) % 1 < .42) * 1.), folds(1.6, .07, (1, .45, 1)))); like('fab_stripe', 'fab_white', layers=(lambda g, B, R, H, M: (mix(B, L3((74, 100, 126)), ((g.q[:, 1] / .34) % 1 < .5) * .85), R, H, M), folds(1.6, .07, (1, .45, 1))))


def garment(a, kind, mat, seed=1, back=True):
    """hangs from y 0 down, front +z; soft folds, seen from both sides"""
    s = Shape(a, 'g', 1.0); r = random.Random(seed); ph1, ph2 = r.uniform(0, 6), r.uniform(0, 6); wv = lambda x, y, k=1: k * (.07 * sin(x * 4.2 + ph1) * min(1, -y * 1.2) + .05 * sin(x * 7 + y * 2 + ph2) * min(1, -y)); key = lambda n: '%s_%s_%s' % (kind, mat, n)
    if kind in ('shirt', 'tee'):
        W, L = 1.42, 1.86 if kind == 'shirt' else 1.66
        def bd(u, v): x = (u - .5) * W * (1 - .05 * sin(v * pi)); y = -(1 - v) * L - (.16 * abs(u - .5) * 2 if v > .98 else 0) - .10 * max(0, v - .85) / .15 * max(0, .22 - abs(u - .5)) / .22; return (x, y, wv(x, y))
        s.grid(bd, 4, 4, mat, two=True, share=key('b')); sl = 1.35 if kind == 'shirt' else .62
        for sg in (-1, 1):
            def sv(u, v, sg=sg): t = u; w0 = .56 - .16 * t; x = sg * (W / 2 - .06 + .26 * t); y = -.17 - t * sl * .92 - (1 - v) * w0 * (.95 - .45 * t); return (x + sg * (v - .5) * w0 * .75 * t, y, wv(x, y, .8))
            s.grid(sv if sg > 0 else (lambda u, v: sv(1 - u, v, -1)), 3, 1, mat, two=True, share=key('s'))
    elif kind == 'pants':
        def hip(u, v): x = (u - .5) * 1.16; y = -(1 - v) * .74; return (x, y, wv(x, y, .6))
        s.grid(hip, 3, 1, mat, two=True, share=key('h'))
        for sg in (-1, 1):
            def lg(u, v): x = sg * .30 + (u - .5) * (.58 - .16 * (1 - v)); y = -.74 - (1 - v) * 1.55; return (x + sg * .04 * (1 - v), y, wv(x, y, .9))
            s.grid(lg, 2, 3, mat, two=True, share=key('l'))
    else: # sheet, towel, blanket: (width, length)
        W, L = {'sheet': (4.4, 3.4), 'towel': (1.5, 2.2), 'blanket': (3.0, 3.0)}[kind]; nu = {'sheet': 8, 'towel': 3, 'blanket': 6}[kind]
        def sh(u, v): x = (u - .5) * W; y = -(1 - v) * L - .05 * sin(u * 9 + ph1) * (1 - v); return (x, y, (.16 * sin(x * 2.4 + ph1) + .08 * sin(x * 5.3 + ph2)) * min(1, (1 - v) * 1.4) + .10 * (1 - v))
        s.grid(sh, nu, 4, mat, two=True, share=key('q'))
    return s


def canopy(s, at, R_, y0, y1, mats_, n=8, sag=.10, val=.34):
    """parasol: n cloth pieces between ribs, seen from above and below"""
    for i in range(n):
        a0, a1 = 2 * pi * i / n, 2 * pi * (i + 1) / n
        def f(u, v):
            if v < .12: k, y = 1.0, y0 - val * (1 - v / .12)
            else: t = (v - .12) / .88; k = 1 - t; y = y0 + (y1 - y0) * (t ** .82) - sag * sin(pi * u) * sin(pi * min(1, t * 1.15)) * 1.5
            a = a0 + (a1 - a0) * u; c = cos((a1 - a0) / 2) / cos(a - (a0 + a1) / 2) if v >= .12 else cos((a1 - a0) / 2) / cos(a - (a0 + a1) / 2); r_ = R_ * k * c * (1 - .03 * sin(pi * u) * (v < .2)); return np.array(at) + np.array([r_ * cos(a), y, -r_ * sin(a)])
        s.grid(f, 2, 5, mats_[i % len(mats_)], two=True, thick=.012, share='can%d' % (i % len(mats_)), dens=.62)
        s.tube([np.array(at) + np.array([.05 * cos(a0), y1 - .10, -.05 * sin(a0)]), np.array(at) + np.array([R_ * .97 * cos(a0), y0 - .03, -R_ * .97 * sin(a0)])], .022, 'galv', n=4, sw=True, caps=False)
    return s


like('canvas1', 'fab_white', col=(206, 194, 164), grime=.5, dust=.35, layers=(folds(1.0, .04),), sun=.3); like('canvas2', 'fab_white', col=(82, 112, 128), grime=.5, dust=.35, layers=(folds(1.0, .04),), sun=.35); like('canvas3', 'fab_white', col=(150, 78, 60), grime=.5, dust=.35, layers=(folds(1.0, .04),), sun=.35)


def frame_(s, W, D, H1, H2, mat='tubeblue'):
    """market frame out of steel pipe; tins with stones hold it down"""
    for x in (-W / 2, W / 2):
        s.cyl((x, 0, D / 2), (x, H1, D / 2), .075, mat, n=6, share='pole', caps=''); s.cyl((x, 0, -D / 2), (x, H2, -D / 2), .075, mat, n=6, share='pole2', caps=''); s.tube([(x, H1, D / 2), (x, H2, -D / 2)], .065, mat, n=5, share='pr', caps=False); s.lathe((x + (.16 if x < 0 else -.16), 0, D / 2 + .1), [(.24, 0), (.25, .5), (.23, .5), (.22, .42), (0, .44)], 'tinraw', n=8, share='tin')
    for y, z in ((H1, D / 2), (H2, -D / 2), ((H1 + H2) / 2, 0)): s.tube([(-W / 2 - .1, y, z), (W / 2 + .1, y, z)], .065, mat, n=5, share='pb', caps=False)


def roof_(s, W, D, H1, H2, mat, over=.75, nu=8, nv=5, seed=1):
    def f(u, v): t = v; z = D / 2 + over - t * (D + over + .25); y = H1 + .08 + (H2 - H1) * (D / 2 - z) / D - (.16 * sin(pi * min(1, max(0, (D / 2 - z) / D * 1.0))) * (1 + .6 * sin(u * 7 + seed)) if z < D / 2 else (z - D / 2) * .42 + .04 * sin(u * 17)); return ((u - .5) * (W + .5), y, z)
    s.grid(f, nu, nv, mat, two=True, thick=.015, dens=.80)


def market(b):
    st = 'SQ_Market'; crate = Shape(M_, 'crate', 1.15); W, H, D = 1.62, .74, 1.12
    for x in (-1, 1):
        for z in (-1, 1): crate.box((x * (W / 2 - .06), H / 2, z * (D / 2 - .06)), (.11, H, .11), 'slat', skip='y', share='cp', dens=.8)
    for i, y in enumerate((.12, .36, .60)):
        for z in (-1, 1): crate.box((0, y, z * (D / 2 + .012)), (W, .17, .035), 'slat', share='cl%d' % (i % 2))
        for x in (-1, 1): crate.box((x * (W / 2 + .012), y, 0), (.035, .17, D), 'slat', share='cs%d' % (i % 2))
    crate.box((0, .05, 0), (W - .06, .04, D - .06), 'slat', share='cb', dens=.6)
    piles = {n: fruitpile(n, 26) for n in PILES}; few = {n: fruitpile(n, 9) for n in PILES}; mid = {n: fruitpile(n, 15) for n in PILES}
    c0 = M_.unit('crate', ground=0, reach=1); c0.join(crate)
    for i, (n, t) in enumerate((('orange', 'oranges'), ('lime', 'limes'), ('avocado', 'avocados'), ('tomato', 'tomatoes'))): q = Shape(M_); q.join(c0); q.join(piles[n], (0, .50, 0)); b.model('Sq_Crate' + t.capitalize(), {'Crate': Part(q, st)}, 'market', 'fruit crate full of ' + t, collide=[((0, .45, 0), (1.66, .9, 1.16), 0)], kind='wood', tags=['breakable'])
    q = Shape(M_); q.join(c0); q.join(c0, (.1, .76, .05), ry(6)); q.join(c0, (1.75, 0, .2), ry(-14)); q.join(c0, (.62, 1.55, .0), rz(180) @ ry(20)) if False else None; b.model('Sq_CratesEmpty', {'Crates': Part(q, st)}, 'market', 'empty fruit crates', collide=[((0, .75, 0), (1.7, 1.5, 1.2), 0), ((1.75, .37, .2), (1.7, .74, 1.2), -14)], kind='wood', tags=['breakable'])
    low = M_.unit('lowcrate', w=1.1, reach=.6); low.box((0, H / 2, 0), (W, H, D), 'slatbox', skip='Yy', dens=1); lo = low
    ml = M_.unit('melon', ground=-.36, w=1.2, reach=.8); ml.ball((0, 0, 0), (.42, .38, .42), 'melon', n=12, m=7)
    # stall with fruit
    s = M_.unit('stall1', ground=0, w=.9, reach=3); W, D, H1, H2 = 8.6, 5.2, 8.7, 7.5; frame_(s, W, D, H1, H2); s.box((0, 1.98, .85), (8.0, .10, 1.5), 'trestle', rot=rx(14), skip='', dens=.7); s.box((0, 2.72, -.72), (8.0, .10, 1.4), 'trestle', rot=rx(10), dens=.7)
    for x in (-3.6, 0, 3.6): s.box((x, .92, 1.35), (.14, 1.85, .14), 'trestle', skip='Yy', share='tl'); s.box((x, 1.28, -1.2), (.14, 2.6, .14), 'trestle', skip='Yy', share='tl2')
    s.grid(lambda u, v: ((u - .5) * 8.05, .10 + v * 1.62, 1.62 + .05 * sin(u * 23) * (1 - v)), 8, 1, 'skirt', two=True, dens=.7)
    front = ['orange', 'lime', 'tomato', 'avocado', 'orange']; bk = ['potato', 'onion', 'tomato', 'lime']
    for i, n in enumerate(front): T_ = rx(14); p = np.array([-3.2 + 1.6 * i, 2.06, .85]); s.join(lo, tuple(p), T_, (.94, .8, 1)); s.join(mid[n], tuple(p + T_ @ np.array([0, .40, 0])), T_, (.96, 1, 1.02))
    for i, n in enumerate(bk): T_ = rx(10); p = np.array([-2.75 + 1.8 * i, 2.80, -.72]); s.join(lo, tuple(p), T_, (1, .8, 1)); s.join(few[n], tuple(p + T_ @ np.array([0, .40, 0])), T_, (1.02, 1, 1.02))
    for x, z, a in ((-3.2, 2.35, 0), (-2.35, 2.55, 40), (-2.8, 2.95, 80), (2.9, 2.5, 120)): s.join(ml, (x, .37, z), ry(a) @ rx(20))
    s.tube([(2.6, H1 - .25, D / 2), (2.6, 6.3, D / 2)], .015, 'galv', n=4, sw=True); s.lathe((2.6, 6.0, D / 2 + .06), [(0, -.10), (.30, -.10), (.32, -.06), (.32, .04), (.28, .07), (0, .07)], 'white', n=14, axis='z', dens=1.2); s.tube([(2.6, 5.68, D / 2), (2.6, 5.3, D / 2)], .012, 'galv', n=4, sw=True); s.lathe((2.6, 5.0, D / 2), [(0, 0), (.35, .02), (.50, .14), (.48, .14), (.34, .05), (0, .03)], 'steelnew', n=12); [s.tube([(2.6, 5.3, D / 2), (2.6 + .49 * cos(a), 5.13, D / 2 + .49 * sin(a))], .008, 'galv', n=3, sw=True, caps=False) for a in (.5, 2.6, 4.7)]
    sc = Can(200, 200); sc.oval(100, 100, 92, 92, (216, 212, 198, 255)); [sc.line([(100 + 76 * cos(a), 100 + 76 * sin(a)), (100 + 88 * cos(a), 100 + 88 * sin(a))], 3 if i % 5 else 6, (30, 30, 30, 255)) for i, a in enumerate(np.linspace(-pi * 1.25, pi * .25, 26))]; sc.line([(100, 112), (70, 40)], 5, (160, 36, 28, 255)); sc.oval(100, 100, 8, 8, (30, 30, 30, 255)); M_.decal(s, sc.out(), (2.6, 6.0, D / 2 + .13), (1, 0, 0), (0, 1, 0), (.58, .58), depth=.05)
    rf = M_.unit('roof1', reach=1.5); roof_(rf, W, D, H1, H2, 'tarpblue', seed=2); col = [((0, 1.35, .1), (8.1, 2.7, 3.1), 0)] + [((x, 4.2, z), (.2, 8.4, .2), 0) for x in (-4.3, 4.3) for z in (-2.6, 2.6)]
    b.model('Sq_StallFruit', {'Stall': Part(s, st), 'Roof': Part(rf, st)}, 'market', 'fruit stall, front +z. The roof is a patched blue tarpaulin, tins full of stones hold the poles', collide=col, spots={'keeper': (0, 0, -2.0)}, kind='wood', cover=True)
    # second hand clothes
    s = M_.unit('stall2', ground=0, w=.9, reach=3); W, D, H1, H2 = 8.0, 4.8, 8.4, 7.7; frame_(s, W, D, H1, H2, 'galv'); s.box((0, 2.12, .4), (7.0, .12, 2.6), 'trestle', dens=.6); [s.box((x, 1.05, z), (.14, 2.1, .14), 'trestle', skip='Yy', share='tl3') for x in (-3.2, 3.2) for z in (-.7, 1.5)]; s.grid(lambda u, v: ((u - .5) * 7.05, .12 + v * 1.98, 1.74 + .06 * sin(u * 19) * (1 - v)), 8, 1, 'fab_stripe', two=True, dens=.6)
    def heap(u, v): x, z = (u - .5) * 6.6, (.5 - v) * 2.4; e = min(u, 1 - u, v, 1 - v) * 4; return (x, 2.18 + min(1, e) ** .6 * (.50 + .22 * sin(x * 1.7 + 1) + .16 * sin(x * 3.1 - z * 2) + .10 * sin(z * 5 + x)), .4 + z)
    s.grid(heap, 14, 6, 'clothheap'); s.tube([(-W / 2, 6.9, D / 2 - .3), (W / 2, 6.9, D / 2 - .3)], .05, 'galv', n=5, sw=True); gs = [('shirt', 'fab_check'), ('tee', 'fab_mustard'), ('shirt', 'fab_denim'), ('tee', 'fab_red'), ('pants', 'fab_denim'), ('shirt', 'fab_white'), ('tee', 'fab_grey'), ('pants', 'fab_black'), ('shirt', 'fab_green')]
    for i, (k, m) in enumerate(gs): x = -3.4 + i * .85; g = garment(M_, k, m, i); s.join(g, (x, 6.78, D / 2 - .3), ry((-1) ** i * 24 + 62)); s.tube([(x, 7.02, D / 2 - .3), (x, 6.86, D / 2 - .3)], .012, 'galv', n=3, sw=True)
    for i, (k, m) in enumerate((('blanket', 'fab_stripe'), ('blanket', 'fab_red'))): s.join(garment(M_, k, m, 20 + i), (-2.0 + 4.0 * i, 7.5, -D / 2 + .05))
    rf = M_.unit('roof2', reach=1.5); roof_(rf, W, D, H1, H2, 'tarpgreen', seed=5); b.model('Sq_StallClothes', {'Stall': Part(s, st), 'Roof': Part(rf, st)}, 'market', 'second hand clothes: a heap on the table, shirts on a pipe, blankets as back wall', collide=[((0, 1.4, .4), (7.0, 2.8, 2.6), 0)] + [((x, 4.2, z), (.2, 8.4, .2), 0) for x in (-4, 4) for z in (-2.4, 2.4)], spots={'keeper': (0, 0, -1.8)}, kind='cloth', cover=True)
    # shut stall: everything under one tarp, tied down
    s = M_.unit('stall3', ground=0, w=.85, reach=2)
    def lump(u, v):
        a = -pi + 2 * pi * u; hx, hz = 3.5, 1.75; k = 1 / max(abs(cos(a)) ** 6 + abs(sin(a)) ** 6, 1e-9) ** (1 / 6); X, Z = hx * k * cos(a), -hz * k * sin(a)
        if v < .62: t = v / .62; y = 3.35 * t; o = 1 + .05 * (1 - t) + .025 * sin(a * 9 + 3 * t) * (1 - t) - .05 * exp_(-((t - .38) / .05) ** 2); return (X * o, y, Z * o)
        t = (v - .62) / .38; return (X * (1 - t), 3.35 + .55 * sin(t * pi / 2) + .16 * sin(X * 1.3) * (1 - t) * t * 3, Z * (1 - t))
    s.grid(lump, 24, 7, 'tarpgreen', dens=.62); s.tube([tuple(np.array(lump(i / 24, .236)) * np.array([1.012, 1, 1.02])) for i in range(24)], .045, 'ropegrey2', n=5, closed=True, sw=True); [s.tube([(x, 7.2, z), (x, 0, z)], .065, 'galv', n=5, share='pp', caps=False) for x in (-3.9, 3.9) for z in (-2.0, 2.0)]; [s.tube([(-3.9, 7.2, z), (3.9, 7.2, z)], .06, 'galv', n=5, share='pq', caps=False) for z in (-2.0, 2.0)]; s.join(c0, (4.6, 0, .6), ry(12)); s.join(c0, (4.65, .76, .55), ry(3))
    b.model('Sq_StallShut', {'Stall': Part(s, st)}, 'market', 'a stall that did not open today: goods under a tied tarpaulin, 3.9 high', collide=[((0, 1.9, 0), (7.0, 3.8, 3.5), 0), ((4.6, .75, .6), (1.7, 1.5, 1.2), 12)], kind='cloth', cover=True)
    cart(b, st); cafe(b, st); washing(b, st)
    return [M_]


def exp_(x): return math.exp(max(-60, x))


add('ropegrey2', col=(134, 124, 100), rough=.9, grime=.3, drip=0, dust=0)


def m_heap(g):
    """second hand clothes thrown on each other"""
    p = g.p.copy(); w = np.stack([g.noise(1.4, 3, 3) - .5, np.zeros(g.size, F), g.noise(1.4, 3, 4) - .5], 1) * 1.1; g2 = g.p; g.p = (g2 * np.array([1, .3, 1.5], F) + w).astype(F); d, c = g.cells(1.05, 5); e = g.seams(1.05, 5); g.p = g2; pal = np.array([lin(np.array(q, F) / 255) for q in list(FAB.values())[:8] + [(150, 140, 120), (96, 70, 60)]]); B = pal[(c * 997).astype(int) % len(pal)].copy(); f = g.noise(2.6, 4, 7, (1, .5, 1)); st_ = ((c * 31) % 1 > .72) & (((g.p[:, 0] + g.p[:, 2] * .4) * 5) % 1 < .5); B[st_] *= .55; B = B * (.62 + .76 * f)[:, None] * (.42 + .58 * step(e, .0, .22))[:, None]; h, _, _, _ = g.photo('cotton_jersey', 1.0, 'p'); return B * (.5 + .5 * g.ao)[:, None], np.full(g.size, .94, F), (f - .5) * .09 + .05 * step(e, 0, .25), None


T['clothheap'] = m_heap


def cart(b, st):
    """corn cart: white paint, two bicycle wheels, kettle, gas bottle, parasol"""
    s = M_.unit('cart', ground=0, w=1.0, reach=2); W, D = 4.4, 2.3
    s.box((0, 2.25, 0), (W, 1.75, D), 'cartwhite', bev=.05, skip='Y'); s.box((0, 3.15, 0), (W + .3, .10, D + .24), 'steelnew', bev=.02); s.box((0, 1.02, 0), (W - .2, .08, D - .2), 'cartwhite', skip=''); [s.cyl((x, .16, z), (x, 1.0, z), .05, 'galv', n=6, sw=True) for x in (1.95,) for z in (-.9, .9)]; [s.lathe((1.95, .17, z), [(0, -.05), (.17, -.05), (.17, .05), (0, .05)], 'rubber', n=12, axis='x', sw=True) for z in (-.9, .9)]
    s.tube([(-W / 2, 2.9, -.9), (-W / 2 - .8, 3.0, -.9), (-W / 2 - .8, 3.0, .9), (-W / 2, 2.9, .9)], .055, 'galv', n=6, sw=True); s.lathe((-1.15, 3.2, -.05), [(.66, 0), (.70, .04), (.70, 1.05), (.74, 1.08), (.74, 1.14), (.70, 1.16)], 'kettle', n=18); s.lathe((-1.15, 4.36, -.05), [(.72, 0), (.70, .05), (.20, .16), (.06, .17), (.06, .26), (0, .27)], 'kettle', n=18)
    for x, m, h in ((.15, 'jar1', .46), (.45, 'jar2', .46), (.15, 'jar3', .38)): s.lathe((x, 3.2, .75 if h > .4 else .35), [(.12, 0), (.13, .03), (.13, h - .10), (.09, h - .04), (.09, h), (0, h)], m, n=10, sw=True)
    s.lathe((-1.1, 1.06, .1), [(.36, 0), (.40, .06), (.40, 1.0), (.30, 1.20), (.14, 1.26), (.14, 1.40), (0, 1.40)], 'gasgrey', n=14) if False else None; s.tube([(1.85, 3.2, 0), (1.85, 8.3, 0)], .055, 'galv', n=6, share='par', caps=False)
    c = Can(560, 220, seed=4); 
    for x0, a in ((150, -.32), (330, .22)):
        R_ = lambda u, v: (x0 + u * cos(a) - v * sin(a), 112 + u * sin(a) + v * cos(a)); c.poly([R_(110 * cos(t), 30 * sin(t) * (1 - .25 * cos(t))) for t in np.linspace(0, 2 * pi, 40)], (214, 170, 62, 255)); [c.oval(*R_(-96 + 14.5 * i, -21 + 10.5 * j), 5.4, 4.4, (232, 196, 92, 255)) for i in range(14) for j in range(5)]; c.poly([R_(-60, 8), R_(-130, 44), R_(-20, 40), R_(70, 26)], (92, 124, 58, 255)); c.poly([R_(-66, -8), R_(-128, -40), R_(-10, -38), R_(60, -26)], (108, 142, 66, 255))
    c.rough(.30, .03); M_.decal(s, c.out(), (0, 2.28, D / 2), (1, 0, 0), (0, 1, 0), (3.5, 1.38), depth=.03, rough=.6); M_.decal(s, c.out(), (0, 2.28, -D / 2), (-1, 0, 0), (0, 1, 0), (3.5, 1.38), depth=.03, rough=.6)
    w = M_.unit('cwheel', w=1.0, reach=.5); w.tube([(.98 * cos(a), .98 * sin(a), 0) for a in [2 * pi * i / 24 for i in range(24)]], .062, 'rubber', n=5, closed=True, sw=True); w.tube([(.90 * cos(a), .90 * sin(a), 0) for a in [2 * pi * i / 24 for i in range(24)]], .03, 'galv', n=4, closed=True, sw=True); w.cyl((0, 0, -.12), (0, 0, .12), .07, 'galv', n=8, sw=True); [w.tube([(.06 * cos(a), .06 * sin(a), 0), (.90 * cos(a), .90 * sin(a), 0)], .011, 'galv', n=3, sw=True, caps=False) for a in [2 * pi * i / 12 for i in range(12)]]
    wh = Shape(M_); [wh.join(w, (-.75, 1.04, z)) for z in (-D / 2 - .14, D / 2 + .14)]; g = Shape(M_); X0, X1 = -.2, 1.65; g.box(((X0 + X1) / 2 + .1, 3.75, -.12), (X1 - X0, 1.06, 1.5), 'white', skip='yY', sw=True); fr = Shape(M_); [s.box((x, 3.75, z), (.05, 1.06, .05), 'steelnew', sw=True) for x in (X0 + .1, X1 + .1) for z in (-.87, .63)]; s.box(((X0 + X1) / 2 + .1, 4.30, -.12), (X1 - X0 + .1, .05, 1.6), 'steelnew', bev=.01)
    cob = Shape(M_, 'cob'); cob.lathe((0, 0, 0), [(.03, -.36), (.12, -.30), (.125, .10), (.07, .32), (0, .36)], 'cob', n=8, axis='x', share='cob')
    for i in range(9): s.join(cob, (.35 + (i % 5) * .30 - (.15 if i > 4 else 0), 3.32 + .20 * (i > 4), -.15 + .1 * (i % 2)), ry(84 + (i * 7) % 13))
    u = M_.unit('parasol1', reach=1.5); canopy(u, (1.85 - 1.2, 0, 0), 3.4, 7.15, 8.45, ['canvas1', 'canvas2']); s.tube([(1.85, 8.3, 0), (.65, 8.42, 0)], .045, 'galv', n=5, sw=True)
    b.model('Sq_FoodCart', {'Cart': Part(s, st), 'Wheels': Part(wh, st), 'Glass': Part(g, None, color=(196, 210, 206), clear=.72, material='Glass', rough=.05), 'Parasol': Part(u, st)}, 'market', 'corn cart with kettle, front +z', collide=[((0, 1.9, 0), (4.5, 3.8, 2.6), 0), ((1.85, 5.5, 0), (.2, 5, .2), 0)], spots={'steam': (-1.15, 4.7, -.05), 'keeper': (0, 0, -2.2)}, hinges={'Wheels': {'at': [-.75, 1.04, 0], 'axis': 'z', 'free': True}}, kind='metal', cover=True)


like('cartwhite', 'white', col=(204, 200, 188), rust=.20, foot=0, drip=.4); add('kettle', col=(150, 150, 146), rough=.30, rust=.05, grime=.7, drip=.5, dust=.1, layers=(scuffs(.7, (190, 190, 186)),)); add('jar1', col=(176, 60, 34), rough=.25, grime=.2, drip=0, dust=0); add('jar2', col=(206, 176, 88), rough=.25, grime=.2, drip=0, dust=0); add('jar3', col=(196, 190, 176), rough=.3, grime=.2, drip=0, dust=0); add('gasgrey', col=(120, 128, 126), rough=.5, rust=.4, wear=.4, grime=.5, drip=.3, dust=.2)
add('cob', col=(214, 176, 72), rough=.5, grime=.3, drip=0, dust=0, layers=(lambda g, B, R, H, M: (lambda d: (B * (.6 + .5 * d)[:, None], R, H + .02 * d, M))(np.abs(np.sin(g.q[:, 0] * pi / .055) * np.sin(g.q[:, 1] * pi / .055)) ** .5),))


def cafe(b, st):
    ft, fc = ph.field(M_, 'ctable', 200, 'outdoor_table_chair_set_01', 'outdoor_table_chair_set_01_table'), ph.field(M_, 'cchair', 200, 'outdoor_table_chair_set_01', 'outdoor_table_chair_set_01_chair'); t = ph.shape(M_, 'cafe_table', ft, 1.0, zero='foot'); c = ph.shape(M_, 'cafe_chair', fc, 1.0, zero='foot'); t.reach = c.reach = 1.2; M_.units['ctable_'], M_.units['cchair_'] = t, c; lo, hi = t.bounds()
    b.model('Sq_CafeTable', {'Table': Part(t, st)}, 'cafe', 'folding table', collide=[((0, hi[1] / 2, 0), (hi[0] - lo[0], hi[1], hi[2] - lo[2]), 0)], spots={'top': (0, float(hi[1]), 0)}, kind='wood', tags=['breakable']); b.model('Sq_CafeChair', {'Chair': Part(c, st)}, 'cafe', 'folding chair', collide=[((0, .8, 0), (1.5, 1.6, 1.5), 0)], kind='wood', tags=['breakable'])
    s = M_.unit('parasol2', ground=0, reach=2); s.lathe((0, 0, 0), [(.80, 0), (.82, .06), (.80, .26), (.72, .32), (.14, .36), (.12, .70), (0, .70)], 'concrete', n=16, sym=2); s.cyl((0, .3, 0), (0, 8.35, 0), .065, 'woodgrey', n=7, caps='b', share='pp2'); canopy(s, (0, 0, 0), 3.6, 6.9, 8.2, ['canvas1', 'canvas3']); s.ball((0, 8.38, 0), .10, 'wood', n=7, m=5, sw=True); b.model('Sq_Parasol', {'Parasol': Part(s, st)}, 'cafe', 'two colours, bleached by the sun', collide=[((0, 4, 0), (.2, 8, .2), 0), ((0, .2, 0), (1.5, .4, 1.5), 0)], kind='cloth')
    s = M_.unit('cups', ground=0, w=1.8, reach=.5, sc=.4)
    for x, z, a in ((-.36, .12, 20), (.34, -.16, 200)): s.lathe((x, 0, z), [(.12, .0), (.24, .03), (.25, .045), (.12, .03), (0, .03)], 'china', n=14, share='sau'); s.lathe((x, .035, z), [(.075, 0), (.085, .01), (.13, .15), (.135, .17), (.12, .17), (.115, .14), (0, .135)], 'china', n=12, share='cup'); s.lathe((x, .035, z), [(.115, .142), (0, .143)], 'coffee2', n=12, sw=True); d = ry(a) @ np.array([.13, 0, 0]); s.tube([(x + d[0], .16, z + d[2]), (x + d[0] * 1.62, .15, z + d[2] * 1.62), (x + d[0] * 1.5, .07, z + d[2] * 1.5), (x + d[0] * .92, .075, z + d[2] * .92)], .014, 'china', n=5, sw=True)
    s.box((.02, .13, .36), (.22, .26, .12), 'steelnew', bev=.02, sw=True); s.box((.02, .27, .36), (.18, .08, .05), 'china', sw=True); s.lathe((.30, 0, .36), [(.08, 0), (.085, .16), (.05, .20), (.03, .26), (0, .26)], 'china', n=10, sw=True); b.model('Sq_Cups', {'Cups': Part(s, st)}, 'cafe', 'two coffee cups, napkins, sugar', kind='glass', tags=['breakable'])


add('china', col=(212, 206, 192), rough=.22, grime=.35, drip=0, dust=0, big=.05, fine=.0003, layers=(bands(1, .188, .012, (52, 76, 108), .002),)); add('coffee2', col=(40, 24, 14), rough=.1, grime=0, drip=0, dust=0)


def washing(b, st):
    def line(name, L, items, note, posts=False):
        s = Shape(M_); y = lambda x: -.55 * (1 - (2 * x / L) ** 2) * L / 14; s.tube([(x, y(x), 0) for x in np.linspace(-L / 2, L / 2, 11)], .02, 'ropegrey2', n=4, sw=True, caps=False); x = -L / 2 + .9
        for i, (k, m, w) in enumerate(items): x += w / 2; g = garment(M_, k, m, i * 3 + len(name)); s.join(g, (x, y(x) + .02, 0)); [s.box((x + sg * min(.45, w * .3), y(x + sg * min(.45, w * .3)) + .04, 0), (.05, .16, .07), 'slat', sw=True) for sg in (-1, 1)]; x += w / 2 + .22
        M_.units[name] = s; b.model('Sq_' + name, {'Wash': Part(s, st)}, 'market', note, pivot='middle between both hooks', kind='cloth')
    line('WashLine12', 12, [('shirt', 'fab_white', 1.9), ('towel', 'fab_stripe', 1.5), ('pants', 'fab_denim', 1.2), ('tee', 'fab_red', 1.7), ('shirt', 'fab_check', 1.9)], 'washing line across a lane, 12 long, hooks at x -6 and 6'); line('WashLineSheets', 14, [('sheet', 'fab_white', 4.4), ('sheet', 'fab_stripe', 4.4), ('towel', 'fab_mustard', 1.5)], 'bed sheets, 14 long: nobody sees through them')


# ================================================================ kiosk, bus stop, lamps, scooter
S_ = Atlas('SQ_Street', 1024, seed=111, rsize=512)
like('kioskgreen', 'green', col=(48, 84, 70), rust=.24, drip=.45, foot=.6, sun=.12, layers=(scuffs(.4, (120, 140, 124)),)); add('kioskin', col=(120, 122, 108), rough=.6, rust=.15, grime=.5, drip=.2, dust=0); add('newsprint', col=(196, 190, 172), rough=.9, grime=.3, drip=0, dust=.1, layers=(grooves(1, .030, .010, .004, .4),))
like('busblue', 'blue', col=(62, 92, 116), drip=.5, foot=.6); add('corru', col=(150, 154, 152), rough=.5, rust=.36, wear=.1, grime=.5, drip=.5, dust=.4, layers=(ribs(0, .36, .05, dark=.3),)); add('benchplank', col=(124, 92, 60), rough=.7, photo='rough_wood', tile=2.2, pmix=.9, bump=.012, wear=.5, wearcol=(160, 134, 100), grime=.4, drip=0, dust=.2)
add('scoot', col=(206, 200, 184), rough=.30, wear=.45, wearcol=(112, 108, 100), weard=.022, grime=.45, drip=.15, dust=.3, foot=.55, big=.06, speck=.03, fine=.0004, sc=1) if False else add('scoot', col=(206, 200, 184), rough=.30, wear=.40, wearcol=(112, 108, 100), weard=.020, grime=.45, drip=.15, dust=.28, foot=.50, big=.06, speck=.03, fine=.0004, layers=(scuffs(.5, (150, 146, 136)),))
add('seatvinyl', col=(36, 34, 34), rough=.55, wear=.4, wearcol=(80, 74, 68), weard=.03, grime=.3, drip=0, dust=.35, photo='brown_leather', tile=1.2, pmix=.3, bump=.004); add('tyre', col=(30, 30, 30), rough=.85, grime=.3, drip=0, dust=.35, layers=(lambda g, B, R, H, M: (lambda k: (B * (1 - .5 * k)[:, None], R, H - .02 * k, M))(step(np.abs(((np.arctan2(g.p[:, 1], g.p[:, 2]) * 11 + np.abs(g.p[:, 0]) * 9) % 1) - .5), .30, .36) * (np.hypot(g.p[:, 1], g.p[:, 2]) > .70)),)); add('alloy', col=(150, 150, 146), rough=.4, rust=.15, wear=.3, grime=.7, drip=0, dust=.2); add('engine', col=(92, 92, 90), rough=.5, rust=.2, grime=.9, drip=0, dust=.2, layers=(grooves(1, .07, .02, .02, .5),)); add('chrome', col=(150, 152, 152), rough=.2, rust=.18, grime=.4, drip=0, dust=.1); add('redglass', col=(140, 24, 18), rough=.12, grime=.2, drip=0, dust=0); add('amberglass', col=(196, 110, 30), rough=.12, grime=.2, drip=0, dust=0); add('headglass', col=(196, 200, 198), rough=.1, grime=.2, drip=0, dust=0); add('plate', col=(196, 194, 180), rough=.4, grime=.5, drip=.2, dust=.1); add('postergrey', col=(170, 162, 146), rough=.8, grime=.5, drip=.5, dust=0)


def covers():
    """fronts of magazines: colour, a picture without a face, rows of strokes as title"""
    out = []; r = random.Random(12); pal = [((172, 44, 38), (230, 206, 120)), ((36, 74, 110), (226, 224, 210)), ((214, 176, 60), (40, 40, 44)), ((60, 110, 84), (232, 226, 204)), ((112, 58, 104), (234, 220, 226)), ((206, 106, 44), (244, 236, 214)), ((50, 50, 56), (206, 70, 48)), ((130, 160, 170), (40, 48, 60))]
    for i, (a, b) in enumerate(pal):
        c = Can(100, 132, (*a, 255), seed=40 + i); c.rect(6, 30, 88, 70, tuple(int(q * .7) for q in a) + (255,)); c.typed(8, 24, 82, 19, (*b, 255), .62)
        if i % 4 == 0: c.poly([(6, 100), (30, 56), (46, 78), (66, 44), (94, 100)], (58, 70, 74, 255)); c.oval(74, 44, 9, 9, (*b, 255))
        elif i % 4 == 1: c.poly([(12, 88), (18, 72), (34, 70), (44, 58), (70, 58), (80, 72), (90, 76), (90, 88)], (*b, 255)); c.oval(30, 89, 8, 8, (24, 24, 26, 255)); c.oval(74, 89, 8, 8, (24, 24, 26, 255))
        elif i % 4 == 2: c.oval(50, 68, 24, 24, (232, 230, 220, 255)); [c.poly([(50 + 9 * cos(t + q * 2 * pi / 5 + .3), 68 + 9 * sin(t + q * 2 * pi / 5 + .3)) for q in range(5)], (30, 30, 32, 255)) for t in (0,)]; [c.oval(50 + 21 * cos(t), 68 + 21 * sin(t), 5, 5, (30, 30, 32, 255)) for t in [2 * pi * q / 5 for q in range(5)]]
        else: c.oval(50, 74, 34, 17, (90, 60, 40, 255)); c.oval(50, 72, 28, 12, (196, 120, 50, 255)); [c.oval(50 + r.uniform(-20, 20), 72 + r.uniform(-7, 7), 3.4, 3, (120, 150, 60, 255)) for _ in range(9)]
        c.rows(8, 110, 84, 3, 8.5, 5.6, (*b, 235)); q = c.out(); q[..., :3] *= (.82 + .25 * noise2(132, 100, 30, i))[..., None]; out.append(q)
    return out


def kiosk(b):
    W, D, H = 6.4, 3.9, 8.3; s = S_.unit('kiosk', ground=0, w=.95, reach=3); T0 = .10
    s.box((0, .10, 0), (W + .1, .20, D + .1), 'concpost2', skip='y', dens=.6); s.box((0, H / 2, -D / 2 + T0 / 2), (W, H - .2, T0), 'kioskgreen', skip='', dens=.75, mats={'Z': 'kioskin'}); [s.box((sg * (W / 2 - T0 / 2), H / 2, 0), (T0, H - .2, D), 'kioskgreen', share='ks', dens=.85, mats={'xX'[sg < 0] if False else ('x' if sg > 0 else 'X'): 'kioskin'}) for sg in (-1, 1)]
    s.box((0, 1.55, D / 2 - T0 / 2), (W - .2, 2.7, T0), 'kioskgreen', dens=.9); s.box((0, 2.98, D / 2 + .06), (W + .1, .12, 1.0), 'steel', bev=.02); s.box((0, 7.25, D / 2 - T0 / 2), (W - .2, 1.8, T0), 'kioskgreen', dens=.8); s.box((0, H + .02, .15), (W + .7, .22, D + .9), 'kioskgreen', bev=.04, dens=.6); s.box((0, H + .24, .15), (W - .6, .26, D - .4), 'kioskgreen', bev=.04, skip='y', dens=.5)
    for x in (-W / 2, W / 2):
        for z in (-D / 2, D / 2): s.box((x, H / 2, z), (.20, H - .1, .20), 'kioskgreen', bev=.03, skip='Yy', share='kp')
    for sg in (-1, 1): [s.box((sg * (W / 2 + .02), y, 0), (.05, .10, D - .3), 'kioskgreen', skip='', share='kr', dens=.7) for y in (.9, 7.3)]
    cv = covers(); f = [S_.pic('cov%d' % i, 100, lin(q[..., :3]), None, np.full(q.shape[:2], .42, F), py=132) for i, q in enumerate(cv)]; r = random.Random(3)
    def mag(at, rot, w=.62, k=None): m = Shape(S_); h = w * 1.32; m.grid(lambda u, v: ((u - .5) * w, (v - .5) * h, .03 * (u - .2) ** 2), 1, 1, '', chart=f[k if k is not None else r.randrange(8)]); s.join(m, at, rot)
    for sg in (-1, 1): # both side walls: two wires with papers on pegs
        for j, y in enumerate((5.9, 4.35, 2.8)):
            s.tube([(sg * (W / 2 + .07), y + .40, -D / 2 + .2), (sg * (W / 2 + .07), y + .40, D / 2 - .2)], .012, 'galv', n=3, sw=True, caps=False)
            for i in range(4): z = -1.32 + i * .88 + r.uniform(-.05, .05); mag((sg * (W / 2 + .085), y, z), ry(90 * sg) @ rz(r.uniform(-2.5, 2.5)), .74); s.box((sg * (W / 2 + .10), y + .46, z), (.05, .14, .05), 'slat2', sw=True)
    for j, (z, y) in enumerate(((D / 2 - .10, 3.10), (D / 2 + .32, 3.06))):
        for i in range(7): x = -2.6 + i * .87; h_ = .10 + .09 * r.random(); s.box((x, y + h_ / 2, z), (.66, h_, .42 if j else .5), 'newsprint', skip='y', share='stk'); mag((x, y + h_ + .006, z), rx(-90) @ rz(r.uniform(-4, 4)), .40 if j else .46)
    for y in (4.6, 5.7): s.box((0, y, -D / 2 + .42), (W - .5, .06, .62), 'kioskin', dens=.5, share='shf'); [mag((-2.55 + i * .85, y + .46, -D / 2 + .36), rx(-8), .62) for i in range(7)]
    h = S_.unit('hatch', w=.9, reach=1.5); L = 3.05; h.box((0, 0, L / 2), (W - .3, .07, L), 'kioskgreen', bev=.015, mats={'y': 'kioskin'}, dens=.85); [h.box((x, -.06, L / 2), (.08, .08, L - .2), 'kioskin', skip='Y', sw=True) for x in (-2.6, 0, 2.6)]; hh = Shape(S_); P = (0, 6.36, D / 2 + .02); hh.join(h, P, rx(-14)); [s.tube([(x, 5.3, D / 2 + .05), (x, 6.36 + sin(radians(14)) * 2.2 - .06, D / 2 + 2.12)], .035, 'galv', n=5, sw=True) for x in (-2.95, 2.95)]
    n = Can(420, 60, ss=3, seed=9); fo = ImageFont.truetype('/usr/share/fonts/truetype/liberation/LiberationSans-Bold.ttf', 40 * 3); x = 24 * 3   # painted by hand with a stencil, half of it is gone (SIL Open Font License)
    for ch in 'NEWSPAPERS': n.d.text((x, 31 * 3), ch, fill=(214, 206, 176, 240), font=fo, anchor='lm'); x += fo.getlength(ch) + 9 * 3
    n.rough(.42, .04); S_.decal(s, n.out(), (0, 7.45, D / 2), (1, 0, 0), (0, 1, 0), (4.4, .62), depth=.05, rough=.6)
    b.model('Sq_Kiosk', {'Kiosk': Part(s, 'SQ_Street'), 'Hatch': Part(hh, 'SQ_Street')}, 'street', 'paper stand, front +z, papers on both sides. The sign on top is half gone', collide=[((0, 1.6, 0), (6.4, 3.2, 4.6), 0), ((0, 5.7, -1.8), (6.4, 5.4, .3), 0), ((-3.15, 5.7, 0), (.3, 5.4, 3.9), 0), ((3.15, 5.7, 0), (.3, 5.4, 3.9), 0), ((0, 8.4, .15), (7.1, .6, 4.8), 0)], hinges={'Hatch': {'at': list(P), 'axis': 'x', 'open': 0, 'closed': 104}}, spots={'keeper': (0, .2, -.4)}, kind='metal', cover=True)


like('concpost2', 'concrete'); add('slat2', col=(170, 140, 100), rough=.8, grime=.3, drip=0, dust=0)


def busstop(b):
    s = S_.unit('bus', ground=0, w=.9, reach=3); W, D, H = 9.0, 3.1, 7.9
    for x in (-W / 2 + .25, 0, W / 2 - .25): s.box((x, H / 2, -D / 2 + .15), (.24, H, .24), 'busblue', bev=.03, skip='Yy', share='bp'); s.box((x, H - .20, .0), (.18, .22, D + .3), 'busblue', skip='', rot=rx(-4), share='ba'); s.box((x, .06, -D / 2 + .15), (.6, .12, .6), 'steel', bev=.02, skip='y', share='bf')
    s.box((0, H + .02, .10), (W + .5, .10, D + .9), 'corru', rot=rx(-4), dens=.8); s.box((0, H + .02, .10 + D / 2 + .44), (W + .5, .40, .06), 'busblue', rot=rx(-4), dens=.8)
    s.box((0, 1.42, -D / 2 + .85), (W - 1.2, .12, .34), 'benchplank', bev=.015, share='bs1'); s.box((0, 1.42, -D / 2 + 1.23), (W - 1.2, .12, .34), 'benchplank', bev=.015, share='bs2'); s.box((0, 2.35, -D / 2 + .42), (W - 1.2, .30, .10), 'benchplank', bev=.015, share='bs3'); [s.box((x, .72, -D / 2 + 1.0), (.14, 1.40, .70), 'busblue', skip='Yy', share='bl') for x in (-3.4, 0, 3.4)]
    s.box((W / 2 - .16, 3.7, .15), (.12, 5.0, 2.3), 'busblue', bev=.02, dens=.8); p = paper(230, 380, (196, 182, 150), 41, .9, (('y', .5),), .8); c = Can(230, 380, seed=42); c.rect(14, 16, 202, 210, (150, 70, 50, 235)); c.poly([(14, 226), (14, 150), (70, 90), (110, 130), (160, 60), (216, 130), (216, 226)], (60, 84, 92, 235)); c.oval(168, 62, 24, 24, (222, 178, 90, 235)); c.typed(18, 270, 190, 32, (52, 48, 46, 230)); c.rows(18, 300, 190, 4, 16, 9, (70, 66, 62, 210)); q = over(p, c.out()); t = noise2(380, 230, 60, 44) + np.mgrid[0:380, 0:230][1] / 230 * .5; q[..., 3] = np.clip((.98 - t) / .02, 0, 1) if False else np.clip((t - .42) / .02, 0, 1); q[..., :3] = np.clip(q[..., :3] * .95 + .02, 0, 1); [S_.decal(s, q, (W / 2 - .16 + sg * .06, 3.9, .15), (0, 0, -sg), (0, 1, 0), (1.9, 3.14), depth=.03, rough=.75) for sg in (-1, 1)]
    s.cyl((-W / 2 - .9, 0, D / 2 + .2), (-W / 2 - .9, 8.6, D / 2 + .2), .085, 'galv', n=8, caps='b', dens=.6); g = Can(240, 240); g.oval(120, 120, 118, 118, (206, 204, 194, 255)); g.oval(120, 120, 108, 108, (46, 82, 116, 255)); g.rect(62, 74, 116, 84, (212, 210, 200, 255), None, 14); g.rect(74, 86, 92, 34, (46, 82, 116, 255), None, 4); g.oval(88, 160, 12, 12, (212, 210, 200, 255)); g.oval(152, 160, 12, 12, (212, 210, 200, 255)); g.rect(74, 134, 14, 8, (46, 82, 116, 255)); g.rect(152, 134, 14, 8, (46, 82, 116, 255)); S_shape = [(-W / 2 - .9 + .62 * cos(a), 8.0 + .62 * sin(a)) for a in [2 * pi * i / 20 for i in range(20)]]; s.prism(S_shape, D / 2 + .26, D / 2 + .31, 'steel'); [S_.decal(s, g.out(), (-W / 2 - .9, 8.0, D / 2 + z), (sg, 0, 0), (0, 1, 0), (1.22, 1.22), depth=.02, rough=.45) for sg, z in ((1, .31), (-1, .26))]
    b.model('Sq_BusStop', {'Stop': Part(s, 'SQ_Street')}, 'street', 'bus stop, front +z, torn poster on the side wall', collide=[((0, .8, -.6), (7.8, 1.6, .9), 0), ((W / 2 - .16, 3.7, .15), (.14, 5, 2.3), 0), ((0, H, .1), (9.5, .3, 4), 0), ((-W / 2 - .9, 4.3, D / 2 + .2), (.2, 8.6, .2), 0)] + [((x, 4, -D / 2 + .15), (.26, 8, .26), 0) for x in (-W / 2 + .25, 0, W / 2 - .25)], spots={'sit1': (-2.4, 1.48, -.5), 'sit2': (0, 1.48, -.5), 'sit3': (2.4, 1.48, -.5)}, kind='metal', cover=True)


def lamps(b):
    f1, f2 = ph.field(S_, 'lp', 300, 'street_lamp_01', tone=(1.1, 1.25, 1.12)), ph.field(S_, 'lw', 240, 'street_lamp_02', tone=(1.1, 1.25, 1.12)); st = 'SQ_Street'; warm = dict(color=(255, 214, 160), material='Glass', rough=.3)
    for n, file, fc, K, note, piv, z in (('Sq_LampPost', 'lamp_post', f1, 1.0, 'old iron lamp of the square. Glass 0.6 clear, Bulb becomes Neon at night', 'foot, middle', 0), ('Sq_LampWall', 'lamp_wall', f2, .78, 'the same lamp on an arm for a house wall', 'wall, foot of the arm', 0)):
        p = S_.units[n] = ph.shape(S_, file, fc, K, drop=['glass', 'bulb']); p.reach = 1.2; g = ph.shape(S_, file, fc, K, only=['glass']); u = ph.shape(S_, file, fc, K, only=['bulb']); lo, hi = u.bounds(); c = (lo + hi) / 2; b.model(n, {'Lamp': Part(p, st), 'Glass': Part(g, None, color=(206, 212, 204), clear=.6, material='Glass', rough=.1), 'Bulb': Part(u, None, color=(236, 226, 200), material='SmoothPlastic', rough=.2)}, 'street', note, pivot=piv, lights=[{'at': r4_(c), 'kind': 'Point', 'color': [255, 206, 146], 'range': 26, 'when': 'night'}], collide=[((0, 5.5, 0), (.6, 11, .6), 0)] if n.endswith('Post') else (), kind='metal', tags=['breakable'])


def scooter(b):
    """old step through scooter, looks along -z; paint is pale so that one tint makes another scooter"""
    s = S_.unit('sbody', ground=0, w=1.25, reach=1.6, sc=.7); rr = lambda w, h, r_, n=2: round_poly([(-w / 2, -h / 2), (w / 2, -h / 2), (w / 2, h / 2), (-w / 2, h / 2)], r_, n)
    def shield(u, v): x = (u - .5) * (1.42 - .55 * max(0, v - .35) ** 1.2 - .30 * max(0, .25 - v)); y = .98 + v * 2.05; z = -1.02 - .42 * v + .42 * (abs(u - .5) * 2) ** 2.2 * (1 - .4 * v) + (.42 * (1 - v / .22) ** 2 if v < .22 else 0); return (x, y, z)
    s.grid(lambda u, v: shield(1 - u, v), 8, 8, 'scoot', two=True, thick=.05, back='scoot'); s.loft([ring(rr(w, h, .06), (0, y, z)) for w, h, y, z in ((.98, .14, .95, -.72), (1.12, .16, .93, -.55), (1.14, .16, .93, .55), (.98, .16, .97, .80))], 'rubber', caps='ab')
    s.loft([ring(rr(w, h, r_), (0, y, z), rx(t)) for w, h, y, z, r_, t in ((.78, .95, 1.42, .52, .14, 0), (.98, 1.28, 1.60, .85, .22, 0), (1.06, 1.24, 1.72, 1.45, .26, -4), (.98, 1.02, 1.92, 2.15, .26, -8), (.74, .66, 2.14, 2.70, .20, -12), (.42, .36, 2.24, 2.96, .12, -14))], 'scoot', caps='ab')
    s.loft([ring(rr(w, h, r_), (0, y, z), rx(t)) for w, h, y, z, r_, t in ((.52, .16, 2.34, .42, .06, 0), (.74, .26, 2.40, .62, .10, 0), (.80, .26, 2.40, 1.30, .10, -2), (.84, .34, 2.52, 1.62, .12, -6), (.78, .30, 2.60, 2.30, .12, -6), (.56, .18, 2.62, 2.58, .07, -8))], 'seatvinyl', caps='ab')
    s.box((0, 2.18, 3.02), (.42, .22, .10), 'redglass', bev=.03, sw=True); [s.box((sg * .42, 2.12, 2.86), (.20, .13, .13), 'amberglass', bev=.03, sw=True) for sg in (-1, 1)]; s.box((0, 1.66, 2.98), (.62, .40, .02), 'plate', rot=rx(12), dens=1.2); s.box((0, 1.74, 2.90), (.10, .5, .10), 'black', rot=rx(14), sw=True)
    s.soft((-.40, .86, 1.75), (.46, .62, 1.30), 'engine', n=(3, 3, 4), p=6); s.cyl((-.66, .86, 1.45), (-.40, .86, 1.45), .33, 'engine', n=12, bev=.05, caps='a'); s.tube(bez([(.20, .75, .9), (.42, .62, 1.3), (.50, .74, 1.7)], 3), .07, 'chrome', n=6, sw=True); s.lathe((.52, .78, 1.65), [(.05, 0), (.17, .10), (.19, .9), (.14, 1.05), (.05, 1.08), (.045, 1.2), (0, 1.2)], 'chrome', n=10, rot=rx(80)); s.tube([(-.36, 1.0, .7), (-.62, .28, .55), (-.72, .04, .50)], .035, 'black', n=5, sw=True); [s.tube([(sg * .36, 2.52, 2.05), (sg * .40, 2.74, 2.2), (sg * .34, 2.76, 2.95), (0, 2.76, 3.02)], .032, 'chrome', n=5, sw=True) for sg in (-1, 1)]; [s.tube([(sg * .34, 2.76, 2.2 + .25 * i), (0, 2.76, 2.2 + .25 * i)], .022, 'chrome', n=4, sw=True) for sg in (-1, 1) for i in range(3)]
    t = S_.unit('ssteer', w=1.25, reach=1.4, sc=.7); O = np.array([0, 2.1, -1.52]); t.soft((0, 3.18, -1.46), (.86, .52, .62), 'scoot', n=(4, 3, 3), p=3.4, fn=lambda c, w: (w[0] * (1 - .18 * c[2] * (c[2] < 0)), w[1], w[2])); t.lathe((0, 3.16, -1.72), [(.215, .0), (.235, .03), (.235, .08), (0, .10)], 'chrome', n=14, rot=rx(-90) @ I3, sw=False); t.lathe((0, 3.16, -1.815), [(.19, 0), (.12, .04), (0, .055)], 'headglass', n=14, rot=rx(-90), sw=True); t.tube(bez([(-1.02, 3.42, -1.06), (-.55, 3.40, -1.22), (0, 3.34, -1.36), (.55, 3.40, -1.22), (1.02, 3.42, -1.06)], 2), .045, 'chrome', n=6, sw=True); [t.cyl((sg * .72, 3.41, -1.16), (sg * 1.08, 3.425, -1.04), .068, 'rubber', n=8, sw=True) for sg in (-1, 1)]; [t.tube([(sg * .62, 3.38, -1.26), (sg * .98, 3.36, -1.26)], .02, 'chrome', n=4, sw=True) for sg in (-1, 1)]
    for sg in (-1, 1): t.tube([(sg * .50, 3.42, -1.22), (sg * .74, 3.86, -1.16)], .018, 'black', n=4, sw=True); t.lathe((sg * .78, 3.98, -1.17), [(0, -.03), (.13, -.02), (.15, .02), (0, .02)], 'blackplastic2', n=10, axis='z', sw=True); t.lathe((sg * .78, 3.98, -1.149), [(.13, 0), (0, .001)], 'headglass', n=10, axis='z', sw=True)
    for sg in (-1, 1): t.tube([(sg * .20, 2.2, -1.60), (sg * .24, 1.5, -1.86), (sg * .24, .78, -2.08)], .055, 'chrome', n=6, sw=True)
    def mud(u, v): a = radians(-28 + 176 * v); r_ = .90; x = (u - .5) * .50; k = r_ - .10 * (abs(u - .5) * 2) ** 2.4; return (x, .78 + k * sin(a), -2.08 - k * cos(a) * -1 if False else -2.08 + k * cos(a) * -1)
    t.grid(lambda u, v: mud(1 - u, v), 4, 8, 'scoot', two=True, thick=.03); w = S_.unit('swheel', w=1.2, reach=.5, sc=.7); w.lathe((0, 0, 0), [(.50, -.15), (.66, -.185), (.76, -.12), (.785, 0), (.76, .12), (.66, .185), (.50, .15)], 'tyre', n=20, axis='x'); w.lathe((0, 0, 0), [(0, -.12), (.12, -.13), (.16, -.06), (.36, -.05), (.44, -.12), (.51, -.15)], 'alloy', n=20, axis='x'); w.lathe((0, 0, 0), [(.51, .15), (.44, .12), (.36, .05), (.16, .06), (.12, .13), (0, .12)], 'alloy', n=20, axis='x'); st = 'SQ_Street'; WF, WR = Shape(S_), Shape(S_); WF.join(w, (0, .785, -2.08)); WR.join(w, (0, .785, 1.98)); hg = {'Steer': {'at': r4_(O), 'axis': 'y', 'min': -32, 'max': 32}, 'WheelF': {'at': [0, .785, -2.08], 'axis': 'x', 'free': True, 'with': 'Steer'}, 'WheelR': {'at': [0, .785, 1.98], 'axis': 'x', 'free': True}}; col = [((0, 1.4, .4), (1.3, 2.6, 4.6), 0)]
    b.model('Sq_Scooter', {'Body': Part(s, st), 'Steer': Part(t, st), 'WheelF': Part(WF, st), 'WheelR': Part(WR, st)}, 'street', 'parked scooter, cream', hinges=hg, collide=col, kind='metal', cover=False, tags=['Prop'])
    x = S_.unit('sbox', w=1.0, reach=.8); x.box((0, 3.42, 2.58), (1.40, 1.26, 1.30), 'busblue', bev=.06); x.box((0, 3.72, 2.58), (1.44, .05, 1.34), 'black', sw=True); x.box((0, 3.60, 3.26), (.22, .16, .05), 'chrome', bev=.01, sw=True); s2 = Shape(S_); s2.join(s); b.model('Sq_ScooterBox', {'Body': Part(s2, st, tint=[150, 176, 196]), 'Steer': Part(t, st, tint=[150, 176, 196]), 'WheelF': Part(WF, st), 'WheelR': Part(WR, st), 'Box': Part(x, st)}, 'street', 'the same scooter tinted blue with a delivery box', hinges=hg, collide=col + [((0, 3.4, 2.6), (1.4, 1.3, 1.3), 0)], kind='metal', tags=['Prop'])


like('blackplastic2', 'blackplastic')


if __name__ == '__main__':
    w = sys.argv[1:] or ['plaza', 'market', 'street']
    if 'plaza' in w: b = Book('sq_plaza'); r = plaza(b); b.write(r)
    if 'market' in w: b = Book('sq_market'); r = market(b); M_.pack().survey(rays=32).paint(T).save(); b.write(r)
    if 'street' in w: b = Book('sq_street'); kiosk(b); busstop(b); lamps(b); scooter(b); S_.pack().survey(rays=32).paint(T).save(); b.write([S_])
