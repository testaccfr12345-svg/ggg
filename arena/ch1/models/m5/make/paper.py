# Set Paper: envelopes, name cards, reams, rolls, calendars, card of the pistol case, prints. python paper.py uv|C|N|R|write
from surfs5 import *
U = {}
surf('env', 'paper5', col=(214, 200, 164), grime=.25)
surf('kraft', col=(134, 117, 96), rough=.75, photo='rough_linen', pmix=.18, psat=0, tile=.8, hd=.0006, prough=0, grime=.5, big=.10, drip=.05, dust=.3, round=.01, wear=.0, wearcol=(188, 160, 120))
surf('band', col=(70, 96, 136), rough=.7, grime=.3, drip=0, round=0); surf('tinedge', 'steel5', rust=.2); surf('white5', 'paper5', col=(226, 221, 208))
SW, SH, NX, NY = 1.16, 1.06, 7, 5; SX0 = -NX * SW / 2; SY0 = .70     # field of the shelf (also used by wood.py)
CARD = (.78, .30)


@unit(U, 'EnvA', dens=lambda c, n: 1.5 if abs(n[2]) > .5 else .6)
def _(s): s.box((0, .31, 0), (.98, .62, .045), 'env'); s.decal('envfront', (0, .31, .022), (.98, .62), only=['env'], depth=.01); s.decal('envback', (0, .31, -.022), (.98, .62), face='-z', only=['env'], depth=.01)


@unit(U, 'EnvFat', dens=lambda c, n: 1.0 if abs(n[2]) > .5 else .6)
def _(s):
    s.box((0, .31, 0), (.98, .62, .11), 'env'); s.decal('envfront', (0, .31, .055), (.98, .62), only=['env'], depth=.03); s.decal('envback', (0, .31, -.055), (.98, .62), face='-z', only=['env'], depth=.03)


@unit(U, 'EnvPack', dens=lambda c, n: 1.0)
def _(s):
    for i in range(4): s.box((.012 * (-1) ** i, .035 + i * .066, .01 * (i % 3)), (.97, .062, .62), 'env', skip='' if i == 0 else 'y')
    s.box((.1, .135, 0), (.13, .29, .665), 'band', .0); s.decal('envback', (0, .264, 0), (.98, .62), face='+y', only=['env'], depth=.02)


@unit(U, 'Cards', cull=False, dens=lambda c, n: 2.2)
def _(s):
    for j in range(NY):
        for i in range(NX): quad(s, (SX0 + SW * (i + .5), SY0 + SH * (NY - 1 - j), 0), *CARD, 'white5')
    s.decal('cards', (0, SY0 + SH * (NY - 1) / 2, 0), (NX * SW, NY * SH), only=['white5'], depth=.02)


@unit(U, 'GunCard', cull=False, dens=lambda c, n: 1.8)
def _(s): s.box((.02, .128, .50), (.66, .014, .40), 'white5', rot=RY(7), skip='y'); s.decal('guncard', (.02, .135, .50), (.66, .40), face='+y', rot=7, only=['white5'], depth=.02)


@unit(U, 'Ream', floor=True, dens=lambda c, n: 1.0)
def _(s): s.box((0, .16, 0), (1.12, .32, 1.52), 'kraft', .02); s.decal('reamlabel', (0, .16, .76), (.50, .30), only=['kraft'], depth=.03); s.decal('reamlabel', (0, .32, .1), (.72, .43), face='+y', only=['kraft'], depth=.02)


@unit(U, 'ReamOpen', floor=True, dens=lambda c, n: 1.0)
def _(s):
    s.box((0, .12, 0), (1.08, .24, 1.48), 'paperside', skip='Y'); quad(s, (0, .24, 0), 1.08, 1.48, 'white5', '+y')
    s.box((0, .165, .30), (1.12, .33, .92), 'kraft', .015, skip='yz'); s.grid(lambda u, v: (-.56 + 1.12 * u, .33 + .20 * v ** 1.5 + .03 * math.sin(u * 11) * v, -.16 - .30 * v), 6, 3, 'kraft', back=True)


@unit(U, 'Stack', floor=True, dens=lambda c, n: 1.0 if n[1] > .5 else .5)
def _(s):
    y = 0; r = random.Random(6); n = 7
    for i in range(n):
        h = (.52, .30, .44, .36, .50, .26, .34)[i]; s.box((r.uniform(-.05, .05), y + h / 2, r.uniform(-.05, .05)), (3.7, h, 2.8), 'paperside', rot=RY(r.uniform(-1.4, 1.4)), skip='y' if i == 0 else ''); y += h
    s.box((.3, y + .006, -.1), (3.5, .012, 2.6), 'white5', rot=RY(5), skip='y'); s.decal('sheetprint', (.3, y + .012, -.1), (3.3, 2.5), face='+y', rot=5, only=['white5'], depth=.02)
    for x in (-1.0, 1.0): s.box((x, y / 2 + .015, 0), (.16, y + .03, 2.98), 'band', .0)


