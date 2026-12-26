# First-person arms + Remington 870 reload, built and animated in Blender (bpy 5.3).
# Roblox space: camera at origin, -Z forward, +Y up. Blender space: v_b = Ci @ v_r (Roblox (x,y,z) -> Blender (-x, z, y)).
# Usage: python r870_arms.py -- OUTDIR [render]
import bpy, math, sys, json, os
from mathutils import Matrix, Vector, Euler

ARGS = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else ["/tmp/r870"]
OUT = ARGS[0]
DO_RENDER = "render" in ARGS
os.makedirs(OUT, exist_ok=True)
FPS = 30

C3 = Matrix(((-1, 0, 0), (0, 0, 1), (0, 1, 0)))   # v_r = C3 @ v_b
Ci3 = C3.transposed()
C4, Ci4 = C3.to_4x4(), Ci3.to_4x4()


def R(x, y, z):
    return Vector((x, y, z))


def rb(v):                      # Roblox vector -> Blender vector
    return Ci3 @ Vector(v)


def cf(x, y, z, *r):            # Roblox CFrame.new(x,y,z, r00..r22) as a Roblox-space 4x4
    return Matrix(((r[0], r[1], r[2], x), (r[3], r[4], r[5], y), (r[6], r[7], r[8], z), (0, 0, 0, 1)))


def ang(rx, ry, rz):            # Roblox CFrame.Angles (degrees)
    return Matrix.Rotation(math.radians(rx), 4, "X") @ Matrix.Rotation(math.radians(ry), 4, "Y") @ Matrix.Rotation(math.radians(rz), 4, "Z")


def T(v):
    return Matrix.Translation(Vector(v))


def to_b(Mr):                   # Roblox-space frame -> Blender object matrix (object local axes = part local axes mapped by C)
    return Ci4 @ Mr @ C4


def to_r(Mb):
    return C4 @ Mb @ Ci4


# ---------------- reference frames from the Roblox viewmodel ----------------
GUN_C0 = cf(0.4961, -0.5992, -0.4752, 0.9897, 0.0346, 0.1392, -0.0276, 0.9983, -0.0518, -0.1407, 0.0475, 0.9889)
HOLD = cf(-0.2425, 0.0635, 0.0678, 0.9988, -0.0328, -0.0366, 0.0346, 0.9983, 0.0475, 0.0350, -0.0487, 0.9982)
RP = R(0.29, -0.54, -0.36)
TILT = T(RP) @ ang(-1, -5, 0) @ ang(0, 0, -5) @ T(-RP)
GUN_HOLD = TILT @ HOLD @ GUN_C0           # gun part frame in camera space (Roblox)
PORT = R(0.014, 0.075, -0.559)            # loading port (gun space)
EJECT = R(0.078, 0.266, -0.46)
MUZZLE = R(0.014, 0.282, -1.54)
TUBE_Y = 0.15
PUMP_C = R(0.014, 0.15, -1.2)
TRAVEL = 0.24


def load_pose(p, y, r, d=(-0.16, 0.12, -0.02)):
    piv = T(PORT)
    return T(d) @ GUN_HOLD @ piv @ ang(p, y, r) @ piv.inverted()


# ---------------- scene ----------------
for o in list(bpy.data.objects):
    bpy.data.objects.remove(o, do_unlink=True)
for a in list(bpy.data.armatures):
    bpy.data.armatures.remove(a)
sc = bpy.context.scene
sc.render.fps = FPS
cam_d = bpy.data.cameras.new("Cam")
cam_d.sensor_fit = "VERTICAL"
cam_d.angle_y = math.radians(70)
cam_d.clip_start = 0.05
cam = bpy.data.objects.new("Cam", cam_d)
cam.rotation_euler = (math.radians(90), 0, math.radians(180))
sc.collection.objects.link(cam)
sc.camera = cam


def mat(name, col):
    m = bpy.data.materials.get(name) or bpy.data.materials.new(name)
    m.diffuse_color = (*col, 1)
    return m


M_SLEEVE = mat("Sleeve", (0.10, 0.11, 0.12))
M_GLOVE = mat("Glove", (0.035, 0.035, 0.04))
M_GUN = mat("Gun", (0.06, 0.06, 0.065))
M_SHELL = mat("Shell", (0.55, 0.05, 0.05))
M_BRASS = mat("Brass", (0.75, 0.6, 0.25))

