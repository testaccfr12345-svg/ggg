# cover and small things of the garage: python cover.py Cover|Small  uv | C | N | R | write
from mk import *
surf('steel', col=(112, 117, 118), rough=.42, photo='blue_metal_plate', pmix=.4, psat=0, tile=3, hd=.003, wear=.4, wearcol=(160, 162, 160), scr=.5, grime=.8, drip=.3, rust=.24, foot=.4)
surf('blue', col=(52, 74, 96), rough=.42, photo='green_metal_rust', pmix=.35, psat=0, tile=3, hd=.004, wear=.6, wearcol=(124, 124, 118), scr=.6, scrcol=(110, 124, 134), rust=.24, grime=.8, drip=.35, dust=.4, foot=.5)
surf('green', 'blue', col=(46, 82, 74), scrcol=(112, 130, 120)); surf('red', 'blue', col=(138, 40, 32), scrcol=(166, 96, 84), rust=.3); surf('yellow', 'blue', col=(176, 138, 46), scrcol=(190, 176, 130), rust=.28)
surf('conc', col=(132, 131, 124), rough=.85, photo='concrete_layers_02', pmix=1, psat=.3, tile=4, hd=.04, big=.2, grime=.9, grimecol=(38, 36, 32), drip=.3, wear=.7, wearcol=(168, 164, 152), round=.05, ao=.6)
surf('timber', col=(112, 92, 66), rough=.8, photo='wood_table_worn', pmix=.9, psat=.4, tile=3, hd=.01, grime=.8, wear=.4, wearcol=(142, 122, 92), drip=.1)
surf('rubber', col=(30, 31, 32), rough=.82, grime=.5, grimecol=(12, 12, 12), dust=.5, dustcol=(78, 76, 70), drip=0, wear=.35, wearcol=(62, 61, 58), hd=0, fine=.004)
surf('dark', col=(28, 30, 32), rough=.5, grime=.5, drip=.05, dust=.5, wear=.3, wearcol=(72, 72, 70)); surf('hole', col=(9, 9, 10), rough=.95, grime=0, drip=0, ao=0, round=0, tone=0)
surf('cloth', col=(94, 100, 102), rough=.95, photo='rough_linen', pmix=.6, psat=0, tile=1.6, wrinkle=.05, wrs=1.7, grime=.7, drip=0, ao=.7); surf('clothr', 'cloth', col=(112, 52, 44)); surf('clothb', 'cloth', col=(60, 74, 98)); surf('straw', 'cloth', col=(168, 146, 104))
surf('leather', col=(92, 58, 40), rough=.55, photo='brown_leather', pmix=.8, psat=.4, tile=2, wear=.6, wearcol=(140, 104, 76), grime=.6, drip=0, scr=.3); surf('white', col=(196, 194, 182), rough=.45, grime=.7, drip=.2, wear=.3, wearcol=(120, 116, 106), scr=.3, scrcol=(150, 146, 134), dust=.3)
surf('card', col=(150, 120, 84), rough=.9, grime=.6, drip=.1, wear=.3, wearcol=(176, 148, 112), round=.01); surf('paper', col=(222, 216, 200), rough=.85, grime=.2, drip=0, round=0); surf('glass', col=(196, 206, 202), rough=.2, grime=.5, drip=0, dust=.4)
CO, C2, SM = {}, {}, {}


