# The wheel loader of the salt yard (GOYO brings his sacks to it, a man leans on it with his phone). Same old green as the forklift, hand painted 1. Picture set DK_Loader (1024)
# Front = -z. The bucket still has salt in it. Arm and bucket are own parts.
import os, sys, math, random
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import base
from base import np
from surf import *
import fam, mach
BL = [m for m in sys.argv[1:] if m != 'paint'] or len(sys.argv) < 2
if BL: from kit import *
R_, WX, AX = 2.10, 2.45, (-3.45, 4.15)   # wheel radius, middle of the wheels, axles
G = 'green'


def body(B):
    # back: frame, engine hood, weight, fenders
    ring = lambda z, w, y0, y1, c: [(-w, y0, z), (w, y0, z), (w, y1 - c, z), (w - c, y1, z), (-w + c, y1, z), (-w, y1 - c, z)]
    B.box((0, 2.25, 3.0), (2.5, 1.3, 7.2), 'dark', skip='', k=.5); B.loft([ring(2.0, 2.0, 3.0, 6.30, .35), ring(6.4, 2.0, 3.0, 6.0, .35), ring(7.1, 1.92, 3.05, 5.72, .35), ring(7.45, 1.74, 3.2, 5.4, .30)], G, caps=(False, True)); B.box((0, 2.45, 6.95), (5.4, 1.65, 1.45), 'weight', .16, k=.9); B.box((0, 4.35, 7.46), (2.7, 1.5, .06), 'grille', skip='z', k=.9)
    for s in (-1, 1):
        for zc, a0, a1, w in ((AX[1], 12, 162, 1.55), (AX[0], 40, 150, 1.45)): B.tube([(s * WX, R_ + (R_ + .30) * math.sin(math.radians(a)), zc + (R_ + .30) * math.cos(math.radians(a))) for a in np.linspace(a0, a1, 6)], 0, G, flat=(w, .10), k=.8)
        B.box((s * 2.15, 3.05, 1.25), (1.05, 1.5, 1.5), G, .06, k=.9); B.box((s * 2.35, 1.45, .85), (1.0, .10, .9), 'plate', k=.8, tag='st'); B.box((s * 2.35, 1.95, 1.25), (.9, .9, .08), 'dark', k=.6, tag='st2'); B.box((s * 1.0, 6.98, 5.0) if s > 0 else (-1.0, 6.5, 4.6), (.02, .02, .02), 'dark', k=.2) if 0 else None
        B.tube([(s * 2.42, 4.35, -.72), (s * 2.62, 4.6, -.80), (s * 2.62, 6.9, -.80), (s * 2.18, 7.15, -.74)], .05, 'rail', 5, k=.7); B.box((s * 1.95, 5.15, -2.25), (.12, 1.5, .12), 'dark', k=.6); B.box((s * 2.0, 5.95, -2.30), (.60, .46, .36), 'dark', .04, k=.8)
    B.tube([(1.25, 5.9, 5.3), (1.25, 7.7, 5.3), (1.25, 8.05, 5.55)], .15, 'pipe', 8, k=.8); B.lathe((-1.15, 6.1, 4.6), [(.20, 0), (.20, .35), (.42, .40), (.42, .85), (.30, 1.0), (0, 1.02)], 'dark', 10, k=.8)
    # joint and front frame, tower that carries the arm
    B.cyl((0, 2.4, -.45), .42, 2.0, 'dark', 'y', 8, k=.6); B.box((0, 2.30, -2.95), (2.3, 1.5, 4.1), G, .06, k=.8)
    for s in (-1, 1): B.prism([(-.95, 2.9), (-4.6, 2.9), (-3.7, 4.0), (-2.45, 5.45), (-1.35, 5.45)], s * .78, s * 1.0, G, plane='zy', k=.8)
    [B.lathe((0, R_, z), [(0, -1.75), (.30, -1.7), (.30, -.5), (.55, -.3), (.55, .3), (.30, .5), (.30, 1.7), (0, 1.75)], 'dark', 8, 'x', k=.4, tag='axle') for z in AX]
    # cab: lower part, posts, roof, seat, wheel
    B.box((0, 5.15, 1.0), (4.2, 1.8, 3.9), G, .08, skip='', k=.85); B.box((0, 4.15, .9), (3.2, .5, 3.4), 'dark', skip='Y', k=.4)
    for s in (-1, 1): B.tube([(s * 2.0, 6.0, -.85), (s * 1.92, 9.2, -.55)], 0, 'post', flat=(.20, .20), k=.8, tag='p1'); B.tube([(s * 2.0, 6.0, 2.85), (s * 1.92, 9.2, 2.75)], 0, 'post', flat=(.20, .24), k=.8, tag='p2'); B.tube([(s * 2.0, 6.0, 1.05), (s * 1.92, 9.2, 1.05)], 0, 'post', flat=(.10, .14), k=.7, tag='p3')
    B.box((0, 9.36, 1.05), (4.6, .36, 4.5), 'roofl', .10, k=.8); [B.box((x, 9.02, z), (.52, .34, .30), 'dark', k=.8, tag='lb') for x, z in ((-1.55, -.98), (1.55, -.98), (-1.55, 3.12), (1.55, 3.12))]; B.cyl((-1.5, 9.58, 2.5), .20, .10, 'dark', 'y', 8, k=.8)
    B.box((0, 6.45, 1.75), (1.5, .4, 1.4), 'seat', .08, skip='y', k=.8); B.box((0, 7.45, 2.42), (1.4, 1.7, .3), 'seat', .08, rot=RX(8), k=.8); c = Vector((0, 7.05, .30)); Q = RX(-30); q = lambda x, y, z: tuple(c + Q @ Vector((x, y, z))); B.tube([q(.55 * math.cos(6.2832 * i / 10), 0, .55 * math.sin(6.2832 * i / 10)) for i in range(10)], .05, 'black', 4, closed=True, k=.7); B.tube([q(0, 0, 0), q(0, -1.1, 0)], .08, 'black', 5, caps=False, k=.6); B.box(q(0, 0, 0), (1.0, .05, .10), 'black', rot=Q, k=.6)


