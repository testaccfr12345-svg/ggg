"""face.py: serious classic Roblox faces, drawn by us: clean dark shapes with razor sharp edges, no skin painting.
Family = the approved face of the soldier (flat lid, dark eye with a point, one thin frown).
One sheet per person: 1024 x 1024, 2 columns x 5 rows, a cell = 512 x 204.
left column = eyes half: open narrow shut worry hard, right column = mouth half: rest a o e hard. The rest is see-through.
All places in studs on the round head: x = way along the skin from the middle, + = HIS right (left in the picture), y up, 0 = middle of the head."""
import sys
import numpy as np
from PIL import Image, ImageDraw

EYES = ("open", "narrow", "shut", "worry", "hard")
MOUTHS = ("rest", "a", "o", "e", "hard")
CW, CH, GAP = 512, 204, 2  # a cell, and the pixels round the plate that nobody sees
PW = 2 * 0.601 * np.radians(55)  # width of a plate along the skin (1.154): it ends on a corner of the head
K = (CW - 2 * GAP) / PW  # pixels per stud
PH = (CH - 2 * GAP) / K
SEAM = -0.035  # upper and lower plate meet here
TOP, BOTTOM = SEAM + PH, SEAM - PH
SS = 6
INK = (17, 13, 12)
MY = -0.215  # height of the mouth

BASE = dict(
    seed=1, woman=False, ink=INK, zoom=1.20, drop=-0.012,  # size of the whole face on the head, moved up or down
    # eyes. eye = "lid" (dark eye under a flat lid) or "slit" (narrow, with some white)
    eye="lid", ex=0.118, ey=0.168, ew=0.088, eh=0.098, tilt=0.0, lid=0.021, inn=0.080, out=0.092, point=1.0,
    white=(206, 198, 186), iris=(38, 27, 21), glint=0.0, lash=0.0,
    fold=0.0, bag=0, crow=0, socket=0.0,
    # brows: thickness 0 = none (the lid is brow enough). inner end, middle, outer end above the lid
    brow=0.0, bin=0.040, bmid=0.062, bout=0.046, bx0=0.036, bx1=0.225, bcol=INK, frown=0,
    # mouth
    mouth=0.270, bend=0.036, mt=0.021, my=0.0, skew=0.0, lipmark=0.062, lips=None, full=0.030,
    cheek=0.0, wrinkle=0,
    stache=None, scol=(92, 88, 83), beard=None, beardcol=(30, 24, 22), stub=0.0,
    scars=(), mole=None, freckles=0)
WOMAN = dict(woman=True, ew=0.086, eh=0.094, lid=0.017, lash=1.0, brow=0.016, bin=0.050, bmid=0.076, bout=0.052, mouth=0.170, bend=0.014, mt=0.012, lipmark=0.0, lips=(128, 62, 58), full=0.027)
# what a state changes: height of the eye, tilt (+ = inner end down), lid down, brows in / all, frown lines
STATE = {"open": {}, "narrow": dict(h=0.60, down=0.010, tilt=0.03, under=1), "shut": dict(shut=1), "worry": dict(h=1.05, tilt=-0.20, down=-0.004, bin=0.030, ball=0.006),
         "hard": dict(h=0.72, tilt=0.17, down=0.014, bin=-0.020, ball=-0.012, frown=2)}


def curve(P, n=16):
    """smooth line through points"""
    P = np.array(P, float)
    if len(P) < 3:
        t = np.linspace(0, 1, n)[:, None]
        return P[0] * (1 - t) + P[-1] * t
    Q = np.concatenate([[2 * P[0] - P[1]], P, [2 * P[-1] - P[-2]]])
    t = np.linspace(0, 1, n, endpoint=False)[:, None]
    out = []
    for a, b, c, d in zip(Q[:-3], Q[1:-2], Q[2:-1], Q[3:]):
        out.append(0.5 * (2 * b + (c - a) * t + (2 * a - 5 * b + 4 * c - d) * t * t + (3 * b - a - 3 * c + d) * t ** 3))
    return np.concatenate(out + [P[-1:]])


def shape(*parts):
    """closed outline: smooth inside every part, sharp corners between them"""
    return np.concatenate([curve(p) for p in parts])


