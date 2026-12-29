"""Map_M1, the alley of Mission 1: every place and every number. After a change: python3 make.py (writes layout.json, the light file and the tables of README.md), then tools/build.py.
Studs, y up. x+ is on your LEFT when you walk into the alley (+z). Road -0.6, sidewalk and alley 0, upper way 4. Box = x0, x1, y0, y1, z0, z1. Yaw in degrees."""

# ===================================================================== ground: parts one sees and walks on
GROUND = [  # name, look, box
    ("Road", "AsphaltWet", -112, 112, -1.6, -0.6, -45, -15),
    ("WalkNear", "SlabWet", -112, 87, -1, 0, -15, 0), ("WalkNearE", "SlabWet", 103, 112, -1, 0, -15, 0), ("SideStreet", "AsphaltWet", 87, 103, -1.6, -0.6, -15, 28),
    ("WalkFar", "SlabWet", -112, 112, -1, 0, -60, -45),
    ("CurbNear", "ConcreteWet", -112, 87, -1, 0.05, -15.6, -15), ("CurbNearE", "ConcreteWet", 103, 112, -1, 0.05, -15.6, -15),
    ("CurbFar", "ConcreteWet", -112, 112, -1, 0.05, -45, -44.4),
    ("Alley1", "AsphaltWet", -7, 7, -1, 0, 0, 40),
    ("Knuckle", "AsphaltWet", -7, 27, -1, 0, 40, 62),
    ("Gang1", "ConcreteWet", 27, 57, -1, 0, 40, 50),
    ("Gang2", "ConcreteWet", 47, 57, -1, 0, 50, 110),
    ("Platform", "ConcreteWet", 13, 27, 0, 4, 70, 74),
    ("PlatformDry", "ConcreteDry", 13, 27, 0, 4, 74, 94),
    ("PlatformN", "ConcreteWet", 13, 27, 0, 4, 94, 110),
    ("Balcony", "ConcreteWet", 3, 27, 0, 4, 110, 116),
    ("Yard", "AsphaltWet", 3, 63, -1, 0, 110, 160),
    ("Lot", "AsphaltWet", 63, 130, -1, 0, 95, 175),
    ("LotGang", "AsphaltWet", 82, 100, -1, 0, 40, 95),  # Tito's car comes from here, out of the dark
    ("PlinthW", "ConcreteWet", 12, 13, 0, 4, 60, 110),
    ("PlinthM", "ConcreteWet", 27, 28, 0, 4, 60, 110),
    ("LockFloor", "ConcreteDry", -5, 12, -1, 0, 60, 78),
    ("Parapet", "Trim", 10, 27, 4, 7.6, 115.5, 116),
    ("BridgeBody", "BrickGrey", 13, 27, 16.4, 36, 74, 94),
    ("BridgeLintel", "Trim", 12.9, 27.1, 15, 16.4, 73.6, 94.4),
]
STAIRS = [  # name, x0, x1, z low end, z high end, y0, y1, steps. The steps are to look at, an invisible ramp carries you
    ("Stairs1", 13, 27, 62, 70, 0, 4, 8),
    ("Stairs2", 3, 10, 124, 116, 0, 4, 8),
]

# ===================================================================== houses: invisible bodies (attribute Surface), the finished fronts stand on their faces
HOUSES = [  # name, box, material of a bullet hole, slam = what a man can be pushed against
    ("R1", -57, -7, -1, 30, 0, 60, "Plaster"), ("R2", -77, -57, -1, 30, 0, 20, "BrickGrey"),
    ("L1", 8, 57, -1, 40, 0, 40, "BrickSoot"), ("L1a", 7, 8, -1, 40, 0, 23.25, "BrickSoot"), ("L1b", 7, 8, -1, 40, 26.75, 40, "BrickSoot"), ("L1c", 7, 8, 7.33, 40, 23.25, 26.75, "BrickSoot"), ("L1d", 7, 8, -1, 0, 23.25, 26.75, "Concrete"),  # niche of the dog's door
    ("L2s", 57, 77, -1, 30, 0, 20, "BrickGrey"),
    ("LockFrontR", -10, 5, -1, 30, 60, 61, "BrickGrey"), ("LockFrontL", 11, 13, -1, 30, 60, 61, "BrickGrey"), ("LockOver", 5, 11, 7.35, 30, 60, 61, "BrickGrey"),
    ("W", -10, 13, -1, 34, 78, 110, "BrickGrey"), ("M", 27, 47, -1, 34, 50, 110, "BrickSoot"), ("L2", 57, 77, -1, 20, 40, 110, "BrickGrey"),
    ("Bridge", 13, 27, 15, 36, 74, 94, "BrickSoot"),
    ("Arch1a", 27, 28, -1, 30, 40, 41.67, "BrickSoot"), ("Arch1b", 27, 28, -1, 30, 48.33, 50, "BrickSoot"), ("Arch1top", 27, 28, 8.6, 30, 41.67, 48.33, "BrickSoot"),
    ("Arch2a", 47, 48.67, -1, 30, 109, 110, "BrickSoot"), ("Arch2b", 55.33, 57, -1, 30, 109, 110, "BrickSoot"), ("Arch2top", 48.67, 55.33, 8.6, 30, 109, 110, "BrickSoot"),
    ("L2n", 57, 68, -1, 20, 109, 110, "BrickGrey"), ("East", -15, 3, -1, 20, 110, 160, "BrickGrey"), ("North", 3, 68, -1, 40, 160, 162, "BrickSoot"),
    ("FarA", -60, 10, -1, 30, -62, -60, "Plaster"), ("FarC", 30, 91, -1, 30, -62, -60, "Plaster"), ("SideE", 77, 87, -1, 30, 0, 28, "BrickSoot"),
    ("MarcoWallR", 10, 11.5, -1, 30, -61, -60, "BrickSoot"), ("MarcoWallM", 24.6, 30, -1, 30, -61, -60, "BrickSoot"), ("MarcoOver", 11.5, 24.6, 8.6, 30, -61, -60, "BrickSoot"),
]
WALLS = [  # name, look, box: walls one sees as parts
    ("LockSideR", "BrickGrey", -10, -5, -1, 30, 61, 78), ("LockSideL", "BrickGrey", 12, 13, -1, 34, 61, 78), ("LockTop", "ConcreteDry", -5, 12, 10.8, 30, 61, 78),
    ("LockBack", "BrickGrey", -5, 12, -1, 10.8, 77.98, 78.4),  # behind the bench: the house behind it has no face here
    ("InLockFrontR", "BrickGrey", -5, 5, 0, 10.8, 60.45, 61), ("InLockFrontL", "BrickGrey", 11, 12, 0, 10.8, 60.45, 61), ("InLockOver", "BrickGrey", 5, 11, 7.35, 10.8, 60.45, 61),
    ("EmbankNear", "BrickGrey", -84, -67, 0, 19.5, 0, 40), ("EmbankFar", "BrickGrey", -84, -67, 0, 19.5, -100, -60),
    ("LotWallN", "BrickGrey", 63, 118, 0, 12, 175, 177), ("LotWallS1", "BrickGrey", 68, 82, 0, 12, 94, 95), ("LotWallS2", "BrickGrey", 100, 118, 0, 12, 94, 95),
    ("LotGangW", "BrickGrey", 81, 82, 0, 14, 40, 95), ("LotGangE", "BrickGrey", 100, 101, 0, 14, 40, 95),
]
SHOP = [  # Marco's shop: bodies of its walls, floor and ceiling. What one sees is RS.Sets.ShopBurnt (build/40_film_sets.lua, job STAGE)
    ("ShopFloor", 10, 30, -1, 0, -86, -60, "ConcreteDry"), ("ShopBack", 10, 30, -1, 10, -87, -86, "Plaster"), ("ShopL", 30, 31, -1, 10, -87, -60, "Plaster"), ("ShopR", 9, 10, -1, 10, -87, -60, "Plaster"), ("ShopTop", 9, 31, 10, 10.8, -87, -60, "Plaster"),
    ("ShopFrontR", 10, 11.5, 0, 10, -60.95, -60.6, "Plaster"), ("ShopFrontM", 24.6, 30, 0, 10, -60.95, -60.6, "Plaster"), ("ShopFrontOver", 11.5, 24.6, 8.6, 10, -60.95, -60.6, "Plaster"),
]
FAR = [  # dark blocks behind the fronts at the ends, nobody gets there: middle, size. 2 deep in the ground: no strip of sky under them
    ((-117, 14, -30), (9.6, 32, 100)), ((117, 14, -30), (9.6, 32, 100)), ((124, 14, 125), (11.6, 32, 100)), ((91, 11, 34), (24, 26, 12)), ((92, 14, -66), (44, 32, 11)), ((108, 14, 14), (9.6, 32, 28)), ((-98, 14, -66), (28, 32, 11)), ((-98, 14, 6), (28, 32, 11)),
]
ANCHOR = {  # finished front -> middle of its foot, where it looks
    "Far_a": (-35, -60, 0, 1), "Far_b": (0, -60, 0, 1), "Far_c": (60.5, -60, 0, 1), "Far_shop": (40, -60, 0, 1), "R2_street": (-67, 0, 0, -1), "L2_street": (67, 0, 0, -1), "L1_rear": (32, 40, 0, 1), "K_end": (3, 60, 0, -1), "M_north": (37.2, 110, 0, 1), "E_south": (8, 110, 0, 1),
    "East": (3, 135, 1, 0), "M_k": (27, 54.8, -1, 0), "M_c2": (47, 80, 1, 0), "W_a2": (13, 85, 1, 0), "M_south": (37, 50, 0, -1),
}
BACK = [  # the same fronts once more where the town goes on and nobody can go: front, middle of its foot x, z, looks to x, z. The end of every view is a house with a light in it, no plain block
    # east end of the street: a side street, the white print shop on the far side (THE ROUND: Print shop CLOSED. Mission 5 opens it), one long house across
    ("Far_a", 111.9, -34.5, -1, 0), ("M_k", 111.9, -4.8, -1, 0), ("M_k", 82, 0, 0, -1), ("K_end", 103, 10, -1, 0), ("L2_street", 95, 27.9, 0, -1), ("Far_shop", 81, -60, 0, 1), ("Far_b", 101, -60, 0, 1),
    # west end, seen under and over the rail bridge
    ("M_c2", -111.9, -30, 1, 0), ("L2_street", -94, 0, 0, -1), ("Far_c", -94.5, -60, 0, 1),
    # behind the lot, seen from the yard over the fence
    ("L1_rear", 117.9, 124, -1, 0), ("M_north", 117.9, 159, -1, 0), ("K_end", 117.9, 89, -1, 0), ("W_a2", 91, 177.6, 0, -1), ("R2_street", 110, 93.6, 0, 1), ("E_south", 75, 93.6, 0, 1),
]

