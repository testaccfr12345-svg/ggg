"""smooth.py FOLDER [scene ..] : what jerks in the takes of lab.luau. pop = a point of a block changes its speed at once (studs in one picture of 1/60 s), roll = an arm spins about its own length (degrees in one picture)
Good: pops under 0.05 (a landing foot 0.08), roll under 10."""
import os, sys
import numpy as np
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import look

folder = sys.argv[1]
names = sys.argv[2:] or sorted(f[:-4] for f in os.listdir(folder) if f.endswith(".bin"))
for n in names:
    t = look.Take(folder, n)
    pops, rolls = [], []
    for k, M in t.B.items():
        best = None
        for c in ([0, -1, 0], [0, 1, 0], [0.5, 0, -0.5]):
            p = np.einsum("tij,j->ti", M[:, :3, :3], np.array(c, float)) + M[:, :3, 3]
            v = np.diff(p, axis=0)
            a = np.linalg.norm(v[1:-1] - 0.5 * (v[:-2] + v[2:]), axis=1)
            best = a if best is None else np.maximum(best, a)
        while best.max() > 0.05:
            i = int(best.argmax())
            pops.append((float(best[i]), k, (i + 2) / t.fps))
            best[max(0, i - 5) : i + 6] = 0
        if k in ("ra", "la"):
            y, x = M[:, :3, 1], M[:, :3, 0]
            old = x[:-1] - (y[:-1] + y[1:]) * (np.einsum("ti,ti->t", y[1:], x[:-1]) / (1 + np.einsum("ti,ti->t", y[:-1], y[1:])))[:, None]
            r = np.degrees(np.arctan2(np.einsum("ti,ti->t", np.cross(old, x[1:]), y[1:]), np.einsum("ti,ti->t", old, x[1:])))
            i = int(np.abs(r).argmax())
            if abs(r[i]) > 10:
                rolls.append("%s roll %.0f at %.2f" % (k, abs(r[i]), i / t.fps))
    pops.sort(reverse=True)
    if pops or rolls:
        print("%-16s" % n, " ".join("%s %.2f at %.2f " % (k, x, s) for x, k, s in pops[:5]), " ".join(rolls))
