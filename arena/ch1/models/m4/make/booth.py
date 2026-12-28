# The booth at the ramp and what stands in it, the deck things and the small things.
# python booth.py Booth|Deck|Small  uv | C | N | R | write [names]
from mk import *
from car_write import simple
PG, CR = (40, 80, 78), (192, 186, 162)
surf('green', col=PG, rough=.40, photo='green_metal_rust', pmix=.35, psat=0, tile=3.3, hd=.004, wear=.55, wearcol=(126, 122, 108), scr=.5, scrcol=(112, 128, 120), rust=.18, drip=.4, grime=.7, foot=.9, footcol=(60, 54, 46), dust=.4, round=.03)
surf('greenw', 'green', foot=0, drip=.2, grime=.5)      # the same paint on things that hang on a wall
surf('cream', col=CR, rough=.46, photo='green_metal_rust', pmix=.3, psat=0, tile=3.3, hd=.003, wear=.35, wearcol=(120, 112, 98), scr=.3, scrcol=(140, 132, 114), rust=.10, drip=.4, grime=.7, dust=.3, round=.025)
surf('floorb', col=(74, 72, 66), rough=.7, photo='concrete_layers_02', pmix=.7, psat=.2, tile=4, grime=.8, drip=0, dust=.3, wear=.3)
surf('ply', col=(140, 116, 84), rough=.55, photo='plywood', pmix=.9, psat=.5, tile=4, hd=.004, grime=.6, drip=.1, wear=.4, wearcol=(168, 146, 112))
surf('lino', col=(86, 104, 96), rough=.42, grime=.6, drip=0, wear=.7, wearcol=(150, 140, 116), scr=.7, scrcol=(130, 136, 124), dust=.2)
surf('steel', col=(118, 122, 124), rough=.36, photo='blue_metal_plate', pmix=.35, psat=0, tile=3, hd=.003, wear=.25, wearcol=(158, 160, 160), scr=.3, grime=.6, drip=.1, rust=.12)
surf('chrome', col=(160, 164, 166), rough=.18, chrome=.65, grime=.6, drip=0, scr=.3, scrcol=(196, 198, 200), rust=.08, fine=.0004)
surf('dark', col=(26, 27, 29), rough=.5, grime=.4, drip=.05, dust=.4, wear=.25, wearcol=(66, 66, 66))
surf('hole', col=(9, 9, 10), rough=.9, grime=0, drip=0, ao=0, round=0, tone=0)
surf('vinyl', col=(108, 44, 42), rough=.5, photo='brown_leather', pmix=.5, psat=0, tile=2, hd=.006, grime=.6, drip=0, wear=.5, wearcol=(150, 92, 80), ao=.6)
surf('tape', col=(120, 122, 120), rough=.4, wrinkle=.01, wrs=6, grime=.5, drip=0)
surf('foam', col=(176, 150, 92), rough=.95, grime=.6, drip=0, wrinkle=.02, wrs=8)
surf('white', col=(196, 192, 178), rough=.4, grime=.6, drip=.1, wear=.3, wearcol=(120, 112, 100), scr=.3, scrcol=(150, 146, 134), dust=.4)
surf('ceram', col=(150, 116, 96), rough=.7, grime=.5, drip=0)
surf('card', col=(196, 188, 164), rough=.75, grime=.4, drip=0)
surf('conc', col=(120, 118, 111), rough=.84, photo='concrete_layers_02', pmix=.95, psat=.3, tile=6.67, hd=.04, big=.16, grime=.75, grimecol=(38, 36, 32), drip=.35, wear=.5, wearcol=(158, 153, 142), round=.04, ao=.5, aod=1.6)
surf('tread', 'conc', col=(98, 96, 90), rough=.7, scr=.5, scrcol=(136, 132, 122), drip=0, dust=0)
surf('yel', col=(182, 148, 60), rough=.5, wear=.7, wearcol=(112, 108, 98), scr=.6, scrcol=(120, 114, 98), grime=.6, drip=.1)
surf('rail', col=PG, rough=.35, wear=.6, wearcol=(140, 140, 130), scr=.5, scrcol=(128, 140, 130), rust=.12, grime=.5, drip=.2, round=.02)
surf('mirr', col=(150, 160, 164), rough=.08, chrome=.5, grime=.4, drip=.3, dust=.1, fine=.0002)
surf('fanb', col=(92, 98, 98), rough=.5, photo='rusty_metal_04', pmix=.3, psat=0, tile=3, hd=.004, rust=.3, grime=.9, drip=.4, dust=.6, dustcol=(84, 76, 64), wear=.4, wearcol=(140, 138, 130))
surf('brass', col=(150, 116, 58), rough=.30, chrome=.42, grime=.85, grimecol=(38, 30, 16), drip=0, wear=.5, wearcol=(196, 162, 92), scr=.35, scrcol=(196, 164, 100), fine=.0008)
surf('nickel', col=(156, 153, 144), rough=.22, chrome=.5, grime=.7, grimecol=(40, 34, 26), drip=0, wear=.3, wearcol=(190, 186, 176), scr=.4, scrcol=(196, 194, 186), fine=.0006)
surf('iron', col=(46, 47, 48), rough=.50, photo='rusty_metal_04', pmix=.25, psat=0, tile=3, hd=.005, wear=.5, wearcol=(98, 94, 88), rust=.22, grime=.6, drip=.2)
surf('fob', col=(30, 31, 34), rough=.42, grime=.4, drip=0, wear=.6, wearcol=(74, 74, 76), scr=.5, scrcol=(80, 80, 82), round=.01, aod=.2)
surf('fobbtn', col=(62, 64, 68), rough=.5, grime=.5, drip=0, wear=.4, wearcol=(110, 110, 112), round=.01, aod=.15)
surf('tagy', col=(198, 170, 88), rough=.45, grime=.6, drip=0, wear=.4, wearcol=(150, 130, 80), scr=.4, scrcol=(150, 130, 70), aod=.15, round=.008)
for n_, c_ in (('tagg', (92, 134, 108)), ('tagb', (92, 122, 148)), ('tagr', (156, 74, 64))): surf(n_, 'tagy', col=c_, wearcol=tuple(int(v * .75) for v in c_), scrcol=tuple(int(v * .8) for v in c_))
surf('leath', col=(74, 50, 36), rough=.55, photo='brown_leather', pmix=.6, psat=.2, tile=.8, wear=.6, wearcol=(120, 86, 60), grime=.4, drip=0, aod=.2)
surf('capr', col=(140, 32, 32), rough=.88, photo='cotton_jersey', pmix=.6, psat=0, tile=.7, hd=.003, grime=.8, grimecol=(40, 18, 18), drip=0, bleach=((170, 74, 66), .5), wear=.45, wearcol=(176, 96, 84), ao=.6, aod=.5, big=.12, round=.015)
surf('capin', col=(60, 20, 20), rough=.9, grime=.4, drip=0, aod=.5)
surf('sweat', col=(120, 108, 88), rough=.9, grime=.6, drip=0, aod=.4)
surf('paper', col=(222, 216, 200), rough=.8, grime=.2, drip=0, aod=.2, fine=.0003, round=0)
BO, RO, DE, SM, ST_ = {}, {}, {}, {}, {}


