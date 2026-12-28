"""Runs in Blender: the few things only this church has. python things.py   -> assets/files/Church_<thing>.fbx, every mesh = one material (names see build/55_map_church.lua, DRESS)
1 unit = 1 stud, written in the axes of the game (x right, y up, z to the viewer). No pictures on them: the surfaces of the map lie on them by themselves."""
import bpy, bmesh, json, math, random, sys, logging
from pathlib import Path
logging.disable(logging.CRITICAL)
HERE = Path(__file__).resolve().parent
OUT = HERE.parents[2] / "assets/files"
L = json.loads((HERE.parent / "layout.json").read_text())
T = math.tau
R = random.Random(7)


class Things:
    def __init__(s): s.b = {}
    def bm(s, mat): return s.b.setdefault(mat, bmesh.new())

    def box(s, mat, c, size, bev=.03, rot=None, seg=1):
        t = bmesh.new(); bmesh.ops.create_cube(t, size=1)
        for v in t.verts: v.co = (v.co.x * size[0], v.co.y * size[1], v.co.z * size[2])
        if bev: bmesh.ops.bevel(t, geom=t.edges[:], offset=min(bev, min(size) * .45), segments=seg, affect="EDGES", profile=.5)
        s._in(mat, t, c, rot)

    def _in(s, mat, t, c, rot=None):
        from mathutils import Euler, Matrix, Vector
        m = Matrix.Translation(Vector(c)) @ (Euler([math.radians(a) for a in rot]).to_matrix().to_4x4() if rot else Matrix())
        t.transform(m); me = bpy.data.meshes.new("t"); t.to_mesh(me); t.free(); s.bm(mat).from_mesh(me); bpy.data.meshes.remove(me)

    def lathe(s, mat, c, prof, n=10, rot=None, wob=0, caps=True):
        """prof = [(radius, y)] from below; wob = uneven like wax"""
        t = bmesh.new(); rings = []
        for i, (r, y) in enumerate(prof):
            rings.append([t.verts.new(((r + R.uniform(-wob, wob)) * math.cos(T * k / n), y, (r + R.uniform(-wob, wob)) * math.sin(T * k / n))) for k in range(n)])
        for a, b in zip(rings, rings[1:]):
            for k in range(n): t.faces.new((a[k], b[k], b[(k + 1) % n], a[(k + 1) % n]))
        if caps: t.faces.new(rings[0]); t.faces.new(rings[-1][::-1])
        s._in(mat, t, c, rot)

    def rod(s, mat, a, b, r, n=6):
        from mathutils import Vector
        a, b = Vector(a), Vector(b); d = b - a; q = Vector((0, 1, 0)).rotation_difference(d.normalized()); t = bmesh.new(); rr = []
        for y in (0, d.length): rr.append([t.verts.new((r * math.cos(T * k / n), y, r * math.sin(T * k / n))) for k in range(n)])
        for k in range(n): t.faces.new((rr[0][k], rr[1][k], rr[1][(k + 1) % n], rr[0][(k + 1) % n]))
        t.faces.new(rr[0]); t.faces.new(rr[1][::-1]); t.transform(q.to_matrix().to_4x4()); s._in(mat, t, a)

    def path(s, mat, pts, r, n=6):
        for a, b in zip(pts, pts[1:]): s.rod(mat, a, b, r, n)

    def write(s, name, smooth=40):
        obs = []; tris = 0
        for mat, b in s.b.items():
            bmesh.ops.recalc_face_normals(b, faces=b.faces[:]); bmesh.ops.transform(b, matrix=__import__("mathutils").Matrix(((-1, 0, 0, 0), (0, 0, 1, 0), (0, 1, 0, 0), (0, 0, 0, 1))), verts=b.verts[:])
            bmesh.ops.recalc_face_normals(b, faces=b.faces[:]); bmesh.ops.triangulate(b, faces=b.faces[:]); tris += len(b.faces)
            me = bpy.data.meshes.new(mat); uv = b.loops.layers.uv.new("UVMap")
            for f in b.faces:
                k = max(range(3), key=lambda i: abs(f.normal[i]))
                for l in f.loops: p = [l.vert.co[i] for i in range(3) if i != k]; l[uv].uv = (p[0] / 8, p[1] / 8)
            b.to_mesh(me); me.polygons.foreach_set("use_smooth", [True] * len(me.polygons)); me.set_sharp_from_angle(angle=math.radians(smooth)); me.materials.append(bpy.data.materials.new("M_" + mat))
            o = bpy.data.objects.new(mat, me); lo = [min(v.co[i] for v in me.vertices) for i in range(3)]; hi = [max(v.co[i] for v in me.vertices) for i in range(3)]; mid = [(a + c) / 2 for a, c in zip(lo, hi)]
            for v in me.vertices: v.co = [v.co[i] - mid[i] for i in range(3)]
            o.location = mid; bpy.context.scene.collection.objects.link(o); obs.append(o); b.free()
        bpy.ops.object.select_all(action="DESELECT")
        for o in obs: o.select_set(True)
        bpy.context.view_layer.objects.active = obs[0]
        bpy.ops.export_scene.fbx(filepath=str(OUT / f"Church_{name}.fbx"), use_selection=True, apply_unit_scale=True, global_scale=1.0, object_types={"MESH"}, mesh_smooth_type="FACE", use_tspace=False, add_leaf_bones=False, bake_anim=False, path_mode="STRIP")
        print(name, tris, "triangles", [o.name for o in obs])
        for o in obs: bpy.data.objects.remove(o)


