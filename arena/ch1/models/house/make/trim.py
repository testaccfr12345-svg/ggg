"""Hs_Trim: what makes a box a room. Skirtings, ceiling mouldings, corner blocks, beams, wooden post, wooden stairs of ordinary houses.
Long pieces may be stretched or cut along x between half and one and a half times their length. Back at z 0 = wall, +z = room."""
from kit import *; from parts import *; import surfs
surf('skirtm', like='mesquite', col=(76, 48, 32), foot=.25)
reset(); A = Atlas('Hs_Trim', 1024)
def strip(name, prof, L, mat, up=True, px=1): s = Shape(); s.sweep([(L / 2, 0, 0), (-L / 2, 0, 0)], prof, mat, up=(0, 1, 0), px=px); A.add(name, s, floating=True, cull=False)
SK = [(0, .62), (.05, .62), (.08, .54), (.13, .50), (.13, .10), (.17, .08), (.17, 0)]; SKM = [(0, .95), (.08, .95), (.12, .84), (.20, .80), (.20, .16), (.28, .12), (.28, 0)]; CR = [(0, 0), (.05, -.62), (.10, -.62), (.14, -.50), (.30, -.24), (.50, -.12), (.56, -.10), (.56, 0)]; CR2 = [(0, -1.1), (.08, -1.1), (.12, -.92), (.22, -.88), (.42, -.42), (.74, -.26), (.80, -.18), (.92, -.16), (.92, 0)]
strip('skirt', SK, 10, 'whitepaint'); strip('skirtm', SKM, 10, 'skirtm'); strip('crown', CR[1:], 10, 'whitepaint'); strip('crownm', CR2, 10, 'limewall')
s = Shape(); s.box((0, .35, 0), (.40, .70, .40), 'whitepaint', .03, skip='y'); A.add('cskirt', s, cull=False); s = Shape(); s.box((0, .53, 0), (.62, 1.06, .62), 'skirtm', .04, skip='y'); A.add('cskirtm', s, cull=False)
s = Shape(); s.box((0, -.34, 0), (1.16, .68, 1.16), 'whitepaint', .05, skip='Y'); s.box((0, -.74, 0), (.62, .16, .62), 'whitepaint', .04, skip='Y'); A.add('ccrown', s, floating=True, cull=False)
# ---- beams: rough, hewn by hand, never straight. Two bodies that lie on the same wood
def beam(name, L, w, h, mat, seed, n=8):
    v = []; f = []; g = []; c = [(-w / 2, 0), (-w / 2 + .10, -.08), (w / 2 - .10, -.08), (w / 2, 0), (w / 2, h - .1), (w / 2 - .08, h), (-w / 2 + .08, h), (-w / 2, h - .1)]; c = [(x, y - h) for x, y in c]; m = len(c); per = [0]
    for a, b in zip(c, c[1:] + c[:1]): per.append(per[-1] + math.hypot(b[0] - a[0], b[1] - a[1]))
    for i in range(n + 1): x = -L / 2 + L * i / n; v += [(x, y + .05 * (rand(i * 7 + j, seed) - .5) + .05 * math.sin(i * .8 + seed), z + .06 * (rand(i * 5 + j, seed + 3) - .5)) for j, (z, y) in enumerate(c)]
    for i in range(n):
        for j in range(m): f.append((i * m + j, i * m + (j + 1) % m, (i + 1) * m + (j + 1) % m, (i + 1) * m + j)); g.append([(L * i / n, per[j]), (L * i / n, per[j + 1]), (L * (i + 1) / n, per[j + 1]), (L * (i + 1) / n, per[j])])
    f += [tuple(range(m))[::-1], tuple(n * m + j for j in range(m))]; g += [[(c[j][0] + 30, c[j][1]) for j in range(m)][::-1], [(c[j][0] + 33, c[j][1]) for j in range(m)]]; s = Shape(); s.add(v, f, g, mat, px=.72); A.add(name, s, floating=True)      # they hang high up
