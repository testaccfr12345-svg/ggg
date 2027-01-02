#!/usr/bin/env python3
"""upload.py: which of our models, pictures and sounds Roblox does not have yet, as a package, and afterwards the real numbers into our tables.
It uploads nothing itself: that runs on GitHub (private repo, ch1-upload.yml and ch1-meshes.yml) and only the main session starts it.

  upload.py plan --place FILE.rbxl ..   everything these built places show, play or name and that still has a made-up number (no --phone place)
  upload.py plan --all-used             the same for the whole game (builds it first: menu and all maps)
                                        > a package: the files, called by their content, plan.json, look_1.jpg .. with the pictures: LOOK AT THEM
  upload.py pack REPO_DIR               copies the package into REPO_DIR/ch1_upload, without what is up already (done.json there)
        then: commit, push, run ch1-upload.yml, fetch its result.json
  upload.py take RESULT.json            real numbers into the tables (ids.json and those of the helper computers). A model gets only its own number, its meshes wait
        then: run ch1-meshes.yml, fetch its files <model number>.rbxm
  upload.py meshes DIR                  real numbers of the meshes, found by their names in these files
  upload.py status                      what is real, what is made up, what is missing

Every step can be run again at any time: what is up stays up, what is half done goes on. Names never change, the made-up number stays in the table as `was`.
New content under an old name (assets.py add) is noticed and goes up again under a new number: Roblox can not change pictures, sounds and meshes.
"""
import argparse, hashlib, json, os, re, shutil, subprocess, sys, time
from collections import defaultdict
from pathlib import Path

sys.path.insert(0, str(Path(__file__).parent))
import core, assets, rbxm
from core import CH1, SCRATCH, STORE, Table, Trouble

OWNER = 7192261501  # everything belongs to this account
PRIVATE = Path(os.environ.get("HIT_PRIVATE_DIR", "/home/user/roblox-test"))
PACKAGE = SCRATCH / "up/package"
FOLDER = "ch1_upload"
KINDS = {"image": "pictures", "model": "models", "sound": "sounds"}
# what Roblox takes: create.roblox.com/docs/cloud/guides/usage-assets and /art/modeling/specifications, read 2026-12-28
MAX_BYTES, MAX_TRIS, MAX_SECS, MAX_HZ, MAX_SIDE = 20_000_000, 20_000, 420, 48_000, 1024
TYPES = {".png": "image/png", ".jpg": "image/jpeg", ".ogg": "audio/ogg", ".mp3": "audio/mpeg", ".fbx": "model/fbx"}
MADE_UP = re.compile(r"99[0-3]\d{9}")  # 990.. this computer, 991.. 992.. 993.. the helpers (core.ID_BASE)
OURS = re.compile(r"[0-9a-f]{24}\.(?:png|jpg|ogg|mp3|fbx)|look_\d+\.jpg|plan\.json")  # what may be cleared away in a package folder

# ---------------------------------------------------------------- words that may not go up, not even as a name
BAD = ("blood", "gore", "gory", "wound", "scream", "pain", "death", "plea", "groan", "hurt", "corpse", "dead", "kill")
FINE = re.compile(r"paint|please|pleas(?:ant|ure)|pleat|skill|deadbolt")  # harmless ones that have a bad one inside


def bad_word(text):
    for w in re.findall(r"[A-Z]+(?![a-z])|[A-Z]?[a-z]+", text):  # word by word, else ShopAInside would have pain in it
        w = FINE.sub(" ", w.lower())
        for b in BAD:
            if b in w:
                return b


# ---------------------------------------------------------------- what we know
def rows(d):
    """json with one line per name, so that git sees small changes"""
    return "{\n" + ",\n".join(json.dumps(k) + ": " + json.dumps(d[k], ensure_ascii=False) for k in sorted(d)) + "\n}"


def write(file, text):
    file.parent.mkdir(parents=True, exist_ok=True)
    tmp = file.with_name(file.name + ".tmp")
    tmp.write_text(text)
    tmp.replace(file)


class Done:
    """ch1_upload/done.json of the private repo, our memory of what is on Roblox:
    done {content: {id, kind, names, review}} · refused {content: {kind, names, why}}: Roblox said no · numbers {made-up number: real one} · meshes {number of a model: {mesh: number}} · quota"""
    PARTS = ("done", "refused", "numbers", "meshes", "quota")

    def __init__(s, repo):
        s.file = Path(repo) / FOLDER / "done.json"
        d = json.loads(s.file.read_text()) if s.file.exists() else {}
        for k in s.PARTS:
            setattr(s, k, d.get(k, {}))

    def save(s):
        write(s.file, "{\n" + ",\n".join(f'"{k}": ' + rows(getattr(s, k)) for k in s.PARTS) + "\n}\n")

    def ours(s):
        """{real number: content} of what went up with this tool"""
        return {x["id"]: h for h, x in s.done.items()}


