#!/usr/bin/env python3
"""pack11.py FOLDER : the ElevenLabs voices (user, 30 Dec 2026) -> files/V_X_<GROUP><n>.ogg (each under a minute), VoiceData.lua and lines.json in this folder.
FOLDER = where the takes lie: takes.json, lines.json, cut/<id>__<take>.wav (made by cut.py there out of the takes of model eleven_v4). picks.json here says which take wins and what is cut.
Nothing of the game changes: use.py puts the new voices into the game (after his yes and the upload), use.py --back takes the old ones again."""
import json, os, re, subprocess, sys, tempfile
from pathlib import Path
import numpy as np, soundfile as sf, pyloudnorm, soxr
HERE = Path(__file__).resolve().parent; CH1 = HERE.parents[2]; SRC = Path(sys.argv[1]); SR = 44100; GAP, LEAD, MOST = int(.25 * SR), int(.05 * SR), 58.0
T, L, P = json.load(open(SRC / "takes.json")), json.load(open(SRC / "lines.json")), json.load(open(HERE / "picks.json"))
nat = lambda i: [int(x) if x.isdigit() else x for x in re.split(r"(\d+)", i)]
FILM = {"M1_VARGO_0%d" % n for n in range(1, 7)} | {"M1_MARCO_0%d" % n for n in range(1, 9)} | {"M1_YOU_%d" % n for n in range(10, 15)}
SAME = dict(GUNMAN_A="V1", GUNMAN_B="V2", GUNMAN_C="V3", SOLDIER_A="V4", SOLDIER_B="V5", SOLDIER_C="V6", BODYGUARD="V8", PHONE="MEMO")
MEN1 = {"BETO", "LOADER", "NUEVO", "TITO", "FLACO", "RAFA", "MEMO"}
def group(i):
    w = SAME.get(L[i]["by"], L[i]["by"])
    return "FILM" if i in FILM else w if w in ("YOU", "ELENA", "ROSA") else "BOSS" if w in ("VARGO", "MARCO", "FRIDAY", "BIGMAN") else "YARD" if w in MEN1 else "GUARD" if re.fullmatch(r"V\d", w) else "PEOPLE"
def first(x):  # he said it twice: only the first time stays
    h = int(.01 * SR); r = np.array([np.sqrt((x[j:j + h] ** 2).mean()) for j in range(0, len(x) - h, h)]); q = r < .06 * r.max(); k = 0; on = False
    for j, v in enumerate(q):
        on = on or not v
        k = k + 1 if v and on else 0
        if k >= 16: return x[:int((j - 15) * h + .06 * SR)]
    return x
def level(x):
    y = np.tile(x, int(np.ceil(.45 * SR / len(x)))) if len(x) < .45 * SR else x
    x = x * 10 ** (float(np.clip(-18 - pyloudnorm.Meter(SR).integrated_loudness(y.astype(np.float64)), -24, 30)) / 20); top = 10 ** (-1.9 / 20)
    a = np.maximum(np.abs(x), 1e-9); g = np.minimum(1, top / a)
    if g.min() < 1:  # a soft hand on the peaks: 4 ms before, 4 ms after
        n = int(.004 * SR); m = np.lib.stride_tricks.sliding_window_view(np.pad(g, n, constant_values=1), 2 * n + 1).min(1); k = np.hanning(2 * n + 1); k /= k.sum(); x = x * np.convolve(np.pad(m, n, mode="edge"), k, "valid")
    return np.clip(x, -top, top).astype(np.float32)
def mouth(x, per=12):
    w, n = SR / per, max(1, int(np.ceil(len(x) / SR * per))); r = np.array([np.sqrt(np.mean(x[int(i * w): max(int(i * w) + 1, int((i + 1) * w))] ** 2) + 1e-12) for i in range(n)]); d = 20 * np.log10(r)
    return "".join(str(int(round(9 * a ** 1.15))) for a in np.clip((d - np.percentile(d, 92) + 26) / 26, 0, 1))
