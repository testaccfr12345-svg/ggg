"""light.py: the final cut of the intro film LIGHT (125.35 s, 29 shots). film2.py = first staging, film_v2.py = the new times, here = every shot that was staged again, the words, faces and sounds.
python3 light.py sheet OUT.png S03@4.2 ...   pictures        | video OUT.mp4 T0 T1 fps   moving
python3 light.py write                       the tables of the game (src/shared)  | check   jumps, necks, twisted chests, arms in front of faces"""
import sys, os; sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import film2 as F
import film_v2 as B
from film_v2 import *
from film2 import NUT, EYE, work, tool, still, door, dn, envl, swing, edge, fp, hand, arrive, leave, act, look, lookw, reach, reachw, mix, E, V, TAU, L3, cl, chain, bar, light, point
import film_v2
SH = dict(F.SH); CAM = F.CAM; START = F.START
yawof = lambda M: np.degrees(np.arctan2(-M[0, 2], -M[2, 2]))
wrap = lambda a: (a + 180) % 360 - 180
def straight(r, lim=4):
    """chest and legs look the same way (his rule): each boot stays where it is, the leg turns about its own length after the chest"""
    a = yawof(r['torso']); m = np.mean([wrap(yawof(r[q]) - a) for q in ('rl', 'll')]); d = np.clip(m, -lim, lim) - m
    if abs(d) < .05: return r
    for q in ('rl', 'll'): r[q] = r[q].copy(); r[q][:3, :3] = r[q][:3, :3] @ rot(0, d, 0)
    return r
_draw = F.draw
def draw(g, r, who, *a, **k): return F.draw(g, straight(r), who, *a, **k)

F.draw_plain = F.draw
def _all(g, r, who, *a, **k): return F.draw_plain(g, straight(r), who, *a, **k)
F.draw = _all
def staged(n): # puts a new version of a shot in the place of the old one
    def d(f): SH[n] = f; F.SH[n] = f; return f
    return d
def cam_(n, keys, hand=None, len_=None): d, K, h = CAM[n]; CAM[n] = (len_ or d, keys, h if hand is None else hand)

# ------------------------------------------------------------------ the shots that were staged again

CARTTOP = 3.07
@staged('S03')
def S03(t): # he cuts a zip tie, puts the knife down in front of us, then the light changes. We look over his arms, his face is there from the first second
    g = sets.setA('day', shutter=5.4, car=dict(x=13 - 9 * E(t, 2.8, 5.0)) if t > 2.8 else None)
    m = work(1.2 + min(t, 1.0) * .3); m = mix(m, still('139_02', t * .3, (1.2, -6.75), 186, a=.6), E(t, 2.8, 4.0) * .55)
    lookw(m, 1, at=L3((.9, 3.0, -10.2), (.35, 3.25, -9.9), E(t, 1.0, 1.5))); lookw(m, E(t, 3.1, 3.8), at=(-.2, 4.4, -12), yaw=-14, pitch=2)
    c = V([1.0, 3.05, -9.9]); K = L3(L3(c + V([.1, -.12, .1]), c + V([-.25, .40, .35]), E(t, .55, .75)), V([.30, 3.27, -9.72]), E(t, 1.2, 1.8))
    reachw(m, 'l', K + V([-.30, .02, .46]), 1 - E(t, 1.95, 2.7)); reachw(m, 'l', V([-.10, 2.35, -8.5]), E(t, 2.1, 2.9)); reachw(m, 'r', L3((2.35, 2.85, -9.2), (2.75, 2.2, -8.5), E(t, 2.4, 3.4)), 1)
    draw(g, m, 'marco', face='open' if t < 3.05 else 'shut' if t < 3.18 else 'worry'); chain(g, m, .14 * np.sin(t * 2.9)); q = E(t, 1.2, 1.7); sets.knife(g, M4(rot(14 * (1 - q), 70 - 6 * q, -35 - 55 * q), K))
    g.cyl((1.6, 3.0, -10.3), .09, 2.0, (24, 24, 26), axis='x', n=8, shadow=False); cam = F.camat('S03', t); return g, light('day', g, torch=((-.7, 4.0, -11.7), tuple(m['head'][:3, 3]), 30)), cam
cam_('S03', [(0, (-.72, 4.55, -11.55), (1.05, 3.95, -8.1), 35), (2.7, (-.70, 4.55, -11.45), (1.08, 3.96, -8.1), 35), (4.0, (-.66, 4.55, -11.35), (1.02, 4.20, -8.0), 34), (4.4, (-.66, 4.55, -11.33), (1.02, 4.21, -8.0), 34)], .15)

