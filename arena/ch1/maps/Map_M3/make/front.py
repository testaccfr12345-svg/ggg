"""Runs in Blender: day windows, shutters, doors and trims of Map_M3 as ONE sheet (M3_Front C N R, 1024, 56 px per stud) and as flat meshes with real depth (M3_Front.fbx).
python front.py OUT_FOLDER [pic|fbx|both]. Everything is modelled here (boxes, slats, bars), looked at from the front, no source pictures.
A unit = 1 stud. In the sheet: x right, y up, z = out of the wall."""
import bpy, math, random, sys, logging
from pathlib import Path
logging.disable(logging.CRITICAL)
OUT, WHAT = sys.argv[1], (sys.argv[2:] or ['both'])[0]
PX, SIZE = 56, 1024; W = SIZE / PX
R = random.Random(23)
bpy.ops.wm.read_factory_settings(use_empty=True); sc = bpy.context.scene
MATS, BOXES, ITEMS = {}, {}, {}

# ---------------------------------------------------------------- paint: colour, colour under it, how much is gone, dirt, roughness, wood grain
P = dict(jamb=((196, 191, 180), (150, 144, 134), .30, .5, .85, 0), sill=((168, 164, 156), (130, 126, 120), .35, .7, .88, 0), blue=((134, 148, 155), (158, 154, 146), .50, .5, .7, 1), brown=((122, 101, 84), (160, 146, 128), .5, .5, .72, 1), sand=((170, 158, 140), (138, 124, 108), .5, .5, .75, 1),
         steel=((118, 128, 134), (112, 84, 70), .34, .6, .55, 0), roller=((158, 163, 164), (118, 90, 74), .30, .8, .5, 0), iron=((62, 66, 70), (108, 82, 68), .34, .3, .6, 0), alu=((160, 164, 166), (130, 130, 130), .2, .4, .4, 0), glass=((44, 52, 60), (70, 78, 84), .12, .7, .16, 0),
         glass2=((74, 86, 94), (100, 108, 112), .2, .6, .2, 0), dark=((26, 28, 32), (26, 28, 32), 0, 0, .9, 0), cloth=((186, 184, 178), (160, 158, 152), .2, .3, .95, 0), card=((156, 134, 106), (130, 110, 88), .3, .5, .95, 0), tape=((176, 166, 138), (150, 140, 116), .3, .2, .5, 0),
         cement=((156, 151, 143), (128, 123, 116), .4, .7, .92, 0), clay=((160, 137, 123), (146, 124, 112), .4, .5, .92, 0), clay2=((143, 121, 110), (160, 138, 125), .4, .5, .92, 0), clay3=((172, 150, 136), (150, 128, 116), .4, .5, .92, 0), box=((150, 154, 154), (112, 88, 74), .25, .6, .5, 0), white=((204, 201, 194), (150, 146, 138), .3, .4, .6, 0))
lin = lambda c: tuple((v / 255 / 12.92 if v / 255 <= .04045 else ((v / 255 + .055) / 1.055) ** 2.4) for v in c) + (1,)


