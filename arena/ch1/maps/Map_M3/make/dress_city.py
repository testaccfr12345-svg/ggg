# ================================================================ the houses: fronts, parapets, roofs, things on roofs, dirt
PATH = {'R1', 'R2', 'R3', 'R4', 'R5', 'R6', 'R7', 'R8', 'R9', 'R10', 'R11', 'R12', 'Laundry', 'Corner', 'Lodge', 'Passage', 'Shell'}
HOUSES = []
for b in BL:
    r = by.get(b['name'] + 'Roof')
    if b['folder'] == 'Buildings' and b['y0'] == 0 and b['y1'] - b['y0'] > 15 and r and b['name'] not in ('Tower',):
        r = [q for q in r if q['x0'] <= b['x0'] + 1 and q['x1'] >= b['x1'] - 1 and q['z0'] <= b['z0'] + 1 and q['z1'] >= b['z1'] - 1]
        if r or b['name'] in ('R8',): HOUSES.append(dict(n=b['name'], x0=b['x0'], x1=b['x1'], z0=b['z0'], z1=b['z1'], top=r[0]['y1'] if r else b['y1'] + .6, wall=b['look'], roof=r[0]['look'] if r else 'RoofTar'))
for n in ('R7', 'Lodge'):
    b = by[n][0]; HOUSES.append(dict(n=n, x0=b['x0'], x1=b['x1'], z0=b['z0'], z1=b['z1'], top=38, wall=b['look'], roof='RoofTar'))
SHADES = dict(LimeWhite=['LimeWhite', 'LimeWhite', 'LimeOld', 'LimeCool'], LimeBlue=['LimeBlue', 'BluePale', 'BlueDeep'], LimePink=['LimePink', 'ClayPale', 'ClayGrey'], Brick=['Brick'])
PLAIN['BluePale'] = 'M3_PlasterBlue#255,250,242'
for h in HOUSES:
    rr = random.Random(h['n'] + 'p'); h['paint'] = rr.choice(SHADES[h['wall']]); h['st'] = PLAIN[h['paint']]
    if h['paint'] != h['wall']: OUT['paint'][h['n']] = h['paint']
SQ = {'NorthA', 'NorthB', 'NorthC', 'WestA', 'WestB', 'WestC', 'WestD', 'EastA', 'EastB', 'EastC', 'EastD', 'Church', 'Corner'}
SIDES = {'S': lambda h: (h['x0'], h['x1'], h['z1']), 'N': lambda h: (h['x0'], h['x1'], h['z0']), 'E': lambda h: (h['z0'], h['z1'], h['x1']), 'W': lambda h: (h['z0'], h['z1'], h['x0'])}
def probe(d, a, y0, y1, wall, w, deep):
    if d in 'SN': s = OUTW[d][2]; z = sorted((wall + s * .1, wall + s * deep)); return free(a - w / 2, a + w / 2, y0, y1, z[0], z[1])
    s = OUTW[d][0]; x = sorted((wall + s * .1, wall + s * deep)); return free(x[0], x[1], y0, y1, a - w / 2, a + w / 2)

cand = []
for h in HOUSES:
    if h['n'] == 'Church': continue
    rr = random.Random(h['n']); main = rr.choice(['WinShut', 'WinOpen', 'WinWood', 'WinGrille', 'WinShut', 'WinWood']); step = rr.uniform(6.6, 8.6); fl = rr.uniform(9.2, 10); h['main'] = main
    for d in ('NEW' if h['n'] == 'FAR3House' else 'SNEW'):
        a, b, wall = SIDES[d](h); n = max(1, int((b - a - 2) / step)); off = (b - a) / n; back = h['wall'] == 'Brick' or (rr.random() < .3 and h['n'] not in SQ); y = h['top'] - 8.2 - rr.uniform(0, 1.2); k = 0
        while y > (9 if h['n'] in SQ or h['n'].startswith('FAR') else 3):
            for i in range(n):
                q = rr.random()
                if q < (.34 if back else .13): continue
                t = main if not back else rr.choice(['WinSmall', 'WinSteel', 'WinBath', 'WinBricked', 'WinSmall'])
                if not back and rr.random() < .16: t = rr.choice(['WinBath', 'WinBricked', 'Celosia', 'WinWood', 'WinShut', 'WinGrille'])
                cand.append((h, d, a + off * (i + .5) + (rr.uniform(-.8, .8) if back else 0), y + (4.9 - SIZE[t][1]) * (.9 if t != 'WinBath' else .7), wall, t, k, rr.random(), rr.random()))
            y -= fl; k += 1
