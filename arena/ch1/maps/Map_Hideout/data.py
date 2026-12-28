"""Map_Hideout, Marco's burnt shop between the missions (H1 to H6): every place and every number.
After a change: python3 make.py (writes layout.json, the light file, plan.png and the tables of README.md), then tools/build.py.

The same street, the same numbers as Map_M1: studs, y up, road -0.6, sidewalk and floors 0. Marco's front stands at z -60, Sal's front at z 0, the lane lies behind the shop.
S(x, y, z) = place in the shop as the film counts it: 0 = middle of the roll door on the sidewalk, +z street, +x right seen from the street.
Box = x0, x1, y0, y1, z0, z1 in the map. Yaw in degrees: 0 looks to +z, 90 to +x, 180 to -z, -90 to -x.
"v" = the visits in which a thing is there, "456" = in H4, H5 and H6. It hangs on the flag v456, make.py writes the list of flags of every visit into src/shared/Look/Map_Hideout.lua."""

OX, OZ = 18.05, -60.0


def S(x, y, z):
    return (round(x + OX, 3), y, round(z + OZ, 3))


def SB(x0, x1, y0, y1, z0, z1):  # box of the shop -> box of the map
    return (round(x0 + OX, 3), round(x1 + OX, 3), y0, y1, round(z0 + OZ, 3), round(z1 + OZ, 3))


ASH, LOW, TOP = (66, 62, 60), (48, 48, 49), (44, 42, 41)  # burnt plaster over the line, under it, ceiling: the numbers of RS.Sets.ShopBurnt
CREAM, GREEN, TILE = (196, 186, 164), (104, 126, 112), (150, 146, 138)  # Sal's walls, his tiles, his floor
STEEL, IRON, WOOD, OLDWOOD, PAPER = (92, 94, 96), (54, 52, 50), (120, 96, 72), (92, 80, 66), (214, 206, 188)
RED, WHITE, DARK = (138, 40, 32), (222, 218, 208), (30, 31, 33)

# ===================================================================== ground
GROUND = [  # name, look, box, colour
    ("Road", "AsphaltWet", (-112, 112, -1.6, -0.6, -45, -15)),
    ("WalkNear", "SlabWet", (-112, 112, -1, 0, -15, 0)),
    ("WalkFar", "SlabWet", (-112, 112, -1, 0, -60, -45)),
    ("CurbNear", "ConcreteWet", (-112, 112, -1, 0.05, -15.6, -15)),
    ("CurbFar", "ConcreteWet", (-112, 112, -1, 0.05, -45, -44.4)),
    ("Alley1", "AsphaltWet", (-7, 7, -1, 0, 0, 44)),
    ("ShopFloor", "ConcreteDry", (10, 30, -1, 0, -86, -60), (92, 88, 84)),
    ("ShopSill", "ConcreteWet", (24.4, 28.9, -1, 0, -87.3, -86)),
    ("DinerFloor", "Tiles", (-32.5, -8.5, -1, 0, 0.9, 18.6), TILE),
    ("DinerSill", "ConcreteWet", (-23.75, -19.25, -1, 0, 0, 0.9)),
    ("Lane", "ConcreteWet", (-31, 31, -1, 0, -99, -87.3)),
]

# ===================================================================== houses: bodies nobody sees (attribute Surface), the finished fronts stand on their faces
HOUSES = [  # name, box, material of a bullet hole
    ("R1w", (-57, -33.1, -1, 30, 0, 60), "Plaster"), ("R1e", (-7.9, -7, -1, 30, 0, 60), "Plaster"),
    ("R1back", (-33.1, -7.9, -1, 30, 19.2, 60), "Plaster"), ("R1top", (-33.1, -7.9, 10, 30, 0, 19.2), "Plaster"),
    ("R2", (-77, -57, -1, 30, 0, 20), "BrickGrey"), ("L1", (7, 57, -1, 40, 0, 40), "BrickSoot"), ("L2s", (57, 77, -1, 30, 0, 20), "BrickGrey"),
    ("AlleyEnd", (-10, 13, -1, 30, 44, 46), "BrickGrey"),
    ("FarA", (-60, 9.5, -1, 30, -87, -60), "Plaster"), ("FarC", (30.5, 70, -1, 30, -87, -60), "Plaster"),
    ("MarcoUp", (10, 30, 10.8, 30, -72, -60), "BrickSoot"),
    ("MarcoWallR", (10, 11.5, -1, 10.8, -60.6, -60), "BrickSoot"), ("MarcoWallM", (24.6, 30, -1, 10.8, -60.6, -60), "BrickSoot"), ("MarcoOver", (11.5, 24.6, 8.6, 10.8, -60.6, -60), "BrickSoot"),
]


def two(name, x0, x1, z0, z1, y0=0, y1=10, wall=ASH, low=LOW):
    """a wall of the shop: dark under 3, burnt plaster over it. x0.. in the shop. The name is the one in RS.Sets.ShopBurnt.Inside: when the set is there it gives the look, this one stays as the body"""
    out = []
    if y0 < 3:
        out.append((name + "Low", "Plaster", SB(x0, x1, y0, min(3, y1), z0, z1), low))
    if y1 > 3:
        out.append((name, "Plaster", SB(x0, x1, max(3, y0), y1, z0, z1), wall))
    return out


DX0, DX1 = 6.35, 10.85  # the back door, in the shop
SHOP = [
    *two("WallLeft", -8.55, -8.05, -26, 0), *two("WallRight", 11.95, 12.45, -26, 0),
    *two("FrontL", -8.05, -6.55, -0.95, -0.6), *two("FrontM", 6.55, 6.85, -0.95, -0.6), *two("FrontR", 10.35, 11.95, -0.95, -0.6),
    *two("FrontOver", -8.05, 11.95, -0.95, -0.6, 8.6, 10), *two("FrontDoorOver", 6.85, 10.35, -0.95, -0.6, 7.25, 8.6),
    *two("Pillar", 7.6, 9.2, -6.7, -5.1),
    ("RollBox", "Steel", SB(-6.85, 6.85, 8.7, 9.95, -2.15, -0.95), (62, 56, 54)),
]
HOLE = (-0.2, 5.0, -18.7, -14.3)  # the fire went through the ceiling over the truck: x0, x1, z0, z1 in the shop
SHOPOWN = [  # what the set of the film has another way: the wall with the back door, the ceiling with the hole
    *two("BackL", -8.55, DX0, -27, -26), *two("BackR", DX1, 12.45, -27, -26), *two("BackOver", DX0, DX1, -27, -26, 7.5, 10),
    ("CeilingN", "Plaster", SB(-8.55, 12.45, 10, 10.8, HOLE[3], -0.6), TOP), ("CeilingS", "Plaster", SB(-8.55, 12.45, 10, 10.8, -27, HOLE[2]), TOP),
    ("CeilingW", "Plaster", SB(-8.55, HOLE[0], 10, 10.8, HOLE[2], HOLE[3]), TOP), ("CeilingE", "Plaster", SB(HOLE[1], 12.45, 10, 10.8, HOLE[2], HOLE[3]), TOP),
    ("BoardedDoor", "Wood", SB(6.85, 10.35, 0, 7.25, -0.95, -0.8), (58, 50, 44)),
]
for _z in (-5.9, -14, -21):  # steel beams under the ceiling
    for _y0, _y1, _d in ((9.35, 9.45, 0.35), (9.9, 10, 0.35), (9.45, 9.9, 0.06)):
        SHOP.append(("Beam", "Steel", SB(-8.05, 11.95, _y0, _y1, _z - _d, _z + _d), (58, 50, 46)))

