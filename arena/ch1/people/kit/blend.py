"""blend.py: everything that needs Blender (as Python module bpy 5.x): meshes, soft shadow bake, FBX, preview pictures.
Blender (x, y, z) = Roblox (-x, z, y)."""
import math
import os
import sys
import tempfile
import bpy
import numpy as np
from mathutils import Matrix, Vector
from PIL import Image
from core import Chart, Grid, Mesh
import face as fc

TO = np.array([[-1.0, 0, 0], [0, 0, 1.0], [0, 1.0, 0]])  # Roblox -> Blender
RIG = {"Torso": (0, 0, 0), "Head": (0, 1.5, 0), "Left Arm": (-1.5, 0, 0), "Right Arm": (1.5, 0, 0), "Left Leg": (-0.5, -2, 0), "Right Leg": (0.5, -2, 0)}


def start():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    sc = bpy.context.scene
    sc.render.engine = "CYCLES"
    sc.cycles.device = "CPU"
    sc.render.threads_mode = "FIXED"
    sc.render.threads = int(os.environ.get("KIT_THREADS", "2"))
    return sc


def triangles(grids, size):
    """all grids of a piece -> vertices, faces, uv per corner. welded inside a grid, no empty triangles"""
    VV, FF, UV, SM = [], [], [], []
    base = 0
    for g in grids:
        if isinstance(g, Mesh):
            x, y, w, h, turned = g.chart.rect
            U, V = g.UV[:, 0], g.UV[:, 1]
            if turned:
                U, V = 1 - V, U
            uv = np.stack([(x + U * w) / size, 1 - (y + (1 - V) * h) / size], 1)
            T = g.T[:, ::-1] if g.mirror else g.T
            key = np.round(g.V / 2e-5).astype(np.int64)
            _, first, inv = np.unique(key, axis=0, return_index=True, return_inverse=True)
            VV.append(g.V[first])
            FF.append(inv.reshape(-1)[T] + base)
            UV.append(uv[T])
            SM.append(np.full(len(T), g.smooth))
            base += len(first)
            continue
        P = g.P
        n, m = P.shape[:2]
        flat = P.reshape(-1, 3)
        key = np.round(flat / 2e-5).astype(np.int64)
        _, first, inv = np.unique(key, axis=0, return_index=True, return_inverse=True)
        inv = inv.reshape(-1)
        x, y, w, h, turned = g.chart.rect
        U, V = np.meshgrid(g.U, g.V, indexing="ij")
        if turned:
            U, V = 1 - V, U
        uv = np.stack([(x + U * w) / size, 1 - (y + (1 - V) * h) / size], 2).reshape(-1, 2)
        i = np.arange(n - 1)[:, None] * m + np.arange(m - 1)[None]
        a, b, c, d = i, i + m, i + m + 1, i + 1
        # the shorter diagonal
        s1 = np.linalg.norm(flat[a] - flat[c], axis=-1) <= np.linalg.norm(flat[b] - flat[d], axis=-1) + 1e-9
        t1 = np.where(s1[..., None], np.stack([a, b, c], -1), np.stack([a, b, d], -1)).reshape(-1, 3)
        t2 = np.where(s1[..., None], np.stack([a, c, d], -1), np.stack([b, c, d], -1)).reshape(-1, 3)
        T = np.concatenate([t1, t2])
        q = inv[T]
        ok = (q[:, 0] != q[:, 1]) & (q[:, 1] != q[:, 2]) & (q[:, 0] != q[:, 2])
        ar = np.linalg.norm(np.cross(flat[T[:, 1]] - flat[T[:, 0]], flat[T[:, 2]] - flat[T[:, 0]]), axis=1)
        T, q = T[ok & (ar > 1e-8)], q[ok & (ar > 1e-8)]
        if g.mirror != g.flip:
            T, q = T[:, ::-1], q[:, ::-1]
        VV.append(flat[first])
        FF.append(q + base)
        UV.append(uv[T])
        SM.append(np.full(len(T), g.smooth))
        base += len(first)
    return np.concatenate(VV), np.concatenate(FF), np.concatenate(UV), np.concatenate(SM)


