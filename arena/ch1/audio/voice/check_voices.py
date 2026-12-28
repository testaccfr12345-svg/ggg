#!/usr/bin/env python3
"""check_voices.py [outdir ...] [--prints] : is everybody one person, and is nobody somebody else?

Joins the finished lines of a person to pieces of 5 to 8 seconds (one short line alone says little) and compares the speaker prints
(ECAPA, cosine, 1 = the same recording):
  own    how close his pieces are to each other        nearest   the closest other person        pitch   median of his lines, Hz
Lists the single lines that sound more like somebody else. Writes outdir/voices.json.
--prints  also writes the voice prints of these people into cast/print and cast.json, from the raw takes (outdir/codes): say.py then
          throws away takes that came out as another voice or another pitch.
"""
import argparse
import json
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from vs.where import CODE, ROOT, own_python  # noqa: E402
if __name__ == "__main__":
    own_python()
for _k in ("OMP_NUM_THREADS", "MKL_NUM_THREADS", "OPENBLAS_NUM_THREADS"):
    os.environ[_k] = os.environ.setdefault("VOICE_THREADS", "2")
import numpy as np  # noqa: E402

SR = 44100


def pieces(xs, lo=5.0, hi=8.0):
    """Lists of line numbers whose sound together is long enough."""
    out, cur, n = [], [], 0.0
    for i, x in enumerate(xs):
        cur.append(i)
        n += len(x) / SR
        if n >= lo:
            out.append(cur)
            cur, n = [], 0.0
    if cur:
        if out and n < lo * 0.6:
            out[-1] = out[-1] + cur
        else:
            out.append(cur)
    return out


def unit(v):
    return v / (np.linalg.norm(v) + 1e-9)


def main():
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("dirs", nargs="*", help="nothing = <studio>/lines")
    ap.add_argument("--prints", action="store_true")
    ap.add_argument("--cast", default=os.path.join(CODE, "cast.json"))
    a = ap.parse_args()
    a.dirs = a.dirs or [os.path.join(ROOT, "lines")]
    from vs import audio as A
    from vs.judge import Speaker
    sp = Speaker()
    lines = {}
    for d in a.dirs:
        for i, r in json.load(open(os.path.join(d, "report.json"), encoding="utf-8")).items():
            if r.get("file") and os.path.exists(os.path.join(d, r["file"])):
                lines.setdefault(r["who"], []).append((i, d, r))
    zac = None
    if a.prints:
        from vs.zac import Zac
        zac = Zac("keep2_plain", int(os.environ.get("VOICE_THREADS", "1")))
    who, mean, rows, single = sorted(lines), {}, {}, {}
    for w in who:
        L = [q for q in lines[w] if q[2].get("ok")] or lines[w]
        xs = [A.load(os.path.join(d, r["file"]), SR)[0] for _, d, r in L]
        P = [np.concatenate([xs[i] for i in g]) for g in pieces(xs)]
        E = np.array([sp.embed(p, SR) for p in P])
        mean[w] = unit(E.sum(0))
        own = [float(e @ unit(E.sum(0) - e)) for e in E] if len(E) > 1 else []
        f = [r["pitch"] for _, _, r in L if r.get("pitch", 0) > 0]
        rows[w] = dict(lines=len(L), seconds=round(sum(len(x) for x in xs) / SR, 1), pieces=len(P), own=round(float(np.mean(own)), 3) if own else None,
                       own_min=round(min(own), 3) if own else None, pitch=round(float(np.median(f)), 0) if f else None)
        single[w] = [(q[0], sp.embed(x, SR), len(x) / SR) for q, x in zip(L, xs)]
    odd = []
    for w in who:
        near = sorted(((float(mean[w] @ mean[o]), o) for o in who if o != w), reverse=True)
        rows[w]["nearest"], rows[w]["nearest_who"] = (round(near[0][0], 3), near[0][1]) if near else (None, None)
        for i, e, sec in single[w]:
            s, best = float(e @ mean[w]), max(((float(e @ mean[o]), o) for o in who if o != w), default=(0.0, ""))
            if sec > 0.9 and best[0] > s and best[0] > 0.3:
                odd.append(dict(id=i, who=w, own=round(s, 2), sounds_like=best[1], other=round(best[0], 2), seconds=round(sec, 1)))
    print(f"{'who':12s} lines  sec  own  (min)  nearest other          pitch")
    for w in who:
        r = rows[w]
        o = f"{r['own']:.2f} ({r['own_min']:.2f})" if r["own"] is not None else "  -        "
        print(f"{w:12s} {r['lines']:4d} {r['seconds']:6.1f} {o}  {r['nearest'] or 0:.2f} {r['nearest_who'] or '':12s} {r['pitch'] or 0:6.0f} Hz"
              + ("   <-- too close" if r["own"] is not None and r["nearest"] and r["nearest"] > r["own"] - 0.1 else ""))
    print(f"{len(odd)} lines sound more like somebody else:", "; ".join(f"{o['id']} ({o['own']} own, {o['other']} {o['sounds_like']})" for o in odd) or "none")
    if odd:
        print("Make them again: python3 say.py --redo --ids", ",".join(o["id"] for o in odd))
    json.dump(dict(people=rows, odd=odd, matrix={w: {o: round(float(mean[w] @ mean[o]), 3) for o in who} for w in who}),
              open(os.path.join(a.dirs[0], "voices.json"), "w", encoding="utf-8"), indent=1)
    if a.prints:
        cast = json.load(open(a.cast, encoding="utf-8"))
        os.makedirs(os.path.join(CODE, "cast", "print"), exist_ok=True)
        for w in who:
            xs, f = [], []
            for i, d, r in lines[w]:
                c = os.path.join(d, "codes", i + ".npy")
                if r.get("ok") and os.path.exists(c):
                    x = zac.decode([np.load(c)])[0]
                    s, e = A.speech_bounds(x, SR)
                    xs.append(x[s:e])
                    q = A.pitch(x[s:e], SR)
                    if q["f0"] > 0 and q["voiced"] > 0.3:
                        f.append(q["f0"])
            if sum(len(x) for x in xs) < 5 * SR or not f:
                print(w, ": not enough speech for a print")
                continue
            E = [sp.embed(np.concatenate([xs[i] for i in g]), SR) for g in pieces(xs)]
            m = unit(np.sum(E, 0))
            s = [float(sp.embed(x, SR) @ m) for x in xs if len(x) > 0.9 * SR]
            np.save(os.path.join(CODE, "cast", "print", w + ".npy"), m.astype(np.float32))
            cast["people"][w].update(print=f"cast/print/{w}.npy",
                                     sim_min=round(float(np.clip(np.mean(s) - 2.5 * max(np.std(s), 0.06), 0.2, 0.45)), 2) if s else 0.25)
        json.dump(cast, open(a.cast, "w", encoding="utf-8"), indent=1, ensure_ascii=False)
        print("voice prints written")


if __name__ == "__main__":
    main()
