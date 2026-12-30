"""car.py: the black car of the opening film and the man who gets out of it, made in Blender. Writes src/shared/CutData3.lua (the same form as CutData: six blocks a track, 30 pictures a second)
    python3 car.py [write] [--blend OUT.blend]      without "write" it only checks: does anything go through anything, does a block jump
Owner, 30 Dec 2026: "do the car driving and that mf getting out of car with good animations. study. do it in blender", "make car bigger if u need to", "no bugs or clipping thro walls or cars".
What it is built on
  car: a real path (the rear wheels follow it, the front wheels steer, so nothing slides sideways), speed out of a braking curve, the body on springs: it dives when it brakes, rocks back when it stands, leans in the bend
  man: stand-up recordings 13_05 and 14_31 (CMU): the chest leans 35 to 50 degrees forward 0.4 s BEFORE the hips leave the seat, is deepest when they leave it and comes up over 0.8 s with 2 degrees too much. He is 55: 1.3 times slower
  order of getting out (studies of car egress, 1.4 to 3 s for a young man in a hurry): door, outer boot to the ground, chest and head out under the roof, weight over the boot, up, second boot, away from the door, door shut
Tracks: ARR car | OUT car, vargo | GO car. A car = body, rear door toward the shop, wheels FL FR RL RR. Shop space: x along the street, z away from the shop, pavement y 0 to z 15.6, road y -0.6"""
import json, math, os, sys
HERE = os.path.dirname(os.path.abspath(__file__)); VENV = os.environ.get("KIT_PYTHON", "/tmp/claude-0/s/397983799441/scratchpad/bl/venv/bin/python")
try: import bpy
except ImportError:
    if sys.executable == VENV: raise
    os.execv(VENV, [VENV] + sys.argv)
sys.path[:0] = [HERE, HERE + "/../../tools"]
import numpy as np, meshes
from mathutils import Vector, Matrix
from mathutils.bvhtree import BVHTree
FPS, K, ROAD = 30, 1.4, -.6  # K = the car is so much bigger than the model
CAR = os.environ.get("HIT_CAR", "/tmp/claude-0/s/397983799441/scratchpad/hit/m1/build/models/things/M_BlackCar.fbx")
V = lambda *a: np.array(a, float)
def soft(t, a, b): u = min(1, max(0, (t - a) / (b - a))); return u * u * (3 - 2 * u)
def R(axis, deg): return np.array(Matrix.Rotation(math.radians(deg), 3, axis))
def M4(r, p): m = np.eye(4); m[:3, :3] = r; m[:3, 3] = p; return m
# ------------------------------------------------------------------ the car
AX = {"FL": V(-2.42, 1.08, -4.72) * K, "FR": V(2.42, 1.08, -4.72) * K, "RL": V(-2.42, 1.08, 4.55) * K, "RR": V(2.42, 1.08, 4.55) * K}
REAR, BASE, RAD = 4.55 * K, (4.55 + 4.72) * K, 1.08 * K
HINGE = V(2.75, 1.7, .66) * K
PARK = V(-2.4, ROAD, 20.25)  # middle of the car when it stands
def quint(u): u = min(1, max(0, u)); return u ** 3 * (10 - 15 * u + 6 * u * u)
class Path:  # z over x of the rear axle, the car drives toward -x
    def __init__(s, x0, x1, z0, z1, ease=1): s.a = (x0, x1, z0, z1); s.ease = ease
    def z(s, x): x0, x1, z0, z1 = s.a; u = min(1, max(0, (x0 - x) / (x0 - x1))); return z0 + (z1 - z0) * quint(1 - (1 - u) ** s.ease)
def springs(acc, side, dt, w=2 * math.pi * 1.25, zeta=.26):  # pitch, roll, heave of the body
    p = r = h = pv = rv = hv = 0; out = []
    for i, (a, b) in enumerate(zip(acc, side)):
        for _ in range(4):
            e = dt / 4; pv += (-2 * zeta * w * pv - w * w * (p - (.2 if a < 0 else .13) * a)) * e; p += pv * e; rv += (-2 * zeta * w * rv - w * w * (r - .16 * b)) * e; r += rv * e; hv += (-2 * zeta * w * hv - w * w * (h + .0028 * abs(a))) * e; h += hv * e
        out.append((p, r, h))
    return out
