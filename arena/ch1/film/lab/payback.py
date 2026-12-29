"""payback.py: the acting of the new opening PAYBACK (his story, 30 Dec 2026), out of motion capture like the rest of the film. Writes src/shared/CutData2.lua, the same form as CutData.
python3 payback.py write      (HIT_BVH = the folder with the clips)       shop space, yaw 0 = +z street, 90 = +x, 180 = into the shop
Every man is a recording of a real man: 139_05 pulls a gun · 142_17 gets scared · 77_08 crouches over a thing on the ground · 140_08 lies on his back · 70_01 carries a bag · 23_03 kneels down to somebody"""
import sys, os, math; sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import numpy as np, paths
from geo import *
import r6
from cast import act, arrive, leave, look, lookw, reach, reachw, mix, body, _way
V = lambda *a: np.array(a, float); sin, TAU = math.sin, 2 * math.pi
def E(t, a, b): u = min(1, max(0, (t - a) / (b - a))); return u * u * (3 - 2 * u)
def L3(a, b, u): return np.array(a, float) * (1 - u) + np.array(b, float) * u
yawof = lambda M: np.degrees(np.arctan2(-M[0, 2], -M[2, 2])); wrap = lambda a: (a + 180) % 360 - 180
def straight(r, lim=4): # his rule: chest and legs look the same way
    if abs(r['torso'][1, 1]) < .55: return r # he lies
    a = yawof(r['torso']); m = np.mean([wrap(yawof(r[q]) - a) for q in ('rl', 'll')]); d = np.clip(m, -lim, lim) - m
    for q in ('rl', 'll'): r[q] = r[q].copy(); r[q][:3, :3] = r[q][:3, :3] @ rot(0, d, 0)
    return r
def hand(r, s): return (r[s + 'a'] @ np.array([0, -1, 0, 1]))[:3]
def drift(t, k=1.0): return V(.05 * sin(1.7 * t) + .025 * sin(4.3 * t + 1), .04 * sin(2.3 * t + .5) + .02 * sin(5.9 * t), .03 * sin(1.3 * t + 2)) * k # a held arm is never quite still
def idle(t, pos, yaw, k=1.0): return act('82_08', .4 + t * .5, pos, yaw, k)
# ---------------------------------------------------------------- Marco on the floor
HIP, HEADTO = V(2.2, 0, -4.9), 84
def _lie(t=0.0, shake=0.0):
    r = act('140_08', 0.0, (0, 0), 0, lift=False); d = r['torso'][:3, :3] @ V(0, 1, 0); a = math.degrees(math.atan2(d[0], d[2])); hip = (r['torso'] @ np.array([0, -1, 0, 1]))[:3]
    A = M4(rot(0, HEADTO - a, 0), HIP) @ M4(np.eye(3), (-hip[0], 0, -hip[2])); r = {q: (A @ m if q != 'k' else m) for q, m in r.items()}
    if shake: # somebody pulls at his shoulder
        c = r['torso'][:3, 3].copy(); S = M4(rot(shake, 0, shake * .5), c) @ M4(np.eye(3), -c)
        for q in ('torso', 'head', 'ra', 'la'): r[q] = S @ r[q]
        H = r['head']; r['head'] = M4(H[:3, :3] @ rot(0, shake * 1.6, 0), H[:3, 3])
    y = min((r[p] @ np.array([sx * w, sy, sz * .5, 1]))[1] for p, w in (('torso', 1), ('head', .5), ('rl', .5), ('ll', .5)) for sx in (-1, 1) for sy in (-1, 1) if p != 'head' or abs(sy) == 1 for sz in (-1, 1))
    for q in r:
        if q != 'k': r[q] = r[q].copy(); r[q][1, 3] -= y - .02
    return r
