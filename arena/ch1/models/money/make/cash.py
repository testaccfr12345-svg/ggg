# Set Cash (1024): the money of the Fridays. Notes of no country, paper bands with street names, pay envelopes, the ledger with one line crossed out.
# A note is 0.84 x 0.36 studs (1.6 times life size, so that a block hand can hold it). python cash.py uv|C|N|R|write
from surfs import *
surf('note', col=(196, 190, 166), rough=.72, tone=.06, big=.06, speck=.03, grime=.35, drip=0, round=.006, fine=.0008, aod=.25, ao=.35)
surf('edge', 'note', col=(186, 178, 152), layer=(26, .42), ao=.45)
surf('bandp', col=(204, 194, 168), rough=.7, grime=.35, drip=0, round=.004, fine=.0006, aod=.2, ao=.3)
surf('kraft', col=(166, 128, 84), rough=.74, photo='rough_linen', pmix=.2, psat=0, tile=.9, hd=.0012, big=.10, grime=.45, drip=0, round=.008, aod=.3, ao=.4, wrinkle=.006, wrs=5, prough=0)
surf('gum', col=(150, 112, 74), rough=.5, grime=.3, drip=0, round=.004, aod=.15)
surf('cover', col=(44, 58, 52), rough=.55, photo='brown_leather', pmix=.5, psat=0, tile=1.3, hd=.004, wear=.8, wearcol=(120, 104, 78), grime=.4, drip=0, round=.008, aod=.3)
surf('penblue', col=(30, 44, 88), rough=.25, drip=0, grime=.2, round=.004)
NOTE, BAND = ('n20', 'n50', 'n100', 'm20', 'm50', 'm100'), range(6)
L, W, T = .84, .36, .1
U = {}


def bundle(s, note, band, seed):
    r = random.Random(seed); xs = (-.42, -.22, 0, .22, .42); bow = r.uniform(.004, .022); up = r.uniform(.010, .022); dx = r.uniform(-.05, .05); jz = [r.uniform(-.006, .006) for _ in xs]
    top = lambda x: T * (1 - .13 * math.exp(-((x - dx) / .13) ** 2)) + up * (abs(x) / .42) ** 2 + bow * (x / .42) ** 2; bot = lambda x: bow * (x / .42) ** 2
    v = []; f = {'note': [], 'edge': []}
    for x, j in zip(xs, jz): v += [(x, bot(x), -W / 2 + j), (x, bot(x), W / 2 + j), (x, top(x), W / 2 + j * 1.4), (x, top(x), -W / 2 + j * 1.4)]
    for i in range(4):
        a, b = i * 4, i * 4 + 4; f['note'] += [(a, b, b + 1, a + 1), (a + 2, b + 2, b + 3, a + 3)]; f['edge'] += [(a + 1, b + 1, b + 2, a + 2), (a + 3, b + 3, b, a)]
    f['edge'] += [(0, 1, 2, 3), (19, 18, 17, 16)]
    s.add(v, f['note'], 'note'); s.n -= 1; s.add(v, f['edge'], 'edge')
    e = .004; h = .075; b = [(dx - h, top(dx) + e), (dx + h, top(dx) + e)]; z = W / 2 + .008; y0 = -.001; y1 = top(dx) + e
    s.add([(x, y, q) for x in (dx - h, dx + h) for y, q in ((y0, -z), (y0, z), (y1, z), (y1, -z))], [(0, 4, 5, 1), (1, 5, 6, 2), (2, 6, 7, 3), (3, 7, 4, 0)], 'bandp')
    s.decal(note, (0, T, 0), (L, W), '+y', depth=.05, only=['note']); s.decal(note, (0, 0, 0), (L, W), '-y', depth=.05, only=['note']); s.decal(f'band{band}', (dx, y1, 0), (.15, W + .016), '+y', depth=.03, only=['bandp'], rot=0)


for i in range(6): unit(U, f'B{i}', cull=False, angle=30)(lambda s, i=i: bundle(s, NOTE[i], BAND[i], i * 7 + 3))