@unit(CO, 'Stops')
def _(s):       # wheel stops for a deck nobody marks any more: 6 layers crosswise. 5.2 long, 3.25 high
    R = random.Random(2); prof = [(-.32, 0), (.32, 0), (.30, .30), (.19, .47), (-.19, .47), (-.30, .30)]
    for x in (-1.7, 1.7): s.box((x, .11, 0), (.42, .22, 2.3), 'timber', .03)
    for k in range(6):
        y = .22 + k * .485
        if k % 2 == 0:
            for z in (-.86, 0, .86):
                if k == 4 and z == .86: continue
                L = 2.45 + R.uniform(-.06, .06); r = RY(R.uniform(-1.5, 1.5)); s.prism(prof, -L, L, 'conc', at=(R.uniform(-.12, .12), y, z), rot=r @ RY(90), bev=.03)
        else:
            for x in (-2.0, -1.0, 0, 1.0, 2.0): s.prism(prof, -1.15, 1.15, 'conc', at=(x + R.uniform(-.05, .05), y, R.uniform(-.06, .06)), rot=RY(R.uniform(-3, 3)), bev=.03)
    s.prism(prof, -2.4, 2.4, 'conc', at=(.25, 3.10, -.2), rot=RY(82), bev=.03) if False else None
    for x in (-1.5, 1.5): s.cyl((x, 3.18, 0), .05, .5, 'steel', n=6)


@unit(CO, 'Tyres')
def _(s):       # what is left of cars that were not picked up: two stacks and one that leans
    R = random.Random(5)
    def tyre(at, rot): s.lathe(at, [(.62, .06), (.70, 0), (1.08, 0), (1.20, .10), (1.23, .39), (1.20, .68), (1.08, .78), (.70, .78), (.62, .72)], 'rubber', 20, rot=rot); s.lathe(at, [(.62, .72), (.58, .39), (.62, .06)], 'dark', 14, rot=rot, flip=False)
    for x0, n in ((-1.35, 4), (1.2, 4)):
        for k in range(n): tyre((x0 + R.uniform(-.10, .10), k * .79, R.uniform(-.10, .10)), RY(R.uniform(0, 90)))
    tyre((-.1, 1.12, 1.30), RX(-74) @ RY(20)); s.lathe((1.2, 2.55, 0), [(.60, .0), (.58, .25), (.30, .30), (.12, .22), (0, .22)], 'steel', 16)
    s.tube([(-2.6, 1.9, .2), (-1.9, 1.75, 1.28), (-.6, 1.62, 1.22), (.3, 1.6, 1.2), (1.6, 1.7, 1.3), (2.5, 1.9, .3)], .05, 'steel', 5)


@unit(C2, 'Cart')
def _(s):       # the wagon of the men who move the cars: flat batteries, leads, a jack. Its back is a steel sheet
    s.box((0, .62, 0), (5.0, .10, 1.7), 'blue', .03); s.box((0, 2.22, 0), (5.0, .10, 1.7), 'blue', .03); s.box((0, 1.45, -.82), (4.9, 1.6, .06), 'blue', .01)
    for x in (-2.42, 2.42):
        for z in (-.78, .78): s.box((x, 1.75, z), (.14, 2.9, .14), 'blue', .02)
        s.tube([(x, 3.15, -.78), (x + (.35 if x > 0 else 0), 3.2, -.78), (x + (.35 if x > 0 else 0), 3.2, .78), (x, 3.15, .78)], .07, 'steel', 6)
        for z in (-.6, .6): s.cyl((x * .82, .30, z), .30, .16, 'rubber', 'z', 12); s.box((x * .82, .42, z), (.12, .34, .30), 'steel', .01)
    for z in (-.80, .80): s.box((0, 2.32, z), (4.9, .12, .06), 'blue', .01)
    for x, z in ((-1.8, -.2), (-.95, .1), (.95, -.3)):
        s.box((x, 2.60, z), (.78, .66, .62), 'dark', .04); s.box((x, 2.96, z), (.80, .07, .64), 'dark', .02); [s.cyl((x + q, 3.05, z), .06, .12, 'steel', n=8) for q in (-.26, .26)]; s.decal('battery', (x, 2.58, z + .31), (.56, .28), '+z', worn=.2, depth=.05)
    s.box((1.9, 2.68, .1), (.75, .82, .9), 'red', .05); s.lathe((1.9, 2.80, .56), [(.20, 0), (.20, .04), (.17, .04), (0, .03)], 'steel', 12, axis='z'); s.decal('gauge', (1.9, 2.80, .60), (.30, .30), '+z', depth=.05); s.tube([(1.65, 3.1, .1), (1.65, 3.28, .1), (2.15, 3.28, .1), (2.15, 3.1, .1)], .035, 'dark', 5)
    for r, m, y in ((.34, 'red', 2.31), (.29, 'dark', 2.36)): s.tube([(.05 + r * math.cos(a), y + a * .006, .15 + r * math.sin(a)) for a in np.linspace(0, tau * 2.6, 30)] + [(.35, 2.34, .84), (.38, 2.0, .93), (.34 + r * .4, 1.5, .92)], .04, m, 5)
    s.box((-1.4, .92, .1), (1.9, .30, .72), 'red', .05); s.cyl((-2.05, .95, .1), .24, .84, 'steel', 'z', 10); s.tube([(-.5, .95, .1), (.8, 1.25, .1)], .06, 'steel', 6); s.lathe((-.75, 1.05, .1), [(.2, 0), (.2, .16), (.1, .22), (0, .22)], 'steel', 10)
    for k in range(4): s.lathe((1.5, .67 + k * .10, .05), [(.62, 0), (.60, .08), (.30, .13), (.10, .10), (0, .12)], 'steel', 14)
    s.decal('eleven', (-1.5, 1.5, -.85), (1.0, 1.0), '-z', worn=.25, depth=.06)


