"""outfits.py: whole garments for the upper body: a tight shell on the torso block, one on each arm block. top(p, spec, layers) knows all names of the README.
The law of wear.py holds: flat walls, crisp corners, everything else is drawn or lies flat on top."""
import numpy as np
import cloth as cl
from cloth import Folds, col, smooth, rect
from core import F, Grid, Chart, Mesh, chart_for, arc
from shape import rope
import wear as w
from wear import Box, sh, light, thread

# every name = a garment with these wishes; the person's own words win over them.
# off = how far it stands off the block, hem = lower edge, vee = lowest point of the opening, vw = half its width at the top, open = half gap all the way down
KIND = {
    "shirt": dict(cloth="cotton", off=0.024, hem=-0.60, tuck=True, collar="closed", yoke=True, pockets=["chest"], close="buttons", cuff=0.15),
    "blouse": dict(cloth="cotton", off=0.022, hem=-0.60, tuck=True, collar="small", vee=0.66, vw=0.22, pockets=[], close="buttons", cuff=0.11),
    "tank": dict(cloth="cotton", off=0.020, hem=-0.60, tuck=True, collar="tank", pockets=[], close=None, sleeves="none"),
    "tee": dict(cloth="cotton", off=0.022, hem=-0.60, tuck=True, collar="crew", pockets=[], close=None, sleeves="short"),
    "polo": dict(cloth="cotton", off=0.024, hem=-0.88, tuck=False, collar="small", vee=0.60, vw=0.20, pockets=[], close="polo", sleeves="short"),
    "sweater": dict(cloth="knit", off=0.030, hem=-0.90, tuck=False, collar="crew", pockets=[], close=None, ribs=True),
    "turtle": dict(cloth="knit", off=0.026, hem=-0.90, tuck=False, collar="turtle", pockets=[], close=None, ribs=True),
    "hoodie": dict(cloth="cotton", off=0.034, hem=-0.92, tuck=False, collar="hood", pockets=["kangaroo"], close=None, ribs=True),
    "track": dict(cloth="nylon", off=0.032, hem=-0.90, tuck=False, collar="stand", vee=0.70, vw=0.17, pockets=["welt"], close="zip", ribs=True, stripes=2),
    "jacket": dict(cloth="cotton", off=0.034, hem=-0.90, tuck=False, collar="stand", vee=0.62, vw=0.20, pockets=["welt"], close="zip", ribs=True),
    "flannel": dict(cloth="cotton", off=0.028, hem=-0.95, tuck=False, collar="open", open=0.13, vee=0.35, vw=0.32, pockets=["flaps"], close="open", cuff=0.13, buttons=(206, 198, 182), pattern=("check", (34, 30, 32), 0.30, 0.75)),
    "leather": dict(cloth="leather", off=0.036, hem=-0.92, tuck=False, collar="jacket", open=0.11, vee=0.20, vw=0.33, pockets=["slant"], close="zipopen", panels=True, cuff=0.10),
    "denim": dict(cloth="denim", off=0.034, hem=-0.84, tuck=False, collar="jacket", open=0.12, vee=0.30, vw=0.33, pockets=["flaps", "welt"], close="open", band=0.12, panels=True, yoke=True, cuff=0.13),
    "canvas": dict(cloth="canvas", off=0.040, hem=-0.96, tuck=False, collar="up", open=0.10, vee=0.40, vw=0.30, pockets=["patch", "flaps"], close="zipopen", yoke=True, cuff=0.12),
    "parka": dict(cloth="nylon", off=0.042, hem=-1.0, tuck=False, collar="stand", vee=0.74, vw=0.16, pockets=["flap2"], close="stormflap", hooddown=True, yoke=True, long=0.62),
    "blazer": dict(cloth="wool", off=0.036, hem=-0.98, tuck=False, collar="lapel", open=0.010, vee=-0.10, vw=0.27, pockets=["flap2", "breast"], close="twobuttons"),
    "coat": dict(cloth="wool", off=0.042, hem=-1.0, tuck=False, collar="lapel", open=0.20, vee=0.06, vw=0.32, pockets=["flap2"], close="coat", long=-0.42),
    "cardigan": dict(cloth="knit", off=0.034, hem=-0.95, tuck=False, collar="none", open=0.09, vee=0.05, vw=0.31, pockets=["patch"], close="cardigan", ribs=True, edge=True),
    "waistcoat": dict(cloth="wool", off=0.040, hem=-0.598, tuck=False, collar="none", open=0.006, vee=0.15, vw=0.31, pockets=["welt2"], close="waistcoat", sleeves="none", backcloth="satin", points=0.09),
    "canvasvest": dict(cloth="canvas", off=0.040, hem=-0.90, tuck=False, collar="low", open=0.17, vee=0.35, vw=0.31, pockets=["patch", "flaps"], close="zipopen", sleeves="none", yoke=True),
    "smock": dict(cloth="cotton", off=0.034, hem=-1.0, tuck=False, collar="small", vee=0.62, vw=0.22, pockets=["patch"], close="buttons", long=0.10, cuff=0.10),
    "raincoat": dict(cloth="nylon", off=0.040, hem=-1.0, tuck=False, collar="stand", vee=0.74, vw=0.16, pockets=["flap2"], close="stormflap", hooddown=True, long=0.35),
    "dress": dict(cloth="cotton", off=0.022, hem=-1.0, tuck=False, collar="crew", neck=0.22, neckw=0.40, pockets=[], close=None, sleeves="short", waist=True),
    "overall": dict(cloth="canvas", off=0.030, hem=-1.0, tuck=False, collar="jacket", open=0.0, vee=0.18, vw=0.33, pockets=["flaps"], close="zip", yoke=True, sleeves="rolled", overall=True),
    "apron": dict(cloth="canvas", off=0.040, hem=-1.0, tuck=False, collar="none", apron=True, sleeves="none", pockets=[], close=None, long=0.30),
}


