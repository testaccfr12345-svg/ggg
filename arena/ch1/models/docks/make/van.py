# ROSA'S VAN: an old dark grey delivery van, outside and inside. Front = -z, right side = +x, middle on the ground = 0. No make: own shape,
# flat pressed sides, short sloping nose, rain gutter, steel wheels. What tells her story: the sign of the old owner is peeled off (the paint under it is still dark),
# the right rear door comes from another van and never got its colour, the benches are the old shelf boards.
import os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import base
from base import np
from surf import *
import fam
from scipy.interpolate import PchipInterpolator
BL = [m for m in sys.argv[1:] if m not in ('paint', 'in', 'out')] or len(sys.argv) < 2
if BL: from kit import *
import math
cur = lambda *p: (lambda f: lambda y: float(f(min(max(y, p[0][0]), p[-1][0]))))(PchipInterpolator([q[0] for q in p], [q[1] for q in p]))
ZF = cur((1.0, -8.50), (1.5, -8.68), (2.2, -8.76), (3.0, -8.74), (3.45, -8.66), (3.75, -8.42), (4.15, -7.98), (4.55, -7.52), (4.88, -7.14), (5.2, -6.97), (6.2, -6.42), (7.2, -5.87), (7.7, -5.60), (8.0, -5.42))   # nose, bonnet, windscreen
LF = cur((1.0, 1.6), (3.5, 1.7), (4.88, 1.8), (5.3, 1.35), (8.0, 1.15)); PW = cur((1.0, 2.8), (3.5, 2.9), (4.9, 3.1), (5.4, 3.6), (8.0, 3.6)); HW = cur((1.0, 3.10), (1.5, 3.22), (2.6, 3.31), (3.80, 3.36), (3.98, 3.345), (4.2, 3.31), (6.0, 3.21), (7.4, 3.07), (8.0, 2.97))
OS = lambda sx, d: offset(SF(sx), (sx, 0, 0), d)   # the side, d studs deeper
ZR, YG, YS = 8.80, 7.95, 1.30   # rear face, rain gutter, sill
AX, WR, WX = (-6.35, 5.30), 1.15, 2.86   # axles, wheel radius, middle of the wheels
FLOOR = 2.35


def side(z, y):
    w, L = HW(y), LF(y); zc = ZF(y) + L
    if z < zc: p = PW(y); return w * max(0., 1 - min(1., (zc - z) / L) ** p) ** (1 / p)
    if z > ZR - .5: t = min(1., (z - ZR + .5) / .5); return w - .30 * (1 - (1 - t ** 2.4) ** (1 / 2.4))
    return w


def front(x, y): w, L, p = HW(y), LF(y), PW(y); return ZF(y) + L * (1 - max(0., 1 - min(1., abs(x) / w) ** p) ** (1 / p))
def rear(x, y): s = min(1., max(0., (HW(y) - abs(x)) / .30)); return ZR - .5 + .5 * (1 - (1 - s) ** 2.4) ** (1 / 2.4)
def xb(y): return .87 * HW(y)
def zb(y): return front(xb(y), y)
ease = lambda t: (1 - (1 - min(1., max(0., t))) ** 2.2) ** .6
def roof(x, z): a = min(1., abs(x) / max(.1, side(z, YG))); return YG + .58 * (1 - a ** 3) ** .6 * ease((z - front(min(abs(x), HW(YG) * .999), YG)) / 2.2) * ease((ZR + .01 - z) / .9)
SF = lambda sx: (lambda z, y: (sx * side(z, y), y, z)); SI = lambda sx: (lambda z, y: (sx * (side(min(z, 8.3), y) - .5 * max(0, z - 8.3)), y, z)); FF = lambda x, y: (x, y, front(x, y)); RF = lambda x, y: (x, y, rear(x, y)); TF = lambda x, z: (x, roof(x, z), z)
_a = [0.]; _y = np.linspace(1.2, 8, 137)
for q0, q1 in zip(_y, _y[1:]): _a.append(_a[-1] + math.hypot(q1 - q0, ZF(q1) - ZF(q0)))
ARC = lambda y: float(np.interp(y, _y, _a))
def arch(zc, r=(1.50, 1.42), y0=YS, n=10, y1=None):
    o = []; e = 2 / 2.3; a0 = math.asin(min(1, max(0, (y0 - WR) / r[1])) ** (1 / e)); a1 = math.pi - math.asin(min(1, max(0, ((y1 or y0) - WR) / r[1])) ** (1 / e))
    for i in range(n + 1): a = a1 + (a0 - a1) * i / n; o.append((zc + r[0] * math.copysign(abs(math.cos(a)) ** e, math.cos(a)), WR + r[1] * math.sin(a) ** e))
    return o
PIL = lambda y, d: (zb(y) + d, y)   # line beside the windscreen pillar
A2 = arch(AX[0], (1.63, 1.55), 1.50, 9)
DOOR = [(-2.42, 1.50), (-2.36, 1.58), (-2.36, 7.32), (-2.52, 7.50), PIL(7.50, .46), PIL(7.2, .42), PIL(6.6, .42), PIL(6.0, .42), (-6.02, 5.42), (-6.02, 2.72)] + [p for p in A2 if p[0] > -5.95 and p[1] < 2.70]
DWIN = [(-2.64, 4.78), (-2.62, 7.14), (-2.72, 7.26), PIL(7.26, .74), PIL(6.6, .68), PIL(6.0, .68), (-5.74, 5.50), (-5.76, 4.80), (-5.68, 4.72), (-2.72, 4.72)]
SLIDE = lambda d=0: rounded(-1.78 + d, 1.50 + d, 2.42 - d, 7.42 - d, .22, 2); ROPEN = lambda d=0: rounded(-2.66 + d, 2.10 + d, 2.66 - d, 7.60 - d, (.05, .28, .28, .05), 2)
LAMP = lambda s: rounded(*sorted((s * 1.62, s * 2.74))[:1], 2.50, sorted((s * 1.62, s * 2.74))[1], 3.30, .05, 1); GRILL = rounded(-1.50, 2.50, 1.50, 3.30, .05, 1) if BL else None
SCREEN = [(-.80 * HW(5.02), 5.04), (.80 * HW(5.02), 5.04), (.815 * HW(5.3), 5.3), (.80 * HW(7.5), 7.48), (.76 * HW(7.66), 7.66), (-.76 * HW(7.66), 7.66), (-.80 * HW(7.5), 7.48), (-.815 * HW(5.3), 5.3)]
HB = (3.80, 3.98, 6.2)   # heights where the side bends
YF = (1.55, 2.4, 3.45, 3.80, 3.98, 4.3, 4.6, 4.88, 5.3, 6.2, 7.2, YG); YB = (YS, 2.4, 3.80, 3.98, 6.2, 7.1, YG)   # both sheets of a seam use the same points
GAP = .032


def side_outline():
    return [(zb(1.55), 1.55)] + arch(AX[0], y1=1.55) + arch(AX[1]) + [(ZR - .084, y) for y in YB] + [(z, YG) for z in (8.3, 5, 1, -3, -4.6)] + [(zb(y), y) for y in YF[:0:-1]]


def bends(z0=-9, z1=9): return [[(z0, y), (z1, y)] for y in HB] + [[(zb(y) + d, y) for y in (1.4, 3.45, 3.98, 4.88)] for d in (.32, .95)] + [[(8.36, 1), (8.36, 9)]]


CH = {}   # numbers of the big charts


