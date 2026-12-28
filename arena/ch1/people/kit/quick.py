"""quick.py: a look at people in seconds, without Blender (numpy and pillow are enough): python people/kit/quick.py out.png VARGO ELENA [--turns -24,156] [--cols 8] [--px 230x340] [--part body|head|bust] [--state open,rest]
Paints small pictures and draws the triangles itself. Good for shape, colours, holes, faces. The real light: show.py or the engine.
--line: heads, front and three quarter next to each other, 1500 px wide. --built: takes the finished pictures of make.py instead of painting."""
import os
import sys

os.environ.setdefault("OPENBLAS_NUM_THREADS", "1")
sys.dont_write_bytecode = True
HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
import argparse
import numpy as np
from PIL import Image
import core
import face
from person import Person, BLOCKS

NPC = os.environ.get("KIT_NPC", os.path.join(HERE, "../../../npc/rbx"))
SUNS = [(np.array([0.45, -0.62, 0.75]), 0.62), (np.array([-0.78, -0.25, 0.55]), 0.22), (np.array([-0.3, -0.6, -0.75]), 0.40)]  # they shine this way (Roblox axes, he looks along -z)
AMBIENT = 0.40
SHOW = set()  # hidden pieces that shall be seen


def corner_normals(V, T, angle=46):
    """smooth inside of a face group, sharp at corners, big faces win"""
    P = V[T]
    n = np.cross(P[:, 1] - P[:, 0], P[:, 2] - P[:, 0])
    L = np.linalg.norm(n, axis=1)
    fn = n / np.maximum(L, 1e-12)[:, None]
    N = np.repeat(fn[:, None], 3, 1)
    vi = T.reshape(-1)
    order = np.argsort(vi, kind="stable")
    v = vi[order]
    f = order // 3
    st = np.flatnonzero(np.r_[True, v[1:] != v[:-1]])
    en = np.r_[st[1:], len(v)]
    c = np.cos(np.radians(angle))
    for a, b in zip(st, en):
        if b - a < 2:
            continue
        q = f[a:b]
        F = fn[q]
        w = ((F @ F.T) > c) * L[q][None]
        R = w @ F
        R /= np.maximum(np.linalg.norm(R, axis=1, keepdims=True), 1e-12)
        N[q, order[a:b] % 3] = R
    return N


def parts(who, tex, state, built=False):
    """[(corners [t, 3, 3], normals, uv, picture)] in studs, Roblox axes, torso middle = 0"""
    p = Person(who)
    ch = list(p.charts.values())
    if built:
        C = np.asarray(Image.open(os.path.join(p.dir, who + "_C.png")).convert("RGB"), np.float32) / 255
        tex = C.shape[0]
        core.pack(ch, tex)
    else:
        core.pack(ch, tex)
        C, _, _ = core.paint_all(ch, tex, p.seed)
    out = []
    skin = np.array(p.skin, np.float32)[None, None] / 255
    up = "Prop_Umbrella" in p.pieces  # he holds it: arm to the front and a little to the middle
    a, b = np.radians(72), np.radians(43)
    TURN = np.array([[np.cos(b), 0, np.sin(b)], [0, 1, 0], [-np.sin(b), 0, np.cos(b)]]) @ np.array([[1, 0, 0], [0, np.cos(a), -np.sin(a)], [0, np.sin(a), np.cos(a)]])
    S = np.array([1.0, 0.72, 0])  # shoulder

    def at(V, block):
        V = V + np.array(BLOCKS[block])
        return (V - S) @ TURN.T + S if up and block == "Right Arm" else V
    for name, q in p.pieces.items():
        if (name == "HoodDown" and "HoodUp" in p.pieces or name in p.d.get("hidden", [])) and name not in SHOW:
            continue
        V, T, uv, _ = core.triangles(q["grids"], tex)
        pic = C if name not in p.glow else np.array(p.glow[name], np.float32)[None, None] / 255
        out.append((at(V, q["block"]), T, uv, pic))
    sys.path.insert(0, NPC)
    import rbxmesh
    _, V, _, _, T = rbxmesh.load(os.path.join(NPC, "head.mesh"))
    V, T = np.array(V, float), np.array(T, int)
    key = np.round(V / 2e-5).astype(np.int64)
    _, first, inv = np.unique(key, axis=0, return_index=True, return_inverse=True)
    out.append((V[first] + [0, 1.5, 0], inv.reshape(-1)[T], np.zeros((len(T), 3, 2)), skin))
    for n in BLOCKS:
        if n == "Head" or n in p.hide():
            continue
        hx = 1.0 if n == "Torso" else 0.5
        V = np.array([[x, y, z] for x in (-hx, hx) for y in (-1, 1) for z in (-0.5, 0.5)], float)
        T = np.array([[0, 1, 3], [0, 3, 2], [4, 6, 7], [4, 7, 5], [0, 4, 5], [0, 5, 1], [2, 3, 7], [2, 7, 6], [0, 2, 6], [0, 6, 4], [1, 5, 7], [1, 7, 3]])
        out.append((at(V, n), T, np.zeros((12, 3, 2)), skin))
    if not p.d.get("noface"):
        S = np.asarray(face.sheet(p.d, state), np.float32) / 255
        S = S[..., :3] * S[..., 3:] + skin * (1 - S[..., 3:])
        for n, P, U, V_ in face.plates():
            if n not in ("Eyes_" + state[0], "Mouth_" + state[1]):
                continue
            a, b = P.shape[:2]
            i = (np.arange(a - 1)[:, None] * b + np.arange(b - 1)[None]).reshape(-1)
            T = np.concatenate([np.stack([i, i + b, i + b + 1], 1), np.stack([i, i + b + 1, i + 1], 1)])
            uv = np.stack(np.meshgrid(U, V_, indexing="ij"), 2).reshape(-1, 2)
            out.append((P.reshape(-1, 3) + [0, 1.5, 0], T, uv[T], S))
    k = p.d.get("scale", 1)
    return [((V + [0, 3, 0]) * k - [0, 3, 0], T, corner_normals(V, T), uv, pic) for V, T, uv, pic in out], sum(g.tris() for q in p.pieces.values() for g in q["grids"])