def brush(P, w):
    """a line whose thickness changes on the way: w = thickness at even steps"""
    P = curve(P, 20)
    t = np.gradient(P, axis=0)
    t /= np.maximum(np.linalg.norm(t, axis=1, keepdims=True), 1e-9)
    n = np.stack([-t[:, 1], t[:, 0]], 1)
    s = np.concatenate([[0], np.cumsum(np.linalg.norm(np.diff(P, axis=0), axis=1))])
    r = np.interp(s / s[-1], np.linspace(0, 1, len(w)), w)[:, None] / 2
    return np.concatenate([P + n * r, (P - n * r)[::-1]])


TAPER = (0.12, 0.80, 1.0, 0.80, 0.12)
OUTW = (1.0, 0.9, 0.62, 0.10)  # thick at the start, a point at the end


class Pen:
    """one half of the face, drawn 6 times bigger"""

    def __init__(s, ytop, zoom=1.0, drop=0.0):
        s.w, s.h, s.k, s.y0, s.zoom, s.drop = CW * SS, CH * SS, K * SS, ytop, zoom, drop
        s.c = np.zeros((s.h, s.w, 3), np.float32)
        s.a = np.zeros((s.h, s.w), np.float32)

    def mask(s, *polys):
        """(window, picture) of some outlines"""
        z = s.zoom
        Q = [np.stack([s.w / 2 - np.asarray(P)[:, 0] * z * s.k, (s.y0 - np.asarray(P)[:, 1] * z - s.drop) * s.k + GAP * SS], 1) for P in polys]
        lo = np.floor(np.min([q.min(0) for q in Q], 0)).astype(int) - 1
        hi = np.ceil(np.max([q.max(0) for q in Q], 0)).astype(int) + 2
        x0, y0, x1, y1 = max(0, lo[0]), max(0, lo[1]), min(s.w, hi[0]), min(s.h, hi[1])
        if x1 <= x0 or y1 <= y0:
            return (0, 0, 0, 0), np.zeros((0, 0), np.uint8)
        im = Image.new("L", (int(x1 - x0), int(y1 - y0)))
        d = ImageDraw.Draw(im)
        for q in Q:
            d.polygon([(float(u) - x0, float(v) - y0) for u, v in q], fill=255)
        return (int(x0), int(y0), int(x1), int(y1)), np.asarray(im)

    @staticmethod
    def crop(m, w):
        """another mask, seen through the window w"""
        (a0, b0, a1, b1), q = m
        x0, y0, x1, y1 = w
        out = np.zeros((y1 - y0, x1 - x0), np.uint8)
        u0, v0, u1, v1 = max(a0, x0), max(b0, y0), min(a1, x1), min(b1, y1)
        if u1 > u0 and v1 > v0:
            out[v0 - y0 : v1 - y0, u0 - x0 : u1 - x0] = q[v0 - b0 : v1 - b0, u0 - a0 : u1 - a0]
        return out

    def fill(s, polys, rgb, al=1.0, clip=None, cut=None):
        if isinstance(polys, np.ndarray):
            polys = [polys]
        w, m = s.mask(*polys)
        if not m.size:
            return w, m
        if clip is not None:
            m = np.where(s.crop(clip, w) > 0, m, 0)
        if cut is not None:
            m = np.where(s.crop(cut, w) > 0, 0, m)
        W = np.s_[w[1] : w[3], w[0] : w[2]]
        q = m.astype(np.float32) / 255 * al
        A = s.a[W]
        na = q + A * (1 - q)
        s.c[W] = (np.array(rgb, np.float32) * q[..., None] + s.c[W] * (A * (1 - q))[..., None]) / np.maximum(na, 1e-6)[..., None]
        s.a[W] = na
        return w, m

    def done(s, ink):
        pm = np.concatenate([s.c * s.a[..., None], s.a[..., None]], 2).reshape(CH, SS, CW, SS, 4).mean((1, 3))
        a = pm[..., 3]
        # see-through pixels carry the colour of the nearest shape: no light rim when the picture gets small far away
        from core import blur
        col = np.zeros((CH, CW, 3), np.float32) + np.array(ink, np.float32)
        for r in (24, 6):
            ba = blur(a, r)
            bc = np.stack([blur(pm[..., i], r) for i in range(3)], 2)
            m = np.clip(ba / 0.02, 0, 1)[..., None]
            col = col * (1 - m) + bc / np.maximum(ba, 1e-4)[..., None] * m
        m = np.clip(a / 0.02, 0, 1)[..., None]
        col = col * (1 - m) + pm[..., :3] / np.maximum(a, 1e-4)[..., None] * m
        return np.concatenate([col, a[..., None] * 255], 2).clip(0, 255).astype(np.uint8)