def candles():
    """three rows, every one a step higher and further back. Zero = middle of the stand on the floor. Every candle of layout.json (wax) stands where its flame is"""
    s = Things(); st = L["stand"]; X, Z = st["at"]
    for z, y in st["tiers"]:
        s.box("Iron", (0, y - .05, z - Z), (7.5, .06, .84), .012); w = .06
        for e in (-.42, .42): s.box("Iron", (0, y + .03, z - Z + e), (7.5, .16, .05), .01)
        for e in (-3.73, 3.73): s.box("Iron", (e, y + .03, z - Z), (.05, .16, .84), .01)
        s.box("Sand", (0, y + .02, z - Z), (7.4, .08, .78), 0)
        for e in (-3.6, 0, 3.6): s.rod("Iron", (e, 0 if e else y - .06, z - Z), (e, y - .06, z - Z), .055)
    a, b = st["tiers"][0], st["tiers"][2]
    for e in (-3.6, 3.6):
        s.rod("Iron", (e, .55, a[0] - Z), (e, .55, b[0] - Z), .045); s.rod("Iron", (e, .6, a[0] - Z), (e, b[1] - .1, b[0] - Z), .035)
        k = [(e, b[1] + .05, b[0] - Z - .3), (e, b[1] + .75, b[0] - Z - .34), (e * .985, b[1] + .95, b[0] - Z - .24), (e * .97, b[1] + .86, b[0] - Z - .12)]; s.path("Iron", k, .035)
    s.rod("Iron", (-3.6, .55, b[0] - Z), (3.6, .55, b[0] - Z), .045)
    for x, y, z, h, on, where in L["wax"]:
        if where != "stand": continue
        d = R.uniform(.105, .15); x -= X; z -= Z; tall = h > .55
        if R.random() < .3 and not tall:  # in a tin that was a can of beans
            s.lathe("Tin", (x, y, z), [(.19, .0), (.19, .30), (.175, .30), (.175, .06)], 10)
        top = [(d * 1.05, 0), (d, h * .5), (d * .97, h - .05), (d * .9, h), (d * .55, h - .035)]
        s.lathe("Wax", (x, y + .02, z), top, 8, wob=.010, rot=(R.uniform(-3, 3), 0, R.uniform(-3, 3)))
        s.lathe("Wax", (x, y + .04, z), [(d * R.uniform(1.7, 2.6), 0), (d * 1.5, .035), (d * 1.05, .06)], 8, wob=.05)  # the foot has run
        for _ in range(R.choice((1, 2, 3))):  # tears of wax
            a = R.uniform(0, T); l = min(h * .8, R.uniform(.12, .5)); q = (x + d * math.cos(a), z + d * math.sin(a)); s.lathe("Wax", (q[0], y + h - .04 - l, q[1]), [(.012, 0), (.038, .05), (.024, l * .6), (.03, l)], 5)
        s.rod("Wick", (x, y + h - .03, z), (x + R.uniform(-.015, .015), y + h + .07, z), .011, 4)
    for _ in range(16):  # stumps that are over
        z, y = R.choice(st["tiers"]); x = R.uniform(-3.5, 3.5); s.lathe("Wax", (x, y + .05, z - Z + R.uniform(-.28, .28)), [(R.uniform(.13, .22), 0), (.12, .05), (.10, R.uniform(.07, .16)), (.03, .06)], 7, wob=.02)
    x = 3.05; z = st["tiers"][0][0] - Z + .5; s.box("Iron", (x, 2.0, z), (.85, .95, .5), .03); s.box("Dark", (x, 2.3, z + .255), (.4, .05, .02), 0); s.box("Iron", (x, 2.5, z), (.92, .06, .57), .02); s.lathe("Brass", (x + .3, 1.8, z + .26), [(.07, 0), (.07, .05)], 8, rot=(90, 0, 0))
    s.write("Candles")


