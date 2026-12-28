#!/usr/bin/env python3
"""walk.py DUMP.txt : a body of 2 x 5 studs walks through the built map without the engine. Needs numpy.
DUMP.txt = one line per body (made by the build, see README). Cells of 0.5 studs; in every cell all floors with room for a man over them.
He walks up steps of 1.2 at most, ramps, falls down any height, jumps 4.3 up and over gaps of 7. Three times: gate shut, gate open, shop open.
Says: marks he can not reach, marks with too little room, places where he gets out of the map or stands under it."""
import sys
from pathlib import Path
import numpy as np
sys.dont_write_bytecode = True
sys.path.insert(0, str(Path(__file__).resolve().parent))
import data as D

S = 0.5
X0, X1, Z0, Z1 = -116, 134, -104, 180
NX, NZ = int((X1 - X0) / S), int((Z1 - Z0) / S)
R, H, STEP, JUMP = 0.95, 4.9, 1.2, 4.3


def load(path):
    P = []
    for l in Path(path).read_text().splitlines():
        f = l.split("|")
        a = [float(x) for x in f[11].split()]
        P.append(dict(name=f[0], parent=f[1], cls=f[2], collide=f[3] == "1", query=f[4] == "1", group=f[5], flag=f[6], kind=f[7], surface=f[8] == "1", at=np.array(a[:3]), size=np.array(a[3:]), rot=np.array([float(x) for x in f[12].split()]).reshape(3, 3)))
    return P


def solid(P, flags, who="player"):
    """what stops him now"""
    out = []
    for p in P:
        if not p["collide"] or who == "man" and p["group"] == "PlayerWall":
            continue
        f, k = p["flag"], p["kind"]
        if f:
            on = (f[1:] not in flags) if f[0] == "!" else f in flags
            if k in ("solid", "show") and not on or k in ("open", "door", "slide", "shutter", "swing", "drop", "hide") and on:
                continue
        out.append(p)
    return out


def spans(P, R=R):
    """for every cell the list of (low, high) of solid stuff, grown by the radius of the body; ramps get their real height"""
    cells = {}
    xs, zs = X0 + (np.arange(NX) + 0.5) * S, Z0 + (np.arange(NZ) + 0.5) * S
    for p in P:
        r, s = p["rot"], p["size"] / 2
        ext = np.abs(r) @ s
        lo, hi = p["at"] - ext, p["at"] + ext
        i0, i1 = max(0, int((lo[0] - R - X0) / S)), min(NX, int((hi[0] + R - X0) / S) + 1)
        k0, k1 = max(0, int((lo[2] - R - Z0) / S)), min(NZ, int((hi[2] + R - Z0) / S) + 1)
        if i0 >= i1 or k0 >= k1:
            continue
        gx, gz = np.meshgrid(xs[i0:i1], zs[k0:k1], indexing="ij")
        rel = np.stack([gx - p["at"][0], np.zeros_like(gx), gz - p["at"][2]], -1) @ r  # into its own space (upright boxes, turned about y)
        dx, dz = np.maximum(np.abs(rel[..., 0]) - s[0], 0), np.maximum(np.abs(rel[..., 2]) - s[2], 0)
        near = dx * dx + dz * dz < R * R
        top = np.full(gx.shape, hi[1])
        if p["cls"] == "WedgePart":  # the ramp of the steps: highest at its back (+z of the part)
            top = lo[1] + np.clip((rel[..., 2] + s[2]) / (2 * s[2]), 0, 1) * (hi[1] - lo[1])
        for a, b in zip(*np.nonzero(near)):
            cells.setdefault((i0 + a, k0 + b), []).append((lo[1], top[a, b], dx[a, b] + dz[a, b] == 0))
    return cells


def floors(cells):
    """cell -> heights one can stand on"""
    out = {}
    for c, list_ in cells.items():
        tops = sorted({round(t, 3) for _, t, inside in list_ if inside})
        ok = [t for t in tops if not any(lo < t + H and hi > t + STEP * 0.6 for lo, hi, _ in list_ if hi > t + 0.02)]
        if ok:
            out[c] = ok
    return out


def cell(x, z):
    return int((x - X0) / S), int((z - Z0) / S)


def flood(fl, start, jump=False, cells=None, edges=None):
    c = cell(start[0], start[2])
    if c not in fl:  # he stands close to a wall: the next free place
        c = min((k for k in fl if abs(k[0] - c[0]) < 6 and abs(k[1] - c[1]) < 6), key=lambda k: abs(k[0] - c[0]) + abs(k[1] - c[1]), default=c)
    y = min(fl.get(c, []), key=lambda t: abs(t - start[1]), default=None)
    if y is None:
        return {}
    seen = {(c, y): None}
    todo = [(c, y)]
    up = JUMP if jump else STEP
    while todo:
        c, y = todo.pop()
        for d in ((1, 0), (-1, 0), (0, 1), (0, -1)):
            n = c[0] + d[0], c[1] + d[1]
            best = [t for t in fl.get(n, []) if t <= y + up]
            for t in ([max(best)] if best and not jump else best):
                if edges is not None and (t >= y - 0.7 or t == max(best)):
                    edges.setdefault((n, t), []).append((c, y))
                if (n, t) not in seen and (t >= y - 0.7 or t == max(best)):
                    seen[(n, t)] = (c, y)
                    todo.append((n, t))
            if jump and not best and n not in fl:  # a gap: how far does he fly
                for k in range(1, 15):
                    m = c[0] + d[0] * k, c[1] + d[1] * k
                    if any(hi > y + JUMP and lo < y + JUMP + 1 for lo, hi, _ in cells.get(m, [])):  # a wall
                        break
                    far = [t for t in fl.get(m, []) if t <= y + JUMP * 0.6]
                    if far:
                        if edges is not None:
                            edges.setdefault((m, max(far)), []).append((c, y))
                        if (m, max(far)) not in seen:
                            seen[(m, max(far))] = (c, y)
                            todo.append((m, max(far)))
                        break
    return seen


