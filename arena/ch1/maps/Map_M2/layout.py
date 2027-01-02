#!/usr/bin/env python3
"""layout.py : the whole salt warehouse at the docks (Map_M2) as data. Writes layout.json (read by build/52_map_m2.lua) and src/shared/Look/Map_M2.lua (light).

Studs, y up, 10 studs = 3 m. x+ = east = RIGHT when you walk in. The way of the mission goes north = -z:
  DOCKROAD z 131..107 > SALTYARD 107..46 > RAMP (or the belt) > HALL z 45..-45 > upstairs > QUAY z -46..-76 > the van in the east.
Heights: road and yard 0, floor of the hall and quay 4 (sheds at a quay are built like that: level with the ships, a dock for the trucks), upstairs 18.
A box is always x0, x1, y0, y1, z0, z1.
"""
import json, math, sys
from pathlib import Path

HERE = Path(__file__).resolve().parent
CH1 = HERE.parents[1]
F, G, EAVE, RIDGE = 4, 18, 30, 35.2          # floor of the hall and quay, gallery, lower and upper edge of the roof

L = {"name": "Map_M2", "blocks": [], "wedges": [], "parts": [], "props": [], "things": [], "lamps": [], "marks": [], "areas": [], "uses": [], "paths": {}, "walls": [], "attrs": {}}

# ===== how things look while the map is grey (material, variant, colour). The finished look only changes this table
LOOKS = {
    "asphalt": ["Asphalt", "M1_AsphaltWet", [132, 134, 138]], "salt": ["Salt", "", [194, 188, 176]], "saltheap": ["Salt", "", [212, 204, 190]], "board": ["WoodPlanks", "HitCrate", [132, 108, 82]],
    "floor": ["Concrete", "M1_ConcreteDry", [158, 154, 146]], "quay": ["Concrete", "M1_ConcreteWet", [150, 154, 156]], "plinth": ["Concrete", "M1_ConcreteDry", [128, 126, 118]],
    "tin": ["CorrodedMetal", "HitRust", [138, 142, 134]], "tinin": ["Metal", "HitMetal", [104, 112, 108]], "roof": ["CorrodedMetal", "HitRust", [92, 90, 86]], "steel": ["CorrodedMetal", "HitRust", [112, 108, 100]],
    "grate": ["DiamondPlate", "", [108, 104, 94]], "rail": ["Metal", "HitMetal", [176, 146, 56]], "brick": ["Brick", "M1_BrickGrey", [150, 122, 108]], "plaster": ["Concrete", "M1_Plaster", [182, 170, 142]],
    "wood": ["WoodPlanks", "HitCrate", [150, 124, 92]], "sack": ["Fabric", "HitFabric", [196, 188, 170]], "rack": ["Metal", "HitMetal", [70, 88, 112]], "goods": ["Cardboard", "HitCardboard", [150, 122, 88]],
    "cover": ["Concrete", "HitConcrete", [132, 130, 124]], "door": ["Metal", "HitMetal", [88, 118, 108]], "dark": ["SmoothPlastic", "", [34, 38, 42]], "green": ["Metal", "HitMetal", [66, 96, 78]],
    "white": ["Metal", "HitMetal", [196, 200, 202]], "rust": ["CorrodedMetal", "HitRust", [140, 98, 76]], "petrol": ["Metal", "HitMetal", [54, 88, 96]], "pale": ["Metal", "HitMetal", [168, 172, 166]],
    "water": ["Glass", "", [6, 12, 18]], "rubber": ["Rubber", "", [34, 34, 36]], "wire": ["DiamondPlate", "", [128, 130, 126]], "glow": ["Neon", "", [255, 214, 150]], "glowcold": ["Neon", "", [214, 230, 255]],
    "glass": ["Glass", "", [120, 136, 138]], "red": ["Neon", "", [216, 60, 40]], "paper": ["SmoothPlastic", "", [214, 208, 190]], "far": ["CorrodedMetal", "HitRust", [70, 76, 84]],
}


def r3(v): return [round(float(x), 3) for x in v]


def box(n, x0, x1, y0, y1, z0, z1, look, to="Ground", solid=True, **o):
    """a box you see. solid = False: only to look at. o: a = attributes, tr = transparency, group = collision group, cast = shadow"""
    assert x1 > x0 and y1 > y0 and z1 > z0, (n, x0, x1, y0, y1, z0, z1)
    if look == "wire" and y1 - y0 > .5:
        for q in mesh_of(x0, x1, y0, y1, z0, z1): box(n + "Wire", *q, "steel", to, solid=False, cast=False)
        o["tr"] = 1
    L["blocks"].append({"n": n, "b": r3((x0, x1, y0, y1, z0, z1)), "look": look, "in": to, "solid": solid, **o})


def wall(n, axis, at, thick, a0, a1, y0, y1, look, holes=(), to="Buildings", **o):
    """a wall along x (axis 'x', at = its z) or along z (axis 'z', at = its x), from `at` to at + thick, with holes (a0, a1, y0, y1)"""
    cuts = sorted({a0, a1, *[h[0] for h in holes], *[h[1] for h in holes]})
    k = 0
    for p, q in zip(cuts, cuts[1:]):
        if q - p < 1e-6: continue
        free = sorted([(h[2], h[3]) for h in holes if h[0] <= p + 1e-6 and h[1] >= q - 1e-6])
        y = y0
        for s, e in free + [(y1, y1)]:
            if s - y > 1e-6:
                k += 1
                b = (p, q, y, s, at, at + thick) if axis == "x" else (at, at + thick, y, s, p, q)
                box(f"{n}{k}", *b, look, to, **o)
            y = max(y, e)


def wedge(n, x0, x1, y0, y1, z0, z1, up, look=None, to="Ground", **o):
    """a slope one walks on. up = side of its high edge: +x -x +z -z. Without a look it is invisible (steps stand in it)"""
    L["wedges"].append({"n": n, "b": r3((x0, x1, y0, y1, z0, z1)), "up": up, "look": look, "in": to, **o})


def steps(n, x0, x1, y0, y1, z0, z1, up, count, look, to="Ground"):
    wedge(n + "Ramp", x0, x1, y0, y1, z0, z1, up, mat=LOOKS[look][0], a={"Noise": 1.2} if look == "grate" else {"Surface": True})      # steel steps are open: eyes and bullets go through
    for i in range(count):
        h0, h1 = y0 + (y1 - y0) * i / count, y0 + (y1 - y0) * (i + 1) / count
        if up in "+x-x":
            w = (x1 - x0) / count
            a = x0 + w * i if up == "+x" else x1 - w * (i + 1)
            box(n, a, a + w, h0 if to != "Ground" else y0, h1, z0, z1, look, to, solid=False)
        else:
            w = (z1 - z0) / count
            a = z0 + w * i if up == "+z" else z1 - w * (i + 1)
            box(n, x0, x1, h0 if to != "Ground" else y0, h1, a, a + w, look, to, solid=False)


def cf(x, y, z, yaw=0., pitch=0., roll=0.):
    """CFrame.new(x, y, z) * Angles(0, yaw, 0) * Angles(pitch, 0, 0) * Angles(0, 0, roll) in degrees, as its 12 numbers"""
    a, b, c = map(math.radians, (yaw, pitch, roll))
    Y = [[math.cos(a), 0, math.sin(a)], [0, 1, 0], [-math.sin(a), 0, math.cos(a)]]
    X = [[1, 0, 0], [0, math.cos(b), -math.sin(b)], [0, math.sin(b), math.cos(b)]]
    Z = [[math.cos(c), -math.sin(c), 0], [math.sin(c), math.cos(c), 0], [0, 0, 1]]
    m = lambda p, q: [[sum(p[i][k] * q[k][j] for k in range(3)) for j in range(3)] for i in range(3)]
    R = m(m(Y, X), Z)
    return [round(float(v), 5) for v in (x, y, z, *R[0], *R[1], *R[2])]


def mesh_of(x0, x1, y0, y1, z0, z1, gap=.62, lines=2.1):
    """welded wire: thin upright bars and a few lines across, seen instead of a see-through plate (user, 2026-12-29: "fix this transparent wall")"""
    along = "x" if x1 - x0 > z1 - z0 else "z"
    a0, a1 = (x0, x1) if along == "x" else (z0, z1)
    c = (z0 + z1) / 2 if along == "x" else (x0 + x1) / 2
    out, n, m = [], max(2, round((a1 - a0) / gap) + 1), max(2, round((y1 - y0) / lines) + 1)
    for i in range(n):
        q = a0 + .03 + (a1 - a0 - .06) * i / (n - 1)
        out.append((q - .03, q + .03, y0, y1, c - .03, c + .03) if along == "x" else (c - .03, c + .03, y0, y1, q - .03, q + .03))
    for i in range(m):
        q = y0 + .04 + (y1 - y0 - .08) * i / (m - 1)
        out.append((a0, a1, q - .04, q + .04, c - .045, c + .045) if along == "x" else (c - .045, c + .045, q - .04, q + .04, a0, a1))
    return out


def part(n, size, at, look, to="Buildings", solid=False, **o):
    """a turned part. at = cf(...)"""
    L["parts"].append({"n": n, "s": r3(size), "cf": at, "look": look, "in": to, "solid": solid, **o})


