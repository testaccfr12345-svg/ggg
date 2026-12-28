"""men.py: the guns men carry: every old gun as ONE light mesh (Body) and its magazine or pump, together under 3000 triangles, with the pictures of the player's gun.
0 of every mesh = middle of the pistol grip, -Z along the barrel. A MeshPart always has its middle in the middle of its box, so two grains of dust in opposite corners make the box even around the grip.
Sources: the new looks (assets Look_*), their places in arena/guns/sim/rigs/rigs.json. -> guns/world/MenGuns.fbx and men.json. Run with KIT_PYTHON (README)
men.py show: the two rifles to lie on a table or hang on a wall, two meshes each (one for each picture set), under 9000 triangles -> guns/world/GunShow.fbx"""
import json
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from bl import *

CH1 = os.path.dirname(GUNS)
sys.path.insert(0, os.path.join(CH1, "tools"))
import assets  # noqa: E402  where the sources of the looks lie
import meshes  # noqa: E402
from mathutils.bvhtree import BVHTree  # noqa: E402

REPO = os.path.abspath(os.path.join(CH1, "..", ".."))
RIGS = json.load(open(os.path.join(REPO, "arena/guns/sim/rigs/rigs.json")))
LOOKS = os.path.join(REPO, "arena/guns/blender/looks")
# name, look pictures, install file, tree, extra part, triangles (body, extra), how much bigger his gun is built than the one in front of the eye, grip in the space of the model (only for guns without a grip part)
GUN = [
    ("AKM", "Look_AKM", "AKM", "AKM_Viewmodel", "Mag", 2350, 420, 1 / 0.55, None),
    ("R870", "Look_R870", "R870", "R870_Viewmodel", "Pump", 2100, 620, 1 / 0.55, None),
    ("UZI", "Look_Uzi", "Uzi", "Uzi_Viewmodel", "Mag", 2300, 380, 1.53, None),
    ("USP", "Look_USP_Compact", "USP_Compact", "Guns/USP_Compact", "Magazine", 2150, 420, 1, (0, -0.10, 0.29)),
    ("DEAGLE", "Look_DesertEagle", "DesertEagle", "Guns/DesertEagle357", "Magazine", 2200, 420, 1, (-0.0075, -0.0775, 0.345)),
    ("DEAGLE_GOLD", "Look_DeagleGold", "DesertEagle_Gold", "Guns/DesertEagle357_Gold", "Magazine", 2200, 420, 1, (-0.0075, -0.0775, 0.345)),
]


def cf(v):
    m = np.eye(4)
    m[:3, 3] = v[:3]
    m[:3, :3] = np.array(v[3:12]).reshape(3, 3)
    return m


def places(tree, grip):  # {part: its CFrame in the space of the grip}
    top, _, name = tree.partition("/")
    rows = RIGS[top]
    lo, hi = 0, len(rows)
    if name:
        lo = next(i for i, e in enumerate(rows) if e["c"] == "Model" and e["n"] == name)
        hi = next((i for i in range(lo + 1, len(rows)) if rows[i]["c"] == "Model"), len(rows))
    mine = {e["n"]: cf(e["cf"]) for e in rows[lo:hi] if "s" in e}
    zero = np.linalg.inv(mine["Gun"] if grip is None else cf(list(grip) + [1, 0, 0, 0, 1, 0, 0, 0, 1]))
    return {n: zero @ m for n, m in mine.items()}


def soup(name, tri, nrm, uv):  # triangles (Roblox axes) -> Blender object, corners joined
    p = tri.reshape(-1, 3)
    key = np.round(p, 5)
    _, first, back = np.unique(key, axis=0, return_index=True, return_inverse=True)
    v, f = p[first], back.reshape(-1, 3)
    good = (f[:, 0] != f[:, 1]) & (f[:, 1] != f[:, 2]) & (f[:, 0] != f[:, 2])
    f, uv, nrm = f[good], uv[good], nrm[good]
    me = bpy.data.meshes.new(name)
    me.from_pydata(np.stack([-v[:, 0], v[:, 2], v[:, 1]], 1).tolist(), [], f.tolist())
    lay = me.uv_layers.new(name="UV")
    lay.data.foreach_set("uv", uv.reshape(-1, 2).astype(np.float32).ravel())
    o = bpy.data.objects.new(name, me)
    bpy.context.scene.collection.objects.link(o)
    return o


def outside(o, others=()):  # takes away every face nobody can see from outside
    act(o)
    v = [x.co.copy() for x in o.data.vertices]
    polys = [tuple(p.vertices) for p in o.data.polygons]
    tree = BVHTree.FromPolygons(v, polys)
    rng = np.random.default_rng(1)
    d = rng.normal(size=(48, 3))
    d /= np.linalg.norm(d, axis=1, keepdims=True)
    d = [Vector(x) for x in d]
    gone = []
    for p in o.data.polygons:
        n, seen = p.normal, False
        pts = [p.center] + [p.center.lerp(v[i], 0.8) for i in p.vertices]
        for q in pts:
            for k in d:
                k = k if k.dot(n) > 0 else -k
                if tree.ray_cast(q + n * 2e-4, k, 9)[0] is None:
                    seen = True
                    break
            if seen:
                break
        if not seen:
            gone.append(p.index)
    b = bmesh.new()
    b.from_mesh(o.data)
    b.faces.ensure_lookup_table()
    bmesh.ops.delete(b, geom=[b.faces[i] for i in gone], context="FACES")
    b.to_mesh(o.data)
    b.free()
    return len(gone)


