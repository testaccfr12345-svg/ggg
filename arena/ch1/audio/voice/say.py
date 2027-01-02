#!/usr/bin/env python3
"""say.py [files ...] [outdir] : speaks every line with the voice of its person and checks every take by listening.

Without files: all words of the game (src/missions/*_Words.lua) and the shouts of the guards. Without outdir: <studio>/lines.
Finished lines stay finished: start it again and it goes on where it stopped. Lines whose words, mood or voice changed are made again,
and lines that never got a good take get new tries.

A line: {"id": "M2_CONTA_01", "who": "CONTA", "text": "...", "say": "...", "mood": "calm threat", "fx": "dry"}
  say   optional, what is really spoken when it differs from the text on screen. *word* = lean on this word,
        [short pause] [pause] [long pause] = 0.25, 0.5 and 1 second of nothing (the gap that is there gets longer)
  mood  free words, see vs/moods.py
  fx    dry whisper shout phone radio head room hall. Phone, radio, head and rooms are NOT in the files, because the game puts
        them on top (Mix.lua). With --chain they are.

Writes outdir/<id>.wav (44.1 kHz mono, -18 LUFS, true peak under -1.5 dBTP, 30 ms of quiet at both ends) and outdir/report.json.

It works in two steps that never share the memory: first the speech model makes takes of a block of lines and is closed again (1.7 GB),
then the listener turns them into sound, checks them and keeps the best (2.6 GB). Lines without a good take get new seeds and a
softer mood in the next round.
"""
import argparse
import glob
import hashlib
import json
import os
import re
import shutil
import subprocess
import sys
import time
from concurrent.futures import ThreadPoolExecutor

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from vs.where import CODE, ROOT, own_python  # noqa: E402
if __name__ == "__main__":
    own_python()
if "--listen" in sys.argv or "--refinish-job" in sys.argv:    # before numpy and torch are loaded
    for _k in ("OMP_NUM_THREADS", "MKL_NUM_THREADS", "OPENBLAS_NUM_THREADS"):
        os.environ[_k] = os.environ.get("VOICE_THREADS", "1")

import numpy as np  # noqa: E402
from vs import words  # noqa: E402
from vs.danger import danger  # noqa: E402
from vs.judge import syllables  # noqa: E402

VERSION = 3                                                     # another number makes every line again
SR = 44100
PAUSE = {"short": 0.25, "": 0.5, "long": 1.0}
# One or two words alone often come out wrong. They are spoken in front of a second sentence or behind one, and cut out where it is silent.
CARRIER = {"en_us": ("Seven birds flew over the quiet river.", "The river was quiet that morning."),
           "es": ("Siete pájaros volaron sobre el río.", "El río estaba tranquilo esa mañana.")}
FX = ("dry", "phone", "radio", "whisper", "shout", "head", "room", "hall")
NAMES = ("vargo", "marco", "sal", "elena", "rosa", "beto", "tito", "memo", "nuevo", "conta", "goyo", "flaco", "rafa", "daniel", "hermano",
         "rulo", "roolo", "tio", "tee", "loader")
NOT_IN_KEY = ("print", "sim_min", "f0", "role", "voice", "made_from")                   # changes that need no new take


# ------------------------------------------------------------------ input
def load_cast(path):
    c = json.load(open(path, encoding="utf-8"))
    for p in c["people"].values():
        p["_emb"] = np.load(os.path.join(CODE, p["emb"])).reshape(-1).astype(np.float32)
        f = os.path.join(CODE, p.get("print") or "-")
        p["_print"] = np.load(f).reshape(-1) if os.path.exists(f) else None
    return c


def person(cast, who):
    """M2_1 -> V1 (cast.json, men), V1 or GUNMAN_A or CONTA -> his entry."""
    w = re.sub(r"[^A-Z0-9]+", "_", str(who).strip().upper()).strip("_")
    w = cast.get("men", {}).get(w, w)
    w = cast.get("alias", {}).get(w, w)
    if w not in cast["people"]:
        raise SystemExit(f"nobody in cast.json is called {who!r}")
    return w, cast["people"][w]