def door():
    """the small side door, hinge at 0,0,0, goes to -x, 5 wide, 8.2 high. Planks, two iron straps, a ring, a drip board that was added later. Both sides"""
    s = Things(); W, H = 5, 8.2; x = 0
    ws = [.82, .70, .88, .74, .92, .90]; f = (W - .06) / sum(ws)
    for i, w in enumerate(ws):
        w *= f; s.box("Oak", (-(x + w / 2) - .03, H / 2 + .02, 0), (w - .035, H - .06 - R.uniform(0, .05), .2), .035); x += w
    for y in (1.15, 4.1, 7.1): s.box("OakDark", (-W / 2, y, -.17), (W - .35, .62, .14), .03)
    s.box("OakDark", (-W / 2, 2.62, -.17), (.55, 3.1, .13), .03, rot=(0, 0, 52)); s.box("OakDark", (-W / 2, 5.6, -.17), (.55, 3.1, .13), .03, rot=(0, 0, 52))
    s.box("OakDark", (-W / 2, .32, .17), (W - .1, .5, .16), .05)
    for y in (1.2, 6.9):
        s.box("Iron", (-1.85, y, .125), (3.6, .24, .05), .015); s.lathe("Iron", (-3.75, y, .1), [(.24, 0), (.2, .06)], 10, rot=(90, 0, 0)); s.rod("Iron", (-.02, y - .22, .1), (-.02, y + .22, .1), .1, 8)
        for k in range(5): s.lathe("Iron", (-.45 - k * .72, y, .14), [(.06, 0), (.045, .04), (.01, .055)], 6, rot=(90, 0, 0))
    for z, q in ((.1, 1), (-.24, -1)):
        s.box("Iron", (-4.45, 3.75, z + .02 * q), (.42, .95, .05), .02); pts = [(-4.45 + .2 * math.sin(T * k / 12), 3.62 - .2 * math.cos(T * k / 12), z + .10 * q) for k in range(13)]; s.path("Brass", pts, .032, 5); s.box("Dark", (-4.45, 3.45 - .02, z + .05 * q), (.07, .13, .02), 0)
    s.box("Iron", (-4.3, 5.2, -.26), (1.1, .14, .06), .02); s.box("Iron", (-4.62, 5.2, -.30), (.16, .3, .1), .02)
    s.write("SideDoor")
    s = Things()  # its frame: stone posts with chipped edges, a flat stone over them, zero = middle of the opening at the hinge line
    for q in (-1, 1):
        y = 0
        for i in range(6):
            h = [1.5, 1.32, 1.45, 1.38, 1.42, 1.48][i]; w = .92 if i % 2 else .70; s.box("Stone", (q * (2.5 + w / 2 - .02), y + h / 2, .95), (w, h - .025, .46), .05); s.box("Stone", (q * (2.5 + w / 2 - .02), y + h / 2, -.52), (w, h - .025, .4), .05); y += h
        s.box("OakDark", (q * 2.6, 4.12, .05), (.22, 8.3, .5), .03)
    s.box("Stone", (0, 8.95, .97), (6.9, .82, .52), .06); s.box("Stone", (0, 8.9, -.52), (6.4, .7, .4), .05); s.box("OakDark", (0, 8.3, .05), (5.3, .2, .5), .03)
    s.box("StoneStep", (0, .035, .1), (5, .07, 1.5), .03); s.write("SideFrame")


