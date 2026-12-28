#!/usr/bin/env python3
"""pack.py [outdir] : puts the finished lines of say.py into FIVE ogg files: everything one person says lies together in one file.

V_YOU and V_ELENA alone, V_ROSA with the men who only shout (HOME), V_PEOPLE everybody else of the story, V_GUARDS the guard voices with
their shouts: so every file has about a minute left for changes. Vorbis mono 44.1 kHz, 0.25 s of silence between two lines, at most 6:30 and 19 MB a file (Roblox takes 7 minutes and 20 MB).
A file that gets too long gives away its smallest person to the file with the most room, then it leaves out second shouts, and only then a
person gets a second file. Who lies where is kept in packs/table.json, so the change of one person later changes one file.

Lines with words that must not be uploaded are left out and named (vs/danger.py). allow.txt has the ids that may go in all the same.
Every ogg is decoded again and checked. Unchanged files come out byte for byte the same: "same" = no new upload needed.

Writes packs/V_*.ogg, packs/table.json (start and end of every line, for people) and src/shared/VoiceData.lua:
[id] = { file, start, len, mouth }, men = { M2_1 = "V1" }, PARTS = { M1 = { files } }.
"""
import argparse
import hashlib
import json
import os
import re
import subprocess
import sys
import tempfile

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from vs.where import CODE, GAME, ROOT, own_python  # noqa: E402
if __name__ == "__main__":
    own_python()
import numpy as np  # noqa: E402
import soundfile as sf  # noqa: E402
from vs import words  # noqa: E402
from vs.danger import danger  # noqa: E402

SR = 44100
GAP = int(0.25 * SR)
LEAD = int(0.05 * SR)
MAX_S = 6 * 60 + 30
MAX_B = 19 * 1000 * 1000
OWN = {"YOU": "V_YOU", "ELENA": "V_ELENA", "ROSA": "V_ROSA"}
HOME = dict(OWN, **{w: "V_ROSA" for w in ("V7", "V8", "TITO", "FLACO", "RAFA", "MEMO")})


def home(who):
    return HOME.get(who) or ("V_GUARDS" if re.fullmatch(r"V\d", who) else "V_PEOPLE")


def natural(s):
    return [int(t) if t.isdigit() else t for t in re.split(r"(\d+)", s)]


def encode(x, path, q):
    with tempfile.NamedTemporaryFile(suffix=".wav") as t:
        sf.write(t.name, x, SR, subtype="PCM_16")
        subprocess.run(["ffmpeg", "-v", "error", "-y", "-i", t.name, "-ac", "1", "-ar", str(SR), "-map_metadata", "-1", "-c:a", "libvorbis",
                        "-q:a", str(q), "-fflags", "+bitexact", "-flags:a", "+bitexact", path], check=True)
    return os.path.getsize(path)


def check(path, x, spans):
    """Decodes the ogg again: length, the place of every line (largest shift in ms), peak."""
    p = subprocess.run(["ffmpeg", "-v", "error", "-i", path, "-f", "f32le", "-ac", "1", "-ar", str(SR), "-"], capture_output=True, check=True)
    y = np.frombuffer(p.stdout, np.float32)
    worst = 0.0
    for s, e in spans:
        a, b = x[s:e], y[max(0, s - 2205): e + 2205]
        if len(b) < len(a):
            return len(y) / SR, 999.0, float(np.max(np.abs(y)))
        n = 1 << int(np.ceil(np.log2(len(a) + len(b))))
        c = np.fft.irfft(np.fft.rfft(b, n) * np.conj(np.fft.rfft(a, n)), n)
        k = int(np.argmax(c[: len(b) - len(a) + 1])) - min(s, 2205)
        worst = max(worst, abs(k) / SR * 1000)
    return len(y) / SR, worst, float(np.max(np.abs(y)))


def place(length, old):
    """person -> file. length = seconds of every person, old = the places of the last time."""
    where = {w: old.get(w) or home(w) for w in length}
    size = {}
    for w, f in where.items():
        size[f] = size.get(f, 0.0) + length[w]
    for f in sorted(size):
        while size[f] > MAX_S:
            room = sorted((size.get(g, 0.0), g) for g in {home(w) for w in length} if g != f)
            own = sorted((length[w], w) for w in length if where[w] == f and w not in OWN)
            move = [(s, w) for s, w in own if room and room[0][0] + s <= MAX_S]
            if len(own) < 2 or not move:
                break
            enough = [q for q in move if size[f] - q[0] <= MAX_S]
            s, w = enough[0] if enough else move[-1]
            g = room[0][1]
            print(f"{f} is too long: {w} ({s:.0f} s) goes to {g}")
            where[w] = g
            size[f] -= s
            size[g] = size.get(g, 0.0) + s
    return where


