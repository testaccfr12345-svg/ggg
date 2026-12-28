# Set Lock (1024): close ups for the lock game. Cut open lock with five pins as own parts, front of a door lock, padlock, pick, tension tool, key.
# Sizes are for the hand in front of the eye, not for the door: the cut lock is 2.9 wide. python locks.py uv|C|N|R|write
from surfs import *
surf('lbrass', col=(166, 130, 68), rough=.30, photo='blue_metal_plate', pmix=.35, psat=0, tile=1.6, hd=.0010, chrome=.30, scr=.9, scrcol=(206, 172, 108), wear=.4, wearcol=(206, 176, 112), grime=.95, grimecol=(40, 28, 14), drip=0, big=.14, round=.012, ao=.62, aod=.35, fine=.0006)
surf('lcut', 'lbrass', col=(186, 150, 84), rough=.34, chrome=.12, scr=1.4, mill=(150, .0010), big=.08)                     # sawn face: fine lines of the cutter
surf('lsteel', col=(138, 139, 136), rough=.27, photo='blue_metal_plate', pmix=.35, psat=0, tile=1.6, hd=.0010, chrome=.36, scr=.8, scrcol=(184, 184, 178), wear=.3, wearcol=(178, 176, 168), grime=.9, grimecol=(38, 32, 24), drip=0, round=.010, ao=.6, aod=.35, fine=.0005)
surf('lspring', 'lsteel', col=(154, 154, 150), chrome=.4)
surf('ldark', col=(20, 18, 16), rough=.7, grime=0, drip=0, ao=.4, round=0, fine=.002)
surf('lsatin', col=(142, 140, 130), rough=.32, photo='blue_metal_plate', pmix=.4, psat=0, tile=2, hd=.0015, chrome=.25, scr=1.1, scrcol=(186, 182, 168), wear=.8, wearcol=(168, 134, 76), grime=.85, grimecol=(36, 30, 22), drip=.1, round=.018, ao=.55, aod=.5)
surf('lplates', 'lsteel', col=(112, 114, 112), rust=.42, wear=.6, chrome=.2, joints=[('y', [round(.105 * i, 3) for i in range(1, 13)], .008)], grime=1.0, drip=.4, aod=.5)
surf('shackle', 'lsteel', col=(150, 151, 148), rust=.16, chrome=.42)
surf('ltape', col=(34, 34, 36), rough=.75, grime=.4, drip=0, round=.004, layer=(9, .25), dust=.2)
U = {}
N = 5; PX = [-.62 + .36 * i for i in range(N)]; SHEAR = .24; TOP = 1.02; PR, HR = .092, .104     # pins: places along x, line where it opens, top of the bores, radius of pin and bore
KEYL = (.34, .44, .26, .40, .30); DRVL = (.40, .34, .46, .36, .42); REST = -.38                    # length of the lower pins and of the upper ones, foot of the lower pins when nothing lifts them


def bore(s, x, y0, y1, mat):
    """half round groove in the sawn face, opens to +z"""
    n = 8; v = [(x + HR * math.cos(math.pi + math.pi * i / n), y, HR * math.sin(math.pi + math.pi * i / n)) for y in (y0, y1) for i in range(n + 1)]; s.add(v, [(i, i + 1, n + 2 + i, n + 1 + i) for i in range(n)], mat)


def strips(s, y0, y1, xs0, xs1, mat, flat=True):
    """sawn face at z 0 between the bores"""
    e = [xs0] + [q for x in PX for q in (x - HR, x + HR)] + [xs1]; [s.add([(e[i], y0, 0), (e[i + 1], y0, 0), (e[i + 1], y1, 0), (e[i], y1, 0)], [(0, 1, 2, 3)], mat, False) for i in range(0, len(e), 2)]


CY, RP, X0, X1 = -.22, SHEAR + .22, -1.02, 1.20   # plug: middle, radius, ends
RB = RP + .19                                     # outside of the round body


