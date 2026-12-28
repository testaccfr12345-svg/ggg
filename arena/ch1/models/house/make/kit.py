"""kit.py: tools for the set "house". Everything is in Roblox studs: x right, y up, z towards the one who looks at it.
Blender gets (x, -z, y). Three steps:  Shape (boards, bars, turned things, cloth ...)  ->  Atlas (one picture set for many shapes)  ->  Model (FBX + entry in models.json)
Every board carries its own picture coordinates in studs (layer G): grain runs along the board, no two boards look the same,
and the same coordinates become the picture layout, so nothing is stretched. Parts with the same `share` name lie on the same pixels."""
import bpy, bmesh, math, os, sys, json, hashlib, logging
import numpy as np
from mathutils import Vector, Matrix
from paths import OUT, TEX, SRC, WORK
logging.disable(logging.CRITICAL)
G = 10 / 3                                  # studs in one metre
KITV = 11                                    # new number = all pictures are baked again
P = lambda x, y, z: Vector((x, -z, y))
lin1 = lambda v: (v / 255) / 12.92 if v / 255 <= .04045 else ((v / 255 + .055) / 1.055) ** 2.4
lin = lambda c: tuple(lin1(v) for v in c)
RX = lambda a: Matrix.Rotation(math.radians(a), 3, 'X')
RY = lambda a: Matrix.Rotation(math.radians(a), 3, 'Y')
RZ = lambda a: Matrix.Rotation(math.radians(a), 3, 'Z')
I3 = Matrix.Identity(3)
def reset():
    bpy.ops.wm.read_factory_settings(use_empty=True); s = bpy.context.scene
    s.render.engine = 'CYCLES'; s.render.threads_mode = 'FIXED'; s.render.threads = 3; s.cycles.device = 'CPU'; MATS.clear()
def rand(k, n=0): return ((math.sin(k * 127.1 + n * 311.7) * 43758.5453) % 1)