@staged('S05')
def S05(t): # he covers your light: his hand comes from below and closes only the head of the torch. Behind him they come
    g = sets.setA('day', shutter=5.4, car={}); st = E(t, .25, 1.0) * .35
    m = act('139_02', 1.2 + t * .5, (-1.75, -8.25 - st), 178); look(m, at=EYE, pitch=-3 * E(t, 2.2, 2.6) + 3 * E(t, 2.6, 3.0)); cam = F.camat('S05', t); aim = m['head'][:3, 3]; on = t < 1.1; dn_ = E(t, 1.35, 2.0)
    tip = fp(g, cam, aim - V([0, 2.2 * dn_, 0]), h=(.6 - .05 * dn_, -.62 - 1.1 * dn_, -1.5), on=on)
    reach(m, 'l', L3(L3((-3.1, 2.1, -8.6), tip + V([-.12, -.30, .10]), E(t, .5, 1.1)), (-3.05, 2.05, -8.9), E(t, 1.9, 2.6))); draw(g, m, 'marco', face='shut' if 1.9 < t < 2.02 else 'worry'); chain(g, m)
    door(g, 62 * (1 - E(t, .75, 1.0))) if t < 1.0 else None
    v = mix(still('82_08', t * .5, (2.1, 5.75), 225, a=1), mix(arrive('16_34~calm', (-1.0, 3.4), 232, t, 3.1), still('82_08', t * .5, (-1.0, 3.4), 184, a=1), E(t, 2.7, 3.6)), E(t, .2, .7)); look(v, at=(1.2, 4.4, -9), pitch=-10); draw(g, v, 'vargo')
    h = mix(still('140_06', t * .3, (-3.2, 6.4), 196, 1.12, a=0), mix(arrive('16_33~calm', (-4.4, 2.4), 196, t, 3.5, 1.12, .85), still('140_06', t * .3, (-4.4, 2.4), 182, 1.12, a=0), E(t, 3.0, 3.8)), E(t, .5, 1.0)); look(h, at=(-1, 4.4, -9)); draw(g, h, 'heavy')
    return g, light('day', g, torch=(tip, tuple(aim), 24) if on else None), cam
cam_('S05', [(0, (-.95, 4.6, -12.1), (-1.45, 4.35, -8.1), 54), (3.6, (-.95, 4.56, -12.18), (-1.5, 4.28, -8.1), 54)], .5)

def vargohand(t, p, a=1): v = still('82_08', t * .4, (-6.15, -4.4), 90, a=1); reach(v, 'l', p); return v
@staged('S08')
def S08(t): # the envelope. The hand comes in from the right, lays it down, the ring taps when he has said his words
    g = sets.setA('day', car={}); p = L3((-5.5, 4.2, -4.9), (-4.62, 3.40, -4.72), E(t, .1, .75))
    if t > .9: p = L3(p, (-4.86, 3.42, -4.86), E(t, .9, 1.3)); p = p + V([0, .13 * max(0, np.sin(TAU * (t - 2.1) / .42)) if 2.1 < t < 3.36 else 0, 0])
    v = vargohand(t, p); look(v, at=(-.6, 4.6, -4.6), pitch=-12); draw(g, v, 'vargo'); m = act('139_02', 1.4 + t * .2, (-.55, -4.75), -90); draw(g, m, 'marco'); envl(g, -4.0 if t > .75 else hand(v, 'l')[0] + .5); return g, light('day', g), F.camat('S08', t)
INS = (-2.95, 5.95, -6.75)
cam_('S08', [(0, INS, (-3.52, 3.1, -4.42), 28), (3.5, (-2.97, 5.9, -6.70), (-3.52, 3.1, -4.42), 27)], .1)

