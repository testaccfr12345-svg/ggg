"""hide.py: Marco's burnt shop as hideout. Nothing is bought: the wires on the board are the shop's own, the table is the pickup's bonnet, the targets are car parts."""
import sys
import mats, ph
from atlas import *
from book import Book, Part
from draw import *
from geo import *
from items import scuffs, pebble, r4_, rifle_mask, simplify, contour
from mats import T, add, like, surf, grooves, folds, weave, worn, ribs, bands
from scipy import ndimage as ndi


def seam_layer(f=2.2, depth=.02, dark=.55, w=.10, seed=9, st=(1, 1, 1)):
    """cracks between small blocks: burnt wood, dry mud"""
    def fn(g, B, R, H, M): d = g.seams(f, seed, st); k = 1 - step(d, w * .3, w); d2 = g.seams(f * 2.7, seed + 1, st); k2 = (1 - step(d2, w * .3, w)) * .5; q = np.maximum(k, k2); return B * (1 - dark * q)[:, None], R, H - q * depth, M
    return fn


# ================================================================ the board
A = Atlas('SQ_Board', 1024, seed=41, rsize=512)
BW, BH = 7.2, 4.4


def burn(x, y):
    """how far the fire came in from the lower right corner, 1 = coal"""
    return np.clip(1.25 - np.sqrt(((x - 3.7) / 1.55) ** 2 + ((y + 2.35) / 1.45) ** 2), 0, 1.3)


def m_cork(g):
    B, R, H, M = surf(g, (158, 116, 74), .9, photo='acg:Cork003', tile=1.7, by='q', pmix=.9, bump=.010, grime=.45, drip=0, dust=0, big=.16, speck=.06, fine=.001)
    d, w = g.cells(3.4, 5, q=True); hole = (d < .055) & (w > .35); B[hole] *= .35; H[hole] -= .01                                     # old pin holes
    b = burn(g.p[:, 0], g.p[:, 1]) + (g.noise(1.3, 5, 3) - .5) * .9; s = step(b, .02, .5); B = mix(B, B * .22 + L3((26, 20, 15)) * .5, s * .85); c = step(b, .52, .58); k = g.seams(2.6, 4); coal = L3((26, 24, 23)) * (.6 + .9 * step(k, .02, .25))[:, None]; B = mix(B, coal, c); H = H + c * (.02 * step(k, .0, .2) - .012)
    out = step(b, .80, .83); ply, h, _, _ = g.photo('plywood', 3.0); B = mix(B, ply * .20, out); H = np.where(out > .5, -.045 + h * .004, H); q = np.exp(-((b - .81) / .02) ** 2); B = mix(B, L3((128, 122, 114)), q * .45); so = step(g.p[:, 1] + (g.noise(.7, 4, 8) - .5) * 2.4, 1.0, 2.3); B = mix(B, B * .45, so * .5); return B, np.clip(R - .2 * c, .3, .97), H, M


T['cork'] = m_cork


def fire(g, B, R, H, M):
    b = burn(g.p[:, 0], g.p[:, 1]) + (g.noise(1.6, 4, 3) - .5) * .8; k = g.seams(4.2, 4, (1, 1, 1)); c = step(b, .25, .45); coal = L3((24, 22, 21)) * (.5 + .9 * step(k, .02, .22))[:, None]; e = step(b, -.15, .3) * .7; return mix(mix(B, B * .3, e), coal, c), R + .2 * c, H + c * .02 * step(k, 0, .2), M


add('boardframe', col=(104, 78, 54), rough=.6, photo='rough_wood', tile=2.4, pmix=.9, bump=.010, wear=.25, wearcol=(134, 108, 80), weard=.02, grime=.6, drip=.2, dust=.2, layers=(fire,))
add('nail', col=(118, 116, 112), rough=.4, rust=.3, grime=.4, drip=0, dust=0)
for n_, c_ in (('wirered', (134, 40, 32)), ('wireblack', (30, 30, 32)), ('wireyellow', (170, 128, 44)), ('wireblue', (50, 70, 98))): add(n_, col=c_, rough=.5, grime=.35, drip=0, dust=.1, big=.2, speck=.1)
add('copper', col=(176, 104, 64), rough=.35, grime=.3, drip=0, dust=0)
add('print', col=(212, 206, 190), rough=.45, grime=.3, drip=0, dust=0, big=.08, fine=.0004, wear=.3, wearcol=(180, 168, 144), weard=.02)
add('slip', col=(206, 184, 104), rough=.85, grime=.3, drip=0, dust=0, big=.1, fine=.0005)
FS = '/usr/share/fonts/truetype/liberation/LiberationSerif-Bold.ttf'   # SIL Open Font License


def notes():
    """what hangs on the board besides photos. Only one line can be read: the headline from the film"""
    N = {}
    # the order from the truck: carbon copy, folded twice
    p = paper(300, 390, (214, 206, 176), 3, .6, (('y', .34), ('y', .67))); c = Can(300, 390, seed=3); c.rect(18, 18, 96, 22, (70, 72, 78, 170)); c.typed(130, 32, 140, 11, (60, 62, 70, 200)); [c.line([(18, y), (282, y)], 1, (90, 92, 104, 150)) for y in range(66, 260, 24)]; [c.line([(x, 66), (x, 258)], 1, (90, 92, 104, 150)) for x in (18, 60, 200, 282)]; [c.hand(68, 85 + 24 * i, c.r.uniform(60, 120), 13, (44, 52, 104, 230), 1.7) for i in range(7)]; [c.hand(208, 85 + 24 * i, 40, 13, (44, 52, 104, 230), 1.7, words=3) for i in range(7)]; c.ring(236, 160, 34, 4, (168, 44, 34, 255)); c.ring(233, 163, 36, 2.4, (168, 44, 34, 210)); c.hand(40, 318, 170, 26, (168, 44, 34, 240), 3.4); c.rough(.18, .03); N['order'] = over(p, c.out()), (1.02, 1.32)
    # own drawing of the way to the docks
    p = paper(420, 330, (222, 216, 200), 7, .5, (('x', .5),)); c = Can(420, 330, seed=8); ink = (36, 36, 40, 235); road = [(20, 300), (70, 262), (96, 200), (170, 176), (230, 120), (330, 96), (396, 40)]; off = lambda p_, d: [(x + d, y + d * .8) for x, y in p_]; c.line(road, 2.6, ink); c.line(off(road, 9), 2.6, ink); [c.line([(x, y), (x + dx, y + dy)], 2.2, ink) for x, y, dx, dy in ((96, 200, -60, -40), (170, 176, 26, 80), (230, 120, -50, -64), (330, 96, 30, 90), (250, 210, 90, -20))]; [c.line([(246 + i * 26, 214 - i * 4), (262 + i * 26, 236 - i * 4)], 1.4, (52, 70, 120, 190)) for i in range(6)]; c.line([(236, 246), (300, 236), (396, 220)], 2.2, (52, 70, 120, 220)); [c.poly([(x, y), (x + 34, y - 6), (x + 38, y + 12), (x + 4, y + 18)], None) or c.line([(x, y), (x + 34, y - 6), (x + 38, y + 12), (x + 4, y + 18), (x, y)], 2, ink) for x, y in ((290, 186), (336, 178), (300, 150))]; c.ring(312, 168, 44, 4.4, (172, 44, 34, 255)); c.ring(315, 166, 47, 2.4, (172, 44, 34, 200)); c.line([(60, 60), (150, 100), (250, 142)], 3.6, (172, 44, 34, 235)); c.line([(228, 124), (252, 143), (222, 150)], 3.6, (172, 44, 34, 235)); c.hand(30, 50, 100, 20, ink, 2.4); c.hand(340, 262, 60, 15, ink, 1.8); N['map'] = over(p, c.out()), (1.44, 1.13)
    # Fridays: eight rows, the crosses get harder
    p = paper(270, 390, (218, 210, 190), 11, .55, ()); c = Can(270, 390, seed=12); [c.line([(20, y), (250, y)], 1.2, (90, 88, 86, 210)) for y in range(60, 381, 40)]; [c.line([(x, 60), (x, 380)], 1.2, (90, 88, 86, 210)) for x in np.linspace(20, 250, 8)]; [c.typed(26 + 33 * d, 78 + 40 * w, 11, 9, (66, 64, 64, 220) if d != 4 else (160, 44, 34, 240), 8) for w in range(8) for d in range(7)]; c.typed(26, 40, 150, 17, (50, 48, 48, 240))
    for w in range(8):
        if w == 4: continue
        x, y, t = 26 + 33 * 4, 66 + 40 * w, 2.4 + .45 * w; j = lambda: c.r.uniform(-3, 3); c.line([(x + j(), y + j()), (x + 24 + j(), y + 28 + j())], t, (172, 40, 32, 240)); c.line([(x + 24 + j(), y + j()), (x + j(), y + 28 + j())], t, (172, 40, 32, 240))
    q = over(p, c.out()); yy, xx = np.mgrid[0:390, 0:270]; e = np.hypot((xx - 285) / 90, (yy + 15) / 80) + noise2(390, 270, 20, 5) * .5 - .25; q[..., :3] *= np.clip((e - .95) / .35, .08, 1)[..., None]; N['fridays'] = q, (.92, 1.33)
    # newspaper
    p = paper(360, 300, (206, 198, 176), 15, .6, ()); c = Can(360, 300, ss=3, seed=14); fo = ImageFont_(FS, 34 * 3); c.d.text((14 * 3, 10 * 3), 'GARAGE FIRE:', fill=(30, 29, 28, 245), font=fo); c.d.text((14 * 3, 46 * 3), 'OLD WIRING', fill=(30, 29, 28, 245), font=fo); c.d.text((14 * 3, 82 * 3), 'TO BLAME', fill=(30, 29, 28, 245), font=ImageFont_(FS, 26 * 3)); c.rect(196, 128, 150, 104, (84, 82, 78, 255)); 
    for i in range(60): x, y = c.r.uniform(200, 340), c.r.uniform(132, 228); c.rect(x, y, c.r.uniform(6, 26), c.r.uniform(4, 16), (c.r.choice((40, 58, 110, 130)),) * 3 + (120,))
    c.poly([(210, 228), (210, 170), (262, 150), (332, 168), (332, 228)], (38, 37, 36, 220)); c.poly([(236, 228), (236, 186), (300, 186), (300, 228)], (14, 14, 14, 255)); [c.rows(14, 134 + 0 * k, 80, 17, 9.4, 5.4, (52, 50, 48, 220)) for k in (0,)]; [c.rows(104, 134, 82, 17, 9.4, 5.4, (52, 50, 48, 220))]; c.rows(196, 244, 148, 5, 9.4, 5.4, (52, 50, 48, 220)); N['paper'] = over(p, c.out()), (1.30, 1.08)
    # hill with the big house: height lines
    p = paper(420, 330, (206, 208, 196), 21, .45, (('x', .33), ('x', .66), ('y', .5))); c = Can(420, 330, seed=22)
    for k in range(9):
        r = 150 - 15 * k; pts = [(230 + r * 1.15 * cos(a) * (1 + .13 * sin(3 * a + k * .3) + .05 * sin(7 * a)), 160 + r * .82 * sin(a) * (1 + .10 * cos(2 * a + 1) + .04 * sin(5 * a + k))) for a in np.linspace(0, 2 * pi, 70)]; c.line(pts, 1.6 if k % 4 else 2.6, (128, 98, 66, 220))
    c.line([(10, 310), (90, 290), (120, 230), (90, 170), (150, 120), (200, 150), (228, 158)], 3, (70, 68, 66, 230)); c.rect(214, 140, 40, 26, (52, 50, 50, 240)); c.rect(256, 148, 16, 12, (52, 50, 50, 240)); c.ring(236, 154, 40, 4.4, (172, 44, 34, 250)); [c.line([(x - 6, y - 6), (x + 6, y + 6)], 3, (172, 44, 34, 240)) or c.line([(x + 6, y - 6), (x - 6, y + 6)], 3, (172, 44, 34, 240)) for x, y in ((180, 118), (300, 130), (262, 208), (190, 196))]; c.typed(20, 24, 120, 11, (70, 70, 70, 220)); N['hill'] = over(p, c.out()), (1.42, 1.12)
    for i in range(3): p = paper(120, 120, ((214, 190, 104), (198, 200, 186), (214, 190, 104))[i], 30 + i, .4, ()); c = Can(120, 120, seed=33 + i); [c.hand(12, 34 + 24 * k, c.r.uniform(50, 92), 17, (32, 32, 40, 245), 2.4) for k in range((3, 2, 4)[i])]; N['slip%d' % i] = over(p, c.out()), (.44, .44)
    return N


