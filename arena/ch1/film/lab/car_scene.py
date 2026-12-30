"""car_scene.py: the scene of car.py as a real Blender file (every block an object with its own keys) and pictures of it"""
import bpy, numpy as np, math
from mathutils import Matrix, Vector
TO = np.array([[-1.0, 0, 0], [0, 0, 1.0], [0, 1.0, 0]])
def bl(m): q = np.eye(4); q[:3, :3] = TO @ m[:3, :3] @ TO.T; q[:3, 3] = TO @ m[:3, 3]; return Matrix(q.tolist())
def mat(n, c, a=1):
    m = bpy.data.materials.new(n); m.use_nodes = True; b = m.node_tree.nodes["Principled BSDF"]; b.inputs["Base Color"].default_value = (*c, 1); b.inputs["Roughness"].default_value = .5; b.inputs["Alpha"].default_value = a; return m
def obj(n, P, T, m): me = bpy.data.meshes.new(n); me.from_pydata((np.asarray(P) @ TO.T).tolist(), [], [list(t) for t in T]); me.materials.append(m); o = bpy.data.objects.new(n, me); bpy.context.scene.collection.objects.link(o); o.rotation_mode = "QUATERNION"; return o
def build(C, car, F, tag=""):
    H = [f + [h] for f, h in zip(F, C.HAT)] if F else None; F = H
    """car = pictures of six blocks, F = of the man (or None). returns nothing: everything has keys"""
    blk, gls, tyre, inn = mat("paint", (.02, .02, .025)), mat("glass", (.02, .03, .04), .35), mat("tyre", (.05, .05, .05)), mat("inside", (.12, .09, .07)); O = []
    parts = [([n for n in C.MESH if n not in ("DoorRR", "WinRR", "Inside", "Plates") and not n.startswith(("Wheel", "Win", "Glass"))], 0, (0, 0, 0), blk), (["WinQ", "GlassB", "GlassF", "WinRL", "WinFR", "WinFL"], 0, (0, 0, 0), gls), (["Inside"], 0, (0, 0, 0), inn), (["DoorRR"], 1, C.HINGE, blk), (["WinRR"], 1, C.HINGE, gls)] + [(["Wheel" + w], 2 + i, C.AX[w], tyre) for i, w in enumerate(("FL", "FR", "RL", "RR"))]
    for names, k, off, m in parts: P = np.concatenate([C.MESH[n] for n in names]).reshape(-1, 3) - np.array(off); O.append((obj(tag + names[0], P, np.arange(len(P)).reshape(-1, 3).tolist(), m), car, k))
    if F:
        cols = [(.06, .06, .07), (.5, .3, .2), (.8, .78, .74), (.8, .78, .74), (.2, .2, .22), (.2, .2, .22)]
        for i, (n, k) in enumerate((("chest", "torso"), ("head", "head"), ("armR", "arm"), ("armL", "arm"), ("legR", "leg"), ("legL", "leg"))): P, T = C.cube(np.eye(4), C.BOX[k], less=0); O.append((obj("man_" + n, P, T, mat(n, cols[i])), F, i))
        P, T = C.cube(np.eye(4), (.98, .06, 1.16), (0, -.17, 0), 0); O.append((obj("man_brim", P, T, mat("hat", (.7, .62, .48))), F, 6)); P, T = C.cube(np.eye(4), (.5, .24, .6), (0, .07, 0), 0); O.append((obj("man_crown", P, T, mat("hat2", (.7, .62, .48))), F, 6)); P, T = C.cube(np.eye(4), (.3, .06, .05), (0, .12, -.6), 0); O.append((obj("man_eyes", P, T, mat("eyes", (0, 0, 0))), F, 1))
    for o, S, k in O:
        for i, b in enumerate(S): o.matrix_world = bl(b[k]); o.keyframe_insert("location", frame=i); o.keyframe_insert("rotation_quaternion", frame=i)
    def flat(n, x0, x1, y, z0, z1, c): obj(n, [(x0, y, z0), (x1, y, z0), (x1, y, z1), (x0, y, z1)], [(0, 1, 2, 3)], mat(n, c))
    flat("pavement", -90, 90, 0, -2, 15.6, (.42, .4, .38)); flat("road", -90, 90, -.6, 15.6, 46, (.12, .12, .13)); obj("curb", [(-90, 0, 15.6), (90, 0, 15.6), (90, -.6, 15.6), (-90, -.6, 15.6)], [(0, 1, 2, 3)], mat("curb", (.5, .48, .45)))
    s = bpy.data.lights.new("sun", "SUN"); s.energy = 3; s.angle = .05; o = bpy.data.objects.new("sun", s); o.rotation_euler = (math.radians(48), 0, math.radians(200)); bpy.context.scene.collection.objects.link(o); w = bpy.data.worlds.new("w"); bpy.context.scene.world = w; w.use_nodes = True; w.node_tree.nodes["Background"].inputs[0].default_value = (.7, .75, .8, 1); w.node_tree.nodes["Background"].inputs[1].default_value = .7
    bpy.context.scene.frame_end = len(car) - 1
def shots(out, frames, eye, look, lens=40, size=(420, 236), cols=5):
    from PIL import Image, ImageDraw
    sc = bpy.context.scene; c = bpy.data.objects.get("cam") or bpy.data.objects.new("cam", bpy.data.cameras.new("cam")); sc.camera = c
    if c.name not in sc.collection.objects: sc.collection.objects.link(c)
    c.data.angle = math.radians(lens); e, l = Vector(TO @ np.array(eye, float)), Vector(TO @ np.array(look, float)); c.location = e; c.rotation_mode = "QUATERNION"; c.rotation_quaternion = (l - e).to_track_quat("-Z", "Y")
    sc.render.engine = "CYCLES"; sc.cycles.device = "CPU"; sc.cycles.samples = 6; sc.cycles.use_denoising = False; sc.cycles.max_bounces = 2; sc.render.resolution_x, sc.render.resolution_y = size; sc.render.resolution_percentage = 100; ims = []
    for f in frames:
        sc.frame_set(int(f)); sc.render.filepath = out + "_t.png"; bpy.ops.render.render(write_still=True); im = Image.open(out + "_t.png").convert("RGB"); ImageDraw.Draw(im).text((5, 5), "%.2f" % (f / 30), fill="yellow"); ims.append(im)
    S = Image.new("RGB", (size[0] * cols, size[1] * ((len(ims) + cols - 1) // cols))); [S.paste(im, (i % cols * size[0], i // cols * size[1])) for i, im in enumerate(ims)]; S.save(out)
def save(path, C, A, O, F, G): build(C, O, F); bpy.ops.wm.save_as_mainfile(filepath=path)
