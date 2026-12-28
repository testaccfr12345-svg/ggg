# Sea container 19.9 x 8.6 x 8.1 studs (20 feet), long side along x, doors at -x. Three paints share one relief: rust red, petrol, pale.
# Pale ones show a man in front of them, dark ones hide him. The old owner's mark is rolled over with paint, the number codes are made up.
import os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import base
from base import np
from surf import *
import fam
BL = [m for m in sys.argv[1:] if m != 'paint'] or len(sys.argv) < 2
if BL: from kit import *
L2, H, W2 = 9.95, 8.6, 4.05


def waves(n, pitch, a=.262, b=.21): # (place along, how deep) of the bent sheet
    o = [(0, 0)]
    for i in range(n): x = i * pitch; o += [(x + a, 0), (x + a + b, 1), (x + 2 * a + b, 1), (x + pitch, 0)]
    return o


def sheet_(s, n, pitch, at, along, out, depth, y0, y1, mat, tag, inside=0., flip=False, k=1.):
    """corrugated wall: at = lower start, along / out = directions"""
    w = waves(n, pitch, .262 * pitch / .945, .21 * pitch / .945); A, D, O = Vector(at), Vector(along), Vector(out); u = [0]; P_ = [A + D * x - O * (d * depth + inside) for x, d in w]
    for p, q in zip(P_, P_[1:]): u.append(u[-1] + (q - p).length)
    v = [(p.x, y0, p.z) for p in P_] + [(p.x, y1, p.z) for p in P_]; m = len(w); f = [(i, i + 1, m + i + 1, m + i) for i in range(m - 1)]; uv = [[(u[i], y0), (u[i + 1], y0), (u[i + 1], y1), (u[i], y1)] for i in range(m - 1)]
    good = (Vector(v[1]) - Vector(v[0])).cross(Vector(v[m]) - Vector(v[0])).dot(O) > 0
    if good == flip: f = [q[::-1] for q in f]; uv = [q[::-1] for q in uv]
    s.add(v, f, mat, False, uv, k, tag); return s.tags.get(tag, s.n)


CH = {}


def shell(S):
    n, p = 20, .945
    for sg in (1, -1): CH['side'] = sheet_(S, n, p, (-sg * 9.45, 0, sg * 4.0), (sg, 0, 0), (0, 0, sg), .125, .46, 8.24, 'sheet', 'side')
    CH['front'] = sheet_(S, 7, .945, (9.86, 0, 3.3075), (0, 0, -1), (1, 0, 0), .125, .46, 8.24, 'sheet', 'front')
    S.sheet([(-9.7, 8.50, 3.95), (9.7, 8.50, 3.95), (9.7, 8.50, -3.95), (-9.7, 8.50, -3.95)], 'roof', k=.5, look=(0, 1, 0))
    for sg in (1, -1):
        S.box((0, .25, sg * 3.93), (18.7, .46, .20), 'frame', skip='xX' + ('z' if sg > 0 else 'Z'), k=.75, tag='rail', rot=RY(0 if sg > 0 else 180) if 0 else None); S.box((0, 8.42, sg * 3.93), (18.7, .24, .22), 'frame', skip='xX' + ('z' if sg > 0 else 'Z'), k=.7, tag='rail2')
        for x in (-1, 1):
            S.box((x * 9.66, 4.3, sg * (3.76 if x < 0 else 3.665)), (.56, 7.9, .54 if x < 0 else .73), 'frame', skip='yY', k=.75, tag=('post', x))
            for y in (.21, 8.39): S.box((x * 9.62, y, sg * 3.74), (.66, .42, .62), 'cast', skip='', k=.9, tag=('cast', y > 1))
    for x, a in ((9.80, 'f'), (-9.80, 'd')): S.box((x, .24, 0), (.26, .46, 6.95), 'frame', skip='zZ', k=.75, tag='sill'); S.box((x, 8.36, 0), (.26, .36, 6.95), 'frame', skip='zZ', k=.75, tag='head')


