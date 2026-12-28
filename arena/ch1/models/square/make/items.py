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
    B, R, H, M = surf(g, (13, 14, 16), .12, grime=.1, drip=0, dust=.05, ao=.2, big=.05, fine=0); s = g.noise(9, 4, 3, (1, 1, .3)); R = R + .30 * step(s, .52, .72); B = mix(B, L3((120, 116, 108)), .05 * step(g.noise(3, 4, 5), .5, .8)); return B, np.clip(R, .07, .8), H, M
T['ph_glass'] = m_phoneglass
add('ph_side', col=(44, 46, 50), rough=.36, wear=.75, wearcol=(140, 140, 138), weard=.010, grime=.5, drip=0, dust=.05, fine=.0002, metal=.35, wearmetal=.8)
add('ph_back', col=(38, 40, 44), rough=.55, wear=.35, wearcol=(92, 92, 92), weard=.012, grime=.3, drip=0, dust=.1, fine=.0004, speck=.09)
T['lens'] = lambda g: (np.repeat(L3((9, 11, 16))[None], g.size, 0), np.full(g.size, .08, F), np.zeros(g.size, F), None)
T['crackline'] = lambda g: (np.repeat(L3((196, 204, 210))[None], g.size, 0), np.full(g.size, .3, F), np.zeros(g.size, F), None)


def pebble(d=.0022, f=70):
    def fn(g, B, R, H, M): c, _ = g.cells(f, 9); return B * (.93 + .14 * c)[:, None], R, H + (np.clip(c, 0, .7) - .4) * d, M
    return fn


def scuffs(k=.5, col=(128, 126, 116)):
    """long pale scratches on hard plastic"""
    def fn(g, B, R, H, M):
        a = step(g.noise(3.0, 3, 61, (.35, 3, 9)), .665, .70); b = step(g.noise(2.2, 3, 62, (9, 3, .35)), .68, .715); c = step(g.noise(1.2, 3, 63), .42, .62); q = np.maximum(a, b) * c * k; return mix(B, L3(col), q), R + .12 * q, H - q * .002, M
    return fn


add('case', col=(66, 68, 60), rough=.60, wear=.6, wearcol=(122, 120, 108), weard=.03, grime=.55, drip=.25, dust=.55, big=.12, speck=.04, layers=(pebble(), scuffs(.75)), fine=.0006)
add('caserim', col=(50, 52, 47), rough=.55, wear=.4, wearcol=(110, 108, 98), weard=.02, grime=.5, drip=0, dust=.2)


def m_foam(cut=False):
    def fn(g):
        c, w = g.cells(46, 3); f, _ = g.cells(95, 4); B, R, H, M = surf(g, (62, 62, 65) if not cut else (72, 72, 74), .95, grime=.35, drip=0, dust=.12, big=.16, speck=.06, fine=0, ao=.62); k = np.clip(c * 1.1, 0, 1) * .6 + np.clip(f, 0, 1) * .4; B = B * (.62 + .62 * k)[:, None]; H = H + k * .006
        if cut: s = g.noise(1, 3, 6, (60, 5, 0), q=True); B = B * (.8 + .4 * s)[:, None]; H = H + (s - .5) * .012    # marks of a kitchen knife
        return B, R, H, M
    return fn


T['foam'], T['foamcut'] = m_foam(), m_foam(True)
add('latch', col=(34, 35, 34), rough=.5, wear=.7, wearcol=(96, 94, 86), weard=.014, grime=.5, drip=0, dust=.35, fine=.0008)
add('chainsteel', col=(150, 150, 148), rough=.34, metal=1, wear=.2, wearcol=(196, 196, 192), weard=.004, grime=.95, grimecol=(16, 14, 12), drip=0, dust=0, big=.25, bigf=6, speck=.2, fine=.0004, ao=.7)


def m_brass(g):
    """brass nut: polished where fingers and shirt rubbed, soot where nobody reaches"""
    B, R, H, M = surf(g, (206, 158, 66), .30, metal=1, wear=.9, wearcol=(236, 194, 104), weard=.022, grime=.9, grimecol=(30, 22, 13), drip=0, dust=0, big=.16, bigf=5, speck=.08, fine=.0006, ao=.65)
    t = step(g.noise(9, 5, 3), .48, .66); B = mix(B, L3((120, 84, 36)), t * .55); R = R + .22 * t; s = step(g.noise(26, 3, 5, (1, 1, .12)), .66, .70); B = mix(B, L3((246, 212, 136)), s * .4); return B, np.clip(R - .05 * s, .16, .8), H - s * .0008, M


