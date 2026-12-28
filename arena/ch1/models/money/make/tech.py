# Set Tech (1024): counting machine, old monitor, keyboard, mouse, laptop, door keypad, server rack, wall of camera monitors. python tech.py uv|C|N|R|write
from surfs import *
surf('plastic', col=(170, 162, 140), rough=.46, big=.10, wear=.12, wearcol=(196, 190, 172), scr=.25, scrcol=(120, 112, 96), grime=.7, grimecol=(58, 48, 34), drip=.08, dust=.35, round=.03, ao=.5)          # yellowed by the years
surf('plastic2', 'plastic', col=(152, 146, 130))
surf('grey', col=(60, 62, 66), rough=.48, wear=.3, wearcol=(110, 110, 108), scr=.3, scrcol=(104, 104, 102), grime=.6, grimecol=(20, 19, 18), drip=.05, dust=.45, round=.025)
surf('dark', col=(33, 34, 37), rough=.50, wear=.35, wearcol=(84, 84, 82), scr=.35, scrcol=(76, 76, 76), grime=.5, drip=0, dust=.4, round=.02)
surf('rackpaint', col=(38, 40, 44), rough=.42, photo='blue_metal_plate', pmix=.3, psat=0, tile=6, hd=.003, wear=.45, wearcol=(110, 108, 102), scr=.6, scrcol=(88, 88, 86), grime=.6, drip=.15, dust=.6, foot=.35, round=.02)
surf('face', col=(34, 35, 37), rough=.5, wear=.2, wearcol=(80, 80, 80), grime=.55, drip=0, dust=0, round=.012, ao=.6)
surf('magnesium', col=(38, 39, 42), rough=.55, wear=.35, wearcol=(96, 94, 90), scr=.25, scrcol=(74, 74, 74), grime=.35, drip=0, dust=.12, round=.012, fine=.0009)
surf('caseg', col=(74, 78, 78), rough=.48, photo='blue_metal_plate', pmix=.3, psat=0, tile=4, hd=.003, wear=.5, wearcol=(128, 126, 118), scr=.5, scrcol=(116, 116, 110), rust=.10, grime=.6, drip=.25, dust=.6, round=.02)
surf('postz', col=(116, 118, 114), rough=.44, photo='blue_metal_plate', pmix=.35, psat=0, tile=3, hd=.003, wear=.3, wearcol=(150, 150, 146), rust=.2, scr=.4, grime=.6, drip=.2, dust=.5)
surf('fan', col=(196, 190, 170), rough=.4, grime=.6, drip=0, round=.01)
surf('cable', col=(26, 26, 28), rough=.55, grime=.3, drip=0, dust=.3, round=0)
surf('cableblue', 'cable', col=(44, 72, 104)); surf('cablegrey', 'cable', col=(126, 122, 108)); surf('cableyel', 'cable', col=(150, 122, 50))
surf('tape', col=(196, 188, 160), rough=.7, grime=.4, drip=0, round=0)
surf('keycap', col=(150, 146, 134), rough=.42, wear=.5, wearcol=(186, 182, 168), grime=.8, grimecol=(26, 22, 18), drip=0, round=.012)
U = {}


def bulge(s, w, h, at, d, mat, n=5):
    """curved glass that looks to +z"""
    s.grid(lambda u, v: (at[0] + (u - .5) * w, at[1] + (v - .5) * h, at[2] + d * (1 - ((2 * u - 1) ** 2 + (2 * v - 1) ** 2) / 2)), n, n - 1, mat)


