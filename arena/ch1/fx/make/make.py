#!/usr/bin/env python3
"""make.py [name ..]: draws every picture of the effects into arena/ch1/fx. All of it is worked out here, no photo, no foreign picture.
  FxSmoke FxDust FxFire    4 x 4 flipbooks. Clouds: puff.c, fire: fluid.c, a real little simulation. "make.py sim smoke dust fire" works out the frames
                           (some minutes), they stay in WORK
  FxFlame                  one candle flame, foot at the upper edge (a Beam reads its picture from the first end on)
  FxSpark FxArc FxShaft    a flying spark, four burning arcs one behind the other, light through a crack
  FxSalt FxAsh FxMotes     2 x 2: grains of salt, flakes of ash, dust in a beam of light
  FxDrops                  2 x 2: drops on a pane
  FxPaper FxNote           4 x 4: a sheet and a bank note of the game that turn over once. FxPaperDown FxNoteDown, 2 x 2: how they lie on the floor
  FxPlaster                a place where the plaster came off
"""
import importlib.util
import math
import os
import subprocess
import sys
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw, ImageFilter

HERE = Path(__file__).resolve().parent
OUT = HERE.parent
sys.path.insert(0, str(HERE))
import raw  # noqa: E402

WORK = Path(os.environ.get("HIT_WORK_FX", "/tmp/claude-0/s/397983799441/scratchpad/work_fx"))
PICS = {}


def pic(f):
    PICS[f.__name__] = f
    return f


def smooth(a, b, x):
    q = np.clip((x - a) / (b - a), 0, 1)
    return q * q * (3 - 2 * q)


def cloud(w, h, seed, first=4, octaves=6, rough=0.55, sx=1.0, sy=1.0):
    """cloudy noise, about -1 .. 1"""
    g = np.random.default_rng(seed)
    t, k, s = np.zeros((h, w), np.float32), 1.0, 0.0
    for i in range(octaves):
        n = first * 2**i
        a = g.standard_normal((max(2, int(n * h / max(w, h) / sy) + 2), max(2, int(n * w / max(w, h) / sx) + 2))).astype(np.float32)
        t += k * np.asarray(Image.fromarray(a).resize((w, h), Image.BICUBIC))
        s += k * k
        k *= rough
    return t / math.sqrt(s) / 1.6


def rgba(rgb, a):
    a = np.asarray(a, np.float32)
    rgb = np.broadcast_to(np.asarray(rgb, np.float32), a.shape + (3,))
    return np.concatenate([rgb, a[..., None]], -1)


def small(a, k):
    """average of k x k pixels, colour weighted with alpha"""
    h, w = a.shape[0] // k, a.shape[1] // k
    pre = np.concatenate([a[..., :3] * a[..., 3:], a[..., 3:]], -1).reshape(h, k, w, k, 4).mean((1, 3))
    return np.concatenate([pre[..., :3] / np.maximum(pre[..., 3:], 1e-4), pre[..., 3:]], -1)


