# Set Laundry (1024): the shut laundry in front of the money house. Washer, dryers, press, folding table, counter. python laundry.py uv|C|N|R|write
from surfs import *
surf('mint', col=(138, 154, 143), rough=.30, photo='green_metal_rust', pmix=.22, psat=0, tile=4, hd=.003, big=.08, wear=.45, wearcol=(104, 92, 78), scr=.4, scrcol=(166, 178, 168), rust=.26, drip=.4, grime=.7, grimecol=(46, 38, 28), foot=.9, footcol=(58, 48, 38), dust=.45, round=.03)
surf('cream', 'mint', col=(158, 152, 132), rust=.16, scrcol=(184, 178, 160), foot=0)
surf('inox', col=(134, 137, 136), rough=.30, photo='blue_metal_plate', pmix=.35, psat=0, tile=5, hd=.0025, chrome=.35, scr=.6, scrcol=(172, 174, 172), grime=.7, grimecol=(44, 38, 30), drip=.25, dust=.2, round=.02)
surf('drum', 'inox', col=(96, 98, 98), chrome=.2, grime=.9)
surf('gasket', col=(40, 41, 41), rough=.6, grime=.6, drip=0, round=.02)
surf('hammer', col=(74, 90, 88), rough=.38, photo='green_metal_rust', pmix=.35, psat=0, tile=3, hd=.006, wear=.6, wearcol=(116, 110, 98), scr=.45, scrcol=(120, 130, 124), rust=.2, grime=.8, drip=.3, foot=.6, dust=.5, round=.03)
surf('padcloth', col=(172, 160, 134), rough=.85, photo='rough_linen', pmix=.5, psat=0, tile=.9, hd=.006, big=.22, wrinkle=.012, wrs=3, grime=.6, grimecol=(96, 72, 44), drip=0, round=.05)
surf('hdpe', col=(150, 148, 140), rough=.55, big=.08, speck=.10, scr=.8, scrcol=(110, 106, 98), grime=.7, grimecol=(54, 46, 36), drip=0, dust=.2, round=.03, wear=.2, wearcol=(178, 176, 168))
surf('legs', col=(70, 74, 76), rough=.42, wear=.5, wearcol=(130, 128, 120), scr=.4, rust=.18, grime=.5, foot=.3)
surf('laminate', col=(150, 122, 86), rough=.46, photo='plywood', pmix=.55, psat=.3, tile=3.6, hd=.001, wear=.5, wearcol=(116, 94, 68), scr=.6, scrcol=(178, 154, 118), grime=.7, grimecol=(44, 34, 24), drip=.15, dust=.2, round=.012, tone=.08)
surf('formica', col=(126, 128, 118), rough=.36, speck=.12, big=.08, scr=.9, scrcol=(158, 158, 146), wear=.6, wearcol=(92, 74, 54), grime=.6, grimecol=(50, 42, 32), drip=0, dust=.25, round=.015)
surf('chip', col=(118, 92, 62), rough=.8, speck=.3, grime=.6, drip=0, dust=.4)
U = {}
N = 32


def round_front(s, w, y0, y1, z, cy, r, mat, z0, sides=True):
    """case with a round hole in its front: front plate, soft edge, sides"""
    o = rectn(N, w, y1 - y0, 0, (y0 + y1) / 2); s.loft([(o, z0), (o, z - .05), (inset(o, .045), z)], mat); s.ring(inset(o, .045), circle(r, N, 0, cy), z, mat)


def porthole(s, cy, z, r=1.0, handle=1):
    """door ring (own mesh)"""
    s.lathe((0, cy, z), [(r * .96, 0), (r, .05), (r * .98, .16), (r * .88, .23), (r * .74, .21), (r * .68, .10)], 'inox', 26, axis='z')
    s.box((handle * r * .93, cy, z + .24), (.15, .54, .10), 'gasket', .025); s.box((handle * r * 1.04, cy, z + .10), (.20, .36, .16), 'inox', .02)
    for y in (-.32, .32): s.cyl((-handle * r * 1.02, cy + y, z + .07), .06, .22, 'inox', 'y', 9)
    s.box((-handle * r * .96, cy, z + .06), (.16, .5, .08), 'inox', .015)


def bowl(s, cy, z, r=1.0): s.lathe((0, cy, z), [(0, -.24), (r * .30, -.21), (r * .52, -.10), (r * .69, .10)], 'hole', 18, axis='z', flip=True); s.f = [q for q in s.f]


