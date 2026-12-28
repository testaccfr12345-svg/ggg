# Set Wood: shelf with pigeonholes, type cabinet, imposing table, drying rack, black beams, skylight, boards. python wood.py uv|C|N|R|write
from surfs5 import *
from paper import SW, SH, NX, NY, SX0, SY0
U = {}; B = {}
surf('beamb', col=(58, 50, 44), rough=.66, photo='wood_cabinet_worn_long', gdir='v', pmix=.95, psat=.25, tile=2.6, hd=.03, wear=.7, wearcol=(108, 88, 68), grime=.6, dust=.6, dustcol=(112, 104, 92), big=.2, round=.05, scr=.2, scrcol=(120, 98, 74))
surf('oak5', col=(112, 82, 54), rough=.5, photo='wood_cabinet_worn_long', gdir='v', pmix=.9, psat=.45, tile=3.0, hd=.008, wear=.7, wearcol=(156, 124, 86), grime=.8, foot=.35, dust=.3, scr=.25, scrcol=(160, 128, 92))
surf('oakin', 'oak5', col=(82, 60, 42), dust=.6); surf('stone5', col=(92, 94, 94), rough=.32, photo='concrete_wall_006' if os.path.exists(f'{SRC}/concrete_wall_006') else 'worn_plaster_wall', pmix=.35, psat=0, tile=3, scr=.6, scrcol=(134, 134, 130), grime=.6, grimecol=(30, 40, 62), drip=0, big=.12)
surf('ironw', col=(166, 164, 152), rough=.5, photo='green_metal_rust', pmix=.5, psat=0, tile=3, hd=.008, wear=.7, wearcol=(84, 70, 58), rust=.36, drip=.5, grime=.8, dust=.4); surf('lead5', col=(98, 102, 104), rough=.5, photo='green_metal_rust', pmix=.4, psat=0, tile=2.4, hd=.01, wear=.5, wearcol=(136, 138, 138), grime=.6, drip=.3, dust=.5)
surf('letters', col=(60, 48, 38), rough=.5, grime=.3, drip=0, round=0)


@unit(U, 'Pigeon', floor=True, wall=True, dens=lambda c, n: .9 if c[2] > 1.1 else .55)
def _(s):
    W = NX * SW; D = 1.3; T = .06; top = SY0 + (NY - .5) * SH + .12; b0 = SY0 - SH / 2 + SH / 2 - .06
    s.box((0, (top + .3) / 2 + .02, .03), (W + .16, top - .3, .06), 'oakin', skip='z')
    for i in range(NX + 1):
        e = i in (0, NX); x = SX0 + SW * i; s.box((x, (top + .10) / 2 if e else (top + SY0) / 2, D / 2), (.12 if e else T, top - .10 if e else top - SY0, D - (0 if e else .04)), 'oak5@y', .012, skip='z' + ('y' if e else ''))
    for j in range(NY): y = SY0 + SH * j + .0; s.box((0, y + (.03 if j < NY else -.02) + .0, D / 2 + .01), (W + .02, T + (.02 if j in (0, NY) else 0), D), 'oak5', .012, skip='zxX')
    s.box((0, top + .08, D / 2 + .05), (W + .50, .14, D + .24), 'oak5', .03, skip='z'); s.box((0, top - .04, D / 2 + .03), (W + .28, .12, D + .10), 'oak5', .03, skip='z')
    s.box((0, .39, D / 2 + .01), (W + .10, .62, D - .04), 'oak5', .015, skip='zy'); s.box((0, .10, D / 2 + .03), (W + .26, .20, D + .06), 'oak5', .03, skip='zy')
    for x in (-2.75, 0, 2.75): s.box((x, .42, D - .01), (2.4, .28, .06), 'oak5', .02, skip='z'); s.box((x, .42, D + .035), (.5, .10, .03), 'brass5', .01, skip='z')
    s.touch((0, 3.2, 1.3), 2.0, .4, ['oak5'])


