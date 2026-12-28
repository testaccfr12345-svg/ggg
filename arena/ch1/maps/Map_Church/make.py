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
L = {k: [] for k in ("blocks", "wedges", "stairs", "columns", "arches", "windows", "pews", "things", "flames", "wax", "bars", "beams", "walls", "marks", "areas", "uses", "paths", "lamps", "noises", "rooms")}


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
    box(name + "Foot", x0, x1, 0, 3.4, 1.3, -80, "Ox")


LEFT = [(z, 8.2) for z in BAYS[1:]]
RIGHT = [(z, 5.2) for z in (BAYS[1], BAYS[2], BAYS[5], BAYS[6])]
wall_z("WallL", -21.3, -20, 26, LEFT, 1)
wall_z("WallR", 20, 21.3, 18, RIGHT, -1)
for z, s in LEFT:
    L["windows"].append([-20.65, s, z, 90, "ABC"[int(-z / 11) % 3], True])
for z, s in RIGHT:
    L["windows"].append([20.65, s, z, -90, "ABC"[int(-z / 11 + 1) % 3], False])
D0, D1 = AX - 3.75, AX + 3.75
box("Floor", -21.3, 21.3, -3.4, 0, -84.5, 1.3, "Tile", "Ground")
# front wall: the big door and the side door, its gable is seen from the street
SD0, SD1, SDH = SX - 2.5, SX + 2.5, 8.2
for a, b in ((-21.3, D0 - .5), (D1 + .5, SD0 - .4), (SD1 + .4, 21.3)):
    box("WallFrontFoot", a, b, -3.4, 3.4, 0, 1.3, "Ox")
    box("WallFront", a, b, 3.4, 18, 0, 1.3, "Lime")
box("WallFront", D0 - .5, D1 + .5, 10.86, 18, 0, 1.3, "Lime")
box("WallFront", SD0 - .4, SD1 + .4, SDH + .4, 18, 0, 1.3, "Lime")
box("WallFront", -21.3, 11.95, 18, 26, 0, 1.3, "Lime")
tri("GableA", 21.3, 11.95, 18, 22, 0, 1.3, "Lime")
tri("GableL", -21.3, AX, 26, 41, 0, 1.3, "Lime")
tri("GableR", 11.95, AX, 26, 41, 0, 1.3, "Lime")
for x in (-21.3, 11.0):  # flat pillars and a ledge give the front its shadow
    box("FrontPillar", x, x + 1.6, YARD, 26, 1.3, 1.9, "Lime", CanCollide=False)
box("FrontLedge", -21.3, 12.6, 17.6, 18.3, 1.3, 2.1, "Stone", CanCollide=False)
L["arches"].append([AX, 10.9, .9, 0, False])
box("BellGable", AX - 3.8, AX + 3.8, 39, 41, -.2, 1.5, "Lime")
for a, b in ((-3.8, -1.85), (1.85, 3.8)):
    box("BellGable", AX + a, AX + b, 41, 46.5, -.2, 1.5, "Lime")
box("BellGable", AX - 3.4, AX + 3.4, 46.5, 48.6, -.2, 1.5, "Lime")
# end wall with a round niche behind the altar
N0, N1 = AX - 4.05, AX + 4.05
for a, b in ((-21.3, N0), (N1, 21.3)):
    box("WallEndFoot", a, b, 0, 3.4, -80, -81.3, "Ox")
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
box("Yard", X0 - 1.2, X1 + 8, -4, YARD, 1.3, Z1 + 1.2, "SlabWet", "Ground")
box("YardWallL", X0 - 1.2, X0, YARD, 4.8, 1.3, Z1 + 1.2, "Lime")
box("YardWallL2", X0 - 1.2, -21.3, YARD, 4.8, 0, 1.3, "Lime")
box("YardWallR", X1, X1 + 1.2, YARD, 4.8, 1.3, Z1 + 1.2, "Lime")
box("YardWallF", X0, G0, YARD, 4.8, Z1, Z1 + 1.2, "Lime")
box("YardWallF", G1, X1, YARD, 4.8, Z1, Z1 + 1.2, "Lime")
box("WallCap", X0, G0 - 1.6, 4.8, 5.1, Z1 - .2, Z1 + 1.4, "StoneWet")
for x in (X0 - .6, X1 + .6):
    box("WallCap", x - .8, x + .8, 4.8, 5.1, 1.3, Z1 + 1.4, "StoneWet")