def arm(A):
    side_ = [(-1.45, 5.30), (-2.3, 5.38), (-4.6, 4.15), (-6.3, 2.45), (-7.15, 1.75), (-7.35, 1.15), (-7.0, .88), (-5.8, 1.55), (-4.2, 3.15), (-2.3, 4.55), (-1.45, 4.72)]
    for s in (-1, 1): A.prism(side_, s * 1.20, s * 1.50, G, plane='zy', k=.85); A.tube([(s * 1.10, 2.45, -2.2), (s * 1.10, 3.05, -3.7)], .20, 'dark', 7, k=.7); A.tube([(s * 1.10, 3.0, -3.6), (s * 1.12, 3.55, -4.95)], .11, 'chrome', 6, k=.7)
    A.lathe((0, 2.75, -5.35), [(.24, -1.2), (.24, 1.2)], G, 9, 'x', k=.7); A.prism([(-4.55, 5.0), (-4.95, 5.0), (-5.75, 2.15), (-5.65, 1.85), (-5.25, 1.95)], -.17, .17, G, plane='zy', k=.8); A.tube([(0, 2.05, -5.55), (0, 2.45, -7.05)], 0, 'dark', flat=(.26, .30), k=.7); A.tube([(0, 4.85, -1.9), (0, 4.95, -3.5)], .22, 'dark', 7, k=.7); A.tube([(0, 4.95, -3.4), (0, 4.90, -4.75)], .12, 'chrome', 6, k=.7)


OUTER = [(-10.30, .10), (-8.6, .06), (-7.75, .35), (-7.28, 1.1), (-7.28, 2.2), (-7.68, 3.1), (-8.35, 3.68)]; INNER = [(-10.30, .20), (-8.62, .20), (-7.88, .46), (-7.42, 1.15), (-7.42, 2.15), (-7.80, 3.0), (-8.42, 3.54)]


