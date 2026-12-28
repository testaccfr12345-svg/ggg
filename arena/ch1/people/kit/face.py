"""face.py: serious painted faces. One sheet per person: 1024 x 1024, 2 columns x 5 rows, a cell = 512 x 204.
left column = eyes half: open narrow shut worry hard, right column = mouth half: rest a o e hard.
Only shadow, hair, eyes and lips are painted, the skin shows through (alpha), so the plate takes the colour of the head.
All places in studs on the round head: x = way along the skin from the middle, + = HIS right (left in the picture), y up, 0 = middle of the head."""
import sys
import numpy as np
from PIL import Image, ImageDraw, ImageFilter

EYES = ("open", "narrow", "shut", "worry", "hard")
MOUTHS = ("rest", "a", "o", "e", "hard")
CW, CH, GAP = 512, 204, 2  # a cell, and the pixels round the plate that nobody sees
PW = 2 * 0.601 * np.radians(55)  # width of a plate along the skin (1.154): it ends on a corner of the head
K = (CW - 2 * GAP) / PW  # pixels per stud
PH = (CH - 2 * GAP) / K
SEAM = -0.035  # upper and lower plate meet here (side of the nose, nothing else)
TOP, BOTTOM = SEAM + PH, SEAM - PH
SS = 2
DARK = (30, 17, 14)
WARM = (96, 44, 36)
LIGHT = (255, 232, 208)

BASE = dict(seed=1, ex=0.155, ey=0.112, ew=0.134, h=0.034, brow=(0.190, 0.210, 0.192), bt=0.034, bcol=(28, 21, 19), bags=0.32, lines=0.34, frown=0.28, stub=0.6, scol=(24, 19, 19),
            mouth=0.200, mdrop=0.006, age=0.4, shadow=0.48, iris=(46, 31, 21), spark=0.15, lip=0.35, lipcol=(120, 62, 54), lash=0.0, stache=0.0, beard=0.0, nose=1.0, freckles=0.0, woman=False)
WOMAN = dict(ew=0.138, h=0.040, brow=(0.196, 0.218, 0.196), bt=0.022, stub=0.0, mouth=0.178, mdrop=0.004, shadow=0.34, lip=0.85, lipcol=(134, 70, 64), lash=0.75, nose=0.86, spark=0.45, woman=True, lines=0.2, age=0.25)
ST_EYE = {"open": {}, "narrow": dict(h=0.58, bdown=0.016, frown=0.35), "shut": dict(shut=1), "worry": dict(h=1.04, binner=0.024, frown=0.30, bup=0.006), "hard": dict(h=0.72, bdown=0.024, frown=0.75, binner=-0.010)}


def bez(P, n=48):
    P = np.array(P, float)
    t = np.linspace(0, 1, n)[:, None]
    if len(P) == 2:
        return P[0] * (1 - t) + P[1] * t
    if len(P) == 3:
        return P[0] * (1 - t) ** 2 + 2 * P[1] * t * (1 - t) + P[2] * t * t
    return P[0] * (1 - t) ** 3 + 3 * P[1] * t * (1 - t) ** 2 + 3 * P[2] * t * t * (1 - t) + P[3] * t ** 3


