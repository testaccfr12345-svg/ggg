# The parking garage. Three sets: Concrete (pillar, wall, ramp, wheel stop), Garage (barrier, ticket machine, exit sign, lamp, pipes, trolley), Marks (road paint with alpha).
# python garage.py Concrete|Garage uv|C|N|R|write      python garage.py Marks write
from surfs import *
surf('conc', col=(120, 118, 111), rough=.84, photo='concrete_layers_02', pmix=.95, psat=.3, tile=6.67, hd=.045, big=.16, grime=.75, grimecol=(38, 36, 32), drip=.42, foot=.55, footcol=(42, 40, 37), wear=.45, wearcol=(158, 153, 142), round=.05, ao=.5, aod=1.8, gdir='u')
surf('concy', 'conc', two=[((176, 134, 52), .0, 3.05, .34), ((196, 192, 180), 3.05, 3.28, .40)])
surf('conckerb', 'conc', two=[((176, 134, 52), .12, 9, .62)], foot=.2)
surf('ramptop', 'conc', col=(104, 102, 97), ribs=('z', .5, .05), photo='concrete_wall_006', tile=6.67, foot=0, drip=0, grime=.5, wear=.3)
surf('guard', col=(27, 27, 28), rough=.66, grime=.5, dust=.3, wear=.4, wearcol=(74, 72, 68), foot=.4, scr=.5, scrcol=(120, 116, 106), round=.02)
surf('galvc', col=(118, 122, 122), rough=.42, photo='blue_metal_plate', pmix=.3, psat=0, tile=3, hd=.003, rust=.2, grime=.6, drip=.3)
CO = {}


@unit(CO, 'Pillar', cull=False)
def _(s):   # 2.2 x 10 x 2.2, open above and below
    s.prism([(1.1, -.92), (1.1, .92), (.92, 1.1), (-.92, 1.1), (-1.1, .92), (-1.1, -.92), (-.92, -1.1), (.92, -1.1)], 0, 10, 'concy', plane='xz', caps='none')
    s.decal('scrape0', (.1, 1.35, 1.1), (2.0, .75), '+z', worn=.1); s.decal('scrape1', (1.1, 1.75, -.1), (1.9, .65), '+x', worn=.1); s.decal('scrape0', (-1.1, 1.1, .1), (1.9, .60), '-x', worn=.2)


@unit(CO, 'Guard', cull=False)
def _(s):   # rubber corner, stands at the corner +x +z of the pillar
    s.prism([(1.10, .50), (1.17, .50), (1.17, .95), (.95, 1.17), (.50, 1.17), (.50, 1.10), (.92, 1.10), (1.10, .92)], .28, 2.95, 'guard', plane='xz')
    for f, at in (('+x', (1.17, 1.62, .725)), ('+z', (.725, 1.62, 1.17))): s.decal('hazardy', at, (.45, 2.6), f, worn=.35, depth=.06)
    s.decal('hazardy', (1.06, 1.62, 1.06), (.32, 2.6), normal=(1, 0, 1), worn=.45, depth=.10)


@unit(CO, 'Wall5', cull=False)
def _(s):   # 5 x 3.6 x 0.7, two make ten studs. Tie holes, a broken upper edge
    s.prism([(-.35, 0), (.35, 0), (.35, 3.50), (.27, 3.6), (-.27, 3.6), (-.35, 3.50)], -2.5, 2.5, 'conc', plane='zy', caps='none')
    for x in (-1.25, 1.25):
        for y in (.95, 2.65):
            for z in (-1, 1): s.lathe((x, y, z * .351), [(0, 0), (.075, 0)], 'hole', 9, axis='z') if z > 0 else s.lathe((x, y, -.351), [(0, 0), (.075, 0)], 'hole', 9, axis='z', rot=RY(180))
    s.decal('scrape1', (.6, 1.5, .35), (3.0, .9), '+z', worn=.1); s.decal('scrape0', (-.9, 1.1, -.35), (2.6, .7), '-z', worn=.15)


@unit(CO, 'WallEnd', cull=False)
def _(s): s.prism([(-.35, 0), (.35, 0), (.35, 3.50), (.27, 3.6), (-.27, 3.6), (-.35, 3.50)], -.01, 0, 'concy', plane='zy', caps='top'); s.decal('hazard', (0, 1.5, 0), (.75, 3.1), '+x', worn=.35, depth=.05)


