# The church: a small parish of a poor quarter, round arches, no figures. Sets ChurchStone, ChurchWood, ChurchDoor, ChurchSmall, ChurchGlass.
# python church.py Stone|Wood|Door|Small uv|C|N|R|write      python church.py Glass write
from surfs import *
OX = (98, 50, 40)          # the painted lower part of the church, 3.4 high: walls go on with it
surf('lime', col=(170, 160, 140), rough=.86, photo='sandstone_cracks', pmix=.55, psat=.15, tile=6.67, hd=.06, big=.14, grime=.8, grimecol=(58, 48, 36), drip=.30, foot=0, wear=.5, wearcol=(196, 188, 168), dust=.4, round=.05, ao=.55, aod=1.6)
surf('limecol', 'lime', two=[(OX, 1.05, 3.4, .30), ((176, 148, 86), 3.4, 3.5, .45)], joints=[('y', [5.3, 7.6], .035)])
surf('limebase', 'lime', two=[(OX, 0, 1.06, .42)], foot=.5, footcol=(64, 52, 42))
surf('limearch', 'lime', drip=.45)
ST = {}
NC = 10


@unit(ST, 'ColHalf', cull=False, dens=lambda c, n: 1.0)
def _(s):   # x >= 0 half of a column 11.45 high, turned by 180 degrees it is the other half
    H = dict(n=NC, a0=-math.pi / 2, a1=math.pi / 2)
    s.box((.675, .25, 0), (1.35, .5, 2.7), 'limebase', skip='xy'); s.lathe((0, 0, 0), [(1.35, .5), (1.28, .5)], 'limebase', NC, a0=-math.pi / 2, a1=math.pi / 2)
    s.lathe((0, 0, 0), [(1.24, .50), (1.32, .62), (1.25, .76), (1.13, .80), (1.17, .91), (1.05, 1.03)], 'limebase', NC, a0=-math.pi / 2, a1=math.pi / 2)
    s.lathe((0, 0, 0), [(1.03, 1.03), (1.03, 3.45), (1.01, 5.3), (.97, 7.6), (.90, 10.05)], 'limecol', NC, a0=-math.pi / 2, a1=math.pi / 2)
    s.lathe((0, 0, 0), [(.90, 10.05), (1.0, 10.10), (1.0, 10.2), (.92, 10.26), (.97, 10.40), (1.14, 10.68), (1.28, 10.88), (1.30, 11.0)], 'lime', NC, a0=-math.pi / 2, a1=math.pi / 2)
    s.box((.70, 11.08, 0), (1.40, .16, 2.8), 'lime', skip='x'); s.box((.74, 11.305, 0), (1.48, .29, 2.96), 'lime', skip='x')


R0, HA, WA, DA = 4.05, 5.6, 5.5, .95


@unit(ST, 'ArchQuarter', cull=False)
def _(s):   # x >= 0, z >= 0. Four of them (two mirrored) = arch over 11 studs, 5.6 high, 1.9 thick; stands on the columns at y 0
    n = 12; k = 6; R1, R2 = R0 + .62, R0 + .72; an = [math.pi / 2 * i / n for i in range(n + 1)]; ar = lambda r: [(r * math.cos(a), r * math.sin(a)) for a in an]; out = [(WA, HA * i / k) if i <= k else (WA * (1 - (i - k) / (n - k)), HA) for i in range(n + 1)]
    def strip(p, z0, q, z1, mat='limearch'): m = len(p); s.add([(x, y, z0) for x, y in p] + [(x, y, z1) for x, y in q], [(i, m + i, m + i + 1, i + 1) for i in range(m - 1)], mat)
    strip(ar(R0), 0, ar(R0), DA + .02); strip(ar(R0), DA + .02, ar(R0 + .06), DA + .08); strip(ar(R0 + .06), DA + .08, ar(R1), DA + .08); strip(ar(R1), DA + .08, ar(R2), DA); strip(ar(R2), DA, out, DA)
    s.add([(WA, 0, 0), (WA, 0, DA), (R2, 0, DA), (R1, 0, DA + .08), (R0, 0, DA + .02), (R0, 0, 0)], [(0, 1, 2, 3, 4, 5)], 'limearch', closed=False); s.decal('voussoir', (2.75, 2.8, DA), (5.5, 5.6), '+z', depth=.2, k=.55, cut=.05)


PATH = [(1.72, 0), (1.72, 3.1), (1.72, 6.2), (1.72, 9.28)] + [(1.72 * math.cos(math.pi / 2 * i / 8), 9.28 + 1.72 * math.sin(math.pi / 2 * i / 8)) for i in range(1, 9)]


def sweep(s, path, prof, mat, nrm):
    """profile (offset to the outside, z) along a path in the x-y plane"""
    v = [(x + nx * o, y + ny * o, z) for (x, y), (nx, ny) in zip(path, nrm) for o, z in prof]; m = len(prof); s.add(v, [(i * m + j, i * m + j + 1, (i + 1) * m + j + 1, (i + 1) * m + j) for i in range(len(path) - 1) for j in range(m - 1)], mat)


@unit(ST, 'WindowQuarter', cull=False)
def _(s):   # x >= 0, z >= 0. Glass 3.44 x 11 in the middle of a wall 1.3 thick
    nr = [(1, 0)] * 4 + [(math.cos(math.pi / 2 * i / 8), math.sin(math.pi / 2 * i / 8)) for i in range(1, 9)]
    sweep(s, PATH, [(0, .02), (.02, .10), (.26, .66), (.30, .78), (.62, .78), (.70, .66), (.70, .60)], 'lime', nr); s.box((1.35, -.22, .47), (2.7, .44, .94), 'lime', .03, skip='xz'); s.box((1.25, -.56, .36), (2.5, .26, .72), 'lime', .02, skip='xz'); s.decal('stonejoint', (2.0, 5.5, .78), (1.0, 11), '+z', depth=.3, k=.6, cut=.04)


@unit(ST, 'GableQuarter', cull=False)
def _(s):   # bell gable of the roof: 7.6 wide, 9.6 high, 1.7 thick, round hole for the bell. x >= 0, z >= 0
    o = [(3.8, 0), (3.8, 5.5), (3.95, 5.55), (3.95, 5.95), (3.55, 6.0), (3.5, 6.7), (3.2, 7.35), (2.65, 7.7), (2.6, 8.05), (1.9, 8.15), (1.15, 8.55), (.55, 9.1), (0, 9.3)]; i = [(0, 6.05)] + [(1.85 * math.sin(math.pi / 2 * k / 6), 4.2 + 1.85 * math.cos(math.pi / 2 * k / 6)) for k in range(1, 7)] + [(1.85, 1.5), (0, 1.5)]
    p = [(0, 0)] + o + i; s.add([(x, y, .85) for x, y in p], [tuple(range(len(p)))], 'limearch'); m = len(o); s.add([(x, y, z) for z in (.85, 0) for x, y in o], [(k, m + k, m + k + 1, k + 1) for k in range(m - 1)], 'limearch', False); q = i[::1]; m = len(q); s.add([(x, y, z) for z in (.85, 0) for x, y in q], [(k, m + k, m + k + 1, k + 1) for k in range(m - 1)], 'limearch', False)
    s.box((1.0, 1.44, .55), (2.0, .20, 1.10), 'lime', .02, skip='xz'); s.box((1.98, .30, .50), (3.96, .60, 1.0), 'lime', .03, skip='xzy')


