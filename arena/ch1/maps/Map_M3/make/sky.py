"""Day sky of Map_M3: six faces, 1024. python sky.py SKY.hdr OUT_FOLDER
Clouds: Poly Haven kloofendal_48d_partly_cloudy_puresky (CC0), pulled apart by the wind. Hills and roofs on the horizon: painted here.
The painted sun stands exactly where Lighting puts it (ClockTime 9.95, Latitude 50.6 = 50 degrees high, half over the right shoulder when you look from LAUNDRY to the square)."""
import sys
import numpy as np
from PIL import Image
from scipy import ndimage as nd

SRC, OUT = sys.argv[1], sys.argv[2]
SUN = np.array([.455, .766, .455]); SUN /= np.linalg.norm(SUN)
N, SS = 1024, 2
srgb = lambda c: np.where(c <= .0031308, c * 12.92, 1.055 * np.clip(c, 0, None) ** (1 / 2.4) - .055)
lin = lambda c: np.where(c <= .04045, c / 12.92, ((c + .055) / 1.055) ** 2.4)
col = lambda *c: lin(np.array(c, float) / 255)
step = lambda a, lo, hi: (lambda t: t * t * (3 - 2 * t))(np.clip((a - lo) / (hi - lo), 0, 1))


def hdr(f):
    d = open(f, 'rb').read(); p = d.index(b'\n\n') + 2; q = d.index(b'\n', p); h, w = int(d[p:q].split()[1]), int(d[p:q].split()[3]); a = np.frombuffer(d, np.uint8, offset=q + 1); o = 0; out = np.zeros((h, w, 4), np.uint8)
    for y in range(h):
        o += 4
        for c in range(4):
            x = 0; row = out[y, :, c]
            while x < w:
                n = int(a[o])
                if n > 128: row[x:x + n - 128] = a[o + 1]; x += n - 128; o += 2
                else: row[x:x + n] = a[o + 1:o + 1 + n]; x += n; o += n + 1
    return out[..., :3] * np.exp2(out[..., 3:].astype(float) - 136)


H = hdr(SRC); H = H[::2, ::2] * .25 + H[1::2, ::2] * .25 + H[::2, 1::2] * .25 + H[1::2, 1::2] * .25; h, w, _ = H.shape
L = H.sum(-1); i, j = np.unravel_index(nd.gaussian_filter(L, 3, mode='wrap').argmax(), L.shape); el0, az0 = 90 - (i + .5) / h * 180, (j + .5) / w * 360
print('sun of the picture: height', round(el0, 1), 'turn', round(az0, 1), 'size', w, h)
# ---- wind: every cloud drags a torn tail to one side
r = np.random.default_rng(3); big = nd.gaussian_filter(r.standard_normal((h, w)), (5, 26), mode=('nearest', 'wrap')); big /= big.std(); fine = nd.gaussian_filter(r.standard_normal((h, w)), (1.6, 14), mode=('nearest', 'wrap')); fine /= fine.std()
M = np.zeros((h, w, 3)); T = np.zeros((h, w, 1)); y, x = np.mgrid[0:h, 0:w]; k = 26; Hc = np.minimum(H, 6)
for s in range(k):
    f = s / k; q = np.exp(-2.4 * f) * np.clip(1 + .9 * fine + .5 * big, .02, 4) ** (f * 2.2); d = (f * 34 * (1 + .55 * big)); xs = (x - d).astype(int) % w; ys = np.clip(y + (f * 4 * big), 0, h - 1).astype(int); M += Hc[ys, xs] * q[..., None]; T += q[..., None]
H = np.maximum(M / T * .62 + Hc * .38, 0)


