# THE PICKUP OF THE CHASE: black double cab with a bed, no make. Front = -z, right side = +x, middle on the ground = 0.
# It comes from the docks: dried salt spray up to the belt line, salt in the corners of the bed. Somebody wiped only the lamps and the windscreen
# and smeared the number plates, so that nobody can read them. The left side is the mirror image of the right one (same picture), so no letters on it.
import os, sys, math
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import base
from base import np
from surf import *
import fam
from scipy.interpolate import PchipInterpolator
BL = [m for m in sys.argv[1:] if m != 'paint'] or len(sys.argv) < 2
if BL: from kit import *
cur = lambda *p: (lambda f: lambda y: float(f(min(max(y, p[0][0]), p[-1][0]))))(PchipInterpolator([q[0] for q in p], [q[1] for q in p]))
HZ = cur((-7.0, 2.92), (-5.6, 2.98), (0, 3.02), (5, 3.02), (8.6, 2.98))   # half width along the car
VP = cur((1.3, .950), (1.8, .975), (2.4, .993), (2.9, 1.), (3.4, .996), (3.72, .984), (3.90, .958), (4.10, .938), (4.8, .885), (5.5, .828), (5.82, .800))   # and up
ZF = cur((1.3, -8.30), (1.7, -8.40), (2.3, -8.46), (3.0, -8.46), (3.45, -8.40), (3.72, -8.25), (3.90, -8.02)); LF, PW = 1.0, 3.0   # nose
WB = cur((3.80, -4.20), (4.2, -3.86), (5.0, -3.18), (5.6, -2.68), (5.82, -2.46))   # windscreen
ZR, YB, YS, YR, ZC, XI = 8.50, 3.95, 1.55, 5.82, 2.38, 2.66   # rear end, edge of the bed, sill, edge of the roof, back of the cab, inside of the bed
AX, WR, WX = (-5.55, 4.95), 1.30, 2.60
ease = lambda t: 1 - (1 - min(1., max(0., t))) ** 2


def side(z, y):
    w = HZ(z) * VP(y); zc = ZF(y) + LF
    if y <= 3.91 and z < zc: return w * max(0., 1 - min(1., (zc - z) / LF) ** PW) ** (1 / PW)
    return w - (.10 * (1 - math.sqrt(max(0., 1 - min(1., (z - ZR + .16) / .16) ** 2))) if z > ZR - .16 else 0)


def front(x, y): a = min(1., abs(x) / (HZ(-7) * VP(y))); return ZF(y) + LF * (1 - max(0., 1 - a ** PW) ** (1 / PW))
def xb(y): return .86 * HZ(-7) * VP(y)
def zb(y): return front(xb(y), y)
def screen(x, y): return WB(y) + .34 * min(1.2, abs(x) / 2.85) ** 2.2
def fix(f, z=-3.): [z := f(z) for _ in range(16)]; return z
def pil(y): return fix(lambda z: screen(side(z, y), y))   # line where windscreen frame and side meet
def px(y): return side(pil(y), y)
def bon(x, z): w = max(.3, side(z, 3.90)); a = min(1., abs(x) / w); return 3.90 + (.04 + .25 * ease((z + 8.0) / 4.6)) * (1 - a ** 2.6) * ease((z - front(min(abs(x), w * .999), 3.90)) / .7)
def cowl(x): return fix(lambda z: screen(x, bon(x, z)), -3.9)
def roof(x, z): a = min(1., abs(x) / side(z, YR)); return YR + .15 * (1 - a ** 3) * ease((z - screen(x, YR)) / 1.0) * ease((ZC + .005 - z) / .7)
SF = lambda z, y: (side(z, y), y, z); FF = lambda x, y: (x, y, front(x, y)); WF_ = lambda x, y: (x, y, screen(x, y)); BF = lambda x, z: (x, bon(x, z), z); TF = lambda x, z: (x, roof(x, z), z)
def arch(zc, r=(1.60, 1.55), y0=YS, n=9, y1=None):
    o = []; e = 2 / 2.35; a0 = math.asin(min(1, max(0, (y0 - WR) / r[1])) ** (1 / e)); a1 = math.pi - math.asin(min(1, max(0, ((y1 or y0) - WR) / r[1])) ** (1 / e))
    for i in range(n + 1): a = a1 + (a0 - a1) * i / n; o.append((zc + r[0] * math.copysign(abs(math.cos(a)) ** e, math.cos(a)), WR + r[1] * math.sin(a) ** e))
    return o


DF = [(-.50, 1.64), (-.50, 5.58), (-.58, 5.66)] + [(pil(y) + d, y) for y, d in ((5.66, .36), (5.2, .32), (4.6, .31), (4.12, .33))] + [(-3.36, 3.86), (-3.36, 1.72), (-3.28, 1.64)]
DR = [(-.43, 1.64), (-.43, 5.58), (-.35, 5.66), (1.86, 5.66), (1.98, 5.52), (2.08, 3.95), (2.08, 1.74), (1.98, 1.64)]
WINF = [(-.72, 4.14), (-.72, 5.46)] + [(pil(y) + d, y) for y, d in ((5.46, .60), (4.9, .56), (4.30, .60))] + [(-2.98, 4.14)]
WINR = [(-.22, 4.14), (-.22, 5.46), (1.70, 5.46), (1.86, 4.14)]
SCREEN = [(s * (px(y) - d), y) for s, l in ((1, ((4.40, .25), (5.0, .25), (5.62, .27))), (-1, ((5.62, .27), (5.0, .25), (4.40, .25)))) for y, d in l]
XS = (-1.75, -.9, 0, .9, 1.75); GAP = .03; NZ = (.22, .62)   # NZ: bends behind the corner of the nose, side and bonnet share these points
YN = (2.2, 2.8, 3.45, 3.72, 3.90); HB = (2.4, 3.0, 3.72, 3.92, 4.8)   # heights where nose and side bend
CH = {}


