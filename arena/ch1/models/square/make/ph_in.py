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
        for q in g:
            if q.data.shape_keys: q.shape_key_clear()
        bpy.ops.object.parent_clear(type='CLEAR_KEEP_TRANSFORM'); bpy.ops.object.make_single_user(object=True, obdata=True); bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
        if len(g) > 1: bpy.ops.object.join()
        o = bpy.context.view_layer.objects.active; me = o.data
        if me.shape_keys: o.shape_key_clear()
        bm = bmesh.new(); bm.from_mesh(me)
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


JOBS = {   # file: (asset, triangles, keep, drop, soft edge angle)
 'bino_mid': ('binoculars', 420, ['column'], [], 40), 'bino_l': ('binoculars', 1900, ['left'], [], 40), 'bino_r': ('binoculars', 1900, ['right'], [], 40), 'bino_strap': ('binoculars', 760, ['strap'], [], 60),
 'torch': ('small_plastic_torch', 1500, [], [], 40), 'radio': ('vintage_radio_transceiver', 2600, [], ['antenna', 'cable', 'dial', 'microphone', 'morse', 'speaker'], 40), 'radio_dial': ('vintage_radio_transceiver', 170, ['dial'], [], 40), 'radio_antenna': ('vintage_radio_transceiver', 1000, ['antenna'], [], 40), 'radio_cable': ('vintage_radio_transceiver', 800, ['cables', 'speaker_plug', 'microphone_plug'], [], 60), 'radio_mic': ('vintage_radio_transceiver', 900, ['microphone'], ['plug'], 40), 'radio_speaker': ('vintage_radio_transceiver', 320, ['speaker'], ['plug'], 40),
 'med_box': ('medical_box', 700, ['medical_box'], ['handle', 'latch', 'lid'], 40), 'med_lid': ('medical_box', 520, ['lid'], [], 40), 'med_bits': ('medical_box', 480, ['handle', 'latch'], [], 40), 'thermos': ('modified_thermos', 1300, [], [], 40), 'clipboard': ('clipboard', 640, [], [], 40),
 'frame_oval': ('hanging_picture_frame_03', 1500, [], ['glass'], 50), 'frame_black': ('standing_picture_frame_01', 700, [], [], 40), 'frame_white': ('hanging_picture_frame_02', 900, [], [], 40), 'frame_white2': ('standing_picture_frame_02', 700, [], [], 40),
 'hammer': ('cross_pein_hammer', 260, [], [], 40), 'wrench_adj': ('adjustable_wrench', 420, [], [], 40), 'wrench_comb': ('combination_wrench', 240, [], [], 40), 'wrench_pipe': ('pipe_wrench', 520, [], [], 40), 'pliers': ('pliers', 400, [], [], 40), 'hacksaw': ('rusted_hacksaw', 520, [], [], 40), 'saw': ('handsaw_wood', 320, [], [], 40), 'driver': ('screwdriver', 230, [], [], 40), 'driver_flat': ('flathead_screwdriver', 230, [], [], 40), 'boltcut': ('bolt_cutters_01', 520, [], [], 40), 'crowbar': ('crowbar_01', 240, [], [], 40), 'vice': ('bench_vice_01', 900, [], [], 40), 'toolbox': ('metal_toolbox', 1500, [], [], 40),
 'lamp_post': ('street_lamp_01', 2700, [], [], 40), 'lamp_wall': ('street_lamp_02', 2300, [], [], 40), 'cafe_table': ('outdoor_table_chair_set_01', 760, ['table'] , ['chair_01', 'chair_02'], 40), 'cafe_chair': ('outdoor_table_chair_set_01', 980, ['chair_01'], [], 40), 'pot': ('planter_pot_clay', 300, [], [], 40), 'aloe': ('potted_plant_04', 1000, [], [], 40), 'basket': ('wicker_basket_01', 700, [], [], 50), 'basket2': ('wicker_basket_02', 900, [], [], 50),
 'lime': ('food_lime_01', 60, [], [], 60), 'avocado': ('food_avocado_01', 72, [], [], 60), 'lemon': ('lemon', 64, [], [], 60), 'apple': ('food_apple_01', 80, [], [], 60), 'pomegranate': ('food_pomegranate_01', 90, [], [], 60), 'potato': ('sweet_potato', 64, [], [], 60), 'onion': ('yellow_onion', 80, [], [], 60), 'rim': ('rusted_wheel_rim_01', 800, [], [], 40), 'notepads': ('office_notepads', 0, [], [], 40), 'chair': ('plastic_monobloc_chair_01', 1000, [], [], 40)}

if __name__ == '__main__':
    a = sys.argv[1:]
    if a and a[0] == 'all':
        os.makedirs(WORK + '/ph', exist_ok=True)
        for f, (asset, n, keep, drop, sharp) in JOBS.items():
            if len(a) > 1 and f not in a[1:]: continue
            try: r = one(asset, n, keep, drop, sharp, False)
            except Exception as e: print('PH FAIL', f, e, flush=True); continue
            np.save(f'{WORK}/ph/{f}.npy', np.array(r, object), allow_pickle=True); q = r[0]; print('PH', f, q['before'], '->', len(q['ids']), 'size', np.round(np.ptp(q['v'], axis=0), 2).tolist(), 'low', np.round(q['v'].min(0), 2).tolist(), q['mats'], 'uv', np.round([q['uv'].min(), q['uv'].max()], 2).tolist(), flush=True)
    else:
        kw = dict(x.split('=', 1) for x in a if '=' in x); a = [x for x in a if '=' not in x]; r = one(a[1], int(a[2]) if len(a) > 2 else 0, [k for k in kw.get('keep', '').split(',') if k], [k for k in kw.get('drop', '').split(',') if k], float(kw.get('sharp', 40)), 'split' in kw); np.save(a[0], np.array(r, object), allow_pickle=True)
        for q in r: print('PH', a[1], q['name'], q['before'], '->', len(q['ids']), 'size', np.round(np.ptp(q['v'], axis=0), 2).tolist(), 'low', np.round(q['v'].min(0), 2).tolist(), q['mats'], 'uv', np.round([q['uv'].min(), q['uv'].max()], 2).tolist())