class Pic:
    """one half of the face. y0 = height of the upper edge of the plate"""

    def __init__(s, ytop, seed):
        s.w, s.h, s.k = CW * SS, CH * SS, K * SS
        s.y0 = ytop
        s.c = np.zeros((s.h, s.w, 3), np.float32)
        s.a = np.zeros((s.h, s.w), np.float32)
        s.r = np.random.default_rng(seed)
        y, x = np.mgrid[0 : s.h, 0 : s.w].astype(np.float32)
        s.X = (s.w / 2 - x - 0.5) / s.k
        s.Y = ytop - (y + 0.5 - GAP * SS) / s.k

    def px(s, x, y):
        return s.w / 2 - x * s.k, (s.y0 - y) * s.k + GAP * SS

    def over(s, m, rgb, al):
        r = np.flatnonzero(m.max(1) > 0.002)
        c = np.flatnonzero(m.max(0) > 0.002)
        if not len(r) or not len(c):
            return
        w = np.s_[r[0] : r[-1] + 1, c[0] : c[-1] + 1]
        m = np.clip(m[w] * al, 0, 1)
        A = s.a[w]
        na = m + A * (1 - m)
        q = np.maximum(na, 1e-6)[..., None]
        s.c[w] = (np.array(rgb, np.float32) * m[..., None] + s.c[w] * (A * (1 - m))[..., None]) / q
        s.a[w] = na

    def mask(s, f, blur=0):
        im = Image.new("L", (s.w, s.h))
        f(ImageDraw.Draw(im))
        if blur:
            im = im.filter(ImageFilter.GaussianBlur(blur * s.k))
        return np.asarray(im, np.float32) / 255

    def poly(s, P, rgb, al=1, blur=0, clip=None):
        m = s.mask(lambda d: d.polygon([s.px(*p) for p in P], fill=255), blur)
        s.over(m if clip is None else m * clip, rgb, al)

    def stroke(s, P, w0, w1, rgb, al=1, blur=0, mid=None, clip=None):
        P = bez(P)
        n = len(P)
        t = np.linspace(0, 1, n)
        w = w0 + (w1 - w0) * t if mid is None else np.interp(t, [0, 0.5, 1], [w0, mid, w1])

        def f(d):
            for i in range(n - 1):
                X, Y = s.px(*((P[i] + P[i + 1]) / 2))
                r = max(0.6, w[i] * s.k / 2)
                d.ellipse((X - r, Y - r, X + r, Y + r), fill=255)
                d.line([s.px(*P[i]), s.px(*P[i + 1])], fill=255, width=max(1, int(w[i] * s.k)))
        m = s.mask(f, blur)
        s.over(m if clip is None else m * clip, rgb, al)

    def blob(s, x, y, rx, ry, rgb, al, blur=0.02):
        s.over(np.exp(-np.clip(((s.X - x) / (rx + blur * 0.6)) ** 2 + ((s.Y - y) / (ry + blur * 0.6)) ** 2, 0, 30) ** 1.15), rgb, al)

    def noise(s, cell, seed):
        g = np.random.default_rng(seed)
        n = g.random((int(s.h / cell) + 2, int(s.w / cell) + 2)).astype(np.float32)
        return np.asarray(Image.fromarray(n).resize((s.w, s.h), Image.BICUBIC), np.float32)

    def done(s, fade_top):
        """soft to the outer edges, not at the seam between the two plates"""
        q = np.clip((PW / 2 - np.abs(s.X)) / 0.13, 0, 1)
        e = q * q * (3 - 2 * q)
        v = np.clip(((TOP - s.Y) if fade_top else (s.Y - BOTTOM)) / 0.07, 0, 1)
        e = e * v * v * (3 - 2 * v)
        a = s.a * e
        c = np.where(s.a[..., None] > 0.004, s.c, np.array(WARM, np.float32))
        pm = np.concatenate([c * a[..., None], a[..., None]], 2).reshape(CH, SS, CW, SS, 4).mean((1, 3))
        a = pm[..., 3:]
        c = np.where(a > 0.002, pm[..., :3] / np.maximum(a, 1e-4), np.array(WARM, np.float32))
        return np.concatenate([c, a * 255], 2).clip(0, 255).astype(np.uint8)