def spoken(line):
    """What the voice says: no stage directions, always an end mark. -> text, pauses [(words before it, seconds)]"""
    t = (line.get("say") or line.get("text") or "").strip()
    t = re.sub(r"\s*[\[\(](short |long |)(?:pause|beat)[\]\)]\s*", lambda m: f" \ue000{m.group(1).strip().lower()}\ue001 ", t, flags=re.I).strip()
    t = re.sub(r"\*?[\[\(<][^\]\)>]*[\]\)>]\*?", " ", t)
    t = t.replace("…", "...").replace("—", ", ").replace("–", ", ").replace("“", '"').replace("”", '"').replace("’", "'")
    out, gaps = [], []
    for w in t.split():
        m = re.fullmatch("\ue000(.*)\ue001", w)
        if not m:
            out.append(w)
        elif out:
            gaps.append((len(out), PAUSE[m.group(1)]))
            if out[-1][-1] not in ".!?,;:*\"":                  # without a mark there would be no gap at all
                out[-1] += ","
    gaps = [g for g in gaps if g[0] < len(out)]
    t = " ".join(out)
    lead = len(t.split()) and re.match(r"\.\.\.\s*", t)
    if lead:                                                    # "...Yeah." the dots are for the eye
        t = t[lead.end():]
    if t.isupper() and len(t) > 3:
        t = t.capitalize()
    if t and t[-1] not in ".!?,\"'*":
        t += "."
    return t[:1].upper() + t[1:], gaps


def spanish(text):
    return any(c in text for c in "¡¿")


def lean(text):
    """*word* -> plain text and the places the voice leans on."""
    out, spans, i = "", [], 0
    for m in re.finditer(r"\*([^*]+)\*", text):
        out += text[i:m.start()]
        spans.append((len(out), len(out) + len(m.group(1))))
        out += m.group(1)
        i = m.end()
    return (out + text[i:]).replace("*", ""), spans


def plan(line, cast, rnd):
    """What the engine gets for this line in this round. Later rounds play the mood softer, that is what most often helps."""
    from vs.moods import recipe
    who, p = person(cast, line["who"])
    text, gaps = spoken(line)
    text, strong = lean(text)
    soft = [1.0, 0.8, 0.55, 0.3, 0.0][min(rnd, 4)]
    mood = line.get("mood") or p.get("mood") or ""
    if line.get("fx") == "whisper" and "whisper" not in mood:
        mood += " whisper"
    r = recipe(mood, p.get("mood_scale", 1.0) * soft)
    if line.get("fx") == "shout" and "shout" not in r["words"]:
        r["controls"]["delivery.loud"] = r["controls"].get("delivery.loud", 0.0) + 1.0 * soft
    c = dict(p.get("raw") or {})
    for src in (r["controls"], p.get("always") or {}):
        for k, v in src.items():
            c[k] = c.get(k, 0.0) + v
    lang = "es" if spanish(text) else "en_us"
    job = dict(text=text, controls=c, laci=True, emb=p["_emb"], language=lang)
    if strong and rnd < 2:
        job["spans"] = [dict(start=a, end=b, controls={"emphasis_nv_nodur.emphasis": 3.2, "mood.arousal": 0.8}) for a, b in strong]
    if p.get("rate") is not None:
        hurry = 3 * rnd if line.get("longest") else 0          # the film does not wait: faster in every round
        job["condition_buckets"] = {"speaking_rate": int(max(0, min(29, p["rate"] + r["rate"] * 1.6 + hurry)))}
    job.update(p.get("sampling") or {})
    n, syl = len(text.split()), syllables(text)
    carrier = CARRIER[lang] if n <= 2 or syl <= 3 or (rnd > 0 and syl <= 6) else None
    return who, p, text, r, dict(job=job, gaps=gaps, carrier=carrier)


def with_carrier(x, k):
    """The text of take number k: the sentence stands behind the line in one take and before it in the next one."""
    job, c = x["job"], x["carrier"]
    if not c:
        return job
    if k % 2 == 0:
        return dict(job, text=job["text"] + " " + c[0])
    n = len(c[1]) + 1
    return dict(job, text=c[1] + " " + job["text"], **({"spans": [dict(q, start=q["start"] + n, end=q["end"] + n) for q in job["spans"]]} if job.get("spans") else {}))