# ------------------------------------------------------------------------------------------------ wood
surf('oak', col=(92, 62, 40), rough=.42, photo='wood_table_worn', pmix=.95, psat=.5, tile=1.83, hd=.004, gdir='u', tone=.13, wear=.75, wearcol=(150, 112, 74), scr=.45, scrcol=(150, 114, 78), grime=.8, grimecol=(22, 15, 10), drip=.05, dust=.18, round=.025, foot=.25, footcol=(40, 30, 22))
surf('oakdoor', 'oak', col=(86, 60, 42), photo='wood_cabinet_worn_long', tile=3.0, pmix=.9, rough=.55, drip=.3, foot=1.0, footcol=(66, 56, 46), wear=.6, dust=.25, hd=.012, gdir='v')
surf('oakin', 'oak', col=(74, 50, 33), wear=.3)
surf('kneel', col=(92, 34, 30), rough=.5, photo='brown_leather', pmix=.7, psat=0, tile=1.6, hd=.008, wear=.7, wearcol=(140, 96, 74), scr=.3, grime=.7, drip=0, wrinkle=.006, wrs=3, round=.05, dust=.2)
surf('irond', col=(40, 40, 41), rough=.52, photo='rusty_metal_04', pmix=.3, psat=0, tile=3, hd=.008, wear=.5, wearcol=(86, 82, 76), rust=.30, grime=.6, drip=.2, round=.02)
WO, WD = {}, {}


@unit(WO, 'PewEnd', cull=False)
def _(s):   # one side piece, the person looks to +z
    p = [(-1.02, 0), (.98, 0), (.98, .28), (.90, .42), (.90, 1.52), (.97, 1.72), (.90, 1.92), (.70, 2.02), (.30, 2.12), (.0, 2.36), (-.26, 2.80), (-.46, 3.26), (-.62, 3.46), (-.84, 3.52), (-1.04, 3.42), (-1.10, 3.22), (-1.03, 3.0), (-1.0, 1.6)]
    s.prism(p, -.11, .11, 'oak@y', plane='zy', bev=.03); q = [(-.72, .55), (.60, .55), (.60, 1.40), (.10, 1.60), (-.50, 2.45), (-.74, 2.75)]
    for sg in (-1, 1): s.prism(inset(q, 0), sg * .095, sg * .125, 'oak@y', plane='zy', bev=0, caps='both'); s.prism(inset(q, .10), sg * .12, sg * .15, 'oak@y', plane='zy', caps='both')


@unit(WO, 'PewHalf', cull=False)
def _(s):   # x 0 to 4.8: seat, back, rail, book shelf; the other half is this one mirrored
    L, C = 4.8, 2.4; t = lambda y: -.58 - (y - 1.45) * .17
    s.box((C, 1.44, .12), (L, .10, 1.42), 'oak@x', .02, RX(2.5), skip='xX'); s.box((C, 1.20, .62), (L, .36, .07), 'oak@x', .01, skip='xX'); a = math.degrees(math.atan(.17))
    for y0, y1 in ((1.50, 2.32), (2.335, 3.20)): s.box((C, (y0 + y1) / 2, t((y0 + y1) / 2)), (L, y1 - y0, .075), 'oak@x', .010, RX(a), skip='xX')
    s.box((C, 3.28, t(3.28) - .02), (L, .15, .26), 'oak@x', .035, skip='xX'); s.box((C, .42, -.70), (L, .30, .08), 'oakin@x', .01, skip='xX')
    s.box((C, 2.30, t(2.3) - .21), (L, .05, .32), 'oakin@x', skip='xXZ'); s.box((C, 2.42, t(2.3) - .36), (L, .30, .045), 'oakin@x', .008, skip='xX'); s.touch((1.6, 3.35, -.88), 1.3, .55, ['oak']); s.touch((3.9, 3.35, -.88), .7, .4, ['oak']); s.touch((2.6, 1.5, .3), 1.8, .3, ['oak'])


@unit(WO, 'KneelHalf', cull=False)
def _(s): s.box((2.3, 0, -.34), (4.6, .13, .56), 'oakin@x', .015, skip='xY'); s.box((2.3, .10, -.34), (4.6, .13, .52), 'kneel', .045, skip='x', seg=2); s.box((3.9, -.10, -.10), (.14, .22, .50), 'oakin@z', .012)


@unit(WD, 'Leaf', cull=False, dens=lambda c, n: 1.1 if n[2] > .3 else .72)
def _(s):   # left leaf of the church door: x 0 (hinge) to 3.72, 10.2 high, looks to +z. Raised panels with nails, planks behind
    W, H = 3.72, 10.2; s.box((W / 2, H / 2 + .02, 0), (W, H - .04, .20), 'oakdoor@y', .015)
    X = (.24, 1.86, 3.48); Y = [.42, 2.38, 4.32, 6.26, 8.12, 9.92]
    for x in X: s.box((x, H / 2 + .02, .135), (.36, H - .06, .09), 'oakdoor@y', .015, skip='z')
    for y in (.30, *Y[1:5], 9.99): s.box((W / 2, y, .13), (W - .04, .34 if .4 < y < 9.9 else .50 if y < 1 else .36, .085), 'oakdoor@x', .015, skip='z')
    for i in range(2):
        for j in range(5):
            y0 = .55 if j == 0 else Y[j] + .17; y1 = Y[j + 1] - .17 if j < 4 else 9.81; cx, cy = (X[i] + X[i + 1]) / 2, (y0 + y1) / 2; w, h = 1.62 - .36, y1 - y0
            s.loft([(rrect(w - .08, h - .08, 0, 1, cx, cy), .10), (rrect(w - .36, h - .36, 0, 1, cx, cy), .19)], 'oakdoor@y', caps='top')
    for x in X:
        for y in (.30, *Y[1:5], 9.99): s.lathe((x, y, .175), [(.085, 0), (.055, .055), (0, .08)], 'irond', 6, axis='z')
    s.prism(rrect(.30, .82, .05, 1, 3.48, 5.05), .17, .20, 'irond', caps='top', bev=.01); s.box((3.48, 4.80, .203), (.05, .13, .01), 'hole', skip='z'); s.lathe((3.48, 5.26, .19), [(.09, 0), (.08, .05), (0, .07)], 'irond', 8, axis='z'); s.tube([(3.48 + .23 * math.sin(tau * i / 12), 5.04 + .23 * math.cos(tau * i / 12), .245) for i in range(12)], .033, 'irond', 4, closed=True)
    # behind: three ledges, two iron bands
    for y in (1.2, 5.1, 9.0): s.box((W / 2, y, -.15), (W - .3, .62, .12), 'oakdoor@x', .02, skip='Z')
    for y in (1.2, 9.0): s.prism([(-.02, y - .10), (2.7, y - .06), (2.95, y), (2.7, y + .06), (-.02, y + .10)], -.235, -.205, 'irond', caps='foot'); s.cyl((0, y, -.20), .08, .5, 'irond', 'y', 8); [s.cyl((x, y, -.24), .035, .02, 'irond', 'z', 6, caps='foot') for x in (.4, 1.3, 2.2)]
    s.touch((3.4, 5.0, .12), 1.0, .45, ['oakdoor'])