WALLS = [  # other walls one sees as parts: Sal's room, the lane
    # Sal's front: x -37 to -7, the ground floor of the house (its finished front is cut open there)
    ("SalFront1", "Plaster", (-37, -31.5, 0, 10, 0, 0.5)), ("SalFront2", "Plaster", (-31.5, -25.1, 0, 2.6, 0, 0.5)), ("SalFront3", "Plaster", (-31.5, -25.1, 8, 10, 0, 0.5)),
    ("SalFront4", "Plaster", (-25.1, -23.75, 0, 10, 0, 0.5)), ("SalFront5", "Plaster", (-23.75, -19.25, 7.5, 10, 0, 0.5)), ("SalFront6", "Plaster", (-19.25, -17.1, 0, 10, 0, 0.5)),
    ("SalFront7", "Plaster", (-17.1, -9.5, 0, 2.6, 0, 0.5)), ("SalFront8", "Plaster", (-17.1, -9.5, 8, 10, 0, 0.5)), ("SalFront9", "Plaster", (-9.5, -7, 0, 10, 0, 0.5)),
    # the same wall from inside
    ("SalIn1", "Plain", (-32.5, -31.5, 0, 9.6, 0.5, 0.9), CREAM), ("SalIn2", "Plain", (-31.5, -25.1, 0, 2.6, 0.5, 0.9), GREEN), ("SalIn3", "Plain", (-31.5, -25.1, 8, 9.6, 0.5, 0.9), CREAM),
    ("SalIn4", "Plain", (-25.1, -23.75, 0, 9.6, 0.5, 0.9), CREAM), ("SalIn5", "Plain", (-23.75, -19.25, 7.5, 9.6, 0.5, 0.9), CREAM), ("SalIn6", "Plain", (-19.25, -17.1, 0, 9.6, 0.5, 0.9), CREAM),
    ("SalIn7", "Plain", (-17.1, -9.5, 0, 2.6, 0.5, 0.9), GREEN), ("SalIn8", "Plain", (-17.1, -9.5, 8, 9.6, 0.5, 0.9), CREAM), ("SalIn9", "Plain", (-9.5, -8.5, 0, 9.6, 0.5, 0.9), CREAM),
    ("SalWLow", "Tiles", (-33.1, -32.5, 0, 3.4, 0, 19.2), GREEN), ("SalW", "Plain", (-33.1, -32.5, 3.4, 9.6, 0, 19.2), CREAM),
    ("SalELow", "Tiles", (-8.5, -7.9, 0, 3.4, 0, 19.2), GREEN), ("SalE", "Plain", (-8.5, -7.9, 3.4, 9.6, 0, 19.2), CREAM),
    ("SalBLow", "Tiles", (-32.5, -8.5, 0, 3.4, 18.6, 19.2), GREEN), ("SalB", "Plain", (-32.5, -8.5, 3.4, 9.6, 18.6, 19.2), CREAM),
    ("SalCeiling", "Plain", (-33.1, -7.9, 9.6, 10, 0, 19.2), (176, 168, 152)),
    # the lane
    ("LaneShop1", "BrickSoot", (9.5, 24.4, 0, 10.8, -87.3, -87)), ("LaneShop2", "BrickSoot", (28.9, 31, 0, 10.8, -87.3, -87)), ("LaneShop3", "BrickSoot", (24.4, 28.9, 7.5, 10.8, -87.3, -87)),
    ("RoofEdge", "Trim", (9.5, 30.5, 10.8, 12, -87.5, -86.7)), ("RoofBack", "BrickSoot", (10, 30, 10.8, 30, -72.4, -72)),
    ("LaneS", "BrickGrey", (-32, 32, 0, 11, -100, -99)), ("LaneSTop", "Trim", (-32, 32, 11, 11.4, -100.2, -98.8)),
    ("LaneW", "BrickSoot", (-32, -31, 0, 16, -99, -87)), ("LaneE1", "BrickSoot", (31, 32, 0, 14, -92.2, -87)), ("LaneE2", "BrickSoot", (31, 32, 0, 14, -99, -96.7)), ("LaneE3", "BrickSoot", (31, 32, 7.5, 14, -96.7, -92.2)),
    ("ShopRoof", "ConcreteWet", (9.5, 30.5, 10.8, 10.85, -86.7, -78.8)),  # what one sees of the flat roof
]
FAR = [((-117, 17, -30), (10, 34, 100)), ((117, 17, -30), (10, 34, 100))]  # dark blocks far away: middle, size

# ===================================================================== finished fronts. From = its name in the asset table; at = own place (left lower corner seen from outside, direction it looks), else where it stands in Map_M1
FRONTS = [
    {"model": "House_R1_open", "look": "House_R1_street"},
    {"model": "House_L1_street"}, {"model": "House_R1_alley"}, {"model": "House_L1_alley"}, {"model": "House_Far_a"}, {"model": "House_Far_b"}, {"model": "House_Marco"},
    {"model": "House_Far_shop"}, {"model": "House_Far_c"}, {"model": "House_R2_street"}, {"model": "House_L2_street"}, {"model": "House_Gables"},
    {"model": "House_K_end", "from": (13, 60, 0, -1), "to": (13, 44, 0, -1)},
    {"model": "House_W_a2", "from": (13, 110, 1, 0), "to": (9.5, -87, 0, -1), "y": -4, "name": "LaneN"},
]
BAKED = ["Cables_Street", "Dirt_Street", "Paint_Street", "Papers_Street", "Small_Street", "Tiny_Street", "RailBridge", "RoadWorks", "RoofSet", "Scaffold", "Dirt_Alley1", "Papers_Alley1", "Pipes_Alley1", "Cables_Alley1"]

# ===================================================================== finished things of the street, as in Map_M1: model, id, at, yaw or the 9 numbers of a rotation
THINGS = [
    ("CoveredCar", "StreetW", (-14, -0.6, -19.6), 90), ("CoveredCar", "StreetE", (50, -0.6, -40.4), -90), ("Sedan", "Parked", (34, -0.6, -19.4), 90),
    ("Hydrant", "Hydrant", (-10, 0, -12.6), 0), ("Manhole", "Manhole", (2, -0.71, -28), 0),
    ("Sign_AlderSt", "AlderSt", (-7.4, 0, -12.6), 4), ("Sign_Sals", "Sals", (-22, 9.9, -0.55), 180), ("Sign_Shoe", "Shoe", (-52, 9.9, -0.55), (-1, 0.01, 0, 0.01, 1, 0, 0, 0, -1)),
    ("Sign_Hollis", "Hollis", (40, 9.7, -59.55), 0), ("Sign_Phones", "Phones", (-55, 9.9, -59.4), 0), ("Sign_Ramos", "Ramos", (65, 9.9, -59.4), 0),
    ("StreetLamp", "S1", (-26, 0, -13.4), 180), ("StreetLamp", "S2", (32, 0, -46.6), 0), ("StreetLamp", "S3", (70, 0, -13.4), 180), ("TubeLampWall", "W1", (33, 10.6, -1.4), 180),
    ("DinerSign", "N1", (-5, 17.2, 2.2), 0), ("Awning", "Awning", (20, 10.6, -56.3), 0), ("Hoarding", "Hoarding", (-63.5, 0, -60.3), 0),
    ("MarcoBoards", "Boards", (26.65, 0.05, -59.95), 0), ("MarcoCandles", "C1", (26.7, 0, -58.4), 0), ("ShopFront", "ShopFront", (40, 0, -60), 0), ("SteamStack", "SteamStack", (65, -0.6, -38.5), 0),
    ("CageBulbShop", "L1", S(-3.4, 9.6, -5.2), 0), ("BarnLamp", "LN", (26.65, 9.6, -89.1), 180),
    ("RopeGate", "AlleyGate", (0, 0, 2.6), 0), ("RopeGateWingL", "AlleyWingL", (3.5, 0, 2.6), 0), ("RopeGateWingR", "AlleyWingR", (-3.5, 0, 2.6), 0),
    # where the street ends for him: closed sidewalks
    ("RoadBarrier", "EndE1", (45.6, 0, -4), 90), ("RoadBarrier", "EndE2", (45.6, 0, -10.4), 88), ("RoadBarrier", "EndE3", (45.6, 0, -49.2), 92), ("RoadBarrier", "EndE4", (45.6, 0, -55.8), 90),
    ("RoadBarrier", "EndW1", (-40.6, 0, -4), 90), ("RoadBarrier", "EndW2", (-40.6, 0, -10.6), 93), ("RoadBarrier", "EndW3", (-40.6, 0, -49.4), 90), ("RoadBarrier", "EndW4", (-40.6, 0, -55.6), 87),
    # what the five cans stand on
    ("Drum", "CanA", (8, 0, -96.4), 0), ("UtilityBox", "CanB", (3, 0, -88), 180), ("CrateStack", "CanC", (-1.6, 0, -95.6), 100), ("BrickPallet", "CanE", (-15.6, 0, -95.4), 84),
]

