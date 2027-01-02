# Set Screens (1024, 3 x 4 pictures): what the nine cameras of the money house see, made from our own models, and two computer screens.
# python screens.py shoot [n ..]  (pictures into WORK/cams)      python screens.py sheet  (puts them on one picture)
from look import *
from PIL import Image, ImageDraw, ImageFilter
CAMS = WORK + '/cams'; os.makedirs(CAMS, exist_ok=True)
D = manifest(); ES = {e['name']: e for e in D['models']}; OLD = os.environ.get('HIT_OLD_FBX', '/tmp/claude-0/s/397983799441/scratchpad/hit/m1/build/models/things')


def wallmat(photo, col, tile):
    m = bpy.data.materials.new(photo); m.use_nodes = True; nt = m.node_tree; b = nt.nodes['Principled BSDF']; L = nt.links.new; t = nt.nodes.new('ShaderNodeTexImage'); t.image = img(f'{SRC}/{photo}/Diffuse.jpg'); t.projection = 'BOX'; mp = nt.nodes.new('ShaderNodeMapping'); mp.inputs['Scale'].default_value = (1 / tile,) * 3; tc = nt.nodes.new('ShaderNodeTexCoord'); L(tc.outputs['Object'], mp.inputs[0]); L(mp.outputs[0], t.inputs[0])
    x = nt.nodes.new('ShaderNodeMix'); x.data_type = 'RGBA'; x.blend_type = 'MULTIPLY'; x.inputs[0].default_value = 1; x.inputs[7].default_value = (*lin(col), 1); L(t.outputs[0], x.inputs[6]); L(x.outputs[2], b.inputs[0]); b.inputs['Roughness'].default_value = .7; return m


def box(at, size, m):
    bpy.ops.mesh.primitive_cube_add(size=1, location=P(*at)); o = bpy.context.object; o.scale = (size[0], size[2], size[1]); bpy.ops.object.transform_apply(scale=True, location=False); o.data.materials.append(m); return o


def room(w, d, h, wall='worn_plaster_wall', floor='concrete_wall_006', col=(190, 190, 182), hole=None):
    """x -w/2..w/2, z -d/2..d/2; the wall behind the camera is there too"""
    a, b = wallmat(wall, col, 6), wallmat(floor, (150, 146, 138), 6.7); box((0, -.1, 0), (w, .2, d), b); box((0, h + .1, 0), (w, .2, d), a)
    for x in (-1, 1): box((x * (w / 2 + .1), h / 2, 0), (.2, h, d), a)
    box((0, h / 2, d / 2 + .1), (w, h, .2), a)
    if hole: x0, x1, y1 = hole; [box(((p + q) / 2, h / 2, -d / 2 - .1), (q - p, h, .2), a) for p, q in ((-w / 2, x0), (x1, w / 2))]; box(((x0 + x1) / 2, (y1 + h) / 2, -d / 2 - .1), (x1 - x0, h - y1, .2), a)
    else: box((0, h / 2, -d / 2 - .1), (w, h, .2), a)


def put(name, x=0, y=0, z=0, yaw=0, opened=False):
    g = load(ES[name], D, opened); M = place(x, y, z, yaw)
    for o in g: o.matrix_world = M @ o.matrix_world
    return g


def lamp(x, y, z, e, size=2, c=(1, .97, .9)): l = bpy.data.lights.new('l', 'AREA'); l.energy = e; l.size = size; l.color = c; o = bpy.data.objects.new('l', l); bpy.context.scene.collection.objects.link(o); o.location = P(x, y, z); return o