def ride(path, xEnd, speeds, dt=1 / FPS / 8, first=False):
    """speeds = function of the time -> v. first: xEnd is where it begins. gives per picture: rear axle x, steer angle, pitch roll heave, way"""
    n = int(round(speeds.T / dt)); v = np.array([speeds(i * dt) for i in range(n + 1)]); s = np.concatenate([[0], np.cumsum((v[1:] + v[:-1]) / 2 * dt)])
    X = np.linspace(150, -190, 34001); Z = np.array([path.z(x) for x in X]); L = np.concatenate([[0], np.cumsum(np.hypot(np.diff(X), np.diff(Z)))]); at = np.interp(xEnd, X[::-1], L[::-1]); l = at + s if first else at - s[-1] + s
    x = np.interp(l, L, X); z = np.interp(l, L, Z); dx, dz = np.gradient(X, L), np.gradient(Z, L); hd = np.unwrap(np.arctan2(dz, -dx)); ku = np.gradient(hd, L); h = np.interp(l, L, hd); k = np.interp(l, L, ku); steer = np.degrees(np.arctan(BASE * k))
    acc = np.gradient(v, dt); body = springs(acc, v * v * k, dt); return [dict(x=x[i], z=z[i], head=np.degrees(h[i]), steer=steer[i], body=body[i], way=s[i] - (0 if first else s[-1]), v=v[i], a=acc[i]) for i in range(0, n + 1, 8)]
def blocks(q, door=0.0, more=(0, 0, 0)):
    """six matrices of the car. head = degrees to the road side (+z) while it drives to -x"""
    yaw = 90 + q["head"]; base = M4(R("Y", yaw), (0, 0, 0)); fwd = base[:3, :3] @ V(0, 0, -1); mid = V(q["x"], ROAD, q["z"]) + fwd * REAR; base[:3, 3] = mid
    p, r, h = (a + b for a, b in zip(q["body"], more)); c = V(0, 1.6, 0); sus = M4(np.eye(3), (0, h, 0)) @ M4(np.eye(3), c) @ M4(R("X", p) @ R("Z", r), (0, 0, 0)) @ M4(np.eye(3), -c); B = base @ sus
    D = B @ M4(R("Y", door), HINGE); W = [base @ M4((R("Y", q["steer"]) if n[0] == "F" else np.eye(3)) @ R("X", -np.degrees(q["way"] / RAD)), AX[n]) for n in ("FL", "FR", "RL", "RR")]; return [B, D] + W
class Brake:  # 27 studs a second are 35 km/h. It rolls, brakes hard and even, lets go only at the very end: so the nose goes down and comes back up
    T = 3.45
    def __init__(s): d = 1 / 960; n = int(s.T / d); v, o = 0, [0]; prof = lambda t: 1.5 + 13.6 * soft(t, 1.35, 1.75) * (1 - .35 * soft(t, 2.9, 3.4)); [o.append(o[-1] + prof(s.T - (i + .5) * d) * d) for i in range(n)]; s.v = np.array(o[::-1]); s.d = d
    def __call__(s, t): return float(np.interp(t, np.arange(len(s.v)) * s.d, s.v))
class Pull:  # away from the curb: first soft, then with weight
    T = 4.2
    def __call__(s, t): u = max(0, t - .35); return 11.5 * (u - .55 * (1 - math.exp(-u / .55)))
