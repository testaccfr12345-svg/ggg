"""draw.py: small drawings that are laid on things: paper, keys, cracks, stencils. Never a readable name: words are rows of strokes."""
import math, random
import numpy as np
from PIL import Image, ImageDraw, ImageFilter

F = np.float32


class Can:
    """drawing board: colour + alpha + height. All sizes in pixels of the finished drawing"""
    def __init__(s, w, h, bg=(0, 0, 0, 0), ss=3, seed=1):
        s.w, s.h, s.k = w, h, ss; s.im = Image.new('RGBA', (w * ss, h * ss), bg); s.hi = Image.new('L', (w * ss, h * ss), 0); s.d = ImageDraw.Draw(s.im); s.g = ImageDraw.Draw(s.hi); s.r = random.Random(seed)
    def _q(s, p): return [tuple(c * s.k for c in q) for q in p]
    def rect(s, x, y, w, h, col, z=None, r=0):
        b = [x * s.k, y * s.k, (x + w) * s.k, (y + h) * s.k]
        if col is not None: s.d.rounded_rectangle(b, r * s.k, fill=tuple(col))
        if z is not None: s.g.rounded_rectangle(b, r * s.k, fill=int(z * 255))
    def oval(s, x, y, rx, ry, col, z=None):
        b = [(x - rx) * s.k, (y - ry) * s.k, (x + rx) * s.k, (y + ry) * s.k]
        if col is not None: s.d.ellipse(b, fill=tuple(col))
        if z is not None: s.g.ellipse(b, fill=int(z * 255))
    def ring(s, x, y, r, t, col): s.d.ellipse([(x - r) * s.k, (y - r) * s.k, (x + r) * s.k, (y + r) * s.k], outline=tuple(col), width=max(1, int(t * s.k)))
    def poly(s, p, col, z=None):
        if col is not None: s.d.polygon(s._q(p), fill=tuple(col))
        if z is not None: s.g.polygon(s._q(p), fill=int(z * 255))
    def line(s, p, t, col, z=None):
        if col is not None: s.d.line(s._q(p), fill=tuple(col), width=max(1, round(t * s.k)), joint='curve')
        if z is not None: s.g.line(s._q(p), fill=int(z * 255), width=max(1, round(t * s.k)), joint='curve')
    def hand(s, x, y, w, size, col, t=1.0, words=None):
        """a row that looks written by hand"""
        r = s.r; e = x + w
        while x < e:
            n = r.randint(2, 7) if words is None else words; p = []; lx = x
            for i in range(n):
                k = r.random(); up = size * (1.0 if k > .75 else .5) * r.uniform(.8, 1.1); dn = size * (.45 if k < .12 else 0); st = size * r.uniform(.30, .48)
                p += [(lx, y + r.uniform(-.06, .06) * size), (lx + st * .35, y - up), (lx + st * .55, y - up * .25), (lx + st * .75, y + dn)]; lx += st
            if lx > e + size: break
            s.line(p, t, col); x = lx + size * r.uniform(.45, .7)
    def typed(s, x, y, w, size, col, gap=.62):
        """a printed row, too small to read"""
        r = s.r; e = x + w
        while x < e:
            n = r.randint(2, 9)
            for _ in range(n):
                if x > e: break
                k = r.random(); hh = size * (1 if k > .7 else .72); s.rect(x, y - hh, size * .42, hh, None); a = r.randint(0, 3)
                if a == 0: s.line([(x, y), (x, y - hh), (x + size * .38, y - hh * .5)], size * .13, col)
                elif a == 1: s.line([(x + size * .36, y), (x, y - hh * .1), (x + size * .02, y - hh * .9), (x + size * .36, y - hh)], size * .13, col)
                elif a == 2: s.line([(x, y - hh), (x + size * .2, y), (x + size * .38, y - hh)], size * .13, col)
                else: s.line([(x + size * .19, y - hh), (x + size * .19, y)], size * .14, col); s.line([(x, y - hh), (x + size * .38, y - hh)], size * .12, col)
                x += size * gap
            x += size * .55
    def rows(s, x, y, w, n, dy, size, col, hand=False, t=1.0):
        for i in range(n):
            ww = w * (s.r.uniform(.45, .8) if i == n - 1 or s.r.random() < .12 else s.r.uniform(.93, 1))
            s.hand(x, y + i * dy, ww, size, col, t) if hand else s.typed(x, y + i * dy, ww, size, col)
    def rough(s, k=.5, f=.06, seed=5):
        """broken edges and thin places, like old paint or ink"""
        a = np.asarray(s.im, F).copy(); n = noise2(a.shape[0], a.shape[1], max(2, int(f * a.shape[1])), seed); a[..., 3] *= np.clip((n - k * .55) / .12, 0, 1); s.im = Image.fromarray(a.astype(np.uint8), 'RGBA'); s.d = ImageDraw.Draw(s.im); return s
    def soft(s, px): s.im = s.im.filter(ImageFilter.GaussianBlur(px * s.k)); s.d = ImageDraw.Draw(s.im); return s
    def out(s, alpha=None):
        im = s.im
        pm = np.asarray(im, F) / 255; a = pm[..., 3:4]; q = np.concatenate([pm[..., :3] * a, a], 2); H, W = s.h, s.w; k = s.k; q = q.reshape(H, k, W, k, 4).mean((1, 3)); q[..., :3] /= np.maximum(q[..., 3:4], 1e-4); hi = (np.asarray(s.hi, F) / 255).reshape(H, k, W, k).mean((1, 3))
        # colour goes on under clear places, so soft edges keep it
        if q[..., 3].min() < .02:
            from scipy import ndimage as ndi
            ij = ndi.distance_transform_edt(q[..., 3] < .02, return_distances=False, return_indices=True); q[..., :3] = q[..., :3][ij[0], ij[1]]
        return np.dstack([q, hi]).astype(F)


