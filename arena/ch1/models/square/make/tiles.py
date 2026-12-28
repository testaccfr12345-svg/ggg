"""tiles.py: surfaces that repeat without a seam, 10 studs wide: plaster (pale, every house gives it its own tint), rough back walls, three roof floors."""
import sys
from atlas import *

N = 1024


def fn(lo, hi, seed, slope=1.0, ax=1.0, ay=1.0, N=N):
    """soft noise that repeats: only waves between lo and hi per tile. 0..1, evenly spread"""
    r = np.random.RandomState(seed); f = np.fft.rfft2(r.randn(N, N)); y = np.fft.fftfreq(N)[:, None] * N * ay; x = np.fft.rfftfreq(N)[None] * N * ax; k = np.hypot(x, y); m = (k >= lo) & (k <= hi); w = np.where(m, np.maximum(k, 1e-6) ** -slope, 0); a = np.fft.irfft2(f * w, (N, N)); s = np.sort(a.ravel()); return (np.searchsorted(s, a.ravel()) / a.size).reshape(N, N).astype(F)


def ph_(name, tile=10.0, roll=(0, 0), quarter=0):
    """photo laid so many studs wide; tile must go into 10 without rest"""
    im, mean = photo(name); n = round(10 / tile); s = N // n; q = resize(im, s, s) if s != 1024 else im; q = np.tile(q, (n + 1, n + 1, 1))[:N, :N]; q = np.rot90(q, quarter) if quarter else q; return np.roll(q, roll, (0, 1)), mean


def blur(a, s): return ndi.gaussian_filter(a, s, mode='wrap') if a.ndim == 2 else np.stack([ndi.gaussian_filter(a[..., i], s, mode='wrap') for i in range(a.shape[2])], -1)


def out(name, C, H, R, strength=1.0, rs=512, studs=10.0):
    """H in studs"""
    d = N / studs; dx = (np.roll(H, -1, 1) - np.roll(H, 1, 1)) * .5 * d * strength; dy = (np.roll(H, -1, 0) - np.roll(H, 1, 0)) * .5 * d * strength; n = np.dstack([-np.clip(dx, -2, 2), np.clip(dy, -2, 2), np.ones((N, N), F)]); n /= np.linalg.norm(n, axis=2, keepdims=True); os.makedirs(OUT + '/tex', exist_ok=True); f = f'{OUT}/tex/{name}_'; r = np.random.RandomState(1).rand(N, N, 1) - .5
    put(Image.fromarray(np.clip(np.clip(srgb(C), 0, 1) * 255 + .5 + r * .6, 0, 255).astype(np.uint8)), f + 'C.png'); put(Image.fromarray(((n * .5 + .5) * 255 + .5).astype(np.uint8)), f + 'N.png'); put(Image.fromarray((np.clip(R, .05, 1) * 255 + .5).astype(np.uint8)).resize((rs, rs), Image.LANCZOS), f + 'R.png'); m = srgb(C.reshape(-1, 3).mean(0)) * 255; print(name, 'mean', m.round().astype(int).tolist(), flush=True)


def rel(p, mean): return p[..., :3] / np.maximum(mean, 1e-3)


