# Render preview frames of r870_arms.blend from the first-person camera (Workbench).
# Usage: python r870_render.py -- BLEND OUTDIR frame1 frame2 ...
import bpy, sys, os
a = sys.argv[sys.argv.index("--") + 1:]
blend, out, frames = a[0], a[1], [int(x) for x in a[2:]]
bpy.ops.wm.open_mainfile(filepath=blend)
sc = bpy.context.scene
sc.render.engine = "CYCLES"
sc.cycles.device = "CPU"
sc.cycles.samples = 10
sc.cycles.use_denoising = False
sc.cycles.max_bounces = 2
sc.render.resolution_x, sc.render.resolution_y = 644, 363
w = sc.world or bpy.data.worlds.new("W")
sc.world = w
w.use_nodes = True
w.node_tree.nodes["Background"].inputs[0].default_value = (0.5, 0.58, 0.68, 1)
w.node_tree.nodes["Background"].inputs[1].default_value = 0.9
for m in bpy.data.materials:
    m.use_nodes = True
    bsdf = m.node_tree.nodes.get("Principled BSDF")
    if bsdf:
        bsdf.inputs["Base Color"].default_value = m.diffuse_color
        bsdf.inputs["Roughness"].default_value = 0.6
sun_d = bpy.data.lights.new("Sun", "SUN")
sun_d.energy = 3.0
sun = bpy.data.objects.new("Sun", sun_d)
sun.rotation_euler = (0.9, 0.3, 2.4)
sc.collection.objects.link(sun)
DBG = {"G_Receiver": (0.25, 0.25, 0.3), "G_Barrel": (0.02, 0.02, 0.02), "G_Tube": (0.1, 0.2, 0.5), "G_Forend": (0.45, 0.28, 0.12), "G_Grip": (0.5, 0.1, 0.1), "G_Stock": (0.1, 0.4, 0.1), "G_Butt": (0.1, 0.4, 0.1)}
for n, c in DBG.items():
    o = bpy.data.objects.get(n)
    if o:
        m = bpy.data.materials.new("dbg" + n)
        m.use_nodes = True
        m.node_tree.nodes["Principled BSDF"].inputs["Base Color"].default_value = (*c, 1)
        o.data.materials[0] = m
for o in bpy.data.objects:
    if o.name.startswith("L_") and o.type == "MESH":
        o.data.materials[0] = bpy.data.materials["Sleeve"] if o.name in ("L_Upper", "L_Fore") else o.data.materials[0]
shell = bpy.data.objects["Shell"]
from bpy_extras import anim_utils
ad = shell.animation_data
bag = anim_utils.action_get_channelbag_for_slot(ad.action, ad.action_slot)
vis = [fc for fc in bag.fcurves if fc.data_path == '["vis"]'][0]
os.makedirs(out, exist_ok=True)
for f in frames:
    sc.frame_set(f)
    hide = vis.evaluate(f) < 0.5
    for o in (shell, bpy.data.objects["ShellHead"]):
        o.hide_render = hide
    sc.render.filepath = os.path.join(out, "f%03d.png" % f)
    bpy.ops.render.render(write_still=True)
print("done", len(frames))
