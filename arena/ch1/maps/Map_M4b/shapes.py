"""Small tools for make_meshes.py: heaps of triangles sorted by the picture they carry ("groups"), finished models of all sets as bricks, boxes, wires, words. Roblox studs, Roblox axes, UV as Roblox has them (v down)."""
import json, math, sys
from pathlib import Path
import numpy as np

CH1 = Path(__file__).resolve().parents[2]
sys.path.insert(0, str(CH1 / "tools"))
import assets, core, meshes  # noqa: E402

TABLE = core.Table().d
CATALOG = json.loads((CH1 / "build/data/catalog.json").read_text())
MODELS = {}
for f in (CH1 / "models").glob("*/models.json"):
    m = json.loads(f.read_text())["models"]
    for e in (m if isinstance(m, list) else [dict(v, name=k) for k, v in m.items()]):
        if not e.get("planned"):
            MODELS.setdefault(e["name"], (f.parent, e))
REGIONS = json.loads((core.WORK / "m1/build/maps/alley2/things/parts/regions.json").read_text())

# picture set -> group. What is not here becomes a group with the name of its set
GROUP = {"SQ_TownTrim": "Trim", "SQ_BackWall": "Back", "SQ_Market": "Market", "SQ_Street": "Street", "SQ_Leaf": "Leaf", "SQ_Plaza": "Plaza", "SQ_RoofA": "RoofA", "SQ_RoofB": "RoofB",
         "M1T_Posts": "Posts", "M1T_CarCover": "Cover", "M1T_Bins": "Bins", "M1T_PropsA": "PropsA", "M1T_PropsB": "PropsB", "M1T_PropsC": "PropsC", "M1T_Boards": "Boards"}
for s in ("BrickSoot", "BrickGrey", "Trim", "WindowIron", "Sash", "Doors", "Garage", "GlassDark", "Crown", "Soot", "Plaster", "PlasterTrim"):
    GROUP["M1H_" + s] = "H" + s


def move(x=0, y=0, z=0):
    m = np.eye(4)
    m[:3, 3] = x, y, z
    return m


def turn(yaw=0, pitch=0, roll=0):
    """degrees, like CFrame.Angles(0, yaw, 0) * Angles(pitch, 0, 0) * Angles(0, 0, roll)"""
    a, b, c = np.radians((yaw, pitch, roll))
    Y = np.array([[math.cos(a), 0, math.sin(a)], [0, 1, 0], [-math.sin(a), 0, math.cos(a)]])
    X = np.array([[1, 0, 0], [0, math.cos(b), -math.sin(b)], [0, math.sin(b), math.cos(b)]])
    Z = np.array([[math.cos(c), -math.sin(c), 0], [math.sin(c), math.cos(c), 0], [0, 0, 1]])
    m = np.eye(4)
    m[:3, :3] = Y @ X @ Z
    return m


def size(x=1, y=1, z=1):
    return np.diag([x, y, z, 1.0])


def frame(a, b, y):
    """stands on a, x runs to b, y up, z = the side that faces the road"""
    d = np.array([b[0] - a[0], 0, b[1] - a[1]], float)
    d /= np.linalg.norm(d)
    m = np.eye(4)
    m[:3, 0], m[:3, 1], m[:3, 2], m[:3, 3] = d, (0, 1, 0), (-d[2], 0, d[0]), (a[0], y, a[1])
    return m


def curve(length, turn_, step=2.5):
    """points and headings along the middle line, like StreetLoop.pose"""
    n = max(1, round(length / step)) if turn_ else 1
    fine, x, z, out = 40, 0.0, 0.0, [(0.0, 0.0, 0.0, 0.0)]
    for i in range(n * fine):
        t = (i + 0.5) / (n * fine)
        h = math.radians(turn_) * (3 * t * t - 2 * t ** 3)
        x -= math.sin(h) * length / (n * fine)
        z -= math.cos(h) * length / (n * fine)
        if (i + 1) % fine == 0:
            t = (i + 1) / (n * fine)
            out.append((x, z, math.radians(turn_) * (3 * t * t - 2 * t ** 3), t * length))
    return out


