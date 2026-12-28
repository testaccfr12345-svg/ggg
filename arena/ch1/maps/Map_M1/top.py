#!/usr/bin/env python3
"""top.py DUMP.txt : draws top.png, the map from above. Up = into the alley (+z), so x+ is on the left. Needs Pillow"""
import math, sys
from pathlib import Path
sys.dont_write_bytecode = True
HERE = Path(__file__).resolve().parent
sys.path.insert(0, str(HERE))
import data as D
import numpy as np
from PIL import Image, ImageDraw, ImageFont
from walk import load

S = 6.2
X0, X1, Z0, Z1 = -62, 96, -89, 164
W, H = int((X1 - X0) * S), int((Z1 - Z0) * S)
FONT = next((f for f in ("/usr/share/fonts/truetype/dejavu/DejaVuSans.ttf", "/usr/share/fonts/truetype/liberation/LiberationSans-Regular.ttf") if Path(f).exists()), None)


def font(n):
    return ImageFont.truetype(FONT, n) if FONT else ImageFont.load_default()


def at(x, z):
    return (X1 - x) * S, (Z1 - z) * S


def poly(p):
    r, s = p["rot"], p["size"] / 2
    return [at(*(p["at"] + r @ np.array([a * s[0], 0, b * s[2]]))[[0, 2]]) for a, b in ((-1, -1), (1, -1), (1, 1), (-1, 1))]