PT = [on(c[1], c[2], c[3] + 2, c[4], .6) for c in cand]; ok = np.where([c[0]['n'] in SQ or c[0]['n'].startswith('FAR') for c in cand], seen(PT, 260), seen(PT, 130))
nwin = 0
for c, s in zip(cand, ok):
    h, d, a, y, wall, t, k, q1, q2 = c; w, hh = SIZE[t]
    if not s or not probe(d, a, y - .2, y + hh, wall, w, 1.4): continue
    nwin += 1; m = near(a if d in 'SN' else wall, wall if d in 'SN' else a)
    if h['n'] in SQ and k == 1 and q1 < .55 and h['wall'] != 'Brick' and probe(d, a, y - 3, y + 6, wall, 6, 3): front('DoorBalcony', *on(d, a, y - 1.4, wall), d); balcony(d, a, y - 1.4, wall); continue
    front(t, *on(d, a, y, wall), d)
    if m < 110 and t != 'Celosia' and q1 < .7: dirt_on('leak', d, a, y - R.uniform(2.6, 4.6), wall, w * R.uniform(.9, 1.1), 0, k=R.randrange(4), flip=q2 < .5) if False else B.dirt('leak', on(d, a, y - 3.6, wall) - A3(*ALONG[d]) * w / 2, A3(*ALONG[d]) * w, A3(0, 3.7, 0), k=int(q2 * 4), flip=q1 < .35)
    if q2 > .84 and t in ('WinShut', 'WinWood', 'WinGrille') and probe(d, a, y - 4, y, wall, 3, 3): B.put('AirCon', on(d, a + (w / 2 + 1.7 if q1 < .5 else 0), y + (1 if q1 < .5 else -2.4), wall, .74), YAW[d]); B.dirt('leak', on(d, a + (w / 2 + 1.7 if q1 < .5 else 0), y - (4.2 if q1 < .5 else 7.4), wall) - A3(*ALONG[d]) * 1, A3(*ALONG[d]) * 2, A3(0, 4, 0), k=2)
    elif q2 < .09 and m < 70 and t in ('WinShut', 'WinOpen', 'WinWood') and probe(d, a, y - 2, y, wall, w, 2): B.put('Sq_PlantCans', on(d, a, y - .1, wall, .8), YAW[d], .62, .4)
print('windows', nwin)

# walls: runs under the edge, pipes from the roof down, a band between the floors
for h in HOUSES:
    rr = random.Random(h['n'] + 'w'); pitched = h['roof'] == 'RoofClay'
    for d in 'SNEW':
        a, b, wall = SIDES[d](h); P = [on(d, a + (b - a) * t, h['top'] - 1.5, wall, .5) for t in (.1, .3, .5, .7, .9)]
        if not seen(P).any(): continue
        m = min(near(p[0], p[2]) for p in P); mid = (a + b) / 2; w = b - a
        if m < 130: B.dirt('runs', on(d, mid, h['top'] - 7.5, wall) - A3(*ALONG[d]) * w / 2, A3(*ALONG[d]) * w, A3(0, 6.9 if not pitched else 6.6, 0), start=rr.random(), off=.045)
        if rr.random() < .45 and h['wall'] != 'Brick' and h['n'] not in PATH: 
            n = max(1, round(w / 9.14))
            for i in range(n): front('Cornice', *on(d, a + w * (i + .5) / n, h['top'] - 1.25, wall), d, (w / n / 9.14, 1, 1))
        if rr.random() < .6 and m < 90:
            t = a + (1.2 if rr.random() < .5 else w - 1.2); q = [on(d, t, h['top'] + .3, wall, .35), on(d, t, h['top'] - 12, wall, .35), on(d, t, 0, wall, .35)]
            if probe(d, t, 6, h['top'] - 1, wall, .8, .8): B.tube(rr.choice(['!142,146,148,Metal', '!128,96,80,CorrodedMetal']), q, .22, 6)

