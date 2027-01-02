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


ASH, LOW, TOP = (66, 62, 60), (104, 112, 106), (92, 82, 74)
BRICK = (172, 150, 136)  # burnt plaster over the line, under it, ceiling: the numbers of RS.Sets.ShopBurnt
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
    ("ShopFloor", "ConcreteDry", (10, 30, -1, 0, -86, -60), (150, 138, 124)),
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
    ("MarcoUp", (10, 30, 10.8, 30, -72, -60), "BrickSoot"), ("LaneBacks", (-38, 32, -1, 20, -103, -99), "BrickGrey"),
    ("MarcoWallR", (10, 11.5, -1, 10.8, -60.6, -60), "BrickSoot"), ("MarcoWallM", (24.6, 30, -1, 10.8, -60.6, -60), "BrickSoot"), ("MarcoOver", (11.5, 24.6, 8.6, 10.8, -60.6, -60), "BrickSoot"),
]


def two(name, x0, x1, z0, z1, y0=0, y1=10, wall=BRICK, low=LOW):
    """a wall of the shop: dark under 3, burnt plaster over it. x0.. in the shop. The name is the one in RS.Sets.ShopBurnt.Inside: when the set is there it gives the look, this one stays as the body"""
    out = []
    if y0 < 3:
        out.append((name + "Low", "Plaster", SB(x0, x1, y0, min(3, y1), z0, z1), low))
    if y1 > 3:
        out.append((name, "BrickSoot", SB(x0, x1, max(3, y0), y1, z0, z1), wall))
    return out


DX0, DX1 = 6.35, 10.85  # the back door, in the shop
SHOP = [
    *two("WallLeft", -8.55, -8.05, -26, 0), *two("WallRight", 11.95, 12.45, -26, 0),
    *two("FrontL", -8.05, -6.55, -0.95, -0.6), *two("FrontM", 6.55, 6.85, -0.95, -0.6), *two("FrontR", 10.35, 11.95, -0.95, -0.6),
    *two("FrontOver", -8.05, 11.95, -0.95, -0.6, 8.6, 10), *two("FrontDoorOver", 6.85, 10.35, -0.95, -0.6, 7.25, 8.6),
    *two("Pillar", 7.6, 9.2, -6.7, -5.1),
    ("RollBox", "Steel", SB(-6.85, 6.85, 8.7, 9.95, -2.15, -0.95), (62, 56, 54)),
]
TRUCKX = 1.0  # the wreck stands 1.4 further left than in the film: so there is a way on both sides of the bench
HOLE = (TRUCKX - 2.6, TRUCKX + 2.6, -18.7, -14.3)  # the fire went through the ceiling over the truck: x0, x1, z0, z1 in the shop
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
    ("SalIn1", "Plaster", (-32.5, -31.5, 0, 9.6, 0.5, 0.9), CREAM), ("SalIn2", "Plaster", (-31.5, -25.1, 0, 2.6, 0.5, 0.9), GREEN), ("SalIn3", "Plaster", (-31.5, -25.1, 8, 9.6, 0.5, 0.9), CREAM),
    ("SalIn4", "Plaster", (-25.1, -23.75, 0, 9.6, 0.5, 0.9), CREAM), ("SalIn5", "Plaster", (-23.75, -19.25, 7.5, 9.6, 0.5, 0.9), CREAM), ("SalIn6", "Plaster", (-19.25, -17.1, 0, 9.6, 0.5, 0.9), CREAM),
    ("SalIn7", "Plaster", (-17.1, -9.5, 0, 2.6, 0.5, 0.9), GREEN), ("SalIn8", "Plaster", (-17.1, -9.5, 8, 9.6, 0.5, 0.9), CREAM), ("SalIn9", "Plaster", (-9.5, -8.5, 0, 9.6, 0.5, 0.9), CREAM),
    ("SalWLow", "Tiles", (-33.1, -32.5, 0, 3.4, 0, 19.2), GREEN), ("SalW", "Plaster", (-33.1, -32.5, 3.4, 9.6, 0, 19.2), CREAM),
    ("SalELow", "Tiles", (-8.5, -7.9, 0, 3.4, 0, 19.2), GREEN), ("SalE", "Plaster", (-8.5, -7.9, 3.4, 9.6, 0, 19.2), CREAM),
    ("SalBLow", "Tiles", (-32.5, -8.5, 0, 3.4, 18.6, 19.2), GREEN), ("SalB", "Plaster", (-32.5, -8.5, 3.4, 9.6, 18.6, 19.2), CREAM),
    ("SalCeiling", "Plaster", (-33.1, -7.9, 9.6, 10, 0, 19.2), (176, 168, 152)),
    # the lane
    ("LaneShop1", "BrickSoot", (9.5, 24.4, 0, 10.8, -87.3, -87)), ("LaneShop2", "BrickSoot", (28.9, 31, 0, 10.8, -87.3, -87)), ("LaneShop3", "BrickSoot", (24.4, 28.9, 7.5, 10.8, -87.3, -87)),
    ("RoofEdge", "Trim", (9.5, 30.5, 10.8, 12, -87.5, -86.7)), ("RoofBack", "BrickSoot", (10, 30, 10.8, 30, -72.4, -72)),
    # (its south side is the back of a row of houses: front LaneBacks, body LaneBacks)
    ("LaneW", "BrickSoot", (-32, -31, 0, 16, -99, -87)), ("LaneE1", "BrickSoot", (31, 32, 0, 14, -92.2, -87)), ("LaneE2", "BrickSoot", (31, 32, 0, 14, -99, -96.7)), ("LaneE3", "BrickSoot", (31, 32, 7.5, 14, -96.7, -92.2)),
    ("ShopRoof", "ConcreteWet", (9.5, 30.5, 10.8, 10.85, -86.7, -78.8)),  # what one sees of the flat roof
]
ROOMS = [(-33.1, -7.9, -1, 10, 0, 19.2), (10, 30, -1, 10.8, -86, -60.6)]  # Sal, the shop: the dark bodies of finished house fronts are cut out of them
FAR = [((-117, 17, -30), (10, 34, 100)), ((117, 17, -30), (10, 34, 100))]  # dark blocks far away: middle, size

# ===================================================================== finished fronts. From = its name in the asset table; at = own place (left lower corner seen from outside, direction it looks), else where it stands in Map_M1
FRONTS = [
    {"model": "House_R1_open", "look": "House_R1_street"},
    {"model": "House_L1_street"}, {"model": "House_R1_alley"}, {"model": "House_L1_alley"}, {"model": "House_Far_a"}, {"model": "House_Far_b"}, {"model": "House_Marco"},
    {"model": "House_Far_shop"}, {"model": "House_Far_c"}, {"model": "House_R2_street"}, {"model": "House_L2_street"}, {"model": "House_Gables"},
    {"model": "House_K_end", "from": (13, 60, 0, -1), "to": (13, 44, 0, -1)},
    {"model": "House_L2_c2", "from": (57, 40, -1, 0), "to": (-38, -99, 0, 1), "name": "LaneBacks"},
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
    # the lane: what nobody took away
    ("Drum", "LaneDrum", (27.4, 0, -97.4), 20), ("UtilityBox", "LaneBox", (8, 0, -88.05), 180), ("CrateStack", "LaneCrates", (-13.4, 0, -97), 12), ("BrickPallet", "LaneBricks", (-24, 0, -89.8), 84), ("Dumpster", "LaneBin", (-22, 0, -96.6), 178),
]

# ===================================================================== lamps: id, kind, light at, colour, brightness, range, angle (0 = to all sides), aim, zone, flicker, shadow, flag
AMBER, WARM, TUBE, COLD, NEON, BULB = (255, 206, 150), (255, 220, 178), (222, 255, 232), (206, 224, 255), (255, 64, 48), (255, 214, 160)
LAMPS = [
    ("S1", "cobra", (-26, 20.9, -21), AMBER, 5.2, 46, 92, (0, -1, 0), "Street", "no", 0, None), ("S2", "cobra", (32, 20.9, -39), AMBER, 4.6, 46, 92, (0, -1, 0), "Street", "no", 2, None),
    ("S3", "cobra", (70, 20.9, -21), AMBER, 4.6, 46, 92, (0, -1, 0), "Street", "slow", 0, None), ("W1", "tube", (33, 10.6, -1.4), TUBE, 2.8, 20, 140, (0, -1, 0), "Street", "no", 0, None),
    ("N1", "neon", (-4.4, 15, 0.4), NEON, 0.84, 32, 0, None, "Street", "neon", 0, None), ("C1", "candle", (26.6, 1.3, -57.6), (255, 176, 104), 0.9, 10, 0, None, "Street", "candle", 0, None),
    ("L1", "bulb", S(-3.4, 6.55, -5.2), BULB, 2.0, 26, 0, None, "Shop", "no", 1, "lamp"),  # his brother's lamp, the cord hangs down
    ("L2", "bulb", S(8.6, 7.7, -11.6), (255, 206, 146), 1.0, 18, 150, (0.75, -0.66, 0), "Shop", "no", 0, "lamp"),  # the hand lamp over the bench
    ("L3", "bulb", S(7.3, 4.3, -16.5), (222, 234, 255), 1.4, 18, 130, (0.8, 0.12, 0.42), "Shop", "no", 0, "lampHers"),  # Elena's lamp
    ("D1", "shop", (-24, 8.9, 10), (255, 226, 184), 1.2, 20, 0, None, "Diner", "no", 1, "salLight"), ("D2", "shop", (-14.5, 8.9, 6), (255, 226, 184), 0.9, 18, 0, None, "Diner", "no", 0, "salLight"),
    ("LN", "barn", (26.65, 9.6, -89.1), WARM, 3.4, 26, 118, (0, -1, -0.45), "Lane", "no", 1, None),
]

# ===================================================================== things of our own and of models/*. See make.py for the words
THING = []


def add(name, **o):
    o["name"] = name
    THING.append(o)
    return o


