"""tiles.py: surfaces that repeat without a seam, one picture = 20 studs: plaster (pale, every house gives it its own tint), raw back walls, three roof floors, the stones of the square."""
import sys
from atlas import *

N = 1024


def fn(lo, hi, seed, slope=1.0, ax=1.0, ay=1.0, N=N):
    """soft noise that repeats: only waves between lo and hi per tile. 0..1, evenly spread"""
    r = np.random.RandomState(seed); f = np.fft.rfft2(r.randn(N, N)); y = np.fft.fftfreq(N)[:, None] * N * ay; x = np.fft.rfftfreq(N)[None] * N * ax; k = np.hypot(x, y); m = (k >= lo) & (k <= hi); w = np.where(m, np.maximum(k, 1e-6) ** -slope, 0); a = np.fft.irfft2(f * w, (N, N)); s = np.sort(a.ravel()); return (np.searchsorted(s, a.ravel()) / a.size).reshape(N, N).astype(F)


def ph_(name, tile=10.0, roll=(0, 0), quarter=0):
    """photo laid 10 / tile times into the picture, so it is 2 x tile studs wide"""
    im, mean = photo(name); n = round(10 / tile); s = N // n; q = resize(im, s, s) if s != 1024 else im; q = np.tile(q, (n + 1, n + 1, 1))[:N, :N]; q = np.rot90(q, quarter) if quarter else q; return np.roll(q, roll, (0, 1)), mean


def blur(a, s): return ndi.gaussian_filter(a, s, mode='wrap') if a.ndim == 2 else np.stack([ndi.gaussian_filter(a[..., i], s, mode='wrap') for i in range(a.shape[2])], -1)


def out(name, C, H, R, strength=1.0, rs=512, studs=20.0):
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


def rk(a): q = np.sort(a.ravel()); return (np.searchsorted(q, a.ravel()) / a.size).reshape(a.shape).astype(F)                       # evenly spread 0..1, so "cover" is a share of the surface


def cover(seed, share, soft=.06, big=(1, 6), mixb=.55, slope=1.05, ax=1, ay=1):
    """dirt: gathers in some regions, breaks up into crumbs at its edge"""
    t = rk(rk(fn(*big, seed, 1.5)) * mixb + rk(fn(4, 460, seed + 1, slope, ax, ay)) * (1 - mixb)); return step(t, 1 - share - soft, 1 - share + soft)


def xy(): y, x = np.mgrid[0:N, 0:N].astype(F) / N * 20; return x, 20 - y                                                              # studs, y up