def front(): room(26, 24, 11); [put('WasherRow', -4.6, 0, -9.6), put('Washer', 1.6, 0, -9.6), put('LaundryCounter', 7.6, 0, 1.5, -90), put('CoatRail', 9.6, 0, -8.6), put('LaundryCart', -8.5, 0, -1.5, 25), put('WetFloorSign', -2.5, 0, -3.5, 30)]; lamp(-3, 10.6, -4, 900); lamp(6, 10.6, 3, 260); return (-11.5, 9.8, 10.5), (1.5, 1.2, -5.5), 24
def machines(): room(24, 20, 11); [put('DryerStack', -6.6, 0, -7.6), put('DryerStack', -3.3, 0, -7.6), put('DryerStack', 0, 0, -7.6), put('IroningPress', 6.2, 0, -5.6, -12), put('CoatRailEmpty', 9.2, 0, 1.0, 80), put('LaundryCart', 2.4, 0, 1.0, -30), put('BoxStack', -9.0, 0, 2.5, 60)]; lamp(-3, 10.6, 0, 800); return (10.6, 9.8, 8.6), (-1.8, 1.8, -4.2), 24
def backdoor(): room(22, 26, 12, 'rough_plaster_broken', 'concrete_wall_006', (150, 142, 128)); [put('MoneyDoor', -2.2, 0, -12.6), put('Keypad', 3.5, 3.7, -12.95), put('LaundryCart', 6.4, 0, -10.6, 75), put('BoxFlats', -7.0, 0, -13.0), put('BoxShut', 6.6, 0, -6.2, 20)]; lamp(.4, 9.2, -10.6, 330, 1, (1, .8, .55)); return (6.8, 10.2, 3.0), (-.4, 2.6, -11.6), 26


def stairs():
    room(14, 26, 16); a = wallmat('concrete_wall_006', (170, 166, 156), 6.7); [box((2.2, .38 + i * .76, 6.2 - i * .95), (7.0, .76 + i * 0, 1.0), a) for i in range(14)]; [box((-1.45, 3.1 + i * .76 * 2, 6.2 - i * 1.9), (.10, 3.0, .10), wallmat('blue_metal_plate', (120, 120, 120), 3)) for i in range(7)]; put('StairDoor', -6.2, 0, -12.6); lamp(-2, 13.5, 2, 500); return (-5.6, 12.6, 11.6), (.6, 3.0, -3.5), 24


def count(): room(22, 20, 10, col=(170, 172, 160)); [put('FoldingTable', 0, 0, -2.5), put('CashTable', 0, 2.45, -2.5), put('MoneyCounter', .35, 2.45, -3.05), put('FoldingTable', -7.4, 0, -3.5, 90), put('CashBlock', -7.4, 2.45, -4.6, 90), put('CashStack', -7.2, 2.45, -1.8, 20), put('CashTote', 5.6, 0, -5.6, -24), put('CashTote', 6.4, 0, -1.6, 70), put('MoneyBagOpen', 2.8, 0, 1.9, 24), put('BoxOpen', -4.0, 0, 2.6, 15)]; lamp(0, 9.4, -2.5, 620, 1.4, (1, .92, .74)); return (8.8, 9.0, 7.6), (-1.4, 1.6, -2.8), 25
def safe(): room(16, 15, 10, 'worn_plaster_wall', 'concrete_wall_006', (156, 150, 136)); [put('SafeBig', .6, 0, -5.4), put('MoneyBag', 4.2, 0, -3.4, 35), put('MoneyBag', 5.4, 0, -5.0, -20), put('BoxShut', -4.6, 0, -5.6, 8), put('FireExtinguisher', -6.6, 0, -3.0, 30)]; lamp(0, 9.6, -1, 330, 1.2); return (-6.6, 9.0, 6.0), (1.0, 1.9, -4.8), 27


def lane():
    a = wallmat('rough_plaster_broken', (120, 116, 108), 8); b = wallmat('concrete_wall_006', (92, 92, 92), 6.7); box((0, -.1, -20), (60, .2, 90), b); box((-9, 9, -20), (1, 18, 90), a); box((9.5, 9, -24), (1, 18, 70), a)
    for n, x, z, yaw in (('BlackCar', 3.8, -14, 182), ('Dumpster', -5.6, -20, 90), ('TrashCan', -7.2, -9, 0)):
        k = set(bpy.data.objects); bpy.ops.import_scene.fbx(filepath=f'{OLD}/M_{n}.fbx'); dk = bpy.data.materials.get('dk') or bpy.data.materials.new('dk'); dk.use_nodes = True; dk.node_tree.nodes['Principled BSDF'].inputs[0].default_value = (.05, .055, .06, 1); dk.node_tree.nodes['Principled BSDF'].inputs['Roughness'].default_value = .3
        for o in set(bpy.data.objects) - k: o.data.transform(o.matrix_world); o.matrix_world = place(x, 0, z, yaw) @ Matrix.Rotation(math.pi, 4, 'Z'); o.data.materials.clear(); o.data.materials.append(dk)
    lamp(-6, 13, -16, 1500, 1, (1, .8, .55)); lamp(6, 14, -46, 1600, 1, (1, .8, .55)); return (-6.6, 14.5, 6), (.8, 1.0, -18), 27


