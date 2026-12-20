# Soldier v3: normal R6 body (Roblox hair + face) wearing clothes modelled in Blender.
# Clothes = 5 meshes, one per R6 part, sharing one baked 2048 atlas (colour x AO so folds and seams read in Roblox).
import bpy, bmesh, math, os, sys, json
from mathutils import Vector, Matrix
D = os.path.dirname(os.path.abspath(__file__)); NPC = os.path.dirname(D)
sys.path.insert(0, os.path.join(NPC, "rbx")); import rbxmesh
MODE = sys.argv[-1]
SKIN = (0.36, 0.17, 0.08)
bpy.ops.wm.read_factory_settings(use_empty=True)
random_seed = 4
import random; random.seed(random_seed)

# ---------- materials (tile textures box-projected, so seams/stitches can be painted on top procedurally) ----------
MATS = {}
def tile_mat(name, tile, scale, tint=(1, 1, 1), rough=0.7, metal=0.0, extra=None):
    m = bpy.data.materials.new(name); m.use_nodes = True; nt = m.node_tree; b = nt.nodes["Principled BSDF"]
    b.inputs["Roughness"].default_value = rough; b.inputs["Metallic"].default_value = metal
    tc = nt.nodes.new("ShaderNodeTexCoord"); mp = nt.nodes.new("ShaderNodeMapping"); mp.inputs["Scale"].default_value = (scale, scale, scale)
    nt.links.new(tc.outputs["Object"], mp.inputs["Vector"])
    t = nt.nodes.new("ShaderNodeTexImage"); t.image = bpy.data.images.load(os.path.join(D, tile)); t.projection = "BOX"; t.projection_blend = 0.25
    nt.links.new(mp.outputs["Vector"], t.inputs["Vector"])
    mul = nt.nodes.new("ShaderNodeMixRGB"); mul.blend_type = "MULTIPLY"; mul.inputs["Fac"].default_value = 1.0; mul.inputs[2].default_value = (*tint, 1)
    nt.links.new(t.outputs["Color"], mul.inputs[1]); nt.links.new(mul.outputs[0], b.inputs["Base Color"])
    MATS[name] = m; return m
def solid(name, rgb, rough=0.6, metal=0.0):
    m = bpy.data.materials.new(name); m.use_nodes = True; b = m.node_tree.nodes["Principled BSDF"]
    b.inputs["Base Color"].default_value = (*rgb, 1); b.inputs["Roughness"].default_value = rough; b.inputs["Metallic"].default_value = metal
    MATS[name] = m; return m
tile_mat("Silk", "tile_shirt.png", 0.55, rough=0.45)
tile_mat("Denim", "tile_denim.png", 0.9)
tile_mat("Leather", "tile_leather.png", 1.4, rough=0.5)
tile_mat("Cotton", "tile_cotton.png", 1.0)
tile_mat("Belt", "tile_leather.png", 2.0, tint=(0.45, 0.38, 0.32), rough=0.45)
solid("Gold", (0.80, 0.56, 0.17), 0.3, 0.0)
solid("Button", (0.75, 0.72, 0.66), 0.3)
solid("Stitch", (0.75, 0.45, 0.12), 0.8)          # orange jeans stitching
solid("Sole", (0.05, 0.04, 0.035), 0.85)
solid("Lace", (0.08, 0.05, 0.03), 0.8)
solid("Piping", (0.55, 0.40, 0.14), 0.35, 0.0)    # thin gold piping on the collar edge
solid("WatchFace", (0.04, 0.05, 0.06), 0.2)
solid("Skin", SKIN, 0.55)

def obj_from_bm(name, bm, mat):
    me = bpy.data.meshes.new(name); bm.to_mesh(me); bm.free()
    o = bpy.data.objects.new(name, me); bpy.context.collection.objects.link(o); o.data.materials.append(MATS[mat]); return o