def material(name):
    if name in MATS: return MATS[name]
    a, b, gone, dirt, rough, grain = P[name]; m = bpy.data.materials.new(name); m.use_nodes = True; t = m.node_tree; N, L = t.nodes, t.links; N.clear()
    def nd(k, **p):
        n = N.new(k)
        for q, v in p.items(): setattr(n, q, v)
        return n
    def math_(op, x, y=None, clamp=False):
        n = nd('ShaderNodeMath', operation=op, use_clamp=clamp)
        for i, v in enumerate((x, y)):
            if v is None: continue
            if isinstance(v, (int, float)): n.inputs[i].default_value = v
            else: L.new(v, n.inputs[i])
        return n.outputs[0]
    def ramp(x, lo, hi):
        n = nd('ShaderNodeMapRange', interpolation_type='SMOOTHSTEP'); L.new(x, n.inputs[0]); n.inputs[1].default_value, n.inputs[2].default_value = lo, hi; return n.outputs[0]
    pos = nd('ShaderNodeNewGeometry')
    def noise(sx, sy, det=6, off=0):
        mp = nd('ShaderNodeMapping'); L.new(pos.outputs['Position'], mp.inputs[0]); mp.inputs['Scale'].default_value = (sx, sy, 1); mp.inputs['Location'].default_value = (off, off * 1.7, 0); n = nd('ShaderNodeTexNoise'); n.inputs['Detail'].default_value = det; n.inputs['Scale'].default_value = 1; L.new(mp.outputs[0], n.inputs['Vector']); return n.outputs[0]
    def mix(f, x, y, mode='MIX'):
        n = nd('ShaderNodeMix', data_type='RGBA', blend_type=mode); 
        if isinstance(f, (int, float)): n.inputs[0].default_value = f
        else: L.new(f, n.inputs[0])
        for i, v in ((6, x), (7, y)):
            if isinstance(v, tuple): n.inputs[i].default_value = v
            else: L.new(v, n.inputs[i])
        return n.outputs[2]
    bev = nd('ShaderNodeBevel', samples=6); bev.inputs[0].default_value = .035; dot = nd('ShaderNodeVectorMath', operation='DOT_PRODUCT'); L.new(bev.outputs[0], dot.inputs[0]); L.new(pos.outputs['Normal'], dot.inputs[1]); edge = ramp(math_('SUBTRACT', 1, dot.outputs['Value']), .02, .22)
    ao = nd('ShaderNodeAmbientOcclusion', samples=12); ao.inputs['Distance'].default_value = .55
    patch = noise(1.1, .55 if grain else .9, 8, 3); fine = noise(26, 2.2 if grain else 24, 4, 9)
    wear = math_('MULTIPLY', ramp(math_('ADD', math_('ADD', patch, math_('MULTIPLY', fine, .35)), math_('MULTIPLY', edge, .22)), .98 - gone * .42, 1.06 - gone * .42), 1 if gone else 0)
    c = mix(ramp(noise(.5, .5, 3, 21), .3, .7), tuple(v * .9 for v in lin(a)[:3]) + (1,), tuple(min(v * 1.08, 1) for v in lin(a)[:3]) + (1,)); c = mix(math_('MULTIPLY', ramp(fine, .3, .7), .16 + .2 * grain), c, tuple(v * .72 for v in lin(a)[:3]) + (1,)); c = mix(wear, c, lin(b))
    streak = math_('MULTIPLY', ramp(noise(5.5, .22, 5, 13), .5, .78), dirt * .42); c = mix(streak, c, lin((84, 78, 70)))
    shade = ramp(ao.outputs['AO'], .0, .85); c = mix(math_('MULTIPLY', math_('SUBTRACT', 1, shade), .72), c, lin((30, 30, 32)))
    nn = nd('ShaderNodeVectorMath', operation='MULTIPLY_ADD'); L.new(bev.outputs[0], nn.inputs[0]); nn.inputs[1].default_value = (.5, .5, .5); nn.inputs[2].default_value = (.5, .5, .5)
    rr = math_('ADD', math_('MULTIPLY', wear, .2), math_('ADD', rough, math_('MULTIPLY', streak, .3)), True)
    e = nd('ShaderNodeEmission'); o = nd('ShaderNodeOutputMaterial'); L.new(e.outputs[0], o.inputs[0]); MATS[name] = (m, e, dict(C=c, N=nn.outputs[0], R=rr)); return MATS[name]


# ---------------------------------------------------------------- shapes for the picture
def box(x0, x1, y0, y1, z0, z1, mat, rx=0, rz=0):
    BOXES.setdefault(mat, []).append(((x0 + x1) / 2, (y0 + y1) / 2, (z0 + z1) / 2, x1 - x0, y1 - y0, z1 - z0, rx, rz))


