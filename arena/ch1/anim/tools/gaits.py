"""gaits.py: walks and runs out of many real people -> gaits.json (small curves, one stride, 0 = the right heel lands).
Channels: hx hy hz (belt, studs, away from his straight way), tp ty tr (chest pitch, turn, roll), kp ky kr (head), then for each arm the hand seen from the shoulder in the chest (vx vy vz, 1 = arm length) and the way of the arm block (fx fy fz).
Feet: when each one stands, how it flies (way and height over the time in the air), how wide, how far in front.
gaits.py            makes ../gaits.json and prints the table
gaits.py --look OUT.png NAME ..   the loops played on blocks"""
import json
import os
import sys
import numpy as np
import bvh
import man

HERE = os.path.dirname(os.path.abspath(__file__))
N, K = 64, 4
CH = ["hx", "hy", "hz", "tp", "ty", "tr", "kp", "ky", "kr"] + [a + s + q for s in "rl" for a in "vf" for q in "xyz"]
FT = [a + s for s in "rl" for a in ("fx", "fy", "fz", "yaw")]
_rest = {}


def rest(name):
    """pitch of his chest when he stands straight (T pose of the skeleton)"""
    s = name.split("_")[0]
    if s not in _rest:
        J, X, _ = bvh.parse(bvh.fetch(name))
        P = []
        for j in J:
            P.append(j["off"] * 0 if j["par"] < 0 else P[j["par"]] + j["off"])
        n = {j["name"]: p for j, p in zip(J, P)}
        up = (n["RightArm"] + n["LeftArm"]) / 2 - (n["RightUpLeg"] + n["LeftUpLeg"]) / 2
        _rest[s] = float(np.arctan2(-up[2], up[1]))
    return _rest[s]


def series(name, win=0.8, look=False):
    c = bvh.clip(name)
    b = man.body(c)
    f = c["fps"]
    P = c["P"]
    T = c["T"]
    p = man.smooth(b["hip"][:, [0, 2]], int(f * win) | 1)
    v = np.gradient(p, axis=0) * f
    sp = np.linalg.norm(v, axis=1)
    lk = man.smooth(-b["tor"][:, :, 2][:, [0, 2]], int(f * 0.8) | 1)
    d = lk / np.linalg.norm(lk, axis=1)[:, None] if look else np.where(sp[:, None] > 0.6, v / np.maximum(sp, 1e-6)[:, None], lk / np.linalg.norm(lk, axis=1)[:, None])
    z = np.stack([-d[:, 0], 0 * d[:, 0], -d[:, 1]], 1)
    x = np.cross(np.tile([0.0, 1, 0], (T, 1)), z)
    Q = np.stack([x, np.tile([0.0, 1, 0], (T, 1)), z], 1)
    L = lambda q: np.einsum("tij,tj->ti", Q, q)
    W = lambda R: np.einsum("tij,tjk->tik", Q, R)
    g = np.percentile(np.minimum(P["RightFoot"][:, 1], P["LeftFoot"][:, 1]) * man.S, 8)
    o = {}
    off = b["hip"].copy()
    off[:, [0, 2]] -= p
    off[:, 1] = 0
    h = L(off)
    o["hx"], o["hz"], o["hy"] = h[:, 0], h[:, 2], b["hip"][:, 1] - g + 0.17 - 2
    a = man.ang(W(b["tor"]))
    o["tp"], o["ty"], o["tr"] = a[:, 0] - rest(name), np.unwrap(a[:, 1]), a[:, 2]
    a = man.ang(W(b["head"]))
    o["kp"], o["ky"], o["kr"] = a[:, 0], np.unwrap(a[:, 1]), a[:, 2]
    a = man.ang(W(b["belt"]))
    o["by"] = np.unwrap(a[:, 1])
    a = man.ang(W(b["chest"]))
    o["cy"] = np.unwrap(a[:, 1])
    for s, S in (("r", "Right"), ("l", "Left")):
        A, E, H = P[S + "Arm"], P[S + "ForeArm"], P[S + "Hand"]
        full = np.linalg.norm(E - A, axis=1) + np.linalg.norm(H - E, axis=1)
        w = (H - A) / full[:, None]
        fore, line = man.unit(E - H), man.unit(A - H)
        bend = np.clip((np.linalg.norm(w, axis=1) - 0.55) / 0.4, 0, 1)[:, None]
        w = np.einsum("tji,tj->ti", b["tor"], w)
        e = np.einsum("tji,tj->ti", b["tor"], man.unit(fore * (1 - bend) + line * bend))
        for i, q in enumerate("xyz"):
            o["v" + s + q], o["f" + s + q] = w[:, i], e[:, i]
        k = L(P[S + "Foot"] * man.S - b["hip"])
        o["fx" + s], o["fz" + s] = k[:, 0], k[:, 2]
        o["fy" + s] = P[S + "Foot"][:, 1] * man.S - g
        t = L(P[S + "ToeBase"] - P[S + "Foot"])
        o["yaw" + s] = np.arctan2(-t[:, 0], -t[:, 2])
        gv = np.gradient(man.smooth(P[S + "Foot"] * man.S, 5), axis=0) * f
        o["gs" + s] = np.linalg.norm(gv[:, [0, 2]], axis=1)  # speed of the ankle over the ground
    turn = np.gradient(np.unwrap(np.arctan2(d[:, 0], d[:, 1]))) * f
    return o, sp, turn, f