def rbox(name, size, loc, mat, bevel=0.04, segs=2, rot=(0, 0, 0)):
    bpy.ops.mesh.primitive_cube_add(size=1, location=loc, rotation=rot); o = bpy.context.object; o.name = name; o.scale = size
    bpy.ops.object.transform_apply(scale=True, rotation=False)
    if bevel > 0:
        md = o.modifiers.new("b", "BEVEL"); md.width = bevel; md.segments = segs; md.limit_method = "ANGLE"; bpy.ops.object.modifier_apply(modifier="b")
    o.data.materials.append(MATS[mat]); return o
def cyl(name, r, d, loc, mat, rot=(0, 0, 0), verts=16):
    bpy.ops.mesh.primitive_cylinder_add(radius=r, depth=d, location=loc, rotation=rot, vertices=verts); o = bpy.context.object; o.name = name; o.data.materials.append(MATS[mat]); return o
def folds(o, amount, scale, seed):
    # soft cloth folds: subdivide then a low-frequency noise push along the normals
    md = o.modifiers.new("s", "SUBSURF"); md.levels = 2; md.subdivision_type = "SIMPLE"; bpy.ops.object.modifier_apply(modifier="s")
    tex = bpy.data.textures.new("n%d" % seed, "CLOUDS"); tex.noise_scale = scale; tex.noise_depth = 1
    md = o.modifiers.new("d", "DISPLACE"); md.texture = tex; md.strength = amount; md.mid_level = 0.5; md.texture_coords = "OBJECT"
    bpy.ops.object.modifier_apply(modifier="d")
def join(name, objs):
    bpy.ops.object.select_all(action="DESELECT")
    for o in objs: o.select_set(True)
    bpy.context.view_layer.objects.active = objs[0]; bpy.ops.object.join(); o = bpy.context.object; o.name = name
    for p in o.data.polygons: p.use_smooth = True
    try:
        o.data.set_sharp_from_angle(angle=math.radians(40))
    except Exception:
        pass
    return o