RISE = 5.0; RL = 20.0; SL = math.degrees(math.atan2(RISE, RL)); HY = math.hypot(RISE, RL)


@unit(CO, 'RampStrip', cull=False)
def _(s):   # a quarter of the way up, flat here: 12.4 wide, HY / 4 long
    s.grid(lambda u, v: ((u - .5) * 12.4, 0, (.5 - v) * HY / 4), 1, 1, 'ramptop'); s.decal('tires', (0, 0, 0), (7.6, HY / 4), '+y', worn=0, depth=.1, k=.85)


@unit(CO, 'RampKerb', cull=False)
def _(s):   # 0.8 wide, 0.5 high, a quarter of the way
    q = [(-.4, 0), (.4, 0), (.4, .42), (.32, .5), (-.32, .5), (-.4, .42)]; s.prism(q, -HY / 8, HY / 8, 'conckerb', caps='none')


@unit(CO, 'RampSide', cull=False)
def _(s): s.prism([(-2.5, -1.2), (2.5, -1.2), (2.5, 0), (-2.5, 0)], 0, .01, 'conc', caps='top')


@unit(CO, 'RampUnder', cull=False)
def _(s): s.grid(lambda u, v: ((u - .5) * 7.0, 0, (v - .5) * HY / 4), 1, 1, 'conc')


@unit(CO, 'WheelStop', floor=True)
def _(s):
    s.prism([(-.32, 0), (.32, 0), (.24, .40), (.17, .46), (-.17, .46), (-.24, .40)], -2.7, 2.7, 'conckerb', plane='zy', bev=.05); [s.cyl((x, .465, 0), .06, .03, 'machined', 'y', 8, caps='top') for x in (-2.0, 2.0)]; s.decal('scrape0', (0, .25, .3), (4, .4), '+z', worn=.1, depth=.12)


# ------------------------------------------------------------------------------------------------ set Garage
surf('amber', col=(178, 134, 48), rough=.42, photo='green_metal_rust', pmix=.4, psat=0, tile=3.3, hd=.004, wear=.6, wearcol=(110, 104, 94), scr=.6, scrcol=(120, 112, 96), rust=.26, drip=.4, grime=.7, foot=.6, dust=.5, round=.035)
surf('gmach', col=(92, 100, 102), rough=.42, photo='green_metal_rust', pmix=.4, psat=0, tile=3.3, hd=.004, wear=.6, wearcol=(130, 126, 116), scr=.6, scrcol=(134, 136, 130), rust=.2, drip=.4, grime=.7, foot=.6, dust=.5, round=.03)
surf('armw', col=(178, 178, 170), rough=.40, wear=.4, wearcol=(110, 106, 98), scr=.5, scrcol=(120, 118, 110), grime=.6, drip=.3, dust=.4, round=.02)
surf('pipered', col=(118, 40, 32), rough=.42, photo='green_metal_rust', pmix=.4, psat=0, tile=3, hd=.004, wear=.5, wearcol=(96, 78, 66), rust=.22, grime=.5, drip=.3, dust=.6, round=.02)
surf('pipegrey', col=(104, 106, 104), rough=.5, photo='green_metal_rust', pmix=.3, psat=0, tile=3, hd=.003, wear=.3, rust=.12, grime=.6, drip=.5, dust=.7, round=.02)
surf('lamphouse', col=(150, 152, 146), rough=.45, wear=.3, wearcol=(112, 108, 100), rust=.14, grime=.7, drip=.2, dust=.6, round=.02)
surf('wirec', col=(140, 144, 146), rough=.24, chrome=.45, rust=.22, wear=.2, wearcol=(96, 78, 60), grime=.6, drip=0, round=0, fine=0)
surf('redgrip', col=(150, 40, 34), rough=.45, wear=.6, wearcol=(196, 150, 140), grime=.5, drip=0, round=.02)
surf('signface', col=(160, 176, 164), rough=.35, grime=.3, drip=0, ao=0, round=0)
GA = {}


