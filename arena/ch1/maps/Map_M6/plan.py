#!/usr/bin/env python3
"""plan.py: draws the top view of m6_layout.json (README picture): the whole ground, and the house floor by floor."""
import json
from pathlib import Path
from PIL import Image, ImageDraw, ImageFont

HERE = Path(__file__).parent
L = json.loads((HERE.parents[1] / "build/data/m6_layout.json").read_text())
COL = dict(earth=(120, 112, 98), mud=(150, 132, 108), grass=(168, 184, 160), lawn=(186, 202, 172), gravel=(222, 216, 202), rock=(150, 152, 154), stone=(120, 118, 112), ditch=(170, 190, 204), road=(140, 144, 150), log=(110, 84, 60), hedge=(84, 124, 80),
           lime=(70, 66, 62), peeled=(70, 66, 62), wallpaper=(70, 66, 62), tilewall=(70, 66, 62), stonefloor=(214, 212, 206), claytile=(226, 206, 192), check=(232, 232, 228), marble=(200, 204, 214), boards=(222, 200, 176), carpet=(190, 110, 112),
           concrete=(210, 212, 212), roof=(190, 192, 196), tiles=(200, 170, 156), iron=(60, 64, 70), glass=(110, 180, 220), bar=(110, 180, 220))
def font(s):
    for f in ("/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf", "/usr/share/fonts/truetype/liberation/LiberationSans-Bold.ttf"):
        if Path(f).exists():
            return ImageFont.truetype(f, s)
    return ImageFont.load_default(s)


def sheet(title, x0, x1, z0, z1, y0, y1, k, floor, wild=lambda n: True):
    """floor: y of the floor; walls = boxes that stand over it"""
    im = Image.new("RGB", (int((x1 - x0) * k), int((z1 - z0) * k) + 34), (246, 246, 242))
    d = ImageDraw.Draw(im)
    P = lambda x, z: ((x - x0) * k, (z - z0) * k + 34)
    items = [(b["b"][3], b["b"], COL[b["look"]]) for b in L["boxes"]] + [(w["b"][3], w["b"], COL[w["look"]]) for w in L["wedges"] if not w["n"].startswith("Rail")]
    for top, b, c in sorted(items, key=lambda t: min(t[0], floor + 4)):
        if b[2] < y1 and b[3] > y0 and (floor is None or b[2] < floor + 5):
            d.rectangle([P(b[0], b[4]), P(b[1], b[5])], fill=c)
    for s in L["steps"]:
        b = s["b"]
        if y0 <= b[2] + .1 and b[2] < y1:
            for i in range(s["count"] + 1):
                t = i / s["count"]
                a = [P(b[0] + (b[1] - b[0]) * t, b[4]), P(b[0] + (b[1] - b[0]) * t, b[5])] if s["up"][1] == "x" else [P(b[0], b[4] + (b[5] - b[4]) * t), P(b[1], b[4] + (b[5] - b[4]) * t)]
                d.line(a, fill=(120, 116, 108), width=1)
    import math
    for p in L["props"]:
        if y0 <= p["at"][1] < y1 and p["at"][1] < floor + 5 and not p.get("ghost"):
            r, (w, h, e), (x, y, z) = math.radians(p["yaw"]), p["size"], p["at"]
            q = [(x + a * w / 2 * math.cos(r) + c * e / 2 * math.sin(r), z - a * w / 2 * math.sin(r) + c * e / 2 * math.cos(r)) for a, c in ((-1, -1), (1, -1), (1, 1), (-1, 1))]
            if p.get("crown"):
                d.ellipse([P(x - 4, z - 4), P(x + 4, z + 4)], fill=(96, 128, 100))
            else:
                d.polygon([P(*c) for c in q], fill=(156, 130, 100) if h < 5 else (104, 80, 58), outline=(60, 46, 36))
    for m in L["moving"]:
        for p in m["parts"]:
            if p["n"] == "Leaf" and y0 <= p["at"][1] < y1:
                (x, _, z), (a, _, c) = p["at"], p["size"]
                d.rectangle([P(x - a / 2 - .2, z - c / 2 - .2), P(x + a / 2 + .2, z + c / 2 + .2)], fill=(214, 120, 30))
    f, big = font(max(9, int(k * 1.5))), font(20)
    used = []
    for a in L["areas"]:
        b = a["b"]
        if y0 <= b[2] + .6 < y1 and a["n"] not in ("SwitchHum", "CUT", "STAIRS") and wild(a["n"]):
            d.text(P((b[0] + b[1]) / 2, (b[4] + b[5]) / 2), a["n"], fill=(20, 60, 130), font=font(int(k * 2.4)), anchor="mm", stroke_width=2, stroke_fill="white")
    for m in L["marks"]:
        x, y, z = m["at"]
        n = m["n"]
        if y0 <= y < y1 and wild(n) and not (n.startswith(("HomeA", "Cam"))):
            man = n.startswith("M6_") or n in ("NUEVO", "BODYGUARD", "VARGO")
            c = (190, 30, 30) if man else (20, 110, 50) if n.isupper() or n == "Sniper" else (90, 90, 96)
            lx, lz = m["look"][0] - x, m["look"][1] - z
            q = math.hypot(lx, lz) or 1
            X, Z = P(x, z)
            d.ellipse([X - 3, Z - 3, X + 3, Z + 3], fill=c)
            d.line([(X, Z), (X + lx / q * 9, Z + lz / q * 9)], fill=c, width=2)
            if man or n.isupper() or n in ("Sniper",) or k > 6:
                box = d.textbbox((X + 5, Z - 6), n, font=f)
                while any(box[0] < u[2] and box[2] > u[0] and box[1] < u[3] and box[3] > u[1] for u in used):
                    box = (box[0], box[1] + 5, box[2], box[3] + 5)
                used.append(box)
                d.text((box[0], box[1]), n, fill=c, font=f, stroke_width=1, stroke_fill="white")
    for u in L["uses"]:
        x, y, z = u["at"]
        if y0 <= y < y1 and wild(u["n"]):
            X, Z = P(x, z)
            d.rectangle([X - 3, Z - 3, X + 3, Z + 3], fill=(120, 40, 170))
            if k > 4:
                d.text((X + 4, Z + 2), u["n"], fill=(120, 40, 170), font=f, stroke_width=1, stroke_fill="white")
    d.text((6, 6), title, fill=(20, 20, 24), font=big)
    return im


