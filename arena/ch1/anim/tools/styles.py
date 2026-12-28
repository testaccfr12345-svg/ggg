"""styles.py: gaits.json (what real people did) -> the walks of the game: which people are mixed, how much of every wave is kept, how he carries himself. Writes the part GAITS of PeopleClips.lua (called by pack.py).
Why the waves are cut: a block man has no elbows and no hips under cloth, the full swing of a jaunty walker looks like a cartoon on him. Real, but calm."""
import json
import os
import numpy as np

HERE = os.path.dirname(os.path.abspath(__file__))
G = json.load(open(HERE + "/../gaits.json"))
CH = ["hx", "hy", "hz", "tp", "tr", "kp", "ky", "kr"] + [a + s + q for s in "rl" for a in "vf" for q in "xyz"]
# mix = who, arms = how much of their swing stays, hang = forearms straighter (0 as they are, 1 straight down), body = chest waves, head = head waves
# lean, look = degrees he leans back (+) and looks up (+), low = belt lower than on straight legs, wide = feet beside the middle, toe = toes out, back = the middle of the time a foot stands lies so far behind the belt
# beat = steps a second at 1 stud/s (grows with the root of the speed), most = most steps a second, duty = share of a stride a foot stands, long = so far he goes at most over a standing foot, lift, v = speed it was made for
STYLE = {
    "calm": dict(mix={"calm_c": 1, "easy": 1, "slow": 0.6}, arms=0.95, hang=0.35, body=1.0, head=0.7, lean=-3, look=-3, low=0.10, wide=0.36, toe=6, back=0.08, beat=1.02, most=2.3, duty=0.60, long=1.95, lift=0.17, v=3.0),
    "tired": dict(mix={"tired": 1, "slow": 0.8, "sad": 0.6}, arms=0.75, hang=0.4, body=1.1, head=0.8, lean=-8, look=-15, low=0.14, wide=0.38, toe=8, back=0.06, beat=1.03, most=2.0, duty=0.63, long=1.8, lift=0.10, v=2.3),
    "fast": dict(mix={"fast": 1, "calm_c": 0.8, "rush": 0.5}, arms=0.62, hang=0.0, body=1.0, head=0.6, lean=-6, look=-3, low=0.15, wide=0.34, toe=5, back=0.10, beat=1.05, most=2.7, duty=0.57, long=2.15, lift=0.20, v=5.0),
    "wounded_free": dict(mix={"knee": 1}, arms=0.8, hang=0.3, body=0.75, head=0.6, lean=-8, look=-8, low=0.16, wide=0.40, toe=8, back=0.04, beat=1.25, most=2.2, duty=0.60, long=1.45, lift=0.10, v=2.0, uneven=1),
    "sneaking": dict(mix={"careful": 1, "sneak": 1}, arms=0.35, hang=0.0, body=0.8, head=0.3, lean=-17, look=-1, low=0.42, wide=0.42, toe=5, back=-0.04, beat=1.12, most=2.3, duty=0.66, long=1.75, lift=0.16, v=2.6),
    "old": dict(mix={"old_b": 1, "slow": 0.7}, arms=0.6, hang=0.2, body=0.9, head=0.7, lean=-9, look=-6, low=0.17, wide=0.45, toe=12, back=0.0, beat=1.35, most=2.3, duty=0.66, long=1.35, lift=0.07, v=1.9),
    "run": dict(mix={"run": 1, "run_b": 1, "run_d": 0.8}, arms=0.80, hang=0.0, body=0.9, head=0.8, lean=-15, look=2, low=0.20, wide=0.26, toe=3, back=0.30, beat=0.97, most=3.6, duty=0.36, long=2.25, lift=0.42, v=12.5),
    "run_scared": dict(mix={"run_c": 1, "run_b": 0.6, "rush": 0.5}, arms=0.72, hang=0.0, body=0.9, head=0.8, lean=-21, look=-2, low=0.28, wide=0.28, toe=3, back=0.24, beat=1.04, most=3.9, duty=0.36, long=2.1, lift=0.36, v=12.5),
    "calm_w": dict(mix={"woman": 1, "woman_b": 0.7, "calm_c": 0.4}, arms=0.62, hang=0.3, body=0.7, head=0.7, lean=-2, look=-3, low=0.09, wide=0.24, toe=4, back=0.08, beat=1.10, most=2.5, duty=0.60, long=1.75, lift=0.15, v=2.8),
    "fast_w": dict(mix={"fast": 0.6, "woman": 1, "rush": 0.5}, arms=0.55, hang=0.0, body=0.8, head=0.6, lean=-5, look=-3, low=0.13, wide=0.23, toe=4, back=0.10, beat=1.14, most=3.0, duty=0.56, long=1.95, lift=0.18, v=4.6),
    "run_w": dict(mix={"run": 1, "jog": 0.8, "woman_run": 0.4}, arms=0.70, hang=0.0, body=0.8, head=0.8, lean=-13, look=1, low=0.18, wide=0.20, toe=3, back=0.28, beat=1.02, most=3.9, duty=0.36, long=2.1, lift=0.38, v=12.0),
}
ORDER = list(STYLE)


