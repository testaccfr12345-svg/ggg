#!/usr/bin/env python3
"""lite.py PLACE.rbxl [--make] : lighter pictures for phones. It looks where every picture of this place is used and says which ones may be smaller; --make writes them and puts them into the table.

The rules (LOOK of a phone, 2026-12-29: Mission 1 wanted 150 MB on the first start):
  normal maps            512   (what lies in his own hand stays 1024)
  roughness, metalness   256 on things, 512 on walls and floors
  colours                512 on things that are nowhere bigger than SMALL studs, everything else stays
The big files stay where they were made, assets/lite.json remembers them (name -> file). After --make: upload.py plan, pack, take as always.
"""
import argparse, collections, json, re, sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).parent))
import assets, core, rbxm

SMALL = 4.2
NOTE, OUT = core.CH1 / "assets/lite.json", core.CH1 / "assets/lite"
HAND = re.compile(r"^(ReplicatedStorage/(\w+_Viewmodel|Guns|HeldThings|HandThings)|StarterPack|ServerStorage/Tools)")
MAPS = {"ColorMap": "C", "NormalMap": "N", "RoughnessMap": "R", "MetalnessMap": "M", "TextureID": "C", "Texture": "D"}


def uses(place):
    """picture number -> [(kind of map, biggest side in studs or 0 = wall or floor, in his hand)]"""
    x = rbxm.File(place)
    name, cls = {}, {}
    for c, things in x.classes.values():
        cls.update((t, c) for t in things)
        name.update(x.values(c, "Name"))
    size = x.values("MeshPart", "size", "Size")
    def path(t):
        out = []
        while t in x.up and t != -1:
            out.append(name.get(t, "?"))
            t = x.up[t]
        return "/".join(out[::-1])
    out = collections.defaultdict(list)
    for c, things, prop, kind, *_ in x.props:
        k = MAPS.get(prop.replace("Content", ""))
        if not k or kind not in (rbxm.WORD, rbxm.CONTENT):
            continue
        for t, url in x.values(c, prop).items():
            m = re.search(r"(\d{9,})$", url or "")
            if m:
                host = t if c == "MeshPart" else x.up.get(t)
                big = max(size[host]) if host in size else 0
                out[m[1]].append(("C" if c == "MeshPart" else k, big, bool(HAND.match(path(t)))))
    return out


def rule(use, now):
    """the side this picture may have, None = as it is"""
    kinds, side = {u[0] for u in use}, max(now)
    if any(u[2] for u in use) or "D" in kinds or len(kinds) != 1:
        return None
    k, wall, big = kinds.pop(), any(u[1] == 0 for u in use), max(u[1] for u in use)
    want = {"N": 512, "R": 512 if wall else 256, "M": 512 if wall else 256, "C": 1024 if wall or big > SMALL else 512}[k]
    return want if want < side else None


def main():
    a = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    a.add_argument("place")
    a.add_argument("--make", action="store_true")
    o = a.parse_args()
    from PIL import Image
    table = core.Table().d
    names = collections.defaultdict(list)
    for n, e in table.items():
        if e["kind"] == "image":
            names[str(e["id"])].append(n)
    note = json.loads(NOTE.read_text()) if NOTE.exists() else {}
    before = after = 0
    count, todo = collections.Counter(), []
    for i, use in uses(o.place).items():
        for n in names.get(i, [])[:1]:
            w, h = table[n].get("size") or (0, 0)
            before += w * h
            want = rule(use, (w, h))
            if want:
                k = want / max(w, h)
                w, h = round(w * k), round(h * k)
                todo.append((n, (w, h)))
                count[f"{sorted({u[0] for u in use})[0]} {want}"] += 1
            after += w * h
    print(f"{len(todo)} pictures get smaller: {dict(count)}. {before / 1e6:.0f} -> {after / 1e6:.0f} million points")
    if not o.make:
        return
    OUT.mkdir(parents=True, exist_ok=True)
    for n, to in todo:
        src = core.REPO / table[n]["file"]
        im = Image.open(src)
        im = im.convert("RGBA" if im.mode in ("RGBA", "LA", "PA") or "transparency" in im.info else "RGB" if im.mode not in ("L", "RGB") else im.mode)
        f = OUT / f"{n}.png"
        im.resize(to, Image.LANCZOS).save(f, optimize=True)
        for other in names[str(table[n]["id"])]:
            note[other] = note.get(other) or table[n]["file"]
            assets.add([str(f)], name=other)
    NOTE.write_text(json.dumps(note, indent=1, sort_keys=True) + "\n")
    print("made. Next: upload.py plan, pack, take")


if __name__ == "__main__":
    main()