def ImageFont_(f, n):
    from PIL import ImageFont
    return ImageFont.truetype(f, n)


def board(b):
    s = A.unit('board', reach=1.2); w, d = .20, .15
    for sg in (-1, 1): s.box((0, sg * (BH / 2 - w / 2), d / 2), (BW, w, d), 'boardframe', bev=.018, skip='z'); s.box((sg * (BW / 2 - w / 2), 0, d / 2), (w, BH - 2 * w, d), 'boardframe', bev=.018, skip='zyY')
    s.grid(lambda u, v: ((u - .5) * (BW - 2 * w), (v - .5) * (BH - 2 * w), .062), 1, 1, 'cork', dens=1.1)
    for x in (-BW / 2 + .1, BW / 2 - .1):
        for y in (-1.9, 1.9): s.cyl((x, y, d - .002), (x, y, d + .012), .035, 'nail', n=8, sw=True, caps='b')
    z0 = .066; spots = {}; parts = {'Board': s}
    def pin(q, x, y, z): q.cyl((x, y, z), (x + .004, y + .012, z + .075), .010, 'nail', n=6, sw=True, caps=''); q.cyl((x + .004, y + .012, z + .070), (x + .005, y + .014, z + .082), .028, 'nail', n=8, sw=True, caps='ab')
    def curl(cx, cy, w, h, a, lift, z):
        R = rz(a); return lambda u, v: R @ np.array([(u - .5) * w, (v - .5) * h, 0]) + np.array([cx, cy, z + lift * (max(0, .42 - v) ** 1.6 + .5 * max(0, u - .72) ** 1.5 + .35 * max(0, .2 - u))])
    P = {'Vargo': (0.05, 1.10, .92, 1.16, -1.5), 'One': (-2.55, .98, .74, .92, 3), 'Two': (-1.40, .20, .74, .92, -2.5), 'Three': (1.52, .22, .74, .92, 2), 'Four': (2.60, 1.02, .74, .92, -3), 'House': (.30, -.95, 1.04, .76, 1.5)}
    for n, (x, y, w_, h_, a) in P.items():
        tilt = lambda e, x=x, y=y, w_=w_, h_=h_, a=a, k=.05 + .02 * len(n): (lambda u, v: rz(a) @ np.array([(u - .5) * w_, (v - .5) * h_, 0]) + np.array([x, y, z0 + e + k * (1 - v)]))
        q = A.part(w=1.25); q.grid(tilt(0), 1, 1, 'print', share='print%.2f' % w_); m = rz(a) @ np.array([0, h_ * .455, 0]); pin(q, x + m[0], y + m[1], z0); A.units['ph' + n] = q; q.ground, q.reach, q.sc = None, .5, .5; parts['Photo_' + n] = q
        e = .055; g = Shape(A); f = tilt(.005); g.grid(lambda u, v: f(e / w_ + u * (1 - 2 * e / w_), (e + .10) / h_ + v * (1 - (2 * e + .10) / h_)), 1, 1, 'print', sw=True); parts['Pic_' + n] = g; spots['pin_' + n] = (x + m[0], y + m[1], z0 + .05)
    N = notes(); at = {'order': (-2.72, -.72, 4), 'map': (-1.42, -1.38, -3), 'fridays': (1.50, -1.22, -2), 'paper': (-1.42, 1.42, 2.5), 'hill': (1.42, 1.45, -2), 'slip0': (.92, .30, 6), 'slip1': (-.52, -.02, -5), 'slip2': (2.62, .06, 4)}
    for n, (img, (w_, h_)) in N.items():
        x, y, a = at[n]; px = int(w_ * 152); py = int(h_ * 152); c = A.pic('n_' + n, px, resize(lin(img[..., :3]), px, py), None, np.full((py, px), .86, F), py=py); q = A.part(); q.grid(curl(x, y, w_, h_, a, .20 if n[0] != 's' else .5, z0), 3, 4, '', chart=c); m = rz(a) @ np.array([0, h_ * .45, 0]); pin(q, x + m[0], y + m[1], z0); A.units['no' + n] = q; q.ground, q.reach = None, .3; parts['Note_' + {'order': 'Order', 'map': 'Map', 'fridays': 'Fridays', 'paper': 'Paper', 'hill': 'Hill', 'slip0': 'Slip1', 'slip1': 'Slip2', 'slip2': 'Slip3'}[n]] = q; spots['pin_' + n] = (x + m[0], y + m[1], z0 + .05)
    r = random.Random(7)
    def wire(p, q, m, sag):
        """cut wire from the wall of this shop: bare ends twisted round the nails"""
        s = A.part(); p, q = np.array(p, float), np.array(q, float); d = unit(q - p); o = np.array([-d[1], d[0], 0]); L = np.linalg.norm(q - p); pts = [p + d * .10 + o * .02, p + d * .22 - np.array([0, sag * .3, 0]) + o * .03] + [p + d * L * t + np.array([0, -sag * sin(pi * t) + r.uniform(-.02, .02), .02 + r.uniform(0, .03)]) for t in (.3, .5, .7)] + [q - d * .22 - np.array([0, sag * .3, 0]) - o * .03, q - d * .10 - o * .02]
        s.tube(bez(pts, 2), .0165, m, n=5, sw=True, caps=False)
        for c, sg in ((p, 1), (q, -1)): a0 = math.atan2(d[1] * sg, d[0] * sg); s.tube([c + np.array([(.030 + .010 * k / 9) * cos(a0 + k * .95), (.030 + .010 * k / 9) * sin(a0 + k * .95), -.012 + .0035 * k]) for k in range(8)] + [c + d * sg * .11 + o * .02 * sg], .0085, 'copper', n=4, sw=True, caps=False)
        return s
    S = spots; links = {'Wire_One': ('pin_One', 'pin_Vargo', 'wireblack', .16), 'Wire_Two': ('pin_Two', 'pin_Vargo', 'wirered', .10), 'Wire_Three': ('pin_Three', 'pin_Vargo', 'wireblack', .10), 'Wire_Four': ('pin_Four', 'pin_Vargo', 'wireblue', .16), 'Wire_House': ('pin_House', 'pin_Vargo', 'wirered', .05), 'Wire_Order': ('pin_order', 'pin_Two', 'wireyellow', .12), 'Wire_Map': ('pin_map', 'pin_Two', 'wireblack', .06), 'Wire_Fridays': ('pin_fridays', 'pin_House', 'wirered', .12)}
    for n, (p, q, m, sg) in links.items(): w_ = wire(S[p], S[q], m, sg); A.units[n] = w_; w_.ground, w_.reach = None, .1; parts[n] = w_
    # rag, chalk marks and a screwdriver nobody took away
    A.pack().survey(rays=36).paint(T).save(); st = 'SQ_Board'; pic = dict(color=(92, 80, 66), rough=.5, material='SmoothPlastic', uv=lambda t: t['uv'])
    b.model('Hd_Board', {n: Part(q, **pic) if n.startswith('Pic_') else Part(q, st) for n, q in parts.items()}, 'hideout', 'every photo, note and wire is an own mesh: show them visit by visit. Pic_* = place for a picture (coordinates 0..1). The wires are cut out of the burnt wall of the shop ("old wires")', pivot='wall, middle of the board', collide=[((0, 0, .08), (BW, BH, .16), 0)], spots=spots, kind='wood', tags=['use'])


# ================================================================ the tool wall
TA = Atlas('SQ_Tools', 1024, seed=51, rsize=512, metal=True)
WW, WH = 9.4, 5.3


def m_peg(g):
    x, y = g.p[:, 0], g.p[:, 1]; B, R, H, M = surf(g, (164, 158, 138), .62, photo='white_plaster_02', tile=6, by='p', pmix=.45, grime=.4, drip=.45, dust=0, big=.14, wear=.35, wearcol=(112, 84, 60), weard=.05, fine=.0008)
    dx, dy = np.abs((x / .25 + .5) % 1 - .5) * .25, np.abs((y / .25 + .5) % 1 - .5) * .25; h = 1 - step(np.hypot(dx, dy), .024, .036); B = B * (1 - .82 * h)[:, None]; H = H - h * .02
    f = step(1.3 - np.hypot((x + 5.2) / 2.6, (y - 2.9) / 2.2) + (g.noise(1.1, 5, 4) - .5) * 1.1, .15, .75); B = mix(B, L3((38, 33, 29)) * (.7 + .6 * g.noise(7, 3, 5))[:, None], f * .92); q = step(y + (g.noise(.6, 4, 6) - .5) * 2.6, .9, 2.8); B = B * (1 - .55 * q)[:, None]; R = R + .15 * f; oil = step(g.noise(1.2, 5, 7) - .10 * (y + 2.6), .52, .66); B = mix(B, L3((52, 42, 30)), oil * .5); return B, np.clip(R, .1, .95), H, M


T['peg'] = m_peg
add('pegframe', col=(66, 82, 80), rough=.55, rust=.3, wear=.55, wearcol=(116, 104, 88), weard=.035, grime=.6, drip=.35, dust=.25)
add('hook', col=(124, 126, 126), rough=.35, metal=.8, rust=.25, grime=.4, drip=0, dust=0)