def rail(n, axis, at, a0, a1, y, h=3.4, high=12):
    """handrail at the edge of a gallery: men and the player stop, bullets and eyes go through (SeeThrough). Over it a wall only for the player, so nobody jumps over it"""
    b = (a0, a1, y, y + h, at - .08, at + .08) if axis == "x" else (at - .08, at + .08, y, y + h, a0, a1)
    L["blocks"].append({"n": n, "b": r3(b), "look": "rail", "in": "Buildings", "solid": True, "group": "SeeThrough", "tr": 1, "ghost": True})
    for q in (h - .15, h * .5, .06):          # what one sees of it
        t = .15
        c = (a0, a1, y + q, y + q + t, at - .07, at + .07) if axis == "x" else (at - .07, at + .07, y + q, y + q + t, a0, a1)
        box(n + "Bar", *c, "rail", "Buildings", solid=False)
    m = max(2, int(math.ceil((a1 - a0) / 3.4)) + 1)
    for i in range(m):
        p = a0 + .07 + (a1 - a0 - .14) * i / (m - 1)
        c = (p - .07, p + .07, y, y + h - .15, at - .06, at + .06) if axis == "x" else (at - .06, at + .06, y, y + h - .15, p - .07, p + .07)
        box(n + "Post", *c, "rail", "Buildings", solid=False)
    if high: noway(*((a0, a1, y + h - 1, y + high, at - .25, at + .25) if axis == "x" else (at - .25, at + .25, y + h - 1, y + high, a0, a1)))


def noway(x0, x1, y0, y1, z0, z1): L["walls"].append(r3((x0, x1, y0, y1, z0, z1)))
def prop(m, x, y, z, yaw=0, s=1, n=None, **o): L["props"].append({"m": m, "at": r3((x, y, z)), "yaw": yaw, "s": s, "n": n or m, **o})
def mark(n, x, y, z, lx, lz, **a): L["marks"].append({"n": n, "at": r3((x, y, z)), "look": r3((lx, lz)), "a": a})
def area(n, x0, x1, y0, y1, z0, z1, **a): L["areas"].append({"n": n, "b": r3((x0, x1, y0, y1, z0, z1)), "a": a})
def use(n, x, y, z, **a): L["uses"].append({"n": n, "at": r3((x, y, z)), "a": a})
def path(n, pts, **a): L["paths"][n] = {"a": a, "p": [r3(p) for p in pts]}


def lamp(id, kind, x, y, z, color, bright, rng, angle, aim, zone, lit=None, flicker="no", shadow=0, flag=None, body=None):
    """a lamp. zone = the word of the director (`power Lane1, off` = flag dark_Lane1), lit = how far on the floor one is seen by it, flag = burns only with this flag"""
    L["lamps"].append({"id": id, "kind": kind, "pos": r3((x, y, z)), "color": color, "brightness": bright, "range": rng, "angle": angle, "aim": list(aim) if aim else False, "zone": zone, "lit": lit, "flicker": flicker, "shadow": shadow, "flag": flag, "body": body})


def thing(n, kind=None, pivot=None, to="Moving", parts=(), **a):
    """something that moves with a flag. parts = (name, box, look, options)"""
    if kind: a["Kind"] = kind
    parts = [q for p in parts for q in ([(p[0], p[1], p[2], dict(p[3] if len(p) > 3 else {}, tr=1))] + [("Bar", b, "steel", dict(p[3] if len(p) > 3 else {}, tr=0, solid=False)) for b in mesh_of(*p[1])] if p[2] == "wire" else [p])]
    L["things"].append({"n": n, "in": to, "a": a, "pivot": pivot, "parts": [{"n": p[0], "b": r3(p[1]), "look": p[2], **(p[3] if len(p) > 3 else {})} for p in parts]})


# ===== things that stand about: boxes one bumps into (x, y, z of the middle, w, h, d), material. The finished model (same name) is laid over them as soon as it is there
STAND = {
    "SaltPallet": ("sack", [(0, 1.6, 0, 4.1, 3.2, 3.45)]), "SaltTower": ("sack", [(0, 3.2, 0, 4.1, 6.4, 3.45)]), "PalletStack": ("wood", [(0, 1.6, 0, 4.05, 3.2, 3.4)]), "GunStack": ("wood", [(0, 1.62, 0, 5.1, 3.24, 3.9)]), "Cartons": ("goods", [(-1, 1.45, 0, 1.7, 2.9, 1.3), (1.05, 1.1, -.1, 2.3, 2.2, 1.5)]),
    "CartonWall": ("goods", [(0, 1.6, 0, 4.4, 3.2, 2.2)]), "NailCrate": ("wood", [(0, .24, 0, 4, .48, 3.34), (0, 1.17, 0, 4.7, 1.38, 1.85)]), "RackSacks": ("rack", [(0, 7.8, 0, 10.2, 8.4, 3.6), (2.6, 1.8, 0, 4.6, 3.6, 3.5)]),
    "RackBoxes": ("rack", [(0, 7.8, 0, 10.2, 8.4, 3.6), (-2.6, 1.8, 0, 4.6, 3.6, 3.5)]), "RackFull": ("rack", [(0, 6, 0, 10.2, 12, 3.6)]), "RackLow": ("rack", [(0, 5.9, 0, 10.2, 4.6, 3.6), (2.6, 1.8, 0, 4.6, 3.6, 3.5)]), "NoticeBoardStand": ("wood", [(0, 0, .1, 4.4, 3, .2)]), "Forklift": ("green", [(0, 2.0, 1.4, 3.6, 3.4, 5.6), (0, 5.2, .5, 3.1, 3.7, 3.9), (0, 3.6, -3.0, 2.0, 7, .7)]),
    "Loader": ("green", [(0, 3.2, 3.2, 6.6, 6.4, 9.0), (0, 7.8, 1.6, 5.0, 3.6, 4.8), (0, 2.6, -4.2, 5.4, 3.4, 6.0), (0, 1.9, -9.0, 7.8, 3.6, 3.6)]), "Truck": ("petrol", [(0, 5.9, 2.9, 8.6, 10.4, 15.6), (0, 4.4, -7.9, 8.0, 8.0, 5.6)]),
    "RosaVan": ("white", [(0, 2.18, 3.15, 6.2, .32, 11.1), (-3.16, 5.2, 3.2, .3, 5.8, 11), (3.16, 5.2, 3.2, .3, 5.8, 11), (0, 8.2, 1.5, 6, .4, 14), (0, 5.1, -2.34, 6.2, 5.7, .2), (0, 4.9, -4.4, 6.4, 6.4, 3.9), (0, 3.1, -7.6, 6.2, 3.6, 2.9), (0, 4.85, 8.74, 5.4, 5.4, .18)]),
    "ContPale": ("pale", [(0, 4.3, 0, 19.9, 8.6, 8.1)]), "ContRust": ("rust", [(0, 4.3, 0, 19.9, 8.6, 8.1)]), "ContPetrol": ("petrol", [(0, 4.3, 0, 19.9, 8.6, 8.1)]), "RoadBarrier": ("cover", [(0, 1.6, 0, 5.2, 3.2, 1.5)]), "CableDrum": ("wood", [(0, 1.7, 0, 4.9, 3.4, 3.8)]),
    "Drum": ("petrol", [(0, 1.45, 0, 1.5, 2.9, 1.5)]), "QuayCrane": ("rust", [(0, .5, 0, 4.4, 1, 4.4), (0, 4.6, 0, 1.6, 7.2, 1.6), (0, 9.8, .8, 3.6, 3, 4.4)]), "Bollard": ("dark", [(0, .85, 0, 1.6, 1.7, 1.6)]), "SteelDesk": ("steel", [(0, 1.45, 0, 6.2, 2.9, 2.95)]),
    "OfficeChair": ("dark", [(0, 1.0, 0, 1.7, 2.0, 1.7), (0, 2.9, -.95, 1.5, 1.4, .4)]), "Locker": ("petrol", [(0, 3.25, 0, 3.2, 6.5, 1.6)]), "FilingCabinet": ("steel", [(0, 2.3, 0, 1.6, 4.6, 2.3)]), "WorkBench": ("wood", [(0, 1.55, 0, 8, 3.1, 2.6)]), "GunRack": ("steel", [(0, 1.7, 0, 7, 3.4, .8)]),
    "LoadRamp": ("steel", []), "SackHeap": ("sack", [(0, 1.05, 0, 3.4, 2.1, 2.4)]), "RadioShelf": ("wood", [(0, 1.3, 0, 4.4, 2.6, 1.3), (0, 3.0, 0, 1.7, .8, .9)]), "Cot": ("wood", [(0, .9, 0, 2.6, 1.8, 6.6)]), "Bench": ("wood", [(0, .8, 0, 1.4, 1.6, 6)]), "HoistStack": ("wood", [(0, 3, 0, 4.1, 6, 4.0)]), "Skip": ("rust", [(0, 2, 0, 6.5, 4, 12.6)]),
}

# =====================================================================================================================
# GROUND
box("Road", -140, 140, -2, 0, 107, 131, "asphalt"); box("Apron", -9, 3, -2, 0, 131, 143, "asphalt")
box("YardSalt", -41, 41, -2, 0, 46, 107, "salt", a={"Noise": 1.33})
box("HallFloor", -36, 36, -2, F, -46, 46, "floor")
box("Quay", -64, 60, -9, F, -76, -46, "quay"); box("QuayRoad", 60, 262, -9, F, -76, -46, "asphalt")
box("Water", -330, 420, -6, -5, -420, -76, "water", solid=False)

