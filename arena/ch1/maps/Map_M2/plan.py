#!/usr/bin/env python3
"""plan.py : draws the map from above out of layout.json. plan.png = everything on the ground, plan_up.png = upstairs. Numbers in studs, north (the quay) is up"""
import json, math, sys
from pathlib import Path
from PIL import Image, ImageDraw, ImageFont

HERE = Path(__file__).resolve().parent
L = json.loads((HERE / "layout.json").read_text())
F = lambda s, b=False: ImageFont.truetype(f"/usr/share/fonts/truetype/dejavu/DejaVuSans{'-Bold' if b else ''}.ttf", s)
COL = {"asphalt": (74, 78, 84), "salt": (206, 210, 214), "saltheap": (236, 238, 240), "floor": (150, 156, 160), "quay": (128, 136, 144), "water": (24, 38, 52), "board": (168, 134, 92), "rack": (84, 104, 140), "sack": (214, 206, 180), "wood": (176, 138, 92), "goods": (186, 150, 104), "green": (86, 130, 96),
       "white": (244, 244, 244), "rust": (164, 100, 74), "petrol": (60, 104, 114), "pale": (190, 194, 186), "steel": (104, 110, 116), "cover": (118, 126, 134), "plinth": (120, 126, 130), "tin": (52, 58, 64), "brick": (92, 84, 80), "grate": (136, 142, 146), "plaster": (120, 112, 96), "dark": (40, 42, 46), "rubber": (54, 56, 58), "wire": (150, 90, 90), "far": (60, 64, 70), "door": (70, 140, 130), "rail": (180, 160, 80), "glass": (120, 190, 210)}