def bucket(B):
    X = 3.82; a, b = (lambda z, y: (-X, y, z)), (lambda z, y: (X, y, z)); B.rim(OUTER, a, b, 'bucket', 'out', closed=False, smooth=True, k=.72); B.rim(INNER, a, b, 'bright', 'in', closed=False, smooth=True, k=.80); B.sheet([a(*OUTER[-1]), b(*OUTER[-1]), b(*INNER[-1]), a(*INNER[-1])], 'bucket', k=.8, look=(0, 1, -.6))
    for s in (-1, 1): B.prism(OUTER, s * 3.80, s * 3.90, 'bucket', plane='zy', k=.8); B.prism([(-7.32, .72), (-7.32, 1.95), (-7.0, 1.55), (-6.92, 1.15), (-7.0, .82)], s * 1.02, s * 1.18, 'bucket', plane='zy', k=.7, tag='lug')
    B.box((0, .14, -10.30), (7.8, .12, .55), 'edge', k=.8); [B.box((-3.45 + i * 1.15, .17, -10.62), (.26, .16, .40), 'edge', k=.8, tag='tooth') for i in range(7)]


def load_(S):
    """salt that was left in the bucket"""
    r = random.Random(3); n = lambda x, z, f, k: float(fl.fbm(np.float32([[x * f, 0, z * f]]), 1., 4, .5, k)[0]) - .5; h = lambda x, z: .24 + 1.45 * step(np.float32((z + 10.1) / 2.2), 0., 1.) * max(0, 1 - (abs(x) / 3.9) ** 4) ** .5 + .5 * n(x, z, .7, 3)
    S.grid(lambda u, v: ((u - .5) * 7.58, float(max(.21, h((u - .5) * 7.58, -9.95 + v * 2.42))) if 0 < v else .205, -9.95 + v * 2.42), 12, 5, 'salt', k=.9); q = S.f; vv = S.v; a, b, c = (Vector(vv[i]) for i in q[0][:3])
    if (b - a).cross(c - a).y < 0: S.f = [t[::-1] for t in S.f]; S.uv = [t[::-1] for t in S.uv]


def wheel(W):
    W.lathe((0, 0, 0), [(R_ * .56, -.60), (R_ * .88, -.74), (R_, -.52), (R_, .52), (R_ * .88, .74), (R_ * .56, .60)], 'tyre', 18, 'x'); W.lathe((0, 0, 0), [(R_ * .57, .61), (R_ * .50, .22), (R_ * .30, .10)], 'hub', 18, 'x', k=.9); W.lathe((0, 0, 0), [(R_ * .30, .10), (R_ * .27, .40), (0, .44)], 'hub', 12, 'x', k=.9); W.lathe((0, 0, 0), [(0, -.55), (R_ * .57, -.60)], 'dark', 12, 'x', k=.4)


def lamps(O):
    s = Shape(); [s.box((x * 2.0, 5.95, -2.49), (.50, .36, .04), 'lamp', skip='ZxXyY', k=1.) for x in (-1, 1)]; [s.box((x, 9.02, -1.14), (.44, .26, .04), 'lamp', skip='ZxXyY', k=1.) for x in (-1.55, 1.55)]; O['Lamps'] = s; s = Shape(); s.lathe((-1.5, 9.62, 2.5), [(.17, 0), (.17, .24), (.10, .36), (0, .38)], 'beacon', 8); O['Beacon'] = s


def panes(O):
    s = Shape(); T = lambda p: [s.sheet(p, 'glass', look=n) for n in ((1, 0, 0), (-1, 0, 0))]; F = lambda p: [s.sheet([(x, y, z + .01 * k) for x, y, z in p], 'glass', look=(0, 0, k)) for k in (1, -1)]
    F([(-1.9, 6.05, -.86), (1.9, 6.05, -.86), (1.84, 9.18, -.56), (-1.84, 9.18, -.56)]); F([(-1.9, 6.05, 2.86), (1.9, 6.05, 2.86), (1.84, 9.18, 2.76), (-1.84, 9.18, 2.76)])
    for q in (-1, 1): [s.sheet([(q * (x + .01 * k), y, z) for x, y, z in ((2.0, 6.05, -.8), (2.0, 6.05, 2.8), (1.93, 9.18, 2.7), (1.93, 9.18, -.5))], 'glass', look=(q * k, 0, 0)) for k in (1, -1)]
    O['Glass'] = s


SET_ = ('Body', 'Arm', 'Bucket', 'Load', 'Wheel', 'Lamps', 'Beacon')


