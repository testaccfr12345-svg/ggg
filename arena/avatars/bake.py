import sys, json, math, random, bpy, bmesh, numpy as np
from mathutils import Vector
from PIL import Image, ImageDraw, ImageFilter

A = json.load(open(sys.argv[-1]))
S = 2
W, H = 585, 559
PW, PH = W * S, H * S
PPS = 64 * S
TORSO = {'U': (231, 8, 128, 64), 'F': (231, 74, 128, 128), 'D': (231, 204, 128, 64), 'R': (165, 74, 64, 128), 'L': (361, 74, 64, 128), 'B': (427, 74, 128, 128)}
RA = {'U': (217, 289, 64, 64), 'L': (19, 355, 64, 128), 'B': (85, 355, 64, 128), 'R': (151, 355, 64, 128), 'F': (217, 355, 64, 128), 'D': (217, 485, 64, 64)}
LA = {'U': (308, 289, 64, 64), 'F': (308, 355, 64, 128), 'L': (374, 355, 64, 128), 'B': (440, 355, 64, 128), 'R': (506, 355, 64, 128), 'D': (308, 485, 64, 64)}
SIDES = ('F', 'B', 'L', 'R')


def frame(k, sz):
    x, y, z = [s / 2 for s in sz]
    return {
        'F': ((-x, -y, -z), (1, 0, 0), (0, 0, 1), (0, -1, 0), sz[0], sz[2]),
        'B': ((x, y, -z), (-1, 0, 0), (0, 0, 1), (0, 1, 0), sz[0], sz[2]),
        'R': ((-x, y, -z), (0, -1, 0), (0, 0, 1), (-1, 0, 0), sz[1], sz[2]),
        'L': ((x, -y, -z), (0, 1, 0), (0, 0, 1), (1, 0, 0), sz[1], sz[2]),
        'U': ((-x, -y, z), (1, 0, 0), (0, 1, 0), (0, 0, 1), sz[0], sz[1]),
        'D': ((-x, y, -z), (1, 0, 0), (0, -1, 0), (0, 0, -1), sz[0], sz[1]),
    }[k]


class Part:
    def __init__(s, name, center, size, reg):
        s.name, s.c, s.size, s.reg = name, Vector(center), size, reg

    def pt(s, k, a, b, lift=0.0):
        o, U, V, N, w, h = frame(k, s.size)
        return s.c + Vector(o) + Vector(U) * a + Vector(V) * b + Vector(N) * lift

    def n(s, k):
        return Vector(frame(k, s.size)[3])

    def dims(s, k):
        f = frame(k, s.size)
        return f[4], f[5]

    def pix(s, k, a, b):
        rx, ry, rw, rh = s.reg[k]
        w, h = s.dims(k)
        return ((rx + a / w * rw) * S, (ry + (1 - b / h) * rh) * S)

    def rect(s, k):
        rx, ry, rw, rh = s.reg[k]
        return (rx * S, ry * S, (rx + rw) * S, (ry + rh) * S)


def srgb(c):
    return tuple(((v / 255) ** 2.2) for v in c) + (1,)


sc = None


def reset():
    global sc
    bpy.ops.wm.read_factory_settings(use_empty=True)
    sc = bpy.context.scene
    sc.render.engine = 'CYCLES'
    sc.cycles.device = 'CPU'
    w = bpy.data.worlds.new('w')
    sc.world = w
    w.use_nodes = True
    w.node_tree.nodes['Background'].inputs[0].default_value = (1, 1, 1, 1)
    w.light_settings.distance = 0.35


MATS = {}


def col_mat(c):
    key = tuple(c)
    if key in MATS:
        return MATS[key]
    m = bpy.data.materials.new('c%d_%d_%d' % key)
    m.use_nodes = True
    b = m.node_tree.nodes['Principled BSDF']
    b.inputs['Base Color'].default_value = srgb(c)
    b.inputs['Roughness'].default_value = 0.8
    MATS[key] = m
    return m


HIGH = []


