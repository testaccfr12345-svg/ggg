#!/usr/bin/env python3
"""layout.py: the plan of Vargo's mansion (Map_M6) in numbers. Writes build/data/m6_layout.json, which build/56_map_m6.lua turns into the map.
Studs, y up. The player walks from the hill (z +) to the house (z -): north = -z, west = -x. Garden and ground floor y 0, upper floor y 12, cellar y -12, roof y 25, hill y 30.
Run it, then walk.py (the walking test) and plan.py (the drawing)."""
import json, math
from pathlib import Path

HERE = Path(__file__).parent
OUT = HERE.parents[1] / "build/data/m6_layout.json"
L = {k: [] for k in ("boxes", "wedges", "steps", "props", "walls", "marks", "areas", "uses", "moving", "lamps", "paths")}
UP, HILL, DEEP, DITCH, ROOF = 12, 30, -12, -6.5, 25
TOP = 24  # ceiling of the upper floor. The front of models/m6 is made of bays 10 wide and 12 high: their middles stand at x -56 -46 .. 4 14


# ===== helpers
def box(name, x0, x1, y0, y1, z0, z1, look, **o):
    assert x1 > x0 and y1 > y0 and z1 > z0, (name, x0, x1, y0, y1, z0, z1)
    L["boxes"].append(dict(n=name, b=[round(v, 3) for v in (x0, x1, y0, y1, z0, z1)], look=look, **o))


def slab(name, x0, x1, z0, z1, y0, y1, look, holes=(), **o):
    """a floor with rectangular holes (x0, x1, z0, z1)"""
    xs = sorted({x0, x1, *[min(max(h[i], x0), x1) for h in holes for i in (0, 1)]})
    for a, b in zip(xs, xs[1:]):
        cut = sorted((max(h[2], z0), min(h[3], z1)) for h in holes if h[0] <= a and h[1] >= b)
        z = z0
        for c, d in cut + [(z1, z1)]:
            if c - z > .01:
                box(name, a, b, y0, y1, z, c, look, **o)
            z = max(z, d)


def wall(name, axis, at, a0, a1, y0, y1, look, holes=(), thick=1, **o):
    """axis 'x': runs along x, at = its z0. axis 'z': runs along z, at = its x0. holes = (a0, a1, y0, y1)"""
    cuts = sorted({a0, a1, *[min(max(h[i], a0), a1) for h in holes for i in (0, 1)]})
    for a, b in zip(cuts, cuts[1:]):
        y = y0
        for c, d in sorted((h[2], h[3]) for h in holes if h[0] <= a and h[1] >= b) + [(y1, y1)]:
            if c - y > .01:
                if axis == "x":
                    box(name, a, b, y, c, at, at + thick, look, f="Buildings", **o)
                else:
                    box(name, at, at + thick, y, c, a, b, look, f="Buildings", **o)
            y = max(y, d)


def stairs(name, axis, a_low, a_high, c0, c1, y0, y1, look, noise=None, show=True):
    """a flight along axis from a_low (foot) to a_high: invisible ramp + steps to look at. c0 c1 = its sides"""
    up = 1 if a_high > a_low else -1
    lo, hi = min(a_low, a_high), max(a_low, a_high)
    b = [lo, hi, y0, y1, c0, c1] if axis == "x" else [c0, c1, y0, y1, lo, hi]
    L["wedges"].append(dict(n=name, b=b, up=("+" if up > 0 else "-") + axis, look=look, hidden=show, noise=noise))
    if show:
        n = max(2, round((y1 - y0) / .7))
        L["steps"].append(dict(n=name, b=b, up=("+" if up > 0 else "-") + axis, count=n, look=look))


def slope(name, x0, x1, y0, y1, z0, z1, up, look):
    L["wedges"].append(dict(n=name, b=[x0, x1, y0, y1, z0, z1], up=up, look=look, hidden=False))


def prop(model, x, z, yaw, w, h, d, y=0, col="wood", solid=True, **o):
    """the exact place of a finished model (pivot = middle of the foot). Until it is there, or where nobody has made it, a plain body of its size stands there"""
    L["props"].append(dict(model=model, at=[x, y, z], yaw=yaw, size=[w, h, d], col=col, solid=solid, **o))


def keep(x0, x1, y0, y1, z0, z1, **o):
    """wall only the player feels"""
    L["walls"].append(dict(b=[x0, x1, y0, y1, z0, z1], **o))


def mark(name, x, y, z, lx, lz, **attr):
    L["marks"].append(dict(n=name, at=[x, y, z], look=[lx, lz], attr=attr))


def area(name, x0, x1, z0, z1, y0, y1, **attr):
    L["areas"].append(dict(n=name, b=[x0, x1, y0, y1, z0, z1], attr=attr))


def use(name, x, y, z, **attr):
    L["uses"].append(dict(n=name, at=[x, y, z], attr=attr))


def part(n, x, y, z, w, h, d, col, mat="Wood", **o):
    return dict(n=n, at=[x, y, z], size=[w, h, d], col=col, mat=mat, **o)


def moving(name, kind, flag, pivot, parts, model=None, **attr):
    L["moving"].append(dict(n=name, attr=dict(Kind=kind, Flag=flag, **attr), pivot=pivot, parts=parts, model=model))


def lamp(id, x, y, z, col, bright, rng, angle=0, aim=None, zone="house", kind="bulb", shadow=0, flicker="no", flag=None, lit=None, body=None):
    L["lamps"].append(dict(id=id, pos=[x, y, z], color=col, brightness=bright, range=rng, angle=angle, aim=aim or False, zone=zone, kind=kind, shadow=shadow, flicker=flicker, flag=flag, lit=lit, body=body))


WOOD, DARKWOOD, IRON, WHITE = [104, 78, 56], [66, 48, 38], [50, 53, 57], [196, 192, 180]

# ===== 1. THE HILL ===== (50 x 40, y 30) the van, pines, the low wall the rifle rests on
box("HillTop", -25, 25, -10, HILL, 150, 190, "earth")
box("HillCliff", -25, 25, -10, 21, 141, 150, "rock")
slope("HillBrow", -25, 25, 21, HILL, 141, 150, "+z", "grass")
box("HillBack", -110, 25, -10, HILL, 190, 215, "grass")
box("HillEast", 25, 110, -10, HILL, 150, 215, "grass")
slope("EastSlope", 25, 110, 0, HILL, 108, 150, "+z", "grass")
slope("MidSlope", 9, 25, 0, 21, 113, 141, "+z", "grass")
slope("WestSlope", -110, -34, 0, HILL, 108, 158, "+z", "grass")
box("WestTop", -110, -34, -10, HILL, 158, 190, "grass")
box("GroundBank", -110, 0, -10, 0, 108, 131, "grass")
box("GroundBankW", -110, -34, -10, 0, 131, 158, "grass")
box("GroundBankE", 8, 110, -10, 0, 108, 150, "grass")
for a, b in ((-25, -9), (9, 25)):  # the old field wall, open in the middle: there the rifle lies
    box("FieldWall", a, b, HILL, HILL + 2.6, 151, 152.6, "stone", f="Buildings")
box("RifleStone", -4.5, 4.5, HILL, HILL + 1.5, 151, 153, "stone", f="Buildings")
for x, z, s in ((-20, 157, 1.1), (-14, 163, .9), (-21.5, 170, 1.2), (-11, 184, 1), (3, 186, 1.15), (21, 184, .95), (21, 156, 1.05), (15.5, 155.5, .85)):
    prop("PineTree", x, z, x * 31 % 360, 1.6, 24 * s, 1.6, y=HILL, col="bark", scale=s, crown=True)
for x, z, s in ((-42, 162, 1.2), (-52, 150, 1), (-40, 140, .8), (-60, 170, 1.3), (-75, 140, 1), (34, 152, 1.1), (44, 146, 1), (38, 136, .9), (58, 160, 1.3), (70, 138, 1), (-90, 155, 1.2), (90, 150, 1.2), (30, 194, 1.2), (-6, 196, 1.3), (-28, 198, 1.1), (12, 198, 1)):
    y = HILL if z >= 158 or z >= 150 and x > 0 else max(0, (z - 108) / (50 if x < 0 else 42) * HILL) - .5
    prop("PineTree", x, z, x * 17 % 360, 1.6, 24 * s, 1.6, y=round(y, 2), col="bark", scale=s, crown=True, solid=False)
prop("RosaVan", 14.5, 170, 0, 6.4, 7.7, 17.6, y=HILL, col="van", seats=dict(SeatD=[-1.62, 3.35, -3.6], SeatP=[1.62, 3.35, -3.6]))
lamp("VanCab", 14.5, HILL + 5.6, 164.6, [255, 214, 165], 2.2, 9, zone="battery", kind="moon")  # the roof lamp of the van: she has to be seen
box("Track", 8, 110, HILL, HILL + .06, 158, 178, "mud", solid=False)  # how the van came
prop("It_RifleCase", 9.4, 175.4, 72, 4.4, .6, 1.8, y=HILL, col="case", solid=False)

# ===== 2. THE WAY DOWN: a cutting beside the hill, then the rain ditch under the road, then steps up to the back gate
box("CutTop", -33, -25, -10, HILL, 178, 190, "mud")
slope("CutA", -33, -25, 9.1, HILL, 140, 178, "+z", "mud")
box("CutAFoot", -34, -25, -10, 9.1, 131, 178, "mud")
for i in range(12):  # round logs laid across, one every 3.2 studs
    z = 142 + i * 3.2
    box("Log", -32.6, -25.4, 9.1 + (z - 140) * .55 - .25, 9.1 + (z - 140) * .55 + .22, z, z + .5, "log", solid=False)