def seeds(line, rnd, n):
    h = int(hashlib.sha1(line["id"].encode()).hexdigest()[:8], 16)
    return [(h + 7919 * (rnd * 100 + k) + 104729 * line.get("again", 0)) & 0x7FFFFFFF for k in range(n)]


# ------------------------------------------------------------------ step 1: takes
def make_takes(lines, cast, rnd, n, work, threads):
    from vs import z3
    todo = []
    for l in lines:
        x = plan(l, cast, rnd)[4]
        for k, s in enumerate(seeds(l, rnd, n)):
            f = os.path.join(work, f"{l['id']}~{l['key']}~{rnd}~{s}.npy")
            if not os.path.exists(f):
                todo.append((f, s, with_carrier(x, k)))
    for _ in range(4):
        if not todo:
            return
        gone, again = [], []

        def one(q):
            f, s, job = q
            if gone:
                again.append(q)
                return
            try:
                c = z3.codes(seed=s, **job)
                if len(c) > 2:
                    np.save(f, c.astype(np.int16))
            except OSError as e:                                 # the server is not there any more (killed for lack of memory?)
                gone.append(str(e))
                again.append(q)
            except Exception as e:
                print("  take failed:", os.path.basename(f), str(e)[:160], flush=True)
        with z3.Server(threads=threads, batch=4), ThreadPoolExecutor(6) as pool:
            list(pool.map(one, todo))
        todo = again
        if gone:
            print(f"  the speech server stopped ({gone[0][:80]}), {len(todo)} takes to go, starting it again", flush=True)
    if todo:
        raise SystemExit("the speech server stops again and again: is there enough memory (2 GB)?")


# ------------------------------------------------------------------ step 2: listen
class Listener:
    def __init__(self, natural=True):
        from vs.judge import Mos, Speaker, Words
        self.w, self.s, self.n = Words(), Speaker(), Mos() if natural else None

    def __call__(self, x, text, line, p, want, loud=0.0, carrier=None, behind=True, gaps=()):
        """-> the sound of the line (without the sentence that helped to speak it, with its pauses), what was measured"""
        from vs.judge import add_pauses, cut_carrier, measure, sounds_like, word_error
        heard, timed = self.w.timed(x, SR)
        deep = 99.0
        if carrier:
            q = cut_carrier(x, SR, timed, carrier[0 if behind else 1], behind)
            if q is None or len(q[0]) < 0.15 * SR:
                return x, dict(score=50.0, bad=["words"], asr=heard, wer=1.0, f0=0.0, f0_sd=0.0, voiced=0.0, rate=0.0, sim=0.0, pause_max=0.0, fall=0.0,
                               mos=0.0)
            x, heard, deep = q
        if gaps:
            x = add_pauses(x, SR, timed, text, gaps)
        m, bad = measure(x, SR, text), []
        m["asr"] = heard
        m["wer"] = min(word_error(t, m["asr"], NAMES) for t in (text, (line.get("text") or text).replace("*", "")))
        if spanish(text):                                        # the recogniser knows only English
            m["wer"] = 0.0 if sounds_like(text, m["asr"]) >= 0.6 else 1.0
        n = len(text.split())
        whisper = want == "whisper"
        if m["wer"] > (0.0 if n <= 3 else (0.13 if n <= 8 else 0.16)) + 1e-6:
            bad.append("words")
        if m["fall"] < 0.03 or deep < 20:
            bad.append("cut off")
        asked = max([s for _, s in gaps], default=0.0)
        if m["pause_max"] > asked + (1.15 if sum(text.count(c) for c in ".!?,;:") > 1 else 0.75):
            bad.append("pause")
        if m["clip"] > 0.0006:
            bad.append("clipping")
        if n > 2 and not 1.6 <= m["rate"] <= 9.5:
            bad.append("speed")
        over = (m["voice"] / p.get("speed", 1.0) + 0.08) / line["longest"] if line.get("longest") else 0.0
        if over > 1.1:
            bad.append("too long")
        off = 0.0                                                # how far his pitch is from where it should be, in octaves
        if p.get("f0") and m["f0"] > 0 and not whisper and m["voice"] > 0.5:
            lo, hi = p["f0"][0], p["f0"][1] * (1.0 + 0.3 * loud)     # who shouts or is afraid speaks higher
            off = abs(float(np.log2(m["f0"] / min(max(m["f0"], lo), hi))))
            if off > 0.42:
                bad.append("pitch")
        m["sim"] = float(self.s.embed(x, SR) @ p["_print"]) if p["_print"] is not None else 0.0
        if p["_print"] is not None and m["voice"] > 0.9 and m["sim"] < p.get("sim_min", 0.3) - (0.18 if whisper else 0.0):
            bad.append("other voice")
        # right words first, then the person, then a living melody, an end that rings out and no holes
        s = 6.0 * m["wer"] + 1.6 * (1 - m["sim"]) + 1.5 * len(bad)
        s += 0.35 * max(0.0, 1.6 - m["f0_sd"]) + 0.15 * max(0.0, m["f0_sd"] - 5.0) + 0.8 * max(0.0, m["pause_max"] - 0.7)
        s += 5.0 * max(0.0, 0.10 - m["fall"]) + 1.5 * off + 4.0 * max(0.0, over - 1.0)
        if whisper:
            s += 1.2 * max(0.0, m["voiced"] - 0.25)
        m["mos"] = self.n.score(x, SR) if self.n else 0.0
        if self.n:                                               # which take sounds more like a living person
            s += (1.0 if m["voice"] > 0.9 else 0.4) * max(0.0, 4.6 - m["mos"])
        m["score"], m["bad"] = float(s), bad
        return x, m


