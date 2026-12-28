# Set Metal: hanging lamp, main switch, camera box, wall phone, drainpipe, pistol case. python metal.py uv|C|N|R|write
from surfs5 import *
U = {}
surf('enamel', col=(206, 200, 184), rough=.24, grime=.7, grimecol=(70, 56, 38), wear=.8, wearcol=(40, 36, 34), rust=.12, drip=.3, dust=.4, scr=.2, scrcol=(120, 110, 96), big=.06, round=.02)
surf('enamelin', col=(236, 230, 212), rough=.22, grime=.25, drip=0, big=.03, ao=.25, rust=.05)
surf('cord5', col=(74, 60, 48), rough=.8, layer=(60, .3), grime=.4, drip=0, round=0)
surf('gbox', col=(86, 92, 92), rough=.46, photo='green_metal_rust', pmix=.45, psat=0, tile=3, hd=.005, wear=.7, wearcol=(140, 138, 130), scr=.5, scrcol=(150, 150, 144), rust=.16, drip=.4, grime=.8, dust=.4)
surf('redgrip', col=(142, 44, 36), rough=.42, wear=1.0, wearcol=(150, 146, 136), scr=.6, scrcol=(170, 164, 152), grime=.6, drip=0, big=.12)
surf('cbox', col=(150, 148, 136), rough=.5, photo='green_metal_rust', pmix=.4, psat=0, tile=3, hd=.004, wear=.5, wearcol=(96, 92, 84), scr=.4, scrcol=(110, 106, 98), rust=.14, drip=.35, grime=.7, dust=.4)
surf('ivory', col=(202, 190, 156), rough=.32, grime=.9, grimecol=(70, 54, 34), drip=.12, dust=.35, scr=.25, scrcol=(150, 138, 110), wear=.3, wearcol=(168, 150, 116), big=.08)
surf('zinc', col=(116, 122, 120), rough=.5, photo='green_metal_rust', pmix=.7, psat=.1, tile=2.6, hd=.012, wear=.6, wearcol=(70, 62, 54), rust=.34, drip=.7, grime=.8, foot=.6)
surf('walnut', col=(74, 48, 32), rough=.30, photo='wood_cabinet_worn_long', gdir='v', pmix=.9, psat=.35, tile=1.6, hd=.003, wear=.6, wearcol=(130, 92, 60), grime=.5, scr=.3, scrcol=(140, 104, 70), drip=0)
surf('felt', col=(168, 170, 164), rough=.95, photo='rough_linen', pmix=.4, psat=0, tile=.4, hd=.0008, prough=0, grime=.4, grimecol=(80, 76, 66), drip=0, big=.10, round=.01, ao=.7, aod=.25)
surf('wireR', col=(150, 46, 38), rough=.5, drip=0, round=0); surf('wireY', col=(190, 160, 60), rough=.5, drip=0, round=0); surf('wireB', col=(56, 86, 140), rough=.5, drip=0, round=0)


# ---------------- lamp
LY = -12.6
@unit(U, 'LampHook')
def _(s):
    s.lathe((0, 0, 0), [(0, -.42), (.06, -.42), (.10, -.34), (.30, -.20), (.36, -.06), (.36, 0)], 'pcast', 14); s.tube([(0, -.36, 0), (0, -.5, 0), (.09, -.58, 0), (.10, -.70, 0), (0, -.78, 0), (-.09, -.70, 0)], .03, 'steel5', 6)


@unit(U, 'LampCord', dens=lambda c, n: .45)
def _(s): s.tube([(0, -.72, 0), (.012, -4, .01), (-.008, -7.5, 0), (0, LY + 2.0, 0)], .055, 'cord5', 6); s.lathe((0, -.80, 0), [(0, -.16), (.09, -.14), (.09, .04), (0, .08)], 'black5', 8); s.lathe((0, LY + 1.98, 0), [(0, -.02), (.10, -.02), (.12, .1), (.075, .3), (0, .3)], 'black5', 8)


@unit(U, 'LampShade', dens=lambda c, n: 1.0)
def _(s):
    y = LY; n = 28; out = [(1.62, .0), (1.65, .03), (1.63, .07), (1.56, .09), (1.42, .36), (1.12, .72), (.74, .98), (.42, 1.10), (.34, 1.16), (.32, 1.62), (.26, 1.74), (.10, 1.80), (0, 1.80)]
    s.lathe((0, y, 0), out, 'enamel', n); s.lathe((0, y, 0), [(.0, 1.10), (.36, 1.06), (.72, .94), (1.09, .69), (1.38, .34), (1.53, .06), (1.62, 0)], 'enamelin', n, flip=False)
    s.lathe((0, y + .62, 0), [(0, 0), (.15, .0), (.15, .46), (0, .46)], 'brass5', 10)
    for k in range(3): a = tau * k / 3; s.cyl((.34 * math.cos(a), y + 1.38, .34 * math.sin(a)), .04, .08, 'steel5', 'x', 6, rot=RY(-math.degrees(a)))


