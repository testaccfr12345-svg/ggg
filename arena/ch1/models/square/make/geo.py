"""geo.py: shapes in studs (Roblox axes: x right, y up, z to the viewer; things on a wall: wall at z 0, front +z).
Every face knows its chart (a piece of the picture sheet, measured in studs). A shape that is joined into others keeps its charts:
so a crate is painted once and used a hundred times."""
import math
import numpy as np
from math import pi, cos, sin, radians, sqrt

I3 = np.eye(3)


def rx(a): a = radians(a); return np.array([[1, 0, 0], [0, cos(a), -sin(a)], [0, sin(a), cos(a)]])
def ry(a): a = radians(a); return np.array([[cos(a), 0, sin(a)], [0, 1, 0], [-sin(a), 0, cos(a)]])
def rz(a): a = radians(a); return np.array([[cos(a), -sin(a), 0], [sin(a), cos(a), 0], [0, 0, 1]])


def unit(v):
    v = np.asarray(v, float)
    n = np.linalg.norm(v)
    return v / n if n > 1e-12 else v


def aim(d, up=(0, 1, 0)):
    """turn that brings the y axis onto direction d"""
    y = unit(d)
    u = np.asarray(up, float)
    if abs(y @ u) > .98: u = np.array([1., 0, 0]) if abs(y[0]) < .9 else np.array([0, 0, 1.])
    x = unit(np.cross(y, u))
    return np.stack([x, y, np.cross(x, y)], 1)


def ears(p):
    """triangles of a flat outline that may be hollow at a corner"""
    p = np.asarray(p, float)
    n = np.zeros(3)
    for i in range(len(p)): n += np.cross(p[i], p[(i + 1) % len(p)])
    k = int(np.argmax(np.abs(n))); a, b = [(1, 2), (2, 0), (0, 1)][k]
    q = p[:, [a, b]] * (1 if n[k] >= 0 else np.array([1, -1]))
    left, out = list(range(len(p))), []
    cr = lambda a, b, c: (b[0] - a[0]) * (c[1] - a[1]) - (b[1] - a[1]) * (c[0] - a[0])
    while len(left) > 3:
        best = None
        for i in range(len(left)):
            a, b, c = left[i - 1], left[i], left[(i + 1) % len(left)]
            ar = cr(q[a], q[b], q[c])
            if ar <= 1e-12: continue
            if any(o not in (a, b, c) and cr(q[a], q[b], q[o]) > -1e-12 and cr(q[b], q[c], q[o]) > -1e-12 and cr(q[c], q[a], q[o]) > -1e-12 for o in left): continue
            e = max(np.linalg.norm(q[a] - q[b]), np.linalg.norm(q[b] - q[c]), np.linalg.norm(q[c] - q[a]))
            if best is None or ar / e ** 2 > best[0]: best = (ar / e ** 2, i)
        if best is None: return out + [(left[0], left[i], left[i + 1]) for i in range(1, len(left) - 1)]
        i = best[1]; out.append((left[i - 1], left[i], left[(i + 1) % len(left)])); left.pop(i)
    return out + [tuple(left)]


def inset(poly, b):
    """outline moved inwards by b (outline runs against the clock)"""
    p = np.asarray(poly, float); n = len(p); out = []
    for i in range(n):
        d1 = unit(p[i] - p[i - 1]); d2 = unit(p[(i + 1) % n] - p[i])
        n1 = np.array([-d1[1], d1[0]]); n2 = np.array([-d2[1], d2[0]]); m = n1 + n2; k = 1 + n1 @ n2
        out.append(p[i] + m * (b / max(k, .35)))
    return np.array(out)


def area2(p):
    p = np.asarray(p, float); q = np.roll(p, -1, 0)
    return float((p[:, 0] * q[:, 1] - q[:, 0] * p[:, 1]).sum() / 2)


def round_poly(poly, r, seg=3):
    """outline with round corners. r = one number or one for each corner"""
    p = [np.asarray(q, float) for q in poly]; n = len(p); out = []
    for i in range(n):
        ri = r[i] if isinstance(r, (list, tuple)) else r
        a, b, c = p[i - 1], p[i], p[(i + 1) % n]
        if ri <= 0: out.append(b); continue
        d1, d2 = unit(a - b), unit(c - b); ang = math.acos(max(-1, min(1, d1 @ d2))); t = ri / math.tan(ang / 2)
        t = min(t, np.linalg.norm(a - b) * .49, np.linalg.norm(c - b) * .49); ri = t * math.tan(ang / 2)
        mid = b + unit(d1 + d2) * (ri / math.sin(ang / 2)); s = b + d1 * t - mid; e = b + d2 * t - mid
        a0 = math.atan2(s[1], s[0]); a1 = math.atan2(e[1], e[0]); da = (a1 - a0 + pi) % (2 * pi) - pi
        out += [mid + ri * np.array([cos(a0 + da * k / seg), sin(a0 + da * k / seg)]) for k in range(seg + 1)]
    return out


