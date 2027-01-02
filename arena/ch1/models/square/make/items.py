"""items.py: small things. Hero: phone, rifle case, chain with the brass nut, binoculars. The rest: radio, lamp, keys, lock, papers, frames, bag, laptop."""
import json, sys
import mats
from atlas import *
from book import Book, Part
from draw import *
from geo import *
from mats import T, add, like, surf, grooves, folds, weave, worn
from scipy import ndimage as ndi

REPO = '/home/user/ggg'


# ---------------------------------------------------------------- the outline of the real rifle, for the foam
def rifle_mask(res=160, z0=-2.95, z1=1.35, y0=-.75, y1=.55):
    sys.path.insert(0, REPO + '/arena/ch1/tools'); import meshes
    d = {p['part']: p['pos'] for p in json.load(open(REPO + '/arena/guns/blender/awm/install.json'))['parts']}; W, H = int((z1 - z0) * res), int((y1 - y0) * res); im = Image.new('L', (W, H)); dr = ImageDraw.Draw(im); f = next(q for q in (REPO + '/arena/guns/blender/awm/AWM.fbx', os.path.dirname(WORK) + '/../hit/awm/out/AWM.fbx') if os.path.exists(q))
    for m in meshes.read_fbx(f):
        p = m['pos'] + np.array(d[m['name']])
        for t in p: dr.polygon([((q[2] - z0) * res, (y1 - q[1]) * res) for q in t], fill=255)
    return np.asarray(im) > 0, res, (z0, y1)


def contour(m):
    """outline of the biggest spot, pixel corners, against the clock in picture axes"""
    lab, n = ndi.label(m); k = 1 + int(np.argmax([(lab == i).sum() for i in range(1, n + 1)])); m = np.pad(ndi.binary_fill_holes(lab == k), 1); H, W = m.shape; y, x = np.argwhere(m)[0]; p, d, out = (x, y), (1, 0), []   # walk along the rim, spot on the right hand
    start = (p, d)
    while True:
        out.append(p); nx, ny = p[0] + d[0], p[1] + d[1]; p = (nx, ny)
        r = {(1, 0): ((nx, ny), (nx, ny - 1)), (0, 1): ((nx - 1, ny), (nx, ny)), (-1, 0): ((nx - 1, ny - 1), (nx - 1, ny)), (0, -1): ((nx, ny - 1), (nx - 1, ny - 1))}[d]   # right ahead, left ahead
        R_, L_ = m[r[0][1], r[0][0]], m[r[1][1], r[1][0]]
        if L_: d = (d[1], -d[0])
        elif not R_: d = (-d[1], d[0])
        if (p, d) == start: break
    return np.array(out, float) - 1


def simplify(p, tol):
    """fewer points, straight knife cuts"""
    p = np.asarray(p, float); a = 0; b = int(np.argmax(np.linalg.norm(p - p[0], axis=1)))
    def rec(i, j):
        if j <= i + 1: return []
        q = p[i:j + 1]; d = q[-1] - q[0]; L = np.linalg.norm(d); e = np.abs(np.cross(np.append(d, 0)[None], np.c_[q - q[0], np.zeros(len(q))])[:, 2]) / max(L, 1e-9); k = int(np.argmax(e))
        return [] if e[k] < tol else rec(i, i + k) + [i + k] + rec(i + k, j)
    p2 = np.vstack([p, p[:1]]); n = len(p); p = p2; return p[[a] + rec(a, b) + [b] + rec(b, n)]


# ---------------------------------------------------------------- surfaces
def m_phoneglass(g):
    B, R, H, M = surf(g, (13, 14, 16), .12, grime=.1, drip=0, dust=.05, ao=.2, big=.05, fine=0); s = g.noise(2.7, 4, 3, (1, 1, .3)); R = R + .30 * step(s, .52, .72); B = mix(B, L3((120, 116, 108)), .05 * step(g.noise(1, 4, 5), .5, .8)); return B, np.clip(R, .07, .8), H, M
T['ph_glass'] = m_phoneglass
add('ph_side', col=(44, 46, 50), rough=.36, wear=.75, wearcol=(140, 140, 138), weard=.010, grime=.5, drip=0, dust=.05, fine=.0002, metal=.35, wearmetal=.8)
add('ph_back', col=(38, 40, 44), rough=.55, wear=.35, wearcol=(92, 92, 92), weard=.012, grime=.3, drip=0, dust=.1, fine=.0004, speck=.09)
T['lens'] = lambda g: (np.repeat(L3((9, 11, 16))[None], g.size, 0), np.full(g.size, .08, F), np.zeros(g.size, F), None)
T['crackline'] = lambda g: (np.repeat(L3((196, 204, 210))[None], g.size, 0), np.full(g.size, .3, F), np.zeros(g.size, F), None)


def pebble(d=.0022, f=70):
    def fn(g, B, R, H, M): c, _ = g.cells(f, 9); return B * (.93 + .14 * c)[:, None], R, H + (np.clip(c, 0, .7) - .4) * d, M
    return fn


def scuffs(k=.5, col=(128, 126, 116)):
    """long pale scratches on hard plastic, in no order"""
    def fn(g, B, R, H, M):
        q = np.zeros(g.size, F); keep = g.p
        for i, (yaw, tilt) in enumerate(((17, 5), (-38, 20), (74, -10), (-8, 40))):
            g.p = (keep @ (ry(yaw) @ rz(tilt)).T).astype(F); q = np.maximum(q, step(g.noise(4.6, 3, 61 + i, (.16, 4, 4)), .73, .755) * step(g.noise(1.1, 3, 70 + i), .46, .62) * (.5 + .5 * (i % 2)))
        g.p = keep; q *= k; return mix(B, L3(col), q), R + .12 * q, H - q * .0015, M
    return fn


add('case', col=(64, 66, 59), rough=.60, wear=.34, wearcol=(112, 111, 101), weard=.018, grime=.5, drip=.12, dust=.17, big=.10, speck=.04, layers=(pebble(), scuffs(.6)), fine=.0006)
add('caserim', col=(50, 52, 47), rough=.55, wear=.4, wearcol=(110, 108, 98), weard=.02, grime=.5, drip=0, dust=.2)


def m_foam(cut=False):
    def fn(g):
        c, w = g.cells(46, 3); f, _ = g.cells(95, 4); B, R, H, M = surf(g, (62, 62, 65) if not cut else (72, 72, 74), .95, grime=.35, drip=0, dust=.12, big=.16, speck=.06, fine=0, ao=.62); k = np.clip(c * 1.1, 0, 1) * .6 + np.clip(f, 0, 1) * .4; B = B * (.62 + .62 * k)[:, None]; H = H + k * .006
        if cut: s = g.noise(1, 3, 6, (60, 5, 0), q=True); B = B * (.8 + .4 * s)[:, None]; H = H + (s - .5) * .012    # marks of a kitchen knife
        return B, R, H, M
    return fn


T['foam'], T['foamcut'] = m_foam(), m_foam(True)
add('latch', col=(34, 35, 34), rough=.5, wear=.7, wearcol=(96, 94, 86), weard=.014, grime=.5, drip=0, dust=.35, fine=.0008)
add('chainsteel', col=(150, 150, 148), rough=.34, metal=1, wear=.2, wearcol=(196, 196, 192), weard=.004, grime=.95, grimecol=(16, 14, 12), drip=0, dust=0, big=.25, bigf=1.5, speck=.2, fine=.0004, ao=.7)


def m_brass(g):
    """brass nut: polished where fingers and shirt rubbed, soot where nobody reaches"""
    B, R, H, M = surf(g, (206, 158, 66), .30, metal=1, wear=.9, wearcol=(236, 194, 104), weard=.022, grime=.9, grimecol=(30, 22, 13), drip=0, dust=0, big=.16, bigf=1.2, speck=.08, fine=.0006, ao=.65)
    t = step(g.noise(2.2, 5, 3), .48, .66); B = mix(B, L3((120, 84, 36)), t * .55); R = R + .22 * t; s = step(g.noise(7, 3, 5, (1, 1, .12)), .66, .70); B = mix(B, L3((246, 212, 136)), s * .4); return B, np.clip(R - .05 * s, .16, .8), H - s * .0008, M


T['brass'] = m_brass
add('nutinside', col=(120, 88, 38), rough=.5, metal=.9, grime=1, grimecol=(20, 15, 10), drip=0, dust=0, wear=.3, wearcol=(200, 160, 80), weard=.008, layers=(mats.ribs(0, .0155, .005, q=True, dark=.5),))
add('keysteel', col=(164, 160, 146), rough=.34, metal=1, wear=.5, wearcol=(208, 200, 180), weard=.006, grime=.8, grimecol=(38, 30, 22), drip=0, dust=0, big=.12, bigf=1.4, fine=.0006)
add('keybrass', col=(186, 144, 70), rough=.36, metal=1, wear=.5, wearcol=(226, 190, 112), weard=.006, grime=.8, grimecol=(44, 32, 18), drip=0, dust=0, big=.14, bigf=1.4, fine=.0006)
add('lockbody', col=(150, 120, 66), rough=.42, metal=.9, wear=.5, wearcol=(206, 172, 104), weard=.010, grime=.8, grimecol=(40, 30, 20), drip=.2, dust=.1, big=.2, bigf=1, layers=(grooves(1, .034, .006, .006, .55),), fine=.0008)
add('lockbow', col=(150, 152, 152), rough=.26, metal=1, rust=.35, wear=.3, wearcol=(196, 196, 194), weard=.006, grime=.6, drip=0, dust=0, fine=.0004)
add('walkie', col=(33, 35, 36), rough=.55, wear=.6, wearcol=(88, 88, 84), weard=.012, grime=.45, drip=0, dust=.12, layers=(pebble(.0012, 44),), fine=.0004)
add('walkiegrey', col=(70, 74, 74), rough=.5, wear=.5, wearcol=(130, 130, 124), weard=.010, grime=.5, drip=0, dust=.15, fine=.0004)
add('antenna', col=(24, 24, 24), rough=.72, wear=.3, wearcol=(60, 60, 58), weard=.01, grime=.3, drip=0, dust=.3)


