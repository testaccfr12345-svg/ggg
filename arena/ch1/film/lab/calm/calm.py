"""calm.py LOG [OUT.lua]: the movement of the opening film, calm. Owner, 30 Dec 2026: "the avatars jiggle like theyre bugged".
Why they did: BodyFit pushed the arms out of the chest again in every picture, with no memory. An arm that touches the chest hopped between two ways out, up to 35 pixels, 30 times a second.
Here every shot is solved as a whole: both arms, all pictures at once. An arm keeps out of the chest, the head, the legs and the other arm, stays as near to the recording as it can, and never changes its speed suddenly.
Out comes CutData4: 60 pictures a second, 1/1024 stud. Film plays it as it is: no BodyFit, no ShotFix.after.
take.lua -> log.txt -> calm.py -> src/shared/CutData4.lua. After any change of the acting (CutData, CutData2, CutData3, ShotFix, Payback): both again."""
import sys, os, math, base64, itertools; sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import numpy as np, scipy.sparse as sp
from scipy.sparse.linalg import spsolve
from scipy.ndimage import gaussian_filter1d
from scipy.spatial.transform import Rotation as R
from load import load
LIVE = {('ARR', 'vargo'), ('ARR', 'driver'), ('ARR', 'hat'), ('GO', 'vargo'), ('GO', 'driver'), ('GO', 'hat'), ('OUT', 'driver'), ('S15', 'driver')} # they sit in the car and ride with it: the game works them out itself
HANG = {('S06', 'heavy'), ('S12', 'heavy'), ('S15', 'heavy')} # his recorded arms reach through his own head: they hang and swing against the legs
BIG = {'heavy': 1.12}
SOFT = 3.0 # pictures (1/60 s) of the smoothing
def quats(r): # no sign flips
    q = R.from_rotvec(r).as_quat()
    for i in range(1, len(q)):
        if q[i] @ q[i - 1] < 0: q[i] = -q[i]
    return q
def wide(x, n): # the line goes on at both ends as it came
    n = min(n, len(x) - 1); return np.concatenate([2 * x[0] - x[n:0:-1], x, 2 * x[-1] - x[-2:-n - 2:-1]]), n
def soft(x, s=SOFT):
    if len(x) < 4: return x
    y, n = wide(x, 24); return gaussian_filter1d(y, s, axis=0, mode='nearest')[n:n + len(x)]
def softq(q, s=SOFT): y = soft(q, s); return y / np.linalg.norm(y, axis=1, keepdims=True)
def mend(p, q, far=.16): # a real jump of the recording: these pictures are drawn new, from before it to after it
    r = R.from_quat(q); t = [p + r.apply(c) for c in ([.5, -1, .5], [-.5, 1, -.5])]; a = np.max([np.linalg.norm(np.diff(x, 2, axis=0), axis=1) for x in t], axis=0); bad = np.where(a > far)[0] + 1
    if not len(bad): return p, q, 0
    m = np.zeros(len(p), bool)
    for b in bad: m[max(1, b - 9):b + 10] = True
    m[0] = m[-1] = False; ok = np.where(~m)[0]; k = np.arange(len(p)); from scipy.interpolate import PchipInterpolator as I
    q = I(ok, q[ok])(k); return I(ok, p[ok])(k), q / np.linalg.norm(q, axis=1, keepdims=True), len(bad)
# ---- two boxes: how deep one is in the other, for many pictures at once
def deep(pa, ra, ha, pb, rb, hb): # ra, rb = n x 3 x 3 (columns = axes)
    d = pa - pb; ax = [ra[:, :, i] for i in range(3)]; bx = [rb[:, :, i] for i in range(3)]; best = np.full(len(d), 9.)
    for v, worth in [(b, 1) for b in bx] + [(a, 1.05) for a in ax] + [(np.cross(a, b), 1.1) for a in ax for b in bx]:
        m = np.linalg.norm(v, axis=1); ok = m > .08; u = v / np.where(ok, m, 1)[:, None]
        x = sum(np.abs((ax[i] * u).sum(1)) * ha[i] + np.abs((bx[i] * u).sum(1)) * hb[i] for i in range(3)) - np.abs((d * u).sum(1)); best = np.where(ok, np.minimum(best, x * worth), best)
    return best
