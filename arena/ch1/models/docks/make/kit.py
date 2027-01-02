# Blender side of the dock models: shapes, UV charts in studs, hidden faces, packing, buffers for paint.py, FBX files.
# Every number is a Roblox stud: x, y up, z. Vehicles look along -z, wall things have the wall at -z and look to +z.
# In Blender a point is (x, -z, y). Only the FBX is turned by 180 degrees, because Roblox makes (-x, z, y) out of Blender's (x, y, z).
import bpy, bmesh, math, os, sys, json, logging, shutil
HERE = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, HERE)
import base
from base import OUT, WORK, TEX, np
import fastlib as fl
from mathutils import Vector, Matrix
logging.disable(logging.CRITICAL)
P = lambda x, y, z: Vector((x, -z, y))
RX = lambda a: Matrix.Rotation(math.radians(a), 3, 'X')
RY = lambda a: Matrix.Rotation(math.radians(a), 3, 'Y')
RZ = lambda a: Matrix.Rotation(math.radians(a), 3, 'Z')
ID3 = Matrix.Identity(3)
CONV = Matrix(((1, 0, 0), (0, 0, -1), (0, 1, 0)))
MATS = []  # names of all surfaces, the number of a surface is its place in here


def matno(n):
    if n not in MATS: MATS.append(n)
    return MATS.index(n)


def reset():
    bpy.ops.wm.read_factory_settings(use_empty=True); s = bpy.context.scene
    s.render.engine = 'CYCLES'; s.render.threads_mode = 'FIXED'; s.render.threads = 2; s.cycles.device = 'CPU'


