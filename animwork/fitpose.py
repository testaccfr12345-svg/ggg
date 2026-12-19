import numpy as np, json, sys
from scipy.optimize import least_squares
from scipy.spatial.transform import Rotation as Rot
from geom import *
MAGBOT = np.array([0, -0.36, -0.62])
LM = {'bolt': pos(ATT['Bolt'])+np.array([0.07,0,0]), 'mz': MZ, 'anchor': pos(ANCHOR), 'grip': np.zeros(3), 'magbot': MAGBOT, 'rs': np.array([-0.021, 0.35, -0.625])}
def g_of(p):
    g = np.eye(4); g[:3, :3] = Rot.from_rotvec(p[3:]).as_matrix(); g[:3, 3] = p[:3]; return g
def fit(targets, init, weights=None):
    keys = list(targets)
    def res(p):
        g = g_of(p); r = []
        for k in keys:
            s = project(point(g, LM[k]))[0]
            w = (weights or {}).get(k, 1.0)
            r += list((s - np.array(targets[k])) * PX / 100 * w)
        return r
    return least_squares(res, init).x
if __name__ == '__main__':
    tg = json.loads(sys.argv[1])
    idle = IDLE
    init = np.concatenate([idle[:3, 3], Rot.from_matrix(idle[:3, :3]).as_rotvec()])
    p = fit(tg, init)
    g = g_of(p)
    for k in LM: print(k, project(point(g, LM[k]))[0].round(3))
    np.save('vert.npy', g); print(g.round(3))
