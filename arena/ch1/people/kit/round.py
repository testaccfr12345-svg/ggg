"""round.py: gives the clothes of finished people the soft edges of the Roblox R6 body (avatar/meshes/leftarm.mesh: 0.065 wide), pictures and places stay as they are.
    python3 round.py OUT WHO ...        reads people/WHO/WHO.fbx, writes OUT/WHO.fbx and OUT/WHO.json (sizes and places of the pieces)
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


def near(e, half):
    """may this line go? only what lies in the flat part of a wall: the lines beside the edges are needed"""
    c = [abs(x) for v in e.verts for x in v.co]
    return sum(1 for ax in range(3) if max(c[ax], c[ax + 3]) > half[ax] - R - .001) < 2


def cut(pos, uv, half):
    """the triangles, cut beside every edge"""
    P, inv = np.unique(np.round(pos.reshape(-1, 3), 5), axis=0, return_inverse=True)
    inv = inv.reshape(-1, 3); ok = (inv[:, 0] != inv[:, 1]) & (inv[:, 1] != inv[:, 2]) & (inv[:, 0] != inv[:, 2])
    bm = bmesh.new(); lay = bm.loops.layers.uv.new("UVMap"); vs = [bm.verts.new(p) for p in P]
    for t, u in zip(inv[ok], uv[ok]):
        try: f = bm.faces.new([vs[i] for i in t])
        except ValueError:  # the same triangle once more, seen from behind
            f = bm.faces.new([bm.verts.new(P[i]) for i in t])
        for l, q in zip(f.loops, u): l[lay].uv = q
    for ax in range(3):
        for s in (-1, 1):
            if True:  # one cut and a soft light over it, exactly as Roblox does it
                n = [0, 0, 0]; n[ax] = 1; c = [0, 0, 0]; c[ax] = s * (half[ax] - R + .004)
                bmesh.ops.bisect_plane(bm, geom=bm.verts[:] + bm.edges[:] + bm.faces[:], dist=1e-5, plane_co=c, plane_no=n)
    bm.normal_update()
    bmesh.ops.dissolve_limit(bm, angle_limit=.012, use_dissolve_boundaries=False, verts=bm.verts[:], edges=[e for e in bm.edges if near(e, half)], delimit={"UV", "SEAM"})
    bmesh.ops.triangulate(bm, faces=bm.faces[:])
    bm.verts.index_update(); V = np.array([v.co[:] for v in bm.verts]); T, U = [], []
    for f in bm.faces:
        if f.calc_area() > 1e-9: T.append([v.index for v in f.verts]); U.append([l[lay].uv[:] for l in f.loops])
    bm.free(); return V, np.array(T), np.array(U)


def soft(V, half):
    h = np.array(half); a = np.abs(V); e = np.maximum((a - h).max(1), 0)[:, None]
    k = np.clip((.40 - e) / .15, 0, 1)  # what stands far off (a bag, a cloth) keeps its shape
    core = h + e - R; d = np.maximum(a - core, 0); m = d.max(1, keepdims=True); l = np.linalg.norm(d, axis=1, keepdims=True)
    new = np.minimum(a, core) + d * np.where(l > 1e-9, m / np.maximum(l, 1e-9), 1)
    return np.sign(V) * (a + (new - a) * k)


def person(who, out):
    d = json.load(open(f"{HERE}/../{who}/person.json")); info = d["build"]["pieces"]; blend.start(); objs = {}
    got = {m["name"]: m for m in meshes.read_fbx(f"{HERE}/../{who}/{who}.fbx")}; tris = 0
    for n, e in info.items():
        g = got[n]; at = np.array(blend.RIG[e["block"] or "Head"], float); pos = g["pos"] - at; uv = np.stack([g["uv"][..., 0], 1 - g["uv"][..., 1]], -1)
        if e["block"] in HALF and not n.startswith("Prop_"):
            V, T, U = cut(pos, uv, HALF[e["block"]]); V = soft(V, HALF[e["block"]]); o = blend.mesh(n, V, T, U, 46, at)
        else:  # hair, hats, things: as they were, with their own light
            V, T = pos.reshape(-1, 3), np.arange(len(pos) * 3).reshape(-1, 3); o = blend.mesh(n, V, T, uv, 46, at)
            o.data.normals_split_custom_set((g["nrm"].reshape(-1, 3) @ blend.TO.T).tolist())
        lo, hi = V.min(0), V.max(0); objs[n] = (o, dict(e, size=[round(float(x), 4) for x in hi - lo], offset=[round(float(x), 4) for x in (lo + hi) / 2], triangles=len(T))); tris += len(T)
    os.makedirs(out, exist_ok=True); blend.export(f"{out}/{who}.fbx", objs)
    json.dump({n: i for n, (_, i) in objs.items()}, open(f"{out}/{who}.json", "w")); print(who, d["build"]["triangles"], "->", tris, flush=True)


for w in sys.argv[2:]: person(w, sys.argv[1])