# ===== THE HALL: 70 x 90 inside, 26 to the eaves. South wall: the only door and the hatch of the belt. North wall: the gate, straight at the end of lane 2
S_DOOR, S_HATCH, N_GATE, N_SMALL = (-12.25, -7.75, F, 11.55), (-31.5, -26.5, 10.9, 18.6), (-6, 6, F, 14), (-29.25, -24.75, F, 11.55)
box("PlinthS", -36, 36, 0, F, 46, 46.35, "plinth", "Buildings")
wall("WallS", "x", 45, 1, -36, 36, F, EAVE, "tin", [S_DOOR, S_HATCH]); wall("WallN", "x", -46, 1, -36, 36, F, EAVE, "tin", [N_GATE, N_SMALL])
wall("WallW", "z", -36, 1, -45, 45, F, EAVE, "tin"); wall("WallE", "z", 35, 1, -45, 45, F, EAVE, "tin")
for z in (-46, 45):                                                    # gables
    for s in (-1, 1): wedge("Gable", *((-36, 0) if s < 0 else (0, 36)), EAVE, RIDGE, z, z + 1, "+x" if s < 0 else "-x", "tin", "Buildings", tall=True)
SKY = [(-23.5, 14), (-23.5, -17), (-5, 21), (4.6, -36), (24, 6)]        # skylights 7.8 x 4.8: the moon falls through
slope, ang = math.hypot(36.8, RIDGE - EAVE), math.degrees(math.atan2(RIDGE - EAVE, 36.8))
Z = [-47, -28.2, -9.4, 9.4, 28.2, 47]
for s in (-1, 1):
    for k, (z0, z1) in enumerate(zip(Z, Z[1:])):
        holes = [(abs(x) / math.cos(math.radians(ang)) - 3.9, abs(x) / math.cos(math.radians(ang)) + 3.9, z - 2.4, z + 2.4) for x, z in SKY if (x < 0) == (s < 0) and z0 <= z < z1]
        cu = sorted({0, slope, *[h[0] for h in holes], *[h[1] for h in holes]})
        for u0, u1 in zip(cu, cu[1:]):
            zs = sorted({z0, z1, *[v for h in holes if h[0] < u1 - 1e-6 and h[1] > u0 + 1e-6 for v in (h[2], h[3])]})
            for a, b in zip(zs, zs[1:]):
                c = (u0 + u1) / 2; at = cf(s * c * math.cos(math.radians(ang)), RIDGE - c * math.sin(math.radians(ang)), (a + b) / 2, roll=-s * ang)
                if any(h[0] < u1 - 1e-6 and h[1] > u0 + 1e-6 and h[2] < b - 1e-6 and h[3] > a + 1e-6 for h in holes): part("Skylight", (u1 - u0, .12, b - a), at, "glass", "Buildings", tr=.6)
                else: part(f"Roof{'W' if s < 0 else 'E'}{k + 1}", (u1 - u0, .4, b - a), at, "roof", "Buildings", solid=True, a={"RoofPiece": f"{'W' if s < 0 else 'E'}{k + 1}"}, cast=True)
COL = 11.67
for z in (-30, -15, 0, 15, 30):                                        # frames: two rows of columns, beams over them
    for x in (-COL, COL): box("Column", x - .5, x + .5, F, 28, z - .5, z + .5, "steel", "Buildings")
    box("Beam", -35, 35, 27.6, 28.2, z - .25, z + .25, "steel", "Buildings", solid=False)
    for x in (-23.3, 0, 23.3): box("BeamPost", x - .12, x + .12, 28.2, 34.6 - abs(x) * .141, z - .12, z + .12, "steel", "Buildings", solid=False)

# ===== SALT INSIDE: the belt throws it through the hatch onto a heap. The second way in
wall("Bunker", "z", -23.6, .7, 32.5, 45, F, 9.2, "plinth")
wedge("SaltSlope", -35, -23.6, F, 11.2, 29, 41.5, "+z", "saltheap", a={"Noise": 1.33}); box("SaltTop", -35, -23.6, F, 11.2, 41.5, 45, "saltheap", a={"Noise": 1.33})

# ===== UPSTAIRS (18), a loop of 14 over the hall: iron stairs (near the lockers) > office > catwalk C > cage > catwalk S > catwalk W > far stairs (at the gate)
CX0, CX1, WX0, WX1, SZ0, SZ1 = 6.7, 11.3, -11.3, -6.7, 33.0, 37.6
box("DeckOffice", CX0, 35, 17.2, G, -45, -31, "grate", "Buildings"); box("DeckCage", 11.4, 35, 17.2, G, 19, 39, "grate", "Buildings")
box("CatwalkC", CX0, CX1, 17.5, G, -31, SZ1, "grate", "Buildings"); box("CatwalkS", WX0, CX0, 17.5, G, SZ0, SZ1, "grate", "Buildings"); box("CatwalkW", WX0, WX1, 17.5, G, -20, SZ0, "grate", "Buildings")
rail("RailC1", "z", CX0 + .1, -45, SZ0, G); rail("RailC2", "z", CX1 - .1, -31, 19, G); rail("RailS1", "x", SZ0 + .1, WX1, CX0, G); rail("RailS2", "x", SZ1 - .1, WX0, CX1, G)
rail("RailW1", "z", WX0 + .1, -20, SZ1, G); rail("RailW2", "z", WX1 - .1, -20, SZ0, G); rail("RailV", "x", -31.1, 11.3, 12.4, G)
def flight(n, along, x0, x1, z0, z1, y0, y1, up, count, look, sides):
    """stairs with handrails. sides = where a rail stands (x or z)"""
    steps(n, x0, x1, y0, y1, z0, z1, up, count, look, "Buildings")
    a0, a1 = (x0, x1) if along == "x" else (z0, z1); m = 4 if y1 - y0 < 5 else 8; fwd = up[0] == "+"
    for at in sides:
        for i in range(m):                                            # the solid part climbs in pieces
            p, q = a0 + (a1 - a0) * i / m, a0 + (a1 - a0) * (i + 1) / m; k = i if fwd else m - 1 - i
            r = (p, q, y0 + (y1 - y0) * k / m, y0 + (y1 - y0) * (k + 1) / m + 3.4, at - .08, at + .08) if along == "x" else (at - .08, at + .08, y0 + (y1 - y0) * k / m, y0 + (y1 - y0) * (k + 1) / m + 3.4, p, q)
            L["blocks"].append({"n": n + "Rail", "b": r3(r), "look": "rail", "in": "Buildings", "solid": True, "group": "SeeThrough", "tr": 1, "ghost": True})
        ln, an = math.hypot(a1 - a0, y1 - y0), math.degrees(math.atan2(y1 - y0, a1 - a0)) * (1 if fwd else -1)
        for h in (3.3, 1.7): part(n + "Bar", (ln, .15, .15) if along == "x" else (.15, .15, ln), cf((x0 + x1) / 2, (y0 + y1) / 2 + h, at, roll=an) if along == "x" else cf(at, (y0 + y1) / 2 + h, (z0 + z1) / 2, pitch=-an), "rail", "Buildings")
        noway(*((x0, x1, y0 + 3.4, y1 + 12, at - .25, at + .25) if along == "x" else (at - .25, at + .25, y0 + 3.4, y1 + 12, z0, z1)))
# iron stairs: foot in the east at the lockers, a landing (M2_6), then 10 up to the door of the office
AX0, AX1, OX = 12.4, 18.1, 18.2
flight("IronSteel", "z", AX0, AX1, -31, -20, 8, G, "-z", 14, "grate", (AX0 + .08, AX1 - .08)); box("IronLanding", AX0, AX1, F, 8, -20, -14.2, "plinth", "Buildings"); flight("IronLow", "x", AX1, 22.9, -20.0, -14.3, F, 8, "-x", 5, "plinth", (-19.92, -14.38))
rail("RailIron", "x", -14.3, AX0, AX1, 8); rail("RailIron2", "z", AX0 + .08, -20, -14.2, 8)
# far stairs: down to the north, the foot in the shadow west of the gate, behind a wire door that opens with his key
BX0, BX1 = -11.1, -6.3
flight("FarSteel", "z", BX0, BX1, -31, -20, 8, G, "+z", 14, "grate", (BX0 + .08, BX1 - .08)); box("FarLanding", BX0, BX1, F, 8, -36.4, -31, "plinth", "Buildings"); flight("FarLow", "x", -15.9, BX0, -36.3, -31.5, F, 8, "+x", 5, "plinth", (-36.2, -31.6))
rail("RailFar", "x", -36.3, BX0, BX1, 8); rail("RailFar2", "z", BX1 - .08, -36.4, -31, 8)

# ===== LOCKER: 14 x 16 in the corner under the office. In by the west door (crate 9 stands before it), out by the south door: there the stairs and their lamp
wall("LockerW", "z", 20.7, .6, -45, -28.7, F, 13, "plaster", [(-38, -33.5, F, 11.55)]); wall("LockerS", "x", -29.3, .6, 21.3, 35, F, 13, "plaster", [(23.5, 28, F, 11.55)])
box("LockerRoof", 20.7, 35, 13, 13.6, -45, -28.7, "plaster", "Buildings")

# ===== OFFICE 18 x 14 over the lockers, its window looks down at the hall: the one lit window. The nephew sits behind the thin wall, his other door goes to the stairs
wall("OfficeS", "x", -31.3, .5, OX, 35, G, 27.5, "plaster", [(21.5, 32.5, 20.6, 25)]); wall("OfficeW", "z", OX, .3, -45, -31.3, G, 27.5, "plaster", [(-35.9, -31.6, G, 25.55), (-43.9, -39.8, G, 25.2)])
wall("NephewS", "x", -36.4, .4, CX1, OX, G, 27.5, "plaster", [(11.9, 16.2, G, 25.55)]); wall("NephewW", "z", CX1, .4, -45, -36, G, 27.5, "plaster"); box("OfficeRoof", CX1, 35, 27.5, 28, -45, -30.8, "plaster", "Buildings")
box("OfficePane", 21.5, 32.5, 20.6, 25, -31.1, -31.0, "glass", "Buildings", tr=.6, group="SeeThrough")
for x in (25.1, 28.9): box("OfficeSash", x - .1, x + .1, 20.6, 25, -31.15, -30.95, "steel", "Buildings", solid=False)

