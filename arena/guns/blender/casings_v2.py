# Casings v2: one real cartridge case per gun, modelled from real dimensions (mm, Y = case axis, base at Y=0).
import bpy, math, bmesh, sys, os
OUT = os.path.dirname(os.path.abspath(__file__))

def lathe(name, prof, seg=40, cap=True):
    verts, faces = [], []
    for (r, y) in prof:
        for k in range(seg):
            a = 2 * math.pi * k / seg
            verts.append((r * math.cos(a), y, r * math.sin(a)))
    n = len(prof)
    for i in range(n - 1):
        for k in range(seg):
            a = i * seg + k; b = i * seg + (k + 1) % seg
            c = (i + 1) * seg + (k + 1) % seg; d = (i + 1) * seg + k
            faces.append((a, b, c, d))
    if cap:
        verts.append((0, prof[0][1], 0)); ci = len(verts) - 1
        for k in range(seg): faces.append((ci, (k + 1) % seg, k))
        verts.append((0, prof[-1][1], 0)); cj = len(verts) - 1
        base = (n - 1) * seg
        for k in range(seg): faces.append((cj, base + k, base + (k + 1) % seg))
    me = bpy.data.meshes.new(name); me.from_pydata(verts, [], faces); me.update()
    ob = bpy.data.objects.new(name, me); bpy.context.collection.objects.link(ob)
    bm = bmesh.new(); bm.from_mesh(me); bmesh.ops.recalc_face_normals(bm, faces=bm.faces); bm.to_mesh(me); bm.free()
    for p in me.polygons: p.use_smooth = True
    me.set_sharp_from_angle(angle=math.radians(35)) if hasattr(me, "set_sharp_from_angle") else None
    return ob

def rimless(name, rim, groove, body0, body1, L, mouth_wall=0.38, neck=None, shoulder_y=None, neck_y=None, primer=0.0):
    """Base: primer pocket + headstamp face, rim, extractor groove with bevels, body taper (optional bottleneck), open mouth with inner wall."""
    R = rim / 2; G = groove / 2; B0 = body0 / 2; B1 = body1 / 2; P = primer / 2
    prof = [
        (0.0, 0.5), (P * 0.22, 0.42), (P * 0.4, 0.16), (P * 0.7, 0.13), (P, 0.12), (P, 0.0), (P + 0.25, 0.0),          # primer cup (slightly sunk) + pocket edge
        (R - 0.35, 0.0), (R, 0.3), (R, 1.0), (R - 0.2, 1.15),             # rim with chamfers
        (G, 1.45), (G, 2.0), (B0 * 0.98, 2.6), (B0, 3.0),                 # extractor groove and its ramp up to the body
    ]
    if neck:
        Nr = neck / 2
        prof += [(B1, shoulder_y), (Nr, neck_y), (Nr, L - 0.15), (Nr - 0.12, L)]
        inner = Nr - mouth_wall
    else:
        prof += [(B1, L - 0.15), (B1 - 0.1, L)]
        inner = B1 - mouth_wall
    prof += [(inner, L), (inner, L - 2.5), (inner * 0.8, L - 4.0)]      # open mouth, inner wall going down
    return lathe(name, prof, 40, cap=False)