ARM, CHEST, SKULL, LEG = (.5, 1, .5), (1.0, 1.0, .53), (.53, .50, .53), (.48, .97, .48)
def arms(pR, qR, pL, qL, pH, qH, legs, name): # everything seen from the chest, size 1
    n = len(pR); I3 = np.tile(np.eye(3), (n, 1, 1)); O = np.zeros((n, 3)); H = R.from_quat(qH).as_matrix(); base = [(pR, R.from_quat(qR), np.array([1.5, .5, 0])), (pL, R.from_quat(qL), np.array([-1.5, .5, 0]))]
    def place(x): # x: n x 12 = turn and slide of the right, then of the left arm
        out = []
        for i, (p, r, s) in enumerate(base): w = R.from_rotvec(x[:, 6 * i:6 * i + 3]); out.append((s + w.apply(p - s) + x[:, 6 * i + 3:6 * i + 6], w * r))
        return out
    pairs = [(0, 'chest'), (1, 'chest'), (0, 'head'), (1, 'head'), (0, 1)] + [(i, ('leg', j)) for i in (0, 1) for j in (0, 1)]
    lm = [(p, R.from_quat(q).as_matrix()) for p, q in legs]
    def hits(x):
        A = place(x); M = [a[1].as_matrix() for a in A]; out = []
        for i, o in pairs:
            if o == 'chest': d = deep(A[i][0], M[i], ARM, O, I3, CHEST) + .012
            elif o == 'head': d = deep(A[i][0], M[i], ARM, pH, H, SKULL) + .01
            elif o == 1: d = deep(A[0][0], M[0], ARM, A[1][0], M[1], ARM) + .01
            else: d = .6 * (deep(A[i][0], M[i], ARM, *[lm[o[1]][0], lm[o[1]][1]], LEG) + .005)
            out.append(d)
        return np.array(out).T
    x = np.zeros((n, 12)); D2 = sp.diags([1, -2, 1], [0, 1, 2], shape=(max(n - 2, 0), n)) if n > 3 else None; e = sp.eye(12)
    keep = np.tile([1, 1, 1, 9, 9, 9], 2).astype(float); W = 9000.; S = 6.0e4 if n > 3 else 0 # how dear: staying near · not touching · changing the speed
    h0 = hits(x); L = sp.kron(D2.T @ D2, e) * S if n > 3 else 0
    for it in range(60):
        h = hits(x); J = np.zeros((n, h.shape[1], 12))
        for k in range(12): y = x.copy(); y[:, k] += 1e-3; J[:, :, k] = (hits(y) - h) / 1e-3
        on = (h > 0).astype(float); G = np.einsum('nhk,nh,nhl->nkl', J, on, J) * W; g = np.einsum('nhk,nh->nk', J, on * h) * W + x * keep
        A = sp.block_diag([G[i] + np.diag(keep + 40.) for i in range(n)], format='csc') + L; s = spsolve(A.tocsc(), -(g.ravel() + (L @ x.ravel() if n > 3 else 0))).reshape(n, 12)
        big = np.abs(s).max(); x = x + s * min(1, .25 / max(big, 1e-9))
        if big < 1e-3: break
    h1 = hits(x); return place(x), np.maximum(h0.max(0), 0), np.maximum(h1, 0), x