@staged('S09')
def S09(t): # he wipes his hands, we only see the shoulders work. Then he looks at the envelope
    g = sets.setA('day', car={}); m = act('139_02', 1.0 + t * .6, (-.55, -4.75), -96); look(m, at=(-2.4, 3.2, -4.9) if t < 1.9 else L3((-2.4, 3.2, -4.9), (-4.3, 3.2, -4.7), E(t, 1.9, 2.3))); a = min(t, 2.4) * TAU * 1.1
    reach(m, 'r', (-1.25 + .10 * np.sin(a), 2.15 + .09 * np.cos(a), -5.0)); reach(m, 'l', (-1.2 - .10 * np.sin(a), 2.1 - .09 * np.cos(a), -4.45)); T = m['torso']; S = rot(0, 0, 1.6 * np.sin(a)); m['torso'] = M4(T[:3, :3] @ S, T[:3, 3])
    g.box((-1.25, 2.2, -4.72), (.5, .4, .6), (170, 150, 130), r=(10 + 20 * np.sin(a), 20, 30)); draw(g, m, 'marco', face='shut' if 2.3 < t < 2.42 else 'worry'); chain(g, m); return g, light('day', g), F.camat('S09', t)
cam_('S09', [(0, (-5.0, 4.9, -6.9), (-.55, 4.52, -4.95), 27), (4.0, (-4.8, 4.88, -6.85), (-.55, 4.52, -4.95), 27)], .12)

@staged('S10')
def S10(t): # the wrench pushes the envelope back until it touches the ring. Nothing moves any more
    g = sets.setA('day', car={}); x = -3.0 - 1.15 * E(t, .9, 2.1); v = vargohand(t, (-5.02, 3.42, -4.80)); look(v, at=(-.6, 4.6, -4.6), pitch=-12); m = act('139_02', 1.4 + t * .2, (-.55, -4.75), -90); look(m, at=(-4, 3.3, -4.5))
    reach(m, 'r', (x + 1.75 + .35 * (1 - E(t, .1, .7)), 3.45 + .5 * (1 - E(t, .1, .7)), -4.35)); draw(g, v, 'vargo'); draw(g, m, 'marco'); envl(g, x); tool(g, m, V([x + .45, 3.2 + .5 * (1 - E(t, .1, .6)), -4.5])); return g, light('day', g), F.camat('S10', t)
cam_('S10', [(0, INS, (-3.42, 3.1, -4.42), 28), (4.0, INS, (-3.60, 3.1, -4.42), 26)], .1)

@staged('S12')
def S12(t): # the giant pushes the lamp, Vargo walks round the cart to Marco, his arms hang, the face stays free under the brim
    g = sets.setA('day', car={}, lampswing=swing(t - 1.0))
    v = mix(mix(still('82_08', t * .4, (-6.0, -4.5), 92, a=1), arrive('16_34~calm', (-3.85, -5.35), 112, t, 3.6, 1.0, .72), E(t, .6, 1.25)), still('82_08', t * .4, (-3.85, -5.35), 106, a=1), E(t, 2.6, 3.5)); look(v, at=(-.6, 4.7, -6.0), pitch=-8)
    w = E(t, .8, 1.6); reachw(v, 'l', (v['torso'] @ V([-1.62, -1.15, .10, 1]))[:3], w)
    m = still('139_02', t * .6, (-.55, -5.75), -90 + 8 * E(t, 1.5, 3.0)); look(m, at=v['head'][:3, 3]); h = still('140_06', t * .3, (-3.4, -2.7), 182, 1.12); look(h, at=L3((-3.4, 6.6, -6), (-2.6, 3.0, -10), E(t, 1.15, 1.9)))
    reachw(h, 'r', L3((-2.25, 6.7, -4.6), (-3.3, 6.6, -4.6), E(t, .85, 1.1)), E(t, .3, .85) * (1 - E(t, 1.15, 1.9))); draw(g, m, 'marco', face='worry'); chain(g, m); draw(g, v, 'vargo'); draw(g, h, 'heavy'); return g, light('day', g), F.camat('S12', t)

cam_('S12', [(0, (-2.7, 9.15, -11.2), (-2.9, 3.6, -5.0), 40), (3.55, (-2.6, 9.10, -10.9), (-2.75, 3.6, -5.1), 39)], .12) # from the old wires he has just looked at: the hat goes round the cart to the red cap