# ------------------------------------------------------------------------------------------------ Booth
WX, WZ, WY = 4.5, 4.0, 8.4      # half width, half depth, under the roof. Front (window) = +z, door on +x near the back
@unit(BO, 'Shell', cull=False, dens=lambda c, n: .4 if c[1] > 8.3 or c[1] < .02 else 1.25 if abs(n[1]) < .5 and c[1] > 3.2 else 1)
def _(s):
    s.box((0, .10, 0), (9.4, .20, 8.4), 'floorb', .04, skip='y'); s.box((4.95, .06, -1.85), (.9, .12, 4.0), 'floorb', .03, skip='y')
    def low(at, sz, ax, m='green'):      # steel panel below the windows, pressed frame outside, plywood inside
        s.box(at, sz, m, .02)
    low((0, 1.72, WZ - .12), (9.0, 3.05, .24), 'x'); low((-WX + .12, 1.72, 0), (.24, 3.05, 7.56), 'z'); low((0, 4.3, -WZ + .12), (9.0, 8.2, .24), 'x', 'cream'); low((WX - .12, 1.72, 1.98), (.24, 3.05, 3.60), 'z')
    for x in (-3, -1, 1, 3): s.prism(rrect(1.7, 2.3, .10, 2), 0, .05, 'green', at=(x, 1.72, WZ), caps='top', bev=0); s.prism(rrect(1.4, 2.0, .10, 2), 0, .012, 'green', at=(x, 1.72, WZ + .045), caps='top')
    for z in (-2.4, 0, 2.4): s.prism(rrect(2.05, 2.3, .10, 2), 0, .05, 'green', at=(-WX, 1.72, z), rot=RY(-90), caps='top')
    s.prism(rrect(3.0, 2.3, .10, 2), 0, .05, 'green', at=(WX, 1.72, 2.0), rot=RY(90), caps='top')
    for x, z in ((-WX + .15, WZ - .15), (WX - .15, WZ - .15), (-WX + .15, -WZ + .15), (WX - .15, -WZ + .15), (WX - .15, .16)): s.box((x, 4.3, z), (.34, 8.2, .34), 'green', .03, skip='yY')
    s.box((0, 4.3, WZ - .13), (.18, 8.2, .22), 'green', .02, skip='yY')
    for y, h in ((3.32, .16), (7.35, .16)): s.box((0, y, WZ - .12), (8.9, h, .32), 'green', .02); s.box((-WX + .12, y, 0), (.32, h, 7.6), 'green', .02)
    s.box((WX - .12, 3.32, 1.98), (.32, .16, 3.5), 'green', .02); s.box((WX - .12, 7.55, 0), (.32, .20, 7.6), 'green', .02)
    for at, sz in (((0, 7.9, WZ - .12), (8.9, 1.0, .22)), ((-WX + .12, 7.9, 0), (.22, 1.0, 7.6)), ((WX - .12, 8.05, 0), (.22, .8, 7.6))): s.box(at, sz, 'cream', .0)
    s.box((2.2, 3.44, WZ + .10), (1.9, .06, .62), 'steel', .02); s.box((2.2, 3.40, WZ - .35), (1.9, .06, .7), 'steel', .02)      # tray for the money
    s.box((0, 8.52, 0), (10.2, .26, 9.2), 'green', .05); s.box((0, 8.68, 0), (9.6, .10, 8.6), 'dark', .02, skip='y'); s.box((0, 8.36, 0), (9.0, .06, 8.0), 'cream', skip='Y')
    s.tube([(-4.7, 8.4, -4.4), (-4.7, .25, -4.4)], .10, 'steel', 6); s.tube([(4.1, 8.3, -3.7), (4.1, 5.6, -3.72)], .05, 'dark', 5); s.box((4.1, 5.3, -3.70), (.36, .56, .12), 'white', .02)
    s.box((0, 8.28, .6), (3.2, .12, .5), 'white', .02); s.box((0, 4.3, -WZ + .25), (8.4, 8.0, .03), 'ply', skip='zxXyY'); s.box((0, 1.65, WZ - .25), (8.4, 2.9, .03), 'ply', skip='ZxXyY'); s.box((-WX + .25, 1.65, 0), (.03, 2.9, 7.4), 'ply', skip='xyYzZ')
    s.decal('rates', (-2.4, 5.2, -WZ), (2.55, 3.4), '-z', worn=.06, depth=.05); s.decal('level2', (0, 7.92, WZ - .01), (2.3, .86), '+z', worn=.08, depth=.05); s.decal('rota', (3.0, 5.6, -WZ + .27), (1.1, 1.42), '+z', rot=-2, depth=.06); s.touch((2.2, 3.45, WZ), 1.3, .8, ['steel']); s.touch((4.4, 3.8, .3), .8, .6, ['green'])


@unit(BO, 'Door', cull=False)
def _(s):   # hinge at (4.38, -3.72) .. handle near z 0. Closed as built
    z0, z1 = -3.66, -.05; zm, w = (z0 + z1) / 2, z1 - z0; x = WX - .12
    s.box((x, 1.85, zm), (.18, 3.24, w), 'green', .03); s.prism(rrect(w - .8, 2.3, .1, 2), 0, .04, 'green', at=(x + .09, 1.85, zm), rot=RY(90), caps='top')
    for z in (z0 + .17, z1 - .17): s.box((x, 5.4, z), (.18, 3.9, .34), 'green', .03)
    s.box((x, 7.22, zm), (.18, .34, w), 'green', .03); s.box((x + .13, 3.55, z1 - .22), (.10, .46, .16), 'chrome', .02); s.tube([(x + .17, 3.62, z1 - .22), (x + .30, 3.62, z1 - .22), (x + .30, 3.60, z1 - .72)], .035, 'chrome', 6); s.tube([(x - .10, 3.62, z1 - .22), (x - .24, 3.62, z1 - .22), (x - .24, 3.60, z1 - .72)], .035, 'chrome', 6); s.touch((x, 3.6, z1 - .4), .9, .8)
    for y in (1.0, 6.6): s.cyl((x + .10, y, z0), .06, .5, 'steel', 'y', 7)


@unit(RO, 'Counter', cull=True, floor=True)
def _(s):   # 5.4 x 3.2 x 2.2, back to the window (+z), he sits at -z
    s.box((0, 3.12, 0), (5.4, .16, 2.2), 'lino', .03); s.box((0, 3.11, -1.105), (5.4, .19, .04), 'chrome', .01); s.box((-2.58, 1.52, .05), (.14, 3.04, 1.95), 'ply', .01); s.box((0, 1.95, 1.0), (5.1, 2.2, .08), 'ply')
    s.box((1.68, 1.54, .02), (1.9, 3.0, 1.9), 'white', .03)
    for y in (.55, 1.45, 2.4): s.box((1.68, y, -.95), (1.74, .80, .06), 'white', .02); s.box((1.68, y + .22, -1.0), (.6, .08, .08), 'chrome', .02)
    s.box((1.68, 2.98, -.94), (.2, .05, .04), 'hole'); s.touch((-.9, 3.2, -.6), 1.7, .9, ['lino']); s.box((-1.0, .75, .4), (3.0, .06, 1.1), 'ply', .01)


@unit(RO, 'Stool', cull=True, floor=True)
def _(s):
    for k in range(5): a = k * 72; R = RY(a); s.box(R @ Vector((.46, .22, 0)), (.92, .09, .16), 'chrome', .02, R @ RZ(-7)); s.cyl(R @ Vector((.86, .09, 0)), .09, .09, 'dark', 'z', 8, rot=R)
    s.cyl((0, .95, 0), .13, 1.4, 'dark', 'y', 9); s.cyl((0, 1.6, 0), .07, .9, 'chrome', 'y', 8); s.lathe((0, 2.02, 0), [(.30, 0), (.74, .04), (.80, .12), (.80, .28), (.70, .38), (.35, .42), (0, .40)], 'vinyl', 18); s.tube([(.79 * math.cos(t), 2.13, .79 * math.sin(t)) for t in np.linspace(0, tau, 19)[:-1]], .025, 'dark', 4, closed=True)
    s.box((.28, 2.425, .18), (.62, .02, .16), 'tape', .004, RY(34)); s.box((.18, 2.43, .02), (.5, .02, .15), 'tape', .004, RY(-40)); s.lathe((-.45, 2.385, -.18), [(.12, 0), (.10, .03), (0, .035)], 'foam', 7); s.box((.33, 1.86, .1), (.5, .04, .04), 'chrome', .01, RY(-20))


@unit(RO, 'Heater', cull=True, floor=True)
def _(s):   # two bars, a bent grid, its cord
    s.box((0, .88, -.12), (1.7, 1.2, .30), 'cream', .05); s.box((0, .88, .045), (1.46, .96, .05), 'chrome', skip='z'); [s.box((x, .15, -.05), (.10, .30, .62), 'dark', .02) for x in (-.62, .62)]
    for y in (.68, 1.06): s.cyl((0, y, .13), .045, 1.36, 'ceram', 'x', 7); [s.box((e * .70, y, .12), (.06, .14, .14), 'white', .01) for e in (-1, 1)]
    for i in range(7): x = -.6 + i * .2; b = .05 if i in (3, 4) else 0; s.tube([(x, .42, .05), (x, .46, .26), (x + b, .87, .28 - b * 1.6), (x, 1.30, .26), (x, 1.34, .05)], .013, 'chrome', 3, caps=False)
    s.cyl((.66, 1.52, -.12), .08, .07, 'dark', 'y', 8); s.tube([(-.8, .4, -.22), (-1.1, .06, -.35), (-1.5, .04, .1), (-1.9, .04, -.3), (-2.2, .04, -.62)], .025, 'dark', 4)


@unit(RO, 'Clock', cull=True, wall=True)
def _(s): s.lathe((0, 0, 0), [(.66, 0), (.68, .08), (.66, .16), (.60, .16), (.58, .08)], 'chrome', 24, axis='z'); s.lathe((0, 0, 0), [(.59, .07), (0, .07)], 'white', 24, axis='z'); s.decal('dial', (0, 0, .07), (1.16, 1.16), '+z', depth=.03)


@unit(RO, 'HandH', cull=False)
def _(s): s.prism([(-.03, -.08), (.03, -.08), (.028, .30), (0, .34), (-.028, .30)], .085, .097, 'dark', caps='top')
@unit(RO, 'HandM', cull=False)
def _(s): s.prism([(-.022, -.10), (.022, -.10), (.016, .48), (0, .51), (-.016, .48)], .102, .114, 'dark', caps='top'); s.cyl((0, 0, .11), .045, .04, 'chrome', 'z', 8, caps='top')


