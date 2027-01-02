#!/usr/bin/env python3
"""make.py: the one source of Map_Church. Writes layout.json (read by build/55_map_church.lua), src/shared/Look/Map_Church.lua, top.png and the tables of README.md.
Studs, y up, -z = to the altar, +x = right hand of the player who comes in. Floor of the church y 0, porch -0.6, forecourt -2.4, road -3.
    python3 make.py && python3 ../../tools/build.py OUT.rbxl --map Map_Church"""
import json, math
from pathlib import Path

HERE = Path(__file__).resolve().parent
CH1 = HERE.parents[1]
AX = -4.4  # middle of the big door (shut for years), the middle aisle, the altar
SX = 16  # middle of the side door: it leads into the side aisle, he and Rosa use it
COL_X, COL_Z = 11, [-1.5 - 11 * i for i in range(8)]  # columns of the arcade, 11 apart (kit: ChurchColumn, ChurchArch)
BAYS = [-7 - 11 * i for i in range(7)]  # middle of every bay: windows stand here
ROW = lambda n: -51.5 + (n - 1) * 4.7  # z of pew row n, 1 = the first in front of the altar
YARD, ROAD, PORCH = -2.4, -3.0, -0.6
SUN = (-0.66, 0.70, 0.27)  # to the moon: behind his left shoulder when he looks to the altar
L = {k: [] for k in ("blocks", "wedges", "stairs", "columns", "arches", "windows", "pews", "things", "flames", "wax", "bars", "beams", "walls", "marks", "areas", "uses", "paths", "lamps", "noises", "rooms", "dirt", "papers", "bits", "books", "cables")}


def box(name, x0, x1, y0, y1, z0, z1, look, where="Buildings", **o):
    L["blocks"].append([name, *(round(v, 3) for v in (min(x0, x1), max(x0, x1), y0, y1, min(z0, z1), max(z0, z1))), look, where, o])


def mark(name, x, y, z, lx, lz, note, **attr):
    L["marks"].append([name, x, y, z, lx, lz, attr, note])


def slant(name, x0, y0, x1, y1, z0, z1, thick, look):
    """a slab that leans in x: its upper side goes from x0,y0 to x1,y1"""
    L["wedges"].append(["slab", name, x0, y0, x1, y1, z0, z1, thick, look])


def tri(name, xlow, xhigh, y0, y1, z0, z1, look):
    L["wedges"].append(["tri", name, xlow, xhigh, y0, y1, z0, z1, look])


# ===== shell of the church =====
def wall_z(name, x0, x1, top, holes, band_side):
    """a wall along z (left, right) with holes = [(z middle, half width, sill)] for the windows of the kit (glass 3.44 x 11, round top)"""
    z = 1.3
    for m, sill in holes + [(None, 0)]:
        end = m + 1.75 if m is not None else -80
        box(name, x0, x1, 3.4, top, z, end, "Lime")
        if m is not None:
            box(name, x0, x1, 3.4, sill, m + 1.75, m - 1.75, "Lime")
            box(name, x0, x1, sill + 11.03, top, m + 1.75, m - 1.75, "Lime")
            for s in (-1, 1):  # the round top, in slices
                for a, b in ((1.75, 1.45), (1.45, 1.05), (1.05, .55)):
                    h = math.sqrt(max(0, 1.75 ** 2 - ((a + b) / 2) ** 2))
                    box(name, x0, x1, sill + 9.28 + h, sill + 11.05, m + s * a, m + s * b, "Lime")
            z = m - 1.75
    box(name + "Foot", x0, x1, 0, 3.4, 1.3, -80, "Dado")
    f = x1 if x0 < 0 else x0
    box("DadoLine", f - .04, f + .04, 3.36, 3.5, 0, -80, "DadoLine", CanCollide=False)


LEFT = [(z, 8.2) for z in BAYS[1:]]
RIGHT = [(z, 5.2) for z in (BAYS[1], BAYS[2], BAYS[5], BAYS[6])]
wall_z("WallL", -21.3, -20, 26, LEFT, 1)
wall_z("WallR", 20, 21.3, 18, RIGHT, -1)
for z, s in LEFT:
    L["windows"].append([-20.65, s, z, 90, "ABC"[int(-z / 11) % 3], True])
for z, s in RIGHT:
    L["windows"].append([20.65, s, z, -90, "ABC"[int(-z / 11 + 1) % 3], False])
D0, D1 = AX - 3.75, AX + 3.75
box("Floor", -21.3, 21.3, -3.4, 0, -84.5, 1.3, "Slabs", "Ground")
# front wall: the big door and the side door, its gable is seen from the street
SD0, SD1, SDH = SX - 2.5, SX + 2.5, 8.2
for z0, z1, foot, up in ((0, .8, "Dado", "Lime"), (.8, 1.3, "OutFoot", "Outside")):
    for a, b in ((-21.3, D0 - .5), (D1 + .5, SD0 - .4), (SD1 + .4, 21.3)):
        box("WallFrontFoot", a, b, -3.4, 3.4 if z0 == 0 else 1.2, z0, z1, foot)
        box("WallFront", a, b, 3.4 if z0 == 0 else 1.2, 18, z0, z1, up)
        if z0 == 0:
            box("DadoLine", a, b, 3.36, 3.5, -.04, .04, "DadoLine", CanCollide=False)
    box("WallFront", D0 - .5, D1 + .5, 10.86, 18, z0, z1, up)
    box("WallFront", SD0 - .4, SD1 + .4, SDH + .4, 18, z0, z1, up)
    box("WallFront", -21.3, 11.95, 18, 26, z0, z1, up)
    tri("GableA", 21.3, 11.95, 18, 22, z0, z1, up)
    tri("GableL", -21.3, AX, 26, 41, z0, z1, up)
    tri("GableR", 11.95, AX, 26, 41, z0, z1, up)