@unit(U, 'CutBody', cull=False)
def _(s):   # back half of the housing. Sawn face at z 0
    strips(s, SHEAR, TOP, X0 + .02, X1, 'lcut'); s.add([(X0 + .02, TOP, 0), (X1, TOP, 0), (X1, TOP + .17, 0), (X0 + .02, TOP + .17, 0)], [(0, 1, 2, 3)], 'lcut', False); [bore(s, x, SHEAR, TOP, 'lbrass') for x in PX]; [s.add([(x + HR * math.cos(math.pi + math.pi * i / 8), TOP, HR * math.sin(math.pi + math.pi * i / 8)) for i in range(9)], [tuple(range(9))[::-1]], 'ldark') for x in PX]
    lo = CY - RP; s.add([(X0 + .02, CY - RB, 0), (X1, CY - RB, 0), (X1, lo, 0), (X0 + .02, lo, 0)], [(0, 1, 2, 3)], 'lcut', False)
    # round outside behind and the block over it
    n = 14; o = [(RB * math.sin(q), CY + RB * math.cos(q)) for q in [math.pi + math.pi * i / n for i in range(n + 1)]]; w = .34
    p = [(z, y) for z, y in o if not (y > CY and z > -w)]; p = p + [(-w, TOP + .10), (-w + .07, TOP + .17), (0, TOP + .17)]
    v = [(x, y, z) for x in (X0 + .02, X1) for z, y in p]; m = len(p); s.add(v, [(i, m + i, m + i + 1, i + 1) for i in range(m - 1)], 'lbrass'); q = [(0, SHEAR)] + [(RP * math.sin(t), CY + RP * math.cos(t)) for t in [-math.pi * i / 10 for i in range(1, 10)]] + [(0, lo)]
    v2 = [(x, y, z) for x in (X0 + .02, X1) for z, y in q]; m2 = len(q); s.add(v2, [(i + 1, m2 + i + 1, m2 + i, i) for i in range(m2 - 1)][::1], 'ldark')
    s.add([(X1, y, z) for z, y in p] + [(X1, y, z) for z, y in q], [tuple(range(m)) + tuple(m + i for i in range(m2))], 'lbrass')
    # front ring at the left, also sawn
    r1, r0 = RB + .16, RP; t = [math.pi + math.pi * i / n for i in range(n + 1)]; prof = [(r0, X0 + .02), (r1 - .03, X0 + .02), (r1, X0 - .01), (r1, X0 - .13), (r1 - .05, X0 - .18), (r0 + .03, X0 - .18), (r0, X0 - .15), (r0, X0 + .02)]
    v = [(x, CY + r * math.cos(q), r * math.sin(q)) for r, x in prof for q in t]; m = n + 1; s.add(v, [(k * m + i, (k + 1) * m + i, (k + 1) * m + i + 1, k * m + i + 1) for k in range(len(prof) - 1) for i in range(n)], 'lsatin')
    for sg in (-1, 1): s.add([(x, CY + sg * r, 0) for r, x in prof[:-1]], [tuple(range(len(prof) - 1))[:: (1 if sg > 0 else -1)]], 'lcut', False)
    s.cyl((X1 + .05, CY, -.22), .10, .10, 'lsteel', 'x', 10)