box("CutWestWall", -34, -33, 9.1, 22, 131, 150, "rock")
stairs("CutB", "x", 0, -25, 132, 140, DITCH, 9.1, "stone")
box("CutSouth", -25, 9, 0, 9.5, 140, 141, "rock")
box("CutNorthW", -34, -12, 0, 13, 131, 132, "rock")
box("CutNorthE", -12, 0, 0, 4.5, 131, 132, "rock")
box("DitchFloor", 0, 8, -10, DITCH, 78, 140, "ditch")
box("DitchUnder", -25, 0, -10, DITCH, 132, 140, "rock")
box("DitchEnd", 8, 9, -10, 10, 131, 141, "rock")
box("DitchRimW", -1, 0, 0, 1.4, 108, 131, "stone")
box("DitchRimE", 8, 9, 0, 1.4, 108, 131, "stone")
box("DitchRimW", -1, 0, 0, 1.4, 67, 92, "stone")
box("DitchRimE", 8, 9, 0, 1.4, 67, 92, "stone")
for z0, z1 in ((67, 92), (92, 108), (108, 131)):  # stone lining, so nobody looks at earth
    box("DitchLining", -.4, .06, DITCH, 0 if z0 != 92 else 2, z0, z1, "stone", solid=False)
    box("DitchLining", 7.94, 8.4, DITCH, 0 if z0 != 92 else 2, z0, z1, "stone", solid=False)
stairs("DitchSteps", "z", 78, 67, 0, 8, DITCH, 0, "stone")
box("GateStep", -1, 9, -10, 0, 63, 67, "stone")
box("GroundS", -110, 0, -10, 0, 67, 92, "grass")
box("GroundS", 8, 110, -10, 0, 67, 92, "grass")
box("GroundS", -110, -1, -10, 0, 62, 67, "grass")
box("GroundS", 9, 110, -10, 0, 62, 67, "grass")
# the road of the men who walk home: out of the big gate, round the corner, over the ditch, away into the pines
box("RoadBody", -110, 0, -10, 3, 92, 108, "road")
box("RoadBody", 8, 110, -10, 3, 92, 108, "road")
box("RoadBridge", 0, 8, 2, 3, 92, 108, "road")
for z in (92, 107):
    box("RoadRim", -12, 20, 3, 4.6, z, z + 1, "stone", f="Buildings")
slope("RoadRise", 44, 60, 0, 3, 62, 92, "+z", "road")
box("RoadGate", 29, 60, 0, .08, 18, 36, "road")
box("RoadDrive", 44, 60, 0, .08, 36, 62, "road")
# ground round the house
box("GroundN", -110, 110, -10, 0, -100, -71, "grass")
box("GroundW", -110, -61, -10, 0, -71, 62, "grass")
box("GroundE", 73, 110, -10, 0, -71, 62, "grass")
box("GroundE", 29, 73, -10, 0, 1, 62, "grass")
box("GroundNE", 36, 73, -10, 0, -71, -66, "grass")
box("GroundNM", -25, 36, -10, 0, -71, -66, "grass")

# the land behind: ridges against the sky, nobody ever stands there
slope("FarN", -260, 260, 0, 62, -260, -100, "-z", "grass")
slope("FarW", -300, -110, 0, 54, -100, 108, "-x", "grass")
slope("FarE", 110, 300, 0, 44, -100, 108, "+x", "grass")
slope("FarSW", -300, -110, HILL, 70, 108, 215, "-x", "grass")
slope("FarSE", 110, 300, HILL, 60, 108, 215, "+x", "grass")
box("FarSWBed", -300, -110, 0, HILL, 158, 215, "grass")
box("FarSEBed", 110, 300, 0, HILL, 150, 215, "grass")
slope("FarS", -300, 300, HILL, 72, 215, 330, "+z", "grass")

# ===== 3. THE GARDEN (90 x 60): somebody was paid until the middle of a hedge. West and north it is clipped (3.2, low cover), from the ladder on it grows wild (7, tall cover)
box("Garden", -61, 29, -1, 0, 1, 63, "lawn")
for x0, x1, z0, z1 in ((-3, 11, 1, 61), (-55, 11, 3, 9), (-60, -55, 3, 60), (-55, 11, 51, 56), (-5, 27, 39, 45), (-50, -3, 27, 33)):
    box("Gravel", x0, x1, 0, .07, z0, z1, "gravel", solid=False)
wall("GardenS", "x", 61, -63, 30, 0, 10, "lime", [(-1, 9, 0, 10)], thick=2)
wall("GardenW", "z", -63, 1, 61, 0, 10, "lime", thick=2)
wall("GardenE", "z", 28, 1, 61, 0, 10, "lime", [(20, 34, 0, 10)], thick=2)
for z in (19, 34):
    box("GatePillar", 27.5, 29.5, 0, 10.5, z - .5, z + 1.5, "stone", f="Buildings")
for x in (-2.45, 10.45):
    box("GatePillar", x - 1.45, x + 1.45, 0, 12.5, 60.5, 63.4, "stone", f="Buildings")
prop("GateMain", 29, 27.5, 90, 13, 8.5, .4, col="iron")


def hedge(x0, x1, z0, z1, wild):
    h = 7 if wild else 3.2
    if not wild:
        z0, z1 = z0 + .2, z1 - .2
    box("HedgeWild" if wild else "HedgeCut", x0, x1, 0, h, z0, z1, "hedge", f="Buildings")


hedge(-55, -5.5, 47, 50, True)
hedge(13.5, 23, 47, 50, True)
hedge(-55, -42, 35, 38, True)
hedge(-41, -5.5, 35, 38, False)  # here he stopped: the ladder stands at x -41.5
hedge(13.5, 23, 35, 38, False)
hedge(-49, -24, 22, 25, True)
hedge(-18, -5.5, 22, 25, False)
hedge(13.5, 23, 22, 25, True)
hedge(-38, -26, 11, 14, False)
hedge(-20, -5.5, 11, 14, False)
hedge(13.5, 23, 11, 14, False)
prop("HedgeLadder", -41.5, 33.6, 0, 2, 7, 2.6, col="wood", solid=False)
prop("ClippingsHeap", -36, 32.4, 20, 5, 1.6, 2.6, col="hedge")
prop("WaterBasin", 4, 30, 0, 8, 2.2, 8, col="stone", round=True)  # rain runs over its edge
prop("CoveredCar", 20.5, 29.5, 90, 6, 4.1, 14.6, col="cloth")
prop("Sq_Bench", -22, 15.6, 0, 5.8, 3.2, 2.3, col="wood")
prop("GardenShed", -57.4, 55.5, 90, 6, 7.6, 6.4, col="wood")
box("Porch", -4, 12, 0, .06, 1, 8, "stone", solid=False)
prop("VillaPortal", 4, 1, 0, 13, 14.5, 1.6, col="stone", ghost=True)
box("KitchenRoof", -50.5, -41.5, 8.6, 9.2, 1, 4, "tiles", f="Buildings")
prop("CrateStack", -55.6, 2.6, 0, 3.7, 3.6, 2.9, col="wood")
prop("TrashCan", -39.4, 2.4, 0, 2.2, 3.2, 1.9, col="iron")

# ===== 4. THE HOUSE =====
E = "lime"
WIN = 8  # tall windows are holes 4 x 8, 1 over the floor
upwin = lambda c: (c - 2, c + 2, UP + 1.5, UP + 9.5)
lowdoor = lambda c: (c - 4, c + 4, 0, 10)  # tall glass doors, shut for good
# floors
slab("FloorGround", -61, 73, -71, 1, -1, 0, "stonefloor", [(-60, -26, -24, 0), (-55, -38, -31, -25), (-25, 25, -40, 0), (-37, -26, -46, -25)])
box("KitchenFloor", -60, -26, -1, 0, -24, 0, "claytile")
slab("HallFloor", -25, 25, -40, 0, -1, 0, "check", [(-12, 6, -40, -34)])
box("BootFloor", -37, -26, -1, 0, -46, -25, "claytile")
SERVICE = (-55, -38, -46, -41)
slab("FloorUp", -60.5, -25, -70.5, .5, UP - 1, UP, "boards", [SERVICE])
box("FloorUp", -25, 36, UP - 1, UP, -65.5, -41, "boards")
box("FloorUp", 36, 72.5, UP - 1, UP, -65.5, -34.5, "boards")
slab("RoofSlab", -60.5, -26, -70.5, .5, TOP, ROOF, "roof")
box("RoofHall", -26, 25.5, TOP, ROOF, -41, .5, "roof")
box("RoofNorth", -26, 36, TOP, ROOF, -65.5, -41, "roof")
box("RoofEast", 36, 72.5, TOP, ROOF, -65.5, -34.5, "roof")
for n, x0, x1, z0, z1 in (("S", -61, 26, -.2, 1), ("W", -61, -59.8, -71, 0), ("N", -60, -25, -71, -69.8), ("N2", -25, 73, -66, -64.8), ("E", 71.8, 73, -65, -34), ("S2", 26, 73, -35.2, -34), ("E2", 24.8, 26, -34, 0)):
    box("Parapet" + n, x0, x1, ROOF, ROOF + 3.2, z0, z1, E, f="Buildings")