def shade_of(v, tri, res=60, pad=.10):
    """filled outline of a tool seen from the front, plus the painted line around it"""
    p = v[tri][..., :2]; lo, hi = p.reshape(-1, 2).min(0) - pad * 2, p.reshape(-1, 2).max(0) + pad * 2; W, H = ((hi - lo) * res).astype(int); im = Image.new('L', (W, H)); d = ImageDraw.Draw(im); [d.polygon([((q[0] - lo[0]) * res, (hi[1] - q[1]) * res) for q in t], fill=255, outline=255) for t in p]; m = np.asarray(im) > 0; e = ndi.distance_transform_edt(~m) / res; k = np.clip((.040 - np.abs(e - pad * .72)) / .018, 0, 1) * (e > 0); n = noise2(H, W, 12, 3); k = k * np.clip((n - .22) / .12, 0, 1); im = np.dstack([np.full((H, W, 3), (214 / 255, 206 / 255, 184 / 255), F), k.astype(F) * .72]); return im, (lo + hi) / 2, (hi - lo)


def toolwall(b):
    px = {'hammer': ('cross_pein_hammer', 176), 'wrench_adj': ('adjustable_wrench', 176), 'wrench_comb': ('combination_wrench', 160), 'wrench_pipe': ('pipe_wrench', 208), 'pliers': ('pliers', 176), 'hacksaw': ('rusted_hacksaw', 208), 'saw': ('handsaw_wood', 256), 'driver': ('screwdriver', 144), 'driver_flat': ('flathead_screwdriver', 144), 'boltcut': ('bolt_cutters_01', 256), 'crowbar': ('crowbar_01', 160), 'vice': ('bench_vice_01', 256), 'toolbox': ('metal_toolbox', 288)}
    f = {k: ph.field(TA, k, n, a) for k, (a, n) in px.items()}; s = TA.unit('peg', reach=1.0); d = .10
    s.grid(lambda u, v: ((u - .5) * (WW - .3), (v - .5) * (WH - .3), .055), 1, 1, 'peg', dens=.92)
    for sg in (-1, 1): s.box((0, sg * (WH / 2 - .08), d / 2), (WW, .16, d), 'pegframe', bev=.014, skip='z', dens=.8, share='fr1'); s.box((sg * (WW / 2 - .08), 0, d / 2), (.16, WH - .32, d), 'pegframe', bev=.014, skip='zyY', dens=.8, share='fr2')
    s.box((0, 0, .075), (.07, WH - .32, .05), 'pegframe', bev=.01, skip='zyY', dens=.6)
    t = Shape(TA, 'tools'); hk = Shape(TA, 'hooks'); TA.units['tools'] = t; TA.units['hooks'] = hk; t.reach = hk.reach = .4
    def peg(x, y, L=.16, up=.05): hk.tube([(x, y, .05), (x, y, .05 + L), (x, y + up, .05 + L + .012)], .014, 'hook', n=5, sw=True)
    def hang(name, x, y, a=0, scale=1.0, face=None, paint=True, only_line=False, z=.10):
        """tool with its middle at x, y, turned by a; its painted outline stays on the board"""
        q = ph.raw(name); R = rz(a) @ (I3 if face is None else face); v = (q['v'] - (q['v'].min(0) + q['v'].max(0)) / 2) @ R.T * scale; lo = v[:, 2].min()
        if paint: im, c, sz = shade_of(v, q['ids']); TA.decal(s, im, (x + c[0], y + c[1], .055), (1, 0, 0), (0, 1, 0), tuple(sz), depth=.02, side=.9)
        if not only_line: ph.shape(TA, name, f[name], scale, at=(x, y, z - lo), rot=None, into=t) if False else _hang(t, q, v + np.array([x, y, z - lo]), R, f[name]); peg(x - .07, y + v[:, 1].max() * .80, .13); peg(x + .07, y + v[:, 1].max() * .80, .13)
    def _hang(t, q, v, R, c):
        n0 = t._pts(v, (0, 0, 0), None); uv = np.clip(q['uv'], .001, .999); m = TA.c[c]['mat']
        for ids, w, n in zip(q['ids'], uv, q['nrm'] @ R.T): t.face([n0 + int(i) for i in ids], w.tolist(), c, m, nr=[tuple(k) for k in n])
    hang('boltcut', -4.12, .75, 180, .92); hang('crowbar', -3.55, -.95, 0, .95, ry(90)); hang('saw', 4.02, .55, 0, .98, rz(90) @ ry(90)); hang('hammer', 3.18, 1.72, 0, 1.0); hang('wrench_pipe', 3.34, .10, 0, .95)
    for i in range(4): hang('wrench_comb', 1.42 + i * .33, -1.98, 0, (1.0, .86, .74, .62)[i], rx(90))
    hang('wrench_adj', 2.92, -1.90, 0, .92); hang('pliers', 3.46, -1.92, 180, 1.1); hang('driver', -2.55, -2.02, 180, 1.0); hang('driver_flat', -2.25, -1.98, 180, .92); hang('driver', -1.95, -2.05, 180, .82); hang('hacksaw', -.55, -2.02, 0, .95)
    # tools that are gone: only their painted shadow is left, the guns hang there now
    hang('saw', -1.2, 1.88, 0, 1.15, ry(90) , only_line=True); hang('wrench_pipe', -2.4, .98, 90, 1.25, only_line=True); hang('hammer', -.9, .98, 0, 1.0, only_line=True); hang('boltcut', 1.35, .95, 90, .80, only_line=True); hang('wrench_adj', -2.6, .02, 90, 1.2, only_line=True); hang('hacksaw', 1.5, .02, 0, 1.0, only_line=True); hang('pliers', .15, .05, 180, 1.1, only_line=True); hang('wrench_comb', 1.2, -.92, 0, 1.1, rz(90) @ rx(90), only_line=True); hang('hammer', -1.0, -.95, 0, .95, only_line=True)
    guns = {'AWM': (-1.15, 1.88, 3.71, (-.95, .95), -.13), 'AKM': (-1.95, .98, 2.51, (-.60, .52), -.10), 'M4A1': (1.30, .98, 2.75, (-.62, .55), -.08), 'R870': (-2.05, .05, 2.29, (-.55, .55), -.10), 'Uzi': (1.45, .02, 1.0, (-.22, .22), .02), 'USPSD': (-2.35, -.95, 1.70, (-.40, .22), .06), 'USP': (-.75, -.95, 1.04, (-.20, .16), .10), 'Deagle': (.85, -.95, 1.13, (-.22, .18), .08), 'DeagleGold': (2.35, -.95, 1.13, (-.22, .18), .08)}; spots = {}
    for n, (x, y, L, pg, dy) in guns.items():
        spots['gun_' + n] = (x, y, .32); [peg(x + p, y + dy - .02, .34, .09) for p in pg]
    TA.pack().survey(rays=32).paint(T).save(); st = 'SQ_Tools'
    b.model('Hd_ToolWall', {'Wall': Part(s, st), 'Tools': Part(t, st), 'Hooks': Part(hk, st)}, 'hideout', 'pegboard with painted outlines of the tools; guns hang where tools are missing. spots.gun_* = middle of the gun (box middle), barrel to -x, up +y', pivot='wall, middle', collide=[((0, 0, .06), (WW, WH, .12), 0)], spots=spots, kind='wood', tags=['use'], attrs={'gunLength': {n: v[2] for n, v in guns.items()}})
    v = TA.units['vice'] = ph.shape(TA, 'vice', f['vice'], 1.0, zero='foot'); v.reach = 1; b.model('Hd_Vice', {'Vice': Part(v, st)}, 'hideout', 'for the edge of a bench, jaws to +z', kind='metal'); tb = TA.units['toolbox'] = ph.shape(TA, 'toolbox', f['toolbox'], 1.25, zero='foot'); tb.reach = 1; b.model('Hd_ToolBox', {'Box': Part(tb, st)}, 'hideout', 'stands open', collide=[((0, .5, 0), (1.66, 1.0, 1.1), 0)], kind='metal'); return [TA]


# ================================================================ things to live with
H_ = Atlas('SQ_Room', 1024, seed=61, rsize=512)
add('cotwood', col=(120, 92, 62), rough=.66, photo='rough_wood', tile=2.2, pmix=.9, bump=.008, wear=.3, wearcol=(156, 128, 94), weard=.025, grime=.55, drip=.1, dust=.15)
add('cotcanvas', col=(96, 96, 78), rough=.93, photo='denim_fabric', pmix=.3, tile=1.8, bump=.005, grime=.6, drip=0, dust=.1, big=.2, layers=(weave(30, .003, .2), folds(1.6, .03)))


def m_quilt(g):
    """moving blanket of the shop: stitched in waves, oil spots, singed at one end"""
    u, v = g.q[:, 0], g.q[:, 1]; B, R, H, M = surf(g, (66, 82, 96), .95, photo='cotton_jersey', pmix=.4, tile=1.0, bump=.004, grime=.5, drip=0, dust=.10, big=.18, wear=0, fine=.002, ao=.65); z = np.abs((v / .30 + .32 * np.abs((u / .62) % 1 - .5) * 2) % 1 - .5) * 2; k = np.clip(1 - z, 0, 1); pad = np.sqrt(np.clip(z, 0, 1)); H = H + pad * .045; B = B * (.62 + .42 * pad)[:, None]; st = (k > .93) & (np.sin(u * 95) > -.2); B[st] = L3((150, 146, 130)) * .8
    o = step(g.noise(1.0, 5, 5), .60, .68); B = mix(B, L3((22, 21, 20)), o * .7); s = step(g.q[:, 0] - g.w + .55 + (g.noise(2, 4, 6) - .5) * .7, 0, .35); return mix(B, L3((44, 32, 24)), s * .8), R - .15 * o, H, M


T['quilt'] = m_quilt
add('overall', col=(52, 68, 88), rough=.95, photo='denim_fabric', pmix=.55, tile=1.3, bump=.007, grime=.6, drip=0, dust=.1, big=.2, wear=.3, wearcol=(92, 104, 118), weard=.03, layers=(folds(2.2, .07), folds(5, .025, seed=44)))
add('stovegreen', col=(58, 74, 60), rough=.45, rust=.24, wear=.5, wearcol=(112, 98, 80), weard=.022, grime=.6, drip=.3, dust=.15)
add('stoveiron', col=(40, 38, 37), rough=.6, rust=.5, wear=.3, grime=.7, drip=0, dust=.1)
add('burner', col=(120, 104, 74), rough=.5, rust=.2, grime=.9, drip=0, dust=0)
add('peltre', col=(38, 62, 98), rough=.2, grime=.5, drip=.3, dust=.08, big=.08, fine=.0003, layers=(lambda g, B, R, H, M: (lambda c, q: (mix(mix(B, L3((206, 206, 196)), (c < .22) * .9), L3((22, 20, 19)), q), R + .4 * q, H - .003 * q, M))(g.cells(16, 3)[0], step(g.noise(2.0, 5, 71), .70, .72)),))
add('potblack', col=(28, 26, 25), rough=.75, grime=.3, drip=0, dust=.1)
add('crate', col=(140, 112, 78), rough=.76, photo='rough_wood', tile=2.0, pmix=1, bump=.012, wear=.3, wearcol=(170, 144, 108), weard=.03, grime=.6, drip=.2, dust=.15, big=.22)


