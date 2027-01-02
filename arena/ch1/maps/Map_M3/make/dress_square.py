# ================================================================ SQUARE: looked at from the wall of LAUNDRY and through the scope
OUT['hide'] += ['StallTop', 'StallTable', 'StallRack', 'RedCap', 'Fountain', 'FountainPost', 'MarcoFrame', 'MarketTable', 'MarketCloth', 'BenchTree', 'BenchStop', 'StopSign', 'TableWall', 'TableLeg', 'TableChair', 'HandCart', 'CartBox', 'LampHead', 'TreePot', 'TreeTop', 'AwningYellow', 'ChurchDoor', 'TowerCap', 'TowerPost', 'TowerRoof', 'Bar:sq']
FX, FZ = -4, -86
def ring(r0, r1, st, y=.06, n=48, a0=0, a1=360):
    for i in range(n):
        a, b = (math.radians(a0 + (a1 - a0) * k / n) for k in (i, i + 1)); P = lambda r, t: (min(53.9, max(-65.9, FX + r * math.sin(t))), y, min(-30.1, max(-119.9, FZ + r * math.cos(t)))); B.face(st, [P(r0, a), P(r1, a), P(r1, b), P(r0, b)], 14)
DARKSTONE, PALE = 'M3_Plaza#176,172,168', 'M3_Plaza#255,250,240'
ring(8.6, 10, DARKSTONE); ring(16, 17, DARKSTONE); ring(29, 31.4, DARKSTONE, n=60)
for k in range(8):  # eight bands: the old way of the procession, all lead to the water
    t = math.radians(k * 45 + 22.5); d = A3(math.sin(t), 0, math.cos(t)); s = A3(d[2], 0, -d[0]) * .8; c = A3(FX, .065, FZ); B.face(DARKSTONE, [c + d * 10 + s, c + d * 10 - s, c + d * 29 - s, c + d * 29 + s][::-1], 14)
for x0, x1, z0, z1 in ((-66, 54, -31.6, -30), (-66, 54, -120, -118.4), (-66, -64.4, -118.4, -31.6), (52.4, 54, -118.4, -31.6)): B.face(DARKSTONE, [(x0, .055, z1), (x1, .055, z1), (x1, .055, z0), (x0, .055, z0)], 14)
for z in (-52, -74, -98):  # drains
    for x in (-52, 40): B.box(IRON, x - 1.2, x + 1.2, 0, .08, z - .35, z + .35, 4, 'y')
for x0, x1, z0, z1 in ((-70, -66, -124, -30), (54, 60, -124, -30), (-70, 58, -122, -120), (-66, 60, -30, -8)): B.box(STONE, x0, x1, -.4, .02, z0, z1, 12, 'y')
rq = random.Random(5)
for _ in range(44): lay(rq.choice(['dry', 'dry', 'damp', 'mend', 'dry']), rq.uniform(-60, 48), .09, rq.uniform(-114, -36), rq.uniform(5, 13), rq.uniform(5, 11), rq.uniform(0, 180))
for d, x0, x1, w in (('E', -122, -32, -70), ('W', -120, -32, 58), ('S', -66, 10, -122)): B.dirt('foot', on(d, x0 if d != 'E' else x1, .02, w) if d != 'W' else on(d, x0, .02, w), A3(*ALONG[d]) * (x1 - x0), A3(0, 3, 0), off=.07)

# ---- what stands there
B.put('Sq_Fountain', (FX, 0, FZ), 0, .84); lay('soft', FX, .1, FZ, 17, 17); lay('damp', FX + 1, .11, FZ + 9, 13, 7); lay('damp', FX - 9, .11, FZ + 2, 7, 12)
for n, x, z, t, k in (('Sq_TreeJacaranda', -42, -35, 0, 1), ('Sq_TreeOrange', -60, -36, 40, 1), ('Sq_TreeOrange', 20, -115, 0, 1), ('Sq_TreeOrange', 48, -40, 90, 1.05), ('Sq_TreeJacaranda', 47, -98, 60, .8), ('Sq_TreeOrange', 18, -94, 200, .95), ('Sq_TreeOrange', -28, -94, 120, .9)):
    B.put(n, (x, .1, z), t, k); lay('soft', x, .12, z, 7, 7)
    if 'Jac' in n: [B.put('Sq_Litter', (x + rq.uniform(-7, 7), .13 + i * .004, z + rq.uniform(-7, 7)), rq.uniform(0, 180)) for i in range(7)]
    for i in range(8): a, b = math.radians(i * 45), math.radians(i * 45 + 45); r = 2.5; P = lambda q, rr, y: (x + rr * math.sin(q), y, z + rr * math.cos(q)); B.face(STONE, [P(a, r, 0), P(b, r, 0), P(b, r, .7), P(a, r, .7)], 8); B.face(STONE, [P(a, r, .7), P(b, r, .7), P(b, r - .5, .7), P(a, r - .5, .7)], 8); B.face('M3_YardDust', [P(a, r - .5, .5), P(b, r - .5, .5), (x, .5, z)], 8)