def flush():
    F = [(0, 1, 3, 2), (4, 6, 7, 5), (0, 4, 5, 1), (2, 3, 7, 6), (0, 2, 6, 4), (1, 5, 7, 3)]
    for mat, L in BOXES.items():
        v, f = [], []
        for cx, cy, cz, a, b, c, rx, rz in L:
            k = len(v)
            for i in range(8):
                x, y, z = ((i >> 2 & 1) - .5) * a, ((i >> 1 & 1) - .5) * b, ((i & 1) - .5) * c
                y, z = y * math.cos(rx) - z * math.sin(rx), y * math.sin(rx) + z * math.cos(rx); x, y = x * math.cos(rz) - y * math.sin(rz), x * math.sin(rz) + y * math.cos(rz); v.append((cx + x, cy + y, cz + z))
            f += [tuple(k + i for i in q) for q in F]
        me = bpy.data.meshes.new(mat); me.from_pydata(v, [], f); me.materials.append(material(mat)[0]); o = bpy.data.objects.new(mat, me); sc.collection.objects.link(o); bpy.context.view_layer.objects.active = o; me.validate()
        import bmesh; b = bmesh.new(); b.from_mesh(me); bmesh.ops.recalc_face_normals(b, faces=b.faces); b.to_mesh(me); b.free()
    BOXES.clear()


class Item:
    """one thing of the sheet. at() = picture, plate() = the same surface as mesh: a front with four sides down to the wall"""
    def __init__(s, name, x, y, w, h): s.name, s.x, s.y, s.w, s.h, s.plates = name, x, y, w, h, []; ITEMS[name] = s; box(x, x + w, y, y + h, -.3, -.2, 'dark')
    def b(s, x0, x1, y0, y1, z0, z1, mat, rx=0, rz=0): box(s.x + x0, s.x + x1, s.y + y0, s.y + y1, z0, z1, mat, rx, rz)
    def plate(s, x0, x1, y0, y1, z, z0=0.0): s.plates.append((x0, x1, y0, y1, z, z0))
    def frame(s, j=.36, top=.42, foot=.0, z=.24, mat='jamb'):
        """painted surround standing out of the wall, sill below"""
        w, h = s.w, s.h; s.b(0, j, foot, h, -.2, z, mat); s.b(w - j, w, foot, h, -.2, z, mat); s.b(j, w - j, h - top, h, -.2, z, mat); s.plate(0, j, foot, h, z); s.plate(w - j, w, foot, h, z); s.plate(j, w - j, h - top, h, z)
        if foot: s.b(0, w, 0, foot, -.2, z + .22, 'sill'); s.b(.05, w - .05, -.02, foot * .35, -.2, z + .12, 'sill'); s.plate(0, w, 0, foot, z + .2)
        return j, w - j, foot, h - top


def louvres(s, x0, x1, y0, y1, z, mat, n=None, rim=.17, broken=()):
    s.b(x0, x0 + rim, y0, y1, 0, z, mat); s.b(x1 - rim, x1, y0, y1, 0, z, mat); m = (y0 + y1) / 2; s.b(x0 + rim, x1 - rim, y0, y0 + rim * 1.3, 0, z, mat); s.b(x0 + rim, x1 - rim, y1 - rim, y1, 0, z, mat); s.b(x0 + rim, x1 - rim, m - rim * .55, m + rim * .55, 0, z, mat)
    for a, c in ((y0 + rim * 1.3, m - rim * .55), (m + rim * .55, y1 - rim)):
        k = max(3, int((c - a) / .155))
        for i in range(k):
            y = a + (c - a) * (i + .5) / k; q = R.random()
            if (round(a, 2) == round(y0 + rim * 1.3, 2)) and i in broken: continue
            s.b(x0 + rim * .9, x1 - rim * .9, y - .075, y + .075, z * .28, z * .28 + .035, mat, -.62 + R.uniform(-.06, .06), R.uniform(-.012, .012) if q > .1 else .05)


