#!/usr/bin/env python3
"""float.py [near 0.14]: which things of the finished map hang in the air? Every loose piece of every mesh and every part is a piece; pieces that touch are one thing;
a thing that touches no house, ground or wall is printed with its place. Built like view.py, without the engine. Moving things count as built (gates shut, lids on)."""
import sys
from pathlib import Path
import numpy as np
sys.dont_write_bytecode = True
HERE = Path(__file__).resolve().parent
sys.path.insert(0, str(HERE))
import view, core, meshes
NEAR = float(sys.argv[1]) if len(sys.argv) > 1 else 0.14
BASE = ("Houses.", "Ground.", "Walls.", "Shop.", "Far.")
cache, P = {}, []
for r in view.parts():
    c, s = [float(x) for x in r[7].split()], np.array([float(x) for x in r[8].split()])
    R, at, full = np.array(c[3:]).reshape(3, 3), np.array(c[:3]), r[13].split("Map_M1.")[1]
    if r[0] == "MeshPart":
        i = "".join(ch for ch in r[2] if ch.isdigit())
        if i not in cache:
            v, t = meshes.read_mesh(core.STORE / f"{i}.mesh")
            v, t = np.array(v, float)[:, :3], np.array(t, int)
            key, lab = {}, list(range(len(v)))
            def root(a):
                while lab[a] != a:
                    lab[a] = lab[lab[a]]
                    a = lab[a]
                return a
            for n, p in enumerate(np.round(v, 3)):
                k = tuple(p)
                if k in key: lab[root(n)] = root(key[k])
                else: key[k] = n
            for a, b, d in t:
                lab[root(a)] = root(b); lab[root(b)] = root(d)
            g = {}
            for n, (a, b, d) in enumerate(t): g.setdefault(root(a), []).append(n)
            cache[i] = v, t, list(g.values())
        v, t, g = cache[i]
        k = np.where(s > 1e-5, s / np.maximum(v.max(0) - v.min(0), 1e-6), 1)
        w = (v * k) @ R.T + at
        T = w[t]
    else:
        T, _ = view.shape(r[0], r[1], list(s), 1.0)
        T = T @ R.T + at
        g = [list(range(len(T)))]
    base = full.startswith(BASE)
    for q in ([list(range(len(T)))] if base else g):
        P.append((full, T[q], base))
N = len(P)
lo, hi = np.array([p[1].reshape(-1, 3).min(0) for p in P]), np.array([p[1].reshape(-1, 3).max(0) for p in P])
ALL = np.concatenate([p[1] for p in P]); WHO = np.concatenate([np.full(len(p[1]), i) for i, p in enumerate(P)])
tlo, thi = ALL.min(1), ALL.max(1)
up = list(range(N))


def find(a):
    while up[a] != a:
        up[a] = up[up[a]]
        a = up[a]
    return a


def dist(q, T):
    """points q (n,3) to triangles T (m,3,3): the least distance for every triangle"""
    a, b, c = T[:, 0], T[:, 1], T[:, 2]
    n = np.cross(b - a, c - a); l = np.linalg.norm(n, axis=1); good = l > 1e-9
    n = n / np.where(good, l, 1)[:, None]
    ap = q[:, None] - a[None]
    h = (ap * n).sum(-1)
    p = q[:, None] - h[..., None] * n
    def side(u, v): return (np.cross(v - u, p - u) * n).sum(-1)
    inside = (side(a, b) >= -1e-7) & (side(b, c) >= -1e-7) & (side(c, a) >= -1e-7) & good
    best = np.where(inside, np.abs(h), np.inf)
    for u, v in ((a, b), (b, c), (c, a)):
        e = v - u
        t = np.clip(((q[:, None] - u) * e).sum(-1) / np.maximum((e * e).sum(-1), 1e-12), 0, 1)
        best = np.minimum(best, np.linalg.norm(q[:, None] - (u + t[..., None] * e), axis=-1))
    return best.min(0)


rng = np.random.default_rng(1)
for i in range(N):
    if P[i][2]:
        continue
    near = np.where(((tlo < hi[i] + NEAR) & (thi > lo[i] - NEAR)).all(1) & (WHO != i))[0]
    if not len(near):
        continue
    q = np.concatenate([P[i][1].reshape(-1, 3), P[i][1].mean(1)])
    q = q if len(q) <= 48 else q[rng.choice(len(q), 48, False)]
    for part in np.array_split(near, max(1, len(near) // 4000)):
        ok = dist(q, ALL[part]) < NEAR
        for j in set(WHO[part[ok]]):
            up[find(i)] = find(int(j))
hold = {find(i) for i in range(N) if P[i][2]}
free = {}
for i in range(N):
    if find(i) not in hold: free.setdefault(find(i), []).append(i)
print(N, "pieces,", len(free), "things in the air")
for g in sorted(free.values(), key=lambda g: P[g[0]][0]):
    a, b = lo[g].min(0), hi[g].max(0)
    if (b - a).max() > 0.12:
        print(P[g[0]][0][:58].ljust(58), len(g), a.round(2), b.round(2))
