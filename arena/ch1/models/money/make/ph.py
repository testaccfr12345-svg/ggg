# Set Props (1024): free models from Poly Haven (CC0), made light and put on one shared picture. python ph.py pic|write
#   storage box, candle holder with seven arms, fire extinguisher, wet floor sign. (Office desk, desk lamp, hanging lantern: set house)
from mk import *
from PIL import Image, ImageDraw, ImageFilter
# asset: (picture, x, y, size in the sheet, colour factor, how much colour stays)
CELL = {'plastic_container': ('plastic_container', 0, 0, 512, (.80, .78, .78), .75), 'brass_candleholders': ('brass_candleholders_03', 512, 0, 512, (.66, .54, .34), 1.0),
        'korean_fire_extinguisher_01': ('korean_fire_extinguisher_01_body', 0, 512, 512, (.74, .66, .66), .85), 'WetFloorSign_01': ('WetFloorSign_01', 512, 512, 256, (.80, .76, .62), .85)}
S01 = lambda a: np.where(a <= .04045, a / 12.92, ((a + .055) / 1.055) ** 2.4)
SRG = lambda a: np.where(a <= .0031308, a * 12.92, 1.055 * np.clip(a, 0, None) ** (1 / 2.4) - .055)


def clean(n, im):
    """no names, no foreign writing: painted over with the colour beside it"""
    k = im.width / 1024; d = ImageDraw.Draw(im); box = lambda *b: tuple(int(v * k) for v in b)
    if n == 'korean_fire_extinguisher_01': d.rectangle(box(0, 0, 336, 140), fill=im.getpixel(box(300, 180))); d.rectangle(box(190, 596, 440, 700), fill=(176, 176, 168)); [d.rectangle(box(206, 614 + i * 20, 206 + (200, 160, 214, 120)[i], 620 + i * 20), fill=(60, 66, 84)) for i in range(4)]; d.rectangle(box(640, 0, 1023, 70), fill=im.getpixel(box(700, 90)))
    if n == 'plastic_container':
        a = np.asarray(im).copy(); f = np.asarray(im.filter(ImageFilter.GaussianBlur(22 * k))); y, x = np.mgrid[0:im.height, 0:im.width] / k; m = (x > 440) & (x < 535) & (y > 835) & (y < 945); a[m] = f[m] * 0 + np.array((38, 38, 40), np.uint8); im = Image.fromarray(a)
    return im


def pic():
    """the shared sheet: colour with its corners darkened (phones have no ambient light shadows), normal, roughness"""
    C = np.full((1024, 1024, 3), .2, np.float32); N = np.zeros((1024, 1024, 3), np.float32) + np.array([.5, .5, 1]); R = np.full((1024, 1024), .6, np.float32)
    for n, (stem, x, y, s, mul, sat) in CELL.items():
        q = s - 6; f = lambda k: Image.open(f'{SRC}/{n}/textures/{stem}_{k}_1k.jpg').convert('RGB'); a = np.asarray(f('arm').resize((q, q), Image.LANCZOS)).astype(np.float32) / 255; c = S01(np.asarray(clean(n, f('diff')).resize((q, q), Image.LANCZOS)).astype(np.float32) / 255)
        g = (c * np.array([.2126, .7152, .0722])).sum(-1, keepdims=True); c = (g + (c - g) * sat) * np.array(mul) * (.5 + .5 * a[..., :1]); pad = lambda t: np.pad(t, ((3, 3), (3, 3)) + ((0, 0),) * (t.ndim - 2), mode='edge')
        C[y:y + s, x:x + s] = pad(SRG(c)); N[y:y + s, x:x + s] = pad(np.asarray(f('nor_gl').resize((q, q), Image.LANCZOS)).astype(np.float32) / 255); R[y:y + s, x:x + s] = pad(np.clip(a[..., 1] * .92, .12, 1))
    save_pic('Props', 'C', C); save_pic('Props', 'N', N); save_pic('Props', 'R', np.asarray(Image.fromarray((R * 255).astype(np.uint8)).resize((512, 512), Image.LANCZOS)).astype(np.float32)[..., None].repeat(3, 2) / 255); print('sheet Props')