for x in (-21.3, 11.0):  # flat pillars and a ledge give the front its shadow
    box("FrontPillar", x, x + 1.6, YARD, 26, 1.3, 1.9, "Outside", CanCollide=False)
box("FrontLedge", -21.3, 12.6, 17.6, 18.3, 1.3, 2.1, "Stone", CanCollide=False)
L["arches"].append([AX, 10.9, .9, 0, False])
# end wall with a round niche behind the altar
N0, N1 = AX - 4.05, AX + 4.05
for a, b in ((-21.3, N0), (N1, 21.3)):
    box("WallEndFoot", a, b, 0, 3.4, -80, -81.3, "Dado")
    box("WallEnd", a, b, 3.4, 18, -80, -81.3, "Lime")
box("WallEnd", N0, N1, 17.05, 18, -80, -81.3, "Lime")
box("WallEnd", -21.3, 11.95, 18, 26, -80, -81.3, "Lime")
tri("GableA", 21.3, 11.95, 18, 22, -81.3, -80, "Lime")
tri("GableL", -21.3, AX, 26, 41, -81.3, -80, "Lime")
tri("GableR", 11.95, AX, 26, 41, -81.3, -80, "Lime")
box("NicheL", N0 - 1, N0, 0, 17.05, -81.3, -84, "Lime")
box("NicheR", N1, N1 + 1, 0, 17.05, -81.3, -84, "Lime")
box("NicheBack", N0 - 1, N1 + 1, 0, 17.05, -84, -84.5, "Blue")
box("NicheTop", N0 - 1, N1 + 1, 17.05, 18, -81.3, -84.5, "Lime")
L["arches"].append([AX, 11.45, -80.3, 0, True])
# arcade between the nave and the right aisle
for z in COL_Z:
    L["columns"].append([COL_X, 0, z])
for z in BAYS:
    L["arches"].append([COL_X, 11.45, z, 90, True])
box("WallNave", COL_X - .95, COL_X + .95, 17.05, 26, 0, -80, "Lime")
box("LedgeNave", COL_X - 1.25, COL_X - .95, 17.4, 17.9, 0, -80, "Stone", CanCollide=False)
for z in COL_Z:  # flat pillars on the left wall answer the columns
    box("PillarFlat", -20, -19.5, 0, 24.6, z - .9, z + .9, "Lime")
box("LedgeL", -20, -19.4, 24.6, 25.2, 0, -80, "Stone", CanCollide=False)
# roof: tiles outside, boards inside, beams across
for n, up, look in (("RoofBoards", 0, "Boards"), ("RoofTiles", .5, "Roof")):
    slant(n, -22.3, 25.1 + up, AX, 41.2 + up, 2.4, -82.4, .5, look)
    slant(n, 12.9, 25.1 + up, AX, 41.2 + up, 2.4, -82.4, .5, look)
    slant(n, 22.4, 17.6 + up, 11.5, 22.3 + up, 2.4, -82.4, .5, look)
for z in COL_Z[1:7]:
    L["bars"].append(["Beam", [-20, 26.2, z], [10.6, 26.2, z], 1.1, "Beam"])
    L["bars"].append(["Beam", [AX, 26.2, z], [AX, 40.4, z], .8, "Beam"])
    for s in (-1, 1):
        L["bars"].append(["Beam", [AX, 29, z], [AX + s * 8, 32.4, z], .6, "Beam"])
    L["bars"].append(["Beam", [11.9, 17.3, z], [20, 17.3, z], .7, "Beam"])
# the gallery over the door: low and dark first, then the high nave
box("Gallery", -20, COL_X - 1.0, 11, 11.8, 0, -11.4, "Boards")
box("GalleryEdge", -20, COL_X - 1.0, 10.4, 12.2, -11, -11.5, "Beam")
for x in (-12.6, 3.8):
    box("GalleryPost", x - .35, x + .35, 0, 10.4, -10.9, -11.6, "Beam")
for i in range(15):
    x = -19 + i * 2
    if x < 9.7:
        box("GalleryRail", x - .13, x + .13, 12.2, 14.6, -11.15, -11.4, "Beam", "Props", CanCollide=False)
box("GalleryRail", -20, 9.9, 14.6, 14.95, -11.05, -11.5, "Beam")
# the raised part with the altar
box("Choir", -20, 9.4, 0, 1, -60, -80, "Stone", "Ground")
box("ChoirBack", N0, N1, 0, 1, -80, -84, "Stone", "Ground")
L["stairs"].append([-20, 9.4, -58, -60, 0, 1, 2, "Stone"])

# ===== outside: step, porch, stairs, forecourt, street =====
P0, P1, PZ = 11.6, 20.4, 7.4
box("DoorStep", SX - 3, SX + 3, -3.4, 0, 1.3, 2.7, "StoneWet", "Ground")
box("PorchFloor", P0, P1, -3.4, PORCH, 1.3, PZ, "StoneWet", "Ground")
L["stairs"].append([P0, P1, PZ + 3.6, PZ, YARD, PORCH, 3, "StoneWet"])
for x in (P0 + .6, P1 - .6):
    box("PorchPost", x - .3, x + .3, PORCH, 9.6, 6.4, 7.0, "Beam")
    L["bars"].append(["PorchBeam", [x, 9.8, 1.3], [x, 9.8, 7.6], .5, "Beam"])