def bulb(s):
    s.lathe((0, LY, 0), [(0, .10), (.12, .115), (.22, .19), (.26, .31), (.22, .45), (.14, .58), (.13, .66)], 'bulb5', 14)
surf('bulb5', col=(255, 236, 190), grime=0, drip=0)


# ---------------- main switch
@unit(U, 'SwitchBox', wall=True, dens=front(1.4, .6, .2, .5))
def _(s):
    R = lambda w, h, r=.12: rrect(w, h, r, 2); s.prism(R(1.84, 2.62, .06), 0, .08, 'woodd5', bev=.02); s.prism(R(1.5, 2.3), .08, .62, 'gbox', bev=.04, caps='none'); s.loft([(R(1.5, 2.3), .60), (inset(R(1.5, 2.3), .05), .65), (inset(R(1.5, 2.3), .11), .65), (inset(R(1.5, 2.3), .14), .62)], 'gbox', caps='top')
    for x in (-.66, .66):
        for y in (-1.06, 1.06): s.cyl((x, y, .665), .05, .05, 'steel5', 'z', 6, caps='top')
    for x in (-.80, .80): s.cyl((x, -.2, .35), .20, .12, 'pcast', 'x', 12, bev=.02)
    s.lathe((0, .42, .62), [(.43, 0), (.43, .10), (.38, .14), (.345, .14), (.34, .07), (0, .07)], 'brass5', 22, axis='z'); s.decal('meter', (0, .42, .69), (.67, .67), only=['brass5'], depth=.03)
    s.box((0, -.42, .63), (1.02, .48, .025), 'brass5', .006, skip='z'); s.decal('mainplate', (0, -.42, .645), (.96, .445), only=['brass5'], depth=.02)
    s.decal('onoff', (-.575, .42, .62), (.25, .875), only=['gbox'], depth=.06); s.decal('warn', (.42, -.88, .62), (.36, .33), only=['gbox'], depth=.06)
    s.lathe((.50, .92, .62), [(.11, 0), (.11, .05), (.08, .07), (0, .07)], 'steel5', 10, axis='z')
    for x in (-.4, .4): s.tube([(x, 1.10, .34), (x, 2.45, .34)], .11, 'gbox', 8, caps=False); s.cyl((x, 1.22, .34), .16, .14, 'steel5', n=6); s.box((x, 1.95, .17), (.36, .10, .34), 'steel5', .01, skip='z')
    s.tube([(0, -1.10, .34), (0, -1.9, .34)], .09, 'gbox', 8, caps=False); s.cyl((0, -1.22, .34), .14, .12, 'steel5', n=6)


@unit(U, 'SwitchLever', dens=lambda c, n: 1.3)
def _(s):
    a = math.radians(55); L = 1.46; e = lambda x, t: (x, -.2 + t * L * math.sin(a), .35 + t * L * math.cos(a))
    for x in (-1.0, 1.0): s.cyl((x * .955, -.2, .35), .15, .09, 'steel5', 'x', 10, bev=.02); s.tube([e(x, 0), e(x, .9), (x * .96, e(x, .985)[1], e(x, .985)[2]), (x * .84, *e(0, 1)[1:])], .062, 'steel5', 6)
    s.cyl(e(0, 1), .115, 1.5, 'redgrip', 'x', 12, bev=.035)
    for x in (-.78, .78): s.cyl((x, *e(0, 1)[1:]), .13, .08, 'steel5', 'x', 10)


@unit(U, 'SwitchLamp', dens=lambda c, n: 1)
def _(s): s.lathe((.50, .92, .68), [(.075, 0), (.07, .04), (.04, .07), (0, .08)], 'bulb5', 8, axis='z')


