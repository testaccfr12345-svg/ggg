#!/usr/bin/env python3
"""safe.py: the old safe of the money house very near, as layers for Puzzle.dial. python safe.py [small] [door dial shine needle]
Units = studs of SafeBig (models/money), 0 = middle of its wheel. The same face as its small dial (art/dial.png there), so the near and the far one are the same thing.
door: 2.56 x 1.28, its middle lies 0.2 to the right of the wheel · dial: 0.80 x 0.80, lit from everywhere, so it can be turned · shine: the light on it, stays where it is
needle: 1.2 x 0.9, the steel rod of Marco's stethoscope for engines, its tip in the upper right corner (0.04 from both edges), his paper tape with the 4 on the cup"""
from scene import *
import numpy as np
from PIL import Image, ImageDraw, ImageFont, ImageFilter

MONEY = os.environ.get("HIT_WORK_MONEY", "/tmp/claude-0/s/397983799441/scratchpad/work_models/money")
small = "small" in sys.argv
want = [a for a in sys.argv[1:] if a != "small"]
go = lambda n: not want or n in want
SPP = 12 if small else 48
K = 4 if small else 1
TMP = OUT / "tmp"
TMP.mkdir(exist_ok=True)


def face(size=2048):
    """black enamel with the white marks of the money kit's drawing, a little worn"""
    a = Image.open(f"{MONEY}/art/dial.png").convert("RGBA").resize((size, size), Image.LANCZOS)
    r = np.random.default_rng(4)
    n = np.asarray(Image.fromarray((r.random((96, 96)) * 255).astype(np.uint8)).resize((size, size), Image.BICUBIC)).astype(np.float32) / 255
    f = np.asarray(Image.fromarray((r.random((700, 700)) * 255).astype(np.uint8)).resize((size, size), Image.BICUBIC)).astype(np.float32) / 255
    al = np.asarray(a.getchannel("A")).astype(np.float32) / 255 * np.clip(1.25 - (n * .6 + f * .5) * .75, .35, 1)
    ink = np.array([226, 220, 202], np.float32)
    g = np.array([17, 17, 18], np.float32) * (1 + (n[..., None] - .5) * .35 + (f[..., None] - .5) * .25)
    im = Image.fromarray((g * (1 - al[..., None]) + ink * al[..., None]).clip(0, 255).astype(np.uint8))
    d = ImageDraw.Draw(im, "RGBA")
    for _ in range(46):                                                      # fine scratches from forty years of fingers and rings
        x, y = r.random(2) * size; t = r.random() * 6.28; l = (20 + r.random() * 150)
        d.line([(x, y), (x + math.cos(t) * l, y + math.sin(t) * l)], fill=(150, 148, 140, int(20 + r.random() * 60)), width=1)
    im.save(TMP / "face.png")
    return str(TMP / "face.png")


def textured(name, file, rough, w, bump=0):
    m = bpy.data.materials.new(name); m.use_nodes = True; n, l = m.node_tree.nodes, m.node_tree.links; b = n["Principled BSDF"]
    t = n.new("ShaderNodeTexImage"); t.image = bpy.data.images.load(file); t.extension = "CLIP"
    c = n.new("ShaderNodeTexCoord"); p = n.new("ShaderNodeMapping"); p.inputs["Location"].default_value = (.5, .5, 0); p.inputs["Rotation"].default_value = (0, 0, 0)
    s = n.new("ShaderNodeSeparateXYZ"); k = n.new("ShaderNodeCombineXYZ"); l.new(c.outputs["Object"], s.inputs[0])
    for i, o in ((0, "X"), (1, "Z")):
        q = n.new("ShaderNodeMath"); q.operation = "MULTIPLY_ADD"; q.inputs[1].default_value = 1 / w; q.inputs[2].default_value = .5; l.new(s.outputs[o], q.inputs[0]); l.new(q.outputs[0], k.inputs[i])
    l.new(k.outputs[0], t.inputs["Vector"]); l.new(t.outputs["Color"], b.inputs["Base Color"]); b.inputs["Roughness"].default_value = rough
    return m


def wheel(M, plain_knob=False, face_mat=None):
    """disc with a turned step at the rim and the grip in the middle"""
    lathe("disc", [(0, .0), (.372, 0), (.375, .02), (.372, .05), (.345, .066), (.19, .076), (.17, .080), (0, .080)], face_mat or M["face"], "z", (0, 0, 0), 128, 25)
    n = 28
    star = lambda r: [((r + (0 if plain_knob else .011 * (1 if i % 4 < 2 else -.6))) * math.cos(2 * math.pi * i / (n * 4)), (r + (0 if plain_knob else .011 * (1 if i % 4 < 2 else -.6))) * math.sin(2 * math.pi * i / (n * 4))) for i in range(n * 4)]
    prism("grip", star(.158), .075, .285, M["grip"], .010, 30)
    lathe("cap", [(0, .30), (.09, .30), (.125, .292), (.140, .27)], M["cap"], "z", (0, 0, 0), 64, 30)


def key(k=1.0):
    light(-2.4, 2.2, 3.0, .8, 330 * k, (1, .93, .82), (0, 0, 0))             # his torch, from above on the left
    light(3.0, .4, 2.4, 1.2, 46 * k, (.70, .82, 1), (.4, 0, 0))