# outer walls
wall("South", "x", 0, -61, 26, 0, ROOF, E, [(-48.25, -43.75, 0, 7.5), (-58, -54, 3, 8), (-38, -34, 3, 8), lowdoor(4), lowdoor(14), upwin(-6), upwin(4), upwin(14), upwin(-46), upwin(-56)])
wall("West", "z", -61, -71, 0, 0, ROOF, E, [upwin(-10), upwin(-30), upwin(-52.5), upwin(-64.5), (-16, -12, 3, 8)])
wall("North", "x", -71, -60, -25, 0, ROOF, E, [upwin(-32), upwin(-50)])
wall("NorthLong", "x", -66, -25, 73, 0, ROOF, E, [upwin(x) for x in (-20, -10, 0, 10, 20, 30)] + [(66, 70.5, UP, UP + 7.5)])
wall("HallEast", "z", 25, -40, 0, 0, ROOF, E, [lowdoor(-5), lowdoor(-15), upwin(-5), upwin(-15), upwin(-25)])
wall("LongEastOut", "x", -41, 25, 36, 0, ROOF, E, [upwin(30.5)])
wall("EastWing", "z", 72, -66, -34, 0, ROOF, E, [upwin(-58), upwin(-43)])
wall("EastSouth", "x", -35, 36, 73, 0, ROOF, E, [(50, 58, UP, UP + 10), upwin(44), upwin(64)])
wall("EastWestLow", "z", 35, -41, -34, 0, ROOF, E)
wall("PatioWall", "x", 0, 26, 73, 0, 10, E)
wall("PatioEast", "z", 72, -34, 1, 0, 10, E)
# walls inside: ground floor
wall("KitchenN", "x", -25, -60, -26, 0, 11, "lime", [(-59.5, -55, 0, 7.5)])
wall("DownN", "x", -32, -60, -38, DEEP, 11, "peeled")
wall("DownS", "x", -25, -55, -38, DEEP, -1, "peeled")
wall("BootW", "z", -38, -47, -25, 0, 11, "peeled", [(-46, -41, 0, 8)])
wall("ServiceS", "x", -41, -60, -38, 0, TOP, "peeled")
wall("ServiceN", "x", -47, -60, -38, 0, TOP, "peeled", [(-59.8, -55.3, UP, UP + 7.5)])
wall("BootN", "x", -47, -38, -26, 0, 11, "peeled")
wall("HallWest", "z", -26, -71, 0, 0, ROOF, E, [(-10, -5.5, 0, 7.5), (-37.5, -33, 0, 7.5), (-23.5, -14.5, UP, UP + 9.5), (-37, -29, UP, UP + 9), (-57, -49, UP, UP + 10)])
wall("HallNorth", "x", -41, -25, 25, DEEP, ROOF, E)
# upper floor
wall("CorridorW", "z", -39, -70, 0, UP, TOP, "wallpaper", [(-12, -7.5, UP, UP + 7.5), (-32, -27.5, UP, UP + 7.5), (-55, -50.5, UP, UP + 7.5), (-67, -62.5, UP, UP + 7.5)])
wall("Room12", "x", -20, -60, -39, UP, TOP, "wallpaper", [(-50, -45.5, UP, UP + 7.5)])
wall("Room34", "x", -59, -60, -39, UP, TOP, "wallpaper", [(-50, -45.5, UP, UP + 7.5)])
wall("LongEast", "z", 35, -65, -41, UP, TOP, "wallpaper", [(-57, -49, UP, UP + 10)])
box("CorridorArchW", -38, -35, UP, TOP, -26.2, -24.8, "wallpaper", f="Buildings")
box("CorridorArchE", -29, -26, UP, TOP, -26.2, -24.8, "wallpaper", f="Buildings")
box("CorridorArchO", -35, -29, UP + 9.5, TOP, -26.2, -24.8, "wallpaper", f="Buildings")
box("CorridorArchW", -38, -35, UP, TOP, -47, -45.6, "wallpaper", f="Buildings")
box("CorridorArchE", -29, -26, UP, TOP, -47, -45.6, "wallpaper", f="Buildings")
box("CorridorArchO", -35, -29, UP + 9.5, TOP, -47, -45.6, "wallpaper", f="Buildings")
box("Carpet", -34.6, -29.4, UP, UP + .08, -69, -1, "carpet", noise=.35, solid=True)
# closet behind the study: here the two men wait
box("ClosetFloor", 60, 73, UP - 1, UP, -73, -66, "boards")
wall("Closet", "x", -74, 59, 74, 0, ROOF, E)
wall("ClosetW", "z", 59, -73, -66, 0, ROOF, E)
wall("ClosetE", "z", 73, -73, -66, 0, ROOF, E)
box("ClosetRoof", 59, 74, TOP, ROOF, -74, -66, "roof")

# cellar 24 x 20
box("CellarFloor", -38, -12, DEEP - 1, DEEP, -43, -21, "concrete")
box("CellarRoof", -38, -12, -2, -1, -43, -21, "concrete")
wall("CellarW", "z", -38, -42, -22, DEEP, -2, "peeled", [(-30.4, -25.6, DEEP, DEEP + 7.5)])
wall("CellarE", "z", -13, -42, -22, DEEP, -2, "peeled", [(-39.4, -34.6, DEEP, DEEP + 7.5)])
wall("CellarN", "x", -43, -38, -12, DEEP, -1, "peeled")
wall("CellarS", "x", -22, -38, -12, DEEP, -1, "peeled")
stairs("CellarDown", "x", -38, -55, -31, -25, DEEP, 0, "stone", noise=.8)
box("CellarDownBed", -55, -38, DEEP - 1, DEEP, -31, -25, "stone")
stairs("CellarUp", "x", -12, 6, -40, -34, DEEP, 0, "stone", noise=.8)
box("CellarUpBed", -12, 6, DEEP - 1, DEEP, -40, -34, "stone")
box("CellarUpS", -12, 6, DEEP, -1, -34, -33, "peeled", f="Buildings")
box("CellarUpE", 6, 7, DEEP, -1, -40, -34, "peeled", f="Buildings")
for x in (-29, -21):
    box("CellarPillar", x - 1, x + 1, DEEP, -2, -33, -31, "peeled", f="Buildings")
prop("Switchboard", -25, -42, 0, 6, 8.6, 1.6, y=DEEP, col="iron")
prop("Boiler", -34.8, -39.2, 0, 4, 7.4, 4, y=DEEP, col="iron")
prop("Shelf", -36.2, -24.6, 0, 1.6, 7, 4.6, y=DEEP, col="wood")
prop("CrateStack", -15.2, -24, 90, 3.7, 3.6, 2.9, y=DEEP, col="wood")
prop("SaltPallet", -20.5, -24.2, 0, 4.2, 3.7, 3.5, y=DEEP, col="cloth")
prop("WorkBench", -29.5, -23.4, 180, 6, 3.1, 2.4, y=DEEP, col="wood")

# marble stairs: StairStoneTurn made 6/7 of its size (12 up instead of 14), pivot (-13.04, 0, -7): 6 up to the north, landing, 6 up to the west
MX0, MX1, MZ, MZ1, MZ2 = -16.04, -10.04, -7, -15.96, -21.96
stairs("Marble", "z", MZ, MZ1, MX0, MX1, 0, 6, "marble", noise=1.7)
box("MarbleLanding", MX0, MX1, 0, 6, MZ2, MZ1, "marble", noise=1.7)
stairs("Marble", "x", MX0, -25, MZ2, MZ1, 6, UP, "marble", noise=1.7)
box("MarbleUnder", -25, MX0, 0, 6, MZ2, MZ1, "lime", f="Buildings")
box("NewelPost", MX1 - .2, MX1 + .3, 0, 3.6, MZ - 1, MZ, "stone", f="Buildings")
L["wedges"].append(dict(n="RailMarble", b=[MX1 - .1, MX1 + .2, 3.4, 9.4, MZ1, MZ - .6], up="-z", look="iron", hidden=True))
box("RailMarbleLow", MX1 - .1, MX1 + .2, 6, 9.4, MZ2, MZ1, "iron", f="Buildings", see=False)
box("RailMarbleLow", MX0, MX1, 6, 9.4, MZ2 - .3, MZ2, "iron", f="Buildings", see=False)
for z in (MZ2 - .3, MZ1):
    L["wedges"].append(dict(n="RailMarble", b=[-25, MX0, 9.4, 15.4, z, z + .3], up="-x", look="iron", hidden=True))
prop("StairStoneTurn", -13.04, MZ, 0, 1, 1, 1, y=0, ghost=True, scale=6 / 7)

# servants' stairs in wood, 14 up in one go
stairs("Servants", "x", -38, -55, -46, -41, 0, UP, "boards", noise=.55)
box("ServantsTop", -60, -55, UP - 1, UP, -46, -41, "boards", noise=.55)
box("ServantsUnder", -60, -55, 0, UP - 1, -46, -41, "peeled", f="Buildings")

# ----- furniture: KITCHEN
prop("TableKitchen", -44, -12, 90, 5.2, 2.9, 3.1, col="wood")
prop("KitchenIsland", -52, -13, 90, 7, 3.2, 3, col="wood")
for z in (-8.5, -11.5, -14.5, -17.5, -20.5):
    prop("KitchenBase", -58.8, z, 90, 3, 2.9, 2.3, col="white")