def sheet(s, note, seed):
    """one loose note, a little curled. One side, the other side is made after the baking"""
    r = random.Random(seed); a, b = r.uniform(.02, .06), r.uniform(-.02, .03)
    s.grid(lambda u, v: ((u - .5) * L, .004 + a * abs(2 * u - 1) ** 2.2 * (.6 + .4 * v) + b * max(0, u - .6), (.5 - v) * W), 5, 1, 'note'); s.decal(note, (0, .03, 0), (L, W), '+y', depth=.2)


for i, n in enumerate(('n20', 'm50', 'n100')): unit(U, f'N{i}', cull=False)(lambda s, i=i, n=n: sheet(s, n, i))


def envelope(s, pic, full, open_=False):
    """0.98 x 0.44, flap at the back side"""
    a, b = .98, .44; e = full
    v = [(-a / 2, 0, b / 2), (a / 2, 0, b / 2), (a / 2, 0, -b / 2), (-a / 2, 0, -b / 2), (-a / 2 + .05, e, b / 2 - .03), (a / 2 - .05, e, b / 2 - .03), (a / 2 - .05, e, -b / 2 + .03), (-a / 2 + .05, e, -b / 2 + .03)]
    s.add(v, [(4, 5, 6, 7), (0, 1, 5, 4), (1, 2, 6, 5), (2, 3, 7, 6), (3, 0, 4, 7), (3, 2, 1, 0)], 'kraft'); s.decal(pic, (0, e, 0), (.90, .40), '+y', depth=.05)
    if open_:   # the flap stands up behind, notes look out
        s.grid(lambda u, q: ((u - .5) * (a - .02 - .5 * q), .01 + .10 * q * (1 - q * .3), -b / 2 - .20 * q), 2, 2, 'kraft', back=True)
        for k in range(3): s.box((.02 * k - .02, .012 + k * .010, -b / 2 - .05 - .02 * (k % 2)), (.80, .007, .20), 'note', rot=RY(1.5 * (k - 1)), skip='y')


for i in range(4): unit(U, f'E{i}', cull=False)(lambda s, i=i: envelope(s, f'env{i}', .045 + .02 * (i % 2), i == 1))


@unit(U, 'Roll', cull=False)
def _(s):
    r0 = .115; s.lathe((0, r0, 0), [(.0, -.17), (r0 - .02, -.18), (r0, -.18), (r0 * .97, 0), (r0, .18), (r0 - .02, .18), (0, .17)], 'edge', 12, axis='x'); s.lathe((0, r0, 0), [(r0 + .001, -.02), (r0 + .009, -.012), (r0 + .009, .012), (r0 + .001, .02)], 'gum', 12, axis='x')
    s.decal('n50', (0, r0 * 2, 0), (.5, .36), '+y', rot=90, depth=.12, only=['edge'], k=.9); s.decal('n50', (0, r0, r0), (.5, .36), '+z', rot=90, depth=.1, only=['edge'], k=.9)


@unit(U, 'Gum', cull=False)
def _(s): s.tube([(.10 * math.cos(tau * i / 9) * (1 + .25 * math.sin(i * 2.1)), .010, .075 * math.sin(tau * i / 9)) for i in range(9)], .0085, 'gum', 4, closed=True)


@unit(U, 'Ledger', cull=False, angle=50)
def _(s):
    """open book 1.02 x 0.70, pages bent up in the middle"""
    a, b = .50, .34; h = lambda u: .062 * (1 - (2 * u - 1) ** 6) * (1 - .75 * math.exp(-((2 * u - 1) / .13) ** 2)) + .012
    s.grid(lambda u, v: ((2 * u - 1) * a, h(u), (.5 - v) * 2 * b), 14, 1, 'note', flip=False)
    for z in (-b, b): n = 14; v = [((2 * i / n - 1) * a, h(i / n), z) for i in range(n + 1)] + [((2 * i / n - 1) * a, .01, z) for i in range(n + 1)]; q = [(i, n + 1 + i, n + 2 + i, i + 1) for i in range(n)]; s.add(v, q if z > 0 else [w[::-1] for w in q], 'edge')
    s.box((0, .006, 0), (1.05, .012, .73), 'cover', .003); s.decal('ledger', (0, .05, 0), (1.0, .68), '+y', depth=.1, only=['note'])


