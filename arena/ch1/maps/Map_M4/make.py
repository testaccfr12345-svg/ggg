#!/usr/bin/env python3
"""Map_M4, the parking garage of Mission 4. ALL numbers of the map stand here and nowhere else.
python3 make.py  writes layout.json (read by build/53_map_m4.lua), src/shared/Look/Map_M4.lua (light, for Graphics and the brains), top.png and the tables of README.md (between the two lines AUTO)

Axes: y 0 = floor of the deck, street y 15. You walk in towards +z, +x is on your LEFT. 10 studs = 3 m."""
import json, math
from pathlib import Path
HERE = Path(__file__).resolve().parent; CH1 = HERE.parents[1]

# ------------------------------------------------------------ the numbers everything hangs on
BEAM = 10.0    # under side of the beams: a finished pillar (10 high) ends exactly there
CEIL = 11.2    # under side of the slab between the beams. 10 + 1.2: the 12 of the story to the eye, the 10 of the kit for the hand
STREET = 15.0  # three finished ramps of 5
X0, X1, Z1 = -45, 45, 110             # deck
PX, PZ = (-27, -9, 9, 27), (14, 41, 68, 95)   # 16 pillars
RX0, RX1, RZ0, RZ1 = -28, -8, -70, -10        # slope: 60 long, 15 down. Then 10 flat to the deck
LANE = -14                            # cars x -28..-14, people x -14..-8
LOW = 3.2                             # low cover
LAMP_Y = 9.2                          # light of a tube under a beam (TubeLampCeil: ceiling 0.8 over the light; TubeLampGarage: 0.42 -> 9.58)


def ground(x, z):
    if 45 < x < 57: return 0
    if z >= RZ1: return 0
    if z > RZ0: return round(STREET * (RZ1 - z) / (RZ1 - RZ0), 3)
    return STREET if z > -106 else STREET - .6


boxes, slopes, walls, bars, marks, areas, uses, paths, lamps, cars = [], [], [], [], {}, [], [], {}, [], []


def box(name, x0, x1, y0, y1, z0, z1, look='wall', folder='Buildings', **o):
    assert x1 > x0 and y1 > y0 and z1 > z0, name
    boxes.append(dict(name=name, at=[x0, x1, y0, y1, z0, z1], look=look, folder=folder, **o))


# ------------------------------------------------------------ street, in the rain
box('Walk', -60, 40, 14, 15, -106, -96, 'slab', 'Ground')
box('Road', -60, 40, 13.4, 14.4, -130, -106, 'asphalt', 'Ground')
box('WalkFar', -43, 40, 14, 15, -140, -130, 'slab', 'Ground')
box('FrontR', -60, -28, 14, 46, -96, -95, 'plaster'); box('FrontL', 0, 40, 14, 46, -96, -95, 'plaster'); box('FrontOver', -28, 0, 26, 46, -96, -95, 'plaster')
box('Lintel', -28, 0, 25, 26.6, -96.6, -96, 'steel')
box('FarSide', -43, 40, 14, 48, -141, -140, 'brick'); box('SideRoad', -60, -43, 13.4, 14.4, -215, -130, 'asphalt', 'Ground'); box('SideRoadR', -61, -60, 13, 44, -215, -141, 'brick'); box('SideRoadL', -43, -42, 13, 48, -215, -141, 'brick'); box('SideRoadEnd', -61, -42, 13, 40, -216, -215, 'dark'); box('EndR', -61, -60, 13, 40, -141, -95, 'dark'); box('EndL', 40, 41, 13, 40, -141, -95, 'dark')
# ------------------------------------------------------------ entrance and booth (14 x 12)
box('Entrance', -28, 0, 14, 15, -96, RZ0, 'floorwet', 'Ground')
box('EntranceR', -29, -28, 14, 27, -95, RZ0, 'wall'); box('EntranceL', 0, 1, 14, 27, -95, RZ0, 'wall')
box('EntranceRoof', -29, 1, 26, 27, -96, RZ0, 'ceil', 'Buildings')
box('EntranceEnd', RX1, 1, 14, 27, RZ0, RZ0 + 1, 'wall')
B0, B1, B2, B3, BT = -14, 0, -88, -76, 24.0
box('BoothFloor', B0, B1, 15, 15.06, B2, B3, 'lino', 'Ground')
for n, a in dict(BoothFrontA=(-14, -12, 15, BT, B2, B2 + .5), BoothFrontSill=(-12, -6, 15, 18.2, B2, B2 + .5), BoothFrontTop=(-12, -6, 23, BT, B2, B2 + .5), BoothFrontB=(-6, -5, 15, BT, B2, B2 + .5),
                 BoothFrontOver=(-5, 0, 22.5, BT, B2, B2 + .5),
                 BoothLaneA=(-14, -13.5, 15, BT, B2 + .5, -86), BoothLaneSill=(-14, -13.5, 15, 18.2, -86, -79), BoothLaneTop=(-14, -13.5, 23, BT, -86, -79), BoothLaneB=(-14, -13.5, 15, BT, -79, B3 - .5),
                 BoothBackA=(-14, -10.3, 15, BT, B3 - .5, B3), BoothBackSill=(-10.3, -4.3, 15, 18.2, B3 - .5, B3), BoothBackTop=(-10.3, -4.3, 23, BT, B3 - .5, B3), BoothBackB=(-4.3, 0, 15, BT, B3 - .5, B3)).items(): box(n, *a, 'booth')
