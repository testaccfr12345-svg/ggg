"""The look of Map_M3 on top of layout.json: windows, parapets, tiled roofs, roof things, cables, dirt, everything of the places. Writes ../dress.json (read by build/53_map_m3.lua) and M3_Dress.fbx.
python dress.py WORK_FOLDER [draft]  (numpy, pillow; then lod.py and fbx.py in Blender's python, see README). Measures: studs, y up. Seeds are fixed: the same map every time.
Order of the places: city, square, FAR, LAUNDRY, run, SHELL. `B` = the bag of merged corners."""
import json, math, random, subprocess, sys
import numpy as np
from lib import *
WORK = Path(sys.argv[1]); L = json.loads((HERE.parent / 'layout.json').read_text())
B = Bag(); R = random.Random(2311)
OUT = dict(meshes=[], hide=[], drop=[], paint={}, fronts=[], sheets=[], props=[], solids=[], swings=[], blows=[], noises=[], leaves=[], tint={})
BL = L['blocks']; by = {}
for b in BL: by.setdefault(b['name'], []).append(b)
YAW = dict(S=0, E=90, N=180, W=-90); OUTW = dict(S=(0, 0, 1), E=(1, 0, 0), N=(0, 0, -1), W=(-1, 0, 0)); ALONG = dict(S=(1, 0, 0), E=(0, 0, -1), N=(-1, 0, 0), W=(0, 0, 1))
WHITE, BLUE, CLAY = 'M3_PlasterLime', 'M3_PlasterBlue', 'M3_PlasterClay'
PLAIN = dict(LimeWhite='M3_PlasterLime', LimeBlue='M3_PlasterBlue', LimePink='M3_PlasterClay', Brick='M3_BrickHollow', LimeOld='M3_PlasterLime#226,222,214', LimeCool='M3_PlasterLime#222,230,236', BlueDeep='M3_PlasterBlue#214,222,230', ClayPale='M3_PlasterClay#255,252,246', ClayGrey='M3_PlasterClay#222,226,226')
STONE, RAW, WOOD, TIN, TILE, TAR, COTTON = 'M3_ConcreteRaw', 'M3_ConcreteRaw#206,206,208', 'M3_Wood', 'M3_Tin', 'M3_RoofTile', 'M3_RoofTar', 'M3_Cotton'
IRON, WIRE, STEEL = '!58,60,64,Metal', '!34,36,40,SmoothPlastic', '!150,154,156,Metal'
SIZE = dict(DoorWood=(4.4, 7.4), DoorSteel=(3.6, 7.2), DoorBalcony=(3.8, 7.4), Roller=(5.8, 7.3), WinShut=(3.6, 4.9), WinOpen=(5.6, 4.9), WinGrille=(3.7, 4.7), WinWood=(3.3, 4.8), WinBath=(1.6, 2.2), WinSteel=(5.6, 3), Celosia=(3, 3), WinBricked=(3.3, 3), WinSmall=(3, 3), Hatch=(2.4, 3), Meter=(1.2, 2.5), Cornice=(9.14, 1.2), Band=(9.14, .9))
A3 = lambda *q: np.array(q, float)


def front(name, x, y, z, d, scale=1, tint=None):
    p = fbx('M3_Front')[name]; k = np.ones(3) * scale; M = yaw(YAW[d]); n = (p['nrm'] / k) @ M.T; n /= np.linalg.norm(n, axis=-1, keepdims=True)
    B.add('M3_Front' + ('#%d,%d,%d' % tint if tint else ''), (p['pos'] * k) @ M.T + A3(x, y, z), n, p['uv'])
def on(d, a, y, wall, out=0.):
    """point on a wall: a = place along x or z"""
    return A3(a, y, wall + out * OUTW[d][2]) if d in 'SN' else A3(wall + out * OUTW[d][0], y, a)
def dirt_on(kind, d, a, y, wall, w, h, **o):
    r = A3(*ALONG[d]) * w; B.dirt(kind, on(d, a, y, wall) - r / 2, r, A3(0, h, 0), **o)
def lay(kind, x, y, z, w, dd, turn=0, **o):
    """flat on the floor, middle x z"""
    t = math.radians(turn); r = A3(math.cos(t), 0, math.sin(t)) * w; u = A3(math.sin(t), 0, -math.cos(t)) * dd; B.dirt(kind, A3(x, y, z) - r / 2 - u / 2, r, u, **o)
def tint(st, c): return st.split('#')[0] + '#%d,%d,%d' % tuple(c)