# ---------------- camera box
@unit(U, 'CamBody', wall=True, dens=front(1.5, .6, .2, .5))
def _(s):
    w, h, d = 1.6, 2.2, .62; O = rrect(w, h, .05, 1); I = rrect(w - .10, h - .10, .03, 1); s.loft([(O, 0), (O, d)], 'cbox'); s.ring(O, I, d, 'cbox'); s.loft([(I, .05), (I, d)][::-1], 'cbox'); quad(s, (0, 0, .055), w - .1, h - .1, 'cbox')
    s.box((-.18, .42, .11), (1.0, .72, .05), 'pcb5', .0, skip='z'); s.decal('board', (-.18, .42, .135), (1.0, .72), only=['pcb5'], depth=.03); s.box((-.42, .52, .19), (.30, .30, .12), 'black5', .01); s.box((.06, .30, .17), (.22, .16, .08), 'black5', .01)
    s.box((-.05, -.30, .14), (1.2, .20, .16), 'ivory', .015)
    for i in range(8): s.cyl((-.55 + i * .143, -.30, .225), .035, .02, 'brass5', 'z', 6, caps='top')
    s.box((-.35, -.76, .24), (.62, .44, .34), 'black5', .03); s.cyl((-.52, -.52, .26), .03, .06, 'wireR', n=6); s.cyl((-.2, -.52, .26), .03, .06, 'brass5', n=6)
    for k, (x0, x1, m) in enumerate(((-.52, -.41, 'wireR'), (-.2, .02, 'wireB'), (.55, .45, 'wireY'), (.5, .3, 'wireB'))):
        y0 = -.50 if k < 2 else .5 - k * .1; s.tube([(x0, y0, .26), (x0 + (.02 if k < 2 else .12), y0 * .5 - .12, .40), (x1, -.24, .34), (x1, -.28, .24)], .022, m, 5)
    s.cyl((.52, .72, .13), .13, .08, 'steel5', 'z', 10, caps='top')
    for x in (-.45, 0, .45): s.tube([(x, 1.08, .30), (x, 1.5, .30), (x, 1.62, .22), (x, 1.9, .10), (x, 2.3, .10)] if x else [(x, 1.08, .30), (x, 2.3, .30)], .055 if x else .10, 'black5' if x else 'gbox', 6, caps=False); s.cyl((x, 1.14, .30), .11 if x else .15, .10, 'steel5', n=6)
    for y in (.72, -.72): s.cyl((-.82, y, d), .045, .34, 'steel5', n=8)


@unit(U, 'CamDoor', dens=front(1.4, .5, .8, .4))
def _(s):
    s.prism(rrect(1.6, 2.2, .05, 1), .635, .69, 'cbox', bev=.015); s.ring(rrect(1.44, 2.04, .04, 1), rrect(1.34, 1.94, .03, 1), .632, 'black5', back=True)
    for i in range(5): s.box((0, -.55 - i * .09, .70), (.8, .035, .05), 'cbox', .01, rot=RX(28))
    s.lathe((.62, .05, .69), [(.11, 0), (.11, .04), (.08, .06), (0, .06)], 'steel5', 12, axis='z'); s.box((.62, .05, .765), (.05, .20, .05), 'steel5', .01); s.decal('cambox', (-.12, .55, .69), (.92, .445), only=['cbox'], depth=.02, rot=-2); s.decal('warn', (-.45, -.18, .69), (.38, .34), only=['cbox'], depth=.02)
surf('pcb5', col=(32, 72, 52), rough=.4, grime=.3, drip=0, round=0)


# ---------------- phone
PZ = .30
@unit(U, 'PhoneBody', wall=True, dens=front(1.8, .8, .2, .6))
def _(s):
    f = [(-.44, -.72), (.44, -.72), (.44, .30), (.36, .52), (-.36, .52), (-.44, .30)]; s.box((0, 0, .03), (1.08, 1.72, .06), 'woodd5', .015)
    s.prism(f, .06, PZ, 'ivory', bev=.045, caps='top'); s.lathe((0, -.22, PZ), [(.34, 0), (.34, .03), (.31, .05), (0, .05)], 'black5', 20, axis='z')
    s.decal('phonedial', (0, -.22, PZ + .05), (.60, .60), only=['black5'], depth=.03)
    for x in (-.30, .30): s.box((x, .46, PZ + .02), (.11, .12, .22), 'ivory', .02); s.box((x, .54, PZ + .13), (.10, .09, .05), 'ivory', .015)
    for i in range(5): s.box((0, .16 + i * .045, PZ), (.42, .018, .012), 'hole5', skip='z')
    s.box((-.34, -.62, .14), (.06, .06, .06), 'black5'); s.tube([(0, -.72, .15), (.05, -.95, .10), (.3, -1.05, .05), (.42, -1.6, .04), (.42, -2.2, .04)], .03, 'black5', 5, caps=False)