def pose(length, turn_, u):
    if not turn_:
        return move(0, 0, -u)
    line = pose.lines.setdefault((length, turn_), curve(length, turn_, 1.0))
    t = min(max(u / length, 0), 1) * (len(line) - 1)
    i = min(len(line) - 2, int(t))
    k = t - i
    a, b = line[i], line[i + 1]
    return move(a[0] + (b[0] - a[0]) * k, 0, a[1] + (b[1] - a[1]) * k) @ turn(math.degrees(a[2] + (b[2] - a[2]) * k))


pose.lines = {}
_cache = {}


def brick(name):
    """[(group, pos, nrm, uv)] of a finished model"""
    if name in _cache:
        return _cache[name]
    if name in MODELS:
        folder, e = MODELS[name]
        f = folder / e.get("file", name + ".fbx")
        how = e["meshes"]
        if isinstance(how, list):
            how = {x["name"]: x for x in how}
    else:
        f = assets.source(TABLE[name]["file"])
        how = CATALOG[name]["meshes"]
    out = []
    for p in meshes.read_fbx(f):
        h = how.get(p["name"], {})
        s = h.get("set")
        g = "Wall" if s == "SQ_Plaster" else GROUP.get(s, s) if s else ("Glow" if h.get("mat", h.get("material")) == "Neon" else "Dark")
        if p["name"].startswith(("Lit_", "LitDim_")):
            g = "HLit"
        out.append((g, p["pos"], p["nrm"], p["uv"]))
    _cache[name] = out
    return out