def common(p, m):
    """what runs over both halves: the same function paints it on both, so nobody sees the seam"""
    L, sh, nk = m["lines"], m["shadow"], m["nose"]
    skin = p.noise(26 * SS, m["seed"] + 5) - 0.5 + 0.5 * (p.noise(9 * SS, m["seed"] + 6) - 0.5)
    y = np.clip(skin, 0, 1)
    p.over(y, WARM, 0.13)
    p.over(np.clip(-skin, 0, 1), LIGHT, 0.09)
    pores = np.clip(p.noise(1.6 * SS, m["seed"] + 7 + int(p.y0 * 100)) - 0.62, 0, 1) * 2
    p.over(pores * np.exp(-((p.X / 0.30) ** 2)), DARK, 0.055)
    for s in (-1, 1):
        # side of the nose, cheek bone, side of the head
        p.over(np.exp(-(((p.X - s * (0.050 * nk + 0.010 * np.clip(-p.Y, 0, 0.1) * 6)) / 0.017) ** 2)) * np.exp(-(((p.Y - 0.005) / 0.085) ** 4)), DARK, 0.20)
        p.blob(s * 0.47, 0.0, 0.10, 0.50, DARK, 0.17, 0.05)
        p.blob(s * 0.225, -0.005, 0.085, 0.030, LIGHT, 0.13, 0.03)
        d = np.abs(p.X - s * (0.345 + 0.32 * p.Y - 0.10 * np.clip(-p.Y, 0, 1)))
        p.over(np.exp(-((d / 0.060) ** 2)) * np.clip((0.02 - p.Y) / 0.10, 0, 1) * np.clip((p.Y + 0.36) / 0.16, 0, 1), DARK, 0.05 + 0.15 * L)
    p.over(np.exp(-((p.X / 0.013) ** 2)) * np.exp(-(((p.Y - 0.015) / 0.085) ** 2)), LIGHT, 0.17)
    p.blob(0, -0.052, 0.022, 0.016, LIGHT, 0.20, 0.012)
    p.over(np.exp(-((p.X / 0.10) ** 2)) * np.exp(-(((p.Y + 0.045) / 0.045) ** 2)), (150, 62, 48), 0.10)
    if m["freckles"]:
        g = np.random.default_rng(m["seed"] + 9)
        P = [(g.normal(0, 0.15), g.normal(-0.02, 0.05), g.uniform(0.003, 0.006)) for _ in range(90)]
        mk = p.mask(lambda d: [d.ellipse((*p.px(a + r, b + r), *p.px(a - r, b - r)), fill=200) for a, b, r in P], 0.001)
        p.over(mk, (112, 62, 40), 0.5 * m["freckles"])


