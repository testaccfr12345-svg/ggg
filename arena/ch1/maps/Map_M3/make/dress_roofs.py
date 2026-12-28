# ================================================================ everything a player walks past. Bodies you bump into are the boxes of layout.json (made invisible) or OUT['solids']
def solid(x0, x1, y0, y1, z0, z1, mat='Metal'): OUT['solids'].append([x0, x1, y0, y1, z0, z1, mat])
def thing(name, x, y, z, t=0, k=1, lod=None, body=None, shade=1.3, mat='Metal', **o):
    """finished model on a roof with its soft shadow and, with body = (w, h, d), something to bump into"""
    B.put(name, (x, y, z), t, k, lod or (.5 if name == 'Rf_WaterTank' else None), **o); s = MODELS[name][1]['size'] if name in MODELS else (2, 2, 2); w, d = (s[0], s[2]) if t % 180 == 0 else (s[2], s[0]) if t % 90 == 0 else (max(s[0], s[2]) * .9,) * 2
    if shade: lay('soft', x, y, z, w * k * shade, d * k * shade)
    if body: solid(x - body[0] / 2, x + body[0] / 2, y, y + body[1], z - body[2] / 2, z + body[2] / 2, mat)
def leaf(thing_, name, d, w, h): OUT['leaves'].append(dict(thing=thing_, name=name, d=d, w=w, h=h))
def frame(d, a, y, wall, w, h, st=STONE, t=.35, o=.18):
    for u0, u1, v0, v1 in ((-w / 2 - t, -w / 2, 0, h + t), (w / 2, w / 2 + t, 0, h + t), (-w / 2, w / 2, h, h + t)):
        p, q = on(d, a, y + v0, wall, -.02) + A3(*ALONG[d]) * u0, on(d, a, y + v1, wall, o) + A3(*ALONG[d]) * u1; lo, hi = np.minimum(p, q), np.maximum(p, q); B.box(st, lo[0], hi[0], lo[1], hi[1], lo[2], hi[2], 12)
def slab(name, over=.35, h=.45, st=STONE, tiles=None):
    """a lid on a hut with a drip edge"""
    for b in by[name]: B.box(st, b['x0'] - over, b['x1'] + over, b['y1'], b['y1'] + h, b['z0'] - over, b['z1'] + over, 12)
def line_(a, b, y, ends=(True, True), post=None, look=WIRE): B.sag((a[0], y, a[1]), (b[0], y, b[1]), .16, .035, look, 6)
def sheet(kind, x, y, z, t=0, c=None): OUT['sheets'].append(dict(kind=kind, at=[x, y, z], yaw=t, color=c))
def wood_box(x, y, z, w, h, d, t=0):
    M = yaw(t); 
    for a, b, c, d_, e, f in ((-w / 2, w / 2, 0, h, -d / 2, d / 2),): B.box(WOOD, a, b, c, d_, e, f, 5, 'y', R=M, at=(x, y, z))
    for sx in (-1, 1):
        for sz in (-1, 1): u, v = sx * (w / 2 + .03), sz * (d / 2 + .03); B.box('M3_Wood#214,206,196', u - .16, u + .16, 0, h + .03, v - .16, v + .16, 5, 'y', R=M, at=(x, y, z))
def sack(x, y, z, t=0, c=(206, 194, 168), k=1): B.put('SaltSackA', (x, y, z), t, k, .6, tint=c)
def bar_hide(tag): OUT['hide'].append('Bar:' + tag)

# ---- contact dirt: dark feet of every wall that stands on a roof, dirt in the corner between wall and floor
FLOORS = [b for b in BL if b['folder'] == 'Ground' and b.get('solid', True) and b['name'] not in ('Lip', 'Street', 'Ledge', 'LedgeTop', 'Plank', 'LongTable') or b['name'].startswith('Shell') and 'Floor' in b['name']]
def floor_at(x, z, y): return any(b['x0'] <= x <= b['x1'] and b['z0'] <= z <= b['z1'] and abs(b['y1'] - y) < .05 for b in FLOORS)
def solid_at(x, y, z, own): return any(b is not own and b.get('solid', True) and b['x0'] < x < b['x1'] and b['y0'] < y < b['y1'] and b['z0'] < z < b['z1'] for b in BL)
rd = random.Random(77); quads = 0
for b in BL:
    if b['folder'] != 'Buildings' or b['y0'] < 20 or b['y1'] - b['y0'] < .5 or b['name'] in ('Tank', 'TankFoot', 'TankA', 'TankAFoot', 'PigeonLoft', 'BankTank', 'WaterTank', 'WaterTankFoot', 'Dish', 'BagPile', 'Cover5b', 'WashTub') or b['name'].endswith('Rim') and b['n' if False else 'name'].startswith('City'): continue
    for d in 'SNEW':
        a0, a1, w = SIDES[d](b); l = a1 - a0
        if l < 1.2: continue
        n = max(1, round(l / 6)); y = b['y0']
        for i in range(n):
            u0, u1 = a0 + l * i / n, a0 + l * (i + 1) / n; m = on(d, (u0 + u1) / 2, y, w, .4)
            if not floor_at(m[0], m[2], y) or solid_at(m[0], y + .4, m[2], b): continue
            s = -A3(*ALONG[d]) * (u1 - u0); c = on(d, (u0 + u1) / 2, y, w); deep = 1.5 if b['y1'] - y < 2 else 2.4; quads += 1
            B.dirt('rim', c + s / 2 * -1 if False else c - s / 2, s, A3(*OUTW[d]) * deep, start=rd.random()) if d in 'SN' or True else None
            if b['y1'] - y > 1.4: B.dirt('foot', c + s / 2, -s, A3(0, min(2.6, (b['y1'] - y) * .7), 0), start=rd.random())
print('dirt feet', quads)
WALKED = [('Laundry', -25, 25, 0, 40, 40), ('R1', 33, 65, 8, 44, 37), ('R2', 40, 68, 51, 73, 36), ('R4', 36, 66, 124, 150, 33), ('R5', 30, 62, 158, 186, 38), ('R6', 28, 58, 224, 240, 39), ('R7', 30, 46, 247, 263, 38), ('R8', 84, 103, 104, 187, 42), ('R8b', 84, 104, 219, 229, 28), ('R9', 112, 138, 104, 206, 40), ('R10', 112, 138, 213, 298, 38), ('R11', 80, 105, 278, 300, 38), ('R12', 34, 68, 283, 311, 38), ('Shell', 28, 68, 324, 351, 30)]
for n, x0, x1, z0, z1, y in WALKED:
    k = int((x1 - x0) * (z1 - z0) / 110)
    for i in range(k): lay(rd.choice(['dry', 'dry', 'tar', 'mend', 'crack', 'dry', 'damp'] if n != 'Shell' else ['dry', 'crack', 'damp', 'dry']), rd.uniform(x0 + 4, x1 - 4), y, rd.uniform(z0 + 4, z1 - 4), rd.uniform(3.5, 8), rd.uniform(3.5, 7), rd.uniform(0, 180), off=.03 + i * .002)