# ===================================================================== the edge: only the player feels these (group PlayerWall). Bullets, eyes and men go through
EDGE = [  # name, box
    ("GateTop", -7, 7, 8.2, 45, 39.4, 39.8), ("FenceTopS", 62.8, 63.2, 8.2, 45, 110, 132), ("FenceTopN", 62.8, 63.2, 8.2, 45, 148, 160),
    ("CarGate", 62.5, 62.9, 0, 45, 132, 148),
    ("EndW", -71, -70, -1, 45, -61, 1), ("EndE", 80, 81, -1, 45, -61, 1), ("EndFar", 70, 81, -1, 45, -60.6, -60.2), ("EndNear", 76.8, 81, -1, 45, 0.2, 0.6),
    ("Scaffold", 57.6, 76.4, 20, 45, -8.2, 0), ("Wing", 2.8, 3.2, 20, 45, 110, 160),
]
FENCES = [  # name, box, slam: wire one looks and shoots through, nobody walks through (group SeeThrough). The rope gate brings its own wings
    ("RopeGateR", -7, -3.55, 0, 8.4, 39.45, 39.75), ("RopeGateL", 3.55, 7, 0, 8.4, 39.45, 39.75),
    ("YardFenceS", 62.85, 63.15, 0, 8.4, 110, 132), ("YardFenceN", 62.85, 63.15, 0, 8.4, 148, 160),
]
BLOCKS = [  # name, box, yaw, material, slam: invisible bodies of small things whose model has none (parking meters, carts, pallets, tyres have their own). No bullet marks on them (their look is not a flat wall)
    ("Boxes", 4.7, 6.6, 0, 2.4, 14.2, 18.7, 0, "Cardboard", "shelf"), ("LockBoxes", 9.2, 11.9, 0, 3.2, 62.4, 66.3, 0, "Cardboard", "shelf"),
    ("BagA", -6.6, -4.7, 0, 2, 27.5, 29.3, 0, "Plastic", None), ("BagB", 4.5, 6.4, 0, 2, 31.5, 33.3, 0, "Plastic", None), ("BagC", 4.8, 6.4, 0, 1.8, 33.8, 35.4, 0, "Plastic", None),
    ("CratesAlley", -6.9, -5.1, 0, 1.7, 35.7, 37.5, 10, "Plastic", None), ("CratesGang", 55.1, 56.9, 0, 1.7, 71.6, 75.3, 0, "Plastic", None),
    ("ChairFire1", 32.6, 34.2, 0, 2.9, 149.6, 151.2, 0, "Plastic", None), ("ChairFire2", 41.8, 43.4, 0, 2.9, 150.6, 152.2, 0, "Plastic", None),
    ("BalconyRail", 26.65, 26.95, 4, 7.2, 110, 115.5, 0, "Metal", None), ("CandlesFloor", 25.4, 28, 0, 0.9, -58.9, -57.9, 0, "Concrete", None),
]

