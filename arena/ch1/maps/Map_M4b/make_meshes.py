# The shapes of the street loop that parts can not do (bent road, truss of the bridge, heap of salt). Run:
#   python3 arena/ch1/tools/seat.py --mb 900 -- /tmp/claude-0/s/397983799441/scratchpad/bl/venv/bin/python arena/ch1/maps/Map_M4b/make_meshes.py
# writes ../../assets/files/M4b_*.fbx (register: python3 arena/ch1/tools/assets.py add arena/ch1/assets/files/M4b_*.fbx) and prints triangles.
# Here everything is in Roblox studs: x right, y up, a piece begins at 0 and runs along -z. A bend turns like StreetLoop.at: heading(t) = turn * (3t^2 - 2t^3).
import json, math, sys
from pathlib import Path
import bpy
import numpy as np
from mathutils import Vector

HERE = Path(__file__).parent
OUT = HERE.parents[1] / "assets/files"
L = json.loads((HERE / "layout.json").read_text())
S = L["section"]  # half widths: road, kerb, walk, land


def curve(length, turn, step=2.5):
    """points and headings along the middle line"""
    n = max(1, round(length / step)) if turn else 1
    fine = 40
    x = z = 0.0
    out = [(0.0, 0.0, 0.0, 0.0)]
    for i in range(n * fine):
        t = (i + 0.5) / (n * fine)
        h = math.radians(turn) * (3 * t * t - 2 * t ** 3)
        d = length / (n * fine)
        x -= math.sin(h) * d
        z -= math.cos(h) * d
        if (i + 1) % fine == 0:
            t = (i + 1) / (n * fine)
            out.append((x, z, math.radians(turn) * (3 * t * t - 2 * t ** 3), t * length))
    return out


class Mesh:
    def __init__(s):
        s.v, s.f, s.uv = [], [], []

    def quad(s, p, uv):  # counter clockwise seen from outside
        i = len(s.v)
        s.v += p
        s.f.append((i, i + 1, i + 2, i + 3))
        s.uv += uv

    def ribbon(s, line, a, b, tile):  # between two rails (offset x, height y), a left of b when seen from its outside
        w = math.hypot(b[0] - a[0], b[1] - a[1])
        def at(p, o):
            x, z, h, _ = p
            return (x + math.cos(h) * o[0], o[1], z - math.sin(h) * o[0])
        for p, q in zip(line, line[1:]):
            u0, u1 = a[0] / tile, a[0] / tile + w / tile
            s.quad([at(p, a), at(p, b), at(q, b), at(q, a)], [(u0, p[3] / tile), (u1, p[3] / tile), (u1, q[3] / tile), (u0, q[3] / tile)])

    def beam(s, a, b, w, h=None, tile=6):  # square bar from a to b
        a, b = np.array(a, float), np.array(b, float)
        h = h or w
        d = (b - a) / np.linalg.norm(b - a)
        up = np.array([0, 1, 0]) if abs(d[1]) < 0.95 else np.array([0, 0, 1])
        r = np.cross(d, up); r /= np.linalg.norm(r); u = np.cross(r, d)
        long = np.linalg.norm(b - a) / tile
        c = [(-1, -1), (1, -1), (1, 1), (-1, 1)]
        ring = [[tuple(p + r * i * w / 2 + u * j * h / 2) for i, j in c] for p in (a, b)]
        for k in range(4):
            m = (k + 1) % 4
            s.quad([ring[0][m], ring[0][k], ring[1][k], ring[1][m]], [(w / tile, 0), (0, 0), (0, long), (w / tile, long)])
        s.quad([ring[0][0], ring[0][1], ring[0][2], ring[0][3]], [(0, 0), (.1, 0), (.1, .1), (0, .1)])
        s.quad([ring[1][3], ring[1][2], ring[1][1], ring[1][0]], [(0, 0), (.1, 0), (.1, .1), (0, .1)])

    def object(s, name):
        me = bpy.data.meshes.new(name)
        me.from_pydata([(-x, z, y) for x, y, z in s.v], [], s.f)  # Blender's axes, see arena/ch1/README.md trap 10
        layer = me.uv_layers.new(name="UVMap")
        for i, uv in enumerate(s.uv):
            layer.data[i].uv = uv
        me.validate()
        o = bpy.data.objects.new(name, me)
        bpy.context.scene.collection.objects.link(o)
        return o


def write(name, parts):
    bpy.ops.wm.read_factory_settings(use_empty=True)
    obs = [m.object(n) for n, m in parts.items()]
    for o in obs:
        o.select_set(True)
    bpy.context.view_layer.objects.active = obs[0]
    bpy.ops.object.origin_set(type="ORIGIN_GEOMETRY", center="BOUNDS")
    bpy.ops.export_scene.fbx(filepath=str(OUT / f"{name}.fbx"), use_selection=True, apply_unit_scale=True, global_scale=1.0, object_types={"MESH"}, mesh_smooth_type="FACE", use_tspace=False, add_leaf_bones=False, bake_anim=False, path_mode="STRIP")
    print(name, {n: len(m.f) * 2 for n, m in parts.items()})


