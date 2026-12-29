"""heads.py: hair, hats, glasses. HEAD space: 0 = middle of the round R6 head (radius .601, straight wall up to y .30, top .60), front = -z"""
import numpy as np
import cloth as cl
from cloth import Folds, col, smooth
from core import F, Grid, chart_for, arc, normals
from shape import rope, ball, slab
from wear import sh, light, thread

# the line from the neck up to the top of the head: radius, height
MER = np.array([(0.30, -0.601), (0.416, -0.578), (0.513, -0.513), (0.578, -0.416), (0.601, -0.301), (0.601, 0.301), (0.578, 0.416), (0.513, 0.513), (0.416, 0.578), (0.300, 0.601), (0.0, 0.606)])
MS = np.concatenate([[0], np.cumsum(np.linalg.norm(np.diff(MER, axis=0), axis=1))])


def mer(s):
    """point and outside direction on that line"""
    r, y = np.interp(s, MS, MER[:, 0]), np.interp(s, MS, MER[:, 1])
    e = 0.05
    dr, dy = np.interp(s + e, MS, MER[:, 0]) - np.interp(s - e, MS, MER[:, 0]), np.interp(s + e, MS, MER[:, 1]) - np.interp(s - e, MS, MER[:, 1])
    L = np.maximum(np.hypot(dr, dy), 1e-6)
    return r, y, dy / L, -dr / L


def s_of(y):
    return np.interp(y, MER[4:, 1], MS[4:])


def noise1(s, seed):
    t = np.random.default_rng(seed).random(4096).astype(F)
    i = np.floor(s).astype(np.int64)
    f = (s - i).astype(F)
    f = f * f * (3 - 2 * f)
    return t[i & 4095] * (1 - f) + t[(i + 1) & 4095] * f


def strands(x, q, c, seed=0, gloss=0.5, clump=1.0, grey=0.0, hl=0.55):
    """hair: q = number of the strand (runs across the hair). colour, height and the soft light band over the head"""
    n = x.noise(1.6, seed + 3, 2)
    q = q + (n - 0.5) * 0.12
    big, mid, fine = noise1(q * 11, seed), noise1(q * 34, seed + 1), noise1(q * 105, seed + 2)
    x.c[...] = col(c)
    v = 0.40 * big + 0.36 * mid + 0.24 * fine
    k = 0.60 if sum(c) > 260 else 1.0  # grey hair has softer lines
    x.mul(1 - 0.48 * k + 0.98 * k * v)
    x.z += (np.abs(big - 0.5) * 0.030 + mid * 0.016 + fine * 0.005) * clump
    up = x.N[..., 1]
    band = np.exp(-(((up - hl) / 0.17) ** 2)) * (0.35 + 1.0 * mid) * (0.6 + 0.7 * fine)
    x.tint(band * 0.34 * gloss, np.clip(col(c) * 1.6 + 0.16, 0, 1), 1)
    if grey:
        g = noise1(q * 80, seed + 9)
        x.tint(smooth(g, 1 - grey, 1 - grey + 0.15), col((168, 164, 158)), 0.75)
    x.r[...] = 0.62 - 0.12 * gloss + 0.12 * (1 - v)
    x.shade = 0.9


def shaved(p, spec, h):
    """a shadow of hair: a skin 0.005 over the head, its corners stand exactly over the corners of the head"""
    a = np.radians(np.arange(-185, 176, 10.0))
    ab = np.abs((a + np.pi) % (2 * np.pi) - np.pi)
    rim = np.interp(ab, RIM_A, h["rim"])
    rows = []
    for y in (None, 0.301, 0.416, 0.513, 0.578, 0.601, 0.6015):
        q = rim if y is None else np.maximum(rim, y)
        r = np.interp(q, MER[4:, 1], MER[4:, 0]) if y != 0.6015 else 0 * a
        o = 0.001 if y is None else 0.0055
        k = np.clip((q - 0.28) / 0.32, 0, 1)  # from outwards to upwards
        rows.append(np.stack([-np.sin(a) * (r + o * (1 - k)), q + o * k, -np.cos(a) * (r + o * (1 - k))], 1))
    P = np.stack(rows, 1)
    c, skin = spec.get("color", (30, 25, 24)), p.skin

    def paint(x):
        n = x.noise(30, spec.get("seed", p.seed))
        x.c[...] = col(skin) * 0.40 + col(c) * 0.60
        x.mul(0.92 + 0.16 * n)
        x.tint(1 - smooth(x.B, 0.0, 0.045), col(skin), 0.8)
        x.r[...] = 0.6
    p.add("Hair", chart_for("shaved", P, paint, 0.6))