T['brass'] = m_brass
add('nutinside', col=(120, 88, 38), rough=.5, metal=.9, grime=1, grimecol=(20, 15, 10), drip=0, dust=0, wear=.3, wearcol=(200, 160, 80), weard=.008, layers=(mats.ribs(0, .0155, .005, q=True, dark=.5),))
add('keysteel', col=(164, 160, 146), rough=.34, metal=1, wear=.5, wearcol=(208, 200, 180), weard=.006, grime=.8, grimecol=(38, 30, 22), drip=0, dust=0, big=.12, bigf=7, fine=.0006)
add('keybrass', col=(186, 144, 70), rough=.36, metal=1, wear=.5, wearcol=(226, 190, 112), weard=.006, grime=.8, grimecol=(44, 32, 18), drip=0, dust=0, big=.14, bigf=7, fine=.0006)
add('lockbody', col=(150, 120, 66), rough=.42, metal=.9, wear=.5, wearcol=(206, 172, 104), weard=.010, grime=.8, grimecol=(40, 30, 20), drip=.2, dust=.1, big=.2, bigf=4, layers=(grooves(1, .034, .006, .006, .55),), fine=.0008)
add('lockbow', col=(150, 152, 152), rough=.26, metal=1, rust=.35, wear=.3, wearcol=(196, 196, 194), weard=.006, grime=.6, drip=0, dust=0, fine=.0004)
add('walkie', col=(33, 35, 36), rough=.55, wear=.6, wearcol=(88, 88, 84), weard=.012, grime=.45, drip=0, dust=.25, layers=(pebble(.0012, 110),), fine=.0004)
add('walkiegrey', col=(70, 74, 74), rough=.5, wear=.5, wearcol=(130, 130, 124), weard=.010, grime=.5, drip=0, dust=.15, fine=.0004)
add('antenna', col=(24, 24, 24), rough=.72, wear=.3, wearcol=(60, 60, 58), weard=.01, grime=.3, drip=0, dust=.3)


# ---------------------------------------------------------------- hero sheet
A = Atlas('SQ_Hero', 1024, metal=True, seed=11, rsize=512)


def phone():
    W, L, H, y0 = .36, .75, .046, .010; s = A.unit('phone', w=3.0); o = round_poly([(-W / 2, -L / 2), (W / 2, -L / 2), (W / 2, L / 2), (-W / 2, L / 2)], .046, 4)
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
    A.decal(l, t.out(), (-1.33, yt + .021, .36), (cos(.05), 0, -sin(.05)), (-sin(.05), 0, -cos(.05)), (.86, .15), depth=.03, rough=.8)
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
    p = np.array(path, float); seg = np.linalg.norm(np.diff(p, axis=0), axis=1); cum = np.concatenate([[0], np.cumsum(seg)]); n = int((cum[-1] - start) / pitch); r = random.Random(4)
    for i in range(n):
        d = start + (i + .5) * pitch; k = min(len(seg) - 1, int(np.searchsorted(cum, d, side='right') - 1)); t = (d - cum[k]) / max(seg[k], 1e-9); c = p[k] * (1 - t) + p[k + 1] * t; z = unit(p[min(len(p) - 1, k + 2)] - p[max(0, k - 1)]); u = np.array([0, 1., 0]) if abs(z[1]) < .9 else np.array([0, 0, 1.]); x = unit(np.cross(u, z)); y = np.cross(z, x); a = radians(roll[i % 2] + r.uniform(-9, 9)); M = np.stack([x * cos(a) + y * sin(a), y * cos(a) - x * sin(a), z], 1); s.join(lk, c, M)
    return s


def nut(s, at, rot=None, af=.30, th=.09, hole=.062, w=None):
    """hexagon with corners worn round. axis = y of the shape"""
    q = A.part(w=5.0); R = af / sqrt(3); o = round_poly([(R * cos(pi / 3 * i), R * sin(pi / 3 * i)) for i in range(6)], .035, 2); n = len(o); c = .013
    def ring(rad, y): return [(rad * cos(math.atan2(b, a)), y, -rad * sin(math.atan2(b, a))) for a, b in o]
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
    s = A.unit('chain_lying', ground=0, reach=.4); nt = A.unit('nut_lying', ground=0, reach=.4); y = .024
    a = [(.02, .10, .42), (-.05, .055, .33), (-.17, y, .20), (-.40, y, .02), (-.52, y, -.22), (-.38, y, -.47), (-.12, y, -.52), (.06, y, -.38), (-.02, y, -.22), (-.16, y + .02, -.16), (-.20, y + .045, -.30), (-.02, y + .035, -.43), (.22, y, -.52), (.47, y, -.40), (.55, y, -.12), (.44, y, .10), (.24, y, .22), (.12, .055, .33), (.05, .10, .41)]
    lay_chain(s, bez(a, 7), lk=lk); nut(nt, (.0, .062, .50), rx(9) @ rz(4)); out.append((s, nt))
    # hanging: from a nail or a hand, the nut at the lowest point
    s = A.unit('chain_hanging', reach=.4); nt = A.unit('nut_hanging', reach=.4); p = [(0, 0, 0), (.055, -.03, 0), (.115, -.16, .005), (.160, -.45, .008), (.150, -.80, .006), (.095, -1.15, .003), (.035, -1.40, 0), (.0, -1.478, 0), (-.035, -1.40, 0), (-.095, -1.15, .003), (-.150, -.80, .006), (-.160, -.45, .008), (-.115, -.16, .005), (-.055, -.03, 0), (0, 0, 0)]
    lay_chain(s, bez(p, 6), lk=lk); nut(nt, (0, -1.478 - .062 + .012, 0), rx(90) @ ry(30)); out.append((s, nt)); return out