def link(me, name, mat, bevel=0.0):
    o = bpy.data.objects.new(name, me)
    sc.collection.objects.link(o)
    o.data.materials.append(mat)
    if bevel > 0:
        bv = o.modifiers.new('b', 'BEVEL')
        bv.width = bevel
        bv.segments = 2
        bv.limit_method = 'ANGLE'
    for p in o.data.polygons:
        p.use_smooth = True
    HIGH.append(o)
    return o


def slab(part, k, poly, depth, color, lift=0.0, bevel=0.01):
    bm = bmesh.new()
    vs = [bm.verts.new(part.pt(k, a, b, lift)) for a, b in poly]
    f = bm.faces.new(vs)
    r = bmesh.ops.extrude_face_region(bm, geom=[f])
    nv = [e for e in r['geom'] if isinstance(e, bmesh.types.BMVert)]
    bmesh.ops.translate(bm, vec=part.n(k) * depth, verts=nv)
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces[:])
    me = bpy.data.meshes.new('slab')
    bm.to_mesh(me)
    bm.free()
    return link(me, 'slab', col_mat(color), bevel)


def box(part, k, a0, b0, a1, b1, depth, color, lift=0.0, bevel=0.01):
    return slab(part, k, [(a0, b0), (a1, b0), (a1, b1), (a0, b1)], depth, color, lift, bevel)


def disc(part, k, a, b, r, depth, color, lift=0.0):
    poly = [(a + r * math.cos(t * math.pi / 8), b + r * math.sin(t * math.pi / 8)) for t in range(16)]
    return slab(part, k, poly, depth, color, lift, 0.006)


def band(part, b0, b1, grow, color, bevel=0.02):
    sx, sy, sz = part.size
    bm = bmesh.new()
    bmesh.ops.create_cube(bm, size=1.0)
    for v in bm.verts:
        v.co.x *= sx + 2 * grow
        v.co.y *= sy + 2 * grow
        v.co.z *= b1 - b0
    bmesh.ops.translate(bm, vec=part.c + Vector((0, 0, -sz / 2 + (b0 + b1) / 2)), verts=bm.verts[:])
    me = bpy.data.meshes.new('band')
    bm.to_mesh(me)
    bm.free()
    return link(me, 'band', col_mat(color), bevel)


class Maps:
    def __init__(s):
        s.fimg = Image.new('F', (PW, PH), 0.0)
        s.simg = Image.new('F', (PW, PH), 0.0)
        s.fd = ImageDraw.Draw(s.fimg)
        s.sd = ImageDraw.Draw(s.simg)
        s.alb = Image.new('RGB', (PW, PH), (0, 0, 0))
        s.ad = ImageDraw.Draw(s.alb)
        s.stitches = []

    def fold(s, part, k, pts, width=0.06, amp=1.0):
        s.fd.line([part.pix(k, a, b) for a, b in pts], fill=amp, width=max(1, int(width * PPS)), joint='curve')

    def seam(s, part, k, pts, width=0.022, amp=1.0):
        s.sd.line([part.pix(k, a, b) for a, b in pts], fill=amp, width=max(1, int(width * PPS)))

    def fill(s, part, k, color):
        s.ad.rectangle(part.rect(k), fill=color)

    def poly(s, part, k, pts, color):
        s.ad.polygon([part.pix(k, a, b) for a, b in pts], fill=color)

    def stitch(s, part, k, pts):
        s.stitches.append([part.pix(k, a, b) for a, b in pts])

    def stitch_rect(s, part, k, a0, b0, a1, b1, inset=0.035):
        s.stitch(part, k, [(a0 + inset, b0 + inset), (a1 - inset, b0 + inset), (a1 - inset, b1 - inset), (a0 + inset, b1 - inset), (a0 + inset, b0 + inset)])

    def height(s):
        f = blur(np.array(s.fimg), 5)
        g = blur(np.array(s.simg), 1)
        return f - g * 0.35


