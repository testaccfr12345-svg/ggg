"""fast.py: the slow loops, made quick with numba: triangles into a picture, light and shadow rays, noise."""
import math, os
import numpy as np
os.environ.setdefault('NUMBA_NUM_THREADS', '2')
os.environ.setdefault('NUMBA_CACHE_DIR', os.environ.get('SQ_WORK', '/tmp/claude-0/s/397983799441/scratchpad/work_models/square') + '/cache/numba')
from numba import njit, prange

F = np.float32


# ---------------------------------------------------------------- rectangles into a square
@njit(cache=True)
def pack(w, h, size):
    """w, h sorted by the caller. returns x, y, turned; x = -1 when something does not fit"""
    n = len(w); X = np.full(n, -1); Y = np.zeros(n, np.int64); T = np.zeros(n, np.int64)
    sx = np.zeros(4096, np.int64); sy = np.zeros(4096, np.int64); sw = np.zeros(4096, np.int64); m = 1; sw[0] = size
    for i in range(n):
        best = 1 << 40; bk = -1; by = 0; bt = 0
        for t in range(2):
            W, H = (w[i], h[i]) if t == 0 else (h[i], w[i])
            for k in range(m):
                if sx[k] + W > size: break
                y = 0; left = W; q = k; waste = 0
                while left > 0:
                    if sy[q] > y: waste += (sy[q] - y) * (W - left); y = sy[q]
                    else: waste += (y - sy[q]) * min(left, sw[q])
                    left -= sw[q]; q += 1
                if y + H > size: continue
                s = (y + H) * 1000 + waste // 8
                if s < best: best = s; bk = k; by = y; bt = t
        if bk < 0: return X, Y, T
        W, H = (w[i], h[i]) if bt == 0 else (h[i], w[i]); x = sx[bk]; X[i] = x; Y[i] = by; T[i] = bt
        # put the new step into the skyline
        k = bk; end = x + W; last = k
        while last < m and sx[last] + sw[last] <= end: last += 1
        rest = 0
        if last < m and sx[last] < end: rest = sx[last] + sw[last] - end; ry = sy[last]; last += 1
        add = 2 if rest > 0 else 1; shift = add - (last - k)
        if shift > 0:
            for q in range(m - 1, last - 1, -1): sx[q + shift] = sx[q]; sy[q + shift] = sy[q]; sw[q + shift] = sw[q]
        elif shift < 0:
            for q in range(last, m): sx[q + shift] = sx[q]; sy[q + shift] = sy[q]; sw[q + shift] = sw[q]
        m += shift; sx[k] = x; sy[k] = by + H; sw[k] = W
        if rest > 0: sx[k + 1] = end; sy[k + 1] = ry; sw[k + 1] = rest
        q = 0
        while q < m - 1:
            if sy[q] == sy[q + 1]:
                sw[q] += sw[q + 1]
                for z in range(q + 1, m - 1): sx[z] = sx[z + 1]; sy[z] = sy[z + 1]; sw[z] = sw[z + 1]
                m -= 1
            else: q += 1
    return X, Y, T


# ---------------------------------------------------------------- faces into the picture sheet
@njit(cache=True)
def raster(px, pos, nrm, loc, chart, mat, unit, face, es, ee, e0, e1, ek, P, N, Q, CH, MT, UN, EX, CV):
    """px (n,3,2) pixel places, loc (n,3,2) chart coordinates. es, ee: edges of a face e0 -> e1 with ek 1 = sticks out, -1 = goes in"""
    h, w = CH.shape
    for i in range(len(px)):
        a, b, c = px[i]; x0 = max(0, int(math.floor(min(a[0], b[0], c[0]) - .5))); x1 = min(w - 1, int(math.ceil(max(a[0], b[0], c[0])))); y0 = max(0, int(math.floor(min(a[1], b[1], c[1]) - .5))); y1 = min(h - 1, int(math.ceil(max(a[1], b[1], c[1]))))
        d = (b[0] - a[0]) * (c[1] - a[1]) - (b[1] - a[1]) * (c[0] - a[0])
        if abs(d) < 1e-9: continue
        for y in range(y0, y1 + 1):
            for x in range(x0, x1 + 1):
                if CH[y, x] >= 0: continue
                fx, fy = x + .5, y + .5
                u = ((b[0] - fx) * (c[1] - fy) - (b[1] - fy) * (c[0] - fx)) / d; v = ((c[0] - fx) * (a[1] - fy) - (c[1] - fy) * (a[0] - fx)) / d; t = 1 - u - v
                if u < -1e-4 or v < -1e-4 or t < -1e-4: continue
                CH[y, x] = chart[i]; MT[y, x] = mat[i]; UN[y, x] = unit[i]; f = face[i]
                for k in range(3): P[y, x, k] = pos[i, 0, k] * u + pos[i, 1, k] * v + pos[i, 2, k] * t; N[y, x, k] = nrm[i, 0, k] * u + nrm[i, 1, k] * v + nrm[i, 2, k] * t
                for k in range(2): Q[y, x, k] = loc[i, 0, k] * u + loc[i, 1, k] * v + loc[i, 2, k] * t
                bx, bc = 9., 9.
                for e in range(es[f], ee[f]):
                    if ek[e] == 0: continue
                    s = 0.; L = 0.
                    for k in range(3): z = e1[e, k] - e0[e, k]; L += z * z; s += (P[y, x, k] - e0[e, k]) * z
                    s = min(1., max(0., s / max(L, 1e-12))); r = 0.
                    for k in range(3): z = e0[e, k] + (e1[e, k] - e0[e, k]) * s - P[y, x, k]; r += z * z
                    r = math.sqrt(r)
                    if ek[e] > 0: bx = min(bx, r)
                    else: bc = min(bc, r)
                EX[y, x] = bx; CV[y, x] = bc


