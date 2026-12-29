"""write.py: the finished film as tables of the game: src/shared/Shots.lua Subs.lua Cues.lua CutData.lua (and check.json for the test). Run it after every change: python3 light.py write"""
import sys, os, json, base64, math, random, re
import numpy as np, paths
import film2 as F, sets, cast, geo
T_ = os.environ.get('OUT', paths.SHARED)
f3 = lambda x: ('%.3f' % x).rstrip('0').rstrip('.') if abs(x) > 5e-4 else '0'
vec = lambda p: 'V(%s)' % ', '.join(f3(float(c)) for c in p)

# ------------------------------------------------------------------ bodies
class NG(geo.Geo): # a scene that draws nothing
    def box(s, *a, **k): return np.eye(4)
    def cyl(s, *a, **k): pass
def rv(R): # turn as rotation vector
    c = (np.trace(R) - 1) / 2; a = math.acos(max(-1, min(1, c)))
    if a < 1e-6: return np.zeros(3)
    if a > math.pi - 1e-3: w, v = np.linalg.eigh((R + R.T) / 2); return v[:, 2] * a
    return np.array([R[2, 1] - R[1, 2], R[0, 2] - R[2, 0], R[1, 0] - R[0, 1]]) / (2 * math.sin(a)) * a
P = ['torso', 'head', 'ra', 'la', 'rl', 'll']
FIX = lambda r: r # light.py puts its own in here: chest and legs look the same way
def bake(only=None):
    """{(shot, who): {frame: rig}} at 30 pictures a second"""
    REC = []; keep = {k: getattr(F, k) for k in ('ash', 'nutchain', 'draw', 'light', 'Geo')}; sa, sb = F.sets.setA, F.sets.setB
    def fakeA(state='day', shutter=10.5, car=None, truck=True, lampswing=0, cartOn=True, lampon=True, dead=(3, 9), fire=1.0, pole=True):
        g = NG(); L = geo.M4(geo.rot(0, 0, lampswing), (-3.4, 12.0, -5.2)); g.lamp = (L @ np.array([0, -5.45, 0, 1]))[:3]; return g
    F.sets.setA = fakeA; F.sets.setB = lambda *a, **k: NG(); F.ash = lambda g: None; F.nutchain = lambda *a, **k: None; F.Geo = NG
    F.draw = lambda g, r, who, **k: (lambda f: REC.append((who, {q: f[q].copy() for q in P})))(FIX(r)); F.light = lambda state, g, **k: dict(lights=[[0] * 14 for _ in range(3)], amb=(0, 0, 0), fog=((0, 0, 0), 0), sky=(0, 0, 0))
    mods = [m for m in sys.modules.values() if m and getattr(m, 'draw', None) is keep['draw'] and m is not F and m is not cast]
    for m in mods:
        for k in keep: 
            if hasattr(m, k): setattr(m, k, getattr(F, k))
    out = {}
    for n in F.ORDER:
        if n in ('S01', 'S28') or (only and n not in only): continue
        d = F.CAM[n][0]; N = int(round(d * 30)) + 1
        for i in range(N):
            REC.clear(); F.SH[n](min(d - 1e-4, i / 30))
            for w, r in REC: out.setdefault((n, w), {})[i] = r
    F.sets.setA, F.sets.setB = sa, sb
    for m in [F] + mods:
        for k, v in keep.items():
            if hasattr(m, k): setattr(m, k, v)
    return out
def pack(B):
    import zstandard
    TR = []; raw = []
    for (n, w), fr in B.items():
        ks = sorted(fr); assert ks == list(range(ks[0], ks[-1] + 1)), ('he comes and goes in one shot', n, w)
        A = np.array([[np.concatenate([fr[i][p][:3, 3], rv(fr[i][p][:3, :3])]) for p in P] for i in ks]); TR.append((n, w, ks[0], len(ks)))
        Q = np.concatenate([np.round(A[:, :, :3] * 256), np.round(A[:, :, 3:] / math.pi * 32767)], 2).astype(np.int32); D = np.diff(Q, axis=0, prepend=Q[:1] * 0); raw.append(D.astype(np.int16).transpose(1, 2, 0).tobytes())
    b = b''.join(raw); s = base64.b64encode(zstandard.ZstdCompressor(level=19).compress(b)).decode()
    o = ['-- THE HIT: the acting of the film LIGHT (ReplicatedStorage.CutData), made by film/lab/write.py out of motion capture. Do not type in here',
         '-- 30 pictures a second, 6 blocks a man (torso, head, right arm, left arm, right leg, left leg) x 6 numbers (x y z in 1/256 stud, turn as rotation vector in pi/32767),',
         '-- every number is a row of differences from picture to picture. tracks: shot, who, first picture, pictures, place in the data. CutCore.actors reads it',
         'return {', '\tsize = %d,' % len(b), '\ttracks = {']
    off = 0
    for n, w, i0, N in TR: o.append('\t\t{ "%s", "%s", %d, %d, %d },' % (n, w, i0, N, off)); off += N * 72
    o += ['\t},', '\tdata = "%s",' % s, '}']; t = '\n'.join(o) + '\n'; open(T_ + 'CutData.lua', 'w').write(t); print('CutData', len(t), 'characters,', len(TR), 'tracks'); assert len(t) < 199000
    random.seed(1); J = []
    for n, w, i0, N in random.sample(TR, min(12, len(TR))):
        i = random.randrange(N); r = B[(n, w)][i0 + i]; J.append(dict(shot=n, who=w, i=i0 + i, m={p: [float(x) for x in r[p][:3, 3]] + [float(x) for x in r[p][:3, :3].ravel()] for p in P}))
    return J

