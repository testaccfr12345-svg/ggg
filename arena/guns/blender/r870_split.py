# Split the Remington 870 body mesh into Body + Lifter (exact original triangles + normals) and export one FBX.
# Usage: python r870_split.py -- p5.json islands.json LIFTER_ISLAND OUTDIR
import bpy, json, sys, os
from mathutils import Vector
a = sys.argv[sys.argv.index("--") + 1:]
d = json.load(open(a[0])); isl = json.load(open(a[1])); lift = a[2]; out = a[3]
V, N, F = d["V"], d["N"], d["F"]
def num(c): return 0.0 if isinstance(c, dict) else c
def rb(v): x, y, z = (num(c) for c in v); return (-x, z, y)        # Roblox -> Blender
for o in list(bpy.data.objects): bpy.data.objects.remove(o)
lf = set(isl[lift]); allf = set(range(len(F)))
info = {}
for name, fs in (("R870Body", sorted(allf - lf)), ("R870Lifter", sorted(lf))):
    verts, faces, cn, vm = [], [], [], {}
    for fi in fs:
        f = F[fi]; t = []
        for vid in f[:3]:
            if vid not in vm: vm[vid] = len(verts); verts.append(rb(V[vid]))
            t.append(vm[vid])
        faces.append(t)
        for nid in f[3:6]: cn.append(Vector(rb(N[nid])).normalized())
    me = bpy.data.meshes.new(name); me.from_pydata(verts, [], faces); me.update()
    me.normals_split_custom_set(cn)
    o = bpy.data.objects.new(name, me); bpy.context.scene.collection.objects.link(o)
    xs = [v[0] for v in verts]; ys = [v[1] for v in verts]; zs = [v[2] for v in verts]
    cb = ((min(xs)+max(xs))/2, (min(ys)+max(ys))/2, (min(zs)+max(zs))/2)
    sb = (max(xs)-min(xs), max(ys)-min(ys), max(zs)-min(zs))
    # Roblox-space native center/size: Blender (x,y,z) -> Roblox (-x, z, y)
    info[name] = {"center": [-cb[0], cb[2], cb[1]], "size": [sb[0], sb[2], sb[1]], "tris": len(faces)}
bpy.ops.object.select_all(action="SELECT")
bpy.ops.export_scene.fbx(filepath=os.path.join(out, "TheHit_R870Body.fbx"), use_selection=True, apply_unit_scale=True, global_scale=1.0,
                         object_types={"MESH"}, mesh_smooth_type="OFF", add_leaf_bones=False, bake_anim=False, path_mode="STRIP")
json.dump(info, open(os.path.join(out, "r870_split.json"), "w"), indent=1)
print("SPLIT", info)