def mouth(x, sr=SR, per=12):
    """12 loudness values a second, 0-9, one digit each (the faces move with it)."""
    w, n = sr / per, max(1, int(np.ceil(len(x) / sr * per)))
    r = np.array([np.sqrt(np.mean(x[int(i * w): max(int(i * w) + 1, int((i + 1) * w))] ** 2) + 1e-12) for i in range(n)])
    d = 20 * np.log10(r)
    v = np.clip((d - np.percentile(d, 92) + 26.0) / 26.0, 0, 1)
    return "".join(str(int(round(9 * a ** 1.15))) for a in v)


def level(x):
    """Every take at the same loudness, so that checks and effects work the same on quiet and on loud ones. -> sound, how loud it was"""
    from vs import audio as A
    was = A.lufs(x, SR)
    return x * np.float32(10 ** (float(np.clip(-23.0 - was, -20, 30)) / 20)), was


def finish(x, p, fx, longest=None):
    """Speed, pitch, throat -> chain -> 30 ms ends -> equal loudness. The mouth follows the dry voice."""
    from vs import audio as A, fx as F
    dry = F.body(level(x)[0], SR, p.get("speed", 1.0), p.get("pitch", 0.0), p.get("throat", 1.0))
    dry = F.trim(dry, soft=0.04 if A.fall(dry, SR) < 0.07 else 0.0)            # an end like a cut tape gets a softer one
    if longest and len(dry) / SR > longest:                  # a line of the film: up to 12 % faster, the pitch stays
        dry = F.trim(F.rubber(dry, SR, tempo=min(1.12, len(dry) / SR / (longest - 0.01))))
    e = p.get("eq") or {}
    z = np.asarray(F.FX[fx](dry, warm=e.get("warm", 0.0), air=e.get("air", 0.0)), np.float32)
    if len(z) > len(dry):                                    # rooms ring out
        z = F.trim(z, tail_db=-50.0)
    z = F.loudness(z, -18.0, -1.7)
    k = int(0.004 * SR)
    z[:k] *= np.linspace(0, 1, k)
    z[-k:] *= np.linspace(1, 0, k)
    m = np.zeros(len(z), np.float32)
    m[: min(len(z), len(dry))] = dry[: len(z)]
    return z.astype(np.float32), mouth(m)


