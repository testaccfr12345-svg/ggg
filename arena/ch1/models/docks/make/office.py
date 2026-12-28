# Work office and small technical things: desk, chair, locker, radio, clock, lamps, guard camera, alarm horn, the charge. Picture set DK_Office (1024)
# Second hand things of a port office: cream and grey enamel, worn through where hands go. The clock has loose hands, so a mission can set the time.
import os, sys, random, math
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import base
from base import np
from surf import *
import fam
import paint as PT
from PIL import ImageFilter
BL = [m for m in sys.argv[1:] if m != 'paint'] or len(sys.argv) < 2
if BL: from kit import *


def desk(D):
    """6.2 x 2.95 x 2.9, drawers to +z"""
    D.box((0, 2.82, 0), (6.2, .16, 2.9), 'top', .03); D.box((0, 2.72, 1.42), (6.1, .10, .06), 'steelt', k=.8)
    for x in (-2.18, 2.18):
        D.box((x, 1.55, 0), (1.70, 2.36, 2.62), 'desk', skip='yYZ', k=.9); [D.box((x + s * .82, 1.55, 1.30), (.06, 2.36, .06), 'desk', skip='yYz', k=.7, tag='edge') for s in (1, -1)]; D.box((x, .40, 1.29), (1.62, .10, .08), 'desk', skip='yz', k=.7)
        for s in (1, -1): [D.box((x + s * .72, .18, z), (.16, .38, .16), 'black', skip='Y', k=.8, tag='leg') for z in (-1.15, 1.15)]
    D.box((0, 1.85, -1.24), (2.7, 1.75, .06), 'desk', skip='yYxX', k=.8)
    for y, h in ((2.42, .50), (1.86, .56), (1.02, 1.06)): D.box((-2.18, y, 1.335), (1.56, h - .05, .07), 'desk', skip='z', k=1.0); D.box((-2.18, y + h * .20, 1.40), (.62, .10, .07), 'chrome', skip='z', k=1.1, tag='pull')
    D.box((2.18, 1.30, 1.335), (1.56, 1.62, .07), 'desk', skip='z'); D.cyl((1.58, 1.62, 1.40), .055, .06, 'chrome', 'z', 7, k=1.1)
    # on it: blotter, tray with papers, mug, files
    D.sheet([(-1.1, 2.912, 1.15), (1.0, 2.912, 1.18), (.98, 2.912, -.18), (-1.12, 2.912, -.2)], 'blotter', k=1.2, look=(0, 1, 0)); D.box((-2.35, 3.0, -.55), (1.0, .06, 1.35), 'black', k=.8); D.box((-2.34, 3.09, -.55), (.86, .14, 1.18), 'paper', rot=RY(3), skip='y', k=1.2); D.lathe((1.62, 2.90, .72), [(.15, 0), (.16, .36), (.145, .36), (.13, .06), (0, .06)], 'mug', 10, k=1.4); D.tube([(1.77, 3.18, .72), (1.88, 3.16, .72), (1.88, 3.0, .72), (1.77, 2.98, .72)], .022, 'mug', 4, k=1.2)
    D.box((2.40, 3.02, -.72), (1.0, .22, 1.3), 'folder', rot=RY(-8), skip='y', k=1.1); D.box((2.36, 3.18, -.70), (.98, .10, 1.28), 'folder2', rot=RY(6), skip='y', k=1.1)


def drawer(D): D.box((2.18, 2.42, 1.335), (1.56, .45, .07), 'desk', skip=''); D.box((2.18, 2.52, 1.40), (.62, .10, .07), 'chrome', skip='z', k=1.1); D.box((2.18, 2.28, .20), (1.44, .05, 2.2), 'desk', skip='y', k=.6); [D.box((2.18 + s * .71, 2.40, .20), (.04, .30, 2.2), 'desk', k=.5, tag='side') for s in (1, -1)]; D.box((2.18, 2.40, -.88), (1.44, .30, .04), 'desk', k=.5); D.box((2.05, 2.33, .45), (.95, .05, 1.2), 'paper', rot=RY(5), skip='y', k=.9)


