#!/usr/bin/env python3
"""Map_M5, the money house: every number of the map stands here. Run it: writes layout.json (build step 55_map_m5.lua reads it) and src/shared/Look/Map_M5.lua, then draws top.png and walks to every mark (walk.py).
Studs. x+ = right when you stand in the yard and look at the house (-z). Yard y 0, rooms and the front street y 6, roof y 18.
Boxes: name, x0, x1, y0, y1, z0, z1, look."""
import json, pathlib
HERE = pathlib.Path(__file__).resolve().parent
CH1 = HERE.parents[1]
F = 6.0      # floor of the rooms
B, STAIRS, SLOPES, MARKS, AREAS, USES, MOVING, LAMPS, PATHS, CAMERAS, PWALLS, PLACES = [], [], [], [], [], [], [], [], {}, [], [], []

def box(name, x0, x1, y0, y1, z0, z1, look="Plaster", folder="Buildings", **o):
    B.append(dict(name=name, b=[x0, x1, y0, y1, z0, z1], look=look, folder=folder, **o))
def ground(name, x0, x1, y1, z0, z1, look="Concrete", thick=1.0, **o):
    box(name, x0, x1, y1 - thick, y1, z0, z1, look, "Ground", **o)
def wall(name, axis, a0, a1, c0, c1, y0, y1, look="Plaster", holes=()):
    """a wall along an axis with holes (a0, a1, y0, y1), cut into as few boxes as possible"""
    def put(p, q, r, s):
        if q - p > 0.01 and s - r > 0.01:
            if axis == "x": box(name, p, q, r, s, c0, c1, look)
            else: box(name, c0, c1, r, s, p, q, look)
    cuts = sorted({a0, a1, *[v for h in holes for v in h[:2]]})
    runs = []                                               # strips between two hole edges, each with what is solid in it
    for p, q in zip(cuts, cuts[1:]):
        y, solid = y0, []
        for lo, hi in sorted(h[2:] for h in holes if h[0] <= p and h[1] >= q):
            if lo > y: solid.append((y, lo))
            y = max(y, hi)
        if y < y1: solid.append((y, y1))
        if runs and runs[-1][2] == solid: runs[-1][1] = q
        else: runs.append([p, q, solid])
    for p, q, solid in runs:
        for lo, hi in solid: put(p, q, lo, hi)
def mark(name, x, y, z, lx, lz, what, **attr):
    MARKS.append(dict(name=name, at=[x, y, z], look=[lx, lz], what=what, attr=attr))
def area(name, x0, x1, z0, z1, y0, y1, what="", **attr):
    AREAS.append(dict(name=name, b=[x0, x1, y0, y1, z0, z1], what=what, attr=attr))
def use(name, x, y, z, stand, what, **attr):
    USES.append(dict(name=name, at=[x, y, z], stand=stand, what=what, attr=attr))
def prop(name, x0, x1, y0, h, z0, z1, look="Wood", model="", **o):
    """a grey stand-in: model = the finished thing that comes here. yaw = where its front looks"""
    box(name, x0, x1, y0, y0 + h, z0, z1, look, "Props", **({"model": model} if model else {}), **o)
def lamp(id, x, y, z, color, bright, rng, angle, aim, zone, kind, lit=None, shadow=0, flag=None, flicker="no"):
    LAMPS.append(dict(id=id, kind=kind, pos=[x, y, z], color=color, brightness=bright, range=rng, angle=angle, aim=aim, zone=zone, lit=lit, shadow=shadow, flag=flag, flicker=flicker))

# ===== ground =====
ground("YardFloor", -20, 21, 0, 1, 31, "Slab")
ground("Base", -31, 9, F - 1, -79, 0, "Dark", 6)          # what the raised rooms stand on
ground("BaseE", 9, 21, F - 1, -79, -24.0, "Dark", 6)
ground("SideRoad", 25, 41, 0, 8, 62, "Asphalt")
ground("SideWalkGate", 21, 25, 0, 14, 32, "Slab")          # dropped kerb: the van goes over it
ground("SideWalkS", 21, 25, 0.35, 32, 62, "Slab", 1.35)
ground("SideWalkN", 21, 25, 0.35, 8, 14, "Slab", 1.35)
ground("SideWalkE", 41, 46, 0.35, 8, 62, "Slab", 1.35)
UP = lambda z: max(0.0, min(F, (8 - z) / 84 * F))         # the side street climbs from the yard to the front street
SLOPES += [dict(name="Hill", x0=25, x1=41, zLow=8, zHigh=-76, y0=0, y1=F, look="Asphalt"), dict(name="HillWalkW", x0=21, x1=25, zLow=8, zHigh=-76, y0=0.35, y1=F + .35, look="Slab"), dict(name="HillWalkE", x0=41, x1=46, zLow=8, zHigh=-76, y0=0.35, y1=F + .35, look="Slab")]
ground("Crossing", 25, 41, F, -86, -76, "Asphalt")
ground("CornerW", 21, 25, F + .35, -79, -76, "Slab", 1.35)
ground("CornerE", 41, 46, F + .35, -86, -76, "Slab", 1.35)
ground("FrontRoad", -150, 70, F, -104, -86, "Asphalt")
ground("FrontWalk", -150, 25, F + .35, -86, -79, "Slab", 1.35)
ground("FrontWalkE", 46, 70, F + .35, -86, -79, "Slab", 1.35)
ground("FarWalk", -150, 70, F + .35, -112, -104, "Slab", 1.35)

# floors of the rooms, 1 thick, each its own look
ground("FloorCounting", -21, 9, F, -24, 0, "Lino")
ground("FloorCorridor", -30, -22, F, -69, -19, "Tile")
ground("FloorPress", -20, 20, F, -61, -25, "Boards")
ground("FloorStore", -12, 4, F, -78, -62, "Boards")
ground("FloorFront", -21, -13, F, -78, -62, "Tile")
ground("FloorPaper", 5, 20, F, -78, -62, "Concrete")
for n, x0, x1, z0, z1 in [("SillShort", -1.5, 3, -25, -24), ("SillStairs", 12, 18, -25, -24), ("SillPress", -22, -20, -56.5, -51), ("SillCorr", -22, -21, -23.9, -19.4), ("SillStore", -6.25, -1.75, -62, -61), ("SillPaper", 10, 15, -62, -61), ("SillFront", -22, -21, -69, -62.7), ("SillBack", 3, 7.5, 0, 1)]:
    ground(n, x0, x1, F, z0, z1, "Trim")
ground("StairsFoot", 10, 20, 0, -5, 0, "Concrete")
ground("SillYard", 12.6, 17.4, 0, 0, 1, "Trim")
ground("StairsTop", 10, 20, F, -24, -19, "Concrete")
box("StairsUnder", 10, 20, -1, 5, -24, -19, "Dark", "Ground")
STAIRS += [dict(name="Stairs", axis="z", a0=10, a1=20, low=-5, high=-19, y0=0, y1=F, steps=12, look="Concrete"),
           dict(name="PorchSteps", axis="x", a0=1, a1=6.5, low=-14.5, high=-4.5, y0=0, y1=F, steps=12, look="Concrete")]