box('BoothRoof', B0, B1, BT, BT + .5, B2, B3, 'ceil')
# ------------------------------------------------------------ the ramp (20 x 70): cars left, people behind the low wall
slopes += [dict(name='RampLane', x0=RX0, x1=LANE, z0=RZ0, z1=RZ1, y0=0, y1=STREET, look='rampwet'), dict(name='RampPath', x0=LANE, x1=RX1, z0=RZ0, z1=RZ1, y0=0, y1=STREET, look='path')]
box('RampBed', RX0, RX1, -1, 0, RZ0, RZ1, 'wall', 'Ground'); box('RampFoot', RX0, RX1, -1, 0, RZ1, 0, 'rampwet', 'Ground')
box('RampWallR', RX0 - 1, RX0, -1, 27, RZ0, 0, 'wall'); box('RampWallL', RX1, RX1 + 1, -1, 27, RZ0, 0, 'wall')
SL = math.atan2(STREET, RZ1 - RZ0)
tilt = lambda name, x0, x1, up, thick, z0, z1, look, folder: boxes.append(dict(name=name, look=look, folder=folder, tilt=[(x0 + x1) / 2, ground(0, (z0 + z1) / 2) + up, (z0 + z1) / 2, x1 - x0, thick, (z1 - z0) / math.cos(SL), SL]))
tilt('RampRoof', RX0 - 1, RX1 + 1, 11.7, 1, RZ0, RZ1, 'ceil', 'Buildings')
tilt('RampRail', LANE - .2, LANE + .2, 1.45, 3.1, -64, -16, 'band', 'Buildings')
box('RampFootRoof', RX0 - 1, RX1 + 1, CEIL, CEIL + 1, RZ1, 0, 'ceil')
# ------------------------------------------------------------ the deck (90 x 110)
box('Deck', X0 - 1, X1 + 1, -1, 0, 0, Z1 + 1, 'floor', 'Ground')
box('WallN_R', X0 - 1, RX0, 0, CEIL, -1, 0, 'wall'); box('WallN_L', RX1, X1 + 1, 0, CEIL, -1, 0, 'wall')
box('WallW', X0 - 1, X0, 0, CEIL, 0, Z1, 'wall'); box('WallS', X0 - 1, X1 + 1, 0, CEIL, Z1, Z1 + 1, 'wall')
DOORS = ((36, 41), (69, 74)); z = 0
for i, (a, b) in enumerate(DOORS + ((Z1, Z1),)):
    box('WallE', X1, X1 + 1, 0, CEIL, z, a, 'wall'); z = b
    if b < Z1: box('WallEOver', X1, X1 + 1, 7.6, CEIL, a, b, 'wall')
SX, SZ = 33, 84                       # stair shaft: x 33..45, z 84..110
box('Slab', X0 - 1, SX, CEIL, CEIL + 1, -1, Z1 + 1, 'ceil'); box('SlabE', SX, 57, CEIL, CEIL + 1, -1, SZ, 'ceil')
for z in PZ: box('Beam', X0, SX if z > SZ else X1, BEAM, CEIL, z - 1.1, z + 1.1, 'wall', solid=False)
for x in PX:
    for z in PZ: box('Pillar', x - 1.17, x + 1.17, 0, BEAM, z - 1.17, z + 1.17, 'pillar', kit='GaragePillar', number=PX.index(x) * 4 + PZ.index(z) + 1)
# green dado: the one colour of this place, it belongs to its tubes
for n, a in dict(N1=(X0, RX0, 0, .06), N2=(RX1, X1, 0, .06), S1=(X0, SX, Z1 - .06, Z1), W1=(X0, X0 + .06, 0, Z1)).items(): box('Band' + n, a[0], a[1], 0, 3.4, a[2], a[3], 'band', 'Props', solid=False)
for a, b in ((0, 36), (41, 69), (74, SZ)): box('BandE', X1 - .06, X1, 0, 3.4, a, b, 'band', 'Props', solid=False)
# low walls (GarageWall 10 long; the kit is 3.6 high: sink it by 0.4)
for i, (x0, x1, z0, z1, kit) in enumerate(((-7.9, 2.1, 40.65, 41.35, 'GarageWall'), (-2.1, 7.9, 67.65, 68.35, 'GarageWall'), (-27.35, -26.65, 21, 31, 'GarageWall'), (-27.35, -26.65, 76, 86, 'GarageWall'))):
    box('LowWall', x0, x1, 0, LOW, z0, z1, 'wall', 'Props', kit=kit, see=1)
# what a garage has to hide behind, each once: model, x, z, yaw, scale
COVERS = (('GarStops', -22, 44, 12), ('GarCart', -13, 61, -8), ('GarTyres', 21, 40, 6), ('GarCage', 14, 60, 166), ('GarPay', 19, 77, 90), ('RoadBarrier', -2, 7, 90, .86), ('PalletStack', -33, 46, 10, .86), ('GarCompressor', -34, 82, 174), ('GarSand', 31.5, 76, 8))
LIFT = (37.2, 47.6)                    # the broken lift, long along x, its pump at the wall
# small things: model, x, y, z, yaw, scale. Two men have waited since ten: a chair, a flask, the paper
SMALL = (('GarChair', 14.9, 0, 15.2, 200), ('It_Flask', 15.9, 0, 16.6, 20), ('It_Mug', 13.9, 0, 17.4, 70), ('GarChair', 14.3, 0, 95.6, 150), ('It_Flask', 15.4, 0, 94.6, 0), ('GarGloves', -13.3, 3.02, 61.2, 30),
         ('GarTubes', -9.4, 0, 38.2, 4), ('GarBucket', 12, 0, 34, 0), ('GarBucket', -31, 0, 90, 50), ('GarCone', 30.2, 0, 43.8, 10), ('GarCone', 30.4, 0, 51.2, 60), ('GarCone', 24.6, 0, 10.4, 0), ('GarCone', 41, 0, 14.6, 30), ('GarCone', 32.4, 0, 21.8, 75),
         ('GarDolly', 33.4, 0, 16.2, 12), ('GarDolly', 31.2, 0, 20.6, 74), ('GarDolly', 39.6, 0, 18.9, 95), ('GarDolly', -40.3, 0, 59.8, 90), ('GarDolly', -42.6, 0, 59.8, 90), ('GarExt', -9, .9, 42.17, 0), ('GarExt', 27, .9, 69.17, 0), ('GarExt', -27, .9, 15.17, 0), ('GarExt', 9, .9, 93.83, 180), ('GarHose', 45, 5.2, 33, -90), ('GarHose', -28, 20.2, -72.6, 90),
         ('Cartons', 41.5, 0, 81.2, 200), ('Pallet', -41.6, 0, 88.6, 86), ('Pallet', -41.3, .48, 88.4, 92), ('Drum', -43.2, 0, 93.6, 0), ('Drum', -43.4, 0, 95.6, 40), ('Drum', -41.5, 0, 94.8, 110), ('TrashBag', 43.4, 0, 11.2, 0), ('TrashBag', 42, 0, 11.9, 80), ('TrashCan', -26, 0, 1.4, 0), ('Hd_ToolBox', 42.6, 0, 43.2, 30), ('GarTubes', 53, 0, 13, 88), ('GarCone', 54.6, 0, 9, 0), ('GarCone', 54.6, .22, 9, 20), ('GarCone', 54.6, .44, 9, 50))