def full(spec):
    q = dict(KIND[spec["type"]])
    q.update(spec)
    q.setdefault("color", (90, 88, 84))
    if q["cloth"] == "leather":
        q.setdefault("thread", sh(q["color"], 0.62))
    if q["cloth"] == "wool":  # a coat is sewn so that one hardly sees it
        q.setdefault("thread", sh(q["color"], 0.80))
    return q


def zipper(x, a, b, c=(150, 146, 136)):
    d, s_, side = x.path([a, b], 0.06)
    tape = smooth(0.030 - d, -0.003, 0.003)
    x.mul(1 - 0.35 * tape)
    t = ((s_ / 0.022) + 0.5 * (side > 0)) % 1
    m = smooth(0.013 - d, -0.002, 0.003) * (np.abs(t - 0.5) < 0.30)
    x.tint(m, col(c), 0.9)
    x.z += m * 0.006 - tape * 0.003
    x.r = x.r * (1 - m) + 0.35 * m


def ribs(x, m, r=0.045):
    """knitted band where mask m is"""
    t = np.abs(((x.A / r) % 1) - 0.5) * 2
    x.z = x.z * (1 - m * 0.6) + m * np.sqrt(t) * 0.008
    x.mul(1 - m * 0.30 * (1 - t))


def top(p, s, layers):
    """layers = what he wears under it, from outside to inside"""
    kind, off, y0, c = s["type"], s["off"], s["hem"], s["color"]
    th = s.get("thread") or thread(c)
    vee, vw, gap = s.get("vee"), s.get("vw", 0.27), s.get("open") or 0.0
    P_ = s.get("pockets", [])
    band = s.get("band", 0)
    cut = vee is not None or s.get("apron")
    y1 = 1.0 + off * 0.85
    ox = off * 0.30  # the arms touch the sides: nearly no air there
    box = None

    def paint(x, L):
        cl.cloth(x, s["cloth"], c)
        if s.get("backcloth") == "satin":  # the back of a waistcoat is lining cloth
            bk = smooth(np.abs(x.A) - L.q, -0.004, 0.004)
            x.tint(bk, col(sh(c, 1.30)) * (0.94 + 0.10 * x.noise(3, 6, 2))[..., None], 0.85)
            x.r -= 0.42 * bk
        if s.get("pattern"):
            cl.pattern(x, *s["pattern"])
        if s.get("chestcolor"):  # upper part in another colour
            m = smooth(x.B, 0.30, 0.31)
            x.tint(m, col(s["chestcolor"]) * (x.c.mean(2, keepdims=True) / max(0.02, float(x.c.mean()))))
        w.soft_folds(x, L, y0, p.seed + 11, s.get("folds", 1.0))
        for sd in (-1, 1):
            cl.seam(x, [(L.side(sd), y0 - 0.1), (L.side(sd), 1.1)], 0.009, 0.010, 0.32)
        fr = L.front
        if s.get("yoke"):
            for sd in (-1, 1):
                cl.seam(x, [(L.side(sd), 0.62), (-sd * (x.L / 2 + 0.02), 0.62)], 0.009)
                cl.stitch(x, [(L.side(sd), 0.595), (-sd * (x.L / 2 + 0.02), 0.595)], th, k=0.5)
        if s.get("panels"):
            for sd in (-1, 1):
                cl.seam(x, [(fr(sd * 0.56), 0.45), (fr(sd * 0.44), y0)], 0.010)
                cl.stitch(x, [(fr(sd * 0.56) + 0.024, 0.45), (fr(sd * 0.44) + 0.024, y0)], th, k=0.5)
                cl.seam(x, [(L.back(sd * 0.55), 0.62), (L.back(sd * 0.42), y0)], 0.010)
                cl.stitch(x, [(L.back(sd * 0.55) + 0.024, 0.62), (L.back(sd * 0.42) + 0.024, y0)], th, k=0.5)
                cl.seam(x, [(fr(sd * 1.0), 0.46), (fr(sd * 0.05), 0.46)], 0.010)
        elif kind in ("coat", "blazer", "waistcoat"):  # shaped back, only drawn
            for sd in (-1, 1):
                cl.seam(x, [(L.back(sd * 0.66), 0.82), (L.back(sd * 0.44), 0.2), (L.back(sd * 0.44), y0 - 0.2)], 0.007, dark=0.26)
                cl.seam(x, [(sd * (x.L / 2 - 0.001), 1.1), (sd * (x.L / 2 - 0.001), y0 - 0.2)], 0.008, dark=0.30)
                if kind != "coat":
                    cl.seam(x, [(fr(sd * 0.50), 0.30 if kind == "blazer" else 0.20), (fr(sd * 0.52), y0 - 0.2)], 0.006, dark=0.22)
        for sd in (-1, 1):
            if "chest" in P_ and sd == -1:
                a, b, t = fr(-0.40), fr(-0.78), 0.42
                cl.stitch(x, cl.inset([(a, t), (a, t - 0.32), ((a + b) / 2, t - 0.39), (b, t - 0.32), (b, t), (a, t)], 0.022), th, 0.006, 0.040, 0.6)
                cl.stitch(x, [(a, t - 0.055), (b, t - 0.055)], th, 0.006, 0.040, 0.6)
            if "patch" in P_:
                a, b, t = fr(sd * 0.36), fr(sd * 0.86), -0.34
                q = rect(min(a, b), max(y0 + 0.08, t - 0.46), max(a, b), t)
                cl.stitch(x, cl.inset(q, 0.024), th, 0.0065, 0.042, 0.65)
                cl.stitch(x, [(a, t - 0.065), (b, t - 0.065)], th, 0.0065, 0.042, 0.6)
            if "welt" in P_ or "slant" in P_:
                a, b = (fr(sd * 0.56), -0.36), (fr(sd * 0.78), -0.70)
                if "slant" in P_:
                    zipper(x, a, b)
                else:
                    cl.seam(x, [a, b], 0.010, 0.009, 0.6)
                    for q in (-0.030, 0.030):
                        cl.stitch(x, [(a[0] + q, a[1] + 0.012), (b[0] + q, b[1] - 0.012)], th, k=0.5)
        if "kangaroo" in P_:
            q = [(-0.54, y0 + 0.15), (0.54, y0 + 0.15), (0.54, -0.52), (0.36, -0.24), (-0.36, -0.24), (-0.54, -0.52), (-0.54, y0 + 0.15)]
            cl.stitch(x, cl.inset(q, 0.026), th, 0.0065, 0.042, 0.6)
        if band:
            cl.hem(x, y0, th, 0.010, band)
        elif s.get("ribs"):
            ribs(x, 1 - smooth(x.B, y0 + 0.13, y0 + 0.14))
            cl.seam(x, [(-x.L / 2, y0 + 0.135), (x.L / 2, y0 + 0.135)], 0.008)
        elif s["tuck"] is False and not s.get("long") and not s.get("waist"):
            cl.hem(x, y0, th if s["cloth"] != "wool" else None, 0.007, 0.065)
        if s.get("waist"):  # a dress: a seam round the middle
            cl.seam(x, [(-9, -0.42), (9, -0.42)], 0.008)
        if s["collar"] == "tank":  # wide straps, the arm holes and the neck show skin
            q = np.hypot((np.abs(x.X) - 1.02) / 0.34, np.clip(0.46 - x.Y, 0, 9) / 0.30)
            on = smooth(1 - q, -0.02, 0.02) * (np.abs(x.A) < x.L)
            d = (q - 1) * 0.32
            x.c = x.c * (1 - on[..., None]) + col(p.skin) * 0.94 * on[..., None]
            x.z *= 1 - on
            x.mul(1 - 0.35 * np.exp(-((d / 0.014) ** 2)) - 0.22 * np.exp(-(((d - 0.045) / 0.007) ** 2)))
            w.round_neck(x, L, p.skin, s, 0.30, 0.36)
        if s["collar"] == "crew":
            w.round_neck(x, L, p.skin, s, s.get("neck", 0.15), s.get("neckw", 0.40))
        if cut and not s.get("apron"):  # the front edges
            for sd in (-1, 1):
                e = [(fr(sd * gap), y0 - 0.1), (fr(sd * gap), vee), (fr(sd * vw), y1)]
                d, _, _ = x.path(e, 0.12)
                x.mul(1 + 0.14 * np.exp(-((d / 0.010) ** 2)))
                if kind == "cardigan":
                    m = smooth(0.115 - d, 0, 0.004)
                    t = np.abs(((x.B / 0.045) % 1) - 0.5) * 2
                    x.mul(1 - m * 0.30 * (1 - t))
                    cl.seam(x, [(a + np.sign(a) * 0.115, b) for a, b in e], 0.006)
                elif s["cloth"] != "wool" and gap > 0.02:
                    cl.stitch(x, [(a + np.sign(a) * 0.050, b) for a, b in e[:2]] + [(e[2][0] + np.sign(e[2][0]) * 0.055, e[2][1])], th, k=0.5)
                cl.edge_wear(x, np.exp(-((d / 0.014) ** 2)), None, 0.30 * s.get("worn", 0.45))
        w.tidy_cloth(x, box, s)
        # under the arms and below the head it is darker
        x.mul(1 - 0.22 * np.exp(-(((x.B - y1) / 0.10) ** 2)) * np.exp(-((x.X / 0.52) ** 4)))
        x.mul(1 - 0.10 * smooth(np.abs(x.A), L.fx - 0.10, L.fx + 0.02) * (np.abs(x.A) < L.q))

    box = Box(p, "Clothes_Torso", "top_" + kind, -1 - ox, 1 + ox, 0.5 + off, y0, y1, paint, inner=(-0.985, 0.985, 0.49), hole=("front",) if cut else ())
    box.chart.paint = lambda x: paint(x, box.land)
    # ---------------------------------------------------------------- front with its opening
    x1 = box.x1 - box.c
    if s.get("apron"):
        apron(p, s, box, th)
    elif cut:
        d = off - 0.006
        pt = s.get("points", 0.0)
        low = [(gap, y0), (x1, y0)] if not pt else [(gap, y0 + pt), (pt * 1.5, y0), (x1, y0)]
        if gap < 0.002 and vee > y0:  # closed below the opening: one piece
            Q = [(-x1, y0), (x1, y0), (x1, y1), (vw, y1), (0.0, vee), (-vw, y1), (-x1, y1)]
            box.plate("front", Q, 0.0, 0.0, edges=[0, 3, 4], sink=d)
        else:
            Q = low + [(x1, y1), (vw, y1), (gap, vee)]
            n = len(Q)
            box.plate("front", Q, 0.0, 0.0, edges=list(range(len(low) - 1)) + [n - 3 + 0, n - 2, n - 1][1:], sink=d, both=True)
    # ---------------------------------------------------------------- shoulders
    def pl(x):
        if s["collar"] == "tank":
            cl.plain(x, p.skin, 0.55)
            m = smooth(0.13 - np.abs(np.abs(x.A) - 0.55), -0.004, 0.004)
            x.tint(m, col(c), 1)
            x.mul(1 - 0.35 * np.exp(-(((np.abs(np.abs(x.A) - 0.55) - 0.13) / 0.014) ** 2)))
            return
        cl.cloth(x, s["cloth"], c if not s.get("chestcolor") else s["chestcolor"])
        if s.get("pattern"):
            cl.pattern(x, *s["pattern"])
        x.mul(1.03)
        for sd in (-1, 1):
            if s.get("yoke") or kind in ("coat", "blazer", "waistcoat"):
                cl.seam(x, [(sd * 0.55, 0.06), (sd * 1.05, 0.02)], 0.006, dark=0.25)
        cl.dirt(x, np.full_like(x.A, 0.3), k=0.25 * s.get("dirt", 0.35))
    z = box.z
    pl0 = pl

    def pl(x):
        pl0(x)
        x.mul(1 - 0.50 * np.exp(-((np.maximum(np.hypot(x.X, x.Z) - 0.52, 0) / 0.13) ** 2)))  # round the neck
    if cut and not s.get("apron"):
        box.lid(pl, [(box.x0, -z), (-vw, -z), (-vw + 0.02, -0.28), (vw - 0.02, -0.28), (vw, -z), (box.x1, -z), (box.x1, z), (box.x0, z)], weight=0.55)
    elif not s.get("apron"):
        box.lid(pl, weight=0.55)
    # ---------------------------------------------------------------- closing in front
    cz = s.get("close")
    bc = s.get("buttons", (222, 214, 198) if light(c) < 120 else sh(c, 0.62))
    vb = vee if vee is not None else 0.92
    if cz in ("buttons", "polo"):
        ylow = y0 + 0.004 if cz == "buttons" else vb - 0.30
        q = [(-0.068, ylow), (0.068, ylow), (0.068, vb - 0.002 if vee is not None else 0.94), (-0.068, vb - 0.002 if vee is not None else 0.94)]
        box.plate("front", q, 0.008)
        w.buttons(box, [0.0], np.arange(vb - (0.05 if vee is not None else 0.12), ylow + 0.05, -0.22 if cz == "buttons" else -0.13), bc, 0.030, 0.008)
    if cz in ("zip", "stormflap"):
        ww = 0.045 if cz == "zip" else 0.095

        def pz(x):
            if cz == "zip":
                cl.cloth(x, s["cloth"], sh(c, 0.8))
                zipper(x, (0, -3), (0, 3))
            else:
                cl.cloth(x, s["cloth"], c)
                for sd in (-1, 1):
                    cl.stitch(x, [(sd * 0.072, -3), (sd * 0.072, 3)], th, k=0.6)
        box.plate("front", rect(-ww, y0 + 0.004, ww, vb - 0.002)[:-1], 0.007 if cz == "zip" else 0.016, paint=pz, name="zip")
        if cz == "stormflap":
            w.buttons(box, [0.045], np.arange(vb - 0.10, y0 + 0.08, -0.34), sh(c, 0.5), 0.028, 0.016)
    if cz == "zipopen":
        for sd in (-1, 1):
            q = [(sd * (gap - 0.030), y0 + 0.02), (sd * (gap + 0.004), y0 + 0.02), (sd * (gap + 0.004), vee), (sd * (gap - 0.030), vee)]

            def pzo(x):
                x.c[...] = col(sh(c, 0.55))
                zipper(x, (0, -3), (0, 3))
            box.plate("front", q, 0.0, -0.012, paint=pzo, name="zipopen", edges=[])
    if cz in ("open", "coat", "cardigan", "waistcoat", "twobuttons"):
        rb = 0.040 if cz == "coat" else 0.028
        bx, ys = {"open": (-(gap + 0.05), np.arange(0.22, y0 + 0.05, -0.24)), "coat": (-(gap + 0.12), [-0.08, -0.40, -0.72]), "cardigan": (-(gap + 0.055), np.arange(0.0, y0 + 0.05, -0.23)),
                  "waistcoat": (-0.040, np.arange(vb - 0.07, y0 + 0.10, -0.140)), "twobuttons": (-(gap + 0.05), [-0.17, -0.44])}[cz]
        metal = cz == "open"
        w.buttons(box, [bx], ys, s.get("buttons", (150, 122, 78) if metal else sh(c, 0.5) if light(c) > 60 else (74, 70, 66)), rb, 0.0, metal=metal)
    # ---------------------------------------------------------------- pockets lie flat on the wall and carry its picture
    f = lambda q, h=0.012, **k: box.plate("front", q, h, **k)
    if "chest" in P_:
        f([(-0.40, 0.42), (-0.40, 0.10), (-0.59, 0.03), (-0.78, 0.10), (-0.78, 0.42)], 0.012)
    if "patch" in P_:
        t, b = -0.34, max(y0 + 0.08, -0.80)
        f([(0.36, b), (0.86, b), (0.86, t), (0.36, t)], 0.016, both=True)
    if "kangaroo" in P_:
        f([(-0.54, y0 + 0.15), (0.54, y0 + 0.15), (0.54, -0.52), (0.36, -0.24), (-0.36, -0.24), (-0.54, -0.52)], 0.016)
    if "flap2" in P_:
        f([(0.36, -0.60), (0.84, -0.60), (0.84, -0.46), (0.36, -0.46)], 0.016, both=True)
    if "flaps" in P_:
        q = (0.36, 0.80) if gap or kind == "overall" else (0.34, 0.76)
        f([(q[0], 0.34), (sum(q) / 2, 0.30), (q[1], 0.34), (q[1], 0.45), (q[0], 0.45)], 0.016, both=True)
        w.buttons(box, [-sum(q) / 2, sum(q) / 2], [0.345], s.get("buttons", (150, 122, 78)), 0.022, 0.016, metal=True, name="snap")
    if "welt2" in P_:
        for y, a, b, two in ((-0.34, 0.40, 0.78, True), (0.26, 0.46, 0.78, False)):
            q = [(a, y - 0.035), (b, y + 0.005), (b, y + 0.060), (a, y + 0.020)]
            if two:
                f(q, 0.012, both=True)
            else:
                f([(-u, v) for u, v in q], 0.012)
    if "breast" in P_:
        f([(-0.44, 0.24), (-0.78, 0.275), (-0.78, 0.335), (-0.44, 0.30)], 0.012)
    # ---------------------------------------------------------------- neck
    co = s["collar"]
    cs = dict(s, color=s.get("collar_color", c))
    if s.get("collar_cloth"):
        cs["cloth"] = s["collar_cloth"]
    if co in ("closed", "open", "camp", "small", "jacket"):
        w.wings(box, cs, co, 0.004)
    elif co in ("stand", "up", "low"):
        w.neck_ring(box, "stand", 0.590, 0.640, 0.975, {"stand": 1.135, "up": 1.170, "low": 1.075}[co], w.collar_paint(cs), 0.30 if co == "stand" else 0.52, lean=0.02)
    elif co == "crew":
        w.neck_ring(box, "crew", 0.55, 0.566, 0.99, 1.040, lambda x: (cl.knit(x, c, 0.045, depth=0.5), None)[1])
    elif co == "turtle":
        w.turtle(box, cs)
    elif co == "lapel":
        w.lapels(box, cs, gap, vee, vw, 1.15 if kind == "coat" else 1.0)
    if co == "hood" or s.get("hooddown"):
        if s.get("own_hood") or (p.d.get("hat") or {}).get("type") != "hood":  # a hood on the head does not lie behind as well
            hood_down(p, box, cs)
        if co == "hood":
            w.neck_ring(box, "crew", 0.555, 0.578, 0.99, 1.062, lambda x: (cl.cloth(x, s["cloth"], sh(c, 0.92)), None)[1])
            strings(p, box, s)
    # ---------------------------------------------------------------- arms and the lower half of a coat
    if s.get("sleeves", "long") != "none":
        sleeves(p, s)
    if s.get("long") and not s.get("apron"):
        coat_legs(p, s, box, gap)
    return box