def chair(C):
    """swivel chair, sits to +z"""
    for i in range(5):
        a = i * 72 + 18; Q = RY(a); C.prism([(.10, .62), (1.05, .36), (1.12, .26), (1.02, .24), (.10, .42)], -.07, .07, 'chrome', rot=Q, k=.9, tag='arm'); e = Q @ Vector((1.05, 0, 0)); C.cyl((e.x, .13, e.z), .13, .16, 'black', 'x', 8, rot=RY(a + 30), k=.8, tag='roll'); C.box((e.x, .24, e.z), (.10, .10, .10), 'black', k=.6, tag='fork')
    C.cyl((0, .95, 0), .085, 1.0, 'chrome', 'y', 8, k=.8); C.cyl((0, .72, 0), .14, .46, 'black', 'y', 8, k=.8); C.box((0, 1.50, -.05), (.95, .10, .95), 'black', k=.7)
    rg = lambda y, a, b, r: [(x * a + 0, y, z * b) for x, z in [(math.copysign(abs(math.cos(t)) ** .5, math.cos(t)), math.copysign(abs(math.sin(t)) ** .5, math.sin(t))) for t in [2 * math.pi * i / 14 for i in range(14)]]]
    C.loft([rg(1.54, .78, .76, 0), rg(1.60, .84, .82, 0), rg(1.82, .85, .84, 0), rg(1.94, .74, .72, 0)], 'vinylb'); q = lambda p: tuple(Vector((0, 2.92, -.86)) + RX(-9) @ Vector((p[0], p[2] * .0 + p[1], p[2])))
    bk = lambda z, a, b: [q((x * a, y * b, z + .10 * (1 - x * x) * -1)) for x, y in [(math.copysign(abs(math.cos(t)) ** .55, math.cos(t)), math.copysign(abs(math.sin(t)) ** .55, math.sin(t))) for t in [2 * math.pi * i / 14 for i in range(14)]]]
    C.loft([bk(-.10, .70, .62), bk(-.04, .78, .70), bk(.12, .77, .69), bk(.19, .66, .58)], 'vinylb'); C.tube([(0, 1.52, -.45), (0, 1.60, -.98), (0, 2.1, -1.06), (0, 3.0, -.98)], 0, 'black', flat=(.22, .07), k=.8)
    C.tube([(.80, 1.60, -.35), (.98, 1.85, -.35), (.98, 2.35, -.35), (.98, 2.42, -.25), (.98, 2.42, .45)], .045, 'chrome', 5, k=.8); C.box((.98, 2.47, .10), (.20, .10, .85), 'black', .03, k=.9)   # only the right arm rest is left


def locker(L):
    """two doors, 3.3 x 6.4 x 1.7, front +z"""
    w, h, d, y0 = 3.3, 6.1, 1.66, .30; L.box((0, y0 + h / 2, 0), (w, h, d), 'locker', skip='Zy', k=.75)
    for x in (-w / 2 + .05, 0, w / 2 - .05): L.box((x, y0 + h / 2, d / 2 - .02), (.10, h, .06), 'locker', skip='yYz', k=.9, tag='fr')
    for y in (y0 + .05, y0 + h - .05): L.box((0, y, d / 2 - .02), (w, .10, .06), 'locker', skip='xXz', k=.9, tag='fr2')
    for s in (1, -1): [L.box((s * (w / 2 - .12), .15, z), (.14, .30, .14), 'black', skip='Y', k=.7, tag='lg') for z in (-.7, .7)]
    I = 'lockin'; b = -d / 2 + .02
    for x0, x1 in ((-w / 2 + .03, -.02), (.02, w / 2 - .03)):
        t = 'in'; L.sheet([(x0, y0 + .03, b), (x1, y0 + .03, b), (x1, y0 + h - .03, b), (x0, y0 + h - .03, b)], I, k=.55, look=(0, 0, 1), tag=t); L.sheet([(x0, y0 + .03, b), (x0, y0 + h - .03, b), (x0, y0 + h - .03, .8), (x0, y0 + .03, .8)], I, k=.5, look=(1, 0, 0), tag=t + 's'); L.sheet([(x1, y0 + .03, b), (x1, y0 + h - .03, b), (x1, y0 + h - .03, .8), (x1, y0 + .03, .8)], I, k=.5, look=(-1, 0, 0), tag=t + 's')
        L.sheet([(x0, y0 + .04, b), (x1, y0 + .04, b), (x1, y0 + .04, .8), (x0, y0 + .04, .8)], I, k=.5, look=(0, 1, 0), tag=t + 'f'); L.box(((x0 + x1) / 2, 5.15, 0), (x1 - x0, .05, 1.55), 'lockin', k=.55, tag=t + 'sh'); L.tube([(x0, 4.95, .1), (x1, 4.95, .1)], .03, 'chrome', 5, caps=False, k=.6, tag='bar')
    for x in (.35, .75): L.tube([(x, 4.93, .1), (x, 4.80, .1), (x - .30, 4.62, .1), (x + .30, 4.62, .1), (x, 4.80, .1)], .014, 'chrome', 3, k=.6, tag='hanger')


