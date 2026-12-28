#!/usr/bin/env python3
"""walk.py: the walking test without an engine. A capsule 2 wide and 5 high walks through m6_layout.json (doors open), half a stud at a time.
Says which marks, uses and checkpoints it can not reach, and how long the ways are. Exit code 1 = something is out of reach."""
import json, math, sys
from collections import deque
from pathlib import Path
import numpy as np

L = json.loads((Path(__file__).parents[2] / "build/data/m6_layout.json").read_text())
S, X0, Y0, Z0 = .5, -112, -13, -96
N = (int(225 / S), int(62 / S), int(314 / S))


def cells(lo, hi, o, n):  # cells whose middle lies inside
    a, b = math.ceil((lo - o) / S - .5 - 1e-6), math.floor((hi - o) / S - .5 + 1e-6) + 1
    a = min(max(a, 0), n)
    return a, max(a, min(b, n))


def fill(g, b):
    s = [cells(b[2 * i], b[2 * i + 1], o, n) for i, (o, n) in enumerate(zip((X0, Y0, Z0), N))]
    g[s[0][0]:s[0][1], s[1][0]:s[1][1], s[2][0]:s[2][1]] = True


def world(player=True, props=True):
    g = np.zeros(N, bool)
    for b in L["boxes"]:
        if b.get("solid", True):
            q = list(b["b"])
            for i in (0, 4) if b["look"] == "glass" else ():  # a pane is thinner than a cell
                if q[i + 1] - q[i] < 1:
                    q[i], q[i + 1] = q[i] - .5, q[i + 1] + .5
            fill(g, q)
    for w in L["wedges"]:
        x0, x1, y0, y1, z0, z1 = w["b"]
        lo, hi = (x0, x1) if w["up"][1] == "x" else (z0, z1)
        for i in range(int((hi - lo) / S + .99)):
            a, c = lo + i * S, min(lo + (i + 1) * S, hi)
            k = ((a + c) / 2 - lo) / (hi - lo)
            k = k if w["up"][0] == "+" else 1 - k
            b = [a, c, y0 - 1, y0 + (y1 - y0) * k, z0, z1] if w["up"][1] == "x" else [x0, x1, y0 - 1, y0 + (y1 - y0) * k, a, c]
            fill(g, b)
    for p in L["props"] if props else ():
        if p["solid"] and not p.get("ghost") and not p.get("done"):
            r, (w, h, d), (x, y, z) = math.radians(p["yaw"]), p["size"], p["at"]
            ex, ez = abs(w * math.cos(r)) / 2 + abs(d * math.sin(r)) / 2, abs(w * math.sin(r)) / 2 + abs(d * math.cos(r)) / 2
            fill(g, [x - ex, x + ex, y, y + h, z - ez, z + ez])
    for b in L.get("hulls", []) if props else ():  # bodies of the finished models
        fill(g, b)
    for b in L.get("bits", []) if props else ():
        if b.get("solid"):
            r = math.radians(b.get("ry", 0))
            w, h, d = b["size"] if b.get("rz") != 90 else (b["size"][1], b["size"][0], b["size"][2])
            ex, ez = abs(w * math.cos(r)) / 2 + abs(d * math.sin(r)) / 2, abs(w * math.sin(r)) / 2 + abs(d * math.cos(r)) / 2
            x, y, z = b["at"]
            fill(g, [x - ex, x + ex, y - h / 2, y + h / 2, z - ez, z + ez])
    if player:
        for w in L["walls"]:
            if not w.get("flag"):
                fill(g, w["b"])
    return g


def standing(g):
    """[x, y, z]: feet can be there: floor below, body free (radius 1, from 1 over the feet to 5)"""
    fat = g.copy()
    r = 1
    for i in range(-2, 3):
        for k in range(-2, 3):
            if (i or k) and math.hypot(i, k) * S <= r:
                fat |= np.roll(np.roll(g, i, 0), k, 2)
    free = np.ones(N, bool)
    for j in range(2, 10):  # half studs 2 .. 9 over the feet
        t = np.zeros(N, bool)
        t[:, :N[1] - j] = fat[:, j:]
        free &= ~t
    floor = np.zeros(N, bool)
    floor[:, 1:] = g[:, :-1] & ~g[:, 1:]
    return floor & free


def cell(p):
    return int((p[0] - X0) / S), round((p[1] - Y0) / S), int((p[2] - Z0) / S)