@staged('S13')
def S13(t): # insert: chest, chain, nut. A finger with a gold ring lifts it, it rests, it slides off. No face, nothing near the throat
    g = sets.setA('day', car={}, lampswing=swing(START['S13'] + t - START['S12'] - 1.0)); m = still('139_02', t * .5, (-.55, -6.1), -98); T = m['torso']; at_ = lambda x, y, z: (T @ V([x, y, z, 1]))[:3]
    fall = cl((t - 2.2) / .12); q = E(t, .35, 1.05) * (1 - fall * fall); n = L3(at_(0, .33, -.60), at_(0, .56, -.86), q); draw(g, m, 'marco')
    for s in (-1, 1): bar(g, at_(s * .33, 1.0, -.44), n + V([0, .12, 0]), .035, .035, (200, 190, 160))
    g.cyl(n, .13, .07, (222, 176, 70), axis='x', n=6, em=.4)
    tip = n + V([-.05, -.17, .02]); low = V([-1.75, 2.75, -5.75]); H = L3(low, tip, E(t, .0, .75)) if t < 2.25 else L3(at_(0, .56, -.86) + V([-.05, -.17, .02]), low, E(t, 2.42, 3.2)); d = V([-1.05, -.55, .55]); d /= np.linalg.norm(d); r = np.cross([0, 1, 0], d); r /= np.linalg.norm(r); R_ = np.stack([r, np.cross(d, r), d], 1)
    g.box((0, 0, 0), (.34, .34, .6), SK['vargo'], M=M4(R_, H + d * .30), tile=.2); g.box((0, 0, 0), (.40, .40, 1.8), (238, 234, 224), M=M4(R_, H + d * 1.45), tile=.4); g.box((0, 0, 0), (.36, .36, .05), (214, 172, 64), M=M4(R_, H + d * .07), tile=.2, em=.2)
    return g, light('day', g), F.camat('S13', t)
cam_('S13', [(0, (-2.45, 4.02, -7.25), (-.98, 3.62, -6.22), 31), (2.6, (-2.42, 4.0, -7.22), (-.98, 3.66, -6.22), 30)], .1)

@staged('S14')
def S14(t): # he goes to the door, slower, comes round, looks at you
    g = sets.setA('day', car={}, lampswing=swing(t + 5.15)); v = mix(act('39_11~calm', 1.75 + t * 1.02, (-4.85, -6.1), 4, ref=1.75), still('82_08', t * .3, (-5.1, -3.1), 186, a=1), E(t, 2.2, 3.1))
    c = np.degrees(np.arctan2(-v['torso'][0, 2], -v['torso'][2, 2])); c = c if c < 60 else c - 360; hy = np.radians(c + np.clip(-173 - c, -75, 75)); hp = v['head'][:3, 3]
    lookw(v, E(t, 1.55, 2.05), at=(hp[0] + 22 * np.sin(hy), 4.4, hp[2] + 22 * np.cos(hy)), pitch=-15 + 22 * E(t, 2.35, 2.75) - 24 * E(t, 4.95, 5.35)); m = act('139_02', 2.8 + t * .15, (-.6, -5.6), -60); look(m, at=v['head'][:3, 3]); draw(g, m, 'marco', face='worry'); draw(g, v, 'vargo'); edge(g, 'S14', t)
    k = light('day', g); bo = .22 + 1.5 * max(0, -swing(t + 5.15) / 15.) * E(t, 1.9, 2.6); k['lights'].append(point((-4.75, 3.35, -5.3), (bo, .80 * bo, .55 * bo), 9, 0)); return g, k, F.camat('S14', t)

@staged('S15')
def S15(t): # the big hand on the switch. The lamp dies, they go to the car and get in, Marco stays, black in the bright door
    x = -.5 - 22 * E(t, 3.4, 6.5); on = t < .45; g = sets.setA('day', car=dict(x=x, lights=t > 2.9), lampon=on, lampswing=swing(t + 10.65)); m = still('139_02', t * .4, (-1.2, -4.9), 5); look(m, at=L3((1.6, 4.4, 9), (-9, 4.4, 12), E(t, 3.4, 4.4))); draw(g, m, 'marco')
    if t < 2.35: # he sits down into the dark of the back seat
        v = leave('16_31~calm', (-.2, 2.7), 22, t + .35, 1.0, 1.0, .55); q = E(t, 1.45, 2.3); s_ = dn(still('82_08', 0, (1.9, 9.2), 60, a=1), -1.9); v = mix(v, s_, q); draw(g, v, 'vargo')
    h = mix(still('140_06', t * .3, (-6.3, -1.3), 14, 1.12, a=0), leave('35_01~calm', (-6.3, -1.3), -28, t - .7, 1.12, .95, .35), E(t, .6, 1.0)); reachw(h, 'r', (-7.9, 4.4, -1.6), (1 - E(t, .55, 1.15)) * E(t, -.4, .35)); draw(g, h, 'heavy')
    k = light('day', g, lamp=on)
    if not on: k['amb'] = (.010, .010, .016)
    return g, k, F.camat('S15', t)

