#!/usr/bin/env python3
"""build.py: makes the sound files of the game out of the recipes (audio/recipes/*.py) and the recordings (fetch.py).

  build.py                 everything that changed: pieces > files > tables
  build.py NAME ..         only these sounds, says how loud and how long they are, draws a small picture of them (work_sound/look.png or --pic=FILE, green = the contact)
  build.py --files         packs the files again (audio/packs/*.ogg), writes pieces.json, SOUNDS.md, CREDITS.md and src/shared/SoundData.lua
  build.py --add           gives the files to tools/assets.py (their number in the store), then SoundData.lua again

Two kinds of files. Roblox keeps a sound file under 384,000 bytes unpacked in the memory: it starts at once and many can play from it: short sounds that have to land on a frame.
A longer file is read from the disk while it plays: nearly no memory, a few hundredths of a second late: beds, loops, long sounds.
(numbers: DFIntMinSoundStreamSizeBytes 512000, DFIntMinSoundCompressedStreamSizeBytes 384000 in the public list of client settings, read 2026-12-28)
"""
import hashlib, importlib, inspect, json, shutil, sys, time
from pathlib import Path

sys.dont_write_bytecode = True
HERE = Path(__file__).resolve().parent
sys.path[:0] = [str(HERE), str(HERE.parent / "recipes")]
import numpy as np
import kit
from kit import SR, THINGS, db, lin

FILES = {  # file: (what it is, short = kept in memory, quality of the ogg at most, kind of seconds between two pieces)
    "HitMoves": dict(short=True, what="foley of a gym bag, coats, shoes, a blade on wood and metal"),
    "HitThings": dict(short=True, what="glass, metal, wood, boxes, bottles, steel doors, guns that fall"),
    "HitClicks": dict(short=True, what="switches, locks, beeps of real devices, coins, radio, what bursts, a rifle"),
    "HitHands": dict(short=False, what="phone, paper, keys, wooden doors, drawers, a safe, gates, chains, the intro film: what may come a few hundredths late"),
    "HitAir": dict(short=False, what="rain, storm, town, harbour, square and rooms"),
    "HitPlaces": dict(short=False, what="small machines and water at their places, low beds of machines and wind"),
    "HitFar": dict(short=False, what="thunder, dogs, trains, bells, cars, a van, alarms"),
    "HitNewA": dict(short=True, what="made with ElevenLabs: hands, feet, locks, the screen"),
    "HitNewB": dict(short=True, what="made with ElevenLabs: levers, crates, what falls and breaks"),
    "HitNewC": dict(short=False, what="made with ElevenLabs: doors, shutters, the power, a dog"),
}
SMALL = 380_000  # bytes, a little under the line
LONGEST = 415.0  # seconds, Roblox takes 420
EDGE, GAP, GAP_LONG = 0.25, 0.15, 0.30  # loop: so much of itself in front and behind; silence after a short / a long piece
PEAK = -3.0
CACHE = kit.WORK / "pieces"
PACKS = kit.AUDIO / "packs"
RECIPES = ["moves", "things", "hands", "work", "air", "places", "deep", "far", "film", "names", "el"]


def load():
    for r in RECIPES:
        if (HERE.parent / "recipes" / f"{r}.py").exists():
            importlib.import_module(r)


# only what changes the samples counts for the memory of finished pieces
WORKSHOP = "".join(inspect.getsource(getattr(kit, f)) for f in "hp lp _biquad bell low high E fade pitch env dry clean limit lufs _k lufsi peak _layer _take _seam _even make cut add ramp level".split())


def _mark(name):
    """changes when the recipe changes"""
    t = THINGS[name]

    def flat(v):
        if callable(v):
            c = getattr(v, "__code__", None)
            cells = [flat(x.cell_contents) for x in (v.__closure__ or [])] if c else []
            return (c.co_code.hex(), repr([k if not hasattr(k, "co_code") else k.co_code.hex() for k in c.co_consts]), cells, flat(getattr(v, "__defaults__", None) or ())) if c else repr(v)
        if isinstance(v, (list, tuple)):
            return [flat(x) for x in v]
        if isinstance(v, dict):
            return {k: flat(x) for k, x in v.items() if k not in ("want", "near", "far", "what", "wobble", "file")}
        return repr(v)
    return hashlib.sha1((repr(flat(t)) + WORKSHOP).encode()).hexdigest()[:16]