# ===================================================================== light. Its body (a finished model with the same id) hangs itself into the lamp. Brightness = Roblox Brightness
WARM, TUBE, COLD, AMBER = (255, 220, 178), (222, 255, 232), (206, 224, 255), (255, 212, 164)
LAMPS = [  # id, kind, place, colour, brightness, range, angle (0 = all sides), aim, zone, flicker, shadow (1 from MEDIUM, 2 only HIGH), radius on the floor in which one is seen
    ("S1", "cobra", (-26, 20.9, -21), AMBER, 5.2, 46, 92, (0, -1, 0), "Street", "no", 0, 22),
    ("S2", "cobra", (32, 20.9, -39), AMBER, 4.6, 46, 92, (0, -1, 0), "Street", "no", 2, 22),
    ("S3", "cobra", (70, 20.9, -21), AMBER, 4.6, 46, 92, (0, -1, 0), "Street", "slow", 0, 22),
    ("N1", "neon", (-4.4, 15, 0.4), (255, 64, 48), 0.84, 32, 0, None, "Alley1", "neon", 0, 8),
    ("A1", "barn", (-5.2, 9.1, 15), WARM, 5.12, 28, 118, (0.8, -9.1, 1.3), "Alley1", "no", 1, 13),  # leans to him: the cone lies on his cap and shoulders
    ("A2", "barn", (5.2, 9.3, 25), WARM, 5.6, 26, 118, (-12.2, -6.9, -0.5), "Alley1", "no", 0, 11),  # lights the wall behind him: he is a dark man in front of it
    ("K1", "barn", (8, 10.1, 58.2), WARM, 3.6, 34, 118, (0, -1, -0.45), "Knuckle", "no", 1, 14),
    ("K2", "tube", (25.6, 8.9, 55), TUBE, 2, 20, 150, (0, -1, 0), "Knuckle", "no", 0, 10),
    ("L1", "bulb", (3.5, 8.6, 70), WARM, 2, 21, 0, None, "LockUp", "no", 0, 12),
    ("P1", "tube", (20, 14.2, 79), TUBE, 1.3, 24, 150, (0, -1, 0), "Passage", "no", 0, 10),
    ("P2", "tube", (20, 14.2, 90), TUBE, 1.3, 24, 150, (0, -1, 0), "Passage", "bad", 0, 10),
    ("G1", "barn", (48.8, 8.9, 75), TUBE, 4, 26, 118, (0.45, -1, 0), "Gangway", "no", 1, 9),
    ("G2", "shop", (55.4, 7.4, 66), TUBE, 1.4, 24, 0, None, "Gangway", "no", 0, 7),
    ("B1", "barn", (35, 10.9, 111.8), WARM, 4.6, 28, 118, (0, -1, 0.45), "Yard", "no", 0, 11),
    ("E1", "barn", (8, 13.1, 111.8), WARM, 3.6, 24, 118, (0, -1, 0.45), "Yard", "no", 0, 11),
    ("Y1", "barn", (53, 11.9, 158.2), WARM, 4.6, 28, 118, (0, -1, -0.45), "Yard", "no", 0, 11),
    ("Y2", "flood", (85, 31, 150), COLD, 2.25, 118, 58, (-52, -31, -18), "Yard", "no", 2, 0),
    ("F1", "fire", (38, 4.4, 149), (255, 150, 72), 5.2, 34, 0, None, "Yard", "fire", 1, 17),
    ("W1", "tube", (33, 10.6, -1.4), TUBE, 2.8, 20, 140, (0, -1, 0), "Street", "no", 0, 10),
    ("H1", "shop", (40, 7, -65), COLD, 1.6, 18, 0, None, "Street", "tv", 0, 8),
    ("C1", "candle", (26.6, 1.3, -57.6), (255, 176, 104), 0.9, 10, 0, None, "Street", "candle", 0, 0),
    ("M1", "bulb", (14.65, 6.55, -65.2), (255, 214, 160), 2.6, 26, 0, None, "Shop", "swing", 1, 0),
]
LAMP_FLAG = {"M1": "light"}  # burns only while this flag is set

# ===================================================================== finished models: model, id, place, yaw (or the 9 numbers of a turn), scale
HOUSE_FRONTS = "R1_street R1_alley L1_street L1_alley L1_rear K_end W_a2 M_k M_a2 Arch1 M_south M_c2 L2_c2 M_north Arch2 L2_north N_main East E_south Far_a Far_b Marco Far_shop Far_c R2_street L2_street Gables".split()
DARK = {"W_a2": (10.2, 11.2, 4, 34, 80, 108), "Marco": (12, 28, 10.9, 30, -62.8, -61.8)}  # the dark room behind the windows of a front, where its own size would reach into the lock-up and the shop
SOLIDS = {"SkipLoad": "WoodPlanks", "SodaBottle": "Glass"}  # material of the body, where the catalog says metal and it is not
BAKED = [  # made for one place, their 0 is the 0 of the map
    k + "_" + z for z in ("Street", "Alley1", "Knuckle", "LockUp", "Passage", "Gangway", "Yard") for k in ("Cables", "Dirt", "Paint", "Papers", "Pipes", "Small", "Tiny")
    if k + "_" + z not in "Cables_LockUp Paint_Alley1 Paint_LockUp Paint_Gangway Papers_LockUp Pipes_Street Pipes_LockUp Small_LockUp Papers_Street Papers_Yard Paint_Street".split()] + ["RailBridge", "RoadWorks", "RoofSet", "Scaffold"]
OWN = {  # the same kind, made again for the fronts of today (papers.py): folder Things, name = as before
    "Papers_Street": dict(model="M1_Papers_Street", set="M1T_Paper"), "Papers_Yard": dict(model="M1_Papers_Yard", set="M1T_Paper"), "Paint_Street": dict(model="M1_Paint_Street", set="M1T_Boards"),
    "Tags": dict(model="M1_Tags", set="M1_Tags", alpha=False)}  # the loader's price tags on Marco's things (tags.py)
