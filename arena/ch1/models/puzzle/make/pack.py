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


def halves(src, a, b):
    f = IN / src
    if f.exists():
        im = Image.open(f).convert("RGB"); w, h = im.size
        for n, box in ((a, (0, 0, w // 2, h)), (b, (w // 2, 0, w, h))):
            im.crop(box).save(OUT / f"{n}.jpg", quality=92, subsampling=0); print(n, w // 2, h)


halves("lock_body.png", "Ui_LockA", "Ui_LockB")
halves("safe_door.png", "Ui_SafeA", "Ui_SafeB")
for src, name in (("lock_bore", "LockBore"), ("lock_key", "LockKey"), ("lock_driver", "LockDriver"), ("lock_spring", "LockSpring"), ("lock_nail", "LockNail"), ("lock_tool", "LockTool"), ("safe_dial", "SafeDial"), ("safe_shine", "SafeShine"), ("safe_needle", "SafeNeedle")):
    f = IN / f"{src}.png"
    if f.exists():
        im = clean(Image.open(f)); im.save(OUT / f"Ui_{name}.png", optimize=True); print(name, *im.size)