LIE = _lie(); NECK = (LIE['torso'] @ np.array([0, .85, -.55, 1]))[:3]; SHOULDER = (LIE['torso'] @ np.array([-.8, .7, -.5, 1]))[:3]; CHEST = (LIE['torso'] @ np.array([.3, .1, -.5, 1]))[:3]
# ---------------------------------------------------------------- the gold gun
VP, VY = (-6.15, -4.4), 86; FACE = V(-.35, 4.45, -4.85) # where Marco's eyes are
def draw(t): # t = 0 he has heard the no. He takes his time: a breath, the hand goes back under the waistcoat, it comes up, a little too high, it settles
    a = idle(t, VP, VY); c = act('139_05', .45 + max(0, t - .35) * 1.0 if t < 1.75 else 1.85 + .12 * sin(1.1 * (t - 1.75)), VP, VY, ref=.6); r = mix(a, c, E(t, .25, .7)); r = mix(r, a, .45 * E(t, 1.5, 2.3)); r['k'] = 1.0
    T = r['torso']; S = T[:3, 3] + T[:3, :3] @ V(1.5, .8, 0); d = FACE - S; d /= np.linalg.norm(d); up = .34 * math.exp(-((t - 1.62) / .16) ** 2) - .05 * math.exp(-((t - 1.95) / .15) ** 2)
    reachw(r, 'r', S + d * 2.0 + V(0, up, 0) + drift(t, E(t, 1.6, 2.4)), E(t, 1.1, 1.62)); look(r, at=FACE, pitch=-3 + 2.5 * E(t, .2, .8) - 1.5 * E(t, 2.2, 3), roll=4 * E(t, 2.0, 3.2)); return r
def GUN1(t): return dict(vargo=draw(t))
def GUN2(t): # Marco sees it: a real fright, small. The weight goes back, the hands come up, then he stands still
    a = act('139_02', 1.0 + t * .3, (-.31, -4.77), -90); c = act('142_17', 2.55 + min(t, .95) * .95, (-.31 + .22 * E(t, .1, .6), -4.77), -90, ref=2.55); r = mix(a, c, E(t, .05, .45)); r['k'] = 1.0
    look(r, at=V(-4.1, 3.9, -3.3) if t < .75 else V(-6.1, 4.5, -4.4), pitch=2 * sin(3 * t)); return dict(marco=r)
def GUN3(t): return dict(vargo=draw(2.5 + t))
# ---------------------------------------------------------------- he takes the necklace
VK, VKY = (float(NECK[0]) + .35, float(NECK[2]) - 1.75), -6
def kneel(t): # 77_08 goes down with his weight behind the hands. The clip runs a little slower: he is 55 and in no hurry
    w = .5 + t * .82 if t < 2.5 else 2.55 + 1.3 * E(t, 2.5, 4.1) + max(0, t - 4.1) * .03; c = act('77_08', w, VK, VKY, ref=1.6); r = c; r['k'] = 1.0
    pull = E(t, 2.75, 3.35); show = V(VK[0] - 1.3, 2.05, VK[1] + 2.45) + drift(t, .6)
    p = L3(L3(hand(c, 'r'), NECK + V(0, .12, 0), E(t, .9, 1.75)), show, pull); p = p + V(0, .10 * math.exp(-((t - 2.35) / .1) ** 2), 0) # one short tug, the chain gives
    reachw(r, 'r', p, E(t, .8, 1.5)); reachw(r, 'l', V(VK[0] - 1.5, 1.35, VK[1] + .9), .75 * E(t, .9, 1.7)) # the other hand on his knee
    look(r, at=L3(NECK, p + V(-.6, .75, .8), E(t, 2.8, 3.4)), pitch=0); return r
def TAKE1(t): return dict(vargo=kneel(t), marco=LIE)
def TAKE2(t): return dict(vargo=kneel(3.35 + t))
# ---------------------------------------------------------------- 3 hours later
def WALK(t): # home with the food, tired, not in a hurry
    r = leave('70_01', (.9, 17.2), 183, t, t0=2.3, rate=1.0); look(r, at=V(.6, 5.2, 0), pitch=2); return dict(you=r)