L["bars"].append(["PorchBeam", [P0, 9.8, 6.7], [P1, 9.8, 6.7], .5, "Beam"])
L["bars"].append(["PorchBeam", [SX, 9.8, 6.7], [SX, 12, 6.7], .4, "Beam"])
slant("PorchRoof", P0 - .5, 9.9, SX, 12.6, 1.3, 8.2, .4, "Roof")
slant("PorchRoof", P1 + .5, 9.9, SX, 12.6, 1.3, 8.2, .4, "Roof")
box("StairSide", P0 - .7, P0, -3.4, .4, 1.3, 11, "StoneWet")
box("StairSide", P1, 21.3, -3.4, .4, 1.3, 11, "StoneWet")
box("BigStep", AX - 6, AX + 6, -3.4, YARD + .8, 1.3, 5.6, "StoneWet", "Ground")
box("BigStep", AX - 5.2, AX + 5.2, -3.4, YARD + 1.6, 1.3, 4.3, "StoneWet", "Ground")
box("BigStep", AX - 4.4, AX + 4.4, -3.4, 0, 1.3, 3.0, "StoneWet", "Ground")
X0, X1, Z1, G0, G1 = -26, 21.3, 34, 11.2, 19.8  # forecourt, gate in one line with the side door
box("Yard", X0 - 1.2, X1 + 8, -4, YARD, 1.3, Z1 + 1.2, "Cobble", "Ground")
box("YardWallL", X0 - 1.2, X0, YARD, 4.8, 1.3, Z1 + 1.2, "Outside")
box("YardWallL2", X0 - 1.2, -21.3, YARD, 4.8, 0, 1.3, "Outside")
box("YardWallR", X1, X1 + 1.2, YARD, 4.8, 1.3, Z1 + 1.2, "Outside")
box("YardWallF", X0, G0, YARD, 4.8, Z1, Z1 + 1.2, "Outside")
box("YardWallF", G1, X1, YARD, 4.8, Z1, Z1 + 1.2, "Outside")
box("WallCap", X0, G0 - 1.6, 4.8, 5.1, Z1 - .2, Z1 + 1.4, "StoneWet")
for x in (X0 - .6, X1 + .6):
    box("WallCap", x - .8, x + .8, 4.8, 5.1, 1.3, Z1 + 1.4, "StoneWet")
for x in (G0 - .6, G1 + .6):
    box("GatePost", x - .9, x + .9, YARD, 7.4, Z1 - .4, Z1 + 1.6, "Outside")
    box("GateCap", x - 1.15, x + 1.15, 7.4, 7.9, Z1 - .65, Z1 + 1.85, "StoneWet")
box("WalkNear", -58, 58, -4, YARD, Z1 + 1.2, 38, "SlabWet", "Ground")
box("Road", -58, 58, -4, ROAD, 38, 56, "AsphaltWet", "Ground")
box("WalkFar", -58, 58, -4, YARD, 56, 62.5, "SlabWet", "Ground")
for n, x0, x1, h, z0, z1 in (("NextR", 23.1, 58, 27.5, -40, 36), ("NextL", -60, -40.1, 27.5, -60, 36), ("EndR", 58, 60, 24, 34, 64), ("EndL", -60, -58, 26, 34, 64)):
    box(n, x0, x1, -4, h, z0, z1, "BrickGrey")
L["things"] += [
    dict(model="House_L1_street", name="FrontL", at=[-62, YARD, 62.4], where="Houses"),
    dict(model="House_R1_street", name="FrontR", at=[51.5, YARD, 62.4], where="Houses"),
    dict(model="StreetLamp", id="S1", at=[20.5, YARD, 57.4], yaw=180),
    dict(model="CageBulb", id="D1", at=[SX, 9.7, 2.5], scale=.7),
    dict(model="CageBulb", id="G1", at=[11.2, 7.4, 32.6], scale=.55),
]

# ===== inside: pews, altar, side altar, candles =====
for n in range(1, 9):
    for x in (AX - 7.5, AX + 7.5):
        L["pews"].append([x, 0, round(ROW(n), 2), n])
E = ROW(3)
HX = 4.8  # where she sits. Between her and the end of the pew lie the coins: he sees them from the aisle
SEAT = 1.52  # upper side of a pew's seat
BZ = -40.9  # the pillar with coin box and lamp
L["things"] += [
    dict(kind="Altar", name="Altar", at=[AX, 1, -71]),
    dict(kind="SideAltar", name="SideAltar", at=[18.6, 0, -44.6]),
    dict(kind="CandleStand", name="CandleStand", at=[15.8, 0, -77.7]),
    dict(kind="CoinBox", name="CoinBox", at=[18.1, 0, BZ]),
    dict(kind="CoinLamp", name="CoinLamp", at=[17.6, 9.9, BZ + .76]),
    dict(kind="Confession", name="Confession", at=[-14.2, 0, -2.1], yaw=180),
    dict(kind="Organ", name="Harmonium", at=[5.6, 0, -2.6], yaw=180),
    dict(kind="GalleryDoor", name="GalleryDoor", at=[-20, 0, -7.2]),
    dict(kind="FoodShelf", name="FoodShelf", at=[-19, 0, -16]),
    dict(kind="Bucket", name="Bucket", at=[18.8, 0, -13]),
    dict(kit="FloorCandle", name="FloorCandleL", at=[AX - 5.4, 1, -69]),
    dict(kit="FloorCandle", name="FloorCandleR", at=[AX + 5.4, 1, -69]),
    dict(kind="Bench", name="YardBench", at=[-9, YARD, 31.4], yaw=180),
    dict(kind="Tree", name="YardTree", at=[-17, YARD, 19]),
    dict(kind="Board", name="NoticeBoard", at=[6.4, YARD, 1.6]),
    dict(kind="Van", name="Van", at=[15.5, ROAD, 44.4], yaw=90, where="Moving"),
    dict(kind="Folder", name="Folder", at=[1.5, SEAT, E - .15], yaw=12, where="Moving"),
    dict(kind="Phone", name="ElenaPhone", at=[2.4, SEAT, E - .1], yaw=8, where="Moving"),
]
for i, x in enumerate((7.64, 7.32, 7.0)):
    L["things"].append(dict(kind="Coin", name=f"Coin{i + 1}", at=[x, SEAT, E - .1 + (.16 if i == 1 else 0)], where="Moving"))