class Shape:
    """collects parts and becomes one mesh. Every part brings its own UV chart in studs (u = along the part, so wood grain and brushed steel run the right way)"""
    def __init__(s): s.v = []; s.f = []; s.m = []; s.sm = []; s.uv = []; s.ch = []; s.k = []; s.n = 0; s.tags = {}; s.cn = {}   # cn: face number -> normals of its corners, for sheets cut out of a smooth surface

    def chart(s, tag=None):
        if tag is not None and tag in s.tags: return s.tags[tag]
        s.n += 1
        if tag is not None: s.tags[tag] = s.n
        return s.n

    def add(s, v, f, mat, smooth=True, uv=None, k=1.0, tag=None, chart=None):
        """uv = one list of (u, v) per face, or None: then the face is unwrapped later by angle. k = share of pixels. tag: parts with the same tag share one chart"""
        n = len(s.v); s.v += [tuple(p) for p in v]; c = chart if chart is not None else s.chart(tag) if uv is not None else 0
        for i, q in enumerate(f):
            s.f.append(tuple(n + j for j in q)); s.m.append(mat); s.sm.append(smooth); s.ch.append(c); s.k.append(k)
            s.uv.append([(a * k, b * k) for a, b in uv[i]] if uv is not None else [(0., 0.)] * len(q))
        return s

    def box(s, at, size, mat, bev=0, rot=None, skip='', k=1.0, tag=None, grain=None, smooth=True):
        """at = middle. skip = sides to leave out of 'xXyYzZ' (small letter = minus side). grain = axis the picture runs along (else the longest)"""
        bm = bmesh.new(); bmesh.ops.create_cube(bm, size=1)
        for v in bm.verts: v.co = Vector((v.co.x * size[0], v.co.y * size[1], v.co.z * size[2]))
        if bev: bmesh.ops.bevel(bm, geom=bm.edges[:], offset=min(bev, min(size) * .45), segments=1, affect='EDGES', profile=.5, clamp_overlap=True)
        bm.normal_update()
        if skip:
            d = [f for f in bm.faces for ch in skip if f.normal['xyz'.index(ch.lower())] * (1 if ch.isupper() else -1) > .99]
            bmesh.ops.delete(bm, geom=list(set(d)), context='FACES')
        bm.verts.index_update(); a = 'xyz'.index(grain) if grain else max(range(3), key=lambda i: size[i])
        b, c = [i for i in range(3) if i != a]; la, lb, lc = size[a], size[b], size[c]; uv = []; faces = []
        if lb < lc: b, c, lb, lc = c, b, lc, lb
        for f in bm.faces:
            w = f.normal; i = max(range(3), key=lambda i: abs(w[i]) + (.01 if i == c else 0)); up = w[i] > 0; q = []
            for v in f.verts:
                p = v.co
                if i == c: q.append((p[a], p[b]) if up else (p[a], lb / 2 + lc + lb / 2 - p[b]))
                elif i == b: q.append((p[a], lb / 2 + lc / 2 - p[c]) if up else (p[a], -lb / 2 - lc / 2 + p[c]))
                else: q.append((la / 2 + lc / 2 - p[c], p[b]) if up else (-la / 2 - lc / 2 + p[c], p[b]))
            uv.append(q); faces.append([v.index for v in f.verts])
        R = rot or ID3; o = Vector(at); s.add([o + R @ v.co for v in bm.verts], faces, mat, smooth, uv, k, tag); bm.free(); return s

    def lathe(s, at, prof, mat, n=16, axis='y', rot=None, k=1.0, tag=None, a0=0., a1=360., turn=0.):
        """prof = [(radius, height)...] from one end to the other. a0..a1 = only a part of the circle. Flat rings get a round chart, the rest a strip"""
        R = {'y': ID3, 'z': RX(90), 'x': RZ(-90)}[axis]; R = (rot @ R) if rot else R; o = Vector(at); full = abs(a1 - a0 - 360) < 1e-6; m = n if full else n + 1
        ang = [math.radians(a0 + turn + (a1 - a0) * i / n) for i in range(m)]; v = []; idx = []
        for r, h in prof:
            if r < 1e-5: idx.append([len(v)] * m); v.append((0, h, 0))
            else: idx.append(list(range(len(v), len(v) + m))); v += [(r * math.cos(t), h, r * math.sin(t)) for t in ang]
        V = [o + R @ Vector(p) for p in v]; rm = max(r for r, h in prof); L = 0; base_ = len(s.v); s.v += [tuple(p) for p in V]; c = [None, None]; last = None
        for q in range(len(prof) - 1):
            (r0, h0), (r1, h1) = prof[q], prof[q + 1]; d = math.hypot(r1 - r0, h1 - h0); flat = abs(r1 - r0) > abs(h1 - h0) * 1.2; kind = ('f', r1 > r0) if flat else 's'
            if kind != last: c = s.chart(None if tag is None else (tag, q)); last = kind; rr = max(r0, r1) if not flat else 0; L = 0
            for i in range(n):
                j = (i + 1) % m; quad = [idx[q][i], idx[q + 1][i], idx[q + 1][j], idx[q][j]]
                if flat: u = [(r0 * math.cos(ang[i]), r0 * math.sin(ang[i])), (r1 * math.cos(ang[i]), r1 * math.sin(ang[i])), (r1 * math.cos(ang[j]), r1 * math.sin(ang[j])), (r0 * math.cos(ang[j]), r0 * math.sin(ang[j]))]
                else: w = math.radians(a1 - a0) / n * rr; u = [(i * w, L), (i * w, L + d), ((i + 1) * w, L + d), ((i + 1) * w, L)]
                keep = [x for x in range(4) if quad[x] not in quad[:x]]
                if len(keep) < 3: continue
                s.f.append(tuple(base_ + quad[x] for x in keep)); s.uv.append([(u[x][0] * k, u[x][1] * k) for x in keep]); s.m.append(mat); s.sm.append(True); s.ch.append(c); s.k.append(k)
            L += d
        return s

    def cyl(s, at, r, h, mat, axis='y', n=12, r2=None, bev=0, caps=True, rot=None, k=1.0, tag=None, turn=0.):
        r2 = r if r2 is None else r2; a, b = -h / 2, h / 2; p = [(r, a), (r2, b)] if not bev else [(r - bev, a), (r, a + bev), (r2, b - bev), (r2 - bev, b)]
        if caps in (True, 'a'): p = [(0, a)] + p
        if caps in (True, 'b'): p = p + [(0, b)]
        return s.lathe(at, p, mat, n, axis, rot, k, tag, turn=turn)

    def tube(s, pts, r, mat, n=6, closed=False, caps=True, k=1.0, tag=None, flat=None, turn=.5):
        """bar along points, round or (flat = (width, height)) square"""
        p = [Vector(q) for q in pts]; N = len(p); v = []; up = None; ring = [2 * math.pi * (j + turn) / n for j in range(n)]
        if flat: n = 4; ring = None
        for i in range(N):
            a = p[i - 1] if (i or closed) else p[i]; b = p[(i + 1) % N] if (i < N - 1 or closed) else p[i]
            d1 = p[i] - a; d2 = b - p[i]; d1 = d1.normalized() if d1.length > 1e-6 else d2.normalized(); d2 = d2.normalized() if d2.length > 1e-6 else d1; t = (d1 + d2).normalized()
            if up is None: up = Vector((0, 1, 0)) if abs(t.y) < .9 else Vector((0, 0, 1)); x = t.cross(up)
            else: x = x - t * x.dot(t); x = x if x.length > .3 else t.cross(up)   # the frame is carried along, also around corners of 90 degrees
            x = x.normalized(); up = x.cross(t).normalized(); k_ = 1 / max(.45, math.sqrt(max(0, 1 + d1.dot(d2)) / 2)); bend = d2 - d1; bend = bend.normalized() if bend.length > 1e-5 else Vector()
            rr = r[i] if isinstance(r, (list, tuple)) else r
            for j in range(n):
                o = (x * flat[0] / 2 * (1 if j in (0, 3) else -1) + up * flat[1] / 2 * (1 if j < 2 else -1)) if flat else (x * math.cos(ring[j]) + up * math.sin(ring[j])) * rr
                o += bend * o.dot(bend) * (k_ - 1); v.append(p[i] + o)
        L = [0]
        for i in range(N if closed else N - 1): L.append(L[-1] + (p[(i + 1) % N] - p[i]).length)
        w = [0]
        for j in range(n): w.append(w[-1] + (v[(j + 1) % n] - v[j]).length)
        f = []; uv = []
        for i in range(N if closed else N - 1):
            a, b = i * n, ((i + 1) % N) * n
            for j in range(n): f.append((a + j, b + j, b + (j + 1) % n, a + (j + 1) % n)); uv.append([(L[i], w[j]), (L[i + 1], w[j]), (L[i + 1], w[j + 1]), (L[i], w[j + 1])])
        c = s.chart(tag)
        if caps and not closed:
            for e, sg in ((0, -1), (N - 1, 1)):
                q = tuple(range(e * n, e * n + n)); q = q if sg < 0 else q[::-1]; rr = (r[e] if isinstance(r, (list, tuple)) else r) or .1
                f.append(q); uv.append([((L[-1] + rr * 1.2 if sg > 0 else -rr * 1.2) + rr * math.cos(6.2832 * i / n), rr * math.sin(6.2832 * i / n)) for i in range(n)])
        if L[-1] * k > 9: s.n -= 1 if tag is None else 0; return s.cut(v, f, mat, True, uv, k, tag)
        return s.add(v, f, mat, True, uv, k, chart=c)

    def prism(s, poly, z0, z1, mat, at=(0, 0, 0), rot=None, plane='xy', k=1.0, tag=None, caps='zZ', side=True, smooth=True):
        """flat outline pushed out from z0 to z1. plane xy: outline (x, y), out along z. zy: outline (z, y), out along x. xz: outline (x, z), out along y"""
        ar = sum(a[0] * b[1] - b[0] * a[1] for a, b in zip(poly, poly[1:] + poly[:1])); poly = list(poly) if ar > 0 else list(poly)[::-1]; n = len(poly); lo, hi = min(z0, z1), max(z0, z1)
        pt = {'xy': lambda a, b, c: (a, b, c), 'zy': lambda a, b, c: (c, b, a), 'xz': lambda a, b, c: (a, c, b)}[plane]; flip = plane != 'xy'
        v = [pt(a, b, lo) for a, b in poly] + [pt(a, b, hi) for a, b in poly]; R = rot or ID3; o = Vector(at); v = [o + R @ Vector(p) for p in v]; f = []; uv = []; w = [0]
        for a, b in zip(poly, poly[1:] + poly[:1]): w.append(w[-1] + math.hypot(b[0] - a[0], b[1] - a[1]))
        if side:
            for i in range(n): f.append((i, (i + 1) % n, n + (i + 1) % n, n + i)); uv.append([(w[i], lo), (w[i + 1], lo), (w[i + 1], hi), (w[i], hi)])
            if flip: f = [q[::-1] for q in f]; uv = [q[::-1] for q in uv]
            s.add(v, f, mat, smooth, uv, k, None if tag is None else (tag, 's'))
        for z, i0, q in (('z', 0, list(range(n))[::-1]), ('Z', n, list(range(n)))):
            if z in caps:
                if flip: q = q[::-1]
                s.add(v[i0:i0 + n], [q], mat, smooth, [[poly[i] for i in q]], k, None if tag is None else (tag, z))
        return s

    def grid(s, fn, nu, nv, mat, back=False, k=1.0, tag=None, smooth=True, size=None):
        """sheet: fn(u, v) gives the point, u and v 0 to 1. back: 2nd layer that looks the other way"""
        v = [Vector(fn(i / nu, j / nv)) for j in range(nv + 1) for i in range(nu + 1)]; w = nu + 1; f = []; uv = []
        mid = nv // 2 * w; U = [0]; V = [0]
        for i in range(nu): U.append(U[-1] + (v[mid + i + 1] - v[mid + i]).length)
        for j in range(nv): V.append(V[-1] + (v[(j + 1) * w + nu // 2] - v[j * w + nu // 2]).length)
        for j in range(nv):
            for i in range(nu): f.append((j * w + i, j * w + i + 1, (j + 1) * w + i + 1, (j + 1) * w + i)); uv.append([(U[i], V[j]), (U[i + 1], V[j]), (U[i + 1], V[j + 1]), (U[i], V[j + 1])])
        s.add(v, f, mat, smooth, uv, k, tag)
        if back: # a hair behind the first, so that they never fight
            n = [Vector() for _ in v]
            for q in f: m = (v[q[1]] - v[q[0]]).cross(v[q[2]] - v[q[0]]); [n.__setitem__(i, n[i] + m) for i in q]
            s.add([p - m.normalized() * .006 for p, m in zip(v, n)], [q[::-1] for q in f], mat, smooth, [q[::-1] for q in uv], k, None if tag is None else (tag, 'b'))
        return s

    def sheet(s, pts, mat, uv=None, k=1.0, tag=None, smooth=False, look=None):
        """one flat face. look = direction it has to face"""
        q = [Vector(p) for p in pts]
        if look is not None and (q[1] - q[0]).cross(q[2] - q[0]).dot(Vector(look)) < 0: q = q[::-1]; uv = uv[::-1] if uv else uv
        x = (q[1] - q[0]).normalized(); n = x.cross(q[2] - q[0]).normalized(); y = n.cross(x)
        return s.add(q, [tuple(range(len(q)))], mat, smooth, [uv or [((p - q[0]).dot(x), (p - q[0]).dot(y)) for p in q]], k, tag)

    def loft(s, rings, mat, closed=True, caps=(True, True), k=1.0, tag=None, smooth=True, capmat=None):
        """skin over rings of points (all with the same number). It finds its direction itself: outwards. caps: first and last ring get a lid"""
        n = len(rings[0]); v = [Vector(p) for r in rings for p in r]; m = len(rings); C = [sum((Vector(p) for p in r), Vector()) / n for r in rings]; f = []; uv = []; w = [[0.] for _ in rings]
        for i, r in enumerate(rings):
            for j in range(n): w[i].append(w[i][-1] + (Vector(r[(j + 1) % n]) - Vector(r[j])).length)
        big = max(x[-1] for x in w) or 1; U = [sum(x[j] for x in w) / m for j in range(n + 1)]; L = [0.]
        for a, b in zip(rings, rings[1:]): L.append(L[-1] + sum((Vector(q) - Vector(p)).length for p, q in zip(a, b)) / n)
        for i in range(m - 1):
            for j in range(n if closed else n - 1): f.append((i * n + j, i * n + (j + 1) % n, (i + 1) * n + (j + 1) % n, (i + 1) * n + j)); uv.append([(U[j], L[i]), (U[j + 1], L[i]), (U[j + 1], L[i + 1]), (U[j], L[i + 1])])
        vote = 0
        for q in f: c = sum((v[x] for x in q), Vector()) / 4; i = q[0] // n; vote += (v[q[1]] - v[q[0]]).cross(v[q[2]] - v[q[0]]).dot(c - (C[i] + C[i + 1]) / 2)
        if vote < 0: f = [q[::-1] for q in f]; uv = [q[::-1] for q in uv]
        s.add(v, f, mat, smooth, uv, k, None if tag is None else (tag, 's'))
        for e, on in ((0, caps[0]), (m - 1, caps[1])):
            if on: s.sheet(rings[e], capmat or mat, k=k, tag=None if tag is None else (tag, e), look=C[e] - C[1 if e == 0 else m - 2])
        return s

    def panel(s, outline, fn, mat, out, holes=(), lines=(), pts=(), uv=None, k=1.0, tag=None, inside=0., smooth=True, chart=None):
        """a sheet cut out of a smooth surface. fn(a, b) = point, outline / holes / lines (bends) in the flat numbers (a, b), out = direction it looks to (vector or function of the point).
        inside = moved against out by so much. Gives back the border of the outline and of every hole as [(a, b)...] in order, for the edges (see rim)"""
        from mathutils.geometry import delaunay_2d_cdt; V_ = []; E_ = []
        def loop(q, closed):
            i0 = len(V_); V_.extend(Vector(p[:2]) for p in q); n = len(q); E_.extend((i0 + i, i0 + (i + 1) % n) for i in range(n if closed else n - 1))
        loop(outline, True); [loop(h, True) for h in holes]; [loop(l, False) for l in lines]; V_.extend(Vector(p) for p in pts)
        vs, _, fs, *_ = delaunay_2d_cdt(V_, E_, [], 0, 1e-5); C = lambda f: sum((vs[i] for i in f), Vector((0, 0))) / len(f); keep = [f for f in fs if inpoly(C(f), outline) and not any(inpoly(C(f), h) for h in holes)]
        at = lambda a, b: onsurf(fn, out, a, b, inside)
        used = sorted({i for f in keep for i in f}); no = {}; pos = []; nor = []
        for j, i in enumerate(used): p, n = at(*vs[i]); no[i] = j; pos.append(p); nor.append(n)
        F = []; U = []; uv = uv or (lambda a, b: (a, b))
        for f in keep:
            q = [no[i] for i in f]; g = (pos[q[1]] - pos[q[0]]).cross(pos[q[2]] - pos[q[0]])
            if g.length < 1e-9: continue
            if g.dot(nor[q[0]] + nor[q[1]] + nor[q[2]]) < 0: q = q[::-1]; f = f[::-1]
            F.append(q); U.append([uv(*vs[i]) for i in f])
        n0 = len(s.f); s.add(pos, F, mat, smooth, U, k, tag, chart)
        if smooth:
            for i, q in enumerate(F): s.cn[n0 + i] = [nor[j] for j in q]
        cnt = {}
        for f in keep:
            for a, b in zip(f, f[1:] + f[:1]): cnt[(a, b)] = 1
        nxt = {a: b for a, b in cnt if (b, a) not in cnt}; loops = []
        while nxt:
            a = next(iter(nxt)); l = [a]; b = nxt.pop(a)
            while b != a and b in nxt: l.append(b); b = nxt.pop(b)
            loops.append([tuple(vs[i]) for i in l])
        def order(L): return min(loops, key=lambda l: min((Vector(l[0]) - Vector(p)).length for p in dense(L))) if loops else []
        return [order(outline)] + [order(h) for h in holes]

    def rim(s, loop, f0, f1, mat, look='in', k=1.0, tag=None, smooth=False, closed=True):
        """edge strip between two sheets along a border: f0, f1 give the points of both sides. look: 'in' = to the middle of the loop (edge of a hole), 'out' = away from it, or a direction"""
        n = len(loop); A = [Vector(f0(*p)) for p in loop]; B = [Vector(f1(*p)) for p in loop]; w = [0]; mid = sum(A, Vector()) / n; f = []; uv = []; vote = 0
        for i in range(n): w.append(w[-1] + (A[(i + 1) % n] - A[i]).length)
        for i in range(n if closed else n - 1):
            j = (i + 1) % n; d0, d1 = (B[i] - A[i]).length, (B[j] - A[j]).length; f.append((i, j, n + j, n + i)); uv.append([(w[i], 0), (w[i + 1], 0), (w[i + 1], d1), (w[i], d0)]); vote += (A[j] - A[i]).cross(B[i] - A[i]).dot(mid - (A[i] + A[j]) / 2 if isinstance(look, str) else Vector(look))
        if (vote > 0) != (look != 'out'): f = [q[::-1] for q in f]; uv = [q[::-1] for q in uv]
        return s.cut(A + B, f, mat, smooth, uv, k, tag)

    def cut(s, v, f, mat, smooth, uv, k, tag=None, most=8.):
        """long strip: several charts, so that it fits into the picture"""
        part = [int(min(p[0] for p in u) * k / most) for u in uv]
        if max(part) == 0: return s.add(v, f, mat, smooth, uv, k, tag)
        base_ = len(s.v); s.v += [tuple(p) for p in v]; c = {}
        for q, u, i in zip(f, uv, part): s.f.append(tuple(base_ + j for j in q)); s.uv.append([(a * k, b * k) for a, b in u]); s.m.append(mat); s.sm.append(smooth); s.ch.append(c.setdefault(i, None) or c.__setitem__(i, s.chart(None if tag is None else (tag, i))) or c[i]); s.k.append(k)
        return s

    def join(s, o, at=(0, 0, 0), rot=None, scale=1, share=False, mirror=False):
        """other shape put at a place. share: uses the same piece of the picture as the last time this shape was joined"""
        R = rot or ID3; a = Vector(at); base_ = len(s.v); s.v += [tuple(a + R @ (Vector((-p[0] if mirror else p[0], p[1], p[2])) * scale)) for p in o.v]; m = {}
        for i, q in enumerate(o.f):
            c = o.ch[i]
            if c: c = m.setdefault(c, None) or m.__setitem__(c, s.chart((id(o), c) if share else None)) or m[c]
            q = tuple(base_ + j for j in q); u = [(a_ * scale, b_ * scale) for a_, b_ in o.uv[i]]
            if mirror: q = q[::-1]; u = u[::-1]
            if i in o.cn: l = [R @ Vector((-w.x if mirror else w.x, w.y, w.z)) for w in o.cn[i]]; s.cn[len(s.f)] = l[::-1] if mirror else l
            s.f.append(q); s.uv.append(u); s.m.append(o.m[i]); s.sm.append(o.sm[i]); s.ch.append(c); s.k.append(o.k[i])
        return s

    def obj(s, name, angle=38, wn=True, weld=0):
        """mesh object with layers UVMap (charts lie side by side, in studs), L (the same, never moved) and the face numbers chart, surf"""
        me = bpy.data.meshes.new(name); me.from_pydata([P(*p) for p in s.v], [], s.f); me.update(); o = bpy.data.objects.new(name, me); bpy.context.scene.collection.objects.link(o)
        n = len(s.f); a = np.array([matno(m) for m in s.m], np.int32); me.attributes.new('surf', 'INT', 'FACE').data.foreach_set('value', a); me.attributes.new('chart', 'INT', 'FACE').data.foreach_set('value', np.array(s.ch, np.int32)); me.attributes.new('px', 'FLOAT', 'FACE').data.foreach_set('value', np.array(s.k, np.float32))
        me.polygons.foreach_set('use_smooth', s.sm); u = np.array([p for q in s.uv for p in q], np.float32).reshape(-1, 2); ch = np.repeat(np.array(s.ch), [len(q) for q in s.f]); L = me.uv_layers.new(name='UVMap'); x = 0.; w = u.copy()
        for c in range(1, s.n + 1):
            i = np.nonzero(ch == c)[0]
            if len(i): lo = u[i].min(0); w[i] = u[i] - lo + [x, 0]; x += float(np.ptp(u[i, 0])) + .5
        L.data.foreach_set('uv', w.ravel()); me.uv_layers.new(name='L').data.foreach_set('uv', u.ravel()); me.uv_layers.active_index = 0; o['wide'] = x
        if weld: bm = bmesh.new(); bm.from_mesh(me); bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=weld); bm.to_mesh(me); bm.free(); assert len(me.polygons) == n, (name, 'faces got lost', n, len(me.polygons))
        me.set_sharp_from_angle(angle=math.radians(angle))
        if wn: o.modifiers.new('wn', 'WEIGHTED_NORMAL').keep_sharp = True; apply(o); me = o.data
        if s.cn:
            q = np.empty(len(me.loops) * 3, np.float32); me.corner_normals.foreach_get('vector', q); q = q.reshape(-1, 3)
            for i, l in s.cn.items():
                a = me.polygons[i].loop_start
                for j, w in enumerate(l): q[a + j] = P(*w)
            me.normals_split_custom_set([tuple(v) for v in q])
        return o


def onsurf(fn, out, a, b, inside=0.):
    """point and normal of a smooth surface fn(a, b), moved against the normal by inside"""
    e = 1e-3; q = [Vector(fn(a + e, b)), Vector(fn(a - e, b)), Vector(fn(a, b + e)), Vector(fn(a, b - e))]; n = (q[0] - q[1]).cross(q[2] - q[3]).normalized(); p = Vector(fn(a, b)); o = Vector(out(p) if callable(out) else out); n = n if n.dot(o) > 0 else -n; return p - n * inside, n


def offset(fn, out, d): return lambda a, b: onsurf(fn, out, a, b, d)[0]


def inpoly(p, poly):
    x, y = p[0], p[1]; r = False; j = len(poly) - 1
    for i in range(len(poly)):
        (a, b), (c, d) = poly[i][:2], poly[j][:2]
        if (b > y) != (d > y) and x < (c - a) * (y - b) / (d - b) + a: r = not r
        j = i
    return r


def dense(L, m=6): return [tuple(Vector(a[:2]).lerp(Vector(b[:2]), i / m)) for a, b in zip(L, list(L[1:]) + [L[0]]) for i in range(m)]


def rounded(x0, y0, x1, y1, r=.1, n=2):
    """rectangle with round corners as outline"""
    r = (r,) * 4 if np.isscalar(r) else r; o = []
    for (x, y, a), q in zip(((x1, y0, -90), (x1, y1, 0), (x0, y1, 90), (x0, y0, 180)), r):
        cx, cy = x + (-q if x == x1 else q), y + (q if y == y0 else -q)
        o += [(x, y)] if q <= 0 else [(cx + q * math.cos(math.radians(a + 90 * i / n)), cy + q * math.sin(math.radians(a + 90 * i / n))) for i in range(n + 1)]
    return o


def shrink(poly, d):
    """outline moved inwards by d (minus: outwards)"""
    p = [Vector(q) for q in poly]; ar = sum(a.x * b.y - b.x * a.y for a, b in zip(p, p[1:] + p[:1])); sg = -1 if ar > 0 else 1; o = []
    for i in range(len(p)):
        a, b, c = p[i - 1], p[i], p[(i + 1) % len(p)]; n1 = Vector(((b - a).y, -(b - a).x)).normalized() * sg; n2 = Vector(((c - b).y, -(c - b).x)).normalized() * sg; k = n1 + n2; o.append(tuple(b + k / max(.35, k.dot(n1)) * d))
    return o


# ---------------------------------------------------------------- objects
def activate(*obs):
    if bpy.context.object and bpy.context.object.mode != 'OBJECT': bpy.ops.object.mode_set(mode='OBJECT')
    bpy.ops.object.select_all(action='DESELECT')
    for o in obs: o.select_set(True)
    bpy.context.view_layer.objects.active = obs[0]


def apply(o):
    activate(o)
    for m in list(o.modifiers): bpy.ops.object.modifier_apply(modifier=m.name)


def tris(o): o.data.calc_loop_triangles(); return len(o.data.loop_triangles)


def dup(o, n):
    c = o.copy(); c.data = o.data.copy(); bpy.context.scene.collection.objects.link(c); c.name = n; c.data.name = n; return c


def place(x=0, y=0, z=0, rot=None, scale=1):
    R = (CONV @ (rot or ID3) @ CONV.inverted()).to_4x4(); return Matrix.Translation(P(x, y, z)) @ R @ Matrix.Scale(scale, 4)


def moved(o, n, x=0, y=0, z=0, rot=None, scale=1): c = dup(o, n); c.data.transform(place(x, y, z, rot, scale)); return c


def flipped(o, n):
    """the other side: mirrored in x, uses the same piece of the picture"""
    c = dup(o, n); nr = corner(o); c.data.transform(Matrix.Scale(-1, 4, (1, 0, 0))); bm = bmesh.new(); bm.from_mesh(c.data); bmesh.ops.reverse_faces(bm, faces=bm.faces); bm.to_mesh(c.data); bm.free(); q = []
    for p, r in zip(c.data.polygons, o.data.polygons):
        k = {o.data.loops[l].vertex_index: nr[l] for l in r.loop_indices}
        for l in p.loop_indices: v = k[c.data.loops[l].vertex_index]; q.append((-v[0], v[1], v[2]))
    c.data.normals_split_custom_set(q); return c


def corner(o): q = np.empty(len(o.data.loops) * 3, np.float32); o.data.corner_normals.foreach_get('vector', q); return q.reshape(-1, 3)


def join(obs, name):
    activate(*obs)
    if len(obs) > 1: bpy.ops.object.join()
    o = bpy.context.view_layer.objects.active; o.name = name; o.data.name = name; return o


def arrays(o):
    """corners of all triangles in studs (Roblox axes): pos, normal, uv, L, face numbers"""
    me = o.data; me.calc_loop_triangles(); T = len(me.loop_triangles); t = np.empty(T * 3, np.int32); me.loop_triangles.foreach_get('loops', t); pf = np.empty(T, np.int32); me.loop_triangles.foreach_get('polygon_index', pf)
    lv = np.empty(len(me.loops), np.int32); me.loops.foreach_get('vertex_index', lv); v = np.empty(len(me.vertices) * 3, np.float64); me.vertices.foreach_get('co', v); v = v.reshape(-1, 3); n = np.empty(len(me.loops) * 3, np.float32); me.corner_normals.foreach_get('vector', n); n = n.reshape(-1, 3)
    M = np.array(o.matrix_world); v = v @ M[:3, :3].T + M[:3, 3]; turn = lambda a: np.stack([a[..., 0], a[..., 2], -a[..., 1]], -1); uv = {}
    for l in me.uv_layers: a = np.empty(len(me.loops) * 2, np.float32); l.data.foreach_get('uv', a); uv[l.name] = a.reshape(-1, 2)[t].reshape(T, 3, 2)
    g = {}
    for k in ('surf', 'chart'):
        a = np.zeros(len(me.polygons), np.int32)
        if k in me.attributes: me.attributes[k].data.foreach_get('value', a)
        g[k] = a[pf]
    return dict(pos=turn(v[lv[t]]).reshape(T, 3, 3), nrm=turn(n[t]).reshape(T, 3, 3), uv=uv, face=pf, **g)


def dirs(n, down=True):
    i = np.arange(n) + .5; y = 1 - 2 * i / n; r = np.sqrt(1 - y * y); a = i * 2.399963; d = np.stack([r * np.cos(a), y, r * np.sin(a)], 1); return d if down else d[d[:, 1] > -.12]


def drop(o, bad):
    """takes faces away, the light on the others stays"""
    nr = corner(o); keep = [i for p in o.data.polygons if not bad[p.index] for i in p.loop_indices]; bm = bmesh.new(); bm.from_mesh(o.data); bm.faces.ensure_lookup_table(); bmesh.ops.delete(bm, geom=[bm.faces[i] for i in np.nonzero(bad)[0]], context='FACES'); bm.to_mesh(o.data); bm.free(); assert len(o.data.loops) == len(keep); o.data.normals_split_custom_set([tuple(nr[i]) for i in keep]); return o


def cull(o, others=(), down=False, n=90, res=640, show=True):
    """throws away faces nobody can see from outside. others = things that stand in the way (they stay whole). down: can be seen from below"""
    a = arrays(o); pos = a['pos']; T = len(pos); allp = np.concatenate([pos] + [arrays(q)['pos'] for q in others]); lo, hi = allp.reshape(-1, 3).min(0), allp.reshape(-1, 3).max(0); mid = (lo + hi) / 2; rad = np.linalg.norm(hi - lo) / 2 + .01; seen = np.zeros(T, bool)
    w = np.array([[1, 1, 1], [4, 1, 1], [1, 4, 1], [1, 1, 4], [9, 9, 1], [9, 1, 9], [1, 9, 9], [28, 1, 1], [1, 28, 1], [1, 1, 28]], float); w /= w.sum(1, keepdims=True); pts = np.einsum('sk,tkc->tsc', w, pos); nn = np.cross(pos[:, 1] - pos[:, 0], pos[:, 2] - pos[:, 0]); nn /= np.maximum(np.linalg.norm(nn, axis=1), 1e-12)[:, None]
    for d in dirs(n, down):
        x = np.cross([0, 1, 0], d); x /= np.linalg.norm(x); y = np.cross(d, x); s = res / 2 / rad; q = lambda p: np.stack([(p - mid) @ x * s + res / 2, res / 2 - (p - mid) @ y * s], -1); z = lambda p: (p - mid) @ d + 3 * rad
        r = fl.raster(res, res, q(allp), z(allp)); px = q(pts); i = np.clip(px[..., 0].astype(int), 0, res - 1); j = np.clip(px[..., 1].astype(int), 0, res - 1); c = nn @ d
        tol = .02 + 1.5 / s * np.sqrt(np.maximum(0, 1 - c * c)) / np.maximum(c, .05); seen |= (c > .02) & (z(pts) >= r['zb'][j, i] - tol[:, None]).any(1)
    bad = np.ones(len(o.data.polygons), bool); np.logical_and.at(bad, a['face'], ~seen); t0 = tris(o)
    if bad.any(): drop(o, bad)
    if show: print('cull', o.name, t0, '->', tris(o), flush=True)
    return o


# ---------------------------------------------------------------- UV and buffers
def smart(o, angle=50):
    """faces without a chart are unwrapped by angle, then brought to stud size and set beside the others"""
    me = o.data; ch = np.empty(len(me.polygons), np.int32); me.attributes['chart'].data.foreach_get('value', ch); bad = ch == 0
    if not bad.any(): return
    activate(o); me.uv_layers.active_index = 0; bpy.ops.object.mode_set(mode='EDIT'); bpy.ops.mesh.select_mode(type='FACE'); bpy.ops.object.mode_set(mode='OBJECT'); me.polygons.foreach_set('select', bad); bpy.ops.object.mode_set(mode='EDIT')
    bpy.ops.uv.smart_project(angle_limit=math.radians(angle), island_margin=.01, area_weight=0, correct_aspect=False, scale_to_bounds=False); bpy.ops.object.mode_set(mode='OBJECT')
    a = arrays(o); i = bad[a['face']]; p = a['pos'][i]; u = a['uv']['UVMap'][i]; A = np.linalg.norm(np.cross(p[:, 1] - p[:, 0], p[:, 2] - p[:, 0]), axis=1).sum(); e, f = u[:, 1] - u[:, 0], u[:, 2] - u[:, 0]; B = np.abs(e[:, 0] * f[:, 1] - e[:, 1] * f[:, 0]).sum(); k = math.sqrt(A / max(B, 1e-9))
    uv = np.empty(len(me.loops) * 2, np.float32); me.uv_layers[0].data.foreach_get('uv', uv); uv = uv.reshape(-1, 2); start = np.empty(len(me.polygons), np.int32); tot = start.copy(); me.polygons.foreach_get('loop_start', start); me.polygons.foreach_get('loop_total', tot); lp = np.repeat(bad, tot)
    px = np.empty(len(me.polygons), np.float32); me.attributes['px'].data.foreach_get('value', px); order = np.argsort(start); lp = np.zeros(len(uv), bool); kk = np.ones(len(uv), np.float32)
    for q in np.nonzero(bad)[0]: lp[start[q]:start[q] + tot[q]] = True; kk[start[q]:start[q] + tot[q]] = px[q]
    uv[lp] = uv[lp] * k * kk[lp][:, None] + [o.get('wide', 0) + 1, 0]; me.uv_layers[0].data.foreach_set('uv', uv.ravel()); o['wide'] = float(uv[:, 0].max()) + 1


def pack(obs, size=1024, margin=3, weights=None, fit=()):
    """one square for all. weights = {name: factor}. fit = [(object, chart, other object, its chart)]: a door skin lies in the hole of its wall (both charts were drawn in the same numbers);
    the hole is kept free by a face with the surface '_hole' that disappears afterwards. Returns pixels per stud"""
    late = {(o.name, c) for o, c, r, rc in fit}; P_ = []; own = []; chs = {}
    for o in obs:
        smart(o); a = arrays(o); chs[o.name] = c_ = np.empty(len(o.data.polygons), np.int32); o.data.attributes['chart'].data.foreach_get('value', c_); u = a['uv']['UVMap'].astype(float) * (weights or {}).get(o.name, 1)
        for c in np.unique(a['chart']):
            if (o.name, c) not in late: P_.append(u[a['chart'] == c]); own.append((o, int(c)))
    k, at = fl.pack(P_, size, margin); by = {}
    for (o, c), t in zip(own, at): by.setdefault(o.name, {})[c] = t
    for o in obs:
        me = o.data; U = np.empty(len(me.loops) * 2, np.float32); me.uv_layers[0].data.foreach_get('uv', U); U = U.reshape(-1, 2).astype(float) * (weights or {}).get(o.name, 1); lc = np.empty(len(U), np.int32)
        for p in me.polygons: lc[p.loop_start:p.loop_start + p.loop_total] = chs[o.name][p.index]
        for c, (q, x, y) in by.get(o.name, {}).items(): i = lc == c; p = U[i]; p = p if q == 0 else np.stack([-p[:, 1], p[:, 0]], 1) if q == 1 else -p if q == 2 else np.stack([p[:, 1], -p[:, 0]], 1); U[i] = (p * k + [x, y]) / size
        U[:, 1] = 1 - U[:, 1]; me.uv_layers[0].data.foreach_set('uv', U.astype(np.float32).ravel())
    for o, c, r, rc in fit:
        A = arrays(r); i = np.nonzero(A['chart'] == rc)[0]; La, Ua = A['uv']['L'][i].reshape(-1, 2), A['uv']['UVMap'][i].reshape(-1, 2); M, *_ = np.linalg.lstsq(np.c_[La, np.ones(len(La))], Ua, rcond=None); me = o.data; L = np.empty(len(me.loops) * 2, np.float32); me.uv_layers['L'].data.foreach_get('uv', L); L = L.reshape(-1, 2); U = np.empty(len(me.loops) * 2, np.float32); me.uv_layers['UVMap'].data.foreach_get('uv', U); U = U.reshape(-1, 2)
        k = np.array([i for p in me.polygons if chs[o.name][p.index] == c for i in p.loop_indices]); U[k] = np.c_[L[k], np.ones(len(k))] @ M; me.uv_layers['UVMap'].data.foreach_set('uv', U.astype(np.float32).ravel())
    if '_hole' in MATS:
        for o in obs:
            q = np.empty(len(o.data.polygons), np.int32); o.data.attributes['surf'].data.foreach_get('value', q); bad = q == MATS.index('_hole')
            if bad.any(): drop(o, bad)
    out = {}; px = 0
    for o in obs:
        a = arrays(o); p = a['pos']; u = a['uv']['UVMap'] * size; assert u.min() > -1 and u.max() < size + 1, (o.name, 'UV outside', u.min(), u.max()); A = np.linalg.norm(np.cross(p[:, 1] - p[:, 0], p[:, 2] - p[:, 0]), axis=1); e, f = u[:, 1] - u[:, 0], u[:, 2] - u[:, 0]; B = np.abs(e[:, 0] * f[:, 1] - e[:, 1] * f[:, 0]); d = np.sqrt(B / np.maximum(A, 1e-9)); i = np.argsort(d); w = np.cumsum(A[i]); out[o.name] = f'{d[i][np.searchsorted(w, w[-1] * .5)]:.0f}'; px += B.sum() / 2
    print('pixels per stud (half of the area has more)', out, 'filled', round(px / size / size, 2), flush=True); return out


def borders(o):
    """smooth patches of a mesh and their sharp border lines: (patch of every polygon, lines, normal of the other side, 1 convex / -1 hollow / 0 open sheet)"""
    bm = bmesh.new(); bm.from_mesh(o.data); bm.faces.ensure_lookup_table(); bm.normal_update(); sh = o.data.attributes.get('sharp_edge'); bm.edges.ensure_lookup_table(); hard = set()
    if sh: v = np.empty(len(o.data.edges), bool); sh.data.foreach_get('value', v); hard = set(np.nonzero(v)[0].tolist())
    g = np.full(len(bm.faces), -1, np.int32); n = 0; M = o.matrix_world
    for f in bm.faces:
        if g[f.index] >= 0: continue
        st = [f]; g[f.index] = n
        while st:
            q = st.pop()
            for e in q.edges:
                if len(e.link_faces) == 2 and e.index not in hard:
                    k = e.link_faces[0] if e.link_faces[1] is q else e.link_faces[1]
                    if g[k.index] < 0: g[k.index] = n; st.append(k)
        n += 1
    L = [[] for _ in range(n)]; T = lambda v: (v.x, v.z, -v.y)
    for e in bm.edges:
        a, b = [T(M @ v.co) for v in e.verts]
        if len(e.link_faces) == 2 and e.index in hard:
            f, k = e.link_faces; c = 1 if e.is_convex else -1
            if g[f.index] == g[k.index] and f.normal.dot(k.normal) > .8: continue
            L[g[f.index]].append((*a, *b, *T(k.normal), c)); L[g[k.index]].append((*a, *b, *T(f.normal), c))
        elif len(e.link_faces) == 1: f = e.link_faces[0]; L[g[f.index]].append((*a, *b, *T(f.normal), 0))
    bm.free(); return g, L


def buffers(name, groups, size=1024, round_=.045, wear=.075, ao=1.3, cav=.22, ground=True, rays=26, extra=(), lift=0):
    """everything paint.py needs of one picture set, worked out from the mesh itself (no render engine). groups = lists of objects that stand together. extra = {group number: objects that only give shadow}"""
    obs = [o for g in groups for o in g]; D = []; first = [0]; seg = []; np_ = 0
    for i, o in enumerate(obs):
        a = arrays(o); a['obj'] = np.full(len(a['pos']), i, np.int32); g, L = borders(o); a['patch'] = g[a['face']] + np_; np_ += len(L); D.append(a)
        for l in L: seg += l; first.append(len(seg))
    c = lambda f: np.concatenate([f(a) for a in D]); pos, nrm, uv, L = c(lambda a: a['pos']), c(lambda a: a['nrm']), c(lambda a: a['uv']['UVMap']), c(lambda a: a['uv']['L']); surf, ch, ob, pat = c(lambda a: a['surf']), c(lambda a: a['chart']), c(lambda a: a['obj']), c(lambda a: a['patch'])
    xy = np.stack([uv[..., 0] * size, (1 - uv[..., 1]) * size], -1).astype(float); r = fl.raster(size, size, xy, None); t = r['id']; ok = t >= 0; i = t[ok]; b1, b2 = r['b1'][ok][:, None], r['b2'][ok][:, None]; w = lambda a: a[i, 0] * (1 - b1 - b2) + a[i, 1] * b1 + a[i, 2] * b2
    e, f = xy[:, 1] - xy[:, 0], xy[:, 2] - xy[:, 0]; gn = np.cross(pos[:, 1] - pos[:, 0], pos[:, 2] - pos[:, 0]); A = np.linalg.norm(gn, axis=1); gn /= np.maximum(A, 1e-12)[:, None]; dens = np.sqrt(np.abs(e[:, 0] * f[:, 1] - e[:, 1] * f[:, 0]) / np.maximum(A, 1e-9)); n = w(nrm); n /= np.maximum(np.linalg.norm(n, axis=1, keepdims=True), 1e-9); P = w(pos).astype(np.float32)
    # worn and rounded edges: distance to the border lines of the own smooth patch
    S = np.array(seg, np.float32).reshape(-1, 10) if seg else np.zeros((1, 10), np.float32); d, k, d2, k2 = fl.border(P, pat[i], first, S[:, :6]); edge = np.zeros(len(P), np.float32); m = n.copy(); has = lambda k: k >= 0
    for dd, kk in ((d, k), (d2, k2)):
        q = np.where(kk >= 0, kk, 0); cx = np.where(kk >= 0, S[q, 9], -1); edge = np.maximum(edge, np.where(cx >= 0, np.clip(1 - dd / wear, 0, 1), 0)); f_ = np.where(cx == 1, np.clip(1 - dd / round_, 0, 1) * .5, 0)[:, None]; m = m + (S[q, 6:9] - m) * f_ * (1 if dd is d else .6)
    m /= np.maximum(np.linalg.norm(m, axis=1, keepdims=True), 1e-9); e1, e2 = pos[:, 1] - pos[:, 0], pos[:, 2] - pos[:, 0]; a, b = uv[:, 1] - uv[:, 0], uv[:, 2] - uv[:, 0]; det = a[:, 0] * b[:, 1] - a[:, 1] * b[:, 0]; det = np.where(np.abs(det) < 1e-14, 1, det); T_, B_ = (e1 * b[:, 1:] - e2 * a[:, 1:]) / det[:, None], (e2 * a[:, :1] - e1 * b[:, :1]) / det[:, None]; T_, B_ = T_[i], B_[i]
    T_ = T_ - n * (T_ * n).sum(1, keepdims=True); T_ /= np.maximum(np.linalg.norm(T_, axis=1, keepdims=True), 1e-12); bb = np.cross(n, T_); bb *= np.where((bb * B_).sum(1, keepdims=True) < 0, -1, 1); bn = np.stack([(m * T_).sum(1), (m * bb).sum(1), np.maximum((m * n).sum(1), .2)], 1)
    # soft shadow: groups are moved apart first
    x = 0; mv = np.zeros(len(obs)); tr = []; k = 0
    for gi, g in enumerate(groups):
        idx = range(k, k + len(g)); k += len(g); p = np.concatenate([D[j]['pos'] for j in idx]); ex = [arrays(q)['pos'] for q in (extra.get(gi, []) if isinstance(extra, dict) else [])]; lo, hi = p[..., 0].min(), p[..., 0].max(); mv[list(idx)] = x - lo; tr += [D[j]['pos'] + [x - lo, 0, 0] for j in idx] + [q + [x - lo, 0, 0] for q in ex]; x += hi - lo + 8
    if ground: y = -.02 + lift; tr.append(np.array([[[-60, y, -90], [-60, y, 90], [x + 60, y, 90]], [[-60, y, -90], [x + 60, y, 90], [x + 60, y, -90]]], float))
    Q = P.copy(); Q[:, 0] += mv[ob[i]]; g_ = np.where((gn[i] * n).sum(1, keepdims=True) < 0, -gn[i], gn[i]); far, near = fl.shadow(np.concatenate(tr), Q + g_ * .003, n, rays, ao, cav)
    out = dict(ok=ok, P=P, N=n.astype(np.float32), L=w(L).astype(np.float32), surf=surf[i], chart=ch[i] + ob[i] * 4096, obj=ob[i], dens=dens[i].astype(np.float32), names=np.array(MATS), objs=np.array([o.name for o in obs]), ao=far, cav=near, edge=edge, bn=bn.astype(np.float32), patch=pat[i])
    np.savez(f'{WORK}/{name}.npz', **out); print('buffers', name, int(ok.sum()), 'pixels used', round(float(ok.mean()), 3), flush=True)


def save(name): bpy.context.scene['mats'] = json.dumps(MATS); bpy.ops.wm.save_as_mainfile(filepath=f'{WORK}/{name}.blend', compress=True)
def load(name): reset(); bpy.ops.wm.open_mainfile(filepath=f'{WORK}/{name}.blend'); MATS[:] = json.loads(bpy.context.scene['mats']); return bpy.data.objects


# ---------------------------------------------------------------- files
def write(name, meshes, note='', collide=(), hinges=(), lights=(), tags=(), kind=None, pivot='middle of the foot', attrs=None, skins=None, poses=None, spots=None, family='docks'):
    """meshes = {part: (object, how)}, how = {'set': 'DK_Van'} or {'color': [r,g,b], 'material': 'Neon' | 'Glass', 'transparency': t}. One FBX and one entry in models.json"""
    hinges = [dict(h) for h in hinges]
    obs = []; info = {}; tot = 0; allv = []
    for pn, (o, how) in meshes.items():
        me = o.data; me.validate(clean_customdata=False); a = arrays(o)['pos'].reshape(-1, 3); allv.append(a); lo, hi = a.min(0), a.max(0); n = len(a) // 3; tot += n
        assert n < 20000, (name, pn, n); assert (hi - lo).max() <= 20.001, (name, pn, 'over 20 studs', hi - lo)
        info[pn] = {**how, 'triangles': n, 'size': [round(float(q), 4) for q in hi - lo], 'offset': [round(float(q), 4) for q in (hi + lo) / 2]}; obs.append((pn, o))
    a = np.concatenate(allv); lo, hi = a.min(0), a.max(0); keep = []
    for pn, o in obs: # turned by 180 degrees for Roblox, own middle as origin, only one UV layer
        q = o.copy(); q.data = o.data.copy(); bpy.context.scene.collection.objects.link(q); q.data.transform(o.matrix_world); q.matrix_world = Matrix.Identity(4); q.data.transform(Matrix.Rotation(math.pi, 4, 'Z'))
        for l in list(q.data.uv_layers):
            if l.name != 'UVMap': q.data.uv_layers.remove(l)
        for k in ('surf', 'chart', 'px'):
            if k in q.data.attributes: q.data.attributes.remove(q.data.attributes[k])
        q.data.materials.clear(); keep.append((o, pn, q))
    for o, n, q in keep: o.name = '_' + o.name
    aside = []
    for o, n, q in keep:
        t = bpy.data.objects.get(n)
        if t and t is not q: t.name = n + '_other'; aside.append((t, n))
        q.name = n; q.data.name = n; assert q.name == n, (name, n, q.name)
    activate(*[q for *_, q in keep]); bpy.ops.object.origin_set(type='ORIGIN_GEOMETRY', center='BOUNDS'); os.makedirs(OUT, exist_ok=True)
    tmp = f'{WORK}/{name}.fbx'; bpy.ops.export_scene.fbx(filepath=tmp, use_selection=True, apply_unit_scale=True, global_scale=1.0, object_types={'MESH'}, mesh_smooth_type='FACE', use_tspace=False, add_leaf_bones=False, bake_anim=False, path_mode='STRIP')
    shutil.copyfile(tmp, f'{OUT}/{name}.fbx.new'); os.replace(f'{OUT}/{name}.fbx.new', f'{OUT}/{name}.fbx'); os.remove(tmp)   # in one step: others read these files all the time
    for o, n, q in keep: bpy.data.objects.remove(q); o.name = o.name[1:]
    for t, n in aside: t.name = n
    for h in hinges: # ready CFrame of the open part (position, 9 numbers of the rotation), relative to the model like offset
        if h.get('spin') or h['mesh'] not in info: continue
        o_ = Vector(info[h['mesh']]['offset']); ax = Vector(h['axis'])
        if h.get('slide'): c = o_ + ax * h['open']; R = ID3
        else: R = Matrix.Rotation(math.radians(h['open']), 3, ax); a_ = Vector(h['at']); c = a_ + R @ (o_ - a_)
        h['openCFrame'] = [round(float(v), 4) for v in (*c, *R[0], *R[1], *R[2])]
    e = {'name': name, 'file': name + '.fbx', 'family': family, 'size': [round(float(q), 3) for q in hi - lo], 'foot': round(float(lo[1]), 3), 'triangles': tot, 'pivot': pivot, 'meshes': info, 'colliders': list(collide), 'hinges': [dict(h) for h in hinges], 'lights': list(lights), 'tags': list(tags)}
    e['textures'] = sorted({m_['set'] for m_ in info.values() if m_.get('set')})
    if kind: e['kind'] = kind; attrs = {'Kind': kind, **(attrs or {})}
    if attrs: e['attributes'] = attrs
    if skins: e['skins'] = skins
    if poses: e['poses'] = poses
    if spots: e['spots'] = spots
    if note: e['note'] = note
    base.put_model(e); print('wrote', name, tot, 'triangles', e['size'], {k: v['triangles'] for k, v in info.items()}, flush=True); return e


def adopt(o, ref):
    """o was built on the same charts as ref (same L numbers, for example with fewer triangles or with a hole): it takes over ref's place in the picture"""
    A, B = arrays(ref), arrays(o); La, Ua = A['uv']['L'].reshape(-1, 2), A['uv']['UVMap'].reshape(-1, 2); ca = np.repeat(A['chart'], 3); me = o.data; ch = np.empty(len(me.polygons), np.int32); me.attributes['chart'].data.foreach_get('value', ch); L = np.empty(len(me.loops) * 2, np.float32); me.uv_layers['L'].data.foreach_get('uv', L); L = L.reshape(-1, 2); U = np.empty_like(L); me.uv_layers['UVMap'].data.foreach_get('uv', U.ravel()); lp = np.empty(len(me.loops), np.int32)
    for p in me.polygons: lp[p.loop_start:p.loop_start + p.loop_total] = ch[p.index]
    for c in np.unique(lp):
        i = ca == c; assert i.any(), (o.name, 'chart', c, 'is not in', ref.name); M, *_ = np.linalg.lstsq(np.c_[La[i], np.ones(i.sum())], Ua[i], rcond=None); k = lp == c; U[k] = np.c_[L[k], np.ones(k.sum())] @ M
    me.uv_layers['UVMap'].data.foreach_set('uv', U.astype(np.float32).ravel()); return o


def borrow(name, names):
    """finished objects of another family (their picture set stays theirs)"""
    with bpy.data.libraries.load(f'{WORK}/{name}.blend') as (a, b): b.objects = [n for n in names if n in a.objects]
    for o in b.objects: bpy.context.scene.collection.objects.link(o)
    return {n: o for n, o in zip(names, b.objects)}


def together(o, parts, name):
    """copies of finished objects as one mesh. parts = [(object, x, y, z, yaw)] or [(object, x, y, z, rotation)]"""
    return join([moved(q, '_p', x, y, z, RY(r) if isinstance(r, (int, float)) else r) for q, x, y, z, r in parts], name)


def draft(name, obs):
    """quick look without a file: look.py #name"""
    d = {}
    for o in obs: a = arrays(o); d[o.name + '|pos'] = a['pos']; d[o.name + '|nrm'] = a['nrm']; d[o.name + '|uv'] = a['uv']['UVMap']; d[o.name + '|surf'] = np.array(MATS)[a['surf']]
    np.savez(f'{WORK}/draft_{name}.npz', **d)


BOX = lambda x, y, z, sx, sy, sz, yaw=0, **k: {'at': [x, y, z], 'size': [sx, sy, sz], 'yaw': yaw, **k}