def side_outline():
    return [(zb(2.2), 2.2)] + arch(AX[0], y1=2.2) + arch(AX[1]) + [(ZR, 1.95), (ZR, 2.9), (ZR, YB), (5, YB), (ZC + .03, YB)] + [(ZC, y) for y in (4.1, 4.8, 5.5, YR)] + [(1., YR), (-1., YR)] + [(pil(y), y) for y in (YR, 5.5, 4.8, 4.1, 3.90)] + [(z, 3.90) for z in (-4.6, -5.6, zb(3.90) + NZ[1], zb(3.90) + NZ[0])] + [(zb(y), y) for y in YN[:0:-1]]


def right(S):
    """right side of the body (the left one is its mirror image)"""
    out = (1, 0, 0); p = 'paint'; L = S.panel(side_outline(), SF, p, out, [DF, DR], [[(-9, y), (9, y)] for y in HB] + [[(zb(2.0) + d, 2.0), (zb(2.8) + d, 2.8), (zb(3.45) + d, 3.45), (zb(3.90) + d, 3.90), (zb(3.90) + d, 3.95)] for d in NZ] + [[(ZR - .16, 1.8), (ZR - .16, 4)]]); CH['side'] = S.n; In = offset(SF, out, .15)
    for h in (DF, DR): S.panel(shrink(h, -.05), SF, '_hole', out, chart=CH['side'])
    for h in (DF, DR): S.rim(h, SF, In, p, k=.6); S.panel(h, SF, 'rubber', out, [shrink(h, .10)], inside=.152, k=.4, smooth=False)
    S.panel([(-3.55, 1.72), (2.30, 1.72), (2.30, 5.76), (pil(5.76) + .1, 5.76), (pil(4.9) + .1, 4.9), (pil(4.0) + .1, 4.0)], SF, 'lining', (-1, 0, 0), [shrink(DF, .10), shrink(DR, .10)], inside=-.16, k=.5, smooth=False)
    # black flares, wheel wells
    for i, zc in enumerate(AX):
        y1 = 2.2 if i == 0 else None; n = 9; r0, r1, r2 = (arch(zc, (1.60 + d, 1.55 + d), YS, n, y1) for d in (-.02, .22, .29)); at = lambda q, d: (lambda a, b: tuple(Vector(SF(*q[int(a)])) + Vector((d, 0, 0)))); lp = [(j, 0) for j in range(n + 1)]
        S.rim(lp, at(r0, .12), at(r1, .10), 'blackp', (1, 0, 0), k=.8, closed=False, smooth=True, tag='fl1'); S.rim(lp, at(r1, .10), at(r2, -.01), 'blackp', (1, 0, 0), k=.8, closed=False, smooth=True, tag='fl2')
        a = arch(zc, (1.59, 1.54), YS, n, y1); S.rim(lp, at(r0, .12), lambda a_, b_: (1.86, a[int(a_)][1], a[int(a_)][0]), 'well', closed=False, k=.35, tag='well'); q = [(1.86, y, z) for z, y in a]; S.sheet(q, 'well', k=.3, tag='well2', look=(1, 0, 0))
    # bed: inner wall, wheel box, cap of the rail, rear post
    S.sheet([(XI, 2.35, ZC), (XI, 2.35, 8.38), (XI, YB, 8.38), (XI, YB, ZC)], 'bedin', k=.8, look=(-1, 0, 0)); S.box((2.22, 2.76, AX[1]), (.88, .82, 3.24), 'bedin', skip='yX', k=.75); S.box((2.83, 3.98, (ZC + ZR) / 2), (.44, .07, ZR - ZC + .02), 'blackp', skip='z', k=.8)
    S.panel([(2.62, 1.95), (side(ZR, 1.95), 1.95), (side(ZR, 2.9), 2.9), (side(ZR, YB), YB), (2.62, YB)], lambda x, y: (x, y, ZR), p, (0, 0, 1), smooth=False); S.sheet([(2.62, 2.3, 8.34), (2.62, 2.3, ZR), (2.62, YB, ZR), (2.62, YB, 8.34)], p, k=.7, look=(-1, 0, 0)); S.sheet([(2.62, 2.3, 8.34), (XI + .01, 2.3, 8.34), (XI + .01, YB, 8.34), (2.62, YB, 8.34)], p, k=.7, look=(0, 0, -1)) if 0 else None
    S.tube([(2.90, 1.62, -3.70), (3.06, 1.36, -3.45), (3.06, 1.36, 2.75), (2.90, 1.62, 3.0)], .10, 'bar', 6, k=.7); S.box((2.80, 1.56, -.35), (.36, .10, 6.6), 'under', skip='x', k=.3)
    S.box((2.86, 2.10, 7.05), (.10, 1.0, .05), 'rubber', k=.4) if 0 else S.box((2.55, 1.18, 6.72), (.80, .86, .04), 'rubber', k=.5); S.box((2.55, 1.20, -3.78), (.80, .70, .04), 'rubber', k=.5)