# ---------------------------------------------------------------- hero sheet
A = Atlas('SQ_Hero', 1024, metal=True, seed=11, rsize=512)


def phone():
    W, L, H, y0 = .36, .75, .046, .010; s = A.unit('phone', w=3.0, sc=.3); o = round_poly([(-W / 2, -L / 2), (W / 2, -L / 2), (W / 2, L / 2), (-W / 2, L / 2)], .046, 4)
    s.prism(o, y0, y0 + H, 'ph_side', bev=.007, plane='xz', ends=''); s.prism(o, y0, y0 + H, 'ph_back', bev=.007, plane='xz', ends='a', sides=False); s.prism(o, y0, y0 + H, 'ph_glass', bev=.007, plane='xz', ends='b', sides=False)
    s.prism(round_poly([(-.155, .13), (-.055, .13), (-.055, .335), (-.155, .335)], .03, 3), 0, y0 + .001, 'ph_back', bev=.003, plane='xz', ends='a')
    for z in (.29, .225): s.cyl((-.105, .0004, -z), (-.105, -.002, -z), .030, 'lens', n=14, caps='b', sw=True); s.lathe((-.105, .0004, -z), [(.030, 0), (.036, -.001), (.036, 0)], 'ph_side', n=14, sw=True)
    s.box((W / 2 + .002, y0 + H / 2, -.10), (.010, .016, .11), 'ph_side', bev=.003, sw=True, skip='x'); s.box((W / 2 + .002, y0 + H / 2, .02), (.010, .016, .055), 'ph_side', bev=.003, sw=True, skip='x')
    c = Can(200, 60); c.rect(70, 18, 60, 24, (6, 6, 7, 255), 1, 11); [c.oval(x, 30, 5, 5, (6, 6, 7, 255), 1) for x in (18, 34, 50, 150, 166, 182)]; A.decal(s, c.out(), (0, y0 + H / 2, L / 2), (1, 0, 0), (0, 1, 0), (.18, .045), depth=.02, relief=-.004)
    e = Can(120, 40); e.rect(30, 14, 60, 12, (20, 21, 23, 255), 1, 6); e.oval(102, 20, 7, 7, (8, 10, 18, 255), .6); A.decal(s, e.out(), (0, y0 + H, -L / 2 + .026), (1, 0, 0), (0, 0, -1), (.13, .034), depth=.01, relief=-.002)
    # a drop on the corner: cracks run from there over the picture
    k = A.part(w=1); r = random.Random(8); x0, z0, y = W / 2 - .03, -L / 2 + .045, y0 + H + .0011
    def seam(p, t): 
        for a, b in zip(p, p[1:]):
            a, b = np.array(a), np.array(b); d = b - a; n = np.array([-d[1], d[0]]); n = n / max(np.linalg.norm(n), 1e-9) * t; q = [(a - n), (b - n), (b + n), (a + n)]; q = [(u[0], y, u[1]) for u in q]
            if np.cross(np.subtract(q[1], q[0]), np.subtract(q[2], q[0]))[1] < 0: q = q[::-1]
            k.poly(q, 'crackline', sw=True)
    ends = []
    for i, (deg, ln) in enumerate(((150, .20), (168, .30), (186, .46), (205, .33), (222, .24), (246, .17), (262, .26))):
        a = radians(deg); p = [(x0, z0)]
        for j in range(6): a += r.uniform(-.17, .17); q = (p[-1][0] + cos(a) * ln / 6, p[-1][1] - sin(a) * ln / 6); p.append((max(-W / 2 + .012, min(W / 2 - .010, q[0])), max(-L / 2 + .012, min(L / 2 - .02, q[1]))))
        seam(p, r.uniform(.0007, .0013)); ends.append(p)
    for q in (1, 2, 4):
        for a, b in zip(ends, ends[1:]):
            if r.random() < .8: seam([a[q], b[q]], .0006)
    A.units['crack'] = k; k.ground, k.reach = None, .1
    sc = Shape(A); sc.poly([(-.163, y0 + H + .0005, .318), (.163, y0 + H + .0005, .318), (.163, y0 + H + .0005, -.318), (-.163, y0 + H + .0005, -.318)], 'ph_glass', sw=True); q = [(0, 0), (1, 0), (1, 1), (0, 1)]; sc.uv[0] = q
    return s, k, sc


def rifle_case():
    """closed 4.36 x 1.48 x .58. Foam cut by hand for the AWM, its two magazines and the binoculars"""
    L, D, HB, HL = 4.36, 1.48, .31, .27; R0 = .13; rim = .075; out = round_poly([(-L / 2, -D / 2), (L / 2, -D / 2), (L / 2, D / 2), (-L / 2, D / 2)], R0, 3); inn = [tuple(q) for q in inset(np.array(out), rim)]
    mk, res, (z0, y1) = rifle_mask(); d = ndi.distance_transform_edt(~mk) / res; m = d < .040; yy, xx = np.mgrid[0:m.shape[0], 0:m.shape[1]]; zz, vv = xx / res + z0, y1 - yy / res
    for cz, cy, rr in ((-1.62, .0, .155), (.42, .02, .15)): m |= (zz - cz) ** 2 + (vv - cy) ** 2 < rr ** 2          # room for the fingers
    c = simplify(contour(ndi.gaussian_filter(m.astype(float), 1.5) > .5), 3.0); sh = -.255; gun = [(-(x / res + z0 + .783), -(y1 - y / res) + sh) for x, y in c]
    bino = round_poly([(.62, -.055), (1.50, -.03), (1.52, .555), (.66, .565)], .10, 2); mag = [[(1.60, .02), (1.93, .03), (1.925, .30), (1.61, .285)], [(-.02, .30), (.31, .285), (.32, .555), (-.01, .565)]]
    s = A.unit('case_bottom', ground=0); yb, yf = .012, HB - .055; f2 = lambda o: [(x, -z) for x, z in o]
    s.prism(out, yb, HB, 'case', bev=.022, plane='xz', ends='a', sides=False, dens=.55); s.prism(out, yb, HB, 'case', bev=.022, plane='xz', ends='')
    n = len(out); I = [tuple(q) for q in inset(np.array(out), .022)]; a = s._pts([(x, HB, -z) for x, z in I], (0, 0, 0), None); b = s._pts([(x, HB, -z) for x, z in inn], (0, 0, 0), None); b2 = s._pts([(x, yf, -z) for x, z in inn], (0, 0, 0), None); w = s._swatch('caserim')
    for i in range(n): k = (i + 1) % n; s.face([a + i, a + k, b + k, b + i], [(0, 0), (1, 0), (1, 1), (0, 1)], w, 'caserim'); s.face([b + i, b + k, b2 + k, b2 + i], [(0, 1), (1, 1), (1, 0), (0, 0)], w, 'caserim')
    holes = [gun, bino] + mag; s.plate([(x, -z) for x, z in inn], holes, yf, 'foam')
    s.pit(gun, yf, .070, 'foamcut', 'foamcut'); s.pit(bino, yf, .062, 'foamcut', 'foamcut'); [s.pit(q, yf, .10, 'foamcut', 'foamcut') for q in mag]
    ribs = [-1.95, -1.55, -1.05, 1.05, 1.55, 1.95]
    for x in ribs: s.box((x, HB / 2 - .01, D / 2 + .008), (.13, HB - .09, .036), 'case', bev=.012, skip='z', share='ribb'); s.box((x, HB / 2 - .01, -D / 2 - .008), (.13, HB - .09, .036), 'case', bev=.012, skip='Z', share='ribb')
    for z in (-.45, .45):
        for x in (-1.6, 1.6): s.box((x, .010, z), (.62, .02, .16), 'case', bev=.006, skip='Y', share='foot')
    for sx in (-1, 1): s.box((sx * (L / 2 + .008), HB / 2 - .01, 0), (.036, HB - .09, .55), 'case', bev=.012, skip='X' if sx < 0 else 'x', share='side')
    for x in (-1.72, -.66, .66, 1.72): s.box((x, HB - .105, D / 2 + .024), (.27, .17, .055), 'latch', bev=.014, skip='z', share='latb')
    for x in (-1.3, 0, 1.3): s.cyl((x - .22, HB, -D / 2 - .022), (x + .22, HB, -D / 2 - .022), .030, 'latch', n=10, share='hinge', bev=.006)
    for x in (-.33, .33): s.box((x, .155, D / 2 + .03), (.10, .13, .07), 'latch', bev=.014, skip='z', share='ear')
    h = A.unit('case_handle'); p = [(-.33, .155, D / 2 + .045), (-.33, .125, D / 2 + .15), (-.25, .105, D / 2 + .235), (.25, .105, D / 2 + .235), (.33, .125, D / 2 + .15), (.33, .155, D / 2 + .045)]; h.tube(bez(p[:1] + p[1:], 2), [.026] * 3 + [.034] * 5 + [.026] * 3, 'latch', n=8, flatten=(1.25, .85))
    l = A.unit('case_lid', ground=0); y0, yt = HB, HB + HL
    l.prism(out, y0, yt, 'case', bev=.022, plane='xz', ends='b', sides=False); l.prism(out, y0, yt, 'case', bev=.022, plane='xz', ends='')
    a = l._pts([(x, y0, -z) for x, z in I], (0, 0, 0), None); b = l._pts([(x, y0, -z) for x, z in inn], (0, 0, 0), None); yl = y0 + .045; b2 = l._pts([(x, yl, -z) for x, z in inn], (0, 0, 0), None); w = l._swatch('caserim')
    for i in range(n): k = (i + 1) % n; l.face([a + i, b + i, b + k, a + k], [(0, 0), (0, 1), (1, 1), (1, 0)], w, 'caserim'); l.face([b + i, b2 + i, b2 + k, b + k], [(0, 1), (0, 0), (1, 0), (1, 1)], w, 'caserim')
    l.plate([(x, -z) for x, z in inn], [], yl, 'foamegg', up=False, dens=.8)
    for x in ribs: l.box((x, y0 + HL / 2 + .01, D / 2 + .008), (.13, HL - .09, .036), 'case', bev=.012, skip='z', share='ribl'); l.box((x, y0 + HL / 2 + .01, -D / 2 - .008), (.13, HL - .09, .036), 'case', bev=.012, skip='Z', share='ribl')
    for sx in (-1, 1): l.box((sx * (L / 2 + .008), y0 + HL / 2 + .01, 0), (.036, HL - .09, .55), 'case', bev=.012, skip='X' if sx < 0 else 'x', share='sidel')
    for x in (-1.72, -.66, .66, 1.72): l.box((x, y0 + .055, D / 2 + .020), (.25, .10, .048), 'latch', bev=.012, skip='z', share='latl')
    for x in (-1.33, 0, 1.33):
        for z in (-.36, .36): l.box((x, yt + .004, z), (1.08 if x else 1.16, .034, .20), 'case', bev=.013, skip='y', share='top%d' % bool(x))
        l.box((x, yt + .004, 0), (1.08 if x else 1.16, .034, .10), 'case', bev=.013, skip='y', share='topm%d' % bool(x))
    # a torn strip of masking tape, whatever stood on it is scratched out
    t = Can(420, 74); q = [(6 + t.r.uniform(-5, 5), 4)] + [(6 + i * 22, 3 + t.r.uniform(-1, 1)) for i in range(1, 18)] + [(414 + t.r.uniform(-5, 3), 5 + i * 8) for i in range(8)] + [(410 - i * 22, 69 + t.r.uniform(-1, 1)) for i in range(18)] + [(5 + t.r.uniform(-4, 6), 66 - i * 8) for i in range(7)]; t.poly(q, (196, 178, 128, 235)); [t.line([(40 + t.r.uniform(0, 330), t.r.uniform(12, 60)) for _ in range(2)], t.r.uniform(2, 5), (30, 30, 36, 220)) for _ in range(26)]; t.rough(.25, .05)
    A.decal(l, t.out(), (-1.25, yt, .165), (cos(.04), 0, -sin(.04)), (-sin(.04), 0, -cos(.04)), (.92, .16), depth=.01, rough=.8)
    rot = [[0, 0, -1], [1, 0, 0], [0, -1, 0]]
    return s, l, h, dict(hinge=(0, HB, -D / 2 - .022), rifle=dict(at=[-.783, .165, sh], rot=rot), bino=(1.07, .062, .26), mags=[(1.765, .10, .16), (.15, .10, .425)], size=(L, HB + HL, D))