# ================================================================ LAUNDRY
OUT['hide'] += ['StairHutDoor', 'Tank', 'TankFoot', 'WashTub', 'RifleCase', 'ChairSeat', 'ChairBack', 'ChairLegs', 'PostsList', 'Radio', 'LineBasket', 'Sheet', 'Bar:sheets']
Y = 40
front('DoorSteel', -18.5, Y, 28, 'N', 1.02); slab('StairHut'); B.box(STONE, -21.2, -15.8, Y, Y + .3, 26.4, 28, 12); front('Meter', -23, Y + 3, 28, 'N'); front('WinBath', -14, Y + 4.4, 33, 'E', 1.2); front('Celosia', -14, Y + 3.4, 36.6, 'E', .8)
for x in (-23.4, -14.8): [rods(x, Y + 8.4, z, 2.6, .35) for z in (28.8, 38.4)]
aerial(-17, Y + 8.4, 36, 8.5, .6); B.put('Rf_DishSmall', (-21.6, Y + 8.4, 31), 30, 1)
thing('Rf_WaterTank', 18, Y, 33, 0, 1.22); B.tube(STEEL, [(20.6, Y + 1.4, 33), (24, Y + 1.4, 33), (24, Y + .3, 33), (24, Y + .3, 38.9)], .1, 5)
for z in (13.9, 18.1): thing('Rf_WashSink', -23, Y, z, 90, .9)
B.box(STONE, -10.1, 10.1, Y + 1.5, Y + 1.62, -.15, .95, 12, 'y')
for x0, x1, z0, z1 in ((-25.15, -9.85, -.15, .95), (9.85, 25.15, -.15, .95), (-25.15, -24.05, .95, 39.05), (-25.15, 25.15, 39.05, 40.15), (24.05, 25.15, .95, 11.15), (24.05, 25.15, 24.85, 39.05)): B.box(STONE, x0, x1, Y + 3.2, Y + 3.42, z0, z1, 12)
# the wall is broken down where he lies: raw bricks show at both ends
for s, x in ((1, -10), (-1, 10)):
    for i in range(3): B.box('M3_BrickHollow', *sorted((x, x + s * (.95 - i * .3))), Y + 1.5 + i * .43, Y + 1.93 + i * .43, .06, .74, 9)
B.put('Rf_BlockStack', (13.4, Y, 3.2), 0, .62); solid(11.8, 15, Y, Y + 2, 2.6, 3.9, 'Concrete')
# his chair faces the square, the list hangs on it. The radio stands beside it on the sill, two cups: he has got used to the second
B.put('Sq_CafeChair', (-7.1, Y, 4), 180, 1.12); lay('soft', -7.1, Y, 4, 3.2, 3.4); B.put('It_Clipboard', (-7.1, Y + 2.62, 4.93), 0, .86, None, rot=pitch(84)); B.put('RadioGrey', (-9, Y + 1.62, .42), 180, .95); B.put('It_Mug', (-7.9, Y + 1.62, .5), 30, 1); B.put('It_Mug', (-7.2, Y + 1.62, .44), 200, 1)
# basket with the rest of the washing, pegs in a tin
def basket(x, y, z, c=(255, 255, 255), k=1):
    B.lathe('M3_Wood#236,214,178', (x, y, z), [(.95 * k, 0), (1.3 * k, 1.35 * k), (1.38 * k, 1.42 * k), (1.22 * k, 1.36 * k), (.9 * k, .1)], 12, 2.4, sx=1.15, sz=.85); heap(tint(COTTON, c), x, y + .75 * k, z, 1.3 * k, 1.1 * k, .95 * k, 9); lay('soft', x, y, z, 4 * k, 3.4 * k)
