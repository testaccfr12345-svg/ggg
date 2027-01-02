#!/usr/bin/env python3
"""lite.py PLACE.rbxl [--make] | lite.py --ui [--make] : lighter pictures for phones. It looks where every picture of this place is used and says which ones may be smaller; --make writes them and puts them into the table.

The rules are in rule(). Pictures without clear pixels become jpg. Normal, roughness and metalness of things are not in the file at all any more (build.py), only those of the ground, the walls and the guns in his hand.
The big files stay where they were made, assets/lite.json remembers them (name -> file). --ui: papers, photos and menu pictures keep their size, only the file gets lighter (jpg, or 256 colours when parts are clear). After --make: upload.py plan, pack, take as always.
"""
import argparse, collections, io, json, re, sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).parent))
import assets, core, rbxm

BIG = 26  # studs: house fronts and wide things keep 1024
NOTE, OUT = core.CH1 / "assets/lite.json", core.CH1 / "assets/lite"
HAND = re.compile(r"^(ReplicatedStorage/(\w+_Viewmodel|Guns|HeldThings|HandThings)|StarterPack|ServerStorage/Tools)")
MAPS = {"ColorMap": "C", "NormalMap": "N", "RoughnessMap": "R", "MetalnessMap": "M", "TextureID": "C", "Texture": "D", **{f"Skybox{x}": "S" for x in ("Back", "Down", "Front", "Left", "Right", "Up", "Bk", "Dn", "Ft", "Lf", "Rt")}}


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
    """the side this picture may have. Every picture that is no ui, paper or face goes through this: the owner's phone gets 100 to 190 KB a second (measured 29 Dec 2026)"""
    kinds, side = {u[0] for u in use}, max(now)
    if "D" in kinds or len(kinds) != 1:
        return None
    k, wall, big = kinds.pop(), any(u[1] == 0 for u in use), max(u[1] for u in use)
    if any(u[2] for u in use):  # in his own hand
        return min(side, {"C": 1024, "N": 512, "R": 256, "M": 256}[k])
    if k == "S":
        return min(side, 512)
    if k == "C":
        return min(side, 512 if wall or big < BIG else 1024)
    return min(side, 512 if k == "N" else 256)


def ui(make):
    from PIL import Image
    note = json.loads(NOTE.read_text()) if NOTE.exists() else {}
    before = after = n = 0
    OUT.mkdir(parents=True, exist_ok=True)
    for name, e in core.Table().d.items():
        src = core.REPO / e["file"]
        if e["kind"] != "image" or not name.startswith(("Ui_", "Menu_", "Photo_")) or "/lite/" in e["file"] or not src.exists() or src.stat().st_size < 60000:
            continue
        im = Image.open(src).convert("RGBA")
        clear = im.getextrema()[3][0] < 250
        b = io.BytesIO()
        if clear:
            im.quantize(256, method=Image.Quantize.FASTOCTREE, dither=Image.Dither.FLOYDSTEINBERG).save(b, "PNG", optimize=True)
        else:
            im.convert("RGB").save(b, "JPEG", quality=84, optimize=True)
        old, new = src.stat().st_size, len(b.getvalue())
        if new > 0.7 * old:
            continue
        n, before, after = n + 1, before + old, after + new
        if make:
            f = OUT / f"{name}{'.png' if clear else '.jpg'}"
            f.write_bytes(b.getvalue())
            note[name] = note.get(name) or e["file"]
            assets.add([str(f)], name=name)
    if make:
        NOTE.write_text(json.dumps(note, indent=1, sort_keys=True) + "\n")
    print(f"{n} ui pictures: {before / 1e6:.1f} -> {after / 1e6:.1f} MB")


def main():
    a = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    a.add_argument("place", nargs="?")
    a.add_argument("--ui", action="store_true")
    a.add_argument("--make", action="store_true")
    o = a.parse_args()
    if o.ui:
        return ui(o.make)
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
            want = max(w, h) if n.endswith("_F") else rule(use, (w, h))  # _F = the ten eyes and mouths of a person on one sheet
            if want and not table[n]["file"].startswith("arena/ch1/assets/lite/"):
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
        im = Image.open(src if src.exists() else assets.store_file(table[n]["id"], ".png"))
        im = im.convert("RGBA" if im.mode in ("RGBA", "LA", "PA") or "transparency" in im.info else "RGB" if im.mode not in ("L", "RGB") else im.mode)
        im = im.resize(to, Image.LANCZOS)
        clear = im.mode == "RGBA" and im.getextrema()[3][0] < 250
        f = OUT / f"{n}{'.png' if clear else '.jpg'}"
        if clear:
            im.save(f, optimize=True)
        else:
            im.convert("L" if im.mode == "L" else "RGB").save(f, quality=90 if n.endswith("_N") or "Sky" in n else 80, optimize=True)
        for other in names[str(table[n]["id"])]:
            note[other] = note.get(other) or table[n]["file"]
            assets.add([str(f)], name=other)
    NOTE.write_text(json.dumps(note, indent=1, sort_keys=True) + "\n")
    print("made. Next: upload.py plan, pack, take")


if __name__ == "__main__":
    main()
