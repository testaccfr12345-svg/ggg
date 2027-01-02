"""round.py: gives the clothes of finished people the soft edges of the Roblox R6 body (avatar/meshes/leftarm.mesh: 0.065 wide), pictures and places stay as they are.
    python3 round.py OUT WHO ...        reads people/WHO/WHO.fbx, writes OUT/WHO.fbx and OUT/WHO.json (sizes and places of the pieces). A look before it counts
    python3 round.py --in WHO ...       puts it into people/WHO: WHO.fbx and person.json (build.soft = true, never twice). make.py does this at its end
Owner, 30 Dec 2026: "make their arms like the edges smooth cuz rn its so sharp. do it like a real r6 fit".
How: every wall is cut close to the edges of its block, then each point goes onto a box with round edges. A layer that lies higher stays higher, so nothing comes through."""
import json, os, sys
HERE = os.path.dirname(os.path.abspath(__file__))
VENV = os.environ.get("KIT_PYTHON", "/tmp/claude-0/s/397983799441/scratchpad/bl/venv/bin/python")
try:
    import bpy  # comes before bmesh
except ImportError:
    if sys.executable == VENV:
        raise
    os.execv(VENV, [VENV] + sys.argv)
sys.path[:0] = [HERE, os.path.join(HERE, "../../tools")]
import bmesh, numpy as np
import blend, meshes
R = 0.065  # as Roblox has it
HALF = {"Torso": (1, 1, .5), "Left Arm": (.5, 1, .5), "Right Arm": (.5, 1, .5), "Left Leg": (.5, 1, .5), "Right Leg": (.5, 1, .5)}


KEEP = []


def near(e, half):
    """may this line go? only what lies in the flat part of a wall: the lines beside the edges are needed"""
    a, b = (v.co.y for v in e.verts)
    if abs(a - b) < 1e-4 and any(abs(a - y) < 2e-4 for y in KEEP):
        return False
    c = [abs(x) for v in e.verts for x in v.co]
    return sum(1 for ax in range(3) if max(c[ax], c[ax + 3]) > half[ax] - R - .001) < 2


def cut(pos, uv, half, isl):
    """the triangles, cut beside every edge"""
    KEEP.clear(); P, inv = np.unique(np.round(pos.reshape(-1, 3), 5), axis=0, return_inverse=True)
    inv = inv.reshape(-1, 3); ok = (inv[:, 0] != inv[:, 1]) & (inv[:, 1] != inv[:, 2]) & (inv[:, 0] != inv[:, 2])
    bm = bmesh.new(); lay = bm.loops.layers.uv.new("UVMap"); num = bm.faces.layers.int.new("isl"); vs = {}
    for t, u, c in zip(inv[ok], uv[ok], isl[ok]):
        w = [vs.get((c, i)) or vs.setdefault((c, i), bm.verts.new(P[i])) for i in t]
        try: f = bm.faces.new(w)
        except ValueError:  # the same triangle once more, seen from behind
            f = bm.faces.new([bm.verts.new(P[i]) for i in t])
        f[num] = int(c)
        for l, q in zip(f.loops, u): l[lay].uv = q
    wide = {c for c in set(isl.tolist()) if np.ptp(pos[isl == c].reshape(-1, 3)[:, [0, 2]], axis=0).max() > .5}  # buttons and loops are not cut: they have no wall that has to bend
    def big():
        fs = [f for f in bm.faces if f[num] in wide]; es = {e for f in fs for e in f.edges}; vs = {v for f in fs for v in f.verts}
        return list(vs) + list(es) + fs
    for ax in range(3):
        for s in (-1, 1):
            if True:  # one cut and a soft light over it, exactly as Roblox does it
                n = [0, 0, 0]; n[ax] = 1; c = [0, 0, 0]; c[ax] = s * (half[ax] - R + .004)
                bmesh.ops.bisect_plane(bm, geom=big(), dist=1e-5, plane_co=c, plane_no=n)
    ys, n = np.unique(np.round(P[:, 1], 3), return_counts=True)
    for y in ys[(n >= 8) & (np.abs(ys) < half[1] - R)][:16]:  # upper and lower end of every belt and hem: the wall under it is taken out later
        bmesh.ops.bisect_plane(bm, geom=big(), dist=1e-5, plane_co=(0, y, 0), plane_no=(0, 1, 0))
        KEEP.append(y)
    bm.normal_update()
    bmesh.ops.triangulate(bm, faces=bm.faces[:])
    bm.verts.index_update(); V = np.array([v.co[:] for v in bm.verts]); T, U, C = [], [], []
    for f in bm.faces:
        if f.calc_area() > 1e-9: T.append([v.index for v in f.verts]); U.append([l[lay].uv[:] for l in f.loops]); C.append(f[num])
    bm.free(); return V, np.array(T), np.array(U), np.array(C)


