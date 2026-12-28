# Loose coarse salt: the big heap of the hall (a loader has bitten into its front, one sees the grey layers of older salt) and a small one. Picture set DK_Salt (1024),
# one big chart: u = x, v = way over the surface along z, so nothing is stretched on the steep side. The small heap lies on the back slope of the big one in the picture
import os, sys, math, random
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import base
from base import np
from surf import *
import fam
BL = [m for m in sys.argv[1:] if m != 'paint'] or len(sys.argv) < 2
if BL: from kit import *


def height(x, z, L, W, H, cut, seed=0):
    """long heap that falls off with about 38 degrees; cut = how far the front (+z) is dug away"""
    n = lambda f, s: float(fl.fbm(np.float32([[x * f, 0, z * f]]), 1., 4, .5, s + seed)[0]) - .5
    r = math.hypot(max(0, abs(x) - (L - W) / 2), z) / (W / 2) * (1 + .30 * n(.16, 3)); t = max(0., 1.02 - r); h = H * (math.sqrt(t * t + .012) - .11) + .75 * n(.30, 5) * min(1, t * 3)
    if cut:
        zc = W / 2 - cut + 1.2 * math.sin(x * .55 + .6) + 2.0 * n(.5, 9); k = min(1, max(0, (L / 2 - 1.2 - abs(x)) / 3.0)); e = max(0., h - max(0, z - zc) * 2.0); low = min(h, max(.0, (.16 + .9 * n(.55, 11)) * min(1, t * 5))); h = h + (max(e, low) - h) * k if z > zc else h
    return max(0., h)


def heap(L, W, H, nx, nz, cut, seed=0, at=(0, 0)):
    hx, hz = L / 2 + .5, W / 2 + .4; r = random.Random(4 + seed); X = np.linspace(-hx, hx, nx + 1); Z = np.linspace(-hz, hz, nz + 1); G = [[(x + (r.uniform(-.22, .22) if 0 < i < nx else 0), z + (r.uniform(-.18, .18) if 0 < j < nz else 0)) for i, x in enumerate(X)] for j, z in enumerate(Z)]
    P = [[Vector((x, height(x, z, L, W, H, cut, seed), z)) for x, z in row] for row in G]; mid = min(range(nz + 1), key=lambda j: abs(Z[j])); A = [[0.] * (nx + 1) for _ in range(nz + 1)]; way = lambda a, b: math.hypot(a.y - b.y, a.z - b.z)
    for i in range(nx + 1):
        A[mid][i] = P[mid][i].z
        for j in range(mid + 1, nz + 1): A[j][i] = A[j - 1][i] + way(P[j][i], P[j - 1][i])
        for j in range(mid - 1, -1, -1): A[j][i] = A[j + 1][i] - way(P[j][i], P[j + 1][i])
    w = nx + 1; f = []; uv = []; c = lambda k: P[k // w][k % w]
    for j in range(nz):
        for i in range(nx):
            q = (j * w + i, j * w + i + 1, (j + 1) * w + i + 1, (j + 1) * w + i); short = (c(q[0]) - c(q[2])).length < (c(q[1]) - c(q[3])).length
            for t in ((q[0], q[2], q[1]), (q[0], q[3], q[2])) if short else ((q[0], q[3], q[1]), (q[1], q[3], q[2])):
                if max(c(k).y for k in t) > .012: f.append(t); uv.append([(c(k).x + at[0], -A[k // w][k % w] - at[1]) for k in t])
    s = Shape(); s.add([tuple(p) for r_ in P for p in r_], f, 'salt', True, uv, 1.0); return s


def shape():
    reset(); O = {'Heap': heap(19.2, 14.0, 5.9, 32, 26, 5.4).obj('Heap', 180, wn=False), 'Small': heap(7.2, 5.4, 2.1, 14, 11, 0, 7, (1.0, -4.9)).obj('Small', 180, wn=False)}
    for o in O.values():
        bm = bmesh.new(); bm.from_mesh(o.data); bmesh.ops.delete(bm, geom=[v for v in bm.verts if not v.link_faces], context='VERTS'); bm.to_mesh(o.data); bm.free(); o.data.update()
    L = {n: np.empty(len(o.data.loops) * 2, np.float32) for n, o in O.items()}; [O[n].data.uv_layers['L'].data.foreach_get('uv', a) for n, a in L.items()]; u = L['Heap'].reshape(-1, 2); lo, hi = u.min(0), u.max(0); s = float((hi - lo).max()) * 1.008; print('chart', lo, hi, 'pixels per stud', round(1024 / s, 1))
    for n, a in L.items(): q = (a.reshape(-1, 2) - (lo + hi) / 2) / s + .5; assert q.min() > 0 and q.max() < 1, (n, q.min(0), q.max(0)); O[n].data.uv_layers['UVMap'].data.foreach_set('uv', np.stack([q[:, 0], q[:, 1]], 1).astype(np.float32).ravel())
    print({n: (tris(o), [round(v, 1) for v in o.dimensions]) for n, o in O.items()}); draft('salt', [O['Heap']]); save('salt')


def bake(): O = load('salt'); buffers('salt', [[O['Heap']]], ao=2.6, cav=.5)


def heapsalt(c):
    P, N = c.P, c.N; y = P[:, 1]; s = raw_salt(c, (226, 223, 215)); steep = step(-N[:, 1], -.72, -.48); f = c.fbm((.20, 2.6, .20), 5, 3, .55); s.over(step(f, .50, .60) * steep * .55, (168, 162, 150)); s.over(step(f, .66, .74) * steep * .55, (140, 122, 102)); s.H += .05 * (f - .5) * steep
    tooth = np.abs(np.sin((P[:, 0] + .25 * c.fbm(.7, 2, 8)) * np.pi / .46)); m = steep * step(c.fbm((.5, .3, .5), 3, 9), .42, .60); s.H -= .06 * step(tooth, .75, 1.0) * m; s.mul(1 - .13 * step(tooth, .80, 1.0) * m)   # marks of the shovel
    run = c.fbm((2.3, .5, .55), 4, 5); s.mul(.93 + .14 * run); s.H += .03 * (run - .5); w = fl.worley(P, 1.05, 6)[0]; s.H += .07 * step(-w, -.42, -.12) * step(c.fbm(.6, 3, 12), .5, .7)   # small slides, lumps
    foot = np.clip(step(-y, -.95, -.05) * (.25 + 1.0 * c.fbm(1.1, 5, 13, .6)), 0, 1); s.over(foot * .55, (128, 118, 104)); s.over(step(c.fbm(1.8, 5, 14, .6), .62, .76) * foot * .6, (92, 78, 66)); return s


def paint(): T = Set('salt'); T.paint({'salt': heapsalt}); T.save('DK_Salt')


def write_():
    O = load('salt'); S = {'set': 'DK_Salt'}; write('SaltHeap', {'Salt': (O['Heap'], S)}, 'big heap, dug away in front (+z): the grey layers show there. Colliders are steps, nobody can stand on the slope', [BOX(0, .9, -1.6, 15.6, 1.8, 8.4), BOX(0, 2.6, -1.5, 11.6, 1.7, 5.6), BOX(0, 4.1, -1.2, 8.2, 1.4, 3.0)], tags=['cover', 'landmark'], kind='salt')
    write('SaltHeapSmall', {'Salt': (O['Small'], S)}, 'can be turned and scaled a little', [BOX(0, .45, 0, 5.0, .9, 3.4), BOX(0, 1.25, 0, 2.8, .7, 1.6)], kind='salt')


if __name__ == '__main__': fam.run(shape if BL else None, bake if BL else None, paint, write_ if BL else None)