def bez(pts, n):
    """soft line through points (Catmull-Rom), n steps between two"""
    p = [np.asarray(q, float) for q in pts]; p = [2 * p[0] - p[1]] + p + [2 * p[-1] - p[-2]]; out = []
    for i in range(1, len(p) - 2):
        for k in range(n):
            t = k / n; a, b, c, d = p[i - 1:i + 3]
            out.append(.5 * ((2 * b) + (c - a) * t + (2 * a - 5 * b + 4 * c - d) * t * t + (3 * b - a - 3 * c + d) * t ** 3))
    return out + [p[-2]]


class Shape:
    def __init__(s, atlas=None, name='', w=1.0, crease=42):
        s.v, s.f, s.uv, s.ch, s.mt, s.nr, s.fl = [], [], [], [], [], [], []
        s.atlas, s.name, s.w, s.crease = atlas, name, w, crease
        s._share = None; s._k = 0; s.ground = None; s.reach = 2.5; s.sc = 1.0

    # ---- charts
    def chart(s, w, h, mat, dens=1.0):
        if s._share is not None:
            key = (s._share, s._k); s._k += 1
            if key in s.atlas.shared: return s.atlas.shared[key]
            c = s.atlas.new_chart(w, h, mat, s.w * dens, s); s.atlas.shared[key] = c; return c
        return s.atlas.new_chart(w, h, mat, s.w * dens, s)

    def share(s, key):
        """the next parts with the same key use the same piece of picture"""
        s._share, s._k = key, 0; return s

    def _pts(s, pts, at, rot):
        n = len(s.v); a = np.asarray(at, float); r = I3 if rot is None else rot
        s.v += [tuple(a + r @ np.asarray(p, float)) for p in pts]; return n

    def face(s, ids, uv, ch, mat, flat=False, nr=None):
        s.f.append(tuple(ids)); s.uv.append([(float(a), float(b)) for a, b in uv]); s.ch.append(ch); s.mt.append(mat); s.fl.append(flat); s.nr.append(nr)

    def _swatch(s, mat):
        return s.atlas.swatch(mat, s)

    # ---- box
    def box(s, at, size, mat, bev=0.0, rot=None, skip='', dens=1.0, share=None, sw=False, mats=None):
        """at = middle. skip = sides to leave out, of xXyYzZ (small letter = minus side). mats = {'Y': other material}"""
        if share: s.share(share)
        h = np.asarray(size, float) / 2; b = min(bev, float(h.min()) * .9); sk = set(skip)
        side = lambda ax, sg: 'xyz'[ax] if sg < 0 else 'XYZ'[ax]
        gone = {(ax, sg): side(ax, sg) in sk for ax in range(3) for sg in (-1, 1)}
        idx = {}; pts = []
        for c in np.ndindex(2, 2, 2):
            sg = [2 * q - 1 for q in c]
            for a in range(3):
                p = np.zeros(3)
                for q in range(3): p[q] = sg[q] * (h[q] if q == a or b == 0 or gone[(q, sg[q])] or gone[(a, sg[a])] else h[q] - b)
                idx[(c, a)] = len(pts); pts.append(p)
        n0 = s._pts(pts, at, rot); long = int(np.argmax(size)); made = {}
        order = sorted(range(3), key=lambda q: -size[q])
        for a in range(3):
            for sg in (-1, 1):
                if gone[(a, sg)]: continue
                u = [q for q in order if q != a][0]; v = 3 - a - u
                m = (mats or {}).get(side(a, sg), mat)
                ch = s._swatch(m) if sw else s.chart(size[u], size[v], m, dens)
                k = (1 / size[u], 1 / size[v]) if sw else (1, 1)
                made[(a, sg)] = (ch, u, v, m, k)
        proj = lambda p, u, v, k: ((p[u] + h[u]) * k[0], (p[v] + h[v]) * k[1])
        def put(ids, normal, own):
            q = np.array([pts[i] for i in ids]); nn = np.cross(q[1] - q[0], q[2] - q[0])
            if nn @ np.asarray(normal, float) < 0: ids = ids[::-1]
            ch, u, v, m, k = made[own]
            s.face([n0 + i for i in ids], [proj(pts[i], u, v, k) for i in ids], ch, m)
        for a in range(3):
            u, v = [q for q in range(3) if q != a]
            for sg in (-1, 1):
                if gone[(a, sg)]: continue
                ring = []
                for cu, cv in ((0, 0), (1, 0), (1, 1), (0, 1)):
                    c = [0, 0, 0]; c[a] = (sg + 1) // 2; c[u] = cu; c[v] = cv; ring.append(idx[(tuple(c), a)])
                nn = [0, 0, 0]; nn[a] = sg; put(ring, nn, (a, sg))
        if b > 0:
            for a in range(3):
                for d in range(a + 1, 3):
                    e = 3 - a - d
                    for sa in (0, 1):
                        for sd in (0, 1):
                            fa, fd = (a, 2 * sa - 1), (d, 2 * sd - 1)
                            if gone[fa] or gone[fd]: continue
                            c0, c1 = [0, 0, 0], [0, 0, 0]
                            c0[a] = c1[a] = sa; c0[d] = c1[d] = sd; c1[e] = 1
                            nn = [0, 0, 0]; nn[a] = fa[1]; nn[d] = fd[1]
                            own = fa if size[e] * 0 + h[d] <= h[a] else fd
                            put([idx[(tuple(c0), a)], idx[(tuple(c1), a)], idx[(tuple(c1), d)], idx[(tuple(c0), d)]], nn, own)
            for c in np.ndindex(2, 2, 2):
                sg = [2 * q - 1 for q in c]
                if any(gone[(a, sg[a])] for a in range(3)): continue
                put([idx[(c, 0)], idx[(c, 1)], idx[(c, 2)]], sg, (int(np.argmin(h)), sg[int(np.argmin(h))]))
        s._share = None; return s

    # ---- things that turn round
    def lathe(s, at, prof, mat, n=16, axis='y', rot=None, sym=1, dens=1.0, share=None, sw=False, arc=360, squash=(1, 1), flat=False, cut=35):
        """prof = [(radius, height)..] from the bottom to the top. sym: the picture goes round so many times"""
        if share: s.share(share)
        R0 = {'y': I3, 'z': rx(90), 'x': rz(-90)}[axis]; R = R0 if rot is None else rot @ R0
        prof = [(float(a), float(b)) for a, b in prof]; full = arc >= 360; m = n if full else n + 1
        pts = []; ring = []
        for r, h in prof:
            if r < 1e-6: ring.append([len(pts)] * m); pts.append((0, h, 0))
            else:
                ring.append(list(range(len(pts), len(pts) + m)))
                pts += [(r * cos(radians(arc) * i / n) * squash[0], h, -r * sin(radians(arc) * i / n) * squash[1]) for i in range(m)]
        n0 = s._pts(pts, at, R)
        # groups of rings that run on without a sharp corner share one chart
        groups, cur = [], [0]
        for i in range(1, len(prof) - 1):
            d1 = np.subtract(prof[i], prof[i - 1]); d2 = np.subtract(prof[i + 1], prof[i]); cur.append(i)
            if np.linalg.norm(d1) < 1e-9 or np.linalg.norm(d2) < 1e-9: continue
            if math.degrees(math.acos(max(-1, min(1, unit(d1) @ unit(d2))))) > cut: groups.append(cur); cur = [i]
        groups.append(cur + [len(prof) - 1])
        for g in groups:
            rs = [prof[i][0] for i in g]; hs = [prof[i][1] for i in g]; ln = [0]
            for a, b in zip(g, g[1:]): ln.append(ln[-1] + math.hypot(prof[b][0] - prof[a][0], prof[b][1] - prof[a][1]))
            dr, dh = abs(rs[-1] - rs[0]), abs(hs[-1] - hs[0]); disc = dh < dr * .45 and sym == 1
            rm = max(rs)
            if disc: ch = s._swatch(mat) if sw else s.chart(2 * rm, 2 * rm, mat, dens)
            else: W = 2 * pi * rm * arc / 360 / sym; ch = s._swatch(mat) if sw else s.chart(max(ln[-1], 1e-3), W, mat, dens)
            for j, (a, b) in enumerate(zip(g, g[1:])):
                for i in range(n):
                    k = (i + 1) % m
                    ids = [ring[a][i], ring[a][k], ring[b][k], ring[b][i]]
                    if disc:
                        def pr(r, q): w = radians(arc) * q / n; return ((rm + r * cos(w)) / (2 * rm if sw else 1), (rm + r * sin(w)) / (2 * rm if sw else 1))
                        uv = [pr(prof[a][0], i), pr(prof[a][0], i + 1), pr(prof[b][0], i + 1), pr(prof[b][0], i)]
                    else:
                        per = n / sym; q = i % per; w0, w1 = q / per, (q + 1) / per
                        L = max(ln[-1], 1e-3)
                        uv = [(ln[j], w0 * W), (ln[j], w1 * W), (ln[j + 1], w1 * W), (ln[j + 1], w0 * W)]
                        if sw: uv = [(x / L, y / W) for x, y in uv]
                    if ids[0] == ids[1]: ids, uv = [ids[0], ids[2], ids[3]], [((uv[0][0] + uv[1][0]) / 2, (uv[0][1] + uv[1][1]) / 2), uv[2], uv[3]]
                    elif ids[2] == ids[3]: ids, uv = ids[:3], [uv[0], uv[1], ((uv[2][0] + uv[3][0]) / 2, (uv[2][1] + uv[3][1]) / 2)]
                    if prof[a] != prof[b]: s.face([n0 + q for q in ids], uv, ch, mat, flat)
        s._share = None; return s

    def cyl(s, a, b, r, mat, n=12, r2=None, bev=0, caps='ab', dens=1.0, share=None, sw=False, sym=1, rot=None):
        """round bar from point a to point b"""
        a, b = np.asarray(a, float), np.asarray(b, float); L = float(np.linalg.norm(b - a)); r2 = r if r2 is None else r2; p = []
        if 'a' in caps: p.append((0, 0))
        p += [(r - bev, 0), (r, bev)] if bev and 'a' in caps else [(r, 0)]
        p += [(r2, L - bev), (r2 - bev, L)] if bev and 'b' in caps else [(r2, L)]
        if 'b' in caps: p.append((0, L))
        T = aim(b - a)
        if rot: T = T @ ry(rot)
        return s.lathe(a, p, mat, n, rot=T, dens=dens, share=share, sw=sw, sym=sym, cut=30)

    def ball(s, at, r, mat, n=12, m=8, dens=1.0, share=None, sw=False, rot=None, sym=1):
        r = np.asarray((r, r, r) if np.isscalar(r) else r, float)
        p = [(max(0, sin(pi * i / m)), -cos(pi * i / m)) for i in range(m + 1)]; p[0] = (0, -1); p[-1] = (0, 1)
        n0 = len(s.v); s.lathe((0, 0, 0), [(a * (r[0] + r[2]) / 2, b * r[1]) for a, b in p], mat, n, dens=dens, share=share, sw=sw, sym=sym, cut=400)
        k = np.array([r[0], 1, r[2]]) / ((r[0] + r[2]) / 2); k[1] = 1; R = I3 if rot is None else rot; a = np.asarray(at, float)
        for i in range(n0, len(s.v)): s.v[i] = tuple(a + R @ (np.asarray(s.v[i]) * k))
        return s

    def tube(s, pts, r, mat, n=6, closed=False, caps=True, dens=1.0, share=None, sw=False, vs=1.0, up=None, flatten=None, tilt=0):
        """round bar along points. r = number or one per point. flatten = (k, l): oval"""
        if share: s.share(share)
        p = [np.asarray(q, float) for q in pts]; N = len(p); v = []; u = None if up is None else np.asarray(up, float)
        rr = list(r) if isinstance(r, (list, tuple, np.ndarray)) else [r] * N; fx, fy = flatten or (1, 1)
        for i in range(N):
            a = p[i - 1] if (i or closed) else p[i]; b = p[(i + 1) % N] if (i < N - 1 or closed) else p[i]
            d1, d2 = p[i] - a, b - p[i]; d1 = unit(d1) if np.linalg.norm(d1) > 1e-9 else unit(d2); d2 = unit(d2) if np.linalg.norm(d2) > 1e-9 else d1
            t = unit(d1 + d2)
            if u is None: u = np.array([0, 1., 0]) if abs(t[1]) < .9 else np.array([1., 0, 0])
            x = unit(np.cross(t, u)); u = unit(np.cross(x, t)); k = 1 / max(.45, sqrt(max(0, 1 + d1 @ d2) / 2)); bend = d2 - d1; bend = unit(bend) if np.linalg.norm(bend) > 1e-6 else np.zeros(3)
            for j in range(n):
                w = 2 * pi * (j + .5) / n + tilt; o = (x * cos(w) * fx + u * sin(w) * fy) * rr[i]; o = o + bend * (o @ bend) * (k - 1); v.append(p[i] + o)
        n0 = s._pts(v, (0, 0, 0), None); ln = [0]
        for i in range(N if closed else N - 1): ln.append(ln[-1] + float(np.linalg.norm(p[(i + 1) % N] - p[i])) / vs)
        W = 2 * pi * max(rr) * (fx + fy) / 2; ch = s._swatch(mat) if sw else s.chart(ln[-1], W, mat, dens); L = ln[-1]
        for i in range(N if closed else N - 1):
            a, b = i * n, ((i + 1) % N) * n
            for j in range(n):
                k = (j + 1) % n; uv = [(ln[i], j / n * W), (ln[i + 1], j / n * W), (ln[i + 1], (j + 1) / n * W), (ln[i], (j + 1) / n * W)]
                if sw: uv = [(q / L, w / W) for q, w in uv]
                s.face([n0 + a + j, n0 + b + j, n0 + b + k, n0 + a + k], uv, ch, mat)
        if caps and not closed:
            for q, e in ((0, 0), (N - 1, 1)):
                ids = [n0 + q * n + j for j in range(n)]; ids = ids[::-1] if e else ids; d = 2 * rr[q] * max(fx, fy)
                if d < 1e-4: continue
                ch = s._swatch(mat) if sw else s.chart(d, d, mat, dens); uv = [(.5 + .5 * cos(2 * pi * j / n), .5 + .5 * sin(2 * pi * j / n)) for j in range(n)]
                s.face(ids, uv if sw else [(a * d, b * d) for a, b in uv], ch, mat)
        s._share = None; return s

    # ---- flat outlines
    def prism(s, poly, z0, z1, mat, bev=0.0, at=(0, 0, 0), rot=None, plane='xy', dens=1.0, side=1.0, share=None, sw=False, smat=None, ends='ab', turn=False, sides=True, soft=False):
        """flat outline pushed out from z0 to z1. plane xy: along z, xz: up, zy: along x. side = sharpness of the rim"""
        if share: s.share(share)
        P = np.asarray([tuple(q) for q in poly], float); P = P[::-1] if area2(P) < 0 else P
        T = {'xy': I3, 'xz': np.array([[1., 0, 0], [0, 0, 1], [0, -1, 0]]), 'zy': np.array([[0, 0, -1.], [0, 1, 0], [1, 0, 0]])}[plane]
        T = T if rot is None else rot @ T; lo = P.min(0); sz = np.maximum(P.max(0) - lo, 1e-4); n = len(P); I = inset(P, bev) if bev else P
        smat = smat or mat; a0 = s._pts([(*q, z0) for q in I], at, T); b0 = s._pts([(*q, z1) for q in I], at, T)
        ub = lambda q: (q[1] - lo[1], q[0] - lo[0]) if turn else (q[0] - lo[0], q[1] - lo[1])
        S_ = (sz[1], sz[0]) if turn else (sz[0], sz[1]); nm = lambda uv: [(x / S_[0], y / S_[1]) for x, y in uv] if sw else uv
        if 'a' in ends: s.face([a0 + i for i in range(n)][::-1], nm([ub(q) for q in I])[::-1], s._swatch(mat) if sw else s.chart(*S_, mat, dens), mat)
        if 'b' in ends: s.face([b0 + i for i in range(n)], nm([ub(q) for q in I]), s._swatch(mat) if sw else s.chart(*S_, mat, dens), mat)
        if sides:
            if bev: a1 = s._pts([(*q, z0 + bev) for q in P], at, T); b1 = s._pts([(*q, z1 - bev) for q in P], at, T)
            else: a1, b1 = a0, b0
            ln = [0]
            for i in range(n): ln.append(ln[-1] + float(np.linalg.norm(P[(i + 1) % n] - P[i])))
            D = z1 - z0; sm = smat; ch = s._swatch(sm) if sw else s.chart(ln[-1], D, sm, dens * side); q = (lambda a, b: (a / ln[-1], b / D)) if sw else (lambda a, b: (a, b))
            for i in range(n):
                k = (i + 1) % n; e = bev
                rows = [(a0, a1, 0, e), (a1, b1, e, D - e), (b1, b0, D - e, D)] if bev else [(a0, b0, 0, D)]
                for r0, r1, d0, d1 in rows: s.face([r0 + i, r0 + k, r1 + k, r1 + i], [q(ln[i], d0), q(ln[i + 1], d0), q(ln[i + 1], d1), q(ln[i], d1)], ch, sm)
        s._share = None; return s

    def poly(s, pts, mat, dens=1.0, share=None, sw=False, two=False, uvs=None, back=None, flat=False):
        """one flat face through points in space (against the clock seen from the front)"""
        if share: s.share(share)
        p = np.asarray([tuple(q) for q in pts], float); n = unit(np.cross(p[1] - p[0], p[2] - p[0])) if len(p) == 3 else unit(sum(np.cross(p[i] - p[0], p[(i + 1) % len(p)] - p[0]) for i in range(1, len(p) - 1)))
        x = unit(p[1] - p[0]); y = np.cross(n, x); q = np.stack([(p - p[0]) @ x, (p - p[0]) @ y], 1); q -= q.min(0); sz = np.maximum(q.max(0), 1e-4)
        n0 = s._pts(p, (0, 0, 0), None); ch = s._swatch(mat) if sw else s.chart(*sz, mat, dens); q = q / sz if sw else q
        s.face([n0 + i for i in range(len(p))], [tuple(a) for a in q], ch, mat, flat)
        if two or back:
            m = back or mat; n1 = s._pts(p, (0, 0, 0), None); c2 = ch if not back else (s._swatch(m) if sw else s.chart(*sz, m, dens))
            s.face([n1 + i for i in range(len(p))][::-1], [tuple(a) for a in q][::-1], c2, m, flat)
        s._share = None; return s

    def grid(s, fn, nu, nv, mat, two=False, dens=1.0, share=None, sw=False, back=None, nfn=None, thick=0, chart=None):
        """sheet: fn(u, v) gives the point, u and v from 0 to 1; seen from the side where u to v runs against the clock"""
        if share: s.share(share)
        p = np.array([[fn(i / nu, j / nv) for i in range(nu + 1)] for j in range(nv + 1)], float)
        U = np.linalg.norm(np.diff(p, axis=1), axis=2).sum(1).mean(); V = np.linalg.norm(np.diff(p, axis=0), axis=2).sum(0).mean(); U, V = max(U, 1e-3), max(V, 1e-3)
        n0 = s._pts(p.reshape(-1, 3), (0, 0, 0), None); w = nu + 1; ch = chart if chart is not None else s._swatch(mat) if sw else s.chart(U, V, mat, dens); a, b = (1, 1) if sw or chart is not None else (U, V); mat = s.atlas.c[chart]['mat'] if chart is not None else mat
        N = None if nfn is None else [[tuple(unit(nfn(i / nu, j / nv))) for i in range(nu + 1)] for j in range(nv + 1)]
        if thick:
            nn = np.zeros_like(p); du = np.gradient(p, axis=1); dv = np.gradient(p, axis=0); nn = np.cross(du, dv); nn /= np.maximum(np.linalg.norm(nn, axis=2, keepdims=True), 1e-9)
        n1 = s._pts((p - nn * thick if thick else p).reshape(-1, 3), (0, 0, 0), None) if two or back else 0; m2 = back or mat
        c2 = ch if not back else (s._swatch(m2) if sw else s.chart(U, V, m2, dens))
        for j in range(nv):
            for i in range(nu):
                q = [j * w + i, j * w + i + 1, (j + 1) * w + i + 1, (j + 1) * w + i]; uv = [(i / nu * a, j / nv * b), ((i + 1) / nu * a, j / nv * b), ((i + 1) / nu * a, (j + 1) / nv * b), (i / nu * a, (j + 1) / nv * b)]
                nr = None if N is None else [N[j][i], N[j][i + 1], N[j + 1][i + 1], N[j + 1][i]]
                s.face([n0 + k for k in q], uv, ch, mat, nr=nr)
                if two or back: o = (0, 3, 2, 1); s.face([n1 + q[k] for k in o], [uv[k] for k in o], c2, m2, nr=None if nr is None else [tuple(-np.asarray(nr[k])) for k in o])   # cut along the same diagonal as the front
        if thick:
            rim = [(j0 * w + i0) for j0, i0 in [(0, i) for i in range(nu)] + [(j, nu) for j in range(nv)] + [(nv, i) for i in range(nu, 0, -1)] + [(j, 0) for j in range(nv, 0, -1)]]
            c3 = s._swatch(mat)
            for k in range(len(rim)):
                a0, b0 = rim[k], rim[(k + 1) % len(rim)]; s.face([n0 + a0, n1 + a0, n1 + b0, n0 + b0], [(0, 0), (0, 1), (1, 1), (1, 0)], c3, mat)
        s._share = None; return s

    # ---- put shapes together
    def join(s, o, at=(0, 0, 0), rot=None, scale=1.0, mirror=False):
        """another finished shape at a place. mirror: left and right changed"""
        a = np.asarray(at, float); r = I3 if rot is None else rot; k = np.asarray((scale,) * 3 if np.isscalar(scale) else scale, float) * (np.array([-1, 1, 1]) if mirror else 1); n = len(s.v)
        s.v += [tuple(a + r @ (np.asarray(p) * k)) for p in o.v]; ki = 1 / k
        for f, uv, c, m, fl, nr in zip(o.f, o.uv, o.ch, o.mt, o.fl, o.nr):
            f = tuple(n + i for i in f); nr = None if nr is None else [tuple(unit(r @ (np.asarray(q) * ki))) for q in nr]
            if mirror: f, uv, nr = f[::-1], uv[::-1], None if nr is None else nr[::-1]
            s.f.append(f); s.uv.append(uv); s.ch.append(c); s.mt.append(m); s.fl.append(fl); s.nr.append(nr)
        return s

    def copy(s):
        o = Shape(s.atlas, s.name, s.w, s.crease); return o.join(s)

    def bend(s, fn):
        """moves every point: fn(p) -> p"""
        s.v = [tuple(fn(np.asarray(p))) for p in s.v]; return s

    def bounds(s):
        v = np.asarray(s.v); used = np.unique(np.concatenate([np.asarray(f) for f in s.f])); return v[used].min(0), v[used].max(0)

    # ---- triangles
    def tris(s, crease=None):
        """pos (n,3,3), nrm (n,3,3), chart uv (n,3,2), chart (n), material name list, polygon number"""
        v = np.asarray(s.v, float); T, U, F, NR = [], [], [], []
        for k, (f, uv) in enumerate(zip(s.f, s.uv)):
            if len(f) == 3: t = [(0, 1, 2)]
            elif len(f) == 4:
                q = v[list(f)]; n1 = np.cross(q[1] - q[0], q[2] - q[0]); n2 = np.cross(q[2] - q[0], q[3] - q[0])
                d02, d13 = np.linalg.norm(q[0] - q[2]), np.linalg.norm(q[1] - q[3])
                ok02 = n1 @ n2 >= -1e-12; n3 = np.cross(q[2] - q[1], q[3] - q[1]); n4 = np.cross(q[3] - q[1], q[0] - q[1]); ok13 = n3 @ n4 >= -1e-12
                t = [(0, 1, 2), (0, 2, 3)] if ok02 and (d02 <= d13 * 1.0001 or not ok13) else [(1, 2, 3), (1, 3, 0)]
            else: t = ears(v[list(f)])
            for a in t: T.append([f[i] for i in a]); U.append([uv[i] for i in a]); F.append(k); NR.append(None if s.nr[k] is None else [s.nr[k][i] for i in a])
        T = np.array(T, int).reshape(-1, 3); pos = v[T]; fn = np.cross(pos[:, 1] - pos[:, 0], pos[:, 2] - pos[:, 0]); ar = np.linalg.norm(fn, axis=1); keep = ar > 1e-11
        T, pos, fn, ar = T[keep], pos[keep], fn[keep], ar[keep]; U = np.array(U, float).reshape(-1, 3, 2)[keep]; F = np.array(F, int)[keep]; NR = [q for q, k in zip(NR, keep) if k]
        n = fn / ar[:, None]; nrm = corner_normals(pos, n, ar, crease or s.crease, np.array([s.fl[k] for k in F]))
        for i, q in enumerate(NR):
            if q is not None: nrm[i] = q
        return dict(ids=T, pos=pos, nrm=nrm, uv=U, chart=np.array([s.ch[k] for k in F], int), mat=[s.mt[k] for k in F], face=F, fn=n)

    def count(s): return sum(len(f) - 2 for f in s.f)