@staged('S16')
def S16(t_): # the wrench rattles on the nut until his other hand holds it still. Then he straightens up, his hands rest low on the fender
    t = t_ if t_ < 2.5 else t_ + .5; g = sets.setA('day', car=None); m = work(1.0, rattle=E(t, .9, 1.2) * (1 - E(t, 2.35, 2.6)), grip=E(t, 1.85, 2.45))
    up = mix(m, still('139_02', t * .4, (1.2, -6.75), 188, a=.6), E(t, 4.2, 5.1) * .62); reachw(up, 'r', (2.85, 1.85, -8.0), E(t, 4.0, 4.9)); reachw(up, 'l', L3((NUT[0] - .55, NUT[1] + .42, NUT[2] + 1.05), (-.30, 1.85, -8.0), E(t, 4.15, 5.0)), 1); m = up
    lookw(m, E(t, 4.5, 5.15), at=EYE, roll=6); draw(g, m, 'marco', face='shut' if 4.95 < t < 5.08 or 5.6 < t < 5.72 else 'worry' if t < 5.6 else 'soft'); chain(g, m, .05 * np.sin(t * 2.9))
    bar(g, hand(m, 'r') if t < 2.4 else V([NUT[0] - .4, NUT[1] + .4, NUT[2] + 1.0]), NUT, .12, .07, (176, 180, 186)); cam = F.camat('S16', t_); tip = fp(g, cam, NUT if t < 4.6 else L3(NUT, (.9, 2.9, -9.4), E(t, 4.6, 5.2))); k = light('day', g, torch=(tip, tuple(NUT), 22)); k['lights'].append(point((1.0, 3.55, -9.6), (.80, .72, .60), 7, 0)); return g, k, cam

@staged('S22')
def S22(t): # you run in, the heat stops you: you turn half away, one arm over the brow, and you step back
    n = int(cl((t - 2.0) / 1.9) * 12); dead = tuple(({3, 9} | set([5, 0, 8, 2, 11, 6, 1, 10, 4, 7][:n]))); g = sets.setA('night', shutter=4.5, dead=dead, fire=F.fl(t))
    y = mix(arrive('143_02~run', (.4, 7.0), 180, t, 2.35), still('139_02', t * .5, (.4, 7.0 + 1.6 * E(t, 1.0, 1.9)), 215), E(t, .85, 1.65)); sh = E(t, .85, 1.35); T = y['torso']; B_ = lambda x, yy, z: (T @ V([x, yy, z, 1]))[:3]
    reachw(y, 'l', B_(-.15, 1.75, -1.25), sh); lookw(y, sh, at=(2.5, 2.4, 0), pitch=-10); draw(g, y, 'you', extra='nohood'); return g, light('night', g, fl=F.fl(t)), F.camat('S22', t)

@staged('S29')
def S29(t): # outline before the window: the chain goes round the neck, from there straight to the hood
    g = sets.setB(phone=t < 2.4); y = still('140_06', t * .4, (.5, -2.2), 180, a=.0); a = hand(y, 'r'), hand(y, 'l'); H = y['head'][:3, 3]; T = y['torso']; B_ = lambda x, yy, z: (T @ V([x, yy, z, 1]))[:3]
    P_ = lambda s: [(0, a[0] if s > 0 else a[1]), (.9, B_(s * .55, 2.25, -.35)), (1.6, B_(s * .42, 1.45, .55)), (1.75, B_(s * .42, 1.45, .55)), (2.15, B_(s * .55, 2.05, .35)), (2.5, B_(s * .62, 2.05, -.35)), (3.2, B_(s * 1.55, -.9, -.45))]
    for s, w in ((1, 'r'), (-1, 'l')):
        L = P_(s); i = max(j for j in range(len(L)) if L[j][0] <= t + 1e-6); i = min(i, len(L) - 2); d = .04 * s; reachw(y, w, L3(L[i][1], L[i + 1][1], E(t + d, L[i][0], L[i + 1][0])), E(t, 0, .25) * (1 - E(t, 2.75, 3.2)))
    look(y, pitch=-16 * E(t, .3, .9) + 16 * E(t, 1.7, 2.2)); draw(g, y, 'you', extra='nohood' if t < 2.1 else None); return g, F.rl(g, 1.0 if t < 2.4 else 0), F.camat('S29', t)

