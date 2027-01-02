import sys, json, math, os
import bpy
import numpy as np
from mathutils import Matrix

D = '/tmp/claude-0/s/616169558719/scratchpad/bl/'
args = json.load(open(sys.argv[1]))
frames = args['frames']
outdir = args['out']
W, H = args.get('res', [480, 270])
os.makedirs(outdir, exist_ok=True)

bpy.ops.wm.read_factory_settings(use_empty=True)
sc = bpy.context.scene
sc.render.engine = 'CYCLES'
sc.cycles.device = 'CPU'
sc.cycles.samples = args.get('samples', 6)
sc.cycles.use_denoising = False
sc.cycles.max_bounces = 1
sc.render.resolution_x, sc.render.resolution_y = W, H
sc.render.film_transparent = False
sc.render.image_settings.file_format = 'PNG'
world = bpy.data.worlds.new('w')
world.use_nodes = True
world.node_tree.nodes['Background'].inputs[0].default_value = (0.45, 0.45, 0.47, 1)
world.node_tree.nodes['Background'].inputs[1].default_value = 0.9
sc.world = world
sun = bpy.data.lights.new('sun', 'SUN')
sun.energy = 3.0
so = bpy.data.objects.new('sun', sun)
sc.collection.objects.link(so)
from mathutils import Euler
so.rotation_euler = Euler((math.radians(-50), math.radians(25), 0))
MATS = {}
def material(color):
    key = tuple(round(c, 3) for c in color)
    if key in MATS: return MATS[key]
    m = bpy.data.materials.new('m%d' % len(MATS))
    m.use_nodes = True
    b = m.node_tree.nodes['Principled BSDF']
    b.inputs['Base Color'].default_value = (color[0] ** 2.2, color[1] ** 2.2, color[2] ** 2.2, 1)
    b.inputs['Roughness'].default_value = 0.6
    MATS[key] = m
    return m

cam_data = bpy.data.cameras.new('cam')
cam_data.sensor_fit = 'VERTICAL'
cam_data.angle_y = math.radians(args.get('fov', 80))
cam_data.clip_start = 0.05
cam = bpy.data.objects.new('cam', cam_data)
sc.collection.objects.link(cam)
cam.matrix_world = Matrix.Identity(4)
sc.camera = cam


def load_mesh(mid):
    v, f = open(D + 'meshes/' + mid + '.txt').read().split('|')
    vs = [tuple(map(float, s.split(','))) for s in v.split(';')]
    fs = [tuple(int(i) - 1 for i in s.split(',')) for s in f.split(';')]
    return np.array(vs), fs


def make_obj(name, verts, faces, color):
    me = bpy.data.meshes.new(name)
    me.from_pydata([tuple(x) for x in verts], [], faces)
    me.update()
    ob = bpy.data.objects.new(name, me)
    me.materials.append(material(color))
    sc.collection.objects.link(ob)
    return ob


def box(sx, sy, sz):
    hx, hy, hz = sx / 2, sy / 2, sz / 2
    v = [(-hx, -hy, -hz), (hx, -hy, -hz), (hx, hy, -hz), (-hx, hy, -hz), (-hx, -hy, hz), (hx, -hy, hz), (hx, hy, hz), (-hx, hy, hz)]
    f = [(0, 1, 2, 3), (4, 5, 6, 7), (0, 1, 5, 4), (2, 3, 7, 6), (1, 2, 6, 5), (0, 3, 7, 4)]
    return np.array(v), f


def fit(verts, size):
    mn, mx = verts.min(0), verts.max(0)
    c = (mn + mx) / 2
    ext = np.maximum(mx - mn, 1e-6)
    return (verts - c) / ext * np.array(size)


def mat(m):
    return Matrix([list(r) for r in np.array(m).reshape(4, 4)])


parts = json.load(open(D + 'parts.json'))
objs = {}
gun_children = []
for i, p in enumerate(parts):
    v, f = load_mesh(p['id'])
    if p['mp']:
        v = fit(v, p['s'])
    else:
        v = v * np.array(p['sc']) + np.array(p.get('off', [0, 0, 0]))
    col = p['col']
    o = make_obj('g%d' % i, v, f, col)
    local = np.eye(4)
    t = p['cf']
    local[:3, 3] = t[0:3]
    local[0, :3], local[1, :3], local[2, :3] = t[3:6], t[6:9], t[9:12]
    if p['n'] == 'Mag':
        objs['Mag'] = o
    else:
        gun_children.append((o, local))

bv, bf = box(*args['bolt_size'])
objs['Bolt'] = make_obj('Bolt', bv, bf, (0.16, 0.16, 0.17))

av, af = load_mesh('fonts_leftarm.mesh')
skin = (1.0, 0.8, 0.6)
for n in ['LUp', 'LLo', 'RUp', 'RLo']:
    sz = args['arm_size'][n]
    objs[n] = make_obj(n, fit(av, sz), af, skin)

for idx, fr in enumerate(frames):
    g = np.array(fr['Gun']).reshape(4, 4)
    for o, local in gun_children:
        o.matrix_world = mat(g @ local)
    for n in ['Mag', 'Bolt', 'LUp', 'LLo', 'RUp', 'RLo']:
        if n in fr:
            objs[n].matrix_world = mat(fr[n])
            objs[n].hide_render = False
        else:
            objs[n].hide_render = True
    sc.render.filepath = os.path.join(outdir, 'o_%03d.png' % fr.get('i', idx))
    bpy.ops.render.render(write_still=True)
print('DONE', len(frames))
