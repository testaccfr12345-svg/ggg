#!/usr/bin/env python3
"""use.py [--back] : the ElevenLabs voices go into the game (VoiceData, numbers of the files, which files the loader needs first, two lines of the opening film a little earlier). --back = the old voices again.
‼️ The new files need his yes and an upload (tools/upload.py --kinds sound) before a real place may use them."""
import re, shutil, subprocess, sys
from pathlib import Path
HERE = Path(__file__).resolve().parent; CH1 = HERE.parents[2]; back = "--back" in sys.argv
data, keep = CH1 / "src/shared/VoiceData.lua", HERE / "VoiceData_old.lua"
def swap(f, a, b):
    p = CH1 / f; s = p.read_text(); a, b = (b, a) if back else (a, b)
    if a in s: p.write_text(s.replace(a, b, 1))
    elif b not in s: sys.exit(f"{f}: {a[:50]} not found")
if back: shutil.copyfile(keep, data)
else:
    if "V_X_" not in data.read_text(): shutil.copyfile(data, keep)
    shutil.copyfile(HERE / "VoiceData.lua", data)
swap("src/shared/Loader.lua", 'local SPEAKS = { V_PEOPLE = true, V_NEW = true }', 'local SPEAKS = { V_X_FILM1 = true }')
swap("build/27_sound.lua", 'string.match(name, "^V_"))', 'string.match(name, "^V_X_"))')
swap("src/shared/Payback.lua", '{ 1.55, "M1_YOU_12", "you" }', '{ 1.2, "M1_YOU_12", "you" }')
swap("src/shared/Payback.lua", '{ 2.0, "M1_YOU_14", "you" }', '{ 1.55, "M1_YOU_14", "you" }')
print("old voices" if back else "new voices", "are in the game now")