# roofs nobody walks on
OPEN = [h for h in HOUSES if h['n'] not in PATH and not h['n'].startswith('FAR') and h['n'] != 'Church']
for h in OPEN:
    rr = random.Random(h['n'] + 'r'); x0, x1, z0, z1, top, st = h['x0'], h['x1'], h['z0'], h['z1'], h['top'], h['st']; OUT['drop'].append(h['n'] + 'Rim')
    if not seen([(x, top + 2.5, z) for x in np.linspace(x0, x1, 4) for z in np.linspace(z0, z1, 4)], 300).any(): continue
    m = near((x0 + x1) / 2, (z0 + z1) / 2); lod = None if m < 18 else (.35 if m < 50 else .14)
    if h['roof'] == 'RoofClay': gable(x0, x1, z0, z1, top, st); B.put('VillaChimney', (0, 0, 0)) if False else None; cx, cz = x0 + (x1 - x0) * rr.uniform(.25, .75), z0 + (z1 - z0) * rr.uniform(.25, .75); B.box('M3_BrickHollow', cx - 1, cx + 1, top - 1, top + 6.4, cz - 1, cz + 1, 9, 'y'); B.box(STONE, cx - 1.3, cx + 1.3, top + 6.4, top + 6.8, cz - 1.3, cz + 1.3, 12); aerial(cx, top + 6.5, cz + .4, rr.uniform(4, 7), rr.uniform(0, 3)) if rr.random() < .6 else None; continue
    hh = rr.choice([.8, 1.6, 2.6, 2.6]); parapet(x0, x1, z0, z1, top, hh, st)
    room = []  # places that are taken
    def spot(w, d, tries=30):
        for _ in range(tries):
            x, z = rr.uniform(x0 + 1.2 + w / 2, x1 - 1.2 - w / 2), rr.uniform(z0 + 1.2 + d / 2, z1 - 1.2 - d / 2)
            if all(abs(x - a) > (w + e) / 2 + .7 or abs(z - c) > (d + f) / 2 + .7 for a, c, e, f in room): room.append((x, z, w, d)); return x, z
    k = rr.random()
    if k < .3:  # a floor that was never finished: bare bricks, a window hole, rods
        w, d = min(x1 - x0 - 4, rr.uniform(10, 15)), min(z1 - z0 - 4, rr.uniform(9, 13)); s = spot(w, d); y1 = top + rr.uniform(7.4, 8.6)
        if s:
            a = (s[0] - w / 2, s[0] + w / 2, top, y1, s[1] - d / 2, s[1] + d / 2); B.box('M3_BrickHollow', *a, 9, 'yY'); B.box(RAW, a[0] - .5, a[1] + .5, y1, y1 + .6, a[4] - .5, a[5] + .5, 12)
            for sd, q in (('S', a[5]), ('N', a[4])): front(rr.choice(['WinSteel', 'WinBricked', 'WinSmall']), s[0] - w * .22, top + 3, q, sd); front('DoorSteel', s[0] + w * .25, top, q, sd) if sd == 'S' else None
            for sd, q in (('E', a[1]), ('W', a[0])): front(rr.choice(['WinSmall', 'Celosia']), q, top + 3, s[1], sd)
            for u in (a[0] + .8, a[1] - .8):
                for v in (a[4] + .8, a[5] - .8): rods(u, y1 + .6, v, 2.8)
    elif k < .62:
        s = spot(7.6, 9)
        if s: t = rr.choice([0, 90, 180, 270]); B.put('Rf_StairHouse', (s[0], top, s[1]), t, 1, None, swap={'SQ_Plaster': 'SQ_Plaster#' + rr.choice(['226,222,212', '188,200,208', '214,196,186'])}, skip=('Bulb',))
    for name, w, d, p in (('Rf_WaterTank', 5, 5, .8), ('Rf_SolarHeater', 5.6, 4.6, .3), ('Rf_Cooler', 6.4, 4.4, .36), ('Rf_DishSmall', 2.4, 2.4, .6), ('Rf_DishBig', 6, 5, .1), ('Rf_GasTank', 4.8, 3.2, .3), ('Rf_BlockStack', 5.6, 2.4, .3), ('Rf_VentTurbine', 2, 2, .35), ('Drum', 1.8, 1.8, .3), ('Drum', 1.8, 1.8, .2)):
        if rr.random() < p:
            s = spot(w, d)
            if s: B.put(name, (s[0], top, s[1]), rr.choice([0, 90, 180, 270]) if name != 'Rf_SolarHeater' else rr.choice([0, 30]), 1, (.22 if name == 'Rf_WaterTank' and m >= 24 else .5 if name in ('Rf_WaterTank', 'Rf_BlockStack') and lod is None else lod)); lay('soft', s[0], top, s[1], w * 1.35, d * 1.35) if m < 90 else None
    if rr.random() < .75: s = spot(1, 1); s and aerial(s[0], top, s[1], rr.uniform(6, 11), rr.uniform(0, 3))
    if rr.random() < .45:  # washing line, sheets that do not move: far away nobody sees it
        s = spot(12 if x1 - x0 > 17 else 8, 2)
        if s:
            q = 6 if x1 - x0 > 17 else 4; [B.tube(STEEL, [(s[0] + e, top, s[1]), (s[0] + e, top + 6.6, s[1])], .1, 4) for e in (-q, q)]; B.sag((s[0] - q, top + 6.4, s[1]), (s[0] + q, top + 6.4, s[1]), .2, .04, n=4); u = -q + .6
            while u < q - 3: w = rr.choice([2, 3.8, 4.2]); hh2 = rr.uniform(3, 5); c = rr.choice([(255, 255, 255), (255, 255, 255), (178, 198, 214), (222, 206, 194), (150, 168, 188)]); B.box(tint(COTTON, c), s[0] + u, s[0] + u + w, top + 6.3 - hh2, top + 6.3, s[1] - .03, s[1] + .05, 5, 'xXyY'); u += w + .3
    if m < 80:
        for _ in range(3): s = (rr.uniform(x0 + 4, x1 - 4), rr.uniform(z0 + 4, z1 - 4)); lay(rr.choice(['dry', 'tar', 'mend', 'dry']), s[0], top, s[1], rr.uniform(4, 8), rr.uniform(4, 8), rr.uniform(0, 90))
        for d in 'SNEW':
            a, b, w_ = SIDES[d](h); r = -A3(*ALONG[d]) * (b - a - 1.2); B.dirt('rim', on(d, (a + b) / 2, top, w_, -.6) - r / 2, r, -A3(*OUTW[d]) * 2.4, start=rr.random())