STAND = dict(x=PARK[0] + REAR, z=PARK[2], head=0, steer=0, body=(0, 0, 0), way=0)
def follow(path, xFront, speeds, dt=1 / FPS / 8):
    """the front wheels go along the path, the rear ones are pulled behind them as on every car"""
    n = int(round(speeds.T / dt)); v = np.array([speeds(i * dt) for i in range(n + 1)]); X = np.linspace(200, -60, 26001); Z = np.array([path.z(x) for x in X]); L = np.concatenate([[0], np.cumsum(np.hypot(np.diff(X), np.diff(Z)))]); s = np.concatenate([[0], np.cumsum((v[1:] + v[:-1]) / 2 * dt)]); l = np.interp(xFront, X[::-1], L[::-1]) - s[-1] + s
    fx, fz = np.interp(l, L, X), np.interp(l, L, Z); rx, rz = fx[0] + BASE, fz[0]; q = []
    for i in range(n + 1):
        d = np.hypot(fx[i] - rx, fz[i] - rz); rx, rz = fx[i] - (fx[i] - rx) / d * BASE, fz[i] - (fz[i] - rz) / d * BASE; q.append((rx, rz, math.atan2(fz[i] - rz, -(fx[i] - rx))))
    q = np.array(q); hd = np.unwrap(q[:, 2]); dz = np.arctan2(np.gradient(Z, L), -np.gradient(X, L)); steer = np.interp(l, L, np.unwrap(dz)) - hd; w = np.concatenate([[0], np.cumsum(np.hypot(np.diff(q[:, 0]), np.diff(q[:, 1])))]); yawr = np.gradient(hd, dt); acc = np.gradient(v, dt); body = springs(acc, v * yawr, dt)
    return [dict(x=q[i, 0], z=q[i, 1], head=np.degrees(hd[i]), steer=np.degrees(steer[i]), body=body[i], way=w[i] - w[-1], v=v[i], a=acc[i]) for i in range(0, n + 1, 8)]
def arr():
    out = follow(Path(74, 6, 30.5, PARK[2], 1.35), PARK[0] - 4.72 * K, Brake()); last = out[-1]; STAND.update(x=last["x"], z=last["z"], head=last["head"], steer=last["steer"]); last = out[-1]; rest = springs([0] * 400, [0] * 400, 1 / FPS); p, r, h = last["body"]; w, z = 2 * math.pi * 1.25, .26
    for i in range(1, 46): t = i / FPS; f = math.exp(-z * w * t) * math.cos(w * t); out.append(dict(last, body=(p * f, r * f, h * f)))  # it stands, the body swings out
    return [blocks(q) for q in out], out
def go():
    out = ride(Path(PARK[0] + REAR - .5, PARK[0] + REAR - 38, PARK[2], 29.5), PARK[0] + REAR, Pull(), first=True); h0 = STAND['head']
    for i, q in enumerate(out):  # the wheels turn before it rolls
        t = i / FPS; nxt = out[min(len(out) - 1, i + 14)]["steer"] if q["v"] < 1 else q["steer"]; q["steer"] = nxt * soft(t, .05, .5) if t < .6 else q["steer"] * soft(t, .3, .9) + nxt * (1 - soft(t, .3, .9)); q["head"] += h0 * (1 - soft(q["way"], 0, 12)); q["z"] += (STAND["z"] - PARK[2]) * (1 - soft(q["way"], 0, 12))
    return [blocks(q) for q in out], out
# ------------------------------------------------------------------ the man, keyed on controls in Blender
KEYS = json.load(open(HERE + "/car_out.json"))
def curves():
    """every control is an F-curve of one Blender object: soft handles, nothing overshoots by itself"""
    o = bpy.data.objects.new("CTRL_vargo", None); bpy.context.scene.collection.objects.link(o); C = {}
    for name, rows in KEYS["man"].items():
        if name.startswith("foot"):  # a boot comes down straight and leaves straight: on the ground it never slides
            new = []
            for a, b in zip(rows, rows[1:] + [None]):
                new.append(a)
                if b and a[2] == 0 and b[2] > 0: new.append([a[0] + .06, a[1], .09, a[3]])
                if b and b[2] == 0 and a[2] > 0: new.append([b[0] - .07, b[1], .10, b[3]])
            rows = new
        n = len(rows[0]) - 1
        for c in range(n):
            pn = f"{name}{('xz' if n == 2 else 'xyz')[c] if n > 1 else ''}"; o[pn] = 0.0
            for row in rows: o[pn] = float(row[c + 1]); o.keyframe_insert(f'["{pn}"]', frame=row[0] * FPS)
    from bpy_extras import anim_utils
    ad = o.animation_data; bag = anim_utils.action_ensure_channelbag_for_slot(ad.action, ad.action_slot)
    for f in bag.fcurves:
        for k in f.keyframe_points: k.interpolation = "BEZIER"; k.handle_left_type = k.handle_right_type = "AUTO_CLAMPED"
        f.update(); C[f.data_path[2:-2]] = f
    return C