box("Porch", -4.5, 9.5, 0, F, 1, 6.5, "Concrete", "Ground")
ground("WestPassage", -33, -20, 0, 22.5, 30, "Concrete")

# ===== walls =====
wall("FacadeS", "x", -22, 21, 0, 1, 0, 20, "White", [(12.6, 17.4, 0, 7.6), (3, 7.5, F, 13.5), (-18, -14, 11, 15)])
wall("StairsWallW", "z", -24, 0, 9, 10, 0, 17)
wall("EastS", "z", -25, 0, 20, 21, 0, 20, "White")
wall("EastN", "z", -78, -25, 20, 21, 0, 28, "White")
wall("PressS", "x", -22, 21, -25, -24, 5, 28, "Brick", [(-1.5, 3, F, 13.5), (12, 18, F, 13.5), (-16, -8, 20, 25), (-4, 4, 20, 25), (8, 16, 20, 25)])
wall("CountingW", "z", -24, 0, -22, -21, 5, 20, "Plaster", [(-23.9, -19.4, F, 13.5)])
wall("West", "z", -78, -18, -31, -30, 0, 28, "White")
wall("CorridorS", "x", -30, -22, -19, -18, 0, 18, "White")
wall("PressW", "z", -61, -25, -22, -20, 5, 28, "Brick", [(-56.5, -51, F, 14)])
wall("CorridorN", "x", -30, -22, -70, -69, 5, 17)
wall("FrontW", "z", -78, -62, -22, -21, 5, 28, "Plaster", [(-69, -62.7, F, 14)])
wall("PressN", "x", -22, 20, -62, -61, 5, 28, "Brick", [(-6.25, -1.75, F, 13.5), (10, 15, F, 14)])
wall("FrontStore", "z", -78, -62, -13, -12, 5, 17)
wall("StorePaper", "z", -78, -62, 4, 5, 5, 17)
wall("FacadeN", "x", -31, 21, -79, -78, 0, 28, "White", [(-19.5, -14.5, F, 14), (7, 18, F, 15)])
wall("YardW", "z", 1, 32, -21, -20, 0, 11, "Brick", [(24, 28.5, 0, 7.5)])
wall("YardS", "x", -20, 21, 31, 32, 0, 11, "Brick")
wall("YardE", "z", 1, 31, 20, 21, 0, 11, "Brick", [(17, 29, 0, 11)])
wall("PassageS", "x", -34, -21, 30, 31, 0, 9, "Brick")
wall("PassageN", "x", -34, -21, 21.5, 22.5, 0, 9, "Brick")
wall("PassageW", "z", 22.5, 30, -34, -33, 0, 9, "Brick")
# ceilings and roofs. The hole over COUNTING is the skylight
SKY = (-10.6, -5.4, -15.7, -8.3)          # 5.2 x 7.4, the hole of the model Skylight
for n, x0, x1, z0, z1 in [("RoofS_w", -22, SKY[0], -24, 0), ("RoofS_e", SKY[1], 20, -24, 0), ("RoofS_n", SKY[0], SKY[1], -24, SKY[2]), ("RoofS_s", SKY[0], SKY[1], SKY[3], 0)]:
    box(n, x0, x1, 17, 18, z0, z1, "Roof", "Ground")
box("CorridorCeil", -30, -22, 16, 17, -69, -19, "Plaster")
box("NorthCeil", -21, 20, 16, 17, -78, -62, "Plaster")
box("NorthRoof", -30, 20, 26, 27, -78, -62, "Roof")
for n, z0, z1 in [("PressRoofA", -61, -52), ("PressRoofB", -49, -37), ("PressRoofC", -34, -25)]:
    box(n, -20, 20, 26, 27, z0, z1, "Roof")
for i, (z0, z1) in enumerate([(-52, -49), (-37, -34)]):   # two long north lights: the moon falls through them when the power is cut
    box(f"NorthLight{i+1}", -20, 20, 26.3, 26.5, z0, z1, "Glass", "Props", tr=.55, nosight=True)
box("PassageRoof", -34, -21, 9, 10, 21.5, 31, "Roof")
for i, x in enumerate((-16, -4, 8)):
    box(f"HighWindow{i+1}", x, x + 8, 20, 25, -24.6, -24.4, "Lit", "Props", glow=True)   # the pressroom shines over the roof: landmark from the yard
for i, x in enumerate((-18,)):
    box(f"YardWindow{i+1}", x, x + 4, 11, 15, .4, .6, "Lit", "Props", glow=True)
# neighbours and far fronts: only seen
for n, x0, x1, y1, z0, z1, look in [("NeighbourS", -34, 21, 24, 32, 62, "Brick"), ("NeighbourE1", 46, 60, 27, -26, 62, "Plaster"), ("NeighbourE2", 46, 60, 33, -79, -26, "Brick"), ("NeighbourW", -56, -34, 25, 0, 31.5, "Brick"), ("NeighbourW2", -56, -31, 27, -79, -18, "Plaster"), ("NeighbourW3", -34, -31, 21, -18, 21.5, "Brick"),
        ("RowW1", -82, -56, 31, -79, -60, "Brick"), ("RowW2", -116, -82, 27, -79, -60, "Plaster"), ("RowW3", -150, -116, 34, -79, -60, "Brick"), ("RowE", 60, 70, 29, -79, -60, "Plaster"),
        ("Far1", -150, -104, 33, -124, -112, "Plaster"), ("Far2", -104, -62, 27, -124, -112, "Brick"), ("Far3", -62, -24, 35, -124, -112, "Plaster"), ("Far4", -24, 18, 29, -124, -112, "Brick"), ("Far5", 18, 70, 32, -124, -112, "Plaster"), ("EndW", -156, -150, 34, -112, -79, "Dark"), ("EndE", 70, 76, 34, -112, -79, "Dark"), ("EndS", 21, 46, 12, 62, 63, "Dark")]:
    box(n, x0, x1, 0, y1, z0, z1, look, far=True)

