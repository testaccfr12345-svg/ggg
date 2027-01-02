# Blender preview of a classic R6 NPC wearing our shirt/pants templates, Roblox hair mesh + Roblox face.
import bpy, bmesh, math, os, sys
from mathutils import Vector
sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), "rbx"))
import rbxmesh
D = os.path.dirname(os.path.abspath(__file__))
SHIRT, PANTS = os.path.join(D, "cloth/SoldierShirt.png"), os.path.join(D, "cloth/SoldierPants.png")
FACE, HAIRMESH, HAIRTEX = os.path.join(D, "rbx/face_thumb.png"), os.path.join(D, "rbx/m_6938205353.bin"), os.path.join(D, "rbx/hair_color.png")
OUTPNG = sys.argv[-1] if sys.argv[-1].endswith(".png") else os.path.join(D, "soldier_r6.png")
SKIN = (0.36, 0.17, 0.08)   # 160,112,78 in linear
bpy.ops.wm.read_factory_settings(use_empty=True)
TW, TH = 585.0, 559.0
TORSO = dict(up=(231, 8, 128, 64), front=(231, 74, 128, 128), down=(231, 204, 128, 64), back=(427, 74, 128, 128), right=(165, 74, 64, 128), left=(361, 74, 64, 128))
RARM = dict(up=(217, 289, 64, 64), left=(19, 355, 64, 128), back=(85, 355, 64, 128), right=(151, 355, 64, 128), front=(217, 355, 64, 128), down=(217, 485, 64, 64))
LARM = dict(up=(308, 289, 64, 64), front=(308, 355, 64, 128), left=(374, 355, 64, 128), back=(440, 355, 64, 128), right=(506, 355, 64, 128), down=(308, 485, 64, 64))
def rect_uv(r):
    x, y, w, h = r; return (x / TW, 1 - (y + h) / TH, (x + w) / TW, 1 - y / TH)   # u0, v0(bottom), u1, v1(top)
def tbox(name, size, loc, regions):
    sx, sy, sz = [s / 2 for s in size]
    bm = bmesh.new(); uvl = bm.loops.layers.uv.new()
    def quad(pts, r, ):
        vs = [bm.verts.new(p) for p in pts]; f = bm.faces.new(vs)
        u0, v0, u1, v1 = rect_uv(r)
        for loop, uv in zip(f.loops, [(u0, v0), (u1, v0), (u1, v1), (u0, v1)]): loop[uvl].uv = uv
    # each quad: bottom-left, bottom-right, top-right, top-left as seen from outside
    quad([(-sx, -sy, -sz), (sx, -sy, -sz), (sx, -sy, sz), (-sx, -sy, sz)], regions["front"])
    quad([(sx, sy, -sz), (-sx, sy, -sz), (-sx, sy, sz), (sx, sy, sz)], regions["back"])
    quad([(-sx, sy, -sz), (-sx, -sy, -sz), (-sx, -sy, sz), (-sx, sy, sz)], regions["right"])
    quad([(sx, -sy, -sz), (sx, sy, -sz), (sx, sy, sz), (sx, -sy, sz)], regions["left"])
    quad([(-sx, -sy, sz), (sx, -sy, sz), (sx, sy, sz), (-sx, sy, sz)], regions["up"])
    quad([(-sx, sy, -sz), (sx, sy, -sz), (sx, -sy, -sz), (-sx, -sy, -sz)], regions["down"])
    me = bpy.data.meshes.new(name); bm.to_mesh(me); bm.free()
    o = bpy.data.objects.new(name, me); bpy.context.collection.objects.link(o); o.location = loc
    return o
def img(p): i = bpy.data.images.load(p); return i
def cloth_mat(name, layers):
    m = bpy.data.materials.new(name); m.use_nodes = True; nt = m.node_tree; b = nt.nodes["Principled BSDF"]
    b.inputs["Roughness"].default_value = 0.75
    col = nt.nodes.new("ShaderNodeRGB"); col.outputs[0].default_value = (*SKIN, 1); cur = col.outputs[0]
    for path in layers:                         # pants first, shirt on top, like Roblox draws them
        t = nt.nodes.new("ShaderNodeTexImage"); t.image = img(path); t.interpolation = "Closest"
        mx = nt.nodes.new("ShaderNodeMixRGB"); nt.links.new(t.outputs["Alpha"], mx.inputs["Fac"]); nt.links.new(cur, mx.inputs[1]); nt.links.new(t.outputs["Color"], mx.inputs[2]); cur = mx.outputs[0]
    nt.links.new(cur, b.inputs["Base Color"]); return m
mt = cloth_mat("TorsoM", [PANTS, SHIRT]); ma = cloth_mat("ArmM", [SHIRT]); ml = cloth_mat("LegM", [PANTS])
def add(o, m): o.data.materials.append(m)
add(tbox("Torso", (2, 1, 2), (0, 0, 0), TORSO), mt)
add(tbox("RightArm", (1, 1, 2), (-1.5, 0, 0), RARM), ma)
add(tbox("LeftArm", (1, 1, 2), (1.5, 0, 0), LARM), ma)
add(tbox("RightLeg", (1, 1, 2), (-0.5, 0, -2), RARM), ml)   # pants legs use the same slots as the arms
add(tbox("LeftLeg", (1, 1, 2), (0.5, 0, -2), LARM), ml)
for o in bpy.data.objects:
    bv = o.modifiers.new("b", "BEVEL"); bv.width = 0.02; bv.segments = 2
