"""draw.py: quick pictures of block people (no engine): look at motion capture and at poses in a second.
person(blocks, look) -> triangles, picture([...], az, el) -> PIL image, strip([...]) -> contact sheet, film([...]) -> mp4.
blocks = dict torso head ra la rl ll (4x4 world matrices, studs, y up, he looks to -z)."""
import ctypes
import os
import subprocess
import tempfile
import numpy as np
from PIL import Image, ImageDraw, ImageFont

HERE = os.path.dirname(os.path.abspath(__file__))
SO = os.path.join(tempfile.gettempdir(), "anim_raster_%d.so" % int(os.path.getmtime(HERE + "/raster.c")))
if not os.path.exists(SO):
    subprocess.run(["gcc", "-O3", "-march=native", "-ffast-math", "-shared", "-fPIC", "-o", SO, HERE + "/raster.c", "-lm"], check=True)
C = ctypes.CDLL(SO)
F = np.float32
SIZE = dict(torso=(2, 2, 1), ra=(1, 2, 1), la=(1, 2, 1), rl=(1, 2, 1), ll=(1, 2, 1))
MAN = dict(torso=(92, 74, 58), ra=(104, 84, 64), la=(104, 84, 64), rl=(62, 70, 92), ll=(56, 63, 84), head=(188, 142, 112), hand=(188, 142, 112), shoe=(38, 34, 32))
WOMAN = dict(torso=(78, 80, 88), ra=(90, 92, 100), la=(90, 92, 100), rl=(48, 52, 66), ll=(43, 47, 60), head=(214, 168, 138), hand=(214, 168, 138), shoe=(40, 34, 32))
Q = np.array([[-1, -1, -1], [1, -1, -1], [1, 1, -1], [-1, 1, -1], [-1, -1, 1], [1, -1, 1], [1, 1, 1], [-1, 1, 1]], F) * 0.5
FACES = [(0, 1, 2, 3), (5, 4, 7, 6), (4, 0, 3, 7), (1, 5, 6, 2), (3, 2, 6, 7), (4, 5, 1, 0)]
TRI = np.array([t for f in FACES for t in ((f[0], f[1], f[2]), (f[0], f[2], f[3]))])


def box(M, size, col, at=(0, 0, 0)):
    """one box: 4x4 matrix of its middle, size, colour 0..255, at = shift in its own space"""
    p = (Q * np.asarray(size, F) + np.asarray(at, F)) @ np.asarray(M[:3, :3], F).T + np.asarray(M[:3, 3], F)
    return p[TRI].reshape(-1, 9), np.tile(np.asarray(col, F) / 255, (12, 1))


_a = np.linspace(0, 2 * np.pi, 17)
_ring = [(0.60, -0.60), (0.60, 0.45), (0.42, 0.60)]


def _head():
    T = []
    for (r0, y0), (r1, y1) in zip([(0, -0.60)] + _ring, _ring + [(0, 0.60)]):
        for a, b in zip(_a[:-1], _a[1:]):
            p = lambda r, y, q: (r * np.sin(q), y, r * np.cos(q))
            T += [(p(r0, y0, a), p(r0, y0, b), p(r1, y1, b)), (p(r0, y0, a), p(r1, y1, b), p(r1, y1, a))]
    return np.array(T, F)


HEAD = _head()


def person(b, look=None):
    """triangles and colours of one person"""
    L = look or MAN
    V, K = [], []

    def add(q):
        V.append(q[0])
        K.append(q[1])
    add(box(b["torso"], (2, 2, 1), L["torso"]))
    add(box(b["torso"], (0.5, 1.4, 0.02), tuple(min(255, c * 1.5) for c in L["torso"]), (0, 0.25, -0.505)))  # his front
    for k in ("ra", "la"):
        add(box(b[k], (1, 1.55, 1), L[k], (0, 0.225, 0)))
        add(box(b[k], (0.96, 0.45, 0.96), L["hand"], (0, -0.775, 0)))
    for k in ("rl", "ll"):
        add(box(b[k], (1, 1.65, 1), L[k], (0, 0.175, 0)))
        add(box(b[k], (1.04, 0.36, 1.1), L["shoe"], (0, -0.82, -0.04)))
    H = np.asarray(b["head"], F)
    V.append((HEAD.reshape(-1, 3) @ H[:3, :3].T + H[:3, 3]).reshape(-1, 9))
    K.append(np.tile(np.asarray(L["head"], F) / 255, (len(HEAD), 1)))
    add(box(b["head"], (1.24, 0.34, 0.9), (34, 28, 26), (0, 0.47, 0.17)))  # hair
    for x in (-0.2, 0.2):
        add(box(b["head"], (0.17, 0.09, 0.05), (20, 16, 16), (x, 0.08, -0.57)))
    add(box(b["head"], (0.26, 0.05, 0.05), (96, 48, 44), (0, -0.27, -0.58)))
    add(box(b["head"], (0.1, 0.2, 0.08), tuple(c * 0.86 for c in L["head"]), (0, -0.07, -0.6)))
    return np.concatenate(V), np.concatenate(K)


def gun(M, kind="pistol"):
    c = (30, 30, 32)
    if kind == "pistol":
        return _join([box(M, (0.13, 0.2, 0.95), c, (0, 0.18, -0.28)), box(M, (0.13, 0.55, 0.24), c, (0, -0.1, 0.05))])
    if kind == "uzi":
        return _join([box(M, (0.2, 0.32, 1.35), c, (0, 0.2, -0.25)), box(M, (0.18, 0.75, 0.26), c, (0, -0.2, -0.02))])
    return _join([box(M, (0.18, 0.25, 3.4), c, (0, 0.2, -1.3)), box(M, (0.2, 0.35, 0.9), (92, 60, 36), (0, 0.0, 0.75)), box(M, (0.26, 0.26, 0.8), (92, 60, 36), (0, 0.02, -1.55))])