TAPE = (232, 226, 206)
# --- the roll door: 20 slats, lowest first. Flag shutter = open. The slat at the height of his eyes is bent: from inside one sees the windows over the diner through it
add("Shutter", made="slats", bent=11, at=S(0, 0, -0.75), attr={"Kind": "shutter", "Flag": "shutter", "Open": 8.35, "Top": 8.7, "Grip": 0.47, "Seconds": 1.8, "Sound": "shutter_up", "SoundShut": "shutter_down", "Surface": True})
# --- the back door does not lock. It opens into the shop, along the right wall
add("BackDoor", model="DoorSteelR", at=S(10.68, 0, -26), hinge={"flag": "backdoor", "sound": "door_open"}, stand="door")
# --- the red cart: in H1 it waits before the door, then it stands on its clean square in the ash
add("Cart", model="RedCart", at=S(-0.9, 0, 3.4), yaw=16, solid=[(0, 1.6, 0, 3.3, 3.2, 2.0)], attr={"Kind": "slide", "Flag": "cartIn", "To": [*S(-3.4, 0, -4.4), 0], "Seconds": 3.2, "Grip": 0.12, "Sound": "cart_roll", "SoundEnd": "cart_stop"})
add("CartBody", box=SB(-5.1, -1.7, 0, 3.2, -5.4, -3.4), attr={"Flag": "cartIn", "On": "solid", "Surface": True})
add("CartSquare", at=S(-3.4, 0, -4.4), folder="Things", parts=[("b", 3.1, 0.014, 1.9, 0, 0.007, 0, 0, 0, 0, (158, 152, 143), "Concrete", "M1_ConcreteDry")])
# --- his tools on the cart, one for every visit (flags tool1 to tool5: it lies there), a strip of price tape on each (12, 6, 5, 4, 7; the wrench with the 100 lies on the ladder). TAKE = use tool, PEEL = use tape
CARTTOP = S(-3.4, 3.12, -4.4)
TOOLS = {
    "Cutters": ("1", 12, [("b", 0.12, 0.1, 1.5, -0.16, 0.06, 0.25, 0, 5, 0, RED, "Metal", ""), ("b", 0.12, 0.1, 1.5, 0.16, 0.06, 0.25, 0, -5, 0, RED, "Metal", ""), ("b", 0.42, 0.12, 0.62, 0, 0.07, -0.7, 0, 0, 0, STEEL, "Metal", ""), ("b", 0.36, 0.13, 0.2, 0, 0.08, -0.36, 0, 4, 0, TAPE, "SmoothPlastic", "")]),
    "Strap": ("2", -20, [("c", 0.34, 0.9, 0.9, 0, 0.18, 0, 0, 0, 90, (168, 140, 58), "Fabric", ""), ("b", 0.3, 0.12, 0.5, 0.62, 0.07, 0.1, 0, 30, 0, STEEL, "Metal", ""), ("b", 0.4, 0.36, 0.02, 0, 0.18, 0.46, 0, 0, 0, TAPE, "SmoothPlastic", "")]),
    "Scope": ("4", 30, [("b", 0.06, 0.06, 1.3, -0.2, 0.04, 0, 0, 14, 0, DARK, "SmoothPlastic", ""), ("b", 0.06, 0.06, 1.2, 0.2, 0.04, 0, 0, -10, 0, DARK, "SmoothPlastic", ""), ("c", 0.1, 0.34, 0.34, 0, 0.06, 0.74, 0, 0, 90, STEEL, "Metal", ""), ("b", 0.3, 0.03, 0.2, 0.05, 0.1, -0.2, 0, 20, 0, TAPE, "SmoothPlastic", "")]),
    "Pliers": ("5", -35, [("b", 0.1, 0.09, 0.7, -0.1, 0.05, 0.2, 0, 8, 0, RED, "SmoothPlastic", ""), ("b", 0.1, 0.09, 0.7, 0.1, 0.05, 0.2, 0, -8, 0, STEEL, "Metal", ""), ("b", 0.2, 0.1, 0.36, 0, 0.055, -0.28, 0, 0, 0, STEEL, "Metal", ""), ("b", 0.22, 0.1, 0.16, 0, 0.07, 0.06, 0, 0, 0, TAPE, "SmoothPlastic", "")]),
}
for _n, (_v, _yaw, _p) in TOOLS.items():
    add("Tool" + _n, at=CARTTOP, yaw=_yaw, attr={"Kind": "show", "Flag": "tool" + _v}, parts=_p)
add("ToolTorch", model="It_Torch", at=(CARTTOP[0], 3.24, CARTTOP[2]), yaw=200, attr={"Kind": "show", "Flag": "tool3"})
# --- left wall: Marco's coat and the empty hook beside the door, then the painted outlines of his tools with your guns in them
add("Hooks", at=S(-8.05, 5.6, -2.4), yaw=90, folder="Things", parts=[
    ("b", 1.9, 0.4, 0.09, 0, 0, 0.045, 0, 0, 0, OLDWOOD, "Wood", "HitWood"), ("b", 0.09, 0.09, 0.34, -0.5, -0.06, 0.24, 0, 0, 0, STEEL, "Metal", ""), ("b", 0.09, 0.2, 0.08, -0.5, 0.04, 0.4, 0, 0, 0, STEEL, "Metal", ""),
    ("b", 0.09, 0.09, 0.34, 0.5, -0.06, 0.24, 0, 0, 0, STEEL, "Metal", ""), ("b", 0.09, 0.2, 0.08, 0.5, 0.04, 0.4, 0, 0, 0, STEEL, "Metal", "")])
add("Coat", at=S(-8.05, 5.5, -1.9), yaw=90, folder="Things", parts=[("b", 0.9, 2.3, 0.34, 0, -1.0, 0.36, 4, 0, 0, (52, 62, 84), "Fabric", "HitFabric")])
add("Cap", at=S(-8.05, 5.6, -2.9), yaw=90, attr={"Kind": "show", "Flag": "capOnHook"}, parts=[("b", 0.62, 0.42, 0.6, 0, -0.1, 0.45, 20, 0, 0, RED, "Fabric", ""), ("b", 0.56, 0.05, 0.42, 0, -0.34, 0.72, 40, 0, 0, RED, "Fabric", "")])
add("ToolWall", model="Hd_ToolWall", at=S(-8.03, 5.45, -8.2), yaw=90, folder="Things", split={"never": ["Tools"]})  # only the painted outlines: somebody took every tool
add("ToolWallEnd", at=S(-8.03, 5.45, -13.75), yaw=90, folder="Things", parts=[("b", 1.6, 5.3, 0.1, 0, 0, 0.05, 0, 0, 0, OLDWOOD, "Wood", "HitWood")])
add("WrenchOutline", at=S(-7.92, 5.3, -13.75), yaw=90, folder="Things", parts=[("b", 0.42, 2.5, 0.02, 0, -0.2, 0, 0, 0, 0, TAPE, "SmoothPlastic", ""), ("b", 0.95, 0.7, 0.02, 0, 1.3, 0, 0, 0, 0, TAPE, "SmoothPlastic", "")])  # the outline of the big wrench: the pistol hangs in it
GUNS = {  # name: (place on the wall: along it (+ = to the door), height, length)
    "AWM": (1.15, 1.88, 3.71), "AKM": (1.95, 0.98, 2.51), "M4A1": (-1.3, 0.98, 2.19), "R870": (2.05, 0.05, 2.34), "UZI": (-1.45, 0.02, 1.16),
    "USPSD": (2.35, -0.95, 1.7), "KNIFE": (0.75, -0.95, 1.16), "DEAGLE": (-0.85, -0.95, 0.94), "DEAGLEGOLD": (-2.35, -0.95, 0.94), "USP": (-5.55, 0.0, 0.84)}
SHOW = {  # the real gun for it, RS.GunShow of build/24_men_guns.lua (0 = the grip, -Z along the barrel): model, scale (pistols a little bigger than life, else one does not see them), middle of the gun: z, y
    "AWM": ("AWM", 1, -0.92, 0.19), "AKM": ("AKM", 1, -0.47, -0.02), "M4A1": ("M4A1", 1, -0.52, 0.16), "R870": ("R870", 1, -0.43, 0.09), "UZI": ("UZI", 1.15, -0.22, 0.12), "USPSD": ("USP", 1.55, -0.42, 0.06),
    "KNIFE": ("Knife", 1, 0, 0), "DEAGLE": ("DEAGLE", 1.6, -0.18, 0.05), "DEAGLEGOLD": ("DEAGLE_GOLD", 1.6, -0.18, 0.05), "USP": ("USP", 1.55, -0.15, 0.06)}
for _g, (_a, _y, _l) in GUNS.items():
    add("Gun_" + _g, gun=_g, show=SHOW[_g], at=S(-7.71, 5.45 + _y, -8.2 + _a), yaw=90, attr={"Kind": "show", "Flag": "gun_" + _g, "Gun": _g}, parts=[
        ("b", _l, 0.2, 0.12, 0, 0.05, 0, 0, 0, 0, (150, 116, 52) if _g == "DEAGLEGOLD" else (38, 38, 40), "Metal", ""), ("b", 0.24, 0.42, 0.12, _l * 0.2, -0.18, 0, 0, 0, -14, (44, 40, 36), "SmoothPlastic", "")],
        **({"more": [("c", 0.86, 0.17, 0.17, -0.42, 0.21, 0, 0, 0, 0, (30, 30, 32), "Metal", "")]} if _g == "USPSD" else {}))  # its silencer