@unit(GA, 'BarrierPost', floor=True, dens=front(1.2, 1, .8, .8))
def _(s):   # box of the barrier; the arm starts at (.66, 2.95, 0) and goes to +x
    s.box((0, .10, 0), (1.5, .20, 1.3), 'conc', .03, skip='y'); s.prism(rrect(1.15, .95, .10, 2), .20, 3.35, 'amber', plane='xz', caps='none'); s.prism(rrect(1.27, 1.07, .12, 2), 3.35, 3.52, 'gmach', plane='xz', bev=.03)
    s.box((0, 1.65, .485), (.82, 1.9, .03), 'amber', .01, skip='z'); s.cyl((.32, 1.65, .505), .05, .03, 'machined', 'z', 9, caps='top'); s.decal('vents', (0, .95, .50), (.55, .30), '+z', only=['amber'], depth=.04); s.decal('hazard', (0, 2.9, .475), (1.15, .5), '+z', only=['amber'], worn=.3, depth=.03); s.decal('hazard', (0, 2.9, -.475), (1.15, .5), '-z', only=['amber'], worn=.3, depth=.03)
    s.cyl((0, 2.95, .54), .20, .14, 'machined', 'z', 14, bev=.02); s.decal('scrape1', (-.575, 1.1, 0), (.95, .4), '-x', only=['amber'], depth=.05)
    s.cyl((-.38, 3.56, 0), .10, .10, 'black', 'y', 10, caps='none')


def arm(s, x0, x1, torn0=False, torn1=False):
    """red and white bar 0.36 x 0.16, in front of the box (z 0.70)"""
    y, z = 2.95, .70; h, d = .18, .08; ro = lambda x, k: [(x + k * j, y + a * h, z + b * d) for a, b, j in ((-1, -1, .0), (-1, 1, .05), (1, 1, -.12), (1, -1, .09))]; a = ro(x0, 1 if torn0 else 0); b = ro(x1, 1 if torn1 else 0); v = a + b
    s.add(v, [(0, 4, 5, 1), (1, 5, 6, 2), (2, 6, 7, 3), (3, 7, 4, 0), (0, 1, 2, 3), (7, 6, 5, 4)], 'armw')
    for i in range(int((x1 - x0) / 1.05) + 2):
        c = math.floor(x0 / 1.05) * 1.05 + i * 1.05 + .3
        if x0 - .2 < c < x1 + .2:
            for f, zz in (('+z', z + d), ('-z', z - d)): s.decal('redbar', (c, y, zz), (.52, .37), f, depth=.03)


@unit(GA, 'ArmA', cull=False)
def _(s): arm(s, .30, 3.1, torn1=True); s.box((.0, 2.95, .66), (.75, .52, .10), 'machined', .02); s.box((-.55, 2.95, .70), (.62, .40, .34), 'gmach', .03); [s.cyl((x, 2.95, .72), .05, .06, 'machined', 'z', 7, caps='top') for x in (-.2, .2)]


@unit(GA, 'ArmB', cull=False)
def _(s): arm(s, 3.1, 11.2, torn0=True); s.box((11.22, 2.95, .70), (.08, .40, .20), 'guard', .02)


@unit(GA, 'Ticket', floor=True, dens=front(1.5, .8, .5, .7))
def _(s):   # 1.35 x 4.75 x 1.05, front +z
    s.box((0, .12, 0), (1.9, .24, 1.6), 'conc', .04, skip='y'); s.prism([(-.48, .24), (.42, .24), (.42, 1.9), (.52, 2.1), (.34, 4.35), (-.48, 4.35)], -.62, .62, 'gmach', plane='zy', bev=.03, caps='both'); n = (0, .08, 1)
    s.prism([(-.55, 4.35), (.62, 4.35), (.62, 4.52), (-.55, 4.75)], -.70, .70, 'amber', plane='zy', bev=.02); s.decal('ticketface', (0, 3.22, .43), (1.04, 2.22), normal=n, only=['gmach'], depth=.08); s.box((0, 1.15, .43), (.90, 1.2, .03), 'gmach', .01, skip='z'); s.cyl((.32, 1.2, .45), .045, .03, 'machined', 'z', 8, caps='top')
    [s.box((x, 2.75, .50), (.03, 1.0, .10), 'machined', .006) for x in (-.66, .66)]; s.decal('hazard', (0, .55, .42), (1.24, .5), '+z', only=['gmach'], worn=.4, depth=.03); s.touch((0, 3.0, .45), .45, .4, ['gmach'])


