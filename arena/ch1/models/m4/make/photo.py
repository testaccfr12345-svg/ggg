# the prints in Elena's folder. photo/raw1..3.png are our own street, shot in the test engine (photo/scene.lua: Marco's shop before the fire, a man with a red cap from behind).
# python photo.py : makes tex/M4_Photo4_C, M4_PhotoB_C, M4_PhotoC_C (1024 x 768, white edge, old print)
from art import *
D = os.path.dirname(os.path.abspath(__file__)) + '/photo/'


def grade(n, out, seed, left):
    im = Image.open(D + f'raw{n}.png').convert('RGB').resize((1024, 768), Image.LANCZOS); a = np.asarray(im).astype(np.float32) / 255
    if n == 1: Y0, X0 = np.mgrid[0:768, 0:1024]; k = ((abs(X0 - 456) < 26) & (Y0 > 352) & (Y0 < 392) & (a[..., 0] > .5) & (a[..., 0] > a[..., 2] + .06))[..., None]; a = np.where(k, a * np.array((.74, .60, .50)), a)     # neck in the colour of the hands
    soft = np.asarray(im.filter(ImageFilter.GaussianBlur(9))).astype(np.float32) / 255; a = a + np.clip(soft - .55, 0, 1) * .35      # light blooms in the cheap lens
    a = np.asarray(Image.fromarray((np.clip(a, 0, 1) * 255).astype(np.uint8)).filter(ImageFilter.GaussianBlur(.9))).astype(np.float32) / 255
    a = a ** .80 * 1.04; g = a.mean(2, keepdims=True); a = g + (a - g) * .74; a = a * np.array((1.06, 1.0, .90)) + np.array((.045, .035, .05)); a = .06 + a * .90
    X, Y = np.meshgrid(np.linspace(-1, 1, 1024), np.linspace(-1, 1, 768)); a *= (1 - .30 * np.clip((X ** 2 + Y ** 2 - .5) / 1.5, 0, 1))[..., None]
    r = np.random.default_rng(seed); gr = Image.fromarray((r.normal(.5, .16, (560, 760)).clip(0, 1) * 255).astype(np.uint8)).resize((1024, 768), Image.BICUBIC); a += ((np.asarray(gr).astype(np.float32) / 255 - .5) * .13)[..., None]
    im = Image.fromarray((np.clip(a, 0, 1) * 255).astype(np.uint8)).convert('RGBA')
    edge = new(1024, 768); d = ImageDraw.Draw(edge)     # the frame of the window she stands behind, out of focus
    d.polygon([(0, 0), (left, 0), (left * .72, 768), (0, 768)], fill=(16, 17, 20, 255)); d.polygon([(0, 0), (1024, 0), (1024, 16), (0, 46)], fill=(16, 17, 20, 255)); im.alpha_composite(edge.filter(ImageFilter.GaussianBlur(24)))
    p = new(1024, 768, (222, 216, 200, 255)); f = fractal(1024, 768, seed, 4, 6, .6)[..., None]; q = np.asarray(p).astype(np.float32).copy(); q[..., :3] *= .92 + .1 * f; p = Image.fromarray(np.clip(q, 0, 255).astype(np.uint8), 'RGBA'); p.paste(im.crop((34, 34, 990, 734)), (34, 34)); d = ImageDraw.Draw(p)
    d.line([(1023, 640), (905, 767)], fill=(236, 232, 220, 255), width=3); d.line([(1023, 643), (908, 767)], fill=(120, 114, 102, 160), width=2)      # a bent corner
    p.convert('RGB').save(f'{TEX}/M4_{out}_C.png', optimize=True); print(out)


grade(1, 'Photo4', 3, 74); grade(2, 'PhotoB', 5, 40); grade(3, 'PhotoC', 8, 58)