@unit(RO, 'Board', cull=True, wall=True)
def _(s):   # key board 3.0 x 2.2, twelve hooks, a small roof against dust
    s.box((0, 0, .05), (3.0, 2.2, .10), 'greenw', .015); [s.box((x, 0, .11), (.12, 2.2, .14), 'ply', .015) for x in (-1.46, 1.46)]; [s.box((0, y, .11), (3.04, .12, .14), 'ply', .015) for y in (-1.06, 1.06)]
    for i in range(12): x, y = -1.13 + i % 6 * .452, .66 - i // 6 * 1.018; s.tube([(x, y, .10), (x, y, .20), (x, y - .05, .235), (x, y - .02, .275), (x, y + .03, .28)], .018, 'brass', 5)
    s.decal('hooks', (0, .0, .10), (3.0, 2.19), '+z', depth=.03, worn=.12); s.touch((-.68, .4, .1), .5, .5)
    s.box((0, 1.66, .04), (2.2, 1.0, .05), 'white', .012); s.decal('leave', (0, 1.66, .065), (2.16, .97), '+z', depth=.02, worn=.05); [s.cyl((x, y, .07), .035, .02, 'steel', 'z', 6, caps='top') for x in (-1.0, 1.0) for y in (1.25, 2.07)]


# ------------------------------------------------------------------------------------------------ Deck
STEP, RUN, NST = .5, .80, 12
@unit(DE, 'Flight', cull=False, dens=lambda c, n: 1 if abs(n[1]) > .5 or n[2] > .5 else .55)
def _(s):   # 6 wide, foot at z +4.8, top (y 6) at z -4.8: goes up to -z
    for i in range(NST):
        y, z = i * STEP, 4.8 - i * RUN; s.box((0, y + STEP / 2, z - .01), (6.0, STEP, .02), 'conc', skip='zxXyY'); s.box((0, y + STEP - .03, z - RUN / 2 + .03), (6.0, .06, RUN + .06), 'tread', .015, skip='yzxX'); s.box((0, y + STEP + .002, z - .02), (5.6, .008, .12), 'yel', skip='y')
    p = [(4.8, 0)] + [q for i in range(NST) for q in ((4.8 - i * RUN, (i + 1) * STEP), (4.8 - (i + 1) * RUN, (i + 1) * STEP))] + [(-4.8, 4.9), (3.5, 0)]
    for sx in (-1, 1): s.add([(sx * 3.0, y, z) for z, y in p], [tuple(range(len(p)))[::1 if sx > 0 else -1]], 'conc')
    s.grid(lambda u, v: ((u - .5) * 6, v * 4.9, 3.5 - v * 8.3), 1, 3, 'conc', flip=True); s.box((0, 5.45, -4.8), (6, 1.1, .01), 'conc', skip='ZxXyY')


@unit(DE, 'Landing', cull=False, dens=lambda c, n: 1 if n[1] > .5 else .6)
def _(s): s.box((0, -.55, 0), (6.0, 1.1, 6.0), 'conc', .03); s.box((0, .004, 2.86), (5.6, .008, .14), 'yel', skip='y')


@unit(DE, 'RailF', cull=False)
def _(s):   # rail along the flight, at x 0: two pipes, posts every third step
    k = STEP / RUN; Y = lambda z, h: (4.8 - z) * k + STEP * .5 + h
    s.tube([(0, .5, 5.5), (0, 3.4, 5.5), (0, Y(4.9, 3.2), 4.9), (0, Y(-4.4, 3.2), -4.4), (0, 9.2, -4.9), (0, 9.2, -5.4)], .10, 'rail', 7); s.tube([(0, 1.9, 5.5), (0, Y(4.9, 1.6), 4.9), (0, Y(-4.4, 1.6), -4.4), (0, 7.6, -4.9), (0, 7.6, -5.4)], .07, 'rail', 6)
    for z in (3.6, .4, -2.8): s.tube([(0, Y(z, -.2), z), (0, Y(z, 3.2), z)], .075, 'rail', 6); s.cyl((0, Y(z, -.2) + .16, z), .17, .06, 'steel', 'y', 8)
    s.cyl((0, .53, 5.5), .17, .06, 'steel', 'y', 8); s.touch((0, 4.5, 3.5), 2.2, .7); s.touch((0, 8, -2), 2.2, .7)


@unit(DE, 'RailL', cull=False)
def _(s):   # level rail 6 long along x, 3.2 high
    s.tube([(-3, 3.2, 0), (3, 3.2, 0)], .10, 'rail', 7); s.tube([(-3, 1.6, 0), (3, 1.6, 0)], .07, 'rail', 6); [(s.tube([(x, 0, 0), (x, 3.2, 0)], .075, 'rail', 6), s.cyl((x, .04, 0), .17, .06, 'steel', 'y', 8)) for x in (-2.7, 0, 2.7)]; s.touch((0, 3.2, 0), 1.6, .7)


@unit(DE, 'FanFrame', cull=False)
def _(s):   # hole in the wall 5 x 5, wall at z 0, looks to +z
    n = 28; s.ring(rectn(n, 5.4, 5.4) if n % 8 == 0 else on_rect(circle(3.4, n, a0=math.pi / 4), 5.4, 5.4), circle(2.32, n, a0=math.pi / 4), .55, 'fanb'); s.lathe((0, 0, 0), [(2.32, .55), (2.24, .40), (2.24, -.40)], 'fanb', n, axis='z', flip=False); s.box((0, 0, .27), (5.4, 5.4, .54), 'fanb', .03, skip='zZ'); s.lathe((0, 0, -.42), [(2.3, 0), (0, 0)], 'hole', n, axis='z')
    for r in (.75, 1.25, 1.75): s.tube([(r * math.cos(t), r * math.sin(t), .60) for t in np.linspace(0, tau, 23)[:-1]], .022, 'steel', 3, closed=True)
    for a in (45, 135, 225, 315): R = RZ(a); s.tube([R @ Vector((.0, 0, .63)), R @ Vector((2.5, 0, .60))], .035, 'steel', 4)
    s.cyl((0, 0, .62), .26, .06, 'steel', 'z', 10); [s.cyl((x, y, .57), .07, .05, 'steel', 'z', 6, caps='top') for x in (-2.45, 2.45) for y in (-2.45, 2.45)]; s.box((2.1, -2.95, .2), (.8, .5, .36), 'greenw', .03); s.tube([(2.1, -2.7, .2), (2.1, -2.4, .3)], .06, 'dark', 5)


@unit(DE, 'FanBlades', cull=False)
def _(s):   # turns about z
    s.lathe((0, 0, -.05), [(.42, 0), (.44, .1), (.40, .26), (.2, .32), (0, .33)], 'fanb', 12, axis='z')
    for k in range(5):
        R = RZ(k * 72); s.grid(lambda u, v, R=R: R @ Vector(((.36 + 1.78 * v), (u - .5) * (.62 + .66 * v), (u - .5) * -(.52 - .22 * v) + .05 + .10 * math.sin(u * 3.1))), 2, 3, 'fanb', back=True)


@unit(DE, 'Mirror', cull=True)
def _(s):   # round mirror for the corner of the ramp; arm to the wall at z 0
    s.box((0, -.4, .05), (.5, .9, .10), 'steel', .02); s.tube([(0, -.4, .1), (0, -.3, .9), (0, 0, 1.15)], .07, 'steel', 6); Q = RX(12)
    s.lathe((0, 0, 1.2), [(0, -.10), (1.15, -.02), (1.32, .10), (1.34, .16), (1.22, .20), (1.20, .16)], 'yel', 28, axis='z', rot=Q); s.lathe((0, 0, 1.2), [(1.21, .16), (1.0, .27), (.7, .36), (.35, .41), (0, .425)], 'mirr', 28, axis='z', rot=Q)
    for k in range(12): a = k / 12 * tau; s.box(Vector((0, 0, 1.2)) + Q @ Vector((1.29 * math.cos(a), 1.29 * math.sin(a), .185)), (.16, .36, .02), 'dark', 0, Q @ RZ(math.degrees(a)), skip='z')


@unit(DE, 'HeightBar', cull=False)
def _(s): s.box((0, 0, 0), (12.0, 1.0, .16), 'white', .03); s.decal('height', (0, 0, .08), (8.6, .98), '+z', worn=.10, depth=.05); s.decal('height', (0, 0, -.08), (8.6, .98), '-z', worn=.10, depth=.05); [s.box((e * 5.9, 0, 0), (.22, 1.06, .22), 'dark', .02) for e in (-1, 1)]; s.box((2.4, -.46, .05), (1.5, .16, .16), 'steel', .03, RZ(-3))
@unit(DE, 'BarChain', cull=False)
def _(s):
    for i in range(6): s.tube([Vector((0, 1.78 - i * .27, 0)) + RY(90 * (i % 2)) @ Vector((.075 * math.cos(t), .155 * math.sin(t), 0)) for t in np.linspace(0, tau, 7)[:-1]], .026, 'steel', 3, closed=True)
    s.box((0, .44, 0), (.12, .10, .24), 'steel', .01); s.cyl((0, 1.97, 0), .12, .06, 'steel', 'y', 8)


