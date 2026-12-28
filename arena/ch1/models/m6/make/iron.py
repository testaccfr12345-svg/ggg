"""M6_Iron: garden gate with its chain, garden lantern, edge of the gravel way, fallen pine"""
from mk import *
surf('chain', like='steel', col=(116, 118, 118), rough=.42, wear=.6, wearcol=(178, 180, 178), grime=.9, rust=.12); surf('cobble', like='basalt', col=(128, 124, 116), photo='scuffed_cement', wear=.3, dust=.35, vary=.22, rough=.7); surf('gravel', col=(142, 138, 128), photo='gravel_floor_02', tile=5, gain=1.0, chroma=.2, rough=.85, bump=.9, grime=.3, big=.2, dust=.0); surf('brassold', like='brass', col=(112, 98, 66))
reset(); A = Atlas('M6_Iron', 1024)
def ringpts(c, r, n, a0=0, ax='xy'): return [(c[0] + r * math.cos(a0 + 2 * math.pi * i / n), c[1] + r * math.sin(a0 + 2 * math.pi * i / n), c[2]) for i in range(n)]
# ---- leaf: x 0 (hinge) to 4.86, y .25 to 9.4, rises towards the middle. Low plate so that nobody looks under it
s = Shape(); W = 4.86; top = lambda x: 7.7 + 1.35 * (x / W) ** 1.6
for x, w in ((.10, .20), (W - .09, .18)): s.box((x, (.25 + top(x)) / 2, 0), (w, top(x) - .25, .20), 'forged', .02, grain='y', twin='z'); s.lathe((x, top(x), 0), [(.10, 0), (.16, .08), (.17, .18), (.10, .30), (0, .36)], 'forged', 8, share='knob')
for y in (.40, 2.75, 6.5): s.box((W / 2, y, 0), (W - .3, .16, .14), 'forged', skip='xX', twin='z', share='rail', grain='x')
s.tube([(W * t, top(W * t) - .08, 0) for t in np.linspace(.03, .97, 7)], .085, 'forged', 4, caps=False); s.box((W / 2, 1.58, 0), (W - .3, 2.2, .06), 'forged', skip='xXyY', twin='z')
for sx in (-1, 1): s.sweep([(W / 2 + sx * 1.0 * a, 1.58 + .85 * b, .03 * (1 if sx > 0 else 1)) for a, b in ((-1, 0), (0, 1), (1, 0), (0, -1))][::-1], [(-.05, 0), (-.05, .05), (.05, .05), (.05, 0)], 'forged', closed=True, px=.6) if sx > 0 else None
n = 8
for i in range(n):
    x = .2 + (W - .38) * (i + .5) / n; t = top(x); s.tube([(x, 2.8, 0), (x, t + .28, 0)], .052, 'forged', 4, share='gb%d' % (i % 3), caps=False, turn=0); s.lathe((x, t + .26, 0), [(.05, 0), (.12, .10), (.055, .34), (0, .52)], 'forged', 4, flat=0, share='spear', sz=.5)
    if i % 2 == 0: s.tube(ringpts((x + (W - .38) / n / 2, 6.92, 0), .22, 8), .035, 'forged', 4, closed=True, share='gring'); s.tube([(x + .03 + (W - .38) / n / 2 + a * .22, 4.6 + b * .62, 0) for a, b in ((0, 1), (.9, .55), (.75, 0), (.9, -.55), (0, -1), (-.9, -.55), (-.75, 0), (-.9, .55))], .035, 'forged', 4, closed=True, share='lyra')
for y in (1.0, 6.9): s.cyl((-.02, y, 0), .13, .5, 'forged', 'y', 8, share='hinge')
A.add('leaf', s, cull=False)
def link(rot): # oval ring, .34 long
    s = Shape(); s.tube([(.085 * math.cos(a), .125 * math.sin(a) + .055 * (1 if math.sin(a) > 0 else -1), 0) for a in [2 * math.pi * (i + .5) / 8 for i in range(8)]], .034, 'chain', 5, closed=True); return s
L0 = link(0)
def chain(pts): # links along a line, every second one turned a quarter
    s = Shape(); p = [Vector(q) for q in pts]; cum = [0]; [cum.append(cum[-1] + (b - a).length) for a, b in zip(p, p[1:])]; n = int(cum[-1] / .245)
    for i in range(n):
        t = (i + .5) * cum[-1] / n; k = max(j for j in range(len(cum) - 1) if cum[j] <= t); q = p[k] + (p[k + 1] - p[k]) * ((t - cum[k]) / (cum[k + 1] - cum[k])); d = (p[k + 1] - p[k]).normalized(); R_ = Vector((0, 1, 0)).rotation_difference(d).to_matrix() @ RY(90 * (i % 2) + 20); s.join(L0, q, R_, share=True)
    return s