def ev(h, w):
    k = (len(h) - 1) // 2
    return h[0] + sum(h[2 * i - 1] * np.cos(i * w) + h[2 * i] * np.sin(i * w) for i in range(1, k + 1))


def make():
    out = {}
    for name, s in STYLE.items():
        tot = sum(s["mix"].values())
        H = {c: np.sum([np.array(G[g]["h"][c]) * k for g, k in s["mix"].items()], 0) / tot for c in CH}
        for c in ("hx", "hy", "hz", "tp", "tr", "ky", "kr", "kp"):  # posture comes from the numbers above, only the waves stay
            H[c][0] = 0
        for c in ("tp", "tr"):
            H[c] = H[c] * s["body"]
        for c in ("kp", "ky", "kr"):
            H[c] = H[c] * s["head"]
        for c in CH[8:]:
            H[c][1:] *= s["arms"]
        for side, g in (("r", 1), ("l", -1)):  # arms straighter
            for c, v in ((f"v{side}x", 0.05 * g), (f"v{side}y", -0.96), (f"v{side}z", -0.01), (f"f{side}x", -0.05 * g), (f"f{side}y", 0.99), (f"f{side}z", 0.02)):
                H[c][0] += (v - H[c][0]) * s["hang"]
        F = [G[g]["feet"] for g in s["mix"]]
        W = np.array(list(s["mix"].values())) / tot
        way = np.sum([w * (np.array(f["r"]["way"]) + np.array(f["l"]["way"])) / 2 for f, w in zip(F, W)], 0)
        high = np.sum([w * (np.array(f["r"]["high"]) + np.array(f["l"]["high"])) / 2 for f, w in zip(F, W)], 0)
        high = high / high.max()
        # a sole that comes down stays over the ground until the end
        k = np.linspace(0, 1, 13)
        high = np.maximum(high, 0.16 * np.sin(np.pi * k))
        high[0] = high[-1] = 0
        way = np.maximum.accumulate(np.clip(way, 0, 1))
        o = {k: s[k] for k in ("low", "wide", "back", "beat", "most", "duty", "long", "lift", "v")}
        o.update(lean=np.radians(s["lean"]), look=np.radians(s["look"]), toe=np.radians(s["toe"]))
        if s.get("uneven"):  # a sore left leg: it stands shorter, and the right one comes sooner after it
            o.update(off=0.57, dutyl=s["duty"] - 0.10)
        out[name] = dict(num=o, way=way, high=high, h=H)
    return out


def lua():
    L = ["-- walks and runs: h = the waves of one stride (mean, cos, sin, cos 2x, sin 2x ...; 0 = the right heel lands), channels in the order of WAVES. way, high = how a foot flies", "D.WAVES = { %s }" % ", ".join(f'"{c}"' for c in CH), "D.GAITS = {"]
    f = lambda x, n=4: ("%.*f" % (n, x)).rstrip("0").rstrip(".").replace("-0.", "-.").replace("0.", ".", 1) if abs(x) < 1 and x != 0 else ("%.*f" % (n, x)).rstrip("0").rstrip(".") or "0"
    num = lambda v: "0" if abs(v) < 5e-5 else f(v)
    for n, g in make().items():
        L.append("\t%s = { %s," % (n, ", ".join(f"{k} = {num(float(v))}" for k, v in g["num"].items())))
        L.append("\t\tway = { %s }, high = { %s }," % (", ".join(num(float(x)) for x in g["way"]), ", ".join(num(float(x)) for x in g["high"])))
        L.append("\t\th = {")
        for c in CH:
            L.append("\t\t\t{ %s }, -- %s" % (", ".join(num(float(x)) for x in g["h"][c]), c))
        L.append("\t\t} },")
    L.append("}")
    return "\n".join(L)


if __name__ == "__main__":
    print(lua()[:3000])
