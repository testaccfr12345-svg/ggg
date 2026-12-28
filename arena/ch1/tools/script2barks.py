#!/usr/bin/env python3
"""script2barks.py: story/script_barks.json -> src/shared/Barks.lua (never typed by hand, except the common words at the top, which it keeps).

Barks[group] = common words (fallback). Barks.of[voice][group] = that person's own words (core lines only; all when the group has none).
Barks.only[mission][voice][group] = { [n] = words } extra ones of one mission; n goes on after the other lists, so the sound id
<voice>_<group>_<n> never means two things. Barks.notIn[mission][sound id] = never there. Group names are the ones the enemy brain uses."""
import json
import pathlib
import sys

C = pathlib.Path(__file__).resolve().parent.parent
sys.path.insert(0, str(C / "audio" / "voice"))
from vs import words  # noqa: E402

COMMON = "suspicious noise light calm shots spot alarm around pin push empty hit down body lost search quit alone flee won".split()
VOICES = {"GUNMAN_A": "V1", "GUNMAN_B": "V2", "GUNMAN_C": "V3", "SOLDIER_A": "V4", "SOLDIER_B": "V5", "SOLDIER_C": "V6", "HEAVY": "V7",
          "BODYGUARD": "V8", "VARGO": "VARGO", "ELENA": "ELENA", "ROSA": "ROSA", "CIVILIAN_M": "CIVILIAN_M", "CIVILIAN_F": "CIVILIAN_F"}


def brain(group, groups):
    if group == "calm":                  # alone at his post: "calm" of the brain means "it was nothing" (group nothing)
        return "mumble"
    return groups[group]["brain"].replace("new: ", "")


def q(s):
    return '"' + s.replace("\\", "\\\\").replace('"', '\\"') + '"'


def row(v):
    if isinstance(v, list):
        return "{ " + ", ".join(q(t) for t in v) + " }"
    return "{ " + ", ".join(f"[{n}] = {q(t)}" for n, t in v.items()) + " }"


def main():
    out = C / "src" / "shared" / "Barks.lua"
    old = out.read_text(encoding="utf-8")
    head = old[:old.index("\nreturn {") + 1]
    book = words.table(old, old.index("{", old.index("\nreturn")))
    common = {g: list(book[g].values()) for g in COMMON}
    note = {ln.split(" = ")[0].strip(): ln[ln.index("}, --") + 2:] for ln in old.splitlines() if "}, --" in ln and " = {" in ln}
    d = json.load(open(C / "story" / "script_barks.json", encoding="utf-8"))
    L, groups = d["lines"], d["groups"]
    of, only, no = {}, {}, {}
    for person, voice in VOICES.items():
        extra = {}
        for m in sorted(d["barks_only"]):
            for g, ids in d["barks_only"][m].get(person, {}).items():
                extra.setdefault(g, {})[m] = ids
        base = d["barks"].get(person, {})
        for g in dict.fromkeys(list(base) + list(extra)):
            every = base.get(g, []) + [i for ids in extra.get(g, {}).values() for i in ids]
            core = {i for i in every if L[i].get("core")} or set(every)
            name = brain(g, groups)
            mine = [i for i in base.get(g, []) if i in core]
            if mine:
                of.setdefault(voice, {})[name] = [L[i]["text"] for i in mine]
            n = max(len(mine), len(common.get(name, [])))
            number = {i: k + 1 for k, i in enumerate(mine)}
            for m, ids in extra.get(g, {}).items():
                for i in ids:
                    if i not in core:
                        continue
                    if i not in number:
                        n += 1
                        number[i] = n
                    only.setdefault(m, {}).setdefault(voice, {}).setdefault(name, {})[number[i]] = L[i]["text"]
            for i, k in number.items():
                for m in L[i].get("not", []):
                    no.setdefault(m, []).append(f"{voice}_{name}_{k}")
    s = head.replace("-- A mission may have its own set",
                     "-- Made by tools/script2barks.py from story/script_barks.json: change of / only there. The common words below are kept by the tool.\n"
                     "-- A mission may have its own set") if "script2barks" not in head else head
    s += "return {\n"
    for g in COMMON:
        s += f"\t{g} = {row(common[g])},{' ' + note[g] if g in note else ''}\n"
    s += "\t-- the own words of a voice\n\tof = {\n"
    for v, gs in of.items():
        s += f"\t\t{v} = {{\n" + "".join(f"\t\t\t{g} = {row(t)},\n" for g, t in gs.items()) + "\t\t},\n"
    s += "\t},\n\t-- more of them in one mission\n\tonly = {\n"
    for m, vs in sorted(only.items()):
        s += f"\t\t{m} = {{\n"
        for v, gs in vs.items():
            s += f"\t\t\t{v} = {{ " + ", ".join(f"{g} = {row(t)}" for g, t in gs.items()) + " },\n"
        s += "\t\t},\n"
    s += "\t},\n\t-- words that do not fit a mission\n\tnotIn = {\n"
    for m, ids in sorted(no.items()):
        s += f"\t\t{m} = {{ " + ", ".join(f"{i} = true" for i in ids) + " },\n"
    s += "\t},\n}\n"
    out.write_text(s, encoding="utf-8")
    print("Barks.lua:", {v: sum(map(len, g.values())) for v, g in of.items()}, "only:", sum(len(t) for v in only.values() for g in v.values() for t in g.values()))


main()
