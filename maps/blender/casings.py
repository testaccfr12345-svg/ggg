import bpy, math, sys

def lathe(name, prof, seg=24, cap_bottom=True):
    verts, faces = [], []
    rings = len(prof)
    for i, (r, y) in enumerate(prof):
        for k in range(seg):
            a = 2 * math.pi * k / seg
            verts.append((r * math.cos(a), y, r * math.sin(a)))
    for i in range(rings - 1):
        for k in range(seg):
            a = i * seg + k
            b = i * seg + (k + 1) % seg
            c = (i + 1) * seg + (k + 1) % seg
            d = (i + 1) * seg + k
            faces.append((a, d, c, b))
    if cap_bottom:
        verts.append((0, prof[0][1], 0))
        ci = len(verts) - 1
        for k in range(seg):
            faces.append((ci, k, (k + 1) % seg))
    me = bpy.data.meshes.new(name)
    me.from_pydata(verts, [], faces)
    me.update()
    ob = bpy.data.objects.new(name, me)
    bpy.context.collection.objects.link(ob)
    for p in me.polygons:
        p.use_smooth = True
    return ob

def case_762(L=16.0, D=4.6):
    s = L / 38.7
    R = D / 2
    rim, base, shoulder, neck = R, R * 0.985, R * 0.887, R * 0.757
    wall = R * 0.09
    p = [
        (R * 0.42, 0.0), (R * 0.42, 0.25 * s),
        (R * 0.36, 0.25 * s), (R * 0.36, 0.0),
        (R * 0.30, 0.0),
    ]
    prof = [
        (R * 0.30, 0.25 * s), (R * 0.36, 0.25 * s), (R * 0.42, 0.10 * s), (R * 0.45, 0.0),
        (rim * 0.96, 0.0), (rim, 0.25 * s), (rim, 1.45 * s), (rim * 0.86, 1.65 * s), (rim * 0.84, 2.6 * s), (base, 3.3 * s),
        (shoulder * 1.0, 30.0 * s), (neck, 32.6 * s), (neck, 38.4 * s), (neck - wall * 0.3, 38.7 * s),
        (neck - wall, 38.7 * s), (neck - wall, 35.0 * s), (neck - wall * 2.5, 33.0 * s),
    ]
    ob = lathe("Casing762", prof, 24, cap_bottom=True)
    return ob

def case_9mm(L=8.0, D=4.2):
    s = L / 19.15
    R = D / 2
    wall = R * 0.1
    prof = [
        (R * 0.30, 0.25 * s), (R * 0.40, 0.25 * s), (R * 0.46, 0.10 * s), (R * 0.49, 0.0),
        (R * 0.97, 0.0), (R, 0.25 * s), (R, 1.0 * s), (R * 0.84, 1.2 * s), (R * 0.84, 2.0 * s), (R * 0.985, 2.7 * s),
        (R * 0.965, 18.9 * s), (R * 0.95, 19.15 * s), (R * 0.965 - wall, 19.15 * s), (R * 0.965 - wall, 15.0 * s), (R * 0.6, 13.0 * s),
    ]
    return lathe("Casing9mm", prof, 24, cap_bottom=True)

for o in list(bpy.data.objects):
    bpy.data.objects.remove(o, do_unlink=True)
a = case_762()
b = case_9mm()
b.location.x = 10
out = sys.argv[sys.argv.index("--") + 1]
for ob in (a, b):
    bpy.ops.object.select_all(action="DESELECT")
    ob.select_set(True)
    bpy.context.view_layer.objects.active = ob
    loc = ob.location.copy()
    ob.location = (0, 0, 0)
    bpy.ops.export_scene.fbx(filepath=f"{out}/TheHit_{ob.name}.fbx", use_selection=True, apply_unit_scale=True, global_scale=1.0,
        object_types={"MESH"}, mesh_smooth_type="FACE", add_leaf_bones=False, bake_anim=False, path_mode="STRIP")
    ob.location = loc
    print("tris", ob.name, sum(len(p.vertices) - 2 for p in ob.data.polygons))