@unit(WD, 'FrameHalf', cull=False)
def _(s):   # x >= 0 half of the frame: opening 7.5 x 10.25
    s.box((4.0, 5.15, 0), (.5, 10.3, .92), 'oakdoor@y', .03, skip='y'); s.box((2.12, 10.56, 0), (4.25, .56, .92), 'oakdoor@x', .03, skip='x'); s.box((2.12, 10.28, -.28), (4.25, .06, .1), 'oakdoor@x', skip='xY') ; s.box((4.10, 5.4, .50), (.62, 10.8, .10), 'oakdoor@y', .025, skip='yz'); s.box((2.2, 10.72, .50), (4.42, .66, .10), 'oakdoor@x', .025, skip='xz')


CX, CD, CH = 5.4, 1.75, 8.5     # confession box: half width, half depth, height


@unit(WD, 'BoxHalf', cull=False, dens=lambda c, n: 1.0 if n[2] > .5 or c[2] > 1.4 else .62)
def _(s):   # x >= 0 half. Sides open for the one who kneels, the middle has the door. Back at z -1.75
    s.box((CX - .09, CH / 2, -.05), (.18, CH, 3.3), 'oak@y', .015, skip='y'); s.box((1.75, CH / 2, -.05), (.14, CH, 3.2), 'oakin@y', .01, skip='yY'); s.box((CX / 2, CH / 2, -1.70), (CX, CH, .08), 'oakin@y', skip='xXzyY'); s.box((CX / 2, .12, 0), (CX, .24, 3.4), 'oakin@x', skip='xyzX')
    for x in (1.75, CX - .16): s.box((x, 4.0, 1.60), (.36, 7.6, .30), 'oak@y', .025, skip='y'); s.box((x, .34, 1.62), (.48, .68, .40), 'oak@y', .03, skip='y'); s.box((x, 7.42, 1.62), (.48, .22, .38), 'oak@x', .03)
    s.box((CX / 2, 8.0, 1.60), (CX, 1.0, .26), 'oak@x', .02, skip='x'); s.box((CX / 2 + .05, 8.60, .06), (CX + .10, .22, 3.62), 'oak@x', .03, skip='xz'); s.box((CX / 2 + .13, 8.80, .10), (CX + .26, .20, 3.86), 'oak@x', .04, skip='xz'); s.box((CX / 2 - .3, 8.98, .0), (CX - .6, .18, 3.0), 'oakin@x', .03, skip='xzy')
    n = 7; a = [(3.50 + 1.52 * math.cos(math.pi * i / n), 6.72 + .78 * math.sin(math.pi * i / n)) for i in range(n + 1)]; p = [(5.02, 7.52), (1.98, 7.52)] + a[::-1]; s.prism(p, 1.52, 1.66, 'oak@x', caps='both')     # arc over the side
    s.box((3.55, .62, -.35), (3.2, .12, .70), 'oakin@x', .02); s.box((3.55, .74, -.35), (3.1, .14, .62), 'kneel', .05, seg=2, skip='y'); s.box((2.0, 3.35, -.4), (.42, .09, 1.7), 'oakin@z', .02); s.decal('lattice', (1.82, 4.45, -.4), (1.25, 1.0), '+x', depth=.06); s.decal('lattice', (1.68, 4.45, -.4), (1.25, 1.0), '-x', depth=.06)
    s.box((.85, 1.62, -1.0), (1.7, .12, 1.3), 'oakin@x', .02, skip='xz'); s.box((.85, .9, -.42), (1.7, 1.4, .08), 'oakin@y', skip='xzy')
    s.box((3.4, 6.62, 1.42), (3.1, .07, .07), 'irond')


@unit(WD, 'BoxDoor', cull=False)
def _(s):   # x 0 (hinge) to 3.12, y .26 to 7.4: solid below, lattice above
    W = 3.12; cx = W / 2; s.box((.17, 3.83, 0), (.34, 7.14, .16), 'oak@y', .015); s.box((W - .17, 3.83, 0), (.34, 7.14, .16), 'oak@y', .015)
    for y, h in ((.47, .42), (3.55, .36), (7.23, .34)): s.box((cx, y, 0), (W - .68, h, .16), 'oak@x', .012, skip='xX')
    s.box((cx, 2.02, 0), (W - .66, 2.72, .06), 'oakin@y', skip='xXyY'); [s.loft([(rrect(W - .86, 2.45, 0, 1, cx, 2.02), .03), (rrect(W - 1.2, 2.10, 0, 1, cx, 2.02), .075)], 'oak@y', caps='top')]
    for i in range(7): s.box((.34 + (W - .68) * (i + .5) / 7, 5.40, .015), (.085, 3.34, .035), 'oakin@y', skip='yY')
    for j in range(9): s.box((cx, 3.73 + 3.34 * (j + .5) / 9, -.015), (W - .68, .085, .035), 'oakin@x', skip='xX')
    s.lathe((W - .17, 3.75, .08), [(.03, 0), (.03, .06), (.07, .09), (.075, .13), (.04, .16), (0, .165)], 'brass', 10, axis='z')