def allowed(x, y, z):
    """where he may be at all"""
    if y < -0.7:
        return False
    boxes = [(-71, 81, -60.6, 0.6), (-7, 8.2, 0, 41), (-7, 28, 39, 71), (-5, 13, 60, 78), (13, 27, 61, 117), (3, 27, 109, 125), (27, 57, 40, 50.5), (47, 57, 49, 111), (3, 62.9, 109, 160.2), (10, 30, -86.2, -60)]
    return any(a <= x <= b and c <= z <= d for a, b, c, d in boxes)


def main():
    P = load(sys.argv[1])
    bad = 0
    states = [("gate shut", set(), 0), ("gate open", {"rope", "car"}, 1), ("shop open", {"rope", "shutter"}, 2)]
    late = {"ShopLamp": 2, "ShopPaper": 2, "ShopStreet": 2}
    early = {n for n, m in D.MARKS.items() if m[2] < 39}
    notyou = {"YardPost4", "FlacoCover", "Pass1", "Pass2", "Far1", "Far2", "Lot1", "Lot2", "Lot3", "CarStop", "TITO", "FLACO", "RAFA", "NuevoOut", "Target4"}
    for title, flags, n in states:
        cells = spans(solid(P, flags))
        fl = floors(cells)
        walk = flood(fl, D.MARKS["START"][:3])
        edges = {}
        leap = flood(fl, D.MARKS["START"][:3], True, cells, edges)
        back, todo = set(), [next(iter(leap))]  # from where can he get back to the start
        while todo:
            k = todo.pop()
            if k not in back:
                back.add(k)
                todo += edges.get(k, [])
        stuck = [k for k in leap if k not in back]
        at = {}
        for c, y in walk:
            at.setdefault(c, []).append(y)
        lost = []
        for m, v in D.MARKS.items():
            want = late.get(m, 0 if m in early else 1)
            if m in notyou or m.startswith("Target") or n < want or n == 1 and m in late:
                continue
            c = cell(v[0], v[2])
            near = [t for i in (-1, 0, 1) for k in (-1, 0, 1) for t in at.get((c[0] + i, c[1] + k), [])]
            if not any(abs(t - v[1]) < 1.1 for t in near):
                lost.append(f"{m} {v[:3]}")
        out = sorted({(round(X0 + c[0] * S), round(y, 1), round(Z0 + c[1] * S)) for c, y in leap if not allowed(X0 + (c[0] + .5) * S, y, Z0 + (c[1] + .5) * S)})
        beyond = [m for m in D.MARKS if n == 0 and D.MARKS[m][2] > 42 and any(abs(t - D.MARKS[m][1]) < 1.1 for t in [y for c, y in leap if c == cell(D.MARKS[m][0], D.MARKS[m][2])])]
        high = max((y for c, y in leap), default=0)
        print(f"{title}: {len(walk)} places on foot, {len(leap)} with jumps, highest {high:.1f}; not reached: {', '.join(lost) or 'none'}")
        if beyond:
            print("   WRONG over the shut gate to", beyond[:5])
        if out:
            print(f"   WRONG out of the map at {len(out)} places, first (x, y, z):", [tuple(float(v) for v in o) for o in out[:: max(1, len(out) // 14)]])
        if stuck:
            print(f"   WRONG he can not get out again at {len(stuck)} places:", sorted({(round(X0 + c[0] * S), round(float(y), 1), round(Z0 + c[1] * S)) for c, y in stuck})[:12])
        bad += len(lost) + len(out) + len(beyond) + len(stuck)
    # men: the same with their own size, from Tito's car to the yard and Memo's round
    fl = floors(spans(solid(P, {"rope", "car"}, "man"), 1.55))  # their path finding keeps 1.6 studs from every wall
    for a, b in [("BETO", "BetoPhone"), ("BetoPhone", "DogDoor"), ("BETO", "BetoStreet"), ("LOADER", "LoaderPile"), ("LoaderPile", "LoaderBoxes"), ("NUEVO", "NuevoStory"), ("NuevoStory", "NuevoFire"), ("Memo1", "Memo2"), ("Memo4", "Memo5"), ("Memo6", "Memo7"), ("Memo8", "Memo9"), ("TITO", "CrewFire"), ("FLACO", "CrewFire"), ("RAFA", "YardPost1"), ("FLACO", "FlacoCover"), ("TITO", "TitoCover"), ("TITO", "YardPost4"), ("MEMO", "Memo10"), ("BETO", "YardDoor"), ("LOADER", "YardDoor"), ("NUEVO", "NuevoOut"), ("Memo10", "MemoOut")]:
        w = flood(fl, D.MARKS[a][:3])
        c = cell(D.MARKS[b][0], D.MARKS[b][2])
        ok = any((k, y) in w for k in [(c[0] + i, c[1] + j) for i in range(-3, 4) for j in range(-3, 4)] for y in fl.get(k, []))
        if not ok:
            bad += 1
            print("   WRONG", a, "can not walk to", b)
    print("ALL GOOD" if not bad else f"{bad} WRONG")
    return 1 if bad else 0


if __name__ == "__main__":
    sys.exit(main())
