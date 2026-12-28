#!/usr/bin/env python3
"""tags.py: the price tags the loader writes (TAGS in data.py): one mesh and one picture for all of them. Run once after a change:
  python3 tools/seat.py --mb 900 -- <python with bpy> maps/Map_M1/tags.py      -> assets/files/M1_Tags.fbx, M1_Tags_C.png, then tools/assets.py add both"""
import math, random, sys
from pathlib import Path
sys.dont_write_bytecode = True
HERE = Path(__file__).resolve().parent
sys.path[:0] = [str(HERE), str(HERE.parents[1] / "tools")]
import data as D
from PIL import Image, ImageDraw, ImageFilter, ImageFont
OUT = HERE.parents[1] / "assets/files"
FONT = HERE.parents[1] / "assets/files/PermanentMarker-Regular.ttf"
W, H, COLS = 256, 148, 4


def font(n):
    import core
    for f in (FONT, core.SCRATCH / "rig/home/.local/share/rustudio/studio/content/fonts/PermanentMarker-Regular.ttf"):
        if f.exists():
            return ImageFont.truetype(str(f), n)
    raise SystemExit("the font PermanentMarker is missing")


def picture():
    rnd = random.Random(7)
    im = Image.new("RGB", (W * COLS, 512), (200, 172, 118))
    for i, (word, old, *_) in enumerate(D.TAGS):
        c = Image.new("RGB", (W, H), tuple(v + rnd.randint(-8, 8) for v in (206, 178, 122)))
        d = ImageDraw.Draw(c)
        for _ in range(260):  # paper: threads and greasy fingers
            x, y = rnd.randint(0, W), rnd.randint(0, H)
            k = rnd.randint(-14, 10)
            d.line((x, y, x + rnd.randint(-9, 9), y + rnd.randint(-3, 3)), fill=(206 + k, 178 + k, 122 + k))
        g = Image.new("L", (W, H), 0)
        ImageDraw.Draw(g).ellipse((rnd.randint(120, 200), rnd.randint(60, 110), rnd.randint(215, 270), rnd.randint(125, 170)), fill=95)
        c.paste((92, 74, 50), (0, 0), g.filter(ImageFilter.GaussianBlur(9)))
        d.ellipse((13, H // 2 - 13, 39, H // 2 + 13), fill=(150, 58, 40))  # the red ring around the hole
        d.ellipse((19, H // 2 - 7, 33, H // 2 + 7), fill=(24, 20, 18))
        x = 50
        if old:
            f = font(56)
            d.text((x, 44), old, font=f, fill=(38, 34, 34))
            w = d.textlength(old, font=f)
            d.line((x - 4, 92, x + w + 4, 74), fill=(38, 34, 34), width=8)
            x += w + 12
        n = 96
        while d.textlength(word, font=font(n)) > W - x - 10:
            n -= 4
        d.text((x + (W - x - 8 - d.textlength(word, font=font(n))) / 2, H / 2 - n * 0.72), word, font=font(n), fill=(20, 18, 20))
        im.paste(c.filter(ImageFilter.GaussianBlur(0.6)), (i % COLS * W, i // COLS * H))
    ImageDraw.Draw(im).rectangle((0, 3 * H + 6, 60, 511), fill=(58, 48, 40))  # the string
    im.save(OUT / "M1_Tags_C.png")
    return im.size


def mesh(size):
    import bpy
    bpy.ops.wm.read_factory_settings(use_empty=True)
    V, F, U = [], [], []
    for i, (_, _, p, (nx, nz), roll, k) in enumerate(D.TAGS):
        n = math.hypot(nx, nz); nx, nz = nx / n, nz / n
        rx, rz = nz, -nx  # to the right, seen from the front
        c, s = math.cos(math.radians(roll)), math.sin(math.radians(roll))
        w, h = 0.36 * k, 0.21 * k
        def at(a, b):  # hangs on its string: the hole is on top, so the tag is turned upright a little
            a, b = a * c - b * s, a * s + b * c
            return (p[0] + rx * a, -(p[2] + rz * a), p[1] + b)
        x0, y0 = i % COLS * W, i // COLS * H
        uv = lambda a, b: ((x0 + (a / w + 1) / 2 * W) / size[0], 1 - (y0 + (1 - (b / h + 1) / 2) * H) / size[1])
        P = [(-w, -h * 0.55), (-w * 0.8, -h), (w, -h), (w, h), (-w * 0.8, h), (-w, h * 0.55)]
        b0 = len(V)
        V += [at(*q) for q in P]
        F.append(list(range(b0, b0 + 6))); U.append([uv(*q) for q in P])
        t = 0.009
        S = [(-w * 0.8 - t, 0), (-w * 0.8 + t, 0), (-w * 0.55 + t, h + 0.3 * k), (-w * 0.55 - t, h + 0.3 * k)]
        b0 = len(V)
        V += [(x + nx * 0.006, y - nz * 0.006, z) for x, y, z in (at(*q) for q in S)]
        F.append(list(range(b0, b0 + 4))); U.append([(20 / size[0], 1 - 490 / size[1])] * 4)
    m = bpy.data.meshes.new("Tags")
    m.from_pydata(V, [], F)
    l = m.uv_layers.new(name="UVMap")
    for poly, uvs in zip(m.polygons, U):
        for j, q in zip(poly.loop_indices, uvs):
            l.data[j].uv = q
    m.validate(); m.update()
    o = bpy.data.objects.new("Tags", m)
    bpy.context.collection.objects.link(o)
    o.select_set(True)
    bpy.ops.export_scene.fbx(filepath=str(OUT / "M1_Tags.fbx"), use_selection=True, apply_unit_scale=True, global_scale=1.0, object_types={"MESH"}, mesh_smooth_type="FACE", use_tspace=False, add_leaf_bones=False, bake_anim=False, path_mode="STRIP")


if __name__ == "__main__":
    mesh(picture())
    print("M1_Tags", len(D.TAGS), "tags")
