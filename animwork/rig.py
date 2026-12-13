import numpy as np
from rigmath import *

parts, ATT = load_parts()
MAG_LOCAL = from_components(next(p for p in parts if p['n'] == 'Mag')['cf'])
ANCHOR = ATT['Anchor']
LEFTGRIP = pos(ATT['LeftGrip'])
BOLT_ATT = pos(ATT['Bolt'])
BOLT_SIZE = [0.06, 0.045, 0.05]
BOLT_LOCAL = cf(BOLT_ATT[0] + 0.012, BOLT_ATT[1], BOLT_ATT[2])
BOLT_TRAVEL = 0.17
MAG_PIVOT = pos(MAG_LOCAL) + np.array([0, 0.2, 0])

W, Dp = 0.495, 0.515
UP_LEN, LO_LEN, HAND_EXT = 1.7, 1.6, 0.16
ARM_SIZE = {'LUp': [W, UP_LEN, Dp], 'RUp': [W, UP_LEN, Dp], 'LLo': [W, LO_LEN + HAND_EXT, Dp], 'RLo': [W, LO_LEN + HAND_EXT, Dp]}

HIP = cf(0.42, -0.66, -0.95) @ angles(R(3), R(8), R(-2))
LEFT_REST = LEFTGRIP + np.array([0.063, -0.132, 0.335])
RIGHT_REST = np.array([0.0, 0.0, 0.0])


def gun_from_anchor(anchor_pose):
    return anchor_pose @ inv(ANCHOR)


def mag_world(gun, mag_off):
    piv = cf(*MAG_PIVOT)
    return gun @ piv @ mag_off @ inv(piv) @ MAG_LOCAL


def arm(S, Hp, pole, prefix):
    E, Hr = two_bone(S, Hp, UP_LEN, LO_LEN, pole)
    n = unit(np.cross(Hr - S, pole - S))
    up_dir = S - E
    lo_dir = E - Hr
    up = frame_from((S + E) / 2, up_dir, n)
    lo_c = (E + Hr - unit(lo_dir) * HAND_EXT) / 2
    lo = frame_from(lo_c, lo_dir, n)
    return {prefix + 'Up': up, prefix + 'Lo': lo}, E


def build(gun, mag_off=None, bolt=0.0, left=None, right=None, lsh=None, rsh=None, lpole=None, rpole=None, mag_world_override=None, hide_left=False):
    out = {'Gun': gun}
    if mag_world_override is not None:
        mw = mag_world_override
    else:
        mw = mag_world(gun, mag_off if mag_off is not None else np.eye(4))
    out['Mag'] = mw
    out['Bolt'] = gun @ cf(0, 0, bolt * BOLT_TRAVEL) @ BOLT_LOCAL
    rh = point(gun, RIGHT_REST) if right is None else right
    a, _ = arm(rsh, rh, rpole, 'R')
    out.update(a)
    if not hide_left:
        lh = point(gun, LEFT_REST) if left is None else left
        a, _ = arm(lsh, lh, lpole, 'L')
        out.update(a)
    return out


def flat(fr, i):
    d = {'i': i}
    for k, v in fr.items():
        d[k] = [float(x) for x in np.array(v).reshape(-1)]
    return d
