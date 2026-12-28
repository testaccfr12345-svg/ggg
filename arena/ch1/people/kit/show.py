"""show.py: pictures of finished people (make.py must have run): python people/kit/show.py out.png VARGO ELENA [--views face,front,side,back] [--size 420x640] [--spp 20] [--bg 52,53,57]
One row per person, one column per view. Plain grey behind them. views: face, front, side, back, threequarter, bust, faces (three expressions)"""
import os
import subprocess
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
VENV = os.environ.get("KIT_PYTHON", "/tmp/claude-0/s/397983799441/scratchpad/bl/venv/bin/python")
try:
    import bpy
except ImportError:
    sys.exit(subprocess.call(["nice", "-n", "10", VENV, os.path.abspath(__file__)] + sys.argv[1:]))
os.environ.setdefault("OPENBLAS_NUM_THREADS", "2")
sys.dont_write_bytecode = True
sys.path.insert(0, HERE)
import argparse
from PIL import Image
import blend
import core
from person import Person

VIEW = dict(front=(0, "body"), side=(90, "body"), back=(180, "body"), threequarter=(-32, "body"), left=(-90, "body"), face=(-14, "head"), facefront=(0, "head"), bust=(-18, "bust"), bustfront=(0, "bust"))


class Stand:
    """one dressed person in the scene, out of his finished pictures"""

    def __init__(s, who, folder=None):
        s.p = p = Person(who)
        s.dir = folder or p.dir
        f = lambda n: os.path.join(s.dir, f"{who}_{n}.png")
        size = Image.open(f("C")).width
        core.pack(list(p.charts.values()), size)
        s.objs = blend.build(p, size)
        m = blend.material("Clothes", f("C"), f("N") if os.path.exists(f("N")) else None, f("R") if os.path.exists(f("R")) else None)
        skin = blend.material("Skin", color=p.skin, rough=0.55)
        fm = blend.material("Face", color=p.skin, over=f("F"), rough=0.55)
        for o, _ in s.objs.values():
            o.data.materials.clear()
            o.data.materials.append(m)
        s.blocks = {"Head": blend.head_mesh()[0]}
        s.blocks.update(blend.body_blocks([n for n in ("Torso", "Left Arm", "Right Arm", "Left Leg", "Right Leg") if n not in p.hide()]))
        for o in s.blocks.values():
            o.data.materials.append(skin)
        s.plates = blend.face_plates()
        for o, _ in s.plates.values():
            o.data.materials.append(fm)
        s.show("open", "rest")

    def show(s, e, m):
        for n, (o, _) in s.plates.items():
            o.hide_render = n not in ("Eyes_" + e, "Mouth_" + m)

    def go(s):
        for o in [o for o, _ in s.objs.values()] + list(s.blocks.values()) + [o for o, _ in s.plates.values()]:
            bpy.data.objects.remove(o)


def picture(piv, cam, view, w, h, spp, tmp, ss=1.0, hat=True):
    t, kind = VIEW[view]
    sc = bpy.context.scene
    asp = w / h
    need = {"body": 4.3, "bust": 3.0, "head": 2.35 if hat else 1.75}[kind]
    tall = {"body": 6.9, "bust": 3.9, "head": 2.2 if hat else 1.95}[kind]
    dist = {"body": 17.5, "bust": 12, "head": 8}[kind]
    lens = dist * 36 / (max(tall, need / asp) if asp < 1 else max(need, tall * asp))  # studs that fit into the long side
    c, d, up = {"body": ((0, -0.22, 0), 17.5, 1.3), "bust": ((0, 1.0, 0), 12, 0.5), "head": ((0, 1.72 if hat else 1.50, 0), 8, 0.20)}[kind]
    blend.look(piv, cam, t, c, d, up, lens)
    sc.cycles.samples = spp
    sc.render.film_transparent = True
    sc.render.image_settings.color_mode = "RGBA"
    sc.render.resolution_x, sc.render.resolution_y = int(w * ss), int(h * ss)
    sc.render.resolution_percentage = 100
    sc.render.filepath = tmp
    sc.render.image_settings.file_format = "PNG"
    bpy.ops.render.render(write_still=True)
    return Image.open(tmp).convert("RGBA").resize((w, h), Image.LANCZOS)


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("out")
    ap.add_argument("who", nargs="+")
    ap.add_argument("--views", default="face,front,side,back")
    ap.add_argument("--size", default="420x620")
    ap.add_argument("--spp", type=int, default=20)
    ap.add_argument("--bg", default="52,53,57")
    ap.add_argument("--from", dest="folder", help="folder with the pictures of a trial")
    ap.add_argument("--cols", type=int, default=0, help="people next to each other (one view): how many in a row")
    a = ap.parse_args()
    w, h = map(int, a.size.split("x"))
    V = a.views.split(",")
    blend.start()
    piv, cam = blend.studio(a.spp)
    bpy.data.objects["Floor"].hide_render = True
    cells = []
    for who in a.who:
        s = Stand(who, a.folder)
        row = []
        for v in V:
            if v == "faces":
                for e, m in (("open", "rest"), ("worry", "a"), ("hard", "hard")):
                    s.show(e, m)
                    row.append(picture(piv, cam, "facefront", w, h, a.spp, a.out + ".tmp.png", 1, bool(s.p.d.get("hat"))))
                s.show("open", "rest")
            else:
                row.append(picture(piv, cam, v, w, h, a.spp, a.out + ".tmp.png", 1, bool(s.p.d.get("hat"))))
        cells.append(row)
        s.go()
        print("shown", who, flush=True)
    os.remove(a.out + ".tmp.png")
    if a.cols:
        flat = [c for r in cells for c in r]
        cells = [flat[i : i + a.cols] for i in range(0, len(flat), a.cols)]
    n = max(len(r) for r in cells)
    out = Image.new("RGB", (w * n, h * len(cells)), tuple(map(int, a.bg.split(","))))
    for j, r in enumerate(cells):
        for i, c in enumerate(r):
            out.paste(c, (i * w, j * h), c)
    out.save(a.out)


if __name__ == "__main__":
    main()