def main():
    P = load(sys.argv[1])
    im = Image.new("RGB", (W, H), (30, 32, 36))
    d = ImageDraw.Draw(im, "RGBA")
    for p in sorted(P, key=lambda p: p["at"][1] + p["size"][1] / 2):  # ground first, then what stands on it
        top, low = p["at"][1] + p["size"][1] / 2, p["at"][1] - p["size"][1] / 2
        if p["parent"] == "Ground":
            c = {"-0.6": (70, 74, 82), "4.0": (112, 118, 128)}.get(f"{top:.1f}", (90, 95, 104))
            d.polygon(poly(p), fill=c)
        elif p["group"] == "PlayerWall":
            d.polygon(poly(p), fill=(210, 70, 50, 150))
        elif p["group"] == "SeeThrough":
            d.polygon(poly(p), outline=(240, 200, 90), fill=(240, 200, 90, 255))
        elif low > 7:
            continue
        elif p["parent"] in ("Buildings",):
            d.polygon(poly(p), fill=(44, 47, 53), outline=(70, 74, 82))
        elif p["name"] == "Shop":
            continue
        elif p["flag"]:
            d.polygon(poly(p), outline=(255, 140, 60))
        else:  # cover: green = one looks over it standing, blue = tall
            tall = top - (4 if 3 < p["at"][0] < 27 and 66 < p["at"][2] < 116 else 0)
            d.polygon(poly(p), fill=(96, 140, 104) if tall < 4.4 else (72, 96, 140), outline=(20, 22, 24))
    f, small, big = font(12), font(11), font(15)
    for n, a in D.AREAS.items():
        x, y = at(max(a[0], X0 + 0.5) if a[0] < X0 else a[0], a[3])
        q = [at(min(a[1], X1 - 0.5), a[3]), at(max(a[0], X0 + 0.5), a[2])]
        d.rectangle([*q[0], *q[1]], outline=(120, 220, 150, 150))
    taken = []

    def label(x, y, text, col, fnt=small):
        w, h = d.textlength(text, font=fnt), 13
        best = None
        for r in (0, 12, 24, 38, 54, 72, 92, 114, 140, 170):
            for k in range(16 if r else 1):
                a = k * math.pi / 8
                q = (x + 9 + r * math.cos(a), y - h / 2 + r * math.sin(a), x + 9 + r * math.cos(a) + w, y + h / 2 + r * math.sin(a))
                if q[0] < 2 or q[1] < 2 or q[2] > W - 2 or q[3] > H - 2:
                    continue
                if not any(q[0] < t[2] + 2 and q[2] > t[0] - 2 and q[1] < t[3] + 1 and q[3] > t[1] - 1 for t in taken):
                    best = q
                    break
            if best:
                break
        q = best or (x + 9, y - h / 2, x + 9 + w, y + h / 2)
        taken.append(q)
        if abs(q[1] + h / 2 - y) > 7 or q[0] > x + 20 or q[2] < x:
            d.line([x, y, min(max(x, q[0]), q[2]), min(max(y, q[1]), q[3])], fill=(*col, 130))
        d.text((q[0], q[1] - 1), text, fill=col, font=fnt)

    for n, a in D.AREAS.items():
        if n not in ("BETO", "HOME", "ROPE", "SHEET"):
            x, y = at((max(a[0], X0) + min(a[1], X1)) / 2, a[3])
            taken.append((x - 40, y + 2, x + 40, y + 16))
            d.text((x - d.textlength(n, font=f) / 2, y + 2), n, fill=(120, 220, 150), font=f)
    pts = {}
    for n, m in D.MARKS.items():
        pts.setdefault((round(m[0]), round(m[2])), []).append(n)
    for (_, ns) in pts.items():
        m = D.MARKS[ns[0]]
        x, y = at(m[0], m[2])
        if not (0 < x < W and 0 < y < H):
            continue
        col = (120, 200, 255) if ns[0].isupper() and ns[0] not in ("BETO", "LOADER", "NUEVO", "TITO", "FLACO", "RAFA", "MEMO") or ns[0].startswith("Shop") else (255, 214, 90)
        a = math.atan2(m[4] - m[2], m[3] - m[0])
        d.line([x, y, x - 11 * math.cos(a), y - 11 * math.sin(a)], fill=col, width=2)
        d.ellipse([x - 3.5, y - 3.5, x + 3.5, y + 3.5], fill=col)
        taken.append((x - 4, y - 4, x + 4, y + 4))
    for (_, ns) in pts.items():
        m = D.MARKS[ns[0]]
        x, y = at(m[0], m[2])
        if 0 < x < W and 0 < y < H:
            col = (120, 200, 255) if ns[0].isupper() and ns[0] not in ("BETO", "LOADER", "NUEVO", "TITO", "FLACO", "RAFA", "MEMO") or ns[0].startswith("Shop") else (255, 214, 90)
            label(x, y, " ".join(ns), col)
    for n, u in D.USES.items():
        x, y = at(u[0][0], u[0][2])
        d.rectangle([x - 3, y - 3, x + 3, y + 3], fill=(255, 110, 70))
        label(x, y, n, (255, 130, 90))
    for n, (p, _) in D.PATHS.items():
        q = [at(D.MARKS[m][0], D.MARKS[m][2]) for m in p]
        d.line(q, fill=(200, 120, 255, 160), width=2)
    for i, t in enumerate(["blue = you · yellow = men · red squares = uses · green boxes = areas · purple = cars", "green things = cover up to 4.4 · blue things = tall · yellow lines = fences · red = only you stop there", "up = +z (into the alley), left = x+.  one box of the grid = 20 studs"]):
        d.text((10, H - 56 + i * 17), t, fill=(214, 216, 220), font=f)
    for x in range(-60, 96, 20):
        d.line([at(x, Z0)[0], H - 62, at(x, Z0)[0], H - 58], fill=(160, 160, 160))
        d.text((at(x, Z0)[0] - 8, H - 76), str(x), fill=(160, 160, 160), font=small)
    for z in range(-80, 164, 20):
        d.line([0, at(0, z)[1], 5, at(0, z)[1]], fill=(160, 160, 160))
        d.text((8, at(0, z)[1] - 6), str(z), fill=(160, 160, 160), font=small)
    im.quantize(64).save(HERE / "top.png", optimize=True)
    print("top.png", im.size, (HERE / "top.png").stat().st_size // 1024, "kB")


if __name__ == "__main__":
    main()