def lockdoor(L, s):
    a, b = sorted((s * .055, s * 1.60)); L.box(((a + b) / 2, .30 + 3.05, .835), (b - a - .02, 5.92, .05), 'locker', k=1.0); x = s * .22; L.box((x, 3.35, .885), (.16, .52, .05), 'chrome', skip='z', k=1.1); L.box((x, 3.42, .925), (.06, .22, .05), 'black', k=1.0); L.box((s * .84, 5.55, .868), (.62, .26, .02), 'chrome', skip='z', k=1.2)


def radio(R):
    """port radio, front +z"""
    R.box((0, .42, 0), (1.75, .76, 1.15), 'radio', .04); R.sheet([(-.83, .09, .582), (.83, .09, .582), (.83, .75, .582), (-.83, .75, .582)], 'face', k=1.9, look=(0, 0, 1)); [R.box((x, .03, z), (.16, .06, .16), 'black', skip='Y', k=.6, tag='ft') for x in (-.7, .7) for z in (-.42, .42)]
    for x, y, r in ((.62, .50, .10), (.36, .26, .055), (.55, .26, .055), (.74, .26, .055)): R.cyl((x, y, .64), r, .12, 'black', 'z', 10, r2=r * .88, k=1.3)
    for x in (-.86, .86): R.tube([(x, .20, .42), (x, .20, .74), (x, .66, .74), (x, .66, .42)], .028, 'chrome', 4, k=.9)
    R.tube([(-.74, .18, .60), (-.95, .12, .85), (-1.12, .05, .98), (-1.35, .04, .78), (-1.42, .06, .52)], .035, 'cord', 5, k=1.0); R.lathe((-1.45, 0, .25), [(.30, 0), (.30, .05), (.24, .10), (.05, .12), (.04, .62)], 'black', 10, k=1.1); R.lathe((-1.45, .76, .30), [(.0, -.20), (.12, -.16), (.14, .0), (.12, .10), (0, .16)], 'grid', 9, 'z', RX(-28), k=1.4)


def clock(C): C.lathe((0, 0, 0), [(.60, .02), (.62, .10), (.60, .17), (.545, .18), (.54, .12)], 'black', 24, 'z', k=1.3); C.lathe((0, 0, 0), [(.545, .12), (0, .12)], 'dial', 24, 'z', k=1.9)
def hand(l, w, z): return lambda C: C.prism([(-w, -.10), (w, -.10), (w * .55, l), (-w * .55, l)], z, z + .012, 'black', k=1.0, caps='Z')


def hanglamp(L):
    """pivot = light. Hangs 4 studs under its hook"""
    L.lathe((0, 0, 0), [(1.02, -.16), (1.06, -.10), (1.0, .02), (.80, .34), (.52, .62), (.40, .74), (.38, 1.22), (.28, 1.36), (0, 1.38)], 'enamel', 18); L.lathe((0, 0, 0), [(1.0, -.12), (.96, .0), (.77, .30), (.50, .56), (.20, .60)][::-1], 'lampin', 18, k=.9); L.box((0, 1.52, 0), (.12, .34, .30), 'steelt', k=.9)
    for i in range(6): L.box((0, 1.80 + i * .36, 0), (.17 if i % 2 else .045, .40, .045 if i % 2 else .17), 'chainb', k=.9, tag='link')
    L.tube([(0, 3.7, 0), (0, 4.0, 0)], .035, 'steelt', 5, k=.8); L.tube([(.14, 1.30, 0), (.26, 2.1, .02), (.10, 3.2, .05), (.12, 4.0, 0)], .028, 'black', 4, k=.7)
    for a in (0, 90): L.tube([(math.cos(math.radians(a + 180 * s)) * r, y, math.sin(math.radians(a + 180 * s)) * r) for s, r, y in ((0, 1.0, -.12), (0, .72, -.34), (0, 0.001, -.42), (1, .72, -.34), (1, 1.0, -.12))], .022, 'steelt', 4, k=.7, tag='guard')