def SEES(t): # under the door. Two last steps, the body understands before he does
    a = arrive('16_31~calm', (.55, -1.35), 176, min(t, 1.5), 1.5); b = act('142_17', 2.75 + max(0, min(t - 1.45, 1.5)) * .9, (.55, -1.35), 172, ref=2.75); r = mix(a, b, E(t, 1.25, 1.75)); r['k'] = 1.0
    lookw(r, E(t, .9, 1.3), at=LIE['head'][:3, 3], pitch=1); return dict(you=r, marco=LIE)
YK = (float(CHEST[0]) + .1, float(CHEST[2]) + 1.95)
def knees(t): # 23_03: he drops, the hands go to him
    c = act('23_03', .05 + t * 1.05 if t < 1.6 else 1.73 + (t - 1.6) * .55, YK, 180, ref=1.7); r = c; r['k'] = 1.0; s = shake(t)
    b = 2.2 * sin(TAU * .95 * t) * E(t, 1.2, 2) # he breathes hard, one sees it in the shoulders
    c0 = r['torso'][:3, 3].copy(); B = M4(rot(b, 0, 0), c0) @ M4(np.eye(3), -c0)
    for q in ('torso', 'head', 'ra', 'la'): r[q] = B @ r[q]
    reachw(r, 'r', SHOULDER + V(-.02 * s, .12 + .012 * s, 0), E(t, .05, .6)); reachw(r, 'l', CHEST + V(-.5, .12, .1), E(t, .15, .8)); look(r, at=LIE['head'][:3, 3], pitch=-2 + .6 * s, roll=2 * sin(1.7 * t)); return r
def shake(t): return 7 * sin(TAU * 1.7 * (t - 1.7)) * E(t, 1.65, 1.8) * (1 - E(t, 2.5, 2.9)) # he shakes him: twice, then he stops
def FIND(t): return dict(you=knees(t), marco=_lie(t, shake(t)))
def WHO(t): # the hand goes over his face, the head sinks, then it comes up again and the eyes are dry
    r = knees(3.6 + t); H = r['head'][:3, 3]; w = E(t, .3, .9) * (1 - E(t, 1.7, 2.3)); lookw(r, E(t, .2, .9), at=V(YK[0], .4, YK[1] - 2.2), pitch=0); lookw(r, E(t, 1.6, 2.2), at=V(2.7, 3.0, -9), pitch=0, roll=-3); lookw(r, E(t, 2.75, 3.2), at=V(.6, .4, -3.0), pitch=0)
    F_ = r['head'] @ np.array([.12, -.1, -.78, 1]); reachw(r, 'r', F_[:3], w); return dict(you=r, marco=LIE)
SHELL = V(.55, .07, -2.55)
def GOLD(t): # he has seen something. The hand picks it up between two fingers and holds it into the light
    r = act('77_08', 1.75 + t * .35, (1.55, -1.7), 215, ref=1.75); r['k'] = 1.0; up = E(t, 1.25, 2.2); c = hand(r, 'r'); p = L3(L3(c, SHELL + V(.06, .16, .05), E(t, .1, .8)), V(.35, 2.05, -3.15) + drift(t, .5), up); reachw(r, 'r', p, E(t, 0, .5)); look(r, at=p + V(0, .35, 0) * up, pitch=2 * up); return dict(you=r)
