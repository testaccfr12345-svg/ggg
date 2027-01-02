# The three parked cars of the garage. No make. Front = -z, middle on the ground = 0. Built as the right half (x > 0), mirrored at the end.
# HerCar: small two-door hatchback, doors open, seats and wheel to be seen. StationWagon: long, for the row. DeliveryCar: the ice man's box car.
# python car.py HerCar|StationWagon|DeliveryCar  uv | C | N | R | write
import shutil
from mk import *
surf('cargrey', col=(118, 130, 130), rough=.30, bleach=((168, 176, 170), .75), dust=.10, dustcol=(150, 142, 124), grime=.6, drip=.20, foot=1.4, footcol=(92, 82, 66), wear=.20, wearcol=(150, 146, 136), rust=.06, ao=.5, big=.05, speck=.015, scr=.10, scrcol=(170, 174, 168), fine=.0003, round=.03, tone=0)
surf('cargreyb', 'cargrey', col=(168, 154, 116), bleach=((196, 186, 154), .8), wearcol=(120, 104, 86), grime=.5)     # her bonnet came from the yard of another car
surf('maroon', col=(96, 40, 44), rough=.28, bleach=((142, 98, 92), .80), dust=.34, dustcol=(150, 140, 122), grime=.7, drip=.25, foot=1.5, footcol=(88, 78, 66), wear=.24, wearcol=(130, 112, 100), rust=.08, ao=.5, big=.06, speck=.015, scr=.16, scrcol=(150, 112, 106), fine=.0003, round=.03, tone=0)
surf('icewhite', col=(174, 190, 188), rough=.36, bleach=((196, 200, 190), .5), dust=.22, dustcol=(142, 134, 116), grime=.8, drip=.42, foot=1.7, footcol=(88, 80, 68), wear=.34, wearcol=(122, 106, 90), rust=.20, ao=.5, big=.06, speck=.02, scr=.22, scrcol=(116, 112, 104), fine=.0004, round=.03, tone=0)
surf('plast', col=(34, 35, 37), rough=.58, grime=.4, drip=.12, foot=1.2, footcol=(84, 76, 64), dust=.4, scr=.3, scrcol=(78, 76, 72), wear=.3, wearcol=(74, 72, 68), ao=.5, round=.02)
surf('rubb', col=(17, 17, 18), rough=.62, grime=.3, drip=0, dust=.2, ao=.4, round=.015)
surf('well', col=(13, 13, 14), rough=.85, grime=.5, drip=0, foot=1.0, footcol=(52, 46, 38), round=0)
surf('chrom', col=(150, 154, 156), rough=.18, chrome=.7, grime=.5, drip=.1, rust=.14, scr=.15, scrcol=(190, 192, 194), fine=.0004)
surf('hub', col=(132, 134, 134), rough=.32, chrome=.3, grime=.9, grimecol=(44, 38, 32), drip=.1, scr=.4, scrcol=(170, 170, 166), rust=.12, foot=.5, footcol=(80, 70, 58), wear=.4, wearcol=(92, 88, 82))
surf('tyr', col=(24, 24, 25), rough=.72, grime=.3, drip=0, dust=0, foot=.35, footcol=(78, 70, 58), ao=.5, scr=.2, scrcol=(60, 58, 54))
surf('lens', col=(186, 190, 184), rough=.10, chrome=.35, grime=.5, drip=.1, big=.05, fine=.0003, foot=0)
surf('lensr', col=(128, 18, 16), rough=.14, grime=.4, drip=.1, big=.05, fine=.0004)
surf('lensa', col=(172, 98, 28), rough=.14, grime=.4, drip=.1, big=.05, fine=.0004)
surf('lensw', col=(190, 190, 182), rough=.16, grime=.4, drip=.1, big=.05, fine=.0004)
surf('dash', col=(42, 40, 40), rough=.6, grime=.3, drip=0, dust=.45, wear=.2, wearcol=(70, 66, 62), ao=.55)
surf('seatb', col=(66, 84, 92), rough=.85, photo='poly_wool_herringbone', pmix=.7, psat=0, tile=1.6, hd=.01, grime=.6, drip=0, wear=.6, wearcol=(112, 118, 114), dust=.12, ao=.6, round=.05)
surf('seatr', col=(74, 62, 50), rough=.6, photo='brown_leather', pmix=.6, psat=.3, tile=2.2, hd=.01, grime=.6, drip=0, wear=.5, wearcol=(112, 92, 70), ao=.6, round=.05)
surf('mat', col=(38, 36, 34), rough=.9, grime=.5, drip=0, dust=.5, dustcol=(96, 86, 70), ao=.6, weave=60)
surf('glassdk', col=(14, 18, 20), rough=.10, grime=.3, drip=.25, dust=.2, ao=.3, fine=.0002)
surf('steelg', col=(108, 110, 108), rough=.42, photo='blue_metal_plate', pmix=.3, psat=0, tile=3, hd=.003, rust=.28, grime=.6, drip=.35, scr=.4, scrcol=(150, 150, 146))
surf('ropeold', col=(140, 122, 90), rough=.85, grime=.7, drip=.1, weave=90)
A = lambda *v: np.array(v, float)
CARS = {
    'HerCar': dict(L=12.2, W=5.3, paint='cargrey', bonnet='cargreyb', seat='seatb', wr=.94, ax=(-3.75, 3.95), belt=2.72, roofy=4.62, doorz=(-2.15, 1.25, None), back=5.2, plate='plateH', chrome=False,
        st=[(-6.10, .89, 1.10, 2.10, 2.15), (-5.98, .935, .94, 2.20, 2.27), (-5.5, .965, .82, 2.33, 2.43), (-4.6, .99, .72, 2.45, 2.56), (-3.5, 1, .68, 2.54, 2.66), (-2, 1, .68, 2.62, 2.72), (0, 1, .68, 2.66, 2.74), (2, 1, .68, 2.70, 2.76), (4, 1, .70, 2.72, 2.78), (5.2, .985, .78, 2.72, 2.80), (5.85, .955, .92, 2.70, 2.78), (6.10, .91, 1.12, 2.62, 2.68)],
        g=dict(zf=(-2.55, -.80), zr=(5.72, 4.62), w=(2.44, 2.04))),
    'StationWagon': dict(L=15.4, W=5.7, paint='maroon', seat='seatr', wr=1.02, ax=(-4.75, 4.35), belt=2.68, roofy=4.52, doorz=(-2.62, .42, 3.22), back=7.0, plate='plateW', chrome=True,
        st=[(-7.7, .885, 1.05, 2.10, 2.15), (-7.58, .93, .92, 2.17, 2.24), (-7.1, .965, .80, 2.26, 2.35), (-6.1, .985, .74, 2.35, 2.46), (-4.6, 1, .70, 2.45, 2.56), (-3.0, 1, .70, 2.56, 2.68), (-1, 1, .70, 2.63, 2.72), (1.5, 1, .70, 2.66, 2.74), (3.6, 1, .70, 2.68, 2.74), (5.6, .995, .72, 2.68, 2.74), (6.9, .975, .84, 2.67, 2.73), (7.5, .945, .95, 2.64, 2.70), (7.7, .90, 1.12, 2.58, 2.63)],
        g=dict(zf=(-2.95, -1.05), zr=(7.35, 6.50), w=(2.56, 2.12))),
    'DeliveryCar': dict(L=13.4, W=5.4, paint='icewhite', seat='seatr', wr=.95, ax=(-4.20, 4.10), belt=2.84, roofy=4.80, doorz=(-2.62, .42, None), back=.70, plate='plateD', chrome=False, box=True,
        st=[(-6.70, .86, 1.10, 2.16, 2.21), (-6.56, .915, .94, 2.28, 2.36), (-6.0, .955, .82, 2.44, 2.56), (-5.0, .985, .74, 2.58, 2.72), (-3.6, 1, .70, 2.70, 2.84), (-2, 1, .70, 2.76, 2.88), (0, 1, .70, 2.80, 2.90), (2, 1, .70, 2.82, 2.90), (4, 1, .70, 2.82, 2.90), (6.0, 1, .74, 2.82, 2.90), (6.5, .99, .80, 2.82, 2.90), (6.70, .975, .92, 2.80, 2.88)],
        g=dict(zf=(-2.98, -1.45), zr=(2.6, 2.4), w=(2.46, 2.10)))}


