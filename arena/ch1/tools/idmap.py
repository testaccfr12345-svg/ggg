#!/usr/bin/env python3
"""idmap.py: line numbers never change under the hands of those who use them.
  idmap.py diff M3 COMMIT            what the ids of story/script_m3.json meant at COMMIT and mean now
  idmap.py fix M3 COMMIT FILE..      moves every id in these files from its old number to the one that has the same words now (all at once, so nothing is moved twice)
  idmap.py merge NEW.json [--write]  a new version of a script comes in: every line that is still there (same or only changed words) keeps the number of the
                                     released file in story/, really new lines get the next free number, lines that are gone leave a hole. Without --write: only the report
Lines, messages on the phone (texts) and their use in scenes, beats and choices are handled."""
import json, re, subprocess, sys, difflib
from pathlib import Path
C = Path(__file__).resolve().parents[1]; REPO = C.parents[1]
KINDS = ("lines", "texts")
def name(m): return "script_hideout.json" if m.upper() in ("H", "HIDEOUT") else f"script_{m.lower()}.json"
def then(m, commit): return json.loads(subprocess.run(["git", "-C", str(REPO), "show", f"{commit}:arena/ch1/story/{name(m)}"], capture_output=True, text=True, check=True).stdout)
def who(l): return l.get("who") or l.get("from") or ""
def used(d):  # order in which ids stand in the scenes: place counts when words changed
    out = []; s = json.dumps([d.get("scenes"), d.get("beats")], ensure_ascii=False)
    for i in re.findall(r'"([A-Za-z0-9]+(?:_[A-Za-z0-9]+)+)"', s):
        if i not in out: out.append(i)
    return {i: n for n, i in enumerate(out)}
def pairs(old, new):  # {id in new: id in old} for lines that are the same or were only reworded
    m = {}
    for kind in KINDS:
        a, b = old.get(kind, {}), new.get(kind, {}); free = dict(a); todo = []
        for i, l in b.items():  # same number, same words
            if i in free and free[i]["text"] == l["text"] and who(free[i]) == who(l): m[i] = i; del free[i]
            else: todo.append(i)
        for i in list(todo):  # same words somewhere else
            for j, k in free.items():
                if k["text"] == b[i]["text"] and who(k) == who(b[i]): m[i] = j; del free[j]; todo.remove(i); break
        pa, pb = used(old), used(new); best = []
        for i in todo:  # reworded: alike in words, or the same number with a neighbour that stayed
            for j, k in free.items():
                r = difflib.SequenceMatcher(None, k["text"].lower(), b[i]["text"].lower()).ratio()
                near = abs(pa.get(j, 9999) / max(1, len(pa)) - pb.get(i, -9999) / max(1, len(pb))) < 0.06
                s = r + (0.15 if near else 0) + (0.25 if i == j else 0) + (0.1 if who(k) == who(b[i]) else -0.2)
                if s > 0.75: best.append((s, i, j))
        for s, i, j in sorted(best, reverse=True):
            if i in todo and j in free: m[i] = j; del free[j]; todo.remove(i)
    return m
def swap(text, m):  # every id at once
    m = {a: b for a, b in m.items() if a != b}
    if not m: return text, 0
    return re.subn(r"(?<![A-Za-z0-9_])(" + "|".join(sorted(map(re.escape, m), key=len, reverse=True)) + r")(?![A-Za-z0-9_])", lambda x: m[x[1]], text)
def main():
    a = sys.argv[1:]
    if len(a) < 2: return print(__doc__)
    if a[0] in ("diff", "fix"):
        old, new = then(a[1], a[2]), json.loads((C / "story" / name(a[1])).read_text()); back = {j: i for i, j in pairs(old, new).items()}
        if a[0] == "diff":
            n = 0
            for kind in KINDS:
                for i, l in old.get(kind, {}).items():
                    t = back.get(i)
                    if t == i: continue
                    n += 1; now = new[kind].get(i, {}).get("text")
                    print(f"{i}: \"{l['text']}\" -> {t or 'gone'}" + (f"   ({i} says now: \"{now}\")" if now else ""))
            return print(n, "ids to move")
        for f in a[3:]:
            p = Path(f); s, n = swap(p.read_text(), back); n and p.write_text(s); print(f, n, "ids moved")
        return
    p = Path(a[1]); new = json.loads(p.read_text()); f = C / "story" / p.name; old = json.loads(f.read_text()); m = pairs(old, new); taken = {i for k in KINDS for i in old.get(k, {})}
    full = dict(m); fresh = []
    for kind in KINDS:
        for i in new.get(kind, {}):
            if i in m: continue
            if i not in taken: taken.add(i); fresh.append(i); continue  # a new line with a number nobody ever had
            stem, d = re.match(r"^(.*?)(\d+)([a-z]?)$", i).groups()[:2] if re.match(r"^(.*?)(\d+)([a-z]?)$", i) else (i + "_", "01")
            n = max([int(x[1]) for t in taken if (x := re.match("^" + re.escape(stem) + r"(\d+)", t))] + [0]) + 1
            full[i] = f"{stem}{n:0{max(2, len(d))}d}"; taken.add(full[i]); fresh.append(full[i])
    s, n = swap(p.read_text(), full); out = json.loads(s); words = [i for k in KINDS for i, l in out.get(k, {}).items() if i in old.get(k, {}) and l["text"] != old[k][i]["text"]]
    gone = [i for k in KINDS for i in old.get(k, {}) if i not in out.get(k, {})]
    assert sum(len(out.get(k, {})) for k in KINDS) == sum(len(new.get(k, {})) for k in KINDS), "two lines got the same number"
    print(f"{p.name}: {n} places renamed, {len(words)} lines with other words, {len(fresh)} new: {' '.join(fresh[:12])}, {len(gone)} gone: {' '.join(gone[:12])}")
    if "--write" in a: f.write_text(json.dumps(out, indent=1, ensure_ascii=False) + "\n"); print("written", f.relative_to(REPO))
main()