def soft(V, half):
    h = np.array(half); a = np.abs(V); e = np.maximum((a - h).max(1), 0)[:, None]
    k = np.clip((.40 - e) / .15, 0, 1)  # what stands far off (a bag, a cloth) keeps its shape
    core = h + e - R; d = np.maximum(a - core, 0); m = d.max(1, keepdims=True); l = np.linalg.norm(d, axis=1, keepdims=True)
    new = np.minimum(a, core) + d * np.where(l > 1e-9, m / np.maximum(l, 1e-9), 1)
    return np.sign(V) * (a + (new - a) * k)


SIDES = {"Torso": ((1, .9995), (-1, .9995)), "Left Arm": ((1, .5),), "Right Arm": ((-1, .5),), "Left Leg": ((1, .4998),), "Right Leg": ((-1, .4998),)}


def apart(V, block, wide):
    """arm and chest, leg and leg never share the same space: every vest was 0.012 to 0.023 INSIDE the sleeve beside it, and two walls so near to each other flicker (owner, 30 Dec 2026: armpit).
    Now they only touch, as the blocks of Roblox do: chest 0.9995, sleeve 1.0. What lies on a wall (belt, seam) stays above it"""
    V = V.copy()
    for s, end in SIDES[block]:
        u = V[:, 0] * s; top = u.max(); start = wide - .12
        if top > end:
            far = u > wide  # layers over the wall: at most 0.006 of them
            deep = min(.006, top - wide) if top > wide + 1e-4 else 0
            wall = end - deep
            new = np.where(far, wall + (u - wide) * deep / max(top - wide, 1e-6), np.where(u > start, start + (u - start) * (wall - start) / (wide - start), u))
            V[:, 0] = new * s
    return V


def islands(P):
    """number of the loose piece every triangle belongs to. Pieces are numbered as they were put on: shirt first, then what is worn over it"""
    _, inv = np.unique(np.round(P.reshape(-1, 3), 4), axis=0, return_inverse=True); inv = inv.reshape(-1, 3); par = list(range(inv.max() + 1))
    def top(i):
        while par[i] != i: par[i] = par[par[i]]; i = par[i]
        return i
    for t in inv: par[top(t[0])] = top(t[1]); par[top(t[1])] = top(t[2])
    c = [top(t[0]) for t in inv]; num = {k: i for i, k in enumerate(dict.fromkeys(c))}
    return np.array([num[k] for k in c])


GRID = np.array([(i, j, 9 - i - j) for i in range(10) for j in range(10 - i)], float) / 9 * .97 + .01  # 55 points of a triangle, close to its edges too: a wall is only taken out when it is hidden everywhere (else a hole)