def middle(B):
    p = 'paint'; fo = lambda q: (0, .3, -1); top = [(x, 3.90) for x in XS]
    lamp = [LAMP, [(-x, y) for x, y in LAMP][::-1], GRILL]; no = [(-xb(2.2), 2.2), (-1.2, 2.2), (0, 2.2), (1.2, 2.2)] + [(xb(y), y) for y in YN] + top[::-1] + [(-xb(y), y) for y in YN[:0:-1]]
    L = B.panel(no, FF, p, fo, lamp, [[(-4, y), (4, y)] for y in (3.55, 3.72)] + [[(s * 1.52, 2), (s * 1.52, 3.95)] for s in (1, -1)]); [B.rim(h, FF, (lambda d: lambda x, y: (x, y, front(x, y) + d))(d), 'blackp', k=.6) for h, d in zip(L[1:], (.14, .14, .24))]
    B.sheet([(-1.5, 2.5, -8.20), (1.5, 2.5, -8.20), (1.5, 3.5, -8.20), (-1.5, 3.5, -8.20)], 'well', k=.35, look=(0, 0, -1)); [B.box((0, 2.72 + i * .20, -8.33), (2.90, .10, .12), 'blackp', skip='ZxX', k=.7, tag='bar') for i in range(4)]; B.box((0, 3.02, -8.36), (.12, .86, .10), 'blackp', skip='ZyY', k=.6)
    bz = (zb(3.90) + NZ[0], zb(3.90) + NZ[1], -5.6, -4.6); bo = [(-xb(3.90), zb(3.90))] + [(x, front(x, 3.90)) for x in XS] + [(xb(3.90), zb(3.90))] + [(side(z, 3.90), z) for z in bz] + [(px(3.90), pil(3.90))] + [(x, cowl(x)) for x in XS[::-1]] + [(-px(3.90), pil(3.90))] + [(-side(z, 3.90), z) for z in bz[::-1]]
    B.panel(bo, BF, p, (0, 1, 0), [], [[(s * f * side(z, 3.9), z) for z in (-7.4, -7.0, -5.6, -4.4, -3.95)] for s in (1, -1) for f in (.92, .74)] + [[(x, front(x, 3.9) + .5) for x in (-2.4, -1.75, -.9, 0, .9, 1.75, 2.4)]] + [[(-3, -5.6), (3, -5.6)]])
    ys = (4.1, 4.8, 5.5, YR); wo = [(-px(3.90), 3.90)] + [(x, bon(x, cowl(x))) for x in XS] + [(px(3.90), 3.90)] + [(px(y), y) for y in ys] + [(x, YR) for x in XS[::-1]] + [(-px(y), y) for y in ys[::-1]]
    L = B.panel(wo, WF_, p, lambda q: (0, .5, -1), [SCREEN], [[(-2.2, 5.0), (2.2, 5.0)]]); B.rim(L[1], WF_, lambda x, y: (x, y - .02, screen(x, y) + .14), 'rubber', k=.6)
    rz = (-1., 1.); ro = [(-px(YR), pil(YR))] + [(x, screen(x, YR)) for x in XS] + [(px(YR), pil(YR))] + [(side(z, YR), z) for z in rz] + [(side(ZC, YR), ZC)] + [(x, ZC) for x in XS[::-1]] + [(-side(ZC, YR), ZC)] + [(-side(z, YR), z) for z in rz[::-1]]
    B.panel(ro, TF, p, (0, 1, 0), [], [[(s * f * side(z, YR), z) for z in (-1.9, -1, 1, 1.9)] for s in (1, -1) for f in (.90, .60)] + [[(-2.0, screen(2.0, YR) + .5), (0, screen(0, YR) + .5), (2.0, screen(2.0, YR) + .5)]], k=.85)
    yw = (2.35, 3.0, 3.72, YB, 4.1, 4.8, 5.5, YR); bw = [(-side(ZC, y), y) for y in yw[::-1]] + [(side(ZC, y), y) for y in yw] + [(x, YR) for x in XS[::-1]]; L = B.panel(bw, lambda x, y: (x, y, ZC), 'back', (0, 0, 1), [REARW], smooth=False, k=.8); B.rim(L[1], lambda x, y: (x, y, ZC), lambda x, y: (x, y, ZC - .12), 'rubber', k=.6)
    # bed floor, bumpers, bars
    B.sheet([(-XI, 2.35, ZC), (XI, 2.35, ZC), (XI, 2.35, 8.40), (-XI, 2.35, 8.40)], 'bedfloor', k=.8, look=(0, 1, 0)); B.box((0, 2.20, 8.44), (5.24, .30, .12), 'paint', skip='xX', k=.6)
    q = [(-3.08, -7.18), (-3.06, -7.7), (-2.80, -8.32), (-2.1, -8.66), (-1.0, -8.76), (0, -8.78), (1.0, -8.76), (2.1, -8.66), (2.80, -8.32), (3.06, -7.7), (3.08, -7.18)]; pr = [(-.06, 1.36), (.02, 1.44), (.10, 1.58), (.10, 2.12), (.0, 2.28), (-.34, 2.33)]; v = []; k = len(pr)
    for i, (x, z) in enumerate(q): a, b = Vector(q[max(0, i - 1)]), Vector(q[min(len(q) - 1, i + 1)]); t = (b - a).normalized(); n = Vector((t.y, -t.x)); v += [(x + n.x * o, y, z + n.y * o) for o, y in pr]
    w = [0]; h = [0]; [w.append(w[-1] + math.dist(a, b)) for a, b in zip(q, q[1:])]; [h.append(h[-1] + math.dist(a, b)) for a, b in zip(pr, pr[1:])]; f = []; uv = []
    for i in range(len(q) - 1):
        for j in range(k - 1): f.append((i * k + j, i * k + j + 1, (i + 1) * k + j + 1, (i + 1) * k + j)); uv.append([(w[i], h[j]), (w[i], h[j + 1]), (w[i + 1], h[j + 1]), (w[i + 1], h[j])])
    B.add(v, f, 'bumperb', True, uv); B.sheet(v[:k], 'bumperb', look=(0, 0, 1)); B.sheet(v[-k:], 'bumperb', look=(0, 0, 1))
    B.tube([(-1.62, 1.42, -8.72), (-1.62, 1.75, -9.02), (-1.62, 3.20, -9.02), (-1.30, 3.60, -8.98), (1.30, 3.60, -8.98), (1.62, 3.20, -9.02), (1.62, 1.75, -9.02), (1.62, 1.42, -8.72)], .095, 'bar', 7, k=.8); B.tube([(-1.62, 2.58, -9.02), (1.62, 2.58, -9.02)], .075, 'bar', 6, caps=False, k=.8); B.box((0, 1.86, -8.93), (1.70, .38, .03), 'plate', skip='ZxXyY', k=1.1)
    B.box((0, 1.86, 8.80), (5.5, .44, .34), 'bumperb', .05, k=.7); [B.box((s * 1.6, 1.86, 8.55), (.26, .22, .4), 'under', skip='zZ', k=.4) for s in (1, -1)]; B.box((0, 1.88, 8.985), (1.70, .36, .03), 'plate', skip='zxXyY', k=1.1); B.box((0, 1.52, 8.75), (.32, .24, .5), 'bar', k=.6); B.lathe((0, 1.64, 9.08), [(.06, 0), (.06, .12), (.13, .18), (.13, .28), (0, .34)], 'bar', 8, k=.7)
    hz = 2.98; B.tube([(-2.80, YB, hz + .5), (-2.66, 5.70, hz + .04), (-2.36, 6.22, hz), (2.36, 6.22, hz), (2.66, 5.70, hz + .04), (2.80, YB, hz + .5)], .11, 'bar', 7, k=.8); [B.tube([(s * 2.62, 5.78, hz + .06), (s * 2.80, YB, 6.3)], .085, 'bar', 6, k=.7) for s in (1, -1)]
    for x in (-1.75, -.6, .6, 1.75): B.lathe((x, 6.62, hz - .06), [(.29, -.17), (.33, -.16), (.31, .02), (.20, .20), (.0, .24)], 'blackp', 10, 'z', k=.9, tag='spot'); B.box((x, 6.30, hz), (.12, .14, .12), 'bar', skip='yY', k=.6, tag='spb')
    # below
    B.box((0, 1.52, -.6), (5.4, .08, 6.2), 'under', skip='YxXzZ', k=.18); B.box((0, 2.18, 7.4), (5.2, .06, 1.9), 'under', skip='YxXzZ', k=.18); [B.box((s * 1.35, 1.35, .2), (.28, .36, 16.2), 'under', skip='Y', k=.16, tag='beam') for s in (1, -1)]
    [B.lathe((0, 1.22, z), [(.0, -2.3), (.15, -2.25), (.15, -.5), (.40, -.28), (.40, .28), (.15, .5), (.15, 2.25), (0, 2.3)], 'under', 7, 'x', k=.3, tag='axle') for z in AX]; B.tube([(1.0, 1.15, 2.5), (1.15, 1.10, 6.4), (1.7, 1.15, 7.6), (2.2, 1.18, 8.7)], .10, 'bar', 6, k=.6)
    for x in (-1.5, .15): y0 = 4.26; B.tube([(x, y0, screen(x, y0) - .06), (x + .25, y0 + .06, screen(x, y0 + .06) - .08), (x + 1.25, 4.98, screen(x + 1.25, 4.98) - .06)], .022, 'blackp', 3, k=.6)
    B.tube([(2.45, 3.92, -5.0), (2.52, 6.9, -4.2)], [.022, .008], 'bar', 3, k=.5)
    # inside of the cab
    B.sheet([(-2.86, 1.76, -4.0), (2.86, 1.76, -4.0), (2.86, 1.76, 2.3), (-2.86, 1.76, 2.3)], 'mat', k=.5, look=(0, 1, 0)); B.sheet([(-2.86, 1.76, -3.98), (2.86, 1.76, -3.98), (2.86, 3.6, -3.98), (-2.86, 3.6, -3.98)], 'mat', k=.4, look=(0, 0, 1))
    B.prism([(-3.86, 4.14), (-3.10, 4.18), (-2.90, 4.02), (-2.94, 3.42), (-3.25, 3.05), (-3.95, 3.05)], -2.72, 2.72, 'dash', plane='zy', caps='', k=.8); B.box((-1.35, 4.22, -3.05), (1.35, .22, .42), 'dash', .04, k=.9); B.box((0, 2.35, -1.3), (.55, .95, 3.6), 'dash', skip='y', k=.6)
    c = Vector((-1.35, 3.92, -2.45)); R = RX(-26); q = lambda x, y, z: tuple(c + R @ Vector((x, y, z))); B.tube([q(.58 * math.cos(2 * math.pi * i / 12), .58 * math.sin(2 * math.pi * i / 12), 0) for i in range(12)], .05, 'dash', 5, closed=True, k=.8); B.box(q(0, 0, -.03), (1.08, .20, .07), 'dash', rot=R, k=.8); B.tube([q(0, 0, -.05), q(0, 0, -.75)], .08, 'dash', 5, caps=False, k=.6)
    for x in (-1.35, 1.35): B.box((x, 2.32, -1.55), (1.62, .56, 1.66), 'seatc', .10, k=.8, tag='sa'); B.box((x, 3.42, -.72), (1.55, 1.95, .36), 'seatc', .10, rot=RX(10), k=.8, tag='sb'); B.box((x, 4.62, -.50), (.84, .44, .24), 'seatc', .05, rot=RX(10), k=.8, tag='sc')
    B.box((0, 2.30, 1.12), (5.0, .52, 1.4), 'seatc', .08, skip='y', k=.7); B.box((0, 3.36, 1.98), (5.0, 1.75, .34), 'seatc', .08, rot=RX(8), skip='z' if 0 else 'Z', k=.7); [B.box((x, 4.42, 2.10), (.84, .38, .2), 'seatc', k=.7, tag='sd') for x in (-1.5, 1.5)]
    B.sheet([(-px(5.8) + .1, 5.70, pil(5.8) + .1), (px(5.8) - .1, 5.70, pil(5.8) + .1), (2.3, 5.70, 2.28), (-2.3, 5.70, 2.28)], 'lining', k=.4, look=(0, -1, 0)); B.panel([(-2.6, 3.0), (2.6, 3.0), (2.36, 5.72), (-2.36, 5.72)], lambda x, y: (x, y, ZC - .121), 'lining', (0, 0, -1), [REARW], smooth=False, k=.4)
    B.panel([(-px(4.2) + .06, 4.2), (px(4.2) - .06, 4.2), (px(5.7) - .06, 5.7), (-px(5.7) + .06, 5.7)], lambda x, y: (x, y - .02, screen(x, y) + .141), 'lining', (0, -.3, 1), [SCREEN], k=.4)