# ---------------------------------------------------------------- what the player can see at all
RUNS = [m for m in L['marks'] if m['name'].startswith('Run') and m['name'][3:].isdigit()]; RUNS.sort(key=lambda m: int(m['name'][3:])); WAY = np.array([m['at'] for m in RUNS], float)
EYES = [(x, 44.5, z) for x in (-20, -8, 0, 8, 20) for z in (3, 20)] + [(-14, 46, 2.4), (22, 44.5, 18), (0, 44.5, 37)]
for a, b in zip(WAY, WAY[1:]):
    n = max(1, int(np.linalg.norm(b - a) // 9)); EYES += [tuple(a + (b - a) * i / n + A3(0, 4.6, 0)) for i in range(n)]
EYES += [tuple(A3(*q['mid']) + A3(0, 4.6, 0)) for q in L['ledges']] + [(34, 34.5, 324), (62, 34.5, 324), (48, 34.5, 345), (55.5, 32, 319)]
EYES = np.array(EYES, float)
SOLID = np.array([[b['x0'], b['y0'], b['z0'], b['x1'], b['y1'], b['z1']] for b in BL if b.get('solid', True) and (b['x1'] - b['x0']) * (b['y1'] - b['y0']) * (b['z1'] - b['z0']) > 14 and b['name'] != 'Street'], float)
def seen(P, far=230, need=1):
    """which of the points P (n,3) somebody on the way can see"""
    P = np.asarray(P, float).reshape(-1, 3); ok = np.zeros(len(P), int)
    for e in EYES:
        i = np.nonzero((ok < need) & (np.linalg.norm(P - e, axis=1) < far))[0]
        if not len(i): continue
        d = P[i] - e; d = np.where(np.abs(d) < 1e-9, 1e-9, d); a = (SOLID[None, :, :3] - e) / d[:, None]; c = (SOLID[None, :, 3:] - e) / d[:, None]; t0 = np.minimum(a, c).max(2); t1 = np.maximum(a, c).min(2)
        ok[i] += ~((t0 < t1) & (t1 > 0) & (t0 < .985)).any(1)
    return ok >= need
def free(x0, x1, y0, y1, z0, z1, skip=()):
    """no wall or floor of the layout in this box"""
    for b in BL:
        if b['name'] in skip or not b.get('solid', True): continue
        if b['x0'] < x1 and b['x1'] > x0 and b['y0'] < y1 and b['y1'] > y0 and b['z0'] < z1 and b['z1'] > z0: return False
    return True
def near(x, z): return float(min(np.hypot(EYES[:, 0] - x, EYES[:, 2] - z)))


# ---------------------------------------------------------------- pieces that come again and again
def balcony(d, a, y, wall, w=5.4, deep=2.2, rail=2.7, tone=IRON):
    p = lambda i, o, h: on(d, a, y + h, wall) + A3(*ALONG[d]) * i + A3(*OUTW[d]) * o
    q = [p(-w / 2, 0, 0), p(w / 2, 0, 0), p(w / 2, deep, 0), p(-w / 2, deep, 0)]; lo = [v - A3(0, .5, 0) for v in q]
    B.face(STONE, [q[3], q[2], q[1], q[0]], 8); B.face(STONE, lo, 8); B.face(STONE, [lo[3], lo[2], q[2], q[3]], 8); B.face(STONE, [lo[2], lo[1], q[1], q[2]], 8); B.face(STONE, [lo[0], lo[3], q[3], q[0]], 8)
    e = .1; c = [p(-w / 2 + e, 0, 0), p(-w / 2 + e, deep - e, 0), p(w / 2 - e, deep - e, 0), p(w / 2 - e, 0, 0)]
    for h in (.25, rail): B.tube(tone, [v + A3(0, h, 0) for v in c], .07, 4)
    for u, v in zip(c, c[1:]):
        n = max(2, int(np.linalg.norm(v - u) / .62))
        for i in range(n + 1): s = u + (v - u) * i / n; B.tube(tone, [s + A3(0, .02, 0), s + A3(0, rail, 0)], .04, 3)
def rods(x, y, z, h=3.2, w=.5):
    """iron rods that wait for the next floor"""
    for i, (u, v) in enumerate(((-w, -w), (w, -w), (w, w), (-w, w))): B.tube('!112,78,62,CorrodedMetal', [(x + u, y - .3, z + v), (x + u + R.uniform(-.1, .1), y + h * R.uniform(.7, 1), z + v + R.uniform(-.1, .1)), (x + u + R.uniform(-.5, .5), y + h * R.uniform(1, 1.3), z + v + R.uniform(-.5, .5))], .06, 3)
def aerial(x, y, z, h=8, t=0):
    B.tube(STEEL, [(x, y, z), (x, y + h, z)], .07, 4); c, s = math.cos(t), math.sin(t)
    for k, (yy, n, w) in enumerate(((h - .3, 7, 1.5), (h - 2, 4, 1.1))):
        B.tube(STEEL, [(x - c * 2, y + yy, z - s * 2), (x + c * 2.2, y + yy, z + s * 2.2)], .05, 3)
        for i in range(n): q = -1.9 + 4 * i / (n - 1); l = w * (1 - .07 * i); B.tube(STEEL, [(x + c * q - s * l, y + yy, z + s * q + c * l), (x + c * q + s * l, y + yy, z + s * q - c * l)], .035, 3)
def parapet(x0, x1, z0, z1, top, h, st, t=.6, sides='NSWE', cap=True, tile=13):
    for d, q in dict(N=(x0, x1, z0, z0 + t), S=(x0, x1, z1 - t, z1), W=(x0, x0 + t, z0 + t, z1 - t), E=(x1 - t, x1, z0 + t, z1 - t)).items():
        if d in sides:
            B.box(st, q[0], q[1], top, top + h, q[2], q[3], tile, 'yY')
            if cap: e = .14; B.box(STONE, q[0] - e, q[1] + e, top + h, top + h + .3, q[2] - e, q[3] + e, 12, '')
def gable(x0, x1, z0, z1, top, wall, rise=None, over=.9, st=TILE, along=None):
    """tiled roof with two slopes; the ridge runs along the longer side"""
    ax = along or ('x' if x1 - x0 > z1 - z0 else 'z'); w = (z1 - z0) if ax == 'x' else (x1 - x0); r = rise or w * .2; m = (z0 + z1) / 2 if ax == 'x' else (x0 + x1) / 2; dr = over * r / (w / 2)
    P = (lambda a, c, y: (a, y, c)) if ax == 'x' else (lambda a, c, y: (c, y, a)); a0, a1, c0, c1 = (x0, x1, z0, z1) if ax == 'x' else (z0, z1, x0, x1)
    for c, sg in ((c0 - over, -1), (c1 + over, 1)):
        q = [P(a0 - over * .6, c, top - dr), P(a1 + over * .6, c, top - dr), P(a1 + over * .6, m, top + r), P(a0 - over * .6, m, top + r)]
        if (sg < 0) == (ax == 'x'): q = q[::-1]
        n = np.cross(A3(*q[1]) - A3(*q[0]), A3(*q[2]) - A3(*q[0]))
        if n[1] < 0: q = q[::-1]
        B.face(st, q, 9); B.face(WOOD, [tuple(A3(*v) - A3(0, .25, 0)) for v in q[::-1]], 7)
        e = [P(a0 - over * .6, c, top - dr), P(a1 + over * .6, c, top - dr)]; e = [*e, tuple(A3(*e[1]) - A3(0, .25, 0)), tuple(A3(*e[0]) - A3(0, .25, 0))]; n = np.cross(A3(*e[1]) - A3(*e[0]), A3(*e[2]) - A3(*e[0])); o = A3(*P(0, sg, 0)); B.face(WOOD, e if n @ o > 0 else e[::-1], 7)
    for a, sg in ((a0, -1), (a1, 1)):
        q = [P(a, c0, top), P(a, c1, top), P(a, m, top + r)]; n = np.cross(A3(*q[1]) - A3(*q[0]), A3(*q[2]) - A3(*q[0])); o = A3(*P(sg, 0, 0)); B.face(wall, q if n @ o > 0 else q[::-1], 13)
    B.tube(TILE, [P(a0 - over * .6, m, top + r + .05), P(a1 + over * .6, m, top + r + .05)], .38, 6, 4)
def heap(st, x, y, z, rx, h, rz, n=9, tile=5, j=.12):
    """a soft lump: cloth, gravel, bread"""
    prof = [(1, 0), (.96, .3), (.78, .66), (.45, .92), (.0001, 1)]; S = [(r * rx, y_ * h) for r, y_ in prof]; B.lathe(st, (x, y, z), S, n, tile, sz=rz / rx)
def cloth_top(st, pts, sag=.5, n=6, tile=5, drop=.8, under=True):
    """a cloth between four corners (against the clock from above), hanging a little, with a hem"""
    p = [A3(*q) for q in pts]; G = [[None] * (n + 1) for _ in range(n + 1)]
    for i in range(n + 1):
        for j in range(n + 1): u, v = i / n, j / n; q = p[0] * (1 - u) * (1 - v) + p[1] * u * (1 - v) + p[2] * u * v + p[3] * (1 - u) * v; q[1] -= sag * 16 * u * (1 - u) * v * (1 - v) * .55 + sag * .45 * (4 * u * (1 - u)); G[i][j] = q
    T, U = [], []; W = np.linalg.norm(p[1] - p[0]) / tile; H = np.linalg.norm(p[3] - p[0]) / tile
    for i in range(n):
        for j in range(n):
            q = [(i, j), (i + 1, j), (i + 1, j + 1), (i, j + 1)]
            for a in ((0, 1, 2), (0, 2, 3)): T.append([G[q[k][0]][q[k][1]] for k in a]); U.append([(q[k][0] / n * W, q[k][1] / n * H) for k in a])
    T, U = np.array(T), np.array(U); f = np.cross(T[:, 1] - T[:, 0], T[:, 2] - T[:, 0])
    if f[:, 1].mean() < 0: T, U = T[:, ::-1], U[:, ::-1]
    B.add(st, T, meshes.crease_normals(T, 60), U)
    if under: V = T[:, ::-1] - A3(0, .04, 0); B.add(st, V, meshes.crease_normals(V, 60), U[:, ::-1])
    rim = [G[i][0] for i in range(n + 1)] + [G[n][j] for j in range(1, n + 1)] + [G[i][n] for i in range(n - 1, -1, -1)] + [G[0][j] for j in range(n - 1, -1, -1)]; mid = np.mean(rim, 0)
    for k, (a, b) in enumerate(zip(rim, rim[1:])):
        d0, d1 = A3(0, drop * (.75 + .25 * (k % 2)), 0), A3(0, drop * (.75 + .25 * ((k + 1) % 2)), 0); q = [a - d0, b - d1, b, a]; nn = np.cross(q[1] - q[0], q[2] - q[0]); o = (a + b) / 2 - mid; o[1] = 0
        if nn @ o < 0: q = [q[1], q[0], q[3], q[2]]
        B.face(st, q, tile); B.face(st, [v - o / np.linalg.norm(o) * .04 for v in q[::-1]], tile)
def pigeon(x, y, z, t=0, up=0, st=None):
    c = st or R.choice(['!92,98,108,SmoothPlastic', '!92,98,108,SmoothPlastic', '!120,122,126,SmoothPlastic', '!196,194,188,SmoothPlastic', '!104,92,84,SmoothPlastic']); M = yaw(t); P = lambda a, b, d: tuple(M @ A3(a, b, d) + A3(x, y, z))
    B.tube(c, [P(0, .34, .5), P(0, .36, .2), P(0, .4, -.08), P(0, .56 + up, -.26), P(0, .74 + up, -.32), P(0, .78 + up, -.44)], [.02, .15, .19, .12, .1, .03], 6, 3); B.tube('!150,92,74,SmoothPlastic', [P(.06, 0, 0), P(.06, .25, 0)], .025, 3); B.tube('!150,92,74,SmoothPlastic', [P(-.06, 0, 0), P(-.06, .25, 0)], .025, 3)


exec((HERE / 'dress_city.py').read_text()); exec((HERE / 'dress_square.py').read_text()); exec((HERE / 'dress_roofs.py').read_text())

# ---------------------------------------------------------------- write
if WANT:
    LOD.mkdir(parents=True, exist_ok=True); jobs = []
    for n, m, k in sorted(WANT): src = LOD / f'{n}_{m}_src.npz'; p = fbx(n)[m]; np.savez(src, pos=p['pos'], nrm=p['nrm'], uv=p['uv']); jobs.append([n, m, k, str(src), str(LOD / f'{n}_{m}_{k}.raw.npz')])
    (WORK / 'want.json').write_text(json.dumps(jobs)); subprocess.run([str(core.SCRATCH / 'bl/venv/bin/python'), str(HERE / 'lod.py'), str(WORK / 'want.json')], check=True)
    for n, m, k, _, f in jobs: q = np.load(f); np.savez(LOD / f'{n}_{m}_{k}.npz', pos=q['pos'], nrm=meshes.crease_normals(q['pos'], 50), uv=q['uv'])
    print('lighter models are ready, run again'); sys.exit(3)
OUT['meshes'] = export(B, WORK / 'dress.npz'); (HERE.parent / 'dress.json').write_text(json.dumps(OUT, separators=(',', ':')))
tot = {}
for m in OUT['meshes']: tot[m['set'].split('#')[0]] = tot.get(m['set'].split('#')[0], 0) + m['tris']
print(len(OUT['meshes']), 'meshes', B.tris(), 'triangles'); print(sorted(tot.items(), key=lambda q: -q[1])[:24]); print({k: len(v) for k, v in OUT.items()})