# ===================================================================== lamps: id, kind, light at, colour, brightness, range, angle (0 = to all sides), aim, zone, flicker, shadow, flag
AMBER, WARM, TUBE, COLD, NEON, BULB = (255, 206, 150), (255, 220, 178), (222, 255, 232), (206, 224, 255), (255, 64, 48), (255, 214, 160)
LAMPS = [
    ("S1", "cobra", (-26, 20.9, -21), AMBER, 5.2, 46, 92, (0, -1, 0), "Street", "no", 0, None), ("S2", "cobra", (32, 20.9, -39), AMBER, 4.6, 46, 92, (0, -1, 0), "Street", "no", 2, None),
    ("S3", "cobra", (70, 20.9, -21), AMBER, 4.6, 46, 92, (0, -1, 0), "Street", "slow", 0, None), ("W1", "tube", (33, 10.6, -1.4), TUBE, 2.8, 20, 140, (0, -1, 0), "Street", "no", 0, None),
    ("N1", "neon", (-4.4, 15, 0.4), NEON, 0.84, 32, 0, None, "Street", "neon", 0, None), ("C1", "candle", (26.6, 1.3, -57.6), (255, 176, 104), 0.9, 10, 0, None, "Street", "candle", 0, None),
    ("L1", "bulb", S(-3.4, 6.55, -5.2), BULB, 2.6, 26, 0, None, "Shop", "no", 1, "lamp"),  # his brother's lamp, the cord hangs down
    ("L2", "bulb", S(9.4, 7.9, -13.4), (255, 206, 146), 1.8, 18, 150, (0.9, -0.55, 0), "Shop", "no", 0, "lamp"),  # the hand lamp over the bench
    ("L3", "bulb", S(10.7, 4.5, -17.9), (255, 232, 200), 1.4, 16, 110, (-0.5, 0.05, 0.86), "Shop", "no", 0, "v456"),  # Elena's lamp
    ("D1", "shop", (-24, 8.9, 10), (255, 226, 184), 1.9, 20, 0, None, "Diner", "no", 1, "salOpen"), ("D2", "shop", (-14.5, 8.9, 6), (255, 226, 184), 1.5, 18, 0, None, "Diner", "no", 0, "salOpen"),
    ("LN", "barn", (26.65, 9.6, -89.1), WARM, 3.4, 26, 118, (0, -1, -0.45), "Lane", "no", 1, None),
]

# ===================================================================== things of our own and of models/*. See make.py for the words
THING = []


def add(name, **o):
    o["name"] = name
    THING.append(o)
    return o


# --- the roll door: 20 slats, lowest first. Flag shutter = open
add("Shutter", made="slats", at=S(0, 0, -0.75), attr={"Kind": "shutter", "Flag": "shutter", "Open": 8.35, "Top": 8.7, "Grip": 0.47, "Seconds": 1.8, "Sound": "shutter_up", "SoundShut": "shutter_down", "Surface": True})
# --- the back door does not lock. It turns out into the lane
add("BackDoor", model="DoorSteel", at=S(10.68, 0, -27.3), yaw=180, only=["Leaf", "Handle"], solid=[(2.08, 3.65, -0.085, 4.13, 7.3, 0.2)], attr={"Kind": "door", "Flag": "backdoor", "Angle": -104, "Seconds": 1.1, "Sound": "door_open", "SoundShut": "door_shut"})
add("BackDoorFrame", model="DoorSteel", at=S(10.68, 0, -27.3), yaw=180, only=["Frame"], solid=[], folder="Things")
# --- the red cart: in H1 it waits at the door, then on its clean square in the ash
add("Cart", model="RedCart", at=S(-0.9, 0, 3.4), yaw=16, solid=[(0, 1.6, 0, 3.3, 3.2, 2.0)], attr={"Kind": "slide", "Flag": "cartHome", "To": [*S(-3.4, 0, -4.4), 0], "Seconds": 2.6, "Grip": 0.12, "Sound": "cart_roll"})
add("CartBody", box=SB(-5.1, -1.7, 0, 3.2, -5.4, -3.4), attr={"Flag": "cartHome", "On": "solid", "Surface": True})
add("CartSquare", parts=[("b", 3.1, 0.014, 1.9, 0, 0.007, 0, 0, 0, 0, (158, 152, 143), "Concrete", "M1_ConcreteDry")], at=S(-3.4, 0, -4.4), folder="Things")
# --- his brother's tools: one for every visit, a price tape on each (12, 6, 5, 4, 7, 100)
CARTTOP = S(-3.4, 3.12, -4.4)
add("ToolCutters", v="1", at=CARTTOP, yaw=12, attr={"Kind": "item", "Id": "tool"}, parts=[
    ("b", 0.12, 0.1, 1.5, -0.16, 0.06, 0.25, 0, 5, 0, RED, "Metal", ""), ("b", 0.12, 0.1, 1.5, 0.16, 0.06, 0.25, 0, -5, 0, RED, "Metal", ""), ("b", 0.42, 0.12, 0.62, 0, 0.07, -0.7, 0, 0, 0, STEEL, "Metal", ""), ("b", 0.36, 0.13, 0.2, 0, 0.08, -0.36, 0, 4, 0, (232, 226, 206), "SmoothPlastic", "")])
add("ToolStrap", v="2", at=CARTTOP, yaw=-20, attr={"Kind": "item", "Id": "tool"}, parts=[
    ("c", 0.34, 0.9, 0.9, 0, 0.18, 0, 0, 0, 90, (168, 140, 58), "Fabric", ""), ("b", 0.3, 0.12, 0.5, 0.62, 0.07, 0.1, 0, 30, 0, STEEL, "Metal", ""), ("b", 0.4, 0.36, 0.02, 0, 0.18, 0.46, 0, 0, 0, (232, 226, 206), "SmoothPlastic", "")])
add("ToolTorch", v="3", model="It_Torch", at=(CARTTOP[0], 3.24, CARTTOP[2]), yaw=200, attr={"Kind": "item", "Id": "tool"})
add("ToolScope", v="4", at=CARTTOP, yaw=30, attr={"Kind": "item", "Id": "tool"}, parts=[
    ("b", 0.06, 0.06, 1.3, -0.2, 0.04, 0, 0, 14, 0, DARK, "SmoothPlastic", ""), ("b", 0.06, 0.06, 1.2, 0.2, 0.04, 0, 0, -10, 0, DARK, "SmoothPlastic", ""), ("c", 0.1, 0.34, 0.34, 0, 0.06, 0.74, 0, 0, 90, STEEL, "Metal", ""), ("b", 0.3, 0.03, 0.2, 0.05, 0.1, -0.2, 0, 20, 0, (232, 226, 206), "SmoothPlastic", "")])
add("ToolPliers", v="5", at=CARTTOP, yaw=-35, attr={"Kind": "item", "Id": "tool"}, parts=[
    ("b", 0.1, 0.09, 0.7, -0.1, 0.05, 0.2, 0, 8, 0, RED, "SmoothPlastic", ""), ("b", 0.1, 0.09, 0.7, 0.1, 0.05, 0.2, 0, -8, 0, RED, "SmoothPlastic", ""), ("b", 0.2, 0.1, 0.36, 0, 0.055, -0.28, 0, 0, 0, STEEL, "Metal", ""), ("b", 0.22, 0.1, 0.16, 0, 0.07, 0.06, 0, 0, 0, (232, 226, 206), "SmoothPlastic", "")])
# --- left wall: hooks beside the door, then the outlines of his tools with your guns
add("Hooks", at=S(-8.05, 5.6, -2.4), yaw=90, folder="Things", parts=[
    ("b", 1.9, 0.4, 0.09, 0, 0, 0.045, 0, 0, 0, OLDWOOD, "Wood", "HitWood"), ("b", 0.09, 0.09, 0.34, -0.5, -0.06, 0.24, 0, 0, 0, STEEL, "Metal", ""), ("b", 0.09, 0.2, 0.08, -0.5, 0.04, 0.4, 0, 0, 0, STEEL, "Metal", ""),
    ("b", 0.09, 0.09, 0.34, 0.5, -0.06, 0.24, 0, 0, 0, STEEL, "Metal", ""), ("b", 0.09, 0.2, 0.08, 0.5, 0.04, 0.4, 0, 0, 0, STEEL, "Metal", "")])
add("Coat", at=S(-8.05, 5.5, -1.9), yaw=90, folder="Things", parts=[("b", 0.9, 2.3, 0.34, 0, -1.0, 0.36, 4, 0, 0, (70, 74, 80), "Fabric", "HitFabric")])
add("Cap", at=S(-8.05, 5.6, -2.9), yaw=90, attr={"Kind": "show", "Flag": "capHung"}, parts=[("b", 0.62, 0.42, 0.6, 0, -0.1, 0.45, 20, 0, 0, RED, "Fabric", ""), ("b", 0.56, 0.05, 0.42, 0, -0.34, 0.72, 40, 0, 0, RED, "Fabric", "")])
add("ToolWall", model="Hd_ToolWall", at=S(-8.03, 5.45, -8.2), yaw=90, folder="Things")
add("ToolWallEnd", at=S(-8.03, 5.45, -13.6), yaw=90, folder="Things", parts=[("b", 1.3, 5.3, 0.1, 0, 0, 0.05, 0, 0, 0, OLDWOOD, "Wood", "HitWood")])
GUNS = {  # tool: (spot on Hd_ToolWall, length)
    "AWM": ((-1.15, 1.88), 3.71), "AKM": ((-1.95, 0.98), 2.51), "M4A1": ((1.3, 0.98), 2.75), "R870": ((-2.05, 0.05), 2.29), "UZI": ((1.45, 0.02), 1.0),
    "USPSD": ((-2.35, -0.95), 1.7), "USP": ((-0.75, -0.95), 1.04), "DEAGLE": ((0.85, -0.95), 1.13), "DEAGLEGOLD": ((2.35, -0.95), 1.13)}
