"""tiles.py: pictures that repeat, for walls, floors and ceilings (MaterialVariant or SurfaceAppearance): Hs_T_<name>_C _N _R
CC0 photos (Poly Haven) with other colours, or painted here (Talavera, white tiles, wallpaper). Light ones can be tinted with Part.Color"""
import os, sys, json, math, numpy as np
from PIL import Image, ImageFilter
from paths import SRC, TEX, OUT
from painter import noise, smooth, hexc
L_ = lambda a: np.where(a <= .04045, a / 12.92, ((a + .055) / 1.055) ** 2.4); S_ = lambda a: np.where(a <= .0031308, a * 12.92, 1.055 * np.clip(a, 1e-9, None) ** (1 / 2.4) - .055)
def pic(a, k, S=1024, m='RGB'): f = f'{SRC}/{a}/{a}_{k}.jpg'; return np.asarray(Image.open(f).convert(m).resize((S, S), Image.LANCZOS)).astype(np.float32) / 255 if os.path.exists(f) else None
def wrap(h, w, cells, seed, oct=4):
    """clouds that repeat"""
    r = np.random.RandomState(seed); o = np.zeros((h, w), np.float32); amp = 1; tot = 0
    for k in range(oct):
        n = cells * 2 ** k; g = r.rand(n, n).astype(np.float32); y = np.arange(h) / h * n; x = np.arange(w) / w * n; i, j = y.astype(int), x.astype(int); fy, fx = y - i, x - j; fy, fx = (fy * fy * (3 - 2 * fy))[:, None], (fx * fx * (3 - 2 * fx))[None]; a = g[i % n][:, j % n]; b = g[i % n][:, (j + 1) % n]; c = g[(i + 1) % n][:, j % n]; d = g[(i + 1) % n][:, (j + 1) % n]; o += amp * ((a * (1 - fx) + b * fx) * (1 - fy) + (c * (1 - fx) + d * fx) * fy); tot += amp; amp *= .55
    return o / tot
