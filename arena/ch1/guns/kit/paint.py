"""paint.py: brushes for the guns. Everything is painted in mm on the measured surface (measure.py), so nothing breaks at a seam and a scratch is as thin as a real one.
Needs numpy, scipy, opencv (README.md). The recipes are awm/paint.py and m4a1/paint.py."""
import json
import os

import cv2
import numpy as np
from scipy.ndimage import map_coordinates

WORK = os.environ.get("GUN_WORK", "/tmp/claude-0/s/397983799441/scratchpad/work_guns/bl")
cv2.setNumThreads(2)


def ss(a, b, v):  # smooth step from a to b (b may be smaller than a)
    t = np.clip((v - a) / (b - a), 0, 1)
    return t * t * (3 - 2 * t)


def col(*c):
    return np.array(c, np.float32)


class Sheet:
    """scratches drawn on a flat sheet, k pixels a mm: .soft = light marks in the coating, .deep = through to the metal"""

    def __init__(s, w, h, seed, k=12):
        s.w, s.h, s.k = w, h, k
        s.rng = np.random.default_rng(seed)
        s.soft = np.zeros((int(h * k), int(w * k)), np.float32)
        s.deep = s.soft.copy()

    def draw(s, n, length, angle, spread, width, strength, deep=False, box=None, bend=0.02):
        """n scratches, length (from, to) mm, angle +- spread degrees, width and strength (from, to), box = (x0, x1, y0, y1) mm"""
        t = s.deep if deep else s.soft
        x0, x1, y0, y1 = box or (0, s.w, 0, s.h)
        r = s.rng
        for _ in range(n):
            L = r.uniform(*length) * s.k
            a = np.radians(r.normal(angle, spread))
            cx, cy, b = r.uniform(x0, x1) * s.k, r.uniform(y0, y1) * s.k, r.normal(0, bend)
            q = [(cx + L * u * np.cos(a + b * u * 3), cy + L * u * np.sin(a + b * u * 3)) for u in np.linspace(-0.5, 0.5, 9)]
            q = (np.array(q) * 16).astype(np.int32)
            th, v = max(1, int(round(r.uniform(*width) * s.k))), r.uniform(*strength)
            for i in range(8):
                f = np.sin((i + 0.7) / 8.4 * np.pi) ** 0.6 * v
                cv2.line(t, tuple(int(c) for c in q[i]), tuple(int(c) for c in q[i + 1]), float(f), th, cv2.LINE_AA, 4)
        return s

    def at(s, u, v):
        """(soft, deep) at the places u, v (mm)"""
        for n in ("soft", "deep"):
            if getattr(s, n + "_b", None) is None:
                setattr(s, n + "_b", cv2.GaussianBlur(getattr(s, n), (3, 3), 0.6))
        c = [np.mod(v, s.h) * s.k, np.mod(u, s.w) * s.k]
        return map_coordinates(s.soft_b, c, order=1, mode="grid-wrap"), map_coordinates(s.deep_b, c, order=1, mode="grid-wrap")