# ------------------------------------------------------------------------------------------------ shapes
class Shape:
    def __init__(s): s.v = []; s.f = []; s.m = []; s.sm = []; s.g = []; s.off = []; s.w = []; s.t = []; s.mats = []; s.k = 0; s.keys = {}
    def _part(s, share):
        if share is not None and share in s.keys: return s.keys[share]
        k = s.k; s.k += 1
        if share is not None: s.keys[share] = k
        return k
    def add(s, v, f, g, mat, smooth=True, share=None, px=1, tint=None, k=None):
        """v points, f faces, g for every face its picture points in studs"""
        if mat not in s.mats: s.mats.append(mat)
        if k is None: k = s._part(share)
        n = len(s.v); s.v += [tuple(p) for p in v]; o = (223.0 * (k % 24) + .713 * k, 223.0 * (k // 24) + 1.317 * k); i = s.mats.index(mat)
        for q, c in zip(f, g): s.f.append(tuple(n + j for j in q)); s.g.append([(a, b) for a, b in c]); s.m.append(i); s.sm.append(smooth); s.off.append(o); s.w.append(px); s.t.append((*(tint or (1, 1, 1)), rand(k)))
        return s
    @staticmethod
    def boxmap(v, f, grain, twin='', sides=None):
        """picture points for something made of flat sides: every side lies flat, u runs along the grain"""
        v = np.asarray(v, float); ext = v.max(0) - v.min(0); area = np.array([ext[1] * ext[2], ext[0] * ext[2], ext[0] * ext[1]]); w = 1 + .02 * area / max(area.max(), 1e-9); step = ext.max() + 1.0; out = []
        if grain is None: grain = int(np.argmax(ext))
        elif isinstance(grain, str): grain = 'xyz'.index(grain)
        for q in f:
            p = v[list(q)]; n = np.zeros(3)
            for a in range(len(p)): n += np.cross(p[a], p[(a + 1) % len(p)])
            ax = int(np.argmax(np.abs(n) * w)); pos = n[ax] >= 0; rest = [a for a in range(3) if a != ax]
            u, t = (grain, [a for a in rest if a != grain][0]) if grain != ax else rest
            side = ax * 2 + (0 if pos or 'xyz'[ax] in twin else 1); sides is not None and sides.append(ax * 2 + (0 if pos else 1)); out.append([(float(c[u]), float(c[t]) + side * step) for c in p])
        return out
    def _bm(s, bm, mat, at, rot, grain, twin, smooth=True, share=None, px=1, tint=None, dim='', dimpx=.4):
        bm.verts.index_update(); v = [v.co.copy() for v in bm.verts]; f = [[v.index for v in f.verts] for f in bm.faces]; bm.free(); R = rot or I3; a = Vector(at); sides = []; n = len(s.w)
        s.add([a + R @ p for p in v], f, s.boxmap(v, f, grain, twin, sides), mat, smooth, share, px, tint)
        if dim: # sides nobody looks at closely get fewer pixels
            for i, q in enumerate(sides):
                if 'XxYyZz'[q] in dim: s.w[n + i] = px * dimpx
        return s
    @staticmethod
    def _skip(bm, skip):
        if not skip: return
        bm.normal_update(); bmesh.ops.delete(bm, geom=list({f for f in bm.faces for ch in skip if f.normal['xyz'.index(ch.lower())] * (1 if ch.isupper() else -1) > .99}), context='FACES')
    def box(s, at, size, mat, bev=0, rot=None, seg=1, skip='', grain=None, twin='', edges='xyz', **k):
        """at = middle. skip: sides to leave out, of 'xXyYzZ' (small = minus side). twin='z': front and back lie on the same pixels. edges='x': only edges along x are broken"""
        bm = bmesh.new(); bmesh.ops.create_cube(bm, size=1)
        for v in bm.verts: v.co = Vector((v.co.x * size[0], v.co.y * size[1], v.co.z * size[2]))
        if bev: bmesh.ops.bevel(bm, geom=[e for e in bm.edges if 'xyz'[max(range(3), key=lambda i: abs((e.verts[0].co - e.verts[1].co)[i]))] in edges], offset=min(bev, min(size) * .45), segments=seg, affect='EDGES', profile=.5, clamp_overlap=True)
        s._skip(bm, skip); return s._bm(bm, mat, at, rot, grain, twin, **k)
    def prism(s, poly, z0, z1, mat, bev=0, at=(0, 0, 0), rot=None, plane='xy', skip='', grain=None, twin='', **k):
        """flat outline (list of 2 numbers) pushed out from z0 to z1. plane 'zy': outline is (z, y), pushed along x. 'xz': outline (x, z), pushed along y"""
        bm = bmesh.new(); a = [bm.verts.new((x, y, z0)) for x, y in poly]; f = bm.faces.new(a); r = bmesh.ops.extrude_face_region(bm, geom=[f])
        for q in r['geom']:
            if isinstance(q, bmesh.types.BMVert): q.co.z = z1
        if bev: bmesh.ops.bevel(bm, geom=[e for e in bm.edges if e.calc_face_angle(0) > .6], offset=bev, segments=1, affect='EDGES', clamp_overlap=True)
        M = {'xy': I3, 'zy': Matrix(((0, 0, 1), (0, 1, 0), (1, 0, 0))), 'xz': Matrix(((1, 0, 0), (0, 0, 1), (0, 1, 0)))}[plane]
        for v in bm.verts: v.co = M @ v.co
        bm.normal_update(); bmesh.ops.recalc_face_normals(bm, faces=bm.faces); s._skip(bm, skip); return s._bm(bm, mat, at, rot, grain, twin, **k)
    def cyl(s, at, r, h, mat, axis='y', n=12, r2=None, bev=0, caps='ab', rot=None, **k):
        """at = middle. caps 'a' = lower end, 'b' = upper end"""
        r2 = r if r2 is None else r2; p = []
        if 'a' in caps: p.append((0, -h / 2))
        if bev and 'a' in caps: p += [(r - bev, -h / 2), (r, -h / 2 + bev)]
        else: p.append((r, -h / 2))
        if bev and 'b' in caps: p += [(r2, h / 2 - bev), (r2 - bev, h / 2)]
        else: p.append((r2, h / 2))
        if 'b' in caps: p.append((0, h / 2))
        return s.lathe(at, p, mat, n, axis, rot, **k)
    def lathe(s, at, prof, mat, n=16, axis='y', rot=None, arc=None, turn=0, smooth=True, share=None, px=1, tint=None, sx=1, sz=1, flat=.35):
        """prof = [(radius, height)...] from the lower end over the outside to the upper end. arc = (from, to) degrees for a part of the round. sx, sz flatten it"""
        a0, a1 = arc or (0, 360); full = arc is None; m = n if full else n + 1; v = []; idx = []; f = []; g = []; A = [math.radians(a0 + turn + (a1 - a0) * i / n) for i in range(m)]
        for r, h in prof:
            if r < 1e-5: idx.append([len(v)] * m); v.append((0, h, 0))
            else: idx.append(list(range(len(v), len(v) + m))); v += [(r * math.cos(w) * sx, h, r * math.sin(w) * sz) for w in A]
        rm = max(r for r, _ in prof) or 1; L = 0; W = math.radians(a1 - a0); ring = 0; big = rm * 2 + abs(prof[-1][1] - prof[0][1]) + sum(math.hypot(b[0] - a[0], b[1] - a[1]) for a, b in zip(prof, prof[1:])) + 2
        for q, ((ra, ha), (rb, hb)) in enumerate(zip(prof, prof[1:])):
            d = math.hypot(rb - ra, hb - ha); disc = abs(hb - ha) < flat * abs(rb - ra); rr = (ra + rb) / 2
            if disc: ring += 1
            for i in range(n):
                j = (i + 1) % m; c = [idx[q][i], idx[q + 1][i], idx[q + 1][j], idx[q][j]]
                if disc: e = [(v[x][0] + big * 2 * ring, v[x][2] - big * 2) for x in c]
                else: ya, yb = W * rr * i / n, W * rr * (i + 1) / n; ra_ = W * (rm if d > 0 else rr); ya, yb = ra_ * i / n * min(1, rr / rm * 1.6 + .2), ra_ * (i + 1) / n * min(1, rr / rm * 1.6 + .2); e = [(L, ya), (L + d, ya), (L + d, yb), (L, yb)]
                z = [t for t in range(4) if c[t] not in c[:t]]
                if len(z) > 2: f.append([c[t] for t in z]); g.append([e[t] for t in z])
            L += d
        R = {'y': I3, 'z': RX(90), 'x': RZ(-90)}[axis]; R = (rot @ R) if rot else R; a = Vector(at)
        # strips of different width must hang together: one width for the whole strip
        return s.add([a + R @ Vector(p) for p in v], f, g, mat, smooth, share, px, tint)
    def tube(s, pts, r, mat, n=6, closed=False, caps=True, share=None, px=1, tint=None, flat=1, up=None, turn=.5):
        """round bar along points. r = number or list. flat < 1 presses it, n=4 with turn 0.5 = square bar"""
        p = [Vector(q) for q in pts]; N = len(p); v = []; f = []; g = []; up = Vector(up) if up else None; L = [0]; rr0 = max(r) if isinstance(r, (list, tuple)) else r
        for i in range(N):
            a = p[i - 1] if (i or closed) else p[i]; b = p[(i + 1) % N] if (i < N - 1 or closed) else p[i]; d1 = p[i] - a; d2 = b - p[i]; d1 = d1.normalized() if d1.length > 1e-6 else d2.normalized(); d2 = d2.normalized() if d2.length > 1e-6 else d1; t = (d1 + d2).normalized()
            if up is None: up = Vector((0, 1, 0)) if abs(t.y) < .9 else Vector((1, 0, 0))
            x = t.cross(up).normalized(); up = x.cross(t).normalized(); k = 1 / max(.45, math.sqrt(max(0, 1 + d1.dot(d2)) / 2)); bend = d2 - d1; bend = bend.normalized() if bend.length > 1e-5 else Vector(); q = r[i] if isinstance(r, (list, tuple)) else r
            for j in range(n):
                w = 2 * math.pi * (j + turn) / n; o = x * math.cos(w) * q + up * math.sin(w) * q * flat; o += bend * o.dot(bend) * (k - 1); v.append(p[i] + o)
            if i: L.append(L[-1] + (p[i] - p[i - 1]).length)
        if closed: L.append(L[-1] + (p[0] - p[-1]).length)
        c = 2 * math.pi * rr0 * (.5 + .5 * flat) / n
        for i in range(N if closed else N - 1):
            a, b = i * n, ((i + 1) % N) * n
            for j in range(n): f.append((a + j, b + j, b + (j + 1) % n, a + (j + 1) % n)); g.append([(L[i], j * c), (L[i + 1], j * c), (L[i + 1], (j + 1) * c), (L[i], (j + 1) * c)])
        if caps and not closed:
            cc = [(math.cos(2 * math.pi * j / n) * rr0, math.sin(2 * math.pi * j / n) * rr0 - rr0 * 4) for j in range(n)]
            f.append(tuple(range(n))); g.append(cc); f.append(tuple((N - 1) * n + j for j in range(n))[::-1]); g.append([(x + rr0 * 4, y) for x, y in cc][::-1])
        return s.add(v, f, g, mat, True, share, px, tint)
    def sweep(s, path, prof, mat, up=(0, 0, 1), closed=False, soft=False, share=None, px=1, tint=None, each=False, caps=False):
        """a moulding: prof = [(a, b)] with a = to the left of the way (seen from `up`), b = along `up`. Corners are cut on the mitre.
        order of prof: up at the inner side, across, down at the outer side. soft = bent wood (one long strip), else one board per leg"""
        p = [Vector(q) for q in path]; N = len(p); up = Vector(up).normalized(); M = N if closed else N - 1; d = [(p[(i + 1) % N] - p[i]).normalized() for i in range(M)]; S = [up.cross(q).normalized() for q in d]; v = []
        for i in range(N):
            a = S[i - 1] if (i or closed) else S[0]; b = S[i % M] if (i < M or closed) else S[M - 1]; m = (a + b) / max(.2, 1 + a.dot(b)); v += [p[i] + m * x + up * y for x, y in prof]
        n = len(prof); c = [0]
        for a, b in zip(prof, prof[1:]): c.append(c[-1] + math.hypot(b[0] - a[0], b[1] - a[1]))
        L = [0]
        for i in range(M): L.append(L[-1] + (p[(i + 1) % N] - p[i]).length)
        F = [[] for _ in range(M)]; Q = [[] for _ in range(M)]
        for i in range(M):
            for j in range(n - 1):
                q = (i * n + j, ((i + 1) % N) * n + j, ((i + 1) % N) * n + j + 1, i * n + j + 1); F[i].append(q)
                if soft: Q[i].append([(L[i], c[j]), (L[i + 1], c[j]), (L[i + 1], c[j + 1]), (L[i], c[j + 1])])
                else: t = [float((v[k] - p[i]).dot(d[i])) for k in q]; Q[i].append([(t[0], c[j]), (t[1], c[j]), (t[2], c[j + 1]), (t[3], c[j + 1])])
        if caps and not closed:
            F[0].append(tuple(range(n))[::-1]); Q[0].append([(x - 50, y) for x, y in prof][::-1]); F[-1].append(tuple((N - 1) * n + j for j in range(n))); Q[-1].append([(x - 50, y + 9) for x, y in prof])
        if soft: return s.add(v, sum(F, []), sum(Q, []), mat, True, share, px, tint)
        for i in range(M): s.add(v, F[i], Q[i], mat, True, (share if each else f'{share}{i}') if share else None, px, tint)
        return s
    def grid(s, fn, nu, nv, mat, share=None, px=1, tint=None, size=None, flip=False, smooth=True):
        """sheet: fn(u, v) gives the point, u and v 0 to 1. size = (width, height) of the picture on it in studs, else measured"""
        v = [Vector(fn(i / nu, j / nv)) for j in range(nv + 1) for i in range(nu + 1)]; w = nu + 1
        if size is None:
            U = [0]; V = [0]; m = (nv // 2) * w; h = nu // 2
            for i in range(nu): U.append(U[-1] + max((v[j * w + i + 1] - v[j * w + i]).length for j in (0, nv // 2, nv)))
            for j in range(nv): V.append(V[-1] + max((v[(j + 1) * w + i] - v[j * w + i]).length for i in (0, h, nu)))
        else: U = [size[0] * i / nu for i in range(nu + 1)]; V = [size[1] * j / nv for j in range(nv + 1)]
        f = []; g = []
        for j in range(nv):
            for i in range(nu):
                q = [j * w + i, j * w + i + 1, (j + 1) * w + i + 1, (j + 1) * w + i]; e = [(U[i], V[j]), (U[i + 1], V[j]), (U[i + 1], V[j + 1]), (U[i], V[j + 1])]
                if flip: q = q[::-1]; e = e[::-1]
                f += [q[:3], [q[0], q[2], q[3]]]; g += [e[:3], [e[0], e[2], e[3]]]
        return s.add(v, f, g, mat, smooth, share, px, tint)
    def cushion(s, at, size, mat, puff=.12, r=.3, n=5, rot=None, skip='', fn=None, grain=None, twin='', **k):
        """soft block: round edges (r) and sides that bulge (puff). fn(p) may bend the finished points"""
        bm = bmesh.new(); bmesh.ops.create_cube(bm, size=2); bmesh.ops.subdivide_edges(bm, edges=bm.edges[:], cuts=n - 1, use_grid_fill=True); h = Vector(size) / 2; r = min(r, min(h) * .98); flat = []
        for v in bm.verts:
            c = v.co.copy(); q = Vector([math.copysign(abs(t) ** .8, t) for t in c]); p = Vector([q[i] * h[i] for i in range(3)]); flat.append(p.copy()); inner = Vector([max(-h[i] + r, min(h[i] - r, p[i])) for i in range(3)]); d = p - inner
            if d.length > 1e-6: p = inner + d.normalized() * r
            for i in range(3):
                a, b = [t for t in range(3) if t != i]
                if abs(c[i]) > .999: p[i] += math.copysign(puff * (1 - c[a] ** 2) * (1 - c[b] ** 2), c[i])
            v.co = p
        s._skip2(bm, skip, h); bm.verts.index_update(); v = [x.co.copy() for x in bm.verts]; f = [[x.index for x in q.verts] for q in bm.faces]; bm.free()
        g = s.boxmap(v, f, grain, twin); R = rot or I3; a = Vector(at)
        if fn: v = [Vector(fn(p)) for p in v]
        return s.add([a + R @ p for p in v], f, g, mat, True, k.get('share'), k.get('px', 1), k.get('tint'))
    @staticmethod
    def _skip2(bm, skip, h):
        if not skip: return
        bm.normal_update(); d = [f for f in bm.faces for ch in skip if f.normal['xyz'.index(ch.lower())] * (1 if ch.isupper() else -1) > .8]; bmesh.ops.delete(bm, geom=list(set(d)), context='FACES')
    def join(s, o, at=(0, 0, 0), rot=None, scale=1, share=False):
        """another shape put at a place. share = its copies lie on the same pixels"""
        R = rot or I3; a = Vector(at); base = len(s.v); s.v += [tuple(a + R @ (Vector(p) * scale)) for p in o.v]; key = ('join', id(o))
        k0 = s.keys.get(key) if share else None
        if k0 is None:
            k0 = s.k; s.k += o.k
            if share: s.keys[key] = k0
        ids = {}
        for q, m, sm, g, off, w, t in zip(o.f, o.m, o.sm, o.g, o.off, o.w, o.t):
            if o.mats[m] not in s.mats: s.mats.append(o.mats[m])
            k = ids.setdefault(off, len(ids)) + k0; s.f.append(tuple(base + i for i in q)); s.g.append(g); s.m.append(s.mats.index(o.mats[m])); s.sm.append(sm); s.w.append(w); s.off.append((223.0 * (k % 24) + .713 * k, 223.0 * (k // 24) + 1.317 * k)); s.t.append((*t[:3], rand(k)))
        return s
    def obj(s, name, angle=36):
        """one Blender mesh of triangles with layers G (studs for the photos), UVMap (still not packed), tint"""
        me = bpy.data.meshes.new(name); me.from_pydata([P(*p) for p in s.v], [], s.f)
        for m in s.mats: me.materials.append(MAT(m))
        me.polygons.foreach_set('material_index', s.m); me.polygons.foreach_set('use_smooth', s.sm); g = me.uv_layers.new(name='G'); u = me.uv_layers.new(name='UVMap'); a = []; b = []; c = []
        for q, o, w, t in zip(s.g, s.off, s.w, s.t):
            for x, y in q: a += [x + o[0], y + o[1]]; b += [x * w + o[0], y * w + o[1]]; c += t
        g.data.foreach_set('uv', a); u.data.foreach_set('uv', b); t = me.color_attributes.new('tint', 'FLOAT_COLOR', 'CORNER'); t.data.foreach_set('color', c); me.uv_layers.active = u
        bm = bmesh.new(); bm.from_mesh(me); seen = set(); bm.faces.ensure_lookup_table()
        for f in bm.faces: # closed pieces: make sure that they look outwards
            if f.index in seen: continue
            st = [f]; part = []; seen.add(f.index); shut = True
            while st:
                q = st.pop(); part.append(q)
                for e in q.edges:
                    if len(e.link_faces) != 2: shut = False
                    for o in e.link_faces:
                        if o.index not in seen: seen.add(o.index); st.append(o)
            if shut and sum((q.calc_center_median().dot(q.normal) * q.calc_area()) for q in part) < 0: bmesh.ops.reverse_faces(bm, faces=part)
        bmesh.ops.triangulate(bm, faces=bm.faces[:], quad_method='BEAUTY', ngon_method='BEAUTY'); bm.to_mesh(me); bm.free()
        me.validate(); me.set_sharp_from_angle(angle=math.radians(angle)); o = bpy.data.objects.new(name, me); bpy.context.scene.collection.objects.link(o); o.modifiers.new('wn', 'WEIGHTED_NORMAL').keep_sharp = True; apply(o); return o
def activate(*obs):
    if bpy.context.object and bpy.context.object.mode != 'OBJECT': bpy.ops.object.mode_set(mode='OBJECT')
    bpy.ops.object.select_all(action='DESELECT')
    for o in obs: o.select_set(True)
    bpy.context.view_layer.objects.active = obs[0]
def apply(o):
    activate(o)
    for m in list(o.modifiers): bpy.ops.object.modifier_apply(modifier=m.name)

# ------------------------------------------------------------------------------------------------ surfaces for baking
MATS = {}; LIB = {}; MEAN = {}
def img(p, data=False):
    im = bpy.data.images.load(p, check_existing=True)
    if data: im.colorspace_settings.name = 'Non-Color'
    return im
def src(a, k='diff'):
    if a.startswith('acg_'): return f'{SRC}/{a}/{a[4:]}_1K-JPG_' + {'diff': 'Color', 'disp': 'Displacement', 'rough': 'Roughness'}[k] + '.jpg'
    return f'{SRC}/{a}/{a}_{k}.jpg'
def mean(p, data=False):
    if (p, data) not in MEAN:
        from PIL import Image
        a = np.asarray(Image.open(p).convert('RGB').resize((64, 64), Image.BOX)).astype(np.float32) / 255
        if not data: a = np.where(a <= .04045, a / 12.92, ((a + .055) / 1.055) ** 2.4)
        MEAN[p, data] = a.reshape(-1, 3).mean(0)
    return MEAN[p, data]
def surf(name, like=None, **k): LIB[name] = {**(LIB[like] if like else {}), **k}; return name
BASE = dict(col=(120, 120, 120), photo=None, tile=5.0, turn=False, gain=1.0, chroma=.7, rough=.5, rgain=.6, bump=.35, depth=.03, big=.12, bigs=.45, speck=.03, vary=.0, wear=0, wearcol=(150, 140, 124), wearw=.05, rust=0, grime=.5, grimecol=(26, 22, 18), drip=0, foot=0, footcol=(52, 46, 40), dust=0, dustcol=(150, 142, 128), ao=.55, aod=1.4, photo2=None, seed=0, spots=(), stripe=None, fine=.15, chips=None)      # chips = flakes in the middle of a side (paint, enamel); edges wear by `wear`
def MAT(name):
    if name in MATS:
        try: MATS[name].name; return MATS[name]
        except ReferenceError: pass
    c = dict(BASE); c.update(LIB[name]); m = bpy.data.materials.new(name); m.use_nodes = True; nt = m.node_tree; N = nt.nodes; L = nt.links.new; N.clear()
    def nd(t, **kw):
        n = N.new('ShaderNode' + t)
        for a, b in kw.items(): setattr(n, a, b)
        return n
    def con(v, s):
        if hasattr(v, 'node'): L(v, s)
        elif hasattr(v, '__len__') and hasattr(s.default_value, '__len__'): s.default_value = (*v, 1) if len(v) == 3 and len(s.default_value) == 4 else v
        else: s.default_value = v
    def mt(op, a, b=None, clamp=False):
        n = nd('Math', operation=op, use_clamp=clamp); con(a, n.inputs[0])
        if b is not None: con(b, n.inputs[1])
        return n.outputs[0]
    def vm(op, a, b=None):
        n = nd('VectorMath', operation=op); con(a, n.inputs[0])
        if b is not None: con(b, n.inputs[1])
        return n.outputs['Value' if op == 'DOT_PRODUCT' else 'Vector']
    def rng(v, a, b, c0=0, d=1, smooth=False):
        n = nd('MapRange'); n.interpolation_type = 'SMOOTHSTEP' if smooth else 'LINEAR'; con(v, n.inputs[0])
        for i, q in enumerate((a, b, c0, d)): n.inputs[i + 1].default_value = q
        return n.outputs[0]
    def mix(f, a, b, mode='MIX'):
        n = nd('Mix', data_type='RGBA', blend_type=mode); con(f, n.inputs[0]); con(a, n.inputs[6]); con(b, n.inputs[7]); return n.outputs[2]
    def grey(v): n = nd('CombineColor'); [con(v, n.inputs[i]) for i in range(3)]; return n.outputs[0]
    tc = nd('TexCoord').outputs['Object']; sx = nd('SeparateXYZ'); L(tc, sx.inputs[0]); h = sx.outputs[2]; gv = nd('UVMap'); gv.uv_map = 'G'; gv = gv.outputs[0]; at = nd('Attribute'); at.attribute_name = 'tint'; rnd = at.outputs['Alpha']
    if c['turn']: q = nd('Mapping'); q.inputs['Rotation'].default_value = (0, 0, math.pi / 2); L(gv, q.inputs[0]); gv = q.outputs[0]
    def noise(scale, detail=3, off=0, stretch=(1, 1, 1), g=False):
        q = nd('Mapping'); q.inputs['Location'].default_value = (off * 3.1 + c['seed'] * 7.7, off * 1.7, off * .9); q.inputs['Scale'].default_value = stretch; L(gv if g else tc, q.inputs[0]); n = nd('TexNoise'); n.inputs['Scale'].default_value = scale; n.inputs['Detail'].default_value = detail; L(q.outputs[0], n.inputs[0]); return n.outputs[0]
    def photo(p, tile, data=False):
        q = nd('Mapping'); q.inputs['Scale'].default_value = (1 / tile,) * 3; L(gv, q.inputs[0]); t = nd('TexImage'); t.image = img(p, data); L(q.outputs[0], t.inputs[0]); return t.outputs[0]
    ao = nd('AmbientOcclusion'); ao.samples = 8; ao.inputs['Distance'].default_value = c['aod']; AO = ao.outputs['AO']; R = c['rough']; H = None; base = lin(c['col'])
    if c['stripe']: c2, w = c['stripe'][:2]; su = nd('SeparateXYZ'); L(gv, su.inputs[0]); base = mix(mt('GREATER_THAN', mt('FRACT', mt('DIVIDE', su.outputs[c['stripe'][2] if len(c['stripe']) > 2 else 0], 2 * w)), .5), base, lin(c2))
    if c['photo']:
        p = src(c['photo']); mv = mean(p); g = float(mv @ np.array([.2126, .7152, .0722])); t = photo(p, c['tile']); ch = c['chroma']; q = vm('DIVIDE', t, tuple(float(x) for x in mv * ch + g * (1 - ch)))
        if ch < 1: bw = nd('RGBToBW'); L(t, bw.inputs[0]); q = mix(ch, grey(mt('DIVIDE', bw.outputs[0], g)), vm('DIVIDE', t, tuple(float(x) for x in mv)))
        if c['gain'] != 1: gm = nd('Gamma'); con(q, gm.inputs[0]); gm.inputs[1].default_value = c['gain']; q = gm.outputs[0]
        base = mix(1, base, q, 'MULTIPLY'); n = N[-1]; d = src(c['photo'], 'disp')
        if os.path.exists(d): bw = nd('RGBToBW'); L(photo(d, c['tile'], True), bw.inputs[0]); H = mt('SUBTRACT', bw.outputs[0], float(mean(d, True)[0]))
        r = src(c['photo'], 'rough')
        if os.path.exists(r) and c['rgain']: bw = nd('RGBToBW'); L(photo(r, c['tile'], True), bw.inputs[0]); R = mt('ADD', mt('MULTIPLY', mt('SUBTRACT', bw.outputs[0], float(mean(r, True)[0])), c['rgain']), R)
    base = mix(1, base, at.outputs['Color'], 'MULTIPLY')
    if c['vary']: base = mix(1, base, grey(rng(rnd, 0, 1, 1 - c['vary'], 1 + c['vary'])), 'MULTIPLY')
    k = mt('MULTIPLY', rng(noise(c['bigs'], 4, 1), .3, .7, 1 - c['big'], 1 + c['big']), rng(noise(26, 2, 2), .3, .7, 1 - c['speck'], 1 + c['speck'])); base = mix(1, base, grey(k), 'MULTIPLY'); edge = None
    if c['wear'] or c['rust']: bv = nd('Bevel'); bv.samples = 8; bv.inputs[0].default_value = c['wearw']; ge = nd('NewGeometry'); edge = mt('MULTIPLY', rng(vm('DOT_PRODUCT', bv.outputs[0], ge.outputs['Normal']), .985, .86), rng(AO, .40, .70))
    if c['wear']:
        w = mt('MULTIPLY', edge, rng(noise(4.5, 5, 3), .64 - c['wear'] * .45, .72 - c['wear'] * .35)); cp = c['wear'] * .22 if c['chips'] is None else c['chips']; w = mt('MAXIMUM', w, mt('MULTIPLY', rng(noise(2.6, 7, 8, (.45, 1, 1), True), .70 - cp * .06, .73 - cp * .05), min(1, cp * 1.6)), True) if cp else w; wc = lin(c['wearcol'])
        if c['photo2']: p = src(c['photo2'][0]); wc = mix(1, wc, vm('DIVIDE', photo(p, c['photo2'][1]), tuple(float(x) for x in mean(p))), 'MULTIPLY')
        base = mix(w, base, wc); R = mt('ADD', R, mt('MULTIPLY', w, c.get('wearr', .1))); H = mt('SUBTRACT', H if H is not None else 0.0, mt('MULTIPLY', w, c.get('weard', .25)))
    if c['rust']:
        rn = noise(1.3, 7, 4); a, b = .74 - c['rust'] * .30, .80 - c['rust'] * .28; r = rng(mt('ADD', rn, mt('MULTIPLY', edge, .16)), a, b, smooth=True); t = photo(src('acg_Rust006'), 2.6); base = mix(mt('MULTIPLY', r, .9), base, mix(1, t, (.42, .36, .34), 'MULTIPLY')); R = mt('ADD', R, mt('MULTIPLY', r, .28)); H = mt('ADD', H if H is not None else 0.0, mt('MULTIPLY', rng(rn, a, b), .6))
        if c['drip']: base = mix(mt('MULTIPLY', rng(noise(3.2, 3, 6, (1, 1, .10)), .60, .74), c['rust'] * .55), base, lin((74, 48, 34)))
    for x, y, z, r, col, k, dr in c['spots']: # hand marks, kicks, smoke: a round soft patch at a place
        q = nd('VectorMath', operation='DISTANCE'); L(tc, q.inputs[0]); q.inputs[1].default_value = P(x, y, z); w = mt('MULTIPLY', rng(mt('ADD', q.outputs['Value'], mt('MULTIPLY', mt('SUBTRACT', noise(1.6, 5, 13), .5), r * 1.4)), r, r * .35, smooth=True), k); base = mix(w, base, mix(1, base, tuple(lin(col)), 'MULTIPLY')); R = mt('ADD', R, mt('MULTIPLY', w, dr))
    if c['drip']: q = mt('MULTIPLY', rng(noise(4.0, 4, 5, (1, 1, .07)), .54, .76), c['drip']); base = mix(q, base, lin(c['grimecol'])); R = mt('ADD', R, mt('MULTIPLY', q, .1))
    if c['grime']: q = mt('MULTIPLY', mt('MULTIPLY', rng(AO, .92, .35), rng(noise(2.6, 5, 7), .25, .7, .35, 1)), c['grime']); base = mix(q, base, lin(c['grimecol'])); R = mt('ADD', R, mt('MULTIPLY', q, .18))
    if c['foot']: q = mt('MULTIPLY', rng(mt('ADD', h, mt('MULTIPLY', noise(2.2, 5, 9), -c['foot'] * 1.1)), c['foot'] * .35, -c['foot'] * .35), .7, True); base = mix(q, base, lin(c['footcol'])); R = mt('ADD', R, mt('MULTIPLY', q, .2))
    if c['dust']: ge = nd('NewGeometry'); q = nd('SeparateXYZ'); L(ge.outputs['Normal'], q.inputs[0]); q = mt('MULTIPLY', mt('MULTIPLY', rng(q.outputs[2], .55, .95), rng(noise(1.4, 6, 10), .30, .75, .15, 1)), c['dust']); base = mix(q, base, lin(c['dustcol'])); R = mt('ADD', R, mt('MULTIPLY', q, .3))
    if c['ao']: base = mix(1, base, grey(rng(AO, 0, 1, 1 - c['ao'], 1)), 'MULTIPLY')
    R = mt('ADD', R, rng(noise(1.7, 4, 11), .3, .7, -.05, .05)); R = mt('MINIMUM', mt('MAXIMUM', R, .06), .97); pr = nd('BsdfPrincipled'); con(base, pr.inputs['Base Color']); L(R, pr.inputs['Roughness'])
    f = noise(36, 3, 12); H = mt('ADD', H, mt('MULTIPLY', f, c['fine'])) if H is not None else mt('MULTIPLY', f, c['fine'] * 1.6); bp = nd('Bump'); bp.inputs['Strength'].default_value = c['bump']; bp.inputs['Distance'].default_value = c['depth'] * 4; L(H, bp.inputs['Height']); L(bp.outputs[0], pr.inputs['Normal'])
    e = nd('Emission'); e.name = 'E'; o = nd('OutputMaterial'); o.name = 'O'; pr.name = 'PR'; q = nd('Mix', data_type='RGBA'); q.name = 'CC'; q.inputs[0].default_value = 0; con(base, q.inputs[6]); q = nd('CombineColor'); q.name = 'RR'; [L(R, q.inputs[i]) for i in range(3)]; L(pr.outputs[0], o.inputs[0]); m.use_fake_user = True; MATS[name] = m; return m
def _mode(m, mode):
    n = m.node_tree.nodes; L = m.node_tree.links.new
    if mode == 'N': L(n['PR'].outputs[0], n['O'].inputs[0])
    else: L(n['CC'].outputs[2] if mode == 'C' else n['RR'].outputs[0], n['E'].inputs[0]); L(n['E'].outputs[0], n['O'].inputs[0])

# ------------------------------------------------------------------------------------------------ one picture set for many shapes
class Atlas:
    """A = Atlas('Hs_Doors'); A.add('leaf', shape); A.bake(); then Model parts take A['leaf']
    Things of one `group` stand together as they were built: they shade each other, and faces nobody can see are taken out."""
    def __init__(s, name, size=1024, rsize=512, spp=2, margin=3, ground=True, quick=False, png=False): s.name = name; s.size = size; s.rsize = rsize; s.spp = spp; s.margin = margin; s.ground = ground; s.obs = {}; s.unit = {}; s.mirror = set(); s.sig = []; s.float = set(); s.moving = set(); s.grp = {}; s.open = set(); s.pic = {}; s.quick = quick or 'quick' in sys.argv; s.ext = 'png' if png else 'jpg'
    def add(s, name, shape, mirror=False, floating=False, angle=36, group=None, moving=False, cull=True):
        """mirror: this is the half with x > 0, its other half only gives shadow. floating: hangs on a wall or ceiling, no ground under it. moving: own part that opens (hides nothing)"""
        s.obs[name] = shape.obj(name, angle); s.grp[name] = group or name
        if mirror: s.mirror.add(name)
        if floating: s.float.add(name)
        if moving: s.moving.add(name)
        if not cull: s.open.add(name)
        s.sig.append((name, mirror, floating, angle, group, moving, cull, [tuple(round(x, 4) for x in p) for p in shape.v], shape.f, shape.m, [[(round(a, 4), round(b, 4)) for a, b in q] for q in shape.g], shape.w, shape.t, [(m, sorted((a, str(b)) for a, b in LIB[m].items())) for m in shape.mats])); return name
    def bake(s):
        sig = hashlib.md5(repr((KITV, s.size, s.rsize, s.spp, s.margin, s.ground, s.sig)).encode()).hexdigest(); cf = f'{WORK}/cache/{s.name}.npz'; files = [f'{TEX}/{s.name}_C.{s.ext}', f'{TEX}/{s.name}_N.{s.ext}', f'{TEX}/{s.name}_R.png']; old = np.load(cf, allow_pickle=True) if os.path.exists(cf) else None; s._cull()
        if old is not None and str(old['sig']) == sig and all(map(os.path.exists, files)):
            for n, o in s.obs.items(): o.data.uv_layers['UVMap'].data.foreach_set('uv', old['uv_' + n])
            print('pictures are still right:', s.name, flush=True)
        else:
            s._pack(); s._bake(files); np.savez(cf, sig='quick' if s.quick else sig, **{'uv_' + n: s._uv(o) for n, o in s.obs.items()})
        for n, o in s.obs.items(): s.unit[n] = s._arrays(o)
        s.density(); return s
    def paint(s, unit, image, relief=.0, rough=None, mode='multiply'):
        """a picture (PIL or array 0..1, seen from the front, upright) for a unit that is one flat rectangle or one sheet. multiply = the baked dirt stays on it"""
        a = np.asarray(image).astype(np.float32); s.pic[unit] = (a / 255 if a.max() > 1.5 else a, relief, rough, mode); s.sig.append((unit, hashlib.md5(a.tobytes()).hexdigest(), relief, rough, mode))
    def _paint(s, a, mode):
        for n, (im, relief, rough, how) in s.pic.items():
            o = s.obs[n]; u = s._uv(o).reshape(-1, 2); g = np.empty(len(u) * 2, np.float32); o.data.uv_layers['G'].data.foreach_get('uv', g); g = g.reshape(-1, 2); S = a.shape[0]; lo, hi = g.min(0), g.max(0); q = (g - lo) / (hi - lo)     # q = place on the picture, u = place on the sheet
            M = np.linalg.lstsq(np.concatenate([u, np.ones((len(u), 1))], 1), q, rcond=None)[0]; x0, y0 = np.floor(u.min(0) * S).astype(int); x1, y1 = np.ceil(u.max(0) * S).astype(int); X, Y = np.meshgrid(np.arange(max(x0 - 3, 0), min(x1 + 3, S)), np.arange(max(y0 - 3, 0), min(y1 + 3, S))); uv = np.stack([(X + .5) / S, (Y + .5) / S, np.ones(X.shape)], -1) @ M; H, W = im.shape[:2]
            def look(b): # soft sampling, picture row 0 = top
                fx, fy = np.clip(uv[..., 0] * W - .5, 0, W - 1.001), np.clip((1 - uv[..., 1]) * H - .5, 0, H - 1.001); i, j = fx.astype(int), fy.astype(int); fx, fy = (fx - i)[..., None], (fy - j)[..., None]; b = b[..., None] if b.ndim == 2 else b; return (b[j, i] * (1 - fx) + b[j, np.minimum(i + 1, W - 1)] * fx) * (1 - fy) + (b[np.minimum(j + 1, H - 1), i] * (1 - fx) + b[np.minimum(j + 1, H - 1), np.minimum(i + 1, W - 1)] * fx) * fy
            R = S - 1 - Y
            if mode == 'C':
                c = look(im[..., :3]); l = lambda v: np.where(v <= .04045, v / 12.92, ((v + .055) / 1.055) ** 2.4); old = a[R, X, :3]; new = c if how == 'over' else np.clip(l(c) * l(old), 0, 1); a[R, X, :3] = new if how == 'over' else np.where(new <= .0031308, new * 12.92, 1.055 * np.maximum(new, 1e-9) ** (1 / 2.4) - .055); a[R, X, 3] = 1
            if mode == 'N' and relief:
                h = look(im[..., :3].mean(-1))[..., 0]; dx = np.gradient(h, axis=1) * relief * 8; dy = np.gradient(h, axis=0) * relief * 8; a[R, X, 0] = np.clip(a[R, X, 0] - dx, 0, 1); a[R, X, 1] = np.clip(a[R, X, 1] - dy, 0, 1)
            if mode == 'R' and rough is not None: a[R, X, :3] = rough
        return a
    def _uv(s, o): u = o.data.uv_layers['UVMap'].data; a = np.empty(len(u) * 2, np.float32); u.foreach_get('uv', a); return a
    def _cull(s):
        """rays from every triangle: none gets out = nobody can see it, away with it. How many get out upwards or level = how many pixels it is worth"""
        from mathutils.bvhtree import BVHTree
        gold = math.pi * (3 - math.sqrt(5)); D = [Vector((math.sqrt(1 - z * z) * math.cos(gold * i), math.sqrt(1 - z * z) * math.sin(gold * i), z)) for i in range(40) for z in [1 - (i + .5) / 20]]; s.worth = {}; gone = 0; import pickle; mem = f'{WORK}/cache/cull.pkl'; know = pickle.load(open(mem, 'rb')) if os.path.exists(mem) else {}; fresh = False
        for g in dict.fromkeys(s.grp.values()):
            N = [n for n in s.obs if s.grp[n] == g]; V = []; F = []; h = hashlib.md5()
            for n in N: me = s.obs[n].data; a = np.empty(len(me.vertices) * 3, np.float32); me.vertices.foreach_get('co', a); b = np.empty(len(me.loops), np.int32); me.loops.foreach_get('vertex_index', b); h.update(np.round(a, 3).tobytes()); h.update(b.tobytes()); h.update(repr((n in s.mirror, n in s.float, n in s.moving, n in s.open, s.ground)).encode())
            h = h.hexdigest(); old = know.get(h)
            for n in N:
                if n in s.moving: continue
                me = s.obs[n].data; vs = [v.co.copy() for v in me.vertices]; fs = [tuple(p.vertices) for p in me.polygons]
                for m in ((1, -1) if n in s.mirror else (1,)): k = len(V); V += [Vector((v.x * m, v.y, v.z)) for v in vs]; F += [tuple(k + i for i in f) for f in fs]
            if not F: V = [Vector((0, 0, -99)), Vector((.1, 0, -99)), Vector((0, .1, -99))]; F = [(0, 1, 2)]
            T = BVHTree.FromPolygons(V, F, epsilon=0)
            if old is None: know[h] = [None] * len(N); fresh = True
            for i_, n in enumerate(N):
                me = s.obs[n].data; low = -1e9 if n in s.float or not s.ground else min(v.co.z for v in me.vertices); w = np.ones(len(me.polygons)); dead = []; one = n in s.open or n in s.moving
                if old is not None: w, dead = old[i_][0].copy(), list(old[i_][1])
                for p in me.polygons if old is None else ():
                    c = [me.vertices[i].co for i in p.vertices]; no = p.normal; seen = up = tot = 0
                    for a, b, e in ((.34, .33, .33), (.8, .1, .1), (.1, .8, .1), (.1, .1, .8)):
                        q = c[0] * a + c[1] * b + c[2] * e + no * .004
                        for d in D:
                            if d.dot(no) < .08: continue
                            lv = d.z > -.25; tot += lv
                            if d.z < 0 and low > -1e8 and (q.z - low) / -d.z < 14: continue        # goes into the floor
                            if T.ray_cast(q, d, 60)[0] is None: seen += 1; up += lv
                    if not seen and not one: # a big triangle can be seen somewhere between the four points: look closer before it goes
                        k = min(16, int(math.sqrt(p.area) / .16) + 1); pts = [((i + .5) / (k + 1), (j + .5) / (k + 1)) for i in range(k + 1) for j in range(k + 1 - i)]
                        for a, b in pts:
                            q = c[0] * a + c[1] * b + c[2] * (1 - a - b) + no * .004
                            if any(d.dot(no) >= .08 and not (d.z < 0 and low > -1e8 and (q.z - low) / -d.z < 14) and T.ray_cast(q, d, 60)[0] is None for d in D): seen = 1; break
                        if not seen: dead.append(p.index)
                    w[p.index] = min(1, .42 + 1.5 * up / max(tot, 1))
                if old is None: know[h][i_] = (w.copy(), list(dead))
                if dead:
                    bm = bmesh.new(); bm.from_mesh(me); bm.faces.ensure_lookup_table(); lay = None; bmesh.ops.delete(bm, geom=[bm.faces[i] for i in dead], context='FACES'); nrm = np.empty(len(me.loops) * 3, np.float32); me.corner_normals.foreach_get('vector', nrm); nrm = nrm.reshape(-1, 3, 3); keep = np.setdiff1d(np.arange(len(me.polygons)), dead); w = w[keep]; bm.to_mesh(me); bm.free(); me.normals_split_custom_set(nrm[keep].reshape(-1, 3).tolist()); gone += len(dead)
                s.worth[n] = w
        if fresh: pickle.dump(know, open(mem + '.tmp', 'wb')); os.replace(mem + '.tmp', mem)
        print('  %s: %d hidden triangles taken out' % (s.name, gone), flush=True)
    def _pack(s):
        """rectangles on a square, as tight as they go. An island = triangles that hang together in the picture"""
        obs = list(s.obs.items()); isl = []
        for k, (n, o) in enumerate(obs):
            u = s._uv(o).reshape(-1, 3, 2); m = len(u); key = {}; par = list(range(m))
            def root(i):
                while par[i] != i: par[i] = par[par[i]]; i = par[i]
                return i
            for i, t in enumerate(np.round(u * 500).astype(np.int64).tolist()):
                for q in t:
                    q = tuple(q); j = key.setdefault(q, i)
                    if j != i: a, b = root(i), root(j); par[a] = b
            lab = np.array([root(i) for i in range(m)]); ar = area(np.concatenate([u, np.zeros((m, 3, 1))], 2))
            for r in np.unique(lab): ix = np.nonzero(lab == r)[0]; q = u[ix].reshape(-1, 2); lo, hi = q.min(0), q.max(0); isl.append([n, ix, lo, np.maximum(hi - lo, .01), float((s.worth[n][ix] * (ar[ix] + 1e-6)).sum() / (ar[ix] + 1e-6).sum())])
        Z = np.array([i[3] * i[4] for i in isl]); M = s.margin; S = s.size; lo, hi = 0.0, S / max(Z.max(), .1); order = np.argsort(-Z.max(1) - .3 * Z.min(1)); best = None
        guess = math.sqrt(S * S * .8 / Z.prod(1).sum()); hi = min(hi, guess * 1.35); lo = guess * .3
        for it in range(13):
            k = (lo + hi) / 2 if it else guess * .95; r = fit(np.ceil(Z * k) + 2 * M, order, S)
            if r is None: hi = min(hi, k)
            else: lo = max(lo, k); best = (k, r)
        assert best, (s.name, 'does not fit'); k, r = best; new = {n: np.zeros((len(o.data.loops) // 3, 3, 2), np.float32) for n, o in obs}; old = {n: s._uv(o).reshape(-1, 3, 2) for n, o in obs}
        for (n, ix, a, sz, w), (x, y, turn) in zip(isl, r):
            q = (old[n][ix] - a) * w * k
            if turn: q = np.stack([sz[1] * w * k - q[..., 1], q[..., 0]], -1)
            new[n][ix] = (q + M + np.array([x, y])) / S
        for n, o in obs: o.data.uv_layers['UVMap'].data.foreach_set('uv', new[n].ravel())
        print('  %s: %d islands, %.0f%% of the picture used, best density %.0f' % (s.name, len(isl), 100 * (Z.prod(1).sum() * k * k) / S / S, k), flush=True)
    def _bake(s, files):
        from PIL import Image
        S = bpy.context.scene; extra = []; x = 0; keep = {}; obs = list(s.obs.values()); size = s.size // 2 if s.quick else s.size; away = [o for o in S.objects if o not in obs and not o.hide_render]
        for o in away: o.hide_render = True      # things of another picture set must not throw shadows here
        for g in dict.fromkeys(s.grp.values()):
            N = [n for n in s.obs if s.grp[n] == g]; c = np.array([[abs(v.co.x), abs(v.co.y), v.co.z] for n in N for v in s.obs[n].data.vertices]); w = c[:, 0].max() * 2 + 5; x += w / 2
            for n in N:
                o = s.obs[n]; keep[o] = o.location.copy(); o.location.x += x
                if n in s.mirror: q = o.copy(); q.scale = (-1, 1, 1); S.collection.objects.link(q); extra.append(q)
            if s.ground and not any(n in s.float for n in N): bpy.ops.mesh.primitive_plane_add(size=1, location=(x, 0, c[:, 2].min() - .01)); q = bpy.context.object; q.scale = (w - .3, c[:, 1].max() * 2 + 16, 1); extra.append(q)
            x += w / 2
        mats = {q.material for o in obs for q in o.material_slots}
        for mode, sz, f in (('C', size, files[0]), ('N', size, files[1]), ('R', s.rsize, files[2])):
            im = bpy.data.images.new(f'{s.name}_{mode}', sz, sz, alpha=True, float_buffer=False); im.colorspace_settings.name = 'sRGB' if mode == 'C' else 'Non-Color'; im.generated_color = (0, 0, 0, 0)
            for m in mats:
                n = m.node_tree.nodes; t = n.get('BAKE') or n.new('ShaderNodeTexImage'); t.name = 'BAKE'; t.image = im; n.active = t; t.select = True; _mode(m, mode)
            S.cycles.samples = 1 if s.quick else {'C': s.spp, 'R': 1, 'N': 1}[mode]; activate(*obs); bpy.ops.object.bake(type='NORMAL' if mode == 'N' else 'EMIT', margin=0, use_clear=True)
            a = np.empty(sz * sz * 4, np.float32); im.pixels.foreach_get(a); a = a.reshape(sz, sz, 4)[::-1].copy(); a = bleed(s._paint(a, mode)); a = np.clip(a[..., :3], 0, 1) * 255 + .5; pic = Image.fromarray(a.astype(np.uint8)); pic = pic.convert('L') if mode == 'R' else pic
            if f.endswith('.jpg'): pic.save(f, quality=93, subsampling=0)
            else: pic.save(f, optimize=True)
            print('  baked', os.path.basename(f), flush=True)
        for o in extra: bpy.data.objects.remove(o)
        for o in away: o.hide_render = False
        for o in obs: o.location = keep[o]
    def _arrays(s, o):
        me = o.data; n = len(me.loops); v = np.empty(len(me.vertices) * 3, np.float32); me.vertices.foreach_get('co', v); v = v.reshape(-1, 3); i = np.empty(n, np.int32); me.loops.foreach_get('vertex_index', i); c = np.empty(n * 3, np.float32); me.corner_normals.foreach_get('vector', c); c = c.reshape(-1, 3); r = lambda a: np.stack([a[:, 0], a[:, 2], -a[:, 1]], 1)
        return dict(p=r(v)[i].reshape(-1, 3, 3), n=r(c).reshape(-1, 3, 3), u=s._uv(o).reshape(-1, 3, 2), set=s.name)
    def density(s):
        a = [area(u['p']) for u in s.unit.values()]; b = [area(np.concatenate([u['u'], np.zeros((*u['u'].shape[:2], 1))], 2)) for u in s.unit.values()]
        px = [math.sqrt(y.sum() / max(x.sum(), 1e-9)) * s.size for x, y in zip(a, b)]; s.px = dict(zip(s.unit, [round(p) for p in px])); print('  pixels per stud:', s.px, flush=True)
    def __getitem__(s, n): return s.unit[n]
def fit(R, order, S):
    """best place for rectangles (maximal free rectangles, best short side). None = too big"""
    F = np.array([[0, 0, S, S]], float); out = [None] * len(R)
    for i in order:
        w, h = R[i]; best = None
        for turn, (a, b) in enumerate(((w, h), (h, w))):
            ok = np.nonzero((F[:, 2] >= a) & (F[:, 3] >= b))[0]
            if len(ok): d = np.stack([F[ok, 2] - a, F[ok, 3] - b], 1); sc = d.min(1) * S * 2 + d.max(1); j = int(np.argmin(sc)); best = min(best, (sc[j], turn, ok[j], a, b)) if best else (sc[j], turn, ok[j], a, b)
        if not best: return None
        _, turn, j, a, b = best; x, y = F[j, :2]; out[i] = (x, y, bool(turn)); hit = (F[:, 0] < x + a) & (F[:, 0] + F[:, 2] > x) & (F[:, 1] < y + b) & (F[:, 1] + F[:, 3] > y); H = F[hit]; n = [F[~hit]]
        for c in (np.stack([H[:, 0], H[:, 1], x - H[:, 0], H[:, 3]], 1), np.stack([x + a + 0 * H[:, 0], H[:, 1], H[:, 0] + H[:, 2] - x - a, H[:, 3]], 1), np.stack([H[:, 0], H[:, 1], H[:, 2], y - H[:, 1]], 1), np.stack([H[:, 0], y + b + 0 * H[:, 0], H[:, 2], H[:, 1] + H[:, 3] - y - b], 1)): n.append(c[(c[:, 2] > 6) & (c[:, 3] > 6)])
        F = np.concatenate(n)
        if len(F) > 1: # a free rectangle inside another one is not needed
            F = np.unique(F, axis=0); x0, y0, x1, y1 = F[:, 0], F[:, 1], F[:, 0] + F[:, 2], F[:, 1] + F[:, 3]; ins = (x0[:, None] >= x0) & (y0[:, None] >= y0) & (x1[:, None] <= x1) & (y1[:, None] <= y1); np.fill_diagonal(ins, False); F = F[~ins.any(1)]
        if not len(F): F = np.zeros((1, 4))
    return out
def bleed(a, rounds=24):
    """empty pixels take the colour of their neighbours, far ones the mean: no dark seams in the small mip pictures"""
    c = a[..., :3].copy(); m = a[..., 3] > .5; avg = c[m].mean(0) if m.any() else np.array([.5, .5, .5]); c[~m] = avg; full = m.copy()
    for _ in range(rounds):
        if full.all(): break
        s = np.zeros_like(c); w = np.zeros(full.shape, np.float32)
        for dy, dx in ((0, 1), (0, -1), (1, 0), (-1, 0), (1, 1), (-1, -1), (1, -1), (-1, 1)):
            f = np.roll(full, (dy, dx), (0, 1)); s += np.roll(c, (dy, dx), (0, 1)) * f[..., None]; w += f
        new = (~full) & (w > 0); c[new] = s[new] / w[new][:, None]; full |= new
    return c
area = lambda p: np.linalg.norm(np.cross(p[:, 1] - p[:, 0], p[:, 2] - p[:, 0]), axis=1) / 2

# ------------------------------------------------------------------------------------------------ finished models
def at(x=0, y=0, z=0, yaw=0, rot=None, scale=1, mx=False, mz=False):
    """place of a piece in a model. mx / mz = mirrored left to right / front to back"""
    R = np.array(rot) if rot is not None else np.array(RY(yaw)); S = np.diag(np.array(scale if hasattr(scale, '__len__') else (scale,) * 3, float) * np.array([-1 if mx else 1, 1, -1 if mz else 1])); M = np.eye(4); M[:3, :3] = R @ S; M[:3, 3] = (x, y, z); return M
def put(u, M=None, back=False, flip_u=False, region=None):
    """piece at a place. back = also seen from behind (thin sheets)"""
    M = at() if M is None else at(*M) if isinstance(M, tuple) else M; p = u['p'] @ M[:3, :3].T + M[:3, 3]; n = u['n'] @ np.linalg.inv(M[:3, :3]); n = n / np.maximum(np.linalg.norm(n, axis=2, keepdims=True), 1e-9); q = u['u']
    if region: x0, y0, x1, y1 = region; q = q * np.array([x1 - x0, y1 - y0]) + np.array([x0, y0])
    if np.linalg.det(M[:3, :3]) < 0: p, n, q = p[:, ::-1], n[:, ::-1], q[:, ::-1]
    r = dict(p=p, n=n, u=q, set=u.get('set'))
    if back: r = dict(p=np.concatenate([p, p[:, ::-1]]), n=np.concatenate([n, -n[:, ::-1]]), u=np.concatenate([q, q[:, ::-1]]), set=u.get('set'))
    return r
def plain(shape, name='plain', angle=36):
    """a shape without a picture (glass, light, water)"""
    o = shape.obj(name, angle); me = o.data; a = Atlas('none')._arrays(o); bpy.data.objects.remove(o); return a
def tiled(shape, name, studs):
    """a wall or floor piece that wears a repeating picture (tiles.py): studs = how much one picture covers"""
    a = plain(shape); a['u'] = a['u'] / studs; a['set'] = name; return a
def reuse(A, unit, shape):
    """another pose of a sheet (curtain drawn back) on the picture of the first one"""
    a = plain(shape); assert len(a['u']) == len(A[unit]['u']), 'other triangles'; a['u'] = A[unit]['u']; a['set'] = A.name; return a
MJ = OUT + '/models.json'
def book():
    if os.path.exists(MJ): return json.load(open(MJ))
    return {'set': 'house', 'about': {}, 'sets': {}, 'models': []}
def save_book(d): t = MJ + '.tmp'; open(t, 'w').write(json.dumps(d, indent=1)); os.replace(t, MJ)
r4 = lambda a: [round(float(x), 4) + 0.0 for x in a]
class Model:
    """M = Model('VargoDesk', 'foot, middle'); M.part('Body', [put(A['x'], (1,0,0))], ...); M.solid(...); M.write()"""
    def __init__(s, name, pivot='middle of the foot', note='', kind=None, tags=(), attrs=None, group=''): s.name = name; s.parts = {}; s.e = {'name': name, 'file': name + '.fbx', 'group': group, 'pivot': pivot, 'note': note}; s.sol = []; s.hin = []; s.li = []; s.tags = list(tags); s.kind = kind; s.attrs = attrs or {}
    def part(s, name, pieces, how=None, **k):
        """how for things without picture: color=(r,g,b), material='Glass'|'Neon', transparency="""
        pieces = [pieces] if isinstance(pieces, dict) else list(pieces); q = [p for p in pieces if len(p['p'])]; sets = {p['set'] for p in q}; assert len(sets) == 1, (s.name, name, sets); st = sets.pop(); h = {'set': st} if st and st != 'none' else {}; h.update(k); s.parts[name] = (q, h); return s
    def solid(s, at, size, yaw=0, mesh=None, **k): s.sol.append({**({'mesh': mesh} if mesh else {}), 'at': r4(at), 'size': r4(size), 'yaw': yaw, **k}); return s
    def hinge(s, mesh, at, axis=(0, 1, 0), open=(0, 100), kind='turn', **k): s.hin.append({'mesh': mesh, 'at': r4(at), 'axis': list(axis), 'open': list(open), 'kind': kind, **k}); return s
    def light(s, at, kind='bulb', color=(255, 214, 160), range=18, bright=1.0, angle=0, aim=None, **k): s.li.append({'at': r4(at), 'kind': kind, 'color': list(color), 'range': range, 'bright': bright, 'angle': angle, **({'aim': list(aim)} if aim else {}), **k}); return s
    def write(s):
        info = {}; obs = []; tot = 0; al = []
        for n, (g, h) in s.parts.items():
            g = {c: np.concatenate([p[c] for p in g]) for c in 'pnu'}; keep = area(g['p']) > 1e-7; g = {c: q[keep] for c, q in g.items()}; p = g['p']; lo, hi = p.reshape(-1, 3).min(0), p.reshape(-1, 3).max(0); al += [lo, hi]; mid = (lo + hi) / 2; t = len(p); tot += t; assert t < 20000, (s.name, n, t); assert (hi - lo).max() <= 20.48, (s.name, n, hi - lo)
            flat = p.reshape(-1, 3) - mid; key = np.round(flat, 4); uq, ix = np.unique(key, axis=0, return_inverse=True); ix = ix.reshape(-1); ex = lambda a: np.stack([-a[:, 0], a[:, 2], a[:, 1]], 1); me = bpy.data.meshes.new(n); me.from_pydata(ex(uq).tolist(), [], ix.reshape(-1, 3).tolist())
            assert len(me.polygons) == t, (s.name, n, 'double faces', len(me.polygons), t)
            u = me.uv_layers.new(name='UVMap'); u.data.foreach_set('uv', g['u'].astype(np.float32).ravel()); me.polygons.foreach_set('use_smooth', [True] * t); me.normals_split_custom_set(ex(g['n'].reshape(-1, 3)).tolist())
            m = bpy.data.materials.get(h.get('set', 'plain')) or bpy.data.materials.new(h.get('set', 'plain')); me.materials.append(m); o = bpy.data.objects.new(n, me); bpy.context.scene.collection.objects.link(o); o.name = n; assert o.name == n, (s.name, n, o.name); o.location = ex(mid[None])[0].tolist(); obs.append(o); info[n] = {**h, 'triangles': t, 'size': r4(hi - lo), 'offset': r4(mid)}
        activate(*obs); f = f'{OUT}/{s.name}.fbx'; bpy.ops.export_scene.fbx(filepath=f, use_selection=True, apply_unit_scale=True, global_scale=1.0, object_types={'MESH'}, mesh_smooth_type='FACE', use_tspace=False, add_leaf_bones=False, bake_anim=False, path_mode='STRIP')
        for o in obs: me = o.data; bpy.data.objects.remove(o); bpy.data.meshes.remove(me)
        a = np.array(al); lo, hi = a.min(0), a.max(0); d = book(); e = {**s.e, 'size': r4(hi - lo), 'low': r4(lo), 'high': r4(hi), 'triangles': tot, 'meshes': info, 'textures': sorted({h['set'] for h in info.values() if h.get('set')}), 'colliders': s.sol}
        if s.hin: e['hinges'] = s.hin
        if s.li: e['lights'] = s.li
        e['tags'] = s.tags; e['attributes'] = {**({'Kind': s.kind} if s.kind else {}), **s.attrs}
        for q in e['textures']: d['sets'][q] = {k: 'tex/' + f for k in 'CNRM' for f in (f'{q}_{k}.jpg', f'{q}_{k}.png') if os.path.exists(f'{TEX}/{f}')}
        d['models'] = [m for m in d['models'] if m['name'] != s.name] + [e]; d['models'].sort(key=lambda m: (m['group'], m['name'])); save_book(d); print('wrote %-22s %5d tris  %s  %s' % (s.name, tot, 'x'.join('%.2f' % x for x in hi - lo), {k: v['triangles'] for k, v in info.items()}), flush=True); return e