import bmesh


def mesh_obj(name, bm, material, smooth=True):
    me = bpy.data.meshes.new(name)
    bm.to_mesh(me)
    bm.free()
    for p in me.polygons:
        p.use_smooth = smooth
    me.materials.append(material)
    o = bpy.data.objects.new(name, me)
    sc.collection.objects.link(o)
    return o


def tube(bm, L, r0, r1, seg=14, sx=1.0, sz=1.0, y0=0.0, cap=True):
    # tapered tube along +Y from y0 to y0+L, elliptical (sx, sz)
    rings = []
    for k, (y, r) in enumerate(((y0, r0), (y0 + L, r1))):
        ring = []
        for i in range(seg):
            a = 2 * math.pi * i / seg
            ring.append(bm.verts.new((math.cos(a) * r * sx, y, math.sin(a) * r * sz)))
        rings.append(ring)
    for i in range(seg):
        j = (i + 1) % seg
        bm.faces.new((rings[0][i], rings[0][j], rings[1][j], rings[1][i]))
    if cap:
        bm.faces.new(list(reversed(rings[0])))
        bm.faces.new(rings[1])


def capsule(bm, L, r, seg=10, tip=0.85):
    # finger segment along +Y with a rounded tip
    tube(bm, L, r, r * tip, seg, 1.0, 0.9, cap=False)
    base = [v for v in bm.verts if abs(v.co.y) < 1e-6]
    bm.faces.new(list(reversed(base)))
    top = [v for v in bm.verts if abs(v.co.y - L) < 1e-6]
    c = bm.verts.new((0, L + r * tip * 0.8, 0))
    for i in range(len(top)):
        a, b = top[i], top[(i + 1) % len(top)]
        bm.faces.new((a, b, c))


def box(bm, cx, cy, cz, sx, sy, sz, bevel=0.0):
    r = bmesh.ops.create_cube(bm, size=1.0)
    for v in r["verts"]:
        v.co = Vector((cx + v.co.x * sx, cy + v.co.y * sy, cz + v.co.z * sz))
    if bevel > 0:
        bmesh.ops.bevel(bm, geom=list(r["verts"]) + [e for e in bm.edges if all(v in r["verts"] for v in e.verts)], offset=bevel, segments=2, affect="EDGES", profile=0.5)


# ---------------- gun proxy (for authoring/render checks only) ----------------
gun = bpy.data.objects.new("Gun", None)
sc.collection.objects.link(gun)
gun.matrix_world = to_b(GUN_HOLD)


def gun_box(name, c, s, parent=None, material=M_GUN):
    bm = bmesh.new()
    box(bm, 0, 0, 0, *(abs(x) for x in rb(s)), bevel=0.01)
    o = mesh_obj(name, bm, material, smooth=False)
    o.parent = parent or gun
    o.location = rb(c)
    return o


gun_box("G_Receiver", (0.014, 0.2, -0.42), (0.1, 0.2, 0.62))
gun_box("G_Barrel", (0.014, 0.27, -1.0), (0.055, 0.055, 1.1))
gun_box("G_Tube", (0.014, TUBE_Y, -0.98), (0.06, 0.06, 0.95))
gun_box("G_Grip", (0.0, -0.05, 0.02), (0.07, 0.26, 0.12))
gun_box("G_Stock", (0.014, 0.17, 0.35), (0.07, 0.09, 0.6))
gun_box("G_Butt", (0.014, 0.12, 0.68), (0.08, 0.3, 0.06))
pump = bpy.data.objects.new("Pump", None)
sc.collection.objects.link(pump)
pump.parent = gun
gun_box("G_Forend", PUMP_C - R(0, 0, 0) - R(0, 0, 0) + R(0, -0.0, 0), (0.1, 0.1, 0.42), parent=pump).location = rb(PUMP_C)

# ---------------- arms ----------------
SEG = {"upper": 0.95, "fore": 0.92, "palm": 0.24}
FING = {  # name: (knuckle x offset (thumb side +), proximal, distal, radius)
    "index": (0.065, 0.115, 0.105, 0.031),
    "middle": (0.022, 0.125, 0.11, 0.032),
    "ring": (-0.022, 0.118, 0.1, 0.03),
    "pinky": (-0.062, 0.095, 0.085, 0.026),
}