a = sheet("Map_M6: whole ground (north up)", -112, 112, -100, 215, -14, 60, 3.4, 23, lambda n: n in ("HILL", "GARDEN", "DITCH", "Sniper", "CUT") or n.startswith("Home") or n in ("M6_1", "M6_2", "M6_3", "M6_4"))
h = (-64, 74, -75, 3)
g = sheet("ground floor + cellar stairs, y 0", *h, -1, 11, 7.5, 0)
u = sheet("upper floor, y 12", *h, 11.4, 23.9, 7.5, 12)
c = sheet("cellar, y -12", -64, 10, -48, -20, -12.6, -2, 7.5, -12)
r = sheet("garden", -64, 30, 0, 63, -.6, 9, 7.5, 0)
W = a.width + g.width + 20
H = max(a.height, g.height + u.height + 20) + max(c.height, r.height) + 20
im = Image.new("RGB", (W, H), "white")
im.paste(a, (0, 0)); im.paste(g, (a.width + 20, 0)); im.paste(u, (a.width + 20, g.height + 20))
y = max(a.height, g.height + u.height + 20) + 20
im.paste(r, (0, y)); im.paste(c, (r.width + 20, y))
im.save(HERE / "plan.png", optimize=True)
print(im.size)

# ----- the tables of the README
R = HERE / "README.md"
t = R.read_text().split("## All areas")[0]
f = lambda v: f"{v:g}"
t += "## All areas\n|Area|x|z|y|\n|---|---|---|---|\n" + "".join(f"|{a['n']}|{f(a['b'][0])} .. {f(a['b'][1])}|{f(a['b'][4])} .. {f(a['b'][5])}|{f(a['b'][2])} .. {f(a['b'][3])}|\n" for a in L["areas"])
t += "\n## All uses\n|Use|Place|Attributes|\n|---|---|---|\n" + "".join(f"|{u['n']}|{', '.join(map(f, u['at']))}|{', '.join(f'{k} {v}' for k, v in u['attr'].items())}|\n" for u in L["uses"])
t += "\n## All marks (place, looks to x z)\n" + " · ".join(f"`{m['n']}` {', '.join(map(f, m['at']))} > {', '.join(map(f, m['look']))}" for m in L["marks"]) + "\n"
R.write_text(t)
