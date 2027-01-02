"""Day surfaces of Map_M3 (C and N 1024, R 512, tiling). python surfaces.py SRC_FOLDER OUT_FOLDER [names]
SRC = 1K pictures of Poly Haven (CC0), <id>_C.jpg _N.jpg _R.jpg _H.jpg _A.jpg, list in CREDITS.md. The hollow brick and the cotton have no source, they are made here.
Rule of the colours: light on them comes from the sun, so nothing is brighter than 214 and nothing is orange. Red, yellow and strong green belong to the story (cap, awning, scarf)."""
import sys, zlib
import numpy as np
from PIL import Image
from scipy import ndimage as nd

SRC, OUT = sys.argv[1], sys.argv[2]
N = 1024
lin = lambda c: np.where(c <= .04045, c / 12.92, ((c + .055) / 1.055) ** 2.4)
srgb = lambda c: np.where(c <= .0031308, c * 12.92, 1.055 * np.clip(c, 0, None) ** (1 / 2.4) - .055)
col = lambda *c: lin(np.array(c, float) / 255)
W = np.array([.2126, .7152, .0722])


def rd(name, k, size=N):
    im = Image.open(f'{SRC}/{name}_{k}.jpg').convert('RGB' if k in 'CN' else 'L')
    return np.asarray(im.resize((size, size), Image.LANCZOS)).astype(float) / 255


blur = lambda a, s: nd.gaussian_filter(a, s, mode='wrap')
step = lambda a, lo, hi: (lambda t: t * t * (3 - 2 * t))(np.clip((a - lo) / (hi - lo), 0, 1))
unit = lambda a: (a - a.mean()) / (a.std() + 1e-6)


def noise(name, size, octaves=5, sx=1.0, sy=1.0):
    """tiling clouds, mean 0, spread 1. size = biggest spot in pixels"""
    r = np.random.default_rng(zlib.crc32(name.encode())); v = np.zeros((N, N))
    for k in range(octaves):
        s = size / 2 ** k; v += unit(nd.gaussian_filter(r.standard_normal((N, N)), (s * sy / 3, s * sx / 3), mode='wrap')) * .62 ** k
    return unit(v)


def flat(C, s):
    """takes the big light and dark spots out: they are what makes a tile repeat"""
    l = (C @ W); b = np.stack([blur(C[..., i], s) for i in range(3)], -1); return C / np.maximum(b, 1e-4) * C.reshape(-1, 3).mean(0)


def tone(C, sat, want, contrast=1.0):
    l = (C @ W)[..., None]; C = l + (C - l) * sat; m = C.reshape(-1, 3).mean(0); return want * np.maximum(C / m, 1e-3) ** contrast


def bump(h, k):
    """normal picture (OpenGL) of a height, k = height in pixels"""
    dx = (np.roll(h, -1, 1) - np.roll(h, 1, 1)) * k / 2; dy = (np.roll(h, 1, 0) - np.roll(h, -1, 0)) * k / 2
    n = np.stack([-dx, -dy, np.ones_like(h)], -1); return n / np.linalg.norm(n, axis=-1, keepdims=True)


dec = lambda n: n * 2 - 1


def add(a, b, k=1.0):
    n = np.stack([a[..., 0] + b[..., 0] * k, a[..., 1] + b[..., 1] * k, a[..., 2]], -1); return n / np.linalg.norm(n, axis=-1, keepdims=True)


def weak(n, k):
    n = np.stack([n[..., 0] * k, n[..., 1] * k, np.maximum(n[..., 2], .05)], -1); return n / np.linalg.norm(n, axis=-1, keepdims=True)


def mix(a, b, m):
    return a + (b - a) * (m[..., None] if a.ndim == 3 else m)