@unit(GA, 'TicketBtn', cull=False)
def _(s): s.lathe((0, 3.105, .452), [(.20, 0), (.20, .03), (.17, .05)], 'machined', 16, axis='z', rot=RX(-4.6)); s.lathe((0, 3.105, .452), [(.165, .02), (.16, .075), (.10, .10), (0, .105)], 'redgrip', 16, axis='z', rot=RX(-4.6))


@unit(GA, 'ExitBox', cull=True)
def _(s):   # box 3.3 x 1.12 x .34, pictures are own meshes; rods to the ceiling .8 above
    o = rrect(3.3, 1.12, .04, 1); i = rrect(3.14, .98, .03, 1); s.loft([(o, -.17), (o, .17)], 'lamphouse'); s.ring(o, i, .17, 'lamphouse'); s.ring(o, i, -.17, 'lamphouse', back=True); s.loft([(i, .17), (i, .14)], 'lamphouse'); s.loft([(i, -.14), (i, -.17)], 'lamphouse')
    for x in (-1.2, 1.2): s.cyl((x, .92, 0), .025, .75, 'machined', 'y', 6, caps='none'); s.cyl((x, 1.30, 0), .12, .05, 'lamphouse', 'y', 10, caps='foot')


for n in 'rl': unit(GA, 'Exit_' + n, cull=False)(lambda s, n=n: (s.prism(rrect(3.14, .98, 0, 1), .13, .14, 'signface', caps='top'), s.decal('exit_' + n, (0, 0, .14), (3.12, .98), '+z', depth=.05)))


@unit(GA, 'Lamp', cull=True)
def _(s):   # damp proof lamp 4.4 long, pivot = light, ceiling at y .42
    s.prism([(-.24, .06), (.24, .06), (.20, .26), (.12, .34), (-.12, .34), (-.20, .26)], -2.2, 2.2, 'lamphouse', plane='zy', bev=.02); [s.box((x, .14, z), (.10, .14, .03), 'machined', .006) for x in (-1.7, -.6, .6, 1.7) for z in (-.25, .25)]; [s.box((x, .38, 0), (.16, .10, .10), 'galvc', skip='Y') for x in (-1.5, 1.5)]
    s.tube([(2.2, .24, 0), (2.45, .26, 0), (2.5, .42, 0)], .03, 'cablek', 5, caps=False)


surf('cablek', col=(28, 28, 29), rough=.55, grime=.3, drip=0, dust=.4, round=0)


@unit(GA, 'Pipes', cull=False)
def _(s):   # ten studs along x, repeats. Ceiling at y 0
    s.cyl((0, -.62, 0), .20, 10, 'pipered', 'x', 12, caps='none'); s.cyl((0, -.48, .85), .11, 10, 'pipegrey', 'x', 9, caps='none'); s.cyl((0, -.48, 1.15), .07, 10, 'galvc', 'x', 7, caps='none')
    for x in (-2.5, 2.5):
        s.lathe((x, -.62, 0), [(.205, -.09), (.25, -.08), (.25, .08), (.205, .09)], 'pipered', 12, axis='x'); s.cyl((x, -.95, 0), .06, .30, 'pipered', 'y', 7, caps='none'); s.lathe((x, -1.24, 0), [(.0, -.06), (.13, -.06), (.13, -.045), (.05, -.03), (.05, .10), (.07, .14), (0, .16)], 'brass', 9)
    for x in (-4.0, 1.0):
        s.box((x, -.09, .55), (.14, .05, 1.75), 'galvc', skip=''); [s.cyl((x, -.30 if z < .1 else -.24, z), .022, .5 if z < .1 else .40, 'galvc', 'y', 5, caps='none') for z in (0, .85, 1.15)]
        s.lathe((x, -.62, 0), [(.22, -.05), (.23, 0), (.22, .05)], 'galvc', 12, axis='x'); s.lathe((x, -.48, .85), [(.125, -.05), (.135, 0), (.125, .05)], 'galvc', 9, axis='x')
    s.cyl((4.86, -.62, 0), .27, .10, 'pipered', 'x', 12); s.cyl((4.98, -.62, 0), .27, .04, 'pipered', 'x', 12)