def light(o, goal):
    bpy.context.view_layer.objects.active = o
    mod(o, "TRIANGULATE")
    n = tris(o)
    if n > goal:
        mod(o, "DECIMATE", decimate_type="COLLAPSE", ratio=goal / n * 0.995, use_collapse_triangulate=True)
    mod(o, "TRIANGULATE")
    act(o)
    bpy.ops.object.shade_smooth_by_angle(angle=math.radians(38))
    mod(o, "WEIGHTED_NORMAL", keep_sharp=True, weight=60, mode="FACE_AREA_WITH_ANGLE")
    return n, tris(o)


def even(o):  # the box of the mesh lies evenly around 0
    v = np.array([x.co for x in o.data.vertices])
    r = np.abs(v).max(0) + 1e-4
    b = bmesh.new()
    b.from_mesh(o.data)
    for s in (-1, 1):
        c = Vector(r * s)
        b.faces.new([b.verts.new(c), b.verts.new(c - Vector((8e-4 * s, 0, 0))), b.verts.new(c - Vector((0, 8e-4 * s, 0)))])
    b.to_mesh(o.data)
    b.free()
    return [round(float(x) * 2, 4) for x in (r[0], r[2], r[1])]


def write(name):
    os.makedirs(os.path.join(GUNS, "world"), exist_ok=True)
    for o in bpy.data.objects:
        o.select_set(True)
    bpy.ops.export_scene.fbx(filepath=os.path.join(GUNS, "world", name + ".fbx"), use_selection=True, object_types={"MESH"}, mesh_smooth_type="FACE", add_leaf_bones=False, bake_anim=False, use_tspace=False)


def flip(uv):  # the reader counts pictures from the top
    return np.stack([uv[..., 0], 1 - uv[..., 1]], -1)


def men():
    table = json.load(open(os.path.join(CH1, "assets/ids.json")))
    INFO = {}
    for name, look, inst, tree, extra, goal, goal2, big, grip in GUN:
        d = json.load(open(os.path.join(LOOKS, inst, "install.json")))
        P = places(tree, grip)
        src = {p["name"]: p for p in meshes.read_fbx(assets.source(table[look]["file"], table[look]["id"]))}
        sets = {"Body": [], extra: []}
        for s in d["parts"]:
            if s["part"] in ("P14", "P16"):  # doubled in the AKM
                continue
            q = src[s.get("same_mesh_as") or s["mesh"]]
            pos = q["pos"].astype(float)
            lo, hi = pos.reshape(-1, 3).min(0), pos.reshape(-1, 3).max(0)
            pos = (pos - (lo + hi) / 2) * (np.array(s["size"]) / np.maximum(hi - lo, 1e-9))
            m = P[s["part"]] @ cf(s["offset"])
            pos = (pos @ m[:3, :3].T + m[:3, 3]) * big
            sets[extra if s["part"] == extra else "Body"].append((pos, q["nrm"] @ m[:3, :3].T, flip(q["uv"])))
        INFO[name] = {"look": look, "extra": {"Pump": "Pump"}.get(extra, "Mag"), "extraAt": None}
        for part, l in sets.items():
            tri, nrm, uv = (np.concatenate([x[i] for x in l]) for i in range(3))
            label = "Body" if part == "Body" else INFO[name]["extra"]
            o = soup("%s_%s" % (name, label), tri, nrm, uv)
            hidden = outside(o)
            a, b = light(o, goal if part == "Body" else goal2)
            c = np.array([x.co for x in o.data.vertices])
            c = (c.min(0) + c.max(0)) / 2
            size = even(o)
            INFO[name][label] = {"size": size, "triangles": tris(o)}
            if part != "Body":
                INFO[name]["extraAt"] = [round(float(x), 4) for x in (-c[0], c[2], c[1])]
            o.data.materials.append(material(look))
            print("%-12s %-5s %6d triangles, %5d inside, now %4d, box %s" % (name, label, len(tri), hidden, tris(o), size), flush=True)
    write("MenGuns")
    json.dump(INFO, open(os.path.join(GUNS, "world/men.json"), "w"), indent=1)
    print({n: sum(i[k]["triangles"] for k in ("Body", i["extra"])) for n, i in INFO.items()})


def show():
    for gun, model, goal in (("awm", "GunAWM", (3400, 5000)), ("m4a1", "GunM4A1", (4600, 4200))):
        d = json.load(open(os.path.join(GUNS, gun, "gun.json")))
        sets = {}
        for q in meshes.read_fbx(os.path.join(GUNS, gun, model + ".fbx")):
            if q["name"] in (d.get("dot"), *d.get("glass", [])):
                continue
            sets.setdefault(d["skins"].get(q["name"]) or d["skins"]["*"], []).append((q["pos"].astype(float) - np.array(d["grip"]), q["nrm"], flip(q["uv"])))
        for (name, l), n in zip(sorted(sets.items()), goal):
            o = soup(name, *(np.concatenate([x[i] for x in l]) for i in range(3)))
            before, hidden = len(o.data.polygons), outside(o)
            light(o, n)
            size = even(o)
            o.data.materials.append(material(name))
            print("%-6s %6d triangles, %5d inside, now %4d, box %s" % (name, before, hidden, tris(o), size), flush=True)
    write("GunShow")


bpy.ops.wm.read_factory_settings(use_empty=True)
(show if "show" in sys.argv[1:] else men)()
