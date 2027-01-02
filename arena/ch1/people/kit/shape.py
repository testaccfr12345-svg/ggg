"""shape.py: small things in block space (see core.py for the directions): slabs, buttons, round lines, balls"""
import numpy as np
from core import normals


def slab(top, h=0.03, sink=0.012):
    """a flat piece of cloth or metal lying on something: top[n, m, 3] = its upper side. the edges go down into the ground"""
    n = normals(top)
    n_, m_ = top.shape[:2]
    P = np.zeros((n_ + 2, m_ + 2, 3))
    P[1:-1, 1:-1] = top
    base = top - n * (h + sink)
    P[1:-1, 0], P[1:-1, -1] = base[:, 0], base[:, -1]
    P[0, 1:-1], P[-1, 1:-1] = base[0], base[-1]
    P[0, 0], P[0, -1], P[-1, 0], P[-1, -1] = base[0, 0], base[0, -1], base[-1, 0], base[-1, -1]
    return P


def disc(c, n, r, h, k=8, dome=0.3, sink=0.01):
    """a button: middle c, looking along n"""
    n = np.asarray(n, float) / np.linalg.norm(n)
    up = np.array([0, 1.0, 0]) if abs(n[1]) < 0.9 else np.array([0, 0, 1.0])
    e1 = np.cross(up, n)
    e1 /= np.linalg.norm(e1)
    e2 = np.cross(n, e1)
    a = np.linspace(0, 2 * np.pi, k + 1)
    rows = [(r * 1.03, -sink), (r * 0.94, h), (0.0, h * 0.86)] if k < 10 else [(r, -sink), (r, h * (1 - dome)), (r * 0.80, h), (0.0, h * 0.9)]
    return np.stack([np.asarray(c, float) + np.outer(np.cos(a) * q, e1) + np.outer(np.sin(a) * q, e2) + n * z for q, z in rows], 1)


def rope(pts, r, k=6, closed=False, taper=None, flat=1.0, up=(0, 1, 0)):
    """a round line through points: chains, laces, strands of hair"""
    pts = np.asarray(pts, float)
    t = np.gradient(pts, axis=0)
    if closed:
        t[0] = t[-1] = pts[1] - pts[-2]
    t /= np.maximum(np.linalg.norm(t, axis=1, keepdims=True), 1e-9)
    u = np.asarray(up, float)
    e1 = np.cross(np.broadcast_to(u, t.shape), t)
    e1 /= np.maximum(np.linalg.norm(e1, axis=1, keepdims=True), 1e-9)
    e2 = np.cross(t, e1)
    a = np.linspace(0, 2 * np.pi, k + 1)
    rr = np.full(len(pts), r) if taper is None else r * np.interp(np.linspace(0, 1, len(pts)), np.linspace(0, 1, len(taper)), taper)
    # n goes round, m goes along: outside = d/dn x d/dm
    return pts[None] + (np.cos(a)[:, None, None] * e1[None] + np.sin(a)[:, None, None] * e2[None] * flat) * rr[None, :, None]


def ball(c, rx, ry, rz, n=10, m=6, f=None):
    a = np.linspace(-np.pi, np.pi, n + 1)
    b = np.linspace(-np.pi / 2, np.pi / 2, m + 1)
    P = np.zeros((n + 1, m + 1, 3))
    P[..., 0] = c[0] - np.sin(a)[:, None] * np.cos(b)[None] * rx
    P[..., 1] = c[1] + np.sin(b)[None] * ry
    P[..., 2] = c[2] - np.cos(a)[:, None] * np.cos(b)[None] * rz
    return P if f is None else f(P)