def plaster():
    """pale coat of lime plaster, painted many times; every house gives it its own tint. One picture = 20 studs = four fields of 10 x 10 with the same edges:
    every piece of a house takes another field and still fits its neighbours, so nothing is seen twice side by side. Fields (u, v from the lower left): 0,0 quiet · 1,0 damp foot, big hole · 0,1 mended · 1,1 long crack, chips"""
    h = N // 2; H2 = lambda f: np.tile(f, (2, 2) + (1,) * (f.ndim - 2)); y, x = np.mgrid[0:N, 0:N].astype(F) / N * 20; y = 20 - y; fx, fy = x % 10, y % 10; w = step(np.minimum(np.minimum(fx, 10 - fx), np.minimum(fy, 10 - fy)), .20, 1.0)   # 0 at the edges of a field
    a, ma = ph_('plastered_wall', 2.5); b, mb = ph_('cracked_concrete_wall', 5); c, mc = ph_('peeling_painted_wall', 10, (300, 410)); g = lum(a[..., :3]) / lum(ma); C = np.repeat(L3((216, 212, 202))[None, None], N, 0).repeat(N, 1) * (1 + (g - 1) * .8)[..., None]; H = (a[..., 3] - .5) * .02
    tone = H2(fn(1, 6, 3, 1.4, N=h)); own = fn(1, 9, 33, 1.3); C = C * (.93 + .12 * tone)[..., None] * (1 + (own - .5) * .16 * w)[..., None]; C = C * (.97 + .06 * fn(60, 420, 15, .4))[..., None]
    br = fn(20, 200, 16, .7, 1, .22); C = C * (1 + (br - .5) * .05)[..., None]; H += (br - .5) * .004                                                                     # strokes of the brush
    st = fn(3, 110, 4, 1.2, .08, 1); q = step(st, .62, .97) * w * step(own, .25, .8); C = mix(C, C * np.array((.70, .66, .58), F), q * .5)                                   # rain ran down
    cr = np.clip((lum(c[..., :3]) / lum(mc) - .78) / -.30, 0, 1); cr = cr * (blur(cr, 5) < .5) * w * step(fn(1, 8, 41, 1.2), .45, .7); C = C * (1 - .55 * cr)[..., None]; H -= cr * .02
    for sd, (cx, cy), an, L in ((3, (15.6, 14.8), 62, 4.4), (5, (12.8, 7.2), 48, 2.6), (8, (3.4, 13.4), 118, 2.8)):                                                          # long cracks along a wandering line
        ca, sa = math.cos(math.radians(an)), math.sin(math.radians(an)); u = (x - cx) * ca + (y - cy) * sa; v = -(x - cx) * sa + (y - cy) * ca; wob = (fn(2, 90, 50 + sd, 2.1) - .5) * 1.5; k = np.exp(-((v + wob) / (.022 * np.clip(1.2 - np.abs(u) / L, 0, 1) + 1e-4)) ** 2) * (np.abs(u) < L); C = C * (1 - .72 * k)[..., None]; H -= k * .03
    e = fn(3, 130, 8, 1.35); sp = np.zeros((N, N), F)                                                                                                                       # holes: where, how big
    for cx, cy, rx_, ry_, k in ((13.2, 1.5, 2.5, 1.35, 1), (18.0, 4.6, 1.2, 1.5, .9), (17.6, 1.3, 1.5, .9, 1), (15.9, 17.4, 1.1, .8, .95), (12.6, 12.6, .9, 1.2, .9), (4.6, 5.9, .8, .6, .85), (7.4, 17.5, .9, .7, .85), (2.4, 11.9, 1.0, .8, .9)):
        d = np.hypot((x - cx) / rx_, (y - cy) / ry_); sp = np.maximum(sp, np.clip(1.25 - d, 0, 1.2) * k)
    f = sp * .62 + (e - .5) * .62; chips = step(fn(8, 160, 19, 1.0), .990, .994) * w * step(own, .3, .7); hole = np.maximum(step(f, .335, .350), chips); flake = np.maximum(step(f, .245, .255), 0)
    C = mix(C, C * np.array((1.13, 1.12, 1.09), F), flake * (1 - hole) * .85); H -= flake * (1 - hole) * .006                                                               # the paint went first
    o = np.zeros((N, N), F); bs = .46; bl = 1.02                                                                                                                            # under the coat: rough mortar, deep inside the bricks
    row = np.floor(y / bs); xx = x + (row % 2) * bl / 2; j_ = np.minimum(np.minimum(y % bs, bs - y % bs), np.minimum(xx % bl, bl - xx % bl)); joint = 1 - step(j_ + (e - .5) * .05, .025, .055); tn = np.abs(np.modf(np.sin(row * 12.99 + np.floor(xx / bl) * 78.23) * 43758.5)[0]); brick = L3((158, 112, 88))[None, None] * (.72 + .5 * tn)[..., None] * (rel(b, mb) * .5 + .5); brick = mix(brick, L3((176, 162, 140)), joint * .9)
    under = rel(b, mb) * L3((168, 150, 128)); deep = step(f, .47, .52); C = mix(C, mix(under, brick, deep), hole); H = H - hole * .045 - deep * (.012 + .02 * joint) + hole * (b[..., 3] - .5) * .05
    sh = np.clip(blur(hole, 3) - np.roll(blur(hole, 3), 3, 0), 0, 1); C = C * (1 - .55 * np.clip(sh * 2.2, 0, 1) * hole)[..., None]                                           # the upper edge throws a small shadow
    m = np.zeros((N, N), F)                                                                                                                                                 # mended with another mix, smoothed with a board
    for cx, cy, hw, hh, r in ((6.3, 13.6, 1.5, 1.0, 9), (3.1, 16.6, .9, 1.3, -6), (7.6, 2.9, 1.2, .8, 4)): ca, sa = math.cos(math.radians(r)), math.sin(math.radians(r)); u = (x - cx) * ca + (y - cy) * sa; v = -(x - cx) * sa + (y - cy) * ca; m = np.maximum(m, 1 - step(np.maximum(np.abs(u) / hw, np.abs(v) / hh) + (fn(4, 60, 61, 1) - .5) * .35, .92, 1.0))
    m = m * (1 - hole); C = mix(C, L3((206, 200, 188)) * (1 + (fn(10, 200, 62, .8, 1, .3) - .5) * .16)[..., None], m * .85); H += m * .010
    foot = step(2.6 - fy + (fn(3, 60, 71, 1.1) - .5) * 2.4, 0, 2.2) * w * (x > 10) * (y < 10); C = mix(C, C * np.array((.80, .74, .64), F), foot * .6)                        # damp comes up
    out('SQ_Plaster', C, H, .84 + .06 * (own - .5) + .06 * hole - .06 * m, studs=20)