def chain(line, r, p, dry):
    """What stands in the file. Loudspeakers and rooms only with --chain."""
    fx = line.get("fx") or r["fx"] or p.get("fx") or "dry"
    if r["want"] == "whisper":
        return "whisper" if dry or fx not in ("phone", "radio", "room", "hall") else fx
    return "dry" if fx in ("shout", "head", "whisper") or (dry and fx in ("phone", "radio", "room", "hall")) else fx


def tell(id_, d):
    print("@" + json.dumps([id_, d], ensure_ascii=False), flush=True)


def listen(jobfile):
    """Runs as its own process, so its memory is free again before the speech model comes back. One json line per finished line."""
    from vs import audio as A
    from vs.zac import Zac
    J = json.load(open(jobfile, encoding="utf-8"))
    cast, out, work, rnd = load_cast(J["cast"]), J["out"], J["work"], J["round"]
    hear, zac = Listener(J.get("natural", True)), Zac("keep2_plain", int(os.environ.get("VOICE_THREADS", "1")))
    os.makedirs(os.path.join(out, "codes"), exist_ok=True)
    for l in J["lines"]:
        who, p, text, r, x = plan(l, cast, rnd)
        gaps, carrier = x["gaps"], x["carrier"]
        old, best, tries = l.get("old"), None, 0
        c = r["controls"]
        loud = min(1.0, max(0.0, c.get("delivery.loud", 0) / 1.5, c.get("emotions.scared", 0) / 4.0, c.get("mood.arousal", 0) / 2.0))
        fs = [(os.path.join(work, f"{l['id']}~{l['key']}~{rnd}~{s}.npy"), k) for k, s in enumerate(seeds(l, rnd, J["takes"]))]
        fs = [q for q in fs if os.path.exists(q[0])]
        for (f, k), x in zip(fs, zac.decode([np.load(f) for f, _ in fs]) if fs else []):
            tries += 1
            x, was = level(x)
            x, m = hear(x, text, l, p, r["want"], loud, carrier, k % 2 == 0, gaps)
            if was < -46:
                m["bad"].append("too quiet")
            m["seed"], m["f"] = int(f.rsplit("~", 1)[1][:-4]), f
            if J["keep"]:
                os.makedirs(os.path.join(out, "takes"), exist_ok=True)
                A.save(os.path.join(out, "takes", f"{l['id']}_{rnd}_{m['seed']}.wav"), x)
            if best is None or (bool(m["bad"]), m["score"]) < (bool(best[1]["bad"]), best[1]["score"]):
                best = (x, m)
        tries += (old or {}).get("takes", 0)
        if best is None and not old:
            d = dict(who=who, by=l["by"], text=l.get("text"), ok=False, bad=["no take"], score=99.0, again=l.get("again", 0), takes=tries, rounds=rnd + 1, key=l["key"], src=l["src"])
        elif best is None or (old and old.get("file") and (bool(old["bad"]), old["score"] + (0 if old.get("natural") else 0.6)) <= (
                bool(best[1]["bad"]), best[1]["score"])):
            d = dict(old, takes=tries, rounds=rnd + 1, again=l.get("again", 0))
        else:
            x, m = best
            fx = chain(l, r, p, J["dry"])
            y, mo = finish(x, p, fx, l.get("longest"))
            A.save(os.path.join(out, l["id"] + ".wav"), y)
            if carrier or gaps:                                   # was cut or stretched by hand: keep the sound itself
                A.save(os.path.join(out, "codes", l["id"] + ".wav"), x)
            else:
                np.save(os.path.join(out, "codes", l["id"] + ".npy"), np.load(m["f"]).astype(np.int16))      # 1 kB: enough to finish it again
            d = dict(who=who, by=l["by"], text=l.get("text"), say=text, mood=l.get("mood"), fx=l.get("fx"), chain=fx, file=l["id"] + ".wav", src=l["src"],
                     extra=bool(l.get("extra")), again=l.get("again", 0), duration=round(len(y) / SR, 3), heard=m["asr"], word_error=round(m["wer"], 3), seed=m["seed"], round=rnd,
                     rounds=rnd + 1, takes=tries, pitch=round(m["f0"] * 2 ** (p.get("pitch", 0.0) / 12), 1), pitch_spread=round(m["f0_sd"], 2),
                     voiced=round(m["voiced"], 2), rate=round(m["rate"], 2), same_voice=round(m["sim"], 3), natural=round(m["mos"], 2), pause=round(m["pause_max"], 2),
                     end=round(m["fall"], 3), lufs=round(A.lufs(y, SR), 2), peak=round(A.true_peak_db(y, SR), 2), score=round(m["score"], 3),
                     ok=not m["bad"], bad=m["bad"], mouth=mo, key=l["key"])
        tell(l["id"], d)