def strides(o, sp, turn, f, lo, hi, tmin, tmax, t0, t1, maxturn):
    z = man.smooth(o["fzr"], 5)
    n = int(f * (0.17 if np.median(sp) < 6 else 0.1))
    pk = [i for i in range(n, len(z) - n) if z[i] == z[i - n : i + n + 1].min() and z[i] < -0.2]
    q = []
    for a, b in zip(pk, pk[1:]):
        if a / f < t0 or b / f > t1:
            continue
        if f * tmin < b - a < f * tmax and sp[a:b].min() > lo and sp[a:b].max() < hi and np.abs(np.degrees(turn[a:b])).mean() < maxturn:
            q.append((a, b))
    return q


SWAP = lambda k: k[:-2] + {"r": "l", "l": "r"}[k[-2]] + k[-1] if k[0] in "vf" and len(k) == 3 and k[-1] in "xyz" else k[:-1] + {"r": "l", "l": "r"}[k[-1]]


def flipped(k):  # which numbers change their sign in the mirror
    return k in ("hx", "ty", "tr", "ky", "kr", "by", "cy") or (len(k) == 3 and k[-1] == "x") or k in ("fxr", "fxl", "yawr", "yawl")


def loop(names, lo=0.8, hi=99, tmin=0.4, tmax=2.4, sym=True, t0=0, t1=1e9, maxturn=40, keep=75, win=0.8):
    ALL = CH + ["by", "cy"] + FT + ["gsr", "gsl"]
    C, info = [], []
    for n in names:
        o, sp, turn, f = series(n, win)
        for a, e in strides(o, sp, turn, f, lo, hi, tmin, tmax, t0, t1, maxturn):
            t = np.linspace(a, e, N + 1)
            s = np.stack([np.interp(t, np.arange(len(sp)), o[k]) for k in ALL], 1)
            s -= np.linspace(0, 1, N + 1)[:, None] * (s[-1] - s[0])
            C.append(s[:-1])
            info.append((n, (e - a) / f, sp[a:e].mean()))
    if not C:
        return None
    C = np.array(C)
    m = np.median(C, 0)
    d = np.sqrt(((C - m) ** 2)[:, :, : len(CH)].mean((1, 2)))
    g = d <= np.percentile(d, keep)
    m = C[g].mean(0)
    I = [i for i, k in zip(info, g) if k]
    if sym:
        w = np.roll(m, -N // 2, axis=0)
        r = np.zeros_like(m)
        for i, k in enumerate(ALL):
            paired = k in FT or k in ("gsr", "gsl") or (len(k) == 3 and k[0] in "vf")
            src = SWAP(k) if paired else k
            r[:, i] = w[:, ALL.index(src)] * (-1 if flipped(k) else 1)
        m = (m + r) / 2
    cyc = float(np.mean([i[1] for i in I]))
    v = float(np.mean([i[2] for i in I]))
    q = {k: m[:, i] for i, k in enumerate(ALL)}
    return dict(q=q, cycle=cyc, speed=v, stride=v * cyc, n=len(I), clips=sorted(set(i[0] for i in I)))


def fourier(x):
    F = np.fft.rfft(x) / N
    return [round(float(F[0].real), 4)] + [round(float(w), 4) for h in range(1, K + 1) for w in (2 * F[h].real, -2 * F[h].imag)]


def feet(l):
    """when each foot stands, how it flies"""
    q, out = l["q"], {}
    for s in "rl":
        speed = q["gs" + s]
        low = q["fy" + s] < q["fy" + s].min() + 0.24 * max(1, (q["fy" + s].max() - q["fy" + s].min()))
        still = (speed < 0.42 * l["speed"] + 0.25) & low
        # the longest run of standing round the loop
        best, cur, st = 0, 0, 0
        for i in range(2 * N):
            if still[i % N]:
                cur += 1
                if cur > best and cur <= N:
                    best, st = cur, i - cur + 1
            else:
                cur = 0
        on, duty = (st % N) / N, best / N
        k = [(on * N + best + (N - best) * j / 12) for j in range(13)]
        per = lambda x: np.interp(np.mod(k, N), np.arange(N + 1), np.r_[x, x[0]])
        # the way over the ground while he flies = way seen from the hips + what the hips go
        z = -(np.interp(np.array(k), np.arange(3 * N), np.tile(q["fz" + s], 3)) - np.array(k) / N * l["stride"])
        w = (z - z[0]) / (z[-1] - z[0])
        y = per(q["fy" + s])
        y = y - np.linspace(y[0], y[-1], 13)
        out[s] = dict(on=round(float(on), 3), duty=round(float(duty), 3), lift=round(float(y.max()), 3), way=[round(float(x), 3) for x in w], high=[round(float(x / max(y.max(), 1e-3)), 3) for x in np.maximum(y, 0)],
                      wide=round(float(abs(np.mean(q["fx" + s][still]))) if still.any() else 0, 3), toe=round(float(np.degrees(np.mean(q["yaw" + s][still]))) if still.any() else 0, 1),
                      front=round(float(-q["fz" + s].min()), 3), back=round(float(q["fz" + s].max()), 3))
    return out


# name: clips, options
SRC = {
    "calm": (["39_%02d" % i for i in range(1, 15)], dict(lo=2.6)),
    "calm_b": (["35_%02d" % i for i in list(range(1, 17)) + list(range(28, 35))], dict(lo=2.2)),
    "calm_c": (["136_20", "136_21", "136_22", "136_23", "136_24"], dict(lo=1.6)),
    "easy": (["142_13", "91_29", "91_31", "91_34", "104_19", "104_22"], dict(lo=1.3)),
    "fast": (["81_04", "82_12", "91_17", "91_22", "104_28", "104_29", "08_01", "08_05", "08_06", "08_08"], dict(lo=2.6)),
    "rush": (["142_14"], dict(lo=2.4, maxturn=60)),
    "tired": (["91_14", "91_13", "82_10"], dict(lo=1.2)),
    "sad": (["142_15", "142_05"], dict(lo=0.9)),
    "slow": (["91_10", "91_27", "104_35", "37_01"], dict(lo=1.0)),
    "old": (["137_33"], dict(lo=0.6, maxturn=60)),
    "old_b": (["91_21"], dict(lo=0.6, tmax=3.2)),
    "knee": (["142_12"], dict(lo=1.0, sym=False, tmax=2.0)),
    "limp": (["91_24", "91_16"], dict(lo=0.6, sym=False, tmax=2.8)),
    "sneak": (["139_28", "139_30"], dict(lo=0.7, tmax=2.9)),
    "sneak_b": (["139_29", "139_31"], dict(lo=0.5, tmax=3.4)),
    "careful": (["91_18", "91_32"], dict(lo=0.7, tmax=2.8)),
    "woman": (["144_33", "144_34"], dict(lo=1.5)),
    "woman_b": (["113_25", "111_34", "111_35"], dict(lo=1.4)),
    "woman_c": (["137_24"], dict(lo=1.4, maxturn=60)),
    "woman_run": (["106_30", "106_31", "106_22", "106_33"], dict(lo=3.0, tmin=0.3, maxturn=60)),
    "run": (["35_17", "35_18", "35_19", "35_20", "35_21", "35_22", "35_23", "35_24", "35_25", "35_26"], dict(lo=4, tmin=0.3, maxturn=60)),
    "run_b": (["09_%02d" % i for i in range(1, 12)], dict(lo=4, tmin=0.3, maxturn=60)),
    "run_c": (["127_06", "127_07", "127_08"], dict(lo=4, tmin=0.3, maxturn=60)),
    "run_d": (["143_01", "143_42", "141_34"], dict(lo=4, tmin=0.3, maxturn=60)),
    "jog": (["16_35", "16_36", "16_45", "16_46"], dict(lo=4, tmin=0.3, maxturn=60)),
}


def table(G):
    print("%-10s %3s %5s %5s %5s | %5s %5s %5s | %5s %5s %5s | %5s %5s | %5s %5s %5s %5s | %s" % ("gait", "n", "v", "st/s", "step", "hipY", "bob", "sway", "lean", "nod", "roll", "headP", "hNod", "dutyR", "dutyL", "offL", "lift", "wide toe front back arms(deg swing) hand"))
    for n, l in G.items():
        q, F = l["q"], l["feet"]
        D = lambda x: np.degrees(np.ptp(x))
        sw = [np.degrees(np.ptp(np.arctan2(-q["v" + s + "z"], -q["v" + s + "y"]))) for s in "rl"]
        rel = (F["l"]["on"] - F["r"]["on"]) % 1
        print("%-10s %3d %5.2f %5.2f %5.2f | %5.2f %5.2f %5.2f | %+5.1f %5.1f %5.1f | %+5.1f %5.1f | %5.2f %5.2f %5.2f %5.2f | %.2f/%.2f %+.0f %.2f %.2f  %.0f/%.0f  %.2f" % (
            n, l["n"], l["speed"], 2 / l["cycle"], l["stride"] / 2, q["hy"].mean(), np.ptp(q["hy"]), np.ptp(q["hx"]), np.degrees(q["tp"].mean()), D(q["tp"]), D(q["tr"]), np.degrees(q["kp"].mean()), D(q["kp"]),
            F["r"]["duty"], F["l"]["duty"], rel, F["r"]["lift"], F["r"]["wide"], F["l"]["wide"], F["r"]["toe"], F["r"]["front"], F["r"]["back"], sw[0], sw[1], np.linalg.norm([q["vr" + a].mean() for a in "xyz"])))


def all_gaits(only=None):
    G = {}
    for n, (c, o) in SRC.items():
        if only and n not in only:
            continue
        l = loop(c, **o)
        if l is None:
            print(n, "no strides")
            continue
        l["feet"] = feet(l)
        G[n] = l
    return G


def pose_at(l, ph, lean=0.0, belt=None, arms=1.0):
    """stage pose of a loop on the spot, phase 0..1 (for looking)"""
    q = {k: float(np.interp((ph % 1) * N, np.arange(N + 1), np.r_[v, v[0]])) for k, v in l["q"].items()}
    T = man.eul(q["tp"] + lean, 0, q["tr"])
    hip = np.array([q["hx"], 2 + q["hy"], q["hz"]])
    p = dict(hip=hip, tor=(q["tp"] + lean, 0, q["tr"]), head=(q["kp"], q["ky"], q["kr"]))
    for s, g in (("r", 1), ("l", -1)):
        sh = hip + T @ np.array([g * man.SH[0], 1 + man.SH[1], 0])
        p["h" + s] = sh + T @ (np.array([q["v" + s + a] for a in "xyz"]) * man.ARM)
        p["b" + s] = T @ np.array([q["f" + s + a] for a in "xyz"])
        p["s" + s] = np.array([hip[0] + q["fx" + s], max(q["fy" + s] - l["q"]["fy" + s].min(), 0), hip[2] + q["fz" + s]])
        p["y" + s] = q["yaw" + s]
    return p


if __name__ == "__main__":
    if len(sys.argv) > 1 and sys.argv[1] == "--look":
        import draw
        G = all_gaits(sys.argv[3:] or None)
        table(G)
        rows = []
        for n, l in G.items():
            for az in (90, 12):
                r = []
                for i in range(12):
                    p = pose_at(l, i / 12)
                    im = draw.picture([draw.person(man.solve(p), draw.WOMAN if "woman" in n else None)], az=az, el=5, W=112, H=132, look=(0, 2.7, 0), dist=11, ground=True)
                    draw.label(im, n if i == 0 else f"{i / 12:.2f}")
                    r.append(im)
                rows.append(r)
        draw.sheet(rows, sys.argv[2])
    else:
        G = all_gaits()
        table(G)
        out = {n: dict(clips=l["clips"], strides=l["n"], speed=round(l["speed"], 2), cycle=round(l["cycle"], 3), feet=l["feet"], h={k: fourier(l["q"][k]) for k in CH}) for n, l in G.items()}
        json.dump(out, open(HERE + "/../gaits.json", "w"), separators=(",", ":"))