THINGS = [
    # --- street
    ("StreetLamp", "S1", (-26, 0, -13.4), 180, 1), ("StreetLamp", "S2", (32, 0, -46.6), 0, 1), ("StreetLamp", "S3", (70, 0, -13.4), 180, 1),
    ("CoveredCar", "CarW", (-14, -0.6, -19.6), 90, 1), ("CoveredCar", "CarE", (50, -0.6, -40.4), -90, 1), ("Sedan", "Parked", (34, -0.6, -19.4), 90, 1),
    ("Hydrant", "", (-10, 0, -12.6), 0, 1), ("Manhole", "", (2, -0.71, -28), 0, 1), ("SteamStack", "", (65, -0.6, -38.5), 0, 1), ("Hoarding", "", (-63.5, 0, -60.3), 0, 1),
    ("DinerSign", "N1", (-5, 17.2, 2.2), 0, 1), ("TubeLampWall", "W1", (33, 10.6, -1.4), 180, 1), ("ShopFront", "HollisPane", (40, 0, -60), 0, 1),
    ("Sign_AlderSt", "", (-7.4, 0, -12.6), 4, 1), ("Sign_Sals", "", (-22, 9.9, -0.55), 180, 1), ("Sign_Shoe", "", (-52, 9.9, -0.55), (-0.9999, 0.014, 0, 0.014, 0.9999, 0, 0, 0, -1), 1),
    ("Sign_Hollis", "", (40, 9.7, -59.55), 0, 1), ("Sign_Phones", "", (-55, 9.9, -59.4), 0, 1), ("Sign_Ramos", "", (65, 9.9, -59.4), 0, 1),
    ("Awning", "", (20, 10.6, -56.3), 0, 1), ("MarcoSign", "", (20, 11.5, -52.6), (0.999, -0.0436, 0, 0.0436, 0.999, 0, 0, 0, 1), 1), ("MarcoBoards", "", (26.65, 0.05, -59.95), 0, 1), ("MarcoCandles", "C1", (26.7, 0, -58.4), 0, 1),
    # --- alley
    ("BarnLamp", "A1", (-5.2, 9.1, 15), 90, 1), ("BarnLamp", "A2", (5.2, 9.3, 25), -90, 1), ("Dumpster", "", (4.7, 0, 10), -90, 1), ("PlasticChair", "Beto", (-5, 0, 16.8), 180, 1), ("KnifeCrate", "", (-1.9, 0, 16.1), 8, 1), ("Tally", "", (-6.97, 4.2, 20.6), 90, 1),
    ("CardboardBox", "", (5.6, 0, 17.6), 15, 1.2), ("CardboardBox", "", (5.4, 0, 15.2), -20, 1.2), ("CardboardBox", "", (5.7, 1.33, 16.6), 40, 1),
    ("TrashBag", "", (-5.6, 0, 28.4), 0, 1.25), ("TrashBag", "", (5.4, 0, 32.4), 120, 1.25), ("TrashBag", "", (5.6, 0, 34.6), 10, 1.1), ("RopeGate", "", (0, 0, 39.6), 0, 1),
    ("FireEscape3", "", (4.7, 12.5, 24), -90, 1), ("FireEscape2", "", (-4.7, 12.5, 33), 90, 1),
    ("AirCon", "", (-6.28, 18.07, 33), 90, 1), ("AirCon", "", (-6.28, 28.07, 24), 90, 1), ("AirCon", "", (6.28, 18.57, 8), -90, 1), ("AirCon", "", (6.28, 28.57, 35), -90, 1),
    # --- knuckle, lock-up
    ("BarnLamp", "K1", (8, 10.1, 58.2), 180, 1), ("TubeLampWall", "K2", (25.6, 8.9, 55), -90, 1), ("Skip", "", (-3.7, 0, 53.35), 0, 1), ("SkipLoad", "", (-3.7, 0, 53.35), 0, 1), ("UtilityBox", "", (25.72, 0, 51.7), 90, 1),
    ("AirCon", "", (26.28, 19.07, 55), -90, 1), ("AirCon", "", (21, 19.07, 59.28), 180, 1),
    ("CageBulbShop", "M1", (14.65, 9.6, -65.2), 0, 1), ("CageBulb", "L1", (3.5, 10.8, 70), 0, 1), ("WorkBench", "", (3.5, 0, 76.9), 0, 1), ("RedCart", "", (-3.8, 0, 71), 90, 1), ("Shelf", "", (11.15, 0, 72.5), 0, 1),
    ("CardboardBox", "", (10.4, 0, 63.4), 10, 1.5), ("CardboardBox", "", (10.6, 0, 65.3), -12, 1.4), ("CardboardBox", "", (10.4, 1.62, 64.2), 30, 1.4),
    # --- passage, gangway
    ("TubeLampCeil", "P1", (20, 14.2, 79), 0, 1), ("TubeLampCeil", "P2", (20, 14.2, 90), 0, 1), ("AirCon", "", (13.72, 24.07, 104), 90, 1), ("AirCon", "", (26.28, 24.07, 97), -90, 1),
    ("BarnLampTube", "G1", (48.8, 8.9, 75), 90, 1), ("Dumpster", "", (54.6, 0, 62), -90, 1), ("AirCon", "", (47.72, 9.47, 64), 90, 1), ("SteelSheet", "Sheet", (53.5, 0.06, 93.5), 4, 1),
    # --- yard, lot
    ("BarnLamp", "B1", (35, 10.9, 111.8), 0, 1), ("BarnLamp", "E1", (8, 13.1, 111.8), 0, 1), ("BarnLamp", "Y1", (53, 11.9, 158.2), 180, 1), ("FireBarrel", "F1", (38, 0, 149), 0, 1), ("TinRoof", "", (38, 9.6, 152.6), 0, 1),
    ("PlasticChair", "", (33.4, 0, 150.4), 120, 1), ("PlasticChair", "", (42.6, 0, 151.4), -110, 1), ("FireEscape3", "", (43, 12.5, 157.7), 180, 1), ("Dumpster", "", (7, 0, 146), 90, 1),
    ("RoadBarrier", "", (27, 0, 133), 0, 1), ("RoadBarrier", "", (32.4, 0, 132.2), 0, 1), ("RoadBarrier", "", (44, 0, 138.6), 90, 1), ("RoadBarrier", "", (24, 0, 142), 90, 1),
    ("CrateStack", "", (16.1, 0, 140.75), 0, 1), ("BrickPallet", "", (23, 0, 153.4), 0, 1), ("CableDrum", "", (49.4, 0, 151.4), 0, 1), ("Drum", "", (59.2, 0, 115), 0, 1), ("Drum", "", (61.6, 0, 117.9), 60, 1),
    ("Truck", "", (47.3, 0, 121), 90, 1), ("CoveredCar", "CarYard", (52.2, 0, 129.4), 90, 1), ("YardFenceN", "", (63, 0, 0), 0, 1), ("YardFenceS", "", (63, 0, 0), 0, 1),
    ("CoveredCar", "CarLot", (74, 0, 118), 0, 1), ("Container", "", (104.5, 0, 135), 80, 1), ("FloodMast", "Y2", (88, 0, 152), -109.98, 1),
] + [("SodaBottle", "bottle%d" % i, p, yaw, 1) for i, (p, yaw) in enumerate([((14.75, 3.57, 140.8), 0), ((15.2, 3.57, 141.5), 50), ((15.65, 3.57, 140.96), 100), ((16.1, 3.57, 141.42), 150), ((16.55, 3.57, 140.88), -160), ((17, 3.57, 141.58), -110), ((17.45, 3.57, 140.8), -60)], 1)]
PROPS = [  # finished models of the sets in models/* and film/sets: model, place, yaw, more (words of K.prop). On a wall: yaw 0 looks to +z, 90 to +x, 180 to -z, -90 to -x
    # --- lock-up: Marco's shop, carried over here and priced. The board, the compressor and the tyres are the ones you see whole in the film
    ("FilmToolBoard", (-4.97, 5.35, 65.3), 90, {}), ("GarCompressor", (-3.75, 0, 65.6), 90, {}), ("FilmTyres", (-5, 0, 76.35), 0, {}), ("Locker", (2.75, 0, 61.98), 0, dict(pose=dict(DoorR=0.35))), ("NoticeBoard", (-2.3, 5.4, 61.02), 0, {}),
    ("GarHose", (11.98, 8.4, 64.4), -90, {}), ("Hd_ToolBox", (-1.7, 0, 62.3), 12, {}), ("Hd_Vice", (7.1, 3.22, 76.1), 180, {}), ("GarBucket", (0.9, 0, 62), 0, {}),
    # --- on its way to the truck: up the steps, through the passage
    ("GarTyres", (1.35, 0, 58.45), 0, {}), ("GarCart", (25.75, 4, 93.2), -90, {}), ("Cartons", (14.2, 4, 95.6), 90, {}), ("FuseCabinet", (26.98, 8.3, 77), -90, {}), ("GarGloves", (15.0, 4.0, 91.6), 60, {}),
    # --- balcony: somebody sits here every night and looks down
    ("GarChair", (24.3, 4, 112.6), 14, {}), ("It_Flask", (23.05, 7.6, 115.74), 35, {}), ("It_Mug", (22.2, 7.6, 115.76), 200, {}),
    # --- alley and knuckle
    ("It_Flask", (-6.35, 0, 14.4), 120, {}), ("It_Mug", (-2.6, 1.88, 15.55), 40, {}), ("GarBucket", (6.0, 0, 28), 30, {}), ("PalletStack", (22.4, 0, 42.2), 3, {}),
    # --- gangway: behind the laundry stand its dead machines
    ("Washer", (33.2, 0, 41.9), 0, {}), ("DryerStack", (36.8, 0, 42.1), 3, {}), ("LaundryCart", (30, 0, 42.1), 14, {}),
    ("Rf_GasBottle", (48.0, 0, 97.4), 0, {}), ("Rf_GasBottle", (48.05, 0, 98.6), 70, {}), ("Rf_GasBottle", (49.0, 0, 98.0), 200, {}), ("FuseBox", (56.98, 5.6, 92), -90, {}), ("Rf_BlockStack", (55.6, 0, 99.6), -90, {}),
    # --- yard: salt from the sea, 22 miles away. Under the fire roof they sit on his chair
    ("Pallet", (59.9, 0, 156.9), 0, {}), ("SackHeap", (59.8, 0.75, 156.9), 90, {}), ("SaltSackA", (56.4, 0, 157.6), 35, {}), ("SaltSpill", (57.1, 0.1, 154.9), 120, {}), ("OfficeChair", (40.6, 0, 155.4), -160, {}), ("Cartons", (60.3, 0, 121.4), -90, {}),
    # --- street: people bring the mechanic no flowers. A wrench, a pair of gloves, his sockets
    ("GarGloves", (24.7, 0, -57.6), 205, {}), ("FilmWrench", (28.2, 0.05, -58.5), 20, {}), ("FilmSockets", (28.6, 0, -57.5), 200, {}),
    ("ShopFrontWhite", (81, 0, -59.98), 0, {}),
]
JOISTS = [(-5, 12, 10.25, 10.8, z - 0.22, z + 0.22) for z in (63.2, 66.6, 73.4, 76.8)]  # beams under the ceiling of the lock-up
JACK = ((-1.3, 0, 74.2), 205)  # his floor jack: "Jack. Sixty. No. Seventy."
TAGS = [  # price tags: words, struck out before it, middle, it looks to (x, z), degrees it hangs crooked, size
    ("100", "", (-4.36, 3.35, 62.1), (1, 0), 6, 1.25), ("70", "60", (-1.75, 2.3, 73.1), (0.5, -1), -8, 1.15), ("40", "", (1.3, 2.75, 75.33), (0, -1), 5, 1.1), ("80", "", (-2.76, 2.1, 70.3), (1, 0), -6, 1.1), ("200", "", (-1.98, 2.1, 66.6), (1, 0), 7, 1.25),
    ("4 / 60", "", (-2.78, 1.6, 76.4), (1, 0), -4, 1.15), ("15", "", (3.45, 4.4, 62.97), (0, 1), 4, 1.05), ("120", "", (24.72, 6.7, 91.3), (-1, 0), -7, 1.2), ("10", "", (40.7, 3.05, 156.45), (0.35, 1), 9, 1.05), ("4 / 40", "", (1.7, 1.9, 57.05), (0, -1), 6, 1.2),
]
LAUNDRY = [((47, 17, 68), (57, 16, 69)), ((47, 16, 98), (57, 17.5, 99))]
RAILS = [((26.8, 4, z), (26.8, 7.2, z)) for z in (110.4, 112.9, 115.4)] + [((26.8, y, 110.4), (26.8, y, 115.4)) for y in (5.6, 7.2)] + [((x, 3.2, 62), (x, 7.2, 70)) for x in (13.5, 26.5)] + [((x, 0, 62.2), (x, 3.2, 62.2)) for x in (13.5, 26.5)] + [((x, 4, 69.8), (x, 7.2, 69.8)) for x in (13.5, 26.5)]