def build_arm(side, shoulder_r):
    s = 1 if side == "L" else -1           # thumb side = +X for left, -X for right (hand local)
    ad = bpy.data.armatures.new("Arm" + side)
    arm = bpy.data.objects.new("Arm" + side, ad)
    sc.collection.objects.link(arm)
    arm.location = rb(shoulder_r)
    bpy.context.view_layer.objects.active = arm
    bpy.ops.object.mode_set(mode="EDIT")
    eb = ad.edit_bones
    def bone(n, head, tail, parent=None, roll=0.0, connect=False):
        b = eb.new(n)
        b.head, b.tail = Vector(head), Vector(tail)
        b.roll = roll
        if parent:
            b.parent = eb[parent]
            b.use_connect = connect
        return b
    # rest: arm points straight forward (Blender -Y = Roblox forward), back of hand up (+Z)
    eb_ = (0, -SEG["upper"] * 0.985, -SEG["upper"] * 0.17)          # slight elbow bend so IK has a bend plane
    up = bone("upper", (0, 0, 0), eb_)
    w = -SEG["upper"] - SEG["fore"]
    fo = bone("fore", eb_, (0, w, 0), "upper", connect=True)
    ha = bone("hand", (0, w, 0), (0, w - SEG["palm"], 0), "fore", connect=True)
    kn = w - SEG["palm"]
    for fname, (x, l1, l2, r) in FING.items():
        X = -x * s     # Blender X is mirrored vs Roblox; thumb side handled by s
        bone(fname + "1", (X, kn + 0.01, 0.0), (X, kn + 0.01 - l1, 0.0), "hand")
        bone(fname + "2", (X, kn + 0.01 - l1, 0.0), (X, kn + 0.01 - l1 - l2, 0.0), fname + "1", connect=True)
    tx = -0.085 * s
    bone("thumb1", (tx * 0.6, w - 0.06, -0.02), (tx, w - 0.14, -0.035), "hand")
    bone("thumb2", (tx, w - 0.14, -0.035), (tx * 1.05, w - 0.235, -0.04), "thumb1", connect=True)
    for b in eb:
        b.roll = 0.0
    bpy.ops.object.mode_set(mode="OBJECT")
    for pb in arm.pose.bones:
        pb.rotation_mode = "XYZ"
    return arm


def piece(arm, bone_name, name, bm, material):
    o = mesh_obj(name, bm, material)
    pb = arm.pose.bones[bone_name]
    o.parent = arm
    o.parent_type = "BONE"
    o.parent_bone = bone_name
    o.matrix_world = arm.matrix_world @ pb.bone.matrix_local
    return o


PIECES = []


def skin_arm(arm, side):
    s = 1 if side == "L" else -1
    p = []
    bm = bmesh.new(); tube(bm, SEG["upper"] + 0.06, 0.135, 0.118, 16, 1.0, 0.92, y0=-0.04)
    p.append(piece(arm, "upper", side + "_Upper", bm, M_SLEEVE))
    bm = bmesh.new(); tube(bm, SEG["fore"] + 0.02, 0.118, 0.092, 16, 1.0, 0.85, y0=-0.04)
    tube(bm, 0.07, 0.104, 0.1, 16, 1.0, 0.86, y0=SEG["fore"] - 0.09)       # cuff
    p.append(piece(arm, "fore", side + "_Fore", bm, M_SLEEVE))
    bm = bmesh.new()
    tube(bm, 0.07, 0.07, 0.078, 12, 1.15, 0.75, y0=-0.02)                   # glove wrist
    box(bm, 0.0, 0.135, 0.0, 0.2, 0.2, 0.075, bevel=0.025)                  # palm (local +Y = toward fingers after bone flip)
    p.append(piece(arm, "hand", side + "_Hand", bm, M_GLOVE))
    for fname, (x, l1, l2, r) in FING.items():
        bm = bmesh.new(); capsule(bm, l1, r, tip=0.95)
        p.append(piece(arm, fname + "1", side + "_" + fname + "1", bm, M_GLOVE))
        bm = bmesh.new(); capsule(bm, l2, r * 0.92)
        p.append(piece(arm, fname + "2", side + "_" + fname + "2", bm, M_GLOVE))
    bm = bmesh.new(); capsule(bm, 0.1, 0.036, tip=0.95)
    p.append(piece(arm, "thumb1", side + "_thumb1", bm, M_GLOVE))
    bm = bmesh.new(); capsule(bm, 0.09, 0.033)
    p.append(piece(arm, "thumb2", side + "_thumb2", bm, M_GLOVE))
    PIECES.extend(p)
    return p