class Tables(Table):
    """all tables at once: what changes goes back into the file it came from (Table itself writes only the one of this computer)"""

    def load(s):
        s.files = {f: json.loads(f.read_text()) for f in sorted(core.IDS.parent.glob("ids*.json"))}
        super().load()

    def save(s):
        for f, d in s.files.items():
            if (text := rows(d) + "\n") != f.read_text():
                write(f, text)

    def all(s):
        for d in s.files.values():
            for n in sorted(d):
                yield d, n, d[n]


def sha(data):
    return hashlib.sha256(data).hexdigest()[:24]


_seen = {}


def content(e):
    """mark of the file a name stands for right now, None = not on this computer"""
    if e["file"] not in _seen:
        try:
            _seen[e["file"]] = sha(assets.source(e["file"], e["id"]).read_bytes())
        except (Trouble, OSError):
            _seen[e["file"]] = None
    return _seen[e["file"]]


def waiting(table):
    """{number of a model that is up: its names} as long as meshes in it have no real number"""
    out = defaultdict(list)
    for n, e in sorted(table.items()):
        if e["kind"] == "model" and not e["fake"] and any(table.get(f"{n}/{m}", {}).get("fake") for m in e["meshes"]):
            out[str(e["id"])].append(n)
    return dict(out)


def in_store(i):
    """the file the test engine uses for this number"""
    return next((f for x in (".png", ".jpg", ".ogg", ".mp3", ".mesh") if (f := STORE / f"{i}{x}").exists()), None)


def few(names, n=8):
    names = sorted(names)
    return ", ".join(names[:n]) + (f" and {len(names) - n} more" if len(names) > n else "")


# ---------------------------------------------------------------- what a place uses
ADDRESS = re.compile(r"(?:rbxassetid://|roblox\.com/asset/?\?id=)(\d+)")
TYPED = re.compile(r"(?<!\d)\d{9,}(?!\d)")  # numbers in scripts, the same rule as SCAN in phone.py
A_LIST = re.compile(r"-- made by build/\S+ out of assets/ids\.json")  # UiIds, FxIds, SoundIds hold everything of a kind, used or not
QUOTED = re.compile(r"[\"'`]([\w ./-]{2,80})[\"'`]")


def used(places, table):
    """({name: where}, made-up numbers in there that no table knows). where = "MeshPart.MeshContent", "script Mix", "list UiIds", "named" (its name stands in a script)"""
    import check
    names, where, lost, said = defaultdict(list), defaultdict(set), set(), set()
    for n, e in table.items():
        names[str(e["id"])].append(n)

    def found(i, at):
        for n in names.get(i, []):
            where[n].add(at)
        if i not in names and MADE_UP.fullmatch(i):
            lost.add(i)

    for p in places:
        try:
            f = rbxm.File(p)
        except (ValueError, OSError) as x:
            raise Trouble(f"{p}: {x}")
        for cls, prop, v in f.words():
            if v.startswith("rbxtemp://"):
                raise Trouble(f"{p} is a --phone place, its pictures lie inside of it. Build it without --phone")
            if prop != "Source":
                for i in ADDRESS.findall(v):
                    found(i, f"{cls}.{prop}")
        for cls in ("ModuleScript", "LocalScript", "Script"):
            called = f.values(cls, "Name")
            for t, src in f.values(cls, "Source").items():
                a_list = A_LIST.search(src[:200])
                for i in set(TYPED.findall(src)):
                    found(i, ("list " if a_list else "script ") + called.get(t, "?"))
                if not a_list:
                    said |= set(QUOTED.findall(check.uncomment(src)))
    for n, e in table.items():  # Ui.image("Run") = Icon_Run, file = "HitMoves" in SoundData, VoiceData
        if e["kind"] in ("image", "sound") and (n in said or re.sub(r"^(?:Icon|Ui)_", "", n) in said):
            where[n].add("named")
    return where, lost