def hall(): room(9, 40, 10, col=(166, 168, 160)); [put('ServerRack', 3.2, 0, -14.4, -90), put('MoneyDoor', -2.25, 0, -19.6), put('BoxStack', -2.6, 0, -9.0, 90), put('FireExtinguisher', 3.8, 0, -4.0, -90)]; [lamp(0, 9.7, z, 200, 1) for z in (-14, 0, 12)]; return (-3.4, 9.0, 12.5), (.4, 1.8, -12), 28


VIEWS = {0: ('FRONT', front), 1: ('MACHINES', machines), 2: ('BACK DOOR', backdoor), 3: ('STAIRS', stairs), 4: ('COUNT', count), 5: ('SAFE', safe), 6: ('LANE', lane), 8: ('HALL', hall)}


def shoot_cam(n):
    reset(); S = bpy.context.scene; w = bpy.data.worlds.new('w'); S.world = w; w.use_nodes = True; w.node_tree.nodes['Background'].inputs[0].default_value = (.35, .42, .55, 1); w.node_tree.nodes['Background'].inputs[1].default_value = .05
    at, to, lens = VIEWS[n][1](); cd = bpy.data.cameras.new('c'); cd.lens = lens; co = bpy.data.objects.new('c', cd); S.collection.objects.link(co); S.camera = co; co.location = P(*at); co.rotation_euler = (P(*to) - P(*at)).to_track_quat('-Z', 'Y').to_euler()
    S.render.resolution_x = 344; S.render.resolution_y = 264; S.cycles.samples = 20; S.cycles.use_denoising = True; S.cycles.max_bounces = 5; S.view_settings.view_transform = 'Standard'; S.render.filepath = f'{CAMS}/{n}.png'; S.render.image_settings.file_format = 'PNG'; bpy.ops.render.render(write_still=True); print('cam', n, VIEWS[n][0], flush=True)


def tube(im, n, r):
    """old camera, old tape: grey-green, noise, lines, a time in the corner"""
    from art import font, MONO, grey
    a = np.asarray(im.convert('L')).astype(np.float32) / 255; a = np.asarray(grey(a).filter(ImageFilter.GaussianBlur(.6))).astype(np.float32) / 255; lo, hi = np.quantile(a, .02), np.quantile(a, .985); a = np.clip((a - lo) / max(.05, hi - lo), 0, 1) ** .82 * .84 + .05; h, w = a.shape; g = np.random.default_rng(n)
    for k in range(2): y = int(g.random() * h * .9); a[y:y + 3] = np.roll(a[y:y + 3], int(g.integers(3, 14)), 1) * 1.15
    a += g.normal(0, .035, a.shape) + g.normal(0, .02, (h, 1)); y, x = np.mgrid[0:h, 0:w]; a *= 1 - .42 * (((x / w - .5) * 1.5) ** 2 + ((y / h - .5) * 1.5) ** 2); a[1::3] *= .84; c = np.stack([a * .86, a * 1.0, a * .90], 2); im = Image.fromarray((np.clip(c, 0, 1) * 255).astype(np.uint8)); d = ImageDraw.Draw(im); f = font(MONO, 15); T = (206, 226, 206)
    for at, s, an in (((12, 14), f'CAM {n + 1}', 'lm'), ((w - 12, h - 14), f'23:4{n % 6}:{17 + n * 4:02d}', 'rm')): d.text((at[0] + 1, at[1] + 1), s, font=f, fill=(8, 10, 8), anchor=an); d.text(at, s, font=f, fill=T, anchor=an)
    return im