LAMP = rounded(1.58, 2.66, 2.36, 3.42, .06, 1) if BL else None; GRILL = rounded(-1.46, 2.56, 1.46, 3.48, .05, 1) if BL else None; REARW = rounded(-1.75, 4.36, 1.75, 5.46, .10, 2) if BL else None


def door(D, O_, W_, handle):
    o = shrink(O_, GAP); out = (1, 0, 0); In = offset(SF, out, .14); L = D.panel(o, SF, 'door', out, [W_], [[(-9, y), (9, y)] for y in HB]); M_ = D.panel(o, SF, 'lining', (-1, 0, 0), [W_], [[(-9, y), (9, y)] for y in (3.9,)], inside=-.14, k=.7); D.rim(L[0], SF, In, 'door', 'out', k=.6); D.rim(L[1], SF, In, 'rubber', k=.6)
    x = side(handle, 3.55); D.box((x + .012, 3.55, handle), (.05, .20, .54), 'blackp', k=1.0, tag='ha'); D.box((x + .055, 3.57, handle), (.05, .07, .44), 'bar', k=1.0, tag='hb'); z0 = min(q[0] for q in o); z1 = max(q[0] for q in o); D.box((side(0, 3.3) - .23, 3.36, (z0 + z1) / 2 + .1), (.18, .14, (z1 - z0) * .55), 'lining', skip='X', k=.8)
    D.box((side((z0 + z1) / 2, 2.55) + .02, 2.55, (z0 + z1) / 2), (.05, .16, z1 - z0 - .04), 'blackp', skip='x', k=.8)