# ---------------------------------------------------------------- is a file good enough
def ending(kind, data):
    if kind == "image":
        return ".png" if data[:8] == b"\x89PNG\r\n\x1a\n" else ".jpg" if data[:3] == b"\xff\xd8\xff" else None
    if kind == "sound":
        return ".ogg" if data[:4] == b"OggS" else ".mp3" if data[:3] == b"ID3" or data[:2] in (b"\xff\xfb", b"\xff\xf3", b"\xff\xf2") else None
    return ".fbx" if data[:18] == b"Kaydara FBX Binary" else None


def why_not(name, e, f, data, table):
    """reasons why this file can not go up. f = the copy in the package"""
    out = []
    if len(data) > MAX_BYTES:
        out.append(f"{len(data) / 1e6:.1f} MB, Roblox takes 20")
    again = "tools/assets.py add it again, then plan again"
    if e["kind"] != "model" and (old := in_store(e["id"])) and old.read_bytes() != data:
        out.append("the file was changed after assets.py add, all tests still show the old one: " + again)
    if e["kind"] == "image":
        from PIL import Image
        try:
            with Image.open(f) as im:
                im.load()
                size = list(im.size)
        except Exception as x:
            return [f"can not be read ({x})"]
        if max(size) > MAX_SIDE and size != e.get("size"):
            out.append(f"{size[0]}x{size[1]}, more than {MAX_SIDE}, and the table says nothing about it")
        elif size != e.get("size", size):
            out.append(f"{size[0]}x{size[1]}, the table says {e['size'][0]}x{e['size'][1]}: " + again)
    elif e["kind"] == "sound":
        r = subprocess.run(["ffprobe", "-v", "error", "-show_entries", "stream=codec_type,sample_rate,channels:format=duration", "-of", "json", str(f)], capture_output=True, text=True)
        try:
            d = json.loads(r.stdout)
            secs, track = float(d["format"]["duration"]), [x for x in d["streams"] if x["codec_type"] == "audio"]
        except (ValueError, KeyError):
            return [f"can not be read ({r.stderr.strip()[:80]})"]
        if secs >= MAX_SECS:
            out.append(f"{secs:.0f} s long, Roblox takes less than {MAX_SECS}")
        if len(track) != 1 or int(track[0]["sample_rate"]) > MAX_HZ or track[0]["channels"] > 2:
            out.append(f"has to be one track, mono or stereo, {MAX_HZ} Hz at most")
    else:
        import meshes
        try:
            parts = {p["name"]: p["pos"] for p in meshes.read_fbx(f)}
        except Exception as x:
            return [f"can not be read ({x})"]
        for m, pos in parts.items():
            t = table.get(f"{name}/{m}", {})
            lo, hi = meshes.box(pos)
            if len(pos) > MAX_TRIS:
                out.append(f"{m} has {len(pos)} triangles, Roblox takes {MAX_TRIS}")
            if m.endswith(("_Att", "_InnerCage", "_OuterCage")):
                out.append(f"{m}: names with this ending become something else on Roblox")
            if t.get("size") and max(abs(a - b) for a, b in zip(t["size"], hi - lo)) > 0.01 * max(t["size"]):
                out.append(f"{m} has another size than the table says: " + again)
        if set(parts) != set(e["meshes"]):
            out.append("other meshes in it than the table says: " + again)
        inside = {x.decode("latin1") for x in re.findall(rb"([\w .\-]+)\x00\x01(?:Model|Material|Texture|Video|Geometry)", data)}
        out += [f"something in it is called {n}" for n in sorted(inside) if bad_word(n)]
    return out


def spoken(name):
    """lines of a voice file with a bad word in them, for a person to decide"""
    said = {}
    for f in (CH1 / "src/missions").glob("*_Words.lua"):
        for m in re.finditer(r'\["(\w+)"\] = \{ who = "[^"]*", text = "((?:[^"\\]|\\.)*)"(?:, say = "((?:[^"\\]|\\.)*)")?', f.read_text()):
            said[m[1]] = m[3] or m[2]
    book = (CH1 / "src/shared/VoiceData.lua").read_text()
    ids = [m[1] for m in re.finditer(r'\["([^"]+)"\]\s*=\s*\{\s*file\s*=\s*"([^"]+)"', book) if m[2] == name]
    return [f'{i} "{said[i][:60]}"' for i in ids if i in said and bad_word(said[i])]