@unit(GA, 'PipeDrop', cull=False)
def _(s):   # goes down a wall or a pillar: from the ceiling 10 to the floor, wheel valve at 4. Wall at z 0
    s.tube([(0, 10, .35), (0, 4.5, .35), (0, .9, .35), (0, .55, .30), (0, .45, 0)], .20, 'pipered', 11, caps=False); [s.lathe((0, y, .35), [(.205, -.12), (.28, -.10), (.28, .10), (.205, .12)], 'pipered', 12) for y in (3.55, 4.55, 7.8)]
    s.lathe((0, 4.05, .35), [(.21, -.38), (.31, -.2), (.31, .2), (.21, .38)], 'pipered', 12); s.cyl((0, 4.05, .85), .07, .5, 'machined', 'z', 8, caps='none'); s.lathe((0, 4.05, 1.08), [(.40, -.035), (.44, 0), (.40, .035), (.36, 0), (.40, -.035)], 'redgrip', 16, axis='z'); [s.box(RZ(k * 60) @ Vector((.0, 0, 0)) + Vector((0, 4.05, 1.08)), (.74, .06, .04), 'redgrip', 0, RZ(k * 60)) for k in range(3)]
    [s.box((0, y, .10), (.52, .10, .20), 'galvc', skip='z') for y in (1.6, 6.3, 9.0)]; [s.lathe((0, y, .35), [(.215, -.05), (.23, 0), (.215, .05)], 'galvc', 11) for y in (1.6, 6.3, 9.0)]


# shopping trolley: wire basket with real wires, along z, handle at +z (the one who pushes stands at +z)
@unit(GA, 'Trolley', cull=False)
def _(s):
    b = lambda x, y, z: (x * (.80 + .16 * (y - 1.25)) * (1 - .055 * (.9 - z)), y + .10 * z, z * (1 + .09 * (y - 1.25)))
    top, bot = 2.75, 1.25; ring = lambda y, r, n=5: s.tube([b(-.85, y, -1.2), b(.85, y, -1.2), b(.95, y, 1.15), b(-.95, y, 1.15)], r, 'wirec', n, closed=True)
    ring(top, .040); ring(bot, .034); ring(1.75, .016, 4); ring(2.25, .016, 4)
    for i in range(9):
        z = -1.2 + i * 2.35 / 8; w = .85 + .10 * (z + 1.2) / 2.35
        for sg in (-1, 1): s.tube([b(sg * w, bot, z), b(sg * w, top, z)], .013, 'wirec', 3, caps=False)
        s.tube([b(-w, bot, z), b(w, bot, z)], .013, 'wirec', 3, caps=False)
    for i in range(1, 7):
        x = -.85 + i * 1.7 / 7; s.tube([b(x, bot, -1.2), b(x, top, -1.2)], .013, 'wirec', 3, caps=False); s.tube([b(x * 1.1, bot, 1.15), b(x * 1.1, top, 1.15)], .013, 'wirec', 3, caps=False); s.tube([b(x, bot, -1.2), b(x * 1.1, bot, 1.15)], .013, 'wirec', 3, caps=False)
    for sg in (-1, 1):
        s.tube([(sg * .80, 3.12, 1.62), (sg * .80, 2.86, 1.30), (sg * .72, 1.30, 1.18), (sg * .66, .52, 1.02), (sg * .56, .42, .6), (sg * .50, .50, -1.0), (sg * .55, 1.12, -.95)], .042, 'wirec', 6)
        for x, z in ((.66, 1.0), (.50, -1.0)): s.cyl((sg * x, .17, z), .17, .08, 'rubber', 'x', 11, bev=.015); s.box((sg * x, .33, z), (.12, .14, .16), 'machined', .012)
    s.cyl((0, 3.12, 1.62), .055, 1.75, 'redgrip', 'x', 9); s.box((0, 2.80, 1.28), (1.45, .34, .05), 'redgrip', .012, RX(-22))


# ------------------------------------------------------------------------------------------------ writing
def decal_sheet(name, cell, w, h, at=(0, 0, 0), face='+y', rot=0):
    """flat picture of the set Marks"""
    c = json.load(open(ART + '/marks.json'))[cell]; me = bpy.data.meshes.new(name); a = Vector(at)
    if face == '+y': q = [Vector((x, .012, z)) for x, z in ((-w / 2, h / 2), (w / 2, h / 2), (w / 2, -h / 2), (-w / 2, -h / 2))]
    else: q = [Vector((x, y, .012)) for x, y in ((-w / 2, -h / 2), (w / 2, -h / 2), (w / 2, h / 2), (-w / 2, h / 2))]
    me.from_pydata([P(*(a + p)) for p in q], [], [(0, 1, 2, 3)]); me.uv_layers.new(name='UVMap'); e = 1.5
    for i, (u, v) in enumerate(((c[0] + e, c[3] - e), (c[2] - e, c[3] - e), (c[2] - e, c[1] + e), (c[0] + e, c[1] + e))): me.uv_layers[0].data[i].uv = (u / 1024, 1 - v / 1024)
    o = bpy.data.objects.new(name, me); bpy.context.scene.collection.objects.link(o); return o