# ================================================================ what looks out in the middle
def inner_front(p, s, wide, y0, box, rim, name="inner"):
    """the front of what he wears under an open garment: only what can be seen. rim = edge of the opening"""
    o = 0.010
    b = Box.__new__(Box)
    b.p, b.piece, b.pair = p, "Clothes_Torso", False
    b.x0, b.x1, b.z, b.y0, b.y1, b.c, b.m, b.steps = -1, 1, 0.5 + o, y0, 1 + o, 0.0, 0.0, []
    skin = s["type"] == "skin"
    vee, vw = s.get("vee"), s.get("vw", 0.22)
    closed = s.get("collar") == "closed"

    def paint(x):
        cl.cloth(x, "plain" if skin else s["cloth"], s["color"])
        if skin:
            x.z *= 0
            return
        if s.get("pattern"):
            cl.pattern(x, *s["pattern"])
        fo = Folds(None, p.seed + 5)
        fo.drape(-0.2, 4, 0.8, 0.09, 0.006, -wide, wide)
        fo.paint(x)
        th = s.get("thread") or thread(s["color"])
        if s["type"] in ("shirt", "blouse"):
            cl.patch(x, rect(-0.066, -3, 0.066, 3), 0.008, th, 0.26)
        if s["type"] == "hoodie":
            cl.seam(x, [(0, -3), (0, 3)], 0.010)
        if s.get("collar") == "crew":
            class L_:
                fx = 9.0
                front = staticmethod(lambda q: -q)
            w.round_neck(x, L_, p.skin, s, s.get("neck", 0.15), s.get("neckw", 0.40), 1 + o)
        for sd in (-1, 1):  # in the shadow of the jacket
            q = x.near([(sd * a, b_) for a, b_ in rim], 0.16)
            if q:
                x.c[q[0]] *= (1 - 0.60 * np.exp(-q[1] / 0.035))[..., None]
        x.mul(1 - 0.10 * smooth(np.abs(x.A), wide * 0.4, wide))
    q = [(-wide, y0), (wide, y0), (wide, b.y1), (-wide, b.y1)]
    b.plate("front", q, 0.0, 0.0, paint=paint, name=name, edges=[])
    b.plate("top", [(-wide, -b.z), (wide, -b.z), (wide, -0.2), (-wide, -0.2)], 0.0, 0.0, paint=lambda x: (cl.cloth(x, "plain" if skin else s["cloth"], s["color"] if s.get("collar") != "crew" else p.skin), None)[1], name=name + "top", edges=[], weight=0.4)
    if s["type"] in ("shirt", "blouse"):
        w.buttons(b, [0.0], [y for y in np.arange(0.80, y0 + 0.03, -0.22)], s.get("buttons", (224, 218, 204)), 0.027, 0.0)
    return b