def m_egg(g):
    B, R, H, M = m_foam()(g); w = .5 + .5 * np.cos(2 * pi * g.p[:, 0] / .235) * np.cos(2 * pi * g.p[:, 2] / .235); return B * (.62 + .55 * w)[:, None], R, H + w * .035, M


T['foamegg'] = m_egg


def link(L=.088, W=.050, r=.0072, n=5, m=5):
    """one oval link, lying along z"""
    s = A.part(w=3.2); p = [(W / 2 - r) * np.array([cos(a), 0, sin(a)]) + np.array([0, 0, (L / 2 - W / 2) * (1 if sin(a) > 0 else -1)]) for a in [pi * (i + .5) / m for i in range(2 * m)]]; s.tube(p, r, 'chainsteel', n=n, closed=True, up=(0, 1, 0)); return s


def lay_chain(s, path, pitch=.060, roll=(42, -42), lk=None, start=0.0):
    """links along a line, every second one turned"""
    p = np.array(path, float); seg = np.linalg.norm(np.diff(p, axis=0), axis=1); cum = np.concatenate([[0], np.cumsum(seg)]); n = 2 * round((cum[-1] - start) / pitch / 2); pitch = (cum[-1] - start) / n; r = random.Random(4)
    for i in range(n):
        d = start + (i + .5) * pitch; k = min(len(seg) - 1, int(np.searchsorted(cum, d, side='right') - 1)); t = (d - cum[k]) / max(seg[k], 1e-9); c = p[k] * (1 - t) + p[k + 1] * t; z = unit(p[min(len(p) - 1, k + 2)] - p[max(0, k - 1)]); u = np.array([0, 1., 0]) if abs(z[1]) < .9 else np.array([0, 0, 1.]); x = unit(np.cross(u, z)); y = np.cross(z, x); a = radians(roll[i % 2] + r.uniform(-9, 9)); M = np.stack([x * cos(a) + y * sin(a), y * cos(a) - x * sin(a), z], 1); s.join(lk, c, M)
    return s


def nut(s, at, rot=None, af=.30, th=.09, hole=.062, w=None):
    """hexagon with corners worn round. axis = y of the shape"""
    q = A.part(w=5.0); R = af / sqrt(3); o = round_poly([(R * cos(pi / 3 * i), R * sin(pi / 3 * i)) for i in range(6)], .035, 2); n = len(o); c = .013
    a0 = math.atan2(o[1][1], o[1][0])
    def ring(rad, y): return [(rad * cos(a0 + 2 * pi * (i - 1) / n), y, -rad * sin(a0 + 2 * pi * (i - 1) / n)) for i in range(n)]
    q.prism(o, -th / 2, th / 2, 'brass', bev=c, plane='xz', ends=''); I = inset(np.array(o), c)
    for sg in (-1, 1):
        ch = q.chart(af * 1.16, af * 1.16, 'brass'); a = q._pts([(x, sg * th / 2, -z) for x, z in I], (0, 0, 0), None); b = q._pts(ring(hole + .010, sg * th / 2), (0, 0, 0), None); uv = lambda p: (p[0] + af * .58, af * .58 - p[2] * 1)
        for i in range(n): k = (i + 1) % n; f = [a + i, a + k, b + k, b + i]; f = f if sg > 0 else f[::-1]; q.face(f, [uv(q.v[j]) for j in f], ch, 'brass')
        d = q._pts(ring(hole + .010, sg * th / 2), (0, 0, 0), None); e = q._pts(ring(hole, sg * (th / 2 - .010)), (0, 0, 0), None); c2 = q._swatch('nutrim')
        for i in range(n): k = (i + 1) % n; f = [d + i, d + k, e + k, e + i]; q.face(f if sg > 0 else f[::-1], [(0, 0), (1, 0), (1, 1), (0, 1)], c2, 'nutrim')
    ch = q.chart(th - .02, 2 * pi * hole, 'nutinside'); a = q._pts(ring(hole, -(th / 2 - .010)), (0, 0, 0), None); b = q._pts(ring(hole, th / 2 - .010), (0, 0, 0), None)
    for i in range(n): k = (i + 1) % n; q.face([a + i, b + i, b + k, a + k], [(0, i / n * 2 * pi * hole), (th - .02, i / n * 2 * pi * hole), (th - .02, (i + 1) / n * 2 * pi * hole), (0, (i + 1) / n * 2 * pi * hole)], ch, 'nutinside')
    return s.join(q, at, rot)


add('nutrim', col=(236, 198, 112), rough=.22, metal=1, grime=0, dust=0, drip=0)


