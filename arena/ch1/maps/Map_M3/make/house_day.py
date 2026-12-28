"""Day pictures for the house fronts of mission 1 (kits A and F): the same Poly Haven sources (CC0) and so the same UV, only the colours are new. Normal and roughness stay the ones of M1H_*.
python house_day.py ART_FOLDER OUT_FOLDER (ART_FOLDER holds src/modular_urban_apartments_facade and src/modular_factory_facade, made by getph.py)"""
import sys
import numpy as np
from PIL import Image
S, OUT = sys.argv[1] + '/src/', sys.argv[2]
A, F = S + 'modular_urban_apartments_facade/textures/modular_urban_apartments_facade_', S + 'modular_factory_facade/textures/modular_factory_facade_'
rd = lambda p: np.asarray(Image.open(p).convert('RGB')).astype(np.float32) / 255
lin = lambda c: np.where(c <= .04045, c / 12.92, ((c + .055) / 1.055) ** 2.4)
srgb = lambda c: np.where(c <= .0031308, c * 12.92, 1.055 * np.clip(c, 0, None) ** (1 / 2.4) - .055)
W = np.array([.2126, .7152, .0722], np.float32)


def day(name, base, sat, mean, contrast=.8, two=None):
    """two = colour for the dark half of the sheet (iron, tar) when paint and metal share a picture"""
    L = lin(rd(base + '_diff_1k.jpg')); ao = rd(base + '_arm_1k.jpg')[..., 0]; g = (L @ W)[..., None]; hue = L[..., 0] / np.maximum(L[..., 2], 1e-4); paint = np.clip((hue - 1.5) / .5, 0, 1)[..., None] if two else np.ones_like(g); C = g + (L - g) * sat; want = lin(np.array(mean, np.float32) / 255)
    m = (C * paint).sum((0, 1)) / paint.sum(); X = want * np.maximum(C / m, 1e-3) ** contrast
    if two: q = 1 - paint; m2 = (C * q).sum((0, 1)) / q.sum(); X = X * paint + lin(np.array(two, np.float32) / 255) * np.maximum(C / m2, 1e-3) ** contrast * q
    c = np.clip(srgb(X * (.55 + .45 * ao[..., None])), 24 / 255, 212 / 255); Image.fromarray((c * 255 + .5).astype(np.uint8)).save(f'{OUT}/M3_House{name}_C.jpg', quality=92, subsampling=0); print(name, (c.reshape(-1, 3).mean(0) * 255).round())


day('Plaster', A + 'plaster', .1, (200, 195, 185))
day('PlasterTrim', A + 'trim_01', .1, (192, 187, 177), .8, (150, 146, 140))
day('Sash', A + 'objects', .5, (128, 126, 120), .6)
day('Crown', A + 'trim_02', .3, (158, 154, 146), .7)
day('BrickSoot', F + 'brick', .4, (164, 142, 130))
day('BrickGrey', F + 'brick', .15, (172, 168, 162))
day('Trim', F + 'trim_01', .5, (170, 165, 156))
day('WindowIron', F + 'windows', .4, (120, 126, 130), .85)
day('Garage', F + 'garage', .4, (150, 154, 154))
day('Doors', F + 'doors', .5, (146, 154, 156))