# ---------- clothes, each built around its R6 part centre ----------
def torso_clothes():
    parts = []
    shirt = rbox("shirt", (2.07, 1.09, 1.62), (0, 0, 0.19), "Silk", 0.08, 3); folds(shirt, 0.035, 0.55, 1); parts.append(shirt)
    # blouse over the belt: a soft roll where the shirt is tucked in
    roll = rbox("roll", (2.1, 1.12, 0.14), (0, 0, -0.6), "Silk", 0.06, 3); folds(roll, 0.03, 0.3, 2); parts.append(roll)
    # open collar: tank top in the V, two collar points lying on the chest, a stand-up band round the neck
    tank = rbox("tank", (0.6, 0.02, 0.62), (0, -0.553, 0.66), "Cotton", 0.0, 0); parts.append(tank)
    for s in (-1, 1):
        bm = bmesh.new()
        pts = [(s * 0.3, -0.56, 1.0), (s * 0.72, -0.56, 1.0), (s * 0.42, -0.6, 0.58), (s * 0.08, -0.58, 0.4)]
        top = [bm.verts.new(p) for p in pts]; bot = [bm.verts.new((p[0], p[1] + 0.035, p[2])) for p in pts]
        bm.faces.new(top if s < 0 else top[::-1]); bm.faces.new(bot[::-1] if s < 0 else bot)
        for i in range(4):
            a, b2 = top[i], top[(i + 1) % 4]; c, d = bot[(i + 1) % 4], bot[i]
            bm.faces.new((a, b2, c, d) if s < 0 else (d, c, b2, a))
        parts.append(obj_from_bm("collar%d" % s, bm, "Silk"))
    band = rbox("band", (1.0, 1.0, 0.1), (0, 0.05, 1.03), "Silk", 0.04, 2); parts.append(band)
    placket = rbox("placket", (0.12, 0.03, 0.78), (0, -0.56, -0.02), "Silk", 0.01, 1); parts.append(placket)
    for k in range(4):
        parts.append(cyl("btn%d" % k, 0.035, 0.03, (0, -0.58, 0.28 - k * 0.2), "Button", rot=(math.radians(90), 0, 0), verts=12))
    pocket = rbox("pocket", (0.4, 0.025, 0.42), (0.5, -0.555, 0.42), "Silk", 0.01, 1); parts.append(pocket)
    flap = rbox("flap", (0.42, 0.04, 0.1), (0.5, -0.565, 0.6), "Silk", 0.015, 1); parts.append(flap)
    # jeans waist + belt + big gold buckle
    jt = rbox("jeanstop", (2.07, 1.09, 0.42), (0, 0, -0.79), "Denim", 0.04, 2); parts.append(jt)
    belt = rbox("belt", (2.1, 1.12, 0.16), (0, 0, -0.66), "Belt", 0.02, 1); parts.append(belt)
    for x in (-0.85, -0.45, 0.45, 0.85):
        parts.append(rbox("loop", (0.07, 0.02, 0.22), (x, -0.565, -0.66), "Denim", 0.005, 1))
    parts.append(rbox("buckle", (0.36, 0.06, 0.24), (0, -0.58, -0.66), "Gold", 0.04, 3))
    parts.append(rbox("buckle_in", (0.24, 0.03, 0.12), (0, -0.615, -0.66), "Belt", 0.01, 1))
    parts.append(rbox("fly", (0.02, 0.015, 0.26), (0.06, -0.552, -0.88), "Stitch", 0.0, 0))
    for s in (-1, 1):
        parts.append(rbox("pk%d" % s, (0.02, 0.015, 0.3), (s * 0.7, -0.552, -0.83), "Stitch", 0.0, 0, rot=(0, s * math.radians(35), 0)))
    # gold chain round the neck with a round medallion on the tank top
    cu = bpy.data.curves.new("chain", "CURVE"); cu.dimensions = "3D"; cu.bevel_depth = 0.016; cu.bevel_resolution = 3
    sp = cu.splines.new("POLY"); n = 24; sp.points.add(n - 1)
    for i in range(n):
        a = math.pi * (0.06 + 0.88 * i / (n - 1)); sp.points[i].co = (0.29 * math.cos(a), -0.575 - 0.015 * math.sin(a), 1.0 - 0.38 * math.sin(a), 1)
    co_ = bpy.data.objects.new("chain", cu); bpy.context.collection.objects.link(co_); bpy.context.view_layer.objects.active = co_
    bpy.ops.object.select_all(action="DESELECT"); co_.select_set(True); bpy.ops.object.convert(target="MESH"); co_ = bpy.context.object
    co_.data.materials.append(MATS["Gold"]); parts.append(co_)
    parts.append(cyl("medal", 0.075, 0.025, (0, -0.585, 0.58), "Gold", rot=(math.radians(90), 0, 0), verts=20))
    return join("C_Torso", parts)
def sleeve(side):
    s = 1 if side == "L" else -1
    sl = rbox("sleeve", (1.08, 1.08, 0.92), (0, 0, 0.55), "Silk", 0.1, 3)
    for v in sl.data.vertices:
        if v.co.z < 0.3: v.co.x *= 1.06; v.co.y *= 1.06           # sleeve opens up a little at the hem
    folds(sl, 0.03, 0.35, 10 + s)
    hem = rbox("hem", (1.13, 1.13, 0.08), (0, 0, 0.11), "Silk", 0.03, 2)
    parts = [sl, hem]
    if side == "L":
        parts.append(rbox("watch", (1.03, 1.03, 0.09), (0, 0, -0.72), "Gold", 0.02, 2))
        parts.append(cyl("wbezel", 0.13, 0.04, (0.525, 0, -0.72), "Gold", rot=(0, math.radians(90), 0), verts=24))
        parts.append(cyl("wface", 0.105, 0.02, (0.55, 0, -0.72), "WatchFace", rot=(0, math.radians(90), 0), verts=24))
    return join("C_" + ("Left" if side == "L" else "Right") + "Arm", parts)