def calm(s, w, v):
    f, a = v; k = BIG.get(w, 1.); a = a[-f:] if f < 0 else a; f = max(f, 0); p, q = [a[:, i, :3] for i in range(6)], [quats(a[:, i, 3:]) for i in range(6)]; note = []
    if len(a) < 2: return f, a, 'still'
    T = R.from_quat(q[0]); rel = lambda i: (T.inv().apply(p[i] - p[0]) / k, quats((T.inv() * R.from_quat(q[i])).as_rotvec()))
    P, Q = {}, {}
    for i in range(6):
        P[i], Q[i] = (p[0], q[0]) if i == 0 else rel(i)
        P[i], Q[i], n = mend(P[i], Q[i])
        if n: note.append('mended %s %d' % (NAMES[i], n))
    e = R.from_quat(Q[1]).as_euler('YXZ'); e[:, 0] = np.clip(e[:, 0], -1.4, 1.4); e[:, 1] = np.clip(e[:, 1], -.27, .24); e[:, 2] = np.clip(e[:, 2], -.20, .20) # the head never leaves the neck (BodyFit.head)
    e = soft(e, SOFT + 1.5); H = R.from_euler('YXZ', e); Q[1] = H.as_quat(); P[1] = np.array([0, 1, 0]) + H.apply([0, .5, 0])
    for i in (0, 2, 3, 4, 5): P[i], Q[i] = soft(P[i]), softq(Q[i])
    if (s, w) in HANG:
        for i, side, leg in ((2, 1, 4), (3, -1, 5)):
            pit = -R.from_quat(Q[leg]).as_euler('YXZ')[:, 1]; pit = soft(pit - np.median(pit), 6) * .3; r = R.from_euler('XYZ', np.stack([.06 + np.clip(pit, -.3, .3), 0 * pit, .03 * side + 0 * pit], 1)); sh = np.array([1.53 * side, .5, 0]); P[i], Q[i] = sh + r.apply([0, -.5, 0]) + 0, r.as_quat()
    if (s, w) == ('WHO', 'you'): # R6 has no elbow: a hand 'over his face' is a big fist beside it. It stays where it lies, on his brother
        r = R.from_quat(q[0]); to = p[0][0] + R.from_quat(q[0][:1]).apply(P[2][:1] + R.from_quat(Q[2][:1]).apply([0, -1, 0]))[0]; sh = np.array([1.5, .5, 0]); d = r.inv().apply(to - p[0]) - sh; d /= np.linalg.norm(d, axis=1, keepdims=True)
        u = 1.0; h = r.inv().apply(np.tile(np.array([.10, -1, -.12]) / 1.012, (len(a), 1))); d = d * (1 - u) + h * u; d /= np.linalg.norm(d, axis=1, keepdims=True) # it hangs beside him
        o = R.from_quat(Q[2][0]); d0 = o.apply([0, -1, 0]); ax = np.cross(d0, d); m = np.linalg.norm(ax, axis=1, keepdims=True); W = R.from_rotvec(ax / np.maximum(m, 1e-9) * np.arctan2(m, (d * d0).sum(1, keepdims=True))) * o; Q[2] = quats(W.as_rotvec()); P[2] = sh + W.apply([0, -.5, 0])
    if (s, w) == ('GOLD', 'you'): # he goes down until his hand is on the floor, right over the shell, and holds it up before his eyes
        t = np.arange(len(a)) / 60; E = lambda x, y: (lambda u: u * u * (3 - 2 * u))(np.clip((t - x) / (y - x), 0, 1)); r = R.from_quat(q[0]); up = E(1.35, 2.2); sh = np.array([1.5, .5, 0]); f_ = r.apply([0, 0, -1]) * [1, 0, 1]; f_ /= np.linalg.norm(f_, axis=1, keepdims=True); side = np.cross(f_, [0, 1, 0])
        hd = p[0] + r.apply(P[1]); to = hd + 1.5 * f_ + .45 * side + np.array([0, -.45, 0]); d = r.inv().apply(to - p[0]) - sh; d /= np.linalg.norm(d, axis=1, keepdims=True); o = R.from_quat(Q[2]); d0 = o.apply([0, -1, 0]); ax = np.cross(d0, d); m = np.linalg.norm(ax, axis=1, keepdims=True)
        W = R.from_rotvec(ax / np.maximum(m, 1e-9) * np.arctan2(m, (d * d0).sum(1, keepdims=True)) * up[:, None]) * o; Q[2] = quats(W.as_rotvec()); P[2] = sh + W.apply([0, -.5, 0])
    (A, B), h0, h1, x = arms(P[2], Q[2], P[3], Q[3], P[1], Q[1], [(P[4], Q[4]), (P[5], Q[5])], (s, w))
    P[2], Q[2], P[3], Q[3] = A[0], A[1].as_quat(), B[0], B[1].as_quat(); T = R.from_quat(Q[0]); out = np.zeros_like(a)
    out[:, 0, :3], out[:, 0, 3:] = P[0], T.as_rotvec()
    for i in range(1, 6): out[:, i, :3], out[:, i, 3:] = P[0] + T.apply(P[i] * k), (T * R.from_quat(Q[i])).as_rotvec()
    if (s, w) == ('GOLD', 'you'):
        i = 60; r = R.from_rotvec(out[i, 2, 3:]); hand = out[i, 2, :3] + r.apply([0, -1, 0]); go = np.array([.55, 0, -2.55]) - hand; go[1] = 0; out[:, :, :3] += go
        f_ = R.from_rotvec(out[132, 0, 3:]).apply([0, 0, -1]); Y = R.from_euler('Y', math.atan2(-.22, -.97) - math.atan2(f_[0], f_[2])); c = np.array([.55, 0, -2.55]) # he looks to the inside of the shop, past the cart
        for j in range(6): out[:, j, :3], out[:, j, 3:] = c + Y.apply(out[:, j, :3] - c), (Y * R.from_rotvec(out[:, j, 3:])).as_rotvec()
        out[:, :, 1] -= ((low(out[i:i + 1, 2, :3], R.from_rotvec(out[i:i + 1, 2, 3:]))[0] - .06) * E(.15, .85) * (1 - E(1.2, 2.1)))[:, None]
    out = ground(s, w, out, k)
    note.append('in chest %.2f head %.2f arms %.2f legs %.2f -> %.3f %.3f %.3f %.3f, turned %.2f' % (max(h0[:2]), max(h0[2:4]), h0[4], max(h0[5:]) / .6, h1[:, :2].max(), h1[:, 2:4].max(), h1[:, 4].max(), h1[:, 5:].max() / .6, np.abs(x[:, [0, 1, 2, 6, 7, 8]]).max())); return f, out, ', '.join(note)