@unit(U, 'Pen', cull=False)
def _(s): s.cyl((0, .022, 0), .021, .40, 'penblue', 'x', 7, caps='both'); s.cyl((.235, .022, 0), .021, .07, 'edge', 'x', 7, r2=.005); s.box((-.12, .046, 0), (.16, .008, .012), 'edge')


# ------------------------------------------------------------------------------------------------ putting it together
def pick(o, r, kinds=range(6)): return o[f'B{r.choice(list(kinds))}']


def pile(o, r, nx, nz, ny, at=(0, 0, 0), yaw=0, gap=.012, miss=0, wild=1):
    """bundles in rows, columns and layers, laid by hand: small turns, some missing on top"""
    R = RY(yaw); out = []
    for i in range(nx):
        for k in range(nz):
            cx, cz = (i - (nx - 1) / 2) * (L + gap * 1.6), (k - (nz - 1) / 2) * (W + gap * 1.5); a = r.uniform(-1.5, 1.5) * wild; hgt = ny - (r.randint(0, miss) if miss else 0); kind = [r.randrange(6) for _ in range(2)]
            for j in range(hgt):
                p = R @ Vector((cx + r.uniform(-.018, .018) * wild, 0, cz + r.uniform(-.010, .010) * wild)); out.append((o[f'B{r.choice(kind)}'], place(at[0] + p.x, at[1] + j * (T + .014), at[2] + p.z, yaw + a + r.uniform(-2.2, 2.2) * wild + (180 if r.random() < .3 else 0))))
    return out


def heap(o, r, n, box, extra=0):
    """bundles thrown into a box (x, y, z): real falling"""
    X, Y, Z = box; w = .2; H = Y + 3; walls = [((0, -w / 2, 0), (X + 1, w, Z + 1)), ((-X / 2 - w / 2, H / 2, 0), (w, H, Z + 1)), ((X / 2 + w / 2, H / 2, 0), (w, H, Z + 1)), ((0, H / 2, -Z / 2 - w / 2), (X + 1, H, w)), ((0, H / 2, Z / 2 + w / 2), (X + 1, H, w))]
    st = []; sz = []
    for i in range(n): st.append(place(r.uniform(-1, 1) * max(0, X / 2 - .48), .25 + i * .125, r.uniform(-1, 1) * max(0, Z / 2 - .3), rot=RY(r.uniform(0, 180)) @ RX(r.uniform(-25, 25)) @ RZ(r.uniform(-14, 14)))); sz.append((L, T + .012, W))
    M = tumble(sz, st, walls, 130); return [(pick(o, r), q @ place(0, -(T + .012) / 2, 0)) for q in M if q.translation.z < Y + .6]