@unit(U, 'Cabinet', floor=True, dens=lambda c, n: .8 if n[2] > .5 or n[1] > .4 else .5)
def _(s):
    W, D = 4.6, 2.3; H = 3.55
    for x in (-W / 2 + .06, W / 2 - .06): s.prism([(-D / 2, 0), (D / 2, 0), (D / 2, 3.45), (-D / 2, 4.15)], x - .06, x + .06, 'oak5@y', plane='zy', bev=.02)
    s.box((0, .16, 0), (W - .1, .32, D - .1), 'oak5', skip='yxX'); s.box((0, H / 2, -D / 2 + .04), (W - .1, H, .06), 'oakin', skip='xX')
    s.box((0, 1.8, D / 2 - .16), (W - .24, 3.2, .04), 'hole5', skip='zxXyY')
    for i in range(8):
        y = .52 + i * .37
        if i == 5: continue
        s.box((0, y, D / 2 - .06), (W - .30, .33, .12), 'oak5', .02, skip='z')
        for x in (-1.1, 1.1): s.box((x, y - .02, D / 2 + .025), (.52, .15, .06), 'brass5', .02, skip='z'); s.box((x, y - .055, D / 2 + .035), (.42, .05, .05), 'hole5', skip='zyY')
    # sloping top with a case of letters in it
    a = math.degrees(math.atan2(.70, 2.3)); R = RX(a); c = (0, 3.86, 0); s.box(c, (W, .08, 2.40), 'oak5', .02, rot=R)
    for sx in (-1, 1): s.box(tuple(Vector(c) + R @ Vector((sx * 1.62, .11, 0))), (.07, .18, 2.0), 'oak5', .015, rot=R)
    for z in (-.97, .97): s.box(tuple(Vector(c) + R @ Vector((0, .11, z))), (3.2, .18, .07), 'oak5', .015, rot=R)
    p = Vector(c) + R @ Vector((0, .10, 0)); v = [tuple(p + R @ Vector(q)) for q in ((-1.6, 0, .95), (1.6, 0, .95), (1.6, 0, -.95), (-1.6, 0, -.95))]; s.add(v, [(0, 1, 2, 3)], 'letters'); s.decal('lettercase', tuple(p), (3.2, 1.9), face='+y', normal=tuple(R @ Vector((0, 1, 0))), only=['letters'], depth=.05); s.box(tuple(Vector(c) + R @ Vector((0, .10, 1.12))), (W - .2, .14, .06), 'oak5', .015, rot=R)
    s.box((2.0, 3.92 - .2, .55), (.34, .10, .9), 'lead5', .01, rot=R)


@unit(U, 'Case', dens=lambda c, n: 1.1 if n[1] > .5 else .6)
def _(s):
    w, d, h = 3.2, 1.9, .2
    s.box((0, .025, 0), (w - .02, .04, d - .02), 'oakin'); quad(s, (0, .09, 0), w - .1, d - .1, 'letters', '+y'); s.decal('lettercase', (0, .09, 0), (w - .1, d - .1), face='+y', only=['letters'], depth=.02)
    for x in (-1, 1): s.box((x * (w / 2 - .03), h / 2, 0), (.06, h, d), 'oak5', .01)
    for z in (-1, 1): s.box((0, h / 2, z * (d / 2 - .03)), (w - .1, h, .06), 'oak5', .01, skip='xX')
    s.box((0, h / 2, 0), (.05, h - .02, d - .1), 'oak5'); [s.box((x, .11, d / 2 + .02), (.42, .13, .05), 'brass5', .015, skip='z') for x in (-.9, .9)]


