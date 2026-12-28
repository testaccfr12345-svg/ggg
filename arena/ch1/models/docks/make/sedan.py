# THE DARK SALOON OF THE CHASE, made out of our own Sedan (hit/m1 alley2 things/parts/Sedan.blend): fewer triangles, all four doors as own parts, dark paint.
# Pictures: N and R are the old registered ones (M1T_Sedan_N, M1T_Sedan_R), only the colour picture DK_Saloon_C is new: the blue became a green black, road film below, one front door from another car (dull grey)
import os, sys, math
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import base
from base import np, TEX
from surf import *
import fam
BL = [m for m in sys.argv[1:] if m != 'paint'] or len(sys.argv) < 2
if BL: from kit import *
OLD = os.environ.get('OLD_CAR', '/tmp/claude-0/s/397983799441/scratchpad/hit/m1/build/maps/alley2/things/parts/Sedan.blend'); PIC = os.environ.get('OLD_PICTURES', '/tmp/claude-0/s/397983799441/scratchpad/maps_tools/up/assets/upload')
AX, WR, WX = (-4.45, 4.35), 1.05, 2.42; DZ = (-2.52, .50, 3.36)
GOAL = {'Body': 1010, 'DoorF': 330, 'DoorR': 300, 'Inside': 150, 'Head': 60, 'Tail': 52, 'Wheel': 300, 'WinF': 32, 'WinR': 64, 'WinQ': 64, 'GlassF': 56, 'GlassB': 40}


def slim(o, goal, angle=4.):
    """flat faces melt together first (borders of the picture and hard edges stay), then the shortest edges go"""
    activate(o); o.data.set_sharp_from_angle(angle=math.radians(38)); n0 = tris(o); m = o.modifiers.new('p', 'DECIMATE'); m.decimate_type = 'DISSOLVE'; m.angle_limit = math.radians(angle); m.delimit = {'MATERIAL', 'UV', 'SHARP'}; apply(o); m = o.modifiers.new('t', 'TRIANGULATE'); apply(o); n1 = tris(o)
    if n1 > goal: m = o.modifiers.new('c', 'DECIMATE'); m.ratio = goal / n1; m.use_collapse_triangulate = True; apply(o)
    if o.data.has_custom_normals: activate(o); bpy.ops.mesh.customdata_custom_splitnormals_clear()
    o.data.polygons.foreach_set('use_smooth', [True] * len(o.data.polygons)); o.data.set_sharp_from_angle(angle=math.radians(40)); o.modifiers.new('wn', 'WEIGHTED_NORMAL').keep_sharp = True; apply(o); print(o.name, n0, n1, tris(o)); return o


def shape():
    reset()
    with bpy.data.libraries.load(OLD) as (a, b): b.objects = [n for n in a.objects if n in GOAL]
    O = {o.name: o for o in b.objects}
    for n, o in O.items():
        bpy.context.scene.collection.objects.link(o)
        if n == 'WinQ': bm = bmesh.new(); bm.from_mesh(o.data); bmesh.ops.delete(bm, geom=[f for f in bm.faces if abs(f.normal.x) < .55], context='FACES'); bm.to_mesh(o.data); bm.free()   # splinters of the back window
        names = [m.name.split('.')[0] if m else 'glass' for m in o.data.materials] or ['glass']; slim(o, GOAL[n]); me = o.data; k = np.empty(len(me.polygons), np.int32); me.polygons.foreach_get('material_index', k); me.attributes.new('surf', 'INT', 'FACE').data.foreach_set('value', np.array([matno(names[min(i, len(names) - 1)]) for i in k], np.int32)); me.attributes.new('chart', 'INT', 'FACE').data.foreach_set('value', np.ones(len(me.polygons), np.int32))
        if not me.uv_layers: me.uv_layers.new(name='UVMap')
        u = np.empty(len(me.loops) * 2, np.float32); me.uv_layers[0].data.foreach_get('uv', u); me.uv_layers.new(name='L').data.foreach_set('uv', u); me.uv_layers.active_index = 0
    print({n: tris(o) for n, o in O.items()}, MATS); two = ('Body', 'Inside', 'WinQ', 'GlassF', 'GlassB'); print('whole car', sum(tris(o) * (4 if n == 'Wheel' else 2) for n, o in O.items()))
    if 'draft' in sys.argv: return draft('saloon', [O[n] for n in O if n != 'Wheel'] + wheels(O) + [flipped(O[n], n + 'L') for n in O if n != 'Wheel'])
    save('saloon')


def wheels(O): return [moved(O['Wheel'], f"Wheel{'FR'[i]}{'R' if s > 0 else 'L'}", s * WX, WR, z, ID3 if s > 0 else RY(180)) for i, z in enumerate(AX) for s in (1, -1)]


def bake(): O = load('saloon'); obs = [O[n] for n in ('Body', 'DoorF', 'DoorR', 'Inside', 'Head', 'Tail', 'Wheel')]; buffers('saloon', [obs[:6]] + [[obs[6]]], rays=8)


