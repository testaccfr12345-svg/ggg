# pictures to check the work. python look.py OUT.png NAME[,NAME..] [yaw=25] [pitch=12] [w=900] [h=0] [spp=14] [man] [open] [zoom=1] [at=x,y,z] [night] [raw=Set [clay]] [open [t=0..1]] [row]
#   NAME = finished models (models.json, FBX and pictures, the way the game reads them); raw=Set: the objects of blend/<Set>.blend with their surfaces before baking
from mk import *
A = {}; FL = set(); num = lambda k, d: float(A.get(k, d))


def old(n): return os.environ.get('HIT_OLD_PICS', '/tmp/claude-0/s/397983799441/scratchpad/maps_tools/up/assets/upload') + '/' + n[6:] + '.png'      # pictures of the first map


def mat(h, d):
    s = h.get('set'); key = 'v' + json.dumps({k: h[k] for k in ('set', 'color', 'material', 'transparency', 'alpha', 'glow') if k in h}); m = bpy.data.materials.get(key)
    if m: return m
    m = bpy.data.materials.new(key); m.use_nodes = True; nt = m.node_tree; b = nt.nodes['Principled BSDF']; L = nt.links.new; b.inputs['Specular IOR Level'].default_value = .5
    if s:
        t = d['sets'][s]
        def im(k): n = nt.nodes.new('ShaderNodeTexImage'); n.image = img(old(t[k]) if t[k].startswith('asset:') else f'{OUT}/{t[k]}', k != 'C'); return n
        c = im('C'); L(c.outputs[0], b.inputs['Base Color'])
        if h.get('color'): x = nt.nodes.new('ShaderNodeMix'); x.data_type = 'RGBA'; x.blend_type = 'MULTIPLY'; x.inputs[0].default_value = 1; x.inputs[7].default_value = (*lin(h['color']), 1); L(c.outputs[0], x.inputs[6]); L(x.outputs[2], b.inputs['Base Color'])
        if h.get('alpha'): L(c.outputs[1], b.inputs['Alpha'])
        if h.get('transparency'): b.inputs['Alpha'].default_value = 1 - h['transparency']
        if h.get('material') == 'Neon' or h.get('glow'): L(c.outputs[0], b.inputs['Emission Color']); b.inputs['Emission Strength'].default_value = h.get('glow', 1.5)
        if 'R' in t: L(im('R').outputs[0], b.inputs['Roughness'])
        if 'N' in t: n = nt.nodes.new('ShaderNodeNormalMap'); L(im('N').outputs[0], n.inputs[1]); L(n.outputs[0], b.inputs['Normal'])
        if 'M' in t: L(im('M').outputs[0], b.inputs['Metallic'])
    else:
        c = lin(h.get('color', (120, 120, 120))); b.inputs['Base Color'].default_value = (*c, 1); b.inputs['Roughness'].default_value = h.get('roughness', .4)
        if h.get('material') == 'Neon': b.inputs['Emission Color'].default_value = (*c, 1); b.inputs['Emission Strength'].default_value = h.get('glow', 4); b.inputs['Base Color'].default_value = (0, 0, 0, 1)
        if h.get('transparency'): b.inputs['Alpha'].default_value = 1 - h['transparency']; b.inputs['Roughness'].default_value = .08
    return m