@unit(WO, 'AltarTable', cull=True, floor=True)
def _(s):
    s.box((0, 3.27, 0), (7.0, .14, 2.7), 'oak@x', .02); s.box((0, 3.02, 1.12), (6.3, .36, .10), 'oak@x', .01, skip='xX'); s.box((0, 3.02, -1.12), (6.3, .36, .10), 'oak@x', .01, skip='xX'); [s.box((x, 3.02, 0), (.10, .36, 2.2), 'oak@z', .01, skip='zZ') for x in (-3.15, 3.15)]
    for x in (-3.12, 3.12):
        for z in (-1.1, 1.1): s.box((x, 1.6, z), (.36, 3.2, .36), 'oak@y', .03, skip='yY'); s.box((x, .16, z), (.46, .32, .46), 'oak@y', .03, skip='y')
    s.box((0, .5, 0), (6.0, .20, .16), 'oakin@x', .01, skip='xX'); [s.box((x, .5, 0), (.16, .20, 1.9), 'oakin@z', .01, skip='zZ') for x in (-3.12, 3.12)]


@unit(WO, 'Cross', cull=False)
def _(s):   # 3.3 x 5.6, back at the wall
    s.box((0, 0, .20), (.52, 5.6, .30), 'oak@y', .035); s.box((0, 1.05, .22), (3.3, .52, .30), 'oak@x', .035); s.lathe((0, 1.05, .37), [(.09, 0), (.08, .03), (0, .05)], 'irond', 8, axis='z'); [s.box((0, y, .03), (.20, .3, .06), 'irond', skip='z') for y in (-1.9, 1.9)]


@unit(WO, 'Yoke', cull=False)
def _(s):   # beam the bell hangs on, axis at 0 along x
    s.prism([(-1.35, -.24), (1.35, -.24), (1.35, .10), (.75, .42), (-.75, .42), (-1.35, .10)], -.26, .26, 'oakdoor@x', bev=.03); [s.box((x, .02, 0), (.12, 1.05 if abs(x) < .5 else .75, .60), 'irond', .012) for x in (-1.0, -.34, .34, 1.0)]; s.cyl((0, 0, 0), .09, 3.8, 'irond', 'x', 10); s.cyl((1.72, 0, 0), .13, .16, 'irond', 'x', 10)
    s.tube([(-1.2, .2, .2), (-1.2, .30, 1.05), (-1.2, .1, 1.25)], .05, 'irond', 6); s.tube([(-1.2, .05, 1.22), (-1.22, -1.2, 1.3), (-1.18, -2.6, 1.26), (-1.22, -4.2, 1.28)], .035, 'ropec', 5)


surf('ropec', col=(132, 114, 82), rough=.85, grime=.6, drip=0, round=0, fine=.004)

# ------------------------------------------------------------------------------------------------ small things
surf('linen', col=(188, 182, 164), rough=.88, photo='rough_linen', pmix=.4, psat=0, tile=.9, hd=.0015, prough=0, wrinkle=.012, wrs=1.6, big=.07, grime=.35, grimecol=(120, 104, 78), drip=0, round=.02, ao=.55)
surf('runner', col=(58, 74, 58), rough=.8, photo='velour_velvet', pmix=.6, psat=0, tile=.95, hd=.001, prough=0, wrinkle=.006, wrs=1.4, grime=.4, drip=0, wear=.3, wearcol=(108, 116, 92), round=.01, ao=.5)
surf('velvet', col=(86, 30, 30), rough=.82, photo='velour_velvet', pmix=.7, psat=0, tile=.95, hd=.0015, prough=0, wrinkle=.010, wrs=1.2, big=.18, grime=.6, drip=0, foot=.5, footcol=(60, 44, 38), round=.02, ao=.75, aod=.8)
surf('bronze', col=(92, 92, 70), rough=.44, photo='rusty_metal_04', pmix=.35, psat=0, tile=3, hd=.006, chrome=.12, wear=.7, wearcol=(150, 118, 66), rust=0, drip=.75, grime=.7, grimecol=(40, 46, 38), big=.25, round=.03)
surf('wax', col=(206, 194, 164), rough=.42, wrinkle=.010, wrs=5, big=.08, grime=.35, grimecol=(120, 92, 58), drip=0, round=.03, ao=.35, tone=.08)
surf('wick', col=(24, 20, 18), rough=.9, grime=0, drip=0, round=0)
surf('cupred', col=(150, 36, 28), rough=.12, grime=.5, grimecol=(40, 12, 10), drip=0, round=.01, big=.2, ao=.4); surf('cupamb', 'cupred', col=(190, 116, 40), grimecol=(60, 34, 14)); surf('cupclr', 'cupred', col=(164, 160, 140), grimecol=(60, 52, 40))
surf('waxin', col=(214, 176, 110), rough=.4, grime=.3, drip=0, round=0)
SM = {}


@unit(SM, 'AltarCloth', cull=False, angle=60)
def _(s):   # 7.2 x 2.95 on the table top y 3.36, hangs 1.5 low in front and behind, 2.1 at the sides
    W, D, n = 7.16, 2.86, 72; r = random.Random(4); per = 2 * (W + D); base = []
    for i in range(n):
        d = per * i / n
        if d < W: p, q = (-W / 2 + d, D / 2), (0, 1)
        elif d < W + D: p, q = (W / 2, D / 2 - (d - W)), (1, 0)
        elif d < 2 * W + D: p, q = (W / 2 - (d - W - D), -D / 2), (0, -1)
        else: p, q = (-W / 2, -D / 2 + (d - 2 * W - D)), (-1, 0)
        c = max(0, 1 - min(abs(abs(p[0]) - W / 2) + abs(abs(p[1]) - D / 2), 1.1) / 1.1); base.append((p, q, c, d))
    rows = [(0, 0), (.06, .10), (.35, .45), (.70, .80), (1.0, 1.0)]; v = []
    for t, _ in rows:
        for (x, z), (nx, nz), c, d in base:
            drop = (1.5 + .62 * abs(nx) + .34 * c) * t; w = t * (.09 * math.sin(d * 2.9 + 1.2 * math.sin(d * .7)) + .06 * math.sin(d * 5.3 + 2)) * (.6 + c); o = .03 + .10 * min(1, t * 3) + w * (1 - .3 * c) + .06 * c * t; ex, ez = math.copysign(1, x) * c * .45, math.copysign(1, z) * c * .45
            v.append((x + (nx * .8 + ex) * o, 3.365 - drop + .012 * (t == 0) * math.sin(d * 3), z + (nz * .8 + ez) * o))
    f = [(k * n + i, (k + 1) * n + i, (k + 1) * n + (i + 1) % n, k * n + (i + 1) % n) for k in range(4) for i in range(n)]; s.add(v, f + [tuple(range(n))], 'linen'); s.n -= 1; s.backside(v, f, 'linen', .012)
    for f_, at, w in (('+z', (0, 2.02, D / 2 + .1), W), ('-z', (0, 2.02, -D / 2 - .1), W), ('+x', (W / 2 + .1, 1.42, 0), D), ('-x', (-W / 2 - .1, 1.42, 0), D)): s.decal('altarcloth', at, (min(w, 3.4 * 2), .44) if w > 4 else (2.8, .44), f_, only=['linen'], depth=.5, k=.85)
    # narrow green cloth across the middle
    pr = [(3.375, -1.0), (3.385, D / 2 + .02), (3.30, D / 2 + .13), (2.6, D / 2 + .19), (1.55, D / 2 + .20)]; s.grid(lambda u, q: ((u - .5) * 1.9, pr[int(round(q * 4))][0] + .010, pr[int(round(q * 4))][1] + (.03 * math.sin(u * 7) if q > .6 else 0)), 6, 4, 'runner', flip=True); s.decal('altarcloth', (0, 1.78, D / 2 + .2), (1.9 * 2, .40), '+z', only=['runner'], depth=.3)