# ---------------------------------------------------------------- counting machine, 1.5 x 1.3 x 1.36
@unit(U, 'Counter', floor=True, dens=lambda c, n: 1.5 if n[2] > .3 or n[1] > .3 else .55 if n[2] < -.5 or n[1] < -.4 else 1)
def _(s):
    cheek = [(-.60, .03), (.62, .03), (.70, .10), (.70, .24), (.56, .56), (.40, .94), (.26, 1.08), (-.24, 1.27), (-.50, 1.27), (-.62, 1.14)]
    for x in (-1, 1): s.prism(cheek, x * .62, x * .75, 'grey', plane='zy', bev=.03)
    s.box((0, .10, .04), (1.26, .16, 1.20), 'plastic', .02, skip='xXy'); s.prism([(.18, .16), (.68, .16), (.69, .24), (.18, .20)], -.62, .62, 'plastic', plane='zy', caps='none')
    s.prism([(-.60, .16), (.10, .16), (.06, .62), (.42, .64), (.43, .70), (.25, 1.05), (.12, 1.05), (.02, .94), (-.36, .80), (-.44, 1.24), (-.58, 1.24)], -.62, .62, 'plastic', plane='zy', caps='none')
    # panel: sloped front with display and keys
    n = Vector((0, .47, .88)).normalized(); s.decal('counterpanel', (0, .875, .34), (1.22, .40), normal=tuple(n), depth=.06, only=['plastic'])
    for x in (-.45, .45): s.box((x, .985, -.14), (.05, .22, .44), 'grey', .012, RX(-20))     # guides of the notes on top
    for x in (-.28, .28): s.cyl((x, .36, .26), .055, .10, 'machined', 'x', 10)
    s.cyl((0, .36, .26), .03, .62, 'machined', 'x', 8, caps='none')
    s.tube([(-.62, 1.18, -.36), (-.62, 1.33, -.38), (-.55, 1.37, -.38), (.55, 1.37, -.38), (.62, 1.33, -.38), (.62, 1.18, -.36)], .035, 'dark', 7)
    for x in (-.55, .55):
        for z in (-.45, .5): s.cyl((x, .02, z), .06, .04, 'rubber', 'y', 8, caps='none')
    s.decal('vents', (-.752, .70, -.10), (.5, .3), '-x', only=['grey']); s.decal('vents', (.752, .70, -.10), (.5, .3), '+x', only=['grey'])


@unit(U, 'FanWheel')
def _(s):   # one of two, axis x, middle 0
    s.cyl((0, 0, 0), .07, .09, 'fan', 'x', 10)
    for i in range(9):
        a = tau * i / 9; p = [(.06, 0), (.13, .22), (.19, .52), (.215, .85)]; q = [Vector((0, r * math.cos(a + b), r * math.sin(a + b))) for r, b in p]
        v = [w + Vector((x, 0, 0)) for w in q for x in (-.04, .04)]; f = [(2 * k, 2 * k + 1, 2 * k + 3, 2 * k + 2) for k in range(3)]; s.add(v, f, 'fan'); s.n -= 1; s.backside(v, f, 'fan', .012)


@unit(U, 'CounterNotes', cull=False)
def _(s):   # the notes in the tray on top and the ones that lie below
    pass


# ---------------------------------------------------------------- old monitor 1.5 x 1.5 x 1.5
@unit(U, 'Crt', floor=True, dens=lambda c, n: 1.35 if c[2] > .55 else .55 if n[2] < -.5 or n[1] < -.4 else .8)
def _(s):
    o = rrect(1.52, 1.24, .09, 2, 0, .86); i1 = rrect(1.24, .97, .08, 2, 0, .90); i2 = rrect(1.14, .87, .10, 2, 0, .90)
    s.loft([(o, .36), (o, .62), (inset(o, .05), .68)], 'plastic'); s.ring(inset(o, .05), i1, .68, 'plastic'); s.loft([(i1, .68), (i2, .60)], 'plastic2')
    b1 = rrect(1.44, 1.16, .10, 2, 0, .86); b2 = rrect(1.20, .98, .12, 2, 0, .84); b3 = rrect(.80, .66, .12, 2, 0, .78)
    s.ring(o, b1, .36, 'plastic', back=True); s.loft([(b3, -.80), (b2, -.40), (b1, .02), (b1, .36)], 'plastic', caps='foot')
    s.decal('vents', (0, 1.42, -.05), (.95, .34), '+y', only=['plastic'], depth=.12, rot=90); [s.decal('vents', (x, .9, -.12), (.42, .5), f, only=['plastic'], depth=.16) for x, f in ((-.70, '-x'), (.70, '+x'))]
    for k in range(4): s.box((.30 + k * .10, .335, .685), (.07, .035, .03), 'plastic2', .008, skip='z')
    s.cyl((.60, .335, .69), .035, .03, 'grey', 'z', 9, caps='top'); s.box((-.50, .335, .682), (.22, .05, .012), 'dark', skip='z')
    s.lathe((0, 0, 0), [(.50, 0), (.50, .035), (.40, .075), (.22, .10), (.20, .26)], 'plastic', 18)
    s.tube([(.12, .55, -.80), (.14, .50, -.95), (.18, .10, -1.02), (.22, .03, -1.00)], .03, 'cable', 5)


@unit(U, 'CrtGlass', cull=False)
def _(s): bulge(s, 1.16, .89, (0, .90, .60), .055, 'hole')


