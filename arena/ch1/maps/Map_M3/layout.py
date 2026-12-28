"""Map_M3: every measure of the place. Writes layout.json (read by build/53_map_m3.lua), checks jumps and sight lines without the engine, draws topview.png.
python3 layout.py. Studs, y up. LAUNDRY looks to -z over the square, the roofs run to +z, east = +x."""
import json, math, os, random, re
HERE = os.path.dirname(os.path.abspath(__file__))
B, STAIRS, WEDGES, WALLS, BARS, MARKS, AREAS, USES, THINGS = [], [], [], [], [], [], [], [], []
FLIGHTS, LEDGES = [], []

def box(name, x0, x1, y0, y1, z0, z1, look, folder="Buildings", **o):
    B.append(dict(name=name, x0=x0, x1=x1, y0=y0, y1=y1, z0=z0, z1=z1, look=look, folder=folder, **o))
def house(name, x0, x1, z0, z1, top, wall, roof="RoofTar", y0=0):
    box(name, x0, x1, y0, top - .6, z0, z1, wall)
    box(name + "Roof", x0, x1, top - .6, top, z0, z1, roof, "Ground")
def rim(name, x0, x1, z0, z1, top, h=.7, t=.7, sides="NSEW", look="Trim"):  # N = -z, S = +z, W = -x, E = +x
    if "N" in sides: box(name + "Rim", x0, x1, top, top + h, z0, z0 + t, look)
    if "S" in sides: box(name + "Rim", x0, x1, top, top + h, z1 - t, z1, look)
    if "W" in sides: box(name + "Rim", x0, x0 + t, top, top + h, z0 + t, z1 - t, look)
    if "E" in sides: box(name + "Rim", x1 - t, x1, top, top + h, z0 + t, z1 - t, look)
def gate_rim(name, x0, x1, z, top, a, b, h=.7, t=.7):  # an edge along x with an opening a..b
    if a > x0: box(name + "Rim", x0, a, top, top + h, z, z + t, "Trim")
    if b < x1: box(name + "Rim", b, x1, top, top + h, z, z + t, "Trim")
def ledge(gap, x0, x1, y, z0, z1, low, high, end, top, axis="x", west=False):
    """iron walkway under a gap with stairs back up to the next roof. low > high or low < high = the way the stairs climb, end = where the upper step ends. west = the next roof lies to -x"""
    if axis == "x":
        a = z1 - 3.6
        box("Ledge", x0, x1, y - .3, y, z0, z1, "Grate", "Ground", gap=gap); box("LedgeTop", min(high, end), max(high, end), top - .3, top, a, z1, "Grate", "Ground", gap=gap)
        FLIGHTS.append(dict(axis="x", low=low, high=high, a=a, b=z1, y0=y, y1=top, gap=gap))
    else:
        a = x0 if west else x1 - 3.6
        box("Ledge", x0, x1, y - .3, y, z0, z1, "Grate", "Ground", gap=gap); box("LedgeTop", a, a + 3.6, top - .3, top, min(high, end), max(high, end), "Grate", "Ground", gap=gap)
        FLIGHTS.append(dict(axis="z", low=low, high=high, a=a, b=a + 3.6, y0=y, y1=top, gap=gap))
    LEDGES.append(dict(gap=gap, mid=[(x0 + x1) / 2, y, (z0 + z1) / 2], low=low, high=high, end=end, axis=axis, a=a, top=top))
def mark(name, x, y, z, lx=None, lz=None, **attr):
    MARKS.append(dict(name=name, at=[x, y, z], look=[x if lx is None else lx, z - 5 if lz is None else lz], attr=attr))
def cam(name, at, to, fov=70):
    MARKS.append(dict(name=name, at=list(at), aim=list(to), attr=dict(Camera=True, Fov=fov)))
def area(name, x0, x1, y0, y1, z0, z1): AREAS.append(dict(name=name, b=[x0, x1, y0, y1, z0, z1]))
def use(name, x, y, z, **attr): USES.append(dict(name=name, at=[x, y, z], attr=attr))
def wall(x0, x1, z0, z1, y0=26, y1=70): WALLS.append([x0, x1, y0, y1, z0, z1])

# ===== ground
box("Street", -260, 260, -2, -.4, -290, 420, "Street", "Ground")
box("SquareFloor", -66, 54, -.4, 0, -120, -30, "Slab", "Ground")