# ------------------------------------------------------------------ PICTURE 5: he stands where his brother stood. 8 s, played to and fro
HOME = (20.0, [(0, (.6, 4.3, 39.4), (.6, 6.6, 0), 26), (20.0, (.6, 4.3, 39.4), (.6, 6.6, 0), 24)], .2)

# ------------------------------------------------------------------ places, black, words, faces, sounds. (shot, second in it)
at_ = lambda n, t: START[n] + t
PLACE = dict(S01='day', S17='dusk', S23='morning', S24='ashes', S25='ashes', S26='room', S28='room', S29='room', S30='tonight', **{'S%02d' % i: 'day' for i in range(2, 17)}, **{'S%02d' % i: 'fire' for i in range(18, 23)})
BLACK = [(0, 1.95, 0, 0), (START['S22'] + 4.2, START['S23'], .45, .4), (START['S25'] + 3.45, START['S26'], 0, 0)]
LIDS = [(at_('S30', 4.24), at_('S30', 4.32), at_('S30', 4.50))]
WORDS = [('S01', 1.0, 1.95, 'M1_MARCO_01', None, None), ('S02', 4.0, 6.2, 'M1_MARCO_02', 'marco', None), ('S05', 1.2, 3.6, 'M1_MARCO_03', 'marco', None), ('S08', 1.0, 3.4, 'M1_VARGO_01', 'vargo', None), ('S09', .6, 3.2, 'M1_MARCO_04', 'marco', None), ('S10', 2.3, 3.9, 'M1_MARCO_05', 'marco', None),
         ('S11', 2.6, 4.0, 'M1_VARGO_02', 'vargo', None), ('S11', 4.4, 5.9, 'M1_VARGO_03', 'vargo', None), ('S16', 2.7, 4.5, 'M1_MARCO_06', 'marco', None), ('S16', 5.4, 7.0, 'M1_MARCO_07', 'marco', None), ('S24', 3.3, 4.9, 'M1_MARCO_08', None, 'head'), ('S26', .5, 3.2, 'L_C1', None, 'caption')]
FACES = [('S01', 0, 'marco', 'open', 'rest'), ('S01', 0, 'vargo', 'open', 'hard'), ('S01', 0, 'heavy', 'narrow', 'rest'), ('S01', 0, 'driver', 'open', 'rest'), ('S01', 0, 'you', 'open', 'rest'),
         ('S02', 3.4, 'marco', 'narrow', 'rest'), ('S02', 4.05, 'marco', 'shut', 'rest'), ('S02', 4.17, 'marco', 'open', 'rest'), ('S03', 3.05, 'marco', 'shut', 'rest'), ('S03', 3.18, 'marco', 'worry', 'hard'),
         ('S05', 1.9, 'marco', 'shut', 'rest'), ('S05', 2.02, 'marco', 'worry', 'hard'), ('S09', 2.3, 'marco', 'shut', 'rest'), ('S09', 2.42, 'marco', 'worry', 'hard'), ('S16', 4.45, 'marco', 'shut', 'rest'), ('S16', 4.57, 'marco', 'worry', 'rest'), ('S16', 5.1, 'marco', 'shut', 'rest'), ('S16', 5.22, 'marco', 'open', 'rest')]
