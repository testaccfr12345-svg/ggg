#!/usr/bin/env python3
"""patch.py OLD.rbxl NEW.rbxl : puts the scripts of src/, the numbers of pictures and sounds (UiIds, SoundIds) and the folder Own into a finished --real place. Opens NO engine (the user, 30 Dec 2026: only his Rustudio).
For changes of scripts, pictures and sounds. Maps, people and models (build/*.lua) still need build.py."""
import json, os, re, subprocess, sys
from pathlib import Path
sys.path.insert(0, str(Path(__file__).parent))
import build, core
LUNE = Path(os.environ.get("LUNE", core.SCRATCH / "lune/lune"))
def tables(ids):
    ui = sorted(n for n, e in ids.items() if e["kind"] == "image" and re.match(r"(Icon|Ui|Photo|Menu)_", n)); cut = {m[1] for n in ids if (m := re.match(r"(.+)_\d\d$", n))} # the same as build/25_ui.lua and 27_sound.lua
    snd = sorted(n for n, e in ids.items() if e["kind"] == "sound" and (re.match(r"Hit[A-Z]", n) or n.startswith("V_X_")) and n not in cut)
    return [("UiIds", "\n".join(["-- made by build/25_ui.lua out of assets/ids.json", "return {"] + [f"\t{n} = {ids[n]['id']}," for n in ui] + ["}"])),
            ("SoundIds", "\n".join(["-- made by build/27_sound.lua out of assets/ids.json", "return {"] + [f'\t["{n}"] = {ids[n]["id"]},' for n in snd] + ["}"]))]
def main(old, new):
    ids = json.loads((core.CH1 / "assets/ids.json").read_text()); S = build.scripts(False, True); bad = []
    for name, src in tables(ids): S.append(dict(parent=["ReplicatedStorage"], **{"class": "ModuleScript"}, name=name, source=src, off=None)); bad += [n for n in re.findall(r'^\t\[?"?(\w+)', src, re.M) if ids[n]["fake"]]
    if bad: print("numbers that are not real yet:", len(bad), bad[:6])
    w = Path(new).with_suffix(".work.json"); w.write_text(json.dumps(dict(scripts=S, kinds={str(e["id"]): e["kind"] for e in ids.values() if e["kind"] in ("image", "sound")})))
    r = subprocess.run([str(LUNE), "run", str(Path(__file__).with_name("patch.luau")), str(old), str(w), str(new)], capture_output=True, text=True); print(r.stdout, r.stderr[-1500:]); w.unlink(); return r.returncode
if __name__ == "__main__": sys.exit(main(*sys.argv[1:3]))