add("WrenchHung", at=S(-7.8, 5.3, -13.75), yaw=90, attr={"Kind": "show", "Flag": "wrenchHung"}, parts=[("b", 0.34, 2.4, 0.14, 0, -0.2, 0, 0, 0, 0, STEEL, "Metal", ""), ("b", 0.85, 0.62, 0.16, 0, 1.28, 0, 0, 0, 0, STEEL, "Metal", "")])
# --- the pillar: the pale patch in the soot where his calendar hung
add("CalendarPatch", at=S(7.592, 5.2, -5.9), yaw=-90, folder="Things", parts=[("b", 1.15, 1.6, 0.012, 0, 0, 0, 0, 0, 0, (150, 144, 134), "Concrete", "M1_Plaster"), ("b", 0.05, 0.05, 0.2, 0, 0.82, 0.08, 0, 0, 0, STEEL, "Metal", "")])
add("Calendar", model="Calendar", at=S(7.585, 5.2, -5.9), yaw=-90, stand=(1.15, 1.6, 0.06), attr={"Kind": "show", "Flag": "calendarHung"})
add("Photo4Pinned", model="It_Photo6", at=S(7.585, 3.9, -5.85), yaw=-90, attr={"Kind": "show", "Flag": "photo4Pinned"})
add("CoatHers", v="456", at=S(8.4, 6.0, -5.08), folder="Things", parts=[("b", 1.0, 2.7, 0.36, 0, -1.2, 0.2, 0, 0, 0, (58, 60, 64), "Fabric", "HitFabric")])
# --- the bench stands free: his side is the truck, hers is the wall with the board. Middle x 7.75, top 3.1
BX, BZ, TOP_Y = 7.75, -14.2, 3.1
add("Bench", at=S(BX, 0, BZ), yaw=90, folder="Things", solid=[(0, 1.55, 0, 9.6, 3.1, 2.3)], parts=[
    *[("b", 9.6, 0.22, 0.74, 0, 2.99, z, 0, 0, 0, OLDWOOD, "WoodPlanks", "HitCrate") for z in (-0.77, 0, 0.77)],
    *[("b", 0.24, 2.88, 0.24, x, 1.44, z, 0, 0, 0, IRON, "Metal", "HitMetal") for x in (-4.5, 0, 4.5) for z in (-0.95, 0.95)],
    ("b", 9.4, 0.12, 2.0, 0, 0.7, 0, 0, 0, 0, IRON, "Metal", "HitMetal"), ("b", 9.4, 0.3, 0.1, 0, 2.72, 1.0, 0, 0, 0, IRON, "Metal", "HitMetal"), ("b", 9.4, 0.3, 0.1, 0, 2.72, -1.0, 0, 0, 0, IRON, "Metal", "HitMetal")])
add("Drawer", at=S(6.66, 2.52, -16.9), yaw=-90, attr={"Kind": "slide", "Flag": "drawerOpen", "Move": [0, 0, 0.95], "Seconds": 0.6, "Sound": "drawer"}, parts=[("b", 2.1, 0.56, 0.1, 0, 0, 0.02, 0, 0, 0, STEEL, "Metal", "HitMetal"), ("b", 0.6, 0.08, 0.12, 0, 0, 0.1, 0, 0, 0, DARK, "Metal", ""), ("b", 2.0, 0.06, 1.3, 0, -0.24, -0.66, 0, 0, 0, STEEL, "Metal", "HitMetal"), ("b", 0.05, 0.4, 1.3, -1.0, -0.08, -0.66, 0, 0, 0, STEEL, "Metal", ""), ("b", 0.05, 0.4, 1.3, 1.0, -0.08, -0.66, 0, 0, 0, STEEL, "Metal", "")])
add("EightDrawer", at=S(6.9, 2.4, -16.9), yaw=-90, attr={"Kind": "show", "Flag": "eightDrawer"}, parts=[("b", 0.98, 0.3, 0.62, 0, 0, 0.62, 0, 4, 0, (176, 142, 96), "SmoothPlastic", "")])
add("EightLaptop", at=S(8.2, 3.1, -13.4), yaw=84, attr={"Kind": "show", "Flag": "eightLaptop"}, parts=[("b", 0.98, 0.5, 0.62, 0, 0.25, 0, 0, 0, 0, (176, 142, 96), "SmoothPlastic", ""), ("b", 0.05, 0.52, 0.64, 0, 0.26, 0, 0, 0, 0, (120, 100, 70), "Fabric", "")])
add("Vise", model="Hd_Vice", at=S(6.95, TOP_Y, -10.2), yaw=-90, folder="Things")
add("ViseLever", at=S(6.27, 3.65, -10.2), yaw=-90, attr={"Kind": "lever", "Flag": "viseShut", "Open": {"rot": [0, 0, 170]}, "Seconds": 3.0, "Grip": 1}, parts=[("c", 0.72, 0.055, 0.055, 0, 0, 0, 0, 0, 0, STEEL, "Metal", "")])  # a bar through the head of the screw
add("PhoneVise", model="It_Phone", at=S(6.68, 4.1, -10.2), rot=(0, 0, 90), scale=1.3, attr={"Kind": "show", "Flag": "phoneInVise"})
add("PhoneHers", model="It_Phone", at=S(6.95, TOP_Y, -11.1), yaw=96, scale=1.3, attr={"Kind": "show", "Flag": "herPhone"})
add("PhoneYours", model="It_Phone", at=S(7.1, TOP_Y, -12.0), yaw=80, scale=1.3, attr={"Kind": "hide", "Flag": "phoneAtCot"})
add("PhoneTito", v="23456", model="It_Phone", at=S(7.75, TOP_Y, -10.9), yaw=120, scale=1.3)
for _i, _n in enumerate((12, 6, 5, 4, 7)):  # the strips of price tape stay on the edge of the bench, in a row
    add("Tape%d" % (_i + 1), at=S(6.585, 3.0, -12.2 - _i * 0.55), yaw=-90, attr={"Kind": "show", "Flag": "tape%d" % (_i + 1), "Price": _n}, parts=[("b", 0.36, 0.19, 0.012, 0, 0, 0.004, 0, 0, _i % 3 * 3 - 3, TAPE, "SmoothPlastic", "")])
CAN = [("c", 0.72, 0.42, 0.42, 0, 0.36, 0, 0, 0, 90, RED, "Metal", ""), ("c", 0.03, 0.36, 0.36, 0, 0.72, 0, 0, 0, 90, STEEL, "Metal", "")]
for _n, _v, _x, _z in (("Open", "123", 8.45, -11.9), ("Full1", "123", 8.5, -12.6), ("Full2", "3", 8.5, -13.9)):
    add("BenchCan" + _n, v=_v, at=S(_x, TOP_Y, _z), parts=CAN)
add("CanSpare", at=S(8.5, TOP_Y, -13.25), attr={"Kind": "show", "Flag": "canSpare"}, parts=CAN)  # H2: the second full one, until it stands at the door
add("CanDoor", at=S(8.2, 0, -25.3), attr={"Kind": "show", "Flag": "canAtDoor"}, parts=CAN)
add("Frame", at=S(7.4, TOP_Y, -14.6), model="It_Photo1", yaw=-92, attr={"Kind": "show", "Flag": "frameThere"})
add("CanFrame", at=S(7.4, TOP_Y, -13.7), attr={"Kind": "show", "Flag": "frameThere"}, parts=CAN)
for _s, _x in (("Yours", 7.0), ("Hers", 8.5)):
    add("CanDented" + _s, at=S(_x, TOP_Y, -13.9), yaw=30, attr={"Kind": "show", "Flag": "dented" + _s}, parts=[("c", 0.7, 0.4, 0.44, 0, 0.35, 0, 4, 0, 94, RED, "Metal", "")])
# --- the wall behind the bench: the board with one thing more in every visit, beside it the nineteen pictures of your own back (five by four, the last place stays empty)
BOARD = S(11.93, 6.0, -11.7)
Bd = lambda dx, dy, dz: (round(BOARD[0] - dz, 3), round(BOARD[1] + dy, 3), round(BOARD[2] + dx, 3))  # on the board: right, up, away from it
add("Board", model="Hd_Board", at=BOARD, yaw=-90, folder="Things", split={"orderHung": ["Note_Order"], "newsHung": ["Note_Paper"], "listHung": ["Note_Fridays"], "frontHung": ["Photo_House", "Pic_House"], "v56": ["Note_Hill"],
    "never": ["Photo_Vargo", "Pic_Vargo", "Photo_One", "Pic_One", "Photo_Two", "Pic_Two", "Photo_Three", "Pic_Three", "Photo_Four", "Pic_Four", "Note_Map", "Note_Slip1", "Note_Slip2", "Note_Slip3", "Wire_One", "Wire_Two", "Wire_Three", "Wire_Four", "Wire_House", "Wire_Order", "Wire_Map", "Wire_Fridays"]})
add("NewsElena", at=Bd(0.1, 1.42, 0.12), yaw=-90, attr={"Kind": "show", "Flag": "newsElena"}, parts=[("b", 1.35, 1.14, 0.02, 0, 0, 0, 0, 0, 2, (206, 192, 152), "SmoothPlastic", ""), ("b", 1.05, 0.5, 0.024, 0, 0.12, 0.002, 0, 0, 2, (96, 94, 90), "SmoothPlastic", "")])
add("PinDoor", at=Bd(0.12, -1.02, 0.2), attr={"Kind": "show", "Flag": "pinDoor"}, parts=[("s", 0.13, 0.13, 0.13, 0, 0, 0, 0, 0, 0, (216, 69, 42), "SmoothPlastic", "")])
add("PinRoof", at=Bd(0.52, -0.72, 0.2), attr={"Kind": "show", "Flag": "pinRoof"}, parts=[("s", 0.13, 0.13, 0.13, 0, 0, 0, 0, 0, 0, (216, 69, 42), "SmoothPlastic", "")])
NINE = S(11.93, 5.6, -18.5)
add("PictureBoards", at=NINE, yaw=-90, folder="Things", parts=[("b", 5.5, 1.1, 0.07, 0, y, 0.035, 0, 0, 0, OLDWOOD, "Wood", "HitWood") for y in (-1.2, 0, 1.2)])
for _r in range(4):  # row by row while he holds the button: flags pictures1 .. pictures4. Real prints: one picture Hd_Prints, five by four, every part shows its own field (last value of the part)
    add("Pictures%d" % (_r + 1), at=NINE, yaw=-90, attr={"Kind": "show", "Flag": "pictures%d" % (_r + 1)}, parts=[
        ("b", 0.86, 0.62, 0.015, -2.1 + c * 1.05, 1.2 - _r * 0.8, 0.09, 0, 0, (c * 7 + _r * 5) % 5 - 2, (228, 224, 212), "SmoothPlastic", "", 0, ["Hd_Prints", 5, 4, c, _r]) for c in range(5) if (_r, c) != (3, 4)])