@unit(U, 'Roll', dens=lambda c, n: .9 if abs(n[0]) > .7 else .7)
def _(s):
    R = 1.1; s.lathe((0, R, 0), [(.26, -1.66), (R - .03, -1.66), (R, -1.62), (R, 1.62), (R - .03, 1.66), (.26, 1.66)], 'kraft', 24, axis='x'); s.lathe((0, R, 0), [(0, -1.30), (.26, -1.30), (.26, -1.66)][::1], 'hole5', 12, axis='x', flip=True); s.lathe((0, R, 0), [(.26, 1.66), (.26, 1.30), (0, 1.30)][::1], 'hole5', 12, axis='x', flip=True)
    s.decal('rollend', (1.66, R, 0), (2.12, 2.12), face='+x', only=['kraft'], depth=.03); s.decal('rollend', (-1.66, R, 0), (2.12, 2.12), face='-x', only=['kraft'], depth=.03)
    s.box((.2, R + R * .70, R * .72), (.9, .012, .5), 'white5', rot=RX(45), skip='y'); s.decal('rolltag', (.2, R + R * .71, R * .73), (.86, .48), face='+z', normal=(0, .707, .707), only=['white5'], depth=.06)


def page(s, pic, w=1.26, h=1.80):
    s.grid(lambda u, v: ((u - .5) * w, (v - .5) * h - .05, .016 + .05 * max(0, .45 - v) ** 1.4 * (.4 + 1.2 * u)), 4, 5, 'white5'); s.box((0, h / 2 - .04, .03), (w + .05, .09, .05), 'tinedge', .01, skip='z'); s.cyl((0, h / 2 + .07, .03), .025, .07, 'steel5', 'z', 6); s.tube([(-.10, h / 2, .02), (0, h / 2 + .06, .03), (.10, h / 2, .02)], .01, 'steel5', 4, caps=False)
    for i in range(3): s.box((0, -.05 - .002 * i, .006 + .004 * i), (w - .01 * i, h - .02 + .01 * i, .003), 'paperside', skip='zZ')
    s.decal(pic, (0, -.05, .016), (w, h), only=['white5'], depth=.14)


@unit(U, 'CalFri', wall=True, dens=lambda c, n: 3.2)
def _(s): page(s, 'calfriday')


@unit(U, 'CalShop', wall=True, dens=lambda c, n: 2.6)
def _(s): page(s, 'calshop')


@unit(U, 'Print', cull=False, dens=lambda c, n: .75)
def _(s): s.box((0, 0, 0), (2.5, .014, 2.06), 'white5'); s.decal('sheetprint', (0, .007, 0), (2.4, 2.0), face='+y', only=['white5'], depth=.01)


def slots(o):
    """what lies in the fields of the shelf"""
    r = random.Random(14); out = []; eight = []; from_names = __import__('re').findall(r"'([^']+)'", open(HERE + '/art5.py').read().split('NAMES = [')[1].split(']')[0]); I = Matrix.Identity(4)
    for k, n in enumerate(from_names):
        i, j = k % NX, k // NX; x = SX0 + SW * (i + .5); y = SY0 + SH * (NY - 1 - j) + .13
        if n == 'GARAGE': continue
        if n == 'PRINT SHOP':
            for q in range(8): eight.append((o['EnvA'], place(x + r.uniform(-.018, .018), y + .034 + q * .062, .70 + r.uniform(-.10, .06), 0, RY(r.uniform(-2.5, 2.5)) @ RX(-90)))) 
            continue
        t = r.random()
        if t < .30: out.append((o['EnvPack'], place(x, y, .66, r.uniform(-4, 4))))
        if t < .16: out.append((o['EnvPack'], place(x + .02, y + .27, .64, r.uniform(-6, 6))))
        if .30 <= t < .72:
            a = r.uniform(12, 24); out.append((o['EnvFat'], place(x + r.uniform(-.02, .02), y + .01, .62 + r.uniform(-.06, .08), 0, RX(-a)))); 
            if t < .52: out.append((o['EnvFat'], place(x + r.uniform(-.02, .02), y + .01, .80 + r.uniform(-.04, .04), 0, RX(-a))))
        if t >= .72:
            for q in range(r.randint(1, 4)): out.append((o['EnvFat'], place(x + r.uniform(-.03, .03), y + .06 + q * .112, .66 + r.uniform(-.06, .06), 0, RY(r.uniform(-5, 5)) @ RX(-90))))
    return out, eight