def man(C, t):
    g = lambda n: C[n].evaluate(t * FPS); v = lambda n: V(g(n + "x"), g(n + "y"), g(n + "z"))
    H = v("hip"); bx, bz = math.radians(g("bowx")), math.radians(g("bowz")); an = math.hypot(bx, bz); T = (np.array(Matrix.Rotation(an, 3, Vector((-bz, 0, -bx)))) if an > 1e-6 else np.eye(3)) @ R("Y", g("yaw")); torso = M4(T, H + T @ V(0, 1, 0)); N = H + T @ V(0, 2, 0); up = min(1, max(0, g("level"))); q = Matrix(T.tolist()).to_quaternion().slerp(Matrix(R("Y", g("yaw")).tolist()).to_quaternion(), up); h = np.array(q.to_matrix()) @ R("Y", g("turn")) @ R("X", -g("nod")); out = [torso, M4(h, N + h @ V(0, .5, 0))]
    for s, side in (("R", 1), ("L", -1)):
        S = H + T @ V(1.5 * side, 1.5, 0); hang = S + V(0, -1.5, 0) + T @ V(.10 * side, 0, 0); w = g("grab" + s); goal = v("hand" + s); mine = g("mine" + s) if "mine" + s in C else 0; goal = goal * (1 - mine) + (H + T @ v("loc" + s)) * mine if mine else goal; P = hang * (1 - w) + goal * w; a = P - S; a /= np.linalg.norm(a); u = -a; r = T[:, 0] - u * (T[:, 0] @ u); r /= np.linalg.norm(r); out.append(M4(np.stack([r, u, np.cross(r, u)], 1), S + a * .5))
    for s, side in (("R", 1), ("L", -1)):
        J = H + T @ V(.5 * side, 0, 0); F = v("foot" + s); u = J - F; long_ = np.linalg.norm(u); u /= long_; y = g("toe" + s); r = R("Y", y) @ V(1, 0, 0); r = r - u * (r @ u); r /= np.linalg.norm(r); e = np.cross(u, V(0, 1, 0)); w = soft(np.linalg.norm(e), .55, .85)  # a leg that lies: one side flat down
        if w > 0: e /= np.linalg.norm(e); e = e if e @ r > 0 else -e; r = r * (1 - w) + e * w; r = r - u * (r @ u); r /= np.linalg.norm(r)
        m = M4(np.stack([r, u, np.cross(r, u)], 1), F + u); low = min((m @ np.array([a * .5, -1, b * .5, 1]))[1] for a in (-1, 1) for b in (-1, 1)); m[1, 3] += max(0, (0 if F[2] < 15.7 else ROAD) - low); out.append(m); GAP[s] = long_
    return out
GRIP = V(-.98, -.32, -1.3)  # his hand under the front of the brim, seen from the middle of the hat
def turn(A, B, k): return np.array(Matrix(A.tolist()).to_quaternion().slerp(Matrix(B.tolist()).to_quaternion(), k).to_matrix())
def hat(f, k):
    """middle of the hat. It never leaves his left hand: 1 = before his belly, the crown away from him · 0.5 = upright before his face · from there it goes down over the hair like a lid · 0 = on his head"""
    k = min(1, max(0, k)); on = f[1] @ M4(np.eye(3), (0, .59, 0)); H = (f[3] @ np.array([0, -1, 0, 1]))[:3]
    if k <= 0: return on
    q = on[:3, :3] @ R("X", -80 * min(1, k * 2)); lid = H - q @ GRIP; w = soft(k, 0, .2); lid = on[:3, 3] * (1 - w) + lid * w
    if k <= .5: return M4(q, lid)
    b = f[3] @ M4(R("X", -78), (.12, -1.12, -.62)); w = soft(k, .5, 1); return M4(turn(q, b[:3, :3], w), lid * (1 - w) + b[:3, 3] * w)
GAP = {}
BOX = {"torso": (1.0, 1.0, .56), "arm": (.52, 1.0, .54), "leg": (.51, 1.0, .55), "head": (.6, .6, .6)}
def cube(m, half, at=(0, 0, 0), less=float(os.environ.get('HIT_LESS', .04))):
    P = np.array([[x, y, z] for x in (-1, 1) for y in (-1, 1) for z in (-1, 1)], float) * (np.array(half) - less) + at; T = [(0, 1, 3), (0, 3, 2), (4, 6, 7), (4, 7, 5), (0, 4, 5), (0, 5, 1), (2, 3, 7), (2, 7, 6), (0, 2, 6), (0, 6, 4), (1, 5, 7), (1, 7, 3)]
    return P @ m[:3, :3].T + m[:3, 3], T