# ------------------------------------------------------------ service passage behind the long wall: the second way round
box('SvcFloor', 46, 56, -1, 0, 3, 77, 'floor', 'Ground'); box('SvcE', 56, 57, -1, CEIL, 3, 77, 'wall'); box('SvcN', 46, 57, -1, CEIL, 2, 3, 'wall'); box('SvcS', 46, 57, -1, CEIL, 77, 78, 'wall')
box('SvcCutA', 46, 48.5, 0, CEIL, 18, 19, 'wall'); box('SvcCutB', 53.5, 56, 0, CEIL, 18, 19, 'wall'); box('SvcCutOver', 48.5, 53.5, 7.6, CEIL, 18, 19, 'wall')
box('FanHouse', 51.2, 56, 0, 8.4, 48, 62, 'steel', 'Props'); 
# the big fan in the end wall: model GarageFan, build step
# ------------------------------------------------------------ exit stair: up along the wall, landing, back up to a door at street level
stairs = [dict(x0=33.5, x1=39.2, zLow=90, zHigh=104, y0=0, y1=7.5, base=0, steps=11), dict(x0=39.8, x1=45, zLow=104, zHigh=90, y0=7.5, y1=15, base=0, steps=11)]
box('StairLanding', 33.5, 45, 0, 7.5, 104, 110, 'stair', 'Ground'); box('StairMid', 39.2, 39.8, 0, 15, 90, 104, 'wall')
box('StairTop', SX, 45, 14, 15, 74, 90, 'stair', 'Ground')
box('ShaftW', SX - 1, SX, CEIL, 26, 73, 111, 'wall'); box('ShaftE', 45, 46, CEIL, 26, 73, 111, 'wall'); box('ShaftS', SX - 1, 46, CEIL + 1, 26, 110, 111, 'wall'); box('ShaftRoof', SX - 1, 46, 26, 27, 73, 111, 'ceil')
box('StairDoorA', SX, 36.5, 15, 26, 84, 84.6, 'wall'); box('StairDoorB', 41.5, 45, 15, 26, 84, 84.6, 'wall'); box('StairDoorOver', 36.5, 41.5, 22.5, 26, 84, 84.6, 'wall'); box('ClosetN', SX, 45, 14, 26, 73, 74, 'dark')
bars += [[33.7, 3.2, 90, 33.7, 10.7, 104], [33.7, 10.7, 104, 33.7, 10.7, 110], [33.7, 0, 90, 33.7, 3.2, 90], [33.7, 7.5, 104, 33.7, 10.7, 104], [33.7, 3.75, 97, 33.7, 6.95, 97],
         [33.3, 18.2, 90, 39.2, 18.2, 90], [33.3, 15, 90, 33.3, 18.2, 90], [39.2, 15, 90, 39.2, 18.2, 90]]
walls += [[33.3, 33.6, 0, 26, 91.5, 110], [33, 39.2, 15, 26, 89.8, 90.1], [36.4, 41.6, 15, 26, 84, 84.6], [-23.4, -14, 15, 25, -81.5, -81.2], [48.4, 53.6, 0, CEIL, 18, 19],   # rail, top rail, stair door, service door: only men come through
          [-46.3, -46, 14, 60, -112, -96], [30, 30.3, 14, 60, -112, -96], [-46, 30, 14, 60, -112.3, -112]]
# ------------------------------------------------------------ 12 cars. yaw 0 = nose to -z, 90 = nose to -x, 180 = +z, -90 = +x. bay = number on the key and on the floor
def car(id, model, x, z, yaw, **o): cars.append(dict(id=id, model=model, x=x, z=z, yaw=yaw, **o))


car('HerCar', 'HerCar', -18, 97, 0, bay=2, her=True); car('Car5', 'StationWagonParked', 18, 12, 180, bay=5); car('Car8', 'Sedan', -33.4, 12, 180, bay=8); car('Car11', 'DeliveryCarParked', 0, 88, -90, bay=11)
car('HatCar', 'BlackCar', 2, 106, 90); car('CarW1', 'CoveredCar', -41.4, 32, 0); car('CarW2', 'Sedan', -41.4, 54, 180); car('CarW3', 'StationWagonParked', -41.4, 75, 0)
car('CarE1', 'Sedan', 36.6, 27.5, -90); car('CarE2', 'CoveredCar', 36.4, 57, 90); car('CarC1', 'DeliveryCarParked', 0, 19, 90); car('CarC2', 'Sedan', 0, 75, -90)
NOSE = dict(HerCar=6.3, DeliveryCarParked=7.0, StationWagonParked=8.0)   # middle of the car to its lamps
REACH, HALF = 75, 24                  # headlights: how far, half the angle
KEYS = {2: ('HerCar', 'middle'), 5: ('Car5', 'right'), 8: ('Car8', 'left'), 11: ('Car11', 'stair')}   # key -> car, the lane it lights


def ahead(yaw): a = math.radians(yaw); return -math.sin(a), -math.cos(a)


# ------------------------------------------------------------ lamps: id, body, place, colour, strength, range, angle, zone, flicker, shadow
GREEN, WARM, STREETC = [214, 255, 226], [255, 214, 164], [206, 220, 255]


def lamp(id, kind, x, y, z, color, bright, rng, angle, zone, flicker='no', aim=(0, -1, 0), shadow=0, model=None, yaw=0, flag=None, lit=None, up=0, **o):
    lamps.append(dict(id=id, kind=kind, pos=[x, y, z], color=color, brightness=bright, range=rng, angle=angle, zone=zone, flicker=flicker, aim=list(aim) if angle else False, shadow=shadow, model=model, yaw=yaw, flag=flag, lit=lit, up=up, **o))


ROWX = {1: (36, (14, 68)), 2: (18, (41, 95)), 3: (0, (14, 68)), 4: (-18, (14, 68))}   # emergency tubes: 4 rows of 2 along the lanes, 18 studs from row to row, row 1 at the stair, row 4 over her lane
for r, (x, zs) in ROWX.items():
    for i, z in enumerate(zs): lamp(f'R{r}{"AB"[i]}', 'tube', x, LAMP_Y, z, GREEN, .95, 32, 0, f'row{r}', 'no', shadow=1 if i else 2, model='TubeLampCeil', lit=15, delay=[0, .34][i])
