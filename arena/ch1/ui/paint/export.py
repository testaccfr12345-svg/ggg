"""export.py A: the parts of the paint UI as the pictures of the game (assets/files/Ui_P_*.png), at most 1024 wide. A = folder with the parts of make.py"""
import sys, numpy as np
from pathlib import Path
from PIL import Image, ImageDraw, ImageFont
A = Path(sys.argv[1]); C = Path(__file__).resolve().parents[2]; O = C / 'assets/files'
op = lambda n: Image.open(A / n).convert('RGBA')
def bleed(im): # clear pixels get the colour of their neighbours, else a dark edge shows when it is scaled
    a = np.asarray(im).astype(float); al = a[..., 3:] / 255; rgb, w = a[..., :3] * al, al.copy()
    for s in (1, 2, 4, 8): 
        rgb = sum(np.roll(rgb, (y, x), (0, 1)) for y in (-s, 0, s) for x in (-s, 0, s)); w = sum(np.roll(w, (y, x), (0, 1)) for y in (-s, 0, s) for x in (-s, 0, s)); m = w.max() or 1; rgb /= m; w /= m
    fill = np.where(w > 1e-6, rgb / np.maximum(w, 1e-6), 0); out = np.where(al > .02, a[..., :3], fill)
    return Image.fromarray(np.dstack([out.clip(0, 255), a[..., 3]]).astype(np.uint8))
def put(im, name, size=None):
    if size: im = im.resize(size, Image.LANCZOS)
    (bleed(im) if im.mode == 'RGBA' else im).save(O / f'Ui_P_{name}.png', optimize=True)
white = lambda im, col: Image.fromarray(np.dstack([(np.asarray(im)[..., :3] / np.array(col) * 255).clip(0, 255), np.asarray(im)[..., 3]]).astype(np.uint8))
for i in range(6): put(op(f'ring_dark{i}.png'), f'Ring{i}', (256, 256))
put(op('long_dark.png'), 'LongDark', (1024, 178)); put(op('long_gold.png'), 'LongGold', (1024, 178))
put(op('bar_bone.png'), 'Stroke', (1024, 132)); put(op('run_back.png'), 'StrokeSlant', (1024, 132)); put(op('line_gold_clean.png'), 'Line', (512, 48)); put(op('mark_gold.png'), 'Mark', (128, 128)); put(op('dab_gold0.png'), 'DabGold', (300, 284))
d = op('dab_red2.png'); g = np.asarray(d.convert('L')).astype(float); g = g / max(g.max(), 1) * 255; put(Image.fromarray(np.dstack([g, g, g, np.asarray(d)[..., 3]]).astype(np.uint8)), 'DabWhite', (300, 284))
# worn letters: white where the paint is off, laid over the words in the colour of the ground
def worn(n): a = 255 - np.asarray(op(n))[..., 3]; return Image.fromarray(np.dstack([np.full(a.shape, 255, np.uint8)] * 3 + [a]).astype(np.uint8))
put(worn('chips_small.png'), 'Worn', (1024, 1024))
# the yellow paper with THE HIT printed on it (real holes in the letters), as in ui.html 05
s = op('slab_gold.png'); W, H = s.size; k = W / 430; f = ImageFont.truetype(str(Path(__file__).parent / 'LondrinaSolid-Black.ttf'), round(112 * k)); t = Image.new('L', (W * 2, H * 2), 0); dr = ImageDraw.Draw(t); asc = f.getmetrics()[0]
line, base = 92 * k, None
for i, w in enumerate(('THE', 'HIT')):
    x = (44 + 30) * k; content = sum(f.getmetrics()); y = (26 + 14) * k + i * line + (line - content) / 2
    for ch in w: dr.text((x, y), ch, font=f, fill=255); x += f.getlength(ch) - 2 * k
m = op('chips.png').resize((round(600 * k),) * 2, Image.LANCZOS).getchannel('A'); M = Image.new('L', t.size, 0)
for ix in range(-1, 3):
    for iy in range(0, 2): M.paste(m, (round((44 + 30 + ix * 600) * k), round((26 + 14 + iy * 600) * k)))
t = Image.fromarray((np.asarray(t) / 255. * np.asarray(M)).astype(np.uint8)).rotate(2, center=((44 + 30) * k, (26 + 14 + 184) * k), resample=Image.BICUBIC).crop((0, 0, W, H)); c = np.full((H, W), 255.)
a = (np.asarray(t) / 255. * c / 255.)[..., None]; b = np.asarray(s).astype(float); b[..., :3] = b[..., :3] * (1 - a) + np.array((15, 12, 8)) * a; put(Image.fromarray(b.astype(np.uint8)), 'SlabGold', (860, 900)); put(op('slab_dark.png'), 'SlabDark', (860, 900))
for n, o, z in (('bw_gang', 'PicGang', (1024, 473)), ('bw_gun', 'PicGun', (1024, 473)), ('bw_shop', 'PicShop', (1024, 473)), ('bw_shop_wide', 'PicWide', (1024, 240)), ('bw_shop_torn', 'PicTorn', (1024, 433)), ('bw_vargo', 'PicVargo', (700, 470))):
    im = op(n + '.png'); im = im.convert('RGB') if np.asarray(im)[..., 3].min() == 255 else im; put(im, o, z)
for n in ('keys', 'tito', 'usp', 'van', 'vargo', 'beto'): put(op(f'obj_{n}.png'), 'Obj_' + n, (256, 256))
print(len(list(O.glob('Ui_P_*.png'))), 'pictures', sum(p.stat().st_size for p in O.glob('Ui_P_*.png')) // 1024, 'KB')