# ===== CAGE: 24 x 20 behind wire over the entrance. Crates on three sides, one crate is missing: it stands down in the hall with new nails
CAGE1, CAGE2 = (20.4, 24.9), (33.1, 37.5)
for n, axis, at, a0, a1, holes in (("CageW", "z", 11.4, 19, 39, [CAGE1, CAGE2]), ("CageS", "x", 38.84, 11.4, 35, []), ("CageN", "x", 19, 11.4, 35, [])): wall(n, axis, at, .16, a0, a1, G, 27, "wire", [(h[0], h[1], G, 25.2) for h in holes], group="SeeThrough", tr=.55)
box("CageRoof", 11.4, 35, 27, 27.2, 19, 39, "wire", "Buildings", tr=.6, solid=False)
box("HoistBeam", 0.4, 11.4, 26.4, 27, 28.7, 29.3, "steel", "Buildings", solid=False); box("HoistChain", 2.4, 2.52, 13.2, 26.4, 28.94, 29.06, "dark", "Buildings", solid=False); box("HoistHook", 2.2, 2.7, 12.4, 13.2, 28.8, 29.2, "steel", "Buildings", solid=False)

# ===== RACKS: rows along the way, gaps set off against each other, so one has to cross. Lower places are half empty: crouched one looks through
def racks(x, side, zs, kinds):
    for i, z in enumerate(zs): prop(kinds[i % len(kinds)], x, F, z, 90 * side, to="Things")
racks(-33.1, 1, (23.5, 13.3, 3.1, -7.1, -17.3), ("RackSacks", "RackFull", "RackSacks"))
for x, s in ((-13.97, -1), (-9.37, 1)): racks(x, s, (25.9, 15.7, -3.1, -13.3), ("RackSacks", "RackBoxes") if s < 0 else ("RackBoxes", "RackBoxes", "RackSacks"))
for x, s in ((9.37, -1), (13.97, 1)): racks(x, s, (25.9,), ("RackBoxes",)); racks(x, s, (7.1, -3.1), ("RackLow",))      # low ones: over them one sees the lit window from the door
racks(33.1, -1, (23.5, 13.3, 3.1, -7.1), ("RackBoxes", "RackSacks"))
# lane 1: salt, moonlight, long and easy
for x, z, y in ((-18.3, 22.0, 4), (-28.7, 10, -6), (-18.3, -15.5, 8)): prop("SaltPallet", x, F, z, y)
prop("SaltTower", -24.4, F, -6.5, 5)      # stands in the middle: he goes past it on one side, you on the other
prop("PalletStack", -28.8, F, -16.5, 3); prop("SackHeap", -28.5, F, 25.0, 20); prop("SaltPallet", -22.2, F, -26.5, 86)
# lane 2: cartons and goods, the way of the forklift, at its end the light under the gate
prop("HoistStack", 4.6, F, 27.5, 0); prop("SaltPallet", -4.9, F, 16.5, 92); prop("CartonWall", 5.0, F, 5.2, 90); prop("SaltPallet", -4.9, F, -8, 86); prop("PalletStack", 4.9, F, -12.5, 94)
# lane 3: under the cage, then lamp, camera and man together
prop("SaltPallet", 18.7, F, 35.0, 90); prop("CartonWall", 18.2, F, 25.5, 90); prop("SaltPallet", 28.6, F, 17.5, 88); prop("CartonWall", 18.3, F, 8.0, 90); prop("SaltPallet", 28.6, F, -3.0, 94); prop("PalletStack", 18.4, F, -6.8, 90); prop("SaltPallet", 32.4, F, -19.5, 90)
# behind the door: two pallets, from there one sees all three lanes and nobody sees you
prop("SaltPallet", -15.2, F, 38.4, 3); prop("SaltPallet", -4.6, F, 37.4, -5); prop("Cartons", 12, F, 42.5, 0); prop("SaltPallet", 25, F, 41, 0); prop("SaltPallet", 31.6, F, 36, 90)
# north: crate 9 under the deck, the forklift, cover before the gate
prop("NailCrate", 12.8, F, -39.4, 0); prop("SaltPallet", 7.4, F, -35.4, 90); prop("Forklift", 1.2, F, -27.5, 28); prop("SaltPallet", -19.4, F, -39.6, 0); prop("CableDrum", -31.5, F, -31, 90); prop("Cartons", -33, F, -41.5, 90); prop("CartonWall", 18.6, F, -43.6, 0)
# LOCKER
for i, z in enumerate((-42.6, -39.3, -36.0)): prop("Locker", 34.0, F, z, -90, n=f"Locker{i + 1}")
prop("Bench", 28.6, F, -40.5, 0)
# CAGE: crates north, east and south. He keeps them dry up here; it did not help
prop("GunStack", 21.6, G, 21.8, 0, n="GunStack1"); prop("GunStack", 32.4, G, 28.0, 90, n="GunStack2"); prop("GunStack", 24.2, G, 36.0, 0, n="GunStack3"); prop("GunRack", 30.2, G, 20.0, 0); prop("WorkBench", 17.2, G, 37.4, 180, s=.8)
# OFFICE. He sits with his back to both doors. The desk stands free: opposite him one sees his face in the lamp and behind him the light under the nephew's door
prop("SteelDesk", 28.2, G, -37.2, -90); prop("OfficeChair", 23.9, G, -37.2, 90)
for i, x in enumerate((33.9, 32.2)): prop("FilingCabinet", x, G, -43.6, 0, n=f"FilingCabinet{i + 1}")
prop("RadioShelf", 12.4, G, -41.6, 90); prop("OfficeChair", 15.6, G, -43.2, 190, n="NephewChair")

# ===== RAMP: the dock before the only door, steel ramp for the loader, steps down to the switch
box("Dock", -18, -2, -1, F, 46.35, 51, "plinth"); steps("DockSteps", -22.2, -18, 0, F, 46.4, 50.4, "+x", 5, "plinth")
wedge("SteelRamp", -7.95, -2.05, 0, F, 51, 66.6, "-z", "steel", "Buildings"); box("DockRoof", -16.5, -3.5, 13.9, 14.2, 46, 52.5, "tin", "Buildings"); box("SwitchBox", -25.3, -23.7, 3.0, 5.4, 46, 46.5, "steel", "Buildings")

# ===== THE BELT: 40 long, from the hopper in the yard up to the hatch. Rubber is quiet, its boards hide a crouching man, but the moon is on it
BZ0, BZ1, BY0, BY1 = 46, 84, .9, 12.0
bl, ba = math.hypot(BZ1 - BZ0, BY1 - BY0), math.degrees(math.atan2(BY1 - BY0, BZ1 - BZ0))
wedge("BeltWalk", -31, -27, BY0, BY1, BZ0, BZ1, "-z", None, mat="Rubber", a={"Noise": .2})
part("Belt", (4, .3, bl), cf(-29, (BY0 + BY1) / 2 - .16, (BZ0 + BZ1) / 2, pitch=ba), "rubber")
for x in (-31.15, -26.85): part("BeltSide", (.3, 2.4, bl), cf(x, (BY0 + BY1) / 2 + .7, (BZ0 + BZ1) / 2, pitch=ba), "steel", solid=True)
for z in (56, 66, 76):
    y = BY1 - (z - BZ0) * (BY1 - BY0) / (BZ1 - BZ0)
    for x in (-31, -27): box("BeltLeg", x - .25, x + .25, 0, y - .3, z - .25, z + .25, "steel", "Buildings")
box("BeltIn", -31, -27, 11.6, 12, 43.4, 46, "rubber")
wedge("BeltFoot", -32.5, -25.5, 0, .9, 84, 87.5, "-z", "saltheap", a={"Noise": 1.33}); box("HopperL", -33.2, -31.4, 0, 3.6, 80, 88, "steel", "Buildings"); box("HopperR", -26.6, -24.8, 0, 3.6, 80, 88, "steel", "Buildings")

# ===== SALTYARD: six heaps, the loader, boards. The boards are quiet, the salt is not. Along the fence there is a free strip: the torch in the windscreen walks there
HEAPS = [("Heap1", -13.5, 93.2, 8.2, 6.6), ("Heap2", 11.8, 93.6, 8.4, 6.4), ("Heap3", -19.6, 75.0, 7.0, 6.2), ("Heap4", 4.2, 74.6, 8.2, 6.8), ("Heap5", 22.5, 59.0, 8.0, 6.6), ("Heap6", -31.5, 97.0, 6.6, 6.0)]
L["heaps"] = [{"n": n, "at": [x, 0, z], "r": r, "h": h} for n, x, z, r, h in HEAPS]
prop("Loader", 27.4, 0, 82.4, 14); prop("PalletStack", -12.6, 0, 65.4, 5); prop("SaltTower", -20.6, 0, 57.4, 4); prop("SaltPallet", 1.8, 0, 58.8, 88); prop("RoadBarrier", 12.4, 0, 53.4, 12); prop("SackHeap", 14.6, 0, 82.8, 30); prop("Drum", 37.6, 0, 58, 0); prop("Drum", 38.6, 0, 59.8, 0, n="Drum2"); prop("Skip", 33.8, 0, 50.4, 90)
def boards(pts, gaps=()):
    k = 0
    for (x0, z0), (x1, z1) in zip(pts, pts[1:]):
        n = max(1, round(math.hypot(x1 - x0, z1 - z0) / 6.2)); yaw = math.degrees(math.atan2(x1 - x0, z1 - z0))
        for i in range(n):
            k += 1; t = (i + .5) / n
            if k in gaps: continue
            part("Board", (2.6, .16, math.hypot(x1 - x0, z1 - z0) / n + .3), cf(x0 + (x1 - x0) * t, .08 + .004 * (i % 2), z0 + (z1 - z0) * t, yaw=yaw + (-1.6, 1.2, .5)[i % 3]), "board", "Ground", solid=True, a={"Noise": 0})