# ------------------------------------------------------------------ camera, words, faces, black
def shots(states, black, lids, home):
    o = ['-- THE HIT: the camera of the film LIGHT (ReplicatedStorage.Shots), made by film/lab/write.py. Do not type in here',
         '-- shop space: middle of the roll door on the sidewalk, +z = street, world = CFrame.new(18.05, 0, -60) * point. room space (S26 S28 S29): middle of the floor, world = CFrame.new(600, 0, 600) * point',
         '-- a shot: at = film second, len, hand = share of the hand held camera, place = the state of the shop or "room", keys = { second in the shot, camera, looks at, lens (upright, picture 2.2 : 1) }',
         'local V = Vector3.new', 'return {']
    for n in F.ORDER:
        d, K, h = F.CAM[n]; o.append('\t{ id = "%s", place = "%s", at = %s, len = %s, hand = %s, keys = {' % (n, states[n], f3(F.START[n]), f3(d), f3(h)))
        for t, p, l, f in K: o.append('\t\t{ %s, %s, %s, %s },' % (f3(t), vec(p), vec(l), f3(f)))
        o.append('\t} },')
    o.append('\tblack = { -- black from, until, seconds of going dark before it, seconds of opening after it')
    o += ['\t\t{ %s },' % ', '.join(f3(x) for x in r) for r in black] + ['\t},', '\tlids = { -- the blink into his own eyes: starts to shut, shut, open']
    o += ['\t\t{ %s },' % ', '.join(f3(x) for x in r) for r in lids] + ['\t},', '\thome = { -- PICTURE 5, the end of the first mission: the same picture, he stands where his brother stood']
    d, K, h = home; o.append('\t\t{ id = "HOME", place = "home", at = 0, len = %s, hand = %s, keys = {' % (f3(d), f3(h))); o += ['\t\t\t{ %s, %s, %s, %s },' % (f3(t), vec(p), vec(l), f3(f)) for t, p, l, f in K] + ['\t\t} },', '\t},', '}', '']
    open(T_ + 'Shots.lua', 'w').write('\n'.join(o))
def subs(words, faces):
    o = ['-- THE HIT: words and faces of the film LIGHT (ReplicatedStorage.Subs), made by film/lab/write.py. Do not type in here', '-- words: from, until (at the latest), line in M1_Words (a caption: LIGHT_Data), who speaks (his mouth moves), where: "head" = only in your memory, "caption" = the big words', 'return {', '\twords = {']
    for a, b, i, who, where in words: o.append('\t\t{ %s, %s, "%s", %s, %s },' % (f3(a), f3(b), i, '"%s"' % who if who else 'nil', '"%s"' % where if where else 'nil'))
    o += ['\t},', '\tfaces = { -- film second, who, eyes, mouth. it stays until his next line. shut = a blink, he opens again with the line after it']
    for t, w, e, m in sorted(faces): o.append('\t\t{ %s, "%s", "%s", "%s" },' % (f3(t), w, e, m))
    o += ['\t},', '}', '']; open(T_ + 'Subs.lua', 'w').write('\n'.join(o))
def cues(long, hits):
    o = ['-- THE HIT: every sound of the film LIGHT (ReplicatedStorage.Cues), made by film/lab/write.py. Do not type in here. Which file a name plays: SoundData.film and SoundData.filmLong', '-- loud: 1 = the bang of the roll door. at: shop space (from S26 on room space), none = in your head', 'local V = Vector3.new', 'return {', '\tlong = { -- from, to = film seconds, fadeIn, fadeOut = seconds (0 = cut dead), duck = from, to, factor']
    for q in long:
        s = '\t\t{ name = "%s", from = %s, to = %s, loud = %s, fadeIn = %s, fadeOut = %s' % (q['name'], f3(q['a']), f3(q['b']), f3(q['loud']), f3(q.get('i', 0)), f3(q.get('o', 0)))
        if q.get('at'): s += ', at = ' + vec(q['at'])
        if q.get('duck'): s += ', duck = { %s }' % ', '.join(f3(x) for x in q['duck'])
        if q.get('grow'): s += ', grow = %s' % f3(q['grow'])
        if q.get('keep'): s += ', keep = true'
        o.append(s + ' },')
    o += ['\t},', '\thits = { -- film second, name, loud, place']
    for t, n, l, at in sorted(hits, key=lambda q: (q[0], q[1])): o.append('\t\t{ %s, "%s", %s%s },' % (f3(t), n, f3(l), ', ' + vec(at) if at else ''))
    o += ['\t},', '}', '']; open(T_ + 'Cues.lua', 'w').write('\n'.join(o)); print('Cues', len(hits), 'hits,', len(long), 'long')
def samples(J):
    C = []; random.seed(2)
    for k in range(40):
        n = random.choice([q for q in F.ORDER if q not in ('S01', 'S28')]); t = random.random() * F.CAM[n][0]; e, a, f = F.camat(n, t); C.append(dict(shot=n, t=t, pos=[float(x) for x in e], at=[float(x) for x in (a - e) / np.linalg.norm(a - e)], fov=float(f)))
    json.dump(dict(pose=J, cam=C), open(paths.WORK + '/check.json', 'w'))