@unit(U, 'PhoneDial', dens=lambda c, n: 1.8)
def _(s):
    z = PZ + .06; c = (0, -.22)
    n = 40; O = circle(.262, n, *c); I = circle(.105, n, *c); holes = [circle(.036, 8, c[0] + .213 * math.cos(math.radians(62 + i * 29)), c[1] + .213 * math.sin(math.radians(62 + i * 29))) for i in range(10)]
    plate(s, O, [I, *holes], z, z + .035, 'steel5'); a = math.radians(-20); s.box((c[0] + .29 * math.cos(a), c[1] + .29 * math.sin(a), z + .03), (.10, .035, .05), 'steel5', .008, rot=RZ(-20))


@unit(U, 'PhoneHandset', dens=lambda c, n: 1.4)
def _(s):
    z = PZ + .20; s.tube([(-.38, .62, z), (-.24, .66, z + .05), (0, .675, z + .07), (.24, .66, z + .05), (.38, .62, z)], [.065, .07, .062, .07, .065], 'ivory', 8)
    for x in (-.42, .42): s.lathe((x, .62, z - .02), [(.0, -.17), (.13, -.17), (.155, -.13), (.145, -.03), (.09, .06), (0, .09)], 'ivory', 14, axis='z', rot=RY(-12 if x < 0 else 12)); s.lathe((x, .62, z - .02), [(0, -.174), (.10, -.174)], 'black5', 12, axis='z', rot=RY(-12 if x < 0 else 12), flip=False)


@unit(U, 'PhoneCord')
def _(s):
    a, b = Vector((-.36, -.62, .14)), Vector((-.42, .52, PZ + .14)); p = [tuple(a)]; N = 11
    for i in range(N * 6 + 1):
        t = i / (N * 6); w = tau * i / 6; q = a.lerp(b, t) + Vector((-.26 * math.sin(math.pi * t), -.45 * math.sin(math.pi * t) * (1 - t), .06 * math.sin(math.pi * t))); p.append((q.x + .055 * math.cos(w), q.y, q.z + .055 * math.sin(w)))
    s.tube(p + [tuple(b)], .015, 'ivory', 3, caps=False)


# ---------------- drainpipe
def pipe(s, y0, y1, collars):
    s.tube([(0, y0, .42), (0, y1, .42)], .20, 'zinc', 10, caps=False)
    for y in collars: s.lathe((0, y, .42), [(.20, -.14), (.255, -.12), (.255, .14), (.24, .17), (.20, .17)], 'zinc', 10)


@unit(U, 'PipeMid', cull=False, dens=lambda c, n: .30 if n[2] < -.5 else .8)
def _(s):
    pipe(s, 0, 10, (1.0, 6.0))
    for y in (3.2, 8.4): s.lathe((0, y, .42), [(.20, -.05), (.235, -.05), (.235, .05), (.20, .05)], 'pcast', 10); s.box((0, y, .11), (.10, .10, .22), 'pcast', .01, skip='z'); s.box((0, y, .02), (.46, .22, .04), 'pcast', .01, skip='z'); [s.cyl((x, y, .05), .035, .03, 'steel5', 'z', 6, caps='top') for x in (-.16, .16)]


@unit(U, 'PipeFoot', dens=lambda c, n: .8)
def _(s):
    s.tube([(0, 1.6, .42), (0, .62, .42), (0, .38, .50), (0, .25, .72), (0, .205, 1.02)], .20, 'zinc', 10, caps=False); s.tube([(0, .21, 1.02), (0, .25, .72), (0, .38, .50), (0, .52, .44)][::1], .165, 'hole5', 10); s.lathe((0, 1.30, .42), [(.20, -.14), (.255, -.12), (.255, .14), (.24, .17), (.20, .17)], 'zinc', 10)


@unit(U, 'PipeTop', dens=lambda c, n: .8)
def _(s):
    s.tube([(0, 0, .42), (0, .62, .42)], .20, 'zinc', 10, caps=False); O = lambda w, d, r: [(x, z + .50) for x, z in rrect(w, d, r, 2)]
    s.loft([(O(.42, .42, .16), .56), (O(.62, .52, .12), .70), (O(1.3, .90, .08), 1.25), (O(1.3, .90, .08), 1.68), (O(1.42, .98, .08), 1.72), (O(1.42, .98, .08), 1.80), (O(1.24, .84, .06), 1.80), (O(1.20, .80, .06), 1.35), (O(.5, .42, .06), .80)][::1], 'zinc', plane='xz', caps='top')
    s.box((0, 1.5, .03), (1.0, .14, .06), 'pcast', .01, skip='z')