def mesh(name, V, T, uv, angle=46, at=(0, 0, 0)):
    me = bpy.data.meshes.new(name)
    B = (V + np.asarray(at, float)) @ TO.T
    me.from_pydata(B.tolist(), [], T.tolist())
    l = me.uv_layers.new(name="UVMap")
    if uv is not None:
        l.data.foreach_set("uv", uv.reshape(-1).astype(np.float32))
    me.polygons.foreach_set("use_smooth", np.ones(len(T), bool))
    me.update()
    me.set_sharp_from_angle(angle=math.radians(angle))
    big_faces_win(me, angle)
    o = bpy.data.objects.new(name, me)
    bpy.context.scene.collection.objects.link(o)
    return o


def big_faces_win(me, angle):
    """own normals: at a broken edge the big flat face keeps its flat light, only the narrow strip is shaded round"""
    n = len(me.polygons)
    fn, ar, vi = np.empty(n * 3, np.float32), np.empty(n, np.float32), np.empty(n * 3, np.int32)
    me.polygons.foreach_get("normal", fn)
    me.polygons.foreach_get("area", ar)
    me.loops.foreach_get("vertex_index", vi)
    fn = fn.reshape(-1, 3)
    f = np.repeat(np.arange(n), 3)
    order = np.argsort(vi, kind="stable")
    v, f_ = vi[order], f[order]
    start = np.flatnonzero(np.r_[True, v[1:] != v[:-1]])
    end = np.r_[start[1:], len(v)]
    c = math.cos(math.radians(angle))
    out = np.empty((len(vi), 3), np.float32)
    for a, e in zip(start, end):
        q = f_[a:e]
        N = fn[q]
        w = ((N @ N.T) > c) * ar[q][None] ** 1.5
        R = w @ N
        out[order[a:e]] = R / np.maximum(np.linalg.norm(R, axis=1, keepdims=True), 1e-9)
    me.normals_split_custom_set(out.tolist())


def build(p, size):
    """all pieces as objects, standing straight. returns {name: (object, info)}"""
    out = {}
    for name, q in p.pieces.items():
        V, T, uv, _ = triangles(q["grids"], size)
        lo, hi = V.min(0), V.max(0)
        o = mesh(name, V, T, uv, 46, RIG[q["block"]])
        out[name] = (o, dict(block=q["block"], size=[round(float(v), 4) for v in hi - lo], offset=[round(float(v), 4) for v in (hi + lo) / 2], triangles=int(len(T))))
    return out


def head_mesh(name="HeadBlock"):
    """the REAL round R6 head (npc/rbx/head.mesh, from the Roblox client). object + info"""
    here = os.path.dirname(os.path.abspath(__file__))
    sys.path.insert(0, os.path.join(here, "../../../npc/rbx"))
    import rbxmesh
    _, V, _, _, T = rbxmesh.load(os.path.join(here, "../../../npc/rbx/head.mesh"))
    V, T = np.array(V, float), np.array(T, int)
    key = np.round(V / 2e-5).astype(np.int64)
    _, first, inv = np.unique(key, axis=0, return_index=True, return_inverse=True)
    V, T = V[first], inv.reshape(-1)[T]
    o = mesh(name, V, T, np.zeros((len(T), 3, 2)), 60, RIG["Head"])
    lo, hi = V.min(0), V.max(0)
    return o, dict(block=None, size=[round(float(v), 4) for v in hi - lo], offset=[0, round(float((hi + lo)[1] / 2), 4), 0], triangles=len(T))


def body_blocks(names):
    """the plain blocks that stay visible (hands, bare arms)"""
    out = {}
    for n in names:
        hx = 1.0 if n == "Torso" else 0.5
        V = np.array([[x, y, z] for x in (-hx, hx) for y in (-1, 1) for z in (-0.5, 0.5)], float)
        T = np.array([[0, 1, 3], [0, 3, 2], [4, 6, 7], [4, 7, 5], [0, 4, 5], [0, 5, 1], [2, 3, 7], [2, 7, 6], [0, 2, 6], [0, 6, 4], [1, 5, 7], [1, 7, 3]])
        out[n] = mesh("Block_" + n.replace(" ", ""), V, T, None, 30, RIG[n])
    return out