@unit(CO, 'Cage')
def _(s):       # mesh box on feet: umbrellas, a hat, a case, a coat. Things people left in cars they never picked up again
    X, Z, Y0, Y1 = 2.35, 1.15, .45, 3.1; s.box((0, .42, 0), (4.8, .10, 2.4), 'timber', .02)
    for x in (-X, X):
        for z in (-Z, Z): s.box((x, 1.6, z), (.16, 3.2, .16), 'steel', .02); s.box((x, .06, z), (.34, .12, .34), 'steel', .02)
    for y in (Y0, Y1):
        for z in (-Z, Z): s.box((0, y, z), (4.6, .12, .10), 'steel', .01)
        for x in (-X, X): s.box((x, y, 0), (.10, .12, 2.2), 'steel', .01)
    for z in (-Z, Z):
        for x in np.arange(-2.0, 2.1, .4): s.box((x, 1.8, z), (.035, 2.6, .035), 'steel', skip='yY')
        for y in np.arange(.9, 3.0, .44): s.box((0, y, z), (4.6, .035, .035), 'steel', skip='xX')
    for x in (-X, X):
        for z in np.arange(-.8, .9, .4): s.box((x, 1.8, z), (.035, 2.6, .035), 'steel', skip='yY')
        for y in np.arange(.9, 3.0, .44): s.box((x, y, 0), (.035, .035, 2.2), 'steel', skip='zZ')
    def heap(at, r, h, m, sd): q = random.Random(sd); a0 = q.random() * 6; s.grid(lambda u, v: (at[0] + r[0] * v * math.cos(u * tau) * (1 + .10 * math.sin(u * 19 + a0)), at[1] + h * (1 - v ** 2.4) + .07 * math.sin(u * 25 + v * 6), at[2] + r[1] * v * math.sin(u * tau) * (1 + .1 * math.sin(u * 13))), 22, 6, m, flip=True, closed_u=True)
    s.box((-1.25, 1.02, .25), (1.9, 1.05, 1.3), 'leather', .08, RY(6)); s.box((-1.25, 1.02, .92), (.5, .14, .08), 'steel', .02, RY(6)); s.box((-1.0, 1.85, 0), (1.7, .55, 1.25), 'dark', .10, RY(-9)); s.box((1.45, .95, -.1), (1.5, .95, 1.7), 'card', .02, RY(4))
    heap((.35, .48, .1), (1.3, .95), 1.5, 'clothb', 1); heap((1.35, 1.40, 0), (1.0, .85), .75, 'clothr', 2); heap((-.6, 2.1, .1), (1.15, .85), .5, 'cloth', 3)
    s.lathe((1.35, 2.15, .15), [(.78, 0), (.80, .03), (.42, .07), (.40, .34), (.30, .40), (0, .36)], 'straw', 18, rot=RX(12)); 
    for i, (x, m) in enumerate(((-.05, 'dark'), (.2, 'clothr'), (.42, 'green'))): a = Vector((x, .6, .75 - i * .25)); b = Vector((x + .55 + i * .15, 3.55 + i * .1, .5 - i * .5)); s.tube([a, a.lerp(b, .12), a.lerp(b, .72), a.lerp(b, .8)], [.03, .10, .14, .04], m, 7); s.tube([a.lerp(b, .8), b, b + Vector((.12, .10, 0)), b + Vector((.24, 0, 0))], .035, 'timber', 5)
    s.prism(rrect(1.9, .9, .04, 1), 0, .04, 'white', at=(0, 2.45, Z + .06), rot=RZ(-1.5)); s.decal('left', (0, 2.45, Z + .10), (1.84, .86), '+z', worn=.08, depth=.05)