def chains():
    lk = link(); out = []
    # lying: dropped, not laid out nicely; the nut in front
    s = A.unit('chain_lying', ground=0, reach=.4, sc=.25); nt = A.unit('nut_lying', ground=0, reach=.4, sc=.25); y = .024
    a = [(.02, .10, .42), (-.05, .055, .33), (-.17, y, .20), (-.40, y, .02), (-.52, y, -.22), (-.38, y, -.47), (-.12, y, -.52), (.06, y, -.38), (-.02, y, -.22), (-.16, y + .02, -.16), (-.20, y + .045, -.30), (-.02, y + .035, -.43), (.22, y, -.52), (.47, y, -.40), (.55, y, -.12), (.44, y, .10), (.24, y, .22), (.12, .055, .33), (.05, .10, .41)]
    lay_chain(s, bez(a, 7), lk=link(n=4)); nut(nt, (.0, .062, .50), rx(9) @ rz(4)); out.append((s, nt))
    # hanging: from a nail or a hand, the nut at the lowest point
    s = A.unit('chain_hanging', reach=.4, sc=.25); nt = A.unit('nut_hanging', reach=.4, sc=.25); p = [(0, 0, 0), (.055, -.03, 0), (.115, -.16, .005), (.160, -.45, .008), (.150, -.80, .006), (.095, -1.15, .003), (.035, -1.40, 0), (.0, -1.478, 0), (-.035, -1.40, 0), (-.095, -1.15, .003), (-.150, -.80, .006), (-.160, -.45, .008), (-.115, -.16, .005), (-.055, -.03, 0), (0, 0, 0)]
    lay_chain(s, bez(p, 6), lk=lk); nut(nt, (0, -1.478 - .062 + .012, 0), rx(90) @ ry(30)); out.append((s, nt)); return out


def padlock():
    s = A.unit('lock', w=3.0, reach=.6, sc=.25); W, H, D = .25, .23, .10; o = round_poly([(-W / 2, -H), (W / 2, -H), (W / 2, 0), (-W / 2, 0)], [.022, .022, .035, .035], 2); s.prism(o, -D / 2, D / 2, 'lockbody', bev=.010, at=(0, -.155, 0)); c = Can(60, 60); c.oval(30, 30, 26, 26, (120, 92, 46, 255), .5); c.oval(30, 30, 19, 19, (176, 140, 74, 255), 1); c.rect(27, 14, 6, 32, (12, 10, 8, 255), 0, 2); A.decal(s, c.out(), (0, -.155 - H, 0), (1, 0, 0), (0, 0, 1), (.075, .075), depth=.02, relief=.004)
    b = A.unit('lockbow', w=3.0, reach=.6, sc=.25); r, q = .020, .080; p = [(q, -.20, 0), (q, -.075, 0)] + [(q * cos(a), -.075 + q * 1.0 * sin(a) * .95, 0) for a in [pi * i / 8 for i in range(1, 8)]] + [(-q, -.075, 0), (-q, -.20, 0)]; b.bend(lambda v: v); b.tube([(x, y - .005, z) for x, y, z in p], r, 'lockbow', n=8); return s, b


def keys():
    s = A.unit('keys', w=3.4, ground=0, reach=.5, sc=.2); s.tube([(.115 * cos(a), .012, .115 * sin(a)) for a in [2 * pi * i / 20 for i in range(20)]], .0085, 'keysteel', n=6, closed=True)
    def key(m, L, cuts, head):
        k = A.part(w=3.4); o = head + [(-.021, -.075), (-.021, -(L - .02))] + [(x, -y) for x, y in cuts[::-1]] + [(.021, -.075)]; P = [np.array(q) for q in o]; h = [(.017 * cos(a), .032 + .017 * sin(a)) for a in [2 * pi * i / 8 for i in range(8)]]; f = lambda y: [(x, y, -z) for x, z in P]; Q = np.array(P) if area2(P) > 0 else np.array(P[::-1]); t = .013
        k.plate([(x, -z) for x, z in Q], [[(x, -z) for x, z in h]], t, m); k.plate([(x, -z) for x, z in Q], [[(x, -z) for x, z in h]], 0, m, up=False); k.prism(Q, 0, t, m, plane='xz', ends='', dens=.6); return k
    r = random.Random(3); bow1 = [(.055 * cos(a), .015 + .068 * sin(a)) for a in np.linspace(-.9, pi + .9, 12)]; bow2 = [(.024, -.055), (.062, -.03), (.066, .06), (.03, .085), (-.03, .085), (-.066, .06), (-.062, -.03), (-.024, -.055)]
    for i, (m, ang, L, bow) in enumerate((('keybrass', 10, .30, bow1), ('keysteel', 48, .27, bow2), ('keybrass', -34, .25, bow1))):
        cuts, x = [], .10
        while x < L - .03: cuts += [(.021, x), (.021 - r.choice((.006, .011, .015)), x + .012), (.021 - r.choice((.006, .010, .014)), x + .022), (.021, x + .032)]; x += .036
        cuts += [(.010, L)]; k = key(m, L, cuts, bow); Rm = ry(ang + 180); d = Rm @ np.array([0, 0, -1.]) * -.0; s.join(k, tuple(ry(ang) @ np.array([0, 0, .147]) + np.array([0, .004 + .012 * i, 0])), ry(ang) @ rx(2.5 * (i - 1)))
    tag = A.part(w=3.4); o = [(.075 * cos(a), .075 * sin(a)) for a in [2 * pi * i / 18 for i in range(18)]]; h = [(.014 * cos(a), .054 + .014 * sin(a)) for a in [2 * pi * i / 8 for i in range(8)]]; tag.plate([(x, -z) for x, z in o], [[(x, -z) for x, z in h]], .012, 'keysteel'); tag.plate([(x, -z) for x, z in o], [[(x, -z) for x, z in h]], 0, 'keysteel', up=False); tag.prism(o, 0, .012, 'keysteel', plane='xz', ends='', dens=.6); s.join(tag, tuple(ry(-84) @ np.array([0, 0, .165]) + np.array([0, .004, 0])), ry(-84)); return s


def walkie():
    s = A.unit('walkie', w=2.3, ground=0, reach=.8, sc=.4); W, H, D = .31, .62, .16; o = round_poly([(-W / 2, 0), (W / 2, 0), (W / 2 + .004, H * .72), (W / 2 - .012, H), (-W / 2 + .012, H), (-W / 2 - .004, H * .72)], .028, 2); s.prism(o, -D / 2, D / 2, 'walkie', bev=.014); s.prism(round_poly([(-W / 2 + .02, .02), (W / 2 - .02, .02), (W / 2 - .02, H * .60), (-W / 2 + .02, H * .60)], .02, 2), -D / 2 - .045, -D / 2 + .005, 'walkiegrey', bev=.012, ends='a')
    s.lathe((.085, H, 0), [(.042, 0), (.042, .012), (.034, .020), (.036, .16), (.033, .36), (.024, .40), (0, .405)], 'antenna', n=10); s.lathe((-.07, H, .005), [(.040, 0), (.043, .010), (.040, .052), (.034, .058), (0, .058)], 'walkiegrey', n=12, sw=False); s.lathe((-.005, H, -.03), [(.020, 0), (.020, .030), (.0, .032)], 'walkiegrey', n=8, sw=True)
    s.box((-W / 2 - .006, H * .64, .0), (.022, .20, .085), 'walkiegrey', bev=.008, skip='X'); s.box((0, H * .42, -D / 2 - .058), (.10, .30, .012), 'latch', bev=.004); s.box((0, H * .56, -D / 2 - .045), (.10, .03, .03), 'latch', bev=.004, sw=True)
    for x in (-.075, .0, .075): s.box((x, H * .53, D / 2 + .004), (.056, .034, .014), 'walkiegrey', bev=.005, skip='z', sw=True)
    c = Can(300, 300); c.rect(24, 6, 252, 104, (22, 24, 24, 255), .0, 12); c.rect(40, 18, 220, 80, (78, 92, 74, 255), .0, 5); 
    for i, x in enumerate((52, 82, 118, 148, 178)): c.line([(x, 34), (x + 18, 34), (x + 18, 56), (x, 56), (x, 80), (x + 18, 80)] if i % 2 else [(x + 18, 32), (x + 18, 82)], 4.5, (34, 42, 34, 255))
    [c.rect(208 + 11 * i, 74 - 9 * i, 7, 10 + 9 * i, (34, 42, 34, 255)) for i in range(4)]; A.decal(s, c.out(), (0, H * .70, D / 2), (1, 0, 0), (0, 1, 0), (.27, .27), depth=.03, rough=.25)
    g = Can(300, 300); [g.rect(24, 18 + 24 * i, 252, 10, (8, 8, 9, 255), 1, 5) for i in range(11)]; [g.oval(x, y, 9, 9, (90, 90, 88, 255), .0) for x in (12, 288) for y in (10, 290)]; A.decal(s, g.out(), (0, H * .245, D / 2), (1, 0, 0), (0, 1, 0), (.25, .25), depth=.03, relief=-.012, rough=.7); return s


