# mk.py: the tools of the set "money" (money house, garage, church).
# Shapes are written in studs (x right, y up, front = +z), 0 = pivot. In Blender a point is (x, -z, y).
# Way: Shape -> object -> unwrap -> bake (colour, normal, roughness of many things into one picture) -> FBX + entry in models.json
import bpy, bmesh, math, os, sys, json, random, logging, time, fcntl, contextlib
import numpy as np
from mathutils import Vector, Matrix
from mathutils.bvhtree import BVHTree
logging.disable(logging.CRITICAL)
HERE = os.path.dirname(os.path.abspath(__file__))
OUT = os.path.dirname(HERE)                                   # the set folder: FBX, models.json
TEX = OUT + '/tex'                                            # pictures
WORK = os.environ.get('HIT_WORK_MONEY', '/tmp/claude-0/s/397983799441/scratchpad/work_models/money')
SRC, BL, ART = WORK + '/src', WORK + '/blend', WORK + '/art'
for d in (BL, ART, TEX): os.makedirs(d, exist_ok=True)
G = 10 / 3                                                    # studs per metre
THREADS = int(os.environ.get('HIT_THREADS', 3))
P = lambda x, y, z: Vector((x, -z, y))
lin1 = lambda v: (v / 255) / 12.92 if v / 255 <= .04045 else ((v / 255 + .055) / 1.055) ** 2.4
lin = lambda c: tuple(lin1(v) for v in c)
RX = lambda a: Matrix.Rotation(math.radians(a), 3, 'X')
RY = lambda a: Matrix.Rotation(math.radians(a), 3, 'Y')
RZ = lambda a: Matrix.Rotation(math.radians(a), 3, 'Z')
CONV = Matrix(((1, 0, 0), (0, 0, -1), (0, 1, 0)))             # studs -> Blender
tau = 2 * math.pi
sname = lambda s: s if s.startswith(('MN_', 'M1T_')) else 'MN_' + s      # name of a picture set in the table of assets


def clock(): return f'{time.process_time():.0f} s of the processor'


def reset():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    MATS.clear()
    s = bpy.context.scene
    s.render.engine = 'CYCLES'
    s.render.threads_mode = 'FIXED'
    s.render.threads = THREADS
    s.cycles.device = 'CPU'


# ------------------------------------------------------------------------------------------------ outlines
def rrect(w, h, r=0, n=3, cx=0, cy=0):
    """round cornered rectangle, against the clock, middle at cx, cy"""
    if r <= 0: return [(cx - w / 2, cy - h / 2), (cx + w / 2, cy - h / 2), (cx + w / 2, cy + h / 2), (cx - w / 2, cy + h / 2)]
    out = []
    for k, (sx, sy) in enumerate(((1, 1), (-1, 1), (-1, -1), (1, -1))):
        for i in range(n + 1):
            a = math.pi / 2 * (k + i / n)
            out.append((cx + sx * (w / 2 - r) + r * math.cos(a), cy + sy * (h / 2 - r) + r * math.sin(a)))
    return out


def circle(r, n=24, cx=0, cy=0, a0=0): return [(cx + r * math.cos(a0 + tau * i / n), cy + r * math.sin(a0 + tau * i / n)) for i in range(n)]


def on_rect(pts, w, h, cx=0, cy=0):
    """the points of an outline pushed from the middle onto the edge of a rectangle (for a round hole in a square plate)"""
    out = []
    for x, y in pts:
        x, y = x - cx, y - cy
        k = min(w / 2 / abs(x) if abs(x) > 1e-9 else 1e9, h / 2 / abs(y) if abs(y) > 1e-9 else 1e9)
        out.append((cx + x * k, cy + y * k))
    return out


def rectn(n, w, h, cx=0, cy=0):
    """n points on a rectangle, point i lies in the direction of i / n of a turn, the corners are points (n = 8, 16, 24, 32). Partner of circle() for round holes"""
    out = []
    for i in range(n):
        a = (i / n * 8 + 1) % 8 - 1
        x, y = (1, a) if a <= 1 else (2 - a, 1) if a <= 3 else (-1, 4 - a) if a <= 5 else (a - 6, -1); out.append((cx + x * w / 2, cy + y * h / 2))
    return out