def panes(s, x0, x1, y0, y1, nx, ny, bar, z, mat, glass='glass', back=-.06):
    s.b(x0, x1, y0, y1, back - .02, back, glass)
    for i in range(nx + 1): x = x0 + (x1 - x0) * i / nx; s.b(max(x0, x - bar / 2), min(x1, x + bar / 2), y0, y1, back, z, mat)
    for i in range(ny + 1): y = y0 + (y1 - y0) * i / ny; s.b(x0, x1, max(y0, y - bar / 2), min(y1, y + bar / 2), back, z, mat)


def curtain(s, x0, x1, y0, y1, z=-.055, mat='cloth'):
    x = x0
    while x < x1 - .02: d = R.uniform(.07, .17); s.b(x, min(x1, x + d), y0 + R.uniform(0, .05), y1, z - .02, z + R.uniform(.0, .022), mat, 0, R.uniform(-.01, .01)); x += d


# ===== row of doors
g = .1; y = .1; x = g
s = Item('DoorWood', x, y, 4.4, 7.4); a, b, c, d = s.frame(top=.5); s.plate(a, b, c, d, .05); m = (a + b) / 2
for x0, x1 in ((a, m - .02), (m + .02, b)):
    s.b(x0, x1, 0, d, -.1, 0, 'brown')
    for y0, y1 in ((.35, 1.6), (1.85, 4.3), (4.55, d - .3)): s.b(x0 + .2, x1 - .2, y0, y1, 0, .035, 'brown'); s.b(x0 + .34, x1 - .34, y0 + .14, y1 - .14, .03, .085, 'brown')
    s.b(x0 + .02, x1 - .02, .04, .28, .0, .06, 'iron')
s.b(m - .06, m + .06, 0, d, 0, .09, 'brown'); s.b(m + .14, m + .3, 3.2, 3.62, 0, .12, 'iron'); s.b(m - .32, m - .2, 3.45, 3.62, 0, .15, 'iron'); s.b(0, 4.4, 0, .12, -.1, .3, 'sill')
x += 4.4 + g
s = Item('DoorSteel', x, y, 3.6, 7.2); a, b, c, d = s.frame(top=.4); s.plate(a, b, c, d, .05); s.b(a, b, 0, d, -.1, 0, 'steel')
for y0, y1 in ((.3, 2.0), (2.2, 3.9)):
    s.b(a + .22, b - .22, y0, y1, 0, .05, 'steel'); cx, cy = (a + b) / 2, (y0 + y1) / 2
    for k in (.98, .66, .34): s.b(cx - k * .62, cx + k * .62, cy - k * .62, cy + k * .62, .04, .04 + .05 * (1.3 - k), 'steel', 0, math.pi / 4)