def build_all():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    obs = {}
    # USP Compact: .45 ACP (straight wall, big and short)
    obs["Case45ACP"] = rimless("Case45ACP", 12.01, 9.8, 12.09, 12.01, 22.8, primer=5.3)
    # Mini Uzi: 9x19 Parabellum (small taper)
    obs["Case9mm"] = rimless("Case9mm", 9.96, 7.8, 9.93, 9.65, 19.15, primer=4.4)
    # AKM: 7.62x39 steel case, bottleneck
    obs["Case762"] = rimless("Case762", 11.35, 9.6, 11.35, 10.07, 38.7, neck=8.6, shoulder_y=30.5, neck_y=32.4, primer=5.3)
    # Desert Eagle .357 Magnum: rimmed, long straight wall
    R = 11.18 / 2; B = 9.6 / 2; L = 32.8; P = 2.2
    prof = [(0.0, 0.5), (P * 0.22, 0.42), (P * 0.4, 0.16), (P * 0.7, 0.13), (P, 0.12), (P, 0.0), (P + 0.25, 0.0), (R - 0.3, 0.0), (R, 0.25), (R, 1.2), (R - 0.25, 1.4),
            (B, 1.55), (B, L - 0.15), (B - 0.1, L), (B - 0.38, L), (B - 0.38, L - 2.5), ((B - 0.38) * 0.8, L - 4.0)]
    obs["Case357"] = lathe("Case357", prof, 40, cap=False)
    # Remington 870: fired 12 gauge shell = brass head + red plastic hull with an opened 8-fold star crimp
    HR = 22.3 / 2; HB = 20.5 / 2; hh = 12.0
    head = [(0.0, 0.6), (0.7, 0.5), (1.2, 0.18), (2.6, 0.15), (2.9, 0.15), (2.9, 0.0), (3.4, 0.0), (HR - 0.3, 0.0), (HR, 0.3), (HR, 1.4), (HR - 0.3, 1.6),
            (HB + 0.05, 1.7), (HB + 0.05, hh - 0.4), (HB - 0.05, hh), (HB - 0.6, hh)]
    obs["Shell12Head"] = lathe("Shell12Head", head, 48, cap=False)
    hull_r = 20.1 / 2; HL = 67.0
    seg = 48
    verts, faces = [], []
    rings = []
    ys = [hh - 0.5, hh + 0.5] + [hh + 2 + i * (HL - hh - 10) / 10 for i in range(11)] + [HL - 6.0, HL - 3.0, HL]
    for j, y in enumerate(ys):
        ring = []
        for k in range(seg):
            a = 2 * math.pi * k / seg
            r = hull_r
            if y > HL - 6.5:   # the fired crimp: 8 petals that flare out and fold, like a real spent shell
                u = (y - (HL - 6.5)) / 6.5
                fold = 0.5 + 0.5 * math.cos(8 * a)
                r = hull_r * (1 + 0.10 * u) - fold * 0.9 * u
            ring.append(len(verts)); verts.append((r * math.cos(a), y, r * math.sin(a)))
        rings.append(ring)
    # inner wall of the hull (thickness 0.6) so the open end looks hollow
    inner = []
    for y in (HL, HL - 8.0):
        ring = []
        for k in range(seg):
            a = 2 * math.pi * k / seg
            u = 1.0 if y == HL else 0.0
            fold = 0.5 + 0.5 * math.cos(8 * a)
            r = (hull_r * (1 + 0.10 * u) - fold * 0.9 * u) - 0.6
            ring.append(len(verts)); verts.append((r * math.cos(a), y, r * math.sin(a)))
        inner.append(ring)
    allr = rings + inner
    for j in range(len(allr) - 1):
        A, Bq = allr[j], allr[j + 1]
        for k in range(seg):
            faces.append((A[k], A[(k + 1) % seg], Bq[(k + 1) % seg], Bq[k]))
    me = bpy.data.meshes.new("Shell12Hull"); me.from_pydata(verts, [], faces); me.update()
    ob = bpy.data.objects.new("Shell12Hull", me); bpy.context.collection.objects.link(ob)
    bm = bmesh.new(); bm.from_mesh(me); bmesh.ops.recalc_face_normals(bm, faces=bm.faces); bm.to_mesh(me); bm.free()
    for p in me.polygons: p.use_smooth = True
    obs["Shell12Hull"] = ob
    return obs

def mat(name, color, metal, rough):
    m = bpy.data.materials.new(name); m.use_nodes = True
    b = m.node_tree.nodes["Principled BSDF"]
    b.inputs["Base Color"].default_value = (*color, 1); b.inputs["Metallic"].default_value = metal; b.inputs["Roughness"].default_value = rough
    return m

