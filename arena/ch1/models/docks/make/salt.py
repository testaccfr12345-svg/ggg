# Loose coarse salt: the big heap (a digger has bitten into its front) and a small one. Own picture DK_Salt that repeats every 6 studs (512).
import os, sys, math, random
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import base
from base import np, TEX
from surf import *
import fam
BL = [m for m in sys.argv[1:] if m != 'paint'] or len(sys.argv) < 2
if BL: from kit import *
TILE = 6.


def height(x, z, L, W, H, cut):
    """long heap that falls off with about 34 degrees; cut = how far the front (+z) is dug away"""
    n = lambda f, s: float(fl.fbm(np.float32([[x * f, 0, z * f]]), 1., 4, .5, s)[0]) - .5
    r = math.hypot(max(0, abs(x) - (L / 2 - W / 2)), z) / (W / 2); r *= 1 + .16 * n(.16, 3); h = H * max(0., 1.03 - r) ** .92 * 1.02 + .55 * n(.28, 5) * min(1, max(0, 1 - r) * 3)
    if cut: zc = W / 2 - cut + 1.1 * math.sin(x * .55) + .9 * n(.5, 9) * 2; h = h if z < zc else max(0., h - (z - zc) * 2.2) if z < zc + 3 else min(h, .10 + .5 * max(0, n(.6, 11)))
    return max(0., h)


def heap(L, W, H, nx, nz, cut):
    s = Shape(); hx, hz = L / 2 + .6, W / 2 + .4
    X = [math.copysign(abs(t) ** .92, t) * hx for t in np.linspace(-1, 1, nx + 1)]; Z = [math.copysign(abs(t) ** .95, t) * hz for t in np.linspace(-1, 1, nz + 1)]; r = random.Random(4); P = [[(x + (r.uniform(-.25, .25) if 0 < i < nx else 0), 0, z + (r.uniform(-.2, .2) if 0 < j < nz else 0)) for i, x in enumerate(X)] for j, z in enumerate(Z)]
    P = [[(x, height(x, z, L, W, H, cut), z) for x, _, z in row] for row in P]; ps = 1 / TILE
    for j in range(nz):
        for i in range(nx):
            q = [P[j][i], P[j][i + 1], P[j + 1][i + 1], P[j + 1][i]]
            for t in ((0, 2, 1), (0, 3, 2)) if (i + j) % 2 else ((0, 3, 1), (1, 3, 2)):
                p = [Vector(q[k]) for k in t]
                if max(v.y for v in p) < .012: continue
                n = (p[1] - p[0]).cross(p[2] - p[0]); a = 'y' if n.normalized().y > .55 else 'z' if abs(n.z) > abs(n.x) else 'x'; uv = [((v.x, v.z), (v.x, v.y), (v.z, v.y))['yzx'.index(a)] for v in p]; s.add(p, [(0, 1, 2)], 'salt', True, [[(u * ps, v * ps) for u, v in uv]], tag=None)
    return s


def tile(o):
    """picture coordinates inside 0..1: every triangle is moved to its own field, triangles over a border are cut there"""
    me = o.data; bm = bmesh.new(); bm.from_mesh(me); u = bm.loops.layers.uv['UVMap']; L = bm.loops.layers.uv['L']
    for f in bm.faces:
        for l in f.loops: l[u].uv = l[L].uv
    for ax in (0, 1):
        for k in range(-8, 9): # cut along the lines of the picture, in the flat numbers of the faces
            todo = [f for f in bm.faces if min(l[u].uv[ax] for l in f.loops) < k - 1e-5 and max(l[u].uv[ax] for l in f.loops) > k + 1e-5]
            for f in todo:
                ls = list(f.loops); cut = []
                for l in ls:
                    m = l.link_loop_next; a, b = l[u].uv[ax] - k, m[u].uv[ax] - k
                    if a * b < -1e-10: cut.append((l.vert, m.vert, a / (a - b)))
                    elif abs(a) < 1e-5: cut.append((l.vert, None, 0))
                if len(cut) < 2: continue
                co = []; uvs = {l.vert: l[u].uv.copy() for l in ls}; no = {l.vert: l.vert.normal.copy() for l in ls}; vs = []
                poly = []
                for l in ls:
                    m = l.link_loop_next; poly.append((l.vert.co.copy(), l[u].uv.copy())); a, b = l[u].uv[ax] - k, m[u].uv[ax] - k
                    if a * b < -1e-10: t = a / (a - b); poly.append((l.vert.co.lerp(m.vert.co, t), l[u].uv.lerp(m[u].uv, t)))
                for side in (-1, 1):
                    q = [p for p in poly if (p[1][ax] - k) * side > -1e-6]
                    if len(q) < 3: continue
                    g = bm.faces.new([bm.verts.new(c) for c, _ in q]); g.smooth = True
                    for l, (_, w) in zip(g.loops, q): l[u].uv = w; l[L].uv = w
                bm.faces.remove(f)
    for f in bm.faces:
        c = sum((l[u].uv for l in f.loops), Vector((0, 0))) / len(f.loops); d = Vector((math.floor(c.x), math.floor(c.y)))
        for l in f.loops: w = l[u].uv - d; l[u].uv = (min(1, max(0, w.x)), min(1, max(0, w.y)))
    bm.normal_update(); bm.to_mesh(me); bm.free(); return o