wrap_ = [(.32 * math.sin(a), 4.1 + .10 * math.cos(a * .5) - .16 * a / 12, .27 * math.cos(a)) for a in np.linspace(.6, 4 * math.pi - .5, 20)]
s = chain(wrap_ + [(.12, 3.55, .30), (.05, 3.35, .33)]); A.add('chain', s, floating=True, cull=False)
s = Shape(); s.box((0, -.22, 0), (.50, .46, .20), 'brassold', .05, seg=2, px=1.8); s.tube([(-.15, -.02, 0), (-.15, .14, 0), (-.08, .25, 0), (.08, .25, 0), (.15, .14, 0), (.15, -.02, 0)], .035, 'chain', 6, caps=False, px=1.5); s.cyl((0, -.24, .10), .06, .02, 'black', 'z', 8); A.add('lock', s, floating=True, cull=False)
s = chain(curve([(-.62, .05, .1), (-.35, .05, .42), (.1, .05, .38), (.22, .05, .02), (-.08, .05, -.18), (-.3, .05, .06), (.05, .09, .22), (.52, .05, .30), (.66, .05, -.12), (.42, .05, -.42)], 3)); A.add('chaincut', s, cull=False)
# ---- lantern: iron post on a stone foot, hipped hat
s = Shape(); s.box((0, .28, 0), (1.3, .56, 1.3), 'basalt', .05, skip='y'); s.box((0, .66, 0), (.9, .22, .9), 'basalt', .05, skip='y'); s.lathe((0, .76, 0), [(.20, 0), (.22, .10), (.11, .22), (.09, 1.2), (.13, 1.3), (.09, 1.4), (.08, 2.35), (.20, 2.55), (.34, 2.62)], 'forged', 8)
s.box((0, 3.43, 0), (.86, .10, .86), 'forged', .02); [s.box((sx * .35, 3.98, sz * .35), (.065, 1.0, .065), 'forged', skip='yY', grain='y', share='lp') for sx in (-1, 1) for sz in (-1, 1)]; [s.box((0, 3.98, sz * .36), (.035, 1.0, .035), 'forged', skip='yY', grain='y', share='lq') for sz in (-1, 1)]; [s.box((sx * .36, 3.98, 0), (.035, 1.0, .035), 'forged', skip='yY', grain='y', share='lq') for sx in (-1, 1)]
s.lathe((0, 4.48, 0), [(.0, 0), (.66, 0), (.70, .06), (.34, .30), (.22, .36), (.20, .50), (.10, .58), (.07, .64), (.11, .70), (0, .78)], 'forged', 4, turn=45, flat=0); A.add('lantern', s, cull=False)
# ---- edge of the gravel way: cobbles, half in the ground, and the gravel that lies against them
s = Shape(); r = np.random.RandomState(4); x = -5.0; k = 0
while x < 4.9:
    w = min(.62 + .38 * r.rand(), 5.0 - x); w = w if 5.0 - x - w > .3 else 5.0 - x; b = Shape(); b.lathe((0, 0, 0), [(.5, -.05), (.52, .12), (.42, .30), (.22, .38), (0, .40)], 'cobble', 7, turn=r.rand() * 60, sx=w * 1.0, sz=.62 + .2 * r.rand()); s.join(b, (x + w / 2, r.rand() * .06 - .05, -.18 + .08 * r.rand()), RZ(r.normal(0, 5))); x += w; k += 1