@unit(SM, 'Curtain', cull=False, angle=80)
def _(s):   # 3.2 wide, 6.3 long, hangs from y 0
    f = lambda u: .13 * math.sin(u * tau * 5.5 + .6 * math.sin(u * 9)); g = lambda u, v: ((u - .5) * 3.15 + .02 * math.sin(v * 5 + u * 20), -6.3 * v + .03 * math.sin(u * 14) * v, f(u) * (.55 + .6 * v) + .03 * math.sin(u * 31))
    s.grid(g, 34, 3, 'velvet', back=True, flip=True)
    for i in range(9): u = (i + .5) / 9; s.lathe((g(u, 0)[0], .06, 0), [(.05, -.012), (.068, 0), (.05, .012), (.032, 0), (.05, -.012)], 'brass', 8, axis='x')


@unit(SM, 'Votive', cull=True, floor=True)
def _(s):   # stand for the small candles: four steps, 4.3 wide
    for x in (-2.0, 2.0):
        s.tube([(x, 0, .72), (x, 2.42, .60)], .045, 'irond2', 6); s.tube([(x, 0, -.72), (x, 3.62, -.62)], .045, 'irond2', 6); s.tube([(x, 2.42, .60), (x, 3.62, -.62)], .04, 'irond2', 6); s.tube([(x, .5, .69), (x, .5, -.70)], .03, 'irond2', 5); s.tube([(x, 3.62, -.62), (x, 3.95, -.66), (x * .93, 4.05, -.66), (x * .90, 3.92, -.66)], .035, 'irond2', 5)
    s.tube([(-2.0, .5, -.70), (2.0, .5, -.70)], .03, 'irond2', 5)
    for k in range(4): y, z = 2.42 + k * .39, .55 - k * .37; s.box((0, y, z), (4.2, .05, .38), 'irond2', skip='xX'); s.box((0, y + .05, z + .19), (4.2, .13, .025), 'irond2'); s.box((0, y - .18, z - .185), (4.2, .34, .02), 'irond2', skip='xXyY') if k < 3 else None
    s.box((1.55, 1.62, .72), (.62, .78, .40), 'irond2', .02); s.box((1.55, 2.02, .74), (.26, .02, .05), 'hole'); s.cyl((1.55, 1.62, .93), .04, .03, 'brass', 'z', 8, caps='top')


surf('irond2', 'irond', col=(46, 46, 46), wear=.35, dust=.35)


def cup(s, m):
    s.lathe((0, 0, 0), [(.085, 0), (.118, .09), (.125, .23)], m, 8); s.lathe((0, 0, 0), [(.125, .23), (.108, .23), (.100, .15)], m, 8); s.lathe((0, 0, 0), [(.100, .15), (0, .145)], 'waxin', 8)


for n, m in (('CupR', 'cupred'), ('CupA', 'cupamb'), ('CupC', 'cupclr')): unit(SM, n, cull=False)(lambda s, m=m: cup(s, m))


def candle(s, r, h, seed, n=10):
    q = random.Random(seed); f = [q.uniform(.9, 1.06) for _ in range(n)]; t = [h + q.uniform(-.05, .02) for _ in range(n)]
    ring = lambda k, y: [(r * k * f[i] * math.cos(tau * i / n), y if y < h * .9 else t[i] + (y - h), r * k * f[i] * math.sin(tau * i / n)) for i in range(n)]
    R = [ring(1.55, 0), ring(1.22, .035), ring(1.02, .13), ring(.98, h * .7), ring(1.04, h), ring(.80, h - .02), ring(.70, h - .06)]; v = [p for k in R for p in k]
    s.add(v, [(k * n + i, (k + 1) * n + i, (k + 1) * n + (i + 1) % n, k * n + (i + 1) % n) for k in range(6) for i in range(n)] + [tuple(range(6 * n, 7 * n))[::-1]], 'wax')
    for i in range(3): a = q.uniform(0, tau); l = q.uniform(.25, .7) * h; s.tube([(r * 1.0 * math.cos(a), h - .02, r * 1.0 * math.sin(a)), (r * 1.08 * math.cos(a), h - l * .5, r * 1.08 * math.sin(a)), (r * 1.04 * math.cos(a), h - l, r * 1.04 * math.sin(a))], [.035, .030, .042], 'wax', 5)
    s.cyl((0, h, 0), .012, .12, 'wick', 'y', 4, caps='top')


for i, (r_, h_) in enumerate(((.17, .95), (.15, .62), (.19, 1.25), (.13, .40))): unit(SM, f'Candle{i}', cull=False)(lambda s, r=r_, h=h_, i=i: candle(s, r, h, i + 5))


@unit(SM, 'Tray', cull=False)
def _(s): s.box((0, .07, 0), (3.6, .05, .62), 'irond2', .01); [s.box((0, .10, z), (3.6, .09, .03), 'irond2') for z in (-.31, .31)]; [s.box((x, .10, 0), (.03, .09, .62), 'irond2') for x in (-1.8, 1.8)]; [s.box((x, .025, z), (.10, .05, .10), 'irond2', skip='yY') for x in (-1.6, 1.6) for z in (-.22, .22)]


@unit(SM, 'FloorStick', cull=False)
def _(s):   # tall candlestick 4.3 high
    s.lathe((0, 0, 0), [(.62, 0), (.63, .06), (.55, .12), (.40, .17), (.30, .30), (.17, .40), (.13, .62), (.22, .74), (.24, .82), (.14, .92), (.085, 1.10), (.075, 2.2), (.13, 2.32), (.15, 2.42), (.10, 2.54), (.075, 2.75), (.085, 3.7), (.16, 3.86), (.13, 3.96), (.20, 4.08), (.36, 4.16), (.38, 4.22), (.33, 4.24), (.16, 4.20)], 'brass', 14); s.cyl((0, 4.26, 0), .13, .16, 'brass', 'y', 12, caps='top')