@unit(U, 'Imposing', floor=True, dens=lambda c, n: .9 if n[1] > .5 else .55)
def _(s):
    W, D = 6.0, 3.2; s.box((0, 2.86, 0), (W, .28, D), 'stone5', .04); s.box((0, 2.66, 0), (W - .2, .14, D - .2), 'oak5', .02)
    for x in (-W / 2 + .32, W / 2 - .32):
        for z in (-D / 2 + .32, D / 2 - .32): s.box((x, 1.3, z), (.38, 2.6, .38), 'oak5@y', .04, skip='yY')
    for x in (-1.32, 1.32): s.box((x, 2.32, D / 2 - .16), (2.4, .50, .12), 'oak5', .02); s.box((x, 2.32, D / 2 - .07), (.6, .12, .05), 'brass5', .015, skip='z')
    s.box((0, 2.32, -D / 2 + .2), (W - .6, .5, .08), 'oak5', skip='xX'); s.box((0, .62, 0), (W - .5, .10, D - .5), 'oakin', .02)
    for x in (-1.9, -.6): s.box((x, .92, .1), (1.0, .5, 1.6), 'oakin', .02)
    s.box((1.5, .78, 0), (1.9, .22, 1.5), 'lead5', .02, rot=RY(4))
    # on the stone: a frame with bars, mallet, keys
    f = [(-1.5 + x, z) for x, z in rrect(2.3, 1.8, .04, 1)]; g = [(-1.5 + x, z) for x, z in rrect(2.06, 1.56, .02, 1)]; s.loft([(g, 3.0), (g, 3.12), (f, 3.12), (f, 3.0)][::-1], 'steel5', plane='xz')
    for i in range(6): s.box((-1.5, 3.04, -.62 + i * .24), (1.9 - (i % 3) * .3, .08, .11), 'lead5' if i % 2 else 'oak5', .01, skip='y')
    s.cyl((1.7, 3.14, .3), .15, .42, 'oak5', 'x', 10, bev=.03); s.cyl((1.7, 3.10, .75), .05, .85, 'oak5', 'z', 8)


@unit(U, 'Rack', floor=True, dens=lambda c, n: .7)
def _(s):
    W, D, H = 3.2, 2.5, 5.4
    for x in (-W / 2, W / 2):
        for z in (-D / 2, D / 2): s.box((x, H / 2 + .15, z), (.12, H - .3, .12), 'pblue', .015, skip='y')
        s.box((x, .32, 0), (.12, .12, D), 'pblue', .015, skip='zZ'); s.box((x, H - .06, 0), (.12, .12, D + .12), 'pblue', .015)
        for z in (-D / 2, D / 2): s.lathe((x, .15, z), [(0, -.05), (.15, -.05), (.15, .05), (0, .05)], 'black5', 10, axis='x')
    for z in (-D / 2, D / 2): s.box((0, H - .06, z), (W, .10, .08), 'pblue', .015, skip='xX'); s.box((0, .32, z), (W, .10, .08), 'pblue', .015, skip='xX')


@unit(U, 'RackTray', dens=lambda c, n: .4)
def _(s):
    W, D = 3.1, 2.5
    for z in (-D / 2, D / 2): s.cyl((0, 0, z), .028, W, 'steel5', 'x', 4, caps='none')
    for x in (-1.5, -.75, 0, .75, 1.5): s.cyl((x, 0, 0), .018, D, 'steel5', 'z', 3, caps='none')


def beam(s, L, w, h, seed, n, mat='beamb@x'):
    """old squared timber: axe marks, never quite straight, chamfered edges, upper side = 0"""
    r = random.Random(seed); c = [(-w / 2, -.02), (-w / 2, -h + .13), (-w / 2 + .12, -h), (w / 2 - .13, -h), (w / 2, -h + .12), (w / 2, -.02), (w / 2 - .02, 0), (-w / 2 + .02, 0)]; rings = []
    for i in range(n + 1): dy = .05 * math.sin(i * 1.1 + seed); dz = .05 * math.sin(i * .7 + seed * 2); rings.append(([(z + dz * (y < -.1) + r.uniform(-.035, .035), y + (dy + r.uniform(-.035, .035)) * (y < -.1)) for z, y in c], -L / 2 + L * i / n))
    s.loft(rings, mat, plane='zy', caps='both')


