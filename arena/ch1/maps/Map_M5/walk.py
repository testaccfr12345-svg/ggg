#!/usr/bin/env python3
"""walks through layout.json without an engine: a capsule 2 wide, 5 high, steps up to 1, on a grid of half a stud. All doors open. Says which marks and uses nobody reaches, how far the ways are, and draws top.png"""
import json, math, sys, heapq, pathlib
import numpy as np
from PIL import Image, ImageDraw, ImageFont
HERE = pathlib.Path(__file__).resolve().parent
L = json.load(open(HERE / "layout.json"))
VAN = "--van" in sys.argv        # the van stands in the gate
X0, X1, Z0, Z1, S = -35, 47, -80, 60, .5
xs, zs = np.arange(X0, X1 + S, S), np.arange(Z0, Z1 + S, S)
nx, nz = len(xs), len(zs)
R, STEP, HIGH = 1.0, 1.1, 5.0
solids = [b["b"] for b in L["boxes"] if not b.get("soft") and not b.get("far")]
if VAN: solids.append([14.6, 33.4, 0, 8.5, 19.8, 26.2])
ramps = [(s["x0"], s["x1"], *sorted((s["zLow"], s["zHigh"])), s["zLow"], s["zHigh"], s["y0"], s["y1"], "z") for s in L["slopes"]]
for s in L["stairs"]:
    a, b = sorted((s["low"], s["high"]))
    ramps.append((s["a0"], s["a1"], a, b, s["low"], s["high"], s["y0"], s["y1"], "z") if s["axis"] == "z" else (a, b, s["a0"], s["a1"], s["low"], s["high"], s["y0"], s["y1"], "x"))
XX, ZZ = np.meshgrid(xs, zs, indexing="ij")
layers = []                      # a height of the feet for every cell, one layer for every thing one can stand on
for b in solids:
    m = (XX >= b[0] - 1e-6) & (XX <= b[1] + 1e-6) & (ZZ >= b[4] - 1e-6) & (ZZ <= b[5] + 1e-6)
    if m.any(): layers.append(np.where(m, b[3], np.nan))
for x0, x1, z0, z1, lo, hi, y0, y1, ax in ramps:
    m = (XX >= x0) & (XX <= x1) & (ZZ >= z0) & (ZZ <= z1)
    t = ((ZZ if ax == "z" else XX) - lo) / (hi - lo)
    layers.append(np.where(m, y0 + t * (y1 - y0), np.nan))
free = []
for h in layers:
    ok = ~np.isnan(h); hh = np.nan_to_num(h, nan=-99)
    for b in solids:
        ok &= ~((XX + R > b[0] + .01) & (XX - R < b[1] - .01) & (ZZ + R > b[4] + .01) & (ZZ - R < b[5] - .01) & (hh + HIGH > b[2] + .01) & (hh + STEP < b[3] - .01))
    for w in L["playerwalls"]:
        b = w[1:]; ok &= ~((XX + R > b[0]) & (XX - R < b[1]) & (ZZ + R > b[4]) & (ZZ - R < b[5]) & (hh + HIGH > b[2]) & (hh < b[3]))
    free.append(ok)
node = [dict() for _ in range(nx * nz)]
for l, (h, ok) in enumerate(zip(layers, free)):
    for i, j in zip(*np.nonzero(ok)): node[i * nz + j][round(float(h[i, j]), 2)] = 1
def near(p, r=1.6):
    best = None
    for i in range(max(0, int((p[0] - r - X0) / S)), min(nx, int((p[0] + r - X0) / S) + 2)):
        for j in range(max(0, int((p[2] - r - Z0) / S)), min(nz, int((p[2] + r - Z0) / S) + 2)):
            for y in node[i * nz + j]:
                d = math.hypot(xs[i] - p[0], zs[j] - p[2]) + abs(y - p[1])
                if abs(y - p[1]) < 1.2 and d < r + .6 and (best is None or d < best[0]): best = (d, i, j, y)
    return best and best[1:]
def flood(start):
    s = near(start); dist = {s: 0.0}; prev = {}; q = [(0.0, s)]
    while q:
        d, n = heapq.heappop(q)
        if d > dist[n]: continue
        i, j, y = n
        for di, dj in ((1, 0), (-1, 0), (0, 1), (0, -1), (1, 1), (1, -1), (-1, 1), (-1, -1)):
            a, b = i + di, j + dj
            if 0 <= a < nx and 0 <= b < nz:
                for yy in node[a * nz + b]:
                    if abs(yy - y) <= STEP:
                        nd = d + S * math.hypot(di, dj); m = (a, b, yy)
                        if nd < dist.get(m, 1e9): dist[m] = nd; prev[m] = n; heapq.heappush(q, (nd, m))
    return dist, prev