def _join(L):
    return np.concatenate([q[0] for q in L]), np.concatenate([q[1] for q in L])


LIGHT = np.array([-0.45, 0.8, -0.55], F) / np.linalg.norm([-0.45, 0.8, -0.55])


def picture(things, az=25, el=8, W=150, H=190, look=(0, 2.7, 0), dist=11.5, fov=32, ss=2, ground=True, grid=1.0, bg=(118, 122, 130)):
    """things = list of (triangles, colours). az = degrees round him (0 = from the front, 90 = from his right side), el = height"""
    w, h = W * ss, H * ss
    a, e = np.radians(az), np.radians(el)
    look = np.asarray(look, F)
    back = np.array([np.sin(a) * np.cos(e), np.sin(e), -np.cos(a) * np.cos(e)], F)  # from him to the camera
    eye = look + back * dist
    f = -back
    r = np.cross(f, [0, 1, 0])
    r /= np.linalg.norm(r)
    u = np.cross(r, f)
    R = np.stack([r, u, f]).astype(F)
    V, K = _join(things)
    if ground:
        n = 7
        gx = np.arange(-n, n) * grid + np.floor(look[0] / grid) * grid
        gz = np.arange(-n, n) * grid + np.floor(look[2] / grid) * grid
        G, GC = [], []
        for x in gx:
            for z in gz:
                c = 0.30 if (round(x / grid) + round(z / grid)) % 2 else 0.35
                G += [(x, 0, z, x + grid, 0, z, x + grid, 0, z + grid), (x, 0, z, x + grid, 0, z + grid, x, 0, z + grid)]
                GC += [(c, c, c * 1.03)] * 2
        S = V.reshape(-1, 3).copy()
        S[:, 1] = 0.004  # his shadow straight down
        V, K = np.concatenate([np.array(G, F), S.reshape(-1, 9), V]), np.concatenate([np.array(GC, F), np.full((len(K), 3), 0.21, F), K])
        m = len(G) + len(S) // 3
    else:
        m = 0
    P = V.reshape(-1, 3, 3)
    N = np.cross(P[:, 1] - P[:, 0], P[:, 2] - P[:, 0])
    N /= np.maximum(np.linalg.norm(N, axis=1, keepdims=True), 1e-9)
    to = eye - P.mean(1)
    N[(N * to).sum(1) < 0] *= -1
    lit = 0.50 + 0.42 * np.clip(N @ LIGHT, 0, 1) + 0.16 * np.clip(N @ np.array([0.7, 0.2, -0.3], F), 0, 1) + 0.05 * N[:, 1]
    lit[:m] = 1
    K = (K * lit[:, None]).astype(F)
    X = ((V.reshape(-1, 3) - eye) @ R.T).astype(F).reshape(-1, 9)
    im = np.tile(np.asarray(bg, F) / 255, (w * h, 1)).astype(F)
    d = np.zeros(w * h, F)
    foc = 0.5 * h / np.tan(np.radians(fov) / 2)
    ptr = lambda q: q.ctypes.data_as(ctypes.POINTER(ctypes.c_float))
    X, K = np.ascontiguousarray(X), np.ascontiguousarray(K)
    C.tris(len(X), ptr(X), ptr(K), ctypes.c_float(foc), w, h, ptr(im), ptr(d))
    im = (np.clip(im.reshape(h, w, 3), 0, 1) * 255).astype(np.uint8)
    im = Image.fromarray(im)
    return im.resize((W, H), Image.BOX) if ss > 1 else im


try:
    FONT = ImageFont.load_default(size=11)
except TypeError:
    FONT = ImageFont.load_default()


def label(im, text, at=(3, 1), col=(255, 226, 120)):
    d = ImageDraw.Draw(im)
    for dx, dy in ((1, 1), (-1, 0), (1, 0), (0, 1)):
        d.text((at[0] + dx, at[1] + dy), text, fill=(0, 0, 0), font=FONT)
    d.text(at, text, fill=col, font=FONT)
    return im


def sheet(rows, out, gap=2):
    """rows = list of lists of pictures"""
    w = max(sum(i.width + gap for i in r) for r in rows if r)
    h = sum(max(i.height for i in r) + gap for r in rows if r)
    o = Image.new("RGB", (w, h), (18, 18, 20))
    y = 0
    for r in rows:
        if not r:
            continue
        x = 0
        for i in r:
            o.paste(i, (x, y))
            x += i.width + gap
        y += max(i.height for i in r) + gap
    o.save(out, quality=90)
    return o


def film(pics, out, fps=30):
    """pictures -> mp4"""
    w, h = pics[0].size
    p = subprocess.Popen(["ffmpeg", "-y", "-v", "error", "-f", "rawvideo", "-pix_fmt", "rgb24", "-s", f"{w}x{h}", "-r", str(fps), "-i", "-", "-vf", "pad=ceil(iw/2)*2:ceil(ih/2)*2", "-c:v", "libx264", "-pix_fmt", "yuv420p", "-crf", "22", out], stdin=subprocess.PIPE)
    for i in pics:
        p.stdin.write(i.convert("RGB").tobytes())
    p.stdin.close()
    p.wait()
