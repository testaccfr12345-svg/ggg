#!/usr/bin/env python3
"""prove.py [FILE or NAME ..]: listens to the finished files (audio/packs/*.ogg), piece by piece, as the game cuts them out.
Says what is wrong: clipped, too quiet, silent at the start, not where the table says, a loop whose end does not fit its beginning, and what a listening model takes for speech, singing, music or an instrument.
Last lines: how many pieces, the loudest peak, how many of them have a remark. --all prints every piece with what it is heard as."""
import json, sys
from pathlib import Path

sys.dont_write_bytecode = True
HERE = Path(__file__).resolve().parent
sys.path.insert(0, str(HERE))
import kit, look
from kit import SR, db, np

BAD = ("speech", "conversation", "narration", "babbling", "shout", "yell", "scream", "cry", "sobbing", "whisper", "laugh", "sing", "choir", "vocal", "chant", "rapping", "humming", "groan", "grunt", "moan", "wail", "music", "guitar", "piano", "keyboard (musical)", "organ", "synthes",
       "violin", "cello", "string", "bass", "drum", "percussion", "trumpet", "trombone", "brass", "flute", "saxophone", "clarinet", "harp", "marimba", "xylophone", "vibraphone", "accordion", "harmonica", "orchestra", "tabla", "banjo", "sitar", "mandolin", "zither", "ukulele")
FINE = ("drum machine", "computer keyboard", "string section")


def main():
    book = json.loads((kit.AUDIO / "pieces.json").read_text())
    want = [a for a in sys.argv[1:] if not a.startswith("--")]
    everything = "--all" in sys.argv
    n, remarks, top = 0, 0, -99
    for f, b in book.items():
        names = [s for s in b["sounds"] if not want or f in want or s in want]
        if not names:
            continue
        x = kit.read(kit.AUDIO / "packs" / f"{f}.ogg")
        for name in names:
            s = b["sounds"][name]
            if "same" in s:
                continue
            for i, (a, l) in enumerate(zip(s["at"], s["long"])):
                y = x[int(a * SR):int((a + l) * SR)]
                m = y if y.ndim == 1 else y.mean(1)
                n += 1
                say = []
                p = float(db(np.abs(y).max()))
                top = max(top, p)
                if p > -0.5:
                    say.append(f"peak {p:.1f}")
                if (np.abs(y) >= 0.999).sum() > 2:
                    say.append("clipped")
                if len(m) < 0.9 * l * SR:
                    say.append("runs over the end of the file")
                e = db(kit.env(m, 5))
                if s["kind"] != "loop" and s["contact"] and l > 0.05:
                    k = int(np.argmax(e > e.max() - 30)) / SR
                    if k > s["contact"] + 0.08:
                        say.append(f"nothing before {k:.2f} s, contact {s['contact']}")
                if y.ndim == 2:
                    w = kit.lufsi(y) - kit.lufsi(np.stack([m, m], 1))
                    if w > 4:
                        say.append(f"loses {w:.1f} dB on one speaker")
                if s["kind"] == "loop":
                    j = np.concatenate([m[-SR // 2:], m[:SR // 2]])
                    q = db(np.sqrt(np.convolve(j * j, np.ones(2400) / 2400, "same")) + 1e-9)
                    step = abs(q[SR // 2 - 4800:SR // 2 - 1200].mean() - q[SR // 2 + 1200:SR // 2 + 4800].mean())
                    d, usual = abs(m[0] - m[-1]), np.percentile(np.abs(np.diff(m)), 99.9)
                    if d > 1.5 * usual:
                        say.append(f"click at the seam {d / usual:.1f}")
                    if step > 6:
                        say.append(f"seam jumps {step:.0f} dB")
                z = np.tile(m, int(np.ceil(4 * SR / len(m)))) if s["kind"] == "loop" else np.concatenate([np.zeros(SR // 4), m, np.zeros(max(SR // 4, int(1.5 * SR) - len(m)))])
                heard = look.hear(z[:20 * SR], 6)
                wrong = [f"{w} {v:.2f}" for w, v in heard if v > 0.12 and any(q in w.lower() for q in BAD) and not any(q in w.lower() for q in FINE)]
                say += wrong
                remarks += bool(say)
                if say or everything:
                    print(f"{f:10} {name} {i + 1}: {', '.join(say) or 'fine'}   [{', '.join(f'{w} {v:.2f}' for w, v in heard[:3])}]", flush=True)
    print(f"{n} pieces, highest peak {top:.1f} dB, {remarks} with a remark")


if __name__ == "__main__":
    main()