def eyes(m, state):
    q = ST_EYE[state]
    p = Pic(TOP, m["seed"])
    h = m["h"] * q.get("h", 1)
    fr = max(0, m["frown"] + q.get("frown", 0) * 0.8)
    sh, X, Y = m["shadow"], m["ex"], m["ey"]
    dn = q.get("bdown", 0)
    for s in (-1, 1):
        p.blob(s * X, Y + 0.046 - dn * 0.6, 0.110, 0.042, DARK, sh * 1.0, 0.026)
        p.blob(s * (X - 0.078), Y + 0.028, 0.030, 0.050, DARK, sh * 0.85, 0.020)
        b = m["bags"]
        p.stroke([(s * (X - 0.062), Y - 0.046), (s * X, Y - 0.090), (s * (X + 0.075), Y - 0.048)], 0.011, 0.007, DARK, 0.62 * b, 0.0085)
        p.blob(s * X, Y - 0.052, 0.064, 0.018, (84, 40, 42), 0.62 * b, 0.012)
        p.blob(s * (X + 0.005), Y - 0.078, 0.05, 0.010, LIGHT, 0.14 * b, 0.010)
    common(p, m)
    # forehead: a soft light and its wrinkles
    p.blob(0, 0.33, 0.24, 0.05, LIGHT, 0.10, 0.05)
    up = 1 + (2.2 if state == "worry" else 0)
    for i, yy in enumerate((0.300, 0.342, 0.384)):
        w = 0.21 - 0.02 * i
        j = p.r.uniform(-0.006, 0.006, 4)
        p.stroke([(-w, yy - 0.012 + j[0]), (-0.07, yy + 0.010 + j[1]), (0.07, yy + 0.006 + j[2]), (w, yy - 0.012 + j[3])], 0.003, 0.003, DARK, min(0.55, 0.30 * m["age"] * up), 0.0045, mid=0.007)
        p.stroke([(-w, yy - 0.022 + j[0]), (-0.07, yy + 0.000 + j[1]), (0.07, yy - 0.004 + j[2]), (w, yy - 0.022 + j[3])], 0.004, 0.004, LIGHT, 0.13 * m["age"] * up, 0.005, mid=0.007)
    for s in (-1, 1):  # between the brows, corners of the eyes
        k = 1.0 if s > 0 else 0.72
        p.stroke([(s * 0.032, 0.146), (s * 0.021, 0.190), (s * 0.028, 0.246 - 0.02 * (1 - k))], 0.005, 0.003, DARK, 0.72 * fr * k, 0.0042, mid=0.010)
        for i in range(3):
            p.stroke([(s * (X + 0.088), Y + 0.004 - 0.016 * i), (s * (X + 0.126), Y + 0.014 - 0.030 * i)], 0.004, 0.002, DARK, 0.42 * m["age"] * (1.4 if state in ("narrow", "hard") else 1), 0.003)
        if state == "hard":
            p.stroke([(s * 0.050, 0.075), (s * 0.075, 0.050), (s * 0.085, 0.030)], 0.006, 0.003, DARK, 0.35, 0.005)
    ew = m["ew"]
    lash = m["lash"]
    for s in (-1, 1):
        I, O = (s * (X - ew / 2), Y - 0.006), (s * (X + ew / 2), Y - 0.004 + 0.004 * lash)
        if q.get("shut"):
            p.blob(s * X, Y + 0.010, ew * 0.46, 0.026, DARK, 0.26, 0.012)
            p.blob(s * X, Y + 0.004, ew * 0.30, 0.012, LIGHT, 0.12, 0.010)
            p.stroke([I, (s * X, Y - 0.030), O], 0.005, 0.007, (30, 17, 15), 0.90, 0.0018, mid=0.0085)
            p.stroke([(I[0], Y + 0.030), (s * X, Y + 0.040), (O[0], Y + 0.024)], 0.005, 0.005, DARK, 0.42, 0.004)
            if lash:
                p.stroke([(s * (X - 0.02), Y - 0.024), (s * (X + 0.04), Y - 0.028), (O[0] + s * 0.010, O[1] - 0.008)], 0.004, 0.006, (22, 14, 13), 0.8 * lash, 0.002)
            continue
        up_ = bez([I, (s * (X - 0.030), Y + h * 1.12), (s * (X + 0.045), Y + h * 1.02), O])
        lo = bez([O, (s * (X + 0.02), Y - h * 0.72), (s * (X - 0.035), Y - h * 0.55), I])
        E = np.concatenate([up_, lo])
        c = p.mask(lambda d: d.polygon([p.px(*a) for a in E], fill=255), 0.0012)
        p.over(c, (172, 158, 144), 0.97)
        r = np.hypot(p.X - s * X, p.Y - Y)
        p.over(c * np.clip((r - ew * 0.25) / (ew * 0.25), 0, 1), (112, 66, 56), 0.45)  # red and dark to the corners
        gx, gy, ri = s * (X - 0.004), Y + 0.006, 0.0350
        R = np.hypot(p.X - gx, p.Y - gy)
        soft = lambda e, w=0.002: np.clip((e - R) / w + 0.5, 0, 1)
        iris = soft(ri)
        ic = np.array(m["iris"], np.float32)
        an = np.arctan2(p.Y - gy, p.X - gx)
        ray = 0.5 + 0.5 * np.sin(an * 23 + 2 * np.sin(an * 7))
        p.over(iris * c, ic * 0.8, 1)
        p.over(iris * c * (0.35 + 0.65 * ray) * np.clip((R - 0.012) / 0.012, 0, 1) * np.clip((gy + 0.012 - p.Y) / 0.03, 0, 1), np.clip(ic * 1.9 + 12, 0, 255), 0.60)
        p.over(np.exp(-(((R - ri + 0.002) / 0.0055) ** 2)) * c, (13, 9, 8), 0.75)
        p.over(soft(0.0165) * c, (7, 5, 5), 1)
        if m["spark"]:
            sp = np.exp(-(((p.X - gx - 0.011) / 0.0052) ** 2) - (((p.Y - gy - 0.014) / 0.0052) ** 2))
            p.over(sp * c, (236, 230, 220), m["spark"])
        p.stroke([(I[0], Y + h * 0.55), (s * (X - 0.030), Y + h * 1.02), (s * (X + 0.045), Y + h * 0.95), (O[0], Y + h * 0.2)], 0.034, 0.026, (18, 11, 10), 0.72, 0.010, clip=c)
        p.stroke([I, (s * (X - 0.030), Y + h * 1.12), (s * (X + 0.045), Y + h * 1.02), (O[0] + s * 0.008, O[1] - 0.004)], 0.004, 0.007 + 0.003 * lash, (26, 16, 14), 0.92, 0.0022, mid=0.0100 + 0.002 * lash)
        if lash:
            for i in range(9):
                t = 0.45 + 0.055 * i
                a = up_[int(t * 47)]
                l = 0.010 + 0.010 * (t - 0.4)
                p.stroke([a, a + np.array([s * l * 0.8, l * 0.75])], 0.0030, 0.0012, (22, 14, 13), 0.55 * lash, 0.0012)
        p.stroke([O, (s * (X + 0.02), Y - h * 0.72), (s * (X - 0.035), Y - h * 0.55), I], 0.003, 0.003, (70, 38, 34), 0.60, 0.0026)
        p.stroke([(s * (X + 0.045), Y - h * 0.66), (s * (X - 0.02), Y - h * 0.86), (s * (X - 0.05), Y - h * 0.55)], 0.004, 0.003, (226, 176, 156), 0.22, 0.003)
        p.stroke([(I[0] + s * 0.006, Y + h * 0.70 + 0.012), (s * (X - 0.02), Y + h + 0.034), (s * (X + 0.05), Y + h * 0.95 + 0.028), (O[0] + s * 0.006, Y + 0.018)], 0.005, 0.005, DARK, 0.62, 0.0032, mid=0.007)
        p.blob(s * (I[0] * s + 0.004), I[1], 0.005, 0.004, (140, 74, 66), 0.7, 0.003)
    # brows out of single hairs
    bi, bm, bo = m["brow"]
    bi += q.get("binner", 0) - dn * 1.2 + q.get("bup", 0)
    bm += q.get("bup", 0) - dn
    bo += q.get("bup", 0) - dn * 0.6
    th = m["bt"]
    for s in (-1, 1):
        C = bez([(s * 0.055, bi), (s * (X + 0.01), bm + 0.012 + (0.006 if m["woman"] else 0)), (s * (X + 0.105), bo - 0.022)], 60)
        t = np.linspace(0, 1, 60)
        w = th * np.interp(t, [0, 0.12, 0.55, 1], [0.55, 1, 0.80, 0.14])
        up_ = C + np.stack([np.zeros(60), w / 2], 1)
        lo = C - np.stack([np.zeros(60), w / 2], 1)
        p.poly(np.concatenate([up_, lo[::-1]]), m["bcol"], 0.72, 0.0050)
        hs = []
        for i in range(300 if not m["woman"] else 190):
            j = int(p.r.integers(0, 60))
            a = C[j] + np.array([0, p.r.uniform(-0.58, 0.55) * w[j]])
            l = p.r.uniform(0.012, 0.026) * (0.75 if m["woman"] else 1)
            an = np.interp(t[j], [0, 0.3, 1], [1.15, 0.5, -0.15]) + p.r.uniform(-0.25, 0.25)
            hs.append((a, (a[0] + s * l * np.cos(an), a[1] + l * np.sin(an))))
        p.over(p.mask(lambda d: [d.line([p.px(*a), p.px(*b)], fill=int(p.r.uniform(130, 250)), width=2) for a, b in hs], 0.0008), m["bcol"], 0.85)
        p.stroke([(s * (X - 0.02), bm - th * 0.5 - 0.012), (s * (X + 0.09), bo - 0.036)], 0.008, 0.004, LIGHT, 0.10, 0.006)
    scar(p, m)
    return p.done(True)