def under_neck(p, s, box):
    """the collar of the inner layer lies over the outer garment"""
    co = s.get("collar")
    if co in ("closed", "open", "small", "camp"):
        w.wings(box, s, {"camp": "open"}.get(co, co), -0.006, k=0.94)
    elif co == "crew":
        w.neck_ring(box, "ucrew", 0.55, 0.566, 0.99, 1.040, lambda x: (cl.knit(x, s["color"], 0.045, depth=0.5), None)[1])
    elif co == "turtle":
        w.turtle(box, s)
    elif co == "hood":
        hood_down(p, box, s)
        w.neck_ring(box, "ucrew", 0.555, 0.578, 0.99, 1.062, w.collar_paint(s))


# ================================================================ sleeves
def sleeves(p, s, name="sleeve"):
    """long, half (over the elbow), short, rolled (turned up below the elbow), pushed"""
    how = s.get("sleeves", "long")
    y0 = {"long": -0.72, "half": -0.10, "short": 0.10, "rolled": -0.16, "pushed": -0.30}[how]
    y0 = s.get("sleeve_y", y0)
    o, c = s["off"] * 0.86, s.get("sleeve_color", s["color"])
    th = s.get("thread") or thread(c)
    cuff = s.get("cuff", 0.0) if how == "long" else 0
    y1 = 1.0 + o * 0.80
    b = None

    def paint(x, L):
        cl.cloth(x, s["cloth"], c)
        if s.get("pattern"):
            cl.pattern(x, *s["pattern"])
        w.limb_folds(x, y0, y1, p.seed + 41, s.get("folds", 1.0), 0.02 if how == "long" else 0.45)
        out = L.side(-1)
        cl.seam(x, [(L.side(1), y0), (L.side(1), 1.1)], 0.008, dark=0.28)
        if s.get("panels") or s["cloth"] in ("wool", "leather"):
            cl.seam(x, [(L.back(0.16), y0), (L.back(0.16), 1.1)], 0.007, dark=0.26)
        if s.get("stripes"):
            for i in range(s["stripes"]):
                a = out + (i - (s["stripes"] - 1) / 2) * 0.11
                m = smooth(0.028 - np.abs(x.A - a), -0.003, 0.003)
                x.tint(m, col(s.get("stripe_color", (176, 178, 176))) * (0.94 + 0.12 * x.noise(4, 3))[..., None], 0.9)
        if s.get("ribs") and how == "long":
            ribs(x, 1 - smooth(x.B, y0 + 0.12, y0 + 0.13))
            cl.seam(x, [(-9, y0 + 0.125), (9, y0 + 0.125)], 0.008)
        elif not cuff:
            cl.hem(x, y0, th if s["cloth"] != "wool" else None, 0.007, 0.060)
        if s.get("elbow"):
            q = [(a, b_) for a, b_ in cl.rect(-x.L / 2 - 0.02, -0.22, -x.L / 2 + 0.24, 0.24)]
            cl.patch(x, q, 0.010, th, 0.3, 0.9)
            cl.patch(x, cl.rect(x.L / 2 - 0.24, -0.22, x.L / 2 + 0.02, 0.24), 0.010, th, 0.3, 0.9)
        w.tidy_cloth(x, b, s)
        x.mul(1 - 0.10 * smooth(x.X, 0.40, 0.5))
    b = Box(p, "Clothes_%sArm", name, -0.5 - o, 0.5, 0.5 + o, y0, y1, paint, inner=(-0.495, 0.495, 0.495), pair=True)
    b.chart.paint = lambda x: paint(x, b.land)

    def pl(x):
        cl.cloth(x, s["cloth"], c)
        if s.get("pattern"):
            cl.pattern(x, *s["pattern"])
        x.mul(1.03)
    b.lid(pl, weight=0.5, name="armlid")

    def ring(ya, yb, q, name, pt):
        r = Box(p, "Clothes_%sArm", name, b.x0 - q, 0.5 + 0.004, b.z + q, ya, yb, pt, inner=(-0.495, 0.495, 0.495), upper=(b.x0 + 0.008, 0.49, b.z - 0.008), weight=0.9, pair=True)
        r.chart.paint = lambda x: pt(x, r.land, r)
        b.steps.append(("band", (ya, yb), q))
        return r
    if cuff:
        cc = s.get("cuff_color", c)

        def pc(x, L, r=None):
            cl.cloth(x, s["cloth"], cc)
            if s.get("pattern"):
                cl.pattern(x, *s["pattern"])
            for q in (y0 + 0.024, y0 + cuff - 0.024):
                cl.stitch(x, [(-9, q), (9, q)], th, 0.006, 0.040, 0.55)
            a = L.back(-0.30)
            cl.seam(x, [(a, y0), (a, y0 + cuff)], 0.010, dark=0.45)
            if r:
                w.edges(x, r, 1.0, False)
        r = ring(y0 - 0.004, y0 + cuff, 0.010, "cuff", pc)
        w.buttons(r, [-0.22], [y0 + cuff / 2], s.get("buttons", sh(cc, 0.6) if light(cc) > 60 else (74, 70, 66)), 0.024, 0.0, face="back", metal=s["cloth"] == "denim", name="cuffb")
    if s.get("roll_hem"):  # a thick sewn edge, as on the soldier

        def ph(x, L, r=None):
            cl.cloth(x, s["cloth"], sh(c, 1.10))
            if r:
                w.edges(x, r, 1.0, False)
        ring(y0 - 0.006, y0 + 0.072, 0.016, "sleevehem", ph)
    if how in ("rolled",):
        rc = s.get("roll_color", c)

        def pr(x, L, r=None):
            cl.cloth(x, s["cloth"], sh(rc, 1.06))
            if s.get("pattern"):
                cl.pattern(x, *s["pattern"])
            f = Folds(x.L, p.seed + 43)
            f.rings(y0, y0 + 0.2, 3, 0.05, 0.004, 0.7, 12)
            f.paint(x)
            cl.seam(x, [(-9, y0 + 0.095), (9, y0 + 0.095)], 0.008, 0.010, 0.40)
            if r:
                w.edges(x, r, 1.0, False)
        ring(y0 - 0.006, y0 + 0.19, 0.020, "roll", pr)
    return b