def m_bonnet(g):
    """the pickup's bonnet: green, blistered, burnt to grey in the middle where the engine stood"""
    x, z = g.p[:, 0], g.p[:, 2]; B, R, H, M = surf(g, (70, 108, 100), .42, rust=.34, wear=.35, wearcol=(126, 118, 104), weard=.03, grime=.5, drip=0, dust=.22, big=.2, layers=(scuffs(.5, (120, 132, 124)),)); r = 1.12 - np.hypot((x - .5) / 1.9, (z + .55) / 1.35) + (g.noise(1.0, 6, 4) - .5) * 1.0; a = step(r, .05, .30); c, h, _, _ = g.photo('acg:Rust006', 2.6, 'p'); B = mix(B, c * np.array((.62, .46, .40), F), a); b = step(r, .34, .62); B = mix(B, L3((112, 106, 100)) * (.7 + .6 * g.noise(5, 4, 6))[:, None], b); edge = np.exp(-((r - .06) / .05) ** 2); d, _ = g.cells(9, 7); bl = edge * step(.5 - d, 0, .3); return mix(B, L3((28, 24, 22)), edge * .7), R + .4 * a, H + bl * .02 + a * (h - .5) * .01, M


T['bonnet'] = m_bonnet
add('bonnetunder', col=(52, 48, 45), rough=.8, rust=.6, grime=.6, drip=0, dust=.1)
add('lampcage', col=(134, 136, 134), rough=.34, rust=.3, wear=.2, grime=.5, drip=0, dust=.1)
add('lampshell', col=(152, 150, 142), rough=.38, rust=.2, wear=.3, wearcol=(100, 92, 82), weard=.02, grime=.5, drip=0, dust=.1)
add('lampwhite', col=(214, 210, 198), rough=.4, grime=.35, drip=0, dust=0)
add('lampgrip', col=(150, 66, 32), rough=.7, grime=.7, drip=0, dust=.2, wear=.4, wearcol=(96, 50, 34), weard=.02, layers=(ribs(0, .07, .012, dark=.35),))
add('cord', col=(38, 38, 38), rough=.7, grime=.2, drip=0, dust=.3)
add('standyellow', col=(184, 138, 36), rough=.45, rust=.2, wear=.6, wearcol=(90, 84, 76), weard=.025, grime=.55, drip=.2, dust=.25)
add('halo', col=(38, 39, 40), rough=.5, rust=.1, wear=.5, wearcol=(108, 104, 98), weard=.02, grime=.4, drip=0, dust=.3, layers=(grooves(1, .10, .03, .02, .5),))


def cot():
    """camp bed 6.4 x 2.9; the pillow is his brother's rolled up overall"""
    L, W, Y = 6.4, 2.86, 1.34; s = H_.unit('cot', ground=0, w=.9)
    for x in (-W / 2, W / 2): s.box((x, Y, 0), (.17, .17, L), 'cotwood', bev=.02, share='rail')
    for z in (-2.55, 0, 2.55):
        for sg in (-1, 1): a = math.degrees(math.atan2(Y - .16, W - .55)); s.box((0, Y / 2 + .02, z + sg * .055), (sqrt((W - .3) ** 2 + (Y - .06) ** 2), .15, .10), 'cotwood', bev=.015, rot=rz(sg * a), share='leg')
        s.cyl((0, Y / 2 + .02, z - .13), (0, Y / 2 + .02, z + .13), .035, 'lampcage', n=8, sw=True)
        for x in (-1, 1): s.box((x * (W / 2 - .16), .06, z), (.22, .12, .30), 'cotwood', bev=.015, share='foot')
    sag = lambda u, v: ((u - .5) * (W + .10), Y + .095 - .26 * sin(pi * u) ** .8 * (.6 + .4 * sin(pi * v)), (.5 - v) * L); s.grid(sag, 6, 6, 'cotcanvas', two=True, thick=.02, dens=.62)
    for x in (-1, 1): s.box((x * (W / 2 + .055), Y - .01, 0), (.05, .21, L), 'cotcanvas', skip='X' if x < 0 else 'x', dens=.5, share='wrap')
    k = H_.unit('quilt', ground=0, w=.92); n1, n2 = 12, 14
    def cover(u, v):
        x = -1.62 + u * 3.75; z = 2.95 - v * 4.55; w = min(1, max(0, (x + W / 2) / W)); y = Y + .15 - .24 * sin(pi * w) ** .8; f = .10 * sin(z * 2.3 + x * 1.1) * (.4 + .6 * sin(x * 2.1 + 1)) + .06 * sin(z * 5.1 - x * 2.2)
        if x > W / 2 + .07: d = x - W / 2 - .07; y = Y + .15 - d * 1.0; x = W / 2 + .13 + .10 * sin(z * 3.2) * min(1, d * 1.6) + .04 * d; y += .03 * sin(z * 4)
        elif x < -W / 2 - .02: d = -W / 2 - .02 - x; y = Y + .13 - d; x = -W / 2 - .11 - .05 * sin(z * 2.7) * min(1, d * 3)
        else: y += max(0, f) * .9 + .035
        if v > .86: q = (v - .86) / .14; y += .16 * sin(pi * q) * (1 if -W / 2 < x < W / 2 else 0); z += .30 * q                                  # thrown back at the upper end
        return (x, y, z)
    k.grid(cover, n1, n2, 'quilt', two=True, thick=.03); p = H_.unit('overall', ground=None, w=1.1); seg = []
    for i in range(9): t = i / 8; r = (.30, .34, .36, .35, .37, .36, .35, .33, .27)[i]; seg.append([(-1.12 + 2.24 * t + .03 * sin(a * 2 + i), Y + .22 + r * .82 * sin(a) * (1 if sin(a) > 0 else .62), -2.62 + r * 1.06 * cos(a) + .03 * sin(i * 2.1)) for a in [2 * pi * j / 10 for j in range(10)]])
    p.loft([q[::-1] for q in seg], 'overall'); p.tube([(-.42 + .02 * cos(a), Y + .23 + .335 * sin(a), -2.62 + .40 * cos(a)) for a in [2 * pi * i / 12 for i in range(12)]], .035, 'cotcanvas', n=5, closed=True, flatten=(1.6, .6), sw=True); return s, k, p


def stove():
    """two burner camp stove, no flame"""
    s = H_.unit('stove', ground=0, w=1.1, sc=.8); W, D, HH = 1.86, 1.02, .36
    s.box((0, HH / 2 + .03, 0), (W, HH, D), 'stovegreen', bev=.035, skip='Y'); s.box((0, HH + .005, 0), (W - .10, .03, D - .10), 'stoveiron', bev=.006, skip='y')
    for x in (-.44, .44):
        s.lathe((x, HH + .02, -.05), [(.20, 0), (.20, .035), (.14, .05), (.13, .085), (.05, .095), (0, .095)], 'burner', n=14, share='burn'); s.cyl((x, .20, D / 2), (x, .20, D / 2 + .07), .07, 'stoveiron', n=10, bev=.01, caps='b', share='knob'); s.box((x, .20, D / 2 + .085), (.03, .12, .04), 'stoveiron', skip='z', sw=True)
    for i in range(5): s.tube([(-.86 + i * .43, HH + .15, -.44), (-.86 + i * .43, HH + .15, .36)], .016, 'stoveiron', n=5, sw=True)
    for z in (-.44, .36): s.tube([(-.88, HH + .02, z), (-.88, HH + .15, z), (.88, HH + .15, z), (.88, HH + .02, z)], .018, 'stoveiron', n=5, sw=True)
    s.tube(bez([(W / 2 - .02, .16, .1), (W / 2 + .22, .13, .16), (W / 2 + .30, .06, .42), (W / 2 + .10, .04, .74), (W / 2 - .30, .05, .92)], 3), .028, 'cord', n=6, sw=True)
    l = H_.unit('stovelid', w=1.0, sc=.8); l.box((0, .40, 0), (W, .80, .05), 'stovegreen', bev=.015); [l.box((sg * (W / 2 - .02), .36, .10), (.03, .72, .16), 'stovegreen', bev=.008, share='ls') for sg in (-1, 1)]; L0 = Shape(H_); L0.join(l, (0, HH + .03, -D / 2 + .03), rx(-6))
    c = H_.unit('pot', ground=0, w=1.1, sc=.7); c.lathe((0, 0, 0), [(0, 0), (.29, 0), (.33, .03), (.35, .10), (.32, .40), (.24, .62), (.215, .66), (.235, .69)], 'peltre', n=16); c.lathe((0, .685, 0), [(.225, 0), (.20, .05), (.06, .10), (0, .10)], 'peltre', n=16); c.ball((0, .81, 0), .045, 'potblack', n=8, m=5, sw=True); c.tube(bez([(-.24, .60, 0), (-.50, .58, 0), (-.54, .34, 0), (-.34, .16, 0)], 3), .030, 'potblack', n=6, flatten=(1.3, .8), sw=True); c.loft([ring([(.10 * k * cos(a), .13 * k * sin(a)) for a in [2 * pi * j / 8 for j in range(8)]], p, ry(90) @ rx(-e)) for p, k, e in (((.27, .34, 0), 1, 20), ((.44, .50, 0), .62, 42), ((.52, .64, 0), .48, 40))], 'peltre', caps='b'); return s, L0, c


def crate_table():
    """the pickup's bonnet on two fruit crates"""
    c = Shape(H_, 'cr', .85); W, HH, D = 1.72, 1.98, 1.36
    for x in (-1, 1):
        for z in (-1, 1): c.box((x * (W / 2 - .09), HH / 2, z * (D / 2 - .09)), (.15, HH, .15), 'crate', share='post', dens=.8)
    for i, y in enumerate((.17, .62, 1.10, 1.58, 1.86)):
        h = .28 if i < 4 else .20
        for z in (-1, 1): c.box((0, y, z * (D / 2 + .02)), (W, h, .07), 'crate', bev=.010, share='sl%d' % (i % 3 if i < 4 else 4))
        for x in (-1, 1): c.box((x * (W / 2 + .02), y, 0), (.07, h, D), 'crate', bev=.010, share='ss%d' % (i % 2 if i < 4 else 4))
    s = H_.unit('crates', ground=0); s.join(c, (-1.12, 0, .05), ry(4)); s.join(c, (1.18, 0, -.08), ry(-7)); b = H_.unit('bonnet', w=1.0, reach=1.5); L, D2 = 4.9, 3.3; Y = HH + .06
    def top(u, v): x = (u - .5) * L; z = (.5 - v) * D2 * (1 - .10 * abs(u - .5) * 2 * (v > .5)); e = max(abs(u - .5) * 2, abs(v - .5) * 2); return (x, Y + .10 - .26 * max(0, e - .82) ** 1.3 * 3.2 + .035 * (abs(x) < .9) * sin(pi * v), z)
    b.grid(top, 12, 10, 'bonnet', two=True, thick=.03, back='bonnetunder', dens=1.0)
    for x in (-1.3, 0, 1.3): b.box((x, Y + .02, -.02), (.18, .08, D2 * .72), 'bonnetunder', skip='Y', dens=.35, share='ribs')
    return s, b, Y + .10