def load(n, names=None, drop=(), scale=G):
    """objects of a file, in studs, one mesh. Gives (object, middles of the pieces with a material of `drop`)"""
    a = set(bpy.data.objects); bpy.ops.import_scene.gltf(filepath=f'{SRC}/{n}/{n}.gltf'); new = [o for o in set(bpy.data.objects) - a]; sel = [o for o in new if o.type == 'MESH' and (not names or any(o.name.startswith(k) for k in names))]
    bpy.context.view_layer.update()
    for o in sel: M = o.matrix_world.copy(); o.parent = None; o.data = o.data.copy(); o.data.transform(M); o.matrix_world = Matrix.Identity(4)
    [bpy.data.objects.remove(o) for o in new if o not in sel]; sel.sort(key=lambda o: o.name); o = join(sel, n); me = o.data; me.transform(Matrix.Scale(scale, 4)); gone = {}
    bm = bmesh.new(); bm.from_mesh(me); bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=.0008); ids = {i: m.name for i, m in enumerate(me.materials) if any(d in m.name for d in drop)}; bm.faces.ensure_lookup_table(); left = {f for f in bm.faces if f.material_index in ids}
    while left:
        st = [left.pop()]; isl = [st[0]]
        while st:
            for e in st.pop().edges:
                for f in e.link_faces:
                    if f in left: left.discard(f); st.append(f); isl.append(f)
        c = sum((f.calc_center_median() for f in isl), Vector()) / len(isl); v = {w for f in isl for w in f.verts}; gone.setdefault(ids[isl[0].material_index], []).append((c.x, c.z, -c.y, min(w.co.z for w in v), max(w.co.z for w in v)))
    bmesh.ops.delete(bm, geom=[f for f in bm.faces if f.material_index in ids], context='FACES'); bm.to_mesh(me); bm.free()
    if me.has_custom_normals: activate(o); bpy.ops.mesh.customdata_custom_splitnormals_clear()
    x, y, s = CELL[n][1:4]; u = me.uv_layers[0].data; b = np.empty(len(u) * 2, np.float32); u.foreach_get('uv', b); b = b.reshape(-1, 2); b = np.where((b < -.001) | (b > 1.001), b % 1, b).clip(0, 1); b[:, 0] = (x + 3 + b[:, 0] * (s - 6)) / 1024; b[:, 1] = 1 - (y + 3 + (1 - b[:, 1]) * (s - 6)) / 1024; u.foreach_set('uv', b.ravel()); me.uv_layers[0].name = 'UVMap'
    while len(me.uv_layers) > 1: me.uv_layers.remove(me.uv_layers[-1])
    return o, gone


def light(o, target, sharp=42):
    """fewer triangles: first flat faces together, then the least important edges"""
    n = tris(o)
    if n > target: d = o.modifiers.new('p', 'DECIMATE'); d.decimate_type = 'DISSOLVE'; d.angle_limit = math.radians(3); d.delimit = {'UV'}; o.modifiers.new('t', 'TRIANGULATE'); apply(o); n = tris(o)
    if n > target: d = o.modifiers.new('c', 'DECIMATE'); d.ratio = target / n; d.use_collapse_triangulate = True; apply(o)
    return soft(o, sharp)


def foot(o, *more, x=True):
    """middle of the foot to 0, the others move along"""
    lo, hi = bounds(o); t = Matrix.Translation(P(-(lo[0] + hi[0]) / 2 if x else 0, -lo[1], -(lo[2] + hi[2]) / 2 if x else 0)); [q.data.transform(t) for q in (o, *more)]; return t


def parts(o, test, name):
    """loose pieces for which test(low, high) is true become an own object"""
    bm = bmesh.new(); bm.from_mesh(o.data); left = set(bm.verts); pick = set()
    while left:
        st = [left.pop()]; isl = [st[0]]
        while st:
            for e in st.pop().link_edges:
                for w in e.verts:
                    if w in left: left.discard(w); st.append(w); isl.append(w)
        lo = min(w.co.z for w in isl); hi = max(w.co.z for w in isl)
        if test(lo, hi): pick |= set(isl)
    c = bm.copy(); idx = {w.index for w in pick}; c.verts.ensure_lookup_table(); bmesh.ops.delete(c, geom=[w for w in c.verts if w.index not in idx], context='VERTS'); bmesh.ops.delete(bm, geom=list(pick), context='VERTS'); me = o.data.copy(); c.to_mesh(me); bm.to_mesh(o.data); c.free(); bm.free()
    q = bpy.data.objects.new(name, me); bpy.context.scene.collection.objects.link(q); return q