@unit(U, 'CutPlug', cull=False)
def _(s):   # back half of the round part the key turns, with the key way (a groove) in it
    k0, k1, d = -.66 + .06, -.16, -.10; x0, x1 = X0 - .10, X1 - .04; strips(s, k1, SHEAR - .006, x0, x1, 'lcut'); s.add([(x0, CY - RP + .006, 0), (x1, CY - RP + .006, 0), (x1, k0, 0), (x0, k0, 0)], [(0, 1, 2, 3)], 'lcut', False); [bore(s, x, k1, SHEAR - .006, 'lbrass') for x in PX]
    s.add([(x, y, z) for x in (x0, x1) for y, z in ((k1, 0), (k1, d), (k0 + .07, d), (k0 + .03, d * .55), (k0, d * .55), (k0, 0))], [(i, i + 1, 7 + i, 6 + i) for i in range(5)], 'ldark')
    n = 12; r = RP - .006; t = [math.pi + math.pi * i / n for i in range(n + 1)]; v = [(x, CY + r * math.cos(q), r * math.sin(q)) for x in (x0, x1) for q in t]; m = n + 1; s.add(v, [(i, m + i, m + i + 1, i + 1) for i in range(n)][::1], 'lbrass')
    s.add([(x0, CY + r * math.cos(q), r * math.sin(q)) for q in t] + [(x0, y, z) for y, z in ((k1, 0), (k1, d), (k0 + .07, d), (k0 + .03, d * .55), (k0, d * .55), (k0, 0))], [tuple(range(m)) + tuple(range(m, m + 6))], 'lsatin'); s.add([(x1, CY + r * math.cos(q), r * math.sin(q)) for q in t], [tuple(range(m))[::-1]], 'lbrass')


def pinshape(s, l, mat, foot, head):
    """round pin with its foot at y 0. foot: pointed, head: slightly round"""
    pr = ([(0, 0), (PR * .30, .012), (PR * .94, .085), (PR, .11)] if foot else [(0, 0), (PR * .8, .0), (PR, .018)]) + ([(PR, l * .42), (PR * .80, l * .46), (PR * .80, l * .60), (PR, l * .64)] if head else []) + [(PR, l - .018), (PR * .8, l), (0, l)]; s.lathe((0, 0, 0), pr, mat, 14)


for i in range(N): unit(U, f'KeyPin{i + 1}', cull=False)(lambda s, i=i: pinshape(s, KEYL[i], 'lbrass', True, False)); unit(U, f'DriverPin{i + 1}', cull=False)(lambda s, i=i: pinshape(s, DRVL[i], 'lsteel', False, i in (1, 3)))
SPL = .66


@unit(U, 'Spring', cull=False)
def _(s): t = 7; k = 56; s.tube([(PR * .82 * math.cos(tau * t * i / k), .012 + (SPL - .024) * i / k, PR * .82 * math.sin(tau * t * i / k)) for i in range(k + 1)], .013, 'lspring', 4)


def raypoly(p, a):
    """point where a ray from 0 meets the outline"""
    d = (math.cos(a), math.sin(a)); best = None
    for i in range(len(p)):
        (x1, y1), (x2, y2) = p[i], p[(i + 1) % len(p)]; ex, ey = x2 - x1, y2 - y1; q = d[0] * ey - d[1] * ex
        if abs(q) < 1e-9: continue
        t = (x1 * ey - y1 * ex) / q; u = (x1 * d[1] - y1 * d[0]) / q
        if t > 1e-6 and -1e-6 <= u <= 1 + 1e-6 and (best is None or t > best): best = t
    return (d[0] * best, d[1] * best)


@unit(U, 'Face', cull=False)
def _(s):   # front of a door lock: long plate, ring; the plug is an own part. Back at z 0
    s.prism(rrect(1.35, 3.3, .14, 3), 0, .10, 'lsatin', caps='top', bev=.03); s.lathe((0, .55, .10), [(.60, 0), (.60, .05), (.55, .12), (.42, .14), (.385, .12), (.385, .06)], 'lsatin', 30, axis='z')
    for y in (-1.4, 1.42): s.lathe((0, y, .10), [(.11, 0), (.10, .03), (0, .045)], 'lsteel', 14, axis='z'); s.box((0, y, .143), (.17, .026, .012), 'ldark', rot=RZ(34 if y > 0 else -12), skip='z')
    s.lathe((0, -.72, .10), [(.30, 0), (.30, .04), (.24, .07), (.16, .07)], 'lsatin', 22, axis='z'); s.lathe((0, -.72, .10), [(.13, .07), (.13, .42), (.16, .46)], 'lsatin', 16, axis='z'); s.lathe((0, -.72, .10), [(.38, .46), (.43, .52), (.43, .66), (.36, .74), (.20, .78), (0, .785)], 'lsatin', 24, axis='z'); s.lathe((0, -.72, .10), [(0, .46), (.38, .46)], 'lsatin', 24, axis='z')
    s.touch((0, -.72, .85), .5, .5); s.decal('pickmarks', (0, .55, .23), (1.3, 1.3), '+z', depth=.08, k=.8)


