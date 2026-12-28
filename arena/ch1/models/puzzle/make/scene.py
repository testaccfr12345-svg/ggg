"""scene.py: what lock.py and safe.py share: metals, light, a camera that looks straight on. Blender as a module (bpy).
1 unit in the shapes = 1 unit in the picture, x to the right, y up, z to the eye. Pictures are made of layers: everything that moves in the game is rendered alone on clear ground."""
import math, os, sys
from pathlib import Path
import bpy, bmesh
from mathutils import Matrix, Vector

HERE = Path(__file__).resolve().parent
OUT = Path(os.environ.get("PUZZLE_OUT", HERE.parent / "pics"))
OUT.mkdir(parents=True, exist_ok=True)
THREADS = int(os.environ.get("HIT_THREADS", 3))
P = lambda x, y, z=0: (x, -z, y)  # picture axes -> Blender
C = lambda r, g, b: tuple((v / 255) ** 2.2 for v in (r, g, b)) + (1,)


def scratches():
    """hairlines as a real old thing has them: many short faint ones, few long ones, some in bundles. One picture for all metals"""
    f = OUT / "tmp" / "scratch.png"
    if not f.exists():
        import random
        from PIL import Image, ImageDraw, ImageFilter
        f.parent.mkdir(exist_ok=True)
        r, n = random.Random(7), 4096
        im = Image.new("L", (n, n), 0)
        for size, count, long_, wide in ((1, 2600, 90, 1), (2, 700, 260, 1), (3, 130, 800, 2)):
            la = Image.new("L", (n, n), 0); d = ImageDraw.Draw(la)
            for _ in range(count):
                x, y, a = r.random() * n, r.random() * n, r.gauss(.5, .55) if r.random() < .6 else r.random() * 6.28
                for _ in range(1 if r.random() < .8 else r.randint(2, 5)):      # bundles
                    l, b = long_ * (.25 + r.random()), a + r.gauss(0, .05)
                    c = r.gauss(0, .22)                                          # a little bent
                    pts = [(x + math.cos(b + c * (t / 8 - .5)) * l * t / 8, y + math.sin(b + c * (t / 8 - .5)) * l * t / 8) for t in range(9)]
                    d.line(pts, fill=int(40 + 215 * r.random() ** 2.2), width=wide)
                    x += r.gauss(0, 14); y += r.gauss(0, 14)
            im = Image.fromarray(__import__("numpy").maximum(__import__("numpy").asarray(im), __import__("numpy").asarray(la)))
        im.filter(ImageFilter.GaussianBlur(.6)).save(f)
    return str(f)


def start(world=.05):
    bpy.ops.wm.read_factory_settings(use_empty=True)
    s = bpy.context.scene
    s.render.engine = "CYCLES"
    s.cycles.device = "CPU"
    s.render.threads_mode, s.render.threads = "FIXED", THREADS
    s.cycles.use_denoising, s.cycles.max_bounces, s.cycles.use_adaptive_sampling = True, 4, True
    s.cycles.adaptive_threshold = .05
    s.view_settings.view_transform, s.view_settings.look = "Standard", "None"
    w = bpy.data.worlds.new("w")
    s.world, w.use_nodes = w, True
    w.node_tree.nodes["Background"].inputs[0].default_value = (.55, .6, .7, 1)
    w.node_tree.nodes["Background"].inputs[1].default_value = world
    return s


def eye(cx, cy, wide, w, h):
    """looks straight along -z at the point cx, cy; the picture is `wide` units wide and w x h pixels"""
    s = bpy.context.scene
    c = bpy.data.cameras.new("eye")
    c.type, c.ortho_scale, c.clip_end = "ORTHO", wide if w >= h else wide * h / w, 100
    o = bpy.data.objects.new("eye", c)
    o.location, o.rotation_euler = P(cx, cy, 30), (math.pi / 2, 0, 0)
    s.collection.objects.link(o)
    s.camera = o
    s.render.resolution_x, s.render.resolution_y = w, h


def light(x, y, z, size, power, col=(1, 1, 1), at=(0, 0, 0), spread=180):
    l = bpy.data.lights.new("l", "AREA")
    l.energy, l.size, l.color, l.spread = power, size, col, math.radians(spread)
    o = bpy.data.objects.new("l", l)
    o.location = P(x, y, z)
    o.rotation_euler = (Vector(P(*at)) - o.location).to_track_quat("-Z", "Y").to_euler()
    bpy.context.scene.collection.objects.link(o)
    return o