def corner_normals(pos, fn, ar, crease, flat=None):
    """soft over soft edges, hard over sharp ones; big faces weigh more, so bevels catch the light like on real things"""
    n = len(pos); span = max(float(np.ptp(pos.reshape(-1, 3), axis=0).max()), 1e-6)
    _, at = np.unique(np.round(pos.reshape(-1, 3) / span * 40000).astype(np.int64), axis=0, return_inverse=True); at = at.reshape(-1)
    order = np.argsort(at, kind='stable'); cut = np.nonzero(np.diff(at[order]))[0] + 1; out = np.zeros((n * 3, 3)); lim = cos(radians(crease))
    for g in np.split(order, cut):
        t = g // 3; u = fn[t]; w = ar[t]; m = (u @ u.T >= lim) * w[None]
        if flat is not None and flat[t].any(): m = np.where(flat[t][:, None] | flat[t][None], (u @ u.T > .9999) * w[None], m)
        out[g] = m @ u
    ln = np.linalg.norm(out, axis=1, keepdims=True); return np.where(ln > 1e-12, out / np.maximum(ln, 1e-12), np.repeat(fn, 3, 0)).reshape(n, 3, 3)


# ---------------------------------------------------------------- outlines with holes
def cut_holes(outer, holes):
    """one outline out of a rim and its holes (joined by thin bridges). outer against, holes with the clock"""
    P = [np.asarray(q, float) for q in (outer if area2(outer) > 0 else outer[::-1])]; H = [[np.asarray(q, float) for q in (h if area2(h) < 0 else h[::-1])] for h in holes]; H.sort(key=lambda h: -max(q[0] for q in h))
    def crosses(a, b, ring):
        c = np.asarray(ring); d = np.roll(c, -1, 0); r = b - a; s = d - c; k = r[0] * s[:, 1] - r[1] * s[:, 0]; k = np.where(np.abs(k) < 1e-12, 1e-12, k); q = c - a; t = (q[:, 0] * s[:, 1] - q[:, 1] * s[:, 0]) / k; u = (q[:, 0] * r[1] - q[:, 1] * r[0]) / k
        return bool(((t > 1e-6) & (t < 1 - 1e-6) & (u > 1e-6) & (u < 1 - 1e-6)).any())
    for n, h in enumerate(H):
        best = None
        for i, a in enumerate(h):
            for j, b in enumerate(P):
                d = np.linalg.norm(a - b)
                if best is not None and d >= best[0]: continue
                if crosses(a, b, P) or crosses(a, b, h) or any(crosses(a, b, o) for o in H[n + 1:]): continue
                best = (d, i, j)
        _, i, j = best; P = P[:j + 1] + h[i:] + h[:i + 1] + P[j:]
    return np.array(P)