MK = {'set': 'Marks', 'alpha': True}


def write_marks():
    from PIL import Image
    reset(); im = Image.open(ART + '/marks.png'); im.save(f'{TEX}/T_Marks_C.png', optimize=True); Image.new('L', (64, 64), 178).save(f'{TEX}/T_Marks_R.png')
    ms = {f'D{c}': (decal_sheet(f'D{c}', c, 1.0, 1.5, face='+z'), MK) for c in '0123456789B'}; write('PaintDigits', ms, pivot='each in its middle, back on the wall (z 0), looks to +z', shadow=False, tags=['Q2'], note='numbers for pillars and walls, 1.0 x 1.5, B for the level. Use the meshes you need, the others away. Digits side by side: 0.86 apart')
    for n, c, w, h, t in (('PaintLine', 'line', 8, .5, 'one bay line 8 long, along x'), ('PaintLineY', 'lineY', 8, .5, 'yellow line 8 long'), ('PaintArrow', 'arrow', 3.0, 4.5, 'arrow, points to -z'), ('PaintTurn', 'turn', 3.4, 4.1, 'arrow to the right'), ('PaintHatch', 'hatch', 8, 4, 'no parking field'), ('SkidMarks', 'skid', 5.6, 9, 'tyre marks along z'), ('OilStain', 'oil0', 3.4, 3.3, 'oil under a car'), ('OilDrops', 'oil1', 3.4, 3.2, 'drops')):
        write(n, {'Paint': (decal_sheet('Paint', c, w, h), MK)}, pivot='middle, lies on the floor (0.012 above)', shadow=False, tags=['Q2'], note=t)


def writer_concrete(o):
    S = {'set': 'Concrete'}; cp = lambda items, n: copies([(o[k], M) for k, M in items], n); go = sys.argv[2:]; want = lambda n: not go or n in go
    if want('GaragePillar'):
        d = [decal_sheet(f'n{i}', c, .86, 1.3, (x, 5.35, 1.10), '+z') for i, (c, x) in enumerate((('1', -.38), ('4', .38)))]; e = [decal_sheet(f'm{i}', c, .86, 1.3, (x, 5.35, 1.10), '+z') for i, (c, x) in enumerate((('1', -.38), ('4', .38)))]
        for q in e: q.data.transform(Matrix.Rotation(math.radians(90), 4, 'Z'))
        write('GaragePillar', {'Pillar': (cp([('Pillar', place())] + [('Guard', place(0, 0, 0, a)) for a in (0, 90, 180, 270)], 'gp'), S), 'Number': (join(d + e, 'num'), MK)}, colliders=[((0, 5, 0), (2.2, 10, 2.2))], tags=['cover'], attrs={'Kind': 'concrete'}, note='10 high, open above and below. Number 14 on +z and +x is an own mesh: take it away and put digits of PaintDigits there')
    if want('GarageWall'):
        write('GarageWall', {'Wall': (cp([('Wall5', place(-2.5)), ('Wall5', place(2.5, 0, 0, 180)), ('WallEnd', place(5)), ('WallEnd', place(-5, 0, 0, 180))], 'gw'), S)}, colliders=[((0, 1.8, 0), (10, 3.6, .7))], tags=['cover'], attrs={'Kind': 'concrete'}, note='10 long, 3.6 high')
        write('GarageWallShort', {'Wall': (cp([('Wall5', place()), ('WallEnd', place(2.5)), ('WallEnd', place(-2.5, 0, 0, 180))], 'gs'), S)}, colliders=[((0, 1.8, 0), (5, 3.6, .7))], tags=['cover'], attrs={'Kind': 'concrete'})
    if want('GarageRamp'):
        it = []; R = RX(SL); up = lambda t, y=0: Vector((0, RISE * t, RL / 2 - RL * t)) + R @ Vector((0, y, 0))
        for i in range(4):
            p = up((i + .5) / 4); it.append((o['RampStrip'], place(0, p.y, p.z, rot=R)))
            for sg in (-1, 1): k = up((i + .5) / 4, -.02); it += [(o['RampKerb'], place(sg * 6.6, k.y, k.z, rot=R)), (o['RampSide'], sheared(sg, i)), (o['RampUnder'], place(sg * 3.5, up((i + .5) / 4).y - 1.2, p.z, rot=R))]
        j = copies(it, 'gr'); soft(j); write('GarageRamp', {'Ramp': (j, S)}, colliders=[], pivot='middle of the foot: goes up to -z, foot at z +10, top (y 5) at z -10', tags=[], attrs={'Kind': 'concrete', 'Wedge': '14 x 5 x 20'}, note='14 wide, 20 long, 5 up (14 degrees), slab 1.2 thick. Collision: one Wedge part 14 x 5 x 20 plus two kerbs 0.8 wide 0.5 high at x +-6.6; two ramps in a row = one floor of 10')
    if want('WheelStop'): write('WheelStop', {'Stop': (cp([('WheelStop', place())], 'ws'), S)}, colliders=[((0, .23, 0), (5.4, .46, .64))], tags=['Prop'], attrs={'Kind': 'concrete'}, shadow=False)