s.b(a + .3, b - .3, 4.2, d - .35, -.02, .02, 'glass2')
for i in range(6): xx = a + .42 + i * (b - a - .84) / 5; s.b(xx - .035, xx + .035, 4.15, d - .3, .02, .09, 'iron')
for yy in (4.8, 5.7): s.b(a + .3, b - .3, yy - .035, yy + .035, .03, .1, 'iron')
s.b(b - .3, b - .1, 3.3, 3.75, 0, .1, 'iron'); s.b(b - .42, b - .1, 3.98, 4.08, 0, .12, 'iron'); s.b(a, b, 0, .1, 0, .06, 'iron')
for yy in (1, 3.4, 5.8): s.b(a, a + .1, yy, yy + .35, 0, .12, 'iron')
x += 3.6 + g
s = Item('DoorBalcony', x, y, 3.8, 7.4); a, b, c, d = s.frame(top=.45); s.plate(a, b, c, d, .1); m = (a + b) / 2
louvres(s, a, m - .015, .06, d, .1, 'blue', broken=(7,)); louvres(s, m + .015, b, .06, d, .1, 'blue'); s.b(m - .05, m + .05, .06, d, .05, .13, 'blue'); s.b(m - .05, m + .03, 2.5, 4.4, .1, .16, 'iron'); s.b(0, 3.8, 0, .08, -.1, .3, 'sill')
x += 3.8 + g
s = Item('Roller', x, y, 5.8, 7.3); a, b, c, d = s.frame(j=.32, top=.75, mat='cement'); s.plate(a, b, c, d, .06); s.b(a, b, 0, d, -.1, -.05, 'roller'); n = int(d / .19)
for i in range(1, n + 1): yy = d * i / (n + 1); s.b(a, b, yy - .066, yy + .066, -.06, .03, 'roller', -.3)
s.b(a, b, .0, .26, -.05, .09, 'roller'); s.b((a + b) / 2 - .5, (a + b) / 2 + .5, .1, .17, .08, .16, 'iron'); s.b(a, a + .1, 0, d, -.05, .1, 'iron'); s.b(b - .1, b, 0, d, -.05, .1, 'iron')
for xx in (a + .3, b - .55): s.b(xx, xx + .25, .28, .6, .02, .12, 'iron')
# ===== row of windows
y = 7.75; x = g
s = Item('WinShut', x, y, 3.6, 4.9); a, b, c, d = s.frame(foot=.3); s.plate(a, b, c, d, .1); m = (a + b) / 2; louvres(s, a, m - .015, c, d, .1, 'blue'); louvres(s, m + .015, b, c, d, .1, 'blue', broken=(2, 3)); s.b(m - .22, m + .22, 2.4, 2.5, .1, .15, 'iron')
x += 3.6 + g
s = Item('WinOpen', x, y, 5.6, 4.9); j0, j1 = 1.3, 4.3
s.b(j0, j0 + .3, .3, 4.9, -.2, .24, 'jamb'); s.b(j1 - .3, j1, .3, 4.9, -.2, .24, 'jamb'); s.b(j0 + .3, j1 - .3, 4.5, 4.9, -.2, .24, 'jamb'); s.b(j0 - .1, j1 + .1, 0, .3, -.2, .44, 'sill'); s.plate(j0, j0 + .3, .3, 4.9, .24); s.plate(j1 - .3, j1, .3, 4.9, .24); s.plate(j0 + .3, j1 - .3, 4.5, 4.9, .24); s.plate(j0 - .1, j1 + .1, 0, .3, .44)
a, b, c, d = j0 + .3, j1 - .3, .3, 4.5; m = (a + b) / 2; s.plate(a, b, c, d, .03); panes(s, a, m, c, d, 1, 3, .13, .04, 'brown'); panes(s, m, b, c, d, 1, 3, .13, .04, 'brown'); curtain(s, a + .08, a + .75, c + .1, d - .1); curtain(s, b - .38, b - .08, c + .1, d - .1)
for x0, x1 in ((.02, 1.24), (4.36, 5.58)): louvres(s, x0, x1, .36, 4.56, .1, 'brown'); s.plate(x0, x1, .36, 4.56, .13)
x += 5.6 + g
s = Item('WinGrille', x, y, 3.7, 4.7); a, b, c, d = s.frame(foot=.26); s.plate(a, b, c, d, .03); m = (a + b) / 2; panes(s, a, b, c, d, 2, 1, .12, .02, 'alu', 'glass2'); curtain(s, a + .1, m - .1, c + .1, d - .1); s.b(m + .06, b - .06, c + 1.1, c + 2.0, -.05, -.03, 'cloth')
for i in range(9): xx = a + .08 + i * (b - a - .16) / 8; s.b(xx - .03, xx + .03, c, d, .1, .15, 'iron')
for yy in (c + .5, (c + d) / 2, d - .5): s.b(a, b, yy - .035, yy + .035, .13, .18, 'iron')
for i in range(4): xx = a + .08 + (i * 2 + 1) * (b - a - .16) / 8; s.b(xx - .16, xx + .16, (c + d) / 2 + .35, (c + d) / 2 + .67, .14, .16, 'iron', 0, math.pi / 4); s.b(xx - .1, xx + .1, (c + d) / 2 + .41, (c + d) / 2 + .61, .16, .17, 'glass2', 0, math.pi / 4)
x += 3.7 + g
s = Item('WinWood', x, y, 3.3, 4.8); a, b, c, d = s.frame(j=.3, foot=.28); s.plate(a, b, c, d, .03); m = (a + b) / 2; panes(s, a, m, c, d, 1, 3, .15, .04, 'sand'); panes(s, m, b, c, d, 1, 3, .15, .04, 'sand'); h = (d - c) / 3
s.b(m + .08, b - .08, c + h + .08, c + 2 * h - .08, -.055, -.03, 'card'); s.b(m + .1, b - .1, c + 1.42 * h, c + 1.5 * h, -.03, -.02, 'tape', 0, .08); s.b(a + .1, m - .1, c + .5 * h, c + .55 * h, -.05, -.045, 'tape', 0, .5); curtain(s, a + .08, m - .08, c + 2 * h + .08, d - .08)
x += 3.3 + g; q = x
s = Item('WinBath', x, y, 1.6, 2.2); a, b, c, d = s.frame(j=.2, top=.22, foot=.2, z=.16); s.plate(a, b, c, d, .03); s.b(a, b, c, d, -.12, -.1, 'dark')
for i in range(6): yy = c + .1 + (d - c - .2) * (i + .5) / 6; s.b(a + .05, b - .05, yy - .15, yy + .15, -.03, -.01, 'glass2' if i != 3 else 'card', -.55)
s = Item('Meter', x, y + 2.35, 1.6, 2.5); s.b(0, 1.6, 0, 2.5, -.2, -.02, 'jamb'); s.b(.2, 1.4, .45, 2.05, -.02, .3, 'box'); s.b(.32, 1.28, .95, 1.9, .3, .34, 'box'); s.b(.45, 1.15, 1.2, 1.75, .33, .36, 'glass'); s.b(.72, .88, 2.05, 2.5, 0, .14, 'box'); s.b(.3, .42, 0, .45, 0, .12, 'box'); s.b(.95, 1.2, .6, .8, .3, .37, 'iron'); s.plate(.2, 1.4, .45, 2.05, .32); s.plate(.72, .88, 2.05, 2.5, .14); s.plate(.3, .42, 0, .45, .12)
# ===== row of low things
y = 12.75; x = g
s = Item('WinSteel', x, y, 5.6, 3.0); a, b, c, d = s.frame(j=.25, top=.25, foot=.24, z=.18, mat='cement'); s.plate(a, b, c, d, .03); panes(s, a, b, c, d, 5, 2, .09, .03, 'iron', 'glass2'); w1 = (b - a) / 5; s.b(a + w1 + .05, a + 2 * w1 - .05, (c + d) / 2 + .05, d - .05, -.058, -.04, 'card'); s.b(a + 3 * w1 + .05, a + 4 * w1 - .05, c + .05, (c + d) / 2 - .05, -.058, -.05, 'dark'); s.b(a + 2 * w1 + .02, a + 3 * w1 - .02, (c + d) / 2 + .02, d - .02, .0, .08, 'iron', .0); s.b(a + 2 * w1 + .1, a + 3 * w1 - .1, (c + d) / 2 + .1, d - .1, .06, .09, 'glass')
x += 5.6 + g
s = Item('Celosia', x, y, 3.0, 3.0); s.b(0, 3, 0, 3, -.42, -.4, 'dark'); s.plate(0, 3, 0, 3, .06); t = 1.0
for i in range(3):
    for j in range(3):
        cx, cy = (i + .5) * t, (j + .5) * t; k = 'cement'
        for u, v, l, h in ((-.46, 0, .08, 1.0), (.46, 0, .08, 1.0), (0, -.46, 1.0, .08), (0, .46, 1.0, .08)): s.b(cx + u - l / 2, cx + u + l / 2, cy + v - h / 2, cy + v + h / 2, -.4, .02 + R.uniform(-.01, .015), k)
        for n in range(4):  # four bars from side to side: the old star pattern of the stair walls
            f = n * math.pi / 2 + math.pi / 4; px, py = cx + math.cos(f) * .33, cy + math.sin(f) * .33; s.b(px - .035, px + .035, py - .31, py + .31, -.4, R.uniform(-.01, .01), k, 0, f)
        s.b(cx - .13, cx + .13, cy - .13, cy + .13, -.4, .0, k, 0, math.pi / 4); s.b(cx - .45, cx + .45, cy - .03, cy + .03, -.4, -.05, k)