def sheet():
    from art import font, MONO, CARLITO, INTER, grey, fractal
    W, H = 341, 256; O = Image.new('RGB', (1024, 1024), (8, 9, 9)); r = random.Random(3); pics = {}
    for n in range(9):
        if n in VIEWS and os.path.exists(f'{CAMS}/{n}.png'): p = tube(Image.open(f'{CAMS}/{n}.png').convert('RGB').resize((W, H), Image.LANCZOS), n, r)
        else:       # no signal: snow and one bright bar
            g = np.random.default_rng(5); a = g.random((H, W)) ** 1.6 * .55; a[60:104] = a[60:104] * .4 + .42; a[1::3] *= .8; p = Image.fromarray((np.stack([a * .9, a, a * .94], 2) * 255).astype(np.uint8)); d = ImageDraw.Draw(p); d.text((12, 14), f'CAM {n + 1}', font=font(MONO, 15), fill=(220, 232, 220), anchor='lm')
        pics[n] = p; O.paste(p, (n % 3 * W, n // 3 * H))
    # day book of the laundry on the old monitor: what the shop earns by law
    p = Image.new('RGB', (W, H), (14, 26, 74)); d = ImageDraw.Draw(p); f = font(MONO, 15); A = (214, 214, 206); B = (238, 206, 96); d.rectangle([0, 0, W, 22], fill=(170, 170, 162)); d.text((10, 11), 'DAY BOOK', font=f, fill=(14, 26, 74), anchor='lm'); d.text((W - 10, 11), 'FRI 14', font=f, fill=(14, 26, 74), anchor='rm')
    for i, (a, b) in enumerate((('WASH  31 x 2.50', '77.50'), ('DRY   22 x 1.50', '33.00'), ('PRESS 14 x 3.00', '42.00'), ('SOAP', '11.00'), ('', ''), ('TOTAL', '163.50'))): d.text((16, 48 + i * 23), a, font=f, fill=B if a == 'TOTAL' else A, anchor='lm'); d.text((W - 16, 48 + i * 23), b, font=f, fill=B if a == 'TOTAL' else A, anchor='rm')
    d.line([(16, 151), (W - 16, 151)], fill=A); d.text((16, 222), 'F1 NEW  F3 PRINT  F10 END', font=font(MONO, 13), fill=(150, 160, 190), anchor='lm'); d.rectangle([16, 186, 26, 200], fill=A); q = np.asarray(p).astype(np.float32); q[1::2] *= .86; O.paste(Image.fromarray(q.astype(np.uint8)), (0, 3 * H))
    # laptop: four cameras in a window, a list beside it
    p = Image.new('RGB', (W, H), (22, 24, 27)); d = ImageDraw.Draw(p); d.rectangle([0, 0, W, 13], fill=(40, 42, 46)); d.rectangle([8, 20, 232, 242], fill=(12, 13, 14), outline=(70, 72, 76)); d.rectangle([9, 21, 231, 34], fill=(52, 55, 60)); d.text((14, 28), 'cams', font=font(INTER, 9), fill=(200, 200, 196), anchor='lm')
    for i, k in enumerate((0, 2, 4, 5)): O2 = pics[k].resize((106, 80), Image.LANCZOS); p.paste(O2, (14 + i % 2 * 110, 42 + i // 2 * 88))
    for i in range(3): d.line([(14, 224 + i * 6), (14 + r.randint(60, 200), 224 + i * 6)], fill=(92, 98, 96))
    d.rectangle([240, 20, 333, 242], fill=(16, 18, 18), outline=(70, 72, 76)); [d.line([(247, 34 + i * 9), (247 + r.randint(14, 76), 34 + i * 9)], fill=(108, 150, 116) if i % 5 else (190, 170, 96), width=2) for i in range(22)]; O.paste(p, (W, 3 * H))
    p = Image.new('RGB', (W, H), (10, 11, 11)); O.paste(p, (2 * W, 3 * H)); O.save(f'{TEX}/MN_Screens_C.png', optimize=True)
    with locked(): d = manifest(); d['sets']['MN_Screens'] = {'C': 'tex/MN_Screens_C.png'}; save_manifest(d)
    print('sheet Screens')


if __name__ == '__main__':
    if sys.argv[1] == 'shoot': [shoot_cam(int(n)) for n in (sys.argv[2:] or VIEWS)]
    else: sheet()
