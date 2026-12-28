"""man.py: a real person laid on the six blocks. Same maths as PeopleLife.solve in the game (keep both equal).
Space "stage": x = his right, y = up from the ground, -z = the way he faces, studs, radians. + pitch = back / up, + yaw = to his left, + roll = right side up.
A pose is a dict of numbers: hip (middle of the belt), tor (pitch yaw roll), head (pitch yaw roll, seen from the feet), hr hl (end of the hands, stage space), br bl (way from the hand to the elbow, unit), sr sl (middle of the soles, y = height), yr yl (turn of the feet)."""
import numpy as np

import bvh

S = 2 / 0.94  # his hip joint is 0.94 m high, a block man's 2 studs
ARM = 1.95  # length of the arm from the shoulder point to the end of the hand
SH = (1.5, 0.55, 0.0)  # shoulder point in the chest
NEAR = 0.40  # the arm block may pass the shoulder point that far away: then no gap can open


def unit(v):
    v = np.asarray(v, float)
    return v / np.maximum(np.linalg.norm(v, axis=-1, keepdims=True), 1e-9)


def eul(p, y, r):
    """CFrame.fromOrientation(p, y, r)"""
    cp, sp, cy, sy, cr, sr = np.cos(p), np.sin(p), np.cos(y), np.sin(y), np.cos(r), np.sin(r)
    Y = np.array([[cy, 0, sy], [0, 1, 0], [-sy, 0, cy]])
    X = np.array([[1, 0, 0], [0, cp, -sp], [0, sp, cp]])
    Z = np.array([[cr, -sr, 0], [sr, cr, 0], [0, 0, 1]])
    return Y @ X @ Z


def ang(R):
    """rotation matrices -> pitch yaw roll like CFrame:ToOrientation"""
    R = np.asarray(R)
    return np.stack([np.arcsin(np.clip(-R[..., 1, 2], -1, 1)), np.arctan2(R[..., 0, 2], R[..., 2, 2]), np.arctan2(R[..., 1, 0], R[..., 1, 1])], -1)


def M(R, p):
    m = np.eye(4)
    m[:3, :3], m[:3, 3] = R, p
    return m


def lay(hand, u, right):
    """arm block: its lower end at the hand, u = way to its upper end, its right side close to the right of the body"""
    x = right - u * (right @ u)
    if np.linalg.norm(x) < 0.2:
        x = np.array([0, 0, 1.0]) - u * u[2]
    x = unit(x)
    return M(np.stack([x, u, np.cross(x, u)], 1), hand + u)


def arm_dir(hand, sh, want):
    """the way of the arm block: as he holds his forearm, but it always runs over the shoulder"""
    d = sh - hand
    n = np.linalg.norm(d)
    if n < 1e-3:
        return unit(want)
    d = d / n
    want = unit(want)
    lim = np.arcsin(min(1, NEAR / n)) if n > NEAR else np.pi
    c = np.clip(want @ d, -1, 1)
    a = np.arccos(c)
    if a <= lim:
        return want
    side = want - d * c
    s = np.linalg.norm(side)
    if s < 1e-6:
        return d
    return d * np.cos(lim) + side / s * np.sin(lim)


def leg(hip, foot, yaw, up):
    """a leg as one block: it runs to the hip and stands on the lowest edge of its sole (heel, flat, toes), like a real foot rolls"""
    s, c = np.sin(yaw), np.cos(yaw)
    ex, ez, h = hip[0] - foot[0], hip[2] - foot[2], hip[1] - up
    d = np.hypot(ex, ez)
    if d > 1e-4:
        ex, ez = ex / d, ez / d
    else:
        ex, ez = 0.0, -1.0
    rd, kd = c * ex - s * ez, s * ex + c * ez
    w = 0.5 * (abs(rd) + abs(kd))
    far = d - w
    n = np.hypot(h, far)
    tip = min(np.arctan2(far, h) + np.arcsin(min(1, w / n)), 1.46)
    ts, tc = np.sin(tip), np.cos(tip)
    along, high = w - w * tc + ts, w * ts + tc
    R = np.array([[rd * ex * tc + kd * ez, ex * ts, kd * ex * tc - rd * ez], [-rd * ts, tc, -kd * ts], [rd * ez * tc - kd * ex, ez * ts, kd * ez * tc + rd * ex]])
    return M(R, [foot[0] + ex * along, up + high, foot[2] + ez * along])