for x in (G0 - .6, G1 + .6):
    box("GatePost", x - .9, x + .9, YARD, 7.4, Z1 - .4, Z1 + 1.6, "Lime")
    box("GateCap", x - 1.15, x + 1.15, 7.4, 7.9, Z1 - .65, Z1 + 1.85, "StoneWet")
box("WalkNear", -58, 58, -4, YARD, Z1 + 1.2, 38, "SlabWet", "Ground")
box("Road", -58, 58, -4, ROAD, 38, 56, "AsphaltWet", "Ground")
box("WalkFar", -58, 58, -4, YARD, 56, 62.5, "SlabWet", "Ground")
for n, x0, x1, h, z0, z1 in (("NextR", 23, 58, 27, -40, 36), ("NextL", -60, -40, 22, -60, 36), ("EndR", 58, 60, 24, 34, 64), ("EndL", -60, -58, 26, 34, 64)):
    box(n, x0, x1, -4, h, z0, z1, "BrickGrey")
L["things"] += [
    dict(model="House_L1_street", name="FrontL", at=[-62, YARD, 62.4], where="Houses"),
    dict(model="House_R1_street", name="FrontR", at=[51.5, YARD, 62.4], where="Houses"),
    dict(model="StreetLamp", id="S1", at=[20.5, YARD, 57.4], yaw=180),
    dict(model="CageBulb", id="D1", at=[SX, 9.6, 4.6], scale=.7),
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
    dict(kind="Altar", name="Altar", model="ChurchAltar", at=[AX, 1, -71]),
    dict(kind="SideAltar", name="SideAltar", at=[18.6, 0, -44.6]),
    dict(kind="CandleStand", name="CandleStand", at=[15.8, 0, -77.9], yaw=90),
    dict(kind="CoinBox", name="CoinBox", at=[18.1, 0, BZ]),
    dict(kind="CoinLamp", name="CoinLamp", at=[17.4, 10.2, BZ + 3.6]),
    dict(kind="Confession", name="Confession", model="ConfessionBox", at=[-14.2, 0, -2.1], yaw=180),
    dict(kind="Organ", name="Harmonium", at=[5.6, 0, -2.6], yaw=180),
    dict(kind="GalleryDoor", name="GalleryDoor", at=[-20, 0, -7.2]),
    dict(kind="FoodShelf", name="FoodShelf", at=[-19, 0, -16]),
    dict(kind="Bucket", name="Bucket", at=[18.8, 0, -13]),
    dict(kind="FloorCandle", name="FloorCandleL", model="FloorCandle", at=[AX - 5.4, 1, -69]),
    dict(kind="FloorCandle", name="FloorCandleR", model="FloorCandle", at=[AX + 5.4, 1, -69]),
    dict(kind="Bench", name="YardBench", model="Sq_Bench", at=[-9, YARD, 31.4], yaw=180),
    dict(kind="Tree", name="YardTree", model="Sq_TreeOrange", at=[-17, YARD, 19]),
    dict(kind="Board", name="NoticeBoard", at=[6.4, YARD, 1.6]),
    dict(kind="Van", name="Van", model="RosaVan", at=[15.5, ROAD, 44.4], yaw=90, where="Moving"),
    dict(kind="Folder", name="Folder", model="It_Folder", at=[1.5, SEAT, E - .15], yaw=12, where="Moving"),
    dict(kind="Phone", name="ElenaPhone", model="It_Phone", at=[2.4, SEAT, E - .1], yaw=8, where="Moving"),
]
for i, x in enumerate((7.64, 7.32, 7.0)):
    L["things"].append(dict(kind="Coin", name=f"Coin{i + 1}", at=[x, SEAT, E - .1 + (.16 if i == 1 else 0)], where="Moving"))
# three rows of candles: every tier 7.2 long and half a stud higher than the one before it. h = height of the wax, 0 = burnt down
import random
r = random.Random(23)
TIER = [(-77.9 + 1.1, 2.75), (-77.9 + .15, 3.3), (-77.9 - .8, 3.85)]
for t, (z, y) in enumerate(TIER):
    for i in range(12):
        x = 15.8 - 3.3 + i * .6 + r.uniform(-.09, .09)
        h = r.choice((.3, .45, .6, .8, 1.0))
        on = r.random() < (.62, .74, .84)[t]
        L["wax"].append([round(x, 2), y, round(z + r.uniform(-.07, .07), 2), h, on])
