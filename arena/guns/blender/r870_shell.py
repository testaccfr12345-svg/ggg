# 12 gauge 2 3/4" shell for The Hit (R870 reload). Closed meshes, real proportions.
# Run: bl/venv/bin/python r870_shell.py <outdir>
# Blender Y = shell axis (base at y=0, crimp at +y). Blender (x,y,z) -> Roblox (-x, z, y).
import bpy, bmesh, math, json, os, sys

OUT = sys.argv[-1] if len(sys.argv) > 1 and os.path.isdir(sys.argv[-1]) else "."
S = 0.0028  # studs per mm (matches the arms/gun scale: hand ~85 mm = 0.248 studs)
SEG = 48

bpy.ops.wm.read_factory_settings(use_empty=True)
sc = bpy.context.scene


def mat(name, rgb, metal, rough):
    m = bpy.data.materials.new(name)
    m.use_nodes = True
    b = m.node_tree.nodes["Principled BSDF"]
    b.inputs["Base Color"].default_value = (*rgb, 1)
    b.inputs["Metallic"].default_value = metal
    b.inputs["Roughness"].default_value = rough
    return m


def lathe(bm, prof, seg=SEG, crimp=None):
    """prof: list of (r_mm, y_mm) from one axis end to the other; r=0 ends become a centre vertex.
    crimp(r, theta) -> extra y offset (mm) for star-crimp rings."""
    rings = []
    for (r, y) in prof:
        if r == 0:
            rings.append([bm.verts.new((0, y * S, 0))])
            continue
        ring = []
        for i in range(seg):
            a = 2 * math.pi * i / seg
            dy = crimp(r, a) if crimp else 0
            ring.append(bm.verts.new((math.cos(a) * r * S, (y + dy) * S, math.sin(a) * r * S)))
        rings.append(ring)
    for A, B in zip(rings, rings[1:]):
        if len(A) == 1:
            for i in range(seg):
                bm.faces.new((A[0], B[(i + 1) % seg], B[i]))
        elif len(B) == 1:
            for i in range(seg):
                bm.faces.new((A[i], A[(i + 1) % seg], B[0]))
        else:
            for i in range(seg):
                j = (i + 1) % seg
                bm.faces.new((A[i], A[j], B[j], B[i]))


def obj(name, bm, m, sharp_deg=35):
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    me = bpy.data.meshes.new(name)
    bm.to_mesh(me)
    bm.free()
    for p in me.polygons:
        p.use_smooth = True
    # sharp edges at real creases so steps stay crisp and round parts stay smooth
    me.update()
    import mathutils
    sharp = me.attributes.new("sharp_edge", "BOOLEAN", "EDGE")
    ef = {}
    for p in me.polygons:
        for k in p.edge_keys:
            ef.setdefault(k, []).append(p.normal.copy())
    for e in me.edges:
        ns = ef.get(e.key, [])
        if len(ns) == 2 and ns[0].angle(ns[1]) > math.radians(sharp_deg):
            sharp.data[e.index].value = True
    me.materials.append(m)
    o = bpy.data.objects.new(name, me)
    sc.collection.objects.link(o)
    return o


M_HULL = mat("Hull", (0.55, 0.04, 0.03), 0.0, 0.45)
M_BRASS = mat("Brass", (0.80, 0.62, 0.32), 1.0, 0.3)

# ---- brass head (real: rim 22.3 mm, head 16 mm "high brass") ----
brass = [
    (0, 0.25), (2.6, 0.25), (2.9, 0.12), (3.4, 0.12), (3.6, 0.0),   # primer (slightly sunk) + cup ring
    (10.7, 0.0), (11.15, 0.35), (11.15, 1.25), (10.9, 1.5),          # rim with chamfers
    (10.15, 1.75), (10.15, 2.35), (10.35, 2.7),                      # extractor groove
    (10.35, 11.6), (10.2, 11.75), (10.35, 11.9),                     # crimp ring line
    (10.35, 15.6), (10.1, 16.0), (9.9, 16.0), (0, 16.0),             # rolled top edge, closed
]
bm = bmesh.new()
lathe(bm, brass)
o_brass = obj("ShellHead", bm, M_BRASS)