# ---------------------------------------------------------------- soft shadow
def bake_ao(p, objs, blocks, size=512, samples=28):
    """ambient occlusion of every body part alone (an arm must not leave its shadow on the chest). 0..1, size x size"""
    sc = bpy.context.scene
    im = bpy.data.images.new("AO", size, size, float_buffer=False)
    im.colorspace_settings.name = "Non-Color"
    m = bpy.data.materials.new("AOm")
    m.use_nodes = True
    t = m.node_tree.nodes.new("ShaderNodeTexImage")
    t.image = im
    m.node_tree.nodes.active = t
    sc.cycles.samples = samples
    sc.cycles.use_denoising = False
    if not sc.world:
        sc.world = bpy.data.worlds.new("W")
    sc.world.light_settings.distance = 0.55
    sc.render.bake.margin = 3
    groups = {"Torso": [], "Left Arm": [], "Left Leg": [], "Head": []}
    for n, (o, info) in objs.items():
        o.data.materials.clear()
        o.data.materials.append(m)
        if info["block"] in groups:
            groups[info["block"]].append(o)
    every = [o for o in bpy.data.objects if o.type == "MESH"]
    first = True
    for g, L in groups.items():
        if not L:
            continue
        show = set(L)
        if g in blocks:
            show.add(blocks[g])
        if g == "Torso":  # the head stands on the collar
            show.add(blocks["Head"])
        for o in every:
            o.hide_render = o not in show
        bpy.ops.object.select_all(action="DESELECT")
        for o in L:
            o.select_set(True)
        bpy.context.view_layer.objects.active = L[0]
        bpy.ops.object.bake(type="AO", use_clear=first, margin=3)
        first = False
    for o in every:
        o.hide_render = False
    a = np.empty(size * size * 4, np.float32)
    im.pixels.foreach_get(a)
    a = a.reshape(size, size, 4)[::-1, :, 0]
    bpy.data.images.remove(im)
    return a


# ---------------------------------------------------------------- files
def export(path, objs):
    """one FBX, one mesh per piece, in studs. every mesh has the middle of its box as origin"""
    keep = []
    for n, (o, info) in objs.items():
        q = o.copy()
        q.data = o.data.copy()
        bpy.context.scene.collection.objects.link(q)
        keep.append((o, n, q))
    for o, n, q in keep:
        o.name = n + "_src"
        o.data.name = n + "_src"
    for o, n, q in keep:
        q.name = n
        q.data.name = n
        assert q.name == n, n
        q.data.materials.clear()
        c = np.array(objs[n][1]["offset"]) + np.array(RIG[objs[n][1]["block"] or "Head"])
        c = Vector((TO @ c).tolist())
        q.data.transform(Matrix.Translation(-c))
        q.location = c
    bpy.ops.object.select_all(action="DESELECT")
    for _, _, q in keep:
        q.select_set(True)
    bpy.context.view_layer.objects.active = keep[0][2]
    bpy.context.view_layer.update()
    bpy.ops.export_scene.fbx(filepath=path, use_selection=True, apply_unit_scale=True, global_scale=1.0, object_types={"MESH"}, mesh_smooth_type="FACE", use_tspace=False, add_leaf_bones=False, bake_anim=False, path_mode="STRIP")
    for o, n, q in keep:
        bpy.data.objects.remove(q)
        o.name = n


def face_plates():
    """{name: object}"""
    out = {}
    for n, P, U, V in fc.plates():
        a, b = P.shape[:2]
        flat = P.reshape(-1, 3)
        uv = np.stack(np.meshgrid(U, V, indexing="ij"), 2).reshape(-1, 2)
        i = (np.arange(a - 1)[:, None] * b + np.arange(b - 1)[None]).reshape(-1)
        T = np.concatenate([np.stack([i, i + b, i + b + 1], 1), np.stack([i, i + b + 1, i + 1], 1)])
        lo, hi = flat.min(0), flat.max(0)
        o = mesh(n, flat, T, uv[T], 180, RIG["Head"])
        out[n] = (o, dict(block="Head", size=[round(float(v), 4) for v in hi - lo], offset=[round(float(v), 4) for v in (hi + lo) / 2], triangles=len(T)))
    return out


# ---------------------------------------------------------------- pictures
def lin(c):
    return [((v / 255 + 0.055) / 1.055) ** 2.4 if v / 255 > 0.04045 else v / 255 / 12.92 for v in c]