boards([(-2.0, 107.5), (-1.4, 90.0), (-8.2, 77.0), (-5.2, 67.0)])                                                    # way 1: GOYO shovels on it between heap 3 and 4
boards([(2.0, 104.6), (22.5, 104.0), (35.6, 92.0), (36.2, 70.0), (32.0, 53.6), (3.0, 54.6)], gaps=(9, 10))           # way 2: behind the loader, two boards are missing

# ===== edges of the yard and the road
box("YardWallW", -42, -41, 0, 14, 45, 107, "brick", "Buildings"); box("YardWallE", 41, 42, 0, 14, 45, 107, "brick", "Buildings"); box("YardNW", -41, -36, 0, 14, 45, 46, "brick", "Buildings"); box("YardNE", 36, 41, 0, 14, 45, 46, "brick", "Buildings")
CUT = (-4.3, .7)                                                         # where the fence is cut
W = dict(tr=.6, group="SeeThrough")
for x0, x1 in ((-40, -30), (-30, -20), (-20, -10), (-10, CUT[0]), (CUT[1], 10), (10, 20), (20, 30), (30, 40)): box("Fence", x0, x1, 0, 8.2, 106.92, 107.08, "wire", "Buildings", **W)
box("Fence", *CUT, 6.4, 8.2, 106.92, 107.08, "wire", "Buildings", **W)
for x in range(-40, 41, 10): box("FencePost", x - .13, x + .13, 0, 8.6, 106.87, 107.13, "steel", "Buildings", solid=False)
box("FenceEndW", -42, -40, 0, 14, 106.5, 107.5, "brick", "Buildings"); box("FenceEndE", 40, 42, 0, 14, 106.5, 107.5, "brick", "Buildings")
box("RoadWallW", -140, -9.6, 0, 11, 131, 132, "brick", "Buildings"); box("RoadWallE", 3.6, 140, 0, 11, 131, 132, "brick", "Buildings"); box("RoadNorthW", -140, -42, 0, 14, 106, 107, "brick", "Buildings"); box("RoadNorthE", 42, 140, 0, 14, 106, 107, "brick", "Buildings")
prop("ContRust", -13.7, 0, 142, 90, n="ContApronW"); prop("ContPetrol", 7.7, 0, 142, 90, n="ContApronE"); box("ApronEnd", -9.6, 3.6, 0, 11, 143, 144, "brick", "Buildings")
noway(-42, -31.6, 12, 34, 45, 46.4); noway(-41.4, -41, 8, 34, 46, 107); noway(41, 41.4, 8, 34, 46, 107); noway(-26.4, 42, 12, 34, 52.6, 53); noway(-31.5, -31.2, 6, 34, 46, 62); noway(-26.8, -26.5, 6, 34, 46, 62)
noway(-40, 40, 8.2, 30, 106.7, 107.3); noway(-30.4, -30, 0, 30, 107, 131); noway(30, 30.4, 0, 30, 107, 131); noway(-42, 42, 11, 30, 130.7, 131)

# ===== QUAY: the fight, 60 studs from the gate to the van. Two ways past the truck: 7 wide along the wall, 13 wide along the water
prop("Truck", 14.9, F, -57.6, -90)
prop("SaltPallet", -8.8, F, -52.4, 4, n="Qc1"); prop("SaltPallet", -1.4, F, -66.8, -8, n="Qc2"); prop("RoadBarrier", 8.4, F, -70.2, 80, n="Qc3"); prop("CartonWall", 33.0, F, -49.2, 90, n="Qc4"); prop("QuayCrane", 24.5, F, -69.8, 0)
prop("SaltPallet", 33.4, F, -60.4, 84, n="Qc5"); prop("PalletStack", 41.6, F, -51.2, 0, n="Qc6"); prop("RoadBarrier", 38.8, F, -70.6, 84, n="Qc7"); prop("CableDrum", 48.6, F, -59.6, 0, n="Qc8"); prop("ContRust", 50.6, F, -71.2, 0, n="ContQuayE")
prop("ContPale", -29, F, -69.8, 4, n="ContQuayW"); prop("ContPetrol", -39, F, -56, 90, n="ContQuayFar"); prop("SaltPallet", -20.6, F, -49.6, 0, n="Qc0"); prop("SaltPallet", -16.4, F, -49.8, 4, n="Qc01")
for i, x in enumerate((-44, -14, 2.5, 17, 31, 45, 92, 122, 152)): prop("Bollard", x, F, -74.2, 0, n=f"Bollard{i + 1}")
box("QuayEdge", -64, 262, F, F + .7, -76, -75.2, "plinth"); box("QuayWallW", -45, -44, F, 14, -76, -46, "brick", "Buildings")
noway(-64, 84, F, 30, -76.4, -76); noway(82, 82.4, F, 30, -76, -46); noway(36, 84, F, 30, -46.3, -45.9)
# neighbours, only to look at
box("NeighbourE", 42, 100, 0, 34, -44, 104, "far", "Buildings"); box("NeighbourE2", 104, 170, 0, 26, -46, -20, "far", "Buildings"); box("NeighbourE3", 176, 262, 0, 30, -46, -22, "far", "Buildings"); box("NeighbourE4", 36, 100, 0, 34, -46, -44, "far", "Buildings"); box("NeighbourW", -96, -46, 0, 24, -44, 104, "far", "Buildings")
box("ShipHull", -230, -66, -6, 22, -112, -80, "far", "Buildings", solid=False); box("ShipBridge", -214, -184, 22, 48, -110, -82, "far", "Buildings", solid=False)
box("FarBank", -330, 420, -5, 9, -420, -400, "far", "Buildings", solid=False)
# the empty crossing at the end of the quay road: the red light of the film
box("LightPost", 233.8, 234.2, F, 20, -50.2, -49.8, "steel", "Buildings", solid=False); box("LightArm", 233.8, 234.2, 19.4, 19.8, -62, -50, "steel", "Buildings", solid=False); box("LightBox", 233.4, 234.4, 15.4, 19.2, -61.6, -60.4, "dark", "Buildings", solid=False); box("LightRed", 233.3, 233.42, 18.0, 18.9, -61.45, -60.55, "red", "Buildings", solid=False)

# =====================================================================================================================
# THINGS THAT MOVE (attributes: head of src/client/Props.client.lua)
NS = {"solid": False}
def leaf(n, flag, hinge, x0, x1, y0, y1, z0, z1, angle, look="door", **a):
    """a door, shut. hinge = (x, y, z)"""
    thing(n, "door", [*hinge], parts=[("Leaf", (x0, x1, y0, y1, z0, z1), look)], Flag=flag, Angle=angle, Seconds=a.pop("Seconds", .8), Sound=a.pop("Sound", "door_open"), SoundShut="door_shut", **a)
thing("FenceFlap", "swing", [CUT[0], 0, 107], parts=[("Wire", (*CUT, 0, 6.4, 106.93, 107.07), "wire", W)], Flag="fence", Angle=78, Sound="gate_creak")
leaf("RampDoor", "rampdoor", (S_DOOR[0], F, 45.5), S_DOOR[0], S_DOOR[1], F, S_DOOR[3], 45.35, 45.65, 96)
leaf("LockerDoorW", "lockerW", (21, F, -38), 20.85, 21.15, F, 11.5, -38, -33.5, 100); leaf("LockerDoorS", "lockerS", (28, F, -29), 23.5, 28, F, 11.5, -29.15, -28.85, 96)
leaf("OfficeDoor", "office", (OX + .15, G, -31.6), OX, OX + .3, G, 25.5, -35.9, -31.6, -96); leaf("NephewDoor", "nephew", (OX + .15, G, -43.9), OX, OX + .3, G + .55, 25.2, -43.9, -39.8, -94, "plaster"); leaf("NephewStairs", "nephewout", (11.9, G, -36.2), 11.9, 16.2, G, 25.5, -36.35, -36.05, 96)
leaf("CageDoor1", "cage", (11.48, G, CAGE1[0]), 11.4, 11.56, G, 25.1, *CAGE1, 96, "wire", Sound="gate_creak"); leaf("CageDoor2", "cage", (11.48, G, CAGE2[1]), 11.4, 11.56, G, 25.1, *CAGE2, -96, "wire", Sound="gate_creak")
leaf("FarDoor", "cage", (-15.9, F, -36.2), -15.98, -15.82, F, 11.4, -36.2, -31.6, -96, "wire", Sound="gate_creak"); noway(-16.1, -15.7, 11.4, 18, -36.4, -31.4)
leaf("SmallDoor", "smalldoor", (N_SMALL[0], F, -45.5), N_SMALL[0], N_SMALL[1], F, 11.5, -45.65, -45.35, -96)      # after a loud hall the two from the truck come in here. You do not get out by it before the gate is open
thing("SmallDoorStop", None, [-27, F, -45], parts=[("Stop", (N_SMALL[0], N_SMALL[1], F, 14, -45.3, -44.9), "dark", {"tr": 1, "group": "PlayerWall"})], Flag="gate", On="open")
thing("QuayGate", "shutter", [0, F, -45.5], parts=[("Slat", (N_GATE[0], N_GATE[1], F + .9 + i * .5, F + .9 + i * .5 + .48, -45.6, -45.4), "steel") for i in range(18)], Flag="gate", Open=9.1, Top=14.2, Seconds=3.2, Sound="shutter_up")
thing("MainSwitch", "lever", [8.4, 9.0, -44.6], parts=[("Arm", (8.25, 8.55, 9.0, 10.4, -44.75, -44.45), "red", NS)], Flag="power_all", Open=[150, 0, 0], Sound="lever"); box("MainSwitchBox", 7.5, 9.3, 7.4, 10.8, -45, -44.7, "steel", "Buildings", solid=False)
thing("NailLid", "door", [12.8, F + 1.87, -40.3], parts=[("Lid", (10.43, 15.17, F + 1.72, F + 2.0, -40.35, -38.45), "wood", NS)], Flag="crate", Open=[-104, 0, 0], Seconds=.7, Sound="crate_open")
LS = (8.9, 15.6, -17.4)                                                   # the lamp of the stairs hangs under catwalk C: when it breaks he walks round the landing to it, his back to the steps
LANES = [("lane1", -23.6, 15.2, 3.0), ("lane2", -.6, 15.2, -2.0), ("lane3", 23.6, 15.2, 1.0)]
def hanging(id, x, y, z, top, cord):
    ps = [("Shade", (x - 1.1, x + 1.1, y + .1, y + .8, z - 1.1, z + 1.1), "steel", NS), ("Glass", (x - .4, x + .4, y - .25, y + .15, z - .4, z + .4), "glow", NS), ("Wire", (x - .05, x + .05, y + .8, top, z - .05, z + .05), "dark", NS)]
    if cord: ps += [("Cord", (x + .75, x + .81, F + 5.0, y + .2, z - .03, z + .03), "paper", NS), ("Knob", (x + .68, x + .88, F + 4.8, F + 5.05, z - .1, z + .1), "wood", NS)]
    thing("Hang_" + id, "lamp", [x, y, z], to="Props", parts=ps, Id=id)
