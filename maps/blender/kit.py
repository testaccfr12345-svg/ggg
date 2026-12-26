import sys, math, os, json
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from props import *
R = math.radians
OUT = sys.argv[-1]
os.makedirs(OUT, exist_ok=True)


def bounds():
    mn = [1e9] * 3; mx = [-1e9] * 3
    for o in bpy.data.objects:
        if o.type == "MESH":
            for v in o.data.vertices:
                w = o.matrix_world @ v.co
                for i in range(3):
                    mn[i] = min(mn[i], w[i]); mx[i] = max(mx[i], w[i])
    return mn, mx


def finish(name, colors, T=4.0, view=(1.0, -1.25, 0.75)):
    for o in bpy.data.objects:
        if o.type == "MESH":
            boxuv(o, T)
    print(name, "TRIS", tris())
    mn, mx = bounds()
    p = os.path.join(OUT, "bbox.json")
    bb = json.load(open(p)) if os.path.exists(p) else {}
    bb[name] = {"min": mn, "max": mx}
    json.dump(bb, open(p, "w"), indent=0)
    c = [(a + b) / 2 for a, b in zip(mn, mx)]
    s = max(b - a for a, b in zip(mn, mx))
    v = Vector(view).normalized() * s * 1.9
    render(os.path.join(OUT, name + ".png"), colors, tuple(ci + vi for ci, vi in zip(c, v)), tuple(c), size=(420, 320), samples=12)
    export(os.path.join(OUT, name + ".fbx"))
    clear_all()


def ring(name, r, tube, loc, rot=(0, 0, 0), maj=12, mnr=6):
    bpy.ops.mesh.primitive_torus_add(major_radius=r, minor_radius=tube, major_segments=maj, minor_segments=mnr, location=loc, rotation=rot)
    o = bpy.context.active_object
    o.name = name
    return o
