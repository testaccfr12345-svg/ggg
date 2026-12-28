#!/usr/bin/env python3
"""writes layout.json: everything of Map_M4b that is a number. Change it here, run it, build again.
Van: middle on the ground at 0,0,0, its front looks along -z, you look out of its back along +z. The world flows from -z to +z.
A piece of street: begins at 0, runs along -z. A box = [name, u, x, y0, wide, high, long, look, yaw]: u = studs along the middle line, x = to the right of it (seen in driving direction)."""
import json, math, random
from pathlib import Path

HERE = Path(__file__).parent
R = random.Random(23)
S = dict(road=16, kerb=17, walk=24.5, walkHeight=0.5, land=88)
P = {}


def piece(name, length, turn=0, kind="street", mesh=None):
    P[name] = dict(length=length, turn=turn, kind=kind, mesh=mesh, boxes=[], lamps=[], models=[], hits=[])
    return P[name]


def bend(p, u):  # curvature at u, + = left
    t = u / p["length"]
    return math.radians(p["turn"]) * 6 * t * (1 - t) / p["length"]


def houses(p, side, u0, u1, looks, tall=(19, 34), wide=(22, 38), gap=0.35, lit=0.6):
    """a row of house bodies, faces on the back edge of the pavement; the inside of a bend gets shorter, the outside longer"""
    u = u0
    n = 0
    while u < u1 - 8:
        x = side * S["walk"]
        k = max(0.45, 1 + bend(p, min(u + 12, p["length"])) * x)  # so many studs of house line on one stud of road
        w = R.uniform(*wide)
        if u + w / k > u1 or u1 - (u + w / k) < 9:
            w = (u1 - u) * k
        h, back, deep = round(R.uniform(*tall), 1), R.choice([0, 0, 0.5]), 20
        mid = u + w / k / 2
        look = looks[n % len(looks)]
        p["boxes"].append(["House", round(mid, 2), round(side * (S["walk"] + back + deep / 2), 2), 0, deep, h, round(w + (0.4 if p["turn"] else 0), 2), look, 0])
        for row in range(int((h - 8) // 10)):
            if R.random() < lit:
                off = R.uniform(-0.32, 0.32) * w
                p["boxes"].append(["Window", round(mid + off / k, 2), round(side * (S["walk"] + back + 0.02), 2), 12 + row * 10, 0.3, 4.6, 2.8, R.choice(["WarmWindow", "WarmWindow", "ColdWindow"]), 0])
        u += w / k
        n += 1
        if R.random() < gap:
            u += R.uniform(5, 8) / k


def opening(p, u, x):
    """an open side street, 20 wide: a hunter can shoot out of it"""
    p["side"] = [u, x]
    p["boxes"].append(["SideRoad", u, x * 56, -0.28, 64, 0.34, 17, "Asphalt", 0])
    p["boxes"].append(["SideEnd", u, x * 92, 0, 6, 22, 44, "BrickSoot", 0])


def lamps(p, first, step=45, start=1):
    """street lamps, left and right in turn. The light hangs 11 over the road at x 10.9"""
    u, side = first, start
    while u < p["length"]:
        p["models"].append(dict(model="StreetLamp", u=u, x=side * 18.4, y=S["walkHeight"], yaw=-90 * side))
        p["lamps"].append(dict(u=u, x=side * 10.95, y=21.5, color=[255, 206, 150], bright=5, range=46, angle=95))
        u += step
        side = -side


def wires(p, us):
    for u in us:
        p["boxes"].append(["Wire", u, 0, R.uniform(23, 26), 52, 0.12, 0.12, "Wire", R.uniform(-14, 14)])


A = [("BrickSoot"), ("Plaster"), ("BrickGrey")]
B = [("Plaster"), ("Plaster"), ("BrickSoot")]

# ---- MARKET: closed stalls under tin, strings of bulbs over the road. Nobody is there
p = piece("Market", 180, mesh="M4b_Straight")
houses(p, -1, 0, 180, A, tall=(20, 32)); houses(p, 1, 0, 82, B, tall=(18, 30), gap=0); houses(p, 1, 102, 180, B, tall=(18, 30), gap=0)
opening(p, 92, 1)
# the yellow awning of the square (Mission 3 at noon), folded for the night: the one thing here he knows
p["boxes"] += [["AwningFolded", 128, -23.4, 9.6, 1.6, 1.3, 26, "Yellow", 0], ["AwningArm", 117, -22.6, 8.9, 3.4, 0.2, 0.2, "Steel", 0], ["AwningArm", 139, -22.6, 8.9, 3.4, 0.2, 0.2, "Steel", 0]]
lamps(p, 24)
wires(p, [40, 140])
for i, (u, side) in enumerate([(34, 1), (56, -1), (72, 1), (90, -1), (124, 1), (160, -1)]):
    p["boxes"].append(["StallRoof", u, side * 20.6, 8.2, 7.6, 0.25, 15, "Tin", 0])
    p["boxes"].append(["StallTable", u, side * 21.4, 0.5, 3.2, 3.1, 13, "Tarp" + "AB"[i % 2], 0])
for u in (56, 108, 156):
    p["boxes"].append(["BulbLine", u, 0, 15.6, 41, 0.1, 0.1, "Wire", 0])
    for x in (-13, -5, 4, 12):
        p["boxes"].append(["Bulb", u, x, 15.0, 0.6, 0.6, 0.6, "Bulb", 0])

# ---- RAIL: the freight line crosses the road. 34 studs without sky, green tubes, then the street again
p = piece("Rail", 180, mesh="M4b_Straight")
houses(p, -1, 0, 70, A, gap=0); houses(p, 1, 0, 70, B, gap=0); houses(p, -1, 110, 180, B, gap=0); houses(p, 1, 110, 132, A, gap=0); houses(p, 1, 152, 180, A, gap=0)
opening(p, 142, 1)
p["boxes"] += [["RailDeck", 90, 0, 15.4, 150, 3.4, 34, "Steel", 0], ["RailWall", 90, -21, 0.4, 7.4, 15.2, 34, "Concrete", 0], ["RailWall", 90, 21, 0.4, 7.4, 15.2, 34, "Concrete", 0],
               ["RailEdge", 72.6, 0, 17.6, 150, 3.4, 0.6, "Steel", 0], ["RailEdge", 107.4, 0, 17.6, 150, 3.4, 0.6, "Steel", 0], ["Wagon", 90, -40, 19.4, 40, 10, 9.5, "Rust", 0], ["Wagon", 90, 4, 19.4, 40, 10, 9.5, "Tin", 0],
               ["RailBank", 90, -62, 0, 74, 15.4, 30, "Dirt", 0], ["RailBank", 90, 62, 0, 74, 15.4, 30, "Dirt", 0]]
for u in (78, 90, 102):
    for side in (-1, 1):
        p["boxes"].append(["Tube", u, side * 17.1, 11.6, 0.3, 0.35, 4.2, "TubeLight", 0])
p["lamps"] += [dict(u=84, x=0, y=15, color=[206, 255, 226], bright=3, range=30, angle=140), dict(u=98, x=0, y=15, color=[206, 255, 226], bright=3, range=30, angle=140)]
lamps(p, 20, 130)
wires(p, [44, 150])

# ---- SALT: the yard where the salt of the docks lies: pale heaps behind a fence, a belt, a cold flood lamp
p = piece("Salt", 180, mesh="M4b_Straight")
houses(p, 1, 0, 52, A, gap=0); houses(p, 1, 140, 180, B, gap=0); houses(p, -1, 0, 14, B, gap=0, wide=(14, 14)); houses(p, -1, 34, 52, B, gap=0, wide=(18, 18))
opening(p, 24, -1)
for a, b, side in ((52, 180, -1), (52, 140, 1)):
    p["boxes"].append(["Fence", (a + b) / 2, side * 24.6, 0.5, 0.12, 8.5, b - a, "Mesh", 0])
    n = round((b - a) / 14)
    for i in range(0, n + 1, 2):
        p["boxes"].append(["Post", a + (b - a) * i / n, side * 24.7, 0.4, 0.4, 9.4, 0.4, "Steel", 0])
p["models"] += [dict(model="M4b_Heaps/HeapA", u=74, x=-52, y=0.2), dict(model="M4b_Heaps/HeapB", u=118, x=-46, y=0.2, yaw=40), dict(model="M4b_Heaps/HeapA", u=158, x=-56, y=0.2, yaw=120), dict(model="M4b_Heaps/HeapB", u=78, x=46, y=0.2, yaw=200), dict(model="M4b_Heaps/HeapA", u=114, x=54, y=0.2, yaw=70)]
p["boxes"] += [["Shed", 110, -84, 0, 24, 19, 96, "Tin", 0], ["Belt", 74, -66, 17, 34, 1.4, 3, "Steel", 0], ["BeltLeg", 74, -52, 0, 1, 17, 2, "Steel", 0], ["Shed", 96, 82, 0, 20, 15, 70, "Tin", 0],
               ["FloodPole", 96, -27, 0, 0.9, 27, 0.9, "Steel", 0], ["FloodHead", 96, -26.4, 26.4, 1, 1.8, 4, "ColdLamp", 0]]
p["lamps"].append(dict(u=96, x=-24, y=26, color=[206, 224, 255], bright=5, range=60, angle=120, aim=[0.55, -1, 0]))
lamps(p, 30, 120)
wires(p, [28, 160])

# ---- BEND A (left): on its outside the blind wall of the old cinema, the biggest thing of the whole way. You see it square on while the van turns away from it
p = piece("BendA", 168, 62, mesh="M4b_Bend")
houses(p, -1, 0, 168, A, tall=(17, 26), wide=(18, 26), gap=0); houses(p, 1, 0, 50, B, gap=0); houses(p, 1, 122, 168, A, gap=0)
p["boxes"] += [["Cinema", 86, 45, 0, 34, 41, 78, "Plaster", 0], ["CinemaRoof", 86, 24.2, 11.4, 9, 1.6, 44, "Steel", 0], ["CinemaFin", 86, 26.4, 14, 3.6, 30, 3, "Rust", 0], ["CinemaLine", 86, 19.8, 11.9, 0.3, 0.5, 43, "RedNeon", 0],
               ["CinemaDoors", 86, 28.1, 0.5, 0.4, 9.6, 30, "Dark", 0]]
lamps(p, 18, 44)
wires(p, [60, 130])

# ---- BEND B (right): houses climb a hill on the outside, three terraces one above the other with lit windows
p = piece("BendB", 168, -62, mesh="M4b_BendR")
houses(p, 1, 0, 168, B, tall=(16, 24), wide=(18, 26), gap=0); houses(p, -1, 0, 42, A, gap=0); houses(p, -1, 128, 168, B, gap=0)
for i, (x, h, w) in enumerate([(-34, 13, 92), (-48, 25, 104), (-64, 38, 112)]):
    p["boxes"].append(["Terrace", 85, x, 0, 18, h, w, ["Concrete", "Plaster", "BrickGrey"][i], 0])
    for j in range(3):
        p["boxes"].append(["Window", 85 + (j - 1) * [17, 21, 24][i] + i * 3, x + 9.02, h - 6.2, 0.3, 3.8, 3.4, ["WarmWindow", "ColdWindow", "WarmWindow"][(i + j) % 3], 0])
lamps(p, 24, 44, -1)
wires(p, [40, 112])

# ---- HEAD: the last ground before the water, two stone towers carry the first beam
p = piece("Head", 60, kind="head", mesh="M4b_Head")
p["boxes"] += [["Tower", 48, -21.5, 0, 7, 28, 14, "Concrete", 0], ["Tower", 48, 21.5, 0, 7, 28, 14, "Concrete", 0], ["TowerBeam", 48, 0, 22, 36, 5, 5, "Steel", 0], ["Limit", 45.3, 0, 23.2, 9, 2.4, 0.3, "WarmWindow", 0], ["Bank", 58, -56, -14, 62, 14, 4, "Concrete", 0], ["Bank", 58, 56, -14, 62, 14, 4, "Concrete", 0], ["Bank", 59, 0, -14, 50, 13.6, 2, "Concrete", 0]]
lamps(p, 14, 90)

# ---- SPAN 1..4: the bridge, always the same as bridges are
for i in range(1, 5):
    p = piece(f"Span{i}", 180, kind="bridge", mesh="M4b_Span")
    for j, u in enumerate((27, 63, 117, 153)):
        p["boxes"].append(["Cage", u, 0, 18.6, 1.6, 0.7, 1.6, "ColdLamp", 0])
        p["lamps"].append(dict(u=u, x=0, y=18.4, color=[214, 228, 255], bright=4.4, range=44, angle=110))
    for u in (18, 162):
        for side in (-1, 1):
            p["boxes"].append(["Pier", u, side * 13, -16, 5, 13.6, 5, "Concrete", 0])

for name, p in P.items():  # what stops a bullet beside the road (moves with the piece, nothing to see)
    if p["kind"] == "bridge":
        p["hits"] = [["Metal", p["length"] / 2, s * 18.5, 0, 1.4, 22, p["length"]] for s in (-1, 1)]
    elif p["turn"]:
        for s in (-1, 1):
            for i in range(4):
                u = p["length"] * (i + 0.5) / 4
                p["hits"].append(["Brick", round(u, 1), s * 25.5, 0, 2, 26, round(p["length"] / 4 * (1 + bend(p, u) * s * 25) + 2, 1)])
    else:
        p["hits"] = [["Brick", p["length"] / 2, s * 25.5, 0, 2, 26, p["length"]] for s in (-1, 1)]

FLOOR = 2.35
D = dict(
    section=S,
    pieces=P,
    loop=dict(  # what StreetLoop reads (attributes of the map)
        Streets="Market BendA Rail BendB Salt", Bridge="Span1 Span2 Span3 Span4", Head="Head",
        Behind=330, Ahead=130,  # so many studs of street exist behind and before the van
        StartStreets="BendB Salt Market", StartAt=80, StartBridge="Span1 Span2 Span3", StartBridgeAt=90),
    cars=dict(  # lane = x behind the van, gap = air between his nose and your bumper
        Car1=dict(model="Sedan", tint=[150, 156, 164], lane=-6.5, near=22, far=46, park=[-30, 0, 120], nose=7.6),
        Car2=dict(model="Sedan", tint=[196, 176, 150], lane=6.5, near=26, far=58, park=[30, 0, 120], nose=7.6),
        Black=dict(model="BlackCar", tint=None, lane=0, near=30, far=66, park=[0, 0, 150], nose=8.0, dark=True)),
    # name: x, y of the ground, z, looks at x, z, attributes
    marks=dict(
        PlayerStart=[0, FLOOR, 4.6, 0, 40], VAN=[0, FLOOR, 4.6, 0, 40], Gunner=[0, FLOOR, 6.0, 0, 40], BRIDGE=[0, FLOOR, 5.6, 0, 40], GunnerDeep=[0, FLOOR, 2.0, 0, 40],
        Strap=[0.7, FLOOR, 5.4, 0, 40], VanIn=[0, FLOOR, 7.6, 0, -10], VanMiddle=[0, FLOOR, 0.6, 0, 40],
        SeatDriver=[-1.62, 3.35, -3.6, -1.62, -40], SeatPassenger=[1.62, 3.35, -3.6, 1.62, -40], SeatMiddle=[0, 3.35, -3.6, 0, -40],
        VanDriver=[-1.62, 3.35, -3.6, -1.62, -40], SitFloor=[2.1, FLOOR, 0.6, -5, 3.0], RoadCar1=[-6.5, 0, 58, 0, 0], RoadCar2=[60, 0, 48, 0, 48], RoadBlack=[0, 0, 87, 0, 0],
        BenchL=[-2.3, 3.95, 1.4, 5, 1.4], BenchL2=[-2.3, 3.95, 5.2, 5, 12], BenchR=[2.3, 3.95, 5.0, -5, 5.0], BenchR2=[2.3, 3.95, 3.6, -5, 3.6],
        LaneNearL=[-6.5, 0, 35, 0, 0], LaneNearR=[6.5, 0, 35, 0, 0], LaneMidL=[-6.5, 0, 62, 0, 0], LaneMidR=[6.5, 0, 62, 0, 0], LaneFar=[0, 0, 87, 0, 0], RamAt=[0, 0, 17.3, 0, 0], FallBack1=[-13, 0, 120, 0, 0], FallBack2=[13, 0, 130, 0, 0], BlackStops=[3, 0, 90, 20, 95],
        CamBehind=[4, 5, 44, 0, 0], CamRoad=[-9, 1.2, 26, 0, 0], CamRam=[12, 4, 22, 0, 10], CamCab=[0, 6.3, -7.0, 0, 0], CamSide=[-15, 5, 4, 0, 2], CamBridge=[0, 16, 62, 0, 0], CamInside=[1.1, 7.4, -1.4, -0.6, 9]),
    seatMarks=["VanDriver", "SeatDriver", "SeatPassenger", "SeatMiddle", "BenchL", "BenchL2", "BenchR", "BenchR2"],
    walk=["PlayerStart", "VAN", "Gunner", "BRIDGE", "GunnerDeep", "Strap", "VanIn", "VanMiddle", "SitFloor"],  # what a man can walk to; the others are seats, lanes and cameras
    areas=dict(VAN=[-3, 3, FLOOR, 8.2, -2.2, 8.6], REAR=[-3, 3, FLOOR, 8.2, 4.4, 8.6], CAB=[-3, 3, 2.3, 8.2, -6, -2.4]),
    uses=dict(
        doors=dict(at=[0, 5.2, 8.5], Verb="PULL", Flag="loop_shut", Reach=7, Hold=0.7),
        strap=dict(at=[2.5, 6.6, 5.8], Verb="HOLD", Again=True, Reach=7),
        capfloor=dict(at=[1.3, 2.6, 2.0], Verb="PICK UP", Reach=8),
        window=dict(at=[0, 5.7, -2.1], Verb="KNOCK", Again=True, Reach=6)),
    paths=dict(LaneL=[[-6.5, 0, 87], [-6.5, 0, 62], [-6.5, 0, 35]], LaneR=[[6.5, 0, 87], [6.5, 0, 62], [6.5, 0, 35]], Ram=[[0, 0, 87], [0, 0, 47], [0, 0, 17.3]]),
    look=dict(ClockTime=10, Latitude=75, Brightness=0.3, ShiftTop=[190, 206, 240], Ambient=[60, 70, 88], OutdoorAmbient=[70, 82, 104], EnvDiffuse=0.2, EnvSpecular=1, Exposure=0.25, AtmoDensity=0.42, AtmoOffset=0, AtmoHaze=1.9, AtmoColor=[56, 66, 84], AtmoDecay=[38, 46, 60],
              CCContrast=0.05, CCBrightness=0.01, CCSaturation=-0.04, CCTint=[248, 251, 255], BloomIntensity=0.5, BloomSize=18, BloomThreshold=1.2),
)
(HERE / "layout.json").write_text(json.dumps(D, indent=1))
print({n: len(p["boxes"]) + 3 * sum(m["model"] == "StreetLamp" for m in p["models"]) + sum(m["model"] != "StreetLamp" for m in p["models"]) + 4 + len(p["hits"]) for n, p in P.items()}, "parts per piece")