# ---------------------------------------------------------------- the end of the chapter: Rosa with the gold gun. Origin = where she stands, yaw 180 = her face to him (PeopleAnim plays it: attribute Clip)
HIM = V(0, 4.55, -4.8)
TALKTO = body('18_08')[0]['T'] / body('18_08')[0]['fps'] - .3
def pingpong(t, a, b): L = b - a; u = (t % (2 * L)); return a + (u if u < L else 2 * L - u)
def ROSA(t): # she looks at the gun, feels its weight, and then it does not go into her jacket: it comes up, without hurry. Afterwards she talks with the other hand, like a real woman who explains something (18_08), and the gun stays on him
    calm = act('139_02', pingpong(.6 + t * .8, .4, 7.0), (0, 0), 180); say = act('18_08', pingpong(1.0 + t * .8, 1.0, TALKTO), (0, 0), 180, ref=1.0)
    w = E(t, 3.6, 4.8); r = mix(calm, say, .8 * w); r['k'] = 1.0
    T = r['torso']; S = T[:3, 3] + T[:3, :3] @ V(1.5, .8, 0); low = V(.75, 2.95, -1.55) + V(.10 * sin(2.1 * t), .16 * math.exp(-((t - .75) / .16) ** 2) - .06 * math.exp(-((t - 1.02) / .14) ** 2), 0) # she weighs it once: up, down
    d = HIM - V(0, .35, 0) - S; d /= np.linalg.norm(d); aim = S + d * 1.98 + V(0, .2 * math.exp(-((t - 3.0) / .17) ** 2) - .04 * math.exp(-((t - 3.35) / .15) ** 2), 0) + drift(t, .9)
    aim = aim + V(0, -.10, .06) * (.5 + .5 * sin(.7 * t)) * w # a held gun gets heavy, she lifts it again
    reachw(r, 'r', L3(low, aim, E(t, 2.05, 2.95)), E(t, 0, .35))
    look(r, at=L3(low, HIM, E(t, 1.65, 2.15)), pitch=2 * E(t, 2.6, 3.2) + 1.3 * sin(1.1 * t) * w, roll=5 * E(t, 3.2, 4.4) + 1.6 * sin(.8 * t) * w); return r
def BETRAY(t): return dict(actor=ROSA(t))
# ---------------------------------------------------------------- Vargo is beaten: he sits on his own floor (111_07), one hand behind him holds him up, he breathes hard. You stand over him. yaw 180 = to you
YOUR = V(0, 4.4, -4.6) # your eyes
def down(t, breath=1.0): # the recording runs slowly to and fro: he cannot hold himself quite still
    r = act('111_07', pingpong(.10 + t * .16, .05, .80), (0, 0), 180, ref=.3); r['k'] = 1.0
    b = breath * (2.6 * sin(TAU * .42 * t) + .8 * sin(TAU * .17 * t + 1)); c0 = (r['torso'] @ np.array([0, -1, 0, 1]))[:3]; B = M4(rot(b, 0, 1.2 * sin(TAU * .13 * t)), c0) @ M4(np.eye(3), -c0)
    for q in ('torso', 'head', 'ra', 'la'): r[q] = B @ r[q]
    return r
def on(r, x, y, z): return (r['torso'] @ np.array([x, y, z, 1]))[:3] # a place on his chest
def VDOWN(t): # head hangs, he comes to himself, looks up at you, wipes his mouth, sees where you look and lays his hand over the nut: too late
    r = down(t, 1.25 - .5 * E(t, 0, 8)); wipe = E(t, 4.6, 5.2) * (1 - E(t, 6.3, 6.9)); keep = E(t, 9.2, 10.0)
    if wipe > 0: reachw(r, 'r', (r['head'] @ np.array([.12 - .3 * E(t, 5.2, 5.9), -.28, -.72, 1]))[:3], wipe)
    if keep > 0: reachw(r, 'r', on(r, .12, .15, -.75), keep)
    ground = V(.5, 0, -2.6); at = L3(ground, YOUR, E(t, 1.5, 2.5)); at = L3(at, V(-2.2, 1.0, -3.2), E(t, 6.5, 7.1) * (1 - E(t, 7.9, 8.4)))
    look(r, at=at, pitch=1.5 * sin(1.3 * t), roll=5 * (1 - E(t, 1.5, 2.8)) + 2 * sin(.7 * t)); return dict(actor=r)
