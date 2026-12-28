# Set Goods (1024): folding table, counter of the laundry, clothes on a rail, cardboard boxes. python goods.py uv|C|N|R|write
from surfs import *
surf('hdpe', col=(150, 148, 140), rough=.55, big=.08, speck=.10, scr=.8, scrcol=(110, 106, 98), grime=.7, grimecol=(54, 46, 36), drip=0, dust=.2, round=.03, wear=.2, wearcol=(178, 176, 168))
surf('legs', col=(70, 74, 76), rough=.42, wear=.5, wearcol=(130, 128, 120), scr=.4, rust=.18, grime=.5, foot=.3)
surf('laminate', col=(150, 122, 86), rough=.46, photo='plywood', pmix=.55, psat=.3, tile=3.6, hd=.001, wear=.5, wearcol=(116, 94, 68), scr=.6, scrcol=(178, 154, 118), grime=.7, grimecol=(44, 34, 24), drip=.15, dust=.2, round=.012, tone=.08)
surf('formica', col=(126, 128, 118), rough=.36, speck=.12, big=.08, scr=.9, scrcol=(158, 158, 146), wear=.6, wearcol=(92, 74, 54), grime=.6, grimecol=(50, 42, 32), drip=0, dust=.25, round=.015)
surf('chip', col=(118, 92, 62), rough=.8, speck=.3, grime=.6, drip=0, dust=.4)
surf('white', col=(186, 186, 178), rough=.4, grime=.3, drip=0)
surf('shirt', col=(176, 176, 168), rough=.85, photo='cotton_jersey', pmix=.5, psat=0, tile=.9, hd=.0015, prough=0, wrinkle=.020, wrs=2.4, grime=.35, drip=0, round=.02, big=.10, ao=.65)
surf('shirtblue', 'shirt', col=(84, 104, 124), wrs=2.0); surf('jacket', 'shirt', col=(46, 48, 54), photo='poly_wool_herringbone', pmix=.7, wrinkle=.014, wrs=1.6); surf('coat', 'shirt', col=(92, 74, 54), photo='poly_wool_herringbone', pmix=.7, wrinkle=.014, wrs=1.4)
surf('lining', col=(30, 30, 33), rough=.6, grime=.3, drip=0)
surf('railc', col=(150, 153, 154), rough=.2, chrome=.6, wear=.25, wearcol=(110, 92, 70), rust=.12, scr=.3, scrcol=(190, 192, 192), grime=.5, drip=0, fine=.0005)
surf('carton', col=(158, 126, 88), rough=.8, photo='rough_linen', pmix=.12, psat=0, tile=.9, hd=.0006, prough=0, big=.12, wear=.7, wearcol=(188, 164, 128), scr=.5, scrcol=(184, 160, 124), grime=.7, grimecol=(60, 44, 28), foot=.35, footcol=(76, 60, 44), drip=.12, round=.02, speck=.05, tone=.07)
surf('cartonflat', 'carton', foot=0, grime=.5)
surf('cartin', 'carton', col=(136, 108, 76), wear=.2)
surf('gumtape', col=(176, 142, 90), rough=.35, wrinkle=.003, wrs=7, grime=.4, drip=0, round=.004)
U = {}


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


