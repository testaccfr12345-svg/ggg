#!/usr/bin/env python3
"""steady.py ID[@FROM-TO][:SECONDS] ..: finds the best place for a loop in a recording.
Says for every length the start where the sound changes least (loudness and 8 bands), how much it still changes (dB), and the rhythm if there is one: a loop should hold whole beats."""
import sys
from pathlib import Path

sys.dont_write_bytecode = True
sys.path.insert(0, str(Path(__file__).parent))
import kit
from kit import SR, S, db, np

BANDS = (60, 125, 250, 500, 1000, 2000, 4000, 8000, 16000)
H = 0.1


def bands(x):
    n = int(H * SR)
    out = [db(np.sqrt((x[: len(x) // n * n].reshape(-1, n) ** 2).mean(1)) + 1e-9)]
    for a, b in zip(BANDS, BANDS[1:]):
        y = S.sosfilt(S.butter(2, (a, min(b, 0.49 * SR)), "band", fs=SR, output="sos"), x)
        out.append(db(np.sqrt((y[: len(y) // n * n].reshape(-1, n) ** 2).mean(1)) + 1e-9))
    return np.stack(out, 1)


def best(B, seconds, many=3):
    """starts where the sound changes least"""
    w = int(seconds / H)
    if len(B) <= w + 4:
        return []
    weight = np.clip(B.mean(0) - B.mean(0).max() + 40, 0, 40) / 40  # bands nobody hears do not count
    slow = np.stack([np.convolve(B[:, k], np.ones(5) / 5, "same") for k in range(B.shape[1])], 1)
    out = []
    for a in range(0, len(B) - w, 5):
        q = slow[a:a + w]
        change = (q.std(0) * weight).sum() / weight.sum()
        ends = (np.abs(q[:8].mean(0) - q[-8:].mean(0)) * weight).sum() / weight.sum()
        spike = max(0, (B[a:a + w, 0].max() - np.median(B[a:a + w, 0])) - 6)
        out.append((change + 0.4 * ends + 0.25 * spike, a * H, change, spike + 6 if spike else B[a:a + w, 0].max() - np.median(B[a:a + w, 0])))
    out.sort()
    keep = []
    for o in out:
        if all(abs(o[1] - k[1]) > seconds * 0.8 for k in keep):
            keep.append(o)
        if len(keep) == many:
            break
    return keep


def beat(x):
    """seconds of one beat and how clear it is (0..1)"""
    n = int(0.01 * SR)
    e = np.sqrt((x[: len(x) // n * n].reshape(-1, n) ** 2).mean(1))
    e = np.maximum(0, np.diff(db(e + 1e-6)))
    e = e - e.mean()
    if len(e) < 800:
        return []
    r = S.fftconvolve(e, e[::-1])[len(e) - 1:]
    r = r / r[0] * len(e) / np.maximum(len(e) - np.arange(len(r)), 1)
    p, _ = S.find_peaks(r[15:600], height=0.12, distance=8)
    return [(round((k + 15) * 0.01, 2), round(float(r[k + 15]), 2)) for k in sorted(p, key=lambda k: -r[k + 15])[:4]]


def main():
    for a in sys.argv[1:]:
        a, _, secs = a.partition(":")
        i, _, r = a.partition("@")
        if not (kit.fetch.RAW / f"{i}.mp3").exists():
            print(f"== {i} is not loaded")
            continue
        x = kit.rec(i)
        f, t = map(float, r.split("-")) if r else (0, len(x) / SR)
        x = x[int(f * SR):int(t * SR)]
        B = bands(x)
        print(f"== {i} {len(x) / SR:.0f} s  loud {kit.lufsi(x)}  octaves {kit.octaves(x)}  beat {beat(x)}")
        for s in ([float(q) for q in secs.split(",")] if secs else (6, 12, 24)):
            print(f"   {s:g} s:", "  ".join(f"from {f + o[1]:.1f} (changes {o[2]:.1f}, highest +{o[3]:.0f})" for o in best(B, s)), flush=True)


if __name__ == "__main__":
    main()
