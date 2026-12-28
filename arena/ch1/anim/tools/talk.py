"""talk.py: gestures of real people who talk, cut into small pieces -> talk.json. A piece begins when the hand is already on its way up and ends when it goes down: the game brings the hands there and back from wherever they are.
Numbers of one sample: hands seen from the shoulder in the chest (1 = arm length) and the way of the arm, right then left; head and chest as change from his middle (radians); belt (studs).
talk.py            makes ../talk.json        talk.py --look OUT_%d.png       every piece as a strip"""
import json
import os
import sys
import numpy as np
import man

HERE = os.path.dirname(os.path.abspath(__file__))
FPS = 15
CH = ["vrx", "vry", "vrz", "frx", "fry", "frz", "vlx", "vly", "vlz", "flx", "fly", "flz", "hp", "hy", "hr", "tp", "tr", "bx", "by", "bz"]
# name: clip, from, to, hands (r, l, b), moods it fits, note
PIECES = {
    # one hand
    "offer_r": ("80_48", 2.92, 3.68, "r", "calm angry", "hand comes forward: this here"),
    "aside_r": ("80_48", 4.42, 5.42, "r", "calm angry", "over there"),
    "beat_r": ("80_48", 8.86, 9.80, "r", "calm angry sad", "two small beats"),
    "small_r": ("138_12", 0.45, 1.02, "r", "calm tired cold sad", "hardly lifts it"),
    "give_r": ("138_26", 0.78, 1.62, "r", "calm", "holds it out"),
    "count_r": ("138_16", 0.80, 1.42, "r", "calm cold", "short, precise"),
    "left_out": ("80_48", 11.75, 13.15, "l", "calm", "and then there was"),
    "right_low": ("138_23", 1.90, 2.65, "r", "calm tired", "low, open hand"),
    # both hands
    "open_b": ("18_08", 16.42, 17.12, "b", "calm tired cold sad afraid", "small: what can I say"),
    "wide_b": ("18_08", 10.05, 11.20, "b", "calm", "opens both hands"),
    "wide2_b": ("18_08", 12.25, 13.35, "b", "calm", "opens them again"),
    "plead_b": ("18_10", 9.30, 10.98, "b", "angry afraid", "both hands forward: tell me"),
    "shrug_b": ("18_10", 1.05, 2.30, "b", "calm tired", "I do not know"),
    "press_b": ("18_11", 1.22, 2.85, "b", "angry calm", "presses it on him"),
    "chop_b": ("18_11", 5.32, 5.92, "b", "angry", "short and hard"),
    "chop2_b": ("18_11", 11.25, 11.92, "b", "angry", "short and hard, other side"),
    "lay_b": ("18_11", 9.35, 10.02, "b", "angry calm afraid", "puts it on the table"),
    "throw_b": ("18_11", 13.38, 14.05, "b", "angry", "throws it away"),
    "tell_b": ("19_08", 0.62, 1.95, "b", "calm", "begins to tell"),
    "low_b": ("19_08", 9.75, 11.85, "b", "calm tired sad", "low hands, talks on"),
    "form_b": ("19_08", 13.05, 14.20, "b", "calm", "shapes it"),
    "low2_b": ("19_08", 15.45, 16.75, "b", "calm tired afraid", "low hands"),
    "ask_b": ("19_10", 0.30, 1.15, "b", "angry", "what"),
    "ask2_b": ("19_10", 6.45, 7.50, "b", "angry calm", "why"),
    "hold_b": ("19_10", 8.00, 8.85, "b", "angry calm", "wait"),
    "short_b": ("19_11", 5.05, 5.72, "b", "calm angry afraid", "small, quick"),
    "turn_b": ("19_11", 2.25, 3.25, "b", "calm angry", "turns it over"),
    "mind_b": ("80_48", 7.35, 8.75, "b", "sad tired calm", "looks down into his hands"),
    "both_b": ("80_48", 10.90, 11.75, "b", "calm angry", "both in front"),
    "end_b": ("80_48", 14.70, 16.05, "b", "calm angry", "and that is that"),
}


