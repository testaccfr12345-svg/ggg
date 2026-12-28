#!/usr/bin/env python3
"""room.py DUMP.txt : is there room to grab every man from behind at his mark (choke and knife)? 45 ways to stand behind him: turned up to 20 degrees, up to 0.4 studs beside. Needs numpy.
The boxes are the ones of the takedown plan (takedown.md 6): his and my upper body, my eye, and where both go down."""
import math, sys
from pathlib import Path
import numpy as np
sys.dont_write_bytecode = True
sys.path.insert(0, str(Path(__file__).resolve().parent))
import data as D
from walk import load, solid

UP, EYE, CORE = (-2.1, 2.1, -1.3, 1.0, 2.4, 4.4), (-1.5, .25, 2.0, 3.75, 2.5, 5.0), (-1.9, 1.9, -1.2, 1.6, .4, 2.3)
LOW = {"choke": (-2.9, 2.9, -2.25, 2.95, .4, 2.3), "knife": (-2.9, 2.9, -1.9, 2.9, .4, 2.3)}
SHIFT = [(0, 0), (.6, 0), (-.6, 0), (0, .6), (0, -.6), (1.2, 0), (-1.2, 0), (0, 1.2), (.8, .8), (-.8, .8), (.8, -.8), (-.8, -.8)]
WHO = "BetoPhone DogDoor BetoStreet LoaderBench LoaderPile NuevoPost NuevoStory NuevoFire CrewFire YardDoor TitoCover YardPost1 YardPost2 YardPost3 Memo1 Memo2 Memo3 Memo4 Memo5 Memo6 Memo7 Memo8 Memo9 Memo10".split()


def main():
    P = [p for p in solid(load(sys.argv[1]), {"rope", "car"}) if p["cls"] != "WedgePart" and p["group"] != "PlayerWall"]

    def free(at, f, b, sx=0, sz=0, mir=1):
        right = np.array([-f[1], f[0]])
        x0, x1 = (b[0], b[1]) if mir > 0 else (-b[1], -b[0])
        X, Z = np.meshgrid(np.linspace(x0 + sx, x1 + sx, 19), np.linspace(b[2] + sz, b[3] + sz, 19))
        wx, wz = at[0] + right[0] * X - f[0] * Z, at[2] + right[1] * X - f[1] * Z
        for p in P:
            s, r = p["size"] / 2, p["rot"]
            if p["at"][1] + s[1] <= at[1] + b[4] or p["at"][1] - s[1] >= at[1] + b[5] or abs(p["at"][0] - at[0]) > 9 + s[0] + s[2] or abs(p["at"][2] - at[2]) > 9 + s[0] + s[2]:
                continue
            dx, dz = wx - p["at"][0], wz - p["at"][2]
            if ((np.abs(dx * r[0, 0] + dz * r[2, 0]) < s[0]) & (np.abs(dx * r[0, 2] + dz * r[2, 2]) < s[2])).any():
                return p["parent"] if p["name"] == "Solid" else p["name"]
        return None

    def fits(at, f, kind):
        no = free(at, f, UP)
        if no:
            return "stand: " + no
        for sh in SHIFT:
            for s in ((1, -1) if kind == "choke" else (-1,)):
                if not free(at, f, EYE, mir=s) and not free(at, f, LOW[kind], *sh):
                    return None
        no = free(at, f, CORE)
        return None if not no and any(not free(at, f, EYE, mir=s) for s in ((1, -1) if kind == "choke" else (-1,))) else "lie: " + str(no)

    for m in WHO:
        x, y, z, lx, lz, _ = D.MARKS[m]
        out = []
        for kind in ("choke", "knife"):
            ok, why = 0, {}
            for tw in (-20, -10, 0, 10, 20):
                for ox, oz in ((0, 0), (.4, 0), (-.4, 0), (0, .4), (0, -.4), (.28, .28), (-.28, .28), (.28, -.28), (-.28, -.28)):
                    a, d = math.radians(tw), np.array([lx - x, lz - z]) / math.hypot(lx - x, lz - z)
                    f = np.array([d[0] * math.cos(a) - d[1] * math.sin(a), d[0] * math.sin(a) + d[1] * math.cos(a)])
                    no = fits((x + ox, y, z + oz), f, kind)
                    ok += no is None
                    if no:
                        why[no] = why.get(no, 0) + 1
            out.append(f"{kind} {ok} of 45 {why or ''}")
        print(f"{m:12} " + " | ".join(out))


if __name__ == "__main__":
    main()
