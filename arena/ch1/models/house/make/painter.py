"""own pictures: woven rugs, a cow hide, landscapes in oil. Nothing copied, all made here. seeds are fixed: the same picture every time"""
import numpy as np, math
from PIL import Image, ImageDraw, ImageFilter
def noise(h, w, cells, seed, oct=4, stretch=(1, 1)):
    r = np.random.RandomState(seed); o = np.zeros((h, w), np.float32); amp = 1; tot = 0
    for k in range(oct):
        a, b = max(2, int(cells * stretch[1] * 2 ** k)), max(2, int(cells * stretch[0] * 2 ** k)); g = Image.fromarray((r.rand(a, b) * 255).astype(np.uint8)).resize((w, h), Image.BICUBIC); o += np.asarray(g).astype(np.float32) / 255 * amp; tot += amp; amp *= .5
    return o / tot
hexc = lambda s: np.array([int(s[i:i + 2], 16) for i in (0, 2, 4)], np.float32)
def smooth(x, a, b): t = np.clip((x - a) / (b - a), 0, 1); return t * t * (3 - 2 * t)
# ------------------------------------------------------------------------------------------------ rugs
def weave(img, seed, amp=.10, fade=.18):
    """threads along x, wool that took the colour unevenly, years of feet in the middle"""
    h, w = img.shape[:2]; r = np.random.RandomState(seed); t = noise(h, w, 6, seed, 3, (1, 14)) - .5; rows = r.rand(h, 1) - .5; abr = np.repeat(r.rand(h // 7 + 1, 1) - .5, 7, 0)[:h]; k = 1 + amp * (t * 1.6 + rows * .8 + abr * .7); y, x = np.mgrid[0:h, 0:w] / np.array([h, w]).reshape(2, 1, 1); walk = np.exp(-(((x - .5) / .30) ** 2 + ((y - .52) / .32) ** 2)) * (.6 + .8 * noise(h, w, 5, seed + 3)); o = img * k[..., None]; o = o * .80 + o.mean(-1, keepdims=True) * .14 + np.array([9, 7, 4], np.float32); g = np.array([138, 122, 100], np.float32)     # sun and dust take the colour out
    f = np.clip(fade * walk, 0, .7)[..., None]; o = o * (1 - f) + g * f; o *= (1 - .22 * smooth(noise(h, w, 4, seed + 9), .55, .8))[..., None]; return np.clip(o, 0, 255)
def sarape(w=600, h=384):
    """bands of wool with a stepped diamond in the middle: night blue, salt white, rust, ochre"""
    cx, cy = 100, 64; C = [hexc(c) for c in ('2b3547', 'cdc4ae', '7c3d2a', 'a8793f', '1f1d20', '57606a')]; I = np.zeros((cy, cx, 3), np.float32); pal = [(0, 6, 4), (6, 8, 1), (8, 13, 0), (13, 14, 3), (14, 17, 2), (17, 18, 1), (18, 26, 0), (26, 27, 1), (27, 29, 5), (29, 30, 1), (30, 50, 0)]
    for x in range(cx):
        q = min(x, cx - 1 - x)
        for a, b, c in pal:
            if a <= q < b: I[:, x] = C[c]
        for y in range(cy): # zigzag in the wide bands, diamond with steps
            if 8 <= q < 13 and (y // 2 + q) % 6 < 2: I[y, x] = C[1]
            if 18 <= q < 26 and abs((y % 16) - 8) // 1 + abs(q - 22) * 2 in (6, 7): I[y, x] = C[3]
            d = abs(x - 49.5) + abs(y - 31.5) * .74
            if q >= 30 and d < 21: k = int(d // 1.5); I[y, x] = C[[3, 2, 2, 1, 0, 5, 1, 2, 2, 3, 4, 0, 1, 4, 0][min(k, 14)]]
    return weave(np.asarray(Image.fromarray(I.astype(np.uint8)).resize((w, h), Image.NEAREST)).astype(np.float32), 5)
def runner(w=760, h=170):
    C = [hexc(c) for c in ('6d3a2b', 'c8bda4', '2c3340', '94703f', '3a2a24')]; cx, cy = 190, 42; I = np.zeros((cy, cx, 3), np.float32) + C[0]
    for x in range(cx):
        q = min(x, cx - 1 - x)
        for y in range(cy):
            e = min(y, cy - 1 - y)
            if e < 3: I[y, x] = C[4]
            elif e < 4: I[y, x] = C[1]
            elif e < 7: I[y, x] = C[2] if (x // 2) % 3 else C[3]
            elif e < 8: I[y, x] = C[1]
            else:
                d = abs((x % 38) - 19) + abs(y - 20.5) * 1.35
                if d < 17: I[y, x] = C[[1, 2, 2, 3, 0, 1, 2, 4, 4][int(d // 2)]]
            if q < 4: I[y, x] = C[4]
            elif q < 6: I[y, x] = C[1]
    return weave(np.asarray(Image.fromarray(I.astype(np.uint8)).resize((w, h), Image.NEAREST)).astype(np.float32), 11, fade=.3)
def household(w=420, h=280):
    """machine woven carpet out of a catalogue, thirty years old"""
    y, x = np.mgrid[0:h, 0:w].astype(np.float32); C = [hexc(c) for c in ('5b3631', '8a6f52', '37393b', 'b3a282', '46302b')]; I = np.zeros((h, w, 3), np.float32) + C[0]; e = np.minimum(np.minimum(x, w - 1 - x), np.minimum(y, h - 1 - y)); I[e < 10] = C[4]; I[(e >= 10) & (e < 14)] = C[3]; m = (e >= 14) & (e < 40); I[m] = C[2]; f = np.sin(x / 7.0) * np.sin(y / 7.0); I[m & (f > .35)] = C[1]; I[m & (f < -.55)] = C[0] * 1.2; I[(e >= 40) & (e < 43)] = C[3]
    u, v = (x - w / 2) / (w * .5), (y - h / 2) / (h * .5); a = np.arctan2(v, u); r = np.hypot(u, v); q = r * (1 + .10 * np.cos(8 * a)); inn = e >= 43; I[inn & (q < .44)] = C[2]; I[inn & (q < .40)] = C[1]; I[inn & (q < .36)] = C[0] * .8; I[inn & (q < .22) & (np.cos(8 * a) > 0)] = C[3]; I[inn & (q < .09)] = C[2]; s = np.sin(x / 11 + np.sin(y / 17) * 2) * np.sin(y / 11 + np.sin(x / 19) * 2); I[inn & (q > .5) & (s > .62)] = C[1]; I[inn & (q > .5) & (s < -.7)] = C[2]
    I = np.asarray(Image.fromarray(I.astype(np.uint8)).filter(ImageFilter.GaussianBlur(.8))).astype(np.float32); return weave(I, 21, .07, .55)
def coir(w=180, h=108):
    r = np.random.RandomState(4); n = np.asarray(Image.fromarray((r.rand(h, w) * 255).astype(np.uint8)).filter(ImageFilter.GaussianBlur(.6))).astype(np.float32) / 255; I = hexc('6f5538')[None, None] * (.45 + 1.1 * n[..., None]); y, x = np.mgrid[0:h, 0:w]; e = np.minimum(np.minimum(x, w - 1 - x), np.minimum(y, h - 1 - y)); I[(e > 9) & (e < 13)] *= .45; I *= (1 - .35 * np.exp(-(((x / w - .5) / .3) ** 2 + ((y / h - .5) / .3) ** 2)))[..., None]; return np.clip(I, 0, 255)
def hide(w=440, h=400):
    """cow hide: cream with brown patches, darker along the spine, hair that runs outwards"""
    n = noise(h, w, 3.2, 33, 5); y, x = np.mgrid[0:h, 0:w] / np.array([h, w]).reshape(2, 1, 1); u = x - .5; q = n + .32 * np.exp(-(u / .16) ** 2) * (.7 + .6 * noise(h, w, 4, 8)) - .15 * np.exp(-(((y - .5) / .10) ** 2)); m = smooth(q, .555, .585)[..., None]; a, b = hexc('cbbd9f'), hexc('4c2f1e'); sp = noise(h, w, 34, 3, 2)[..., None]; I = a * (1 - m) + b * (.8 + .5 * noise(h, w, 9, 12))[..., None] * m; I = np.where((sp > .70) & (m < .5), b * 1.15, I); r = np.random.RandomState(2); hair = np.asarray(Image.fromarray((r.rand(h, w) * 255).astype(np.uint8)).filter(ImageFilter.GaussianBlur(.7))).astype(np.float32) / 255; g = np.apply_along_axis(lambda c: np.convolve(c, np.ones(7) / 7, 'same'), 0, hair); return np.clip(I * (1 + .55 * (g - .5))[..., None], 0, 255)
# ------------------------------------------------------------------------------------------------ oil paintings
def strokes(base, seed, flow=None, sizes=(26, 13, 7, 4), count=(260, 1100, 3200, 5200), detail=None):
    """paints a rough picture again with a brush: big strokes first, small ones where something happens"""
    h, w = base.shape[:2]; r = np.random.RandomState(seed); im = Image.fromarray(np.clip(base, 0, 255).astype(np.uint8)); out = im.filter(ImageFilter.GaussianBlur(9)); L = np.asarray(im.convert('L').filter(ImageFilter.GaussianBlur(2))).astype(np.float32); gy, gx = np.gradient(L); mag = np.hypot(gx, gy); mag = mag / (np.percentile(mag, 97) + 1e-6); D = ImageDraw.Draw(out)
    for s, n in zip(sizes, count):
        src = np.asarray(im.filter(ImageFilter.GaussianBlur(s * .35))).astype(np.float32)
        for _ in range(int(n * w * h / (480 * 320))):
            x, y = r.randint(0, w), r.randint(0, h)
            if s < 10 and r.rand() > .25 + mag[y, x] + (detail[y, x] if detail is not None else 0): continue
            c = src[y, x] * (1 + r.normal(0, .045)) + r.normal(0, 4, 3); a = math.atan2(gx[y, x], -gy[y, x]) if mag[y, x] > .22 else (flow[y, x] if flow is not None else 0) + r.normal(0, .22); l = s * (1.2 + r.rand() * 1.6); dx, dy = math.cos(a) * l / 2, math.sin(a) * l / 2; t = max(1, int(s * (.35 + .3 * r.rand()))); c = tuple(int(v) for v in np.clip(c, 0, 255)); D.line([(x - dx, y - dy), (x + dx * .2, y + dy * .2 + r.normal(0, .6)), (x + dx, y + dy)], fill=c, width=t); D.ellipse([x + dx - t / 2, y + dy - t / 2, x + dx + t / 2, y + dy + t / 2], fill=c)
    a = np.asarray(out.filter(ImageFilter.GaussianBlur(.5))).astype(np.float32); warm = np.array([1.0, .965, .88]); a = a * warm * (.93 + .14 * noise(h, w, 3, seed + 5))[..., None]; return np.clip(a, 0, 255)      # old varnish
def grad(h, w, stops):
    y = np.linspace(0, 1, h); c = np.array([hexc(s[1]) for s in stops]); p = [s[0] for s in stops]; return np.repeat(np.stack([np.interp(y, p, c[:, i]) for i in range(3)], -1)[:, None], w, 1).astype(np.float32)
def ridge(w, y0, amp, seed, rough=5): return y0 + amp * (noise(2, w, rough, seed, 5)[0] - .5) * 2
def below(I, line, col, soft=1.5, shade=0, seed=0):
    h, w = I.shape[:2]; y = np.arange(h)[:, None]; m = smooth(y - line[None], -soft, soft)[..., None]; c = hexc(col) if isinstance(col, str) else col; c = c[None, None] * (1 + shade * (noise(h, w, 7, seed + 77) - .5) * 2)[..., None] if shade else c; return I * (1 - m) + c * m
def clouds(I, seed, y1, col, k=.8, lo=.52, hi=.72, stretch=(1, 2.6)): h, w = I.shape[:2]; n = noise(h, w, 3, seed, 5, (stretch[0], stretch[1])); y = np.linspace(0, 1, h)[:, None]; m = (smooth(n, lo, hi) * smooth(y1 - y, 0, .25) * k)[..., None]; return I * (1 - m) + hexc(col) * m
def tree(D, x, y, s, r, col=(52, 50, 36), trunk=(44, 34, 26)):
    for k in range(3): a = -1.57 + (k - 1) * .42; D.line([(x, y), (x + math.cos(a) * s * .5, y + math.sin(a) * s * .55)], fill=trunk, width=max(1, int(s * .07)))
    for _ in range(26): u, v = r.normal(0, .42) * s, -s * .62 + r.normal(0, .15) * s; q = s * (.10 + .10 * r.rand()); g = .8 + r.rand() * .5; D.ellipse([x + u - q, y + v - q * .7, x + u + q, y + v + q * .7], fill=tuple(int(c * g) for c in col))
def salt_pans(w=480, h=320):
    I = grad(h, w, [(0, '8fa0ab'), (.30, 'd9c3a6'), (.42, 'e6cfae'), (1, 'c9bca6')]); I = clouds(I, 3, .45, 'c08a72', .55); I = below(I, ridge(w, h * .40, 14, 4, 4), '7d8390', 2); I = below(I, ridge(w, h * .44, 7, 8, 6), '66605c', 1.5); I = below(I, np.full(w, h * .465), 'c6b9a4', 1); im = Image.fromarray(I.astype(np.uint8)); D = ImageDraw.Draw(im); r = np.random.RandomState(8); vx, hy = w * .56, h * .465; pal = [(204, 172, 156), (176, 178, 178), (222, 210, 190), (150, 160, 166), (214, 188, 168), (188, 150, 138)]; rows = [.475, .50, .54, .60, .70, .85, 1.08]
    for a, b in zip(rows, rows[1:]):
        n = 6; xs = sorted([-1.5 + 3.0 * i / n + r.rand() * .12 for i in range(n + 1)]); d = lambda u, t: (vx + u * w * .95 * ((t * h - hy) / (h * .55) + .06), t * h)
        for u0, u1 in zip(xs, xs[1:]): D.polygon([d(u0 + .02, a + .003), d(u1 - .02, a + .003), d(u1 - .02, b - .006 - .01 * b), d(u0 + .02, b - .006 - .01 * b)], fill=pal[r.randint(6)])
    for x, y, s in ((70, 190, 1.0), (96, 186, .7), (330, 172, .5), (392, 206, 1.1)): D.polygon([(x - 13 * s, y), (x, y - 11 * s), (x + 13 * s, y)], fill=(232, 226, 212)); D.polygon([(x, y - 11 * s), (x + 13 * s, y), (x + 2 * s, y)], fill=(176, 166, 158))
    return strokes(np.asarray(im).astype(np.float32), 1)
def ranch_road(w=480, h=320):
    I = grad(h, w, [(0, '6f8ea8'), (.35, 'c4cfcb'), (.5, 'e0cfa6'), (1, 'a88a52')]); I = clouds(I, 21, .5, 'e9e4d4', .8, .5, .66); I = below(I, ridge(w, h * .42, 22, 24, 3), '7f93a0', 2); I = below(I, ridge(w, h * .50, 12, 28, 5), '7c8064', 2, .15, 3); I = below(I, ridge(w, h * .56, 8, 29, 5), 'b0985c', 2, .25, 5); im = Image.fromarray(I.astype(np.uint8)); D = ImageDraw.Draw(im); r = np.random.RandomState(4); pts = [(h * .57, 268, 3), (h * .62, 292, 9), (h * .70, 262, 22), (h * .82, 214, 48), (h * 1.02, 190, 96)]
    for (y0, x0, a), (y1, x1, b) in zip(pts, pts[1:]): D.polygon([(x0 - a, y0), (x0 + a, y0), (x1 + b, y1), (x1 - b, y1)], fill=(206, 180, 138)); D.line([(x0, y0), (x1, y1)], fill=(172, 150, 98), width=max(1, int(a * .3)))
    for i in range(9): t = (i / 8) ** 1.7; x, y = 300 + t * 170, h * .575 + t * h * .33; q = 5 + t * 42; D.line([(x, y), (x + q * .04, y - q)], fill=(70, 54, 40), width=max(1, int(1 + t * 4)))
    for x, y, s in ((92, 226, 74), (40, 206, 40), (372, 196, 34), (430, 192, 26), (180, 186, 18)): tree(D, x, y, s, r, (70, 78, 44))
    return strokes(np.asarray(im).astype(np.float32), 2)
def two_horses(w=480, h=320):
    I = grad(h, w, [(0, '4f5c70'), (.32, 'b58f78'), (.46, 'e2b483'), (1, '6c5a3c')]); I = clouds(I, 41, .5, '74605f', .7, .48, .7); I = below(I, ridge(w, h * .47, 13, 44, 4), '4c4a55', 2); I = below(I, ridge(w, h * .55, 5, 45, 5), '6b5c3b', 2, .2, 9); im = Image.fromarray(I.astype(np.uint8)); D = ImageDraw.Draw(im); D.polygon([(0, 244), (150, 226), (330, 230), (480, 252), (480, 282), (260, 292), (0, 276)], fill=(168, 138, 116)); D.polygon([(60, 250), (300, 240), (420, 258), (200, 272)], fill=(212, 172, 132))
    def horse(x, y, s, col, drink):
        P = lambda *p: [(x + a * s, y - b * s) for a, b in p]; D.polygon(P((-30, 40), (-22, 47), (-4, 45), (14, 48), (24, 52), (28, 40), (24, 28), (8, 24), (-14, 24), (-28, 28)), fill=col)
        for a, b, c in ((-26, 30, -28), (-20, 28, -16), (18, 28, 16), (23, 30, 25)): D.line(P((a, b), (c + 1, 14), (c, 0)), fill=col, width=max(2, int(5 * s)))
        D.line(P((-29, 42), (-35, 30), (-34, 14)), fill=tuple(int(c * .7) for c in col), width=max(1, int(4 * s)))
        if drink: D.polygon(P((18, 50), (28, 46), (44, 18), (52, 5), (46, 2), (36, 14), (22, 34)), fill=col)
        else: D.polygon(P((16, 48), (26, 40), (36, 62), (50, 58), (51, 64), (36, 72), (28, 70)), fill=col); D.line(P((16, 50), (30, 71)), fill=tuple(int(c * .6) for c in col), width=max(1, int(4 * s)))
    horse(196, 246, 1.0, (58, 40, 30), True); horse(300, 238, .84, (150, 118, 86), False); r = np.random.RandomState(6); tree(D, 420, 214, 70, r, (50, 54, 38)); tree(D, 36, 206, 44, r, (54, 56, 42)); return strokes(np.asarray(im).astype(np.float32), 3)
def harbour(w=480, h=320):
    I = grad(h, w, [(0, '35424f'), (.34, '7f8a8c'), (.50, 'c0a98a'), (.51, '6e7674'), (1, '2f3b42')]); I = clouds(I, 61, .55, '2e3843', .8, .45, .68, (1, 3)); im = Image.fromarray(I.astype(np.uint8)); D = ImageDraw.Draw(im); hy = int(h * .505); D.polygon([(0, hy), (0, hy - 16), (90, hy - 20), (160, hy - 12), (230, hy - 5), (280, hy)], fill=(70, 74, 78)); D.rectangle([300, hy - 26, 470, hy + 4], fill=(62, 58, 58)); D.polygon([(296, hy - 26), (384, hy - 44), (474, hy - 26)], fill=(78, 66, 60)); r = np.random.RandomState(9)
    for x, k in ((248, 1.0), (272, .8)): D.line([(x, hy + 3), (x, hy - 74 * k)], fill=(48, 46, 48), width=3); D.line([(x, hy - 70 * k), (x + 34 * k, hy - 86 * k)], fill=(48, 46, 48), width=2); D.line([(x, hy - 74 * k), (x + 12 * k, hy)], fill=(48, 46, 48), width=1)
    for y in range(hy + 4, h, 5): # light on the water
        for _ in range(7): x = r.normal(330, 40 + (y - hy) * .6); q = 5 + (y - hy) * .16; D.line([(x - q, y), (x + q, y)], fill=(170 + r.randint(40), 150 + r.randint(30), 120), width=2)
    for x, y, s in ((120, 226, 1.25), (206, 200, .7)): D.polygon([(x - 46 * s, y - 9 * s), (x + 48 * s, y - 13 * s), (x + 34 * s, y + 7 * s), (x - 36 * s, y + 7 * s)], fill=(54, 42, 38)); D.polygon([(x - 46 * s, y - 9 * s), (x + 48 * s, y - 13 * s), (x + 46 * s, y - 9 * s), (x - 44 * s, y - 5 * s)], fill=(176, 160, 134)); D.rectangle([x - 14 * s, y - 28 * s, x + 12 * s, y - 10 * s], fill=(122, 108, 92)); D.line([(x + 18 * s, y - 11 * s), (x + 18 * s, y - 56 * s)], fill=(60, 48, 40), width=2)
    return strokes(np.asarray(im).astype(np.float32), 4)
def storm_hill(w=320, h=480):
    I = grad(h, w, [(0, '1f262c'), (.35, '4a5253'), (.58, 'a39a78'), (.62, '5e6248'), (1, '3b3a26')]); I = clouds(I, 81, .62, '171c22', .9, .42, .66, (1.4, 2)); I = below(I, ridge(w, h * .60, 16, 84, 3), '4b5145', 2); hill = h * .66 - 62 * np.exp(-((np.arange(w) - 190) / 84.0) ** 2); I = below(I, hill, '55532f', 2, .3, 4); im = Image.fromarray(np.clip(I, 0, 255).astype(np.uint8)); D = ImageDraw.Draw(im); y = int(h * .66 - 60); D.rectangle([168, y - 17, 214, y + 3], fill=(178, 168, 142)); D.polygon([(162, y - 17), (191, y - 28), (220, y - 17)], fill=(104, 62, 46)); D.rectangle([176, y - 11, 181, y - 4], fill=(236, 190, 104)); D.rectangle([200, y - 11, 205, y - 4], fill=(60, 52, 44)); r = np.random.RandomState(12)
    for x, q, s in ((236, y + 6, 26), (150, y + 12, 22), (40, h * .74, 58), (276, h * .82, 84)): tree(D, x, q, s, r, (44, 50, 32))
    D.line([(120, h), (150, h * .86), (136, h * .76), (176, h * .64), (186, y + 4)], fill=(150, 136, 98), width=5); return strokes(np.asarray(im).astype(np.float32), 5, sizes=(26, 13, 7, 4))
def fields(w=480, h=320):
    I = grad(h, w, [(0, '7ea0b4'), (.40, 'd5ddd0'), (.5, 'e8dcb4'), (1, '8e8a4a')]); I = clouds(I, 101, .5, 'f0eee2', .85, .5, .64); I = below(I, ridge(w, h * .43, 26, 104, 2), '8898a0', 2); I = below(I, ridge(w, h * .50, 6, 105, 5), '7e8a5c', 2, .2); im = Image.fromarray(I.astype(np.uint8)); D = ImageDraw.Draw(im); vx, hy = 210, h * .52; r = np.random.RandomState(3); pal = [(172, 160, 86), (116, 124, 66), (196, 176, 104), (140, 120, 72)]
    for i in range(-14, 16): D.polygon([(vx + i * 8, hy), (vx + (i + 1) * 8, hy), (vx + (i + 1) * 68, h), (vx + i * 68, h)], fill=pal[i % 4])
    for x, y, s in ((66, 178, 46), (100, 176, 34), (392, 184, 66), (440, 178, 40)): tree(D, x, y, s, r, (66, 80, 46))
    D.rectangle([300, 158, 336, 178], fill=(214, 204, 180)); D.polygon([(295, 158), (318, 144), (341, 158)], fill=(150, 78, 56)); return strokes(np.asarray(im).astype(np.float32), 6)
PAINTINGS = dict(salt_pans=salt_pans, ranch_road=ranch_road, two_horses=two_horses, harbour=harbour, storm_hill=storm_hill, fields=fields)
if __name__ == '__main__':
    import sys; W = [f() for f in PAINTINGS.values()] + [sarape(), runner(), household(), coir(), hide()]; S = Image.new('RGB', (1500, 1610), (60, 60, 60)); x = y = m = 0
    for a in W:
        im = Image.fromarray(a.astype(np.uint8))
        if x + im.width > 1500: x = 0; y += m + 6; m = 0
        S.paste(im, (x, y)); x += im.width + 6; m = max(m, im.height)
    S.save(sys.argv[1]); print(S.size, y + m)
