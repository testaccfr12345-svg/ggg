"""look.py: draws and measures what lab.luau played.
look.py DIR name[:from:to:count[:az,az]] ... -o OUT.png     strips        look.py DIR --measure [names]     feet, jumps, gaps, chest against legs
look.py DIR name --film OUT.mp4 [az]"""
import os
import sys
import numpy as np
import draw


class Take:
    def __init__(s, d, name):
        a = np.fromfile(f"{d}/{name}.bin", np.float32)
        s.n, s.fps, w = int(a[0]), float(a[1]), int(a[2])
        a = a[4 : 4 + s.n * w].reshape(s.n, w).astype(np.float64)
        s.name = name
        s.B = {}
        for i, k in enumerate(("torso", "head", "ra", "la", "rl", "ll")):
            q = a[:, i * 12 : i * 12 + 12]
            M = np.tile(np.eye(4), (s.n, 1, 1))
            M[:, :3, 3] = q[:, :3]
            M[:, :3, :3] = q[:, 3:].reshape(-1, 3, 3)
            s.B[k] = M
        f = a[:, 72:]
        s.feet = {"r": f[:, 0:6], "l": f[:, 6:12]}
        s.walks, s.foot = f[:, 12], f[:, 13]

    def at(s, i):
        return {k: v[i] for k, v in s.B.items()}


def strip(t, t0, t1, n, az, W=108, H=140, follow=True, props=None, look=None, dist=11.5, el=8, y=2.6):
    r = []
    for i in np.linspace(t0 * t.fps, t1 * t.fps, n).round().astype(int):
        i = min(max(i, 0), t.n - 1)
        b = t.at(i)
        c = look or (b["torso"][0, 3], y, b["torso"][2, 3])
        im = draw.picture([draw.person(b, look_of.get(t.name))] + (props or []), az=az, el=el, W=W, H=H, look=c, dist=dist)
        draw.label(im, f"{t.name + ' ' if not r else ''}{i / t.fps:.2f}")
        r.append(im)
    return r


look_of = {}