def lines(p, m):
    """what may run over both halves: long lines of the cheeks, scars, freckles. the same call for both"""
    ink = m["ink"]
    c = m["cheek"]
    if c:
        w = m["mouth"] / 2
        for s in (-1, 1):
            p.fill(brush([(s * 0.098, -0.066), (s * (w * 0.5 + 0.066), -0.112), (s * (w * 0.7 + 0.058), -0.160), (s * (w * 0.8 + 0.046), -0.208)], [0.003, 0.010 * c, 0.013 * c, 0.010 * c, 0.002]), ink, 0.94)
    for q in m["scars"]:  # [[x, y], [x, y], ..., thickness]
        P, t = q[:-1], q[-1]
        p.fill(brush(P, [0.1 * t, 0.9 * t, t, 0.8 * t, 0.1 * t]), ink)
    if m["mole"]:
        x, y, r = m["mole"]
        a = np.linspace(0, 2 * np.pi, 24)
        p.fill(np.stack([x + np.cos(a) * r, y + np.sin(a) * r], 1), ink)
    if m["freckles"]:
        g = np.random.default_rng(m["seed"] + 9)
        a = np.linspace(0, 2 * np.pi, 10)
        P = []
        for i in range(int(m["freckles"])):
            s = 1 if i % 2 else -1
            x, y, r = s * abs(g.normal(0.17, 0.05)), g.normal(-0.005, 0.030), g.uniform(0.0045, 0.0075)
            P.append(np.stack([x + np.cos(a) * r, y + np.sin(a) * r], 1))
        p.fill(P, (92, 48, 32), 0.75)