def flood(F):
    """pivot = light, wall at z -1.35, looks to +z and 28 degrees down"""
    Q = RX(28); q = lambda x, y, z: tuple(Q @ Vector((x, y, z))); F.box(q(0, 0, -.20), (1.75, 1.25, .34), 'dark', .06, rot=Q); F.box(q(0, 0, .02), (1.95, 1.45, .12), 'grey', .03, rot=Q, skip='Z'); F.sheet([q(x, y, .075) for x, y in ((-.97, -.72), (.97, -.72), (.97, .72), (-.97, .72))], 'grey', k=.9, look=Q @ Vector((0, 0, 1))); [F.box(q(-.72 + i * .24, 0, -.46), (.05, 1.1, .24), 'dark', rot=Q, skip='Z', k=.7, tag='fin') for i in range(7)]
    F.tube([q(-.95, 0, -.12), q(-1.10, 0, -.12), (-1.10, .10, -.75), (-.55, .10, -1.05), (.55, .10, -1.05), (1.10, .10, -.75), q(1.10, 0, -.12), q(.95, 0, -.12)], 0, 'steelt', flat=(.05, .16), k=.8); F.box((0, .10, -1.18), (.34, .34, .34), 'steelt', skip='z', k=.8); F.box((0, .10, -1.33), (.70, 1.0, .05), 'steelt', skip='z', k=.8); F.tube([q(.5, .4, -.40), (.55, .9, -.95), (.30, 1.4, -1.28)], .035, 'black', 4, k=.7)


def camera_foot(F): F.box((0, 0, .04), (.62, 1.1, .08), 'grey', skip='z', k=.9); F.box((0, -.10, .60), (.22, .22, 1.1), 'grey', skip='z'); F.tube([(0, -.50, .08), (0, -.18, .75)], .06, 'grey', 5, k=.8); F.cyl((0, .10, 1.22), .19, .34, 'dark', 'y', 10); F.tube([(.10, .40, .08), (.18, .55, .50), (.10, .50, 1.05)], .035, 'black', 4, k=.8)


def camera_head(H):
    """turns about y at (0, 0, 1.22), looks to +z and 14 degrees down"""
    Q = RX(14); c = Vector((0, .58, 1.22)); q = lambda x, y, z: tuple(c + Q @ Vector((x, y, z))); H.cyl((0, .34, 1.22), .15, .16, 'dark', 'y', 10, k=.9); H.box(q(0, 0, .22), (.56, .52, 1.80), 'white', .06, rot=Q); r = [(-.36, -.10), (-.36, .24), (-.28, .33), (.28, .33), (.36, .24), (.36, -.10)]; H.prism([(x, y) for x, y in r] + [(x * .93, y - .03) for x, y in r[::-1]], -.80, 1.42, 'white', at=tuple(c), rot=Q); H.box(q(0, 0, 1.13), (.44, .40, .05), 'dark', rot=Q, skip='z'); H.lathe(q(0, 0, 1.14), [(.17, 0), (.17, .10), (.13, .10), (.12, .02), (0, .02)], 'black', 12, 'z', Q, k=1.5); H.lathe(q(0, 0, 1.165), [(.12, .0), (.07, .035), (0, .05)], 'glass', 10, 'z', Q, k=1.6); H.tube([q(0, -.16, -.68), q(0, -.42, -.80), (0, .30, 1.0)], .04, 'black', 4, k=.8)


def horn(H):
    H.box((0, 0, .06), (.95, 1.25, .12), 'red', skip='z'); H.box((0, -.10, .32), (.66, .80, .42), 'red', .05); H.lathe((0, -.10, .50), [(.16, 0), (.20, .20), (.30, .42), (.50, .60), (.66, .68), (.68, .72), (.62, .71), (.46, .62), (.26, .44), (.12, .24), (0, .20)], 'red', 18, 'z', k=1.1); H.tube([(-.30, .42, .15), (-.30, .72, .12), (-.10, 1.0, .06)], .04, 'black', 4, k=.8); H.box((0, .42, .22), (.34, .22, .28), 'dark', k=.9)


def charge(C):
    """a plain grey block in tape with a kitchen timer and two wires"""
    C.box((0, .23, 0), (1.05, .46, .72), 'clay', .06); C.box((-.24, .235, 0), (.20, .49, .75), 'tape', k=1.3); C.box((.26, .235, 0), (.17, .485, .745), 'tape', k=1.3, rot=RY(3)); C.box((.0, .50, .02), (.52, .12, .36), 'timer', .02, k=1.8); [C.cyl((-.15 + i * .10, .575, .12), .032, .04, 'black', 'y', 6, k=1.6) for i in range(3)]; C.tube([(.24, .52, .10), (.40, .60, .16), (.50, .48, .22), (.46, .34, .36)], .016, 'red', 3, k=1.4); C.tube([(.24, .52, -.06), (.44, .64, -.10), (.55, .46, -.16), (.50, .30, -.30)], .016, 'black', 3, k=1.4)


UNITS = {'Desk': desk, 'Drawer': drawer, 'Chair': chair, 'Locker': locker, 'LockL': lambda s: lockdoor(s, -1), 'LockR': lambda s: lockdoor(s, 1), 'Radio': radio, 'Clock': clock, 'HandH': hand(.30, .024, .135), 'HandM': hand(.44, .018, .150), 'HangLamp': hanglamp, 'Flood': flood, 'CamFoot': camera_foot, 'CamHead': camera_head, 'Horn': horn, 'Charge': charge}