def sheets(b, see_=True):
    p, crack_, scr = phone(); cb, cl, ch, info = rifle_case(); (c1, n1), (c2, n2) = chains(); lk, bow = padlock(); ky = keys(); wk = walkie(); A.pack().survey(rays=36).paint(T).save()
    hs = 'SQ_Hero'; dark = dict(color=(9, 10, 12), rough=.1, material='SmoothPlastic')
    b.model('It_Phone', {'Body': Part(p, hs), 'Screen': Part(scr, **dark, uv=lambda t: t['uv']), 'Cracks': Part(crack_, hs)}, 'hero', 'lies on its back, picture up, upper edge to -z. Screen has picture coordinates 0..1. World size; first person: scale 2.2', spots={'grip': (0, .03, .12)}, tags=['Q3'], kind='phone')
    q = info; b.model('It_RifleCase', {'Bottom': Part(cb, hs), 'Lid': Part(cl, hs), 'Handle': Part(ch, hs)}, 'hero', 'foam cut to the outline of the AWM: spots.rifle is the place of the rifle model (origin = bore above the trigger). Closed as built, open: turn Lid', collide=[((0, q['size'][1] / 2, 0), q['size'], 0)], hinges={'Lid': {'at': list(map(float, q['hinge'])), 'axis': 'x', 'closed': 0, 'open': -108}, 'Handle': {'at': [0, .155, .785], 'axis': 'x', 'closed': 0, 'open': -80}}, spots={'binoculars': q['bino'], 'magazine1': q['mags'][0], 'magazine2': q['mags'][1]}, attrs={'rifleAt': q['rifle']['at'], 'rifleRows': q['rifle']['rot']}, kind='plastic', tags=['use'])
    b.model('It_ChainLying', {'Chain': Part(c1, hs), 'Nut': Part(n1, hs)}, 'hero', 'dropped on the ground or a table', kind='metal'); b.model('It_ChainHanging', {'Chain': Part(c2, hs), 'Nut': Part(n2, hs)}, 'hero', 'hangs from a nail or a hand', pivot='hang point', hinges={'Chain': {'at': [0, 0, 0], 'axis': 'z', 'swing': 12}, 'Nut': {'at': [0, 0, 0], 'axis': 'z', 'swing': 12}}, kind='metal')
    b.model('It_Padlock', {'Body': Part(lk, hs), 'Bow': Part(bow, hs)}, 'small', 'open: Bow up .07, then turn', pivot='hang point (inside of the bow)', hinges={'Bow': {'at': [-.08, 0, 0], 'axis': 'y', 'slide': [0, .07, 0], 'open': 120}}, kind='metal', tags=['breakable']); b.model('It_Keys', {'Keys': Part(ky, hs)}, 'small', 'three keys, round steel tag', kind='metal'); b.model('It_Walkie', {'Body': Part(wk, hs)}, 'small', 'stands, front +z', spots={'speaker': (0, .15, .08)}, kind='plastic')


# ================================================================ papers, bag, laptop, frames
import ph
B_ = Atlas('SQ_Items', 1024, seed=21, rsize=512)
add('lapshell', col=(74, 78, 84), rough=.42, wear=.5, wearcol=(150, 152, 154), weard=.012, grime=.3, drip=0, dust=.10, fine=.0004, layers=(scuffs(.35, (118, 120, 122)),))
add('lapdeck', col=(62, 65, 70), rough=.48, wear=.3, wearcol=(140, 142, 144), weard=.010, grime=.35, drip=0, dust=.12, fine=.0004)
add('lapblack', col=(20, 21, 23), rough=.35, grime=.2, drip=0, dust=.08, fine=.0003)
add('canvasbag', col=(98, 90, 66), rough=.92, photo='denim_fabric', pmix=.35, tile=1.6, bump=.006, wear=.22, wearcol=(126, 117, 90), weard=.04, grime=.7, drip=.1, dust=.25, big=.2, layers=(folds(1.4, .05, (1, .6, 1)), weave(46, .0022, .16)))
add('bagleather', col=(86, 54, 34), rough=.6, photo='brown_leather', pmix=.5, tile=1.5, bump=.006, wear=.6, wearcol=(140, 98, 66), weard=.03, grime=.6, drip=0, dust=.2)
add('webbing', col=(70, 64, 46), rough=.9, wear=.5, wearcol=(120, 112, 86), weard=.02, grime=.5, drip=0, dust=.2, layers=(weave(60, .003, .35),))
add('buckle', col=(120, 116, 104), rough=.4, rust=.2, wear=.4, wearcol=(170, 166, 150), weard=.01, grime=.6, drip=0, dust=.05)
add('oilcloth', col=(30, 29, 31), rough=.5, photo='brown_leather', pmix=.35, tile=.8, bump=.003, wear=.5, wearcol=(92, 82, 70), weard=.014, grime=.4, drip=0, dust=.12)
add('pages', col=(206, 194, 166), rough=.9, grime=.5, drip=0, dust=.05, big=.1, layers=(grooves(1, .0055, .0022, .002, .35),), fine=.0004)
add('page', col=(216, 206, 182), rough=.9, grime=.35, drip=0, dust=.05, big=.12, fine=.0003)
add('manila', col=(196, 164, 110), rough=.85, photo='acg:Paper006', pmix=.4, tile=1.4, bump=.001, wear=.45, wearcol=(222, 198, 152), weard=.012, grime=.45, drip=0, dust=.06, big=.14)
add('kraftpaper', col=(206, 188, 152), rough=.88, photo='acg:Paper003', pmix=.7, tile=1.6, bump=.010, wear=.4, wearcol=(228, 214, 184), weard=.012, grime=.45, drip=0, dust=.06, big=.14)
add('enamel', col=(214, 212, 202), rough=.22, wear=0, grime=.4, drip=.2, dust=.05, big=.05, fine=.0003, layers=(lambda g, B, R, H, M: (lambda q, r: (mix(mix(B, L3((38, 58, 92)), r), L3((26, 24, 22)), q), R + .4 * q, H - .003 * q, M))(step(g.noise(1.7, 5, 71) + np.exp(-g.ex / .03) * .05, .705, .72), step(g.p[:, 1], .463, .467)),))
add('coffee', col=(38, 22, 13), rough=.08, grime=0, drip=0, dust=0, big=.02, speck=0, ao=.4, fine=0)
add('chromering', col=(124, 127, 128), rough=.24, rust=.22, wear=.2, wearcol=(190, 190, 186), weard=.02, grime=.7, drip=.1, dust=.1)
add('mirrorshell', col=(36, 37, 38), rough=.5, wear=.6, wearcol=(110, 108, 102), weard=.02, grime=.5, drip=0, dust=.35, layers=(scuffs(.5, (96, 94, 88)),))
add('photopaper', col=(222, 216, 200), rough=.4, grime=.25, drip=0, dust=.05, big=.06, fine=.0004)
add('photoback', col=(200, 188, 160), rough=.85, grime=.5, drip=0, dust=.05, big=.12)
add('tape', col=(196, 180, 136), rough=.55, grime=.35, drip=0, dust=.1, big=.12, fine=.0006)
add('gauze', col=(222, 216, 202), rough=.95, photo='waffle_pique_cotton', pmix=.35, tile=.5, bump=.004, grime=.35, drip=0, dust=.05)
add('foldback', col=(168, 140, 94), rough=.85, grime=.45, drip=0, dust=.06, big=.14)


def laptop():
    """open. Elena scraped the stickers off: pale patches with a dirty rim of glue"""
    W, D, H = 1.40, .98, .060; s = B_.unit('lap_base', w=1.5, ground=0, reach=.8, sc=.5); o = round_poly([(-W / 2, -D / 2), (W / 2, -D / 2), (W / 2, D / 2), (-W / 2, D / 2)], .05, 3); y0 = .012
    s.prism(o, y0, y0 + H, 'lapshell', bev=.012, plane='xz', ends='', dens=.8); s.prism(o, y0, y0 + H, 'lapshell', bev=.012, plane='xz', ends='a', sides=False, dens=.35); s.prism(o, y0, y0 + H, 'lapdeck', bev=.012, plane='xz', ends='b', sides=False)
    for x in (-.58, .58):
        for z in (-.38, .38): s.box((x, .006, z), (.12, .012, .03), 'lapblack', skip='Y', sw=True)
    c = Can(760, 540, ss=2, seed=4); X0, Y0 = 40, 66; rows = [(15, 1.0, 20), (14, 1, 40), (14, 1, 40), (13, 1, 40), (12, 1, 40), (8, 1, 40)]; y = Y0; c.rect(X0 - 12, Y0 - 10, 704, 262, (26, 27, 30, 255), 0, 8); keys = ((52,) * 13, (46,) * 13 + (78,), (70,) + (46,) * 12 + (54,), (82,) + (46,) * 11 + (88,), (106,) + (46,) * 10 + (110,), (46, 46, 46, 58, 262, 58, 46, 40, 40, 40))
    for i, ws in enumerate(keys):
        h = 24 if i == 0 else 40; k = 680 / sum(ws); x = X0
        for w in ws:
            ww = w * k; shade = c.r.randint(-3, 5); c.rect(x + 2, y + 2, ww - 4, h - 4, (46 + shade, 48 + shade, 52 + shade, 255), 1, 5)
            if w < 60 and i and w != 40 and not (i == 5): c.typed(x + 8, y + 17, 4, 9, (190, 192, 190, 200), 9)
            x += ww
        y += h + 2
    c.rect(258, 370, 244, 142, (66, 69, 74, 255), .35, 8); c.rect(262, 374, 236, 134, (58, 61, 66, 255), .05, 7); [c.oval(660 + q * 14, 40, 2, 2, (110, 180, 120, 255)) for q in range(2)]; worn_ = c.out(); B_.decal(s, worn_, (0, y0 + H, .0), (1, 0, 0), (0, 0, -1), (W - .06, D - .05), depth=.01, relief=.006, side=.9)
    p = Can(200, 24); [p.rect(x, 7, w, 10, (8, 8, 9, 255), 1, 2) for x, w in ((14, 26), (52, 26), (92, 40), (150, 14))]
    for sg in (-1, 1): B_.decal(s, p.out(), (sg * W / 2, y0 + H / 2, -.05), (0, 0, -sg), (0, 1, 0), (.55, .05), depth=.02, relief=-.004)
    hz, hy = -D / 2 + .045, y0 + H + .012
    for x in (-.42, .42): s.cyl((x - .12, hy, hz), (x + .12, hy, hz), .020, 'lapblack', n=10, sw=True)
    l = B_.unit('lap_lid', w=1.5, reach=.6, sc=.5); T_ = .034; LH = D - .06; P = round_poly([(-W / 2, 0), (W / 2, 0), (W / 2, LH), (-W / 2, LH)], [.02, .02, .05, .05], 3)   # built standing: y up, picture to +z
    l.prism(P, -T_, 0, 'lapshell', bev=.010, ends='', dens=.8); l.prism(P, -T_, 0, 'lapshell', bev=.010, ends='a', sides=False); l.prism(P, -T_, 0, 'lapblack', bev=.010, ends='b', sides=False, dens=.4)
    r = random.Random(5); g = Can(700, 480, ss=2, seed=9)
    for x, y, w, h, a in ((60, 60, 150, 96, -7), (270, 40, 96, 96, 0), (470, 70, 170, 74, 6), (90, 260, 120, 120, 12), (440, 290, 210, 120, -4), (270, 330, 84, 60, 3)):
        q = Can(w + 24, h + 24, ss=2, seed=int(x)); rr = 48 if w == h else 10; q.rect(6, 6, w + 12, h + 12, (52, 50, 46, 120), None, rr); q.rect(10, 10, w + 4, h + 4, (104, 108, 114, 210), None, rr - 3)
        for _ in range(14): x0, y0_ = q.r.uniform(8, w), q.r.uniform(8, h); q.line([(x0, y0_), (x0 + q.r.uniform(8, 40), y0_ + q.r.uniform(-14, 14))], q.r.uniform(1, 5), (168, 162, 146, 120))
        q.rough(.32, .07, int(x) + 3); t = turn(q.out(), a); base = g.out() if False else None; B_.decal(l, t, (-(-W / 2 + (x + w / 2) / 700 * W), LH * (1 - (y + h / 2) / 480), -T_), (-1, 0, 0), (0, 1, 0), (t.shape[1] / 700 * W * .94, t.shape[0] / 480 * LH * .94), depth=.01, rough=.7, side=.9)
    sc = Shape(B_); m = .045; sc.poly([(-W / 2 + m, .085, .0008), (W / 2 - m, .085, .0008), (W / 2 - m, LH - m, .0008), (-W / 2 + m, LH - m, .0008)], 'lapblack', sw=True); sc.uv[0] = [(0, 0), (1, 0), (1, 1), (0, 1)]
    A0 = Shape(B_); A0.join(l, (0, hy, hz), rx(-16)); S0 = Shape(B_); S0.join(sc, (0, hy, hz), rx(-16)); return s, A0, S0, (0, hy, hz)