def save(name, C, n, R):
    c = np.clip(srgb(C), 22 / 255, 214 / 255); pic = lambda a: Image.fromarray((np.clip(a, 0, 1) * 255 + .5).astype(np.uint8))
    pic(c).save(f'{OUT}/M3_{name}_C.jpg', quality=92, subsampling=0); pic(n / 2 + .5).save(f'{OUT}/M3_{name}_N.jpg', quality=93, subsampling=0); pic(np.clip(R, .05, 1)).resize((512, 512), Image.BOX).save(f'{OUT}/M3_{name}_R.png', optimize=True)
    a = c.reshape(-1, 3); print(f'{name:14s} mean {(a.mean(0) * 255).round().astype(int)} 5..95 % {(np.percentile(a.mean(1), [5, 95]) * 255).round().astype(int)} rough {R.mean():.2f}')


DO = {}
def job(f): DO[f.__name__] = f; return f


# ---------------------------------------------------------------- walls
RAW = col(142, 136, 127)  # cement under the paint


def plaster(name, coat, under, k):
    """two old coats of lime over cement: the sun took the upper one off in streaks from above, rain washed the lower edge of every patch"""
    a, b = rd('painted_plaster_wall', 'C'), rd('blue_plaster_weathered', 'C')
    fine = lin(a) @ W; fine = fine / blur(fine, 60); fine = np.clip(fine, .6, 1.4)
    h = unit(rd('painted_plaster_wall', 'H')); g = unit((b[..., 0] - b[..., 2]) - blur(b[..., 0] - b[..., 2], 90))  # where its coat is off
    streak = noise(k + 'streak', 150, 5, .16, 1.5); spot = noise(k + 'spot', 120, 6)
    thin = step(g * .55 + streak * .5 + spot * .55, .75, 1.75)  # lower coat shows
    bare = step(spot * .9 + unit(h) * .25 + noise(k + 'x', 26, 4) * .45, 3.0, 3.25)  # chips down to the cement
    C = mix(np.broadcast_to(coat, (N, N, 3)).copy(), np.broadcast_to(under, (N, N, 3)), thin * .6)
    C = C * (1 + .05 * noise(k + 'big', 300, 3) + .035 * streak)[..., None]
    C = mix(C, RAW * (1 + .1 * noise(k + 'raw', 12, 3))[..., None], bare)
    edge = np.clip(blur(bare, 2.2) - bare, 0, 1); C = C * (1 - .35 * edge)[..., None]  # a thin shadow under the paint edge
    grime = step(noise(k + 'grime', 220, 5, .10, 1.8), 1.0, 2.6); C = C * (1 - .16 * grime)[..., None]
    C = C * fine[..., None] ** .9
    n = add(weak(dec(rd('painted_plaster_wall', 'N')), .9), bump(blur(-bare, 1.1) - .25 * blur(thin, 1.5), 5))
    save(name, C, n, .86 + .06 * bare - .05 * (1 - thin))
    return C, n


@job
def PlasterLime(): plaster('PlasterLime', col(203, 198, 187), col(176, 180, 181), 'lime')
@job
def PlasterBlue(): plaster('PlasterBlue', col(152, 161, 165), col(190, 189, 182), 'blue')  # lime with washing blue in it
@job
def PlasterClay(): plaster('PlasterClay', col(176, 156, 145), col(196, 189, 178), 'clay')


@job
def PlasterBroken():
    """lime wall that lost pieces of its plaster: our hollow brick looks out"""
    B, bn, br, _ = hollow('wall')
    a = noise('broken', 330, 6) + .3 * noise('broken2', 30, 4); off = step(a, 1.12, 1.17); rim = step(a, .98, 1.12) - off
    fine = lin(rd('painted_plaster_wall', 'C')) @ W; fine = fine / blur(fine, 60); s = noise('brk', 150, 5, .16, 1.5)
    C = col(198, 193, 182) * (1 + .05 * s + .05 * noise('brkb', 260, 3))[..., None] * fine[..., None]
    C = mix(C, RAW * (1 + .12 * noise('brkr', 10, 3))[..., None], np.clip(rim, 0, 1)); C = mix(C, B * .92, off)
    d = np.roll(off, 7, 0); C = C * (1 - .45 * np.clip(off * (1 - blur(d, 2.5)), 0, 1))[..., None]  # shadow under the upper edge
    n = mix(add(weak(dec(rd('painted_plaster_wall', 'N')), .9), bump(blur(-off - .4 * np.clip(rim, 0, 1), 1.6), 11)), bn, off)
    save('PlasterBroken', C, n / np.linalg.norm(n, axis=-1, keepdims=True), .88 + .04 * off)