x += 3.0 + g
s = Item('WinBricked', x, y, 3.3, 3.0); a, b, c, d = s.frame(j=.3, top=.32, foot=.26); s.plate(a, b, c, d, .02); s.b(a, b, c, d, -.1, -.05, 'cement'); n = 6; h = (d - c) / n
for j in range(n):
    xx = a - (.5 if j % 2 else .0)
    while xx < b: x0, x1 = max(a, xx + .03), min(b, xx + .95); (x1 - x0 > .1) and s.b(x0, x1, c + j * h + .03, c + (j + 1) * h - .03, -.05, R.uniform(-.015, .02), R.choice(('clay', 'clay2', 'clay3')), 0, R.uniform(-.012, .012)); xx += .98
x += 3.3 + g
s = Item('WinSmall', x, y, 3.0, 3.0); a, b, c, d = s.frame(j=.28, top=.3, foot=.26); s.plate(a, b, c, d, .1); m = (a + b) / 2; louvres(s, a, m - .015, c, d, .1, 'sand', broken=(1,)); louvres(s, m + .015, b, c, d, .1, 'sand')
x += 3.0 + g
s = Item('Hatch', x, y, 2.4, 3.0); s.b(0, 2.4, 0, 3, -.2, .1, 'cement'); s.plate(0, 2.4, 0, 3, .1)
for i in range(5): s.b(.22 + i * .4, .6 + i * .4, .2, 2.8, .08, .16 + R.uniform(-.01, .015), 'brown')
for yy in (.6, 2.3): s.b(.2, 2.2, yy, yy + .28, .16, .24, 'brown'); s.b(1.7, 2.3, yy + .09, yy + .18, .24, .28, 'iron')
# ===== trims, full width
def trim(name, y, h, rows, mat):
    s = Item(name, 0, y, W, h)
    for y0, y1, z in rows: s.b(-.2, W + .2, y0, y1, -.3, z, mat); s.plate(0, W / 2, y0, y1, z)