def altar():
    """side altar: a stone table on the wall (wall at x +1.4, he stands at -x), a shallow round niche in chalk blue, paper flowers in a tin jug"""
    s = Things()
    s.box("Stone", (.3, .2, 0), (2.5, .4, 6.6), .05); s.box("Lime", (.4, 1.7, 0), (2.1, 2.7, 6.0), .06); s.box("Stone", (.12, 3.2, 0), (2.8, .34, 7.0), .07, seg=2); s.box("Stone", (.28, 2.92, 0), (2.4, .22, 6.5), .06)
    for z in (-2, 0, 2): s.box("Blue", (-.67, 1.7, z), (.06, 1.9, 1.5), .02); s.box("Stone", (-.68, 2.72, z), (.1, .1, 1.7), .03); s.box("Stone", (-.68, .72, z), (.1, .1, 1.7), .03)
    n = 16; R0 = 2.3; c = 8.2  # niche: half round, its back curves away
    pts = [(math.cos(math.pi * k / n) * R0, c + math.sin(math.pi * k / n) * R0) for k in range(n + 1)]; edge = [(R0, 3.5)] + pts + [(-R0, 3.5)]
    t = bmesh.new(); m = len(edge); front = [t.verts.new((.92, y, z)) for z, y in edge]; mid = [t.verts.new((1.25, 3.5 + (y - 3.5) * .97, z * .88)) for z, y in edge]; back = [t.verts.new((1.36, 3.5 + (y - 3.5) * .86, z * .6)) for z, y in edge]
    for a, b in ((front, mid), (mid, back)):
        for i in range(m - 1): t.faces.new((a[i], a[i + 1], b[i + 1], b[i]))
    t.faces.new(back); me = bpy.data.meshes.new("n"); t.to_mesh(me); s.bm("Blue").from_mesh(me)
    ring = [(z, y) for z, y in edge]
    for (z0, y0), (z1, y1) in zip(ring, ring[1:]):
        l = math.hypot(z1 - z0, y1 - y0); k = max(1, round(l / 1.2))
        for i in range(k):
            f = (i + .5) / k; z, y = z0 + (z1 - z0) * f, y0 + (y1 - y0) * f; a = math.degrees(math.atan2(y1 - y0, z1 - z0)); nz, ny = (y1 - y0) / l, -(z1 - z0) / l; q = 1 if nz * z + ny * (y - 7) > 0 else -1
            s.box("Stone", (1.0, y + ny * q * .27, z + nz * q * .27), (.62, .56, l / k + .06), .05, rot=(-a, 0, 0))
    s.box("Lime", (1.32, 7.4, 3.0), (.1, 7.9, .5), .02); s.box("Lime", (1.32, 7.4, -3.0), (.1, 7.9, .5), .02)
    # cloth over the table: hangs in soft waves
    t = bmesh.new(); nz, prof = 26, [(1.1, 3.41), (-1.22, 3.41), (-1.30, 3.36), (-1.32, 3.0), (-1.34, 2.55)]; g = []
    for j, (x, y) in enumerate(prof):
        row = []
        for i in range(nz + 1):
            z = -2.5 + 5 * i / nz; w = .05 * math.sin(z * 4.1) + .03 * math.sin(z * 9.7 + 1) if j > 2 else 0; row.append(t.verts.new((x - w * (j - 2) * .6, y - (.05 * math.sin(z * 2.3) if j == 4 else 0), z)))
        g.append(row)
    for a, b in zip(g, g[1:]):
        for i in range(nz): t.faces.new((a[i], a[i + 1], b[i + 1], b[i]))
    me = bpy.data.meshes.new("c"); t.to_mesh(me); s.bm("Linen").from_mesh(me)
    s.lathe("Tin", (.35, 3.42, -.1), [(.30, 0), (.36, .06), (.38, .5), (.30, .85), (.26, 1.0), (.33, 1.12), (.30, 1.12), (.24, .98)], 14)
    hp = [(.35, 3.95 + .28 * math.cos(a) + .1, -.1 - .36 - .22 * math.sin(a)) for a in [math.pi * k / 7 for k in range(8)]]; s.path("Tin", hp, .035, 5)
    for i in range(13):  # flowers folded out of white print paper: seven petals round a button
        a = i * 2.4; r = .13 * math.sqrt(i) * 1.45; x, z = .35 + r * math.cos(a), -.1 + r * math.sin(a); y = 5.15 - r * .55 + R.uniform(-.1, .12); s.rod("Leaf", (.35 + .06 * math.cos(a), 4.3, -.1 + .06 * math.sin(a)), (x, y - .05, z), .014, 4)
        tilt = (math.degrees(r * .9) * math.sin(a) * 1.2, 0, -math.degrees(r * .9) * math.cos(a) * 1.2)
        t = bmesh.new()
        for ring_, (n_, l0, up) in enumerate(((7, .27, .06), (5, .17, .15))):
            for k in range(n_):
                b0 = T * k / n_ + ring_ * .4; dx, dz = math.cos(b0), math.sin(b0); sx, sz = -dz, dx; w = l0 * .42; v = [(.02 * dx, 0, .02 * dz), (l0 * .6 * dx + w * sx, up * .7, l0 * .6 * dz + w * sz), (l0 * dx, up + .03, l0 * dz), (l0 * .6 * dx - w * sx, up * .7, l0 * .6 * dz - w * sz)]
                q = [t.verts.new(p) for p in v]; t.faces.new(q); q2 = [t.verts.new((p[0], p[1] - .012, p[2])) for p in v]; t.faces.new(q2[::-1])
        s._in("Paper", t, (x, y, z), tilt); s.lathe("Wax", (x, y, z), [(.05, 0), (.045, .05), (.01, .08)], 6)
    for i in range(6): a = i * 1.05 + .4; s.box("Leaf", (.35 + .36 * math.cos(a), 4.75 + R.uniform(-.1, .1), -.1 + .36 * math.sin(a)), (.4, .02, .13), 0, rot=(0, -math.degrees(a), R.uniform(10, 40)))
    s.write("SideAltar", 35)


