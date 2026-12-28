"""gun_icons.py [OUTDIR [NAME ..]]: the pictures of the guns on SWAP and on the ring: side view of our own models, drawn from their triangles, pure white on clear.
Gun_<X>.png   512 x 512, muzzle up to the right at 38 degrees (fills a round button like the knife)
Row_<X>.png   512 x 192, lying, muzzle to the right (the ring)
Between two parts a thin clear line stays (magazine, slide, stock), else a gun of this size is only a blot."""
import sys, math
from pathlib import Path
import numpy as np
from PIL import Image, ImageDraw, ImageFilter

HERE = Path(__file__).resolve().parent
CH1, GUNS = HERE.parent, HERE.parent.parent / "guns"
sys.path.insert(0, str(CH1 / "tools"))
import meshes  # noqa: E402

LOOKS = GUNS / "blender" / "looks"
# In some of these files a part lies in its own axes, not in those of the gun: it is turned around its own middle, as the CFrames of the parts in the game say (ReplicatedStorage.Guns)
BACK, OVER, UPRIGHT = np.diag([-1.0, 1, -1]), np.diag([1.0, -1, -1]), np.array([[-1.0, 0, 0], [0, 0, -1], [0, -1, 0]])
TURN = {"USP_Compact": {"*": BACK}, "DesertEagle": {"*": BACK}, "AKM": {"Mag": OVER}, "R870": {"SP2": UPRIGHT, "SP3": UPRIGHT}}
# name: file, parts that are not drawn, parts that get a clear line around them
SETS = {
    "AKM": (LOOKS / "AKM/AKM.fbx", (), ("Mag",)),
    "USP": (LOOKS / "USP_Compact/USP_Compact.fbx", (), ("Slide",)),
    "USPSD": (LOOKS / "USP_Compact/USP_Compact.fbx", (), ("Slide",)),
    "Deagle": (LOOKS / "DesertEagle/DesertEagle.fbx", (), ("Slide",)),
    "Uzi": (LOOKS / "Uzi/Uzi.fbx", (), ("Mag",)),
    "R870": (LOOKS / "R870/R870.fbx", (), ("Pump",)),
    "AWM": (CH1 / "guns/awm/GunAWM.fbx", ("Rounds",), ("Magazine",)),
    "M4A1": (CH1 / "guns/m4a1/GunM4A1.fbx", ("Rounds",), ("Magazine",)),
    "Knife": (GUNS / "blender/knife/M_KnifeTac.fbx", (), ()),  # only lying: the round button has its own knife
}
BIG = 1024


def side(path, leave):
    """{part: triangles (n, 3, 2)}: x = along the barrel, muzzle to the right, y = up"""
    out = {}
    for m in meshes.read_fbx(path):
        name = m["name"] if isinstance(m, dict) else m[0]
        pos = np.asarray(m["pos"] if isinstance(m, dict) else m[1], float).reshape(-1, 3, 3)
        turn = TURN.get(Path(path).stem, {})
        turn = turn.get(name, turn.get("*"))
        if turn is not None:
            mid = (pos.reshape(-1, 3).min(0) + pos.reshape(-1, 3).max(0)) / 2
            pos = (pos - mid) @ turn.T + mid
        if name not in leave:
            out[name] = pos
    every = np.concatenate([p.reshape(-1, 3) for p in out.values()])
    size = every.max(0) - every.min(0)
    if size[1] > size[0] and size[1] > size[2]:  # the knife stands on its end
        return {n: np.stack([p[..., 1], p[..., 2]], -1) for n, p in out.items()}
    long = 2 if size[2] > size[0] else 0
    flip = -1 if long == 2 else 1  # Roblox: the barrel looks along -Z
    return {n: np.stack([p[..., long] * flip, p[..., 1]], -1) for n, p in out.items()}


def paint(parts, line, w, h, turn, margin, gap):
    """white silhouette in a picture w x h, turned by `turn` degrees, as big as it fits"""
    a = math.radians(turn)
    R = np.array([[math.cos(a), -math.sin(a)], [math.sin(a), math.cos(a)]])
    pts = {n: p @ R.T for n, p in parts.items()}
    every = np.concatenate([p.reshape(-1, 2) for p in pts.values()])
    lo, hi = every.min(0), every.max(0)
    up = BIG / max(w, h)
    W, H = round(w * up), round(h * up)
    k = min((W - 2 * margin * up) / (hi - lo)[0], (H - 2 * margin * up) / (hi - lo)[1])
    mid = (lo + hi) / 2

    def draw(names):
        im = Image.new("L", (W, H), 0)
        d = ImageDraw.Draw(im)
        for n in names:
            q = (pts[n] - mid) * k
            for t in q:
                d.polygon([(W / 2 + x, H / 2 - y) for x, y in t], fill=255)
        return im
    whole = draw(pts)
    for n in line:
        if n in pts:
            part = draw([n])
            ring = part
            for _ in range(max(1, round(gap * up / 2))):  # one pixel wider every time: much quicker than one big filter
                ring = ring.filter(ImageFilter.MaxFilter(3))
            ring = Image.fromarray(np.where((np.asarray(ring) > 128) & (np.asarray(part) < 128), 255, 0).astype("uint8"))
            whole = Image.fromarray(np.minimum(np.asarray(whole), 255 - np.asarray(ring)))
    small = whole.resize((w, h), Image.LANCZOS)
    return Image.merge("RGBA", (Image.new("L", (w, h), 255),) * 3 + (small,))


def main():
    out = Path(sys.argv[1]) if len(sys.argv) > 1 else CH1 / "assets/files"
    out.mkdir(parents=True, exist_ok=True)
    only = sys.argv[2:]
    for name, (path, leave, line) in SETS.items():
        if only and name not in only:
            continue
        parts = side(path, leave)
        if name == "USPSD":  # the can of the silenced one: a tube in front of the barrel
            b = parts["Barrel"].reshape(-1, 2)
            x, y0, y1 = b[:, 0].max(), *np.percentile(b[b[:, 0] > b[:, 0].max() - 0.03][:, 1], (0, 100))
            m, r, L = (y0 + y1) / 2, 0.062, 0.62
            q = np.array([[x - 0.02, m - r], [x + L, m - r], [x + L, m + r], [x - 0.02, m + r]])
            parts["Can"] = np.array([[q[0], q[1], q[2]], [q[0], q[2], q[3]]])
            line = line + ("Can",)
        if name != "Knife":
            paint(parts, line, 512, 512, 38, 6, 9).save(out / f"Icon_Gun_{name}.png")
        paint(parts, line, 512, 192, 0, 6, 6).save(out / f"Ui_Row_{name}.png")
        every = np.concatenate([p.reshape(-1, 2) for p in parts.values()])
        print(name, len(parts), "parts", np.round(every.max(0) - every.min(0), 2))


if __name__ == "__main__":
    main()