@unit(U, 'Keyboard', floor=True)
def _(s):
    s.prism([(-.27, 0), (.27, 0), (.27, .045), (-.23, .115), (-.27, .11)], -.77, .77, 'plastic', plane='zy', bev=.012)
    for j in range(5): z = -.175 + j * .092; y = .108 - (z + .23) * .14; s.box((0, y, z), (1.42, .05, .082), 'plastic2', .010, RX(7 - j * 1.5), skip='y')
    s.decal('keyboard', (0, .10, .008), (1.42, .465), normal=(0, 1, .14), depth=.09, only=['plastic2']); s.tube([(.45, .08, -.27), (.46, .07, -.42), (.60, .02, -.60), (.90, .02, -.66)], .022, 'cable', 5)


@unit(U, 'Mouse', floor=True)
def _(s):
    s.grid(lambda u, v: (.105 * math.cos(tau * u) * math.cos(v * math.pi / 2 * .98) ** .55, .095 * math.sin(v * math.pi / 2) * (1 + .15 * math.sin(tau * u)), -.18 * math.sin(tau * u) * math.cos(v * math.pi / 2 * .98) ** .55), 12, 4, 'plastic', closed_u=True, flip=False)
    s.box((0, .078, -.10), (.008, .02, .12), 'dark'); s.tube([(0, .04, -.17), (.02, .02, -.35), (-.10, .02, -.55), (-.05, .02, -.75)], .015, 'cable', 4)


# ---------------------------------------------------------------- laptop: a thick black work machine. Hinge at (0, .07, -.40)
LAP = (0, .075, -.40)


@unit(U, 'LapBase', floor=True)
def _(s):
    s.prism(rrect(1.20, .82, .04, 2), .012, .078, 'magnesium', plane='xz', bev=.012); s.decal('lapkeys', (0, .08, .10 - .19), (1.04, .375), '+y', depth=.03, only=['magnesium'])
    s.box((0, .0795, .245), (.34, .004, .19), 'dark', skip='y'); s.box((0, .080, .135), (.34, .006, .026), 'grey', skip='y'); s.touch((-.32, .08, .30), .22, .55, ['magnesium']); s.touch((.32, .08, .30), .22, .55, ['magnesium'])
    for x in (-.42, .42): s.cyl((x, .078, -.40), .026, .13, 'dark', 'x', 8)
    for z in (-.22, .0): s.box((.601, .045, z), (.006, .03, .12), 'hole', skip='x'); s.box((-.601, .045, z), (.006, .03, .10), 'hole', skip='X')


@unit(U, 'LapLid')
def _(s):   # stands open, 105 degrees from shut
    R = RX(-15); q = lambda x, y, z: tuple(Vector(LAP) + R @ Vector((x, y, z)))
    s.prism(rrect(1.20, .80, .04, 2, 0, .41), -.045, .0, 'magnesium', at=LAP, rot=R, bev=.012); s.ring(rrect(1.12, .72, .01, 1, 0, .42), rrect(1.02, .62, .01, 1, 0, .43), .004, 'dark', at=LAP, rot=R)
    s.touch(q(0, .8, -.04), .3, .4, ['magnesium'])


@unit(U, 'LapGlass', cull=False)
def _(s): R = RX(-15); s.prism(rrect(1.03, .63, 0, 1, 0, .43), .001, .003, 'hole', at=LAP, rot=R, caps='top')


