#!/usr/bin/env python3
"""layout.py MAP OUT.lua: the solid boxes, marks, areas and lamps of maps/<MAP>/layout.json as one table for tests/brains (so the brains can walk in the real map without an engine)"""
import json, math, sys
from pathlib import Path
C = Path(__file__).resolve().parents[2]
name, out = sys.argv[1], Path(sys.argv[2])
d = json.load(open(C / "maps" / name / "layout.json"))
B = []


def box(x0, x1, y0, y1, z0, z1, n):
    if x1 - x0 > 0.05 and z1 - z0 > 0.05:
        B.append((n, round(x0, 2), round(x1, 2), round(z0, 2), round(z1, 2), round(y0, 2), round(y1, 2)))


for b in d["blocks"]:
    if b.get("solid"):
        box(*b["b"], b["n"])
for t in d["things"]:
    for p in t.get("parts", []):
        if p.get("solid") and "b" in p:
            box(*p["b"], t["n"])
for p in d["props"]:
    s, yaw = p.get("s", 1), math.radians(p.get("yaw", 0))
    for x, y, z, sx, sy, sz in d["stand"].get(p["m"], {}).get("col", []):
        cx = p["at"][0] + (x * math.cos(yaw) + z * math.sin(yaw)) * s
        cz = p["at"][2] + (-x * math.sin(yaw) + z * math.cos(yaw)) * s
        ex = abs(sx * math.cos(yaw)) + abs(sz * math.sin(yaw))
        ez = abs(sx * math.sin(yaw)) + abs(sz * math.cos(yaw))
        cy = p["at"][1] + y * s
        box(cx - ex * s / 2, cx + ex * s / 2, cy - sy * s / 2, cy + sy * s / 2, cz - ez * s / 2, cz + ez * s / 2, p["m"])


def lua(v):
    if isinstance(v, dict):
        return "{ " + ", ".join(f'["{k}"] = {lua(x)}' for k, x in v.items() if x is not None) + " }"
    if isinstance(v, (list, tuple)):
        return "{ " + ", ".join(lua(x) for x in v) + " }"
    return json.dumps(v)


text = "-- made by layout.py out of maps/%s/layout.json\nlocal L = {\n\tboxes = {\n" % name
text += "".join("\t\t%s,\n" % lua(b) for b in B) + "\t},\n\tmarks = {\n"
text += "".join('\t\t["%s"] = { %s, %s, %s, %s, %s },\n' % (m["n"], *map(repr, m["at"]), *map(repr, m["look"])) for m in d["marks"] if m.get("look")) + "\t},\n\tareas = {\n"
text += "".join('\t\t{ "%s", %s, %s },\n' % (a["n"], lua(a["b"]), lua(a.get("a", {}))) for a in d["areas"]) + "\t},\n\tlamps = {\n"
text += "".join("\t\t%s,\n" % lua({k: l.get(k) for k in ("id", "kind", "pos", "range", "angle", "aim", "zone", "lit", "flag")}) for l in d["lamps"]) + "\t},\n}\n"
out.write_text(text)
print(len(B), "boxes", len(d["marks"]), "marks ->", out)
