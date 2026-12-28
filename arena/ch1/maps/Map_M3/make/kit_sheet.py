"""The sheet of the roof kit (M3_Kit C N R, 1024): 12 squares of 256 and 16 of 128, each one material of the roofs, and the dirt that lies over walls and floors (M3_Grime, with alpha).
python kit_sheet.py SRC OUT [kit|grime]. SRC = 1K pictures of Poly Haven (CC0, see CREDITS.md). The names and places stand in CELLS, kit.py reads them from here."""
import sys, zlib
import numpy as np

CELLS = {n: (i % 4 * 256, i // 4 * 256, 256) for i, n in enumerate('wood green blue tin rust galv stone concrete tile brick ribbed lime'.split())}
CELLS.update({n: (i % 8 * 128, 768 + i // 8 * 128, 128) for i, n in enumerate('iron cable glass solar bronze burlap card clay hole red denim leaf enamel wicker tarp feather'.split())})
GRIME = dict(streakA=(0, 0, 256, 384), streakB=(256, 0, 256, 384), streakC=(512, 0, 128, 384), streakD=(640, 0, 128, 384), foot=(0, 384, 1024, 128), brickA=(0, 512, 320, 256), brickB=(320, 512, 256, 256), brickC=(576, 512, 192, 256),
             spotA=(768, 0, 256, 256), spotB=(768, 256, 256, 128), crackA=(768, 512, 256, 256), patch=(0, 768, 256, 256), drain=(256, 768, 256, 256), dust=(512, 768, 256, 256), step=(768, 768, 256, 256))

if __name__ == '__main__':
    from PIL import Image
    from scipy import ndimage as nd
    SRC, OUT, WHAT = sys.argv[1], sys.argv[2], (sys.argv[3:] or ['both'])[0]
    lin = lambda c: np.where(c <= .04045, c / 12.92, ((c + .055) / 1.055) ** 2.4)
    srgb = lambda c: np.where(c <= .0031308, c * 12.92, 1.055 * np.clip(c, 0, None) ** (1 / 2.4) - .055)
    W = np.array([.2126, .7152, .0722]); R = np.random.default_rng(23)
    step = lambda a, lo, hi: (lambda t: t * t * (3 - 2 * t))(np.clip((a - lo) / (hi - lo), 0, 1))
    def noise(name, h, w, size, oct=5, sx=1., sy=1.):
        r = np.random.default_rng(zlib.crc32(name.encode())); v = np.zeros((h, w))
        for k in range(oct):
            q = nd.gaussian_filter(r.standard_normal((h, w)), (size / 2 ** k * sy / 3, size / 2 ** k * sx / 3), mode='wrap'); v += q / (q.std() + 1e-6) * .62 ** k
        return (v - v.mean()) / v.std()
    def rd(f, k, crop, s):
        im = Image.open(f'{SRC}/{f}_{k}.jpg').convert('RGB' if k in 'CN' else 'L'); n = im.size[0]; c = int(n * crop); im = im.crop((0, 0, c, c)).resize((s, s), Image.LANCZOS); return np.asarray(im).astype(float) / 255
    def bump(h, k):
        dx = (np.roll(h, -1, 1) - np.roll(h, 1, 1)) * k / 2; dy = (np.roll(h, 1, 0) - np.roll(h, -1, 0)) * k / 2; n = np.stack([-dx, -dy, np.ones_like(h)], -1); return n / np.linalg.norm(n, axis=-1, keepdims=True) * .5 + .5
    if WHAT != 'grime':
        C, N, Q = np.zeros((1024, 1024, 3)), np.zeros((1024, 1024, 3)) + (.5, .5, 1), np.zeros((1024, 1024)) + .8
        def put(cell, c, n, r):
            x, y, s = CELLS[cell]; C[y:y + s, x:x + s], N[y:y + s, x:x + s], Q[y:y + s, x:x + s] = np.clip(c, .06, .84), n, np.clip(r, .15, 1)
        def photo(cell, f, mean, sat=.35, contrast=.75, crop=.6, turn=0, rough=0., n=1.):
            s = CELLS[cell][2]; L = lin(rd(f, 'C', crop, s)); g = (L @ W)[..., None]; c = g + (L - g) * sat; c = lin(np.array(mean) / 255.) * np.maximum(c / c.reshape(-1, 3).mean(0), 1e-3) ** contrast
            nn = rd(f, 'N', crop, s); rr = rd(f, 'R', crop, s) + rough
            if turn: c, nn, rr = np.rot90(c), np.rot90(nn), np.rot90(rr); nn = np.stack([1 - nn[..., 1], nn[..., 0], nn[..., 2]], -1)
            v = noise(cell, s, s, s * .5)[..., None]; put(cell, srgb(c * (1 + .07 * v)), (nn - (.5, .5, .5)) * (n, n, 1) + .5, rr)
        def paint(cell, mean, h=None, k=2., rough=.7, spots=.1, dirt=.0, two=(96, 90, 82)):
            s = CELLS[cell][2]; h = np.zeros((s, s)) if h is None else h; v, f = noise(cell, s, s, s * .4), noise(cell + 'f', s, s, 5, 3); d = step(noise(cell + 'd', s, s, s * .3, 6), .3, 1.5) * dirt
            c = lin(np.array(mean) / 255.) * (1 + spots * v + spots * .6 * f + .5 * (h - h.mean()))[..., None]; c = c * (1 - d[..., None]) + lin(np.array(two) / 255.) * d[..., None]; put(cell, srgb(c), bump(h + .03 * f, k), rough + .06 * f + .15 * d)
        photo('wood', 'old_planks_02', (150, 137, 118), .7); photo('green', 'green_rough_planks', (112, 138, 122), .6, .7); photo('blue', 'blue_painted_planks', (126, 146, 158), .7, .7)
        photo('tin', 'corrugated_iron_02', (158, 162, 162), .4, .8, .5); photo('rust', 'rusty_metal_02', (146, 118, 100), .45, .7, .7, 0, .1); photo('galv', 'rusty_metal_02', (156, 161, 162), .10, .35, .4, 0, -.1, .5)
        photo('stone', 'white_stucco', (188, 182, 170), .4, .9, .8); photo('concrete', 'dirty_concrete', (158, 155, 149), .4, .9, .7); photo('tile', 'roof_09', (158, 120, 102), .6, .8, .75); photo('lime', 'painted_plaster_wall', (206, 202, 192), .5, .9, .8)
        b = np.asarray(Image.open(sys.argv[4] if len(sys.argv) > 4 else SRC + '/../M3_BrickHollow_C.jpg').convert('RGB').crop((0, 0, 512, 512)).resize((256, 256), Image.LANCZOS)) / 255.; bn = np.asarray(Image.open(SRC + '/../M3_BrickHollow_N.jpg').convert('RGB').crop((0, 0, 512, 512)).resize((256, 256), Image.LANCZOS)) / 255.; put('brick', b, bn, np.full((256, 256), .92))
        y = np.arange(256)[:, None] * np.ones((1, 256)); paint('ribbed', (62, 65, 68), .5 + .5 * np.sin(y / 256 * 2 * np.pi * 8), 5, .5, .1, .45, (142, 134, 122))
        paint('iron', (74, 78, 80), None, 2, .6, .16, .4, (112, 88, 74)); paint('cable', (40, 41, 44), None, 1, .8, .1, .2); paint('glass', (62, 76, 86), None, .4, .18, .12, .3, (130, 130, 124)); paint('hole', (24, 25, 28), None, 1, .95, .1)
        x = np.arange(128)[None, :] * np.ones((128, 1)); tubes = np.abs(np.sin(x / 128 * np.pi * 8)); paint('solar', (44, 48, 62), tubes, 6, .22, .05); paint('bronze', (128, 112, 78), None, 2, .42, .16, .5, (92, 116, 104))
        yy = np.arange(128)[:, None] * np.ones((1, 128)); weave = .5 + .25 * np.sin(x * 1.57) + .25 * np.sin(yy * 1.57); paint('burlap', (166, 150, 122), weave, 2, .95, .1, .3); paint('card', (158, 134, 104), .5 + .3 * np.sin(yy * .8), .8, .9, .06, .2); paint('clay', (160, 112, 90), None, 1.5, .85, .1, .4, (190, 182, 170))
        paint('red', (168, 40, 36), weave, 1, .95, .06); paint('denim', (104, 122, 142), weave, 1, .95, .08, .15, (150, 160, 170)); paint('leaf', (92, 116, 72), None, 3, .8, .3); paint('enamel', (204, 198, 182), None, 1.5, .4, .06, .5, (134, 104, 84)); wk = np.abs(np.sin(x * .39)) * .5 + np.abs(np.sin(yy * .39 + (x // 8 % 2) * 1.57)) * .5; paint('wicker', (170, 142, 104), wk, 4, .85, .08); paint('tarp', (120, 134, 142), None, 3, .6, .1, .3); paint('feather', (140, 144, 152), None, 1, .9, .16)
        Image.fromarray((C * 255 + .5).astype(np.uint8)).save(f'{OUT}/M3_Kit_C.jpg', quality=93, subsampling=0); Image.fromarray((np.clip(N, 0, 1) * 255 + .5).astype(np.uint8)).save(f'{OUT}/M3_Kit_N.jpg', quality=93, subsampling=0); Image.fromarray((Q * 255 + .5).astype(np.uint8)).resize((512, 512), Image.BOX).save(f'{OUT}/M3_Kit_R.png')
    if WHAT != 'kit':
        G = np.zeros((1024, 1024, 4)); G[..., :3] = (96, 88, 78)
        brick = np.asarray(Image.open(SRC + '/../M3_BrickHollow_C.jpg').convert('RGB')).astype(float)
        def cell(n): x, y, w, h = GRIME[n]; return (slice(y, y + h), slice(x, x + w)), w, h
        def edge(w, h, m): xx, yy = np.meshgrid(np.arange(w), np.arange(h)); return step(np.minimum.reduce([xx, w - 1 - xx, yy, h - 1 - yy]), 2, m)
        for n, col, k in (('streakA', (92, 84, 74), .62), ('streakB', (80, 78, 74), .55), ('streakC', (104, 82, 66), .7), ('streakD', (84, 80, 74), .7)):  # water that ran down below a sill, a pipe, an edge
            at, w, h = cell(n); xx, yy = np.meshgrid(np.arange(w) / w, np.arange(h) / h); v = noise(n, h, w, 40, 5, .18, 5); long = .35 + .5 * step(noise(n + 'l', 1, w, 26, 4).repeat(h, 0), -1, 1.4)
            a = step(v, -.4, 1.5) * step(yy, 0, .02) * (1 - step(yy, long * .4, long + .12)) * step(np.minimum(xx, 1 - xx), .0, .16); G[at][..., 3] = a * k * 255; G[at][..., :3] = col
        at, w, h = cell('foot'); yy = np.arange(h)[:, None] / h; a = step(yy + .22 * noise('foot', h, w, 60, 6, 1.4), .25, 1.05); G[at][..., 3] = a * .62 * 255 * step(np.minimum(np.arange(w), w - 1 - np.arange(w))[None] * 1., -1, 3); G[at][..., :3] = (98, 88, 76)
        for n in ('brickA', 'brickB', 'brickC'):  # the plaster fell off, hollow brick looks out, a light broken edge around it
            at, w, h = cell(n); xx, yy = np.meshgrid(np.linspace(-1, 1, w), np.linspace(-1, 1, h)); r = np.sqrt(xx ** 2 + yy ** 2) + .16 * noise(n, h, w, 70, 6); inn, rim = 1 - step(r, .66, .69), 1 - step(r, .74, .78); b = brick[:h, :w] if n == 'brickA' else brick[256:256 + h, 100:100 + w]
            sh = np.roll(inn, (5, -4), (0, 1)); sh = inn * (1 - .45 * (1 - sh)); c = b * sh[..., None] * inn[..., None] + np.array((196, 190, 178)) * (.86 + .06 * noise(n + 'c', h, w, 8)[..., None]) * (1 - inn[..., None]); G[at][..., :3] = np.clip(c, 0, 255); G[at][..., 3] = rim * 255
        for n, col, k in (('spotA', (70, 68, 66), .6), ('spotB', (112, 92, 78), .6), ('drain', (66, 64, 62), .7), ('dust', (190, 178, 158), .75), ('step', (58, 57, 56), .5)):
            at, w, h = cell(n); xx, yy = np.meshgrid(np.linspace(-1, 1, w), np.linspace(-1, 1, h)); r = np.sqrt(xx ** 2 + yy ** 2); a = (1 - step(r + .22 * noise(n, h, w, 60, 6), .25, 1.)) * step(1 - r, 0, .2) * (.75 + .25 * step(noise(n + 'q', h, w, 14, 4), -1, 1)); G[at][..., 3] = a * k * 255; G[at][..., :3] = col
        at, w, h = cell('crackA'); a = np.zeros((h, w))
        for q in range(5):
            x, y, d = w * .5, 6., R.uniform(-.5, .5)
            while 4 < x < w - 4 and y < h * R.uniform(.7, 1.0) - 6: a[int(y), int(x)] = 1; d += R.normal(0, .28); d *= .96; x += np.sin(d) * .9; y += abs(np.cos(d)) * .9
        a = np.clip(nd.gaussian_filter(a, .75) * 2.6, 0, 1); G[at][..., 3] = a * 200; G[at][..., :3] = (60, 56, 52)
        at, w, h = cell('patch'); xx, yy = np.meshgrid(np.linspace(-1, 1, w), np.linspace(-1, 1, h)); m = np.maximum(np.abs(xx), np.abs(yy)) + .05 * noise('patch', h, w, 40, 6); a = 1 - step(m, .8, .84); lip = step(m, .68, .8) * a; c = np.array((112, 113, 113)) * (1 + .06 * noise('patchc', h, w, 6)[..., None]) * (1 - .3 * lip[..., None]); G[at][..., :3] = np.clip(c, 0, 255); G[at][..., 3] = a * 235  # felt that was laid over a leak
        Image.fromarray(np.clip(G, 0, 255).astype(np.uint8), 'RGBA').save(f'{OUT}/M3_Grime_C.png', optimize=True)