def shape():
    reset(); O = {}
    for n, a in (('Heap', (19.4, 14.5, 7.2, 22, 18, 5.2)), ('Small', (7.4, 5.6, 2.3, 10, 8, 0))):
        o = heap(*a).obj(n, 180, wn=False); bm = bmesh.new(); bm.from_mesh(o.data); bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=.002); bm.to_mesh(o.data); bm.free(); o.data.polygons.foreach_set('use_smooth', [True] * len(o.data.polygons)); o.data.update(); q = corner(o); vn = {}
        for v in o.data.vertices: vn[tuple(round(c, 3) for c in v.co)] = v.normal.copy()
        tile(o); near = lambda c: vn.get(tuple(round(x, 3) for x in c)); keys = list(vn); from mathutils.kdtree import KDTree; kd = KDTree(len(keys)); [kd.insert(k, i) for i, k in enumerate(keys)]; kd.balance(); N = []
        for p in o.data.polygons:
            for l in p.loop_indices:
                c = o.data.vertices[o.data.loops[l].vertex_index].co; m = near(c)
                if m is None: w = Vector(); [w.__iadd__(vn[keys[i]] / (d + .02)) for _, i, d in kd.find_n(c, 3)]; m = w.normalized()
                N.append(tuple(m))
        o.data.normals_split_custom_set(N); O[n] = o
    print({n: tris(o) for n, o in O.items()}); save('salt')


def paint():
    S = 512; K = 2; n = S * K; y, x = np.mgrid[0:n, 0:n].astype(np.float32); p = np.stack([(x + .5) / n * TILE, (y + .5) / n * TILE], -1).reshape(-1, 2)
    def ring(fn): # repeats: both sides are mixed over the border
        w = lambda t: np.clip((t - .0) / .22, 0, 1) * 1.; u, v = p[:, 0] / TILE, p[:, 1] / TILE; wx, wy = w(u), w(v); f = lambda dx, dy: fn(np.stack([p[:, 0] + dx * TILE, np.zeros(len(p)), p[:, 1] + dy * TILE], 1).astype(np.float32)); a = f(0, 0) * (wx * wy) + f(1, 0) * ((1 - wx) * wy) + f(0, 1) * (wx * (1 - wy)) + f(1, 1) * ((1 - wx) * (1 - wy)); k = np.sqrt((wx * wy) ** 2 + ((1 - wx) * wy) ** 2 + (wx * (1 - wy)) ** 2 + ((1 - wx) * (1 - wy)) ** 2); m = a.mean(); return m + (a - m) / k
    big = ring(lambda q: fl.fbm(q, .35, 5, .6, 3)); mid = ring(lambda q: fl.fbm(q, 1.9, 5, .55, 5)); w1 = lambda f, s: ring(lambda q: fl.worley(q, f, s)[0]); r1 = ring(lambda q: fl.worley(q, 11., 7)[2]); a, b = w1(11., 7), w1(3.2, 9)
    H = .040 * (1 - a) + .055 * (1 - b) + .10 * (mid - .5); g = (.86 + .16 * r1 - .15 * step(a, .4, .75)) * (.90 + .22 * step(1 - b, .2, .8)) * (.86 + .28 * mid); C = lin((224, 221, 213)) * g[:, None]; C += (lin((150, 138, 122)) - C) * (step(big, .52, .72) * .42)[:, None]; C += (lin((134, 104, 78)) - C) * (step(ring(lambda q: fl.fbm(q, 1.1, 5, .6, 11)), .62, .80) * .30)[:, None]; R = .86 - .30 * step(r1, .86, .97) * step(-a, -.4, -.15)
    H = H.reshape(n, n); d = n / TILE; gx = (np.roll(H, -1, 1) - np.roll(H, 1, 1)) / 2 * d; gy = (np.roll(H, -1, 0) - np.roll(H, 1, 0)) / 2 * d; N = np.dstack([-gx, gy, np.ones_like(H)]); N /= np.linalg.norm(N, axis=2, keepdims=True); files = {}
    for k, im, sz in (('C', srgb(np.clip(C, 0, 1)).reshape(n, n, 3), S), ('N', N * .5 + .5, S), ('R', np.repeat(R.reshape(n, n, 1), 1, 2)[..., 0], 256)): Image.fromarray((np.clip(im, 0, 1) * 255 + .5).astype(np.uint8)).resize((sz, sz), Image.LANCZOS).save(f'{TEX}/DK_Salt_{k}.png', optimize=True); files[k] = f'tex/DK_Salt_{k}.png'
    base.put_textures('DK_Salt', files); print('painted DK_Salt')


def write_():
    O = load('salt'); S = {'set': 'DK_Salt'}; write('SaltHeap', {'Salt': (O['Heap'], S)}, 'big heap, dug away in front (+z). The steps of boxes keep people off the slope', [BOX(0, .9, -.6, 17.5, 1.8, 11), BOX(0, 2.7, -1.4, 13.6, 1.8, 7.6), BOX(0, 4.4, -1.6, 10, 1.6, 5), BOX(0, 5.8, -1.6, 6.5, 1.3, 2.6)], tags=['cover'], kind='salt'); write('SaltHeapSmall', {'Salt': (O['Small'], S)}, '', [BOX(0, .5, 0, 5.4, 1.0, 3.8), BOX(0, 1.4, 0, 3, .8, 1.9)], kind='salt')


if __name__ == '__main__': fam.run(shape if BL else None, lambda: None, paint, write_ if BL else None)