@unit(U, 'FacePlug', cull=False)
def _(s):   # the part that turns, axis z through (0, .55)
    c = (0, .55, 0); w = [(-.030, -.20), (.030, -.20), (.030, -.05), (.062, -.02), (.062, .06), (.030, .08), (.030, .20), (-.030, .20), (-.030, .10), (-.058, .08), (-.058, -.09), (-.030, -.11)]; n = 24
    out = circle(.38, n, 0, .55); s.loft([(out, .15), (out, .215), (circle(.36, n, 0, .55), .235)], 'lbrass'); hole = []
    for i in range(n):   # nearest way: the key way seen from the middle
        a = tau * i / n; hole.append(raypoly([(x, y) for x, y in w], a))
    hole = [(x, y + .55) for x, y in hole]; s.ring(circle(.36, n, 0, .55), hole, .235, 'lbrass'); s.loft([(hole, .235), (hole, .12)], 'ldark'); s.add([(x, y, .12) for x, y in hole], [tuple(range(n))], 'ldark')


@unit(U, 'PadBody', cull=False)
def _(s):   # heavy padlock of steel plates, 1.75 x 1.38 x 0.8, foot at y 0, key hole at the foot (looks down)
    o = rrect(1.75, .80, .16, 3)
    n = len(o); R = [(inset(o, .05), 0), (o, .05), (o, 1.33), (inset(o, .05), 1.38)]; v = [(x, y, z) for pl, y in R for x, z in pl]; f = [(k * n + i, (k + 1) * n + i, (k + 1) * n + (i + 1) % n, k * n + (i + 1) % n) for k in range(3) for i in range(n)]; s.add(v, f + [tuple(range(n)), tuple(range(3 * n, 4 * n))[::-1]], 'lplates')
    for x in (-.70, .70):
        for z in (-.24, .24): s.cyl((x, -.004, z), .055, .03, 'lsteel', 'y', 9, bev=.008, caps='foot'); s.cyl((x, 1.385, z), .055, .03, 'lsteel', 'y', 9, bev=.008, caps='top')
    for x in (-.48, .48): s.lathe((x, 1.38, 0), [(.21, .0), (.20, .03), (.155, .03), (.155, -.05)], 'lsteel', 16)
    s.lathe((0, 0, 0), [(.255, -.035), (.33, -.03), (.34, .0)], 'lbrass', 22); s.lathe((0, 0, 0), [(0, .02), (.255, .02), (.255, -.035)][::-1], 'ldark', 22, flip=True)


@unit(U, 'PadPlug', cull=False)
def _(s):   # turning part of the padlock, axis y, looks down
    n = 20; w = [(-.028, -.17), (.028, -.17), (.028, -.04), (.055, -.02), (.055, .05), (.028, .07), (.028, .17), (-.028, .17), (-.028, .08), (-.05, .06), (-.05, -.08), (-.028, -.10)]; hole = [raypoly(w, tau * i / n) for i in range(n)]; out = circle(.248, n)
    s.add([(x, -.022, z) for x, z in out] + [(x, -.022, z) for x, z in hole], [(i, (i + 1) % n, n + (i + 1) % n, n + i) for i in range(n)], 'lbrass'); s.add([(x, y, z) for y in (-.022, .09) for x, z in hole], [(i, (i + 1) % n, n + (i + 1) % n, n + i) for i in range(n)], 'ldark'); s.add([(x, .09, z) for x, z in hole], [tuple(range(n))], 'ldark')