def back():
    """back of the house: grey blocks, laid fast, smeared joints, half a coat of cement that nobody finished"""
    y, x = np.mgrid[0:N, 0:N].astype(F) / N * 10; bh, bw = 10 / 14, 10 / 7; row = np.floor(y / bh); xx = x + (row % 2) * bw / 2; j = np.minimum(np.minimum(y % bh, bh - y % bh), np.minimum(xx % bw, bw - xx % bw)); w = fn(20, 90, 3, .8); jm = 1 - step(j + (w - .5) * .05, .030, .058); r = np.random.RandomState(4); t = r.uniform(.80, 1.10, (14, 7)); tone = t[row.astype(int) % 14, np.floor(xx / bw).astype(int) % 7].astype(F); a, ma = ph_('concrete_wall_008', 5); p, mp = ph_('concrete_debris', 5, (100, 70))
    B = L3((150, 148, 142)) * (rel(a, ma) * .6 + .4) * tone[..., None]; pore = step(fn(80, 340, 7, .3), .86, .95); B = B * (1 - .35 * pore)[..., None]; H = -jm * .055 - pore * .012 + (a[..., 3] - .5) * .012; J = L3((112, 106, 96)) * (.75 + .5 * w)[..., None]; C = mix(B, J, jm * .9); sm = step(fn(2, 30, 9, 1.4), .74, .80); C = mix(C, L3((166, 160, 148)) * (rel(p, mp) * .5 + .5), sm); H = H * (1 - sm) + sm * (.012 + (p[..., 3] - .5) * .02 + (fn(6, 60, 10, 1) - .5) * .03); st = fn(2, 60, 14, 1.2, .08, 1); C = mix(C, C * np.array((.55, .53, .50), F), step(st, .60, .96) * .6); big = fn(1, 6, 5, 1.3); C = C * (.86 + .26 * big)[..., None]; out('SQ_BackWall', C, H, .90 + .06 * (w - .5) - .05 * sm)