def piece(name):
    """takes of a sound at their level in the file, and what is known about them. Kept until the recipe changes"""
    CACHE.mkdir(parents=True, exist_ok=True)
    f, j = CACHE / f"{name}.npz", CACHE / f"{name}.json"
    mark = _mark(name)
    if f.exists() and j.exists():
        d = json.loads(j.read_text())
        if d["mark"] == mark:
            z = np.load(f)
            return [z[f"t{i}"] for i in range(len(d["takes"]))], d
    t = THINGS[name]
    takes, used = kit.make(name)
    measure = kit.lufs if t["kind"] == "shot" else kit.lufsi
    if t["kind"] == "loop":
        x = takes[0]
        x = x * lin(-24 - kit.lufsi(x))
        x = kit.limit(x, PEAK) if db(np.abs(x).max()) > PEAK else x
        # as loud as it goes without anything sticking out: quiet files lose detail in the ogg
        x = x * lin(min(PEAK - float(db(np.abs(x).max())), 6.0))
        takes = [x]
    elif t["kind"] == "long":
        takes = [x * lin(-20 - kit.lufsi(x)) for x in takes]
        takes = [kit.limit(x, PEAK) if db(np.abs(x).max()) > PEAK else x for x in takes]
        g = min(PEAK - max(float(db(np.abs(x).max())) for x in takes), 6.0)
        takes = [x * lin(g) for x in takes]
    else:
        g = PEAK - max(kit.peak(x) for x in takes)
        takes = [x * lin(g) for x in takes]
    loud = [measure(x) for x in takes]
    d = dict(mark=mark, name=name, takes=[dict(long=round(len(x) / SR, 3), loud=l, peak=kit.peak(x), used=u, top=round(int(np.argmax(np.abs(x if x.ndim == 1 else x.max(1)))) / SR, 3)) for x, l, u in zip(takes, loud, used)],
             stereo=takes[0].ndim == 2, oct=kit.octaves(takes[0]))
    np.savez(f, **{f"t{i}": x.astype(np.float32) for i, x in enumerate(takes)})
    j.write_text(json.dumps(d))
    return takes, d


def tell(name, d):
    t = THINGS[name]
    return f"{name:18}{t['file']:10} {len(d['takes'])} x  long {[q['long'] for q in d['takes']]}  loud {[q['loud'] for q in d['takes']]}  peak {[q['peak'] for q in d['takes']]}  top at {[q['top'] for q in d['takes']]}"


GRID = 1 / 64  # loops begin and end where a 32 bit number is exact: 750 samples


def lay(f):
    """all sounds of a file one after the other: (samples, {name: places})"""
    rows, out, t = {}, [], 0
    stereo = None

    def put(x, grid, gap):
        nonlocal t
        k = int(round(np.ceil(round(t / SR / grid, 6)) * grid * SR))
        out.append((k, x))
        t = k + len(x) + int(gap * SR)
        return k / SR

    for n, q in THINGS.items():
        if q["file"] != f or q["kind"] == "same":
            continue
        takes, d = piece(n)
        if stereo is None:
            stereo = d["stereo"]
        assert d["stereo"] == stereo, f"{n}: a file is mono or stereo, not both"
        if q["kind"] == "loop":
            x = takes[0]
            e = int(EDGE * SR)
            at = put(np.concatenate([x[-e:], x, x[:e]]), GRID, GAP_LONG) + EDGE
            rows[n] = dict(at=[at], long=[len(x) / SR])
        else:
            gap = GAP if FILES[f]["short"] else GAP_LONG
            rows[n] = dict(at=[round(put(x, 0.05, gap), 3) for x in takes], long=[q2["long"] for q2 in d["takes"]])
        rows[n]["d"] = d
    if not out:
        return None, {}
    end = max(k + len(x) for k, x in out) + int(0.1 * SR)
    y = np.zeros((end, 2) if stereo else end, np.float32)
    for k, x in out:
        y[k:k + len(x)] = x
    return y, rows