def body(B):
    """outer sheets, edges of the openings, gutter, bumpers, trim"""
    p = 'paint'
    for sx in (1, -1):
        out = (sx, 0, 0); L = B.panel(side_outline(), SF(sx), p, out, [DOOR] + ([SLIDE()] if sx > 0 else []), bends()); CH[sx] = B.n
        for h in [DOOR] + ([SLIDE()] if sx > 0 else []): B.panel(shrink(h, -.06), SF(sx), '_hole', out, chart=CH[sx])
        for h, d in zip(L[1:], (.182, .212)): B.rim(h, SF(sx), OS(sx, d), p, k=.7)
        for h, d in zip(([DOOR] + ([SLIDE()] if sx > 0 else [])), (.17, .20)): B.panel(h, SF(sx), 'rubber', out, [shrink(h, .09)], inside=d + .012, k=.5, smooth=False)
        for h, d, g in zip(([DOOR] + ([SLIDE()] if sx > 0 else [])), (.17, .20), (.45, .16)): B.panel([(min(z, -2.37) if h is DOOR else z, max(y, 2.67 if h is DOOR and i == 9 else 1.36)) if not (h is DOOR and i > 9) else shrink(h, -.03)[i] for i, (z, y) in enumerate(shrink(h, -g))], SF(sx), 'rib', (-sx, 0, 0), [shrink(h, .09)], inside=-(d + .05), k=.5, smooth=False); B.rim(shrink(h, .09), OS(sx, d + .012), OS(sx, d + .05), 'rubber', k=.4)
        if sx > 0: B.rim(shrink(SLIDE(), -.16), OS(1, .25), OS(1, .06), 'rib', 'out', k=.5)
        for i, zc in enumerate(AX): B.rim(arch(zc, y1=1.55 if i == 0 else None), SF(sx), OS(sx, .10), p, k=.6, closed=False)
    # nose: mask with holes for lamps and grille, windscreen frame
    ys = YF[1:7]; mo = [(-xb(1.55), 1.55), (-1.5, 1.55), (0, 1.55), (1.5, 1.55), (xb(1.55), 1.55)] + [(xb(y), y) for y in ys] + [(xb(4.88), 4.88), (1.6, 4.88), (0, 4.88), (-1.6, 4.88), (-xb(4.88), 4.88)] + [(-xb(y), y) for y in ys[::-1]]; fo = lambda q: (0, .3, -1); fv = lambda x, y: (x, ARC(y))
    L = B.panel(mo, FF, p, fo, [LAMP(1), LAMP(-1), GRILL], [[(-4, y), (4, y)] for y in (3.45, 3.80, 4.3)] + [[(s * .62 * HW(y), y) for y in (3.4, 4.0, 4.95)] for s in (1, -1)], uv=fv)
    for h, d in zip(L[1:], (.16, .16, .22)): B.rim(h, FF, lambda x, y, d=d: (x, y, front(x, y) + d), 'black', k=.6)
    B.box((0, 2.90, -8.50), (3.1, .86, .04), 'well', skip='ZxXyY', k=.4)
    for i in range(5): B.box((0, 2.60 + i * .15, -8.585), (2.98, .055, .13), 'black', skip='ZxX', k=.6, tag='bar')
    for x in (-.75, .75): B.box((x, 2.90, -8.56), (.05, .78, .10), 'black', skip='ZyY', k=.5, tag='bar2')
    yw = YF[8:11]; wo = [(-xb(4.88), 4.88), (-1.4, 4.88), (0, 4.88), (1.4, 4.88), (xb(4.88), 4.88)] + [(xb(y), y) for y in yw] + [(xb(YG), YG), (1.4, YG), (0, YG), (-1.4, YG), (-xb(YG), YG)] + [(-xb(y), y) for y in yw[::-1]]
    L = B.panel(wo, FF, p, lambda q: (0, .5, -1), [SCREEN], uv=fv); B.rim(L[1], FF, lambda x, y: (x, y - .02, front(x, y) + .15), 'rubber', k=.6)
    # rear frame
    xo = lambda y: HW(y) - .105; yr = YB; ro = [(-xo(y), y) for y in yr[::-1]] + [(xo(y), y) for y in yr]
    L = B.panel(ro, RF, p, (0, 0, 1), [ROPEN()]); CH['rear'] = B.n; B.panel(shrink(ROPEN(), -.06), lambda x, y: (x, y, ZR), '_hole', (0, 0, 1), chart=CH['rear'], smooth=False); B.rim(L[1], RF, lambda x, y: (x, y, ZR - .22), p, k=.7); B.panel(ROPEN(), lambda x, y: (x, y, ZR - .22), 'rubber', (0, 0, 1), [shrink(ROPEN(), .10)], k=.5, smooth=False)
    # roof
    zs = [zb(YG), -4.6, -3, 1, 5, 8.3]; xs = (0, .7, 1.4, 2.0); fr = [(x, front(x, YG)) for x in (-xb(YG), -2.0, -1.4, -.7, 0, .7, 1.4, 2.0, xb(YG))]; ro = fr + [(side(z, YG), z) for z in zs[1:]] + [(side(ZR - .084, YG), ZR - .084), (2.6, ZR + .009), (0, ZR + .009), (-2.6, ZR + .009), (-side(ZR - .084, YG), ZR - .084)] + [(-side(z, YG), z) for z in zs[:0:-1]]
    B.panel(ro, TF, 'roof', lambda p: (p.x * .3, .6, (p.z - 1.5) * .15), [], [[(s * f * side(z, YG), z) for z in (-5.2, -4.6, -2, 8.72)] for s in (1, -1) for f in (.965, .84, .5)] + [[(-HW(YG) * f, front(0, YG) + d + .28), (0, front(0, YG) + d), (HW(YG) * f, front(0, YG) + d + .28)] for d, f in ((.35, .90), (1.3, 1))] + [[(-3, z), (3, z)] for z in (8.0, 8.5)], k=.42)
    g = [(-xb(YG) - .02, front(xb(YG), YG) + .1)] + [(-side(z, YG), z) for z in (-4.6, 8.3)] + [(-side(8.62, YG), 8.62), (-2.6, ZR), (2.6, ZR), (side(8.62, YG), 8.62)] + [(side(z, YG), z) for z in (8.3, -4.6)] + [(xb(YG) + .02, front(xb(YG), YG) + .1)]
    B.tube([(x * 1.012, YG - .03, z + (.03 if z > 8.7 else 0)) for x, z in g], 0, p, flat=(.10, .09), k=.8); B.tube([(x, YG - .02, front(x, YG) - .02) for x in (-2.55, -1.4, 0, 1.4, 2.55)], 0, p, flat=(.07, .08), k=.7)
    # bumpers: black plastic in front (one corner grey and cracked), steel step behind
    q = [(-3.32, -6.98), (-3.30, -7.7), (-3.06, -8.45), (-2.5, -8.86), (-1.2, -9.05), (0, -9.09), (1.2, -9.05), (2.5, -8.86), (3.06, -8.45), (3.30, -7.7), (3.32, -6.98)]; pr = [(-.02, 1.30), (.0, 1.42), (.10, 1.50), (.10, 1.98), (.02, 2.10), (-.36, 2.15)]; v = []
    for i, (x, z) in enumerate(q):
        a, b = Vector(q[max(0, i - 1)]), Vector(q[min(len(q) - 1, i + 1)]); t = (b - a).normalized(); n = Vector((t.y, -t.x)); v += [(x + n.x * o, y, z + n.y * o) for o, y in pr]
    k = len(pr); f = []; uv = []; w = [0]; h = [0]
    for a, b in zip(q, q[1:]): w.append(w[-1] + math.dist(a, b))
    for a, b in zip(pr, pr[1:]): h.append(h[-1] + math.dist(a, b))
    for i in range(len(q) - 1):
        for j in range(k - 1): f.append((i * k + j, i * k + j + 1, (i + 1) * k + j + 1, (i + 1) * k + j)); uv.append([(w[i], h[j]), (w[i], h[j + 1]), (w[i + 1], h[j + 1]), (w[i + 1], h[j])])
    B.add(v, f, 'bumper', True, uv); B.sheet(v[:k], 'bumper', look=(0, 0, 1)); B.sheet(v[-k:], 'bumper', look=(0, 0, 1))
    B.box((0, 1.52, 9.14), (6.1, .10, .62), 'tread', skip='y'); B.box((0, 1.38, 9.42), (6.1, .22, .07), 'under', skip='yY'); [B.box((x, 1.34, 9.0), (.2, .26, .5), 'under', skip='z') for x in (-2.0, 2.0)]; [B.box((s * 3.02, 1.42, 9.16), (.10, .28, .66), 'black') for s in (1, -1)]
    # rub strip, handles, fuel cap, rail of the side door, mirrors, wipers, plates, exhaust, flaps, aerial, vent
    def strip(sx, z0, z1, y=3.02, h=.20):
        n = max(1, int((z1 - z0) / 7)); zz = [z0 + (z1 - z0) * i / n for i in range(n + 1)]
        for a, b in zip(zz, zz[1:]): xa, xb_ = side(a, y), side(b, y); B.box((sx * ((xa + xb_) / 2 + .02), y, (a + b) / 2), (.06, h, b - a + .004), 'black', rot=RY(sx * math.degrees(math.atan2(xb_ - xa, b - a))), skip='x' if sx > 0 else 'X', k=.8)
    strip(-1, -2.30, 3.72); strip(-1, 6.86, 8.66); strip(1, 2.50, 3.72); strip(1, 6.86, 8.66); [strip(s, zb(3.02) + .30, -7.90) for s in (1, -1)]
    B.box((3.355, 4.36, 4.9), (.07, .16, 4.7), 'black', skip='x', k=.7); B.box((3.40, 4.36, 4.9), (.05, .05, 4.6), 'steel', skip='x', k=.6)
    B.box((-3.33, 3.48, 7.55), (.07, .62, .62), p, skip='X'); B.cyl((-3.375, 3.48, 7.72), .05, .04, 'steel', 'x', 6, k=.6)
    for sx in (1, -1):
        x0 = side(-5.9, 4.6); B.tube([(sx * (x0 - .02), 4.62, -5.86), (sx * 3.86, 4.72, -6.02), (sx * 3.92, 6.12, -6.05), (sx * (side(-5.55, 6.3) - .02), 6.42, -5.55)], .035, 'black', 5, k=.7); B.box((sx * 3.93, 5.42, -6.06), (.60, 1.08, .14), 'black'); B.box((sx * 3.93, 5.42, -5.985), (.50, .96, .012), 'mirror', skip='zxXyY')
    for x in (-1.35, .55): y0 = 4.90; B.tube([(x, y0, front(x, y0) - .06), (x + .30, y0 + .07, front(x, y0 + .07) - .08), (x + 1.35, 5.72, front(x + 1.35, 5.72) - .07)], .022, 'black', 3, k=.6); B.box((x + .95, 5.40, front(x + .95, 5.40) - .045), (1.7, .035, .04), 'rubber', rot=RX(-29) @ RZ(35), k=.5)
    B.box((0, 1.74, -9.215), (1.72, .40, .03), 'plate', skip='ZxXyY', k=1.2); B.box((0, 1.90, 8.835), (1.72, .36, .03), 'plate2', skip='zxXyY', k=1.2); B.box((0, 2.09, 8.90), (.9, .05, .14), 'black', skip='z', k=.6)
    B.tube([(1.6, 1.02, 4.0), (1.7, .98, 7.6), (2.0, .98, 9.05)], .11, 'steel', 7, k=.6); [B.box((s * 2.88, 1.16, 6.98), (.74, .92, .04), 'rubber', k=.6) for s in (1, -1)]; [B.box((s * 2.88, 1.16, -4.66), (.74, .72, .04), 'rubber', k=.6) for s in (1, -1)]
    B.tube([(-3.02, 6.2, -6.05), (-3.10, 8.9, -5.4)], [.022, .010], 'steel', 3, k=.6); B.lathe((.9, roof(.9, 1.6) - .02, 1.6), [(.46, 0), (.46, .10), (.62, .13), (.60, .24), (.30, .32), (0, .33)], 'vent', 12)
    # below: frame, floor pan, wheel wells
    B.box((0, 1.37, -.53), (6.4, .06, 8.5), 'under', skip='YxXzZ', k=.18); B.box((0, 1.37, 7.8), (6.3, .06, 1.85), 'under', skip='YxXzZ', k=.18); [B.box((s * 1.7, 1.10, .1), (.30, .34, 17.2), 'under', skip='Y', k=.14, tag='beam') for s in (1, -1)]; B.lathe((0, 1.05, AX[1]), [(.0, -2.5), (.18, -2.45), (.18, -.5), (.44, -.3), (.44, .3), (.18, .5), (.18, 2.45), (0, 2.5)], 'under', 7, 'x', k=.25)
    for sx in (1, -1):
        for i, zc in enumerate(AX):
            a = arch(zc, (1.51, 1.43), YS, 10); B.rim(a, lambda z, y: (sx * (side(z, y) - .09), y, z), lambda z, y: (sx * 2.12, y, z), 'well', closed=False, k=.3, tag='well'); q = [(sx * 2.12, y, z) for z, y in a]; q = q if (Vector(q[1]) - Vector(q[0])).cross(Vector(q[-1]) - Vector(q[0])).x * sx > 0 else q[::-1]; B.sheet(q, 'well', k=.3, tag='well2')