# ===== where nobody goes =====
PWALLS += [["PorchRail", -4.4, 3.4, F, F + 9, 6.3, 6.5], ["RoofEdgeS", -22, 21, 18, 34, .4, .8], ["RoofEdgeW", -22, -21.6, 18, 34, -24, 1], ["RoofEdgeE", 20.6, 21, 18, 34, -24, 1], ["HillStop", 21, 46, 0, 20, -5, -4.6], ["StreetEnd", 21, 46, 0, 20, 58, 58.4], ["BackPorchEnd", 9.3, 9.6, F, 16, 1, 6.5]]
# ===== things (grey). Heights: low cover 3.2, tall over 5.5 =====
# yard
prop("BinA", 16.1, 19.9, 0, 4.1, 7, 13.8, "Metal", "Dumpster", yaw=-90)
prop("BinB", -19.8, -16, 0, 4.1, 10, 16.8, "Metal", "Dumpster", yaw=90)
prop("PaperBalesYard", 0, 6, 0, 3.2, 13, 16, "Paper", "m5:WasteBales")
prop("Skip", -13, -5, 0, 3.2, 24, 28.4, "Metal", "Skip")
prop("PalletsYard", -13, -9.5, 0, 3.2, 15.5, 19, "Wood", "PalletStack")
prop("PorchBoards", 3.4, 9.5, F, 3.2, 6.2, 6.5, "Wood", "boards nailed to the rail: cover in front of the back door")
for i in range(9): prop(f"RailPost{i+1}", -4.4 + i * .95, -4.3 + i * .95, F, 3.2, 6.35, 6.45, "Black", "iron rail", soft=True)   # open bars: the name behind them is seen from the gate
prop("RailTop", -4.4, 3.4, F + 3.1, .12, 6.34, 6.46, "Black", soft=True)
prop("Pipe", 18.8, 19.3, 0, 18.4, 1.05, 1.5, "Metal", "m5:RoofPipe", soft=True)
prop("GateN", 21.2, 21.5, 0, 9, 11, 17, "Metal", "m5:YardGate wing N, open")
prop("GateS", 21.2, 21.5, 0, 9, 29, 35, "Metal", "m5:YardGate wing S, open")
prop("ParkedCar1", 41.3, 45.7, .35, 4.2, 30, 44, "Metal", "CoveredCar")
# roof
prop("RoofVent", -19, -15, 18, 3.2, -8, -4, "Metal", "Vent")
prop("RoofAirCon", 3, 7, 18, 3.2, -21, -18, "Metal", "AirCon")
prop("Chimney", 12, 15, 18, 6, -22, -19, "Brick", "Chimney")
prop("SkyKerbN", -11.1, -4.9, 18, .7, -16.2, -15.7, "Metal", "m5:Skylight, pivot -8 18 -12"); prop("SkyKerbS", -11.1, -4.9, 18, .7, -8.3, -7.8, "Metal"); prop("SkyKerbW", -11.1, -10.6, 18, .7, -15.7, -8.3, "Metal"); prop("SkyKerbE", -5.4, -4.9, 18, .7, -15.7, -8.3, "Metal")
# COUNTING: two tables, the rack hides the way to the corridor
prop("TableA", -2, 5, F, 2.45, -18.6, -15.9, "Wood", "FoldingTable + CashTable + MoneyCounter")
prop("TableB", -2, 5, F, 2.45, -9.6, -6.9, "Wood", "FoldingTable + CashTable")
prop("Bale", -10.1, -5.9, F, 3.2, -13.7, -10.3, "Paper", "m5:PaperPallet (you land on it out of the skylight)")
prop("RackMid", -14.6, -13.2, F, 6.6, -17.7, -9.3, "Metal", "m5:EnvelopeShelf", yaw=90)
prop("ShelfFriday", -21, -19.6, F, 6.6, -13.2, -4.8, "Wood", "m5:EnvelopeShelf, FRIDAYS by shop name", yaw=90)
prop("BoxesDoor", -6.5, -2.5, F, 3.2, -3.4, -.4, "Paper", "Cartons")
prop("Cabinets", 6.5, 8.9, F, 4.4, -18.6, -14, "Metal", "m5:TypeCabinet", yaw=-90)
prop("ChairA", .5, 2.5, F, 1.6, -21.3, -19.6, "Wood", "ChairWood", soft=True)
prop("ChairB", .5, 2.5, F, 1.6, -5.9, -4.2, "Wood", "ChairWood", soft=True)
prop("Machine", .9, 2.4, F + 2.45, 1.4, -17.9, -16.6, "Metal", "MoneyCounter", soft=True, neon=False)
# CORRIDOR
prop("Reams0", -25, -22, F, 7, -30.2, -27.6, "Paper", "m5:PaperStackTall")
prop("Reams1", -30, -27.4, F, 7, -40, -36, "Paper", "m5:PaperStackTall")
prop("Lockers", -24.4, -22, F, 6.5, -48.5, -44, "Metal", "m5:Lockers")
prop("Trolley", -30, -27.6, F, 3.2, -58.5, -54, "Metal", "m5:PaperTrolley")
prop("HackBox", -22.7, -22, F + 3.1, 2.2, -26.6, -25, "Metal", "m5:CameraBox", soft=True, yaw=-90)
# PRESSROOM: press in the middle west, 17 x 17 free under the lamp
prop("PressBody", -8.2, -1.8, F, 7.2, -50.3, -37.7, "Black", "m5:PressOld, pivot -5 6 -44", yaw=90)   # its front, where the man works, looks at the lamp
for i, (x, z) in enumerate([(-18.9, -43), (17.5, -34), (17.5, -52)]):
    prop(f"Column{i+1}", x - .8, x + .8, F, 18.7, z - .8, z + .8, "Black", "m5:BeamBlackPost")
for i, z in enumerate((-34, -43, -52)):
    prop(f"Beam{i+1}", -20, 20, 24.7, 1.3, z - .55, z + .55, "Black", "m5:BeamBlack20 x2", soft=True)