@unit(C2, 'Pay')
def _(s):       # old pay machine, torn off and put aside; somebody has written on it whom to pay. 4.4 wide, 3.3 high, lies on its side frame
    s.box((0, .16, 0), (4.6, .32, 1.9), 'timber', .03); s.box((0, 1.78, 0), (4.2, 2.9, 1.7), 'yellow', .10); s.box((0, 3.27, .08), (4.4, .14, 2.0), 'yellow', .04); s.box((0, 2.92, .86), (4.0, .48, .05), 'green', .01); s.decal('pay', (0, 2.92, .885), (2.0, .46), '+z', worn=.12, depth=.04)
    s.box((-1.1, 1.95, .86), (1.5, .95, .05), 'steel', .02); s.box((-1.1, 1.98, .89), (1.15, .62, .02), 'hole', .0); s.box((.25, 2.2, .87), (.62, .34, .06), 'steel', .02); s.box((.25, 2.2, .905), (.40, .06, .02), 'hole'); s.box((.25, 1.7, .87), (.62, .34, .06), 'steel', .02); s.cyl((.25, 1.7, .91), .10, .05, 'red', 'z', 10)
    s.box((.1, .85, .86), (1.3, .62, .06), 'steel', .02); s.box((.1, .87, .90), (1.05, .40, .02), 'hole'); s.box((1.5, 1.5, .86), (.9, 2.0, .04), 'yellow', .02); s.cyl((1.15, 1.6, .90), .07, .06, 'steel', 'z', 8)
    s.box((1.45, 2.05, .892), (.02, .02, .01), 'paper'); s.decal('order', (-1.05, 1.92, .92), (.95, 1.2), '+z', rot=4, depth=.06); s.decal('haz', (0, .52, .855), (4.1, .32), '+z', worn=.3, depth=.03, only=['yellow'])
    s.box((0, 1.78, -.87), (3.4, 2.3, .04), 'steel', .02); s.tube([(1.9, 1.0, -.86), (2.3, .9, -1.0), (2.55, .35, -.9), (2.7, .06, -.4), (3.1, .05, -.1)], .06, 'dark', 6)