armL = build_arm("L", R(-0.36, -0.92, -0.05))
armR = build_arm("R", R(0.78, -1.12, 0.92))
skin_arm(armL, "L")
skin_arm(armR, "R")


def ik(arm, name, pole_r, pole_angle):
    tgt = bpy.data.objects.new(name, None)
    sc.collection.objects.link(tgt)
    tgt.parent = gun
    pole = bpy.data.objects.new(name + "_Pole", None)
    sc.collection.objects.link(pole)
    pole.location = rb(pole_r)
    c = arm.pose.bones["fore"].constraints.new("IK")
    c.target = tgt
    c.pole_target = pole
    c.pole_angle = math.radians(pole_angle)
    c.chain_count = 2
    cr = arm.pose.bones["hand"].constraints.new("COPY_ROTATION")
    cr.target = tgt
    return tgt, pole


tL, poleL = ik(armL, "L_T", R(-1.3, -1.9, -0.4), -90)
tR, poleR = ik(armR, "R_T", R(1.6, -1.9, 0.6), -90)

# shell held by the left hand (local to hand bone: +Y = toward fingers, -Z = palm side)
bm = bmesh.new(); tube(bm, 0.2, 0.042, 0.042, 12, y0=0.0)
shell = mesh_obj("Shell", bm, M_SHELL)
bm = bmesh.new(); tube(bm, 0.045, 0.046, 0.046, 12, y0=-0.045)
brass = mesh_obj("ShellHead", bm, M_BRASS)
brass.parent = shell
shell["vis"] = 0.0


def hand_frame(center_g, fdir_g, dorsal_g):
    # target empty frame in GUN space (Roblox): Y_b axis of hand bone = finger dir, Z = dorsal. Returns Blender local matrix.
    f = Vector(fdir_g).normalized()
    d = Vector(dorsal_g)
    d = (d - f * d.dot(f)).normalized()
    fb, db = rb(f), rb(d)
    xb = fb.cross(db)
    # bone rest: Y_bone = Blender -Y of armature? bone axes: Y along bone (toward fingers), Z up (dorsal)
    m = Matrix((xb, fb, db)).transposed().to_4x4()
    wrist = Vector(center_g) - f * (SEG["palm"] * 0.55)
    m.translation = rb(wrist)
    return m


def hand_frame_cam(center_c, fdir_c, dorsal_c, gunMr):
    # hand pose given in CAMERA space -> gun-local target matrix (for a gun pose gunMr)
    inv = gunMr.inverted()
    R3 = inv.to_3x3()
    return hand_frame(inv @ Vector(center_c), R3 @ Vector(fdir_c), R3 @ Vector(dorsal_c))


def key_target(tgt, frame, m):
    tgt.matrix_basis = m
    tgt.keyframe_insert("location", frame=frame)
    tgt.keyframe_insert("rotation_euler", frame=frame)


FINGER_POSES = {
    "relax": {"f": (-18, -15), "t": (-10, -8)},
    "pump": {"f": (-72, -62), "t": (-20, -15)},
    "grip": {"f": (-80, -70), "t": (-35, -25)},
    "pinch": {"f": (-38, -30), "t": (-12, -4)},
    "push": {"f": (-28, -20), "t": (12, 6)},
    "open": {"f": (-8, -4), "t": (-25, -10)},
}


def key_fingers(arm, frame, pose, idx_extra=0.0):
    P = FINGER_POSES[pose]
    for fname in FING:
        a1, a2 = P["f"]
        if fname == "index":
            a1 += idx_extra
        arm.pose.bones[fname + "1"].rotation_euler = (math.radians(a1), 0, 0)
        arm.pose.bones[fname + "2"].rotation_euler = (math.radians(a2), 0, 0)
        arm.pose.bones[fname + "1"].keyframe_insert("rotation_euler", frame=frame)
        arm.pose.bones[fname + "2"].keyframe_insert("rotation_euler", frame=frame)
    t1, t2 = P["t"]
    arm.pose.bones["thumb1"].rotation_euler = (math.radians(t1), 0, 0)
    arm.pose.bones["thumb2"].rotation_euler = (math.radians(t2), 0, 0)
    arm.pose.bones["thumb1"].keyframe_insert("rotation_euler", frame=frame)
    arm.pose.bones["thumb2"].keyframe_insert("rotation_euler", frame=frame)