def doorf(D):
    door(D, DF, WINF, -.86); D.box((3.02, 4.12, -2.92), (.46, .10, .14), 'blackp', k=.8); D.box((3.40, 4.44, -2.94), (.44, .66, .20), 'blackp', .05, k=.9); D.box((3.40, 4.44, -2.83), (.36, .56, .02), 'mirror', skip='zxXyY')


def gate(T):
    """tailgate, hinge below"""
    o = rounded(-2.58, 2.38, 2.58, 3.93, .05, 1); A, I = (lambda x, y: (x, y, 8.50)), (lambda x, y: (x, y, 8.37)); L = T.panel(o, A, 'gatep', (0, 0, 1), smooth=False); T.panel(o, I, 'bedin', (0, 0, -1), smooth=False, k=.8); T.rim(L[0], A, I, 'gatep', 'out', k=.6); T.box((0, 3.48, 8.52), (.95, .30, .05), 'blackp', skip='z', k=1.0); T.box((0, 3.55, 8.56), (.70, .08, .05), 'bar', k=1.0); T.box((0, 3.97, 8.43), (5.2, .06, .17), 'blackp', k=.7)


def wheel(W):
    R = WR; W.lathe((0, 0, 0), [(R * .92, -.40), (R, -.25), (R, .25), (R * .91, .41), (R * .60, .38)], 'tyre', 16, 'x'); W.lathe((0, 0, 0), [(R * .61, .38), (R * .55, .10), (R * .46, .0)], 'rim', 16, 'x'); W.lathe((0, 0, 0), [(R * .46, .0), (R * .24, .16), (R * .17, .28), (0, .30)], 'rim', 16, 'x'); W.lathe((0, 0, 0), [(0, -.40), (R * .92, -.40)], 'tyre', 16, 'x', k=.4)


def lamps(O):
    H = Shape(); H.panel(shrink(LAMP, .02), lambda x, y: (x, y, front(x, y) + .035), 'headglass', (0, 0, -1), k=1.3); O['HeadR'] = H; T = Shape(); r = rounded(2.64, 2.62, 2.81, 3.80, .03, 1); f1, f0 = (lambda x, y: (x, y, ZR + .055)), (lambda x, y: (x, y, ZR - .01)); T.panel(r, f1, 'tailglass', (0, 0, 1), smooth=False, k=1.4); T.rim(r, f1, f0, 'tailglass', 'out', k=.7); O['TailR'] = T
    B = Shape(); [B.lathe((x, 6.62, 2.92 - .13), [(0, 0), (.29, 0)], 'lampw', 10, 'z') for x in (-1.75, -.6, .6, 1.75)]; O['BarLamps'] = B


