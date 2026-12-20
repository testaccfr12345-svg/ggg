# Classic R6 shirt + pants templates (585x559) for the cartel Soldier. Drawn at 4x and scaled down for clean edges.
from PIL import Image, ImageDraw, ImageFilter
import math, random
S = 4
W, H = 585 * S, 559 * S
random.seed(7)
# template regions (x, y, w, h) in 1x pixels
T = dict(up=(231, 8, 128, 64), front=(231, 74, 128, 128), down=(231, 204, 128, 64), back=(427, 74, 128, 128), right=(165, 74, 64, 128), left=(361, 74, 64, 128))
RA = dict(up=(217, 289, 64, 64), l=(19, 355, 64, 128), back=(85, 355, 64, 128), r=(151, 355, 64, 128), front=(217, 355, 64, 128), down=(217, 485, 64, 64))
LA = dict(up=(308, 289, 64, 64), front=(308, 355, 64, 128), l=(374, 355, 64, 128), back=(440, 355, 64, 128), r=(506, 355, 64, 128), down=(308, 485, 64, 64))
def R(b): x, y, w, h = b; return (x * S, y * S, (x + w) * S, (y + h) * S)

BLACK = (18, 18, 22); GOLD = (201, 160, 62); GOLD2 = (150, 112, 38); RED = (122, 20, 26); WHITE = (226, 224, 216)
def baroque(img, box):
    # dark shirt with a gold ornament print: medallions + scroll arcs + little leaves, on a tilted grid
    d = ImageDraw.Draw(img)
    x0, y0, x1, y1 = box
    d.rectangle(box, fill=BLACK)
    step = 26 * S
    for gy in range(y0 - step, y1 + step, step):
        for gx in range(x0 - step, x1 + step, step):
            ox = gx + ((gy // step) % 2) * step // 2
            cx, cy = ox + step // 2, gy + step // 2
            r = 6 * S
            d.ellipse((cx - r, cy - r, cx + r, cy + r), outline=GOLD, width=int(1.2 * S))
            d.ellipse((cx - 2 * S, cy - 2 * S, cx + 2 * S, cy + 2 * S), fill=RED)
            for k in range(4):
                a = k * math.pi / 2 + math.pi / 4
                ex, ey = cx + math.cos(a) * 11 * S, cy + math.sin(a) * 11 * S
                d.arc((ex - 5 * S, ey - 5 * S, ex + 5 * S, ey + 5 * S), start=math.degrees(a) + 90, end=math.degrees(a) + 270, fill=GOLD2, width=int(1.1 * S))
                lx, ly = cx + math.cos(a + math.pi / 4) * 9 * S, cy + math.sin(a + math.pi / 4) * 9 * S
                d.ellipse((lx - 1.5 * S, ly - 1.5 * S, lx + 1.5 * S, ly + 1.5 * S), fill=GOLD)

def clip(img, box):
    m = Image.new("L", img.size, 0); ImageDraw.Draw(m).rectangle(box, fill=255); return m

shirt = Image.new("RGBA", (W, H), (0, 0, 0, 0))
pat = Image.new("RGBA", (W, H), (0, 0, 0, 0)); baroque(pat, (0, 0, W, H))
for b in list(T.values()) + list(RA.values()) + list(LA.values()):
    shirt.paste(pat.crop(R(b)), R(b)[:2])
d = ImageDraw.Draw(shirt)
# front: open collar, white tank top in the V, button placket, gold chain + medallion, chest pocket
fx, fy, fx1, fy1 = R(T["front"]); cx = (fx + fx1) // 2
d.polygon([(cx - 26 * S, fy), (cx + 26 * S, fy), (cx, fy + 52 * S)], fill=WHITE)              # tank top in the open V
d.line([(cx - 26 * S, fy), (cx, fy + 52 * S)], fill=(8, 8, 10), width=3 * S); d.line([(cx + 26 * S, fy), (cx, fy + 52 * S)], fill=(8, 8, 10), width=3 * S)
for side in (-1, 1):                                                                           # collar flaps
    d.polygon([(cx + side * 26 * S, fy), (cx + side * 44 * S, fy), (cx + side * 30 * S, fy + 22 * S), (cx + side * 14 * S, fy + 26 * S)], fill=(28, 28, 33), outline=GOLD2)
d.line([(cx, fy + 52 * S), (cx, fy1)], fill=(8, 8, 10), width=2 * S)                            # placket
for k in range(4): yy = fy + (62 + k * 18) * S; d.ellipse((cx - 3 * S, yy - 3 * S, cx + 3 * S, yy + 3 * S), fill=(200, 196, 186))
# gold chain + cross-free medallion (round "M" for the cartel), drawn over the tank top
pts = [(cx + math.cos(a) * 20 * S, fy + 6 * S + math.sin(a) * 34 * S) for a in [math.pi * (0.0 + i / 20) for i in range(21)]]
for i, p in enumerate(pts): d.ellipse((p[0] - 2.2 * S, p[1] - 2.2 * S, p[0] + 2.2 * S, p[1] + 2.2 * S), outline=GOLD, width=int(1.3 * S))
mx, my = cx, fy + 44 * S; d.ellipse((mx - 7 * S, my - 7 * S, mx + 7 * S, my + 7 * S), fill=GOLD, outline=GOLD2, width=S)
d.rectangle((fx + 76 * S, fy + 50 * S, fx + 104 * S, fy + 76 * S), outline=(40, 40, 46), width=2 * S)   # pocket
# shirt hem / bottom edge shadow on all torso faces
for b in ("front", "back", "left", "right"):   # shirt tucked in: the belt + gold buckle of the pants show below it
    x, y, x1, y1 = R(T[b]); d.rectangle((x, y1 - 24 * S, x1, y1), fill=(0, 0, 0, 0)); d.rectangle((x, y1 - 30 * S, x1, y1 - 24 * S), fill=(10, 10, 12))
# short sleeves: shirt on the top half of each arm, cuff, then transparent (skin shows) below
for A in (RA, LA):
    for k in ("front", "back", "l", "r"):
        x, y, x1, y1 = R(A[k]); cut = y + 54 * S
        d.rectangle((x, cut, x1, y1), fill=(0, 0, 0, 0))
        d.rectangle((x, cut - 7 * S, x1, cut), fill=(10, 10, 12)); d.line([(x, cut - 7 * S), (x1, cut - 7 * S)], fill=GOLD2, width=S)
    x, y, x1, y1 = R(A["down"]); d.rectangle((x, y, x1, y1), fill=(0, 0, 0, 0))
# a gold watch on the left wrist (body colour shows around it)
x, y, x1, y1 = R(LA["front"]); d.rectangle((x, y1 - 30 * S, x1, y1 - 22 * S), fill=GOLD)
for k in ("l", "r", "back"):
    x, y, x1, y1 = R(LA[k]); d.rectangle((x, y1 - 30 * S, x1, y1 - 22 * S), fill=GOLD)

# ---------------- pants: dark jeans, brown belt with a big gold buckle, tan work boots ----------------
pants = Image.new("RGBA", (W, H), (0, 0, 0, 0)); dp = ImageDraw.Draw(pants)
def denim(box):
    x, y, x1, y1 = box; dp.rectangle(box, fill=(30, 44, 74))
    for i in range(int((y1 - y) / (2 * S))):
        yy = y + i * 2 * S; c = 26 + random.randint(-5, 5)
        dp.line([(x, yy), (x1, yy)], fill=(c, c + 14, c + 42), width=S)
for b in list(T.values()) + list(RA.values()) + list(LA.values()): denim(R(b))
for b in ("front", "back", "left", "right"):                                                    # belt on the lower torso
    x, y, x1, y1 = R(T[b]); dp.rectangle((x, y1 - 26 * S, x1, y1 - 12 * S), fill=(58, 34, 18))
    for k in range(int((x1 - x) / (18 * S)) + 1): dp.rectangle((x + k * 18 * S + 6 * S, y1 - 30 * S, x + k * 18 * S + 10 * S, y1 - 8 * S), fill=(42, 62, 98))
x, y, x1, y1 = R(T["front"]); bc = (x + x1) // 2
dp.rounded_rectangle((bc - 16 * S, y1 - 30 * S, bc + 16 * S, y1 - 8 * S), radius=3 * S, fill=GOLD, outline=GOLD2, width=S)
dp.rectangle((bc - 9 * S, y1 - 24 * S, bc + 9 * S, y1 - 14 * S), fill=GOLD2)
dp.line([(bc, y1 - 8 * S), (bc, y1)], fill=(18, 26, 46), width=S)                                 # fly
for A in (RA, LA):
    for k in ("front", "back", "l", "r"):
        x, y, x1, y1 = R(A[k])
        dp.line([(x + 3 * S, y), (x + 3 * S, y1 - 34 * S)], fill=(150, 120, 60), width=S)       # stitched seam
        dp.rectangle((x, y1 - 34 * S, x1, y1), fill=(112, 70, 32))                                # boot
        dp.rectangle((x, y1 - 34 * S, x1, y1 - 30 * S), fill=(86, 52, 22))
        dp.rectangle((x, y1 - 6 * S, x1, y1), fill=(30, 22, 16))                                  # sole
        if k == "front":
            for j in range(4): yy = y1 - 30 * S + j * 6 * S; dp.line([(x + 22 * S, yy), (x + 42 * S, yy + 3 * S)], fill=(40, 28, 18), width=S)
    x, y, x1, y1 = R(A["down"]); dp.rectangle((x, y, x1, y1), fill=(30, 22, 16))
for name, img in (("SoldierShirt", shirt), ("SoldierPants", pants)):
    img.resize((585, 559), Image.LANCZOS).save(name + ".png")
print("ok")