def tub(s, cy, z, r, deep=1.15):
    s.lathe((0, cy, 0), [(r, z), (r * .97, z - .10), (r * .86, z - .15), (r * .90, z - .24)], 'gasket', N, axis='z'); s.lathe((0, cy, 0), [(r * .90, z - .24), (r * .90, z - deep), (r * .30, z - deep - .08), (0, z - deep)], 'drum', 20, axis='z')
    for i in range(3): a = 90 + i * 120; s.box(RZ(a) @ Vector((r * .80, 0, 0)) + Vector((0, cy, z - deep * .62)), (.24, .10, deep * .62), 'drum', .03, RZ(a))


WZ = 1.42


@unit(U, 'Washer', floor=True, dens=front(1.35, .85, .12, .75))
def _(s):
    round_front(s, 2.9, .28, 4.24, WZ, 1.86, .93, 'mint', -1.42); s.prism(rrect(2.9, 2.84, 0, 1), 4.24 - .002, 4.24, 'mint', plane='xz', caps='top'); tub(s, 1.86, WZ, .93)
    s.box((0, .14, -.04), (2.74, .28, 2.66), 'black', skip='yY'); s.box((0, 2.25, -1.42), (2.86, 3.9, .02), 'mint', skip='ZxXyY')
    s.prism([(1.40, 3.42), (1.60, 3.48), (1.50, 4.14), (1.40, 4.22)], -1.40, 1.40, 'inox', plane='zy', bev=.012); s.decal('washpanel', (0, 3.81, 1.55), (2.62, .60), normal=(0, .15, .99), depth=.05, only=['inox'])
    s.cyl((.024, 3.82, 1.60), .15, .12, 'gasket', 'z', 14, bev=.02, rot=RX(-8.6), caps='top'); s.box((.024, 3.90, 1.665), (.03, .12, .02), 'white'); s.cyl((.99, 3.70, 1.595), .07, .05, 'redbtn', 'z', 12, rot=RX(-8.6), caps='top')
    s.box((-.92, 3.17, WZ + .03), (.84, .30, .08), 'inox', .02, skip='z'); s.box((-.92, 3.10, WZ + .08), (.40, .05, .05), 'gasket', .012, skip='z')
    s.box((0, .62, WZ + .012), (2.4, .50, .03), 'mint', .010, skip='z'); s.decal('vents', (0, .62, WZ + .03), (1.7, .34), '+z', only=['mint'], depth=.03); [s.cyl((x, y, WZ + .03), .03, .02, 'inox', 'z', 6, caps='top') for x in (-1.12, 1.12) for y in (.44, .80)]
    s.touch((1.0, 1.9, WZ), .7, .3, ['mint'])


surf('white', col=(186, 186, 178), rough=.4, grime=.3, drip=0); surf('redbtn', col=(132, 40, 32), rough=.35, grime=.4, drip=0, wear=.3, wearcol=(170, 110, 100), round=.01)
unit(U, 'WashDoor', cull=False)(lambda s: porthole(s, 1.86, WZ)); unit(U, 'WashGlass', cull=False)(lambda s: bowl(s, 1.86, WZ))
DZ = 1.66


@unit(U, 'DryHalf', dens=front(1.35, .8, .12, .6))
def _(s):   # 3.2 x 3.3, two of them stand on each other. Foot at y 0
    round_front(s, 3.2, 0, 3.3, DZ, 1.42, .96, 'cream', -1.66); tub(s, 1.42, DZ, .96, 1.5)
    s.box((0, 2.92, DZ + .02), (3.0, .44, .07), 'black', .012, skip='z'); s.decal('drypanel', (0, 2.92, DZ + .055), (2.94, .41), '+z', only=['black'], depth=.03); s.cyl((.95, 2.92, DZ + .07), .05, .05, 'white', 'z', 10, caps='top')
    s.box((0, 1.65, -1.66), (3.16, 3.3, .02), 'cream', skip='ZxXyY')


unit(U, 'DryDoor', cull=False)(lambda s: porthole(s, 1.42, DZ, 1.03, -1)); unit(U, 'DryGlass', cull=False)(lambda s: bowl(s, 1.42, DZ, 1.03))


@unit(U, 'DryBase', floor=True)
def _(s): s.box((0, .16, -.03), (3.1, .32, 3.2), 'black', skip='yY'); s.box((0, .17, 1.60), (2.7, .24, .05), 'cream', .01, skip='z'); s.decal('vents', (0, .17, 1.625), (2.2, .2), '+z', only=['cream'], depth=.03)


@unit(U, 'DryTop')
def _(s): s.prism(rrect(3.2, 3.32, 0, 1), 0, .06, 'cream', plane='xz', caps='top'); s.cyl((.0, .30, -.9), .42, .6, 'inox', 'y', 16, caps='none'); s.cyl((.0, .1, -.9), .47, .08, 'inox', 'y', 16, bev=.01, caps='top')