@unit(C2, 'Compressor')
def _(s):       # air for tyres, on wheels. 5.2 long, 3.3 high
    s.lathe((-2.35, 1.35, 0), [(0, 0), (.45, .06), (.80, .30), (.88, .55), (.88, 4.05), (.80, 4.35), (.45, 4.62), (0, 4.70)], 'blue', 20, axis='x'); s.box((0, 2.32, 0), (3.2, .10, 1.3), 'blue', .02)
    for x in (-1.2, 1.2): s.box((x, 2.2, 0), (.10, .26, 1.1), 'blue', .01)
    for z in (-.80, .80): s.cyl((1.5, .55, z), .55, .30, 'rubber', 'z', 16); s.cyl((1.5, .55, z * 1.02), .28, .32, 'steel', 'z', 10)
    s.box((1.5, .62, 0), (.2, .5, 1.5), 'steel', .02); s.box((-1.7, .32, 0), (.16, .64, 1.0), 'steel', .02); s.cyl((-.95, 2.75, -.05), .40, 1.15, 'dark', 'x', 14); [s.cyl((-.95 + q, 2.75, -.05), .43, .04, 'dark', 'x', 14) for q in np.arange(-.45, .5, .15)]
    s.box((.70, 2.78, -.10), (.80, .85, .80), 'steel', .05); [s.box((.70, 2.55 + q, -.10), (.98, .05, .98), 'steel') for q in np.arange(0, .7, .14)]; s.lathe((-.2, 2.80, .55), [(.0, 0), (.0, .16), (.62, .16), (.62, 0)], 'yellow', 20, axis='z'); s.box((.15, 2.8, .63), (1.5, .55, .14), 'yellow', .04)
    s.lathe((-2.15, 2.55, 0), [(.20, 0), (.20, .05), (0, .05)], 'steel', 12, axis='z'); s.decal('gauge', (-2.15, 2.55, .055), (.32, .32), '+z', depth=.04); s.tube([(-2.15, 2.4, 0), (-2.15, 2.1, 0)], .05, 'steel', 6); s.tube([(.7, 3.15, -.1), (.7, 3.30, -.1), (-.4, 3.32, -.45), (-1.9, 2.4, -.45), (-1.9, 2.1, -.4)], .05, 'steel', 6)
    for k in range(5): s.tube([(1.75 + .10 * math.cos(k), 2.45 + .62 * math.sin(a) * (1 + .03 * k) - .35, .72 + k * .07 + .02 * math.sin(a * 3)) if False else (1.75 + (.55 + .02 * k) * math.cos(a), 2.05 + (.55 + .02 * k) * math.sin(a), .90 + k * .075) for a in np.linspace(0, tau, 17)[:-1]], .045, 'red', 5, closed=True)
    s.tube([(2.2, 1.4, 1.0), (2.5, .5, 1.2), (2.3, .06, 1.5), (1.4, .06, 1.7), (.6, .06, 1.35), (.2, .06, 1.6)], .045, 'red', 5); s.tube([(2.35, 1.6, -.5), (2.75, 2.3, -.5), (2.75, 2.3, .5), (2.35, 1.6, .5)], .06, 'steel', 6); s.decal('haz', (0, 1.0, .88), (2.4, .26), '+z', worn=.3, depth=.12)


@unit(C2, 'Sand')
def _(s):       # red box with sand against burning petrol
    s.prism([(-1.05, .22), (1.05, .22), (1.05, 2.35), (-1.05, 2.95)], -2.45, 2.45, 'red', bev=.04, plane='zy'); s.prism([(-1.15, 2.95), (1.15, 2.33), (1.17, 2.43), (-1.13, 3.06)], -2.55, 2.55, 'red', bev=.02, plane='zy')
    for x in (-1.9, 1.9): s.box((x, .11, 0), (.3, .22, 2.0), 'steel', .02); s.box((x, 2.35, 1.1), (.32, .5, .06), 'steel', .01)
    for x in (-2.46, 2.46): s.tube([(x, 1.5, -.4), (x * 1.05, 1.5, -.4), (x * 1.05, 1.5, .4), (x, 1.5, .4)], .05, 'steel', 5)
    s.decal('sand', (-.3, 1.45, 1.05), (2.9, 1.1), '+z', worn=.25, depth=.05); s.decal('fire', (-.3, .66, 1.05), (2.2, .52), '+z', worn=.35, depth=.05); s.tube([(1.55, .75, 1.35), (1.75, 3.55, 1.0)], .06, 'timber', 6); s.box((1.52, .42, 1.40), (.75, .85, .06), 'steel', .01, RX(-7)); s.box((1.77, 3.62, 1.0), (.5, .10, .10), 'timber', .02)


