#!/usr/bin/env python3
"""pack.py IN_FOLDER: what lock.py and safe.py have drawn becomes the pictures of the game (../pics/Ui_Lock*, Ui_Safe*). No picture is wider than 1024: the lock and the door of the safe are two halves.
Then: tools/assets.py add models/puzzle/pics/Ui_*.png models/puzzle/pics/Ui_*.jpg"""
import sys
from pathlib import Path
import numpy as np
from PIL import Image, ImageFilter

IN, OUT = Path(sys.argv[1]), Path(__file__).resolve().parents[1] / "pics"


def clean(im):
    """colour runs on under the clear parts, so no dark seam shows when it is drawn smaller"""
    a = np.asarray(im.convert("RGBA")).astype(np.float32)
    rgb, al = a[..., :3], a[..., 3:] / 255
    s, w = rgb * al, al
    for r in (2, 4, 8):
        bs = np.dstack([np.asarray(Image.fromarray(np.clip(s[..., i], 0, 255).astype(np.uint8)).filter(ImageFilter.BoxBlur(r))) for i in range(3)]).astype(np.float32)
        bw = np.asarray(Image.fromarray((w[..., 0] * 255).astype(np.uint8)).filter(ImageFilter.BoxBlur(r))).astype(np.float32)[..., None] / 255
        fill = bs / np.maximum(bw, 1e-3)
        s, w = np.where(w > .02, s, np.clip(fill, 0, 255) * (bw > .004)), np.where(w > .02, w, (bw > .004) * 1.0)
    out = np.where(al > .02, rgb, s)
    return Image.fromarray(np.dstack([out, al[..., 0] * 255]).clip(0, 255).astype(np.uint8), "RGBA")


def brass(a, sure=0):
    """where the light was too strong for red, brass turned green: red comes back out of green, so the lines of the saw stay.
    sure = here is nothing but brass: also the places that became white"""
    r, g, b = a[..., 0], a[..., 1], a[..., 2]
    m = np.clip(((r - b) / np.maximum(r, .01) - .16) / .16, 0, 1)
    m = np.maximum(m, sure * np.clip((r - .90) / .06, 0, 1))
    r2 = np.maximum(r, g / .80)
    b2 = np.minimum(b, .55 * r2)
    return np.dstack([r + (r2 - r) * m, g, b + (b2 - b) * m])


def grade(im, light, soft=1.0, sure=0):
    """less light on it: only his small torch. The brightest places lose their bite and some of their yellow"""
    a = np.asarray(im).astype(np.float32) / 255
    a[..., :3] = brass(a[..., :3], sure)
    lin = a[..., :3] ** 2.2 * light
    grey = lin.mean(axis=2, keepdims=True)
    lin = grey + (lin - grey) * soft
    a = np.dstack([np.clip(lin, 0, 1) ** (1 / 2.2), a[..., 3:]]) if a.shape[2] == 4 else np.clip(lin, 0, 1) ** (1 / 2.2)
    return Image.fromarray((a * 255 + .5).astype(np.uint8), im.mode)


def smooth(a, b, x):
    t = np.clip((x - a) / (b - a), 0, 1)
    return t * t * (3 - 2 * t)


def lock(im):
    """the lock in the light, the door around it in the dark. The scratches of the paint are only a breath"""
    w, h = im.size
    y, x = np.mgrid[0:h, 0:w].astype(np.float32)
    x, y = (x + .5) / w * 10.24 - 5.12, 2.56 - (y + .5) / h * 5.12           # units of lock.py
    d = np.hypot(np.maximum(np.abs(x - .12) - 4.09, 0), np.maximum(np.abs(y - .12) - 2.04, 0)) - .22  # distance to the steel frame
    door = smooth(0, .03, d)[..., None]
    a = np.asarray(im.convert("RGB")).astype(np.float32)
    calm = np.asarray(im.convert("RGB").filter(ImageFilter.MedianFilter(9)).filter(ImageFilter.GaussianBlur(3))).astype(np.float32)
    lines = np.clip(a - calm, -30, 60) * .16
    a = a * (1 - door) + (calm * .62 + lines) * door
    fall = 1 - .72 * smooth(3.0, 5.6, np.hypot((x + .4) * .92, (y - .3) * 1.5))  # the torch reaches the middle
    plate = (np.abs(x - .15) < 3.80) & (np.abs(y - .16) < 2.0)
    for px, py in ((-3.25, 1.78), (3.55, 1.78), (3.55, -1.55)):
        plate &= np.hypot(x - px, y - py) > .16                              # the steel pins stay steel
    return grade(Image.fromarray(a.clip(0, 255).astype(np.uint8), "RGB"), LOCK * fall[..., None], .9, plate.astype(np.float32))


LOCK = .44


def halves(src, a, b, look=None):
    f = IN / src
    if f.exists():
        im = Image.open(f).convert("RGB"); w, h = im.size
        im = look(im) if look else im
        for n, box in ((a, (0, 0, w // 2, h)), (b, (w // 2, 0, w, h))):
            im.crop(box).save(OUT / f"{n}.jpg", quality=92, subsampling=0); print(n, w // 2, h)


halves("lock_body.png", "Ui_LockA", "Ui_LockB", lock)
halves("safe_door.png", "Ui_SafeA", "Ui_SafeB")
for src, name in (("lock_bore", "LockBore"), ("lock_key", "LockKey"), ("lock_driver", "LockDriver"), ("lock_spring", "LockSpring"), ("lock_nail", "LockNail"), ("lock_tool", "LockTool"), ("safe_dial", "SafeDial"), ("safe_shine", "SafeShine"), ("safe_needle", "SafeNeedle")):
    f = IN / f"{src}.png"
    if f.exists():
        im = clean(Image.open(f)); im = grade(im, LOCK, .9, float(src in ("lock_bore", "lock_key"))) if src.startswith("lock") else im; im.save(OUT / f"Ui_{name}.png", optimize=True); print(name, *im.size)
