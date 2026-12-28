"""M3_Scrap.png: four looks of a piece of paper that tumbles in the wind (2 x 2 frames of a particle picture, alpha). python scrap.py OUT_FOLDER"""
import math, random, sys
from PIL import Image, ImageDraw, ImageFilter
R = random.Random(6); S = 1024; im = Image.new('RGBA', (S, S), (206, 202, 192, 0)); H = S // 2
for k, (w, h, bend, light) in enumerate(((.62, .78, .06, 1.0), (.66, .42, .16, .86), (.70, .13, .30, .62), (.58, .60, -.12, .93))):
    f = Image.new('RGBA', (H, H), (206, 202, 192, 0)); d = ImageDraw.Draw(f); cx = cy = H / 2; n = 26; top, bot = [], []
    for i in range(n + 1):
        u = i / n; x = cx + (u - .5) * w * H; b = math.sin(u * math.pi) * bend * H; j = lambda: R.uniform(-2.5, 2.5); top.append((x + j() * .3, cy - h * H / 2 - b + j())); bot.append((x + j() * .3, cy + h * H / 2 - b + j()))
    bot[-1] = (bot[-1][0] - 26, bot[-1][1] - 18); c = tuple(int(v * light) for v in (208, 204, 194)); d.polygon(top + bot[::-1], fill=c + (255,))
    for q in range(9):  # lines of print, nothing to read
        v = (q + 1.2) / 10.5
        for i in range(3, n - 2):
            if R.random() < .16: continue
            a, b = top[i], bot[i]; e, g = top[i + 1], bot[i + 1]; y0, y1 = a[1] + (b[1] - a[1]) * v, e[1] + (g[1] - e[1]) * v; d.line([(a[0], y0), (e[0], y1)], fill=tuple(int(x * .72) for x in c) + (255,), width=max(1, int(9 * h)))
    m = n // 2 + 2; d.line([top[m], bot[m]], fill=tuple(int(x * .8) for x in c) + (255,), width=4); im.paste(f.filter(ImageFilter.GaussianBlur(.8)), (k % 2 * H, k // 2 * H))
im.resize((256, 256), Image.LANCZOS).save(sys.argv[1] + '/M3_Scrap.png')

# M3_Dust.png: a thin flat veil of dust, white with alpha, the colour comes from the emitter
import numpy as np
from scipy import ndimage as nd
r = np.random.default_rng(12); N = 512; y, x = np.mgrid[0:N, 0:N] / N - .5; v = sum(nd.gaussian_filter(r.standard_normal((N, N)), (s * .45, s)) * s for s in (60, 30, 15, 7)); v = (v - v.min()) / np.ptp(v)
a = np.clip((v - .38) * 2.2, 0, 1) * np.clip(1 - (x / .47) ** 2 - (y / .30) ** 2, 0, 1) ** 1.2; a = nd.gaussian_filter(a, 2)
Image.fromarray(np.dstack([np.full((N, N, 3), 255.), a / a.max() * 255]).astype(np.uint8)).resize((256, 256), Image.LANCZOS).save(sys.argv[1] + '/M3_Dust.png')