# ------------------------------------------------------------------------------------------------ shapes
class Shape:
    """collects parts, then becomes one mesh object"""
    def __init__(s):
        s.v = []; s.f = []; s.m = []; s.sm = []; s.pt = []; s.mats = []; s.n = 0; s.decals = []; s.touches = []

    def add(s, v, f, mat, smooth=True, closed=False):
        if closed:  # flip when it is inside out
            vol = 0
            for q in f:
                a = Vector(v[q[0]])
                for i in range(1, len(q) - 1): vol += a.dot(Vector(v[q[i]]).cross(Vector(v[q[i + 1]])))
            if vol < 0: f = [tuple(q)[::-1] for q in f]
        if mat not in s.mats: s.mats.append(mat)
        n = len(s.v); s.v += [tuple(p) for p in v]; s.f += [tuple(n + i for i in q) for q in f]
        s.m += [s.mats.index(mat)] * len(f); s.sm += [smooth] * len(f); s.pt += [s.n] * len(f); s.n += 1
        return s

    def _bm(s, bm, mat, at, rot, smooth=True):
        bm.verts.index_update(); R = rot or Matrix.Identity(3); a = Vector(at)
        s.add([a + R @ v.co for v in bm.verts], [[v.index for v in f.verts] for f in bm.faces], mat, smooth); bm.free()

    def box(s, at, size, mat, bev=0, rot=None, seg=1, skip='', taper=None):
        """at = middle. skip: sides to leave out, of 'xXyYzZ' (small = minus side). taper=(kx,kz): size of the top against the foot"""
        bm = bmesh.new(); bmesh.ops.create_cube(bm, size=1)
        for v in bm.verts:
            k = (1, 1) if not taper or v.co.y < 0 else taper
            v.co = Vector((v.co.x * size[0] * k[0], v.co.y * size[1], v.co.z * size[2] * k[1]))
        if bev: bmesh.ops.bevel(bm, geom=bm.edges[:], offset=min(bev, min(size) * .45), segments=seg, affect='EDGES', profile=.5, clamp_overlap=True)
        if skip:
            bm.normal_update(); d = []
            for f in bm.faces:
                for ch in skip:
                    if f.normal['xyz'.index(ch.lower())] * (1 if ch.isupper() else -1) > .97: d.append(f)
            bmesh.ops.delete(bm, geom=list(set(d)), context='FACES')
        s._bm(bm, mat, at, rot); return s

    def cyl(s, at, r, h, mat, axis='y', n=12, r2=None, bev=0, caps='both', rot=None):
        """caps: both, none, top (+ side), foot (- side)"""
        r2 = r if r2 is None else r2; pr = [(r, -h / 2), (r2, h / 2)]
        if bev: pr = [(r - bev, -h / 2), (r, -h / 2 + bev), (r2, h / 2 - bev), (r2 - bev, h / 2)]
        v = []; f = []
        for q, y in pr: v += [(q * math.cos(tau * i / n), y, q * math.sin(tau * i / n)) for i in range(n)]
        for k in range(len(pr) - 1): f += [(k * n + i, (k + 1) * n + i, (k + 1) * n + (i + 1) % n, k * n + (i + 1) % n) for i in range(n)]
        if caps in ('both', 'foot'): f.append(tuple(range(n)))
        if caps in ('both', 'top'): f.append(tuple(range((len(pr) - 1) * n, len(pr) * n))[::-1])
        R = {'y': Matrix.Identity(3), 'z': RX(90), 'x': RZ(-90)}[axis]; R = (rot @ R) if rot else R; a = Vector(at)
        s.add([a + R @ Vector(p) for p in v], f, mat); return s

    def lathe(s, at, prof, mat, n=16, axis='y', rot=None, a0=0, a1=tau, flip=False):
        """prof = [(radius, height)..] from the foot to the top (outside). For an inside go from the top to the foot. axis z: height goes to +z"""
        full = abs(a1 - a0 - tau) < 1e-6; m = n if full else n + 1; v = []; f = []; idx = []
        for r, h in prof:
            if r < 1e-5: idx.append([len(v)] * m); v.append((0, h, 0))
            else: idx.append(list(range(len(v), len(v) + m))); v += [(r * math.cos(a0 + (a1 - a0) * i / n), h, r * math.sin(a0 + (a1 - a0) * i / n)) for i in range(m)]
        for a, b in zip(idx, idx[1:]):
            for i in range(n):
                q = [a[i], b[i], b[(i + 1) % m], a[(i + 1) % m]]; q = [x for k, x in enumerate(q) if x not in q[:k]]
                if len(q) > 2: f.append(q[::-1] if flip else q)
        R = {'y': Matrix.Identity(3), 'z': RX(90), 'x': RZ(-90)}[axis]; R = (rot @ R) if rot else R; a = Vector(at)
        s.add([a + R @ Vector(p) for p in v], f, mat); return s

    def tube(s, pts, r, mat, n=6, closed=False, caps=True):
        """round bar along points, r one number or one per point"""
        p = [Vector(q) for q in pts]; N = len(p); v = []; f = []; up = None
        for i in range(N):
            a = p[i - 1] if (i or closed) else p[i]; b = p[(i + 1) % N] if (i < N - 1 or closed) else p[i]
            d1 = p[i] - a; d2 = b - p[i]; d1 = d1.normalized() if d1.length > 1e-6 else d2.normalized(); d2 = d2.normalized() if d2.length > 1e-6 else d1
            t = (d1 + d2).normalized()
            if up is None: up = Vector((0, 1, 0)) if abs(t.y) < .9 else Vector((1, 0, 0))
            x = t.cross(up).normalized(); up = x.cross(t).normalized(); k = 1 / max(.45, math.sqrt(max(0, 1 + d1.dot(d2)) / 2))
            bend = d2 - d1; bend = bend.normalized() if bend.length > 1e-5 else Vector(); rr = r[i] if isinstance(r, (list, tuple)) else r
            for j in range(n):
                w = tau * (j + .5) / n; o = (x * math.cos(w) + up * math.sin(w)) * rr; o += bend * o.dot(bend) * (k - 1); v.append(p[i] + o)
        for i in range(N if closed else N - 1):
            a, b = i * n, ((i + 1) % N) * n
            for j in range(n): f.append((a + j, b + j, b + (j + 1) % n, a + (j + 1) % n))
        if caps and not closed: f.append(tuple(range(n))); f.append(tuple((N - 1) * n + j for j in range(n))[::-1])
        s.add(v, f, mat, closed=caps and not closed); return s

    def prism(s, poly, z0, z1, mat, at=(0, 0, 0), rot=None, plane='xy', bev=0, caps='both', smooth=True):
        """flat outline pushed out from z0 to z1. plane xy: along z. zy: outline (z, y), along x. xz: outline (x, z), along y. caps both, top (z1), foot (z0), none"""
        n = len(poly); area = sum(poly[i][0] * poly[(i + 1) % n][1] - poly[(i + 1) % n][0] * poly[i][1] for i in range(n))
        if area < 0: poly = poly[::-1]
        if z1 < z0: z0, z1 = z1, z0; caps = {'top': 'foot', 'foot': 'top'}.get(caps, caps)
        rings = [(poly, z0), (poly, z1)]
        if bev:
            inn = inset(poly, bev); rings = [(inn, z0), (poly, z0 + bev), (poly, z1 - bev), (inn, z1)]
            if caps == 'top': rings = rings[1:]; rings[0] = (poly, z0)
            if caps == 'foot': rings = rings[:-1]; rings[-1] = (poly, z1)
            if caps == 'none': rings = [(poly, z0), (poly, z1)]
        v = []; f = []
        for pl, z in rings: v += [(x, y, z) for x, y in pl]
        for k in range(len(rings) - 1): f += [(k * n + i, k * n + (i + 1) % n, (k + 1) * n + (i + 1) % n, (k + 1) * n + i) for i in range(n)]
        if caps in ('both', 'foot'): f.append(tuple(range(n))[::-1])
        if caps in ('both', 'top'): f.append(tuple((len(rings) - 1) * n + i for i in range(n)))
        s._plane(v, f, mat, at, rot, plane, smooth); return s

    def _plane(s, v, f, mat, at, rot, plane, smooth=True):
        if plane == 'zy': v = [(z, y, x) for x, y, z in v]; f = [q[::-1] for q in f]
        if plane == 'xz': v = [(x, z, y) for x, y, z in v]; f = [q[::-1] for q in f]
        R = rot or Matrix.Identity(3); a = Vector(at); s.add([a + R @ Vector(p) for p in v], f, mat, smooth)

    def loft(s, rings, mat, at=(0, 0, 0), rot=None, plane='xy', caps='none', smooth=True):
        """rings = [(outline, z)..] with the same number of points, first = nearest to -z"""
        n = len(rings[0][0]); v = []; f = []
        for pl, z in rings: v += [(x, y, z) for x, y in pl]
        for k in range(len(rings) - 1): f += [(k * n + i, k * n + (i + 1) % n, (k + 1) * n + (i + 1) % n, (k + 1) * n + i) for i in range(n)]
        if caps in ('both', 'foot'): f.append(tuple(range(n))[::-1])
        if caps in ('both', 'top'): f.append(tuple((len(rings) - 1) * n + i for i in range(n)))
        s._plane(v, f, mat, at, rot, plane, smooth); return s

    def ring(s, outer, inner, z, mat, at=(0, 0, 0), rot=None, plane='xy', back=False):
        """flat plate with a hole that looks to +z (back: to -z). Both outlines have the same number of points"""
        n = len(outer); v = [(x, y, z) for x, y in outer] + [(x, y, z) for x, y in inner]
        f = [(i, (i + 1) % n, n + (i + 1) % n, n + i) for i in range(n)]
        if back: f = [q[::-1] for q in f]
        s._plane(v, f, mat, at, rot, plane); return s

    def grid(s, fn, nu, nv, mat, back=False, flip=False, closed_u=False):
        """sheet: fn(u, v) gives the point, u and v 0 to 1. It looks to du x dv, flip turns it round, back = both sides"""
        w = nu if closed_u else nu + 1
        v = [fn(i / nu, j / nv) for j in range(nv + 1) for i in range(w)]
        f = [(j * w + i, j * w + (i + 1) % w, (j + 1) * w + (i + 1) % w, (j + 1) * w + i) for j in range(nv) for i in range(nu)]
        if flip: f = [q[::-1] for q in f]
        s.add(v, f, mat)
        if back: s.n -= 1; s.backside(v, f, mat)
        return s

    def backside(s, v, f, mat, d=.006):
        """second side of a thin sheet, a hair behind the first one (else the bake thinks both are buried)"""
        N = [Vector() for _ in v]; V = [Vector(p) for p in v]
        for q in f:
            c = (V[q[1]] - V[q[0]]).cross(V[q[2]] - V[q[0]])
            for i in q: N[i] += c
        s.add([p - (n.normalized() if n.length > 1e-9 else n) * d for p, n in zip(V, N)], [tuple(q)[::-1] for q in f], mat); return s

    def join(s, o, at=(0, 0, 0), rot=None, scale=1, mirror=False):
        """another shape put at a place. mirror: left and right changed first"""
        R = rot or Matrix.Identity(3); a = Vector(at); base = len(s.v); M = (lambda p: Vector((-p[0], p[1], p[2]))) if mirror else Vector
        s.v += [tuple(a + R @ (M(p) * scale)) for p in o.v]; s.f += [tuple(base + i for i in (q[::-1] if mirror else q)) for q in o.f]; s.sm += o.sm
        s.pt += [s.n + i for i in o.pt]; s.n += o.n
        for m in o.mats:
            if m not in s.mats: s.mats.append(m)
        s.m += [s.mats.index(o.mats[i]) for i in o.m]; return s

    def decal(s, pic, at, size, face='+z', rot=0, depth=.08, k=1, worn=0, only=None, normal=None, col=None, cut=0):
        """a picture (art/<pic>.png with alpha) laid on the surface: at = middle, size = (width, height), face = the side it looks to, cut = so deep it goes into the surface (studs)"""
        s.decals.append(dict(pic=pic, at=at, size=size, face=face, rot=rot, depth=depth, k=k, worn=worn, only=only, normal=normal, col=col, cut=cut)); return s

    def touch(s, at, r, k=.6, only=None):
        """a place where hands have rubbed: lighter and smoother"""
        s.touches.append(dict(at=at, r=r, k=k, only=only)); return s

    def obj(s, name, angle=38, cull=True, floor=False, wall=False, smooth=True):
        me = bpy.data.meshes.new(name); me.from_pydata([P(*p) for p in s.v], [], s.f); me.update()
        own = f'{name}|' if s.decals or s.touches else ''
        for m in s.mats: me.materials.append(MAT(m, own, s))
        for p, m, sm in zip(me.polygons, s.m, s.sm): p.material_index = m; p.use_smooth = sm
        a = me.attributes.new('part', 'FLOAT', 'FACE'); r = random.Random(name); t = [r.random() for _ in range(s.n + 1)]
        a.data.foreach_set('value', [t[i] for i in s.pt])
        o = bpy.data.objects.new(name, me); bpy.context.scene.collection.objects.link(o)
        bm = bmesh.new(); bm.from_mesh(me); big = [q for q in bm.faces if len(q.verts) > 4]
        if big: bmesh.ops.triangulate(bm, faces=big, quad_method='BEAUTY', ngon_method='EAR_CLIP')
        bm.to_mesh(me); bm.free()
        if cull: hide_cull(o, floor, wall)
        me.set_sharp_from_angle(angle=math.radians(angle))
        o.modifiers.new('wn', 'WEIGHTED_NORMAL').keep_sharp = True; apply(o); return o


