#!/usr/bin/env python3
"""walk.py : a man of 2 x 5 studs walks the whole map without an engine. Says which marks he cannot reach, which places are too narrow or too low, and which men see the player first.

  python3 walk.py             check everything
  python3 walk.py --draw      also README.png, the plan seen from above
"""
import json, math, sys
from collections import deque
from pathlib import Path
import numpy as np

HERE = Path(__file__).resolve().parent
L = json.loads((HERE / "layout.json").read_text())
CELL, X0, X1, Z0, Z1 = .5, -66., 82., -78., 133.
NX, NZ = int((X1 - X0) / CELL), int((Z1 - Z0) / CELL)
XS, ZS = X0 + (np.arange(NX) + .5) * CELL, Z0 + (np.arange(NZ) + .5) * CELL
STEP, TALL = 1.3, 5.0


class Solid:
    """a box turned about y, or a slope (up = side of the high edge)"""
    def __init__(s, n, cx, cz, w, d, y0, y1, yaw=0., up=None, see=False, door=None, what="block"):
        s.n, s.cx, s.cz, s.w, s.d, s.y0, s.y1, s.yaw, s.up, s.see, s.door, s.what = n, cx, cz, w, d, y0, y1, math.radians(yaw), up, see, door, what
        c, k = abs(math.cos(s.yaw)), abs(math.sin(s.yaw)); s.hx, s.hz = (w * c + d * k) / 2, (w * k + d * c) / 2

    def window(s, r):
        i0, i1 = max(0, int((s.cx - s.hx - r - X0) / CELL)), min(NX, int((s.cx + s.hx + r - X0) / CELL) + 1)
        j0, j1 = max(0, int((s.cz - s.hz - r - Z0) / CELL)), min(NZ, int((s.cz + s.hz + r - Z0) / CELL) + 1)
        return i0, i1, j0, j1

    def local(s, x, z):
        dx, dz = x - s.cx, z - s.cz; c, k = math.cos(s.yaw), math.sin(s.yaw)
        return dx * c - dz * k, dx * k + dz * c

    def far(s, x, z):
        """how far outside of the box (0 = in it)"""
        a, b = s.local(x, z); return np.hypot(np.maximum(np.abs(a) - s.w / 2, 0), np.maximum(np.abs(b) - s.d / 2, 0))

    def top(s, x, z):
        if not s.up: return np.full(np.shape(x), s.y1)
        t = {"+x": (x - s.cx) / s.w + .5, "-x": .5 - (x - s.cx) / s.w, "+z": (z - s.cz) / s.d + .5, "-z": .5 - (z - s.cz) / s.d}[s.up]
        return s.y0 + (s.y1 - s.y0) * np.clip(t, 0, 1)


def solids():
    out = []
    for b in L["blocks"]:
        if b["solid"]: x0, x1, y0, y1, z0, z1 = b["b"]; out.append(Solid(b["n"], (x0 + x1) / 2, (z0 + z1) / 2, x1 - x0, z1 - z0, y0, y1, see=b.get("group") == "SeeThrough"))
    for b in L["wedges"]:
        x0, x1, y0, y1, z0, z1 = b["b"]; out.append(Solid(b["n"], (x0 + x1) / 2, (z0 + z1) / 2, x1 - x0, z1 - z0, y0, y1, up=b["up"], what="slope", see=not b["look"] and not b.get("a", {}).get("Surface")))
    for p in L["props"]:
        c, k = math.cos(math.radians(p["yaw"])), math.sin(math.radians(p["yaw"]))
        for x, y, z, w, h, d in L["stand"][p["m"]]["col"]:
            q = p["s"]; X, Z = p["at"][0] + (x * c + z * k) * q, p["at"][2] + (-x * k + z * c) * q
            out.append(Solid(p["n"], X, Z, w * q, d * q, p["at"][1] + (y - h / 2) * q, p["at"][1] + (y + h / 2) * q, p["yaw"], what="prop"))
    for h in L.get("heaps", []):
        for a in (0, 45): out.append(Solid(h["n"], h["at"][0], h["at"][2], h["r"] * 1.42, h["r"] * 1.42, 0, h["h"] * .94, a, what="heap"))
    for p in L["parts"]:
        if p["solid"] and p["n"].startswith("Board"): out.append(Solid(p["n"], p["cf"][0], p["cf"][2], p["s"][0], p["s"][2], 0, .16, math.degrees(math.atan2(p["cf"][5], p["cf"][3])), what="flat"))
        if p["n"] == "BeltSide":
            m = 12; l = p["s"][2]
            for i in range(m):
                t = (i + .5) / m - .5; f = np.array(p["cf"][3:]).reshape(3, 3) @ np.array([0, 0, l * t]); y = p["cf"][1] + f[1]
                out.append(Solid("BeltSide", p["cf"][0], p["cf"][2] + f[2], .3, l / m * .96, y - 1.4, y + 1.3))
    for t in L["things"]:
        for p in t["parts"]:
            if p.get("group") == "PlayerWall": continue
            if p.get("solid", True): x0, x1, y0, y1, z0, z1 = p["b"]; out.append(Solid(t["n"], (x0 + x1) / 2, (z0 + z1) / 2, x1 - x0, z1 - z0, y0, y1, door=t["a"].get("Flag"), see=p.get("group") == "SeeThrough" or p["look"] == "wire", what="thing"))
    return out