def backpack():
    s = B_.unit('bag', w=.62, ground=0, reach=1.6, sc=.9); r = random.Random(2)
    def body(c, w): y = c[1]; k = 1 + .07 * max(0, -y) - .16 * max(0, y) ** 2; sag = .05 * sin(c[0] * 5 + 1) * (1 - y * y); return (w[0] * k + .02 * sin(y * 7), w[1] - .03 * abs(c[0]) * (y > 0), w[2] * k * (1 + .10 * (1 - y)) + sag * (c[2] > 0))
    s.soft((0, .86, 0), (1.42, 1.72, .74), 'canvasbag', n=(6, 6, 6), p=5.0, fn=body)
    s.soft((0, .50, .44), (1.04, .80, .34), 'canvasbag', n=(4, 4, 5), p=5.0, fn=lambda c, w: (w[0], w[1], w[2] * (1 + .12 * (1 - c[1]))), skip='z')
    def flap(u, v): x = (u - .5) * 1.36; t = v * 1.10; z = -.30 + t * .92 if t < .72 else .362 + (t - .72) * .22; y = 1.72 - .10 * abs(u - .5) ** 2 * 4 - .05 * (z ** 2) if t < .72 else 1.66 - (t - .72) * 1.62; return (x * (1 - .06 * v), y + .015 * sin(u * 9), z + (.03 * sin(u * 6 + 1) if t > .72 else 0) + .10 * (t > .72))
    s.grid(lambda u, v: flap(u, 1 - v), 6, 8, 'canvasbag', two=True, thick=.03)
    s.box((0, .12, .02), (1.40, .24, .80), 'bagleather', bev=.05, skip='Yy')
    for x in (-.40, .40): s.box((x, .92, .565), (.10, .62, .018), 'bagleather', bev=.004, rot=rx(-6), share='strapf', skip='z'); s.tube([(x - .065, .78, .60), (x + .065, .78, .60), (x + .065, .90, .59), (x - .065, .90, .59)], .010, 'buckle', n=5, closed=True, sw=True)
    s.box((0, .52, .625), (.09, .30, .016), 'bagleather', bev=.004, skip='z', share='strapp'); s.tube([(-.06, .46, .64), (.06, .46, .64), (.06, .56, .64), (-.06, .56, .64)], .009, 'buckle', n=5, closed=True, sw=True)
    s.tube(bez([(-.15, 1.69, -.32), (-.12, 1.84, -.33), (.12, 1.84, -.33), (.15, 1.69, -.32)], 3), .026, 'webbing', n=6, flatten=(1.5, .7))
    for sg in (-1, 1):
        p = bez([(sg * .20, 1.62, -.36), (sg * .30, 1.36, -.58), (sg * .40, .85, -.64), (sg * .46, .42, -.52), (sg * .52, .22, -.38)], 4); n = len(p)
        def strap(u, v, p=p): t = u * (len(p) - 1); i = min(len(p) - 2, int(t)); q = p[i] * (1 - t + i) + p[i + 1] * (t - i); w = .20 if u < .62 else .20 - (u - .62) / .38 * .12; return (q[0] + (v - .5) * w, q[1], q[2])
        s.grid(strap, 10, 1, 'webbing', two=True, thick=.035)
    return s


def notebook():
    W, L, H = .52, .74, .085; s = B_.unit('note_block', w=1.8, ground=0, reach=.5, sc=.4); c = B_.unit('note_cover', w=1.8, reach=.5, sc=.4); f = lambda x0, x1, z0, z1: [(x0, -z1), (x1, -z1), (x1, -z0), (x0, -z0)]
    s.box((0, .006, 0), (W, .012, L), 'oilcloth', bev=.004); s.box((.006, .012 + (H - .024) / 2, 0), (W - .035, H - .024, L - .03), 'pages', mats={'Y': 'page'}, skip='y'); s.cyl((-W / 2 + .004, H / 2, -L / 2), (-W / 2 + .004, H / 2, L / 2), H / 2, 'oilcloth', n=12)
    d = Can(340, 500, seed=12); [d.line([(18, y), (322, y)], .8, (120, 140, 170, 130)) for y in range(52, 490, 21)]; d.line([(46, 10), (46, 490)], 1, (180, 90, 80, 120)); [d.hand(56, 49 + 21 * i, d.r.uniform(120, 255), 12, (34, 36, 60, 255), 1.3) for i in range(17) if i not in (3, 8, 14)]
    for i in range(4): x = 60 + i * 46; y = 49 + 21 * 14; [d.line([(x + q * 7, y - 13), (x + q * 7 + 1, y)], 1.6, (150, 40, 34, 255)) for q in range(4)]; d.line([(x - 4, y - 3), (x + 26, y - 11)], 1.6, (150, 40, 34, 255))
    B_.decal(s, d.out(), (.006, H - .012, 0), (1, 0, 0), (0, 0, -1), (W - .035, L - .03), depth=.004, side=.9)
    c.box((.0, H - .005, 0), (W, .012, L), 'oilcloth', bev=.004); c.box((W * .32, H + .004, 0), (.028, .006, L + .006), 'bagleather', skip='y', sw=True); return s, c, (-W / 2 + .004, H - .005, 0)


def folder():
    """closed, papers look out; the flap turns about its left edge"""
    W, L = 1.14, 1.52; s = B_.unit('folder', w=1.15, ground=0, reach=.6, sc=.8); f = B_.unit('folder_flap', w=1.15, reach=.4, sc=.8); r = random.Random(6)
    s.box((0, .006, 0), (W, .012, L), 'manila', bev=.003)
    cards = [paper(256, 360, (224, 218, 202), seed=3 + i, dirt=.5, fold=(('y', .5),) if i == 1 else ()) for i in range(2)]
    for i, (x, z, a) in enumerate(((.03, .02, 2.0), (-.02, -.03, -3.5), (.05, .0, 1.0))): s.box((x, .017 + i * .007, z), (W - .10, .007, L - .10), 'page', rot=ry(a), skip='y', share='sheet%d' % (i == 2), dens=1 if i == 2 else .25)
    t = Can(400, 560, seed=31); t.rect(30, 34, 90, 24, (60, 60, 62, 150)); t.typed(140, 50, 180, 11, (40, 40, 44, 230)); t.rows(30, 100, 340, 9, 17, 9, (44, 44, 48, 225)); [t.line([(30, y), (370, y)], 1, (90, 90, 96, 160)) for y in (284, 306, 328, 350, 372)]; [t.typed(34, y, 120, 8, (50, 50, 54, 210)) for y in (300, 322, 344, 366)]; [t.hand(210, y, 120, 11, (30, 40, 96, 255), 1.4) for y in (300, 322, 344, 366)]; t.hand(210, 470, 130, 22, (30, 40, 96, 255), 2.0, words=9); t.line([(200, 480), (360, 480)], 1, (80, 80, 84, 200)); t.ring(96, 470, 34, 3, (150, 40, 34, 150))
    B_.decal(s, t.out(), (.05, .0345, .0), tuple(ry(1) @ np.array([1., 0, 0])), tuple(ry(1) @ np.array([0, 0, -1.])), (W - .10, L - .10), depth=.004, side=.9)
    f.box((0, .046, 0), (W, .010, L), 'manila', bev=.003); f.box((W / 2 - .02, .046, .36), (.16, .010, .42), 'manila', bev=.003, dens=.8); q = Can(120, 300); q.rect(8, 8, 104, 284, (226, 218, 196, 255), None, 3); q.hand(20, 60, 80, 26, (34, 34, 38, 255), 3, words=6); B_.decal(f, turn(q.out(), 0), (W / 2 + .03, .051, .36), (0, 0, 1), (1, 0, 0), (.36, .10), depth=.004, side=.9) if False else None
    return s, f, (-W / 2, .046, 0)