add("Notebook", at=(NINE[0] - 0.14, NINE[1], NINE[2]), yaw=-90, attr={"Kind": "show", "Flag": "notebookPinned"}, parts=[("b", 0.6, 0.78, 0.05, -0.3, 0, 0, 0, 0, 0, PAPER, "SmoothPlastic", ""), ("b", 0.6, 0.78, 0.05, 0.3, 0, 0, 0, 0, 0, PAPER, "SmoothPlastic", ""), ("b", 1.24, 0.82, 0.02, 0, 0, -0.03, 0, 0, 0, DARK, "SmoothPlastic", "")])
add("HandLamp", model="Hd_TroubleLight", at=S(8.5, 8.6, -11.6), yaw=90, folder="Things")
add("ToolBox", model="Hd_ToolBox", at=S(7.9, 0.76, -16.4), yaw=80, folder="Things")
# --- Marco's stool stands on the side of the wall. In H4 it is pushed to her (flag stoolGiven), there it stays
STOOL = [("c", 0.2, 1.25, 1.25, 0, 1.62, 0, 0, 0, 90, OLDWOOD, "Wood", "HitWood"), ("c", 1.5, 0.12, 0.12, 0.4, 0.78, 0.3, 0, 0, 90, IRON, "Metal", ""), ("c", 1.5, 0.12, 0.12, -0.4, 0.78, 0.3, 0, 0, 90, IRON, "Metal", ""), ("c", 1.5, 0.12, 0.12, 0, 0.78, -0.45, 0, 0, 90, IRON, "Metal", "")]
add("Stool", at=S(10.3, 0, -11.2), solid=[], attr={"Kind": "slide", "Flag": "stoolGiven", "Move": [0, 0, -4.7], "Seconds": 1.6, "Sound": "stool_push"}, parts=STOOL)
add("SeatCrate", v="6", model="KnifeCrate", at=S(5.0, 0, -15.0), solid=[], scale=0.86)
# --- the wreck of the green pickup, under the hole its fire made in the ceiling
add("Truck", model="PickupBurnt", at=S(TRUCKX, 0, -15.3), yaw=180, folder="Things", solid=[(0, 1.7, 0.03, 5.1, 3.4, 13.9), (0, 3.6, -0.2, 4.6, 3.2, 3.5)], stand=(5.26, 3.3, 13.98))
add("RoofHole", model="Hd_RoofHole", at=S(TRUCKX, 10, -16.5), folder="Things", stand="frame")
# --- the bonnet of the pickup on two fruit crates, the camp stove, his clock; the cot with its head at the back wall: from there one sees both doors
add("Table", model="Hd_Table", at=S(-6.35, 0, -16.85), yaw=90, folder="Things")
add("Stove", model="Hd_Stove", at=S(-6.6, 2.15, -15.6), yaw=90, folder="Things")
add("Clock", at=S(-5.6, 2.15, -18.4), yaw=60, folder="Things", parts=[("c", 0.3, 0.62, 0.62, 0, 0.36, 0, 0, 90, 0, (64, 74, 72), "Metal", ""), ("c", 0.02, 0.52, 0.52, 0, 0.36, 0.16, 0, 90, 0, WHITE, "SmoothPlastic", ""), ("b", 0.2, 0.1, 0.1, 0, 0.72, 0, 0, 0, 0, STEEL, "Metal", "")])
add("Flask", model="It_Flask", at=S(-7.2, 2.15, -17.6), yaw=20, folder="Things")
add("Cot", model="Hd_Cot", at=S(-6.4, 0, -22.7), folder="Things")
add("CotCrate", model="KnifeCrate", at=S(-4.05, 0, -25.15), yaw=90, scale=0.78, folder="Things")
add("Cup", model="It_Mug", at=S(-3.85, 1.49, -25.4), yaw=40, folder="Things")
add("PhoneCot", model="It_Phone", at=S(-4.3, 1.49, -24.9), yaw=30, scale=1.3, attr={"Kind": "show", "Flag": "phoneAtCot"})
add("Backpack", v="1", model="It_Backpack", at=S(-6.3, 1.5, -21.0), yaw=70)
add("BackpackFloor", v="23456", model="It_Backpack", at=S(-4.2, 0, -20.4), yaw=100)
add("Case", model="It_RifleCase", at=S(-6.4, 1.62, -21.9), yaw=84, attr={"Kind": "show", "Flag": "case"})
add("SaltSteps", v="2", at=S(0, 0, 0), parts=[("b", 0.4, 0.012, 0.95, x + (0.42 if i % 2 else -0.42), 0.012 if z < 0 else 0.02, z, 0, a, 0, (226, 226, 220), "Sand", "")
    for i, (x, z, a) in enumerate([(-3.6, 14.2, -14), (-3.0, 11.9, -14), (-2.4, 9.6, -14), (-1.8, 7.3, -14), (-1.2, 5.0, -12), (-0.8, 2.7, -8), (-0.7, 0.4, -4), (-0.7, -2.0, 0), (-0.9, -4.4, 6), (-1.6, -6.7, 14), (-2.6, -9.0, 18), (-3.2, -11.4, 10), (-3.4, -13.8, 4), (-3.4, -16.2, 0), (-3.4, -18.6, 0), (-3.7, -20.9, 20)])])
# --- back wall: six nails
PX = (-2.7, -1.35, 0.1, 1.4, 2.75, 4.1)
add("PhotoRail", at=S(0.7, 6.5, -26), folder="Things", parts=[("b", 8.2, 0.34, 0.1, 0, 0, 0.05, 0, 0, 0, OLDWOOD, "Wood", "HitWood"), *[("b", 0.05, 0.05, 0.24, round(x - 0.7, 3), 0, 0.18, 0, 0, 0, STEEL, "Metal", "") for x in PX]])
for _i, _x in enumerate(PX):
    add("Photo%d" % (_i + 1), model="It_Photo%d" % (_i + 1), at=S(_x, 4.9 if _i == 0 else 5.6, -25.95), attr={"Kind": "show", "Flag": "photo%d" % (_i + 1)})
add("Crooked", at=S(PX[0], 4.2, -25.97), attr={"Kind": "show", "Flag": "crooked"}, parts=[("b", 1.5, 0.3, 0.012, 0, 0, 0, 0, 0, 1, (150, 146, 138), "SmoothPlastic", "")])  # left it crooked
# --- soot, ash
add("SootLeft", model="Hd_SootWall", at=S(-8.03, 0, -18.6), yaw=90, folder="Things", soot=True)
add("SootRight", model="Hd_SootWall", at=S(11.93, 0, -23.0), yaw=-90, folder="Things", soot=True)
add("SootCeil", model="Hd_SootCeil", at=S(-2.6, 9.98, -8.6), folder="Things", soot=True)
add("SootBand", model="Hd_SootBand", at=S(0, 9.98, -25.97), folder="Things", soot=True)
add("AshHeap", model="Hd_AshHeap", at=S(8.7, 0, -2.9), yaw=20, folder="Things", scale=0.72)
# --- H4: what she brings. Her things stand on the side of the wall and look at her
add("Laptop", model="It_Laptop", at=S(8.2, TOP_Y, -16.6), yaw=96, attr={"Kind": "show", "Flag": "herThings"})
add("LaptopGlow", at=S(8.66, TOP_Y + 0.55, -16.6), attr={"Kind": "show", "Flag": "herThings"}, glow=((196, 214, 255), 0.7, 7), parts=[("b", 0.1, 0.1, 0.1, 0, 0, 0, 0, 0, 0, DARK, "SmoothPlastic", "", 1)])
add("Radio", model="It_RadioSet", at=S(7.8, TOP_Y, -18.25), yaw=8, attr={"Kind": "show", "Flag": "herThings"})
add("LampHers", model="Hd_StandLamp", at=S(7.05, TOP_Y, -16.7), yaw=62, scale=0.72, attr={"Kind": "show", "Flag": "herThings"})
add("Papers", at=S(8.3, TOP_Y, -12.7), yaw=90, attr={"Kind": "show", "Flag": "herPapers"}, parts=[("b", 0.85, 0.05, 1.1, 0, 0.03, 0, 0, 0, 0, PAPER, "SmoothPlastic", ""), ("b", 0.85, 0.02, 1.1, 0.03, 0.065, 0.02, 0, 1, 0, WHITE, "SmoothPlastic", "")])
# --- H5: money and new envelopes: 2 names after one bag, 8 after two, 14 after three
add("Money1", model="CashBlock", at=S(7.4, TOP_Y, -11.9), yaw=92, attr={"Kind": "show", "Flag": "money"})
add("Money2", model="CashStack", at=S(8.2, TOP_Y, -13.6), yaw=70, attr={"Kind": "show", "Flag": "money"})
for _i, (_n, _z) in enumerate((("shoe", -12.9), ("laundry", -14.0), ("sal", -15.1))):
    add("Envelope_" + _n, model="FridayEnvelope", at=S(7.15, TOP_Y, _z), yaw=-90 + (_i - 1) * 5, attr={"Kind": "show", "Flag": "env_" + _n})
    add("Cash_" + _n, model="CashBundle", at=S(7.15, 3.19, _z), yaw=-90 + (_i - 1) * 5, attr={"Kind": "show", "Flag": "paid_" + _n})