def lights_():
    o = {}; Q = RX(28); s = Shape(); s.lathe((0, .16, 0), [(0, -.24), (.22, -.20), (.30, -.06), (.28, .08), (.16, .24), (.10, .40)], 'glow', 12); o['HangGlow'] = s; s = Shape(); s.sheet([tuple(Q @ Vector((x, y, .085))) for x, y in ((-.84, -.58), (.84, -.58), (.84, .58), (-.84, .58))], 'glow', look=Q @ Vector((0, 0, 1))); o['FloodGlow'] = s
    c = Vector((0, .58, 1.22)); Q2 = RX(14); s = Shape(); s.lathe(tuple(c + Q2 @ Vector((.20, -.16, 1.15))), [(.032, 0), (.032, .04), (0, .055)], 'glow', 7, 'z', Q2); o['CamLed'] = s; s = Shape(); s.lathe((0, .52, .36), [(.20, 0), (.20, .22), (.13, .34), (0, .37)], 'glow', 10); o['HornLamp'] = s
    s = Shape(); s.sheet([(-.20, .562, -.12), (.16, .562, -.12), (.16, .562, .04), (-.20, .562, .04)], 'screen', [(0, 0), (.36, 0), (.36, .16), (0, .16)], look=(0, 1, 0)); o['Screen'] = s; s = Shape(); s.lathe((.21, .56, -.10), [(.026, 0), (.026, .02), (0, .035)], 'glow', 6); o['ChLed'] = s; return o


def shape():
    reset(); O = {}
    for n, f in UNITS.items(): s = Shape(); f(s); O[n] = s.obj(n)
    for n, s in lights_().items(): O[n] = s.obj(n)
    cull(O['Desk'], [O['Drawer']], n=120); cull(O['Chair'], n=100, down=True); cull(O['Charge'], n=60); print({n: tris(o) for n, o in O.items()}); pack([O[n] for n in UNITS], 1024, 3); save('office')


def bake(): O = load('office'); buffers('office', [[O['Desk'], O['Drawer']]] + [[O[n]] for n in ('Chair',)] + [[O['Locker']], [O['LockL']], [O['LockR']]] + [[O[n]] for n in list(UNITS)[6:]], wear=.075, round_=.04)


def paint():
    T = Set('office'); cream = (168, 162, 142)
    en = lambda col, ch=.34, seed=1, **k: (lambda c: painted(c, col, .40, ch, 3.6, seed, .45, dust=.35, run=.35, foot=k.get('foot', 0), primer=k.get('primer'), grime=.6))
    T.paint({'desk': en((112, 118, 114), .34, 2, foot=.6), 'top': top, 'steelt': lambda c: steel(c, (112, 114, 114), .4, .4, .4), 'chrome': lambda c: steel(c, (152, 154, 152), .24, .24, .3, .6, .2, scratch=.4), 'black': lambda c: plastic(c, (33, 33, 34), .55, .35, .4, .35), 'blotter': blotter, 'paper': papers, 'mug': lambda c: plastic(c, (176, 168, 146), .25, .2, .6, .1), 'folder': lambda c: flat(c, (150, 126, 78), .8), 'folder2': lambda c: flat(c, (96, 112, 104), .8), 'vinylb': vinylb,
             'locker': en((104, 122, 124), .40, 4, foot=.9, primer=(150, 146, 132)), 'lockin': en((92, 106, 106), .30, 6), 'radio': en((74, 78, 76), .30, 7), 'face': lambda c: Coat(c, (52, 54, 53), .5).clouds(.05, 3), 'cord': cord, 'grid': lambda c: Coat(c, (90, 92, 92), .4).mul(.7 + .5 * step(np.abs(np.sin(c.P[:, 0] * 90) * np.sin(c.P[:, 1] * 90)), .2, .6)[:, None]), 'dial': lambda c: Coat(c, (206, 202, 186), .6).clouds(.05, 1).spots(.3, tile=1.5).grime(.6, streak=0).shade(.5), 'enamel': en((52, 74, 66), .34, 9), 'lampin': lambda c: Coat(c, (206, 200, 180), .4).clouds(.08, 1.4).grime(.6, streak=0).rust(.25).shade(.3), 'chainb': lambda c: steel(c, (96, 98, 98), .4, .5, .4),
             'dark': en((46, 48, 49), .34, 11), 'grey': en((134, 138, 138), .36, 12), 'white': en((176, 174, 164), .30, 13), 'glass': lambda c: Coat(c, (22, 26, 38), .06), 'red': en((134, 32, 26), .32, 14), 'clay': clay, 'tape': ducttape, 'timer': lambda c: plastic(c, (58, 60, 60), .5, .4, .4, .1)})
    a = 'Clock'; T.stamp(clockface(), (0, 0, .12), (1, 0, 0), (0, 1, 0), 1.06, None, .05, None, 1, None, 0, a, 0, 0, .3); T.stamp(radioface(), (0, .42, .59), (1, 0, 0), (0, 1, 0), 1.66, .66, .05, None, 1, .45, 0, 'Radio', 0, 0, .3)
    for n, s, t in (('LockL', -1, '14'), ('LockR', 1, '15')): # air slots, number
        for i in range(5): [T.tint(lambda P, N, y=y + i * .13, s=s: (step(-np.abs(P[:, 0] - s * .84), -.46, -.44) * step(-np.abs(P[:, 1] - y), -.034, -.018) * (N[:, 2] > .5), (14, 14, 14), .9), n) for y in (.75, 4.75)]
        T.stamp(text(t, 90, 'sans'), (s * .84, 5.55, .88), (1, 0, 0), (0, 1, 0), .24, None, .05, (30, 30, 30), .9, .5, 0, n, .2, 2)
    T.height(lambda P, N: .06 * step(-np.hypot((P[:, 0] - .95) / .55, (P[:, 1] - 2.0) / .8), -1, 0) * -1, 'LockR')
    T.stamp(text(['CAM 2'], 80, 'sans'), (.29, .58, 1.3), (0, 0, -1), (0, 1, 0), .52, None, .12, (60, 60, 60), .8, None, 0, 'CamHead', .25, 3); T.groove([(-.70, 2.58, 1.37), (.70, 2.58, 1.37)], .01, .005, .1, only='Drawer')
    for y in (2.13, 1.56): T.groove([(-2.95, y, 1.31), (-1.4, y, 1.31)], .03, .03, .8, only='Desk')
    T.save('DK_Office')