def tar():
    """tar paper in lanes, sealed with a brush, dust in the low places, one or two patches"""
    y, x = np.mgrid[0:N, 0:N].astype(F) / N * 10; a, ma = ph_('tarred_gravel', 5); b, mb = ph_('bitumen', 10); w = (fn(1, 8, 2, 1.2) - .5) * .16; lane = 10 / 3; k = ((y + w) / lane) % 1; d = np.minimum(k, 1 - k) * lane; seal = 1 - step(d + (fn(6, 60, 6, 1) - .5) * .12, .10, .20); edge = np.exp(-(((k * lane) - .02) / .035) ** 2); cr = np.floor((y + w) / lane); sh = np.array([.0, .16, -.10, .0])[cr.astype(int) % 3]
    C = L3((86, 84, 82)) * (rel(a, ma) * .7 + .3) * (1 + sh)[..., None]; C = mix(C, L3((44, 43, 43)), seal * .9); H = (a[..., 3] - .5) * .012 + np.where(k < .5, .0, 0) + seal * .012 - edge * .035; q = (np.abs(((x - 3.1 + 5) % 10) - 5) < 1.15) & (np.abs(((y - 6.8 + 5) % 10) - 5) < .8); q2 = (np.abs(((x - 7.9 + 5) % 10) - 5) < .7) & (np.abs(((y - 1.9 + 5) % 10) - 5) < .95); ptc = blur((q | q2).astype(F), 1); C = mix(C, L3((70, 67, 66)) * (rel(a, ma) * .5 + .5), ptc); H += ptc * .02; rim = np.clip(blur((q | q2).astype(F), 6) * 4 * (1 - blur((q | q2).astype(F), 6)), 0, 1); C = mix(C, L3((40, 39, 39)), rim * .75)
    du = step(fn(1, 20, 9, 1.3), .52, .92); C = mix(C, L3((150, 134, 110)) * (.8 + .4 * fn(30, 200, 10, .6))[..., None], du * .55); pu = fn(1, 5, 21, 1.6); ring_ = np.exp(-((pu - .80) / .012) ** 2); C = mix(C, L3((150, 138, 118)), blur(ring_, 5) * step(fn(3, 40, 23, 1), .45, .8) * .55); wr = fn(8, 40, 25, 1, .35, 1.4); H += (step(wr, .86, .97)) * .022; out('SQ_RoofTar', C, H, .84 + .08 * du - .16 * seal)


def red():
    """the red rubber paint of nearly every flat roof here: brushed on in lanes, worn to the grey slab where people walk"""
    y, x = np.mgrid[0:N, 0:N].astype(F) / N * 10; a, ma = ph_('concrete_wall_008', 5); lane = 10 / 9; w = (fn(1, 10, 2, 1.2) - .5) * .25; k = ((x + w) / lane) % 1; br = fn(20, 160, 3, .8, .08, 1.0); r = np.random.RandomState(6); t = r.uniform(.86, 1.12, 9)[np.floor((x + w) / lane).astype(int) % 9].astype(F); C = L3((150, 66, 48)) * (.80 + .34 * br)[..., None] * t[..., None]; C = mix(C, C * .78, (1 - step(np.minimum(k, 1 - k) * lane, .02, .07)) * .8); H = (br - .5) * .010 + (a[..., 3] - .5) * .008
    m = fn(1, 40, 8, 1.35); wn = step(m, .83, .87); C = mix(C, L3((156, 146, 134)) * (rel(a, ma) * .8 + .2), wn); H -= wn * .012; f = step(fn(2, 40, 12, 1.2), .55, .98); C = mix(C, L3((172, 108, 86)), f * .40 * (1 - wn)); du = step(fn(1, 16, 15, 1.3), .55, .95); C = mix(C, L3((168, 146, 116)), du * .5); crk = fn(3, 90, 18, 1.1); c2 = 1 - step(np.abs(crk - .5), .0035, .010); c2 = c2 * step(fn(1, 6, 19, 1.2), .55, .7); C = C * (1 - .55 * c2)[..., None]; H -= c2 * .02; seal = 1 - step(np.abs(crk - .5), .018, .026); seal = seal * step(fn(1, 6, 19, 1.2), .66, .74); C = mix(C, L3((112, 44, 34)), seal * .8 * (1 - c2)); out('SQ_RoofRed', C, H, .80 + .10 * du + .08 * wn - .10 * seal)


