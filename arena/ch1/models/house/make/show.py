"""Pictures of finished models, read from the FBX like the game reads them, with a man of 5 studs beside them.
python show.py out.png Name Name .. [--cols 4] [--size 420x340] [--yaw 28] [--pitch 12] [--zoom 1] [--noman] [--open 1] [--back 1] [--spp 16] [--at x,y,z] [--dist 8] [--group name]
--open 1 = doors open, --back 1 = faces seen from behind are red, --at and --dist = close look at one point"""
import bpy, sys, os, json, math, argparse
import numpy as np
from paths import OUT, WORK
sys.path.insert(0, os.path.join(OUT, '../../tools')); import meshes
from mathutils import Vector, Matrix
from PIL import Image, ImageDraw, ImageFont
B = lambda a: np.stack([a[..., 0], -a[..., 2], a[..., 1]], -1)
lin = lambda c: tuple((v / 255 / 12.92 if v / 255 <= .04045 else ((v / 255 + .055) / 1.055) ** 2.4) for v in c)
def mesh(name, p, n=None, u=None):
    me = bpy.data.meshes.new(name); t = len(p); me.vertices.add(t * 3); me.vertices.foreach_set('co', B(p).astype(np.float32).ravel()); me.loops.add(t * 3); me.loops.foreach_set('vertex_index', np.arange(t * 3, dtype=np.int32)); me.polygons.add(t); me.polygons.foreach_set('loop_start', np.arange(0, t * 3, 3, dtype=np.int32)); me.update(calc_edges=True)
    if u is not None: q = me.uv_layers.new(name='UVMap'); q.data.foreach_set('uv', np.stack([u[..., 0], 1 - u[..., 1]], -1).astype(np.float32).ravel())
    if n is not None: me.polygons.foreach_set('use_smooth', [True] * t); me.normals_split_custom_set(B(n).reshape(-1, 3).tolist())
    o = bpy.data.objects.new(name, me); bpy.context.scene.collection.objects.link(o); return o
def mat(h, sets, back=False):
    key = json.dumps({k: h[k] for k in ('set', 'color', 'material', 'transparency', 'alpha') if k in h}) + str(back); m = bpy.data.materials.get(key[:60])
    if m: return m
    m = bpy.data.materials.new(key[:60]); m.use_nodes = True; nt = m.node_tree; b = nt.nodes['Principled BSDF']; L = nt.links.new; s = h.get('set')
    if s:
        t = sets[s]
        def im(k): n = nt.nodes.new('ShaderNodeTexImage'); n.image = bpy.data.images.load(f'{OUT}/{t[k]}', check_existing=True); n.image.colorspace_settings.name = 'sRGB' if k == 'C' else 'Non-Color'; return n
        c = im('C'); L(c.outputs[0], b.inputs['Base Color'])
        if h.get('color'): x = nt.nodes.new('ShaderNodeMix'); x.data_type = 'RGBA'; x.blend_type = 'MULTIPLY'; x.inputs[0].default_value = 1; x.inputs[7].default_value = (*lin(h['color']), 1); L(c.outputs[0], x.inputs[6]); L(x.outputs[2], b.inputs['Base Color'])
        if h.get('alpha'): L(c.outputs[1], b.inputs['Alpha'])
        if 'R' in t: L(im('R').outputs[0], b.inputs['Roughness'])
        if 'M' in t: L(im('M').outputs[0], b.inputs['Metallic'])
        if 'N' in t: n = nt.nodes.new('ShaderNodeNormalMap'); L(im('N').outputs[0], n.inputs[1]); L(n.outputs[0], b.inputs['Normal'])
    else:
        c = lin(h.get('color', (150, 150, 150))); b.inputs['Base Color'].default_value = (*c, 1); b.inputs['Roughness'].default_value = h.get('roughness', .15 if h.get('material') == 'Glass' else .5)
        if h.get('material') == 'Neon': b.inputs['Emission Color'].default_value = (*c, 1); b.inputs['Emission Strength'].default_value = 3
        if h.get('transparency'): b.inputs['Alpha'].default_value = 1 - h['transparency'] * .9
    if back: g = nt.nodes.new('ShaderNodeNewGeometry'); e = nt.nodes.new('ShaderNodeEmission'); e.inputs[0].default_value = (1, 0, 0, 1); e.inputs[1].default_value = 3; x = nt.nodes.new('ShaderNodeMixShader'); L(g.outputs['Backfacing'], x.inputs[0]); L(b.outputs[0], x.inputs[1]); L(e.outputs[0], x.inputs[2]); L(x.outputs[0], nt.nodes['Material Output'].inputs[0])
    return m