def ears_fast(p):
    """like ears(), for long outlines"""
    p = np.asarray(p, float); left = list(range(len(p))); out = []
    cr = lambda a, b, c: (b[..., 0] - a[..., 0]) * (c[..., 1] - a[..., 1]) - (b[..., 1] - a[..., 1]) * (c[..., 0] - a[..., 0])
    while len(left) > 3:
        L = np.array(left); A, B, C = p[np.roll(L, 1)], p[L], p[np.roll(L, -1)]; ar = cr(A, B, C); e = np.maximum.reduce([np.linalg.norm(A - B, axis=1), np.linalg.norm(B - C, axis=1), np.linalg.norm(C - A, axis=1)]); sc = np.where(ar > 1e-12, ar / np.maximum(e, 1e-9) ** 2, -1); done = False
        for i in np.argsort(-sc):
            if sc[i] <= 0: break
            a, b, c = A[i], B[i], C[i]; q = p[L]; ins = (cr(a, b, q) > 1e-10) & (cr(b, c, q) > 1e-10) & (cr(c[None], a[None], q) > 1e-10)
            if ins.any(): continue
            n = len(left); out.append((left[i - 1], left[i], left[(i + 1) % n])); left.pop(i); done = True; break
        if not done:
            i = int(np.argmin(np.abs(ar))); left.pop(i)
    return out + [tuple(left)]