def key_gun(frame, Mr):
    gun.matrix_world = to_b(Mr)
    gun.keyframe_insert("location", frame=frame)
    gun.keyframe_insert("rotation_euler", frame=frame)


def key_pump(frame, t):
    pump.location = rb((0, 0, t))
    pump.keyframe_insert("location", frame=frame)


def key_vis(frame, v):
    shell["vis"] = float(v)
    shell.keyframe_insert('["vis"]', frame=frame)


# hand placements (gun space)
L_PUMP = (PUMP_C + R(-0.01, -0.105, 0.02), (1, 0.3, 0.05), (-0.35, -1, 0))
R_GRIP = (R(0.035, -0.03, 0.04), (0, -0.2, -1), (1, 0.15, 0))
SHELL_LOCAL = Matrix.Translation(rb((0, 0, 0)))   # placeholder (set below)

# ---------------- clips ----------------
CLIPS = {}
f = 1


def clip(name, length):
    global f
    CLIPS[name] = (f, f + length)
    s0 = f
    f += length + 4
    return s0


def pump_hand(dz):
    c, fd, dd = L_PUMP
    return hand_frame(Vector(c) + R(0, 0, dz), fd, dd)


# Idle + Pump (after a shot): 16 frames
s = clip("Pump", 16)
PUMP_KEYS = [(0, 0), (3, 0), (7, 1), (9, 1), (12, 0), (16, 0)]
GUN_PUMP = {0: (0, 0, 0), 4: (1.2, -0.6, -2.5), 8: (2.0, -1.2, -5), 10: (1.5, -1.0, -4), 13: (-0.6, 0.3, 1.0), 16: (0, 0, 0)}
for k, (a, b, c) in GUN_PUMP.items():
    key_gun(s + k, GUN_HOLD @ T(R(0, 0, 0)) @ ang(a, b, c))
for k, v in PUMP_KEYS:
    key_pump(s + k, v * TRAVEL)
    key_target(tL, s + k, pump_hand(v * TRAVEL))
for k in (0, 16):
    key_target(tR, s + k, hand_frame(*R_GRIP))
key_fingers(armL, s, "pump"); key_fingers(armL, s + 16, "pump")
key_fingers(armR, s, "grip", idx_extra=55); key_fingers(armR, s + 16, "grip", idx_extra=55)
key_vis(s, 0); key_vis(s + 16, 0)

# load pose
LOAD = load_pose(32, 14, -56)
POUCH_C = (R(-0.52, -1.18, -0.95), (0.3, 0.75, -0.55), (-0.75, -0.2, -0.45))
ENTER_CAM = LOAD @ Vector((0.014, -0.07, -0.35))
RISE_C = (POUCH_C[0].lerp(ENTER_CAM, 0.55) + R(-0.1, -0.04, 0.03), (0.2, 0.7, -0.6), (-0.7, -0.4, -0.2))
POUCH = None
RISE = None
# shell sits along the hand's finger axis, ahead of the palm on the palm side
SHELL_IN_HAND = (0.045, 0.24, -0.05)   # hand-bone local (Blender bone axes: +Y fingers, +Z dorsal)
ENTER = (R(0.014, -0.07, -0.35), (0, 0.05, -1), (0, -1, 0.02))
LIFT = (R(0.014, 0.03, -0.36), (0, 0.04, -1), (0, -1, 0.02))
PUSHED = (R(0.014, 0.035, -0.57), (0, 0.02, -1), (0.1, -1, 0))
RELEASE = (R(-0.02, -0.15, -0.5), (0.15, 0.25, -1), (-0.3, -1, 0.1))

s = clip("In", 9)
key_gun(s, GUN_HOLD)
key_gun(s + 3, GUN_HOLD @ ang(-3, 2, 4) )
key_gun(s + 9, LOAD)
key_target(tL, s, pump_hand(0))
key_target(tL, s + 4, hand_frame_cam(R(-0.3, -1.2, -1.1), (0.4, 0.4, -0.8), (-0.6, -0.7, 0.1), GUN_HOLD.lerp(LOAD, 0.45)))
key_target(tL, s + 9, hand_frame_cam(*POUCH_C, LOAD))
key_pump(s, 0); key_pump(s + 9, 0)
key_target(tR, s, hand_frame(*R_GRIP)); key_target(tR, s + 9, hand_frame(*R_GRIP))
key_fingers(armL, s, "pump"); key_fingers(armL, s + 4, "open"); key_fingers(armL, s + 9, "pinch")
key_fingers(armR, s, "grip", idx_extra=55); key_fingers(armR, s + 9, "grip", idx_extra=55)
key_vis(s, 0); key_vis(s + 6, 1); key_vis(s + 9, 1)