def trouble_light():
    """the lamp a mechanic hangs under a bonnet: hook, cage, half a tin shade, long cord"""
    s = H_.unit('tlamp', w=1.6, reach=.6, sc=.5); s.tube(bez([(.10, -.05, 0), (.085, .03, 0), (0, .06, 0), (-.085, .02, 0), (-.06, -.10, 0), (0, -.17, 0), (0, -.28, 0)], 3), .016, 'lampcage', n=5, sw=True); s.cyl((0, -.26, 0), (0, -.32, 0), .075, 'lampcage', n=10, sw=True)
    n = 8
    for i in range(n): a = 2 * pi * i / n; c, d = cos(a), sin(a); s.tube([(.06 * c, -.31, .06 * d), (.19 * c, -.44, .19 * d), (.21 * c, -.70, .21 * d), (.15 * c, -.98, .15 * d)], .010, 'lampcage', n=4, sw=True, caps=False)
    for y, r in ((-.52, .205), (-.80, .195)): s.tube([(r * cos(a), y, r * sin(a)) for a in [2 * pi * i / 14 for i in range(14)]], .010, 'lampcage', n=4, closed=True, sw=True)
    def sh(u, v): a = pi + pi * u; r = (.19, .225, .215, .155)[min(3, int(v * 3.001))]; y = -.36 - v * .62; return (r * cos(a) * 1.05, y, r * sin(a) * 1.05)
    s.grid(sh, 8, 3, 'lampshell', back='lampwhite', two=True, thick=.006)
    s.lathe((0, -1.66, 0), [(.0, 0), (.075, .0), (.095, .03), (.095, .60), (.115, .64), (.15, .67), (.15, .72), (0, .72)], 'lampgrip', n=12); s.tube(bez([(0, -1.65, 0), (.02, -1.95, .04), (.24, -2.22, .10), (.62, -2.10, .06), (.92, -1.40, -.04), (1.06, -.55, -.10), (1.10, -.02, -.12)], 5), .024, 'cord', n=5, sw=True)
    g = Shape(H_); g.lathe((0, -.96, 0), [(.04, 0), (.05, .10), (.105, .24), (.115, .33), (.07, .42), (0, .44)], 'lampwhite', n=10, sw=True); return s, g


def stand_lamp():
    s = H_.unit('stand', ground=0, w=1.0, sc=.8); r = .038; W, D = 1.25, .95
    for x in (-1, 1): s.tube([(x * W / 2, r, D / 2), (x * W / 2, r, -D / 2), (x * W / 2 * .92, .9, -D / 2 + .18), (x * W / 2 * .92, 1.02, -D / 2 + .30), (x * W / 2 * .92, .96, .0), (x * W / 2, .05, D / 2 - .06)], r, 'standyellow', n=7, share='st1')
    for z, y in ((-D / 2, r), (D / 2, r), (-D / 2 + .30, 1.02)): s.tube([(-W / 2 * (.92 if y > .5 else 1), y, z), (W / 2 * (.92 if y > .5 else 1), y, z)], r, 'standyellow', n=7, share='st2')
    s.tube([(-.36, 1.02, -D / 2 + .30), (-.36, 1.36, -.12), (.36, 1.36, -.12), (.36, 1.02, -D / 2 + .30)], .030, 'standyellow', n=6); s.tube(bez([(.1, 1.2, -.3), (.2, .5, -.55), (.5, .06, -.75), (1.0, .03, -.5), (1.35, .03, -.75)], 4), .024, 'cord', n=5, sw=True)
    h = H_.unit('halo', w=1.2, sc=.6); h.loft([ring(round_poly([(-a, -c), (a, -c), (a, c), (-a, c)], .03, 1), (0, 0, z)) for a, c, z in ((.27, .17, -.17), (.33, .22, -.10), (.36, .26, .06), (.40, .30, .08), (.40, .30, .13))], 'halo', caps='a'); h.loft([ring(round_poly([(-a, -c), (a, -c), (a, c), (-a, c)], .02, 1)[::-1], (0, 0, z)) for a, c, z in ((.36, .26, .13), (.30, .20, .02))], 'lampwhite', caps='', sw=True); h.loft([ring(round_poly([(-a, -c), (a, -c), (a, c), (-a, c)], .02, 1), (0, 0, .13)) for a, c in ((.40, .30), (.36, .26))], 'halo', caps='', sw=True)
    g = Shape(H_); g.poly([(-.31, -.21, .05), (.31, -.21, .05), (.31, .21, .05), (-.31, .21, .05)], 'lampwhite', sw=True); g.box((0, 0, .056), (.46, .05, .02), 'lampwhite', skip='z', sw=True); P = (0, 1.40, -.06); a, c = Shape(H_), Shape(H_); a.join(h, P, rx(-12)); c.join(g, P, rx(-12)); return s, a, c, P


def room(b):
    c, k, p = cot(); s1, s2, s3 = stove(); t1, t2, ty = crate_table(); l1, l2 = trouble_light(); w1, w2, w3, wp = stand_lamp(); H_.pack().survey(rays=36).paint(T).save(); st = 'SQ_Room'; warm = dict(color=(255, 214, 160), neon=True, material='Neon')
    b.model('Hd_Cot', {'Frame': Part(c, st), 'Blanket': Part(k, st), 'Pillow': Part(p, st)}, 'hideout', 'camp bed; blanket = moving blanket of the shop, pillow = his brother\'s rolled up overall. Head at -z', collide=[((0, .75, 0), (3.0, 1.5, 6.4), 0)], spots={'sit': (1.5, 1.45, .6), 'lie': (0, 1.55, 0), 'head': (0, 1.85, -2.6)}, kind='cloth', tags=['use'])
    b.model('Hd_Stove', {'Stove': Part(s1, st), 'Lid': Part(s2, st), 'Pot': Part(s3, st)}, 'hideout', 'no flame. Pot can be taken away, it stands on spots.pot', hinges={'Lid': {'at': [0, .39, -.48], 'axis': 'x', 'open': 0, 'closed': 95}}, spots={'pot': (-.44, .52, -.05)}, kind='metal', tags=['use']) if False else None
    q = Shape(H_); q.join(s3, (-.44, .52, -.05), ry(-28)); b.model('Hd_Stove', {'Stove': Part(s1, st), 'Lid': Part(s2, st), 'Pot': Part(q, st)}, 'hideout', 'two burner camp stove without a flame. Pot can be hidden', hinges={'Lid': {'at': [0, .39, -.48], 'axis': 'x', 'open': 0, 'closed': 95}}, spots={'steam': (-.1, 1.25, .2)}, kind='metal', tags=['use'])
    b.model('Hd_Table', {'Crates': Part(t1, st), 'Bonnet': Part(t2, st)}, 'hideout', 'the burnt bonnet of the pickup on two fruit crates. Top at y %.2f, flat in the middle 3.6 x 2.4' % ty, collide=[((0, ty / 2, 0), (4.7, ty, 3.1), 0)], spots={'top': (0, ty + .01, 0)}, kind='metal', cover=False)
    b.model('Hd_TroubleLight', {'Lamp': Part(l1, st), 'Bulb': Part(l2, None, **warm)}, 'hideout', 'the hand lamp of a mechanic, hangs from its hook; the shade is at the back (-z), light falls to +z. Cord ends at x 1.1', pivot='hang point', hinges={'Lamp': {'at': [0, 0, 0], 'axis': 'z', 'swing': 5}, 'Bulb': {'at': [0, 0, 0], 'axis': 'z', 'swing': 5}}, lights=[{'at': [0, -.72, .12], 'kind': 'Spot', 'dir': [0, -.35, .94], 'color': [255, 206, 146], 'angle': 150, 'range': 20}], kind='metal', tags=['breakable'])
    b.model('Hd_StandLamp', {'Stand': Part(w1, st), 'Head': Part(w2, st), 'Glass': Part(w3, None, color=(255, 236, 206), neon=True, material='Neon')}, 'hideout', 'low work lamp, shines to +z, a little up', hinges={'Head': {'at': list(wp), 'axis': 'x', 'min': -40, 'max': 40}, 'Glass': {'at': list(wp), 'axis': 'x', 'min': -40, 'max': 40}}, lights=[{'at': [0, 1.42, .16], 'kind': 'Spot', 'dir': [0, .21, .98], 'color': [255, 232, 200], 'angle': 110, 'range': 40}], collide=[((0, .7, 0), (1.3, 1.4, 1.0), 0)], kind='metal', tags=['breakable'])


# ================================================================ burnt things, targets, sacks
K_ = Atlas('SQ_Burnt', 1024, seed=71, rsize=512)


def m_charwood(g):
    """burnt beam: blocks of coal, ash on the edges, brown wood where the fire did not get through"""
    k = g.seams(1.5, 4, (.55, 1, 1)); k2 = g.seams(4.2, 5, (.6, 1, 1)); B = np.repeat(L3((33, 30, 28))[None], g.size, 0) * (.55 + .7 * step(k, .02, .30) + .25 * g.noise(9, 3, 2))[:, None]; n = g.noise(.55, 4, 7); d = step(g.n[:, 1], .1, .9) * step(g.noise(1.6, 4, 9), .42, .7); B = mix(B, L3((132, 126, 118)), d * .55); e = np.exp(-(g.ex / .07) ** 1.5) * step(g.noise(4, 4, 11), .45, .6); B = mix(B, L3((120, 113, 104)), e * .5)
    c, h, _, _ = g.photo('rough_wood', 2.0); w = step(n, .66, .74); B = mix(B, c * .30, w); sh = step(g.noise(6, 3, 3), .62, .75) * (1 - w); H = -.035 * (1 - step(k, .02, .22)) - .012 * (1 - step(k2, .02, .2)); H = H * (1 - w) + w * (h - .5) * .01; return B * (.45 + .55 * g.ao)[:, None], np.clip(.82 - .30 * sh, .3, .95), H, None


T['charwood'] = m_charwood