def leg(side):
    s = 1 if side == "L" else -1
    j = rbox("jean", (1.06, 1.07, 1.5), (0, 0, 0.25), "Denim", 0.05, 2); folds(j, 0.03, 0.45, 20 + s)
    cuff = rbox("cuff", (1.12, 1.12, 0.12), (0, 0, -0.46), "Denim", 0.04, 2); folds(cuff, 0.02, 0.2, 30 + s)
    seam = rbox("seam", (0.02, 0.02, 1.4), (s * 0.535, 0, 0.25), "Stitch", 0.0, 0)
    boot = rbox("boot", (1.06, 1.08, 0.5), (0, -0.01, -0.73), "Leather", 0.1, 3)
    toe = rbox("toe", (1.0, 0.5, 0.32), (0, -0.48, -0.83), "Leather", 0.14, 3)
    sole = rbox("sole", (1.1, 1.62, 0.1), (0, -0.2, -0.97), "Sole", 0.03, 1)
    heel = rbox("heel", (1.08, 0.4, 0.12), (0, 0.36, -0.96), "Sole", 0.02, 1)
    parts = [j, cuff, seam, boot, toe, sole, heel]
    for k in range(4):
        parts.append(rbox("lace%d" % k, (0.36, 0.02, 0.035), (0, -0.535, -0.56 - k * 0.09), "Lace", 0.0, 0, rot=(0, math.radians(14 if k % 2 else -14), 0)))
    return join("C_" + ("Left" if side == "L" else "Right") + "Leg", parts)

LAYOUT = {"C_Torso": (0, 0, 0), "C_LeftArm": (1.5, 0, 0), "C_RightArm": (-1.5, 0, 0), "C_LeftLeg": (0.5, 0, -2), "C_RightLeg": (-0.5, 0, -2)}
clothes = {"C_Torso": torso_clothes(), "C_LeftArm": sleeve("L"), "C_RightArm": sleeve("R"), "C_LeftLeg": leg("L"), "C_RightLeg": leg("R")}
for n, o in clothes.items(): o.location = LAYOUT[n]

# ---------- bake one atlas: colour, then AO, multiplied ----------
def bake_atlas(objs, size=2048):
    col = bpy.data.images.new("AtlasCol", size, size); ao = bpy.data.images.new("AtlasAO", size, size)
    bpy.ops.object.select_all(action="DESELECT")
    for o in objs: o.select_set(True)
    bpy.context.view_layer.objects.active = objs[0]
    bpy.ops.object.mode_set(mode="EDIT"); bpy.ops.mesh.select_all(action="SELECT")
    bpy.ops.uv.smart_project(angle_limit=math.radians(55), island_margin=0.006); bpy.ops.uv.pack_islands(margin=0.006)
    bpy.ops.object.mode_set(mode="OBJECT")
    sc = bpy.context.scene; sc.render.engine = "CYCLES"; sc.cycles.samples = 64; sc.render.bake.margin = 4
    def target(im):
        for m in MATS.values():
            nt = m.node_tree; t = nt.nodes.get("BakeT") or nt.nodes.new("ShaderNodeTexImage"); t.name = "BakeT"; t.image = im; nt.nodes.active = t
    target(col); sc.render.bake.use_pass_direct = False; sc.render.bake.use_pass_indirect = False
    bpy.ops.object.bake(type="DIFFUSE", pass_filter={"COLOR"}, use_clear=True)
    target(ao); bpy.ops.object.bake(type="AO", use_clear=True)
    col.filepath_raw = os.path.join(D, "atlas_col.png"); col.file_format = "PNG"; col.save()
    ao.filepath_raw = os.path.join(D, "atlas_ao.png"); ao.file_format = "PNG"; ao.save()
bake_atlas(list(clothes.values()))
from PIL import Image, ImageChops
c = Image.open(os.path.join(D, "atlas_col.png")).convert("RGB"); a = Image.open(os.path.join(D, "atlas_ao.png")).convert("L").point(lambda p: int(70 + p * 0.73))
Image.merge("RGB", [ImageChops.multiply(ch, a) for ch in c.split()]).save(os.path.join(D, "SoldierClothes.png"))
atlas = bpy.data.images.load(os.path.join(D, "SoldierClothes.png"))

