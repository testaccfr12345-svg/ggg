import json, numpy as np, sys
from scipy.optimize import least_squares
from scipy.spatial.transform import Rotation as Rot
from geom import *
VW, VH = 640.0, 360.0
def proxy_points(g):
    idx = np.linspace(0, len(GUNV) - 1, 400).astype(int)
    P = GUNV[idx]
    s = project(P @ g[:3, :3].T + g[:3, 3])
    keep = (s[:, 0] > 0.05) & (s[:, 0] < 0.95) & (s[:, 1] > 0.05) & (s[:, 1] < 0.98)
    return P[keep]
def solve_frames(gref, W_by_frame, frames):
    P = proxy_points(gref)
    piv = P.mean(0)
    s0 = project(P @ gref[:3, :3].T + gref[:3, 3])
    px0 = np.stack([s0[:, 0] * VW, s0[:, 1] * VH, np.ones(len(s0))], 1)
    out = {}
    x = np.zeros(6)
    for n in frames:
        W = np.array(W_by_frame[n])
        tgt = (px0 @ W.T) / np.array([VW, VH])
        def L(x):
            return cf(*piv) @ cf(*x[:3]) @ np.vstack([np.hstack([Rot.from_rotvec(x[3:]).as_matrix(), np.zeros((3, 1))]), [0, 0, 0, 1]]) @ inv(cf(*piv))
        def res(x):
            g = gref @ L(x)
            s = project(P @ g[:3, :3].T + g[:3, 3])
            return ((s - tgt) * np.array([VW, VH])).ravel()
        x = least_squares(res, x + 1e-4).x
        r = res(x)
        out[n] = (x.tolist(), float(np.sqrt((r ** 2).mean())))
    return out, piv
if __name__ == '__main__':
    gref = np.load(sys.argv[1]); E = json.load(open(sys.argv[2])); a, b = int(sys.argv[3]), int(sys.argv[4])
    frames = [str(n) for n in range(a, b) if str(n) in E and E[str(n)][1] > 0.6]
    out, piv = solve_frames(gref, {k: E[k][0] for k in frames}, frames)
    json.dump({'piv': piv.tolist(), 'f': out}, open(sys.argv[5], 'w'))
    for n in frames:
        x, e = out[n]
        print('%4s pos %6.3f %6.3f %6.3f  rot %6.2f %6.2f %6.2f  err %.2f' % (n, *x[:3], *np.degrees(x[3:]), e))