def m_banner(g):
    """under side of an old advertising banner used as a roof: the print shines through, water stains, leaves lie on top"""
    u, v = g.p[:, 0] / 8.8 + .5, g.p[:, 2] / 6.8 + .5; B = np.repeat(L3((186, 186, 176))[None], g.size, 0); x, y = u * 8.8, v * 6.8; w = (g.noise(.5, 3, 3) - .5) * .25; q = np.hypot((x - 2.6), (y - 3.6)) + w; a = 1 - step(q, 1.95, 2.02); B = mix(B, L3((206, 146, 96)), a * .62); s = np.hypot(x - 2.0, y - 4.3) + w; B = mix(B, L3((224, 186, 140)), (1 - step(s, .3, .9)) * .5); lf = 1 - step(np.abs((y - 1.35) - .45 * np.sin((x - 2.3) * 1.5)) + np.abs(x - 3.1) * .32, .30, .36); B = mix(B, L3((120, 146, 110)), lf * .55); bd = step(x, 5.35, 5.4); B = mix(B, L3((112, 136, 160)), bd * .55)
    for i, (yy, hh) in enumerate(((1.2, .62), (2.2, .62), (3.5, .3), (4.1, .3))): t = (np.abs(y - yy) < hh / 2) & (x > 5.8) & (x < 8.2 - .5 * (i % 2)) & (((x * (2.2 if hh > .5 else 4)) % 1) > .22); B[t] = B[t] * .45 + L3((214, 212, 200)) * .5
    c, h, _, _ = g.photo('cotton_jersey', .8, 'p'); st = g.noise(.8, 6, 5); ring_ = np.exp(-((st - .56) / .012) ** 2); B = mix(B, L3((104, 86, 58)), ring_ * .5 + step(st, .56, .7) * .28); l, wl = g.cells(1.5, 6); leaf = (l < .15) & (wl > .45); B[leaf] *= .35; so = step(np.hypot(u - .5, v - .5) + (g.noise(1.2, 4, 7) - .5) * .4, .36, .62); B = mix(B, L3((40, 36, 32)), so * .72); H = (g.noise(1.1, 4, 8) - .5) * .06 + h * .003; ho = np.minimum(np.abs((x + .1) % 1.1 - .1), 1); return B * (.7 + .3 * g.ao)[:, None], np.full(g.size, .5, F) + .2 * so, H, None


T['banner'] = m_banner
add('rope', col=(150, 134, 100), rough=.9, grime=.5, drip=0, dust=.1)
add('steelburnt', col=(104, 94, 86), rough=.78, photo='acg:Rust006', pcol=.35, pmix=.6, tile=3, by='p', rust=.62, rustcol=(.62, .46, .38), wear=.3, wearcol=(140, 134, 126), grime=.7, grimecol=(26, 23, 21), drip=.3, dust=.45, dustcol=(140, 134, 126), layers=(worn((72, 96, 92), .35, 1.1, 51, .003, .62, .5), worn((34, 30, 28), .55, .7, 53, 0, .52)))
add('ash', col=(112, 108, 102), rough=.95, big=.3, speck=.25, grime=.5, grimecol=(30, 28, 26), drip=0, dust=0, fine=.02, layers=(lambda g, B, R, H, M: (lambda d, w: (mix(B, L3((26, 24, 23)), ((d < .32) & (w > .5)) * .8), R, H + ((d < .32) & (w > .5)) * .02, M))(*g.cells(5, 3)),))
add('hub', col=(136, 138, 138), rough=.32, rust=.30, wear=.3, wearcol=(182, 182, 178), grime=.6, drip=.2, dust=.2, layers=(scuffs(.8, (176, 176, 172)),))
add('disc', col=(112, 104, 98), rough=.5, rust=.55, wear=.4, wearcol=(156, 152, 148), grime=.5, drip=.2, dust=.15)
add('discface', col=(150, 148, 144), rough=.34, rust=.22, wear=0, grime=.4, drip=0, dust=0, layers=(ribs(0, .045, .003, dark=.18),))
add('canrust', col=(146, 142, 134), rough=.42, rust=.44, wear=.3, wearcol=(180, 178, 172), weard=.02, grime=.5, drip=.2, dust=.2, layers=(lambda g, B, R, H, M: (lambda w: (B * (.9 + .1 * w)[:, None], R, H + .010 * w, M))(np.where(np.abs(g.p[:, 1] - .24) < .15, .5 + .5 * np.cos(2 * pi * g.p[:, 1] / .05), .5)),))
add('oldplank', col=(126, 114, 96), rough=.85, photo='rough_wood', tile=2.2, pmix=1.05, bump=.018, grime=.6, drip=.3, dust=.2, wear=.3, wearcol=(166, 152, 128), weard=.03, foot=.4)


def m_sack(g):
    """white woven feed sack, sun and dirt, one washed out blue stripe"""
    B, R, H, M = surf(g, (196, 190, 172), .8, grime=.7, grimecol=(84, 70, 50), drip=.3, dust=.5, big=.18, speck=.05, wear=0, fine=.001, layers=(weave(15, .004, .20), folds(1.5, .05))); s = 1 - step(np.abs(g.p[:, 0] - .1 + (g.noise(1, 3, 5) - .5) * .1), .10, .115); s2 = 1 - step(np.abs(g.p[:, 0] - .36 + (g.noise(1, 3, 5) - .5) * .1), .04, .05); k = np.maximum(s, s2) * step(g.noise(5, 4, 6), .3, .55); return mix(B, L3((74, 98, 128)), k * .5), R, H, M


T['sack'] = m_sack


def beam(at_, L, w=.80, h=.80, seed=1, broken='b', n=9, mat='charwood', dens=1.0):
    """burnt beam along x, foot at y 0"""
    r = np.random.RandomState(seed); base = round_poly([(-w / 2, -h / 2), (w / 2, -h / 2), (w / 2, h / 2), (-w / 2, h / 2)], .10, 1); k = len(base); rings, er = [], r.uniform(.86, 1.0, k)
    for i in range(n + 1):
        t = i / n; er = np.clip(er + r.uniform(-.09, .09, k), .66, 1.03); g = 1 - .16 * sin(pi * t) * r.uniform(.4, 1); p = np.array(base) * er[:, None] * g; x = np.full(k, (t - .5) * L)
        rings.append(np.stack([x, p[:, 1], -p[:, 0]], 1))
    for side in broken: # splintered end: two more rings, points of different length
        i = -1 if side == 'b' else 0; s_ = 1 if side == 'b' else -1; e = rings[i]; q = e.copy(); q[:, 0] += s_ * r.uniform(.05, .55, k); q[:, 1:] *= r.uniform(.55, .9, k)[:, None]; q2 = q.copy(); q2[:, 0] += s_ * r.uniform(.0, .5, k); q2[:, 1:] *= .35
        rings = rings + [q, q2] if side == 'b' else [q2, q] + rings
    s = Shape(K_, 'b'); s.loft(rings, mat, dens=dens); return s