# ---------------------------------------------------------------- the press: pad below, iron head above on an arm
PIV = (0, 3.10, -1.20)


def pear(k=1.0, n=26):
    """long pad, wide on the left, narrow on the right"""
    out = []
    for i in range(n): a = tau * i / n; c, q = math.cos(a), math.sin(a); w = .70 - .24 * (c * .5 + .5); out.append((2.05 * k * math.copysign(abs(c) ** .82, c), w * k * math.copysign(abs(q) ** .80, q)))
    return out


@unit(U, 'Press', floor=True)
def _(s):
    for x in (-1.45, 1.45): s.prism([(-1.35, 0), (1.05, 0), (1.05, .22), (.72, .40), (.60, 1.7), (-.70, 2.4), (-.95, 3.25), (-1.38, 3.25)], x - .07, x + .07, 'hammer', plane='zy', bev=.02)
    s.box((0, 1.18, -.12), (2.78, 1.25, 1.35), 'hammer', .02); s.decal('vents', (-.6, 1.05, .56), (.9, .6), '+z', only=['hammer'], depth=.04); s.box((.75, 1.25, .57), (.9, .72, .04), 'hammer', .01, skip='z'); s.cyl((1.10, 1.25, .60), .045, .05, 'inox', 'z', 8, caps='top')
    s.box((0, 2.05, .10), (.95, .75, .62), 'hammer', .05, taper=(.75, .8)); s.prism([(x * .93, z * .9 + .10) for x, z in pear()], 2.40, 2.52, 'iron', plane='xz', bev=.03, caps='foot')
    p = [(x, z + .10) for x, z in pear()]; q = [(x, z + .10) for x, z in pear(.955)]; s.loft([(p, 2.50), (p, 2.66), (q, 2.76)], 'padcloth', plane='xz', caps='top') if False else None
    n = len(p); v = [(x, y, z) for pl, y in ((p, 2.48), (p, 2.68), (q, 2.78)) for x, z in pl]; f = [(k * n + i, (k + 1) * n + i, (k + 1) * n + (i + 1) % n, k * n + (i + 1) % n) for k in range(2) for i in range(n)] + [tuple(range(2 * n, 3 * n))[::-1]]; s.add(v, f, 'padcloth')
    s.cyl((0, PIV[1], PIV[2]), .11, 3.1, 'machined', 'x', 12)
    for x, l in ((-.55, .62), (.35, .62)): s.box((x, .22, 1.12), (.62, .07, .42), 'iron', .02, RX(-12)); s.box((x, .30, .72), (.12, .10, .72), 'hammer', .01, RX(-8))
    # steam: pipe, valve, hoses, gauge
    s.tube([(1.62, .3, -.9), (1.62, 2.2, -.9), (1.62, 2.45, -.75), (1.62, 2.55, -.2)], .07, 'inox', 7); s.lathe((1.76, 1.7, -.9), [(.0, -.02), (.17, -.02), (.19, 0), (.17, .02), (0, .02)], 'redbtn', 12, axis='x'); s.cyl((1.68, 1.7, -.9), .05, .16, 'brass', 'x', 8)
    s.cyl((1.55, 2.70, .35), .16, .09, 'inox', 'z', 14, bev=.015); s.cyl((1.55, 2.70, .40), .13, .02, 'white', 'z', 14, caps='top'); s.box((1.52, 2.73, .415), (.02, .12, .01), 'gasket', rot=RZ(35)); s.tube([(1.55, 2.54, .35), (1.55, 2.2, .3)], .03, 'inox', 5)
    s.tube([(-1.62, .9, -.6), (-1.7, 1.8, -.8), (-1.45, 2.8, -1.15), (-.9, 3.4, -1.25)], .055, 'gasket', 6)
    s.touch((0, 2.7, .75), 1.2, .5, ['padcloth'])


HO = -52