@unit(B, 'BeamA', cull=False, dens=lambda c, n: .30 if n[1] > .6 else .62)
def _(s):
    beam(s, 10, 1.0, 1.25, 3, 7)
    for x in (-3.4, 2.1): s.cyl((x, -.6, .52), .09, .08, 'pcast', 'z', 6, caps='top'); s.box((x, -.6, .50), (.42, .42, .04), 'pcast', .01, skip='z')
    s.tube([(1.0, -1.22, .1), (1.0, -1.36, .1), (1.08, -1.42, .1), (1.12, -1.36, .1)], .02, 'steel5', 4)


@unit(B, 'Post', floor=True, dens=lambda c, n: .55)
def _(s):
    q = Shape(); beam(q, 9.2, 1.05, 1.05, 8, 6, 'beamb@y'); s.join(q, (-.525, 5.2, 0), RZ(90)); s.box((0, .32, 0), (1.6, .64, 1.6), 'stone5', .06, skip='y')
    for y in (1.4, 9.2): s.box((0, y, 0), (1.18, .28, 1.18), 'pcast', .02, skip=''); [s.cyl((x, y, .60), .07, .06, 'steel5', 'z', 6, caps='top') for x in (-.3, .3)]


@unit(B, 'Brace', cull=False, dens=lambda c, n: .55)
def _(s): q = Shape(); beam(q, 4.1, .66, .72, 5, 4); s.join(q, (1.36, -1.36, 0), RZ(45)); [s.cyl((x, y, .38), .06, .08, 'pcast', 'z', 6) for x, y in ((.55, -2.35), (2.45, -.45))]


@unit(B, 'SkyFrame', dens=lambda c, n: .55)
def _(s):
    A, B = 5.2, 7.4; o = lambda k: [(x, z) for x, z in rrect(A + k, B + k, .02, 1)]
    s.loft([(o(.9), -.02), (o(.9), .10), (o(.44), .16), (o(.36), .82), (o(.50), .86), (o(.50), .98), (o(.10), .98), (o(0), .86), (o(0), -1.2)][::1], 'lead5', plane='xz'); s.loft([(o(0), .84), (o(0), -1.2)], 'ironw', plane='xz') if False else None
    for x in (-A / 2, A / 2): s.prism([(-B / 2 - .1, .95), (B / 2 + .1, .95), (0, 2.05)], x - (.12 if x < 0 else 0), x + (.0 if x < 0 else .12), 'ironw', plane='zy', bev=.0)
    s.box((0, 2.04, 0), (A + .24, .12, .22), 'ironw', .02)


def wing(s, sg):
    A = 5.2; a = math.atan2(1.05, 3.72); L = 3.90; R = RX(math.degrees(a) * sg); T = lambda x, t: tuple(Vector((x, 2.10, 0)) + R @ Vector((0, .0, sg * t)))
    for i in range(5): x = -A / 2 + A * i / 4; s.box(T(x, L / 2 + .06), (.13 if i in (0, 4) else .08, .15 if i in (0, 4) else .11, L), 'ironw', .012, rot=R)
    for t in (.10, L * .5, L + .0): s.box(T(0, t), (A + .09, .12 if t != L * .5 else .07, .13 if t != L * .5 else .08), 'ironw', .012, rot=R)
    if sg > 0: s.box(tuple(Vector(T(0, L - .2)) + Vector((0, -.16, 0))), (.5, .06, .16), 'steel5', .01, rot=R); s.tube([tuple(Vector(T(0, L - .22)) + Vector((0, -.18, 0))), tuple(Vector(T(0, L - .35)) + Vector((0, -.55, 0))), tuple(Vector(T(.0, L - .75)) + Vector((0, -.75, 0)))], .03, 'steel5', 5)


@unit(B, 'WingA', cull=False, dens=lambda c, n: .6)
def _(s): wing(s, 1)


@unit(B, 'WingB', cull=False, dens=lambda c, n: .6)
def _(s): wing(s, -1)


@unit(B, 'Skid', floor=True, dens=lambda c, n: .4)
def _(s):
    for x in (-1.8, 0, 1.8): s.box((x, .16, 0), (.30, .32, 3.2), 'oakin', .02, skip='y')
    for i in range(5): s.box((0, .38, -1.36 + i * .68), (4.1, .10, .58), 'oakin', .015)