E_, CAR_, CART_, DOOR_, BENCH_ = (1.5, 3.0, -10.1), (-.5, 2, 10.2), (-3.4, 3, -4.4), (0, 6, -.7), (1.0, 3, -9)
HITS = []
def h(n, name, loud, ts, at=None, fall=1): [HITS.append((round(at_(n, t), 3), name, loud * fall ** i, at)) for i, t in enumerate(ts)]
h('S01', 'ratchet', .45, (.25, .70, 1.15), E_); h('S01', 'wrench_slip', .5, (1.62,), E_); h('S01', 'torch_click', .35, (1.95,)); h('S02', 'nut_creak', .25, (.6, 2.1), E_)
h('S03', 'zip_cut', .4, (.62,), BENCH_); h('S03', 'metal_down', .35, (1.78,), BENCH_); h('S03', 'car_arrive', .5, (2.2,), CAR_); h('S04', 'car_ticks', .12, (1.15,), CAR_); h('S04', 'car_door_open', .45, (1.6,), CAR_); h('S04', 'boot_heavy', .35, (2.33, 2.68), (-1.5, 0, 8))
h('S05', 'car_door_shut', .4, (1.0,), CAR_); h('S05', 'torch_click', .3, (1.1,)); h('S06', 'rolldoor_up', .8, (.7,), DOOR_); h('S06', 'rolldoor_bang', 1.0, (1.12,), DOOR_)
h('S07', 'boot_heel', .35, (.3, .85, 1.4, 1.95, 2.5, 3.05, 3.6, 4.15), (-4.5, 0, -2)); h('S07', 'boot_giant', .4, (.6, 1.4, 2.3), (-3.4, 0, 0)); h('S08', 'envelope_down', .3, (.75,), CART_); h('S08', 'ring_tap', .35, (2.31, 2.73, 3.15), CART_)
h('S09', 'rag', .12, (0,), (-1.4, 3.5, -5)); h('S10', 'steel_slide', .3, (.2, .9), CART_); h('S10', 'ring_touch', .3, (2.15,), CART_); h('S12', 'boot_heel', .35, (.8, 1.5, 2.2, 2.9), (-5, 0, -5.3))
h('S12', 'cord_creak', .25, [1.0 + .925 * i for i in range(12)], (-3.4, 9.6, -5.2), .92); h('S13', 'chain_thin', .2, (.2,), (-1.8, 4, -5.5)); h('S13', 'tink', .3, (2.32,), (-1.8, 4, -5.5)); h('S14', 'breath_out', .12, (5.2,))
h('S15', 'main_switch', .7, (.45,), (-7.95, 4.4, -1.6)); h('S15', 'boot_heel', .35, (.8, 1.35, 1.9), (-1, 0, 3)); h('S15', 'car_door_shut', .4, (2.3, 2.7), CAR_); h('S15', 'car_start', .4, (2.9,), CAR_); h('S15', 'car_leave', .5, (3.4,), CAR_)
h('S16', 'main_switch', .4, (0,), (-7.95, 4.4, -1.6)); h('S16', 'wrench_rattle', .35, (.9,), E_); h('S17', 'rolldoor_down', .5, (2.4,), DOOR_); h('S19', 'steps_wet', .3, (.1, .45), (10, 0, 24)); h('S19', 'bag_drop', .5, (1.03,), (10, 0, 25)); h('S19', 'can_roll', .35, (1.05, 1.18), (9.6, 0, 24.5)); h('S19', 'steps_wet', .4, (1.8, 2.08, 2.35, 2.6), (9, 0, 24))
h('S20', 'car_pass_wet', .55, (0,), (-1, 2, 25.4)); h('S20', 'ring_tap', .3, (1.2, 1.62, 2.04), (-1, 3, 27)); h('S20', 'window_motor', .15, (1.6,), (-1, 3, 27)); h('S21', 'steps_wet', .35, (2.8, 3.11, 3.42, 3.73, 4.04, 4.35), (10, 0, 20)); h('S22', 'steps_wet', .35, (.28, .59, .9), (10, 0, 20))
h('S22', 'heat_gust', .7, (.8,), (0, 4, 0)); h('S22', 'letter_dies', .3, [2.16 + i * .15875 for i in range(9)], (1.95, 11.3, 7.4)); h('S24', 'torch_click', .3, (0,)); h('S24', 'steps_ash', .3, (.6, 1.8, 2.7)); h('S25', 'chain_ash', .3, (.9,)); h('S25', 'torch_click', .35, (3.45,))
h('S26', 'phone_on_wood', .5, (3.9,), (1.2, 2, -2.4)); h('S26', 'cup_rattle', .3, (3.95, 4.5), (.65, 2.2, -3)); h('S28', 'message', .3, (.5, 3.9)); h('S28', 'buzz_hand', .4, (3.9,)); h('S29', 'chain_thin', .2, (.55,)); h('S29', 'clasp', .25, (1.46,)); h('S29', 'hood', .2, (1.767,))
click = at_('S15', .45); end = B.TOTAL
LONG = [dict(name='garage', a=0, b=click, loud=.2, i=.1, duck=(START['S11'], START['S12'], .5)), dict(name='far_engine', a=5, b=at_('S03', 2.2), loud=.16, i=1.5, o=.4, grow=.15, at=(-40, 2, 20)), dict(name='breath', a=START['S07'], b=at_('S14', 2.5), loud=.1, i=.6), dict(name='garage', a=START['S16'], b=START['S17'], loud=.2, i=.05, o=.2),
        dict(name='evening', a=START['S17'], b=START['S18'], loud=.18, i=.2), dict(name='rain', a=at_('S17', 1.4), b=START['S18'], loud=.05, i=2), dict(name='rain', a=at_('S18', .6), b=at_('S22', 4.2), loud=.55, i=2, o=.5), dict(name='fire', a=at_('S18', .6), b=at_('S22', 4.2), loud=.7, i=2, o=.5, at=(0, 3, -10)),
        dict(name='morning', a=START['S23'], b=at_('S25', 3.45), loud=.15, i=.6, o=.05), dict(name='room', a=START['S26'], b=START['S30'], loud=.25, i=.3)]