@unit(U, 'PressHead')
def _(s):   # made open: turned up by 52 degrees round PIV
    R = RX(HO); A = Vector(PIV); T = lambda p: tuple(A + R @ (Vector(p) - A)); q = Shape()
    n = 26; r0 = [(x, z + .10) for x, z in pear(1.0)]; r1 = [(x, z + .10) for x, z in pear(.985)]; r2 = [(x * .86, z * .78 + .10) for x, z in pear(1.0)]
    rings = [(r1, 2.80), (r0, 2.84), (r0, 3.02), (r2, 3.16)]; v = [(x, y, z) for pl, y in rings for x, z in pl]; f = [(k * n + i, (k + 1) * n + i, (k + 1) * n + (i + 1) % n, k * n + (i + 1) % n) for k in range(3) for i in range(n)]
    q.add(v, f, 'hammer'); q.add([(x, 2.80, z) for x, z in r1], [tuple(range(n))], 'inox'); q.add([(x, 3.16, z) for x, z in r2], [tuple(range(n))[::-1]], 'hammer')
    q.box((0, 3.24, .08), (2.3, .16, .16), 'hammer', .02, skip='y'); [q.box((x, 3.22, .10), (.14, .12, .80), 'hammer', .02, skip='y') for x in (-.9, -.3, .3, .9)]
    for x in (-.55, .55): q.prism([(-1.42, 2.98), (-1.05, 2.96), (-.4, 3.12), (.15, 3.16), (.15, 3.34), (-.5, 3.40), (-1.20, 3.30), (-1.42, 3.20)], x - .06, x + .06, 'hammer', plane='zy', bev=.015)
    q.tube([(-1.25, 3.10, .55), (-1.25, 3.12, 1.02), (1.05, 3.12, 1.02), (1.05, 3.10, .45)], .05, 'inox', 8); q.cyl((-.1, 3.12, 1.02), .075, 1.3, 'gasket', 'x', 10); q.v = [T(p) for p in q.v]; s.join(q)


# ---------------------------------------------------------------- folding table 6 x 2.45 x 2.5
@unit(U, 'Table', floor=False)
def _(s):
    s.prism(rrect(6.0, 2.5, .16, 3), 2.31, 2.45, 'hdpe', plane='xz', bev=.035); s.box((0, 2.28, 0), (5.3, .08, .10), 'legs', skip='Y'); s.touch((0, 2.45, .8), 1.6, .35, ['hdpe'])
    for x in (-2.35, 2.35): s.box((x, 2.29, 0), (.10, .07, 2.1), 'legs', .01, skip='Y')


@unit(U, 'TableLeg', floor=False)
def _(s):   # one folding leg at x 0, brace runs to +x
    s.tube([(0, 2.26, -.98), (0, .52, -.98), (0, .04, -1.05)], .05, 'legs', 7); s.tube([(0, 2.26, .98), (0, .52, .98), (0, .04, 1.05)], .05, 'legs', 7); s.cyl((0, .60, 0), .04, 1.96, 'legs', 'z', 7, caps='none'); s.cyl((0, 1.85, 0), .035, 1.96, 'legs', 'z', 7, caps='none')
    for z in (-.10, .10): s.tube([(.02, 1.85, z * .6), (1.5, 2.24, z * 3)], .026, 'legs', 5)
    for z in (-1.05, 1.05): s.cyl((0, .05, z), .065, .10, 'rubber', 'y', 8, caps='top')


# ---------------------------------------------------------------- counter 7 x 3.55 x 2.1, front +z, open shelves behind
@unit(U, 'CounterDesk', floor=True, dens=lambda c, n: 1.3 if n[2] > .6 or c[1] > 3.4 else .62)
def _(s):
    s.prism(rrect(7.1, 2.24, .05, 2, 0, .02), 3.40, 3.55, 'formica', plane='xz', bev=.02); s.box((0, 3.36, .0), (6.9, .08, 2.0), 'chip', skip='Y')
    for i in range(7): s.box((-3.0 + i, 1.86, .96), (.988, 2.92, .09), 'laminate@y', .012, skip='z')
    s.box((0, .20, .90), (6.96, .40, .10), 'black', .01, skip='y'); s.box((0, 1.86, .90), (6.96, 2.95, .03), 'chip', skip='Z')
    for x in (-3.44, 3.44): s.box((x, 1.68, -.02), (.10, 3.36, 1.90), 'laminate@y', .01, skip='yY')
    s.box((0, 1.68, -.02), (.08, 3.30, 1.80), 'laminate@y', skip='yY')
    for y in (.32, 1.35, 2.38): s.box((0, y, -.05), (6.80, .07, 1.78), 'laminate@x', skip='xX')
    s.decal('card_nochange', (1.55, 2.62, 1.01), (.98, .68), '+z', rot=-3, only=['laminate'], depth=.03); s.touch((-1.6, 3.55, .9), 1.2, .5, ['formica']); s.touch((-1.6, .7, 1.0), 1.1, .3, ['laminate'])


@unit(U, 'Card', cull=False)
def _(s): s.prism(rrect(.92, .62, 0, 1), 0, .006, 'white', caps='top'); s.decal('card_broken', (0, 0, .006), (.98, .68), '+z', only=['white'], depth=.02)