# ---------------------------------------------------------------- clothes: hang on the hook at 0, shoulders along z, 2.7 long
def garment(s, mat, long=2.55, wide=.70, seed=0, open_=False, sleeve=1.55):
    r = random.Random(seed); n = 12
    def ring(y, w, d, wob): return [(d * math.sin(tau * i / n) + wob * r.uniform(-1, 1), y + (r.uniform(-.03, .03) if wob else 0), w * math.cos(tau * i / n)) for i in range(n)]
    L = [(-.30, .15, .07, 0), (-.40, .34, .10, .005), (-.56, .92 * wide, .13, .008), (-.95, .88 * wide, .17, .02), (-1.6, .84 * wide, .15, .03), (-long, .92 * wide, .13, .05)]; rs = [ring(*q) for q in L]; v = [p for q in rs for p in q]
    s.add(v, [(k * n + i, k * n + (i + 1) % n, (k + 1) * n + (i + 1) % n, (k + 1) * n + i) for k in range(len(L) - 1) for i in range(n)], mat); s.n -= 1
    s.add(rs[0], [tuple(range(n))], 'lining'); s.add(rs[-1], [tuple(range(n))[::-1]], 'lining')
    for sg in (-1, 1): s.tube([(0, -.54, sg * wide * .84), (.02, -.72, sg * (wide * .97)), (.03 * r.uniform(-1, 1), -1.2, sg * (wide * 1.05)), (.04 * r.uniform(-1, 1), -sleeve - .4, sg * (wide * .98))], [.12, .14, .125, .105], mat, 7, caps=True)
    s.tube([(0, .02, .05), (0, .07, 0), (0, .02, -.05), (0, -.10, 0), (0, -.26, 0)], .014, 'railc', 4, caps=False); s.tube([(0, -.38, -.40), (0, -.24, 0), (0, -.38, .40)], .02, 'railc', 4, caps=False)


for i, (m, a, b, c) in enumerate((('shirt', 2.45, .70, 1.5), ('shirtblue', 2.5, .72, 1.55), ('jacket', 2.45, .76, 1.6), ('coat', 3.5, .78, 1.7), ('shirt', 2.5, .68, 1.5))): unit(U, f'Wear{i}', cull=False, angle=70)(lambda s, m=m, a=a, b=b, c=c, i=i: garment(s, m, a, b, i + 2, sleeve=c))


@unit(U, 'Rail', floor=True)
def _(s):   # 5.2 long, bar at y 5.72
    for x in (-2.55, 2.55):
        s.tube([(x, .34, 0), (x, 5.72, 0)], .055, 'railc', 8); s.tube([(x, .34, -.85), (x, .34, .85)], .055, 'railc', 7); s.cyl((x, 2.9, 0), .085, .16, 'black', 'y', 8, bev=.01)
        for z in (-.78, .78): s.cyl((x, .13, z), .13, .07, 'rubber', 'x', 10); s.box((x, .25, z), (.12, .12, .10), 'railc', .01)
    s.cyl((0, 5.72, 0), .05, 5.3, 'railc', 'x', 8); s.cyl((0, .34, 0), .045, 5.05, 'railc', 'x', 7, caps='none'); [s.cyl((x, 5.72, 0), .075, .08, 'black', 'x', 8) for x in (-2.63, 2.63)]