# ---- plastic hull with 8-point fold crimp ----
TOP = 63.0
def star(r, a):
    if r > 9.2:
        return 0
    k = r / 9.2
    fold = (0.5 + 0.5 * math.cos(8 * a)) * 0.9 * math.sin(k * math.pi)  # creases dip between folds
    return -fold
hull = [(0, 12.0), (9.9, 12.0), (10.0, 12.6), (10.0, 61.0), (9.85, 62.1), (9.4, 62.75), (8.7, TOP - 0.05)]
hull += [(8.7 * f, TOP - 0.05 - 1.5 * (1 - f) ** 0.8) for f in (0.8, 0.6, 0.4, 0.2)]
hull += [(0, TOP - 1.6)]
bm = bmesh.new()
lathe(bm, hull, crimp=star)
o_hull = obj("Shell", bm, M_HULL, sharp_deg=50)

info = {}
for o in (o_hull, o_brass):
    xs = [v.co.x for v in o.data.vertices]; ys = [v.co.y for v in o.data.vertices]; zs = [v.co.z for v in o.data.vertices]
    cb = ((min(xs) + max(xs)) / 2, (min(ys) + max(ys)) / 2, (min(zs) + max(zs)) / 2)
    sb = (max(xs) - min(xs), max(ys) - min(ys), max(zs) - min(zs))
    info[o.name] = {"center": [-cb[0], cb[2], cb[1]], "size": [sb[0], sb[2], sb[1]], "tris": sum(len(p.vertices) - 2 for p in o.data.polygons)}
# Roblox: head centre relative to hull centre (studs, along Roblox Z)
info["headOffsetZ"] = info["ShellHead"]["center"][2] - info["Shell"]["center"][2]

bpy.ops.object.select_all(action="SELECT")
bpy.ops.export_scene.fbx(filepath=os.path.join(OUT, "TheHit_R870Shell.fbx"), use_selection=True, apply_unit_scale=True, global_scale=1.0,
                         object_types={"MESH"}, mesh_smooth_type="OFF", add_leaf_bones=False, bake_anim=False, path_mode="STRIP")

# preview render
bpy.ops.object.light_add(type="SUN", rotation=(0.8, 0.2, 0.6)); bpy.context.object.data.energy = 4
bpy.ops.object.light_add(type="AREA", location=(0.1, 0.05, 0.25)); bpy.context.object.data.energy = 2
w = bpy.data.worlds.new("w"); sc.world = w; w.use_nodes = True
w.node_tree.nodes["Background"].inputs[0].default_value = (0.08, 0.09, 0.11, 1)
w.node_tree.nodes["Background"].inputs[1].default_value = 0.6
bpy.ops.object.camera_add(location=(0.42, 0.3, 0.34))
cam = bpy.context.object; sc.camera = cam
d = cam.constraints.new("TRACK_TO"); e = bpy.data.objects.new("t", None); sc.collection.objects.link(e); e.location = (0.05, 0.06, -0.02); d.target = e
cam.data.lens = 60
# second copy lying down to show base + crimp
for src, dy in ((o_hull, 0), (o_brass, 0)):
    c = src.copy(); c.data = src.data; sc.collection.objects.link(c)
    c.rotation_euler = (math.radians(90), 0, math.radians(35)); c.location = (0.11, 0.03, -0.1)
sc.render.engine = "CYCLES"; sc.cycles.device = "CPU"; sc.cycles.samples = 48
sc.render.resolution_x, sc.render.resolution_y = 900, 700
sc.render.filepath = os.path.join(OUT, "r870_shell.png")
bpy.ops.render.render(write_still=True)
json.dump(info, open(os.path.join(OUT, "r870_shell.json"), "w"), indent=1)
print("SHELL", json.dumps(info))