def shoot(name, spp=48, clear=False, show=None, jpg=False):
    s = bpy.context.scene
    s.render.film_transparent = clear
    s.cycles.samples = spp
    f = s.render.image_settings
    f.file_format, f.color_mode = ("JPEG", "RGB") if jpg else ("PNG", "RGBA" if clear else "RGB")
    if jpg:
        f.quality = 93
    if show is not None:
        for o in s.objects:
            if o.type == "MESH":
                o.hide_render = o not in show
    crop = os.environ.get("PUZZLE_CROP")                                     # x0,y0,x1,y1 as parts of the picture: only this piece, in full size
    if crop:
        r = s.render
        r.border_min_x, r.border_min_y, r.border_max_x, r.border_max_y = map(float, crop.split(","))
        r.use_border = r.use_crop_to_border = True
    s.render.filepath = str(OUT / name)
    bpy.ops.render.render(write_still=True)
    print("made", name, s.render.resolution_x, "x", s.render.resolution_y, flush=True)


# ---------------------------------------------------------------- surfaces
def metal(name, col, rough=.32, wear=(.8, .8, .8), scratch=.5, grime=.6, dirt=(24, 18, 12), mill=0, cloud=.80, paint=None, rust=0, bump=.35, scale=1.0, edge=.018, worn=.45):
    """bare metal or painted metal (paint = colour): clouds in the shine, long and short scratches, dirt where it is narrow, bright worn edges, rust spots.
    mill = straight fine lines of the saw along x, cloud = how much darker the dull places are (1 = not at all)"""
    m = bpy.data.materials.new(name)
    m.use_nodes = True
    n, l = m.node_tree.nodes, m.node_tree.links
    b = n["Principled BSDF"]

    def new(t, **k):
        x = n.new(t)
        for a, v in k.items():
            setattr(x, a, v)
        return x
    co = new("ShaderNodeTexCoord").outputs["Object"]

    def noise(size, detail=6, rough_=.6, stretch=None, dist=0):
        x = new("ShaderNodeTexNoise")
        x.inputs["Scale"].default_value, x.inputs["Detail"].default_value, x.inputs["Roughness"].default_value, x.inputs["Distortion"].default_value = size * scale, detail, rough_, dist
        if stretch:
            p = new("ShaderNodeMapping")
            p.inputs["Scale"].default_value, p.inputs["Rotation"].default_value = stretch[0], stretch[1] if len(stretch) > 1 else (0, 0, 0)
            l.new(co, p.inputs[0]); l.new(p.outputs[0], x.inputs["Vector"])
        else:
            l.new(co, x.inputs["Vector"])
        return x.outputs["Fac"]

    def ramp(src, a, b_, lo=0, hi=1):
        x = new("ShaderNodeMapRange", interpolation_type="SMOOTHSTEP")
        for i, v in zip(("From Min", "From Max", "To Min", "To Max"), (a, b_, lo, hi)):
            x.inputs[i].default_value = v
        l.new(src, x.inputs["Value"])
        return x.outputs[0]

    def mul(a, b_, op="MULTIPLY", clamp=True):
        x = new("ShaderNodeMath", operation=op, use_clamp=clamp and op == "ADD")
        for i, v in enumerate((a, b_)):
            if isinstance(v, (int, float)):
                x.inputs[i].default_value = v
            else:
                l.new(v, x.inputs[i])
        return x.outputs[0]

    def mix(f, a, b_):
        x = new("ShaderNodeMix", data_type="RGBA")
        if isinstance(f, (int, float)):
            x.inputs[0].default_value = f
        else:
            l.new(f, x.inputs[0])
        for i, v in ((6, a), (7, b_)):
            if isinstance(v, tuple):
                x.inputs[i].default_value = v
            else:
                l.new(v, x.inputs[i])
        return x.outputs[2]
    base = C(*(paint or col))
    dark = tuple(v * cloud for v in base[:3]) + (1,)
    clouds = noise(1.3, 8, .62)
    color = mix(ramp(clouds, .38, .68), dark, base)
    fine = noise(9, 8, .7)
    color = mix(mul(ramp(fine, .50, .74), .30), color, tuple(min(1, v * 1.22) for v in base[:3]) + (1,))
    # scratches: a drawn picture laid flat on the front, faint where nothing ever touches it
    tex = new("ShaderNodeTexImage")
    tex.image = bpy.data.images.load(scratches(), check_existing=True)
    tex.image.colorspace_settings.name = "Non-Color"
    sep, com = new("ShaderNodeSeparateXYZ"), new("ShaderNodeCombineXYZ")
    l.new(co, sep.inputs[0])
    for i, axis in ((0, "X"), (1, "Z")):
        q = new("ShaderNodeMath", operation="MULTIPLY_ADD")
        q.inputs[1].default_value, q.inputs[2].default_value = .115 * scale, .37 + .21 * i + (len(name) % 7) * .11
        l.new(sep.outputs[axis], q.inputs[0]); l.new(q.outputs[0], com.inputs[i])
    l.new(com.outputs[0], tex.inputs["Vector"])
    drawn = ramp(tex.outputs["Color"], .42, 1.0) if paint else tex.outputs["Color"]  # paint only shows the deep ones, and only here and there
    lines = mul(mul(drawn, ramp(noise(1.3, 3, .5), .50 if paint else .36, .66 if paint else .62, .06 if paint else .25, 1)), scratch)
    # edges: where the soft normal differs from the real one
    bev, geo = new("ShaderNodeBevel", samples=2), new("ShaderNodeNewGeometry")
    bev.inputs["Radius"].default_value = edge
    dp = new("ShaderNodeVectorMath", operation="DOT_PRODUCT")
    l.new(bev.outputs[0], dp.inputs[0]); l.new(geo.outputs["Normal"], dp.inputs[1])
    edges = mul(mul(ramp(dp.outputs["Value"], .995, .90), ramp(noise(6, 5, .6), .36, .6)), worn)
    bare = mul(lines, edges, "ADD")
    color = mix(bare, color, C(*[v * 255 for v in wear]) if paint else tuple(min(1, v * 1.7 + .05) for v in base[:3]) + (1,))
    ao = new("ShaderNodeAmbientOcclusion", samples=2)
    ao.inputs["Distance"].default_value = .28
    narrow = mul(mul(ramp(ao.outputs["AO"], .92, .35), ramp(noise(3.4, 6, .6), .25, .6)), grime)
    color = mix(narrow, color, C(*dirt))
    met = 1.0
    if paint:
        met = mul(bare, .6)
    if rust:
        r = mul(ramp(noise(1.7, 9, .68), .60, .66), rust)
        color = mix(r, color, mix(fine, C(74, 34, 16), C(128, 66, 30)))
        met = mul(mul(bare, .6) if paint else 1.0, mul(mul(r, -1), 1, "ADD"))
    l.new(color, b.inputs["Base Color"])
    if isinstance(met, float):
        b.inputs["Metallic"].default_value = met
    else:
        l.new(met, b.inputs["Metallic"])
    ro = mul(ramp(clouds, .3, .7, rough + .10, rough - .06), mul(narrow, .45), "ADD")
    ro = mul(ro, mul(lines, .18), "ADD")
    if mill:
        ro = mul(ro, mul(noise(1, 4, .7, ((.25, 1, 22),)), mill * .16), "ADD")
    l.new(ro, b.inputs["Roughness"])
    bp = new("ShaderNodeBump")
    bp.inputs["Strength"].default_value, bp.inputs["Distance"].default_value = bump, .02
    h = mul(mul(lines, -1.2), mul(fine, .35), "ADD", False)
    if mill:
        h = mul(h, mul(noise(1, 5, .75, ((.35, 1, 34),)), mill * 1.6), "ADD", False)
    l.new(h, bp.inputs["Height"]); l.new(bev.outputs[0], bp.inputs["Normal"])
    l.new(bp.outputs[0], b.inputs["Normal"])
    return m