def piece(name):
    clip, t0, t1, hands, moods, note = PIECES[name]
    o = man.take(clip, max(0, t0 - 0.5), t1 + 0.5, fps=60)
    n = o["n"]
    a = int(round((t0 - max(0, t0 - 0.5)) * 60))
    m = int(round((t1 - t0) * FPS)) + 1
    idx = a + np.arange(m) * (60 // FPS)
    idx = np.clip(idx, 0, n - 1)
    out = np.zeros((m, len(CH)))
    sm = lambda x: man.smooth(x, 7)
    for i, k in enumerate(("vr", "fr", "vl", "fl")):
        out[:, i * 3 : i * 3 + 3] = sm(o[k])[idx]
    face = man.smooth(o["tor"][:, 1], 61)
    h = sm(o["head"])
    h = np.stack([h[:, 0], h[:, 1] - face, h[:, 2]], 1)
    h -= np.median(h, 0)
    out[:, 12:15] = np.clip(h[idx], -0.45, 0.45)
    c = sm(o["tor"])
    c -= np.median(c, 0)
    out[:, 15] = np.clip(c[idx, 0], -0.14, 0.14)
    out[:, 16] = np.clip(c[idx, 2], -0.12, 0.12)
    b = o["hip"] - man.smooth(o["hip"], 121)
    out[:, 17:20] = np.clip(b[idx], -0.08, 0.08)
    # the hand that does nothing is not in the piece
    up = [np.max(1 + out[:, 1]), np.max(1 + out[:, 7])]
    # the moment that belongs to the loud word: when the leading hand is farthest from hanging
    k = 0 if hands == "r" or (hands == "b" and up[0] >= up[1]) else 1
    v = out[:, k * 6 : k * 6 + 3] - np.array([0.04, -0.96, 0])
    d = np.linalg.norm(v, axis=1)
    peak = int(np.argmax(d >= 0.96 * d.max()))
    return dict(clip=clip, hands=hands, moods=moods.split(), note=note, fps=FPS, n=m, peak=round(peak / FPS, 3), len=round((m - 1) / FPS, 3), size=round(float(d.max()), 2), d=np.round(out, 3).tolist())


def look(out):
    import draw
    rows = []
    for n in PIECES:
        p = piece(n)
        D = np.array(p["d"])
        r = []
        for i in np.linspace(0, p["n"] - 1, 10).round().astype(int):
            s = D[i]
            T = man.eul(s[15], 0, s[16])
            hip = np.array([s[17], 1.95 + s[18], s[19]])
            q = dict(hip=hip, tor=(s[15], 0, s[16]), head=(s[12] - 0.03, s[13], s[14]), sr=np.array([0.5, 0, 0.1]), sl=np.array([-0.5, 0, -0.1]), yr=-0.1, yl=0.1)
            for k, g, j in (("r", 1, 0), ("l", -1, 6)):
                sh = hip + T @ np.array([g * 1.5, 1.55, 0])
                if p["hands"] in (k, "b"):
                    q["h" + k], q["b" + k] = sh + T @ (s[j : j + 3] * 1.66), T @ s[j + 3 : j + 6]
                else:
                    q["h" + k], q["b" + k] = sh + T @ np.array([g * 0.08, -1.6, -0.02]), np.array([0, 1.0, 0])
            im = draw.picture([draw.person(man.solve(q))], az=14, el=5, W=104, H=112, look=(0, 2.95, 0), dist=9.8, fov=30, ground=False)
            r.append(draw.label(im, f"{n} {p['len']:.1f}s" if i == 0 else f"{i / FPS:.2f}{'*' if abs(i / FPS - p['peak']) < 0.04 else ''}"))
        rows.append(r)
    for a in range(0, len(rows), 11):
        draw.sheet(rows[a : a + 11], out % (a // 11))


if __name__ == "__main__":
    if "--look" in sys.argv:
        look(sys.argv[sys.argv.index("--look") + 1])
    else:
        P = {n: piece(n) for n in PIECES}
        json.dump(P, open(HERE + "/../talk.json", "w"), separators=(",", ":"))
        for n, p in P.items():
            print(f"{n:10s} {p['clip']} {p['len']:.2f}s peak {p['peak']:.2f} size {p['size']} {p['hands']} {' '.join(p['moods'])}")