trim('Cornice', 15.95, 1.2, ((0, .22, .16), (.22, .5, .3), (.5, .62, .24), (.62, 1.0, .55), (1.0, 1.2, .68)), 'jamb')
trim('Band', 17.3, .9, ((0, .2, .14), (.2, .7, .22), (.7, .9, .32)), 'sill')


# ---------------------------------------------------------------- the picture
def render():
    flush(); cam = bpy.data.cameras.new('c'); cam.type = 'ORTHO'; cam.ortho_scale = W; o = bpy.data.objects.new('c', cam); o.location = (W / 2, W / 2, 20); sc.collection.objects.link(o); sc.camera = o
    w = bpy.data.worlds.new('w'); sc.world = w; sc.render.engine = 'CYCLES'; cy = sc.cycles; cy.device = 'CPU'; cy.samples = 24; cy.use_denoising = False; cy.max_bounces = 0; sc.render.threads_mode = 'FIXED'; sc.render.threads = 3; sc.render.resolution_x = sc.render.resolution_y = SIZE; sc.render.film_transparent = False; cy.pixel_filter_type = 'BOX' if hasattr(cy, 'pixel_filter_type') else cy.pixel_filter_type
    im = sc.render.image_settings; im.file_format = 'PNG'; im.color_mode = 'RGB'; im.color_depth = '8'; sc.view_settings.look = 'None'
    for k in 'CNR':
        sc.view_settings.view_transform = 'Standard' if k == 'C' else 'Raw'
        for m, e, out in MATS.values():
            t = m.node_tree; t.links.new(out[k], e.inputs[0])
        sc.render.filepath = f'{OUT}/M3_Front_{k}.png'; bpy.ops.render.render(write_still=True)


