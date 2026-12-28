# Set Bag (1024): the black money bag, shut and open. Real falling cloth over bundles of money, then a light copy. python bag.py uv|C|N|R|write
from surfs import *
surf('nylon', col=(36, 37, 41), rough=.60, photo='rough_linen', pmix=.35, psat=0, tile=.55, hd=.0022, prough=0, wear=.35, wearcol=(74, 74, 76), grime=.35, drip=0, dust=.28, dustcol=(98, 94, 86), foot=.12, big=.12, round=.012, ao=.72, aod=.45, scr=.25, scrcol=(80, 80, 80))
surf('web', col=(28, 29, 32), rough=.68, photo='rough_linen', pmix=.5, psat=0, tile=.4, hd=.004, prough=0, wear=.6, wearcol=(84, 84, 84), grime=.3, drip=0, round=.010, aod=.3, dust=.2)
surf('zip', col=(20, 20, 22), rough=.5, grime=.2, drip=0, round=.004)
surf('buckle', col=(130, 130, 126), rough=.26, chrome=.45, wear=.3, wearcol=(110, 96, 74), grime=.6, drip=0, round=.008)
U = {}
LUMPS = [((-.74, .27, .02), (.86, .50, .82), 5), ((.16, .25, .05), (.90, .46, .80), -4), ((.90, .27, -.02), (.60, .50, .80), 7), ((-.38, .67, .04), (.84, .26, .52), 22), ((.44, .60, -.05), (.84, .24, .50), -24)]
X = 1.22


def shell(nu, nv, open_=0.0):
    """barrel of the bag: u round it, v along it. open_ = angle left free on top (radians)"""
    v = []; f = []; q = nu + (1 if open_ else 0)
    for j in range(nv + 1):
        t = 2 * j / nv - 1; x = X * t
        for i in range(q):
            a = math.pi / 2 + open_ / 2 + (tau - open_) * i / nu; c, n = math.cos(a), math.sin(a); k = .62; v.append((x, .60 + .62 * math.copysign(abs(n) ** k, n), .62 * math.copysign(abs(c) ** k, c)))
    f += [(j * q + i, (j + 1) * q + i, (j + 1) * q + (i + 1) % q, j * q + (i + 1) % q) for j in range(nv) for i in range(nu)]
    ln = [0]; [ln.append(ln[-1] + (Vector(v[i]) - Vector(v[(i + 1) % q])).length) for i in range(nu)]; uv = [[(ln[a], X * 2 * b / nv) for a, b in ((i, j), (i, j + 1), (i + 1, j + 1), (i + 1, j))] for j in range(nv) for i in range(nu)]
    if not open_:
        for j, sg in ((0, -1), (nv, 1)):     # ends: rings to the middle
            prev = [j * q + i for i in range(q)]
            for r in (.84, .66, .48, .30, .14):
                b = len(v); v += [(X * sg * (1 + .05 * (1 - r * r)), .60 + (v[j * q + i][1] - .60) * r, v[j * q + i][2] * r) for i in range(q)]; ring = list(range(b, b + q)); f += [(prev[i], ring[i], ring[(i + 1) % q], prev[(i + 1) % q])[::sg] for i in range(q)]; prev = ring
            v.append((X * sg * 1.05, .60, 0)); f += [(prev[i], len(v) - 1, prev[(i + 1) % q])[::sg] for i in range(q)]
    if not open_: ends(v, f, uv)
    return v, f, uv


def ends(v, f, uv):
    """picture places of the two round ends: straight from the side"""
    for q in f[len(uv):]: sg = sum(v[i][0] for i in q); uv.append([(6 + (2 if sg > 0 else 0) + v[i][2], v[i][1]) for i in q])


def rimat(t, sg):
    """rim of the open bag, t -1 to 1 along it, sg = side"""
    return (X * t, .94 + .13 * t * t + .030 * math.sin(4.3 * t + sg) + .018 * math.sin(9.7 * t + 2 * sg), sg * (.47 * (1 - t * t) ** .62 + .045 + .022 * math.sin(6.1 * t + 1.7 * sg) * (1 - t * t)))