L["things"] += [
    dict(kind="Ladder", name="LimeLadder", at=[-17.4, 0, -23.4], yaw=90),
    dict(kind="Umbrella", name="FoundUmbrella", at=[-17.75, .05, -12.5], yaw=0),
    dict(kind="Rope", name="BellRope", at=[2.6, 0, -1.5]),
    dict(kit="DoorMat", name="DoorMat", at=[SX, 0, -6.1], tint=[120, 112, 104]),
    dict(kit="ChairWood", name="ChairA", at=[-3.4, 0, -9.4], yaw=150),
    dict(kit="ChairWood", name="ChairB", at=[-7.6, 0, -8.6], yaw=172),
    dict(kit="BooksStack", name="SongBooks", at=[-3.4, 2.1, -9.35], yaw=30, solid=False, scale=.8),
    dict(kit="Sq_PlantCans", name="PlantCans", at=[10.0, YARD, 3.0]),
    dict(kit="Sq_PlanterTyre", name="PlanterTyre", at=[-12.6, YARD, 3.2]),
    dict(kit="AgaveSmall", name="Agave", at=[-22.6, YARD, 5.2]),
    dict(kit="PotBig", name="Pot", at=[-22.8, YARD, 8.8]),
    dict(kit="Sq_Litter", name="LitterA", at=[-4, YARD + .02, 7.4], yaw=8),
    dict(kit="Sq_Litter", name="LitterB", at=[18.2, YARD + .02, 31.6], yaw=94),
    dict(kit="SmallGate", name="GateR", at=[19.6, YARD, 34], yaw=-97),
    dict(kit="SmallGate", name="GateL", at=[11.4, YARD, 34], yaw=-80),
]
for i, z in enumerate((31, 21, 11, 1, -9)):  # the house next door shows its raw back, one flat still has its washing pipes
    for j, n in enumerate((("Tn_Back", "Tn_Back", "Tn_Back", "Tn_Back", "Tn_Back"), ("Tn_BackPipes", "Tn_BackWindow", "Tn_Back", "Tn_BackWindow", "Tn_Back"), ("Tn_Back", "Tn_BackWindow", "Tn_BackWindow", "Tn_BackPipes", "Tn_Back"))):
        L["things"].append(dict(kit=n[i], name="Next", at=[23, YARD + 10 * j, z], yaw=-90, where="Houses", solid=False, tint=[104, 108, 116]))
for i, z in enumerate((31, 21, 11, 1, -9, -19)):
    for j in (1, 2):
        L["things"].append(dict(kit=("Tn_Back", "Tn_BackWindow", "Tn_BackPipes", "Tn_BackWindow")[(i + j * 2) % 4], name="Next", at=[-40, YARD + 10 * j, z], yaw=90, where="Houses", solid=False, tint=[128, 132, 140]))
L["books"] = [[-9.4, 1.53, ROW(4) + .05, 14], [2.4, 1.53, ROW(5) - .02, -20], [6.6, 1.53, ROW(6) + .1, 80], [-15.2, 1.53, ROW(2), 5], [-6.2, 1.53, ROW(7) + .08, 170], [1.6, 1.53, ROW(1), 33], [-12.9, 1.53, ROW(6), -8]]
L["glass"] = dict(moon=.5, dark=.12)

# three rows of candles: every row stands a whole stud higher than the one before it, so that three lines of small lights can be read from the door on. h = height of the wax
import random
r = random.Random(23)
STAND = [15.8, -77.7]
TIER = [(STAND[1] + .95, 2.35), (STAND[1], 3.35), (STAND[1] - .95, 4.35)]
L["stand"] = dict(at=STAND, tiers=TIER)
for t, (z, y) in enumerate(TIER):
    for i in range(11):
        if (t, i) in ((0, 7), (1, 2)):
            continue  # a gap
        x = STAND[0] - 3.3 + i * .66 + r.uniform(-.1, .1)
        h = r.choice((.28, .36, .45, .55, .68))
        on = r.random() < .80
        if (t, i) == (0, 5):
            h, on = .98, True  # one new, tall candle in the middle of the first row: she lit it tonight
        L["wax"].append([round(x, 2), y, round(z + r.uniform(-.12, .12), 2), h, on, "stand"])
for x, y, z in ((AX - 2.6, 4.38, -71), (AX + 2.6, 4.38, -71)):
    L["wax"].append([x, y, z, 2.25, True, "AltarCandle"])
L["wax"].append([-18.9, 6.0, -13.9, .42, True, "jar"])
for x, y, z in ((AX - 5.4, 1, -69), (AX + 5.4, 1, -69)):
    L["wax"].append([x, y, z, 5.19, True, "FloorCandle"])
L["flames"] = [[x, round(y + h + .05, 2), z, .6 if w == "stand" else .62] for x, y, z, h, on, w in L["wax"] if on]

# ===== wear and dirt: pic = Church_<pic>, tile = one picture so many studs wide =====
def wall(pic, x, y, z, w, h, face, **o):
    L["dirt"].append(dict(pic=pic, at=[x, y, z], w=w, h=h, face=face, **o))


def lie(pic, x, z, w, h, y=0, **o):
    L["dirt"].append(dict(pic=pic, at=[x, y, z], w=w, h=h, lie=True, **o))