s = clip("Loop", 20)
LOOP_KEYS = [(0, ("c", POUCH_C), "pinch"), (5, ("c", RISE_C), "pinch"), (8, ("g", ENTER), "pinch"), (10, ("g", LIFT), "push"), (13, ("g", PUSHED), "push"), (16, ("g", RELEASE), "open"), (20, ("c", POUCH_C), "pinch")]
for k, (kind, hf), fp in LOOP_KEYS:
    key_target(tL, s + k, hand_frame_cam(*hf, LOAD) if kind == "c" else hand_frame(*hf))
    key_fingers(armL, s + k, fp)
key_vis(s, 1); key_vis(s + 12, 1); key_vis(s + 13, 0); key_vis(s + 18, 0); key_vis(s + 19, 1); key_vis(s + 20, 1)
GUN_LOOP = {0: (0, 0, 0), 9: (-0.6, 0.3, 0.8), 11: (1.4, -0.2, -1.2), 14: (0.4, 0, 0.3), 20: (0, 0, 0)}
for k, (a, b, c) in GUN_LOOP.items():
    key_gun(s + k, LOAD @ ang(a, b, c))
key_pump(s, 0); key_pump(s + 20, 0)
key_target(tR, s, hand_frame(*R_GRIP)); key_target(tR, s + 20, hand_frame(*R_GRIP))
key_fingers(armR, s, "grip", idx_extra=55); key_fingers(armR, s + 20, "grip", idx_extra=55)

s = clip("Out", 9)
key_gun(s, LOAD @ ang(0.4, 0, 0.3))
key_gun(s + 6, GUN_HOLD @ ang(1.5, -0.5, -2))
key_gun(s + 9, GUN_HOLD)
key_target(tL, s, hand_frame(*RELEASE))
key_target(tL, s + 3, hand_frame_cam(R(-0.4, -1.2, -1.0), (0.4, 0.5, -0.75), (-0.7, -0.6, 0.1), LOAD.lerp(GUN_HOLD, 0.35)))
key_target(tL, s + 6, hand_frame_cam(R(0.0, -1.0, -1.4), (0.8, 0.3, -0.5), (-0.5, -0.85, 0.1), GUN_HOLD @ ang(1.5, -0.5, -2)))
key_target(tL, s + 9, pump_hand(0))
key_fingers(armL, s, "open"); key_fingers(armL, s + 5, "relax"); key_fingers(armL, s + 9, "pump")
key_pump(s, 0); key_pump(s + 9, 0)
key_target(tR, s, hand_frame(*R_GRIP)); key_target(tR, s + 9, hand_frame(*R_GRIP))
key_fingers(armR, s, "grip", idx_extra=55); key_fingers(armR, s + 9, "grip", idx_extra=55)
key_vis(s, 0); key_vis(s + 9, 0)

# shell parented to the left hand bone
shell.parent = armL
shell.parent_type = "BONE"
shell.parent_bone = "hand"
sc.frame_set(1)
pbh = armL.pose.bones["hand"]
# bone-parented objects are relative to the bone tail; place via world matrix in hand-bone space
hand_rest_world = armL.matrix_world @ pbh.matrix
shell_local = Matrix.Translation(Vector(SHELL_IN_HAND))
shell.matrix_world = hand_rest_world @ shell_local
for fc_owner in (shell,):
    pass

from bpy_extras import anim_utils
ad = shell.animation_data
bag = anim_utils.action_get_channelbag_for_slot(ad.action, ad.action_slot)
for fc in bag.fcurves:
    if fc.data_path == '["vis"]':
        for kp in fc.keyframe_points:
            kp.interpolation = "CONSTANT"

sc.frame_start, sc.frame_end = 1, f
json.dump({k: list(v) for k, v in CLIPS.items()}, open(os.path.join(OUT, "clips.json"), "w"))
bpy.ops.wm.save_as_mainfile(filepath=os.path.join(OUT, "r870_arms.blend"))
print("CLIPS", CLIPS)