def writer(o):
    S = {'set': 'Paper'}; I = Matrix.Identity(4); o['Stack'].data.transform(Matrix.Translation(P(0, .43, 0))); one = lambda n: copies([(o[n], I)], n + '_1'); P5 = {'attrs': {'Kind': 'cardboard'}}
    if os.path.exists(f'{BL}/Wood.blend'):
        w = {}; W = {'set': 'Wood'}
        for n, k in (('Pigeon', 'Wood'), ('Skid', 'Beam')):
            with bpy.data.libraries.load(f'{BL}/{k}.blend') as (a, b): b.objects = [n]
            q = b.objects[0]; bpy.context.scene.collection.objects.link(q); w[n] = finish(q, k)
        e, p = slots(o); E = copies(e, 'Env'); Q = copies(p, 'Eight'); c = o['Cards']; c.data.transform(Matrix.Translation(P(0, 0, 1.335)))
        write('EnvelopeShelf', {'Shelf': (w['Pigeon'], W), 'Envelopes': (E, S), 'PrintShop': (Q, S), 'Cards': (c, S)}, colliders=[((0, 3.3, .68), (8.6, 6.6, 1.36))], tags=['cover'], attrs={'Kind': 'wood'}, pivot='middle of the foot, back at the wall (+z = room)', note='7 x 5 fields with name cards. PrintShop = eight envelopes in the field PRINT SHOP (3rd row, middle, x 0, y 3.0). The field GARAGE is empty, its card is struck out')
        write('PaperPallet', {'Stack': (o['Stack'], S), 'Skid': (w['Skid'], {'set': 'Beam'})}, colliders=[((0, 1.6, 0), (4.0, 3.2, 3.2))], tags=['cover', 'cardboard'], attrs={'Kind': 'cardboard'}, note='low cover, 3.2 high')
    write('PaperReam', {'Ream': (one('Ream'), S)}, **P5)
    r = random.Random(3); q = [(o['Ream'], place(-.62 + r.uniform(-.03, .03), i * .325, r.uniform(-.04, .04), r.uniform(-4, 4))) for i in range(4)] + [(o['Ream'], place(.62 + r.uniform(-.03, .03), i * .325, r.uniform(-.04, .04), r.uniform(-4, 4))) for i in range(2)] + [(o['ReamOpen'], place(.62, .65, 0, 6))]
    write('PaperReams', {'Reams': (copies(q, 'Reams'), S)}, colliders=[((0, .6, 0), (2.4, 1.2, 1.6))], **P5)
    write('PaperRoll', {'Roll': (one('Roll'), S)}, colliders=[((0, 1.1, 0), (3.32, 2.0, 1.9))], pivot='on the floor under the middle, lies along x', **P5)
    a = copies([(o['Roll'], place(0, 0, -1.12)), (o['Roll'], place(.14, 0, 1.12, 0, RX(40))), (o['Roll'], place(-.1, 1.93, 0, 180))], 'Rolls')
    lo, _h = bounds(a); a.data.transform(Matrix.Translation(P(0, -float(lo[1]), 0))); write('PaperRolls', {'Rolls': (a, S)}, colliders=[((0, 1.1, 0), (3.5, 2.2, 4.3)), ((0, 2.9, 0), (3.4, 2.0, 1.9))], tags=['cover', 'cardboard'], pivot='on the floor under the middle, rolls lie along x', attrs={'Kind': 'cardboard'})
    C = {'pivot': 'middle at the wall (+z = room)', 'attrs': {'Kind': 'cardboard'}}
    write('CalendarFriday', {'Page': (o['CalFri'], S)}, note='Fridays 2 9 16 23 crossed out, the 30th is empty. Hang the middle 4.6 high, seen from the safe', **C); write('CalendarShop', {'Page': (o['CalShop'], S)}, note='the shop\'s own calendar: every day struck out up to the eighth, then nothing. Hang it beside the press or the type cabinet', **C)
    write('PrintSheet', {'Sheet': (one('Print'), S)}, pivot='middle', note='one printed sheet: on the floor, on the pile, on a line', **P5)


if __name__ == '__main__': steps('Paper', U, {'Cards': 1.2, 'GunCard': 1.3}, writer, margin=.005)
