"""raw.py: the 16 frames of fluid.c as a 4 x 4 flipbook picture"""
import sys
import numpy as np
from PIL import Image


def frames(file, size=256):
    return np.fromfile(file, np.float32).reshape(16, size, size, 4)


def sheet(f, cell=256, edge=6):
    """each frame fades out before its own border, so that neighbours never show at the edges (mip levels)"""
    n = f.shape[1]
    r = np.arange(n) + 0.5
    e = np.clip(np.minimum(r, n - r) / edge / 2, 0, 1)
    e = (e * e * (3 - 2 * e))
    mask = np.minimum.outer(e, e)[..., None]
    out = np.zeros((cell * 4, cell * 4, 4), np.float32)
    for k in range(16):
        g = f[k].copy()
        g[..., 3:] *= mask
        im = g
        if cell != n:
            pre = np.concatenate([g[..., :3] * g[..., 3:], g[..., 3:]], -1)
            ch = [np.asarray(Image.fromarray(pre[..., i]).resize((cell, cell), Image.LANCZOS)) for i in range(4)]
            pre = np.stack(ch, -1)
            im = np.concatenate([pre[..., :3] / np.maximum(pre[..., 3:], 1e-4), pre[..., 3:]], -1)
        out[(k // 4) * cell:(k // 4 + 1) * cell, (k % 4) * cell:(k % 4 + 1) * cell] = im
    return np.clip(out, 0, 1)


def bleed(a, rounds=6):
    """colour runs on under the clear pixels, else thin edges get dark"""
    rgb, al = a[..., :3].copy(), a[..., 3:]
    w = (al > 0.02).astype(np.float32)
    acc, ww = rgb * w, w
    for i in range(rounds):
        s = 1 << i
        for ax in (0, 1):
            acc = acc + np.roll(acc, s, ax) + np.roll(acc, -s, ax)
            ww = ww + np.roll(ww, s, ax) + np.roll(ww, -s, ax)
        m = np.maximum(ww.max(), 1e-6)
        acc, ww = acc / m, ww / m
    fill = acc / np.maximum(ww, 1e-9)
    mean = (rgb * w).sum((0, 1)) / max(w.sum(), 1)
    fill = np.where(ww > 1e-8, fill, mean)
    return np.concatenate([np.where(w > 0, rgb, fill), al], -1)


def save(a, file):
    Image.fromarray((np.clip(a, 0, 1) * 255 + 0.5).astype(np.uint8), "RGBA").save(file, optimize=True)


def look(file, out, grounds=((18, 21, 28), (96, 104, 116), (190, 196, 200))):
    """the picture over dark, middle and light, to judge it"""
    im = Image.open(file).convert("RGBA")
    s = Image.new("RGB", (im.width * len(grounds), im.height))
    for i, g in enumerate(grounds):
        b = Image.new("RGB", im.size, g)
        b.paste(im, (0, 0), im)
        s.paste(b, (i * im.width, 0))
    s.thumbnail((1800, 1800))
    s.save(out)


if __name__ == "__main__":
    save(bleed(sheet(frames(sys.argv[1]))), sys.argv[2])
    look(sys.argv[2], sys.argv[2].replace(".png", "_look.jpg"))