@unit(U, 'CanA', floor=True, dens=lambda c, n: 1.1)
def _(s):
    s.lathe((0, 0, 0), [(.0, 0), (.33, 0), (.35, .02), (.33, .05), (.33, .62), (.35, .65), (.35, .70), (.32, .72), (.31, .68), (0, .68)], 'tin5', 18); s.decal('cancan', (0, .34, .33), (.62, .50), only=['tin5'], depth=.33)
    s.tube([(-.35, .52, 0), (-.30, .30, .26), (0, .18, .37), (.30, .30, .26), (.35, .52, 0)], .012, 'steel5', 4, caps=False)


@unit(U, 'CanOpen', floor=True, dens=lambda c, n: 1.1)
def _(s):
    s.lathe((0, 0, 0), [(.0, 0), (.33, 0), (.35, .02), (.33, .05), (.33, .62), (.35, .65), (.35, .70), (.32, .70), (.31, .48), (0, .47)], 'tin5', 18); s.lathe((0, .475, 0), [(.31, 0), (.2, .02), (0, .0)], 'inkblue', 14); s.decal('cancan', (0, .34, .33), (.62, .50), only=['tin5'], depth=.33); s.box((.12, .82, 0), (.16, 1.0, .02), 'steel5', .005, rot=RZ(-22)); s.box((.31, 1.30, 0), (.17, .42, .07), 'oak5', .02, rot=RZ(-22))
surf('tin5', col=(60, 82, 112), rough=.34, chrome=.12, wear=.22, wearcol=(156, 156, 150), grime=.6, rust=.14, drip=.35, dripcol=(20, 30, 60), dust=.3)