def door(D, sg):
    """leaf from the middle to z = sg * 3.62, hinge at z = sg * 3.66"""
    a, b = sorted((sg * .02, sg * 3.60)); y0, y1 = .47, 8.18; x = -9.88; D.sheet([(x, y0, a), (x, y0, b), (x, y1, b), (x, y1, a)], 'door', [(-q * 1., y) for q, y in ((a, y0), (b, y0), (b, y1), (a, y1))], look=(-1, 0, 0)); D.sheet([(x + .14, y0, a), (x + .14, y0, b), (x + .14, y1, b), (x + .14, y1, a)], 'doorin', k=.6, look=(1, 0, 0))
    D.rim([(a, y0), (b, y0), (b, y1), (a, y1)], lambda z, y: (x, y, z), lambda z, y: (x + .14, y, z), 'gasket', 'out', k=.5, tag='rim')
    for i, z in enumerate((.72, 2.42)):
        z = sg * z; D.tube([(x - .15, .30, z), (x - .15, 8.32, z)], .062, 'rod', 6, k=.9, tag='rod')
        for y in (.95, 3.0, 5.9, 7.7): D.box((x - .10, y, z), (.20, .16, .30), 'rod', skip='X', k=.8, tag='brk')
        for y in (.36, 8.26): D.box((x - .13, y, z), (.24, .20, .26), 'rod', skip='X', k=.8, tag='cam')
        h = 3.30 + .22 * i; D.box((x - .22, h, z + sg * .42 * (1 if i == 0 else -1)), (.07, .13, 1.0), 'rod', k=1.0, tag='hand'); D.box((x - .10, h, z + sg * .80 * (1 if i == 0 else -1)), (.18, .30, .16), 'rod', skip='X', k=.9, tag='lock')
    for y in (1.0, 3.2, 5.4, 7.6): D.box((x - .03, y, sg * 3.60), (.14, .30, .24), 'rod', skip='X', k=.8, tag='hinge')


def inner(I):
    n, p = 20, .945
    for sg in (1, -1): CH['in'] = sheet_(I, n, p, (-sg * 9.45, 0, sg * 4.0), (sg, 0, 0), (0, 0, sg), .125, .50, 8.24, 'sheet', 'side', .03, True)
    CH['infront'] = sheet_(I, 7, .945, (9.86, 0, 3.3075), (0, 0, -1), (1, 0, 0), .125, .50, 8.24, 'sheet', 'front', .03, True)
    I.sheet([(-9.72, .50, 3.9), (9.75, .50, 3.9), (9.75, .50, -3.9), (-9.72, .50, -3.9)], 'floor', k=.62, look=(0, 1, 0)); I.sheet([(-9.7, 8.24, 3.95), (9.75, 8.24, 3.95), (9.75, 8.24, -3.95), (-9.7, 8.24, -3.95)], 'ceil', k=.3, look=(0, -1, 0))
    for sg in (1, -1):
        I.sheet([(9.6, .5, sg * 3.3), (9.6, 8.24, sg * 3.3), (9.6, 8.24, sg * 3.9), (9.6, .5, sg * 3.9)], 'frame', k=.4, look=(-1, 0, 0), tag='c'); I.sheet([(-9.7, .5, sg * 3.49), (-9.7, 8.24, sg * 3.49), (-9.38, 8.24, sg * 3.49), (-9.38, .5, sg * 3.49)], 'frame', k=.4, look=(0, 0, -sg), tag='d'); I.sheet([(-9.38, .5, sg * 3.49), (-9.38, 8.24, sg * 3.49), (-9.38, 8.24, sg * 4.0), (-9.38, .5, sg * 4.0)], 'frame', k=.4, look=(1, 0, 0), tag='e')
        for y in (2.2, 4.6, 7.0): [I.tube([(x, y - .10, sg * 3.86), (x, y - .10, sg * 3.74), (x, y + .10, sg * 3.74), (x, y + .10, sg * 3.86)], .025, 'rod', 3, caps=False, k=.5, tag='ring') for x in (-6.1, .55, 7.1)] if y == 4.6 else None


