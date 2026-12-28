# from the baked halves to the finished cars (FBX + models.json). Called by car.py ... write
from mk import *
import art, car
MARK = {'set': 'CarMarks', 'alpha': True}
FACE = {'+x': (1, 0, 0), '-x': (-1, 0, 0), '+z': (0, 0, 1), '-z': (0, 0, -1), '+y': (0, 1, 0)}


def simple(s, name, sm=True):
    me = bpy.data.meshes.new(name); me.from_pydata([P(*p) for p in s.v], [], s.f); o = bpy.data.objects.new(name, me); bpy.context.scene.collection.objects.link(o); [setattr(p, 'use_smooth', sm) for p in me.polygons]; return o


def glued(name, on, items, off=.014):
    """pictures laid on the paint: items = (cell, middle, (w, h), side, columns, rows[, turn]). Every point is looked for on the car itself"""
    T = [BVHTree.FromPolygons([o.matrix_world @ v.co for v in o.data.vertices], [p.vertices[:] for p in o.data.polygons]) for o in on]; v, f, uv, nn = [], [], [], []
    for it in items:
        c, at, (w, h), side, nx, ny = it[:6]; turn = it[6] if len(it) > 6 else 0; n = Vector(FACE[side]); up = Vector((0, 1, 0)) if side != '+y' else Vector((0, 0, -1)); r = up.cross(n); a = math.radians(turn); r, up = r * math.cos(a) + up * math.sin(a), up * math.cos(a) - r * math.sin(a); X, Y, W_, H_ = art.CELLS[c]; b = len(v)
        for j in range(ny + 1):
            for i in range(nx + 1):
                s, t = i / nx, j / ny; p = Vector(at) + r * (s - .5) * w + up * (t - .5) * h; o = P(*(p + n * 1.5)); d = -P(*n); best = None
                for q in T:
                    hit = q.ray_cast(o, d, 3.2)
                    if hit[0] is not None and (best is None or hit[3] < best[2]): best = (hit[0], hit[1], hit[3])
                if best and best[1].dot(P(*n)) > .2: q = best[0] + best[1] * off; nm = best[1]
                else: q = None; nm = P(*n)
                v.append(q); nn.append(nm); uv.append(((X + 1 + s * (W_ - 2)) / 1024, 1 - (Y + H_ - 1 - t * (H_ - 2)) / 1024))
        f += [q for q in [(b + j * (nx + 1) + i, b + j * (nx + 1) + i + 1, b + (j + 1) * (nx + 1) + i + 1, b + (j + 1) * (nx + 1) + i) for j in range(ny) for i in range(nx)] if all(v[k] is not None for k in q)]
    use = sorted({k for q in f for k in q}); new = {k: i for i, k in enumerate(use)}; me = bpy.data.meshes.new(name); me.from_pydata([v[k] for k in use], [], [tuple(new[k] for k in q) for q in f]); o = bpy.data.objects.new(name, me); bpy.context.scene.collection.objects.link(o); l = me.uv_layers.new(name='UVMap').data
    for p in me.polygons:
        p.use_smooth = True
        for li in p.loop_indices: l[li].uv = uv[use[me.loops[li].vertex_index]]
    me.normals_split_custom_set_from_vertices([nn[k] for k in use]); return o


