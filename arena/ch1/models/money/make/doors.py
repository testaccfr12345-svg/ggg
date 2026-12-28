# Set Doors (1024): the steel door of the money house and the stairwell door of the garage. Openings 4.5 x 7.5, hinge at x 0. python doors.py uv|C|N|R|write
from surfs import *
surf('plate', col=(62, 70, 76), rough=.42, photo='blue_metal_plate', pmix=.55, psat=0, tile=6, hd=.006, wear=.6, wearcol=(122, 116, 106), scr=.9, scrcol=(128, 130, 128), rust=.24, drip=.45, grime=.75, foot=1.0, footcol=(48, 42, 36), big=.14, round=.03, dust=.2)
surf('firedoor', 'plate', col=(112, 118, 112), photo='green_metal_rust', pmix=.4, tile=3.3, rust=.12, scr=.7, scrcol=(150, 152, 144), wearcol=(140, 134, 122), drip=.3)
surf('jamb', 'plate', col=(74, 80, 82), rust=.2)
surf('inoxd', col=(134, 137, 136), rough=.32, photo='blue_metal_plate', pmix=.3, psat=0, tile=4, hd=.002, chrome=.3, scr=1.0, scrcol=(170, 172, 170), grime=.6, grimecol=(44, 38, 30), drip=.1, round=.015)
surf('chromed', col=(158, 160, 160), rough=.2, chrome=.5, scr=.4, scrcol=(196, 196, 194), grime=.6, drip=0, wear=.2, wearcol=(120, 100, 76), fine=.0005)
surf('rubberd', col=(28, 28, 29), rough=.7, grime=.4, drip=0)
U = {}
W, H = 4.5, 7.5; X0, X1 = .02, 4.48; CXD = 2.25


@unit(U, 'Frame', dens=lambda c, n: 1.0 if abs(n[2]) > .5 else .8)
def _(s):   # steel frame round the opening, for a wall of 0.8, looks the same from both sides
    for x, sg in ((-.12, -1), (W + .12, 1)): s.box((x, H / 2, 0), (.24, H, .82), 'jamb', .02, skip='yY'); s.box((x + sg * .13, H / 2 + .13, .43), (.26, H + .50, .06), 'jamb', .012, skip='zy'); s.box((x + sg * .13, H / 2 + .13, -.43), (.26, H + .50, .06), 'jamb', .012, skip='Zy')
    s.box((CXD, H + .12, 0), (W + .48, .24, .82), 'jamb', .02, skip='xX'); [s.box((CXD, H + .25, z), (W + .48, .26, .06), 'jamb', .012, skip=k) for z, k in ((.43, 'zxX'), (-.43, 'ZxX'))]
    s.box((W - .03, H / 2, -.16), (.06, H, .10), 'jamb', skip='Xy'); s.box((.03, H / 2, -.16), (.06, H, .10), 'jamb', skip='xy'); s.box((CXD, H - .03, -.16), (W, .06, .10), 'jamb', skip='xXY'); s.box((W - .005, 3.55, .06), (.02, .7, .20), 'inoxd', skip='X'); s.box((W - .016, 3.55, .06), (.004, .30, .09), 'hole', skip='X')


