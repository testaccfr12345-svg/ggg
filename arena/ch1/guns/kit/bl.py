"""bl.py: what the Blender steps of the guns share. mm, +Y = to the butt, +X = left side of the gun, +Z = up, bore = z 0.
Run every step with the Python that has bpy:  KIT_PYTHON=.../bl/venv/bin/python (see README.md). Big work files go to $GUN_WORK."""
import math
import os
import sys

import bpy  # first: it brings bmesh and mathutils
import bmesh
import numpy as np
from mathutils import Matrix, Vector

HERE = os.path.dirname(os.path.abspath(__file__))
GUNS = os.path.dirname(HERE)
WORK = os.environ.get("GUN_WORK", "/tmp/claude-0/s/397983799441/scratchpad/work_guns/bl")
SC = 0.00287  # stud per mm: the same scale as the AKM in the hand (880 mm = 2.52 studs)


def work(gun, name):
    d = os.path.join(WORK, gun)
    os.makedirs(d, exist_ok=True)
    return os.path.join(d, name)


def act(o):
    for x in bpy.context.selected_objects:
        x.select_set(False)
    o.select_set(True)
    bpy.context.view_layer.objects.active = o


def mod(o, t, **k):
    m = o.modifiers.new("m", t)
    for a, b in k.items():
        setattr(m, a, b)
    act(o)
    bpy.ops.object.modifier_apply(modifier=m.name)
    return o


def tris(o):
    return sum(len(p.vertices) - 2 for p in o.data.polygons)


def join(name, objs):
    act(objs[0])
    for o in objs:
        o.select_set(True)
    if len(objs) > 1:
        bpy.ops.object.join()
    o = bpy.context.object
    o.name = o.data.name = name
    return o


def new_obj(name, verts, faces, mat=None):
    me = bpy.data.meshes.new(name)
    me.from_pydata([tuple(map(float, p)) for p in verts], [], [tuple(map(int, f)) for f in faces])
    me.update()
    me.validate()
    o = bpy.data.objects.new(name, me)
    bpy.context.scene.collection.objects.link(o)
    b = bmesh.new()
    b.from_mesh(me)
    bmesh.ops.recalc_face_normals(b, faces=b.faces)
    b.to_mesh(me)
    b.free()
    if mat:
        me.materials.append(material(mat))
    return o


def lathe(name, prof, axis="Y", seg=20, at=(0, 0, 0), mat=None):
    """prof = [(along, radius)], closed at both ends"""
    v, f = [], []
    for a, r in prof:
        for i in range(seg):
            w = 2 * math.pi * i / seg
            c, s = r * math.cos(w), r * math.sin(w)
            v.append({"Y": (c, a, s), "X": (a, -c, s), "Z": (c, -s, a)}[axis])
    for k in range(len(prof) - 1):
        for i in range(seg):
            j = (i + 1) % seg
            f.append((k * seg + i, (k + 1) * seg + i, (k + 1) * seg + j, k * seg + j))
    f.append(tuple(range(seg)))
    f.append(tuple(reversed([(len(prof) - 1) * seg + i for i in range(seg)])))
    return new_obj(name, np.array(v) + np.array(at), f, mat)


def box(name, x0, x1, y0, y1, z0, z1, bevel=0.0, mat=None):
    v = [(x, y, z) for x in (x0, x1) for y in (y0, y1) for z in (z0, z1)]
    o = new_obj(name, v, [(0, 1, 3, 2), (4, 6, 7, 5), (0, 4, 5, 1), (2, 3, 7, 6), (0, 2, 6, 4), (1, 5, 7, 3)], mat)
    if bevel:
        mod(o, "BEVEL", width=bevel, segments=2, limit_method="ANGLE", angle_limit=math.radians(40))
    return o


def material(name):
    return bpy.data.materials.get(name) or bpy.data.materials.new(name)


def clean_slots(o):
    act(o)
    for i in reversed(range(len(o.material_slots))):
        if not o.material_slots[i].material:
            o.active_material_index = i
            bpy.ops.object.material_slot_remove()


def smart_uv(objs, angle=60, margin=0.002, keep=None, cuts=None):
    """fresh UVs for all of them together. keep = {object name: factor}: more or fewer pixels for it.
    cuts = {object name: [y, ...]}: long things are cut there into pieces that lie side by side, or their length makes everything small"""
    for o in objs:
        for u in list(o.data.uv_layers):
            o.data.uv_layers.remove(u)
        o.data.uv_layers.new(name="UV")
        for y in (cuts or {}).get(o.name, []):
            b = bmesh.new()
            b.from_mesh(o.data)
            bmesh.ops.bisect_plane(b, geom=b.verts[:] + b.edges[:] + b.faces[:], dist=0.004, plane_co=(0, y, 0), plane_no=(0, 1, 0))
            b.to_mesh(o.data)
            b.free()
    act(objs[0])
    for o in objs:
        o.select_set(True)
    bpy.ops.object.mode_set(mode="EDIT")
    bpy.ops.mesh.select_all(action="SELECT")
    bpy.ops.uv.smart_project(angle_limit=math.radians(angle), island_margin=margin, area_weight=0, correct_aspect=True, scale_to_bounds=False)
    bpy.ops.uv.select_all(action="SELECT")
    bpy.ops.uv.average_islands_scale()
    bpy.ops.object.mode_set(mode="OBJECT")
    for o in objs:
        k, cut = (keep or {}).get(o.name, 1), sorted((cuts or {}).get(o.name, []))
        if k == 1 and not cut:
            continue
        uv = o.data.uv_layers[0]
        a = np.empty(len(uv.data) * 2, np.float32)
        uv.data.foreach_get("uv", a)
        a = a.reshape(-1, 2) * k
        for p in o.data.polygons if cut else ():
            a[list(p.loop_indices), 0] += 3 * sum(p.center.y > y for y in cut)
        uv.data.foreach_set("uv", a.ravel())
    act(objs[0])
    for o in objs:
        o.select_set(True)
    bpy.ops.object.mode_set(mode="EDIT")
    bpy.ops.mesh.select_all(action="SELECT")
    bpy.ops.uv.select_all(action="SELECT")
    bpy.ops.uv.pack_islands(margin=margin, rotate=True, scale=True, shape_method="CONCAVE")
    bpy.ops.object.mode_set(mode="OBJECT")


def uv_report(name, objs, size=1024):
    """how much of the picture is used, pixels per mm"""
    t, s = 0, 0
    for o in objs:
        uv = o.data.uv_layers[0]
        a = np.empty(len(uv.data) * 2, np.float32)
        uv.data.foreach_get("uv", a)
        a = a.reshape(-1, 2)
        for p in o.data.polygons:
            q = a[list(p.loop_indices)]
            t += abs(sum(q[i][0] * q[(i + 1) % len(q)][1] - q[(i + 1) % len(q)][0] * q[i][1] for i in range(len(q)))) / 2
            s += p.area
    print("%s uses %.0f %% of the picture, %.2f pixels per mm" % (name, 100 * t, size * math.sqrt(t / s)))


def finish(o, angle=40):
    mod(o, "TRIANGULATE", quad_method="BEAUTY", ngon_method="BEAUTY")
    act(o)
    bpy.ops.object.shade_smooth_by_angle(angle=math.radians(angle))
    mod(o, "WEIGHTED_NORMAL", keep_sharp=True, weight=60, mode="FACE_AREA_WITH_ANGLE")