def inset(poly, d):
    """outline moved to the inside by d (against the clock)"""
    n = len(poly); out = []
    for i in range(n):
        a, b, c = Vector(poly[i - 1]), Vector(poly[i]), Vector(poly[(i + 1) % n])
        e1 = (b - a).normalized(); e2 = (c - b).normalized(); n1 = Vector((-e1.y, e1.x)); n2 = Vector((-e2.y, e2.x)); m = n1 + n2
        m = m.normalized() if m.length > 1e-6 else n1; k = d / max(.35, m.dot(n1)); out.append(tuple(b + m * k))
    return out


def hide_cull(o, floor=False, wall=False, rays=40, reach=60, front=False):
    """takes away faces nobody can see: buried in other parts, on the floor (y = 0), on the wall (z = 0). front: seen only from +z (things in a cupboard)"""
    bm = bmesh.new(); bm.from_mesh(o.data); bm.faces.ensure_lookup_table(); tree = BVHTree.FromBMesh(bm); rnd = random.Random(1); dead = []
    dirs = []
    while len(dirs) < rays:
        d = Vector((rnd.gauss(0, 1), rnd.gauss(0, 1), rnd.gauss(0, 1)))
        if d.length > .1: dirs.append(d.normalized())
    for f in bm.faces:
        n = f.normal; c = f.calc_center_median()
        if floor and n.z < -.95 and all(v.co.z < .012 for v in f.verts): dead.append(f); continue
        if wall and n.y > .95 and all(v.co.y > -.012 for v in f.verts): dead.append(f); continue
        pts = [c] + [c.lerp(v.co, .93) for v in f.verts] + [c.lerp((f.verts[i].co + f.verts[i - 1].co) / 2, .8) for i in range(len(f.verts))]
        far = max((v.co - c).length for v in f.verts)
        if far > .35:       # a big face needs more eyes: a part of it may look out beside the thing in front
            k = min(7, int(far / .2) + 1); vs = [v.co for v in f.verts]
            for i in range(len(vs)): pts += [c + (vs[i - 1] - c) * (a / k) * .97 + (vs[i] - c) * (b / k) * .97 for a in range(k + 1) for b in range(k + 1 - a) if a + b]
        seen = False
        for q in pts:
            q = q + n * 2e-3
            for d in dirs:
                if d.dot(n) < 0: d = -d
                if d.dot(n) < .05 or (front and d.y > -.25): continue
                if floor and d.z < 0 and q.z / -d.z < reach: continue     # goes into the floor
                if tree.ray_cast(q, d, reach)[0] is None: seen = True; break
            if seen: break
        if not seen: dead.append(f)
    if dead: bmesh.ops.delete(bm, geom=dead, context='FACES'); bm.to_mesh(o.data)
    bm.free(); o['hidden'] = len(dead); return len(dead)


def activate(*obs):
    if bpy.context.object and bpy.context.object.mode != 'OBJECT': bpy.ops.object.mode_set(mode='OBJECT')
    bpy.ops.object.select_all(action='DESELECT')
    for o in obs: o.select_set(True)
    bpy.context.view_layer.objects.active = obs[0]


def apply(o):
    activate(o)
    for m in list(o.modifiers): bpy.ops.object.modifier_apply(modifier=m.name)


def tris(o): o.data.calc_loop_triangles(); return len(o.data.loop_triangles)


# ------------------------------------------------------------------------------------------------ surfaces for baking
MATS = {}; LIB = {}; MEAN = {}


def surf(name, base=None, **k):
    """a surface: numbers below in D. base = start from another one"""
    LIB[name] = {**(LIB[base] if base else {}), **k}; return name


D = dict(col=(120, 120, 120), rough=.5, metal=0,
         photo=None, tile=4, pmix=.8, psat=.5, prough=.6, hd=.02, gdir='u',     # photo (Poly Haven): studs per picture, share of its light and colour, relief in studs
         tone=.05, big=.12, speck=.04,                                         # parts differ, big blotches, fine grain
         wear=0, wearcol=(118, 120, 122), wearr=.02, scr=0, scrcol=None,        # worn edges, scratches
         rust=0, drip=.2, grime=.5, grimecol=(24, 23, 22), foot=0, footcol=(46, 42, 38), dust=0, dustcol=(122, 116, 104),
         ao=.5, aod=1.2, round=.02, fine=.0015, wrinkle=0, wrs=2.2, weave=0,    # corners darker, rounded edges in the normal picture, cloth folds
         stripe=None, two=None, ribs=None, joints=None, blister=None, seed=0,
         mill=None,                                                            # (lines per stud, relief): fine lines of a saw or a mill, up and down
         layer=None,                                                           # (fineness, strength): sheets of paper seen from the side
         chrome=0)                                                              # painted mirror light: sky above, dark line, ground below (we use no metal pictures: they turn black on phones)


def img(p, data=False):
    im = bpy.data.images.load(p, check_existing=True)
    if data: im.colorspace_settings.name = 'Non-Color'
    return im


def mean(p, data=False):
    if p not in MEAN:
        from PIL import Image
        a = np.asarray(Image.open(p).convert('RGB') if not data else Image.open(p)).astype(np.float64)
        if data: a = a / (65535 if a.max() > 256 else 255); MEAN[p] = float(a.mean())
        else: a = a[::4, ::4] / 255; a = np.where(a <= .04045, a / 12.92, ((a + .055) / 1.055) ** 2.4); MEAN[p] = tuple(a.reshape(-1, 3).mean(0))
    return MEAN[p]


class Nodes:
    def __init__(s, m): s.t = m.node_tree; s.N = s.t.nodes; s.L = s.t.links.new

    def nd(s, t, **kw):
        n = s.N.new('ShaderNode' + t)
        for a, b in kw.items(): setattr(n, a, b)
        return n

    def put(s, sock, v):
        if hasattr(v, 'node'): s.L(v, sock)
        elif v is not None: sock.default_value = v

    def m(s, op, a, b=None, c=None, clamp=False):
        n = s.nd('Math', operation=op, use_clamp=clamp)
        for i, v in enumerate((a, b, c)): s.put(n.inputs[i], v)
        return n.outputs[0]

    def mul(s, a, b): return s.m('MULTIPLY', a, b)
    def plus(s, a, b): return s.m('ADD', a, b)

    def rng(s, v, a, b, c=0, d=1, smooth=False):
        n = s.nd('MapRange'); n.interpolation_type = 'SMOOTHSTEP' if smooth else 'LINEAR'; s.L(v, n.inputs[0])
        for i, q in enumerate((a, b, c, d)): n.inputs[i + 1].default_value = q
        return n.outputs[0]

    def mix(s, f, a, b, mode='MIX'):
        n = s.nd('Mix', data_type='RGBA', blend_type=mode)
        for i, v in ((0, f), (6, a), (7, b)):
            if hasattr(v, 'node'): s.L(v, n.inputs[i])
            else: n.inputs[i].default_value = v if i == 0 else (*v, 1) if len(v) == 3 else v
        return n.outputs[2]

    def grey(s, v):
        n = s.nd('CombineColor')
        for i in range(3): s.L(v, n.inputs[i])
        return n.outputs[0]

    def vm(s, op, a, b=None, scale=None):
        n = s.nd('VectorMath', operation=op); s.put(n.inputs[0], a)
        if b is not None: s.put(n.inputs[1], b)
        if scale is not None: s.put(n.inputs['Scale'], scale)
        return n.outputs['Value'] if op in ('DOT_PRODUCT', 'LENGTH', 'DISTANCE') else n.outputs[0]

    def xyz(s, v): n = s.nd('SeparateXYZ'); s.L(v, n.inputs[0]); return n.outputs
    def vec(s, *a):
        n = s.nd('CombineXYZ')
        for i, v in enumerate(a): s.put(n.inputs[i], v)
        return n.outputs[0]


def white():
    im = bpy.data.images.get('white') or bpy.data.images.new('white', 4, 4)
    im.generated_color = (1, 1, 1, 1); im.use_fake_user = True; return im


