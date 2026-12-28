#!/usr/bin/env python3
"""make.py [layout] [look] [top] [walk] [readme] : no word = all of it. Reads data.py and writes
  layout.json                    the input of build/50_map_m1.lua
  ../../src/shared/Look/Map_M1.lua   light and weather for RS.Look.Map_M1 (form of AlleyData)
  top.png                        the map from above
  README.md                      its tables between the lines <!-- name --> and <!-- end -->
and walks: a body of 2 x 5 studs from the first checkpoint to every mark, and tries to get out of the map."""
import json, math, re, sys
from pathlib import Path
sys.dont_write_bytecode = True
HERE = Path(__file__).resolve().parent
CH1 = HERE.parents[1]
sys.path.insert(0, str(HERE))
import data as D

NEW = {"square": ["It_Padlock", "It_Notebook", "It_Clipboard", "It_Photo6"]}  # finished models of models/<set>, used here


def looks(register=False):
    """which picture, colour and material every mesh of the new models wears. register: puts files into the asset table first"""
    out, files = {}, []
    for where, names in NEW.items():
        folder = CH1 / "models" / where
        d = json.loads((folder / "models.json").read_text())
        sets = d.get("textures") or d.get("sets")
        by = {m["name"]: m for m in d["models"]}
        for n in names:
            files.append(folder / by[n]["file"])
            out[n] = {}
            for mesh, v in by[n]["meshes"].items():
                if "set" in v:
                    s = sets[v["set"]]
                    out[n][mesh] = {"set": Path(s["C"]).stem[:-2]}
                    files += [folder / s[k] for k in "CNRM" if k in s]
                    if s.get("alpha"):
                        out[n][mesh]["alpha"] = True
                else:
                    out[n][mesh] = {"col": v["color"], "mat": v.get("material", "SmoothPlastic"), "tr": v.get("transparency", 0)}
    if register:
        sys.path.insert(0, str(CH1 / "tools"))
        import assets, core
        table = core.Table().d
        files = [f for f in dict.fromkeys(files) if f.stem not in table]
        if files:
            print("\n".join(assets.add(files)))
    return out


def layout():
    L = {
        "ground": D.GROUND, "stairs": D.STAIRS, "houses": D.HOUSES, "walls": D.WALLS, "shop": D.SHOP, "shopbodies": D.SHOPBODIES, "far": D.FAR, "edge": D.EDGE, "fences": D.FENCES, "blocks": D.BLOCKS,
        "lamps": [dict(id=i, kind=k, pos=p, color=c, brightness=b, range=r, angle=a, zone=z, flicker=f, shadow=s, lit=lit, **({"aim": aim} if aim else {}), **({"flag": D.LAMP_FLAG[i]} if i in D.LAMP_FLAG else {}))
                  for i, k, p, c, b, r, a, aim, z, f, s, lit in D.LAMPS],
        "fronts": D.HOUSE_FRONTS, "baked": D.BAKED, "things": D.THINGS, "rails": D.RAILS, "laundry": D.LAUNDRY, "moving": D.MOVING, "gates": D.GATES, "papers": D.PAPERS,
        "marks": [[n, *m[:5]] for n, m in D.MARKS.items()], "areas": [[n, *a[:6]] for n, a in D.AREAS.items()],
        "uses": [dict(id=n, at=u[0], words=u[1]) for n, u in D.USES.items()],
        "paths": [dict(name=n, points=[D.MARKS[m][:3] for m in p], attr=a) for n, (p, a) in D.PATHS.items()],
        "cams": [[n, *c] for n, c in D.CAMS.items()], "air": D.AIR, "looks": looks(),
    }
    text = "{\n" + ",\n".join(' "%s": %s' % (k, ("[\n  " + ",\n  ".join(json.dumps(x) for x in v) + "\n ]") if isinstance(v, (list, tuple)) else json.dumps(v)) for k, v in L.items()) + "\n}\n"
    (HERE / "layout.json").write_text(text)
    print("layout.json", len(text) // 1024, "kB")
    return L


if __name__ == "__main__":
    words = sys.argv[1:] or ["layout"]
    if "assets" in words:
        looks(True)
    if "layout" in words or "assets" in words:
        layout()