def noise2(h, w, cell, seed=0, oct_=4):
    r = np.random.RandomState(seed); out = np.zeros((h, w), F); a = 1.; t = 0
    for o in range(oct_):
        c = max(1, cell >> o); g = r.rand(h // c + 3, w // c + 3).astype(F); im = Image.fromarray(g, 'F').resize(((w // c + 3) * c, (h // c + 3) * c), Image.BICUBIC); out += a * np.asarray(im)[c:c + h, c:c + w]; t += a; a *= .5
    return np.clip(out / t, 0, 1)


def crack(w, h, at, seed=3, rays=9, reach=1.0, col=(214, 220, 226)):
    """star of cracks in glass from one point (0..1)"""
    c = Can(w, h, seed=seed); r = c.r; x0, y0 = at[0] * w, at[1] * h; ends = []
    for i in range(rays):
        a = 2 * math.pi * (i + r.uniform(-.3, .3)) / rays; L = r.uniform(.25, 1.0) * reach * max(w, h); p = [(x0, y0)]; n = 9
        for k in range(1, n): a += r.uniform(-.16, .16); p.append((p[-1][0] + math.cos(a) * L / n, p[-1][1] + math.sin(a) * L / n))
        c.line(p, r.uniform(.5, 1.1), (*col, r.randint(120, 225))); ends.append(p)
    for q in range(3):
        k = 1 + q * 2
        for a, b in zip(ends, ends[1:] + ends[:1]):
            if r.random() < .72: c.line([a[min(k, 8)], b[min(k, 8)]], .5, (*col, r.randint(80, 170)))
    return c.out()


def paper(w, h, base=(226, 218, 200), seed=1, dirt=.5, fold=(), edge=.6):
    """old paper with stains, soft dark rim and folds"""
    n = noise2(h, w, max(4, w // 3), seed); m = noise2(h, w, 6, seed + 1, 2); yy, xx = np.mgrid[0:h, 0:w]; d = np.minimum(np.minimum(xx, w - 1 - xx), np.minimum(yy, h - 1 - yy)) / max(4., .10 * min(w, h)); rim = np.clip(1 - d, 0, 1) ** 2 * edge
    k = 1 - dirt * .26 * np.clip((n - .45) / .35, 0, 1) - .05 * m - .22 * rim; c = np.array(base, F) / 255 * k[..., None]; c[..., 2] *= 1 - .12 * dirt * np.clip((n - .4) / .4, 0, 1); hi = np.zeros((h, w), F)
    for ax, at in fold: x = (xx / w if ax == 'x' else yy / h) - at; q = np.exp(-(x / .006) ** 2); c *= (1 - .16 * q)[..., None]; hi -= .3 * q
    return np.dstack([np.clip(c, 0, 1), np.ones((h, w), F), np.clip(.5 + hi, 0, 1)]).astype(F)


def over(a, b):
    """drawing b on top of a (same size)"""
    k = b[..., 3:4]; o = a.copy(); o[..., :3] = a[..., :3] * (1 - k) + b[..., :3] * k; o[..., 3:4] = np.maximum(a[..., 3:4], k)
    if a.shape[2] > 4 and b.shape[2] > 4: o[..., 4] = np.maximum(a[..., 4], b[..., 4])
    return o


def place(a, b, x, y):
    """drawing b laid into a with its corner at x, y"""
    h, w = b.shape[:2]; H, W = a.shape[:2]; x0, y0 = max(0, x), max(0, y); x1, y1 = min(W, x + w), min(H, y + h); o = a.copy(); o[y0:y1, x0:x1] = over(a[y0:y1, x0:x1], b[y0 - y:y1 - y, x0 - x:x1 - x]); return o


def turn(a, deg, grow=True):
    q = [np.asarray(Image.fromarray(a[..., i], 'F').rotate(deg, Image.BICUBIC, expand=grow)) for i in range(a.shape[2])]; o = np.stack(q, -1); o[..., :3] = np.clip(o[..., :3], 0, 1); return o