def MAT(full, own='', shape=None, direct=False):
    """direct: the surface asks for corners and edges itself (fine cloth); else they are baked once into two pictures and read from there: three times faster"""
    key = own + full
    if key in MATS:
        try: MATS[key].name; return MATS[key]
        except ReferenceError: pass
    name, _, grain = full.partition('@'); c = {**D, **LIB[name]}
    m = bpy.data.materials.new(key[:60]); m.use_nodes = True; k = Nodes(m); k.N.clear(); nd, mul, plus, rng, mix, M = k.nd, k.mul, k.plus, k.rng, k.mix, k.m
    tc = nd('TexCoord').outputs['Object']; X = k.xyz(tc); h = X[2]; geo = nd('NewGeometry'); nrm = geo.outputs['Normal']; NX = k.xyz(nrm)
    at = nd('Attribute'); at.attribute_name = 'part'; part = at.outputs['Fac']; sd = c['seed']

    def noise(scale, detail=3, off=0, stretch=(1, 1, 1), rot=(0, 0, 0), rough=.5, loose=False):
        mp = nd('Mapping'); mp.inputs['Location'].default_value = (off * 3.1 + sd * 7.7, off * 1.7, off * .9); mp.inputs['Scale'].default_value = stretch; mp.inputs['Rotation'].default_value = [math.radians(q) for q in rot]
        k.L(k.vm('ADD', tc, k.vec(mul(part, 31.7), mul(part, 17.3), mul(part, 23.1))) if loose else tc, mp.inputs[0])
        n = nd('TexNoise'); n.inputs['Scale'].default_value = scale; n.inputs['Detail'].default_value = detail; n.inputs['Roughness'].default_value = rough; k.L(mp.outputs[0], n.inputs[0]); return n.outputs[0]
    w3 = [M('POWER', M('ABSOLUTE', q), 7) for q in NX]; ws = plus(plus(w3[0], w3[1]), w3[2]); w3 = [M('DIVIDE', q, ws) for q in w3]
    g = {'x': 0, 'y': 2, 'z': 1, '': None}[grain]

    def photo(path, data, tile=None):
        """seen from three sides, the grain runs along the part"""
        tl = tile or c['tile']
        tot = None
        for d in range(3):
            a, b = [q for q in range(3) if q != d]
            if g == b: a, b = b, a
            if c['gdir'] == 'v': a, b = b, a
            u = plus(mul(X[a], 1 / tl), plus(mul(part, 7.31), sd * .37 + d * .21)); v = plus(mul(X[b], 1 / tl), plus(mul(part, 3.77), sd * .21 + d * .43))
            t = nd('TexImage'); t.image = img(path, data); k.L(k.vec(u, v, 0), t.inputs[0]); q = k.vm('SCALE', t.outputs[0], scale=w3[d]); tot = q if tot is None else k.vm('ADD', tot, q)
        return tot
    ao = nd('AmbientOcclusion'); ao.name = 'AOX'; ao.samples = 9; ao.inputs['Distance'].default_value = c['aod']; AO = ao.outputs['AO']
    def baked(label):
        q = nd('TexImage'); q.name = label; q.image = white(); w = nd('UVMap'); w.uv_map = 'UVMap'; k.L(w.outputs[0], q.inputs[0]); return k.vm('DOT_PRODUCT', q.outputs[0], (1, 0, 0))
    if not direct: AO = baked('AOI')
    base = k.vec(*lin(c['col'])); R = c['rough']; H = None; MT = c['metal']
    bands = []
    for c2, y0, y1, worn in c['two'] or ():     # (colour, from height, to height, worn 0..1): painted bands
        q = mul(M('GREATER_THAN', plus(h, mul(plus(noise(9, 3, 21), -.5), .05)), y0), M('LESS_THAN', plus(h, mul(plus(noise(9, 3, 22), -.5), .05)), y1)); q = mul(q, rng(noise(5, 7, 23, rough=.72), .28 + worn * .26, .33 + worn * .26)); bands.append(q); base = mix(q, base, k.vec(*lin(c2)))
    if c['stripe']:     # (second colour, width, slant)
        c2, w, sl = c['stripe']; u = plus(plus(X[0], X[1]), mul(h, sl)); base = mix(M('GREATER_THAN', M('FRACT', M('DIVIDE', u, 2 * w)), .5), base, lin(c2))
    base = k.vm('SCALE', base, scale=rng(part, 0, 1, 1 - c['tone'], 1 + c['tone']))
    if c['photo']:
        f = f"{SRC}/{c['photo']}/"; mc = mean(f + 'Diffuse.jpg'); t = photo(f + 'Diffuse.jpg', False); ml = mc[0] * .2126 + mc[1] * .7152 + mc[2] * .0722
        lum = mul(k.vm('DOT_PRODUCT', t, (.2126, .7152, .0722)), 1 / ml); q = k.vm('MULTIPLY', t, tuple(1 / max(1e-4, v) for v in mc))
        q = mix(c['psat'], k.vec(lum, lum, lum), q); q = mix(c['pmix'], (1, 1, 1), q); base = k.vm('MULTIPLY', base, q)
        if c['prough']: R = plus(R, mul(plus(k.vm('DOT_PRODUCT', photo(f + 'Rough.jpg', True), (1, 0, 0)), -mean(f + 'Rough.jpg', True)), c['prough']))
        if c['hd'] and os.path.exists(f + 'Displacement.png'): H = mul(k.vm('DOT_PRODUCT', photo(f + 'Displacement.png', True), (1, 0, 0)), c['hd'])
    if c['mill']: q = mul(plus(M('SINE', mul(plus(X[0], mul(noise(.8, 2, 91), .3)), c['mill'][0] * 6.283)), 1), .5); base = k.vm('SCALE', base, scale=rng(q, 0, 1, .90, 1.06)); H = plus(H, mul(q, c['mill'][1])) if H is not None else mul(q, c['mill'][1])
    if c['layer']: q = rng(noise(3, 3, 90, (.5, .5, c['layer'][0]), rough=.7, loose=True), .36, .64); base = k.vm('SCALE', base, scale=plus(mul(q, c['layer'][1] * 1.3), 1 - c['layer'][1])); H = plus(H, mul(q, .006)) if H is not None else mul(q, .006)
    for q in bands: R = plus(R, mul(q, -.16))
    for ax, ps, wd in c['joints'] or ():     # (axis, [places], width): joints between blocks of stone or boards
        for p0 in ps: q = rng(M('ABSOLUTE', plus(plus(X[{'x': 0, 'y': 2, 'z': 1}[ax]], -p0), mul(plus(noise(3, 3, 24), -.5), wd * 1.2))), wd, wd * .4, 0, 1, True); base = k.vm('SCALE', base, scale=rng(q, 0, 1, 1, .42)); d = mul(q, -wd * .8); H = plus(H, d) if H is not None else d
    if c['ribs']:       # (axis, spacing, depth): grooves pressed into concrete
        ax, sp, dp = c['ribs']; q = M('PINGPONG', mul(X[{'x': 0, 'y': 2, 'z': 1}[ax]], 1 / sp), .5); q = rng(q, .10, .24, 0, 1, True); H = plus(H, mul(q, dp)) if H is not None else mul(q, dp); base = k.vm('SCALE', base, scale=rng(q, 0, 1, .52, 1)); R = plus(R, mul(rng(q, 0, 1, 1, 0), .1))
    base = k.vm('SCALE', base, scale=mul(rng(noise(.5, 4, 1), .3, .7, 1 - c['big'], 1 + c['big']), rng(noise(30, 2, 2), .3, .7, 1 - c['speck'], 1 + c['speck'])))
    paint = None        # where a decal lies
    for i, q in enumerate(shape.decals if shape else ()):
        if q['only'] and name not in q['only']: continue
        n0 = {'+z': (0, 0, 1), '-z': (0, 0, -1), '+x': (1, 0, 0), '-x': (-1, 0, 0), '+y': (0, 1, 0), '-y': (0, -1, 0)}[q['face']] if not q['normal'] else q['normal']
        n0 = Vector(n0).normalized(); up = Vector((0, 1, 0)) if abs(n0.y) < .9 else Vector((0, 0, -1)); ux = up.cross(n0).normalized(); up = n0.cross(ux)
        a = math.radians(q['rot']); ux, up = ux * math.cos(a) + up * math.sin(a), up * math.cos(a) - ux * math.sin(a); B = lambda v: tuple(P(*v))
        d = k.vm('SUBTRACT', tc, B(q['at'])); u = plus(mul(k.vm('DOT_PRODUCT', d, B(ux)), 1 / q['size'][0]), .5); v = plus(mul(k.vm('DOT_PRODUCT', d, B(up)), 1 / q['size'][1]), .5)
        t = nd('TexImage'); t.image = img(f"{ART}/{q['pic']}.png"); t.extension = 'CLIP'; k.L(k.vec(u, v, 0), t.inputs[0])
        al = mul(t.outputs[1], mul(M('LESS_THAN', M('ABSOLUTE', k.vm('DOT_PRODUCT', d, B(n0))), q['depth']), M('GREATER_THAN', k.vm('DOT_PRODUCT', nrm, B(n0)), .35)))
        if q['cut']: d = mul(al, -q['cut']); H = plus(H, d) if H is not None else d
        if q['worn']: al = mul(al, rng(noise(7, 6, 40 + i, rough=.7), .30 + q['worn'] * .24, .36 + q['worn'] * .24))
        al = mul(al, q['k']); base = mix(al, base, lin(q['col']) if q['col'] else t.outputs[0]); paint = al if paint is None else M('MAXIMUM', paint, al)
    edge = None
    if c['wear'] or c['rust']:
        bv = nd('Bevel'); bv.samples = 6; bv.inputs[0].default_value = .05; edge = rng(k.vm('DOT_PRODUCT', bv.outputs[0], geo.outputs['True Normal']), .985, .86); er = nd('Math', operation='ADD'); er.name = 'EDX'; k.L(edge, er.inputs[0]); er.inputs[1].default_value = 0
        edge = mul(edge if direct else baked('EDI'), rng(AO, .40, .72))
    if c['scr']:        # scratches of real use: our own picture art/scratch.png
        q = k.vm('DOT_PRODUCT', photo(f'{ART}/scratch.png', True, 5.2), (1, 0, 0)); q = mul(mul(q, rng(noise(.9, 3, 60), .30, .62, .25, 1)), c['scr'] * 1.5); q = M('MINIMUM', q, 1); base = mix(q, base, lin(c['scrcol'] or c['wearcol'])); R = plus(R, mul(q, -.05))
    if c['wear']:
        w = mul(edge, rng(noise(5, 5, 3), .62 - c['wear'] * .45, .70 - c['wear'] * .35)); w = M('MAXIMUM', w, mul(rng(noise(9, 6, 8, (1, 1, .35)), .70, .74), c['wear'] * .4), clamp=True)
        base = mix(w, base, lin(c['wearcol'])); R = plus(R, mul(w, -.08)); H = plus(H, mul(w, -.004)) if H is not None else mul(w, -.004)
    if c['blister']:    # ((x, y, z), radius, strength): burnt paint: bubbles, bare brown steel, soot around it
        (bx, by, bz), br, bk = c['blister']; q = rng(k.vm('DISTANCE', tc, tuple(P(bx, by, bz))), br, br * .25, 0, 1, True); q = mul(plus(q, mul(plus(noise(1.4, 5, 71), -.5), .9)), bk)
        soot = rng(q, .06, .60); bare = rng(plus(q, mul(plus(noise(4, 7, 72, rough=.72), -.5), 1.1)), .56, .62); f = f'{SRC}/rusty_metal_04/'; pc = photo(f + 'Diffuse.jpg', False, 3.4); mc = mean(f + 'Diffuse.jpg'); pc = k.vm('MULTIPLY', pc, tuple(1 / max(1e-4, v) for v in mc))
        steel = mix(rng(noise(1.6, 6, 73, rough=.7), .38, .62), lin((92, 58, 40)), lin((88, 84, 80))); steel = k.vm('MULTIPLY', steel, mix(.85, (1, 1, 1), pc)); base = mix(mul(soot, .80), base, lin((25, 23, 22))); base = mix(bare, base, steel); base = mix(mul(rng(noise(2.6, 5, 74), .45, .70), mul(bare, .7)), base, lin((30, 26, 24)))
        R = plus(R, mul(soot, .25)); vo = nd('TexVoronoi'); vo.inputs['Scale'].default_value = 9; k.L(tc, vo.inputs[0]); b = mul(mul(rng(vo.outputs['Distance'], .5, .1, 0, 1, True), mul(rng(q, .2, .45), rng(q, .75, .5))), .02); b = plus(b, mul(bare, -.012)); H = plus(H, b) if H is not None else b
    if c['rust']:
        rn = noise(1.3, 7, 4, rough=.62); r = rng(plus(rn, mul(edge, .16)), .74 - c['rust'] * .30, .80 - c['rust'] * .28, smooth=True); f = f'{SRC}/rusty_metal_04/'
        rc = mix(noise(7, 6, 41, rough=.7), lin((92, 52, 32)), lin((52, 36, 28))); base = mix(mul(r, .92), base, rc); R = plus(R, mul(r, .28)); q = mul(mul(r, noise(22, 4, 42)), .012); H = plus(H, q) if H is not None else q
        if c['drip']: base = mix(mul(rng(noise(3.2, 3, 6, (1, 1, .10)), .60, .74), c['rust'] * .55), base, lin((74, 48, 34)))
    if c['drip']: q = mul(rng(noise(4.5, 4, 5, (1, 1, .07)), .52, .75), c['drip']); base = mix(q, base, lin((26, 26, 26))); R = plus(R, mul(q, .10))
    if c['grime']: q = mul(mul(rng(AO, .92, .35), rng(noise(3, 5, 7), .25, .7, .35, 1)), c['grime']); base = mix(q, base, lin(c['grimecol'])); R = plus(R, mul(q, .18))
    if c['foot']: q = mul(rng(plus(h, mul(noise(2.2, 5, 9), -c['foot'] * 1.1)), c['foot'] * .35, -c['foot'] * .35), .75); q = M('MAXIMUM', q, 0); base = mix(q, base, lin(c['footcol'])); R = plus(R, mul(q, .22))
    if c['dust']: q = mul(mul(rng(NX[2], .55, .9), rng(noise(2.3, 5, 14, rough=.65), .30, .62)), c['dust']); base = mix(q, base, lin(c['dustcol'])); R = plus(R, mul(q, .3))
    for q in (shape.touches if shape else ()):
        if q['only'] and name not in q['only']: continue
        t = mul(rng(k.vm('DISTANCE', tc, tuple(P(*q['at']))), q['r'], q['r'] * .3, 0, 1, True), mul(rng(noise(4, 4, 33), .25, .65, .4, 1), q['k'])); base = mix(t, base, k.vm('SCALE', base, scale=1.55)); R = plus(R, mul(t, -.16))
    if c['chrome']:
        cr = nd('ValToRGB'); cr.color_ramp.interpolation = 'EASE'; el = cr.color_ramp.elements; el[0].position = 0; el[0].color = (.42,) * 3 + (1,); el[1].position = 1; el[1].color = (1.05,) * 3 + (1,)
        for ps, v in ((.34, .24), (.47, .20), (.55, .75), (.66, 1.55), (.82, 1.25)): e = el.new(ps); e.color = (v,) * 3 + (1,)
        k.L(rng(plus(NX[2], mul(plus(noise(2.2, 3, 81), -.5), .22)), -1, 1), cr.inputs[0]); base = mix(c['chrome'], base, k.vm('MULTIPLY', base, cr.outputs[0]))
    if c['ao']: base = k.vm('SCALE', base, scale=rng(AO, 0, 1, 1 - c['ao'], 1))
    R = plus(R, rng(noise(1.7, 4, 11), .3, .7, -.05, .05)); R = M('MINIMUM', M('MAXIMUM', R, .06), .95)
    q = mul(noise(40, 3, 12), c['fine']); H = plus(H, q) if H is not None else q
    if c['weave']:      # threads
        a, b = [mul(M('SINE', mul(X[i], c['weave'])), .5) for i in (0, 2)]; q = mul(M('ABSOLUTE', plus(a, plus(b, mul(M('SINE', mul(X[1], c['weave'])), .5)))), .003); H = plus(H, q)
    if c['wrinkle']:    # folds of cloth
        dv = nd('TexNoise'); dv.inputs['Scale'].default_value = c['wrs'] * .5; k.L(tc, dv.inputs[0]); wv = k.vm('ADD', tc, k.vm('SCALE', dv.outputs[1], scale=.9)); n1 = nd('TexNoise'); n1.inputs['Scale'].default_value = c['wrs']; n1.inputs['Detail'].default_value = 1.5; k.L(wv, n1.inputs[0])
        q = M('ABSOLUTE', plus(n1.outputs[0], -.5)); q = rng(q, 0, .16, 0, 1, True); H = plus(H, mul(q, c['wrinkle'])); base = k.vm('SCALE', base, scale=rng(q, 0, 1, .80, 1.05))
    pr = nd('BsdfPrincipled'); pr.name = 'PR'; k.L(base, pr.inputs['Base Color']); k.put(pr.inputs['Roughness'], R)
    bp = nd('Bump'); bp.inputs['Strength'].default_value = 1; bp.inputs['Distance'].default_value = 1; k.L(H, bp.inputs['Height'])
    if c['round']: rv = nd('Bevel'); rv.name = 'ROUND'; rv.samples = 9; rv.inputs[0].default_value = c['round']; k.L(rv.outputs[0], bp.inputs['Normal'])
    k.L(bp.outputs[0], pr.inputs['Normal'])
    e = nd('Emission'); e.name = 'E'; o = nd('OutputMaterial'); o.name = 'O'; cc = nd('Mix', data_type='RGBA'); cc.name = 'CC'; cc.inputs[0].default_value = 0; k.L(base, cc.inputs[6]); rr = nd('CombineColor'); rr.name = 'RR'
    for i in range(3): k.put(rr.inputs[i], R)
    mt = nd('Math', operation='ADD'); mt.name = 'MT'; mv = float(MT)
    if mv and paint is not None: k.L(rng(paint, 0, 1, mv, 0), mt.inputs[0])
    else: mt.inputs[0].default_value = mv
    mt.inputs[1].default_value = 0; mm = nd('CombineColor'); mm.name = 'MM'
    for i in range(3): k.L(mt.outputs[0], mm.inputs[i])
    k.L(pr.outputs[0], o.inputs[0]); m.use_fake_user = True; MATS[key] = m; return m