def cabdoor(D, sx=1):
    """cab door on the right (the left one is its mirror image): skin with window hole, inner lining, handle"""
    o = shrink(DOOR, GAP); out = (sx, 0, 0); S0 = SF(sx); In = OS(sx, .17)
    L = D.panel(o, S0, 'door', out, [DWIN], bends(-6.2, -2)); M_ = D.panel(o, S0, 'lining', (-sx, 0, 0), [DWIN], [[(-6.2, 4.2), (-2, 4.2)]], inside=-.17); D.rim(L[0], S0, In, 'door', 'out', k=.6); D.rim(L[1], S0, In, 'rubber', k=.6)
    D.box((sx * (side(-2.9, 3.62) + .015), 3.62, -2.86), (.05, .20, .62), 'black', k=1.1); D.box((sx * (side(-2.9, 3.62) + .06), 3.64, -2.86), (.05, .07, .50), 'steel')
    x = side(-4, 3.3) - .17; D.box((sx * (x - .11), 3.55, -4.0), (.22, .16, 1.9), 'lining2', skip='X' if sx > 0 else 'x'); D.box((sx * (x - .06), 2.05, -3.7), (.16, .55, 2.0), 'lining2', skip='X' if sx > 0 else 'x'); D.cyl((sx * (x - .05), 3.22, -3.5), .10, .08, 'black', 'x', 8, k=.8); D.box((sx * (x - .13), 3.10, -3.5), (.05, .34, .07), 'black', k=.8); D.box((sx * (side(-5.15, 6) - .08), 6.1, -5.28), (.07, 2.6, .05), 'rubber', skip='yY', k=.6)
    strip = [(-5.90 + .02, 3.02), (-2.42, 3.02)]; a, b = strip[0][0], strip[1][0]; D.box((sx * (side(-4, 3.02) + .02), 3.02, (a + b) / 2), (.06, .20, b - a), 'black', skip='x' if sx > 0 else 'X', k=.8)