def plate(s, outer, holes, y, mat, up=True, dens=1.0):
    """flat sheet lying at height y with holes, seen from above (or below). points are (x, z)"""
    f = lambda o: [(q[0], -q[1]) for q in o]; P = cut_holes(f(outer), [f(h) for h in holes]) if holes else np.array(f(outer) if area2(f(outer)) > 0 else f(outer)[::-1]); lo = P.min(0); sz = P.max(0) - lo; ch = s.chart(*sz, mat, dens); n0 = s._pts([(q[0], y, -q[1]) for q in P], (0, 0, 0), None)
    for t in ears_fast(P): t = t if up else t[::-1]; s.face([n0 + i for i in t], [tuple(P[i] - lo) for i in t], ch, mat)
    return s


def pit(s, o, y1, y0, wall, floor, dens=1.0):
    """a cut-out in a sheet: walls look inwards, floor looks up. o = points (x, z)"""
    P = np.array([(q[0], -q[1]) for q in o]); P = P if area2(P) > 0 else P[::-1]; n = len(P); a = s._pts([(q[0], y1, -q[1]) for q in P], (0, 0, 0), None); b = s._pts([(q[0], y0, -q[1]) for q in P], (0, 0, 0), None); ln = [0]
    for i in range(n): ln.append(ln[-1] + float(np.linalg.norm(P[(i + 1) % n] - P[i])))
    ch = s.chart(ln[-1], y1 - y0, wall, dens); D = y1 - y0
    for i in range(n): k = (i + 1) % n; s.face([a + i, a + k, b + k, b + i], [(ln[i], D), (ln[i + 1], D), (ln[i + 1], 0), (ln[i], 0)], ch, wall)
    return plate(s, [(q[0], -q[1]) for q in P], [], y0, floor, dens=dens)


