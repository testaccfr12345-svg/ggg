# Set Front: white shop front (the blue name comes through the white), frame of the name wall; the sheets of plastic. python front.py uv|C|N|R|write
from surfs5 import *
U = {}
surf('white', col=(208, 207, 198), rough=.62, photo='worn_plaster_wall', pmix=.35, psat=0, tile=6, hd=.012, wear=.9, wearcol=BLUE, scr=.12, scrcol=(150, 152, 150), rust=0, grime=.75, grimecol=(84, 78, 68), drip=.42, foot=1.1, footcol=(92, 86, 74), dust=.3, big=.05, round=.03, blister=None)
surf('whitew', 'white', photo='wood_cabinet_worn_long', gdir='v', pmix=.30, tile=3, hd=.01)
surf('stonef', col=(120, 118, 112), rough=.75, photo='concrete_wall_006', pmix=.6, psat=.2, tile=5, hd=.02, grime=.6, foot=.4, wear=.4, wearcol=(150, 148, 140))
surf('washed', col=(130, 132, 130), rough=.12, grime=.5, grimecol=(60, 56, 48), drip=.25, dust=0, round=0, fine=.0003, foot=0)
surf('plasterf', col=(176, 170, 154), rough=.8, photo='rough_plaster_broken', pmix=.6, psat=.1, tile=5, hd=.03, grime=.7, grimecol=(74, 66, 54), drip=.4, dust=.4, wear=.6, wearcol=(140, 132, 118), foot=.6)
WX0, WX1, WY0, WY1 = -8.65, 3.05, 2.75, 9.45; DX0, DX1, DY1 = 3.95, 8.55, 8.35


@unit(U, 'Front', cull=False, dens=lambda c, n: (1.35 if c[1] > 10 and n[2] > .6 else .9 if n[2] > .6 else .55))
def _(s):
    # stone foot, end pillars, pillar between window and door
    s.box((-2.85, .14, .62), (13.2, .28, 1.24), 'stonef', .04, skip='zy'); s.box((6.25, .10, .75), (4.6, .20, 1.5), 'stonef', .04, skip='zy')
    for x, w in ((-9.28, 1.1), (3.5, .9), (9.28, 1.1)):
        s.box((x, 5.1, .48), (w, 9.7, .96), 'whitew@y', .03, skip='zyY'); s.box((x, .70, .52), (w + .16, 1.1, 1.12), 'whitew', .04, skip='z' + 'y'); s.box((x, 1.30, .52), (w + .06, .12, 1.06), 'whitew', .03, skip='z'); s.box((x, 9.55, .54), (w + .14, .16, 1.10), 'whitew', .03, skip='z'); s.box((x, 9.83, .56), (w + .28, .36, 1.16), 'whitew', .06, skip='z')
        s.box((x, 5.4, .985), (w - .46, 6.4, .05), 'whitew@y', .02, skip='z')
    # wall under the window with three panels, sill
    s.box((-2.8, 1.40, .42), (11.8, 2.3, .84), 'whitew', .02, skip='zyxXY')
    for i in range(3):
        cx = -2.8 + (i - 1) * 3.86; O, I = rrect(3.5, 1.72, 0, 1, cx, 1.42), rrect(3.2, 1.42, 0, 1, cx, 1.42); s.loft([(O, .84), (O, .93), (inset(O, .06), .96), (I, .93), (I, .85)], 'whitew'); s.prism(rrect(2.7, .94, 0, 1, cx, 1.42), .83, .90, 'whitew', bev=.05, caps='top')
    s.box((-2.8, 2.64, .54), (11.75, .22, 1.16), 'whitew', .04, skip='z')
    # window frame
    s.box((-2.8, 9.55, .50), (11.75, .30, .72), 'whitew', .03, skip='z')
    for x in (WX0 - .02, WX1 + .02): s.box((x, 6.1, .50), (.22, 6.9, .60), 'whitew@y', .03, skip='zyY')
    for x in (-4.75, -.85): s.box((x, 6.1, .52), (.20, 6.9, .50), 'whitew@y', .03, skip='yY')
    s.box((-2.8, 8.0, .53), (11.6, .16, .42), 'whitew', .03, skip='xX')
    # door case, light over the door
    s.box((0, 9.83, .25), (18.2, .40, .5), 'whitew', skip='zyYxX')
    for x, q in ((DX0 + .04, 1), (DX1 + .05, -1)): s.box((x, 4.7, .50), (.34, 9.4, .72), 'whitew@y', .03, skip='zyY'); s.box((x + q * .22, 4.3, .19), (.22, 8.3, .14), 'whitew@y', .02, skip='yY')
    s.box((6.25, DY1 + .14, .50), (4.5, .24, .64), 'whitew', .03, skip='zxX'); s.box((6.25, DY1 - .06, .19), (4.4, .20, .14), 'whitew', .02, skip='xX'); s.box((6.25, 9.62, .50), (4.6, .26, .72), 'whitew', .03, skip='z'); s.box((6.25, 9.0, .48), (.10, 1.1, .20), 'whitew', .01, skip='yY')
    # board with the name, cornice, ends
    s.box((0, 11.1, .50), (19.7, 2.4, 1.0), 'whitew', .03, skip='zY'); O, I = rrect(18.8, 2.05, 0, 1, 0, 11.1), rrect(18.5, 1.75, 0, 1, 0, 11.1); s.loft([(O, 1.0), (O, 1.08), (inset(O, .05), 1.10), (I, 1.06), (I, 1.0)], 'whitew')
    cor = [(0, 12.3), (1.04, 12.3), (1.10, 12.42), (1.20, 12.46), (1.40, 12.66), (1.52, 12.70), (1.56, 12.82), (1.56, 12.92), (0, 13.02)]; s.prism(cor, -9.95, 9.95, 'whitew', plane='zy')
    for x in (-9.62, 9.62): s.prism([(0, 10.0), (1.0, 10.0), (1.22, 10.25), (1.26, 11.2), (1.42, 11.9), (1.42, 12.3), (0, 12.3)], x - .30, x + .30, 'whitew', plane='zy', bev=.03)
    for i in range(24): s.box((-9.2 + i * .8, 12.38, 1.16), (.22, .16, .16), 'whitew', .02, skip='zY')
    # a rail of an awning that is gone, two hooks, a cable that goes nowhere
    s.cyl((-2.8, 9.78, .98), .05, 11.4, 'pcast', 'x', 6, caps='none'); [s.box((x, 9.78, .92), (.10, .22, .16), 'pcast', .01, skip='z') for x in (-8.3, -2.8, 2.7)]
    s.decal('ghost', (0, 11.1, 1.0), (16.6, 1.62), only=['whitew'], depth=.03)


