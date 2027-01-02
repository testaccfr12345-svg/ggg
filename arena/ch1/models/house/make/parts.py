"""small pieces that several files use"""
from kit import *
def rivet(s, p, r=.055, axis='z', mat='iron', rot=None, n=6):
    """nail head. axis = where it looks: z, y, x or -z, -x"""
    R = {'-z': RX(180), '-x': RZ(180)}.get(axis); s.lathe(p, [(r, 0), (r * .85, r * .4), (0, r * .62)], mat, n, axis[-1], (rot @ R) if rot and R else R or rot, share='rivet' + mat, px=.8)
def clavo(s, p, r=.10, axis='z', mat='iron'):
    """forged nail of old doors: the head is a small pyramid (4 triangles). axis as in rivet"""
    s.lathe(p, [(r * 1.35, 0), (0, r * .8)], mat, 4, axis[-1], {'-z': RX(180), '-x': RZ(180)}.get(axis), turn=45, smooth=False, share='clavo' + mat, px=.8, flat=0)
def ring(s, p, r=.15, t=.022, mat='iron', out=-1, plate=(.34, .12), n=5):
    """drop handle on a drawer that looks to z * out"""
    x, y, z = p; s.box((x, y + .05, z), (plate[0], plate[1], .03), mat, .012, skip='Z' if out < 0 else 'z', share='pullplate' + mat); s.tube([(x + r * .93 * math.cos(a), y + .05 + r * math.sin(a) - .02, z + .04 * out) for a in [math.pi + math.pi * i / 5 for i in range(6)]], t, mat, n, share='pullring' + mat, caps=False)
def knob(s, p, r=.07, l=.12, mat='iron', out=1, n=8): s.lathe(p, [(r * .5, 0), (r * .45, l * .4), (r, l * .6), (r * .85, l * .95), (0, l)], mat, n, 'z', RX(180) if out < 0 else None, share='knob' + mat)
def nails(s, a, b, n, r=.036, axis='z', mat='brass', ends=True):
    a = Vector(a); b = Vector(b)
    for i in range(n): rivet(s, a + (b - a) * ((i / (n - 1)) if ends else (i + .5) / n), r, axis, mat)
def curve(pts, n=4):
    """soft line through points"""
    p = [Vector(q) for q in pts]; p = [2 * p[0] - p[1]] + p + [2 * p[-1] - p[-2]]; o = []
    for i in range(1, len(p) - 2):
        for k in range(n):
            t = k / n; a, b, c, d = p[i - 1:i + 3]; o.append(tuple(.5 * ((2 * b) + (c - a) * t + (2 * a - 5 * b + 4 * c - d) * t * t + (3 * b - a - 3 * c + d) * t ** 3)))
    return o + [tuple(p[-2])]
def arc(c, r, a0, a1, n, plane='xy'):
    o = []
    for i in range(n + 1):
        a = math.radians(a0 + (a1 - a0) * i / n); u, v = r * math.cos(a), r * math.sin(a); o.append({'xy': (c[0] + u, c[1] + v, c[2]), 'xz': (c[0] + u, c[1], c[2] + v), 'zy': (c[0], c[1] + v, c[2] + u)}[plane])
    return o
def turned(s, at, h, prof, mat, n=10, **k):
    """turned post: prof = [(radius, share of the height 0..1)]"""
    s.lathe(at, [(r, y * h) for r, y in prof], mat, n, 'y', **k)
# ------------------------------------------------------------------------------------------------ joinery (doors, windows, cupboards)
def panel(s, x0, y0, x1, y1, t, mat, deep=.06, field=.045, rim=.05, slope=.10, both=True, share=None, z=0, px=1):
    """sunk panel with a raised field, filling a hole of a frame that is t thick (middle plane z). both = front and back"""
    for sg in ((1, -1) if both else (1,)):
        r = [(0, t / 2), (rim, t / 2 - deep), (rim + .05, t / 2 - deep), (rim + .05 + slope, t / 2 - deep + field)]; v = []; f = []
        for a, b in r: v += [(x0 + a, y0 + a, z + sg * b), (x1 - a, y0 + a, z + sg * b), (x1 - a, y1 - a, z + sg * b), (x0 + a, y1 - a, z + sg * b)]
        for k in range(3): f += [(k * 4 + j, k * 4 + (j + 1) % 4, k * 4 + 4 + (j + 1) % 4, k * 4 + 4 + j) for j in range(4)]
        f.append((12, 13, 14, 15)); g = [[(v[c][1], v[c][0]) if (y1 - y0) >= (x1 - x0) else (v[c][0], v[c][1]) for c in q] for q in f]
        if sg < 0: f = [q[::-1] for q in f]; g = [q[::-1] for q in g]
        s.add(v, f, g, mat, False, share or ('panel%.2f%.2f%.2f' % (x0, y0, x1)), px)