def scar(p, m):
    if m.get("scar"):
        a, b, c, d = m["scar"]
        p.stroke([(a, b), ((a + c) / 2 + 0.012, (b + d) / 2), (c, d)], 0.006, 0.004, (222, 184, 164), 0.40, 0.0026, mid=0.010)
        p.stroke([(a + 0.007, b), ((a + c) / 2 + 0.020, (b + d) / 2), (c + 0.006, d)], 0.003, 0.002, DARK, 0.55, 0.002)


MY = -0.232  # height of the line between the lips


def mouth(m, state):
    p = Pic(SEAM, m["seed"])
    L, nk = m["lines"], m["nose"]
    o, wk = {"rest": (0, 1), "a": (0.035, 0.92), "o": (0.029, 0.62), "e": (0.019, 1.08), "hard": (0, 0.94)}[state]
    mw = m["mouth"] * wk
    # nose from below
    p.blob(0, -0.092, 0.066 * nk, 0.011, DARK, 0.46, 0.012)
    for s in (-1, 1):
        p.blob(s * 0.034 * nk, -0.083, 0.013, 0.006, (22, 13, 11), 0.62, 0.005)
        p.stroke([(s * 0.056 * nk, -0.048), (s * 0.075 * nk, -0.068), (s * 0.060 * nk, -0.090)], 0.006, 0.004, DARK, 0.42, 0.005)
        k = 1 + 0.5 * (state in ("e", "hard"))
        p.stroke([(s * 0.074, -0.076), (s * (0.118 + 0.05 * (mw - 0.2)), -0.120), (s * (0.140 + 0.10 * (mw - 0.2)), -0.215)], 0.013, 0.008, DARK, min(0.6, (0.13 + 0.34 * L) * k), 0.011)
        p.stroke([(s * 0.090, -0.080), (s * 0.140, -0.120), (s * 0.165, -0.205)], 0.014, 0.008, LIGHT, 0.08 + 0.10 * L, 0.012)
    common(p, m)
    p.over(np.exp(-((np.abs(p.X) - 0.012) / 0.006) ** 2) * np.clip((-0.105 - p.Y) / 0.02, 0, 1) * np.clip((p.Y + 0.205) / 0.03, 0, 1), DARK, 0.05)  # groove under the nose
    p.blob(0, -0.56, 0.40, 0.10, DARK, 0.34, 0.06)
    p.blob(0, -0.375 - o * 0.6, 0.085, 0.045, LIGHT, 0.10, 0.03)  # chin
    # stubble
    x, y, ax = p.X, p.Y, np.abs(p.X)
    st = m["stub"]
    if st > 0.01:
        top = np.where(ax < 0.17, -0.118 + 0.10 * ax, -0.101 - 0.30 * (ax - 0.17) + 0.85 * np.clip(ax - 0.33, 0, 1))
        B = np.clip((top + 0.02 - y) / 0.13, 0, 1) ** 1.3
        lip = np.exp(-(((ax) / (max(mw, 0.17) * 0.55)) ** 4 + ((y - MY + 0.012 + o * 0.5) / (0.036 + o * 0.6)) ** 4))
        B *= 1 - 0.95 * np.clip(lip, 0, 1)
        B *= 0.80 + 0.20 * np.exp(-((ax / 0.10) ** 2))
        B *= 1 - 0.55 * np.exp(-(((ax - 0.075) / 0.03) ** 2) - (((y + 0.30) / 0.03) ** 2))  # thin beside the chin
        n = p.noise(4 * SS, m["seed"] + 3)
        p.over(np.clip(B, 0, 1) * (0.72 + 0.55 * n), m["scol"], min(0.80, 0.34 * st + 0.35 * m["beard"]))
        g = np.random.default_rng(m["seed"] + 4)
        k = int((9000 + 5000 * m["beard"]) * st)
        P = np.stack([g.uniform(-0.62, 0.62, k * 2), g.uniform(BOTTOM - 0.02, SEAM, k * 2)], 1)
        iy = ((p.y0 - P[:, 1]) * p.k + GAP * SS).astype(int).clip(0, p.h - 1)
        ix = (p.w / 2 - P[:, 0] * p.k).astype(int).clip(0, p.w - 1)
        P = P[g.random(len(P)) < B[iy, ix]]
        ln = g.uniform(0.006, 0.013, len(P)) * (1 + 1.6 * m["beard"])
        an = g.uniform(-0.35, 0.35, len(P))
        br = g.uniform(90, 230, len(P))
        def hairs(d):
            for (a, b), l, q, f in zip(P, ln, an, br):
                d.line([p.px(a, b), p.px(a + l * q + 0.2 * l * np.sign(a), b - l)], fill=int(f), width=1 if m["beard"] < 0.4 else 2)
        p.over(p.mask(hairs, 0.0008), m["scol"], 0.62 * min(1, st + 0.25))
        if m["beard"] > 0.3:
            Q = P[:: 5]
            p.over(p.mask(lambda d: [d.line([p.px(a, b), p.px(a + 0.25 * l * np.sign(a), b - l)], fill=170, width=1) for (a, b), l in zip(Q, ln[::5])], 0.0006), tuple(np.clip(np.array(m["scol"]) * 2 + 26, 0, 255)), 0.45)
    if m["stache"]:
        g = np.random.default_rng(m["seed"] + 8)
        def hair(d):
            for i in range(900):
                a = g.uniform(-0.125, 0.125)
                t = -0.135 - 0.10 * abs(a) - g.uniform(0, 0.045)
                d.line([p.px(a, t), p.px(a + 0.10 * a + g.uniform(-0.004, 0.004), t - 0.026)], fill=int(g.uniform(120, 255)), width=2)
        up = 0.004 if o else 0
        p.poly([(-0.135, -0.165), (-0.06, -0.138), (0, -0.146), (0.06, -0.138), (0.135, -0.165), (0.128, -0.200 + up), (0, -0.196 + up), (-0.128, -0.200 + up)], m["bcol"], 0.70 * m["stache"], 0.006)
        p.over(p.mask(hair, 0.0006), m["bcol"], 0.85 * m["stache"])
    # lips and the gap between them
    lp, lc = m["lip"], m["lipcol"]
    dr = m["mdrop"] + (0.007 if state == "hard" else 0)
    full = 0.022 + 0.012 * lp
    cy = MY - dr - o * 0.45
    if state == "hard":
        full *= 0.72
    upper = np.concatenate([bez([(-mw / 2, cy), (-mw * 0.30, MY + full * 0.72), (-mw * 0.07, MY + full + 0.004)], 14), bez([(-mw * 0.07, MY + full + 0.004), (0, MY + full - 0.003), (mw * 0.07, MY + full + 0.004)], 8), bez([(mw * 0.07, MY + full + 0.004), (mw * 0.30, MY + full * 0.72), (mw / 2, cy)], 14), bez([(mw / 2, cy), (0, MY + 0.004), (-mw / 2, cy)], 14)])
    p.poly(upper, lc, 0.30 + 0.36 * lp, 0.0042)
    p.poly(upper, DARK, 0.16, 0.004)
    low = np.concatenate([bez([(-mw * 0.46, cy), (0, MY - o * 1.55 + 0.002), (mw * 0.46, cy)], 20), bez([(mw * 0.46, cy), (mw * 0.20, MY - o * 1.3 - full * 1.25), (-mw * 0.20, MY - o * 1.3 - full * 1.25), (-mw * 0.46, cy)], 24)])
    p.poly(low, lc, 0.24 + 0.36 * lp, 0.0050)
    p.blob(0, MY - o * 1.22 - full * 0.62, mw * 0.20, 0.006, LIGHT, 0.13 + 0.10 * lp, 0.006)
    if o:
        yb = MY - o * (1.36 if state != "e" else 1.25)
        top_ = MY + (0.012 if state != "o" else 0.016)
        kx = {"a": 0.40, "o": 0.46, "e": 0.42}[state]
        w = mw * 0.90
        gap = np.concatenate([bez([(-w / 2, cy), (-w * kx * 0.8, top_), (w * kx * 0.8, top_), (w / 2, cy)]), bez([(w / 2, cy), (w * kx, yb), (-w * kx, yb), (-w / 2, cy)])])
        c = p.mask(lambda d: d.polygon([p.px(*a) for a in gap], fill=255), 0.0018)
        p.over(c, (26, 11, 11), 0.96)
        if state in ("a", "e"):  # only a hint of the upper teeth, no white row
            p.stroke([(-w * 0.30, MY + 0.001), (0, MY + 0.003), (w * 0.30, MY + 0.001)], 0.008, 0.008, (158, 146, 130), 0.55 if state == "a" else 0.65, 0.0024, mid=0.013, clip=c)
        if state != "e":
            p.blob(0, yb + 0.010, w * 0.22, 0.007, (108, 50, 46), 0.45, 0.006)
        p.stroke([(-w / 2, cy), (-w * 0.3, top_ + 0.001), (w * 0.3, top_ + 0.001), (w / 2, cy)], 0.003, 0.003, (36, 19, 17), 0.65, 0.0018, mid=0.004)
    else:
        t = 0.0075 if state == "rest" else 0.0085
        j = 0.002
        p.stroke([(-mw / 2, MY - dr), (-mw * 0.18, MY + 0.005), (mw * 0.16, MY + j), (mw / 2, MY - dr - j)], 0.005, 0.005, (42, 21, 19), 0.92, 0.0018, mid=t + 0.002)
    yl = MY - 0.058 - o * 1.2
    p.blob(0, yl, mw * 0.30, 0.011, DARK, 0.36, 0.012)
    for s in (-1, 1):
        p.blob(s * (mw / 2 + 0.006), cy - 0.003, 0.012, 0.012, DARK, 0.40, 0.007)
        if state == "hard":
            p.stroke([(s * (mw / 2 + 0.004), MY + 0.010), (s * (mw / 2 + 0.018), MY - 0.030)], 0.007, 0.004, DARK, 0.45, 0.004)
            p.blob(s * 0.055, MY - 0.085, 0.03, 0.012, DARK, 0.20, 0.012)
            p.blob(s * 0.33, -0.22, 0.03, 0.06, DARK, 0.20, 0.02)  # jaw
        if m["age"] > 0.6:
            p.stroke([(s * (mw / 2 + 0.010), MY - 0.014), (s * (mw / 2 + 0.030), MY - 0.070), (s * (mw / 2 + 0.026), MY - 0.115)], 0.007, 0.004, DARK, 0.30 * m["age"], 0.006)
    scar(p, m)
    return p.done(False)