def near(st, p, r=1.6, up=1.2):
    c, best = cell(p), None
    m, u = int(r / S), int(up / S)
    for i in range(-m, m + 1):
        for k in range(-m, m + 1):
            for j in range(-u, u + 1):
                q = (c[0] + i, c[1] + j, c[2] + k)
                if all(0 <= q[a] < N[a] for a in range(3)) and st[q]:
                    d = math.hypot(i, k) + abs(j) * .5
                    if not best or d < best[0]:
                        best = d, q
    return best and best[1]


def flood(st, start):
    dist = np.full(N, -1, np.int32)
    dist[start] = 0
    q = deque([start])
    while q:
        a = q.popleft()
        d = dist[a] + 1
        for i, k in ((1, 0), (-1, 0), (0, 1), (0, -1)):
            x, z = a[0] + i, a[2] + k
            if 0 <= x < N[0] and 0 <= z < N[2]:
                for j in (0, 1, -1, 2, -2):
                    y = a[1] + j
                    if 0 <= y < N[1] and st[x, y, z] and dist[x, y, z] < 0:
                        dist[x, y, z] = d
                        q.append((x, y, z))
                        break
    return dist


def main():
    bad = 0
    marks = {m["n"]: m for m in L["marks"]}
    st = standing(world())
    a = near(st, L["start"][:3])
    dist = flood(st, a)
    roof = lambda m: m["at"][1] == 25
    outside = lambda n: n.startswith("Home") or n in ("CamRoad",)
    sits = lambda m: m["attr"].get("Pose", "").startswith("sit")
    for n, m in marks.items():
        if roof(m) or outside(n) or n.startswith("See") or m["attr"].get("Pose") == "drive":
            continue
        r = 3.4 if sits(m) else 1.1
        c = near(st, m["at"], r)
        if not c or dist[c] < 0:
            bad += 1
            print("NOT REACHED", n, m["at"], "no room" if not c else "no way")
    st2 = standing(world(False))
    for first, test in (("M6_1", roof), ("Home1", None)):
        d2 = flood(st2, near(st2, marks[first]["at"]))
        for n, m in marks.items():
            if (test(m) if test else outside(n)):
                c = near(st2, m["at"], 1.1)
                if not c or d2[c] < 0:
                    bad += 1
                    print("NOT REACHED (men)", n, m["at"])
    for u in L["uses"]:
        ok = False
        reach = u["attr"].get("Reach", 6)
        for i in range(24):
            for r in (1.5, 2.5, 3.5, 4.5, 5.5):
                if r < reach:
                    p = [u["at"][0] + r * math.cos(i * math.pi / 12), 0, u["at"][2] + r * math.sin(i * math.pi / 12)]
                    for y in (30, 12, 0, -12):
                        if 0 < u["at"][1] - y < 7:
                            c = near(st, [p[0], y, p[2]], .6)
                            ok |= bool(c and dist[c] >= 0)
        if not ok:
            bad += 1
            print("NOT REACHED use", u["n"], u["at"])
    # every door in its turn: what is shut keeps him out, what is open lets him on, nothing can be skipped
    chain = [(None, "Sniper", "GARDEN"), ("hillDone", "GARDEN", "M6_5"), ("gateCut", "NUEVO", "KITCHEN"), ("kitchenOpen", "KITCHEN", "SWITCH"), ("cellarOpen", "SWITCH", "HALLM"),
             ("dark_house", "CARDS", "LAMPS"), ("longOpen", "LAMPS", "STUDY"), ("studyOpen", "STUDY", "BALCONY"), ("balconyOpen", "BALCONY", None)]
    flags = set()
    for f, on, off in chain:
        flags.add(f)
        g = world()
        for m in L["moving"]:
            if m["attr"].get("Kind") in ("door", "swing") and m["attr"].get("Flag") not in flags:
                f3 = m.get("fin")
                if f3 and f3["solid"]:  # the leaf of a finished door
                    cx, cy, cz, sx, sy, sz = f3["solid"]
                    q = math.radians(f3["yaw"])
                    x, y, z = f3["at"][0] + cx * math.cos(q) + cz * math.sin(q), f3["at"][1] + cy, f3["at"][2] - cx * math.sin(q) + cz * math.cos(q)
                    sx, sz = max(1, abs(sx * math.cos(q)) + abs(sz * math.sin(q))), max(1, abs(sx * math.sin(q)) + abs(sz * math.cos(q)))
                    fill(g, [x - sx / 2, x + sx / 2, y - sy / 2, y + sy / 2, z - sz / 2, z + sz / 2])
                for p in m["parts"]:
                    (x, y, z), (sx, sy, sz) = p["at"], [max(v, 1) for v in p["size"]]
                    fill(g, [x - sx / 2, x + sx / 2, y - sy / 2, y + sy / 2, z - sz / 2, z + sz / 2])
        for wl in L["walls"]:
            if wl.get("flag") and wl["flag"] not in flags:
                b = wl["b"]
                fill(g, [b[0] - .4, b[1] + .4, *b[2:]])
        s3 = standing(g)
        d3 = flood(s3, near(s3, L["start"][:3]))
        for n, want in ((on, True), (off, False)):
            c = n and near(s3, marks[n]["at"])
            if c and (d3[c] >= 0) != want:
                bad += 1
                print("ORDER", f, "set:", n, "can" if want is False else "can not", "be reached")
    print("doors in their order tested:", ", ".join(c[0] for c in chain[1:]))
    # two ways up: each stair alone must be enough
    for shut, b in (("marble stairs", [-25, -10, 0, 20, -22, -7]), ("servants' stairs", [-55, -38, 0, 20, -46, -41])):
        g = world()
        fill(g, b)
        s3 = standing(g)
        c = near(s3, marks["LAMPS"]["at"])
        ok = c and flood(s3, near(s3, marks["HALLM"]["at"]))[c] >= 0
        print("without the", shut, "he still gets up:", bool(ok))
        bad += not ok
    # the rifle: from the hill every man on the roof is seen from the chest up, wherever he walks, and the men on the road too
    g = world(False)
    eye = np.array([marks["Sniper"]["at"][0], marks["Sniper"]["at"][1] + 4.5, marks["Sniper"]["at"][2]])
    far = []
    for n, m in marks.items():
        if roof(m) or n.startswith("Home") and n[4:].isdigit() and int(n[4:]) in (4, 5, 6):
            for up in (3.2, 4.4):
                to = np.array(m["at"]) + [0, up, 0]
                d = np.linalg.norm(to - eye)
                for t in np.arange(6, d - .8, .25):
                    q = eye + (to - eye) * t / d
                    if g[int((q[0] - X0) / S), int((q[1] - Y0) / S), int((q[2] - Z0) / S)]:
                        bad += 1
                        print("NOT SEEN from the rifle:", n, "at", up, "over his feet, hidden at", [round(float(v), 1) for v in q])
                        break
            if n.startswith("M6_"):
                far.append(f"{n} {d:.0f}")
    print("shots:", ", ".join(far))
    # nobody gets out: cells the player reaches must lie inside the areas (+ a little)
    xs, ys, zs = np.nonzero(dist >= 0)
    X, Y, Z = xs * S + X0, ys * S + Y0, zs * S + Z0
    inside = np.zeros(len(X), bool)
    for ar in L["areas"]:
        b = ar["b"]
        inside |= (X > b[0] - 1.6) & (X < b[1] + 1.6) & (Z > b[4] - 1.6) & (Z < b[5] + 1.6) & (Y > b[2] - 8) & (Y < b[3] + 1)
    out = ~inside & ~((X > 59) & (Z < -64))
    if out.any():
        bad += 1
        i = np.nonzero(out)[0]
        print("OUTSIDE", len(i), "cells, for example", [(float(X[k]), float(Y[k]), float(Z[k])) for k in i[:: max(1, len(i) // 8)]])
    # narrow places and ways between the checkpoints
    way = ["PlayerStart", "Sniper", "GARDEN", "KITCHEN", "SWITCH", "HALLM", "CARDS", "LAMPS", "STUDY", "BALCONY"]
    p, last = L["start"][:3], "PlayerStart"
    for n in way[1:]:
        d = flood(st, near(st, p))
        c = near(st, marks[n]["at"])
        print(f"{last} > {n}: {d[c] * S / 1.27:.0f} studs" if c and d[c] >= 0 else f"{last} > {n}: NO WAY")
        p, last = marks[n]["at"], n
    print("reached cells", int((dist >= 0).sum()), "| faults", bad)
    return bad


if __name__ == "__main__":
    sys.exit(1 if main() else 0)
