#!/usr/bin/env python3
"""blocks.py IN.json OUT.png [--every 6] [--view side|front|34|back] [--cols 10] [--size 170] [--follow]: draws the frames of blocks.luau as a contact sheet (blocks and the outline of the gun), no engine"""
import argparse, json, math
import numpy as np
from PIL import Image, ImageDraw
BOX = {"torso": (2.06, 2, 1.12, (38, 40, 52)), "head": (1.2, 1.2, 1.2, (196, 150, 112)), "ra": (1, 2, 1, (196, 150, 112)), "la": (1, 2, 1, (176, 132, 98)), "rl": (1, 2, 1, (52, 70, 120)), "ll": (1, 2, 1, (44, 60, 104))}
# guns as a few boxes: size, middle (gun space, -z along the barrel)
GUNS = {
    "rifle": [((0.16, 0.34, 1.5), (0, 0.22, -0.45)), ((0.10, 0.10, 1.6), (-0.02, 0.23, -2.0)), ((0.14, 0.22, 1.1), (0, 0.16, -1.55)), ((0.12, 0.55, 0.22), (0, -0.2, 0)), ((0.12, 0.9, 0.35), (-0.01, -0.25, -0.85)), ((0.13, 0.34, 1.2), (0, 0.05, 0.85))],
    "shotgun": [((0.15, 0.32, 1.1), (0, 0.32, -0.5)), ((0.10, 0.12, 1.7), (0.02, 0.38, -1.8)), ((0.16, 0.2, 0.9), (0.02, 0.27, -1.5)), ((0.12, 0.5, 0.25), (0, -0.1, 0.05)), ((0.13, 0.4, 1.1), (0, 0.0, 0.8))],
    "uzi": [((0.2, 0.32, 1.2), (0, 0.42, -0.25)), ((0.09, 0.09, 0.4), (0, 0.41, -0.95)), ((0.15, 0.95, 0.28), (0.02, -0.12, -0.02))],
    "pistol": [((0.16, 0.2, 1.05), (0, 0.4, -0.3)), ((0.15, 0.6, 0.3), (0, 0.02, 0))],
}
FACES = [(0, 1, 3, 2), (4, 6, 7, 5), (0, 4, 5, 1), (2, 3, 7, 6), (0, 2, 6, 4), (1, 5, 7, 3)]


def mat(c):
    return np.array([[c[3], c[4], c[5]], [c[6], c[7], c[8]], [c[9], c[10], c[11]]]), np.array(c[:3])


def corners(c, size, off=(0, 0, 0)):
    M, p = mat(c)
    s = np.array(size) / 2
    v = np.array([[x, y, z] for x in (-1, 1) for y in (-1, 1) for z in (-1, 1)]) * s + np.array(off)
    return v @ M.T + p