def bodies(B, h=None): # what must not touch the car
    out = {n: cube(B[i], BOX[k]) for i, (n, k) in enumerate((("chest", "torso"), ("head", "head"), ("right arm", "arm"), ("left arm", "arm"), ("right leg", "leg"), ("left leg", "leg")))}
    h = hat(B, 0) if h is None else h; out["brim"] = cube(h, (.98, .06, 1.16), (0, -.17, 0), .02); out["crown"] = cube(h, (.52, .22, .6), (0, .03, 0), .02); return out
g_ = np.linspace(-1, 1, 5); RIND = np.array([(x, y, z) for x in g_ for y in np.linspace(-1, 1, 9) for z in g_ if max(abs(x), abs(z)) == 1 or abs(y) == 1])
a_ = np.linspace(0, 2 * math.pi, 24, False); HATP = np.array([(r * .98 * math.cos(a), y, r * 1.16 * math.sin(a)) for a in a_ for r, y in ((1, -.12), (.75, -.17), (.53, -.1), (.5, .2))])
def deep(P, m, half): Q = (P - m[:3, 3]) @ m[:3, :3]; return np.clip((np.array(half) - np.abs(Q)).min(1), 0, None)  # how far each point is inside a box
def own(B, h, k):
    """his arms and his hat against himself: how deep (studs) each goes in. The top of an arm may touch the chest at the shoulder, like every R6 arm"""
    o = {}; T, H = B[0], B[1]
    for n, i, j in (("right arm", 2, 3), ("left arm", 3, 2)):
        A = RIND * (.5, 1, .5) @ B[i][:3, :3].T + B[i][:3, 3]; low = RIND[:, 1] < .25; Q = (A - T[:3, 3]) @ T[:3, :3]
        o[n, "chest"] = deep(A[low], T, (.97, 1, .5)).max(); o[n, "head"] = deep(A, H, (.55, .55, .55)).max(); back = (np.abs(Q[:, 1]) < 1) & (Q[:, 2] > .5); o[n, "out of his back"] = max(0, (.8 - np.abs(Q[back, 0])).max()) if back.any() else 0
    if k > 0:
        X = HATP @ h[:3, :3].T + h[:3, 3]; o["hat", "chest"] = deep(X, T, (1, 1, .5)).max(); o["hat", "right arm"] = deep(X, B[2], (.5, 1, .5)).max()
        if k > .45: o["hat", "head"] = deep(X, H, (.55, .55, .55)).max()
    return o
MESH = {m["name"]: m["pos"] * K for m in meshes.read_fbx(CAR)}
def solid(names, m, off=(0, 0, 0)): P = np.concatenate([MESH[n] for n in names]).reshape(-1, 3) - np.array(off); return P @ m[:3, :3].T + m[:3, 3], np.arange(len(P)).reshape(-1, 3).tolist()
SHELL = [n for n in MESH if n not in ("DoorRR", "WinRR", "Inside", "Plates") and not n.startswith(("Wheel", "Win", "Glass"))] + ["WinQ", "GlassB", "GlassF", "WinRL", "WinFR", "WinFL"]
HAT, HATK = [], []
def clip(F, C6, frames, step=1):
    bad = {}
    for i in frames[::step]:
        b = min(i, len(C6) - 1); car = BVHTree.FromPolygons(*solid(SHELL, C6[b][0])); door = BVHTree.FromPolygons(*solid(["DoorRR", "WinRR"], C6[b][1], HINGE)); wheel = BVHTree.FromPolygons(*(lambda q: q)(solid(["WheelRR"], C6[b][5], AX["RR"])))
        for n, (P, T) in bodies(F[i], HAT[i] if len(HAT) == len(F) else None).items():
            t = BVHTree.FromPolygons(P.tolist(), T)
            for w, q in (("car", car), ("door", door), ("wheel", wheel)):
                c = len(t.overlap(q))
                if c:
                    bad.setdefault((n, w), []).append(round(i / FPS, 2))
                    if "where" in sys.argv: X = (solid(SHELL, C6[b][0]) if w == "car" else solid(["DoorRR", "WinRR"], C6[b][1], HINGE))[0].reshape(-1, 3, 3)[[k[1] for k in t.overlap(q)]] if w != "wheel" else np.zeros((1, 3, 3)); print("   %.2f %s %s" % (i / FPS, n, w), "x %.1f..%.1f y %.1f..%.1f z %.1f..%.1f" % tuple(np.stack([X.min((0, 1)), X.max((0, 1))], 1).ravel()))
            low = P[:, 1].min(); edge = -.05 if P[:, 2].min() < 15.6 else ROAD - .05
            if n.endswith("leg") and low < edge - .04: bad.setdefault((n, "ground"), []).append(round(i / FPS, 2))
    return bad