prop("Stove", -36, -23, 0, 2.2, 2.9, 2.2, col="iron")
prop("KitchenSink", -40, -23, 0, 3.6, 2.9, 2.3, col="white")
prop("KitchenBase", -43.5, -23, 0, 3, 2.9, 2.3, col="white")
prop("Fridge", -46.6, -23, 0, 2.5, 5.9, 2.3, col="white")
prop("Hutch", -51, -23.2, 0, 3.3, 8.1, 2.4, col="wood")
prop("Cupboard", -30, -1.6, 180, 4, 3.9, 2.1, col="white")
prop("ChairKitchen", -41, -11, 90, 2, 3.6, 2.1, col="white")
prop("ChairKitchen", -44, -16.4, 200, 2, 3.6, 2.1, col="white")
prop("CoatRow", -36.4, -39, 90, 6, 6.6, 1, col="cloth")
prop("ShoeBench", -29, -44.6, 0, 5, 1.6, 1.6, col="wood")

# ----- HALLM
prop("LongTable", 9, -17, 0, 14, 2.9, 4.4, col="wood")
prop("DiningChair", 17.4, -17, 90, 2.2, 4.2, 2.5, col="wood")  # the only chair that has a plate before it
for x, r in ((-9, 1), (-6, -2), (-.6, 2), (2.2, -3)):  # all others stand with their backs to the balustrade
    prop("DiningChair", x, -31.8, r, 2.2, 4.2, 2.5, col="wood")
prop("GrandfatherClock", 24, -24.6, -90, 2.2, 7.7, 1.5, col="wood")
for x, z in ((-3.5, -28.5), (18.5, -28.5), (18.5, -8), (-3.5, -8)):
    box("HallColumn", x - 1.2, x + 1.2, 0, TOP, z - 1.2, z + 1.2, "stone", f="Buildings")
prop("SofaLeather", 9, -5, 180, 7.5, 2.8, 3.3, col="leather")
prop("MarbleConsole", 24, -32.6, -90, 6, 3, 1.8, col="stone")
prop("HallChair", -13, -38.4, 0, 2.3, 4.1, 2.4, col="wood")
prop("CabinetRich", -23.2, -27, 90, 4.9, 6.8, 3.2, col="wood")
# balustrade round the way up from the cellar, open at its east end
box("Balustrade", -12.5, 5, 0, 3.4, -34, -33.2, "stone", f="Buildings", see=False)
box("Balustrade", -12.8, -12, 0, 3.4, -40, -33.2, "stone", f="Buildings", see=False)
box("Balustrade", 5, 6, 0, 4, -34.2, -33.1, "stone", f="Buildings")
# overlook of the corridor
box("OverlookRail", -26, -25.4, UP, UP + 3.4, -37, -29, "stone", f="Buildings", see=False)

# ----- FLOOR1
prop("CabinetRich", -27.8, -12, -90, 4.9, 6.8, 3.2, y=UP, col="wood")
prop("Commode", -36.9, -21.5, 90, 4, 4, 1.9, y=UP, col="wood")
prop("SideTable", -27.8, -42.6, 0, 3, 2.8, 3, y=UP, col="wood")
prop("Commode", -36.9, -37, 90, 4, 4, 1.9, y=UP, col="wood")
prop("MarbleConsole", -27, -61.5, -90, 6, 3, 1.8, y=UP, col="stone")
prop("HallChair", -36.6, -58.6, 90, 2.3, 4.1, 2.4, y=UP, col="wood")
# room 1: a guest room nobody ever slept in, the frames still have the shop's sample pictures
prop("Bed", -55.9, -13, 90, 5.2, 4, 7.8, y=UP, col="cloth")
prop("Nightstand", -59, -8.2, 90, 1.7, 2.1, 1.7, y=UP, col="wood")
prop("Wardrobe", -42, -1.6, 180, 5.3, 7.8, 2.3, y=UP, col="wood")
prop("ArmchairOld", -43, -16, 30, 4.3, 3.4, 3.3, y=UP, col="cloth")
# room 2: the cards. One for every shop
prop("OfficeDesk", -52, -31, 90, 7.3, 2.9, 3.5, y=UP, col="iron")
prop("CardBox", -51.4, -31.6, 80, 1.6, 1, 1.1, y=UP + 2.9, col="wood", solid=False)
prop("ChairWood", -55, -30.6, 90, 2.1, 4.2, 2.2, y=UP, col="wood")
prop("BookShelf", -59.3, -25, 90, 4.5, 7.7, 1.3, y=UP, col="wood")
prop("BookShelf", -59.3, -36, 90, 4.5, 7.7, 1.3, y=UP, col="wood")
prop("SafeBig", -42, -37.9, 0, 3.8, 5, 3.8, y=UP, col="iron")
prop("Commode", -42.6, -21.2, 180, 4, 4, 1.9, y=UP, col="wood")
# room 3: linen, the servants' stairs come up here
prop("LinenShelf", -43.2, -56.9, 180, 8, 7, 2, y=UP, col="wood")
prop("TableKitchen", -53.5, -53, 0, 5.2, 2.9, 3.1, y=UP, col="wood")
prop("IroningPress", -41.4, -49, -90, 4.1, 4.9, 2.7, y=UP, col="iron")
# room 4: his own. One side of the bed is used
prop("Bed", -55.9, -64.5, 90, 5.2, 4, 7.8, y=UP, col="cloth")
prop("Nightstand", -59, -60.4, 90, 1.7, 2.1, 1.7, y=UP, col="wood")
prop("Wardrobe", -43.4, -69, 0, 5.3, 7.8, 2.3, y=UP, col="wood")
prop("HatStand", -51.4, -60.2, 0, 1.6, 6, 1.6, y=UP, col="wood")

# ----- LONGROOM: what he took from shops that could not pay. Every piece has a paper tag. Four battery lamps between them
for m, x, z, yaw, w, h, d, c in (
    ("CabinetRich", -18.6, -43.3, 0, 4.9, 6.8, 3.2, "wood"), ("WasherRow", -4, -63.2, 0, 8.8, 4.2, 3.1, "white"), ("ShopCounter", -5, -53, 90, 8, 3.2, 2.6, "wood"),
    ("BookShelf", -7, -42, 180, 4.5, 7.7, 1.3, "wood"), ("SofaOld", 9.8, -55.4, 0, 8.9, 3.2, 3.3, "cloth"), ("DryerStack", 9.6, -62.8, 0, 3.2, 7.5, 3.6, "white"),
    ("BarberChair", 11, -45.4, 20, 3, 4.2, 3.4, "leather"), ("GunRackEmpty", 19, -42.2, 180, 7, 6.6, 1.6, "wood"), ("ShopCounter", 22, -52.6, 90, 8, 3.2, 2.6, "wood"),
    ("Wardrobe", 25.6, -63.6, 0, 5.3, 7.8, 2.3, "wood"), ("Stove", 33.6, -63.6, 0, 2.2, 2.9, 2.2, "white"), ("RolledRugs", -23, -47, 0, 2, 2.4, 6, "cloth")):
    prop(m, x, z, yaw, w, h, d, y=UP, col=c, tag=True)
LAMPS = ((-15.5, -56), (3, -47.6), (16.5, -58.8), (29, -47))
for i, (x, z) in enumerate(LAMPS, 1):
    prop("BatteryLamp", x, z, 0 if i in (1, 3) else 180, 2.8, 7.4, 2.8, y=UP, col="iron", id=f"L{i}")
    use(f"lamp{i}", x, UP + 4, z, Verb="LIGHT", Hold=2, Flag=f"lamp{i}", Reach=6)
    lamp(f"L{i}", x, UP + 6.6, z, [255, 236, 204], 1.1, 19, zone="battery", kind="bulb", shadow=1 if i in (1, 3) else 2, flag=f"lamp{i}", lit=16)

# ----- STUDY and BALCONY
prop("VargoDesk", 62, -51, -90, 10.2, 3.6, 4.4, y=UP, col="wood")
prop("VargoChair", 66.2, -51, -90, 3.3, 5.1, 3.2, y=UP, col="leather")
prop("VargoHat", 66.2, -51, -90, 2.2, .9, 2.4, y=UP + 5.1, col="hat", solid=False)
prop("VargoPhone", 61.4, -48.4, -90, .4, .1, .8, y=UP + 3, col="iron", solid=False)
prop("Fireplace", 51, -65, 0, 10, 12, 4, y=UP, col="stone", scale=.92)
prop("SofaLeather", 47.5, -46, 90, 7.5, 2.8, 3.3, y=UP, col="leather")
prop("CowHide", 52.5, -52, 15, 6.9, .1, 6.4, y=UP, col="cloth", solid=False)
prop("ArmchairRich", 39, -62.6, 40, 3.3, 4.2, 3, y=UP, col="cloth")
prop("CabinetRich", 38, -45, 90, 4.9, 6.8, 3.2, y=UP, col="wood")
prop("BookShelf", 71.2, -50.5, -90, 6, 7.7, 1.3, y=UP, col="wood")
prop("Pedestal", 41, -37, 0, 2.3, 1.9, 2.3, y=UP, col="stone")
prop("HorseHead", 41, -37, 0, 1.2, 2.4, 1.9, y=UP + 1.9, col="iron", solid=False)
prop("ArmchairWood", 69, -38.6, -45, 3.1, 3.8, 3.7, y=UP, col="leather")
prop("SideTable", 57.5, -41, 0, 3, 2.8, 3, y=UP, col="wood")
prop("GrandfatherChair", 60, -62.4, 170, 3, 4.2, 3, y=UP, col="leather")
for x in (44, 54, 64):
    prop("CurtainTallOpen", x, -36, 180, 11.2 if x == 54 else 6, 11.2, .9, y=UP, col="curtain", solid=False)