@unit(DE, 'LevelPlate', cull=True, wall=True)
def _(s): s.prism(rrect(4.0, 1.5, .12, 3), 0, .06, 'greenw', bev=.015); s.decal('level2', (0, 0, .06), (3.98, 1.48), '+z', depth=.03, worn=.07); [s.cyl((x, y, .07), .05, .03, 'steel', 'z', 6, caps='top') for x in (-1.88, 1.88) for y in (-.62, .62)]


# ------------------------------------------------------------------------------------------------ Small
def tagshape(s, m, pic, y=0, k=1.0):
    p = [(-.16, -.42), (.16, -.42), (.18, -.39), (.18, -.06), (.07, .03), (-.07, .03), (-.18, -.06), (-.18, -.39)]; s.prism([(x * k, (q + y) * k) for x, q in p], -.016 * k, .016 * k, m, bev=.005); s.decal(pic, (0, (-.235 + y) * k, .016 * k), (.27 * k, .27 * k), '+z', depth=.02); s.decal(pic, (0, (-.235 + y) * k, -.016 * k), (.27 * k, .27 * k), '-z', depth=.02)


def ringkey(s, m, pic, seed):     # hangs from the hook at 0, z 0: ring, car key, tag
    r = random.Random(seed); s.tube([(.11 * math.cos(t), -.10 + .11 * math.sin(t), 0) for t in np.linspace(0, tau, 11)[:-1]], .011, 'nickel', 4, closed=True)
    t = Shape(); tagshape(t, m, pic, 0); t.decals[0]['at'] = None; Q = RZ(r.uniform(-9, 9)) @ RX(-4); at = Vector((-.05, -.23, .035)); s.join(t, at, Q)
    for sg in (1, -1): n = Q @ Vector((0, 0, sg)); s.decal(pic, at + Q @ Vector((0, -.235, .016 * sg)), (.27, .27), normal=n, depth=.03, rot=math.degrees(math.atan2((Q @ Vector((1, 0, 0))).y, 1)) * sg)
    k = Shape(); k.prism(rrect(.20, .24, .05, 2, 0, -.10), -.022, .022, 'fob', bev=.006); k.prism([(-.035, -.21), (.035, -.21), (.035, -.60), (.0, -.65), (-.035, -.60)], -.009, .009, 'nickel'); [k.box((.030, -.30 - i * .07, 0), (.022, .035, .02), 'nickel') for i in range(4)]; s.join(k, (.055, -.20, -.02), RZ(r.uniform(4, 16)))


for n_, m_, p_, sd_ in (('Key2', 'tagy', 'tag2', 1), ('Key5', 'tagg', 'tag5', 2), ('Key8', 'tagb', 'tag8', 3), ('Key11', 'tagr', 'tag11', 4)):
    unit(SM, n_, cull=False)(lambda s, m=m_, p=p_, sd=sd_: ringkey(s, m, p, sd))


@unit(SM, 'Fob', cull=False)
def _(s):   # the key for the hand, 1.5 times life: fob lies along y, blade up, back to the palm (-z). Button in the middle
    rg = [(rrect(.30 * k, .60 * h, .11 * k, 4), z) for k, h, z in ((.80, .86, -.085), (.97, .98, -.055), (1, 1, 0), (.96, .97, .055), (.78, .86, .085))]; s.loft(rg, 'fob', caps='both')
    s.prism([(-.045, .27), (.045, .27), (.045, .82), (.0, .90), (-.045, .82)], -.014, .014, 'nickel', bev=.004); s.box((.0, .55, .015), (.028, .44, .010), 'iron', 0, skip='z')
    for i, d in enumerate((.02, .035, .012, .03, .02)): s.box((.052, .40 + i * .085, 0), (d, .045, .024), 'nickel')
    s.box((0, .30, 0), (.16, .07, .11), 'nickel', .012); s.tube([(.09 * math.cos(t), -.35 + .09 * math.sin(t), 0) for t in np.linspace(0, tau, 13)[:-1]], .012, 'nickel', 4, closed=True); s.decal('padlock', (0, -.14, .085), (.12, .12), '+z', depth=.03); s.touch((0, .05, .08), .16, .8)


@unit(SM, 'FobBtn', cull=False)
def _(s): s.lathe((0, .075, .076), [(.092, 0), (.092, .022), (.075, .034), (0, .030)], 'fobbtn', 16, axis='z'); s.decal('horn', (0, .075, .106), (.13, .13), '+z', depth=.03)
@unit(SM, 'FobTag', cull=False)
def _(s): tagshape(s, 'tagy', 'tag2', -.05, 1.15)


@unit(SM, 'Ticket', cull=False, dens=lambda c, n: 1.7 if n[1] > 0 else .5)
def _(s):   # lies on the ground plane, corners bent up; reads from +z
    f = lambda u, v: ((u - .5) * .62, .012 + .055 * abs(u - .5) ** 2 * 4 + .05 * max(0, v - .7) ** 2 * 11, (.5 - v) * .95); s.grid(f, 6, 7, 'paper', back=True); s.decal('ticket', (0, .03, 0), (.62, .95), '+y', depth=.14)


@unit(SM, 'Note', cull=False)
def _(s): s.grid(lambda u, v: ((u - .5) * 1.05, (v - .5) * .78, .012 + .04 * (1 - v) ** 2 * abs(u - .4)), 4, 4, 'paper', back=True); s.decal('note', (0, 0, .02), (1.05, .78), '+z', depth=.09); s.box((0, .37, .018), (.34, .12, .008), 'tape', 0, RZ(4))


@unit(SM, 'CoinBox', cull=True, wall=True)
def _(s):   # iron box on the pillar beside the altar: slot, plate, lock, lever that falls with a clack. 1.3 wide, 1.9 high
    s.box((0, 0, .34), (1.3, 1.9, .68), 'iron', .05); s.box((0, -.10, .69), (1.10, 1.30, .05), 'iron', .02); s.prism([(-.65, .95), (.65, .95), (.5, 1.18), (-.5, 1.18)], 0, .60, 'iron', bev=.03); s.box((0, .74, .70), (.52, .30, .06), 'brass', .02); s.box((0, .74, .735), (.055, .20, .01), 'hole', skip='z'); s.touch((0, .74, .74), .30, .9)
    s.prism(rrect(.84, .32, .03, 2), 0, .02, 'brass', at=(0, .30, .715), caps='top'); s.decal('light', (0, .30, .735), (.83, .31), '+z', depth=.02); s.box((-.62, .0, .74), (.10, .30, .10), 'iron', .02); s.box((-.62, -.5, .74), (.10, .30, .10), 'iron', .02)
    s.box((.40, -.30, .78), (.26, .24, .12), 'brass', .03); s.tube([(.32, -.19, .78), (.32, -.06, .78), (.40, .02, .78), (.48, -.06, .78), (.48, -.19, .78)], .026, 'nickel', 5); s.lathe((-.12, -.36, .715), [(.17, 0), (.17, .04), (.12, .06)], 'brass', 14, axis='z')
    for x, y in ((-.55, .84), (.55, .84), (-.55, -.84), (.55, -.84)): s.lathe((x, y, .68), [(.06, 0), (.045, .03), (0, .04)], 'iron', 7, axis='z')
    s.tube([(0, 1.18, .25), (0, 1.8, .22), (0, 4.0, .12)], .055, 'iron', 6, caps=False); [s.box((0, y, .10), (.30, .08, .20), 'iron', .02) for y in (1.9, 3.6)]


@unit(SM, 'BoxLever', cull=False)
def _(s): s.cyl((0, 0, .04), .09, .08, 'nickel', 'z', 10); s.tube([(0, 0, .07), (0, .26, .10)], .030, 'nickel', 5); s.lathe((0, .25, .10), [(0, 0), (.055, .03), (.06, .09), (0, .13)], 'fob', 8)


@unit(SM, 'Spot', cull=False)
def _(s):   # small lamp on a bent arm over the altar. Wall at z 0, light at (0, 0, 1.5) looks down
    s.lathe((0, -.4, 0), [(.26, 0), (.26, .05), (.18, .10)], 'iron', 12, axis='z'); s.tube([(0, -.4, .08), (0, -.1, .55), (0, .36, 1.0), (0, .46, 1.35), (0, .32, 1.5)], .045, 'brass', 6); s.lathe((0, -.12, 1.5), [(.42, 0), (.40, .10), (.22, .30), (.12, .40), (.10, .50), (0, .52)], 'greenw', 16); s.lathe((0, -.12, 1.5), [(.41, .002), (.39, .10), (.21, .29)], 'white', 16, flip=True)