def shape():
    reset(); S, A, B, I = Shape(), Shape(), Shape(), Shape(); shell(S); door(A, 1); door(B, -1); inner(I); O = {n: s.obj(n) for n, s in (('Shell', S), ('DoorA', A), ('DoorB', B), ('Inner', I))}; print({n: tris(o) for n, o in O.items()})
    sh = O['Shell']; pack(list(O.values()), 1024, 3, fit=[(sh, CH['front'], sh, CH['side']), (O['Inner'], CH['in'], sh, CH['side']), (O['Inner'], CH['infront'], sh, CH['side'])]); save('cont')


def bake(): O = load('cont'); buffers('cont', [[O['Shell'], O['DoorA'], O['DoorB']], [O['Inner']]], extra={1: [O['Shell']]}, wear=.10, round_=.05)


PAINTS = {'Rust': ((112, 52, 40), (206, 200, 186)), 'Petrol': ((34, 76, 84), (206, 204, 192)), 'Pale': ((172, 164, 144), (62, 62, 60))}
CODE = {'Rust': ('KXNU 481207 6', '22G1'), 'Petrol': ('KXNU 350914 2', '22G1'), 'Pale': ('KXNU 602733 9', '22G1')}


def paint():
    for i, (n, (col, ink)) in enumerate(PAINTS.items()):
        T = Set('cont'); dark = tuple(int(q * .82) for q in col)
        def skin(c, k=.30, dust=.45, foot=1.1):
            P = c.P; h = step(P[:, 1], 7.0, 8.4) * .22 + step(-P[:, 1], -1.8, -.4) * .30; s = Coat(c, col, .44).clouds(.10, .4, 1).clouds(.05, 3, 2); s.over(step(c.fbm((.5, .16, .5), 4, 3), .52, .78) * .30, np.clip(np.asarray(col) * .72 + 60, 0, 255), .6)
            r = step(P[:, 0], -1.2, -1.1) * step(-P[:, 0], -6.6, -6.5) * step(P[:, 1], 3.0, 3.06) * step(-P[:, 1], -6.5, -6.44) * (np.abs(c.N[:, 2]) > .3); s.over(r * .8, dark, .34); s.H += .004 * r * (c.fbm((3, 22, 3), 2, 8) - .3)   # old mark, rolled over
            s.H += .10 * (c.fbm((.35, .5, .35), 2, 5) - .5); s.scratch(.5, tuple(int(q * .5 + 90) for q in col), 5.5, 3); s.chips(k + h, 2, 5.0, .85, 'rust', .85, .55, patch=1.6, runs=(.15, .35, .7, 1.2, 1.9)); s.grime(.55, (40, 34, 28), 3, .55); s.foot(foot, .75, SALT, 4); return s.dust(dust, seed=5).shade(.6)
        T.paint({'sheet': skin, 'frame': lambda c: skin(c, .42), 'door': lambda c: skin(c, .28), 'doorin': lambda c: skin(c, .35, 0, 1.0), 'roof': roofing(col), 'cast': lambda c: skin(c, .55), 'gasket': lambda c: rubber(c, (28, 28, 28), .85, .2), 'rod': lambda c: steel(c, (118, 120, 120), .45, .62, .4, .6, .3), 'floor': ply_floor, 'ceil': lambda c: flat(c, col, .6, .6, 0)})
        code, typ = CODE[n]; S = ('Shell',); right, up = (1, 0, 0), (0, 1, 0)
        T.stamp(text(code, 120, 'sans', track=8), (6.55, 7.50, 4.0), right, up, 4.5, None, .3, ink, .92, .6, only='Shell', worn=.30, seed=2); T.stamp(text(typ, 120, 'sans', track=8), (8.05, 6.86, 4.0), right, up, 1.35, None, .3, ink, .92, .6, only='Shell', worn=.30, seed=3)
        out, z = (0, 0, 1), 1.75; T.stamp(text(code, 120, 'sans', track=8), (-9.88, 7.35, z), out, up, 2.9, None, .1, ink, .92, .6, only='DoorA', worn=.28, seed=4)
        T.stamp(text([('MAX GROSS   30 480 KG', 1), ('TARE              2 230 KG', 1), ('NET             28 250 KG', 1), ('CU. CAP.       33.2 CU.M', 1)], 60, 'sans', gap=.55), (-9.88, 6.35, z), out, up, 2.3, None, .1, ink, .92, .6, only='DoorA', worn=.30, seed=5)
        T.stamp(hazard(), (-9.88, 4.95, -1.6), out, up, .95, None, .1, None, .85, .5, only='DoorB', worn=.24, seed=6)
        for d, sg in (('DoorA', 1), ('DoorB', -1)): # pressed fields of the doors
            for y0, y1 in ((.75, 2.35), (2.65, 4.25), (4.55, 6.15), (6.45, 7.95)):
                a, b = sorted((sg * .28, sg * 3.34)); T.height(lambda P, N, a=a, b=b, y0=y0, y1=y1: -.05 * step(np.minimum(np.minimum(P[:, 2] - a, b - P[:, 2]), np.minimum(P[:, 1] - y0, y1 - P[:, 1])), 0, .10) * (np.abs(N[:, 0]) > .8), d); T.tint(lambda P, N, a=a, b=b, y0=y0, y1=y1: (.35 * step(-np.abs(np.minimum(np.minimum(P[:, 2] - a, b - P[:, 2]), np.minimum(P[:, 1] - y0, y1 - P[:, 1]))), -.09, 0) * (np.abs(N[:, 0]) > .8), (30, 26, 22), .8), d)
        T.tint(lambda P, N: (step(-np.minimum(np.hypot((np.abs(P[:, 0]) - 9.62) / .13, (np.minimum(np.abs(P[:, 1] - .21), np.abs(P[:, 1] - 8.39))) / .10), np.hypot((np.abs(P[:, 2]) - 3.74) / .13, (np.minimum(np.abs(P[:, 1] - .21), np.abs(P[:, 1] - 8.39))) / .10)), -1.1, -.9) * ((np.abs(P[:, 0]) > 9.2) & (np.abs(P[:, 2]) > 3.4)), (8, 8, 8), .95), 'Shell')   # holes of the corner blocks
        for x in (-3.4, 3.4): T.tint(lambda P, N, x=x: (step(-np.abs(P[:, 0] - x), -.62, -.58) * step(P[:, 1], .08, .10) * step(-P[:, 1], -.44, -.42) * (np.abs(N[:, 2]) > .5), (9, 9, 9), .95), 'Shell')   # fork pockets
        T.weld([(x, .46, 4.0) for x in (-9.4, 9.4)], .06, .02, 'Shell')
        T.save('DK_Cont' + n, only='CNR' if i == 0 else 'C')
    t = base.load_list()['textures']['DK_ContRust']
    for n in ('Petrol', 'Pale'): base.put_textures('DK_Cont' + n, {'C': f'tex/DK_Cont{n}_C.png', 'N': t['N'], 'R': t['R']})