def writer(o):
    S = {'set': 'Cash'}; r = random.Random(20)
    for n in ('N0', 'N1', 'N2'): both(o[n])
    go = sys.argv[2:]; want = lambda n: not go or n in go
    def out(name, items, mesh='Cash', cull=True, **k): j = copies(items, name + '_j'); tidy(j) if cull else None; write(name, {mesh: (j, S)}, **k)
    if want('CashBundle'): out('CashBundle', [(o['B0'], place())], 'Bundle', False, note='one bundle, 0.84 x 0.12 x 0.36. The band says ALDER 2000')
    if want('CashStack'): out('CashStack', pile(o, r, 1, 2, 6, miss=1) + [(o['B2'], place(.05, .70, .02, 63))], note='11 to 13 bundles')
    if want('CashBlock'): out('CashBlock', pile(o, r, 4, 3, 5, miss=1), note='60 bundles, for shelves and tables', attrs={'Kind': 'cash'})
    if want('CashHeap'): out('CashHeap', heap(o, r, 46, (2.3, .7, 1.45)), note='bundles as they fall: floor, tote, back of the van', attrs={'Kind': 'cash'})
    if want('CashLoose'):
        q = []
        for i in range(15): a, d = r.uniform(0, tau), 1.7 * math.sqrt(r.random()); q.append((o[f'N{i % 3}'], place(d * math.cos(a), .002 + .006 * i, d * math.sin(a), r.uniform(0, 360))))
        out('CashLoose', q, 'Notes', False, note='15 loose notes on the floor, both sides visible')
    if want('FridayEnvelope'): out('FridayEnvelope', [(o['E1'], place())], 'Envelope', False, note='the brown envelope a shop pays with, open, notes look out')
    if want('Ledger'): write('Ledger', {'Book': (copies([(o['Ledger'], place())], 'lj'), S), 'Pen': (copies([(o['Pen'], place(.34, .07, .10, 34))], 'pj'), S)}, note='the open book of the Fridays: Fri 7 with one line crossed out (Marco\'s), Fri 14 without it. A thing to look at (secret)', tags=['Prop'], attrs={'Kind': 'paper'})
    if want('CashTable'):
        q = pile(o, r, 1, 3, 5, (-2.45, 0, -.45), 4, miss=2) + pile(o, r, 1, 2, 4, (-1.50, 0, -.62), -5, miss=1) + pile(o, r, 1, 2, 3, (2.42, 0, -.55), 88, miss=1)
        # what came in: envelopes, still shut on the right, empty ones on the left, loose notes in the middle
        for i in range(17): a = r.uniform(0, 360); q.append((o[f'E{r.choice((0, 1, 2, 3, 0, 2))}'], place(1.72 + r.gauss(0, .22), .002 + i * .034, .28 + r.gauss(0, .17), r.uniform(-40, 40) + (180 if i % 5 == 0 else 0))))
        for i in range(26): q.append((o[f'N{r.randrange(3)}'], place(-.62 + r.gauss(0, .30), .004 + i * .011, .52 + r.gauss(0, .16), r.uniform(0, 360))))
        for i in range(3): q.append((o['Roll'], place(-1.55 + i * .27, 0, .30 + .05 * (i % 2), 90 + 14 * (i - 1))))
        for i in range(6): q.append((o['Gum'], place(-1.95 + r.uniform(-.25, .25), .0, .62 + r.uniform(-.2, .2), r.uniform(0, 180))))
        q += [(o['B3'], place(-2.35, 0, .62, 18)), (o['Ledger'], place(.75, 0, .62, -7)), (o['Pen'], place(1.10, .068, .66, 40))]
        out('CashTable', q, rays=30) if False else out('CashTable', q, note='lies on a table top of 6 x 2.5 (FoldingTable, top y 2.45). Free place for the MoneyCounter at x 0.35, z -0.55', attrs={'Kind': 'cash'})
    if want('CashSafe'):
        ms = {}
        for i, (y, a) in enumerate(((.98, 3), (1.985, 3), (3.055, 2))):
            nx = 3 if a == 3 else 1; q = pile(o, r, nx, 4, (6, 7, 8)[i], (0 if a == 3 else .72, y, -.20), 0, miss=3)
            if i == 0: q += [(o['Ledger'], place(.55, y + .72, .10, 12))]
            j = copies(q, f'cs{i}'); tidy(j, front=True); ms[f'Shelf{i + 1}'] = (j, S)
        write('CashSafe', ms, pivot='same as SafeBig: foot of the safe, middle', note='three meshes: take them away one by one while the bags are filled', attrs={'Kind': 'cash'}, shadow=False)


if __name__ == '__main__': steps('Cash', U, {'Ledger': 1.25, 'Gum': .7, 'Pen': .8, 'Roll': .9, 'E0': .8, 'E1': .8, 'E2': .8, 'E3': .8}, writer, spp=10, margin=.0025)
