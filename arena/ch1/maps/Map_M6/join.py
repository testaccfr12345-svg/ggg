"""join.py: finished models of this map whose pieces do not move here become one mesh for every picture they wear (a window with 7 meshes = wood + glass). Fewer parts, fewer draw calls, the same look.
dress.py says which (dress.JOBS). Writes joined/M6J_*.fbx and puts them into the asset table.   VENV/bin/python join.py [NAME ..]"""
import json, math, sys
from pathlib import Path

HERE = Path(__file__).resolve().parent
sys.path[:0] = [str(HERE), str(HERE.parents[1] / "tools")]
sys.dont_write_bytecode = True
import bpy, bmesh
from mathutils import Matrix, Vector
import layout, dress
import assets

REPO = HERE.parents[3]
P = Matrix(((-1, 0, 0), (0, 0, 1), (0, 1, 0))).to_4x4()  # Blender <> Roblox, the same both ways


def turn(t):
    """hinge, axis, amount, kind in Roblox space > a matrix in Blender space"""
    hinge, axis = Vector(t[:3]), Vector(t[3:6])
    m = Matrix.Translation(axis * t[6]) if t[7] == "slide" else Matrix.Translation(hinge) @ Matrix.Rotation(math.radians(t[6]), 4, axis) @ Matrix.Translation(-hinge)
    return P @ m @ P


def main():
    dress.run(layout.L)
    want = sys.argv[1:]
    (HERE / "joined").mkdir(exist_ok=True)
    out = []
    for name, job in dress.JOBS.items():
        if want and name not in want:
            continue
        bpy.ops.wm.read_factory_settings(use_empty=True)
        bpy.ops.import_scene.fbx(filepath=str(REPO / dress.TABLE[job["m"]]["file"]))
        obs = {o.name.split(".")[0]: o for o in bpy.data.objects if o.type == "MESH"}
        made = []
        for body, list_ in job["groups"].items():
            bm = bmesh.new()
            uv = None
            for mesh in list_:
                o = obs[mesh]
                me = o.data.copy()
                me.transform(o.matrix_world)
                box = [Vector(v.co) for v in me.vertices]
                mid = [(min(v[i] for v in box) + max(v[i] for v in box)) / 2 for i in range(3)]
                at = dress.TABLE[job["m"] + "/" + mesh]["at"]
                assert max(abs(a - b) for a, b in zip((-mid[0], mid[2], mid[1]), at)) < .03, (name, mesh, mid, at)
                if mesh in job["turn"]:
                    me.transform(turn(job["turn"][mesh]))
                while len(me.uv_layers) > 1:
                    me.uv_layers.remove(me.uv_layers[-1])
                if me.uv_layers:
                    me.uv_layers[0].name = "UV"
                me.materials.clear()
                bm.from_mesh(me)
            me = bpy.data.meshes.new(body)
            bm.to_mesh(me)
            o = bpy.data.objects.new(body, me)
            bpy.context.scene.collection.objects.link(o)
            box = [Vector(v.co) for v in me.vertices]
            mid = Vector([(min(v[i] for v in box) + max(v[i] for v in box)) / 2 for i in range(3)])
            me.transform(Matrix.Translation(-mid))
            o.location = mid
            made.append(o)
        for o in obs.values():
            bpy.data.objects.remove(o)
        for o, body in zip(made, job["groups"]):
            o.name = o.data.name = body
        bpy.ops.object.select_all(action="DESELECT")
        for o in made:
            o.select_set(True)
        f = HERE / "joined" / f"{name}.fbx"
        bpy.ops.export_scene.fbx(filepath=str(f), use_selection=True, apply_unit_scale=True, global_scale=1.0, object_types={"MESH"}, mesh_smooth_type="FACE", use_tspace=False, add_leaf_bones=False, bake_anim=False, path_mode="STRIP")
        out.append(f)
    for f in (HERE / "joined").glob("*.fbx"):
        if f.stem not in dress.JOBS:
            f.unlink()
    print("\n".join(x[:150] for x in assets.add(out)))


if __name__ == "__main__":
    main()