def cube(at, size, col):
    c = np.array([[x, y, z] for x in (-.5, .5) for y in (-.5, .5) for z in (-.5, .5)]) * size + np.array(at); f = [(0, 1, 3), (0, 3, 2), (4, 6, 7), (4, 7, 5), (0, 4, 5), (0, 5, 1), (2, 3, 7), (2, 7, 6), (0, 2, 6), (0, 6, 4), (1, 5, 7), (1, 7, 3)]; o = mesh('man', np.array([[c[i] for i in q] for q in f])); o.data.materials.append(mat({'color': col}, {})); return o
def man(x, z=0):
    s, d, l = (196, 158, 128), (70, 74, 80), (52, 54, 62); return [cube((x, 3, z), (2, 2, 1), d), cube((x - 1.5, 3, z), (.98, 2, .98), s), cube((x + 1.5, 3, z), (.98, 2, .98), s), cube((x - .5, 1, z), (.98, 2, .98), l), cube((x + .5, 1, z), (.98, 2, .98), l), cube((x, 4.55, z), (1.1, 1.0, 1.1), s)]
def scene(back=False):
    bpy.ops.wm.read_factory_settings(use_empty=True); S = bpy.context.scene; S.render.engine = 'CYCLES'; S.render.threads_mode = 'FIXED'; S.render.threads = 3; S.cycles.use_denoising = True; S.view_settings.view_transform = 'Standard'; S.cycles.max_bounces = 5; S.render.image_settings.file_format = 'PNG'
    w = bpy.data.worlds.new('w'); S.world = w; w.use_nodes = True; w.node_tree.nodes['Background'].inputs[0].default_value = (.62, .70, .82, 1); w.node_tree.nodes['Background'].inputs[1].default_value = .55
    for e, d, c in ((3.0, (-.55, -.75, .95), (1, .93, .82)), (1.0, (.9, -.35, .5), (.8, .88, 1))): l = bpy.data.lights.new('s', 'SUN'); l.energy = e; l.angle = .12; l.color = c; o = bpy.data.objects.new('s', l); S.collection.objects.link(o); o.rotation_euler = Vector(d).to_track_quat('Z', 'Y').to_euler()
    bpy.ops.mesh.primitive_plane_add(size=600); g = bpy.context.object; g.data.materials.append(mat({'color': (112, 114, 118), 'roughness': .8}, {})); c = bpy.data.cameras.new('c'); c.lens = 58; o = bpy.data.objects.new('c', c); S.collection.objects.link(o); S.camera = o; return S, g, o
def load(e, d, a, dx=0, dz=0):
    got = []; pts = []
    for q in meshes.read_fbx(f"{OUT}/{e['file']}"):
        h = e['meshes'][q['name']]; p = q['pos']; n = q['nrm']; lo, hi = p.reshape(-1, 3).min(0), p.reshape(-1, 3).max(0)
        assert np.abs((lo + hi) / 2 - h['offset']).max() < .01 and np.abs(hi - lo - h['size']).max() < .01, (e['name'], q['name'], 'place or size is wrong', (lo + hi) / 2, h['offset'], hi - lo, h['size'])
        if a.open:
            for k in e.get('hinges', []):
                if q['name'] in (k['mesh'], *k.get('with', [])):
                    if k['kind'] == 'slide': p = p + np.array(k['axis']) * k['open'][1] * a.open
                    else: R = np.array(Matrix.Rotation(math.radians(k['open'][1] * a.open), 3, Vector(k['axis']))); p = (p - k['at']) @ R.T + k['at']; n = n @ R.T
        o = mesh(q['name'], p + np.array([dx, 0, dz]), n, q['uv']); o.data.materials.append(mat(h, d['sets'], bool(a.back))); got.append(o); pts.append((p + np.array([dx, 0, dz])).reshape(-1, 3))
    return got, np.concatenate(pts)
