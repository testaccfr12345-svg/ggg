"""runs in Blender: writes one FBX for each model, the way Roblox reads it (Roblox x, y, z = Blender -x, z, y; every mesh has the middle of its box as origin)"""
import bpy, logging, pickle, sys
import numpy as np
logging.disable(logging.CRITICAL)
src, out = sys.argv[-2], sys.argv[-1]
n = 0
for name, meshes in pickle.load(open(src, 'rb')):
    bpy.ops.wm.read_factory_settings(use_empty=True); obs = []
    for part, m in meshes.items():
        used, ids = np.unique(m['ids'], return_inverse=True); v = m['v'][used]; v = np.stack([-v[:, 0], v[:, 2], v[:, 1]], 1); mid = (v.min(0) + v.max(0)) / 2; ids = ids.reshape(-1, 3)
        me = bpy.data.meshes.new(part); me.from_pydata((v - mid).tolist(), [], ids.tolist()); u = me.uv_layers.new(name='UVMap'); u.data.foreach_set('uv', m['uv'].reshape(-1)); k = m['nrm'].reshape(-1, 3); k = np.stack([-k[:, 0], k[:, 2], k[:, 1]], 1)
        me.polygons.foreach_set('use_smooth', [True] * len(me.polygons)); me.normals_split_custom_set(k.tolist()); me.materials.append(bpy.data.materials.new('M_' + part)); o = bpy.data.objects.new(part, me); o.location = mid.tolist(); bpy.context.scene.collection.objects.link(o); obs.append(o); assert len(me.polygons) == len(ids), (name, part)
    for o in obs: o.select_set(True)
    bpy.context.view_layer.objects.active = obs[0]
    bpy.ops.export_scene.fbx(filepath=f'{out}/{name}.fbx', use_selection=True, apply_unit_scale=True, global_scale=1.0, object_types={'MESH'}, mesh_smooth_type='FACE', use_tspace=False, add_leaf_bones=False, bake_anim=False, path_mode='STRIP'); n += 1
print('WROTE', n, 'files')
