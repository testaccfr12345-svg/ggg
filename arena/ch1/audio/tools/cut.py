#!/usr/bin/env python3
"""cut.py: cuts every long sound file into pieces of at most a minute (user, 30 Dec 2026: "65"). Never inside a sound, a loop or a sentence: the cuts lie in the middle of the silence between two of them.
Writes assets/cut/<file>_<nn>.ogg and src/shared/Cuts.lua (old file -> pieces). SoundData, VoiceData and Steps keep the old times, Mix, Voice and Steps look them up in Cuts.
V_ROSA is not in here on purpose: Roblox once took a copy of it away, it is not uploaded again without his extra yes."""
import json, re, subprocess, sys
from pathlib import Path
import numpy as np
CH1 = Path(__file__).resolve().parents[2]
MOST = 60.0
OUT = CH1 / "assets/cut"
SRC = {n: CH1 / f"audio/packs/{n}.ogg" for n in ("HitAir", "HitFar", "HitHands", "HitPlaces")} | {n: CH1 / f"audio/voice/packs/{n}.ogg" for n in ("V_ELENA", "V_GUARDS", "V_PEOPLE", "V_YOU", "V_NEW")}
if len(sys.argv) > 1: SRC["HitSteps"] = Path(sys.argv[1])  # lies only in the private store
data, voice = (CH1 / "src/shared/SoundData.lua").read_text(), (CH1 / "src/shared/VoiceData.lua").read_text()
spans = {n: [] for n in SRC}
nums = lambda s: [float(x) for x in s.split(",")]
for m in re.finditer(r'\{ file = "(\w+)",[^\n]*?at = \{ ([^}]*) \}, long = \{ ([^}]*) \}', data):
    if m[1] in spans: a, l = nums(m[2]), nums(m[3]); spans[m[1]].append((min(a), max(x + y for x, y in zip(a, l))))
for m in re.finditer(r'\{ file = "(\w+)",[^\n]*?from = ([\d.]+), to = ([\d.]+)', data):
    if m[1] in spans: spans[m[1]].append((float(m[2]) - .02, float(m[3]) + .02))
for m in re.finditer(r'\{ file = "(\w+)", start = ([\d.]+), len = ([\d.]+)', voice):
    if m[1] in spans: spans[m[1]].append((float(m[2]), float(m[2]) + float(m[3])))
if "HitSteps" in SRC: spans["HitSteps"] = [(i * 6.4, i * 6.4 + 6.35) for i in range(12)]
OUT.mkdir(parents=True, exist_ok=True); [f.unlink() for f in OUT.glob("*.ogg")]
rows, total, size = [], 0, 0
for n, src in SRC.items():
    secs = float(subprocess.run(["ffprobe", "-v", "error", "-show_entries", "format=duration", "-of", "csv=p=0", str(src)], capture_output=True, text=True).stdout)
    units = []
    for a, b in sorted(spans[n]):
        if units and a < units[-1][1] + .004: units[-1][1] = max(units[-1][1], b)
        else: units.append([a, b])
    assert units[-1][1] <= secs + .1, (n, units[-1], secs)
    cuts, first = [0.0], 0
    for i, (a, b) in enumerate(units):
        end = (b + units[i + 1][0]) / 2 if i + 1 < len(units) else secs
        if end - cuts[-1] > MOST and i > first: cuts.append((units[i - 1][1] + a) / 2); first = i
        assert end - cuts[-1] < 120, (n, a, b)
    cuts.append(secs); piece = []
    for k, (a, b) in enumerate(zip(cuts, cuts[1:]), 1):
        name = f"{n}_{k:02d}"; f = OUT / f"{name}.ogg"
        subprocess.run(["ffmpeg", "-y", "-v", "error", "-i", str(src), "-af", f"atrim=start={a:.6f}:end={b:.6f},asetpts=PTS-STARTPTS", "-ar", "24000" if n[0] == "V" else "32000", "-c:a", "libvorbis", "-q:a", "-1" if n == "HitAir" else "0", "-map_metadata", "-1", str(f)], check=True)
        piece.append(f'{{ "{name}", {a:.6f} }}'); total += 1; size += f.stat().st_size
    rows.append(f"\t{n} = {{ {', '.join(piece)} }},"); print(f"{n:10} {secs:6.1f} s  {len(units):4} sounds  {len(piece)} pieces, longest {max(b - a for a, b in zip(cuts, cuts[1:])):.1f} s")
(CH1 / "src/shared/Cuts.lua").write_text('''-- THE HIT: the long sound files lie in pieces of at most a minute on Roblox (ReplicatedStorage.Cuts). Made by audio/tools/cut.py, do not type in here.
-- Cuts.find(file, second) -> name of the piece, where it begins in the old file. A file that is not cut comes back as it is, 0
local Cuts = {}
Cuts.list = { -- old file -> { piece, second in the old file where it begins }
''' + "\n".join(rows) + '''
}
function Cuts.find(file, at)
	local pieces = Cuts.list[file]
	if not pieces then
		return file, 0
	end
	local best = pieces[1]
	for _, p in ipairs(pieces) do
		if p[2] <= at + 1e-4 then
			best = p
		end
	end
	return best[1], best[2]
end
return Cuts
''')
print(total, "pieces,", round(size / 1e6, 1), "MB")