def sheared(sg, i):
    """side of the ramp: the flat piece is pushed into the slope, no turn"""
    k = RISE / RL; z = RL / 2 - RL * (i + .5) / 4; y = RISE * (i + .5) / 4; M = Matrix.Identity(4)
    # piece lies in x, y and looks to +z. Its x becomes the way along z of the world
    s = 1 if sg > 0 else -1; A = Matrix(((0, 0, s), (k * s, 1, 0), (-s, 0, 0))); B = (CONV @ A @ CONV.inverted()).to_4x4(); return Matrix.Translation(P(s * 7.0, y, z)) @ B


def writer_garage(o):
    S = {'set': 'Garage'}; cp = lambda items, n: copies([(o[k], M) for k, M in items], n); go = sys.argv[2:]; want = lambda n: not go or n in go
    if want('BarrierArm'):
        write('BarrierArm', {'Post': (cp([('BarrierPost', place())], 'b1'), S), 'ArmA': (cp([('ArmA', place())], 'b2'), S), 'ArmB': (cp([('ArmB', place())], 'b3'), S), 'Light': (dome((-.38, 3.62, 0), .10), {'color': [255, 150, 40], 'material': 'Neon'})}, colliders=[((0, 1.75, 0), (1.27, 3.5, 1.1)), ((5.6, 2.95, .7), (11, .4, .2))],
              hinges=[{'mesh': 'ArmA', 'with': ['ArmB'], 'at': (0, 2.95, .70), 'axis': [0, 0, 1], 'open': 84, 'note': 'goes up'}], tags=['Prop', 'breakable'], attrs={'Kind': 'barrier'}, note='the arm is two meshes: when the van breaks through, ArmB flies off at x 3.1 and ArmA stays with its torn end')
    if want('TicketMachine'):
        write('TicketMachine', {'Body': (cp([('Ticket', place())], 't1'), S), 'Button': (cp([('TicketBtn', place())], 't2'), S), 'Screen': (flat_glow((0, 3.905, .392), .80, .44, (0, .08, 1)), {'color': [90, 190, 160], 'material': 'Neon', 'glow': 1.2})}, colliders=[((0, 2.4, 0), (1.4, 4.75, 1.1))], hinges=[{'mesh': 'Button', 'at': (0, 3.105, .452), 'slide': [0, 0, -.05]}], tags=['cover'], attrs={'Kind': 'machine'})
    if want('ExitSign'):
        F = {'set': 'Garage', 'glow': 1.6, 'material': 'SmoothPlastic'}
        write('ExitSign', {'Box': (cp([('ExitBox', place())], 'e1'), S), 'FaceA': (cp([('Exit_r', place())], 'e2'), F), 'FaceB': (cp([('Exit_l', place(0, 0, 0, 180))], 'e3'), F)}, pivot='light, middle of the box; ceiling at y 1.33', lights=[{'at': (0, -.2, 0), 'kind': 'exit', 'color': [90, 220, 140], 'brightness': .6, 'range': 14, 'angle': 0}], tags=['Prop', 'breakable'], attrs={'Kind': 'lamp'}, shadow=False, note='both faces are own meshes that glow, running man and arrow, no word')
    if want('TubeLampGarage'):
        write('TubeLampGarage', {'House': (cp([('Lamp', place())], 'l1'), S), 'Tube': (tube_glow(), {'color': [226, 255, 238], 'material': 'Neon'}), 'Cover': (cover(), {'color': [214, 224, 220], 'transparency': .72, 'material': 'Glass'})}, pivot='light; ceiling at y 0.42', lights=[{'at': (0, 0, 0), 'kind': 'tube', 'color': [222, 255, 232], 'brightness': 2.4, 'range': 26, 'angle': 140, 'aim': [0, -1, 0]}], tags=['Prop', 'breakable'], attrs={'Kind': 'lamp'}, shadow=False)
    if want('CeilPipes'): write('CeilPipes', {'Pipes': (cp([('Pipes', place())], 'p1'), S)}, pivot='ceiling, middle (hangs from y 0 to -1.3)', note='10 long along x, put one behind the other', shadow=False)
    if want('PipeDrop'): write('PipeDrop', {'Pipe': (cp([('PipeDrop', place())], 'p2'), S)}, pivot='foot at the wall (z 0)', note='10 high, red pipe with a valve wheel', shadow=False)
    if want('ShopTrolley'): write('ShopTrolley', {'Cart': (cp([('Trolley', place())], 'st'), S)}, colliders=[((0, 1.6, 0), (1.9, 3.1, 2.9))], tags=['Prop'], attrs={'Kind': 'cart'}, note='the one who pushes stands at +z')