def look(d):
    """colour towards d (…,3)"""
    el = np.degrees(np.arcsin(np.clip(d[..., 1], -1, 1))); az = np.degrees(np.arctan2(d[..., 2], d[..., 0])); sun = np.degrees(np.arctan2(SUN[2], SUN[0]))
    X = ((az - sun + az0) % 360) / 360 * w - .5; lift = np.interp(el, [-90, 0, 50, 90], [-90, 1.0, el0, 90]); Y = (90 - np.maximum(lift, 1.0)) / 180 * h - .5
    s = np.stack([nd.map_coordinates(H[..., c], [Y, X], order=1, mode='grid-wrap') for c in range(3)], -1)
    # colours of our day: the picture gives light and dark, blue comes from here
    v = s @ np.array([.2126, .7152, .0722]); wh = step(1 - (s[..., 2] - s[..., 0]) / np.maximum(s[..., 2], 1e-4), .42, .86); up = np.clip(el, 0, 90)[..., None] / 90
    blue = col(176, 199, 214) * (1 - np.clip(up * 3.2, 0, 1)) + np.clip(up * 3.2, 0, 1) * (col(118, 156, 191) * (1 - up) + col(78, 118, 164) * up)
    t = np.clip(v / np.percentile(VV, 97), 0, 1.25)[..., None]; cloud = col(142, 154, 170) * (1 - np.clip(t, 0, 1)) + np.clip(t, 0, 1) * col(238, 239, 238)
    C = blue * (1 - wh[..., None]) + cloud * wh[..., None]
    a = np.degrees(np.arccos(np.clip(d @ SUN, -1, 1)))[..., None]; C = C + col(255, 250, 238) * (.55 * np.exp(-(a / 5) ** 2) + .16 * np.exp(-a / 16)); C = np.where(a < 1.5, 1.0, C)  # its own sun
    haze = np.clip(1 - el / 14, 0, 1)[..., None] ** 1.6; C = C * (1 - .75 * haze) + col(203, 213, 219) * .75 * haze
    return horizon(C, d, el, az % 360)