def eyes(m, state):
    q = STATE[state]
    p = Pen(TOP, m["zoom"], m["drop"])
    ink = m["ink"]
    h = m["eh"] * q.get("h", 1)
    tilt = m["tilt"] + q.get("tilt", 0)
    X, Y, w = m["ex"], m["ey"] - q.get("down", 0), m["ew"]
    t = m["lid"]
    for s in (-1, 1):
        # d = outwards from the middle of the eye, e = up from the lower edge of the lid
        T = lambda P: np.array([(s * (X + d), Y + e + d * tilt) for d, e in P])
        bi, bo = -m["inn"], m["out"]
        br = m["brow"]
        b0, b1, b2 = m["bin"] + q.get("bin", 0) + q.get("ball", 0), m["bmid"] + q.get("ball", 0) + q.get("bin", 0) * 0.35, m["bout"] + q.get("ball", 0)
        BR = [(s * m["bx0"], m["ey"] + b0), (s * (m["bx0"] * 0.55 + m["bx1"] * 0.45), m["ey"] + b1), (s * m["bx1"], m["ey"] + b2)]
        if m["socket"] and br:  # one flat shadow between brow and lid
            C = curve(BR)
            p.fill(np.concatenate([C, T([(bo * 0.98, 0), (bi, 0)])]), ink, m["socket"])
        if q.get("shut"):
            e = -m["eh"] * 0.46
            p.fill(brush(T([(bi * 1.02, e + 0.012), (-0.030, e - 0.006), (0.035, e - 0.008), (bo * 1.0, e + 0.010)]), [0.55 * t, 1.05 * t, 1.1 * t, 0.9 * t, 0.35 * t]), ink)
            p.fill(brush(T([(bi * 0.9, e + 0.050), (0.0, e + 0.056), (bo * 0.92, e + 0.044)]), [0.003, 0.009, 0.010, 0.003]), ink, 0.9)
            if m["lash"]:
                for i, d in enumerate((0.030, 0.056, 0.080)):
                    p.fill(brush(T([(d, e - 0.006), (d + 0.016, e - 0.028)]), [0.010, 0.002]), ink)
        elif m["eye"] == "slit":
            k = m["eh"] * q.get("h", 1) * 0.60
            lo = curve(T([(bi * 0.93, -0.002), (-0.045, -k * 0.86), (0.020, -k), (0.062, -k * 0.74), (bo * 0.92, -0.004)]))
            up = curve(T([(bo * 0.92, 0.004), (0.0, 0.006), (bi * 0.93, 0.004)]))
            E = np.concatenate([lo, up])
            c = p.fill(E, m["white"])
            a = np.linspace(0, 2 * np.pi, 48)
            r = 0.037
            ic = T([(0.0, -0.014)])[0]
            circ = lambda r_, o=(0, 0): np.stack([ic[0] + o[0] + np.cos(a) * r_, ic[1] + o[1] + np.sin(a) * r_], 1)
            p.fill(circ(r), m["iris"], clip=c)
            p.fill(circ(r * 0.52), (6, 5, 5), clip=c)
            if m["glint"]:
                p.fill(circ(0.0085, (0.013, 0.001)), (236, 232, 224), m["glint"], clip=c)
            p.fill(T([(bi * 0.96, 0.004), (bo * 0.96, 0.004), (bo * 0.86, -0.011), (bi * 0.90, -0.010)]), ink, 0.80, clip=c)  # shadow of the lid
            p.fill(brush(T([(bi * 0.95, -0.002), (-0.045, -k * 0.90), (0.020, -k * 1.04), (0.062, -k * 0.78), (bo * 0.95, -0.002)]), [0.003, 0.0085, 0.010, 0.010, 0.004]), ink)
        else:
            z = m["point"]  # 1 = a point below like the soldier, 0 = round
            E = shape(T([(-w / 2, 0.004), (w / 2, 0.004)]), T([(w / 2, 0.0), (w * 0.49, -h * 0.52)]),
                      T([(w * 0.49, -h * 0.52), (w * (0.34 + 0.02 * (1 - z)), -h * (0.80 + 0.06 * (1 - z))), (w * 0.10 * (1 + (1 - z)), -h * 0.985)]), T([(w * 0.10 * (1 + (1 - z)), -h * 0.985), (0, -h * 1.02), (-w * 0.10 * (1 + (1 - z)), -h * 0.985)]),
                      T([(-w * 0.10 * (1 + (1 - z)), -h * 0.985), (-w * (0.34 + 0.02 * (1 - z)), -h * (0.80 + 0.06 * (1 - z))), (-w * 0.49, -h * 0.52)]))
            c = p.fill(E, ink)
            if m["iris"] and m["glint"]:  # a dark glimpse of colour low in the eye
                p.fill(shape(T([(-w * 0.30, -h * 0.56), (0, -h * 0.50), (w * 0.30, -h * 0.56)]), T([(w * 0.30, -h * 0.56), (0, -h * 0.90), (-w * 0.30, -h * 0.56)])), m["iris"], m["glint"], clip=c)
        if not q.get("shut"):
            # the lid: flat and heavy
            if m["lash"]:
                L = np.concatenate([T([(bi, 0.0), (bo * 0.80, 0.0)]), T([(bo * 0.80, 0.0), (bo * 1.10, 0.020)]), T([(bo * 1.34, 0.044)]), T([(bo * 1.02, t * 1.55), (bo * 0.62, t * 1.25), (bi * 0.55, t * 1.05), (bi, t * 0.45)])])
                p.fill(L, ink)
                p.fill(brush(T([(bo * 0.86, 0.002), (bo * 1.18, 0.012)]), [0.014, 0.003]), ink)
            else:
                p.fill(T([(bi, 0.0), (bo, 0.0), (bo + 0.006, t), (bi, t)]), ink)
            if q.get("under"):
                p.fill(brush(T([(bi * 0.80, -h * 0.80), (0.0, -h * 1.20), (bo * 0.85, -h * 0.78)]), [0.003, 0.010, 0.012, 0.003]), ink, 0.92)
            if m["fold"]:
                f = m["fold"]
                p.fill(brush(T([(bi * 0.72, t + 0.012), (0.0, t + 0.021), (bo * 0.80, t + 0.014), (bo * 1.16, t - 0.006)]), [0.003, 0.009 * f, 0.010 * f, 0.008 * f, 0.002]), ink, 0.95)
        for i in range(int(m["bag"])):
            e = -m["eh"] * 1.02 - 0.024 - 0.024 * i
            p.fill(brush(T([(bi * (0.60 - 0.1 * i), e + 0.012), (0.004, e - 0.006), (bo * (0.86 - 0.1 * i), e + 0.018)]), [0.002, 0.008, 0.009, 0.002]), ink, 0.85)
        for i in range(int(m["crow"])):
            a = (-0.012, -0.038, -0.064)[i % 3]
            l = (0.044, 0.040, 0.030)[i % 3]
            p.fill(brush(T([(bo + 0.012 - 0.010 * i, a), (bo + 0.012 + l * 0.5 - 0.010 * i, a + (0.003, -0.006, -0.010)[i % 3]), (bo + 0.012 + l - 0.010 * i, a + (0.002, -0.018, -0.028)[i % 3])]), [0.002, 0.008, 0.008, 0.002]), ink, 0.92)
        if br:
            if m["woman"]:
                wd = [0.95 * br, 1.05 * br, 0.8 * br, 0.18 * br]
            else:
                wd = [0.86 * br, 1.06 * br, 1.0 * br, 0.74 * br, 0.16 * br]
            B = brush(BR, wd)
            p.fill(B, m["bcol"])
        fr = max(int(m["frown"]), q.get("frown", 0))
        if fr and not (fr == 1 and s < 0):
            x = 0.020 if fr > 1 else 0.004
            y = m["ey"] + 0.004
            p.fill(brush([(s * (x + 0.010), y - 0.012), (s * x, y + 0.026), (s * (x + 0.004), y + 0.060)], [0.003, 0.011, 0.010, 0.002]), ink, 0.95)
    for i in range(int(m["wrinkle"])):
        y = 0.292 + 0.040 * i
        d = 0.012 if state == "worry" else 0
        for s in (-1, 1):
            p.fill(brush([(s * 0.012, y + d - 0.004), (s * 0.090, y + d + 0.007), (s * (0.180 - 0.02 * i), y - 0.006)], [0.004, 0.009, 0.009, 0.002]), ink, 0.85)
    lines(p, m)
    return p.done(ink)