def organ():
    """small pump organ against the front wall, keys to +z, somebody fixed one leg with a book"""
    s = Things(); s.box("Oak", (0, 1.45, -1.55), (4.9, 2.7, 1.9), .05); s.box("Oak", (0, 4.0, -2.05), (4.9, 2.3, .95), .05); s.box("OakDark", (0, 5.25, -2.0), (5.3, .2, 1.3), .06, seg=2); s.box("OakDark", (0, 2.86, -1.25), (5.2, .16, 2.6), .05)
    for x in (-2.35, 2.35): s.box("OakDark", (x, 1.4, -.18), (.32, 2.8, .32), .08); s.box("Oak", (x, 3.2, -.75), (.24, .62, 1.6), .06)
    s.box("Dark", (0, 2.98, -.55), (4.3, .08, .85), .01)
    for i in range(29): s.box("Ivory", (-2.03 + i * .145, 3.05 + (R.uniform(-.045, 0) if i in (6, 17, 18) else 0), -.5), (.132, .07, .74), .008)
    for i in range(28):
        if i % 7 not in (2, 6): s.box("Dark", (-1.96 + i * .145, 3.12, -.66), (.075, .09, .44), .012)
    for i in range(9): s.lathe("Ivory", (-1.6 + i * .4, 3.62, -1.52), [(.085, 0), (.085, .1), (.05, .13)], 8, rot=(90, 0, 0))
    s.box("OakDark", (0, 4.25, -1.5), (3.4, 1.3, .09), .03, rot=(-14, 0, 0)); s.box("OakDark", (0, 3.72, -1.32), (3.4, .1, .3), .03)
    s.box("Paper", (-.42, 4.3, -1.42), (.85, 1.1, .02), 0, rot=(-14, 0, 2)); s.box("Paper", (.45, 4.28, -1.42), (.85, 1.1, .02), 0, rot=(-14, 0, -2))
    for x in (-.55, .55): s.box("Red", (x, .42, -.25), (.8, .1, 1.0), .03, rot=(18, 0, 0))
    s.box("Oak", (0, 1.62, 1.55), (2.9, .16, 1.1), .05)
    for x in (-1.2, 1.2): s.box("OakDark", (x, .8, 1.55), (.2, 1.55, .9), .05)
    s.box("OakDark", (0, .55, 1.55), (2.3, .2, .16), .04); s.box("Red", (-2.35, .06, -.18), (.5, .12, .7), .02); s.write("Harmonium")