def tub(nu, nv):
    """barrel of the open bag, u from one rim round the foot to the other one"""
    v = []; f = []; uv = []; n = nu + 1; L = []
    for j in range(nv + 1):
        t = 2 * j / nv - 1; k = 1 - .10 * t ** 4; half = []
        for sg in (-1, 1):
            _, y, z = rimat(t, sg); z = abs(z); w = curve([(0, y, z), (0, y - .13, z + .30 * (.72 * k - z)), (0, .60, .72 * k), (0, .28, .74 * k), (0, .05, .60 * k), (0, .014, .30), (0, .012, 0)], None, 8)[0]; d = [0]; [d.append(d[-1] + (b - a).length) for a, b in zip(w, w[1:])]; p = []
            for i in range(nu // 2 + 1):     # even steps along the way
                q = d[-1] * i / (nu // 2); a = max(0, min(len(w) - 2, next((e for e in range(len(d) - 1) if d[e + 1] >= q - 1e-9), len(w) - 2))); p.append(w[a].lerp(w[a + 1], (q - d[a]) / max(1e-9, d[a + 1] - d[a])))
            half.append((p, d[-1]))
        v += [(X * t, q.y, -q.z) for q in half[0][0]] + [(X * t, q.y, q.z) for q in half[1][0][-2::-1]]; L.append([-half[0][1] * (1 - i / (nu // 2)) for i in range(nu // 2 + 1)] + [half[1][1] * i / (nu // 2) for i in range(1, nu // 2 + 1)])
    for j in range(nv): f += [(j * n + i, (j + 1) * n + i, (j + 1) * n + i + 1, j * n + i + 1) for i in range(nu)]; uv += [[(L[b][a], X * 2 * b / nv) for a, b in ((i, j), (i, j + 1), (i + 1, j + 1), (i + 1, j))] for i in range(nu)]
    for j, sg in ((0, -1), (nv, 1)):     # ends: rings to the middle
        prev = [j * n + i for i in range(n)]; o = list(prev)
        for r in (.84, .66, .48, .30, .14): b = len(v); v += [(X * sg * (1 + .05 * (1 - r * r)), .52 + (v[i][1] - .52) * r, v[i][2] * r) for i in o]; ring = list(range(b, b + n)); f += [(prev[i], ring[i], ring[(i + 1) % n], prev[(i + 1) % n])[::sg] for i in range(n)]; prev = ring
        v.append((X * sg * 1.05, .52, 0)); f += [(prev[i], len(v) - 1, prev[(i + 1) % n])[::sg] for i in range(n)]
    ends(v, f, uv); return v, f, uv, [j * n + i for j in range(nv + 1) for i in (0, nu)]


def hard(items):
    out = []
    for at, size, yaw in items:
        bm = bmesh.new(); bmesh.ops.create_cube(bm, size=1); [setattr(w, 'co', Vector((w.co.x * size[0], w.co.y * size[2], w.co.z * size[1]))) for w in bm.verts]; bmesh.ops.bevel(bm, geom=bm.edges[:], offset=.05, segments=2, affect='EDGES'); me = bpy.data.meshes.new('h'); bm.to_mesh(me); bm.free(); o = bpy.data.objects.new('h', me); bpy.context.scene.collection.objects.link(o); o.matrix_world = place(*at, yaw); out.append(o)
    bpy.ops.mesh.primitive_plane_add(size=8); out.append(bpy.context.object); return out


def outside(o):
    bm = bmesh.new(); bm.from_mesh(o.data); bmesh.ops.recalc_face_normals(bm, faces=bm.faces); bm.to_mesh(o.data); bm.free(); return o


def made():
    out = {}
    v, f, uv = shell(112, 78); o = outside(body('shut', v, f, ['nylon'], uv=uv)); h = hard(LUMPS); q = cloth(o, h, frames=34, quality=6, mass=.25, tension=12, bending=.25, gap=.018, friction=20); [bpy.data.objects.remove(w) for w in h]
    lo = lowof(q, 'BagShut', 980, 70, floor=True); out['BagShut'] = (lo, q)
    # open: the rims lie apart like a lens and stay where they are, the walls have more cloth than they need and sag against the money
    v, f, uv, rim = tub(96, 78); o = body('open', v, f, ['nylon'], uv=uv); o.vertex_groups.new(name='pin').add(rim, 1, 'REPLACE'); outside(o)
    h = hard([((-.62, .36, .0), (.86, .70, .80), 4), ((.16, .34, .02), (.84, .66, .84), -3), ((.80, .31, .0), (.58, .60, .74), 7)]); q2 = cloth(o, h, frames=40, quality=6, mass=.35, tension=12, bending=.30, gap=.018, friction=20, pin='pin'); [bpy.data.objects.remove(w) for w in h]
    lo2 = lowof(q2, 'BagOpen', 1050, 75); out['BagOpen'] = (lo2, q2); extras(q, q2); return out


def hit(tree, x, z, y=3.0):
    r = tree.ray_cast(P(x, y, z), Vector((0, 0, -1))); return r[0].z if r[0] else None


def curve(pts, side, k=3):
    """smooth way through the points, k steps between two; the direction of the width goes along"""
    p = [Vector(q) for q in pts]; sd = [Vector(q) for q in side] if side else [Vector((1, 0, 0))] * len(p); out = []; so = []
    for i in range(len(p) - 1):
        a, b, c, d = p[max(i - 1, 0)], p[i], p[i + 1], p[min(i + 2, len(p) - 1)]
        for j in range(k): t = j / k; out.append((b * 2 + (c - a) * t + (a * 2 - b * 5 + c * 4 - d) * t * t + (b * 3 - a - c * 3 + d) * t ** 3) * .5); so.append(sd[i].lerp(sd[i + 1], t))
    return out + [p[-1]], so + [sd[-1]]


def taut(z):
    """a band does not follow the dents"""
    for _ in range(8): z = [z[0]] + [max(z[i], (z[i - 1] + z[i + 1]) / 2) for i in range(1, len(z) - 1)] + [z[-1]]
    return z


def strap(s, pts, w, t, mat, side, k=1):
    """flat band along points; side = direction of its width at every point (or one for all). k: so many smooth steps between two points"""
    if k > 1: pts, side = curve(pts, side if isinstance(side, list) else [side] * len(pts), k)
    p = [Vector(q) for q in pts]; v = []; f = []
    for i, a in enumerate(p):
        d = (p[min(i + 1, len(p) - 1)] - p[max(i - 1, 0)]).normalized(); b = Vector(side[i] if isinstance(side, list) else side); b = (b - d * b.dot(d)).normalized(); n = d.cross(b); v += [a + b * w / 2 + n * t / 2, a - b * w / 2 + n * t / 2, a - b * w / 2 - n * t / 2, a + b * w / 2 - n * t / 2]
    for i in range(len(p) - 1): k = i * 4; f += [(k + j, k + (j + 1) % 4, k + 4 + (j + 1) % 4, k + 4 + j) for j in range(4)]
    f += [(3, 2, 1, 0), tuple(4 * (len(p) - 1) + j for j in range(4))]; s.add(v, f, mat, closed=True)


EXTRA = []


def extras(q, q2):
    """zip, handles, long strap, laid on the fallen cloth"""
    t = BVHTree.FromObject(q, bpy.context.evaluated_depsgraph_get()); top = lambda x, z=0: hit(t, x, z) or .9
    s = Shape(); strap(s, [(x, top(x) + .012, 0) for x in [-1.12 + i * .16 for i in range(15)]], .13, .02, 'zip', (0, 0, 1)); s.decal('zipper', (0, .95, 0), (2.4, .12), '+y', depth=.4, only=['zip']); s.box((.86, top(.86) + .035, 0), (.10, .035, .07), 'buckle', .008); s.box((.96, top(.96) + .035, .02), (.13, .012, .045), 'buckle', .004, RY(-14))
    side = lambda x, y, sg: next((z for z in [(lambda r: -r[0].y if r[0] else None)(t.ray_cast(P(x, y, sg * 2), Vector((0, sg, 0))))] if z is not None), sg * .6)
    H = 1.52
    for sg in (-1, 1):
        low = {}
        for sx in (-1, 1): ys = (.14, .30, .46, .62, .78); zs = taut([abs(side(sx * .46, y, sg)) for y in ys]); low[sx] = [(sx * .46, y, sg * (z + .013)) for y, z in zip(ys, zs)]
        ya = max(top(-.46, sg * .30) + .02, .84); yb = max(top(.46, sg * .30) + .02, .84)
        pts = low[-1] + [(-.45, ya, sg * .32), (-.40, ya + .26, sg * .17), (-.24, H - .04, sg * .06), (0, H, sg * .045), (.24, H - .04, sg * .06), (.40, yb + .26, sg * .17), (.45, yb, sg * .32)] + low[1][::-1]; wd = [(1, 0, 0)] * 6 + [(.9, .3, 0), (.4, .4, -sg * .7), (0, 0, 1), (-.4, .4, -sg * .7), (.9, -.3, 0)] + [(1, 0, 0)] * 6; strap(s, pts, .13, .022, 'web', wd, 2)
    s.prism(rrect(.42, .19, .05, 2, 0, H), -.115, .115, 'web', bev=.02)     # wrap that holds both handles
    ex = {sg: (lambda r: r[0].x if r[0] else sg * X)(t.ray_cast(P(sg * 3, .50, 0), Vector((-sg, 0, 0)))) for sg in (-1, 1)}     # ends of the fallen bag
    for sg in (-1, 1): s.box((ex[sg] + sg * .012, .58, 0), (.03, .12, .10), 'web', .006); s.lathe((ex[sg] + sg * .035, .50, 0), [(.095, -.016), (.118, 0), (.095, .016), (.078, 0), (.095, -.016)], 'buckle', 12, axis='x')
    l, k = ex[-1], ex[1]; strap(s, [(l - .04, .42, .0), (l - .12, .22, .16), (l + .12, .035, .72), (-.4, .025, 1.0), (.4, .025, .94), (k - .15, .035, .76), (k + .13, .20, .20), (k + .04, .42, 0)], .11, .018, 'web', [(0, 0, 1), (.4, .2, 1), (.6, 0, 1), (0, 0, 1), (0, 0, 1), (-.6, 0, 1), (-.4, .2, 1), (0, 0, 1)], 4)
    o = s.obj('BagShutStraps', cull=False, angle=50); EXTRA.append(o)
    # open bag: zip halves on both rims, one handle each fallen to the outside
    t2 = BVHTree.FromObject(q2, bpy.context.evaluated_depsgraph_get()); s = Shape(); W = q2.data.vertices
    for sg in (-1, 1):
        rim = [(lambda p: (p[0], p[1] + .004, p[2]))(rimat(-.92 + .115 * i, sg)) for i in range(17)]
        strap(s, rim, .10, .02, 'zip', (0, .25, sg)); mid = lambda x: min(rim, key=lambda p: abs(p[0] - x)); a, b = mid(-.42), mid(.42)
        z1 = lambda x, y: (lambda r: -r[0].y if r[0] else sg * .7)(t2.ray_cast(P(x, y, sg * 2), Vector((0, sg, 0)))); f1 = lambda x, y: (x, y, z1(x, y) + sg * .016)
        strap(s, [f1(-.44, .12), f1(-.44, .40), (a[0], a[1] - .06, a[2] + sg * .05), (-.40, .50, z1(-.40, .50) + sg * .10), (-.26, .20, z1(-.26, .2) + sg * .16), (0, .10, z1(0, .12) + sg * .20), (.26, .20, z1(.26, .2) + sg * .16), (.40, .50, z1(.40, .50) + sg * .10), (b[0], b[1] - .06, b[2] + sg * .05), f1(.44, .40), f1(.44, .12)], .13, .022, 'web', [(1, 0, 0)] * 4 + [(.8, .5, 0), (0, 1, 0), (.8, -.5, 0)] + [(1, 0, 0)] * 4, 3)
    s.box((1.05, mid(1.05)[1] + .02, mid(1.05)[2]), (.10, .035, .07), 'buckle', .008); o = s.obj('BagOpenStraps', cull=False, angle=50); EXTRA.append(o)


def made_all():
    d = made(); d['BagShutStraps'] = (EXTRA[0], None); d['BagOpenStraps'] = (EXTRA[1], None); return d


def lined(o, d=.016):
    """inner side of the open bag: the same picture, a little inside"""
    me = o.data; bm = bmesh.new(); bm.from_mesh(me); bm.normal_update(); g = bmesh.ops.duplicate(bm, geom=bm.faces[:] + bm.edges[:] + bm.verts[:])['geom']; vs = [x for x in g if isinstance(x, bmesh.types.BMVert)]; mv = [(w, w.normal.copy()) for w in vs]
    for w, n in mv: w.co -= n * d
    bmesh.ops.reverse_faces(bm, faces=[x for x in g if isinstance(x, bmesh.types.BMFace)]); bm.to_mesh(me); bm.free(); return o


def writer(o):
    from cash import heap
    S = {'set': 'Bag'}; r = random.Random(31); GR = {'Grip': [0, 1.52, 0]}
    write('MoneyBag', {'Bag': (o['BagShut'], S), 'Straps': (o['BagShutStraps'], S)}, colliders=[((0, .55, 0), (2.5, 1.1, 1.2))], tags=['Prop'], attrs={'Kind': 'bag', **GR}, note='shut and full, 2.5 long. The hand holds it at (0, 1.52, 0), handles along x')
    with bpy.data.libraries.load(f'{BL}/Cash.blend') as (a, b): b.objects = [f'B{i}' for i in range(6)] + ['N0', 'N1', 'N2']
    c = {q.name.split('.')[0]: q for q in b.objects}; [(bpy.context.scene.collection.objects.link(q), finish(q, 'Cash')) for q in c.values()]; [both(c[n]) for n in ('N0', 'N1', 'N2')]
    it = [(c[f'B{i}'], place(x, .44, z, 4 * (i % 3) - 4)) for i, (x, z) in enumerate(((-.45, -.19), (.44, -.18), (-.43, .19), (.46, .20)))] + [(q, place(0, .575, 0) @ M) for q, M in heap(c, r, 11, (1.86, .2, .78))] + [(c[f'N{i % 3}'], place(r.uniform(-.6, .6), 1.0 + .015 * i, r.uniform(-.16, .16), rot=RY(r.uniform(0, 180)) @ RX(r.uniform(-14, 14)))) for i in range(2)]; j = copies(it, 'bagcash'); hide_cull(j, False); soft(j)
    write('MoneyBagOpen', {'Bag': (lined(o['BagOpen']), S), 'Straps': (o['BagOpenStraps'], S), 'Cash': (j, {'set': 'Cash'})}, colliders=[((0, .45, 0), (2.5, .9, 1.4))], tags=['Prop'], attrs={'Kind': 'bag'}, note='open. Cash is an own mesh: take it away for the empty bag, or lift it from y -0.4 up while it is filled')


if __name__ == '__main__': steps('Bag', U, {'BagShutStraps': .9, 'BagOpenStraps': .9}, writer, margin=.003, made=made_all)
