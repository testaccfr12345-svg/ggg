"""Runs in Blender: dress.npz -> FBX. python fbx.py IN.npz OUT.fbx"""
import bpy, sys, logging
import numpy as np
logging.disable(logging.CRITICAL)
bpy.ops.wm.read_factory_settings(use_empty=True); q = np.load(sys.argv[1]); names = sorted({k.split('|')[0] for k in q.files})
for n in names:
    P3, N3, U3 = q[n + '|p'], q[n + '|n'], q[n + '|u']; area = np.linalg.norm(np.cross(P3[:, 1] - P3[:, 0], P3[:, 2] - P3[:, 0]), axis=1); far_ = np.min([np.abs(P3[:, i] - P3[:, j]).max(1) for i, j in ((0, 1), (1, 2), (0, 2))], 0); ok = (area > 1e-6) & (far_ > 1e-3); P3, N3, U3 = P3[ok], N3[ok], U3[ok]
    P, N, U = P3.reshape(-1, 3), N3.reshape(-1, 3), U3.reshape(-1, 2); mid = (P.min(0) + P.max(0)) / 2; P = P - mid
    V = np.stack([-P[:, 0], P[:, 2], P[:, 1]], 1); M = np.stack([-N[:, 0], N[:, 2], N[:, 1]], 1); key = np.round(np.concatenate([V * 4000, M * 200], 1)).astype(np.int64); _, first, inv = np.unique(key, axis=0, return_index=True, return_inverse=True); inv = inv.reshape(-1)
    print(n, len(P), flush=True)
    me = bpy.data.meshes.new(n); k = len(P); me.from_pydata(V[first].tolist(), [], inv.reshape(-1, 3).tolist()); me.update(); l = me.uv_layers.new(name='UVMap'); l.data.foreach_set('uv', np.stack([U[:, 0], 1 - U[:, 1]], 1).astype(np.float32).ravel()); me.normals_split_custom_set(M.tolist()); me.materials.append(bpy.data.materials.new('M_' + n))
    o = bpy.data.objects.new(n, me); o.location = (-mid[0], mid[2], mid[1]); bpy.context.scene.collection.objects.link(o); o.select_set(True)
bpy.ops.export_scene.fbx(filepath=sys.argv[2], use_selection=True, apply_unit_scale=True, global_scale=1.0, object_types={'MESH'}, mesh_smooth_type='OFF', use_tspace=False, add_leaf_bones=False, bake_anim=False, path_mode='STRIP'); print(len(names), 'meshes')
