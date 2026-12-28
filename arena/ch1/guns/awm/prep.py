"""awm/prep.py: parts.blend (the finished shape) -> full.blend: moving parts apart, a round and lips for the magazine, two picture sets with fresh UVs, normals"""
import os
import sys

sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "kit"))
from bl import *

bpy.ops.wm.open_mainfile(filepath=os.path.join(GUNS, "awm/parts.blend"))
ob = bpy.data.objects
notch = ob["NOTCH"]
P = [o for o in ob if o.name != "NOTCH"]
for o in P:
    clean_slots(o)

# the shroud does not turn with the handle: it is a part of its own
ob["S_Bolt"].name = "S_Shroud"

# magazine: dark follower on top, two lips, a round between them (.338: case 69 mm, whole 93 mm)
mag = ob["S_Magazine"]
mag.data.materials.append(material("Plastic"))
for p in mag.data.polygons:
    if p.normal.z > 0.95 and p.center.z > -40:
        p.material_index = len(mag.data.materials) - 1
sec = [(13.2, -38.5), (13.2, -33.6), (9.6, -31.2), (8.6, -32.2), (11.7, -34.6), (11.7, -38.5)]
n = len(sec)
v = [(x, y, z) for y in (-121, -54) for x, z in sec]
lip = new_obj("S_lip", v, [tuple(range(n)), tuple(reversed(range(n, 2 * n)))] + [(i, i + n, (i + 1) % n + n, (i + 1) % n) for i in range(n)], "Mag")
join("S_Magazine", [mag, lip])
Y0, Z0 = -52.0, -33.6  # base of the case, middle line
case = [(0, 5.6), (0.4, 7.2), (1.3, 7.45), (1.6, 6.5), (3.0, 6.5), (3.8, 7.4), (54.0, 6.95), (61.6, 4.75), (69.2, 4.7)]
tip = [(68.0, 4.3), (74.0, 4.25), (82.0, 3.3), (89.0, 1.7), (92.6, 0.5)]
rounds = [lathe("A_case", [(Y0 - a, r) for a, r in case], seg=18, at=(0, 0, Z0), mat="Brass"), lathe("A_tip", [(Y0 - a, r) for a, r in tip], seg=14, at=(0, 0, Z0), mat="Copper")]
rounds = join("A_Rounds", rounds)

P = [o for o in ob if o.name != "NOTCH"]
A = {"Stock", "Magazine", "Bolt", "Shroud", "Trigger", "Rounds"}  # picture set AWM_A, the rest AWM_B
KEEP = {"S_Lens": 0.7, "S_Stock": 1.0, "A_Bolt": 1.25, "S_Shroud": 1.25, "S_Scope": 1.2, "A_Scope": 1.2, "S_Magazine": 0.9}
CUTS = {"S_Stock": [-240, -60, 128], "S_Metal": [-740, -560, -390, -215, -40, 150], "S_Scope": [-240, -110], "A_Metal": [-110]}
SETS = {"AWM_A": [o for o in P if o.name[2:] in A], "AWM_B": [o for o in P if o.name[2:] not in A]}
for k, objs in SETS.items():
    smart_uv(objs, 60, 0.0025, KEEP, CUTS)
    uv_report(k, objs)

# the halves are mirrored, their pictures lie one tile to the right (the bake leaves them out)
for o in P:
    if o.name[0] == "S":
        mod(o, "MIRROR", use_axis=(True, False, False), use_clip=True, merge_threshold=0.02, offset_u=1.0)

# the notch for the bolt handle, only on the right side of the stock
st = ob["S_Stock"]
uv = st.data.uv_layers[0]
c = [p for p in st.data.polygons if p.area > 60 and abs(p.normal.x) > 0.99][0]
rc = np.array([uv.data[l].uv for l in c.loop_indices]).mean(0)
notch.data.uv_layers.new(name="UV")
for p in notch.data.polygons:
    a = p.normal
    u = Vector((0, 1, 0)) if abs(a.x) > 0.5 or abs(a.z) > 0.5 else Vector((1, 0, 0))
    w = a.cross(u)
    for l in p.loop_indices:
        q = notch.data.vertices[notch.data.loops[l].vertex_index].co
        notch.data.uv_layers[0].data[l].uv = (rc[0] + q.dot(u) * 2e-5, rc[1] + q.dot(w) * 2e-5)
notch.data.materials.clear()
notch.data.materials.append(st.data.materials[0])
mod(st, "BOOLEAN", operation="DIFFERENCE", solver="EXACT", object=notch)
ob.remove(notch)

total = 0
for g in sorted({o.name[2:] for o in ob}):
    l = [ob[p + g] for p in ("A_", "S_") if ob.get(p + g)]
    o = join(g, l)
    o["set"] = "AWM_A" if g in A else "AWM_B"
    finish(o, 42)
    total += tris(o)
    print(g, tris(o), end=" | ")
print("\nTOTAL", total)
bpy.ops.wm.save_as_mainfile(filepath=work("awm", "full.blend"))