# ---------------- pistol case
GUN = [(-.575, .33), (.50, .33), (.57, .24), (.53, .11), (.635, -.30), (.32, -.345), (.21, -.05), (-.09, -.065), (-.15, .085), (-.575, .10)]
GP = ((.0, .46), (.0, -.38))        # middle of the two places (x, z): front, back
def gunhole(cx, cz):
    o = []
    for i, p in enumerate(GUN):      # soft corners
        a, b, c = Vector(GUN[i - 1]), Vector(p), Vector(GUN[(i + 1) % len(GUN)])
        for q in (b + (a - b).normalized() * .035, b + (c - b).normalized() * .035): o.append((cx + q.x, cz - q.y))
    return o


@unit(U, 'CaseBox', floor=True, dens=lambda c, n: 1.6 if n[1] > .5 else .9)
def _(s):
    s.prism(rrect(2.16, 1.96, .05, 2), 0, .30, 'walnut', plane='xz', bev=.025, caps='foot'); s.loft([(rrect(2.16, 1.96, .05, 2), .28), (rrect(2.06, 1.86, .04, 2), .30), (rrect(2.0, 1.80, .03, 2), .30), (rrect(2.0, 1.80, .03, 2), .22)][::1], 'walnut', plane='xz')
    plate(s, rrect(2.0, 1.80, .03, 2), [gunhole(*p) for p in GP] + [rrect(.62, .20, .03, 2, -.62, .84 - .10)], .10, .235, 'felt', plane='xz', back=False); s.prism(rrect(1.99, 1.79, .03, 2), .08, .115, 'felt', plane='xz', caps='top')
    for x in (-.7, .7): s.box((x, .22, .985), (.16, .14, .03), 'brass5', .008)
    s.box((0, .16, 1.0), (.42, .05, .06), 'brass5', .01)
    for sx in (-1, 1):
        for sz in (-1, 1): s.box((sx * 1.05, .07, sz * .95), (.14, .13, .14), 'brass5', .015, skip='y')


@unit(U, 'CaseLid', dens=lambda c, n: 1.1)
def _(s):
    O = rrect(2.16, 1.96, .05, 2); I = rrect(2.0, 1.80, .03, 2); s.loft([(I, .49), (I, .31), (O, .31), (O, .48), (inset(O, .03), .52)], 'walnut', plane='xz', caps='top'); s.prism(rrect(1.99, 1.79, .03, 2), .455, .47, 'felt', plane='xz', caps='foot')
    for x in (-.7, .7): s.box((x, .38, .985), (.16, .14, .03), 'brass5', .008); s.cyl((x, .305, -.985), .035, .3, 'brass5', 'x', 6)
    s.prism(rrect(.7, .42, .06, 2), .518, .528, 'brass5', plane='xz', caps='top')