def aim(cam, pts, W, H, yaw, pitch, zoom, at=None, dist=None):
    y, p = math.radians(yaw), math.radians(pitch); d = np.array([math.sin(y) * math.cos(p), math.sin(p), math.cos(y) * math.cos(p)]); f = -d; r = np.cross(f, [0, 1, 0]); r /= np.linalg.norm(r); u = np.cross(r, f); tx = 18 / cam.data.lens; ty = tx * H / W
    if at is not None: c = np.array(at); D = dist
    else:
        c = (pts.min(0) + pts.max(0)) / 2
        for _ in range(3): # move the middle until the picture is filled evenly
            q = pts - c; X, Y, Z = q @ r, q @ u, q @ f; D = max((np.abs(X) / tx - Z).max(), (np.abs(Y) / ty - Z).max()) * 1.06; sx = X / (D + Z); sy = Y / (D + Z); c = c + r * (sx.max() + sx.min()) / 2 * D + u * (sy.max() + sy.min()) / 2 * D
        D /= zoom
    e = c + d * D; cam.location = B(e); cam.rotation_euler = (Vector(B(c)) - Vector(B(e))).to_track_quat('-Z', 'Y').to_euler(); cam.data.clip_end = 2000; cam.data.clip_start = .05
def font(s):
    try: return ImageFont.truetype('/usr/share/fonts/truetype/dejavu/DejaVuSans.ttf', s)
    except OSError: return ImageFont.load_default()
if __name__ == '__main__':
    q = argparse.ArgumentParser(); q.add_argument('out'); q.add_argument('names', nargs='*'); q.add_argument('--cols', type=int, default=4); q.add_argument('--size', default='420x340'); q.add_argument('--yaw', type=float, default=28); q.add_argument('--pitch', type=float, default=12); q.add_argument('--zoom', type=float, default=1); q.add_argument('--noman', action='store_true'); q.add_argument('--open', type=float, default=0); q.add_argument('--back', type=int, default=0); q.add_argument('--spp', type=int, default=14); q.add_argument('--at'); q.add_argument('--dist', type=float); q.add_argument('--group'); a = q.parse_args()
    d = json.load(open(OUT + '/models.json')); E = {e['name']: e for e in d['models']}; names = a.names or [e['name'] for e in d['models'] if not a.group or e['group'] == a.group]; W, H = map(int, a.size.split('x')); T = []; tmp = f'{WORK}/tmp/tile_{os.getpid()}.png'; os.makedirs(WORK + '/tmp', exist_ok=True)
    for n in names:
        yaw = a.yaw
        if ':' in n: n, y = n.split(':'); yaw = float(y)
        S, g, cam = scene(); e = E[n]; obs, pts = load(e, d, a); low = pts[:, 1].min(); g.location.z = low if low < -.02 else 0
        if not a.noman: x = pts[:, 0].min() - 2.6; man(x, pts[:, 2].max() - .5 if e['size'][2] < 8 else 0); pts = np.concatenate([pts, [[x - 2, 0, 0], [x - 2, 5.05, 0]]])
        S.cycles.samples = a.spp; S.render.resolution_x = W; S.render.resolution_y = H; S.render.filepath = tmp; aim(cam, pts, W, H, yaw, a.pitch, a.zoom, [float(v) for v in a.at.split(',')] if a.at else None, a.dist); bpy.ops.render.render(write_still=True); im = Image.open(tmp).convert('RGB'); im.load(); D = ImageDraw.Draw(im); D.text((6, 4), n, fill=(255, 255, 255), font=font(13), stroke_width=2, stroke_fill=(0, 0, 0)); D.text((6, H - 17), '%s   %d tris' % (' x '.join('%.1f' % v for v in e['size']), e['triangles']), fill=(255, 236, 150), font=font(11), stroke_width=2, stroke_fill=(0, 0, 0)); T.append(im); print(n, flush=True)
    c = min(a.cols, len(T)); sh = Image.new('RGB', (c * W, -(-len(T) // c) * H), (60, 60, 62))
    for i, im in enumerate(T): sh.paste(im, ((i % c) * W, (i // c) * H))
    sh.save(a.out, quality=88); os.path.exists(tmp) and os.remove(tmp); print(a.out, sh.size)