def normal(h, k): dx = (np.roll(h, -1, 1) - np.roll(h, 1, 1)) * k; dy = (np.roll(h, 1, 0) - np.roll(h, -1, 0)) * k; n = np.stack([-dx, -dy, np.ones_like(h)], -1); return n / np.linalg.norm(n, axis=-1, keepdims=True) * .5 + .5
SURF = {}
def save(name, c, n, r, studs, base, use, S=None):
    f = lambda a: Image.fromarray((np.clip(a, 0, 1) * 255 + .5).astype(np.uint8)); S = S or c.shape[0]; q = f'{TEX}/Hs_T_{name}_'; f(c).resize((S, S), Image.LANCZOS).save(q + 'C.jpg', quality=92, subsampling=0); f(n).resize((S, S), Image.LANCZOS).save(q + 'N.jpg', quality=92, subsampling=0); f(r).resize((S // 2, S // 2), Image.LANCZOS).save(q + 'R.png', optimize=True); SURF['Hs_T_' + name] = {'C': f'tex/Hs_T_{name}_C.jpg', 'N': f'tex/Hs_T_{name}_N.jpg', 'R': f'tex/Hs_T_{name}_R.png', 'studs': studs, 'base': base, 'use': use}; print(name, S, studs, flush=True)
def photo(name, a, mean, studs, base, use, gain=1.0, chroma=.6, nk=6, rough=.7, rk=.6, stain=0, seed=1, stcol=(96, 78, 56), S=1024):
    d = pic(a, 'diff'); l = L_(d); m = l.reshape(-1, 3).mean(0); g = float(m @ np.array([.2126, .7152, .0722])); lum = (l @ np.array([.2126, .7152, .0722], np.float32))[..., None] / g; q = np.maximum(lum * (1 - chroma) + l / m * chroma, 1e-4) ** gain; c = np.array([L_(np.float32(v / 255)) for v in mean]) * q
    if stain: w = (smooth(wrap(1024, 1024, 3, seed, 5), .52, .78) * stain)[..., None]; c = c * (1 - w) + c * L_(np.float32(np.array(stcol) / 255)) / .35 * w
    h = pic(a, 'disp', m='L'); h = h if h is not None else lum[..., 0] * .3; r = pic(a, 'rough', m='L'); r = rough + ((r - r.mean()) * rk if r is not None else 0) + (wrap(1024, 1024, 5, seed + 4) - .5) * .12; save(name, S_(c), normal(h, nk), np.clip(r, .08, .97), studs, base, use, S)
# ------------------------------------------------------------------------------------------------ painted tiles
def talavera(nx, ny, S=64, seed=0, plan=None):
    """hand painted tiles: cobalt, ochre, green on milky glaze. No two are the same, corners are chipped down to the clay. gives colour, height, gloss"""
    H, W = ny * S, nx * S; C = np.zeros((H, W, 3), np.float32); Hh = np.zeros((H, W), np.float32); R = np.zeros((H, W), np.float32) + .8; r = np.random.RandomState(seed); cob, och, gre, clay = (L_(hexc(c) / 255) for c in ('26407c', 'b9802f', '4b6f56', '9a5f42')); y, x = (np.mgrid[0:S, 0:S].astype(np.float32) + .5) / S * 2 - 1
    for j in range(ny):
        for i in range(nx):
            w = noise(S, S, 2, r.randint(1e6), 2) - .5; w2 = noise(S, S, 2, r.randint(1e6), 2) - .5; u = x + w * .10; v = y + w2 * .10; a = np.arctan2(v, u); d = np.hypot(u, v); e = np.maximum(np.abs(x), np.abs(y)); q = L_(hexc('d9d2bf') / 255) * (1 + r.normal(0, .05)) * (1 + (noise(S, S, 3, r.randint(1e6), 3) - .5)[..., None] * .16); c = q.copy(); k = plan(i, j) if plan else (i + j) % 2
            def put(m, col, t=.05): m = np.clip(m / t + .5, 0, 1)[..., None] * (.80 + .3 * noise(S, S, 5, r.randint(1e6), 2)[..., None]).clip(0, 1); return lambda b: b * (1 - m) + col * m
            if k == 0: # flower of eight
                p = .52 + .20 * np.cos(8 * a); c = put(p - d, cob)(c); c = put(.62 * p - d, q * .98)(c); c = put(.20 - d, och)(c)
                for sx in (-1, 1):
                    for sy in (-1, 1): z = np.hypot(u - sx, v - sy); c = put(.42 - z, cob)(c); c = put(.28 - z, och)(c)
            elif k == 1: # lattice with leaves
                z = np.abs(np.abs(u) + np.abs(v) - .86); c = put(.07 - z, cob)(c); c = put(.34 - np.abs(np.abs(u) - np.abs(v)) * 1.4 - np.abs(d - .5) * 1.1, gre)(c); c = put(.14 - d, cob)(c)
                for sx in (-1, 1):
                    for sy in (-1, 1): z = np.hypot(u - sx, v - sy); c = put(.30 - z, cob)(c)
            elif k == 2: c = put(1 - 0 * d, cob)(c) * (.9 + .2 * noise(S, S, 3, r.randint(1e6), 3)[..., None])       # plain blue
            elif k == 3: # border with waves
                c = put(.16 - np.abs(v - .42 * np.sin(u * math.pi)), cob)(c); c = put(.07 - np.abs(np.abs(v) - .86), cob)(c); c = put(.12 - np.hypot(np.abs(u) - .5, v + .4 * np.sign(u)), och)(c)
            chip = smooth(e + (noise(S, S, 5, r.randint(1e6), 3) - .5) * .5 * (r.rand() < .35), 1.03, 1.10)[..., None] if S > 20 else 0; c = c * (1 - chip) + clay * chip; g = smooth(e, .90, .96); gr = L_(np.float32(.42)) * np.ones(3); c = c * (1 - g[..., None]) + gr * g[..., None] * (.7 + .5 * noise(S, S, 6, r.randint(1e6), 2)[..., None]); s = (slice(j * S, j * S + S), slice(i * S, i * S + S)); C[s] = c * (1 - .25 * smooth(e, .80, .95)[..., None]); Hh[s] = (1 - smooth(e, .82, .95)) * (1 + r.normal(0, .06)) + r.normal(0, .05) * x + r.normal(0, .05) * y; R[s] = .16 + .62 * g + .12 * noise(S, S, 4, r.randint(1e6), 3)
    return S_(C).clip(0, 1), Hh, R.clip(.08, .95)
def white_tiles(n=8, S=128, seed=5):
    r = np.random.RandomState(seed); H = n * S; y, x = (np.mgrid[0:S, 0:S].astype(np.float32) + .5) / S * 2 - 1; C = np.zeros((H, H, 3), np.float32); Hh = np.zeros((H, H), np.float32); R = np.zeros((H, H), np.float32); e = np.maximum(np.abs(x), np.abs(y)); dirt = wrap(H, H, 4, 3, 5)
    for j in range(n):
        for i in range(n): c = L_(hexc('cfc9b6') / 255) * (1 + r.normal(0, .07)); g = smooth(e, .945, .975); s = (slice(j * S, j * S + S), slice(i * S, i * S + S)); C[s] = c * (1 - g[..., None]) + L_(np.float32(np.array([92, 82, 66]) / 255)) * g[..., None]; Hh[s] = (1 - smooth(e, .90, .97)) + r.normal(0, .04) * x + r.normal(0, .04) * y; R[s] = .20 + .55 * g
    for _ in range(3): # cracked ones
        i, j = r.randint(n), r.randint(n); a = r.rand() * 3; q = np.abs((x * math.cos(a) + y * math.sin(a)) - .2 + .12 * np.sin(4 * (y * math.cos(a) - x * math.sin(a)))); m = (1 - smooth(q, .0, .03))[..., None]; s = (slice(j * S, j * S + S), slice(i * S, i * S + S)); C[s] = C[s] * (1 - .7 * m)
    C *= (1 - .35 * smooth(dirt, .5, .8))[..., None] * np.array([1, .97, .90]); return S_(C), Hh, np.clip(R + .25 * smooth(dirt, .5, .8), .08, .95)
def wallpaper(S=1024):
    """faded stripes with small twigs, brown where the damp came"""
    y, x = np.mgrid[0:S, 0:S] / S; b = L_(hexc('b9a987') / 255) * np.ones((S, S, 3)); st = .5 + .5 * np.sin(x * 2 * math.pi * 12); b = b * (1 - .16 * smooth(st, .45, .6))[..., None]; ln = np.abs(((x * 12) % 1) - .5); b = b * (1 - .25 * (ln < .035))[..., None]; q = pic('decrepit_wallpaper', 'diff'); l = L_(q).mean(-1); l = l / l.mean()
    for j in range(8):
        for i in range(6):
            cx, cy = (i + (.5 if j % 2 else 0)) / 6 + .0417, (j + .5) / 8; dx = ((x - cx + .5) % 1 - .5) * S / 40; dy = ((y - cy + .5) % 1 - .5) * S / 40
            stem = (np.abs(dx - .25 * np.sin(dy * 1.6)) < .07) & (np.abs(dy) < 1.2); leaf = np.zeros((S, S), bool)
            for k in (-1, -.35, .3, .9): sx = 1 if k in (-1, .3) else -1; u, v = dx - sx * .42 - .25 * math.sin(k * 1.6), dy - k; leaf |= ((u * .8 + v * .6 * sx) / .40) ** 2 + ((v * .8 - u * .6 * sx) / .15) ** 2 < 1
            fl = np.hypot(dx - .05, dy + 1.25) < .36 + .08 * np.cos(5 * np.arctan2(dy + 1.25, dx - .05)); b[stem | leaf] = L_(hexc('8a8462') / 255) * 1.05; b[fl] = L_(hexc('a06a58') / 255); b[np.hypot(dx - .05, dy + 1.25) < .12] = L_(hexc('c9b27a') / 255)
    d = wrap(S, S, 3, 17, 5); w = smooth(d, .50, .74)[..., None]; b = b * (.72 + .28 * l[..., None]) * (1 - .42 * w * np.array([.7, 1, 1.35])); h = pic('decrepit_wallpaper', 'disp', m='L'); h = h if h is not None else l; save('Wallpaper', S_(b), normal(h, 3), np.clip(.78 + (d - .5) * .2, .5, .95), 8, 'Plaster', 'faded wallpaper of old flats and the money house')
if __name__ == '__main__':
    photo('Lime', 'plastered_wall_03', (204, 194, 172), 13, 'Plaster', 'walls of the mansion and garden walls: lime wash on thick walls. Can be tinted', gain=.55, chroma=.4, nk=10, rough=.86, stain=.25)
    photo('Room', 'painted_plaster_wall', (190, 184, 164), 8, 'Plaster', 'painted plaster of ordinary rooms. Tint it: sea green, ochre, dirty pink', gain=1.1, chroma=.2, nk=8, rough=.78, stain=.5, seed=9)
    photo('Peeled', 'damaged_plaster', (150, 134, 114), 9, 'Plaster', 'plaster that falls off the brick: cellar, burnt shop, back yard', gain=.9, chroma=.7, nk=9, rough=.85)
    photo('FloorWood', 'old_wooden_floor_02', (78, 56, 38), 7, 'WoodPlanks', 'worn boards for ordinary rooms and upper floors', gain=.85, chroma=.5, nk=7, rough=.52, stain=.35, seed=12, stcol=(60, 52, 44))
    photo('FloorClay', 'tiled_floor_001', (136, 86, 60), 6, 'Slate', 'clay tiles: mansion, patio, balcony', gain=.95, chroma=.55, nk=8, rough=.50, stain=.35, seed=21)
    photo('FloorCheck', 'floor_tiles_06', (128, 118, 104), 10, 'Marble', 'checkered marble for the hall of the mansion', gain=1.25, chroma=.35, nk=5, rough=.22, rk=.5, stain=.2, seed=31)
    photo('Ceiling', 'raw_plank_wall', (86, 60, 40), 6.4, 'WoodPlanks', 'boards between ceiling beams', gain=.9, chroma=.35, nk=8, rough=.72, stain=.4, seed=41)
    c, h, r = talavera(8, 8, 128, 3, lambda i, j: [0, 1][(i + j) % 2]); save('Talavera', c, normal(h, 5), r, 4.4, 'Marble', 'painted tiles: kitchen band, bath, fountain, stair risers', 1024)
    c, h, r = white_tiles(); save('TileWhite', c, normal(h, 5), r, 4, 'Marble', 'old white tiles: kitchen and bath of ordinary houses', 1024); wallpaper()
    import kit; d = kit.book(); d['surfaces'] = SURF; kit.save_book(d)
    if len(sys.argv) > 1:
        s = 300; I = Image.new('RGB', (5 * s, 2 * s))
        for k, n in enumerate(SURF): I.paste(Image.open(OUT + '/' + SURF[n]['C']).resize((s, s), Image.LANCZOS), ((k % 5) * s, k // 5 * s))
        I.save(sys.argv[1], quality=88)