def plain(name, col, rough=.6, met=0, glow=0):
    m = bpy.data.materials.new(name)
    m.use_nodes = True
    b = m.node_tree.nodes["Principled BSDF"]
    b.inputs["Base Color"].default_value, b.inputs["Roughness"].default_value, b.inputs["Metallic"].default_value = C(*col), rough, met
    if glow:
        b.inputs["Emission Color"].default_value, b.inputs["Emission Strength"].default_value = C(*col), glow
    return m


# ---------------------------------------------------------------- shapes
def mesh(name, v, f, mat, smooth=None, bevel=0, seg=2):
    me = bpy.data.meshes.new(name)
    me.from_pydata([P(*p) for p in v], [], f)
    me.materials.append(mat)
    o = bpy.data.objects.new(name, me)
    bpy.context.scene.collection.objects.link(o)
    bm = bmesh.new(); bm.from_mesh(me)
    bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=1e-5)
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    bm.to_mesh(me); bm.free()
    if bevel:
        b = o.modifiers.new("b", "BEVEL")
        b.width, b.segments, b.limit_method, b.angle_limit = bevel, seg, "ANGLE", math.radians(40)
    if smooth is not None:
        for p in me.polygons:
            p.use_smooth = True
        try:
            me.set_sharp_from_angle(angle=math.radians(smooth))
        except AttributeError:
            pass
    return o


