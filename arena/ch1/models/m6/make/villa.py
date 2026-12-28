"""puts the pieces together to one front and draws it: shows how they fit.  python3 villa.py OUT.jpg [night] [yaw pitch zoom]"""
import sys, paths, json, math, numpy as np
s = open(paths.HERE + '/look.py').read().replace('int(lv.max()) + 1)', 'int(lv.max()) + 2)'); ns = {'__name__': 'x', '__file__': paths.HERE + '/look.py'}; exec(compile(s, 'look.py', 'exec'), ns)
D = json.load(open(paths.OUT + '/models.json')); E = {e['name']: e for e in D['models']}; H = json.load(open(paths.OUT + '/../house/models.json')); EH = {e['name']: e for e in H['models']}
sets = {**D['sets']}; parts = []
def put(n, x, y, z, yaw=0, hide=()):
    e = E[n]; a = math.radians(yaw); M = np.array([[math.cos(a), 0, math.sin(a)], [0, 1, 0], [-math.sin(a), 0, math.cos(a)]])
    for p, nn, u, h in ns['model'](e, sets): 
        if h not in [e['meshes'][q] for q in hide]: parts.append((p @ M.T + np.array([x, y, z]), nn @ M.T, u, h))
low = ['VillaLowWindow', 'VillaLowPlain', 'VillaLowWindow', 'VillaLowHole8', 'VillaLowWindow', 'VillaKitchenWindow', 'VillaKitchenDoor']; high = ['VillaHighWindow', 'VillaHighPlain', 'VillaHighShut', 'VillaHighHole8', 'VillaHighWindow', 'VillaHighShut', 'VillaHighWindow']; lit = {0, 4}
for i, (a, b) in enumerate(zip(low, high)):
    x = -30 + 10 * i; h = lambda n, on: [q for q in E[n].get('either', []) if q != ('Lit' if on else 'Dark')]; put(a, x, 0, 0, hide=h(a, i in (2, 5))); put(b, x, 12, 0, hide=h(b, i in lit)); put('VillaBand', x, 12, 0) if i != 3 else None; put('VillaEave', x, 24, 0); put('VillaParapet', x, 25, -.7)
for x, y in ((35, 0), (35, 12)): put('VillaCorner', x, y, 0)
put('VillaPortal', 0, 0, 0); put('VillaEaveCorner', 35, 24, 0); put('VillaShield', -20, 6.5, 0); [put('VillaParapetPost', x, 25, -.8) for x in (-35, -5, 5, 35)]; put('VillaChimney', 20, 25, -8)
for i in range(3): put('HedgeLow' if i else 'HedgeTall', -30 + 10 * i, 0, 14)
put('HedgeLowEnd', -5, 0, 14); put('GardenLantern', 8, 0, 9); put('PineYoung', 30, 0, 20); put('PineTall', -48, 0, -6); put('PineUmbrella', 52, 0, 6); put('GravelEdge', 0, 0, 8); [parts.append((p + np.array([-15, 25, -3]), n, np.zeros((len(p), 3, 2)), {'color': [60, 62, 70]}) ) for p, n, u, h in ns['man'](0, 0)]; [parts.append((p + np.array([4, 0, 6]), n, np.zeros((len(p), 3, 2)), h)) for p, n, u, h in ns['man'](0, 0)]
put('GardenWall', 41.5, 0, 0) 
a = sys.argv; night = 'night' in a; q = [float(v) for v in a[2:] if v != 'night']; yaw, pitch, dist = (q + [22, 6, 0])[:3] if len(q) >= 3 else (22, 6, 0)
k = dict(at=[0, 13, 0], dist=dist) if dist else {}
print(sum(len(p[0]) for p in parts), 'triangles'); ns['draw'](parts, sets, 1500, 760, yaw, pitch, night=night, ss=1 if not dist else 2, **k).save(a[1], quality=90)