basket(10.8, Y, 9.8); basket(-1.2, Y, 21.8, (190, 206, 220), .9); solid(9.6, 12, Y, Y + 1.4, 9, 10.6, 'Fabric')
LINES = [(12, -19, -3), (20, -18, 2), (28, -10, 13)]
for i, (z, a, b) in enumerate(LINES):
    for x in (a, b):
        B.tube('!126,134,140,Metal', [(x, Y, z), (x, Y + 7.4, z)], .15, 6); B.tube('!126,134,140,Metal', [(x, Y + 7.2, z - .9), (x, Y + 7.2, z + .9)], .09, 4); B.lathe(STONE, (x, Y, z), [(.75, 0), (.62, .5), (.0001, .55)], 8, 8)
    B.sag((a, Y + 7.2, z), (b, Y + 7.2, z), .18, .035, WIRE, 6); B.sag((a, Y + 7.2, z - .8), (b, Y + 7.2, z - .8), .22, .03, WIRE, 6)
    n = int((b - a) // 4.6)
    for k in range(n): c = a + (b - a) * (k + .5) / n; sheet('SheetB' if (k + i) % 3 == 1 else 'SheetA', c, Y + 7.12, z)
for k, x in enumerate((-16, -13.4, -6.4)): sheet(('Case', 'Towel', 'Case')[k], x, Y + 7.1, 11.2, 0, (None, [186, 204, 218], [222, 214, 202])[k])
for k, x in enumerate((-8, -5.6, 9)): sheet(('Towel', 'Case', 'Towel')[k], x, Y + 7.1, 27.2, 0, ([214, 200, 188], None, None)[k])
thing('Rf_SolarHeater', 7, Y, 35, 0, 1, None, (5.2, 3.4, 3.6)); thing('Rf_VentTurbine', -8.6, Y, 34.6, 0, 1, None, (1.6, 2.6, 1.6), skip=('Head',)); OUT['props'].append(dict(name='Rf_VentTurbine', at=[-8.6, Y, 34.6], only='Head'))
thing('Rf_Pipes', -5, Y, 38.2, 0, 1, None, (10, .6, 1.2)); thing('PlasticChair', 5.4, Y, 14.6, 200, 1); B.put('Sq_PlantCans', (22.2, Y, 2.6), 0, 1); B.put('Sq_PlanterTyre', (22.6, Y, 7.4), 40, 1); lay('soft', 22.6, Y, 5, 5, 8); solid(20.6, 24.2, Y, Y + 1.4, 1.6, 8.6, 'Rubber')
thing('Drum', -12.4, Y, 37.4, 0, 1, .5, (1.6, 2.9, 1.6)); B.put('Rf_DryRack', (0, 0, 0), 0) if False else None

# ================================================================ R1: pigeons
OUT['hide'] += ['PigeonLoft', 'LoftNet', 'GrainCrate']; Y = 37
for z in (32, 38): thing('Rf_PigeonLoft', 43.7, Y, z, 90, .82); thing('Rf_PigeonLoft', 39.7, Y, z, -90, .82)
for x, y, z in ((44.6, 42.6, 30.4), (44, 42.7, 33), (42.6, 42.8, 36.4), (45.2, 42.5, 39.6), (47.6, 37, 30.6), (48.4, 37, 34.6), (46.9, 37, 32.4), (40, 42.7, 31)): pigeon(x, y, z, rd.uniform(0, 360))
wood_box(61.4, Y, 37, 2, 1.5, 2, 8); heap('!186,164,116,Sand', 61.4, Y + 1.42, 37, .85, .4, .8, 8, 3); sack(47.6, Y, 41.9, 80); sack(47.8, Y + .48, 41.8, 96); B.put('Hd_Sack' if False else 'SaltSackB', (49.8, Y, 42.4), 20, 1, .6, tint=(206, 194, 168))
slab('SpyHutTop', 0, .02) if False else None; frame('W', 13.2, Y, 56, 4.4, 6.4); leaf('SpyHutDoor', 'DoorSteel', 'W', 4.4, 6.4); front('WinBath', 60, Y + 4, 18, 'S', 1.3); front('WinSmall', 64.3, Y + 3, 13, 'E'); rods(57, 45.5, 17, 2.6, .35); rods(63.6, 45.5, 9.4, 2.4, .35); aerial(61, 45.5, 12, 7, 1.1)
B.box(STONE, 48.8, 61.2, 40.2, 40.42, 30.8, 32.2, 12); thing('Rf_GasTank', 36, Y, 25.2, 90, 1, None, (2.8, 2.7, 4.6)); thing('Rf_Pipes', 35, Y, 38.5, 90, 1, None, (1.2, .6, 10)); thing('Rf_DishSmall', 35.4, Y, 14.6, 200, 1, None, (1.2, 2.6, 1.2)); aerial(62.6, Y, 26, 9, .2); B.put('Drum', (63, Y, 20.4), 0, 1, .5); solid(62.2, 63.8, Y, Y + 2.9, 19.6, 21.2, 'Plastic'); lay('soft', 63, Y, 20.4, 3, 3)

# ================================================================ R2
OUT['hide'] += ['TankA', 'TankAFoot', 'PipeBox']; Y = 36
thing('Rf_WaterTank', 63.5, Y, 60, 180, 1.2); B.box('M3_BrickHollow', 44, 52, Y, Y + 3, 57, 58.4, 9); B.box(STONE, 43.8, 52.2, Y + 3, Y + 3.2, 56.8, 58.6, 12); B.put('Sq_PlantCans', (46.4, Y + 3.2, 57.7), 0, .75, .5)
thing('Rf_SolarPanel', 64.4, Y, 69, 180, .95, None, (6, 2.6, 4)); thing('Rf_DishBig', 55.6, Y, 69.4, 20, .85, None, (2, 3, 2)); B.put('AirCon', (52.6, Y + 1.1, 64), 0, 1); lay('soft', 52.6, Y, 64, 3.6, 2.4); solid(51.4, 53.8, Y, Y + 3, 63.4, 64.6); thing('Rf_PipeVent', 42.6, Y, 60, 90, 1, None, (.9, 3.6, 2.6)); aerial(41.8, Y, 53.2, 8, 2)

# ================================================================ R3: the tin roof. Two chimney boxes stand in it, old sheets lie over the holes, tyres hold them
OUT['hide'] += ['TinLight', 'TinVent']; tin = lambda z: 31 + (z - 82) / 4
B.box('M3_BrickHollow', 36, 41, 33, 41.4, 96, 101, 9, 'y'); B.box(STONE, 35.6, 41.4, 41.4, 41.9, 95.6, 101.4, 12); [B.put('Rf_VentTurbine', (x, 41.9, 98.5), 0, .8, .5, skip=('Head',)) for x in (37.2, 39.8)]; [OUT['props'].append(dict(name='Rf_VentTurbine', at=[x, 41.9, 98.5], only='Head', scale=.8)) for x in (37.2, 39.8)]; B.dirt('runs', (41, 36.4, 101), (0, 0, -5), (0, 5, 0)); B.dirt('runs', (41, 36.4, 96), (-5, 0, 0), (0, 5, 0))
B.box(TIN, 56, 61, 33, 39.5, 104, 105.5, 9, 'y'); B.box('M3_Tin#196,176,164', 55.7, 61.3, 39.5, 39.8, 103.7, 105.8, 9); B.box('!58,74,86,Glass', 56.4, 60.6, 37.6, 39.1, 103.9, 104, 6)
SL = math.degrees(math.atan2(1, 4))
def on_tin(x, z, lift=.0): return A3(x, tin(z) + lift, z)
for x, z, w, d, c, t in ((38, 88, 6, 8, (206, 186, 172), 4), (58, 91, 6, 7, (178, 196, 206), -5), (58.6, 99, 5, 8, (214, 208, 196), 2), (36, 108, 6, 8, (196, 172, 158), 0), (44.6, 109, 5, 7, (186, 200, 204), 3)):
    M = pitch(-SL) @ yaw(t); q = [M @ A3(a * w / 2, .07, b * d / 2) + on_tin(x, z) for a, b in ((-1, 1), (1, 1), (1, -1), (-1, -1))]; B.face(tint(TIN, c), q, 9)
    for a, b in ((-.3, -.2), (.35, .3)): p = M @ A3(a * w, .1, b * d) + on_tin(x, z); B.lathe('!46,46,48,Rubber', p, [(.55, .0), (.95, .12), (1.0, .35), (.9, .55), (.55, .6), (.5, .3)], 10, 4); 
for x in (32.2, 61.8): B.tube('M3_Tin#176,182,184', [on_tin(x, 82, .1), on_tin(x, 114, .1)], .2, 5, 9)
B.box('M3_Tin#176,182,184', 32, 62, 30.5, 31.1, 81.6, 82, 9); lay_ = lambda x, z, w, d, k: B.dirt(k, on_tin(x - w / 2, z + d / 2), (w, 0, 0), A3(0, -d / 4, -d), off=.12)
for x, z, w, d, k in ((52, 96, 9, 9, 'dry'), (44, 92, 8, 10, 'dry'), (50, 108, 10, 7, 'damp'), (47, 86, 9, 6, 'dry')): lay_(x, z, w, d, k)
aerial(34.4, tin(104), 104, 8, .8); sack(57.4, tin(106.8), 107.6, 10)

# ================================================================ R4, R5
OUT['hide'] += ['Cover4b', 'Cover5b']; Y = 33
B.box(TIN, 48.5, 51, Y, Y + 5.8, 138, 142, 9, 'y'); B.box('M3_Tin#196,176,164', 48.1, 51.4, Y + 5.8, Y + 6.05, 137.6, 142.4, 9); front('DoorSteel', 51, Y, 140, 'E', (.86, .76, 1)); B.box(STONE, 51.8, 58.2, Y + 3.2, Y + 3.4, 133.8, 135.2, 12); front('WinSteel', 48.4, Y + 2.6, 144, 'N', .9); front('WinBricked', 38.4, Y + 2.4, 144, 'N', .8)
thing('Rf_Cooler', 61.6, Y, 143.6, 0, 1, None, (5.4, 3.6, 3.8)); thing('Rf_GasBottle', 64, Y, 137, 0, 1); thing('Rf_GasBottle', 64.2, Y, 135.7, 40, 1); solid(63.4, 64.8, Y, Y + 3, 135, 137.6); thing('Rf_BlockStack', 61.6, Y, 126.6, 0, .9, .5, (4.8, 2.8, 2)); aerial(37.6, 40, 149, 7, .3); rods(50.8, 40, 149, 3, .4); B.put('Sq_PlanterTyre', (38.6, Y, 126.4), 0, 1); lay('soft', 38.6, Y, 126.4, 3.4, 3.4); solid(37.6, 39.6, Y, Y + 1, 125.4, 127.4, 'Rubber'); thing('Rf_Dome', 57, Y, 129.4 if False else 146.4, 0, 1, None, (3, 1.2, 3), mat='Glass')
for x in (40, 46): B.tube('!96,104,110,Metal', [(x, Y + 2.8, 130), (x, 42.8, 144)], .08, 4); [B.tube('!96,104,110,Metal', [(x, Y + (z - 130) / 2, z), (x, Y + 2.8 + (z - 130) / 2, z)], .06, 4) for z in (130.4, 134, 138, 142)]
Y = 38
wood_box(34.5, Y, 172, 3, 6, 4); front('WinShut', 36.04, Y + .7, 172, 'E', (.95, 1, 1)); B.box('M3_Tin#196,176,164', 32.7, 36.3, Y + 6, Y + 6.2, 169.7, 174.3, 9); B.box(STONE, 38.8, 45.2, Y + 3.2, Y + 3.4, 170.8, 172.2, 12)
front('DoorWood', 60, Y, 178, 'N', (.8, .92, 1)); front('WinSmall', 49, Y + 3, 182, 'W'); slab('CableHut', .3, .3) if False else None; rods(61.2, 46, 185.2, 2.6, .35); rods(49.7, 46, 185.2, 2.6, .35)
for x in (52, 58): B.tube('!96,104,110,Metal', [(x, Y + 2.8, 164), (x, 48.8, 178)], .08, 4); [B.tube('!96,104,110,Metal', [(x, Y + (z - 164) * 8 / 14, z), (x, Y + 2.8 + (z - 164) * 8 / 14, z)], .06, 4) for z in (164.4, 169, 173.6, 177.6)]
thing('Rf_WaterTank', 34.4, Y, 181, 0, 1, None, (4.4, 7, 4.4)); thing('Rf_Skylight', 34.6, Y, 163.6, 90, .9, None, (4, 1.6, 5.8), mat='Glass'); thing('Rf_WashSink', 60, Y, 170 if False else 174.6, -90, .8); solid(59, 61.2, Y, Y + 2.4, 172.6, 176.6, 'Concrete'); aerial(31.4, Y, 176.4, 9, 1.4); B.put('Drum', (47.4, Y, 183.6), 0, 1, .5); solid(46.6, 48.2, Y, Y + 2.9, 182.8, 184.4, 'Plastic'); lay('soft', 47.4, Y, 183.6, 3, 3)
B.lathe('!120,96,78,CorrodedMetal', (55.3, 53.2, 185.2), [(.0001, -.2), (.45, -.2), (.45, .2), (.0001, .2)], 10, 4); B.tube('!120,96,78,CorrodedMetal', [(55.3, 52.6, 185.2), (55.3, 53.4, 185.2)], .12, 5)

# ================================================================ R6, R7 with the corridor
Y = 39
B.box(STONE, 49.6, 53.9, 46, 46.5, 230.6, 234.4, 12); [B.lathe(TILE, (x, 46.5, 232.5), [(.5, 0), (.42, 1.5), (.55, 1.7)], 8, 5) for x in (51, 52.6)]; B.dirt('runs', (50, 41, 231), (0, 0, 3), (0, 4.8, 0)) if False else None
thing('Rf_Cooler', 32.6, Y, 236, 0, .95, None, (5.2, 3.4, 3.8)); thing('Rf_VentTurbine', 56, Y, 227.4, 0, 1, .5, (1.6, 2.6, 1.6)); thing('Rf_GasTank', 32, Y, 228.4, 0, .95, None, (4.4, 2.6, 2.7)); aerial(56.6, Y, 238.6, 8, .5)
Y = 38
frame('W', 258, Y, 46, 4.4 if False else 8, 7); B.box('M3_Wood#176,196,190', 41.8, 46, 38, 45, 262.1, 262.35, 6); front('DoorSteel', 43.9, 38, 262.1, 'N', (1.16, .97, .5)); thing('Rf_WaterTank', 33.4, Y, 260, 0, .95, None, (4.2, 7, 4.2)); B.put('Sq_PlantCans', (34.4, Y, 250.6), 90, 1); solid(33.4, 35.4, Y, Y + 1, 249, 252.4, 'Rubber'); rods(47, 46.5, 253.8, 2.6, .35); rods(61.6, 46.5, 262.4, 2.8, .35); aerial(56, 46.5, 258, 7.5, 2)
OUT['hide'] += ['FlatDark', 'FlatDoor', 'GasBottle', 'ShoeShelf', 'Shutter']; Y = 28
CW = 'M3_PlasterLime#232,226,212'  # the walls inside are painted: light over an oil band as high as a hand
for d, w, a0, a1 in (('S', 254, 60, 98), ('N', 262, 60, 98), ('E', 90, 230, 254), ('W', 98, 230, 262)):
    lo, hi = (a0, a1); o = .03; p = on(d, lo, Y, w, o), on(d, hi, Y, w, o); r, l = (p[1], p[0]) if (p[1] - p[0]) @ A3(*ALONG[d]) > 0 else (p[0], p[1]); B.face('M3_PlasterBlue#206,216,222', [l, r, r + A3(0, 3.2, 0), l + A3(0, 3.2, 0)], 13); B.face(CW, [l + A3(0, 3.2, 0), r + A3(0, 3.2, 0), r + A3(0, 9.4, 0), l + A3(0, 9.4, 0)], 13); B.dirt('foot', l, r - l, A3(0, 2.2, 0), off=.06); B.dirt('runs', l + A3(0, 4.4, 0), r - l, A3(0, 5, 0), off=.06)
B.dirt('foot', (62, Y, 254.2), (0, 0, 0.001), (0, .001, 0)) if False else None
for x in (67.9, 75.9, 85.9): frame('S', x, Y, 254, 3.8, 7.2, STONE, .3, .14); B.box('!28,30,34,SmoothPlastic', x - 1.9, x + 1.9, Y, Y + 7.2, 254.03, 254.06, 6)
for n in (1, 2, 3): leaf(f'FlatDoor{n}', 'DoorWood', 'S', 3.8, 7.2)
for x in (70.4, 79.9): front('DoorWood', x, Y, 262, 'N', (.95, 1, .9))
front('DoorWood', 98, Y, 245.4, 'W', (.95, 1, .9)); front('DoorWood', 90, Y, 251.9, 'E', (.95, 1, .9)); front('Meter', 73.4, Y + 4, 262, 'N', .9); front('Meter', 82.6, Y + 4, 254, 'S', .9); B.tube('!128,134,138,Metal', [(62, Y + 8.6, 261.7), (97.6, Y + 8.6, 261.7), (97.6, Y + 8.6, 231)], .12, 5)
for x, z in ((68, 254.9), (76, 254.9), (86, 254.9), (70.4, 261.2), (79.9, 261.2)): B.put('DoorMat', (x, Y, z), 0, .9)
B.box(WOOD, 73.6, 75.6, Y + .1, Y + 2.3, 260.9, 262, 5); [B.box('!%d,%d,%d,SmoothPlastic' % rd.choice([(60, 50, 44), (84, 92, 104), (150, 140, 126), (40, 42, 46)]), 73.8 + i * .45, 74.1 + i * .45, Y + 2.3, Y + 2.62, 260.95, 261.75, 4) for i in range(4)]; B.put('Rf_GasBottle', (90.8, Y, 241.3), 90, .92); B.put('PlantSmall', (97.3, Y, 238), 0, 1.3, .3); lay('soft', 74.6, Y, 261.2, 3.4, 2); lay('soft', 90.9, Y, 241.3, 2, 2)
for x in (64.6, 72, 82, 88.6): lay(rd.choice(['dry', 'damp']), x, Y, 258, 6, 5, rd.uniform(0, 90))
for x in (70.5, 80.5): line_((x, 254), (x, 262), 36.2)
for x, z, k, c in ((70.5, 256.1, 'SheetA', None), (70.5, 260, 'SheetB', None), (80.5, 256.1, 'SheetB', [206, 216, 226]), (80.5, 260, 'SheetA', None)): sheet(k, x, 36.1, z, 90, c)
for z, x, c in ((249, 96.2, None), (240, 91.8, [226, 216, 204])): line_((90, z), (98, z), 36.2); sheet('SheetB', x, 36.1, z, 0, c)
for x in (89.7, 98.3): front('WinShut', x, 29.4, 229, 'N', (.86, 1.3, .6))
B.box(WOOD, 91.3, 96.7, 29.4, 29.55, 228.7, 230.2, 6); [B.box(WOOD, x, x + 4.6, 27.38 if False else 37.2, 37.4, 254, 262, 7) for x in ()]
B.box(TIN, 61.6, 84.4, 38, 38.14, 252.6, 263.4, 9)
for d, w in (('N', 253), ('S', 263)):
    for x in (67, 78): front('WinSmall', x, 31, w, d)
for z in (253, 263): B.tube(IRON, [(62, 27, z), (70, 21, z)], .2, 5); B.tube(IRON, [(84, 27, z), (76, 21, z)], .2, 5)
rm = by['ShaftRim'][0]; [aerial(x, 38, z, 8, x) for x, z in ((88, 260), (101, 234))]; B.put('Rf_WaterTank', (100.4, 38, 246), 0, 1, .5); B.put('Rf_StairHouse', (88, 38, 240), 180, .95, None, skip=('Bulb',))
B.put('Hd_CanBench' if False else 'Sq_PlantCans', (94, 38, 256), 0, .001) if False else None

# ================================================================ R8: his own post
OUT['hide'] += ['PostChair', 'PostStroke', 'PostRoof', 'Bar:post']; Y = 28
thing('Rf_Pipes', 86, Y, 224, 90, .9, None, (1.2, .6, 9)); basket(101.6, Y, 221.6, (214, 222, 230)); solid(100.4, 102.8, Y, Y + 1.4, 220.8, 222.6, 'Fabric'); til = lambda z: 42 - (z - 187) * 14 / 32
for x in (84.2, 103.8): B.tube(TILE, [(x, til(187) + .1, 187), (x, til(219) + .1, 219)], .42, 6, 4)
B.box(TILE, 84, 104, 41.4, 42.15, 186.6, 187.2, 9); B.put('Rf_DishSmall', (101, til(200) - .2, 200), 0, 1); B.box('M3_BrickHollow', 85.4, 88, 33, 44, 200, 202.6, 9); B.box(STONE, 85, 88.4, 44, 44.4, 199.6, 203, 12)
for b in (dict(x=95, z=211), dict(x=90, z=193)): B.dirt('damp', (b['x'] - 3, til(b['z'] + 3), b['z'] + 3), (6, 0, 0), A3(0, 6 * 14 / 32, -6), off=.08)
Y = 42
front('DoorSteel', 95, Y, 170.5, 'W', (.95, .93, 1)); slab('R8Hut'); front('WinSmall', 98.4, Y + 3, 166, 'N'); front('Meter', 101.4, Y + 3, 166, 'N'); rods(95.8, 49.4, 174.4, 2.6, .35); aerial(100, 49.4, 169, 8, 1); B.box(STONE, 84.5, 89.2, 45.2, 45.4, 169.8, 171.6, 12); B.box(STONE, 103.15, 104.15, 47.4, 47.65, 117, 187, 12)
for a, b in ((133, 0), (155, 1), (162, 0), (180, 1)): front(('WinBricked', 'Hatch')[b], 103.3, Y + 1.4, a, 'W', .9)
for i in range(6): B.dirt('runs', (103.3, 42.4, 118 + i * 11.4), (0, 0, 11.4), (0, 4.9, 0), start=i * .3) 
for x, z in ((102.4, 178.6), (102.3, 180.2)): B.put('Drum', (x, Y, z), 0, 1, .5); lay('soft', x, Y, z, 3, 3)
solid(101.5, 103.3, Y, Y + 2.9, 177.8, 181, 'Plastic'); thing('Rf_SolarHeater', 100, Y, 158, -90, 1, None, (3.6, 3.4, 5.2)); thing('Rf_VentTurbine', 86.4, Y, 160, 0, 1, None, (1.6, 2.6, 1.6)); thing('Rf_Cooler', 100.4, Y, 136, 90, .95, None, (3.8, 3.4, 5.4)); thing('Rf_GasTank', 86.6, Y, 137.4, 90, .95, None, (2.7, 2.6, 4.4)); aerial(85.6, Y, 152, 9, .3); thing('Rf_Dome', 87.2, Y, 180, 0, 1, None, (3, 1.2, 3), mat='Glass')
for x in (85, 103): B.tube('!126,134,140,Metal', [(x, Y, 146), (x, Y + 7.4, 146)], .15, 6)
line_((85, 146), (103, 146), Y + 7.2)
for k, x in enumerate((87.2, 91.6, 96.4, 100.8)): sheet('SheetA' if k % 2 else 'SheetB', x, Y + 7.1, 146, 0, [208, 218, 226] if k == 2 else None)
# the post: an awning of sacks, a kitchen chair, a stool as table, eleven strokes. Two cups, both washed
cloth_top(tint(COTTON, (176, 164, 140)), [(84.6, 49.3, 129), (91, 49.1, 129), (91, 49.1, 117), (84.6, 49.3, 117)], .5, 6, drop=.5); [B.tube(WOOD, [(90.6, Y, z), (90.6, 49.2, z)], .12, 5) for z in (117.4, 128.6)]
B.put('ChairKitchen', (87.4, Y, 115.2), 180, 1.04); lay('soft', 87.4, Y, 115.2, 3.2, 3.4); wood_box(86, Y, 120.4, 1.6, 1.5, 1.6, 10); B.put('It_Mug', (85.8, Y + 1.5, 120.2), 20); B.put('It_Mug', (86.3, Y + 1.5, 120.7), 190); B.put('It_Flask', (85.7, Y + 1.5, 120.9), 40)
strokes('E', 127.4, 45.6, 85.3, 11, '!52,46,44,SmoothPlastic'); wood_box(86.4, Y, 125.8, 1.7, 1.2, 2.2, -6); B.put('It_Backpack' if False else 'CardboardBox', (86.3, Y + 1.2, 125.8), 10, .9, .5); lay('soft', 86.4, Y, 124, 4, 9); solid(85.3, 87.3, Y, Y + 1.4, 119.6, 121.2, 'Wood'); solid(85.4, 87.4, Y, Y + 1.2, 124.7, 127, 'Wood')

# ================================================================ R9: beans in bath tubs, the table that waits
OUT['hide'] += ['Bed', 'BedGreen', 'LongTable', 'TableLegs', 'TableCloth', 'Plate', 'Bowl', 'TableBench', 'TableShade', 'Stove', 'Bar:shade']; Y = 40
def tub(x0, x1, z0, z1, y, h):
    cx, cz, a, b = (x0 + x1) / 2, (z0 + z1) / 2, (x1 - x0) / 2, (z1 - z0) / 2; e = lambda k, q=0: [(cx + sx * (a * k - b * k) + b * k * math.cos(t), cz + b * k * math.sin(t)) for sx, t0 in ((1, -90), (-1, 90)) for t in np.radians(np.linspace(t0, t0 + 180, 7))]
    for (k0, h0), (k1, h1), st in (((.78, .28), (.97, h), '!216,216,208,SmoothPlastic'), ((.97, h), (1, h + .08), '!216,216,208,SmoothPlastic'), ((1, h + .08), (.9, h + .02), '!206,206,198,SmoothPlastic')):
        p, q = e(k0), e(k1); T = []
        for i in range(len(p)): j = (i + 1) % len(p); A, B1, C1, D1 = (p[i][0], y + h0, p[i][1]), (p[j][0], y + h0, p[j][1]), (q[j][0], y + h1, q[j][1]), (q[i][0], y + h1, q[i][1]); T += [[A, C1, B1], [A, D1, C1]]
        T = np.array(T); f = np.cross(T[:, 1] - T[:, 0], T[:, 2] - T[:, 0]); o = T.mean(1) - A3(cx, y, cz); o[:, 1] = 0; bad = (f * o).sum(1) < 0 if h1 != h + .02 else f[:, 1] < 0; T[bad] = T[bad][:, ::-1]; B.add(st, T, meshes.crease_normals(T, 50), np.zeros((len(T), 3, 2)))
    q = e(.9); B.face('M3_YardDust#150,132,116', [(p[0], y + h - .1, p[1]) for p in q[::-1]], 6); [B.box('!70,68,64,Metal', cx + s * a * .6 - .15, cx + s * a * .6 + .15, y, y + .5, cz + t * b * .5 - .12, cz + t * b * .5 + .12, 4) for s in (-1, 1) for t in (-1, 1)]; lay('soft', cx, y, cz, 2 * a + 1.6, 2 * b + 1.8)
for x0, x1, z in ((118.4, 130, 126), (113.4, 127.6, 138)):
    n = 2 if x1 - x0 < 13 else 3; w = (x1 - x0) / n
    for i in range(n):
        tub(x0 + i * w + .1, x0 + (i + 1) * w - .1, z + .05, z + 2.35, Y, 1.92)
        for k in range(3): B.put('Sq_PlantCans', (x0 + (i + .2 + k * .3) * w, Y + .9, z + 1.2), rd.uniform(0, 360), (.62, .9, .62), .4, only=None)
        for k in range(5): xx = x0 + (i + .1 + k * .2) * w; B.tube(WOOD, [(xx, Y + 1.8, z + 1.2), (xx + rd.uniform(-.1, .1), Y + 2.38, z + 1.2)], .04, 3)
B.put('Sq_PlantCans', (131.6, Y, 121), 0, 1); B.put('Rf_DryRack' if False else 'Sq_PlanterTyre', (134, Y, 128), 0, 1.1); B.put('Sq_PlanterTyre', (135, Y, 133), 60, 1); solid(132.8, 136.4, Y, Y + 1.1, 126.6, 134.2, 'Rubber'); thing('Rf_WaterTank', 134.6, Y, 146, 90, 1, None, (4.4, 7, 4.4)); thing('Rf_BlockStack', 115.4, Y, 150, 90, .9, .5, (2, 2.8, 4.8)); thing('Rf_GasTank', 134.4, Y, 153.6, 90, .95, None, (2.8, 2.6, 4.4)); aerial(136.4, Y, 115, 9, .4)
B.box(WOOD, 121, 126, 42.6, 42.98, 176, 204.8, 7); [B.box(WOOD, x, x + .35, Y, 42.6, z - .18, z + .18, 6) for x in (121.6, 125) for z in (177, 186, 195, 203.6)]
B.face(tint(COTTON, (255, 255, 255)), [(120.95, 43.01, 202.4), (126.05, 43.01, 202.4), (126.05, 43.01, 178.4), (120.95, 43.01, 178.4)], 5)
for x, s in ((120.93, 'W'), (126.07, 'E')):
    for i in range(16): z0, z1 = 178.4 + i * 1.5, 179.9 + i * 1.5; a, b = 41.9 + .22 * (i % 2), 41.9 + .22 * ((i + 1) % 2); q = [(x, a, z0), (x, b, z1), (x, 43.01, z1), (x, 43.01, z0)]; B.face(COTTON, q if s == 'W' else q[::-1], 5); B.face(COTTON, q[::-1] if s == 'W' else q, 5)
for i in range(8):
    for x in (122.2, 124.8):
        z = 180 + i * 2.9
        if (i, x) == (5, 124.8): continue  # one place is not laid. The chair stands there
        B.lathe('!226,226,220,SmoothPlastic', (x, 43.03, z), [(.0001, .05), (.32, .04), (.52, .12), (.5, .06), (.3, 0)], 10, 4); B.box('!150,154,156,Metal', x + (.64 if x > 123.5 else -.7), x + (.7 if x > 123.5 else -.64), 43.03, 43.06, z - .4, z + .4, 4); B.lathe('!150,186,196,Glass', (x + (-.75 if x > 123.5 else .75), 43.03, z + .5), [(.13, 0), (.17, .5)], 7, 4)
for z, k in ((181.6, 'CookingPot'), (190.2, 'CookingPot'), (198.6, 'BrassPot')): B.put(k, (123.5, 43.03, z), rd.uniform(0, 90), 1, .4)
for z in (185.8, 194.6): heap('!178,128,78,Sand', 123.5, 43.03, z, .75, .5, .42, 8); B.box(WOOD, 122.7, 124.3, 43.02, 43.08, z - .55, z + .55, 5)
for x in (118.2, 127.2):
    for z in (179, 192): B.box(WOOD, x, x + 1.4, 41.25, 41.6, z, z + 11, 7, ''); [B.box(WOOD, x + .2, x + 1.2, Y, 41.25, q, q + .3, 6) for q in (z + 1, z + 9.7)]; lay('soft', x + .7, Y, z + 5.5, 2.8, 13)
lay('soft', 123.5, Y, 190.4, 7.4, 31)
for k in range(5): z0, z1 = 177 + k * 5.4, 177 + (k + 1) * 5.4; cloth_top(tint(COTTON, ((226, 222, 210), (156, 178, 192))[k % 2]), [(116.6, 51.8, z1), (130.4, 51.8, z1), (130.4, 51.8, z0), (116.6, 51.8, z0)], .8, 5, drop=.45)
for x in (117, 130): [B.tube(WOOD, [(x, Y, z), (x, 52, z)], .16, 6, 6) for z in (177.4, 203.6)]; B.tube(WOOD, [(x, 51.7, 177), (x, 51.7, 204)], .12, 4)
slab('Kitchen'); front('DoorWood', 131.6, Y, 169.4, 'W', (.9, .92, 1)); front('WinShut', 134.6, Y + 2, 158, 'N'); B.put('Stove', (130.6, Y, 164.4), -90, 1.05, .4); B.put('CookingPot', (130.5, Y + 3, 164.4), 0, 1.2, .5); B.put('ChairKitchen', (130.6, Y, 174.6), -120, 1); solid(129.6, 131.4, Y, Y + 2, 173.8, 175.6, 'Wood'); lay('soft', 130.6, Y, 169, 5, 14); front('DoorSteel', 117, Y, 169.5, 'E', (.9, .88, 1)); slab('R9Hut'); rods(116.4, 47.4, 172.4, 2.6, .35)
B.dirt('runs', (131.6, 42.4, 158), (0, 0, 14), (0, 5, 0)); B.put('Bougainvillea', (137.4, 44.6, 190), -90, 1); 

# ================================================================ R10 to R12
OUT['hide'] += ['WaterTank', 'WaterTankFoot', 'Dish', 'Bar:r10']; Y = 38
for x in (115.7, 134.1): [thing('Rf_WaterTank', x, Y, z, 0 if x > 120 else 180, 1.06) for z in (262.5, 270.5)]
front('DoorSteel', 131.5, Y, 244, 'E', (.95, .94, 1)); front('WinSteel', 116.7, 38.9, 252, 'S', .85); [line_((131.5, z), (138, z), 45.4) for z in (246, 250)]; [sheet('SheetB', 134.5, 45.3, z, 0, c) for z, c in ((246, None), (250, [214, 204, 192]))]
thing('Rf_SolarPanel', 116.6, Y, 221, 180, .95, None, (6, 2.6, 4)); thing('Rf_Cooler', 134.4, Y, 224, 90, .95, None, (3.8, 3.4, 5.4)); thing('Rf_Scaffold', 134, Y, 281, 90, .9, None, (3.6, 6.8, 7.4)); thing('Pallet', 116, Y, 276.6, 4, 1); [sack(115.2 + (i % 2) * 1.9, Y + .48 + (i // 4) * .46, 275.8 + (i // 2 % 2) * 1.45, rd.uniform(-6, 6), (190, 190, 184)) for i in range(7)]; solid(114, 118, Y, Y + 1.6, 275, 278.4, 'Sand'); aerial(136.6, Y, 215, 9, .8); thing('Rf_Dome', 134.6, Y, 291, 0, 1, None, (3, 1.2, 3), mat='Glass'); thing('Rf_PipeVent', 114.4, Y, 233.6, 90, .9, None, (.8, 3.4, 2.4)); [B.put('Drum', (x, Y, z), 0, 1, .5) for x, z in ((123.4, 295.6), (125.2, 295.9))]; solid(122.6, 126, Y, Y + 2.9, 294.8, 296.7, 'Plastic')
thing('Rf_DishBig', 88, Y, 281, 190, 1); B.box(STONE, 91.8, 98.2, Y + 3.2, Y + 3.4, 295.8, 297.2, 12); thing('Rf_StairHouse', 100.6, Y, 282.6, 0, .82, None, skip=('Bulb',)) if False else None; thing('Rf_VentTurbine', 84, Y, 296.4, 0, 1, None, (1.6, 2.6, 1.6)); thing('Rf_Cooler', 101, Y, 296, 0, .9, None, (5, 3.2, 3.4)); aerial(82.4, Y, 280.6, 8, 1.7); thing('Rf_GasBottle', 81.6, Y, 283.4, 0, 1, None, (1, 3.2, 1))
for x0, x1, z0, z1 in ((36, 41, 302, 303), (44, 50, 290, 291)): B.box(STONE, x0 - .2, x1 + .2, Y + 3.2, Y + 3.42, z0 - .2, z1 + .2, 12)
thing('Rf_WaterTank', 38, Y, 288.4, 0, 1, None, (4.4, 7, 4.4)); thing('Rf_SolarHeater', 63, Y, 305.4, 20, 1, None, (5, 3.4, 3.8)); thing('Rf_BlockStack', 37.6, Y, 296.6, 90, .9, .5, (2, 2.8, 4.6)); aerial(35.8, Y, 308.6, 9, .2); thing('Rf_Dome', 64.6, Y, 299, 0, 1, None, (3, 1.2, 3), mat='Glass'); basket(39, Y, 306.4, (206, 216, 226)); solid(37.8, 40.2, Y, Y + 1.4, 305.6, 307.2, 'Fabric')

# ================================================================ SHELL: every Friday that he did not have to pay became a row of bricks. They stop in the middle of a row
Y = 30; OUT['hide'] += ['BagPile', 'Sandbags', 'BlockPile']
for x, z in ((28.8, 334.8), (48, 334.8), (67.2, 334.8), (28.8, 350.2), (48, 350.2), (67.2, 350.2)): rods(x, 51, z, 3.4, .55)
for x in (28.8, 67.2): rods(x, 40, 322.4, 3.6, .55)
for i in range(5): B.put('Rf_BlockStack', (37, Y, 331), 0, (1.08, 1, .9)) if i == 0 else None
lay('soft', 37, Y, 331, 9, 5); B.put('Rf_BlockStack', (61.5, Y, 339.5), 90, (.55, 1, 1.3)); B.put('Rf_BlockStack', (61.5, Y + 3, 339.5), 90, (.55, .95, 1.2)); lay('soft', 61.5, Y, 339.5, 5.6, 5.6)
for i in range(12): sack(51 + (i % 2) * 2, Y + (i // 4) * .85, 341.6 + (i // 2 % 2) * 1, rd.uniform(-8, 8), (186, 186, 180), 1)
B.zone = None; lay('soft', 52, Y, 342, 6.4, 4.6)
for x, z, t in ((56, 336.6, 0), (33.4, 344, 90)): thing('Rf_Scaffold', x, Y, z, t, 1, None, (8, 7.4, 3.8) if t == 0 else (3.8, 7.4, 8)) if x < 40 else None
thing('Pallet', 42, Y, 346.6, 8, 1); thing('Pallet', 42.2, Y + .5, 346.5, -4, 1, shade=0); heap('M3_YardDust#232,226,214', 37.6, Y, 337.4, 3, 1.7, 2.5, 12, 8); lay('soft', 37.6, Y, 337.4, 8, 7); B.tube(WOOD, [(36.6, Y + 1, 337), (34.7, Y + 4.4, 336.2)], .07, 4)
B.put('Rf_LadderWood', (44.6, Y, 349.6), 180, .9, None, rot=yaw(180) @ pitch(-12)); [B.put('Drum', q, 0, 1, .5) for q in ((64.6, Y, 347.6), (62.6, Y, 348))]; lay('soft', 63.6, Y, 347.8, 5, 3.6); B.box(WOOD, 30.4, 32.2, Y, Y + 2.4, 326.4, 331, 6) if False else None
for k in range(4): B.box('M3_BrickHollow', 29.7, 29.7 + [16, 12.2, 9.4, 5][k], Y + k * .72, Y + (k + 1) * .72, 333.9, 334.6, 9) if False else None
for x, z, w in ((55.5, 324, 9), (40, 326, 8), (50, 345, 10)): lay('dry', x, Y, z, w, w * .7, 20)
frame('W', 326.4, Y, 67.2, 5, 7.35, STONE, .3, .1); leaf('StairDoor', 'DoorSteel', 'W', 5, 7.3); front('Meter', 67.2, Y + 3, 331.6, 'W', 1)
B.box(RAW, 69, 79, Y, Y + .02, 323, 335, 12); front('Hatch', 79.2, Y + 3.6, 329, 'W', 1.2)
# tarp over the open side of the wall, plastic pipes, cable drum of the electrician
B.tube('!214,214,206,SmoothPlastic', [(30, Y + .2, 326), (30.2, Y + .2, 340)], .17, 6); B.tube('!214,214,206,SmoothPlastic', [(30.5, Y + .2, 325), (30.6, Y + .2, 339)], .17, 6); B.put('CableDrum', (45, Y, 339.4), 40, .7, .5); solid(43.6, 46.4, Y, Y + 2.4, 338, 340.8, 'Wood'); lay('soft', 45, Y, 339.4, 4.6, 4.6)
for x in (34, 44, 54, 62): B.box('!112,78,62,CorrodedMetal', x, x + .06, 28.9, 29.06, 320.2, 321, 4)
# yard below: sand bags, a mixer nobody has washed
for x, z, y, t in [(52.4 + i * 2.0, 313.7 + j * 1.4, k * .86, 0) for k in range(4) for i in range((4, 4, 3, 3)[k]) for j in range((4, 3, 3, 2)[k])]: sack(x + rd.uniform(-.2, .2) + (.8 if (y / .86) % 2 else 0), y, z + rd.uniform(-.15, .15) + (.5 if (y / .86) % 2 else 0), rd.uniform(-10, 10), (204, 190, 160), 1.25)
lay('soft', 55.5, .02, 315.5, 15, 10); lay('damp', 40, .02, 316, 14, 8); lay('dry', 70, .02, 315, 12, 8); B.put('Rf_BlockStack', (43, 0, 318), 0, 1, .5); B.put('Drum', (48, 0, 313.4), 0, 1, .5); B.put('Pallet', (68, 0, 317), 20, 1)
# boards at the edges: worn, nailed, not two alike (the Lips stay as bodies)
OUT['hide'] += ['Lip', 'Plank']
for b in by['Lip'] + by['Plank']:
    w, d = b['x1'] - b['x0'], b['z1'] - b['z0']; long_x = b['name'] == 'Plank' or w >= d; n = max(2, round((d if long_x else w) / .95)); y = b['y1']
    for i in range(n):
        g = (d if long_x else w) / n; e0, e1 = rd.uniform(-.25, .2), rd.uniform(-.2, .25); c = rd.choice(['#255,250,240', '#236,226,210', '#220,214,206', '#246,232,206'])
        if long_x: B.box(WOOD + c, b['x0'] - e0, b['x1'] + e1, y - .16, y + .02 + rd.uniform(0, .03), b['z0'] + i * g + .03, b['z0'] + (i + 1) * g - .03, 7, 'y', True)
        else: B.box(WOOD + c, b['x0'] + i * g + .03, b['x0'] + (i + 1) * g - .03, y - .16, y + .02 + rd.uniform(0, .03), b['z0'] - e0, b['z1'] + e1, 7, 'y')
# walkways under the gaps: a rail on the outer side, brackets below
for q in by['Ledge']:
    long_x = q['x1'] - q['x0'] > q['z1'] - q['z0']; y = q['y0']
    for i in range(4):
        t = (i + .5) / 4; a, b = ((q['x0'] + (q['x1'] - q['x0']) * t, q['z0']), (q['x0'] + (q['x1'] - q['x0']) * t, q['z1'])) if long_x else ((q['x0'], q['z0'] + (q['z1'] - q['z0']) * t), (q['x1'], q['z0'] + (q['z1'] - q['z0']) * t)); B.tube(IRON, [(a[0], y - .1, a[1]), (b[0], y - .1, b[1])], .14, 4)
OUT['blows'] += [['dust', 0, 40.4, 18, 40, 30], ['paper', -4, .6, -74, 90, 60], ['dust', 46, 37.3, 24, 26, 28], ['paper', 50, 36.4, 62, 24, 18], ['dust', 94, 42.3, 140, 16, 60], ['dust', 124, 38.3, 236, 22, 40], ['paper', 48, 38.3, 298, 28, 22], ['dust', 48, 30.3, 336, 34, 24]]
OUT['noises'] += [['spot_pigeons', 42, 40, 35, 1], ['spot_radio', -9, 42, .4, .5], ['spot_sheet', -8, 45, 12, .8], ['spot_sheet', 2, 45, 28, .8], ['spot_sheet', 94, 47, 146, .8], ['spot_fountain', FX, 3, FZ, 1], ['spot_metal', 47, 35, 98, .8], ['spot_drain', 63.5, 37, 60, .5], ['spot_fan', 38.5, 42, 98.5, .5], ['spot_ac', 61.6, 35, 143.6, .6], ['spot_ac', 32.6, 41, 236, .6], ['spot_canvas', 124, 51, 190, .8], ['spot_canvas', 88, 49, 123, .7], ['spot_birds', 124, 42, 130, .6], ['spot_ac', 100.4, 44, 136, .5], ['spot_radio', 88, 31, 253.6, .5], ['spot_ac', 101, 40, 296, .6]]