@unit(U, 'Shackle', cull=False)
def _(s):   # bow of the padlock, legs at x +-.48; opens: up by .34, then round the leg at x .48
    a = [(.48 * math.cos(math.pi - math.pi * i / 10), 2.02 + .48 * math.sin(math.pi - math.pi * i / 10), 0) for i in range(11)]; s.tube([(-.48, 1.18, 0), (-.48, 1.6, 0), *a, (.48, 1.6, 0), (.48, .92, 0)], .138, 'shackle', 12); s.box((-.36, 1.46, 0), (.06, .10, .2), 'ldark', skip='x')


@unit(U, 'Pick', cull=False)
def _(s):   # tip at 0, looks up; the steel runs to -x, handle with tape
    s.prism([(.02, .10), (-.06, .115), (-.14, .045), (-.32, .035), (-1.75, .040), (-1.75, -.045), (-.30, -.040), (-.08, -.03), (.0, .02)], -.014, .014, 'lsteel', bev=.003)
    s.prism(rrect(1.35, .17, .05, 2, -2.35, 0), -.045, .045, 'ltape', bev=.015); s.box((-3.04, 0, 0), (.10, .10, .022), 'lsteel', .004)


@unit(U, 'Wrench', cull=False)
def _(s):   # tension tool: short end goes into the key way (at 0, along +x), long end hangs down
    s.tube([(.34, 0, 0), (0, 0, 0), (-.10, -.03, 0), (-.14, -.14, 0), (-.14, -1.9, .0)], .032, 'lsteel', 4); s.box((-.14, -1.62, 0), (.10, .62, .07), 'ltape', .015)


@unit(U, 'Key', cull=False)
def _(s):   # key for this lock: cuts fit the five pins, tip at the right
    cut = [SHEAR - KEYL[i] for i in range(N)]; K = []
    for x, c in zip(PX, cut): K += [(x - .09, c + .06), (x - .04, c), (x + .04, c), (x + .09, c + .06)]
    y0 = -.60; p = [(-1.12, y0), (.98, y0), (1.08, y0 + .10), (1.06, -.30), (.96, -.20)] + [(x, y) for x, y in K[::-1]] + [(-.80, -.05), (-1.12, -.05)]; s.prism(p, -.030, .030, 'lbrass', bev=.006)
    n = 22; h = [(-1.95 + .78 * math.cos(tau * i / n), -.32 + .62 * math.sin(tau * i / n)) for i in range(n)]; q = [(-2.32 + .17 * math.cos(tau * i / n), -.32 + .17 * math.sin(tau * i / n)) for i in range(n)]; s.ring(h, q, .055, 'lbrass'); s.ring(h, q, -.055, 'lbrass', back=True); s.loft([(h, -.055), (h, .055)], 'lbrass'); s.loft([(q, .055), (q, -.055)], 'lbrass')
    s.box((-.6, -.46, .031), (1.2, .05, .006), 'ldark', skip='z'); s.box((-.6, -.46, -.031), (1.2, .05, .006), 'ldark', skip='Z')


