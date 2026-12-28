#!/usr/bin/env python3
"""listen.py [outdir] [--packs DIR] [--worst 20] [--mp3 DIR] : the last test before an upload, and the list of the least good lines.

Hears every line once more OUT OF THE PACKED OGG FILES, at the place that stands in the table (without packs: the single files), and
compares the words. Then it guesses how natural a line sounds (UTMOS, 1 to 5, people reach about 4) and names the least good lines with
the reason. Writes outdir/listen.json. --mp3 writes one mp3 per person with all his lines, for human ears.
"""
import argparse
import json
import os
import subprocess
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from vs.where import CODE, GAME, ROOT, own_python  # noqa: E402
if __name__ == "__main__":
    own_python()
for _k in ("OMP_NUM_THREADS", "MKL_NUM_THREADS", "OPENBLAS_NUM_THREADS"):
    os.environ[_k] = os.environ.setdefault("VOICE_THREADS", "2")
import numpy as np  # noqa: E402

SR = 44100


def decode(path):
    p = subprocess.run(["ffmpeg", "-v", "error", "-i", path, "-f", "f32le", "-ac", "1", "-ar", str(SR), "-"], capture_output=True, check=True)
    return np.frombuffer(p.stdout, np.float32)


def main():
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("outdir", nargs="?", default=os.path.join(ROOT, "lines"))
    ap.add_argument("--packs", default=os.path.join(GAME, "audio/voice/packs"))
    ap.add_argument("--worst", type=int, default=20)
    ap.add_argument("--mp3", default="")
    ap.add_argument("--ids", default="", help="only these lines, with commas")
    a = ap.parse_args()
    from vs import audio as A
    from vs.judge import Words, Mos, cut_carrier, sounds_like, syllables, word_error
    from say import NAMES, spanish
    rep = json.load(open(os.path.join(a.outdir, "report.json"), encoding="utf-8"))
    order = list(json.load(open(os.path.join(CODE, "cast.json"), encoding="utf-8"))["people"])
    tp = os.path.join(a.packs, "table.json")
    table = json.load(open(tp, encoding="utf-8"))["lines"] if os.path.exists(tp) else {}
    only = {i for i in a.ids.split(",") if i}
    ids = [i for i in rep if (not only or i in only) and rep[i].get("file") and (i in table or os.path.exists(os.path.join(a.outdir, rep[i]["file"])))]
    ids.sort(key=lambda i: (table.get(i, {}).get("file", ""), table.get(i, {}).get("start", 0)))
    print(f"{len(ids)} lines, {sum(i in table for i in ids)} of them out of the packed files", flush=True)
    hear, mos, out, now, sound, people = Words(), Mos(), {}, None, None, {}
    longer = {}                                                  # a long line of everybody: a single word is only understood in front of one
    for i, r in rep.items():
        if r.get("file") and r.get("word_error", 1) == 0 and len(r["text"].split()) >= 5 and not spanish(r["text"]) and r["duration"] < longer.get(r["who"], (99,))[0]:
            longer[r["who"]] = (r["duration"], i)
    for i in ids:
        r = rep[i]
        if i in table:
            t = table[i]
            if t["file"] != now:
                now, sound = t["file"], decode(os.path.join(a.packs, t["file"] + ".ogg"))
            x = sound[int(t["start"] * SR): int(t["end"] * SR)]
        else:
            x = A.load(os.path.join(a.outdir, r["file"]), SR)[0]
        say, text = r.get("say") or r["text"], r["text"]
        words = None
        if syllables(say) <= 4 and r["who"] in longer:
            j = longer[r["who"]][1]
            tail = A.load(os.path.join(a.outdir, rep[j]["file"]), SR)[0] if os.path.exists(os.path.join(a.outdir, rep[j]["file"])) else None
            if tail is not None:
                y = np.concatenate([x, np.zeros(int(0.3 * SR), np.float32), tail])
                q = cut_carrier(y, SR, hear.timed(y, SR)[1], rep[j].get("say") or rep[j]["text"], True)
                words = q[1] if q else None
        if words is None:
            words = hear.hear(x, SR)
        e = min(word_error(say, words, NAMES), word_error(text.replace("*", ""), words, NAMES))
        if spanish(text):
            e = 0.0 if sounds_like(text, words) >= 0.6 else 1.0
        m = mos.score(x, SR)
        if len(x) < 0.9 * SR:                                    # too short for a fair guess
            m = max(m, 3.4)
        whisper = r.get("chain") == "whisper"
        why, bad = [], 0.0
        if e > 0.001:
            why.append(f"heard {words!r}")
            bad += 3.0 * e
        if m < (2.6 if whisper else 3.4):
            why.append(f"sounds a little artificial ({m:.1f} of 5)")
        bad += max(0.0, (3.0 if whisper else 3.9) - m)
        if r.get("end", 1) < 0.05:
            why.append("ends abruptly")
            bad += 0.6
        if not whisper and r.get("duration", 0) > 1.2 and r.get("pitch_spread", 9) < 1.3:
            why.append("monotone")
            bad += 0.5
        if r.get("pause", 0) > 0.9:
            why.append(f"a hole of {r['pause']:.1f} s")
            bad += 0.4
        for b in r.get("bad") or []:
            if b not in ("words", "cut off", "pause"):
                why.append(b)
                bad += 1.0
        out[i] = dict(who=r["who"], text=text, heard=words, word_error=round(e, 3), mos=round(m, 2), why=why, bad=round(bad, 3))
        people.setdefault(r["who"], []).append((i, x.copy()))
    worst = sorted(out, key=lambda i: -out[i]["bad"])
    print(f"words right: {sum(out[i]['word_error'] <= 0.001 for i in out)} of {len(out)}, natural (guess): middle {np.median([o['mos'] for o in out.values()]):.2f} of 5")
    for w in sorted(people, key=lambda w: (order.index(w) if w in order else 999, w)):
        s = [out[i]["mos"] for i, _ in people[w]]
        print(f"  {w:12s} {len(s):3d} lines, natural {np.median(s):.2f}, lowest {min(s):.2f}")
    print(f"The {min(a.worst, len(worst))} least good lines:")
    for i in worst[: a.worst]:
        o = out[i]
        print(f"  {i} {o['who']} {o['text']!r}: {'; '.join(o['why']) or 'nothing wrong, only the lowest guess'} ({o['mos']:.1f})")
    json.dump(dict(lines=out, worst=worst), open(os.path.join(a.outdir, "listen.json"), "w", encoding="utf-8"), indent=1, ensure_ascii=False)
    if a.mp3:
        import soundfile as sf
        os.makedirs(a.mp3, exist_ok=True)
        for w, L in people.items():
            y = np.concatenate([z for _, x in L for z in (x, np.zeros(int(0.6 * SR), np.float32))])
            sf.write(os.path.join(a.mp3, w + ".wav"), y, SR)
            subprocess.run(["ffmpeg", "-v", "error", "-y", "-i", os.path.join(a.mp3, w + ".wav"), "-b:a", "128k", os.path.join(a.mp3, w + ".mp3")], check=True)
            os.remove(os.path.join(a.mp3, w + ".wav"))
        print("mp3 files:", a.mp3)


if __name__ == "__main__":
    main()