# ===================================================================== what moves, breaks, is taken or is lit by the story (folder Moving). Attributes: head of src/client/Props.client.lua
# model = a finished model · front, mesh = a mesh taken out of a house front · made = built in the step (see there) · at, yaw = its place = the point it turns around · solid = group of its body (False: none, a body of its own stands in GATES)
MOVING = [
    dict(name="WingL", model="RopeGateWingL", at=(3.5, 0, 39.6), solid="SeeThrough", attr=dict(Kind="swing", Flag="rope", Angle=100, Fade=2.4, Wave=3.1, Sound="gate_creak", Slam="fence")),
    dict(name="WingR", model="RopeGateWingR", at=(-3.5, 0, 39.6), solid="SeeThrough", attr=dict(Kind="swing", Flag="rope", Angle=-80, Fade=1.9, Wave=2.6, Delay=0.25, Slam="fence")),
    dict(name="RopeA", model="GateRope", mesh=["RopeA"], at=(0, 4.2, 39.6), solid=False, attr=dict(Kind="drop", Flag="rope", Fall=3.9, Thin=True)),
    dict(name="RopeB", model="GateRope", mesh=["RopeB"], at=(0, 4.2, 39.6), solid=False, attr=dict(Kind="drop", Flag="rope", Fall=3.9, Delay=0.06, Thin=True)),
    dict(name="RollGate", made="rollgate", at=(63.62, 0, 140), attr=dict(Kind="slide", Flag="car", Move=(0, 0, -15.9), Seconds=1.6, Sound="gate_roll", Slam="fence")),  # rolls open by itself before the car is through: until then it is the reason why you stay in the yard
    dict(name="LockDoorL", front="K_end", mesh=["LockDoor_L"], at=(10.81, 0, 60.27), turn=-110),  # the double door of the lock-up stands open
    dict(name="LockDoorR", front="K_end", mesh=["LockDoor_R"], at=(5.19, 0, 60.27), turn=110),
    dict(name="DogDoor", front="L1_alley", mesh=["DogDoor"], at=(8.05, 0, 23.45), attr=dict(Kind="dog", Id="dog", Noise=45, Shake=1.2, Reach=9)),  # never opens. It growls, barks and shakes the door
    dict(name="StreetCamera", model="StreetCamera", at=(9.5, 13, -0.02), yaw=180, attr=dict(Kind="camera", Id="camera", Follow=True)),
    dict(name="TrashCan", model="TrashCan", at=(-5.2, 0, 24.1), yaw=20, attr=dict(Kind="bin", Id="bin", Slam="trip")),
    dict(name="Shutter", made="shutter", at=(18.05, 0, -60.75), attr=dict(Kind="shutter", Flag="shutter", Open=7, Top=8.6, Grip=0.47, Seconds=1.7, Sound="shutter_up")),
    dict(name="Lock", made="lock", at=(18.05, 1.22, -60.52), attr=dict(Kind="drop", Flag="lock", Fall=1.05, Delay=0.35, Thin=True, Sound="lock_open")),
    dict(name="Knife", made="knife", at=(-1.9, 2.5, 16.1), attr=dict(Kind="item", Id="knife")),  # Marco's knife, stuck in the lid
    dict(name="Ammo", made="ammo", at=(17.35, 3.57, 141.75), yaw=-14, attr=dict(Kind="item", Id="ammo")),
    dict(name="Radio1", model="RadioRed", mesh=["Radio"], at=(11, 4.02, 70), yaw=-90, solid=False, attr=dict(Kind="radio", Id="radio1")),  # Marco's own, dull red: also in the film
    dict(name="Radio2", model="RadioGrey", at=(35, 1.72, 154), yaw=180, solid=False, attr=dict(Kind="radio", Id="radio2")),
    dict(name="TitosCar", model="BlackCar", at=(69.05, 0, 140), yaw=90, solid=False, attr=dict(Kind="car", Flag="car", Path="tito")),  # out of the world until it drives in
    dict(name="PassingCar", model="Sedan", at=(100, -0.6, -27), yaw=90, solid=False, attr=dict(Kind="car", Path="pass")),
]
GATES = [  # invisible bodies that come and go with a flag. On = solid: collides while the flag is set, open: until it is set
    dict(name="Kerb", box=(-90, 90, -1, 12, -45.2, -44.8), attr=dict(Flag="kerb", On="solid"), group="PlayerWall"),  # nobody walks in front of the passing car
    dict(name="CarBody", box=(61.4, 76.7, 0, 4.4, 137.05, 142.95), attr=dict(Flag="car", On="solid", Surface=True, Slam="wall"), material="Metal"),
    dict(name="ShutterBody", box=(11.5, 24.6, 0, 8.6, -60.95, -60.6), attr=dict(Flag="shutter", On="open", Surface=True, Slam="metal"), material="Metal"),
    dict(name="WingLOpen", box=(2.22, 5.32, 0.3, 8.1, 40.98, 41.28), yaw=-80, attr=dict(Flag="rope", On="solid", Slam="fence"), group="SeeThrough"),
    dict(name="WingROpen", box=(-4.78, -1.68, 0.3, 8.1, 40.98, 41.28), yaw=-80, attr=dict(Flag="rope", On="solid", Slam="fence"), group="SeeThrough"),
]
PAPERS = [  # what he can read: id of the use, how it is made (see the step), place, yaw, tilt
    ("S1", "card", (26.4, 0.42, -58.4), 12), ("S3", "book", (-3.45, 3.09, 70.95), 98), ("S4", "clipwall", (41.98, 4.6, 110.12), 0), ("S5", "photo", (-3.2, 4.36, 57.6), 24), ("WO", "clip", (17, 3.42, -72), 78),
]