# ---------------------------------------------------------------- roofs
@job
def RoofTile():
    """round clay tiles, forty summers old: pale, grey with lichen, not orange"""
    s = lin(rd('roof_09', 'C')); a = rd('roof_09', 'A'); C = tone(flat(s, 170), .5, col(166, 144, 129), .85)
    pale = step(noise('tilepale', 60, 4), .3, 2.0); C = mix(C, col(186, 174, 160) * (s @ W / (s @ W).mean())[..., None] ** .6, pale * .4)
    save('RoofTile', C * (.5 + .5 * a[..., None]), dec(rd('roof_09', 'N')), np.clip(rd('roof_09', 'R') * .25 + .72, 0, .97))


@job
def RoofTar():
    """felt with tar, grey from the sun, gravel swept thin by the rain, pale rings where last night's water dried"""
    t = lin(rd('tarred_gravel', 'C')); g = lin(rd('gravel_floor_02', 'C')); gh = unit(rd('gravel_floor_02', 'H')); h = noise('tarbig', 340, 6)
    C = tone(flat(t, 120), .5, col(108, 107, 106), .8) * (1 + .05 * noise('tarm', 90, 5))[..., None]
    grav = step(h * .42 + gh * .95 + .45 * noise('tarf', 14, 3), .85, 1.7)
    C = mix(C, tone(flat(g, 80), .7, col(134, 131, 125), .8), grav)
    y = np.arange(N)[:, None] / N; seam = np.zeros((N, N)); wob = noise('seam', 200, 4)[0] * 2.4
    lap = np.zeros((N, N))
    for k in (.20, .70):  # felt is 1 m wide: two laps in 14 studs... the tar that came out of the seam is still black
        d = (y * N - k * N) - wob[None] ; seam += np.exp(-(d / 5.5) ** 2) * (1 + .5 * noise('sm', 30, 3)); lap += step(d, -2, 1) * np.exp(-np.maximum(d, 0) / 22)
    C = mix(C, col(66, 65, 66), np.clip(seam, 0, 1) * .75 * (1 - grav * .6))
    p = -h + .12 * noise('ringn', 60, 4)  # low places of the roof
    for lv, w, s in ((1.05, .050, .5), (1.42, .035, .35)): C = mix(C, col(176, 171, 160), np.exp(-((p - lv) / w) ** 2) * s)
    silt = step(p, 1.05, 2.2); C = mix(C, col(136, 131, 122), silt * .4)
    n = mix(weak(dec(rd('tarred_gravel', 'N')), .8), dec(rd('gravel_floor_02', 'N')), grav); n = add(n, bump(blur(np.clip(seam, 0, 1) + lap * .6, 1.2), 3))
    save('RoofTar', C, n, .90 - .16 * np.clip(seam, 0, 1) + .05 * grav)