if __name__ == "__main__":
    DARK = lambda: plain("dark", (8, 8, 8), .8)
    if go("door"):
        start(.035); eye(.2, 0, 2.56, 2048 // K, 1024 // K); key(1.0)
        g = metal("green", (120, 120, 112), .30, (128, 122, 108), scratch=.55, grime=.75, dirt=(16, 14, 10), paint=(52, 68, 60), rust=.35, bump=.55, scale=2.6, edge=.01)
        steel = metal("nickel", (150, 150, 146), .22, scratch=.6, grime=.7, dirt=(26, 20, 14), scale=4, edge=.008)
        gold = plain("gold", (150, 116, 52), .45, .4)
        d = box("door", (-2, -2, -.3), (3, 2, 0), g, 0)
        for x in (1.30, 1.335):                                             # the painted line at the edge of the door
            box("line", (x - .006, -2, -.01), (x + .006, 2, .002), gold, 0)
        lathe("ring", [(.52, -.01), (.52, .030), (.50, .045), (.470, .072), (.410, .076), (.392, .060), (.388, .004), (0, .004)], steel, "z", (0, 0, 0), 128, 25)
        lathe("shade", [(0, .006), (.389, .006)], DARK(), "z", (0, 0, 0), 96)
        prism("mark", [(-.034, .505), (0, .405), (.034, .505)], .05, .083, plain("red", (206, 66, 40), .4), .004)
        for a in (45, 135, 225, 315):                                       # four small screws of the ring
            x, y = .455 * math.cos(math.radians(a)), .455 * math.sin(math.radians(a))
            lathe("screw", [(0, .086), (.016, .086), (.020, .080), (.020, .06)], steel, "z", (x, y, 0), 20)
            s = box("slot", (-.017, -.0028, .082), (.017, .0028, .0868), DARK(), 0); s.rotation_euler = (0, math.radians(a * 3 % 180), 0); s.location = P(x, y, 0)
        shoot("safe_door.png", SPP)
    if go("dial"):
        start(.8); bpy.context.scene.world.node_tree.nodes["Background"].inputs[0].default_value = (1, 1, 1, 1); eye(0, 0, .80, 1024 // K, 1024 // K)
        M = dict(face=textured("face", face(), .5, .74), grip=metal("grip", (60, 60, 60), .45, (150, 146, 134), scratch=.4, grime=.8, dirt=(6, 6, 6), paint=(34, 34, 35), bump=.4, scale=6, edge=.006, worn=.22), cap=metal("cap", (60, 60, 60), .4, (150, 146, 134), scratch=.7, grime=.5, dirt=(8, 8, 8), paint=(40, 40, 41), scale=6, edge=.006, worn=.15))
        wheel(M); shoot("safe_dial.png", SPP, clear=True)
    if go("shine"):                                                         # the same shape without marks and flutes: light from everywhere against light from his torch
        def grey(): return dict(face=plain("a", (90, 90, 90), .34), grip=plain("b", (90, 90, 90), .4), cap=plain("c", (90, 90, 90), .3))
        for n, w in (("flat", 1.0), ("lit", .035)):
            start(w); eye(0, 0, .80, 1024 // K, 1024 // K)
            bpy.context.scene.world.node_tree.nodes["Background"].inputs[0].default_value = (1, 1, 1, 1)
            if n == "lit":
                key(1.0)
            wheel(grey(), True); shoot(f"tmp/{n}.png", SPP, clear=True)
        a, b = [np.asarray(Image.open(TMP / f"{n}.png").convert("RGBA")).astype(np.float32) / 255 for n in ("flat", "lit")]
        la, lb = [np.clip((x[..., 0] * .3 + x[..., 1] * .6 + x[..., 2] * .1), 0, 1) ** 2.2 for x in (a, b)]
        q = lb / np.maximum(la, 1e-3); q /= np.median(q[a[..., 3] > .99])
        hi, lo = np.clip((q - 1) * .13, 0, .55), np.clip((1 - q) * .75, 0, .7)
        al = np.where(q > 1, hi, lo) * a[..., 3]
        rgb = np.where((q > 1)[..., None], np.array([255, 244, 226.]), np.array([0, 0, 0.]))
        Image.fromarray(np.dstack([rgb, al * 255]).clip(0, 255).astype(np.uint8), "RGBA").filter(ImageFilter.GaussianBlur(1.2 / K)).save(OUT / "safe_shine.png"); print("made safe_shine.png")
    if go("needle"):
        start(.12); eye(-.56, -.41, 1.2, 1024 // K, 768 // K); key(1.1)
        rod = metal("rod", (170, 170, 168), .18, scratch=.4, grime=.4, scale=6); br = metal("brass", (186, 142, 72), .25, scratch=.6, grime=.7, scale=5)
        a, b = Vector((0, 0, .06)), Vector((-.80, -.48, .26))
        at = lambda t: tuple(a + (b - a) * t)
        tube("rod", [at(0), at(.02), at(.06), at(.9), at(1)], [.004, .009, .0125, .0125, .0125], rod, 20)
        for t0, t1, r in ((.70, .73, .030), (.73, .86, .023), (.86, .90, .036)):
            tube("sleeve", [at(t0), at(t0 + .004), at(t1 - .004), at(t1)], [r * .8, r, r, r * .8], br, 28)
        tube("cup", [at(.90), at(.905), at(.96), at(1.02), at(1.30)], [.05, .088, .098, .098, .098], br, 48)
        tape = metal("tape", (190, 184, 166), .8, scratch=.1, grime=.5, paint=(206, 198, 176), bump=.1, scale=5)
        tube("tape", [at(.765), at(.767), at(.825), at(.827)], [.0245, .0262, .0262, .0245], tape, 28)
        shoot("safe_needle.png", SPP, clear=True)
