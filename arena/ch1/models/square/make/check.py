"""check.py [family or name prefix]: opens every finished FBX again and compares it with models.json. Faces that look the wrong way are found with rays from all sides."""
import json, os, sys
import numpy as np
from numba import njit, prange
import fast
from atlas import OUT
from PIL import Image
sys.path.insert(0, os.path.join(OUT, '../../tools'))
import meshes

WALLS = {'SQ_Plaster': 20, 'SQ_BackWall': 10}      # pictures that repeat: studs


@njit(cache=True, parallel=True)
def first(B, o, d):
    r = np.empty(len(o), np.int64)
    for i in prange(len(o)):
        k, t, _, _ = fast.hit(B, o[i, 0], o[i, 1], o[i, 2], d[i, 0], d[i, 1], d[i, 2], 1e9, False, True); r[i] = k
        if k >= 0:                                      # two sheets on one place: the one that looks at us counts
            k2, t2, _, _ = fast.hit(B, o[i, 0], o[i, 1], o[i, 2], d[i, 0], d[i, 1], d[i, 2], 1e9, False, False)
            if k2 >= 0 and t2 - t < 2e-3: r[i] = k2
    return r


def main(want=''):
    d = json.load(open(OUT + '/models.json')); bad = []; n_ = 0; tot = 0; dens = []; names = [m['name'] for m in d['models']]; rng = np.random.RandomState(1)
    for x in {n for n in names if names.count(n) > 1}: bad.append(f'{x}: twice')
    for m in d['models']:
        if want and not (m['family'].startswith(want) or m['name'].startswith(want)): continue
        n_ += 1; f = f"{OUT}/{m['file']}"; say = lambda t: bad.append(f"{m['name']}: {t}")
        if not os.path.exists(f): say('no file'); continue
        P = {q['name']: q for q in meshes.read_fbx(f)}
        if set(P) != set(m['meshes']): say(f"meshes {set(P) ^ set(m['meshes'])}"); continue
        every, own, lab = [], [], []
        for k, h in m['meshes'].items():
            p, nr, uv = np.asarray(P[k]['pos'], float), np.asarray(P[k]['nrm'], float), np.asarray(P[k]['uv'], float); lo, hi = p.reshape(-1, 3).min(0), p.reshape(-1, 3).max(0); tot += len(p); g = np.cross(p[:, 1] - p[:, 0], p[:, 2] - p[:, 0]); L = np.linalg.norm(g, axis=1); every.append(p); own += [k] * len(p)
            if len(p) != h['triangles']: say(f"{k} {len(p)} triangles, book {h['triangles']}")
            if len(p) > 20000: say(f'{k} over 20000 triangles')
            if np.abs(hi - lo - h['size']).max() > .003 or np.abs((hi + lo) / 2 - h['offset']).max() > .003: say(f"{k} size {np.round(hi - lo, 3).tolist()} at {np.round((hi + lo) / 2, 3).tolist()}, book {h['size']} {h['offset']}")
            if max(hi - lo) > 20.01: say(f'{k} over 20 studs')
            if (L < 2e-7).sum(): say(f'{k} {(L < 2e-7).sum()} faces without area')
            c = np.einsum('ij,ikj->ik', g / np.maximum(L, 1e-12)[:, None], nr); w = (c.min(1) < -.05) & (L > 1e-6)
            if w.sum() > max(1, len(p) * .01) and 'Leaves' not in k: say(f'{k} {w.sum()} of {len(p)} faces shaded against their side')
            s = h.get('set')
            if s:
                t = d['textures'].get(s)
                if not t: say(f'{k} wears {s}, not in the book'); continue
                for q in 'CNRM':
                    if t.get(q) and not os.path.exists(f'{OUT}/{t[q]}'): say(f'{s}_{q} is missing')
                if s not in WALLS and (uv.min() < -.0005 or uv.max() > 1.0005): say(f'{k} UV {uv.min():.3f} to {uv.max():.3f}')
                e1, e2 = uv[:, 1] - uv[:, 0], uv[:, 2] - uv[:, 0]; a = np.abs(e1[:, 0] * e2[:, 1] - e1[:, 1] * e2[:, 0]); ok = (L > np.quantile(L, .5)) & (a > 1e-9)
                if ok.any(): dens.append((float(np.sqrt((a[ok].sum() * t['size'] ** 2) / L[ok].sum())), m['name'], k, s))
        if sum(len(p) for p in every) > 6000: say(f'{sum(len(p) for p in every)} triangles, over 6000')
        p = np.concatenate(every); own = np.array(own); lo, hi = p.reshape(-1, 3).min(0), p.reshape(-1, 3).max(0); R = np.linalg.norm(hi - lo) + 1; B = fast.bvh(p.astype(np.float32)); K = 6000; q = p[rng.randint(0, len(p), K)]; u = rng.dirichlet((1, 1, 1), K); at = np.einsum('ij,ijk->ik', u, q); v = rng.randn(K, 3); v[:, 2] = np.abs(v[:, 2]) + .1 if m['pivot'].startswith('wall') or m['name'].startswith('Hd_Soot') and not m['name'][7:] in ('Floor', 'Ceil') else v[:, 2]; v[:, 1] = -np.abs(v[:, 1]) if m['pivot'].startswith('under side') else np.where(v[:, 1] < -.15, -v[:, 1], v[:, 1]); v /= np.linalg.norm(v, axis=1, keepdims=True)   # only from where a player can be
        o = at + v * R; i = first(B, o.astype(np.float64), -v.astype(np.float64)); ii = np.where(i >= 0, B[7][np.maximum(i, 0)], 0); g = np.cross(p[:, 1] - p[:, 0], p[:, 2] - p[:, 0]); L = np.linalg.norm(g, axis=1); face = np.einsum('ij,ij->i', g[ii] / np.maximum(L[ii], 1e-12)[:, None], v); back = (i >= 0) & (face < -.02)
        hits = {}
        for k in m['meshes']:
            a = (own[ii] == k) & (i >= 0); b = a & back
            if a.sum() > 20 and b.sum() / a.sum() > .03:
                hits[k] = f'{100 * b.sum() / a.sum():.0f} %'
                if want == m['name']: c, z = np.unique(np.round(p[ii[b]].mean(1) * 5) / 5, axis=0, return_counts=True); print(k, 'wrong side near', [(c[j].round(2).tolist(), int(z[j])) for j in np.argsort(-z)[:14]])
        open_ = m['group'] in ('front', 'back', 'roof', 'top') and m['name'].startswith('Tn_')
        if hits and not open_: say(f'seen from behind: {hits}')
        for k, h in (m.get('hinges') or {}).items():
            if k not in m['meshes']: say(f'hinge {k} without mesh')
            elif np.any(np.array(h['at']) < lo - .6) or np.any(np.array(h['at']) > hi + .6): say(f"hinge {k} lies outside: {h['at']}")
        for c in m.get('colliders', []):
            if min(c['size']) <= 0: say(f'box {c}')
            r = np.array(c['size']).max() / 2 + .8
            if np.any(np.array(c['at']) < lo - r) or np.any(np.array(c['at']) > hi + r): say(f'box outside: {c}')
    for s, t in d['textures'].items():
        for q in 'CNRM':
            if t.get(q) and max(Image.open(f'{OUT}/{t[q]}').size) > 1024: bad.append(f'{s}_{q} over 1024')
    print(n_, 'models', tot, 'triangles;', len(bad), 'things to look at'); [print('  !', b) for b in bad]
    dens.sort(); print('thinnest pictures (px per stud):', ', '.join(f'{a:.0f} {n}/{k}' for a, n, k, s in dens if a < 40)[:1500] or 'none under 40')
    used = {h['set'] for m in d['models'] for h in m['meshes'].values() if h.get('set')}; print('sheets nobody wears:', sorted(set(d['textures']) - used)); return bad


if __name__ == '__main__': sys.exit(bool(main(*sys.argv[1:2])))