info = {}
for n, o in clothes.items():
    bb = [o.matrix_world @ Vector(cn) for cn in o.bound_box]
    mn = Vector((min(v.x for v in bb), min(v.y for v in bb), min(v.z for v in bb))); mx = Vector((max(v.x for v in bb), max(v.y for v in bb), max(v.z for v in bb)))
    ce = (mn + mx) / 2; o.data.calc_loop_triangles()
    info[n] = {"size": [mx.x - mn.x, mx.z - mn.z, mx.y - mn.y], "offset": [-(ce.x - LAYOUT[n][0]), ce.z - LAYOUT[n][2], ce.y - LAYOUT[n][1]], "tris": len(o.data.loop_triangles)}
json.dump(info, open(os.path.join(D, "clothes_parts.json"), "w"), indent=1)
print("INFO", {k: (v["tris"], [round(x, 3) for x in v["size"]]) for k, v in info.items()})

if MODE == "export":
    for n, o in clothes.items():
        bpy.ops.object.select_all(action="DESELECT"); o.select_set(True); bpy.context.view_layer.objects.active = o
        bpy.ops.object.origin_set(type="ORIGIN_GEOMETRY", center="BOUNDS")
        bpy.ops.export_scene.fbx(filepath=os.path.join(D, "Soldier" + n + ".fbx"), use_selection=True, apply_unit_scale=True, global_scale=1.0,
            object_types={"MESH"}, mesh_smooth_type="FACE", add_leaf_bones=False, bake_anim=False, path_mode="STRIP")
    print("EXPORTED")
    sys.exit(0)

# ---------- preview: R6 body + Roblox face + Roblox hair + baked clothes ----------
am = bpy.data.materials.new("Atlas"); am.use_nodes = True; t = am.node_tree.nodes.new("ShaderNodeTexImage"); t.image = atlas
am.node_tree.links.new(t.outputs["Color"], am.node_tree.nodes["Principled BSDF"].inputs["Base Color"]); am.node_tree.nodes["Principled BSDF"].inputs["Roughness"].default_value = 0.6
for o in clothes.values(): o.data.materials.clear(); o.data.materials.append(am)
for nm, sz, loc in (("Torso", (2, 1, 2), (0, 0, 0)), ("LArm", (1, 1, 2), (1.5, 0, 0)), ("RArm", (1, 1, 2), (-1.5, 0, 0)), ("LLeg", (1, 1, 2), (0.5, 0, -2)), ("RLeg", (1, 1, 2), (-0.5, 0, -2))):
    rbox(nm, sz, loc, "Skin", 0.02, 2)
bpy.ops.mesh.primitive_cylinder_add(radius=0.62, depth=1.22, vertices=40, location=(0, 0, 1.6)); h = bpy.context.object
bv = h.modifiers.new("b", "BEVEL"); bv.width = 0.2; bv.segments = 6; bv.limit_method = "ANGLE"
for p in h.data.polygons: p.use_smooth = True
hm = bpy.data.materials.new("HeadM"); hm.use_nodes = True; nt = hm.node_tree; b = nt.nodes["Principled BSDF"]
tc = nt.nodes.new("ShaderNodeTexCoord"); mp = nt.nodes.new("ShaderNodeMapping"); mp.inputs["Location"].default_value = (0.5, 0.5, 0); mp.inputs["Scale"].default_value = (0.84, 0.84, 1); mp.inputs["Rotation"].default_value = (math.radians(90), 0, 0)
nt.links.new(tc.outputs["Object"], mp.inputs["Vector"]); ft = nt.nodes.new("ShaderNodeTexImage"); ft.image = bpy.data.images.load(os.path.join(NPC, "rbx/face_thumb.png")); ft.extension = "CLIP"; nt.links.new(mp.outputs["Vector"], ft.inputs["Vector"])
sep = nt.nodes.new("ShaderNodeSeparateXYZ"); nt.links.new(tc.outputs["Object"], sep.inputs["Vector"]); fr = nt.nodes.new("ShaderNodeMath"); fr.operation = "LESS_THAN"; fr.inputs[1].default_value = 0; nt.links.new(sep.outputs["Y"], fr.inputs[0])
fa = nt.nodes.new("ShaderNodeMath"); fa.operation = "MULTIPLY"; nt.links.new(ft.outputs["Alpha"], fa.inputs[0]); nt.links.new(fr.outputs[0], fa.inputs[1])
sk = nt.nodes.new("ShaderNodeRGB"); sk.outputs[0].default_value = (*SKIN, 1); mx = nt.nodes.new("ShaderNodeMixRGB"); nt.links.new(fa.outputs[0], mx.inputs["Fac"]); nt.links.new(sk.outputs[0], mx.inputs[1]); nt.links.new(ft.outputs["Color"], mx.inputs[2]); nt.links.new(mx.outputs[0], b.inputs["Base Color"]); h.data.materials.append(hm)
ver, V, N, UV, F = rbxmesh.load(os.path.join(NPC, "rbx/m_6938205353.bin"))
me = bpy.data.meshes.new("Hair"); me.from_pydata([(-x, z, y) for (x, y, z) in V], [], [tuple(f) for f in F]); me.update(); uvl = me.uv_layers.new()
for poly in me.polygons:
    for li in poly.loop_indices: u, v = UV[me.loops[li].vertex_index]; uvl.data[li].uv = (u, 1 - v)