def main():
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("dirs", nargs="*", help="folders made by say.py, nothing = <studio>/lines")
    ap.add_argument("--to", default=os.path.join(GAME, "audio/voice/packs"))
    ap.add_argument("--lua", default=os.path.join(GAME, "src/shared/VoiceData.lua"), help="- = none")
    ap.add_argument("--quality", type=float, default=4)
    ap.add_argument("--allow", default="", help="more ids, beside allow.txt")
    ap.add_argument("--only-ok", action="store_true", help="leave out lines that did not pass the check of say.py")
    ap.add_argument("--anew", action="store_true", help="forget who lay where")
    a = ap.parse_args()
    cast = json.load(open(os.path.join(CODE, "cast.json"), encoding="utf-8"))
    f = os.path.join(CODE, "allow.txt")
    known = {q.split()[0] for q in open(f, encoding="utf-8") if q.strip() and q[0] != "#"} if os.path.exists(f) else set()
    lines, allow, left = {}, set(a.allow.split(",")) | known, []
    for d in a.dirs or [os.path.join(ROOT, "lines")]:
        for i, r in json.load(open(os.path.join(d, "report.json"), encoding="utf-8")).items():
            f = os.path.join(d, r.get("file") or "-")
            if not os.path.exists(f) or (a.only_ok and not r.get("ok")):
                left.append(f"{i} ({', '.join(r.get('bad') or ['no file'])})")
                continue
            why = danger(f"{r.get('text') or ''} / {r.get('say') or ''}")
            if why and i not in allow:
                left.append(f"{i} ({why[0][0]}: {why[0][1]!r})")
                continue
            if i in lines:
                sys.exit(f"the id {i} is in two folders")
            lines[i] = dict(r, path=f)
    if left:
        print("LEFT OUT:", "; ".join(left))
    if not lines:
        sys.exit("no finished lines")
    os.makedirs(a.to, exist_ok=True)
    tp = os.path.join(a.to, "table.json")
    before = json.load(open(tp, encoding="utf-8")) if os.path.exists(tp) else {}

    # who lies where
    for r in lines.values():
        r["n"] = sf.info(r["path"]).frames
    length = {}
    for r in lines.values():
        length[r["who"]] = length.get(r["who"], 0.0) + (r["n"] + GAP) / SR
    where = place(length, {} if a.anew else before.get("who", {}))
    files = {}
    for i in sorted(lines, key=natural):
        files.setdefault(where[lines[i]["who"]], []).append(i)
    order = list(cast["people"])
    for f in list(files):
        ids = sorted(files[f], key=lambda i: (order.index(lines[i]["who"]), bool(lines[i].get("extra")), natural(i)))
        total = lambda: (LEAD + sum(lines[i]["n"] + GAP for i in ids)) / SR
        cut = [i for i in ids if lines[i].get("extra")]
        while total() > MAX_S and cut:                          # second shouts are the first to go
            ids.remove(cut.pop())
        if len(ids) < len(files[f]):
            print(f"{f}: {len(files[f]) - len(ids)} second shouts left out, so that it stays under {MAX_S} s")
        n, part, size = 1, [], LEAD
        del files[f]
        for i in ids:                                            # still too long: the rest gets a second file
            if part and (size + lines[i]["n"] + GAP) / SR > MAX_S:
                files[f if n == 1 else f"{f}_{n}"] = part
                n, part, size = n + 1, [], LEAD
            part.append(i)
            size += lines[i]["n"] + GAP
        files[f if n == 1 else f"{f}_{n}"] = part

    table, info, bad = {}, {}, 0
    for name in sorted(files):
        parts, pos, here = [np.zeros(LEAD, np.float32)], LEAD, []
        for i in files[name]:
            x, sr = sf.read(lines[i]["path"], dtype="float32")
            if sr != SR:
                sys.exit(f"{lines[i]['path']} has {sr} Hz")
            here.append((i, pos, len(x)))
            parts += [x, np.zeros(GAP, np.float32)]
            pos += len(x) + GAP
        full, path = np.concatenate(parts), os.path.join(a.to, name + ".ogg")
        size = encode(full, path, a.quality)
        seconds, shift, peak = check(path, full, [(s, s + k) for _, s, k in here])
        sha = hashlib.sha1(open(path, "rb").read()).hexdigest()
        same = before.get("files", {}).get(name, {}).get("sha1") == sha
        who = {}
        for i, _, _ in here:
            who[lines[i]["who"]] = who.get(lines[i]["who"], 0) + 1
        info[name] = dict(seconds=round(seconds, 2), megabytes=round(size / 1e6, 2), lines=len(here), people=who, sha1=sha)
        wrong = shift > 3 or seconds > MAX_S + 1 or size > MAX_B
        bad += wrong
        print(f"{name}.ogg {int(seconds // 60)}:{seconds % 60:04.1f}  {size / 1e6:5.2f} MB  {len(here):3d} lines  {'same as before' if same else 'NEW: upload it'}"
              f"  shift {shift:.2f} ms  peak {peak:.2f}{'   <-- LOOK AT THIS' if wrong else ''}\n    " + " ".join(f"{w} {n}" for w, n in who.items()))
        for i, s, k in here:
            table[i] = dict(file=name, start=round(s / SR, 3), len=round(k / SR, 3), mouth=lines[i].get("mouth", ""))
    for f in os.listdir(a.to):                                  # files of an older run
        if re.fullmatch(r"V_\w+\.ogg", f) and f[:-4] not in info:
            os.remove(os.path.join(a.to, f))
            print("old file removed:", f)
    json.dump(dict(files=info, who=where, lines={i: dict(file=t["file"], start=t["start"], end=round(t["start"] + t["len"], 3), who=lines[i].get("by") or lines[i]["who"],
                                                         text=lines[i].get("text")) for i, t in table.items()}),
              open(tp, "w", encoding="utf-8"), indent=1, ensure_ascii=False)
    if a.lua != "-":
        part_files = {}
        shout_files = sorted({t["file"] for i, t in table.items() if re.match(r"V\d_", i)})
        for i, t in table.items():
            m = re.match(r"(M\d+|H\d+)_", i)
            if m and t["file"] not in part_files.setdefault(m.group(1), []):
                part_files[m.group(1)].append(t["file"])
        for g, v in part_files.items():
            v += [f for f in shout_files if g[0] == "M" and f not in v]
            v.sort()
        q = lambda s: json.dumps(s, ensure_ascii=False)
        key = lambda i: i if re.fullmatch(r"[A-Za-z_]\w*", i) else f"[{q(i)}]"
        out = ["-- THE HIT: where every spoken line lies (ReplicatedStorage.VoiceData). Made by audio/voice/pack.py, do not type in here.",
               '-- [line id] = { file, start, len, mouth = "0123..." 12 values a second }. One person = one file. The numbers of the files stand in assets/ids.json.',
               "-- Shouts: <voice>_<group>_<number of the words in Barks>, the own ones of a mission with M1_ in front, words with {name} + _<Name>",
               "-- men = who of the numbered men has which voice (attribute Voice). PARTS = the files a part needs",
               "return {",
               "\tmen = { " + ", ".join(f"{k} = {q(v)}" for k, v in words.men_table(cast["men"]).items()) + " },",
               "\tPARTS = { " + ", ".join(f"{g} = {{ {', '.join(q(f) for f in v)} }}" for g, v in sorted(part_files.items(), key=lambda t: natural(t[0]))) + " },"]
        for i, t in table.items():
            out.append(f'\t{key(i)} = {{ file = "{t["file"]}", start = {t["start"]:.3f}, len = {t["len"]:.3f}, mouth = "{t["mouth"]}" }},')
        os.makedirs(os.path.dirname(os.path.abspath(a.lua)), exist_ok=True)
        open(a.lua, "w", encoding="utf-8").write("\n".join(out + ["}\n"]))
    print(f"{len(table)} lines in {len(info)} files, {sum(v['seconds'] for v in info.values()) / 60:.1f} minutes, {sum(v['megabytes'] for v in info.values()):.1f} MB"
          + (f"   {bad} FILES ARE NOT RIGHT" if bad else ""))
    if bad:
        sys.exit(1)


if __name__ == "__main__":
    main()