def padlock():
    s = A.unit('lock', w=3.0, reach=.6); W, H, D = .25, .23, .10; o = round_poly([(-W / 2, -H), (W / 2, -H), (W / 2, 0), (-W / 2, 0)], [.022, .022, .035, .035], 2); s.prism(o, -D / 2, D / 2, 'lockbody', bev=.010, at=(0, -.155, 0)); c = Can(60, 60); c.oval(30, 30, 26, 26, (120, 92, 46, 255), .5); c.oval(30, 30, 19, 19, (176, 140, 74, 255), 1); c.rect(27, 14, 6, 32, (12, 10, 8, 255), 0, 2); A.decal(s, c.out(), (0, -.155 - H, 0), (1, 0, 0), (0, 0, 1), (.075, .075), depth=.02, relief=.004)
    b = A.unit('lockbow', w=3.0, reach=.6); r, q = .020, .080; p = [(q, -.20, 0), (q, -.075, 0)] + [(q * cos(a), -.075 + q * 1.0 * sin(a) * .95, 0) for a in [pi * i / 8 for i in range(1, 8)]] + [(-q, -.075, 0), (-q, -.20, 0)]; b.bend(lambda v: v); b.tube([(x, y - .005, z) for x, y, z in p], r, 'lockbow', n=8); return s, b


def keys():
    s = A.unit('keys', w=3.4, ground=0, reach=.5); s.tube([(.115 * cos(a), .012, .115 * sin(a)) for a in [2 * pi * i / 20 for i in range(20)]], .0085, 'keysteel', n=6, closed=True)
    def key(m, L, cuts, head):
        k = A.part(w=3.4); hw = .064; o = head + [(.021, -.075)] + [(x, -y) for x, y in cuts] + [(-.021, -(L - .02)), (-.021, -.075)]; P = [np.array(q) for q in o]; h = [(.017 * cos(a), .032 + .017 * sin(a)) for a in [2 * pi * i / 8 for i in range(8)]]; f = lambda y: [(x, y, -z) for x, z in P]; Q = np.array(P) if area2(P) > 0 else np.array(P[::-1]); t = .013
        k.plate([(x, -z) for x, z in Q], [[(x, -z) for x, z in h]], t, m); k.plate([(x, -z) for x, z in Q], [[(x, -z) for x, z in h]], 0, m, up=False); k.prism(Q, 0, t, m, plane='xz', ends='', dens=.6); return k
    r = random.Random(3); bow1 = [(.055 * cos(a), .015 + .068 * sin(a)) for a in np.linspace(-.9, pi + .9, 12)]; bow2 = [(.020, -.055), (.062, -.03), (.066, .06), (.03, .085), (-.03, .085), (-.066, .06), (-.062, -.03), (-.020, -.055)]
    for i, (m, ang, L, bow) in enumerate((('keybrass', 10, .30, bow1), ('keysteel', 48, .27, bow2), ('keybrass', -34, .25, bow1))):
        cuts, x = [], .10
        while x < L - .03: cuts += [(.021, x), (.021 - r.choice((.006, .011, .015)), x + .012), (.021 - r.choice((.006, .010, .014)), x + .022), (.021, x + .032)]; x += .036
        cuts += [(.010, L)]; k = key(m, L, cuts, bow); Rm = ry(ang + 180); d = Rm @ np.array([0, 0, -1.]) * -.0; s.join(k, tuple(ry(ang) @ np.array([0, 0, .147]) + np.array([0, .004 + .012 * i, 0])), ry(ang) @ rx(2.5 * (i - 1)))
    tag = A.part(w=3.4); o = [(.075 * cos(a), .075 * sin(a)) for a in [2 * pi * i / 18 for i in range(18)]]; h = [(.014 * cos(a), .054 + .014 * sin(a)) for a in [2 * pi * i / 8 for i in range(8)]]; tag.plate([(x, -z) for x, z in o], [[(x, -z) for x, z in h]], .012, 'keysteel'); tag.plate([(x, -z) for x, z in o], [[(x, -z) for x, z in h]], 0, 'keysteel', up=False); tag.prism(o, 0, .012, 'keysteel', plane='xz', ends='', dens=.6); s.join(tag, tuple(ry(-84) @ np.array([0, 0, .165]) + np.array([0, .004, 0])), ry(-84)); return s


def walkie():
    s = A.unit('walkie', w=2.3, ground=0, reach=.8); W, H, D = .31, .62, .16; o = round_poly([(-W / 2, 0), (W / 2, 0), (W / 2 + .004, H * .72), (W / 2 - .012, H), (-W / 2 + .012, H), (-W / 2 - .004, H * .72)], .028, 2); s.prism(o, -D / 2, D / 2, 'walkie', bev=.014); s.prism(round_poly([(-W / 2 + .02, .02), (W / 2 - .02, .02), (W / 2 - .02, H * .60), (-W / 2 + .02, H * .60)], .02, 2), -D / 2 - .045, -D / 2 + .005, 'walkiegrey', bev=.012, ends='a')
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


if __name__ == '__main__':
    b = Book('items'); sheets(b); b.write([A])