@job
def Tin():
    """corrugated zinc, dull and chalky, two laps with nails and rust that ran down from them"""
    s = lin(rd('corrugated_iron_02', 'C')); a = rd('corrugated_iron_02', 'A'); l = (s @ W); l = l / blur(l, 40)
    C = col(138, 141, 142) * (1 + .06 * noise('tinb', 220, 5, .5, 1.4) + .035 * noise('tinf', 40, 4, .25, 2))[..., None] * l[..., None] ** .55
    y = np.arange(N)[:, None] * np.ones(N); rust = np.zeros((N, N)); nail = np.zeros((N, N)); lap = np.zeros((N, N)); r = np.random.default_rng(4); H = rd('corrugated_iron_02', 'H'); prof = blur(H, 3).mean(0)
    top = [x for x in range(N) if prof[x] == prof[np.arange(x - 9, x + 10) % N].max()]
    top = [x for i, x in enumerate(top) if i == 0 or x - top[i - 1] > 12]
    xx = np.arange(N)
    for k in (.08, .58):
        d = y - k * N - 3 * np.sin(xx / N * 2 * np.pi * 2)[None]; d = (d + N / 2) % N - N / 2; lap += step(d, -1, 1) * np.exp(-np.maximum(d, 0) / 10); C = C * (1 - .5 * np.exp(-((d - 2) / 3.0) ** 2))[..., None]
        for i, x in enumerate(top):
            if i % 3: continue
            dx = (xx - x + N / 2) % N - N / 2; dy = d + 16; nail = np.maximum(nail, step(6.0 - np.hypot(dx, dy), 0, 1.5)); L = r.uniform(30, 190); rust += np.exp(-(dx / (5 + np.maximum(dy, 0) * .02)) ** 2) * step(dy, -3, 3) * np.exp(-np.maximum(dy, 0) / L) * r.uniform(.25, .9)
    spots = step(noise('tinr', 90, 6, .5, 1.3) + .4 * noise('tinr2', 14, 3), 1.75, 2.5)
    m = np.clip(rust * (.8 + .35 * noise('rr', 12, 3)) + spots * .8, 0, 1); C = mix(C, col(122, 91, 74) * (1 + .15 * noise('rc', 9, 3))[..., None], m * .8); C = mix(C, col(120, 120, 118), nail)
    C = C * (.55 + .45 * a[..., None]); n = add(dec(rd('corrugated_iron_02', 'N')), bump(blur(lap + nail * .8, 1), 3))
    save('Tin', C, n, .56 + .34 * m + .05 * noise('tr', 60, 3))


# ---------------------------------------------------------------- ground
@job
def Plaza():
    """six-cornered concrete stones like in every small square there, 2 x 2 of the source with an own tone for every stone. The night's rain still sits dark in the joints and low places"""
    q = N // 2; two = lambda a: np.tile(a, (2, 2) + (1,) * (a.ndim - 2)); c = two(lin(rd('hexagonal_concrete_paving', 'C', q))); h = two(rd('hexagonal_concrete_paving', 'H', q)); a = two(rd('hexagonal_concrete_paving', 'A', q)); n = two(rd('hexagonal_concrete_paving', 'N', q))
    l = c @ W; stone = blur(h, 1.2) > np.quantile(h, .17); lab, k = nd.label(nd.binary_erosion(stone, iterations=2))
    for i, j in ((0, -1),):  # stones over the edge of the picture are one stone
        for u, v in list(zip(lab[0], lab[-1])) + list(zip(lab[:, 0], lab[:, -1])):
            if u and v and u != v: lab[lab == v] = u
    near = nd.distance_transform_edt(np.pad(lab, 24, mode='wrap') == 0, return_distances=False, return_indices=True); big = np.pad(lab, 24, mode='wrap')[tuple(near)][24:-24, 24:-24]
    r = np.random.default_rng(11); t = r.normal(0, 1, k + 2); hue = r.normal(0, 1, k + 2); rep = r.random(k + 2) < .035
    C = tone(flat(c, 60), .55, col(158, 153, 145), .85) * (1 + .055 * t[big])[..., None]; C = C * (1 + np.array([.016, 0, -.02]) * hue[big][..., None]); C = mix(C, col(134, 135, 135) * (l / blur(l, 30))[..., None], rep[big] * .7)  # a few were laid new
    joint = 1 - step(blur(h, .8), np.quantile(h, .04), np.quantile(h, .22)); wet = step(noise('plazawet', 150, 6) + joint * .9, 1.6, 2.6); C = C * (1 - .30 * joint)[..., None] * (1 - .15 * wet)[..., None]
    C = C * (1 - .10 * step(noise('foot', 200, 5), .6, 2))[..., None]; gum = step(noise('gum', 9, 1), 3.7, 3.9); C = mix(C, col(92, 90, 88), gum * .6)
    save('Plaza', C * (.6 + .4 * a[..., None]), dec(n), np.clip(.88 - .26 * wet, .4, 1))