def reardoor(D, sx, win):
    """rear door, hinge at x = sx * 2.74. The right one (sx 1) is from another van"""
    a, b = sorted((sx * .02, sx * 2.632)); o = rounded(a, 2.132, b, 7.568, (.04, .26 if sx > 0 else .04, .04 if sx > 0 else .26, .04), 2); m = 'paint' if sx < 0 else 'primer'; w = [rounded(sx * 1.36 - .82, 4.95, sx * 1.36 + .82, 6.85, .14, 2)] if win else []
    F = lambda x, y: (x, y, ZR + .015); I_ = lambda x, y: (x, y, ZR - .15); L = D.panel(o, F, m, (0, 0, 1), w, smooth=False); D.panel(o, I_, 'indoor', (0, 0, -1), w, smooth=False, k=1.1); D.rim(L[0], F, I_, m, 'out', k=.7)
    if win: D.rim(L[1], F, I_, 'rubber', k=.7)
    for y in (2.75, 4.5, 6.9): D.box((sx * 2.52, y, ZR + .05), (.44, .16, .06), 'steel', skip='z', k=.8); D.cyl((sx * 2.75, y, ZR + .06), .055, .26, 'steel', 'y', 6, k=.7)
    for y in (2.40, 4.62 if win else 4.75, 7.28): D.box((sx * 1.33, y, ZR - .20), (2.4, .20, .10), 'indoor', skip='ZxX', k=.9)
    D.box((sx * .16, 4.85, ZR - .20), (.14, 5.2, .10), 'indoor', skip='ZyY', k=.9); D.box((sx * 2.50, 4.85, ZR - .20), (.14, 5.2, .10), 'indoor', skip='ZyY', k=.9)
    if sx > 0: D.box((.0, 4.85, ZR + .032), (.13, 5.40, .03), 'rubber', skip='yY', k=.7)
    if sx > 0: D.box((.40, 3.92, ZR + .04), (.30, .52, .06), 'black', skip='z'); D.box((.40, 3.92, ZR + .10), (.16, .34, .08), 'black', skip='z')
    else: D.box((-.16, 3.92, ZR - .26), (.10, .30, .10), 'black', k=.8); D.tube([(-.16, 2.5, ZR - .28), (-.16, 7.2, ZR - .28)], .025, 'steel', 4, k=.6)
    if sx > 0: D.box((.22, 3.92, ZR - .28), (.26, .34, .10), 'black', k=.8); D.box((.34, 3.98, ZR - .36), (.38, .08, .05), 'steel', k=.8); D.tube([(1.2, 3.35, ZR - .17), (1.25, 3.35, ZR - .33), (1.95, 3.35, ZR - .33), (2.0, 3.35, ZR - .17)], .035, 'black', 5, k=.7)


def slidedoor(D):
    o = shrink(SLIDE(), GAP); S0 = SF(1); In = OS(1, .18); L = D.panel(o, S0, 'door', (1, 0, 0), [], [[(-9, y), (9, y)] for y in HB]); D.panel(o, S0, 'indoor', (-1, 0, 0), [], [[(-9, y), (9, y)] for y in (4.2, 6.0)], inside=-.18, k=.8); D.rim(L[0], S0, In, 'door', 'out', k=.6)
    D.box((side(-1.2, 3.62) + .015, 3.62, -1.30), (.05, .20, .62), 'black'); D.box((side(-1.2, 3.62) + .06, 3.64, -1.30), (.05, .07, .50), 'steel'); D.box((side(0, 3.02) + .02, 3.02, .32), (.06, .20, 4.06), 'black', skip='x', k=.8); D.box((3.36, 4.36, 2.22), (.12, .22, .30), 'steel', k=.8)
    for z in (-1.0, .32, 1.7): D.box((side(z, 5.2) - .25, 5.0, z), (.14, 4.4, .24), 'indoor', skip='XyY', k=.8, rot=RZ(1.7))
    D.box((side(-1.3, 3.8) - .27, 3.75, -1.45), (.10, .36, .22), 'black', k=.8); D.box((side(-1.3, 3.8) - .36, 3.82, -1.32), (.05, .08, .42), 'steel', k=.8)


def wheel(W):
    """outside = +x, axle = x"""
    R = WR; W.lathe((0, 0, 0), [(R * .93, -.35), (R, -.22), (R, .22), (R * .92, .36), (R * .62, .33)], 'tyre', 14, 'x'); W.lathe((0, 0, 0), [(R * .63, .33), (R * .56, .10), (R * .47, .02)], 'rim', 14, 'x'); W.lathe((0, 0, 0), [(R * .47, .02), (R * .22, .15), (R * .17, .22), (0, .24)], 'rim', 14, 'x'); W.lathe((0, 0, 0), [(0, -.35), (R * .93, -.35)], 'tyre', 14, 'x', k=.5)

def lamps():
    o = {}
    for n, s in (('HeadR', 1), ('HeadL', -1)):
        q = Shape(); L = LAMP(s); q.panel(shrink(L, .03), lambda x, y: (x, y, front(x, y) + .02), 'headglass', (0, 0, -1), k=1.3); o[n] = q
        t = Shape(); a, b = sorted((s * 2.76, s * 3.16)); t.panel(rounded(a, 2.55, b, 4.10, .05, 1), lambda x, y: (x, y, rear(x, y) + .06), 'tailglass', (0, 0, 1), [], [[(s * 2.98, 2), (s * 2.98, 5)], [(-5, 3.10), (5, 3.10)], [(-5, 3.60), (5, 3.60)]], k=1.4); rm = rounded(a, 2.55, b, 4.10, .05, 1); t.rim(rm, lambda x, y: (x, y, rear(x, y) + .06), lambda x, y: (x, y, rear(x, y) - .02), 'tailglass', 'out', k=.7); o['Tail' + n[-1]] = t
        i = Shape(); a, b = sorted((s * 1.64, s * 2.72)); i.panel(rounded(a, 2.20, b, 2.44, .04, 1), lambda x, y: (x, y, front(x, y) - .035), 'amber', (0, 0, -1), k=1.2); i.rim(rounded(a, 2.20, b, 2.44, .04, 1), lambda x, y: (x, y, front(x, y) - .035), lambda x, y: (x, y, front(x, y) + .03), 'amber', 'out', k=.6); o['Blink' + n[-1]] = i
    return o


def glass():
    o = {}; q = Shape(); q.panel(shrink(SCREEN, -.015), FF, 'glass', (0, .5, -1), [], [[(0, 4), (0, 8)], [(-1.6, 4), (-1.6, 8)], [(1.6, 4), (1.6, 8)]], inside=.07); q.panel(shrink(SCREEN, -.015), FF, 'glass', (0, -.5, 1), [], [[(0, 4), (0, 8)], [(-1.6, 4), (-1.6, 8)], [(1.6, 4), (1.6, 8)]], inside=-.08); o['GlassF'] = q
    for n, s in (('GlassFR', 1), ('GlassFL', -1)): q = Shape(); [q.panel(shrink(DWIN, -.02), SF(s), 'glass', (s * k, 0, 0), [], [[(-7, 6), (0, 6)]], inside=.07 if k > 0 else -.085) for k in (1, -1)]; o[n] = q
    q = Shape(); w = rounded(-1.36 - .84, 4.93, -1.36 + .84, 6.87, .14, 2); [q.panel(w, lambda x, y: (x, y, ZR - .06 + .008 * k), 'glass', (0, 0, k), smooth=False) for k in (1, -1)]; o['GlassRL'] = q; return o