for id, x, y, z in LANES: hanging(id, x, y, z, 27.6, True)
hanging("stairs", *LS, 17.5, False); hanging("ramp", -10, 12.6, 49, 13.9, False)
thing("CamLane3", None, [27, 12.4, -28.3], to="Props", parts=[("Foot", (26.8, 27.2, 12.2, 13.2, -28.7, -28.2), "steel", NS), ("Head", (26.75, 27.25, 12.1, 12.6, -28.2, -26.9), "white", {"solid": False, "headto": [25, 5, 12]})], GuardCamera="lane3cam", Sweep=26, Turn=12, Wait=2.0, Sees=58, Half=24, K=.9, Group="hall")
thing("SilentPistol", "item", [33.4, F + 4, -36.9], to="Props", parts=[("Gun", (33.0, 33.2, F + 3.6, F + 4.4, -37.3, -36.3), "dark", NS), ("Tag", (32.98, 33.1, F + 3.2, F + 3.6, -36.7, -36.4), "paper", NS)], Id="pistol")
thing("BootsSign", None, [20.6, F + 5, -39.6], to="Props", parts=[("Paper", (20.56, 20.7, F + 4.2, F + 5.8, -40.2, -39.0), "paper", NS)])
# on the desk (top 20.9): lamp, phone with answering machine, tray with the envelope, the list, Tito's phone when you put it down; beside it the grey case
DT = G + 2.92
thing("DeskLamp", None, [28.8, DT, -34.9], to="Props", parts=[("Lamp", (28.6, 29.0, DT, DT + 1.7, -35.1, -34.7), "dark", NS), ("Glow", (28.0, 28.5, DT + 1.45, DT + 1.6, -35.15, -34.65), "glow", NS)])
thing("DeskPhone", None, [28.8, DT, -39.4], to="Props", parts=[("Phone", (28.3, 29.3, DT, DT + .4, -39.9, -38.9), "dark", NS), ("Machine", (28.4, 29.2, DT, DT + .25, -38.7, -38.3), "steel", NS)]); thing("Tray", None, [29.0, DT, -36.8], to="Props", parts=[("Tray", (28.4, 29.6, DT, DT + .12, -37.6, -36.0), "steel", NS)])
thing("Envelope", "item", [29.0, DT + .1, -36.8], to="Props", parts=[("Paper", (28.6, 29.4, DT + .13, DT + .2, -37.4, -36.2), "paper", NS)], Id="envelope"); thing("CrateList", None, [27.4, DT, -37.2], to="Props", parts=[("Paper", (26.9, 27.8, DT, DT + .03, -37.8, -36.6), "paper", NS)])
thing("TitoPhone", "show", [27.6, DT, -39.0], parts=[("Phone", (27.4, 27.75, DT, DT + .06, -39.4, -38.7), "dark", NS)], Flag="put_down")
thing("GreyCase", "hide", [26.6, G, -44.0], parts=[("Case", (25.7, 27.5, G, G + 1.1, -44.6, -43.4), "steel", NS)], Flag="case"); thing("GreyCaseOpen", "show", [28.2, DT, -38.0], parts=[("Case", (27.3, 29.1, DT + .2, DT + .7, -38.7, -37.3), "steel", NS)], Flag="case")
thing("WallClock", None, [34.8, 24.6, -38.2], to="Props", parts=[("Clock", (34.7, 34.95, 24, 25.2, -38.8, -37.6), "white", NS)]); prop("NoticeBoardStand", 34.9, 22.8, -34.2, -90, n="NoticeBoard")
thing("CleanAK", "item", [30.2, G + 2.5, 20.4], to="Props", parts=[("Gun", (28.8, 31.6, G + 2.3, G + 2.7, 20.35, 20.55), "dark", NS)], Id="ak")
CH = [("charge1", 21.6, G + 1.9, 23.8, 0, 1), ("charge2", 30.4, G + 1.9, 28.0, -1, 0), ("charge3", 24.2, G + 1.9, 34.0, 0, -1)]
for n, x, y, z, dx, dz in CH:
    w = (.5, .12) if dx == 0 else (.12, .5)
    thing(n[0].upper() + n[1:], "show", [x, y, z], parts=[("Block", (x - w[0], x + w[0], y - .35, y + .35, z - w[1], z + w[1]), "dark", NS), ("Led", (x - .06 + dx * .14, x + .06 + dx * .14, y + .1, y + .22, z - .06 + dz * .14, z + .06 + dz * .14), "red", NS)], Flag=n)
# vehicles: the van hides between two containers with its nose to the fence; at the end it waits on the quay with its back doors to you
prop("RosaVan", -3, 0, 130.6, 0, n="Van", to="Moving", vehicle=True)

# =====================================================================================================================
# LIGHT, first simple version (warm = their place, greenish tube = empty way, cold = you can be seen)
WARM, TUBE, COLD, MOON, BULB = [255, 214, 168], [222, 255, 232], [208, 224, 255], [170, 190, 230], [255, 206, 150]
D = (0, -1, 0)
lamp("ramp", "barn", -10, 12.4, 49, WARM, 5, 32, 124, (0, -.96, .28), "ramp", 10.5, shadow=1)
for id, x, y, z in LANES: lamp(id, "bulb", x, y - .3, z, BULB, 4.2, 34, 118, D, id, 10.5, shadow=1)
lamp("stairs", "bulb", LS[0], LS[1] - .3, LS[2], BULB, 4.4, 34, 128, D, "stairs", 11.5, shadow=1)
lamp("locker", "tube", 28, 12.6, -37, TUBE, 2.4, 22, 150, D, "locker", 9)
lamp("desk", "desk", 28.25, DT + 1.4, -34.95, BULB, 3.4, 16, 126, (-.05, -.92, -.4), "office", 6, shadow=1); lamp("office", "bulb", 25.5, 26.6, -38, BULB, 1.8, 28, 0, None, "office", 10); lamp("nephew", "bulb", 14.2, 26.4, -40.6, WARM, 2.2, 20, 0, None, "nephew", 0)
lamp("cage", "tube", 23, 26.4, 29, TUBE, 2.8, 30, 150, D, "cage", 11)
lamp("loader", "head", 23.6, 8.8, 76.6, COLD, 4.4, 46, 78, (-.72, -.5, .1), "loader", None, shadow=1); lamp("road", "cobra", -26, 20.9, 111, [255, 206, 150], 4.2, 46, 92, (0, -1, .1), "road", 18)
lamp("quay1", "flood", -9, 22, -46.6, COLD, 3.4, 58, 100, (.12, -.8, -.58), "quay", 20, shadow=2); lamp("quay2", "flood", 34, 22, -46.6, COLD, 3.2, 58, 100, (.1, -.8, -.6), "quay", 20, shadow=1); lamp("truck", "head", 3.4, 8.4, -57.6, WARM, 2.6, 26, 110, (-.75, -.66, .1), "truck", 8)
for i, (x, z) in enumerate(((-23.6, 20), (0, 12), (-23.6, -14), (0, -13), (0, -35), (24, -14))): lamp(f"big{i + 1}", "high", x, 26.8, z, COLD, 4.6, 52, 116, D, "big", 17, flag="power_all", shadow=1 if i in (3, 4) else 0)
for i, (x, z) in enumerate(SKY[:4]): lamp(f"moon{i + 1}", "moon", x, RIDGE - abs(x) * .141 - .8, z, MOON, 2.2, 40, 34, D, "moon", 0)