for p in me.polygons: p.use_smooth = True
hair = bpy.data.objects.new("Hair", me); bpy.context.collection.objects.link(hair); hair.scale = (2.15,) * 3; hair.location = (0, 0.06, 1.85)
hmt = bpy.data.materials.new("HairM"); hmt.use_nodes = True; t2 = hmt.node_tree.nodes.new("ShaderNodeTexImage"); t2.image = bpy.data.images.load(os.path.join(NPC, "rbx/hair_color.png"))
hmt.node_tree.links.new(t2.outputs["Color"], hmt.node_tree.nodes["Principled BSDF"].inputs["Base Color"]); hair.data.materials.append(hmt)
bpy.context.view_layer.update()
objs = [o for o in bpy.data.objects if o.type == "MESH"]
for k, ang in ((1, 35), (2, 180)):
    for o in objs:
        cp = o.copy(); cp.data = o.data; bpy.context.collection.objects.link(cp); cp.matrix_world = Matrix.Translation((k * 5.5, 0, 0)) @ Matrix.Rotation(math.radians(ang), 4, "Z") @ o.matrix_world
bpy.ops.mesh.primitive_plane_add(size=60, location=(5.5, 0, -3.02)); fl = bpy.context.object
fm = bpy.data.materials.new("F"); fm.use_nodes = True; fm.node_tree.nodes["Principled BSDF"].inputs["Base Color"].default_value = (0.05, 0.05, 0.055, 1); fl.data.materials.append(fm)
sc = bpy.context.scene; sc.cycles.samples = 48; sc.view_settings.view_transform = "Standard"; sc.render.resolution_x, sc.render.resolution_y = 1500, 900
w = bpy.data.worlds.new("W"); sc.world = w; w.use_nodes = True; w.node_tree.nodes["Background"].inputs[0].default_value = (0.3, 0.32, 0.36, 1); w.node_tree.nodes["Background"].inputs[1].default_value = 0.7
for loc, en in (((-4, -10, 7), 2600), ((14, -8, 5), 1400), ((5, 9, 7), 1500)):
    L = bpy.data.lights.new("L", "AREA"); L.energy = en; L.size = 6; lo = bpy.data.objects.new("L", L); sc.collection.objects.link(lo); lo.location = loc
    lo.rotation_euler = (Vector((5.5, 0, 0)) - Vector(loc)).to_track_quat("-Z", "Y").to_euler()
cam = bpy.data.cameras.new("C"); cam.lens = 45; co = bpy.data.objects.new("C", cam); sc.collection.objects.link(co); sc.camera = co
co.location = (5.5, -17.5, 1.4); co.rotation_euler = (Vector((5.5, 0, -0.3)) - co.location).to_track_quat("-Z", "Y").to_euler()
sc.render.filepath = os.path.join(D, "soldier_v3.png"); bpy.ops.render.render(write_still=True); print("RENDERED")