marks = {m["name"]: m for m in L["marks"]}
bad = 0
ground, prev = flood(marks["NAIL"]["at"]); roof, _ = flood(marks["PipeTop"]["at"])
for m in L["marks"]:
    if m["name"].startswith("Cam"): continue
    p = list(m["at"])
    if m["attr"].get("Seat"): p[1] -= 1.6                 # beside the chair is enough
    n = near(p)
    ok = n and (n in ground or n in roof)
    off = n and math.hypot(xs[n[0]] - p[0], zs[n[1]] - p[2])
    if m["name"] == "SkylightDrop": ok = n is not None     # one falls onto it and walks down
    if not ok or off > (1.6 if m["attr"].get("Seat") else .6): bad += 1; print("NOT REACHED" if not ok else f"STANDS IN SOMETHING ({off:.1f})", m["name"], m["at"])
for u in L["uses"]:
    n = near(u["stand"])
    d = math.dist([u["stand"][0], u["stand"][1] + 4.5, u["stand"][2]], u["at"])
    if not n or not (n in ground or n in roof): bad += 1; print("USE NOT REACHED", u["name"])
    elif d > u["attr"].get("Reach", 6): bad += 1; print("USE TOO FAR", u["name"], round(d, 1))
# every free place that hangs together with nothing = a dead pocket on the floors
def way(a, b): 
    d, _ = flood(marks[a]["at"]); n = near(marks[b]["at"]); return round(d.get(n, 9999))
for a, b in [("NAIL", "InsideDoor"), ("NAIL", "PipeFoot"), ("InsideDoor", "EYES"), ("EYES", "CorridorIn"), ("CorridorIn", "SafeKneel"), ("BAG1", "Load"), ("Load", "ShortIn")]: print(f"way {a} > {b}: {way(a, b)} studs")
# who sees whom at the moment he comes there. Doors shut, but the one he came through
boxes = [b["b"] for b in L["boxes"] if not b.get("soft") and not b.get("far") and not b.get("nosight")]
def leaf(name):
    for m in L["moving"]:
        if m["name"] == name: p = m["parts"][0]; return [v for i in range(3) for v in (p["at"][i] - p["size"][i] / 2, p["at"][i] + p["size"][i] / 2)]
def clear(a, b, shut=()):
    for q in boxes + [leaf(n) for n in shut]:
        t0, t1 = 0.0, 1.0
        for i in range(3):
            v = b[i] - a[i]; lo, hi = q[2 * i], q[2 * i + 1]
            if abs(v) < 1e-9:
                if a[i] <= lo or a[i] >= hi: t0 = 2; break
            else:
                u, w = sorted(((lo - a[i]) / v, (hi - a[i]) / v)); t0, t1 = max(t0, u), min(t1, w)
                if t0 > t1: break
        if t0 <= t1 and t0 < 2: return False
    return True
def eye(n, h=4.5): p = marks[n]["at"]; return [p[0], p[1] + (3 if marks[n]["attr"].get("Seat") else h), p[2]]
def sees(man, you, half, shut=(), deep=2.8):
    m = marks[man]; e = eye(man); y = eye(you, deep)
    f = (m["look"][0] - e[0], m["look"][1] - e[2]); g = (y[0] - e[0], y[2] - e[2])
    a = abs(math.degrees(math.atan2(f[0] * g[1] - f[1] * g[0], f[0] * g[0] + f[1] * g[1])))
    return a < half and clear(e, y, shut)
SHUT = ["StoreDoor", "ShortDoor", "PaperDoor", "WestDoor", "PressDoor", "CorridorDoor", "BackDoor", "YardDoor"]
for man, you, but in [("M5_1", "NAIL", ()), ("M5_1", "Gate", ()), ("COUNTER_F", "InsideDoor", ("BackDoor",)), ("M5_2", "InsideDoor", ("BackDoor",)), ("M5_2", "SkylightDrop", ()), ("M5_3", "EYES", ("CorridorDoor",)), ("M5_4", "EYES", ("CorridorDoor",)), ("M5_4_1", "Niche", ()), ("M5_4_2", "Niche", ()), ("M5_5", "CorridorIn", ("PressDoor",)), ("M5_5_1", "CorridorIn", ("PressDoor",)), ("M5_6", "LAMP", ("StoreDoor",)), ("M5_7", "Load", ()), ("M5_8", "LAMP", ("StoreDoor", "PressDoor")), ("M5_9", "LAMP", ("StoreDoor",))]:
    print(f"{man} sees you at {you}:", "YES" if sees(man, you, 62, [d for d in SHUT if d not in but], 4.5) else "no", "/ crouched", "YES" if sees(man, you, 62, [d for d in SHUT if d not in but]) else "no")