def roofing(col): return lambda c: ribbed(painted(c, np.clip(np.asarray(col) * .9 + 18, 0, 255), .6, .5, 5, 9, dust=.55, grime=.3, streak=0))
def ribbed(s): x = s.c.P[:, 0]; w = np.abs((x / .86) % 1 - .5) * 2; h = step(w, .35, .65); s.H += .06 * h; s.mul((.86 + .16 * h)[:, None]); return s


def ply_floor(c):
    s = Coat(c, (92, 72, 54), .62).photo(pic(PH('plywood')), 4, .8); x, z = c.P[:, 0], c.P[:, 2]; s.over(step(fl.fbm(np.stack([x * .5, z * 18, x * 0], 1), 1, 3, .5, 3), .60, .70) * .55, (140, 120, 94), .7); s.scratch(.6, (150, 130, 104), 5, 3, .7, .8); g = np.minimum(np.abs((x + 9.7) % 3.9 - 1.95), 9); s.over(step(-np.abs(g - 1.95), -.05, -.02), (22, 18, 16), .9, -.02); s.over(step(-np.abs(np.abs(z) - 1.32), -.03, -.01), (22, 18, 16), .9, -.02); s.over(step(c.fbm(.7, 5, 6, .6), .58, .80) * .45, SALT, .93); return s.grime(.6).shade(.6)