def shirt_cuff(p, s, y0=-0.79, y1=-0.70):
    """a strip of shirt that looks out of the jacket sleeve"""
    def pt(x, L):
        cl.cloth(x, s["cloth"], s["color"])
        cl.stitch(x, [(-9, y0 + 0.022), (9, y0 + 0.022)], thread(s["color"]), 0.006, 0.040, 0.5)
    b = Box(p, "Clothes_%sArm", "undercuff", -0.518, 0.5, 0.518, y0, y1, pt, inner=(-0.495, 0.495, 0.495), pair=True, weight=0.8)
    return b


# ================================================================ long garments: one tight shell on the upper part of EACH leg
def coat_legs(p, s, torso, gap):
    y0, c = s["long"], s["color"]
    o = torso.z - 0.5
    th = s.get("thread") or thread(c)
    zb = 0.5 + o
    b = None
    g = 0.5 - gap  # the front edge, in leg space (inner side = +x = the middle line)

    def paint(x, L):
        cl.cloth(x, s["cloth"], c)
        if s.get("pattern"):
            cl.pattern(x, *s["pattern"])
        f = Folds(x.L, p.seed + 81)
        f.drape(y0 + 0.5, 6, 1.0, 0.11, 0.008)
        f.paint(x)
        cl.seam(x, [(L.side(-1), y0), (L.side(-1), 1.05)], 0.009)
        cl.hem(x, y0, None if s["cloth"] == "wool" else th, 0.007, 0.090)
        e = L.front(g)
        d = np.abs(x.A - e)
        x.mul(1 + 0.14 * np.exp(-((d / 0.010) ** 2)))
        if s["cloth"] != "wool":
            cl.stitch(x, [(e + 0.05, y0), (e + 0.05, 1.05)], th, k=0.5)
        cl.edge_wear(x, np.exp(-((d / 0.014) ** 2)), None, 0.30 * s.get("worn", 0.45))
        w.tidy_cloth(x, b, s)
    # columns: back half on the inner side .. outer side .. front. the inside between the legs stays open
    b = Box(p, "Clothes_%sLeg", "coatleg", -0.5 - o * 0.70, 0.5, zb, y0, 1.0, paint, inner=(-0.515, 0.5, 0.518), hole=("front", "inside"), pair=True)
    b.chart.paint = lambda x: paint(x, b.land)
    x0 = b.x0 + b.c
    b.plate("front", [(x0, y0), (g, y0), (g, 1.0), (x0, 1.0)], 0.0, 0.0, edges=[0, 1], sink=o - 0.021)
    return b