def bare(V, T, U, C):
    """takes out every piece of wall that lies hidden under a belt, a hem or another cloth, and one of two walls in the very same place (the sides under the armpit had two): nobody sees it, and two walls over each other flicker"""
    from mathutils import Vector
    from mathutils.bvhtree import BVHTree
    tree = BVHTree.FromPolygons(V.tolist(), T.tolist()); P = V[T]; N = np.cross(P[:, 1] - P[:, 0], P[:, 2] - P[:, 0]); N /= np.maximum(np.linalg.norm(N, axis=1), 1e-12)[:, None]; keep = np.ones(len(T), bool)
    def hidden(i, p, n):
        at = p - n * 1.5e-4
        for _ in range(8):
            h = tree.ray_cast(Vector(at), Vector(n), .03)
            if h[0] is None: return False
            q = np.array(h[0]); j = h[2]; d = (q - p) @ n
            if d > .03: return False
            if j != i and C[j] != C[i] and np.dot(np.array(h[1]), n) > .97 and (d > 1.5e-4 or C[j] > C[i]): return True
            at = q + n * 1e-6 if d > 1.5e-4 else at
            if d <= 1.5e-4:  # two in the same place: look for all of them
                return any(k != i and C[k] > C[i] and abs((V[T[k][0]] - p) @ n) < 1.5e-4 for _, _, k, _ in tree.find_nearest_range(Vector(p), 2e-4)) or more(i, q + n * 3e-4, p, n)
        return False
    def more(i, at, p, n):
        h = tree.ray_cast(Vector(at), Vector(n), .03)
        return h[0] is not None and C[h[2]] != C[i] and np.dot(np.array(h[1]), n) > .97
    for i, (q, n) in enumerate(zip(P, N)):
        if hidden(i, q.mean(0), n): keep[i] = not all(hidden(i, p, n) for p in GRID @ q)
    return T[keep], U[keep], C[keep]


def lift(V, T, C):
    """a cloth that lies closer than 0.008 on the one below it goes 0.006 up, and with it all that is worn over it"""
    from mathutils import Vector
    from mathutils.bvhtree import BVHTree
    tree = BVHTree.FromPolygons(V.tolist(), T.tolist()); P = V[T]; N = np.cross(P[:, 1] - P[:, 0], P[:, 2] - P[:, 0]); A = np.linalg.norm(N, axis=1); N /= np.maximum(A, 1e-12)[:, None]; low = {}
    for i in np.flatnonzero((np.abs(N[:, 2]) > .97) & (A > .004)):
        for p in GRID[::4] @ P[i]:
            h = tree.ray_cast(Vector(p + N[i] * 1e-4), Vector(N[i]), .008)
            if h[0] is not None and C[h[2]] > C[i] and h[1][2] * N[i][2] > .97: low[C[h[2]]] = low.get(C[h[2]], 0) + A[i] / 2 / len(GRID[::4])
    V = V.copy()
    for c in sorted(k for k, a in low.items() if a > .02):
        v = np.unique(T[C >= c]); v = v[np.abs(V[v, 2]) > .47]; V[v, 2] += np.sign(V[v, 2]) * .006
    return V


def area(V, T): return np.linalg.norm(np.cross(V[T[:, 1]] - V[T[:, 0]], V[T[:, 2]] - V[T[:, 0]]), axis=1).sum() / 2


def light(V, T, U):
    """puts the many little triangles of a flat wall together again: same look, less work for a phone. Wall by wall, and only where the result is flat, whole and has no hole"""
    bm = bmesh.new(); lay = bm.loops.layers.uv.new("UVMap"); used, inv = np.unique(T, return_inverse=True); inv = inv.reshape(-1, 3); vs = [bm.verts.new(V[i]) for i in used]
    for t, u in zip(inv, U):
        try: f = bm.faces.new([vs[i] for i in t])
        except ValueError: f = bm.faces.new([bm.verts.new(V[used[i]]) for i in t])
        for l, q in zip(f.loops, u): l[lay].uv = q
    bm.normal_update()
    todo = sorted((e for e in bm.edges if len(e.link_faces) == 2), key=lambda e: -e.calc_length())
    for e in todo:  # one line after the other: two flat neighbours become one wall as long as it stays convex
        if not e.is_valid or len(e.link_faces) != 2: continue
        f, g = e.link_faces
        if f.normal.dot(g.normal) < .99995: continue
        same = all((l[lay].uv - m[lay].uv).length < 1e-5 for v in e.verts for l in f.loops if l.vert == v for m in g.loops if m.vert == v)
        shared = sum(1 for v in f.verts if v in g.verts)
        if not same or shared != 2: continue
        lf = [l for l in f.loops if l.edge == e][0]; lg = [l for l in g.loops if l.edge == e][0]; n = f.normal; ok = True
        for p, q, r in ((lf.link_loop_prev.vert.co, lf.vert.co, lg.link_loop_next.link_loop_next.vert.co), (lg.link_loop_prev.vert.co, lg.vert.co, lf.link_loop_next.link_loop_next.vert.co)):
            x = (q - p).cross(r - q).dot(n)
            if x < -1e-7: ok = False
        if ok: bmesh.utils.face_join([f, g], True)
    bmesh.ops.triangulate(bm, faces=bm.faces[:]); bm.verts.index_update(); W = np.array([v.co[:] for v in bm.verts]); T, U = [], []
    for f in bm.faces:
        if f.calc_area() > 1e-9: T.append([v.index for v in f.verts]); U.append([l[lay].uv[:] for l in f.loops])
    bm.free(); return W, np.array(T), np.array(U)