@unit(CO, 'Bed')
def _(s):       # the lift: two runways on scissors, stuck at the height of a chest and a little crooked. 12.4 long (x), 6.4 wide (z)
    R = RZ(2.6) @ RX(-1.4); T = lambda p: tuple(R @ Vector(p) + Vector((0, 2.72, 0)))
    for z in (-2.2, 2.2):
        s.box(T((0, .0, z)), (12.2, .34, 1.9), 'steel', .03, R); s.box(T((0, .24, z - .88)), (12.2, .16, .10), 'yellow', .01, R); s.box(T((0, .24, z + .88)), (12.2, .16, .10), 'yellow', .01, R); [s.box(T((x, .185, z)), (.10, .03, 1.6), 'steel', 0, R) for x in np.arange(-5.4, 5.5, 1.2)]
        s.box((0, .16, z), (11.4, .32, .9), 'steel', .03)
        for q in (-.3, .3):
            for a, b in (((-4.6, .30), (4.4, 2.6)), ((4.6, .30), (-4.4, 2.35))): A, B = Vector((a[0], a[1], z + q)), Vector((b[0], b[1], z + q)); d = B - A; s.box((A + B) / 2, (d.length, .42, .12), 'yellow', .02, RZ(math.degrees(math.atan2(d.y, d.x))))
        s.cyl((0, 1.40, z), .16, 1.0, 'steel', 'z', 10); s.tube([(-3.4, .5, z), (-.6, 1.9, z)], .13, 'steel', 8)
        s.box((-6.55, 1.30, z), (.10, 2.9, 1.9), 'steel', .02, RZ(9)); s.decal('haz', (-6.62, 2.35, z), (1.8, .4), '-x', worn=.25, depth=.3)
    s.box(T((0, -.02, 0)), (.5, .3, 2.6), 'steel', .02, R); s.box(T((5.2, -.02, 0)), (.5, .3, 2.6), 'steel', .02, R); s.box((2.2, .75, 0), (3.6, 1.5, 2.1), 'timber', .03); s.box((-1.4, .62, .1), (2.6, 1.24, 1.9), 'timber', .03, RY(5)); [s.box((2.2, 1.55, q), (3.7, .10, .30), 'timber', .01) for q in (-.8, -.4, 0, .4, .8)]
@unit(CO, 'Unit')
def _(s):       # its pump with the tag, 1.4 x 4.4
    s.box((0, 1.0, 0), (1.4, 2.0, 1.3), 'yellow', .05); s.box((0, 3.1, -.35), (1.2, 2.6, .4), 'yellow', .04); s.box((0, 3.4, -.14), (.9, 1.2, .05), 'steel', .01); s.cyl((-.2, 3.7, -.10), .11, .08, 'red', 'z', 10); s.cyl((.2, 3.7, -.10), .11, .08, 'dark', 'z', 10); s.cyl((0, 3.2, -.10), .16, .10, 'red', 'z', 12)
    s.prism(rrect(1.15, .68, .04, 1), 0, .03, 'white', at=(.06, 2.55, -.12), rot=RZ(-5)); s.decal('lift', (.06, 2.55, -.08), (1.12, .66), '+z', rot=-5, depth=.05); s.decal('kg', (0, 1.3, .65), (1.2, .30), '+z', worn=.1, depth=.05); s.tube([(.5, .5, .65), (.9, .12, 1.0), (1.2, .08, 1.7), (.9, .08, 2.6)], .09, 'dark', 6); s.tube([(-.4, .5, .65), (-.4, .12, .9), (-.1, .08, 1.7), (.3, .08, 2.6)], .09, 'dark', 6)