LFT, RGT, FRO, END = [1, 0, 0], [-1, 0, 0], [0, 0, -1], [0, 0, 1]  # which way a wall looks
wall("Damp", -19.94, 3.1, -40, 80, 6.2, LFT, tile=17)
wall("Damp", 19.94, 3.1, -40, 80, 6.2, RGT, tile=17, shift=6)
wall("Damp", -14.4, 2.9, -.06, 11, 5.8, FRO, tile=17)
wall("Damp", 6.5, 2.7, -.06, 13, 5.4, FRO, tile=17, shift=9)
wall("Damp", -14.9, 2.9, -79.94, 12.8, 5.8, END, tile=17, shift=3)
wall("Damp", 10.8, 2.6, -79.94, 22, 5.2, END, tile=17)
wall("Leak", 19.93, 11.4, -13, 5, 12, RGT)  # over the bucket
wall("Leak", 19.93, 13.2, -47, 4, 8, RGT, clear=.2)
wall("Leak", -19.93, 20, -35, 5, 12, LFT, clear=.1)
wall("Leak", 10.02, 14.5, -57, 4, 9, RGT, clear=.25)
wall("Leak", -14.5, 20, -79.93, 6, 12, END)
wall("Soot", 15.8, 10.4, -79.93, 9.6, 10.5, END)
wall("Soot", 15.8, 8.2, -79.92, 6, 6, END, clear=.3)
wall("Soot", AX, 8.6, -83.9, 6.5, 7, END, clear=.35)
for x, y, z, w, h, f in ((19.95, 8.8, -52.4, 4.6, 5.6, RGT), (19.95, 8.2, -7.2, 3.4, 4.2, RGT), (-15.2, 9.6, -79.95, 5.2, 6.6, END), (6.2, 9.2, -79.95, 4, 5, END)):
    wall("Ghost", x, y, z, w, h, f)  # the pictures were sold for the roof
lie("Worn", SX, -40, 5.4, 78, tile=5.4, high=9)
lie("Worn", AX, -30, 4.6, 56, tile=4.6, high=8)
lie("Worn", 13.2, -43, 3.6, 7, yaw=90)
lie("Worn", 15.8, -74, 7, 5)
lie("Worn", AX, -66.4, 9, 5, y=1)
lie("Pool", SX - .2, -2.6, 5.6, 5.2, clear=.1)
for i in range(5):  # wet shoes: in at the door, up the side aisle, into the third row
    lie("Steps", 15.6 - i * .25, -5.2 - i * 7.2, 2, 8 if i < 4 else 6, tile=2, high=4, yaw=182, clear=round(.05 + i * .13, 2))
lie("Steps", 11.2, -41.0, 2, 4, yaw=-90 + 18, clear=.6)
for x, z, w, d in ((SX + 1.4, 3.4, 5, 4), (4, 14, 11, 8), (-14, 27, 9, 7), (14, 24, 8, 10)):
    lie("Pool", x, z, w, d, y=PORCH if z < 7 else YARD, clear=.35)
wall("Damp", -15.5, YARD + 2.6, 1.34, 11, 5.2, END, tile=15)
wall("Damp", 5.8, YARD + 2.6, 1.34, 10.6, 5.2, END, tile=15, shift=5)
wall("Leak", 15.9, 14.4, 1.35, 6, 7, END)
wall("Leak", -13, 13, 1.35, 7, 9, END)
wall("Leak", 6.5, 13.4, 1.35, 5, 8, END, clear=.2)
wall("Leak", AX + 5.2, 21, 1.35, 5, 9, END, clear=.1)
wall("Damp", X0 + .03, YARD + 2.2, 17.8, 32, 4.4, LFT, tile=15)
wall("Damp", X1 - .03, YARD + 2.2, 17.8, 32, 4.4, RGT, tile=15, shift=4)
wall("Damp", -8, YARD + 2.2, Z1 - .03, 36, 4.4, FRO, tile=15)
L["bits"] = [[-19.9, 0, -33, 0], [-19.9, 0, -50, 0], [19.9, 0, -20, 180], [19.9, 0, -57, 180], [19.9, 0, -31, 180], [-14, 0, -79.9, -90], [-19.4, 0, -24, 0]]
for i, (h, w) in enumerate(((5.4, .9), (6.3, .8), (6.0, .95), (6.6, .85), (5.7, .9), (4.4, .7))):  # new lime over old, brush by brush, not yet at the end
    z = -25.9 + i * .82
    box("NewLime", -20, -19.965 + (i % 2) * .008, 3.55 + (i * 37 % 7) * .09, 3.55 + h, z - w / 2, z + w / 2, "Fresh", CanCollide=False)
Q = lambda n, x, y, z, w, face, tilt=0: L["papers"].append(dict(n=n, at=[x, y, z], w=w, face=face, tilt=tilt))
Q(3, 17.66, 5.5, BZ + .775, .8, END, 1.5)
Q(9, 17.33, 4.7, BZ + .1, 1.25, RGT, -2)
Q(5, -19.93, 7.1, -16, 1.7, LFT, 1)
Q(4, 19.92, 5.3, -13.1, 1.5, RGT, -3)
Q(7, AX + 1.9, 5.7, .2, 1.4, FRO, 2)
Q(7, AX + 1.95, 5.2, 1.14, 1.3, END, -2)
Q(10, 6.2, 7.2, -.07, 1.3, FRO, -2)
Q(6, -19.93, 6.0, -11.9, 1.3, LFT, 3)
Q(8, 3.0, 9.4, -79.78, 2.6, END)
box("SongBoard", 1.75, 4.25, 8.0, 10.8, -80, -79.8, "OakDark", CanCollide=False)
for n, x, y, w, t in ((0, 4.95, 3.55, 1.5, -2), (1, 6.45, 3.45, 1.55, 1), (2, 7.95, 3.6, 1.4, 3), (6, 5.0, 2.05, 1.3, 2), (11, 7.7, 2.0, 1.35, -3), (10, 6.4, 1.85, 1.25, -1)):
    Q(n, x, y, 1.835, w, END, t)
