"""Runs in Blender: washing for the wind, M3_Cloth.fbx. python cloth.py OUT_FOLDER
Every cloth hangs on its upper edge and is blown to +z. Its depth is the wind: RS.Look.Map_M3 makes Size.Z bigger and smaller and turns it around the line, so one mesh is enough for calm and gust.
Upper edge = z 0 = the back of the box, the belly = its front."""
import bpy, math, sys, logging
logging.disable(logging.CRITICAL); OUT = sys.argv[1]; bpy.ops.wm.read_factory_settings(use_empty=True); made = []


def cloth(name, w, h, depth, nu, nv, folds, phase, lift=0.0, pegs=4, tile=5.0, narrow=0.0):
    v, f, uv = [], [], []
    for j in range(nv + 1):
        for i in range(nu + 1):
            u, t = i / nu, j / nv; belly = math.sin(min(t * 1.25, 1) * math.pi / 2) ** 1.4 * (.62 + .38 * math.sin(math.pi * u) ** .7); wave = .5 + .5 * math.sin(2 * math.pi * (folds * u + phase + .22 * t) + .8 * math.sin(3 * t + phase * 5)); wave2 = .5 + .5 * math.sin(2 * math.pi * (folds * 2.3 * u + phase * 2 - .5 * t))
            z = depth * max(0, belly * (.66 + .24 * wave + .10 * wave2)) + depth * .10 * t * wave
            sag = .10 * abs(math.sin(math.pi * pegs * u)) * (1 - t) ** 2; hem = lift * max(0, u - .55) ** 2 * t * h + .07 * t * math.sin(2 * math.pi * (folds * u + phase)); x = (u - .5) * w * (1 - narrow * t * math.sin(math.pi * t * .9)); y = -t * h - sag * (1 if t < 1 else 0) + hem
            v.append((x, y, z)); uv.append((u * w / tile, 1 - t * h / tile))
    for j in range(nv):
        for i in range(nu): a = j * (nu + 1) + i; f.append((a, a + nu + 1, a + nu + 2, a + 1))  # front looks to +z
    q = [(-x, z, y) for x, y, z in v]; lo = [min(p[i] for p in q) for i in range(3)]; hi = [max(p[i] for p in q) for i in range(3)]; mid = [(a + b) / 2 for a, b in zip(lo, hi)]
    me = bpy.data.meshes.new(name); me.from_pydata([tuple(p[i] - mid[i] for i in range(3)) for p in q], [], f); l = me.uv_layers.new(name='UVMap')
    for p in me.polygons:
        for k in p.loop_indices: l.data[k].uv = uv[me.loops[k].vertex_index]
    me.polygons.foreach_set('use_smooth', [True] * len(me.polygons)); me.update(); me.materials.append(bpy.data.materials.new('M_' + name)); o = bpy.data.objects.new(name, me); o.location = mid; bpy.context.scene.collection.objects.link(o); made.append(o)
    print(name, 'size', [round(b - a, 2) for a, b in zip(lo, hi)], 'triangles', len(f) * 2)


cloth('SheetA', 4.4, 5.5, 1.5, 16, 12, 1.7, .10)
cloth('SheetB', 4.0, 5.2, 1.3, 16, 12, 2.3, .55, lift=.55)
cloth('SheetWide', 7.6, 5.4, 1.7, 24, 12, 2.6, .30, pegs=6)
cloth('Towel', 2.1, 3.4, .8, 8, 9, 1.2, .2, pegs=2)
cloth('Case', 2.4, 1.9, .55, 8, 6, 1.1, .7, pegs=2)
for o in made: o.select_set(True)
bpy.context.view_layer.objects.active = made[0]
bpy.ops.export_scene.fbx(filepath=f'{OUT}/M3_Cloth.fbx', use_selection=True, apply_unit_scale=True, global_scale=1.0, object_types={'MESH'}, mesh_smooth_type='FACE', use_tspace=False, add_leaf_bones=False, bake_anim=False, path_mode='STRIP')