def soft(s, at, size, mat, n=6, p=4.0, fn=None, rot=None, dens=1.0, share=None, skip=''):
    """pillow: a cube blown up. p = 2 ball .. 10 hard box. fn(point -1..1, place) moves it"""
    if share: s.share(share)
    keep, k0 = s._share, s._k; R = I3 if rot is None else rot; z = np.asarray(size, float) / 2; a = np.asarray(at, float); m = n if not np.isscalar(n) else (n, n, n)
    for ax in range(3):
        for sg in (-1, 1):
            if 'xyz'[ax] in skip and sg < 0 or 'XYZ'[ax] in skip and sg > 0: continue
            u, v = [(2, 1), (0, 2), (0, 1)][ax] if sg > 0 else [(2, 1), (0, 2), (0, 1)][ax]
            flip = {0: sg > 0, 1: sg > 0, 2: sg < 0}[ax]
            def f(i, j):
                i = 1 - i if flip else i; q = np.zeros(3); q[ax] = sg; q[u] = math.tan((i * 2 - 1) * pi / 4); q[v] = math.tan((j * 2 - 1) * pi / 4); r = (np.abs(q) ** p).sum() ** (-1 / p); c = q * r; w = c * z
                if fn: w = np.asarray(fn(c, w), float)
                return a + R @ w
            s._share, s._k = keep, k0; s.grid(f, m[u], m[v], mat, dens=dens); k0 = s._k if keep else 0
            if keep: k0 += 0 if s._share else 1
    s._share = None; return s