# head: classic rounded head with the Roblox face on the front
bpy.ops.mesh.primitive_cylinder_add(radius=0.62, depth=1.22, vertices=40, location=(0, 0, 1.6)); h = bpy.context.object; h.name = "Head"
bv = h.modifiers.new("b", "BEVEL"); bv.width = 0.2; bv.segments = 6; bv.limit_method = "ANGLE"
for p in h.data.polygons: p.use_smooth = True
hm = bpy.data.materials.new("HeadM"); hm.use_nodes = True; nt = hm.node_tree; b = nt.nodes["Principled BSDF"]; b.inputs["Roughness"].default_value = 0.6
tc = nt.nodes.new("ShaderNodeTexCoord"); mp = nt.nodes.new("ShaderNodeMapping")
mp.inputs["Location"].default_value = (0.5, 0.5, 0); mp.inputs["Scale"].default_value = (0.84, 0.84, 1); mp.inputs["Rotation"].default_value = (math.radians(90), 0, 0)
nt.links.new(tc.outputs["Object"], mp.inputs["Vector"])
ft = nt.nodes.new("ShaderNodeTexImage"); ft.image = img(FACE); ft.extension = "CLIP"; nt.links.new(mp.outputs["Vector"], ft.inputs["Vector"])
sep = nt.nodes.new("ShaderNodeSeparateXYZ"); nt.links.new(tc.outputs["Object"], sep.inputs["Vector"])
front = nt.nodes.new("ShaderNodeMath"); front.operation = "LESS_THAN"; front.inputs[1].default_value = 0.0; nt.links.new(sep.outputs["Y"], front.inputs[0])
fa = nt.nodes.new("ShaderNodeMath"); fa.operation = "MULTIPLY"; nt.links.new(ft.outputs["Alpha"], fa.inputs[0]); nt.links.new(front.outputs[0], fa.inputs[1])
skin = nt.nodes.new("ShaderNodeRGB"); skin.outputs[0].default_value = (*SKIN, 1)
mx = nt.nodes.new("ShaderNodeMixRGB"); nt.links.new(fa.outputs[0], mx.inputs["Fac"]); nt.links.new(skin.outputs[0], mx.inputs[1]); nt.links.new(ft.outputs["Color"], mx.inputs[2])
nt.links.new(mx.outputs[0], b.inputs["Base Color"]); h.data.materials.append(hm)
# Roblox hair mesh (Short and Sleek - Black) with its own colour map
ver, V, N, UV, F = rbxmesh.load(HAIRMESH)
me = bpy.data.meshes.new("Hair"); me.from_pydata([(-x, z, y) for (x, y, z) in V], [], [tuple(f) for f in F]); me.update()
uvl = me.uv_layers.new()
for poly in me.polygons:
    for li in poly.loop_indices:
        vi = me.loops[li].vertex_index; u, v = UV[vi]; uvl.data[li].uv = (u, 1 - v)
for p in me.polygons: p.use_smooth = True
hair = bpy.data.objects.new("Hair", me); bpy.context.collection.objects.link(hair)
hair.scale = (2.15, 2.15, 2.15); hair.location = (0, 0.06, 1.6 + 0.25)
hmat = bpy.data.materials.new("HairM"); hmat.use_nodes = True; t = hmat.node_tree.nodes.new("ShaderNodeTexImage"); t.image = img(HAIRTEX)
hmat.node_tree.links.new(t.outputs["Color"], hmat.node_tree.nodes["Principled BSDF"].inputs["Base Color"]); hair.data.materials.append(hmat)
# copies: front, 3/4 and back
bpy.context.view_layer.update()
objs = [o for o in bpy.data.objects if o.type == "MESH"]
for k, ang in enumerate((0, 35, 180)):
    if k == 0: continue
    for o in objs:
        c = o.copy(); c.data = o.data; bpy.context.collection.objects.link(c)
        from mathutils import Matrix
        R = Matrix.Rotation(math.radians(ang), 4, "Z")
        c.matrix_world = Matrix.Translation((k * 5.5, 0, 0)) @ R @ o.matrix_world
bpy.ops.mesh.primitive_plane_add(size=60, location=(5.5, 0, -3)); fl = bpy.context.object
fm = bpy.data.materials.new("F"); fm.use_nodes = True; fm.node_tree.nodes["Principled BSDF"].inputs["Base Color"].default_value = (0.05, 0.05, 0.055, 1); fl.data.materials.append(fm)
sc = bpy.context.scene; sc.render.engine = "CYCLES"; sc.cycles.samples = 40; sc.view_settings.view_transform = "Standard"
sc.render.resolution_x, sc.render.resolution_y = 1500, 900
w = bpy.data.worlds.new("W"); sc.world = w; w.use_nodes = True; w.node_tree.nodes["Background"].inputs[0].default_value = (0.3, 0.32, 0.36, 1); w.node_tree.nodes["Background"].inputs[1].default_value = 0.7
for loc, en in (((-4, -10, 7), 2600), ((14, -8, 5), 1400), ((5, 9, 7), 1500)):
    L = bpy.data.lights.new("L", "AREA"); L.energy = en; L.size = 6; lo = bpy.data.objects.new("L", L); sc.collection.objects.link(lo); lo.location = loc
    lo.rotation_euler = (Vector((5.5, 0, 0)) - Vector(loc)).to_track_quat("-Z", "Y").to_euler()
cam = bpy.data.cameras.new("C"); cam.lens = 45; co = bpy.data.objects.new("C", cam); sc.collection.objects.link(co); sc.camera = co
co.location = (5.5, -17.5, 1.4); co.rotation_euler = (Vector((5.5, 0, -0.3)) - co.location).to_track_quat("-Z", "Y").to_euler()
sc.render.filepath = OUTPNG; bpy.ops.render.render(write_still=True); print("RENDERED", OUTPNG)