# ---------------------------------------------------------------- rays
@njit(cache=True)
def _build(lo, hi, cen, idx, leaf):
    n = len(idx); cap = 2 * n + 8
    blo = np.zeros((cap, 3), F); bhi = np.zeros((cap, 3), F); L = np.zeros(cap, np.int32); C = np.zeros(cap, np.int32); st = np.zeros((256, 3), np.int64); sp = 1; st[0, 0] = 0; st[0, 1] = n; st[0, 2] = 0; used = 1
    while sp > 0:
        sp -= 1; a, b, nd = st[sp]
        for k in range(3):
            q0 = 1e30; q1 = -1e30; 
            for i in range(a, b): q0 = min(q0, lo[idx[i], k]); q1 = max(q1, hi[idx[i], k])
            blo[nd, k] = q0; bhi[nd, k] = q1
        if b - a <= leaf: L[nd] = a; C[nd] = b - a; continue
        m0 = np.zeros(3); ax = 0; bestw = -1.
        for k in range(3):
            q0 = 1e30; q1 = -1e30
            for i in range(a, b): q0 = min(q0, cen[idx[i], k]); q1 = max(q1, cen[idx[i], k])
            if q1 - q0 > bestw: bestw = q1 - q0; ax = k
        part = idx[a:b]; o = np.argsort(cen[part, ax]); idx[a:b] = part[o]; mid = (a + b) // 2
        L[nd] = used; C[nd] = 0; l = used; used += 2
        st[sp, 0] = a; st[sp, 1] = mid; st[sp, 2] = l; sp += 1; st[sp, 0] = mid; st[sp, 1] = b; st[sp, 2] = l + 1; sp += 1
    return blo[:used], bhi[:used], L[:used], C[:used]


def bvh(pos, leaf=4):
    """pos (n,3,3)"""
    p = np.asarray(pos, F); lo = p.min(1); hi = p.max(1); idx = np.arange(len(p)); blo, bhi, L, C = _build(lo, hi, (lo + hi) / 2, idx, leaf); q = p[idx]
    return blo, bhi, L, C, q[:, 0].copy(), (q[:, 1] - q[:, 0]).copy(), (q[:, 2] - q[:, 0]).copy(), idx.astype(np.int32)


@njit(cache=True, fastmath=True)
def hit(B, ox, oy, oz, dx, dy, dz, tmax, any_, two=True):
    """nearest triangle (number, distance, u, v), number -1 = nothing"""
    blo, bhi, L, C, A, E1, E2, idx = B; ix = 1 / dx if abs(dx) > 1e-9 else 1e9; iy = 1 / dy if abs(dy) > 1e-9 else 1e9; iz = 1 / dz if abs(dz) > 1e-9 else 1e9
    st = np.empty(64, np.int32); sp = 1; st[0] = 0; best = -1; bu = 0.; bv = 0.
    while sp > 0:
        sp -= 1; n = st[sp]
        t0 = (blo[n, 0] - ox) * ix; t1 = (bhi[n, 0] - ox) * ix; lo = min(t0, t1); hi = max(t0, t1)
        t0 = (blo[n, 1] - oy) * iy; t1 = (bhi[n, 1] - oy) * iy; lo = max(lo, min(t0, t1)); hi = min(hi, max(t0, t1))
        t0 = (blo[n, 2] - oz) * iz; t1 = (bhi[n, 2] - oz) * iz; lo = max(lo, min(t0, t1)); hi = min(hi, max(t0, t1))
        if hi < max(lo, 0.) or lo > tmax: continue
        if C[n] == 0: st[sp] = L[n]; st[sp + 1] = L[n] + 1; sp += 2; continue
        for i in range(L[n], L[n] + C[n]):
            px = dy * E2[i, 2] - dz * E2[i, 1]; py = dz * E2[i, 0] - dx * E2[i, 2]; pz = dx * E2[i, 1] - dy * E2[i, 0]; det = E1[i, 0] * px + E1[i, 1] * py + E1[i, 2] * pz
            if abs(det) < 1e-12 or (not two and det < 0): continue
            q = 1 / det; tx = ox - A[i, 0]; ty = oy - A[i, 1]; tz = oz - A[i, 2]; u = (tx * px + ty * py + tz * pz) * q
            if u < 0 or u > 1: continue
            qx = ty * E1[i, 2] - tz * E1[i, 1]; qy = tz * E1[i, 0] - tx * E1[i, 2]; qz = tx * E1[i, 1] - ty * E1[i, 0]; v = (dx * qx + dy * qy + dz * qz) * q
            if v < 0 or u + v > 1: continue
            t = (E2[i, 0] * qx + E2[i, 1] * qy + E2[i, 2] * qz) * q
            if t > 1e-5 and t < tmax:
                tmax = t; best = i; bu = u; bv = v
                if any_: return best, t, u, v
    return best, tmax, bu, bv


