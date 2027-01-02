import json, math
import numpy as np

D = '/tmp/claude-0/s/616169558719/scratchpad/bl/'


def cf(x=0, y=0, z=0):
    m = np.eye(4)
    m[:3, 3] = [x, y, z]
    return m


def rx(a):
    c, s = math.cos(a), math.sin(a)
    m = np.eye(4)
    m[1, 1], m[1, 2], m[2, 1], m[2, 2] = c, -s, s, c
    return m


def ry(a):
    c, s = math.cos(a), math.sin(a)
    m = np.eye(4)
    m[0, 0], m[0, 2], m[2, 0], m[2, 2] = c, s, -s, c
    return m


def rz(a):
    c, s = math.cos(a), math.sin(a)
    m = np.eye(4)
    m[0, 0], m[0, 1], m[1, 0], m[1, 1] = c, -s, s, c
    return m


R = math.radians


def angles(a, b, c):
    return rx(a) @ ry(b) @ rz(c)


def P(x, y, z, ax, ay, az):
    return cf(x, y, z) @ ry(R(ay)) @ rx(R(ax)) @ rz(R(az))


def K(x=0, y=0, z=0, ax=0, ay=0, az=0):
    return cf(x, y, z) @ angles(R(ax), R(ay), R(az))


def from_components(t):
    m = np.eye(4)
    m[:3, 3] = t[0:3]
    m[0, :3] = t[3:6]
    m[1, :3] = t[6:9]
    m[2, :3] = t[9:12]
    return m


def inv(m):
    return np.linalg.inv(m)


def pos(m):
    return m[:3, 3].copy()


def point(m, v):
    return (m @ np.array([v[0], v[1], v[2], 1.0]))[:3]


def unit(v):
    return v / np.linalg.norm(v)


def frame_from(p, yaxis, zhint):
    y = unit(yaxis)
    z = zhint - y * np.dot(zhint, y)
    z = unit(z)
    x = np.cross(y, z)
    m = np.eye(4)
    m[:3, 0], m[:3, 1], m[:3, 2], m[:3, 3] = x, y, z, p
    return m


def quat_from_m(m):
    from scipy.spatial.transform import Rotation
    return Rotation.from_matrix(m[:3, :3])


def slerp_m(a, b, t):
    from scipy.spatial.transform import Rotation, Slerp
    r = Rotation.from_matrix(np.stack([a[:3, :3], b[:3, :3]]))
    s = Slerp([0, 1], r)
    out = np.eye(4)
    out[:3, :3] = s([t]).as_matrix()[0]
    out[:3, 3] = a[:3, 3] * (1 - t) + b[:3, 3] * t
    return out


def load_parts():
    parts = json.load(open(D + 'parts.json'))
    g = json.load(open(D + 'gun.json'))
    att = {k: from_components(v) for k, v in g['att'].items()}
    return parts, att


def two_bone(S, H, a, b, pole):
    d = H - S
    L = np.linalg.norm(d)
    L = min(L, a + b - 1e-4)
    L = max(L, abs(a - b) + 1e-4)
    u = unit(d)
    x = (a * a - b * b + L * L) / (2 * L)
    h = math.sqrt(max(a * a - x * x, 0))
    pv = pole - S
    pv = pv - u * np.dot(pv, u)
    pv = unit(pv)
    E = S + u * x + pv * h
    Hr = S + u * L
    return E, Hr