HAIR = {
    # front, temple, side burn, side, behind the ear, neck: height of the hair line at the angles RIM_A
    "short": dict(rim=[0.372, 0.425, 0.30, -0.06, -0.02, -0.22, -0.30], th=[0.055, 0.042, 0.032], top=0.085, jag=0.034, whorl=(0.05, 0.16), fade=0.55, tuft=0.024),
    "crop": dict(rim=[0.392, 0.440, 0.32, -0.02, 0.00, -0.18, -0.27], th=[0.030, 0.022, 0.018], top=0.032, jag=0.018, whorl=(0, 0.16), fade=0.8),
    "combed": dict(rim=[0.392, 0.435, 0.30, -0.04, -0.03, -0.24, -0.33], th=[0.105, 0.060, 0.034], top=0.100, jag=0.022, back=True),
    "tied": dict(rim=[0.392, 0.345, 0.27, 0.02, -0.02, -0.24, -0.33], th=[0.060, 0.052, 0.042], top=0.095, jag=0.016, back=True),
    "long": dict(rim=[0.415, 0.425, 0.28, -0.78, -0.86, -0.92, -0.95], th=[0.060, 0.055, 0.050], top=0.095, jag=0.045, whorl=(0.0, -0.05)),
    "bob": dict(rim=[0.375, 0.300, 0.16, -0.36, -0.43, -0.47, -0.49], th=[0.062, 0.058, 0.052], top=0.090, jag=0.016, whorl=(0.14, 0.02)),
    "pixie": dict(sweep=0.085, rim=[0.352, 0.345, 0.22, -0.10, -0.06, -0.26, -0.34], th=[0.070, 0.058, 0.044], top=0.095, jag=0.050, whorl=(0.16, 0.10), tuft=0.020),
    "curls": dict(rim=[0.380, 0.400, 0.28, -0.02, -0.04, -0.26, -0.34], th=[0.110, 0.100, 0.090], top=0.125, jag=0.040, whorl=(0, 0.1), tuft=0.045, curl=True),
    "shaved": dict(rim=[0.405, 0.450, 0.34, -0.04, 0.00, -0.18, -0.28], th=[0.006, 0.006, 0.006], top=0.007, jag=0.004, whorl=(0, 0.16), shaved=True),
    "thin": dict(rim=[0.470, 0.500, 0.30, -0.04, -0.03, -0.24, -0.32], th=[0.022, 0.030, 0.036], top=0.022, jag=0.014, whorl=(0.30, -0.30), scalp=True),
    "ring": dict(rim=[9, 9, 9, 0.0, -0.05, -0.24, -0.30], th=[0.03, 0.036, 0.042], top=0.012, jag=0.02, whorl=(0, 0.1), fade=0.45),
}
RIM_A = [0, 0.55, 0.92, 1.22, 1.72, 2.3, np.pi]