def mouth(m, state):
    p = Pen(SEAM, m["zoom"], m["drop"])
    ink = m["ink"]
    y = MY + m["my"]
    o, wk = {"rest": (0, 1), "a": (0.088, 0.86), "o": (0.080, 0.46), "e": (0.050, 0.98), "hard": (0, 1.04)}[state]
    if m["woman"]:
        o *= 0.82
    w = m["mouth"] * wk
    bend = m["bend"] * (1.35 if state == "hard" else 1) + (0.006 if state == "hard" else 0)
    t = m["mt"] * (1.18 if state == "hard" else 1)
    sk = m["skew"]
    A = lambda u, d=0.0: (u * w / 2, y - bend * abs(u) ** 1.7 + sk * u + d)
    lp = m["lips"]
    # ------------------------------------------------ beard below everything
    st = m["stub"]
    B = beard_shape(m, y, w)
    if st:
        p.fill(B, ink, 0.30 * st)
        ticks(p, m, B, st)
    if m["beard"]:
        full_beard(p, m, y, w, o)
    # ------------------------------------------------ lips
    if lp:
        f = m["full"] * (0.80 if state == "hard" else 1)
        light_ = tuple(min(255, int(v * 1.14 + 6)) for v in lp)
        if not o:
            up = shape([A(-1), A(-0.55, f * 0.52), A(-0.16, f * 0.98)], [A(-0.16, f * 0.98), A(0, f * 0.76), A(0.16, f * 0.98)], [A(0.16, f * 0.98), A(0.55, f * 0.52), A(1)])
            lo = shape([A(-0.94), A(-0.52, -f * 0.98), A(0, -f * 1.22), A(0.52, -f * 0.98), A(0.94)], [A(0.94), A(0), A(-0.94)])
            p.fill(up, lp)
            p.fill(lo, light_)
        elif state == "o":  # an even ring round the opening
            a = np.linspace(0, 2 * np.pi, 60)
            e = np.stack([np.cos(a) * (w / 2 + f * 0.52), y - o * 0.40 + np.sin(a) * (o * 0.60 + f * 0.62)], 1)
            p.fill(e, light_)
            p.fill(np.stack([e[:, 0], np.maximum(e[:, 1], y - o * 0.40)], 1), lp)
        else:
            z, h_ = y - bend * 0.55, w / 2 + f * 0.40
            up = shape([(-h_, z), (-w * 0.32, y + f * 0.72), (-w * 0.09, y + f * 1.02)], [(-w * 0.09, y + f * 1.02), (0, y + f * 0.84), (w * 0.09, y + f * 1.02)], [(w * 0.09, y + f * 1.02), (w * 0.32, y + f * 0.72), (h_, z)])
            lo = shape([(-h_, z), (0, y), (h_, z)], [(h_, z), (w * 0.47, y - o * 0.60 - f * 0.40), (w * 0.24, y - o - f * 0.62), (0, y - o - f * 0.74), (-w * 0.24, y - o - f * 0.62), (-w * 0.47, y - o * 0.60 - f * 0.40), (-h_, z)])
            p.fill(up, lp)
            p.fill(lo, light_)
    # ------------------------------------------------ the mouth itself
    if o:
        z = y - bend * 0.55  # corners: a little higher than with a shut mouth
        if state == "o":
            a = np.linspace(0, 2 * np.pi, 60)
            q = lambda v: np.sign(v) * np.abs(v) ** 0.86
            G = np.stack([q(np.cos(a)) * w / 2, y - o * 0.40 + q(np.sin(a)) * o * 0.60], 1)
        else:
            k = 0.88 if state == "e" else 0.80
            G = shape([(-w / 2, z), (-w * 0.34, y + 0.006), (0, y + 0.012), (w * 0.34, y + 0.006), (w / 2, z)], [(w / 2, z), (w * 0.44, y - o * 0.52), (w * 0.24, y - o * 0.92), (0, y - o), (-w * 0.24, y - o * 0.92), (-w * 0.44, y - o * 0.52), (-w / 2, z)])
        c = p.fill(G, ink)
        if state != "o":  # the lower edge of the upper teeth, in shadow
            th = 0.013 if state == "a" else 0.016
            p.fill(shape([(-w * 0.36, y - 0.008), (0, y - 0.002), (w * 0.36, y - 0.008)], [(w * 0.33, y - 0.008 - th), (0, y - 0.004 - th), (-w * 0.33, y - 0.008 - th)]), (150, 141, 129), clip=c)
        if state == "a":
            p.fill(shape([(-w * 0.24, y - o * 0.84), (0, y - o * 0.66), (w * 0.24, y - o * 0.84)], [(w * 0.24, y - o * 0.84), (0, y - o * 0.93), (-w * 0.24, y - o * 0.84)]), (70, 29, 27), clip=c)
    else:
        p.fill(brush([A(-1), A(-0.5), A(0), A(0.5), A(1)], [t * k for k in TAPER]), ink)
        if state == "hard" and not lp and not m["cheek"]:
            for s in (-1, 1):
                a = A(s * 1.0)
                p.fill(brush([(a[0] + s * 0.004, a[1] + 0.022), (a[0] + s * 0.020, a[1] + 0.002), (a[0] + s * 0.016, a[1] - 0.024)], [0.003, 0.012, 0.003]), ink)
    k = m["lipmark"]
    if k:
        yy = y - 0.044 - o * 0.98
        p.fill(brush([(-k / 2, yy - 0.010), (0, yy), (k / 2, yy - 0.010)], [0.002, 0.012, 0.014, 0.012, 0.002]), ink)
    if m["stache"]:
        moustache(p, m, y, w if not o else m["mouth"], o)
    lines(p, m)
    return p.done(ink)