def writer(o):
    with bpy.data.libraries.load(f'{BL}/Beam.blend') as (a, b): b.objects = [n for n in B]
    for q in b.objects: bpy.context.scene.collection.objects.link(q); o[q.name] = finish(q, 'Beam')
    S = {'set': 'Beam'}; I = Matrix.Identity(4); W = {'attrs': {'Kind': 'wood'}}; one = lambda n: copies([(o[n], I)], n + '_1')
    write('BeamBlack10', {'Beam': (one('BeamA'), S)}, pivot='middle of the upper side', note='old black beam, 10 long along x', **W)
    write('BeamBlack20', {'Beam': (copies([(o['BeamA'], place(-4.98)), (mirrored(o['BeamA']), place(4.98))], 'Beam20'), S)}, pivot='middle of the upper side', note='20 long along x', **W)
    p = o['Post']; a = copies([(p, I)], 'PostLow'); b = copies([(p, Matrix.Translation(P(0, 19.9, 0)) @ (CONV @ RX(180) @ CONV.inverted()).to_4x4())], 'PostHigh')
    bm = bmesh.new(); bm.from_mesh(b.data); bmesh.ops.delete(bm, geom=[f for f in bm.faces if f.calc_center_median().z > 19.0], context='FACES'); bm.to_mesh(b.data); bm.free()
    lo, hi = bounds(b); write('BeamBlackPost', {'Post': (copies([(a, I), (b, Matrix.Translation(P(0, 18.72 - float(hi[1]), 0)))], 'PostAll'), S)}, colliders=[((0, 9.4, 0), (1.3, 18.8, 1.3))], tags=['cover'], note='for a room of 20: stands under BeamBlack (upper end 18.72)', **W)
    write('BeamBlackBrace', {'Brace': (o['Brace'], S)}, pivot='inner corner: post side x = 0, underside of the beam y = 0; runs to +x and down', note='corner brace, turn it for the other side', **W)
    F = S; S = {'set': 'Wood'}
    write('TypeCabinet', {'Cabinet': (o['Cabinet'], S), 'Drawer': (copies([(o['Case'], place(0, 2.22, .16, 0, None, (1.32, 1.4, 1.0)))], 'Dr'), S)}, colliders=[((0, 1.95, 0), (4.6, 3.9, 2.3))], hinges=[{'mesh': 'Drawer', 'at': (0, 0, 0), 'slide': [0, 0, 1.5], 'note': 'a case of letters that comes out'}], tags=['cover'], note='low cover 3.45 high at the front', **W)
    write('TypeCase', {'Case': (one('Case'), S)}, colliders=[((0, .1, 0), (3.2, .2, 1.9))], **W); write('ImposingTable', {'Table': (o['Imposing'], S)}, colliders=[((0, 2.8, 0), (6.0, .5, 3.2)), ((0, .7, 0), (5.6, 1.1, 2.8)), ((-2.68, 1.4, 0), (.5, 2.8, 3.0)), ((2.68, 1.4, 0), (.5, 2.8, 3.0))], tags=['cover'], attrs={'Kind': 'stone'}, note='stone table for making up the pages')
    if os.path.exists(f'{BL}/Paper.blend'):
        with bpy.data.libraries.load(f'{BL}/Paper.blend') as (a, b): b.objects = ['Print']
        q = b.objects[0]; bpy.context.scene.collection.objects.link(q); finish(q, 'Paper'); r = random.Random(4); T = [(o['Rack'], I)]; N = []
        for i in range(12):
            y = .55 + i * .40; T.append((o['RackTray'], place(0, y, 0)))
            if i not in (4, 9): N.append((q, place(r.uniform(-.2, .2), y + .045, r.uniform(-.1, .1), 90 * 0 + r.uniform(-3, 3))))
        write('DryingRack', {'Rack': (copies(T, 'RackAll'), S), 'Sheets': (copies(N, 'Sheets'), {'set': 'Paper'})}, colliders=[((0, 2.75, 0), (3.4, 5.5, 2.7))], attrs={'Kind': 'metal'}, note='wet prints dry here')
    g = {}
    for n, sg in (('GlassA', 1), ('GlassB', -1)):
        s = Shape(); a = math.degrees(math.atan2(1.05, 3.72)) * sg; R = RX(a); c = Vector((0, 2.10, 0)) + R @ Vector((0, .01, sg * 2.0)); s.box(tuple(c), (5.2, .04, 3.8), 'hole5', rot=R); g[n] = s.obj(n, cull=False)
    G = {'color': [120, 134, 138], 'material': 'Glass', 'transparency': .55}
    write('Skylight', {'Frame': (o['SkyFrame'], F), 'WingA': (o['WingA'], F), 'GlassA': (g['GlassA'], G), 'WingB': (o['WingB'], F), 'GlassB': (g['GlassB'], G)}, colliders=[((-2.85, .45, 0), (.5, .9, 8.2)), ((2.85, .45, 0), (.5, .9, 8.2)), ((0, .45, 3.95), (5.2, .9, .5)), ((0, .45, -3.95), (5.2, .9, .5))],
          hinges=[{'mesh': 'WingA', 'with': ['GlassA'], 'at': (0, 2.10, 0), 'axis': [1, 0, 0], 'open': -112, 'note': 'the wing at +z folds up over the ridge; the way down is 5.2 x 3.7', 'collider': ((0, 1.55, 1.9), (5.2, .3, 3.9))}], attrs={'Kind': 'glass'}, pivot='middle of the hole, y 0 = upper side of the roof', note='hole in the roof 5.2 x 7.4; the frame goes 1.2 down into it (thickness of the roof). The wing at -z stays shut: give it a box ((0, 1.55, -1.9), (5.2, .3, 3.9))')
    q = [(o['CanA'], place(-.55, 0, -.1, 10)), (o['CanA'], place(.25, 0, -.35, -30)), (o['CanOpen'], place(.62, 0, .32, 24)), (o['CanA'], place(-.18, .70, -.2, 64))]; write('InkCans', {'Cans': (copies(q, 'Cans'), S)}, colliders=[((0, .5, -.05), (1.7, 1.0, 1.2))], attrs={'Kind': 'metal'}, note='tins of blue ink: the same blue as the press and the name on the wall')


if __name__ == '__main__':
    if 'beam' in sys.argv: sys.argv.remove('beam'); steps('Beam', B, {}, None, margin=.004)
    else: steps('Wood', U, {}, writer, margin=.004)
