"""tables.py: writes what build.py measured: src/shared/SoundData.lua (for the game), audio/SOUNDS.md (names for people), audio/CREDITS.md (every recording with its licence)."""
import json, sys
from pathlib import Path

sys.dont_write_bytecode = True
HERE = Path(__file__).resolve().parent
sys.path.insert(0, str(HERE))
import fetch
from fetch import AUDIO

LUA = AUDIO.parent / "src/shared/SoundData.lua"
STEPS = dict(id=137459509372459, kinds="concrete tile wood metal gravel water grass dirt sand snow carpet gear".split())  # HitSteps, uploaded 2026-12-22: 12 kinds x 8 takes, a new one every 0.8 s
STEP_VOLUME = dict(concrete=.50, tile=.42, wood=.45, metal=.42, gravel=.40, water=.42, grass=.62, dirt=.65, sand=.62, snow=.48, carpet=.70, gear=.60)

# ---- the intro film: name of a line in Cues.lua > what is played: (sound, takes, speed). Volume there = loud of the line x k
FILM = {
    "ratchet": ("film_ratchet", (1, 2, 3)), "wrench_slip": ("film_metal", (1,)), "torch_click": ("torch", (1, 2)), "nut_creak": ("film_creak", (2, 4, 3), 1.3), "zip_cut": ("film_click", (1,)), "knife_fold": ("knife_grip", (1,)),
    "metal_down": ("film_metal", (2,)), "car_arrive": ("car_stops", (1,)), "car_ticks": None, "car_door_open": ("car_doors", (1, 2)), "car_door_shut": ("car_doors", (3, 4)), "boot_heavy": ("step_concrete", range(1, 9), .92),
    "boot_heel": ("step_concrete", range(1, 9), .97), "boot_giant": ("step_concrete", range(1, 9), .82), "rolldoor_up": None, "rolldoor_bang": ("film_door", (1,)), "rolldoor_down": ("film_door", (2,)), "envelope_down": ("film_small", (1,)),
    "ring_tap": ("film_metal", (3, 4, 5)), "ring_touch": ("film_metal", (6,)), "rag": ("film_small", (2,)), "steel_slide": ("film_metal", (7, 8)), "cord_creak": ("film_creak", (1, 3, 2, 4)), "chain_thin": ("chain", (1, 3)), "tink": ("chain", (2,)),
    "breath_out": ("breath", (2,)), "main_switch": ("switch_main", (1, 2)), "car_start": ("car_start", (1,)), "car_leave": None, "wrench_rattle": ("film_metal", (9,)), "steps_wet": ("step_water", range(1, 9)), "bag_drop": ("film_small", (5,)),
    "can_roll": ("film_cans", (1, 2)), "car_pass_wet": ("far_car", (2,)), "window_motor": ("film_small", (6,)), "heat_gust": ("film_gust", (1,)), "letter_dies": ("film_letter", range(1, 10)), "steps_ash": ("film_ash", (1, 2, 3)), "chain_ash": ("film_ash", (4,)),
    "phone_on_wood": ("phone_buzz_wood", (1,)), "buzz_hand": ("phone_buzz", (1,)), "cup_rattle": ("film_small", (3,)), "hood": ("film_small", (4,)), "clasp": ("film_click", (2,)),
}
FILM_LONG = {"garage": "film_garage", "breath": "film_breath", "evening": "film_evening", "rain": "bed_rain_street", "fire": "film_fire", "morning": "film_morning", "room": "film_room", "far_engine": "car_idle"}


def num(v, n=3):
    t = f"{v:.{n}f}"
    t = t.rstrip("0").rstrip(".") if "." in t else t
    return t if t not in ("", "-0") else "0"


def ids():
    p = AUDIO.parent / "assets/ids.json"
    d = json.loads(p.read_text()) if p.exists() else {}
    return {n: e["id"] for n, e in d.items() if e.get("kind") == "sound"}