def main():
    a = argparse.ArgumentParser(description=__doc__)
    a.add_argument("src"), a.add_argument("out")
    a.add_argument("--every", type=int, default=6)
    a.add_argument("--view", default="side")
    a.add_argument("--cols", type=int, default=10)
    a.add_argument("--size", type=int, default=170)
    a.add_argument("--start", type=float, default=0)
    a.add_argument("--stop", type=float, default=1e9)
    a.add_argument("--still", action="store_true", help="the camera does not follow him")
    o = a.parse_args()
    d = json.load(open(o.src))
    F = d["frames"]
    t0 = F[0]["t"]
    F = [f for f in F if o.start <= f["t"] - t0 <= o.stop][:: o.every]
    ang = {"front": 180, "side": 90, "34": 145, "back": 0, "left": 270}[o.view]
    cy, sy = math.cos(math.radians(ang)), math.sin(math.radians(ang))
    S = o.size
    k = S / 6.6
    rows = (len(F) + o.cols - 1) // o.cols
    sheet = Image.new("RGB", (S * o.cols, S * rows), (118, 124, 132))
    light = np.array([0.35, 0.8, 0.45])
    light /= np.linalg.norm(light)
    base = None
    for n, f in enumerate(F):
        im = Image.new("RGB", (S, S), (150, 156, 164) if (n // o.cols + n) % 2 else (142, 148, 156))
        dr = ImageDraw.Draw(im)
        mid = mat(f["torso"])[1]
        if o.still:
            base = mid if base is None else base
            mid = base
        ground = S - 26
        # camera looks along the turned z axis: right = x', depth = z'
        def P(v):
            q = v - np.array([mid[0], 0, mid[2]])
            x = q[:, 0] * cy + q[:, 2] * -sy
            z = q[:, 0] * sy + q[:, 2] * cy
            return np.stack([S / 2 + x * k, ground - q[:, 1] * k + z * k * 0.10, z], 1)
        dr.rectangle([0, ground, S, S], fill=(104, 108, 112))
        for g in range(-6, 7):  # stripes on the floor every stud
            z = math.floor(mid[2]) + g
            q = P(np.array([[mid[0] - 3, 0, z], [mid[0] + 3, 0, z]]))
            dr.line([tuple(q[0][:2]), tuple(q[1][:2])], fill=(90, 94, 98))
        polys = []
        things = [(corners(f[b], BOX[b][:3]), BOX[b][3]) for b in BOX]
        if "gun" in f:
            for size, off in GUNS[d["kit"]]:
                things.append((corners(f["gun"], size, off), (30, 30, 32)))
        if "mag" in f:
            things.append((corners(f["mag"], (0.14, 0.8, 0.3)), (90, 60, 30)))
        for v, col in things:
            q = P(v)
            for face in FACES:
                p3 = v[list(face)]
                nrm = np.cross(p3[1] - p3[0], p3[2] - p3[0])
                c = v.mean(0)
                if nrm @ (p3.mean(0) - c) < 0:
                    nrm = -nrm
                nrm = nrm / (np.linalg.norm(nrm) + 1e-9)
                zd = nrm[0] * sy + nrm[2] * cy
                if zd <= 0.0 and abs(zd) > 1e-3 and nrm[1] < 0.3:
                    continue
                shade = 0.55 + 0.45 * max(0, nrm @ np.array([light[0] * cy + light[2] * sy, light[1], -light[0] * sy + light[2] * cy]))
                polys.append((q[list(face), 2].mean() + (0.05 if col == (30, 30, 32) else 0), [tuple(x) for x in q[list(face), :2]], tuple(int(min(255, x * shade)) for x in col), face, v is things[1][0] and nrm @ (mat(f["head"])[0] @ np.array([0, 0, -1])) > 0.9))
        polys.sort(key=lambda x: x[0])
        for _, p, col, _, front in polys:
            dr.polygon(p, fill=col, outline=tuple(int(x * 0.6) for x in col))
        H, hp = mat(f["head"])  # eyes and mouth, when one sees his face
        fw = H @ np.array([0, 0, -1])
        if fw[0] * sy + fw[2] * cy > 0.15:
            for ex, ey, w, h in ((-0.22, 0.1, 0.12, 0.16), (0.22, 0.1, 0.12, 0.16), (0, -0.25, 0.3, 0.05)):
                v = np.array([[ex - w / 2, ey - h / 2, -0.61], [ex + w / 2, ey - h / 2, -0.61], [ex + w / 2, ey + h / 2, -0.61], [ex - w / 2, ey + h / 2, -0.61]]) @ H.T + hp
                dr.polygon([tuple(x) for x in P(v)[:, :2]], fill=(20, 18, 18))
        dr.text((3, 2), f"{f['t'] - t0:.2f} {f['label']}", fill=(0, 0, 0))
        sheet.paste(im, ((n % o.cols) * S, (n // o.cols) * S))
    sheet.save(o.out)
    print(o.out, len(F), "pictures")


if __name__ == "__main__":
    main()