def draw(out, x0, x1, z0, z1, y0, y1, k, names, title, sheet):
    W, H = int((x1 - x0) * k), int((z1 - z0) * k)
    im = Image.new("RGB", (W, H), (16, 20, 26)); d = ImageDraw.Draw(im)
    P = lambda x, z: ((x - x0) * k, (z - z0) * k)
    boxes = []
    for b in L["blocks"]:
        if b.get("ghost") or b["n"].startswith(("Beam", "Roof", "FarBank", "Loft", "Light")) or b["n"].endswith(("Bar", "Post")): continue
        a = b["b"]; boxes.append((a[3], [(a[0], a[4]), (a[1], a[4]), (a[1], a[5]), (a[0], a[5])], b["look"], a[2], b["n"]))
    for w in L["wedges"]:
        a = w["b"]
        if w["n"] != "Gable" and w["look"]: boxes.append((a[3] - .5, [(a[0], a[4]), (a[1], a[4]), (a[1], a[5]), (a[0], a[5])], w["look"], a[2], w["n"]))
    turned = lambda x, z, w, h, yaw: [(x + p * w / 2 * math.cos(yaw) + q * h / 2 * math.sin(yaw), z - p * w / 2 * math.sin(yaw) + q * h / 2 * math.cos(yaw)) for p, q in ((-1, -1), (1, -1), (1, 1), (-1, 1))]
    for p in L["props"]:
        a, yaw = p["at"], math.radians(p["yaw"]); c, s = math.cos(yaw), math.sin(yaw)
        for x, y, z, w, h, l in L["stand"][p["m"]]["col"]: boxes.append((a[1] + (y + h / 2) * p["s"], turned(a[0] + (x * c + z * s) * p["s"], a[2] + (-x * s + z * c) * p["s"], w * p["s"], l * p["s"], yaw), L["stand"][p["m"]]["look"], a[1], p["n"]))
    for p in L["parts"]:
        if p["n"] in ("Board", "Belt"): m = p["cf"]; boxes.append((m[1] + (6 if p["n"] == "Belt" else 0), turned(m[0], m[2], p["s"][0], p["s"][2], math.atan2(m[5], m[11])), p["look"], m[1], p["n"]))
    for t in L["things"]:
        if t["a"].get("Kind") in ("door", "swing", "shutter"):
            for p in t["parts"][:1]: a = p["b"]; g = .35; boxes.append((a[3], [(a[0] - g, a[4] - g), (a[1] + g, a[4] - g), (a[1] + g, a[5] + g), (a[0] - g, a[5] + g)], "door", a[2], t["n"]))
    lamps = Image.new("RGBA", (W, H)); dl = ImageDraw.Draw(lamps)
    for top, poly, look, low, n in sorted(boxes, key=lambda b: b[0]):
        if low > y1 or top < y0: continue
        d.polygon([P(*q) for q in poly], fill=COL.get(look, (100, 100, 100)), outline=(30, 34, 38) if look not in ("salt", "floor", "quay", "asphalt", "water") else None)
    for h in L["heaps"]:
        if y0 <= 0: x, _, z = h["at"]; r = h["r"]; d.ellipse([P(x - r, z - r), P(x + r, z + r)], fill=COL["saltheap"], outline=(150, 154, 158)); d.text(P(x, z), h["n"], font=F(11), fill=(90, 94, 98), anchor="mm")
    for l in L["lamps"]:
        x, y, z = l["pos"]
        if l["lit"] and not l["flag"] and y0 <= y - 1 <= y1 + 9 and l["kind"] != "moon": r = l["lit"]; dl.ellipse([P(x - r, z - r), P(x + r, z + r)], fill=(255, 220, 120, 34), outline=(255, 214, 100, 190))
    im.paste(Image.alpha_composite(im.convert("RGBA"), lamps).convert("RGB")); d = ImageDraw.Draw(im)
    for n, w in L["paths"].items():
        if y0 <= 4 and n in names["paths"]: pts = [P(p[0], p[2]) for p in w["p"]]; d.line(pts, fill=(80, 200, 255), width=2); d.text((max(4, min(W - 60, pts[-1][0])), pts[-1][1] - 10), n, font=F(11), fill=(80, 200, 255))
    for a in L["areas"]:
        b = a["b"]
        if b[2] > y1 or b[3] < y0 or a["n"] in ("HALL", "BOARDS", "LOADER", "LANE1", "LANE2", "LANE3", "STAIRS") or (b[2] < 10) != (y0 < 10): continue
        d.rectangle([P(b[0], b[4]), P(b[1], b[5])], outline=(80, 220, 130), width=2); q = P(b[0], b[4]); d.text((q[0] + 4, q[1] + 3), a["n"], font=F(13, True), fill=(20, 120, 60), stroke_width=2, stroke_fill=(236, 244, 236))
    for m in L["marks"]:
        x, y, z = m["at"]
        if not (y0 - 1 <= y <= y1 + 1) or not (x0 < x < x1 and z0 < z < z1): continue
        q = P(x, z); a = math.atan2(m["look"][1] - z, m["look"][0] - x); n = m["n"]
        c = (240, 70, 50) if n.startswith(("M2_", "GOYO", "CONTA", "NEPHEW")) else (40, 120, 255) if n in ("PlayerStart", "FENCE", "RAMP", "LOCKER", "OFFICE", "CAGE", "QUAY") else (250, 190, 40)
        r = 4 if c[2] != 255 else 6
        d.line([q, (q[0] + 11 * math.cos(a), q[1] + 11 * math.sin(a))], fill=c, width=2); d.ellipse([q[0] - r, q[1] - r, q[0] + r, q[1] + r], fill=c, outline=(0, 0, 0))
        if names["marks"](n): d.text((q[0] + 7, q[1] - 6), n, font=F(10), fill=(255, 255, 255), stroke_width=2, stroke_fill=(20, 24, 30))
    for u in L["uses"]:
        x, y, z = u["at"]
        if y0 - 1 <= y <= y1 + 6 and (y > 17) == (y0 > 10): q = P(x, z); d.rectangle([q[0] - 4, q[1] - 4, q[0] + 4, q[1] + 4], fill=(220, 60, 200), outline=(255, 255, 255)); d.text((q[0] + 7, q[1] - 5), u["n"], font=F(10, True), fill=(255, 170, 250), stroke_width=2, stroke_fill=(20, 24, 30))
    q = (10, H - 26); d.rectangle([q[0], q[1], q[0] + 20 * k, q[1] + 6], fill=(255, 255, 255)); d.text((q[0] + 20 * k + 6, q[1] - 5), "20 studs = 6 m     green = Areas, red = men, blue = checkpoints, yellow = other marks, pink = Uses, yellow circle = seen in this light", font=F(12), fill=(230, 234, 238), stroke_width=2, stroke_fill=(16, 20, 26))
    d.text((10, 8), title, font=F(17, True), fill=(255, 255, 255), stroke_width=3, stroke_fill=(16, 20, 26)); im.save(HERE / out, optimize=True); print(out, im.size)


big = lambda n: not n.startswith(("Leave", "Cam", "FenceWalk")) and not (n.count("_") >= 2)
draw("plan.png", -48, 88, -80, 146, -1, 13, 6.4, {"paths": ("vanleave", "vanout", "carin"), "marks": big}, "Map_M2, the ground: road and yard 0, hall and quay 4", 1)
draw("plan_up.png", -38, 38, -48, 48, 15, 24, 9, {"paths": (), "marks": lambda n: True}, "Map_M2, upstairs 18", 2)