class Heap:
    def __init__(s):
        s.g = {}

    def tri(s, group, pos, nrm, uv, m=None):
        pos, nrm, uv = np.asarray(pos, float), np.asarray(nrm, float), np.asarray(uv, float)
        if m is not None:
            r = m[:3, :3]
            pos = pos @ r.T + m[:3, 3]
            nrm = nrm @ np.linalg.inv(r)
            nrm = nrm / np.maximum(np.linalg.norm(nrm, axis=2, keepdims=True), 1e-9)
            if np.linalg.det(r) < 0:
                pos, nrm, uv = pos[:, ::-1], nrm[:, ::-1], uv[:, ::-1]
        s.g.setdefault(group, []).append((pos, nrm, uv))

    def put(s, name, m, swap=None, skip=()):
        for g, p, n, u in brick(name):
            g = (swap or {}).get(g, g)
            if g and g not in skip:
                s.tri(g, p, n, u, m)

    def quad(s, group, p, uv, m=None):
        """four corners, counter clockwise seen from outside"""
        p = np.asarray(p, float)
        n = np.cross(p[1] - p[0], p[2] - p[0])
        n /= max(np.linalg.norm(n), 1e-9)
        t = [[0, 1, 2], [0, 2, 3]]
        s.tri(group, p[t], np.broadcast_to(n, (2, 3, 3)), np.asarray(uv, float)[t], m)

    def box(s, group, m, x0, x1, y0, y1, z0, z1, tile=6, skip="", spin=False):
        """box with an even picture. skip = sides nobody sees: x X y Y z Z (small = low side). spin = the grain runs the other way"""
        c = lambda i, j, k: ((x0, x1)[i], (y0, y1)[j], (z0, z1)[k])
        o = (abs(x0) * 0.37 + abs(z0) * 0.71) % 1
        for name, q, a, b in (("z", ((1, 0, 0), (0, 0, 0), (0, 1, 0), (1, 1, 0)), 0, 1), ("Z", ((0, 0, 1), (1, 0, 1), (1, 1, 1), (0, 1, 1)), 0, 1), ("x", ((0, 0, 0), (0, 0, 1), (0, 1, 1), (0, 1, 0)), 2, 1),
                              ("X", ((1, 0, 1), (1, 0, 0), (1, 1, 0), (1, 1, 1)), 2, 1), ("y", ((0, 0, 0), (1, 0, 0), (1, 0, 1), (0, 0, 1)), 0, 2), ("Y", ((0, 1, 1), (1, 1, 1), (1, 1, 0), (0, 1, 0)), 0, 2)):
            if name in skip:
                continue
            p = [c(*i) for i in q]
            uv = [(v[a] / tile + o, -v[b] / tile + o) for v in p]
            s.quad(group, p, [(v, u) for u, v in uv] if spin else uv, m)

    def beam(s, group, a, b, w, h=None, tile=6, m=None, ends=True):
        a, b = np.array(a, float), np.array(b, float)
        d = b - a
        long = np.linalg.norm(d)
        d /= long
        up = np.array([0, 1, 0]) if abs(d[1]) < 0.95 else np.array([0, 0, 1])
        r = np.cross(d, up)
        r /= np.linalg.norm(r)
        f = np.eye(4)
        f[:3, 0], f[:3, 1], f[:3, 2], f[:3, 3] = r, np.cross(r, d), -d, a
        s.box(group, f if m is None else m @ f, -w / 2, w / 2, -(h or w) / 2, (h or w) / 2, -long, 0, tile, "" if ends else "zZ")

    def tube(s, group, pts, r, sides=5, m=None, tile=2):
        pts = [np.array(p, float) for p in pts]
        rings, long = [], 0
        for i, p in enumerate(pts):
            d = pts[min(i + 1, len(pts) - 1)] - pts[max(i - 1, 0)]
            d /= np.linalg.norm(d)
            up = np.array([0, 1, 0]) if abs(d[1]) < 0.9 else np.array([1, 0, 0])
            a = np.cross(d, up)
            a /= np.linalg.norm(a)
            b = np.cross(a, d)
            long += np.linalg.norm(p - pts[i - 1]) if i else 0
            rings.append([(p + r * (a * math.cos(w) + b * math.sin(w)), a * math.cos(w) + b * math.sin(w), long / tile) for w in np.arange(sides) * 2 * math.pi / sides])
        P, N, U = [], [], []
        for A, B in zip(rings, rings[1:]):
            for i in range(sides):
                j = (i + 1) % sides
                q = [(A[i], i), (B[i], i), (B[j], i + 1), (A[j], i + 1)]
                for t in ((0, 1, 2), (0, 2, 3)):
                    P.append([q[k][0][0] for k in t]); N.append([q[k][0][1] for k in t]); U.append([(q[k][1] / sides, q[k][0][2]) for k in t])
        P, N, U = np.array(P), np.array(N), np.array(U)
        if np.einsum("ij,ij->i", np.cross(P[:, 1] - P[:, 0], P[:, 2] - P[:, 0]), N[:, 0]).sum() < 0:
            P, N, U = P[:, ::-1], N[:, ::-1], U[:, ::-1]
        s.tri(group, P, N, U, m)

    def sag(s, a, b, drop, r=0.07, n=8, sides=3, group="Wire", m=None):
        """a cable that hangs"""
        a, b = np.array(a, float), np.array(b, float)
        s.tube(group, [a + (b - a) * t - np.array([0, 4 * drop * t * (1 - t), 0]) for t in np.linspace(0, 1, n + 1)], r, sides, m)

    def region(s, name, m, w, h, lift=0.03, flat=False, tilt=0):
        """a picture out of the sheets of mission 1 (posters, boards, dirt). m = where: middle of it, z = where it looks. flat = lies on the ground, m's -z is its upper edge"""
        sheet, x0, y0, x1, y1 = REGIONS[name]
        c, d = math.cos(math.radians(tilt)), math.sin(math.radians(tilt))
        p = [(x * c - y * d, x * d + y * c) for x, y in ((-w / 2, -h / 2), (w / 2, -h / 2), (w / 2, h / 2), (-w / 2, h / 2))]
        p = [(x, lift, -y) if flat else (x, y, lift) for x, y in p]
        u0, u1, v0, v1 = (x0 + 1) / 1024, (x1 - 1) / 1024, (y0 + 1) / 1024, (y1 - 1) / 1024
        s.quad(sheet, p, [(u0, v1), (u1, v1), (u1, v0), (u0, v0)], m)

    def count(s):
        return {k: sum(len(x[0]) for x in v) for k, v in s.g.items()}

    def write(s, name, most=9500):
        """one FBX, one mesh per group (very long ones are cut in two)"""
        import bpy
        bpy.ops.wm.read_factory_settings(use_empty=True)
        obs, told = [], {}
        for g, rows in sorted(s.g.items()):
            pos, nrm, uv = (np.concatenate([r[i] for r in rows]) for i in range(3))
            area = np.linalg.norm(np.cross(pos[:, 1] - pos[:, 0], pos[:, 2] - pos[:, 0]), axis=1)
            pos, nrm, uv = pos[area > 1e-7], nrm[area > 1e-7], uv[area > 1e-7]
            uv = uv - np.floor(uv.mean(1, keepdims=True))  # small numbers: phones count badly far from 0
            k = math.ceil(len(pos) / most)
            order = np.argsort(pos.mean(1)[:, 2], kind="stable")
            for i, part in enumerate(np.array_split(order, k)):
                o = _object(g + (str(i + 1) if k > 1 else ""), pos[part], nrm[part], uv[part])
                obs.append(o)
                told[o.name] = len(part)
        for o in obs:
            o.select_set(True)
        bpy.context.view_layer.objects.active = obs[0]
        bpy.ops.object.origin_set(type="ORIGIN_GEOMETRY", center="BOUNDS")
        f = CH1 / "assets/files" / f"{name}.fbx"
        bpy.ops.export_scene.fbx(filepath=str(f), use_selection=True, apply_unit_scale=True, global_scale=1.0, object_types={"MESH"}, mesh_smooth_type="OFF", use_tspace=False, add_leaf_bones=False, bake_anim=False, path_mode="STRIP")
        print(f"{name}: {sum(told.values())} triangles, {len(told)} meshes", told, flush=True)
        return f