ALL = solids()


def grid(r, you, shut=()):
    """all places where somebody of this radius can stand: {(i, j): [heights]}. you = the player (his invisible walls count). shut = flags of doors that are closed"""
    block = [s for s in ALL if s.door is None or s.door in shut]
    if you: block = block + [Solid("PlayerWall", (w[0] + w[1]) / 2, (w[4] + w[5]) / 2, w[1] - w[0], w[5] - w[4], w[2], w[3]) for w in L["walls"]]
    near = [(s, s.window(r)) for s in block]
    nodes = {}
    for s, _ in near:
        if s.n == "PlayerWall" or s.y1 > 28: continue
        i0, i1, j0, j1 = s.window(0)
        if i1 <= i0 or j1 <= j0: continue
        gx, gz = np.meshgrid(XS[i0:i1], ZS[j0:j1], indexing="ij")
        ok, h = s.far(gx, gz) <= 1e-6, s.top(gx, gz)
        for t, (a0, a1, b0, b1) in near:
            if t is s or a1 <= i0 or a0 >= i1 or b1 <= j0 or b0 >= j1 or t.y1 <= (s.y0 if s.up else s.y1) + STEP * .2 or t.y0 >= s.y1 + TALL: continue
            f = t.far(gx, gz); top = t.top(gx, gz)
            ok &= ~((f < r) & (top > h + STEP + f) & (t.y0 < h + TALL - .02))        # a step or slope beside him may be as much higher as it is away
            ok &= ~((f <= 1e-6) & (top > h + .02) & (t.y0 < h + .5))              # something lies on it here: that is the floor then
        for i, j in zip(*np.nonzero(ok)): nodes.setdefault((i0 + i, j0 + j), []).append(float(h[i, j]))
    return {k: sorted(set(round(v, 2) for v in vs)) for k, vs in nodes.items()}


def flood(nodes, start, drop=STEP):
    q, seen = deque([start]), {start}
    while q:
        i, j, h = q.popleft()
        for a, b in ((1, 0), (-1, 0), (0, 1), (0, -1), (1, 1), (1, -1), (-1, 1), (-1, -1)):
            for g in nodes.get((i + a, j + b), ()):
                n = (i + a, j + b, g)
                if n not in seen and -drop <= g - h <= STEP: seen.add(n); q.append(n)
    return seen


def node(nodes, x, y, z, far=.8):
    best = None
    for i in range(int((x - far - X0) / CELL), int((x + far - X0) / CELL) + 1):
        for j in range(int((z - far - Z0) / CELL), int((z + far - Z0) / CELL) + 1):
            for h in nodes.get((i, j), ()):
                if abs(h - y) < 1.2:
                    d = math.hypot(XS[i] - x, ZS[j] - z) + abs(h - y) * .5
                    if best is None or d < best[0]: best = (d, (i, j, h))
    return best and best[1]


DOORS = ("rampdoor", "gate", "office", "nephew", "nephewout", "lockerS", "lockerW", "cage", "smalldoor")


def ray(a, b, shut=DOORS):
    """does nothing stand between a and b (eyes: fences and wire do not count)"""
    a, b = np.array(a, float), np.array(b, float); d = b - a
    for s in ALL:
        if s.see or s.what == "flat" or s.door is not None and s.door not in shut: continue
        ax, az = s.local(a[0], a[2]); bx, bz = s.local(b[0], b[2])
        lo, hi = 0., 1.; o, v = (ax, a[1], az), (bx - ax, d[1], bz - az)
        for p, q, m0, m1 in zip(o, v, (-s.w / 2, s.y0, -s.d / 2), (s.w / 2, s.y1, s.d / 2)):
            if abs(q) < 1e-9:
                if p < m0 or p > m1: lo = 2
                continue
            t0, t1 = sorted(((m0 - p) / q, (m1 - p) / q)); lo, hi = max(lo, t0), min(hi, t1)
        if lo > hi: continue
        if s.up:                                                     # a slope: only its filled half
            m = [a + d * t for t in np.linspace(lo, hi, 7)]
            if not any(p[1] < s.top(p[0], p[2]) - .02 for p in m): continue
        return s.n
    return None


MARKS = {m["n"]: m for m in L["marks"]}
MEN = ("CONTA", "NEPHEW", "GOYO", "M2_", "Leave", "Pass", "LampWork", "RampSwitch", "Conta", "Nephew", "CarOut", "FenceWalk", "Loud")
OUT = ("VanSeat",)                                                   # inside of the van