def paint():
    T = Set('saloon'); im = np.asarray(Image.open(f'{PIC}/M1T_Sedan_C.png').convert('RGB'), np.float32); assert im.shape[:2] == T.ok.shape, im.shape; old = lin(im); C = old[T.ok].copy(); c = T.on('carblue'); i = c.i; q = C[i]; g = q @ LUM; mid = float(np.median(g)); hue = q / np.maximum(q.sum(1, keepdims=True), 1e-5); ref = np.median(hue, 0); far = step(np.abs(hue - ref).sum(1), .10, .22)   # far: rust, scratches, dirt keep their old colour
    k = np.clip(g / mid, .25, 3.); new = lin((26, 33, 31)) * (k ** .9)[:, None]; P = c.P; new += (lin((104, 100, 92)) - new) * (np.clip(step(-P[:, 1], -2.5, -.9) * (.15 + 1.0 * c.fbm(1.6, 5, 5, .6)), 0, .85) * .7)[:, None]; new += (lin((82, 86, 86)) - new) * (step(c.N[:, 1], .4, .95) * .16)[:, None]
    d = np.isin(T.obj[i], [T.objs.index('DoorR')]); new[d] += (lin((74, 76, 77)) * k[d][:, None] - new[d]) * .85; C[i] = new * (1 - far[:, None]) + q * .8 * far[:, None]; out = lin(im) * .55; out[T.ok] = C
    # pixels outside of the charts take the colour of the next one inside
    ind = nd.distance_transform_edt(~T.ok, return_distances=False, return_indices=True); out = out[ind[0], ind[1]]; base.save_png(Image.fromarray((np.clip(srgb(out), 0, 1) * 255 + .5).astype(np.uint8)), f'{TEX}/DK_Saloon_C.png'); base.put_textures('DK_Saloon', {'C': 'tex/DK_Saloon_C.png', 'N': 'asset:M1T_Sedan_N', 'R': 'asset:M1T_Sedan_R'}); print('painted DK_Saloon_C', mid, ref)


def write_():
    O = load('saloon'); A, G = {'set': 'DK_Saloon'}, {'color': [14, 17, 20], 'material': 'Glass', 'transparency': .45, 'rough': .06}; both = lambda *n: join([O[k] for k in n] + [flipped(O[k], k + 'Lx') for k in n], n[0] + 'All'); m = {'Body': (both('Body', 'Inside'), A)}
    for n in ('DoorF', 'DoorR', 'Head', 'Tail'): m[n + 'R'] = (O[n], A); m[n + 'L'] = (flipped(O[n], n + 'L_'), A)
    for w in wheels(O): m[w.name] = (w, A)
    for n in ('WinF', 'WinR'): g = 'Glass' + n[-1]; m[g + 'R'] = (O[n], G); m[g + 'L'] = (flipped(O[n], n + 'L_'), G)
    m['GlassF'] = (both('GlassF'), G); m['GlassB'] = (both('GlassB', 'WinQ'), G)
    H = [{'mesh': f'{k}{r}{q}', 'at': [s * 2.75, 1.7, z], 'axis': [0, 1, 0], 'open': 64 * s, **({'with': [f'Glass{r}{q}']} if k == 'Door' else {})} for r, z in (('F', DZ[0] + .05), ('R', DZ[1] + .08)) for s, q in ((1, 'R'), (-1, 'L')) for k in ('Door', 'Glass')] + [{'mesh': f"Wheel{'FR'[i]}{q}", 'at': [s * WX, WR, z], 'axis': [1, 0, 0], 'spin': True} for i, z in enumerate(AX) for s, q in ((1, 'R'), (-1, 'L'))]
    C = [BOX(0, 1.75, -4.9, 5.8, 1.9, 4.9), BOX(0, 1.8, .4, 5.8, 1.7, 5.9), BOX(0, 1.75, 5.4, 5.8, 1.9, 4.2), BOX(0, 4.2, .9, 4.2, .2, 3.8)]
    L = [{'name': n, 'at': [s * 1.75, 1.9, -7.6], 'dir': [0, -.07, -1], 'kind': 'spot', 'angle': 70, 'range': 60, 'color': [255, 236, 204], 'mesh': n} for n, s in (('HeadL', -1), ('HeadR', 1))] + [{'name': n, 'at': [s * 2.15, 2.05, 7.6], 'dir': [0, 0, 1], 'kind': 'point', 'range': 9, 'color': [255, 40, 26], 'mesh': n} for n, s in (('TailL', -1), ('TailR', 1))]
    write('ChaseSaloon', m, 'dark saloon of the chase, made out of our Sedan. Base pose = everything shut. Doors and glass with the same letters move together. No plates: somebody took them off', C, H, L, tags=['vehicle'], kind='metal', pivot='middle on the ground, front = -z', attrs={'WheelRadius': WR, 'Seats': {'Driver': [-1.22, 1.8, -.3], 'Passenger': [1.22, 1.8, -.3], 'BackL': [-1.2, 1.8, 2.5], 'BackR': [1.2, 1.8, 2.5]}}, poses={'shut': {}, 'doors open': {k: 1 for k in ('DoorFL', 'GlassFL', 'DoorRR', 'GlassRR')}})


if __name__ == '__main__': fam.run(shape if BL else None, bake if BL else None, paint, write_ if BL else None)
