"""m4a1/prep.py: parts.blend (the finished shape) -> full.blend: two picture sets with fresh UVs, normals"""
import os
import sys

sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "kit"))
from bl import *

bpy.ops.wm.open_mainfile(filepath=os.path.join(GUNS, "m4a1/parts.blend"))
ob = bpy.data.objects
P = list(ob)
for o in P:
    clean_slots(o)
B = {"Handguard", "Barrel", "Muzzle", "Foregrip", "Magazine", "Rounds", "Stock"}  # picture set M4_B, the rest M4_A
KEEP = {"S_Handguard": 0.95, "S_Barrel": 0.8, "A_Barrel": 0.8, "S_Muzzle": 0.8, "S_Stock": 0.75, "S_Glass": 0.8, "S_RedDot": 1.3, "A_RedDot": 1.3, "S_RearSight": 1.15, "A_RearSight": 1.15}
CUTS = {"S_Barrel": [-170], "S_Handguard": [-92], "S_Receiver": [92, 190], "A_Receiver": [92], "S_Stock": [285], "A_BoltCarrier": [92], "S_ChargingHandle": [140]}
SETS = {"M4_A": [o for o in P if o.name[2:] not in B], "M4_B": [o for o in P if o.name[2:] in B]}
for k, objs in SETS.items():
    smart_uv(objs, 60, 0.0022, KEEP, CUTS)
    uv_report(k, objs)
for o in P:
    if o.name[0] == "S":
        mod(o, "MIRROR", use_axis=(True, False, False), use_clip=True, merge_threshold=0.02, offset_u=1.0)
total = 0
for g in sorted({o.name[2:] for o in P}):
    l = [ob[p + g] for p in ("A_", "S_") if ob.get(p + g)]
    o = join(g, l)
    o["set"] = "M4_B" if g in B else "M4_A"
    finish(o, 40)
    total += tris(o)
    print(g, tris(o), end=" | ")
print("\nTOTAL", total)
bpy.ops.wm.save_as_mainfile(filepath=work("m4a1", "full.blend"))
