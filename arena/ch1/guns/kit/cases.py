"""cases.py: the empty shells of the two rifles, real sizes in mm (base toward -Z, like the other shells in RS.GunFX) -> guns/world/GunCases.fbx"""
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from bl import *

bpy.ops.wm.read_factory_settings(use_empty=True)


def case(name, rim, groove, body0, body1, L, neck, shoulder, neck0, primer, wall=0.45):
    R, G, B0, B1, N, P = rim / 2, groove / 2, body0 / 2, body1 / 2, neck / 2, primer / 2
    prof = [
        (0.42, P * 0.3), (0.15, P * 0.5), (0.12, P), (0.0, P + 0.05), (0.0, R - 0.35), (0.3, R), (1.2, R), (1.4, R - 0.2),  # struck primer, base, rim
        (1.7, G), (2.4, G), (3.3, B0 * 0.98), (3.8, B0),  # groove for the claw
        (shoulder, B1), (neck0, N), (L - 0.15, N), (L, N - 0.12), (L, N - wall), (L - 6.0, N - wall),  # shoulder, neck, open mouth
    ]
    o = lathe(name, prof, "Y", 22)
    act(o)
    bpy.ops.object.shade_smooth_by_angle(angle=math.radians(35))
    o.data.transform(Matrix.Translation((0, -L / 2, 0)))
    o.data.transform(Matrix.Scale(SC, 4))
    o.data.uv_layers.new(name="UV")
    mod(o, "TRIANGULATE")
    print(name, tris(o), "triangles", [round(d, 4) for d in o.dimensions])


case("Case338", 14.93, 13.1, 14.91, 13.82, 69.2, 9.46, 54.9, 60.2, 5.33)
case("Case556", 9.60, 8.43, 9.58, 9.00, 44.7, 6.43, 36.5, 39.6, 4.45, 0.35)
os.makedirs(os.path.join(GUNS, "world"), exist_ok=True)
for o in bpy.data.objects:
    o.select_set(True)
bpy.ops.export_scene.fbx(filepath=os.path.join(GUNS, "world/GunCases.fbx"), use_selection=True, object_types={"MESH"}, mesh_smooth_type="FACE", add_leaf_bones=False, bake_anim=False, use_tspace=False)