def envelope():
    """1.05 x .62 like in the film; a little thick, nothing written on it"""
    W, L, H = 1.05, .62, .055; s = B_.unit('envelope', w=1.5, ground=0, reach=.5, sc=.6); top = lambda u, v: ((u - .5) * W, .004 + H * (sin(pi * u) * sin(pi * v)) ** .42 * (1 + .12 * sin(u * 11) * sin(v * 5)), (.5 - v) * L); bot = lambda u, v: ((.5 - u) * W, .0, (.5 - v) * L)
    s.grid(top, 8, 6, 'kraftpaper'); s.grid(bot, 1, 1, 'kraftpaper'); c = Can(420, 250); c.line([(0, 0), (188, 128), (210, 138), (232, 128), (420, 0)], 2.4, (120, 100, 70, 200), .0); c.line([(0, 4), (188, 132), (210, 142), (232, 132), (420, 4)], 3, (90, 74, 50, 110)); c.line([(0, 250), (196, 134)], 1.4, (130, 112, 82, 120)); c.line([(420, 250), (224, 134)], 1.4, (130, 112, 82, 120)); B_.decal(s, c.out(), (0, .04, 0), (1, 0, 0), (0, 0, -1), (W, L), depth=.05, side=.2); return s


def mug():
    s = B_.unit('mug', w=2.0, ground=0, reach=.6, sc=.4); s.lathe((0, 0, 0), [(0, .012), (.150, .012), (.160, 0), (.176, .012), (.190, .10), (.196, .47), (.205, .488), (.198, .496), (.186, .485), (.182, .11), (.165, .035), (0, .035)], 'enamel', n=18); s.tube(bez([(.188, .40, 0), (.30, .405, 0), (.335, .29, 0), (.29, .165, 0), (.188, .135, 0)], 3), .020, 'enamel', n=6, flatten=(1.5, .8)); c = Shape(B_); c.lathe((0, 0, 0), [(.185, .36), (0, .36)], 'coffee', n=18, sw=True); return s, c


def frames(F_):
    """six ways to keep a picture. Picture = own mesh, coordinates 0..1, upright"""
    out = []
    def pic_(m, r, u, w, h, n, d=.004, oval=False, back=False):
        q = Shape(B_); m = np.asarray(m, float) + np.asarray(n) * d; r, u = np.asarray(r, float), np.asarray(u, float)
        if oval:
            k = 22; pts = [m + r * cos(2 * pi * i / k) * w / 2 + u * sin(2 * pi * i / k) * h / 2 for i in range(k)]; q.poly(pts, 'photopaper', sw=True); q.uv[0] = [(.5 + .5 * cos(2 * pi * i / k), .5 + .5 * sin(2 * pi * i / k)) for i in range(k)]
        else: q.poly([m - r * w / 2 - u * h / 2, m + r * w / 2 - u * h / 2, m + r * w / 2 + u * h / 2, m - r * w / 2 + u * h / 2], 'photopaper', sw=True); q.uv[0] = [(0, 0), (1, 0), (1, 1), (0, 1)]
        return q
    K = 1.18; R = ry(-90)
    f1 = ph.shape(B_, 'frame_black', F_['f1'], K, rot=R, drop=['glass', 'artwork'], zero='foot'); m, r, u, w, h, n = ph.flat_of('frame_black', 'artwork', R, K, 'foot'); out.append(('It_Photo1', f1, pic_(m, r, u, w * .99, h * .99, n), 'stands on a table, black wood', 'foot, middle', (w, h)))
    K = .62; f2 = ph.shape(B_, 'frame_white', F_['f2'], K, drop=['glass', 'artwork']); m, r, u, w, h, n = ph.flat_of('frame_white', 'artwork', None, K); out.append(('It_Photo2', f2, pic_(m, r, u, w * .99, h * .99, n), 'wall, white wood, wide', 'wall, hook', (w, h)))
    K = .78; f3 = ph.shape(B_, 'frame_oval', F_['f3'], K, drop=['artwork']); m, r, u, w, h, n = ph.flat_of('frame_oval', 'artwork', None, K); out.append(('It_Photo3', f3, pic_(m, r, u, w, h, n, oval=True), 'wall, oval, carved', 'wall, hook', (w, h)))
    s = B_.unit('f4', w=1.5, reach=.5, sc=.5); s.lathe((0, 0, 0), [(.36, 0), (.42, .012), (.45, .06), (.44, .115), (.40, .150), (.365, .145), (.345, .115), (.345, .06)], 'chromering', n=26, axis='z'); s.lathe((0, 0, 0), [(.36, .004), (0, .004)], 'photoback', n=16, axis='z', dens=.3); [s.box((.41 * cos(a), .41 * sin(a), .10), (.05, .09, .04), 'buckle', bev=.008, rot=rz(math.degrees(a)), sw=True) for a in (pi / 2, pi * 7 / 6, pi * 11 / 6)]; out.append(('It_Photo4', s, pic_((0, 0, .062), (1, 0, 0), (0, 1, 0), .70, .70, (0, 0, 1), oval=True), 'wall, the chrome ring of a head lamp', 'wall, middle', (.70, .70)))
    s = B_.unit('f5', w=1.5, reach=.6, sc=.5); o = round_poly([(-.58, -.17), (.58, -.17), (.64, .13), (.56, .19), (-.56, .19), (-.64, .13)], .06, 3); s.prism(o, .10, .20, 'mirrorshell', bev=.020, ends='a'); I = inset(np.array(o), .020); J = inset(np.array(o), .055); a = s._pts([(x, y, .20) for x, y in I], (0, 0, 0), None); b = s._pts([(x, y, .20) for x, y in J], (0, 0, 0), None); c = s._pts([(x, y, .175) for x, y in J], (0, 0, 0), None); sw = s._swatch('mirrorshell'); n_ = len(o)
    for i in range(n_): k = (i + 1) % n_; s.face([a + i, a + k, b + k, b + i], [(0, 0), (1, 0), (1, 1), (0, 1)], sw, 'mirrorshell'); s.face([b + i, b + k, c + k, c + i], [(0, 0), (1, 0), (1, 1), (0, 1)], sw, 'mirrorshell')
    s.cyl((0, .06, 0), (0, .02, .11), .045, 'mirrorshell', n=10, r2=.035, sw=True); s.ball((0, .02, .10), .05, 'mirrorshell', n=10, m=6, sw=True); p = Shape(B_); q = [(x, y, .176) for x, y in J]; p.poly(q, 'photopaper', sw=True); lo, hi = np.min(J, 0), np.max(J, 0); p.uv[0] = [tuple((np.array(e) - lo) / (hi - lo)) for e in J]; out.append(('It_Photo5', s, p, 'wall, the shell of an old car mirror', 'wall, foot of the mirror', tuple(hi - lo)))
    s = B_.unit('f6', w=1.6, reach=.4, sc=.5); W, H = .92, .70; curl = lambda u, v: .006 + .075 * max(0, u - .62) ** 1.6 * max(0, .75 - v) * 4 + .02 * max(0, .25 - u) * v; sh = lambda u, v: ((u - .5) * W, (v - .5) * H, curl(u, v)); s.grid(lambda u, v: sh(1 - u, v), 6, 5, 'photoback'); s.grid(lambda u, v: np.add(sh(u, v), (0, 0, .003)), 6, 5, 'photopaper')
    for x, y, a in ((-.40, .33, 38), (.40, .33, -40), (-.41, -.31, -36)): s.box((x, y, .014), (.24, .085, .004), 'tape', rot=rz(a), skip='z', share='tp', dens=1.2)
    p = Shape(B_); e = .06; p.grid(lambda u, v: np.add(sh(e + u * (1 - 2 * e), e * 1.3 + v * (1 - 2.6 * e)), (0, 0, .0055)), 6, 5, 'photopaper', sw=True); out.append(('It_Photo6', s, p, 'wall, bare print held by three strips of tape, one corner lifts', 'wall, middle', (W * .88, H * .84))); return out


