#!/usr/bin/env python3
"""shouts.py [out.json] : the shouts of the armed men as lines for say.py (say.py without files makes them by itself).

Words: src/shared/Barks.lua for the eight guard voices (V1 to V8) and for the named men who carry a gun, ids <voice>_<group>_<number>, for
words with {name} + _<Name>. When a mission has its own `barks` (src/missions/<M>_Data.lua), its named men say those: ids with M1_ in front.
Voice.lua asks for exactly these ids. Not every man says everything: two words for the groups one hears often, one for the others, and every
voice begins at another word.
"""
import json
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from vs import words  # noqa: E402
from vs.where import GAME  # noqa: E402

GUARDS = ["V1", "V2", "V3", "V4", "V5", "V6", "V7", "V8"]
NAMED = {"M1": ["TITO", "FLACO", "RAFA", "MEMO"]}               # men with a name and a gun, they speak with their own voice
FIGHT = ("spot", "alarm", "around", "pin", "empty", "hit", "down", "lost", "search", "alone", "flee", "won")      # what they need: nobody sneaks past them
OFTEN = ("suspicious", "calm", "spot", "lost", "search")
ONLY = {"push": ("V7", "V8")}                                   # the big one and the bodyguard
MOOD = {"suspicious": "suspicious quiet", "noise": "suspicious", "light": "nervous", "calm": "bored", "shots": "urgent tense", "spot": "shout urgent",
        "alarm": "shout", "around": "shout order", "pin": "shout order", "push": "cold order", "empty": "shout urgent", "hit": "shout urgent",
        "down": "urgent worried", "body": "urgent worried", "lost": "tense", "search": "suspicious order", "quit": "tired", "alone": "shout nervous",
        "flee": "scared breathless", "won": "tired calm"}


def pick(men, book, groups=None, front="", names=()):
    out = []
    for k, who in enumerate(men):
        for g, L in book.items():
            if who not in ONLY.get(g, (who,)) or (groups and g not in groups):
                continue
            plain = [(n, t) for n, t in L.items() if "{name}" not in t]
            named = [(n, t) for n, t in L.items() if "{name}" in t]
            todo = [(n, t, "", j > 0) for j in range(min(len(plain), 2 if g in OFTEN else 1)) for n, t in [plain[(k + j) % len(plain)]]]
            if named:                                            # SoldierAI gives the name as "Tito"
                n, t = named[k % len(named)]
                todo += [(n, t.replace("{name}", x.capitalize()), "_" + x.capitalize(), False) for x in names if x != who]
            for n, t, tail, extra in todo:
                out.append(dict(id=f"{front}{who}_{g}_{n}{tail}", who=who, by=who, text=t, say=None, mood=MOOD.get(g, "tense"), fx=None, extra=extra,
                                src="shouts"))
    return out


def everything():
    src = open(os.path.join(GAME, "src/shared/Barks.lua"), encoding="utf-8").read()
    book = words.table(src, src.index("{", src.index("\nreturn")))
    out = pick(GUARDS, book)
    for part, men in NAMED.items():
        f = os.path.join(GAME, "src/missions", part + "_Data.lua")
        own = (words.lua_table(f, "barks") if os.path.exists(f) else None) or {}
        out += pick(men, own, names=men, front=part + "_")
        out += pick(men, {g: L for g, L in book.items() if g not in own}, FIGHT, names=men)
    return out


if __name__ == "__main__":
    L = everything()
    if len(sys.argv) > 1:
        json.dump(L, open(sys.argv[1], "w", encoding="utf-8"), indent=1, ensure_ascii=False)
    print(len(L), "shouts,", {w: sum(d["who"] == w for d in L) for w in dict.fromkeys(d["who"] for d in L)})