box("BalconyFloor", 38, 70, UP - 1, UP, -34, -21, "claytile")
for n, x0, x1, z0, z1 in (("S", 38, 70, -22, -21), ("W", 38, 39, -34, -22), ("E", 69, 70, -34, -22)):
    box("BalconyRail" + n, x0, x1, UP, UP + 3.4, z0, z1, "stone", f="Buildings", see=False)
for x in (40, 50, 58, 68):
    box("BalconyColumn", x - 1, x + 1, 0, UP - 1.6, -24, -22, "stone", f="Buildings")
box("BalconyBeam", 38, 70, UP - 1.6, UP - 1, -24.2, -21.8, "stone", f="Buildings")
prop("PatioTree", 49, -10, 0, 1.2, 11, 1.2, col="bark", solid=False, crown=True)
# roof things: something to stand beside, nothing hides a man
for m, x, z, w, h, d in (("RoofTank", -50, -34, 6, 7, 6), ("Chimney", 51, -63, 5, 5, 4), ("Chimney", -36, -20, 3, 4.5, 3), ("RoofHatch", 12, -34, 4, 2, 4), ("RoofTank", 24, -56, 4, 4, 4)):
    prop(m, x, z, 0, w, h, d, y=ROOF, col="iron" if m == "RoofTank" else "stone")

# ===== 5. WHAT MOVES =====
moving("HillGate", "swing", "hillDone", [-25.2, HILL, 186], [part("Leaf", -25.2, HILL + 2.4, 183, .3, 4.2, 5.8, WOOD)], Angle=100, Fade=.9, Wave=2.2, Sound="gate_creak")
for a, b in ((150, 179.6), (186.4, 190)):
    box("SheepFence", -25.4, -25, HILL, HILL + 4.2, a, b, "log", f="Buildings")
for n, h, s in (("GardenGateL", -1, 1), ("GardenGateR", 9, -1)):
    moving(n, "swing", "gateCut", [h, 0, 62], [part("Leaf", h + s * 2.45, 4.8, 62, 4.8, 9.4, .3, IRON, "Metal")], Angle=98 * s, Sound="gate_creak", model="GardenGate")
moving("GateChain", "drop", "gateCut", [4, 3.6, 62.3], [part("Chain", 4, 3.6, 62.3, .7, 1.1, .7, [120, 122, 126], "Metal", solid=False)], Fall=3.4, Thin=True, Sound="chain_fall", model="It_ChainHanging")


def door(name, flag, hx, y, hz, along, w=4.4, h=7.3, col=WOOD, angle=95, model="DoorWood", **attr):
    """a leaf. hx hz = hinge, along = direction from the hinge to the handle ('+x' ...)"""
    s = 1 if along[0] == "+" else -1
    x, z = (hx + s * w / 2, hz) if along[1] == "x" else (hx, hz + s * w / 2)
    size = (w, h, .3) if along[1] == "x" else (.3, h, w)
    kx, kz = (hx + s * (w - .4), hz) if along[1] == "x" else (hx, hz + s * (w - .4))
    ks = (.2, .3, .9) if along[1] == "x" else (.9, .3, .2)
    a = dict(Angle=angle, Seconds=.9, Sound="door_open", SoundShut="door_shut")
    a.update(attr)
    moving(name, "door", flag, [hx, y, hz], [part("Leaf", x, y + h / 2 + .05, z, *size, col), part("Handle", kx, y + 3.4, kz, *ks, [170, 160, 140], "Metal", solid=False)], model=model, **a)


door("KitchenDoor", "kitchenOpen", -48.25, 0, .5, "+x", angle=95, model="DoorHacienda")
door("CellarDoor", "cellarOpen", -59.5, 0, -24.5, "+x", angle=95, col=DARKWOOD)
door("CellarExit", "dark_house", -12.5, DEEP, -34.6, "-z", angle=95, model="DoorSteel", col=IRON, Seconds=1.8, Sound="door_steel")  # an electric lock holds it: power off, it swings open
door("KitchenBolt", "boltOpen", -25.5, 0, -10, "+z", angle=95, col=DARKWOOD)
door("ServiceDoor", "serviceOpen", -25.5, 0, -33, "-z", angle=-95, col=DARKWOOD)
door("FrontDoorL", "frontOpen", 0, 0, .6, "+x", w=3.95, h=9.8, col=DARKWOOD, model="DoorDouble")
door("FrontDoorR", "frontOpen", 8, 0, .6, "-x", w=3.95, h=9.8, col=DARKWOOD, angle=-95, model="DoorDouble")
door("LongDoorL", "longOpen", -25.5, UP, -57, "+z", w=3.95, h=9.8, col=DARKWOOD, angle=95, model="DoorDouble")
door("LongDoorR", "longOpen", -25.5, UP, -49, "-z", w=3.95, h=9.8, col=DARKWOOD, angle=-95, model="DoorDouble")
door("StudyDoorL", "studyOpen", 35.5, UP, -57, "+z", w=3.95, h=9.8, col=DARKWOOD, angle=95, model="DoorDouble")
door("StudyDoorR", "studyOpen", 35.5, UP, -49, "-z", w=3.95, h=9.8, col=DARKWOOD, angle=-95, model="DoorDouble")
door("BalconyDoorL", "balconyOpen", 50, UP, -34.5, "+x", w=3.95, h=9.8, col=WHITE, angle=-100, model="DoorBalcony", Seconds=.35, Sound="door_bang")
door("BalconyDoorR", "balconyOpen", 58, UP, -34.5, "-x", w=3.95, h=9.8, col=WHITE, angle=100, model="DoorBalcony", Seconds=.35, Sound="door_bang")
door("ClosetDoor", "closetOpen", 66, UP, -65.5, "+x", angle=95, col=DARKWOOD)
for n, x in (("leverL", -26.2), ("leverR", -23.8)):
    moving(n, "lever", n, [x, DEEP + 4.6, -40.5], [part("Arm", x, DEEP + 5.3, -40.3, .3, 1.5, .3, [150, 62, 44], "Metal", solid=False)], Angle=0, Tilt=[-115, 0, 0], Sound="lever_heavy", model="SwitchLever")
# lit windows, seen from the hill: they die with the power
order = 1
DIM = (-46, -25)
for face, at, cs in (("x", .45, (-56, -46, -6, 4, 14)), ("x", -34.55, (44, 64)), ("x", -40.55, (30.5,)), ("z", 25.45, (-5, -15, -25))):
    for c in cs:
        w = part("Pane", *((c, UP + 5.5, at) if face == "x" else (at, UP + 5.5, c)), *((3.8, 7.8, .1) if face == "x" else (.1, 7.8, 3.8)), [255, 232, 196] if c not in DIM else [44, 50, 58], "Neon" if c not in DIM else "Glass", tr=.35)
        moving(f"Window{order}", "dark", "dark_house", w["at"], [w], Order=order)
        order += 1
        L["walls"].append(dict(b=[c - 2, c + 2, UP + 1.5, UP + 9.5, at - .3, at + .3] if face == "x" else [at - .3, at + .3, UP + 1.5, UP + 9.5, c - 2, c + 2]))
panes = [("x", .45, c, 5, 8, 10) for c in (14,)] + [("z", 25.45, c, 5, 8, 10) for c in (-5, -15)] + [("x", .45, c, 5.5, 4, 5) for c in (-56, -36)] + [("z", -60.55, -14, 5.5, 4, 5)]
panes += [("z", -60.55, c, UP + 5.5, 4, 8) for c in (-10, -30, -52.5, -64.5)] + [("x", -70.5, c, UP + 5.5, 4, 8) for c in (-32, -50)] + [("x", -65.5, c, UP + 5.5, 4, 8) for c in (-20, -10, 0, 10, 20, 30)] + [("z", 72.45, c, UP + 5.5, 4, 8) for c in (-58, -43)]
for face, at, c, y, w, h in panes:
    b = (c - w / 2, c + w / 2, y - h / 2, y + h / 2, at - .06, at + .06) if face == "x" else (at - .06, at + .06, y - h / 2, y + h / 2, c - w / 2, c + w / 2)
    box("WindowGlass", *b, "glass", f="Props")
    # bars: with the moon and the lightning outside they draw the window long over the floor. Go away when the finished window stands there (grey = True)
    n, m = (2, 3) if w == 4 else (4, 3)
    for i in range(1, n):
        q = c - w / 2 + w * i / n
        o = (q - .12, q + .12, y - h / 2, y + h / 2)
        box("WindowBar", *(o + (at - .15, at + .15) if face == "x" else (at - .15, at + .15) + o[2:] + o[:2]), "bar", f="Props", solid=False, grey=True, shadow=True)
    for i in range(1, m):
        q = y - h / 2 + h * i / m
        o = (q - .1, q + .1)
        box("WindowBar", *((c - w / 2, c + w / 2) + o + (at - .15, at + .15) if face == "x" else (at - .15, at + .15) + o + (c - w / 2, c + w / 2)), "bar", f="Props", solid=False, grey=True, shadow=True)