def inner(x0, z, y, d): return x0 * (side(z, y) - d)
def ceil_(x, z, d=.10): return roof(min(abs(x), side(z, YG) * .97) * (1 if x >= 0 else -1), z) - d
Z0, Z1 = -2.30, 8.58   # wall behind the cab, end of the load floor


def cargo(I):
    """load room: bare sheet and ribs above, plywood below, benches out of old shelf boards over the wheel boxes, tie-down rails, straps"""
    up = (0, 1, 0); fl_ = [(3.21, Z0), (3.21, 3.70), (2.04, 3.70), (2.04, 6.90), (3.21, 6.90), (3.21, Z1)]; I.panel(fl_ + [(-x, z) for x, z in fl_[::-1]], lambda x, z: (x, FLOOR, z), 'floor', up, k=1.05, smooth=False); I.box((0, FLOOR - .09, Z1 + .01), (5.3, .26, .07), 'steel', skip='zyxX', k=.9); I.box((0, FLOOR + .02, Z1 - .11), (5.3, .04, .22), 'steel', skip='yxXz', k=.9)
    for x in (-1.55, 1.55): I.box((x, FLOOR + .012, 3.1), (.17, .024, 10.4), 'rail', skip='yzZ', k=1.1)
    for sx in (1, -1):
        hol = [SLIDE()] if sx > 0 else []; W_ = SI(sx); I.panel([(Z0, FLOOR), (3.70, FLOOR), (3.80, 2.66), (6.80, 2.66), (6.90, FLOOR), (Z1, FLOOR), (Z1, 4.0), (Z1, 6.2), (Z1, 7.5), (Z1, 7.99), (Z0, 7.99), (Z0, 7.5), (Z0, 6.2), (Z0, 4.0)], W_, 'skin', (-sx, 0, 0), hol, [[(-9, y), (9, y)] for y in (6.2, 7.5)] + [[(8.29, 1), (8.29, 9)]], inside=-.07, k=.8)
        for z in ((-1.95, 2.72, 4.05, 5.4, 6.75, 8.05) if sx > 0 else (-1.95, -.6, .75, 2.1, 3.45, 4.8, 6.15, 7.5)):   # pressed ribs
            q = [(side(z, y) - .07, y) for y in (4.95, 6.6, 7.90)]; v = [(sx * (x - (dd)), y, z + e) for x, y in q for e, dd in ((-.17, 0), (-.10, .15), (.10, .15), (.17, 0))]; f = [(4 * i + j, 4 * i + j + 1, 4 * i + j + 5, 4 * i + j + 4)[::sx] for i in range(2) for j in range(3)]; w = [0, .17, .37, .54]; h = [0, 1.65, 2.95]
            I.add(v, f, 'rib', True, [[(w[j], h[i]), (w[j + 1], h[i]), (w[j + 1], h[i + 1]), (w[j], h[i + 1])][::sx] for i in range(2) for j in range(3)], .8, ('rib', sx))
        for a, b, y0 in (((2.50, 3.66, 2.40), (3.70, 6.90, 2.95), (6.94, 8.40, 2.40)) if sx > 0 else ((-2.24, .66, 2.40), (.70, 3.66, 2.40), (3.70, 6.90, 2.95), (6.94, 8.40, 2.40))):   # plywood
            I.panel([(a, y0), (b, y0), (b, 4.0), (b, 5.02), (a, 5.02), (a, 4.0)], W_, 'ply', (-sx, 0, 0), [], [[(-9, 4.0), (9, 4.0)]], inside=-.16, k=.9); I.rim([(b, 5.02), (a, 5.02)], OS(sx, .16), OS(sx, .06), 'ply', (0, 1, 0), closed=False, k=.5)
        n = 5; zc = AX[1]; pts = [(zc + 1.62 * math.cos(math.pi * i / n), FLOOR + .02 + .62 * math.sin(math.pi * i / n) ** .7) for i in range(n + 1)]; I.rim(pts, lambda z, y: (sx * 3.12, y, z), lambda z, y: (sx * 2.02, y, z), 'skin', 'out', closed=False, k=.6, smooth=True, tag='wbox'); q = [(sx * 2.02, y, z) for z, y in pts]; I.sheet(q, 'skin', k=.6, tag='wbox2', look=(-sx, 0, 0))
        a, b = ((2.62, 7.05) if sx > 0 else (-2.20, 7.05)); x0 = 2.98   # bench: two shelf boards on angle iron
        I.box((sx * (x0 - .36), 3.90, (a + b) / 2), (.70, .11, b - a), 'shelf', skip='X' if sx > 0 else 'x'); I.box((sx * (x0 - 1.06), 3.90 - .01, (a + b) / 2 + .04), (.66, .11, b - a - .1), 'shelf'); I.box((sx * (x0 - 1.40), 3.86, (a + b) / 2), (.03, .20, b - a), 'rail', skip='yzZ', k=1.1)
        for z in ([a + .15, b - .15] if sx > 0 else [a + .15, a + 3.1, 3.55, b - .15]): I.box((sx * (x0 - 1.32), 3.10, z), (.12, 1.5, .12), 'frame', skip='yY', k=.7); I.box((sx * (x0 - .7), 3.80, z), (1.3, .10, .12), 'frame', skip='xXY', k=.6)
        I.box((sx * (x0 - 1.32), 2.75, (a + (b if sx < 0 else b)) / 2), (.08, .10, b - a - .3), 'frame', skip='zZ', k=.6)
    hz = lambda y: side(8.3, y) - .19; o = [(-hz(y), y) for y in (FLOOR - .02, 4.0, 6.2, 7.4, 7.96)] + [(t * (side(8.3, YG) - .07), ceil_(t * (side(8.3, YG) - .07), Z1) + .02) for t in (-.80, -.45, 0, .45, .80)] + [(hz(y), y) for y in (7.96, 7.4, 6.2, 4.0, FLOOR - .02)]; q = [p for p in ROPEN(.10) if p[1] > 3] ; I.panel(o, lambda x, y: (x, y, Z1 - .01), 'skin', (0, 0, -1), [[(-2.56, FLOOR), (2.56, FLOOR)] + q], k=.6, smooth=False)
    # ceiling
    zc = (Z0, .4, 3.2, 6.0, 7.9, 8.3, Z1); xs = (-1, -.80, -.45, 0, .45, .80, 1); X = lambda t, z: t * (side(min(z, 8.3), YG) - .07); v = [(X(t, z), ceil_(X(t, z), z), z) for z in zc for t in xs]; m = len(xs); f = [(i * m + j, i * m + j + 1, (i + 1) * m + j + 1, (i + 1) * m + j) for i in range(len(zc) - 1) for j in range(m - 1)]; I.add(v, f, 'skin', True, [[(v[i][0], v[i][2]) for i in q] for q in f], .55)
    for z in (-1.3, .75, 2.8, 4.85, 6.9):
        xb5 = (-1, -.72, 0, .72, 1); m = 5; q = [(X(t, z), ceil_(X(t, z), z)) for t in xb5]; v = [(x, y - dd, z + e) for x, y in q for e, dd in ((-.17, 0), (-.10, .13), (.10, .13), (.17, 0))]; f = [(4 * i + j, 4 * (i + 1) + j, 4 * (i + 1) + j + 1, 4 * i + j + 1) for i in range(m - 1) for j in range(3)]; w = [0, .17, .37, .54]; I.add(v, f, 'rib', True, [[(w[j], q[i][0]), (w[j], q[i + 1][0]), (w[j + 1], q[i + 1][0]), (w[j + 1], q[i][0])] for i in range(m - 1) for j in range(3)], .7, 'bow')
    # wall behind the cab with window, both sides
    hw = lambda y: side(Z0, y) - .06; o = [(-hw(y), y) for y in (FLOOR, 4.0, 6.2, 7.4, 7.9)] + [(x, ceil_(x, Z0) + .02) for x in (-2.75, -2.3, -1.3, 0, 1.3, 2.3, 2.75)] + [(hw(y), y) for y in (7.9, 7.4, 6.2, 4.0, FLOOR)]; h = rounded(-1.55, 5.02, 1.55, 6.42, .12, 2); F = lambda d: (lambda x, y: (x, y, Z0 + d)); L = I.panel(o, F(0), 'bulk', (0, 0, 1), [h], k=.9, smooth=False); o2 = [(x, y if y > 3 else 1.95) for x, y in o]; I.panel(o2, F(-.07), 'bulkcab', (0, 0, -1), [h], k=.7, smooth=False); I.rim(L[1], F(.05), F(-.12), 'rubber', k=.6)
    I.panel(shrink(h, -.10), F(.05), 'rubber', (0, 0, 1), [h], k=.6, smooth=False); I.panel(shrink(h, -.10), F(-.12), 'rubber', (0, 0, -1), [h], k=.6, smooth=False)
    for y in (5.38, 5.72, 6.06): I.tube([(-1.52, y, Z0 + .10), (1.52, y, Z0 + .10)], .028, 'steel', 5, caps=False, k=.7, tag='guard')
    # things of Rosa's: folded blankets, straps, tool box, spare rope, work lamp, handle
    I.box((-2.32, 4.10, -.95), (1.15, .30, 1.7), 'blanket', .07, rot=RY(4), skip='y'); I.box((-2.36, 4.36, -.98), (1.05, .24, 1.5), 'blanket2', .06, rot=RY(-5), skip='y')
    for z, x, l in ((1.35, -2.90, 1.9), (1.62, -2.88, 1.3)): I.grid(lambda u, v, z=z, x=x, l=l: (x + .05 * math.sin(v * 3) + .02, 7.0 - v * l, z + (u - .5) * .17 + .05 * math.sin(v * 5)), 1, 4, 'strap', back=True, k=.9)
    I.box((-2.88, 7.05, 1.5), (.06, .10, .6), 'rail', k=.7); I.box((2.22, 2.72, 7.75), (.85, .60, 1.25), 'toolbox', .04, rot=RY(-6), skip='y'); I.tube([(2.10, 3.02, 7.35), (2.12, 3.17, 7.45), (2.20, 3.17, 8.05), (2.20, 3.02, 8.15)], .035, 'steel', 5, k=.7)
    I.box((0, ceil_(0, 1.75) - .06, 1.75), (.52, .12, 1.15), 'frame', .02, skip='Y', k=.8); I.tube([(2.76, 4.3, 8.42), (2.66, 4.4, 8.40), (2.66, 5.7, 8.40), (2.76, 5.8, 8.42)], .04, 'strapy', 4, k=.8); I.tube([(-2.76, 4.3, 8.42), (-2.66, 4.4, 8.40), (-2.66, 5.7, 8.40), (-2.76, 5.8, 8.42)], .04, 'strapy', 4, k=.8)