@job
def ConcreteRaw():
    """floor that never got its tiles: trowel marks, cement dust, one line of the formwork"""
    s = lin(rd('dirty_concrete', 'C')); l = s @ W; k = l / blur(l, 55); C = tone(flat(s, 34), .5, col(151, 148, 142), .42)
    C = C * (1 + .06 * noise('cb', 300, 5))[..., None]; dust = step(noise('dust', 240, 6), .2, 2.2); C = mix(C, col(180, 175, 166), dust * .3)
    crack = np.abs(noise('crack', 260, 5)); m = np.exp(-(crack / .012) ** 2) * step(noise('crackm', 300, 3), .7, 1.4); C = C * (1 - .55 * m)[..., None]
    drop = step(noise('drop', 22, 2), 2.9, 3.2); C = mix(C, col(170, 167, 160), drop * .8)
    n = add(weak(dec(rd('dirty_concrete', 'N')), .8), bump(blur(-m + drop * .8, .9), 3)); save('ConcreteRaw', C, n, .90 - .05 * dust + 0 * k)


@job
def YardDust():
    """yard of a building site: trodden earth, pale from cement, small stones"""
    a, b = lin(rd('dirt_floor', 'C')), lin(rd('dry_ground_rocks', 'C')); m = step(noise('yard', 260, 6) + .9 * unit(rd('dry_ground_rocks', 'H')), .5, 2.4)
    C = mix(tone(flat(a, 90), .5, col(158, 147, 133), .85), tone(flat(b, 90), .5, col(142, 131, 118), .8), m); cem = step(noise('cement', 300, 6), .9, 2.4); C = mix(C, col(182, 178, 170), cem * .28)
    damp = step(noise('yarddamp', 330, 5), 1.0, 2.2); C = C * (1 - .12 * damp)[..., None]; n = mix(dec(rd('dirt_floor', 'N')), dec(rd('dry_ground_rocks', 'N')), m); save('YardDust', C, n / np.linalg.norm(n, axis=-1, keepdims=True), .95 - .12 * damp)


