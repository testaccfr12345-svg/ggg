"""measure.py GUN SET [N]: measures the surface of one picture set -> $GUN_WORK/GUN/SET_<map>.npy (N x N, first row = bottom)
POS place in mm, NRM direction, ID part * 100 + material, AO shadow corners (14 mm), AW the same wide (45 mm), C1 C2 edges (0.4 and 1.5 mm, 1 = flat)
Parts in LOOSE (they come off or move) are measured as if they were alone, or they would be black where they sit in the gun."""
import json
import os
import sys
import time

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from bl import *

LOOSE = {"Magazine", "Rounds", "Bolt", "Shroud", "BoltCarrier", "ChargingHandle", "DustCover", "Trigger", "Lens", "Glass"}
gun, name = sys.argv[1:3]
N = int(sys.argv[3]) if len(sys.argv) > 3 else 2048
T0 = time.time()
bpy.ops.wm.open_mainfile(filepath=work(gun, "full.blend"))
sc = bpy.context.scene
mine = [o for o in bpy.data.objects if o.get("set") == name]
MATS = sorted({s.material.name.split(".")[0] for o in bpy.data.objects for s in o.material_slots if s.material})
PARTS = sorted(o.name for o in mine)
json.dump({"parts": PARTS, "mats": MATS}, open(work(gun, name + "_ids.json"), "w"))
sc.render.engine = "CYCLES"
sc.cycles.use_denoising = False
sc.render.threads_mode, sc.render.threads = "FIXED", int(os.environ.get("GUN_THREADS", 2))
sc.render.bake.margin = 6
sc.render.bake.margin_type = "EXTEND"
sc.world = bpy.data.worlds.new("w")
for o in mine:  # every part has its own materials from here on
    for s in o.material_slots:
        base = s.material.name.split(".")[0] if s.material else "Metal"
        m = s.material.copy() if s.material else bpy.data.materials.new("x")
        m.use_nodes = True
        m["base"], m["part"] = base, o.name
        s.material = m


def bake(kind, spp):
    img = bpy.data.images.new(kind, N, N, alpha=False, float_buffer=True)
    img.colorspace_settings.name = "Non-Color"
    for m in {s.material for o in mine for s in o.material_slots}:
        t = m.node_tree
        nd, lk = t.nodes, t.links
        nd.clear()
        im = nd.new("ShaderNodeTexImage")
        im.image = img
        nd.active = im
        out, e, g = nd.new("ShaderNodeOutputMaterial"), nd.new("ShaderNodeEmission"), nd.new("ShaderNodeNewGeometry")
        lk.new(e.outputs[0], out.inputs[0])
        if kind == "POS":
            lk.new(g.outputs["Position"], e.inputs[0])
        elif kind == "NRM":
            lk.new(g.outputs["True Normal"], e.inputs[0])
        elif kind == "ID":
            i = (PARTS.index(m["part"]) + 1) * 100 + MATS.index(m["base"])
            e.inputs[0].default_value = (i, i, i, 1)
        elif kind in ("AO", "AW"):
            n = nd.new("ShaderNodeAmbientOcclusion")
            n.samples, n.only_local = 8, m["part"] in LOOSE
            n.inputs["Distance"].default_value = 14 if kind == "AO" else 45
            lk.new(n.outputs["AO"], e.inputs[0])
        else:
            b, d = nd.new("ShaderNodeBevel"), nd.new("ShaderNodeVectorMath")
            b.samples = 8
            b.inputs["Radius"].default_value = {"C1": 0.4, "C2": 1.5}[kind]
            d.operation = "DOT_PRODUCT"
            lk.new(b.outputs[0], d.inputs[0])
            lk.new(g.outputs["Normal"], d.inputs[1])
            lk.new(d.outputs["Value"], e.inputs[0])
    sc.cycles.samples = spp
    act(mine[0])
    for o in mine:
        o.select_set(True)
    bpy.ops.object.bake(type="EMIT", use_clear=True)
    q = np.empty(N * N * 4, np.float32)
    img.pixels.foreach_get(q)
    q = q.reshape(N, N, 4)
    np.save(work(gun, "%s_%s.npy" % (name, kind)), q[..., :3] if kind in ("POS", "NRM") else q[..., 0])
    bpy.data.images.remove(img)
    print(name, kind, round(time.time() - T0, 1), flush=True)


for k in (sys.argv[4].split(",") if len(sys.argv) > 4 else ["POS", "NRM", "ID", "AO", "AW", "C1", "C2"]):
    bake(k, 1 if k in ("POS", "NRM", "ID") else 5)