def cat(st, n):     # smooth curve through the stations
    st = np.array(st); z = st[:, 0]; Z = np.unique(np.concatenate([z, np.linspace(z[0], z[-1], n)])); Z = Z[np.concatenate([[True], np.diff(Z) > .08])]; Z[-1] = z[-1]; m = np.gradient(st, z, axis=0); out = []
    for q in Z: i = min(len(z) - 2, max(0, np.searchsorted(z, q) - 1)); h = z[i + 1] - z[i]; t = (q - z[i]) / h; out.append(st[i] * (1 + 2 * t) * (1 - t) ** 2 + m[i] * h * t * (1 - t) ** 2 + st[i + 1] * t * t * (3 - 2 * t) + m[i + 1] * h * t * t * (t - 1))
    return np.array(out)


def section(W, s):  # right half of the lower body, from the middle below to the middle on top
    z, wm, yb, ys, yt = s; w = W / 2 * wm; cr = yb + (ys - yb) * .60
    return [(0, yb), (w * .80, yb), (w * .93, yb + .02), (w * .97, yb + .28), (w * .988, cr - .16), (w * .998, cr - .03), (w * .985, cr + .05), (w * .968, ys - .20), (w * .938, ys - .05), (w * .87, ys + .03), (w * .62, ys + (yt - ys) * .62), (w * .32, ys + (yt - ys) * .94), (0, yt)]


def solid(rings, name):
    n = len(rings[0]); N = len(rings); v = [p for r in rings for p in r]; f = []
    for i in range(N - 1): f += [(i * n + j, i * n + j + 1, (i + 1) * n + j + 1, (i + 1) * n + j) for j in range(n - 1)] + [(i * n + n - 1, i * n, (i + 1) * n, (i + 1) * n + n - 1)]
    f += [tuple(range(n)), tuple((N - 1) * n + k for k in range(n))[::-1]]; me = bpy.data.meshes.new(name); me.from_pydata([P(*p) for p in v], [], f); bm = bmesh.new(); bm.from_mesh(me); bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=1e-5); bmesh.ops.recalc_face_normals(bm, faces=bm.faces); bm.to_mesh(me); bm.free(); o = bpy.data.objects.new(name, me); bpy.context.scene.collection.objects.link(o); return o


def mat(o, m): o.data.materials.clear(); o.data.materials.append(MAT(m)); return o
def fixn(o): bm = bmesh.new(); bm.from_mesh(o.data); bmesh.ops.recalc_face_normals(bm, faces=bm.faces); bm.to_mesh(o.data); bm.free(); return o
def cutter(poly, a, b, m='rubb', plane='zy'): s = Shape(); s.prism(poly, a, b, m, plane=plane); return fixn(s.obj('cut', cull=False))      # zy: along x. xy: along z. xz: along y


def boo(o, c, op='DIFFERENCE', keep=False):
    m = o.modifiers.new('b', 'BOOLEAN'); m.operation = op; m.solver = 'EXACT'; m.object = c; m.material_mode = 'TRANSFER'; m.use_hole_tolerant = False; activate(o); bpy.ops.object.modifier_apply(modifier='b')
    if not keep: bpy.data.objects.remove(c)
    return o


def dup(o, n='d'): c = o.copy(); c.data = o.data.copy(); c.name = n; bpy.context.scene.collection.objects.link(c); return c


def grow(poly, d):  # outline bigger (d > 0) or smaller
    p = [Vector(q) for q in poly]; ar = sum(a.x * b.y - b.x * a.y for a, b in zip(p, p[1:] + p[:1])); sg = 1 if ar > 0 else -1; out = []
    for i in range(len(p)): a, b, c = p[i - 1], p[i], p[(i + 1) % len(p)]; n1 = Vector(((b - a).y, -(b - a).x)).normalized() * sg; n2 = Vector(((c - b).y, -(c - b).x)).normalized() * sg; k = n1 + n2; k = k / max(.35, k.dot(n1)); out.append(tuple(b + k * d))
    return out


def tree(o): return BVHTree.FromPolygons([v.co[:] for v in o.data.vertices], [p.vertices[:] for p in o.data.polygons])