def hazard():
    im = Image.new('RGBA', (240, 240), (0, 0, 0, 0)); d = ImageDraw.Draw(im); d.polygon([(120, 6), (234, 120), (120, 234), (6, 120)], fill=(196, 166, 52, 255), outline=(26, 24, 20, 255)); d.polygon([(120, 24), (216, 120), (120, 216), (24, 120)], outline=(26, 24, 20, 255)); d.line([(120, 62), (120, 140)], fill=(26, 24, 20, 255), width=20); d.ellipse([108, 156, 132, 180], fill=(26, 24, 20, 255)); return im


def write_():
    O = load('cont'); [O[n].data.transform(Matrix.Scale(.992, 4, (1, 0, 0))) for n in ('Shell', 'DoorA', 'DoorB', 'Inner')]   # no part may be longer than 20
    S = {'set': 'DK_ContRust'}; SK = {n: {'DK_ContRust': 'DK_Cont' + n} for n in PAINTS}; box = [BOX(0, 4.3, 0, 19.9, 8.6, 8.1)]
    c = join([dup(O['Shell'], 's'), dup(O['DoorA'], 'a'), dup(O['DoorB'], 'b')], 'All'); cull(c, down=False, n=130, res=1000); write('ContClosed', {'Body': (c, S)}, 'shut. Long side along x, doors at -x. Three paints: skins Rust, Petrol, Pale', box, tags=['cover'], kind='metal', skins=SK)
    b = join([dup(O['Shell'], 's'), dup(O['Inner'], 'i')], 'Bo'); H = [{'mesh': 'DoorA', 'at': [-9.80, 4.3, 3.66], 'axis': [0, 1, 0], 'open': 118, 'max': 265}, {'mesh': 'DoorB', 'at': [-9.80, 4.3, -3.66], 'axis': [0, 1, 0], 'open': -236, 'max': -265}]
    write('ContOpen', {'Body': (b, S), 'DoorA': (O['DoorA'], S), 'DoorB': (O['DoorB'], S)}, 'can be entered: floor y .5, 7.7 high, 7.7 wide. Base pose shut, both doors turn', [BOX(0, .25, 0, 19.9, .5, 8.1), BOX(0, 4.4, 3.95, 19.9, 7.9, .25), BOX(0, 4.4, -3.95, 19.9, 7.9, .25), BOX(9.8, 4.4, 0, .3, 7.9, 8.1), BOX(0, 8.42, 0, 19.9, .3, 8.1), BOX(-9.81, 4.3, 1.81, .16, 7.7, 3.6, part='DoorA'), BOX(-9.81, 4.3, -1.81, .16, 7.7, 3.6, part='DoorB')], H, tags=['cover'], kind='metal', skins=SK, poses={'shut': {}, 'open': {'DoorA': 1, 'DoorB': 1}, 'ajar': {'DoorA': .32}})


if __name__ == '__main__': fam.run(shape if BL else None, bake if BL else None, paint, write_ if BL else None)