def check():
    bad = []
    you = grid(1.0, True); start = node(you, *MARKS["PlayerStart"]["at"]); way = flood(you, start)
    down = flood(you, start, 15.5)
    man = grid(1.6, False); m0 = node(man, *MARKS["HALLIN"]["at"]); men = flood(man, m0)
    for n, m in MARKS.items():
        if n.startswith("Cam") and n != "CAGE" or n in OUT: continue
        at = m["at"]
        if m["a"].get("Seat"):                                       # a chair: he stands up 2.2 in front of it
            d = np.array([m["look"][0] - at[0], m["look"][1] - at[2]]); d = d / np.linalg.norm(d) * 2.4; at = [at[0] + d[0], at[1], at[2] + d[1]]
        a = node(you, *at, far=1.3 if m["a"].get("Seat") else .8)
        if (a is None or a not in way): bad.append(f"player cannot stand at {n} {m['at']}" + ("" if a else " (no floor or too narrow)"))
        if n.startswith(MEN):
            b = node(man, *at, far=1.9 if m["a"].get("Seat") else 1.3)
            if b is None or b not in men: bad.append(f"man (radius 1.6) cannot walk to {n} {m['at']}" + ("" if b else " (no floor or too narrow)"))
    for u in L["uses"]:                                              # a place in reach of every use
        if u["a"].get("Seated"): continue
        x, y, z = u["at"]; reach = u["a"].get("Reach", 6) - .3
        ok = any(math.dist((XS[i], h + 4.5, ZS[j]), (x, y, z)) <= reach for i, j, h in way if abs(XS[i] - x) < reach and abs(ZS[j] - z) < reach and abs(h - y) < 6)
        if not ok: bad.append(f"use {u['n']} is out of reach")
    for a in L["areas"]:
        x0, x1, y0, y1, z0, z1 = a["b"]
        if not any(x0 < XS[i] < x1 and z0 < ZS[j] < z1 and y0 - .5 <= h < y1 for i, j, h in down): bad.append(f"nobody can stand in area {a['n']}")
    print(f"player: {len(way)} places on foot, {len(down)} with jumps down; men: {len(men)}")
    return bad, way, down, men


SEEN = [  # who must not see you first: from here (crouched) you look at them
    ("SALTYARD", ("GOYO", "GOYO4", "M2_1", "M2_1_2", "M2_1_3"), [(-1.6, 0, 104.5), (-1.4, 0, 98)]), ("WAY2", ("M2_1", "M2_1_5", "GOYO"), [(30, 0, 99), (36.4, 0, 84), (36.2, 0, 72)]), ("RAMP", ("M2_2",), [(-24.4, 0, 60.4), (-21.4, 0, 60.4), (-24.5, 0, 50)]), ("BELT", ("M2_1", "GOYO", "M2_2"), [(-29, 6, 66), (-29, 10.5, 51)]),
    ("HALL", ("M2_3", "M2_4", "M2_5"), [(-10, 4, 43), (-10, 4, 40.5)]), ("BELTTOP", ("M2_3", "M2_4", "M2_5"), [(-29, 11.2, 43)]), ("CRATE", ("M2_6", "M2_5_5", "M2_3_3"), [(13, 4, -36)]), ("LOCKER", ("M2_6", "M2_6_2"), [(25.8, 4, -30.4), (24, 4, -26)]), ("QUAY", ("M2_9", "M2_10", "M2_11", "M2_12"), [(-7.4, 4, -43.4), (-5, 4, -44.6), (4.6, 4, -44.4)]),
]


def eyes():
    for n, men, spots in SEEN:
        for s in spots:
            row = []
            for w in men:
                m = MARKS[w]; e = (m["at"][0], m["at"][1] + 4.5, m["at"][2]); t = (s[0], s[1] + 2.6, s[2]); hit = ray(e, t, [d for d in DOORS if not (n == "QUAY" and d == "gate" or n == "LOCKER" and d == "lockerS")])
                look = np.array([m["look"][0] - e[0], m["look"][1] - e[2]]); to = np.array([t[0] - e[0], t[2] - e[2]]); ang = math.degrees(math.acos(max(-1, min(1, float(look @ to / (np.linalg.norm(look) * np.linalg.norm(to) + 1e-9))))))
                row.append(f"{w} {math.dist(e, t):.0f}" + (f" hidden by {hit}" if hit else f" FREE LINE, {ang:.0f} deg from where he looks"))
            print(f"  {n:9s} {s}: " + " | ".join(row))


if __name__ == "__main__":
    bad, way, down, men = check()
    print("\n".join("BAD " + b for b in bad) or "all marks, uses and areas can be reached")
    if "--eyes" in sys.argv: eyes()
    np.save(HERE / ".way.npy", np.array(sorted(down), float)) if "--save" in sys.argv else None
    sys.exit(1 if bad else 0)