# ---------------------------------------------------------------- poles and wires in the lanes: they hang on the height of the eye and slide past
def pole(x, z, y, arm='x', drum=False):
    B.tube(WOOD, [(x, 0, z), (x, y, z)], [.42, .3], 6, 6)
    for k, h in enumerate((y - .8, y - 2.4)): 
        q = 2.4 - .5 * k; a = (x - q, h, z) if arm == 'x' else (x, h, z - q); b = (x + q, h, z) if arm == 'x' else (x, h, z + q); B.tube(WOOD, [a, b], .15, 4)
        for s in (-1, -.45, .45, 1): B.tube('!96,120,128,Glass', [(x + (s * q if arm == 'x' else 0), h + .1, z + (0 if arm == 'x' else s * q)), (x + (s * q if arm == 'x' else 0), h + .5, z + (0 if arm == 'x' else s * q))], .13, 5)
    if drum: B.lathe('!138,144,148,Metal', (x + .95, y - 7, z), [(.0001, 0), (.7, 0), (.7, 2.2), (.0001, 2.5)], 8)
def line(P):
    for a, b in zip(P, P[1:]):
        for k in (0, 1):
            for s in (-1, -.45, .45, 1): q = (2.4 - .5 * k) * s; o = A3(q, -.3 - 1.6 * k, 0); B.sag(A3(*a) + o, A3(*b) + o, R.uniform(1.6, 2.6), .045, n=7)
PW = [(21, 46, 50), (21, 46, 104), (21, 47, 156), (21, 45, 208), (20.5, 46, 262), (20, 47, 316), (20, 46, 372)]
for i, (x, y, z) in enumerate(PW): pole(x, z, y, 'x', i in (1, 4))
line(PW)
PE = [(77, 52, 70), (77, 52, 122), (77, 51, 174), (77, 52, 226), (77, 52, 274)]
for i, (x, y, z) in enumerate(PE): pole(x, z, y, 'x', i == 2) if z != 274 else None
line(PE[:4])
for a, b, s in (((21, 43, 104), (32, 37.6, 95), .8), ((21, 44, 156), (30, 45, 172), .8), ((77, 48, 122), (66, 36, 132), 1), ((77, 47, 174), (62, 45, 182), 1), ((77, 48, 174), (84, 45, 168), .4), ((21, 43, 208), (28, 39, 228), 1), ((21, 42, 262), (30, 42, 256), .6), ((20, 43, 316), (34, 40, 300), 1), ((21, 42, 50), (-20, 46, 39), 1.4), ((77, 48, 70), (68, 37, 60), .6), ((77, 48, 70), (65, 44, 18), 1.6)):
    for k in range(2): B.sag(A3(*a) + A3(0, -k * .5, k * .3), A3(*b) + A3(0, -k * .3, k * .5), s * R.uniform(.8, 1.4), .05)