@unit(U, 'Glass', cull=False, dens=lambda c, n: .62)
def _(s):
    s.box(((WX0 + WX1) / 2, 6.1, .44), (WX1 - WX0, 6.75, .06), 'washed', skip='xXyY'); s.box((6.25, 9.0, .44), (4.4, 1.2, .06), 'washed', skip='xXyY')
    for x in (-6.7, -2.8, 1.1): s.decal('whitewash', (x, 6.1, .47), (6.9, 4.77), only=['washed'], depth=.02, k=1, rot=90 if x != -2.8 else 270)
    s.decal('whitewash', (6.25, 9.0, .47), (4.4, 3.0), only=['washed'], depth=.02)


@unit(U, 'Door', cull=False, dens=lambda c, n: 1.0 if n[2] > .6 else .45)
def _(s):
    x0, x1, y0, y1, z0, z1 = DX0 + .23, DX1 - .14, .22, DY1 + .01, .28, .50; cx, cy, w, h = (x0 + x1) / 2, (y0 + y1) / 2, x1 - x0, y1 - y0
    O = rrect(w, h, 0, 1, cx, cy); G = rrect(w - 1.3, 3.7, 0, 1, cx, y1 - .62 - 1.85); s.loft([(O, z0), (O, z1)], 'whitew@y')
    for z, b in ((z1, False), (z0, True)):       # frame round the glass and the panel below: four boards
        a = [(cx, y1 - .31, w, .62), (cx - w / 2 + .325, cy - .31, .65, h - .62), (cx + w / 2 - .325, cy - .31, .65, h - .62), (cx, (y0 + y1 - .62 - 3.7) / 2, w - 1.3, y1 - .62 - 3.7 - y0)]
        for q in a: P1 = rrect(q[2], q[3], 0, 1, q[0], q[1]); s._plane([(x, y, z) for x, y in P1], [(0, 1, 2, 3)[::-1] if b else (0, 1, 2, 3)], 'whitew@y' if q[3] > q[2] else 'whitew', (0, 0, 0), None, 'xy')
    s.loft([(G, z1), (G, z0)], 'whitew'); s.prism(rrect(w - 1.5, 1.9, 0, 1, cx, 1.95), z1 - .01, z1 + .06, 'whitew', bev=.05, caps='top'); s.prism(rrect(w - 1.5, 1.9, 0, 1, cx, 1.95), z0 - .05, z0 + .01, 'whitew', bev=.04, caps='foot')
    s.box((cx, y1 - .62 - 1.85, .39), (w - 1.3, 3.7, .05), 'washed', skip='xXyY'); s.decal('whitewash', (cx, y1 - 2.47, .415), (5.0, 3.8), only=['washed'], depth=.02, rot=90); s.decal('whitewash', (cx, y1 - 2.47, .365), (5.0, 3.8), face='-z', only=['washed'], depth=.02, rot=90)
    s.box((cx, 3.42, z1 + .02), (.95, .17, .04), 'brass5', .015, skip='z'); s.box((cx, 3.42, z1 + .045), (.70, .05, .01), 'hole5', skip='z')
    X = x1 - .32
    for z, k in ((z1, 1), (z0, -1)): s.box((X, 3.6, z + k * .025), (.20, .72, .05), 'brass5', .015); s.lathe((X, 3.72, z), [(.05, 0), (.04, .12), (.11, .16), (.13, .22), (.09, .29), (0, .30)], 'brass5', 10, rot=RX(90 * k)); s.cyl((X, 3.40, z + k * .053), .025, .01, 'hole5', 'z', 6, caps='top' if k > 0 else 'foot')
    for y in (1.2, 4.4, 7.5): s.cyl((x0 - .02, y, z1), .05, .42, 'steel5', n=6)