def cab(I):
    """driver on the left (x -1.62). Engine box in the middle, flat dashboard, two seats"""
    yf = 1.95; fl_ = [(3.12, Z0 - .07), (3.12, -4.72), (2.11, -4.72), (2.11, -7.2)]; I.panel(fl_ + [(-x, z) for x, z in fl_[::-1]], lambda x, z: (x, yf, z), 'mat', (0, 1, 0), k=.8, smooth=False); fw = [(2.11, yf), (2.11, 2.72), (3.1, 2.72), (3.1, 4.3)]; I.panel(fw + [(-x, y) for x, y in fw[::-1]], lambda x, y: (x, y, -6.9 - (y - yf) * .06), 'mat', (0, 0, 1), k=.5, smooth=False)
    for sx in (1, -1): I.panel([(-7.2, 2.60), (-5.8, 2.60), (-5.8, 5.8)] + [(zb(y) + .02, y) for y in (5.8, 5.3, 4.88)] + [(-7.2, 4.2)], SF(sx), 'mat', (-sx, 0, 0), inside=-.13, k=.5)
    I.box((0, 2.62, -4.9), (1.25, 1.36, 3.5), 'hump', .10, skip='yz', k=.8)
    for sx in (1, -1): # inner side of the front wheel boxes
        a = arch(AX[0], (1.62, 1.54), yf, 7); I.rim(a, lambda z, y: (sx * 3.15, y, z), lambda z, y: (sx * 2.10, y, z), 'mat', 'out', closed=False, k=.5, tag='fw'); q = [(sx * 2.10, y, z) for z, y in a]; q = q if (Vector(q[1]) - Vector(q[0])).cross(Vector(q[-1]) - Vector(q[0])).x * sx < 0 else q[::-1]; I.sheet(q, 'mat', k=.5, tag='fw2')
    d = [(-7.30, 4.84), (-6.55, 4.80), (-6.28, 4.66), (-6.20, 4.42), (-6.30, 3.95), (-6.62, 3.70), (-7.25, 3.66)]; xs = (-3.10, -2.6, -1.7, 0, 1.7, 2.6, 3.10); w = [0]; [w.append(w[-1] + math.dist(a, b)) for a, b in zip(d, d[1:])]; n = len(d); v = [(x, y, max(z, front(x, y) + .10)) for x in xs for z, y in d]; I.add(v, [(i * n + j, i * n + j + 1, (i + 1) * n + j + 1, (i + 1) * n + j) for i in range(6) for j in range(n - 1)], 'dash', True, [[(xs[i], w[j]), (xs[i], w[j + 1]), (xs[i + 1], w[j + 1]), (xs[i + 1], w[j])] for i in range(6) for j in range(n - 1)]); I.prism([(-6.95, 4.80), (-6.42, 5.10), (-6.18, 5.08), (-6.16, 4.42), (-6.95, 4.42)], -2.38, -.86, 'dash', plane='zy', caps='zZ', k=1.0); I.sheet([(-2.28, 4.50, -6.152), (-.96, 4.50, -6.152), (-.96, 5.0, -6.165), (-2.28, 5.0, -6.165)], 'gauges', k=1.6, look=(0, 0, 1))
    I.box((.05, 4.20, -6.24), (1.05, .62, .10), 'dash', .02, skip='z', k=1.0); I.box((1.75, 4.20, -6.22), (1.5, .42, .08), 'dash', .02, skip='z', k=1.0)
    # steering wheel
    c = Vector((-1.62, 4.62, -5.52)); R = RX(-38); q = lambda x, y, z: tuple(c + R @ Vector((x, y, z))); I.tube([q(.70 * math.cos(2 * math.pi * i / 14), .70 * math.sin(2 * math.pi * i / 14), 0) for i in range(14)], .055, 'wheelrim', 5, closed=True, k=1.0); I.box(q(0, .02, -.03), (.42, .26, .10), 'wheelrim', .03, rot=R, k=.9); [I.box(q(s * .42, .0, -.02), (.50, .10, .05), 'wheelrim', rot=R @ RZ(-s * 12), skip='xX', k=.8, tag='spoke') for s in (1, -1)]; I.tube([q(0, 0, -.06), q(0, 0, -.95)], .09, 'black', 6, k=.6); I.tube([q(-.05, .0, -.30), q(-.62, .12, -.34)], .025, 'black', 4, k=.6)
    # seats
    for x in (-1.62, 1.62):
        t = 'seat'; I.box((x, 2.45, -3.62), (1.25, 1.0, 1.25), 'frame', skip='yY', k=.5, tag=t + 'a'); I.box((x, 3.14, -3.68), (1.62, .40, 1.72), 'vinyl', .11, skip='y', k=1.0); I.box((x, 4.26, -2.80), (1.58, 2.15, .36), 'vinyl', .11, rot=RX(9), k=1.0); I.box((x, 5.62, -2.62), (.86, .50, .24), 'vinyl', rot=RX(9), k=.9)
    I.tube([(.12, 3.28, -5.15), (.06, 3.75, -5.02), (.02, 4.05, -4.98)], .03, 'steel', 5, k=.7); I.lathe((.02, 4.12, -4.97), [(0, -.09), (.075, -.05), (.085, .02), (.05, .08), (0, .09)], 'black', 7, k=.9); I.lathe((.075, 3.66, -5.04), [(.042, -.03), (.062, 0), (.042, .03)], 'tie', 7, rot=RX(-14), k=.8); I.box((-.45, 3.42, -3.6), (.09, .12, 1.0), 'black', rot=RX(12), k=.6)
    # ceiling, pillars, sun visors, mirror
    zc = (-4.1, -3.2, Z0 - .07); xs = (-1, -.75, -.35, 0, .35, .75, 1); X = lambda t, z: t * (side(z, YG) - .07); fr = [(t * xb(7.7), 7.70, front(t * xb(7.7), 7.7) + .10) for t in xs]; v = fr + [(X(t, z), ceil_(X(t, z), z, .09), z) for z in zc for t in xs]; m = 7; f = [(i * m + j, i * m + j + 1, (i + 1) * m + j + 1, (i + 1) * m + j) for i in range(3) for j in range(6)]; I.add(v, f, 'liner', True, [[(v[i][0], v[i][2]) for i in q] for q in f], .6)
    B_ = [(-xb(y), y) for y in (4.86, 5.3, 6.2, 7.2, 7.9)] + [(xb(y), y) for y in (7.9, 7.2, 6.2, 5.3, 4.86)]; I.panel(B_, FF, 'liner', (0, -.3, 1), [shrink(SCREEN, -.01)], inside=-.16, k=.6)
    for sx in (1, -1):
        I.rim([(-2.36, 7.86), (-4.9, 7.86)], lambda z, y: (sx * (side(z, y) - .22), y, z), lambda z, y: (sx * (side(z, YG) - .45), 8.06, z), 'liner', (-sx, -1, 0), closed=False, k=.5)
        I.box((sx * 1.62, 7.46, -5.32), (1.55, .06, .62), 'visor', rot=RX(-14), k=.8)
    I.box((0, 7.02, -5.45), (.92, .28, .08), 'black', rot=RX(12), k=.8); I.sheet([(-.42, 6.91, -5.39), (.42, 6.91, -5.39), (.42, 7.13, -5.43), (-.42, 7.13, -5.43)], 'mirror', k=.8, look=(0, 0, 1)); I.tube([(0, 7.15, -5.5), (0, 7.5, -5.62)], .025, 'black', 4, k=.5)
    # on the dash: small fan, folded road map, thermos in its holder, belts
    I.lathe((.62, 4.86, -6.62), [(.17, -.05), (.17, 0), (.05, .04), (.03, .22)], 'black', 8, k=.7); I.lathe((.62, 5.28, -6.58), [(.05, -.10), (.20, -.08), (.25, 0), (.20, .06), (0, .08)], 'fan', 12, 'z', RX(-8), k=1.1); I.lathe((.62, 5.28, -6.58), [(0, -.12), (.12, -.10), (.13, .0)], 'black', 7, 'z', RX(-8), k=.6)
    p = [(1.15, 4.845, -6.90), (2.05, 4.845, -6.83), (2.01, 4.835, -6.42), (1.11, 4.835, -6.49)]; m = [(0, 0), (1.0, 0), (1.0, .43), (0, .43)]; I.sheet(p, 'map', m, k=1.4, look=(0, 1, 0)); I.sheet([(1.20, 4.865, -6.88), (1.72, 4.96, -6.85), (1.69, 4.95, -6.45), (1.16, 4.855, -6.49)], 'map', [(1.05, 0), (1.6, 0), (1.6, .43), (1.05, .43)], k=1.4, look=(0, 1, 0))
    I.lathe((-.36, 3.30, -5.75), [(.16, 0), (.16, .55), (.13, .64), (.12, .90), (0, .92)], 'thermos', 9, k=1.0)
    for sx in (1, -1): I.grid(lambda u, v, sx=sx: (sx * (2.88 - .10 * math.sin(v * 3.1)), 6.75 - v * 4.3, -2.62 - .12 * v + (u - .5) * .17), 1, 3, 'strap', back=True, k=.8, tag='belt')


