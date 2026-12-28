"""export.py GUN: full.blend -> GUN/<GUN>.fbx (all parts in studs on their place, one material per picture set) and GUN/parts.json (size, place, triangles, picture set),
and the meshes for the gun lab ($GUN_WORK/GUN/lab/*.json). Axes: Blender (x, y, z) -> Roblox (-x, z, y)"""
import json
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from bl import *

gun = sys.argv[1]
name = {"awm": "GunAWM", "m4a1": "GunM4A1"}[gun]
bpy.ops.wm.open_mainfile(filepath=work(gun, "full.blend"))
R = []
os.makedirs(work(gun, "lab"), exist_ok=True)
for o in sorted(bpy.data.objects, key=lambda o: o.name):
    uv = o.data.uv_layers[0]
    a = np.empty(len(uv.data) * 2, np.float32)
    uv.data.foreach_get("uv", a)
    a = a.reshape(-1, 2)
    for p in o.data.polygons:
        l = list(p.loop_indices)
        if a[l, 0].mean() > 1:  # the mirrored half uses the same picture
            a[l, 0] -= 1
    uv.data.foreach_set("uv", a.ravel())
    m = material(o["set"])
    for p in o.data.polygons:
        p.material_index = 0
    o.data.materials.clear()
    o.data.materials.append(m)
    o.data.transform(Matrix.Scale(SC, 4))
    v = np.array([x.co for x in o.data.vertices])
    lo, hi = v.min(0), v.max(0)
    c, s = (lo + hi) / 2, hi - lo
    R.append(dict(part=o.name, set=o["set"], size=[round(float(x), 5) for x in (s[0], s[2], s[1])], at=[round(float(x), 5) for x in (-c[0], c[2], c[1])], triangles=tris(o)))
    q = v - c
    q = np.stack([-q[:, 0], q[:, 2], q[:, 1]], 1)
    f = [list(p.vertices) for p in o.data.polygons]
    json.dump(dict(v=";".join("%d,%d,%d" % tuple(np.rint(x * 1e5).astype(int)) for x in q), f=";".join(",".join(map(str, t)) for t in f), k=1e5), open(work(gun, "lab/%s_%s.json" % (name, o.name)), "w"))
for o in bpy.data.objects:
    o.select_set(True)
bpy.ops.export_scene.fbx(filepath=os.path.join(GUNS, gun, name + ".fbx"), use_selection=True, object_types={"MESH"}, mesh_smooth_type="FACE", add_leaf_bones=False, bake_anim=False, use_tspace=False)
json.dump(R, open(os.path.join(GUNS, gun, "parts.json"), "w"), indent=1)
print(name, len(R), "parts,", sum(r["triangles"] for r in R), "triangles")
