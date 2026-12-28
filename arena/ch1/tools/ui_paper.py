#!/usr/bin/env python3
"""ui_paper.py OUT_DIR: paints the papers he holds in his hand (Ui_Sheet_*.png): sheet, form, notebook page, cardboard, printed slip, newspaper, tape, card, back of a photo.
Own work, no foreign picture in it. Every sheet has the proportions of LOOK.sheet in src/shared/Held.lua. Then: tools/assets.py add OUT_DIR/*.png"""
import sys
from pathlib import Path
import numpy as np
from PIL import Image, ImageDraw, ImageFilter

HIGH = 1024
# name: wide : high, colour of the paper, how much of everything
SHEETS = {
    "note": dict(size=(620, 762), color=(226, 218, 200), folds=[("h", .49, 1.0), ("v", .52, .55)], fibre=1.0, stain=.6, edge=1.2),
    "list": dict(size=(660, 792), color=(226, 221, 207), folds=[("h", .34, .35)], fibre=.8, stain=.5, edge=1.0, clip=True),
    "book": dict(size=(570, 762), color=(228, 221, 202), folds=[], fibre=.7, stain=.4, edge=1.0, spine=True, round=16),
    "board": dict(size=(760, 720), color=(172, 134, 92), folds=[("v", .31, .5)], fibre=1.6, stain=.9, edge=5.5, ribs=True),
    "slip": dict(size=(460, 536), color=(231, 230, 226), folds=[("h", .22, .5)], fibre=.4, stain=.25, edge=.6, teeth=True, wet=True),
    "news": dict(size=(690, 762), color=(210, 200, 176), folds=[("h", .52, .9), ("v", .47, .6)], fibre=1.3, stain=.9, edge=9.0, ghost=True),
    "tape": dict(size=(960, 252), color=(212, 203, 172), folds=[], fibre=1.2, stain=.5, edge=1.0, ends=True, crepe=True),
    "card": dict(size=(760, 508), color=(238, 234, 224), folds=[], fibre=.35, stain=.15, edge=.8, bevel=True, round=6),
    "photo": dict(size=(872, 628), color=(229, 226, 217), folds=[("v", .86, .35)], fibre=.35, stain=.5, edge=.9, bevel=True, round=7),
}