def beard_shape(m, y, w):
    """jaw and upper lip as one flat piece, open round the mouth. inside the plate, it ends at the hair of the temples"""
    return shape([(-0.505, SEAM + 0.03), (-0.470, -0.150), (-0.360, -0.205)], [(-0.360, -0.205), (-0.255, -0.150), (-0.150, -0.118), (0.0, -0.130), (0.150, -0.118), (0.255, -0.150), (0.360, -0.205)],
                 [(0.360, -0.205), (0.470, -0.150), (0.505, SEAM + 0.03)], [(0.505, SEAM + 0.03), (0.540, -0.200), (0.500, -0.380), (0.300, -0.470), (0.0, -0.482), (-0.300, -0.470), (-0.500, -0.380), (-0.540, -0.200), (-0.505, SEAM + 0.03)])


def ticks(p, m, B, st):
    """rows of short sharp strokes, like the classic stubble faces"""
    g = np.random.default_rng(m["seed"] + 4)
    c = p.mask(B)
    P = []
    for r, yy in enumerate(np.arange(-0.135, -0.47, -0.034)):
        for x in np.arange(-0.52, 0.521, 0.030):
            a, b = x + (r % 2) * 0.015 + g.uniform(-0.004, 0.004), yy + g.uniform(-0.007, 0.007)
            if abs(a) < m["mouth"] * 0.58 and MY - 0.075 < b < MY + 0.050:
                continue
            P.append(brush([(a, b), (a * 1.012, b - g.uniform(0.014, 0.023))], [0.0065, 0.0055, 0.001]))
    p.fill(P, m["ink"], 0.55 * min(1, st), clip=c)