MAIN = ((-36, 14), (-36, 41), (-36, 68), (-36, 95), (-18, 95), (0, 95), (18, 14), (18, 68), (36, 41), (30.4, 95))     # the normal net
for i, (x, z) in enumerate(MAIN): lamp(f'M{i}', 'tube', x, LAMP_Y, z, GREEN, .62, 28, 0, 'main', 'bad' if i in (2, 6) else 'no', model='TubeLampCeil', lit=11, delay=i * .06)
DEAD = ((-18, 41), (0, 41))           # two tubes that never burn: the dark corner at pillar 6
lamp('TW', 'barn', -18, 10.38, 104.6, [226, 255, 236], 3, 20, 120, 'two', aim=(0, -.55, 1), lit=6, model='TubeLampCeil')   # on the big 2, goes with power two
lamp('B1', 'bulb', -7, 22.4, -82, WARM, 2.4, 22, 0, 'booth', shadow=1, model='CageBulbShop', up=1.6)
lamp('H1', 'tube', -17, 25.2, -92.6, GREEN, .9, 30, 0, 'entrance', model='TubeLampCeil', yaw=90); lamp('H2', 'tube', -21, 25.2, -74, GREEN, .75, 28, 0, 'entrance', 'bad', model='TubeLampCeil', yaw=90)
for i, z in enumerate((-56, -38, -20)): lamp(f'P{i + 1}', 'tube', -27.3, ground(0, z) + 8, z, GREEN, .85, 30, 0, 'ramp', 'bad' if i == 1 else 'no', model='TubeLampWall', yaw=90, back=.7)
lamp('S1', 'cobra', -36, 35.9, -101, STREETC, 4.6, 46, 92, 'street', model='StreetLamp', yaw=180, back=7.6, up=-20.9)
lamp('S3', 'bulb', -21, 22.5, -102, STREETC, 1.5, 24, 0, 'street'); lamp('S4', 'bulb', 5, 23, -104, STREETC, 1.3, 30, 0, 'street')   # no body: the sidewalk and her van must be seen
lamp('EX', 'neon', 35.8, 9.2, 88, [96, 214, 140], .35, 15, 0, 'exit', lit=0)
lamp('T1', 'bulb', 39.5, 20.5, 100, WARM, 1.6, 26, 0, 'stair', model='CageBulbShop', up=2.6); lamp('V1', 'tube', 51, 9.6, 30, GREEN, 1.4, 24, 150, 'service', model='TubeLampCeil', yaw=90); lamp('V2', 'tube', 48.6, 9.6, 68, GREEN, 1.4, 24, 150, 'service', 'bad', model='TubeLampCeil', yaw=90)
lamp('C2', 'bulb', -18, 3.7, 97, [255, 226, 186], 1.3, 9, 0, 'car', shadow=0, box=[.5, .08, .3], lit=6, flag='car_light')
for n, (c, lane) in KEYS.items():     # one light between both lenses. Burns only while the flag flash<n> is set
    k = next(k for k in cars if k['id'] == c); dx, dz = ahead(k['yaw'])
    lamp(f'HL{n}', 'head', k['x'] + dx * NOSE.get(k['model'], 7.9), 1.95, k['z'] + dz * NOSE.get(k['model'], 7.9), [232, 240, 255], 5, 60, HALF * 2, f'flash{n}', aim=(dx, -.03, dz), flag=f'flash{n}', shadow=1, lit=REACH * .8, car=c)

# ------------------------------------------------------------ marks: x, z, looks at x, z
def mark(name, x, z, lx, lz, what, y=None, **a): marks[name] = dict(at=[x, ground(x, z) if y is None else y, z], look=[lx, lz], what=what, attr=a)