for _g, ((_x, _y), _l) in GUNS.items():
    add("Gun_" + _g, gun=_g, at=S(-7.71, 5.45 + _y, -8.2 - _x), yaw=90, attr={"Kind": "show", "Flag": "gun_" + _g, "Gun": _g}, parts=[
        ("b", _l, 0.2, 0.12, 0, 0.05, 0, 0, 0, 0, (150, 116, 52) if _g == "DEAGLEGOLD" else (38, 38, 40), "Metal", ""), ("b", 0.24, 0.42, 0.12, _l * 0.2, -0.18, 0, 0, 0, -14, (44, 40, 36), "SmoothPlastic", "")])
# --- the pillar with the calendar
add("Nail", at=S(7.6, 6.02, -5.9), yaw=-90, folder="Things", parts=[("b", 0.05, 0.05, 0.2, 0, 0, 0.1, 0, 0, 0, STEEL, "Metal", "")])
add("Calendar", model="Calendar", at=S(7.585, 5.2, -5.9), yaw=-90, stand=(1.15, 1.6, 0.06), attr={"Kind": "show", "Flag": "calendar"})
add("Photo4Pinned", model="It_Photo6", at=S(7.585, 3.9, -5.85), yaw=-90, attr={"Kind": "show", "Flag": "photo4pinned"})
# --- right wall: bench, vise, the board over it
add("Bench", at=S(10.6, 0, -13.7), yaw=-90, folder="Things", solid=[(0, 1.55, 0, 10, 3.1, 2.6)], parts=[
    *[("b", 10, 0.22, 0.84, 0, 2.99, z, 0, 0, 0, OLDWOOD, "WoodPlanks", "HitCrate") for z in (-0.87, 0, 0.87)],
    *[("b", 0.24, 2.88, 0.24, x, 1.44, z, 0, 0, 0, IRON, "Metal", "HitMetal") for x in (-4.7, 0, 4.7) for z in (-1.1, 1.1)],
    ("b", 9.8, 0.12, 2.3, 0, 0.7, 0, 0, 0, 0, IRON, "Metal", "HitMetal"), ("b", 9.8, 0.3, 0.1, 0, 2.72, 1.12, 0, 0, 0, IRON, "Metal", "HitMetal"), ("b", 2.4, 0.62, 2.0, 2.9, 2.55, 0.05, 0, 0, 0, STEEL, "Metal", "HitMetal"), ("b", 0.7, 0.08, 0.12, 2.9, 2.55, 1.12, 0, 0, 0, DARK, "Metal", "")])
add("Vise", model="Hd_Vice", at=S(9.62, 3.1, -9.5), yaw=-90, folder="Things")
add("VisePhone", model="It_Phone", at=S(8.86, 4.05, -9.5), rot=(0, 0, 90), yaw=0, attr={"Kind": "show", "Flag": "phoneInVise"})
add("ViseLever", at=S(8.7, 3.55, -9.5), yaw=-90, attr={"Kind": "lever", "Flag": "viseShut", "Open": {"rot": [0, 0, 160]}, "Seconds": 3.2, "Grip": 1}, parts=[("c", 1.3, 0.09, 0.09, 0, 0, 0, 0, 0, 90, STEEL, "Metal", "")])
B = lambda dx, dy, dz: S(11.93 - dz, 6.15 + dy, -14.2 + dx)  # a place on the board: right, up, away from it
add("Board", model="Hd_Board", at=S(11.93, 6.15, -14.2), yaw=-90, folder="Things", split={
    "hungOrder": ["Note_Order", "Wire_Order"], "hungPaper": ["Note_Paper"], "v23456": ["Photo_One", "Pic_One", "Wire_One", "Note_Map", "Wire_Map", "Note_Slip1"],
    "pinnedBook": ["Note_Slip2"], "v3456": ["Photo_Two", "Pic_Two", "Wire_Two", "Note_Fridays", "Wire_Fridays"], "v456": ["Photo_House", "Pic_House", "Wire_House", "Note_Slip3", "Photo_Three", "Pic_Three", "Wire_Three", "Photo_Vargo", "Pic_Vargo"],
    "v6": ["Photo_Four", "Pic_Four", "Wire_Four"], "v56": ["Note_Hill"]})
add("PaperHers", v="456", at=S(11.93, 7.0, -9.7), yaw=-90, parts=[("b", 1.35, 1.14, 0.02, 0, 0, 0.02, 0, 0, 2, PAPER, "SmoothPlastic", ""), ("b", 1.05, 0.5, 0.024, 0, 0.12, 0.022, 0, 0, 2, (96, 94, 90), "SmoothPlastic", "")])
add("HandLamp", model="Hd_TroubleLight", at=S(9.3, 8.6, -13.4), yaw=90, folder="Things")
add("ToolBox", model="Hd_ToolBox", at=S(10.6, 0.76, -16.6), yaw=-80, folder="Things")
# the nineteen pictures of your own back: five by four, the last place stays empty
add("Pictures", at=S(11.93, 5.2, -22.2), yaw=-90, attr={"Kind": "show", "Flag": "picturesPinned"}, parts=[
    ("b", 0.86, 0.62, 0.015, -2.1 + c * 1.05, 1.2 - r * 0.8, 0.02, 0, 0, (c * 7 + r * 5) % 5 - 2, (64 + (c * 5 + r * 3) % 4 * 9, 66 + (c * 5 + r * 3) % 4 * 8, 72 + (c * 5 + r * 3) % 4 * 6), "SmoothPlastic", "") for r in range(4) for c in range(5) if (r, c) != (3, 4)])
# --- Marco's stool. In H4 it is pushed to her, in H6 she sits on it at the table
STOOL = [("c", 0.2, 1.25, 1.25, 0, 1.62, 0, 0, 0, 90, OLDWOOD, "Wood", "HitWood"), ("c", 1.5, 0.12, 0.12, 0.4, 0.78, 0.3, 0, 0, 90, IRON, "Metal", ""), ("c", 1.5, 0.12, 0.12, -0.4, 0.78, 0.3, 0, 0, 90, IRON, "Metal", ""), ("c", 1.5, 0.12, 0.12, 0, 0.78, -0.45, 0, 0, 90, IRON, "Metal", "")]
add("Stool", v="12345", at=S(7.9, 0, -11.6), solid=[], attr={"Kind": "slide", "Flag": "stoolGiven", "Move": [0, 0, -4.8], "Seconds": 1.6, "Sound": "stool_push"}, parts=STOOL)
add("StoolTable", v="6", at=S(2.3, 0, -11.0), solid=[], parts=STOOL)
# --- the wreck of the green pickup. After the third visit it is gone: it stands at the end of the lane, and one has room for a table
TRUCK = [(0, 1.7, 0.03, 5.1, 3.4, 13.9), (0, 3.6, -0.2, 4.6, 3.2, 3.5)]
add("Truck", v="123", model="PickupBurnt", at=S(2.4, 0, -15.3), yaw=180, solid=TRUCK, stand=(5.26, 3.3, 13.98))
add("TruckLane", v="456", model="PickupBurnt", at=(-23.4, 0, -94.2), yaw=84, solid=TRUCK, stand=(5.26, 3.3, 13.98))
add("TruckGhost", v="456", at=S(2.4, 0, -15.3), parts=[
    ("b", 5.2, 0.012, 13.6, 0, 0.006, 0, 0, 0, 0, (134, 128, 120), "Concrete", "M1_ConcreteDry"), ("b", 0.4, 0.014, 15, -2.1, 0.008, 7.4, 0, 1.5, 0, (120, 114, 108), "Concrete", "M1_ConcreteDry"), ("b", 0.4, 0.014, 15, 2.1, 0.008, 7.4, 0, 1.5, 0, (120, 114, 108), "Concrete", "M1_ConcreteDry")])