def food():
    """the shelf TAKE WHAT YOU NEED: along z, wall at x -.9. Half empty: it is Sunday night"""
    s = Things()
    for y in (.5, 2.3, 4.1, 5.9): s.box("Oak", (0, y, 0), (1.7, .14, 6), .03)
    for z in (-2.95, 0, 2.95): s.box("OakDark", (0, 3.1, z), (1.7, 6.2, .16), .03)
    s.box("OakDark", (-.8, 3.1, 0), (.08, 6.0, 6), 0)
    def can(x, y, z, h=.62, r=.23, lab="PaperRed"): s.lathe("Tin", (x, y, z), [(r, 0), (r, .03), (r * .96, .05), (r * .96, h - .05), (r, h - .03), (r, h), (r * .9, h), (r * .9, h - .025)], 12); s.lathe(lab, (x, y + .07, z), [(r * .985, 0), (r * .985, h - .14)], 12, caps=False)
    for y, zs in ((2.37, (-2.6, -2.1, -1.62, -.9, 1.9)), (4.17, (-2.5, .6, 1.1, 2.55)), (.57, (2.45,))):
        for i, z in enumerate(zs): can(R.uniform(-.2, .3), y, z, R.choice((.6, .62, .78)), R.choice((.22, .24)), R.choice(("PaperRed", "PaperGreen", "Paper")))
    can(.15, 2.99, -2.35, .6, .22, "PaperGreen")
    for x, y, z, k in ((.1, 4.17, -1.4, 1), (0, .57, -2.1, 1.15), (.1, .57, -.95, .95)):  # paper bags of rice and flour, rolled at the top
        s.box("Bag", (x, y + .48 * k, z), (.62 * k, .96 * k, .8 * k), .12, seg=2); s.box("Bag", (x, y + 1.0 * k, z), (.22, .2, .72 * k), .05)
    for z in (.7, 1.15): s.lathe("Jar", (.15, 2.37, z), [(.2, 0), (.22, .05), (.22, .5), (.17, .6), (.17, .66)], 12); s.lathe("Honey", (.15, 2.39, z), [(.19, 0), (.2, .05), (.2, .42)], 12); s.lathe("Tin", (.15, 3.02, z), [(.19, 0), (.19, .1)], 12)
    s.lathe("Bread", (.15, 4.33, 1.95), [(.05, -.62), (.24, -.5), (.3, -.2), (.3, .2), (.24, .5), (.05, .62)], 10, rot=(90, 0, 0)); s.box("Linen", (.1, 4.2, 1.9), (1.3, .05, 1.7), .01, rot=(0, 8, 0))
    s.box("Card", (.05, .95, 1.1), (1.35, .75, 1.7), .02); s.box("Dark", (.05, 1.31, 1.1), (1.2, .04, 1.55), 0)
    for i in range(7): s.lathe("Onion", (R.uniform(-.35, .45), 1.42, .5 + i * .2), [(.02, -.17), (.14, -.1), (.17, .02), (.1, .13), (.02, .2)], 8, rot=(R.uniform(-60, 60), 0, R.uniform(-60, 60)))
    s.lathe("Tin", (.25, 5.97, -2.2), [(.42, 0), (.46, .1), (.46, .85), (.5, .88), (.47, .88), (.43, .12)], 14)  # soup pot of thursday, upside of the shelf
    s.write("FoodShelf")


