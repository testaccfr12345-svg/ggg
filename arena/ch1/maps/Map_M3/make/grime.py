"""Dirt of Map_M3 as one picture with alpha (M3_Grime, 1024): runs under edges, dark feet of walls, dirt along the rim of a roof, stains, patches, leaks, cracks, damp. python grime.py OUT
Rows (pixels from above): 0..255 runs from an edge down · 256..383 foot of a wall (dark at the lower side) · 384..511 rim of a roof · 512..767 soft shadow, dried puddle, tar patch, mended place · 768..1023 four leaks, crack, damp place.
The first three run on without a seam in x."""
import sys
import numpy as np
from PIL import Image
from scipy import ndimage as nd
OUT = sys.argv[1]; r = np.random.default_rng(23); S = 1024
unit = lambda a: (a - a.mean()) / (a.std() + 1e-6)
step = lambda a, lo, hi: (lambda t: t * t * (3 - 2 * t))(np.clip((a - lo) / (hi - lo), 0, 1))
def cloud(h, w, s, o=5, sx=1., sy=1., wrap='wrap'):
    v = np.zeros((h, w))
    for k in range(o): v += unit(nd.gaussian_filter(r.standard_normal((h, w)), (max(s * sy / 2 ** k / 3, .3), max(s * sx / 2 ** k / 3, .3)), mode=wrap)) * .62 ** k
    return unit(v)
A = np.zeros((S, S)); C = np.zeros((S, S, 3)); DARK = np.array([66, 60, 53.]); C[:] = DARK
# runs
h = 256; y = np.linspace(0, 1, h)[:, None]; line = unit(nd.gaussian_filter1d(r.standard_normal(S), 5, mode='wrap')) + .45 * unit(nd.gaussian_filter1d(r.standard_normal(S), 34, mode='wrap')) + .5 * unit(nd.gaussian_filter1d(r.standard_normal(S), 1.6, mode='wrap'))
long = .12 + .55 * step(line, -.3, 2.4); a = step(long[None] - y, -.06, .32) * (.35 + .65 * step(line, -.6, 1.6))[None] * (.75 + .25 * step(cloud(h, S, 26, 4, .3, 2), -1, 1)); a = np.maximum(a, .75 * np.exp(-y * 16)); A[0:256] = a * .62 * step(1 - y, 0, .1)
# foot
h = 128; y = np.linspace(1, 0, h)[:, None]; n = cloud(h, S, 60, 5); a = np.exp(-y * (3.2 - .9 * n)) * (.75 + .2 * n); A[256:384] = np.clip(a, 0, 1) * .72 * step(1 - y, 0, .12)
# rim: dark at the lower side, with leaves and grit in it
n = cloud(h, S, 70, 5); n2 = cloud(h, S, 9, 3); a = np.exp(-y * (3.6 - 1.2 * n)) * .8 + .25 * step(n2, 1.1, 1.9) * np.exp(-y * 2.2); A[384:512] = np.clip(a, 0, 1) * .7 * step(1 - y, 0, .15)
g = lambda n: np.meshgrid(np.linspace(-1, 1, n), np.linspace(-1, 1, n))
X, Y = g(256); q = (np.abs(X) ** 3 + np.abs(Y) ** 3) ** (1 / 3)
A[512:768, 0:256] = .74 * step(1 - q, 0, .75) ** 1.4  # soft shadow under things
n = cloud(256, 256, 90, 5); d = np.hypot(X, Y) + .2 * n; ring = np.exp(-((d - .62) / .035) ** 2) + .55 * np.exp(-((d - .45) / .04) ** 2); a = np.clip(.38 * step(.66 - d, 0, .25) + .5 * ring, 0, 1) * step(.98 - np.maximum(abs(X), abs(Y)), 0, .1); A[512:768, 256:512] = a * .8
n = cloud(256, 256, 50, 4) * .05; q = np.maximum(np.abs(X + n), np.abs(Y * 1.15 + n)); a = step(.86 - q, 0, .035); A[512:768, 512:768] = a * .93; C[512:768, 512:768] = np.array([58, 59, 62.]) * (1 + .10 * cloud(256, 256, 14, 4))[..., None] * (1 + .35 * np.exp(-((q - .8) / .03) ** 2))[..., None]
n = cloud(256, 256, 60, 5) * .09; q = np.maximum(np.abs(X + n), np.abs(Y + n * .8)); a = step(.84 - q, 0, .05); t = cloud(256, 256, 40, 4, 3, .5); A[512:768, 768:1024] = a * .72; C[512:768, 768:1024] = np.array([126, 123, 117.]) * (1 + .05 * t)[..., None] * (1 - .25 * np.exp(-((q - .83) / .025) ** 2))[..., None]
# leaks: 128 wide, from a sill or a pipe
for i in range(4):
    X, Y = np.meshgrid(np.linspace(-1, 1, 128), np.linspace(0, 1, 256)); m = np.zeros((256, 128))
    for k in range([3, 5, 2, 7][i]):
        cx, w, l, s = r.uniform(-.62, .62), r.uniform(.04, .13), r.uniform(.35, .95), r.uniform(.5, 1); wob = .03 * np.sin(Y * r.uniform(4, 9) + r.uniform(0, 6)); m = np.maximum(m, s * np.exp(-((X - cx - wob) / (w * (1 + .6 * Y))) ** 2) * step(l - Y, 0, .5) * (.6 + .4 * np.exp(-Y * 5)))
    m = np.maximum(m, .55 * np.exp(-Y * 22) * step(1 - abs(X), 0, .15)); A[768:1024, i * 128:(i + 1) * 128] = np.clip(m * (.8 + .2 * cloud(256, 128, 14, 3)), 0, 1) * .72
    if i == 2: C[768:1024, 256:384] = [116, 76, 52]  # rust
# crack
m = np.zeros((256, 256))
def crack(x, y, a, l, w):
    while l > 0 and 6 < x < 250 and 6 < y < 250:
        m[int(y), int(x)] = max(m[int(y), int(x)], w); a += r.normal(0, .17); x += np.cos(a); y += np.sin(a); l -= 1
        if r.random() < .016 and w > .5: crack(x, y, a + r.choice([-.9, .9]), l * .5, w * .7)
crack(20, 60, .5, 330, 1.); crack(120, 10, 1.5, 200, .8)
A[768:1024, 512:768] = np.clip(nd.gaussian_filter(m, .9) * 3.2, 0, 1) * .8; C[768:1024, 512:768] = [44, 41, 38]
X, Y = g(256); n = cloud(256, 256, 110, 5); d = np.maximum(np.abs(X), np.abs(Y)) * .5 + np.hypot(X, Y) * .5 + .16 * n; A[768:1024, 768:1024] = .5 * step(.72 - d, 0, .16); C[768:1024, 768:1024] = [58, 58, 60]
im = np.dstack([np.clip(C, 0, 255), np.clip(A, 0, 1) * 255]).astype(np.uint8); Image.fromarray(im, 'RGBA').save(f'{OUT}/M3_Grime_C.png', optimize=True)
bg = Image.new('RGBA', (S, S), (200, 196, 186, 255)); bg.alpha_composite(Image.fromarray(im, 'RGBA')); bg.convert('RGB').resize((700, 700)).save(f'{OUT}/grime_view.jpg')
