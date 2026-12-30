"""car_fit.py T0 T1 SECONDS SEED [in]: moves the keys of car_out.json between T0 and T1 a little until nothing touches the car any more. As little as possible, and it stays smooth"""
import car as C, bpy, json, os, sys, time, copy, random, re, numpy as np
from mathutils.bvhtree import BVHTree
T0, T1, SECS = map(float, sys.argv[1:4]); random.seed(int(sys.argv[4]) if len(sys.argv) > 4 else 1); bpy.ops.wm.read_factory_settings(use_empty=True); C.arr()
FR = [x / 2 for x in range(int(T0 * 60), int(T1 * 60) + 1)]; ALL = copy.deepcopy(C.KEYS); IN = "in" in sys.argv; base = copy.deepcopy(ALL["in"] if IN else ALL); SH = None
def cost(K):
    global SH
    C.KEYS = K; F = []; [bpy.data.objects.remove(o) for o in list(bpy.data.objects)]; [bpy.data.actions.remove(a) for a in list(bpy.data.actions)]; cv = C.curves(); dt, dc = np.array([d[0] for d in K["door"]], float), np.array([d[1] for d in K["door"]], float); c = 0; P = []
    for i in FR:
        t = i / 30; f = C.man(cv, t); G = C.blocks(C.STAND, C.hermite(dt, dc, t)); P.append(np.stack([m[:3, 3] for m in f]))
        if SH is None: SH = BVHTree.FromPolygons(*C.solid(C.SHELL, G[0])), BVHTree.FromPolygons(*C.solid(["WheelRR"], G[5], C.AX["RR"]))
        door = BVHTree.FromPolygons(*C.solid(["DoorRR", "WinRR"], G[1], C.HINGE))
        k = cv["hat"].evaluate(t * 30); h = C.hat(f, k); c += 60 * sum(max(0, d - .05) for d in C.own(f, h, k).values())
        for n, (Q, T) in C.bodies(f, h).items(): b = BVHTree.FromPolygons(Q.tolist(), T); c += sum(min(6, len(b.overlap(q))) for q in (*SH, door))
        c += 40 * sum(max(0, g - 2.09) for g in C.GAP.values())
    P = np.array(P); a = np.diff(P[::2], 2, axis=0); far = sum(abs(x - y) * (.03 if k in ("yaw", "bow", "nod", "turn") else 1) for k in K["man"] for r, s in zip(K["man"][k], base["man"][k]) for x, y in zip(r[1:], s[1:])); return c + 2.0 * float((np.linalg.norm(a, axis=2) ** 2).sum()) * 10 + .5 * far, c
best = copy.deepcopy(base); b, hard = cost(best); print("start", round(b, 2), hard); t = time.time(); n = 0
while time.time() - t < SECS:
    K = copy.deepcopy(best); n += 1
    for _ in range(random.choice((1, 1, 2, 3))):
        k = random.choice(os.environ.get("FIT_KEYS", "hip hip bow bow nod footR footL handR handL yaw level").split()); rows = [r for r in K["man"][k] if T0 - .05 <= r[0] <= T1 + .05 and not (k[:4] == "foot" and r[2] == 0)]
        if rows: r = random.choice(rows); j = random.randrange(1, len(r)); r[j] = round(r[j] + random.gauss(0, {"bow": 5, "nod": 5, "yaw": 5, "level": .1}.get(k, .12)), 3)
    c, h = cost(K)
    if c < b: best, b, hard = K, c, h
print(n, "tries, end", round(b, 2), hard); ALL = dict(ALL, **{"in": best}) if IN else best; s = json.dumps(ALL); s = re.sub(r'"(hip|yaw|bow|level|turn|nod|footR|toeR|footL|toeL|handR|grabR|handL|locL|mineL|in|grabL|hat|man|door|load|rock)"', r'\n "\1"', s); open(C.HERE + "/car_out.json", "w").write(s + "\n")