add("RoofHole", model="Hd_RoofHole", at=S(2.4, 10, -16.5), folder="Things", stand="frame")
# --- the bonnet on two fruit crates: beside the cot, from the fourth visit on in the middle of the shop
add("TableBed", v="123", model="Hd_Table", at=S(-6.35, 0, -16.85), yaw=90)
add("Table", v="456", model="Hd_Table", at=S(2.3, 0, -14.0))
add("SeatCrate", v="456", model="KnifeCrate", at=S(2.3, 0, -17.2), solid=[], scale=0.86)
add("StoveBed", v="123", model="Hd_Stove", at=S(-6.6, 2.15, -15.6), yaw=90)
add("ClockBed", v="123", at=S(-5.6, 2.15, -18.6), yaw=60, attr={"Id": "clock"}, parts=[("c", 0.3, 0.62, 0.62, 0, 0.36, 0, 0, 90, 0, (64, 74, 72), "Metal", ""), ("c", 0.02, 0.52, 0.52, 0, 0.36, 0.16, 0, 90, 0, WHITE, "SmoothPlastic", "")])
add("MugBed", v="123", model="It_Mug", at=S(-6.9, 2.15, -17.2), yaw=40)
add("ShelfBurnt", v="456", model="Hd_BurntShelf", at=S(-7.2, 0, -16.8), yaw=90)
# --- the cot, head at the back wall: from there one sees both doors
add("Cot", model="Hd_Cot", at=S(-6.4, 0, -22.7), folder="Things")
add("Case", v="2", model="It_RifleCase", at=S(-6.4, 1.62, -21.9), yaw=84, attr={"Kind": "item", "Id": "case"})
add("SaltSteps", v="2", at=S(0, 0, 0), parts=[("b", 0.4, 0.012, 0.95, x + (0.42 if i % 2 else -0.42), 0.012 if z < 0 else 0.02, z, 0, a, 0, (226, 226, 220), "Sand", "")
    for i, (x, z, a) in enumerate([(-3.6, 14.2, -14), (-3.0, 11.9, -14), (-2.4, 9.6, -14), (-1.8, 7.3, -14), (-1.2, 5.0, -12), (-0.8, 2.7, -8), (-0.5, 0.4, -4), (-0.5, -2.0, 0), (-0.6, -4.4, 4), (-0.9, -6.8, 8), (-1.5, -9.1, 14), (-2.0, -11.4, 10), (-2.4, -13.7, 8), (-2.7, -16.0, 6), (-3.0, -18.3, 8), (-3.5, -20.4, 30)])])
# --- back wall: six nails
add("PhotoRail", at=S(0, 6.5, -26), folder="Things", parts=[("b", 8.2, 0.34, 0.1, 0, 0, 0.05, 0, 0, 0, OLDWOOD, "Wood", "HitWood"), *[("b", 0.05, 0.05, 0.24, x, 0, 0.18, 0, 0, 0, STEEL, "Metal", "") for x in (-3.3, -1.95, -0.55, 0.75, 2.1, 3.4)]])
for _i, _x in enumerate((-3.3, -1.95, -0.55, 0.75, 2.1, 3.4)):
    add("Photo%d" % (_i + 1), model="It_Photo%d" % (_i + 1), at=S(_x, 4.9 if _i == 0 else 5.6, -25.95), attr={"Kind": "show", "Flag": "photo%d" % (_i + 1)})
# --- soot, ash
add("SootLeft", model="Hd_SootWall", at=S(-8.03, 0, -18.6), yaw=90, folder="Things", soot=True)
add("SootRight", model="Hd_SootWall", at=S(11.93, 0, -20.6), yaw=-90, folder="Things", soot=True)
add("SootCeil", model="Hd_SootCeil", at=S(-2.6, 9.98, -8.6), folder="Things", soot=True)
add("SootBand", model="Hd_SootBand", at=S(0, 9.98, -25.97), folder="Things", soot=True)
add("AshHeap", model="Hd_AshHeap", at=S(8.7, 0, -2.9), yaw=20, folder="Things", scale=0.72)
# --- H3: the frame that was his
add("Frame", v="3", model="It_Photo1", at=S(10.0, 3.1, -12.2), yaw=95, attr={"Kind": "slide", "Flag": "frameTurned", "Open": {"rot": [0, 178, 0]}, "Seconds": 1.1})
# --- H4: what she brings
add("Laptop", v="45", model="It_Laptop", at=S(10.4, 3.1, -16.3), yaw=-90)
add("Radio", v="456", model="It_RadioSet", at=S(11.0, 3.1, -18.0), yaw=-100)
add("LampHers", v="456", model="Hd_StandLamp", at=S(10.9, 3.1, -17.6), yaw=-30, scale=0.8)
add("Folder", v="456", model="It_Folder", at=S(9.9, 3.1, -14.7), yaw=-84)
add("Papers", v="456", at=S(9.95, 3.1, -13.3), yaw=-90, attr={"Kind": "slide", "Flag": "papersStraight", "Open": {"rot": [0, 11, 0]}, "Seconds": 0.5}, parts=[("b", 0.85, 0.05, 1.1, 0, 0.03, 0, 0, -9, 0, PAPER, "SmoothPlastic", ""), ("b", 0.85, 0.02, 1.1, 0.1, 0.065, 0.04, 0, -14, 0, WHITE, "SmoothPlastic", "")])
# --- H5: money, envelopes
add("Money", v="5", model="CashBlock", at=S(11.0, 3.1, -12.0), yaw=-88)
add("MoneyB", v="5", model="CashStack", at=S(10.9, 3.1, -14.4), yaw=-70)
for _i, (_n, _z) in enumerate((("shoe", -11.2), ("laundry", -12.5), ("sal", -13.8))):
    add("Envelope_" + _n, v="5", model="FridayEnvelope", at=S(9.7, 3.1, _z), yaw=-90 + (_i - 1) * 6, attr={"Kind": "item", "Id": "taken_" + _n})
    add("Cash_" + _n, model="CashBundle", at=S(9.7, 3.19, _z), yaw=-90 + (_i - 1) * 6, attr={"Kind": "show", "Flag": "paid_" + _n})
for _i, _n in ((1, 2), (2, 6), (3, 6)):  # 2, 8, 14 envelopes on the bench
    add("Names%d" % _i, attr={"Kind": "show", "Flag": "bags%d" % _i}, at=S(11.2, 3.1, -9.9 - (_i - 1) * 0.0), yaw=-90, parts=[("b", 0.98, 0.06, 0.62, (_i - 1) * 1.1 - 0.2, 0.03 + k * 0.062, 0, 0, (k * 37 % 9) - 4, 0, (176, 142, 96), "SmoothPlastic", "") for k in range(_n)])
    add("Bag%d" % _i, model="MoneyBag", at=S(7.7 - (_i % 2) * 0.5, 0, -17.6 - _i * 1.9), yaw=70 + _i * 24, attr={"Kind": "show", "Flag": "bags%d" % _i})
