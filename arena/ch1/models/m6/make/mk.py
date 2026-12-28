"""mk.py: what all files of this set share. The tools come from ../../house/make (kit, parts, look, tiles), folders from paths.py"""
import paths, nobug
from kit import *; from parts import *; import kit, surfs
from painter import noise, smooth, hexc
from tiles import wrap, normal, pic, L_, S_
from PIL import Image, ImageDraw, ImageFilter, ImageFont
G1, G2, G3 = '1 front', '2 garden', '3 things'
# ---- surfaces of this set. The house wears dark volcanic stone and tiles that went brown grey: no orange, no cream
surf('basalt', col=(120, 115, 108), photo='granular_concrete', tile=4.2, gain=1.1, chroma=.25, rough=.84, bump=.45, wear=.5, wearcol=(158, 151, 140), wearw=.08, wearr=.05, grime=.85, grimecol=(38, 38, 34), drip=.28, big=.18, bigs=.7, speck=.10, vary=.08, ao=.6, dust=.12, dustcol=(96, 104, 78), chips=0)
surf('basaltdark', like='basalt', col=(90, 87, 83)); surf('tile_', like='clay', col=(122, 97, 84), vary=.30, wear=.40, wearcol=(166, 142, 122), grime=.5, grimecol=(56, 50, 42), big=.30, dust=.14, dustcol=(104, 106, 82), speck=.14, chroma=.1) # dust = lichen
surf('mortar', col=(92, 88, 80), rough=.9, big=.2, grime=.4); surf('beam', like='oldwood', col=(70, 56, 46), wear=.35, wearcol=(112, 94, 76), dust=0, drip=.2); surf('forged', like='iron', col=(34, 35, 36), rust=.34, drip=.35, grime=.5)
surf('shutwood', like='greenpaint', col=(52, 74, 78), wear=.7, drip=.4, wearcol=(128, 112, 92), chips=.55, grime=.8); surf('sashwood', like='mesquite', col=(58, 44, 36), wear=.4, wearcol=(112, 92, 74))
surf('black', col=(18, 18, 19), rough=.5); surf('opal', col=(226, 220, 202), rough=.2, grime=.5); surf('drape', col=(74, 86, 110), photo='poly_wool_herringbone', tile=1.4, gain=1.3, chroma=0, rough=.9, bump=.15, grime=.3, big=.14, ao=.5, aod=.8)
def ser(size, bold=False, it=False):
    n = 'LiberationSerif-' + ('BoldItalic' if bold and it else 'Bold' if bold else 'Italic' if it else 'Regular'); return ImageFont.truetype(f'/usr/share/fonts/truetype/liberation/{n}.ttf', size)
def san(size, bold=False): return ImageFont.truetype(f'/usr/share/fonts/truetype/liberation/LiberationSans-{"Bold" if bold else "Regular"}.ttf', size)
def save3(name, c, n, r, S=None, png=False):
    """own pictures (0..1 arrays) as a set. c with 4 channels = alpha"""
    f = lambda a: Image.fromarray((np.clip(a, 0, 1) * 255 + .5).astype(np.uint8)); S = S or c.shape[0]
    if c.shape[2] == 4: f(c).resize((S, S), Image.LANCZOS).save(f'{TEX}/{name}_C.png', optimize=True)
    else: f(c).resize((S, S), Image.LANCZOS).save(f'{TEX}/{name}_C.jpg', quality=92, subsampling=0)
    f(n).resize((S, S), Image.LANCZOS).save(f'{TEX}/{name}_N.jpg', quality=92, subsampling=0); f(r).resize((S // 2, S // 2), Image.LANCZOS).save(f'{TEX}/{name}_R.png', optimize=True); print('  picture', name, S, flush=True)
def flat(shape, name, fn):
    """a shape on one of our own pictures: fn turns its studs (n x 2) into picture places (v up)"""
    a = plain(shape); a['u'] = np.asarray(fn(a['u'].reshape(-1, 2))).reshape(-1, 3, 2); a['set'] = name; return a
def soup(p, u, n, name): return dict(p=np.array(p, float), u=np.array(u, float), n=np.array(n, float), set=name)
def ball(r, n=8, m=5, a0=-90, a1=90): return [(max(0, r * math.cos(math.radians(a0 + (a1 - a0) * i / m))), r * math.sin(math.radians(a0 + (a1 - a0) * i / m))) for i in range(m + 1)]