for x, y, z, h in ((AX - 2.6, 4.42, -71, 1.5), (AX + 2.6, 4.42, -71, 1.5), (AX - 5.4, 5.3, -69, .9), (AX + 5.4, 5.3, -69, .9)):
    L["wax"].append([x, y, z, h, True])
L["flames"] = [[x, round(y + h + .06, 2), z] for x, y, z, h, on in L["wax"] if on]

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
mark("Row6", 18.3, 0, -29.4, HX, E, "shot 1, 2: he stops here behind her. Free line to her back, to the lamp and to the windows")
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
WARM, COIN, WAX, MOON = [255, 214, 170], [255, 226, 186], [255, 190, 128], [150, 180, 232]
def lamp(id, kind, pos, color, bright, rng, angle, zone, flicker="no", aim=None, shadow=0, lit=0):
    L["lamps"].append(dict(id=id, kind=kind, pos=pos, color=color, brightness=bright, range=rng, angle=angle, zone=zone, flicker=flicker, aim=aim or False, shadow=shadow, lit=lit))
lamp("K1", "barn", [17.4, 9.7, BZ + 3.6], COIN, 9, 32, 128, "coin", aim=[-.28, -1, -.3], shadow=1)
lamp("K2", "bulb", [14.4, 6.6, -35.6], COIN, 1.7, 18, 0, "coin")  # what wall and floor throw back: her face at the box and on the bench
lamp("C1", "candle", [13.4, 4.9, -75.6], WAX, 1.0, 20, 0, "candles", "candle")
lamp("C2", "candle", [15.8, 5.2, -75.2], WAX, 1.3, 24, 0, "candles", "candle", shadow=2)
lamp("C3", "candle", [18.2, 4.9, -75.6], WAX, 1.0, 20, 0, "candles", "candle")
lamp("A1", "candle", [AX, 6.8, -69.2], WAX, 1.8, 22, 0, "altar", "candle")
for i, k in ((1, "W1"), (3, "W2"), (5, "W3")):
    b = [q for q in L["beams"] if q["kind"] == "shaft"][i - 1]
    lamp(k, "moon", [-18.8, b["a"][1] + 3, b["a"][2]], MOON, 6, 44, 78, "moon", aim=[round(-SUN[0], 3), -SUN[1], -SUN[2]])
lamp("D1", "bulb", [SX, 7.9, 4.6], WARM, 4, 26, 0, "porch", shadow=2)
lamp("S1", "cobra", [20.5, YARD + 20.9, 49.8], [255, 212, 164], 12, 50, 100, "street", aim=[0, -1, -.25])
L["zones"] = {"Street": ["S1", "D1", "K1"], "Porch": ["D1", "S1", "C2", "K1", "A1"], "Entry": ["K1", "C2", "W1", "W2", "D1", "A1", "K2", "W3", "C1"], "Nave": ["K1", "K2", "C2", "C1", "C3", "A1", "W2", "W3", "W1"]}
L["zoneBoxes"] = [["Entry", -20, 20, -24, 1.2], ["Nave", -20, 20, -84, -24], ["Porch", P0, P1, 1.2, 8.2], ["Street", -60, 60, 1.2, 64]]
L["start"] = [15.5, YARD + .1, 28, SX, 2]
C = lambda *c: {"rgb": c}
L["look"] = dict(ClockTime=14.1, Latitude=0, Brightness=1.1, BrightnessLow=.1, ShiftTop=C(176, 200, 255), Ambient=C(96, 102, 116), AmbientLow=C(88, 100, 126), OutdoorAmbient=C(76, 88, 112), EnvDiffuse=.2, EnvSpecular=.6, Exposure=.25,
                 AtmoDensity=.24, AtmoOffset=0, AtmoHaze=1.1, AtmoColor=C(62, 72, 90), AtmoDecay=C(44, 50, 64), CCContrast=.04, CCSaturation=-.02, CCBrightness=.01, CCTint=C(252, 252, 255), BloomIntensity=.5, BloomSize=20, BloomThreshold=1.1)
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
    t.append("\tcandles = " + rows(L["flames"]) + ",")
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