for _i, _n in ((1, 2), (2, 6), (3, 6)):
    add("Names%d" % _i, at=S(8.1, TOP_Y, -14.9 - _i * 0.75), yaw=90, attr={"Kind": "show", "Flag": "names%d" % _i}, parts=[("b", 0.98, 0.06, 0.62, 0, 0.03 + k * 0.062, 0, 0, (k * 37 % 9) - 4, 0, (176, 142, 96), "SmoothPlastic", "") for k in range(_n)])
add("BenchBag", at=S(7.0, TOP_Y, -13.0), yaw=8, attr={"Kind": "show", "Flag": "bagOnBench"}, parts=[("b", 0.75, 1.5, 1.1, 0, 0.75, 0, 0, 0, 0, (168, 132, 92), "SmoothPlastic", "")])
add("FoodHers", at=S(8.5, TOP_Y, -14.6), yaw=4, attr={"Kind": "show", "Flag": "foodGiven"}, parts=[("b", 0.9, 0.42, 0.9, 0, 0.21, 0, 0, 0, 0, WHITE, "SmoothPlastic", "")])
# --- H6: photo 4 and the two newspapers between them, the torch beside them
add("Photo4Bench", model="It_Photo6", at=S(7.5, TOP_Y + 0.05, -13.3), rot=(-90, 0, 0), attr={"Kind": "show", "Flag": "photo4OnBench"})
for _n, _z, _c in (("Mine", -14.3, PAPER), ("Hers", -15.6, (206, 192, 152))):
    add("News" + _n, v="6", at=S(7.35, TOP_Y, _z), yaw=90, attr={"Kind": "slide", "Flag": "newsTurned", "Open": {"rot": [0, 178 if _n == "Mine" else 184, 0]}, "Seconds": 1.2 if _n == "Mine" else 1.4}, parts=[("b", 1.25, 0.03, 1.06, 0, 0.015, 0, 0, 0, 0, _c, "SmoothPlastic", ""), ("b", 1.0, 0.034, 0.48, 0, 0.017, 0.14, 0, 0, 0, (96, 94, 90), "SmoothPlastic", "")])
add("WrenchBench", at=S(7.0, TOP_Y, -17.6), yaw=70, attr={"Kind": "show", "Flag": "pistolOnBench"}, parts=[("b", 1.04, 0.14, 0.2, 0, 0.07, 0, 0, 0, 0, (38, 38, 40), "Metal", ""), ("b", 0.24, 0.12, 0.42, 0.22, 0.07, 0.2, 0, -14, 0, (44, 40, 36), "SmoothPlastic", "")])
# --- outside: the crooked sign whose left bolt has no nut, the ladder under it (from Tuesday of H4 on), the van, the camera of the street, the phone in the black window
add("Sign", model="MarcoSign", at=(20, 11.5, -52.6), mat=(0.999, -0.0436, 0, 0.0436, 0.999, 0, 0, 0, 1), attr={"Knock": True, "KnockUntil": "nutOnSign"}, parts=[("b", 16.3, 1.72, 0.08, 0, 0, -0.17, 0, 0, 0, (52, 46, 42), "WoodPlanks", "HitCrate")])  # its back is closed: he stands under it
add("SignBolt", at=(12.15, 10.72, -52.28), folder="Things", parts=[("c", 0.5, 0.17, 0.17, 0, 0, 0, 0, 90, 0, STEEL, "Metal", "")])
add("SignNut", at=(12.15, 10.72, -52.12), attr={"Kind": "show", "Flag": "nutOnSign"}, parts=[("c", 0.14, 0.36, 0.36, 0, 0, 0, 0, 90, 0, (190, 150, 70), "Metal", "")])
add("SignNoise", at=(12.4, 10.9, -52.6), folder="Things", attr={"Noise": "sign_knock", "Every": 4, "Flag": "-nutOnSign"}, parts=[("b", 0.3, 0.3, 0.3, 0, 0, 0, 0, 0, 0, DARK, "SmoothPlastic", "", 1)])
# a platform ladder: he walks up from the left (west), rails keep him on it. Platform 3.9 high at x 11.2 to 13.4
add("Ladder", at=(12.3, 0, -50.3), attr={"Kind": "show", "Flag": "ladder"}, solid=[(0.1, 3.8, 0, 2.5, 0.2, 4.0), (0.95, 1.85, 0, 0.3, 3.7, 2.0)], ramp=[(-1.1, -5.4, 0, 3.9, -2.0, 2.0)], rail=[(1.45, 6.2, 0, 0.2, 4.6, 4.2), (-1.9, 5.0, 2.1, 6.6, 7.0, 0.2), (-1.9, 5.0, -2.1, 6.6, 7.0, 0.2)], parts=[
    ("b", 2.3, 0.18, 2.2, 0, 3.81, 0, 0, 0, 0, STEEL, "Metal", "HitMetal"), *[("b", 5.6, 0.3, 0.12, -3.05, 1.9, z, 0, 0, 45, STEEL, "Metal", "HitMetal") for z in (-1.0, 1.0)], *[("b", 0.62, 0.1, 2.0, -1.45 - i * 0.78, 3.12 - i * 0.78, 0, 0, 0, 0, STEEL, "Metal", "HitMetal") for i in range(4)],
    *[("b", 0.14, 3.9, 0.14, 1.0, 1.9, z, 0, 0, 7, STEEL, "Metal", "HitMetal") for z in (-0.95, 0.95)], *[("b", 0.1, 2.2, 0.1, 1.05, 5.0, z, 0, 0, 0, STEEL, "Metal", "") for z in (-1.0, 1.0)], ("b", 0.1, 0.1, 2.1, 1.05, 6.05, 0, 0, 0, 0, STEEL, "Metal", "")])
add("Wrench", at=(12.95, 3.92, -49.7), yaw=80, attr={"Kind": "show", "Flag": "wrenchThere"}, parts=[("b", 0.2, 0.12, 1.7, 0, 0.07, 0, 0, 0, 0, STEEL, "Metal", ""), ("b", 0.6, 0.14, 0.4, 0, 0.08, -0.95, 0, 0, 0, STEEL, "Metal", "")])
add("WrenchTape", at=(12.95, 3.92, -49.7), yaw=80, attr={"Kind": "show", "Flag": "wrenchTape"}, parts=[("b", 0.26, 0.15, 0.34, 0, 0.075, 0.2, 0, 0, 0, TAPE, "SmoothPlastic", "")])
SEATS = {"SeatDriver": (-1.62, 3.35, -3.6), "SeatPassenger": (1.62, 3.35, -3.6)}
add("Van", model="RosaVan", at=(26, -0.6, -39.6), yaw=90, attr={"Kind": "car", "Flag": "van", "Path": "van_in"}, stand="van", seats=SEATS, cab=(-0.2, 5.2, -5.0))  # cab: the small lamp that shows who drives
add("VanBack", model="RosaVan", at=(18.6, -0.27, -41.6), yaw=180, pitch=-2.95, attr={"Kind": "show", "Flag": "vanBack"}, stand="van")  # Tuesday of H4: its back to the shutter
add("StreetCamera", model="StreetCamera", at=(9.5, 13, -0.02), yaw=180, attr={"Kind": "camera", "Id": "streetcam"})
add("CamLight", at=(9.5, 13.12, -1.28), attr={"Kind": "dark", "Flag": "camOff", "Delay": 0}, parts=[("b", 0.13, 0.13, 0.1, 0, 0, 0, 0, 0, 0, (255, 40, 28), "Neon", "")])
# the light on the sign while he works up there before dawn: without it the nut and the bolt were a black shape on black
add("SignGlow", at=(12.9, 11.4, -50.9), attr={"Kind": "show", "Flag": "cross"}, glow=((255, 214, 160), 1.6, 8), parts=[("b", 0.01, 0.01, 0.01, 0, 0, 0, 0, 0, 0, (24, 25, 29), "SmoothPlastic", "")])
add("SpyPhone", at=(-14.5, 13.3, 0.12), yaw=180, attr={"Kind": "show", "Flag": "spyPhone"}, glow=((206, 224, 255), 1.1, 9), parts=[("b", 0.42, 0.72, 0.06, 0, 0, 0, 0, 12, 4, (214, 228, 255), "Neon", "")])
# --- Sal
add("SalDoor", model="DoorGlass", at=(-23.58, 0, 0.9), hinge={"flag": "salDoor", "sound": "door_bell"}, stand="door")
for _n, _x0, _x1 in (("W", -31.5, -25.1), ("E", -17.1, -9.5)):
    _w, _m, _h = round(_x1 - _x0, 3), round((_x0 + _x1) / 2, 3), 5.4
    add("SalWindow" + _n, at=(_m, 2.6, 0.45), folder="Things", solid=[(0, _h / 2, 0, _w, _h, 0.2)], parts=[
        ("b", _w, _h, 0.06, 0, _h / 2, 0, 0, 0, 0, (196, 210, 212), "Glass", "", 0.72), ("b", _w, 0.24, 0.5, 0, 0.12, 0, 0, 0, 0, (74, 80, 76), "Wood", "HitWood"), ("b", _w, 0.24, 0.5, 0, _h - 0.12, 0, 0, 0, 0, (74, 80, 76), "Wood", "HitWood"),
        *[("b", 0.24, _h, 0.5, x, _h / 2, 0, 0, 0, 0, (74, 80, 76), "Wood", "HitWood") for x in (-_w / 2 + 0.12, _w / 2 - 0.12, 0)], ("b", _w, 0.14, 0.3, 0, 4.1, 0, 0, 0, 0, (74, 80, 76), "Wood", "HitWood")])
    add("SalBlindDown" + _n, at=(_m, 2.6, 0.98), attr={"Kind": "hide", "Flag": "salBlinds"}, parts=[("b", _w - 0.1, 0.32, 0.05, 0, 0.3 + k * 0.4, 0, 38, 0, 0, (188, 180, 158), "SmoothPlastic", "") for k in range(13)])
    add("SalBlindUp" + _n, at=(_m, 2.6, 0.98), attr={"Kind": "show", "Flag": "salBlinds"}, parts=[("b", _w - 0.1, 0.5, 0.14, 0, 5.1, 0, 0, 0, 0, (188, 180, 158), "SmoothPlastic", "")])