add("FoodHers", at=S(9.9, 3.1, -15.4), yaw=-80, attr={"Kind": "show", "Flag": "foodGiven"}, parts=[("b", 0.9, 1.15, 0.6, 0, 0.58, 0, 0, 0, 0, (168, 132, 92), "SmoothPlastic", ""), ("c", 0.72, 0.42, 0.42, 0.8, 0.36, 0.1, 0, 0, 90, RED, "Metal", ""), ("c", 0.72, 0.42, 0.42, 1.25, 0.36, -0.15, 0, 0, 90, RED, "Metal", "")])
# --- H6: table with the laptop, photo 4 and two newspapers. The torch lies there too
add("LaptopTable", v="6", model="It_Laptop", at=S(0.7, 2.15, -13.6), yaw=160)
add("Photo4Table", v="6", model="It_Photo6", at=S(2.5, 2.2, -14.3), rot=(-90, 0, 0), yaw=0)
add("NewsMine", v="6", at=S(3.6, 2.16, -13.6), yaw=180, attr={"Kind": "slide", "Flag": "newsTurned", "Open": {"rot": [0, 180, 0]}, "Seconds": 1.2}, parts=[("b", 1.35, 0.03, 1.14, 0, 0.015, 0, 0, 0, 0, PAPER, "SmoothPlastic", ""), ("b", 1.05, 0.034, 0.5, 0, 0.017, 0.12, 0, 0, 0, (96, 94, 90), "SmoothPlastic", "")])
add("NewsHers", v="6", at=S(2.1, 2.19, -13.2), yaw=172, attr={"Kind": "slide", "Flag": "newsTurned", "Open": {"rot": [0, 186, 0]}, "Seconds": 1.35}, parts=[("b", 1.35, 0.03, 1.14, 0, 0.015, 0, 0, 0, 0, PAPER, "SmoothPlastic", ""), ("b", 1.05, 0.034, 0.5, 0, 0.017, 0.12, 0, 0, 0, (96, 94, 90), "SmoothPlastic", "")])
# --- outside: the sign that knocks, the steps to reach its bare bolt (H6), Rosa's van, the camera of the street
add("Sign", model="MarcoSign", at=(20, 11.5, -52.6), mat=(0.999, -0.0436, 0, 0.0436, 0.999, 0, 0, 0, 1), attr={"Knock": True, "KnockFlag": "!signFixed"})
add("SignBolt", at=(12.15, 10.72, -52.28), folder="Things", parts=[("c", 0.5, 0.17, 0.17, 0, 0, 0, 0, 90, 0, STEEL, "Metal", "")])
add("SignNut", at=(12.15, 10.72, -52.12), attr={"Kind": "show", "Flag": "signFixed"}, parts=[("c", 0.14, 0.36, 0.36, 0, 0, 0, 0, 90, 0, (190, 150, 70), "Metal", "")])
add("SignNoise", at=(12.4, 10.9, -52.6), folder="Things", attr={"Noise": "sign_knock", "Every": 4, "Flag": "-signFixed", "Rain": False}, parts=[("b", 0.3, 0.3, 0.3, 0, 0, 0, 0, 0, 0, DARK, "SmoothPlastic", "", 1)])
add("Steps", v="6", at=(12.4, 0, -50.2), solid=[(0, 3.5, 0, 4.2, 0.2, 2.8), (-1.95, 1.75, 0, 0.3, 3.5, 2.6), (1.95, 1.75, 0, 0.3, 3.5, 2.6)], ramp=[(2.1, 6.5, 0, 3.6, -1.3, 1.3)], parts=[
    *[("b", 4.2, 0.2, 0.88, 0, 3.5, z, 0, 0, 0, WOOD, "WoodPlanks", "HitCrate") for z in (-0.95, 0, 0.95)], *[("b", 0.24, 3.4, 0.24, x, 1.7, z, 0, 0, 0, OLDWOOD, "Wood", "HitWood") for x in (-1.95, 1.95) for z in (-1.2, 1.2)],
    *[("b", 0.18, 0.18, 2.4, x, 1.4, 0, 0, 0, 0, OLDWOOD, "Wood", "HitWood") for x in (-1.95, 1.95)], *[("b", 1.12, 0.16, 2.6, 2.65 + i * 1.1, 2.82 - i * 0.9, 0, 0, 0, 0, WOOD, "WoodPlanks", "HitCrate") for i in range(4)],
    *[("b", 5.6, 0.3, 0.16, 4.35, 1.62, z, 0, 0, -39.3, OLDWOOD, "Wood", "HitWood") for z in (-1.3, 1.3)]])
add("ToolWrench", v="6", at=(12.9, 3.62, -49.5), yaw=70, attr={"Kind": "item", "Id": "wrench"}, parts=[("b", 0.2, 0.12, 1.7, 0, 0.07, 0, 0, 0, 0, STEEL, "Metal", ""), ("b", 0.6, 0.14, 0.4, 0, 0.08, -0.95, 0, 0, 0, STEEL, "Metal", ""), ("b", 0.26, 0.14, 0.34, 0, 0.08, 0.2, 0, 0, 0, (232, 226, 206), "SmoothPlastic", "")])
add("Van", model="RosaVan", at=(17, -0.6, -39.6), yaw=90, attr={"Kind": "car", "Flag": "van", "Path": "van_in"}, stand="van", seats={"SeatDriver": (-1.62, 3.35, -3.6), "SeatPassenger": (1.62, 3.35, -3.6)})
add("StreetCamera", model="StreetCamera", at=(9.5, 13, -0.02), yaw=180, attr={"Kind": "camera", "Id": "streetcam"})
add("CamLight", at=(9.5, 13.12, -1.28), attr={"Kind": "dark", "Flag": "camOff", "Delay": 0}, parts=[("b", 0.13, 0.13, 0.1, 0, 0, 0, 0, 0, 0, (255, 40, 28), "Neon", "")])
add("SpyPhone", at=(12.4, 13.4, -0.12), yaw=180, attr={"Kind": "show", "Flag": "spyPhone"}, glow=((206, 224, 255), 1.1, 9), parts=[("b", 0.42, 0.72, 0.06, 0, 0, 0, 0, 12, 4, (214, 228, 255), "Neon", "")])
# --- Sal
add("SalDoor", model="DoorGlass", at=(-19.42, 0, 0.75), yaw=180, only=["Leaf", "Handle", "Glass"], solid=[(2.08, 3.65, -0.085, 4.13, 7.3, 0.2)], attr={"Kind": "door", "Flag": "salDoor", "Angle": 98, "Seconds": 1.0, "Sound": "door_bell", "SoundShut": "door_shut"})
add("SalDoorFrame", model="DoorGlass", at=(-19.42, 0, 0.75), yaw=180, only=["Frame"], solid=[], folder="Things", mirror=True)
for _n, _x0, _x1 in (("W", -31.5, -25.1), ("E", -17.1, -9.5)):
    _w, _m, _h = _x1 - _x0, (_x0 + _x1) / 2, 5.4
    add("SalWindow" + _n, at=(_m, 2.6, 0.5), folder="Things", solid=[(0, _h / 2, 0, _w, _h, 0.2)], parts=[
        ("b", _w, _h, 0.06, 0, _h / 2, 0, 0, 0, 0, (196, 210, 212), "Glass", "", 0.72), ("b", _w, 0.24, 0.5, 0, 0.12, 0, 0, 0, 0, (74, 80, 76), "Wood", "HitWood"), ("b", _w, 0.24, 0.5, 0, _h - 0.12, 0, 0, 0, 0, (74, 80, 76), "Wood", "HitWood"),
        *[("b", 0.24, _h, 0.5, x, _h / 2, 0, 0, 0, 0, (74, 80, 76), "Wood", "HitWood") for x in (-_w / 2 + 0.12, _w / 2 - 0.12, 0)], ("b", _w, 0.14, 0.3, 0, 4.1, 0, 0, 0, 0, (74, 80, 76), "Wood", "HitWood")])
    add("SalBlindDown" + _n, at=(_m, 2.6, 0.98), attr={"Kind": "hide", "Flag": "salOpen"}, parts=[("b", _w - 0.1, 0.3, 0.05, 0, 0.3 + k * 0.4, 0, 38, 0, 0, (188, 180, 158), "SmoothPlastic", "") for k in range(13)])
    add("SalBlindUp" + _n, at=(_m, 2.6, 0.98), attr={"Kind": "show", "Flag": "salOpen"}, parts=[("b", _w - 0.1, 0.5, 0.14, 0, 5.1, 0, 0, 0, 0, (188, 180, 158), "SmoothPlastic", "")])
add("Counter", at=(-22, 0, 10), folder="Things", solid=[(0, 1.7, 0, 15, 3.4, 2.4)], parts=[
    ("b", 15.3, 0.18, 2.7, 0, 3.31, 0, 0, 0, 0, (168, 160, 144), "Marble", ""), ("b", 15, 3.22, 2.2, 0, 1.61, 0.1, 0, 0, 0, GREEN, "SmoothPlastic", ""), ("b", 15.3, 0.12, 0.1, 0, 3.31, -1.36, 0, 0, 0, STEEL, "Metal", ""), ("b", 15, 0.4, 0.2, 0, 0.2, -1.02, 0, 0, 0, STEEL, "Metal", ""), ("c", 14.6, 0.16, 0.16, 0, 0.75, -1.45, 0, 0, 0, STEEL, "Metal", "")])
for _i, _x in enumerate((-27.6, -25.0, -15.8)):
    add("SalStool%d" % (_i + 1), at=(_x, 0, 7.4), folder="Things", solid=[(0, 1.2, 0, 1.0, 2.4, 1.0)], parts=[("c", 0.24, 1.35, 1.35, 0, 2.3, 0, 0, 0, 90, RED, "SmoothPlastic", ""), ("c", 2.2, 0.26, 0.26, 0, 1.1, 0, 0, 0, 90, STEEL, "Metal", ""), ("c", 0.1, 1.2, 1.2, 0, 0.05, 0, 0, 0, 90, STEEL, "Metal", "")])
