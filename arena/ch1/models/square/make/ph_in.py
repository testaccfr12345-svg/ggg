"""runs in Blender: Poly Haven models -> fewer triangles -> npz (Roblox studs, y up). python ph_in.py OUT.npz id [target] [keep=a,b] [drop=x] [sharp=40]"""
import bpy, bmesh, logging, math, os, sys
import numpy as np
from mathutils import Vector
logging.disable(logging.CRITICAL)
WORK = os.environ.get('SQ_WORK', '/tmp/claude-0/s/397983799441/scratchpad/work_models/square'); G = 10 / 3


def one(asset, target, keep, drop, sharp, split):
    bpy.ops.wm.read_factory_settings(use_empty=True); bpy.ops.import_scene.gltf(filepath=f'{WORK}/src/ph/{asset}/{asset}.gltf'); obs = [o for o in bpy.data.objects if o.type == 'MESH' and (not keep or any(k in o.name for k in keep)) and not (drop and any(k in o.name for k in drop))]; res = []
    groups = [[o] for o in sorted(obs, key=lambda o: o.name)] if split else [obs]
    for g in groups:
        name = g[0].name if split else asset
        bpy.ops.object.select_all(action='DESELECT')
        for o in g: o.select_set(True)
        bpy.context.view_layer.objects.active = g[0]
        if g[0].data.users > 1: g[0].data = g[0].data.copy()
        bpy.ops.object.parent_clear(type='CLEAR_KEEP_TRANSFORM'); bpy.ops.object.make_single_user(object=True, obdata=True); bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
        if len(g) > 1: bpy.ops.object.join()
        o = bpy.context.view_layer.objects.active; me = o.data; bm = bmesh.new(); bm.from_mesh(me)
        for v in bm.verts: v.co *= G
        bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=.0008); bm.to_mesh(me); bm.free(); n0 = len(me.polygons)
        if me.has_custom_normals: bpy.ops.mesh.customdata_custom_splitnormals_clear()
        def count(): me.calc_loop_triangles(); return len(me.loop_triangles)
        want = target if not split else max(12, int(target * count() / max(1, sum(len(x.data.loop_triangles) or len(x.data.polygons) for x in g)))) if False else target
        def do():
            for m in list(o.modifiers): bpy.ops.object.modifier_apply(modifier=m.name)
        if want and count() > want:
            d = o.modifiers.new('p', 'DECIMATE'); d.decimate_type = 'DISSOLVE'; d.angle_limit = math.radians(2.0); d.delimit = {'UV'}; o.modifiers.new('t', 'TRIANGULATE'); do(); c = count()
            if c > want: d = o.modifiers.new('c', 'DECIMATE'); d.ratio = want / c; d.use_collapse_triangulate = True; do()
        for p in me.polygons: p.use_smooth = True
        me.set_sharp_from_angle(angle=math.radians(sharp)); o.modifiers.new('wn', 'WEIGHTED_NORMAL').keep_sharp = True; o.modifiers.new('t', 'TRIANGULATE').keep_custom_normals = True; do()
        me.calc_loop_triangles(); v = np.empty(len(me.vertices) * 3); me.vertices.foreach_get('co', v); v = v.reshape(-1, 3); ids = np.array([t.vertices[:] for t in me.loop_triangles]); lp = np.array([t.loops[:] for t in me.loop_triangles]); nr = np.empty(len(me.loops) * 3); me.corner_normals.foreach_get('vector', nr); nr = nr.reshape(-1, 3); uv = np.zeros(len(me.loops) * 2)
        if me.uv_layers: me.uv_layers[0].data.foreach_get('uv', uv)
        uv = uv.reshape(-1, 2); mt = np.array([me.polygons[t.polygon_index].material_index for t in me.loop_triangles]); R = lambda a: np.stack([a[:, 0], a[:, 2], -a[:, 1]], 1)
        res.append(dict(name=name, v=R(v), ids=ids, nrm=R(nr)[lp], uv=uv[lp], mat=mt, mats=[m.name if m else '' for m in me.materials], before=n0))
    return res


if __name__ == '__main__':
    a = sys.argv[sys.argv.index('--') + 1:] if '--' in sys.argv else sys.argv[1:]; kw = dict(x.split('=', 1) for x in a if '=' in x); a = [x for x in a if '=' not in x]
    r = one(a[1], int(a[2]) if len(a) > 2 else 0, [k for k in kw.get('keep', '').split(',') if k], [k for k in kw.get('drop', '').split(',') if k], float(kw.get('sharp', 40)), 'split' in kw); np.save(a[0], np.array(r, object), allow_pickle=True)
    for q in r: print('PH', a[1], q['name'], q['before'], '->', len(q['ids']), 'size', np.round(np.ptp(q['v'], axis=0), 2).tolist(), 'low', np.round(q['v'].min(0), 2).tolist(), q['mats'], 'uv', np.round([q['uv'].min(), q['uv'].max()], 2).tolist())