def back():
    """back of the house: grey blocks, laid fast, smeared joints, a coat of cement that nobody finished. 20 studs = four fields of 10 with the same edges, like the plaster"""
    x, y = xy(); fx, fy = x % 10, y % 10; w = step(np.minimum(np.minimum(fx, 10 - fx), np.minimum(fy, 10 - fy)), .15, .9); bh, bw = 10 / 14, 10 / 7; row = np.floor(y / bh); xx = x + (row % 2) * bw / 2; col = np.floor(xx / bw) % 14; n1 = fn(30, 300, 3, .8)
    j = np.minimum(np.minimum(y % bh, bh - y % bh), np.minimum(xx % bw, bw - xx % bw)); jm = 1 - step(j + (n1 - .5) * .06, .035, .070); r = np.random.RandomState(4); half = r.uniform(.84, 1.10, (14, 7)); full = r.uniform(.78, 1.14, (28, 14)); inner = (np.minimum(fy, 10 - fy) > .75) & (np.minimum(fx, 10 - fx) > .75)
    tone = np.where(inner, full[row.astype(int) % 28, col.astype(int)], half[row.astype(int) % 14, col.astype(int) % 7]).astype(F); a, ma = ph_('concrete_wall_008', 2.5); d, md = ph_('concrete_debris', 2.5, (100, 70)); g, mg = ph_('white_plaster_02', 10)
    B = L3((146, 143, 136)) * (rel(d, md) * .45 + .55) * (rel(a, ma) * .3 + .7) * tone[..., None]; H = -jm * .055 + (d[..., 3] - .5) * .020; pore = step(fn(120, 480, 7, .3), .90, .97); B = B * (1 - .4 * pore)[..., None]; H -= pore * .012; C = mix(B, L3((104, 98, 88)) * (.8 + .4 * n1)[..., None], jm * .85)
    c, mc = ph_('white_rough_plaster', 10, (380, 140)); l = lum(c[..., :3]) / lum(mc); sq = step(l + (rk(fn(1, 7, 9, 1.5)) - .5) * 1.5, 1.14, 1.24) * w; C = mix(C, L3((172, 166, 153)) * (rel(g, mg) * .6 + .4) * (.90 + .2 * n1)[..., None], sq * .94); H = H * (1 - sq * .8) + sq * (.012 + (n1 - .5) * .012)
    st = rk(fn(3, 160, 14, 1.1, .07, 1)); q = step(st, .60, .98) * w * step(rk(fn(1, 6, 15, 1.4)), .3, .8); C = mix(C, C * np.array((.52, .50, .47), F), q * .62); C = C * (.92 + .16 * np.tile(fn(1, 5, 5, 1.3, N=N // 2), (2, 2)))[..., None]; out('SQ_BackWall', C, H, .92 - .05 * sq + .05 * (n1 - .5), studs=20)


def tar():
    """tar paper in lanes of one metre, bleached grey, sealed again with a brush where it leaked, dust lies along the seams"""
    x, y = xy(); a, ma = ph_('tarred_gravel', 2.5); b, mb = ph_('bitumen', 10); L = 10 / 3; w = (fn(1, 8, 2, 1.4) - .5) * .22; k = ((y + w) / L) % 1; lane = np.floor((y + w) / L).astype(int) % 6; ds = np.minimum(k, 1 - k) * L; sh = np.array([1.0, 1.10, .93, 1.05, .90, 1.02], F)[lane]; n1 = fn(20, 420, 6, .9)
    C = L3((104, 102, 98)) * (rel(a, ma) * .55 + .45) * ((lum(b[..., :3]) / lum(mb)) * .35 + .65)[..., None] * sh[..., None]; C = mix(C, C * np.array((1.22, 1.20, 1.15), F), cover(41, .42, .22) * .6); H = (a[..., 3] - .5) * .014 + np.where(k < .5, .010, 0) * np.exp(-ds / .5)
    ln = np.exp(-(((k * L) - .015) / .030) ** 2); C = C * (1 - .55 * ln)[..., None]; H -= ln * .03                                                                      # edge of the next lane
    run = step(rk(fn(1, 14, 43, 1.2, 1, .25)), .50, .62); wd = .10 + .10 * fn(2, 60, 44, 1.2, 1, .3); seal = (1 - step(ds + (n1 - .5) * .10, wd, wd + .05)) * run; C = mix(C, L3((54, 53, 53)) * (.85 + .3 * fn(20, 300, 45, .7, 1, .15))[..., None], seal * .92); H += seal * .014
    P = np.zeros((N, N), F); E = np.zeros((N, N), F)
    for cx, cy, hw, hh, r in ((4.1, 13.4, 1.3, .8, 3), (14.7, 6.2, .8, 1.2, -5), (16.2, 17.4, 1.5, .7, 1)): t = math.radians(r); u = np.abs((x - cx) * math.cos(t) + (y - cy) * math.sin(t)) - hw; v = np.abs(-(x - cx) * math.sin(t) + (y - cy) * math.cos(t)) - hh; d = np.maximum(u, v); P = np.maximum(P, 1 - step(d, -.01, .02)); E = np.maximum(E, 1 - step(np.abs(d + (n1 - .5) * .22), .05, .16))
    C = mix(C, L3((84, 82, 80)) * (rel(a, ma) * .5 + .5), P); C = mix(C, L3((50, 49, 49)), E * .85); H += P * .016 + E * .008
    pond = rk(fn(1, 5, 21, 1.7)); rim = np.exp(-((pond - .84) / .010) ** 2) * step(n1, .35, .7); C = mix(C, L3((150, 140, 124)), rim * .35); dust = np.maximum(cover(47, .30, .20) * .55, np.exp(-ds / .40) * step(rk(fn(2, 200, 49, 1.1)), .35, .9) * .55); dust = np.maximum(dust, step(pond, .84, .98) * .45)
    C = mix(C, L3((156, 142, 120)) * (.80 + .4 * fn(60, 480, 10, .5))[..., None], dust * (1 - seal * .5)); wr = rk(fn(6, 50, 25, 1.1, .30, 1.5)) * step(rk(fn(1, 5, 26, 1.4)), .6, .9); H += step(wr, .80, .99) * .024; out('SQ_RoofTar', C, H, .86 + .08 * dust - .22 * seal - .1 * E, studs=20)


def red():
    """the red rubber paint of nearly every flat roof here: rolled on in lanes, bleached, peeled down to the grey slab where water stood"""
    x, y = xy(); a, ma = ph_('concrete_wall_008', 5); L = 20 / 17; w = (fn(1, 12, 2, 1.3) - .5) * .30; k = ((x + w) / L) % 1; no = np.floor((x + w) / L).astype(int) % 17; r = np.random.RandomState(6); t = r.uniform(.88, 1.10, 17)[no].astype(F); br = fn(30, 420, 3, .7, 1.0, .06); n1 = fn(20, 420, 5, .9); ed = np.minimum(k, 1 - k) * L
    C = L3((148, 70, 52)) * (.86 + .24 * br)[..., None] * t[..., None] * (.93 + .14 * n1)[..., None]; C = C * (1 - .16 * np.exp(-(ed / .05) ** 2))[..., None]; H = (br - .5) * .010 + (a[..., 3] - .5) * .010; bl = cover(31, .45, .30, mixb=.7); C = mix(C, L3((178, 112, 90)) * (.9 + .2 * br)[..., None], bl * .55); dk = cover(33, .16, .10); C = mix(C, C * .74, dk * .7)
    c, mc = ph_('white_rough_plaster', 10); l = lum(c[..., :3]) / lum(mc); zone = rk(fn(1, 6, 8, 1.5)); wn = 1 - step(l + (.5 - zone) * 1.1, .52, .62); edge = np.clip(blur(wn, 2.0) - wn, 0, 1); slab_ = L3((160, 151, 138)) * (rel(a, ma) * .8 + .2) * (.86 + .28 * n1)[..., None]; C = mix(C, slab_, wn); C = mix(C, L3((196, 132, 108)), edge * .55); H -= wn * .014
    z2 = rk(fn(1, 6, 19, 1.3)); cr = np.abs(fn(2, 140, 18, 1.35) - .5); c2 = (1 - step(cr, .0022, .0065)) * step(z2, .60, .75); C = C * (1 - .6 * c2)[..., None]; H -= c2 * .02; seal = (1 - step(cr + (n1 - .5) * .006, .016, .022)) * step(z2, .74, .80); C = mix(C, L3((112, 48, 38)) * (.9 + .2 * br)[..., None], seal * .8 * (1 - c2)); H += seal * .006
    du = cover(35, .28, .22); C = mix(C, L3((170, 148, 120)) * (.85 + .3 * fn(60, 480, 36, .5))[..., None], du * .42); out('SQ_RoofRed', C, H, .80 + .10 * du + .10 * wn - .12 * seal - .06 * dk, studs=20)


def slab():
    """bare concrete roof: poured in fields of 10, lime skin, black where the water stands"""
    x, y = xy(); a, ma = ph_('concrete_wall_008', 5); b, mb = ph_('grey_plaster_02', 10); g, mg = ph_('white_plaster_02', 10, (512, 300)); n1 = fn(20, 420, 5, .9); C = L3((170, 164, 152)) * (rel(a, ma) * .45 + .55) * (lum(b[..., :3]) / lum(mb) * .75 + .25)[..., None] * (rel(g, mg) * .5 + .5); H = (a[..., 3] - .5) * .02 + (b[..., 3] - .5) * .03
    j = np.minimum(np.minimum(x % 10, 10 - x % 10), np.minimum(y % 10, 10 - y % 10)); jm = 1 - step(j + (n1 - .5) * .07, .03, .07); C = C * (1 - .55 * jm)[..., None]; H -= jm * .045; C = C * (1 - .14 * np.exp(-j / .35) * n1)[..., None]
    f = np.array([1.0, 1.06, .95, 1.02], F)[(np.floor(x / 10) + 2 * np.floor(y / 10)).astype(int) % 4]; C = C * f[..., None]; bk = cover(22, .10, .07, slope=.8); C = mix(C, L3((66, 62, 54)), bk * .62); lm = cover(24, .14, .10); C = mix(C, L3((206, 200, 188)), lm * .40); cr = np.abs(fn(2, 140, 28, 1.35) - .5); c2 = (1 - step(cr, .0020, .0060)) * step(rk(fn(1, 6, 29, 1.3)), .66, .78); C = C * (1 - .6 * c2)[..., None]; H -= c2 * .02
    pond = rk(fn(1, 5, 21, 1.7)); rim = np.exp(-((pond - .80) / .012) ** 2) * step(n1, .35, .7); C = mix(C, L3((128, 116, 98)), rim * .30); C = mix(C, C * np.array((.90, .86, .80), F), step(pond, .80, .95) * .7); out('SQ_RoofSlab', C, H, .88 - .08 * lm, studs=20)


def paving():
    """square of the town: worn stone slabs in rows, sand in the joints, black spots of old gum"""
    x, y = xy(); r = np.random.RandomState(3); rows = [0, 1.25, 2.5, 4.0, 5.25, 6.5, 8.0, 9.0, 10.5, 11.5, 13.0, 14.25, 15.5, 16.5, 18.0, 19.0, 20]; d = np.full((N, N), 9, F); t = np.ones((N, N), F); n1 = fn(20, 420, 2, .9); wv = (fn(8, 60, 4, 1) - .5) * .05
    for a, b in zip(rows, rows[1:]):
        m = (y > a) & (y <= b); cc = np.sort((np.cumsum(r.uniform(1.25, 2.5, 20)) + r.uniform(0, 2))); cc = cc[cc < cc[0] + 20 - 1.1] % 20; cc = np.sort(cc); q = np.min([np.minimum((x - c) % 20, (c - x) % 20) for c in cc], 0); d = np.where(m, np.minimum(q, np.minimum(y - a, b - y)), d); t = np.where(m, r.uniform(.84, 1.12, len(cc))[np.searchsorted(cc, x) % len(cc)], t)
    j = 1 - step(d + wv + (n1 - .5) * .04, .035, .085); a, ma = ph_('sandstone_cracks', 10); b, mb = ph_('grey_plaster_02', 5); g, mg = ph_('white_plaster_02', 10); C = L3((176, 163, 144)) * (lum(a[..., :3]) / lum(ma) * .5 + .5)[..., None] * (rel(b, mb) * .4 + .6) * (rel(g, mg) * .6 + .4) * t[..., None]; ro = np.clip(d / .16, 0, 1) ** .5; H = ro * .035 + (a[..., 3] - .5) * .03
    C = mix(C, L3((146, 125, 96)) * (.75 + .5 * fn(60, 480, 7, .4))[..., None], j); C = C * (.82 + .18 * ro)[..., None]; H = H * (1 - j) + j * .004; dt = cover(9, .30, .24); C = mix(C, L3((180, 160, 128)), dt * .36); dk = cover(12, .12, .10); C = mix(C, C * .74, dk * .7); gum = step(rk(fn(60, 160, 11, .2)), .992, .996); C = mix(C, L3((74, 70, 64)), gum * .6); out('SQ_Paving', C, H, .80 - .14 * ro * (1 - dt) + .06 * j, studs=20)


ALL = dict(plaster=plaster, back=back, tar=tar, red=red, slab=slab, paving=paving)
if __name__ == '__main__':
    for n in sys.argv[1:] or ALL: ALL[n]()