def pack(only=None):
    """audio/packs/*.ogg and pieces.json"""
    PACKS.mkdir(exist_ok=True)
    book = {}
    J = HERE.parent / "pieces.json"
    old = json.loads(J.read_text()) if J.exists() else {}
    for f, about in FILES.items():
        if only and f not in only:
            if f in old:
                book[f] = old[f]
            continue
        x, rows = lay(f)
        if x is None:
            continue
        secs = len(x) / SR
        if secs > LONGEST:
            raise SystemExit(f"{f}: {secs:.0f} s, Roblox takes {LONGEST:.0f}")
        p, new = PACKS / f"{f}.ogg", kit.WORK / f"new_{f}.ogg"
        mark = hashlib.sha1(x.tobytes()).hexdigest()[:16]
        same = old.get(f) if old.get(f, {}).get("mark") == mark and p.exists() else None  # not one sample is new
        if same:
            q, sr = same["quality"], same["rate"]
        elif about["short"]:
            # measured: at 32 kHz quality 3 sounds nearer to the original than 48 kHz quality 1.5 with the same number of bytes. The best one that is small enough:
            ways = [(q, SR) for q in (6, 5.5, 5, 4.5, 4, 3.5, 3)] + [(q, 32000) for q in (5, 4.5, 4, 3.5, 3, 2.5, 2, 1.5, 1)]
            lo, hi = 0, len(ways) - 1
            while lo < hi:
                m = (lo + hi) // 2
                kit.write(new, x, *ways[m])
                lo, hi = (lo, m) if new.stat().st_size <= SMALL else (m + 1, hi)
            q, sr = ways[lo]
        else:
            q, sr = 4, SR
        if not same:
            kit.write(new, x, q, sr)
            shutil.move(new, p)  # whoever reads the old one goes on reading it
        size = p.stat().st_size
        if about["short"] and size > SMALL:
            print(f"!! {f} is {size} bytes at the lowest quality: too much for one file that stays in the memory")
        # what really is in the file now
        y = kit.read(p)
        assert abs(len(y) - len(x)) < 2000, (f, len(y), len(x))
        top = float(db(np.abs(y).max()))
        sounds = {}
        for n, r in rows.items():
            t, m = THINGS[n], []
            if same and n in same["sounds"]:
                m = [dict(loud=a, peak=b) for a, b in zip(same["sounds"][n]["loud"], same["sounds"][n]["peak"])]
            for a, l in zip(r["at"], r["long"]) if not m else ():
                z = y[int(round(a * SR)):int(round((a + l) * SR))]
                m.append(dict(loud=kit.lufs(z) if t["kind"] == "shot" else kit.lufsi(z), peak=kit.peak(z)))
            loud = float(np.median([q2["loud"] for q2 in m]))
            sounds[n] = dict(kind=t["kind"], what=t["what"], at=r["at"], long=r["long"], loud=[q2["loud"] for q2 in m], peak=[q2["peak"] for q2 in m], volume=round(float(lin(t["want"] - loud)), 3), want=t["want"], near=t["near"], far=t["far"],
                             contact=t.get("contact", 0), wobble=t.get("wobble", 0), used=[q2["used"] for q2 in r["d"]["takes"]], stereo=r["d"]["stereo"])
        for n, t in THINGS.items():
            if t["kind"] == "same" and t["file"] == f:
                o = sounds[t["of"]]
                sounds[n] = {**o, "what": t["what"], "want": t["want"], "near": t["near"], "far": t["far"], "volume": round(float(o["volume"] * lin(t["want"] - o["want"])), 3), "same": t["of"]}
                if t["only"]:
                    sounds[n].update({k: [o[k][i - 1] for i in t["only"]] for k in ("at", "long", "loud", "peak", "used")})
        book[f] = dict(mark=mark, what=about["what"], short=about["short"], secs=round(secs, 2), bytes=size, quality=q, rate=sr, channels=2 if y.ndim == 2 else 1, peak=round(top, 1), sounds=sounds)
        print(f"{f:10} {secs:6.1f} s  {size / 1000:7.0f} kB  q {q} {sr // 1000} kHz  {len(sounds):3} names {sum(len(v['at']) for v in sounds.values() if "same" not in v):4} pieces  peak {top:.1f} dB" + ("" if about["short"] is False or size <= SMALL else "  TOO BIG"))
    J.write_text(json.dumps(book, indent=0) + "\n")
    return book


def main():
    args = sys.argv[1:]
    load()
    names = [a for a in args if not a.startswith("--")]
    if "--files" in args or "--add" in args or "--tables" in args:
        import tables
        only = [n for n in names if n in FILES]
        if "--files" in args or "--add" in args:
            pack(only)
        if "--add" in args:
            import assets
            files = [PACKS / f"{f}.ogg" for f in FILES if (PACKS / f"{f}.ogg").exists() and (not only or f in only)]
            print("\n".join(assets.add(files)))
        tables.write()
        return
    if not names:
        names = list(THINGS)
    names = [n for n in names if THINGS[n]["kind"] != "same"]
    show = []
    for n in names:
        t0 = time.time()
        try:
            takes, d = piece(n)
        except SystemExit as e:
            print(f"!! {n}: {e}", flush=True)
            continue
        print(tell(n, d), f"{time.time() - t0:.1f} s", flush=True)
        show += [(f"{n} {i + 1}", x, THINGS[n].get("contact") or None) for i, x in enumerate(takes)]
    if len(names) <= 60:
        pic = next((a[6:] for a in args if a.startswith("--pic=")), kit.WORK / "look.png")
        print(kit.sheet(show[:90], pic))


if __name__ == "__main__":
    main()