def make(name):
    """gives {part: object}, right half"""
    C = CARS[name]; LIB[C['paint']]['spray'] = [C['ax'][0] + 1.5, C['ax'][1] + 1.5]; W = C['W']; g = C['g']; ST = cat(C['st'], 14); pm = C['paint']; L2 = C['L'] / 2; belt, ry = C['belt'], C['roofy']; ax = C['ax']; d0, d1, d2 = C['doorz']; box = C.get('box'); her = name == 'HerCar'; wag = name == 'StationWagon'; four = d2 is not None
    low = mat(solid([[(x, y, s[0]) for x, y in section(W, s)] for s in ST], 'low'), pm)
    Y = lambda z, i: float(np.interp(z, ST[:, 0], ST[:, i]))        # 3 = shoulder, 4 = middle of the top

    def gh(d, down=0):      # cabin above the belt line, d = how far inside
        R = []
        for t in (-.12 - down, 0, .2, .45, .7, .88, .97, 1.0):
            u = max(0, min(1, t)); y = belt + (ry - belt - .10) * t - (d if t > .9 else 0); w = g['w'][0] + (g['w'][1] - g['w'][0]) * (u ** 1.25) - d; zf = g['zf'][0] + (g['zf'][1] - g['zf'][0]) * u + d * 1.25; zr = g['zr'][0] + (g['zr'][1] - g['zr'][0]) * u - d * 1.25
            if t >= .97: k = .05 if t < 1 else .15; w -= k; zf += k * 1.3; zr -= k * 1.3
            b1, b2 = .26 * (1 - .45 * u), .16 * (1 - .4 * u)
            R.append([(0, y, zf - b1), (w * .45, y, zf - b1 * .80), (w * .78, y, zf - b1 * .30), (w * .94, y, zf + .10), (w * .99, y, zf + .42), (w, y, zf + 1.1), (w * 1.006, y, (zf + zr) / 2), (w, y, zr - 1.0), (w * .99, y, zr - .36), (w * .94, y, zr - .06), (w * .76, y, zr + b2 * .4), (w * .42, y, zr + b2 * .85), (0, y, zr + b2)])
        z0, z1 = R[-1][0][2], R[-1][-1][2]
        for k, h in ((.72, .055), (.35, .09)): R.append([(x * k, ry - .10 + h - d, (z0 + z1) / 2 + (z - (z0 + z1) / 2) * (k + .12 if k > .5 else k)) for x, y, z in R[7]])
        return solid(R, 'gh')
    ref_low, ref_gh = dup(low, 'rl'), mat(gh(0), pm); cab = mat(gh(0), pm); boo(cab, mat(gh(.15, 2.2), 'dash')); ref_box = None
    if box:     # the cold box behind the cab: upright, rounded, a lip over the roof
        def bx(d=0):
            R = []
            for z, k, top in ((.62, .90, 5.70), (.80, .965, 5.98), (1.25, 1, 6.12), (6.30, 1, 6.12), (6.56, .985, 6.06), (6.64, .95, 5.98)):
                w = 2.66 * k; b = 2.62; R.append([(0, b, z), (w - .02, b, z), (w, b + .3, z), (w, 4.2, z), (w - .02, top - .42, z), (w - .10, top - .16, z), (w - .30, top - .03, z), (w * .5, top + .03, z), (0, top + .06, z)])
            return solid(R, 'box')
        ref_box = mat(bx(), pm); boo(cab, mat(bx(), pm), 'UNION'); boo(cab, mat(cutter([(-9, -1), (.74, -1), (.74, 4.58), (-9, 4.58)], -.1, 2.12), 'dash')) if False else None
    zf0, zf1 = g['zf']; zr0, zr1 = g['zr']; yb, yt = belt + .10, ry - .34; F = lambda y: (y - belt) / (ry - belt - .10); zfa = lambda y: zf0 + (zf1 - zf0) * F(y); zra = lambda y: zr0 + (zr1 - zr0) * F(y)
    # panes
    w1 = [(zfa(yb) + 1.0, yb), (d1 - .16, yb), (d1 - .16, yt), (zfa(yt) + .60, yt)]; panes = [('WinF', w1, 'zy', 1.2, 3.4)]
    if four: panes += [('WinR', [(d1 + .16, yb), (d2 - .02, yb), (d2 - .26, yt), (d1 + .16, yt)], 'zy', 1.2, 3.4)]
    if not box: s_ = d2 + .20 if four else d1 + .18; panes += [('WinQ', [(s_, yb), (zra(yb) - .72, yb), (zra(yt) - .55, yt), (s_ - (.26 if four else 0), yt)], 'zy', 1.2, 3.4)]
    wv = lambda y, k: (g['w'][0] + (g['w'][1] - g['w'][0]) * F(y) ** 1.25) * k
    panes += [('GlassF', [(-.1, yb - .02), (wv(yb, .83), yb - .02), (wv(yt, .85), yt + .08), (-.1, yt + .08)], 'xy', -6, .2)]
    if not box: panes += [('GlassB', [(-.1, yb + .14), (wv(yb, .79), yb + .14), (wv(yt, .80), yt + .05), (-.1, yt + .05)], 'xy', 3.4, 9)]
    glass = {}
    for n, poly, pl, a, b in panes:
        sh = gh(.055, 0); boo(sh, gh(.085, 2.2)); boo(sh, cutter(grow(poly, .05), a, b, plane=pl), 'INTERSECT'); glass[n] = sh; boo(cab, cutter(poly, a, b, plane=pl))
    # doors
    y0 = .95; Rw = C['wr'] + .19; fd = [(d0, y0), (d1 - .03, y0), (d1 - .03, ry - .23), (zfa(ry - .23) + .40, ry - .23), (zfa(belt + .05) + .76, belt + .05), (d0, belt - .02)]; polys = [('DoorF', fd)]
    if four:
        arc = [(ax[1] + math.cos(a) * (Rw + .14), C['wr'] + math.sin(a) * (Rw + .14)) for a in np.linspace(math.radians(140), math.radians(186), 5)][::-1]; arc = [p for p in arc if p[1] > y0 + .05]
        polys += [('DoorR', [(d1 + .03, y0), (arc[0][0] - .02, y0)] + arc + [(d2 + .10, belt - .35), (d2 + .10, belt + .06), (d2 - .16, ry - .23), (d1 + .03, ry - .23)])]
    body = low; bk = C['back']; c = Shape(); c.box((1.0, 2.55, (bk - 2.65) / 2), (W - 2.52, 3.3, bk + 2.65), 'mat'); inside = fixn(c.obj('in', cull=False))
    for z in ax:
        k = Shape(); k.cyl((W / 2 - .28, C['wr'], z), Rw, 1.5, 'well', 'x', 20); boo(body, fixn(k.obj('w', cull=False))); k = Shape(); k.box((W / 2 - .28, .45, z), (1.5, .96, 2 * Rw * .97), 'well'); boo(body, fixn(k.obj('w', cull=False)))
    hol = dup(body, 'full'); boo(hol, dup(inside)); boo(body, inside); full_cab = dup(cab, 'fc'); doors = {}
    for n, poly in polys:
        a = dup(hol, n); boo(a, cutter(grow(poly, -.028), 1.5, 3.6), 'INTERSECT'); b = dup(full_cab, n + 't'); boo(b, cutter(grow(poly, -.028), 1.0, 3.6), 'INTERSECT'); doors[n] = (a, b)
        boo(body, cutter(poly, 1.5, 3.6)); boo(cab, cutter(poly, 1.0, 3.6))
    # bonnet: a shell of its own over a dark engine room
    bw = lambda z: W / 2 * Y(z, 1) * .845; bz = [-L2 + .34, -L2 + .8, ax[0], zf0 - .30]; bp = [(-.2, bz[0])] + [(bw(z), z) for z in (bz[0] + .03, bz[1], bz[2], bz[3])] + [(bw(bz[3]) * .5, zf0 - .47), (-.2, zf0 - .50)]
    bon = dup(hol, 'Bonnet'); boo(bon, cutter(grow(bp, -.022), 1.85, 4, plane='xz'), 'INTERSECT'); lower = dup(hol, 'lw'); lower.location.z -= .10; activate(lower); bpy.ops.object.transform_apply(location=True); boo(bon, mat(lower, 'well')); boo(body, cutter(bp, 2.12 if not box else 2.2, 4, 'well', 'xz'))
    if C.get('bonnet'):
        for i, m in enumerate(bon.data.materials):
            if m and m.name.startswith(pm): bon.data.materials[i] = MAT(C['bonnet'])
    for o in (hol, full_cab): bpy.data.objects.remove(o)
    # soft light of the paint comes from the uncut shapes
    refs = []
    for r in filter(None, (ref_low, ref_gh, ref_box)):
        m = r.modifiers.new('s', 'SUBSURF'); m.levels = 2; m.subdivision_type = 'SIMPLE'; apply(r); bm = bmesh.new(); bm.from_mesh(r.data); bmesh.ops.delete(bm, geom=[f for f in bm.faces if all(abs(v.co.x) < .004 for v in f.verts)], context='FACES'); bm.to_mesh(r.data); bm.free()
        for p in r.data.polygons: p.use_smooth = True
        vn = [(Vector((0, v.normal.y, v.normal.z)).normalized() if abs(v.co.x) < .004 else v.normal.copy()) for v in r.data.vertices]; refs.append((tree(r), vn, [p.vertices[:] for p in r.data.polygons], [v.co.copy() for v in r.data.vertices]))

    def clean_soft(o):
        bm = bmesh.new(); bm.from_mesh(o.data); bmesh.ops.delete(bm, geom=[f for f in bm.faces if all(abs(v.co.x) < .004 for v in f.verts)], context='FACES'); bmesh.ops.dissolve_degenerate(bm, edges=bm.edges, dist=.002); bmesh.ops.dissolve_limit(bm, angle_limit=math.radians(3.6 if wag else 2.2), verts=bm.verts, edges=bm.edges, delimit={'MATERIAL'}); bmesh.ops.triangulate(bm, faces=[f for f in bm.faces if len(f.verts) > 4]); bm.to_mesh(o.data); bm.free()
        me = o.data; pid = {i for i, m in enumerate(me.materials) if m and m.name.startswith(pm)}; out = [None] * len(me.loops)
        for p in me.polygons:
            for li in p.loop_indices:
                co = me.vertices[me.loops[li].vertex_index].co; n = p.normal; best = None
                if p.material_index in pid:
                    for t, vn, pl, pc in refs:
                        h, hn, i, dd = t.find_nearest(co)
                        if h is not None and dd < .05 and (best is None or dd < best[0] - 1e-4 or hn.dot(p.normal) > best[1] + .1):
                            ws = [(1 / ((pc[k] - h).length + 1e-3), vn[k]) for k in pl[i]]; q = sum((w * x for w, x in ws), Vector()).normalized()
                            if q.dot(p.normal) > .55: best = (dd, hn.dot(p.normal)); n = q
                out[li] = tuple(n)
        for p in me.polygons: p.use_smooth = True
        me.normals_split_custom_set(out)
    for o in [body, cab, bon, *[x for t in doors.values() for x in t]]: clean_soft(o)
    for o in (ref_low, ref_gh, ref_box):
        if o: bpy.data.objects.remove(o)

    def side(z, y): pr = section(W, [Y(z, i) for i in range(5)]); return float(np.interp(y, [q[1] for q in pr[2:9]], [q[0] for q in pr[2:9]]))
    B, DF, DR, GR, HL, TL, I, BK = [Shape() for _ in range(8)]; ch = 'chrom' if C['chrome'] else 'plast'; crease = 1.62

    def strip(S, z0, z1, y=1.60, h=.12, m='plast'):
        n = max(1, int((z1 - z0) / 1.2)); q = np.linspace(z0, z1, n + 1)
        for a, b in zip(q[:-1], q[1:]):
            S.box((side((a + b) / 2, y) + .015, y, (a + b) / 2), (.06, h, b - a + .004), m, 0, RY(math.degrees(math.atan2(side(b, y) - side(a, y), b - a))), skip='xzZ')
            if C['chrome']: S.box((side((a + b) / 2, y) + .045, y + .01, (a + b) / 2), (.02, .03, b - a + .004), 'chrom', 0, skip='xzZ')
    strip(DF, d0 + .03, d1 - .05)
    if four: strip(DR, d1 + .05, ax[1] - Rw - .10)
    else: strip(B, d1 + .05, ax[1] - Rw - .06)
    strip(B, ax[0] + Rw + .05, d0 - .03); strip(B, -L2 + .75, ax[0] - Rw - .05); strip(B, ax[1] + Rw + .05, L2 - .7)
    for S, z in ((DF, d1 - .42), *([(DR, d2 - .30)] if four else [])): S.box((side(z, 2.24) + .004, 2.24, z), (.04, .20, .56), 'rubb', .015, skip='x'); S.box((side(z, 2.27) + .055, 2.28, z), (.05, .07, .46), ch, .018); S.cyl((side(z, 2.10) + .02, 2.08, z + .18), .035, .03, ch, 'x', 7, caps='top')
    # arch lips
    for z in ax:
        pts = [(W / 2 * Y(z + (Rw + .03) * math.cos(a), 1) * .99 - .02, C['wr'] + (Rw + .03) * math.sin(a), z + (Rw + .03) * math.cos(a)) for a in np.linspace(math.radians(6), math.radians(174), 12)]; pts = [(side(p[2], max(p[1], .8)) + .005, p[1], p[2]) for p in pts]; B.tube(pts, .040, 'plast' if box else pm, 4, caps=False)
    # mirror, gutter, sill
    zm = d0 + .62; DF.box((side(zm, belt - .1) + .10, belt + .10, zm), (.34, .09, .13), 'plast', .02); DF.box((side(zm, belt - .1) + .40, belt + .22, zm), (.52, .34, .20), 'plast', .06); DF.box((side(zm, belt - .1) + .40, belt + .22, zm + .105), (.44, .26, .02), 'lens', skip='z')
    rq = ry - .175; gz0 = zf1 + .32; gz1 = (zr1 - .30) if not box else .60; B.tube([(wv(rq, 1) + .02, rq, gz0), (wv(rq, 1) + .035, rq + .01, (gz0 + gz1) / 2), (wv(rq, 1) + .02, rq, gz1)], .030, 'rubb' if not C['chrome'] else 'chrom', 4)
    # doors from the inside
    st = C['seat']; ix = (W - 2.52) / 2 + 1.0
    for S, a, b in ((DF, d0 + .25, d1 - .2), *([(DR, d1 + .2, d2 - .45)] if four else [])):
        S.box((ix + .03, 1.90, (a + b) / 2), (.10, 1.36, b - a), 'dash', .03, skip='X'); S.box((ix - .03, 1.62, (a + b) / 2), (.05, .62, (b - a) * .86), st, .02, skip='X'); S.box((ix - .12, 2.14, (a + b) / 2 + .1), (.20, .12, (b - a) * .52), 'dash', .04); S.box((ix - .05, 1.10, (a + b) / 2), (.14, .30, (b - a) * .7), 'dash', .04); S.cyl((ix - .08, 1.86, a + .55), .10, .06, 'rubb', 'x', 8); S.box((ix - .05, 2.38, a + .5), (.04, .07, .28), 'chrom', .01); S.box((ix + .10, belt + .05, (a + b) / 2), (.14, .06, b - a - .1), 'rubb', .01)
    # bumpers
    def bumper(z, s, yc, h):
        q = lambda dz: W / 2 * Y(z + s * dz, 1); pts = [(0, yc, z - s * .06), (q(.03) * .62, yc, z - s * .03), (q(.03) * .96 + .02, yc, z + s * .06), (q(.45) + .06, yc, z + s * .42), (q(1.15) + .035, yc, z + s * 1.10)]; m = 'chrom' if C['chrome'] else 'plast'; pr2 = [(-.10, -h / 2), (.08, -h / 2 + .02), (.13, -h * .2), (.13, h * .2), (.08, h / 2 - .02), (-.10, h / 2)]; v = []; f = []; k = len(pr2)
        for i, p in enumerate(pts):
            a = Vector(pts[max(0, i - 1)]); b = Vector(pts[min(4, i + 1)]); t = (b - a).normalized(); o = Vector((t.z, 0, -t.x)); o = o if o.x + (0 if i > 1 else -s * o.z) > 0 else -o; v += [Vector(p) + o * q_[0] + Vector((0, q_[1], 0)) for q_ in pr2]
        for i in range(4): f += [(i * k + j, i * k + j + 1, (i + 1) * k + j + 1, (i + 1) * k + j) for j in range(k - 1)]
        f.append(tuple(4 * k + j for j in range(k))); B.add(v, f, m)
        if C['chrome']: B.tube([Vector(p) + Vector((.13 if i > 2 else 0, 0, -s * .135 if i < 3 else 0)) for i, p in enumerate(pts)], .05, 'rubb', 4)
        B.box((1.15, yc - .02, z - s * .15), (.20, h + .10, .10), 'rubb', .03)
    bumper(-L2 - .02, 1, 1.22, .46); bumper(L2 + .02, -1, 1.30 if not box else 1.12, .46)
    # face: grille is an own mesh (steam comes out of it)
    ytop = C['st'][0][3]; g0 = 1.50; yg = (ytop + g0) / 2; hg = ytop - g0 - .04; zf_ = -L2
    if wag:
        gw = 1.30; GR.box((0, yg, zf_ - .005), (2 * gw, hg, .10), 'chrom', .025, skip='Z'); GR.box((0, yg, zf_ - .045), (2 * gw - .12, hg - .10, .05), 'well', skip='Z'); [GR.box((0, yg - hg / 2 + .10 + i * (hg - .2) / 4, zf_ - .075), (2 * gw - .12, .035, .05), 'chrom', skip='Z') for i in range(5)]; GR.box((0, yg, zf_ - .09), (.05, hg - .1, .05), 'chrom', skip='Z')
        hx0, hx1 = gw + .06, W / 2 * .855; B.box(((hx0 + hx1) / 2, yg, zf_ + .08), (hx1 - hx0 + .08, hg + .04, .26), 'rubb', .03, RY(-5)); xm = (hx0 + hx1) / 2; hw = (hx1 - hx0) / 2 - .02
        for x in (xm - hw / 2, xm + hw / 2): HL.lathe((x, yg, zf_ - .02 + (x - hx0) * .09), [(.0, .10), (.12, .085), (.21, .04), (.225, 0)][::-1], 'lens', 14, axis='z', rot=RY(180 - 5)); B.lathe((x, yg, zf_ - .05 + (x - hx0) * .09), [(.26, 0), (.25, .06), (.225, .06), (.215, .0)], 'chrom', 14, axis='z', rot=RY(180 - 5))
        BK.box((hx1 + .13, yg, zf_ + .26), (.30, hg - .10, .36), 'lensa', .03, RY(-48))
    elif her:
        gw = 1.0; GR.box((0, yg, zf_ + .0), (2 * gw, hg, .10), 'plast', .03, skip='Z'); GR.box((0, yg, zf_ - .04), (2 * gw - .14, hg - .12, .05), 'well', skip='Z'); [GR.box((0, yg - hg / 2 + .11 + i * (hg - .22) / 3, zf_ - .07), (2 * gw - .14, .05, .06), 'plast', skip='Z') for i in range(4)]
        x = 1.60; zl = zf_ + .035; q = RY(180 - 7); B.lathe((x, yg, zl), [(.36, -.10), (.355, .06), (.33, .085), (.295, .08), (.285, .02)], 'chrom', 18, axis='z', rot=q); HL.lathe((x, yg, zl), [(.295, .03), (.28, .09), (.20, .13), (.10, .148), (0, .152)], 'lens', 18, axis='z', rot=q); B.box((x, yg, zl + .06), (.86, hg + .02, .16), 'plast', .03, RY(-7), skip='Z'); BK.box((1.86, 1.27, zf_ - .165), (.50, .20, .10), 'lensa', .025, RY(-4))
    else:
        gw = 1.14; GR.box((0, yg + .02, zf_ + .0), (2 * gw, hg - .06, .10), 'plast', .03, skip='Z')
        for i in range(9): GR.box((.06 + i * .125, yg + .02, zf_ - .06), (.045, hg - .16, .05), 'plast', skip='Z')
        GR.box((0, yg + .02, zf_ - .035), (2 * gw - .12, hg - .16, .04), 'well', skip='Z'); x = 1.66; zl = zf_ + .06; q = RY(180 - 8); B.box((x, yg + .02, zl + .02), (.90, hg + .02, .16), 'plast', .05, RY(-8), skip='Z'); B.lathe((x, yg + .02, zl - .05), [(.34, 0), (.335, .05), (.30, .06), (.285, .01)], 'steelg', 16, axis='z', rot=q); HL.lathe((x, yg + .02, zl - .05), [(.295, .02), (.27, .08), (.19, .12), (0, .14)], 'lens', 16, axis='z', rot=q); BK.box((2.18, 1.72, zf_ + .16), (.22, .26, .22), 'lensa', .03, RY(-35))
    # tail
    zb = L2
    if her: yy = 2.02; B.box((1.90, yy, zb - .03), (.92, .86, .18), 'rubb', .03, RY(9)); TL.box((1.92, yy + .19, zb + .055), (.80, .38, .08), 'lensr', .025, RY(9), skip='z'); BK.box((2.10, yy - .20, zb + .04), (.42, .30, .08), 'lensa', .02, RY(9), skip='z'); B.box((1.70, yy - .20, zb + .06), (.34, .30, .08), 'lensw', .02, RY(9), skip='z')
    elif wag: B.box((2.22, 2.05, zb - .10), (.50, 1.10, .26), 'rubb', .03, RY(16)); TL.box((2.23, 2.29, zb + .0), (.40, .56, .14), 'lensr', .03, RY(16)); BK.box((2.23, 1.88, zb + .0), (.40, .22, .14), 'lensa', .02, RY(16)); B.box((2.23, 1.66, zb + .0), (.40, .18, .14), 'lensw', .02, RY(16))
    else: B.box((2.42, 2.25, zb - .02), (.30, 1.02, .14), 'rubb', .03); TL.box((2.42, 2.52, zb + .05), (.24, .40, .08), 'lensr', .02, skip='z'); BK.box((2.42, 2.14, zb + .05), (.24, .30, .08), 'lensa', .02, skip='z'); B.box((2.42, 1.87, zb + .05), (.24, .20, .08), 'lensw', .02, skip='z')
    yp = 1.86 if her else 1.84 if wag else 1.95; B.box((0, yp, zb + .005), (1.56, .44, .06), 'rubb', .015, skip='z'); B.box((.34, yp + .27, zb + .04), (.22, .07, .10), 'plast', .015); B.box((0, 1.22, zf_ - .19), (1.44, .36, .04), 'rubb', .01)
    ln = lambda pts, S=B: S.tube(pts, .017, 'well', 3, caps=False)
    if not box:     # line of the tailgate, its handle, wiper
        zz = [(1.0, yb - .10), (2.25 if wag else 2.24, belt - .06)]; ye = C['st'][-1][3]; zt = lambda y: float(np.interp(y, (ye, belt), (zb, zr0 + .02))); xw = W / 2 * .80 if wag else 2.30
        ln([(0, 1.62, zb + .012), (1.40, 1.62, zb + .008), (1.42, 2.34, zb + .008)]) if her else ln([(0, 1.50, zb + .012), (1.94, 1.50, zb - .0), (1.95, ye - .42, zb - .0)])
        B.box((0, 2.28 if her else 2.30, zb + .05), (.44, .12, .08), ch, .02); pass
        if wag:     # roof rack with an old rope somebody left on it
            for z in (-.2, 2.0, 4.2, 6.0): B.box((0, ry + .20, z), (3.6, .06, .13), 'steelg', .015); B.box((1.72, ry + .05, z), (.10, .30, .16), 'steelg', .02)
            B.tube([(1.80, ry + .24, -.9), (1.80, ry + .24, 6.4)], .045, 'steelg', 5)
    else:       # box: rear doors with bars, small dark window, roof lamp, sliding side rail, drip hose, cold unit over the cab
        for y in (2.98, 5.85): B.box((1.22, y, 6.655), (2.36, .06, .05), pm, .012, skip='z')
        ln([(.0, 5.72, 6.665), (2.42, 5.72, 6.66), (2.42, 1.50, 6.715), (0, 1.50, 6.72)]); ln([(0.012, 5.72, 6.67), (.012, 1.50, 6.72)]); B.box((1.22, 4.75, 6.655), (1.30, .80, .05), 'rubb', .03, skip='z'); B.box((1.22, 4.75, 6.68), (1.14, .64, .03), 'glassdk', .02, skip='z')
        B.tube([(.22, 5.5, 6.74), (.22, 2.4, 6.80)], .045, 'steelg', 6); [B.box((.22, y, 6.72), (.20, .14, .12), 'steelg', .02) for y in (5.3, 3.9, 2.6)]; B.box((.40, 3.45, 6.77), (.42, .10, .06), 'steelg', .015)
        for y in (5.2, 3.3): B.box((2.44, y, 6.62), (.26, .20, .14), 'steelg', .02)
        for y in (3.42, 5.36): B.box((2.665, y, 3.75), (.05, .10, 5.0), pm, .02, skip='x')
        B.box((0, 5.42, .42), (3.1, .72, .95), 'icewhite', .10); [B.box((.12 + i * .2, 5.42, -.075), (.07, .48, .05), 'plast', skip='Z') for i in range(7)]; B.box((0, 5.42, -.05), (2.9, .54, .02), 'well', skip='Z')
        B.tube([(1.35, 1.1, 6.2), (1.35, .8, 6.55), (1.35, .55, 6.62)], .05, 'rubb', 5); B.box((0, .98, 6.75), (3.4, .10, .55), 'steelg', .02); [B.box((x, 1.00, 6.80), (.04, .06, .5), 'steelg') for x in (.5, 1.1)]
        for z in (2.2, 5.6): B.tube([(2.40, 6.10, z), (2.40, 6.30, z), (1.2, 6.36, z), (0, 6.36, z)], .045, 'steelg', 5, caps=False)
    # below, exhaust, wipers, aerial
    B.box((0, .66, 0), (W * .74, .26, C['L'] * .86), 'well', skip='yY')
    for x0_, x1_ in ((.30, 1.75),): a, b = Vector((x0_, belt + .02, zf0 - .30)), Vector((x1_, belt + .22, zf0 + .02)); B.tube([a, b], .022, 'rubb', 3); B.cyl(a, .06, .10, 'rubb', 'y', 7)
    # seats, dashboard, floor
    ds = zf0 + .70; sc = d1 - 1.05 if not four else d1 - .75
    I.box((0, 2.36, ds - .15), (2 * ix - .1, .52, .86), 'dash', .10); I.box((0, 1.7, ds - .30), (2 * ix - .1, .9, .5), 'dash', skip='z'); I.box((0, 1.98, ds + .20), (1.1, .56, .14), 'rubb', .03); [I.cyl((x, 2.02, ds + .28), .07, .05, 'chrom', 'z', 7) for x in (.14, .40)]; I.box((0, 1.10, (bk - 2.6) / 2), (2 * ix, .12, bk + 2.6), 'mat', skip='xXy')
    I.box((0, 1.34, (ds + sc) / 2 + .35), (.52, .36, 2.1), 'dash', .05); I.tube([(0, 1.5, ds + 1.0), (0, 1.98, ds + 1.06)], .03, 'rubb', 5); I.lathe((0, 1.95, ds + 1.06), [(0, 0), (.07, .02), (.09, .09), (.06, .16), (0, .18)], 'rubb', 8); I.tube([(.0, 1.55, sc + .35), (0, 1.72, sc - .28)], .045, 'rubb', 5)
    sx = 1.14 if W > 5.5 else 1.08; sw = 1.62 if W > 5.5 else 1.50
    I.box((sx, 1.62, sc), (sw, .34, 1.66), st, .12); I.box((sx, 1.42, sc), (sw * .8, .3, 1.4), 'dash', skip='Y'); [I.box((sx + e * (sw / 2 - .13), 1.74, sc + .05), (.26, .30, 1.5), st, .10) for e in (-1, 1)]; back = lambda y, z, zz: I.box((sx, y, z), zz, st, .12, RX(-15)); I.box((sx, 2.55, sc + .98), (sw, 1.72, .36), st, .13, RX(-13)); [I.box((sx + e * (sw / 2 - .14), 2.50, sc + .90), (.24, 1.4, .34), st, .10, RX(-13)) for e in (-1, 1)]; I.box((sx, 3.66, sc + 1.26), (.78, .42, .24), st, .09, RX(-13)); [I.cyl((sx + e * .2, 3.42, sc + 1.20), .025, .3, 'chrom', 'y', 5, caps='none', rot=RX(-13)) for e in (-1, 1)]
    if not box: ib = ix - .16; I.box((ib / 2, 1.56, bk - (1.9 if her else 3.4)), (ib, .5, 1.5), st, .12, skip='x'); I.box((ib / 2, 2.36, bk - (1.0 if her else 2.5)), (ib, 1.5, .34), st, .12, RX(-14), skip='x'); I.box((ix / 2, 2.62 if her else 1.55, bk - (.35 if her else 1.1)), (ix, .06, 1.1 if her else 2.2), 'mat', skip='xX')
    I.box((.0, belt + 1.06, zfa(yt) + .52), (.62, .20, .06), 'rubb', .03, RX(12)); I.box((sx, ry - .36, zfa(yt) + .78), (1.05, .05, .44), 'dash', .02, RX(10))      # inside mirror, sun visor
    wh = Shape(); R = C['wr']; wh.lathe((0, 0, 0), [(R * .74, -.34), (R * .90, -.34), (R * .985, -.25), (R, -.14), (R, .14), (R * .985, .25), (R * .90, .34), (R * .66, .34), (R * .62, .28)], 'tyr', 18, axis='x')
    if her: wh.lathe((0, 0, 0), [(R * .66, .30), (R * .62, .345), (R * .58, .25), (R * .50, .20), (R * .30, .24), (R * .24, .30), (R * .20, .345), (0, .36)], 'hub', 18, axis='x'); [wh.box(RX(k * 36) @ Vector((.235, R * .44, 0)), (.03, .10, .13), 'well', 0, RX(k * 36), skip='x') for k in range(10)]; [wh.cyl(RX(k * 90 + 20) @ Vector((.29, R * .27, 0)), .035, .05, 'steelg', 'x', 6, caps='top') for k in range(4)]
    elif wag: wh.lathe((0, 0, 0), [(R * .66, .30), (R * .62, .35), (R * .57, .29), (R * .50, .27), (R * .26, .37), (R * .22, .41), (0, .42)], 'hub', 18, axis='x'); [wh.box(RX(k * 30) @ Vector((.325, R * .38, 0)), (.05, R * .20, .05), 'hub', 0, RX(k * 30) @ RZ(18), skip='x') for k in range(12)]
    else: wh.lathe((0, 0, 0), [(R * .66, .30), (R * .62, .345), (R * .56, .16), (R * .42, .10), (R * .30, .14), (R * .24, .24), (0, .25)], pm, 18, axis='x'); [wh.cyl(RX(k * 72) @ Vector((.15, R * .36, 0)), .045, .08, 'steelg', 'x', 6, caps='top') for k in range(5)]
    bx, dfx, drx, gx, ix_, hx, tx, kx = [fixn(s.obj(n, 40, cull=False)) if s.v else None for s, n in ((B, 'bx'), (DF, 'dfx'), (DR, 'drx'), (GR, 'gx'), (I, 'ix'), (HL, 'hx'), (TL, 'tx'), (BK, 'kx'))]
    ground = [q for q in (hx, tx, gx, kx) if q]; [hide_cull(q, also=[body, cab, bon, *([ix_] if q is bx else []), *[t for t in ground if t is not q], *([bx] if q is not bx else [])]) for q in (bx, gx, hx, tx, kx)]; hide_cull(dfx, also=doors['DoorF']); hide_cull(ix_, also=[body]); [hide_cull(drx, also=doors['DoorR'])] if drx else 0
    for q in (body, bx):     # nobody looks from below
        bm = bmesh.new(); bm.from_mesh(q.data); bmesh.ops.delete(bm, geom=[f for f in bm.faces if f.normal.z < -.93 and f.calc_center_median().z < .85], context='FACES'); bm.to_mesh(q.data); bm.free()
    out = {'Body': [body, cab, bx], 'Bonnet': [bon], 'DoorF': [*doors['DoorF'], dfx], 'Grille': [gx], 'Inside': [ix_], 'Head': [hx], 'Tail': [tx], 'Blink': [kx], 'Wheel': [fixn(wh.obj('wx', cull=False))]}
    if four: out['DoorR'] = [*doors['DoorR'], drx]
    ob = {n: join(l, n) for n, l in out.items()}
    for n, o in ob.items():
        if n == 'Wheel': continue
        bm = bmesh.new(); bm.from_mesh(o.data); bmesh.ops.bisect_plane(bm, geom=bm.verts[:] + bm.edges[:] + bm.faces[:], plane_co=(0, 0, 0), plane_no=(-1, 0, 0), clear_outer=True); bm.to_mesh(o.data); bm.free()
    # steering wheel only on the left: own piece, baked where it stands
    sw_ = Shape(); Q = RX(28); c0 = Vector((-sx, 2.42, ds + .62)); sw_.tube([c0 + Q @ Vector((.60 * math.cos(t), .60 * math.sin(t), 0)) for t in np.linspace(0, tau, 17)[:-1]], .045, 'rubb', 4, closed=True); sw_.cyl(c0, .17, .10, 'dash', 'z', 9, rot=Q); [sw_.box(c0 + Q @ RZ(a) @ Vector((.36, 0, -.01)), (.46, .10, .035), 'dash', 0, Q @ RZ(a), skip='x') for a in (4, 176, 270)]; sw_.tube([c0, c0 + Q @ Vector((0, 0, -.75))], .09, 'dash', 6); sw_.box(c0 + Vector((0, .02, -.52)), (.82, .32, .36), 'dash', .04, skip='z'); sw_.box(c0 + Vector((0, .10, -.335)), (.66, .16, .02), 'lens', skip='z'); ob['Steer'] = fixn(sw_.obj('Steer', cull=False)); ob['Steer'].name = 'Steer'
    ex = Shape(); ex.tube([(-.95, .60, L2 - 1.6), (-.95, .58, L2 + .06)], .10, 'steelg', 7, caps=False); ex.cyl((-.95, .58, L2 + .03), .085, .02, 'well', 'z', 7, caps='top')
    if not box: a = Vector((.0, yb + .15, zra(yb) + .20)); b = Vector((-1.05, yt - .75, zra(yt - .75) + .20)); ex.tube([a, b], .025, 'rubb', 3); ex.tube([a.lerp(b, .35) + Vector((.0, -.14, .02)), b + Vector((-.35, -.02, .01))], .020, 'rubb', 3); ex.cyl(a, .075, .12, 'rubb', 'z', 7, caps='top')
    if wag:
        r_ = random.Random(3)
        for k in range(3): ex.tube([(-.75 + (.62 + .05 * k + .06 * r_.random()) * math.cos(t), ry + .27 + .045 * k, 2.9 + (.86 + .04 * k) * math.sin(t) + .10 * r_.random()) for t in np.linspace(.3 * k, .3 * k + 5.7, 11)], .045, 'ropeold', 3, closed=True)
        ex.tube([(-.2, ry + .28, 2.2), (.3, ry + .25, 1.9), (.7, ry + .27, 2.05), (1.0, ry + .2, 2.4)], .040, 'ropeold', 4)
    if her: ex.tube([(1.55, 2.66, -2.75), (1.58, 3.2, -2.55), (1.66, 4.9, -1.85)], .016, 'steelg', 3)      # aerial
    ob['Extra'] = fixn(ex.obj('Extra', cull=False)); ob['Extra'].name = 'Extra'
    for n, o in glass.items():
        bm = bmesh.new(); bm.from_mesh(o.data); bmesh.ops.delete(bm, geom=[f for f in bm.faces if all(abs(v.co.x) < .004 for v in f.verts)], context='FACES'); bmesh.ops.bisect_plane(bm, geom=bm.verts[:] + bm.edges[:] + bm.faces[:], plane_co=(0, 0, 0), plane_no=(-1, 0, 0), clear_outer=True); bmesh.ops.dissolve_limit(bm, angle_limit=.01, verts=bm.verts, edges=bm.edges); bm.to_mesh(o.data); bm.free(); o.name = n; o.data.name = n
        for p in o.data.polygons: p.use_smooth = True
        o.data.set_sharp_from_angle(angle=math.radians(30))
    print(name, {n: tris(o) for n, o in {**ob, **glass}.items()}); return {n: (o, None) for n, o in ob.items()}


if __name__ == '__main__':
    name = sys.argv.pop(1); import car_write
    if name == 'StationWagonB':     # the same car in petrol green: only the colour picture is new
        LIB['maroon'].update(col=(40, 74, 76), bleach=((104, 132, 126), .8), wearcol=(112, 112, 104), scrcol=(112, 130, 126)); reset(); bpy.ops.wm.open_mainfile(filepath=f'{BL}/StationWagon.blend')
        for o in bpy.data.objects:
            for q in o.material_slots if o.type == 'MESH' else ():
                if q.material and q.material.name.startswith('maroon'): q.material = MATS.get('new') or MATS.setdefault('new', MAT('maroon'))
        bpy.ops.wm.save_as_mainfile(filepath=f'{BL}/StationWagonB.blend')
    steps(name, {}, {'Inside': .62 if name == 'HerCar' else .45, 'Wheel': 1.15, 'Head': 1.3, 'Tail': 1.2, 'Blink': 1.2, 'Steer': .8, 'Extra': .6, 'Bonnet': .95}, lambda o: car_write.go(name, o), made=lambda: make(name), mirror=('Body', 'Inside', 'Bonnet', 'Grille'), margin=.002)