def loft(s, rings, mat, caps='ab', dens=1.0, share=None, capmat=None, sw=False, sym=1, flat=False):
    """skin over closed outlines (same number of points, each running against the clock seen against the way of travel)"""
    if share: s.share(share)
    r = [np.asarray(q, float) for q in rings]; n = len(r[0]); w = [np.linalg.norm(np.diff(np.vstack([q, q[:1]]), axis=0), axis=1) for q in r]; W = max(float(q.sum()) for q in w); around = np.concatenate([[0], np.cumsum(np.max(w, 0) / np.max(w, 0).sum())]) * W; ln = [0]
    for a, b in zip(r, r[1:]): ln.append(ln[-1] + float(np.linalg.norm(b.mean(0) - a.mean(0))))
    n0 = s._pts(np.vstack(r), (0, 0, 0), None); L = max(ln[-1], 1e-4); ch = s._swatch(mat) if sw else s.chart(L, W, mat, dens); k_ = (1 / L, 1 / W) if sw else (1, 1)
    for i in range(len(r) - 1):
        for j in range(n):
            k = (j + 1) % n; a, b = n0 + i * n, n0 + (i + 1) * n; ids = [a + j, a + k, b + k, b + j]; uv = [(ln[i] * k_[0], around[j] * k_[1]), (ln[i] * k_[0], around[j + 1] * k_[1]), (ln[i + 1] * k_[0], around[j + 1] * k_[1]), (ln[i + 1] * k_[0], around[j] * k_[1])]; s.face(ids, uv, ch, mat, flat)
    for c, q, i in (('a', r[0], 0), ('b', r[-1], len(r) - 1)):
        if c not in caps: continue
        nn = unit(sum(np.cross(q[j] - q[0], q[(j + 1) % n] - q[0]) for j in range(1, n - 1))); x = unit(q[1] - q[0]); y = np.cross(nn, x); p = np.stack([(q - q[0]) @ x, (q - q[0]) @ y], 1); p -= p.min(0); sz = np.maximum(p.max(0), 1e-4); m = capmat or mat; ch = s._swatch(m) if sw else s.chart(*sz, m, dens); m0 = s._pts(q, (0, 0, 0), None); ids = list(range(n)); f = [(tuple(p[j] / (sz if sw else 1))) for j in ids]
        if c == 'a': s.face([m0 + j for j in ids[::-1]], f[::-1], ch, m)
        else: s.face([m0 + j for j in ids], f, ch, m)
    s._share = None; return s


def ring(pts, at=(0, 0, 0), rot=None):
    """outline (x, y) laid into space for loft: looks along +z of rot"""
    R = I3 if rot is None else rot; return np.array([R @ np.array([p[0], p[1], 0.]) for p in pts]) + np.asarray(at, float)


Shape.plate, Shape.pit, Shape.soft, Shape.loft = plate, pit, soft, loft