def reach(dx, dz):
    """how high the hip can be over a sole that stands dx, dz away"""
    d2 = min(dx * dx + dz * dz, 3.4)
    d = 1 - 0.5 * (1 - np.sqrt(1 - d2 * 0.25)) / max(np.sqrt(d2), 0.1)
    return np.sqrt(4 - d2 * d * d) + 0.25 * d * (abs(dx) + abs(dz))


def solve(p):
    T = eul(*p["tor"])
    hip = np.asarray(p["hip"], float)
    H = eul(*p["head"])
    neck = hip + T @ np.array([0, 2.0, 0])
    b = dict(torso=M(T, hip + T @ np.array([0, 1.0, 0])), head=M(H, neck + H @ np.array([0, 0.5, 0])))
    for s, k in ((1, "r"), (-1, "l")):
        sh = hip + T @ (np.array([s * SH[0], 1 + SH[1], SH[2]]) + np.asarray(p.get("sh" + k, (0, 0, 0))))
        h = np.asarray(p["h" + k], float)
        b[k + "a"] = lay(h, arm_dir(h, sh, np.asarray(p["b" + k], float)), T[:, 0])
        j = hip + T @ np.array([0.5 * s, 0, 0])
        f = np.asarray(p["s" + k], float)
        b[k + "l"] = leg(j, f, p["y" + k], max(f[1], 0))
    return b


# ---------------------------------------------------------------- from the capture to these numbers
def smooth(x, n):
    n = int(n)
    if n < 2:
        return x
    k = np.hanning(n + 2)[1:-1]
    k /= k.sum()
    p = n // 2
    y = np.pad(x, ((p, n - 1 - p),) + ((0, 0),) * (x.ndim - 1), mode="edge")
    f = lambda q: np.convolve(q, k, "valid")
    return np.stack([f(y[:, i]) for i in range(y.shape[1])], 1) if x.ndim == 2 else f(y)


def frame(right, up):
    u = unit(up)
    r = unit(right - u * (right * u).sum(-1, keepdims=True))
    return np.stack([r, u, np.cross(r, u)], -1)


def body(c):
    """world rotations of belt, chest, head, places of the joints, in studs"""
    P, R = c["P"], c["R"]
    mid = lambda a, b: (P[a] + P[b]) / 2
    sh, hp = unit(P["RightArm"] - P["LeftArm"]), unit(P["RightUpLeg"] - P["LeftUpLeg"])
    hip = mid("RightUpLeg", "LeftUpLeg")
    up = mid("RightArm", "LeftArm") - hip
    H = R["Head"]
    return dict(belt=frame(hp, up), chest=frame(sh, up), tor=frame(hp * 0.5 + sh * 0.5, up), head=np.stack([-H[..., 0], H[..., 1], -H[..., 2]], -1), hip=hip * S)