def top(c): s = Coat(c, (112, 98, 78), .42).photo(pic(PH('plywood')), 3, .3).clouds(.10, .8); s.over(step(c.N[:, 1], .5, .9) * step(-np.hypot(c.P[:, 0], c.P[:, 2] - .9), -2.0, -.4) * .4, (140, 128, 106), .6); s.scratch(.5, (150, 138, 114), 3, 2); e = np.hypot(c.P[:, 0] - 1.9, c.P[:, 2] - .3); s.over(step(-np.abs(e - .19), -.022, -.006) * .6 * (c.N[:, 1] > .5), (52, 40, 30)); return s.grime(.4, streak=0).dust(.25, (150, 144, 132)).shade(.5)


def blotter(c): s = Coat(c, (62, 82, 72), .85).clouds(.06, 2); p = c.P; r = random.Random(3); m = np.abs(np.sin(p[:, 0] * 5.1 + np.sin(p[:, 2] * 7) * .7)) * np.abs(np.sin(p[:, 2] * 4.3)); s.over(step(c.fbm(2, 5, 4, .6), .60, .70) * .3, (40, 52, 46)); return s.scratch(.3, (150, 150, 140), 2, 3).grime(.4).shade(.5)


def papers(c): s = Coat(c, (200, 194, 176), .85); s.mul((.86 + .14 * step(np.abs(np.sin(c.P[:, 1] * 160)), .2, .8))[:, None]); u = c.P[:, 2] * 1.; m = (np.abs(np.sin(u * 26)) > .8) * (np.abs(c.N[:, 1]) > .6) * step(c.fbm((3, 1, .4), 3, 5), .40, .46); s.over(m * .6, (70, 72, 84)); return s.shade(.6)


def vinylb(c):
    s = Coat(c, (64, 50, 40), .5).photo(pic(PH('brown_leather')), 1.2, .5).clouds(.12, 1.5); s.H += .03 * (c.fbm(2.2, 3, 5) - .5); s.over(step(c.fbm(1.9, 5, 21, .62) + .12 * c.edge, .69, .71), (156, 134, 96), .9, -.014); y = c.P[:, 1]; s.over(step(-np.abs(c.P[:, 0] - .20 - .1 * c.P[:, 2]), -.11, -.095) * step(-y, -2.2, -2.0) * step(c.N[:, 1], .4, .7), (112, 114, 112), .5, .006); return s.grime(.6, streak=0).dust(.3).shade(.6)


def cord(c): s = Coat(c, (30, 30, 31), .6); s.mul((.55 + .6 * np.abs(np.sin(c.L[:, 0] * 55)))[:, None]); s.H += .012 * np.abs(np.sin(c.L[:, 0] * 55)); return s.shade(.5)