for c in L["cameras"]:
    for u, h in [("EYES", 4.5), ("M5_3_1", 4.5), ("M5_4_2", 4.5)]:
        y = eye(u, h); d = math.dist(c["at"], y); a0 = math.atan2(c["look"][2] - c["at"][2], c["look"][0] - c["at"][0]); a = math.atan2(y[2] - c["at"][2], y[0] - c["at"][0])
        off = abs((math.degrees(a - a0) + 180) % 360 - 180); print(f"{c['id']} can see you at {u}:", "yes" if d < c["attr"]["Sees"] and off < c["attr"]["Sweep"] + c["attr"]["Half"] and clear(c["at"], y) else "no")
hb = next(u for u in L["uses"] if u["name"] == "box")["stand"]
print("cam1 can see you at the box:", clear(L["cameras"][0]["at"], [hb[0], hb[1] + 4.5, hb[2]]), "cam2:", clear(L["cameras"][1]["at"], [hb[0], hb[1] + 4.5, hb[2]]) and math.dist(L["cameras"][1]["at"], hb) < 34)
print("marks", len(L["marks"]), "uses", len(L["uses"]), "faults", bad)

# ===== the drawing =====
K, OX, OZ = 11, -36, -81
W, H = int((48 - OX) * K), int((60 - OZ) * K)
im = Image.new("RGB", (W + 330, H), (24, 28, 34)); d = ImageDraw.Draw(im)
def font(n):
    for f in ("/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf", "/usr/share/fonts/truetype/liberation/LiberationSans-Bold.ttf"):
        if pathlib.Path(f).exists(): return ImageFont.truetype(f, n)
    return ImageFont.load_default(n)
def R4(b): return [(b[0] - OX) * K, (b[4] - OZ) * K, (b[1] - OX) * K, (b[5] - OZ) * K]
def XY(p): return (p[0] - OX) * K, (p[2] - OZ) * K
for b in sorted(L["boxes"], key=lambda b: b["b"][3]):
    y0, y1 = b["b"][2:4]
    if b.get("far"): d.rectangle(R4(b["b"]), fill=(34, 39, 46)); continue
    if b["folder"] == "Ground" and b["b"][3] < 7: d.rectangle(R4(b["b"]), fill={"Asphalt": (52, 56, 62), "Slab": (66, 71, 78), "Dark": (30, 34, 40)}.get(b["look"], (84, 90, 97)))
for s in L["slopes"]: d.rectangle(R4([s["x0"], s["x1"], 0, 0, s["zHigh"], s["zLow"]]), fill=(58, 62, 69) if s["look"] == "Asphalt" else (70, 75, 82))
for s in L["stairs"]:
    a, b = sorted((s["low"], s["high"])); r = R4([s["a0"], s["a1"], 0, 0, a, b] if s["axis"] == "z" else [a, b, 0, 0, s["a0"], s["a1"]]); d.rectangle(r, fill=(120, 116, 104))
    for i in range(s["steps"]):
        t = i / s["steps"]
        if s["axis"] == "z": d.line([r[0], r[1] + t * (r[3] - r[1]), r[2], r[1] + t * (r[3] - r[1])], fill=(80, 78, 70))
        else: d.line([r[0] + t * (r[2] - r[0]), r[1], r[0] + t * (r[2] - r[0]), r[3]], fill=(80, 78, 70))
for b in L["boxes"]:
    y0, y1 = b["b"][2:4]
    if b.get("far") or b["folder"] == "Ground" or b.get("soft") or y0 > 13 or y1 < 2: continue
    if b["folder"] == "Buildings":
        cut = 3 if b["b"][4] > .9 else 9        # cut through the walls at eye height of the floor there
        if y0 <= cut < y1: d.rectangle(R4(b["b"]), fill=(206, 208, 204))
    else: d.rectangle(R4(b["b"]), fill=(116, 150, 120) if y1 - y0 < 4.3 else (150, 112, 84))