@unit(U, 'NameFrame', dens=lambda c, n: .6)
def _(s):
    W, H = 12.0, 4.5; O, I = rrect(W + .7, H + .7, .02, 1, 0, H / 2 + .35), rrect(W - .06, H - .06, .02, 1, 0, H / 2 + .35); s.loft([(O, 0), (O, .20), (inset(O, .08), .27), (inset(O, .20), .27), (inset(O, .26), .20), (I, .16), (I, .05)], 'plasterf')
    s.box((0, -.09, .22), (W + 1.1, .20, .44), 'stonef', .04, skip='z')


def sheet(name, u0, u1, seed, W=8.0, H=12.0, nu=26, nv=12, mid=0):
    """hanging plastic: a flat picture on a mesh with folds, seen from both sides"""
    v = []; uv = []; f = []; r = random.Random(seed); a = [r.uniform(0, 6) for _ in range(4)]; n = max(4, round(nu * (u1 - u0)))
    def pt(u, t):      # t = 0 above
        k = .25 + .75 * min(1, t * 2.2); z = k * (.20 * math.sin(u * 23 + a[0] + t * .8) + .11 * math.sin(u * 41 + a[1] - t * 1.4) + .10 * math.sin(u * 7 + a[2] + t * 2)); x = (u - .5) * W * (1 - .035 * math.sin(math.pi * min(1, t * 1.2))) + .05 * math.sin(u * 30 + a[3]) * k; y = -.03 - H * t + .10 * math.sin(u * 9 + a[1]) * max(0, t - .9) * 10
        return (x - mid, y, z)
    for j in range(nv + 1):
        for i in range(n + 1): u = u0 + (u1 - u0) * i / n; v.append(pt(u, j / nv)); uv.append((u, 1 - j / nv))
    f = [(j * (n + 1) + i, (j + 1) * (n + 1) + i, (j + 1) * (n + 1) + i + 1, j * (n + 1) + i + 1) for j in range(nv) for i in range(n)]
    o = body(name, v, f, uv=[[uv[i] for i in q] for q in f]); return o


