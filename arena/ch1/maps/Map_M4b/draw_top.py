#!/usr/bin/env python3
"""draws top.png out of layout.json: the van with its places (left), one round of the street and the bridge (right)"""
import json, math
from pathlib import Path
from PIL import Image, ImageDraw, ImageFont
H = Path(__file__).parent
D = json.loads((H / "layout.json").read_text())
F = lambda s: ImageFont.load_default(size=s)
im = Image.new("RGB", (1500, 900), (24, 28, 34)); d = ImageDraw.Draw(im)
COL = dict(House=(92, 88, 84), Window=(214, 170, 110), StallRoof=(110, 130, 140), StallTable=(120, 80, 70), RailDeck=(90, 110, 116), RailWall=(80, 86, 90), Fence=(150, 160, 160), Cinema=(150, 110, 90), Terrace=(110, 104, 96), Shed=(96, 104, 110), SideRoad=(70, 74, 78), AwningFolded=(206, 164, 62), Tower=(130, 130, 124), Wagon=(130, 96, 80), RailBank=(70, 64, 56), Bank=(80, 80, 78))
# ---- left: behind the van
s = 7.2; ox, oz = 250, 130
P = lambda x, z: (ox - x * s, oz + z * s)  # you look out of the back: +x is on the left of the picture
d.rectangle([P(16, -12), P(-16, 102)], fill=(46, 50, 56))
for z in range(-10, 100, 12): d.line([P(0, z), P(0, z + 6)], fill=(150, 150, 140), width=2)
d.rectangle([P(3.2, -8.9), P(-3.2, 9.2)], outline=(230, 230, 220), width=2); d.text(P(3, -11.6), "VAN, front up", font=F(13), fill=(230, 230, 220))
for x, z0, z1 in ((-2.28, -2.2, 7), (2.28, 2.55, 7.05)): d.rectangle([P(x + .72, z0), P(x - .72, z1)], fill=(96, 86, 70))
d.line([P(2.76, 8.9), P(4.6, 11)], fill=(230, 230, 220), width=2); d.line([P(-2.76, 8.9), P(-4.6, 11)], fill=(230, 230, 220), width=2)
for n, c in D["cars"].items():
    for g, w in ((c["near"], 3), (c["far"], 1)):
        z = 9.2 + g; x = c["lane"]; d.rectangle([P(x + 3, z), P(x - 3, z + 15.4)], outline=(236, 120, 80), width=w); d.text(P(x + 2.6, z + 6), n + (" near" if w == 3 else " far"), font=F(11), fill=(236, 150, 110))
for n, m in D["marks"].items():
    if -13 < m[2] < 9 and n in ("Gunner", "GunnerDeep", "Strap", "VanMiddle", "SitFloor", "BenchL", "BenchR", "VanDriver", "SeatPassenger", "VanIn"):
        x, y = P(m[0], m[2]); d.ellipse([x - 3, y - 3, x + 3, y + 3], fill=(120, 220, 255))
names = [("VanDriver", "SeatPassenger", "SeatMiddle"), ("BenchL BenchL2", "BenchR BenchR2", "SitFloor"), ("Gunner VAN BRIDGE", "GunnerDeep Strap", "VanIn VanMiddle")]
for i, t in enumerate(names): d.text((372, 90 + i * 17), " · ".join(t), font=F(11), fill=(120, 220, 255))
for g in (18, 70): y = P(0, 9.2 + g)[1]; d.line([(130, y), (370, y)], fill=(120, 130, 140)); d.text((374, y - 7), f"{g} studs behind the bumper", font=F(11), fill=(170, 180, 190))
# ---- right: the street
def pose(p, u):
    n = 60; x = z = 0; T = math.radians(p["turn"]); L = p["length"]
    for i in range(n):
        t = (i + .5) / n * u / L; h = T * t * t * (3 - 2 * t); x -= math.sin(h) * u / n; z -= math.cos(h) * u / n
    t = u / L; return x, z, T * t * t * (3 - 2 * t)
def draw(names, at, k):
    X, Z, A = at
    for name in names:
        p = D["pieces"][name]
        def W(u, x, dx=0, dz=0):
            px, pz, h = pose(p, u); lx, lz = x + dx, dz; qx, qz = px + lx * math.cos(h) + lz * math.sin(h), pz - lx * math.sin(h) + lz * math.cos(h)
            wx, wz = X + (qx * math.cos(A) + qz * math.sin(A)) * k, Z + (-qx * math.sin(A) + qz * math.cos(A)) * k
            return wx, wz
        for side, c in ((24.5, (66, 70, 76)), (16, (44, 47, 52))):
            d.polygon([W(u, side) for u in range(0, p["length"] + 1, 6)] + [W(u, -side) for u in range(p["length"], -1, -6)], fill=c)
        for b in p["boxes"]:
            kind, u, x, y, w, h, l, look, yaw = b
            if kind in COL: d.polygon([W(u, x, a * w / 2, c * l / 2) for a, c in ((-1, -1), (1, -1), (1, 1), (-1, 1))], fill=COL[kind], outline=(30, 34, 40))
        for q in p["lamps"]: x, y = W(q["u"], q["x"]); d.ellipse([x - 3, y - 3, x + 3, y + 3], fill=tuple(q["color"]))
        if p["kind"] == "bridge":
            for s_ in (-1, 1): d.line([W(0, s_ * 18.5), W(p["length"], s_ * 18.5)], fill=(120, 150, 154), width=2)
            for u in range(9, p["length"], 18): d.line([W(u, -18.5), W(u, 18.5)], fill=(80, 100, 104))
        x, y = W(p["length"] / 2, 0); d.text((x - 24, y - 8), name.upper(), font=F(14), fill=(255, 255, 255), stroke_width=2, stroke_fill=(0, 0, 0))
        e = pose(p, p["length"]); X, Z = X + (e[0] * math.cos(A) + e[1] * math.sin(A)) * k, Z + (-e[0] * math.sin(A) + e[1] * math.cos(A)) * k; A += e[2]
    return X, Z, A
draw(["Market", "BendA", "Rail", "BendB", "Salt"], (1440, 640, math.radians(62)), .88)
draw(["Head", "Span1", "Span2"], (1290, 840, math.radians(90)), .88)
d.text((620, 24), "One round of the street (876 studs, about 16 s). The next round every piece stands the other way: left becomes right.", font=F(13), fill=(200, 206, 212))
d.text((620, 44), "The van drives from right to left. White dots = lamps. The bridge below: Head, then Span1 to 4 as long as the flag says.", font=F(13), fill=(200, 206, 212))
im.quantize(96).save(H / "top.png", optimize=True)