# ===== 6. WHERE THE PLAYER ENDS
keep(25, 25.5, HILL, HILL + 30, 150, 190)
keep(-34, 25, HILL, HILL + 30, 190, 190.5)
keep(-25, 25, HILL, HILL + 30, 150.2, 150.7)
keep(-25.4, -25.1, HILL, HILL + 30, 150, 179.8)
keep(-25.4, -25.1, HILL, HILL + 30, 186.2, 190)
keep(-25.6, -25.1, HILL, HILL + 30, 179.8, 186.2, flag="hillDone")
keep(-34, -33.5, 5, HILL + 30, 131, 190)
keep(-25, -24.6, 9, HILL, 140, 178.5)
keep(-33.5, 0, -6, HILL, 131, 131.6)
keep(-25, 9, -6, HILL, 140.4, 140.9)
for z0, z1, top in ((67, 92, 24), (92, 108, 2), (108, 131.6, 24)):  # low under the bridge: the men who go home find their way over it
    keep(-.6, -.1, DITCH, top, z0, z1)
    keep(8.1, 8.6, DITCH, top, z0, z1 if z1 != 131.6 else 141)
keep(-1.5, -1, 0, 24, 63, 67)
keep(9, 9.5, 0, 24, 63, 67)
keep(-63, 29, 10, 27, 61.6, 62.2)
keep(-62, -61.4, 10, 27, 1, 62.2)
keep(28.4, 29, 0, 27, 1, 62.2)
keep(38, 70, UP + 3.4, 32, -21.8, -21.3)
keep(38.2, 38.7, UP + 3.4, 32, -34, -21.3)
keep(69.3, 69.8, UP + 3.4, 32, -34, -21.3)

# ===== 7. LIGHT ===== zone "house" = everything that dies at the main switch (director word: power house, off)
IVORY, PALE, TUBE, MOON = [255, 228, 192], [236, 232, 220], [222, 240, 226], [150, 176, 222]
lamp("Road1", 34, 13, 27.5, IVORY, 3, 34, 118, [-.3, -1, 0], kind="barn")
lamp("Road2", -14, 15, 91, PALE, 3, 40, 110, [.1, -1, .4], zone="road", kind="barn", shadow=2)
lamp("Gate1", 10.4, 13.4, 60, IVORY, 1.6, 20, 0, kind="barn")
lamp("Porch1", 4, 11.4, 3.2, IVORY, 3.4, 34, 130, [0, -1, .35], shadow=1, kind="barn")
lamp("Back1", -45.8, 8.2, 3.4, IVORY, 2.8, 24, 124, [0, -1, .3], shadow=2, kind="barn")
lamp("Kit1", -48, 9.8, -12, PALE, 1.0, 20, 0, shadow=1)
lamp("Kit2", -33, 9.8, -12, PALE, .5, 18, 0)
lamp("Boot1", -31.5, 9.8, -36, IVORY, 1.3, 16, 0)
lamp("Down1", -57.5, 9.4, -28, IVORY, 1.6, 18, 0)
lamp("Cell1", -25, -3, -36.5, TUBE, 1.2, 18, 0, shadow=1)
lamp("Cell2", -31, -3, -26, TUBE, .9, 14, 0, flicker="bad")
lamp("Cell3", -9, -2.4, -37, IVORY, 1, 14, 0)
lamp("Hall1", 9, 14, -17, IVORY, 1.15, 28, 0, shadow=1)
lamp("Hall2", -20, 18, -8, IVORY, .8, 18, 0)
lamp("Hall3", 20, 9, -33, IVORY, 1.4, 20, 0)
lamp("Up1", -32, 21.6, -13, IVORY, .9, 16, 0, shadow=1)
lamp("Up2", -32, 21.6, -36, IVORY, .9, 15, 0)
lamp("Up3", -32, 21.6, -58, IVORY, 1.0, 16, 0)
lamp("Room1", -51, 21.8, -10, IVORY, 1.1, 18, 0)
lamp("Room2", -51, 21.8, -30, IVORY, 1.1, 18, 0)
lamp("Room3", -51, 21.8, -52, IVORY, 1.1, 18, 0)
lamp("Room4", -51, 21.8, -64, IVORY, 1.1, 18, 0)
lamp("Card1", -51.6, UP + 5.2, -29, PALE, 1.2, 13, 0, zone="battery")  # a small battery lamp on the desk with the cards: it burns on in the dark and shows where to go
lamp("VargoKey", 61.6, UP + 6.6, -48.6, [255, 208, 160], 1.3, 9, zone="battery", kind="moon")  # on his face over the desk: the last talk is read in it
lamp("Study1", 54, 22, -50, IVORY, 1.0, 22, 0)
# the sky through the windows, always there, very soft: long pale shapes on the floor
lamp("SkyHall", 38, 29, -15, MOON, 9, 60, 78, [-1, -.88, 0], zone="sky", kind="moon", shadow=1, lit=0)
lamp("SkyLongA", -10, 28.5, -77, MOON, 9, 50, 92, [0, -.86, 1], zone="sky", kind="moon", shadow=1, lit=0)
lamp("SkyLongB", 18, 28.5, -77, MOON, 9, 50, 92, [0, -.86, 1], zone="sky", kind="moon", shadow=2, lit=0)
lamp("SkyStudy", 54, 28.5, -22.5, MOON, 8, 50, 96, [0, -.82, -1], zone="sky", kind="moon", shadow=1, lit=0)
lamp("SkyFloor", -51, 29, 11, MOON, 8, 44, 76, [0, -.95, -1], zone="sky", kind="moon", shadow=2, lit=0)
lamp("SkyWest", -73, 29, -36, MOON, 8, 56, 124, [1, -.9, 0], zone="sky", kind="moon", shadow=2, lit=0)
# the exit of the cellar shows itself after the switch: a small green lamp on its own battery
lamp("ExitLamp", -14, DEEP + 8.4, -37, [150, 226, 176], .5, 9, 0, zone="battery", flag="dark_house")

# ===== 8. MARKS: his feet, looking to (lx, lz)
mark("HILL", 6.5, HILL, 172, 0, 100)
mark("Sniper", 0, HILL, 155, 0, -28)
mark("VanDoor", 9, HILL, 166, 14, 166)
mark("RosaSeat", 12.88, HILL + 1.7, 166.4, 12.88, 100, Pose="drive", Height=1.65)
mark("RosaVan", 8, HILL, 177, 4, 160)
mark("HillWatch", -8, HILL, 154.5, 10, 100)
mark("CutTop", -29, HILL, 183, -29, 150)
mark("CutLow", -29, 9.1, 136, 0, 136)
mark("Ditch", 4, DITCH, 128, 4, 90)
mark("UnderRoad", 4, DITCH, 100, 4, 70)
mark("GARDEN", 4, 0, 65, 4, 0)
mark("KITCHEN", -46, 0, -4, -52, -20)
mark("SWITCH", -25, DEEP, -37.6, -25, -45)
mark("HALLM", 9.5, 0, -37, 9, -17)
mark("CARDS", -29, UP, -19, -32, -40)
mark("LAMPS", -21.5, UP, -53, 10, -53)
mark("STUDY", 38.6, UP, -53, 62, -51)
mark("BALCONY", 54, UP, -32, 54, -20)
# men: by their id, then where they walk
for i, (x, z, lx, lz) in enumerate(((-34, -8, -30, 60), (2, -6, 4, 60), (17, -24, 40, 60), (54, -40, 30, 60)), 1):
    mark(f"M6_{i}", x, ROOF, z, lx, lz)
for n, pts in (("RoofA", ((-34, -8), (-54, -8), (-54, -24), (-42, -10))), ("RoofB", ((2, -6), (-16, -6), (20, -6))), ("RoofC", ((17, -24), (-14, -24), (-14, -38), (4, -30))), ("RoofD", ((54, -40), (68, -40), (42, -40)))):
    for i, (x, z) in enumerate(pts, 1):
        nx, nz = pts[i % len(pts)]
        mark(f"{n}{i}", x, ROOF, z, nx, nz)
mark("M6_5", 1.6, 0, 4.6, 6, 3.4)
mark("M6_6", 5.6, 0, 3.8, 1, 4.6)
for n, pts in (("GardenA", ((1.6, 9.4), (-22, 8.6), (-22, 18), (-3, 18.4), (-1.5, 29))), ("GardenB", ((5.6, 9.4), (25.4, 9), (25.4, 41), (9, 42), (9.8, 18)))):
    for i, (x, z) in enumerate(pts, 1):
        nx, nz = pts[i % len(pts)]
        mark(f"{n}{i}", x, 0, z, nx, nz)
mark("NUEVO", -42.4, 0, 3.6, -40, 12)
mark("NuevoHold", -42.8, 0, 2.4, -46, 3)
mark("M6_5S", -42.4, 0, 3.6, -40, 12)  # the Soldier who stands here when Nuevo is dead
mark("GardenHide1", -57, 0, 42, -50, 10)
mark("GardenHide2", -30, 0, 43, -30, 0)
for i, (x, z, lx, lz) in enumerate(((21.5, -34, 10, -36), (-20.5, -31, 0, -30), (6, -11.6, 20, -30), (-6.4, -10, 6, -36)), 7):
    mark(f"M6_{i}", x, 0, z, lx, lz)