def load(e, d, opened=False):
    """parts of a model where models.json says, hinges opened when wanted"""
    a = set(bpy.data.objects); bpy.ops.import_scene.fbx(filepath=f'{OUT}/{e["file"]}'); got = {}
    for o in set(bpy.data.objects) - a:
        n = o.name.split('.')[0]; h = e['meshes'].get(o.name) or e['meshes'][n]; n = o.name if o.name in e['meshes'] else n; me = o.data; M = o.matrix_world.copy(); me.transform(M); o.matrix_world = Matrix.Identity(4)
        me.transform(Matrix.Rotation(math.pi, 4, 'Z')); lo, hi = bounds(o); mid = (lo + hi) / 2; assert np.abs(mid - np.array(h['offset'])).max() < .01, (e['name'], n, mid, h['offset']); assert np.abs((hi - lo) - np.array(h['size'])).max() < .02, (e['name'], n)
        me.materials.clear(); me.materials.append(mat(h, d)); got[n] = o
    if opened:
        T = {n: Matrix.Identity(4) for n in got}
        for h in reversed(e['hinges']):
            k = num('t', 1); a = Vector(P(*h['at']))
            if h['kind'] in ('turn', 'swing'): X = Matrix.Translation(a) @ Matrix.Rotation(math.radians((h['open'][1] or h['open'][0]) * k), 4, P(*h['axis'])) @ Matrix.Translation(-a)
            elif h['kind'] == 'slide': X = Matrix.Translation(P(*h['axis']) * h['open'][1] * k)
            else: continue
            for n in [h['mesh'], *h.get('with', [])]:
                if n in T: T[n] = X @ T[n]
        for n, o in got.items(): o.matrix_world = T[n]
    return list(got.values())


def man(at=(0, 0, 0)):
    """five studs of block person"""
    s = Shape(); LIB['_man'] = {}
    for x, y, w, h in ((-.5, 1, .98, 2), (.5, 1, .98, 2), (0, 3, 2, 2), (-1.5, 3, .98, 2), (1.5, 3, .98, 2)): s.box((x, y, 0), (w, h, 1), '_man', .03)
    s.cyl((0, 4.5, 0), .6, 1.0, '_man', n=20, bev=.12); me = bpy.data.meshes.new('man'); me.from_pydata([P(*p) for p in s.v], [], s.f); o = bpy.data.objects.new('man', me); bpy.context.scene.collection.objects.link(o)
    m = bpy.data.materials.get('manm') or bpy.data.materials.new('manm'); m.use_nodes = True; m.node_tree.nodes['Principled BSDF'].inputs[0].default_value = (.20, .23, .28, 1); me.materials.append(m); o.location = P(*at); return o


def stage(night=False, floor=True):
    S = bpy.context.scene; w = bpy.data.worlds.new('w'); S.world = w; w.use_nodes = True; bg = w.node_tree.nodes['Background']; bg.inputs[0].default_value = (.42, .47, .55, 1); bg.inputs[1].default_value = .10 if night else .75
    if floor:
        bpy.ops.mesh.primitive_plane_add(size=1, location=(0, 0, -.001)); g = bpy.context.object; g.scale = (600, 600, 1); m = bpy.data.materials.new('g'); m.use_nodes = True; b = m.node_tree.nodes['Principled BSDF']; b.inputs[0].default_value = (.13, .135, .14, 1); b.inputs['Roughness'].default_value = .7; g.data.materials.append(m)


def lights(mid, size, yaw, night=False):
    S = bpy.context.scene; R = Matrix.Rotation(math.radians(yaw), 3, 'Z')
    for p, e, c, r in (((-.9, -1.2, 1.3), 34, (1, .90, .78), .9), ((1.4, -.5, .7), 13, (.76, .86, 1), 1.2), ((.3, 1.4, 1.2), 12, (1, 1, 1), 1)):
        l = bpy.data.lights.new('l', 'AREA'); l.energy = e * size ** 2 * (.35 if night else 1); l.color = c; l.size = r * size; o = bpy.data.objects.new('l', l); S.collection.objects.link(o); o.location = mid + R @ (Vector(p) * size); o.rotation_euler = (mid - o.location).to_track_quat('-Z', 'Y').to_euler()