mark('BOOTH', -7, -99, -6, -84, 'checkpoint: on the sidewalk, the dark booth in front'); mark('DropStart', -18.6, -104.4, -18.4, -110, 'scene drop: he stands at her side window'); mark('RampTop', -14, -110, -40, -110, 'Rosa: middle of her van while it waits (path van_stand)')
mark('CAP', -13, 99.4, 10, 101, 'checkpoint: beside her open door, black car in view'); mark('HOLD', -14, 106.5, -10, 60, 'checkpoint: behind her car'); mark('ROWS', -4, 71, -18, 20, 'checkpoint: behind the low wall in the middle'); mark('VAN', -20.5, 47.5, -21, 0, 'checkpoint: behind the barrier, 35 studs of clear way to the van')
mark('KeyBoard', -11.6, -78.4, -12.7, -76, 'he stands here at the key board, the window to the ramp is right beside it'); mark('BoothWindow', -9.4, -77.6, -18, 40, 'here he sees the light on the ramp when he presses'); mark('SmallGate', -26.1, -85, -26.1, -70, 'before the small gate beside the arm')
mark('Corner6', -11.4, 43.2, 9, 60, 'dark corner at pillar 6: HOLD to WAIT'); mark('CapUse', -13.2, 98.6, -17, 96, 'he takes the cap here')
mark('Pillar9', 12, 17, 14, 60, 'M4_1, his back to the ramp'); mark('Pillar12', 12.2, 91.5, 4, 110, 'M4_2, his back to the ramp'); mark('Pillar14', 24, 44, -14, 97, 'M4_5'); mark('Pillar15', 24, 71, -14, 97, 'M4_6'); mark('LaneLeft', -33, 60, -14, 97, 'M4_3'); mark('LaneRight', 18, 55, -14, 97, 'M4_4')
mark('StairFoot', 31, 88, 29, 89, 'SPY, eyes on the floor'); mark('SpyOut', 36.3, 86.5, 36.3, 100, 'he is gone behind the first steps'); mark('EndWall1', 28, 103, 0, 99, 'M4_6 along the end wall'); mark('EndWall2', -4, 99.5, -14, 99, 'M4_6 comes from behind')
for i, p in enumerate(((-24, 66), (-20, 52), (-16, 34)), 1): mark(f'Near{i}', *p, -14, 97, 'where the men in the middle stand in flash 2, 3, 4')
mark('FuseBox', 43, 77, 45, 77, 'M4_7 at the fuse box behind the stair wall, nobody can hit him there', y=15); mark('StairDoor', 39, 81, 39, 90, 'inside the stair door: M4_8 .. M4_11 come from here', y=15)
for i, x in enumerate((35.5, 42, 35.5, 42), 1): mark(f'StairDoor{i}', x, 81.5 if i < 3 else 77.6, 39, 90, 'three more places behind the stair door', y=15)
mark('SvcIn1', 49, 9, 51, 24, 'spare: a man can also come through the service door'); mark('SvcIn2', 53, 9, 51, 24, 'spare: the same')
for i, p in enumerate(((51, 72), (48.4, 45), (48.4, 38.5), (32, 38.5)), 1): mark(f'Service{i}', *p, 0, 47, 'round through the service passage')
for i, (x, z) in enumerate(((36.2, 87), (28, 80), (31, 62), (30, 36), (18, 28), (-18, 6), (-18, 30), (2, 30)), 1): mark(f'Push{i}', x, z, -8, 80, 'where the second wave goes first')
for i, (x, z) in enumerate(((-20, 88), (-10, 71), (4, 94), (4, 44), (-24, 28), (25, 52), (28, 98), (-24.6, 82), (-34, 85)), 1): mark(f'Hide{i}', x, z, 0, 55, 'good cover of the player, for bots and film')
mark('BlackCarRear', 3.7, 104.8, -12, 104.8, 'VARGO sits here, back seat, behind the window that is open a finger', y=.9); mark('BlackCarFront', 1.3, 107.2, -12, 107.2, 'BODYGUARD at the wheel', y=.9)
for i, (x, z, y) in enumerate(((4.2, 101.2, 0), (14, 99.5, 0), (30, 91, 0), (36.3, 88.5, 0), (36.3, 104.8, 7.5), (42.4, 106.5, 7.5), (42.4, 89, 15), (39, 80, 15)), 1): n = [(14, 99.5), (30, 91), (36.3, 88.5), (36.3, 104), (42.4, 107), (42.4, 90), (39, 80), (39, 76)][i - 1]; mark(f'Hat{i}', x, z, *n, 'the hat walks: car, stair, door', y=y)
mark('VanStop', -21, 3, -21, 60, 'middle of the standing van, Rosa is in it'); mark('VanJump', -20.6, 16.5, -21, 0, 'he kicks and jumps in here'); mark('VanRide', -21, 7, -21, 60, 'he stands in the van, looks back at the deck (floor of the van)', y=2.35); mark('Rosa', -19.4, -1.6, -19.4, -40, 'Rosa at the wheel while the van stands', y=3.1)
CAMS = dict(CamStreet=((-6, 17.2, -104), (-14, 19, -84), 'the warm booth in the black front'), CamStreet2=((-8, 19.5, -99), (26, 20, -124), 'along the street'), CamBooth=((-3, 19.5, -86), (-10, 18.6, -70), 'key board and window'), CamRamp=((-11, 11.5, -40), (-18, 4, 60), 'down the ramp, the 2 at the end'),
            CamDeck=((-18, 4.5, 4), (-10, 5, 97), 'first look into the deck'), CamCap=((-13.2, 4.5, 98.8), (-17, 2, 96.4), 'cap on the seat'), CamHat=((-12.6, 4.5, 98.5), (30, 5, 94), 'black car, stair, exit light'),
            CamVan1=((-26.4, 16.6, -92.5), (-20, 18, -80), 'film van 1: outside at the booth, low'), CamVan2=((-26.8, 12, -34), (-20, 11, -52), 'film van 2: on the ramp from the wall'), CamVan3=((-15.5, 5.2, 30), (-21, 4, 0), 'film van 3: over his shoulder, grille and van'), CamVan4=((-19.5, 3.6, 20), (-21, 4.2, 10), 'film van 4: the back doors, close'), CamVan5=((-21, 7, 6), (-21, 4, 60), 'film van 5: inside, looking back (rides along: StandBack)'),
            CamLaneA=((-33, 4.5, 94), (-33.4, 3, 12), 'left lane, light of car 8'), CamCross=((26, 4.5, 54), (-36, 4, 54), 'across the middle'), CamLaneD=((18, 4.5, 90), (18, 3, 12), 'lane D, light of car 5'), CamStair=((38, 11.9, 107), (10, 2, 60), 'from the landing over the deck'), CamService=((49, 4.5, 22), (49, 5, 70), 'service passage'))
for n, (a, b, w) in CAMS.items(): marks[n] = dict(at=list(a), look=[b[0], b[2]], what='camera: ' + w, attr={'Camera': True, 'LookY': b[1], 'Far': round(math.hypot(b[0] - a[0], b[2] - a[2]), 1)})

# ------------------------------------------------------------ areas x0 x1 z0 z1 y0 y1
def area(name, x0, x1, z0, z1, y0=0, y1=11, what='', **a): areas.append(dict(name=name, at=[x0, x1, z0, z1, y0, y1], what=what, attr=a))


area('STREET', -46, 30, -112, -96, 14, 24, 'sidewalk'); area('BOOTH', -14, 0, -88, -76, 15, 24, 'the booth'); area('RAMPDOWN', RX0, RX1, RZ0, 0, -1, 24, 'ramp: the phone has no bars from here'); area('DECK', X0, X1, 0, Z1, -1, 11, 'the whole deck')
area('CAR', -24, -10, 88, 106, 0, 9, 'around her car'); area('HATCAR', -8, 14, 97, 110, 0, 9, 'around the black car'); area('STAIR', 33, 45, 84, 110, 0, 16, 'exit stair'); area('SERVICE', 46, 56, 19, 77, 0, 10, 'passage behind the wall', Quiet=.5)
area('VANSTOP', -27, -14, -8, 20, 0, 9, 'where the van stands: he must be out of here when it comes'); area('MIDDLE', -9, 9, 24, 66, 0, 9, 'the middle of the deck')
area('LANE_LEFT', -39, -28, 20, 100, 0, 9, 'left lane, key 8'); area('LANE_MID', -27, -9, 0, 89, 0, 9, 'middle lane, her car, key 2'); area('LANE_RIGHT', 9, 27, 20, 97, 0, 9, 'right lane, key 5'); area('CORNER6', -16, -8, 40, 47, 0, 9, 'dark corner at pillar 6')
beams = []
for n, (c, lane) in KEYS.items():
    k = next(k for k in cars if k['id'] == c); dx, dz = ahead(k['yaw']); beams.append(dict(name=f'BEAM{n}', key=n, car=c, at=[k['x'] + dx * NOSE.get(k['model'], 7.9), 1.95, k['z'] + dz * NOSE.get(k['model'], 7.9)], dir=[dx, 0, dz], reach=REACH, half=HALF))