@unit(SM, 'AltarStick', cull=False)
def _(s): s.lathe((0, 0, 0), [(.26, 0), (.265, .04), (.20, .09), (.10, .15), (.07, .30), (.12, .40), (.12, .46), (.06, .55), (.055, .95), (.10, 1.04), (.07, 1.12), (.16, 1.22), (.17, 1.26), (.08, 1.27)], 'brass', 12); s.cyl((0, 1.31, 0), .075, .10, 'brass', 'y', 9, caps='top')


@unit(SM, 'Taper', cull=False)
def _(s): s.lathe((0, 0, 0), [(.082, 0), (.078, .4), (.074, .86), (.05, .90), (0, .88)], 'wax', 9); s.tube([(.07, .88, .03), (.085, .7, .035), (.082, .5, .04)], [.02, .018, .026], 'wax', 5); s.cyl((0, .93, 0), .010, .10, 'wick', 'y', 4, caps='top')


@unit(SM, 'SmallCross', cull=False)
def _(s): s.lathe((0, 0, 0), [(.30, 0), (.31, .05), (.24, .10), (.16, .16), (.08, .22), (.06, .30)], 'brass', 12); s.box((0, 1.05, 0), (.11, 1.55, .07), 'brass', .015); s.box((0, 1.32, 0), (.78, .11, .07), 'brass', .015); [s.lathe((x, y, 0), [(0, -.08), (.075, -.04), (.075, .04), (0, .08)], 'brass', 8, axis='z') for x, y in ((-.41, 1.32), (.41, 1.32), (0, 1.86))]


@unit(SM, 'Bell', cull=False, angle=30)
def _(s):   # hangs from the axis at y 0; mouth 2.7 wide
    o = [(1.36, -2.72), (1.38, -2.62), (1.26, -2.40), (1.10, -2.05), (1.0, -1.70), (.92, -1.25), (.84, -.85), (.70, -.62), (.45, -.50), (.20, -.46)]; s.lathe((0, 0, 0), o, 'bronze', 26)
    s.lathe((0, 0, 0), [(0, -.72), (.62, -.80), (.80, -1.10), (.92, -1.75), (1.14, -2.35), (1.30, -2.72), (1.36, -2.72)], 'bronze', 26); s.lathe((0, 0, 0), [(1.075, -2.02), (1.105, -1.98), (1.06, -1.94)], 'bronze', 26); s.lathe((0, 0, 0), [(.875, -.98), (.905, -.94), (.855, -.90)], 'bronze', 26)
    s.box((0, -.36, 0), (.50, .34, .20), 'bronze', .05); s.box((0, -.36, 0), (.20, .34, .50), 'bronze', .05)


@unit(SM, 'Clapper', cull=False)
def _(s): s.lathe((0, 0, 0), [(0, -3.0), (.10, -2.98), (.11, -2.82), (.22, -2.68), (.24, -2.52), (.14, -2.34), (.06, -2.2), (.05, -.85), (.05, -.75)], 'irond2', 10)


# ------------------------------------------------------------------------------------------------ writing
def flame(items, name='Flame'):
    """own mesh, glows: items = [(x, y, z, size)]"""
    s = Shape(); LIB['_n'] = {}
    for x, y, z, k in items: s.lathe((x, y, z), [(0, 0), (.032 * k, .05 * k), (.046 * k, .11 * k), (.030 * k, .20 * k), (0, .33 * k)], '_n', 6)
    me = bpy.data.meshes.new(name); me.from_pydata([P(*p) for p in s.v], [], s.f); o = bpy.data.objects.new(name, me); bpy.context.scene.collection.objects.link(o); [setattr(p, 'use_smooth', True) for p in me.polygons]; return o


FL = {'color': [255, 178, 92], 'material': 'Neon', 'glow': 6, 'kind': 'flame'}


def four(o, name, lift=0):
    """quarter piece -> whole thing: itself, turned, and both mirrored"""
    m = mirrored(o, name + '_m'); T = [(o, place(0, lift, 0)), (o, place(0, lift, 0, 180)), (m, place(0, lift, 0)), (m, place(0, lift, 0, 180))]; j = copies(T, name); bpy.data.objects.remove(m); return soft(j, 36)


def writer_stone(o):
    S = {'set': 'ChurchStone'}; go = sys.argv[2:]; want = lambda n: not go or n in go; cp = lambda items, n: copies([(o[k], M) for k, M in items], n)
    if want('ChurchColumn'): write('ChurchColumn', {'Column': (soft(cp([('ColHalf', place()), ('ColHalf', place(0, 0, 0, 180))], 'cc'), 36), S)}, colliders=[((0, .5, 0), (2.7, 1.0, 2.7)), ((0, 5.6, 0), (2.0, 9.2, 2.0)), ((0, 11.0, 0), (2.9, .9, 2.9))], tags=['cover'], attrs={'Kind': 'stone'}, note='11.45 high. Painted ox red up to 3.4 (RGB 98,50,40) with a thin ochre line: go on with it on the walls')
    if want('ChurchArch'): write('ChurchArch', {'Arch': (four(o['ArchQuarter'], 'ca'), S)}, colliders=[((-4.9, 1.6, 0), (1.3, 3.2, 1.9)), ((4.9, 1.6, 0), (1.3, 3.2, 1.9)), ((0, 4.95, 0), (11, 1.4, 1.9))], pivot='middle, foot of the arch: set it at y 11.45 on two columns 11 apart', attrs={'Kind': 'stone'}, note='11 wide, 5.6 high, 1.9 thick, opening radius 4.05. In a row they touch side by side')
    if want('BellGable'): write('BellGable', {'Gable': (four(o['GableQuarter'], 'bg'), S)}, colliders=[((-2.85, 4, 0), (1.9, 8, 1.7)), ((2.85, 4, 0), (1.9, 8, 1.7)), ((0, .75, 0), (3.8, 1.5, 1.7)), ((0, 7.2, 0), (5.4, 2.2, 1.7))], note='stands on the roof over the door; ChurchBell hangs in it with its axis at y 5.35 (scale 0.95)', attrs={'Kind': 'stone'})


GLS = lambda: {'set': 'ChurchGlass', 'glow': .55, 'material': 'SmoothPlastic', 'kind': 'glass'}