add("Counter", at=(-22, 0, 10), folder="Things", solid=[(0, 1.7, 0, 15, 3.4, 2.4)], parts=[
    ("b", 15.3, 0.18, 2.7, 0, 3.31, 0, 0, 0, 0, (168, 160, 144), "Marble", ""), ("b", 15, 3.22, 2.2, 0, 1.61, 0.1, 0, 0, 0, GREEN, "SmoothPlastic", ""), ("b", 15.3, 0.12, 0.1, 0, 3.31, -1.36, 0, 0, 0, STEEL, "Metal", ""), ("b", 15, 0.4, 0.2, 0, 0.2, -1.02, 0, 0, 0, STEEL, "Metal", ""), ("c", 14.6, 0.16, 0.16, 0, 0.75, -1.45, 0, 0, 0, STEEL, "Metal", "")])
_OAK, _DARK, _CHROME = (128, 86, 54), (62, 52, 46), (188, 190, 194)
add("SalFloor", at=(0, 0, 0), folder="Things", parts=[("b", 2.4, 0.02, 2.4, -31.3 + i * 2.4, 0.012, 2.1 + k * 2.4, 0, 0, 0, (78, 58, 52), "Slate", "") for i in range(10) for k in range(7) if (i + k) % 2 == 0])
add("SalCounterFront", at=(-22, 0, 10), folder="Things", parts=[("b", 1.05, 2.55, 0.1, -6.9 + i * 1.25, 1.72, -1.04, 0, 0, 0, _OAK if i % 3 else (112, 74, 48), "WoodPlanks", "") for i in range(12)]
    + [("b", 15.1, 0.42, 0.14, 0, 0.22, -1.05, 0, 0, 0, _DARK, "Metal", ""), ("c", 14.8, 0.16, 0.16, 0, 0.62, -1.5, 0, 0, 0, _CHROME, "Metal", ""), ("b", 15.2, 0.14, 0.14, 0, 3.08, -1.1, 0, 0, 0, _CHROME, "Metal", "")]
    + [("b", 0.1, 0.1, 0.45, x, 0.62, -1.28, 0, 0, 0, _CHROME, "Metal", "") for x in (-6.8, -2.3, 2.3, 6.8)]
    + [p for x in (-5.4, 0.6, 5.6) for p in (("b", 0.5, 0.55, 0.3, x, 3.68, -0.4, 0, 8, 0, _CHROME, "Metal", ""), ("b", 0.4, 0.3, 0.32, x, 3.72, -0.4, 0, 8, 0, (222, 216, 200), "Fabric", ""), ("c", 0.06, 0.9, 0.9, x + 1.4, 3.44, -0.3, 0, 0, 90, (214, 208, 194), "Marble", ""))])
add("SalTrim", at=(0, 0, 0), folder="Things", parts=[q for y, h, c, m in ((3.45, 0.2, _OAK, "Wood"), (0.2, 0.4, _DARK, "Wood"), (8.7, 0.16, _OAK, "Wood")) for q in (
    ("b", 0.14, h, 17.7, -32.45, y, 9.75, 0, 0, 0, c, m, ""), ("b", 0.14, h, 17.7, -8.55, y, 9.75, 0, 0, 0, c, m, ""), ("b", 23.9, h, 0.14, -20.5, y, 18.55, 0, 0, 0, c, m, ""))]
    + [("b", 0.5, 0.3, 17.7, x, 9.45, 9.75, 0, 0, 0, _OAK, "Wood", "HitWood") for x in (-26.5, -20.5, -14.5)])
for _n, _m, _at, _yaw in (("PicA", "PictureHarbour", (-32.4, 6.2, 6.0), 90), ("PicB", "PictureFields", (-32.4, 6.0, 13.0), 90), ("PicC", "PictureRanch", (-8.6, 6.2, 9.0), -90), ("Fan", "CeilingFan", (-20.5, 8.5, 6.0), 0), ("Clock", "MantelClock", (-24.6, 3.4, 18.0), 180)):
    add("Sal" + _n, model=_m, at=_at, yaw=_yaw, folder="Things", solid=[])
for _i, _x in enumerate((-29.0, -26.6, -24.2)):
    add("SalStool%d" % (_i + 1), at=(_x, 0, 7.4), folder="Things", solid=[(0, 1.2, 0, 1.0, 2.4, 1.0)], parts=[("c", 0.24, 1.35, 1.35, 0, 2.3, 0, 0, 0, 90, RED, "SmoothPlastic", ""), ("c", 2.2, 0.26, 0.26, 0, 1.1, 0, 0, 0, 90, STEEL, "Metal", ""), ("c", 0.1, 1.2, 1.2, 0, 0.05, 0, 0, 0, 90, STEEL, "Metal", "")])
for _n, _m, _x, _s in (("1", "KitchenBase", -30.2, 3), ("2", "Stove", -27.4, 2.2), ("3", "KitchenSink", -24.3, 3.6), ("4", "KitchenDrawers", -21.4, 1.8), ("5", "KitchenBase", -18.9, 3)):
    _st = _m == "Stove"
    add("SalBack" + _n, model=_m, at=(_x, 0, 17.4 if _st else 18.6), yaw=180, folder="Things", solid=[(0, 1.45, 0 if _st else 1.1, _s, 2.9, 2.2)])
add("SalFridge", model="Fridge", at=(-15.6, 0, 18.5), yaw=180, folder="Things", solid=[(0, 2.9, 1.1, 2.5, 5.8, 2.3)])
add("SalKettle", model="Kettle", at=(-27.6, 2.88, 17.4), yaw=150, folder="Things")
add("SalKitchenDoor", at=(-11.2, 0, 18.6), folder="Things", parts=[("b", 3.6, 7.2, 0.16, 0, 3.6, -0.08, 0, 0, 0, (126, 118, 100), "Wood", "HitWood"), ("b", 1.1, 1.3, 0.18, 0, 5.2, -0.09, 0, 0, 0, (40, 42, 44), "Glass", "")])
for _n, _x in (("E", -13.3), ("W", -28.3)):
    add("SalTable" + _n, at=(_x, 0, 3.6), folder="Things", solid=[(0, 1.45, 0, 2.8, 2.9, 2.6)], parts=[("b", 2.9, 0.16, 2.7, 0, 2.82, 0, 0, 0, 0, (168, 160, 144), "Marble", ""), ("c", 2.7, 0.3, 0.3, 0, 1.36, 0, 0, 0, 90, STEEL, "Metal", ""), ("c", 0.12, 1.7, 1.7, 0, 0.06, 0, 0, 0, 90, STEEL, "Metal", "")])
    for _s, _d in (("L", -2.45), ("R", 2.45)):
        add("SalChair" + _n + _s, model="ChairKitchen", at=(_x + _d, 0, 3.6), yaw=90 if _d < 0 else -90, solid=[], attr={"Kind": "hide", "Flag": "salClosed"})
        add("SalChairUp" + _n + _s, model="ChairKitchen", at=(_x + _d * 0.28, 6.45, 3.6), yaw=90 if _d < 0 else -90, pitch=180, solid=[], attr={"Kind": "show", "Flag": "salClosed"})
add("SalCup", at=(-14.2, 2.9, 3.0), attr={"Kind": "show", "Flag": "salCup"}, model="It_Mug", yaw=30)
add("SalLamp1", model="CeilingLamp", at=(-24, 9.6, 10), folder="Things")
add("SalLamp2", model="CeilingLamp", at=(-14.5, 9.6, 6), folder="Things")
add("SalEnvelope", model="FridayEnvelope", at=(-18.6, 3.42, 9.6), yaw=170, attr={"Kind": "show", "Flag": "envelopeDown"})
add("SalCans", at=(-17.4, 3.42, 9.8), attr={"Kind": "show", "Flag": "cansOut"}, parts=[("c", 0.72, 0.42, 0.42, 0, 0.36, 0, 0, 0, 90, RED, "Metal", ""), ("c", 0.72, 0.42, 0.42, 0.55, 0.36, 0.2, 0, 0, 90, RED, "Metal", "")])
add("SalBag", at=(-19.6, 3.42, 9.8), attr={"Kind": "show", "Flag": "bagPacked"}, parts=[("b", 1.1, 1.5, 0.75, 0, 0.75, 0, 0, 8, 0, (168, 132, 92), "SmoothPlastic", "")])
# --- the lane: a plank with five empty cans, 24 studs from the line where he stands
add("LaneGate", model="DoorSteel", at=(31.0, 0, -96.53), yaw=-90, folder="Things")
add("LanePlank", at=(-3, 0, -93.2), folder="Things", solid=[(0, 1.62, 0, 1.0, 3.24, 7.4)], parts=[("b", 0.9, 0.16, 7.4, 0, 3.16, 0, 0, 0, 0, OLDWOOD, "WoodPlanks", "HitCrate"), *[("b", 1.5, 3.08, 1.5, 0, 1.54, z, 0, 0, 0, WOOD, "WoodPlanks", "HitCrate") for z in (-2.7, 2.7)]])
for _i in range(5):
    add("Can%d" % (_i + 1), model="Hd_Can", scale=1.7, at=(-3, 3.25, round(-96.0 + _i * 1.4, 3)), yaw=_i * 40, solid=[], attr={"Kind": "can", "Id": "can%d" % (_i + 1)}, colour=RED)
add("LaneLine", at=(21, 0, -93.2), folder="Things", parts=[("b", 0.35, 0.012, 9.4, 0, 0.006, 0, 0, 0, 0, (190, 184, 168), "Concrete", "")])  # a chalk line on the ground
add("Sacks1", model="Hd_SackWall", at=(-9.4, 0, -95.9), yaw=90, folder="Things")
add("Sacks2", model="Hd_SackWall", at=(-9.4, 0, -90.2), yaw=90, folder="Things")

