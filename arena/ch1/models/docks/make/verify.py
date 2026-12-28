# Checks the finished set: files against models.json as the game reads them, sizes, triangles, UV, pictures. python3 -I verify.py [names]
import os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import base
from base import OUT, TEX, TOOLS, np
sys.path.insert(0, TOOLS)
import meshes as MS
from PIL import Image
LIMIT = {'RosaVan': 7000, 'ChasePickup': 6500, 'ChaseSaloon': 6500, 'FishingBoat': 2500}   # hero things


def main():
    d = base.load_list(); bad = []; names = sys.argv[1:]; tot = 0; say = lambda *a: bad.append(' '.join(str(x) for x in a))
    for t, f in d['textures'].items():
        for k, p in f.items():
            if ':' in p or p == 'registered': continue
            q = f'{OUT}/{p}'
            if not os.path.exists(q): say(t, k, 'missing', p); continue
            s = Image.open(q)
            if max(s.size) > 1024 or s.size[0] != s.size[1]: say(t, k, 'size', s.size)
            if (s.mode != 'RGB') if k != 'R' else (s.mode not in ('L', 'RGB')): say(t, k, 'mode', s.mode)
    for e in d['models']:
        if names and e['name'] not in names: continue
        n = e['name']; parts = {p['name']: p for p in MS.read_fbx(f"{OUT}/{e['file']}")}; dens = {}
        if set(parts) != set(e['meshes']): say(n, 'other parts in the file:', sorted(set(parts) ^ set(e['meshes'])))
        for k, p in parts.items():
            m = e['meshes'].get(k)
            if not m: continue
            v = p['pos'].reshape(-1, 3); lo, hi = v.min(0), v.max(0); u = p['uv']; T = len(p['pos']); g = np.cross(p['pos'][:, 1] - p['pos'][:, 0], p['pos'][:, 2] - p['pos'][:, 0]); A = np.linalg.norm(g, axis=1)
            if np.abs((lo + hi) / 2 - m['offset']).max() > .003: say(n, k, 'offset', (lo + hi) / 2, m['offset'])
            if np.abs(hi - lo - m['size']).max() > .003: say(n, k, 'size', hi - lo, m['size'])
            if T != m['triangles']: say(n, k, 'triangles', T, m['triangles'])
            if (hi - lo).max() > 20.01: say(n, k, 'over 20 studs')
            if (A < 1e-7).sum(): say(n, k, int((A < 1e-7).sum()), 'triangles without area')
            if (np.einsum('ij,ij->i', g, p['nrm'].mean(1)) < 0).mean() > .01: say(n, k, 'light looks against the face:', int((np.einsum('ij,ij->i', g, p['nrm'].mean(1)) < 0).sum()), 'of', T)
            if m.get('set'):
                if u.min() < -.002 or u.max() > 1.002: say(n, k, 'UV outside', u.min(), u.max())
                if m['set'] not in d['textures']: say(n, k, 'no picture set', m['set'])
                a, b = u[:, 1] - u[:, 0], u[:, 2] - u[:, 0]; s = np.sqrt(np.abs(a[:, 0] * b[:, 1] - a[:, 1] * b[:, 0]) / np.maximum(A, 1e-9)) * 1024; i = np.argsort(s); w = np.cumsum(A[i]); dens[k] = round(float(s[i][np.searchsorted(w, w[-1] * .5)]))
        tot += e['triangles']; lim = LIMIT.get(n, 2500)
        if e['triangles'] > lim: say(n, e['triangles'], 'triangles, limit', lim)
        for h in e['hinges']:
            if h['mesh'] not in e['meshes']: say(n, 'hinge of a missing mesh', h['mesh'])
            for q in h.get('with', []):
                if q not in e['meshes']: say(n, 'hinge moves a missing mesh', q)
        for l in e['lights']:
            if l.get('mesh') and l['mesh'] not in e['meshes']: say(n, 'light of a missing mesh', l['mesh'])
        for q in e['colliders']:
            if q.get('part') and q['part'] not in e['meshes']: say(n, 'collider of a missing mesh', q['part'])
        print(f"{n:16s} {e['triangles']:5d} tri  {' x '.join('%.1f' % x for x in e['size']):20s} pixels per stud {dens}")
    print(len(d['models']), 'models,', tot, 'triangles,', len(d['textures']), 'picture sets'); [print('!!', b) for b in bad]; print('ALL GOOD' if not bad else f'{len(bad)} things to repair'); return len(bad)


if __name__ == '__main__': sys.exit(1 if main() else 0)
