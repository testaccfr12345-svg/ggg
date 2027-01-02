#!/usr/bin/env python3
"""free (CC0) photo surfaces of Poly Haven for Map_Church, into the work folder, never into the repo: python3 sources.py"""
import json, os, urllib.request
from concurrent.futures import ThreadPoolExecutor
SRC = os.environ.get("HIT_WORK_CHURCH", "/tmp/claude-0/s/397983799441/scratchpad/work_models/church") + "/src"
TEX = "white_plaster_02 red_plaster_weathered peeling_painted_wall large_floor_tiles_02 cobblestone_floor_08 wood_table_worn roof_planks clay_roof_tiles_02 sandstone_cracks worn_mossy_plasterwall rough_linen".split()


def get(u):
    return urllib.request.urlopen(urllib.request.Request(u, headers={"User-Agent": "Mozilla/5.0 (generic client)"}), timeout=60).read()


def one(n):
    f = json.loads(get("https://api.polyhaven.com/files/" + n))
    os.makedirs(f"{SRC}/{n}", exist_ok=True)
    for kind in ("Diffuse", "nor_gl", "Rough", "AO"):
        p = f"{SRC}/{n}/{kind}.jpg"
        if kind in f and not os.path.exists(p):
            open(p, "wb").write(get(f[kind]["1k"]["jpg"]["url"]))
    return n


if __name__ == "__main__":
    with ThreadPoolExecutor(5) as p:
        print(*p.map(one, TEX))