# ===================================================================== edges: only he feels them. The curb is an edge until the flag cross is set: he does not cross the street before he has to
EDGE = [("W", (-41.2, -40.9, -2, 40, -60, 0)), ("E", (45, 45.3, -2, 40, -60, 0)), ("Alley", (-7, 7, 0, 40, 2.4, 2.8)), ("LaneTopN", (-31, 31, 11, 40, -87.2, -86.9)), ("LaneTopW", (-31.3, -31, 14, 40, -99, -87)), ("LaneTopE", (31, 31.3, 14, 40, -99, -87))]
EDGEFLAG = [("Curb", (-41, 45, -2, 12, -44.6, -44.3), {"Flag": "cross", "On": "open"})]

# ===================================================================== places. Mark = x, y, z, looks at x, z
M = {}


def mark(name, at, look, **attr):
    M[name] = (at, look, attr)


def sm(name, x, z, lx, lz, **attr):  # a mark in the shop
    a, b = S(x, attr.pop("y", 0), z), S(lx, 0, lz)
    M[name] = (a, (b[0], b[2]), attr)


# where he stands at the beginning and after every black picture. The names are the checkpoints of the script
sm("CART", 1.6, 7.6, -1.6, -4)  # H1, Saturday morning: outside, the cart between him and the shop
sm("EVENING", -3.0, -20.0, -2, -6)  # H1, evening, beside the cot
sm("SALT", 0.4, 4.2, 0, -4)  # H2, four in the morning, at the shut shutter
sm("BROOM", -3.0, -20.0, -2, -6)  # H2, morning
sm("FRAME", 0.4, 4.2, 0, -4)  # H3, home on foot
sm("STOOL", -3.0, -20.0, 4, -14)  # H4, Monday: somebody types
mark("DOORS", (18.6, 0, -55.2), (18.6, -48))  # H4, Tuesday: behind the van
sm("FRONT", 4.9, -12.4, 11, -12.4)  # H4, Wednesday
sm("NIGHT", -3.0, -20.0, 8, -15.5)  # H4, that night
sm("NAMES", 4.9, -13.6, 11, -13.6)  # H5
sm("VISE", 4.7, -10.2, 8, -10.2)
mark("COUNTER", (18.4, 0, -57.6), (-18, 0))  # H5: under the shutter, the street before him
mark("BAG", (-21.5, 0, -2.6), (18, -60))  # H5: Sal's door behind him
mark("NUT", (19.4, 0, -47.6), (12.2, -52.6))  # H6: out of the van
mark("EndYou", (24.6, 0, -49.6), (24.6, -42))  # H6, the end: the van in front of him
mark("EndRosa", (23.2, 0, -44.9), (24.4, -49.6))
mark("EndElena0", (20.0, 0, -57.4), (24, -48))
mark("EndElena1", (28.2, 0, -46.6), (25, -49.4))
mark("EndElena2", (34.6, 0, -44.2), (34, -40))  # the back doors of the van
mark("EndRosa2", (17.6, 0, -43.4), (16, -38))  # round the nose of the van
sm("SAY", 0.6, 3.4, 4, -10)  # H6: at the shutter
sm("AFTER", -0.6, -3.0, 4, -14)  # the shop stays open
# where he stands for a hand
sm("CartPush", -0.4, 6.4, -1.2, 2)
sm("CartTop", -3.4, -1.9, -3.4, -4.4)
sm("Hook", -4.8, -2.4, -8, -2.4)
sm("GunWall", -3.9, -8.4, -8, -8.4)
sm("WrenchWall", -4.4, -13.6, -8, -13.6)
sm("Calendar", 4.4, -5.9, 7.6, -5.9)
sm("BoardYou", 10.0, -11.7, 11.9, -11.7)
sm("PicturesYou", 9.9, -18.5, 11.9, -18.5)
sm("BenchYou", 4.9, -13.6, 11, -13.6)
sm("Lamp", -2.0, -6.6, -3.4, -5.2)
sm("Slat", -2.4, -2.0, -30, 60)  # behind the bent slat: the windows over the diner
sm("CotYou", -3.2, -21.4, -6.4, -22.4)
sm("ClockYou", -3.4, -18.2, -6, -18.4)
sm("PhotoWall", 0.7, -24.1, 0.7, -26)
sm("BackDoorYou", 7.4, -23.0, 8.2, -27)
sm("SeatYou", 5.0, -15.0, 10.3, -15.7, Seat=True, Height=1.63)
sm("ShutterIn", -4.6, -2.6, -6.4, -1)
mark("LaneDoor", (26.6, 0, -90.4), (12, -93))
mark("LaneShoot", (21, 0, -93.2), (-3, -93.2))
mark("CurbYou", (3.5, 0, -46.4), (-9.5, -13.4))
mark("VanDoor", (21.8, 0, -46.6), (21.8, -40))
mark("HingeL", (15.6, 0, -52.9), (16, -50.6))
mark("HingeR", (21.6, 0, -52.9), (21.2, -50.6))
mark("SalDoorOut", (-21.5, 0, -2.6), (-21.5, 4))
mark("CounterYou", (-18.6, 0, 7.0), (-18.6, 12.6))
mark("LadderFoot", (6.2, 0, -50.3), (12, -50.3))
mark("SignYou", (12.4, 3.9, -50.2), (12.15, -52.6))
# the others. The names are those of the script (men: at)
mark("SalCounter", (-18.6, 0, 12.9), (-18.6, 7))
mark("SalUnder", (-17.4, 0, 12.4), (-17.4, 7))
mark("SalBlinds", (-18.1, 0, 2.6), (-14, -20))
mark("SalCurb", (-9.5, 0, -13.4), (-3, -13.8))
mark("SalCurb2", (-3.6, 0, -13.5), (3.5, -46))
mark("SalDoorIn", (-21.5, 0, 3.4), (-21.5, -3))
mark("DinerWindow", (-15.75, 0, 3.6), (-10, 3.6), Seat=True, Height=1.62)
mark("WindowOver", (-14.5, 10.2, 2.2), (15, -60))
mark("VanSeat", (22.4, 2.75, -37.98), (0, -37.98), Seat=True)
mark("VanSeatYou", (22.4, 2.75, -41.22), (0, -41.22), Seat=True)
mark("VanBackSeat", (16.98, 3.2, -37.9), (16.98, 0), Seat=True)
sm("RosaSill", 1.2, 0.8, 1.2, -6)  # boots on the line where the shutter comes down
sm("ElenaLaptop", 10.3, -16.4, 7, -16.7)
sm("ElenaStool", 10.3, -15.9, 5, -15.1, Seat=True, Height=1.72)  # Marco's stool where it stands since Wednesday of H4
sm("StoolMarco", 10.3, -11.2, 7, -11.2, Seat=True, Height=1.72)  # where it stood before
sm("ElenaUp", 10.3, -13.0, 7, -13.0)
sm("ElenaBench", 10.3, -13.6, 7, -13.6)
sm("ElenaBoard", 10.2, -11.2, 11.9, -11.4)
sm("ElenaRadio", 4.7, -8.2, 2.2, -7.4)  # she has come round the bench and clips the radio to him
sm("RadioYou", 2.2, -7.4, 4.7, -8.2)
sm("ElenaOut1", 10.4, -7.8, 9, -3)
sm("ElenaOut2", 5.6, -4.2, 3, 2)
sm("ElenaOut3", 1.8, 3.2, 1.8, 12)
sm("ElenaVise", 10.3, -10.6, 7, -10.2)
mark("FridayFrom", (22.4, 0, -1.4), (20.6, -14))
mark("Curb", (20.9, 0, -14.2), (18.6, -60))
mark("CurbStep", (20.6, -0.6, -17.4), (18.6, -60))

AREAS = {  # one name may have several boxes. x0, x1, y0, y1, z0, z1
    "STREET": [(-40.5, 44.6, -2, 14, -60, -0.2)],
    "ROAD": [(-40.5, 44.6, -2, 6, -44, -16)],
    "CURB_SHOP": [(-10, 34, -1, 6, -49.5, -44.4)],
    "FRONT": [(10, 30, 0, 9, -60, -52)],
    "SHOP": [SB(-8.05, 11.95, 0, 9, -26, -1.0)],
    "HOOKS": [SB(-8.05, -3.0, 0, 9, -3.4, -1.0)],
    "TOOLWALL": [SB(-8.05, -1.8, 0, 9, -14.8, -5.6)],
    "BENCH": [SB(3.7, 11.95, 0, 9, -20, -8.2)],
    "COT": [SB(-8.05, -1.4, 0, 9, -26, -19)],
    "PHOTOWALL": [SB(-3.0, 5.0, 0, 9, -26, -22.4)],
    "LANE": [(-31, 31, 0, 10, -99, -87.3)],
    "RANGE": [(18, 31, 0, 10, -99, -87.3)],
    "CURB_SAL": [(-36, 4, -1, 6, -15.6, -0.2)],
    "DINER": [(-32.5, -8.5, 0, 9, 1.0, 18.6)],
    "COUNTER": [(-24, -14, 0, 9, 4.6, 8.8)],
    "LADDER": [(11.1, 13.5, 3.7, 9, -51.4, -49.2)],
}

