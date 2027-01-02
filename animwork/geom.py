import json, math
import numpy as np
from rig import *

def _load(mid):
    v, f = open(D + 'meshes/' + mid + '.txt').read().split('|')
    return np.array([tuple(map(float, s.split(','))) for s in v.split(';')])

def _fit(v, size):
    mn, mx = v.min(0), v.max(0)
    return (v - (mn + mx) / 2) / np.maximum(mx - mn, 1e-6) * np.array(size)

GUNV = []
for p in parts:
    if p['n'] == 'Mag':
        continue
    v = _load(p['id'])
    v = _fit(v, p['s']) if p['mp'] else v * np.array(p['sc']) + np.array(p.get('off', [0, 0, 0]))
    m = from_components(p['cf'])
    GUNV.append(v @ m[:3, :3].T + m[:3, 3])
GUNV = np.concatenate(GUNV)

FOV = 80
TY = math.tan(math.radians(FOV / 2))
TX = TY * 16 / 9
PX = np.array([480.0, 270.0])

def unproject(s, depth):
    return np.array([(s[0] - 0.5) * 2 * TX * depth, (0.5 - s[1]) * 2 * TY * depth, -depth])

def project(p):
    p = np.atleast_2d(p)
    d = -p[:, 2]
    return np.stack([0.5 + p[:, 0] / d / TX / 2, 0.5 - p[:, 1] / d / TY / 2], 1)

MZ = pos(ATT['Muzzle'])
AXB = MZ + np.array([0, 0, 0.6])

def top_point(g):
    w = GUNV @ g[:3, :3].T + g[:3, 3]
    s = project(w)
    s = s[(s[:, 0] > 0.02) & (s[:, 0] < 0.98)]
    i = np.argmin(s[:, 1])
    return s[i]

def axis_angle(g):
    a, b = project(np.stack([point(g, MZ), point(g, AXB)]))
    d = (b - a) * PX
    if d[1] < 0:
        d = -d
    return math.degrees(math.atan2(d[0], d[1]))

def rot_about(v, axis, ang):
    axis = unit(axis)
    return v * math.cos(ang) + np.cross(axis, v) * math.sin(ang) + axis * np.dot(axis, v) * (1 - math.cos(ang))

def orient(Pm, ang, phi, roll):
    s = project(Pm)[0]
    d = np.array([math.sin(math.radians(ang)), math.cos(math.radians(ang))]) / PX * 30
    r1 = unit(Pm)
    r2 = unit(unproject(s + d, 1.0))
    t2 = unit(r2 - r1 * np.dot(r2, r1))
    b = t2 * math.cos(math.radians(phi)) - r1 * math.sin(math.radians(phi))
    fw = -b
    u0 = unit(np.array([0, 1.0, 0]) - fw * fw[1])
    uw = rot_about(u0, fw, -math.radians(roll))
    rw = np.cross(uw, -fw)
    Rw = np.stack([rw, uw, -fw], 1)
    return Rw

def pose(mz_screen, depth, ang, phi, roll):
    Pm = unproject(mz_screen, depth)
    g = np.eye(4)
    g[:3, :3] = orient(Pm, ang, phi, roll)
    g[:3, 3] = Pm - g[:3, :3] @ MZ
    return g

def params_of(g):
    Pm = point(g, MZ)
    s = project(Pm)[0]
    depth = -Pm[2]
    fw = -g[:3, 2]
    b = -fw
    r1 = unit(Pm)
    perp = b - r1 * np.dot(b, r1)
    phi = math.degrees(math.atan2(-np.dot(b, r1), np.linalg.norm(perp)))
    ang = axis_angle(g)
    u0 = unit(np.array([0, 1.0, 0]) - fw * fw[1])
    uw = g[:3, 1]
    roll = -math.degrees(math.atan2(np.dot(np.cross(u0, uw), fw), np.dot(u0, uw)))
    return s, depth, ang, phi, roll

def solve(top_target, depth, ang_target, phi, roll):
    s = np.array(top_target, float)
    a = ang_target
    g = None
    for _ in range(6):
        g = pose(s, depth, a, phi, roll)
        s = s + (np.array(top_target) - top_point(g))
        a = a + (ang_target - axis_angle(g))
    return pose(s, depth, a, phi, roll)

IDLE = gun_from_anchor(HIP)
if __name__ == '__main__':
    p = params_of(IDLE)
    print('idle params', p, 'top', top_point(IDLE), 'axang', axis_angle(IDLE))
    g2 = pose(*p)
    print('roundtrip err', np.abs(g2 - IDLE).max())
