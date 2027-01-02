"""boss.py [OUT.png] [--from FOLDER] [--wide 796] [--spp 48]: the picture of Vargo behind the main menu, out of the finished person (people/VARGO).
The framing of the approved menu (arena/ui/menu_boss.png): 118 px per stud on a 720 high screen, hat at 135, shoulders at 325, he stands on the right and the dark takes him from below.
One warm lamp high on his left as at a door by night, almost nothing else: the brim keeps his forehead dark, the eyes stay readable. Clear ground, so it lies on the dark of the menu.
Run it through: python3 tools/seat.py --mb 1800 -- nice -n 5 python3 ui/boss.py"""
import argparse, math, os, subprocess, sys

HERE = os.path.dirname(os.path.abspath(__file__))
KIT = os.path.join(HERE, "..", "people", "kit")
VENV = os.environ.get("KIT_PYTHON", "/tmp/claude-0/s/397983799441/scratchpad/bl/venv/bin/python")
try:
    import bpy
except ImportError:
    sys.exit(subprocess.call([VENV, os.path.abspath(__file__)] + sys.argv[1:]))
sys.dont_write_bytecode = True
sys.path.insert(0, KIT)
import numpy as np
from mathutils import Vector
from PIL import Image
import blend
import show

W, H = 560, 720  # px of the 1280 x 720 canvas this picture covers: right part, whole height
PX = 118.0  # px per stud
SHOULDER = 325  # canvas y of the shoulder line (z = 1)


def lamp(kind, at, to, energy, size, color):
    L = bpy.data.lights.new("L", kind)
    L.energy, L.color = energy, color
    if kind == "AREA":
        L.size = size
    o = bpy.data.objects.new("L", L)
    bpy.context.scene.collection.objects.link(o)
    o.location = at
    o.rotation_euler = (Vector(to) - Vector(at)).to_track_quat("-Z", "Y").to_euler()


def main():
    ap = argparse.ArgumentParser(description=__doc__)
    ap.add_argument("out", nargs="?", default=os.path.join(HERE, "..", "assets", "files", "Ui_Boss.png"))
    ap.add_argument("--from", dest="folder")
    ap.add_argument("--wide", type=int, default=796)
    ap.add_argument("--spp", type=int, default=48)
    ap.add_argument("--turn", type=float, default=7)
    a = ap.parse_args()
    show.studio(["VARGO"], a.folder, a.spp)
    sc = bpy.context.scene
    for o in list(bpy.data.objects):
        if o.type == "LIGHT":
            bpy.data.objects.remove(o)
    bg = next(n for n in sc.world.node_tree.nodes if n.type == "BACKGROUND")
    bg.inputs[0].default_value, bg.inputs[1].default_value = (0.10, 0.12, 0.17, 1), 0.10  # night
    lamp("AREA", (6.2, -8.4, 4.9), (0.2, 0, 1.0), 1900, 1.8, (1.0, 0.68, 0.38))  # the lamp over the door, so low that the brim shades only his forehead
    lamp("AREA", (-7.5, -6.5, 1.2), (0, 0, 1.0), 150, 5.0, (0.70, 0.78, 1.0))  # what the street gives back
    lamp("AREA", (-4.5, 6.5, 5.5), (0, 0, 1.2), 520, 1.2, (1.0, 0.80, 0.58))  # an edge of light, so hat and shoulder come off the dark
    cam = bpy.data.objects["Cam"]
    dist = 15.0
    middle = 1 + (SHOULDER - H / 2) / PX  # stud height of the middle of the picture
    turn = math.radians(a.turn)
    cam.location = (math.sin(turn) * -dist, -math.cos(turn) * dist, middle - 1.1)  # a little from below
    cam.rotation_euler = (Vector((0, 0, middle)) - cam.location).to_track_quat("-Z", "Y").to_euler()
    cam.data.sensor_fit = "VERTICAL"
    cam.data.sensor_height = 24
    cam.data.lens = 24 * dist / (H / PX)
    h = round(a.wide * H / W)
    im = show.shoot(a.out + ".tmp.png", a.wide, h, a.spp)
    os.remove(a.out + ".tmp.png")
    p = np.asarray(im).astype(float)
    y = np.linspace(0, 1, h)[:, None]
    fall = np.clip((y - 0.52) / 0.44, 0, 1)
    p[..., 3] *= 1 - fall * fall * (3 - 2 * fall)  # the dark takes him from the belt down
    edge = p[..., 3] < 1  # a clear pixel has the colour of the ground, else a bright rim when it is made smaller
    p[edge, :3] = (14, 14, 15)
    Image.fromarray(p.astype("uint8")).save(a.out)
    print("boss", a.out, im.size)


if __name__ == "__main__":
    main()