def _mode(m, mode):
    n = m.node_tree.nodes; L = m.node_tree.links.new; src = {'C': 'CC', 'R': 'RR', 'M': 'MM', 'A': 'AOX', 'B': 'EDX'}.get(mode)
    if mode == 'N': L(n['PR'].outputs[0], n['O'].inputs[0]); return
    if src in n: L(n[src].outputs[2 if mode == 'C' else 'AO' if mode == 'A' else 0], n['E'].inputs[0])
    else:
        for q in list(n['E'].inputs[0].links): m.node_tree.links.remove(q)
        n['E'].inputs[0].default_value = (0, 0, 0, 1)
    L(n['E'].outputs[0], n['O'].inputs[0])


# ------------------------------------------------------------------------------------------------ pictures
def by_island(o, fn):
    """scales every island of the picture layout by fn(middle, normal) in studs: more pixels where people look"""
    from bpy_extras.mesh_utils import mesh_linked_uv_islands
    me = o.data; u = me.uv_layers[0].data
    for isl in mesh_linked_uv_islands(me):
        c = Vector(); n = Vector(); A = 0
        for i in isl: p = me.polygons[i]; c += p.center * p.area; n += p.normal * p.area; A += p.area
        c /= max(A, 1e-9); n = n.normalized() if n.length > 1e-9 else n; k = fn((c.x, c.z, -c.y), (n.x, n.z, -n.y))
        if k == 1: continue
        for i in isl:
            for l in me.polygons[i].loop_indices: u[l].uv = u[l].uv * k