# ===================================================================== places of the men and of the story. name: x, y, z of the feet, looks at x, z, who and what for
MARKS = {
    # checkpoints
    "START": (13.5, 0, -52, 15, -60, "you, the first picture: the lock is on your right, the alley behind you"),
    "CORNER": (10.5, 0, -4, 2, 12, "you, beside the mouth of the alley, he can not see you there"),
    "KNIFE": (0.8, 0, 12, -1, 30, "you, after Beto"),
    "ROPE": (0.5, 0, 42.5, 8, 60, "you, behind the gate"),
    "ABOVE": (20, 4, 73, 20, 110, "you, top of the steps"),
    "GANGWAY": (51, 0, 58, 52, 110, "you, dark way"),
    "PISTOL": (21.8, 0, 142, 63, 140, "you, behind the first cover of the yard"),
    "KEYS": (27.5, 0, 137, 6.5, 124, "you, on the way back"),
    # where the men stand when they come into the world
    "BETO": (-4.8, 0, 16.2, 6, -52, "sits on his chair, looks at Marco's door"),
    "LOADER": (3.5, 0, 74, 3.5, 78, "at the bench, his back to the door"),
    "NUEVO": (34, 0, 144.5, 16, 141, "at the fire"),
    "TITO": (66, 0, 134.4, 34, 142, "gets out on the driver's side"),
    "FLACO": (66, 0, 145.6, 34, 142, "gets out on the other side"),
    "RAFA": (69, 0, 145.6, 34, 142, "comes later, from the back seat"),
    "MEMO": (14, 0, -8, 0, 6, "dropped in front of the alley, flashlight"),
    # Beto
    "BetoSeat": (-4.8, 0, 16.2, 6, -52, "BETO sits 16 to 22 s, stabs the lid"),
    "BetoPhone": (-0.6, 0, 21.8, -0.6, 34, "BETO on the phone, his back to the street"),
    "DogDoor": (4.4, 0, 24.8, 7, 25, "BETO bangs at the door"),
    "BetoStreet": (-1, 0, 2, -14, -19, "BETO looks after a car alarm"),
    # loader
    "LoaderBench": (3.5, 0, 74, 3.5, 78, "LOADER puts prices on tools, 9 s"),
    "LoaderPile": (6, 0, 64.6, 8, 58, "LOADER looks out, 1.5 s"),
    "LoaderBoxes": (8.1, 0, 67.2, 9.4, 67.2, "LOADER puts a box down"),
    # Nuevo
    "NuevoPost": (34, 0, 144.5, 16, 141, "NUEVO practises with his gun"),
    "NuevoStory": (20, 0, 133, 16, 141, "NUEVO tells his story, right under the balcony"),
    "NuevoFire": (35.8, 0, 146.6, 38, 149, "NUEVO warms his hands"),
    "NuevoOut": (54, 0, 44.5, 30, 45, "NUEVO goes home through the gangway, here he is out of sight"),
    # Memo comes the way you came
    "Memo1": (2, 0, -3, 0, 8, "MEMO, round"), "Memo2": (-1, 0, 9, -4, 17, "MEMO, Beto's chair"), "Memo3": (0.5, 0, 30, 0, 40, "MEMO"), "Memo4": (3, 0, 46, 8, 58, "MEMO"), "Memo5": (8, 0, 57, 4, 72, "MEMO looks into the lock-up"),
    "Memo6": (19, 0, 59, 20, 70, "MEMO"), "Memo7": (24, 0, 45.5, 40, 45, "MEMO looks into the dark arch"), "Memo8": (9, 0, 50, 19, 62, "MEMO waits 16 to 20 s"), "Memo9": (20, 4, 108, 34, 146, "MEMO on the balcony"), "Memo10": (22, 0, 137, 40, 146, "MEMO in the yard, 20 s"),
    "MemoOut": (42, 0, -9, 60, -9, "MEMO is gone when he gets here"),
    # Tito and the others
    "CrewFire": (40, 0, 143, 34, 144, "TITO, FLACO in the quiet version"), "YardDoor": (6.5, 0, 126, 34, 144, "BETO, LOADER come here at the first shot"),
    "TitoCover": (52.6, 0, 151.8, 22, 142, "TITO behind the cable drum"), "FlacoCover": (61.1, 0, 130.6, 22, 142, "FLACO behind the covered car"),
    "YardPost1": (56, 0, 147, 30, 142, "for more men: right of the gate"), "YardPost2": (47.5, 0, 136.5, 26, 140, "for more men: behind the middle barrier"), "YardPost3": (52, 0, 114, 30, 118, "for more men: they come through the gangway"), "YardPost4": (59, 0, 120, 40, 132, "for more men: between truck and fence"),
    # you, in the shop
    "ShopTouch": (15, 0, -57.4, 15, -61, "you, hand on the shutter: TOUCH"), "ShopDoor": (18.05, 0, -57.4, 18.05, -61, "you, in front of the lock: UNLOCK, LIFT"), "ShopLamp": (15.6, 0, -63.6, 14.65, -65.2, "you, at the lamp: LIGHT"), "ShopPaper": (15.2, 0, -71.4, 17, -72, "you, at the cabinet: READ"), "ShopStreet": (17, 0, -62.6, 18, -40, "you, in his door, the last picture"),
    # vehicles
    "Pass1": (95, -0.6, -27, -95, -27, "passing car, start"), "Pass2": (-95, -0.6, -27, -120, -27, "passing car, end"),
    "Far1": (118, 0, 100, 118, 172, "headlights far away"), "Far2": (118, 0, 172, 118, 200, "headlights far away, end"),
    "Lot1": (91, 0, 44, 90, 122, "Tito's car comes out of the dark lane"), "Lot2": (90, 0, 122, 76, 140, "Tito's car"), "Lot3": (76, 0, 140, 60, 140, "Tito's car"), "CarStop": (69.05, 0, 140, 30, 140, "Tito's car stands, nose at x 61.4"),
    # what the red mark points at after 90 s (Target1 to 5, middle of the thing)
    "Target1": (0, 4, 2, 0, 20, "the alley"), "Target2": (0, 4, 39.5, 0, 60, "the rope"), "Target3": (35, 3, 146, 35, 160, "Nuevo's fire"), "Target4": (61, 3, 134.4, 70, 134.4, "Tito"), "Target5": (18.05, 1.2, -60.4, 18.05, -70, "the lock"),
}
AREAS = {  # x0, x1, z0, z1, y0, y1, what happens when you come in
    "ROAD": (-90, 90, -45, -15, -3, 14, "beat call"), "MOUTH": (-7, 7, -1, 3, -2, 14, "objective FIND THE KEY"), "BETO": (-7, 7, 0, 39, -2, 14, "his ground: here his patience runs out"), "ROPE": (-3.5, 3.5, 36.5, 39.4, -2, 14, ""),
    "KNUCKLE": (-7, 27, 40, 62, -2, 14, "beat lockup"), "LOCKUP": (-5, 12, 60.5, 78, -2, 10, "Marco's tools"), "ABOVE": (13, 27, 70, 80, 2, 14, "beat above"), "GANGWAY": (47, 57, 54, 64, -2, 14, "beat gangway"), "SHEET": (50.5, 56.5, 92, 95, -2, 14, "loose steel, loud"),
    "LISTEN": (3, 27, 92, 116, 2, 14, "Nuevo's story"), "YARD": (3, 62.4, 110.2, 160, -2, 3, "the talk with Nuevo"), "HOME": (-60, 62, -60, -1, -3, 14, "beat home, with the keys"), "SHOP": (10.2, 29.8, -86, -61, -2, 9, ""),
    "END_W": (-90, -52, -60, 0, -3, 14, "wrong way"), "END_E": (62, 90, -60, 0, -3, 14, "wrong way"),
}
USES = {  # place, words (attributes: head of Props.client.lua), what one sees there
    "S1": ((26.4, 0.4, -58.4), dict(Verb="READ", Label="A CARD"), "card in a plastic sleeve between the candles"),
    "S2": ((-6.8, 4.2, 20.6), dict(Verb="READ", Label="CARDBOARD"), "Beto's tally on the wall"),
    "S3": ((-3.4, 3.2, 71), dict(Verb="READ", Label="A BOOK"), "Marco's book on the red cart"),
    "S4": ((41.98, 4.6, 110.5), dict(Verb="READ", Label="A LIST"), "clipboard on the wall behind the truck"),
    "S5": ((-3.2, 4.4, 57.6), dict(Verb="READ", Label="A PHOTO"), "on the burnt shelves in the skip: jump up"),
    "knife": ((-1.9, 2.4, 16.1), dict(Verb="TAKE"), "stuck in the lid of Beto's crate"),
    "rope": ((0.4, 4, 39.5), dict(Verb="CUT", Hold=0.9, Need="Knife", Without="noblade"), "knot of the gate"),
    "radio1": ((11, 4.4, 70), dict(Verb="STOP", Label="RADIO"), "Marco's red radio on the shelf"),
    "radio2": ((35, 1.7, 154), dict(Verb="STOP", Label="RADIO"), "grey radio on two crates under the tin roof"),
    "ammo": ((17.4, 3.6, 141.8), dict(Verb="TAKE", Label="24 ROUNDS", Need="USP Compact"), "open box beside the bottles"),
    "touch": ((15, 3.4, -60.5), dict(Verb="TOUCH"), "wet slats of the shutter, beside the lock: the first thing the game lets you do"),
    "lock": ((18.05, 1, -60.4), dict(Verb="UNLOCK", Hold=0.8, Need="keys"), "new padlock"),
    "shutter": ((18.05, 1.2, -60.5), dict(Verb="LIFT", Hold=1.2, Need="lock"), "roll door"),
    "light": ((14.65, 5.9, -65.2), dict(Verb="LIGHT", Need="shutter"), "cord of the lamp"),
    "WO": ((17, 3.6, -72), dict(Verb="READ", Label="WORK ORDER", Need="light"), "clipboard in the open drawer of a burnt steel cabinet"),
}
PATHS = {  # vehicles: way, attributes
    "pass": (["Pass1", "Pass2"], dict(Speed=46)),
    "far": (["Far1", "Far2"], dict(Speed=26)),
    "tito": (["Lot1", "Lot2", "Lot3", "CarStop"], dict(Speed=24, Stop=True)),
}
LOOKS = {"alley": ((0, 6, 4), "95 studs, 30 degrees, 0.3 s"), "camera": ((9.5, 13, -0.8), "30, 8, 2.5"), "lock": ((18.05, 1, -60.4), "9, 14, 0.6"), "chest": ((-3.6, 3, 71), "6, 14, 0.6")}
CAMS = {  # eyes of the art job: where, looks at
    "P01_start": ((13.5, 4.6, -52), (-3.5, 7.6, 8)), "P02_mouth": ((2, 4.5, -10), (-0.5, 6.6, 60)), "P03_neon": ((3.4, 4.5, -1), (-5.2, 5, 24)), "P04_knuckle": ((1.2, 4.5, 33.5), (8.6, 5.2, 62)), "P05_stairs": ((19, 4.5, 52), (20, 9.4, 100)),
    "P06_passage": ((22, 8.5, 75.5), (18.6, 7.2, 118)), "P07_gangway": ((52, 4.5, 53), (51.4, 5.6, 112)), "P08_balcony": ((20, 8.5, 114.3), (38, 2.2, 144)), "P09_yardback": ((57, 4.5, 154), (14, 6, 113)), "P10_fire": ((25, 4.5, 137), (42, 4.8, 157)),
    "P11_gate": ((37, 4.5, 133), (76, 9, 146)), "P12_street": ((-46, 4.5, -9), (50, 7, -34)), "P13_lockup": ((8.2, 4.5, 56), (3.2, 4.2, 76)), "P14_marco": ((14, 4.6, -43), (20, 5.4, -61)),
}
# the air of the map, read by the look (attributes). A night with light rain. ClockTime 10: the "sun" is the moon, a picture sky goes black at night hours
AIR = dict(ClockTime=10, Latitude=75, Brightness=0.3, Ambient=(66, 75, 93), OutdoorAmbient=(80, 92, 114), EnvDiffuse=0.2, EnvSpecular=1, Exposure=0.2, ShiftTop=(200, 215, 255), AtmoDensity=0.3, AtmoOffset=0, AtmoHaze=1.4,
           AtmoColor=(62, 72, 90), AtmoDecay=(44, 50, 64), CCContrast=0.03, CCSaturation=-0.06, CCBrightness=0.01, CCTint=(250, 252, 255), BloomIntensity=0.55, BloomSize=20, BloomThreshold=1.1)