def hair(p, spec):
    """style: short crop combed tied (tail or bun) long bob pixie curls thin ring shaved bald. color, grey 0..1, temples 0..1 (grey at the temples), seed, volume, part (x of the parting), loose (single strands), under_hat (lower crown)"""
    st = spec.get("style", "short")
    if st == "bald":
        return
    if st == "roblox":  # a real hair of the Roblox catalogue (asset, scale, at): the build step puts it on, blend.catalogue_hair shows it
        p.catalogue_hair = spec
        return
    h = dict(HAIR[st], **spec.get("shape", {}))  # shape = single numbers of the table, for one person
    if h.get("shaved"):
        return shaved(p, spec, h)
    c = spec.get("color", (40, 32, 28))
    seed = spec.get("seed", p.seed)
    g = np.random.default_rng(seed)
    hat = spec.get("under_hat", (p.d.get("hat") or {}).get("type", "hood") != "hood")
    n, m = (26, 7) if not hat else (22, 4)
    a = np.linspace(-np.pi, np.pi, n + 1)
    j = np.convolve(np.pad(g.uniform(-1, 1, n), 2, mode="wrap"), [0.15, 0.7, 0.15], "same")[2:-2]
    j = np.append(j, j[0]) * h["jag"]
    if h.get("sweep"):  # the fringe falls to one side: long over one brow, short over the other
        j = j + h["sweep"] * np.sin(np.clip(a / 1.1, -1, 1) * np.pi / 2) * np.exp(-((a / 1.05) ** 4))
    vol = spec.get("volume", 1.0)
    if st == "ring":
        keep = np.abs(a) > 1.02
    rim = np.interp(np.abs(a), RIM_A, h["rim"]) if st != "ring" else np.interp(np.abs(a), [1.0, 1.10, 1.25, 1.72, 2.3, np.pi], [-0.06, -0.10, -0.06, -0.05, -0.24, -0.30])
    ab = np.abs(a)
    f = np.linspace(0, 1, m) ** 0.9
    ytop = None
    if st == "ring":
        s1 = s_of(np.interp(ab, [1.0, 1.25, 1.6, np.pi], [0.22, 0.30, 0.36, 0.40]))
    elif hat:
        s1 = np.full(n + 1, s_of(0.40))
        rim = np.minimum(rim, 0.36)
    else:
        s1 = np.full(n + 1, MS[-1])
    low = np.minimum(rim + j, 0.55)
    long_ = st in ("long", "bob")
    base = np.maximum(low, -0.36)
    s0 = s_of(base)
    S = s0[:, None] + (s1 - s0)[:, None] * f[None]
    r, y, nr, ny = mer(S)
    fr = np.interp(ab, [0, 0.9, 1.6, np.pi], [1, 0.55, 0, 0])[:, None]
    side = np.interp(ab, [0, 1.0, 1.7, np.pi], [h["th"][1], h["th"][1], h["th"][2], h["th"][2] * 1.25])[:, None]
    th = side * (1 - fr) + h["th"][0] * fr
    th = th * (1 - f[None] ** 2) + h["top"] * f[None] ** 2
    if h.get("back"):  # lifts a little above the forehead, then lies back
        th = th + 0.030 * fr * np.exp(-(((f[None] - 0.22) / 0.16) ** 2)) * (1 if st == "combed" else 0.35)
    th = th * vol + (0.010 * np.sin(a * 5 + seed) + 0.006 * np.sin(a * 11 + 1))[:, None] * (1 - f[None]) * np.sin(np.pi * np.clip(f, 0, 1))[None]
    if h.get("tuft"):  # small tufts, so it is not a helmet
        tj = g.uniform(-1, 1, (n + 1, m))
        tj[-1] = tj[0]
        th = th + h["tuft"] * tj * np.interp(f, [0, 0.2, 0.75, 1], [0.3, 0.8, 1.0, 0.0])[None] * np.interp(ab, [0, 1.0, 1.6, np.pi], [1.0, 0.8, 0.35, 0.35])[:, None]
    if hat:
        th = np.minimum(th, 0.036)
    th[:, 0] = np.minimum(th[:, 0], 0.020)
    if st == "ring":
        th[:, -1] = 0.004
    R, Yh = r + nr * th, y + ny * th
    P = np.stack([-np.sin(a)[:, None] * R, Yh, -np.cos(a)[:, None] * R], 2)
    rows = [P[:, k] for k in range(m)]
    if long_:  # falls down to the shoulders, a little inward at the ends
        drop = (base - low)[:, None]
        q = np.array([1.0, 0.66, 0.33])
        wv = 0.018 * np.sin(q[None] * 7 + a[:, None] * 3) * (1 if st == "long" else 0.3)
        Rl = 0.665 + (0.045 if st == "long" else 0.018) * np.sin(np.pi * (1 - q))[None] + wv - 0.04 * (q[None] ** 3)
        Pl = np.stack([-np.sin(a)[:, None] * Rl, base[:, None] - drop * q[None], -np.cos(a)[:, None] * Rl + 0.03], 2)
        inside = Pl[:, 0] * [0.90, 1, 0.90]
        bend = P[:, 0].copy()
        rows = [Pl[:, 0]] + [np.where((drop > 0.02), Pl[:, k], P[:, 0]) for k in (0, 1, 2)][1:] + rows
        rows[0] = np.where(drop > 0.02, Pl[:, 0], P[:, 0])
    in_ = np.stack([-np.sin(a) * 0.585, rows[0][:, 1] - 0.004, -np.cos(a) * 0.585], 1)
    if long_:
        in_ = rows[0] * [0.93, 1, 0.93]
    rows = [in_] + rows
    P = np.stack(rows, 1)
    if st == "ring":
        i = np.flatnonzero(~keep)
        i0, i1 = i[0], i[-1]
        P = np.concatenate([P[i1 + 0 : -1], P[: i0 + 1]])  # from his left temple behind to the right
        P[0] *= [0.985, 1, 0.985]
        P[-1] *= [0.985, 1, 0.985]
    skin = p.skin

    def paint(x):
        if h.get("back"):  # all strands run from the forehead to the knot
            A0, B0 = np.array([0, 0.22, -0.60]), np.array([0, spec.get("knot", 0.02), 0.62])
            ax = (B0 - A0) / np.linalg.norm(B0 - A0)
            e1 = np.array([1.0, 0, 0])
            e2 = np.cross(ax, e1)
            D = x.P - A0.astype(F)
            q = np.arctan2(D @ e1.astype(F), D @ e2.astype(F)) * 0.62
        else:
            wx, wz = h["whorl"]
            q = np.arctan2(x.X - wx, -(x.Z - wz)) * 0.60
        if h.get("curl"):  # small curls instead of strands
            n = x.noise(9, seed, 2)
            k = np.abs(np.sin(n * 26 + x.noise(4, seed + 1) * 9))
            x.c[...] = col(c)
            x.mul(0.55 + 0.75 * k)
            x.z += k * 0.018
            x.tint(np.exp(-(((x.N[..., 1] - 0.55) / 0.2) ** 2)) * k, np.clip(col(c) * 1.6 + 0.12, 0, 1), 0.25)
            x.r[...] = 0.62
            x.shade = 0.9
        else:
            strands(x, q + 8, c, seed, spec.get("gloss", 0.5), 1.0 if st != "crop" else 0.4, spec.get("grey", 0))
        if spec.get("temples"):  # grey comes at the temples first
            an = np.abs(np.arctan2(x.X, -x.Z))
            m_ = np.exp(-(((an - 1.05) / 0.42) ** 2)) * (1 - smooth(x.Y, 0.18, 0.46)) * (0.35 + 0.9 * noise1(q * 60 + 9, seed + 6))
            x.tint(m_, col((158, 153, 146)), spec["temples"])
        if h.get("scalp"):  # thin hair combed over: skin between the strands
            m_ = smooth(x.Y, 0.36, 0.50) * smooth(noise1(q * 46 + 20, seed + 7), 0.42, 0.62)
            x.tint(m_, col(skin) * 0.92, 0.85)
            x.z -= m_ * 0.010
        rimd = x.B
        if h.get("fade") or st in ("short", "ring"):
            k = h.get("fade", 0.35)
            sd = smooth(np.abs(np.arctan2(x.X, -x.Z)), 0.75, 1.15)
            n_ = noise1(q * 60 + 50, seed + 4)
            m_ = (1 - smooth(x.Y, -0.32, 0.20 + 0.10 * n_)) * sd * k
            x.tint(m_ * (0.55 + 0.5 * n_), col(skin) * 0.80, 0.72)
        x.mul(0.70 + 0.30 * smooth(rimd, 0.02, 0.14))
        if spec.get("part") is not None and not hat:  # a parting
            d = np.abs(x.X - spec["part"] - 0.02 * np.sin(x.Z * 9))
            m_ = np.exp(-((d / 0.012) ** 2)) * (x.Y > 0.40) * smooth(-x.Z, -0.20, 0.0)
            x.tint(m_, col(skin) * 0.75, 0.7)
            x.z -= m_ * 0.012
    p.add("Hair", chart_for("hair", P, paint, 0.80))
    if long_:
        I = (P[:, 1:5] * [0.93, 1, 0.93])[::-1]
        p.add("Hair", Grid(I, p.chart("hairin", 0.3, 0.3, lambda x: cl.plain(x, sh(c, 0.35)), 0.5)))
    if st == "tied":
        k = spec.get("tie", "tail")
        ky = spec.get("knot", 0.02)
        z0 = 0.655

        def pt(x):
            strands(x, x.A * 1.6 + 5 + 0.10 * np.sin(x.B * 6), c, seed + 20, spec.get("gloss", 0.5), 1.2, spec.get("grey", 0), 0.35)
            x.mul(0.80 + 0.25 * smooth(x.v, 0.0, 0.25))
        band = np.stack([rope([[0.085 * np.cos(t), ky + 0.085 * np.sin(t), z0 + 0.012] for t in np.linspace(0, 2 * np.pi, 10)], 0.026, 4, closed=True, up=(0, 0, 1))], 0)[0]
        p.add("Hair", Grid(band, p.chart("band", 0.12, 0.4, lambda x: cl.plain(x, spec.get("band", (30, 28, 30)), 0.8), 0.8)))
        if k == "bun":
            B = ball((0, ky, z0 + 0.10), 0.215, 0.195, 0.145, 14, 8, lambda P: P + 0.012 * np.sin(P[..., :1] * 30 + P[..., 1:2] * 22) * (P - np.array([0, ky, z0 + 0.1])) / 0.2)

            def pb(x):
                t = np.arctan2(x.Y - ky, x.X)
                rr = np.hypot(x.X, x.Y - ky)
                strands(x, t * 0.12 + rr * 2.2 + 3, c, seed + 21, 0.5, 1.6, spec.get("grey", 0), 0.35)
            p.add("Hair", chart_for("bun", B, pb, 0.8))
        else:
            L = spec.get("tail", 0.62)
            t = np.linspace(0, 1, 7)
            line = np.stack([0.02 * np.sin(t * 4), ky + 0.03 - L * t ** 1.35 + 0.03 * np.sin(t * np.pi), z0 + 0.02 + 0.115 * np.sin(np.clip(t * 1.6, 0, 1) * np.pi * 0.5) - 0.05 * t ** 2], 1)
            T = rope(line[::-1], 0.135, 7, taper=[0.10, 0.62, 0.92, 1.0, 1.0, 0.92, 0.62], flat=0.72, up=(1, 0, 0))
            p.add("Hair", chart_for("tail", T, pt, 0.8))
    loose = spec.get("loose", 0)
    if loose:
        ch = p.chart("lock", 0.10, 0.62, lambda x: strands(x, x.A * 1.4 + 9, c, seed + 30, 0.5, 0.3), 0.8)
        for k in range(loose):
            sd = 1 if k % 2 else -1
            a0 = sd * (0.62 + 0.13 * (k // 2) + g.uniform(-0.04, 0.04))
            L = [0.60, 0.50, 0.36, 0.42, 0.3, 0.3][k % 6] * g.uniform(0.92, 1.08)
            t = np.linspace(0, 1, 8)
            ang = a0 + sd * (0.16 * t + 0.05 * np.sin(t * 5 + k))
            rr = 0.632 + 0.030 * np.sin(np.pi * np.clip(t * 1.15, 0, 1)) + 0.006 * k
            q = np.stack([-np.sin(ang) * -1 * rr, 0.335 - L * t, -np.cos(ang) * rr], 1)
            p.add("Hair", Grid(rope(q, 0.0155, 3, taper=[0.7, 1.0, 0.9, 0.7, 0.15]), ch))


def beard_sides(p, face):
    """the face plates end 55 degrees to the side: from there a beard goes on to the ear as a thin shell"""
    kind, c = face.get("beard"), face.get("beardcol", (30, 24, 22))
    if kind not in ("full", "short", "strap"):
        return
    from face import SIDE
    up, down = SIDE[kind]
    a = np.linspace(np.radians(54.7), np.radians(98), 7)
    t = (a - a[0]) / (a[-1] - a[0])
    low = np.interp(t, [0, 0.35, 0.7, 1], [down, down + 0.045, -0.165, -0.050])
    top = np.interp(t, [0, 0.30, 0.55, 1], [up, up * 0.62, 0.0, 0.012])

    def pb(x):
        cl.plain(x, c, 0.8)
        n = noise1(x.A * 26 + 40, p.seed + 3)
        x.mul(0.86 + 0.24 * n)
    ch = p.chart("beard", 0.5, 0.34, pb, 0.7)
    for s in (1, -1):
        P = np.array([[(-np.sin(s * q) * r, y, -np.cos(q) * r) for y, r in ((lo, 0.600), (lo + 0.006, 0.6065), ((lo + hi) / 2, 0.6075), (hi - 0.006, 0.6065), (hi, 0.600))] for q, lo, hi in zip(a, low, top)])
        P = P if s > 0 else P[::-1]
        p.add("Hair", Grid(P, ch))


# ================================================================ hats
def cowboy(p, spec):
    """cattleman crown with three dents, brim rolled up at the sides"""
    c, bc = spec.get("color", (226, 208, 168)), spec.get("band", (78, 54, 38))
    wide = spec.get("wide", 1.0)
    n = 26
    a = np.linspace(-np.pi, np.pi, n + 1)
    cx, cz = np.sin(a), -np.cos(a)
    y0, H = spec.get("y", 0.385), spec.get("height", 0.44)
    f = np.array([0, 0.27, 0.90, 1.0])[None]
    pinch = 1 - 0.20 * np.clip(-cz, 0, 1)[:, None] * f
    rx, rz = 0.625 * (1 - 0.13 * f) * pinch, 0.668 * (1 - 0.10 * f)
    W = np.stack([-cx[:, None] * rx, np.broadcast_to(y0 + H * f, rx.shape), cz[:, None] * rz], 2)
    g = np.array([0.95, 0.78, 0.56, 0.36, 0.17, 0.0])[None]
    top = W[:, -1:]
    X, Z = top[..., 0] * g, top[..., 2] * g
    Yt = y0 + H + 0.040 * (1 - g ** 2) + 0.016 * (g > 0.9) - 0.17 * np.exp(-(X / 0.125) ** 2) * np.exp(-((Z - 0.02) / 0.44) ** 4) - 0.10 * np.exp(-((np.abs(X) - 0.36) / 0.10) ** 2 - ((Z + 0.20) / 0.26) ** 2) * (g < 0.97)
    T = np.stack([X, Yt, Z], 2)
    crown = np.concatenate([W, T], 1)

    def pc(x):
        cl.felt(x, c)
        y = x.Y
        ed = np.exp(-(((x.B - H) / 0.05) ** 2))
        cl.edge_wear(x, ed, sh(c, 0.72), 0.35 * spec.get("worn", 0.4))
        x.mul(1 - 0.20 * np.exp(-((x.X / 0.10) ** 2)) * (x.B > H * 1.05))
        cl.dirt(x, 0.15 + 0.6 * np.exp(-(((x.B - 0.16) / 0.05) ** 2)), (120, 92, 60), 0.30 * spec.get("dirt", 0.4))
        x.mul(1 - 0.30 * np.exp(-(((x.B - 0.135) / 0.02) ** 2)))
    p.add("Hat", chart_for("crown", crown, pc, 0.75))
    # band
    fb = np.array([0.0, 0.26, 0.27])
    ob = np.array([0.018, 0.018, 0.0])
    pb_ = 1 - 0.20 * np.clip(-cz, 0, 1)[:, None] * fb[None]
    B = np.stack([-cx[:, None] * (0.625 * (1 - 0.13 * fb[None]) * pb_ + ob[None]), np.broadcast_to(y0 + H * fb[None] + 0.003, pb_.shape), cz[:, None] * (0.668 * (1 - 0.10 * fb[None]) + ob[None])], 2)

    def pbn(x):
        cl.leather(x, bc, 0.45, 0.5, 0.5)
        h = x.chart.h
        for q in (0.032, h - 0.032):
            cl.stitch(x, [(-9, q), (9, q)], thread(bc), 0.007, 0.04)
    p.add("Hat", chart_for("hatband", B, pbn, 0.8))
    v = np.array([0, 0.40, 0.76, 1.0])[None]
    Rx = 0.60 + (1.10 * wide - 0.60) * v
    Rz = 0.65 + (1.16 * wide - 0.65) * v
    ax = np.abs(cx)[:, None]
    roll = spec.get("roll", 0.30) * ax ** 2.4 * v ** 1.7 - 0.035 * np.abs(cz)[:, None] ** 3 * v ** 1.5
    Q = np.stack([-cx[:, None] * Rx * (1 - 0.10 * ax ** 3 * v), y0 + roll, cz[:, None] * Rz], 2)
    up = np.array([0, 0.013, 0])
    lower = (Q - up)[:, :]  # from the head to the edge below
    brim = np.concatenate([lower, (Q + up)[:, ::-1]], 1)

    def pbr(x):
        cl.felt(x, c)
        h = x.chart.h
        u = x.B < h / 2
        x.mul(np.where(u, 0.86, 1.0).astype(F))
        cl.edge_wear(x, np.exp(-(((x.B - h / 2) / 0.035) ** 2)), sh(c, 0.62), 0.55 * spec.get("worn", 0.4))
        cl.stitch(x, [(-9, h / 2 + 0.065), (9, h / 2 + 0.065)], sh(c, 0.7), 0.006, 0.04, 0.6)
        cl.dirt(x, np.where(u, 0.10, 0.15 + 0.5 * np.exp(-(((x.B - h / 2) / 0.12) ** 2))).astype(F), (120, 92, 60), 0.30 * spec.get("dirt", 0.4))
        x.mul(1 - 0.35 * smooth(h - x.B, 0.05, 0.0))
    p.add("Hat", chart_for("brim", brim, pbr, 0.62))


def dome(top, rim, r, n, m, p_=2.6, squash=1.0, ribs=0.0):
    a = np.linspace(-np.pi, np.pi, n + 1)
    f = np.linspace(0, 1, m + 1) ** 0.85
    y0 = np.array([rim(q) for q in a])[:, None]
    R = r * (1 - f[None] ** p_) ** (1 / 2.1) + 0.003
    R = R * (1 + ribs * (np.arange(n + 1) % 2)[:, None])
    y = y0 + (top - y0) * f[None]
    return np.stack([-np.sin(a)[:, None] * R, y, -np.cos(a)[:, None] * R * squash], 2), a


def cap(p, spec):
    """baseball cap without any sign. back = True: worn backwards"""
    c = spec.get("color", (50, 52, 56))
    back = spec.get("back", False)
    up_ = spec.get("up", 0.045)
    P, a = dome(0.758, lambda q: 0.292 + up_ + 0.020 * np.cos(q), 0.642, 30, 7, 2.4, 1.03)
    in_ = P[:, :1] * [0.94, 1, 0.94] + [0, 0.01, 0]
    P = np.concatenate([in_, P], 1)
    s = 1 if back else -1  # direction of the peak

    def paint(x):
        cl.cloth(x, spec.get("cloth", "cotton"), c)
        th = thread(c)
        an = np.arctan2(-x.X, -x.Z)
        for k in range(6):
            q = np.pi / 6 + k * np.pi / 3
            d = np.abs((an - q + np.pi) % (2 * np.pi) - np.pi) * np.hypot(x.X, x.Z)
            g = np.exp(-((d / 0.010) ** 2))
            x.z -= g * 0.010
            x.mul(1 - 0.35 * g)
            t = np.abs((x.B / 0.042) % 1 - 0.5)
            st = np.exp(-(((d - 0.024) / 0.006) ** 2)) * (t < 0.33)
            x.tint(st, col(th), 0.7)
            hole = np.hypot(((an - q - np.pi / 6 + np.pi) % (2 * np.pi) - np.pi) * np.hypot(x.X, x.Z), x.Y - 0.60)
            r_ = np.exp(-(((hole - 0.020) / 0.007) ** 2))
            x.tint(r_, col(sh(c, 0.7)), 0.9)
            x.z += r_ * 0.006
            x.mul(1 - 0.7 * (hole < 0.014))
        f = Folds(x.L, p.seed + 3)
        f.fan(0, 0.3, 5, 10, 40, 0.5, 0.05, 0.012, 1.0, 0.3)
        f.paint(x)
        if back:  # the gap over the forehead with its strap
            d = np.hypot(x.X, (x.Y - 0.31 - up_) * 1.25)
            hole = (d < 0.20) * (x.Z < 0) * (x.Y > 0.355 + up_)
            x.tint(hole.astype(F), col(p.d.get("hair", {}).get("color", (30, 26, 26))) * 0.7, 1)
            rim = np.exp(-(((d - 0.215) / 0.014) ** 2)) * (x.Z < 0)
            x.z += rim * 0.012
            x.mul(1 - 0.25 * np.exp(-(((d - 0.20) / 0.010) ** 2)) * (x.Z < 0))
        cl.hem(x, 0.02, th, 0.010, 0.07)
        cl.crest_wear(x, 0.4 * spec.get("worn", 0.5))
        cl.dirt(x, 0.35 + 0.5 * smooth(0.16 - x.B, 0, 0.16), (86, 72, 56), 0.5 * spec.get("dirt", 0.4))
    p.add("Hat", chart_for("cap", P, paint, 0.75))
    b = np.linspace(-0.86, 0.86, 11)
    v = np.array([0.0, 0.35, 0.72, 1.0])
    L = 0.50 * (1 - 0.42 * (b / 0.86) ** 2)
    R = 0.630 + v[None] * L[:, None]
    Yv = 0.318 + up_ - 0.070 * v[None] ** 1.3 - 0.095 * (b / 0.86)[:, None] ** 2 * (0.35 + v[None])
    Q = np.stack([s * np.sin(b)[:, None] * R, Yv, s * np.cos(b)[:, None] * R * 1.03], 2)
    up = np.array([0, 0.012, 0])
    low, hi = Q - up, Q + up
    V = np.concatenate([low, hi[:, ::-1]], 1)
    if True:  # outside must look away from the peak
        n_ = normals(V)[5, 1]
        if n_[1] > 0:
            V = V[::-1]

    def pv(x):
        cl.cloth(x, spec.get("cloth", "cotton"), c)
        h = x.chart.h
        for k in range(1, 6):
            for sd in (-1, 1):
                cl.stitch(x, [(-9, h / 2 + sd * k * 0.062), (9, h / 2 + sd * k * 0.062)], sh(c, 0.7), 0.005, 0.034, 0.6)
        cl.edge_wear(x, np.exp(-(((x.B - h / 2) / 0.03) ** 2)), None, 0.8 * spec.get("worn", 0.5))
        x.mul(np.where(x.B < h / 2, 0.72, 1).astype(F))
        cl.dirt(x, np.full_like(x.A, 0.5), (86, 72, 56), 0.4 * spec.get("dirt", 0.4))
        if spec.get("thumb"):  # a black thumb print on top of the peak
            u, v_ = x.A + 0.20, x.B - h * 0.70
            r_ = np.hypot(u / 0.052, v_ / 0.074)
            ln = 0.5 + 0.5 * np.sin(np.hypot(u, (v_ + 0.03) * 0.8) * 2 * np.pi / 0.0145 + np.sin(u * 60) * 0.4)
            x.tint((1 - smooth(r_, 0.86, 1.02)) * smooth(ln, 0.25, 0.45), (0.07, 0.06, 0.06), 0.88)
    p.add("Hat", chart_for("peak", V, pv, 0.75))
    p.add("Hat", Grid(np.stack([np.stack([-np.sin(q) * r, np.full_like(q, y), -np.cos(q) * r], 1) for q in [np.linspace(-np.pi, np.pi, 8)] for r, y in ((0.045, 0.744), (0.042, 0.768), (0.0, 0.773))], 1), p.chart("capbutton", 0.1, 0.05, lambda x: cl.plain(x, sh(c, 0.85), 0.8), 1)))


def beanie(p, spec):
    c = spec.get("color", (44, 46, 48))
    up_ = spec.get("up", 0.075)
    P, a = dome(0.80, lambda q: 0.26 + up_, 0.640, 30, 7, 2.3, 1.02)
    R = 0.668
    q = np.stack([np.stack([-np.sin(a) * r, np.full_like(a, y + up_), -np.cos(a) * r * 1.01], 1) for r, y in ((0.60, 0.215), (R * 0.985, 0.205), (R * 1.012, 0.24), (R * 1.018, 0.37), (R * 0.985, 0.412), (0.632, 0.40))], 1)

    def pt(x):
        f = Folds(x.L, p.seed + 7)
        f.fan(0.3, 0.3, 4, 6, 20, 0.8, 0.06, 0.016, 1.2, 0.2)
        cl.knit(x, c, 0.075)
        f.paint(x)
        x.mul(1 - 0.35 * smooth(0.20 - x.B, 0, 0.08))
        cl.crest_wear(x, 0.35 * spec.get("worn", 0.4))
        cl.dirt(x, np.full_like(x.A, 0.35), k=0.35 * spec.get("dirt", 0.3))

    def pb(x):
        cl.knit(x, c, 0.075, depth=1.2)
        cl.crest_wear(x, 0.4 * spec.get("worn", 0.4))
        cl.dirt(x, np.full_like(x.A, 0.4), k=0.4 * spec.get("dirt", 0.3))
    p.add("Hat", chart_for("beanie", P, pt, 0.75))
    p.add("Hat", chart_for("beanieband", q, pb, 0.8))


def hoodup(p, spec):
    """a hood on the head, open to the front, dark inside"""
    c = spec["color"]
    a = np.linspace(-np.pi, np.pi, 31)
    f = np.array([0, 0.05, 0.14, 0.32, 0.52, 0.70, 0.86, 0.95, 1.0])[None]
    ca, sa = np.cos(a)[:, None], np.sin(a)[:, None]
    z = -0.52 + 1.32 * f
    rr = np.interp(f, [0, 0.05, 0.14, 0.32, 0.62, 0.86, 0.95, 1], [0.640, 0.672, 0.690, 0.715, 0.690, 0.50, 0.27, 0.01])
    rr = rr * (1 + 0.16 * np.clip(-ca, 0, 1) * (f < 0.8))  # round the lower end of the head too
    x = -sa * rr * 0.98
    y = ca * rr * 1.06 * np.where(ca > 0, 1.05, 1) + 0.06 - 0.03 * f + 0.05 * np.clip(ca, 0, 1) * np.exp(-((f - 0.30) / 0.25) ** 2)
    P = np.stack([x, np.maximum(y, -0.60), z + 0.10 * np.clip(-ca, 0, 1) * (1 - f)], 2)
    P = P[::-1]
    if (normals(P)[15, 3] * [0, 1, 0]).sum() * (P[15, 3, 1]) < 0:
        P = P[::-1]
    k = spec.get("cloth", "cotton")

    def paint(x):
        cl.cloth(x, k, c)
        fo = Folds(x.L, p.seed + 13)
        for s in (-1, 1):
            fo.fan(s * 1.1, 0.7, 5, 90 + s * 24, 26, 0.9, 0.06, 0.026, 0.4, 0.3)
        fo.fan(0, 1.0, 4, 90, 20, 0.7, 0.06, 0.02, 0.3, 0.2)
        fo.paint(x)
        cl.seam(x, [(0, 0), (0, 9)], 0.012)
        th = thread(c)
        cl.stitch(x, [(-9, 0.11), (9, 0.11)], th, k=0.7)
        cl.seam(x, [(-9, 0.125), (9, 0.125)], 0.008)
        cl.crest_wear(x, 0.35 * spec.get("worn", 0.45))
        cl.dirt(x, np.full_like(x.A, 0.3), k=0.4 * spec.get("dirt", 0.35))
    piece = "HoodUp" if spec.get("own") else "Hat"
    p.add(piece, chart_for("hoodup", P, paint, 0.75), "Head")
    N = normals(P)
    I = (P - N * 0.03)[::-1]
    p.add(piece, Grid(I, p.chart("hoodin", 0.3, 0.3, lambda x: cl.plain(x, sh(c, 0.30), 0.9), 0.5)), "Head")


def cloth_mask(p, spec):
    """a plain cloth over mouth and nose"""
    c = spec.get("color", (28, 28, 31))
    a = np.linspace(-2.3, 2.3, 23)
    f = np.linspace(0, 1, 7)[None]
    top = -0.075 + 0.055 * np.exp(-(a / 0.22) ** 2) - 0.05 * np.clip(np.abs(a) - 0.9, 0, 2)
    y = top[:, None] * (1 - f) - 0.60 * f
    R = 0.622 + 0.030 * np.sin(np.pi * f) + 0.010 * np.sin(a * 9)[:, None] * f + 0.024 * np.exp(-(a / 0.14) ** 2)[:, None] * np.exp(-((f - 0.12) / 0.16) ** 2)
    P = np.stack([-np.sin(a)[:, None] * R, y, -np.cos(a)[:, None] * R], 2)[:, ::-1]
    e = P[:, -1:] * [0.965, 1, 0.965]
    P = np.concatenate([P, e], 1)

    def paint(x):
        cl.cotton(x, c)
        fo = Folds(None, p.seed + 17)
        fo.fan(-0.5, 0.3, 4, 24, 16, 0.8, 0.04, 0.020, 0.2, 0.3)
        fo.fan(0.5, 0.3, 4, -24, 16, 0.8, 0.04, 0.020, 0.2, 0.3)
        fo.paint(x)
        cl.stitch(x, [(-9, x.chart.h - 0.07), (9, x.chart.h - 0.07)], thread(c))
        cl.crest_wear(x, 0.3)
    p.add("Extra_Mask", chart_for("mask", P, paint, 0.8), "Head")


def glasses(p, spec):
    """dark = sun glasses, else thin reading glasses (frame only). up = pushed up on the forehead, cord = hangs on a cord round the neck"""
    dark = spec.get("dark", True)
    c = spec.get("color", (24, 22, 22))
    yb = spec.get("y", 0.170 if not spec.get("up") else 0.415)
    ch = p.chart("frame", 0.12, 0.30, lambda x: cl.metal(x, c, 0.35) if not spec.get("plastic") else cl.plain(x, c, 0.35), 1)

    def at(ang, y, q=0.0):
        r = float(np.interp(y, MER[:, 1], MER[:, 0])) + 0.028
        return np.array([-np.sin(ang) * (r + q), y, -np.cos(ang) * (r + q)])
    X = spec.get("x", 0.250)
    for s in (-1, 1):
        mid = s * X
        t = np.linspace(0, 2 * np.pi, 13)
        o = np.stack([at(mid + 0.165 * np.sign(np.cos(q)) * np.abs(np.cos(q)) ** 0.7, yb + (0.086 if dark else 0.070) * np.sign(np.sin(q)) * np.abs(np.sin(q)) ** 0.75) for q in t])
        p.add("Extra_Glasses", Grid(rope(o, 0.012 if not dark else 0.014, 4, closed=True, up=(0, 0, 1)), ch), "Head")
        if dark:
            xs = np.linspace(mid - 0.157, mid + 0.157, 5)
            top = np.stack([[at(q, yb + h_ * (0.082 if abs(q - mid) < 0.12 else 0.056), -0.002) for h_ in (-1, 0, 1)] for q in xs])
            if normals(top)[2, 1][2] > 0:
                top = top[::-1]
            g = chart_for("lens", top, lambda x: (cl.plain(x, spec.get("lens", (14, 14, 17)), 0.12), x.mul(0.8 + 0.9 * smooth(x.v, 0.4, 1.0)))[1], 0.8)
            p.add("Extra_Glasses", g, "Head")
        arm = np.stack([at(s * q, yb + 0.035 - 0.02 * (q - 0.42), -0.014 * min(1, (q - 0.42) * 2)) for q in np.linspace(0.42, 1.72, 6)])
        p.add("Extra_Glasses", Grid(rope(arm, 0.012, 4), ch), "Head")
        if spec.get("cord"):
            q = [at(s * 1.70, yb + 0.005, 0.0), at(s * 1.85, yb - 0.16, 0.012), at(s * 2.05, yb - 0.40, 0.010), at(s * 2.30, -0.52, 0.03)]
            p.add("Extra_Glasses", Grid(rope(q, 0.008, 4, up=(0, 0, 1)), p.chart("gcord", 0.05, 0.5, lambda x: cl.plain(x, spec["cord"] if isinstance(spec["cord"], (list, tuple)) else (52, 34, 28), 0.8), 0.6)), "Head")
    br = np.stack([at(q, yb + 0.02) for q in np.linspace(-0.10, 0.10, 4)])
    p.add("Extra_Glasses", Grid(rope(br, 0.012, 4), ch), "Head")


HATS = dict(cowboy=cowboy, cap=cap, beanie=beanie, hood=hoodup)