def VTAKEN(t): # one pull at his neck, his head goes with it, the hand feels for the chain that is gone. Then he understands: he looks to the window, back at you, and nearly laughs
    r = down(t + 3, .9); p = math.exp(-((t - .28) / .13) ** 2)
    if p > .01:
        c0 = (r['torso'] @ np.array([0, -1, 0, 1]))[:3]; B = M4(rot(-7 * p, 0, 2 * p), c0) @ M4(np.eye(3), -c0)
        for q in ('torso', 'head', 'ra', 'la'): r[q] = B @ r[q]
    neck_ = E(t, .7, 1.2) * (1 - E(t, 3.2, 4.0))
    if neck_ > 0: reachw(r, 'r', on(r, .15 + .1 * sin(3 * t), .80, -.68), neck_)
    win = E(t, 5.0, 5.7) * (1 - E(t, 6.9, 7.5)); at = L3(YOUR, V(-6, 4.5, -1.5), win); no = E(t, 8.0, 8.3) * (1 - E(t, 9.6, 10.0))
    at = at + V(1.5 * sin(TAU * .85 * (t - 8.0)) * no, 0, 0); behind = E(t, 11.5, 12.6)
    if behind > 0: reachw(r, 'r', on(r, 1.35, -.75, .75), .8 * behind) # slowly, while he talks about money
    look(r, at=at, pitch=-3 * no + 1.2 * sin(1.2 * t), roll=2 * sin(.8 * t)); return dict(actor=r)
def VGUN(t): # you look at the desk, his hand comes out from behind his back
    r = down(t + 6, .5); S = r['torso'][:3, 3] + r['torso'][:3, :3] @ V(1.5, .8, 0); d = YOUR - V(0, .3, 0) - S; d /= np.linalg.norm(d); hid = on(r, 1.35, -.75, .75)
    mid = S + V(.55, -.9, -1.35); u = E(t, .75, 1.35); p = (1 - u) ** 2 * hid + 2 * u * (1 - u) * mid + u * u * (S + d * 1.98); p = p + V(0, .16 * math.exp(-((t - 1.42) / .10) ** 2), 0) + drift(t, .7 * u)
    reachw(r, 'r', p, 1.0 if t > .1 else .9 + t); look(r, at=YOUR, pitch=-2 * u, roll=4 * u); return dict(actor=r)
SHOTS = dict(VDOWN=(40, VDOWN), VTAKEN=(28, VTAKEN), VGUN=(3, VGUN), BETRAY=(30, BETRAY), GUN1=(2.7, GUN1), GUN2=(1.5, GUN2), GUN3=(1.9, GUN3), TAKE1=(3.6, TAKE1), TAKE2=(3.0, TAKE2), WALK=(3.8, WALK), SEES=(3.2, SEES), FIND=(3.8, FIND), WHO=(3.8, WHO), GOLD=(4.0, GOLD), LIES=(.1, lambda t: dict(marco=LIE)))
def bake():
    out = {}
    for n, (d, f) in SHOTS.items():
        for i in range(int(round(d * 30)) + 1):
            for w, r in f(min(d, i / 30)).items(): out.setdefault((n, w), {})[i] = straight(r)
    return out
def check(B): # jumps: no block may leap from picture to picture
    for (n, w), fr in B.items():
        for p in ('torso', 'head', 'ra', 'la', 'rl', 'll'):
            X = np.array([fr[i][p][:3, 3] for i in sorted(fr)]); s = np.linalg.norm(np.diff(X, axis=0), axis=1) if len(X) > 1 else np.zeros(1)
            if s.max() > .42: print('JUMP', n, w, p, 'at %.2f' % (s.argmax() / 30), '%.2f studs in one picture' % s.max())
if __name__ == '__main__':
    import write as W, types
    B = bake(); check(B); T = W.T_; W.T_ = paths.WORK + '/pb_'; W.pack(B); s = open(W.T_ + 'CutData.lua').read()
    s = s.replace('-- THE HIT: the acting of the film LIGHT (ReplicatedStorage.CutData), made by film/lab/write.py out of motion capture. Do not type in here', '-- THE HIT: the acting of the opening PAYBACK (ReplicatedStorage.CutData2), made by film/lab/payback.py out of motion capture. Do not type in here')
    open(T + 'CutData2.lua', 'w').write(s); print('NECK', NECK.round(2), 'CHEST', CHEST.round(2), 'HEAD', LIE['head'][:3, 3].round(2), 'VK', np.round(VK, 2), 'YK', np.round(YK, 2))