def hand(V=None, T=None):
    """the skin one sees of an arm: from a little above the hem down to the hand, with the soft edges of R6. Under the sleeve there is none, so none can shine through"""
    from mathutils import Vector
    from mathutils.bvhtree import BVHTree
    top = 1.0
    if V is not None:
        tree = BVHTree.FromPolygons(V.tolist(), T.tolist())
        for y in np.arange(.93, -1, -.01):
            if any(tree.ray_cast(Vector((.1, y, .1)), Vector(d), .8)[0] is None for d in ((1, 0, 0), (-1, 0, 0), (0, 0, 1), (0, 0, -1))): break
            top = y
        top = min(1.0, top + .06) if top < .93 else 1.0
        if top <= -.88: return None  # gloves
    a, r = .4975, R; ring = lambda y, c: [(x * (c if k else a - r), y, z * (a - r if k else c)) for x, z, k in ((-1, -1, 0), (1, -1, 0), (1, -1, 1), (1, 1, 1), (1, 1, 0), (-1, 1, 0), (-1, 1, 1), (-1, -1, 1))]
    rows = [[(x, -.996, z) for x, _, z in ring(0, a - r)], ring(-.996 + r, a), ring(top - (r if top > .99 else 0), a)] + ([[(x, top - .004, z) for x, _, z in ring(0, a - r)]] if top > .99 else [])
    P = np.array([p for q in rows for p in q], float); F = []
    for i in range(len(rows) - 1):
        for k in range(8): A, B, C, D = i * 8 + k, i * 8 + (k + 1) % 8, (i + 1) * 8 + (k + 1) % 8, (i + 1) * 8 + k; F += [(A, B, C), (A, C, D)]
    n = (len(rows) - 1) * 8; F += [(0, k + 1, k) for k in range(1, 7)] + ([(n, n + k, n + k + 1) for k in range(1, 7)] if top > .99 else [])
    F = np.array(F); Q = P[F]; N = np.cross(Q[:, 1] - Q[:, 0], Q[:, 2] - Q[:, 0]); out = Q.mean(1) - np.array([0, np.clip(Q.mean(1)[:, 1], -.4, .4)[0], 0]) * 0
    out[:, 1] = np.where(out[:, 1] < -.9, out[:, 1] + .5, np.where(out[:, 1] > .9, out[:, 1] - .5, 0)); wrong = (N * out).sum(1) < 0; F[wrong] = F[wrong][:, ::-1]
    ok = np.linalg.norm(N, axis=1) > 1e-9; return P, F[ok]


def fights(V, T, block):
    """square studs where two walls that look the same way lie closer than 0.006 over each other"""
    from mathutils import Vector
    from mathutils.bvhtree import BVHTree
    tree = BVHTree.FromPolygons(V.tolist(), T.tolist()); P = V[T]; N = np.cross(P[:, 1] - P[:, 0], P[:, 2] - P[:, 0]); A = np.linalg.norm(N, axis=1) / 2; bad = 0
    for p, n, a in zip(P.mean(1), N, A):
        if a < 2e-4: continue
        n = n / (2 * a); h = tree.ray_cast(Vector(p + n * 1e-5), Vector(n), .006)
        if h[0] is not None and np.dot(np.array(h[1]), n) > .97: bad += a
    return bad