def more_parts():
    o = {}; q = Shape(); q.box((0, ceil_(0, 1.75) - .15, 1.75), (.40, .07, 1.0), 'roomlamp', .02, skip='Y'); o['RoomLamp'] = q
    q = Shape(); h = rounded(-1.57, 5.0, 1.57, 6.44, .12, 2); [q.panel(h, lambda x, y: (x, y, Z0 - .035 + .006 * k), 'glass', (0, 0, k), smooth=False) for k in (1, -1)]; o['GlassBack'] = q; return o


OUT_SET = ('Body', 'DoorFR', 'DoorRL', 'DoorRR', 'SideDoor', 'Wheel', 'HeadR', 'HeadL', 'TailR', 'TailL', 'BlinkR', 'BlinkL'); IN_SET = ('Cargo', 'Cab', 'RoomLamp')


def shape():
    reset(); S = {}; B = Shape(); body(B); S['Body'] = B
    for n, f in (('DoorFR', lambda s: cabdoor(s, 1)), ('DoorRL', lambda s: reardoor(s, -1, True)), ('DoorRR', lambda s: reardoor(s, 1, False)), ('SideDoor', slidedoor), ('Wheel', wheel)): q = Shape(); f(q); S[n] = q
    I = Shape(); cargo(I); S['Cargo'] = I; I = Shape(); cab(I); S['Cab'] = I; S.update(lamps()); S.update(glass()); S.update(more_parts()); O = {n: s.obj(n, 40, weld=.0008 if n in ('Body', 'DoorFR', 'DoorRL', 'DoorRR', 'SideDoor') else 0) for n, s in S.items()}; print({n: tris(o) for n, o in O.items()})
    if 'draft' in sys.argv: return draft('van', [o for n, o in O.items() if n != 'Wheel'] + wheels(O) + [flipped(O['DoorFR'], 'DoorFL')])
    pack([O[n] for n in OUT_SET], 1024, 3, fit=[(O['DoorFR'], 1, O['Body'], CH[1]), (O['DoorFR'], 2, O['Body'], CH[-1]), (O['SideDoor'], 1, O['Body'], CH[1]), (O['DoorRL'], 1, O['Body'], CH['rear']), (O['DoorRR'], 1, O['Body'], CH['rear'])]); pack([O[n] for n in IN_SET], 1024, 3); save('van')


def wheels(O): return [moved(O['Wheel'], f"Wheel{'FR'[i]}{'R' if s > 0 else 'L'}", s * WX, WR, z, ID3 if s > 0 else RY(180)) for i, z in enumerate(AX) for s in (1, -1)]


def bake():
    O = load('van'); w = wheels(O); buffers('van_out', [[O['Body']]] + [[O[n]] for n in OUT_SET[1:]], extra={0: w}, wear=.09)
    for q in w: bpy.data.objects.remove(q)
    buffers('van_in', [[O['Cargo'], O['Cab'], O['RoomLamp']]], ground=False, extra={0: [O['Body']]}, wear=.08)


