"""leaves.py: the sheet with clear places: branches, blossom, paper flags. Leaves are photos (ambientCG LeafSet022, 014, Poly Haven jacaranda), put together here."""
from atlas import *
from draw import *

_c = {}


def cuts(name):
    """single leaves of a photo sheet as RGBA, stem down"""
    if name in _c: return _c[name]
    if name == 'jac': c, a = f'{SRC}/ph/jacaranda_tree/textures/leaves_diff.jpg', f'{SRC}/ph/jacaranda_tree/textures/leaves_alpha.jpg'
    else: c, a = f'{SRC}/acg/{name}/{name}_1K-JPG_Color.jpg', f'{SRC}/acg/{name}/{name}_1K-JPG_Opacity.jpg'
    C = np.asarray(Image.open(c).convert('RGB').resize((1024, 1024)), F) / 255; M = np.asarray(Image.open(a).convert('L').resize((1024, 1024)), F) / 255; lab, n = ndi.label(ndi.binary_dilation(M > .4, iterations=6)); out = []
    for i, s in enumerate(ndi.find_objects(lab)):
        m = (lab[s] == i + 1) * M[s]
        if m.sum() > 3000: out.append(np.dstack([C[s], np.clip((m - .35) / .3, 0, 1)]))
    if name == 'jac': out = [np.rot90(q, k) if k else q for q, k in zip(out, (3, 0, 3, 0))]
    _c[name] = out; return out


class Card:
    """clear picture, leaves are laid one over the other"""
    def __init__(s, w, h, seed): s.w, s.h = w, h; s.k = 2; s.im = Image.new('RGBA', (w * 2, h * 2), (0, 0, 0, 0)); s.r = random.Random(seed)
    def leaf(s, q, x, y, size, ang, light=1.0, tone=(1, 1, 1), foot=True):
        """size = length in pixels, ang = 0 points up, foot = x, y is the stem"""
        a = q.copy(); a[..., :3] = np.clip(a[..., :3] * light * np.array(tone, F), 0, 1); im = Image.fromarray((a * 255).astype(np.uint8), 'RGBA'); f = size * s.k / im.height; im = im.resize((max(2, int(im.width * f * s.r.uniform(.8, 1.05))), max(2, int(im.height * f))), Image.LANCZOS)
        if s.r.random() < .5: im = im.transpose(Image.FLIP_LEFT_RIGHT)
        L = im.height; im = im.rotate(ang, Image.BICUBIC, expand=True); t = radians_(ang); cx, cy = (x * s.k - math.sin(t) * L / 2, y * s.k - math.cos(t) * L / 2) if foot else (x * s.k, y * s.k); s.im.alpha_composite(_pad(im, s.im.size, int(cx - im.width / 2), int(cy - im.height / 2)))
    def twig(s, p, t, col=(92, 78, 54, 255)): ImageDraw.Draw(s.im).line([(x * s.k, y * s.k) for x, y in p], fill=col, width=max(1, int(t * s.k)), joint='curve')
    def ball(s, x, y, r, col):
        """a fruit: light from above"""
        k = s.k; R = int(r * k); yy, xx = np.mgrid[-R:R, -R:R].astype(F) / R; d = xx ** 2 + yy ** 2; z = np.sqrt(np.clip(1 - d, 0, 1)); l = np.clip(.42 + .55 * (z * .55 - yy * .62 - xx * .15), .16, 1.08); n = noise2(2 * R, 2 * R, 4, int(x)); c = np.array(col, F) / 255 * l[..., None] * (.93 + .14 * n[..., None]); a = np.clip((1 - d) * R * .5, 0, 1); im = Image.fromarray((np.dstack([np.clip(c, 0, 1), a]) * 255).astype(np.uint8), 'RGBA'); s.im.alpha_composite(_pad(im, s.im.size, int(x * k) - R, int(y * k) - R))
    def out(s):
        a = np.asarray(s.im, F) / 255; p = np.concatenate([a[..., :3] * a[..., 3:4], a[..., 3:4]], 2).reshape(s.h, 2, s.w, 2, 4).mean((1, 3)); p[..., :3] /= np.maximum(p[..., 3:4], 1e-3); al = np.clip((p[..., 3] - .25) / .45, 0, 1); yy, xx = np.mgrid[0:s.h, 0:s.w]; d = np.minimum(np.minimum(xx, s.w - 1 - xx), np.minimum(yy, 999)); al = al * np.clip((d + (noise2(s.h, s.w, 14, 5) - .5) * 34 - 4) / 3, 0, 1); ij = ndi.distance_transform_edt(p[..., 3] < .3, return_distances=False, return_indices=True); p[..., :3] = p[..., :3][ij[0], ij[1]]; p[..., 3] = al; return p