def bits():
    """flakes of paint and lime that nobody has swept yet, for the foot of a damp wall: 8 long (z), wall at x 0"""
    s = Things()
    for _ in range(46):
        x = abs(R.gauss(0, .55)); z = R.uniform(-4, 4); k = R.uniform(.05, .2) * (1.3 - min(x, 1)); t = bmesh.new(); n = R.choice((4, 5)); a0 = R.uniform(0, T)
        v = [t.verts.new((k * R.uniform(.6, 1.2) * math.cos(a0 + T * i / n), .02 + R.uniform(0, .03), k * R.uniform(.6, 1.2) * math.sin(a0 + T * i / n))) for i in range(n)]; w = [t.verts.new((p.co.x * .9, 0, p.co.z * .9)) for p in v]
        t.faces.new(v[::-1])
        for i in range(n): t.faces.new((v[i], v[(i + 1) % n], w[(i + 1) % n], w[i]))
        s._in(R.choice(("Lime", "Lime", "Dado")), t, (x + .05, 0, z), (R.uniform(-8, 8), 0, R.uniform(-8, 8)))
    s.write("Bits")


def small():
    """what lies on benches and floors. Every mesh group stands on its own zero, so each is a file"""
    s = Things()  # song book, worn, lies on a pew
    s.box("PaperRed", (0, .02, 0), (.62, .03, .86), .008); s.box("Paper", (0, .09, 0), (.57, .12, .8), .01); s.box("PaperRed", (0, .165, 0), (.62, .03, .86), .008); s.box("PaperRed", (-.31, .09, 0), (.03, .16, .86), .01); s.write("Book")
    s = Things()  # umbrella somebody forgot: leans, zero = tip on the floor
    s.lathe("Dark", (0, .1, 0), [(.02, 0), (.09, .3), (.15, 1.3), (.13, 2.3), (.05, 2.55)], 9, wob=.018); s.rod("Iron", (0, -.02, 0), (0, 3.1, 0), .028); s.path("Oak", [(0, 3.05, 0), (0, 3.35, 0), (.08, 3.5, 0), (.2, 3.5, 0), (.27, 3.36, 0)], .05); s.write("Umbrella")
    s = Things()  # bucket under the leak: enamel, chipped rim, handle down
    s.lathe("Tin", (0, 0, 0), [(.52, 0), (.55, .04), (.70, 1.3), (.76, 1.33), (.76, 1.38), (.70, 1.38), (.66, 1.28), (.60, .8)], 18); s.lathe("Water", (0, .98, 0), [(.645, 0), (.645, .01)], 18); s.path("Iron", [(.74 * math.cos(a), 1.3 - .5 * math.sin(a), .74 * math.sin(a) * .95 + .1) for a in [math.pi * k / 10 for k in range(11)]], .025, 5)
    s.box("Linen", (.1, .03, .15), (2.2, .06, 1.6), .03, rot=(0, 24, 0)); s.box("Linen", (-.3, .07, .3), (1.3, .06, 1.7), .03, rot=(0, -14, 0)); s.write("Bucket")
    s = Things()  # step ladder and paint: the wall is being limed, one brush at a time
    for q in (-1, 1):
        s.rod("Oak", (q * .95, 0, .9), (q * .55, 6.6, 0), .085, 6); s.rod("Oak", (q * .95, 0, -1.6), (q * .55, 6.5, -.12), .07, 6)
    for i in range(6): y = 1.0 + i * 1.02; w = .95 - .4 * y / 6.6; s.box("Oak", (0, y, .9 - .9 * y / 6.6), (w * 2, .1, .42), .02)
    s.box("Oak", (0, 6.62, -.05), (1.4, .1, .62), .03); s.lathe("Tin", (1.9, 0, .5), [(.4, 0), (.42, .9), (.45, .93), (.40, .93), (.38, .6)], 14); s.lathe("Lime", (1.9, .66, .5), [(.39, 0), (.39, .01)], 14); s.box("Oak", (1.9, 1.02, .5), (.12, .06, 1.0), .02, rot=(0, 35, 0)); s.box("Lime", (2.2, 1.0, .9), (.4, .12, .3), .03, rot=(0, 35, 0)); s.write("Ladder")


ALL = dict(candles=candles, door=door, altar=altar, organ=organ, food=food, bits=bits, small=small)
bpy.ops.wm.read_factory_settings(use_empty=True)
for n, f in ALL.items():
    if not sys.argv[1:] or n in sys.argv[1:]: f()