SHOPBODIES = [  # what one bumps into in the shop (cabinet of the work order, then the things of RS.Sets.ShopBurnt, moved to the map): box, material, slam, yaw
    ("Cabinet", 16, 17.7, 0, 3.95, -74.05, -71.3, "Metal", "metal", 0),
    ("BurntPickup", 17.75, 23.15, 0, 4.4, -82.2, -68.4, "CorrodedMetal", "metal", 0), ("Pillar", 25.65, 27.25, 0, 10, -66.7, -65.1, "Concrete", "wall", 0),
    ("BeamPile", 11.5, 14, 0, 2.6, -80.7, -71.9, "Wood", "trip", 0), ("BeamBroken", 20.35, 26.95, 0, 0.8, -64.8, -64, "Wood", "trip", -38),
    ("BurntCabinet", 12.2, 14.7, 0, 5.7, -84.4, -82.85, "Metal", "metal", 0), ("BurntShelf", 17.05, 22.25, 0, 6.3, -85.9, -84.15, "Metal", "shelf", 0), ("MeltedChair", 22.9, 25, 0, 2, -69.6, -67.6, "Plastic", "trip", 0),
]

# ===================================================================== for the look (RS.Look.Map_M1): ground that gets wet, roofs, which lamps burn where, shine on the ground, steam
WET = [  # name, x0, x1, z0, z1, height, asphalt slab concrete dry
    ("Road", -112, 112, -45, -15, -0.6, "asphalt"), ("WalkFar", -112, 112, -60, -45, 0, "slab"), ("WalkNear", -112, 112, -15, 0, 0, "slab"), ("Alley1", -7, 7, 0, 40, 0, "asphalt"), ("LockUp", -5, 12, 60, 78, 0, "dry"), ("Knuckle", -7, 27, 40, 62, 0, "asphalt"),
    ("Gang1", 27, 57, 40, 50, 0, "concrete"), ("Gang2", 47, 57, 50, 110, 0, "concrete"), ("PlatformFoot", 13, 27, 70, 74, 4, "concrete"), ("PlatformBridge", 13, 27, 74, 94, 4, "dry"), ("PlatformN", 13, 27, 94, 110, 4, "concrete"), ("Balcony", 3, 27, 110, 116, 4, "concrete"),
    ("Yard", 3, 63, 110, 160, 0, "asphalt"), ("Lot", 63, 130, 95, 175, 0, "asphalt"), ("LotGang", 82, 100, 40, 95, 0, "asphalt"), ("Shop", 10, 30, -86, -60, 0, "dry"),
]
ZONES = [  # name, x0, x1, z0, z1: the first one that fits
    ("Shop", 10, 30, -86, -60.6), ("LockUp", -5, 12, 61, 78), ("Street", -140, 140, -60.6, 0), ("Alley1", -7, 8, 0, 39.6), ("Knuckle", -7, 27, 39.6, 66), ("Gangway", 27, 57, 40, 50), ("Gangway", 47, 57, 50, 110), ("Passage", 13, 27, 66, 110), ("Yard", -15, 130, 110, 175),
]
BURN = {  # lamps that burn while you are there, the most important first (6 on LOW, 9 on HIGH)
    "Street": "N1 A1 S1 S2 W1 H1 C1 A2 S3", "Alley1": "A1 K1 N1 A2 L1 S1 K2 S2", "Knuckle": "K1 L1 K2 A2 P1 N1", "LockUp": "L1 K1 K2", "Passage": "P1 P2 F1 Y2 E1 B1 K1 K2", "Yard": "Y2 F1 B1 Y1 E1 P2", "Gangway": "G1 G2 Y2 K2 B1 F1", "Shop": "M1 S2 C1",
}
GLINTS = [("N1", 24.1, 10.4, 3, 2.5, 1, "GlintDiner"), ("S1", 21.4, 20.9, 1.8, 7, 1, "Glint"), ("S2", 21.4, 20.9, 1.8, 7, 1, "Glint"), ("S3", 21.4, 20.9, 1.8, 7, 1, "Glint"), ("A1", 9.4, 8.9, 0.9, 7, 1, "Glint"), ("A2", 9.6, 9.1, 0.9, 7, 0.8, "Glint"), ("K1", 10.4, 9.9, 0.9, 7, 1, "Glint"),
          ("K2", 9, 8.8, 3.2, 7, 0.5, "Glint"), ("B1", 11.2, 10.7, 0.9, 7, 0.9, "Glint"), ("E1", 13.4, 12.9, 0.9, 7, 0.7, "Glint"), ("Y1", 12.2, 11.7, 0.9, 7, 0.9, "Glint"), ("Y2", 31.7, 30.3, 3.6, 7, 1, "Glint"), ("G1", 9.2, 8.7, 0.9, 7, 0.8, "Glint"), ("F1", 6, 2.6, 1.8, 8, 1, "Glint"),
          ("L1", 7.3, 0.6, 6, 5, 0.45, "Glint"), ("W1", 10.8, 10.4, 3, 7, 0.6, "Glint"), ("HL", 2.2, 1.7, 1.2, 7, 1, "Glint"), ("HR", 2.2, 1.7, 1.2, 7, 1, "Glint")]