STK = (1.06, 1.70, 4.045, 4.345, 100, 50)   # sticker on the dashboard beside the radio: x x y y, pixels


def free(w=STK[4], h=STK[5]):
    """first empty place of this size in the picture of the inside"""
    ok = np.load(f'{base.WORK}/van_in.npz')['ok']; I = np.pad(ok.astype(np.int64).cumsum(0).cumsum(1), ((1, 0), (1, 0))); y, x = np.nonzero(I[h:, w:] - I[:-h, w:] - I[h:, :-w] + I[:-h, :-w] == 0); return int(x[0]), int(y[0])


def paint():
    import van_paint as VP
    if 'sticker' in sys.argv: return VP.sticker()
    if 'in' not in sys.argv: VP.out()
    if 'out' not in sys.argv: VP.inside()


def write_():
    O = load('van'); q = Shape(); x0, x1, y0, y1, w, h = STK; q.sheet([(x0, y0, -6.171), (x1, y0, -6.171), (x1, y1, -6.171), (x0, y1, -6.171)], 'sticker', [(0, 0), (1, 0), (1, 1), (0, 1)], look=(0, 0, 1)); q = q.obj('Stk', wn=False); fx, fy = free(); u = np.empty(8, np.float32); q.data.uv_layers['L'].data.foreach_get('uv', u); u = u.reshape(-1, 2); q.data.uv_layers['UVMap'].data.foreach_set('uv', np.stack([(fx + 3 + u[:, 0] * (w - 6)) / 1024, 1 - (fy + 3 + (1 - u[:, 1]) * (h - 6)) / 1024], 1).astype(np.float32).ravel()); O['Cab'].name = 'CabA'; join([O['CabA'], q], 'Cab')
    A, B, G = {'set': 'DK_VanOut'}, {'set': 'DK_VanIn'}, {'color': [16, 19, 22], 'material': 'Glass', 'transparency': .55, 'rough': .06}; m = {'Body': (O['Body'], A), 'Cargo': (O['Cargo'], B), 'Cab': (O['Cab'], B)}
    m['DoorFR'] = (O['DoorFR'], A); m['DoorFL'] = (flipped(O['DoorFR'], 'DoorFL_'), A)
    for n in ('DoorRL', 'DoorRR', 'SideDoor'): m[n] = (O[n], A)
    for w in wheels(O): m[w.name] = (w, A)
    for n in ('HeadL', 'HeadR', 'BlinkL', 'BlinkR', 'TailL', 'TailR'): m[n] = (O[n], A)
    m['RoomLamp'] = (O['RoomLamp'], B)
    for n in ('GlassF', 'GlassFL', 'GlassFR', 'GlassRL', 'GlassBack'): m[n] = (O[n], G)
    H = [{'mesh': 'DoorFR', 'at': [3.27, 3, -5.98], 'axis': [0, 1, 0], 'open': 62, 'with': ['GlassFR']}, {'mesh': 'DoorFL', 'at': [-3.27, 3, -5.98], 'axis': [0, 1, 0], 'open': -62, 'with': ['GlassFL']}, {'mesh': 'GlassFR', 'at': [3.27, 3, -5.98], 'axis': [0, 1, 0], 'open': 62}, {'mesh': 'GlassFL', 'at': [-3.27, 3, -5.98], 'axis': [0, 1, 0], 'open': -62},
         {'mesh': 'DoorRR', 'at': [2.76, 4.8, 8.87], 'axis': [0, 1, 0], 'open': 108, 'max': 250}, {'mesh': 'DoorRL', 'at': [-2.76, 4.8, 8.87], 'axis': [0, 1, 0], 'open': -108, 'max': -250, 'with': ['GlassRL']}, {'mesh': 'GlassRL', 'at': [-2.76, 4.8, 8.87], 'axis': [0, 1, 0], 'open': -108},
         {'mesh': 'SideDoor', 'slide': True, 'axis': [.084, 0, 1], 'open': 4.35, 'note': 'first .36 out (+x), then back (+z)'}] + [{'mesh': f"Wheel{'FR'[i]}{q}", 'at': [s_ * WX, WR, z], 'axis': [1, 0, 0], 'spin': True} for i, z in enumerate(AX) for s_, q in ((1, 'R'), (-1, 'L'))]
    C = [BOX(0, 2.18, 3.15, 6.2, .32, 11.1), BOX(-3.16, 5.2, 3.2, .3, 5.8, 11), BOX(3.16, 5.2, 5.6, .3, 5.8, 6.3), BOX(3.16, 4.5, .32, .3, 6, 4.2, part='SideDoor'), BOX(0, 8.2, 1.5, 6, .4, 14), BOX(0, 5.1, -2.34, 6.2, 5.7, .2), BOX(0, 4.9, -4.4, 6.4, 6.4, 3.9), BOX(0, 3.1, -7.6, 6.2, 3.6, 2.9), BOX(-2.28, 3.1, 2.4, 1.45, 1.6, 9.2), BOX(2.28, 3.1, 4.8, 1.45, 1.6, 4.5), BOX(-1.33, 4.85, 8.74, 2.6, 5.4, .18, part='DoorRL'), BOX(1.33, 4.85, 8.74, 2.6, 5.4, .18, part='DoorRR'), BOX(0, 1.45, 9.1, 6.2, .3, .7)]
    L = [{'name': n, 'at': [s_ * 2.18, 2.9, -8.95], 'dir': [0, -.07, -1], 'kind': 'spot', 'angle': 70, 'range': 60, 'color': [255, 226, 176], 'mesh': n} for n, s_ in (('HeadL', -1), ('HeadR', 1))] + [{'name': n, 'at': [s_ * 2.96, 3.6, 8.95], 'dir': [0, 0, 1], 'kind': 'point', 'range': 9, 'color': [255, 40, 26], 'mesh': n} for n, s_ in (('TailL', -1), ('TailR', 1))] + [{'name': 'RoomLamp', 'at': [0, 7.9, 1.75], 'dir': [0, -1, 0], 'kind': 'point', 'range': 15, 'color': [255, 218, 164], 'mesh': 'RoomLamp'}]
    write('RosaVan', m, 'Rosa\'s van, outside and inside. Base pose = everything shut. Load floor y 2.35, 5.5 high, 11 long, benches left (z -2.2..7) and right (z 2.6..7, seat at y 3.95). Glass and door with the same letters move together. RoomLamp, Head, Tail, Blink = Neon when they burn. Repainted laundry van: LAVANDERIA stands in relief under the grey', C, H, L, tags=['vehicle'], kind='metal', pivot='middle on the ground, front = -z',
          attrs={'WheelRadius': WR, 'Seats': {'Driver': [-1.62, 3.35, -3.6], 'Passenger': [1.62, 3.35, -3.6], 'Gunner': [0, 2.35, 7.3], 'BenchL': [-2.3, 3.95, 1], 'BenchR': [2.3, 3.95, 5]}}, spots={'Sticker': [1.38, 4.2, -6.17], 'Radio': [.05, 4.2, -6.18], 'VisorDriver': [-1.62, 7.46, -5.32], 'VisorPassenger': [1.62, 7.46, -5.32], 'StrapR': [2.66, 5.05, 8.40], 'StrapL': [-2.66, 5.05, 8.40], 'Tallies': [-1.0, 5.6, -2.2]}, poses={'shut': {}, 'rear open': {'DoorRL': 1, 'DoorRR': 1, 'GlassRL': 1}, 'side open': {'SideDoor': 1}})


if __name__ == '__main__': fam.run(shape if BL else None, bake if BL else None, paint, write_ if BL else None)
