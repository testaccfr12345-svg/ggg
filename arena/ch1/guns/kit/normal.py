"""normal.py GUN SET [size] [bevel mm]: painted height (paint.py) + round edges -> $GUN_WORK/GUN/SET_N.png"""
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from bl import *

gun, name = sys.argv[1:3]
size = int(sys.argv[3]) if len(sys.argv) > 3 else 1024
bevel = float(sys.argv[4]) if len(sys.argv) > 4 else 0.5
bpy.ops.wm.open_mainfile(filepath=work(gun, "full.blend"))
sc = bpy.context.scene
mine = [o for o in bpy.data.objects if o.get("set") == name]
h = np.load(work(gun, name + "_height.npy")).astype(np.float32)
N = h.shape[0]
H = bpy.data.images.new("H", N, N, alpha=False, float_buffer=True)
H.colorspace_settings.name = "Non-Color"
q = np.ones((N, N, 4), np.float32)
q[..., :3] = (h[..., None] + 1) * 0.5  # one unit of grey = 2 mm
H.pixels.foreach_set(q.ravel())
H.update()
img = bpy.data.images.new("N", size, size, alpha=False)
img.colorspace_settings.name = "Non-Color"
for o in mine:
    for s in o.material_slots:
        m = s.material = s.material.copy() if s.material else bpy.data.materials.new("x")
        m.use_nodes = True
        t = m.node_tree
        nd, lk = t.nodes, t.links
        nd.clear()
        im, ti = nd.new("ShaderNodeTexImage"), nd.new("ShaderNodeTexImage")
        im.image, ti.image, ti.interpolation = img, H, "Cubic"
        nd.active = im
        b, v = nd.new("ShaderNodeBump"), nd.new("ShaderNodeBevel")
        b.inputs["Strength"].default_value, b.inputs["Distance"].default_value = 1, 2.0
        v.samples, v.inputs["Radius"].default_value = 6, bevel
        d, out = nd.new("ShaderNodeBsdfDiffuse"), nd.new("ShaderNodeOutputMaterial")
        lk.new(ti.outputs[0], b.inputs["Height"])
        lk.new(v.outputs[0], b.inputs["Normal"])
        lk.new(b.outputs[0], d.inputs["Normal"])
        lk.new(d.outputs[0], out.inputs[0])
sc.render.engine = "CYCLES"
sc.cycles.samples, sc.cycles.use_denoising = 8, False
sc.render.threads_mode, sc.render.threads = "FIXED", int(os.environ.get("GUN_THREADS", 2))
sc.render.bake.margin = 8
sc.render.bake.margin_type = "EXTEND"
act(mine[0])
for o in mine:
    o.select_set(True)
bpy.ops.object.bake(type="NORMAL", use_clear=True)
img.filepath_raw, img.file_format = work(gun, name + "_N.png"), "PNG"
img.save()
print(name, "normal ok")