def person(who, out):
    d = json.load(open(f"{HERE}/../{who}/person.json")); info = d["build"]["pieces"]
    if d["build"].get("soft"): print(who, "is soft already"); return
    blend.start(); objs = {}; sleeve = {}
    info = {n: e for n, e in info.items() if not e.get("skin")}
    got = {m["name"]: m for m in meshes.read_fbx(f"{HERE}/../{who}/{who}.fbx")}; tris = 0
    for n, e in info.items():
        g = got[n]; at = np.array(blend.RIG[e["block"] or "Head"], float); pos = g["pos"] - at; uv = np.stack([g["uv"][..., 0], 1 - g["uv"][..., 1]], -1)
        if e["block"] in HALF and not n.startswith("Prop_"):
            C = islands(pos); show = np.ones(len(pos), bool)
            for x0, y0, x1, y1 in d.get("gone", ()):  # pieces he does not wear any more, by their place seen from the front
                for c in set(C.tolist()):
                    q = pos[C == c]; box = [q[..., 0].min(), q[..., 1].min(), q[..., 0].max(), q[..., 1].max()]
                    if np.abs(np.array(box) - (x0, y0, x1, y1)).max() < .004: show[C == c] = False
            V, T, U, C = cut(pos[show], uv[show], HALF[e["block"]], C[show]); T, U, C = bare(V, T, U, C); V = lift(V, T, C); V = soft(apart(V, e["block"], HALF[e["block"]][0]) if n.startswith("Clothes_") else V, HALF[e["block"]]); a0 = area(V, T); V, T, U = light(V, T, U); assert abs(area(V, T) - a0) < .002, (who, n)
            o = blend.mesh(n, V, T, U, 46, at)
        else:  # hair, hats, things: as they were, with their own light
            V, T = pos.reshape(-1, 3), np.arange(len(pos) * 3).reshape(-1, 3); o = blend.mesh(n, V, T, uv, 46, at)
            o.data.normals_split_custom_set((g["nrm"].reshape(-1, 3) @ blend.TO.T).tolist())
        if e["block"] in ("Left Arm", "Right Arm") and n.startswith("Clothes_"): sleeve[e["block"]] = (V, T)
        if n.startswith("Clothes_") and (b := fights(V, T, e["block"])) > .004: print("  NEAR", who, n, round(b, 4))
        lo, hi = V.min(0), V.max(0); objs[n] = (o, dict(e, size=[round(float(x), 4) for x in hi - lo], offset=[round(float(x), 4) for x in (lo + hi) / 2], triangles=len(T))); tris += len(T)
    for b in ("Left Arm", "Right Arm"):
        h = None if b in d["build"]["hide"] else hand(*sleeve.get(b, ()))
        if h:
            V, T = h; n = "Skin_" + b.replace(" ", ""); lo, hi = V.min(0), V.max(0); tris += len(T)
            objs[n] = (blend.mesh(n, V, T, np.full((len(T), 3, 2), .5), 50, blend.RIG[b]), dict(block=b, skin=True, size=[round(float(x), 4) for x in hi - lo], offset=[round(float(x), 4) for x in (lo + hi) / 2], triangles=len(T)))
    if out == "--in":
        import make
        d["build"].update(pieces={n: i for n, (_, i) in objs.items()}, triangles=tris, soft=True); blend.export(f"{HERE}/../{who}/{who}.fbx", objs)
        open(f"{HERE}/../{who}/person.json", "w").write(make.tidy(d)); print(who, tris, flush=True); return
    os.makedirs(out, exist_ok=True); blend.export(f"{out}/{who}.fbx", objs)
    json.dump({n: i for n, (_, i) in objs.items()}, open(f"{out}/{who}.json", "w")); print(who, d["build"]["triangles"], "->", tris, flush=True)


for w in sys.argv[2:]: person(w, sys.argv[1])
