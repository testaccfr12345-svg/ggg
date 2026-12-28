"""see.py: draws finished things without an engine, the way Roblox shows them (backs of faces are not drawn). Sun, sky, soft shadow, normal maps."""
import math, os, sys
import numpy as np
from atlas import OUT, WORK, F, lin, srgb, L3
import fast
from fast import njit, prange, hit
from PIL import Image, ImageDraw, ImageFont
from geo import rx, ry, rz, I3, Shape


@njit(cache=True, fastmath=True)
def _tex(D, off, w, h, u, v, k):
    """soft reading of 8 values, k = small copy number"""
    o = off; 
    for _ in range(k): o += w * h; w = max(1, w >> 1); h = max(1, h >> 1)
    x = (u - math.floor(u)) * w - .5; y = (1 - (v - math.floor(v))) * h - .5; X = int(math.floor(x)); Y = int(math.floor(y)); a = x - X; b = y - Y; x0 = X % w; x1 = (X + 1) % w; y0 = Y % h; y1 = (Y + 1) % h
    p, q, r, s = o + y0 * w + x0, o + y0 * w + x1, o + y1 * w + x0, o + y1 * w + x1; out = np.empty(9, F)
    for i in range(9): out[i] = (D[p, i] * (1 - a) + D[q, i] * a) * (1 - b) + (D[r, i] * (1 - a) + D[s, i] * a) * b
    return out


