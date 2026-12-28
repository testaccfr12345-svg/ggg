# The tools of the set "m5" (print shop) = the tools of the set "money" (money/make/mk.py, look.py, art.py), only other folders and the prefix P5_ for the pictures.
import os, sys
_H = os.path.dirname(os.path.abspath(__file__)); sys.dont_write_bytecode = True
W5 = os.environ.setdefault('HIT_WORK_M5', '/tmp/claude-0/s/397983799441/scratchpad/work_models/m5'); os.environ['HIT_WORK_MONEY'] = W5
os.makedirs(W5, exist_ok=True); sys.path.insert(0, os.path.join(os.path.dirname(os.path.dirname(_H)), 'money', 'make'))
import mk
mk.HERE = _H; mk.OUT = os.path.dirname(_H); mk.TEX = mk.OUT + '/tex'; mk.MF = mk.OUT + '/models.json'; mk.sname = lambda s: s if s.startswith('P5_') else 'P5_' + s
_w = mk.write


def write(name, meshes, *a, **k):
    k.setdefault('group', 'print shop'); e = _w(name, meshes, *a, **k); d = mk.manifest()
    for s in e['textures']: d['sets'][s] = {c: f'tex/{s}_{c}.png' for c in 'CNR' if os.path.exists(f'{mk.TEX}/{s}_{c}.png')}
    for m in d['models']:
        if m['name'] == name: m.pop('planned', None)
    mk.save_manifest(d); return e


mk.write = write
from mk import *


def quad(s, at, w, h, mat, face='+z', two=False):
    """one flat sheet, middle at `at`"""
    x, y, z = at; a, b = w / 2, h / 2
    v = {'+z': [(-a, -b, 0), (a, -b, 0), (a, b, 0), (-a, b, 0)], '+y': [(-a, 0, b), (a, 0, b), (a, 0, -b), (-a, 0, -b)]}[face]
    s.add([(x + p[0], y + p[1], z + p[2]) for p in v], [(0, 1, 2, 3)] + ([(3, 2, 1, 0)] if two else []), mat); return s


def lp(a, b, t): return tuple(p + (q - p) * t for p, q in zip(a, b))
def gear(r, n, d=.09, cx=0, cy=0, a0=0):
    """outline of a gear: n teeth"""
    o = []
    for i in range(n):
        for q, k in ((-.30, -1), (-.16, 1), (.16, 1), (.30, -1)): a = a0 + tau * (i + q) / n; o.append((cx + (r + k * d / 2) * math.cos(a), cy + (r + k * d / 2) * math.sin(a)))
    return o


from mathutils.geometry import tessellate_polygon


def plate(s, outer, holes, z0, z1, mat, plane='xy', wallmat=None, back=True):
    """flat plate with holes of any shape"""
    ps = [outer] + holes; T = tessellate_polygon([[Vector((x, y, 0)) for x, y in p] for p in ps]); v = [(x, y) for p in ps for x, y in p]; n = len(v)
    def up(t): a, b, c = [Vector(v[i]) for i in t]; return t if (b - a).cross(c - a) > 0 else t[::-1]
    f = [up(t) for t in T]; V = [(x, y, z1) for x, y in v]; F = list(f)
    if back: V += [(x, y, z0) for x, y in v]; F += [tuple(i + n for i in t[::-1]) for t in f]
    s._plane(V, F, mat, (0, 0, 0), None, plane); s.loft([(ccw(outer), z0), (ccw(outer), z1)], mat, plane=plane)
    for h in holes: s.loft([(ccw(h), z1), (ccw(h), z0)], wallmat or mat, plane=plane)


def ccw(p): return p if sum(p[i][0] * p[(i + 1) % len(p)][1] - p[(i + 1) % len(p)][0] * p[i][1] for i in range(len(p))) > 0 else p[::-1]