class Surface:
    def __init__(s, gun, name):
        s.gun, s.name = gun, name
        raw = lambda k: np.load(os.path.join(WORK, gun, "%s_%s.npy" % (name, k)))
        full, q = raw("ID").shape[0], int(os.environ.get("GUN_QUICK", 1))  # GUN_QUICK=8: only every 8th pixel, to see in seconds whether a recipe runs
        f = lambda k: (lambda a: a if a.shape[0] == full else cv2.resize(a, (full, full), interpolation=cv2.INTER_LINEAR))(raw(k))[::q, ::q]  # shadows and edges may be measured at half the size
        ids = json.load(open(os.path.join(WORK, gun, name + "_ids.json")))
        I = np.rint(f("ID")).astype(int)
        s.M = I >= 100
        s.N = I.shape[0]
        s.part = np.array(["-"] + ids["parts"])[(I[s.M] // 100)]
        s.mat = np.array(ids["mats"])[I[s.M] % 100]
        P = f("POS")[s.M]
        s.x, s.y, s.z = np.abs(P[:, 0]), P[:, 1], P[:, 2]  # the halves are mirrored: x is always the distance from the middle
        s.X = P[:, 0]
        G = f("NRM")[s.M]
        s.nx, s.ny, s.nz = np.abs(G[:, 0]), G[:, 1], G[:, 2]
        s.ao, s.aw = np.clip(f("AO")[s.M], 0, 1), np.clip(f("AW")[s.M], 0, 1)
        e1, e2 = np.clip((1 - f("C1")[s.M]) * 9, 0, 1), np.clip((1 - f("C2")[s.M]) * 4.5, 0, 1)
        out = ss(0.35, 0.75, s.ao)  # a corner that looks out, not the bottom of a groove
        s.e1, s.e2 = e1 * out, e2 * out
        s.gap = np.clip(1 - s.ao, 0, 1)
        n = len(s.x)
        s.C, s.R, s.ME, s.H = np.zeros((n, 3), np.float32), np.full(n, 0.6, np.float32), np.zeros(n, np.float32), np.zeros(n, np.float32)

    def noise(s, scale, seed, st=(1, 1, 1), size=48):
        g = np.random.default_rng(seed).random((size, size, size)).astype(np.float32)
        q = np.stack([s.x * scale * st[0] + 3, s.y * scale * st[1] + 500, s.z * scale * st[2] + 60])
        return map_coordinates(g, q, order=1, mode="grid-wrap")

    def fbm(s, scale, seed, o=4, st=(1, 1, 1)):
        return sum(s.noise(scale * 2**k, seed + k, st) * 0.5**k for k in range(o)) / sum(0.5**k for k in range(o))

    def cells(s, scale, seed, st=(1, 1, 1)):
        """little bumps like moulded plastic: 0 between them, 1 on top"""
        r = np.random.default_rng(seed)
        J = r.random((32, 32, 32, 3)).astype(np.float32)
        p = np.stack([s.x * scale * st[0] + 7, s.y * scale * st[1] + 900, s.z * scale * st[2] + 90], 1).astype(np.float32)
        b = np.floor(p).astype(int)
        best = np.full(len(p), 9.0, np.float32)
        for dx in (-1, 0, 1):
            for dy in (-1, 0, 1):
                for dz in (-1, 0, 1):
                    c = b + (dx, dy, dz)
                    j = J[c[:, 0] % 32, c[:, 1] % 32, c[:, 2] % 32]
                    d = ((c + 0.15 + 0.7 * j - p) ** 2).sum(1)
                    np.minimum(best, d, out=best)
        return np.clip(1 - np.sqrt(best) * 1.25, 0, 1)

    def put(s, m, c=None, r=None, me=None, h=None):
        """writes what was painted for the places of the mask m"""
        if c is not None:
            s.C[m] = (c if c.ndim == 2 else np.broadcast_to(c, (len(m), 3)))[m]
        for a, v in ((s.R, r), (s.ME, me), (s.H, h)):
            if v is not None:
                a[m] = v[m] if isinstance(v, np.ndarray) else v

    def full(s, v, ch=1):
        a = np.zeros((s.N, s.N, ch), np.float32)
        a[s.M] = v.reshape(-1, ch)
        w = s.M.astype(np.float32)
        for _ in range(5):  # the colour runs over the borders of the islands, so no seam shows from far away
            q, t = cv2.blur(a * w[..., None], (9, 9)).reshape(s.N, s.N, ch), cv2.blur(w, (9, 9))
            f = (w < 0.5) & (t > 1e-4)
            a[f] = (q / np.maximum(t, 1e-6)[..., None])[f]
            w[f] = 1
        return a

    def save(s, size=1024):
        srgb = lambda v: np.where(v <= 0.0031308, v * 12.92, 1.055 * np.clip(v, 1e-6, 1) ** (1 / 2.4) - 0.055)
        small = lambda a: cv2.resize(a, (size, size), interpolation=cv2.INTER_AREA)
        out = lambda k: os.path.join(WORK, s.gun, "%s_%s.png" % (s.name, k))
        c = np.flipud(srgb(small(s.full(np.clip(s.C, 0, 1), 3))))
        cv2.imwrite(out("C"), (np.clip(c, 0, 1) * 255 + 0.5).astype(np.uint8)[..., ::-1])
        for k, v in (("R", np.clip(s.R, 0.10, 0.96)), ("M", np.clip(s.ME, 0, 1))):
            cv2.imwrite(out(k), (np.flipud(small(s.full(v)[..., 0])) * 255 + 0.5).astype(np.uint8))
        np.save(os.path.join(WORK, s.gun, s.name + "_height.npy"), s.full(s.H)[..., 0])


def mix(a, b, t):
    t = np.asarray(t, np.float32)
    t = t[:, None] if t.ndim == 1 else t
    a = a if a.ndim == 2 else a[None]
    b = b if b.ndim == 2 else b[None]
    return a * (1 - t) + b * t


def tone(c, *k):  # colour times 1 + all of the changes
    v = 1.0
    for q in k:
        v = v + q
    return c[None] * v[:, None]