for m in L["moving"]:
    if m["attr"].get("Kind") in ("door", "slide") and m["name"] not in ("SafeDoor", "Skylight"):
        p = m["parts"][0]; x, z = p["at"][0], p["at"][2]; w, q = max(p["size"][0], .5) / 2, max(p["size"][2], .5) / 2
        d.rectangle(R4([x - w, x + w, 0, 0, z - q, z + q]), fill=(232, 120, 84))
d.rectangle(R4([-10.6, -5.4, 0, 0, -15.7, -8.3]), outline=(130, 190, 240), width=3)
v = L["van"]["at"]; d.rectangle(R4([v[0] - 4.2, v[0] + 4.2, 0, 0, v[2] - 9.4, v[2] + 9.4]), outline=(240, 240, 240), width=3); d.text(XY([v[0] - 3, 0, v[2]]), "VAN start", font=font(13), fill=(255, 255, 255))
d.rectangle(R4([14.6, 33.4, 0, 0, 18.8, 27.2]), outline=(240, 240, 240), width=2); d.text(XY([21.8, 0, 19.2]), "VAN bags", font=font(13), fill=(255, 255, 255))
for n, p in L["paths"].items():
    pts = [XY(q) for q in p["points"]]; d.line(pts, fill=(120, 170, 235), width=2)
x, z = XY([8, 0, -43]); d.ellipse([x - 9 * K, z - 9 * K, x + 9 * K, z + 9 * K], outline=(255, 222, 130), width=2); d.text((x - 24, z - 8), "LAMP", font=font(14), fill=(255, 222, 130))
for c in L["cameras"]:
    x, z = XY(c["at"]); a = math.atan2(c["look"][2] - c["at"][2], c["look"][0] - c["at"][0]); d.polygon([(x, z), (x + 60 * math.cos(a - .4), z + 60 * math.sin(a - .4)), (x + 60 * math.cos(a + .4), z + 60 * math.sin(a + .4))], outline=(240, 90, 90)); d.text((x + 6, z - 6), c["id"], font=font(12), fill=(240, 90, 90))
number, rows = 0, []
for m in L["marks"]:
    if m["name"].startswith("Cam"): continue
    x, z = XY(m["at"]); lx, lz = m["look"][0] - m["at"][0], m["look"][1] - m["at"][2]; n = math.hypot(lx, lz) or 1
    man = m["name"].startswith("M5_") or m["name"] in ("BIGMAN", "COUNTER_M", "COUNTER_F"); check = "checkpoint" in m["what"]
    c = (255, 96, 84) if man else (120, 226, 140) if check else (190, 200, 214)
    d.line([x, z, x + lx / n * 15, z + lz / n * 15], fill=c, width=2); d.ellipse([x - 4, z - 4, x + 4, z + 4], fill=c); number += 1
    if man or check: d.text((x + 6, z - 15), m["name"], font=font(12), fill=c, stroke_width=2, stroke_fill=(20, 22, 26))
    else: d.text((x + 5, z - 11), str(number), font=font(10), fill=c, stroke_width=2, stroke_fill=(20, 22, 26)); rows.append((number, m["name"]))
for u in L["uses"]:
    x, z = XY(u["at"]); d.rectangle([x - 4, z - 4, x + 4, z + 4], fill=(250, 214, 80))
for a in L["areas"]:
    b = a["b"]
    if a["name"] in ("LAMPLIGHT", "VANBACK", "ROOF", "PORCH"): continue
    d.text((R4(b)[0] + 8, R4(b)[1] + 6), a["name"], font=font(17), fill=(255, 255, 255), stroke_width=3, stroke_fill=(20, 22, 26))
y = 14
for t, c in [("Map_M5, top view", (255, 255, 255)), ("1 square stud = %d px" % K, (180, 186, 194)), ("red = man, green = checkpoint", (255, 255, 255)), ("yellow = use, orange = door", (250, 214, 80)), ("green box 3.2 high, brown taller", (170, 200, 172)), ("blue line = way of the van", (120, 170, 235)), ("blue frame = skylight (roof y 18)", (130, 190, 240))]:
    d.text((W + 14, y), t, font=font(14), fill=c); y += 22
y += 10
for n, t in rows: d.text((W + 14, y), f"{n}  {t}", font=font(13), fill=(200, 208, 218)); y += 18
im.save(HERE / "top.png", optimize=True)
sys.exit(1 if bad else 0)