def write():
    import write as W; W.FIX = straight
    # the home picture is one more track
    CAM['HOME'] = (8.0, HOME[1], .2); F.ORDER.append('HOME'); START['HOME'] = 0.; B.ORDER is F.ORDER
    def home(t): g = W.NG(); y = still('140_06', t * .35, (-.4, -1.6), 0, a=0); look(y, at=(.6, 4.4, 30)); F.draw(g, y, 'you'); return g, None, None
    SH['HOME'] = F.SH['HOME'] = home
    J = W.pack(W.bake()); F.ORDER.remove('HOME'); del CAM['HOME']; del START['HOME']
    W.shots(PLACE, BLACK, LIDS, HOME); W.subs([(at_(n, a), at_(n, b), i, w, wh) for n, a, b, i, w, wh in WORDS], [(at_(n, t), w, e, m) for n, t, w, e, m in FACES]); W.cues(LONG, HITS); W.samples([j for j in J if j['shot'] != 'HOME'])
def check(limit=9.):
    import write as W; W.FIX = straight
    T_ = W.bake(); bad = []; tw = {}
    for (n, w), fr in T_.items():
        ks = sorted(fr); A = np.array([[fr[i][p][:3, 3] for p in W.P] for i in ks]); v = np.diff(A, axis=0) * 30; ac = np.linalg.norm(np.diff(v, axis=0), axis=2)
        if len(ac) and ac.max() > limit: q = np.unravel_index(ac.argmax(), ac.shape); bad.append((round(float(ac.max()), 1), n, w, round((ks[0] + q[0]) / 30, 2), W.P[q[1]]))
        for i in ks:
            r = fr[i]; a = yawof(r['torso']); m = abs(np.mean([wrap(yawof(r[q]) - a) for q in ('rl', 'll')])); tw[(n, w)] = max(tw.get((n, w), 0), m)
    print('jumps (studs/s from picture to picture):', sorted(bad, reverse=True)[:20]); print('chest against legs over 6 degrees:', {k: round(float(v), 1) for k, v in tw.items() if v > 6})
if __name__ == '__main__':
    c = sys.argv[1]
    if c == 'write': write()
    if c == 'check': check()
    if c == 'sheet':
        J = [a.split('@') for a in sys.argv[3:]]; k = 3 if len(J) > 2 else len(J); W, H = 660, 300; s = 440 if len(J) > 4 else 660; o = Image.new('RGB', ((s + 4) * k, (s * 5 // 11 + 4) * ((len(J) + k - 1) // k)), (60, 60, 60))
        for i, j in enumerate(J): im = F.frame(j[0], float(j[1]), W, H, text=False).resize((s, s * 5 // 11), Image.LANCZOS); ImageDraw.Draw(im).text((5, 1), ' '.join(j), fill=(255, 220, 80), font=F.F2); o.paste(im, ((i % k) * (s + 4), (i // k) * (s * 5 // 11 + 4)))
        o.save(sys.argv[2])
    if c == 'video':
        import subprocess; T0, T1, fps = float(sys.argv[3]), float(sys.argv[4]), int(sys.argv[5]); W, H = 660, 300; p = subprocess.Popen(['ffmpeg', '-y', '-loglevel', 'error', '-f', 'rawvideo', '-pix_fmt', 'rgb24', '-s', '%dx%d' % (W, H), '-r', str(fps), '-i', '-', '-c:v', 'libx264', '-pix_fmt', 'yuv420p', '-crf', '23', '-preset', 'veryfast', sys.argv[2]], stdin=subprocess.PIPE)
        for i in range(int(round((T1 - T0) * fps))): n, t = F.at(T0 + i / fps); im = Image.new('RGB', (W, H), (0, 0, 0)) if n is None else F.frame(n, t, W, H); p.stdin.write(im.tobytes())
        p.stdin.close(); p.wait()