def slab():
    """bare concrete roof: lime skin, puddle rims, moss is dead and black"""
    a, ma = ph_('concrete_wall_008', 5); b, mb = ph_('grey_plaster_02', 10); y, x = np.mgrid[0:N, 0:N].astype(F) / N * 10; C = L3((168, 162, 150)) * (rel(a, ma) * .6 + .4) * (rel(b, mb) * .35 + .65); H = (a[..., 3] - .5) * .02 + (b[..., 3] - .5) * .02; j = np.minimum(np.abs(x - 5), np.minimum(y % 10, 10 - y % 10)); jm = 1 - step(j + (fn(10, 80, 3, 1) - .5) * .06, .03, .07); C = C * (1 - .6 * jm)[..., None]; H -= jm * .04; pu = fn(1, 6, 21, 1.5); 
    br = step(fn(3, 50, 27, 1), .40, .85)
    for k in (.74, .86): C = mix(C, L3((124, 112, 94)), blur(np.exp(-((pu - k) / .016) ** 2), 4) * br * .55)
    bl = step(pu, .80, .97) * step(fn(8, 120, 22, .9), .35, .7); C = mix(C, L3((62, 58, 50)), bl * .6); lm = step(fn(2, 30, 24, 1.3), .72, .9); C = mix(C, L3((206, 200, 186)), lm * .5); out('SQ_RoofSlab', C, H, .88 - .08 * lm)


def paving():
    """square of the town: worn stone slabs in two sizes, sand in the joints"""
    y, x = np.mgrid[0:N, 0:N].astype(F) / N * 10; r = np.random.RandomState(3); rows = [0, 1.25, 2.5, 4.0, 5.25, 6.5, 8.0, 9.0, 10]; d = np.full((N, N), 9, F); t = np.ones((N, N), F); w = (fn(8, 60, 2, 1) - .5) * .05
    for a, b in zip(rows, rows[1:]):
        m = (y >= a) & (y < b); cuts = np.sort((np.cumsum(r.uniform(1.2, 2.3, 9)) + r.uniform(0, 2)) % 10); cuts = [c for i, c in enumerate(cuts) if (c - cuts[i - 1]) % 10 > .9] if len(cuts) > 1 else cuts; cc = np.array(cuts); q = np.min([np.minimum((x - c) % 10, (c - x) % 10) for c in cc], 0); dd = np.minimum(q, np.minimum(y - a, b - y)); d = np.where(m, dd, d); idx = np.searchsorted(cc, x) % len(cc); t = np.where(m, r.uniform(.80, 1.14, len(cc))[idx], t)
    j = 1 - step(d + w, .035, .075); a, ma = ph_('sandstone_cracks', 10); b, mb = ph_('grey_plaster_02', 5); C = L3((176, 162, 142)) * (lum(a[..., :3]) / lum(ma) * .5 + .5)[..., None] * (rel(b, mb) * .4 + .6) * t[..., None]; ro = np.clip(d / .16, 0, 1) ** .5; H = ro * .035 + (a[..., 3] - .5) * .03; C = mix(C, L3((150, 128, 98)) * (.8 + .4 * fn(60, 300, 7, .3))[..., None], j); C = C * (.80 + .20 * ro)[..., None]; H = H * (1 - j) + j * .004; dt = step(fn(1, 20, 9, 1.3), .5, .92); C = mix(C, L3((178, 156, 122)), dt * .34); gum = step(fn(30, 80, 11, .2), .985, .99); C = mix(C, L3((70, 66, 60)), gum * .6); out('SQ_Paving', C, H, .80 - .14 * ro * (1 - dt) + .06 * j)


ALL = dict(plaster=plaster, back=back, tar=tar, red=red, slab=slab, paving=paving)
if __name__ == '__main__':
    for n in sys.argv[1:] or ALL: ALL[n]()
