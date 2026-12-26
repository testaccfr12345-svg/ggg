import bpy, bmesh, math, sys, os
from mathutils import Vector

def reset():
    bpy.ops.wm.read_factory_settings(use_empty=True)

def box(name, size, loc, bevel=0.0, rot=(0,0,0)):
    bpy.ops.mesh.primitive_cube_add(size=1, location=loc, rotation=rot)
    o = bpy.context.active_object
    o.name = name
    o.scale = size
    bpy.ops.object.transform_apply(location=False, rotation=False, scale=True)
    if bevel > 0:
        m = o.modifiers.new("b", "BEVEL"); m.width = bevel; m.segments = 1
        bpy.ops.object.modifier_apply(modifier="b")
    return o

def cyl(name, r, h, loc, rot=(0,0,0), verts=10):
    bpy.ops.mesh.primitive_cylinder_add(vertices=verts, radius=r, depth=h, location=loc, rotation=rot)
    o = bpy.context.active_object; o.name = name
    return o

def join(name, objs):
    bpy.ops.object.select_all(action="DESELECT")
    for o in objs: o.select_set(True)
    bpy.context.view_layer.objects.active = objs[0]
    bpy.ops.object.join()
    o = bpy.context.active_object; o.name = name
    return o

def tris():
    n = 0
    for o in bpy.data.objects:
        if o.type == "MESH":
            o.data.calc_loop_triangles(); n += len(o.data.loop_triangles)
    return n

def export(path):
    for o in bpy.data.objects:
        if o.type == "MESH":
            bpy.context.view_layer.objects.active = o
            bpy.ops.object.select_all(action="DESELECT"); o.select_set(True)
            bpy.ops.object.origin_set(type="ORIGIN_GEOMETRY", center="BOUNDS")
    bpy.ops.object.select_all(action="SELECT")
    bpy.ops.export_scene.fbx(filepath=path, use_selection=True, apply_unit_scale=True, global_scale=1.0,
        object_types={"MESH"}, mesh_smooth_type="FACE", add_leaf_bones=False, bake_anim=False, path_mode="STRIP")

def render(path, colors, cam_loc, target, size=(900,600), samples=24):
    sc = bpy.context.scene
    sc.render.engine = "CYCLES"
    sc.cycles.device = "CPU"; sc.cycles.samples = samples; sc.cycles.use_denoising = False
    sc.render.resolution_x, sc.render.resolution_y = size
    if not sc.world: sc.world = bpy.data.worlds.new("w")
    sc.world.use_nodes = True
    sc.world.node_tree.nodes["Background"].inputs[0].default_value = (0.45,0.47,0.5,1)
    sc.world.node_tree.nodes["Background"].inputs[1].default_value = 0.6
    mats = {}
    for o in bpy.data.objects:
        if o.type == "MESH":
            for k, c in colors.items():
                if o.name.startswith(k):
                    if k not in mats:
                        m = bpy.data.materials.new(k); m.use_nodes = True
                        m.node_tree.nodes["Principled BSDF"].inputs[0].default_value = (*c, 1)
                        m.node_tree.nodes["Principled BSDF"].inputs["Roughness"].default_value = 0.7
                        mats[k] = m
                    o.data.materials.clear(); o.data.materials.append(mats[k])
    ld = bpy.data.lights.new("sun", "SUN"); ld.energy = 3
    lo = bpy.data.objects.new("sun", ld); sc.collection.objects.link(lo); lo.rotation_euler = (0.8, 0.3, 0.6)
    cam = bpy.data.cameras.new("c"); co = bpy.data.objects.new("c", cam); sc.collection.objects.link(co)
    co.location = cam_loc
    d = Vector(target) - Vector(cam_loc); co.rotation_euler = d.to_track_quat("-Z", "Y").to_euler()
    sc.camera = co
    sc.render.filepath = path
    bpy.ops.render.render(write_still=True)
    bpy.data.objects.remove(co); bpy.data.objects.remove(lo)
    for o in bpy.data.objects:
        if o.type == "MESH": o.data.materials.clear()

def boxuv(o, T=4.0):
    me = o.data
    if not me.uv_layers: me.uv_layers.new(name="UV")
    uv = me.uv_layers.active.data
    for poly in me.polygons:
        n = poly.normal; ax = max(range(3), key=lambda i: abs(n[i]))
        a, b = [(1, 2), (0, 2), (0, 1)][ax]
        for li in poly.loop_indices:
            v = me.vertices[me.loops[li].vertex_index].co
            uv[li].uv = (v[a] / T, v[b] / T)

def tapered(name, w0, d0, w1, d1, h, loc):
    import bmesh
    me = bpy.data.meshes.new(name); bm = bmesh.new()
    vs = [bm.verts.new((sx*w/2, sy*d/2, z)) for (w,d,z) in ((w0,d0,0),(w1,d1,h)) for (sx,sy) in ((-1,-1),(1,-1),(1,1),(-1,1))]
    for f in ((0,1,2,3),(7,6,5,4),(0,4,5,1),(1,5,6,2),(2,6,7,3),(3,7,4,0)):
        bm.faces.new([vs[i] for i in f])
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    bm.to_mesh(me); bm.free()
    o = bpy.data.objects.new(name, me); bpy.context.scene.collection.objects.link(o); o.location = loc
    return o

def lump(name, r, loc, seed=1, sub=2, squash=0.7):
    import random
    random.seed(seed)
    bpy.ops.mesh.primitive_ico_sphere_add(subdivisions=sub, radius=r, location=loc)
    o = bpy.context.active_object; o.name = name
    for v in o.data.vertices:
        v.co *= 1 + random.uniform(-0.12, 0.12)
        v.co.z *= squash
        if v.co.z < -r*squash*0.6: v.co.z = -r*squash*0.6
    return o

def clear_all():
    for o in list(bpy.data.objects): bpy.data.objects.remove(o)