# ===== LAUNDRY 50 x 40 at 40
L = 40
house("Laundry", -25, 25, 0, 40, L, "LimeWhite")
H = 3.2
box("LowWall", -25, -10, L, L + H, 0, .8, "LimeWhite")
box("NestSill", -10, 10, L, L + 1.5, 0, .8, "Trim")  # the place of the rifle: the wall is broken down to 1.5 here
box("LowWall", 10, 25, L, L + H, 0, .8, "LimeWhite")
box("LowWall", -25, -24.2, L, L + H, .8, 39.2, "LimeWhite")
box("LowWall", -25, 25, L, L + H, 39.2, 40, "LimeWhite")
box("LowWall", 24.2, 25, L, L + H, .8, 11, "LimeWhite")
box("LowWall", 24.2, 25, L, L + H, 25, 39.2, "LimeWhite")
box("StairHut", -24.2, -14, L, L + 8, 28, 39.2, "LimeBlue")
box("StairHutDoor", -20.5, -16.5, L, L + 6.6, 27.8, 28.02, "PaintGreen", "Props")
box("Tank", 15, 21, L + 1, L + 7, 30, 36, "Plastic")
box("TankFoot", 15.4, 20.6, L, L + 1, 30.4, 35.6, "Concrete")
box("WashTub", -23.6, -20, L, L + 3.2, 12, 20, "Concrete")
box("CasePlinth", -15, -10, L, L + 3.2, .8, 2.2, "LimeWhite")
box("RifleCase", -14.4, -10.6, L + 3.2, L + 3.7, .5, 1.7, "CaseDark", "Props")
box("ChairSeat", -8, -6.2, L + 1.6, L + 1.8, 3, 4.8, "Metal", "Props"); box("ChairBack", -8, -6.2, L + 1.8, L + 3.4, 4.7, 4.85, "Metal", "Props"); box("ChairLegs", -7.8, -6.4, L, L + 1.6, 3.2, 4.6, "Metal", "Props", solid=False)
box("PostsList", -7.6, -6.6, L + 2, L + 3.2, 4.55, 4.68, "Paper", "Props", solid=False)
box("Radio", -9.4, -8.2, L + 1.5, L + 2.2, .15, .6, "CaseDark", "Props", solid=False)
box("LineBasket", 9.6, 12, L, L + 1.4, 9, 10.6, "Cloth", "Props", solid=False)
for i, (z, a, b) in enumerate([(12, -19, -3), (20, -18, 2), (28, -10, 13)]):
    for x in (a, b): BARS.append([[x, L, z], [x, L + 7.4, z], .3, "Metal", True])
    BARS.append([[a, L + 7.2, z], [b, L + 7.2, z], .08, "Metal", False])
    n = int((b - a) // 4.6)
    for k in range(n):
        c = a + (b - a) * (k + .5) / n
        box("Sheet", c - 1.95, c + 1.95, L + 1.6, L + 7.1, z - .04, z + .04, "Sheet", "Moving", cloth=True, solid=False)
wall(-25.4, 25, -.3, .1, 40); wall(-25.4, -25, 0, 40, 40); wall(-25.4, 32.6, 40, 40.4, 30)
wall(25, 70, 6, 6.4); wall(24.9, 25.2, 0, 10.8, 40)

# ===== the house at the corner of the square
house("Corner", 42, 66, -26, -2, 30, "LimePink"); rim("Corner", 42, 66, -26, -2, 30)

# ===== SQUARE 120 x 90
box("StallTop", -36, -24, 7.4, 7.6, -76, -67, "ClothRed", "Props", solid=False)
box("StallTable", -35, -25, 0, 3, -70, -67.5, "Wood", "Props")
box("StallRack", -35, -25, 0, 6.4, -75.6, -75, "Wood", "Props")
for x in (-35.8, -24.2):
    for z in (-75.8, -67.2): BARS.append([[x, 0, z], [x, 7.5, z], .3, "Metal", True])
for i, x in enumerate((-33, -31, -29, -27)): box("RedCap", x - .5, x + .5, 3, 3.5, -69.4, -68.4, "CapRed", "Props", solid=False)
box("Fountain", -10, 2, 0, 1.6, -92, -80, "Concrete", "Props")
box("FountainPost", -5, -3, 1.6, 6, -87, -85, "Concrete", "Props")
box("MarcoFrame", -34, -32.6, 3, 4.1, -68.2, -68, "Paper", "Props", solid=False)  # two men on a roof with a sign
for x0, z0 in ((12, -62), (30, -62), (-48, -80), (28, -98)):  # market stalls, cloth roofs. The last one sells bread
    box("MarketTable", x0, x0 + 8, 0, 3, z0, z0 + 3.4, "Wood", "Props")
    box("MarketCloth", x0 - 1, x0 + 9, 7.2, 7.4, z0 - 3, z0 + 3.6, "Cloth", "Props", solid=False)
    for x in (x0 - .8, x0 + 8.8):
        for z in (z0 - 2.8, z0 + 3.4): BARS.append([[x, 0, z], [x, 7.3, z], .25, "Metal", True])
box("BenchTree", -20, -14, 0, 1.5, -48, -46.2, "Wood", "Props"); box("BenchStop", -64, -62.2, 0, 1.5, -78, -72, "Wood", "Props")
BARS.append([[-62.5, 0, -70], [-62.5, 9, -70], .3, "Metal", True]); box("StopSign", -63.4, -61.6, 7.4, 9.2, -70.1, -69.9, "LimeBlue", "Props", solid=False)
box("TableWall", -63.6, -60.4, 2.6, 2.9, -106.6, -103.4, "Wood", "Props"); box("TableLeg", -62.3, -61.7, 0, 2.6, -105.3, -104.7, "Metal", "Props"); box("TableChair", -59.9, -58.3, 0, 1.6, -105.8, -104.2, "Wood", "Props")
box("HandCart", -14, -9, .8, 2.4, -75, -72, "Wood", "Props"); box("CartBox", -13, -11.4, 2.4, 3.6, -74.4, -73, "Cloth", "Props", solid=False)
BARS.append([[46, 0, -113], [46, 15, -113], .4, "Metal", True]); box("LampHead", 44.4, 46.2, 14.6, 15.1, -113.4, -112.6, "Metal", "Props", solid=False)
for x, z in ((-42, -35), (20, -115), (-60, -36)):
    box("TreePot", x - 2.5, x + 2.5, 0, 1.6, z - 2.5, z + 2.5, "Concrete", "Props")
    BARS.append([[x, 1.6, z], [x, 9, z], .9, "Wood", True])
    box("TreeTop", x - 4, x + 4, 8, 14, z - 4, z + 4, "Leaf", "Props", solid=False)
# the yellow awning at the far wall: the spy, the sweeper, the door he leaves through
box("AwningYellow", -34, -17, 9.2, 9.4, -122, -113.6, "Yellow", "Props", solid=False)
for x in (-33.6, -17.4): BARS.append([[x, 0, -114], [x, 9.2, -114], .25, "Metal", True])
box("AwningDark", -28, -24, 0, 7, -122, -121.96, "CaseDark", "Props", solid=False)
THINGS.append(dict(name="AwningDoor", kind="door", attr=dict(Flag="awningdoor", Angle=-95, Seconds=.5), b=[-28, -24, 0, 7, -122, -121.7], look="PaintGreen", pivot=[-28, 0, -121.8]))
# houses around it, all under the lines to the three roofs
for n, x0, x1, z0, z1, t, w, r in (
    ("NorthA", -66, -40, -146, -122, 30, "LimeBlue", "RoofClay"), ("NorthB", -40, -14, -150, -122, 34, "LimeWhite", "RoofTar"), ("NorthC", -14, 10, -146, -122, 27, "LimePink", "RoofClay"),
    ("WestA", -92, -70, -122, -94, 28, "LimePink", "RoofTar"), ("WestB", -90, -70, -90, -62, 33, "LimeWhite", "RoofClay"), ("WestC", -94, -70, -58, -32, 26, "Brick", "RoofTar"), ("WestD", -72, -34, -8, 34, 27, "LimeBlue", "RoofTar"),
    ("EastA", 58, 82, -120, -92, 31, "LimeWhite", "RoofTar"), ("EastB", 58, 84, -88, -60, 27, "Brick", "RoofClay"), ("EastC", 60, 84, -56, -32, 24, "LimeBlue", "RoofTar"), ("EastD", 74, 100, -28, 4, 30, "LimeWhite", "RoofClay")):
    house(n, x0, x1, z0, z1, t, w, r); rim(n, x0, x1, z0, z1, t)
# church, tower in front with an open room for the bell
house("Church", 28, 52, -166, -128, 32, "LimeWhite", "RoofClay")
box("ChurchFront", 28, 52, 0, 38, -128, -126, "LimeWhite")
box("ChurchStep", 33, 47, 0, 1.6, -126, -122.6, "Concrete", "Ground"); box("ChurchStep", 33, 47, 0, .8, -122.6, -120.6, "Concrete", "Ground")
box("ChurchDoor", 36, 44, 0, 11, -126, -125.8, "Wood", "Props")
TX0, TX1, TZ0, TZ1 = 14, 28, -138, -124
box("Tower", TX0, TX1, 0, 50, TZ0, TZ1, "LimeWhite")
for x in (TX0, TX1 - 2.2):
    for z in (TZ0, TZ1 - 2.2): box("TowerPost", x, x + 2.2, 50, 61, z, z + 2.2, "LimeWhite")
box("TowerRoof", TX0 - .6, TX1 + .6, 61, 62.4, TZ0 - .6, TZ1 + .6, "Trim")
box("TowerCap", TX0 + 3, TX1 - 3, 62.4, 68, TZ0 + 3, TZ1 - 3, "RoofClay")
box("Bell", 19.2, 22.8, 56, 60, -132.8, -129.2, "Bell", "Moving", solid=False, bell=True)
BARS.append([[21, 50, -127.6], [21, 58, -127.6], .22, "Rope", False])

# ===== FAR 1 2 3, one man each, only sky behind them
FAR = {"FAR1": (-131, -111, -125, -105, 50, "LimeBlue"), "FAR2": (-26, -4, -200, -180, 56, "LimePink"), "FAR3": (128, 168, -168, -148, 54, "LimeWhite")}
for n, (x0, x1, z0, z1, t, w) in FAR.items():
    house(n + "House", x0, x1, z0, z1, t, w)
    area(n, x0, x1, t, t + 9, z0, z1)
# bank: a water tank on legs, a crate in its shade
box("BankTank", -122, -112.4, 58.4, 64, -115, -106.4, "Plastic")
for x in (-121.6, -112.8):
    for z in (-114.6, -106.8): BARS.append([[x, 50, z], [x, 58.4, z], .4, "Metal", True])
box("BankCrate", -118, -116, 50, 51.5, -111, -109, "Wood", "Props")
# hotel: big letters on the roof. The T has fallen down, he stands where it was
for i, x in enumerate((-22.8, -19.1, None, -11.7, -8)):
    if x: box("HotelLetter" + "HOTEL"[i], x - 1.3, x + 1.3, 56.5, 61.5, -181, -180.5, "Trim", "Props")
box("HotelRail", -24.4, -6.4, 56, 56.5, -181, -180.5, "Metal", "Props"); box("HotelLetterT", -18, -13, 56, 56.4, -192, -189.4, "Trim", "Props"); box("HotelCrate", -17.6, -15.6, 56, 57.5, -185.6, -183.7, "Wood", "Props")
box("HotelHut", -25, -19, 56, 63, -199, -193, "LimeWhite")
# theater: the long roof, he walks from end to end
box("TheaterLight", 140, 158, 54, 55.4, -165, -158, "Metal")

# ===== RUN. Each: name, x0 x1 z0 z1 top, wall. Openings of the rims = the way
def roof(n, x0, x1, z0, z1, top, w, r, gin, gout, sides="WE"):
    house(n, x0, x1, z0, z1, top, w, r); rim(n, x0, x1, z0, z1, top, sides=sides)
    if gin: gate_rim(n, x0, x1, z0, top, *gin)
    if gout: gate_rim(n, x0, x1, z1 - .7, top, *gout)
R = {}
roof("R1", 33, 65, 8, 44, 37, "Brick", "RoofTar", (47, 57), (50, 62), "E")
box("R1Rim", 33, 33.7, 37, 37.7, 26, 36, "Trim"); box("R1Rim", 33, 33.7, 37, 37.7, 8, 12, "Trim")
box("SpyHut", 56, 64.3, 37, 45, 17.3, 18, "LimeWhite"); box("SpyHut", 56, 64.3, 37, 45, 8.7, 9.4, "LimeWhite"); box("SpyHut", 63.6, 64.3, 37, 45, 9.4, 17.3, "LimeWhite"); box("SpyHut", 56, 56.7, 37, 44, 9.4, 11, "LimeWhite")
box("SpyHut", 56, 56.7, 37, 44, 15.4, 17.3, "LimeWhite"); box("SpyHut", 56, 56.7, 44, 45, 9.4, 17.3, "LimeWhite"); box("SpyHutTop", 55.6, 64.6, 45, 45.5, 8.4, 18.3, "Trim", "Ground")
box("PigeonLoft", 37.4, 46, 37, 44, 29, 41, "Wood"); box("LoftNet", 46, 46.2, 38, 43.4, 30, 40, "Metal", "Props", solid=False)
box("VaultWall", 49, 61, 37, 40.2, 31, 32, "Brick"); box("GrainCrate", 60.4, 62.4, 37, 38.5, 36, 38, "Wood", "Props")
roof("R2", 40, 68, 51, 73, 36, "LimeWhite", "RoofTar", (45, 61), (42, 53))
box("TankA", 60.5, 66.5, 37, 43, 57, 63, "Plastic"); box("TankAFoot", 61, 66, 36, 37, 57.5, 62.5, "Concrete")
box("PipeBox", 44, 52, 36, 39.2, 57, 58.4, "Concrete")
house("R3", 32, 62, 82, 114, 31, "LimePink", "RoofTin")  # the tin roof rises from 31 to 39
WEDGES.append(dict(name="TinRoof", x0=32, x1=62, y0=31, y1=39, z0=82, z1=114, look="RoofTin"))
box("TinLight", 56, 61, 33, 39.9, 104, 105.5, "Metal")
box("TinVent", 36, 41, 33, 42, 96, 101, "Metal")
roof("R4", 36, 66, 124, 150, 33, "LimeBlue", "RoofTar", (44, 60), None, "E")
box("R4Up", 36, 52, 33, 40, 144, 150, "Brick"); box("R4Rim", 36, 36.7, 33, 33.7, 124, 144, "Trim"); box("R4Rim", 52, 66, 33, 33.7, 149.3, 150, "Trim")
STAIRS.append(dict(x0=40, x1=46, zLow=130, zHigh=144, y0=33, y1=40, steps=10))
box("Cover4a", 52, 58, 33, 36.2, 134, 135, "Concrete"); box("Cover4b", 48.5, 51, 33, 39, 138, 142, "Metal")
roof("R5", 30, 62, 158, 186, 38, "LimeWhite", "RoofTar", (37, 58), None, "W")
box("R5Rim", 61.3, 62, 38, 38.7, 158.7, 178, "Trim"); box("R5Rim", 30, 49, 38, 38.7, 185.3, 186, "Trim")
box("CableHut", 49, 62, 38, 46, 178, 186, "LimeBlue")
STAIRS.append(dict(x0=52, x1=58, zLow=164, zHigh=178, y0=38, y1=46, steps=11))
box("Cover5a", 39, 45, 38, 41.2, 171, 172, "Brick"); box("Cover5b", 33, 36, 38, 44, 170, 174, "Wood")
roof("R6", 28, 58, 224, 240, 39, "Brick", "RoofTar", None, (37, 49)); box("R6Rim", 28, 36, 39, 39.7, 224, 224.7, "Trim"); box("R6Rim", 50, 58, 39, 39.7, 224, 224.7, "Trim")
box("Chimney", 50, 53.5, 39, 46, 231, 234, "Brick")
for x in (54, 56.6): BARS.append([[x, 46, 185.2], [x, 54, 185.2], .35, "Metal", True])
BARS.append([[53.6, 53.4, 185.2], [57, 53.4, 185.2], .35, "Metal", False])
for x in (41, 45): BARS.append([[x, 39, 234.5], [x, 47.2, 234.5], .35, "Metal", True])
BARS.append([[40.6, 46.8, 234.5], [45.4, 46.8, 234.5], .35, "Metal", False])
BARS.append([[55.3, 53.4, 185.2], [43, 46.8, 234.5], .14, "Cable", False])
# ===== after the cable: the loop. R7 roof door > DOWN through the top floor > window > R8 back along the next street > R9 the laid table > R10 the way he shuts > R11 plank > R12
# R7: a house that has grown over the lane. Its top floor (28) is one closed corridor, 46..98 along x, then 254..230 along z
box("R7", 30, 62, 0, 27.4, 247, 264, "LimePink"); box("R7", 30, 46, 27.4, 37.4, 247, 264, "LimePink"); box("R7", 46, 62, 27.4, 37.4, 247, 254, "LimePink"); box("R7", 46, 62, 27.4, 37.4, 262, 264, "LimePink")
box("R7Floor", 46, 98, 27.4, 28, 254, 262, "Concrete", "Ground")
box("R7Roof", 30, 46, 37.4, 38, 247, 264, "RoofTar", "Ground"); box("R7Roof", 46, 60, 37.4, 38, 247, 254, "RoofTar", "Ground"); box("R7Roof", 46, 60, 37.4, 38, 262, 264, "RoofTar", "Ground"); box("R7Roof", 60, 62, 37.4, 38, 247, 264, "RoofTar", "Ground")
rim("R7", 30, 62, 247, 264, 38, sides="W"); gate_rim("R7", 30, 62, 247, 38, 37, 52)
box("R7High", 30, 62, 38, 45, 263.3, 264, "Brick"); box("R7High", 61.3, 62, 38, 45, 247.7, 253.3, "Brick")  # the only way on is the door
box("RoofHut", 46, 62, 38, 46, 253.3, 254, "LimeWhite"); box("RoofHut", 46, 62, 38, 46, 262, 262.7, "LimeWhite"); box("RoofHut", 61.3, 62, 38, 46, 254, 262, "LimeWhite"); box("RoofHut", 46, 46.7, 45, 46, 254, 262, "LimeWhite"); box("RoofHutTop", 45.4, 62.6, 46, 46.5, 252.8, 263.2, "Trim", "Ground")
box("RoofDoorOpen", 41.8, 46, 38, 45, 262.1, 262.35, "PaintGreen", "Props", solid=False)  # it stands open and hangs against the wall: nobody can be shut out
FLIGHTS.append(dict(axis="x", low=60, high=47, a=254, b=262, y0=28, y1=38, gap="R7", look="Concrete", solid=True))
box("R7Floor", 46, 47, 37.4, 38, 254, 262, "Concrete", "Ground")
# the part over the lane, and the house on the other side. Behind the corner the window
for z0, z1 in ((253, 254), (262, 263)): box("Passage", 62, 84, 27, 37.4, z0, z1, "Brick")
box("PassageFloor", 62, 84, 26, 27.4, 253, 263, "Wood"); box("PassageRoof", 62, 84, 37.4, 38, 253, 263, "RoofTin", "Ground")
box("Lodge", 84, 104, 0, 27.4, 229, 264, "LimeBlue"); box("Lodge", 84, 90, 27.4, 37.4, 229, 254, "LimeBlue"); box("Lodge", 98, 104, 27.4, 37.4, 229, 264, "LimeBlue"); box("Lodge", 84, 98, 27.4, 37.4, 262, 264, "LimeBlue")
box("R7Floor", 90, 98, 27.4, 28, 229, 254, "Concrete", "Ground"); 
for a, b, c, d in ((84, 91.5, 229, 264), (96.5, 104, 229, 264), (91.5, 96.5, 229, 254.5), (91.5, 96.5, 260.5, 264)): box("LodgeRoof", a, b, 37.4, 38, c, d, "RoofTar", "Ground")
rim("Shaft", 90.8, 97.2, 253.8, 261.2, 38, h=2)  # the hole for light and air over the corner: at the end of the dark corridor lies sun
rim("Lodge", 84, 104, 229, 264, 38, h=1.2)
box("Window", 90, 91.4, 28, 37.4, 229, 230, "LimeBlue"); box("Window", 96.6, 98, 28, 37.4, 229, 230, "LimeBlue"); box("Window", 91.4, 96.6, 35.6, 37.4, 229, 230, "LimeBlue")
box("WindowSill", 91.4, 96.6, 28, 29.4, 229, 230, "Trim"); box("WindowBench", 91.8, 96.2, 28, 28.7, 230, 232, "Wood", "Ground")
for x0, x1 in ((88.2, 91.3), (96.7, 99.8)): box("Shutter", x0, x1, 29.2, 35.8, 228.7, 228.95, "PaintGreen", "Props", solid=False)
# what hangs there: it rained in the night, so the washing of the whole floor hangs inside. You push through it, he is a shadow in it
for x in (70.5, 80.5):
    BARS.append([[x, 36.2, 254], [x, 36.2, 262], .08, "Metal", False])
    for z in (256.1, 260): box("Sheet", x - .04, x + .04, 29.6, 36.1, z - 1.7, z + 1.7, "Sheet", "Moving", cloth=True, solid=False)
for z, a, b in ((249, 91.7, 97.9), (240, 90.1, 96.3)):  # one sheet each, once left, once right: the window stays in sight
    BARS.append([[90, 36.2, z], [98, 36.2, z], .08, "Metal", False])
    box("Sheet", b - 3.4 if a > 91 else a, b if a > 91 else a + 3.4, 29.6, 36.1, z - .04, z + .04, "Sheet", "Moving", cloth=True, solid=False)
# the people of the floor: door after door is pulled shut in front of him. Nobody has seen anything
for x in (66, 74, 84):
    box("FlatDark", x, x + 3.8, 28, 35.2, 253.96, 254.02, "CaseDark", "Props", solid=False)
for x in (68.5, 78): box("FlatDoor", x, x + 3.8, 28, 35.2, 261.94, 262.02, "PaintGreen", "Props", solid=False)
box("FlatDark", 97.96, 98.02, 28, 35.2, 243.5, 247.3, "CaseDark", "Props", solid=False); box("FlatDoor", 90 - .02, 90.06, 28, 35.2, 250, 253.8, "PaintGreen", "Props", solid=False)
box("ShoeShelf", 73.6, 75.6, 28, 30.4, 260.8, 262, "Wood", "Props"); box("GasBottle", 90.1, 91.5, 28, 31, 240.6, 242, "Metal", "Props")
# R8: out of the window, up the tiles, and back along the next street: over there lies every roof you came over, and the sheets of LAUNDRY
box("R8", 84, 104, 0, 27.4, 187, 229, "LimeWhite"); box("R8Roof", 84, 104, 27.4, 28, 187, 229, "RoofTar", "Ground")
WEDGES.append(dict(name="TileRoof", x0=84, x1=104, y0=28, y1=42, z0=187, z1=219, look="RoofClay", back=True))
house("R8", 84, 104, 104, 187, 42, "LimeWhite"); rim("R8", 84, 104, 104, 187, 42, sides="NW")
rim("R8Low", 84, 104, 219, 229, 28, sides="WE")
box("R8Wall", 103.3, 104, 42, 47.4, 117, 187, "Brick")  # the blind wall of the neighbour: the way over is at its end
box("R8Hut", 95, 103.3, 42, 49, 166, 175, "LimeWhite"); box("Cover8", 84.7, 89, 42, 45.2, 170, 171.4, "Brick")
# his post: the chair looks at LAUNDRY, strokes on the wall, one for every day
box("PostWall", 84.7, 85.3, 42, 49, 118, 128, "BlockRaw"); box("PostRoof", 84.5, 91, 49.2, 49.4, 117, 129, "Cloth", "Props", solid=False)
for z in (117.4, 128.6): BARS.append([[90.6, 42, z], [90.6, 49.2, z], .25, "Metal", True])
box("PostChair", 86.6, 88.2, 43.6, 43.8, 114.4, 116, "Wood", "Props"); box("PostChair", 86.6, 88.2, 42, 43.6, 114.6, 115.8, "Wood", "Props", solid=False); box("PostChair", 86.6, 88.2, 43.8, 45.6, 115.9, 116.1, "Wood", "Props")
for i in range(11): box("PostStroke", 85.3, 85.34, 45, 46.1, 120 + i * .45 + (i // 5) * .5, 120.12 + i * .45 + (i // 5) * .5, "CaseDark", "Props", solid=False)
# washing across the roof: he goes through it before you
for x in (85, 103): BARS.append([[x, 42, 146], [x, 49.4, 146], .3, "Metal", True])
BARS.append([[85, 49.2, 146], [103, 49.2, 146], .08, "Metal", False])
for x in (87.2, 91.6, 96.4, 100.8): box("Sheet", x - 1.95, x + 1.95, 43.6, 49.1, 145.96, 146.04, "Sheet", "Moving", cloth=True, solid=False)
# R9: Sunday, ten past twelve. First the garden of the house, beans in old bath tubs: over them or round them. Then the table is laid for the whole house, they are not back from church
house("R9", 112, 138, 104, 206, 40, "LimePink"); rim("R9", 112, 138, 104, 206, 40, sides="NE")
box("R9Rim", 112, 112.7, 40, 40.7, 104.7, 106, "Trim"); box("R9Rim", 112, 112.7, 40, 40.7, 131, 206, "Trim")
for x0, x1, z in ((118.4, 130, 126), (113.4, 127.6, 138)):
    box("Bed", x0, x1, 40, 42, z, z + 2.4, "Concrete"); box("BedGreen", x0 + .3, x1 - .3, 42, 42.5, z + .3, z + 2.1, "Leaf", "Props", solid=False)
TB = (121, 126, 176, 204.8)
box("LongTable", TB[0], TB[1], 42.6, 43, TB[2], TB[3], "Wood", "Ground")
for z in (177, 186, 195, 203.6): box("TableLegs", 121.6, 125.4, 40, 42.6, z - .3, z + .3, "Wood", "Props")
box("TableCloth", 120.9, 126.1, 42.1, 43.03, 178.4, 202.4, "Sheet", "Props", solid=False)
for i in range(8):
    for x in (121.7, 124.3): box("Plate", x, x + 1, 43.03, 43.12, 179.5 + i * 2.9, 180.5 + i * 2.9, "Trim", "Props", solid=False)
for z in (181, 189.6, 198): box("Bowl", 122.9, 124.1, 43.03, 43.6, z, z + 1.2, "Metal", "Props", solid=False)
for x in (118.2, 127.2):
    for z in (179, 192): box("TableBench", x, x + 1.4, 41.2, 41.6, z, z + 11, "Wood", "Props"); box("TableBench", x + .3, x + 1.1, 40, 41.2, z + .6, z + 10.4, "Wood", "Props", solid=False)
box("TableShade", 116.6, 130.4, 52, 52.2, 177, 204, "Cloth", "Props", solid=False)
for x in (117, 130):
    for z in (177.4, 203.6): BARS.append([[x, 40, z], [x, 52, z], .3, "Wood", True])
box("Kitchen", 131.6, 137.3, 40, 47.6, 158, 172, "LimeWhite"); box("Stove", 129.8, 131.6, 40, 43, 162, 167, "Concrete", "Props")
box("R9Hut", 112.7, 117, 40, 47, 166, 173, "Brick")
# R10: sheds right across the roof. The middle is shut by the tin he pulls down: right over the low shed (a board leads up), left through the washing
house("R10", 112, 138, 213, 298, 38, "LimeWhite"); rim("R10", 112, 138, 213, 298, 38, sides="ES")
box("R10Rim", 112, 112.7, 38, 38.7, 213, 281.6, "Trim"); box("R10Rim", 112, 112.7, 38, 38.7, 296.4, 298, "Trim")
box("ShedLow", 112.7, 120.7, 38, 42.2, 240, 252, "Brick"); box("ShedTop", 112.7, 120.7, 42.2, 42.5, 240, 252, "RoofTin", "Ground")
WEDGES.append(dict(name="ShedBoard", x0=114, x1=119.4, y0=38, y1=42.5, z0=229, z1=240, look="Plank"))
box("ShedWall", 120.7, 121.3, 38, 46, 240, 252, "Brick"); box("ShedWall", 128.7, 131.5, 38, 46, 240, 252, "Brick")
BARS.append([[131.5, 45.4, 246], [138, 45.4, 246], .08, "Metal", False]); BARS.append([[131.5, 45.4, 250], [138, 45.4, 250], .08, "Metal", False])
for z in (246, 250): box("Sheet", 132.4, 136.6, 39.4, 45.3, z - .04, z + .04, "Sheet", "Moving", cloth=True, solid=False)
for x in (113.2, 131.6):
    for z in (260, 268): box("WaterTank", x, x + 5, 38.8, 44.4, z, z + 5, "Plastic"); box("WaterTankFoot", x + .3, x + 4.7, 38, 38.8, z + .3, z + 4.7, "Concrete")
# R11, the plank over the lane, R12 the last roof
house("R11", 80, 105, 278, 300, 38, "Brick"); rim("R11", 80, 105, 278, 300, 38, sides="NS")
box("Dish", 86, 90, 38, 44, 279.4, 282.6, "Metal"); box("Cover11", 92, 98, 38, 41.2, 296, 297, "Concrete")
box("Plank", 67.2, 80.8, 37.95, 38.2, 287.8, 290.2, "Plank", "Ground")
house("R12", 34, 68, 283, 311, 38, "LimeBlue"); rim("R12", 34, 68, 283, 311, 38, sides="NW"); gate_rim("R12", 34, 68, 310.3, 38, 38, 60)
box("R12Rim", 67.3, 68, 38, 38.7, 294, 310.3, "Trim")
box("Cover9", 36, 41, 38, 41.2, 302, 303, "Brick"); box("Cover12", 44, 50, 38, 41.2, 290, 291, "Brick")
# under every gap a walkway: who misses is back on the next roof in about 3 s
ledge("G1", 25, 33, 30, 8, 42, 25, 36, 41.6, 37, "z")
ledge("G2", 45, 62, 30, 44, 51, 58, 49, 45, 36)
ledge("G3", 40, 62, 26, 73, 82, 51, 58.4, 62, 31)
ledge("G4", 44, 62, 28, 114, 124, 57, 49, 45, 33)
ledge("G5", 37, 58, 32, 150, 158, 44, 53, 57, 38)
ledge("G6", 37, 58, 32, 240, 247, 44, 53, 57, 38)
ledge("G7", 104, 112, 34, 105, 130.5, 116, 125.5, 130.5, 40, "z")
ledge("G8", 113, 136, 32, 206, 213, 127, 118, 113, 38)
ledge("G9", 105, 112, 32, 278.5, 299.5, 292, 283, 278.5, 38, "z", True)
ledge("Plank", 68, 80, 32, 283.5, 300, 297, 287.4, 283.5, 38, "z", True)
ledge("G10", 36, 51, 27, 311, 321, 45.4, 40, 36, 30)
# boards at every edge you jump from or land on: worn wood shows the way, no text
for x0, x1, z0, z1, y in ((52, 58, 41.6, 44.5, 37), (52, 58, 50.5, 53, 36), (44, 50, 70.6, 73.5, 36), (51, 57, 123.5, 126, 33), (40, 46, 147.6, 150.5, 40), (40, 46, 157.5, 160, 38), (40, 46, 237.6, 240.5, 39), (40, 46, 246.5, 249, 38), (43, 49, 308.6, 311.5, 38), (43, 49, 320.5, 323, 30)):
    box("Lip", x0, x1, y, y + .12, z0, z1, "Plank", "Ground")
box("Lip", 22.4, 25.5, 40, 40.12, 16, 22, "Plank", "Ground"); box("Lip", 32.5, 35, 37, 37.12, 16, 22, "Plank", "Ground")

for x0, x1, z0, z1, y in ((101.4, 104.5, 108, 114, 42), (111.5, 114, 108, 114, 40), (120.5, 126.5, 212.5, 215, 38), (111.5, 114.4, 286, 292, 38), (102.4, 105.5, 286, 292, 38), (121, 126, 205, 206.5, 40)):
    box("Lip", x0, x1, y, y + .12, z0, z1, "Plank", "Ground")

# ===== SHELL 40 x 30, floor 30 = the fourth floor (10 each)
SX0, SX1, SZ0, SZ1, S = 28, 68, 321, 351, 30
for y in (10, 20): box("ShellSlab", SX0, SX1, y - 1, y, SZ0, SZ1, "ConcreteRaw", "Ground")
box("ShellFloor", SX0, SX1, S - 1, S, SZ0, SZ1, "ConcreteRaw", "Ground")
box("ShellTop", SX0, SX1, S + 10, S + 11, 334, SZ1, "ConcreteRaw", "Ground")
for x in (SX0, 47.2, SX1 - 1.6):
    for z in (SZ0 + .6, 334, SZ1 - 1.6):
        box("ShellPost", x, x + 1.6, 0, S - 1, z, z + 1.6, "ConcreteRaw")
        if not (x == 47.2 and z < 330): box("ShellPost", x, x + 1.6, S, S + 10, z, z + 1.6, "ConcreteRaw")
box("ShellWallW", SX0, SX0 + .8, S, S + 10, SZ0 + 2.2, SZ1 - 1.6, "BlockRaw")
box("ShellWallS", SX0 + 1.6, SX1 - 1.6, S, S + 10, SZ1 - .8, SZ1, "BlockRaw")
box("ShellWallE", SX1 - .8, SX1, S, S + 10, 329, SZ1 - 1.6, "BlockRaw")
box("ShellWallE", SX1 - .8, SX1, S + 7.4, S + 10, 323.8, 329, "BlockRaw")
box("ShellWallE", SX1 - .8, SX1, S, S + 10, 323.2, 323.8, "BlockRaw")
box("ShellBack", SX0, SX1, 0, S - 1, SZ1 - 1, SZ1, "BlockRaw")
for x in (SX0, 47.2, SX1 - 1.6):  # the frame of a fifth floor: you see it from the first roof on
    for z in (334, SZ1 - 1.6): box("ShellPost", x, x + 1.6, S + 11, S + 21, z, z + 1.6, "ConcreteRaw")
# stair house behind the door
box("StairFloor", 68, 80, S - 1, S, 322, 336, "ConcreteRaw", "Ground"); box("StairBody", 68, 80, 0, S - 1, 322, 336, "BlockRaw")
box("StairWall", 79.2, 80, S, S + 10, 322, 336, "BlockRaw"); box("StairWall", 68, 80, S, S + 10, 322, 322.8, "BlockRaw"); box("StairWall", 68, 80, S, S + 10, 335.2, 336, "BlockRaw"); box("StairTop", 68, 80, S + 10, S + 10.6, 322, 336, "ConcreteRaw", "Ground")
box("BlockPile", 34, 40, S, S + 3.2, 330, 332, "BlockRaw"); box("BlockPile", 60, 63, S, S + 6, 338, 341, "BlockRaw"); box("BagPile", 50, 54, S, S + 3.2, 341, 343, "Cloth")
box("Yard", 26, 82, -.4, 0, 311, 321, "Dirt", "Ground")
for x0, x1, h, z0, z1 in ((51, 60, 2, 312.5, 318.5), (52.5, 58.5, 3.2, 313.5, 317.5)): box("Sandbags", x0, x1, 0, h, z0, z1, "Cloth")
THINGS += [
    dict(name="BrokenEdge", kind="drop", attr=dict(Flag="edge", Fall=29, Gone=True, Seconds=1.2), b=[52, 59, S - .9, S, 318, 321], look="ConcreteRaw"),
    dict(name="SpyHutDoor", kind="door", attr=dict(Flag="spydoor", Angle=105, Seconds=.3, Sound="door_open"), b=[55.7, 56, 37, 44, 11, 15.4], look="PaintGreen", pivot=[55.85, 37, 11]),
    dict(name="CapOnBags", kind="show", attr=dict(Flag="capDown"), b=[56, 57.2, 3.2, 3.7, 315, 316.2], look="CapRed"),
    dict(name="StairDoor", kind="door", attr=dict(Flag="stairdoor", Angle=100, Seconds=.45, Sound="door_open"), b=[67.4, 67.7, S, S + 7.3, 323.9, 328.9], look="PaintGreen", pivot=[67.55, S, 323.9]),
]
THINGS += [
    dict(name="FlatDoor1", kind="door", attr=dict(Flag="doorshut1", Angle=150, Seconds=.45, Sound="prop_door", Thin=True), b=[66, 69.8, 28, 35.2, 253.98, 254.2], look="PaintGreen", pivot=[66, 28, 254.1], ajar=-150),
    dict(name="FlatDoor2", kind="door", attr=dict(Flag="doorshut2", Angle=150, Seconds=.45, Sound="prop_door", Thin=True), b=[74, 77.8, 28, 35.2, 253.98, 254.2], look="PaintGreen", pivot=[74, 28, 254.1], ajar=-150),
    dict(name="FlatDoor3", kind="door", attr=dict(Flag="doorshut3", Angle=150, Seconds=.45, Sound="prop_door", Thin=True), b=[84, 87.8, 28, 35.2, 253.98, 254.2], look="PaintGreen", pivot=[84, 28, 254.1], ajar=-150),
    dict(name="ShedFlap", kind="door", attr=dict(Flag="shedflap", Tip=90, Seconds=.4, Sound="sheet_clang"), b=[121.4, 128.6, 46, 46.25, 240, 248], look="RoofTin", pivot=[125, 46.1, 240.1]),
    dict(name="ShedPost", kind="hide", attr=dict(Flag="shedflap", Thin=True), b=[127.6, 128, 38, 46, 247.2, 247.6], look="Wood"),
]
# nobody leaves
for z0, z1 in ((6, 321),):
    wall(26.4, 26.8, 44, z1); wall(70, 70.4, z0, 253); wall(70, 70.4, 253, 264, 38.2); wall(70, 70.4, 264, 279); wall(70, 70.4, 300, z1)
wall(26, 33, 40, 40.4); wall(28, 34, 320.6, 321, 40, 60)
wall(79, 79.3, 322, 336, 30)

# ===== the city beside the roofs: lower than the way, some behind it higher
rnd = random.Random(23)
looks = ["LimeWhite", "LimeBlue", "LimePink", "Brick", "LimeWhite"]
def row(tag, x, side, za, zb, lo, hi):
    z, i = za, 0
    while z < zb:
        d, w, t = rnd.randint(22, 34), rnd.randint(24, 32), rnd.randint(lo, hi)
        a, b = (x - w, x) if side < 0 else (x, x + w)
        house(f"{tag}{i}", a, b, z, z + d, t, looks[(i * 2 + rnd.randint(0, 1)) % 5], ["RoofTar", "RoofClay", "RoofTin"][i % 3]); rim(f"{tag}{i}", a, b, z, z + d, t)
        z += d + rnd.choice((0, 0, 5)); i += 1
row("CityW", 14, -1, 56, 360, 22, 33); row("CityE", 84, 1, 12, 312, 22, 33); row("CityE2", 90, 1, 338, 380, 24, 40)
row("CityWW", -28, -1, 50, 360, 34, 50); row("CityEE", 124, 1, 0, 360, 34, 50)
row("CityFW", -138, -1, -230, 60, 24, 42); row("CityFE", 172, 1, -230, -10, 24, 42)
gone = [q["name"].removesuffix("Roof").removesuffix("Rim") for q in B if q["name"].startswith("CityE") and (q["x1"] > 80 and q["x0"] < 114 and q["z1"] > 101 and q["z0"] < 303 or q["x0"] < 141 and q["x1"] > 110 and q["z1"] > 101 and q["z0"] < 303)]
B[:] = [q for q in B if q["name"].removesuffix("Roof").removesuffix("Rim") not in gone]
sure = rnd.getstate(); rnd.seed(7); row("CityEN", 150, 1, 90, 318, 32, 46); rnd.setstate(sure)  # the row behind the loop. The dice of the others stay as they were
wall(82, 82.4, 102, 253); wall(82, 82.4, 253, 264, 38.2); wall(82, 82.4, 264, 278); wall(105, 105.4, 132, 277); wall(110.4, 110.8, 132, 277); wall(140, 140.4, 102, 303); wall(82, 140, 101.6, 102); wall(70, 140, 302.6, 303)
wall(84, 104, 229, 229.4, 37); wall(62, 62.4, 247, 264, 38)
for i, x in enumerate(range(-130, 130, 32)):
    if x + 30 < -26 or x > -2:
        h = rnd.randint(28, 40); house(f"CityN{i}", x, x + 30, -262, -236, h, looks[i % 5], "RoofClay"); rim(f"CityN{i}", x, x + 30, -262, -236, h)
    h = rnd.randint(28, 44); house(f"CityS{i}", x, x + 30, 384, 410, h, looks[(i + 2) % 5])

# ===== marks: the player
START = [-18.5, 40, 25.4]
mark("CASE", *START, -12, 6); mark("Nest", 0, 40, 2.4, -15, -182); mark("BELL", 0, 40, 2.4, -15, -182); mark("RUN", 14, 40, 14, 55, 14)
mark("CABLE", 43, 39, 229.2, 43, 240); mark("SHELL", 46, 30, 325, 55.5, 321); mark("END", 55.5, 30, 327, 55.5, 320)
G = [("R1", 36, 37, 19, 56, 28), ("R2", 55, 36, 55, 47, 72), ("R3", 47, 32, 86, 54, 112), ("R4", 54, 33, 127, 43, 130), ("R5", 43, 38, 161.5, 55, 164), ("R6", 43, 39, 228.5, 43, 240), ("R7", 43, 38, 250.5, 43, 258), ("R8", 94, 28, 225, 94, 200), ("R9", 116, 40, 111, 124, 126), ("R10", 124, 38, 218.5, 125, 240), ("R11", 100.5, 38, 289, 82, 289), ("R12", 64.6, 38, 289, 50, 305)]
for i, (n, x, y, z, lx, lz) in enumerate(G, 1): mark(f"Back{i}", x, y, z, lx, lz, Roof=n)
mark("CableTop", 55, 46, 182.6, 43, 228, To="CableEnd"); mark("CableEnd", 43, 39, 229, 43, 240)
mark("Hold", 55.5, 30, 323.2, 55.5, 310); mark("Pulled", 55.5, 30, 327, 50, 333)
# the men
mark("M3_1", -117, 50, -108.4, 0, 2, Area="FAR1", Seat=1.5, Name="BANK"); mark("M3_2", -15.4, 56, -182.6, 0, 2, Area="FAR2", Name="HOTEL"); mark("M3_2_Sit", -16.6, 56, -183.6, 0, 2, Area="FAR2", Seat=1.5)
mark("M3_3", 132, 54, -150.4, 0, 2, Area="FAR3", Name="THEATER"); mark("M3_3b", 164, 54, -150.4, 0, 2, Area="FAR3")
mark("M3_4", 47.6, 37, 36, 56, 26); mark("M3_5", 59, 37, 37, 50, 37)
mark("M3_6", 59, 37.75, 109, 54, 90, Flag="bellMiss"); mark("M3_7", 51.8, 39, 236, 43, 226, Flag="bellMiss")
for n, pts in {"M3_4": [(51, 37, 33.6), (47.6, 37, 39)], "M3_5": [(42, 37, 42.4), (59.4, 37, 33.6)], "M3_6": [(58.5, 37.1, 107)], "M3_7": [(55, 39, 235.4)]}.items():
    for i, q in enumerate(pts, 1): mark(f"{n}_Cover{i}", *q, 52, q[2] - 10)
# SPY
SPY = (-19.6, 0, -118)
mark("SPY", *SPY, 10, -118, Cap="print"); mark("SpyTurns", *SPY, 0, 2); mark("SpyIn", -26, 0, -119, -26, -130)
mark("SpyBorn", 59, 37, 13.2, 50, 13.2); mark("SpyOut", 53.4, 37, 13.4, 40, 14)
run = [(53, 37, 14.6, {}), (54, 37, 27.8, dict(By="vault", High=3.2)), (54, 37, 34.2, {}), (55, 37, 42.8, dict(By="jump")),
       (55, 36, 54.6, dict(Stumble=True)), (47, 36, 62, {}), (47, 36, 71.8, dict(By="jump")), (47, 31.75, 85, {}), (54, 36, 102, dict(Wait=True, Call=True, Stop=4, Hold="phone")), (54, 38.7, 112.8, dict(By="jump")),
       (54, 33, 127.6, {}), (43, 33, 128, {}), (43, 40, 148.8, dict(By="jump")), (43, 38, 161.6, {}), (55, 38, 161.8, {}), (55, 46, 183.4, dict(By="slide", Wait=True)),
       (43, 39, 229, {}), (43, 39, 238.8, dict(By="jump")), (43, 38, 250.6, {}), (43, 38, 258, {}), (63, 28, 258, dict(Sets="doorshut1")), (73, 28, 258, dict(Sets="doorshut2")), (83, 28, 258, dict(Sets="doorshut3")), (94, 28, 257, {}),
       (94, 28, 233, dict(By="vault", High=2)), (94, 28, 225.6, {}), (93, 42, 183, {}), (93.4, 42, 124, {}), (93.4, 42, 111, {}), (102.8, 42, 111, dict(By="jump")),
       (114.8, 40, 111, {}), (123.5, 40, 117, {}), (123.5, 40, 124.2, dict(By="vault", High=2.4)), (123.5, 40, 130.8, {}), (123.5, 40, 136.2, dict(By="vault", High=2.4)), (123.5, 40, 142.8, {}), (123.5, 40, 171.4, dict(By="jump")), (123.5, 43, 178.6, {}), (123.5, 43, 204, dict(By="jump")),
       (123.5, 38, 216, {}), (125, 38, 234, dict(Wait=True)), (125, 38, 251, dict(Sets="shedflap")), (124.6, 38, 278, {}), (122.6, 38, 289, {}), (113.2, 38, 289, dict(By="jump")),
       (101.6, 38, 289, {}), (81.4, 38, 289, dict(By="balance")), (66.8, 38, 289, {}), (55.5, 38, 293, {}), (55.5, 38, 309.8, dict(By="jump")), (55.5, 30, 319.5, {})]
for i, (x, y, z, a) in enumerate(run, 1):
    n = run[i] if i < len(run) else (55.5, 30, 330)
    mark(f"Run{i}", x, y, z, n[0], n[2], **a)
mark("SpyHang", 55.5, 24.4, 320.2, 55.5, 330, Hand=30); mark("SpyUp", 55.5, 30, 324.4, 55.5, 330); mark("SpySit", 48, 30, 332.8, 55.5, 327); mark("SpyDoor", 64.5, 30, 326.4, 74, 326.4); mark("SpyGone", 76, 30, 332, 76, 340)
mark("UZI", 75.5, 30, 326.4, 60, 326.4); mark("UziIn", 64.8, 30, 326.4, 55.5, 322.6); mark("CapFalls", 57, 3.4, 315.5, 57, 300)
# the square: 13 people and ELENA. Every place has its name of the script AND a name for Crowd (Sq...) with the attribute Who
def person(who, sq, x, y, z, lx, lz, **a):
    mark(who, x, y, z, lx, lz, **a); mark(sq, x, y, z, lx, lz, Who=who, **a)
person("CAP_PHONE", "SqPhone1", 42, .8, -121.6, 30, -110, Body="CIV_M1", Cap="red"); person("CAP_WAIT", "SqPhone2", 44, 0, -111, 56, -100, Body="CIV_M2", Cap="red")
person("STALL", "SqStand1", -29, 0, -72, -29, -60, Body="CIV_M1"); person("PIGEONS", "SqStand2", -4, 0, -76.6, -4, -86, Body="CIV_M2"); person("BUYER", "SqStand3", 32, 0, -92.6, 32, -98, Body="CIV_F1"); person("SWEEPER", "SqStand4", -23.6, 0, -117.4, -26, -120, Body="CIV_F2")
person("STOP", "SqSit1", -63.1, 0, -74, -50, -74, Body="CIV_M3", Seat=1.5); person("BENCH", "SqSit2", -18.4, 0, -47.1, -18.4, -60, Body="CIV_F3", Seat=1.5); person("BENCH2", "SqSit3", -15.6, 0, -47.1, -15.6, -60, Body="CIV_F4", Seat=1.5); person("TABLE", "SqSit4", -59.1, 0, -105, -66, -105, Body="CIV_M4", Seat=1.6)
def walk(who, n, pts, **a):
    for i, (x, z) in enumerate(pts):
        q = pts[(i + 1) % len(pts)]; mark(f"SqWalk{n}{i + 1}", x, 0, z, q[0], q[1], Who=who, **a)
        if who != "WALKER" or i == 0: mark(who + ("" if i == 0 else str(i + 1)), x, 0, z, q[0], q[1], **a)
walk("CAP_LIST", "A", [(25, -54), (25.4, -61)], Body="CIV_M3", Cap="red"); walk("CAP_BOX", "B", [(-22.4, -71), (-15.4, -73.4)], Body="CIV_M4", Cap="red")
walk("WALKER", "C", [(-40, -52), (6, -50), (44, -56), (50, -88), (10, -110), (-44, -112), (-57, -84)], Body="CIV_F1")
for i, (x, z, lx, lz) in enumerate([(-65, -60, -80, -60), (-65, -119, -80, -119), (11, -119, 12, -140), (53, -90, 70, -90), (-30, -31, -30, -15)], 1): mark(f"SqExit{i}", x, 0, z, lx, lz)
for i, (x, z) in enumerate([(-30, -77.4), (-4, -94), (32, -100.4)], 1): mark(f"SqHide{i}", x, 0, z, 0, -30)
mark("ELENA", -32.6, 0, -65, -33, -72, Scarf="green"); mark("BellHands", 21, 50, -129.2, 21, -120, Rope=True); mark("MarcoFrame", -33.3, 0, -66.4, -33.3, -72)
# cameras
NEST = [0, 44.5, 2.4]
cam("CamPhoto", [-19.4, 5, -117.6], [2, 46, 2.4]); cam("CamBell", [0, 44.5, 2.4], [21, 54, -127.6], 8); cam("CamHold", [55.5, 31.8, 321.5], [55.5, 27, 319])
cam("CamDoor", [55.5, 31.8, 321.5], [66, 33.5, 326.4]); cam("CamYard", [55.5, 34.4, 321.6], [56, 0, 315.5]); cam("CamStall", NEST, [-33.3, 3.5, -68], 8); cam("CamSpy", NEST, [-19.6, 3, -118], 8)
# ===== areas
area("LAUNDRY", -25, 25, 40, 50, 0, 40); area("SQUARE", -66, 54, 0, 12, -120, -30);
area("RUN", 26, 70, 26, 60, 8, 316); area("RUN", 70, 140, 26, 60, 102, 304); area("SHELL", 28, 68, 30, 40, 321, 351); area("YARD", 26, 82, 0, 9, 311, 321); area("DOOR", 60, 68, 30, 38, 322, 331)
for n, x0, x1, y, z0, z1 in (("R1", 33, 65, 37, 8, 44), ("R2", 40, 68, 36, 51, 73), ("R3", 32, 62, 31, 82, 114), ("R4", 36, 66, 33, 124, 150), ("R5", 30, 62, 38, 158, 186), ("R6", 28, 58, 39, 224, 240), ("R7", 30, 62, 38, 247, 264), ("R7", 62, 104, 28, 229, 264), ("R8", 84, 104, 28, 187, 229), ("R8", 84, 104, 42, 104, 187), ("R9", 112, 138, 40, 104, 206), ("R10", 112, 138, 38, 213, 298), ("R11", 80, 105, 38, 278, 300), ("R12", 34, 68, 38, 283, 311)):
    area(n, x0, x1, y, y + 16, z0, z1)
area("FALL", 25, 82, 1, 23, 4, 321); area("FALL", 82, 146, 1, 23, 98, 312); area("FALL", -120, 25, 1, 23, 40, 60)
# ===== uses
use("case", -12.5, 43.9, 1.2, Verb="OPEN", Label="THE CASE", Hold=.8, Reach=7); use("glass", -11.6, 44, 1.2, Verb="TAKE", Label="BINOCULARS", Reach=7); use("rifle", -13.2, 44, 1.2, Verb="TAKE", Label="RIFLE", Reach=7); use("posts", -7.1, 42.7, 4.4, Verb="READ", Label="THE LIST", Paper="M3_POSTS"); use("cable", 55, 50.6, 183.6, Verb="CLIP ON", Label="THE STRAP", Reach=7)
use("grab", 55.5, 30.4, 321.6, Verb="GRAB", Reach=8); use("pull", 55.5, 30.8, 321.6, Verb="PULL", Hold=1.2, Reach=9)
use("uzi", 63.5, 30.5, 326.8, Verb="TAKE", Label="UZI"); use("book", 53.4, 30.4, 323.6, Verb="READ", Label="HIS NOTEBOOK", Paper="M3_BOOK"); use("phone", 55.5, 32.6, 329, Verb="ANSWER", Reach=12)

# ===================================================================== checks
GRAV, VJ, RUNV = 196.2, math.sqrt(2 * 196.2 * 4.5), 20
JUMPS = [("G1 LAUNDRY > R1", 8, 40, 37), ("G2 R1 > R2", 7, 37, 36), ("G3 R2 > R3 tin", 9, 36, 31), ("G4 R3 > R4", 10, 39, 33), ("G5 R4 > R5", 8, 40, 38), ("G6 R6 > R7", 7, 39, 38), ("G7 R8 > R9", 8, 42, 40), ("G8 R9 > R10", 7, 40, 38), ("G9 R10 > R11", 7, 38, 38), ("G10 R12 > SHELL", 10, 38, 30)]
def ray(a, b, skip=()):
    hits = []
    for q in B:
        if q["name"] in skip or q["look"] in ("Sheet", "Rope", "Paper", "CapRed"): continue
        t0, t1 = 0, 1
        for i, (l, h) in enumerate(((q["x0"], q["x1"]), (q["y0"], q["y1"]), (q["z0"], q["z1"]))):
            d = b[i] - a[i]
            if abs(d) < 1e-9:
                if a[i] <= l or a[i] >= h: t0, t1 = 1, 0
                continue
            u, v = (l - a[i]) / d, (h - a[i]) / d
            t0, t1 = max(t0, min(u, v)), min(t1, max(u, v))
        if t0 < t1 - 1e-6 and t1 < .9999 or (t0 < t1 - 1e-6 and t0 < .995): hits.append((round(t0, 3), q["name"]))
    return min(hits) if hits else None
def main():
    out = dict(blocks=B, stairs=STAIRS, flights=FLIGHTS, ledges=LEDGES, wedges=WEDGES, bars=BARS, walls=WALLS, things=THINGS, marks=MARKS, areas=AREAS, uses=USES, start=dict(at=START, look=[-5, 4]), jumps=[dict(name=n, gap=g, y0=a, y1=b) for n, g, a, b in JUMPS])
    json.dump(out, open(os.path.join(HERE, "layout.json"), "w"), indent=0, separators=(",", ":"))
    way = [m["at"] for m in MARKS if re.fullmatch(r"Run\d+", m["name"])]; at = [0]
    for a, b in zip(way, way[1:]): at.append(at[-1] + math.dist(a, b))
    print("way of the spy: %d marks, %d studs, cable at %d" % (len(way), at[-1], at[15]))
    print(len(B), "boxes", len(MARKS), "marks", len({a['name'] for a in AREAS}), "areas", len(USES), "uses")
    for n, g, a, b in JUMPS:
        t = (VJ + math.sqrt(VJ * VJ + 2 * GRAV * (a - b))) / GRAV
        print(f"{n:18} gap {g:4} drop {a - b}  reach {RUNV * t:5.1f}  margin {RUNV * t - g:4.1f}")
    bad = 0
    for m in MARKS:
        n = m["name"]
        if n[:2] == "Sq" and not n.startswith(("SqExit", "SqHide")) or n in ("ELENA", "SPY", "SpyIn", "BellHands", "M3_1", "M3_2", "M3_2_Sit", "M3_3", "M3_3b", "MarcoFrame"):
            x, y, z = m["at"]
            for ex in (0, -8, 8):
                for dy in (1.2 if y > 30 else 2.6, 4.5):
                    h = ray([ex, 44.5, 2.4], [x, y + dy, z])
                    if h: bad += 1; print("BLOCKED", n, "from x", ex, "at", dy, h)
    n = seen = 0; hid = []
    for x in range(-64, 54, 4):
        for z in range(-118, -30, 4):
            n += 1; h = ray([0, 44.5, 2.4], [x, .2, z]); seen += h is None
            if h: hid.append((h[1], x, z))
    print("square seen from the nest: %d of %d," % (seen, n), "hidden by", sorted({q[0] for q in hid}), "| blocked marks:", bad)
    for n in ("M3_1", "M3_2", "M3_3", "M3_3b"):
        p = next(m for m in MARKS if m["name"] == n)["at"]; c = [p[0], p[1] + 3, p[2]]; e = NEST
        d = math.dist(c, e); far = [e[i] + (c[i] - e[i]) * 3 for i in range(3)]
        print(n, "distance %.0f" % d, "angle up %.1f" % math.degrees(math.asin((c[1] - e[1]) / d)), "behind him:", ray([e[i] + (c[i] - e[i]) * 1.02 for i in range(3)], far) or "sky")
    top()
def top():
    from PIL import Image, ImageDraw
    k, ox, oz = 1.5, 145, 235; W, Hh = 710, 440  # picture: right = +z, up = +x
    im = Image.new("RGB", (int(660 * k), int(312 * k)), (92, 94, 98)); d = ImageDraw.Draw(im)
    P = lambda x, z: ((z + oz) * k, (172 - x) * k)
    def r(x0, x1, z0, z1, **o): a, b = P(x1, z0), P(x0, z1); d.rectangle([a[0], a[1], b[0], b[1]], **o)
    for q in sorted(B, key=lambda q: q["y1"]):
        if q["name"] in ("Street",): continue
        v = int(105 + min(q["y1"], 60) * 2.2); c = {"Yellow": (236, 196, 60), "ClothRed": (190, 60, 50), "CapRed": (190, 60, 50), "Plank": (150, 110, 70)}.get(q["look"], (v, v, v + 6 if v < 249 else 255))
        r(q["x0"], q["x1"], q["z0"], q["z1"], fill=c)
    for w in WEDGES[:2]: r(w["x0"], w["x1"], w["z0"], w["z1"], fill=(150, 170, 178))
    for a in AREAS:
        if a["name"] != "FALL": b = a["b"]; r(b[0], b[1], b[4], b[5], outline=(60, 120, 90)); d.text((P(b[1], b[4])[0] + 3, P(b[1], b[4])[1] + 1), a["name"], fill=(10, 60, 40))
    pts = [P(m["at"][0], m["at"][2]) for m in MARKS if m["name"].startswith("Run")]; d.line(pts, fill=(210, 40, 40), width=2)
    for m in MARKS:
        if m["attr"].get("Camera"): continue
        x, y = P(m["at"][0], m["at"][2]); n = m["name"]; c = (210, 40, 40) if n.startswith(("Run", "Spy", "SPY")) else (20, 60, 200) if n[0] in "SCNBHP" and not n.startswith("Sq") else (150, 30, 150)
        d.ellipse([x - 2, y - 2, x + 2, y + 2], fill=c)
    im.save(os.path.join(HERE, "topview.png"), optimize=True)
main()