# =====================================================================================================================
# PLACES. y = where the feet stand
area("DOCKROAD", -30, 30, 0, 9, 107.4, 130.8); area("SALTYARD", -40.5, 40.5, 0, 9, 46.5, 105.6); area("RAMP", -26.5, -1.5, 0, 12, 46.5, 66.8); area("RAMP", -31, -27, 5, 16, 46, 68)      # the upper half of the belt counts as RAMP too
area("HALL", -35, 35, F, 16.5, -45, 44.8); area("LOCKER", 21.4, 35, F, 12.5, -44.9, -29.4); area("STAIRS", AX0, 22.9, F, 18, -31, -14.2); area("STAIRTOP", CX0, 18.1, G, 27, -35.9, -31); area("GALLERY", CX0, CX1, G, 27, -31, SZ1); area("GALLERY", WX0, CX0, G, 27, SZ0, SZ1); area("GALLERY", WX0, WX1, G, 27, -20, SZ0)
area("OFFICE", 18.6, 35, G, 27, -44.9, -31.5); area("CAGE", 11.7, 35, G, 27, 19.2, 38.8); area("LOOKOUT", WX0, WX1, G, 27, -20, 14); area("GATE", -7, 7, F, 14, -45.9, -38); area("QUAY", -44, 58, F, 14, -75.9, -46.6); area("VAN", 52, 61, F, 14, -68, -51)
area("RADIO", 5, 23, F, 27, -45, -14, Quiet=.4)      # the nephew's radio covers steps on the iron
area("LANE1", -31.3, -15.8, F, 16, -20, 29); area("LANE2", -7.5, 7.5, F, 16, -20, 31); area("LANE3", 15.8, 31.3, F, 16, -13, 31); area("BOARDS", -10, 1, 0, 6, 66, 107); area("LOADER", 28, 40, 0, 9, 52, 104)
# the player: start and checkpoints
mark("PlayerStart", 2.6, 0, 118.5, -4, 60); mark("FENCE", -1.6, 0, 111.4, -6, 60); mark("RAMP", -12.4, 0, 69.4, -10, 46); mark("LOCKER", 23.2, F, -35.6, 30, -38); mark("OFFICE", 9, G, -34, 17, -34); mark("CAGE", 9, G, 27.0, 20, 28); mark("QUAY", -3.4, F, -41.6, 6, -60); mark("HALLIN", -10, F, 42.3, -10, 20); mark("VAN", 57.0, F, -60, 70, -60)
# people of the road and the yard
mark("VanSeat", -1.4, 0, 126.9, -6, 60); mark("VanOut", 2.4, 0, 126.0, -4, 60); mark("FenceWalk1", 24, 0, 104.4, 0, 104.4); mark("FenceWalk2", 1.5, 0, 104.4, -4, 122); mark("FenceWalk3", -23, 0, 104.4, -40, 104)
mark("GOYO", -7.6, 0, 78.2, -5.4, 67); mark("GOYO1", -7.6, 0, 78.2, -5.4, 67); mark("GOYO2", -6.4, 0, 73.6, -5, 60); mark("GOYO3", -5.4, 0, 69.0, -5, 50); mark("GOYO4", -4.8, 0, 83.6, -8, 76)
mark("M2_1", 21.4, 0, 84.4, 8, 84); mark("M2_1_1", 21.4, 0, 84.4, 8, 84); mark("M2_1_2", 16.4, 0, 73.0, 20, 50); mark("M2_1_3", 12.0, 0, 60.5, 4, 56); mark("M2_1_4", 20.0, 0, 49.6, 40, 49); mark("M2_1_5", 33.0, 0, 60.0, 34, 90); mark("M2_1_6", 24.4, 0, 68.2, 16, 80)
mark("M2_2", -11.4, F, 48.8, -9, 70); mark("M2_2_1", -6.2, F, 48.8, 4, 70); mark("RampSwitch", -24.5, 0, 48.6, -24.5, 40); mark("RampWait", -24.4, 0, 60.4, -24.5, 48)
# the hall. First two of them stand together at the near end of lane 1 and talk; then one torch in every lane. LampWork = where he stands under the lamp (4 s, his back to the way you come)
mark("M2_3", -25.4, F, 18.0, -22, 17.0); mark("M2_5", -22.2, F, 16.8, -25.4, 18); mark("M2_3_1", -23.8, F, 15.5, -23.8, -20); mark("M2_3_2", -22.8, F, 1, -23.8, -20); mark("M2_3_3", -24.8, F, -16.5, -18, -30); mark("M2_3_4", -23.4, F, -2, -23.8, 30)
mark("M2_5_1", -11.8, F, 6.3, 0, 6.3); mark("M2_5_2", -1.2, F, 9.0, 0, 30); mark("M2_5_3", .4, F, 28.5, 10, 40); mark("M2_5_4", -.6, F, -4, 0, -30); mark("M2_5_5", .2, F, -17.5, 6, -40)
mark("M2_4", 23.6, F, -13, 24, 20); mark("M2_4_1", 23.6, F, -13, 24, 20); mark("M2_4_2", 23.4, F, 2.0, 23, 40); mark("M2_4_3", 24, F, 17.0, 20, 45)
for i, (id, x, y, z) in enumerate(LANES): mark("LampWork" + str(i + 1), x + .4, F, z - 1.2, x, z - 12)
mark("LampWorkStairs", LS[0] - .4, F, LS[2] - .6, 0, -17)
mark("M2_6", 15.2, 8, -17.1, 24, -14); mark("M2_6_1", 15.2, 8, -17.1, 24, -14); mark("M2_6_2", 25.0, F, -17.2, 24, 0); mark("BeltTop", -29, 11.2, 42.8, -26, 0)
# the office: he sits, back to both doors. Where they go afterwards
mark("CONTA", 23.9, G, -37.2, 40, -37.2, Seat=True); mark("ContaStand", 24.4, G, -40.6, 30, -39); mark("ContaCase", 26.4, G, -41.8, 26.6, -44); mark("ContaKnock", 20.3, G, -41.8, 17, -41.8); mark("NEPHEW", 15.6, G, -43.2, 14.9, -38, Seat=True); mark("NephewFeet", 16.8, G, -41.8, 19, -41.8); mark("ScenePlayer", 32.0, G, -40.4, 23.9, -37.4)
mark("Leave1", 15.4, G, -39.2, 14.2, -30); mark("Leave2", 14.8, G, -33.7, 15.2, -20); mark("Leave3", 15.2, 8, -17.1, 24, -17.1); mark("Leave4", 25.4, F, -17.2, 25, -26); mark("Leave5", 18.6, F, -26.5, 0, -32); mark("Leave6", 5.6, F, -31.6, 0, -44)
# seen from the catwalk: Conta and the nephew cross the light and pass the two men at the truck, GOYO three steps behind
mark("Lookout", -9, G, -8, -1, -46); mark("Pass1", 1.6, F, -39.5, -1, -50); mark("Pass2", -1.0, F, -47.6, 0, -50); mark("Pass3", 6, F, -49.8, 40, -49.8); mark("Pass4", 28.4, F, -51.6, 60, -55); mark("Pass5", 62, F, -54.4, 90, -54.4)
mark("Loud1", -27, F, -49.4, -27, -40); mark("Loud2", -23.6, F, -49.0, -27, -44); mark("LoudIn1", -27, F, -40.6, -10, -20); mark("LoudIn2", -24.4, F, -37.6, 0, -20)
mark("M2_7", 3.2, F, -48.4, -2, -30); mark("M2_8", 8.4, F, -42.8, 8.4, -50); mark("M2_7In", -2.6, F, -40.6, -6, -10); mark("M2_8In", 3.4, F, -33.6, 0, 0)
# the quay
mark("M2_9", 1.6, F, -61.2, -2, -46); mark("M2_10", 28.2, F, -58.6, 0, -50); mark("M2_10_1", 21, F, -66.4, 0, -66); mark("M2_11", 40, F, -48.6, 0, -49); mark("M2_11_1", 29.4, F, -50.6, 0, -49); mark("M2_12", 43.6, F, -48.9, 0, -50); mark("M2_12_1", 41.4, F, -54.4, 0, -52)
mark("CarOut1", 38.6, F, -58.6, 10, -56); mark("CarOut2", 38.6, F, -65.4, 10, -66); mark("M2_13", 36.6, F, -61.4, 0, -60); mark("M2_14", 36.4, F, -67.6, 0, -68); mark("M2_15", 5.6, F, -23.6, 0, -45); mark("M2_16", -3.4, F, -16.5, 0, -45)
# uses: ids and flags as in the script. The words are only a first try, the data of the mission wins
use("vandooropen", .9, 5.4, 126.4, Verb="OPEN", Reach=6); use("sticker", -2.6, 6.0, 124.3, Verb="LOOK", Reach=5, Seated=True)
use("fence", -1.8, 3.4, 107, Verb="CUT", Hold=1.5, Flag="fence", Reach=6); use("switch", -24.5, 4.2, 46.7, Verb="PRESS", Again=True, Reach=6); use("rampdoor", -8.4, 7.4, 45.9, Verb="OPEN", Flag="rampdoor", Toggle=True, VerbOn="CLOSE", Reach=6)
for i, (id, x, y, z) in enumerate(LANES): use(f"cord{i + 1}", x + .78, F + 5.0, z, Verb="PULL", Again=True, Reach=4.5)
use("crate", 12.8, F + 2.1, -38.3, Verb="OPEN", Hold=1.0, Flag="crate", Reach=6.5); use("lockerW", 20.8, F + 3.4, -34.2, Verb="OPEN", Flag="lockerW", Toggle=True, VerbOn="CLOSE"); use("lockerS", 24.2, F + 3.4, -28.9, Verb="OPEN", Flag="lockerS", Toggle=True, VerbOn="CLOSE"); use("pistol", 33.0, F + 4.0, -36.8, Verb="TAKE", Reach=6); use("boots", 20.5, F + 5, -39.6, Verb="READ", Reach=6)
use("office", 18.2, G + 3.4, -35.2, Verb="OPEN", Flag="office", Reach=6); use("put_down", 27.6, DT + .2, -39.0, Verb="PUT DOWN", Reach=7); use("receiver", 28.8, DT + .4, -39.4, Verb="HOLD", Reach=7); use("envelope", 29.0, DT + .2, -36.8, Verb="TAKE", Label="ENVELOPE", Reach=7); use("list", 27.4, DT + .1, -37.2, Verb="READ", Reach=7); use("cage", 11.4, G + 3.4, 24.2, Verb="OPEN", Flag="cage", Reach=6.5)
for n, x, y, z, dx, dz in CH: use(n, x, y, z, Verb="HOLD", Hold=1.5, Reach=6)
use("ak", 30.2, G + 2.6, 20.6, Verb="TAKE", Reach=6.5); use("climb", 59.8, F + 4.0, -60, Verb="CLIMB IN", Reach=7); use("pulldoor", 60.6, F + 5.0, -60, Verb="PULL", Hold=1.4, Reach=8)
# ways of the vehicles
path("vanleave", [(-3, 0, 130.6), (-3, 0, 122), (1.5, 0, 115.6), (11, 0, 113.4), (40, 0, 113.4), (118, 0, 113.4)], Speed=22, Start=True); path("vanwait", [(150, 4, -60), (140, 4, -60)], Speed=10, Stop=True)
path("vanquay", [(40, 4, -60), (69.4, 4, -60)], Speed=16, Stop=True); path("vanout", [(69.4, 4, -60), (90, 4, -60), (130, 4, -60.5), (180, 4, -61), (224, 4, -61)], Speed=34, Start=True, Stop=True); path("carin", [(190, 4, -66), (120, 4, -67), (88, 4, -68), (60, 4, -66.6), (45, 4, -64)], Speed=38, Stop=True)
# cameras: from here the pictures of this map are taken, and what the film of 2.10 needs
CAMS = {
    "P1_van": ((-1.4, 6.6, 126.4), (-6, 9, 60)), "P2_yard": ((-1.8, 2.8, 101), (-6, 6, 60)), "P3_ramp": ((-24.4, 2.8, 61), (-12, 8, 46)), "P4_hallin": ((-10, 8.5, 42.5), (8, 13, -20)), "P5_lane3": ((23.5, 6.8, 29), (23.5, 9, -20)),
    "P6_stairs": ((26.4, 8.5, -27.4), (11, 13.2, -17.4)), "P7_office": ((32.2, 22.5, -40.6), (21.5, 20.2, -38.2)), "P8_cage": ((12.6, 22.5, 36.6), (28, 19.6, 24)), "P9_lookout": ((-7.4, 22.5, -11), (3, 7, -50)), "P10_quay": ((-3.6, 8.5, -47.8), (16, 7.4, -66)),
    "P11_overview": ((-75, 95, 120), (0, 0, 20)), "P12_blast": ((150, 9.2, -60), (20, 16, -30)), "P13_belt": ((-29, 14.6, 50), (0, 2, 95)), "P14_belttop": ((-29, 13.6, 41), (-18, 8, 0)), "P15_catwalk": ((9, 22.5, 12), (9, 20, -34)), "P16_van": ((26, 8.5, -52), (66, 8, -60)),
}
for k, (a, b) in CAMS.items(): L.setdefault("cams", {})[k] = {"pos": r3(a), "look": r3(b)}
for k, (a, b) in {"CamVanBack": ((62.5, 9.2, -60), (0, 16, -30)), "CamBlast": CAMS["P12_blast"], "CamRed": ((219, 9.4, -60), (240, 13, -60.5))}.items(): mark(k, a[0], a[1] - 4.5, a[2], b[0], b[2])

