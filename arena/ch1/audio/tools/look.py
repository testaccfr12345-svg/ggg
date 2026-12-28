#!/usr/bin/env python3
"""look.py ID[@FROM-TO] ..  [--pic out.png] [--even SECONDS]: what is in a recording, for people who can not hear it here.
Prints length, loudness, noise floor, every event (second, peak, how long it rings, brightness) and what a listening model says (if it is installed, HIT_EARS).
--even S: the most even stretches of S seconds (for loops)"""
import os, sys
from pathlib import Path

sys.dont_write_bytecode = True
sys.path.insert(0, str(Path(__file__).parent))
import numpy as np
import kit
from kit import SR, db

EARS = Path(os.environ.get("HIT_EARS", kit.WORK / "models/sherpa-onnx-ced-small-audio-tagging-2024-04-19"))
_t = None


def hear(x, k=4):
    """[(what, how sure)] by a model that knows 527 kinds of sounds (CED, trained on AudioSet)"""
    global _t
    if _t is None:
        try:
            import sherpa_onnx as so
            c = so.AudioTaggingConfig(model=so.AudioTaggingModelConfig(ced=str(EARS / "model.int8.onnx"), num_threads=1, debug=False, provider="cpu"), labels=str(EARS / "class_labels_indices.csv"), top_k=527)
            _t = so.AudioTagging(c)
        except Exception as e:
            print("no listening model:", e)
            _t = False
    if not _t:
        return []
    x = x if x.ndim == 1 else x.mean(1)
    y = kit.S.resample_poly(x, 1, 3)
    p = np.abs(y).max(initial=0)
    y = y * (0.5 / p) if p > 0 else y
    if len(y) < 16000:
        y = np.pad(y, (1600, 16000 - len(y)))
    s = _t.create_stream()
    s.accept_waveform(16000, y.astype(np.float32))
    return [(e.name, e.prob) for e in _t.compute(s)][:k]


def events(x, a=0.0, under=34, rise=9, apart=0.18):
    """what one would cut out: [(hit, from, to, peak dB, brightness Hz)]"""
    m = x if x.ndim == 1 else x.mean(1)
    n = int(0.005 * SR)
    k = len(m) // n
    if k < 8:
        return []
    e = db(np.sqrt((m[:k * n].reshape(k, n) ** 2).mean(1)))
    e = np.maximum(e, e.max() - 70)
    pk, info = kit.S.find_peaks(np.concatenate([[e.min()], e, [e.min()]]), prominence=rise, distance=max(1, int(apart / 0.005)))
    out = []
    pk = [p - 1 for p in pk if e[p - 1] > e.max() - under]
    for j, p in enumerate(pk):
        lo = pk[j - 1] if j else 0
        hi = pk[j + 1] if j + 1 < len(pk) else k - 1
        i0 = p
        while i0 > lo and e[i0] > e[p] - 24:
            i0 -= 1
        if i0 == lo and j:
            i0 = lo + int(np.argmin(e[lo:p + 1]))
        i1 = p
        while i1 < hi and e[i1] > e[p] - 32:
            i1 += 1
        if i1 == hi and j + 1 < len(pk):
            i1 = p + int(np.argmin(e[p:hi + 1]))
        w = m[max(0, p * n - n):p * n + int(0.1 * SR)]
        hit = max(0, p * n - n) + int(np.argmax(np.abs(m[max(0, p * n - n):p * n + 2 * n])))
        F = np.abs(np.fft.rfft(w * np.hanning(len(w)))) ** 2
        f = np.fft.rfftfreq(len(w), 1 / SR)
        out.append((round(a + hit / SR, 3), round(a + i0 * 0.005, 2), round(a + i1 * 0.005, 2), round(float(db(np.abs(m[hit])))), int((F * f).sum() / (F.sum() + 1e-12))))
    return out


def even(x, secs, step=1.0, top=4):
    t, l = kit.short(x)
    o = []
    for a in np.arange(0, len(x) / SR - secs, step):
        q = l[(t >= a) & (t < a + secs - 0.4)]
        if len(q) > 5:
            o.append((float(np.percentile(q, 97) - np.percentile(q, 3)) + 0.4 * float(q.max() - np.median(q)), round(float(a), 1), round(float(np.percentile(q, 97) - np.percentile(q, 3)), 1), round(float(q.max() - np.median(q)), 1)))
    o.sort()
    r = []
    for v in o:
        if all(abs(v[1] - q[1]) > secs * 0.5 for q in r):
            r.append(v)
        if len(r) >= top:
            break
    return [v[1:] for v in r]


def main():
    a = sys.argv[1:]
    pic = a[a.index("--pic") + 1] if "--pic" in a else None
    ev = float(a[a.index("--even") + 1]) if "--even" in a else None
    skip = {pic, str(ev), a[a.index("--even") + 1] if ev else None}
    b, items, marks = kit.fetch.book(), [], {}
    for q in [q for q in a if not q.startswith("--") and q not in skip]:
        i, _, part = q.partition("@")
        x = kit.rec(i)
        t0 = 0.0
        if part:
            t0, t1 = [float(v) for v in part.split("-")]
            x = x[int(t0 * SR):int(t1 * SR)]
        d = b.get(i, {})
        secs = len(x) / SR
        print(f"== {i} {d.get('author', '')} | {d.get('title', '')} | {secs:.1f} s, loud {kit.lufsi(x)}, peak {float(db(np.abs(x).max())):.1f}, floor {float(np.percentile(db(kit.env(x, 20)), 5)):.0f}, octaves {kit.octaves(x)}")
        ws = [0.0] if secs <= 12 else list(np.arange(0, secs - 8, max(10.0, secs / 5)))
        for w in ws[:5]:
            h = hear(x[int(w * SR):int((w + 10) * SR)], 4)
            if h:
                print(f"   {t0 + w:5.0f} s hears: " + ", ".join(f"{n} {p:.2f}" for n, p in h))
        if ev:
            print("   even:", even(x, ev))
        else:
            E = events(x, t0)
            print("   events:", " ".join(f"{t:g}[{f:g}-{g:g} {p}dB {c}]" for t, f, g, p, c in E[:70]), "..." if len(E) > 70 else "")
        items.append((q, x))
        marks[q] = [(t[0] - t0, f"{t[0]:g}") for t in events(x, t0)[:40]] if not ev else []
    if pic:
        print(kit.picture(items, pic, marks, 1200))


if __name__ == "__main__":
    main()
