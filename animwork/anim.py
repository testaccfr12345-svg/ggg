import json, math, sys
import numpy as np
from scipy.interpolate import PchipInterpolator
from scipy.spatial.transform import Rotation as Rot
from rig import *

FOV = 80
ASPECT = 16 / 9
TY = math.tan(math.radians(FOV / 2))
TX = TY * ASPECT
A_L = pos(ANCHOR)
M_L = pos(ATT['Muzzle'])


def unproject(sx, sy, depth):
    return np.array([(sx - 0.5) * 2 * TX * depth, (0.5 - sy) * 2 * TY * depth, -depth])


def project(p):
    d = -p[2]
    return np.array([0.5 + p[0] / d / TX / 2, 0.5 - p[1] / d / TY / 2])


def rot_axis(v, axis, ang):
    return Rot.from_rotvec(unit(axis) * ang).apply(v)


def gun_screen(sA, sM, depth, roll):
    Aw = unproject(sA[0], sA[1], depth)
    L = np.linalg.norm(M_L - A_L)
    ray = unit(unproject(sM[0], sM[1], 1.0))
    b = -2 * np.dot(ray, Aw)
    c = np.dot(Aw, Aw) - L * L
    disc = max(b * b - 4 * c, 0)
    t = (-b + math.sqrt(disc)) / 2
    Mw = ray * t
    fw = unit(Mw - Aw)
    fl = unit(M_L - A_L)
    ul = np.array([0, 1.0, 0]) - fl * fl[1]
    ul = unit(ul)
    rl = np.cross(fl, ul)
    u0 = np.array([0, 1.0, 0]) - fw * fw[1]
    u0 = unit(u0)
    uw = rot_axis(u0, fw, -math.radians(roll))
    rw = np.cross(fw, uw)
    Rl = np.stack([rl, ul, fl], 1)
    Rw = np.stack([rw, uw, fw], 1)
    Rm = Rw @ Rl.T
    g = np.eye(4)
    g[:3, :3] = Rm
    g[:3, 3] = Aw - Rm @ A_L
    return g


IDLE_GUN = gun_from_anchor(HIP)
IDLE_ROT = Rot.from_matrix(IDLE_GUN[:3, :3])


def mat_to_vec(m):
    r = Rot.from_matrix(m[:3, :3]) * IDLE_ROT.inv()
    return np.concatenate([m[:3, 3], r.as_rotvec()])


def vec_to_mat(v):
    m = np.eye(4)
    m[:3, :3] = (Rot.from_rotvec(v[3:]) * IDLE_ROT).as_matrix()
    m[:3, 3] = v[:3]
    return m


def pchip_track(keys):
    fs = np.array([k[0] for k in keys], float)
    vs = np.stack([k[1] for k in keys])
    if len(fs) == 1:
        return lambda f: vs[0]
    ip = PchipInterpolator(fs, vs, axis=0, extrapolate=False)

    def ev(f):
        f = min(max(f, fs[0]), fs[-1])
        return ip(f)
    return ev


def ease(s, kind):
    s = min(max(s, 0.0), 1.0)
    if kind == 'lin':
        return s
    if kind == 'in':
        return s ** 3
    if kind == 'out':
        return 1 - (1 - s) ** 3
    if kind == 'in2':
        return s * s
    if kind == 'out2':
        return 1 - (1 - s) ** 2
    return s * s * (3 - 2 * s) if kind == 'smooth' else (4 * s ** 3 if s < 0.5 else 1 - (-2 * s + 2) ** 3 / 2)


def seg_track(keys):
    fs = [k[0] for k in keys]

    def ev(f):
        if f <= fs[0]:
            return keys[0][1], keys[0][1], 0.0
        for i in range(len(keys) - 1):
            if fs[i] <= f <= fs[i + 1]:
                s = (f - fs[i]) / max(fs[i + 1] - fs[i], 1e-9)
                return keys[i][1], keys[i + 1][1], ease(s, keys[i + 1][2] if len(keys[i + 1]) > 2 else 'io')
        return keys[-1][1], keys[-1][1], 1.0
    return ev


def mag_vec(m):
    return np.concatenate([m[:3, 3], Rot.from_matrix(m[:3, :3]).as_rotvec()])


def vec_mag(v):
    m = np.eye(4)
    m[:3, :3] = Rot.from_rotvec(v[3:]).as_matrix()
    m[:3, 3] = v[:3]
    return m


def target_world(spec, gun, magw, boltw):
    kind = spec[0]
    if kind == 'rest':
        return point(gun, LEFT_REST + np.array(spec[1] if len(spec) > 1 else [0, 0, 0]))
    if kind == 'gun':
        return point(gun, spec[1])
    if kind == 'mag':
        return point(magw, spec[1])
    if kind == 'bolt':
        return point(boltw, spec[1])
    if kind == 'cam':
        return np.array(spec[1], float)
    if kind == 'scr':
        return unproject(spec[1][0], spec[1][1], spec[1][2])
    raise ValueError(kind)


def make_anim(spec):
    gun_keys = []
    for k in spec['gun']:
        if k[1] == 'idle':
            m = IDLE_GUN
        elif k[1] == 'scr':
            m = gun_screen(k[2], k[3], k[4], k[5])
            if len(k) > 6:
                m = m @ inv(ANCHOR) @ k[6] @ ANCHOR if False else cf(*k[6]) @ m
        else:
            m = k[1]
        gun_keys.append((k[0], mat_to_vec(m)))
    gtr = pchip_track(gun_keys)
    mtr = pchip_track([(k[0], mag_vec(k[1])) for k in spec['mag']])
    btr = pchip_track([(k[0], np.array([k[1]])) for k in spec['bolt']])
    sh = {}
    for n in ['lsh', 'rsh', 'lpole', 'rpole']:
        sh[n] = pchip_track([(k[0], np.array(k[1], float)) for k in spec[n]])
    lt = seg_track(spec['left'])
    frames = []
    for f in range(spec['len'] + 1):
        gun = vec_to_mat(gtr(f))
        magoff = vec_mag(mtr(f))
        magw = mag_world(gun, magoff)
        bolt = float(btr(f)[0])
        boltw = gun @ cf(0, 0, bolt * BOLT_TRAVEL) @ BOLT_LOCAL
        a, b, s = lt(f)
        pa = target_world(a, gun, magw, boltw)
        pb = target_world(b, gun, magw, boltw)
        left = pa * (1 - s) + pb * s
        fr = build(gun, mag_off=magoff, bolt=bolt, left=left, lsh=sh['lsh'](f), rsh=sh['rsh'](f), lpole=sh['lpole'](f), rpole=sh['rpole'](f))
        frames.append(fr)
    return frames