# which lamps burn first where the camera is: zone, x0, x1, z0, z1, y0, y1. More than nine never burn at once
BOXES = [("Office", 18.2, 35, -45, -31, 17, 28), ("Nephew", 11.3, 18.2, -45, -36, 17, 28), ("Cage", 11.4, 35, 19, 39, 17, 28), ("Upstairs", -36, 36, -46, 46, 17, 34), ("Locker", 21, 35, -45, -29, 3, 14), ("Lane1", -36, -11.7, -21, 46, 3, 17), ("Lane3", 11.7, 36, -21, 46, 3, 17), ("Lane2", -11.7, 11.7, -21, 46, 3, 17), ("North", -36, 36, -46, -21, 3, 17),
         ("QuayW", -64, 27, -80, -46, -6, 40), ("QuayE", 27, 262, -80, -46, -6, 40), ("Ramp", -36, 2, 46, 70, -1, 20), ("Yard", -42, 42, 46, 107, -1, 20), ("Road", -140, 140, 104, 145, -1, 20)]
BURN = {
    "Road": "ramp loader road", "Yard": "loader ramp road", "Ramp": "ramp loader road", "Lane1": "lane1 big1 big3 moon1 moon2 lane2 big2 office stairs", "Lane2": "lane2 stairs big2 big4 lane1 lane3 moon3 office quay1", "Lane3": "lane3 stairs big6 lane2 cage office big4 locker moon3",
    "North": "stairs lane3 lane2 big5 big4 big3 big6 locker quay1 moon4", "Locker": "locker stairs lane3 big6 big5", "Office": "desk office nephew lane3 stairs big6 big5 lane2", "Nephew": "nephew office desk", "Cage": "cage lane3 lane2 office big2 big1 stairs", "Upstairs": "office lane2 lane1 lane3 stairs cage big2 big4 big5 quay1 truck",
    "QuayW": "quay1 truck quay2 big5", "QuayE": "quay2 truck quay1 big5",
}
GROUND = [("Road", -140, 140, 107, 143, 0, "asphalt"), ("Yard", -41, 41, 46, 107, 0, "dry"), ("Hall", -36, 36, -46, 46, F, "dry"), ("Upstairs", -36, 36, -46, 46, G, "dry"), ("Quay", -64, 262, -76, -46, F, "concrete")]


def lua(v, deep=0):
    """a table as Luau text"""
    if v is None: return "nil"
    if isinstance(v, bool): return "true" if v else "false"
    if isinstance(v, (int, float)): return f"{v:.5g}"
    if isinstance(v, str): return json.dumps(v)
    if isinstance(v, (list, tuple)): return "{ " + ", ".join(lua(x) for x in v) + " }"
    return "{ " + ", ".join(f"{k} = {lua(x)}" for k, x in v.items() if x is not None) + " }"


def lookfile():
    row = lambda x: "\n".join("\t\t" + lua(r) + "," for r in x)
    known = {l["id"] for l in L["lamps"]}
    assert all(i in known for v in BURN.values() for i in v.split())
    return f"""-- made by maps/Map_M2/layout.py, do not edit by hand. Light and air of the docks (night, fog, no rain), the form of AlleyData. zoneBoxes: name, x0, x1, z0, z1, y0, y1. lamps: flag = burns only while F_<flag> is set, lit = radius on the floor in which one is seen
return {{
	day = false, rain = 0, wet = 0.4,
	look = {lua({k: v for k, v in SKYLOOK.items()})},
	ground = {{
{row(GROUND)}
	}},
	ramps = {{ {{ "SteelRamp", -8, -2, 66.6, 51, 0, 4 }}, {{ "Belt", -31, -27, 84, 46, 0.9, 12 }} }},
	zoneBoxes = {{
{row(BOXES)}
	}},
	zones = {{
{chr(10).join(f"{chr(9)}{chr(9)}{k} = {lua(v.split())}," for k, v in BURN.items())}
	}},
	first = "Road",
	lamps = {{
{row([{k: l[k] for k in ("id", "kind", "pos", "color", "brightness", "range", "angle", "zone", "flicker", "aim", "shadow", "lit", "flag")} for l in L["lamps"]])}
	}},
	glints = {{}}, covers = {{ {{ "Hall", -36, 36, 0, 34, -46, 46 }} }}, curtains = {{}}, steam = {{}}, tour = {{ {{ "P1_van", true }}, {{ "P4_hallin", true }}, {{ "P10_quay", true }} }},
	cams = {lua(L["cams"])},
}}
"""


L["looks"], L["stand"] = LOOKS, {k: {"look": v[0], "col": [r3(c) for c in v[1]]} for k, v in STAND.items()}
SKYLOOK = dict(ClockTime=10, Latitude=75, Brightness=.45, Ambient=[108, 116, 132], OutdoorAmbient=[112, 126, 150], EnvDiffuse=.3, EnvSpecular=.6, Exposure=.62, ShiftTop=[200, 215, 255], AtmoDensity=.52, AtmoOffset=0, AtmoHaze=0, AtmoColor=[190, 205, 225], AtmoDecay=[110, 122, 142], CCContrast=0, CCSaturation=.02, CCBrightness=.035, CCTint=[250, 252, 255], BloomIntensity=.5, BloomSize=20, BloomThreshold=1.1)      # fog: 0.48 = about 40 % at 100 studs (maps/LOOK_GUIDE.md)
L["light"] = SKYLOOK

for _l in L["lamps"]:          # the moon through the skylights must reach the floor: fill for the hall, nobody is seen by it (lit 0)
    if _l["kind"] == "moon": _l.update(brightness=5, range=58, angle=68)

if __name__ == "__main__":
    seen = {}
    for m in L["marks"]:
        assert m["n"] not in seen, "two marks " + m["n"]
        seen[m["n"]] = 1
    (HERE / "layout.json").write_text(json.dumps(L, separators=(",", ":")) + "\n")
    (CH1 / "src/shared/Look/Map_M2.lua").write_text(lookfile())
    print(f"layout.json: {len(L['blocks'])} boxes, {len(L['parts'])} turned parts, {len(L['wedges'])} slopes, {len(L['props'])} props, {len(L['things'])} things, {len(L['marks'])} marks, {len(L['areas'])} areas, {len(L['uses'])} uses, {len(L['walls'])} player walls, {len(L['lamps'])} lamps")