def measure(t):
    dt = 1 / t.fps
    out = {}
    # feet: how far a standing foot goes over the ground (its lowest edge must stay): sum over one stand
    slide = 0
    for k, leg in (("r", "rl"), ("l", "ll")):
        f = t.feet[k]
        g = f[:, 4] < 0.5
        d = np.linalg.norm(np.diff(f[:, [0, 2]], axis=0), axis=1)
        both = g[1:] & g[:-1]
        run = 0
        for a, b in zip(d, both):
            run = run + a if b else 0
            slide = max(slide, run)
    out["slide"] = slide
    # lowest point of the legs against the floor, corners
    low = []
    Q = np.array([[x, -1, z] for x in (-0.5, 0.5) for z in (-0.5, 0.5)])
    for leg, k in (("rl", "r"), ("ll", "l")):
        M = t.B[leg]
        c = np.einsum("tij,kj->tki", M[:, :3, :3], Q) + M[:, None, :3, 3]
        y = c[:, :, 1].min(1) - t.feet[k][:, 1]
        low.append(y)
    low = np.array(low)
    out["sink"] = float(-min(0, low.min()))
    g = np.array([t.feet["r"][:, 4], t.feet["l"][:, 4]]) < 0.5
    out["hover"] = float(low[g].max()) if g.any() else 0
    # jumps: how far a block leaves the way it was on, from one picture to the next (at 60 a second)
    jump, where = 0, ""
    for k, M in t.B.items():
        for c in ([0, -1, 0], [0, 1, 0], [0.5, 0, -0.5]):
            p = np.einsum("tij,j->ti", M[:, :3, :3], np.array(c, float)) + M[:, :3, 3]
            v = np.diff(p, axis=0)  # a pop = one picture whose step does not fit to the one before and the one after
            a = np.linalg.norm(v[1:-1] - 0.5 * (v[:-2] + v[2:]), axis=1) * min(1, 60 / t.fps * 1.0)
            i = int(a.argmax())
            if a[i] > jump:
                jump, where = float(a[i]), f"{k}@{(i + 2) * dt:.2f}"
    out["jump"], out["at"] = jump, where
    # shoulders and hips: is the joint inside the block, does the end of the block reach it
    gap = 0
    T = t.B["torso"]
    for k, p in (("ra", (1.5, 0.55, 0)), ("la", (-1.5, 0.55, 0))):
        w = np.einsum("tij,j->ti", T[:, :3, :3], np.array(p, float)) + T[:, :3, 3]
        L = np.einsum("tji,tj->ti", t.B[k][:, :3, :3], w - t.B[k][:, :3, 3])
        o = np.maximum(np.abs(L) - [0.5, 1.0, 0.5], 0)
        gap = max(gap, float(np.linalg.norm(o, axis=1).max()))
    out["shoulder"] = gap
    gap = 0
    for k, p in (("rl", (0.5, -1, 0)), ("ll", (-0.5, -1, 0))):
        w = np.einsum("tij,j->ti", T[:, :3, :3], np.array(p, float)) + T[:, :3, 3]
        L = np.einsum("tji,tj->ti", t.B[k][:, :3, :3], w - t.B[k][:, :3, 3])
        o = np.maximum(np.abs(L) - [0.5, 1.0, 0.5], 0)
        gap = max(gap, float(np.linalg.norm(o, axis=1).max()))
    out["hip"] = gap
    yaw = lambda M: np.arctan2(M[:, 0, 2], M[:, 2, 2])
    rel = lambda a, b: np.degrees(np.abs((a - b + np.pi) % (2 * np.pi) - np.pi))
    out["chest"] = float(max(np.percentile(rel(yaw(T), 0.5 * (yaw(t.B["rl"]) + np.unwrap(np.stack([yaw(t.B["rl"]), yaw(t.B["ll"])]), axis=0)[1])), 99), 0))
    # belt up and down while he walks
    w = t.walks > 0.5
    y = T[:, 1, 3]
    out["bob"] = float(np.ptp(y[w][len(y[w]) // 3 :])) if w.sum() > t.fps else 0
    return out


if __name__ == "__main__":
    a = sys.argv[1:]
    d = a.pop(0)
    if a and a[0] == "--measure":
        names = a[1:] or sorted(f[:-4] for f in os.listdir(d) if f.endswith(".bin"))
        print("%-22s %6s %6s %6s  %6s %-10s %6s %6s %6s %5s" % ("scene", "slide", "sink", "hover", "jump", "where", "shoul", "hip", "chest", "bob"))
        for n in names:
            m = measure(Take(d, n))
            print("%-22s %6.3f %6.3f %6.3f  %6.3f %-10s %6.3f %6.3f %6.1f %5.2f" % (n, m["slide"], m["sink"], m["hover"], m["jump"], m["at"], m["shoulder"], m["hip"], m["chest"], m["bob"]))
    elif "--film" in a:
        i = a.index("--film")
        t = Take(d, a[0])
        az = float(a[i + 2]) if len(a) > i + 2 else 30
        pics = []
        for k in range(0, t.n, max(1, int(t.fps / 30))):
            b = t.at(k)
            pics.append(draw.picture([draw.person(b)], az=az, el=8, W=360, H=300, look=(b["torso"][0, 3], 2.6, b["torso"][2, 3]), dist=12))
        draw.film(pics, a[i + 1])
    else:
        o = a.index("-o")
        out = a[o + 1]
        rows = []
        for x in a[:o]:
            w = x.split(":")
            t = Take(d, w[0])
            t0 = float(w[1]) if len(w) > 1 else 0
            t1 = float(w[2]) if len(w) > 2 else t.n / t.fps
            n = int(w[3]) if len(w) > 3 else 12
            for az in (w[4].split(",") if len(w) > 4 else ("90", "20")):
                rows.append(strip(t, t0, t1, n, float(az)))
        draw.sheet(rows, out)