beam('beam20', 20, .85, 1.0, 'viga', 2, 10); beam('beam10', 10, .70, .85, 'viga', 5, 6)
s = Shape(); s.prism([(0, 0), (1.7, 0), (1.7, -.28), (1.55, -.34), (1.38, -.52), (1.05, -.56), (.86, -.70), (.70, -.98), (0, -1.05)], -.38, .38, 'viga', .03, plane='zy', skip='z', grain='z'); A.add('corbel', s, floating=True)
s = Shape(); s.box((0, .22, 0), (1.3, .44, 1.3), 'cantera', .06, skip='y'); s.box((0, 4.5, 0), (.82, 8.14, .82), 'viga', .10, skip='yY', grain='y'); s.prism([(-2.0, 9.4), (-2.0, 9.12), (-1.8, 9.02), (-1.55, 8.86), (-1.2, 8.84), (-.95, 8.62), (-.60, 8.56), (.60, 8.56), (.95, 8.62), (1.2, 8.84), (1.55, 8.86), (1.8, 9.02), (2.0, 9.12), (2.0, 9.4)], -.40, .40, 'viga', .03, grain='x'); A.add('post', s)
# ---- wooden stairs: 10 studs up, 4.6 wide. One step is baked, all others are its copies (three kinds, so that nobody sees it)
R, T, W = .625, .92, 4.6
for k in range(3): s = Shape(); s.box((0, R - .06, .03), (W - .16, .12, T + .10), 'stairwood', .03, dim='y', skip='z', px=1.5); s.box((0, (R - .12) / 2, T / 2 - .06), (W - .16, R - .12, .06), 'stairpaint', skip='xXyY', px=1.3); A.add('step%d' % k, s, group='step%d' % k, floating=True)
def stringer(name, n):
    s = Shape(); L = n * T; Hh = n * R; o = [(.10, 0), (.10, .62), (-L + .02, Hh + .55), (-L - .02, Hh + .55), (-L - .02, Hh - .45), (-.62, 0)]
    s.prism([(z, y) for z, y in o], -.05, .05, 'stairpaint', .015, plane='zy', twin='x', grain='z'); A.add(name, s, cull=False)
stringer('str8', 8); stringer('str16', 16)
s = Shape(); s.box((0, 1.75, 0), (.16, 3.0, .16), 'stairpaint', .02, skip='y', grain='y'); A.add('bal', s, cull=False)
s = Shape(); s.box((0, 1.95, 0), (.42, 3.9, .42), 'stairwood', .03, skip='y', grain='y'); s.box((0, 3.98, 0), (.58, .12, .58), 'stairwood', .03); s.lathe((0, 4.04, 0), [(.12, 0), (.10, .06), (.22, .22), (.22, .32), (.12, .46), (0, .50)], 'stairwood', 10); A.add('newel', s)
def handrail(name, d): L = Vector(d).length; s = Shape(); s.sweep([(0, 0, 0), tuple(d)], [(-.13, 0), (-.16, .06), (-.13, .16), (0, .20), (.13, .16), (.16, .06), (.13, 0), (-.13, 0)][::-1], 'stairwood', up=(0, 1, 0), soft=True, caps=True); A.add(name, s, floating=True, cull=False)
handrail('hr8', (0, 8 * R, -8 * T)); handrail('hr16', (0, 16 * R, -16 * T)); handrail('hrl', (0, 0, -W + .2))
s = Shape(); n = 5; [s.box((-W / 2 + W * (i + .5) / n, -.06, 0), (W / n - .012, .12, W), 'stairwood', .012, dim='y', grain='z', share='lb%d' % (i % 3)) for i in range(n)]; s.box((0, -.45, W / 2 - .03), (W, .66, .06), 'stairpaint', skip='Yz'); s.box((W / 2 - .03, -.45, 0), (.06, .66, W), 'stairpaint', skip='Yx'); s.box((-W / 2 + .03, -.45, 0), (.06, .66, W), 'stairpaint', skip='YX'); s.box((0, -.45, -W / 2 + .03), (W, .66, .06), 'stairpaint', skip='YZ'); A.add('landing', s, cull=False); A.bake()
RM = 'room'; G5 = '5 rooms'
def one(name, u, piv, note, kind='Wood', solid=None, **k):
    M = Model(name, piv, note, kind=kind, group=G5, **k); M.part('Body', put(A[u]) if isinstance(u, str) else u)
    for q in solid or (): M.solid(*q)
    M.write()
