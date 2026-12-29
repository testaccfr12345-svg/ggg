#!/usr/bin/env python3
"""make.py [layout] [look] [plan] [readme] [walk] [uses] : no word = all of these. Reads data.py and writes
  layout.json                             the input of build/51_map_hideout.lua
  ../../src/shared/Look/Map_Hideout.lua   light, times of day, flags of every visit (RS.Look.Map_Hideout)
  plan.png                                the map from above
  README.md                               its tables between the lines <!-- name --> and <!-- end -->
and walks: a body of 2 x 5 studs from the first place to every mark, and asks at every use whether he gets near enough and sees it.
  make.py assets                          puts the models used here into the asset table (only those nobody has put there yet)
  make.py front                           cuts Sal's ground floor out of the finished front House_R1_street (needs Blender: seat.py --mb 900 -- <venv>/bin/python make.py front)"""
import json, math, re, sys
from pathlib import Path
sys.dont_write_bytecode = True
HERE = Path(__file__).resolve().parent
CH1 = HERE.parents[1]
sys.path.insert(0, str(HERE))
import data as D

SETS = ["models/square", "models/house", "models/money", "models/docks", "film/sets"]  # finished models that are not in build/data/catalog.json


def prop_tables():
    out = {}
    for where in SETS:
        f = CH1 / where / "models.json"
        if not f.exists():
            continue
        d = json.loads(f.read_text())
        sets = d.get("sets") or d.get("textures") or {}
        for m in d["models"]:
            out.setdefault(m["name"], (CH1 / where, sets, m))
    return out


_lost = set()


def looks():
    """{model: {mesh: {set | col mat, tr, alpha, size, at}}}, {model: solid boxes}, files of them"""
    table, out, solid, files, lost = prop_tables(), {}, {}, [], []
    cat = json.loads((CH1 / "build/data/catalog.json").read_text())
    for n in sorted({t["model"] for t in D.THING if t.get("model")}):
        if n in cat:
            continue
        if n not in table:
            lost.append(n)
            continue
        folder, sets, m = table[n]
        out[n] = {}
        files.append(folder / m["file"])
        for mesh, v in m["meshes"].items():
            e = {"size": v["size"], "at": v.get("offset") or v.get("at") or [0, 0, 0]}
            if "set" in v:
                s = sets[v["set"]]
                e["set"] = Path(s["C"]).stem[:-2]
                files += [folder / s[k] for k in "CNRM" if isinstance(s.get(k), str) and not s[k].startswith("asset:")]
                if s.get("alpha"):
                    e["alpha"] = True
            else:
                e.update(col=v.get("color", [150, 150, 150]), mat=v.get("material", "SmoothPlastic"), tr=v.get("transparency", 0))
            out[n][mesh] = e
        solid[n] = [[*c["at"], *c["size"], c.get("yaw") or 0, c.get("mesh") or c.get("part") or ""] for c in m.get("colliders") or []]
    if set(lost) - _lost:
        print("not there yet (a grey box stands in):", ", ".join(lost))
        _lost.update(lost)
    return out, solid, files


def assets():
    sys.path.insert(0, str(CH1 / "tools"))
    import assets as A, core
    table = core.Table().d
    _, _, files = looks()
    files = [f for f in dict.fromkeys(files) if f.stem not in table and f.exists()]
    print(len(files), "new files")
    for i in range(0, len(files), 12):
        print("\n".join(A.add(files[i:i + 12])))


def front():
    import bpy, bmesh
    src = Path(sys.argv[sys.argv.index("front") + 1]) if len(sys.argv) > sys.argv.index("front") + 1 else None
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.ops.import_scene.fbx(filepath=str(src))
    x0, x1, top = -37.0, -7.0, 10.0
    for o in [o for o in bpy.context.scene.objects if o.type == "MESH"]:
        bpy.context.view_layer.objects.active = o
        o.select_set(True)
        bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
        bm = bmesh.new()
        bm.from_mesh(o.data)
        gone = []
        for f in bm.faces:  # Blender (x, y, z) = Roblox (-x, z, y)
            c = [(-v.co.x, v.co.z) for v in f.verts]
            if min(p[0] for p in c) > x0 - 0.12 and max(p[0] for p in c) < x1 + 0.12 and max(p[1] for p in c) < top - 0.28 + (0.4 if "Plaster" == o.name.split("_")[-1] else 0):
                gone.append(f)
        n = len(bm.faces)
        bmesh.ops.delete(bm, geom=gone, context="FACES")
        bm.to_mesh(o.data)
        print(o.name, n, "->", len(bm.faces), "faces")
        bm.free()
        if not o.data.polygons:
            bpy.data.objects.remove(o)
        else:
            bpy.ops.object.origin_set(type="ORIGIN_GEOMETRY", center="BOUNDS")
    bpy.ops.object.select_all(action="SELECT")
    bpy.ops.export_scene.fbx(filepath=str(HERE / "House_R1_open.fbx"), use_selection=True, apply_unit_scale=True, global_scale=1.0, object_types={"MESH"}, mesh_smooth_type="FACE", use_tspace=False, add_leaf_bones=False, bake_anim=False, path_mode="STRIP")