def refinish(jobfile):
    """Sound, chain and loudness again from the saved codes (another fx, another throat, the big decoder). No new speaking."""
    from vs import audio as A
    from vs.zac import Zac
    J = json.load(open(jobfile, encoding="utf-8"))
    cast, out = load_cast(J["cast"]), J["out"]
    zac = Zac(J["decoder"], int(os.environ.get("VOICE_THREADS", "1")))
    for l in J["lines"]:
        f, g, d = os.path.join(out, "codes", l["id"] + ".npy"), os.path.join(out, "codes", l["id"] + ".wav"), l["old"]
        if not d or not (os.path.exists(f) or os.path.exists(g)):
            continue
        who, p, text, r, _ = plan(l, cast, d.get("round", 0))
        fx = chain(l, r, p, J["dry"])
        x = A.load(g, SR)[0] if os.path.exists(g) and (not os.path.exists(f) or os.path.getmtime(g) > os.path.getmtime(f)) else zac.decode([np.load(f)])[0]
        y, mo = finish(x, p, fx, l.get("longest"))
        A.save(os.path.join(out, l["id"] + ".wav"), y)
        d.update(duration=round(len(y) / SR, 3), fx=l.get("fx"), chain=fx, lufs=round(A.lufs(y, SR), 2), peak=round(A.true_peak_db(y, SR), 2), mouth=mo,
                 key=l["key"])
        tell(l["id"], d)