def simple(s, name, sm=True):
    me = bpy.data.meshes.new(name); me.from_pydata([P(*p) for p in s.v], [], s.f); o = bpy.data.objects.new(name, me); bpy.context.scene.collection.objects.link(o); [setattr(p, 'use_smooth', sm) for p in me.polygons]; return o


def dome(at, r): s = Shape(); LIB['_n'] = {}; s.lathe(at, [(r, 0), (r * .92, .08), (r * .5, .14), (0, .16)], '_n', 10); return simple(s, 'dome')
def flat_glow(at, w, h, n): s = Shape(); LIB['_n'] = {}; s.prism(rrect(w, h, 0, 1), 0, .004, '_n', at=at, rot=RX(-math.degrees(math.atan2(n[1], n[2]))), caps='top'); return simple(s, 'fg', False)
def tube_glow(): s = Shape(); LIB['_n'] = {}; [s.cyl((0, -.02, z), .055, 3.9, '_n', 'x', 7) for z in (-.09, .09)]; return simple(s, 'tg')
def cover():
    s = Shape(); LIB['_n'] = {}; q = [(.235 * math.cos(math.pi + math.pi * i / 6), .06 + .20 * math.sin(math.pi + math.pi * i / 6)) for i in range(7)]; v = [(x, y, z) for x in (-2.15, 2.15) for z, y in q]; s.add(v, [(i, i + 1, i + 8, i + 7) for i in range(6)] + [tuple(range(7))[::-1], tuple(range(7, 14))], '_n', closed=False); return simple(s, 'cv')


if __name__ == '__main__':
    set_ = sys.argv[1]
    if set_ == 'Marks': write_marks()
    else:
        sys.argv = [sys.argv[0], sys.argv[2], *sys.argv[3:]]
        if set_ == 'Concrete': steps('Concrete', CO, {'Pillar': 1.0, 'Guard': 1.1, 'Wall5': 1.0, 'WallEnd': 1.2, 'RampStrip': .85, 'RampKerb': .8, 'RampSide': .7, 'RampUnder': .42, 'WheelStop': 1.1}, writer_concrete, spp=7, margin=.002)
        else: steps('Garage', GA, {'BarrierPost': 1.0, 'ArmA': 1.1, 'ArmB': 1.0, 'Ticket': 1.1, 'TicketBtn': 1.6, 'ExitBox': .8, 'Exit_r': 1.5, 'Exit_l': 1.5, 'Lamp': .8, 'Pipes': .62, 'PipeDrop': .7, 'Trolley': .85}, writer_garage, spp=7, margin=.002)