CORN = np.array([[x, y, z] for x in (-.5, .5) for y in (-1, 1) for z in (-.5, .5)])
def low(p, r, h=(1, 1, 1)): return np.min([(p + r.apply(c * np.array(h)))[:, 1] for c in CORN], axis=0)
def ground(s, w, a, k): # nobody floats: feet stand on the floor, a man who lies lies on it. A leg slides in his hip for that, one does not see it
    a = a.copy()
    if (s, w) in LIE:
        for i, h, lie in ((0, (2, 1, 1), .53), (1, (1.04, .5, 1.04), .55), (2, (1, 1, 1), .52), (3, (1, 1, 1), .52), (4, (1, 1, 1), .52), (5, (1, 1, 1), .52)):
            r = R.from_rotvec(a[:, i, 3:]); up = r.apply([0, 1, 0]); flat = up * [1, 0, 1]; flat /= np.linalg.norm(flat, axis=1, keepdims=True); ax = np.cross(up, flat); m = np.linalg.norm(ax, axis=1, keepdims=True); ang = np.arctan2(m, (up * flat).sum(1, keepdims=True)); r = R.from_rotvec(ax / np.maximum(m, 1e-9) * ang) * r # along the floor
            if i > 1: # an arm, a leg: turned about itself until one side lies flat
                z = r.apply([0, 0, 1]); x = r.apply([1, 0, 0]); t = np.arctan2(x[:, 1], z[:, 1]); t = t - np.round(t / (math.pi / 2)) * math.pi / 2; r = r * R.from_rotvec(np.stack([0 * t, -t, 0 * t], 1)) if np.abs((r * R.from_rotvec(np.stack([0 * t, -t, 0 * t], 1))).apply([0, 0, 1])[:, 1]).max() in (0,) else min((r * R.from_rotvec(np.stack([0 * t, q * t, 0 * t], 1)) for q in (-1, 1)), key=lambda e: np.min([np.abs(np.abs(e.apply([0, 0, 1])[:, 1]) - g).max() for g in (0, 1)]))
            a[:, i, 3:] = r.as_rotvec(); a[:, i, 1] += .02 - low(a[:, i, :3], r, h)
        return a
    if (s, w) in LOOSE: return a
    for i in (4, 5):
        r = R.from_rotvec(a[:, i, 3:]); y = low(a[:, i, :3], r); up = r.apply([0, 1, 0]); most = 1.5 if s == 'GOLD' else .5; go = np.clip((.02 - y) / np.maximum(up[:, 1], .5), -most, most); other = 9 - i
        if (s, w) in WALKS: go = np.where(go < 0, 0, go) # a foot in the air is a step
        a[:, i, :3] += up * soft(go, 5)[:, None]
    return a