files, groups, out = HERE / "files", {}, {}
files.mkdir(exist_ok=True); [f.unlink() for f in files.glob("V_X_*.ogg")]
for i in L: groups.setdefault(group(i), []).append(i)
key = lambda i: (SAME.get(L[i]["by"], L[i]["by"]) if group(i) in ("GUARD", "YARD", "PEOPLE", "BOSS") else "", nat(i))
for g, ids in sorted(groups.items()):
    n, parts, pos, here = 1, [np.zeros(LEAD, np.float32)], LEAD, []
    def close():
        global n, parts, pos, here
        name = f"V_X_{g}{n}"; full = np.concatenate(parts)
        with tempfile.NamedTemporaryFile(suffix=".wav") as t:
            sf.write(t.name, full, SR, subtype="PCM_16")
            subprocess.run(["ffmpeg", "-v", "error", "-y", "-i", t.name, "-ac", "1", "-ar", "24000", "-map_metadata", "-1", "-c:a", "libvorbis", "-q:a", "5", "-fflags", "+bitexact", "-flags:a", "+bitexact", str(files / (name + ".ogg"))], check=True)
        for i, a, k, m in here: out[i] = dict(file=name, start=round(a / SR, 3), len=round(k / SR, 3), mouth=m)
        print(f"{name:14}{len(full) / SR:6.1f} s {(files / (name + '.ogg')).stat().st_size / 1e3:6.0f} KB {len(here):4} lines")
        n, parts, pos, here = n + 1, [np.zeros(LEAD, np.float32)], LEAD, []
    for i in sorted(ids, key=key):
        x, _ = sf.read(SRC / "cut" / (P["take"].get(i, i + "__0") + ".wav"), dtype="float32")
        if i in P["first"]: x = first(x)
        x = level(x); k = int(.02 * SR); x[-k:] *= np.linspace(1, 0, k, dtype=np.float32)
        if (pos + len(x) + GAP) / SR > MOST: close()
        here.append((i, pos, len(x), mouth(x))); parts += [x, np.zeros(GAP, np.float32)]; pos += len(x) + GAP
    close()
old = (CH1 / "src/shared/VoiceData.lua").read_text(); part = {}; shouts = sorted({t["file"] for i, t in out.items() if re.match(r"V\d_", i)}, key=nat)
for i, t in out.items():
    m = re.match(r"([MH]\d+)_", i)
    if m and t["file"] not in part.setdefault(m[1], []): part[m[1]].append(t["file"])
for g, v in part.items(): v += [f for f in shouts if g[0] == "M" and f not in v]; v.sort(key=nat)
rows = ["-- THE HIT: where every spoken line lies (ReplicatedStorage.VoiceData). Made by audio/voice/eleven/pack11.py (ElevenLabs voices), do not type in here.", '-- [line id] = { file, start, len, mouth = "0123..." 12 values a second }. The numbers of the files stand in assets/ids.json.',
        "-- men = who of the numbered men has which voice (attribute Voice). PARTS = the files a part needs", "return {", "\t" + re.search(r"men = \{.*?\},", old)[0], "\tPARTS = { " + ", ".join(f"{g} = {{ {', '.join(json.dumps(f) for f in v)} }}" for g, v in sorted(part.items(), key=lambda q: nat(q[0]))) + " },"]
rows += [f'\t{i} = {{ file = "{t["file"]}", start = {t["start"]:.3f}, len = {t["len"]:.3f}, mouth = "{t["mouth"]}" }},' for i, t in sorted(out.items(), key=lambda q: nat(q[0]))]
(HERE / "VoiceData.lua").write_text("\n".join(rows + ["}\n"]))
missing = set(re.findall(r"\t(\w+) = \{ file = ", old)) - set(out); print(len(out), "lines,", sum(t["len"] for t in out.values()) / 60, "minutes, missing", missing)