def go(name, o):
    B = name == 'StationWagonB'; key = 'StationWagon' if B else name; C = car.CARS[key]; O = bpy.data.objects; S = {'set': name}; her = name == 'HerCar'; L2 = C['L'] / 2; W = C['W']; ax = C['ax']; d0, d1, d2 = C['doorz']; belt, ry = C['belt'], C['roofy']; ms = {}
    GL = {'color': [52, 64, 62], 'material': 'Glass', 'transparency': .68, 'roughness': .05} if her else {'color': [18, 23, 26], 'material': 'Glass', 'transparency': .42, 'roughness': .05}
    both_ = lambda q, n: join([q, mirrored(q)], n)
    slim(O['Inside'], 480 if her else 330); slim(O['Wheel'], 500 if her else 410); slim(O['Extra'], 260); H = {}
    for n in ('Body', 'Bonnet', 'Inside', 'Grille', 'Blink'): H[n] = both_(O[n], n)
    H['Body'] = join([H['Body'], O['Extra']], 'Body'); H['Inside'] = join([H['Inside'], O['Steer']], 'Inside')
    for n in ('DoorF', 'DoorR', 'Head', 'Tail', 'WinF', 'WinR'):
        if n in O: l = mirrored(O[n], n + 'L'); H[n + 'R'] = O[n]; H[n + 'L'] = l
    for n in ('WinQ', 'GlassF', 'GlassB'):
        if n in O: H[n] = both_(O[n], n)
    w = O['Wheel']; wx = W / 2 - .43
    for i, z in enumerate(ax):
        for sx, q in ((1, 'R'), (-1, 'L')): c = car.dup(w, 'Wheel' + 'FR'[i] + q); c.data.transform(place(sx * wx, C['wr'], z, 0 if sx > 0 else 180)); H['Wheel' + 'FR'[i] + q] = c
    bpy.data.objects.remove(w)
    shell = [H[n] for n in ('Body', 'Bonnet', 'DoorFL', 'DoorFR', 'DoorRL', 'DoorRR') if n in H]; yp = 1.86 if her else 1.84 if key == 'StationWagon' else 1.95; plate = C['plate'] if not B else 'plateW2'
    items = [(plate, (0, 1.22, -L2), (1.34, .33), '-z', 1, 1), (plate, (0, yp, L2), (1.34, .33), '+z', 1, 1)]
    if her: items += [('round', (-1.55, 3.0, -2.3), (.01, .01), '-z', 1, 1)][:0] + [('streakB', (2.6, 1.35, -5.0), (.5, .7), '+x', 2, 3), ('chips', (-1.2, 1.9, -5.9), (1.1, .8), '-z', 3, 2), ('rub', (2.6, 1.95, 4.9), (1.8, .8), '+x', 6, 4)]
    elif name == 'StationWagon': items += [('keyed', (-2.8, 2.12, 1.3), (7.0, .46), '-x', 14, 2, 1), ('rub', (2.8, 1.75, -6.2), (1.9, .9), '+x', 6, 4), ('moon', (.7, 2.6, -5.0), (3.2, 1.9), '+y', 6, 5, 8), ('leaf', (0, 2.8, -3.35), (3.4, .9), '+y', 6, 3, 180), ('permit', (-1.4, 2.6, -7.5), (.01, .01), '-z', 1, 1)][:4]
    elif B: items += [('leaf', (.9, 2.6, -4.6), (2.2, 1.6), '+y', 5, 4, 60), ('moon', (0, 4.5, 3.0), (3.8, 4.6), '+y', 5, 6, 90), ('chips', (1.0, 2.0, -7.6), (1.3, .7), '-z', 3, 2), ('streakA', (-2.8, 1.35, 6.0), (.5, .7), '-x', 2, 3)]
    else: items += [('ice', (2.66, 4.42, 3.75), (3.6, 1.71), '+x', 5, 5), ('ice', (-2.66, 4.42, 3.75), (3.6, 1.71), '-x', 5, 5), ('streakA', (1.2, 1.65, 6.7), (1.0, .8), '+z', 3, 3), ('streakB', (-1.5, 1.65, 6.7), (1.2, .8), '+z', 3, 3), ('streakB', (2.66, 3.0, 5.9), (.8, .9), '+x', 2, 4), ('streakA', (-2.66, 5.05, 1.6), (.7, .8), '-x', 2, 4), ('streakA', (2.6, 5.05, 5.9), (.7, .8), '+x', 2, 4), ('rub', (-2.7, 3.3, 5.0), (2.4, .8), '-x', 5, 3), ('chips', (-1.3, 1.95, -6.5), (1.2, .7), '-z', 3, 2)]
    H['Marks'] = glued('Marks', shell, items)
    if her: H['GhostL'] = glued('GhostL', shell, [('ghost', (-2.65, 2.10, -.72), (2.45, .80), '-x', 6, 4)]); H['GhostR'] = glued('GhostR', shell, [('ghost', (2.65, 2.10, -.72), (2.45, .80), '+x', 6, 4)])
    s = Shape(); LIB['_n'] = {}; ds = C['g']['zf'][1]; s.box((0, ry - .20, ds + 1.55), (.42, .07, .30), '_n', .02, skip='Y'); H['DomeLamp'] = simple(s, 'DomeLamp', False)
    how = {**{n: S for n in H}, **{n: GL for n in H if n.startswith(('Win', 'Glass'))}, 'Marks': MARK, 'GhostL': MARK, 'GhostR': MARK, 'DomeLamp': {'color': [255, 226, 170], 'material': 'Neon', 'glow': 2}}
    zh = -L2 - .15; yh = (C['st'][0][3] + 1.5) / 2; xh = 1.60 if her else 1.95 if key == 'StationWagon' else 1.66; sc = d1 - (1.05 if d2 is None else .75); sx = 1.14 if W > 5.5 else 1.08
    lights = [{'at': (0, 1.9, -L2 - .4), 'kind': 'blink', 'color': [255, 150, 40], 'bright': 2, 'range': 14, 'angle': 0, 'mesh': 'Blink', 'note': 'orange flash, mesh to Neon'}] + [{'at': (e * xh, yh, zh), 'kind': 'head', 'color': [255, 236, 200], 'bright': 6, 'range': 60, 'angle': 70, 'aim': [0, -.05, -1], 'mesh': m, 'note': 'off when parked. Flash: mesh to Neon and this SpotLight on'} for e, m in ((-1, 'HeadL'), (1, 'HeadR'))] + [{'at': (0, ry - .30, ds + 1.55), 'kind': 'dome', 'color': [255, 222, 168], 'bright': 1.4, 'range': 9, 'angle': 0, 'mesh': 'DomeLamp', 'note': 'inside light'}]
    pts = {'steam': (0, yh, zh - .05), 'driver': (-sx, 1.80, sc), 'seat': (sx, 1.80, sc), 'exhaust': (-.95, .58, L2 + .1), 'wiper': (.95, belt + .12, C['g']['zf'][0] - .16), 'dash': (.6, 2.63, C['g']['zf'][0] + .55)}
    lo = [((0, 1.62, 0), (W, 2.2, C['L']))]; zf, zr = C['g']['zf'], C['g']['zr']
    if C.get('box'): col = lo + [((0, 3.7, (zf[0] + zf[1]) / 2 + 1.6), (4.6, 2.2, 3.0)), ((0, 4.45, 3.65), (5.3, 3.5, 6.0))]
    else: col = lo + [((0, (belt + ry) / 2, (zf[0] + zf[1] + zr[0] + zr[1]) / 4), (4.7, ry - belt, (zr[0] + zr[1] - zf[0] - zf[1]) / 2))]
    hd = lambda e: {'at': (e * W / 2 * .965, 1.7, d0 + .05), 'axis': [0, e, 0], 'open': 62, 'note': 'opens outwards'}
    hin = [{'mesh': 'Bonnet', 'at': (0, belt + .02, zf[0] - .45), 'axis': [1, 0, 0], 'open': 24, 'note': '8 to 14 degrees when the radiator bursts; the room below is dark'}] + [{'mesh': 'Wheel' + q, 'at': ((1 if q[1] == 'R' else -1) * wx, C['wr'], ax[0 if q[0] == 'F' else 1]), 'axis': [1, 0, 0], 'spin': -360} for q in ('FL', 'FR', 'RL', 'RR')]
    pv = 'middle on the ground, front = -z'; tag = ['cover']; at = {'Kind': 'car', 'Slam': 'wall'}
    if her:
        hin += [{**hd(-1), 'mesh': 'DoorFL', 'with': ['WinFL', 'GhostL']}, {**hd(1), 'mesh': 'DoorFR', 'with': ['WinFR', 'GhostR']}]
        write(name, {n: (q, how[n]) for n, q in H.items()}, col, hin, lights, tag, at, pv, "Elena's car. Doors open, two seats, wheel, inside lamp. On both doors the shadow of letters that were taken off: PRINT & COPY. points: seat = top of the passenger seat (red cap), wiper = parking ticket, steam, driver, dash", points=pts); return
    dc = lambda *q: join([car.dup(H[n], n + '_c') for n in q if n in H], 'j'); drs = [n for n in H if n.startswith('Door')]; gls = [n for n in H if n.startswith(('Win', 'Glass'))]; whs = [n for n in H if n.startswith('Wheel')]
    txt = {'StationWagon': 'Long parked: dust with a hand in it, leaves under the wipers, a key drawn along the left side', 'StationWagonB': 'the wagon in petrol green, own plate', 'DeliveryCar': 'the ice man: MORALES ICE on both sides, rust where the melted water ran'}[name]
    park = {'Body': (dc('Body', 'Bonnet', 'Grille', 'Inside', *whs, *drs), S), 'Glass': (dc(*gls), GL), 'HeadL': (car.dup(H['HeadL']), S), 'HeadR': (car.dup(H['HeadR']), S), 'Tails': (dc('TailL', 'TailR'), S), 'Blink': (car.dup(H['Blink']), S), 'Marks': (car.dup(H['Marks']), MARK)}
    # doors stay shut: what nobody can see from outside goes (the inside is seen through the glass)
    def thin(q, also): n0 = tris(q); hide_cull(q, False, False, 26, also=also); print('  thin', name, n0, '>', tris(q), flush=True); return q
    others = [v[0] for k, v in park.items() if k in ('HeadL', 'HeadR', 'Tails', 'Blink')]; thin(park['Body'][0], others); body = thin(dc('Body', 'Inside', *drs), [])
    write(name + 'Parked', park, col, (), lights[:3], tag, at, pv, txt + '. Seven parts only, for the rows; HeadL HeadR and Blink (all four orange lamps) can flash', points=pts)
    write(name, {'Body': (body, S), 'Glass': (dc(*gls), GL), **{n: (H[n], how[n]) for n in ('Bonnet', 'Grille', 'HeadL', 'HeadR', 'TailL', 'TailR', 'Blink', *whs, 'Marks')}}, col, hin, lights[:3], tag, at, pv, txt + '. This one drives: wheels, bonnet and grille are own parts (points.steam)', points=pts)