def radians_(a): return a * math.pi / 180


def _pad(im, size, x, y): o = Image.new('RGBA', size, (0, 0, 0, 0)); o.paste(im, (x, y)); return o


def branch(w, h, seed, leaves, size, n, fruit=0, col=(226, 126, 30), tone=(1, 1, 1), spread=1.0):
    c = Card(w, h, seed); r = c.r; tw = []; base = (w * .5, h * .99)
    for i in range(9): a = (-1 + 2 * i / 8) * 1.15 * spread + r.uniform(-.12, .12); L = h * r.uniform(.56, .80) * (1 - .20 * abs(a)); p = [base] + [(base[0] + math.sin(a * t ** .8) * L * t, base[1] - math.cos(a * t ** .8) * L * t) for t in (.33, .66, 1)]; tw.append(p); c.twig(p, 2.6)
    P = []
    for p in tw:
        for k in range(n):
            t = r.uniform(.18, 1.0) * 3; i = min(2, int(t)); f = t - i; x = p[i][0] * (1 - f) + p[i + 1][0] * f; y = p[i][1] * (1 - f) + p[i + 1][1] * f; a = -math.degrees(math.atan2(p[i + 1][0] - p[i][0], p[i][1] - p[i + 1][1])); P.append((x, y, a + r.choice((-1, 1)) * r.uniform(15, 80), t / 3))
    r.shuffle(P); m = len(P)
    for j, (x, y, a, t) in enumerate(P):
        d = j / m; q = r.choice(leaves); c.leaf(q, x, y, size * r.uniform(.72, 1.08), a, .38 + .62 * d ** .8 + r.uniform(-.06, .10), tuple(v * r.uniform(.94, 1.05) for v in tone))
        if fruit and j == int(m * .72):
            for _ in range(fruit): c.ball(r.uniform(.25, .75) * w, r.uniform(.28, .75) * h, size * r.uniform(.30, .36), col)
    return c.out()


