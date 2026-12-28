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


def noise(seed): return lambda x, z, f, k: float(fl.fbm(np.float32([[x * f, 0, z * f]]), 1., 4, .5, k + seed)[0]) - .5


def big(x, z, L=19.2, W=14.0, H=5.9, cut=5.4, n=noise(0)):
    """long heap that falls off with about 38 degrees; cut = how far the front (+z) is dug away"""
    r = math.hypot(max(0, abs(x) - (L - W) / 2), z) / (W / 2) * (1 + .30 * n(x, z, .16, 3)); t = max(0., 1.02 - r); h = H * (math.sqrt(t * t + .012) - .11) + .75 * n(x, z, .30, 5) * min(1, t * 3)
    if cut:
        zc = W / 2 - cut + 1.2 * math.sin(x * .55 + .6) + 2.0 * n(x, z, .5, 9); k = min(1, max(0, (L / 2 - 1.2 - abs(x)) / 3.0)); e = max(0., h - max(0, z - zc) * 2.0); low = min(h, max(.0, (.16 + .9 * n(x, z, .55, 11)) * min(1, t * 5))); h = h + (max(e, low) - h) * k if z > zc else h
    return max(0., h)


def small(x, z, n=noise(7)): return big(x, z, 7.2, 5.4, 2.1, 0, n)


def yard(x, z, n=noise(21)):
    """old caked road salt that stood in the rain: nearly a dome, a few bites of the loader"""
    a = math.atan2(z, x); r = math.hypot(x, z) / 8.0 * (1 + .16 * n(math.cos(a) * 3, math.sin(a) * 3, .7, 3) + .05 * n(x, z, .5, 4)); q = 1 - r ** 2.5
    if q <= 0: return 0.
    h = 6.6 * q ** .78; b = max(0., .30 - abs(((a / 6.2832 * 5 + .2) % 1) - .5)) * step1(r, .45, .85); return max(0., h - 2.6 * b * min(1, h) + .8 * n(x, z, .34, 6) * min(1, q * 3))


def step1(x, a, b): t = min(1., max(0., (x - a) / (b - a))); return t * t * (3 - 2 * t)


def slide(x, z, n=noise(33)):
    """the heap under the hatch of the belt: one can walk down on it. Wall at x -5.7 and at z -15.9, slope from z 0 (floor) back to z -12.5 (7.2 high), falls off to +x"""
    top = 7.2 * min(1, max(0, -z / 12.5))
    if x < 5.2: return max(0., top + (.03 + .16 * n(x, z, .8, 5)) * min(1, max(0, -z)))   # feet sink in a little
    return max(0., top - (x - 5.2) * .85 + .6 * n(x, z, .5, 3) * min(1, (x - 5.2) / 1.5) * min(1, top))


