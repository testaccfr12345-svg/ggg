"""pack.py: gaits.json + talk.json -> src/shared/PeopleClips.lua (or another file: pack.py OUT). Two letters for every number (0.001)."""
import json
import os
import sys
import numpy as np
import styles
from talk import CH

HERE = os.path.dirname(os.path.abspath(__file__))
AB = "".join(chr(c) for c in range(35, 127) if chr(c) not in "\\]")  # 90 signs that can stand in [[ ]]
N = len(AB)
HALF = N * N // 2


def enc(x):
    v = max(-HALF, min(HALF - 1, int(round(x * 1000)))) + HALF
    return AB[v // N] + AB[v % N]


def tame(D, hands):
    """no arm goes out to the side like a scarecrow's: far out counts less"""
    D = np.array(D, float)
    for j, g in ((0, 1), (6, -1)):
        x = D[:, j] * g
        out = np.where(x > 0.18, 0.18 + 0.30 * np.tanh((x - 0.18) / 0.30 * 0.62), x)
        k = np.where(x > 0.18, out / np.maximum(x, 1e-6), 1)
        D[:, j] = out * g
        D[:, j + 3] *= k
        n = np.linalg.norm(D[:, j + 3 : j + 6], axis=1, keepdims=True)
        D[:, j + 3 : j + 6] /= np.maximum(n, 1e-6)
    return D


def lua():
    T = json.load(open(HERE + "/../talk.json"))
    L = ["-- THE HIT: recorded people as numbers (ReplicatedStorage.PeopleClips). Made by arena/ch1/anim/tools (gaits.py, talk.py, styles.py, pack.py), do not write in here by hand.",
         "-- Source: Motion Capture Database of the Carnegie Mellon University Graphics Lab (free, also in games that are sold; the raw recordings are not in here).", "local D = {}", styles.lua(),
         "-- gestures of people who talk. One sample = the channels of SIGNS, two letters for every number. hands = r l b, peak = seconds until the loud word, size = how far from hanging", "D.SIGNS = { %s }" % ", ".join(f'"{c}"' for c in CH), "D.TALK = {"]
    for n, p in T.items():
        D = tame(p["d"], p["hands"])
        L.append('\t%s = { hands = "%s", moods = { %s }, fps = %d, n = %d, peak = %.2f, len = %.3f, d = [[%s]] },' % (n, p["hands"], ", ".join(f"{m} = true" for m in p["moods"]), p["fps"], p["n"], p["peak"], p["len"], "".join(enc(x) for r in D for x in r)))
    L += ["}", "return D"]
    return "\n".join(L) + "\n"


if __name__ == "__main__":
    out = sys.argv[1] if len(sys.argv) > 1 else HERE + "/../../src/shared/PeopleClips.lua"
    t = lua()
    open(out, "w").write(t)
    print(out, len(t) // 1024, "KB")