@unit(SM, 'Coin', cull=False)
def _(s):   # .34 across
    s.lathe((0, 0, 0), [(0, 0), (.15, 0), (.17, .006), (.17, .034), (.155, .040), (.145, .034), (0, .034)], 'brass', 20); s.decal('coin', (0, .034, 0), (.27, .27), '+y', depth=.02); s.decal('coin', (0, 0, 0), (.27, .27), '-y', depth=.01)


def cap_point(a, t):    # crown: a = round, t = 0 rim .. 1 top. Front = +z: steeper there, a little fallen in on top, a dent on one side
    p = t * math.pi / 2; r = math.cos(p) ** .62; f = max(0, math.sin(a)); x, z = .66 * r * math.cos(a), .74 * r * math.sin(a) - .05 + .05 * f * math.sin(p * 2) * .5; y = .74 * math.sin(p) ** .92 - .05 * max(0, t - .62) * (1 + math.cos(a * 2 + .7)) + .04 * f * math.sin(p)
    d = math.exp(-((x - .42) ** 2 + (z - .30) ** 2) / .05) * t * .10; return (x - d, y - d, z - d * .6)


@unit(SM, 'Cap', cull=False, angle=75, dens=lambda c, n: 1)
def _(s):
    n = 20; m = 7; fn = lambda k: (lambda u, v: Vector(cap_point(-tau * u, v * .999)) * k); s.grid(fn(1), n, m, 'capr', closed_u=True); s.grid(lambda u, v: Vector(cap_point(-tau * u, v * .98)) * .965 + Vector((0, -.004, 0)), n, 4, 'capin', closed_u=True, flip=True); s.grid(lambda u, v: (.655 * math.cos(-tau * u) * (1 - .035 * 1), -.002 + v * .13, .73 * math.sin(-tau * u) * .965 - .05), n, 1, 'sweat', closed_u=True, flip=True)
    # peak: bent round the forehead, a crease in the middle
    def pk(u, v, d=0):
        a = math.radians(24 + 132 * u); r0 = Vector((.66 * math.cos(a), 0, .74 * math.sin(a) - .05)); L = .74 * math.sin(math.pi * (.10 + .80 * u)) ** .55; x = r0.x * (1 + .04 * v); z = r0.z + L * v; return (x, .02 + .045 * v - .30 * x * x * (.35 + .65 * v) - .05 * v * v - d, z)
    s.grid(lambda u, v: pk(1 - u, 1 - v), 14, 4, 'capr'); s.grid(lambda u, v: pk(u, 1 - v, .035), 14, 4, 'capr'); s.grid(lambda u, v: pk(1 - u, 1, v * .035), 14, 1, 'capr', flip=True)
    s.lathe((0, .715, -.05), [(.045, 0), (.04, .025), (0, .035)], 'capr', 8); s.box((0, .10, -.80), (.36, .12, .02), 'capr', .005); s.box((.0, .15, -.785), (.42, .02, .03), 'capin')
    for k in range(6): a = math.pi / 6 + k * math.pi / 3; s.tube([Vector(cap_point(a, t)) * 1.004 for t in (.02, .3, .55, .75, .9, .985)], .008, 'capr', 3, caps=False)
    s.decal('capbadge', (0, .33, .66), (.52, .52), normal=(0, .38, 1), depth=.35, only=['capr'], worn=.10); s.decal('thumb', (.24, .0, 1.02), (.27, .34), normal=(0, 1, .05), rot=-24, depth=.25, only=['capr']); s.touch((0, 0, 1.2), .5, .5, ['capr'])


@unit(SM, 'Print', cull=False)
def _(s): s.decal('friday', (0, .0, 0), (1.2, .9), '-y', depth=.2); s.grid(lambda u, v: ((u - .5) * 1.2, .010 + .05 * (u - .5) ** 2 + .025 * (v - .5) ** 2, (.5 - v) * .9), 4, 3, 'card', flip=True)


# ------------------------------------------------------------------------------------------------ Steel
def window(s, w, h=4.8, tray=False):     # frame for a hole w x h in a wall .5 thick (z -.25 .. .25), middle of the hole at 0, outside = +z
    for e in (-1, 1): s.box((e * (w / 2 - .11), 0, 0), (.22, h, .62), 'greenw', .03); s.box((0, e * (h / 2 - .11), 0), (w, .22, .62), 'greenw', .03)
    s.box((0, 0, 0), (.16, h - .4, .30), 'greenw', .02, skip='yY'); s.box((0, -h / 2 - .02, .44), (w + .3, .10, .50), 'steel', .02, RX(6)); s.box((0, -h / 2 + .24, 0), (w - .4, .05, .16), 'dark'); s.box((0, h / 2 - .24, 0), (w - .4, .05, .16), 'dark')
    for e in (-1, 1): s.box((e * (w / 2 - .24), 0, 0), (.05, h - .5, .16), 'dark', 0, skip='yY')
    if tray: s.box((-w / 4, -h / 2 + .26, .15), (1.9, .07, 1.5), 'steel', .02); s.box((-w / 4, -h / 2 + .62, 0), (2.1, .62, .10), 'steel', .02); s.box((-w / 4, -h / 2 + .52, .0), (1.6, .32, .13), 'hole'); s.touch((-w / 4, -h / 2 + .3, .4), 1.1, .9, ['steel']); s.lathe((-w / 4, .1, .14), [(.34, 0), (.34, .05), (.27, .07), (.26, .02), (0, .02)], 'steel', 16, axis='z'); [s.box((-w / 4, .1 + y, .165), (.36 if abs(y) < .1 else .26, .035, .02), 'hole', skip='z') for y in (-.14, -.05, .05, .14)]
unit(ST_, 'WinA', cull=True)(lambda s: window(s, 6.0))
unit(ST_, 'WinB', cull=True)(lambda s: window(s, 7.0, tray=True))


def grille(s, x0, x1, y1, f, ends=None, rail=True, sd=1):    # bars every .5, short links in brick pattern; f bends a point; ends(y) = ragged length
    r = random.Random(sd); n = int((y1 - .2) / .5); L = [x1 if not ends else ends(k, r) for k in range(n + 1)]; seg = 1 if ends is None else 5
    for k in range(1 if rail else 0, n + 1): y = .2 + k * .5; s.tube([f(x0 + (L[k] - x0) * i / seg, y) for i in range(seg + 1)], .055, 'galv', 4, caps=ends is not None)
    if rail: s.box((sum((x0, x1)) / 2, .17, 0), (x1 - x0, .34, .16), 'galv', .03) if ends is None else s.tube([f(x0 + (L[0] - x0) * i / seg, .17) for i in range(seg + 1)], .12, 'galv', 4)
    for k in range(n):
        x = x0 + (.5 if k % 2 else 1.5)
        while x < min(L[k], L[k + 1]) - .1:
            p = [f(x - .06, .2 + k * .5), f(x + .06, .2 + k * .5), f(x + .06, .7 + k * .5), f(x - .06, .7 + k * .5)]; s.add(p, [(0, 1, 2, 3)], 'galv'); s.n -= 1; s.backside([Vector(q) for q in p], [(0, 1, 2, 3)], 'galv', .03); x += 2.0


surf('galv', col=(112, 118, 118), rough=.42, photo='blue_metal_plate', pmix=.3, psat=0, tile=3, hd=.002, rust=.26, grime=.6, drip=.35, wear=.4, wearcol=(150, 152, 148), scr=.4)
@unit(ST_, 'GrilleHalf', cull=False)
def _(s): grille(s, 0, 9.8, 10.8, lambda x, y: (x, y, 0))
@unit(ST_, 'GrilleRail', cull=False)
def _(s): s.prism([(-.12, -.16), (.14, -.16), (.14, -.07), (-.02, -.07), (-.02, .07), (.14, .07), (.14, .16), (-.12, .16)], 0, 11, 'galv', plane='xz', caps='none')
@unit(ST_, 'GrilleBox', cull=False)
def _(s): s.box((0, .55, 0), (10.0, 1.1, 1.2), 'greenw', .06, skip='xX'); [s.box((x, .55, .61), (.10, 1.0, .03), 'greenw', 0, skip='z') for x in (-4, 0, 4)]


def torn(k):     # curls to +z, more at the foot
    def f(x, y):
        a = 0; X = Z = 0; h = 1.15 - .07 * y + .10 * math.sin(y * 1.9 + k); n = 6
        for i in range(n): a += x / n * .21 * h; X += math.cos(a) * x / n; Z += math.sin(a) * x / n
        return (X, y - .035 * x * x * (1 if y > 3 else .2), Z)
    return f
@unit(ST_, 'TornL', cull=False)
def _(s): grille(s, .05, 4, 10.6, torn(0), lambda k, r: 4.9 + 1.0 * math.sin(k * .55) + r.uniform(-.55, .55) - .05 * k, sd=5)
@unit(ST_, 'TornR', cull=False)
def _(s): grille(s, .05, 4, 10.6, torn(2), lambda k, r: 3.6 + .9 * math.sin(k * .45 + 2) + r.uniform(-.5, .5) - .03 * k, sd=9)