def writer(o):
    S = {'set': 'Lock'}; go = sys.argv[2:]; want = lambda n: not go or n in go; cp = lambda k, *a, **q: copies([(o[k], place(*a, **q))], k + '_c')
    if want('LockCut'):
        ms = {'Body': (cp('CutBody'), S), 'Plug': (cp('CutPlug'), S)}; pins = []
        for i, x in enumerate(PX):
            y = REST; ms[f'KeyPin{i + 1}'] = (cp(f'KeyPin{i + 1}', x, y, 0), S); ms[f'DriverPin{i + 1}'] = (cp(f'DriverPin{i + 1}', x, y + KEYL[i] + .004, 0), S); b = y + KEYL[i] + DRVL[i] + .01; l = TOP - b; ms[f'Spring{i + 1}'] = (cp('Spring', x, b, 0, scale=(1, l / SPL, 1)), S)
            pins.append({'pin': i + 1, 'x': round(x, 3), 'lift': round(SHEAR - (y + KEYL[i]), 3), 'most': round(TOP - .12 - (y + KEYL[i] + DRVL[i]), 3), 'spring': round(l, 3)})
        write('LockCut', ms, pivot='middle of the lock, sawn face at z 0, looks to +z', shadow=False, attrs={'Kind': 'lockgame', 'Shear': SHEAR}, hinges=[{'mesh': 'Plug', 'at': (0, CY, 0), 'axis': [1, 0, 0], 'open': 12, 'note': 'a small turn when all pins stand right; then show LockFace turning'}],
              note='lock cut in half for the lock game. Key comes from the left. Lift KeyPin n and DriverPin n together by "lift": then the gap between them stands on the line where the lock opens (y 0.24). "most" = as far as it goes. The spring over it gets shorter: size y = spring - lifted, its top stays at y 1.02. All feet rest at y -0.38, each upper pin crosses the line then: that is what blocks the lock')
        with locked(): d = manifest(); e = [m for m in d['models'] if m['name'] == 'LockCut'][0]; e['pins'] = pins; save_manifest(d)
    if want('LockFace'): write('LockFace', {'Plate': (cp('Face'), S), 'Plug': (cp('FacePlug'), S)}, pivot='middle, back on the door (z 0)', shadow=False, hinges=[{'mesh': 'Plug', 'at': (0, .55, .235), 'axis': [0, 0, 1], 'open': -90, 'note': 'turns with the clock'}], attrs={'Kind': 'lock'}, note='front of a door lock, 1.35 x 3.3 (scale 0.3 for a real door)')
    if want('PadlockBig'): write('PadlockBig', {'Body': (cp('PadBody'), S), 'Shackle': (cp('Shackle'), S), 'Plug': (cp('PadPlug'), S)}, shadow=False, hinges=[{'mesh': 'Shackle', 'at': (.48, 0, 0), 'slide': [0, .34, 0], 'note': 'first up by 0.34'}, {'mesh': 'Shackle', 'at': (.48, 0, 0), 'axis': [0, 1, 0], 'turn': 160, 'note': 'then round this leg'}, {'mesh': 'Plug', 'at': (0, 0, 0), 'axis': [0, 1, 0], 'open': 90}], attrs={'Kind': 'padlock'}, note='1.75 x 2.6 x 0.8 for the close up; on a gate scale 0.28. The key hole looks down')
    if want('LockPick'): write('LockPick', {'Pick': (cp('Pick'), S)}, pivot='tip of the pick (it lifts at y 0.10)', shadow=False, note='comes from the left: steel and handle along -x, 3.1 long')
    if want('TensionTool'): write('TensionTool', {'Tool': (cp('Wrench'), S)}, pivot='bend, short end along +x', shadow=False, note='in the lock: at (-1.12, -0.52, 0.04)')
    if want('DoorKey'): write('DoorKey', {'Key': (cp('Key'), S)}, pivot='same as LockCut: put it at the same place and it sits under the pins', shadow=False, note='brass key with the right cuts')


if __name__ == '__main__':
    W = {'CutBody': 1.0, 'CutPlug': 1.0, 'Face': .62, 'FacePlug': 1.1, 'PadBody': .75, 'PadPlug': 1.2, 'Shackle': .7, 'Pick': .9, 'Wrench': .8, 'Key': .8, 'Spring': .8}; W.update({f'{k}{i + 1}': 1.25 for i in range(N) for k in ('KeyPin', 'DriverPin')})
    steps('Lock', U, W, writer, margin=.0025)
