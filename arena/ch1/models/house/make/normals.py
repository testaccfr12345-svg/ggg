"""normals.py [names]: finds meshes whose light direction (normals) looks against their faces, and faces that have no size. Reads the FBX like the game"""
import sys, os, json, numpy as np
from paths import OUT
sys.path.insert(0, os.path.join(OUT, '../../tools')); import meshes
d = json.load(open(OUT + '/models.json')); bad = 0
for e in d['models']:
    if len(sys.argv) > 1 and e['name'] not in sys.argv[1:]: continue
    for q in meshes.read_fbx(f"{OUT}/{e['file']}"):
        p, n = q['pos'], q['nrm']; f = np.cross(p[:, 1] - p[:, 0], p[:, 2] - p[:, 0]); a = np.linalg.norm(f, axis=1); f /= np.maximum(a[:, None], 1e-12); s = (f[:, None] * n).sum(-1); w = (s.min(1) < -.05).mean(); z = (a < 1e-7).sum(); u = q['uv']; lo, hi = u.min(), u.max()
        if w > .02 or z or np.isnan(u).any(): bad += 1; print('%-22s %-10s %4.0f%% of the faces against their normals, %d without size' % (e['name'], q['name'], 100 * w, z))
print('checked, %d meshes to look at' % bad)