@unit(ST_, 'SmallGate', cull=False)
def _(s):   # hinge at x 0, goes to -x, 3.9 wide, 5.4 high
    s.tube([(-.1, .3, 0), (-.1, 5.3, 0), (-.18, 5.4, 0), (-3.7, 5.4, 0), (-3.78, 5.3, 0), (-3.78, .3, 0)], .09, 'rail', 6, closed=True); s.tube([(-.1, 2.9, 0), (-3.78, 2.9, 0)], .06, 'rail', 5, caps=False)
    for i in range(8): s.tube([(-.51 - i * .41, .3, 0), (-.51 - i * .41, 5.4, 0)], .045, 'rail', 4, caps=False)
    s.box((-3.55, 2.9, 0), (.5, .7, .22), 'steel', .03); s.cyl((-3.62, 3.0, .13), .10, .05, 'brass', 'z', 10, caps='top'); s.box((-3.62, 3.0, .158), (.02, .10, .01), 'hole', skip='z'); s.touch((-3.5, 3.6, 0), 1.0, .7)
    for y in (1.0, 4.6): s.cyl((.02, y, 0), .10, .34, 'steel', 'y', 7)
@unit(ST_, 'GatePost', cull=False)
def _(s): s.box((0, 2.85, 0), (.30, 5.7, .30), 'rail', .03, skip='y'); s.box((0, 5.74, 0), (.36, .08, .36), 'steel', .02); s.box((0, .05, 0), (.7, .10, .7), 'steel', .02); s.decal('hazb', (0, 2.2, .15), (2.4, .30), '+z', rot=90, worn=.2, depth=.05); s.decal('hazb', (0, 2.2, -.15), (2.4, .30), '-z', rot=90, worn=.2, depth=.05)


@unit(ST_, 'StairGate', cull=False)
def _(s):   # 5.7 x 9.4 in the way to the stair, flat steel, middle of the foot
    for x in (-2.78, 0, 2.78): s.box((x, 4.7, 0), (.14, 9.4, .16), 'rail', .02)
    for y in (.12, 3.4, 9.3): s.box((0, y, 0), (5.7, .16, .14), 'rail', .02)
    for i in range(13): x = -2.4 + i * .4; s.box((x, 4.7, 0), (.09, 9.2, .035), 'rail', 0, skip='yY') if abs(x) > .1 else None
    s.box((.28, 3.6, 0), (.5, 1.1, .24), 'steel', .03); s.cyl((.28, 3.8, .14), .11, .06, 'brass', 'z', 10, caps='top')


@unit(ST_, 'FuseBody', cull=True, wall=True)
def _(s):   # 2.6 x 3.0 x .55, open front, four levers for the four rows and small breakers
    s.box((0, 0, .02), (2.6, 3.0, .04), 'gmach', .01)
    for e in (-1, 1): s.box((e * 1.27, 0, .27), (.06, 3.0, .54), 'gmach', .012); s.box((0, e * 1.47, .27), (2.6, .06, .54), 'gmach', .012)
    s.box((0, 0, .16), (2.3, 2.7, .05), 'white', .01); [s.box((-.81 + i * .54, .50, .25), (.36, .92, .16), 'dark', .03) for i in range(4)]; s.box((0, -.62, .22), (2.1, .34, .10), 'dark', .02); [s.box((-.94 + i * .17, -.62, .29), (.12, .20, .08), 'white' if i not in (3, 8) else 'dark', .01) for i in range(12)]
    s.decal('rows', (0, 1.12, .185), (2.2, .22), '+z', depth=.02); s.decal('fuse', (0, -1.05, .185), (2.1, .36), '+z', depth=.02)
    for i in range(6): x = -.8 + i * .3; s.tube([(x, -.46, .24), (x + .05, -.25, .32), (x * .9, -.05, .24)], .022, ('capr', 'dark', 'yel')[i % 3], 4, caps=False)
    for x in (-.6, 0, .6): s.tube([(x, 1.5, .27), (x, 6.0, .27)], .09, 'steel', 6, caps=False); s.cyl((x, 1.55, .27), .13, .12, 'steel', 'y', 6)
surf('gmach', col=(92, 100, 102), rough=.42, photo='green_metal_rust', pmix=.4, psat=0, tile=3.3, hd=.004, wear=.6, wearcol=(130, 126, 116), scr=.6, scrcol=(134, 136, 130), rust=.2, drip=.3, grime=.7, dust=.5, round=.03)
@unit(ST_, 'FuseDoor', cull=False)
def _(s): s.box((0, 0, .57), (2.6, 3.0, .05), 'gmach', .015); s.prism(rrect(2.2, 2.6, .08, 2), 0, .03, 'gmach', at=(0, 0, .595), caps='top'); s.box((1.05, 0, .65), (.16, .5, .10), 'dark', .02); s.decal('bolt', (0, .5, .625), (.9, .8), '+z', depth=.02, worn=.15)
@unit(ST_, 'FuseLever', cull=False)
def _(s): s.box((0, .16, .06), (.12, .42, .10), 'redg', .03, RX(-24)); s.cyl((0, 0, 0), .07, .22, 'steel', 'x', 7)
surf('redg', col=(150, 40, 34), rough=.45, wear=.6, wearcol=(196, 150, 140), grime=.5, drip=0, round=.02)


# ------------------------------------------------------------------------------------------------ writing
GL = {'color': [30, 40, 40], 'material': 'Glass', 'transparency': .70, 'roughness': .05}
def panes(L, name='Glass'):
    s = Shape(); LIB['_n'] = {}
    for at, sz in L: s.box(at, sz, '_n')
    return simple(s, name, False)
def neon(s, name): return simple(s, name)


