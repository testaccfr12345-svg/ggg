"""holes.py [names] [--all]: looks at every model from all sides a player can have and counts pixels where the nearest face is seen from behind = a missing side or a face turned the wrong way"""
import sys, os, json, math, ctypes, numpy as np
from paths import OUT, WORK
sys.path.insert(0, os.path.join(OUT, '../../tools')); import meshes
from paint import lib, V
def twins(P): # sheets that are there twice, once for each side
    k = np.round(np.sort(np.round(P, 3).reshape(len(P), 3, 3).view([('', float)] * 3).reshape(len(P), 3), axis=1).view(float).reshape(len(P), 9), 3); _, i, n = np.unique(k, axis=0, return_inverse=True, return_counts=True); return n[i.reshape(-1)] > 1
d = json.load(open(OUT + '/models.json')); S = 200; names = [a for a in sys.argv[1:] if a[0] != '-']; worst = []
for e in d['models']:
    if names and e['name'] not in names: continue
    M = meshes.read_fbx(f"{OUT}/{e['file']}"); P = np.concatenate([q['pos'] for q in M]); K = np.concatenate([np.full(len(q['pos']), i) for i, q in enumerate(M)]); U = np.ascontiguousarray(np.concatenate([q['uv'] for q in M]), np.float32); fn = np.cross(P[:, 1] - P[:, 0], P[:, 2] - P[:, 0]); lo, hi = P.reshape(-1, 3).min(0), P.reshape(-1, 3).max(0); c = (lo + hi) / 2; r = np.linalg.norm(hi - lo) / 2; piv = e['pivot'].lower(); wall = 'at the wall' in piv or 'room side of the wall' in piv or 'over the pool wall' in piv; hang = 'ceiling' in piv or 'upper side' in piv or 'hook' in piv; glass = np.array([bool(e['meshes'][q['name']].get('transparency') or e['meshes'][q['name']].get('alpha')) for q in M])[K]; al = np.full(len(P), -1, np.int32); dm = np.zeros((1, 4, 4), np.uint8); res = {}; tw = twins(np.ascontiguousarray(P, float)); fr = np.array([q['name'] == 'Frame' for q in M])[K]
    for pitch in ((-35, -8, 15, 45) if hang or lo[1] < -.3 else (3, 15, 45)):
        for yaw in range(0, 360, 45):
            y, p = math.radians(yaw + 11), math.radians(pitch); v = np.array([math.sin(y) * math.cos(p), math.sin(p), math.cos(y) * math.cos(p)])
            if wall and v[2] < .25: continue
            rt = np.cross(-v, [0, 1, 0]); rt /= np.linalg.norm(rt); up = np.cross(rt, -v); q = P - c; xy = np.ascontiguousarray(np.stack([S / 2 + q @ rt / r * S / 2, S / 2 - q @ up / r * S / 2], -1), float); z = np.ascontiguousarray(q @ v + 500, float); use = np.nonzero(~glass)[0]; i, b1, b2, zb = np.full((S, S), -1, np.int32), *(np.zeros((S, S), np.float32) for _ in range(3)); x_, z_, u_, a_ = (np.ascontiguousarray(a[use]) for a in (xy, z, U, al)); lib.raster(S, S, len(use), V(x_), V(z_), V(u_), V(a_), V(dm), 4, V(i), V(b1), V(b2), V(zb)); m = i >= 0; t = use[i[m]]; back = ((fn[t] @ v) < -1e-9 * r) & ~tw[t] & (~fr[t] | (abs(v[2]) > .93))
            if m.sum() == 0: continue
            for k in np.unique(K[t[back]]): n = int((K[t[back]] == k).sum()); b = res.setdefault(M[k]['name'], [0, 0, None]); b[0] += n; b[1] = max(b[1], n / m.sum()); b[2] = (yaw + 11, pitch) if b[1] == n / m.sum() else b[2]
    for n, (cnt, share, where) in res.items():
        if share > .004 or '--all' in sys.argv: worst.append((share, e['name'], n, where))
for s, a, b, w in sorted(worst, reverse=True): print('%5.1f%%  %-20s %-12s worst from yaw %d pitch %d' % (100 * s, a, b, *w))
print(len(worst), 'places')