def writer_glass():
    import shutil
    for k in 'CNR': shutil.copyfile(f'{ART}/glass_{k}.png', f'{TEX}/MN_ChurchGlass_{k}.png')
    reset()
    with bpy.data.libraries.load(f'{BL}/ChurchStone.blend') as (a, b): b.objects = ['WindowQuarter']
    q = b.objects[0]; bpy.context.scene.collection.objects.link(q); finish(q, 'ChurchStone')
    for i, n in enumerate('ABC'):
        fr = four(q, 'wf'); p = [(x + .03, y) for x, y in PATH]; p[-1] = (0, 11.03); out = p + [(-x, y) for x, y in p[::-1][1:]]; me = bpy.data.meshes.new('g'); m = len(out); me.from_pydata([P(x, y, .02) for x, y in out] + [P(x, y, -.02) for x, y in out], [], [tuple(range(m)), tuple(range(m, 2 * m))[::-1]]); g = bpy.data.objects.new('g', me); bpy.context.scene.collection.objects.link(g); me.uv_layers.new(name='UVMap')
        for l in me.loops: c = me.vertices[l.vertex_index].co; me.uv_layers[0].data[l.index].uv = ((8 + i * 340 + (c.x + 1.72) / 3.44 * 320) / 1024, max(0, min(1, c.z / 11)))
        write('ChurchWindow' + n, {'Frame': (fr, {'set': 'ChurchStone'}), 'Glass': (g, GLS())}, colliders=[((0, 5.5, 0), (3.6, 11.4, .3))], pivot='middle of the sill top, middle of the wall (1.3 thick)', lights=[{'at': (0, 5.5, 1.2), 'kind': 'window', 'color': [[230, 176, 100], [110, 170, 180], [220, 160, 140]][i], 'bright': .7, 'range': 20, 'angle': 100, 'aim': [0, -.5, .85], 'note': 'faint colour on the floor inside, only near ones'}], tags=['breakable'], attrs={'Kind': 'glass'}, note='opening in the wall 4.4 x 11.5 with round top (radius 2.2) or a straight hole behind the frame: the stone frame covers 4.84 x 11.9 on both sides. Glass is its own mesh, seen from both sides')


def writer_wood(o):
    S = {'set': 'ChurchWood'}; go = sys.argv[2:]; want = lambda n: not go or n in go; cp = lambda items, n: copies([(o[k] if isinstance(k, str) else k, M) for k, M in items], n)
    if want('ChurchPew'):
        m = mirrored(o['PewHalf'], 'pm'); k = mirrored(o['KneelHalf'], 'km'); b = tidy(cp([('PewHalf', place()), (m, place()), ('PewEnd', place(4.9)), ('PewEnd', place(-4.9))], 'pw'), rays=30); h = (0, .62, -1.02)
        write('ChurchPew', {'Pew': (b, S), 'Kneeler': (cp([('KneelHalf', place(*h)), (k, place(*h))], 'kn'), S)}, colliders=[((0, 1.75, -.80), (10, 3.5, .55)), ((0, .75, .12), (10, 1.5, 1.5))], hinges=[{'mesh': 'Kneeler', 'at': h, 'axis': [1, 0, 0], 'open': -82, 'note': 'made down; -82 folds it up. It serves the pew behind'}], tags=['cover'], attrs={'Kind': 'wood'}, note='10 long, 3.5 high, the person looks to +z. Rows 3.6 apart')
    if want('ChurchCross'): write('ChurchCross', {'Cross': (cp([('Cross', place())], 'cx'), S)}, pivot='middle, back on the wall (z 0)', attrs={'Kind': 'wood'})


def writer_door(o):
    S = {'set': 'ChurchDoor'}; go = sys.argv[2:]; want = lambda n: not go or n in go; cp = lambda items, n: copies([(o[k] if isinstance(k, str) else k, M) for k, M in items], n)
    if want('ChurchDoor'):
        m = mirrored(o['Leaf'], 'lm'); f = mirrored(o['FrameHalf'], 'fm')
        write('ChurchDoor', {'Frame': (cp([('FrameHalf', place()), (f, place())], 'cf'), S), 'LeafL': (cp([('Leaf', place(-3.74))], 'll'), S), 'LeafR': (cp([(m, place(3.74))], 'lr'), S)}, colliders=[((-4.0, 5.2, 0), (.5, 10.4, 1)), ((4.0, 5.2, 0), (.5, 10.4, 1)), ((0, 10.6, 0), (8.5, .6, 1))], hinges=[{'mesh': 'LeafL', 'at': (-3.74, 0, -.1), 'axis': [0, 1, 0], 'open': -100, 'collider': [[-1.88, 5.1, 0], [3.72, 10.2, .3]]}, {'mesh': 'LeafR', 'at': (3.74, 0, -.1), 'axis': [0, 1, 0], 'open': 100, 'collider': [[1.88, 5.1, 0], [3.72, 10.2, .3]]}], tags=['Prop'], attrs={'Kind': 'door'}, note='opening 7.5 x 10.25, wall 0.9. Outside = +z (panels and nails), planks and iron bands inside. Opens to the outside here; +100/-100 the other way for inside')
    if want('ConfessionBox'):
        m = mirrored(o['BoxHalf'], 'bm'); b = tidy(cp([('BoxHalf', place()), (m, place())], 'cb'), rays=30)
        with bpy.data.libraries.load(f'{BL}/ChurchSmall.blend') as (a, q): q.objects = ['Curtain']
        c = q.objects[0]; bpy.context.scene.collection.objects.link(c); finish(c, 'ChurchSmall'); C = {'set': 'ChurchSmall'}
        write('ConfessionBox', {'Box': (b, S), 'Door': (cp([('BoxDoor', place(-1.56, 0, 1.62))], 'bd'), S), 'CurtainL': (copies([(c, place(-3.42, 6.55, 1.42))], 'c1'), C), 'CurtainR': (copies([(c, place(3.42, 6.55, 1.42, 180))], 'c2'), C)}, colliders=[((-5.3, 4.2, 0), (.2, 8.4, 3.4)), ((5.3, 4.2, 0), (.2, 8.4, 3.4)), ((-1.75, 4.2, 0), (.2, 8.4, 3.3)), ((1.75, 4.2, 0), (.2, 8.4, 3.3)), ((0, 4.2, -1.7), (10.8, 8.4, .2)), ((0, 8.6, 0), (10.8, .8, 3.6))], hinges=[{'mesh': 'Door', 'at': (-1.56, 0, 1.55), 'axis': [0, 1, 0], 'open': -100, 'collider': [[0, 3.8, 1.62], [3.1, 7.1, .2]]}, {'mesh': 'CurtainL', 'at': (-5.0, 0, 1.42), 'scale': [.35, 1, 1], 'note': 'push together to the outer side: scale x 0.35 round this point'}, {'mesh': 'CurtainR', 'at': (5.0, 0, 1.42), 'scale': [.35, 1, 1]}], tags=['cover'], attrs={'Kind': 'wood'}, note='10.8 wide, 9 high. Both sides are real rooms 3.4 wide behind the curtains: a place to hide')


def with_small(names):
    with bpy.data.libraries.load(f'{BL}/ChurchWood.blend') as (a, b): b.objects = names
    for q in b.objects: bpy.context.scene.collection.objects.link(q); finish(q, 'ChurchWood')
    return b.objects