def _object(name, pos, nrm, uv):
    import bpy
    n = len(pos)
    row = np.round(np.concatenate([pos.reshape(-1, 3), nrm.reshape(-1, 3)], 1), 4)
    _, first, at = np.unique(row, axis=0, return_index=True, return_inverse=True)
    v, at = pos.reshape(-1, 3)[first], at.reshape(-1)
    keep = np.array([len(set(t)) == 3 for t in at.reshape(-1, 3).tolist()])
    at, uv, nrm = at.reshape(-1, 3)[keep], uv[keep], nrm[keep]
    me = bpy.data.meshes.new(name)
    me.from_pydata([(-x, z, y) for x, y, z in v.tolist()], [], at.tolist())  # Blender's axes, arena/ch1/README.md trap 10
    layer = me.uv_layers.new(name="UVMap")
    flat = uv.reshape(-1, 2)
    layer.data.foreach_set("uv", np.stack([flat[:, 0], 1 - flat[:, 1]], 1).reshape(-1).astype("f4"))
    q = nrm.reshape(-1, 3)
    me.normals_split_custom_set(np.stack([-q[:, 0], q[:, 2], q[:, 1]], 1).tolist())
    o = bpy.data.objects.new(name, me)
    bpy.context.scene.collection.objects.link(o)
    return o


def letters(heap, group, text, m, high, deep=0.3, font=None, gap=1.0, skip=()):
    """words as solid letters. m = lower left corner, x to the right, z = where they look. skip = numbers of letters that have fallen off"""
    import bpy
    x = 0
    for i, ch in enumerate(text):
        if ch == " ":
            x += high * 0.45
            continue
        c = bpy.data.curves.new("t", "FONT")
        c.body, c.size, c.extrude, c.resolution_u = ch, high * 1.38, deep / 2, 2
        o = bpy.data.objects.new("t", c)
        bpy.context.scene.collection.objects.link(o)
        bpy.context.view_layer.update()
        me = o.evaluated_get(bpy.context.evaluated_depsgraph_get()).to_mesh()
        me.calc_loop_triangles()
        v = np.array([p.co for p in me.vertices])
        wide = v[:, 0].max() - v[:, 0].min()
        if i not in skip:
            p = v[[list(t.vertices) for t in me.loop_triangles]] - (v[:, 0].min(), 0, 0)
            n = np.cross(p[:, 1] - p[:, 0], p[:, 2] - p[:, 0])
            n /= np.maximum(np.linalg.norm(n, axis=1, keepdims=True), 1e-9)
            heap.tri(group, p + (x, 0, 0), np.repeat(n[:, None], 3, 1), p[:, :, :2] / 6, m)
        x += wide + high * 0.17 * gap
        bpy.data.objects.remove(o)
    return x