prop("PalletNE", 5, 9.2, F, 3.2, -58.4, -55, "Paper", "m5:PaperPallet")
prop("PalletE", 16.2, 19.6, F, 3.2, -46, -41.8, "Paper", "m5:PaperPallet", yaw=90)
prop("Stone", 1.4, 7.4, F, 2.9, -32.4, -29, "Metal", "m5:ImposingTable")
prop("Rack", -13.6, -10, F, 5.6, -33.2, -30.4, "Metal", "m5:DryingRack")
prop("RollsW", -19.8, -16.2, F, 3.9, -41.8, -37.2, "Paper", "m5:PaperRolls")
prop("TypeCabinets", -19.9, -17.5, F, 4.4, -36.4, -27.2, "Wood", "m5:TypeCabinet x2", yaw=90)
prop("PlasticS", -13, -2.5, F, 10, -28.2, -28.1, "Plastic", "m5:PlasticSheet", soft=True, tr=.45)
prop("PlasticN", -16, -9, F, 10, -57.1, -57, "Plastic", "m5:PlasticSheet", soft=True, tr=.45)
prop("PlasticE", 19.2, 19.3, F, 10, -60, -53, "Plastic", "m5:PlasticSheet", soft=True, tr=.45)
prop("SwitchBoard", 6.15, 7.85, F + 2.4, 3.6, -25.5, -25, "Metal", "m5:MainSwitch, wall point 7 10.2 -25", soft=True, yaw=180)
# STORE
prop("SafeBody", -5.9, -2.1, F, 5, -78, -74.6, "Metal", "SafeBig", yaw=0)
prop("BagTable", -11.9, -9.2, F, 2.45, -73, -65.5, "Wood", "FoldingTable")
prop("StoreShelf", 2.2, 3.9, F, 7, -77.6, -72.6, "Wood", "BookShelf")
prop("Phone", 3.4, 4, F + 3.45, 1.7, -70.5, -69.5, "Black", "m5:WallPhone", soft=True, yaw=-90)
prop("Calendar", .65, 1.95, F + 3.75, 1.9, -62.1, -62, "Paper", "m5:CalendarFriday", soft=True, yaw=180)
prop("SafeNote", -3.1, -2.5, F + 3.9, .5, -74.62, -74.55, "Paper", "note: NEW NUMBER AFTER EVERY CLOSING", soft=True)
# FRONT, PAPER, STAIRS
prop("FrontDoor", -19.5, -14.5, F, 8, -78.7, -78.3, "Wood", "in m5:ShopFrontWhite, pivot -11 6.35 -79, yaw 180")
prop("FrontShutter", 7, 18, F, 9, -78.7, -78.3, "Metal", "shutter, shut")
prop("PaperRolls", 5.2, 8.6, F, 3.2, -77, -70, "Paper", "m5:PaperRolls")
prop("PaperPalletN", 15.6, 19.8, F, 3.2, -77, -73, "Paper", "m5:PaperPallet")
prop("StairsStack", 10.1, 12.5, 0, 3.2, -4, -1, "Paper", "Cartons")
prop("LandingStack", 17.9, 19.9, F, 3.2, -23.4, -20, "Paper", "m5:PaperTrolley")

# ===== things that move =====
def door(name, flag, hinge, size, at, open, look="Metal", kind="door", **attr):
    MOVING.append(dict(name=name, pivot=hinge, parts=[dict(name="Leaf", size=size, at=at, look=look)], attr=dict(Kind=kind, Flag=flag, **attr), open=open))
door("BackDoor", "backdoor", [7.5, F, .5], [4.5, 7.5, .3], [5.25, F + 3.75, .5], -100, "White", Seconds=1.0, Sound="door_open", SoundShut="door_shut")   # opens inward (-z)
door("YardDoor", "yarddoor", [17.4, 0, .5], [4.8, 7.6, .3], [15, 3.8, .5], 110, "Metal", Seconds=1.3, Sound="door_steel")                               # opens out into the yard
door("CorridorDoor", "door_corr", [-21.5, F, -23.9], [.3, 7.5, 4.5], [-21.5, F + 3.75, -21.65], 95, "White", Sound="door_open", SoundShut="door_shut") # into COUNTING, so the view down the corridor stays free
door("StoreDoor", "door_store", [-6.25, F, -61.5], [4.5, 7.5, .3], [-4, F + 3.75, -61.5], 100, "Metal", Sound="door_steel")
door("ShortDoor", "short", [-1.5, F, -24.5], [4.5, 7.5, .3], [.75, F + 3.75, -24.5], -100, "Metal", Sound="door_steel")
door("PaperDoor", "door_paper", [10, F, -61.5], [5, 8, .3], [12.5, F + 4, -61.5], 100, "Metal", Sound="door_steel")
door("WestDoor", "door_west", [-20.5, 0, 24], [.3, 7.5, 4.5], [-20.5, 3.75, 26.25], 100, "Metal", Sound="door_steel")
MOVING.append(dict(name="PressDoor", pivot=[-21, F, -53.75], parts=[dict(name="Leaf", size=[.4, 8, 5.9], at=[-22.2, F + 4, -53.75], look="Metal")], attr=dict(Kind="slide", Flag="door_press", Seconds=1.4, Sound="door_slide"), move=[0, 0, -5.8]))
MOVING.append(dict(name="Skylight", pivot=[-10.6, 18.7, -12], parts=[dict(name="Frame", size=[5.2, .2, 7.4], at=[-8, 18.8, -12], look="Glass", tr=.5)], attr=dict(Kind="door", Flag="skylight", Seconds=1.2, Sound="window_open"), roll=75))
MOVING.append(dict(name="SafeDoor", pivot=[-2.28, F, -74.5], parts=[dict(name="Door", size=[3.4, 3.8, .5], at=[-3.8, F + 2.67, -74.4], look="Metal")], attr=dict(Kind="door", Flag="safe", Seconds=1.6, Sound="safe_open"), open=112))
MOVING.append(dict(name="MainSwitch", pivot=[7, F + 4, -25.7], parts=[dict(name="Arm", size=[.24, 1.5, .24], at=[7, F + 4.75, -25.7], look="Red")], attr=dict(Kind="lever", Flag="dark_house", Seconds=.3, Sound="switch_main", Thin=True), pitch=-125))
NAME = (-3.6, F + 2)                                     # the big painted name, 12.4 x 5, over steps and porch: seen from the gate. Foot of m5:NameWall
MOVING.append(dict(name="PaintOver", pivot=[NAME[0], NAME[1], 1], parts=[dict(name="Paint", size=[12.4, 5, .06], at=[NAME[0], NAME[1] + 2.5, 1.09], look="Paint")], attr=dict(Kind="hide", Flag="wiped", Thin=True)))
MOVING.append(dict(name="NameWall", pivot=[NAME[0], NAME[1], 1], parts=[dict(name="Name", size=[12.4, 5, .04], at=[NAME[0], NAME[1] + 2.5, 1.02], look="Sign", text="DANIEL & ELENA")], attr=dict(), model="m5:NameWall"))
MOVING.append(dict(name="Bar", pivot=[15, 3.4, -.3], parts=[dict(name="Bar", size=[5.6, .4, .3], at=[15, 3.4, -.3], look="Wood")], attr=dict(Kind="drop", Flag="yarddoor", Fall=3.2, Thin=True, Sound="wood_drop")))
MOVING.append(dict(name="ShortBar", pivot=[.75, F + 3.4, -25.3], parts=[dict(name="Bar", size=[5.4, .4, .3], at=[.75, F + 3.4, -25.3], look="Wood")], attr=dict(Kind="drop", Flag="short", Fall=3.2, Thin=True, Sound="wood_drop")))
for i, z in enumerate((-71.8, -69.3, -66.8)):
    MOVING.append(dict(name=f"Bag{i+1}", pivot=[-10.5, F + 2.45, z], parts=[dict(name="Bag", size=[1.75, 1.6, 2.4], at=[-10.5, F + 3.25, z], look="Bag")], attr=dict(Kind="item", Id=f"bag{i+1}", Thin=True), model="MoneyBag"))