LIE = {(s, 'marco') for s in ('SHELL', 'TAKE1', 'TAKE2', 'SEES', 'FIND', 'WHO', 'GOLD')}
LOOSE = {('OUT', 'vargo'), ('S15', 'vargo'), ('S26', 'you')} # in the car, on the bed
WALKS = {('WALK', 'you'), ('SEES', 'you'), ('S15', 'heavy'), ('S06', 'heavy'), ('S06', 'vargo'), ('OUT', 'vargo'), ('S30', 'you'), ('GUN2', 'marco'), ('TAKE1', 'vargo'), ('FIND', 'you')}
NAMES = ['torso', 'head', 'right arm', 'left arm', 'right leg', 'left leg']
def pack(B, out):
    import zstandard; TR, raw, off = [], [], 0
    for (s, w), (f, a) in B.items():
        if a.shape[1] == 1: a = np.concatenate([a, np.zeros((len(a), 5, 6))], 1) # the hat: one block, five empty ones
        k = 1024 if np.abs(a[:, :, :3]).max() < 31 else 512
        q = np.concatenate([np.round(a[:, :, :3] * k), np.round(a[:, :, 3:] / math.pi * 32767)], 2).astype(np.int64); d = np.diff(q, axis=0, prepend=q[:1] * 0); raw.append(((d + 32768) % 65536 - 32768).astype(np.int16).transpose(1, 2, 0).reshape(36, -1).tobytes()); TR.append((s, w, f, len(a), off, k)); off += len(raw[-1])
    b = b''.join(raw); t = base64.b64encode(zstandard.ZstdCompressor(level=22).compress(b)).decode(); LIMIT = 190000; cut = [t[i:i + LIMIT] for i in range(0, len(t), LIMIT)]
    o = ['-- THE HIT: the acting of the opening PAYBACK as it is played (ReplicatedStorage.CutData4), made by film/lab/calm (take.lua, calm.py) out of CutData, CutData2, CutData3 and ShotFix. Do not type in here',
         '-- 60 pictures a second from the start of the shot. The same form as CutData, but the last number of a track = parts of a stud (1024). Nothing is pushed apart any more while it plays: it is already right', 'return {', '\tsize = %d,' % len(b), '\ttracks = {']
    o += ['\t\t{ "%s", "%s", %d, %d, %d, %d },' % r for r in TR] + ['\t},', '\tdata = "%s",' % t, '}']; s = '\n'.join(o) + '\n'; open(out, 'w').write(s); print('CutData4', len(s), 'characters', len(TR), 'tracks'); assert len(s) < 199000 * 5
def one(a): (s, w), v = a; r = calm(s, w, v); return (s, w), r
if __name__ == '__main__':
    from concurrent.futures import ProcessPoolExecutor as Pool
    D = load(sys.argv[1]); jobs = [((s, w), v) for s, d in D.items() for w, v in d.items() if w not in ('cam', 'hat') and (s, w) not in LIVE]; B = {}
    with Pool(4) as pool:
        for (s, w), (f, a, note) in pool.map(one, jobs): B[(s, w)] = (f, a); print(s, w, len(a), note, flush=True)
    for s, d in D.items():
        if 'hat' in d and (s, 'hat') not in LIVE: a = d['hat'][1][12:]; p, q, n = mend(a[:, 0, :3], quats(a[:, 0, 3:])); B[(s, 'hat')] = (0, np.concatenate([soft(p), R.from_quat(softq(q)).as_rotvec()], 1)[:, None, :]); print(s, 'hat mended', n)
    import pickle; pickle.dump(B, open(sys.argv[1] + '.calm', 'wb')); pack(B, sys.argv[2] if len(sys.argv) > 2 else 'CutData4.lua')