def draw(M, turn, w, h, tall, mid, pitch=6):
    """z buffer, seen from the front (turn 0), w x h pixels, tall studs high"""
    a, b = np.radians(turn), np.radians(pitch)
    R = np.array([[np.cos(a), 0, np.sin(a)], [0, 1, 0], [-np.sin(a), 0, np.cos(a)]])
    X = np.array([[-1, 0, 0], [0, np.cos(b), np.sin(b)], [0, np.sin(b), -np.cos(b)]])  # right, up, towards the eye
    X[1], X[2] = np.array([0, np.cos(b), np.sin(b)]), np.array([0, np.sin(b), -np.cos(b)])
    s = h / tall
    Z = np.full((h, w), -1e9, np.float32)
    I = np.zeros((h, w, 4), np.float32)
    for V, T, N, uv, pic in M:
        Q = (V @ R.T - [0, mid, 0]) @ X.T
        S = np.stack([w / 2 + Q[:, 0] * s, h / 2 - Q[:, 1] * s, Q[:, 2]], 1)[T]
        E1, E2 = S[:, 1, :2] - S[:, 0, :2], S[:, 2, :2] - S[:, 0, :2]
        D = E1[:, 0] * E2[:, 1] - E1[:, 1] * E2[:, 0]
        Nw = N @ R.T
        li = AMBIENT + sum(np.clip(-(Nw @ (d / np.linalg.norm(d))), 0, 1) * e for d, e in SUNS)
        H, W_ = pic.shape[:2]
        for t in np.flatnonzero(D < -1e-9):  # y runs down: faces to the eye have a negative area
            A = S[t]
            x0, y0 = np.maximum(np.floor(A[:, :2].min(0)).astype(int), 0)
            x1, y1 = np.minimum(np.ceil(A[:, :2].max(0)).astype(int) + 1, (w, h))
            if x1 <= x0 or y1 <= y0:
                continue
            gx, gy = np.meshgrid(np.arange(x0, x1) + 0.5, np.arange(y0, y1) + 0.5)
            u = ((gx - A[0, 0]) * E2[t, 1] - (gy - A[0, 1]) * E2[t, 0]) / D[t]
            v = ((gy - A[0, 1]) * E1[t, 0] - (gx - A[0, 0]) * E1[t, 1]) / D[t]
            k = 1 - u - v
            m = (u >= -1e-6) & (v >= -1e-6) & (k >= -1e-6)
            if not m.any():
                continue
            u, v, k = u[m], v[m], k[m]
            z = k * A[0, 2] + u * A[1, 2] + v * A[2, 2]
            yy, xx = np.nonzero(m)
            yy, xx = yy + y0, xx + x0
            f = z > Z[yy, xx]
            if not f.any():
                continue
            u, v, k, yy, xx = u[f], v[f], k[f], yy[f], xx[f]
            Z[yy, xx] = z[f]
            q = uv[t]
            tu, tv = k * q[0, 0] + u * q[1, 0] + v * q[2, 0], k * q[0, 1] + u * q[1, 1] + v * q[2, 1]
            c = pic[np.clip(((1 - tv) * H).astype(int), 0, H - 1), np.clip((tu * W_).astype(int), 0, W_ - 1)]
            l = k * li[t, 0] + u * li[t, 1] + v * li[t, 2]
            I[yy, xx, :3] = c * l[:, None]
            I[yy, xx, 3] = 1
    return I


