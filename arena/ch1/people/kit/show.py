"""show.py: pictures of finished people (make.py must have run), plain grey behind them.
python people/kit/show.py out.png VARGO ELENA                         one row per person: face, front, side, back
python people/kit/show.py out.png VARGO ELENA ROSA --line             next to each other: heads, front, three quarter. 1500 px wide
      --rows head,front,threequarter   which rows   --width 1500   --cols 6   more people: next block below
--spp 20 = how fine, --bg 52,53,57, --from folder = pictures of a trial"""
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
import math
from mathutils import Matrix, Vector
from PIL import Image
import blend
import core
from person import Person

VIEW = dict(front=(0, "body"), side=(90, "body"), back=(180, "body"), threequarter=(-32, "body"), left=(-90, "body"), face=(-14, "head"), facefront=(0, "head"), bust=(-18, "bust"), bustfront=(0, "bust"))
GREY = (52, 53, 57)


class Stand:
    """one dressed person in the scene, out of his finished pictures"""

    def __init__(s, who, folder=None):
        s.who = who
        s.p = p = Person(who)
        s.dir = folder or p.dir
        f = lambda n: os.path.join(s.dir, f"{who}_{n}.png")
        size = Image.open(f("C")).width
        core.pack(list(p.charts.values()), size)
        s.objs = blend.build(p, size)
        m = blend.material("Clothes", f("C"), f("N") if os.path.exists(f("N")) else None, f("R") if os.path.exists(f("R")) else None)
        skin = blend.material("Skin", color=p.skin, rough=0.55)
        for o, _ in s.objs.values():
            o.data.materials.clear()
            o.data.materials.append(m)
        for n, c in p.glow.items():
            g = blend.material("Glow", color=c)
            b = next(q for q in g.node_tree.nodes if q.type == "BSDF_PRINCIPLED")
            b.inputs["Emission Color"].default_value = (*blend.lin(c), 1)
            b.inputs["Emission Strength"].default_value = 1.2
            s.objs[n][0].data.materials[0] = g
        s.blocks = {"Head": blend.head_mesh()[0]}
        s.blocks.update(blend.body_blocks([n for n in ("Torso", "Left Arm", "Right Arm", "Left Leg", "Right Leg") if n not in p.hide()]))
        for o in s.blocks.values():
            o.data.materials.append(skin)
        if p.catalogue_hair:
            h = blend.catalogue_hair(p)
            if h:
                s.blocks["Hair"] = h
        s.plates = {}
        if not p.d.get("noface"):
            s.plates = blend.face_plates()
            fm = blend.material("Face", color=p.skin, over=f("F"), rough=0.55)
            for o, _ in s.plates.values():
                o.data.materials.append(fm)
        s.show("open", "rest")
        s.hide = set(p.d.get("hidden", [])) | ({"HoodDown"} if "HoodUp" in s.objs else set())
        if "Prop_Umbrella" in s.objs:
            s.raise_arm()
        for n, (o, _) in s.objs.items():
            o.hide_render = n in s.hide
        k = p.d.get("scale", 1)
        if k != 1:  # feet stay on the ground
            M = Matrix.Translation((0, 0, -3)) @ Matrix.Scale(k, 4) @ Matrix.Translation((0, 0, 3))
            for o in s.all():
                o.matrix_world = M @ o.matrix_world
        bpy.context.view_layer.update()

    def raise_arm(s):
        """the hand with the umbrella: arm to the front and a little to the middle"""
        S = Vector((-1.0, 0, 0.72))  # shoulder
        M = Matrix.Translation(S) @ Matrix.Rotation(math.radians(-43), 4, "Z") @ Matrix.Rotation(math.radians(-72), 4, "X") @ Matrix.Translation(-S)
        for n, (o, i) in s.objs.items():
            if i["block"] == "Right Arm":
                o.matrix_world = M @ o.matrix_world
        if "Right Arm" in s.blocks:
            s.blocks["Right Arm"].matrix_world = M @ s.blocks["Right Arm"].matrix_world

    def all(s):
        return [o for o, _ in s.objs.values()] + list(s.blocks.values()) + [o for o, _ in s.plates.values()]

    def show(s, e, m):
        for n, (o, _) in s.plates.items():
            o.hide_render = n not in ("Eyes_" + e, "Mouth_" + m)

    def go(s):
        for o in s.all():
            bpy.data.objects.remove(o)


def studio(who, folder=None, spp=20):
    blend.start()
    blend.studio(spp)
    bpy.data.objects["Floor"].hide_render = True
    return [Stand(w, folder) for w in who]


def shoot(path, w, h, spp, ss=1.0):
    sc = bpy.context.scene
    sc.cycles.samples = spp
    sc.render.film_transparent = True
    sc.render.image_settings.color_mode = "RGBA"
    sc.render.resolution_x, sc.render.resolution_y = int(w * ss), int(h * ss)
    sc.render.resolution_percentage = 100
    sc.render.filepath = path
    sc.render.image_settings.file_format = "PNG"
    bpy.ops.render.render(write_still=True)
    return Image.open(path).convert("RGBA").resize((w, h), Image.LANCZOS)