@njit(cache=True, parallel=True, fastmath=True)
def ao(B, p, n, rays, dist, floor, seed):
    """how open a place is: 1 = free, 0 = closed. floor = height of the ground or -1e9"""
    out = np.ones(len(p), F)
    for i in prange(len(p)):
        nx, ny, nz = n[i]; s = 1. if nz >= 0 else -1.; a = -1 / (s + nz); b = nx * ny * a; tx, ty, tz = 1 + s * nx * nx * a, s * b, -s * nx; ux, uy, uz = b, s + ny * ny * a, -ny
        ox, oy, oz = p[i, 0] + nx * .012, p[i, 1] + ny * .012, p[i, 2] + nz * .012; got = 0.; r0 = ((i * 7919 + seed) % 1024) / 1024.; r1 = ((i * 104729 + seed) % 977) / 977.
        for k in range(rays):
            e = ((k + .5) / rays + r0 / rays) % 1.; w = 2 * math.pi * ((k * .61803398875 + r1) % 1.); r = math.sqrt(e); x, y, z = r * math.cos(w), r * math.sin(w), math.sqrt(max(0., 1 - e))
            dx, dy, dz = tx * x + ux * y + nx * z, ty * x + uy * y + ny * z, tz * x + uz * y + nz * z
            j, t, _, _ = hit(B, ox, oy, oz, dx, dy, dz, dist, False)
            if floor > -1e8 and dy < -1e-4:
                tf = (floor - oy) / dy
                if tf > 0 and tf < t: t = tf; j = 0
            if j >= 0 and t < dist: got += 1 - (t / dist) ** 1.5 * .8 - .2 * (t / dist)
        out[i] = 1 - got / rays
    return out


# ---------------------------------------------------------------- noise
@njit(cache=True, fastmath=True)
def _h(x, y, z, s):
    n = (x * 374761393 + y * 668265263 + z * 2147483647 + s * 1274126177) & 0xffffffff
    n = ((n ^ (n >> 13)) * 1274126177) & 0xffffffff; n = ((n ^ (n >> 16)) * 2246822519) & 0xffffffff; return n ^ (n >> 13)


@njit(cache=True, fastmath=True)
def _g(h, x, y, z):
    h = h & 15; u = x if h < 8 else y; v = y if h < 4 else (x if h == 12 or h == 14 else z); return (u if (h & 1) == 0 else -u) + (v if (h & 2) == 0 else -v)


@njit(cache=True, parallel=True, fastmath=True)
def fbm(p, fx, fy, fz, oct_, seed):
    """soft noise, about 0..1, middle .5"""
    out = np.empty(len(p), F)
    for i in prange(len(p)):
        s = 0.; a = 1.; tot = 0.; x, y, z = p[i, 0] * fx + 100.3, p[i, 1] * fy + 100.7, p[i, 2] * fz + 100.1
        for o in range(oct_):
            X, Y, Z = int(math.floor(x)), int(math.floor(y)), int(math.floor(z)); u, v, w = x - X, y - Y, z - Z; fu, fv, fw = u * u * u * (u * (u * 6 - 15) + 10), v * v * v * (v * (v * 6 - 15) + 10), w * w * w * (w * (w * 6 - 15) + 10); q = seed + o * 17
            c00 = _g(_h(X, Y, Z, q), u, v, w) * (1 - fu) + _g(_h(X + 1, Y, Z, q), u - 1, v, w) * fu; c10 = _g(_h(X, Y + 1, Z, q), u, v - 1, w) * (1 - fu) + _g(_h(X + 1, Y + 1, Z, q), u - 1, v - 1, w) * fu
            c01 = _g(_h(X, Y, Z + 1, q), u, v, w - 1) * (1 - fu) + _g(_h(X + 1, Y, Z + 1, q), u - 1, v, w - 1) * fu; c11 = _g(_h(X, Y + 1, Z + 1, q), u, v - 1, w - 1) * (1 - fu) + _g(_h(X + 1, Y + 1, Z + 1, q), u - 1, v - 1, w - 1) * fu
            s += a * ((c00 * (1 - fv) + c10 * fv) * (1 - fw) + (c01 * (1 - fv) + c11 * fv) * fw); tot += a; a *= .5; x *= 2.03; y *= 2.03; z *= 2.03
        out[i] = min(1., max(0., .5 + s / tot * .72))
    return out