def apron(p, s, box, th):
    """bib and skirt of an apron: flat pieces on the front of torso and legs, straps round neck and waist"""
    c = s["color"]

    def pt(x):
        cl.cloth(x, s["cloth"], c)
        f = Folds(None, p.seed + 7)
        f.drape(-0.4, 5, 0.9, 0.10, 0.008, -0.7, 0.7)
        f.paint(x)
        cl.dirt(x, np.full_like(x.A, 0.6), (120, 96, 66), 0.5 * s.get("dirt", 0.4))
    # the box itself is not shown, only its places are used
    p.pieces["Clothes_Torso"]["grids"] = [g for g in p.pieces["Clothes_Torso"]["grids"] if g.chart is not box.chart]
    p.charts.pop(box.chart.name, None)
    q = [(-0.78, -1.0), (0.78, -1.0), (0.78, -0.42), (0.52, -0.30), (0.46, 0.52), (-0.46, 0.52), (-0.52, -0.30), (-0.78, -0.42)]
    box.plate("front", q, 0.0, 0.0, paint=pt, name="bib", sink=0.03)
    ch = box.plate("front", [(-0.56, -0.46), (0.56, -0.46), (0.56, -0.40), (-0.56, -0.40)], 0.010, 0.0, paint=lambda x: (cl.cloth(x, s["cloth"], sh(c, 0.92)), None)[1], name="strap").chart
    for sd in (-1, 1):
        box.plate("front", [(sd * 0.46, 0.44), (sd * 0.38, 0.52), (sd * 0.52, box.y1), (sd * 0.62, box.y1)], 0.004, 0.0, chart=ch, sink=0.03)
    box.plate("back", [(-0.98, -0.47), (0.98, -0.47), (0.98, -0.40), (-0.98, -0.40)], -0.010, 0.0, chart=ch, sink=0.03)
    y0 = s["long"]
    b = Box.__new__(Box)
    b.p, b.piece, b.pair = p, "Clothes_%sLeg", True
    b.x0, b.x1, b.z, b.y0, b.y1, b.c, b.m, b.steps = -0.5, 0.5, box.z, y0, 1.0, 0.0, 0.0, []
    b.plate("front", [(-0.28, y0), (0.5, y0), (0.5, 1.0), (-0.28, 1.0)], 0.0, 0.0, paint=pt, name="skirt", sink=0.02)