def material(name, C=None, N=None, R=None, color=None, over=None, rough=0.62):
    m = bpy.data.materials.new(name)
    m.use_nodes = True
    nt = m.node_tree
    b = next(n for n in nt.nodes if n.type == "BSDF_PRINCIPLED")
    b.inputs["Roughness"].default_value = rough
    b.inputs["Specular IOR Level"].default_value = 0.35

    def tex(f, data):
        t = nt.nodes.new("ShaderNodeTexImage")
        t.image = bpy.data.images.load(f)
        if data:
            t.image.colorspace_settings.name = "Non-Color"
        return t
    if color is not None:
        b.inputs["Base Color"].default_value = (*lin(color), 1)
    if C:
        nt.links.new(tex(C, False).outputs[0], b.inputs["Base Color"])
    if over:  # colour of the part shines through where the picture is empty
        t = tex(over, False)
        t.image.alpha_mode = "STRAIGHT"
        mx = nt.nodes.new("ShaderNodeMix")
        mx.data_type = "RGBA"
        ins = [s for s in mx.inputs if s.enabled]
        nt.links.new(t.outputs["Alpha"], ins[0])
        ins[1].default_value = (*lin(color), 1)
        nt.links.new(t.outputs["Color"], ins[2])
        nt.links.new([s for s in mx.outputs if s.enabled][0], b.inputs["Base Color"])
    if R:
        nt.links.new(tex(R, True).outputs[0], b.inputs["Roughness"])
    if N:
        nm = nt.nodes.new("ShaderNodeNormalMap")
        nt.links.new(tex(N, True).outputs[0], nm.inputs["Color"])
        nt.links.new(nm.outputs[0], b.inputs["Normal"])
    return m


def studio(samples=20):
    """the same light as the picture of the approved soldier: grey room, three big lamps. the lamps turn with the camera"""
    sc = bpy.context.scene
    sc.cycles.samples = samples
    sc.cycles.use_adaptive_sampling = True
    sc.cycles.adaptive_threshold = 0.04
    sc.cycles.use_denoising = True
    sc.cycles.max_bounces = 4
    sc.view_settings.view_transform = "Standard"
    sc.render.use_persistent_data = True
    w = sc.world = sc.world or bpy.data.worlds.new("W")
    w.use_nodes = True
    bg = next((n for n in w.node_tree.nodes if n.type == "BACKGROUND"), None)
    if bg is None:
        bg = w.node_tree.nodes.new("ShaderNodeBackground")
        o = next((n for n in w.node_tree.nodes if n.type == "OUTPUT_WORLD"), None) or w.node_tree.nodes.new("ShaderNodeOutputWorld")
        w.node_tree.links.new(bg.outputs[0], o.inputs[0])
    bg.inputs[0].default_value = (0.3, 0.32, 0.36, 1)
    bg.inputs[1].default_value = 0.62
    piv = bpy.data.objects.new("Pivot", None)
    sc.collection.objects.link(piv)
    for loc, en, sz in (((-4.5, -7.5, 6.5), 900, 4.0), ((6.5, -6.0, 2.5), 330, 5.0), ((3.0, 7.5, 6.0), 900, 4.0)):
        L = bpy.data.lights.new("L", "AREA")
        L.energy, L.size = en, sz
        o = bpy.data.objects.new("L", L)
        sc.collection.objects.link(o)
        o.location = loc
        o.rotation_euler = (Vector((0, 0, 0)) - Vector(loc)).to_track_quat("-Z", "Y").to_euler()
        o.parent = piv
    V = np.array([[-30, -3.0, -30], [30, -3.0, -30], [30, -3.0, 30], [-30, -3.0, 30]], float)
    fl = mesh("Floor", V, np.array([[0, 2, 1], [0, 3, 2]]), None)
    fl.data.materials.append(material("FloorM", color=(66, 66, 70), rough=0.8))
    cam = bpy.data.cameras.new("Cam")
    co = bpy.data.objects.new("Cam", cam)
    sc.collection.objects.link(co)
    sc.camera = co
    return piv, co


def look(piv, co, turn, target, dist, height, lens):
    """turn = degrees: 0 from the front, 90 = from his left side, 180 from behind"""
    a = math.radians(turn)
    piv.rotation_euler = (0, 0, a)
    t = Vector((-target[0], target[2], target[1]))
    d = Matrix.Rotation(a, 3, "Z") @ Vector((0, -dist, height))
    co.location = t + d
    co.rotation_euler = (t - co.location).to_track_quat("-Z", "Y").to_euler()
    co.data.lens = lens


def shoot(path, w, h):
    sc = bpy.context.scene
    sc.render.resolution_x, sc.render.resolution_y = w, h
    sc.render.resolution_percentage = 100
    sc.render.filepath = path
    sc.render.image_settings.file_format = "PNG"
    bpy.ops.render.render(write_still=True)
    return Image.open(path).convert("RGB")