def flags():
    """cut paper of the last feast: bleached, torn, not one like the other"""
    out = []; cols = ((196, 132, 142), (128, 170, 172), (204, 186, 128), (206, 200, 186), (150, 132, 168), (196, 150, 112))
    for i, col in enumerate(cols):
        w, h = 166, 200; c = Can(w, h, seed=60 + i, ss=4); r = c.r; c.rect(0, 0, w, h - 14, (*col, 255)); X = (0, 0, 0, 0); n = 7 if i % 2 else 6
        for k in range(n + 1): c.oval(w * k / n, h - 14, w / n * .36, 13, X) if i % 3 else c.poly([(w * (k - .5) / n, h - 12), (w * k / n, h - 34), (w * (k + .5) / n, h - 12)], X)
        [c.oval(10 + (w - 20) * k / 11, 22, 4.2, 4.2, X) for k in range(12)]; cx, cy = w / 2, h * .50
        if i % 3 == 0: # a bird with open wings between leaves
            for sg in (-1, 1): c.poly([(cx + sg * 6, cy + 4), (cx + sg * 34, cy - 30), (cx + sg * 62, cy - 34), (cx + sg * 52, cy - 14), (cx + sg * 58, cy - 6), (cx + sg * 40, cy + 2), (cx + sg * 42, cy + 10), (cx + sg * 14, cy + 14)], X)
            c.poly([(cx - 5, cy - 18), (cx + 5, cy - 18), (cx + 6, cy + 26), (cx + 16, cy + 46), (cx - 16, cy + 46), (cx - 6, cy + 26)], X)
        elif i % 3 == 1: # flower
            for k in range(8): a = k * math.pi / 4; c.poly([(cx + 9 * math.cos(a - .5), cy + 9 * math.sin(a - .5)), (cx + 46 * math.cos(a - .22), cy + 46 * math.sin(a - .22)), (cx + 54 * math.cos(a), cy + 54 * math.sin(a)), (cx + 46 * math.cos(a + .22), cy + 46 * math.sin(a + .22)), (cx + 9 * math.cos(a + .5), cy + 9 * math.sin(a + .5))], X)
            c.oval(cx, cy, 6, 6, (*col, 255)); c.oval(cx, cy, 3, 3, X)
        else: # lattice of diamonds
            for a in range(7):
                for b in range(6): x, y = 20 + a * 21, 46 + b * 20; c.poly([(x, y - 8), (x + 8, y), (x, y + 8), (x - 8, y)], X)
        for x, y in ((14, h * .8), (w - 14, h * .8), (14, h * .3), (w - 14, h * .3)): c.poly([(x, y - 7), (x + 6, y), (x, y + 7), (x - 6, y)], X)
        if i in (1, 4): c.poly([(w, h * (.55 if i == 1 else .2)), (w * .72, h * .70), (w * .80, h * .82), (w * .55, h + 4), (w + 4, h + 4)], X)        # torn away
        if i == 3: c.poly([(0, h * .62), (w * .22, h * .74), (w * .16, h + 3), (-3, h + 3)], X)
        a = np.asarray(c.im, F).reshape(h, 4, w, 4, 4).mean((1, 3)) / 255; al = np.clip((a[..., 3] - .3) / .4, 0, 1); q = noise2(h, w, 50, i); f = noise2(h, w, 8, i + 9, 2); y = np.mgrid[0:h, 0:w][0] / h; k = (.80 + .34 * q + .06 * f + .12 * y); rgb = np.clip(np.array(col, F) / 255 * k[..., None], 0, 1); out.append(np.dstack([rgb, al]).astype(F))
    return out