# ================================================================ hood that lies behind
def hood_down(p, box, s):
    """a flat pouch on the back and two flat ends over the shoulders"""
    c = s["color"]

    def pt(x):
        cl.cloth(x, s["cloth"], c)
        f = Folds(None, p.seed + 91)
        f.drape(0.6, 4, 0.6, 0.10, 0.010, -0.45, 0.45)
        f.paint(x)
        cl.seam(x, [(0, -3), (0, 3)], 0.010)
        x.mul(1 - 0.22 * smooth(x.B, 0.55, 0.38))
    P = [(-0.60, 1.10), (0.60, 1.10), (0.62, 0.86), (0.50, 0.58), (0.20, 0.36), (-0.20, 0.36), (-0.50, 0.58), (-0.62, 0.86)]
    piece = "HoodDown" if s.get("own_hood") else None
    if piece:
        p.pieces.setdefault(piece, dict(block="Torso", grids=[]))
    box.plate("back", P, 0.085, 0.0, paint=pt, name="hood", sink=0.03, piece=piece)
    ch = p.chart("hoodtop", 1.24, 0.5, lambda x: (cl.cloth(x, s["cloth"], sh(c, 0.92)), None)[1], 0.35)
    z = box.z
    V = [(-0.60, 1.10, z + 0.085), (0.60, 1.10, z + 0.085), (0.66, 1.05, 0.05), (-0.66, 1.05, 0.05), (0.70, box.y1, -0.02), (-0.70, box.y1, -0.02), (0.60, box.y1, z), (-0.60, box.y1, z)]
    T = [(1, 0, 3), (1, 3, 2), (2, 3, 5), (2, 5, 4), (6, 1, 2), (6, 2, 4), (0, 7, 5), (0, 5, 3)]
    UV = [(0.05, 0.05), (0.95, 0.05), (0.95, 0.9), (0.05, 0.9), (0.95, 0.99), (0.05, 0.99), (0.95, 0.03), (0.05, 0.03)]
    V = np.array(V, float)
    T = np.array(T)
    n = np.cross(V[T[:, 1]] - V[T[:, 0]], V[T[:, 2]] - V[T[:, 0]])
    m = V[T].mean(1) - np.array([0, 0.9, 0.2])
    T = np.where(((n * m).sum(1) < 0)[:, None], T[:, ::-1], T)
    box.add(Mesh(V, T, UV, ch, smooth=30), piece)


def strings(p, box, s):
    c = s.get("string", sh(s["color"], 2.1) if light(s["color"]) < 90 else sh(s["color"], 0.6))
    ch = p.chart("string", 0.10, 0.45, lambda x: (cl.plain(x, c, 0.9), x.mul(0.85 + 0.25 * (((x.B + x.A) / 0.02) % 1 > 0.5)))[1], 0.8)
    for sd, l in ((-1, 0.34), (1, 0.29)):
        q = [(sd * (0.17 + 0.012 * t), 0.94 - l * t, -box.z - 0.012) for t in (0, 0.5, 1)]
        box.add(Grid(rope(q, 0.016, 4), ch))