A.add('cobbles', s, cull=False); s = Shape(); s.grid(lambda u, v: (-5 + 10 * u, .02 + .15 * (1 - v) ** 1.6 + .02 * math.sin(u * 2 * math.pi * 4) * (1 - v), -.10 + 1.30 * v), 12, 3, 'gravel', flip=True, size=(10, 1.35)); A.add('grav', s, cull=False)
# ---- the pine that fell long ago: he lays the rifle on it
s = Shape(); surf('oldbark', col=(92, 86, 78), photo='pine_bark', tile=4, gain=1.1, chroma=.2, rough=.9, bump=1.0, wear=.35, wearcol=(142, 130, 114), wearw=.1, grime=.6, dust=.45, dustcol=(86, 96, 62), big=.2, chips=0); surf('oldcut', col=(136, 120, 96), photo='rough_wood', tile=1.5, gain=.8, chroma=.2, rough=.85, big=.2, grime=.8)
P_ = curve([(-9.4, .75, .3), (-5, 1.05, .0), (0, 1.25, -.12), (5, 1.45, .05), (9.2, 1.75, .35)], 3); s.tube(P_, [1.30 - .75 * i / (len(P_) - 1) for i in range(len(P_))], 'oldbark', 10, caps=False); s.lathe(P_[0], [(1.28, 0), (.9, .12), (.5, .02), (0, .10)], 'oldcut', 10, 'x', RY(180)); s.lathe(P_[-1], [(.55, 0), (.3, .5), (0, .35)], 'oldcut', 8, 'x')
for i in range(9): a = i * 2.4; o = Vector((-9.1, .75, .3)); q = Vector((-.9 - .5 * rand(i), 1.0 * math.sin(a), 1.0 * math.cos(a))); s.tube([o + Vector((0, math.sin(a), math.cos(a))) * .6, o + q * 1.1 + Vector((-.2, 0, 0)), o + q * (1.7 + .8 * rand(i, 2))], [.26, .15, .03], 'oldbark', 5, share='root%d' % (i % 3))
for i, (t, y, l) in enumerate(((.38, 60, 1.3), (.5, 115, .8), (.62, 75, 2.6), (.70, 200, 1.6), (.8, 100, 2.0), (.88, 40, 2.4))): q = Vector(P_[int(t * (len(P_) - 1))]); a = math.radians(y); d = Vector((.45, math.sin(a), math.cos(a))); s.tube([q + d * .3, q + d * l * .6, q + d * l + Vector((.2, .1, 0))], [.20, .12, .04], 'oldbark', 5, share='stub%d' % (i % 3))
A.add('fallen', s, cull=False); A.bake()
M = Model('GardenGate', 'foot, middle between the pillars (GardenPillar at x -6.25 and 6.25, hole 10 wide)', 'forged gate, 9.6 high. Both leaves open away from +z (to -z). Chain and Lock hold it shut: hide both when the chain is cut and lay GateChainCut on the ground', kind='Metal', group=G2, tags=['door'])
for n, sx in (('LeafL', 1), ('LeafR', -1)): M.part(n, put(A['leaf'], at(-4.92 * sx, 0, 0, mx=sx < 0))); M.hinge(n, (-4.92 * sx, 0, 0), (0, 1, 0), (0, 100 * sx)); M.solid((-2.46 * sx, 4.7, 0), (4.86, 9.0, .3), mesh=n)
M.part('Chain', put(A['chain'])); M.part('Lock', put(A['lock'], (.05, 3.20, .33, 12))); M.e['cut'] = ['Chain', 'Lock']; M.write()
M = Model('GateChainCut', 'middle, on the ground', 'the cut chain and its lock on the wet gravel', kind='Metal', group=G2, attrs={'NoCollide': True}); M.part('Chain', put(A['chaincut'])); M.part('Lock', put(A['lock'], at(.75, .12, -.35, 30) @ at(rot=RX(90)))); M.write()
s = Shape(); [s.box((sx * .35, 3.98, sz * .35), (.66 if sz else .012, .98, .012 if sz else .66), 'opal', skip='yY') for sx, sz in ((1, 0), (-1, 0), (0, 1), (0, -1))]; gl = plain(s); s = Shape(); s.lathe((0, 3.50, 0), [(.12, 0), (.12, .28), (.17, .36), (.20, .56), (.12, .74), (0, .80)], 'opal', 8); gw = plain(s)
M = Model('GardenLantern', 'middle of the foot', 'garden lantern, 5.3 high. Off: Glow gets the colour 70,70,66 and Material Glass, light away', kind='Metal', tags=['breakable'], group=G2); M.part('Body', put(A['lantern'])); M.part('Glass', gl, color=(206, 210, 200), material='Glass', transparency=.72); M.part('Glow', gw, color=(244, 226, 190), material='Neon'); M.light((0, 3.95, 0), 'bulb', (244, 220, 178), 20, 1.3); M.e['breaks'] = ['Glass', 'Glow']; M.solid((0, 2.5, 0), (.9, 5, .9)); M.write()
M = Model('GravelEdge', 'middle, on the ground, long side along x; the gravel way lies at +z', 'cobbles and the first gravel, 10 long', kind='Stone', group=G2, attrs={'NoCollide': True}); M.part('Stones', put(A['cobbles'])); M.part('Gravel', put(A['grav'])); M.write()
M = Model('PineFallen', 'middle, on the ground, long side along x', 'fallen pine, 20 long: rest for the rifle at x 0, 2.4 high; root plate at -x', kind='Wood', tags=['cover'], group=G2); ps = A['fallen']; m = ps['p'].mean(1)[:, 0] > -.6
M.part('Trunk', {c: (v[~m] if c != 'set' else v) for c, v in ps.items()}); M.part('TrunkTop', {c: (v[m] if c != 'set' else v) for c, v in ps.items()}); [M.solid((x, y, .1), (6.4, h, w)) for x, y, h, w in ((-6.4, .95, 1.9, 2.0), (0, 1.15, 2.2, 1.7), (6.4, 1.5, 1.5, 1.2))]; M.write()