for n, x, y, w, d, look in [("Book", -3.2, 1.1, 1.1, .75, "Wood"), ("GarageEnvelope", -4.9, 1.1, 1, .64, "Paper"), ("PistolCase", -4, 2.1, 1.9, 1.1, "Black")]:
    MOVING.append(dict(name=n, pivot=[x, F + y, -75.4], parts=[dict(name=n, size=[w, .25, d], at=[x, F + y, -75.4], look=look)], attr=dict(Kind="item", Id={"Book": "book", "GarageEnvelope": "envelope", "PistolCase": "gun"}[n], Thin=True)))
for i, (x, y, z) in enumerate([(12, F + 9.6, -25.6), (-20.4 + .8, F + 9, -48), (15, 14.4, -19.5), (1, 10, 1.4), (-26, 15.6, -34)]):
    MOVING.append(dict(name=f"AlarmLamp{i+1}", pivot=[x, y, z], parts=[dict(name="Glass", size=[.7, .5, .5], at=[x, y, z], look="Alarm")], attr=dict(Kind="show", Flag="alarm", Thin=True)))
    lamp(f"A{i+1}", x, y - .4, z, [255, 74, 58], 1.6, 22, 0, None, "alarm", "alarm lamp, battery", lit=4, flag="alarm")
# the lamp of the big man fight = m5:LampPress. pivot = hook under the beam, it hangs 12 down and swings to and fro in 1.85 s
HOOK = [8, 24.7, -43]
MOVING.append(dict(name="PressLamp", pivot=HOOK, parts=[dict(name="Cord", size=[.12, 10.6, .12], at=[8, HOOK[1] - 5.3, -43], look="Black"), dict(name="Shade", size=[3.2, 1, 3.2], at=[8, HOOK[1] - 11.1, -43], look="Metal"), dict(name="Glass", size=[.8, .4, .8], at=[8, HOOK[1] - 11.8, -43], look="Lamp")], attr=dict(Swing=1.85, Thin=True), lamp="PL", model="m5:LampPress"))

MOVING.append(dict(name="PressGlow", pivot=[-1.6, 10.2, -43], parts=[dict(name="Glass", size=[.25, .25, .25], at=[-1.6, 10.2, -43], look="Lit")], attr=dict(Kind="show", Flag="press")))   # the green-white eye of the running press
# ===== guard cameras: Head turns, lens -Z =====
CAMERAS += [dict(id="cam1", at=[-23.2, 15, -44], look=[-25, F + 2, -26], attr=dict(Sweep=26, Turn=13, Wait=1.6, Sees=30, Half=22, Group="house")),
            dict(id="cam2", at=[-26, 15, -68.5], look=[-26, F + 2, -48], attr=dict(Sweep=24, Turn=13, Wait=1.6, Start=.5, Sees=34, Half=22, Group="house"))]

# ===== areas =====
area("BACKYARD", -20, 20, 1, 31, 0, 9, "the yard, 40 x 30")
area("GATE", 21, 46, 8, 56, 0, 9, "side street with the van, start")
area("PORCH", -4.5, 9.5, 1, 6.5, F, F + 8, "in front of the back door and the name")
area("ROOF", -22, 20, -24, 0, 18, 27, "over COUNTING and STAIRS")
area("COUNTING", -21, 9, -24, 0, F, F + 10.5, "30 x 24")
area("CORRIDOR", -30, -22, -69, -19, F, F + 10, "8 x 50")
area("FRONT", -21, -13, -78, -62, F, F + 10, "behind the corner: old shop hall, M5_4 comes from here")
area("PRESSROOM", -20, 20, -61, -25, F, F + 18, "40 x 36 x 20. While the press runs a step is heard only 0.35 as far", Quiet=.35, Flag="press")
area("LAMPLIGHT", 0, 17, -52, -35, F, F + 9, "the free floor under the hanging lamp")
area("STORE", -12, 4, -78, -62, F, F + 10, "16 x 16")
area("PAPER", 5, 20, -78, -62, F, F + 10, "closed paper room, men wait here")
area("STAIRS", 10, 20, -24, 0, 0, F + 10, "10 x 24, down to BACKYARD")
area("VANBACK", 10.5, 15.5, 19.5, 26.5, 0, 8, "behind the open van, when it stands in the gate")

# ===== marks =====
mark("NAIL", 24.4, 0, 27.4, 5, 0, "checkpoint 5.1, start: you got out of the van, gate and lit house in front")
mark("EYES", -23.6, F, -21.7, -26, -40, "checkpoint 5.3: corridor, hidden from camera 1")
mark("SAFE", -4, F, -65, -4, -76, "checkpoint 5.5: in STORE, safe in front")
mark("LAMP", -4, F, -58.6, 8, -43, "checkpoint 5.7: out of STORE with bag 1, press between you and the switch")
mark("BAG1", -7.6, F, -69, -4, -62, "checkpoint 5.8, first bag: STORE, way out in front")
mark("BAG2", -7.6, F, -67, -4, -62, "checkpoint 5.8, second bag")
mark("BAG3", -7.6, F, -71, -4, -62, "checkpoint 5.8, third bag")
mark("RUN", 11.6, 0, 23, 24, 23, "checkpoint 5.9: at the open back doors of the van")
mark("Gate", 18, 0, 23, 5, 0, "first step into the yard")
mark("PipeFoot", 18.6, 0, 4, 19, 0, "where you climb (use pipe)")
mark("PipeTop", 17.4, 18, -3, -8, -12, "roof end of the pipe: place him here")
mark("SkylightEdge", -3, 18, -12, -8, -12, "beside the skylight")
mark("SkylightDrop", -8, F + 3.2, -12, 1, -17, "on the paper bale, if the drop is done with place")
mark("InsideDoor", 5.2, F, -3, -17, -20, "first step into COUNTING by the DOOR way")
mark("Press", 1, F, -44, -5, -44, "at the starter of the press")
mark("PressLook", 3.4, F, -41, -19, -54, "where she stops: turn and see nobody")
mark("SafeKneel", -4, F, -72.6, -4, -78, "in front of the dial")
mark("PhoneStand", 1.4, F, -70, 4, -70, "at the wall phone")
mark("Load", 12.6, 0, 23, 24, 23, "bag into the van")
# men, name = id
mark("M5_1", -10, 0, 21.6, -21, 26, "G, yard, his back to the gate, looks at the west door", Patrol="M5_1 M5_1_1 M5_1_2 M5_1_3")
mark("M5_1_1", -16.5, 0, 7.6, -4, 8, "round of M5_1: foot of the porch steps")
mark("M5_1_2", 8.6, 0, 11, 15, 0, "round of M5_1: under the porch lamp")
mark("M5_1_3", -3, 0, 21, -10, 30, "round of M5_1: skip")
mark("COUNTER_M", 1.5, F + 1.6, -20.4, 1.5, -16, "seat (middle of the seat) behind table A, faces the back door", Seat=True)
mark("COUNTER_F", 1.5, F + 1.6, -5.1, 1.5, -9, "seat at table B, her back to the back door", Seat=True)
mark("M5_2", -16.8, F, -20.8, -21, -9, "S, between table A and the corridor door", Patrol="M5_2 M5_2_1 M5_2_2")
mark("M5_2_1", -4, F, -21.6, 1, -17, "round of M5_2: behind COUNTER_M")
mark("M5_2_2", -11.8, F, -21.4, -17, -10, "round of M5_2: end of the rack, looks away")
mark("M5_3", -26, F, -58, -26, -30, "G, corridor", Patrol="M5_3 M5_3_1")
mark("M5_3_1", -26, F, -34, -26, -24, "round of M5_3: turns here, 5 studs before the reams that hide you")
mark("M5_4", -17, F, -73, -17, -78, "G, in the hall behind the corner", Patrol="M5_4 M5_4_1 M5_4_2")
mark("M5_4_1", -24, F, -65.6, -26, -50, "M5_4 comes round the corner")
mark("M5_4_2", -26, F, -51.5, -26, -40, "M5_4 goes on to the press door")
mark("M5_5", 11, F, -31, 2, -44, "S, pressroom, watches the press", Patrol="M5_5 M5_5_1 M5_5_2")
mark("M5_5_1", 12.6, F, -55, 12.6, -61, "round of M5_5: north end")
mark("M5_5_2", 2, F, -55.4, -10, -57, "round of M5_5: at the store door")
mark("BIGMAN", 7, F, -27.4, 7, -25, "at the main switch, back to you")
mark("BigLamp", 9.6, F, -40.6, -2, -54, "he pushes the lamp here")
mark("Big4", 4.6, F, -46, -3, -58, "four studs from BigYou after the TAP TAP")
mark("BigYou", 1.8, F, -49, 8, -43, "where you stand when the lamp swings")
for i, (x, z) in enumerate([(3, -36), (13, -37), (14, -48.5), (1.5, -52), (-14, -56), (-11.8, -35)]):
    mark(f"BigWalk{i+1}", x, F, z, 8, -43, "round the lamp and the press, places he fights from")