def writer(o):
    S = {'set': 'Metal'}; s = Shape(); bulb(s); b = s.obj('Bulb', cull=False); N = lambda c, g=4: {'color': list(c), 'material': 'Neon', 'glow': g}
    c = o['LampCord']; sh = copies([(c, Matrix.Identity(4)), (o['LampShade'], Matrix.Identity(4))], 'Swing'); T = 1.85
    write('LampPress', {'Hook': (o['LampHook'], S), 'Swing': (sh, S), 'Bulb': (b, N((255, 226, 170)))}, hinges=[{'mesh': 'Swing', 'with': ['Bulb'], 'at': (0, -.72, 0), 'axis': [0, 0, 1], 'swing': 24, 'note': f'one swing to and fro = {T} s; take also a little of the x axis. Works as one body: rotate all but Hook'}], lights=[{'at': (0, LY + .1, 0), 'kind': 'spot', 'mesh': 'Bulb', 'dir': [0, -1, 0], 'angle': 118, 'range': 42, 'color': [255, 214, 150]}],
          attrs={'Kind': 'lamp'}, pivot='the ceiling hook, 0 = ceiling', note=f'rim {-LY} under the hook: 7.4 high in a room of 20. The big hand reaches it. For a lower or higher ceiling scale the y of the whole model')
    d = o['SwitchLamp']; d2 = d
    write('MainSwitch', {'Box': (o['SwitchBox'], S), 'Lever': (o['SwitchLever'], S), 'Lamp': (d2, N((255, 96, 60)))}, colliders=[((0, 0, .33), (1.8, 2.6, .66))], hinges=[{'mesh': 'Lever', 'at': (0, -.2, .35), 'axis': [1, 0, 0], 'open': 110, 'note': 'built = up = ON. 110 = down = OFF, quick with a hard stop (.18 s)'}], attrs={'Kind': 'metal'}, pivot='middle of the box at the wall (+z = room)', note='hang the middle 4.3 high. Lamp: Neon while the power is on, dark glass when off. Pipes go 1.2 up and .8 down from the box')
    L = {}
    for n, x in (('Led', .30), ('LedBad', .52)): q = Shape(); q.lathe((x, -.62, .10), [(.05, 0), (.05, .05), (.03, .08), (0, .09)], 'bulb5', 8, axis='z'); L[n] = q.obj(n, cull=False)
    write('CameraBox', {'Box': (o['CamBody'], S), 'Door': (o['CamDoor'], S), 'Led': (L['Led'], N((90, 230, 120))), 'LedBad': (L['LedBad'], N((235, 60, 46)))}, colliders=[((0, 0, .34), (1.6, 2.2, .68))], hinges=[{'mesh': 'Door', 'at': (-.82, 0, .64), 'axis': [0, 1, 0], 'open': -125, 'note': 'hinge on the left'}], attrs={'Kind': 'metal'}, pivot='middle at the wall (+z = room)', note='hang the middle 4.2 high. LedBad shows only after a mistake')
    write('WallPhone', {'Body': (o['PhoneBody'], S), 'Dial': (o['PhoneDial'], S), 'Handset': (o['PhoneHandset'], S), 'Cord': (o['PhoneCord'], S)}, colliders=[((0, 0, .2), (1.08, 1.72, .4))], hinges=[{'mesh': 'Dial', 'at': (0, -.22, PZ + .06), 'axis': [0, 0, 1], 'open': -300, 'note': 'finger hole to the stop'}, {'mesh': 'Handset', 'with': ['Cord'], 'at': (0, .6, PZ + .2), 'slide': [0, 0, .5], 'note': 'taken off: hide Cord and Handset, he holds it in the hand. Rings: shiver Handset .01'}], attrs={'Kind': 'plastic'}, pivot='middle at the wall (+z = room)', note='hang the middle 4.4 high; cable goes 2.2 down. On the dial somebody wrote: don\'t pick up')
    C = {'attrs': {'Kind': 'metal'}, 'pivot': 'foot, at the wall (+z = away from the wall)'}
    write('DrainPipe', {'Pipe': (o['PipeMid'], S)}, colliders=[((0, 5, .42), (.44, 10, .5))], note='one length = 10, put them on top of each other without a gap. Holds at 1.0 3.2 6.0 8.4: hands and feet of the climber', **C)
    write('DrainFoot', {'Pipe': (o['PipeFoot'], S)}, colliders=[((0, .8, .55), (.5, 1.6, .9))], note='under the first DrainPipe', **C); write('DrainTop', {'Pipe': (o['PipeTop'], S)}, colliders=[((0, 1.2, .5), (1.4, 1.2, 1.0))], note='on the last DrainPipe, under the gutter', **C)
    if os.path.exists(f'{BL}/Paper.blend'):
        with bpy.data.libraries.load(f'{BL}/Paper.blend') as (a, b): b.objects = ['GunCard']
        g = b.objects[0]; bpy.context.scene.collection.objects.link(g); finish(g, 'Paper')
        write('PistolCase', {'Box': (o['CaseBox'], S), 'Lid': (o['CaseLid'], S), 'Card': (g, {'set': 'Paper'})}, colliders=[((0, .26, 0), (2.16, .52, 1.96))], hinges=[{'mesh': 'Lid', 'at': (0, .305, -.98), 'axis': [1, 0, 0], 'open': -104, 'note': 'opens to the back'}], attrs={'Kind': 'wood'}, note=f'two places for pistols lying on their side, muzzle to the left (-x), sights to the back: middle ({GP[0][0]}, .20, {GP[0][1]}) = front, ({GP[1][0]}, .20, {GP[1][1]}) = back. The black one lies in the back one, the front one is empty, the card lies in it')


if __name__ == '__main__': steps('Metal', U, {'LampCord': .5, 'LampShade': .8, 'PipeMid': .6, 'PhoneBody': 1.3, 'PhoneDial': 1.3, 'PhoneHandset': 1.2}, writer, margin=.0035)
