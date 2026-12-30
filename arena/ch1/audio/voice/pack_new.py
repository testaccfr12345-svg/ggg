#!/usr/bin/env python3
"""pack_new.py LINES_DIR NAME : lines that came later go into one more file NAME (V_NEW). The five old files stay byte for byte as they are, so they need no new upload.
Adds its lines to src/shared/VoiceData.lua (again: replaces the ones of this file)."""
import json, os, re, sys
import numpy as np, soundfile as sf
import pack
from pack import GAME, SR, GAP, LEAD, check, danger, encode, natural

d, name = sys.argv[1:3]
rep = json.load(open(os.path.join(d, "report.json"), encoding="utf-8"))
known = {q.split()[0] for q in open(os.path.join(pack.CODE, "allow.txt"), encoding="utf-8") if q.strip() and q[0] != "#"}
parts, pos, here = [np.zeros(LEAD, np.float32)], LEAD, []
for i in sorted(rep, key=natural):
    r = rep[i]
    why = danger(f"{r.get('text') or ''} / {r.get('say') or ''}")
    if why and i not in known:
        print("LEFT OUT", i, r["text"], why[0])
        continue
    if not r.get("ok"):
        print("not sure:", i, r["text"], "| heard:", r.get("heard"), r.get("bad"))
    x, sr = sf.read(os.path.join(d, r["file"]), dtype="float32")
    assert sr == SR
    here.append((i, pos, len(x), r.get("mouth", "")))
    parts += [x, np.zeros(GAP, np.float32)]
    pos += len(x) + GAP
full, path = np.concatenate(parts), os.path.join(GAME, "audio/voice/packs", name + ".ogg")
size = encode(full, path, 4)
print(check(path, full, [(s, s + k) for _, s, k, _ in here]), size, len(here), "lines")
p = os.path.join(GAME, "src/shared/VoiceData.lua")
s = open(p, encoding="utf-8").read()
s = re.sub(r'\t\w+ = \{ file = "%s".*\n' % name, "", s)
new = "".join('\t%s = { file = "%s", start = %s, len = %s, mouth = "%s" },\n' % (i, name, round(a / SR, 3), round(k / SR, 3), m) for i, a, k, m in here)
at = s.rindex("}")
s = s[:at] + new + s[at:]
line = re.search(r"\tPARTS = .*\n", s).group(0)
if name not in line:
    s = s.replace(line, line.replace('" }', '", "%s" }' % name))
open(p, "w", encoding="utf-8").write(s)
