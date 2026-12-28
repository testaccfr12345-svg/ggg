# quick look at a car before it is baked: python carview.py HerCar OUT [clay] [open]
from mk import *
import car
n, out = sys.argv[1:3]; reset(); bpy.ops.wm.open_mainfile(filepath=f'{BL}/{n}.blend'); S = bpy.context.scene; S.render.threads_mode = 'FIXED'; S.render.threads = THREADS; C = car.CARS[n]
gm = bpy.data.materials.new('gl'); gm.use_nodes = True; b = gm.node_tree.nodes['Principled BSDF']; b.inputs['Base Color'].default_value = (.01, .012, .015, 1); b.inputs['Roughness'].default_value = .05; b.inputs['Alpha'].default_value = .4
flat = {}
for o in bpy.data.objects:      # plain colours: shapes first, quick
    for q in o.material_slots if o.type == 'MESH' else ():
        if not q.material: continue
        k = q.material.name.split('|')[-1].split('@')[0]; c = LIB.get(k)
        if not c: continue
        if k not in flat: m = bpy.data.materials.new('f_' + k); m.use_nodes = True; p = m.node_tree.nodes['Principled BSDF']; p.inputs['Base Color'].default_value = (*lin(c['col']), 1); p.inputs['Roughness'].default_value = c.get('rough', .5); p.inputs['Metallic'].default_value = .8 if k in ('chrom',) else 0; flat[k] = m
        q.material = flat[k]
for o in list(bpy.data.objects):
    if o.name.startswith(('Win', 'Glass')): o.data.materials.clear(); o.data.materials.append(gm)
    if o.name == 'Wheel':
        for z in C['ax']:
            for s in (1, -1): c = car.dup(o); c.location = P(s * (C['W'] / 2 - .43), C['wr'], z); c.scale = (s, 1, 1)
        o.hide_render = True; continue
    if o.name in ('Steer', 'Extra'): continue
    c = car.dup(o); c.scale = (-1, 1, 1)
bpy.ops.mesh.primitive_plane_add(size=300); g = bpy.context.object; m = bpy.data.materials.new('g'); m.use_nodes = True; m.node_tree.nodes['Principled BSDF'].inputs[0].default_value = (.1, .1, .11, 1); g.data.materials.append(m)
w = bpy.data.worlds.new('w'); S.world = w; w.use_nodes = True; w.node_tree.nodes['Background'].inputs[0].default_value = (.5, .55, .65, 1)
for p, e in (((9, 12, 14), 6000), ((-12, -9, 9), 2200)): l = bpy.data.lights.new('l', 'AREA'); l.energy = e; l.size = 8; q = bpy.data.objects.new('l', l); S.collection.objects.link(q); q.location = p; q.rotation_euler = (-q.location).to_track_quat('-Z', 'Y').to_euler()
cd = bpy.data.cameras.new('c'); cd.lens = 52; co = bpy.data.objects.new('c', cd); S.collection.objects.link(co); S.camera = co; S.render.resolution_x = 800; S.render.resolution_y = 450; S.cycles.samples = 5; S.cycles.use_denoising = True; S.view_settings.view_transform = 'Standard'; S.render.image_settings.file_format = 'JPEG'
from PIL import Image
im = Image.new('RGB', (1600, 900))
for i, (a, h, d) in enumerate(((35, 5.5, 23), (92, 3.4, 23), (152, 6.5, 23), (0, 2.6, 19))): r = math.radians(a); co.location = (math.sin(r) * d, math.cos(r) * d, h); co.rotation_euler = (Vector((0, 0, 2.2 if C.get('box') else 1.9)) - co.location).to_track_quat('-Z', 'Y').to_euler(); S.render.filepath = f'{WORK}/cv.jpg'; bpy.ops.render.render(write_still=True); im.paste(Image.open(f'{WORK}/cv.jpg'), (i % 2 * 800, i // 2 * 450))
im.save(out)