# ---------------------------------------------------------------- cardboard: a 1.7 x 1.3 x 1.4 shut, b 1.3 x 1.0 x 1.1 shut, c 2.1 x 0.9 x 1.5 shut, open one 1.7 x 1.25 x 1.35
def carton(s, w, h, d, mark, seed, tape=True):
    r = random.Random(seed); b = .02
    s.box((0, h / 2, 0), (w, h, d), 'carton', .018, taper=(1 - r.uniform(0, .015), 1 - r.uniform(0, .015)), skip='y')
    if tape: s.box((r.uniform(-.02, .02), h + .001, 0), (w + .006, .006, .17), 'gumtape', skip='yxX', rot=RY(r.uniform(-1.5, 1.5))); [s.box((x * (w / 2 + .001), h - .14, 0), (.006, .30, .17), 'gumtape', skip='Xx'[(x + 1) // 2] + 'y') for x in (-1, 1)]
    if mark: s.decal('mark_' + mark, (r.uniform(-.1, .1), h * .55, d / 2), (w * .72, w * .72 * .3125), '+z', rot=r.uniform(-3, 3), only=['carton'], depth=.05)
    s.decal('mark_up', (-w / 2, h * .62, 0), (.40, .19), '-x', only=['carton'], depth=.05); s.decal('mark_up', (w * .30, h * .30, -d / 2), (.40, .19), '-z', only=['carton'], depth=.05)


unit(U, 'BoxA', cull=False)(lambda s: carton(s, 1.7, 1.3, 1.4, 'hangers', 1)); unit(U, 'BoxB', cull=False)(lambda s: carton(s, 1.3, 1.0, 1.1, 'fri', 2)); unit(U, 'BoxC', cull=False)(lambda s: carton(s, 2.1, .9, 1.5, 'sheets', 3))


@unit(U, 'BoxO', floor=True)
def _(s):   # open, flaps hang out
    w, h, d, t = 1.7, 1.25, 1.35, .03
    for x in (-1, 1): s.box((x * (w / 2 - t / 2), h / 2, 0), (t, h, d), 'carton', skip='yY')
    for z in (-1, 1): s.box((0, h / 2, z * (d / 2 - t / 2)), (w - 2 * t, h, t), 'carton', skip='yYxX')
    s.box((0, .03, 0), (w - 2 * t, .02, d - 2 * t), 'cartin', skip='yxXzZ')
    for x, a in ((-1, 62), (1, 48)): s.box((x * (w / 2 + .30 * math.cos(math.radians(90 - a))), h + .30 * math.cos(math.radians(a)), 0), (t, .62, d - .02), 'carton', .006, RZ(-x * a))
    for z, a in ((-1, 25), (1, 118)): s.box((0, h + .32 * math.cos(math.radians(a)), z * (d / 2 + .32 * math.sin(math.radians(a)))), (w - .02, .66, t), 'carton', .006, RX(z * a))
    s.decal('mark_towels', (0, .62, d / 2), (1.2, .375), '+z', only=['carton'], depth=.04)


@unit(U, 'Flat', cull=False)
def _(s): s.box((0, 0, 0), (3.0, 2.5, .07), 'cartonflat', .01); s.box((-.55, 0, 0), (.02, 2.52, .075), 'cartin', skip='yYxX'); s.decal('mark_up', (.6, .5, .035), (.44, .21), '+z', only=['cartonflat'], depth=.05)


FILM = {'color': [200, 208, 210], 'transparency': .78, 'material': 'Glass'}


def film(items):
    """thin plastic over some clothes, one mesh, no picture"""
    s = Shape(); LIB['_film'] = {}
    for x, a in items:
        n = 10; R = RY(a); L = [(-.22, .06, .06), (-.42, .56, .18), (-.70, .82, .23), (-1.8, .84, .22), (-3.0, .88, .24)]; v = []
        for y, w, d in L: v += [Vector((x, 5.72, 0)) + R @ Vector((d * math.sin(tau * i / n), y, w * math.cos(tau * i / n))) for i in range(n)]
        s.add(v, [(k * n + i, k * n + (i + 1) % n, (k + 1) * n + (i + 1) % n, (k + 1) * n + i) for k in range(4) for i in range(n)], '_film')
    me = bpy.data.meshes.new('film'); me.from_pydata([P(*p) for p in s.v], [], s.f); o = bpy.data.objects.new('film', me); bpy.context.scene.collection.objects.link(o); [setattr(p, 'use_smooth', True) for p in me.polygons]; return o


def writer(o):
    S = {'set': 'Goods'}; go = sys.argv[2:]; want = lambda n: not go or n in go; cp = lambda items, n: copies([(o[k], M) for k, M in items], n); r = random.Random(6)
    if want('FoldingTable'):
        write('FoldingTable', {'Table': (tidy(cp([('Table', place()), ('TableLeg', place(-2.35, 0, 0)), ('TableLeg', place(2.35, 0, 0, 180))], 'ft'), rays=30), S)}, colliders=[((0, 2.38, 0), (6, .14, 2.5)), ((-2.35, 1.15, 0), (.15, 2.3, 2.1)), ((2.35, 1.15, 0), (.15, 2.3, 2.1))], tags=['Prop'], note='top at y 2.45')
    if want('LaundryCounter'):
        write('LaundryCounter', {'Counter': (cp([('CounterDesk', place())], 'lc'), S)}, colliders=[((0, 1.78, 0), (7.1, 3.55, 2.2))], tags=['cover'], note='shop side = +z with the card NO CHANGE; shelves behind (y 0.35, 1.39, 2.42)')
    if want('CoatRail'):
        X = [-2.15, -1.78, -1.38, -.72, -.36, .02, .62, 1.02, 1.36, 1.98]; K = (1, 0, 2, 3, 1, 4, 2, 0, 3, 1); A = [r.uniform(-9, 9) for _ in X]; it = [(o_, M) for o_, M in [('Rail', place())]] + [(f'Wear{k}', place(x, 5.76, 0, a)) for x, k, a in zip(X, K, A)]
        write('CoatRail', {'Rail': (cp(it[:1], 'cr1'), S), 'Clothes': (cp(it[1:], 'cr2'), S), 'Film': (film([(X[i], A[i]) for i in (1, 5, 7)]), FILM)}, colliders=[((0, 3.0, 0), (5.3, 6.0, 1.9))], tags=['Prop'], attrs={'Kind': 'cloth'}, note='ten pieces on hangers, three in plastic. Hides a man who stands behind it, stops no bullet')
        write('CoatRailEmpty', {'Rail': (cp([('Rail', place())], 'cr3'), S)}, colliders=[((0, 3.0, 0), (5.3, 6.0, .3))], tags=['Prop'])
    if want('BoxStack'):
        it = [('BoxC', place(-.75, 0, .05, 4)), ('BoxA', place(1.18, 0, .10, -6)), ('BoxA', place(-.62, .90, .02, 186)), ('BoxB', place(.95, 1.30, .06, 12)), ('BoxC', place(-.15, 2.31, -.05, -5))]
        write('BoxStack', {'Boxes': (tidy(cp(it, 'bs'), rays=24), S)}, colliders=[((-.6, 1.6, .03), (2.3, 3.2, 1.5)), ((1.15, 1.15, .08), (1.7, 2.3, 1.4))], tags=['cover'], attrs={'Kind': 'cardboard'})
    if want('BoxShut'): write('BoxShut', {'Box': (cp([('BoxB', place())], 'bb'), S)}, colliders=[((0, .5, 0), (1.3, 1, 1.1))], tags=['Prop'], attrs={'Kind': 'cardboard'}, note='pen on it: FRI 2/3')
    if want('BoxOpen'): write('BoxOpen', {'Box': (cp([('BoxO', place())], 'bo'), S)}, colliders=[((0, .62, 0), (1.7, 1.25, 1.35))], tags=['Prop'], attrs={'Kind': 'cardboard'}, note='open, empty inside: 1.6 x 1.2 x 1.25, CashHeap at scale 0.7 fits')
    if want('BoxFlats'): write('BoxFlats', {'Boxes': (cp([('Flat', place(.05 * (i % 2) - .02, 1.25 * math.cos(math.radians(9 + i)) + .02, .16 + i * .085 + .20, 0, RX(-9 - i) @ RZ((-1) ** i * 1.2))) for i in range(5)], 'bf'), S)}, colliders=[((0, 1.25, .35), (3.0, 2.5, .8))], pivot='foot at the wall (z 0), leans on it', tags=['Prop'], attrs={'Kind': 'cardboard'})


if __name__ == '__main__':
    WT = {'Table': .9, 'TableLeg': .75, 'CounterDesk': .95, 'Rail': .75, 'Wear0': .8, 'Wear1': .8, 'Wear2': .8, 'Wear3': .75, 'Wear4': .8, 'Flat': .6, 'BoxC': .9}
    steps('Goods', U, WT, writer, spp=7, margin=.002)
