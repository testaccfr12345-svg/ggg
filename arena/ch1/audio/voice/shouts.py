#!/usr/bin/env python3
"""shouts.py [out.json] : the shouts of the armed men as lines for say.py (say.py without files makes them by itself).

Words: src/shared/Barks.lua for the eight guard voices, ids <V1..V8>_<group>_<number>; the own `barks` of a mission (src/missions/<M>_Data.lua)
for its named men, ids <M>_<NAME>_<group>_<number>, for words with {name} + _<Name>. Voice.lua asks for exactly these ids.
Not every man says everything: two words for the groups one hears often, one for the others, and every voice begins at another word.
"""
import json
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from vs import words  # noqa: E402
from vs.where import GAME  # noqa: E402

GUARDS = ["V1", "V2", "V3", "V4", "V5", "V6", "V7", "V8"]
NAMED = {"M1": ["TITO", "FLACO", "RAFA", "MEMO"]}               # who carries a gun in a mission with own shouts
OFTEN = ("suspicious", "calm", "spot", "lost", "search")
ONLY = {"push": ("V7", "V8")}                                   # the big one and the bodyguard
MOOD = {"suspicious": "suspicious quiet", "noise": "suspicious", "light": "nervous", "calm": "bored", "shots": "urgent tense", "spot": "shout urgent",
        "alarm": "shout", "around": "shout order", "pin": "shout order", "push": "cold order", "empty": "shout urgent", "hit": "shout urgent",
        "down": "urgent worried", "body": "urgent worried", "lost": "tense", "search": "suspicious order", "quit": "tired", "alone": "shout nervous",
        "flee": "scared breathless", "won": "tired calm"}


def make(part=None):
    """The shouts of one part (its own words), or without a part the common ones."""
    if part:
        book, men = words.lua_table(os.path.join(GAME, "src/missions", part + "_Data.lua"), "barks") or {}, NAMED[part]
    else:
        src = open(os.path.join(GAME, "src/shared/Barks.lua"), encoding="utf-8").read()
        book, men = words.table(src, src.index("{", src.index("\nreturn"))), GUARDS
    out = []
    for k, who in enumerate(men):
        for g, L in book.items():
            if who not in ONLY.get(g, (who,)):
                continue
            plain = [(n, t) for n, t in L.items() if "{name}" not in t]
            named = [(n, t) for n, t in L.items() if "{name}" in t] if part else []
            for j in range(min(len(plain), 2 if g in OFTEN else 1)):
                n, t = plain[(k + j) % len(plain)]
                out.append(dict(id=f"{who}_{g}_{n}", who=who, text=t, mood=MOOD.get(g, "tense"), extra=j > 0))
            if named:
                n, t = named[k % len(named)]
                for name in men:
                    if name != who:                              # SoldierAI gives the name as "Tito"
                        out.append(dict(id=f"{who}_{g}_{n}_{name.capitalize()}", who=who, text=t.replace("{name}", name.capitalize()),
                                        mood=MOOD.get(g, "tense"), extra=False))
    for d in out:
        d.update(id=f"{part}_{d['id']}" if part else d["id"], say=None, fx=None, by=d["who"], src="shouts")
    return out


def everything():
    out = make()
    for part in NAMED:
        if os.path.exists(os.path.join(GAME, "src/missions", part + "_Data.lua")):
            out += make(part)
    return out


if __name__ == "__main__":
    L = everything()
    if len(sys.argv) > 1:
        json.dump(L, open(sys.argv[1], "w", encoding="utf-8"), indent=1, ensure_ascii=False)
    print(len(L), "shouts,", {w: sum(d["who"] == w for d in L) for w in dict.fromkeys(d["who"] for d in L)})
