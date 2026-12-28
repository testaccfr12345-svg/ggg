# Set Tarp (1024): an old estate car under a cloth, for the garage (the first map has a saloon under a cloth: CoveredCar). Real falling cloth. python cover.py uv|C|N|R|write
from surfs import *
surf('tarp', col=(136, 134, 122), rough=.78, photo='rough_linen', pmix=.35, psat=0, tile=.9, hd=.0015, prough=0, wrinkle=.012, wrs=.9, big=.16, speck=.06, drip=.55, grime=.6, grimecol=(52, 46, 38), foot=.9, footcol=(62, 54, 44), dust=.85, dustcol=(150, 144, 130), round=0, ao=.7, aod=1.2, fine=.002)
surf('tyreg', col=(24, 24, 25), rough=.72, grime=.5, drip=0, dust=.5, foot=.5, footcol=(60, 54, 46), round=.05); surf('rimg', col=(112, 114, 112), rough=.4, rust=.35, grime=.9, drip=.2, dust=.4)
surf('bungee', col=(150, 58, 34), rough=.7, grime=.5, drip=0, round=0, layer=(8, .3)); surf('hookg', 'machined', rust=.3)
U = {}
ST = [(-7.75, 2.55, 1.0, 2.35, 2.35), (-7.45, 2.9, .9, 3.0, 2.7), (-6.6, 3.05, .9, 3.35, 2.85), (-3.5, 3.12, .9, 3.72, 2.95), (-1.35, 3.12, .9, 5.62, 2.45), (-.4, 3.12, .9, 5.78, 2.5), (5.9, 3.10, .9, 5.72, 2.45), (6.9, 3.0, .9, 5.35, 2.4), (7.55, 2.85, .9, 3.3, 2.6), (7.8, 2.6, 1.0, 2.6, 2.3)]


def car():
    """hard shape under the cloth: z, half width, foot, top, half width on top. Front to -z"""
    v = []; f = []; n = 10
    for z, w, y0, y1, w1 in ST:
        belt = min(y1 - .1, 3.45); half = [(w - .12, y0), (w, y0 + .5), (w, belt - .25), (w - .08, belt), (w1, y1 - .28 if y1 > 4 else y1 - .15), (w1 - .35, y1)]; r = half + [(-x, y) for x, y in half[::-1]]; n = len(r); v += [(x, y, z) for x, y in r]
    for k in range(len(ST) - 1): f += [(k * n + i, k * n + (i + 1) % n, (k + 1) * n + (i + 1) % n, (k + 1) * n + i) for i in range(n)]
    f += [tuple(range(n))[::-1], tuple((len(ST) - 1) * n + i for i in range(n))]; o = body('car', v, f); bm = bmesh.new(); bm.from_mesh(o.data); bmesh.ops.recalc_face_normals(bm, faces=bm.faces); bmesh.ops.triangulate(bm, faces=bm.faces); bm.to_mesh(o.data); bm.free(); return o


def box(at, size):
    v = [(at[0] + x * size[0] / 2, at[1] + y * size[1] / 2, at[2] + z * size[2] / 2) for x in (-1, 1) for y in (-1, 1) for z in (-1, 1)]; o = body('b', v, [(0, 1, 3, 2), (4, 6, 7, 5), (0, 4, 5, 1), (2, 3, 7, 6), (0, 2, 6, 4), (1, 5, 7, 3)]); bm = bmesh.new(); bm.from_mesh(o.data); bmesh.ops.recalc_face_normals(bm, faces=bm.faces); bmesh.ops.bevel(bm, geom=bm.edges[:], offset=.05, segments=1, affect='EDGES'); bm.to_mesh(o.data); bm.free(); return o


def made():
    h = [car(), box((3.45, 3.85, -2.5), (.62, .40, .30)), box((-3.45, 3.85, -2.5), (.62, .40, .30)), box((1.9, 5.92, 2.4), (.10, .16, 6.0)), box((-1.9, 5.92, 2.4), (.10, .16, 6.0))]; bpy.ops.mesh.primitive_plane_add(size=40); h.append(bpy.context.object)
    A, B, nu, nv = 14.6, 21.4, 92, 134; r = random.Random(2); v = [((i / nu - .5) * A + .15, 6.25 + .05 * math.sin(i * .5) * math.sin(j * .37), (j / nv - .5) * B - .1) for j in range(nv + 1) for i in range(nu + 1)]; w = nu + 1
    o = body('tarp', v, [(j * w + i, (j + 1) * w + i, (j + 1) * w + i + 1, j * w + i + 1) for j in range(nv) for i in range(nu)], ['tarp'], uv=[[(i / nu * A / 24, j / nv * B / 24), (i / nu * A / 24, (j + 1) / nv * B / 24), ((i + 1) / nu * A / 24, (j + 1) / nv * B / 24), ((i + 1) / nu * A / 24, j / nv * B / 24)] for j in range(nv) for i in range(nu)]); q = cloth(o, h, frames=62, quality=6, mass=.35, tension=18, bending=.7, gap=.05, friction=10, damping=5); [bpy.data.objects.remove(x) for x in h]
    lo = lowof(q, 'Tarp', 3000, 80); t = BVHTree.FromObject(q, bpy.context.evaluated_depsgraph_get()); s = Shape()
    for z0, z1 in ((-1.0, .6), (4.6, 3.9)):       # two rubber ropes over the roof, hooked under the car
        p = []
        for i in range(-30, 31):
            a = math.pi / 2 - i / 30 * 1.95; d = Vector((math.cos(a), math.sin(a))); z = z0 + (z1 - z0) * (i + 30) / 60; hit = t.ray_cast(P(d.x * 9, 2.3 + d.y * 9, z), P(-d.x, -d.y, 0).normalized())
            if hit[0]: c = hit[0]; p.append((c.x + d.x * .03, c.z + d.y * .03, -c.y))
        p = p[::3]; s.tube(p, .05, 'bungee', 5)
    for x in (-2.55, 2.55):
        for z in (-4.9, 4.85): s.lathe((x, 1.08, z), [(.62, -.38), (1.0, -.38), (1.08, -.28), (1.08, .28), (1.0, .38), (.62, .38)], 'tyreg', 18, axis='x'); s.lathe((x + (.30 if x > 0 else -.30), 1.08, z), [(0, 0), (.55, .0), (.66, .06)] if x > 0 else [(.66, -.06), (.55, 0), (0, 0)], 'rimg', 14, axis='x')
    s.box((0, 1.05, 0), (4.6, .3, 13.6), 'hole'); g = s.obj('Under', cull=True, floor=True); return {'Tarp': (lo, q), 'Under': (g, None)}


def writer(o):
    S = {'set': 'Tarp'}; write('CoveredWagon', {'Cloth': (o['Tarp'], S), 'Under': (o['Under'], S)}, colliders=[((0, 1.9, 0), (6.6, 3.7, 15.4)), ((0, 4.7, 2.7), (5.2, 2.1, 8.6))], tags=['cover'], attrs={'Kind': 'cloth', 'Slam': 'metal', 'DoubleSided': True}, note='estate car under a cloth nobody has moved for years. The cloth is one sheet: MeshPart.DoubleSided (K.prop does it by the attribute). Front to -z. The saloon under a cloth is CoveredCar of the first map')


if __name__ == '__main__': steps('Tarp', U, {'Under': .45}, writer, margin=.003, made=made, reach=(.14, .34))