def clay(c): s = Coat(c, (116, 116, 112), .82).clouds(.08, 1.6); s.H += .02 * (c.fbm(4.5, 4, 3) - .5) + .008 * (c.fbm(20, 2, 4) - .5); s.over(step(c.fbm(1.7, 5, 6, .6), .58, .76) * .3, (92, 90, 86)); return s.grime(.4, streak=0).shade(.55)


def ducttape(c): s = Coat(c, (92, 95, 96), .38); s.H += .006 * np.abs(np.sin(c.L[:, 0] * 9 + 2 * np.sin(c.L[:, 1] * 7))) + .004 * step(c.fbm((2, 9, 2), 3, 5), .5, .7); s.mul((.88 + .2 * c.fbm((3, 12, 3), 3, 7))[:, None]); return s.scratch(.3, (140, 142, 142), 2).grime(.6, streak=0).shade(.5)


def clockface():
    im = Image.new('RGBA', (640, 640), (0, 0, 0, 0)); d = ImageDraw.Draw(im); ink = (34, 34, 36, 255)
    for i in range(60):
        a = math.radians(i * 6); r0 = 262 if i % 5 else 240; d.line([(320 + r0 * math.sin(a), 320 - r0 * math.cos(a)), (320 + 290 * math.sin(a), 320 - 290 * math.cos(a))], fill=ink, width=12 if i % 5 == 0 else 5)
        if i % 5 == 0: t = str(i // 5 or 12); f = ImageFont.truetype(PT.FONT['sans'], 74); w = d.textlength(t, font=f); d.text((320 + 192 * math.sin(a) - w / 2, 320 - 192 * math.cos(a) - 42), t, ink, font=f)
    return im


def radioface():
    im = Image.new('RGBA', (1000, 400), (46, 48, 47, 255)); d = ImageDraw.Draw(im); f = lambda s, k='sans': ImageFont.truetype(PT.FONT[k], s); d.rectangle([14, 14, 985, 385], outline=(96, 98, 94), width=5); d.rectangle([380, 48, 720, 178], fill=(24, 30, 22), outline=(12, 12, 12), width=8); d.text((410, 62), '16', (140, 190, 90), font=f(104, 'mono')); d.text((560, 78), '156.80', (110, 150, 74), font=f(38, 'mono')); d.text((560, 124), 'HARBOUR', (110, 150, 74), font=f(26, 'mono'))
    for i in range(9):
        for j in range(12): d.ellipse([46 + j * 25, 60 + i * 30, 58 + j * 25, 72 + i * 30], fill=(10, 10, 10))
    for i in range(5): d.rectangle([384 + i * 68, 210, 440 + i * 68, 244], fill=(84, 86, 82), outline=(20, 20, 20), width=3)
    for x, t in ((590, 'SQL'), (705, 'VOL'), (818, 'PWR')): d.text((x + 86 - 100, 330), t, (176, 172, 158), font=f(26))
    d.text((800, 330), 'CH', (176, 172, 158), font=f(0 + 26)) if 0 else None; d.ellipse([756, 60, 776, 80], fill=(170, 36, 28)); d.ellipse([756, 100, 776, 120], fill=(70, 130, 60)); return im


def write_():
    O = load('office'); S = {'set': 'DK_Office'}; NE = lambda c, g=3: {'color': c, 'material': 'Neon', 'glow': g}
    write('SteelDesk', {'Desk': (O['Desk'], S), 'Drawer': (O['Drawer'], S)}, 'the clerk sits at +z. Drawer (right, top) slides out, papers inside: a place for keys or a note', [BOX(0, 1.45, 0, 6.2, 2.9, 2.95)], [{'mesh': 'Drawer', 'slide': True, 'axis': [0, 0, 1], 'open': 1.35}], tags=['cover'], kind='metal', poses={'shut': {}, 'open': {'Drawer': 1}})
    write('OfficeChair', {'Chair': (O['Chair'], S)}, 'sits to +z, seat at y 1.94', [BOX(0, 1.0, 0, 1.7, 2.0, 1.7), BOX(0, 2.9, -.95, 1.5, 1.4, .4)], kind='cloth', attrs={'Seat': [0, 1.94, 0]})
    H = [{'mesh': 'DoorL', 'at': [-1.60, 3.35, .84], 'axis': [0, 1, 0], 'open': -105}, {'mesh': 'DoorR', 'at': [1.60, 3.35, .84], 'axis': [0, 1, 0], 'open': 105}]; write('Locker', {'Body': (O['Locker'], S), 'DoorL': (O['LockL'], S), 'DoorR': (O['LockR'], S)}, 'two lockers side by side, front +z, shelf at y 5.17, two empty hangers on the right', [BOX(0, 3.2, 0, 3.3, 6.4, 1.7)], H, tags=['cover'], kind='metal', poses={'shut': {}, 'right open': {'DoorR': 1}, 'open': {'DoorL': 1, 'DoorR': 1}})
    write('RadioSet', {'Radio': (O['Radio'], S)}, 'port radio with table microphone, front +z', [BOX(0, .42, 0, 1.75, .8, 1.2)], lights=[{'name': 'Display', 'at': [.1, .55, .7], 'kind': 'point', 'range': 4, 'color': [150, 200, 90]}], tags=['breakable'], kind='radio')
    write('WallClock', {'Clock': (O['Clock'], S), 'Hour': (O['HandH'], S), 'Minute': (O['HandM'], S)}, 'hands stand at 12: turn Hour and Minute about z (minus = clockwise) to set the time', [BOX(0, 0, .09, 1.2, 1.2, .18)], [{'mesh': 'Hour', 'at': [0, 0, .14], 'axis': [0, 0, 1], 'open': -75, 'spin': False}, {'mesh': 'Minute', 'at': [0, 0, .155], 'axis': [0, 0, 1], 'open': -210}], tags=['breakable'], kind='glass', pivot='middle of the back, wall at z 0')
    write('HangLamp', {'Lamp': (O['HangLamp'], S), 'Glow': (O['HangGlow'], NE([255, 224, 176]))}, 'pivot = light, hook at y 4.0', lights=[{'name': 'Light', 'at': [0, 0, 0], 'dir': [0, -1, 0], 'kind': 'spot', 'angle': 125, 'range': 34, 'color': [255, 220, 178], 'mesh': 'Glow'}], tags=['breakable'], kind='lamp', pivot='light')
    write('Floodlight', {'Lamp': (O['Flood'], S), 'Glow': (O['FloodGlow'], NE([220, 232, 255]))}, 'pivot = light, wall at z -1.35', lights=[{'name': 'Light', 'at': [0, 0, .1], 'dir': [0, -.47, .88], 'kind': 'spot', 'angle': 95, 'range': 60, 'color': [208, 224, 255], 'mesh': 'Glow'}], tags=['breakable'], kind='lamp', pivot='light')
    H = [{'mesh': 'Head', 'at': [0, 0, 1.22], 'axis': [0, 1, 0], 'open': 55, 'max': 80, 'with': ['Led']}, {'mesh': 'Led', 'at': [0, 0, 1.22], 'axis': [0, 1, 0], 'open': 55}]; write('GuardCamera', {'Foot': (O['CamFoot'], S), 'Head': (O['CamHead'], S), 'Led': (O['CamLed'], NE([255, 48, 34], 5))}, 'guard camera, bigger than StreetCamera so that one sees it in the dark. Head and Led turn together about y, looks 14 degrees down', [BOX(0, .4, 1.2, .8, 1.1, 2.4)], H, [{'name': 'Eye', 'at': [0, .30, 2.4], 'dir': [0, -.24, .97], 'kind': 'view', 'angle': 60, 'range': 45, 'color': [255, 48, 34], 'mesh': 'Led'}], tags=['breakable'], kind='camera', pivot='middle of the wall plate, wall at z 0')
    write('AlarmHorn', {'Horn': (O['Horn'], S), 'Lamp': (O['HornLamp'], NE([255, 60, 36]))}, 'Lamp blinks with the alarm (dark: colour 70,16,12, no Neon)', [BOX(0, .1, .5, 1.3, 1.5, 1.1)], lights=[{'name': 'Alarm', 'at': [0, .7, .6], 'kind': 'point', 'range': 26, 'color': [255, 56, 36], 'mesh': 'Lamp'}], tags=['breakable'], kind='metal', pivot='middle of the back, wall at z 0')
    write('Charge', {'Block': (O['Charge'], S), 'Screen': (O['Screen'], {'color': [206, 60, 36], 'material': 'Neon', 'glow': 2}), 'Led': (O['ChLed'], NE([255, 48, 34], 5))}, 'lies flat or sticks to a wall (turn by 90 about x). Screen is a small plain field: put a SurfaceGui with the seconds on it', [BOX(0, .28, 0, 1.05, .56, .75)], lights=[{'name': 'Led', 'at': [.21, .7, -.1], 'kind': 'point', 'range': 5, 'color': [255, 56, 36], 'mesh': 'Led'}], kind='plastic')


if __name__ == '__main__': fam.run(shape if BL else None, bake if BL else None, paint, write_ if BL else None)