def sheets(items, out):
    """look_1.jpg ..: all pictures that would go up (without the grey maps _N _R _M), 80 on a page"""
    from PIL import Image, ImageDraw
    show = [x for x in items if x["kind"] == "image" and not re.search(r"_[NRM]$", x["name"])]
    for k in range(0, len(show), 80):
        some = show[k:k + 80]
        page = Image.new("RGB", (1500, (len(some) + 9) // 10 * 170), (70, 72, 76))
        for i, x in enumerate(some):
            im = Image.open(out / x["file"]).convert("RGBA")
            im.thumbnail((144, 144))
            page.paste(im, (150 * (i % 10) + 3, 170 * (i // 10) + 3), im)
            ImageDraw.Draw(page).text((150 * (i % 10) + 3, 170 * (i // 10) + 150), x["name"][:24], fill=(255, 255, 255))
        page.save(out / f"look_{k // 80 + 1}.jpg", quality=80)
    return (len(show) + 79) // 80


# ---------------------------------------------------------------- the steps
def clear(folder):
    folder.mkdir(parents=True, exist_ok=True)
    for f in folder.iterdir():
        if OURS.fullmatch(f.name):
            f.unlink()


def plan(places, repo, out=PACKAGE, kinds=tuple(KINDS)):
    table, known = Table().d, Done(repo)
    where, lost = used(places, table)
    clear(out)
    items, wait, refused, careful, ready, idle, changed, ours = {}, {}, {}, [], [], [], [], known.ours()
    units = defaultdict(set)  # a mesh goes up with its model
    for n in where:
        units[n.split("/")[0] if table[n]["kind"] == "mesh" else n].add(n)
    for u in sorted(units):
        e = table.get(u)
        if e is None or e["kind"] not in KINDS:  # fonts, animations, meshes that never were in a file of ours
            refused.update({n: f"{table[n]['kind']} on its own, only pictures, sounds and models can go up" for n in units[u] if table[n]["fake"]})
            continue
        if not e["fake"]:
            if e["id"] in ours and content(e) not in (None, ours[e["id"]]):
                changed.append(u)
            elif e["kind"] == "model" and any(table[n]["fake"] for n in units[u]):
                wait[u] = e["id"]
                continue
            else:
                continue
        if e["kind"] not in kinds:
            continue
        if e["kind"] == "sound" and all(w.startswith("list ") for w in where[u]):  # sounds are counted, so only what is really played
            idle.append(u)
            continue
        if word := bad_word(u) or bad_word(e["file"]):
            refused[u] = f"'{word}' in its name ({e['file']})"
            continue
        try:
            data = assets.source(e["file"], e["id"]).read_bytes()
        except (Trouble, OSError) as x:
            refused[u] = f"{x}. Pull first, or its computer has not pushed it"
            continue
        h, end = sha(data), ending(e["kind"], data)
        if h in known.refused:
            refused[u] = f"Roblox said no to exactly this content before ({known.refused[h].get('why')}), it needs another one"
            continue
        if h in known.done:
            ready.append(u)
            continue
        if end is None:
            refused[u] = f"{e['file']} is no " + {"image": "png or jpg", "sound": "ogg or mp3", "model": "binary fbx"}[e["kind"]]
            continue
        key, f = f"{e['kind']}:{h}", out / (h + end)
        f.write_bytes(data)
        if no := why_not(u, e, f, data, table):
            refused[u] = "; ".join(no)
            if key not in items:
                f.unlink()
            continue
        x = items.setdefault(key, {"key": key, "name": u, "names": [], "kind": e["kind"], "hash": h, "file": f.name, "type": TYPES[end],
                                   "display": ("TH1_" + re.sub(r"\W", "_", u))[:50], "bytes": len(data), "old": {}})
        x["names"].append(u)
        x["old"][u] = e["id"]
        if e["kind"] == "image" and max(e["size"]) > MAX_SIDE:
            careful.append(f"{u} is {e['size'][0]}x{e['size'][1]}, Roblox shows {MAX_SIDE} at most")
        if u.startswith("V_") and (lines := spoken(u)):
            careful.append(f"{u} says words Roblox may not like: " + "; ".join(lines[:6]))
    items = sorted(items.values(), key=lambda x: (list(KINDS).index(x["kind"]), x["name"]))
    pages = sheets(items, out)
    of = ", ".join(Path(p).name for p in places)
    write(out / "plan.json", json.dumps({"made": time.strftime("%Y-%m-%dT%H:%M:%SZ", time.gmtime()), "for": of, "owner": OWNER, "items": items, "meshes_wait": wait, "refused": refused}, indent=1, ensure_ascii=False) + "\n")

    mb = lambda l: sum(x["bytes"] for x in l) / 1e6
    by = {k: [x for x in items if x["kind"] == k] for k in KINDS}
    names = sum(len(x["names"]) for x in items)
    print(f"{of}: {len(where)} names in use, {sum(table[n]['fake'] for n in where)} of them with a made-up number")
    print("GO UP: " + ", ".join(f"{len(by[k])} {KINDS[k]} {mb(by[k]):.1f} MB" for k in ("model", "image", "sound")) + f" = {len(items)} uploads, {mb(items):.1f} MB" + (f" (for {names} names, same content goes up once)" if names != len(items) else ""))
    q = known.quota.get("AUDIO")
    print(f"SOUNDS cost {len(by['sound'])} of the free uploads" + (": " + few(x["name"] for x in by["sound"]) if by["sound"] else "") + (f". Left at the last run: {q['of'] - q['used']} of {q['of']}" if q else ""))
    if wait:
        print(f"UP ALREADY, only the numbers of their meshes are missing (ch1-meshes.yml): {len(wait)} models with {sum(table[n]['fake'] for u in wait for n in units[u])} meshes in use")
    if ready:
        print(f"UP ALREADY with the same content, `take` writes the numbers: {few(ready)}")
    if changed:
        print(f"CHANGED since the upload, go up again: {few(changed)}")
    if idle:
        print(f"LEFT OUT, sounds nobody plays: {few(idle, 20)}")
    if refused:
        print(f"NOT READY: {len(refused)}")
        for n in sorted(refused)[:40]:
            print(f"   {n}: {refused[n][:260]}")
        if len(refused) > 40:
            print(f"   ... and {len(refused) - 40} more (plan.json)")
    if lost:
        print(f"CAREFUL: {len(lost)} made-up numbers in there are in no table ({few(lost, 3)}): the place is older than the tables, build it again")
    for c in careful:
        print("CAREFUL:", c)
    print(f"PACKAGE {out}" + (f", look at look_1.jpg{f' .. look_{pages}.jpg' if pages > 1 else ''} before it goes up" if pages else ""))
    return items


def pack(repo, package=PACKAGE):
    repo = Path(repo)
    if not (repo / ".github/workflows/ch1-upload.yml").exists():
        raise Trouble(f"{repo} is not the private repo: it has no .github/workflows/ch1-upload.yml")
    if not (package / "plan.json").exists():
        raise Trouble(f"no package in {package}: run plan first")
    p, known, to = json.loads((package / "plan.json").read_text()), Done(repo), repo / FOLDER / "files"
    items = [x for x in p["items"] if x["hash"] not in known.done and x["hash"] not in known.refused]
    to.mkdir(parents=True, exist_ok=True)
    keep = {x["file"] for x in items}
    for f in to.iterdir():
        if OURS.fullmatch(f.name) and f.name not in keep:  # what is up needs no copy any more
            f.unlink()
    for x in items:
        if not (to / x["file"]).exists() or sha((to / x["file"]).read_bytes()) != x["hash"]:
            shutil.copyfile(package / x["file"], to / x["file"])
    write(repo / FOLDER / "plan.json", json.dumps({k: p[k] for k in ("made", "for", "owner")} | {"items": items}, indent=1, ensure_ascii=False) + "\n")
    wait = waiting(Table().d)
    write(repo / FOLDER / "models.json", rows(wait) + "\n")
    print(f"{repo / FOLDER}: {len(items)} files, {sum(x['bytes'] for x in items) / 1e6:.1f} MB" + (f", {len(p['items']) - len(items)} left out, they are up" if len(items) < len(p["items"]) else ""))
    print(f"models.json: {len(wait)} models wait for the numbers of their meshes")


def number(e, real, known):
    """a real number for an entry. The files of the test store get the new name too, the old ones stay for places built before"""
    if e["fake"] and MADE_UP.fullmatch(str(e["id"])):
        e["was"] = e["id"]
    if "was" in e:
        known.numbers[str(e["was"])] = real
    if core.IDS.parent == CH1 / "assets" and (f := in_store(e["id"])) and not (to := STORE / f"{real}{f.suffix}").exists():
        try:
            os.link(f, to)
        except OSError:
            shutil.copy2(f, to)
    e["id"], e["fake"] = real, False


def results(f, repo):
    """rows of a result.json (or its folder), or of the text log of a run (lines "UPLOADED name kind id"), if the file got lost"""
    f = Path(f)
    if f.is_dir():
        f = next(iter(sorted(f.rglob("result.json"))), f / "result.json")
    if not f.exists():
        raise Trouble(f"{f} is not there")
    text = f.read_text()
    if text.lstrip().startswith("{"):
        d = json.loads(text)
        if d.get("owner") != OWNER:
            raise Trouble(f"{f}: these belong to account {d.get('owner')}, not to {OWNER}")
        return list(d["items"].values()), d.get("quota") or {}
    by = {n: x for x in json.loads((Path(repo) / FOLDER / "plan.json").read_text())["items"] for n in x["names"]}
    return [dict(by[m[1]], id=int(m[2]), state="up", review=None) for m in re.finditer(r"UPLOADED (\S+) \w+ (\d+)", text) if m[1] in by], {}


def take(files, repo):
    known = Done(repo)
    fresh, no, open_ = 0, [], []
    for f in files:
        got, quota = results(f, repo)
        known.quota.update(quota)
        for x in got:
            if x["state"] == "refused":
                known.done.pop(x["hash"], None)
                known.refused[x["hash"]] = {"kind": x["kind"], "names": x["names"], "why": x.get("why"), "id": x.get("id")}
                no += x["names"]
            elif x["state"] == "up" and x.get("id") and x["hash"] not in known.refused:
                fresh += x["hash"] not in known.done
                known.numbers.update({str(i): x["id"] for i in x["old"].values() if MADE_UP.fullmatch(str(i))})
                d = known.done.setdefault(x["hash"], {"id": x["id"], "kind": x["kind"], "names": x["names"], "review": None})
                if d["id"] == x["id"]:
                    d["review"] = x.get("review") or d["review"]
            elif x["state"] != "later":
                open_ += x["names"]
    gone, ours, count, back, changed = {x.get("id") for x in known.refused.values()} - {None}, known.ours(), defaultdict(int), [], []
    went_up = {n for x in known.done.values() for n in x["names"]}
    for e in Table().d.values():  # reads the files now: nobody else can write into the tables as long as they are open below
        if e["kind"] in KINDS and (e["fake"] or e["id"] in ours):
            content(e)
    with Tables() as t:
        for d, n, e in t.all():
            if e["kind"] not in KINDS:
                continue
            if not e["fake"] and e["id"] in gone:  # it was up, then somebody at Roblox looked at it
                e["id"], e["fake"] = e.get("was", e["id"]), True
                back.append(n)
                continue
            if not e["fake"] and e["id"] not in ours:  # up since long before this tool
                continue
            h = content(e)
            x = known.done.get(h) if h else next((x for x in known.done.values() if n in x["names"] and known.numbers.get(str(e["id"])) == x["id"]), None)
            if x is None or x["kind"] != e["kind"]:
                if h and h not in known.refused and (n in went_up or not e["fake"]):
                    changed.append(n)
                continue
            if e["fake"] or e["id"] != x["id"]:
                number(e, x["id"], known)
                count[e["kind"]] += 1
                have = known.meshes.get(str(x["id"]), {})  # the same model under a second name: its meshes are known
                for m in e.get("meshes", []):
                    if (me := d.get(f"{n}/{m}")) is not None:
                        me["model"], me["fake"] = x["id"], True  # its old number, if it had one, shows the old shape
                        if m in have:
                            number(me, have[m], known)
    known.save()
    wait = waiting(Table().d)
    write(Path(repo) / FOLDER / "models.json", rows(wait) + "\n")
    print(f"{fresh} new on Roblox, {len(known.done)} in all. Real numbers written: " + (", ".join(f"{count[k]} {KINDS[k]}" for k in KINDS if count[k]) or "none, all were there"))
    if wait:
        print(f"{len(wait)} models wait for the numbers of their meshes: ch1-meshes.yml ({FOLDER}/models.json), then `meshes DIR`")
    if open_:
        print(f"NOT UP YET: {few(open_)}. Run ch1-upload.yml again")
    if no:
        print(f"ROBLOX SAID NO, they need another content: {few(no, 20)}")
    if back:
        print(f"made up again, because Roblox took them down: {few(back, 20)}")
    if changed:
        print(f"CHANGED since the upload (new plan, new upload): {few(changed)}")
    tell_typed(known)


def tell_typed(known):
    """scripts with a made-up number in them that has a real one by now"""
    names = {str(e["was"]): n for n, e in Table().d.items() if "was" in e}
    for f in sorted([*(CH1 / "src").rglob("*.lua"), *(CH1 / "dev").rglob("*.lua"), *(CH1 / "build").glob("*.lua")]):
        old = {i for i in TYPED.findall(f.read_text()) if i in known.numbers}
        if old:
            print(f"OLD NUMBERS in {f.relative_to(CH1)} ({few(names.get(i, i) for i in old)})" + (": python3 audio/tools/build.py --tables" if f.name == "SoundData.lua" else ": make it again"))


def shape(ours, theirs):
    """(how many times bigger it is on Roblox, how much the shape differs)"""
    k = sorted(b / a for a, b in zip(ours, theirs) if a > 0.002 * max(ours) and b > 0)  # a flat side says nothing
    return (k[len(k) // 2], max(abs(x / k[len(k) // 2] - 1) for x in k)) if k else (1.0, 0.0)


def meshes(folder, repo, force=False):
    known, found, broken = Done(repo), {}, []
    for f in sorted(Path(folder).rglob("*")):
        if m := re.fullmatch(r"(\d+)\.(?:rbxm|bin)", f.name):
            try:
                x = rbxm.File(f)
            except ValueError as why:
                broken.append(f"{f.name}: {why}")
                continue
            names, urls, sizes = x.values("MeshPart", "Name"), x.values("MeshPart", "MeshContent", "MeshId"), x.values("MeshPart", "InitialSize", "size")
            found[m[1]] = [(names[i], int(ADDRESS.search(urls[i])[1]), sizes.get(i)) for i in names if ADDRESS.search(urls.get(i) or "")]
    if not found and not broken:
        raise Trouble(f"no <number>.rbxm in {folder}")
    count, scale, strange, missing, other = 0, defaultdict(list), [], [], []
    with Tables() as t:
        anywhere = {n: e for _, n, e in t.all() if e["kind"] == "mesh"}  # the model may stand in the table of one computer and its meshes in that of another
        for d, n, e in t.all():
            if e["kind"] != "model" or e["fake"] or str(e["id"]) not in found:
                continue
            have = found[str(e["id"])]
            cut = any(max(x[2] or (0,)) > 2040 for x in have)  # Roblox makes the whole model smaller when one mesh in it is over 2048 studs
            for m in e["meshes"]:
                me = d.get(f"{n}/{m}") or anywhere.get(f"{n}/{m}")
                if me is None:
                    continue
                fits = [x for x in have if x[0] == m] or (have if len(have) == len(e["meshes"]) == 1 else [])
                if not fits:
                    missing.append(f"{n}/{m}")
                    continue
                best = min(fits, key=lambda x: shape(me["size"], x[2])[1] if x[2] and me.get("size") else 0)
                k, off = shape(me["size"], best[2]) if best[2] and me.get("size") else (1.0, 0.0)
                if off > 0.03 and not force:
                    strange.append(f"{n}/{m}: ours {[round(v, 3) for v in me['size']]}, on Roblox {[round(v, 3) for v in best[2]]}")
                    continue
                scale[next((s for s in (1, 100, 0.01) if abs(k / s - 1) < 0.02), "cut" if cut else round(k, 3))].append(f"{n}/{m}")
                known.meshes.setdefault(str(e["id"]), {})[m] = best[1]
                if me["fake"]:
                    number(me, best[1], known)
                    me["model"] = e["id"]
                    count += 1
                elif me["id"] != best[1]:
                    other.append(f"{n}/{m}")
    known.save()
    wait = waiting(Table().d)
    write(Path(repo) / FOLDER / "models.json", rows(wait) + "\n")
    print(f"{len(found)} models read, {count} new real mesh numbers, {len(wait)} models still wait")
    for s, l in sorted(scale.items(), key=lambda x: -len(x[1])):
        if s != 1:
            print({100: f"SIZE: {len(l)} meshes are 100 times bigger on Roblox than in our table (it counts centimetres). Fine for build.py, it sets our size; whoever uses LoadAsset needs ScaleTo(0.01)",
                   0.01: f"SIZE: {len(l)} meshes are 100 times smaller on Roblox than in our table: exported in the wrong unit? build.py sets our size, so the game is right: {few(l)}",
                   "cut": f"SIZE: {len(l)} meshes lie in models that hit Roblox's limit of 2048 studs, all of it came out smaller, the shape is right: {few(l)}"}.get(s, f"SIZE: {len(l)} meshes are {s} times as big on Roblox: {few(l)}"))
    for title, l in (("OTHER SHAPE than in our table, left alone (--force takes them)", strange), ("NOT FOUND in the file of their model", missing), ("have another real number in our table, left alone", other), ("BROKEN files", broken)):
        if l:
            print(f"{title}: {len(l)}")
            for x in sorted(l)[:20]:
                print("  ", x)


def status(repo):
    table, known = Table().d, Done(repo)
    kinds = [("image", "pictures"), ("sound", "sounds"), ("model", "models"), ("mesh", "meshes")]
    print(f"{'':10}{'real':>7}{'made up':>9}")
    for k, name in kinds:
        l = [e for e in table.values() if e["kind"] == k]
        print(f"{name:10}{sum(not e['fake'] for e in l):7}{sum(e['fake'] for e in l):9}")
    wait = waiting(table)
    n = sum(table.get(f"{x}/{m}", {}).get("fake", False) for l in wait.values() for x in l for m in table[x]["meshes"])
    print(f"{n} of the made-up meshes lie in {len(wait)} models that are up: ch1-meshes.yml brings their numbers")
    print(f"up through this tool: {len(known.done)}, Roblox still looks at {sum(x.get('review') == 'Reviewing' for x in known.done.values())} of them, said no to {len(known.refused)}" + (f": {few(n for x in known.refused.values() for n in x['names'])}" if known.refused else ""))
    f = Path(repo) / FOLDER / "plan.json"
    if f.exists():
        left = [x for x in json.loads(f.read_text())["items"] if x["hash"] not in known.done and x["hash"] not in known.refused]
        print(f"packed and not up yet: {len(left)}" + (f" ({few(x['name'] for x in left)})" if left else ""))
    ours = known.ours()
    if l := [n for n, e in table.items() if e["kind"] in KINDS and not e["fake"] and e["id"] in ours and content(e) not in (None, ours[e["id"]])]:
        print(f"CHANGED since the upload: {few(l)}")
    if l := [n for n, e in table.items() if e["kind"] in KINDS and e["fake"] and content(e) is None]:
        print(f"MISSING, no file here: {len(l)}: {few(l)}")
    if l := assets.missing():
        print(f"not in the test store: {len(l)}: {few(l)} (tools/assets.py fill)")
    tell_typed(known)


def main():
    p = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    s = p.add_subparsers(dest="do", required=True)
    both = argparse.ArgumentParser(add_help=False)
    both.add_argument("--repo", default=str(PRIVATE), help="the private repo, for its ch1_upload/done.json")
    both.add_argument("--tables", help="a folder with copies of assets/ids*.json (tests)")
    a = s.add_parser("plan", parents=[both])
    a.add_argument("--place", nargs="+", default=[], metavar="FILE.rbxl")
    a.add_argument("--all-used", action="store_true")
    a.add_argument("--kinds", default="image,model,sound")
    a.add_argument("--out", type=Path, default=PACKAGE)
    a = s.add_parser("pack", parents=[both])
    a.add_argument("repo_dir")
    a.add_argument("--from", dest="package", type=Path, default=PACKAGE)
    s.add_parser("take", parents=[both]).add_argument("result", nargs="*", help="none = only write down again what done.json knows")
    a = s.add_parser("meshes", parents=[both])
    a.add_argument("dir")
    a.add_argument("--force", action="store_true", help="also those whose shape looks different")
    s.add_parser("status", parents=[both])
    a = p.parse_args()
    if a.tables:
        core.IDS, core.IDS_MINE = Path(a.tables).resolve() / "ids.json", Path(a.tables).resolve() / core.IDS_MINE.name
    if a.do == "plan":
        kinds, places = re.findall(r"\w+", a.kinds), list(a.place)
        if set(kinds) - set(KINDS):
            raise Trouble(f"--kinds knows {', '.join(KINDS)}")
        if not places and not a.all_used:
            raise Trouble("plan wants --place FILE.rbxl or --all-used")
        if a.all_used:
            import build
            places.append(SCRATCH / "up/whole_game.rbxl")
            for x in build.build(places[-1], quiet=True)[:10]:
                print("build:", x)
        plan(places, a.repo, a.out, kinds)
    elif a.do == "pack":
        pack(a.repo_dir, a.package)
    elif a.do == "take":
        take(a.result, a.repo)
    elif a.do == "meshes":
        meshes(a.dir, a.repo, a.force)
    else:
        status(a.repo)


if __name__ == "__main__":
    try:
        main()
    except Trouble as e:
        print("ERROR", e)
        sys.exit(1)