COVERS = [("Awning", 9.5, 30.5, 0, 10.4, -60, -53), ("Shop", 10, 30, 0, 10, -86, -60), ("Passage", 13, 27, 4, 15, 74, 94), ("LockUp", -5, 12, 0, 10.8, 60.3, 78), ("TinRoof", 29.5, 46.5, 0, 9.6, 146, 159.2)]
CURTAINS = [("Awning", 9.5, 30.5, 0, 10.2, -52.7, -52.7), ("Shop", 11.5, 24.6, 0, 8.6, -59.4, -59.4), ("Passage", 13, 27, 2, 15, 73.3, 73.3), ("Passage", 13, 27, 4, 15, 94.7, 94.7), ("LockUp", 5, 11, 0, 7.3, 59.5, 59.5), ("TinRoof", 29.5, 46.5, 0, 9.2, 145.5, 145.5), ("TinRoof", 47, 47, 0, 9.4, 146, 159), ("TinRoof", 29, 29, 0, 9.4, 146, 159)]
STEAM = [("diner fan", -6.8, 6.5, 30, (1, 0.35, 0), 16, 1.2, 6.5, 2.6, (235, 224, 208), 0.34, True), ("dryer vent", 6.8, 3.2, 20.6, (-1, 0.5, 0), 7, 0.7, 3.2, 1.9, (226, 222, 214), 0.26, False), ("manhole", 2, -0.55, -28, (0, 1, 0), 7, 1.2, 6, 3, (232, 214, 190), 0.28, False),
         ("steam stack", 65, 9.2, -38.5, (0, 1, 0), 14, 2.2, 13, 4.2, (236, 214, 186), 0.34, False), ("knuckle drain", 17, 0.05, 57.4, (0, 1, 0), 6, 0.8, 4, 2.6, (232, 220, 204), 0.24, False), ("pipe leak", 26.2, 12.6, 84, (-1, -0.6, 0), 9, 0.3, 1.8, 0.9, (224, 236, 232), 0.3, False),
         ("yard drain", 20, 0.05, 148, (0, 1, 0), 5, 0.8, 4.2, 2.8, (214, 220, 232), 0.22, False), ("gangway vent", 47.3, 5, 101, (1, 0.4, 0), 6, 0.7, 3, 1.8, (216, 226, 220), 0.22, False)]
TOUR = [("P01_start", True), ("P02_mouth", True), ("P04_knuckle", False), ("P06_passage", False), ("P09_yardback", True), ("P11_gate", True)]