def full_beard(p, m, y, w, o):
    """beard = full (jaw, cheeks, moustache), goatee (round the mouth), strap (thin line along the jaw)"""
    kind, c = m["beard"], m["beardcol"]
    dark = tuple(int(v * 0.55) for v in c)
    g = np.random.default_rng(m["seed"] + 8)
    mw = m["mouth"] / 2
    if kind == "full":
        n = 13
        top = [(-0.505, SEAM + 0.03), (-0.455, -0.120), (-0.330, -0.175), (-0.215, -0.140), (-0.110, -0.108), (0, -0.124), (0.110, -0.108), (0.215, -0.140), (0.330, -0.175), (0.455, -0.120), (0.505, SEAM + 0.03)]
        x = np.linspace(0.545, -0.545, 2 * n + 1)
        low = np.stack([x, -0.482 + 0.30 * np.clip((np.abs(x) - 0.30) / 0.24, 0, 1) ** 2 + 0.012 * (np.arange(2 * n + 1) % 2)], 1)
        S = np.concatenate([curve(top), low])
    elif kind == "goatee":
        S = shape([(-mw - 0.045, y - 0.03), (-mw - 0.020, -0.135), (-0.055, -0.106), (0, -0.120), (0.055, -0.106), (mw + 0.020, -0.135), (mw + 0.045, y - 0.03)], [(mw + 0.045, y - 0.03), (0.125, -0.400), (0.055, -0.466), (0, -0.474), (-0.055, -0.466), (-0.125, -0.400), (-mw - 0.045, y - 0.03)])
    else:
        S = np.concatenate([curve([(-0.500, SEAM + 0.03), (-0.480, -0.240), (-0.350, -0.395), (0, -0.440), (0.350, -0.395), (0.480, -0.240), (0.500, SEAM + 0.03)]), curve([(0.540, SEAM + 0.03), (0.532, -0.260), (0.385, -0.452), (0, -0.484), (-0.385, -0.452), (-0.532, -0.260), (-0.540, SEAM + 0.03)])])
    hole = shape([(-mw * 1.02, y - 0.010), (-mw * 0.5, y + 0.026), (0, y + 0.034), (mw * 0.5, y + 0.026), (mw * 1.02, y - 0.010)], [(mw * 1.02, y - 0.010), (mw * 0.55, y - 0.058 - o), (0, y - 0.066 - o), (-mw * 0.55, y - 0.058 - o), (-mw * 1.02, y - 0.010)])
    cut = p.mask(hole) if kind != "strap" else None
    c_ = p.fill(S, c, cut=cut)
    P = []
    for i in range(46 if kind == "full" else 20):  # some strands, all the same way
        a = g.uniform(-0.5, 0.5) if kind == "full" else g.uniform(-0.15, 0.15)
        b = g.uniform(-0.45, -0.16)
        P.append(brush([(a, b), (a * 1.03, b - g.uniform(0.03, 0.06))], [0.002, 0.008, 0.002]))
    p.fill(P, dark, clip=c_, cut=cut)