USES = {  # id: place, words of src/client/Props.client.lua
    # always
    "shutter": (S(0, 1.6, -0.75), {"Verb": "LIFT", "Hold": 1.2, "Flag": "shutter", "Reach": 7}),
    "backdoor": (S(7.2, 3.5, -25.8), {"Verb": "OPEN", "VerbOn": "CLOSE", "Flag": "backdoor", "Toggle": True, "Reach": 6.5, "Need": "!on_canDoor"}),
    "lamp": (S(-3.4, 5.4, -5.2), {"Verb": "LIGHT", "VerbOn": "LIGHT OFF", "Flag": "lamp", "Toggle": True, "Reach": 6.5}),
    **{"gun_" + g: (S(-7.6, 5.45 + y, -8.2 + a), {"Verb": "HANG", "VerbOn": "TAKE", "Flag": "gun_" + g, "Toggle": True, "Need": "own_" + g + (",!on_wrenchWall" if g == "USP" else ""), "Reach": 6}) for g, (a, y, l) in GUNS.items()},
    **{"photo%d" % (i + 1): (S(x, 5.4, -25.8), {"Verb": "TAKE", "Label": "PHOTO", "Photo": True, "Need": "photo%d" % (i + 1), "Again": True, "Always": True, "Reach": 5}) for i, x in enumerate(PX)},
    "phone": (S(7.1, 3.35, -12.0), {"Verb": "READ", "Label": "PHONE", "Again": True}),
    "tito": (S(7.75, 3.35, -10.9), {"Verb": "READ", "Label": "TITO'S PHONE", "Again": True}),
    "cans": ((21, 2.6, -93.2), {"Verb": "SET UP", "Label": "CANS", "Again": True}),
    "cot": (S(-5.2, 2.0, -22.4), {"Verb": "SLEEP", "Hold": 0.8}),
    "tool": (S(-3.4, 3.4, -4.4), {"Verb": "TAKE", "Reach": 6.5}),
    "tape": (S(-3.4, 3.5, -4.4), {"Verb": "PEEL", "Hold": 0.8, "Reach": 6.5, "Again": True}),
    "van": ((21.8, 3.4, -44.2), {"Verb": "GET IN", "Reach": 7, "Need": "van"}),
    # H1
    "cart": (S(-0.7, 3.2, 4.2), {"Verb": "PUSH", "Hold": 3.2, "Flag": "cartIn", "Reach": 7}),
    "order": (Bd(-2.72, -0.72, 0.15), {"Verb": "HANG", "Label": "WORK ORDER", "Reach": 6.5}),
    "news": (Bd(-1.42, 1.42, 0.15), {"Verb": "HANG", "Label": "NEWSPAPER", "Reach": 6.5}),
    "calendar": (S(7.5, 5.4, -5.9), {"Verb": "HANG", "Label": "CALENDAR"}),
    "phoneCot": (S(-4.3, 1.7, -24.9), {"Verb": "READ", "Label": "PHONE"}),
    # H2
    "case": (S(-5.6, 2.2, -21.9), {"Verb": "TAKE", "Label": "CASE"}),
    "canTake": (S(8.5, TOP_Y + 0.4, -13.25), {"Verb": "TAKE", "Label": "RED CAN", "Reach": 6.5}),
    "canDoor": (S(8.6, 3.0, -25.6), {"Verb": "PUT", "Label": "CAN AT THE DOOR", "Reach": 7}),  # on the door itself, where everybody looks (it lay on the floor, the door said OPEN)
    "pictures": ((NINE[0] - 0.2, NINE[1], NINE[2]), {"Verb": "PIN", "Hold": 6, "Label": "NINETEEN PICTURES"}),
    "slat": (S(-3.0, 4.52, -0.9), {"Verb": "LOOK", "Reach": 4}),
    # H3
    "frame": (S(7.4, 3.6, -14.6), {"Verb": "TAKE", "Label": "PICTURE"}),
    "nail3": (S(PX[2], 5.6, -25.8), {"Verb": "HANG", "Label": "PICTURE"}),
    "notebook": ((NINE[0] - 0.2, NINE[1], NINE[2]), {"Verb": "PIN", "Label": "NOTEBOOK"}),
    "clock": (S(-5.6, 2.6, -18.4), {"Verb": "SET", "Label": "CLOCK"}),
    # H4
    "cap": (S(-7.7, 5.5, -2.9), {"Verb": "HANG", "Label": "CAP"}),
    "newsElena": (Bd(0.1, 1.42, 0.15), {"Verb": "READ", "Label": "NEWSPAPER", "Paper": "news_elena", "Again": True, "Reach": 6.5}),
    "greaseL": ((15.9, 4.4, -50.5), {"Verb": "GREASE", "Hold": 1.4}),
    "greaseR": ((21.3, 4.4, -50.5), {"Verb": "GREASE", "Hold": 1.4}),
    "front": (Bd(0.3, -0.95, 0.15), {"Verb": "PIN", "Reach": 6.5}),
    "stool": (S(10.3, 1.8, -11.2), {"Verb": "PUSH", "Hold": 1.2, "Flag": "stoolGiven", "Need": "night"}),
    # H5
    "pay_shoe": (S(7.15, 3.4, -12.9), {"Verb": "PUT", "Label": "SHOE MAN", "Reach": 6}),
    "pay_laundry": (S(7.15, 3.4, -14.0), {"Verb": "PUT", "Label": "LAUNDRY", "Reach": 6}),
    "pay_sal": (S(7.15, 3.4, -15.1), {"Verb": "PUT", "Label": "SAL", "Reach": 6}),
    "drawer": (S(6.5, 2.6, -16.9), {"Verb": "OPEN", "Label": "DRAWER", "Flag": "drawerOpen", "Need": "eightDrawer"}),
    "vise": (S(6.2, 3.8, -10.2), {"Verb": "HOLD", "Hold": 1.6, "Again": True}),
    "photo4pin": (S(7.5, 4.0, -5.85), {"Verb": "PIN", "Label": "PHOTO"}),
    "salDoor": ((-22.6, 3.6, -0.1), {"Verb": "OPEN", "Flag": "salDoor", "Need": "salVisit", "Reach": 7}),
    "envelope": ((-18.6, 3.7, 9.2), {"Verb": "PUT DOWN", "Label": "ENVELOPE"}),
    "bag": ((-19.6, 4.2, 9.4), {"Verb": "TAKE", "Label": "FOOD"}),
    "bagDown": (S(7.0, 3.4, -13.0), {"Verb": "PUT DOWN", "Label": "FOOD"}),
    "food": (S(8.4, 3.5, -14.6), {"Verb": "PUT", "Label": "FOOD", "Reach": 6.5}),
    # H6
    "wrench": ((12.95, 4.1, -49.7), {"Verb": "PEEL", "Hold": 0.8, "Reach": 6.5}),
    "nut": ((12.15, 10.6, -52.1), {"Verb": "TAKE", "Label": "NUT", "Reach": 8}),
    "bolt": ((12.15, 10.6, -52.1), {"Verb": "HOLD", "Hold": 4.5, "Reach": 8}),
    "shutterDown": (S(-6.2, 4.6, -1.3), {"Verb": "PULL DOWN", "Hold": 1.0}),
    "seat": (S(5.0, 1.7, -15.0), {"Verb": "SIT"}),
    "light": (S(7.3, 3.4, -14.9), {"Verb": "LIGHT", "Reach": 8}),
    # after the end
    "nail4": (S(PX[3], 5.6, -25.8), {"Verb": "HANG", "Label": "PHOTO"}), "nail5": (S(PX[4], 5.6, -25.8), {"Verb": "HANG", "Label": "PHOTO"}), "nail6": (S(PX[5], 5.6, -25.8), {"Verb": "HANG", "Label": "PHOTO"}),
    "wrenchWall": (S(-7.6, 5.3, -13.75), {"Verb": "HANG", "Label": "HIS WRENCH"}), "write": (S(PX[0], 4.2, -25.8), {"Verb": "WRITE"}),
}

LOOKS = {  # what the script waits for him to look at (data.looks of the visits: at, reach, cone)
    "square": (S(-3.4, 0.3, -4.4), 20, 14), "hook": (S(-7.7, 5.6, -2.9), 14, 9), "case": (S(-6.4, 2.0, -21.9), 14, 14), "clock": (S(-5.6, 2.5, -18.4), 12, 10), "ladder": ((12.3, 2.6, -50.3), 22, 14),
    "friday30": (S(7.5, 5.1, -5.9), 10, 8), "window": ((-14.5, 13.4, 0), 90, 7),
}

PATHS = {  # name: points on the ground of the car, attributes of the folder
    "van_in": ([(112, -0.6, -24), (80, -0.6, -24), (62, -0.6, -25), (48, -0.6, -30.5), (37, -0.6, -37.6), (26, -0.6, -39.6)], {"Speed": 24, "Stop": True}),
    "van_out": ([(26, -0.6, -39.6), (12, -0.6, -38.4), (-12, -0.6, -33.6), (-60, -0.6, -30), (-112, -0.6, -30)], {"Speed": 26, "Start": True}),
}

CAMS = {  # name: eye, looks at
    "Shop": (S(1.6, 4.5, 7.6), S(-0.6, 3.8, -12)), "Window": (S(-2.6, 4.5, -2.0), (-14.5, 13.4, 0)), "Twenty": ((-14.5, 13.6, -0.9), (18.4, 3.4, -57)), "Calendar": (S(4.6, 5.0, -5.4), S(7.6, 5.2, -5.9)),
    "GunWall": (S(-2.6, 4.6, -8.4), S(-8, 5.2, -8.4)), "Board": (S(9.2, 4.6, -11.7), S(11.9, 5.8, -11.7)), "Bench": (S(4.2, 4.6, -9.0), S(8.4, 3.4, -14.4)), "Vise": (S(4.9, 4.7, -9.7), S(6.6, 3.8, -10.2)),
    "Say": (S(5.0, 3.65, -15.0), S(10.3, 4.1, -15.9)), "Counter": ((-18.6, 4.5, 7.0), (-18.6, 4.4, 13)), "Street": ((18.65, 4.3, -21.8), (18.65, 6.6, -60)), "StreetFar": ((18.65, 4.3, -1.0), (18.65, 6.4, -60)), "Sign": ((12.4, 8.4, -50.2), (12.15, 10.7, -52.5)),
    "Lane": ((25.6, 4.5, -91.6), (-10, 3.4, -93.6)),
}