def span(l): a = [l[0]]; o = []; [(a.append(x) if x - a[-1] < .11 else (o.append((a[0], a[-1])), a.__setitem__(slice(None), [x]))) for x in l[1:]]; o.append((a[0], a[-1])); return o
def outs(keys=None):
    global KEYS
    keep, KEYS = KEYS, keys or KEYS
    try: return _outs()
    finally: KEYS = keep
def _outs():
    HAT.clear(); HATK.clear(); C = curves(); W = KEYS["slow"]; T = KEYS["len"] * W; n = int(T * FPS) + 1; D = KEYS["door"]; F, G, gap = [], [], {"R": [], "L": []}; dc = np.array([d[1] for d in D], float); dt = np.array([d[0] for d in D], float)
    door = [hermite(dt, dc, i / FPS / W) for i in range(n)]; imp = [0] * n; w, z = 2 * math.pi * 1.25, .26
    def rock(t):  # the body of the car answers: his weight goes to the edge and off, the door slams
        o = 0.0
        for at, amp in KEYS["rock"]:
            if t > at: o += amp * math.exp(-z * w * (t - at)) * math.sin(w * (t - at))
        return o + (.45 * soft(t, *KEYS["sits"]) if "sits" in KEYS else 0) + KEYS["load"] * (soft(t, .5, 1.3) - soft(t, 1.7, 2.3))
    for i in range(n):
        t = i / FPS / W; F.append(man(C, t)); HATK.append(C["hat"].evaluate(t * FPS)); HAT.append(hat(F[-1], HATK[-1])); r = rock(t); G.append(blocks(STAND, door[i], (0, -r, -.02 * r))); [gap[s].append(GAP[s]) for s in "RL"]
    return F, G, gap
def hermite(x, y, t):  # through all points without a stop in between, flat at both ends, never beyond its neighbours
    t = min(x[-1], max(x[0], t)); i = int(np.clip(np.searchsorted(x, t, "right") - 1, 0, len(x) - 2)); d = np.diff(y) / np.diff(x); m = np.zeros(len(x))
    for k in range(1, len(x) - 1): m[k] = 0 if d[k - 1] * d[k] <= 0 else 2 / (1 / d[k - 1] + 1 / d[k])
    h = x[i + 1] - x[i]; u = (t - x[i]) / h; return (2 * u ** 3 - 3 * u * u + 1) * y[i] + (u ** 3 - 2 * u * u + u) * h * m[i] + (-2 * u ** 3 + 3 * u * u) * y[i + 1] + (u ** 3 - u * u) * h * m[i + 1]
