"""Map_M1, the alley of Mission 1: every place and every number. After a change: python3 make.py (writes layout.json, the light file and the tables of README.md), then tools/build.py.
Studs, y up. x+ is on your LEFT when you walk into the alley (+z). Road -0.6, sidewalk and alley 0, upper way 4. Box = x0, x1, y0, y1, z0, z1. Yaw in degrees."""

# ===================================================================== ground: parts one sees and walks on
GROUND = [  # name, look, box
    ("Road", "AsphaltWet", -112, 112, -1.6, -0.6, -45, -15),
    ("WalkNear", "SlabWet", -112, 112, -1, 0, -15, 0),
    ("WalkFar", "SlabWet", -112, 112, -1, 0, -60, -45),
    ("CurbNear", "ConcreteWet", -112, 112, -1, 0.05, -15.6, -15),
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
    ("L1", 7, 57, -1, 40, 0, 40, "BrickSoot"), ("L2s", 57, 77, -1, 30, 0, 20, "BrickGrey"),
    ("LockFrontR", -10, 5, -1, 30, 60, 61, "BrickGrey"), ("LockFrontL", 11, 13, -1, 30, 60, 61, "BrickGrey"), ("LockOver", 5, 11, 7.35, 30, 60, 61, "BrickGrey"),
    ("W", -10, 13, -1, 34, 78, 110, "BrickGrey"), ("M", 27, 47, -1, 34, 50, 110, "BrickSoot"), ("L2", 57, 77, -1, 20, 40, 110, "BrickGrey"),
    ("Bridge", 13, 27, 15, 36, 74, 94, "BrickSoot"),
    ("Arch1a", 27, 28, -1, 30, 40, 41.67, "BrickSoot"), ("Arch1b", 27, 28, -1, 30, 48.33, 50, "BrickSoot"), ("Arch1top", 27, 28, 8.6, 30, 41.67, 48.33, "BrickSoot"),
    ("Arch2a", 47, 48.67, -1, 30, 109, 110, "BrickSoot"), ("Arch2b", 55.33, 57, -1, 30, 109, 110, "BrickSoot"), ("Arch2top", 48.67, 55.33, 8.6, 30, 109, 110, "BrickSoot"),
    ("L2n", 57, 68, -1, 20, 109, 110, "BrickGrey"), ("East", -15, 3, -1, 20, 110, 160, "BrickGrey"), ("North", 3, 68, -1, 40, 160, 162, "BrickSoot"),
    ("FarA", -60, 10, -1, 30, -62, -60, "Plaster"), ("FarC", 30, 70, -1, 30, -62, -60, "Plaster"),
    ("MarcoWallR", 10, 11.5, -1, 30, -61, -60, "BrickSoot"), ("MarcoWallM", 24.6, 30, -1, 30, -61, -60, "BrickSoot"), ("MarcoOver", 11.5, 24.6, 8.6, 30, -61, -60, "BrickSoot"),
]
WALLS = [  # name, look, box: walls one sees as parts
    ("LockSideR", "BrickGrey", -10, -5, -1, 30, 61, 78), ("LockSideL", "BrickGrey", 12, 13, -1, 34, 61, 78), ("LockTop", "ConcreteDry", -5, 12, 10.8, 30, 61, 78),
    ("LockBack", "BrickGrey", -5, 12, -1, 10.8, 77.98, 78.4),  # behind the bench: the house behind it has no face here
    ("InLockFrontR", "BrickGrey", -5, 5, 0, 10.8, 60.45, 61), ("InLockFrontL", "BrickGrey", 11, 12, 0, 10.8, 60.45, 61), ("InLockOver", "BrickGrey", 5, 11, 7.35, 10.8, 60.45, 61),
    ("EmbankNear", "BrickGrey", -84, -67, 0, 19.5, 0, 40), ("EmbankFar", "BrickGrey", -84, -67, 0, 19.5, -100, -60),
    ("LotWallN", "BrickGrey", 63, 130, 0, 12, 175, 177), ("LotWallE", "BrickGrey", 130, 131, 0, 12, 95, 177), ("LotWallS1", "BrickGrey", 68, 82, 0, 12, 94, 95), ("LotWallS2", "BrickGrey", 100, 130, 0, 12, 94, 95),
    ("LotGangW", "BrickGrey", 81, 82, 0, 14, 40, 95), ("LotGangE", "BrickGrey", 100, 101, 0, 14, 40, 95),
]
SHOP = [  # Marco's shop: bodies of its walls, floor and ceiling. What one sees is RS.Sets.ShopBurnt (build/40_film_sets.lua, job STAGE)
    ("ShopFloor", 10, 30, -1, 0, -86, -60, "ConcreteDry"), ("ShopBack", 10, 30, -1, 10, -87, -86, "Plaster"), ("ShopL", 30, 31, -1, 10, -87, -60, "Plaster"), ("ShopR", 9, 10, -1, 10, -87, -60, "Plaster"), ("ShopTop", 9, 31, 10, 10.8, -87, -60, "Plaster"),
    ("ShopFrontR", 10, 11.5, 0, 10, -60.95, -60.6, "Plaster"), ("ShopFrontM", 24.6, 30, 0, 10, -60.95, -60.6, "Plaster"), ("ShopFrontOver", 11.5, 24.6, 8.6, 10, -60.95, -60.6, "Plaster"),
]
FAR = [  # dark blocks far away, nobody gets there: middle, size
    ((-117, 17, -30), (10, 34, 100)), ((117, 17, -30), (10, 34, 100)), ((124, 13, 135), (12, 26, 80)), ((91, 12, 34), (24, 24, 12)),
]

