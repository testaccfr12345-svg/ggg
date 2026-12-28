"""papers.py (Blender's Python, through tools/seat.py): the notices and the painted name of the laundry that were made for the older fronts hung in front of windows and doors.
Here every sheet gets a place on the bare wall; the shapes and pictures stay the same. Result: M1_Papers_Street, M1_Papers_Yard, M1_Paint_Street (.fbx), then `tools/assets.py add` once per file."""
import sys, bpy
from pathlib import Path
from mathutils import Vector
SRC, OUT = Path(sys.argv[1]), Path(sys.argv[2])
# mesh -> [(a point of the sheet in the map, how far it moves, how much bigger)]
MOVE = {
    "Papers_Street": [((-9.4, 4.8, -0.08), (-8.3, 0, 0), 1)],  # WATER OFF: from the diner's window to the wall beside its door
    "Papers_Yard": [((3.07, 4.6, 133.8), (0, 0, -4.2), 1), ((42.8, 4.8, 110.1), (-6.5, 0, 0), 1)],  # the boxing bill off the door, the notice off the window
    "Paint_Street": [((32, 6.6, -0.1), (-19, 0.35, 0), 1.4)],  # ALDER STREET LAUNDRY: from the window's arch to the bare corner by the alley
}
for name, moves in MOVE.items():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.ops.import_scene.fbx(filepath=str(SRC / f"M_{name}.fbx"))
    obs = [o for o in bpy.context.scene.objects if o.type == "MESH"]
    for o in obs:
        o.data.transform(o.matrix_world); o.matrix_world.identity()
        me = o.data
        par = list(range(len(me.vertices)))
        def root(a):
            while par[a] != a: par[a] = par[par[a]]; a = par[a]
            return a
        at = {}
        for v in me.vertices:  # sheets are split at their seams: same place = same sheet
            k = tuple(round(x, 3) for x in v.co)
            if k in at: par[root(v.index)] = root(at[k])
            else: at[k] = v.index
        for e in me.edges: par[root(e.vertices[0])] = root(e.vertices[1])
        sheets = {}
        for v in me.vertices: sheets.setdefault(root(v.index), []).append(v)
        for p, d, k in moves:
            q, d = Vector((p[0], -p[2], p[1])), Vector((d[0], -d[2], d[1]))  # Roblox y up -> Blender z up
            mid = lambda vs: sum((v.co for v in vs), Vector()) / len(vs)
            vs = min(sheets.values(), key=lambda vs: (mid(vs) - q).length)
            m = mid(vs)
            print(name, "sheet", len(vs), "at", [round(x, 2) for x in m], "off by", round((m - q).length, 2))
            for v in vs:
                r = v.co - q
                v.co = q + d + Vector((r.x * k, r.y, r.z * k))
        o.select_set(True)
    OUT.mkdir(parents=True, exist_ok=True)
    bpy.ops.export_scene.fbx(filepath=str(OUT / f"M1_{name}.fbx"), use_selection=True, apply_unit_scale=True, global_scale=1.0, object_types={"MESH"}, mesh_smooth_type="FACE", use_tspace=False, add_leaf_bones=False, bake_anim=False, path_mode="STRIP")