def moustache(p, m, y, w, o):
    """chevron (thick, over the lip), horseshoe (down to the chin), pencil (thin line), walrus (hangs over the mouth)"""
    kind, c = m["stache"], m["scol"]
    g = np.random.default_rng(m["seed"] + 12)
    h = w / 2
    dark = tuple(int(v * 0.50) for v in c)
    y1 = y + 0.024
    if kind == "pencil":
        for s in (-1, 1):
            p.fill(brush([(s * 0.010, y1 + 0.030), (s * h * 0.55, y1 + 0.022), (s * h * 1.02, y1 - 0.006)], [0.010, 0.016, 0.014, 0.003]), c)
        return
    S = []
    for s in (-1, 1):
        top = [(0, y1 + 0.052), (s * h * 0.28, y1 + 0.070), (s * h * 0.75, y1 + 0.050), (s * (h * 1.08 + 0.012), y1 - 0.010)]
        if kind == "horseshoe":
            q = shape(top + [(s * (h + 0.032), y - 0.075), (s * (h + 0.024), y - 0.112)], [(s * (h + 0.024), y - 0.112), (s * (h - 0.012), y - 0.126)], [(s * (h - 0.012), y - 0.126), (s * (h - 0.012), y - 0.075), (s * (h * 0.93), y - 0.010), (s * h * 0.45, y1 + 0.001), (0, y1 + 0.006)])
        elif kind == "walrus":
            q = shape(top + [(s * (h * 1.12 + 0.010), y - 0.052)], [(s * (h * 1.12 + 0.010), y - 0.052), (s * h * 0.80, y - 0.022), (s * h * 0.42, y - 0.002), (0, y + 0.004)])
        else:
            q = shape(top + [(s * (h * 1.10 + 0.012), y - 0.040)], [(s * (h * 1.10 + 0.012), y - 0.040), (s * h * 0.82, y - 0.006), (s * h * 0.42, y1 + 0.000), (0, y1 + 0.004)])
        S.append(q)
    c_ = p.fill(S, c)
    P = []
    for s in (-1, 1):
        for i in range(8):
            u = (i + 0.6) / 8
            a = s * h * u * 1.02
            P.append(brush([(a, y1 + 0.060 - 0.040 * u ** 2), (a * (1.05 + 0.05 * u) + s * 0.006, y1 + 0.024 - 0.030 * u ** 2), (a * (1.09 + 0.10 * u) + s * 0.010, y1 - 0.030 - 0.02 * u)], [0.001, 0.0075, 0.0075, 0.001]))
        if kind == "horseshoe":
            for d in (-0.006, 0.010):
                P.append(brush([(s * (h + 0.008 + d), y - 0.050), (s * (h + 0.005 + d), y - 0.112)], [0.001, 0.007, 0.007, 0.001]))
    p.fill(P, dark, 0.9, clip=c_)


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
    S[..., :3] = m["ink"]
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


def whole(d, e="open", mo="rest", scale=1.0):
    """both halves on the skin, flat: for looking"""
    m = params(d)
    im = Image.new("RGBA", (CW, 2 * CH - 2 * GAP), tuple(d["skin"]) + (255,))
    im.alpha_composite(Image.fromarray(eyes(m, e), "RGBA"), (0, 0))
    q = Image.fromarray(mouth(m, mo), "RGBA").crop((0, GAP, CW, CH))
    im.alpha_composite(q, (0, CH - GAP))
    return im.convert("RGB")


if __name__ == "__main__":  # python face.py out.png person.json [more.json]: all faces of these people, flat
    import json
    R = [("open", "rest"), ("narrow", "a"), ("shut", "o"), ("worry", "e"), ("hard", "hard")]
    fs = [json.load(open(f)) for f in sys.argv[2:]]
    o = Image.new("RGB", (CW * len(R), 402 * len(fs)))
    for j, d in enumerate(fs):
        for i, (e, mo) in enumerate(R):
            o.paste(whole(d, e, mo), (i * CW, j * 402))
    o.save(sys.argv[1])