for w, n, x, y, z, lx, lz, t in [("M5_6", "PaperR1", 12.5, F, -66, 12.5, -60, "S, first bag, out of PAPER (door_paper)"), ("M5_7", "WestR1", -28, 0, 26.2, -20, 26.2, "S, first bag, yard west door (door_west)"),
        ("M5_8", "FrontR1", -17, F, -67, -22, -66, "S, second bag, round the corner of the corridor"), ("M5_9", "CountR1", 5, F, -11.4, 0, -24, "S, second bag, through COUNTING (short)"),
        ("M5_10", "PaperR2", 12.5, F, -70, 12.5, -60, "HEAVY, third bag, out of PAPER"), ("M5_11", "WestR2", -31, 0, 26.2, -20, 26.2, "HEAVY, third bag, yard west door")]:
    mark(w, x, y, z, lx, lz, t)
mark("WestIn", -17.4, 0, 26.2, 10, 20, "reinforcement: first place in the yard")
mark("PaperIn", 12.5, F, -58, 6, -44, "reinforcement: first place in PRESSROOM")
mark("ShortIn", .8, F, -27, 0, -40, "reinforcement: first place out of COUNTING")
mark("CorridorIn", -18.4, F, -53.8, -4, -58, "reinforcement: first place out of the corridor")
mark("Extra1", -17, F, -75.4, -17, -62, "S, if you say the wrong number (1 of 2)")
mark("Extra2", 17, F, -66, 12.5, -60, "S, wrong number (2 of 2)")
for n, x, y, z, lx, lz, t in [("CoverYard1", 3, 0, 18, 3, 0, "behind the bales"), ("CoverYard2", -11.3, 0, 21, 0, 8, "behind the pallets"), ("CoverPorch", 6, F, 4.6, 8, 23, "over the boards of the rail"), ("CoverPress1", 7.2, F, -59.9 + .2, 8, -40, "behind pallet NE"), ("CoverPress2", 4.4, F, -27.2, 4, -44, "behind the stone table"), ("CoverPress3", 17.6, F, -39.6, 8, -52, "behind pallet E"), ("CoverStairsTop", 16.4, F, -22, 15, -5, "head of the stairs"), ("CoverStairsFoot", 13.8, 0, -2.5, 15, -20, "foot of the stairs")]:
    mark(n, x, y, z, lx, lz, "cover: " + t)
mark("Niche", -23.1, F, -42.4, -26, -56, "stand still here when she stops talking: the lockers hide you from M5_4")
mark("RosaBags", 13.2, 0, 18.2, 14, 4, "Rosa beside the open back of the van while the bags come")
mark("ROSA", 22.6, 0, 33.2, 21, 23, "Rosa beside her van at the start, if she gets out")
# camera places: At, LookAt and Fov are attributes (feet and flat look like every mark)
CAMS = [("CamStart", [25, 5, 29], [2, 8, 0], 70, "start: gate, lit porch, press windows over the roof"), ("CamName", [4.4, 10.8, 11.4], [-3.6, 9.4, 1], 60, "the name under the paint"), ("CamRoof", [17, 23, -3], [-9, 17, -14], 70, "roof, skylight, press windows"), ("CamCounting", [6.6, 11, -1.4], [-12, 8, -19], 70, "COUNTING from the back door"),
        ("CamCorridor", [-24.6, 10.6, -20.4], [-26, 9, -62], 70, "corridor"), ("CamPress", [-19, 11, -54], [8, 9.5, -40], 70, "PRESSROOM from the corridor door"), ("CamSwitch", [4.6, 10.6, -27.6], [7.4, 10.6, -25.2], 45, "film: the big hand on the switch"), ("CamLamp", [1.8, 10.5, -51], [10, 9, -39], 70, "film: he pushes the lamp"),
        ("CamStore", [2.6, 10.8, -63.2], [-6, 8, -76], 70, "STORE, safe"), ("CamCalendar", [-3.6, 9.6, -72.4], [1.2, 10.4, -62], 60, "you turn: nobody, only the calendar"), ("CamStairs", [15.6, 10.8, -23], [14.6, 1.5, 4], 70, "down the stairs into the yard"), ("CamVan", [4, 5, 28], [16, 4, 14], 70, "bags to the van"), ("CamFront", [-2, 12, -101], [-8, 14, -79], 70, "white street front out of the van")]
for n, a, l, fov, t in CAMS:
    mark(n, a[0], a[1], a[2], l[0], l[2], "camera: " + t, At=a, LookAt=l, Fov=fov)