# turned so that the sun stands in a clear hole between the clouds
WH = step(1 - (H[..., 2] - H[..., 0]) / np.maximum(H[..., 2], 1e-4), .42, .86); ROW = int((90 - el0) / 180 * h); WH = nd.gaussian_filter(WH[ROW - 70:ROW + 70].mean(0), 38, mode='wrap'); az0 = (WH.argmin() + .5) / w * 360; print('clear sky at', round(az0, 1), WH.min().round(3))
VV = (H @ np.array([.2126, .7152, .0722]))[:h // 2]
rng = np.random.default_rng(17)


def ring(seed, n, amp, base):  # hills: a line of heights around the whole horizon
    r = np.random.default_rng(seed); a = np.arange(3600) / 3600 * 2 * np.pi; v = sum(np.sin(a * f + r.uniform(0, 7)) * f ** -1.0 * r.uniform(.5, 1.3) for f in range(2, n)); return base + amp * v / np.abs(v).max()


HILL = [(ring(5, 60, 1.5, 3.4), (160, 180, 197)), (ring(8, 90, 1.0, 1.7), (146, 166, 182))]


def town(seed, wmin, wmax, lo, hi):
    r = np.random.default_rng(seed); a = 0.; out = []
    while a < 360: q = r.uniform(wmin, wmax); out.append((a, min(a + q, 360), r.uniform(lo, hi), r.random(), r.random(), r.random())); a += q
    return out


# rows of low houses one behind the other, seen from a roof: far ones thin and pale. (edge of the roofs, height of a house, colour of the air)
ROWS = [(-.15, .30, .86), (-.40, .36, .80), (-.72, .46, .73), (-1.15, .62, .65), (-1.75, .85, .57), (-2.6, 1.2, .49), (-3.8, 1.7, .42), (-5.5, 2.4, .36), (-7.9, 3.2, .31), (-11.0, 4.4, .28), (-15.2, 6.0, .26)]
TOWN = [(town(31 + i, h * 1.1, h * 3.6, e - h * .30, e + h * .34), h, air) for i, (e, h, air) in enumerate(ROWS)]
WALL = [(206, 201, 190), (158, 169, 176), (184, 164, 152), (196, 192, 184), (170, 150, 138), (188, 186, 180), (176, 172, 164)]
ROOF = [(128, 126, 124), (168, 150, 138), (150, 148, 144), (186, 182, 174)]
AIR = col(186, 200, 210)


def horizon(C, d, el, az):
    for line, c in HILL:
        t = np.interp(az, np.arange(3600) / 10, line, period=360); m = step(t - el, 0, .07)[..., None]; k = np.clip((t - el) / 4, 0, 1)[..., None]; C = C * (1 - m) + m * (col(*c) * (1 - k * .5) + AIR * k * .5)
    if el.min() > 6: return C
    low = step(-el, .0, .6)[..., None]; C = C * (1 - low) + AIR * .92 * low
    sun = np.degrees(np.arctan2(SUN[2], SUN[0])) % 360
    for B, h, air in TOWN:
        P = np.array(B); ix = np.clip(np.searchsorted(P[:, 0], az, side='right') - 1, 0, len(B) - 1); top, q, s, u = P[ix, 2], P[ix, 3], P[ix, 4], P[ix, 5]; wd = P[ix, 1] - P[ix, 0]; x = az - P[ix, 0]; f = x / wd
        lid = h * .30  # how much of its roof you see from above
        at = .25 + .5 * s; hut = (u < .42) & (np.abs(f - at) * wd < h * .30) & (el < top + h * .34); tx = np.abs(f - 1 + at) * wd; tank = (u > .3) & (u < .8) & (tx < h * .09) & (el < top + h * .30) & (el > top + h * .08); foot = (u > .3) & (u < .8) & (np.abs(tx - h * .07) < h * .012) & (el < top + h * .1); mast = (u > .74) & (np.abs(f - .5) * wd < h * .014) & (el < top + h * .7)
        body = el < top; m = body | hut | tank | mast | foot
        wall = np.array([col(*c) for c in WALL])[(q * len(WALL)).astype(int)]; roof = np.array([col(*c) for c in ROOF])[(s * len(ROOF)).astype(int)]
        cut = .25 + .55 * u; face = np.where(f < cut, 1.0, .70) * (.90 + .16 * s) * (.84 - .16 * np.cos(np.radians(az - sun)))  # one wall in the sun, one in the shade
        y = (top - lid - el) / h; g = np.floor(x / (h * .30)); wx = np.mod(x / (h * .30), 1); rnd = np.mod(np.sin(g * 12.99 + ix * 78.2 + np.floor(y / .34) * 37.7) * 43758.5, 1); wy = np.mod(y / .34, 1); win = (y > .06) & (wx > .3) & (wx < .62) & (wy > .25) & (wy < .72) & (rnd > .42); face = np.where(win, face * .5, face); K = wall * face[..., None]
        K = np.where((el > top - lid)[..., None] & body[..., None], roof * 1.02, K); K = np.where(((el > top - lid * .12) & body)[..., None], wall * .95, K); K = np.where(((np.abs(el - top + lid) < h * .025) & body)[..., None], wall * 1.08, K)
        K = np.where((hut & ~body)[..., None], wall * np.where((f - at) < .1, .95, .7)[..., None], K); K = np.where(((tank | mast | foot) & ~body)[..., None], col(92, 98, 104), K); C = np.where(m[..., None], K * (1 - air) + AIR * air, C)
    bot = np.clip((-el - 15) / 9, 0, 1)[..., None]; return C * (1 - bot) + bot * AIR * .85


def face(fn):
    n = N * SS; c = (np.arange(n) + .5) / n * 2 - 1; U, V = np.meshgrid(c, c); o = np.ones_like(U); d = np.stack(fn(U, V, o), -1); d /= np.linalg.norm(d, axis=-1, keepdims=True); C = look(d); return C.reshape(N, SS, N, SS, 3).mean((1, 3))


FACES = {'Lf': lambda U, V, o: (o, -V, U), 'Rt': lambda U, V, o: (-o, -V, -U), 'Bk': lambda U, V, o: (-U, -V, o), 'Ft': lambda U, V, o: (U, -V, -o), 'Up': lambda U, V, o: (-V, o, -U), 'Dn': lambda U, V, o: (V, -o, -U)}
for k, fn in FACES.items():
    a = srgb(face(fn)) * 255; Image.fromarray(np.clip(a + rng.uniform(0, 1, a.shape), 0, 255).astype(np.uint8)).save(f'{OUT}/M3_Sky{k}.jpg', quality=93, subsampling=0); print(k, a.mean((0, 1)).round())