DARKW = [26, 25, 24]
wire = lambda *p, thick=.09, color=DARKW: L["cables"].append(dict(at=[list(q) for q in p], thick=thick, color=color))
WL = [150, 143, 128]  # painted over with the wall
wire((17.6, 7.2, BZ + .84), (17.6, 9.6, BZ + .84), thick=.1)
wire((18.7, 3.4, BZ + .8), (18.9, 3.62, BZ), (19.93, 3.62, BZ), (19.93, 3.62, -.1), thick=.09, color=WL)
wire((SX, 9.7, 2.5), (SX, 10.4, 1.4), (12.4, 10.4, 1.38), (12.4, 16.5, 1.4))
hang = lambda a, b, sag, n=9: [[round(a[k] + (b[k] - a[k]) * i / n - (sag * 4 * (i / n) * (1 - i / n) if k == 1 else 0), 2) for k in range(3)] for i in range(n + 1)]
wire(*hang((12.4, 16.5, 1.5), (20.5, 17.6, 57), 3.4))
wire(*hang((-20.6, 19, 1.5), (-34, 20, 57), 3))
wire(*hang((-40, 16, 22), (23, 21, 26), 3.2, 12), thick=.07)
wire(*hang((-40, 16.4, 22.6), (23, 21.6, 26.4), 3.6, 12), thick=.07)

L["bars"].append(["GateArm", [11.2, 7.42, 33.7], [11.2, 7.42, 32.4], .16, "Beam"])

# ===== doors =====
L["doors"] = [dict(name="SideDoor", hinge=[SD1, 0, .3], wide=5, high=SDH, open=-97)]

# ===== moon: where the picture of every left window falls, the rain runs in it =====
def fall(x, y, z):
    t = (y - 0.05) / SUN[1]
    return x - SUN[0] * t, z - SUN[2] * t


for x, sill, z, yaw, _, moon in L["windows"]:
    if moon:
        a, b = fall(-20, sill + .4, z), fall(-20, sill + 10.6, z)
        L["beams"].append(dict(kind="rainfloor", a=[a[0], .05, a[1]], b=[b[0], .05, b[1]], wide=3.3, side=[0, 0, 1]))
        L["beams"].append(dict(kind="shaft", a=[-19.4, sill + 7.5, z], b=[*(lambda p: (p[0], .3, p[1]))(fall(-20, sill + 6, z))], w0=2.6, w1=5.4))
    i = .10 if x < 0 else -.10
    L["beams"].append(dict(kind="rainglass", a=[x + i, sill + 10.7, z], b=[x + i, sill + .1, z], wide=3.3, side=[0, 0, 1], moon=moon))

# ===== nobody leaves =====
for w in ((X0 - 1.4, X0 - 1.0, 4.6, 40, 0, Z1 + 1.2), (X1 + 1.0, X1 + 1.4, 4.6, 40, 0, Z1 + 1.2), (X0, X1, 4.6, 40, Z1 + .4, Z1 + .8), (G0, G1, YARD, 5, Z1 + .5, Z1 + .9), (X0, X1, 20, 40, 1.4, 1.8)):
    L["walls"].append(w)

# ===== places =====
mark("CHURCH", 15.5, YARD, 28, SX, 0, "checkpoint: he got out of the van, the small lit door is straight in front of him")
mark("YouPorch", SX, PORCH, 5.4, SX, -20, "under the roof, before the side door")
mark("Enter", SX, 0, -3.4, SX, -60, "inside, end of the side aisle: lamp half way on the right, candles at the far end, the moonlit nave through the arches")
mark("Row6", 16.6, 0, -35.6, HX, E, "shot 1, 2: he stops here behind her, between two columns. Free line to her back, to the lamp and to the windows")
mark("Row4", 15.2, 0, ROW(4), HX, E, "shot 4: first move nearer")
mark("Row3End", 11.4, 0, -41.3, HX, E, "shot 4, 5: end of her row, her face from the side")
mark("CoinBox", 17.9, 0, BZ + 2.9, 17.9, -60, "at the box: his hand reaches the slot; her row is on his right")
mark("ElenaAtBox", 16.9, 0, BZ + 2.7, 18.3, -29.4, "shot 3: she stands beside the box and looks at him in row 6, light on her whole face")
mark("Folder", 14.4, 0, -41.8, 9.6, -42.6, "last shot: he takes the folder. From here he sees Rosa in the door too")
mark("Row3", HX, 0, round(E - .12, 2), HX, -80, "Elena's seat in the third row, her back to him", Pose="sit_chair", Seat=True)
mark("Row3Side", HX, 0, round(E - .12, 2), HX + 10, E - 10.1, "the same seat, turned 45 degrees to the aisle: her head does the rest, to the lamp or to him", Pose="sit_chair", Seat=True)
mark("ElenaStep", 8.6, 0, -44.0, 16, -40.9, "out of her row, first of four steps to the box")
mark("ElenaStand", 9.6, 0, -42.5, 14.4, -41.8, "she stands up and holds out the folder")
mark("ElenaOut", SX - 1.4, 0, -6, SX, 6, "goes out before him")
mark("SideDoor", SX - .6, PORCH, 3.4, 14.4, -41.8, "ROSA: outside, close to the step stone (top y 0, z 1.3 to 2.7): one foot goes on it, she never comes in. The wet street with the van is behind her", Foot="DoorStep")
mark("RosaCar", 13, YARD, 32, 15.5, 20, "beside the van")
mark("BigDoor", AX, 0, -3, AX, -60, "the big door from inside, shut for years")
mark("Altar", AX, 1, -66, AX, -80, "before the altar")
mark("Candles", 15.8, 0, -74.4, 15.8, -80, "before the three rows of candles")
mark("Bench1", -9, YARD, 31.4, -9, 20, "seat in the forecourt", Pose="sit_chair", Seat=True)
mark("VanDoor", 15.5, YARD, 36.8, SX, 20, "where he gets out", Out=True)
EYE = 4.5
CAM = [
    ("CamFacade", 13.5, 2.1, 29.5, 1, 9.5, 0, "arrival: the dark front, the small lit door"),
    ("CamEnter", SX, EYE, -4, 12.6, 4.6, -40, "first look inside"),
    ("CamRow6", 18.3, EYE, -29.4, 8.6, 4.2, -42, "shot 1: lamp, box and her back in one picture"),
    ("CamWindow", 18.3, EYE, -29.4, -20, 12.5, -43, "shot 3, 5: in the dark the look goes to the tall window with the rain"),
    ("CamBox", 18.3, EYE, -29.4, 16.9, 4.2, -38.2, "shot 3: she stands at the box"),
    ("CamRow4", 15.2, EYE, -37.4, HX, 4, -42.2, "shot 4: first move"),
    ("CamRow3", 11.4, EYE, -41.3, HX, 3.9, -42.2, "shot 4: her face from the side"),
    ("CamCoins", 10.4, EYE, -43.2, 7.2, 1.5, -42.1, "shot 6: the coins on the seat"),
    ("CamSlot", 17.9, EYE, -38, 18.1, 3.8, -39.8, "shot 6: his hand at the slot"),
    ("CamDoor", 14.4, EYE, -41.8, 15.5, 3.4, 3.4, "shot 7: Rosa in the door against the wet street"),
]
for n, x, y, z, a, b, c, note in CAM:
    mark(n, x, y, z, a, c, note, Camera=True)
    mark(n + "To", a, b, c, a, c - 5, "point " + n + " looks at", Camera=True)