def framed(s, w, h, t, mat, cols, rows, stile=.5, top=.5, foot=.9, mid=.42, mun=.32, y0=.03, x0=0, panels=True, pmat=None, skip=(), z=0, bev=0):
    """a leaf: two uprights, rails, panels. cols = shares of the width, rows = shares of the height from below. gives back the holes [(x0,y0,x1,y1)]"""
    xs = [x0 + stile]; ys = [y0 + foot]; iw = w - 2 * stile - mun * (len(cols) - 1); ih = h - y0 - foot - top - mid * (len(rows) - 1); holes = []
    for sx in (0, 1): s.box((x0 + (stile / 2 if not sx else w - stile / 2), (y0 + h) / 2, z), (stile, h - y0, t), mat, bev, twin='z', grain='y')
    s.box((x0 + w / 2, y0 + foot / 2, z), (w - 2 * stile, foot, t), mat, skip='xX', twin='z'); s.box((x0 + w / 2, h - top / 2, z), (w - 2 * stile, top, t), mat, skip='xX', twin='z'); y = y0 + foot
    for j, r in enumerate(rows):
        hh = ih * r / sum(rows); x = x0 + stile
        if j: s.box((x0 + w / 2, y - mid / 2, z), (w - 2 * stile, mid, t), mat, skip='xX', twin='z')
        for i, c in enumerate(cols):
            ww = iw * c / sum(cols)
            if i: s.box((x - mun / 2, y + hh / 2, z), (mun, hh, t), mat, skip='yY', twin='z', grain='y')
            holes.append((x, y, x + ww, y + hh))
            if panels and j not in skip: panel(s, x, y, x + ww, y + hh, t, pmat or mat, z=z)
            x += ww + mun
        y += hh + mid
    return holes
CASING = [(0, 0), (0, .075), (.05, .105), (.27, .105), (.32, .15), (.42, .15), (.42, 0)]
def frame(s, w, h, d, mat, jamb=.17, cas=None, stop=None, sill=False, k=1, sides=(1, -1)):
    """lining and casings of a hole w x h in a wall d thick. middle of the hole at x 0, floor at y 0, wall from -d/2 to d/2. stop = (z0, z1) where the leaf lies"""
    for sx in (-1, 1): s.box((sx * (w / 2 - jamb / 2), h / 2, 0), (jamb, h, d + .02), mat, skip='yY' + ('x' if sx < 0 else 'X'), grain='y', share='jamb', twin='x')
    s.box((0, h - jamb / 2, 0), (w - 2 * jamb, jamb, d + .02), mat, skip='xXY')
    if stop:
        z = (stop[0] + stop[1]) / 2; q = stop[1] - stop[0]
        for sx in (-1, 1): s.box((sx * (w / 2 - jamb - .04), (h - jamb) / 2, z), (.08, h - jamb, q), mat, .015, skip='yY' + ('x' if sx < 0 else 'X'), grain='y', share='stop', twin='x', px=.7)
        s.box((0, h - jamb - .04, z), (w - 2 * jamb - .16, .08, q), mat, .015, skip='xXY', px=.7)
    p = [(a * k, b) for a, b in (cas or CASING)]
    for sg in sides: s.sweep([(-w / 2 * sg, 0, sg * (d / 2)), (-w / 2 * sg, h, sg * (d / 2)), (w / 2 * sg, h, sg * (d / 2)), (w / 2 * sg, 0, sg * (d / 2))], p, mat, up=(0, 0, sg), share='casing')
def hinges(s, x, z, ys, mat='iron', r=.045, h=.34):
    for y in ys: s.cyl((x, y, z), r, h, mat, 'y', 6, share='hinge', px=.8)
def lever(s, y, x, t, mat='steel', out=1, plate=(.22, .95)):
    """door handle on a plate, on both sides of a leaf t thick. out = +1: the grip points to +x"""
    for sg in (1, -1):
        s.box((x, y - .12, sg * (t / 2 + .015)), (plate[0], plate[1], .03), mat, .012, skip='z' if sg > 0 else 'Z', share='lplate', twin='z'); s.tube([(x, y, sg * t / 2), (x, y, sg * (t / 2 + .17)), (x + .07 * out, y + .005, sg * (t / 2 + .22)), (x + .52 * out, y - .015, sg * (t / 2 + .20))], [.045, .042, .042, .034], mat, 6, share='lever'); s.cyl((x, y - .36, sg * (t / 2 + .03)), .045, .03, 'black', 'z', 8, share='key')
def doorknob(s, y, x, t, mat='brass'):
    for sg in (1, -1): s.lathe((x, y, sg * t / 2), [(.17, 0), (.17, .02), (.05, .05), (.045, .13), (.12, .18), (.145, .25), (.11, .32), (0, .34)], mat, 10, 'z', RX(180) if sg < 0 else None, share='doorknob')