# ===================================================================== the edge: only the player feels these (group PlayerWall). Bullets, eyes and men go through
EDGE = [  # name, box
    ("GateTop", -7, 7, 8.2, 45, 39.4, 39.8), ("FenceTopS", 62.8, 63.2, 8.2, 45, 110, 132), ("FenceTopN", 62.8, 63.2, 8.2, 45, 148, 160),
    ("CarGate", 60.8, 61.2, 0, 45, 132, 148),
    ("EndW", -71, -70, -1, 45, -61, 1), ("EndE", 80, 81, -1, 45, -61, 1), ("EndFar", 70, 81, -1, 45, -60.6, -60.2), ("EndNear", 76.8, 81, -1, 45, 0.2, 0.6),
    ("Scaffold", 57.6, 76.4, 20, 45, -8.2, 0), ("ParapetE", 26.8, 27.2, 7.6, 34, 110, 116), ("Wing", 2.8, 3.2, 20, 45, 110, 160),
]
FENCES = [  # name, box, slam: wire one looks and shoots through, nobody walks through (group SeeThrough). The rope gate brings its own wings
    ("RopeGateR", -7, -3.55, 0, 8.4, 39.45, 39.75), ("RopeGateL", 3.55, 7, 0, 8.4, 39.45, 39.75),
    ("YardFenceS", 62.85, 63.15, 0, 8.4, 110, 132), ("YardFenceN", 62.85, 63.15, 0, 8.4, 148, 160),
]
BLOCKS = [  # name, box, yaw, material, slam: invisible bodies of small things that came without one. No bullet marks on them (their look is not a flat wall)
    ("Boxes", 4.7, 6.6, 0, 2.4, 14.2, 18.7, 0, "Cardboard", "shelf"), ("LockBoxes", 9.2, 11.9, 0, 3.2, 62.4, 66.3, 0, "Cardboard", "shelf"),
    ("BagA", -6.6, -4.7, 0, 2, 27.5, 29.3, 0, "Plastic", None), ("BagB", 4.5, 6.4, 0, 2, 31.5, 33.3, 0, "Plastic", None), ("BagC", 4.8, 6.4, 0, 1.8, 33.8, 35.4, 0, "Plastic", None),
    ("BollardR", -6.7, -6.1, 0, 3.2, -1.5, -0.9, 0, "Metal", None), ("BollardL", 6.1, 6.7, 0, 3.2, -1.5, -0.9, 0, "Metal", None),
    ("LaundryCart", 37.1, 39.7, 0, 3, -2.7, -0.9, 15, "Metal", "metal"), ("ShopCart", -6.9, -3.9, 0, 3.2, 42.5, 44.3, 70, "Metal", "metal"),
    ("Pallets", 2.6, 6.6, 0, 1.5, 129, 133, 0, "WoodPlanks", "trip"), ("TyresYard", 3.7, 5.9, 0, 1.85, 155.1, 157.3, 0, "Rubber", "trip"), ("TyresGang", 54.7, 56.9, 0, 1.25, 102.9, 105.1, 0, "Rubber", "trip"), ("TyreStreet", -49.1, -46.9, 0, 0.7, -59.7, -57.5, 0, "Rubber", None),
    ("CratesAlley", -6.9, -5.1, 0, 1.7, 35.7, 37.5, 10, "Plastic", None), ("CratesGang", 55.1, 56.9, 0, 1.7, 71.6, 75.3, 0, "Plastic", None),
    ("ChairFire1", 32.6, 34.2, 0, 2.9, 149.6, 151.2, 0, "Plastic", None), ("ChairFire2", 41.8, 43.4, 0, 2.9, 150.6, 152.2, 0, "Plastic", None),
    ("CandlesFloor", 25.4, 28, 0, 0.9, -58.9, -57.9, 0, "Concrete", None),
] + [("Meter%d" % i, x - 0.3, x + 0.3, 0, 4.2, z - 0.3, z + 0.3, 0, "Metal", None) for i, (x, z) in enumerate([(-36, -13.6), (-16, -13.6), (14, -13.6), (24, -13.6), (44, -13.6), (-40, -46.4), (0, -46.4), (44, -46.4)], 1)]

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
    ("L1", "bulb", (3.5, 8.6, 70), WARM, 2, 21, 0, None, "LockUp", "no", 1, 12),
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
BAKED = [  # made for one place, their 0 is the 0 of the map
    k + "_" + z for z in ("Street", "Alley1", "Knuckle", "LockUp", "Passage", "Gangway", "Yard") for k in ("Cables", "Dirt", "Paint", "Papers", "Pipes", "Small", "Tiny")
    if k + "_" + z not in "Cables_LockUp Paint_Alley1 Paint_LockUp Paint_Gangway Papers_LockUp Pipes_Street Pipes_LockUp Small_LockUp".split()] + ["RailBridge", "RoadWorks", "RoofSet", "Scaffold"]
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
    ("BarnLamp", "K1", (8, 10.1, 58.2), 180, 1), ("TubeLampWall", "K2", (25.6, 8.9, 55), -90, 1), ("Skip", "", (-3.7, 0, 53.35), 0, 1), ("SkipLoad", "", (-3.7, 0, 53.35), 0, 1), ("UtilityBox", "", (25.9, 0, 51.7), 90, 1),
    ("AirCon", "", (26.28, 19.07, 55), -90, 1), ("AirCon", "", (21, 19.07, 59.28), 180, 1),
    ("CageBulb", "L1", (3.5, 10.8, 70), 0, 1), ("WorkBench", "", (3.5, 0, 76.9), 0, 1), ("RedCart", "", (-3.8, 0, 71), 90, 1), ("Shelf", "", (11.15, 0, 72.5), 0, 1),
    ("CardboardBox", "", (10.4, 0, 63.4), 10, 1.5), ("CardboardBox", "", (10.6, 0, 65.3), -12, 1.4), ("CardboardBox", "", (10.4, 1.62, 64.2), 30, 1.4),
    # --- passage, gangway
    ("TubeLampCeil", "P1", (20, 14.2, 79), 0, 1), ("TubeLampCeil", "P2", (20, 14.2, 90), 0, 1), ("AirCon", "", (13.72, 24.07, 104), 90, 1), ("AirCon", "", (26.28, 24.07, 97), -90, 1),
    ("BarnLampTube", "G1", (48.8, 8.9, 75), 90, 1), ("Dumpster", "", (54.6, 0, 62), -90, 1), ("AirCon", "", (47.72, 9.47, 64), 90, 1), ("SteelSheet", "Sheet", (53.5, 0.06, 93.5), 4, 1),
    # --- yard, lot
    ("BarnLamp", "B1", (35, 10.9, 111.8), 0, 1), ("BarnLamp", "E1", (8, 13.1, 111.8), 0, 1), ("BarnLamp", "Y1", (53, 11.9, 158.2), 180, 1), ("FireBarrel", "F1", (38, 0, 149), 0, 1), ("TinRoof", "", (38, 9.6, 152.6), 0, 1),
    ("PlasticChair", "", (33.4, 0, 150.4), 120, 1), ("PlasticChair", "", (42.6, 0, 151.4), -110, 1), ("FireEscape3", "", (43, 12.5, 157.7), 180, 1), ("Dumpster", "", (7, 0, 146), 90, 1),
    ("RoadBarrier", "", (27, 0, 133), 0, 1), ("RoadBarrier", "", (32.4, 0, 132.2), 0, 1), ("RoadBarrier", "", (44, 0, 138.6), 90, 1), ("RoadBarrier", "", (24, 0, 142), 90, 1),
    ("CrateStack", "", (16.1, 0, 140.75), 0, 1), ("BrickPallet", "", (23, 0, 153.4), 0, 1), ("CableDrum", "", (49.4, 0, 151.4), 0, 1), ("Drum", "", (59.2, 0, 115), 0, 1), ("Drum", "", (60.9, 0, 117.3), 60, 1),
    ("Truck", "", (47.3, 0, 121), 90, 1), ("CoveredCar", "CarYard", (52.8, 0, 129.4), 90, 1), ("YardFenceN", "", (63, 0, 0), 0, 1), ("YardFenceS", "", (63, 0, 0), 0, 1),
    ("CoveredCar", "CarLot", (74, 0, 118), 0, 1), ("Container", "", (104.5, 0, 135), 80, 1), ("FloodMast", "Y2", (88, 0, 152), -109.98, 1),
] + [("SodaBottle", "bottle%d" % i, p, yaw, 1) for i, (p, yaw) in enumerate([((14.75, 3.57, 140.8), 0), ((15.2, 3.57, 141.5), 50), ((15.65, 3.57, 140.96), 100), ((16.1, 3.57, 141.42), 150), ((16.55, 3.57, 140.88), -160), ((17, 3.57, 141.58), -110), ((17.45, 3.57, 140.8), -60)], 1)]
LAUNDRY = [((47, 17, 68), (57, 16, 69)), ((47, 16, 98), (57, 17.5, 99))]
RAILS = [((x, 3.2, 62), (x, 7.2, 70)) for x in (13.5, 26.5)] + [((x, 0, 62.2), (x, 3.2, 62.2)) for x in (13.5, 26.5)] + [((x, 4, 69.8), (x, 7.2, 69.8)) for x in (13.5, 26.5)]