def save(a, name):
    raw.save(raw.bleed(np.asarray(a, np.float32)), OUT / f"{name}.png")
    print(name, a.shape[1], "x", a.shape[0], os.path.getsize(OUT / f"{name}.png") // 1000, "kB")


# ---------------------------------------------------------------- out of the simulation
def sim(what):
    src = "fluid" if what == "fire" else "puff"
    exe = WORK / src
    subprocess.run(["gcc", "-O3", "-march=native", "-ffast-math", "-fopenmp", str(HERE / f"{src}.c"), "-o", str(exe), "-lm"], check=True)
    (WORK / "tex").mkdir(parents=True, exist_ok=True)
    subprocess.run([str(exe), what, str(WORK / f"tex/{what}.raw")], check=True, env=dict(os.environ, OMP_NUM_THREADS=os.environ.get("OMP_NUM_THREADS", "2")))


@pic
def FxSmoke():
    f = raw.frames(WORK / "tex/smoke.raw")  # red = light of a fire below, blue = light of the sky, see puff.c
    f[..., :3] = np.clip(0.04 + 1.02 * f[..., :3], 0, 1) ** 0.95
    save(raw.sheet(f), "FxSmoke")


@pic
def FxDust():
    f = raw.frames(WORK / "tex/dust.raw")
    f[..., :3] = np.clip(0.12 + 0.95 * f[..., :3], 0, 1) ** 0.9
    save(raw.sheet(f), "FxDust")


@pic
def FxFire():
    f = raw.frames(WORK / "tex/fire.raw")
    n = f.shape[1]
    y = np.arange(n)[None, :, None] / n
    foot = 1 - smooth(0.90, 0.985, y)  # no hard line where the flames begin
    f[..., 3] *= foot
    save(raw.sheet(f), "FxFire")


# ---------------------------------------------------------------- candle
@pic
def FxFlame():
    W, H, k = 128, 256, 4
    x = (np.arange(W * k) + 0.5) / (W * k) * 2 - 1
    y = (np.arange(H * k) + 0.5) / (H * k)  # 0 = foot, 1 = tip
    X, Y = np.meshgrid(x, y)
    X = X + 0.030 * np.sin(Y * 5.2 + 0.6) * smooth(0.3, 1, Y)  # no flame is a mirror picture of itself
    t = np.clip((Y - 0.045) / 0.90, 0, 1)
    wide = 0.60 * (t**0.44) * ((1 - t) ** 0.98) * 1.86 + 0.02
    r = np.abs(X) / np.maximum(wide, 1e-3)
    body = 1 - smooth(0.62, 1.10, r)
    body *= smooth(0.0, 0.05, t) * (1 - smooth(0.93, 1.0, t))
    hot = (1 - smooth(0.0, 0.85, r)) * smooth(0.20, 0.42, t) * (1 - 0.75 * smooth(0.62, 0.98, t))
    dark = (1 - smooth(0.2, 0.75, r)) * (1 - smooth(0.10, 0.30, t))  # round the wick there is no light yet
    lum = body * (0.60 + 0.55 * hot) * (1 - 0.72 * dark) * smooth(-0.02, 0.24, t)
    warm = np.stack([np.full_like(t, 1.0), 0.60 + 0.34 * hot + 0.05 * body, 0.20 + 0.52 * hot**1.4], -1)
    edge = smooth(0.55, 1.0, r)[..., None]
    warm = warm * (1 - edge) + np.array([1.0, 0.50, 0.14]) * edge
    blue = smooth(0.35, 0.95, r) * (1 - smooth(0.95, 1.25, r)) * (1 - smooth(0.05, 0.24, t)) * smooth(0.0, 0.035, t)
    a = np.clip(lum + 0.55 * blue, 0, 1)
    col = (warm * lum[..., None] + np.array([0.22, 0.42, 1.0]) * (0.55 * blue)[..., None]) / np.maximum(lum + 0.55 * blue, 1e-4)[..., None]
    save(small(rgba(col, a), k), "FxFlame")


# ---------------------------------------------------------------- sparks and arcs
@pic
def FxSpark():
    W, H, k = 64, 256, 4
    x = (np.arange(W * k) + 0.5) / (W * k) * 2 - 1
    y = (np.arange(H * k) + 0.5) / (H * k)  # 0 = front
    X, Y = np.meshgrid(x, y)
    n = cloud(8, H * k, 5, 14, 4, 0.6)[:, :1]
    wide = 0.17 * smooth(0.02, 0.10, Y) * (1 - Y) ** 1.2 + 0.012
    core = np.exp(-((X / wide) ** 2)) * (1 - Y) ** 1.5 * (1 + 0.35 * n)
    head = np.exp(-(((Y - 0.10) / 0.055) ** 2) - (X / 0.20) ** 2)
    halo = np.exp(-((X / 0.42) ** 2)) * np.exp(-(((Y - 0.14) / 0.16) ** 2)) * 0.22
    a = np.clip(core * smooth(0.0, 0.06, Y) + head + halo, 0, 1) * (1 - smooth(0.86, 1, Y)) * (1 - smooth(0.8, 1, np.abs(X)))
    hot = np.clip(core + head, 0, 1)[..., None]
    col = np.array([1.0, 0.86, 0.66]) * (1 - hot) + np.array([1.0, 1.0, 0.97]) * hot
    save(np.rot90(small(rgba(col, a), k), -1), "FxSpark")  # a particle that follows its way flies toward the right edge of its picture


def bolt(p, q, rough, g, depth=7):
    """a line that jumps: every half is pushed aside a bit, less and less"""
    pts = [np.array(p, float), np.array(q, float)]
    for i in range(depth):
        new = [pts[0]]
        for a, b in zip(pts, pts[1:]):
            m, d = (a + b) / 2, b - a
            new += [m + np.array([-d[1], d[0]]) * g.normal(0, rough), b]
        pts = new
    return [tuple(v) for v in pts]


@pic
def FxArc():
    W, H, k = 192, 1024, 2
    g = np.random.default_rng(31)
    core, wide = Image.new("L", (W * k, H * k)), Image.new("L", (W * k, H * k))
    dc, dw = ImageDraw.Draw(core), ImageDraw.Draw(wide)
    for i in range(4):
        y0, y1, m = i * 256 * k, (i + 1) * 256 * k, W * k / 2
        belly = (-1 if i % 2 else 1) * g.uniform(18, 46) * k  # a burning arc bulges out
        way = []
        a, b = np.array([m, y0]), np.array([m, y1])
        for u0, u1 in ((0, 0.34), (0.34, 0.7), (0.7, 1)):
            f = lambda u: a + (b - a) * u + np.array([belly * math.sin(math.pi * u), 0])
            way += bolt(f(u0), f(u1), 0.15, g, 5)[:-1]
        way.append((m, y1))
        dc.line(way, fill=255, width=2 * k, joint="curve")
        dw.line(way, fill=255, width=5 * k, joint="curve")
        for _ in range(3 + i % 2):  # dead ends
            s = way[g.integers(12, len(way) - 12)]
            e = (s[0] + g.uniform(-1, 1) * 62 * k, s[1] + g.uniform(-0.4, 0.4) * 80 * k)
            e = (np.clip(e[0], 14 * k, (W - 14) * k), np.clip(e[1], y0 + 8 * k, y1 - 8 * k))
            t = bolt(s, e, 0.16, g, 5)
            for j in range(len(t) - 1):
                f = 1 - j / len(t)
                dc.line(t[j:j + 2], fill=int(150 * f), width=k)
                dw.line(t[j:j + 2], fill=int(90 * f), width=2 * k)
    c = np.asarray(core.filter(ImageFilter.GaussianBlur(0.8 * k)), np.float32) / 255
    n = np.asarray(wide.filter(ImageFilter.GaussianBlur(4 * k)), np.float32) / 255
    f = np.asarray(wide.filter(ImageFilter.GaussianBlur(17 * k)), np.float32) / 255
    c = np.clip(c * 1.7, 0, 1)
    a = np.clip(c + 1.15 * n + 1.3 * f, 0, 1)
    x = np.abs((np.arange(W * k) + 0.5) / (W * k) * 2 - 1)
    a = a * (1 - smooth(0.80, 1.0, x))[None]
    w = np.clip(c + 0.35 * n, 0, 1)[..., None]
    col = np.array([0.50, 0.60, 1.0]) * (1 - w) + np.array([0.97, 0.98, 1.0]) * w
    save(small(rgba(col, a), k), "FxArc")


@pic
def FxShaft():
    W, H = 256, 512
    y = (np.arange(H) + 0.5) / H
    x = (np.arange(W) + 0.5) / W * 2 - 1
    X, Y = np.meshgrid(x, y)
    streak = cloud(W, 64, 3, 10, 4, 0.7, 1, 30.0)
    streak = np.asarray(Image.fromarray(streak).resize((W, H), Image.BICUBIC))
    mist = cloud(W, H, 8, 3, 4, 0.55)
    side = np.exp(-((X / (0.42 + 0.16 * Y)) ** 2) * 1.6) * (1 - smooth(0.78, 1.0, np.abs(X)))
    a = side * (1 - Y) ** 1.7 * np.clip(0.78 + 0.42 * streak + 0.20 * mist, 0.05, 1.4) * smooth(0, 0.012, Y)
    save(rgba([1, 1, 1], np.clip(a, 0, 1)), "FxShaft")


# ---------------------------------------------------------------- small stuff that falls or floats
def four(draw, cell, name, k=4):
    """a 2 x 2 sheet, draw(i, size) -> RGBA array of size x size, 0..1"""
    s = np.zeros((cell * 2, cell * 2, 4), np.float32)
    for i in range(4):
        a = small(draw(i, cell * k), k)
        r = (np.arange(cell) + 0.5)
        e = smooth(0, 6, np.minimum(r, cell - r))
        a[..., 3] *= np.minimum.outer(e, e)
        s[i // 2 * cell:(i // 2 + 1) * cell, i % 2 * cell:(i % 2 + 1) * cell] = a
    save(s, name)


@pic
def FxSalt():
    def draw(i, n):
        g = np.random.default_rng(40 + i)
        im = Image.new("RGBA", (n, n), (255, 255, 255, 0))
        d = ImageDraw.Draw(im)
        for _ in range(9 + i * 2):  # little broken cubes: a light, a middle and a dark face
            r = n * g.choice([0.0055, 0.0075, 0.010, 0.014], p=[0.35, 0.35, 0.2, 0.1])
            x, y = g.uniform(0.05, 0.95, 2) * n
            a = g.uniform(0, math.pi)
            p = [(x + r * g.uniform(0.75, 1.15) * math.cos(a + j * math.pi / 3), y + r * g.uniform(0.75, 1.15) * math.sin(a + j * math.pi / 3)) for j in range(6)]
            al = int(g.uniform(190, 255))
            for j, v in enumerate((255, 214, 176)):
                d.polygon([(x, y), p[j * 2], p[(j * 2 + 1) % 6], p[(j * 2 + 2) % 6]], fill=(v, v, v, al))
        return np.asarray(im.filter(ImageFilter.GaussianBlur(n / 400)), np.float32) / 255

    four(draw, 256, "FxSalt")


@pic
def FxAsh():
    def draw(i, n):
        g = np.random.default_rng(60 + i)
        out = np.zeros((n, n, 4), np.float32)
        for j in range(4 + i % 2):  # burnt paper and paint: thin, torn, bent
            r = n * g.uniform(0.022, 0.050)
            x, y = g.uniform(0.18, 0.82, 2) * n
            a, sq = g.uniform(0, math.tau), g.uniform(0.35, 0.9)
            yy, xx = np.mgrid[0:n, 0:n].astype(np.float32)
            u = ((xx - x) * math.cos(a) + (yy - y) * math.sin(a)) / r
            v = (-(xx - x) * math.sin(a) + (yy - y) * math.cos(a)) / r / sq
            th = np.arctan2(v, u)
            edge = 1 + 0.20 * np.sin(th * 2 + g.uniform(0, 6)) + 0.11 * np.sin(th * 3 + g.uniform(0, 6)) + 0.05 * np.sin(th * 7 + g.uniform(0, 6))
            m = 1 - smooth(0.80, 1.0, np.sqrt(u * u + v * v) / edge)
            tone = np.clip(0.66 + 0.34 * np.sin(v * 2.1 + 0.6 * u + g.uniform(0, 1.5)), 0.28, 1)  # rolled up a little: light and dark side
            al = m * 0.92
            out[..., :3] = out[..., :3] * (1 - al[..., None]) + tone[..., None] * al[..., None]
            out[..., 3] = out[..., 3] + al * (1 - out[..., 3])
        out[..., :3] /= np.maximum(out[..., 3:], 1e-4)
        return np.clip(out, 0, 1)

    four(draw, 128, "FxAsh", 2)


@pic
def FxMotes():
    def draw(i, n):
        g = np.random.default_rng(80 + i)
        yy, xx = np.mgrid[0:n, 0:n].astype(np.float32) / n
        a = np.zeros((n, n), np.float32)
        for j in range(7):
            x, y = g.uniform(0.12, 0.88, 2)
            far = g.random()  # some are sharp, some are near the eye and soft
            r = 0.006 + 0.020 * far**2
            d = np.sqrt(((xx - x) * g.uniform(0.8, 1.25)) ** 2 + (yy - y) ** 2) / r
            a = np.maximum(a, (1 - smooth(0.55, 1.35 + 0.5 * far, d)) * (1.0 - 0.72 * far))
        return rgba([1, 1, 1], a)

    four(draw, 128, "FxMotes", 2)


@pic
def FxDrops():
    def draw(i, n):
        g = np.random.default_rng([11, 23, 35, 48][i])
        yy, xx = np.mgrid[0:n, 0:n].astype(np.float32) / n * 2 - 1
        f = np.zeros((n, n), np.float32)
        blobs = [(0, 0.06, 0.40)] + [(g.uniform(-0.26, 0.26), g.uniform(-0.30, 0.34), g.uniform(0.16, 0.30)) for _ in range(3 + i % 2)]
        for x, y, r in blobs:
            f += np.exp(-(((xx - x) ** 2 + (yy - y) ** 2) / (r * r)))
        h = np.sqrt(1 - np.exp(-1.5 * np.clip(f - 0.62, 0, None)))  # how thick the water is
        m = smooth(0.0, 0.16, h)
        gy, gx = np.gradient(h * n / 4.4)
        l = np.sqrt(gx * gx + gy * gy + 1)
        nx, ny, nz = -gx / l, -gy / l, 1 / l
        # a drop is a small lens: what is above shows below. Dark street, a light horizon, two lamps
        v = np.clip(ny * 1.35 - 0.10, -1, 1)
        env = 0.10 + 0.52 * np.exp(-(((v - 0.30) / 0.30) ** 2)) + 0.16 * smooth(0.2, 1, v)
        for lx, ly, p in ((0.45, 0.32, 0.9), (-0.38, 0.52, 0.6)):
            env += p * np.exp(-(((nx - lx) / 0.11) ** 2 + ((v - ly) / 0.10) ** 2))
        spec = np.clip(nx * -0.46 + ny * -0.58 + nz * 0.67, 0, 1) ** 70
        rim = smooth(0.35, 0.95, 1 - nz)
        tone = np.clip(env * (1 - 0.55 * rim) + 1.2 * spec, 0, 1)
        al = m * np.clip(0.30 + 0.50 * rim + 0.55 * env + spec, 0, 1)
        return rgba(np.stack([tone * 0.97, tone, tone * 1.0], -1), al)

    four(draw, 128, "FxDrops")


# ---------------------------------------------------------------- a sheet that turns over
def turning(front, back, aspect, curl, name, cell, thick=0.0):
    """16 pictures of one full turn round the long side"""
    n, up = cell * 2, 700
    v, u = np.mgrid[0:int(up * min(aspect, 1.6)), 0:up].astype(np.float32)
    U, V = (u / (u.shape[1] - 1) - 0.5), (v / (v.shape[0] - 1) - 0.5)
    lx = 0.80 / max(1, aspect)
    X, Y = U * lx * 2, V * lx * aspect * 2
    bend = curl * (np.cos(U * math.pi) - 0.6) * lx + curl * 0.55 * np.sin(V * 4.0 + 0.8) * U * lx
    tex = [np.asarray(t.convert("RGB").resize((u.shape[1], u.shape[0]), Image.LANCZOS), np.float32) / 255 for t in (front, back)]
    light = np.array([-0.45, -0.70, 0.55]) / np.linalg.norm([-0.45, -0.70, 0.55])
    f = np.zeros((16, n, n, 4), np.float32)
    P0 = np.stack([X, Y, bend], -1).reshape(-1, 3)
    for k in range(16):
        a = math.tau * k / 16 + 0.25
        rx = np.array([[1, 0, 0], [0, math.cos(a), -math.sin(a)], [0, math.sin(a), math.cos(a)]])
        t = 0.34 + 0.16 * math.sin(math.tau * k / 16)
        rz = np.array([[math.cos(t), -math.sin(t), 0], [math.sin(t), math.cos(t), 0], [0, 0, 1]])
        q = 0.40 * math.sin(math.tau * k / 16 + 1.1)
        ry = np.array([[math.cos(q), 0, math.sin(q)], [0, 1, 0], [-math.sin(q), 0, math.cos(q)]])
        P = P0 @ (rz @ ry @ rx).T
        G = P.reshape(*u.shape, 3)
        nrm = np.cross(np.gradient(G, axis=1), np.gradient(G, axis=0))
        nrm /= np.linalg.norm(nrm, axis=-1, keepdims=True) + 1e-9
        face = nrm[..., 2] >= 0
        d = nrm @ light
        lit = np.where((d > 0) == face, np.abs(d), 0.45 * np.abs(d))  # light also comes through thin paper
        shade = np.clip(0.40 + 0.66 * lit, 0, 1.05)[..., None]
        col = np.where(face[..., None], tex[0], tex[1][:, ::-1]) * shade
        s = 1.0 / (1 - P[:, 2] * 0.22)
        px = ((P[:, 0] * s * 0.5 + 0.5) * n).astype(int).clip(0, n - 1)
        py = ((P[:, 1] * s * 0.5 + 0.5) * n).astype(int).clip(0, n - 1)
        o = np.argsort(P[:, 2])
        f[k, py[o], px[o], :3] = col.reshape(-1, 3)[o]
        f[k, py[o], px[o], 3] = 1
    f = np.stack([small(x, 2) for x in f])
    s = np.zeros((cell * 4, cell * 4, 4), np.float32)
    for k in range(16):
        s[k // 4 * cell:(k // 4 + 1) * cell, k % 4 * cell:(k % 4 + 1) * cell] = f[k]
    save(s, name)


def lying(sides, aspect, name, cell=128, k=2):
    """2 x 2: the same things flat on the floor from above, bent a little, each with its own soft shadow"""
    n = cell * k
    out = np.zeros((n * 2, n * 2, 4), np.float32)
    lx = 0.80 / max(1, aspect)
    for i in range(4):
        g = np.random.default_rng(300 + i)
        t = np.asarray(sides[i % 2].convert("RGB"), np.float32) / 255
        yy, xx = (np.mgrid[0:n, 0:n].astype(np.float32) + 0.5) / n * 2 - 1
        a = g.uniform(-0.2, 0.2)
        x, y = xx * math.cos(a) + yy * math.sin(a), -xx * math.sin(a) + yy * math.cos(a)
        x = x + 0.035 * np.sin(y * 3 + i)  # not a perfect card
        y = y + 0.030 * np.sin(x * 4 + i * 2)
        U, V_ = x / lx * 0.5 + 0.5, y / (lx * aspect) * 0.5 + 0.5
        px = 1.5 / n
        inside = smooth(-px, px, U) * smooth(-px, px, 1 - U) * smooth(-px, px, V_) * smooth(-px, px, 1 - V_)
        col = t[(V_.clip(0, 0.999) * t.shape[0]).astype(int), (U.clip(0, 0.999) * t.shape[1]).astype(int)]
        shade = 0.93 + 0.13 * np.sin(U * math.pi * (1.3 + 0.5 * i) + i * 1.9) - 0.05 * np.cos(V_ * 5 + i)
        col = np.clip(col * shade[..., None], 0, 1)
        lift = 0.022 + 0.018 * np.sin(U * math.pi * (1.3 + 0.5 * i) + i * 1.9)  # where it bends up the shadow is wider
        im = Image.fromarray((inside * 255).astype(np.uint8)).filter(ImageFilter.GaussianBlur(n * 0.018))
        sh = np.roll(np.asarray(im, np.float32) / 255, (int(n * 0.012), int(n * 0.012)), (0, 1)) * np.clip(0.42 - 4 * (lift - 0.022), 0.2, 0.6)
        al = inside + sh * (1 - inside)
        out[i // 2 * n:(i // 2 + 1) * n, i % 2 * n:(i % 2 + 1) * n] = np.concatenate([col * inside[..., None] / np.maximum(al, 1e-4)[..., None], al[..., None]], -1)
    # the colour of the shadow is black: no bleeding here
    raw.save(small(out, k), OUT / f"{name}.png")
    print(name, cell * 2)


@pic
def FxPaper():
    g = np.random.default_rng(7)
    im = Image.new("RGB", (560, 760), (226, 222, 210))
    d = ImageDraw.Draw(im)
    d.rectangle([52, 46, 300, 78], fill=(70, 72, 78))
    d.line([(52, 104), (508, 104)], fill=(70, 72, 78), width=5)
    y = 138
    while y < 640:  # rows of a delivery note: words on the left, a number on the right
        x = 52
        for _ in range(g.integers(2, 5)):
            w = int(g.integers(26, 92))
            if x + w > 380:
                break
            d.rectangle([x, y, x + w, y + 11], fill=(96, 98, 104))
            x += w + 12
        d.rectangle([452 - int(g.integers(0, 34)), y, 508, y + 11], fill=(96, 98, 104))
        y += 34
    d.line([(52, 660), (508, 660)], fill=(120, 60, 50), width=4)
    d.line([(330, 712), (360, 690), (392, 716), (430, 688), (488, 706)], fill=(44, 58, 104), width=5)
    dirt = cloud(560, 760, 4, 4, 6, 0.6)
    a = np.asarray(im, np.float32) * (1 - 0.10 * np.clip(dirt, 0, 1))[..., None]
    front = Image.fromarray(np.clip(a, 0, 255).astype(np.uint8)).filter(ImageFilter.GaussianBlur(0.8))
    back = Image.fromarray(np.clip(np.array([214, 211, 200]) * (1 - 0.10 * np.clip(cloud(560, 760, 9, 4, 6, 0.6), -0.2, 1))[..., None], 0, 255).astype(np.uint8))
    turning(front, back, 760 / 560, 0.30, "FxPaper", 128)
    lying((front, back), 760 / 560, "FxPaperDown")


@pic
def FxNote():
    s = importlib.util.spec_from_file_location("art", HERE.parents[1] / "models/money/make/art.py")  # the bank notes of the money house
    art = importlib.util.module_from_spec(s)
    s.loader.exec_module(art)
    a = art.one_note("100", (58, 74, 98), (122, 92, 62), (194, 188, 170), 9).convert("RGB").resize((840, 360), Image.LANCZOS)
    b = art.one_note("100", (66, 94, 74), (126, 104, 60), (192, 184, 156), 7).convert("RGB").resize((840, 360), Image.LANCZOS)
    turning(a, b, 360 / 840, 0.42, "FxNote", 128)
    lying((a, b), 360 / 840, "FxNoteDown")


@pic
def FxPlaster():
    n, k = 512, 2
    N = n * k
    yy, xx = np.mgrid[0:N, 0:N].astype(np.float32) / N * 2 - 1
    th = np.arctan2(yy, xx)
    r = np.sqrt(xx * xx + yy * yy)
    ragged = 0.60 + 0.10 * np.sin(th * 2 + 0.7) + 0.06 * np.sin(th * 5 + 2.1) + 0.16 * cloud(N, N, 21, 5, 6, 0.62)
    d = ragged - r  # over 0 = the plaster is gone
    gone = smooth(0.0, 0.012, d)
    rim = smooth(-0.035, -0.004, d) * (1 - gone)
    # bricks behind it
    course, wide = N / 5.2, N / 2.3
    row = np.floor((yy + 1) * N / 2 / course)
    off = (row % 2) * wide / 2
    fx = np.mod((xx + 1) * N / 2 + off, wide) / wide
    fy = np.mod((yy + 1) * N / 2, course) / course
    crumb = 0.022 * cloud(N, N, 12, 24, 4, 0.7)  # worn corners
    brick = smooth(0.035, 0.075, np.minimum(fx, 1 - fx) * wide / course + crumb) * smooth(0.035, 0.075, np.minimum(fy, 1 - fy) + crumb)
    tone = 0.46 + 0.10 * cloud(N, N, 5, 8, 6, 0.65) + 0.09 * np.sin(row * 2.3 + np.floor(((xx + 1) * N / 2 + off) / wide) * 1.7)
    bc = np.array([0.98, 0.66, 0.52])[None, None] * tone[..., None]
    mortar = (np.array([0.66, 0.64, 0.60]) * (0.80 + 0.18 * cloud(N, N, 6, 20, 4, 0.7))[..., None])
    inside = bc * brick[..., None] + mortar * (1 - brick[..., None])
    left = smooth(0.30, 1, (cloud(N, N, 33, 6, 5, 0.6) + 0.35))[..., None]  # bits of plaster that still hold on
    inside = inside * (1 - 0.65 * left) + np.array([0.74, 0.72, 0.68]) * 0.65 * left
    gy, gx = np.gradient(np.asarray(Image.fromarray((gone * 255).astype(np.uint8)).filter(ImageFilter.GaussianBlur(5 * k)), np.float32) / 255)
    shadow = np.clip((gx * 0.6 + gy * 0.8) * 90, 0, 1)  # the upper left edge throws a shadow into the hole
    bright = np.clip((-gx * 0.6 - gy * 0.8) * 90, 0, 1)
    inside = inside * (1 - 0.62 * shadow[..., None])
    rc = np.clip(0.80 + 0.20 * bright - 0.20 * shadow, 0, 1)[..., None] * np.array([0.98, 0.97, 0.94])
    col = inside * gone[..., None] + rc * (1 - gone[..., None])
    a = np.clip(gone + rim, 0, 1)
    save(small(rgba(col, a), k), "FxPlaster")


if __name__ == "__main__":
    want = sys.argv[1:]
    if want and want[0] == "sim":
        for w in want[1:]:
            sim(w)
        sys.exit()
    for w in want or PICS:
        PICS[w]()
