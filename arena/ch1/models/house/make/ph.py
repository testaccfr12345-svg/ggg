"""ph.py: finished CC0 models of Poly Haven made fit for a phone: hidden faces out, fewer triangles, brands painted out,
and only what one can see is packed tightly on one shared picture (every island is taken over from the original picture)"""
from kit import *
from PIL import Image
L_ = lambda a: np.where(a <= .04045, a / 12.92, ((a + .055) / 1.055) ** 2.4); S_ = lambda a: np.where(a <= .0031308, a * 12.92, 1.055 * np.clip(a, 1e-9, None) ** (1 / 2.4) - .055)
class Sheet(Atlas):
    """skins: {asset or asset:material ending: options}. options: stem (picture name), mul (r,g,b), sat, ao, rmul, radd, fix(pictures), px (more or fewer pixels)
    q = S.load(...) gives pieces, S.later(model), S.finish() makes the pictures and writes the models"""
    def __init__(s, name, skins, size=1024, rsize=512): super().__init__(name, size, rsize); s.skins = skins; s.got = []; s.models = []; s.margin = 3
    def later(s, M): s.models.append(M)
    def picture(s, key):
        o = s.skins[key]; asset = key.split(':')[0]; t = f"{SRC}/{asset}/textures/{o.get('stem', asset)}_"; op = lambda k, m='RGB': np.asarray(Image.open(t + k + '_1k.jpg').convert(m)).astype(np.float32) / 255
        c = op('diff').copy(); n = op('nor_gl').copy(); a = op('arm').copy() if os.path.exists(t + 'arm_1k.jpg') else np.dstack([np.ones(c.shape[:2], np.float32), op('rough', 'L') if os.path.exists(t + 'rough_1k.jpg') else np.full(c.shape[:2], .6, np.float32), np.zeros(c.shape[:2], np.float32)])
        if o.get('fix'): c, n, a = o['fix'](c, n, a)
        l = L_(c); g = (l * np.array([.2126, .7152, .0722])).sum(-1, keepdims=True); q = o.get('ao', .5); l = (g + (l - g) * o.get('sat', 1)) * np.array(o.get('mul', (1, 1, 1))) * (1 - q + q * a[..., :1])
        if o.get('metal'): l = l * (1 - .25 * a[..., 2:3])
        r = np.clip(a[..., 1:2] * o.get('rmul', 1) + o.get('radd', 0), .08, .97); m = [np.concatenate([l, n, r], -1).astype(np.float32)]
        while m[-1].shape[0] > 64: b = m[-1]; m.append((b[::2, ::2] + b[1::2, ::2] + b[::2, 1::2] + b[1::2, 1::2]) / 4)      # smaller and smaller copies, so that nothing flickers
        return m
    def load(s, asset, target, scale=1, parts=None, mats=None, drop=(), sharp=38, floating=False, zero='foot', planar=2.0, weld=.0006, yaw=0, cull=True, split=None, px=1):
        """target = triangles for all, or {part: triangles}. scale = number or (x, y, z). parts = {our name: [object endings]}, else everything is 'Body'. mats = {material ending: None} = throw away.
        split = {material ending: part without picture} (glass, bulbs). gives {part: piece}"""
        old = set(bpy.data.objects); bpy.ops.import_scene.gltf(filepath=f'{SRC}/{asset}/{asset}.gltf'); new = [o for o in bpy.data.objects if o not in old]; me_ = [o for o in new if o.type == 'MESH' and not any(o.name.split('.')[0].endswith(d) for d in drop)]; sc = np.array(scale if hasattr(scale, '__len__') else (scale,) * 3, float) * G; sc = Vector((sc[0], sc[2], sc[1])); groups = {}; Rz = Matrix.Rotation(math.radians(yaw), 4, 'Z'); split = split or {}
        def name_of(o):
            n = o.name.split('.')[0]; n = n[len(asset):] if n.startswith(asset) else n
            for p, ends in (parts or {}).items():
                if any(n.endswith(e) for e in ends): return p
            return 'Body'
        for o in me_: groups.setdefault(name_of(o), []).append(o)
        for p, obs in list(groups.items()):
            for o in obs:
                if o.data.shape_keys: o.shape_key_clear()
                o.data.transform(Rz @ o.matrix_world); o.matrix_world = Matrix.Identity(4); o.parent = None
        for e, p in split.items():
            for o in [o for k, obs in list(groups.items()) for o in obs if k not in split.values()]:
                ix = [i for i, m in enumerate(o.data.materials) if m.name.split('.')[0].endswith(e)]
                if not ix: continue
                q = o.copy(); q.data = o.data.copy(); bpy.context.scene.collection.objects.link(q); new.append(q); groups.setdefault(p, []).append(q)
                for ob, keep in ((o, False), (q, True)): bm = bmesh.new(); bm.from_mesh(ob.data); bmesh.ops.delete(bm, geom=[f for f in bm.faces if (f.material_index in ix) != keep], context='FACES'); bm.to_mesh(ob.data); bm.free()
        out = {}; keys = [k for k in s.skins if k.split(':')[0] == asset]
        for p, obs in groups.items():
            activate(*obs)
            if len(obs) > 1: bpy.ops.object.join()
            o = bpy.context.view_layer.objects.active; me = o.data; bm = bmesh.new(); bm.from_mesh(me); key = []
            for m in me.materials: n = m.name.split('.')[0]; key.append(None if any(n.endswith(e) and v is None for e, v in (mats or {}).items()) else next((i for i, k in enumerate(keys) if ':' in k and n.endswith(k.split(':')[1])), 0))
            bad = [f for f in bm.faces if key[f.material_index] is None]; bad and bmesh.ops.delete(bm, geom=bad, context='FACES'); lay = bm.loops.layers.uv.active
            for f in bm.faces: # every material gets its own field of the plane
                k = key[f.material_index]
                for l in f.loops: u, v = l[lay].uv; l[lay].uv = (min(max(u, 0), 1) + 2 * k, min(max(v, 0), 1))
            for v in bm.verts: v.co = Vector((v.co.x * sc.x, v.co.y * sc.y, v.co.z * sc.z))
            bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=weld * G); bm.to_mesh(me); bm.free()
            if me.has_custom_normals: activate(o); bpy.ops.mesh.customdata_custom_splitnormals_clear()
            for u in list(me.uv_layers)[1:]: me.uv_layers.remove(u)
            me.uv_layers[0].name = 'UVMap'; me.materials.clear(); out[p] = o
        def look():
            s.obs, s.grp, s.float, s.moving, s.open, s.mirror = {}, {}, set(), set(), set(), set()
            for p, o in out.items():
                s.obs[p] = o; s.grp[p] = asset
                if p != 'Body': s.moving.add(p)
                if floating or zero != 'foot': s.float.add(p)
                if not cull: s.open.add(p)
            s._cull()
        for o in out.values(): o.modifiers.new('t', 'TRIANGULATE'); apply(o)
        tot0 = sum(tris(o) for o in out.values()); look(); tot = sum(tris(o) for o in out.values())
        for p, o in out.items():
            t = target.get(p, 9e9) if isinstance(target, dict) else target * tris(o) / tot; n = tris(o)
            if n > t:
                if planar: d = o.modifiers.new('p', 'DECIMATE'); d.decimate_type = 'DISSOLVE'; d.angle_limit = math.radians(planar); d.delimit = {'UV'}
                o.modifiers.new('t', 'TRIANGULATE'); apply(o); n = tris(o)
                if n > t: d = o.modifiers.new('c', 'DECIMATE'); d.ratio = t / n; d.use_collapse_triangulate = True; apply(o)
            for q in o.data.polygons: q.use_smooth = True
            o.data.set_sharp_from_angle(angle=math.radians(sharp)); o.modifiers.new('wn', 'WEIGHTED_NORMAL').keep_sharp = True; apply(o)
        c = np.array([v.co for o in out.values() for v in o.data.vertices]); lo, hi = c.min(0), c.max(0); m = Vector(((lo[0] + hi[0]) / 2, (lo[1] + hi[1]) / 2, lo[2] if zero == 'foot' else hi[2] if zero == 'top' else (lo[2] + hi[2]) / 2))
        if zero == 'wall': m = Vector(((lo[0] + hi[0]) / 2, hi[1], (lo[2] + hi[2]) / 2))
        for o in out.values():
            for v in o.data.vertices: v.co -= m
        look(); r = {}
        for p, o in out.items():
            r[p] = s._arrays(o)
            if p in split.values(): r[p]['set'] = None
            else: s.got.append((r[p], keys, s.worth[p], px))
        print('  %-28s %6d -> %5d tris' % (asset, tot0, sum(len(q['p']) for q in r.values())), {k: [round(float(v), 2) for v in (*q['p'].reshape(-1, 3).min(0), *q['p'].reshape(-1, 3).max(0))] for k, q in r.items()}, flush=True)
        for o in new:
            try: bpy.data.objects.remove(o)
            except ReferenceError: pass
        return r
    def finish(s):
        isl = []; S = s.size; M = s.margin
        for g, (u, keys, worth, px) in enumerate(s.got):
            U = u['u'].reshape(-1, 3, 2); m = len(U); par = list(range(m)); key = {}; A3 = area(u['p'])
            def root(i):
                while par[i] != i: par[i] = par[par[i]]; i = par[i]
                return i
            for i, t in enumerate(np.round(U * 20000).astype(np.int64).tolist()):
                for q in t:
                    j = key.setdefault(tuple(q), i)
                    if j != i: a, b = root(i), root(j); par[a] = b
            lab = np.array([root(i) for i in range(m)]); A2 = area(np.concatenate([U, np.zeros((m, 3, 1))], 2)); mean_ = math.sqrt(A3.sum() / max(A2.sum(), 1e-9))     # studs per unit of the old picture
            for r in np.unique(lab): ix = np.nonzero(lab == r)[0]; q = U[ix].reshape(-1, 2); lo, hi = q.min(0), q.max(0); w = float((worth[ix] * (A3[ix] + 1e-6)).sum() / (A3[ix] + 1e-6).sum()); isl.append((g, ix, lo, np.maximum(hi - lo, 1e-4), w * px * mean_, keys[int(lo[0] // 2)]))
        Z = np.array([i[3] * i[4] for i in isl]); order = np.argsort(-Z.max(1) - .3 * Z.min(1)); guess = math.sqrt(S * S * .8 / Z.prod(1).sum()); lo, hi = guess * .3, guess * 1.35; best = None
        for it in range(13):
            k = (lo + hi) / 2 if it else guess * .92; r = fit(np.ceil(Z * k) + 2 * M, order, S)
            if r is None: hi = min(hi, k)
            else: lo = max(lo, k); best = (k, r)
        k, r = best; out = np.zeros((S, S, 7), np.float32); full = np.zeros((S, S), bool); pics = {}; new = [np.zeros_like(u['u']) for u, *_ in s.got]; old = [u['u'].copy() for u, *_ in s.got]
        for (g, ix, a, sz, w, key), (x, y, turn) in zip(isl, r):
            if key not in pics: pics[key] = s.picture(key)
            q = (old[g][ix] - a) * w * k; h = sz * w * k
            if turn: q = np.stack([h[1] - q[..., 1], q[..., 0]], -1)
            new[g][ix] = (q + M + np.array([x, y])) / S; W, H = (h[1], h[0]) if turn else (h[0], h[1]); x0, y0, x1, y1 = int(x), int(y), int(min(S, math.ceil(x + W + 2 * M))), int(min(S, math.ceil(y + H + 2 * M))); X, Y = np.meshgrid(np.arange(x0, x1) + .5 - x - M, np.arange(y0, y1) + .5 - y - M)
            ou, ov = ((Y, h[1] - X) if turn else (X, Y)); ou = ou / (w * k) + a[0] - 2 * (a[0] // 2); ov = ov / (w * k) + a[1]; mips = pics[key]; f = mips[0].shape[0] / (w * k); lv = min(len(mips) - 1, max(0, int(round(math.log2(max(f, 1)) - .15)))); im = mips[lv]; T = im.shape[0]; fx, fy = np.clip(ou * T - .5, 0, T - 1.001), np.clip((1 - ov) * T - .5, 0, T - 1.001); i, j = fx.astype(int), fy.astype(int); fx, fy = (fx - i)[..., None], (fy - j)[..., None]
            c = (im[j, i] * (1 - fx) + im[j, i + 1] * fx) * (1 - fy) + (im[j + 1, i] * (1 - fx) + im[j + 1, i + 1] * fx) * fy
            if turn: nx, ny = c[..., 3] - .5, c[..., 4] - .5; c = c.copy(); c[..., 3], c[..., 4] = .5 - ny, .5 + nx
            out[S - 1 - np.arange(y0, y1)[:, None], np.arange(x0, x1)[None]] = c; full[S - 1 - np.arange(y0, y1)[:, None], np.arange(x0, x1)[None]] = True
        for (u, *_), q in zip(s.got, new): u['u'] = q
        al = full.astype(np.float32)[..., None]; f = lambda a: Image.fromarray((np.clip(a, 0, 1) * 255 + .5).astype(np.uint8)); C, N, R = (bleed(np.concatenate([b, al], -1), 8) for b in (S_(out[..., :3]), out[..., 3:6], np.repeat(out[..., 6:], 3, -1))); f(C).save(f'{TEX}/{s.name}_C.jpg', quality=93, subsampling=0); f(N).save(f'{TEX}/{s.name}_N.jpg', quality=93, subsampling=0); f(R[..., 0]).resize((s.rsize,) * 2, Image.LANCZOS).save(f'{TEX}/{s.name}_R.png', optimize=True)
        print('  %s: %d islands, %.0f%% used, %d px per stud where one looks' % (s.name, len(isl), 100 * full.mean(), k), flush=True); s.px = {}
        for M_ in s.models: M_.write()
        s.models = []
def tris(o): o.data.calc_loop_triangles(); return len(o.data.loop_triangles)
def blank(*boxes):
    """paints over writing: every box (x0, y0, x1, y1 in shares of the picture) gets the colour round it"""
    def f(c, n, a):
        H, W = c.shape[:2]
        for x0, y0, x1, y1 in boxes:
            x0, x1, y0, y1 = int(x0 * W), int(x1 * W), int(y0 * H), int(y1 * H); q = 3
            for b, g in ((c, .012), (n, 0), (a, .01)): e = np.concatenate([b[max(y0 - q, 0):y0, x0:x1].reshape(-1, 3), b[y1:y1 + q, x0:x1].reshape(-1, 3)]); m = np.median(e, 0); r = np.random.RandomState(1); b[y0:y1, x0:x1] = m + r.normal(0, 1, (y1 - y0, x1 - x0, 1)) * g
        return c, n, a
    return f