# ===== uses =====
use("wipe", -1.6, F + 3.4, 1.3, [-1.6, F, 3.6], "wipes the paint away, DANIEL & ELENA", Verb="WIPE", Hold=2.5, Flag="wiped", Reach=6)
use("nail", 2.45, F + 4.2, 1.2, [2.2, F, 3.6], "the nail where the key hung", Verb="TOUCH", Label="THE NAIL")
use("lock", 3.5, F + 3.3, 1, [4.4, F, 3.4], "back door, three pins (DOOR way). Then: flag backdoor", Verb="PICK", Label="THE LOCK", Need="!backdoor")
use("pipe", 19, 3.6, 1.8, [18.6, 0, 4], "ROOF way: then place PipeTop", Verb="CLIMB", Hold=.8, Reach=6)
use("pipedown", 18.8, 19.6, -.6, [17.4, 18, -3], "back down: then place PipeFoot", Verb="CLIMB DOWN", Hold=.8, Again=True)
use("skylight", -5.4, 19, -12, [-3.2, 18, -12], "opens it, the paper bale lies 9 studs under it", Verb="OPEN", Label="SKYLIGHT", Hold=.8, Flag="skylight")
use("machine", 1.65, F + 3.3, -16.4, [1.6, F, -13.6], "counting machine: 214,300", Verb="READ", Label="THE MACHINE")
use("friday", -19.2, F + 4, -9, [-16.6, F, -9], "envelopes by shop name, eight say PRINT SHOP", Verb="READ", Label="ENVELOPES")
use("corridordoor", -21.2, F + 3.4, -20, [-18.8, F, -21.4], "COUNTING to CORRIDOR", Verb="OPEN", VerbOn="CLOSE", Flag="door_corr", Toggle=True)
use("box", -22.5, F + 3.8, -25.8, [-24.4, F, -25.6], "camera box, 12 s. Then flags hack_cam1, hack_cam2", Verb="HACK", Label="CAMERA BOX")
use("pressdoor", -22.4, F + 3.6, -51.6, [-24.8, F, -52.4], "CORRIDOR to PRESSROOM, slides", Verb="SLIDE", Flag="door_press")
use("press", -1.6, F + 3.4, -44, [1, F, -44], "starts the press: flag press", Verb="START", Label="THE PRESS", Flag="press")
use("sheet", .2, F + .5, -47.6, [1.4, F, -47.6], "the last sheet, without ink, in front of the press", Verb="READ", Label="A SHEET", Need="press")
use("boxes", -19.3, F + 1, -6.4, [-16.8, F, -6.4], "500 new envelopes in boxes under the shelf", Verb="LOOK", Label="BOXES")
use("storedoor", -2.3, F + 3.4, -61.2, [-3.6, F, -58.8], "PRESSROOM to STORE", Verb="OPEN", Flag="door_store")
use("safenote", -2.8, F + 4.1, -74.4, [-3.4, F, -72], "NEW NUMBER AFTER EVERY CLOSING", Verb="READ", Label="A NOTE")
use("dial", -4.1, F + 3.4, -74.1, [-4, F, -72.2], "the safe. Then flag safe", Verb="OPEN", Label="THE SAFE", Need="!safe")
use("calendar", 1.3, F + 4.7, -62.4, [.6, F, -65], "the empty Friday, the 30th", Verb="LOOK", Label="CALENDAR")
use("gun", -4, F + 2.3, -74.9, [-4, F, -72.2], "black Desert Eagle, card: 20 years. Thank you.", Verb="TAKE", Label="PISTOL", Need="safe")
use("book", -3.2, F + 1.3, -74.9, [-3.2, F, -72.2], "Vargo's book", Verb="READ", Label="HIS BOOK", Need="safe")
use("envelope", -4.9, F + 1.3, -74.9, [-4.9, F, -72.2], "the garage's envelope, Marco's thumbprint", Verb="TOUCH", Label="THUMBPRINT", Need="safe")
use("phone", 3.6, F + 4, -70, [1.4, F, -70], "wall phone", Verb="PICK UP", Label="PHONE")
for i, z in enumerate((-71.8, -69.3, -66.8)):
    use(f"bag{i+1}", -9.8, F + 3.2, z, [-7.8, F, z], f"bag {i+1}", Verb="TAKE", Label="BAG", Need="safe")
use("bar", 15, 3.4, -.6, [15, 0, -2.6], "bar of the steel door, from inside: flag yarddoor", Verb="LIFT", Label="THE BAR", Hold=.7, Flag="yarddoor")
use("short", .75, F + 3.4, -25.6, [.75, F, -27.8], "bar of the short door PRESSROOM to COUNTING: flag short, opens the loop", Verb="LIFT", Label="THE BAR", Hold=.7, Flag="short")
use("load", 15.2, 3.4, 23, [12.4, 0, 23], "bag into the van (it stands in the gate)", Verb="LOAD", Label="BAG", Again=True)
use("van", 14.8, 4.4, 24.6, [12.4, 0, 24], "get in, drive", Verb="GET IN")