L["areas"] = [["FORECOURT", X0, X1, 11.2, Z1, YARD, 9], ["PORCH", P0, P1, 1.4, 11, YARD, 9], ["CHURCH", -20, 20, -80, 0, 0, 12], ["DOOR", SX - 3, SX + 3, -6, 1.2, 0, 9], ["AISLE", 12.4, 20, -30.5, -6, 0, 9], ["ROW3", 1, 13, -45.8, -38.6, 0, 9], ["SIDEALTAR", 13, 20, -50, -37.5, 0, 9]]
L["uses"] = [
    ["coin", [18.1, 3.8, BZ + 1.1], dict(Verb="COIN", Again=True, Reach=6.5), "only if COIN is a button of the place and not a choice of the scene"],
    ["folder", [1.5, SEAT + .1, E - .15], dict(Verb="TAKE", Label="FOLDER", Reach=14), "the same, with flag folderTaken"],
]
L["paths"] = [["vanArrive", dict(Speed=20, Stop=True), [[52, ROAD, 43], [40, ROAD, 43], [28, ROAD, 44], [15.5, ROAD, 44.4]]], ["vanLeave", dict(Speed=22, Start=True), [[15.5, ROAD, 44.4], [-8, ROAD, 43], [-34, ROAD, 43], [-52, ROAD, 43]]]]
L["rooms"] = [["church", -20, 20, 0, 26, -84, 0], ["awning", P0, P1, PORCH, 10, 1.3, 7.8]]
L["noises"] = [["drip", 18.8, .9, -13, dict(Every=4.5, In=True)], ["spot_mains", 17.4, 10, BZ + 3.6, dict(Lamp="K1", In=True, Loud=.5)], ["spot_gutter", P0 - .9, YARD + .4, 8, dict(Rain=True)]]

# ===== lamps =====
WARM, COIN, WAX, MOON = [255, 224, 188], [255, 224, 186], [255, 200, 144], [172, 186, 212]
def lamp(id, kind, pos, color, bright, rng, angle, zone, flicker="no", aim=None, shadow=0, lit=0):
    L["lamps"].append(dict(id=id, kind=kind, pos=pos, color=color, brightness=bright, range=rng, angle=angle, zone=zone, flicker=flicker, aim=aim or False, shadow=shadow, lit=lit))
lamp("K1", "barn", [17.6, 9.45, BZ + 4.36], COIN, 4.2, 36, 124, "coin", aim=[-.62, -1, -.36], shadow=1)
lamp("K2", "bulb", [14.4, 6.6, -35.6], COIN, .9, 18, 0, "coin")  # what wall and floor throw back: her face at the box and on the bench
lamp("C1", "candle", [13.4, 5.6, -75.9], WAX, .34, 18, 0, "candles", "candle")
lamp("C2", "candle", [15.8, 5.9, -75.4], WAX, .55, 26, 0, "candles", "candle", shadow=2)
lamp("C3", "candle", [18.2, 5.6, -75.9], WAX, .34, 18, 0, "candles", "candle")
lamp("A1", "candle", [AX, 6.8, -69.2], WAX, .6, 24, 0, "altar", "candle")
lamp("N1", "candle", [-17.2, 7.4, -13.2], WAX, .55, 24, 0, "candles", "candle")  # the one on the shelf: the corner under the gallery is never black
for i, k in ((1, "W1"), (3, "W2"), (5, "W3")):
    b = [q for q in L["beams"] if q["kind"] == "shaft"][i - 1]
    lamp(k, "moon", [-18.8, b["a"][1] + 3, b["a"][2]], MOON, 1.6, 44, 78, "moon", aim=[round(-SUN[0], 3), -SUN[1], -SUN[2]])
