"""mats.py: what things are made of. surf = paint, metal, wood, stone with age; the table T holds every surface by name."""
import numpy as np
from atlas import L3, lum, lin, srgb, mix, step, photo, F

GR = (40, 35, 30)      # old dirt
DU = (158, 140, 112)   # dust of the street
MUD = (96, 80, 60)


def surf(g, col=(120, 120, 120), rough=.55, photo=None, tile=4, pmix=.7, pcol=0, by='q', turn=False, st=(1, 1), bump=.012, big=.14, bigf=.5, speck=.05, fine=.0015, rust=0, rustcol=(1, 1, 1), wear=0, wearcol=(118, 120, 122), weard=.045,
         grime=.5, grimecol=GR, drip=.25, foot=0, footcol=MUD, dust=.2, dustcol=DU, ao=.5, sun=0, metal=0, wearmetal=None, layers=(), seed=0):
    n = g.size; y = g.p[:, 1]; up = g.n[:, 1]; B = np.repeat(L3(col)[None], n, 0); H = np.zeros(n, F); R = np.full(n, rough, F); M = np.full(n, metal, F)
    if photo:
        c, h, r, mean = g.photo(photo, tile, by, turn, st); l = lum(c) / lum(mean); B = B * (1 + (l - 1) * pmix)[:, None]
        if pcol: B = mix(B, c * (lum(B) / np.maximum(lum(c), 1e-3))[:, None], pcol)
        H += (h - .5) * bump; R += (r - r.mean()) * .5
    B = B * (1 + (g.noise(bigf, 4, 1 + seed) - .5) * 2 * big + (g.noise(26, 2, 2 + seed) - .5) * 2 * speck)[:, None]
    for f in layers: B, R, H, M = f(g, B, R, H, M)
    e = np.exp(-(g.ex / weard) ** 1.5) * step(g.ao, .25, .6)
    if wear:
        t = e + (g.noise(5, 5, 3 + seed) - .5) * 2.2; th = 1.15 - wear * .6; w = step(t, th - .07, th + .07); w = np.maximum(w, step(g.noise(9, 6, 8 + seed, (1, .35, 1)), .70, .74) * wear * .5)
        B = mix(B, L3(wearcol) * (1 + (g.noise(30, 2, 21) - .5) * .5)[:, None], w); R = R - .08 * w; H -= w * .003; M = np.maximum(M, w * (metal if wearmetal is None else wearmetal))
    if rust:   # it starts at edges, seams and low ends, eats into the plate in some regions only, stains the paint around it and runs down
        zone = g.noise(.42, 3, 14 + seed); low = 1 - step(g.ao, .35, .85); t = g.noise(2.6, 8, 4 + seed) * .62 + zone * .55 + e * .20 + low * .16; th = 1.02 - .52 * rust ** .8; r = step(t, th - .012, th + .03); halo = step(t, th - .13, th + .02)
        c, h, _, mc = g.photo('acg:Rust006', 2.6, 'p'); c = mix(c * 1.3, L3((140, 92, 60)) * np.clip(lum(c) / lum(mc), .35, 2.0)[:, None], .55); q = step(g.noise(3.6, 4, 6 + seed, (1, .07, 1)), .52, .80) * step(zone, .42, .75) * rust * .75 * (1 - np.abs(up)); st_ = L3((126, 74, 44)); B = mix(B, B * .45 + st_ * .55, np.maximum(q, halo * .55))
        B = mix(B, c * np.array(rustcol, F) * (.80 + .45 * g.noise(6, 4, 15 + seed))[:, None], r * .95); R = R + .28 * r + .10 * halo * (1 - r); H += r * (.001 + .009 * (h - .45)); M = M * (1 - np.maximum(r, halo * .5))
    if drip: q = step(g.noise(4.5, 4, 5 + seed, (1, .07, 1)), .50, .76) * drip * (1 - np.abs(up)); B = mix(B, B * .35 + L3(grimecol) * .3, q); R = R + .1 * q
    if grime:
        q = step(1 - g.ao, .10, .70) * (.35 + .65 * step(g.noise(3, 5, 7 + seed), .25, .7)) * grime + np.exp(-g.cv / (.05 * g.sc)) * .45 * grime * step(g.noise(6, 4, 17), .2, .6); q = np.clip(q, 0, .92)
        B = mix(B, L3(grimecol), q); R = R + .18 * q; M = M * (1 - q * .8)
    if foot: q = np.clip((foot - y + (g.noise(2.2, 5, 9 + seed) - .5) * foot * 1.3) / (foot * .8), 0, 1) * .72; B = mix(B, L3(footcol) * (.75 + .5 * g.noise(9, 4, 10))[:, None], q); R = R + .2 * q; M = M * (1 - q)
    if dust: q = step(up, .2, .95) * dust * (.25 + 1.1 * g.noise(1.4, 4, 13 + seed)); B = mix(B, L3(dustcol), np.clip(q, 0, .9)); R = R + .25 * q; M = M * (1 - np.clip(q, 0, 1))
    if sun: q = sun * (.4 + .6 * step(up, -.2, .8)); B = mix(B, (lum(B)[:, None] * .5 + .5 * B) * 1.25 + .03, q)
    B = B * (1 - ao + ao * g.ao)[:, None]; H += (g.noise(38, 3, 12) - .5) * 2 * fine; R = R + (g.noise(1.7, 4, 11) - .5) * .22
    return B, np.clip(R, .06, .97), H, M