def visits():
    """the flags with the numbers of the visits: {H1: [v1, v123, ...]}"""
    names = sorted({t["v"] for t in D.THING if t.get("v")} | {k[1:] for t in D.THING for k in t.get("split", {}) if re.fullmatch(r"v\d+", k)} | set("123456"))
    return {"H%d" % i: ["H%d" % i] + ["v" + n for n in names if str(i) in n] for i in range(1, 7)}


def layout():
    for t in D.THING:  # both write how much one sees of the same parts: nobody knows who is last
        if t.get("v") and t.get("attr", {}).get("Kind") in ("show", "hide", "item", "drop"):
            sys.exit("%s: v and Kind %s do not go together, give it a flag of its own" % (t["name"], t["attr"]["Kind"]))
    lk, solid, _ = looks()
    L = {
        "ground": [[g[0], g[1], *g[2], list(g[3]) if len(g) > 3 else None] for g in D.GROUND],
        "houses": [[n, *b, m] for n, b, m in D.HOUSES], "shop": [[w[0], w[1], *w[2], list(w[3])] for w in D.SHOP],
        "walls": [[w[0], w[1], *w[2], list(w[3]) if len(w) > 3 else None] for w in [*D.SHOPOWN, *D.WALLS]],
        "far": D.FAR, "rooms": D.ROOMS, "fronts": D.FRONTS, "baked": D.BAKED, "things": D.THINGS,
        "lamps": [dict(id=i, kind=k, pos=p, color=c, brightness=b, range=r, angle=a, zone=z, flicker=f, shadow=s, **({"aim": aim} if aim else {}), **({"flag": fl} if fl else {})) for i, k, p, c, b, r, a, aim, z, f, s, fl in D.LAMPS],
        "own": D.THING, "edge": [[n, *b] for n, b in D.EDGE], "edgeflag": [[n, *b, a] for n, b, a in D.EDGEFLAG],
        "marks": [[n, *a, b[0], b[1], at] for n, (a, b, at) in D.M.items()], "areas": [[n, *b] for n, l in D.AREAS.items() for b in l],
        "uses": [dict(id=n, at=u[0], words=u[1]) for n, u in D.USES.items()], "paths": [dict(name=n, points=p, attr=a) for n, (p, a) in D.PATHS.items()],
        "cams": [[n, *c] for n, c in D.CAMS.items()], "looks": lk, "solid": solid, "shopOrigin": [D.OX, 0, D.OZ],
    }
    text = "{\n" + ",\n".join(' "%s": %s' % (k, ("[\n  " + ",\n  ".join(json.dumps(x) for x in v) + "\n ]") if isinstance(v, (list, tuple)) and v and isinstance(v[0], (list, tuple, dict)) else json.dumps(v)) for k, v in L.items()) + "\n}\n"
    (HERE / "layout.json").write_text(text)
    print("layout.json", len(text) // 1024, "kB,", len(D.THING), "things,", len(D.M), "marks,", len(D.AREAS), "areas,", len(D.USES), "uses")


def lua(v):
    if isinstance(v, bool):
        return "true" if v else "false"
    if isinstance(v, (int, float)):
        return "%g" % v
    if isinstance(v, str):
        return json.dumps(v)
    if v is None:
        return "false"
    if isinstance(v, dict):
        return "{ " + ", ".join("%s = %s" % (k if re.fullmatch(r"[A-Za-z_]\w*", k) else '["%s"]' % k, lua(x)) for k, x in v.items()) + " }"
    return "{ " + ", ".join(lua(x) for x in v) + " }"


# light of the sky at every time the script names. Names of the attributes: BuildMap attributes of Map_M1 (ClockTime 10, Latitude 75 = the moon trick of the night)
NIGHT = dict(Sky="night", ClockTime=10, Latitude=75, Brightness=0.3, ShiftTop=[200, 215, 255], Ambient=[62, 70, 88], OutdoorAmbient=[78, 90, 112], EnvDiffuse=0.2, EnvSpecular=1, Exposure=0.2, AtmoDensity=0.3, AtmoOffset=0, AtmoHaze=1.4, AtmoColor=[62, 72, 90], AtmoDecay=[44, 50, 64],
             CCContrast=0.03, CCSaturation=-0.06, CCBrightness=0.01, CCTint=[250, 252, 255], BloomIntensity=0.55, BloomSize=20, BloomThreshold=1.1)
# The sun: x = cos(a) k, y = sin(a) k, z = sin(Latitude - 23.5), a = (ClockTime - 6) * 15 degrees. 60 = it stands over the street, so the front has light and it comes through the open door to the wreck
DAY = dict(Sky="day", ClockTime=9.4, Latitude=60, Brightness=2.4, ShiftTop=[255, 244, 226], Ambient=[104, 108, 116], OutdoorAmbient=[138, 144, 152], EnvDiffuse=0.55, EnvSpecular=0.6, Exposure=0, AtmoDensity=0.32, AtmoOffset=0.1, AtmoHaze=1.8, AtmoColor=[186, 192, 200], AtmoDecay=[116, 122, 132],
           CCContrast=0.06, CCSaturation=-0.14, CCBrightness=0, CCTint=[252, 252, 255], BloomIntensity=0.3, BloomSize=18, BloomThreshold=1.4)
TIMES = {
    "h1_morning": DAY, "h1_evening": {**DAY, "ClockTime": 17.9, "Brightness": 0.6, "Ambient": [66, 72, 92], "OutdoorAmbient": [84, 94, 122], "ShiftTop": [214, 206, 232], "AtmoColor": [116, 126, 156], "AtmoDecay": [72, 78, 104], "CCSaturation": -0.08},
    "h2_night": NIGHT, "h2_morning": {**DAY, "ClockTime": 10.3, "Brightness": 2.6, "AtmoHaze": 1.2, "CCSaturation": -0.06},
    "h3_evening": {**DAY, "ClockTime": 16.4, "Brightness": 2.0, "ShiftTop": [255, 206, 166], "Ambient": [86, 82, 92], "OutdoorAmbient": [122, 110, 114], "AtmoColor": [206, 156, 128], "AtmoDecay": [128, 92, 84], "CCSaturation": -0.04},
    "h4_monday": {**DAY, "Brightness": 1.2, "Ambient": [94, 100, 108], "OutdoorAmbient": [126, 133, 143], "AtmoHaze": 2.2}, "h4_tuesday": {**DAY, "ClockTime": 12},
    "h4_wednesday": NIGHT, "h4_night": NIGHT, "h4_thursday": NIGHT, "h5_afternoon": {**DAY, "ClockTime": 15, "Brightness": 1.1, "Ambient": [92, 97, 106], "OutdoorAmbient": [122, 129, 139], "AtmoHaze": 2.4},
    "h5_dusk": {**DAY, "ClockTime": 17.9, "Brightness": 0.35, "Ambient": [52, 58, 74], "OutdoorAmbient": [72, 82, 106], "ShiftTop": [204, 210, 240], "AtmoColor": [92, 102, 128], "AtmoDecay": [58, 64, 84]},
    "h6_dawn": {**NIGHT, "Ambient": [84, 94, 116], "OutdoorAmbient": [108, 124, 154], "AtmoColor": [70, 82, 104]}, "after": {**DAY, "ClockTime": 8.2, "Brightness": 2.0, "Ambient": [96, 100, 112], "OutdoorAmbient": [128, 134, 148]},
}


def look():
    shop = lambda x0, x1, y0, y1, z0, z1: list(D.SB(x0, x1, y0, y1, z0, z1))
    zones = {}
    for l in D.LAMPS:
        zones.setdefault(l[8], []).append(l[0])
    zones["Shop"] = ["L1", "L2", "L3", "S2", "C1", "S1", "D1"]
    zones["Street"] = ["S2", "S1", "N1", "C1", "L1", "D1", "D2", "W1", "S3"]
    zones["Diner"] = ["D1", "D2", "S1", "S2", "N1", "L1"]
    zones["Lane"] = ["LN", "L1", "L2"]
    T = {
        "ground": [["Shop", 10, 30, -86, -60, 0, "dry"], ["Diner", -32.5, -8.5, 0.9, 18.6, 0, "dry"], ["Road", -112, 112, -45, -15, -0.6, "asphalt"], ["WalkFar", -112, 112, -60, -45, 0, "slab"], ["WalkNear", -112, 112, -15, 0, 0, "slab"], ["Alley1", -7, 7, 0, 44, 0, "asphalt"], ["Lane", -31, 31, -99, -87.3, 0, "concrete"]],
        "ramps": [], "zoneBoxes": [["Shop", 10, 30, -86, -60.6], ["Diner", -32.5, -8.5, 0.5, 18.6], ["Lane", -31, 31, -100, -87], ["Street", -140, 140, -60.6, 2]], "zones": zones,
        "glints": [["S1", 21.4, 20.9, 1.8, 7, 1, "Glint"], ["S2", 21.4, 20.9, 1.8, 7, 1, "Glint"], ["S3", 21.4, 20.9, 1.8, 7, 1, "Glint"], ["N1", 24.1, 10.4, 3, 2.5, 1, "GlintDiner"], ["W1", 10.8, 10.4, 3, 7, 0.6, "Glint"], ["LN", 9.9, 9.3, 0.9, 7, 0.9, "Glint"]],
        "covers": [["Awning", 9.5, 30.5, 0, 10.4, -60, -53], ["Shop", 10, 30, 0, 10, -86, -60], ["Diner", -33, -8, 0, 9.6, 0.3, 19]], "curtains": [["Awning", 9.5, 30.5, 0, 10.2, -52.7, -52.7], ["Shop", 11.5, 24.6, 0, 8.6, -59.4, -59.4]], "steam": [],
        "lamps": [dict(id=i, kind=k, pos=p, color=c, brightness=b, range=r, angle=a, zone=z, flicker=f, aim=aim or False, shadow=s, **({"flag": fl} if fl else {})) for i, k, p, c, b, r, a, aim, z, f, s, fl in D.LAMPS],
        "tour": [["Shop", True], ["Street", True], ["Lane", False]], "cams": {n: dict(pos=a, look=b) for n, (a, b) in D.CAMS.items()},
    }
    out = ["-- Map_Hideout: light and weather (form of AlleyData), the times of day of the six visits, the flags every visit needs. Made by maps/Map_Hideout/make.py out of data.py: do not edit by hand. Studs, colours 0..255",
           "-- times[name] = attributes of the map (names as on Map_M1), Sky = \"day\" | \"night\" (Skies in the map). The map stands on times.h1_morning. A visit asks for another one with the flag `time` = name, under black",
           "-- visits.H3 = flags to set when the visit H3 begins: everything in the map that is only there in some visits hangs on them", "return {"]
    for k, v in T.items():
        if isinstance(v, list) and v:
            out.append("\t%s = {" % k)
            out += ["\t\t%s," % lua(x) for x in v]
            out.append("\t},")
        elif isinstance(v, dict):
            out.append("\t%s = {" % k)
            out += ["\t\t%s = %s," % (a, lua(b)) for a, b in v.items()]
            out.append("\t},")
        else:
            out.append("\t%s = {}," % k)
    for k, v in (("times", TIMES), ("visits", visits())):
        out.append("\t%s = {" % k)
        out += ["\t\t%s = %s," % (a, lua(b)) for a, b in v.items()]
        out.append("\t},")
    out.append("}\n")
    f = CH1 / "src/shared/Look/Map_Hideout.lua"
    f.parent.mkdir(exist_ok=True)
    f.write_text("\n".join(out))
    print("Look/Map_Hideout.lua", len(TIMES), "times,", len(visits()["H1"]), "flags in H1")


if __name__ == "__main__":
    words = [w for w in sys.argv[1:] if w in ("layout", "look", "plan", "readme", "walk", "uses", "assets", "front")] or ["layout", "look", "plan", "readme", "walk", "uses"]
    if "front" in words:
        front()
    if "assets" in words:
        assets()
    if "layout" in words or "assets" in words:
        layout()
    if "look" in words:
        look()
    if {"plan", "readme", "walk", "uses"} & set(words):
        try:
            import plan
        except ImportError:
            plan = None
        for w in ("plan", "readme", "walk", "uses"):
            if w in words and plan:
                getattr(plan, w)()
