"""outfits.py: whole garments for the upper body. top(p, spec, layer) knows all names of the README"""
import numpy as np
import cloth as cl
from cloth import Folds, col, smooth, rect
from core import F, Grid, chart_for, arc, normals
from shape import Prof, tube, slab, disc, rope
import wear as w
from wear import sh, light, thread

LINE = lambda *k: k
# every name = a shirt or jacket with these wishes; the person's own words win over them
KIND = {
    "shirt": dict(cloth="cotton", folds=0.8, off=0.045, hem=-0.60, tuck=True, collar="shirt", vee=0.50, yoke=True, pockets=["chest"], close="buttons", cuff=0.13, gather=True, fold="soft"),
    "blouse": dict(cloth="cotton", folds=0.8, off=0.040, hem=-0.60, tuck=True, collar="small", vee=0.58, yoke=False, pockets=[], close="buttons", cuff=0.10, gather=True, fold="soft"),
    "tee": dict(cloth="cotton", off=0.035, hem=-0.62, tuck=True, collar="crew", pockets=[], close=None, sleeves="short", fold="soft"),
    "polo": dict(cloth="cotton", off=0.038, hem=-0.90, tuck=False, collar="polo", vee=0.48, pockets=[], close="polo", sleeves="short", fold="soft"),
    "sweater": dict(cloth="knit", off=0.055, hem=-0.92, tuck=False, collar="crew", pockets=[], close=None, ribs=True, fold="soft"),
    "turtle": dict(cloth="knit", off=0.045, hem=-0.92, tuck=False, collar="turtle", pockets=[], close=None, ribs=True, fold="tight"),
    "hoodie": dict(cloth="cotton", off=0.070, hem=-0.95, tuck=False, collar="hood", pockets=["kangaroo"], close=None, ribs=True, fold="soft", coarse=1.4),
    "track": dict(cloth="nylon", off=0.065, hem=-0.92, tuck=False, collar="stand", open=0.0, vee=0.62, vw=0.20, pockets=["welt"], close="zip", ribs=True, stripes=2, fold="soft"),
    "leather": dict(cloth="leather", off=0.080, hem=-0.98, tuck=False, collar="shirt", open=0.10, vee=0.25, vw=0.26, pockets=["slant"], close="zipopen", panels=True, fold="stiff", thick=0.075),
    "denim": dict(cloth="denim", off=0.070, hem=-0.86, tuck=False, collar="shirt", open=0.12, vee=0.30, vw=0.26, pockets=["flaps", "welt"], close="open", band=0.13, panels=True, yoke=True, cuff=0.13, fold="stiff", thick=0.065),
    "canvas": dict(cloth="canvas", off=0.085, hem=-1.02, tuck=False, collar="up", open=0.10, vee=0.35, vw=0.24, pockets=["patch", "chestflap"], close="zipopen", yoke=True, cuff=0.12, fold="stiff", thick=0.075),
    "parka": dict(cloth="nylon", off=0.095, hem=-1.16, tuck=False, collar="stand", open=0.0, vee=0.70, vw=0.16, pockets=["flap2"], close="stormflap", hooddown=True, yoke=True, fold="soft", thick=0.080, lining=True),
    "blazer": dict(cloth="wool", off=0.070, hem=-1.02, tuck=False, collar="lapel", open=0.06, vee=-0.15, vw=0.25, pockets=["flap2", "breast"], close="twobuttons", fold="coat", thick=0.065),
    "coat": dict(cloth="wool", off=0.105, hem=-1.14, tuck=False, collar="lapel", open=0.17, vee=0.05, vw=0.30, pockets=["flap2"], close="coat", long=-0.55, fold="coat", thick=0.085, lining=True),
    "cardigan": dict(cloth="knit", off=0.075, hem=-1.02, tuck=False, collar="none", open=0.07, vee=0.10, vw=0.24, pockets=["patch"], close="cardigan", ribs=True, fold="soft", thick=0.065, edge=True),
    "waistcoat": dict(cloth="wool", off=0.080, hem=-0.80, tuck=False, collar="none", open=0.012, vee=0.02, vw=0.27, pockets=["welt2"], close="waistcoat", sleeves="none", fold="tight", backcloth="satin", points=0.13),
    "canvasvest": dict(cloth="canvas", off=0.090, hem=-0.92, tuck=False, collar="low", open=0.16, vee=0.35, vw=0.26, pockets=["patch", "chestflap"], close="zipopen", sleeves="none", yoke=True, fold="stiff"),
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


def front_need(spec):
    """how far one can see under it: (half width at the bottom, bottom)"""
    if spec.get("open") is None and "vee" not in spec:
        return None
    o = spec.get("open") or 0.0
    return (max(o, 0.0) + 0.22 if o > 0.03 else 0.0, o)


def top(p, spec, layers):
    """layers = what he wears under it, from outside to inside"""
    s = spec
    kind = s["type"]
    off = s["off"]
    y0 = s["hem"]
    prof = p.body.grow(off)
    k = dict(prof.k)
    y = prof.y
    if s["tuck"]:  # cloth that falls over the belt
        k["hx"] = k["hx"] + np.interp(y, [-0.8, -0.5, 0.0], [0.0, 0.018, 0])
        k["hz"] = k["hz"] + np.interp(y, [-0.8, -0.5, 0.0], [0.0, 0.030, 0])
    if s.get("ribs") and not s.get("edge"):
        k["hx"] = k["hx"] + np.interp(y, [-0.8, -0.5, 0.1], [0.0, 0.028, 0])
        k["hz"] = k["hz"] + np.interp(y, [-0.8, -0.5, 0.1], [0.0, 0.040, 0])
    if y0 < -0.95:
        k["hx"] = k["hx"] + np.interp(y, [-1.05, -0.3], [0.030, 0])
        k["hz"] = k["hz"] + np.interp(y, [-1.05, -0.3], [0.045, 0])
    prof = Prof(y, **k)
    gap = None
    vee, vw, o = s.get("vee"), s.get("vw", 0.27), s.get("open") or 0.0
    if vee is not None:
        gap = lambda q: float(o + np.interp(q, [vee, vee + 0.12, 0.95], [0, (vw - o) * 0.28, max(vw - o, 0)]))
    land = [None]
    f0 = p.seed + 11
    c, th = s["color"], s.get("thread") or thread(s["color"])
    band = s.get("band", 0)

    F_ = {}

    def paint(x, L):
        cl.cloth(x, s["cloth"], c)
        if s.get("backcloth") == "satin":  # the back of a waistcoat is lining cloth
            bk = smooth(L.side(1) - np.abs(x.A) if L.open else np.abs(x.A) - L.q, -0.01, 0.01)
            x.tint(bk, col(sh(c, 1.25)) * (0.92 + 0.16 * x.noise(5, 6, 2))[..., None], 0.8)
            x.r -= 0.42 * bk
        if s.get("pattern"):
            cl.pattern(x, *s["pattern"])
        if s.get("chestcolor"):  # upper half in another colour
            m = smooth(x.Y, 0.30, 0.31)
            x.tint(m, col(s["chestcolor"]) * (x.c.mean(2, keepdims=True) / max(0.02, float(x.c.mean()))))
        F_["f"].paint(x)
        w.seams_torso(x, L, y0 - 0.1, s.get("yoke", False))
        fr = L.front
        if s.get("panels"):
            for sd in (-1, 1):
                cl.seam(x, [(fr(sd * 0.50), 0.45), (fr(sd * 0.36), y0)], 0.012)
                cl.stitch(x, [(fr(sd * 0.50) + 0.026, 0.45), (fr(sd * 0.36) + 0.026, y0)], th)
                cl.seam(x, [(L.back(sd * 0.55), 0.62), (L.back(sd * 0.40), y0)], 0.012)
                cl.stitch(x, [(L.back(sd * 0.55) + 0.026, 0.62), (L.back(sd * 0.40) + 0.026, y0)], th)
                cl.seam(x, [(fr(sd * 0.96), 0.46), (fr(sd * 0.20 if L.open else sd * 0.0), 0.46)], 0.012)
        elif y0 < -0.95 and s["cloth"] != "nylon":  # shaped back
            for sd in (-1, 1):
                cl.seam(x, [(L.back(sd * 0.62), 0.80), (L.back(sd * 0.40), 0.2), (L.back(sd * 0.40), y0 - 0.2)], 0.008, dark=0.28)
            cl.seam(x, [(L.back(0.0), 0.95), (L.back(0.0), y0 - 0.2)], 0.009, dark=0.32)
        P_ = s.get("pockets", [])
        for sd in (-1, 1):
            if "chest" in P_ and sd == -1:
                a, b, t = fr(-0.36), fr(-0.74), 0.42
                cl.patch(x, [(a, t), (a, t - 0.32), ((a + b) / 2, t - 0.39), (b, t - 0.32), (b, t), (a, t)], 0.013, th, 0.30)
                cl.stitch(x, [(a, t - 0.06), (b, t - 0.06)], th)
            if "patch" in P_:
                a, b = fr(sd * (0.30 if L.open else 0.22)), fr(sd * 0.84)
                t = -0.36
                q = rect(min(a, b), max(y0 + 0.08, t - 0.46), max(a, b), t)
                cl.patch(x, q, 0.026, th, 0.42, 1.03)
                cl.stitch(x, [(a, t - 0.07), (b, t - 0.07)], th)
            if "welt" in P_ or "slant" in P_:
                sl = "slant" in P_
                a, b = (fr(sd * 0.52), -0.42), (fr(sd * 0.74), -0.76 if y0 < -0.85 else -0.66)
                e = np.array(b) - np.array(a)
                n = np.array([-e[1], e[0]]) / np.linalg.norm(e) * 0.030
                q = [tuple(np.array(a) + n), tuple(np.array(b) + n), tuple(np.array(b) - n), tuple(np.array(a) - n)]
                cl.patch(x, q + [q[0]], 0.014, th, 0.45)
                if sl:
                    zipper(x, a, b)
                else:
                    cl.seam(x, [a, b], 0.012, 0.008, 0.6)
            if "welt2" in P_:
                for t, a, b in ((-0.42, 0.34, 0.70), (0.22, 0.42, 0.70) if sd == -1 else (-0.42, 0.34, 0.70)):
                    q = [(fr(sd * a), t - 0.035), (fr(sd * b), t + 0.005), (fr(sd * b), t + 0.065), (fr(sd * a), t + 0.025), (fr(sd * a), t - 0.035)]
                    cl.patch(x, q, 0.012, None, 0.5)
            if "breast" in P_ and sd == -1:
                a, b = fr(-0.42), fr(-0.76)
                cl.patch(x, [(a, 0.30), (b, 0.335), (b, 0.40), (a, 0.365), (a, 0.30)], 0.010, None, 0.45)
        if "kangaroo" in P_:
            q = [(-0.52, y0 + 0.17), (0.52, y0 + 0.17), (0.52, -0.55), (0.34, -0.26), (-0.34, -0.26), (-0.52, -0.55), (-0.52, y0 + 0.17)]
            cl.patch(x, q, 0.030, th, 0.42)
        if s.get("long"):
            pass
        elif band:
            cl.hem(x, y0, th, 0.018, band)
        elif s.get("ribs"):
            m = smooth(x.B, y0 - 0.2, y0 - 0.19) * (1 - smooth(x.B, y0 + 0.13, y0 + 0.14))
            q = x.A / 0.05
            t = np.abs(q - np.floor(q) - 0.5) * 2
            x.z = x.z * (1 - m * 0.6) + m * (np.sqrt(t) * 0.014 - 0.006)
            x.mul(1 - m * 0.42 * (1 - t))
            cl.seam(x, [(-x.L / 2, y0 + 0.135), (x.L / 2, y0 + 0.135)], 0.010)
        else:
            cl.hem(x, y0, th if s["cloth"] not in ("wool",) else None, 0.013, 0.075)
        if s.get("stripes_body"):
            pass
        if L.open:
            for sd in (-1, 1):
                e = sd * (x.L / 2 - 0.045)
                cl.edge_wear(x, np.exp(-(((x.A - e) / 0.022) ** 2)), None, 0.45 * s.get("worn", 0.45))
                if s["cloth"] != "wool" or kind == "coat":
                    cl.stitch(x, [(e - sd * 0.06, y0), (e - sd * 0.06, 1.0)], th, k=0.5)
                if kind == "cardigan":
                    m = smooth(sd * x.A, sd * e - 0.12, sd * e - 0.115)
                    q = x.B / 0.05
                    t = np.abs(q - np.floor(q) - 0.5) * 2
                    x.z = x.z * (1 - 0.7 * m) + m * np.sqrt(t) * 0.012
                    x.mul(1 - m * 0.35 * (1 - t))
        w.finish_cloth(x, p, L, s, y0)
    # folds need the landmarks, the shell needs the folds: measure first
    q0 = prof.at(0.0)
    from shape import ring
    P0 = ring(q0["hx"], q0["hz"], q0["r"], gap=gap(0.0) if gap else None)
    Lw = float(np.linalg.norm(np.diff(P0, axis=0), axis=1).sum())
    ld = w.Land(q0, Lw, gap is not None, 0.045, gap(0.0) if gap else 0.0)
    F_["f"] = w.torso_folds(p, ld, s.get("fold"), f0, y0)
    if gap:
        F_["f"].wrap = None
    g, L = w.shell(p, "top_" + kind, prof, y0, gap, None, F_["f"], paint, 1.0, neck=0.0, hem_in=0.06 if y0 < -0.95 else 0.05, lining=bool(s.get("lining")), fold_k=s.get("folds", 1.0), points=s.get("points", 0.0), dive=bool(s.get("long")))
    # ---------------------------------------------------------------- closing in front
    cz = s.get("close")
    bc = s.get("buttons", (222, 214, 198) if light(c) < 120 else sh(c, 0.62))
    vb = vee if vee is not None else 0.9
    if cz in ("buttons", "polo"):
        def pb(x):
            cl.cloth(x, s["cloth"], c)
            if s.get("pattern"):
                cl.pattern(x, *s["pattern"])
            for sd in (-1, 1):
                cl.stitch(x, [(sd * (x.chart.w / 2 - 0.045), 0), (sd * (x.chart.w / 2 - 0.045), 3)], th, k=0.6)
            cl.edge_wear(x, smooth(np.abs(x.A), x.chart.w / 2 - 0.05, x.chart.w / 2 - 0.03), None, 0.4 * s.get("worn", 0.45))
            cl.dirt(x, np.full_like(x.A, 0.3), k=0.4 * s.get("dirt", 0.3))
        ylow = y0 + 0.02 if cz == "buttons" else vb - 0.10
        w.strip(p, prof, 0.0, ylow, vb + 0.03, 0.135, pb, 0.014, 0.0, n=6, name="placket")
        ys = np.arange(vb - 0.02, ylow + 0.05, -0.235)
        w.buttons(p, prof, [0.0], ys, bc, 0.030, 0.016)
    if cz in ("zip", "stormflap"):
        def pz(x):
            if cz == "zip":
                cl.cloth(x, s["cloth"], sh(c, 0.8))
                zipper(x, (0, 0), (0, x.chart.h))
            else:
                cl.cloth(x, s["cloth"], c)
                for sd in (-1, 1):
                    cl.stitch(x, [(sd * (x.chart.w / 2 - 0.045), 0), (sd * (x.chart.w / 2 - 0.045), 3)], th, k=0.6)
                cl.dirt(x, np.full_like(x.A, 0.4), k=0.4 * s.get("dirt", 0.3))
        w.strip(p, prof, 0.0, y0 + 0.02, vb + 0.02, 0.09 if cz == "zip" else 0.17, pz, 0.012 if cz == "zip" else 0.030, 0.0, n=6, name="zip")
        if cz == "stormflap":
            w.buttons(p, prof, [0.045], np.arange(vb - 0.1, y0 + 0.1, -0.34), sh(c, 0.5), 0.030, 0.032, metal=False)
    if cz == "zipopen":
        def pzo(x):
            x.c[...] = col(sh(c, 0.55))
            zipper(x, (0, 0), (0, x.chart.h))
        for sd in (-1, 1):
            ys = np.linspace(y0 + 0.03, vb + 0.10, 6)
            tp = np.stack([[prof.front(sd * (gap(q) + 0.004) + d, q, 0.012) for q in ys] for d in (0.030, -0.030)])
            g_ = Grid(slab(tp, 0.012, 0.05), p.chart("zipopen", 0.09, float(ys[-1] - ys[0]) + 0.1, pzo, 0.9))
            p.add("Clothes_Torso", g_)
    if cz in ("open", "coat", "cardigan", "waistcoat", "twobuttons"):
        rb = 0.040 if cz in ("coat",) else 0.028
        bx, ys = {"open": ([-(o + 0.05)], np.arange(0.22, y0 + 0.1, -0.24)), "coat": ([-(o + 0.13)], [-0.02, -0.36, -0.70]), "cardigan": ([-(o + 0.055)], np.arange(0.02, y0 + 0.08, -0.24)),
                  "waistcoat": ([-0.045], np.arange(-0.04, y0 + 0.10, -0.165)), "twobuttons": ([-(o + 0.07)], [-0.22, -0.50])}[cz]
        metal = cz == "open"
        w.buttons(p, prof, bx, ys, s.get("buttons", (150, 122, 78) if metal else sh(c, 0.5) if light(c) > 60 else (58, 54, 50)), rb, 0.004, metal=metal)
    # pockets as real pieces
    P_ = s.get("pockets", [])
    if "flap2" in P_:
        w.flap(p, prof, 0.60 if p.woman is False else 0.55, -0.52, 0.44 if not p.woman else 0.36, 0.15, w.flap_paint(s), tilt=0.06)
    if "flaps" in P_ or "chestflap" in P_:
        w.flap(p, prof, 0.60 if o else 0.52, 0.42, 0.36, 0.14, w.flap_paint(s, s.get("buttons", (150, 122, 78))), name="flapc")
    # ---------------------------------------------------------------- neck
    co = s["collar"]
    cs = dict(s, color=s.get("collar_color", c))
    if s.get("collar_cloth"):
        cs["cloth"] = s["collar_cloth"]
    pc = w.paint_collar(cs)
    if co == "shirt":
        a0 = 0.40 if vee is not None and vee < 0.8 else 0.16
        w.collar_shirt(p, cs, a0, 1.0 if kind == "shirt" else 1.15, 0.13, 0.0, pc, "collar", off=(off - 0.045) * 0.9, point=0.02 if kind != "shirt" else 0.0)
    elif co == "small":
        w.collar_shirt(p, cs, 0.34, 0.80, 0.05, -0.01, pc, "collar")
    elif co == "polo":
        w.collar_shirt(p, cs, 0.26, 0.82, 0.04, -0.01, pc, "collar")
    elif co == "up":  # stands up against the cold
        w.collar_ring(p, cs, 0.24, 0.035, 0.42, 0.055, "collar", pc, flare=0.060, lean=0.06)
    elif co in ("stand", "low"):
        w.collar_ring(p, cs, 0.17 if co == "stand" else 0.09, 0.020, 0.24 if o < 0.05 else 0.42, 0.05, "collar", pc, flare=0.025, lean=0.05)
    elif co == "crew":
        w.collar_ring(p, cs, 0.030, 0.012, 0, 0.040, "crew", lambda x: w.rib(x, cs), base=1.03)
    elif co == "turtle":
        w.turtle(p, cs)
    elif co == "lapel":
        w.lapels(p, prof, cs, (vee if vee is not None else 0) - 0.02, gap, 0.30 if kind == "coat" else 0.25, h=0.034)
        w.collar_shirt(p, cs, 0.52, 1.18 if kind == "coat" else 1.0, 0.09, 0.0, pc, "collar", off=(off - 0.03) * 0.8, weight=0.9)
    elif co == "hood":
        hood_down(p, cs)
        w.collar_ring(p, cs, 0.055, 0.004, 0, 0.040, "crew", lambda x: w.rib(x, cs), base=1.02)
        strings(p, prof, s)
    if s.get("hooddown"):
        hood_down(p, cs, 0.9)
    # ---------------------------------------------------------------- arms
    def extra(x, ya, t):
        if s.get("stripes"):
            out = x.L * 0.25
            for i in range(s["stripes"]):
                a = out + (i - (s["stripes"] - 1) / 2) * 0.10
                m = smooth(0.026 - np.abs(x.A - a), -0.003, 0.003)
                x.tint(m, col(s.get("stripe_color", (176, 178, 176))) * (0.9 + 0.2 * x.noise(6, 3))[..., None], 0.9)
                x.z += m * 0.003
        if s.get("ribs"):
            m = 1 - smooth(x.B, ya + 0.12, ya + 0.13)
            q = x.A / 0.05
            q = np.abs(q - np.floor(q) - 0.5) * 2
            x.z = x.z * (1 - m * 0.6) + m * np.sqrt(q) * 0.012
            x.mul(1 - m * 0.42 * (1 - q))
    if s.get("sleeves", "long") != "none":
        w.sleeves(p, s, extra)
    if s.get("long"):
        q = prof.at(-1.0)
        p.coat_ring, p.coat_gap = (q["hx"], q["hz"], q["hz"]), gap(-1.0) if gap else 0.02
        w.coat_legs(p, s, s["long"])
    return prof, gap


def zipper(x, a, b, c=(150, 146, 136)):
    d, s_, side = x.path([a, b], 0.06)
    tape = smooth(0.030 - d, -0.003, 0.003)
    x.mul(1 - 0.35 * tape)
    t = ((s_ / 0.022) + 0.5 * (side > 0)) % 1
    m = smooth(0.013 - d, -0.002, 0.003) * (np.abs(t - 0.5) < 0.30)
    x.tint(m, col(c), 0.9)
    x.z += m * 0.008 - tape * 0.004
    x.r = x.r * (1 - m) + 0.35 * m


def hood_down(p, s, k=1.0):
    """the hood lies behind the neck in two soft rolls"""
    n = 17
    a = np.linspace(-2.25, 2.25, n)  # 0 = behind
    f = np.abs(a) / 2.25
    d = p.lift
    m = 12
    t = np.linspace(-np.pi, np.pi, m + 1)
    cy = 1.06 - 0.16 * (1 - f) ** 1.2 + d
    r = np.interp(f, [0, 0.45, 0.8, 1], [0.60, 0.61, 0.62, 0.60])
    rx = np.interp(f, [0, 0.5, 0.85, 1.0], [0.175, 0.145, 0.085, 0.012]) * k
    ry = np.interp(f, [0, 0.5, 0.85, 1.0], [0.27, 0.19, 0.10, 0.012]) * k
    c = np.stack([np.sin(a) * r, cy, np.cos(a) * r * 0.93], 1)
    nrm = np.stack([np.sin(a), 0 * a, np.cos(a)], 1)
    lump = 1 + 0.10 * np.sin(t * 3 + 1.0)[None] * (1 - f)[:, None]
    P = c[:, None] + (rx[:, None] * np.cos(t)[None] * lump)[..., None] * nrm[:, None] + (ry[:, None] * np.sin(t)[None] * lump)[..., None] * np.array([0, 1.0, 0])
    P[:, :, 1] -= (0.16 * (1 - f) ** 2)[:, None] * np.clip(np.cos(t), 0, 1)[None]

    def paint(x):
        cl.cloth(x, s["cloth"], s["color"])
        fo = Folds(None, p.seed + 91)
        fo.fan(-0.5, x.chart.h * 0.5, 5, 10, 24, 0.9, 0.05, 0.020, 0.3, 0.4)
        fo.fan(0.5, x.chart.h * 0.5, 5, -10, 24, 0.9, 0.05, 0.020, 0.3, 0.4)
        fo.paint(x)
        cl.seam(x, [(0, 0), (0, 5)], 0.012)
        cl.crest_wear(x, 0.3)
        up = x.N[..., 1]
        x.mul(0.72 + 0.34 * smooth(up, -0.7, 0.5))
    p.add("Clothes_Torso", chart_for("hood", P, paint, 0.75))


def strings(p, prof, s):
    ch = p.chart("string", 0.10, 0.45, lambda x: (cl.plain(x, s.get("string", sh(s["color"], 2.1) if light(s["color"]) < 90 else sh(s["color"], 0.6)), 0.9), x.mul(0.85 + 0.25 * (((x.B + x.A) / 0.02) % 1 > 0.5)))[1], 0.8)
    for sd, l in ((-1, 0.36), (1, 0.31)):
        q = [prof.front(sd * (0.17 + 0.02 * t), 0.90 - l * t, 0.018 + 0.012 * np.sin(t * 3)) for t in np.linspace(0, 1, 5)]
        p.add("Clothes_Torso", Grid(rope(q, 0.017, 5), ch))