def glass(O):
    z = lambda f, out, w, a, b, l=(): (lambda q: ([q.panel(w, f, 'glass', tuple(c * k for c in out), [], l, inside=a if k > 0 else -b) for k in (1, -1)], q)[1])(Shape())
    O['GlassF'] = z(WF_, (0, .5, -1), shrink(SCREEN, -.015), .06, .07, [[(x, 4), (x, 6)] for x in (-1.3, 0, 1.3)]); O['GlassB'] = z(lambda x, y: (x, y, ZC), (0, 0, 1), shrink(REARW, -.012), .05, .06); O['GlassFR'] = z(SF, (1, 0, 0), shrink(WINF, -.015), .06, .07, [[(-4, 4.8), (4, 4.8)]]); O['GlassRR'] = z(SF, (1, 0, 0), shrink(WINR, -.015), .06, .07, [[(-4, 4.8), (4, 4.8)]])


SET_ = ('Mid', 'Right', 'DoorFR', 'DoorRR', 'Tailgate', 'Wheel', 'HeadR', 'TailR')


def shape():
    reset(); S = {}
    for n, f in (('Mid', middle), ('Right', right), ('DoorFR', doorf), ('DoorRR', lambda s: door(s, DR, WINR, 1.62)), ('Tailgate', gate), ('Wheel', wheel)): q = Shape(); f(q); S[n] = q
    lamps(S); glass(S); O = {n: s.obj(n, 40, weld=.0008 if n in ('Mid', 'Right', 'DoorFR', 'DoorRR') else 0) for n, s in S.items()}; cull(O['Mid'], [O[n] for n in ('Right', 'DoorFR', 'DoorRR', 'Tailgate')] + [flipped(O['Right'], 'tmpL')], True, 140, 700) if 'cull' in sys.argv else None; print({n: tris(o) for n, o in O.items()})
    if 'draft' in sys.argv: return draft('pickup', [O[n] for n in O if n != 'Wheel'] + wheels(O) + [flipped(O[n], n + 'L') for n in ('Right', 'DoorFR', 'DoorRR', 'HeadR', 'TailR', 'GlassFR', 'GlassRR')])
    pack([O[n] for n in SET_], 1024, 3, fit=[(O['DoorFR'], 1, O['Right'], CH['side']), (O['DoorRR'], 1, O['Right'], CH['side'])]); save('pickup')


def wheels(O): return [moved(O['Wheel'], f"Wheel{'FR'[i]}{'R' if s > 0 else 'L'}", s * WX, WR, z, ID3 if s > 0 else RY(180)) for i, z in enumerate(AX) for s in (1, -1)]


def bake():
    O = load('pickup'); ex = wheels(O) + [flipped(O['Right'], 'exL')]; buffers('pickup', [[O['Mid'], O['Right']]] + [[O[n]] for n in SET_[2:]], extra={0: ex}, wear=.08)


ROAD, SPRAY = (96, 88, 78), (158, 156, 150)


def coat(c, col=(20, 21, 23), seed=0, film=1.):
    """black paint, dull; dried salt water up to the belt line, thick behind the wheels"""
    P = c.P; s = Coat(c, col, .30).clouds(.10, .4, seed + 1); s.over(.10 + .12 * step(c.N[:, 1], .2, .9), (62, 64, 66), .42); s.scratch(.45, (92, 92, 92), 4.5, seed, .5, .5)
    d = np.full(c.n, 9., np.float32)
    for zc in AX: d = np.minimum(d, np.abs(np.hypot(P[:, 2] - zc, (P[:, 1] - WR) * 1.03) - 1.6))
    s.chips(.10 + .26 * step(-P[:, 1], -2.2, -1.6) + .20 * step(-d, -.5, -.1), seed, 4.2, .8, 'rust', .5, .4, primer=(116, 112, 104), patch=1.2)
    y = P[:, 1] + 1.1 * (c.fbm((.55, .9, .55), 5, 21, .6) - .5); q = step(-y, -3.9, -1.7) * (.30 + .85 * c.fbm(1.7, 5, 22, .6)); back = sum(step(-np.hypot((P[:, 2] - zc - 2.2) / 1.5, (P[:, 1] - 2.2) / 1.0), -1.15, -.1) for zc in AX); q = np.clip(q + .5 * back * c.fbm(1.2, 5, 23), 0, 1) * (np.abs(c.N[:, 1]) < .8); st = c.fbm((5.5, .35, 5.5), 4, 24, .6)
    s.over(np.clip(q * (.45 + .75 * st) * film, 0, .88), SPRAY, .80); s.over(np.clip(step(-P[:, 1], -2.5, -1.5) * (.25 + .7 * c.fbm(2.1, 4, 25)), 0, .8) * film, ROAD, .88); s.over(step(c.N[:, 1], .5, .95) * step(c.fbm(1.1, 5, 26, .6), .42, .80) * .45, SPRAY, .72); return s.grime(.45, (26, 25, 24), seed, .2).shade(.5)