B.put('Sq_Bench', (-17, 0, -46.95), 180, 1, .5); B.put('Sq_PlanterRound', (-24, 0, -45), 0); B.put('Sq_PlanterRound', (-10, 0, -44.6), 80)
for x, z, t in ((-21, -101, 0), (13, -101, 0), (13, -71, 180), (-33, -86, 90)): B.put('Sq_Bench', (x, 0, z), t, 1, .3); lay('soft', x, .1, z, 7, 4, t)
# the bus stop. The man there is the only one who ever waits. Two paper cups stand beside him: somebody was here before with coffee for two
B.put('Sq_BusStop', (-62.6, 0, -77.4), 90); B.put('Sq_Cups', (-63.1, 1.5, -76.6), 90); lay('soft', -63, .1, -76, 6, 12); B.put('TrashCan', (-62.6, 0, -69), 60, 1, .4)
LAMPS = [(46, -113, 1.12), (-38, -58, 1), (22, -72, 1), (-30, -108, 1), (22, -106, 1), (-56, -56, 1), (44, -54, 1)]
for x, z, k in LAMPS: B.put('Sq_LampPost', (x, 0, z), 30, k, .3); lay('soft', x, .1, z, 2.6, 2.6)
B.put('Sq_Kiosk', (47, 0, -72), -70); lay('soft', 47, .1, -72, 11, 11); B.put('Sq_FoodCart', (3, 0, -58), 20, 1, .6); lay('soft', 3, .1, -58, 9, 6)
B.put('Sq_ScooterBox', (42, 0, -80), 70, 1, .4); B.put('Sq_Scooter', (43, 0, -83.4), 80, 1, .4); B.put('Sq_Scooter', (-57, 0, -44), 200, 1, .4)
# TABLE: a man alone, the second chair is empty
for x, z, chairs in ((-62, -105, ((-59.1, 0, -90),)), (-60, -113, ((-57.6, .4, -80), (-62.4, -.3, 95))), (-54.6, -109, ((-52.4, 0, -90), (-54.6, 2.4, 180)))):
    B.put('Sq_CafeTable', (x, 0, z), 0, 1.08); lay('soft', x, .1, z, 6, 6)
    for cx, dz, t in chairs: B.put('Sq_CafeChair', (cx, 0, z + dz), t, 1.05, .6)
B.put('Sq_CafeChair', (-64.4, 0, -105.2), 85, 1.05, .6); B.put('Sq_Cups', (-62, 2.62, -105), 0); B.put('Sq_Parasol', (-60, 0, -115.6), 0, .9); B.put('Sq_Parasol', (-52.4, 0, -112), 30, .95)

# ---- stalls
B.put('Sq_StallFruit', (16, 0, -60.2), 0); lay('soft', 16, .1, -60, 12, 9)
B.put('Sq_StallClothes', (34, 0, -60.2), 0, 1, None, tint=(208, 214, 222)); lay('soft', 34, .1, -60, 12, 8)
B.put('Sq_StallShut', (-44, 0, -78.2), 0); lay('soft', -44, .1, -78, 12, 7)
for x, z, n in ((12, -56, 'Sq_CrateLimes'), (13.9, -55.8, 'Sq_CrateOranges'), (21.4, -57.4, 'Sq_CrateAvocados'), (21.6, -59, 'Sq_CratesEmpty'), (9.6, -60.6, 'Sq_CratesEmpty'), (39.4, -57.6, 'Sq_CratesEmpty'), (-37.8, -76, 'Sq_CratesEmpty')): B.put(n, (x, 0, z), rq.uniform(-20, 20))
def table(x0, x1, z0, z1, y=3, st=WOOD, cloth=None):
    B.box(st, x0, x1, y - .18, y, z0, z1, 7, '', True)
    for u in (x0 + .2, x1 - .2):
        for v in (z0 + .2, z1 - .2): B.tube(WOOD, [(u, 0, v), (u, y - .1, v)], .13, 4)
    if cloth:
        e = .06; B.face(cloth, [(x0 - e, y + .02, z1 + e), (x1 + e, y + .02, z1 + e), (x1 + e, y + .02, z0 - e), (x0 - e, y + .02, z0 - e)], 5); B.box(cloth, x0 - e, x1 + e, y - 1.9, y + .02, z0 - e, z1 + e, 5, 'yY')