# ------------------------------------------------------------------------------------------------ small things
@unit(SM, 'Cone')
def _(s): s.box((0, .06, 0), (1.05, .12, 1.05), 'dark', .04); s.lathe((0, .12, 0), [(.36, 0), (.08, 1.75), (.05, 1.78), (0, 1.75)], 'red', 14); s.lathe((0, .82, 0), [(.262, 0), (.17, .50)], 'white', 14)
@unit(SM, 'Dolly')
def _(s):       # wheel dolly: with four of them one man moves a car without its key
    for z in (-.55, .55): s.box((0, .30, z), (1.9, .12, .34), 'yellow', .03, RX(18 if z < 0 else -18))
    for x in (-.95, .95):
        s.box((x, .30, 0), (.14, .14, 1.5), 'yellow', .02)
        for z in (-.75, .75): s.cyl((x, .16, z), .16, .12, 'rubber', 'x', 10); s.box((x, .30, z), (.22, .06, .26), 'steel', .01)
@unit(SM, 'Tubes')
def _(s):       # carton with new tubes, nobody has put them in
    s.box((0, .42, 0), (5.0, .8, .9), 'card', .02, skip='X'); s.box((2.52, .82, 0), (.5, .02, .9), 'card', 0, RZ(-30)); [s.cyl((.12 + .1 * (i % 3), .20 + .24 * (i // 3), -.28 + .28 * (i % 3)), .09, 5.0, 'glass', 'x', 7) for i in range(9)]
    s.cyl((-.8, .92, .1), .09, 4.7, 'glass', 'x', 7, rot=RY(9)); s.cyl((1.4, .92, .15), .095, .10, 'steel', 'x', 7, rot=RY(9))
@unit(SM, 'Bucket')
def _(s): s.lathe((0, 0, 0), [(.40, 0), (.42, .02), (.55, 1.0), (.58, 1.0), (.58, 1.05), (.54, 1.05), (.48, .72), (0, .72)], 'dark', 16); s.tube([(-.56, .95, 0), (-.45, 1.45, .1), (0, 1.62, .12), (.45, 1.45, .1), (.56, .95, 0)], .025, 'steel', 4)
@unit(SM, 'Ext')
def _(s): s.lathe((0, 0, .42), [(.26, 0), (.32, .06), (.32, 1.45), (.24, 1.68), (.08, 1.74), (.08, 1.9), (0, 1.9)], 'red', 14); s.box((0, 1.95, .5), (.10, .16, .5), 'dark', .02); s.tube([(.05, 1.8, .55), (.32, 1.6, .7), (.36, .9, .7), (.34, .45, .65)], .045, 'dark', 5); s.box((0, .9, .05), (.3, 1.2, .10), 'steel', .01); s.box((0, 1.0, .74), (.34, .5, .02), 'white')
@unit(SM, 'Chair')
def _(s):       # folding chair, seat 1.75 high
    for x in (-.75, .75): s.tube([(x, .04, .85), (x, 1.75, -.35), (x, 3.3, -.75)], .055, 'steel', 6); s.tube([(x * .9, .04, -.85), (x * .9, 1.7, .55)], .055, 'steel', 6)
    s.tube([(-.75, .1, .8), (.75, .1, .8)], .045, 'steel', 5); s.tube([(-.68, .1, -.8), (.68, .1, -.8)], .045, 'steel', 5); s.box((0, 1.77, .1), (1.55, .10, 1.45), 'blue', .04); s.grid(lambda u, v: ((u - .5) * 1.5, 2.45 + v * .8, -.55 - v * .2 - .10 * (1 - (2 * u - 1) ** 2)), 6, 2, 'blue', back=True)
@unit(SM, 'Hoodie')
def _(s):       # work gloves and a rag, thrown down
    for x, r in ((-.4, 12), (.35, -40)): s.box((x, .06, 0), (.36, .12, .62), 'leather', .05, RY(r)); [s.box(Vector((x, .05, 0)) + RY(r) @ Vector((-.13 + k * .09, 0, .46)), (.075, .09, .34), 'leather', .03, RY(r + (k - 1.5) * 4)) for k in range(4)]; s.box(Vector((x, .05, 0)) + RY(r) @ Vector((.24, 0, .12)), (.08, .09, .34), 'leather', .03, RY(r + 38))
@unit(SM, 'Horn')
def _(s):       # hub of a hose: coil on a wall hook, wall at z 0
    s.box((0, 0, .08), (.5, .7, .16), 'steel', .02); s.box((0, .1, .5), (.16, .12, .9), 'steel', .02)
    for k in range(6): s.tube([((.95 + .03 * (k % 3)) * math.cos(a), -.75 + (.95 + .03 * (k % 3)) * math.sin(a), .22 + k * .12) for a in np.linspace(0, tau, 19)[:-1]], .055, 'green', 5, closed=True)
    s.tube([(.95, -.75, .8), (.98, -2.2, .7), (.7, -3.0, .6)], .055, 'green', 5)


def writer(set_):
    S = {'set': set_}
    def maker(o): return lambda n, m, c, note, kind='metal': write(n, {m: (o[m], S)}, colliders=c, note=note, tags=['cover'], attrs={'Kind': kind, 'Slam': 'wall'})
    def cover(o):
        w = maker(o); w('GarStops', 'Stops', [((0, 1.6, 0), (5.0, 3.2, 2.3))], 'stack of wheel stops, 3.2 high', 'concrete'); w('GarTyres', 'Tyres', [((0, 1.6, 0), (4.9, 3.2, 2.4))], 'two stacks of tyres', 'rubber'); w('GarCage', 'Cage', [((0, 1.6, 0), (4.9, 3.2, 2.5))], 'mesh box LEFT IN CARS')
        write('GarLift', {'Bed': (o['Bed'], S)}, colliders=[((0, 1.55, 0), (13.0, 3.1, 6.3))], tags=['cover'], attrs={'Kind': 'metal', 'Slam': 'wall'}, note='broken lift, long along x'); write('GarLiftUnit', {'Unit': (o['Unit'], S)}, colliders=[((0, 2.2, 0), (1.4, 4.4, 1.3))], attrs={'Kind': 'metal'}, note='its pump')
    def cover2(o):
        w = maker(o); w('GarCart', 'Cart', [((0, 1.6, 0), (5.1, 3.2, 1.7))], 'wagon of the men who move the cars'); w('GarPay', 'Pay', [((0, 1.65, 0), (4.5, 3.3, 1.9))], 'old pay machine'); w('GarCompressor', 'Compressor', [((0, 1.6, 0), (4.9, 3.2, 1.8))], 'air for tyres'); w('GarSand', 'Sand', [((0, 1.45, 0), (5.0, 2.9, 2.2))], 'fire sand')
    def small(o):
        for n, u, c, k in (('GarCone', 'Cone', (), 'plastic'), ('GarDolly', 'Dolly', (), 'metal'), ('GarTubes', 'Tubes', (), 'cardboard'), ('GarBucket', 'Bucket', (), 'plastic'), ('GarExt', 'Ext', (), 'metal'), ('GarChair', 'Chair', (), 'metal'), ('GarGloves', 'Hoodie', (), 'cloth'), ('GarHose', 'Horn', (), 'rubber')): write(n, {u: (o[u], S)}, colliders=c, attrs={'Kind': k}, shadow=False)
    return {'Cover': cover, 'Cover2': cover2, 'Small': small}[set_]


if __name__ == '__main__':
    set_ = sys.argv[1]; sys.argv = [sys.argv[0], *sys.argv[2:]]
    if set_ == 'Cover': steps('Cover', CO, {'Stops': 1.0, 'Tyres': .85, 'Cage': 1.05, 'Bed': .55, 'Unit': 1.0}, writer(set_), margin=.0008)
    elif set_ == 'Cover2': steps('Cover2', C2, {'Cart': 1.0, 'Pay': 1.15, 'Compressor': 1.0, 'Sand': 1.0}, writer(set_), margin=.0008)
    else: steps('Small', SM, {}, writer(set_), margin=.0015, rsize=256)