def writer_small(o):
    S = {'set': 'ChurchSmall'}; go = sys.argv[2:]; want = lambda n: not go or n in go; r = random.Random(15); cp = lambda items, n: copies([(o[k] if isinstance(k, str) else k, M) for k, M in items], n)
    if want('ChurchAltar'):
        t, = with_small(['AltarTable']); write('ChurchAltar', {'Table': (t, {'set': 'ChurchWood'}), 'Cloth': (cp([('AltarCloth', place())], 'ac'), S)}, colliders=[((0, 1.7, 0), (7.1, 3.4, 2.9))], tags=['cover'], attrs={'Kind': 'wood'}, note='top at y 3.38. On it: AltarCandle at x +-2.6, AltarCross in the middle')
    if want('AltarCandle'): write('AltarCandle', {'Stick': (cp([('AltarStick', place()), ('Taper', place(0, 1.34, 0))], 'ak'), S), 'Flame': (flame([(0, 2.28, 0, .85)]), FL)}, lights=[{'at': (0, 2.5, 0), 'kind': 'candle', 'color': [255, 176, 104], 'bright': .7, 'range': 10, 'angle': 0, 'flicker': 'candle'}], tags=['Prop'], attrs={'Kind': 'candle'}, shadow=False)
    if want('FloorCandle'): write('FloorCandle', {'Stick': (cp([('FloorStick', place()), ('Candle0', place(0, 4.32, 0, scale=.92))], 'fk'), S), 'Flame': (flame([(0, 5.24, 0, 1.1)]), FL)}, colliders=[((0, 2.2, 0), (.6, 4.4, .6))], lights=[{'at': (0, 5.5, 0), 'kind': 'candle', 'color': [255, 176, 104], 'bright': 1.0, 'range': 14, 'angle': 0, 'flicker': 'candle'}], tags=['Prop'], attrs={'Kind': 'candle', 'Slam': 'trip'})
    if want('AltarCross'): write('AltarCross', {'Cross': (cp([('SmallCross', place())], 'as'), S)}, tags=['Prop'], shadow=False)
    if want('CandleRow'):
        X = (-1.52, -1.12, -.66, -.22, .22, .62, 1.10, 1.52); K = (1, 0, 3, 2, 1, 0, 3, 1); H = (.62, .95, .40, 1.25, .62, .95, .40, .62); q = [(x + r.uniform(-.05, .05), r.uniform(-.06, .06)) for x in X]; lit = [i for i in range(8) if i not in (2, 7)]
        write('CandleRow', {'Candles': (cp([('Tray', place())] + [(f'Candle{k}', place(x, .095, z, r.uniform(0, 360))) for k, (x, z) in zip(K, q)], 'cr'), S), 'FlameA': (flame([(q[i][0], .095 + H[i] + .02, q[i][1], .9) for i in lit[::2]]), FL), 'FlameB': (flame([(q[i][0], .095 + H[i] + .02, q[i][1], .8) for i in lit[1::2]]), FL)}, lights=[{'at': (0, 1.7, 0), 'kind': 'candle', 'color': [255, 176, 104], 'bright': 1.1, 'range': 13, 'angle': 0, 'flicker': 'candle'}], tags=['Prop'], attrs={'Kind': 'candle'}, shadow=False, note='eight thick candles on an iron tray, six burn. FlameA and FlameB flicker one against the other')
    if want('VotiveStand'):
        it = [('Votive', place())]; fl = [[], [], []]; n = 0
        for k in range(4):
            for i in range(10):
                x = -1.86 + i * .413 + r.uniform(-.03, .03); y, z = 2.445 + k * .39, .53 - k * .37 + r.uniform(-.03, .03)
                if r.random() < .10: continue
                it.append((('CupR', 'CupR', 'CupA', 'CupC')[r.randrange(4)], place(x, y, z, r.uniform(0, 360))))
                if r.random() < .40: fl[n % 3].append((x, y + .15, z, .62)); n += 1
        write('VotiveStand', {'Stand': (cp(it, 'vs'), S), 'FlameA': (flame(fl[0]), FL), 'FlameB': (flame(fl[1]), FL), 'FlameC': (flame(fl[2]), FL)}, colliders=[((0, 1.9, 0), (4.3, 3.8, 1.6))], lights=[{'at': (0, 3.7, .5), 'kind': 'candle', 'color': [255, 168, 92], 'bright': 1.4, 'range': 16, 'angle': 0, 'flicker': 'candle'}], tags=['Prop'], attrs={'Kind': 'candle'}, note=f'small lights in glass, {n} burn, the others are burnt down. Three flame meshes flicker one after the other')
    if want('ChurchBell'):
        y, = with_small(['Yoke']); write('ChurchBell', {'Yoke': (y, {'set': 'ChurchWood'}), 'Bell': (cp([('Bell', place())], 'be'), S), 'Clapper': (cp([('Clapper', place())], 'cl'), S)}, colliders=[((0, -1.4, 0), (2.6, 2.7, 2.6))], pivot='the axis it swings on (x)', hinges=[{'mesh': 'Bell', 'with': ['Yoke'], 'at': (0, 0, 0), 'axis': [1, 0, 0], 'swing': 28, 'note': 'swings to both sides, 2.1 s for one way and back'}, {'mesh': 'Clapper', 'at': (0, -.75, 0), 'axis': [1, 0, 0], 'swing': 22, 'note': 'goes behind the bell by a quarter'}], tags=['Prop'], attrs={'Kind': 'bell'}, note='mouth 2.75 wide; ends of the axis at x +-1.9 lie in the wall of BellGable')


if __name__ == '__main__':
    set_ = sys.argv[1]; sys.argv = [sys.argv[0], *sys.argv[2:]]
    if set_ == 'Glass': writer_glass()
    if set_ == 'Stone': steps('ChurchStone', ST, {'ColHalf': 1.05, 'ArchQuarter': .9, 'WindowQuarter': .95, 'GableQuarter': .62}, writer_stone, margin=.0022)
    if set_ == 'Wood': steps('ChurchWood', WO, {'PewHalf': 1.1, 'PewEnd': 1.1, 'KneelHalf': .8, 'AltarTable': .5, 'Cross': .85, 'Yoke': .8}, writer_wood, margin=.002)
    if set_ == 'Door': steps('ChurchDoor', WD, {'Leaf': 1.1, 'FrameHalf': .8, 'BoxHalf': .88, 'BoxDoor': 1.0}, writer_door, margin=.002)
    if set_ == 'Small': steps('ChurchSmall', SM, {'AltarCloth': .8, 'Curtain': .72, 'Votive': .75, 'CupR': 1.3, 'CupA': 1.3, 'CupC': 1.3, 'Bell': .85, 'Clapper': .5, 'FloorStick': 1.0, 'Tray': .8}, writer_small, margin=.002)