def burnt(b):
    s1 = K_.unit('beam_a', ground=-.40, w=.95); s1.join(beam(0, 10, seed=3, broken='')); s2 = K_.unit('beam_b', ground=-.40, w=.95); s2.join(beam(0, 6.4, seed=8, broken='b', n=6)); st = 'SQ_Burnt'
    A1 = Shape(K_); A1.join(s1, (0, .40, 0)); A2 = Shape(K_); A2.join(s2, (0, .40, 0)); pile = Shape(K_); pile.join(s1, (-.2, .42, -.75), ry(6)); pile.join(s2, (.6, .44, .62), ry(-9)); pile.join(s1, (-.3, 1.22, -.15), ry(-3) @ rz(4), .94); pile.join(s2, (1.1, 1.82, -.2), ry(24) @ rz(-13), .90); pile.join(s2, (-2.4, 1.75, .3), ry(160) @ rz(9), .86); ash = K_.unit('ashheap', ground=0, w=.6)
    def heap(u, v): x, z = (u * 2 - 1), (1 - v * 2); r = max(abs(x), abs(z)); a = math.atan2(z, x); k = r / max(1e-6, hypot_(x, z)) if r else 1; X, Z = x * k, z * k; R = min(1, hypot_(X, Z)); return (X * 2.6 * (1 + .12 * sin(3 * a)), .42 * (1 - R ** 1.6) * (1 + .3 * sin(X * 4 + 1) * cos(Z * 5)) + .02 * sin(9 * X) * (1 - R), Z * 1.7 * (1 + .10 * cos(4 * a)))
    ash.grid(heap, 10, 8, 'ash'); pile.join(ash, (.1, 0, 0), None, (1.5, 1.2, 1.4))
    b.model('Hd_BeamLong', {'Beam': Part(A1, st)}, 'burnt', 'burnt roof beam along x', collide=[((0, .4, 0), (10, .8, .8), 0)], kind='wood'); b.model('Hd_BeamBroken', {'Beam': Part(A2, st)}, 'burnt', 'splintered end to +x', collide=[((0, .4, 0), (6.6, .8, .8), 0)], kind='wood'); b.model('Hd_BeamPile', {'Beams': Part(pile, st)}, 'burnt', 'fallen roof beams on ash, cover', collide=[((0, 1.05, 0), (9.0, 2.1, 2.4), 0), ((-1.2, 1.8, 0), (4.4, 1.2, 1.3), 5)], kind='wood', cover=True)
    h = Shape(K_); h.join(ash); b.model('Hd_AshHeap', {'Ash': Part(h, st)}, 'burnt', 'low heap of ash and coal', kind='sand')
    # the hole in the roof with the banner over it. y 0 = under side of the ceiling
    r = np.random.RandomState(5); rim = K_.unit('rim', w=.75, reach=2); z = -2.95
    for i in range(7):
        w = .84; zc = z + w / 2; dz = abs(zc) / 2.95
        for sg in (-1, 1):
            x0, x1 = 4.35, 1.35 + 2.3 * dz ** 2.2 + r.uniform(-.25, .35); jag = [(x1 + r.uniform(-.25, .35), zc + w / 2 - .02 - (w - .04) * j / 4) for j in range(5)]; P = [(sg * x0, -(zc - w / 2 + .02)), (sg * x0, -(zc + w / 2 - .02))] + [(sg * x, -zz) for x, zz in jag]; rim.prism(P, -.03, .10, 'charwood', plane='xz', dens=.9)
        z += w
    for x, seed in ((-2.5, 21), (.35, 22), (3.1, 23)): q = beam(0, 6.6, .34, .56, seed, '' if x != .35 else 'b', 6); rim.join(q, (x, .40, 0 if x != .35 else -.9), ry(90) if x != .35 else ry(90) @ rz(0), (1 if x != .35 else .62, 1, 1))
    hangb = beam(0, 2.4, .32, .5, 24, 'a', 4); rim.join(hangb, (.42, -.42, 2.25), ry(-90) @ rz(34)); t = K_.unit('banner', w=.80, reach=.8)
    def sag(u, v): x, z = (u - .5) * 8.8, (.5 - v) * 6.8; r1 = max(0, 1 - hypot_((x + .7) / 3.2, (z - .3) / 2.4)); return (x, .98 - .62 * sin(pi * u) * sin(pi * v) - .42 * r1 ** 1.5 + .05 * sin(x * 2.4 + z) + .04 * sin(z * 3.7 - x), z)
    t.grid(lambda u, v: sag(1 - u, v), 12, 10, 'banner'); up = Shape(K_); rp = K_.unit('ropes', reach=.3)
    for x, z in ((-4.2, -3.2), (4.2, -3.2), (4.2, 3.2), (-4.2, 3.2), (0, 3.3), (0, -3.3)): rp.tube([(x, 1.0, z), (x * 1.16, .82, z * 1.18)], .035, 'rope', n=5, sw=True)
    b.model('Hd_RoofHole', {'Rim': Part(rim, st), 'Banner': Part(t, st), 'Ropes': Part(rp, st)}, 'burnt', 'burnt hole in the ceiling (opening about 5.2 x 4.4, the rim covers 8.7 x 5.9) with an old advertising banner stretched over it. By day the light comes through: put a soft light above, Banner may get a little glow', pivot='under side of the ceiling, middle', lights=[{'at': [0, .5, 0], 'kind': 'Point', 'color': [226, 214, 190], 'range': 16, 'when': 'day'}], kind='wood')
    # steel cabinet and shelf that went through the fire
    c = K_.unit('cab', ground=0, w=.72); W, HH, D = 2.5, 5.7, 1.45
    c.box((0, HH / 2, -D / 2 + .03), (W, HH, .06), 'steelburnt', skip=''); [c.box((sg * (W / 2 - .03), HH / 2, 0), (.06, HH, D), 'steelburnt', bev=.01, share='cs') for sg in (-1, 1)]; [c.box((0, y, 0), (W - .12, .06, D - .06), 'steelburnt', share='cb%d' % (y in (.2, HH - .03))) for y in (.2, 1.95, 3.55, HH - .03)]
    for i, (x, y, k) in enumerate(((-.5, 1.98, 1), (.45, 1.98, .7), (.1, .23, 1.1), (-.35, 3.58, .8))): c.soft((x, y + .16 * k, .02), (.95 * k, .40 * k, .80 * k), 'ash', n=(3, 2, 3), p=2.6, share='lump', skip='y')
    c.join(_door(), (-W / 2 + .06, 0, D / 2)); dr = K_.unit('cabdoor', w=.72, ground=0); dr.join(_door()); d2 = Shape(K_); d2.join(dr, (W / 2 - .06, 0, D / 2), ry(118), mirror=True)
    b.model('Hd_BurntCabinet', {'Cabinet': Part(c, st), 'Door': Part(d2, st)}, 'burnt', 'one door hangs open', collide=[((0, HH / 2, 0), (W, HH, D), 0)], hinges={'Door': {'at': [W / 2 - .06, 0, D / 2], 'axis': 'y', 'open': 0, 'closed': -118}}, kind='metal')
    f = K_.unit('shelf', ground=0, w=.72); W, HH, D = 5.0, 6.3, 1.5
    for x in (-1, 1):
        for z in (-1, 1): f.box((x * W / 2, HH / 2, z * D / 2), (.12, HH, .12), 'steelburnt', share='sp', rot=rz(x * .8))
    for i, (y, sg_) in enumerate(((.45, .05), (2.2, .34), (4.0, .22), (5.9, .55))): f.grid(lambda u, v, y=y, k=sg_: ((u - .5) * W, y - k * sin(pi * u) ** 1.4 * (1 + .4 * (v - .5)), (.5 - v) * D), 6, 1, 'steelburnt', two=True, thick=.10, share='sb', dens=.7)
    cn = Shape(K_, w=.9); cn.lathe((0, 0, 0), [(.30, 0), (.31, .02), (.305, .55), (.32, .58), (.29, .59), (.285, .52), (0, .50)], 'steelburnt', n=10)
    for x, y, a in ((-1.7, .43, 0), (-1.0, 2.0, 8), (1.5, 2.08, 0), (1.9, .45, 0), (.4, 1.86, 0)): f.join(cn, (x, y, .1), rz(a))
    f.join(cn, (.2, 4.08, .2), rx(90)); [f.soft((x, y, .0), (1.2, .34, .9), 'ash', n=(3, 2, 3), p=2.4, share='lump', skip='y') for x, y in ((-1.6, 3.95), (1.3, 3.96), (0, .52))]
    b.model('Hd_BurntShelf', {'Shelf': Part(f, st)}, 'burnt', 'bent rack with paint cans and ash', collide=[((0, HH / 2, 0), (5.2, HH, 1.7), 0)], kind='metal')
    ch = K_.pic('chair', 256, *ph.pics('plastic_monobloc_chair_01')[:3]) if False else ph.field(K_, 'chair', 256, 'plastic_monobloc_chair_01', tone=(.62, .54, .44), sat=.8); m = ph.shape(K_, 'chair', ch, 1.0, zero='foot'); K_.units['chair'] = m; m.ground, m.reach = 0, 1.2
    m.nr = [None] * len(m.nr); m.bend(_melt); b.model('Hd_MeltedChair', {'Chair': Part(m, st)}, 'burnt', 'the plastic chair that stood too near', kind='plastic')
    targets(b); sacks(b); K_.pack().survey(rays=32).paint(T).save()


def _melt(p): y = p[1]; k = min(1, y / 2.9); lean = .55 * k ** 2; s = 1 - .30 * k * (1 + .5 * (p[0] > .2)); return np.array([p[0] * (1 + .10 * k) + lean + .10 * sin(p[2] * 3) * k, max(0, y * s - .22 * max(0, sin(p[0] * 2.4 + 1)) * k), p[2] * (1 + .08 * k) - .30 * k ** 2 + .08 * sin(p[0] * 4) * k])


def hypot_(a, b): return math.hypot(a, b)


def _door():
    """half of the cabinet front, hinge at x 0"""
    d = Shape(K_, 'd', .72); W, HH = 1.18, 5.4; f = lambda u, v: (u * W, .24 + v * (HH - .1), .03 + .10 * sin(pi * v) * sin(pi * u * .9) + .05 * max(0, v - .7) * u * 3); d.grid(f, 3, 5, 'steelburnt', two=True, thick=.05, share='door'); d.box((W - .16, 2.9, .11), (.05, .30, .05), 'steelburnt', sw=True); return d


def targets(b):
    st = 'SQ_Burnt'; rm = ph.field(K_, 'rim', 200, 'rusted_wheel_rim_01'); base = ph.shape(K_, 'rim', rm, 1.55, rot=rx(90), zero='foot'); K_.units['trim'] = base; base.ground, base.reach = 0, 1; man = K_.unit('tman', w=1.0, reach=1.5); r = random.Random(3); hole = Can(40, 40); hole.oval(20, 20, 13, 15, (176, 150, 112, 190), .3); hole.oval(20, 20, 8, 8, (10, 8, 7, 255), 0); hole = hole.out()
    man.box((-.03, 2.62, 0), (.36, 4.60, .20), 'oldplank', bev=.015, share='post')
    for x, h_, y in ((-.66, 1.92, 3.12), (0, 2.02, 3.16), (.66, 1.86, 3.08)): man.box((x, y, .16), (.62, h_, .11), 'oldplank', bev=.012, rot=rz(r.uniform(-1.2, 1.2)))
    man.box((.02, 4.62, .16), (.80, .88, .11), 'oldplank', bev=.03, rot=rz(-2)); man.box((0, 3.78, .02), (2.02, .22, .12), 'oldplank', bev=.012); man.box((0, 2.42, .02), (1.90, .20, .12), 'oldplank', bev=.012)
    for x, y in ((-.8, 3.80), (.02, 3.82), (.8, 3.78), (-.7, 2.42), (.66, 2.40)): man.cyl((x, y, .20), (x, y, .235), .035, 'hub', n=6, sw=True, caps='b')
    for x, y in ((-.55, 3.5), (.48, 2.8), (-.42, 2.7), (.7, 3.4), (.1, 4.7), (-.15, 4.45), (-.75, 3.1), (.30, 3.75)): K_.decal(man, hole, (x, y, .215), (1, 0, 0), (0, 1, 0), (.17, .17), depth=.05, side=.8)
    hb = K_.unit('hub', w=1.3, reach=.5); hb.lathe((0, 0, 0), [(.62, .0), (.64, .02), (.61, .06), (.50, .045), (.46, .08), (.30, .10), (.27, .15), (.12, .17), (0, .165)], 'hub', n=22, axis='z'); hb.lathe((0, 0, 0), [(0, .02), (.62, 0)], 'hub', n=22, axis='z', dens=.4); hh = Shape(K_); hh.join(hb, (.0, 3.32, .23), rz(20)); hh.cyl((0, 3.90, .21), (0, 3.90, .30), .03, 'hub', n=6, sw=True); mm = Shape(K_); mm.join(man)
    b.model('Hd_TargetMan', {'Base': Part(base, st), 'Man': Part(mm, st), 'Plate': Part(hh, st)}, 'range', 'planks on a wheel rim, a hub cap as breast plate. Hit: Plate swings and rings, Man falls back about its foot', hinges={'Man': {'at': [0, .35, 0], 'axis': 'x', 'up': 0, 'down': -82}, 'Plate': {'at': [0, 3.90, .24], 'axis': 'x', 'swing': 35, 'with': 'Man'}}, collide=[((0, 2.9, .1), (2.0, 4.4, .4), 0)], kind='wood', tags=['target'])
    f = K_.unit('tframe', ground=0, w=.8)
    for x in (-3.0, 3.0): f.box((x, 2.4, 0), (.30, 4.8, .30), 'oldplank', bev=.02, share='tp'); f.box((x, .12, 0), (.34, .24, 2.0), 'oldplank', bev=.02, share='tf'); [f.box((x, .75, sg * .5), (.14, 1.5, .14), 'oldplank', rot=rx(sg * -36), share='tb') for sg in (-1, 1)]
    f.box((0, 4.65, .0), (6.9, .32, .30), 'oldplank', bev=.02); d = K_.unit('disc', w=1.2, reach=.6); d.lathe((0, 0, 0), [(.30, -.045), (.56, -.045), (.575, -.03), (.575, .03), (.56, .045), (.30, .045)], 'discface', n=20, axis='z'); d.lathe((0, 0, 0), [(.30, .045), (.29, .17), (.27, .19), (.10, .19), (.10, .10), (0, .10)], 'disc', n=20, axis='z'); d.lathe((0, 0, 0), [(0, -.02), (.28, -.02), (.30, -.045)], 'disc', n=20, axis='z'); [d.cyl((.19 * cos(a), .19 * sin(a), .185), (.19 * cos(a), .19 * sin(a), .20), .034, 'stoveiron_', n=8, sw=True, caps='b') for a in (.3, 1.87, 3.44, 5.0)]
    parts = {'Frame': Part(f, st)}; hg = {}
    for i, (x, y) in enumerate(((-1.75, 2.75), (0, 3.05), (1.75, 2.55))):
        q = Shape(K_); q.join(d, (x, y, 0), rz(i * 47)); [q.tube([(x + sg * .30, y + .46, 0), (x + sg * .14, 4.52, 0)], .020, 'stoveiron_', n=4, sw=True, caps=False) for sg in (-1, 1)]; [q.tube([(x + sg * (.30 - .16 * t) + .035 * cos(a), y + .46 + (4.52 - y - .46) * t + .05 * sin(a), .0) for a in [2 * pi * j / 6 for j in range(6)]], .012, 'stoveiron_', n=3, closed=True, sw=True) for sg in (-1, 1) for t in np.linspace(.12, .92, 5)]; parts['Disc%d' % (i + 1)] = Part(q, st); hg['Disc%d' % (i + 1)] = {'at': [x, 4.5, 0], 'axis': 'x', 'swing': 50}
    b.model('Hd_TargetDiscs', parts, 'range', 'three brake discs on chains, each swings alone and rings', hinges=hg, collide=[((-3, 2.4, 0), (.3, 4.8, .3), 0), ((3, 2.4, 0), (.3, 4.8, .3), 0)], kind='metal', tags=['target'])
    c = K_.unit('can', w=1.6, ground=0, reach=.5, sc=.5); c.lathe((0, 0, 0), [(0, .012), (.155, .012), (.165, 0), (.168, .02), (.160, .05), (.160, .43), (.168, .46), (.158, .465), (.150, .43), (.150, .06), (0, .05)], 'canrust', n=12); b.model('Hd_Can', {'Can': Part(c, st)}, 'range', 'empty tin without a label, stands on spots of Hd_CanBench', collide=[((0, .23, 0), (.33, .46, .33), 0)], kind='metal', tags=['breakable', 'target'])
    g = K_.unit('bench', ground=0, w=.8); g.box((0, 1.70, 0), (5.2, .16, .62), 'oldplank', bev=.015); bl = Shape(K_, 'bl', .8); bl.box((0, .33, 0), (1.32, .66, .66), 'blockgrey', bev=.02, share='bl')
    for x in (-1.9, 1.9): g.join(bl, (x, 0, 0), ry(90)); g.join(bl, (x, .66, 0), ry(88)); g.box((x, 1.47, 0), (.62, .30, .50), 'oldplank', bev=.015, share='chock')
    b.model('Hd_CanBench', {'Bench': Part(g, st)}, 'range', 'plank on blocks for five cans', collide=[((0, 1.7, 0), (5.2, .2, .62), 0), ((-1.9, .8, 0), (.7, 1.6, 1.3), 0), ((1.9, .8, 0), (.7, 1.6, 1.3), 0)], spots={'can%d' % (i + 1): (-2.1 + i * 1.05, 1.78, 0) for i in range(5)}, kind='wood')