def picture(view, w, h, spp, tmp, ss=1.0, hat=True):
    """one person from one side, the lamps turn with the camera"""
    t, kind = VIEW[view]
    asp = w / h
    need = {"body": 4.3, "bust": 3.0, "head": 2.35 if hat else 1.75}[kind]
    tall = {"body": 6.9, "bust": 3.9, "head": 2.2 if hat else 1.95}[kind]
    dist = {"body": 17.5, "bust": 12, "head": 8}[kind]
    lens = dist * 36 / (max(tall, need / asp) if asp < 1 else max(need, tall * asp))  # studs that fit into the long side
    c, d, up = {"body": ((0, -0.22, 0), 17.5, 1.3), "bust": ((0, 1.0, 0), 12, 0.5), "head": ((0, 1.72 if hat else 1.50, 0), 8, 0.20)}[kind]
    blend.look(bpy.data.objects["Pivot"], bpy.data.objects["Cam"], t, c, d, up, lens)
    return shoot(tmp, w, h, spp, ss)


# ---------------------------------------------------------------- line up
ROW = {"head": (0, 2.75, 1.78), "front": (0, 6.45, -0.05), "threequarter": (-30, 6.45, -0.05), "back": (180, 6.45, -0.05), "backquarter": (150, 6.45, -0.05), "side": (90, 6.45, -0.05)}  # turn, studs high, middle


def line(who, rows, width, cols, spp, folder, out, bg):
    """everybody next to each other in one picture per row"""
    S = studio(who, folder, spp)
    sc = bpy.context.scene
    for o in list(bpy.data.objects):
        if o.type == "LIGHT":
            bpy.data.objects.remove(o)
    for d, en in (((0.45, 0.75, -0.62), 2.9), ((-0.78, 0.55, -0.25), 1.0), ((-0.3, -0.75, -0.6), 2.4)):  # the same light for all of them
        s = bpy.data.lights.new("Sun", "SUN")
        s.energy, s.angle = en, 0.30
        o = bpy.data.objects.new("Sun", s)
        sc.collection.objects.link(o)
        o.rotation_euler = Vector(d).to_track_quat("-Z", "Y").to_euler()
    cam = bpy.data.objects["Cam"]
    cam.data.type = "ORTHO"
    base = [[(o, o.matrix_world.copy()) for o in s.all()] for s in S]
    n = min(cols, len(S))
    cell = width / n
    strips = []
    for a in range(0, len(S), n):
        for r in rows:
            turn, tall, mid = ROW[r]
            k = 4.62 if r != "head" else 2.55  # studs per person
            h = int(round(cell / k * tall))
            for i, b in enumerate(base):
                x = (i - a) * k if a <= i < a + n else 4000 + i * 20
                M = Matrix.Translation((x, 0, 0)) @ Matrix.Rotation(math.radians(turn), 4, "Z")
                for o, w in b:
                    o.matrix_world = M @ w
            cam.data.ortho_scale = max(k * n, k / cell * h)
            x = (n - 1) / 2 * k
            cam.location = (x, -60, mid + (4.2 if r != "head" else 1.2))
            cam.rotation_euler = (Vector((x, 0, mid)) - cam.location).to_track_quat("-Z", "Y").to_euler()
            strips.append(shoot(out + ".tmp.png", width, h, spp))
    os.remove(out + ".tmp.png")
    im = Image.new("RGB", (width, sum(s.height for s in strips)), bg)
    y = 0
    for s in strips:
        im.paste(s, (0, y), s)
        y += s.height
    im.save(out)


def main():
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("out")
    ap.add_argument("who", nargs="+")
    ap.add_argument("--line", action="store_true")
    ap.add_argument("--rows", default="head,front,threequarter")
    ap.add_argument("--width", type=int, default=1500)
    ap.add_argument("--cols", type=int, default=8)
    ap.add_argument("--views", default="face,front,side,back")
    ap.add_argument("--size", default="420x620")
    ap.add_argument("--spp", type=int, default=20)
    ap.add_argument("--bg", default="52,53,57")
    ap.add_argument("--from", dest="folder", help="folder with the pictures of a trial")
    a = ap.parse_args()
    bg = tuple(map(int, a.bg.split(",")))
    if a.line:
        return line(a.who, a.rows.split(","), a.width, a.cols, a.spp, a.folder, a.out, bg)
    w, h = map(int, a.size.split("x"))
    V = a.views.split(",")
    studio([], None, a.spp)
    out = Image.new("RGB", (w * len(V), h * len(a.who)), bg)
    for j, who in enumerate(a.who):
        s = Stand(who, a.folder)
        for i, v in enumerate(V):
            c = picture(v, w, h, a.spp, a.out + ".tmp.png", 1, bool(s.p.d.get("hat")))
            out.paste(c, (i * w, j * h), c)
        s.go()
        print("shown", who, flush=True)
    os.remove(a.out + ".tmp.png")
    out.save(a.out)


if __name__ == "__main__":
    main()
