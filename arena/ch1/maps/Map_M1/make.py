#!/usr/bin/env python3
"""make.py [layout] [look] [readme] [assets] : no word = the first three. Reads data.py and writes
  layout.json                    the input of build/50_map_m1.lua
  src/shared/Look/Map_M1.lua     light and weather for RS.Look.Map_M1 (form of AlleyData)
  README.md                      its tables between the lines <!-- name --> and <!-- end -->
assets = puts the small models of other sets that stand in NEW into the asset table first."""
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


def back():
    """the fronts at the ends of all views: front, the 3 numbers and the turn that bring it there"""
    out = []
    for n, x, z, dx, dz in D.BACK:
        ax, az, ox, oz = D.ANCHOR[n]
        yaw = math.degrees(math.atan2(dx, dz) - math.atan2(ox, oz))
        out.append([n, ax, az, x, z, round((yaw + 180) % 360 - 180, 3)])
    return out


def layout():
    L = {
        "ground": D.GROUND, "stairs": D.STAIRS, "houses": D.HOUSES, "walls": D.WALLS, "shop": D.SHOP, "shopbodies": D.SHOPBODIES, "far": D.FAR, "edge": D.EDGE, "fences": D.FENCES, "blocks": D.BLOCKS,
        "lamps": [dict(id=i, kind=k, pos=p, color=c, brightness=b, range=r, angle=a, zone=z, flicker=f, shadow=s, lit=lit, **({"aim": aim} if aim else {}), **({"flag": D.LAMP_FLAG[i]} if i in D.LAMP_FLAG else {}))
                  for i, k, p, c, b, r, a, aim, z, f, s, lit in D.LAMPS],
        "fronts": D.HOUSE_FRONTS, "back": back(), "props": D.PROPS, "joists": D.JOISTS, "jack": D.JACK, "dark": D.DARK, "solids": D.SOLIDS, "baked": D.BAKED, "own": D.OWN, "things": D.THINGS, "rails": D.RAILS, "laundry": D.LAUNDRY, "moving": D.MOVING, "gates": D.GATES, "papers": D.PAPERS,
        "marks": [[n, *m[:5]] for n, m in D.MARKS.items()], "areas": [[n, *a[:6]] for n, a in D.AREAS.items()],
        "uses": [dict(id=n, at=u[0], words=u[1]) for n, u in D.USES.items()],
        "paths": [dict(name=n, points=[D.MARKS[m][:3] for m in p], attr=a) for n, (p, a) in D.PATHS.items()],
        "cams": [[n, *c] for n, c in D.CAMS.items()], "air": D.AIR, "looks": looks(),
    }
    text = "{\n" + ",\n".join(' "%s": %s' % (k, ("[\n  " + ",\n  ".join(json.dumps(x) for x in v) + "\n ]") if isinstance(v, (list, tuple)) else json.dumps(v)) for k, v in L.items()) + "\n}\n"
    (HERE / "layout.json").write_text(text)
    print("layout.json", len(text) // 1024, "kB")
    return L


def lua(v, deep=0):
    """a Python value as Luau text"""
    if isinstance(v, bool) or v is None:
        return {True: "true", False: "false", None: "false"}[v]
    if isinstance(v, (int, float)):
        return ("%.4f" % v).rstrip("0").rstrip(".") if isinstance(v, float) else str(v)
    if isinstance(v, str):
        return json.dumps(v)
    if isinstance(v, dict):
        return "{ " + ", ".join((k if re.match(r"^[A-Za-z_]\w*$", k) else '["%s"]' % k) + " = " + lua(x) for k, x in v.items()) + " }"
    return "{ " + ", ".join(lua(x) for x in v) + " }"


def look():
    """src/shared/Look/Map_M1.lua: the light and the weather of this map"""
    rows = {
        "ramps": [(s[0], *s[1:7]) for s in D.STAIRS], "ground": D.WET, "zoneBoxes": D.ZONES, "zones": {k: v.split() for k, v in D.BURN.items()},
        "lamps": [dict(id=i, kind=k, pos=p, color=c, brightness=b, range=r, angle=a, zone=z, flicker=f, aim=tuple(round(x / math.dist((0, 0, 0), aim), 3) for x in aim) if aim else False, shadow=s, lit=lit, **({"flag": D.LAMP_FLAG[i]} if i in D.LAMP_FLAG else {}))
                  for i, k, p, c, b, r, a, aim, z, f, s, lit in D.LAMPS],
        "glints": D.GLINTS, "covers": D.COVERS, "curtains": D.CURTAINS, "steam": D.STEAM, "tour": D.TOUR, "cams": {n: dict(pos=a, look=b) for n, (a, b) in D.CAMS.items()},
    }
    out = ["-- light and weather of Map_M1 (the alley, night, light rain). Made by maps/Map_M1/make.py out of data.py, change it there. Studs, colours 0..255",
           "-- lamps: brightness = Roblox Brightness, lit = radius on the floor in which one is seen (0 = nobody sees you by it), flag = burns only while the map has that flag", "return {"]
    for k, v in rows.items():
        if isinstance(v, dict):
            out += ["\t%s = {" % k] + ["\t\t%s = %s," % (n, lua(x)) for n, x in v.items()] + ["\t},"]
        else:
            out += ["\t%s = {" % k] + ["\t\t%s," % lua(x) for x in v] + ["\t},"]
    f = CH1 / "src/shared/Look/Map_M1.lua"
    f.parent.mkdir(exist_ok=True)
    f.write_text("\n".join(out + ["}", ""]))
    print(f.relative_to(CH1), len(out), "lines")


def tables():
    """the tables of README.md between <!-- name --> and <!-- end -->"""
    f = HERE / "README.md"
    if not f.exists():
        return
    n = lambda x: ("%.2f" % x).rstrip("0").rstrip(".")
    c = lambda t: ", ".join(n(x) for x in t)
    t = {
        "areas": ["|Area|x|z|what|", "|---|---|---|---|"] + [f"|{k}|{n(a[0])} to {n(a[1])}|{n(a[2])} to {n(a[3])}|{a[6]}|" for k, a in D.AREAS.items()],
        "marks": ["|Mark|feet x, y, z|looks at x, z|who, what|", "|---|---|---|---|"] + [f"|{k}|{c(m[:3])}|{c(m[3:5])}|{m[5]}|" for k, m in D.MARKS.items()],
        "uses": ["|Use|place|word|what one sees|", "|---|---|---|---|"] + ["|%s|%s|%s|%s|" % (k, c(u[0]), " ".join([u[1]["Verb"], u[1].get("Label", "")]).strip() + (f", hold {u[1]['Hold']} s" if "Hold" in u[1] else "") + (f", needs {u[1]['Need']}" if "Need" in u[1] else ""), u[2]) for k, u in D.USES.items()],
        "moving": ["|Thing|flag|what it does|", "|---|---|---|"] + ["|%s|%s|%s|" % (e["name"], e.get("attr", {}).get("Flag", "-"), ", ".join(f"{k} {v}" for k, v in e.get("attr", {}).items() if k != "Flag") or "stands open") for e in D.MOVING + D.GATES],
        "lamps": ["|Lamp|place|seen in|", "|---|---|---|"] + [f"|{l[0]} {l[1]}|{c(l[2])}|{l[11]} studs|" for l in D.LAMPS],
    }
    s = f.read_text()
    for k, rows in t.items():
        s = re.sub(r"(?s)(<!-- %s -->\n).*?(<!-- end -->)" % k, lambda m: m[1] + "\n".join(rows) + "\n" + m[2], s)
    f.write_text(s)
    print("README.md", len(s) // 1024, "kB")


if __name__ == "__main__":
    words = sys.argv[1:] or ["layout", "look", "readme"]
    if "assets" in words:
        looks(True)
    if "layout" in words or "assets" in words:
        layout()
    if "look" in words:
        look()
    if "readme" in words:
        tables()