add("SalBack1", model="KitchenBase", at=(-30.2, 0, 18.6), yaw=180, folder="Things", solid=[(0, 1.45, 1.1, 3, 2.9, 2.2)])
add("SalBack2", model="Stove", at=(-27.4, 0, 17.4), yaw=180, folder="Things", solid=[(0, 1.4, 0, 2.2, 2.8, 2.1)])
add("SalBack3", model="KitchenSink", at=(-24.3, 0, 18.6), yaw=180, folder="Things", solid=[(0, 1.45, 1.1, 3.6, 2.9, 2.2)])
add("SalBack4", model="KitchenDrawers", at=(-21.4, 0, 18.6), yaw=180, folder="Things", solid=[(0, 1.45, 1.1, 1.8, 2.9, 2.2)])
add("SalBack5", model="KitchenBase", at=(-18.9, 0, 18.6), yaw=180, folder="Things", solid=[(0, 1.45, 1.1, 3, 2.9, 2.2)])
add("SalFridge", model="Fridge", at=(-15.6, 0, 18.5), yaw=180, folder="Things", solid=[(0, 2.9, 1.1, 2.5, 5.8, 2.3)])
add("SalKettle", model="Kettle", at=(-27.6, 2.88, 17.4), yaw=150, folder="Things")
add("SalKitchenDoor", at=(-11.2, 0, 18.6), folder="Things", parts=[("b", 3.6, 7.2, 0.16, 0, 3.6, -0.08, 0, 0, 0, (126, 118, 100), "Wood", "HitWood"), ("b", 1.1, 1.3, 0.18, 0, 5.2, -0.09, 0, 0, 0, (40, 42, 44), "Glass", "")])
for _n, _x in (("E", -13.3), ("W", -28.3)):
    add("SalTable" + _n, at=(_x, 0, 3.5), folder="Things", solid=[(0, 1.45, 0, 2.8, 2.9, 2.6)], parts=[("b", 2.9, 0.16, 2.7, 0, 2.82, 0, 0, 0, 0, (168, 160, 144), "Marble", ""), ("c", 2.7, 0.3, 0.3, 0, 1.36, 0, 0, 0, 90, STEEL, "Metal", ""), ("c", 0.12, 1.7, 1.7, 0, 0.06, 0, 0, 0, 90, STEEL, "Metal", "")])
    for _s, _d in (("L", -2.45), ("R", 2.45)):
        add("SalChair" + _n + _s, model="ChairKitchen", at=(_x + _d, 0, 3.5), yaw=90 if _d < 0 else -90, folder="Things", solid=[])
add("SalLamp1", model="CeilingLamp", at=(-24, 9.6, 10), folder="Things")
add("SalLamp2", model="CeilingLamp", at=(-14.5, 9.6, 6), folder="Things")
add("SalEnvelope", model="FridayEnvelope", at=(-18.6, 3.42, 9.6), yaw=170, attr={"Kind": "show", "Flag": "envelopeDown"})
add("SalCans", at=(-17.4, 3.42, 9.8), attr={"Kind": "show", "Flag": "cansOut"}, parts=[("c", 0.72, 0.42, 0.42, 0, 0.36, 0, 0, 0, 90, RED, "Metal", ""), ("c", 0.72, 0.42, 0.42, 0.55, 0.36, 0.2, 0, 0, 90, RED, "Metal", "")])
add("SalBag", at=(-19.6, 3.42, 9.8), attr={"Kind": "show", "Flag": "bagPacked"}, parts=[("b", 1.1, 1.5, 0.75, 0, 0.75, 0, 0, 8, 0, (168, 132, 92), "SmoothPlastic", "")])
# --- the lane
add("LaneGate", model="DoorSteel", at=(31.0, 0, -96.53), yaw=-90, folder="Things", solid=[(2.08, 3.75, -0.4, 4.5, 7.5, 0.6)])
add("CanBench", model="Hd_CanBench", at=(-8.4, 0, -90.6), yaw=86, folder="Things")
for _i, (_x, _y, _z) in enumerate(((8, 2.92, -96.4), (3, 3.72, -88.1), (-1.6, 3.46, -95.6), (-8.4, 1.8, -90.4), (-15.6, 3.62, -95.4))):
    add("Can%d" % (_i + 1), model="Hd_Can", scale=1.7, at=(_x, _y, _z), yaw=_i * 40, solid=[], attr={"Kind": "can", "Id": "can%d" % (_i + 1)}, colour=RED)
add("Sacks1", v="123", model="Hd_SackWall", at=(-27.8, 0, -96), yaw=90)
add("Sacks2", v="123", model="Hd_SackWall", at=(-27.8, 0, -90), yaw=90)

# ===================================================================== edges: only he feels them
EDGE = [("W", (-41.2, -40.9, -2, 40, -60, 0)), ("E", (45, 45.3, -2, 40, -60, 0)), ("Alley", (-7, 7, 0, 40, 2.4, 2.8)), ("LaneTop", (-31, 31, 11, 40, -99.3, -99)), ("LaneTopN", (-31, 31, 11, 40, -87.2, -86.9)), ("LaneTopW", (-31.3, -31, 14, 40, -99, -87)), ("LaneTopE", (31, 31.3, 14, 40, -99, -87))]

# ===================================================================== places. Mark = x, y, z, looks at x, z
M = {}


def mark(name, at, look, **attr):
    M[name] = (at, look, attr)


def sm(name, x, z, lx, lz, **attr):  # a mark in the shop
    a, b = S(x, 0, z), S(lx, 0, lz)
    M[name] = (a, (b[0], b[2]), attr)


# where he stands at the beginning, and after every black picture
sm("H1_Start", 1.6, 7.6, -1.6, -4)
sm("H1_Evening", -3.0, -20.6, 2, -8)
sm("H2_Start", 0.4, 4.2, 0, -4)
mark("H2_Morning", (4.5, 0, -47.2), (-9, -13))
sm("H3_Start", 1.8, -2.4, 9.6, -12)
sm("H4_Start", -3.6, -2.4, -8, -2.4)
sm("H4_Night", -2.9, -18.6, 8, -16)
sm("H5_Start", 6.2, -12.6, 11, -12.6)
sm("H5_Back", 0.6, 3.6, 4, -10)
mark("H6_Start", (21.5, 0, -47.6), (12.2, -52.6))
sm("After", 0.6, -4.6, -2, -20)  # the hideout stays open
# where he stands for a hand
sm("Hook", -4.8, -2.4, -8, -2.4)
sm("Cart", -0.6, 6.2, -1.2, 2)
sm("CartTop", -3.4, -2.0, -3.4, -4.4)
sm("GunWall", -3.7, -8.4, -8, -8.4)
sm("Calendar", 4.4, -5.9, 7.6, -5.9)
sm("BoardView", 7.4, -14.2, 11.9, -14.2)
sm("Pictures", 8.2, -22.2, 11.9, -22.2)
sm("Lamp", -2.2, -7.0, 0.5, 0)
sm("Cot", -3.2, -21.8, -6.4, -22.4)
sm("Vise", 7.0, -9.5, 10, -9.5)
sm("PhotoWall", 0, -24.0, 0, -26)
sm("BackDoor", 8.6, -23.4, 8.6, -27)
sm("SeatYou", 2.3, -17.2, 2.3, -11)
sm("ShutterIn", -4.6, -2.4, -7, -1)
mark("Lane", (26.6, 0, -90.6), (10, -94))
mark("LaneShoot", (21, 0, -93.4), (-15, -93.4))
mark("CurbYou", (3.5, 0, -46.4), (-9, -13))
mark("VanDoor", (12.8, 0, -46.6), (12.8, -40))
mark("SalDoorOut", (-21.5, 0, -2.6), (-21.5, 4))
mark("CounterYou", (-18.6, 0, 7.0), (-18.6, 12.6))
mark("SignYou", (12.2, 3.6, -50.0), (12.15, -52.6))
# Sal
mark("SalCounter", (-18.6, 0, 12.9), (-18.6, 7))
mark("SalWork", (-27.4, 0, 14.6), (-27.4, 18))
mark("SalSweep1", (-17, 0, -13.2), (-10, -13.2))
mark("SalSweep2", (-10.5, 0, -13.6), (-4, -14))
mark("SalSweep3", (-4.2, 0, -13.6), (3.5, -46))
mark("SalDoorIn", (-21.5, 0, 3.4), (-21.5, -3))
# Elena
mark("ElenaIn1", (20.4, 0, -47.0), (19.4, -56))
sm("ElenaIn2", 1.4, 1.4, 4, -6)
sm("ElenaIn3", 5.4, -7.2, 8, -12)
sm("ElenaStool", 7.9, -11.6, 11, -11.6, Seat=True, Height=1.72)
sm("ElenaUp", 6.6, -13.4, 11, -13.4)
sm("ElenaPapers", 7.9, -13.6, 11, -13.6)
sm("ElenaRadio", 1.2, -8.4, -1.6, -8.2)
sm("YouRadio", -1.6, -8.2, 1.2, -8.4)
sm("ElenaLaptop", 7.9, -16.3, 11, -16.3)
sm("ElenaBoard", 7.6, -17.4, 11.9, -14.2)
sm("ElenaVise", 6.4, -8.0, 9.6, -9.5)
sm("ElenaTable", 2.3, -11.0, 2.3, -17, Seat=True, Height=1.72)
# Rosa, the spy, the one with the umbrella
mark("RosaDoor", (17.6, 0, -47.4), (18, -58))
mark("SpyWindow", (12.4, 11, 1.6), (18, -60))
mark("FridayStart", (23.6, 0, -1.6), (20.6, -15))
mark("FridayCurb", (20.9, 0, -14.1), (18.6, -60))
mark("FridayRoad", (20.4, -0.6, -18.0), (18.6, -60))