# ===== lamps. zone: what `power <zone> off` puts out (flag dark_house). The hanging lamp and the street have their own =====
COOL, WARM, GREEN, MOON = [214, 228, 255], [255, 230, 196], [222, 240, 224], [150, 176, 230]
D = [0, -1, 0]
lamp("Y1", 15, 9.4, 2.6, COOL, 3.2, 26, 120, [0, -1, .35], "yard", "BarnLampTube", 8, 1)
lamp("Y2", 5.2, 15.4, 2.6, WARM, 3, 26, 120, [0, -1, .3], "yard", "BarnLamp", 8, 1)
lamp("Y3", 24, 19, 38, WARM, 3.6, 44, 120, D, "street", "StreetLamp", 11)
lamp("Y4", -19, 8.6, 26.2, COOL, 2.2, 18, 120, [.4, -1, 0], "yard", "CageBulb", 5)
lamp("C1", 1.5, 14.6, -17.2, GREEN, 2.6, 24, 130, D, "house", "TubeLampCeil", 7, 1)
lamp("C2", 1.5, 14.6, -8.2, GREEN, 2.6, 24, 130, D, "house", "TubeLampCeil", 7)
lamp("C3", -17.5, 14.8, -20, COOL, 1.6, 18, 120, D, "house", "CageBulb", 4.5)
lamp("K1", -26, 15.4, -32.5, COOL, 1.8, 18, 120, D, "house", "TubeLampCeil", 4.5)
lamp("K2", -26, 15.4, -47, COOL, 1.8, 18, 120, D, "house", "TubeLampCeil", 4.5)
lamp("K3", -25, 15.4, -64, COOL, 2.2, 20, 120, D, "house", "TubeLampCeil", 5, 1)
lamp("PL", 8, HOOK[1] - 12.1, -43, [255, 226, 178], 4.2, 34, 135, D, "lamp", "hanging lamp, swings", 11, 1)
lamp("P1", -4, 15, -59.6, COOL, 1.8, 20, 120, [0, -1, .2], "house", "TubeLampWall", 5)
lamp("P2", 15, 15, -26.6, COOL, 1.8, 20, 120, [0, -1, -.2], "house", "TubeLampWall", 5)
lamp("P3", -5.5, 21, -44, WARM, 2.2, 26, 110, D, "house", "BarnLamp", 7)
lamp("P4", -17.6, 15, -53.8, COOL, 1.6, 18, 120, D, "house", "TubeLampWall", 4.5)
lamp("T1", -4, 15, -69, WARM, 2.6, 22, 130, D, "house", "CageBulb", 8, 1)
lamp("S1", 15, 15.6, -13, COOL, 2.4, 26, 120, D, "house", "TubeLampCeil", 6, 1)
lamp("H1", -17, 15, -70, COOL, 1.4, 18, 120, D, "house", "TubeLampCeil", 4)
lamp("N1", 13, 15, -68, COOL, 1.4, 18, 120, D, "house", "TubeLampCeil", 5)
lamp("F1", -8, 26, -89, WARM, 4, 46, 120, [0, -1, .5], "street", "StreetLamp", 12, 1)
lamp("F2", -72, 26, -89, WARM, 4, 46, 120, D, "street", "StreetLamp", 12)
lamp("F3", 30, 25, -89, WARM, 4, 46, 120, D, "street", "StreetLamp", 12)
lamp("M1", 0, 25.8, -50.5, MOON, 1.2, 34, 120, D, "moon", "moon through the north light", 0)
lamp("M2", 0, 25.8, -35.5, MOON, 1.2, 34, 120, D, "moon", "moon through the north light", 0)
lamp("M3", -8, 17.6, -12, MOON, 1, 18, 80, D, "moon", "moon through the skylight", 0)
lamp("C4", 3.6, 10.4, -8.2, [255, 196, 128], 2.4, 14, 0, None, "house", "desk lamp", lit=4)
ZONES = dict(Yard=["A4", "Y1", "Y2", "Y3", "Y4", "S1", "P2"], Roof=["Y1", "Y2", "Y3", "C1", "C2", "P2", "M3"], Counting=["A1", "A3", "C1", "C4", "C2", "C3", "Y2", "M3", "K1", "Y1"], Corridor=["A2", "A5", "K1", "K2", "K3", "C3", "H1", "P4", "P3"], Press=["A1", "A2", "PL", "P1", "P2", "P3", "P4", "M1", "M2", "T1", "S1", "N1"], Store=["T1", "P1", "PL", "M1", "P3"], Stairs=["A3", "S1", "P2", "PL", "Y1", "M2"], Street=["F1", "F2", "F3", "Y3", "Y1", "Y2"])
ZBOX = [("Counting", -21, 9, -24, 0), ("Stairs", 10, 20, -24, 0), ("Corridor", -30, -22, -69, -19), ("Corridor", -21, -13, -78, -62), ("Press", -22, 20, -61, -25), ("Store", -12, 4, -78, -62), ("Press", 5, 20, -78, -62), ("Yard", -34, 46, 1, 62), ("Street", -150, 70, -112, -79), ("Street", 21, 46, -79, 1), ("Roof", -22, 21, -24, 1, 17.5)]   # Roof lies over Counting and Stairs: only useful once the look asks for y

# ===== ways of the van =====
PATHS["vanGate"] = dict(Speed=6, Stop=True, Start=True, points=[[17, 0, 23], [24, 0, 23]])
PATHS["vanOut"] = dict(Speed=21, Start=True, Stop=False, points=[[24, 0, 23], [30.5, 0, 22], [36, 0, 14.5], [37, 0, 6]] + [[37, round(UP(z), 3), z] for z in (-10, -30, -50, -68)] + [[36, F, -82], [30, F, -93.5], [18, F, -98.8], [-8, F, -99.5], [-50, F, -99.5], [-95, F, -99.5], [-140, F, -99.5]])

if __name__ == "__main__":
    van = next(m for m in json.load(open(CH1 / "models/docks/models.json"))["models"] if m["name"] == "RosaVan")
    keep = {k: van[k] for k in ("meshes", "colliders", "hinges")}
    out = dict(floor=F, boxes=B, stairs=STAIRS, slopes=SLOPES, playerwalls=PWALLS, moving=MOVING, cameras=CAMERAS, areas=AREAS, marks=MARKS, uses=USES, lamps=LAMPS, paths=PATHS, van=dict(at=[29.8, 0, 37], yaw=0, model=keep), start=dict(at=[24.4, .1, 27.4], look=[5, 0, 0]))
    (HERE / "layout.json").write_text(json.dumps(out, indent=1))

    def lua(v, d=1):
        if v is None: return "nil"
        if isinstance(v, bool): return "true" if v else "false"
        if isinstance(v, (int, float)): return f"{v:g}"
        if isinstance(v, str): return json.dumps(v)
        if isinstance(v, (list, tuple)): return "{ " + ", ".join(lua(x) for x in v) + " }" if v else "{}"
        return "{ " + ", ".join(f"{k} = {lua(x)}" for k, x in v.items() if x is not None) + " }"
    L = ["-- the look of Map_M5: same form as AlleyData, read by Graphics and Senses. Made by maps/Map_M5/layout.py, do not edit by hand", "-- a dry still night: no rain, no puddles, no steam", "return {"]
    def table(name, rows):
        L.append(f"\t{name} = {{" + ("" if rows else "},"))
        if rows: L.extend(f"\t\t{r}," for r in rows); L.append("\t},")
    table("lamps", [lua(l) for l in LAMPS])
    table("zones", [f"{k} = {lua(v)}" for k, v in ZONES.items()])
    table("zoneBoxes", [lua(list(z)) for z in ZBOX])
    table("ground", [lua([b["name"], b["b"][0], b["b"][1], b["b"][4], b["b"][5], b["b"][3], "asphalt" if b["look"] == "Asphalt" else "dry"]) for b in B if b["folder"] == "Ground" and b["name"].split("_")[0] not in ("Base", "BaseE", "StairsUnder", "RoofS")])
    table("ramps", [lua([s["name"], s["x0"], s["x1"], s["zLow"], s["zHigh"], s["y0"], s["y1"]]) for s in SLOPES] + [lua(["Stairs", 10, 20, -5, -19, 0, F])])
    table("covers", [lua(["House", -31, 21, 0, 17, -79, 0]), lua(["Passage", -34, -21, 0, 9, 21.5, 31])])
    table("cams", [lua(dict(name=n, at=a, look=l, fov=f)) for n, a, l, f, _ in CAMS])
    for n in ("tour", "runoff", "glints", "curtains", "drips", "streams", "steam", "puddles", "windowsLit"): table(n, [])
    L.append("}")
    p = CH1 / "src/shared/Look"; p.mkdir(exist_ok=True)
    (p / "Map_M5.lua").write_text("\n".join(L) + "\n")
    print(len(B), "boxes", len(MARKS), "marks", len(USES), "uses", len(AREAS), "areas", len(MOVING), "moving", len(LAMPS), "lamps")