def paint():
    import van_paint as VP_; VP_.V.WR = WR; T = Set('pickup'); blk = lambda c: plastic(c, (32, 32, 33), .60, .4, .4, .3, fade=.25, foot=0)
    def film(s, k=.6, y=2.6): c = s.c; s.over(np.clip(step(-c.P[:, 1], -y, -1.3) * (.2 + .9 * c.fbm(1.9, 4, 31)), 0, .85) * k, SPRAY, .85); return s
    def bar(c): return film(painted(c, (28, 29, 30), .38, .34, 2.6, 3, .5, dust=.15, run=.3, grime=.4), .3)
    def bed(c): s = painted(c, (30, 32, 34), .55, .30, 4, 5, 1.0, sc=(150, 150, 148), dust=0, run=.3, grime=.6); q = step(-c.P[:, 1], -3.2, -2.35) * .5 + (1 - c.ao) * 1.0 + .5 * step(c.N[:, 1], .5, .9); s.over(np.clip(step(q + .7 * (c.fbm(1.4, 5, 6, .6) - .5), .45, 1.0) * .8, 0, .9), (196, 193, 185), .92, .01); return s
    def floor(c): s = bed(c); g = np.abs(((c.P[:, 0] / .42) % 1) - .5); s.H += .05 * step(g, .16, .24); s.C *= (.80 + .35 * step(g, .14, .26))[:, None]; m = step(g, .26, .30) * step(c.fbm((3, 1, .7), 4, 7), .42, .62); s.over(m * .6, (150, 150, 148), .35); return s
    def tyre(c):
        P = c.P; r = np.hypot(P[:, 1], P[:, 2]); a = np.arctan2(P[:, 2], P[:, 1]); s = rubber(c, (32, 32, 33), .86, 0, .2, shade=.45); tr = step(r, WR * .952, WR * .982); x = P[:, 0]; k = np.round(np.abs(x) / .16); b = np.sin(a * 17 + k * 1.57 + np.sign(x) * .6); m = np.maximum(step(-np.abs(np.abs(x) - .10), -.030, -.012), step(b, .62, .80) * step(np.abs(x), .10, .13)); m = m * tr; s.H -= .05 * m; s.mul(1 - .6 * m); lug = step(r, WR * .86, WR * .90) * (1 - tr) * step(np.sin(a * 17), .0, .3); s.H += .03 * lug; s.over(np.clip(.35 + .9 * (c.fbm(2.2, 4, 7) - .4), 0, 1) * (.55 * (1 - tr) + .30 * tr), (134, 130, 122), .92); return s
    def head(c): x, y = np.abs(c.P[:, 0]) - 1.97, c.P[:, 1] - 3.04; d = np.hypot(x, y); s = Coat(c, (138, 146, 150), .08); s.over(step(-d, -.34, -.29), (204, 210, 210)); s.over(step(-np.abs(d - .32), -.03, -.01), (56, 60, 62)); s.over(step(-d, -.13, -.08), (240, 240, 232)); s.H += .010 * np.abs(np.sin(c.P[:, 0] * 36)) * step(-d, -.33, -.30); return s.grime(.35, (70, 66, 58)).shade(.35)
    def tail(c): y = c.P[:, 1]; s = Coat(c, (130, 16, 14), .14); s.over(step(y, 3.38, 3.41), (168, 90, 26)); s.over(step(-y, -2.92, -2.89), (178, 174, 166)); [s.over(step(-np.abs(y - q), -.03, -.018), (24, 18, 17), .4) for q in (2.90, 3.40)]; s.H += .010 * np.abs(np.sin(y * 60)); return film(s.scratch(.2), .35, 3.2).shade(.4)
    def plate(c): s = Coat(c, (176, 170, 154), .55); m = step(c.fbm((1.1, 2.4, 1.1), 5, 41, .6) + .10, .40, .56); s.over(np.clip(m * .97, 0, 1), (46, 42, 37), .8, .02); return s.scratch(.3).grime(.6).shade(.4)
    T.paint({'paint': coat, 'back': coat, 'door': coat, 'gatep': coat, 'blackp': lambda c: film(blk(c), .75, 3.0), 'bumperb': lambda c: film(painted(c, (30, 31, 32), .5, .40, 3, 4, .8, dust=.2, run=.4), .9, 2.4), 'bar': bar, 'bedin': bed, 'bedfloor': floor, 'rubber': lambda c: rubber(c, (24, 24, 25), .8, .2), 'well': lambda c: film(flat(c, (22, 21, 20), .95, .5, .1), .4, 3), 'under': lambda c: flat(c, (30, 28, 26), .9, .6, .2), 'lining': lambda c: plastic(c, (44, 44, 46), .7, .3, .5, .15), 'dash': lambda c: plastic(c, (36, 36, 38), .66, .3, .5, .35), 'mat': lambda c: rubber(c, (34, 33, 32), .9, .5), 'seatc': lambda c: cloth(c, (52, 52, 56), PH('hessian_380'), .9, .5, dust=.1),
             'mirror': lambda c: Coat(c, (170, 178, 184), .06).clouds(.05, 2).spots(.3).shade(.3), 'plate': plate, 'tyre': tyre, 'rim': lambda c: Coat(c, (60, 60, 60)), 'headglass': head, 'tailglass': tail})
    VP_.wheelface(T); c = T.on('rim'); k = Coat(c, (24, 25, 26), .45); k.C = T.C[c.i] * np.float32([.30, .30, .31]); k.R = T.R[c.i]; k.H = T.H[c.i]; k.over(np.clip(.25 + 1.0 * (c.fbm(2.0, 4, 12) - .35), 0, .8) * .55, SPRAY, .85); T.put(k)
    S0 = lambda z, y: (side(z, y), y, z); gr = T.groove; R = 'Right'
    gr([S0(ZC + .06, y) for y in (1.55, 2.4, 3.0, 3.72, 3.95)], .045, .04, .85, only=R)   # cab and bed are two pieces
    gr([(s * .985 * side(z, 3.9), bon(s * .985 * side(z, 3.9), z), z) for s in (1,) for z in (-7.4, -6.5, -5.6, -4.6, -3.9)], .03, .03, .8, only='Mid'); gr([(-.985 * side(z, 3.9), bon(.985 * side(z, 3.9), z), z) for z in (-7.4, -6.5, -5.6, -4.6, -3.9)], .03, .03, .8, only='Mid'); gr([(x, bon(x, front(x, 3.9) + .13), front(x, 3.9) + .13) for x in np.linspace(-2.42, 2.42, 13)], .03, .03, .8, only='Mid')
    for s in (1, -1): gr([(s * x, bon(x, z), z) for x, z in ((1.02, -7.6), (1.12, -6.4), (1.30, -5.2), (1.52, -4.35))], .05, -.022, .10, only='Mid', dirt=.1)
    gr([(-2.2, 2.62, 8.5), (2.2, 2.62, 8.5), (2.2, 3.24, 8.5), (-2.2, 3.24, 8.5)], .05, .03, .30, True, 'Tailgate'); z = 6.2; gr([S0(z + .34 * math.cos(t), 3.38 + .25 * math.sin(t)) for t in np.linspace(0, 6.2832, 13)[:-1]], .025, .03, .8, True, R)
    gr([S0(z, 3.40) for z in np.linspace(-7.0, -3.4, 7)] , .035, .02, .25, only=R, dirt=.1); gr([S0(z, 3.40) for z in np.linspace(2.5, 8.3, 7)], .035, .02, .25, only=R, dirt=.1); gr([S0(z, 3.40) for z in np.linspace(-3.3, -.5, 7)], .035, .02, .25, only='DoorFR', dirt=.1); gr([S0(z, 3.40) for z in np.linspace(-.4, 2.0, 7)], .035, .02, .25, only='DoorRR', dirt=.1)
    T.bumps([(-1.2 + .8 * i, 2.02, 8.985) for i in range(4)], .04, .02, .4, (90, 88, 84), 'Mid', .5, .4); T.save('DK_Pickup')