def cloud(rng, h, w, cell):
    """soft noise with spots as big as cell, -1 .. 1"""
    a = rng.normal(size=(max(2, h // cell + 3), max(2, w // cell + 3)))
    im = Image.fromarray(a.astype(np.float32), mode="F").resize((w + cell, h + cell), Image.BICUBIC)
    b = np.asarray(im)[cell // 2:cell // 2 + h, cell // 2:cell // 2 + w]
    return b / (abs(b).max() + 1e-6)


def paint(name, o, seed):
    rng = np.random.default_rng(seed)
    W, H = o["size"]
    k = HIGH / max(W, H)
    w, h = round(W * k), round(H * k)
    yy, xx = np.mgrid[0:h, 0:w].astype(np.float32)
    light = np.ones((h, w), np.float32)
    # the pulp: grain, fibres, clouds
    light += .018 * o["fibre"] * rng.normal(size=(h, w)) + .030 * o["fibre"] * cloud(rng, h, w, 9) + .035 * cloud(rng, h, w, 60) + .03 * cloud(rng, h, w, 240)
    hair = Image.new("L", (w * 2, h * 2), 0)
    d = ImageDraw.Draw(hair)
    for _ in range(int(900 * o["fibre"])):
        x, y, a, n = rng.uniform(0, w * 2), rng.uniform(0, h * 2), rng.uniform(0, 6.28), rng.uniform(8, 34)
        b = a + rng.normal() * .9
        d.line([(x, y), (x + np.cos(a) * n, y + np.sin(a) * n), (x + np.cos(a) * n + np.cos(b) * n, y + np.sin(a) * n + np.sin(b) * n)], fill=int(rng.uniform(50, 150)), width=1)
    light -= np.asarray(hair.resize((w, h), Image.BOX), np.float32) / 255 * .11
    if o.get("ribs"):  # the waves inside of the cardboard press through
        light += .030 * np.sin(xx / 4.6 + .5 * cloud(rng, h, w, 160)) * (.75 + .25 * cloud(rng, h, w, 50)) + .02 * cloud(rng, h, w, 22)
    if o.get("crepe"):
        light += .035 * np.sin(xx / 2.6 + 3.5 * cloud(rng, h, w, 26)) * (.6 + .4 * cloud(rng, h, w, 40))
    # folds: one side catches the light, the other one lies in the shade, the ridge is worn
    for way, at, much in o["folds"]:
        axis, length, across = (yy, xx, h) if way == "h" else (xx, yy, w)
        line = at * across + 2.5 * np.sin(length / 90 + at * 9) + 1.5 * cloud(rng, h, w, 50)
        dist = axis - line
        light += much * (.075 * np.exp(-np.abs(dist) / 26) * np.sign(-dist) + .10 * np.exp(-(dist / 1.6) ** 2) * (.6 + .4 * cloud(rng, h, w, 14)))
        light += much * .02 * np.tanh(-dist / 120)
    # his light comes from the upper left
    light += .035 * (1 - xx / w - yy / h)
    if o.get("spine"):  # the page goes down into the middle of the book
        light -= .34 * np.exp(-xx / 26) + .10 * np.exp(-xx / 90)
        light += .05 * np.exp(-((xx - 90) / 60) ** 2)
    if o.get("clip"):  # where the clip of the board pressed
        light -= .10 * np.exp(-((yy - 26) / 5) ** 2) * ((xx > w * .36) & (xx < w * .64))
    rgb = np.array(o["color"], np.float32)[None, None, :] * light[..., None]
    # age: warm spots, dirt at the rim
    edge = np.minimum.reduce([xx, yy, w - 1 - xx, h - 1 - yy])
    age = np.clip(.55 * np.exp(-edge / 34) + .35 * np.clip(cloud(rng, h, w, 130), 0, 1) + .3 * np.clip(cloud(rng, h, w, 44) - .45, 0, 1), 0, 1) * o["stain"]
    rgb *= 1 - age[..., None] * np.array([.10, .17, .30], np.float32)
    if o.get("wet"):  # one corner got rain
        r = np.hypot(xx - w * 1.02, yy - h * .98) + 24 * cloud(rng, h, w, 70)
        rgb *= 1 - (.16 * (r < 210) + .10 * np.exp(-((r - 210) / 5) ** 2))[..., None]
    if o.get("ghost"):  # newspaper: the other side shows through
        g = Image.new("L", (w, h), 0)
        d = ImageDraw.Draw(g)
        for c in range(4):
            x0 = int(w * (.06 + .235 * c))
            for y in range(int(h * .1), int(h * .95), 11):
                x = x0
                while x < x0 + w * .2:
                    n = rng.integers(8, 34)
                    d.rectangle([x, y, min(x + n, x0 + int(w * .2)), y + 4], fill=255)
                    x += n + 6
        g = np.asarray(g.filter(ImageFilter.GaussianBlur(1.6)), np.float32) / 255
        rgb *= 1 - .055 * g[..., None]
    # the outline: cut, torn or rounded
    wob = o["edge"]
    L = 4 + wob * (1 + cloud(rng, h, 1, 7)[:, 0] * .8 + cloud(rng, h, 1, 60)[:, 0] * .8)
    R = 4 + wob * (1 + cloud(rng, h, 1, 7)[:, 0] * .8 + cloud(rng, h, 1, 60)[:, 0] * .8)
    T = 4 + wob * (1 + cloud(rng, w, 1, 7)[:, 0] * .8 + cloud(rng, w, 1, 60)[:, 0] * .8)
    B = 4 + wob * (1 + cloud(rng, w, 1, 7)[:, 0] * .8 + cloud(rng, w, 1, 60)[:, 0] * .8)
    if o.get("spine"):
        L = L * 0
    if o.get("teeth"):
        T = 9 + 5 * np.abs(((np.arange(w) / 17) % 1) * 2 - 1) + rng.normal(size=w) * .4
        B = 9 + 5 * np.abs(((np.arange(w) / 17 + .3) % 1) * 2 - 1) + rng.normal(size=w) * .4
    if o.get("ends"):
        z = np.abs(((np.arange(h) / 13) % 1) * 2 - 1)
        L = 10 + 8 * z + 14 * (1 + cloud(rng, h, 1, 22)[:, 0])
        R = 10 + 8 * z + 14 * (1 + cloud(rng, h, 1, 22)[:, 0])
    inner = np.minimum.reduce([xx - L[:, None], w - 1 - xx - R[:, None], yy - T[None, :], h - 1 - yy - B[None, :]])
    rad = o.get("round", 0)
    if rad:
        for cx, cy, sx, sy in ((rad + 4, rad + 4, -1, -1), (w - rad - 5, rad + 4, 1, -1), (rad + 4, h - rad - 5, -1, 1), (w - rad - 5, h - rad - 5, 1, 1)):
            if o.get("spine") and sx < 0:
                continue
            q = ((xx - cx) * sx > 0) & ((yy - cy) * sy > 0)
            inner = np.where(q, np.minimum(inner, rad - np.hypot(xx - cx, yy - cy)), inner)
    alpha = np.clip(inner + .5, 0, 1)
    if wob > 4:  # where it is torn one sees the pulp
        core = np.exp(-(inner / (wob * .55)) ** 2) * (.6 + .4 * cloud(rng, h, w, 6))
        rgb += core[..., None] * (np.array([232, 226, 212], np.float32) - rgb) * (.75 if not o.get("ribs") else .35)
    rgb *= (1 - .20 * np.exp(-np.clip(inner, 0, None) / 1.6))[..., None]
    if o.get("bevel"):  # thick card: a light rim above, a dark one below
        rgb *= (1 + .10 * np.exp(-((yy - T[None, :]) / 3) ** 2) - .12 * np.exp(-((h - 1 - yy - B[None, :]) / 4) ** 2))[..., None]
    out = np.dstack([np.clip(rgb, 0, 255), alpha * 255]).astype(np.uint8)
    # clear pixels keep the colour of the rim, else a dark line shines through
    return Image.fromarray(out, "RGBA")


def main():
    out = Path(sys.argv[1])
    out.mkdir(parents=True, exist_ok=True)
    want = set(sys.argv[2:])
    for i, (name, o) in enumerate(SHEETS.items()):
        if want and name not in want:
            continue
        im = paint(name, o, 100 + i)
        im.save(out / f"Ui_Sheet_{name}.png", optimize=True)
        print(name, im.size)


main()