def unwrap(obs, margin=.003, angle=60, weights=None, dens=None):
    new = [o for o in obs if not o.get('keepuv')]      # cloth keeps the layout of its flat sheet: no seams
    for o in new:
        while o.data.uv_layers: o.data.uv_layers.remove(o.data.uv_layers[0])
        o.data.uv_layers.new(name='UVMap')
    if new:
        activate(*new); bpy.ops.object.mode_set(mode='EDIT'); bpy.ops.mesh.select_all(action='SELECT')
        bpy.ops.uv.smart_project(angle_limit=math.radians(angle), island_margin=margin, area_weight=0, correct_aspect=False, scale_to_bounds=False); bpy.ops.object.mode_set(mode='OBJECT')
    activate(*obs); bpy.ops.object.mode_set(mode='EDIT'); bpy.ops.mesh.select_all(action='SELECT'); bpy.ops.uv.select_all(action='SELECT'); bpy.ops.uv.average_islands_scale(); bpy.ops.object.mode_set(mode='OBJECT')
    for o in obs:
        if weights and o.name in weights: weigh(o, weights[o.name])
        if dens and dens.get(o.name): by_island(o, dens[o.name])
    pack(obs, margin)


def weigh(o, k):
    """this object gets k times as many pixels per stud"""
    u = o.data.uv_layers[0].data; a = np.empty(len(u) * 2, np.float32); u.foreach_get('uv', a); a *= k; u.foreach_set('uv', a)


def pack(obs, margin=.003, shape='CONCAVE'):
    activate(*obs); bpy.ops.object.mode_set(mode='EDIT'); bpy.ops.mesh.select_all(action='SELECT'); bpy.ops.uv.select_all(action='SELECT')
    bpy.ops.uv.pack_islands(rotate=True, rotate_method='AXIS_ALIGNED', margin=margin, margin_method='SCALED', shape_method=shape); bpy.ops.object.mode_set(mode='OBJECT')


def density(o, size=1024):
    """picture pixels per stud: (all, worst island is not looked at)"""
    me = o.data; me.calc_loop_triangles(); u = me.uv_layers[0].data; A = B = 0
    for t in me.loop_triangles:
        a, b, c = [u[i].uv for i in t.loops]; A += abs((b - a).cross(c - a)) / 2; B += t.area
    return math.sqrt(A * size * size / max(B, 1e-9))


def report(obs, size=1024):
    tot = 0
    for o in obs: n = tris(o); tot += n; print(f'  {o.name:18s} {n:5d} tris  {density(o, size):5.0f} px/stud  hidden faces taken: {o.get("hidden", 0)}')
    print('  all', tot, 'used', round(sum(density(o, 1) ** 2 * sum(p.area for p in o.data.polygons) for o in obs), 2), flush=True)


