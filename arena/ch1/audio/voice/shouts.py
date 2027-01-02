#!/usr/bin/env python3
"""shouts.py [out.json] : the shouts of the armed men as lines for say.py (say.py without files makes them by itself).

Words: src/shared/Barks.lua. The voices with own words (Barks.of / .only: V1 to V8, VARGO, ELENA, ROSA, the civilians) say all of them,
a guard takes the common ones where he has none; ids <voice>_<group>_<number>. The named men who carry a gun: words with {name} + _<Name>. When a mission has its own `barks` (src/missions/<M>_Data.lua), its named men say those: ids with M1_ in front.
Voice.lua asks for exactly these ids. Not every man says everything: two words for the groups one hears often, one for the others, and every
voice begins at another word.
"""
import json
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from vs import danger, words  # noqa: E402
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
    of, only = book.pop("of"), book.pop("only")
    book.pop("notIn")
    out, seen = [], set()

    def say(who, g, n, t, extra=False):                          # the id Voice.bark asks for
        i = f"{who}_{g}_{n}"
        if "{name}" not in t and i not in seen:
            seen.add(i)
            out.append(dict(id=i, who=who, by=who, text=t, say=None, mood=MOOD.get(g, "tense"), fx=None, extra=extra, src="shouts"))

    for who in dict.fromkeys(GUARDS + list(of) + [v for m in only.values() for v in m]):
        for g, L in of.get(who, {}).items():                     # his own words: all of them
            for n, t in L.items():
                say(who, g, n, t)
        for m in only.values():
            for g, L in m.get(who, {}).items():
                for n, t in L.items():
                    say(who, g, n, t)
        if who in GUARDS:                                        # the common ones where he has none of his own
            for g, L in book.items():
                if g not in of.get(who, {}) and who in ONLY.get(g, (who,)):
                    for n, t in L.items():
                        say(who, g, n, t, extra=n > 1)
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
    print(len(L), "shouts")
    total = 0
    for w in dict.fromkeys(d["who"] for d in L):
        mine = [d for d in L if d["who"] == w]
        secs = sum(max(0.7, max(1.2, 0.6 + len(d["text"]) / 14) - 0.35) + 0.25 for d in mine)  # as Voice.times, + pack.py's silence
        total += secs
        print(f"  {w}: {len(mine)} lines, about {secs / 60:.1f} min")
    print(f"  all: about {total / 60:.1f} min")
    bad = [(d["id"], d["text"], danger.danger(d["text"])) for d in L if danger.danger(d["text"])]
    for b in bad:
        print("  DANGER", b)
    print(len(bad), "fail the upload check")