def shape():
    reset(); S = {}
    for n, f in (('Body', body), ('Arm', arm), ('Bucket', bucket), ('Load', load_), ('Wheel', wheel)): q = Shape(); f(q); S[n] = q
    lamps(S); panes(S); O = {n: s.obj(n, 40) for n, s in S.items()}; cull(O['Body'], n=140, res=900); cull(O['Arm'], n=80, down=True); cull(O['Bucket'], [O['Load']], n=120, down=True); print({n: tris(o) for n, o in O.items()})
    if 'draft' in sys.argv: draft('loader', [O[n] for n in O if n != 'Wheel'] + wheels(O)); return
    pack([O[n] for n in SET_], 1024, 3); save('loader')


def wheels(O): return [moved(O['Wheel'], f"Wheel{'FR'[i]}{'R' if s > 0 else 'L'}", s * WX, R_, z, ID3 if s > 0 else RY(180)) for i, z in enumerate(AX) for s in (1, -1)]
def bake(): O = load('loader'); buffers('loader', [[O['Body'], O['Arm']], [O['Bucket'], O['Load']]] + [[O[n]] for n in SET_[4:]], extra={0: wheels(O)}, wear=.10)


def paint():
    T = Set('loader'); g = (62, 98, 86)
    def green(c): return painted(c, g, .48, .46, 5.5, 3, .5, (150, 150, 142), foot=2.6, dust=.5, run=.7, primer=(120, 112, 98), grime=.65)
    def tyre(c):
        P = c.P; r = np.hypot(P[:, 1], P[:, 2]); a = np.arctan2(P[:, 2], P[:, 1]); s = rubber(c, (38, 37, 36), .88, 0, .2, shade=.5); x = P[:, 0]; tr = step(r, R_ * .90, R_ * .93); bar = step(np.sin(a * 13 + np.sign(x) * np.abs(x) * 2.6 + np.sign(x) * .8), .10, .32) * step(np.abs(x), .06, .12); m = (1 - bar) * tr; s.H -= .10 * m; s.mul(1 - .55 * m); s.over(np.clip(.25 + 1.2 * (c.fbm(1.3, 5, 6, .6) - .35), 0, 1) * (.30 + .45 * m), SALT, .94); return s
    def bucketp(c): s = painted(c, g, .5, .72, 5, 6, .9, (156, 156, 150), dust=.4, run=.7, foot=1.5, grime=.6, bare=.5); return s
    def bright(c): s = steel(c, (128, 128, 125), .34, .5, .5, .4, .5, seed=7); s.scratch(.9, (180, 180, 176), 4, 5); q = step(-c.P[:, 1], -1.6, -.2) * step(c.fbm(1.1, 5, 9, .6), .36, .60); s.over(q * .8, (212, 209, 201), .92, .01); return s
    def grille(c): s = painted(c, (44, 47, 48), .5, .4, 3, 4, .3, dust=.4); t = np.abs(((c.P[:, 1] / .13) % 1) - .5); s.H -= .04 * step(-t, -.30, -.16); s.mul(1 - .55 * step(-t, -.30, -.16)); return s
    def salt(c): return raw_salt(c, (224, 221, 213))
    T.paint({'green': green, 'weight': lambda c: painted(c, (52, 84, 74), .54, .5, 5, 4, .7, foot=2.2, dust=.5, bare=.4), 'dark': lambda c: painted(c, (42, 44, 45), .55, .5, 3.6, 5, .4, dust=.4, foot=2.0), 'post': lambda c: painted(c, (40, 42, 43), .5, .36, 3.6, 5, .5, dust=.2), 'roofl': lambda c: painted(c, (66, 100, 88), .55, .4, 5, 7, .4, dust=.55), 'plate': lambda c: mach.checker(c, .3), 'rail': lambda c: steel(c, (104, 104, 102), .4, .5, .6, .4, .1), 'pipe': lambda c: steel(c, (78, 66, 58), .7, .9, .1, .6, .1), 'grille': grille, 'seat': mach.seat, 'black': lambda c: plastic(c, (30, 30, 31), .55),
             'chrome': lambda c: steel(c, (150, 154, 156), .2, .1, .2, .6, 0), 'bucket': bucketp, 'bright': bright, 'edge': lambda c: steel(c, (142, 142, 139), .3, .3, .7, .4, .2), 'salt': salt, 'tyre': tyre, 'hub': lambda c: painted(c, (150, 146, 132), .5, .55, 3, 7, dust=.3, grime=.85), 'lamp': lambda c: lens(c, (214, 210, 194), .12, .01), 'beacon': lambda c: lens(c, (196, 104, 24), .18, .01)})
    for sg in (1, -1): T.stamp(text('1', 300, 'sans'), (sg * 2.0, 4.6, 4.9), (0, 0, -sg), (0, 1, 0), .66, None, .25, (206, 200, 180), .9, .6, .002, 'Body', .30, 3); T.groove([(sg * 2.0, y, z) for z, y in ((2.5, 3.3), (2.5, 5.75), (6.3, 5.5), (6.3, 3.3))], .045, .03, .7, True, 'Body'); [T.groove([(sg * 2.0, 3.65 + i * .20, 5.5), (sg * 2.0, 3.65 + i * .20, 6.1)], .05, .04, .85, only='Body') for i in range(6)]
    T.stamp(text('KEEP OFF THE ARM', 90, 'sans'), (1.5, 3.62, -4.62), (0, .72, -.69), (0, .69, .72), 1.5, None, .2, (206, 200, 180), .8, .6, 0, 'Arm', .34, 4) if 0 else None
    T.bumps([(sg * (WX - WX), R_ * .39 * math.cos(t), R_ * .39 * math.sin(t)) for sg in (1,) for t in np.arange(8) * math.pi / 4], .08, .04, .5, (80, 70, 60), 'Wheel', .5) if 0 else None
    T.save('DK_Loader')


