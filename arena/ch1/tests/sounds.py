#!/usr/bin/env python3
"""sounds.py LOG...: what the game sounded like. The place is built with SOUND_LOG=1 (tools/build.py), the logs come from chapter_run.py --log.
Says: names nobody knows (silent), files that are not up, things the player did or saw without any sound near them, and which recordings never played."""
import collections, json, re, sys
from pathlib import Path
CH1 = Path(__file__).resolve().parent.parent
ALL = {n: f for f, x in json.load(open(CH1 / "audio/pieces.json")).items() for n in x["sounds"]}
played, bad, quiet, count = collections.Counter(), collections.defaultdict(set), collections.defaultdict(set), collections.Counter()
SILENT = {"objective", "music", "hint", "teach", "peace", "place", "warm", "mark", "caption", "toast", "message", "line", "rain", "sound", "fade", "blink", "choice", "ammo", "ring", "sign", "count", "timer", "wave", "pocket", "glass", "scope", "card", "boss", "ride", "shake", "scene", "lamps"}  # these words speak by their own way or make no noise in the world
def names():
    """every name the scripts ask for, against what SoundData and Mix know"""
    data, mix = (CH1 / "src/shared/SoundData.lua").read_text(), (CH1 / "src/shared/Mix.lua").read_text()
    good = set(re.findall(r"^\t(\w+) = \{", data, re.M)) | set(re.findall(r"(\w+) = \"\w+\"", mix[mix.index("names other jobs use"):mix.index("} do", mix.index("names other jobs use"))]))
    good |= {n[3:] for n in good if n.startswith("el_")}
    text = {p: re.sub(r"--[^\n]*", "", p.read_text()) for p in (CH1 / "src").rglob("*.lua")}
    for p, t in text.items():
        ask = re.findall(r'(?:Mix\.at\([^"\n]*?,\s*|MoveSounds\.play\(|"sound",\s*|[ (\t]sound\((?:[^"\n(),]*, )?|"at",[^"\n]*?)"([a-z][a-z0-9_]+)"', t)
        if p.name == "Foley.lua": ask = re.findall(r'\{ (?:0?[\d.]+, )?"([a-z][a-z0-9_]+)",? ', t) + re.findall(r'(?:= |\{ )"([a-z]+_[a-z_]+)"', t)
        if p.name == "City.lua": ask = re.findall(r'\{ "([a-z_0-9]+)", -?[\d.]+', t) + re.findall(r"(bed_\w+) =", t)
        if p.name == "PeopleAnim.client.lua": ask += re.findall(r'"(\w+)"', t[t.index("local TOUCH"):t.index("local function world")])
        if p.name == "HandJobs.client.lua": ask += re.findall(r'(?:sound = \{ |noises = \{ \{ [\d.]+, |\}, \{ [\d.]+, |noise = )"(\w+)"', t) + re.findall(r'\{ "\w+", "(\w+)" \}', t[t.index("take_keys") - 30:t.index("take_keys") + 500])
        for n in sorted(set(ask) - good - {"open", "close", "page", "dark_house", "alley", "awning", "corner", "passage", "shop", "street", "tinroof", "yard"}): print("  NOT THERE", n, "in", p.name)
print("names the scripts ask for:"); names()
if len(sys.argv) < 2: sys.exit()
for path in sys.argv[1:]:
    part, rows = Path(path).stem, []
    for l in open(path, errors="ignore"):
        m = re.search(r"SND (-?[\d.]+) (\S+) ?(.*?)\s+—", l)
        if m: rows.append((float(m[1]), m[2], m[3].split()))
    ear = [(t, k, a) for t, k, a in rows if k in ("at", "loop", "gun", "city", "film")]
    for t, k, a in rows:
        count[k] += 1
        if k in ("at", "loop", "city"): played[a[0]] += 1
        elif k in ("NONAME", "NOFILE", "NOPLACE", "gun?"): bad[k, a[0]].add(part)
        elif k == "voice" and a[-1] == "NOFILE": bad["voice", a[0]].add(part)
        elif k == "USE" or k == "DO" and a[0] not in SILENT:
            near = [x for x in ear if -1.2 < x[0] - t < 1.2 and x[2][0] not in ("hand_metal", "cloth_grab", "breath")]
            if not near: quiet[k + " " + " ".join(a)].add(part)
print("kinds", dict(count))
print("\nSILENT, asked for but not there:"); [print("  ", *k, "in", *sorted(v)) for k, v in sorted(bad.items())]
print("\nNOTHING HEARD (only the hand):"); [print("  ", k, "in", *sorted(v)) for k, v in sorted(quiet.items())]
real = {n for n in ALL if n in played or n[3:] in played and n.startswith("el_")}
new = {n[3:] for n in ALL if n.startswith("el_")}
print(f"\n{len(real)} of {len(ALL)} recordings played. Never:"); by = collections.defaultdict(list)
for n, f in ALL.items():
    if n not in real and n not in new: by[f].append(n)
for f, l in by.items(): print("  ", f, " ".join(l))
