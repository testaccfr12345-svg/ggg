"""draws top.png: the plan of the church from above, out of the same numbers. make.py calls it"""
from pathlib import Path
from PIL import Image, ImageDraw, ImageFont

S, X0, X1, Z0, Z1 = 11, -32, 32, -86, 62  # points per stud, what is seen
COL = {"Lime": (214, 205, 184), "Ox": (150, 96, 84), "Stone": (150, 146, 138), "StoneWet": (110, 114, 120), "Tile": (74, 64, 60), "SlabWet": (62, 68, 78), "AsphaltWet": (40, 43, 50), "BrickGrey": (84, 84, 88), "Blue": (112, 128, 140), "Beam": (110, 84, 62), "Boards": (110, 84, 62)}


def draw(L):
    # the altar is up, the street is down
    P = lambda x, z: ((x - X0) * S, (z - Z0) * S)
    im = Image.new("RGB", ((X1 - X0) * S, (Z1 - Z0) * S), (20, 22, 26))
    d = ImageDraw.Draw(im)
    try:
        f, g = (ImageFont.truetype("/usr/share/fonts/truetype/dejavu/DejaVuSans.ttf", n) for n in (15, 12))
    except OSError:
        f = g = ImageFont.load_default()
    rect = lambda x0, x1, z0, z1, c, **k: d.rectangle([*P(min(x0, x1), min(z0, z1)), *P(max(x0, x1), max(z0, z1))], fill=c, **k)
    for b in L["blocks"]:
        if b[8] == "Ground":
            rect(b[1], b[2], b[5], b[6], COL.get(b[7], (70, 70, 74)))
    for s in L["stairs"]:
        for i in range(s[6]):
            z = s[2] + (s[3] - s[2]) * i / s[6]
            d.line([*P(s[0], z), *P(s[1], z)], fill=(190, 190, 196), width=2)
    for a in L["beams"]:
        if a["kind"] == "rainfloor":
            rect(a["a"][0], a["b"][0], (a["a"][2] + a["b"][2]) / 2 - 1.6, (a["a"][2] + a["b"][2]) / 2 + 1.6, (86, 104, 138))
    for b in L["blocks"]:
        if b[8] == "Buildings" and b[3] < 4.4 and b[4] > 1.2:
            rect(b[1], b[2], b[5], b[6], COL.get(b[7], (120, 120, 120)))
    for x, y, z in L["columns"]:
        rect(x - 1.35, x + 1.35, z - 1.35, z + 1.35, (232, 222, 196))
    for x, y, z, n in L["pews"]:
        rect(x - 5, x + 5, z - .9, z + 1.05, (134, 98, 68), outline=(40, 30, 24))
    half = {"Altar": (3.5, 1.4), "SideAltar": (1.5, 3.5), "CandleStand": (1.4, 3.8), "Confession": (1.7, 5.4), "Organ": (2.5, 2.4), "FoodShelf": (.9, 3), "Bucket": (.8, .8), "CoinBox": (.45, .45), "FloorCandle": (.4, .4), "Bench": (1, 2.9), "Tree": (2.7, 2.7), "Van": (9.2, 3.3), "Folder": (.6, .75), "Board": (2.2, .4)}
    for t in L["things"]:
        if t.get("kind") in half:
            a, b = half[t["kind"]]
            if t["kind"] in ("CandleStand", "Confession", "Bench"):
                a, b = b, a
            x, _, z = t["at"]
            rect(x - a, x + a, z - b, z + b, (150, 120, 60) if t["kind"] == "CandleStand" else (112, 122, 104), outline=(20, 20, 20))
            if t["kind"] not in ("Folder", "FloorCandle", "Bucket"):
                d.text(P(x - a + .2, z - .6), t["name"], font=g, fill=(255, 255, 255))
    for l in L["lamps"]:
        x, _, z = l["pos"]
        px, pz = P(x, z)
        d.ellipse([px - 7, pz - 7, px + 7, pz + 7], fill=tuple(l["color"]), outline=(0, 0, 0))
        d.text((px + 9, pz - 16), l["id"], font=f, fill=(255, 220, 120))
    for a in L["areas"]:
        n, x0, x1, z0, z1 = a[:5]
        d.rectangle([*P(x0, min(z0, z1)), *P(x1, max(z0, z1))], outline=(90, 210, 130), width=2)
        d.text((P(x0, 0)[0] + 4, P(0, max(z0, z1))[1] - 18), n, font=f, fill=(110, 230, 150))
    for m in L["marks"]:
        n, x, y, z, lx, lz, at = m[:7]
        if n.endswith("To"):
            continue
        k = max(.01, ((lx - x) ** 2 + (lz - z) ** 2) ** .5)
        px, pz = P(x, z)
        c = (120, 200, 255) if at.get("Camera") else (255, 120, 170) if n.startswith(("Elena", "Rosa")) else (255, 210, 70)
        d.line([px, pz, px + (lx - x) / k * 17, pz + (lz - z) / k * 17], fill=c, width=3)
        d.ellipse([px - 4, pz - 4, px + 4, pz + 4], fill=c)
        d.text((px + 6, pz + 2), n, font=g, fill=c)
    for u in L["uses"]:
        px, pz = P(u[1][0], u[1][2])
        d.rectangle([px - 5, pz - 5, px + 5, pz + 5], fill=(230, 90, 60))
        d.text((px - 10, pz - 20), u[0], font=f, fill=(255, 130, 100))
    im.quantize(64).save(Path(__file__).with_name("top.png"), optimize=True)