def shape(name, fn, smooth=True):
    s = Shape(); LIB['_n'] = {}; fn(s); me = bpy.data.meshes.new(name); me.from_pydata([P(*p) for p in s.v], [], s.f); o = bpy.data.objects.new(name, me); bpy.context.scene.collection.objects.link(o); [setattr(p, 'use_smooth', smooth) for p in me.polygons]; return o


def main():
    S = {'set': 'Props'}; go = sys.argv[2:]; want = lambda n: not go or n in go
    if want('CashTote'):
        reset(); o, _ = load('plastic_container'); foot(o); l = parts(o, lambda a, b: a > 1.02, 'Lid'); light(o, 900); light(l, 700); import cash
        with bpy.data.libraries.load(f'{BL}/Cash.blend') as (a, b): b.objects = [f'B{i}' for i in range(6)]
        c = {q.name.split('.')[0]: q for q in b.objects}; [(bpy.context.scene.collection.objects.link(q), finish(q, 'Cash')) for q in c.values()]; r = random.Random(77); q = [(q, place(0, .28, 0) @ M) for q, M in cash.heap(c, r, 34, (2.45, .62, 1.55))]; j = copies(q, 'cj'); hide_cull(j, True); soft(j)
        write('CashTote', {'Box': (o, S), 'Lid': (l, S), 'Cash': (j, {'set': 'Cash'})}, colliders=[((0, .7, 0), (3.0, 1.4, 2.1))], hinges=[{'mesh': 'Lid', 'at': (0, 1.2, -.98), 'axis': [1, 0, 0], 'open': -100, 'note': 'or take it off'}], tags=['Prop'], attrs={'Kind': 'plastic'}, note='black storage box with red lid, full of bundles. Hide Cash for an empty one')
    if want('Candelabra'):
        reset(); o, g = load('brass_candleholders', ['brass_candleholder_03'], ['flame']); fl = [v for k in g.values() for v in k]; light(o, 2300, 50); lo, hi = bounds(o); t = foot(o); mv = P(-(lo[0] + hi[0]) / 2, -lo[1], -(lo[2] + hi[2]) / 2); tops = sorted({(round(x - (lo[0] + hi[0]) / 2, 2), round(a - lo[1], 2), round(z - (lo[2] + hi[2]) / 2, 2)) for x, y, z, a, b in fl})
        from church import flame, FL; half = lambda k: [(x, y, z, .75) for i, (x, y, z) in enumerate(tops) if i % 2 == k]; write('Candelabra', {'Holder': (o, S), 'FlameA': (flame(half(0)), FL), 'FlameB': (flame(half(1)), FL)}, lights=[{'at': (0, 2.9, 0), 'kind': 'candle', 'color': [255, 176, 104], 'bright': 1.1, 'range': 13, 'angle': 0, 'flicker': 'candle'}], tags=['Prop'], attrs={'Kind': 'candle'}, note=f'{len(tops)} candles, 2.8 high')
    if want('FireExtinguisher'):
        reset(); o, _ = load('korean_fire_extinguisher_01', None, ['_glass', '_paper']); hide_cull(o, True); light(o, 1300, 50); foot(o); write('FireExtinguisher', {'Bottle': (o, S)}, colliders=[((0, 1.1, 0), (.8, 2.2, 1.0))], tags=['Prop', 'breakable'], attrs={'Kind': 'extinguisher'}, note='on its red foot, 2.2 high; the writing is painted over')
    if want('WetFloorSign'):
        reset(); o, _ = load('WetFloorSign_01'); foot(o); soft(o, 40); write('WetFloorSign', {'Sign': (o, S)}, colliders=[((0, 1.0, 0), (1.0, 2.1, 1.1))], tags=['Prop'], attrs={'Kind': 'plastic', 'Slam': 'trip'}, shadow=False)


if __name__ == '__main__': pic() if sys.argv[1] == 'pic' else main()