def papers_bag(b):
    F_ = {'f1': ph.field(B_, 'f1', 160, 'standing_picture_frame_01'), 'f2': ph.field(B_, 'f2', 200, 'hanging_picture_frame_02'), 'f3': ph.field(B_, 'f3', 256, 'hanging_picture_frame_03')}
    lb, ll, ls, lh = laptop(); bg = backpack(); nb, nc, nh = notebook(); fo, ff, fh = folder(); en = envelope(); mg, cf = mug(); fr = frames(F_)
    B_.units['lap_scr'] = ls
    for n_, s, p, *_ in fr:
        if n_ not in ('It_Photo4', 'It_Photo5', 'It_Photo6'): B_.units[n_] = s; s.ground, s.reach, s.sc = None, .3, .5
    B_.units['coffee_'] = cf; cf.ground, cf.reach, cf.sc = None, .3, .5
    B_.units['pp_'] = fr[0][2]; fr[0][2].ground, fr[0][2].reach, fr[0][2].sc = None, .3, .5
    gz = B_.unit('gauze', w=1.2, ground=0, reach=.6, sc=.5)
    for x, z, L in ((-.42, -.12, .52), (-.40, .22, .40)): gz.cyl((x - L / 2, .11, z), (x + L / 2, .11, z), .10, 'gauze', n=12)
    gz.box((.24, .05, -.10), (.50, .09, .50), 'photopaper', bev=.01, skip='y'); gz.box((.30, .05, .30), (.62, .08, .18), 'kraftpaper', bev=.01, skip='y')
    B_.pack().survey(rays=36).paint(T).save(); st = 'SQ_Items'; dk = dict(color=(12, 13, 16), rough=.12, material='SmoothPlastic'); uv0 = lambda t: t['uv']; sepia = dict(color=(116, 98, 78), rough=.45, material='SmoothPlastic')
    b.model('It_Laptop', {'Base': Part(lb, st), 'Lid': Part(ll, st), 'Screen': Part(ls, **dk, uv=uv0)}, 'small', 'open as built. Screen has picture coordinates 0..1. Lid and Screen turn together', hinges={'Lid': {'at': list(map(float, lh)), 'axis': 'x', 'open': 0, 'closed': 106}, 'Screen': {'at': list(map(float, lh)), 'axis': 'x', 'open': 0, 'closed': 106}}, kind='plastic', tags=['use'])
    b.model('It_Backpack', {'Bag': Part(bg, st)}, 'small', 'stands, front +z, straps at the back', kind='cloth'); b.model('It_Notebook', {'Block': Part(nb, st), 'Cover': Part(nc, st)}, 'small', 'closed as built, first page is written full', hinges={'Cover': {'at': list(map(float, nh)), 'axis': 'z', 'closed': 0, 'open': 172}}, kind='paper', tags=['use'])
    b.model('It_Folder', {'Folder': Part(fo, st), 'Flap': Part(ff, st)}, 'small', 'closed as built, three sheets inside', hinges={'Flap': {'at': list(map(float, fh)), 'axis': 'z', 'closed': 0, 'open': 176}}, kind='paper', tags=['use']); b.model('It_Envelope', {'Envelope': Part(en, st)}, 'small', 'same size as in the film of mission 1, a little thick', kind='paper', tags=['use']); b.model('It_Mug', {'Mug': Part(mg, st), 'Coffee': Part(cf, st)}, 'small', 'white enamel, blue rim, chipped. Coffee can be hidden', kind='metal', tags=['breakable'])
    for n_, s, p, note, piv, wh in fr: b.model(n_, {'Frame': Part(s, st), 'Picture': Part(p, **sepia, uv=uv0)}, 'photos', note + f'. Picture {wh[0]:.2f} x {wh[1]:.2f} studs, coordinates 0..1', pivot=piv, kind='wood' if n_ in ('It_Photo1', 'It_Photo2', 'It_Photo3') else 'metal')
    return gz


# ================================================================ Poly Haven: binoculars, radio, lamp, first aid, flask, clipboard
C_ = Atlas('SQ_Optics', 1024, metal=True, seed=31, rsize=512, pad=1)


def optics(b, gz):
    f = {'bino': ph.field(C_, 'bino', 480, 'binoculars', tone=(1.35, 1.35, 1.35)), 'radio': ph.field(C_, 'radio', 440, 'vintage_radio_transceiver'), 'acc': ph.field(C_, 'acc', 360, 'vintage_radio_transceiver', 'vintage_radio_transceiver_accessories'), 'torch': ph.field(C_, 'torch', 236, 'small_plastic_torch', patch=[(.04, .69, .33, .80, 0, -.17)], tone=(.86, .80, .74), sat=.92), 'med': ph.field(C_, 'med', 300, 'medical_box'), 'flask': ph.field(C_, 'flask', 200, 'modified_thermos', patch=[(.255, .75, .345, .89, -.13, 0)]), 'clip': ph.field(C_, 'clip', 176, 'clipboard')}
    K = 1.5; un = {}
    def U(name, *files, scale=K, **k):
        s = Shape(C_, name)
        for q, c in files: ph.shape(C_, q, f[c], scale, into=s, **k)
        C_.units[name] = s; s.ground, s.reach, s.sc = None, 1, .5; return s
    bl = U('b1', ('bino_l', 'bino'), ('bino_mid', 'bino'), drop=['glass']); br = U('b2', ('bino_r', 'bino'), drop=['glass']); bs = U('b3', ('bino_strap', 'bino'), fit=True, two=True); bg = U('b4', ('bino_l', 'bino'), ('bino_r', 'bino'), only=['glass'])
    K2 = 1.42; ra = U('r1', ('radio', 'radio'), ('radio_speaker', 'acc'), ('radio_cable', 'acc'), scale=K2); rd = U('r2', ('radio_dial', 'radio'), scale=K2); rm = U('r3', ('radio_mic', 'acc'), scale=K2); rn = U('r4', ('radio_antenna', 'acc'), scale=K2)
    K3 = 1.3; to = U('t1', ('torch', 'torch'), scale=K3, drop=['glass']); tg = U('t2', ('torch', 'torch'), scale=K3, only=['glass']); K4 = .82; mb = U('m1', ('med_box', 'med'), ('med_bits', 'med'), scale=K4); ml = U('m2', ('med_lid', 'med'), scale=K4); fl = U('f1', ('thermos', 'flask'), scale=1.15); cl = U('c1', ('clipboard', 'clip'), scale=1.25)
    C_.pack().survey(rays=8).paint(T).save(); st = 'SQ_Optics'; glass = dict(color=(26, 22, 44), rough=.06, material='Glass'); d = ph.raw('radio_dial')['v'] * K2; dc = (d.min(0) + d.max(0)) / 2
    lo = min(q.bounds()[0][1] for q in (bl, br))
    b.model('It_Binoculars', {'Left': Part(bl, st), 'Right': Part(br, st), 'Glass': Part(bg, **glass), 'Strap': Part(bs, st)}, 'hero', 'eyepieces to %s z. Right turns about the middle bar' % '-', hinges={'Right': {'at': [0, .24, 0], 'axis': 'z', 'closed': 0, 'open': 12}}, kind='metal', tags=['use'])
    b.model('It_RadioSet', {'Radio': Part(ra, st), 'Dial': Part(rd, st), 'Mic': Part(rm, st), 'Antenna': Part(rn, st)}, 'small', 'Dial turns about z. Mic can be taken away', hinges={'Dial': {'at': r4_(dc), 'axis': 'z', 'free': True}}, spots={'speaker': (-.22, .80, .45), 'mic': r4_((ph.raw('radio_mic')['v'] * K2).mean(0))}, kind='metal', tags=['use'])
    v = ph.raw('torch'); g = np.array(['glass' in v['mats'][m] for m in v['mat']]); c = v['v'][v['ids'][g]].reshape(-1, 3) * K3; sg = 1 if c[:, 2].mean() > 0 else -1; b.model('It_Torch', {'Body': Part(to, st), 'Lens': Part(tg, color=(226, 224, 210), rough=.1, material='Glass')}, 'small', 'Lens becomes Neon when it is on. Shines to %sz' % ('+' if sg > 0 else '-'), lights=[{'at': r4_(c.mean(0) + np.array([0, 0, .05 * sg])), 'kind': 'Spot', 'dir': [0, 0, sg], 'color': [255, 232, 190], 'angle': 42}], kind='plastic', tags=['use'])
    zb = ph.raw('med_lid')['v'][:, 2].min() * K4; yb = ph.raw('med_lid')['v'][:, 1].min() * K4; gz2 = Shape(B_).join(gz, (0, .02, 0), scale=.80); b.model('It_FirstAid', {'Box': Part(mb, st), 'Lid': Part(ml, st), 'Content': Part(gz2, 'SQ_Items')}, 'small', 'closed as built', hinges={'Lid': {'at': r4_((0, yb + .03, zb)), 'axis': 'x', 'closed': 0, 'open': -105}}, kind='metal', tags=['use'])
    b.model('It_Flask', {'Flask': Part(fl, st)}, 'small', 'coffee flask', kind='metal'); b.model('It_Clipboard', {'Board': Part(cl, st)}, 'small', 'lies flat, clip to -z', kind='wood')


r4_ = lambda v: [round(float(x), 4) for x in v]
if __name__ == '__main__':
    b = Book('items'); sheets(b); gz = papers_bag(b); optics(b, gz); b.write([A, B_, C_])