def bake(set_, obs, size=1024, nsize=1024, rsize=512, spp=6, ground=True, only='CNR', mirror=(), highs=None, msize=512, reach=(.05, .14)):
    """all objects share one picture set. mirror = halves (x > 0) that get their other half as a shadow giver. highs = {low object: fine object}: these get everything from the fine one (cloth)"""
    highs = highs or {}; plain = [o for o in obs if o not in highs]
    from PIL import Image
    S = bpy.context.scene; extra = []; x = 0; keep = {}
    for o in obs:
        w = max(o.dimensions.x, o.dimensions.y) + 3; keep[o] = o.location.copy(); o.location.x += x + w / 2; x += w
        if o.name in mirror: q = o.copy(); q.scale = (-1, 1, 1); S.collection.objects.link(q); extra.append(q)
    for o, h in highs.items(): h.location = o.location
    if ground: bpy.ops.mesh.primitive_plane_add(size=1, location=(x / 2, 0, -.02)); g = bpy.context.object; g.scale = (x * 2 + 20, x + 60, 1); extra.append(g)
    mats = {s.material for o in [*obs, *highs.values()] for s in o.material_slots}; quick = any('AOI' in m.node_tree.nodes for m in mats)
    todo = (['A'] if quick else []) + (['B'] if quick and any('EDI' in m.node_tree.nodes for m in mats) else []) + list(only)
    for mode in todo:
        sz = {'C': size, 'N': nsize, 'R': rsize, 'M': msize, 'A': size // 2, 'B': size}[mode]
        if mode in 'AB':
            for m in mats:
                q = m.node_tree.nodes.get({'A': 'AOX', 'B': 'Bevel'}[mode])
                if mode == 'A' and q: q.samples = 22
                if mode == 'B' and q: q.samples = 5
        if mode == 'N' and quick and not highs:      # one look per point, so the round edges need more rays
            for m in mats:
                q = m.node_tree.nodes.get('ROUND')
                if q: q.samples = 15
        im = bpy.data.images.new(f'{set_}_{mode}', sz, sz, alpha=False); im.colorspace_settings.name = 'sRGB' if mode == 'C' else 'Non-Color'
        for m in mats:
            n = m.node_tree.nodes; t = n.get('BAKE') or n.new('ShaderNodeTexImage'); t.name = 'BAKE'; t.image = im; n.active = t; t.select = True; _mode(m, mode)
        S.cycles.samples = {'C': (2 if any('|' in m.name for m in mats) else 1) if quick and not highs else spp, 'R': 1, 'N': 1 if quick and not highs else 2, 'M': 1, 'A': 1, 'B': 1}[mode]; kind = 'NORMAL' if mode == 'N' else 'EMIT'
        for h in highs.values(): h.hide_render = True
        if mode in 'AB' and not plain: continue
        if plain: activate(*plain); bpy.ops.object.bake(type=kind, margin=max(4, sz // 128), use_clear=True)
        for o, h in highs.items() if mode not in 'AB' else ():
            h.hide_render = False; activate(o, h); bpy.ops.object.bake(type=kind, margin=3 if plain or len(highs) > 1 else 8, use_clear=not plain and o is list(highs)[0], use_selected_to_active=True, cage_extrusion=reach[0], max_ray_distance=reach[1]); h.hide_render = True
        a = np.empty(sz * sz * 4, np.float32); im.pixels.foreach_get(a); a = a.reshape(sz, sz, 4)
        if mode in 'AB':    # kept only for the next pictures; a little softer, the rays are few
            from PIL import ImageFilter
            g = np.asarray(Image.fromarray((np.clip(a[..., 0], 0, 1) * 255 + .5).astype(np.uint8)).filter(ImageFilter.GaussianBlur(.8 if mode == 'A' else .5))).astype(np.float32) / 255; a[..., :3] = g[..., None]; a[..., 3] = 1; im.pixels.foreach_set(a.ravel()); im.update()
            for m in mats:
                q = m.node_tree.nodes.get('AOI' if mode == 'A' else 'EDI')
                if q: q.image = im
        else: save_pic(set_, mode, a[::-1, :, :3])
        print('baked', set_, mode, clock(), flush=True)
    for o in extra: bpy.data.objects.remove(o)
    for o in highs.values(): o.location = (0, 0, 0)
    for o in obs: o.location = keep[o]


def save_pic(set_, mode, a):
    from PIL import Image
    a = np.clip(a, 0, 1) * 255 + .5; pic = Image.fromarray(a.astype(np.uint8)); pic = pic.convert('L') if mode in 'RM' else pic; pic.save(f'{TEX}/{sname(set_)}_{mode}.png', optimize=True)
    with locked(): d = manifest(); d['sets'][sname(set_)] = pics(sname(set_)); save_manifest(d)


def final(set_): n = 'T_' + set_; return bpy.data.materials.get(n) or bpy.data.materials.new(n)


def finish(o, set_):
    """after baking: one empty material with the name of the picture set"""
    o.data.materials.clear(); o.data.materials.append(final(set_)); o.data.polygons.foreach_set('material_index', [0] * len(o.data.polygons))
    if 'part' in o.data.attributes: o.data.attributes.remove(o.data.attributes['part'])
    return o


# ------------------------------------------------------------------------------------------------ putting baked things together
def place(x=0, y=0, z=0, yaw=0, rot=None, scale=1):
    R = (CONV @ rot @ CONV.inverted()).to_4x4() if rot else Matrix.Rotation(math.radians(yaw), 4, 'Z')
    return Matrix.Translation(P(x, y, z)) @ R @ (Matrix.Diagonal((scale[0], scale[2], scale[1], 1)) if isinstance(scale, (tuple, list)) else Matrix.Scale(scale, 4))


def copies(items, name):
    """many baked objects as one mesh: items = [(object, matrix)]"""
    out = []
    for o, M in items:
        c = o.copy(); c.data = o.data.copy(); bpy.context.scene.collection.objects.link(c); out.append(c)
        if max(abs(a - b) for p, q in zip(M, Matrix.LocRotScale(*M.decompose())) for a, b in zip(p, q)) > 1e-4: c.matrix_world = Matrix.Identity(4); c.data.transform(M)      # pushed sideways: an object can not hold that, its points can
        else: c.matrix_world = M
    return join(out, name)


def join(obs, name):
    activate(*obs); bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
    if len(obs) > 1: bpy.ops.object.join()
    o = bpy.context.view_layer.objects.active; o.name = name; o.data.name = name; return o


def mirrored(o, name=None, axis='X'):
    """the other half of a baked thing (x changed), same picture"""
    c = o.copy(); c.data = o.data.copy(); bpy.context.scene.collection.objects.link(c); c.data.transform(Matrix.Scale(-1, 4, {'X': (1, 0, 0), 'Z': (0, 1, 0)}[axis])); c.data.flip_normals()
    if name: c.name = name
    return c


def both(o):
    """a thin sheet gets its second side, with the same picture"""
    bm = bmesh.new(); bm.from_mesh(o.data); r = bmesh.ops.duplicate(bm, geom=bm.faces[:]); bmesh.ops.reverse_faces(bm, faces=[g for g in r['geom'] if isinstance(g, bmesh.types.BMFace)]); bm.to_mesh(o.data); bm.free(); return o


def tidy(o, floor=True, sharp=38, rays=40, front=False):
    """after joining: take away what nobody can see, then new soft edges"""
    hide_cull(o, floor, False, rays, front=front); return soft(o, sharp)


def tumble(sizes, starts, walls, frames=110, gravity=33, friction=.7):
    """lets boxes fall (Blender's own physics): sizes = [(x, y, z)], starts = [matrix], walls = [(at, size)] that stand still. Gives back the matrices"""
    S = bpy.context.scene; made = []
    if not S.rigidbody_world: bpy.ops.rigidbody.world_add()
    S.gravity = (0, 0, -gravity); S.rigidbody_world.enabled = True; S.rigidbody_world.substeps_per_frame = 20; S.rigidbody_world.solver_iterations = 20; S.frame_set(1)
    def cube(size, M, kind):
        me = bpy.data.meshes.new('t'); bm = bmesh.new(); bmesh.ops.create_cube(bm, size=1)
        for v in bm.verts: v.co = Vector((v.co.x * size[0], v.co.y * size[2], v.co.z * size[1]))
        bm.to_mesh(me); bm.free(); o = bpy.data.objects.new('t', me); S.collection.objects.link(o); o.matrix_world = M; activate(o); bpy.ops.rigidbody.object_add(type=kind); b = o.rigid_body; b.collision_shape = 'BOX'; b.friction = friction; b.restitution = 0; b.use_margin = True; b.collision_margin = .004
        if kind == 'ACTIVE': b.mass = 1; b.linear_damping = .2; b.angular_damping = .4
        made.append(o); return o
    st = [cube(z, place(*a), 'PASSIVE') for a, z in walls]; ac = [cube(z, M, 'ACTIVE') for z, M in zip(sizes, starts)]
    S.rigidbody_world.point_cache.frame_end = frames + 5; S.frame_end = frames + 5
    for i in range(1, frames + 1): S.frame_set(i)
    dg = bpy.context.evaluated_depsgraph_get(); out = [o.evaluated_get(dg).matrix_world.copy() for o in ac]
    bpy.ops.rigidbody.world_remove()
    for o in made: bpy.data.objects.remove(o)
    S.frame_set(1); return out


def cloth(o, hard, frames=45, quality=6, mass=.3, tension=15, bending=.5, gap=.02, friction=12, gravity=33, pressure=0, pin=None, selfhit=False, damping=3):
    """lets a sheet fall over hard things (Blender's own cloth). Gives back a new mesh object with the folds"""
    S = bpy.context.scene; S.gravity = (0, 0, -gravity); S.frame_start = 1; S.frame_end = frames
    for h in hard:
        activate(h); bpy.ops.object.modifier_add(type='COLLISION'); h.collision.thickness_outer = gap; h.collision.thickness_inner = .1; h.collision.cloth_friction = friction; h.collision.use_culling = False
    m = o.modifiers.new('cl', 'CLOTH'); c = m.settings; c.quality = quality; c.mass = mass; c.air_damping = 1; c.tension_stiffness = c.compression_stiffness = tension; c.shear_stiffness = tension * .4; c.bending_stiffness = bending
    c.tension_damping = c.compression_damping = c.shear_damping = damping; c.bending_damping = .5
    if pin: c.vertex_group_mass = pin
    if pressure: c.use_pressure = True; c.uniform_pressure_force = pressure
    k = m.collision_settings; k.distance_min = gap; k.collision_quality = 3; k.use_self_collision = selfhit; k.self_distance_min = gap * .7; m.point_cache.frame_start = 1; m.point_cache.frame_end = frames
    for i in range(1, frames + 1): S.frame_set(i)
    me = bpy.data.meshes.new_from_object(o.evaluated_get(bpy.context.evaluated_depsgraph_get())); q = bpy.data.objects.new(o.name + '_cloth', me); S.collection.objects.link(q)
    if o.get('keepuv'): q['keepuv'] = 1
    bpy.data.objects.remove(o)
    for h in hard: h.modifiers.clear()
    S.frame_set(1)
    for p in me.polygons: p.use_smooth = True
    return q


def body(name, v, f, mats=(), smooth=True, where=None, uv=None):
    """mesh object straight from points in studs. uv = for every face its picture points: this layout is kept"""
    me = bpy.data.meshes.new(name); me.from_pydata([P(*p) for p in v], [], f); me.update(); o = bpy.data.objects.new(name, me); bpy.context.scene.collection.objects.link(o)
    if uv: me.uv_layers.new(name='UVMap').data.foreach_set('uv', [c for q in uv for p in q for c in p]); o['keepuv'] = 1
    for m in mats: me.materials.append(MAT(m, f'{name}|' if where else '', where, True))
    for p in me.polygons: p.use_smooth = smooth
    return o


def lowof(high, name, target, sharp=60, floor=False):
    """light copy of a fine cloth: fewer triangles, same shape"""
    o = high.copy(); o.data = high.data.copy(); o.name = name; o.data.name = name; bpy.context.scene.collection.objects.link(o); d = o.modifiers.new('d', 'DECIMATE'); d.ratio = target / max(1, tris(high)); d.use_collapse_triangulate = True; apply(o)
    if floor: hide_cull(o, True)
    return soft(o, sharp)


def slim(o, target, sharp=38):
    """fewer triangles, the picture stays where it is"""
    n = tris(o)
    if n <= target: return o
    d = o.modifiers.new('c', 'DECIMATE'); d.ratio = target / n; d.use_collapse_triangulate = True; apply(o); soft(o, sharp); return o


def soft(o, sharp=38):
    if o.data.has_custom_normals: activate(o); bpy.ops.mesh.customdata_custom_splitnormals_clear()
    for p in o.data.polygons: p.use_smooth = True
    o.data.set_sharp_from_angle(angle=math.radians(sharp)); o.modifiers.new('wn', 'WEIGHTED_NORMAL').keep_sharp = True; apply(o); return o


# ------------------------------------------------------------------------------------------------ files
MF = OUT + '/models.json'


def manifest():
    if os.path.exists(MF): return json.load(open(MF))
    return {'about': {}, 'sets': {}, 'models': []}


def save_manifest(d): t = MF + f'.{os.getpid()}.tmp'; json.dump(d, open(t, 'w'), indent=1); os.replace(t, MF)


@contextlib.contextmanager
def locked():
    """two of my programs may write models.json at the same time: read, change and save inside of this"""
    with open(WORK + '/models.lock', 'w') as f: fcntl.flock(f, fcntl.LOCK_EX); yield


def pics(s): return {k: f'tex/{s}_{k}.png' for k in 'CNRM' if os.path.exists(f'{TEX}/{s}_{k}.png')}


def bounds(o):
    v = np.empty(len(o.data.vertices) * 3, np.float32); o.data.vertices.foreach_get('co', v); v = v.reshape(-1, 3); r = np.stack([v[:, 0], v[:, 2], -v[:, 1]], 1); return r.min(0), r.max(0)


def hinge(h, r3):
    """one form for all moving parts: kind turn (degrees round axis), slide (studs along axis), swing, spin, dial, scale; open = [shut, open], 0 = as built"""
    o = {'mesh': h['mesh'], 'at': r3(h['at'])}
    if h.get('with'): o['with'] = h['with']
    if 'slide' in h: v = Vector(h['slide']); o.update(kind='slide', axis=r3(v.normalized()), open=[0, round(v.length, 3)])
    elif 'scale' in h: o.update(kind='scale', open=[[1, 1, 1], h['scale']])
    else:
        o['axis'] = h['axis']
        if 'swing' in h: o.update(kind='swing', open=[-h['swing'], h['swing']])
        elif 'spin' in h: o.update(kind='spin', open=[0, 360], speed=h['spin'])
        elif 'step' in h: o.update(kind='dial', open=[0, 360], step=h['step'])
        elif 'shut' in h: o.update(kind='turn', open=[h['shut'], 0])
        else: o.update(kind='turn', open=[0, h.get('open', h.get('turn', 0))])
    if h.get('collider'): o['collider'] = {'at': h['collider'][0], 'size': h['collider'][1]}
    if h.get('note'): o['note'] = h['note']
    return o


def write(name, meshes, colliders=(), hinges=(), lights=(), tags=(), attrs=None, pivot='middle of the foot', note='', group='money', shadow=True):
    """meshes = {name: (object, how)}; how = {'set': 'Safe'} or {'color': [r, g, b], 'material': 'Neon', 'transparency': t}, more keys go into the file as they are.
    colliders = [(at, size[, yaw])], hinges = see hinge(), lights = [{at, kind, color, ...}]"""
    r3 = lambda v: [round(float(q), 4) + 0.0 for q in v]; info = {}; tot = 0; los = []; his = []; obs = []
    for pn, (o, how) in meshes.items():
        o.data.validate(); lo, hi = bounds(o); n = tris(o); tot += n; assert 0 < n < 20000, (name, pn, n); assert max(hi - lo) <= 20.01, (name, pn, hi - lo)
        how = {**how, 'set': sname(how['set'])} if how.get('set') else how; los.append(lo); his.append(hi); info[pn] = {**how, 'triangles': n, 'size': r3(hi - lo), 'offset': r3((hi + lo) / 2)}
        if how.get('set'): finish(o, how['set'])
        obs.append((pn, o))
    lo, hi = np.min(los, 0), np.max(his, 0); qs = []
    for pn, o in obs:    # turned by 180 degrees for the importer, own middle as origin
        q = o.copy(); q.data = o.data.copy(); bpy.context.scene.collection.objects.link(q); q.data.transform(Matrix.Rotation(math.pi, 4, 'Z')); qs.append((pn, o, q))
    for pn, o, q in qs: o.name = '_src_' + pn
    for pn, o, q in qs:
        t = bpy.data.objects.get(pn)
        if t and t is not q: t.name = '_old_' + pn
        q.name = pn; q.data.name = pn; assert q.name == pn, (name, pn, q.name)
        while len(q.data.uv_layers) > 1: q.data.uv_layers.remove(q.data.uv_layers[-1])
        m = q.modifiers.new('t', 'TRIANGULATE'); m.quad_method = 'FIXED'; m.ngon_method = 'BEAUTY'; m.keep_custom_normals = True; apply(q)     # the same triangles everywhere
    activate(*[q for *_, q in qs]); bpy.ops.object.origin_set(type='ORIGIN_GEOMETRY', center='BOUNDS')
    bpy.ops.export_scene.fbx(filepath=f'{OUT}/{name}.fbx', use_selection=True, apply_unit_scale=True, global_scale=1.0, object_types={'MESH'}, mesh_smooth_type='FACE', use_tspace=False, add_leaf_bones=False, bake_anim=False, path_mode='STRIP')
    for pn, o, q in qs: bpy.data.objects.remove(q)
    for pn, o, q in qs: o.name = pn
    sets = {h['set'] for h in info.values() if h.get('set')}
    e = {'name': name, 'file': name + '.fbx', 'group': group, 'size': r3(hi - lo), 'low': r3(lo), 'high': r3(hi), 'foot': r3(lo)[1], 'triangles': tot, 'pivot': pivot, 'meshes': info, 'textures': sorted(sets),
         'colliders': [{'at': r3(c[0]), 'size': r3(c[1]), 'yaw': c[2] if len(c) > 2 else 0} for c in colliders], 'hinges': [hinge(h, r3) for h in hinges],
         'lights': [{**l, 'at': r3(l['at'])} for l in lights], 'tags': list(tags), 'kind': (attrs or {}).get('Kind', ''), 'attributes': attrs or {}, 'castShadow': shadow}
    if note: e['note'] = note
    with locked():
        d = manifest(); d['sets'].update({s: pics(s) for s in sets if s.startswith('MN_')}); d['models'] = [m for m in d['models'] if m['name'] != name] + [e]; d['models'].sort(key=lambda m: (m['group'], m['name'])); save_manifest(d)
    print('wrote', name, tot, 'tris', e['size'], {k: v['triangles'] for k, v in info.items()}, flush=True); return e


# ------------------------------------------------------------------------------------------------ steps of a file: python file.py uv | C | N | R | M | write [names]
DENS = {}


def unit(U, name, dens=None, **k):
    """@unit(U, 'Pew'): the function fills a Shape, k goes to Shape.obj. dens = fn(middle, normal): how many pixels an island gets"""
    def d(f): s = Shape(); f(s); U[name] = (s, k); DENS[name] = dens; return f
    return d


def front(a=1.5, side=.8, back=.35, top=.7, inside=None):
    """usual share of pixels: front (+z), sides, back, top and underside"""
    return lambda c, n: a if n[2] > .6 else back if n[2] < -.6 else top if abs(n[1]) > .6 else side


def steps(set_, U, weights, writer, size=1024, nsize=1024, rsize=512, spp=4, margin=.003, mirror=(), angle=60, made=None, reach=(.05, .14)):
    """the same way for all files: uv = make the shapes and pack them, C N R M = bake pictures (CNR = all in one go), write = FBX files, shape = uv + write, all = everything. made() gives more objects: {name: (light object, fine object or None)}"""
    f = f'{BL}/{set_}.blend'; m = sys.argv[1] if len(sys.argv) > 1 else 'all'
    if m in ('uv', 'shape', 'all'):
        reset(); obs = [s.obj(n, **k) for n, (s, k) in U.items()]
        if made:
            for n, (lo, hi) in made().items():
                lo.name = n; obs.append(lo)
                if hi: hi.name = n + '_fine'
        bpy.context.scene['names'] = ','.join(o.name for o in obs); print('shapes', clock(), flush=True); unwrap(obs, margin, angle, weights, DENS); report(obs, size); bpy.ops.wm.save_as_mainfile(filepath=f); print('packed', clock(), flush=True)
    if m == 'all' or all(q in 'CNRM' for q in m):
        if m != 'all': reset(); bpy.ops.wm.open_mainfile(filepath=f)
        s = bpy.context.scene; s.render.threads_mode = 'FIXED'; s.render.threads = THREADS
        names = (s.get('names') or ','.join(U)).split(','); fine = {bpy.data.objects[n]: bpy.data.objects[n + '_fine'] for n in names if n + '_fine' in bpy.data.objects}
        bake(set_, [bpy.data.objects[n] for n in names], size, nsize, rsize, spp, only='CNR' if m == 'all' else m, mirror=mirror, highs=fine, reach=reach)
    if m in ('write', 'shape', 'all'):
        if m == 'write': reset(); bpy.ops.wm.open_mainfile(filepath=f)
        sys.argv = sys.argv[:1] + ['write'] + sys.argv[2:]
        names = (bpy.context.scene.get('names') or ','.join(U)).split(','); [finish(bpy.data.objects[n], set_) for n in names]
        writer({n: bpy.data.objects[n] for n in names})
        for q in filter(None, os.environ.get('LOOK', '').split('|')): import look; look.view(q.split()); print('picture', q.split()[0], clock(), flush=True)     # LOOK="OUT.png NAME,NAME yaw=20|OUT2.png ..": pictures at the end