lamp("D1", "bulb", [SX, 8.0, 2.5], WARM, 3.4, 28, 0, "porch", shadow=2)
lamp("G1", "bulb", [11.2, 6.2, 32.6], [214, 224, 232], 2.4, 30, 0, "porch")  # at the gate: the yard and the side of the van are seen, also through the open door behind Rosa
lamp("D2", "bulb", [SX - .6, 6.4, -.9], WARM, 1.8, 14, 0, "porch")  # just inside the door: Rosa on the step has a face, not only an outline
lamp("S1", "cobra", [20.5, YARD + 20.9, 49.8], [255, 212, 164], 12, 50, 100, "street", aim=[0, -1, -.25])
L["zones"] = {"Street": ["S1", "D1", "D2", "G1", "K1"], "Porch": ["D1", "D2", "G1", "S1", "C2", "K1", "A1"], "Entry": ["K1", "C2", "W1", "N1", "W2", "D1", "D2", "A1", "K2", "W3", "C1"], "Nave": ["K1", "K2", "C2", "C1", "C3", "A1", "W2", "W3", "W1"]}
L["zoneBoxes"] = [["Entry", -20, 20, -24, 1.2], ["Nave", -20, 20, -84, -24], ["Porch", P0, P1, 1.2, 8.2], ["Street", -60, 60, 1.2, 64]]
L["start"] = [15.5, YARD + .1, 28, SX, 2]
C = lambda *c: {"rgb": c}
L["look"] = dict(ClockTime=14.1, Latitude=0, Brightness=.75, BrightnessLow=.1, ShiftTop=C(176, 200, 255), Ambient=C(58, 62, 72), AmbientLow=C(46, 52, 66), OutdoorAmbient=C(50, 60, 82), EnvDiffuse=.2, EnvSpecular=.6, Exposure=.12,
                 AtmoDensity=.24, AtmoOffset=0, AtmoHaze=1.1, AtmoColor=C(62, 72, 90), AtmoDecay=C(44, 50, 64), CCContrast=.04, CCSaturation=-.02, CCBrightness=.01, CCTint=C(252, 252, 255), BloomIntensity=.3, BloomSize=20, BloomThreshold=1.1)
L["sun"] = SUN
sunfile = HERE / "sun.json"  # measured in the engine by tests: ClockTime and Latitude at which the light comes from SUN
if sunfile.exists():
    L["look"].update(json.loads(sunfile.read_text()))


# ===== files =====
def lua(v, tab=1):
    if isinstance(v, dict) and set(v) == {"rgb"}:
        return "Color3.fromRGB(%d, %d, %d)" % v["rgb"]
    if isinstance(v, bool):
        return "true" if v else "false"
    if isinstance(v, (int, float)):
        return repr(round(v, 3))
    if isinstance(v, str):
        return json.dumps(v)
    if isinstance(v, dict):
        return "{ " + ", ".join(f"{k} = {lua(x)}" for k, x in v.items()) + " }"
    return "{ " + ", ".join(lua(x) for x in v) + " }" if v else "{}"


def look_file():
    cams = {n: dict(pos=[x, y, z], look=[a, b, c]) for n, x, y, z, a, b, c, _ in CAM}
    rows = lambda list_: "{\n" + "".join("\t\t" + lua(x) + ",\n" for x in list_) + "\t}"
    t = ["-- made by maps/Map_Church/make.py, do not edit by hand. Same form as AlleyData, and: look = the air (attributes of the map), candles = foot of every flame (Flames.candles)", "return {"]
    t.append("\tlook = {\n" + "".join(f"\t\t{k} = {lua(v)},\n" for k, v in L["look"].items()) + "\t},")
    t.append("\ttour = " + rows([["CamFacade", True], ["CamEnter", True], ["CamRow6", True]]) + ",")
    t.append("\tramps = " + rows([["PorchStairs", P0, P1, 11, PZ, YARD, PORCH], ["ChoirStairs", -20, 9.4, -58, -60, 0, 1]]) + ",")
    t.append("\tground = " + rows([["Porch", P0, P1, 1.3, PZ, PORCH, "dry"], ["Church", -20, 20, -84, 1.3, 0, "dry"], ["Yard", X0, X1, 1.3, Z1 + 1.2, YARD, "slab"], ["WalkNear", -58, 58, Z1 + 1.2, 38, YARD, "slab"], ["Road", -58, 58, 38, 56, ROAD, "asphalt"], ["WalkFar", -58, 58, 56, 62.5, YARD, "slab"]]) + ",")
    t.append("\tcovers = " + rows([["Porch", P0, P1, PORCH, 10.5, 1.3, 8.2], ["Church", -21.3, 21.3, 0, 41, -84.5, 1.3]]) + ",")
    t.append("\tcurtains = " + rows([["Porch", P0, P1, YARD, 9.8, 8.6, 8.6], ["Church", SD0, SD1, PORCH, 9.6, 8.6, 8.6]]) + ",")
    t.append("\tdrips = " + rows([["porch edge", P0, P1, 9.6, YARD, 8.4, 8.4]]) + ",")
    t.append("\tzoneBoxes = " + rows(L["zoneBoxes"]) + ",")
    t.append("\tzones = {\n" + "".join(f"\t\t{k} = {lua(v)},\n" for k, v in L["zones"].items()) + "\t},")
    for k in ("glints", "streams", "steam", "puddles", "runoff", "windowsLit"):
        t.append(f"\t{k} = {{}},")
    t.append("\tlamps = " + rows(L["lamps"]) + ",")
    t.append("\tcandles = " + rows([f[:3] for f in L["flames"]]) + ",")
    t.append("\tcams = {\n" + "".join(f"\t\t{k} = {lua(v)},\n" for k, v in cams.items()) + "\t},")
    return "\n".join(t + ["}", ""])


if __name__ == "__main__":
    (HERE / "layout.json").write_text(json.dumps(L, separators=(",", ":")).replace('],["', '],\n["').replace('],"', '],\n"').replace('},{', '},\n{') + "\n")
    (CH1 / "src/shared/Look/Map_Church.lua").write_text(look_file())
    import top
    import readme
    top.draw(L)
    readme.write(L, HERE)
    print({k: len(v) for k, v in L.items() if isinstance(v, list)})