rooms = [('garage', X0, 57, -1, Z1, -1, 12), ('ramp', RX0, RX1, RZ0, 0, -1, 27), ('awning', RX0, 1, -96, RZ0, 14, 27), ('office', -14, 0, -88, -76, 15, 24), ('street', -60, 40, -141, -96, 13, 60)]
noises = [('spot_fan', -36, 7, 109, dict(Flag='-fan_off', Loud=1.6)), ('spot_trickle', -27, 1, -14, dict(Rain=True)), ('spot_drain', -20, 0, -8, dict(Rain=True)), ('spot_gutter', -27, 15, -95, dict(Rain=True)), ('drip', 12, 0, 34, dict(Every=6)), ('drip', -31, 0, 90, dict(Every=8)), ('spot_mains', 45, 5, 38, dict(Flag='-dark_main'))]

# ------------------------------------------------------------ uses, paths
def use(id, x, y, z, what, **a): uses.append(dict(id=id, at=[x, y, z], what=what, attr=a))


BOARD = (-12.05, 19.7)               # KeyBoard12 on the back wall, twelve hooks
HOOKS = {n: (round(BOARD[0] + 1.13 - ((n - 1) % 6) * .452, 3), round(BOARD[1] + .66 - (n - 1) // 6 * 1.018, 3)) for n in KEYS}
for n, (x, y) in HOOKS.items(): use(f'key{n}', x, y, -77, f'key with the tag {n}, car {KEYS[n][0]}', Verb='TAKE', Label='KEY %d' % n, Sound='keys', Reach=7, Flag=f'key{n}')
use('gate', -26.1, 18, -82, 'the small gate beside the arm', Verb='OPEN', Reach=7, Need='key2', Flag='small_gate', Without='nokey')
use('wait', -10.6, 3, 42.6, 'dark corner at pillar 6', Verb='WAIT', Hold=1.2, Reach=6); use('cap', -16.4, 3, 96.6, "Marco's cap on the seat", Verb='TAKE', Label='THE CAP', Reach=6.5); use('ticket', -16.9, 3.4, 92.2, 'parking ticket under the wiper', Verb='READ', Label='THE TICKET', Reach=6, Always=True)
use('van', -21, 3.4, 12.6, 'KICK the low corner of the doors, twice', Verb='KICK', Reach=8, Again=True)
VAN_Z = 3.0                           # middle of the standing van, its open end at z 12.2
paths['van_in'] = dict(attr=dict(Speed=30, Start=True, Stop=True, Gas=16, Brake=26), pts=[[-18.7, 14.4, -122], [-18.7, 14.5, -108], [-18.7, 15, -98], [-18.7, 15, -84], [-18.7, 15, -71], [-20, 10, -50], [-21, 4, -26], [-21, 0, -8], [-21, 0, VAN_Z]], what='RosaVan, backwards: street, barrier (point 4), ramp, stands')
paths['van_out'] = dict(attr=dict(Speed=30, Start=True, Stop=False, Gas=15), pts=[p for p in reversed(paths['van_in']['pts'])], what='RosaVanOut, forwards: up and away')
paths['van_stand'] = dict(attr=dict(Speed=6, Stop=True), pts=[[-12, 14.4, -110], [-14, 14.4, -110]], what='RosaVanOut stands at the ramp top (put = true)')
paths['van_away'] = dict(attr=dict(Speed=24, Start=True, Stop=False, Gas=9), pts=[[-14, 14.4, -110], [-32, 14.4, -111], [-45, 14.4, -118], [-52, 14.4, -134], [-52, 14.4, -160], [-52, 14.4, -205]], what='RosaVanOut drives round the corner')
data = dict(dead=DEAD, numbers=dict(beam=BEAM, ceiling=CEIL, street=STREET, low=LOW, lampY=LAMP_Y), boxes=boxes, slopes=slopes, stairs=stairs, walls=walls, bars=bars, cars=cars, small=SMALL, covers=COVERS, lift=LIFT, lamps=lamps, marks=marks, areas=areas, beams=beams, rooms=rooms, noises=noises, uses=uses, paths=paths,
            keys=[dict(n=n, car=c, lane=l, hook=HOOKS[n]) for n, (c, l) in KEYS.items()], board=BOARD, start=dict(at=[-7, 15.1, -99], look=[-6, 0, -84]), barrier=dict(x=-23.9, z=-82))
json.dump(data, open(HERE / 'layout.json', 'w'), indent=0, separators=(',', ':'))

# ------------------------------------------------------------ RS.Look.Map_M4, the form of AlleyData
def lua(v, d=1):
    if v is None: return 'nil'
    if isinstance(v, bool): return str(v).lower()
    if isinstance(v, (int, float)): return ('%.3f' % v).rstrip('0').rstrip('.') if isinstance(v, float) else str(v)
    if isinstance(v, str): return json.dumps(v)
    if isinstance(v, dict): items = [f'{k if k.isidentifier() else "[" + json.dumps(k) + "]"} = {lua(x, d + 1)}' for k, x in v.items() if x is not None]
    else: items = [lua(x, d + 1) for x in v]
    s = '{ ' + ', '.join(items) + ' }' if items else '{}'
    return s if len(s) < 170 else '{\n' + ''.join('\t' * (d + 1) + x + ',\n' for x in items) + '\t' * d + '}'


heads = [f'HL{n}' for n in KEYS]
tubes = [l for l in lamps if l['kind'] == 'tube' and l['pos'][1] == LAMP_Y]
def zone(x, z, more=()):              # headlights first, then every tube by its distance to the middle of the place, emergency ones a little preferred
    return heads + list(more) + [l['id'] for l in sorted(tubes, key=lambda l: math.dist((x, z), (l['pos'][0], l['pos'][2])) - 12 * l['id'].startswith('R'))][:14]


CELLS = {f'Deck{c}{r}': (x0, x1, z0, z1) for c, (x0, x1) in zip('ABC', ((X0, -9), (-9, 12), (12, 45.5))) for r, (z0, z1) in enumerate(((-4, 38), (38, 76), (76, Z1)), 1)}
LOOK = dict(ClockTime=10, Latitude=75, Brightness=.22, ShiftTop=[200, 215, 255], Ambient=[80, 94, 102], AmbientLow=[92, 107, 114], OutdoorAmbient=[70, 82, 104], EnvDiffuse=.15, EnvSpecular=.6, Exposure=.2, AtmoDensity=.26, AtmoOffset=0, AtmoHaze=1.3, AtmoColor=[60, 74, 80], AtmoDecay=[40, 50, 58],
            CCContrast=.10, CCSaturation=-.08, CCBrightness=.01, CCTint=[248, 253, 250], BloomIntensity=.45, BloomSize=16, BloomThreshold=1.2)   # midnight under the ground: the tubes make the light, the rest is cold and low. The same numbers go to the map as attributes
L = dict(look=LOOK, rain=.8, wet=.6, ramps=[['Ramp wet', RX0, RX1, RZ1, RZ0, 0, STREET], ['Stair 1', 33.5, 39.2, 90, 104, 0, 7.5], ['Stair 2', 39.8, 45, 104, 90, 7.5, 15]],
         ground=[['Road', -60, 40, -130, -106, 14.4, 'asphalt'], ['Walk', -60, 40, -106, -96, 15, 'slab'], ['WalkFar', -60, 40, -140, -130, 15, 'slab'], ['Entrance wet', RX0, LANE, -96, RZ0, 15, 'concrete'], ['Entrance', LANE, 0, -96, RZ0, 15, 'dry'],
                 ['Foot wet', RX0, RX1, RZ1, 12, 0, 'concrete'], ['StairLanding', 33.5, 45, 104, 110, 7.5, 'dry'], ['StairTop', 33, 45, 74, 90, 15, 'dry'], ['Deck', X0, X1, 0, Z1, 0, 'dry'], ['Service', 46, 56, 3, 77, 0, 'dry']],
         zoneBoxes=[['Street', -60, 40, -141, -96], ['Booth', -14, 0, -88, -76], ['Entrance', RX0, 0, -96, -66], ['Ramp', RX0, RX1, -66, -4], ['Stair', 33, 45, 84, 110], ['Service', 45.5, 57, 2, 78], *[[k, *v] for k, v in CELLS.items()]],
         zones=dict(Street=['S1', 'S3', 'S4', 'B1', 'H1', 'H2', 'P1'], Booth=['B1', 'H1', 'H2', 'P1', 'P2', 'HL2', 'S1', 'S3', 'S4'], Entrance=['H1', 'H2', 'B1', 'P1', 'HL2', 'P2', 'P3', 'S1', 'S3', 'S4'], Ramp=['HL2', 'P1', 'P2', 'P3', 'TW', 'R4A', 'R3A', 'M0', 'H2'],
                    Stair=['T1', 'EX'] + heads + ['M9', 'R2B', 'R1B', 'M5', 'R2A'], Service=['V1', 'V2'] + heads + ['M8', 'R1B', 'R1A'], **{k: zone((v[0] + v[1]) / 2, (v[2] + v[3]) / 2, ['C2', 'TW'] if k == 'DeckA3' else ['EX', 'T1'] if k == 'DeckC3' else ['TW'] if k[4] == 'A' else []) for k, v in CELLS.items()}),
         runoff=[['ramp gutter', -27.4, -27.4, .03, RZ1, 0, 1.4]], glints=[['S1', 21, 20.5, 1.8, 7, 1, 'Glint'], ['H1', 10.4, 10, .9, 7, .8, 'Glint'], ['H2', 10.4, 10, .9, 7, .7, 'Glint'], ['P3', 8.2, 7.8, .9, 7, .7, 'Glint'], ['HL2', 2.2, 1.7, 1.2, 7, 1, 'Glint']],
         covers=[['Entrance', -29, 1, 14, 27, -96, RZ0], ['Ramp', RX0 - 1, RX1 + 1, -1, 27, RZ0, 0], ['Deck', X0 - 1, 57, -1, 27, -1, Z1 + 1]], curtains=[['Entrance', RX0, 0, 15, 25, -96.4, -96.4]],
         drips=[['entrance edge', RX0, 0, 25, 15, -96.7, -96.7]], streams=[['ramp gutter', -27.4, 20, 15, -70.5, .7]], steam=[['fan', -36, 7, 109.2, [0, .1, -1], 6, 1.2, 5, 2.4, [214, 226, 218], .16, False]], puddles=[], windowsLit=[],
         lamps=[{k: l[k] for k in ('id', 'kind', 'pos', 'color', 'brightness', 'range', 'angle', 'zone', 'flicker', 'aim', 'shadow', 'flag', 'lit') if l[k] is not None} for l in lamps],
         cams={n: dict(pos=list(a), look=list(b)) for n, (a, b, w) in CAMS.items()}, tour=[['CamStreet', True], ['CamRamp', True], ['CamDeck', True], ['CamHat', True], ['CamStair', True]])
(CH1 / 'src/shared/Look/Map_M4.lua').write_text('-- made by maps/Map_M4/make.py, do not edit by hand. Light and weather of the garage, the form of AlleyData. New: lamps may carry flag (burn only while it is set) and lit (radius on the floor where you are seen)\nreturn {\n' + ''.join(f'\t{k} = {lua(v)},\n' for k, v in L.items()) + '}\n')

# ------------------------------------------------------------ the drawn top view
from PIL import Image, ImageDraw, ImageFont
S = 5; OX, OZ = 62, -114; W, H = (62 + 60) * S, (112 + 114) * S
im = Image.new('RGB', (W, H), (24, 26, 27)); d = ImageDraw.Draw(im); P = lambda x, z: ((OX - x) * S, (z - OZ) * S)   # +x to the left, as one sees it walking in
try: F, FB = ImageFont.load_default(11), ImageFont.load_default(16)
except TypeError: F = FB = ImageFont.load_default()
def rect(x0, x1, z0, z1, **k): d.rectangle([*P(x1, z0), *P(x0, z1)], **k)
FL = (58, 62, 62)
rect(X0, X1, 0, Z1, fill=FL); rect(RX0, LANE, -96, 0, fill=(50, 58, 66)); rect(LANE, RX1, -76, 0, fill=(66, 70, 72)); rect(LANE, 0, -96, RZ0, fill=(66, 70, 72)); rect(-60, 40, -106, -96, fill=(44, 50, 58)); rect(46, 56, 3, 77, fill=(52, 58, 56)); rect(33, 45, 84, 110, fill=(74, 78, 76)); rect(B0, B1, B2, B3, fill=(96, 84, 62))
over = Image.new('RGBA', im.size, (0, 0, 0, 0)); od = ImageDraw.Draw(over)
for b in beams:
    a0 = math.atan2(b['dir'][2], b['dir'][0]); pts = [P(b['at'][0], b['at'][2])]
    for q in range(-HALF, HALF + 1, 4): t = a0 + math.radians(q); pts.append(P(b['at'][0] + math.cos(t) * 60, b['at'][2] + math.sin(t) * 60))
    od.polygon(pts, fill=(240, 240, 200, 38))
im.paste(over, (0, 0), over); mask = Image.new('L', im.size, 0)
for b in boxes:
    if 'tilt' in b or b['folder'] == 'Ground' or b['name'] in ('Beam', 'Two') or b['look'] in ('ceil', 'paint', 'band'): continue
    x0, x1, y0, y1, z0, z1 = b['at']; g = 15 if z1 < -65 else 0
    if y0 > g + 4: continue
    rect(x0, x1, z0, z1, fill=(150, 150, 142) if b['folder'] == 'Buildings' else (118, 150, 128))
for n_, x, z, yaw, *_ in COVERS:
    a = math.radians(yaw); u, v = (math.cos(a), -math.sin(a)), (math.sin(a), math.cos(a)); d.polygon([P(x + u[0] * s * 2.4 + v[0] * t * .9, z + u[1] * s * 2.4 + v[1] * t * .9) for s, t in ((-1, -1), (1, -1), (1, 1), (-1, 1))], fill=(118, 150, 128))
rect(LIFT[0] - 6.5, LIFT[0] + 6.5, LIFT[1] - 3.2, LIFT[1] + 3.2, fill=(118, 150, 128))
for k in cars:
    dx, dz = ahead(k['yaw']); hx, hz = (7.6, 3) if dx else (3, 7.6); hx, hz = (7.6, 3.1) if abs(dx) > .5 else (3.1, 7.6); rect(k['x'] - hx, k['x'] + hx, k['z'] - hz, k['z'] + hz, fill=(74, 128, 104) if k.get('bay') else (30, 32, 36), outline=(190, 200, 196))
    d.ellipse([*[v - 4 for v in P(k['x'] + dx * 6.5, k['z'] + dz * 6.5)], *[v + 4 for v in P(k['x'] + dx * 6.5, k['z'] + dz * 6.5)]], fill=(250, 245, 200)); a = P(k['x'], k['z']); d.text((a[0] - 18, a[1] - 7), f"KEY {k['bay']}" if k.get('bay') else k['id'], fill=(240, 240, 235), font=F)
for l in lamps:
    a = P(l['pos'][0], l['pos'][2]); c = (120, 240, 160) if l['zone'].startswith('row') else (90, 140, 110) if l['zone'] == 'main' else (240, 210, 150)
    if l['kind'] != 'head': d.rectangle([a[0] - 6, a[1] - 2, a[0] + 6, a[1] + 2], fill=c)
for n, p in paths.items():
    if n == 'van_in': d.line([P(q[0], q[2]) for q in p['pts']], fill=(216, 69, 42), width=2)
d.line([P(m['at'][0], m['at'][2]) for n, m in marks.items() if n.startswith('Hat') and n != 'HatSeat'], fill=(230, 220, 190), width=1)
for n, m in marks.items():
    if n.startswith('Cam'): continue
    a = P(m['at'][0], m['at'][2]); big = n.isupper(); c = (255, 255, 255) if big else (235, 110, 80) if n.startswith(('Pillar', 'Lane', 'Stair', 'FuseB', 'Near')) else (130, 180, 230); r = 5 if big else 3
    d.ellipse([a[0] - r, a[1] - r, a[0] + r, a[1] + r], fill=c)
    if big or n.startswith(('Pillar', 'Lane', 'Stair', 'Corner', 'FuseB')) and not n[-1:] in '1234' or n.startswith('Pillar'): d.text((a[0] + 6, a[1] - 6), n, fill=c, font=F)
for r, (x, zs) in ROWX.items(): a = P(x + 2.4, 1.4); d.text(a, f'row{r}', fill=(120, 240, 160), font=F)
for t, x, z in (('STREET', 34, -103), ('BOOTH', -1, -87), ('RAMPDOWN', -8.5, -45), ('DECK', 26, 104), ('STAIR', 44, 101), ('SERVICE', 55.6, 40), ('barrier', -14, -90)): d.text(P(x, z), t, fill=(214, 214, 206), font=FB)
rect(-23.4, -14.2, -82.3, -81.7, fill=(216, 69, 42)); rect(RX0, RX1, -.4, .2, fill=(216, 69, 42)); im.save(HERE / 'top.png', optimize=True)

# ------------------------------------------------------------ tables of the README
f = HERE / 'README.md'; t = f.read_text() if f.exists() else '<!-- AUTO -->\n<!-- /AUTO -->\n'; n1 = lambda v: ' '.join(('%.1f' % x).rstrip('0').rstrip('.') for x in v)
out = ['## Areas\n|id|x|z|y|what|', '|---|---|---|---|---|'] + [f"|{a['name']}|{n1(a['at'][:2])}|{n1(a['at'][2:4])}|{n1(a['at'][4:])}|{a['what']}|" for a in areas]
out += ['\n## Marks\n|name|x y z|what|', '|---|---|---|'] + [f"|{n}|{n1(m['at'])}|{m['what']}|" for n, m in marks.items()]
out += ['\n## Uses\n|id|x y z|word|what|', '|---|---|---|---|'] + [f"|{u['id']}|{n1(u['at'])}|{u['attr']['Verb']} {u['attr'].get('Label', '')}|{u['what']}|" for u in uses]
out += ['\n## Paths\n|name|points|what|', '|---|---|---|'] + [f"|{n}|{len(p['pts'])}|{p['what']}|" for n, p in paths.items()]
out += ['\n## Lamps\n|zone (power / flag)|ids|', '|---|---|'] + [f"|{z}|{' '.join(l['id'] for l in lamps if l['zone'] == z)}|" for z in dict.fromkeys(l['zone'] for l in lamps)]
a, b = t.split('<!-- AUTO -->')[0], t.split('<!-- /AUTO -->')[-1]; f.write_text(a + '<!-- AUTO -->\n' + '\n'.join(out) + '\n<!-- /AUTO -->' + b)
print(len(boxes), 'boxes', len(marks), 'marks', len(areas), 'areas', len(uses), 'uses', len(lamps), 'lamps')