def sheet():
    """atlas with all fields; returns atlas and field numbers"""
    a = Atlas('SQ_Leaf', 1024, alpha=True, maps='CR', rsize=256, seed=80); cit = cuts('LeafSet022'); rnd = cuts('LeafSet014'); jac = cuts('jac'); green = (.72, .74, .66); f = {}
    def add(n, img, x, y, rough=.6): f[n] = a.pic(n, img.shape[1], lin(np.clip(img[..., :3], 0, 1)), None, np.full(img.shape[:2], rough, F), None, img[..., 3], img.shape[0], (x, y))
    add('citrusA', branch(338, 338, 3, [cit[i] for i in (1, 2, 4, 5)] + [cit[3]], 74, 11, fruit=3, tone=green), 2, 2, .45); add('citrusB', branch(338, 338, 7, [cit[i] for i in (1, 2, 4, 5)], 74, 12, tone=green), 342, 2, .45)
    c = Card(338, 338, 9)
    for i in range(20): a_ = c.r.uniform(-95, 95); c.leaf(c.r.choice([jac[0], jac[-1]]), 169 + c.r.uniform(-50, 50), 338 - c.r.uniform(0, 130), c.r.uniform(150, 225), a_, .55 + .5 * i / 20, (.92, 1.0, .72))
    add('jacA', c.out(), 682, 2, .7); c = Card(338, 338, 12); base = (169, 332); pts = []
    for i in range(11):
        a_ = (-1 + i / 5) * 1.05 + c.r.uniform(-.1, .1); L = c.r.uniform(210, 310) * (1 - .15 * abs(a_)); e = (base[0] + math.sin(a_) * L, base[1] - math.cos(a_) * L); c.twig([base, e], 2.4, (86, 78, 66, 255)); [pts.append((base[0] + (e[0] - base[0]) * t + c.r.uniform(-20, 20), base[1] + (e[1] - base[1]) * t + c.r.uniform(-18, 18))) for t in [c.r.uniform(.22, 1.04) for _ in range(28)]]
    c.r.shuffle(pts); bell = _bell()
    for j, (x, y) in enumerate(pts): c.leaf(bell, x, y, c.r.uniform(26, 40), c.r.uniform(100, 260), .50 + .60 * j / len(pts), (c.r.uniform(.92, 1.06), c.r.uniform(.92, 1.04), c.r.uniform(.95, 1.05)))
    add('jacB', c.out(), 2, 344, .7); br = [np.dstack([np.clip(q[..., 1:2] * np.array([1.28, .30, .74], F), 0, 1), q[..., 3]]) for q in rnd[:4]]; c = Card(338, 338, 15)
    for i in range(150): x = 169 + c.r.gauss(0, 66); y = 330 - abs(c.r.gauss(0, 1)) * 105 - c.r.uniform(0, 60); g = c.r.random() < .36; c.leaf(c.r.choice(rnd if g else br), x, y, c.r.uniform(30, 46), c.r.uniform(-140, 140), .5 + .55 * i / 150, (.70, .72, .62) if g else (c.r.uniform(.86, 1.05), 1, 1))
    add('boug', c.out(), 342, 344, .75); c = Card(338, 338, 18)
    for i in range(80): x = 169 + c.r.gauss(0, 74); y = 336 - abs(c.r.gauss(0, 1)) * 74; c.leaf(c.r.choice(rnd), x, y, c.r.uniform(52, 78), c.r.uniform(-85, 85), .42 + .5 * i / 80, (.66, .72, .58))
    for i in range(6):
        x, y = 169 + (i - 2.5) * 44 + c.r.uniform(-12, 12), c.r.uniform(70, 150); c.twig([(x, y), (169 + (x - 169) * .5, 300)], 2.2, (92, 110, 62, 255))
        for k in range(26): c.leaf(br[k % 4], x + c.r.gauss(0, 13), y + c.r.gauss(0, 11), c.r.uniform(15, 22), c.r.uniform(0, 360), .55 + .5 * k / 26, (.86, .9, .30))
    add('geran', c.out(), 682, 344, .7)
    for i, q in enumerate(flags()): add('flag%d' % i, q, 2 + 169 * i, 686, .9)
    c = Card(500, 132, 21) # litter: what the wind leaves in corners
    for i in range(120): x, y = 250 + c.r.gauss(0, 110), 66 + c.r.gauss(0, 26); q = c.r.choice(cit + rnd); c.leaf(q, x, y, c.r.uniform(16, 26), c.r.uniform(0, 360), c.r.uniform(.45, .8), (1.1, .78, .48), foot=False)
    for i in range(46): c.leaf(bell, 250 + c.r.gauss(0, 120), 66 + c.r.gauss(0, 28), c.r.uniform(13, 19), c.r.uniform(0, 360), c.r.uniform(.7, 1), foot=False)
    add('litter', c.out(), 2, 890, .9); return a, f


def _bell():
    """one jacaranda blossom"""
    c = Can(60, 100, ss=4); c.poly([(24, 98), (20, 60), (8, 30), (4, 8), (18, 2), (30, 10), (42, 2), (56, 8), (52, 30), (40, 60), (36, 98)], (142, 118, 196, 255)); c.poly([(26, 96), (24, 60), (20, 34), (30, 26), (40, 34), (36, 60), (34, 96)], (176, 156, 218, 200)); c.poly([(12, 12), (22, 6), (30, 14), (38, 6), (48, 12), (42, 26), (30, 30), (18, 26)], (112, 88, 170, 255)); return c.out()[..., :4]