# ---------------------------------------------------------------- layers: extra marks between paint and age
def bands(ax, pos, width, col, soft=.01, rough=None):
    """painted stripe across an axis at a height"""
    def f(g, B, R, H, M):
        q = 1 - step(np.abs(g.p[:, ax] - pos + (g.noise(8, 3, 31) - .5) * soft * 3), width / 2 - soft, width / 2 + soft); return mix(B, L3(col), q), R if rough is None else R * (1 - q) + rough * q, H, M
    return f


def grooves(ax, pitch, width, depth, dark=.5, off=0, q=False):
    """lines cut in at even steps (planks, plates)"""
    def f(g, B, R, H, M):
        x = (g.q[:, ax] if q else g.p[:, ax]) + off; d = np.abs((x / pitch + .5) % 1 - .5) * pitch; k = 1 - step(d, width * .4, width); return B * (1 - k * dark)[:, None], R, H - k * depth, M
    return f


def ribs(ax, pitch, depth, q=True, sharp=1.0, dark=.25):
    """waves: corrugated sheet, slats"""
    def f(g, B, R, H, M):
        x = (g.q[:, ax] if q else g.p[:, ax]) / pitch; w = .5 + .5 * np.cos(2 * np.pi * x); w = w ** sharp; return B * (1 - dark + dark * w)[:, None], R, H + w * depth, M
    return f


def weave(f=14, depth=.006, dark=.25):
    """cloth: threads over and under"""
    def fn(g, B, R, H, M):
        a, b = g.q[:, 0] * f, g.q[:, 1] * f; s = np.sin(np.pi * a) ** 2 * ((np.floor(b) % 2) * 1.0) + np.sin(np.pi * b) ** 2 * (((np.floor(a) + 1) % 2) * 1.0); w = np.where((np.floor(a) + np.floor(b)) % 2 < 1, np.sin(np.pi * (b % 1)), np.sin(np.pi * (a % 1)))
        return B * (1 - dark + dark * w)[:, None], R, H + w * depth, M
    return fn


def folds(f=1.2, depth=.03, st=(1, 1, 1), seed=40):
    def fn(g, B, R, H, M): w = g.noise(f, 3, seed, st); return B * (.86 + .28 * w)[:, None], R, H + (w - .5) * depth, M
    return fn


def worn(col, k=.5, f=1.6, seed=50, h=-.004, lo=.52, rough=None):
    """places where the top coat is gone and another colour looks through"""
    def fn(g, B, R, H, M):
        e = np.exp(-(g.ex / .06) ** 1.5); t = g.noise(f * 1.5, 8, seed) * .58 + g.noise(f * .30, 3, seed + 7) * .50 + e * .14; th = lo + .18 * (1 - k); q = step(t, th, th + .022); rim = step(t, th - .06, th) * (1 - q)   # clusters, not dots
        B = B * (1 - .10 * rim)[:, None]; return mix(B, L3(col) * (.75 + .5 * g.noise(9, 4, seed + 1))[:, None], q * .94), R if rough is None else R * (1 - q) + rough * q, H + q * h, M
    return fn


T = {'surf': surf}


def add(name, **k):
    T[name] = k; return name


def like(name, old, **k):
    T[name] = {**T[old], **k}; return name