for n, pts in (("HallA", ((21.5, -34), (21.5, -10), (20, -2.8), (3, -2.6), (2.4, -22), (14.5, -24))), ("HallB", ((-20.5, -31), (-11, -28.6), (-6, -25.6), (-19, -25.6))), ("HallC", ((6, -11.6), (16, -11.6), (16, -23), (0, -23)))):
    for i, (x, z) in enumerate(pts, 1):
        nx, nz = pts[i % len(pts)]
        mark(f"{n}{i}", x, 0, z, nx, nz)
for i, (x, z, lx, lz) in enumerate(((-32, -31, -32, -10), (-46, -26, -52, -31), (-32, -61, -32, -40)), 11):
    mark(f"M6_{i}", x, UP, z, lx, lz)
for n, pts in (("FloorA", ((-32, -31), (-32, -6), (-32, -40))), ("FloorB", ((-46, -26), (-47.6, -17), (-41.4, -9.6), (-33, -10), (-33, -29), (-41.4, -29.6))), ("FloorC", ((-32, -61), (-41.6, -64.6), (-48.6, -54.8), (-41.6, -52.6), (-32, -52)))):
    for i, (x, z) in enumerate(pts, 1):
        nx, nz = pts[i % len(pts)]
        mark(f"{n}{i}", x, UP, z, nx, nz)
# loud in the hall: they come down both stairs
mark("DownMarble", -29, UP, -19, -20, -19)
mark("DownServants", -57.5, UP, -43.5, -50, -43.5)
mark("DownWindow", -28, UP, -32, -10, -30)
mark("HallCover1", 18.5, 0, -31, -20, -20)
mark("HallCover2", 9, 0, -20.6, -20, -10)
mark("HallCover3", 9, 0, -2, -20, -20)
mark("HallCover4", -.6, 0, -28.5, -20, -20)
# the bodyguard: he comes in from behind you, waits where no lamp reaches, strikes from there
mark("BODYGUARD", -22.6, UP, -63, -10, -55)
for i, (x, z) in enumerate(((-22.6, -63), (-14, -43), (6, -63), (14.6, -42.6), (21, -63), (33, -43)), 1):
    mark(f"Dark{i}", x, UP, z, 5, -53)
for i, (x, z) in enumerate(LAMPS, 1):
    mark(f"Lamp{i}", x + (2.6 if i in (1, 3) else -2.6), UP, z, x, z)
# Vargo: the chair with the hat is empty. Five places to sit in the dark
mark("VARGO", 60, UP, -59.6, 45, -52)
mark("VargoChair", 66.2, UP, -51, 50, -51, Pose="sit_chair", Height=1.65)
for i, (x, z, lx, lz, h) in enumerate(((60, -62.4, 50, -50, 1.65), (39, -62.6, 48, -52, 1.65), (47.5, -46, 60, -47, 1.6), (69, -38.6, 55, -48, 1.6), (66.2, -51, 50, -51, 1.65)), 1):
    mark(f"Sit{i}", x, UP, z, lx, lz, Pose="sit_chair", Height=h)
for i, (x, z, lx, lz) in enumerate(((58, -59, 45, -50), (43.4, -60, 55, -50), (54.8, -46, 42, -53), (65, -40.4, 50, -50), (66.4, -57.6, 50, -52)), 1):
    mark(f"Stand{i}", x, UP, z, lx, lz)
mark("M6_14", 64, UP, -70, 68, -66)
mark("M6_15", 69, UP, -70.4, 68, -66)
mark("LightIn1", 68, UP, -62.6, 50, -50)
mark("LightIn2", 61.4, UP, -58.4, 50, -48)
mark("VargoBalcony", 66, UP, -28, 54, -28)
mark("VargoWalk1", 60, UP, -28, 50, -28)
mark("VargoWalk2", 54, UP, -28.6, 45, -28)
mark("VargoHome1", 54, UP, -37.6, 60, -44)
mark("VargoHome2", 64.4, UP, -44.4, 66, -51)
mark("SceneYou", 58.8, UP, -51, 66, -51)
mark("VargoFloor", 56.4, UP, -51, 50, -51)  # beaten: he sits on the floor in front of his desk
mark("EndVargoYou", 51.8, UP, -51, 58, -51)
mark("RosaIn", 38.4, UP, -53, 62, -51)
mark("RosaChair", 63.6, UP, -57.6, 66.2, -51)
# the men who walk home, two for every bag: out of the big gate, over your head, into the pines
for i, (x, y, z, lx, lz) in enumerate(((33, .1, 27, 52, 27), (52, .1, 28, 52, 60), (52, .1, 60, 52, 92), (50, 3, 98, 0, 100), (4, 3, 100, -40, 100), (-40, 3, 100, -80, 100), (-84, 3, 101, -110, 104), (-104, 3, 103, -110, 104)), 1):
    mark(f"Home{i}", x, y, z, lx, lz)