T['stoveiron_'] = T['stoveiron']
add('blockgrey', col=(138, 136, 130), rough=.92, photo='concrete_wall_008', tile=2.6, by='p', pmix=.9, bump=.012, wear=.5, wearcol=(166, 162, 152), weard=.05, grime=.5, drip=.2, dust=.3, speck=.12, fine=.004)


def sacks(b):
    """feed sacks filled with earth, not army sandbags"""
    st = 'SQ_Burnt'; L, H, D = 1.86, .62, 1.10
    def bag(seed): r = random.Random(seed); a, c, e = r.uniform(0, 6), r.uniform(0, 6), r.uniform(-.05, .05); return lambda q, w: (w[0] * (1 + .03 * sin(q[1] * 3 + a)), w[1] * (1 - .16 * abs(q[0]) ** 3) - .03 * sin(q[0] * 5 + a) * (q[1] > 0) - (.05 * (1 - q[2] ** 2) if q[1] < 0 else 0), w[2] * (1 - .10 * abs(q[0]) ** 4) + e + .03 * sin(q[0] * 4 + c))
    u = []
    for i in range(3): s = K_.unit('sack%d' % i, ground=-H / 2, w=.95, reach=.8); s.soft((0, 0, 0), (L, H, D), 'sack', n=(4, 2, 4), p=3.4, fn=bag(i + 3)); s.box((L / 2 + .02, .0, .05), (.16, .06, .62), 'sack', sw=True); u.append(s)
    one = Shape(K_); one.join(u[0], (0, H / 2, 0)); b.model('Hd_Sack', {'Sack': Part(one, st)}, 'range', 'one filled feed sack', collide=[((0, .3, 0), (1.8, .58, 1.05), 0)], kind='sand')
    def wall(w, rows, cols, x0=0, z0=0, yaw=0, seed=1):
        r = random.Random(seed)
        for j in range(rows):
            n = cols if j < rows - 1 else cols - 1
            for i in range(n): x = (i - (n - 1) / 2) * (L - .06) + (.24 if j % 2 else -.24) * (n == cols) + r.uniform(-.05, .05); o = ry(yaw); w.join(u[r.randrange(3)], tuple(o @ np.array([x, H / 2 + j * (H - .055), r.uniform(-.05, .05)]) + np.array([x0, 0, z0])), o @ ry(r.uniform(-4, 4) + (180 if r.random() < .5 else 0)) @ rz(r.uniform(-1.5, 1.5)))
    w = Shape(K_); wall(w, 6, 3, seed=2); b.model('Hd_SackWall', {'Sacks': Part(w, st)}, 'range', 'cover, 3.4 high', collide=[((0, 1.45, 0), (5.7, 2.9, 1.1), 0), ((0, 3.1, 0), (3.8, .6, 1.0), 0)], kind='sand', cover=True)
    w = Shape(K_); wall(w, 4, 2, seed=5); wall(w, 4, 2, -2.0, 1.62, 90, 6); b.model('Hd_SackCorner', {'Sacks': Part(w, st)}, 'range', 'low corner, 2.3 high', collide=[((0, 1.15, 0), (4.1, 2.3, 1.1), 0), ((-2.0, 1.15, 1.62), (1.1, 2.3, 4.1), 0)], kind='sand', cover=True)


# ================================================================ soot for walls and ceilings
def soot(b):
    S_ = Atlas('SQ_Soot', 1024, alpha=True, maps='C', pad=1); n = lambda h, w, c, s, o=5: noise2(h, w, c, s, o); Y = lambda h, w: np.mgrid[0:h, 0:w].astype(F)
    def put_(name, img, at): return S_.pic(name, img.shape[1], np.repeat(L3((17, 15, 14))[None, None], img.shape[0], 0).repeat(img.shape[1], 1) * (.7 + .8 * n(*img.shape, 40, 3))[..., None], None, None, A=np.clip(img, 0, .97), py=img.shape[0], at=at)
    h = w = 508; y, x = Y(h, w); u, v = x / w, 1 - y / h; q = n(h, w, 90, 5); r = n(h, w, 30, 6); wd = .16 + .30 * v ** .8 + (q - .5) * .30; pl = np.clip((wd - np.abs(u - .5 + (n(h, w, 120, 7) - .5) * .25 * v)) / .16, 0, 1); a1 = pl * (1 - .72 * v ** 1.4) * (.55 + .7 * r) * np.clip((1 - v) / .10, 0, 1) * np.clip(np.minimum(u, 1 - u) / .06, 0, 1); a1 *= np.clip(v / .012, 0, 1)
    d = np.hypot(u - .5, v - .5) * 2; a2 = np.clip(1.02 - d + (q - .5) * .75, 0, 1) ** 1.1 * (.55 + .7 * r) * np.clip((1 - d) / .12, 0, 1)
    h, w = 500, 380; y, x = Y(h, w); u, v = x / w, 1 - y / h; q = n(h, w, 80, 15); r = n(h, w, 24, 16); side = np.clip((.40 + .08 * v - np.abs(u - .5) + (q - .5) * .22) / .10, 0, 1); a3 = side * (1 - v ** 1.2) * (.6 + .7 * r) * np.clip(v / .01, 0, 1) * np.clip(np.minimum(u, 1 - u) / .05, 0, 1); lick = np.clip(1 - np.abs(u - .5 - .12 * np.sin(v * 5)) / (.10 + .10 * v), 0, 1); a3 = np.clip(a3 + .4 * lick * (1 - v) * side, 0, 1)
    h, w = 230, 620; y, x = Y(h, w); u, v = x / w, y / h; per = lambda c, s: (lambda a: a * np.clip(np.minimum(u, 1 - u) / .10, 0, 1) + np.roll(a, w // 2, 1) * (1 - np.clip(np.minimum(u, 1 - u) / .10, 0, 1)))(n(h, w, c, s)); a4 = np.clip(1.05 - v * 1.25 + (per(90, 25) - .5) * .9, 0, 1) * (.6 + .6 * per(26, 26)) * np.clip((1 - v) / .12, 0, 1)
    h, w = 260, 620; y, x = Y(h, w); u, v = x / w, y / h; d = np.hypot((u - .5) * 2, (v - .5) * 2); a5 = np.clip(.95 - d + (n(h, w, 80, 35) - .5) * 1.1, 0, 1) * (.35 + .75 * n(h, w, 18, 36)) * np.clip((1 - np.maximum(np.abs(u - .5), np.abs(v - .5)) * 2) / .10, 0, 1)
    c = {'wall': put_('wall', a1, (2, 2)), 'ceil': put_('ceil', a2, (514, 2)), 'win': put_('win', a3, (2, 518)), 'band': put_('band', a4, (390, 518)), 'floor': put_('floor', a5, (390, 756))}; st = 'SQ_Soot'
    def quad(k, w, h, plane):
        s = Shape(S_, k); f = {'wall': lambda u, v: ((u - .5) * w, v * h, .02), 'ceil': lambda u, v: ((u - .5) * w, -.02, (v - .5) * h), 'floor': lambda u, v: ((u - .5) * w, .02, (.5 - v) * h), 'top': lambda u, v: ((u - .5) * w, (v - 1) * h, .02)}[plane]; s.grid(f, 1, 1, '', chart=c[k]); S_.units[k] = s; return s
    M_ = [('Hd_SootWall', 'wall', 8, 9.4, 'wall', 'plume from the floor up, wall at -z', 'wall, foot'), ('Hd_SootCeil', 'ceil', 11, 11, 'ceil', 'seen from below', 'under side of the ceiling'), ('Hd_SootWindow', 'win', 5.0, 5.6, 'wall', 'over a window or a door, foot = upper edge of the opening', 'wall, upper edge of the opening'), ('Hd_SootBand', 'band', 12, 3.6, 'top', 'runs down from the ceiling, fits to itself left and right', 'wall, ceiling line'), ('Hd_SootFloor', 'floor', 9, 5, 'floor', 'burnt place on the floor', 'floor')]; q = [(m, quad(k, w, h, p)) for m, k, w, h, p, *_ in M_]; S_.pack().survey(rays=1).paint(T).save()
    for (m, k, w, h, p, note, piv), (_, s) in zip(M_, q): b.model(m, {'Soot': Part(s, st, alpha=True)}, 'burnt', note, pivot=piv)
    return S_


if __name__ == '__main__':
    w = sys.argv[1:] or ['wall', 'room', 'burnt']
    if 'wall' in w: b = Book('hide_wall'); board(b); toolwall(b); b.write([A, TA])
    if 'room' in w: b = Book('hide_room'); room(b); b.write([H_])
    if 'burnt' in w: b = Book('hide_burnt'); burnt(b); S_ = soot(b); b.write([K_, S_])