def street(length, turn):
    line = curve(length, turn)
    r, k, w, far, y = S["road"], S["kerb"], S["walk"], S["land"], S["walkHeight"]
    road, walk, land, paint = Mesh(), Mesh(), Mesh(), Mesh()
    # the road falls a little to its gutters: the light of the lamps runs along it
    road.ribbon(line, (-r, -0.12), (0, 0), 14)
    road.ribbon(line, (0, 0), (r, -0.12), 14)
    for side in (-1, 1):
        rails = [(r, -0.12), (r, y - 0.06), (r + 0.06, y), (k, y), (w, y + 0.05), (w, -1.5)]
        for a, b in zip(rails, rails[1:]):
            a, b = (side * a[0], a[1]), (side * b[0], b[1])
            walk.ribbon(line, *((a, b) if side > 0 else (b, a)), 6)
        a, b = (side * (w - 0.5), -0.3), (side * far, -0.3)
        land.ribbon(line, *((a, b) if side > 0 else (b, a)), 14)
        paint.ribbon(line, *(((side * (r - 1.6), -0.065), (side * (r - 1.2), -0.065)) if side > 0 else ((side * (r - 1.2), -0.065), (side * (r - 1.6), -0.065))), 6)
    # worn dashes in the middle: 6 long, 6 free. In a bend they follow the line
    fine = curve(length, turn, 1.5)
    if not turn:
        n = round(length / 1.5)
        fine = [(0, -i * 1.5, 0, i * 1.5) for i in range(n + 1)]
    for i in range(0, len(fine) - 4, 8):
        paint.ribbon(fine[i + 2:i + 7], (-0.22, 0.04), (0.22, 0.04), 6)
    return {"Road": road, "Walk": walk, "Land": land, "Paint": paint}


def bridge(length):
    """a road bridge of riveted steel: the truss stands beside the road, its cross beams pass over your head every 18 studs"""
    r = S["road"]
    deck, steel, rail = Mesh(), Mesh(), Mesh()
    line = curve(length, 0)
    deck.ribbon(line, (-r, -0.12), (0, 0), 14)
    deck.ribbon(line, (0, 0), (r, -0.12), 14)
    paint = Mesh()
    fine = [(0, -i * 1.5, 0, i * 1.5) for i in range(round(length / 1.5) + 1)]
    for i in range(0, len(fine) - 4, 8):
        paint.ribbon(fine[i + 2:i + 7], (-0.22, 0.04), (0.22, 0.04), 6)
    side_x, top = 18.5, 21.0
    n = round(length / 18)
    for s in (-1, 1):
        x = s * side_x
        rails = [(r, -0.12), (r, 0.6), (r + 4.2, 0.6), (r + 4.2, -2.4), (r, -2.4)]
        for a, b in zip(rails, rails[1:]):
            a, b = (s * a[0], a[1]), (s * b[0], b[1])
            deck.ribbon(line, *((a, b) if s > 0 else (b, a)), 10)
        steel.beam((x, top, 0), (x, top, -length), 1.3, 1.5)
        steel.beam((x, 0.9, 0), (x, 0.9, -length), 1.1, 1.3)
        for i in range(n):
            z = -18 * i - 9
            steel.beam((x, 1, z), (x, top, z), 0.9)
            a, b = (1, top) if i % 2 else (top, 1)
            steel.beam((x, a, z + 9), (x, (a + b) / 2, z), 0.6)
            steel.beam((x, (a + b) / 2, z), (x, b, z - 9), 0.6)
        for y in (2.6, 3.9):
            rail.beam((s * (r + 0.5), y, 0), (s * (r + 0.5), y, -length), 0.22)
        for i in range(round(length / 9)):
            rail.beam((s * (r + 0.5), 0.5, -9 * i - 4.5), (s * (r + 0.5), 3.9, -9 * i - 4.5), 0.26)
    for i in range(n):
        z = -18 * i - 9
        steel.beam((-side_x, top, z), (side_x, top, z), 0.9, 1.6)
        for s in (-1, 1):  # knee braces
            steel.beam((s * side_x, top - 5, z), (s * (side_x - 5), top - 0.4, z), 0.5)
        a = side_x if i % 2 else -side_x
        steel.beam((a, top, z + 9), (-a, top, z - 9), 0.4)
    return {"Deck": deck, "Steel": steel, "Rail": rail, "Paint": paint}


def heap(w, d, h, seed):  # salt, poured from a belt: a cone whose foot has slid
    rng = np.random.default_rng(seed)
    m = Mesh()
    rows, n = 5, 14
    ring = []
    for j in range(rows + 1):
        t = j / rows
        wob = 1 + 0.10 * np.sin(np.arange(n) * 2.1 + seed) * t + rng.uniform(-0.05, 0.05, n) * t
        ring.append([(math.cos(2 * math.pi * i / n) * w / 2 * t ** 0.9 * wob[i], h * (1 - t) ** 1.08 + (0.0 if j < rows else -0.6), math.sin(2 * math.pi * i / n) * d / 2 * t ** 0.9 * wob[i]) for i in range(n)])
    for j in range(rows):
        for i in range(n):
            k = (i + 1) % n
            p = [ring[j][i], ring[j][k], ring[j + 1][k], ring[j + 1][i]]
            if j == 0:
                p[0] = p[1] = (0, h, 0)
                s = [(0, h, 0), ring[1][k], ring[1][i]]
                a = len(m.v)
                m.v += s
                m.f.append((a, a + 1, a + 2))
                m.uv += [(q[0] / 8, q[2] / 8) for q in s]
            else:
                m.quad(p, [(q[0] / 8, q[2] / 8) for q in p])
    return m


if __name__ == "__main__":
    P = L["pieces"]
    write("M4b_Straight", street(P["Market"]["length"], 0))
    write("M4b_Head", street(P["Head"]["length"], 0))
    write("M4b_Bend", street(P["BendA"]["length"], P["BendA"]["turn"]))
    write("M4b_BendR", street(P["BendB"]["length"], P["BendB"]["turn"]))
    write("M4b_Span", bridge(P["Span1"]["length"]))
    write("M4b_Heaps", {"HeapA": heap(46, 40, 17, 1), "HeapB": heap(34, 30, 12, 5)})