if __name__ == "__main__":
    mode = sys.argv[-1]
    obs = build_all()
    tri = {}
    for n, o in obs.items():
        o.data.calc_loop_triangles(); tri[n] = len(o.data.loop_triangles)
    print("TRIS", tri)
    if mode == "export":
        for n, o in obs.items():
            bpy.ops.object.select_all(action="DESELECT"); o.select_set(True); bpy.context.view_layer.objects.active = o
            if n.startswith("Shell"):   # the shotgun code uses the X axis as the shell length (brass head on +X in Roblox)
                o.rotation_euler = (0, 0, math.radians(-90)); bpy.ops.object.transform_apply(rotation=True)
            bpy.ops.object.origin_set(type="ORIGIN_GEOMETRY", center="BOUNDS")
            bpy.ops.export_scene.fbx(filepath=os.path.join(OUT, n + ".fbx"), use_selection=True, apply_unit_scale=True, global_scale=1.0,
                object_types={"MESH"}, mesh_smooth_type="OFF", add_leaf_bones=False, bake_anim=False, path_mode="STRIP")
            dims = o.dimensions; print("DIMS", n, round(dims.x, 3), round(dims.y, 3), round(dims.z, 3))
    else:
        brass = mat("Brass", (0.80, 0.56, 0.22), 1.0, 0.28)
        steel = mat("SteelLacquer", (0.23, 0.25, 0.21), 0.55, 0.45)
        nickel = mat("Nickel", (0.78, 0.78, 0.76), 1.0, 0.22)
        red = mat("RedHull", (0.55, 0.04, 0.03), 0.0, 0.45)
        M = {"Case45ACP": brass, "Case9mm": brass, "Case762": steel, "Case357": nickel, "Shell12Head": brass, "Shell12Hull": red}
        pos = {"Case45ACP": (-36, 0), "Case9mm": (-18, 0), "Case357": (0, 0), "Case762": (19, 0), "Shell12Head": (44, 0), "Shell12Hull": (44, 0)}
        for n, o in obs.items():
            o.data.materials.append(M[n]); o.location = (pos[n][0], 0, 0)
            o.rotation_euler = (math.radians(90), 0, 0)   # stand upright (Y up -> Z up)
        # front row: a copy of each lying down, base turned to the camera so the rim, groove and primer show
        for n, o in list(obs.items()):
            c = o.copy(); c.data = o.data; bpy.context.collection.objects.link(c)
            r = 6.5 if n.startswith("Shell") else 5.2
            c.rotation_euler = (0, 0, math.radians(-28)); c.location = (pos[n][0] - 4, -95, 11.2 if n.startswith("Shell") else r)
        bpy.ops.mesh.primitive_plane_add(size=600, location=(0, 0, 0)); fl = bpy.context.object
        fl.data.materials.append(mat("Floor", (0.06, 0.06, 0.065), 0.0, 0.6))
        sc = bpy.context.scene; sc.render.engine = "CYCLES"; sc.cycles.samples = 64; sc.cycles.use_denoising = False
        sc.render.resolution_x, sc.render.resolution_y = 1600, 820
        w = bpy.data.worlds.new("W"); sc.world = w; w.use_nodes = True; w.node_tree.nodes["Background"].inputs[0].default_value = (0.1, 0.1, 0.11, 1); w.node_tree.nodes["Background"].inputs[1].default_value = 0.6
        for loc, en in (((-60, -80, 90), 60000), ((80, -40, 50), 30000), ((0, 80, 60), 25000)):
            L = bpy.data.lights.new("L", "AREA"); L.energy = en; L.size = 60; lo = bpy.data.objects.new("L", L); sc.collection.objects.link(lo); lo.location = loc
            d = lo.location; lo.rotation_euler = (math.atan2(math.hypot(d.x, d.y), d.z), 0, math.atan2(d.y, d.x) + math.pi / 2)
        cam = bpy.data.cameras.new("C"); cam.lens = 70; co = bpy.data.objects.new("C", cam); sc.collection.objects.link(co); sc.camera = co
        co.location = (4, -470, 190)
        import mathutils
        dirv = mathutils.Vector((4, -30, 24)) - co.location; co.rotation_euler = dirv.to_track_quat("-Z", "Y").to_euler()
        sc.render.filepath = os.path.join(OUT, "casings_v2.png"); bpy.ops.render.render(write_still=True)
        print("RENDERED")