def shoot(out, obs, yaw, pitch, W, H, spp, zoom=1, at=None, night=False, lens=60):
    """the camera sees all obs"""
    S = bpy.context.scene; pts = [o.matrix_world @ v.co for o in obs for v in o.data.vertices]; lo = Vector([min(p[i] for p in pts) for i in range(3)]); hi = Vector([max(p[i] for p in pts) for i in range(3)]); mid = (lo + hi) / 2 if at is None else P(*at)
    d = Matrix.Rotation(math.radians(yaw), 3, 'Z') @ Matrix.Rotation(math.radians(-pitch), 3, 'X') @ Vector((0, -1, 0)); right = d.cross(Vector((0, 0, 1))).normalized() * -1; up = right.cross(d) * -1; up = up if up.z > 0 else -up
    cd = bpy.data.cameras.new('c'); cd.lens = lens; co = bpy.data.objects.new('c', cd); S.collection.objects.link(co); S.camera = co; tx = 18 / lens; need = 0; asp = H / W; k = max(1, asp); tx /= k
    for p in pts: q = p - mid; need = max(need, abs(q.dot(right)) / tx + q.dot(d), abs(q.dot(up)) / (tx * asp) + q.dot(d))
    need = need * 1.05 / zoom; co.location = mid + d * need; co.rotation_euler = (-d).to_track_quat('-Z', 'Y').to_euler(); cd.clip_end = 5000
    lights(mid, max((hi - lo).length / 2 / zoom, .3), yaw, night); S.render.resolution_x = W; S.render.resolution_y = H; S.cycles.samples = spp; S.cycles.use_denoising = True; S.view_settings.view_transform = 'Standard'; S.render.filepath = out
    S.render.image_settings.file_format = 'JPEG' if out.endswith('jpg') else 'PNG'; S.cycles.max_bounces = 4; bpy.ops.render.render(write_still=True)


def view(args):
    """one picture, args = the words of the command line"""
    A.clear(); A.update(a.split('=') for a in args[2:] if '=' in a); FL.clear(); FL.update(a for a in args[2:] if '=' not in a); reset(); obs = []; x = 0; names = args[1].split(',')
    if 'raw' in A:
        for s in A['raw'].split(','):
            with bpy.data.libraries.load(f'{BL}/{s}.blend') as (a, b): b.objects = [n for n in a.objects if n in names or names == ['*']]
            obs += [o for o in b.objects if o]
        for o in obs: bpy.context.scene.collection.objects.link(o)
        if 'clay' in FL:    # only the shapes, quick: every surface its own dull colour
            for o in obs:
                for s in o.material_slots:
                    n = s.material.name.split('|')[-1].split('@')[0]; m = bpy.data.materials.get('clay_' + n) or bpy.data.materials.new('clay_' + n); r = random.Random(n); m.use_nodes = True; m.node_tree.nodes['Principled BSDF'].inputs[0].default_value = (*[r.uniform(.12, .6) for _ in range(3)], 1); s.material = m
        if 'row' in FL:
            for o in obs: lo, hi = bounds(o); o.location.x = x - lo[0]; x += hi[0] - lo[0] + .5
    else:
        d = manifest(); es = {e['name']: e for e in d['models']}
        for n in names:
            g = load(es[n], d, 'open' in FL); bpy.context.view_layer.update(); lo = min((o.matrix_world @ v.co).x for o in g for v in o.data.vertices); hi = max((o.matrix_world @ v.co).x for o in g for v in o.data.vertices)
            if len(names) > 1:
                for o in g: o.matrix_world = Matrix.Translation((x - lo, 0, 0)) @ o.matrix_world
            x += hi - lo + num('gap', .8); obs += g
    bpy.context.view_layer.update(); foot = min((o.matrix_world @ v.co).z for o in obs for v in o.data.vertices); lo = min((o.matrix_world @ v.co).x for o in obs for v in o.data.vertices)
    stage('night' in FL)
    if foot < -.01:
        for o in obs: o.location.z -= foot
    if 'man' in FL: obs.append(man((lo - 2.6, 0, 0)))
    bpy.context.view_layer.update(); W = int(num('w', 900)); shoot(args[0], obs, num('yaw', 25), num('pitch', 12), W, int(num('h', W * .75)), int(num('spp', 14)), num('zoom', 1), [float(q) for q in A['at'].split(',')] if 'at' in A else None, 'night' in FL)


if __name__ == '__main__': view(sys.argv[1:])