def writer(set_):
    S = {'set': set_}; go = sys.argv[2:]; want = lambda n: not go or n in go
    def booth(o):
        if want('GarageBooth'):
            t = Shape(); LIB['_n'] = {}; t.box((0, 8.20, .6), (2.9, .06, .30), '_n', .01)
            write('GarageBooth', {'Shell': (o['Shell'], S), 'Glass': (panes([((-2.2, 5.33, WZ - .12), (4.1, 3.9, .05)), ((2.2, 5.50, WZ - .12), (4.1, 3.56, .05)), ((-WX + .12, 5.33, 0), (.05, 3.9, 7.4)), ((WX - .12, 5.42, 2.0), (.05, 4.1, 3.4))]), GL), 'Door': (o['Door'], S), 'DoorGlass': (panes([((WX - .12, 5.26, -1.855), (.05, 3.65, 3.0))], 'DoorGlass'), GL), 'Tube': (neon(t, 'Tube'), {'color': [226, 255, 238], 'material': 'Neon'})},
                  colliders=[((0, .10, 0), (9.4, .20, 8.4)), ((0, 1.72, WZ - .12), (9, 3.25, .34)), ((-WX + .12, 1.72, 0), (.34, 3.25, 8)), ((WX - .12, 1.72, 2.0), (.34, 3.25, 3.8)), ((0, 4.3, -WZ + .12), (9, 8.2, .34)), ((0, 8.0, WZ - .12), (9, 1.0, .34)), ((-WX + .12, 8.0, 0), (.34, 1.0, 8)), ((WX - .12, 8.0, 0), (.34, .9, 8)), ((0, 8.55, 0), (10.2, .4, 9.2))],
                  hinges=[{'mesh': 'Door', 'with': ['DoorGlass'], 'at': (WX - .02, 4, -3.66), 'axis': [0, 1, 0], 'open': -100, 'collider': ((WX - .12, 3.8, -1.855), (.2, 7.2, 3.6)), 'note': 'opens outwards'}], lights=[{'at': (0, 7.9, .6), 'kind': 'tube', 'color': [226, 255, 236], 'bright': 1.8, 'range': 18, 'angle': 150, 'aim': [0, -1, 0]}], tags=['cover'], attrs={'Kind': 'booth'}, note='room inside 8.5 x 7.5 x 8.1, floor at y 0.2. Window with a money tray to +z, door on +x (hole 3.6 x 7). Glass has no box: bullets through, put thin breakable panes there. Rates on the back wall outside, LEVEL TWO over the window', points={'counter': (0, .2, 2.55), 'board': (-1.4, 5.2, -3.70), 'clock': (1.3, 6.5, -3.70), 'stool': (.9, .2, .9), 'heater': (-3.3, .2, .6), 'inside': (0, .2, -1.2)})
    def room(o):
        if want('BoothCounter'): write('BoothCounter', {'Counter': (o['Counter'], S)}, colliders=[((0, 1.6, 0), (5.4, 3.2, 2.2))], tags=['cover'], attrs={'Kind': 'wood'}, pivot='middle of the foot, back to +z', note='5.4 long, 2.2 deep, top at 3.2 (the desk of Map_M4); in GarageBooth at (0, .2, 2.55), drawers to the room')
        if want('BoothStool'): write('BoothStool', {'Stool': (o['Stool'], S)}, colliders=[((0, 1.2, 0), (1.5, 2.4, 1.5))], tags=['Prop'], attrs={'Kind': 'chair'}, note='seat 2.42 high, taped')
        if want('BoothHeater'):
            b = Shape(); LIB['_n'] = {}; [b.cyl((0, y, .13), .052, 1.24, '_n', 'x', 7, caps='none') for y in (.68, 1.06)]
            write('BoothHeater', {'Heater': (o['Heater'], S), 'Bars': (neon(b, 'Bars'), {'color': [255, 92, 48], 'material': 'Neon', 'glow': 2})}, lights=[{'at': (0, .9, .7), 'kind': 'heater', 'color': [255, 120, 70], 'bright': .7, 'range': 6, 'angle': 0}], tags=['Prop'], attrs={'Kind': 'metal'}, note='still warm: somebody sat here until just now. Bars = glow, away when the power goes', shadow=False)
        if want('BoothClock'):
            for n, a in (('HandH', -(11 + 51 / 60) * 30), ('HandM', -51 * 6)): o[n].data.transform((CONV @ RZ(a) @ CONV.inverted()).to_4x4())
            write('BoothClock', {'Clock': (o['Clock'], S), 'HandH': (o['HandH'], S), 'HandM': (o['HandM'], S)}, hinges=[{'mesh': 'HandH', 'at': (0, 0, .09), 'axis': [0, 0, -1], 'step': 30}, {'mesh': 'HandM', 'at': (0, 0, .11), 'axis': [0, 0, -1], 'step': 6}], pivot='middle, back on the wall (z 0), looks to +z', attrs={'Kind': 'clock'}, note='stands at 23:51 (script); 23:30 = turn HandH by -10.5, HandM by -126 degrees', shadow=False)
        if want('KeyBoard12'): write('KeyBoard12', {'Board': (o['Board'], S)}, pivot='middle, back on the wall (z 0), looks to +z', attrs={'Kind': 'wood'}, tags=['Prop'], note='board 3.0 x 2.2, over it the sign LEAVE THE KEY. WE MOVE THE CARS. (up to y 2.16). Twelve numbered hooks. Hook n: x = -1.13 + ((n-1) % 6) * 0.452, y = 0.66 - floor((n-1)/6) * 1.018, z 0.235. Hang GarageKey2, 5, 8, 11 there', shadow=False)
    def deck(o):
        cp = lambda items, n: copies([(o[k], M) for k, M in items], n)
        if want('GarageStair'):
            write('GarageStair', {'Stair': (cp([('Flight', place())], 'gs'), S), 'RailL': (cp([('RailF', place(-2.8))], 'g1'), S), 'RailR': (cp([('RailF', place(2.8))], 'g2'), S)}, pivot='middle of the foot line: foot at z +4.8 (y 0), top at z -4.8 (y 6), goes up to -z', attrs={'Kind': 'concrete', 'Wedge': '6 x 6 x 9.6'}, tags=['cover'], colliders=[], note='6 wide, 12 steps of 0.5 x 0.8. Collision: a Wedge 6 x 6 x 9.6 (foot at +z), rails as thin boxes 3.2 high at x +-2.8. Two flights and GarageLanding = 12 up')
            write('GarageLanding', {'Slab': (cp([('Landing', place())], 'gl'), S)}, pivot='middle of the top side', attrs={'Kind': 'concrete'}, colliders=[((0, -.55, 0), (6, 1.1, 6))], note='6 x 6, top at y 0; yellow edge to +z')
        if want('GarageRail'): write('GarageRail', {'Rail': (o['RailL'], S)}, colliders=[((0, 1.65, 0), (6, 3.3, .25))], attrs={'Kind': 'metal'}, tags=['Prop'], note='6 long along x, 3.2 high; ends touch the next one')
        if want('GarageFan'): write('GarageFan', {'Frame': (o['FanFrame'], S), 'Blades': (o['FanBlades'], S)}, colliders=[((0, 0, .3), (5.4, 5.4, .7))], hinges=[{'mesh': 'Blades', 'at': (0, 0, 0), 'axis': [0, 0, 1], 'spin': 420}], pivot='middle of the fan, wall at z 0, looks to +z', tags=['cover'], attrs={'Kind': 'fan'}, note='the pulse of the garage: Blades turn about z, stop them in beat 4.3 (slow down over 4 s). Its shaft is .4 deep behind the wall: hole 4.8 round or nothing behind')
        if want('RampMirror'): write('RampMirror', {'Mirror': (o['Mirror'], S)}, pivot='middle of the glass, wall at z 0 (arm 1.2 long), looks to +z and a little down', attrs={'Kind': 'glass'}, tags=['breakable'], note='2.7 across')
        if want('HeightBar'): write('HeightBar', {'Bar': (o['HeightBar'], S), 'Chains': (cp([('BarChain', place(-4.8)), ('BarChain', place(4.8))], 'hc'), S)}, hinges=[{'mesh': 'Bar', 'with': ['Chains'], 'at': (0, 2.0, 0), 'axis': [1, 0, 0], 'swing': 6}], pivot='middle of the bar, ceiling hooks at y 2.0', attrs={'Kind': 'metal'}, tags=['Prop'], note='12 wide, over the mouth of the ramp; bent where a roof has hit it. May swing')
        if want('LevelSign'): write('LevelSign', {'Sign': (o['LevelPlate'], S)}, pivot='middle, back on the wall (z 0), looks to +z', attrs={'Kind': 'metal'}, tags=['Q2'], note='4.0 x 1.5: 2, LEVEL TWO, remember your row, A B C D', shadow=False)
    def small(o):
        for n in ('2', '5', '8', '11'):
            if want('GarageKey' + n): write('GarageKey' + n, {'Key': (o['Key' + n], S)}, pivot='the hook: the ring hangs on it, looks to +z', attrs={'Kind': 'key', 'Bay': int(n)}, tags=['use'], shadow=False)
        if want('CarFob'):
            led = Shape(); LIB['_n'] = {}; led.cyl((.0, .215, .076), .022, .012, '_n', 'z', 8, caps='top'); o['FobTag'].data.transform(place(0, -.41, 0))
            write('CarFob', {'Fob': (o['Fob'], S), 'Button': (o['FobBtn'], S), 'Tag': (o['FobTag'], S), 'Led': (simple(led, 'Led', False), {'color': [255, 70, 50], 'material': 'Neon'})}, hinges=[{'mesh': 'Button', 'at': (0, .075, .09), 'slide': [0, 0, -.022]}, {'mesh': 'Tag', 'at': (0, -.44, 0), 'axis': [0, 0, 1], 'swing': 14}], pivot='middle of the fob; blade up (+y), button to +z', attrs={'Kind': 'key'}, note='for the hand: thumb on Button. Led on while pressed. Tag 2 hangs down', shadow=False)
        if want('ParkingTicket'): write('ParkingTicket', {'Ticket': (o['Ticket'], S)}, pivot='middle, lies flat, reads from +z', attrs={'Kind': 'paper'}, tags=['use'], note='LEVEL 2 BAY 2, SUNDAY, in 23:04, paid until 24:00. On HerCar: point wiper, pitch 35', shadow=False)
        if want('BoothNote'): write('BoothNote', {'Note': (o['Note'], S)}, pivot='middle, back at z 0, looks to +z', attrs={'Kind': 'paper'}, tags=['use'], note='Phones do not work below the ramp. Shout. For the booth window (inside, reads outside) or the wall', shadow=False)
        if want('CoinBox'): write('CoinBox', {'Box': (o['CoinBox'], S), 'Lever': (o['BoxLever'], S)} if not o['BoxLever'].data.transform(place(-.12, -.36, .775)) else {}, hinges=[{'mesh': 'Lever', 'at': (-.12, -.36, .79), 'axis': [0, 0, 1], 'open': -110, 'note': 'coin in: goes to open at once, turns back while the light burns, clack at 0'}], colliders=[((0, .1, .36), (1.3, 2.2, .75))], pivot='middle of the box, wall at z 0, looks to +z; pipe goes up to y 4', attrs={'Kind': 'metal'}, tags=['use'], points={'slot': (0, .74, .74)}, note='hang it 3.2 high. Belongs to AltarSpot', shadow=False)
        if want('AltarSpot'):
            b = Shape(); LIB['_n'] = {}; b.lathe((0, -.14, 1.5), [(0, 0), (.12, .05), (.14, .14), (.06, .26), (0, .27)], '_n', 9)
            write('AltarSpot', {'Lamp': (o['Spot'], S), 'Bulb': (neon(b, 'Bulb'), {'color': [255, 222, 164], 'material': 'Neon'})}, lights=[{'at': (0, -.2, 1.5), 'kind': 'spot', 'color': [255, 216, 158], 'bright': 3, 'range': 26, 'angle': 88, 'aim': [0, -1, .12], 'note': 'the only lamp of the church, one coin'}], pivot='wall at z 0, light at (0, -.1, 1.5)', attrs={'Kind': 'lamp'}, shadow=False)
        if want('OldCoin'):
            write('OldCoin', {'Coin': (o['Coin'], S)}, pivot='middle of the lower side', attrs={'Kind': 'coin'}, note='.34 across. Three in a line beside her: .42 apart, the last one a little crooked until she pushes it straight', shadow=False)
        if want('MarcoCap'): write('MarcoCap', {'Cap': (o['Cap'], S)}, pivot='middle of the rim, peak to +z', attrs={'Kind': 'cloth'}, tags=['use'], note='lies on the seat: HerCar point seat, turned 25. Black thumb on the peak. Rim 1.32 x 1.48, fits an R6 head of 1.2 at scale 1', shadow=False)
        for n, set3, t in (('PhotoPrint4', 'Photo4', 'photo 4: from above, Marco pulls down his shutter. Her writing Friday the 23rd. stands on the back (turn it over). The picture alone for the screen: M4_Photo4_C'), ('PhotoPrintB', 'PhotoB', 'shop doors from above: the radio shop'), ('PhotoPrintC', 'PhotoC', 'shop doors from above: Ramos Print')):
            if not want(n): continue
            q = Shape(); LIB['_n'] = {}; q.grid(lambda u, v: ((u - .5) * 1.2, .016 + .05 * (u - .5) ** 2 + .025 * (v - .5) ** 2, (.5 - v) * .9), 4, 3, '_n'); pic = simple(q, 'Picture'); l = pic.data.uv_layers.new(name='UVMap').data
            for p in pic.data.polygons:
                for i in p.loop_indices: c = pic.data.vertices[pic.data.loops[i].vertex_index].co; l[i].uv = (c.x / 1.2 + .5, c.y / .9 + .5)
            pa = o['Print'].copy(); pa.data = o['Print'].data.copy(); bpy.context.scene.collection.objects.link(pa)
            if n != 'PhotoPrint4':     # only the last one has her writing: the others turn their back to a blank corner of the paper
                U = pa.data.uv_layers[0].data; a = np.array([U[i].uv[:] for i in range(len(U))]); lo, hi = a.min(0), a.max(0)
                for i in range(len(U)): U[i].uv = lo + (hi - lo) * .04 + (a[i] - lo) * .10
            write(n, {'Paper': (pa, S), 'Picture': (pic, {'set': set3})}, pivot='middle, lies flat, reads from +z', attrs={'Kind': 'paper'}, tags=['use'], note=t, shadow=False)
    def steel(o):
        cp = lambda items, n: copies([(o[k] if isinstance(k, str) else k, M) for k, M in items], n)
        if want('BoothWindow6'):
            w1 = lambda w: panes([((e * w / 4, 0, 0), (w / 2 - .3, 4.4, .05)) for e in (-1, 1)])
            write('BoothWindow6', {'Frame': (o['WinA'], S), 'Glass': (w1(6.0), {**GL, 'transparency': .74})}, pivot='middle of the hole, middle of the wall (.5 thick), outside = +z', attrs={'Kind': 'glass'}, tags=['breakable'], note='for a hole 6.0 x 4.8')
            write('BoothWindow7', {'Frame': (o['WinB'], S), 'Glass': (w1(7.0), {**GL, 'transparency': .74})}, pivot='middle of the hole, middle of the wall (.5 thick), outside = +z', attrs={'Kind': 'glass'}, tags=['breakable'], note='for a hole 7.0 x 4.8, with money tray and speaking hole')
        if want('RollGrille'):
            write('RollGrille', {'Bars': (cp([('GrilleHalf', place()), (mirrored(o['GrilleHalf']), place())], 'rg'), S), 'Rails': (cp([('GrilleRail', place(-9.88)), ('GrilleRail', place(9.88, 0, 0, 180))], 'rr'), S), 'Box': (cp([('GrilleBox', place(-5, 10.0, -.38)), ('GrilleBox', place(5, 10.0, -.38))], 'rb'), S)}, colliders=[((0, 5.4, 0), (20, 10.8, .3))], hinges=[{'mesh': 'Bars', 'at': (0, 0, 0), 'slide': [0, 10.2, 0], 'note': 'rolls up: slide and hide what is over the box, or scale y'}], pivot='middle of the foot', attrs={'Kind': 'grille'}, note='20 wide, 10.8 high, foot of the ramp. Bullets and eyes go through')
            write('GrilleTorn', {'Left': (cp([('TornL', place(-9.8))], 'tl'), S), 'Right': (cp([(mirrored(o['TornR']), place(9.8))], 'tr'), S)}, colliders=[((-8.6, 5, .9), (2.6, 10, 2)), ((8.8, 5, .7), (2.2, 10, 1.8))], pivot='same place as RollGrille; torn towards +z', attrs={'Kind': 'grille'}, note='what the van leaves of it. Rails and box of RollGrille stay')
        if want('SmallGate'): write('SmallGate', {'Gate': (o['SmallGate'], S), 'Post': (o['GatePost'], S)}, hinges=[{'mesh': 'Gate', 'at': (0, 0, 0), 'axis': [0, 1, 0], 'open': 96, 'collider': ((-1.95, 2.8, 0), (3.9, 5.3, .25))}], colliders=[((.24, 2.85, 0), (.3, 5.7, .3))] if not o['GatePost'].data.transform(place(.28)) else [], pivot='hinge on the ground, gate goes to -x', attrs={'Kind': 'gate'}, note='3.9 wide, 5.4 high, lock for key 2')
        if want('StairGate'): write('StairGate', {'Gate': (o['StairGate'], S)}, colliders=[((0, 4.7, 0), (5.7, 9.4, .25))], attrs={'Kind': 'grille'}, note='5.7 x 9.4, one sees and shoots through')
        if want('FuseCabinet'):
            ms = {'Box': (o['FuseBody'], S), 'Door': (o['FuseDoor'], S)}
            for i in range(4): ms[f'Row{i + 1}'] = (cp([('FuseLever', place(-.81 + i * .54, .48, .36))], f'Row{i + 1}'), S)
            write('FuseCabinet', ms, hinges=[{'mesh': 'Door', 'at': (-1.3, 0, .56), 'axis': [0, 1, 0], 'open': -128}] + [{'mesh': f'Row{i + 1}', 'at': (-.81 + i * .54, .48, .36), 'axis': [1, 0, 0], 'open': 110, 'note': f'clack, row {i + 1} goes out'} for i in range(4)], colliders=[((0, 0, .3), (2.6, 3.0, .6))], pivot='middle, back on the wall (z 0), looks to +z; pipes go up to y 6', attrs={'Kind': 'metal'}, tags=['cover'], note='levers ROW 1 to 4 up = light on')
    return {'Steel': steel, 'Booth': booth, 'Room': room, 'Deck': deck, 'Small': small}[set_]