for i in range(6):
    mark(f"HomeA{i + 1}", 33 + (i % 2) * 2.4, .1, 24.5 + (i // 2) * 3, 52, 28)
# what the captions look at: 3 studs under the thing
for n, x, y, z in (("SeeClock", 24, 3.2, -24.6), ("SeeFrames", -39, UP + 2.6, -24), ("SeeBed", -55.9, UP - .8, -64.5), ("SeeHat", 66.2, UP + 2.4, -51)):
    mark(n, x, y, z, x + 1, z)
prop("SampleFrameA", -39.05, -24, -90, 2.2, 2.9, .15, y=UP + 4.2, col="wood", solid=False)
# places for the film camera: the eye stands 4.5 over the mark
for n, x, y, z, lx, lz in (("CamHill", -12, HILL, 158, 30, 0), ("CamRoad", 12, 3, 104, 52, 40), ("CamGate", -3, 0, 56, 4, 61), ("CamSwitch", -29.5, DEEP, -36, -25, -41), ("CamHall", 22, 0, -3, -11, -20), ("CamLong", -23, UP, -53, 35, -53), ("CamStudy", 40, UP, -41, 64, -51), ("CamStudyBack", 70.4, UP, -58.6, 50, -50), ("CamBalcony", 41, UP, -24, 66, -28), ("CamHouse", 4, 0, 57.6, 4, 0)):
    mark(n, x, y, z, lx, lz)

# ===== 9. AREAS
area("HILL", -25, 25, 150, 190, HILL, HILL + 12)
area("CUT", -34, 0, 131, 190, DITCH, 42)
area("DITCH", 0, 8, 62, 140, DITCH, 6)
area("GARDEN", -61, 28, 1, 61, 0, 14)
area("KITCHEN", -60, -26, -24, 0, 0, 12)
area("CELLARWAY", -60, -38, -31, -25, DEEP, 12)
area("CELLAR", -37, -13, -42, -22, DEEP, -2)
area("HALLM", -25, 25, -40, 0, -.5, 12)
area("BOOTROOM", -37, -26, -46, -25, 0, 12)
area("FLOOR1", -38, -26, -70, 0, UP, TOP)
area("ROOM1", -60, -39, -19, 0, UP, TOP)
area("ROOM2", -60, -39, -40, -20, UP, TOP)
area("ROOM3", -60, -39, -58, -47, UP, TOP)
area("ROOM4", -60, -39, -70, -59, UP, TOP)
area("LONGROOM", -25, 35, -65, -41, UP, TOP)
area("STUDY", 36, 72, -65, -35, UP, TOP)
area("BALCONY", 39, 69, -34, -22, UP, TOP)
area("SERVANTS", -60, -38, -46, -41, 0, TOP)
area("CELLARUP", -12, 6, -40, -34, DEEP, 4)
area("STAIRS", -25, -10, -22, -7, 0, TOP)
area("CLOSET", 60, 73, -73, -66, UP, TOP)
area("SwitchHum", -37, -13, -42, -22, DEEP, -2, Quiet=.5, Flag="!dark_house")

# ===== 10. USES
use("rifle", 9.4, HILL + 1, 175.4, Verb="TAKE", Label="RIFLE", Reach=7)
use("van", 10.8, HILL + 3.4, 166, Verb="LOOK")
use("chain", 4, 3.6, 62.4, Verb="CUT", Hold=.9, Flag="gateCut", Reach=6)
use("kitchen", -44.6, 3.4, .9, Verb="OPEN", Flag="kitchenOpen", Reach=6)
use("cellar", -56, 3.4, -24, Verb="OPEN", Flag="cellarOpen", Reach=6)
use("switch", -25, DEEP + 4.8, -39.8, Verb="LIGHTS OFF", Hold=1.5, Flag="dark_house", Reach=6)
use("leverL", -26.2, DEEP + 5, -40, Verb="HOLD", Hold=1.5, Flag="leverL", Reach=6)
use("leverR", -23.8, DEEP + 5, -40, Verb="HOLD", Hold=1.5, Flag="leverR", Reach=6)
use("service", -25, 3.4, -36.4, Verb="OPEN", VerbOn="CLOSE", Flag="serviceOpen", Toggle=True, Reach=6, Always=True)
use("bolt", -25, 3.8, -6.6, Verb="OPEN", VerbOn="CLOSE", Flag="boltOpen", Toggle=True, Reach=6, Always=True)
use("table", 14.6, 3.1, -17, Verb="LOOK", Reach=6)
use("cards", -50.8, UP + 3.6, -31.6, Verb="SEARCH", Label="CARDS", Reach=6)
use("longdoor", -26, UP + 3.6, -53, Verb="OPEN", Flag="longOpen", Reach=6)
use("studydoor", 35, UP + 3.6, -53, Verb="OPEN", Flag="studyOpen", Reach=6)
use("hand", 63.6, UP + 3.4, -51, Verb="HOLD OUT", Reach=9)
use("phone", 61.4, UP + 3.6, -48.4, Verb="ANSWER", Reach=9)
use("S1", -42.4, 4.4, -.4, Verb="READ")  # hangs inside, beside the kitchen door
use("S2", -59, UP + 2.4, -60.4, Verb="READ")  # lies under the alarm clock on his night table
use("photo6", -51.6, UP + 3.4, -32.6, Verb="TAKE", Photo="photo6", Need="cardsRead", Reach=6)  # Marco's card, on top once the box is read

# ===== 11. PATHS
L["paths"].append(dict(n="drive", attr=dict(Speed=18, Stop=True), points=[[-104, 3, 100], [-40, 3, 100], [30, 3, 100], [50, 3, 97], [52, 1.5, 78], [52, .1, 50], [48, .1, 32], [36, .1, 27]]))
L["start"] = [6.5, HILL + .1, 172, 0, HILL, 100]


# ===== 12. THE LIGHT TABLE ===== src/shared/Look/Map_M6.lua, same form as AlleyData. A box of a zone may carry y0, y1 behind the four numbers: here rooms lie over each other
def lua(v, d=0):
    t = "\t" * d
    if isinstance(v, bool):
        return "true" if v else "false"
    if isinstance(v, (int, float)):
        return f"{v:g}" if isinstance(v, float) else str(v)
    if isinstance(v, str):
        return json.dumps(v)
    if isinstance(v, dict):
        return "{\n" + "".join(f"{t}\t{k} = {lua(x, d + 1)},\n" for k, x in v.items() if x is not None) + t + "}"
    if v and any(isinstance(x, (list, tuple, dict)) for x in v):
        return "{\n" + "".join(f"{t}\t{lua(x, d + 1)},\n" for x in v) + t + "}"
    return "{ " + ", ".join(lua(x) for x in v) + " }"


def look():
    A = {a["n"]: a["b"] for a in L["areas"]}
    zones = {  # which lamps burn where, the most important first
        "Hill": ["Road2", "Road1", "Gate1", "Porch1", "Back1"],
        "Ditch": ["Road2", "Gate1", "Porch1", "Road1"],
        "Garden": ["Porch1", "Back1", "Gate1", "Road1", "Kit1"],
        "Kitchen": ["Kit1", "Kit2", "Down1", "Back1", "Boot1"],
        "Down": ["Down1", "Cell2", "Kit1", "Cell1"],
        "Cellar": ["Cell1", "Cell2", "ExitLamp", "Cell3"],
        "CellarUp": ["Cell3", "ExitLamp", "SkyHall", "Hall1", "Hall3"],
        "Hall": ["SkyHall", "Hall1", "Hall2", "Hall3", "Boot1"],
        "Boot": ["Boot1", "Hall2", "Kit2", "SkyHall"],
        "Servants": ["Boot1", "Room3", "SkyWest"],
        "Corridor": ["SkyFloor", "Up1", "Up2", "Up3", "SkyWest", "Card1", "L1", "SkyHall"],
        "RoomsS": ["Card1", "SkyWest", "SkyFloor", "Room1", "Room2", "Up1"],
        "RoomsN": ["SkyWest", "Room3", "Room4", "Up3", "SkyFloor"],
        "Long": ["L1", "L2", "L3", "L4", "SkyLongA", "SkyLongB", "SkyStudy", "Up3", "Study1"],
        "Study": ["SkyStudy", "Study1", "L4", "SkyLongB"],
        "Balcony": ["SkyStudy", "Study1", "Porch1"],
    }
    boxes = []
    for zone, names in (("Cellar", ["CELLAR"]), ("CellarUp", ["CELLARUP"]), ("Down", ["CELLARWAY"]), ("Servants", ["SERVANTS"]), ("Kitchen", ["KITCHEN"]), ("Boot", ["BOOTROOM"]), ("Hall", ["HALLM"]), ("Corridor", ["FLOOR1"]), ("RoomsS", ["ROOM1", "ROOM2"]),
                        ("RoomsN", ["ROOM3", "ROOM4"]), ("Long", ["LONGROOM"]), ("Study", ["STUDY", "CLOSET"]), ("Balcony", ["BALCONY"]), ("Garden", ["GARDEN"]), ("Ditch", ["DITCH"]), ("Hill", ["CUT", "HILL"])):
        for n in names:
            b = A[n]
            boxes.append([zone, b[0] - .5, b[1] + .5, b[4] - .5, b[5] + .5, b[2] - .5, b[3] + (12 if n == "HALLM" else 1.5)])
    dry = [[n, *A[a][:2], *A[a][4:], A[a][2], "dry"] for n, a in (("Kitchen", "KITCHEN"), ("Hall", "HALLM"), ("Boot", "BOOTROOM"), ("Cellar", "CELLAR"), ("Floor1", "FLOOR1"), ("Long", "LONGROOM"), ("Study", "STUDY"))]
    return {
        "rain": 1,
        "ground": dry + [["Balcony", 39, 69, -34, -22, UP, "concrete"], ["Porch", -4, 12, 1, 8, 0, "slab"], ["Garden", -61, 29, 1, 62, 0, "asphalt"], ["Road", -110, 56, 92, 108, 3, "asphalt"], ["Ditch", 0, 8, 78, 140, DITCH, "concrete"], ["Hill", -25, 110, 150, 215, HILL, "asphalt"]],
        "ramps": [["DitchSteps", 0, 8, 78, 67, DITCH, 0], ["CutA", -33, -25, 140, 178, 9.1, HILL]],
        "zoneBoxes": boxes, "zones": zones, "first": "Hill",
        "lamps": [{k: v for k, v in l.items() if v is not None and k != "body"} for l in L["lamps"]],
        "glints": [["Road2", 15.4, 14.6, 1.6, 7, .8, "Glint"], ["Porch1", 12.4, 11.8, 1, 7, .9, "Glint"], ["Back1", 9.1, 8.6, .9, 7, .8, "Glint"], ["Gate1", 9.9, 9.4, .9, 6, .7, "Glint"]],
        "covers": [["House", -61, 26, -13, ROOF, -71, 1], ["Wing", 26, 73, -13, ROOF, -66, -34], ["Closet", 59, 74, 0, ROOF, -74, -66], ["BackDoor", -50.5, -41.5, 0, 8.6, 1, 4], ["Bridge", 0, 8, DITCH, 2, 92, 108], ["UnderBalcony", 38, 70, 0, UP - 1, -34, -21]],
        "curtains": [["Bridge", 0, 8, DITCH, 2, 91.6, 91.6], ["Bridge", 0, 8, DITCH, 2, 108.4, 108.4], ["Wing", 50, 58, UP, UP + 10, -33.6, -33.6]],
        "steam": [],
        "tour": [["P1_hill", True], ["P2_garden", True], ["P4_hall", True], ["P6_long", False], ["P7_study", False]],
        "cams": CAMS,
    }


CAMS = {
    "P1_hill": dict(pos=[0, HILL + 4.5, 155], look=[4, 14, 0]), "P2_garden": dict(pos=[4, 4.5, 59], look=[-4, 9, 0]), "P3_kitchen": dict(pos=[-31, 4.5, -4], look=[-58, 3, -22]), "P4_hall": dict(pos=[8, 4.5, -37], look=[-14, 7, -8]),
    "P5_corridor": dict(pos=[-32, UP + 4.5, -4], look=[-32, UP + 3.6, -60]), "P6_long": dict(pos=[-23, UP + 4.5, -53], look=[34, UP + 4, -54]), "P7_study": dict(pos=[38, UP + 4.5, -55], look=[66, UP + 3, -48]), "P8_balcony": dict(pos=[41, UP + 4.5, -24], look=[66, UP + 3, -30]),
    "P9_ditch": dict(pos=[4, DITCH + 4.5, 126], look=[4, 6, 60]), "P10_cellar": dict(pos=[-35, DEEP + 4.5, -27], look=[-22, DEEP + 4, -42]), "P11_cards": dict(pos=[-41, UP + 4.5, -23], look=[-56, UP + 2.5, -33]), "P12_hallstairs": dict(pos=[17, 4.5, -4], look=[-18, 8, -22]),
}

if __name__ == "__main__":
    import dress
    dress.run(L)
    OUT.write_text("{\n" + ",\n".join(f'"{k}":' + ("[\n" + ",\n".join(json.dumps(r, separators=(",", ":")) for r in v) + "\n]" if isinstance(v, list) and v and isinstance(v[0], dict) else json.dumps(v)) for k, v in L.items()) + "\n}\n")
    LOOK = HERE.parents[1] / "src/shared/Look/Map_M6.lua"
    LOOK.parent.mkdir(exist_ok=True)
    LOOK.write_text("-- Vargo's mansion: light, rain, zones. Made by maps/Map_M6/layout.py, change it there. Studs, colours 0..255. zoneBoxes: name, x0, x1, z0, z1, y0, y1\nreturn " + lua(look()) + "\n")
    print("wrote", OUT.name, {k: len(v) for k, v in L.items()})