def boxblur(a, r, axis):
    c = np.cumsum(np.pad(a, [(r + 1, r) if i == axis else (0, 0) for i in range(2)], mode='edge'), axis=axis)
    n = a.shape[axis]
    hi = np.take(c, np.arange(2 * r + 1, 2 * r + 1 + n), axis=axis)
    lo = np.take(c, np.arange(0, n), axis=axis)
    return (hi - lo) / (2 * r + 1)


def blur(a, r):
    for _ in range(3):
        a = boxblur(boxblur(a, r, 0), r, 1)
    return a


def wavy(a0, a1, b, amp, n=6, ph=0.0):
    return [(a0 + (a1 - a0) * t / 24, b + amp * math.sin(t / 24 * math.pi * n + ph)) for t in range(25)]


def mottle(img, seed, strength=0.10):
    rng = np.random.default_rng(seed)
    lo = Image.fromarray((rng.random((PH // 20 + 2, PW // 20 + 2)) * 255).astype(np.uint8)).resize((PW, PH), Image.BICUBIC)
    mid = Image.fromarray((rng.random((PH // 6 + 2, PW // 6 + 2)) * 255).astype(np.uint8)).resize((PW, PH), Image.BICUBIC)
    a = np.array(img).astype(np.float32)
    n = (np.array(lo) / 255.0 - 0.5) * strength + (np.array(mid) / 255.0 - 0.5) * strength * 0.5 + (rng.random((PH, PW)) - 0.5) * 0.05
    a *= (1 + n)[..., None]
    return Image.fromarray(np.clip(a, 0, 255).astype(np.uint8))


def shell(part, hmap, albedo_path):
    m = bpy.data.materials.new('shell_' + part.name)
    m.use_nodes = True
    nt = m.node_tree
    t = nt.nodes.new('ShaderNodeTexImage')
    t.image = bpy.data.images.load(albedo_path, check_existing=True)
    nt.links.new(t.outputs['Color'], nt.nodes['Principled BSDF'].inputs['Base Color'])
    for k in ('F', 'B', 'L', 'R', 'U', 'D'):
        w, h = part.dims(k)
        nu, nv = max(2, int(w * 64)), max(2, int(h * 64))
        bm = bmesh.new()
        uvl = bm.loops.layers.uv.new()
        N = part.n(k)
        grid = []
        rx, ry, rw, rh = part.reg[k]
        for j in range(nv + 1):
            row = []
            for i in range(nu + 1):
                a, b = w * i / nu, h * j / nv
                px, py = part.pix(k, a, b)
                hv = hmap[min(PH - 1, max(0, int(py))), min(PW - 1, max(0, int(px)))]
                e = min(a, w - a, b, h - b)
                wt = min(1.0, e / 0.07)
                row.append(bm.verts.new(part.pt(k, a, b) + N * (hv * 0.075 * wt)))
            grid.append(row)
        for j in range(nv):
            for i in range(nu):
                f = bm.faces.new((grid[j][i], grid[j][i + 1], grid[j + 1][i + 1], grid[j + 1][i]))
                for l, (ii, jj) in zip(f.loops, ((i, j), (i + 1, j), (i + 1, j + 1), (i, j + 1))):
                    l[uvl].uv = ((rx + rw * ii / nu) / W, 1 - (ry + rh * (1 - jj / nv)) / H)
        me = bpy.data.meshes.new('shell')
        bm.to_mesh(me)
        bm.free()
        o = bpy.data.objects.new('shell', me)
        sc.collection.objects.link(o)
        o.data.materials.append(m)
        for p in o.data.polygons:
            p.use_smooth = True
        HIGH.append(o)


def target(parts):
    bm = bmesh.new()
    uvl = bm.loops.layers.uv.new()
    for part in parts:
        for k in ('F', 'B', 'L', 'R', 'U', 'D'):
            w, h = part.dims(k)
            vs = [bm.verts.new(part.pt(k, a, b)) for a, b in ((0, 0), (w, 0), (w, h), (0, h))]
            f = bm.faces.new(vs)
            rx, ry, rw, rh = part.reg[k]
            for l, uv in zip(f.loops, ((rx / W, 1 - (ry + rh) / H), ((rx + rw) / W, 1 - (ry + rh) / H), ((rx + rw) / W, 1 - ry / H), (rx / W, 1 - ry / H))):
                l[uvl].uv = uv
    me = bpy.data.meshes.new('target')
    bm.to_mesh(me)
    bm.free()
    o = bpy.data.objects.new('target', me)
    sc.collection.objects.link(o)
    m = bpy.data.materials.new('target')
    m.use_nodes = True
    t = m.node_tree.nodes.new('ShaderNodeTexImage')
    m.node_tree.nodes.active = t
    o.data.materials.append(m)
    return o, t


def bake(tgt, tex, kind, samples, data=False):
    img = bpy.data.images.new(kind, PW, PH, alpha=False, float_buffer=True)
    if data:
        img.colorspace_settings.name = 'Non-Color'
    tex.image = img
    sc.cycles.samples = samples
    bpy.ops.object.select_all(action='DESELECT')
    for o in HIGH:
        o.select_set(True)
    tgt.select_set(True)
    bpy.context.view_layer.objects.active = tgt
    kw = dict(type=kind, use_selected_to_active=True, cage_extrusion=0.16, max_ray_distance=0.3, margin=6, use_clear=True, target='IMAGE_TEXTURES')
    if kind == 'DIFFUSE':
        kw['pass_filter'] = {'COLOR'}
    if kind == 'NORMAL':
        kw['normal_space'] = 'TANGENT'
    bpy.ops.object.bake(**kw)
    a = np.array(img.pixels[:], dtype=np.float32).reshape(PH, PW, 4)[::-1]
    return a


def compose(maps, alb, ao, nrm, parts, out, alpha_cut=None):
    col = np.clip(alb[..., :3], 0, 1) ** (1 / 2.2)
    n = nrm[..., :3] * 2 - 1
    L = np.array([-0.3, 0.5, 0.81])
    L /= np.linalg.norm(L)
    lam = np.clip((n * L).sum(-1), 0, 1)
    shade = 0.5 + 0.62 * lam
    occ = 0.35 + 0.65 * np.clip(ao[..., 0], 0, 1) ** 1.4
    grad = np.ones((PH, PW), np.float32)
    mask = np.zeros((PH, PW), bool)
    for part in parts:
        for k in ('F', 'B', 'L', 'R', 'U', 'D'):
            x0, y0, x1, y1 = [int(v) for v in part.rect(k)]
            mask[y0:y1, x0:x1] = True
            if k in SIDES:
                t = np.linspace(0, 1, y1 - y0)[:, None]
                grad[y0:y1, x0:x1] = 1.05 - 0.12 * t
    rgb = np.clip(col * (shade * occ * grad)[..., None], 0, 1)
    img = Image.fromarray((rgb * 255).astype(np.uint8)).convert('RGBA')
    d = ImageDraw.Draw(img)
    for pts in maps.stitches:
        for (x0, y0), (x1, y1) in zip(pts, pts[1:]):
            L2 = math.hypot(x1 - x0, y1 - y0)
            k2 = 0.0
            while k2 < L2:
                e = min(L2, k2 + 6)
                p0 = (x0 + (x1 - x0) * k2 / L2, y0 + (y1 - y0) * k2 / L2)
                p1 = (x0 + (x1 - x0) * e / L2, y0 + (y1 - y0) * e / L2)
                r, g, b, _ = img.getpixel((int(min(PW - 1, p0[0])), int(min(PH - 1, p0[1]))))
                d.line([p0, p1], fill=(int(r * 0.62), int(g * 0.62), int(b * 0.6), 255), width=2)
                k2 += 10
    small = np.array(img.convert('RGB').resize((W, H), Image.LANCZOS))
    m1 = np.array(Image.fromarray(mask.astype(np.uint8) * 255).resize((W, H), Image.NEAREST)) > 127
    if alpha_cut is not None:
        m1 &= ~(np.array(Image.fromarray(alpha_cut.astype(np.uint8) * 255).resize((W, H), Image.NEAREST)) > 127)
    grow = m1.copy()
    grow[1:] |= m1[:-1]; grow[:-1] |= m1[1:]; grow[:, 1:] |= m1[:, :-1]; grow[:, :-1] |= m1[:, 1:]
    out_a = np.dstack([small, np.where(grow, 255, 0).astype(np.uint8)])
    Image.fromarray(out_a, 'RGBA').save(out)


def mul(c, f):
    return tuple(max(0, min(255, int(v * f))) for v in c)


def shirt(cfg):
    reset()
    HIGH.clear()
    MATS.clear()
    T = Part('T', (0, 0, 0), (2, 1, 2), TORSO)
    R = Part('RA', (-4, 0, 0), (1, 1, 2), RA)
    Lp = Part('LA', (4, 0, 0), (1, 1, 2), LA)
    parts = [T, R, Lp]
    fab = tuple(cfg['shirt'])
    under = tuple(cfg.get('under', mul(fab, 0.6)))
    glove = tuple(cfg.get('glove', (30, 30, 32)))
    M = Maps()
    for p in parts:
        for k in ('F', 'B', 'L', 'R', 'U', 'D'):
            M.fill(p, k, fab)
    M.poly(T, 'F', [(0.66, 2.0), (1.0, 1.5), (1.34, 2.0)], under)
    for p in (R, Lp):
        M.fill(p, 'D', glove)

    M.seam(T, 'B', [(0, 1.55), (2, 1.55)])
    M.seam(T, 'B', [(0.88, 1.55), (0.88, 0.9)])
    M.seam(T, 'B', [(1.12, 1.55), (1.12, 0.9)])
    for k in ('L', 'R'):
        M.seam(T, k, [(0.5, 0), (0.5, 2)])
    M.fold(T, 'F', [(0.08, 1.9), (0.35, 1.55), (0.62, 1.15)], 0.07, 0.8)
    M.fold(T, 'F', [(1.92, 1.9), (1.65, 1.55), (1.38, 1.15)], 0.07, 0.8)
    M.fold(T, 'F', [(0.15, 0.85), (0.5, 0.62), (0.85, 0.5)], 0.05, 0.5)
    M.fold(T, 'F', [(1.85, 0.85), (1.5, 0.62), (1.15, 0.5)], 0.05, 0.5)
    M.fold(T, 'B', [(0.15, 1.4), (0.5, 1.0), (0.75, 0.7)], 0.07, 0.7)
    M.fold(T, 'B', [(1.85, 1.4), (1.5, 1.0), (1.25, 0.7)], 0.07, 0.7)
    for k in SIDES:
        w, _ = T.dims(k)
        M.fold(T, k, wavy(0, w, 0.33, 0.03, 5), 0.07, 1.0)
        M.fold(T, k, wavy(0, w, 0.45, 0.04, 4, 1.3), 0.06, 0.7)
        M.seam(T, k, wavy(0, w, 0.27, 0.02, 7, 0.5), 0.03, 0.7)
    for k in ('L', 'R'):
        M.fold(T, k, [(0.1, 1.95), (0.5, 1.7)], 0.06, 0.8)
        M.fold(T, k, [(0.9, 1.95), (0.5, 1.68)], 0.06, 0.8)

    for p, outer, inner in ((R, 'R', 'L'), (Lp, 'L', 'R')):
        for k in SIDES:
            M.seam(p, k, [(0, 1.88), (1, 1.88)])
            M.fold(p, k, wavy(0, 1, 1.02, 0.04, 3), 0.06, 1.0)
            M.fold(p, k, wavy(0, 1, 0.9, 0.03, 4, 2.0), 0.05, 0.8)
            M.fold(p, k, wavy(0, 1, 1.12, 0.03, 3, 1.0), 0.05, 0.6)
            M.fold(p, k, wavy(0, 1, 0.58, 0.03, 4, 0.7), 0.06, 0.9)
            M.fold(p, k, wavy(0, 1, 0.66, 0.02, 5, 2.4), 0.05, 0.6)
        M.seam(p, inner, [(0.5, 0), (0.5, 2)])
        M.fold(p, inner, [(0.1, 1.95), (0.5, 1.55), (0.7, 1.4)], 0.06, 0.9)
        M.fold(p, inner, [(0.9, 1.92), (0.6, 1.62)], 0.05, 0.7)
        M.fold(p, 'F', [(0.2, 1.75), (0.75, 1.45)], 0.05, 0.6)
        M.fold(p, 'B', [(0.8, 1.75), (0.3, 1.45)], 0.05, 0.6)
        M.seam(p, 'U', [(0, 0.5), (1, 0.5)])

    M.alb = mottle(M.alb, 11, 0.07)
    hmap = M.height()
    alb_path = cfg['out'] + '_salb.png'
    M.alb.save(alb_path)
    for p in parts:
        shell(p, hmap, alb_path)

    coll = mul(fab, 0.97)
    for sgn in (1, -1):
        def X(a):
            return a if sgn == 1 else 2 - a
        poly = [(X(0.66), 2.0), (X(0.32), 2.0), (X(0.52), 1.6), (X(0.99), 1.49)]
        if sgn == -1:
            poly = poly[::-1]
        slab(T, 'F', poly, 0.03, coll, 0.0, 0.012)
    box(T, 'B', 0.55, 1.86, 1.45, 2.0, 0.035, coll)
    box(T, 'F', 0.94, 0.22, 1.06, 1.5, 0.016, mul(fab, 1.02), 0.0, 0.006)
    M.stitch(T, 'F', [(0.955, 0.24), (0.955, 1.46)])
    M.stitch(T, 'F', [(1.045, 0.24), (1.045, 1.46)])
    btn = mul(fab, 0.55)
    for b in (1.32, 1.02, 0.72, 0.42):
        disc(T, 'F', 1.0, b, 0.032, 0.018, btn, 0.016)
    for c in (0.5, 1.5):
        box(T, 'F', c - 0.28, 0.92, c + 0.28, 1.42, 0.035, fab)
        box(T, 'F', c - 0.03, 0.92, c + 0.03, 1.38, 0.008, mul(fab, 0.96), 0.035, 0.004)
        M.stitch_rect(T, 'F', c - 0.28, 0.92, c + 0.28, 1.42)
        slab(T, 'F', [(c - 0.31, 1.36), (c, 1.29), (c + 0.31, 1.36), (c + 0.31, 1.49), (c - 0.31, 1.49)], 0.06, mul(fab, 1.03), 0.0, 0.012)
        M.stitch(T, 'F', [(c - 0.27, 1.37), (c, 1.32), (c + 0.27, 1.37)])
        disc(T, 'F', c, 1.36, 0.032, 0.018, btn, 0.06)
    box(T, 'U', 0.04, 0.36, 0.56, 0.64, 0.025, coll)
    box(T, 'U', 1.44, 0.36, 1.96, 0.64, 0.025, coll)

    for p, outer in ((R, 'R'), (Lp, 'L')):
        box(p, outer, 0.2, 0.98, 0.8, 1.55, 0.04, fab)
        M.stitch_rect(p, outer, 0.2, 0.98, 0.8, 1.55)
        box(p, outer, 0.3, 1.06, 0.7, 1.4, 0.006, mul(fab, 0.84), 0.04, 0.003)
        box(p, outer, 0.17, 1.5, 0.83, 1.7, 0.065, mul(fab, 1.03))
        M.stitch(p, outer, [(0.21, 1.535), (0.79, 1.535)])
        band(p, 0.36, 0.5, 0.03, mul(fab, 0.93))
        box(p, outer, 0.35, 0.37, 0.65, 0.49, 0.012, mul(fab, 0.9), 0.03, 0.004)
        disc(p, outer, 0.5, 0.43, 0.03, 0.015, btn, 0.042)
        band(p, 0.0, 0.36, 0.035, glove)
        band(p, 0.27, 0.35, 0.05, mul(glove, 1.15), 0.01)
        for k in SIDES:
            M.stitch(p, k, [(0.03, 0.385), (0.97, 0.385)])

    tgt, tex = target(parts)
    alb = bake(tgt, tex, 'DIFFUSE', 1)
    nrm = bake(tgt, tex, 'NORMAL', 1, True)
    ao = bake(tgt, tex, 'AO', cfg.get('ao_samples', 48))
    cut = np.zeros((PH, PW), bool)
    for k in SIDES:
        x0, y0, x1, y1 = [int(v) for v in T.rect(k)]
        yb = int(T.pix(k, 0, 0.22)[1])
        cut[yb:y1, x0:x1] = True
    x0, y0, x1, y1 = [int(v) for v in T.rect('D')]
    cut[y0:y1, x0:x1] = True
    vm = Image.new('L', (PW, PH), 0)
    ImageDraw.Draw(vm).polygon([T.pix('F', a, b) for a, b in [(0.68, 2.0), (1.0, 1.53), (1.32, 2.0)]], fill=255)
    cut |= np.array(vm) > 127
    compose(M, alb, ao, nrm, parts, cfg['out'] + '_shirt.png', cut)


def pants(cfg):
    reset()
    HIGH.clear()
    MATS.clear()
    T = Part('T', (0, 0, 0), (2, 1, 2), TORSO)
    R = Part('RL', (-4, 0, 0), (1, 1, 2), RA)
    Lp = Part('LL', (4, 0, 0), (1, 1, 2), LA)
    parts = [T, R, Lp]
    fab = tuple(cfg['pants'])
    belt = tuple(cfg.get('belt', (30, 27, 24)))
    boot = tuple(cfg.get('boot', (26, 23, 20)))
    M = Maps()
    for p in parts:
        for k in ('F', 'B', 'L', 'R', 'U', 'D'):
            M.fill(p, k, fab)
    for p in (R, Lp):
        M.fill(p, 'D', (14, 13, 12))

    for p, outer, inner in ((R, 'R', 'L'), (Lp, 'L', 'R')):
        oa = 0.0 if outer == 'R' else 1.0
        ia = 1 - oa
        M.seam(p, inner, [(0.5, 0), (0.5, 2)])
        M.seam(p, outer, [(0.5, 0.45), (0.5, 0.95)])
        M.seam(p, outer, [(0.5, 1.72), (0.5, 2)])
        M.seam(p, 'F', [(oa, 1.6), (abs(oa - 0.18), 1.82), (abs(oa - 0.3), 2.0)], 0.025, 1.0)
        M.stitch(p, 'F', [(abs(oa - 0.035), 1.6), (abs(oa - 0.2), 1.79), (abs(oa - 0.33), 1.97)])
        M.fold(p, 'F', [(ia, 1.92), (abs(ia - 0.35), 1.6), (abs(ia - 0.5), 1.4)], 0.06, 0.8)
        M.fold(p, 'F', [(ia, 1.7), (abs(ia - 0.3), 1.5)], 0.05, 0.6)
        for k in SIDES:
            M.fold(p, k, wavy(0, 1, 0.98, 0.04, 3), 0.06, 0.9)
            M.fold(p, k, wavy(0, 1, 0.86, 0.03, 4, 1.5), 0.05, 0.6)
            M.fold(p, k, wavy(0, 1, 0.52, 0.03, 5), 0.06, 1.1)
            M.fold(p, k, wavy(0, 1, 0.6, 0.03, 4, 2.0), 0.06, 0.9)
            M.fold(p, k, wavy(0, 1, 0.69, 0.025, 5, 0.6), 0.05, 0.7)
        M.fold(p, 'B', wavy(0, 1, 1.0, 0.05, 2), 0.07, 1.0)
        M.fold(p, 'B', [(0.2, 1.3), (0.5, 1.15), (0.8, 1.3)], 0.05, 0.6)
    for k in SIDES:
        w, _ = T.dims(k)
        M.seam(T, k, [(0, 0.03), (w, 0.03)])
    M.seam(T, 'F', [(1.0, 0), (1.0, 0.5)])

    M.alb = mottle(M.alb, 23, 0.07)
    hmap = M.height()
    alb_path = cfg['out'] + '_palb.png'
    M.alb.save(alb_path)
    for p in parts:
        shell(p, hmap, alb_path)

    band(T, 0.04, 0.26, 0.03, belt, 0.012)
    box(T, 'F', 0.85, 0.05, 1.15, 0.25, 0.025, (96, 94, 86), 0.03, 0.006)
    box(T, 'F', 0.9, 0.09, 1.1, 0.21, 0.008, belt, 0.055, 0.003)
    for k, cs in (('F', (0.32, 1.68)), ('B', (0.3, 1.0, 1.7)), ('L', (0.5,)), ('R', (0.5,))):
        for c in cs:
            box(T, k, c - 0.035, 0.0, c + 0.035, 0.3, 0.012, fab, 0.03, 0.004)
    for k in SIDES:
        w, _ = T.dims(k)
        M.stitch(T, k, [(0.02, 0.29), (w - 0.02, 0.29)])

    btn = (40, 40, 36)
    for p, outer in ((R, 'R'), (Lp, 'L')):
        box(p, outer, 0.18, 0.95, 0.82, 1.58, 0.05, fab)
        M.stitch_rect(p, outer, 0.18, 0.95, 0.82, 1.58)
        box(p, outer, 0.47, 0.95, 0.53, 1.5, 0.008, mul(fab, 0.95), 0.05, 0.003)
        box(p, outer, 0.15, 1.5, 0.85, 1.73, 0.075, mul(fab, 1.03))
        M.stitch(p, outer, [(0.19, 1.535), (0.81, 1.535)])
        for a in (0.3, 0.7):
            disc(p, outer, a, 1.6, 0.03, 0.015, btn, 0.075)
        box(p, 'F', 0.1, 0.78, 0.9, 1.18, 0.012, mul(fab, 0.97))
        M.stitch_rect(p, 'F', 0.1, 0.78, 0.9, 1.18, 0.03)
        box(p, 'B', 0.2, 1.4, 0.8, 1.84, 0.03, fab)
        M.stitch_rect(p, 'B', 0.2, 1.4, 0.8, 1.84)
        box(p, 'B', 0.18, 1.72, 0.82, 1.9, 0.05, mul(fab, 1.03))
        disc(p, 'B', 0.5, 1.78, 0.028, 0.015, btn, 0.05)
        band(p, 0.0, 0.46, 0.05, boot, 0.025)
        band(p, 0.0, 0.08, 0.07, (12, 12, 11), 0.015)
        band(p, 0.4, 0.47, 0.065, mul(boot, 1.25), 0.02)
        box(p, 'F', 0.1, 0.08, 0.9, 0.24, 0.02, mul(boot, 0.85), 0.05, 0.02)
        box(p, 'F', 0.33, 0.24, 0.67, 0.44, 0.012, mul(boot, 1.15), 0.05, 0.006)
        for b in (0.27, 0.32, 0.37, 0.42):
            box(p, 'F', 0.35, b - 0.012, 0.65, b + 0.012, 0.012, (78, 70, 56), 0.062, 0.004)
        for k in SIDES:
            M.stitch(p, k, [(0.03, 0.1), (0.97, 0.1)])

    tgt, tex = target(parts)
    alb = bake(tgt, tex, 'DIFFUSE', 1)
    nrm = bake(tgt, tex, 'NORMAL', 1, True)
    ao = bake(tgt, tex, 'AO', cfg.get('ao_samples', 48))
    cut = np.zeros((PH, PW), bool)
    for k in SIDES:
        x0, y0, x1, y1 = [int(v) for v in T.rect(k)]
        yb = int(T.pix(k, 0, 0.32)[1])
        cut[y0:yb, x0:x1] = True
    x0, y0, x1, y1 = [int(v) for v in T.rect('U')]
    cut[y0:y1, x0:x1] = True
    compose(M, alb, ao, nrm, parts, cfg['out'] + '_pants.png', cut)


if __name__ == '__main__':
    if A.get('shirt'):
        shirt(A)
    if A.get('pants'):
        pants(A)