@unit(U, 'MoneyLeaf', dens=lambda c, n: 1.25 if n[2] > .5 else .8 if n[2] < -.5 else .9)
def _(s):   # welded plate, two channels, flat bars, slot to look out. Front = +z
    s.box((CXD, H / 2 + .02, 0), (X1 - X0, H - .06, .18), 'plate', .012)
    for x in (.95, 3.55): s.box((x, H / 2, .145), (.36, H - .7, .12), 'plate', .02, skip='z')
    for y in (.75, 2.85, 6.65): s.box((CXD, y, .125), (X1 - X0 - .14, .30, .07), 'plate', .012, skip='z')
    s.box((CXD, .95, .10), (X1 - X0 - .10, 1.6, .03), 'inoxd', .008, skip='z')
    for x in (.18, CXD, 4.32):
        for y in (.75, 2.85, 6.65): s.lathe((x, y, .16), [(.055, 0), (.045, .03), (0, .04)], 'plate', 7, axis='z')
    s.box((CXD, 5.35, .115), (1.05, .40, .06), 'inoxd', .012, skip='z'); s.box((CXD, 5.35, .15), (.62, .15, .012), 'hole', skip='z'); s.box((CXD + .05, 5.35, .155), (.40, .13, .012), 'inoxd', .004, skip='z')     # slot, half shut
    s.box((4.12, 3.62, .115), (.42, 1.5, .06), 'inoxd', .012, skip='z'); s.lathe((4.12, 4.05, .145), [(.10, 0), (.095, .03), (0, .035)], 'brass', 12, axis='z'); s.box((4.12, 4.05, .182), (.02, .09, .006), 'hole', skip='z')
    s.tube([(3.55, 2.35, .20), (3.55, 2.35, .44), (3.55, 3.15, .44), (3.55, 3.15, .20)], .055, 'chromed', 7)
    for y in (.95, 3.75, 6.55): s.cyl((.0, y, .16), .10, .62, 'jamb', 'y', 10, bev=.02); s.box((.22, y, .11), (.36, .42, .05), 'jamb', .01, skip='z'); [s.cyl((.28, y + d, .14), .035, .02, 'machined', 'z', 6, caps='top') for d in (-.12, .12)]
    # inner side: two bolts, one bar
    s.box((3.75, 3.55, -.115), (1.35, .5, .06), 'inoxd', .012, skip='Z'); s.cyl((3.85, 3.55, -.17), .055, 1.3, 'chromed', 'x', 8); [s.box((x, 3.55, -.17), (.10, .22, .13), 'inoxd', .012) for x in (3.4, 4.2)]; s.cyl((3.62, 3.46, -.26), .035, .18, 'chromed', 'z', 7); [s.box((x, H / 2, -.13), (.30, H - .5, .08), 'plate', .015, skip='Z') for x in (.5, 2.6)]
    s.touch((4.0, 3.5, .1), .9, .5, ['plate']); s.touch((3.9, 3.5, -.1), .8, .4, ['plate']); s.decal('kicks', (3.1, 1.6, .115), (2.4, 1.4), '+z', only=['plate', 'inoxd'], depth=.06, k=.7)


HX, HY_, HZ = 4.12, 3.30, .15


@unit(U, 'Lever', cull=False)
def _(s):   # handle outside, turns round (4.12, 3.3)
    s.lathe((HX, HY_, .145), [(.12, 0), (.12, .03), (.07, .05), (.06, .13)], 'chromed', 12, axis='z'); s.tube([(HX, HY_, .27), (HX - .12, HY_, .30), (HX - .55, HY_ - .02, .30), (HX - .68, HY_ - .02, .26)], [.055, .05, .042, .040], 'chromed', 8)


WX, WY, WW, WH = 3.35, 5.05, .72, 2.5   # window of the stairwell door


@unit(U, 'StairLeaf', dens=lambda c, n: 1.15 if abs(n[2]) > .5 else .8)
def _(s):
    o = rectn(8, X1 - X0, H - .06, CXD, H / 2 + .02); i = rectn(8, WW, WH, WX, WY); s.loft([(o, -.10), (o, .10)], 'firedoor', smooth=False); s.ring(o, i, .10, 'firedoor'); s.ring(o, i, -.10, 'firedoor', back=True)
    r = rectn(8, WW + .24, WH + .24, WX, WY); q = rectn(8, WW - .02, WH - .02, WX, WY)
    s.loft([(r, .10), (inset(r, .01), .135)], 'inoxd', smooth=False); s.ring(inset(r, .01), q, .135, 'inoxd'); s.loft([(q, .135), (q, -.135)], 'rubberd', smooth=False); s.loft([(inset(r, .01), -.135), (r, -.10)], 'inoxd', smooth=False); s.ring(inset(r, .01), q, -.135, 'inoxd', back=True)
    for x in (-.18, 0, .18): s.box((WX + x, WY, 0), (.012, WH, .012), 'chromed', skip='yY')
    for k in range(9): s.box((WX, WY - WH / 2 + WH * (k + .5) / 9, 0), (WW, .012, .012), 'chromed', skip='xX')
    for z, k in ((.108, 'z'), (-.108, 'Z')): s.box((CXD, .62, z), (X1 - X0 - .24, 1.05, .02), 'inoxd', .006, skip=k)
    s.box((4.12, 3.45, .115), (.34, 1.1, .035), 'inoxd', .010, skip='z'); s.lathe((4.12, 3.80, .13), [(.075, 0), (.07, .02), (0, .024)], 'brass', 10, axis='z')
    for y in (.95, 3.75, 6.55): s.cyl((.0, y, .12), .075, .50, 'inoxd', 'y', 9)
    s.box((.95, H - .35, -.24), (1.5, .30, .28), 'inoxd', .03); s.tube([(1.45, H - .17, -.24), (2.2, H - .13, -.62), (2.75, H + .12, -.42)], .035, 'inoxd', 5)       # door closer inside
    s.decal('stairs', (1.55, 5.2, .10), (1.9, 1.33), '+z', only=['firedoor'], worn=.25, depth=.03); s.decal('kicks', (3.0, 1.9, -.10), (2.2, 1.3), '-z', only=['firedoor'], depth=.03, k=.6); s.touch((3.9, 3.4, .1), .7, .4, ['firedoor']); s.touch((2.6, 3.4, -.1), 1.4, .35, ['firedoor'])


