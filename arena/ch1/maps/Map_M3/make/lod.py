"""Runs in Blender: fewer triangles for things that stand far away. python lod.py WANT.json (list of [model, mesh, share, file.npz with pos nrm uv, out.npz])"""
import bpy, json, sys, logging
import numpy as np
logging.disable(logging.CRITICAL)
for name, mesh, share, src, out in json.load(open(sys.argv[1])):
    q = np.load(src); P, U = q['pos'], q['uv']; bpy.ops.wm.read_factory_settings(use_empty=True)
    key = np.round(P.reshape(-1, 3) * 2000).astype(np.int64); _, first, inv = np.unique(key, axis=0, return_index=True, return_inverse=True); V = P.reshape(-1, 3)[first]; F = inv.reshape(-1, 3)
    ok = (F[:, 0] != F[:, 1]) & (F[:, 1] != F[:, 2]) & (F[:, 0] != F[:, 2]); F, U = F[ok], U[ok]; me = bpy.data.meshes.new('m'); me.from_pydata(V.tolist(), [], F.tolist())
    l = me.uv_layers.new(name='UVMap')
    if len(me.polygons) != len(F): print('faces differ', name, mesh)
    for i, p in enumerate(me.polygons):
        for j, k in enumerate(p.loop_indices): l.data[k].uv = U[i][j]
    o = bpy.data.objects.new('m', me); bpy.context.scene.collection.objects.link(o); m = o.modifiers.new('d', 'DECIMATE'); m.ratio = share; m.use_collapse_triangulate = True
    d = o.evaluated_get(bpy.context.evaluated_depsgraph_get()).to_mesh(); d.calc_loop_triangles(); T = d.loop_triangles; l = d.uv_layers[0].data
    pos = np.array([[d.vertices[i].co[:] for i in t.vertices] for t in T]); uv = np.array([[l[i].uv[:] for i in t.loops] for t in T]); print(name, mesh, len(P), '>', len(pos)); np.savez(out, pos=pos, uv=uv)