WOOD, WOODR = 'rough_wood', 'rough_wood'
# ---- metals and paint
add('iron', col=(46, 48, 50), rough=.48, rust=.34, wear=.45, wearcol=(96, 94, 90), grime=.5, drip=.2, dust=.35)
add('ironblack', col=(28, 29, 31), rough=.42, rust=.18, wear=.5, wearcol=(84, 80, 74), grime=.5, drip=.15, dust=.35)
add('irongreen', col=(38, 62, 52), rough=.42, rust=.30, wear=.55, wearcol=(92, 72, 56), grime=.6, drip=.3, dust=.35, foot=.4)
add('galv', col=(128, 132, 133), rough=.44, photo='acg:Rust006', pmix=.16, by='p', tile=3, rust=.22, wear=.2, wearcol=(160, 162, 162), grime=.5, drip=.4, dust=.3)
add('steel', col=(104, 107, 110), rough=.40, photo='acg:Rust006', pmix=.2, by='p', tile=3, rust=.25, wear=.3, wearcol=(150, 152, 152), grime=.55, drip=.25)
add('steelnew', col=(142, 145, 147), rough=.32, rust=.06, wear=.3, wearcol=(170, 172, 172), grime=.45, drip=.1, dust=.1)
add('rusty', col=(92, 60, 42), rough=.72, photo='acg:Rust006', pcol=.8, pmix=.9, by='p', tile=3, rust=.7, wear=.3, wearcol=(110, 96, 84), grime=.5, drip=.4, dust=.3)
add('white', col=(196, 194, 186), rough=.42, rust=.14, wear=.35, wearcol=(98, 82, 68), grime=.5, drip=.45, dust=.2)
add('cream', col=(196, 182, 150), rough=.45, rust=.18, wear=.4, wearcol=(98, 80, 64), grime=.55, drip=.45, dust=.2)
add('blue', col=(48, 84, 112), rough=.42, rust=.20, wear=.45, wearcol=(108, 96, 84), grime=.5, drip=.35, dust=.25)
add('red', col=(134, 44, 34), rough=.42, rust=.18, wear=.45, wearcol=(120, 104, 92), grime=.5, drip=.3, dust=.25)
add('yellow', col=(190, 140, 40), rough=.45, rust=.16, wear=.45, wearcol=(110, 98, 84), grime=.55, drip=.3, dust=.2)
add('green', col=(54, 92, 70), rough=.42, rust=.2, wear=.45, wearcol=(110, 98, 84), grime=.5, drip=.3, dust=.25)
add('black', col=(26, 27, 28), rough=.5, grime=.35, drip=.05, dust=.2, ao=.4)
add('blackplastic', col=(30, 31, 32), rough=.46, grime=.35, drip=0, dust=.12, wear=.25, wearcol=(70, 70, 68), fine=.001)
add('rubber', col=(25, 25, 25), rough=.8, grime=.3, drip=0, dust=.3, fine=.003)
# ---- wood
add('wood', col=(132, 106, 78), pmix=.95, photo=WOODR, tile=3.0, rough=.72, bump=.014, grime=.5, drip=.15, wear=.25, wearcol=(156, 132, 102), dust=.15, big=.2)
add('woodgrey', col=(122, 112, 98), pmix=1, photo=WOOD, tile=3.4, rough=.8, bump=.018, grime=.55, drip=.2, wear=.2, wearcol=(150, 140, 122), dust=.2, big=.2)
add('wooddark', col=(74, 52, 36), pmix=.9, photo=WOODR, tile=3.0, rough=.6, bump=.010, grime=.5, drip=.15, wear=.4, wearcol=(128, 98, 68), dust=.2, big=.2)
add('ply', col=(158, 128, 90), pmix=.7, photo='plywood', tile=4, rough=.7, bump=.004, grime=.45, drip=.2, wear=.3, wearcol=(178, 150, 112), dust=.15, big=.12)
add('char', col=(30, 27, 25), pmix=1.1, photo=WOODR, tile=1.8, rough=.86, bump=.05, big=.35, bigf=1.2, speck=.12, grime=.4, grimecol=(12, 11, 10), drip=0, wear=.5, wearcol=(86, 80, 74), weard=.07, dust=.35, dustcol=(104, 98, 92))
# ---- stone
add('concrete', col=(150, 146, 138), photo='concrete_wall_008', pmix=.8, tile=5, by='p', rough=.82, bump=.012, wear=.4, wearcol=(178, 172, 160), weard=.07, grime=.5, drip=.3, dust=.2)
add('cantera', col=(178, 142, 118), photo='sandstone_cracks', pmix=.55, tile=6, by='p', rough=.86, bump=.02, big=.2, speck=.1, wear=.5, wearcol=(204, 176, 152), weard=.08, grime=.75, grimecol=(62, 54, 44), drip=.5, foot=.5, dust=.25, fine=.003)
add('clay', col=(160, 88, 58), photo='concrete_wall_008', pmix=.5, tile=4, by='p', rough=.85, bump=.006, big=.2, grime=.5, drip=.3, dust=.3, wear=.4, wearcol=(196, 142, 110))
# ---- cloth
add('cloth', col=(150, 146, 136), rough=.92, photo='cotton_jersey', pmix=.4, tile=1.2, bump=.004, grime=.5, drip=.1, dust=.15, big=.16)