@unit(U, 'StairLever', cull=False)
def _(s): s.lathe((HX, HY_, .13), [(.10, 0), (.10, .025), (.06, .04), (.05, .11)], 'chromed', 12, axis='z'); s.tube([(HX, HY_, .23), (HX - .10, HY_, .255), (HX - .52, HY_, .255), (HX - .60, HY_, .16)], .043, 'chromed', 8)


@unit(U, 'PushBar', cull=False)
def _(s):   # bar on the inner side (-z)
    s.box((2.35, 3.35, -.30), (3.4, .24, .12), 'redbar_', .03); [s.box((x, 3.35, -.19), (.26, .34, .20), 'inoxd', .02) for x in (.75, 3.95)]


surf('redbar_', col=(140, 42, 34), rough=.4, wear=.7, wearcol=(176, 130, 118), scr=.5, scrcol=(190, 150, 140), grime=.5, drip=0, round=.03)


def writer(o):
    S = {'set': 'Doors'}; go = sys.argv[2:]; want = lambda n: not go or n in go; cp = lambda k: copies([(o[k], place())], k + '_c')
    for q in o['Frame'].data.vertices: q.co.z = max(0, q.co.z)      # the trim ends on the floor
    box = lambda: [((-.12, 3.9, 0), (.3, 7.8, .9)), ((W + .12, 3.9, 0), (.3, 7.8, .9)), ((CXD, H + .2, 0), (5.1, .45, .9))]
    if want('MoneyDoor'): write('MoneyDoor', {'Frame': (cp('Frame'), S), 'Door': (cp('MoneyLeaf'), S), 'Lever': (cp('Lever'), S)}, colliders=box(), hinges=[{'mesh': 'Door', 'with': ['Lever'], 'at': (0, 0, .16), 'axis': [0, 1, 0], 'open': -105, 'collider': [[CXD, 3.75, .02], [4.46, 7.44, .3]], 'note': 'opens to the front (+z)'}, {'mesh': 'Lever', 'at': (HX, HY_, .2), 'axis': [0, 0, 1], 'open': 32, 'note': 'pressed down'}], pivot='hinge, on the floor; opening x 0 to 4.5, y 0 to 7.5, middle of the wall at z 0', tags=['Prop'], attrs={'Kind': 'door'}, note='wall 0.8 thick. Keypad: on the wall at x 5.35, y 3.7, front +z')
    if want('StairDoor'):
        s = Shape(); LIB['_g'] = {}; s.prism(rrect(WW - .02, WH - .02, 0, 1, WX, WY), -.02, .02, '_g'); me = bpy.data.meshes.new('gl'); me.from_pydata([P(*p) for p in s.v], [], s.f); g = bpy.data.objects.new('gl', me); bpy.context.scene.collection.objects.link(g)
        write('StairDoor', {'Frame': (cp('Frame'), S), 'Door': (cp('StairLeaf'), S), 'Lever': (cp('StairLever'), S), 'PushBar': (cp('PushBar'), S), 'Glass': (g, {'color': [168, 190, 180], 'transparency': .6, 'material': 'Glass'})}, colliders=box(), hinges=[{'mesh': 'Door', 'with': ['Lever', 'PushBar', 'Glass'], 'at': (0, 0, .12), 'axis': [0, 1, 0], 'open': -100, 'collider': [[CXD, 3.75, 0], [4.46, 7.44, .25]], 'note': 'opens to the front (+z)'}, {'mesh': 'Lever', 'at': (HX, HY_, .18), 'axis': [0, 0, 1], 'open': 35}, {'mesh': 'PushBar', 'at': (0, 0, 0), 'slide': [0, 0, .07], 'note': 'pushed in from the inner side'}], pivot='hinge, on the floor; opening x 0 to 4.5, y 0 to 7.5, middle of the wall at z 0', tags=['Prop'], attrs={'Kind': 'door'}, note='garage side = +z (STAIRS, B2), red push bar and closer on the inner side. Wire glass: light falls through')


if __name__ == '__main__': steps('Doors', U, {'Frame': .8, 'MoneyLeaf': 1.0, 'StairLeaf': .92, 'Lever': 1.2, 'StairLever': 1.2, 'PushBar': 1.1}, writer, margin=.002)
