#!/usr/bin/env python3
"""layout.py : the whole salt warehouse at the docks (Map_M2) as data. Writes layout.json (read by build/52_map_m2.lua) and src/shared/Look/Map_M2.lua (light).

Studs, y up, 10 studs = 3 m. x+ = east = RIGHT when you walk in. The way of the mission goes north = -z:
  DOCKROAD z 131..107 > SALTYARD 107..46 > RAMP > HALL z 45..-45 > QUAY z -46..-76 > the van in the east.
Heights: road and yard 0, floor of the hall and quay 4 (sheds at a quay are built like that: level with the ships, a dock for the trucks), gallery, cage and office 18.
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
    "asphalt": ["Asphalt", "M1_AsphaltWet", [150, 154, 160]], "salt": ["Salt", "", [196, 200, 204]], "saltheap": ["Salt", "", [206, 209, 212]], "board": ["WoodPlanks", "HitCrate", [140, 122, 100]],
    "floor": ["Concrete", "M1_ConcreteDry", [172, 176, 178]], "quay": ["Concrete", "M1_ConcreteWet", [176, 182, 188]], "plinth": ["Concrete", "M1_ConcreteDry", [140, 146, 150]],
    "tin": ["Metal", "HitMetal", [124, 136, 142]], "tinin": ["Metal", "HitMetal", [104, 112, 116]], "roof": ["Metal", "HitMetal", [84, 92, 98]], "steel": ["Metal", "HitMetal", [92, 98, 102]],
    "grate": ["DiamondPlate", "", [96, 102, 106]], "rail": ["Metal", "HitMetal", [150, 140, 96]], "brick": ["Brick", "M1_BrickGrey", [150, 154, 158]], "plaster": ["Concrete", "M1_Plaster", [168, 164, 150]],
    "wood": ["WoodPlanks", "HitCrate", [150, 132, 108]], "sack": ["Fabric", "HitFabric", [188, 190, 186]], "rack": ["Metal", "HitMetal", [70, 88, 112]], "goods": ["Cardboard", "HitCardboard", [138, 120, 98]],
    "cover": ["Concrete", "HitConcrete", [120, 128, 134]], "door": ["Metal", "HitMetal", [92, 116, 112]], "dark": ["SmoothPlastic", "", [34, 38, 42]], "green": ["Metal", "HitMetal", [66, 96, 78]],
    "white": ["Metal", "HitMetal", [196, 200, 202]], "rust": ["CorrodedMetal", "HitRust", [140, 104, 88]], "petrol": ["Metal", "HitMetal", [54, 88, 96]], "pale": ["Metal", "HitMetal", [168, 172, 166]],
    "water": ["Glass", "", [10, 16, 22]], "rubber": ["Rubber", "", [40, 42, 44]], "wire": ["DiamondPlate", "", [120, 126, 128]], "glow": ["Neon", "", [255, 214, 150]], "glowcold": ["Neon", "", [214, 230, 255]],
    "glass": ["Glass", "", [120, 136, 138]], "red": ["Neon", "", [216, 60, 40]], "paper": ["SmoothPlastic", "", [214, 208, 190]], "far": ["Concrete", "", [44, 50, 58]],
}


def r3(v): return [round(float(x), 3) for x in v]


def box(n, x0, x1, y0, y1, z0, z1, look, to="Ground", solid=True, **o):
    """a box you see. solid = False: only to look at. o: a = attributes, tr = transparency, group = collision group, cast = shadow"""
    assert x1 > x0 and y1 > y0 and z1 > z0, (n, x0, x1, y0, y1, z0, z1)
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
    wedge(n + "Ramp", x0, x1, y0, y1, z0, z1, up, **({} if look == "grate" else {"a": {"Surface": True}}))      # steel steps are open: eyes and bullets go through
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


def part(n, size, at, look, to="Buildings", solid=False, **o):
    """a turned part. at = cf(...)"""
    L["parts"].append({"n": n, "s": r3(size), "cf": at, "look": look, "in": to, "solid": solid, **o})


def rail(n, axis, at, a0, a1, y, h=3.4, high=7.5):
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
    if high: noway(*((a0, a1, y + h, y + high, at - .15, at + .15) if axis == "x" else (at - .15, at + .15, y + h, y + high, a0, a1)))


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
    L["things"].append({"n": n, "in": to, "a": a, "pivot": pivot, "parts": [{"n": p[0], "b": r3(p[1]), "look": p[2], **(p[3] if len(p) > 3 else {})} for p in parts]})


# ===== things that stand about: boxes one bumps into (x, y, z of the middle, w, h, d), material. The finished model (same name) is laid over them as soon as it is there
STAND = {
    "SaltPallet": ("sack", [(0, 1.6, 0, 4.1, 3.2, 3.45)]), "SaltTower": ("sack", [(0, 3.2, 0, 4.1, 6.4, 3.45)]), "PalletStack": ("wood", [(0, 1.6, 0, 4.05, 3.2, 3.4)]), "GunStack": ("wood", [(0, 1.62, 0, 5.1, 3.24, 3.9)]), "Cartons": ("goods", [(-1, 1.45, 0, 1.7, 2.9, 1.3), (1.05, 1.1, -.1, 2.3, 2.2, 1.5)]),
    "CartonWall": ("goods", [(0, 1.6, 0, 4.4, 3.2, 2.2)]), "NailCrate": ("wood", [(0, .24, 0, 4, .48, 3.34), (0, 1.17, 0, 4.7, 1.38, 1.85)]), "RackSacks": ("rack", [(0, 7.8, 0, 10.2, 8.4, 3.6), (2.6, 1.8, 0, 4.6, 3.6, 3.5)]),
    "RackBoxes": ("rack", [(0, 7.8, 0, 10.2, 8.4, 3.6), (-2.6, 1.8, 0, 4.6, 3.6, 3.5)]), "RackFull": ("rack", [(0, 6, 0, 10.2, 12, 3.6)]), "Forklift": ("green", [(0, 2.0, 1.4, 3.6, 3.4, 5.6), (0, 5.2, .5, 3.1, 3.7, 3.9), (0, 3.6, -3.0, 2.0, 7, .7)]),
    "Loader": ("green", [(0, 3.2, 3.2, 6.6, 6.4, 9.0), (0, 7.8, 1.6, 5.0, 3.6, 4.8), (0, 2.6, -4.2, 5.4, 3.4, 6.0), (0, 1.9, -9.0, 7.8, 3.6, 3.6)]), "Truck": ("petrol", [(0, 5.9, 2.9, 8.6, 10.4, 15.6), (0, 4.4, -7.9, 8.0, 8.0, 5.6)]),
    "RosaVan": ("white", [(0, 2.18, 3.15, 6.2, .32, 11.1), (-3.16, 5.2, 3.2, .3, 5.8, 11), (3.16, 5.2, 3.2, .3, 5.8, 11), (0, 8.2, 1.5, 6, .4, 14), (0, 5.1, -2.34, 6.2, 5.7, .2), (0, 4.9, -4.4, 6.4, 6.4, 3.9), (0, 3.1, -7.6, 6.2, 3.6, 2.9), (0, 4.85, 8.74, 5.4, 5.4, .18)]),
    "ContPale": ("pale", [(0, 4.3, 0, 19.9, 8.6, 8.1)]), "ContRust": ("rust", [(0, 4.3, 0, 19.9, 8.6, 8.1)]), "ContPetrol": ("petrol", [(0, 4.3, 0, 19.9, 8.6, 8.1)]), "RoadBarrier": ("cover", [(0, 1.6, 0, 5.2, 3.2, 1.5)]), "CableDrum": ("wood", [(0, 1.7, 0, 4.9, 3.4, 3.8)]),
    "Drum": ("petrol", [(0, 1.45, 0, 1.5, 2.9, 1.5)]), "QuayCrane": ("rust", [(0, .5, 0, 4.4, 1, 4.4), (0, 4.6, 0, 1.6, 7.2, 1.6), (0, 9.8, .8, 3.6, 3, 4.4)]), "Bollard": ("dark", [(0, .85, 0, 1.6, 1.7, 1.6)]), "SteelDesk": ("steel", [(0, 1.45, 0, 6.2, 2.9, 2.95)]),
    "OfficeChair": ("dark", [(0, 1.0, 0, 1.7, 2.0, 1.7), (0, 2.9, -.95, 1.5, 1.4, .4)]), "Locker": ("petrol", [(0, 3.25, 0, 3.2, 6.5, 1.6)]), "FilingCabinet": ("steel", [(0, 2.3, 0, 1.6, 4.6, 2.3)]), "WorkBench": ("wood", [(0, 1.55, 0, 8, 3.1, 2.6)]), "GunRack": ("steel", [(0, 1.7, 0, 7, 3.4, .8)]),
    "LoadRamp": ("steel", []), "SackHeap": ("sack", [(0, 1.05, 0, 3.4, 2.1, 2.4)]), "Cot": ("wood", [(0, .9, 0, 2.6, 1.8, 6.6)]), "Bench": ("wood", [(0, .8, 0, 1.4, 1.6, 6)]), "HoistStack": ("wood", [(0, 3, 0, 4.1, 6, 4.0)]), "Skip": ("rust", [(0, 2, 0, 6.5, 4, 12.6)]),
}

# =====================================================================================================================
# GROUND
box("Road", -120, 120, -2, 0, 107, 131, "asphalt")
box("YardSalt", -41, 41, -2, 0, 46, 107, "salt", a={"Noise": 1.33})
box("LaneSouth", 41, 60, -2, 0, 60, 107, "asphalt"); wedge("LaneRamp", 41, 60, 0, 4, 20, 60, "-z", "asphalt"); box("LaneUnder", 41, 60, -2, 0, 20, 60, "asphalt"); box("LaneNorth", 41, 60, -2, 4, -46, 20, "asphalt")
box("HallFloor", -36, 36, -2, F, -46, 46, "floor")
box("Quay", -64, 60, -9, F, -76, -46, "quay"); box("QuayRoad", 60, 262, -9, F, -76, -46, "asphalt")
box("Water", -330, 420, -6, -5, -420, -76, "water", solid=False)

# ===== THE HALL: 70 x 90 inside, 26 to the eaves. South wall: the only door, the hatch of the belt, the one lit window. North wall: the gate, a side door, the window of the gallery
S_DOOR, S_HATCH, S_WIN = (-12.25, -7.75, F, 11.55), (-31.5, -26.5, 10.9, 18.6), (20.5, 31.5, 20.4, 24.6)
N_GATE, N_SIDE, N_LOFT = (-31, -19, F, 14), (16.6, 20.4, F, 11.55), (4.5, 15.5, 19.2, 27)
box("PlinthS", -36, 36, 0, F, 46, 46.35, "plinth", "Buildings")
wall("WallS", "x", 45, 1, -36, 36, F, EAVE, "tin", [S_DOOR, S_HATCH, S_WIN]); wall("WallN", "x", -46, 1, -36, 36, F, EAVE, "tin", [N_GATE, N_SIDE, N_LOFT])
wall("WallW", "z", -36, 1, -45, 45, F, EAVE, "tin"); wall("WallE", "z", 35, 1, -45, 45, F, EAVE, "tin")
for z in (-46, 45):                                                    # gables
    for s in (-1, 1): wedge("Gable", *((-36, 0) if s < 0 else (0, 36)), EAVE, RIDGE, z, z + 1, "+x" if s < 0 else "-x", "tin", "Buildings", tall=True)
SKY = [(-23.5, 17), (-23.5, -14), (-7, 2), (-16, -34), (24, -14)]       # skylights 7.8 x 4.8: the moon falls through
slope, ang = math.hypot(36.8, RIDGE - EAVE), math.degrees(math.atan2(RIDGE - EAVE, 36.8))
Z = [-47, -28.2, -9.4, 9.4, 28.2, 47]
for s in (-1, 1):
    for k, (z0, z1) in enumerate(zip(Z, Z[1:])):
        holes = [(abs(x) / math.cos(math.radians(ang)) - 3.9, abs(x) / math.cos(math.radians(ang)) + 3.9, z - 2.4, z + 2.4) for x, z in SKY if (x < 0) == (s < 0) and z0 <= z < z1]
        cu, cz = sorted({0, slope, *[h[0] for h in holes], *[h[1] for h in holes]}), None
        for u0, u1 in zip(cu, cu[1:]):
            zs = sorted({z0, z1, *[v for h in holes if h[0] < u1 - 1e-6 and h[1] > u0 + 1e-6 for v in (h[2], h[3])]})
            for a, b in zip(zs, zs[1:]):
                if any(h[0] < u1 - 1e-6 and h[1] > u0 + 1e-6 and h[2] < b - 1e-6 and h[3] > a + 1e-6 for h in holes):
                    c = (u0 + u1) / 2
                    part("Skylight", (u1 - u0, .12, b - a), cf(s * c * math.cos(math.radians(ang)), RIDGE - c * math.sin(math.radians(ang)), (a + b) / 2, roll=-s * ang), "glass", "Buildings", tr=.6)
                    continue
                c = (u0 + u1) / 2
                part(f"Roof{'W' if s < 0 else 'E'}{k + 1}", (u1 - u0, .4, b - a), cf(s * c * math.cos(math.radians(ang)), RIDGE - c * math.sin(math.radians(ang)), (a + b) / 2, roll=-s * ang), "roof", "Buildings", solid=True, a={"RoofPiece": f"{'W' if s < 0 else 'E'}{k + 1}"}, cast=True)
COL = 11.67
for z in (-30, -15, 0, 15, 30):                                        # frames: two rows of columns, beams over them
    for x in (-COL, COL): box("Column", x - .5, x + .5, F, 28, z - .5, z + .5, "steel", "Buildings")
    box("Beam", -35, 35, 27.6, 28.2, z - .25, z + .25, "steel", "Buildings", solid=False)
    for x in (-23.3, 0, 23.3): box("BeamPost", x - .12, x + .12, 28.2, 34.6 - abs(x) * .141, z - .12, z + .12, "steel", "Buildings", solid=False)

# ===== SALT INSIDE: the belt throws it through the hatch onto a heap. The second way in
wall("Bunker", "z", -23.6, .7, 32.5, 45, F, 9.2, "plinth")
wedge("SaltSlope", -35, -23.6, F, 11.2, 29, 41.5, "+z", "saltheap", a={"Noise": 1.33}); box("SaltTop", -35, -23.6, F, 11.2, 41.5, 45, "saltheap", a={"Noise": 1.33})

# ===== GALLERY (18): office and cage stand on a deck over lane 3, a catwalk leads north over the racks to the window and the stairs
WX = 6.7
box("Deck", WX, 35, 17.2, G, 1, 45, "grate", "Buildings"); box("Catwalk", WX, 11.3, 17.5, G, -39.2, 1, "grate", "Buildings"); box("Landing", WX, 16, 17.5, G, -45, -39.2, "grate", "Buildings")
rail("RailW", "z", WX + .1, -39.2, 23.5, G); rail("RailW", "z", WX + .1, 28.5, 31, G); rail("RailE", "z", 11.2, -39.2, 1, G); rail("RailL", "z", 15.9, -45, -39.3, G); rail("RailLS", "x", -39.3, 11.3, 16, G)
box("HoistBeam", 0.6, 9, 26.4, 27, 25.7, 26.3, "steel", "Buildings", solid=False); box("HoistChain", 3.9, 4.02, 13.2, 26.4, 25.94, 26.06, "dark", "Buildings", solid=False); box("HoistHook", 3.7, 4.2, 12.4, 13.2, 25.8, 26.2, "steel", "Buildings", solid=False)
# stairs: 4 up on concrete, a landing (M2_6 stands there), 10 up on steel
steps("StairLow", -14.5, -9.7, F, 8, -44.7, -39.8, "+x", 5, "plinth", "Buildings"); box("Podium", -9.7, -4.3, F, 8, -45, -39.4, "plinth", "Buildings")
steps("StairSteel", -4.3, WX, 8, G, -44.7, -39.8, "+x", 14, "grate", "Buildings")
rail("RailPod", "x", -39.5, -9.7, -4.3, 8)
for n, x0, x1, y0, y1 in (("RailLow", -14.5, -9.7, F, 8), ("RailSteel", -4.3, WX, 8, G)):          # slanted rails, their solid part goes up in pieces
    m = 4 if y1 - y0 < 5 else 8
    for i in range(m):
        a, b = x0 + (x1 - x0) * i / m, x0 + (x1 - x0) * (i + 1) / m
        L["blocks"].append({"n": n, "b": r3((a, b, y0 + (y1 - y0) * i / m, y0 + (y1 - y0) * (i + 1) / m + 3.4, -39.78, -39.62)), "look": "rail", "in": "Buildings", "solid": True, "group": "SeeThrough", "tr": 1, "ghost": True})
    ln, an = math.hypot(x1 - x0, y1 - y0), math.degrees(math.atan2(y1 - y0, x1 - x0))
    for h in (3.3, 1.7): part(n + "Bar", (ln, .15, .15), cf((x0 + x1) / 2, (y0 + y1) / 2 + h, -39.7, roll=an), "rail", "Buildings")
    noway(x0, x1, y0 + 3.4, y1 + 7.5, -39.8, -39.6)

# ===== LOCKER: 14 x 16 in the corner. Two doors: one to lane 3, one looks at the stairs
wall("LockerW", "z", 20.7, .6, -45, -28.7, F, 13, "plaster", [(-38, -33.5, F, 11.55)]); wall("LockerS", "x", -29.3, .6, 21.3, 35, F, 13, "plaster", [(23.5, 28, F, 11.55)])
box("LockerRoof", 20.7, 35, 13, 13.6, -45, -28.7, "plaster", "Buildings")

# ===== CAGE: 24 x 20 behind wire. Three stacks of four, one crate is missing: it stands down in the hall with new nails
CAGE_W, CAGE_S = (3.5, 8), (15.5, 20.5)
for n, axis, at, a0, a1, hole in (("CageW", "z", 11.4, 1, 21, CAGE_W), ("CageS", "x", 21, 11.4, 35, CAGE_S), ("CageN", "x", 1.1, 11.4, 35, None)):
    wall(n, axis, at, .16, a0, a1, G, 27, "wire", [(hole[0], hole[1], G, 25.2)] if hole else [], group="SeeThrough", tr=.55)
box("CageRoof", 11.4, 35, 27, 27.2, 1.1, 21.1, "wire", "Buildings", tr=.6, solid=False)

# ===== OFFICE 18 x 14 and the nephew's room behind a thin wall
wall("OfficeN", "x", 31, .5, 17, 35, G, 27.5, "plaster", [(28.5, 33, G, 25.55), (19, 26.4, 21.2, 24.8)]); wall("OfficeThin", "z", 16.8, .3, 31.5, 45, G, 27.5, "plaster", [(35.5, 39.6, G, 25.2)])
wall("NephewN", "x", 31, .5, WX, 17, G, 27.5, "plaster", [(8.3, 12.8, G, 25.55)]); wall("NephewW", "z", WX, .5, 31.5, 45, G, 27.5, "plaster"); box("OfficeRoof", WX, 35, 27.5, 28, 31, 45, "plaster", "Buildings")
box("OfficePane", *S_WIN[:2], *S_WIN[2:], 45.4, 45.5, "glass", "Buildings", solid=True, tr=.55, group="SeeThrough"); box("OfficePaneIn", 19, 26.4, 21.2, 24.8, 31.2, 31.3, "glass", "Buildings", tr=.55, group="SeeThrough")
box("LoftPane", N_LOFT[0], N_LOFT[1], N_LOFT[2], N_LOFT[2] + .9, -45.6, -45.4, "steel", "Buildings"); noway(*N_LOFT, -45.7, -45.3)
for x in (8.2, 11.8): box("LoftBar", x - .12, x + .12, N_LOFT[2], N_LOFT[3], -45.6, -45.4, "steel", "Buildings", solid=False)
box("LoftBarH", N_LOFT[0], N_LOFT[1], 23.6, 23.85, -45.6, -45.4, "steel", "Buildings", solid=False)

# ===== RACKS: rows along the way, gaps set off against each other, so one has to cross. Lower places are half empty: crouched one looks through
def racks(x, side, zs, kinds):
    for i, z in enumerate(zs): prop(kinds[i % len(kinds)], x, F, z, 90 * side, to="Things")
racks(-33.1, 1, (23.5, 13.3, 3.1, -7.1, -17.3), ("RackSacks", "RackFull", "RackSacks"))
for x, s in ((-13.97, -1), (-9.37, 1)): racks(x, s, (25.9, 15.7, -3.1, -13.3), ("RackSacks", "RackBoxes") if s < 0 else ("RackBoxes", "RackBoxes", "RackSacks"))
for x, s in ((9.37, -1), (13.97, 1)): racks(x, s, (25.9, 7.1, -3.1, -13.3), ("RackBoxes", "RackSacks") if s < 0 else ("RackSacks", "RackBoxes", "RackBoxes"))
racks(33.1, -1, (23.5, 13.3, 3.1, -7.1), ("RackBoxes", "RackSacks"))
# lane 1: salt, moonlight, easy
for x, z, y in ((-18.3, 22.5, 4), (-28.7, 13, -6), (-18.4, -5.5, 8)): prop("SaltPallet", x, F, z, y)
prop("PalletStack", -28.6, F, -13.5, 3); prop("SackHeap", -27.5, F, 24.5, 20)
# lane 2: cartons, the hoist, the way of the forklift
prop("HoistStack", 4.0, F, 26, 0); prop("SaltPallet", -4.9, F, 16.5, 92); prop("CartonWall", 5.0, F, 5.2, 90); prop("SaltPallet", -4.9, F, -8, 86); prop("PalletStack", 4.9, F, -15.5, 94)
# lane 3: under the deck, lamp, camera and man together
prop("CartonWall", 18.2, F, 25.5, 90); prop("SaltPallet", 28.6, F, 16.5, 88); prop("CartonWall", 18.3, F, 4.0, 90); prop("SaltPallet", 28.6, F, -4.5, 94); prop("PalletStack", 18.6, F, -14, 90); prop("SaltPallet", 31.6, F, -17.5, 90)
# behind the door: two pallets, from there one sees all three lanes and nobody sees you
prop("SaltPallet", -15.2, F, 39.2, 3); prop("SaltPallet", -4.6, F, 38.2, -5); prop("Cartons", 12, F, 42.5, 0); prop("SaltPallet", 25, F, 40, 0); prop("SaltPallet", 31, F, 35, 90)
# north: the crate with new nails, the forklift, cover before the gate
prop("NailCrate", 13.6, F, -23.6, 0); prop("SaltPallet", 7.6, F, -25.2, 90); prop("Forklift", -1.5, F, -29.5, 28); prop("SaltPallet", -11.8, F, -25, 0); prop("SaltPallet", -20.5, F, -31.5, 4); prop("CableDrum", -32, F, -31, 90); prop("Cartons", -33, F, -41.5, 90)
# LOCKER
for i, z in enumerate((-42.6, -39.3, -36.0)): prop("Locker", 34.0, F, z, -90, n=f"Locker{i + 1}")
prop("Bench", 28.6, F, -40.5, 0)
# CAGE
prop("GunStack", 17.2, G, 5.2, 0, n="GunStack1"); prop("GunStack", 28.4, G, 7.4, 90, n="GunStack2"); prop("GunStack", 24.6, G, 16.4, 0, n="GunStack3"); prop("GunRack", 34.4, G, 9.5, -90); prop("WorkBench", 33.4, G, 17.2, -90, s=.8)
# OFFICE. He sits with his back to the door and looks out over the yard: his is the lit window. The desk stands free, one can walk around it
prop("SteelDesk", 25.4, G, 40.4, 180); prop("OfficeChair", 25.4, G, 37.6, 0); prop("FilingCabinet", 34, G, 42.8, -90); prop("FilingCabinet", 34, G, 41.1, -90, n="FilingCabinet2"); prop("FilingCabinet", 34, G, 39.4, -90, n="FilingCabinet3")
prop("Cot", 9, G, 41, 0); prop("OfficeChair", 13.6, G, 42.6, 175, n="NephewChair")
prop("Bench", 13.6, G, 29.6, 90, n="LandingBench")

# ===== RAMP: the dock before the only door, steel ramp for the loader, steps down to the switch
box("Dock", -18, -2, -1, F, 46.35, 51, "plinth"); steps("DockSteps", -22.2, -18, 0, F, 46.4, 50.4, "+x", 5, "plinth")
wedge("SteelRamp", -7.95, -2.05, 0, F, 51, 66.6, "-z", "steel", "Buildings"); L["props"].append({"m": "LoadRamp", "at": [-5, 0, 58.8], "yaw": 0, "s": 1, "n": "LoadRamp", "nogrey": True})
box("DockRoof", -16.5, -3.5, 13.4, 13.7, 46, 52.5, "tin", "Buildings")
box("SwitchBox", -25.3, -23.7, 3.0, 5.4, 46, 46.5, "steel", "Buildings")

# ===== THE BELT: 36 long, from the hopper in the yard up to the hatch. Rubber is quiet, its boards hide a crouching man, but the moon is on it
BZ0, BZ1, BY0, BY1 = 46, 84, .9, 12.0
bl, ba = math.hypot(BZ1 - BZ0, BY1 - BY0), math.degrees(math.atan2(BY1 - BY0, BZ1 - BZ0))
wedge("BeltWalk", -31, -27, BY0 - .0, BY1, BZ0, BZ1, "-z", None, a={"Noise": .2})
part("Belt", (4, .3, bl), cf(-29, (BY0 + BY1) / 2 - .16, (BZ0 + BZ1) / 2, pitch=ba), "rubber")
for x in (-31.15, -26.85): part("BeltSide", (.3, 2.4, bl), cf(x, (BY0 + BY1) / 2 + .7, (BZ0 + BZ1) / 2, pitch=ba), "steel", solid=True)
for z in (56, 66, 76):
    y = BY1 - (z - BZ0) * (BY1 - BY0) / (BZ1 - BZ0)
    for x in (-31, -27): box("BeltLeg", x - .25, x + .25, 0, y - .3, z - .25, z + .25, "steel", "Buildings")
box("BeltIn", -31, -27, 11.6, 12, 43.4, 46, "rubber")
wedge("BeltFoot", -32.5, -25.5, 0, .9, 84, 87.5, "-z", "saltheap", a={"Noise": 1.33}); box("HopperL", -33.2, -31.4, 0, 3.6, 80, 88, "steel", "Buildings"); box("HopperR", -26.6, -24.8, 0, 3.6, 80, 88, "steel", "Buildings")

# ===== SALTYARD: six heaps, the loader, boards. The boards are quiet, the salt is not
HEAPS = [("Heap1", -14, 96.5, 8.6, 6.6), ("Heap2", 11.5, 98, 8.2, 6.4), ("Heap3", 31, 95.5, 8.4, 6.6), ("Heap4", -31, 97.5, 7.2, 6.2), ("Heap5", 11, 74, 9.2, 7.0), ("Heap6", 29.5, 57.5, 8.4, 6.6)]
L["heaps"] = [{"n": n, "at": [x, 0, z], "r": r, "h": h} for n, x, z, r, h in HEAPS]
prop("Loader", 31, 0, 77, 8); prop("SaltPallet", -10.2, 0, 81.5, 12); prop("PalletStack", -19.5, 0, 68.5, 5); prop("SaltTower", -20.6, 0, 57.2, 4); prop("SaltPallet", 1.2, 0, 60.5, 88); prop("RoadBarrier", 14, 0, 58.5, 12); prop("SackHeap", 21.8, 0, 81.2, 30); prop("Drum", 36.8, 0, 66, 0); prop("Drum", 38, 0, 67.8, 0, n="Drum2"); prop("Skip", 12, 0, 50.6, 90)
BOARDS = [(-1.6, 107.5), (-1.2, 88.5), (-5.0, 80.5), (-5.2, 67.0)]
for (x0, z0), (x1, z1) in zip(BOARDS, BOARDS[1:]):
    n = max(1, round(math.hypot(x1 - x0, z1 - z0) / 6.2)); yaw = math.degrees(math.atan2(x1 - x0, z1 - z0))
    for i in range(n):
        t = (i + .5) / n
        part("Board", (2.6, .16, math.hypot(x1 - x0, z1 - z0) / n + .3), cf(x0 + (x1 - x0) * t, .08 + .004 * i, z0 + (z1 - z0) * t, yaw=yaw + (-1.6, 1.2, .5)[i % 3]), "board", "Ground", solid=True, a={"Noise": 0})

# ===== edges of the yard and the road
box("YardWallW", -42, -41, 0, 14, 45, 107, "brick", "Buildings"); box("YardWallE", 41, 42, 0, 14, 46, 107, "brick", "Buildings"); box("YardNW", -41, -36, 0, 14, 45, 46, "brick", "Buildings"); box("YardNE", 36, 42, 0, 14, 45, 46, "brick", "Buildings")
CUT = (-4.1, .9)                                                         # where the fence is cut
for x in range(-40, 40, 10):
    if x == -10 or x == 0: continue
    box("Fence", x, x + 10, 0, 8.2, 106.92, 107.08, "wire", "Buildings", tr=.6, group="SeeThrough")
box("Fence", -10, CUT[0], 0, 8.2, 106.92, 107.08, "wire", "Buildings", tr=.6, group="SeeThrough"); box("Fence", CUT[1], 10, 0, 8.2, 106.92, 107.08, "wire", "Buildings", tr=.6, group="SeeThrough"); box("Fence", *CUT, 6.4, 8.2, 106.92, 107.08, "wire", "Buildings", tr=.6, group="SeeThrough")
for x in range(-40, 41, 10): box("FencePost", x - .13, x + .13, 0, 8.6, 106.87, 107.13, "steel", "Buildings", solid=False)
box("FenceEndW", -42, -40, 0, 14, 106.5, 107.5, "brick", "Buildings"); box("FenceEndE", 40, 42, 0, 14, 106.5, 107.5, "brick", "Buildings")
box("RoadWall", -120, 120, 0, 11, 131, 132, "brick", "Buildings"); prop("ContRust", -17, 0, 136.5, 0); prop("ContPetrol", 6, 0, 137, 0)
noway(-40, 40, 8.2, 30, 106.7, 107.3); noway(-30.4, -30, 0, 30, 107, 131); noway(30, 30.4, 0, 30, 107, 131); noway(-42, 42, 11, 30, 130.7, 131)
box("BarrierW", -34.5, -30.6, 0, 3.2, 109, 129, "cover", "Buildings"); box("LaneGate", 42, 58, 0, 8.2, 106.9, 107.1, "wire", "Buildings", tr=.6, group="SeeThrough")
prop("ContPale", 40.5, 0, 126, 0, n="ContRoadE")

# ===== QUAY: the fight. Two ways past the truck: along the wall, along the water
prop("SaltPallet", -28.4, F, -52.6, 4, n="Qc1"); prop("SaltPallet", -17.4, F, -54.6, -8, n="Qc2"); prop("CartonWall", -7.2, F, -54, 90, n="Qc3"); prop("RoadBarrier", -9.2, F, -70.5, 78, n="Qc4")
prop("ContPale", -34, F, -69.5, 4, n="ContQuayW"); prop("Truck", 6, F, -64.5, -90)
prop("CableDrum", 23.6, F, -51.5, 0, n="Qc5"); prop("QuayCrane", 27, F, -70.2, 0); prop("SaltPallet", 30.5, F, -58.6, 84, n="Qc6"); prop("RoadBarrier", 38.6, F, -69.2, 86, n="Qc7"); prop("PalletStack", 41, F, -51.8, 0, n="Qc8"); prop("ContRust", 49, F, -71.4, 0, n="ContQuayE"); prop("SaltPallet", 48.4, F, -57.6, 88, n="Qc9")
for i, x in enumerate((-46, -20.5, 14, 36, 62, 92, 122, 152)): prop("Bollard", x, F, -74.4, 0, n=f"Bollard{i + 1}")
box("QuayEdge", -64, 262, F, F + .7, -76, -75.2, "plinth")
noway(-64, 80, F, 30, -76.4, -76); noway(-46.4, -46, F, 30, -76, -46); noway(78, 78.4, F, 30, -76, -46); noway(36, 78, F, 30, -45.9, -45.5)
box("QuayWallW", -48, -47, F, 14, -58, -46, "brick", "Buildings")
prop("ContPetrol", -55, F, -60, 90, n="ContQuayFar")
# neighbours, only to look at
box("NeighbourE", 60, 100, 0, 34, -44, 107, "far", "Buildings"); box("NeighbourE2", 104, 170, 0, 26, -46, -20, "far", "Buildings"); box("NeighbourE3", 176, 262, 0, 30, -46, -22, "far", "Buildings"); box("NeighbourW", -96, -46, 0, 24, -44, 104, "far", "Buildings")
box("ShipHull", -230, -66, -6, 22, -112, -80, "far", "Buildings", solid=False); box("ShipBridge", -214, -184, 22, 48, -110, -82, "far", "Buildings", solid=False)
box("FarBank", -330, 420, -5, 9, -420, -400, "far", "Buildings", solid=False)

# =====================================================================================================================
# THINGS THAT MOVE (attributes: head of src/client/Props.client.lua)
def leaf(n, flag, hinge, x0, x1, y0, y1, z0, z1, angle, look="door", **a):
    """a door, shut. hinge = (x, y, z)"""
    thing(n, "door", [*hinge], parts=[("Leaf", (x0, x1, y0, y1, z0, z1), look)], Flag=flag, Angle=angle, Seconds=a.pop("Seconds", .8), Sound=a.pop("Sound", "door_open"), SoundShut="door_shut", **a)
thing("FenceFlap", "swing", [CUT[0], 0, 107], parts=[("Wire", (*CUT, 0, 6.4, 106.93, 107.07), "wire", {"tr": .5, "group": "SeeThrough"})], Flag="cut", Angle=78, Sound="gate_creak")
leaf("RampDoor", "rampdoor", (S_DOOR[0], F, 45.5), S_DOOR[0], S_DOOR[1], F, S_DOOR[3], 45.35, 45.65, 96)
leaf("LockerDoorS", "lockerS", (23.5, F, -29), 23.5, 28, F, 11.5, -29.15, -28.85, 96); leaf("LockerDoorW", "lockerW", (21, F, -38), 20.85, 21.15, F, 11.5, -38, -33.5, 100)
leaf("OfficeDoor", "officedoor", (33, G, 31.25), 28.5, 33, G, 25.5, 31.1, 31.4, 96); leaf("NephewDoorOut", "nephewout", (8.3, G, 31.25), 8.3, 12.8, G, 25.5, 31.1, 31.4, -96); leaf("NephewDoor", "nephewdoor", (16.95, G, 39.6), 16.8, 17.1, G + .55, 25.2, 35.5, 39.6, 94, "plaster")
leaf("CageDoorW", "cage", (11.48, G, CAGE_W[0]), 11.4, 11.56, G, 25.1, *CAGE_W, 96, "wire", Sound="gate_creak"); leaf("CageDoorS1", "cage", (CAGE_S[0], G, 21.08), CAGE_S[0], 18, G, 25.1, 21, 21.16, -96, "wire", Sound="gate_creak"); leaf("CageDoorS2", "cage", (CAGE_S[1], G, 21.08), 18, CAGE_S[1], G, 25.1, 21, 21.16, 96, "wire", Sound="")
leaf("SideDoor", "sidedoor", (N_SIDE[1], F, -45.5), N_SIDE[0], N_SIDE[1], F, N_SIDE[3], -45.65, -45.35, 96)
thing("QuayGate", "shutter", [-25, F, -45.5], parts=[("Slat", (N_GATE[0], N_GATE[1], F + i * .5, F + i * .5 + .48, -45.6, -45.4), "steel") for i in range(20)], Flag="gate", Open=9.4, Top=14.2, Grip=.1, Seconds=2.6, Sound="shutter_up")
thing("NailLid", "door", [13.6, F + 1.87, -24.52], parts=[("Lid", (11.23, 15.97, F + 1.72, F + 2.0, -24.55, -22.65), "wood", {"solid": False})], Flag="newnails", Open=[-104, 0, 0], Seconds=.7, Sound="crate_open")
LS = (-4.5, 16.4, -37.4)
thing("LampLS", "lamp", [*LS], to="Props", parts=[("Shade", (LS[0] - 1.1, LS[0] + 1.1, LS[1] + .1, LS[1] + .8, LS[2] - 1.1, LS[2] + 1.1), "steel", {"solid": False}), ("Glass", (LS[0] - .4, LS[0] + .4, LS[1] - .25, LS[1] + .15, LS[2] - .4, LS[2] + .4), "glow", {"solid": False}), ("Wire", (LS[0] - .05, LS[0] + .05, LS[1] + .8, 28, LS[2] - .05, LS[2] + .05), "dark", {"solid": False})], Id="LS")
thing("TitoPhone", "show", [22.9, G + 2.95, 41], parts=[("Phone", (22.7, 23.1, G + 2.92, G + 2.98, 40.6, 41.35), "dark", {"solid": False})], Flag="putphone")
thing("DeskPhone", None, [27.6, G + 2.9, 40.2], to="Props", parts=[("Phone", (27.1, 28.1, G + 2.92, G + 3.3, 39.8, 40.7), "dark", {"solid": False})])
thing("GreyCase", None, [33.6, G + .5, 34], to="Props", parts=[("Case", (32.8, 34.4, G, G + 1.1, 32.9, 35.1), "steel", {"solid": True})]); thing("Envelope", "item", [24.6, G + 2.95, 40.9], to="Props", parts=[("Paper", (24.1, 25.1, G + 2.92, G + 2.99, 40.6, 41.3), "paper", {"solid": False})], Id="brother")
thing("DeskLamp", None, [23.3, G + 3, 39.6], to="Props", parts=[("Lamp", (23.0, 23.6, G + 2.92, G + 4.6, 39.3, 39.9), "dark", {"solid": False}), ("Glow", (23.05, 23.55, G + 4.3, G + 4.45, 39.75, 40.25), "glow", {"solid": False})])
thing("SilentPistol", "item", [33.6, F + 3.6, -36], to="Props", parts=[("Gun", (33.3, 33.9, F + 3.5, F + 3.7, -36.6, -35.4), "dark", {"solid": False}), ("Tag", (33.3, 33.5, F + 3.3, F + 3.6, -35.4, -35.1), "paper", {"solid": False})], Id="sdpistol")
thing("CleanAK", "item", [33.9, G + 2.6, 9.5], to="Props", parts=[("Gun", (33.7, 34.0, G + 2.4, G + 2.8, 8.1, 10.9), "dark", {"solid": False})], Id="akrack")
CH = [("charge1", 17.2, G + 1.9, 7.35), ("charge2", 26.25, G + 1.9, 7.4), ("charge3", 24.6, G + 1.9, 14.25)]
for (n, x, y, z), d in zip(CH, ((0, 1), (-1, 0), (0, -1))):
    w = (.5, .12) if d[0] == 0 else (.12, .5)
    thing(n[0].upper() + n[1:], "show", [x, y, z], parts=[("Block", (x - w[0], x + w[0], y - .35, y + .35, z - w[1], z + w[1]), "dark", {"solid": False}), ("Led", (x - .06 + d[0] * .14, x + .06 + d[0] * .14, y + .1, y + .22, z - .06 + d[1] * .14, z + .06 + d[1] * .14), "red", {"solid": False})], Flag=n)
# cords: a lamp in every lane hangs on one
LANES = [("L1", "Lane1", -23.6, 15.2, 6.0), ("L2", "Lane2", -.6, 15.2, -1.5), ("L3", "Lane3", 23.6, 13.4, 3.0)]
for i, (id, zone, x, y, z) in enumerate(LANES):
    top = 16.9 if id == "L3" else 27.6
    thing("Lamp" + id, "lamp", [x, y, z], to="Props", parts=[("Shade", (x - 1.1, x + 1.1, y + .1, y + .8, z - 1.1, z + 1.1), "steel", {"solid": False}), ("Glass", (x - .4, x + .4, y - .25, y + .15, z - .4, z + .4), "glow", {"solid": False}), ("Wire", (x - .05, x + .05, y + .8, top, z - .05, z + .05), "dark", {"solid": False}), ("Cord", (x + .75, x + .81, F + 5.0, y + .2, z - .03, z + .03), "paper", {"solid": False}), ("Knob", (x + .68, x + .88, F + 4.8, F + 5.05, z - .1, z + .1), "wood", {"solid": False})], Id=id)
thing("CamLane3", None, [27, 12.4, -28.3], to="Props", parts=[("Foot", (26.8, 27.2, 12.2, 13.2, -28.7, -28.2), "steel", {"solid": False}), ("Head", (26.75, 27.25, 12.1, 12.6, -28.9 + .7, -26.9), "white", {"solid": False, "headto": [27, 4, 14]})], GuardCamera="CAM1", Sweep=26, Turn=12, Wait=2.0, Sees=58, Half=24, K=.9, Group="hall")
# vehicles. The van starts at the fence and waits at the end of the quay; it always stands with the front to the east: Rosa's window to the north, the rear doors to you
prop("RosaVan", -9.5, 0, 120.5, -90, n="Van", to="Moving", vehicle=True)

# =====================================================================================================================
# LIGHT, first simple version (warm = their place, greenish tube = empty way, cold = you can be seen)
WARM, TUBE, COLD, MOON, BULB = [255, 214, 168], [222, 255, 232], [208, 224, 255], [170, 190, 230], [255, 206, 150]
D = (0, -1, 0)
lamp("R1", "barn", -10, 13.2, 48.6, WARM, 5, 30, 118, (0, -.94, .34), "Ramp", 11, shadow=1, body="BarnLamp")
lamp("L1", "bulb", *[LANES[0][k] for k in (2, 3, 4)], BULB, 4.2, 34, 118, D, "Lane1", 10.5, shadow=1); lamp("L2", "bulb", *[LANES[1][k] for k in (2, 3, 4)], BULB, 4.2, 34, 118, D, "Lane2", 10.5, shadow=1); lamp("L3", "bulb", *[LANES[2][k] for k in (2, 3, 4)], BULB, 4.2, 32, 122, D, "Lane3", 10.5, shadow=1)
lamp("LS", "bulb", *LS, BULB, 4.4, 34, 124, D, "Stairs", 11.5, shadow=1)
lamp("LK", "tube", 28, 12.6, -37, TUBE, 2.4, 22, 150, D, "Locker", 9)
lamp("O1", "desk", 23.4, 22.2, 40.2, BULB, 3.4, 18, 120, (.35, -.9, 0), "Office", 7, shadow=1); lamp("O2", "bulb", 25.4, 26.4, 38, BULB, 1.6, 26, 0, None, "Office", 10); lamp("O3", "bulb", 11, 26, 38, BULB, 1.6, 20, 0, None, "Nephew", 8)
lamp("LD", "bulb", 20, 26.2, 26, BULB, 2.2, 26, 130, D, "Deck", 9); lamp("CG", "tube", 23, 26.4, 11, TUBE, 2.6, 28, 150, D, "Cage", 11)
lamp("Y1", "head", 26.5, 8.6, 74, COLD, 4.2, 48, 74, (-.42, -.5, .75), "Loader", None, shadow=1); lamp("S1", "cobra", -26, 20.9, 112, [255, 206, 150], 4.2, 46, 92, (0, -1, .1), "Road", 20)
lamp("Q1", "flood", -12, 22, -46.6, COLD, 3.4, 58, 96, (.25, -.78, -.58), "Quay", 20, shadow=2); lamp("Q2", "flood", 32, 22, -46.6, COLD, 3.2, 58, 96, (.1, -.8, -.6), "Quay", 20, shadow=1); lamp("Q3", "head", 1, 7, -58.5, WARM, 2.4, 22, 100, (-.6, -.7, .3), "Truck", 8)
for i, (x, z) in enumerate(((-23.6, 22), (0, 14), (-23.6, -12), (0, -14), (-14, -33), (18, -24))): lamp(f"B{i + 1}", "high", x, 26.8, z, COLD, 4.6, 52, 116, D, "Big", 17, flag="lights", shadow=1 if i in (3, 4) else 0)
for i, (x, z) in enumerate(SKY[:4]): lamp(f"M{i + 1}", "moon", x, RIDGE - abs(x) * .141 - .8, z, MOON, 2.2, 40, 34, D, "Moon", 0)

# =====================================================================================================================
# PLACES. y = where the feet stand
area("DOCKROAD", -30, 30, 0, 9, 107.4, 130.8); area("SALTYARD", -40.5, 40.5, 0, 9, 46.5, 106.4); area("RAMP", -26.5, -1.5, 0, 12, 46.5, 66.8); area("BELT", -31, -27, 5, 16, 46, 66)
area("HALL", -35, 35, F, 16.5, -45, 44.8); area("LOCKER", 21.4, 35, F, 12.5, -44.9, -29.4); area("STAIRS", -14.5, WX, F, 18, -44.9, -39.6); area("STAIRTOP", WX, 16, G, 27, -45, -36); area("GALLERY", WX, 11.3, G, 27, -45, 1); area("DECK", WX, 35, G, 27, 21.3, 30.8)
area("OFFICE", 17.2, 35, G, 27, 31.6, 44.9); area("CAGE", 11.7, 35, G, 27, 1.3, 20.8); area("LOOKOUT", WX, 16, G, 27, -45, -40.5); area("GATE", -32, -18, F, 14, -45, -38); area("QUAY", -46, 58, F, 14, -75.9, -46.6); area("VAN", 50, 60, F, 14, -66, -50)
area("LANE1", -31.3, -15.8, F, 16, -20, 29); area("LANE2", -7.5, 7.5, F, 16, -20, 31); area("LANE3", 15.8, 31.3, F, 16, -20, 31); area("BOARDS", -7, 1, 0, 6, 66, 107)
# the player: start and checkpoints
mark("PlayerStart", 1.5, 0, 113.6, 3, 60); mark("FENCE", 1.5, 0, 113.6, 3, 60); mark("RAMP", -16.5, 0, 66.5, -12, 46); mark("LOCKER", 26, F, -31.6, 27, -40); mark("OFFICE", 25, G, 26.5, 30.7, 31); mark("CAGE", 13.6, G, 11.5, 24, 10); mark("QUAY", -26.5, F, -41.5, -20, -60); mark("HALLIN", -10, F, 42.3, -10, 20); mark("VAN", 54.5, F, -57.5, 70, -57.5)
# people of the road and the yard
mark("RosaStart", -5.9, 0, 118.9, 2, 112); mark("GOYO", 20.6, 0, 86, 16, 80); mark("GOYO_1", 20.6, 0, 86, 16, 80); mark("GOYO_2", 25.5, 0, 84.6, 31, 84); mark("GOYO_3", 20.5, 0, 68.5, 12, 74)
mark("M2_1", 16.8, 0, 87.2, 20.6, 86); mark("M2_1_1", 4.0, 0, 86.6, -6, 84); mark("M2_1_2", -14.5, 0, 84, -29, 88); mark("M2_1_3", -21.8, 0, 76, -20, 50); mark("M2_1_4", -13, 0, 70, 2, 66); mark("M2_1_5", 18.5, 0, 64.5, 30, 78)
mark("M2_2", -12.4, F, 48.8, -9, 70); mark("M2_2_1", -6.2, F, 48.8, 4, 70); mark("RampSwitch", -24.5, 0, 48.6, -24.5, 40); mark("RampWait", -24.6, 0, 60.4, -24.5, 48)
# the hall. Three men with flashlights, one in every lane; LampWork = where he stands under the lamp (4 s, his back to the way you come)
mark("M2_3", -23.8, F, 17, -23.8, -20); mark("M2_3_1", -23.8, F, 25, -23.8, 40); mark("M2_3_2", -22.2, F, 8, -23.8, -20); mark("M2_3_3", -24.8, F, -9, -24, -30); mark("M2_3_4", -22, F, -22.5, -24, -45); mark("M2_3_5", -11.7, F, 6.3, 0, 6.3)
mark("M2_4", .2, F, -12, 0, 30); mark("M2_4_1", -.5, F, 9.5, 0, 40); mark("M2_4_2", .4, F, 30, 0, 45); mark("M2_4_3", 11.6, F, 16.5, 24, 16.5); mark("M2_4_4", .6, F, -23.6, 8, -40)
mark("M2_5", 23.6, F, -10, 23, 30); mark("M2_5_1", 23.4, F, 11, 23, 40); mark("M2_5_2", 24, F, 28.6, 20, 45); mark("M2_5_3", 23, F, -20.5, 10, -24)
for i, (id, zone, x, y, z) in enumerate(LANES): mark("LampWork" + str(i + 1), x + .4, F, z - 1.2, x, z + 12)
mark("M2_6", -6.9, 8, -42.2, -8, -20); mark("M2_6_1", -6.9, 8, -42.2, 10, -30); mark("LampWorkStairs", 8.6, G, -42.2, 14, -42.2)
mark("RampLook", -10, F, 41.2, -10, 10); mark("BeltTop", -29, 11.2, 42.8, -26, 0)
# the office: he sits, back to the door. Where they go afterwards
mark("CONTA", 25.4, G, 37.6, 25.4, 45, Seat=True); mark("ContaTurn", 27.6, G, 36.2, 30.5, 33); mark("ContaCase", 31.4, G, 35.6, 33.6, 34); mark("ContaKnock", 18.3, G, 40.9, 16, 40.9); mark("NEPHEW", 13.6, G, 42.6, 13, 36, Seat=True); mark("NephewFeet", 15.4, G, 37.5, 17, 37.5); mark("NephewDoorIn", 18.6, G, 37.5, 25, 38)
mark("ScenePlayer", 29.6, G, 41.2, 25.4, 38.4); mark("Leave1", 30.7, G, 28.6, 20, 26); mark("Leave2", 9, G, 24, 9, 0); mark("Leave3", 9, G, -36, 9, -42); mark("Leave4", -16.8, F, -42.2, -25, -44); mark("Leave5", -25, F, -40.5, -25, -50)
# seen from the window of the gallery: Conta and the nephew pass the two men at the truck and go into the fog
mark("Lookout", 10, G, -43.4, 4, -60); mark("Pass1", -25, F, -48.5, -10, -57); mark("Pass2", -11.6, F, -57.2, 4, -57.2); mark("Pass3", 1.6, F, -57.2, 20, -56); mark("Pass4", 26, F, -55.5, 60, -55.5); mark("Pass5", 74, F, -60, 90, -60)
mark("M2_7", 4.2, F, -58.6, -6, -56.5); mark("M2_8", 11.5, F, -58.2, 2, -57); mark("M2_7_1", -16.5, F, -36, 0, -20); mark("M2_8_1", -26.5, F, -33.5, -24, 0); mark("M2_7_2", -4.5, F, -22.5, 0, 10)
# the quay
mark("M2_9", -1.5, F, -52.6, -25, -48); mark("M2_10", 17.6, F, -53.8, -20, -52); mark("M2_11", 24.5, F, -73, -10, -72); mark("M2_12", 34, F, -57.2, 0, -55); mark("M2_13", 44.5, F, -52.6, 0, -52); mark("M2_14", 45.4, F, -66, 0, -66); mark("M2_15", -13.5, F, -72.8, -26, -48); mark("M2_16", 21, F, -62.5, -10, -55)
mark("QuayIn1", 74, F, -50.5, 0, -55); mark("QuayIn2", 74, F, -63.5, 0, -62)
# uses. The words are only a first try, the mission data wins
use("sticker", -19.0, 4.6, 120.5, Verb="LOOK", Reach=7); use("fence", -1.6, 3.4, 107, Verb="CUT", Hold=1.6, Flag="cut", Reach=6); use("lampswitch", -24.5, 4.2, 46.7, Verb="PRESS", Again=True, Reach=6); use("rampdoor", -8.4, 7.4, 45.9, Verb="OPEN", Flag="rampdoor", Toggle=True, VerbOn="CLOSE", Reach=6)
for i, (id, zone, x, y, z) in enumerate(LANES): use(f"cord{i + 1}", x + .78, F + 5.0, z, Verb="PULL", Again=True, Reach=4.5)
use("newnails", 13.6, F + 2.1, -22.7, Verb="OPEN", Hold=1.0, Flag="newnails", Reach=6.5); use("lockerS", 27.3, F + 3.4, -28.8, Verb="OPEN", Flag="lockerS", Toggle=True, VerbOn="CLOSE"); use("lockerW", 20.9, F + 3.4, -34.2, Verb="OPEN", Flag="lockerW", Toggle=True, VerbOn="CLOSE"); use("sdpistol", 33.4, F + 3.6, -36, Verb="TAKE", Reach=6)
use("officedoor", 29.2, G + 3.4, 31.2, Verb="OPEN", Flag="officedoor", Reach=6); use("putphone", 23.4, G + 3.1, 41.2, Verb="PUT DOWN", Reach=7); use("phone", 27.6, G + 3.2, 40.2, Verb="HOLD", Reach=7); use("brother", 24.6, G + 3.0, 40.9, Verb="TAKE", Label="ENVELOPE", Reach=7); use("cage", 18, G + 3.4, 21.2, Verb="OPEN", Flag="cage", Reach=6.5)
for n, x, y, z in CH: use(n, x, y, z, Verb="HOLD", Hold=1.5, Reach=6)
use("akrack", 33.8, G + 2.7, 9.5, Verb="TAKE", Reach=6.5); use("sidedoor", 17.2, F + 3.4, -45.2, Verb="OPEN", Flag="sidedoor", Toggle=True, VerbOn="CLOSE"); use("gate", -18.3, F + 4.2, -44.8, Verb="OPEN", Flag="gate", Reach=6); use("vandoor", 56.2, F + 4.4, -57.5, Verb="PULL", Hold=1.4, Reach=7)
# ways of the van
path("vanround", [(-9.5, 0, 120.5), (12, 0, 120.5), (30, 0, 119), (45, 0, 112), (50.5, 0, 100), (50.5, 0, 62), (50.5, 4, 18), (50.5, 4, -24), (53.5, 4, -44), (60, 4, -54), (66.5, 4, -57.5)], Speed=26, Start=True, Stop=True)
path("vanin", [(50.5, 4, 40), (50.5, 4, -20), (51.5, 4, -38), (56, 4, -51), (66.5, 4, -57.5)], Speed=24, Stop=True)
path("vanout", [(66.5, 4, -57.5), (84, 4, -58.5), (120, 4, -60), (170, 4, -60), (216, 4, -58)], Speed=34, Start=True, Stop=True)
# cameras: from here the pictures of this map are taken, and what the film of 2.10 needs
CAMS = {
    "P1_start": ((1.5, 4.5, 113.6), (6, 13, 60)), "P2_yard": ((-1.5, 2.8, 99), (-2, 8, 55)), "P3_ramp": ((-23.4, 2.8, 61), (-12, 8, 46)), "P4_hallin": ((-10, 8.5, 42.5), (-2, 9, 0)), "P5_lane3": ((23.5, 6.8, 29), (23.5, 9, -20)),
    "P6_stairs": ((21, 8.5, -35.8), (-4, 13, -42)), "P7_office": ((31, 22.5, 32.2), (24.5, 20.5, 41)), "P8_gallery": ((9, 22.5, -18), (9.4, 21.6, -45)), "P9_lookout": ((9, 22.5, -43.6), (3, 6, -59)), "P10_quay": ((-25, 8.5, -44), (20, 7, -62)),
    "P11_cage": ((13, 22.5, 19), (27, 20, 6)), "P12_vanback": ((150, 9.2, -58.5), (20, 16, -30)), "P13_belt": ((-29, 14.6, 50), (0, 2, 95)), "P14_lane1": ((-29, 13.6, 41), (-20, 6, 0)), "P15_deck": ((9, 22.5, 22), (30, 21.5, 31)), "P16_vanend": ((20, 8.5, -55), (66, 7, -58)),
}
for k, (a, b) in CAMS.items(): L.setdefault("cams", {})[k] = {"pos": r3(a), "look": r3(b)}
for k, (a, b) in {"CamVanBack": ((62, 8.6, -57.5), (0, 14, -20)), "CamBlast": CAMS["P12_vanback"], "CamRed": ((214, 9, -58), (246, 13, -58))}.items(): mark(k, a[0], a[1] - 4.5, a[2], b[0], b[2])

L["looks"], L["stand"] = LOOKS, {k: {"look": v[0], "col": [r3(c) for c in v[1]]} for k, v in STAND.items()}
SKYLOOK = dict(ClockTime=10, Latitude=75, Brightness=.5, Ambient=[74, 84, 102], OutdoorAmbient=[92, 106, 130], EnvDiffuse=.3, EnvSpecular=.6, Exposure=.35, ShiftTop=[200, 215, 255], AtmoDensity=.36, AtmoOffset=0, AtmoHaze=1.8, AtmoColor=[70, 82, 102], AtmoDecay=[46, 54, 70], CCContrast=.03, CCSaturation=-.06, CCBrightness=.01, CCTint=[250, 252, 255], BloomIntensity=.5, BloomSize=20, BloomThreshold=1.1)
L["light"] = SKYLOOK

if __name__ == "__main__":
    seen = {}
    for m in L["marks"]:
        assert m["n"] not in seen, "two marks " + m["n"]
        seen[m["n"]] = 1
    (HERE / "layout.json").write_text(json.dumps(L, separators=(",", ":")) + "\n")
    print(f"layout.json: {len(L['blocks'])} boxes, {len(L['parts'])} turned parts, {len(L['wedges'])} slopes, {len(L['props'])} props, {len(L['things'])} things, {len(L['marks'])} marks, {len(L['areas'])} areas, {len(L['uses'])} uses, {len(L['walls'])} player walls, {len(L['lamps'])} lamps")