# ---------------------------------------------------------------- hollow brick, made from nothing
def hollow(seed, nx=8, ny=12):
    """red clay blocks with grooves, laid fast: mortar pressed out, some rows a little off, some corners gone. gives colour, normal, roughness, height"""
    r = np.random.default_rng(zlib.crc32(seed.encode())); H = np.zeros((N, N)); T = np.zeros((N, N, 3)); M = np.ones((N, N)); bh, bw = N / ny, N / nx; Y, X = np.mgrid[0:N, 0:N].astype(float); wob = noise(seed + 'wob', 40, 3) * 1.1; wob2 = noise(seed + 'wob2', 40, 3) * 1.1
    base = [col(166, 141, 126), col(158, 134, 121), col(176, 152, 136), col(153, 132, 122), col(171, 148, 135)]
    for j in range(ny):
        off = (.5 if j % 2 else 0) + r.normal(0, .025)
        for i in range(nx):
            cx, cy = (i + off + .5) * bw + r.normal(0, 1.4), (j + .5) * bh + r.normal(0, .9); w, h = bw / 2 - 4.6 + r.normal(0, .7), bh / 2 - 4.9 + r.normal(0, .5); tilt = r.normal(0, .006)
            dx = (X - cx + N / 2) % N - N / 2; dy = (Y - cy + N / 2) % N - N / 2 + dx * tilt; ex, ey = w - np.abs(dx + wob), h - np.abs(dy + wob2); e = np.minimum(ex, ey); m = step(e, -.6, 1.6)
            groove = .5 - .5 * np.cos((dy / (2 * h) + .5) * 2 * np.pi * 7); prof = np.clip(e / 3.5, 0, 1) ** .5 * (.86 + .14 * step(groove, .22, .5))
            c = base[r.integers(5)] * r.normal(1, .05); H = np.where(m > .5, prof + r.normal(0, .05), H); T = T * (1 - m[..., None]) + c * m[..., None] * (.88 + .12 * step(groove, .15, .5))[..., None]; M = M * (1 - m)
    g = noise(seed + 'fine', 7, 3); chip = step(noise(seed + 'chip', 26, 5), 2.35, 2.6) * (1 - M); H = H - chip * .55; T = mix(T, T * 1.12, chip)
    mort = (.46 + .10 * noise(seed + 'mort', 18, 4)); blob = step(noise(seed + 'blob', 30, 4), 1.4, 1.9); mh = np.where(blob > 0, np.maximum(mort, .6 + .5 * blob), mort); H2 = np.maximum(H, mh * np.maximum(M, blob * step(blur(M, 7), .12, .3))); isM = step(H2 - H, .0, .05)
    C = T * (1 + .05 * g + .05 * noise(seed + 'st', 120, 5))[..., None]; C = mix(C, col(163, 158, 150) * (1 + .07 * g + .05 * noise(seed + 'mm', 40, 4))[..., None], isM)
    ao = np.clip(1 - .85 * np.clip(blur(H2, 5) - H2, 0, 1), .45, 1); C = C * ao[..., None]; wash = step(noise(seed + 'wash', 260, 5, .3, 1.5), .9, 2.4); C = mix(C, col(178, 170, 160), wash * .33)
    return C, bump(blur(H2 + .025 * g, .7), 7), .92 + 0 * H2, H2


@job
def BrickHollow(): C, n, R, _ = hollow('wall'); save('BrickHollow', C, n, R)


# ---------------------------------------------------------------- cloth
@job
def Wood():
    """old boards, bleached by the sun: grey on top, warm where feet have rubbed them. They run along u"""
    C = lin(rd('weathered_planks', 'C')); C = tone(flat(C, 120), .55, col(168, 150, 128), .85); a = rd('weathered_planks', 'A'); m = step(noise('rub', 260, 4), .3, 1.6)
    C = mix(C, tone(C, .2, col(178, 172, 160), .8), .55 * step(noise('grey', 300, 4), -.2, 1.4)); C = C * (1 + .10 * m[..., None]) * (.55 + .45 * a[..., None]); save('Wood', C, dec(rd('weathered_planks', 'N')), np.clip(rd('weathered_planks', 'R') * .3 + .62, 0, .95))


@job
def Cotton():
    """washed sheet, still a little wrinkled from wringing. Grey-white: the sun makes the rest"""
    y, x = np.mgrid[0:N, 0:N]; w = .5 * np.sin(x * 2 * np.pi / 4) + .5 * np.sin(y * 2 * np.pi / 4); a = np.abs(noise('w1', 190, 4, .55, 1.6)); b = np.abs(noise('w2', 120, 4, 1.4, .7)); f = -np.exp(-a * 5) * .7 - np.exp(-b * 6) * .45 + .15 * noise('w3', 260, 3); f = blur(f, 4)
    C = col(197, 198, 199) * (1 + .055 * unit(f) * .6 + .012 * w)[..., None]; save('Cotton', C, bump(f, 3), .95 + 0 * f)


for k in sys.argv[3:] or DO: DO[k]()