AREAS = {  # one name may have several boxes
    "STREET": [(-40.5, 44.6, -2, 14, -60, -0.2)],
    "CROSS": [(-40.5, 44.6, -2, 6, -44, -16)],
    "CURB_SHOP": [(-6, 34, -1, 6, -49.5, -44.4)],
    "FRONT": [(10, 30, 0, 9, -60, -52)],
    "SHOP": [SB(-8.05, 11.95, 0, 9, -26, -1.0)],
    "TOOLWALL": [SB(-8.05, -1.6, 0, 9, -14.8, -5.6)],
    "HOOKS": [SB(-8.05, -3.0, 0, 9, -3.3, -1.0)],
    "BENCH": [SB(5.4, 11.95, 0, 9, -19, -8)],
    "TABLE": [SB(-1.6, 6.2, 0, 9, -18.6, -9.6)],
    "COT": [SB(-8.05, -1.4, 0, 9, -26, -19)],
    "PHOTOWALL": [SB(-4.2, 4.4, 0, 9, -26, -22.4)],
    "LANE": [(-31, 31, 0, 10, -99, -87.3)],
    "CURB_SAL": [(-36, 4, -1, 6, -15.6, -0.2)],
    "DINER": [(-32.5, -8.5, 0, 9, 1.0, 18.6)],
    "COUNTER": [(-24, -14, 0, 9, 4.6, 8.8)],
    "SIGN": [(10.2, 14.6, 3, 9, -51.7, -48.7)],
}

USES = {  # id: place, words of src/client/Props.client.lua
    # H1
    "cart": (S(-0.9, 3.4, 4.0), {"Verb": "PUSH", "Hold": 1.6, "Flag": "cartHome", "Reach": 7}),
    "guns": (S(-7.7, 5.2, -8.4), {"Verb": "HANG", "Reach": 7, "Again": True}),
    "order": (B(-2.72, -0.72, 0.15), {"Verb": "PIN", "Label": "WORK ORDER", "Reach": 7}),
    "paper": (B(-1.42, 1.42, 0.15), {"Verb": "PIN", "Label": "NEWSPAPER", "Reach": 7}),
    "calendar": (S(7.5, 5.4, -5.9), {"Verb": "HANG", "Label": "CALENDAR"}),
    "phone": (S(-6.9, 2.4, -17.0), {"Verb": "PICK UP"}),
    "cot": (S(-5.2, 2.0, -22.0), {"Verb": "SLEEP", "Hold": 0.8}),
    "tool": (S(-3.4, 3.4, -4.4), {"Verb": "PEEL", "Hold": 1.2, "Reach": 6.5}),
    "van": ((12.8, 3.4, -44.2), {"Verb": "GET IN", "Reach": 7, "Need": "van"}),
    # H2
    "shutter": (S(0, 1.5, -0.6), {"Verb": "LIFT", "Hold": 1.2, "Flag": "shutter", "Reach": 7}),
    "case": (S(-5.6, 2.2, -21.9), {"Verb": "TAKE", "Label": "CASE"}),
    "pictures": (S(11.7, 5.2, -22.2), {"Verb": "PIN", "Hold": 1.8, "Label": "NINETEEN PICTURES"}),
    "lamp": (S(-3.4, 5.2, -5.2), {"Verb": "LIGHT", "Flag": "lamp", "Toggle": True, "VerbOn": "LIGHT OFF", "Reach": 6.5}),
    # H3
    "frame": (S(9.8, 3.7, -12.2), {"Verb": "TURN", "Flag": "frameTurned", "Need": "v3"}),
    "notebook": (B(-0.52, -0.02, 0.15), {"Verb": "PIN", "Label": "NOTEBOOK", "Reach": 7}),
    "clock": (S(-5.6, 2.6, -18.6), {"Verb": "SET", "Label": "ALARM CLOCK"}),
    # H4
    "cap": (S(-7.7, 5.5, -2.9), {"Verb": "HANG", "Label": "CAP"}),
    "board": (B(0.3, -0.95, 0.15), {"Verb": "LOOK", "Reach": 7}),
    "stool": (S(7.9, 1.8, -11.6), {"Verb": "PUSH", "Hold": 0.8, "Flag": "stoolGiven", "Need": "v4,night"}),
    # H5
    "pay_shoe": (S(9.7, 3.4, -11.2), {"Verb": "PUT", "Label": "SHOE MAN"}),
    "pay_laundry": (S(9.7, 3.4, -12.5), {"Verb": "PUT", "Label": "LAUNDRY"}),
    "pay_sal": (S(9.7, 3.4, -13.8), {"Verb": "PUT", "Label": "SAL"}),
    "vise": (S(8.8, 3.9, -9.5), {"Verb": "TURN", "Hold": 4}),
    "photo4": (S(7.5, 4.0, -5.85), {"Verb": "PIN", "Label": "PHOTO"}),
    "salDoor": ((-22.6, 3.6, 0.2), {"Verb": "OPEN", "Flag": "salDoor", "Need": "salOpen", "Reach": 7}),
    "envelope": ((-18.6, 3.7, 9.2), {"Verb": "PUT DOWN", "Label": "ENVELOPE"}),
    "bag": ((-19.6, 4.2, 9.4), {"Verb": "TAKE", "Label": "FOOD"}),
    "food": (S(9.8, 3.8, -15.4), {"Verb": "PUT", "Label": "FOOD"}),
    # H6
    "wrench": ((12.9, 3.9, -49.5), {"Verb": "PEEL", "Hold": 1.2, "Reach": 6.5}),
    "nut": ((12.15, 10.5, -52.2), {"Verb": "TURN", "Hold": 4.5, "Reach": 8}),
    "shutterDown": (S(-6.3, 4.6, -1.3), {"Verb": "PULL DOWN", "Hold": 1.0}),
    "seat": (S(2.3, 1.7, -17.0), {"Verb": "SIT"}),
    "light": (S(2.7, 2.5, -14.2), {"Verb": "LIGHT", "Reach": 8}),
    # always
    "backdoor": (S(7.6, 3.4, -26.4), {"Verb": "OPEN", "VerbOn": "CLOSE", "Flag": "backdoor", "Toggle": True, "Reach": 6.5}),
    **{"photo%d" % (i + 1): (S(x, 5.4, -25.8), {"Verb": "LOOK", "Photo": True, "Need": "photo%d" % (i + 1), "Again": True, "Always": True, "Reach": 5}) for i, x in enumerate((-3.3, -1.95, -0.55, 0.75, 2.1, 3.4))},
}

PATHS = {  # name: points on the ground of the car, attributes of the folder
    "van_in": ([(112, -0.6, -24), (78, -0.6, -24), (58, -0.6, -25), (40, -0.6, -31), (27, -0.6, -38.2), (17, -0.6, -39.6)], {"Speed": 24, "Stop": True}),
    "van_out": ([(17, -0.6, -39.6), (4, -0.6, -38.2), (-20, -0.6, -33.4), (-60, -0.6, -30), (-112, -0.6, -30)], {"Speed": 26, "Start": True}),
}

CAMS = {  # name: eye, looks at
    "Calendar": (S(4.6, 5.0, -5.4), S(7.6, 5.2, -5.9)), "Window": (S(-2.2, 4.5, -7.0), (12.4, 13.4, 0)), "Twenty": ((12.2, 13.8, -0.7), (18.2, 3.6, -57)), "Vise": (S(7.0, 4.6, -9.1), S(8.9, 3.9, -9.5)),
    "Table": (S(2.3, 3.9, -17.0), S(2.3, 3.7, -11)), "Counter": ((-18.6, 4.5, 7.0), (-18.6, 4.4, 13)), "Street": ((18.65, 4.3, -5.2), (18.65, 6.4, -60)), "Sign": ((12.2, 8.1, -50.0), (12.15, 10.7, -52.5)),
    "Shop": (S(1.6, 4.5, 7.6), S(-0.6, 3.8, -12)), "GunWall": (S(-2.6, 4.6, -8.4), S(-8, 5.2, -8.4)), "Board": (S(6.6, 4.6, -14.2), S(11.9, 5.7, -14.2)), "Lane": ((25.6, 4.5, -92), (-10, 3.6, -94)),
}
