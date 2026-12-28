"""book.py: collects finished models, writes models.json and hands the meshes to Blender for the FBX files."""
import json, os, pickle, subprocess, sys
import numpy as np
from atlas import DRY, OUT, WORK
from geo import Shape

MF = OUT + '/models.json'
r4 = lambda v: [round(float(x), 4) + 0.0 for x in v]


def load():
    return json.load(open(MF)) if os.path.exists(MF) else {'set': 'square', 'about': {}, 'textures': {}, 'models': []}


class Part:
    """a mesh of a model. set = picture sheet, or color + material for glass, neon and wire"""
    def __init__(s, shape, set=None, color=None, material=None, clear=0, neon=False, alpha=False, tint=None, rough=None, swap=None, uv=None, paint=None):
        s.shape, s.set, s.color, s.material, s.clear, s.neon, s.alpha, s.tint, s.rough, s.swap, s.uv, s.paint = shape, set, color, material, clear, neon, alpha, tint, rough, swap, uv, paint


class Book:
    def __init__(s, family): s.family, s.m, s.todo = family, [], []

    def model(s, name, parts, group, note='', **k):
        """see _build. The meshes are taken when write() runs, so sheets may be packed later"""
        s.todo.append((name, parts, group, note, k)); return s

    def _build(s, name, parts, group, note='', collide=(), hinges=None, lights=(), tags=(), kind=None, attrs=None, pivot='foot, middle', cover=None, spots=None, swap=None):
        """collide = [(at, size, yaw)], hinges = {part: {at, axis, open} or {slide}}, lights = [{at, kind, ..}], spots = named places (hooks, seats)"""
        info, tot, lo, hi, mesh = {}, 0, np.full(3, 1e9), np.full(3, -1e9), {}
        for pn, p in parts.items():
            t = p.shape.tris(); L = np.linalg.norm(np.cross(t['pos'][:, 1] - t['pos'][:, 0], t['pos'][:, 2] - t['pos'][:, 0]), axis=1); t = {k: v[L > 4e-7] for k, v in t.items()} if (L <= 4e-7).any() else t; n = len(t['pos']);
            if p.set and not p.uv and getattr(p.shape.atlas, 'dens', None):
                lost = {p.shape.atlas.c[c]['mat'] for c in np.unique(t['chart']) if c >= 0 and not p.shape.atlas.used[c]}; assert not lost, (name, pn, 'is not registered with its sheet, no picture for', lost)
            a, b = t['pos'].reshape(-1, 3).min(0), t['pos'].reshape(-1, 3).max(0); lo, hi = np.minimum(lo, a), np.maximum(hi, b); tot += n
            assert n < 20000, (name, pn, n, 'triangles'); assert (b - a).max() <= 20.001, (name, pn, b - a, 'over 20 studs')
            uv = p.uv(t) if p.uv else p.shape.atlas.uv(t) if p.set and getattr(p.shape.atlas, 'dens', None) else t['uv']; mesh[pn] = dict(v=np.asarray(p.shape.v, np.float32), ids=t['ids'].astype(np.int32), uv=uv.astype(np.float32), nrm=t['nrm'].astype(np.float32))
            e = {'triangles': n, 'size': r4(b - a), 'offset': r4((a + b) / 2)}
            if p.set: e['set'] = p.set
            if p.color is not None: e['color'] = list(p.color)
            for k in ('material', 'clear', 'neon', 'alpha', 'tint', 'rough', 'swap', 'paint'):
                if getattr(p, k): e[{'clear': 'transparency'}.get(k, k)] = getattr(p, k)
            info[pn] = e
        e = {'name': name, 'file': name + '.fbx', 'family': s.family, 'group': group, 'size': r4(hi - lo), 'foot': round(float(lo[1]), 4), 'triangles': tot, 'pivot': pivot, 'meshes': info}
        if collide: e['colliders'] = [{'at': r4(c[0]), 'size': r4(c[1]), 'yaw': float(c[2]) if len(c) > 2 else 0.0} for c in collide]
        if hinges: e['hinges'] = hinges
        if lights: e['lights'] = list(lights)
        if spots: e['spots'] = {k: ([r4(q) for q in v] if np.ndim(v) == 2 else r4(v)) for k, v in spots.items()}
        t = list(tags) + (['cover'] if cover else [])
        if t: e['tags'] = t
        if kind: e['kind'] = kind
        if attrs: e['attributes'] = attrs
        if note: e['note'] = note
        s.m.append((e, mesh)); print(f'   {name:24s} {tot:6d} tris  {e["size"]}', flush=True); return s

    def write(s, sets=(), about=None):
        """FBX files with Blender, then the book. Only the models of this family are changed"""
        for n, p, g, t, k in s.todo: s._build(n, p, g, t, **k)
        if DRY: print('dry run:', len(s.m), 'models', sum(e['triangles'] for e, _ in s.m), 'triangles'); return s
        d = load(); names = {e['name'] for e, _ in s.m}; d['models'] = [m for m in d['models'] if m['family'] != s.family and m['name'] not in names] + [e for e, _ in s.m]
        for a in sets: d['textures'][a.name] = {**{k: f'tex/{a.name}_{k}.png' for k in 'CNRM' if os.path.exists(f'{OUT}/tex/{a.name}_{k}.png')}, 'px_per_stud': round(float(a.dens), 1), 'size': a.size, **({'alpha': True} if a.alpha else {})}
        if about: d['about'].update(about)
        os.makedirs(WORK + '/fbx', exist_ok=True); f = f'{WORK}/fbx/{s.family}.pkl'; pickle.dump([(e['name'], m) for e, m in s.m], open(f, 'wb')); json.dump(d, open(MF + '.tmp', 'w'), indent=1); os.replace(MF + '.tmp', MF)
        py = os.environ.get('SQ_BPY', '/tmp/claude-0/s/397983799441/scratchpad/bl/venv/bin/python'); r = subprocess.run([py, '-W', 'ignore', os.path.dirname(os.path.abspath(__file__)) + '/fbx_out.py', f, OUT], capture_output=True, text=True)
        bad = [l for l in (r.stdout + r.stderr).splitlines() if 'Error' in l or 'Traceback' in l or 'WROTE' in l or 'error' in l.lower()]; print('\n'.join(bad[-12:]), flush=True); return s