def lua(book):
    I = ids()
    o = ["-- THE HIT: every sound as numbers (ReplicatedStorage.SoundData). Made by audio/tools/build.py, do not type in here. What the names are: audio/SOUNDS.md", "local D = {}", "", "D.id = { -- asset number of every file, 0 = not there: silent. SoundIds (made by the build out of assets/ids.json) wins"]
    for f, b in book.items():
        o.append(f"\t{f} = {I.get(f, 0)}, -- {num(b['secs'], 1)} s, {'mono' if b['channels'] == 1 else 'stereo'}: {b['what']}")
    o += [f"\tHitSteps = {STEPS['id']}, -- 76.8 s, mono: footsteps", "}", "", "-- short and single sounds: at = where every take begins in its file, long = how long it is, contact = second in it when things touch, wobble = how much the speed may differ. near, far in studs, 0 = made for your own hands", "D.pack = {"]
    loops = []
    for f, b in book.items():
        for n, s in b["sounds"].items():
            if s["kind"] == "loop":
                loops.append((n, f, s))
                continue
            near, far = s["near"] or 0, s["far"] or 0
            o.append(f"\t{n} = {{ file = \"{f}\", volume = {num(s['volume'])}, near = {num(near, 1)}, far = {num(far, 1)}, contact = {num(s['contact'])}, wobble = {num(s['wobble'])}, at = {{ {', '.join(num(v) for v in s['at'])} }}, long = {{ {', '.join(num(v) for v in s['long'])} }} }},")
    for i, k in enumerate(STEPS["kinds"]):
        o.append(f"\tstep_{k} = {{ file = \"HitSteps\", volume = {num(STEP_VOLUME[k])}, near = 7, far = 70, contact = 0.02, wobble = 0.05, at = {{ {', '.join(num(i * 6.4 + j * .8) for j in range(8))} }}, long = {{ {', '.join(['0.6'] * 8)} }} }},")
    o += ["}", "", "-- loops: from, to = LoopRegion in the file. Without near and far: in your head", "D.loop = {"]
    for n, f, s in loops:
        nf = f", near = {num(s['near'], 1)}, far = {num(s['far'], 1)}" if s["near"] else ""
        o.append(f"\t{n} = {{ file = \"{f}\", volume = {num(s['volume'])}{nf}, from = {num(s['at'][0], 6)}, to = {num(s['at'][0] + s['long'][0], 6)} }},")
    o += ["}", ""]
    A = {n: s for b in book.values() for n, s in b["sounds"].items()}
    k = lambda s: 10 ** ((-16 - sorted(s["loud"])[len(s["loud"]) // 2]) / 20)
    o += ["-- the intro film: a line of Cues.lua > what sounds. Volume = loud of the line x k", "D.film = {"]
    for c, q in FILM.items():
        if not q:
            continue
        step = q[0].startswith("step_")
        if not step and q[0] not in A:
            continue
        kk = 1.78 if q[0] == "step_concrete" else 1.41 if step else k(A[q[0]])
        o.append(f"\t{c} = {{ pack = \"{q[0]}\", take = {{ {', '.join(str(v) for v in q[1])} }}, speed = {num(q[2] if len(q) > 2 else 1)}, k = {num(kk, 2)} }},")
    o += ["}", "D.filmLong = { -- names of loops: Mix.make(name) gives the Sound"]
    for c, n in FILM_LONG.items():
        if n in A:
            o.append(f"\t{c} = {{ \"{n}\", {num(k(A[n]), 2)} }},")
    o += ["}", "", "return D", ""]
    return "\n".join(o)


def table(book):
    """for people who look for a sound"""
    o = ["# All sounds of THE HIT, Chapter 1", "",
         "Made by `audio/tools/build.py`, do not type in here. Play one: `Mix.at(where, \"name\", { take = 1 })`, one that keeps sounding: `Mix.loop(where, \"name\")`, in a map: attribute `Noise = \"name\"`.",
         "Start and length in seconds inside the file. Loud = measured in the finished file: short ones the loudest tenth of a second, long ones LUFS. Peak = true peak in dB, nothing over 0. At the ear = how loud it is when you stand beside it (that is where `volume` comes from). Near / far in studs, empty = in your own hands or in your head.",
         "A new sound: `audio/tools/fetch.py search \"two words\"` (only CC0 is shown), `fetch.py get ID=AUTHOR`, `look.py ID` (what lies where in it), one line in `audio/recipes/*.py`, `build.py NAME`, then `build.py --add FILE` and `prove.py FILE`. Needs python with numpy, scipy, pillow (and sherpa-onnx for the listening model), ffmpeg.",
         "Numbers of the files: `assets/ids.json`, the build puts them into `ReplicatedStorage.SoundIds`. After an upload nothing else has to be done.", "",
         "| file | seconds | kB | sound names | what |", "|---|---|---|---|---|"]
    for f, b in book.items():
        o.append(f"| `{f}` | {b['secs']} | {round(b['bytes'] / 1000)} | {len(b['sounds'])} | {b['what']}, {'stays in the memory' if b['short'] else 'read from the disk while it plays'}, {'mono' if b['channels'] == 1 else 'stereo'} |")
    o.append("| `HitSteps` | 76.8 | 421 | 12 | footsteps, uploaded on 22 December: `step_concrete` tile wood metal gravel water grass dirt sand snow carpet gear, 8 takes each |")
    for f, b in book.items():
        o += ["", f"## {f}", "", "| name | what it is, take by take | takes: start / length | loud | peak | at the ear | near / far |", "|---|---|---|---|---|---|---|"]
        for n, s in b["sounds"].items():
            takes = " · ".join(f"{num(a, 2)} / {num(l, 2)}" for a, l in zip(s["at"], s["long"]))
            r = lambda v: f"{min(v):g}" if max(v) - min(v) < .6 else f"{min(v):g} to {max(v):g}"
            o.append(f"| `{n}` | {'loop: ' if s['kind'] == 'loop' else ''}{s['what']}{f" (the same piece as `{s['same']}`)" if 'same' in s else ''} | {takes} | {r(s['loud'])} | {max(s['peak']):g} | {s['want']} | {str(num(s['near'], 0)) + ' / ' + str(num(s['far'], 0)) if s['near'] else ''} |")
    return "\n".join(o) + "\n"


def credits(book):
    src = fetch.book()
    use = {}
    for f, b in book.items():
        for n, s in b["sounds"].items():
            for take in s["used"]:
                for i, a, z in take:
                    if str(i).startswith("el_"):  # made with ElevenLabs, no page to name
                        continue
                    use.setdefault(str(i), {}).setdefault(n, set()).add((round(a, 1), round(z, 1)))
    o = ["# Sounds: where every one comes from", "",
         "Every sound of the game is cut out of a real recording that its author gave away under **Creative Commons 0 1.0** (public domain, https://creativecommons.org/publicdomain/zero/1.0/): free for a game that earns money, no name has to be shown. The licence was read on the page of every single recording on the day in the table. Nothing is generated, nothing has a voice with words in it, nothing is an instrument.",
         "Numbers under 690000 only (older than mid 2023), so nothing among them comes out of a sound generator. Exact seconds of every cut: `pieces.json`.", "",
         f"{len(use)} recordings by {len({src[i]['author'] for i in use if i in src})} people of freesound.org:", "", "| recording | title | by | licence, read on | used in |", "|---|---|---|---|---|"]
    lost = []
    for i in sorted(use, key=int):
        d = src.get(i)
        if not d:
            lost.append(i)
            continue
        t = d["title"].replace("|", "/")
        o.append(f"| [{i}]({d['page']}) | {t} | {d['author'].replace('_', ' ') if False else d['author']} | [CC0 1.0]({d['licence_url']}), {d['read']} | {', '.join('`' + n + '`' for n in sorted(use[i]))} |")
    if lost:
        raise SystemExit("recordings without a page in sources.json: " + ", ".join(lost))
    if any(n.startswith("el_") for b in book.values() for n in b["sounds"]):
        o += ["", "The files `HitNewA`, `HitNewB` and `HitNewC` were made with ElevenLabs sound effects on the account of the owner of the game (30 Dec 2026)."]
    more = AUDIO / "credits_more.md"
    if more.exists():
        o += ["", more.read_text().rstrip()]
    return "\n".join(o) + "\n"


def write():
    book = json.loads((AUDIO / "pieces.json").read_text())
    LUA.write_text(lua(book))
    (AUDIO / "SOUNDS.md").write_text(table(book))
    (AUDIO / "CREDITS.md").write_text(credits(book))
    n = sum(len(b["sounds"]) for b in book.values())
    print(f"{n} names, {sum(len(s['at']) for b in book.values() for s in b['sounds'].values() if 'same' not in s)} pieces in {len(book)} files, {sum(b['bytes'] for b in book.values()) / 1e6:.1f} MB, {sum(b['secs'] for b in book.values()):.0f} s")


if __name__ == "__main__":
    write()