def write_():
    O = load('pickup'); A, G = {'set': 'DK_Pickup'}, {'color': [14, 17, 20], 'material': 'Glass', 'transparency': .45, 'rough': .06}; body = join([O['Mid'], flipped(O['Right'], 'Left'), O['Right']], 'BodyAll'); m = {'Body': (body, A)}
    for n in ('DoorF', 'DoorR', 'Head', 'Tail'): m[n + 'R'] = (O[n + 'R'], A); m[n + 'L'] = (flipped(O[n + 'R'], n + 'L_'), A)
    m['Tailgate'] = (O['Tailgate'], A)
    for w in wheels(O): m[w.name] = (w, A)
    m['BarLamps'] = (O['BarLamps'], {'color': [255, 236, 200], 'material': 'Neon', 'glow': 3})
    for n in ('GlassFR', 'GlassRR'): m[n] = (O[n], G); m[n[:-1] + 'L'] = (flipped(O[n], n + '_l'), G)
    for n in ('GlassF', 'GlassB'): m[n] = (O[n], G)
    H = [{'mesh': f'{k}{r}{q}', 'at': [s * 2.93, 3, z], 'axis': [0, 1, 0], 'open': 64 * s, **({'with': [f'Glass{r}{q}']} if k == 'Door' else {})} for r, z in (('F', -3.34), ('R', -.42)) for s, q in ((1, 'R'), (-1, 'L')) for k in ('Door', 'Glass')] + [{'mesh': 'Tailgate', 'at': [0, 2.36, 8.48], 'axis': [1, 0, 0], 'open': 90}] + [{'mesh': f"Wheel{'FR'[i]}{q}", 'at': [s * WX, WR, z], 'axis': [1, 0, 0], 'spin': True} for i, z in enumerate(AX) for s, q in ((1, 'R'), (-1, 'L'))]
    C = [BOX(0, 2.75, -6.2, 5.9, 2.5, 4.8), BOX(0, 2.7, -.6, 5.9, 2.4, 6.0), BOX(0, 5.88, -.1, 4.8, .25, 4.7), BOX(-2.84, 2.95, 5.45, .36, 2.1, 6.1), BOX(2.84, 2.95, 5.45, .36, 2.1, 6.1), BOX(0, 2.2, 5.4, 5.4, .3, 6.1), BOX(0, 3.15, 8.44, 5.2, 1.6, .2, part='Tailgate'), BOX(0, 4.0, 2.35, 5.4, .9, .2)]
    L = [{'name': n, 'at': [s * 1.97, 3.04, -8.6], 'dir': [0, -.07, -1], 'kind': 'spot', 'angle': 70, 'range': 60, 'color': [255, 232, 190], 'mesh': n} for n, s in (('HeadL', -1), ('HeadR', 1))] + [{'name': n, 'at': [s * 2.72, 3.2, 8.7], 'dir': [0, 0, 1], 'kind': 'point', 'range': 9, 'color': [255, 40, 26], 'mesh': n} for n, s in (('TailL', -1), ('TailR', 1))] + [{'name': 'Bar', 'at': [0, 6.62, 2.7], 'dir': [0, -.10, -1], 'kind': 'spot', 'angle': 90, 'range': 60, 'color': [255, 238, 206], 'mesh': 'BarLamps'}]
    write('ChasePickup', m, 'pickup of the chase: double cab with four doors, bed with tailgate, roll bar with four lamps. Base pose = everything shut. Doors and glass with the same letters move together. The windows between men and player are own meshes', C, H, L, tags=['vehicle'], kind='metal', pivot='middle on the ground, front = -z',
          attrs={'WheelRadius': WR, 'Seats': {'Driver': [-1.35, 2.6, -1.6], 'Passenger': [1.35, 2.6, -1.6], 'BackL': [-1.4, 2.56, 1.0], 'BackR': [1.4, 2.56, 1.0], 'BedL': [-1.2, 2.35, 3.7], 'BedR': [1.2, 2.35, 3.7]}}, poses={'shut': {}, 'doors open': {k: 1 for k in ('DoorFL', 'GlassFL', 'DoorRR', 'GlassRR')}, 'tailgate down': {'Tailgate': 1}})


if __name__ == '__main__': fam.run(shape if BL else None, bake if BL else None, paint, write_ if BL else None)