GLASS = {'color': [150, 170, 172], 'transparency': .55, 'material': 'Glass'}


def writer(o):
    S = {'set': 'Laundry'}; go = sys.argv[2:]; want = lambda n: not go or n in go; cp = lambda items, n: copies([(o[k], M) for k, M in items], n)
    if want('Washer'):
        write('Washer', {'Body': (cp([('Washer', place())], 'w1'), S), 'Door': (cp([('WashDoor', place())], 'w2'), S), 'Glass': (cp([('WashGlass', place())], 'w3'), GLASS)}, colliders=[((0, 2.12, 0), (2.9, 4.24, 2.9))], hinges=[{'mesh': 'Door', 'with': ['Glass'], 'at': (-1.02, 1.86, WZ + .07), 'axis': [0, 1, 0], 'open': -115}], tags=['cover'], attrs={'Kind': 'machine'})
    if want('WasherRow'):
        X = (-2.96, 0, 2.96); write('WasherRow', {'Body': (tidy(cp([('Washer', place(x)) for x in X] + [('WashDoor', place(x)) for x in X] + [('Card', place(2.96 + .1, 2.86, WZ + .02, 0, RZ(-4)))], 'wr'), rays=24), S), 'Glass': (cp([('WashGlass', place(x)) for x in X], 'wg'), GLASS)}, colliders=[((0, 2.12, 0), (8.82, 4.24, 2.9))], tags=['cover'], attrs={'Kind': 'machine'}, note='three washers side by side, doors shut, the right one is OUT OF ORDER')
    if want('DryerStack'):
        write('DryerStack', {'Body': (tidy(cp([('DryBase', place()), ('DryHalf', place(0, .32, 0)), ('DryHalf', place(0, 3.62, 0)), ('DryTop', place(0, 6.92, 0))], 'd1'), rays=24), S), 'DoorLow': (cp([('DryDoor', place(0, .32, 0))], 'd2'), S), 'DoorTop': (cp([('DryDoor', place(0, 3.62, 0))], 'd3'), S), 'GlassLow': (cp([('DryGlass', place(0, .32, 0))], 'd4'), GLASS), 'GlassTop': (cp([('DryGlass', place(0, 3.62, 0))], 'd5'), GLASS)},
              colliders=[((0, 3.5, 0), (3.2, 7.0, 3.4))], hinges=[{'mesh': 'DoorLow', 'with': ['GlassLow'], 'at': (1.05, 1.74, DZ + .07), 'axis': [0, 1, 0], 'open': 115}, {'mesh': 'DoorTop', 'with': ['GlassTop'], 'at': (1.05, 5.04, DZ + .07), 'axis': [0, 1, 0], 'open': 115}], tags=['cover'], attrs={'Kind': 'machine'}, note='pipe on top goes into the ceiling (7.6 high)')
    if want('IroningPress'):
        write('IroningPress', {'Body': (cp([('Press', place())], 'p1'), S), 'Head': (cp([('PressHead', place())], 'p2'), S)}, colliders=[((0, 1.4, -.1), (4.1, 2.8, 2.5))], hinges=[{'mesh': 'Head', 'at': PIV, 'axis': [1, 0, 0], 'shut': -HO, 'note': 'made open; +52 shuts it (steam)'}], tags=['cover'], attrs={'Kind': 'machine'})
    if want('FoldingTable'):
        write('FoldingTable', {'Table': (tidy(cp([('Table', place()), ('TableLeg', place(-2.35, 0, 0)), ('TableLeg', place(2.35, 0, 0, 180))], 'ft'), rays=30), S)}, colliders=[((0, 2.38, 0), (6, .14, 2.5)), ((-2.35, 1.15, 0), (.15, 2.3, 2.1)), ((2.35, 1.15, 0), (.15, 2.3, 2.1))], tags=['Prop'], note='top at y 2.45')
    if want('LaundryCounter'):
        write('LaundryCounter', {'Counter': (cp([('CounterDesk', place())], 'lc'), S)}, colliders=[((0, 1.78, 0), (7.1, 3.55, 2.2))], tags=['cover'], note='shop side = +z with the card NO CHANGE; shelves behind (y 0.35, 1.39, 2.42)')


if __name__ == '__main__':
    WT = {'WashGlass': .05, 'DryGlass': .05, 'DryBase': .6, 'DryTop': .5, 'Table': .85, 'TableLeg': .7, 'CounterDesk': .82, 'Card': 1.9, 'WashDoor': 1.15, 'DryDoor': 1.0, 'Press': .95, 'Washer': 1.05}
    steps('Laundry', U, WT, writer, spp=7, margin=.002)
