"""bvh.py: reads the motion capture clips (CMU Graphics Lab Motion Capture Database, BVH conversion by B. Hahne: free to use, also in a game that is sold; the raw files may not be passed on, so they never go into this repo).
clip("18_08") -> dict(P = {joint: [T, 3] metres}, R = {joint: [T, 3, 3]}, fps, T). Clips are looked for in $ANIM_BVH, a missing one is loaded from the mirror. A read clip is kept as .npz beside it."""
import os
import subprocess
import numpy as np

HOME = os.environ.get("ANIM_BVH", "/tmp/claude-0/s/397983799441/scratchpad/anim/bvh")
URL = "https://raw.githubusercontent.com/una-dinosauria/cmu-mocap/master/data/%03d/%s.bvh"
SLOW = {62, 74, 77, 79, 80, 93, 103, 115, 139, 141, 143}  # these were filmed with 60 pictures a second although the file says 120 (measured: free fall, step rhythm)


def rot(ax, a):
    a = np.radians(a)
    c, s, o, z = np.cos(a), np.sin(a), np.ones_like(a), np.zeros_like(a)
    m = {"X": [[o, z, z], [z, c, -s], [z, s, c]], "Y": [[c, z, s], [z, o, z], [-s, z, c]], "Z": [[c, -s, z], [s, c, z], [z, z, o]]}[ax]
    return np.stack([np.stack(r, -1) for r in m], -2)


def fetch(name):
    f = f"{HOME}/{name}.bvh"
    if not os.path.exists(f):
        os.makedirs(HOME, exist_ok=True)
        subprocess.run(["curl", "-sS", "-f", "-m", "90", "-o", f, URL % (int(name.split("_")[0]), name)], check=True)
    return f


def parse(f):
    head, body = open(f).read().split("MOTION")
    J, stack, cur = [], [], None
    for l in head.split("\n"):
        w = l.split()
        if not w:
            continue
        if w[0] in ("ROOT", "JOINT"):
            J.append(dict(name=w[1], par=stack[-1] if stack else -1, ch=[]))
            cur = len(J) - 1
        elif w[0] == "End":
            J.append(dict(name=J[cur]["name"] + "_end", par=cur, ch=[]))
            cur = len(J) - 1
        elif w[0] == "OFFSET":
            J[cur]["off"] = np.array([float(x) for x in w[1:4]])
        elif w[0] == "CHANNELS":
            J[cur]["ch"] = w[2:]
        elif w[0] == "{":
            stack.append(cur)
        elif w[0] == "}":
            stack.pop()
            cur = stack[-1] if stack else None
    i = body.index("Frame Time")
    e = body.index("\n", i)
    dt = float(body[i:e].split(":")[1])
    n = sum(len(j["ch"]) for j in J)
    X = np.array(body[e:].split(), np.float64)
    return J, X[: len(X) // n * n].reshape(-1, n), 1 / dt


KEEP = ("Hips", "RightUpLeg", "RightLeg", "RightFoot", "RightToeBase", "LeftUpLeg", "LeftLeg", "LeftFoot", "LeftToeBase", "RightArm", "RightForeArm", "RightHand", "LeftArm", "LeftForeArm", "LeftHand",
        "Neck", "Neck1", "Head", "Head_end", "Spine", "Spine1", "RightShoulder", "LeftShoulder", "LeftHandIndex1", "RightHandIndex1")
_mem = {}


def clip(name, step=2):
    if name in _mem:
        return _mem[name]
    z = f"{HOME}/{name}.npz"
    if not os.path.exists(z):
        J, X, fps = parse(fetch(name))
        X = X[1::step].astype(np.float64)  # picture 0 is a T pose
        fps /= step
        T, k = len(X), 0
        WP, WR, out = [], [], {}
        for j in J:
            L = np.tile(np.eye(3), (T, 1, 1))
            off = np.tile(j["off"], (T, 1)).astype(float)
            for c in j["ch"]:
                v = X[:, k]
                k += 1
                if c.endswith("position"):
                    off[:, "XYZ".index(c[0])] = v if j["par"] < 0 else off[:, "XYZ".index(c[0])] + v
                else:
                    L = L @ rot(c[0], v)
            if j["par"] < 0:
                wp, wr = off, L
            else:
                p = j["par"]
                wp, wr = WP[p] + np.einsum("tij,tj->ti", WR[p], off), WR[p] @ L
            WP.append(wp)
            WR.append(wr)
            if j["name"] in KEEP:
                out["P_" + j["name"]], out["R_" + j["name"]] = wp, wr
        leg = np.linalg.norm(out["P_LeftLeg"] - out["P_LeftUpLeg"], axis=1).mean() + np.linalg.norm(out["P_LeftFoot"] - out["P_LeftLeg"], axis=1).mean()
        for n in list(out):
            if n[0] == "P":
                out[n] = out[n] * (0.86 / leg)  # everybody the same size: 86 cm from hip to ankle, metres
        if int(name.split("_")[0]) in SLOW:
            fps /= 2
        np.savez(z, fps=fps, **{n: v.astype(np.float32) for n, v in out.items()})
    d = np.load(z)
    c = dict(P={n[2:]: d[n].astype(np.float64) for n in d.files if n[0] == "P"}, R={n[2:]: d[n].astype(np.float64) for n in d.files if n[0] == "R"}, fps=float(d["fps"]), name=name)
    c["T"] = len(c["P"]["Hips"])
    if len(_mem) > 60:
        _mem.clear()
    _mem[name] = c
    return c


if __name__ == "__main__":
    import sys
    for n in sys.argv[1:]:
        c = clip(n)
        h = c["P"]["Hips"]
        v = np.linalg.norm(np.diff(h[:, [0, 2]], axis=0), axis=1) * c["fps"]
        print(n, "%.1f s, %.0f fps" % (c["T"] / c["fps"], c["fps"]), "hips %.2f..%.2f m, speed mean %.2f max %.2f" % (h[:, 1].min(), h[:, 1].max(), v.mean(), v.max()))