@njit(cache=True, parallel=True, fastmath=True)
def _draw(B, NR, UV, TG, TS, COL, DEN, D, OFF, SZ, LEV, eye, ax, ay, az, W, H, ss, sun, sunc, top, hor, gro, rays, dist, bg, out, dep, LP, LC, LR, dither):
    idx = B[7]; nl = len(LP)
    for y in prange(H):
        for x in range(W):
            cr = 0.; cg = 0.; cb = 0.; first = 1e9
            for s in range(ss * ss):
                px = ((x + ((s % ss) + .5) / ss) / W * 2 - 1); py = (1 - (y + ((s // ss) + .5) / ss) / H * 2)
                dx = az[0] + ax[0] * px + ay[0] * py; dy = az[1] + ax[1] * px + ay[1] * py; dz = az[2] + ax[2] * px + ay[2] * py; l = 1 / math.sqrt(dx * dx + dy * dy + dz * dz); dx *= l; dy *= l; dz *= l
                ox, oy, oz = eye[0], eye[1], eye[2]; go = 0.; thr = 1.; r_ = 0.; g_ = 0.; b_ = 0.
                for step_ in range(24):
                    j, t, u, v = hit(B, ox, oy, oz, dx, dy, dz, 1e4, False, False)
                    if j < 0:
                        if bg[3] > .5: r_ += thr * bg[0]; g_ += thr * bg[1]; b_ += thr * bg[2]
                        else: k = min(1., max(0., dy * 1.6 + .1)); r_ += thr * (hor[0] * (1 - k) + top[0] * k); g_ += thr * (hor[1] * (1 - k) + top[1] * k); b_ += thr * (hor[2] * (1 - k) + top[2] * k)
                        break
                    i = idx[j]; w = 1 - u - v; ox += dx * (t + 1e-4); oy += dy * (t + 1e-4); oz += dz * (t + 1e-4); go += t
                    gx, gy, gz = B[5][j][1] * B[6][j][2] - B[5][j][2] * B[6][j][1], B[5][j][2] * B[6][j][0] - B[5][j][0] * B[6][j][2], B[5][j][0] * B[6][j][1] - B[5][j][1] * B[6][j][0]
                    if gx * dx + gy * dy + gz * dz > 0: continue             # seen from behind: the engine shows nothing
                    nx = NR[i, 0, 0] * w + NR[i, 1, 0] * u + NR[i, 2, 0] * v; ny = NR[i, 0, 1] * w + NR[i, 1, 1] * u + NR[i, 2, 1] * v; nz = NR[i, 0, 2] * w + NR[i, 1, 2] * u + NR[i, 2, 2] * v; l = 1 / math.sqrt(nx * nx + ny * ny + nz * nz + 1e-20); nx *= l; ny *= l; nz *= l
                    ar, ag, ab = COL[i, 0], COL[i, 1], COL[i, 2]; ro = COL[i, 3]; me = 0.; em = COL[i, 4]; al = 1 - COL[i, 5]; ts = TS[i]
                    if ts >= 0:
                        U = UV[i, 0, 0] * w + UV[i, 1, 0] * u + UV[i, 2, 0] * v; V = UV[i, 0, 1] * w + UV[i, 1, 1] * u + UV[i, 2, 1] * v; foot = go * l_px(H, ay) * DEN[i] / ss / max(.25, abs(nx * dx + ny * dy + nz * dz)) ** .5
                        k = 0
                        while foot > 1.4 and k < abs(LEV[ts]) - 1: foot *= .5; k += 1
                        q = _tex(D, OFF[ts], SZ[ts, 0], SZ[ts, 1], U, V, k); al = q[3]
                        if al < .5: continue
                        al = 1.; ar *= q[0]; ag *= q[1]; ab *= q[2]; ro = q[7]; me = q[8]
                        tx, ty, tz = TG[i, 0], TG[i, 1], TG[i, 2]; dt = tx * nx + ty * ny + tz * nz; tx -= nx * dt; ty -= ny * dt; tz -= nz * dt; l = 1 / math.sqrt(tx * tx + ty * ty + tz * tz + 1e-20); tx *= l; ty *= l; tz *= l; h_ = TG[i, 3]; bx, by, bz = (ny * tz - nz * ty) * h_, (nz * tx - nx * tz) * h_, (nx * ty - ny * tx) * h_
                        a, b, c = q[4] * 2 - 1, q[5] * 2 - 1, max(.05, q[6] * 2 - 1); nx, ny, nz = tx * a + bx * b + nx * c, ty * a + by * b + ny * c, tz * a + bz * b + nz * c; l = 1 / math.sqrt(nx * nx + ny * ny + nz * nz + 1e-20); nx *= l; ny *= l; nz *= l
                    if first > 1e8: first = go
                    if em > 0: r_ += thr * ar * em; g_ += thr * ag * em; b_ += thr * ab * em; break
                    vx, vy, vz = -dx, -dy, -dz; nv = max(.05, nx * vx + ny * vy + nz * vz); lr = 0.; lg = 0.; lb = 0.; sr = 0.; sg = 0.; sb = 0.; a2 = max(.03, ro * ro); a2 = a2 * a2; f0r, f0g, f0b = .04 + (ar - .04) * me, .04 + (ag - .04) * me, .04 + (ab - .04) * me
                    for q_ in range(1 + nl):
                        if q_ == 0: lx, ly, lz = sun[0], sun[1], sun[2]; pr, pg, pb = sunc[0], sunc[1], sunc[2]; far = 1e4
                        else:
                            lx, ly, lz = LP[q_ - 1, 0] - ox, LP[q_ - 1, 1] - oy, LP[q_ - 1, 2] - oz; far = math.sqrt(lx * lx + ly * ly + lz * lz); 
                            if far > LR[q_ - 1]: continue
                            lx /= far; ly /= far; lz /= far; k_ = (1 - (far / LR[q_ - 1]) ** 2) ** 2; pr, pg, pb = LC[q_ - 1, 0] * k_, LC[q_ - 1, 1] * k_, LC[q_ - 1, 2] * k_
                        nd = nx * lx + ny * ly + nz * lz
                        if nd <= 0 or pr + pg + pb <= 0: continue
                        if shadow(B, idx, ox - dx * 2e-3 + nx * 3e-3, oy - dy * 2e-3 + ny * 3e-3, oz - dz * 2e-3 + nz * 3e-3, lx, ly, lz, far - .02, UV, TS, D, OFF, SZ, COL): continue
                        hx, hy, hz = lx + vx, ly + vy, lz + vz; l = 1 / math.sqrt(hx * hx + hy * hy + hz * hz + 1e-20); hx *= l; hy *= l; hz *= l; nh = max(0., nx * hx + ny * hy + nz * hz); vh = max(0., vx * hx + vy * hy + vz * hz); d_ = a2 / (math.pi * (nh * nh * (a2 - 1) + 1) ** 2); k_ = (ro + 1) ** 2 / 8; g__ = 1 / ((nd * (1 - k_) + k_) * (nv * (1 - k_) + k_) * 4); fr = (1 - vh) ** 5; sp = min(8., d_ * g__) * nd
                        lr += pr * nd; lg += pg * nd; lb += pb * nd; sr += pr * sp * (f0r + (1 - f0r) * fr); sg += pg * sp * (f0g + (1 - f0g) * fr); sb += pb * sp * (f0b + (1 - f0b) * fr)
                    # light of the sky, held back by things near by
                    s2 = 1. if nz >= 0 else -1.; a_ = -1 / (s2 + nz); b__ = nx * ny * a_; t1x, t1y, t1z = 1 + s2 * nx * nx * a_, s2 * b__, -s2 * nx; t2x, t2y, t2z = b__, s2 + ny * ny * a_, -ny; er = 0.; eg = 0.; eb = 0.; rn = ((x * 73 + y * 179 + s * 37) % 101) / 101.; rm = ((x * 31 + y * 57 + s * 11) % 89) / 89.
                    for k in range(rays):
                        e = (k + rn) / rays; w_ = 2 * math.pi * ((k * .618034 + rm) % 1.); r = math.sqrt(e); a, b, c = r * math.cos(w_), r * math.sin(w_), math.sqrt(max(0., 1 - e)); qx, qy, qz = t1x * a + t2x * b + nx * c, t1y * a + t2y * b + ny * c, t1z * a + t2z * b + nz * c
                        jj, tt, _, _ = hit(B, ox + nx * 4e-3, oy + ny * 4e-3, oz + nz * 4e-3, qx, qy, qz, dist, False); vis = 1. if jj < 0 else (.62 if TS[idx[jj]] >= 0 and LEV[TS[idx[jj]]] < 0 else .22 * tt / dist)
                        kk = min(1., max(0., qy * 1.2 + .25)); er += vis * (gro[0] * (1 - kk) + (hor[0] * .4 + top[0] * .6) * kk); eg += vis * (gro[1] * (1 - kk) + (hor[1] * .4 + top[1] * .6) * kk); eb += vis * (gro[2] * (1 - kk) + (hor[2] * .4 + top[2] * .6) * kk)
                    er /= rays; eg /= rays; eb /= rays
                    ry_ = 2 * (nx * vx + ny * vy + nz * vz) * ny - vy; kk = min(1., max(0., ry_ * 1.5 + .3)); fr = (1 - nv) ** 5; g2 = (1 - ro) ** 1.5; m_ = (er + eg + eb) / max(1e-4, (top[0] + top[1] + top[2]) * .8)
                    m_ = min(1., m_ * 1.2); rr, rg, rb = gro[0] * (1 - kk) + hor[0] * kk, gro[1] * (1 - kk) + hor[1] * kk, gro[2] * (1 - kk) + hor[2] * kk
                    k1 = g2 * m_ + .15 * me * m_; r_ += thr * (ar * (1 - me) * (lr + er) + sr + rr * k1 * (f0r + (1 - f0r) * fr)); g_ += thr * (ag * (1 - me) * (lg + eg) + sg + rg * k1 * (f0g + (1 - f0g) * fr)); b_ += thr * (ab * (1 - me) * (lb + eb) + sb + rb * k1 * (f0b + (1 - f0b) * fr))
                    if al < .99: 
                        # glass: a thin layer, the rest goes on
                        break
                    break
                cr += r_; cg += g_; cb += b_
            n_ = ss * ss; out[y, x, 0] = cr / n_; out[y, x, 1] = cg / n_; out[y, x, 2] = cb / n_; dep[y, x] = first


@njit(cache=True)
def l_px(H, ay): return 2 * math.sqrt(ay[0] ** 2 + ay[1] ** 2 + ay[2] ** 2) / H


@njit(cache=True, fastmath=True)
def shadow(B, idx, ox, oy, oz, dx, dy, dz, far, UV, TS, D, OFF, SZ, COL):
    for _ in range(12):
        j, t, u, v = hit(B, ox, oy, oz, dx, dy, dz, far, False)
        if j < 0: return False
        i = idx[j]; ts = TS[i]
        if ts < 0:
            if COL[i, 5] < .5 and COL[i, 4] <= 0: return True
        else:
            w = 1 - u - v; U = UV[i, 0, 0] * w + UV[i, 1, 0] * u + UV[i, 2, 0] * v; V = UV[i, 0, 1] * w + UV[i, 1, 1] * u + UV[i, 2, 1] * v
            W, H = SZ[ts, 0], SZ[ts, 1]; x = int((U - math.floor(U)) * W) % W; y = int((1 - (V - math.floor(V))) * H) % H
            if D[OFF[ts] + y * W + x, 3] > .5: return True
        ox += dx * (t + 1e-3); oy += dy * (t + 1e-3); oz += dz * (t + 1e-3); far -= t
    return False


_sets = {}


def load(name, folder=None):
    """picture set as light values with small copies"""
    k = (name, folder)
    if k not in _sets:
        d = folder or OUT + '/tex'; C = Image.open(f'{d}/T_{name}_C.png'); w, h = C.size; a = np.asarray(C.convert('RGBA'), F) / 255
        def g(q, m, dflt):
            f = f'{d}/T_{name}_{q}.png'
            if not os.path.exists(f): return np.broadcast_to(np.array(dflt, F), (h, w, len(dflt)))
            im = Image.open(f).convert(m); im = im.resize((w, h), Image.BICUBIC) if im.size != (w, h) else im; x = np.asarray(im, F) / 255; return x if x.ndim == 3 else x[..., None]
        x = np.concatenate([lin(a[..., :3]), a[..., 3:4], g('N', 'RGB', (.5, .5, 1.)), g('R', 'L', (.6,)), g('M', 'L', (0.,))], 2).astype(F); L = [x]
        while min(L[-1].shape[:2]) > 4: q = L[-1]; q = q[:q.shape[0] // 2 * 2, :q.shape[1] // 2 * 2]; L.append((q[::2, ::2] + q[1::2, ::2] + q[::2, 1::2] + q[1::2, 1::2]) / 4)
        _sets[k] = (np.concatenate([q.reshape(-1, 9) for q in L]), w, h, len(L) * (-1 if a[..., 3].min() < .5 else 1))
    return _sets[k]


class Scene:
    def __init__(s): s.t = []; s.sets = []; s.lamps = []

    def add(s, pos, nrm, uv, set_=None, color=(150, 150, 150), rough=.6, glow=0., clear=0., at=(0, 0, 0), rot=None, scale=1., folder=None, tint=None):
        R = I3 if rot is None else rot; p = np.asarray(pos) * scale @ R.T + np.asarray(at, float); n = np.asarray(nrm) @ R.T; uv = np.zeros((len(p), 3, 2)) if uv is None else np.asarray(uv)
        if set_ is not None:
            if (set_, folder) not in s.sets: s.sets.append((set_, folder))
            i = s.sets.index((set_, folder)); c = np.array([1, 1, 1.]) if tint is None else L3(tint)
        else: i = -1; c = L3(color)
        s.t.append((p, n, uv, np.full(len(p), i, np.int32), np.repeat(np.array([[*c, rough, glow, clear]], F), len(p), 0))); return s

    def shape(s, sh, **k):
        """a Shape in one plain colour"""
        t = sh.tris(); return s.add(t['pos'], t['nrm'], None, **k)

    def ground(s, y=0, color=(150, 140, 126), size=400, at=(0, 0)):
        z = size; x0, z0 = at; p = np.array([[[x0 - z, y, z0 + z], [x0 + z, y, z0 + z], [x0 + z, y, z0 - z]], [[x0 - z, y, z0 + z], [x0 + z, y, z0 - z], [x0 - z, y, z0 - z]]], float); return s.add(p, np.tile([0, 1., 0], (2, 3, 1)), None, color=color, rough=.9)

    def man(s, at=(0, 0, 0), yaw=0):
        """five studs of a man, six blocks"""
        R = ry(yaw)
        for c, z, col in (((0, 4.55, 0), (1.15, 1.0, 1.0), (196, 150, 118)), ((0, 3, 0), (2, 2, 1), (92, 96, 100)), ((-1.5, 3, 0), (1, 2, 1), (92, 96, 100)), ((1.5, 3, 0), (1, 2, 1), (92, 96, 100)), ((-.5, 1, 0), (1, 2, 1), (52, 58, 72)), ((.5, 1, 0), (1, 2, 1), (52, 58, 72))):
            q = Shape(_Dummy()); q.box(c, z, 'x', bev=.06); s.shape(q, color=col, rough=.8, at=at, rot=R)
        return s

    def render(s, path, W, H, eye, look, fov=40, ss=2, rays=6, dist=6, sun=(.45, .75, .5), sunc=(3.1, 2.8, 2.4), top=(.42, .58, .88), hor=(.72, .78, .84), gro=(.30, .26, .21), bg=None, expo=.62, up=(0, 1, 0)):
        p, n, uv, ts, col = [np.concatenate([q[i] for q in s.t]) for i in range(5)]; B = fast.bvh(p)
        d1, d2 = p[:, 1] - p[:, 0], p[:, 2] - p[:, 0]; u1, u2 = uv[:, 1] - uv[:, 0], uv[:, 2] - uv[:, 0]; det = u1[:, 0] * u2[:, 1] - u2[:, 0] * u1[:, 1]; dd = np.where(np.abs(det) < 1e-14, 1, det); T = (d1 * u2[:, 1:2] - d2 * u1[:, 1:2]) / dd[:, None]; T /= np.maximum(np.linalg.norm(T, axis=1, keepdims=True), 1e-12)
        ar = np.linalg.norm(np.cross(d1, d2), axis=1); D, off, sz, lev, o = [], [], [], [], 0
        for nm, fo in s.sets: a, w, h, l = load(nm, fo); D.append(a); off.append(o); sz.append((w, h)); lev.append(l); o += len(a)
        D = np.concatenate(D) if D else np.zeros((1, 9), F); off = np.array(off or [0], np.int64); sz = np.array(sz or [(1, 1)], np.int64); lev = np.array(lev or [1], np.int64); den = np.sqrt(np.abs(det) * np.where(ts >= 0, sz[np.maximum(ts, 0), 0] * sz[np.maximum(ts, 0), 1], 1) / np.maximum(ar, 1e-12)).astype(F)
        eye, look = np.asarray(eye, float), np.asarray(look, float); z = look - eye; z /= np.linalg.norm(z); x = np.cross(z, up); x /= np.linalg.norm(x); y = np.cross(x, z); k = math.tan(math.radians(fov) / 2); out = np.zeros((H, W, 3), F); dep = np.zeros((H, W), F); sun = np.asarray(sun, float); sun /= np.linalg.norm(sun); f3 = lambda a: np.asarray(a, np.float64)
        LP = np.array([l[0] for l in s.lamps], float).reshape(-1, 3); LC = np.array([l[1] for l in s.lamps], float).reshape(-1, 3); LR = np.array([l[2] for l in s.lamps], float)
        _draw(B, n.astype(F), uv.astype(F), np.concatenate([T, np.sign(det)[:, None]], 1).astype(F), ts, col, den, D, off, sz, lev, eye, x * k * W / H, y * k, z, W, H, ss, sun, f3(sunc), f3(top), f3(hor), f3(gro), rays, float(dist), f3([*(bg or (0, 0, 0)), 1. if bg else 0.]), out, dep, LP, LC, LR, 0)
        c = out * expo; c = c * (1 + c / 6.0) / (1 + c * .62); im = Image.fromarray((np.clip(srgb(np.clip(c, 0, 1)), 0, 1) * 255 + .5).astype(np.uint8))
        if path: im.save(path, quality=92)
        return im


class _Dummy:
    """a sheet that only counts, for shapes without a picture"""
    def __init__(s): s.shared = {}; s.n = 0
    def new_chart(s, *a): s.n += 1; return 0
    def swatch(s, *a): return 0


def frame(lo, hi, fov, aspect, yaw=28, pitch=16, pad=1.06):
    """camera that shows a box completely"""
    lo, hi = np.asarray(lo, float), np.asarray(hi, float); c = (lo + hi) / 2; d = ry(yaw) @ np.array([0, math.sin(math.radians(pitch)), math.cos(math.radians(pitch))]); f = -d; r = np.cross(f, [0, 1, 0]); r /= np.linalg.norm(r); u = np.cross(r, f); k = math.tan(math.radians(fov) / 2) / pad; best = 0
    for a in np.ndindex(2, 2, 2): q = np.where(a, hi, lo) - c; best = max(best, abs(q @ r) / (k * aspect) - q @ f, abs(q @ u) / k - q @ f)
    return c + d * best, c