# ---------------------------------------------------------------- the meshes: pivot = lower edge, middle, on the wall; the front looks along +z of Roblox
def export():
    for o in list(bpy.data.objects): bpy.data.objects.remove(o)
    made = []
    for s in ITEMS.values():
        v, f, uv = [], [], []; w = s.w if s.name not in ('Cornice', 'Band') else W / 2; e = .06
        def quad(p, t):
            k = len(v); v.extend(p); f.append((k, k + 1, k + 2, k + 3)); uv.extend(((s.x + a) / W, (s.y + b) / W) for a, b in t)
        for x0, x1, y0, y1, z, z0 in s.plates:
            quad([(x0, y0, z), (x1, y0, z), (x1, y1, z), (x0, y1, z)], [(x0, y0), (x1, y0), (x1, y1), (x0, y1)])
            quad([(x0, y0, z0), (x0, y0, z), (x0, y1, z), (x0, y1, z0)], [(x0 + .02, y0), (x0 + e, y0), (x0 + e, y1), (x0 + .02, y1)]); quad([(x1, y0, z), (x1, y0, z0), (x1, y1, z0), (x1, y1, z)], [(x1 - e, y0), (x1 - .02, y0), (x1 - .02, y1), (x1 - e, y1)])
            quad([(x0, y1, z), (x1, y1, z), (x1, y1, z0), (x0, y1, z0)], [(x0, y1 - e), (x1, y1 - e), (x1, y1 - .02), (x0, y1 - .02)]); quad([(x0, y0, z0), (x1, y0, z0), (x1, y0, z), (x0, y0, z)], [(x0, y0 + .02), (x1, y0 + .02), (x1, y0 + e), (x0, y0 + e)])
        # Roblox (x, y, z) = Blender (-x, z, y); the front is +z there and x runs to the left when you look at it from the front, so x is turned
        q = [(-(a - w / 2), c, b) for a, b, c in v]; me = bpy.data.meshes.new(s.name); lo = [min(p[i] for p in q) for i in range(3)]; hi = [max(p[i] for p in q) for i in range(3)]; mid = [(i + j) / 2 for i, j in zip(lo, hi)]
        me.from_pydata([tuple(p[i] - mid[i] for i in range(3)) for p in q], [], f); u = me.uv_layers.new(name='UVMap'); u.data.foreach_set('uv', [n for p in uv for n in p]); me.update(); me.materials.append(bpy.data.materials.new('M_' + s.name)); o = bpy.data.objects.new(s.name, me); o.location = mid; sc.collection.objects.link(o); made.append(o)
    for o in made: o.select_set(True)
    bpy.context.view_layer.objects.active = made[0]
    bpy.ops.export_scene.fbx(filepath=f'{OUT}/M3_Front.fbx', use_selection=True, apply_unit_scale=True, global_scale=1.0, object_types={'MESH'}, mesh_smooth_type='FACE', use_tspace=False, add_leaf_bones=False, bake_anim=False, path_mode='STRIP')
    print('meshes', len(made), 'triangles', sum(len(o.data.polygons) * 2 for o in made))


if WHAT in ('pic', 'both'): render()
export()