# the bread stand
table(28, 36, -98, -94.6, 3, WOOD, tint(COTTON, (214, 224, 232))); cloth_top(tint(COTTON, (196, 210, 222)), [(27, 7.4, -94.2), (37, 7.4, -94.2), (37, 8.3, -101), (27, 8.3, -101)], .5); lay('soft', 32, .1, -97, 12, 9)
for i in range(26): x, z = 28.8 + (i % 9) * .8, -95.3 - (i // 9) * .95; B.zone = None; heap('!178,128,78,Sand', x, 3.02, z, .34, .36, .5 if i // 9 else .36, 6)
for x in (29, 35): B.put('Sq_CratesEmpty', (x, 0, -99.8), 10)
# the tool stall: what is left of a burnt shop. Marco's cart, his boxes, his caps. The frame leans where everybody can see it
S0, S1, SB, SF = -36, -24, -76, -67
table(-35, -25, -70, -67.5, 3, WOOD, tint(COTTON, (168, 176, 178))); lay('soft', -30, .1, -71, 16, 13)
for i, (c, a, b) in enumerate((((226, 224, 214), 0, 1), ((150, 172, 186), 1, 2), ((226, 224, 214), 2, 3), ((150, 172, 186), 3, 4))): cloth_top(tint(COTTON, c), [(S0 + a * 3, 8.3, SF + .1), (S0 + b * 3, 8.3, SF + .1), (S0 + b * 3, 8.7, SB), (S0 + a * 3, 8.7, SB)], .15, 5, drop=.25)
for i, x in enumerate((-33, -31, -29, -27)):  # the caps: a pile that gets lower towards one end
    for k in range((3, 3, 2, 1)[i]): B.put('FilmCap', (x + rq.uniform(-.1, .1), 3.05 + k * .26, -68.9), 180 + rq.uniform(-25, 25), 1, None)
B.put('RedCart', (-37.6, 0, -71.6), 75, 1, .5); B.put('Hd_ToolBox', (-26.2, 3.02, -69), 170, 1, .4)
for i in range(7): x = -34.6 + i * 1.5; B.box(STEEL, x - .06, x + .06, 4.2, 5.6 + rq.uniform(-.4, .4), -74.86, -74.8, 4); B.box(WOOD, x - .1, x + .1, 3.4, 4.3, -74.9, -74.76, 4)
B.box(WOOD, -35, -25, 1, 6.4, -75.6, -75, 7); B.box('!90,96,100,Metal', -32.4, -30, 3.02, 3.4, -69.7, -69.2, 4)
B.box('!92,72,54,Wood', -34, -32.6, 3.02, 4.12, -68.2, -68.06, 4); OUT['frame'] = dict(x0=-33.88, x1=-32.72, y0=3.14, y1=4, z=-68.04)
B.put('SodaBottle', (0, -50, 0)) if False else None
# the hand cart
B.box(WOOD, -14, -9, 1.7, 1.9, -75, -72, 7, '', True); [B.box(WOOD, -14, -9, 1.9, 2.7, z, z + .12, 7) for z in (-75, -72.12)]; B.box(WOOD, -14, -13.88, 1.9, 2.7, -75, -72, 7); [B.tube(WOOD, [(-9.2, 1.8, z), (-6.6, 2.6, z)], .11, 4) for z in (-74.6, -72.4)]; B.tube(WOOD, [(-9.6, 1.7, -73.5), (-9.4, 0, -73.5)], .12, 4)
for z in (-75.3, -71.7):
    c = [(-11.8 + 1.15 * math.sin(math.radians(a)), 1.15 + 1.15 * math.cos(math.radians(a)), z) for a in range(0, 361, 30)]; B.tube('!44,46,48,Metal', c, .1, 4)
    for a in range(0, 180, 45): q = A3(math.sin(math.radians(a)), math.cos(math.radians(a)), 0) * 1.1; B.tube(WOOD, [A3(-11.8, 1.15, z) - q, A3(-11.8, 1.15, z) + q], .06, 4)
for x, z, y in ((-12.4, -74, 1.9), (-10.8, -73.9, 1.9), (-12.3, -72.8, 1.9), (-12, -73.9, 3.1)): B.put('CardboardBox', (x, y, z), rq.uniform(60, 120), 1.05, .4)
lay('soft', -11.6, .1, -73.5, 7, 5)
# pigeons: she has fed them, they are all on one side of him
for i in range(22): a, r = rq.uniform(0, 6.3), rq.uniform(.4, 3.4); pigeon(-3 + r * 1.6 * math.sin(a), .1, -73.6 + r * .8 * math.cos(a), rq.uniform(0, 360), -.3 if i % 3 else 0)
for x, z in ((-9.8, -83), (1.5, -82.2), (-1, -92)): pigeon(x, 1.6, z, rq.uniform(0, 360))

# ---- ground floors
def awning(d, a, wall, w, deep, y, c, c2=None):
    p = lambda i, o, h: on(d, a, y + h, wall) + A3(*ALONG[d]) * i + A3(*OUTW[d]) * o; n = max(1, round(w / 1.6)) if c2 else 1
    for k in range(n): u, v = -w / 2 + w * k / n, -w / 2 + w * (k + 1) / n; cloth_top(tint(COTTON, c if k % 2 == 0 or not c2 else c2), [p(u, deep, -1.3), p(v, deep, -1.3), p(v, .1, 0), p(u, .1, 0)], .12, 4 if n > 1 else 6, drop=.6)
    for u in (-w / 2, w / 2): B.tube(IRON, [p(u, .1, -2.4), p(u, deep, -1.3)], .06, 3)
def strokes(d, a, y, wall, n, c='!226,222,210,SmoothPlastic'):
    """one stroke for every Friday that was paid, five make a bundle"""
    for i in range(n):
        k = i % 5; o = on(d, a, y - .9 * (i // 25), wall, .06) + A3(*ALONG[d]) * ((i // 5 % 5) * .95 + k * .17); r = A3(*ALONG[d])
        if k < 4: B.face(c, [o, o + r * .07, o + r * .07 + A3(0, .62, 0), o + A3(0, .62, 0)], 5)
        else: o = o - r * .75 + A3(0, .12, 0); B.face(c, [o, o + r * .8 + A3(0, .34, 0), o + r * .8 + A3(0, .42, 0), o + A3(0, .08, 0)], 5)
for d, wall, row in (('S', -122, (('Roller', -60, 23), ('DoorWood', -52.6, 0), ('WinGrille', -45.6, 0), ('DoorSteel', -37, 0), ('WinGrille', -20.6, 0), ('Roller', -9.4, 19), ('Roller', -2, 23), ('DoorWood', 5, 0))),
        ('E', -70, (('WinGrille', -118, 0), ('DoorWood', -111.4, 0), ('Roller', -103.6, 23), ('Roller', -96.8, 0), ('DoorWood', -86, 0), ('Roller', -79, 22), ('Roller', -71.6, 7), ('WinBricked', -65, 0), ('DoorSteel', -54, 0), ('WinSteel', -47, 0), ('Roller', -38, 23))),
        ('W', 58, (('Roller', -115.6, 21), ('DoorWood', -108, 0), ('WinGrille', -101.4, 0), ('Roller', -95.4, 23), ('DoorWood', -84, 0), ('Roller', -76, 23), ('DoorWood', -69, 0), ('WinGrille', -63.6, 0))), ('W', 60, (('Roller', -51.6, 18), ('DoorWood', -43.4, 0), ('WinGrille', -36.4, 0)))):
    for n, a, s in row:
        front(n, *on(d, a, 2 if n[0] == 'W' else 0, wall), d)
        if s: strokes(d, a + (3.4 if d in 'SW' and d == 'S' else -3.4 if d == 'W' else 3.4) * (1 if d != 'E' else 1), 4.6, wall, s)
awning('S', -9.4, -122, 7, 4, 9, (186, 200, 208), (232, 230, 222)); awning('S', -60, -122, 7, 3.6, 9, (206, 194, 176)); awning('E', -103.6, -70, 7, 3.6, 9, (156, 176, 172), (228, 226, 216)); awning('E', -79, -70, 7, 3.4, 9, (214, 210, 200)); awning('W', -115.6, 58, 7, 3.4, 9, (150, 170, 188), (230, 228, 220)); awning('W', -51.6, 60, 7, 3.6, 9, (196, 184, 170))
# arches in front of EastB: a deep shade with light behind it
for z in (-83.3, -74, -64.7): B.put('Tn_Arcade', (54.4, 0, z), -90, (.933, 1, 1), tint=(226, 220, 208))
B.face(TILE, [(53.2, 9.7, -88.6), (53.2, 9.7, -59.4), (58.1, 12.4, -59.4), (58.1, 12.4, -88.6)], 9); B.face(WOOD, [(53.2, 9.5, -88.6), (58.1, 12.2, -88.6), (58.1, 12.2, -59.4), (53.2, 9.5, -59.4)], 7); B.box(PLAIN['LimeOld'], 54.4, 58, 0, 9.6, -88.3, -87.7, 13); B.box(PLAIN['LimeOld'], 54.4, 58, 0, 9.6, -60.3, -59.7, 13)
# the optician's sign: a pair of iron glasses as wide as a door is high. They look straight at LAUNDRY
for s in (-1, 1):
    c = A3(-2 + s * 2.6, 19.4, -119.8); B.tube('!64,70,76,Metal', [c + A3(2.1 * math.sin(t), 2.1 * math.cos(t), 0) for t in np.linspace(0, 2 * math.pi, 25)], .22, 5); q = [c + A3(2 * math.sin(t), 2 * math.cos(t), 0) for t in np.linspace(2 * math.pi, 0, 17)[:-1]]; B.face('!150,190,206,Glass,0.35', q[::-1], 6); B.tube('!64,70,76,Metal', [c + A3(s * 2.1, .5, 0), c + A3(s * 2.9, .9, -.4), c + A3(s * 2.9, .8, -2.3)], .15, 4)
B.tube('!64,70,76,Metal', [(-4.1 + 1.6, 19.6, -119.8), (-2, 20.2, -119.8), (-.1 - 1.4, 19.6, -119.8)], .18, 5); [B.tube('!64,70,76,Metal', [(x, 21.4, -119.8), (x, 22.6, -122)], .08, 4) for x in (-4.6, .6)]
B.zone = None
# the yellow awning
B.zone = 'awning'
for k in range(6): u = -34 + k * 17 / 6; cloth_top(tint(COTTON, (246, 202, 70) if k % 2 == 0 else (240, 190, 52)), [(u, 9, -113.7), (u + 17 / 6, 9, -113.7), (u + 17 / 6, 10.4, -121.9), (u, 10.4, -121.9)], .3, 5, drop=.9)
B.zone = None; B.tube(WOOD, [(-34, 9, -113.9), (-17, 9, -113.9)], .12, 4); lay('soft', -26, .1, -118, 20, 12); B.box('!30,32,36,SmoothPlastic', -28, -24, 0, 7, -121.96, -121.9, 6)
for q in ((-28.5, -28, 0, 7.4), (-24, -23.5, 0, 7.4), (-28.5, -23.5, 7, 7.6)): B.box(STONE, q[0], q[1], q[2], q[3], -122, -121.6, 8)
B.put('Sq_CrateLimes', (-32.4, 0, -120.6), 0); B.put('Sq_CratesEmpty', (-30.4, 0, -120.8), 90); B.put('Bucket' if False else 'Sq_PlantCans', (-20.8, 0, -120.9), 0, 1, .5)

# ---- church: the only house here that was painted this year
CH = 'M3_PlasterLime#255,254,250'; F = -126
for x0, x1 in ((28.2, 30.6), (49.4, 51.8), (33.6, 35.2), (44.8, 46.4)): B.box(CH, x0, x1, 0, 30 if x0 in (28.2, 49.4) else 14.6, F, F + .7, 13, 'z'); B.box(STONE, x0 - .25, x1 + .25, 0, 1.6, F, F + 1, 12, 'z'); y = 30 if x0 in (28.2, 49.4) else 14.6; B.box(STONE, x0 - .3, x1 + .3, y - .9, y, F, F + 1.05, 12, 'z')
for y0, y1, x0, x1, o in ((14.6, 15.7, 32.8, 47.2, 1.3), (15.7, 16.3, 32.2, 47.8, 1.8), (30, 31.4, 27.4, 52.6, 1.2), (31.4, 32.1, 27, 53, 1.7)): B.box(STONE, x0, x1, y0, y1, F, F + o, 12, 'z')
C = [(28, 38), (28, 40.4), (31, 40.4), (33, 41.6), (35, 44.6), (37.6, 46.4), (40, 47), (42.4, 46.4), (45, 44.6), (47, 41.6), (49, 40.4), (52, 40.4), (52, 38)]
for z, s in ((F, 1), (F - 2, -1)):
    P = [(x, y, z) for x, y in C]; c = (40, 38, z); [B.face(CH, ([c, b, a] if s > 0 else [c, a, b]), 13) for a, b in zip(P, P[1:])]
for a, b in zip(C[1:], C[2:-1] + [C[-2]]):
    if a != b: B.face(STONE, [(a[0], a[1] + .35, F + .3), (b[0], b[1] + .35, F + .3), (b[0], b[1] + .35, F - 2.3), (a[0], a[1] + .35, F - 2.3)], 12); B.face(STONE, [(a[0], a[1] - .15, F + .3), (b[0], b[1] - .15, F + .3), (b[0], b[1] + .35, F + .3), (a[0], a[1] + .35, F + .3)], 12)
B.put('ChurchCross', (40, 47.2, F - 1), 0, 1.1); B.put('ChurchDoor', (40, 1.6, F + .15), 0, .95, .5)
for r, st, o in ((2.9, STONE, .55), (2.3, CH, .35)): B.tube(st, [(40 + r * math.sin(t), 22.6 + r * math.cos(t), F + o * .5) for t in np.linspace(0, 2 * math.pi, 25)], .42, 5)
B.face('!48,62,80,Glass', [(40 + 2.2 * math.sin(t), 22.6 + 2.2 * math.cos(t), F + .1) for t in np.linspace(2 * math.pi, 0, 21)[:-1]][::1], 6); [B.tube(STONE, [(40 - 2.2 * math.sin(t), 22.6 - 2.2 * math.cos(t), F + .16), (40 + 2.2 * math.sin(t), 22.6 + 2.2 * math.cos(t), F + .16)], .1, 4) for t in (0, math.pi / 4, math.pi / 2, 3 * math.pi / 4)]
for x in (31.9, 48.1): B.box(STONE, x - 1.1, x + 1.1, 18, 18.5, F, F + .8, 12, 'z'); B.box('!44,54,68,Glass', x - .8, x + .8, 18.5, 25, F, F + .08, 6, 'z'); [B.box(STONE, *q, F, F + .4, 12, 'z') for q in ((x - 1.2, x - .8, 18.5, 25.4), (x + .8, x + 1.2, 18.5, 25.4), (x - 1.2, x + 1.2, 25, 25.8))]
gable(28, 52, -166, -128, 32, CH, 7, 1, TILE, 'z'); B.dirt('runs', (28, 23.2, F), (24, 0, 0), (0, 6.8, 0), off=.75); B.dirt('foot', (28, 0, F), (24, 0, 0), (0, 3.4, 0), off=.72)
for x, z, t in ((34, -122.6, 0), (46.4, -122.8, 0)): B.put('PotBig', (x, 1.6, z), 0, .9); B.put('AgaveSmall', (x, 3.1, z), 0, .7, .4)
# tower
TX, TZ, W2 = 21, -131, 7; TW = CH
for y0, y1, o in ((23.4, 24.6, .5), (46.8, 48, .5), (48, 50.2, .9), (60.8, 61.6, .5), (61.6, 62.6, 1.1)): B.box(STONE, TX - W2 - o, TX + W2 + o, y0, y1, TZ - W2 - o, TZ + W2 + o, 12)
for sx in (-1, 1):
    for sz in (-1, 1):
        for k in range(17): y = 1 + k * 2.75; q = 1.9 if k % 2 else 1.2; r = 3.1 - q; x, z = TX + sx * W2, TZ + sz * W2; B.box(STONE, *sorted((x - sx * q, x + sx * .14)), y, y + 1.4, *sorted((z - sz * r, z + sz * .14)), 12, 'yY') if not (22 < y + 1 < 25.5) else None
        x, z = TX + sx * (W2 - 1.1), TZ + sz * (W2 - 1.1); B.box(CH, x - 1.1, x + 1.1, 50.2, 60.8, z - 1.1, z + 1.1, 13, 'yY'); B.box(STONE, x - 1.35, x + 1.35, 50.2, 51, z - 1.35, z + 1.35, 12)
# round arches over the four openings
for d in 'SNEW':
    n = 10; r = W2 - 2.2; y0 = 60.8 - r - .2; w_ = TX + W2 if d == 'E' else TX - W2 if d == 'W' else TZ + W2 if d == 'S' else TZ - W2; mid = TX if d in 'SN' else TZ
    for back in (0, 1):
        for i in range(n):
            t0, t1 = math.pi * i / n, math.pi * (i + 1) / n; p = lambda t, k: on(d, mid, 0, w_, -2.2 * back) + A3(*ALONG[d]) * (-r * math.cos(t)) + A3(0, (y0 + r * math.sin(t)) if k else 60.8, 0); q = [p(t0, 1), p(t1, 1), p(t1, 0), p(t0, 0)]; B.face(CH, q if not back else q[::-1], 13)
    for i in range(n):
        t0, t1 = math.pi * i / n, math.pi * (i + 1) / n; p = lambda t, o: on(d, mid, 0, w_, -o) + A3(*ALONG[d]) * (-r * math.cos(t)) + A3(0, y0 + r * math.sin(t), 0); B.face(CH, [p(t0, 2.2), p(t1, 2.2), p(t1, 0), p(t0, 0)], 13)
B.lathe(TILE, (TX, 62.6, TZ), [(7.6, 0), (6.9, 1.6), (5.4, 4.2), (3.4, 6.6), (1.1, 8.2), (.0001, 8.5)], 12, 9, 15, 375); B.tube(STONE, [(TX, 70.6, TZ), (TX, 72, TZ)], [.8, .4], 8, 8); B.tube(IRON, [(TX, 72, TZ), (TX, 76.4, TZ)], .13, 4); B.tube(IRON, [(TX - 1.3, 74.9, TZ), (TX + 1.3, 74.9, TZ)], .13, 4)
B.tube(WOOD, [(TX - 5.6, 60.3, TZ), (TX + 5.6, 60.3, TZ)], .42, 6, 6)
for y in (12, 32, 40): 
    for d, w_, mid in (('S', TZ + W2, TX), ('E', TX + W2, TZ), ('W', TX - W2, TZ)): q = on(d, mid, y, w_); B.box('!40,48,58,SmoothPlastic', *sorted((q[0] - (.6 if d == 'S' else 0) - .05 * OUTW[d][0], q[0] + (.6 if d == 'S' else 0) + .05 * OUTW[d][0])), y, y + 3.6, *sorted((q[2] - (0 if d == 'S' else .6) - .05 * OUTW[d][2], q[2] + (0 if d == 'S' else .6) + .05 * OUTW[d][2])), 6); front('WinBricked', q[0], y - .1, q[2], d, (.6, 1.24, .8)) if False else None
for d, w_, mid in (('S', TZ + W2, TX), ('E', TX + W2, TZ), ('W', TX - W2, TZ)): B.dirt('runs', on(d, mid, 38, w_) - A3(*ALONG[d]) * 7, A3(*ALONG[d]) * 14, A3(0, 8.8, 0), off=.2); B.dirt('runs', on(d, mid, 14, w_) - A3(*ALONG[d]) * 7, A3(*ALONG[d]) * 14, A3(0, 9.4, 0), off=.2, start=.4)
for x, y, z in ((16, 50.2, -123.4), (18, 50.2, -123.3), (26.4, 50.2, -123.5), (34, 32.1, -124.7), (36, 32.1, -124.7), (43, 32.1, -124.8)): pigeon(x, y, z, R.uniform(0, 360))

# ---- the feast is over: strings of paper from the fountain to the lamps, wires over the corners
for a, b in (((-38, -58), (22, -72)), ((22, -72), (22, -106)), ((-30, -108), (-38, -58)), ((-30, -108), (22, -106)), ((-56, -56), (-38, -58))):
    p, q = A3(a[0], 12, a[1]), A3(b[0], 12, b[1]); l = np.linalg.norm(q - p); n = max(1, round(l / 19.8)); t = -math.degrees(math.atan2(q[2] - p[2], q[0] - p[0]))
    for k in range(n): m = p + (q - p) * (k + .5) / n; OUT['swings'].append(dict(name='Sq_Flags20', at=[float(v) for v in m], yaw=t, scale=l / n / 19.81, sway=7))
for a, b, s in (((-70, 27, -80), (-40, 29, -122), 2), ((-70, 26, -64), (-70, 24.6, -58), .3), ((60, 24, -40), (74, 28, -20), 1), ((58, 27, -70), (52, 31, -126), 2.4), ((10, 26, -122), (14, 30, -124), .4), ((-70, 26, -100), (-66, 28, -122), .8), ((-46, 27, -8), (-25, 39, 6), 1.6)): [B.sag(A3(*a) + A3(0, -.4 * k, .3 * k), A3(*b) + A3(0, -.4 * k, 0), s * (1 + .2 * k), .05) for k in range(2)]

# ================================================================ FAR 1 2 3: told apart at the first look, nothing behind a man
OUT['hide'] += ['BankTank', 'BankCrate', 'HotelLetterH', 'HotelLetterO', 'HotelLetterE', 'HotelLetterL', 'HotelLetterT', 'HotelRail', 'HotelCrate', 'TheaterLight', 'Bar:far']
def edge(n, h=.45): q = by[n + 'House'][0]; t = by[n + 'HouseRoof'][0]['y1']; w = next(x for x in HOUSES if x['n'] == n + 'House')['st']; parapet(q['x0'], q['x1'], q['z0'], q['z1'], t, h, w); [front('Cornice', *on(d, SIDES[d](dict(x0=q['x0'], x1=q['x1'], z0=q['z0'], z1=q['z1']))[0] + (i + .5) * ((q['x1'] - q['x0'] if d == 'S' else q['z1'] - q['z0']) / k), t - 1.4, SIDES[d](dict(x0=q['x0'], x1=q['x1'], z0=q['z0'], z1=q['z1']))[2]), d, ((q['x1'] - q['x0'] if d == 'S' else q['z1'] - q['z0']) / k / 9.14, 1.2, 1.4)) for d in 'SEW' for k in [max(1, round((q['x1'] - q['x0'] if d == 'S' else q['z1'] - q['z0']) / 9.14))] for i in range(k)]
edge('FAR1'); edge('FAR2'); edge('FAR3')
# bank: a round tank on tall legs, the crate stands in its shade
tx, tz = -117.2, -110.7; B.lathe('M3_Tin#196,204,208', (tx, 58.4, tz), [(.0001, 0), (4.5, 0), (4.5, 5.4), (4.8, 5.5), (.4, 7.6), (.0001, 7.7)], 16, 9); [B.tube('!112,92,80,CorrodedMetal', [(tx + 4.55 * math.sin(t), y, tz + 4.55 * math.cos(t)) for t in np.linspace(0, 2 * math.pi, 17)], .12, 4) for y in (59.6, 61.4, 63.2)]
for sx in (-1, 1):
    for sz in (-1, 1): B.tube(IRON, [(tx + sx * 4.4, 50, tz + sz * 4.1), (tx + sx * 3.6, 58.4, tz + sz * 3.4)], .26, 6)
for (a, b), (c, d_) in ((((-1, 1), (1, 1))), ((1, 1), (1, -1)), ((-1, 1), (-1, -1))): B.tube(IRON, [(tx + a * 4, 54.4, tz + b * 3.8), (tx + c * 4, 54.4, tz + d_ * 3.8)], .12, 4)
for z in (-1, 1): B.tube(IRON, [(tx + z * 4.4, 50, tz - 4.1), (tx + z * 3.6, 58.2, tz + 3.4)], .08, 3)
B.box(WOOD, -118, -116, 50, 51.5, -111, -109, 7); B.tube(STEEL, [(-113.6, 50, -106.8), (-113.6, 58.4, -107)], .14, 5); B.put('Drum', (-126, 50, -118), 0); aerial(-128.6, 50, -121, 9, .4)
# store: iron letters S T . R E on a frame. The O lies on the roof: he unscrewed it to see the square
LET = dict(S=((-1.3, -.7, 2.5, 4.7), (.7, 1.3, .3, 2.5), (-1.2, 1.2, 0, .65), (-1.2, 1.2, 2.2, 2.85), (-1.2, 1.2, 4.35, 5)), T=((-.3, .3, 0, 4.35), (-1.3, 1.3, 4.35, 5)), R=((-1.3, -.7, 0, 5), (.7, 1.3, 2.5, 4.7), (.6, 1.2, 0, 2.2), (-.7, 1.1, 2.2, 2.85), (-.7, 1.1, 4.35, 5)), E=((-1.3, -.7, 0, 5), (-.7, 1.2, 0, .65), (-.7, .8, 2.2, 2.85), (-.7, 1.2, 4.35, 5)))
for c, x in zip('STRE', (-22.8, -19.1, -11.7, -8)):
    for a, b, y0, y1 in LET[c]: B.box('!214,204,184,Metal', x + a, x + b, 56.5 + y0, 56.5 + y1, -181, -180.5, 9); B.box('!120,88,70,CorrodedMetal', x + a - .07, x + b + .07, 56.5 + y0 - .07, 56.5 + y1 + .07, -181.06, -180.7, 9)
    B.tube(IRON, [(x, 60.6, -181.1), (x, 56, -184.6)], .1, 4)
    for a, b, y0, y1 in LET[c][:2]: [B.tube('!236,226,196,Glass', [((a + b) / 2 + x, 56.9 + y0 + i * .8, -180.5), ((a + b) / 2 + x, 56.9 + y0 + i * .8, -180.36)], .11, 5) for i in range(int((y1 - y0) / .8))]
B.tube(IRON, [(-24.4, 56.3, -180.8), (-6.4, 56.3, -180.8)], .16, 4); [B.tube(IRON, [(-24.4 if x < -16 else -13, y, -181.1), (-17.4 if x < -16 else -6.4, y, -181.1)], .08, 4) for x in (-20, -10) for y in (57.6, 60.4)]
for q in ((-18, -17.35, -192, -189.4), (-13.65, -13, -192, -189.4), (-17.35, -13.65, -192, -191.4), (-17.35, -13.65, -190, -189.4)): B.box('!214,204,184,Metal', q[0], q[1], 56.05, 56.5, q[2], q[3], 9)
B.box(WOOD, -17.6, -15.6, 56, 57.5, -185.6, -183.7, 7); front('DoorSteel', -22, 56, -193, 'S', .9); B.put('Rf_WaterTank', (-8.6, 56, -195), 0, .9, .5); aerial(-6, 56, -197, 7)
# depot: a long roof and the tower of the hoist beside it, no window in it at all
B.box('M3_PlasterClay#222,226,226', 106, 126, 0, 71, -174, -152, 13, 'y'); B.box(STONE, 105.4, 126.6, 71, 72, -174.6, -151.4, 12); B.box(STONE, 105.6, 126.4, 55, 55.9, -174.4, -151.6, 12)
for x in (110.4, 116, 121.6): B.box('M3_PlasterClay#206,208,208', x - 1.9, x + 1.9, 57.6, 69, -152, -151.6, 13)
for x in (106, 126): B.dirt('runs', (106, 62, -152), (20, 0, 0), (0, 9, 0), off=.45) if x == 106 else None
B.dirt('runs', (126, 60, -152), (0, 0, -22), (0, 11, 0)); aerial(110, 72, -160, 8); B.tube(IRON, [(125.4, 54, -151.4), (125.4, 72.4, -151.4)], .1, 4)
for i in range(4): x = 134 + i * 9.4; B.box(STONE, x - 2.8, x + 2.8, 24, 25, -148, -147, 12); B.box('!46,54,64,Glass', x - 2.1, x + 2.1, 25, 45, -148, -147.9, 6); [B.box(STONE, *q, -148, -147.5, 12) for q in ((x - 2.7, x - 2.1, 25, 45.6), (x + 2.1, x + 2.7, 25, 45.6), (x - 2.9, x + 2.9, 45, 46.4))]; [B.box(STONE, x - 2.1, x + 2.1, y, y + .22, -148, -147.7, 12) for y in (30, 35, 40)]
for x0, x1 in ((140, 145.5), (147, 152.5), (153.6, 158)): B.box(STONE, x0, x1, 54, 54.7, -165, -158, 12); B.box('!124,150,164,Glass', x0 + .3, x1 - .3, 54.7, 55.3, -164.7, -158.3, 6)
B.put('Rf_Cooler', (163, 54, -163), 90, 1, .5)