if __name__ == '__main__':
    set_ = sys.argv[1]; sys.argv = [sys.argv[0], *sys.argv[2:]]
    if set_ == 'Booth': steps('Booth', BO, {'Shell': 1.0, 'Door': 1.05}, writer(set_), margin=.0015)
    elif set_ == 'Steel': steps('Steel', ST_, {'WinA': 1.0, 'WinB': 1.0, 'GrilleHalf': .55, 'GrilleRail': .5, 'GrilleBox': .6, 'TornL': .5, 'TornR': .5, 'SmallGate': .8, 'GatePost': .9, 'StairGate': .6, 'FuseBody': 1.7, 'FuseDoor': 1.6, 'FuseLever': 1.8}, writer(set_), margin=.0015)
    elif set_ == 'Room': steps('Room', RO, {'Counter': 1.0, 'Stool': 1.7, 'Heater': 1.8, 'Clock': 2.6, 'HandH': 2.6, 'HandM': 2.6, 'Board': 2.4}, writer(set_), margin=.002)
    elif set_ == 'Deck': steps('Deck', DE, {'Flight': .85, 'Landing': .7, 'RailF': .8, 'RailL': .9, 'FanFrame': 1.2, 'FanBlades': 1.1, 'Mirror': 1.5, 'HeightBar': 1.3, 'BarChain': 1, 'LevelPlate': 1.8}, writer(set_), margin=.002)
    else: steps('Small', SM, {'Key2': 2.2, 'Key5': 2.0, 'Key8': 2.0, 'Key11': 2.0, 'Fob': 3.0, 'FobBtn': 3.4, 'FobTag': 2.6, 'Ticket': 2.4, 'Note': 1.5, 'CoinBox': 1.1, 'BoxLever': 1.4, 'Spot': .9, 'Coin': 2.8, 'Cap': 1.5, 'Print': 1.6}, writer(set_), margin=.0045)
