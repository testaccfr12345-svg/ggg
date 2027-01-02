#!/usr/bin/env python3
"""writes layout.json: everything of Map_M4b that is a number. Change it here, run it, build again.
Van: middle on the ground at 0,0,0, its front looks along -z, you look out of its back along +z. The world flows from -z to +z.
A piece of street: begins at 0, runs along -z. u = studs along the middle line, x = to the right of it (seen in driving direction)."""
import json, math
from pathlib import Path

HERE = Path(__file__).parent
S = dict(road=16, kerb=17, walk=24.5, walkHeight=0.5, land=88)
P = {}


def piece(name, length, turn=0, kind="street", side=None):
    P[name] = dict(length=length, turn=turn, kind=kind, lamps=[], hits=[])
    if side:  # an open side street, 20 wide: a hunter can shoot out of it. u, left or right
        P[name]["side"] = side
    return P[name]


def bend(p, u):  # curvature at u, + = left
    t = u / p["length"]
    return math.radians(p["turn"]) * 6 * t * (1 - t) / p["length"]


def lamps(p, first, step=45, start=1, color=(255, 212, 164), bright=5):
    """street lamps on posts, left and right in turn: the light hangs 11 over the road at x 10.9. Every 45 studs one passes, at full speed that is a beat of 0.7 s"""
    u, side = first, start
    while u < p["length"]:
        p["lamps"].append(dict(u=u, x=side * 10.95, y=21.4, color=list(color), bright=bright, range=46, angle=95, post=True))
        u += step
        side = -side


# what stands in the pieces is made in make_meshes.py, here are only length, turn, side street and lamps
lamps(piece("Market", 180, side=[92, 1]), 24)
p = piece("Rail", 180, side=[142, 1])  # 34 studs without sky, green tubes
lamps(p, 20, 130)
p["lamps"] += [dict(u=u, x=0, y=13, color=[190, 255, 216], bright=3, range=32, angle=150) for u in (82, 99)]
p = piece("Salt", 180, side=[24, -1])
lamps(p, 30, 120)
p["lamps"].append(dict(u=96, x=-24, y=26, color=[206, 224, 255], bright=6, range=60, angle=120, aim=[0.55, -1, 0]))
lamps(piece("BendA", 168, 62), 18, 44)
lamps(piece("BendB", 168, -62), 24, 44, -1)
lamps(piece("Head", 60, kind="head"), 14, 90)
for i in range(1, 5):  # the bridge: cold lamps every 36 studs, between them it is really dark. The black car drives without lights, only under a lamp you see how near he is
    p = piece(f"Span{i}", 180, kind="bridge")
    for u in (18, 54, 90, 126, 162):
        p["lamps"].append(dict(u=u, x=0, y=18.2, color=[206, 224, 255], bright=5.2, range=42, angle=104, **({"dead": True} if i == 4 and u == 90 else {})))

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
        SeatDriver=[-1.62, 3.35, -3.6, -1.62, -40], SeatPassenger=[1.95, 3.35, -3.6, 1.95, -40], SeatMiddle=[-0.55, 3.35, -2.7, -0.55, -40],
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
    look=dict(ClockTime=10, Latitude=75, Brightness=0.55, BrightnessLow=0.2, AmbientLow=[86, 98, 120], ShiftTop=[190, 206, 240], Ambient=[74, 84, 102], OutdoorAmbient=[88, 102, 126], EnvDiffuse=0.25, EnvSpecular=1, Exposure=0.45, AtmoDensity=0.3, AtmoOffset=0, AtmoHaze=1.5, AtmoColor=[62, 74, 94], AtmoDecay=[42, 52, 68],
              CCContrast=0.07, CCBrightness=0.015, CCSaturation=0.02, CCTint=[250, 252, 255], BloomIntensity=0.6, BloomSize=20, BloomThreshold=1.1),
)
(HERE / "layout.json").write_text(json.dumps(D, indent=1))