PART = {"body": (6.6, -0.12), "head": (2.5, 1.75), "bust": (3.7, 1.15)}


def cell(im, M, turn, x, y, w, h, tall, mid, ss=2):
    I = draw(M, turn, w * ss, h * ss, tall, mid).reshape(h, ss, w, ss, 4).mean((1, 3))
    c = Image.fromarray((np.clip(I[..., :3] / np.maximum(I[..., 3:], 1e-6), 0, 1) * 255).astype(np.uint8))
    im.paste(c, (x, y), Image.fromarray((I[..., 3] * 255).astype(np.uint8)))


def line(a):
    n = len(a.who)
    w = a.width // n
    ROWS = [(0, 2.55, 1.78, 2.35), (0, 6.35, -0.08, 4.45), (-30, 6.35, -0.08, 4.45)]  # turn, studs high, middle, studs wide
    hs = [int(round(w / r[3] * r[1])) for r in ROWS]
    im = Image.new("RGB", (a.width, sum(hs)), (52, 53, 57))
    for i, who in enumerate(a.who):
        M, tr = parts(who, a.tex, a.state.split(","), a.built)
        y = 0
        for (t, tall, mid, _), h in zip(ROWS, hs):
            cell(im, M, t, i * w, y, w, h, tall, mid)
            y += h
        print(who, tr, "triangles", flush=True)
        im.save(a.out)


def main():
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("out")
    ap.add_argument("who", nargs="+")
    ap.add_argument("--turns", default="-24,156")
    ap.add_argument("--cols", type=int, default=8)
    ap.add_argument("--px", default="230x340")
    ap.add_argument("--part", default="body")
    ap.add_argument("--state", default="open,rest")
    ap.add_argument("--tex", type=int, default=512)
    ap.add_argument("--line", action="store_true")
    ap.add_argument("--built", action="store_true")
    ap.add_argument("--width", type=int, default=1500)
    ap.add_argument("--with", dest="also", default="", help="hidden pieces that shall be seen, for example Extra_Scarf")
    a = ap.parse_args()
    SHOW.update(a.also.split(","))
    if a.line:
        return line(a)
    w, h = map(int, a.px.split("x"))
    turns = [float(t) for t in a.turns.split(",")]
    n = len(a.who) * len(turns)
    im = Image.new("RGB", (w * min(a.cols, n), h * -(-n // a.cols)), (52, 53, 57))
    i = 0
    for who in a.who:
        M, tr = parts(who, a.tex, a.state.split(","), a.built)
        for t in turns:
            I = draw(M, t, w * 2, h * 2, *PART[a.part])
            I = I.reshape(h, 2, w, 2, 4).mean((1, 3))
            c = Image.fromarray((np.clip(I, 0, 1) * 255).astype(np.uint8), "RGBA")
            im.paste(Image.fromarray((np.clip(I[..., :3] / np.maximum(I[..., 3:], 1e-6), 0, 1) * 255).astype(np.uint8)), ((i % a.cols) * w, i // a.cols * h), c.getchannel("A"))
            i += 1
        print(who, tr, "triangles", flush=True)
        im.save(a.out)


if __name__ == "__main__":
    main()