def report(F, G, gap):
    n = len(F); bad = clip(F, G, list(range(n))); [print("CLIP %-10s %-6s %s" % (a, b, " ".join("%.2f-%.2f" % s for s in span(l)))) for (a, b), l in sorted(bad.items())]
    if len(HAT) == n: ow = [own(f, h, k) for f, h, k in zip(F, HAT, HATK)]; [print("SELF %-9s %-15s %.2f deep  %s" % (*q, max(o.get(q, 0) for o in ow), " ".join("%.2f-%.2f" % s for s in span([round(i / FPS, 2) for i, o in enumerate(ow) if o.get(q, 0) > .06])))) for q in sorted({q for o in ow for q in o}) if max(o.get(q, 0) for o in ow) > .06]
    for s in "RL": g = np.array(gap[s]); far = np.flatnonzero(g > 2.12); print("leg", s, "hip to boot %.2f..%.2f" % (g.min(), g.max()), ("TORN OFF at " + str(span((far / FPS).round(2).tolist()))) if len(far) else "")
    for k, name in enumerate(("chest", "head", "right arm", "left arm", "right leg", "left leg")): X = np.array([f[k][:3, 3] for f in F]); s = np.linalg.norm(np.diff(X, axis=0), axis=1); print("JUMP" if s.max() > .33 else "fastest", name, "%.2f studs a picture at %.2f" % (s.max(), s.argmax() / FPS))
    for s, k in (("R", 4), ("L", 5)):  # a boot on the ground does not slide
        E = np.array([(f[k] @ np.array([0, -1, 0, 1]))[:3] for f in F]); on = E[:, 1] < .03; sl = np.linalg.norm(np.diff(E[:, [0, 2]], axis=0), axis=1) * (on[1:] & on[:-1]); print("SLIDES" if sl.max() > .02 else "boot", s, "slides at most %.3f at %.2f" % (sl.max(), sl.argmax() / FPS))
    return bad
def street(C6):  # the car against what stands in the street
    OBST = [("lamp post", (13.2, 14.7), (12.7, 15.2)), ("pavement", (-90, 90), (0, 15.55))]; bad = {}
    for i, b in enumerate(C6):
        P = np.array([[x, 1, z] for x in (-3.0 * K, 3.0 * K) for z in np.linspace(-7.9 * K, 7.9 * K, 9)]) @ b[0][:3, :3].T + b[0][:3, 3]
        for n, X, Z in OBST:
            if ((P[:, 0] > X[0]) & (P[:, 0] < X[1]) & (P[:, 2] > Z[0]) & (P[:, 2] < Z[1])).any(): bad.setdefault(n, []).append(round(i / FPS, 2))
    return bad
if __name__ == "__main__":
    bpy.ops.wm.read_factory_settings(use_empty=True); bpy.context.scene.render.fps = FPS
    A, qa = arr(); G, qg = go(); F, O, gap = outs(); print("ARR %.2f s, starts at x %.1f with %.0f studs/s, brakes with up to %.1f, dives %.1f deg, steers up to %.0f deg" % (len(A) / FPS, A[0][0][0, 3], qa[0]["v"], -min(q["a"] for q in qa), max(abs(q["body"][0]) for q in qa), max(abs(q["steer"]) for q in qa)), street(A)); print("stands at", {k: np.round(v, 2) for k, v in STAND.items() if k in ("x", "z", "head", "steer")}); print("GO %.2f s, ends at x %.1f" % (len(G) / FPS, G[-1][0][0, 3]), street(G)); bad = report(F, O, gap); H = list(HAT); print('--- in'); KI = KEYS['in']; FI, OI, gi = outs(KI); report(FI, OI, gi); HI = list(HAT)
    if 'in' in sys.argv: F, O = FI, OI
    else: HAT[:] = H
    print('IN %.2f s, door shut at %.2f' % (len(FI) / FPS, KI['rock'][0][0]))
    if "write" in sys.argv:
        import pack3; pack3.write({("ARR", "car"): A, ("OUT", "car"): O, ("OUT", "vargo"): F, ("OUT", "hat"): [[h] * 6 for h in H], ("IN", "car"): OI, ("IN", "vargo"): FI, ("IN", "hat"): [[h] * 6 for h in HI], ("GO", "car"): G}, HERE + "/../../src/shared/CutData3.lua")
    if "--see" in sys.argv:
        import car_scene as S; o = sys.argv[sys.argv.index("--see") + 1]
        if "arr" in sys.argv: S.build(sys.modules[__name__], A, None); S.shots(o, range(0, len(A), 8), (-20, 1.4, 13.6), (2, 1.8, 21.5), 38)
        else: S.build(sys.modules[__name__], O, F); fr = [int(float(x) * FPS) for x in sys.argv[sys.argv.index("--at") + 1].split(",")]; S.shots(o, fr, (12.0, 4.0, 6.0), (1.2, 2.5, 15.6), 40); S.shots(o.replace(".", "_top."), fr, (1.0, 19, 15.4), (1.0, 0, 15.8), 40)
    if "--blend" in sys.argv:
        import car_scene; car_scene.save(sys.argv[sys.argv.index("--blend") + 1], sys.modules[__name__], A, O, F, G)