def params(d):
    """person.json 'face' -> all numbers"""
    m = dict(BASE)
    if d.get("woman"):
        m.update(WOMAN)
    m.update(d.get("face", {}))
    return m


def sheet(d):
    m = params(d)
    S = np.zeros((1024, 1024, 4), np.uint8)
    S[..., :3] = WARM
    for i, s in enumerate(EYES):
        S[i * CH : (i + 1) * CH, :CW] = eyes(m, s)
    for i, s in enumerate(MOUTHS):
        S[i * CH : (i + 1) * CH, CW:] = mouth(m, s)
    return Image.fromarray(S, "RGBA")


# ---------------------------------------------------------------- the plates
def plates(off=0.006):
    """[(name, P[n, m, 3], U, V)] head space, outside = away from the head. the corners stand exactly over the corners of the
    real head (one every 10 degrees, bends at y .301 .416 .513), so the plate can lie very near without the head looking through"""
    from heads import MER
    out = []
    ang = np.radians(np.arange(-55, 56, 10.0))
    for col, (names, y0, kind) in enumerate(((EYES, SEAM, "Eyes_"), (MOUTHS, BOTTOM, "Mouth_"))):
        for row, n in enumerate(names):
            a = ang
            y = np.array([SEAM, 0.12, 0.301, TOP] if y0 == SEAM else [BOTTOM, -0.416, -0.301, -0.17, SEAM])
            nx, ny = len(a) - 1, len(y) - 1
            r = np.interp(y, MER[:, 1], MER[:, 0])
            yy = y
            e = 0.02
            dr = (np.interp(y + e, MER[:, 1], MER[:, 0]) - np.interp(y - e, MER[:, 1], MER[:, 0])) / (2 * e)
            nr, ny_ = 1 / np.hypot(1, dr), -dr / np.hypot(1, dr)
            o = np.full((nx + 1, ny + 1), off)  # the outer edges go down to the skin: no step to see
            o[0] = o[-1] = 0.0012
            o[:, 0 if y0 == BOTTOM else -1] = 0.0012
            R, Yp = r[None] + nr[None] * o, yy[None] + ny_[None] * o
            P = np.stack([-np.sin(a)[:, None] * R, Yp, -np.cos(a)[:, None] * R], 2)
            U = (col * CW + GAP + (a - a[0]) / (a[-1] - a[0]) * (CW - 2 * GAP)) / 1024
            top = row * CH + GAP
            V = 1 - (top + (CH - 2 * GAP) * (1 - (y - y0) / PH)) / 1024
            out.append((kind + n, P, U, V))
    return out


if __name__ == "__main__":  # python face.py out.png person.json [more.json]: faces on their skin, big
    import json
    ims = []
    for f in sys.argv[2:]:
        d = json.load(open(f))
        S = sheet(d)
        bg = Image.new("RGBA", S.size, tuple(d["skin"]) + (255,))
        bg.alpha_composite(S)
        ims.append(bg.convert("RGB"))
    o = Image.new("RGB", (1024 * len(ims), 1024))
    for i, im in enumerate(ims):
        o.paste(im, (1024 * i, 0))
    o.save(sys.argv[1], quality=90)