# ------------------------------------------------------------------ the run
def main():
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("what", nargs="*", help="files with lines (.lua or .json), at the end the folder for the result")
    ap.add_argument("--cast", default=os.path.join(CODE, "cast.json"))
    ap.add_argument("--takes", type=int, default=2, help="takes of every line in a round")
    ap.add_argument("--rounds", type=int, default=4, help="how many rounds a line gets until a take is good")
    ap.add_argument("--best", type=int, default=1, help="for the final version: also good lines get new takes until they had so many, the best stays")
    ap.add_argument("--block", type=int, default=100, help="lines between two changes from speaking to listening")
    ap.add_argument("--threads", type=int, default=2, help="4 on a machine that has nothing else to do")
    ap.add_argument("--who", default="", help="only these people, with commas")
    ap.add_argument("--ids", default="", help="only these lines, with commas")
    ap.add_argument("--redo", action="store_true", help="make the chosen lines again even if they are finished")
    ap.add_argument("--chain", action="store_true", help="phone / radio / room are in the files (without it the game does that itself)")
    ap.add_argument("--keep", action="store_true", help="keep all takes as wav in outdir/takes")
    ap.add_argument("--quick", action="store_true", help="do not ask which take sounds more natural (0.5 GB less, a little faster)")
    ap.add_argument("--list", action="store_true", help="only say what there is to do")
    ap.add_argument("--refinish", action="store_true", help="only the last step again (throat, chain, loudness) from the saved codes, fast")
    ap.add_argument("--decoder", default="keep2_plain", choices=["keep2_plain", "full_mr"], help="with --refinish: full_mr = the big decoder")
    a = ap.parse_args()
    a.dry = not a.chain
    files = [f for f in a.what if f.endswith((".lua", ".json"))]
    rest = [f for f in a.what if f not in files]
    if len(rest) > 1:
        raise SystemExit("more than one folder for the result: " + " ".join(rest))
    out = os.path.abspath(rest[0] if rest else os.path.join(ROOT, "lines"))
    cast = load_cast(a.cast)
    if a.cast == ap.get_default("cast"):
        cast["men"] = words.men_table(cast["men"])
    if files:
        L = words.read(files, cast.get("men"))
    else:
        import shouts
        L = words.read(words.all_files(), cast.get("men")) + shouts.everything()
    work = os.path.join(out, ".work")
    os.makedirs(work, exist_ok=True)
    rp = os.path.join(out, "report.json")
    rep = json.load(open(rp, encoding="utf-8")) if os.path.exists(rp) else {}

    def store():
        json.dump(rep, open(rp + ".tmp", "w", encoding="utf-8"), indent=0, ensure_ascii=False)
        os.replace(rp + ".tmp", rp)

    only_w = {person(cast, w)[0] for w in a.who.split(",") if w.strip()}
    only_i = {i.strip() for i in a.ids.split(",") if i.strip()}
    known = {l["id"] for l in L}
    moved = {r["key"]: i for i, r in rep.items() if i not in known and r.get("ok") and r.get("file")}      # same words, but the line has a new id
    todo, limits = [], words.longest()
    f = os.path.join(CODE, "play.json")                         # how to play lines whose stage direction the machine does not understand
    notes = json.load(open(f, encoding="utf-8")) if os.path.exists(f) else {}
    for l in L:
        q = notes.get(l["id"])
        if q and q["text"] == l["text"]:
            l.update({k: q[k] for k in ("mood", "say") if q.get(k)})
        w, p = person(cast, l["who"])
        l["longest"] = limits.get(l["id"])
        l["fx"] = (l.get("fx") or "").strip().lower() or None
        if l["fx"] and l["fx"] not in FX:
            raise SystemExit(f"{l['id']}: unknown fx {l['fx']!r}")
        l["key"] = hashlib.sha1(json.dumps([VERSION, w, l.get("text"), l.get("say"), l.get("mood"), l["fx"], a.dry, {
            k: v for k, v in p.items() if k[0] != "_" and k not in NOT_IN_KEY}, l["longest"], hashlib.sha1(p["_emb"].tobytes()).hexdigest()],
            sort_keys=True).encode()).hexdigest()[:10]
        if (only_w and w not in only_w) or (only_i and l["id"] not in only_i):
            continue
        r = rep.get(l["id"])
        l["old"], l["rnd"] = None, 0
        if a.refinish:
            if r and r.get("file"):
                l["old"] = r
                todo.append(l)
            continue
        if not (r and r.get("key") == l["key"]) and l["key"] in moved and not a.redo:
            i = moved.pop(l["key"])
            for d, e in ((out, ".wav"), (os.path.join(out, "codes"), ".npy"), (os.path.join(out, "codes"), ".wav")):
                if os.path.exists(os.path.join(d, i + e)):
                    shutil.copyfile(os.path.join(d, i + e), os.path.join(d, l["id"] + e))
            r = rep[l["id"]] = dict(rep[i], file=l["id"] + ".wav", by=l["by"], src=l["src"])
            store()
        if r and r.get("key") == l["key"] and not a.redo and (not r.get("file") or os.path.exists(os.path.join(out, r["file"]))):
            if r["ok"] and r.get("takes", 1) >= a.best:
                continue
            tired = r["ok"] or r.get("rounds", 1) >= a.rounds     # had its rounds in an earlier run: a new run tries again with other seeds
            l["old"], l["rnd"], l["again"] = r, 0 if tired else r.get("rounds", 1), r.get("again", 0) + tired
        if a.redo:
            l["again"] = (r or {}).get("again", 0) + 1            # other seeds than the last time
            for f in glob.glob(os.path.join(work, glob.escape(l["id"]) + "~*.npy")):
                os.remove(f)
        todo.append(l)
    f = os.path.join(CODE, "allow.txt")
    may = {q.split()[0] for q in open(f, encoding="utf-8") if q.strip() and q[0] != "#"} if os.path.exists(f) else set()
    for l in L:
        for why, word in danger(f"{l.get('text') or ''} / {l.get('say') or ''}") if l["id"] not in may else []:
            print(f"  DANGER {l['id']}: {why}: {word!r} in {l.get('text')!r} (pack.py leaves it out until it is allowed)")
    print(f"{len(L)} lines, {len(todo)} to do", flush=True)
    if a.list:
        print("\n".join(f"  {l['id']} {l['by']} ({person(cast, l['who'])[0]}): {l['text']}" for l in todo))
        return
    t0, heard = time.time(), 0.0
    env = dict(os.environ, VOICE_THREADS=str(a.threads))

    def child(mode, part, rnd, each):
        """Runs the listener (or the finisher) as an own process and takes its answers line by line into report.json."""
        jf = os.path.join(work, "job.json")
        json.dump(dict(cast=os.path.abspath(a.cast), out=out, work=work, round=rnd, takes=a.takes, keep=a.keep, dry=a.dry, decoder=a.decoder, natural=not a.quick,
                       lines=part), open(jf, "w", encoding="utf-8"), ensure_ascii=False)
        p = subprocess.Popen([sys.executable, os.path.abspath(__file__), mode, jf], stdout=subprocess.PIPE, text=True, env=env)
        for s in p.stdout:
            if not s.startswith("@"):
                print(s, end="")
                continue
            id_, d = json.loads(s[1:])
            rep[id_] = d
            store()
            each(id_, d)
        if p.wait() != 0:
            raise SystemExit("the listener stopped with an error, start say.py again to go on")

    if a.refinish:
        n = [0]

        def told(id_, d):
            n[0] += 1
        child("--refinish-job", todo, 0, told)
        print(f"finished again: {n[0]} lines in {time.time() - t0:.0f} s", flush=True)
        return
    for rnd in range(a.rounds):
        now = [l for l in todo if l["rnd"] == rnd]
        for i in range(0, len(now), a.block):
            part = now[i:i + a.block]
            t1 = time.time()
            make_takes(part, cast, rnd, a.takes, work, a.threads)
            t2 = time.time()
            byid, k = {l["id"]: l for l in part}, [0]

            def each(id_, d):
                nonlocal heard
                k[0] += 1
                l = byid[id_]
                l["old"], l["rnd"] = d, (99 if d["ok"] else rnd + 1)
                for f in glob.glob(os.path.join(work, glob.escape(id_) + "~*.npy")):
                    os.remove(f)
                heard += d.get("duration", 0)
                print(f"round {rnd + 1} {i + k[0]}/{len(now)} {id_} {d['who']} {d.get('duration', 0):.1f}s words {d.get('word_error', 1):.2f} "
                      f"voice {d.get('same_voice', 0):.2f} {'ok' if d['ok'] else 'AGAIN ' + ','.join(d['bad'])}", flush=True)
            child("--listen", part, rnd, each)
            print(f"-- block: speaking {t2 - t1:.0f} s, listening {time.time() - t2:.0f} s; all so far {time.time() - t0:.0f} s for {heard:.0f} s of speech",
                  flush=True)
    bad = [f"{i} ({', '.join(rep[i]['bad'])})" for i in (l["id"] for l in L) if i in rep and not rep[i]["ok"]]
    f = os.path.join(out, "runs.json")                           # how long it took, for the next estimate
    runs = json.load(open(f, encoding="utf-8")) if os.path.exists(f) else []
    runs.append(dict(at=time.strftime("%Y-%m-%d %H:%M", time.gmtime(t0)), lines=len(todo), seconds=round(time.time() - t0), speech=round(heard, 1),
                     threads=a.threads, takes=a.takes, bad=len(bad)))
    json.dump(runs, open(f, "w", encoding="utf-8"), indent=1)
    print(f"finished in {time.time() - t0:.0f} s. Lines to look at: {'; '.join(bad) if bad else 'none'}", flush=True)


if __name__ == "__main__":
    if len(sys.argv) == 3 and sys.argv[1] == "--listen":
        listen(sys.argv[2])
    elif len(sys.argv) == 3 and sys.argv[1] == "--refinish-job":
        refinish(sys.argv[2])
    else:
        main()
