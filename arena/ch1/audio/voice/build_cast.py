#!/usr/bin/env python3
"""build_cast.py : writes cast.json and cast/voice/*.npy from cast_table.py. Voice prints of check_voices.py stay when the voice is the same."""
import json
import math
import os
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
from vs.where import own_python  # noqa: E402
if __name__ == "__main__":
    own_python()
import numpy as np  # noqa: E402
from cast_table import ALIAS, MEN, PEOPLE  # noqa: E402
from vs.z3 import slerp  # noqa: E402

base = np.load(os.path.join(HERE, "cast", "base.npz"))
path = os.path.join(HERE, "cast.json")
old = json.load(open(path, encoding="utf-8"))["people"] if os.path.exists(path) else {}
os.makedirs(os.path.join(HERE, "cast", "voice"), exist_ok=True)
out, changed = {}, []


def bare(q):
    return {k: v for k, v in q.items() if k not in ("print", "sim_min")}


for who, p in PEOPLE.items():
    b = p["base"]
    v, k = base[b[0][0]], b[0][1]
    for name, w in b[1:]:
        v = slerp(v, base[name], w / (k + w))
        k += w
    np.save(os.path.join(HERE, "cast", "voice", who + ".npy"), v.astype(np.float32))
    size = p.get("throat", 1.0)                                # a bigger person = the tape a little slower: lower and slower together, no tricks in the sound
    d = dict(role=p["role"], voice=p["voice"], engine="zonos3-mini", emb=f"cast/voice/{who}.npy", made_from=" + ".join(n for n, _ in b),
             raw=p.get("raw", {}), mood_scale=p.get("mood_scale", 1.0), rate=p.get("rate"), speed=p.get("speed", size), pitch=p.get("pitch", round(12 * math.log2(size), 3)),
             throat=size, eq=p.get("eq", {}), fx=p.get("fx", "dry"), f0=list(p["f0"]))
    for k in ("always", "mood"):
        if p.get(k):
            d[k] = p[k]
    o = old.get(who, {})
    if all(o.get(k) == d[k] for k in ("made_from", "raw")):
        d.update({k: o[k] for k in ("print", "sim_min") if k in o})
    if bare(o) != bare(d):
        changed.append(who)
    out[who] = d
json.dump(dict(engine=dict(name="ZONOS3-Mini", weights="https://huggingface.co/Zyphra/ZONOS3-Mini (Apache-2.0)", code="https://github.com/Zyphra/ZONOS3-Mini (MIT)",
                           decoder="https://huggingface.co/Zyphra/ZAC-1 (Apache-2.0)"), loudness=dict(lufs=-18, true_peak=-1.5), people=out, alias=ALIAS,
               men={f"{m}_{i + 1}": v for m, row in MEN.items() for i, v in enumerate(row.split())}),
          open(path, "w", encoding="utf-8"), indent=1, ensure_ascii=False)
print(len(out), "people,", sum("print" in d for d in out.values()), "with a voice print. Changed:", ", ".join(changed) or "nobody")