def heap(fn, x0, x1, z0, z1, nx, nz, at=(0, 0), seed=0, grow=1.):
    """sheet over a grid. Chart: u = x, v = way over the surface along z; at = place in the big chart, grow = scale in it"""
    r = random.Random(4 + seed); X = np.linspace(x0, x1, nx + 1); Z = np.linspace(z0, z1, nz + 1); G = [[(x + (r.uniform(-.22, .22) if 0 < i < nx else 0), z + (r.uniform(-.18, .18) if 0 < j < nz else 0)) for i, x in enumerate(X)] for j, z in enumerate(Z)]
    P = [[Vector((x, fn(x, z), z)) for x, z in row] for row in G]; Q = [[p.copy() for p in row] for row in P]
    for j in range(nz + 1): # points at the foot slide inwards to where the heap really begins, so its border is round and not a saw
        for i in range(nx + 1):
            if Q[j][i].y > .012: continue
            nb = [Q[b][a] for b in range(max(0, j - 1), min(nz, j + 1) + 1) for a in range(max(0, i - 1), min(nx, i + 1) + 1) if Q[b][a].y > .012]
            if not nb: continue
            c = sum(nb, Vector()) / len(nb); v = Q[j][i]; lo, hi = 0., 1.
            for _ in range(12): t = (lo + hi) / 2; lo, hi = (lo, t) if fn(v.x + (c.x - v.x) * t, v.z + (c.z - v.z) * t) > .01 else (t, hi)
            t = min(hi, .85); P[j][i] = Vector((v.x + (c.x - v.x) * t, -.03, v.z + (c.z - v.z) * t))
    mid = min(range(nz + 1), key=lambda j: abs(Z[j] - (z0 + z1) / 2)); A = [[0.] * (nx + 1) for _ in range(nz + 1)]; way = lambda a, b: math.hypot(a.y - b.y, a.z - b.z)
    for i in range(nx + 1):
        A[mid][i] = P[mid][i].z - (z0 + z1) / 2
        for j in range(mid + 1, nz + 1): A[j][i] = A[j - 1][i] + way(P[j][i], P[j - 1][i])
        for j in range(mid - 1, -1, -1): A[j][i] = A[j + 1][i] - way(P[j][i], P[j + 1][i])
    w = nx + 1; f = []; uv = []; c = lambda k: P[k // w][k % w]; xm = (x0 + x1) / 2
    for j in range(nz):
        for i in range(nx):
            q = (j * w + i, j * w + i + 1, (j + 1) * w + i + 1, (j + 1) * w + i); short = (c(q[0]) - c(q[2])).length < (c(q[1]) - c(q[3])).length
            for t in ((q[0], q[2], q[1]), (q[0], q[3], q[2])) if short else ((q[0], q[3], q[1]), (q[1], q[3], q[2])):
                if max(Q[k // w][k % w].y for k in t) > .012: f.append(t); uv.append([((c(k).x - xm) * grow + at[0], -A[k // w][k % w] * grow - at[1]) for k in t])
    s = Shape(); s.add([tuple(p) for r_ in P for p in r_], f, 'salt', True, uv, 1.0); return s


def shape():
    reset(); O = {'Heap': heap(big, -10.1, 10.1, -7.4, 7.4, 32, 26), 'Small': heap(small, -4.1, 4.1, -3.1, 3.1, 14, 11, (1.0, -4.9), 7), 'Yard': heap(yard, -8.7, 8.7, -8.7, 8.7, 24, 24, (0, 0), 9, .86), 'Slide': heap(slide, -5.7, 14.2, -15.9, .2, 26, 20, (0, 0), 12, .90)}
    O = {n: s.obj(n, 180, wn=False) for n, s in O.items()}
    for o in O.values():
        bm = bmesh.new(); bm.from_mesh(o.data); bmesh.ops.delete(bm, geom=[v for v in bm.verts if not v.link_faces], context='VERTS'); bm.to_mesh(o.data); bm.free(); o.data.update()
    L = {n: np.empty(len(o.data.loops) * 2, np.float32) for n, o in O.items()}; [O[n].data.uv_layers['L'].data.foreach_get('uv', a) for n, a in L.items()]; u = L['Heap'].reshape(-1, 2); lo, hi = u.min(0), u.max(0); s = float((hi - lo).max()) * 1.008; print('chart', lo, hi, 'pixels per stud', round(1024 / s, 1))
    for n, a in L.items():
        a = a.reshape(-1, 2); m = (a.min(0) + a.max(0)) / 2 if n in ('Yard', 'Slide') else (lo + hi) / 2; q = (a - m) / s + .5; print(n, q.min(0), q.max(0)); assert q.min() > 0 and q.max() < 1, (n, q.min(0), q.max(0)); O[n].data.uv_layers['UVMap'].data.foreach_set('uv', q.astype(np.float32).ravel())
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
    write('SaltHeapYard', {'Salt': (O['Yard'], S)}, 'round heap of caked road salt for the yard, radius 8, 6.6 high. May be scaled .8 to 1.1 and turned', [BOX(0, 3.1, 0, 11.4, 6.2, 11.4), BOX(0, 3.1, 0, 11.4, 6.2, 11.4, 45)], tags=['cover'], kind='salt')
    write('SaltSlide', {'Salt': (O['Slide'], S)}, 'heap under the hatch of the belt, walls at x -5.7 and z -15.9. One can walk on it: slope from the floor at z 0 to 7.2 high at z -12.5, 11 wide; put a wedge into it as ground', [], kind='salt', pivot='foot of the slope, middle of its 11 studs')


if __name__ == '__main__': fam.run(shape if BL else None, bake if BL else None, paint, write_ if BL else None)
