"""Tools of dress.py: finished models as corners (Roblox axes, studs), collected by place and picture set. A merged mesh is one part and one draw, however many windows it has."""
import json, math, os, sys
from pathlib import Path
import numpy as np
HERE = Path(__file__).resolve().parent
CH1 = HERE.parents[2]
sys.path.insert(0, str(CH1 / 'tools'))
import assets, core, meshes
LOD = core.SCRATCH / 'cache/m3_lod'
IDS = core.Table().d
MODELS = {}
for s in ('square', 'house', 'money', 'docks', 'm4', 'm6'):
    q = json.loads((CH1 / f'models/{s}/models.json').read_text())['models']
    for m in (q.values() if isinstance(q, dict) else q):
        if isinstance(m, dict) and 'name' in m: MODELS.setdefault(m['name'], (s, m))
for m in json.loads((CH1 / 'film/sets/models.json').read_text())['models']: MODELS.setdefault(m['name'], ('film', m))
CATALOG = json.loads((CH1 / 'build/data/catalog.json').read_text())
_read, _model = {}, {}


def fbx(name):
    if name not in _read:
        e = IDS[name]; _read[name] = {p['name']: p for p in meshes.read_fbx(assets.source(e['file'], e['id']))}
    return _read[name]


def sets(name):  # the church door has no pictures in the table yet
    return {n: '!104,78,58,Wood' if x.startswith('MN_ChurchDoor') else x for n, x in sets_(name).items()}
def sets_(name):
    """{mesh: set name or '!r,g,b,Material'}"""
    if name in MODELS:
        s, m = MODELS[name]; it = m['meshes']; it = it.items() if isinstance(it, dict) else [(x['name'], x) for x in it]; out = {}
        for n, x in it:
            if x.get('set'): out[n] = x['set'] + ('@a' if x.get('alpha') else '')
            else: c = x.get('color') or x.get('col') or (150, 150, 150); out[n] = '!%d,%d,%d,%s' % (*c[:3], x.get('material') or x.get('mat') or 'SmoothPlastic') + (',%g' % (x.get('transparency') or x.get('tr')) if (x.get('transparency') or x.get('tr')) else '')
        return out
    if name in CATALOG:
        out = {}
        for n, x in CATALOG[name]['meshes'].items(): out[n] = (x['set'] + ('@a' if x.get('alpha') else '')) if x.get('set') else '!%d,%d,%d,%s' % (*(x.get('col') or (150, 150, 150)), x.get('mat') or 'SmoothPlastic')
        return out
    return {}


def model(name, lod=None):
    """[(set, pos, nrm, uv)] of a finished model. lod = share of its triangles that is left (make/lod.py makes them)"""
    k = (name, lod)
    if k not in _model:
        st = sets(name); out = []
        for n, p in fbx(name).items():
            if n not in st: continue
            pos, nrm, uv = p['pos'], p['nrm'], p['uv']
            if lod:
                f = LOD / f'{name}_{n}_{lod}.npz'
                if f.exists(): q = np.load(f); pos, nrm, uv = q['pos'], q['nrm'], q['uv']
                else: WANT.add((name, n, lod))
            out.append((n, st[n], pos, nrm, uv))
        _model[k] = out
    return _model[k]


WANT = set()


def yaw(a):
    a = math.radians(a); c, s = math.cos(a), math.sin(a); return np.array([[c, 0, s], [0, 1, 0], [-s, 0, c]])
def pitch(a):
    a = math.radians(a); c, s = math.cos(a), math.sin(a); return np.array([[1, 0, 0], [0, c, -s], [0, s, c]])
def roll(a):
    a = math.radians(a); c, s = math.cos(a), math.sin(a); return np.array([[c, -s, 0], [s, c, 0], [0, 0, 1]])


PALETTE = [(34, 36, 40), (60, 64, 68), (98, 104, 110), (146, 150, 152), (190, 194, 190), (228, 226, 216), (114, 80, 64), (150, 118, 90), (178, 128, 78), (200, 186, 156)]
def plain(st):
    """few colours for things without a picture: every colour more is a draw more in every quarter"""
    if st[0] != '!' or 'Glass' in st: return st
    r, g, b, m = st[1:].split(',')[:4]; c = min(PALETTE, key=lambda q: sum((x - int(y)) ** 2 for x, y in zip(q, (r, g, b)))); return '!%d,%d,%d,%s' % (*c, 'Metal' if m == 'Metal' and c[0] in (60, 146) else 'SmoothPlastic')