def writer(o):
    S = {'set': 'Front'}; PL = {'set': 'Plastic', 'alpha': True}; I = Matrix.Identity(4)
    write('ShopFrontWhite', {'Front': (o['Front'], S), 'Glass': (o['Glass'], S), 'Door': (o['Door'], S)}, colliders=[((-3.4, 6.5, .45), (13.2, 13, .9)), ((9.28, 6.5, .45), (1.1, 13, .9)), ((6.25, 10.9, .45), (4.6, 4.4, .9))], hinges=[{'mesh': 'Door', 'at': (DX0 + .21, 0, .50), 'axis': [0, 1, 0], 'open': -95, 'note': 'opens to the street, hinge on the left; make it 95 to open to the inside', 'collider': (((DX0 + DX1) / 2, 4.3, .39), (4.3, 8.1, .3))}], attrs={'Kind': 'wood'}, pivot='middle of the foot, back at the wall (+z = street)', note='the closed print shop: windows rubbed white from the inside, the blue name comes through the white of the board. Way in 4.2 x 8.1. Behind the glass nothing is seen: no room needed')
    p = {}
    for n, z in (('Painted', .075), ('Half', .062), ('Readable', .05)):
        W, H = 12.0, 4.5; q = body(n, [(-W / 2, .35, z), (W / 2, .35, z), (W / 2, .35 + H, z), (-W / 2, .35 + H, z)], [(0, 1, 2, 3)], uv=[[(0, 0), (1, 0), (1, 1), (0, 1)]]); p[n] = (q, {'set': 'Name' + n})
    write('NameWall', {'Frame': (o['NameFrame'], S), **p}, attrs={'Kind': 'stone'}, colliders=[((0, 2.6, .1), (12.7, 5.2, .2))], pivot='foot, at the wall (+z = away from the wall)', note='three states of the same wall: show one, hide two. Painted -> Half -> Readable while he wipes; soft change = tween Transparency of the upper one. Hang the foot 1.5 to 2 above the ground: letters are 1.0 high at y + 2.7, light from above left')
    def batten(w, cords=False):
        s = Shape(); LIB.setdefault('_b', {}); s.box((0, .05, 0), (w + .3, .16, .12), 'x'); [s.tube([(x, .12, 0), (x * .98, 3.0, .02), (x * .98, 6.6, 0)], .03, 'x', 5, caps=False) for x in ((-w / 2 + .5, w / 2 - .5) if cords else ())]; return s
    surf('x', col=(118, 96, 70)); WD = {'color': [112, 92, 68], 'material': 'Wood'}; RO = {'color': [150, 140, 118], 'material': 'Fabric'}
    b = batten(8).obj('Batten', cull=False); c = Shape(); [c.tube([(x, .10, 0), (x, 3.0, .03), (x, 6.6, 0)], .03, 'x', 5, caps=False) for x in (-3.2, 3.2)]; cc = c.obj('Cords', cull=False); K = {'attrs': {'Kind': 'cloth', 'DoubleSided': True}, 'shadow': False}
    write('PlasticSheet', {'Sheet': (sheet('Sheet', 0, 1, 1), PL), 'Batten': (b, WD), 'Cords': (cc, RO)}, pivot='middle of the wooden bar, upper edge of the plastic', note='12 long: hang the bar 12.3 above the floor; Cords go 6.6 up to a beam (leave them away under a low ceiling). You see men behind it as shadows. No collider: give it one that bullets go through if he shall not walk through', **K)
    b = batten(8).obj('Batten', cull=False); c = Shape(); [c.tube([(x, .10, 0), (x, 3.0, .03), (x, 6.6, 0)], .03, 'x', 5, caps=False) for x in (-3.2, 3.2)]; cc = c.obj('Cords', cull=False)
    write('PlasticSlit', {'Left': (sheet('Left', 0, .50, 5), PL), 'Right': (sheet('Right', .54, 1, 9), PL), 'Batten': (b, WD), 'Cords': (cc, RO)}, pivot='middle of the wooden bar, upper edge of the plastic', hinges=[{'mesh': 'Left', 'at': (-3.9, 0, 0), 'axis': [0, 1, 0], 'swing': 14, 'note': 'pushed aside when somebody goes through, then slowly back'}, {'mesh': 'Right', 'at': (3.9, 0, 0), 'axis': [0, 1, 0], 'swing': 14}], note='with a slit in the middle to walk through', **K)
    # thrown over a pile of paper
    reset2 = [bpy.data.objects.remove(q) for q in list(bpy.data.objects) if q.name.startswith('_')]
    h = Shape(); surf('h', col=(100, 100, 100)); h.box((0, 1.6, 0), (3.7, 3.2, 2.8), 'h', .12); h.box((-.6, 3.36, .2), (1.4, .4, 1.6), 'h', .1); ho = h.obj('hard', cull=False); bpy.ops.mesh.primitive_plane_add(size=30); g = bpy.context.object; A, n = 9.6, 64
    v = [((i / n - .5) * A, 3.75 + .03 * math.sin(i * .6) * math.sin(j * .4), (j / n - .5) * A * .92) for j in range(n + 1) for i in range(n + 1)]; w = n + 1; f = [(j * w + i, (j + 1) * w + i, (j + 1) * w + i + 1, j * w + i + 1) for j in range(n) for i in range(n)]; uvv = [(i / n, 1 - j / n * .96 - .02) for j in range(n + 1) for i in range(n + 1)]
    q = cloth(body('cover', v, f, uv=[[uvv[i] for i in e] for e in f]), [ho, g], frames=60, mass=.2, tension=14, bending=.4, gap=.05, friction=10, damping=5); lo = lowof(q, 'Sheet', 1100, 80); [bpy.data.objects.remove(z) for z in (ho, g)]
    write('PlasticCover', {'Sheet': (lo, PL)}, colliders=[((0, 1.75, 0), (3.9, 3.5, 3.0))], tags=['cover'], pivot='middle of the foot', note='painters\' plastic over something 3.7 x 3.2 x 2.8 (PaperPallet stands under it, put it there: you see it through). Low cover', **K)


if __name__ == '__main__': steps('Front', U, {}, writer, margin=.003)