def take(name, t0=0.0, t1=1e9, fps=30, face=None, lean=None, look=None, smooth_s=0.0, path=False):
    """one piece of a clip as rows of numbers (stage space of its first picture, or of `face` = seconds at which he looks ahead).
    lean = pitch of the chest that counts as upright, look = pitch of the head that counts as level (None: the middle of the piece).
    path = True: his way stays in (else the middle between his feet at the start is the origin and he moves from there, too)"""
    c = bvh.clip(name)
    b = body(c)
    f = c["fps"]
    t1 = min(t1, (c["T"] - 1) / f)
    n = int(round((t1 - t0) * fps)) + 1
    src = np.clip((t0 + np.arange(n) / fps) * f, 0, c["T"] - 1.001)
    i0 = np.floor(src).astype(int)
    u = src - i0
    lerp = lambda a: a[i0] * (1 - u.reshape((-1,) + (1,) * (a.ndim - 1))) + a[i0 + 1] * u.reshape((-1,) + (1,) * (a.ndim - 1))
    P = {k: lerp(v) * S for k, v in c["P"].items()}
    ortho = lambda R: frame(R[..., 0], R[..., 1])
    B = {k: ortho(lerp(b[k])) for k in ("belt", "chest", "tor", "head")}
    hip = lerp(b["hip"])
    # which way he faces
    if isinstance(face, (int, float)):
        k = int(np.clip(round((face - t0) * fps), 0, n - 1))
        d = -(B["belt"][k][:, 2] + B["chest"][k][:, 2])
    else:
        d = -(B["belt"][:, :, 2] + B["chest"][:, :, 2]).mean(0) if face is None else np.array([np.sin(np.radians(face[0])), 0, -np.cos(np.radians(face[0]))])
    d = unit(d * [1, 0, 1])
    z = -d
    Q = np.stack([np.cross([0, 1.0, 0], z), [0, 1.0, 0], z], 0)
    ank = {k: P[s + "Foot"] for k, s in (("r", "Right"), ("l", "Left"))}
    toe = {k: P[s + "ToeBase"] for k, s in (("r", "Right"), ("l", "Left"))}
    allank = np.minimum(c["P"]["RightFoot"][:, 1], c["P"]["LeftFoot"][:, 1]) * S
    g = np.percentile(allank, 6)  # an ankle that stands
    org = (ank["r"][0] + ank["l"][0]) / 2 * [1, 0, 1]
    L = lambda v: (v - org) @ Q.T
    o = dict(n=n, fps=fps, name=name, t0=t0)
    o["hip"] = L(hip)
    o["hip"][:, 1] = hip[:, 1] - g + 0.17
    o["tor"] = np.unwrap(ang(Q @ B["tor"]), axis=0)
    o["belt"] = np.unwrap(ang(Q @ B["belt"]), axis=0)
    o["chest"] = np.unwrap(ang(Q @ B["chest"]), axis=0)
    o["head"] = np.unwrap(ang(Q @ B["head"]), axis=0)
    up = {}
    for k, s, x in (("r", "Right", 1), ("l", "Left", -1)):
        a, e, h = P[s + "Arm"], P[s + "ForeArm"], P[s + "Hand"]
        full = np.linalg.norm(e - a, axis=1) + np.linalg.norm(h - e, axis=1)
        v = (h - a) / full[:, None]  # 1 = stretched
        fore, line = unit(e - h), unit(a - h)
        bend = np.clip((np.linalg.norm(v, axis=1) - 0.55) / 0.4, 0, 1)[:, None]
        # seen from the real chest, then given to the chest of the block man (his turn is taken out later)
        C = B["tor"]
        o["v" + k] = np.einsum("tji,tj->ti", C, v)
        o["f" + k] = np.einsum("tji,tj->ti", C, unit(fore * (1 - bend) + line * bend))
        o["g" + k] = np.einsum("tji,tj->ti", C, fore)
        q = L(ank[k])
        w = (toe[k] - ank[k]) @ Q.T
        o["y" + k] = np.unwrap(np.arctan2(-w[:, 0], -w[:, 2]))
        o["s" + k] = np.stack([q[:, 0], np.maximum(ank[k][:, 1] - g, 0), q[:, 2]], 1)
    if lean is None:
        lean = np.median(o["tor"][:, 0])
    if look is None:
        look = np.median(o["head"][:, 0])
    o["tor"][:, 0] -= lean
    o["head"][:, 0] -= look
    o["lean0"], o["look0"] = lean, look
    if smooth_s:
        for k in ("hip", "tor", "head", "vr", "vl", "fr", "fl", "gr", "gl"):
            o[k] = smooth(o[k], smooth_s * fps)
    return o


def row(o, i, twist=0.0, arms="f"):
    """picture i of a take as a pose. twist = how much of the turn of the chest against the feet stays in"""
    face = 0.5 * (o["yr"][i] + o["yl"][i]) if False else 0.0
    t = o["tor"][i].copy()
    t[1] = face + (t[1] - face) * twist
    T = eul(*t)
    hip = o["hip"][i]
    p = dict(hip=hip, tor=t, head=o["head"][i], sr=o["sr"][i], sl=o["sl"][i], yr=o["yr"][i], yl=o["yl"][i])
    for k, s in (("r", 1), ("l", -1)):
        sh = hip + T @ np.array([s * SH[0], 1 + SH[1], SH[2]])
        p["h" + k] = sh + T @ (o["v" + k][i] * ARM)
        p["b" + k] = T @ o[arms + k][i]
    return p


if __name__ == "__main__":
    # man.py OUT.png clip:from:to:count[:az,az] ...   real people on the blocks, one row per view
    import sys
    import draw
    rows = []
    for a in sys.argv[2:]:
        w = a.split(":")
        t0, t1, k = float(w[1]), float(w[2]), int(w[3])
        o = take(w[0], t0, t1, fps=30)
        idx = np.linspace(0, o["n"] - 1, k).round().astype(int)
        for az in (w[4].split(",") if len(w) > 4 else ("20", "90")):
            r = []
            for i in idx:
                p = row(o, i)
                im = draw.picture([draw.person(solve(p))], az=float(az), el=8, W=112, H=150, look=(p["hip"][0], 2.6, p["hip"][2]), dist=11.5)
                draw.label(im, f"{w[0] + ' ' if i == idx[0] else ''}{t0 + i / 30:.1f}")
                r.append(im)
            rows.append(r)
    draw.sheet(rows, sys.argv[1])