class Bag:
    def __init__(s): s.d = {}; s.zone = None; s.size = 130; s.fine = False
    def cell(s, p):
        if s.zone: return s.zone
        return 'c%d_%d' % (math.floor(p[0] / s.size) + 5, math.floor(p[2] / s.size) + 5)
    def add(s, st, pos, nrm, uv):
        pos = np.asarray(pos, float); st = plain(st)
        if not len(pos): return
        s.d.setdefault((s.cell(pos.reshape(-1, 3).mean(0)), st), []).append((pos, np.asarray(nrm, float), np.asarray(uv, float)))
    def tris(s): return sum(len(p) for l in s.d.values() for p, _, _ in l)

    # ---- finished things
    def put(s, name, at, ya=0, scale=1, lod=None, only=None, skip=(), rot=None, tint=None, swap=None):
        R = rot if rot is not None else yaw(ya); k = np.ones(3) * scale; at = np.array(at, float)
        for n, st, pos, nrm, uv in model(name, lod):
            if only and n not in only or n in skip: continue
            if swap: st = swap.get(st, st)
            if tint and not st.startswith('!'): st = st.split('#')[0] + '#%d,%d,%d' % tuple(tint)
            nn = (nrm / k) @ R.T; nn /= np.maximum(np.linalg.norm(nn, axis=-1, keepdims=True), 1e-9)
            s.add(st, (pos * k) @ R.T + at, nn, uv)

    # ---- plain shapes. tile = studs one picture covers
    def quad(s, st, a, b, c, d, uv=((0, 1), (1, 1), (1, 0), (0, 0))):
        """a b c d against the clock seen from the front; uv has v down"""
        a, b, c, d = (np.array(q, float) for q in (a, b, c, d)); n = np.cross(b - a, c - a); n = n / max(np.linalg.norm(n), 1e-9); u = [np.array(q, float) for q in uv]
        s.add(st, [[a, b, c], [a, c, d]], [[n] * 3] * 2, [[u[0], u[1], u[2]], [u[0], u[2], u[3]]])
    def face(s, st, pts, tile, turn=False):
        """flat outline (against the clock from the front), picture laid by the world"""
        P = np.array(pts, float); n = np.cross(P[1] - P[0], P[2] - P[0]); n /= max(np.linalg.norm(n), 1e-9)
        up = np.array([0, 1., 0]) if abs(n[1]) < .9 else np.array([0, 0, 1.]); r = np.cross(up, n); r /= np.linalg.norm(r); up = np.cross(n, r)
        if turn: r, up = up, -r
        uv = np.stack([P @ r / tile, -(P @ up) / tile], 1); T = [(0, i, i + 1) for i in range(1, len(P) - 1)]
        s.add(st, P[T], np.broadcast_to(n, (len(T), 3, 3)), uv[T])
    def box(s, st, x0, x1, y0, y1, z0, z1, tile=12, skip='', turn=False, R=None, at=None):
        """skip = sides that nobody sees: letters of x X y Y z Z (small = lower side)"""
        v = lambda i, j, k: np.array([(x0, x1)[i], (y0, y1)[j], (z0, z1)[k]], float)
        F = {'x': [(0, 0, 0), (0, 0, 1), (0, 1, 1), (0, 1, 0)], 'X': [(1, 0, 1), (1, 0, 0), (1, 1, 0), (1, 1, 1)], 'y': [(0, 0, 0), (1, 0, 0), (1, 0, 1), (0, 0, 1)], 'Y': [(0, 1, 1), (1, 1, 1), (1, 1, 0), (0, 1, 0)], 'z': [(1, 0, 0), (0, 0, 0), (0, 1, 0), (1, 1, 0)], 'Z': [(0, 0, 1), (1, 0, 1), (1, 1, 1), (0, 1, 1)]}
        for k, q in F.items():
            if k in skip: continue
            P = [v(*i) for i in q]
            if R is not None: P = [R @ p + np.array(at, float) for p in P]
            s.face(st, P, tile, turn)
    def tube(s, st, pts, r, n=5, tile=6, caps=False):
        P = np.array(pts, float); k = len(P); D = np.gradient(P, axis=0); D /= np.maximum(np.linalg.norm(D, axis=1, keepdims=True), 1e-9)
        ref = np.array([0, 1., 0]) if abs(D[:, 1]).mean() < .9 else np.array([1., 0, 0]); A = np.cross(D, ref); A /= np.maximum(np.linalg.norm(A, axis=1, keepdims=True), 1e-9); B_ = np.cross(D, A); rr = np.broadcast_to(np.asarray(r, float), (k,))
        t = np.linspace(0, 2 * math.pi, n + 1); L = np.concatenate([[0], np.cumsum(np.linalg.norm(np.diff(P, axis=0), axis=1))])
        N = np.cos(t)[None, :, None] * A[:, None] + np.sin(t)[None, :, None] * B_[:, None]; V = P[:, None] + N * rr[:, None, None]; UV = np.stack(np.broadcast_arrays(t[None] / (2 * math.pi) * max(1, round(6.3 * rr.max() / tile)) , L[:, None] / tile), -1)
        T, M, U = [], [], []
        for i in range(k - 1):
            for j in range(n):
                q = [(i, j), (i + 1, j), (i + 1, j + 1), (i, j + 1)]
                for a in ((0, 1, 2), (0, 2, 3)): T.append([V[q[m]] for m in a]); M.append([N[q[m]] for m in a]); U.append([UV[q[m]] for m in a])
        T, M, U = np.array(T), np.array(M), np.array(U)
        f = np.cross(T[:, 1] - T[:, 0], T[:, 2] - T[:, 0]); bad = (f * M.mean(1)).sum(1) < 0; T[bad], M[bad], U[bad] = T[bad][:, ::-1], M[bad][:, ::-1], U[bad][:, ::-1]
        s.add(st, T, M, U)
        if caps:
            for e, d in ((0, -D[0]), (-1, D[-1])):
                c = P[e]; q = V[e][:-1]; o = [[c, q[j], q[(j + 1) % n]] for j in range(n)]; o = np.array(o); f = np.cross(o[:, 1] - o[:, 0], o[:, 2] - o[:, 0]); bad = (f @ d) < 0; o[bad] = o[bad][:, ::-1]; s.add(st, o, np.broadcast_to(d, o.shape), np.zeros((n, 3, 2)))
    def lathe(s, st, at, prof, n=12, tile=6, a0=0, a1=360, sx=1, sz=1):
        """prof = [(radius, height)] from below"""
        t = np.radians(np.linspace(a0, a1, n + 1)); at = np.array(at, float); T, U = [], []
        L = np.concatenate([[0], np.cumsum(np.hypot(*np.diff(np.array(prof, float), axis=0).T))]); rm = max(p[0] for p in prof); wrap = max(1, round(2 * math.pi * rm / tile))
        V = np.array([[(r * math.sin(a) * sx, y, r * math.cos(a) * sz) for a in t] for r, y in prof]) + at; UV = np.array([[(j / n * wrap, -l / tile) for j in range(n + 1)] for l in L])
        for i in range(len(prof) - 1):
            for j in range(n):
                q = [(i, j), (i, j + 1), (i + 1, j + 1), (i + 1, j)]
                for a in ((0, 1, 2), (0, 2, 3)): T.append([V[q[m]] for m in a]); U.append([UV[q[m]] for m in a])
        T, U = np.array(T), np.array(U); f = np.cross(T[:, 1] - T[:, 0], T[:, 2] - T[:, 0]); ok = np.linalg.norm(f, axis=1) > 1e-7; T, U = T[ok], U[ok]
        s.add(st, T, meshes.crease_normals(T, 50), U)
    def sag(s, a, b, drop, r=.05, st='!34,36,40,SmoothPlastic', n=8, sides=3):
        a, b = np.array(a, float), np.array(b, float); t = np.linspace(0, 1, n + 1)[:, None]; P = a + (b - a) * t; P[:, 1] -= (4 * t * (1 - t) * drop)[:, 0]; s.tube(st, P, r, sides); return P

    # ---- dirt: flat pictures of M3_Grime that lie on a wall or a floor. o, r, u = lower left corner, to the right, up
    def dirt(s, kind, o, r, u, off=.05, flip=False, k=0, start=0.):
        o, r, u = (np.array(q, float) for q in (o, r, u)); n = np.cross(r, u); n /= np.linalg.norm(n); o = o + n * off; w = np.linalg.norm(r); S = 1024.
        if kind in ('runs', 'foot', 'rim'):
            v0, v1, tile = {'runs': (2, 254, 22), 'foot': (258, 382, 20), 'rim': (386, 510, 20)}[kind]; u0, u1 = start, start + w / tile
        else:
            x, y, a, b = {'soft': (0, 512, 256, 256), 'dry': (256, 512, 256, 256), 'tar': (512, 512, 256, 256), 'mend': (768, 512, 256, 256), 'leak': ((k % 4) * 128, 768, 128, 256), 'crack': (512, 768, 256, 256), 'damp': (768, 768, 256, 256)}[kind]
            u0, u1, v0, v1 = (x + 2) / S, (x + a - 2) / S, y + 2, y + b - 2
        if flip: u0, u1 = u1, u0
        v0, v1 = v0 / S, v1 / S; s.quad('M3_Grime@a', o, o + r, o + r + u, o + u, ((u0, v1), (u1, v1), (u1, v0), (u0, v0)))


def export(bag, path):
    """dress.npz for fbx.py (runs in Blender's python)"""
    out, names = {}, []
    for (zone, st), l in sorted(bag.d.items()):
        P, N, U = (np.concatenate([q[i] for q in l]) for i in range(3)); part = 0
        for a in range(0, len(P), 18000):
            n = '%s_%02d' % (zone, sum(1 for q in names if q['mesh'].startswith(zone + '_'))); names.append(dict(mesh=n, set=st, tris=len(P[a:a + 18000]))); out[n + '|p'], out[n + '|n'], out[n + '|u'] = (q[a:a + 18000].astype(np.float32) for q in (P, N, U))
    np.savez(path, **out); return names