@njit(cache=True, parallel=True, fastmath=True)
def cells(p, f, seed):
    """distance to the next random point (in cells) and a number 0..1 for that point"""
    d = np.empty(len(p), F); c = np.empty(len(p), F)
    for i in prange(len(p)):
        x, y, z = p[i, 0] * f + 50, p[i, 1] * f + 50, p[i, 2] * f + 50; X, Y, Z = int(math.floor(x)), int(math.floor(y)), int(math.floor(z)); b = 9.; w = 0.
        for a in range(-1, 2):
            for e in range(-1, 2):
                for g in range(-1, 2):
                    h = _h(X + a, Y + e, Z + g, seed); q = (X + a + (h & 1023) / 1023. - x) ** 2 + (Y + e + ((h >> 10) & 1023) / 1023. - y) ** 2 + (Z + g + ((h >> 20) & 1023) / 1023. - z) ** 2
                    if q < b: b = q; w = (h % 9973) / 9973.
        d[i] = math.sqrt(b); c[i] = w
    return d, c


@njit(cache=True, parallel=True, fastmath=True)
def seams(p, f, seed):
    """0 on the line between two random cells, bigger inside: cracks, dry earth, burnt wood"""
    d = np.empty(len(p), F)
    for i in prange(len(p)):
        x, y, z = p[i, 0] * f + 50, p[i, 1] * f + 50, p[i, 2] * f + 50; X, Y, Z = int(math.floor(x)), int(math.floor(y)), int(math.floor(z)); b = 9.; c = 9.
        for a in range(-1, 2):
            for e in range(-1, 2):
                for g in range(-1, 2):
                    h = _h(X + a, Y + e, Z + g, seed); q = (X + a + (h & 1023) / 1023. - x) ** 2 + (Y + e + ((h >> 10) & 1023) / 1023. - y) ** 2 + (Z + g + ((h >> 20) & 1023) / 1023. - z) ** 2
                    if q < b: c = b; b = q
                    elif q < c: c = q
        d[i] = math.sqrt(c) - math.sqrt(b)
    return d


@njit(cache=True, parallel=True, fastmath=True)
def sample(im, u, v, wrap):
    """soft reading of a picture (h,w,c) at u, v (0..1, v down)"""
    h, w, c = im.shape; out = np.empty((len(u), c), F)
    for i in prange(len(u)):
        x, y = u[i] * w - .5, v[i] * h - .5; X, Y = int(math.floor(x)), int(math.floor(y)); a, b = x - X, y - Y
        if wrap: x0, x1, y0, y1 = X % w, (X + 1) % w, Y % h, (Y + 1) % h
        else: x0, x1, y0, y1 = min(w - 1, max(0, X)), min(w - 1, max(0, X + 1)), min(h - 1, max(0, Y)), min(h - 1, max(0, Y + 1))
        for k in range(c): out[i, k] = (im[y0, x0, k] * (1 - a) + im[y0, x1, k] * a) * (1 - b) + (im[y1, x0, k] * (1 - a) + im[y1, x1, k] * a) * b
    return out


@njit(cache=True)
def slopes(H, CH, sx, sy):
    """height (studs) -> slope along picture x and y inside of each chart"""
    h, w = H.shape; X = np.zeros((h, w), F); Y = np.zeros((h, w), F)
    for y in range(h):
        for x in range(w):
            c = CH[y, x]
            if c < 0: continue
            a = H[y, x]; l = H[y, x - 1] if x > 0 and CH[y, x - 1] == c else a; r = H[y, x + 1] if x < w - 1 and CH[y, x + 1] == c else a; u = H[y - 1, x] if y > 0 and CH[y - 1, x] == c else a; d = H[y + 1, x] if y < h - 1 and CH[y + 1, x] == c else a
            X[y, x] = (r - l) * .5 * sx[c]; Y[y, x] = (d - u) * .5 * sy[c]
    return X, Y