# ---------------------------------------------------------------- keypad beside a door: back at z 0, 0.54 x 0.90
@unit(U, 'Keypad', wall=True)
def _(s):
    s.prism([(0, -.45), (.13, -.45), (.17, -.38), (.17, .32), (.12, .45), (0, .45)], -.27, .27, 'caseg', plane='zy', bev=.015); s.box((0, .355, .15), (.40, .13, .05), 'dark', .01, skip='z')
    s.box((0, .455, .12), (.58, .03, .26), 'caseg', .008); [s.box((x, .30, .11), (.02, .32, .20), 'caseg', .006) for x in (-.28, .28)]
    for i in range(12): s.box((-.145 + (i % 3) * .145, .19 - (i // 3) * .145, .180), (.115, .115, .035), 'keycap', .012, skip='z')
    s.decal('padkeys', (0, -.0275, .198), (.435, .58), '+z', depth=.012, only=['keycap']); [s.cyl((x, y, .172), .018, .012, 'machined', 'z', 6, caps='top') for x in (-.23, .23) for y in (-.40, .27)]
    s.tube([(0, -.45, .07), (0, -.62, .07), (.02, -.80, .03)], .035, 'cable', 6)


# ---------------------------------------------------------------- rack: 2.05 x 6.7 x 2.7, faces 1.72 wide
RW, RH, RD = 2.05, 6.7, 2.7


@unit(U, 'RackSide', floor=False)
def _(s):   # one side wall, the other one is the same turned
    s.box((1.0, RH / 2 + .05, 0), (.05, RH - .25, RD), 'rackpaint', .012)
    for z in (-1.1, 0, 1.1): s.box((.965, RH / 2, z), (.04, RH - .5, .10), 'rackpaint', skip='X')


@unit(U, 'RackTop', floor=False)
def _(s):   # lid; also the foot
    s.box((0, 0, 0), (RW, .16, RD), 'rackpaint', .015); s.decal('vents', (0, .08, .55), (1.3, .7), '+y', only=['rackpaint']); s.decal('vents', (0, .08, -.55), (1.3, .7), '+y', only=['rackpaint'])


@unit(U, 'RackBack')
def _(s): s.box((0, RH / 2, -RD / 2 + .04), (1.94, RH - .3, .03), 'rackpaint', skip='z'); s.box((0, RH / 2, -RD / 2 + .02), (1.94, RH - .3, .03), 'rackpaint', skip='Z'); [s.decal('vents', (0, y, -RD / 2), (1.4, .9), '-z', only=['rackpaint']) for y in (1.5, 3.4, 5.3)]


@unit(U, 'RackDoor', cull=False)
def _(s):   # frame of the glass door, hinge at x -1.0 z 1.38
    o = rrect(1.98, RH - .34, .03, 1, 0, RH / 2); i = rrect(1.66, RH - .66, .03, 1, 0, RH / 2); s.loft([(o, 1.35), (o, 1.42), (inset(o, .012), 1.432)], 'rackpaint'); s.ring(inset(o, .012), i, 1.432, 'rackpaint'); s.ring(o, i, 1.35, 'rackpaint', back=True); s.loft([(i, 1.432), (i, 1.35)], 'rackpaint')
    s.box((.905, 3.35, 1.45), (.09, .56, .045), 'dark', .012, skip='z'); s.box((.905, 3.42, 1.485), (.05, .30, .03), 'machined', .01); s.cyl((.905, 3.14, 1.475), .025, .02, 'machined', 'z', 8)


for i, h in enumerate((.32, .16, .16, .32, .16)):
    def _srv(s, i=i, h=h):
        s.box((0, h / 2, 0), (1.72, h - .012, .06), 'face', skip='z'); s.decal(f'srv{i}', (0, h / 2, .03), (1.70, h - .02), '+z', only=['face'], depth=.03); [s.box((x, h / 2, .035), (.035, h * .55, .05), 'machined', skip='z') for x in ((-.82, .82) if i in (0, 1, 3) else ())]
    unit(U, f'Srv{i}')(_srv)


@unit(U, 'Patch', cull=False)
def _(s):   # patch leads that hang in front of a switch, middle of the switch face = 0
    r = random.Random(4)
    for i in range(9): x = -.72 + i * .155 + r.uniform(-.02, .02); x2 = x + r.uniform(-.3, .4); d = r.uniform(.25, .75); m = r.choice(('cableblue', 'cableblue', 'cablegrey', 'cableyel')); s.tube([(x, .03, .03), (x, .02, .14), (x + (x2 - x) * .3, -.10, .19), ((x + x2) / 2, -d, .17), (x2, -d * 1.2 - .1, .12), (x2 + .03, -d * 1.2 - .2, .02)], .017, m, 4, caps=False)


# ---------------------------------------------------------------- camera monitor (nine of them on a shelf) 1.72 x 1.36 x 1.30
@unit(U, 'Cctv', floor=False, dens=lambda c, n: 1.35 if c[2] > .5 else .5 if n[2] < -.5 or n[1] < -.4 else .62)
def _(s):
    o = rrect(1.70, 1.32, .05, 1, 0, .68); i1 = rrect(1.24, 1.02, .07, 1, -.17, .71); i2 = rrect(1.14, .92, .09, 1, -.17, .71)
    s.loft([(o, -.62), (o, .63)], 'caseg', caps='foot'); s.ring(o, i1, .63, 'dark'); s.loft([(i1, .63), (i2, .55)], 'dark')
    s.decal('cctvpanel', (.645, .72, .63), (.30, .92), '+z', only=['dark'], depth=.02); [s.cyl((.645, 1.18 - (320 + i * 152) / 760 * .92, .655), .050, .05, 'grey', 'z', 8, caps='top') for i in range(3)]
    s.decal('vents', (0, 1.34, -.1), (1.2, .5), '+y', only=['caseg']); [s.box((x, .01, z), (.16, .05, .16), 'rubber', skip='yY') for x in (-.65, .65) for z in (-.45, .45)]


@unit(U, 'CctvGlass', cull=False)
def _(s): bulge(s, 1.16, .94, (-.17, .71, .545), .05, 'hole', 4)


@unit(U, 'Recorder', floor=False)
def _(s):
    s.box((0, .16, 0), (1.66, .30, 1.15), 'dark'); s.box((-.35, .19, .585), (.62, .13, .02), 'grey', skip='z'); [s.box((.18 + k * .11, .14, .585), (.08, .06, .02), 'grey', skip='z') for k in range(5)]; s.box((.45, .24, .58), (.42, .06, .012), 'hole', skip='z')
    [s.box((x, 0, z), (.12, .04, .12), 'rubber', skip='yY') for x in (-.7, .7) for z in (-.45, .45)]; s.decal('vents', (0, .31, -.1), (1.0, .6), '+y', only=['dark'])


@unit(U, 'Post', floor=True)
def _(s):   # one leg of the shelf: angle iron with holes, 5.55 high
    s.prism([(0, 0), (.15, 0), (.15, .022), (.022, .022), (.022, .15), (0, .15)], 0, 5.55, 'postz', plane='xz', caps='top')
    s.decal('slots', (.08, 2.775, 0), (.12, 5.55), '-z', depth=.03); s.decal('slots', (0, 2.775, .08), (.12, 5.55), '-x', depth=.03)


@unit(U, 'Board', floor=False)
def _(s):   # one shelf 2.0 long, three make a row
    s.box((0, -.02, 0), (2.0, .04, 1.44), 'postz', skip='xX'); [s.box((0, -.06, z), (2.0, .12, .025), 'postz', skip='xX') for z in (-.72, .72)]


for i in range(9): unit(U, f'Label{i}', cull=False)(lambda s, i=i: (s.prism(rrect(.56, .112, 0, 1), 0, .004, 'tape', caps='top'), s.decal(f'cam{i}', (0, 0, .004), (.555, .110), only=['tape'])))
del U['CounterNotes']


# ------------------------------------------------------------------------------------------------ putting it together
SEG = {'0': 'abcdef', '1': 'bc', '2': 'abged', '3': 'abgcd', '4': 'fgbc', '5': 'afgcd', '6': 'afgedc', '7': 'abc', '8': 'abcdefg', '9': 'abcdfg', '-': 'g', 'P': 'abefg', 'E': 'adefg', 'n': 'ceg'}


def digits(word, at, h, normal, name='Digits', gap=.72, t=.13):
    """glowing numbers out of seven strokes, flat, no picture needed"""
    n = Vector(normal).normalized(); up = Vector((0, 1, 0)); ux = up.cross(n).normalized(); uy = n.cross(ux); a = Vector(at); s = Shape(); w = h * .5; LIB['_neon'] = {}
    S = {'a': (0, 1, 1, 1), 'b': (1, .5, 1, 1), 'c': (1, 0, 1, .5), 'd': (0, 0, 1, 0), 'e': (0, 0, 0, .5), 'f': (0, .5, 0, 1), 'g': (0, .5, 1, .5)}; x0 = -(len(word) * h * gap) / 2 + (h * gap - w) / 2
    for i, c in enumerate(word):
        for q in SEG.get(c, ''):
            x1, y1, x2, y2 = S[q]; k = t * h / 2; p1 = Vector((x1 * w, y1 * h)); p2 = Vector((x2 * w, y2 * h)); d = (p2 - p1).normalized(); e = Vector((-d.y, d.x)) * k; p1 = p1 + d * k * 1.15; p2 = p2 - d * k * 1.15
            v = [a + ux * (x0 + i * h * gap + p.x) + uy * (p.y - h / 2) + n * .004 for p in (p1 - e, p2 - e, p2 + e, p1 + e)]; s.add(v, [(0, 1, 2, 3)], '_neon', False)
    me = bpy.data.meshes.new(name); me.from_pydata([P(*p) for p in s.v], [], s.f); o = bpy.data.objects.new(name, me); bpy.context.scene.collection.objects.link(o); return o


def quads(rows, name):
    """small glowing squares: (x, y, z, w, h), they look to +z"""
    v = []; f = []
    for x, y, z, w, h in rows: n = len(v); v += [P(x - w / 2, y - h / 2, z), P(x + w / 2, y - h / 2, z), P(x + w / 2, y + h / 2, z), P(x - w / 2, y + h / 2, z)]; f.append((n, n + 1, n + 2, n + 3))
    me = bpy.data.meshes.new(name); me.from_pydata(v, [], f); o = bpy.data.objects.new(name, me); bpy.context.scene.collection.objects.link(o); return o


def plane_uv(o, cell=(0, 0, 1, 1)):
    """picture of a screen: the whole cell on the whole glass (u to the right, v up)"""
    me = o.data
    if not me.uv_layers: me.uv_layers.new(name='UVMap')
    lo, hi = bounds(o); u = me.uv_layers[0].data; L = max(hi[1] - lo[1], 1e-6); W = max(hi[0] - lo[0], 1e-6)
    for l in me.loops: c = me.vertices[l.vertex_index].co; a, b = (c.x - lo[0]) / W, (c.z - lo[1]) / L; u[l.index].uv = (cell[0] + (cell[2] - cell[0]) * a, cell[1] + (cell[3] - cell[1]) * b)
    return o


def cells(i, nx=3, ny=4, e=.004):
    """cell i of the picture Screens (3 x 4, from the top left)"""
    x, y = i % nx, i // nx; return (x / nx + e, 1 - (y + 1) / ny + e, (x + 1) / nx - e, 1 - y / ny - e)


SCR = {'set': 'Screens', 'glow': 1.0, 'material': 'SmoothPlastic', 'screen': True}


def notes_from_cash(items, name):
    """things of the set Cash in a model of this set"""
    need = {n for n, _ in items}; f = f'{BL}/Cash.blend'
    with bpy.data.libraries.load(f) as (a, b): b.objects = sorted(need)
    o = {q.name.split('.')[0]: q for q in b.objects}
    for q in o.values(): bpy.context.scene.collection.objects.link(q); finish(q, 'Cash')
    j = copies([(o[n], M) for n, M in items], name)
    for q in o.values(): bpy.data.objects.remove(q)
    return tidy(j)


def writer(o):
    S = {'set': 'Tech'}; go = sys.argv[2:]; want = lambda n: not go or n in go; r = random.Random(3); cp = lambda n, *a, **k: copies([(o[n], place(*a, **k))], n + '_c')
    if want('MoneyCounter'):
        w = copies([(o['FanWheel'], place(-.28, .36, .26)), (o['FanWheel'], place(.28, .36, .26, 0, RX(20)))], 'fw'); lean = RX(-52)
        top = notes_from_cash([(f'B{i}', place(.0, .93 + .02 * i, -.13 - .06 * i, rot=RX(-17))) for i in (1, 4)] + [('B2', place(0, .24, .50, rot=RX(4))), ('N1', place(.01, .345, .50, rot=RX(5)))], 'cn')
        write('MoneyCounter', {'Body': (cp('Counter'), S), 'Wheels': (w, S), 'Notes': (top, {'set': 'Cash'}), 'Digits': (digits('04720', (-.247, .919, .327), .115, (0, .47, .88)), {'color': [255, 74, 40], 'material': 'Neon'})},
              colliders=[((0, .65, 0), (1.5, 1.3, 1.36))], hinges=[{'mesh': 'Wheels', 'at': (0, .36, .26), 'axis': [1, 0, 0], 'spin': 900, 'note': 'turn fast while it counts (degrees a second)'}], tags=['Prop'], attrs={'Kind': 'counter'}, note='number on the display is made of small glowing strokes')
    if want('CrtMonitor'): write('CrtMonitor', {'Body': (cp('Crt'), S), 'Screen': (plane_uv(cp('CrtGlass'), cells(9)), SCR), 'Led': (quads([(.60, .392, .69, .03, .02)], 'Led'), {'color': [120, 255, 120], 'material': 'Neon'})}, colliders=[((0, .75, -.05), (1.52, 1.5, 1.5))], tags=['Prop', 'breakable'], attrs={'Kind': 'screen'}, note='Screen = own mesh, picture cell 9 of Screens (or a SurfaceGui, LightInfluence 0)')
    if want('Keyboard'): write('Keyboard', {'Keys': (cp('Keyboard'), S)}, shadow=False)
    if want('Mouse'): write('Mouse', {'Mouse': (cp('Mouse'), S)}, shadow=False)
    if want('Laptop'): write('Laptop', {'Base': (cp('LapBase'), S), 'Lid': (cp('LapLid'), S), 'Screen': (plane_uv(cp('LapGlass'), cells(10)), SCR)}, hinges=[{'mesh': 'Lid', 'with': ['Screen'], 'at': LAP, 'axis': [1, 0, 0], 'shut': 105, 'note': 'made open (105 degrees); +105 shuts it'}], colliders=[((0, .04, 0), (1.2, .08, .82))], tags=['Prop'], attrs={'Kind': 'laptop'}, shadow=False, note='Screen = cell 10 of Screens or a SurfaceGui')
    if want('Keypad'): write('Keypad', {'Box': (cp('Keypad'), S), 'Shut': (digits('----', (0, .357, .176), .085, (0, 0, 1)), {'color': [255, 70, 40], 'material': 'Neon'}), 'Open': (digits('0PEn', (0, .357, .176), .085, (0, 0, 1)), {'color': [90, 255, 120], 'material': 'Neon', 'transparency': 1}), 'LedRed': (quads([(.215, .20, .1705, .03, .03)], 'LedRed'), {'color': [255, 40, 30], 'material': 'Neon'}), 'LedGreen': (quads([(.215, .13, .1705, .03, .03)], 'LedGreen'), {'color': [60, 90, 60], 'material': 'Neon'})}, pivot='middle, back on the wall (z 0)', tags=['Prop'], attrs={'Kind': 'keypad'}, shadow=False, note='the keys 1 4 7 0 are rubbed bare. Display: Shut = four red lines, Open = OPEN in green (invisible now, change both and the two lamps; LedGreen is dark now: colour 80,255,110). Middle of the pad 3.6 over the floor')
    if want('ServerRack'):
        half = Matrix.Rotation(math.pi, 4, 'Z'); it = [(o['RackSide'], place()), (o['RackSide'], half), (o['RackTop'], place(0, RH - .03, 0)), (o['RackTop'], place(0, .13, 0, rot=RZ(180))), (o['RackBack'], place())]; y = .30; ga = []; am = []; sw = []
        plan = [3, 0, 0, 4, 1, 1, 0, 2, 4, 2, 4, 0, 1, 0, 1, 4, 2, 1, 0, 4, 0, 1, 1, 4, 0, 1]
        for i in plan:
            h = (.32, .16, .16, .32, .16)[i]
            if y + h > RH - .25: break
            it.append((o[f'Srv{i}'], place(0, y, .98)))
            if i == 0: ga += [(-.85 + (60 + (k % 4) * 400 + 96) / 1720 * 1.7, y + h - .018 - (18 + (k // 4) * 96 + 26) / 320 * .30, 1.014, .016, .016) for k in range(12) if r.random() < .8]; am += [(-.85 + (60 + (k % 4) * 400 + 96) / 1720 * 1.7, y + h - .018 - (18 + (k // 4) * 96 + 52) / 320 * .30, 1.014, .016, .016) for k in range(12) if r.random() < .25]
            if i == 1: ga.append((.735, y + .055, 1.014, .05, .012)); am.append((.735, y + .10, 1.014, .02, .02))
            if i == 2: sw.append(y); ga += [(-.85 + (64 + k * 59 + 38) / 1720 * 1.7, y + .148 - .022 * (1 + 0), 1.014, .012, .010) for k in range(24) if r.random() < .7]
            y += h
        it += [(o['Patch'], place(0, q + .08, 1.0)) for q in sw]; body = tidy(copies(it, 'rk'), rays=30)
        write('ServerRack', {'Body': (body, S), 'Door': (cp('RackDoor'), S), 'Glass': (glass_plate(1.68, RH - .64, (0, RH / 2, 1.39)), {'color': [30, 36, 42], 'transparency': .62, 'material': 'Glass'}), 'LedsA': (quads(ga, 'LedsA'), {'color': [90, 255, 130], 'material': 'Neon'}), 'LedsB': (quads(am, 'LedsB'), {'color': [255, 170, 50], 'material': 'Neon'})},
              colliders=[((0, RH / 2, 0), (RW, RH, RD + .1))], hinges=[{'mesh': 'Door', 'with': ['Glass'], 'at': (-1.0, 0, 1.38), 'axis': [0, 1, 0], 'open': -105}], tags=['cover'], attrs={'Kind': 'server'}, note='LedsA and LedsB blink one after the other. Place for the hack')
    if want('MonitorWall'):
        it = []; ms = {}; X = (-1.98, 0, 1.98); Y = (.62, 2.16, 3.70, 5.24)
        for x, z, ro in ((-2.98, .72, 90), (2.98, .72, 180), (2.98, -.72, 270), (-2.98, -.72, 0)): it.append((o['Post'], place(x, 0, z, ro)))
        for y in Y: it += [(o['Board'], place(x, y, 0)) for x in X]
        for k in range(9):
            i, j = k % 3, 2 - k // 3; x, y = X[i] + r.uniform(-.05, .05), Y[j]; a = r.uniform(-3.5, 3.5) + (3, 0, -3)[i]; it += [(o['Cctv'], place(x, y, 0, a)), (o[f'Label{k}'], place(x - .2 + r.uniform(-.1, .1), y - .055, .735, 0, RZ(r.uniform(-3, 3))))]
            g = copies([(o['CctvGlass'], place(x, y, 0, a))], f'g{k}'); g2 = plane_uv(g, cells(k)); ms[f'Screen{k + 1}'] = (g2, SCR)
        it += [(o['Recorder'], place(-1.95, Y[3], .02, 3)), (o['Recorder'], place(-1.9, Y[3] + .34, .0, -2)), (o['Recorder'], place(.1, Y[3], .05, -4)), (o['Recorder'], place(1.9, .02, .05, 5)), (o['Recorder'], place(1.86, .36, .02, 1))]
        body = tidy(copies(it, 'mw'), rays=24); write('MonitorWall', {'Shelf': (body, S), 'Cables': (wires(), {'color': [20, 20, 22], 'material': 'SmoothPlastic'}), **ms}, colliders=[((0, 2.8, 0), (6.1, 5.7, 1.5))], pivot='middle of the foot, back at z -0.75', tags=['Prop'], attrs={'Kind': 'screens'}, note='nine screens as own meshes, Screen1 top left to Screen9 bottom right. Tape under each: FRONT MACHINES BACK DOOR / STAIRS COUNT SAFE / LANE ROOF HALL. Screen8 has no signal')


def glass_plate(w, h, at):
    s = Shape(); LIB['_glass'] = {}; s.prism(rrect(w, h, 0, 1, at[0], at[1]), at[2] - .01, at[2] + .01, '_glass'); me = bpy.data.meshes.new('gl'); me.from_pydata([P(*p) for p in s.v], [], s.f); o = bpy.data.objects.new('gl', me); bpy.context.scene.collection.objects.link(o); return o


def wires():
    """leads behind the shelf and down to the floor"""
    r = random.Random(9); s = Shape(); LIB['_w'] = {}
    for k in range(9):
        x, y = (-1.98, 0, 1.98)[k % 3], (3.9, 2.36, .82)[k // 3] + .3; x2 = r.uniform(-.6, .9); s.tube([(x + r.uniform(-.3, .3), y, -.62), (x + .1, y - .25, -.80), ((x + x2) / 2, y - .5 - r.random() * .3, -.84), (x2, max(.3, y - 1.5), -.82), (x2 + r.uniform(-.2, .2), .05, -.80 - r.random() * .15)], .026, '_w', 4, caps=False)
    s.tube([(-2.6, .05, .5), (-1.6, .03, .95), (-.4, .03, .8), (.6, .03, 1.05), (1.5, .04, .7)], .03, '_w', 4)
    me = bpy.data.meshes.new('wi'); me.from_pydata([P(*p) for p in s.v], [], s.f); o = bpy.data.objects.new('wi', me); bpy.context.scene.collection.objects.link(o); [setattr(p, 'use_smooth', True) for p in me.polygons]; return o


if __name__ == '__main__':
    WT = {'RackSide': .55, 'RackTop': .5, 'RackBack': .42, 'RackDoor': .7, 'Post': .62, 'Board': .5, 'Recorder': .8, 'Cctv': .95, 'Counter': 1.15, 'Keypad': 1.9, 'LapBase': 1.25, 'LapLid': 1.0, 'Keyboard': 1.25, 'CrtGlass': .05, 'LapGlass': .05, 'CctvGlass': .05, 'Patch': .5, 'Mouse': 1.1}
    steps('Tech', U, WT, writer, margin=.0022)