def box(name, a, b, mat, bevel=.02):
    (x0, y0, z0), (x1, y1, z1) = a, b
    v = [(x, y, z) for x in (x0, x1) for y in (y0, y1) for z in (z0, z1)]
    return mesh(name, v, [(0, 1, 3, 2), (4, 6, 7, 5), (0, 4, 5, 1), (2, 3, 7, 6), (0, 2, 6, 4), (1, 5, 7, 3)], mat, bevel=bevel)


def prism(name, pts, z0, z1, mat, bevel=.02, smooth=None):
    n = len(pts)
    v = [(x, y, z0) for x, y in pts] + [(x, y, z1) for x, y in pts]
    return mesh(name, v, [tuple(range(n)), tuple(range(n, 2 * n))] + [(i, (i + 1) % n, n + (i + 1) % n, n + i) for i in range(n)], mat, smooth, bevel)


def lathe(name, prof, mat, axis="y", at=(0, 0, 0), n=64, smooth=35, half=False):
    """prof = [(radius, along the axis)]"""
    v, f = [], []
    k = n + 1 if half else n
    for r, t in prof:
        for i in range(k):
            a = (math.pi + math.pi * i / n) if half else 2 * math.pi * i / n
            c, s = r * math.cos(a), r * math.sin(a)
            v.append({"y": (at[0] + c, at[1] + t, at[2] + s), "x": (at[0] + t, at[1] + c, at[2] + s), "z": (at[0] + c, at[1] + s, at[2] + t)}[axis])
    for j in range(len(prof) - 1):
        for i in range(n):
            i2 = i + 1 if half else (i + 1) % n
            f.append((j * k + i, j * k + i2, (j + 1) * k + i2, (j + 1) * k + i))
    return mesh(name, v, f, mat, smooth)


def tube(name, pts, r, mat, n=16, smooth=60, cap=True):
    """round wire along points; r = one radius or one for every point"""
    pts = [Vector(p) for p in pts]
    R = r if isinstance(r, (list, tuple)) else [r] * len(pts)
    v, f, up = [], [], None
    for i, p in enumerate(pts):
        d = (pts[min(i + 1, len(pts) - 1)] - pts[max(i - 1, 0)]).normalized()
        if up is None:
            up = d.orthogonal().normalized()
        up = (up - d * up.dot(d)).normalized()
        side = d.cross(up)
        v += [tuple(p + (up * math.cos(2 * math.pi * k / n) + side * math.sin(2 * math.pi * k / n)) * R[i]) for k in range(n)]
    for i in range(len(pts) - 1):
        f += [(i * n + k, i * n + (k + 1) % n, (i + 1) * n + (k + 1) % n, (i + 1) * n + k) for k in range(n)]
    if cap:
        f += [tuple(range(n)), tuple(range(len(v) - n, len(v)))]
    return mesh(name, v, f, mat, smooth)


def cut(o, *tools):
    """takes the tools away from the shape"""
    for t in tools:
        m = o.modifiers.new("cut", "BOOLEAN")
        m.operation, m.object, m.solver = "DIFFERENCE", t, "EXACT"
        t.hide_render = True
        t.display_type = "WIRE"
    bpy.context.view_layer.objects.active = o
    dg = bpy.context.evaluated_depsgraph_get()
    me = bpy.data.meshes.new_from_object(o.evaluated_get(dg))
    o.modifiers.clear()
    o.data = me
    for t in tools:
        bpy.data.objects.remove(t)
    return o


def rrect(w, h, r, cx=0, cy=0, n=6):
    p = []
    for sx, sy, a0 in ((1, 1, 0), (-1, 1, 90), (-1, -1, 180), (1, -1, 270)):
        for i in range(n + 1):
            a = math.radians(a0 + 90 * i / n)
            p.append((cx + sx * (w / 2 - r) + r * math.cos(a), cy + sy * (h / 2 - r) + r * math.sin(a)))
    return p