one('Skirting', 'skirt', 'middle, foot, at the wall (+z = room)', 'white skirting board, 10 long', attrs={'NoCollide': True}); one('SkirtingRich', 'skirtm', 'middle, foot, at the wall (+z = room)', 'high dark skirting of the mansion, 10 long', attrs={'NoCollide': True}); one('Crown', 'crown', 'middle, at the ceiling and the wall (+z = room)', 'ceiling moulding, 10 long', attrs={'NoCollide': True}); one('CrownRich', 'crownm', 'middle, at the ceiling and the wall (+z = room)', 'thick lime moulding of the mansion, 10 long', attrs={'NoCollide': True})
one('SkirtingCorner', 'cskirt', 'middle of the foot, exactly in the corner', 'block that hides the joint of two Skirting, inner and outer corners', attrs={'NoCollide': True}); one('SkirtingRichCorner', 'cskirtm', 'middle of the foot, exactly in the corner', 'block for SkirtingRich', attrs={'NoCollide': True}); one('CrownCorner', 'ccrown', 'at the ceiling, exactly in the corner', 'block for two Crown', attrs={'NoCollide': True})
one('Beam20', 'beam20', 'middle of the upper side', 'hewn ceiling beam, 20 long along x'); one('Beam10', 'beam10', 'middle of the upper side', 'hewn ceiling beam, 10 long along x'); one('BeamCorbel', 'corbel', 'at the wall, upper side (+z = room)', 'carved bracket under a beam end; beam runs along z here'); one('PostWood', 'post', 'middle of the foot', 'wooden post with saddle on a stone foot, 9.4 high: porch, patio. The saddle lies along x', solid=[((0, 4.7, 0), (1.0, 9.4, 1.0))])
def flight(n, p=(0, 0, 0), yaw=0, seed=0): M0 = at(*p, yaw); return [put(A['step%d' % ((i * 2 + seed) % 3)], M0 @ at(0, i * R, -i * T - T / 2)) for i in range(n)]
def rails(n, p, yaw, side): M0 = at(*p, yaw); x = side * (W / 2 - .05); return [put(A['bal'], M0 @ at(x, i * R + R * .5 + .05, -i * T - T * .5)) for i in range(n)] + [put(A['hr%d' % n], M0 @ at(x, 3.55, 0))]
def ramp(M, a, b, w): M.sol.append({'ramp': {'low': r4(a), 'high': r4(b), 'width': w}, 'note': 'slope over the steps, one tilted box'})
M = Model('StairWood', 'middle of the lowest step, front edge, foot. Goes up towards -z', 'wooden stairs, 10 up, 14.7 long, 4.6 wide, rail on the right (+x); put a wall on the left', kind='Wood', group=G5); M.part('Steps', flight(16)); M.part('Sides', [put(A['str16'], at(sx * (W / 2 - .05), 0, 0)) for sx in (-1, 1)]); M.part('Rail', rails(16, (0, 0, 0), 0, 1) + [put(A['newel'], (W / 2 - .05, 0, .12)), put(A['newel'], (W / 2 - .05, 10 * 1.0 - .1, -16 * T - .02))]); ramp(M, (0, 0, .2), (0, 10, -16 * T), W); M.solid((W / 2 - .05, 5 + 1.9, -7.4), (.3, 3.6, 14.7), pitch=round(math.degrees(math.atan(R / T)), 1), note='rail'); M.write()
y1 = 8 * R; z1 = -8 * T; M = Model('StairWoodTurn', 'middle of the lowest step, front edge, foot. Goes up towards -z, then to the left (-x)', 'wooden stairs with a landing and a quarter turn: 5 up, landing 4.6 x 4.6, 5 up. Rail on the open sides (+x of the first flight is a wall side: turn the model or put a wall)', kind='Wood', group=G5); p2 = (-W / 2, y1, z1 - W / 2)
M.part('Steps', flight(8) + flight(8, p2, 90, 1)); M.part('Sides', [put(A['str8'], at(sx * (W / 2 - .05), 0, 0)) for sx in (-1, 1)] + [put(A['str8'], at(*p2, 90) @ at(sx * (W / 2 - .05), 0, 0)) for sx in (-1, 1)] + [put(A['landing'], (0, y1, z1 - W / 2))] + [put(A['newel'], at(x, y1 - .75 - 4.55, z, scale=(1, 1, 1))) for x, z in ((W / 2 - .3, z1 - W + .3), (-W / 2 + .3, z1 - W + .3))]); M.part('Rail', rails(8, (0, 0, 0), 0, -1) + rails(8, p2, 90, -1) + [put(A['newel'], (-W / 2 + .05, 0, .12)), put(A['newel'], (-W / 2 + .05, y1 - .3, z1 - .06)), put(A['newel'], at(*p2, 90) @ at(-W / 2 + .05, 4.9, -8 * T - .02))])
ramp(M, (0, 0, .2), (0, y1, z1), W); ramp(M, p2, (p2[0] - 8 * T, 10, p2[2]), W); M.solid((0, y1 - .4, z1 - W / 2), (W, .8, W)); M.write()