def write_():
    O = load('loader'); S = {'set': 'DK_Loader'}; m = {n: (O[n], S) for n in ('Body', 'Arm', 'Bucket', 'Lamps', 'Beacon')}; m['Salt'] = (O['Load'], S); m['Glass'] = (O['Glass'], {'color': [26, 30, 32], 'material': 'Glass', 'transparency': .5, 'rough': .08})
    for w in wheels(O): m[w.name] = (w, S)
    H = [{'mesh': 'Arm', 'at': [0, 5.05, -1.75], 'axis': [1, 0, 0], 'open': 42, 'with': ['Bucket', 'Salt']}, {'mesh': 'Bucket', 'at': [0, 1.25, -7.1], 'axis': [1, 0, 0], 'open': -48, 'with': ['Salt']}] + [{'mesh': f"Wheel{'FR'[i]}{q}", 'at': [s * WX, R_, z], 'axis': [1, 0, 0], 'spin': True} for i, z in enumerate(AX) for s, q in ((1, 'R'), (-1, 'L'))]
    write('Loader', m, 'wheel loader of the salt yard, a rest of salt in the bucket. Arm lifts Bucket and Salt, Bucket tips. Lamps and Beacon become Neon when they burn', [BOX(0, 3.2, 3.2, 6.6, 6.4, 9.0), BOX(0, 7.8, 1.2, 4.8, 3.6, 4.6), BOX(0, 2.6, -4.2, 5.4, 3.4, 6.0), BOX(0, 1.9, -9.0, 7.8, 3.6, 3.6)], H, [{'name': 'Lamp', 'at': [s * 1.55, 9.0, -1.3], 'dir': [0, -.35, -1], 'kind': 'spot', 'angle': 80, 'range': 50, 'color': [255, 236, 200], 'mesh': 'Lamps'} for s in (-1, 1)] + [{'name': 'Beacon', 'at': [-1.5, 9.95, 2.5], 'kind': 'point', 'range': 22, 'color': [255, 150, 40], 'mesh': 'Beacon'}], ['vehicle', 'cover'], 'metal', 'middle on the ground, front = -z', {'Seats': {'Driver': [0, 6.65, 1.6]}, 'WheelRadius': R_}, poses={'down': {}, 'lifted': {'Arm': 1}})


if __name__ == '__main__': fam.run(shape if BL else None, bake if BL else None, paint, write_ if BL else None)
