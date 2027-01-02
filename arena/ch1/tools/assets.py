#!/usr/bin/env python3
"""assets.py: the one table of asset ids (assets/ids.json) and the local store the test engine reads.

  assets.py add FILE.. [--name N]     png jpg ogg mp3 fbx: gives it an id, measures it, puts it into the store.
                                      The same name again = the same ids, new content.
  assets.py font ID NAME              a font weight that belongs to Roblox (public), for example 8075211253 Oswald_Medium
  assets.py id NAME                   its number(s)
  assets.py list [WORD]               all names (with WORD in them)
  assets.py fill                      builds the whole store again from the sources (only what is missing or changed)
  assets.py check                     what the table names and the store does not have
  assets.py remove NAME               out of the table and the store

Names: a picture or sound "Rain", a model "BlackCar", a mesh inside of it "BlackCar/Body". Code asks for names, never for numbers.
"""
import argparse, hashlib, json, os, re, shutil, subprocess, sys, tarfile
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path

sys.path.insert(0, str(Path(__file__).parent))
import core
from core import REPO, SCRATCH, STORE, WORK, Table, Trouble

FILES = core.CH1 / "assets/files"  # sources of new things, they go into git
PICTURE, SOUND = (".png", ".jpg", ".jpeg"), (".ogg", ".mp3")


# ---------------------------------------------------------------- where the bytes come from
def _private(commit, path):
    """a file out of the history of the private work repo (needs gh)"""
    f = SCRATCH / "cache/priv" / commit / Path(path).name
    if f.exists() and f.stat().st_size:
        return f
    f.parent.mkdir(parents=True, exist_ok=True)
    url = subprocess.run(["git", "-C", str(REPO), "remote", "get-url", "origin"], capture_output=True, text=True).stdout.strip()
    owner = url.rstrip("/").split("/")[-2].split(":")[-1]
    repo = os.environ.get("HIT_PRIVATE", owner + "/roblox-test")
    r = subprocess.run(["gh", "api", f"repos/{repo}/contents/{path}?ref={commit}", "-H", "Accept: application/vnd.github.raw"], capture_output=True)
    if r.returncode or not r.stdout:
        raise Trouble(f"{path} is not in reach: {r.stderr.decode()[:200]}")
    f.write_bytes(r.stdout)
    return f


def _public(i):
    """something that belongs to Roblox and loads without a login"""
    f = SCRATCH / "cache/roblox" / str(i)
    if f.exists() and f.stat().st_size:
        return f
    f.parent.mkdir(parents=True, exist_ok=True)
    r = subprocess.run(["curl", "-fsSL", "--compressed", "-m", "60", "-o", str(f), f"https://assetdelivery.roblox.com/v1/asset/?id={i}"], capture_output=True, text=True)
    if r.returncode:
        f.unlink(missing_ok=True)
        raise Trouble(f"asset {i}: {r.stderr.strip()[:200]}")
    return f


def source(file, i=None):
    """arena/x.png (this repo) · work:m1/x.fbx (work zip) · priv:COMMIT:path · roblox · tar:arena/a.tar.xz!inner/file"""
    if file == "roblox":
        return _public(i)
    kind, _, rest = file.partition(":")
    if kind == "work":
        f = WORK / rest
    elif kind == "priv":
        return _private(*rest.split(":", 1))
    elif kind == "tar":
        tar, inner = rest.split("!")
        f = SCRATCH / "cache/tar" / Path(tar).name / inner
        if not f.exists():
            top = SCRATCH / "cache/tar" / Path(tar).name
            top.mkdir(parents=True, exist_ok=True)
            with tarfile.open(REPO / tar) as t:
                t.extractall(top, filter="data")
    else:
        f = REPO / file
    if not f.exists():
        raise Trouble(f"missing source file {file}")
    return f


# ---------------------------------------------------------------- into the store
def there(i):
    return any(store_file(i, x).exists() for x in ENDS)


def store_file(i, ext):
    return STORE / f"{i}{ext}"


ENDS = (".mesh", ".png", ".jpg", ".ogg", ".mp3", ".rbxm", ".rbxmx", ".fbx", "")


def _clear(i, keep):
    for ext in ENDS:
        f = store_file(i, ext)
        if ext != keep and f.exists():
            f.unlink()


def put_plain(entry, f):
    ext = {".jpeg": ".jpg"}.get(f.suffix.lower(), f.suffix.lower())
    if entry["kind"] == "image":
        ext = ".jpg" if f.read_bytes()[:3] == b"\xff\xd8\xff" else ".png"
    elif entry["kind"] == "mesh":
        ext = ".mesh"
    elif entry["kind"] in ("model", "animation"):
        ext = ".rbxm"
    elif entry["kind"] == "font":
        ext = ""  # the engine only finds fonts without an ending
    _clear(entry["id"], ext)
    tmp = STORE / f".{entry['id']}.{os.getpid()}"  # nobody may read half a file
    shutil.copyfile(f, tmp)
    os.replace(tmp, store_file(entry["id"], ext))


def put_corners(entry, f):
    """gun kit meshes: only corners and faces are saved, soft and hard edges are worked out here"""
    import numpy as np, meshes
    d = json.loads(f.read_text())
    v = np.array([[float(x) for x in p.split(",")] for p in d["v"].split(";") if p]) / d["k"]
    t = np.array([[int(x) for x in p.split(",")] for p in d["f"].split(";") if p])
    pos = v[t]
    pos = pos[np.isfinite(pos).all((1, 2))]
    _clear(entry["id"], ".mesh")
    size, _ = meshes.write_mesh(store_file(entry["id"], ".mesh"), pos, meshes.crease_normals(pos), np.zeros((len(pos), 3, 2)), centre=False)
    return size


def put_fbx(name, table, f):
    """writes every mesh of a model, returns {mesh name: (size, at, triangles)}"""
    import meshes
    out, parts = {}, meshes.read_fbx(f)
    for p in parts:
        e = table.get(f"{name}/{p['name']}")
        if e is None:
            continue
        lo, hi = meshes.box(p["pos"])
        k = e["real_size"][int((hi - lo).argmax())] / float((hi - lo).max()) if e.get("real_size") else 1.0
        _clear(e["id"], ".mesh")
        size, at = meshes.write_mesh(store_file(e["id"], ".mesh"), p["pos"], p["nrm"], p["uv"], scale=k)
        out[p["name"]] = (size, at, len(p["pos"]))
    return out


def measure(entry, f):
    if entry["kind"] == "image":
        from PIL import Image
        with Image.open(f) as im:
            entry["size"] = list(im.size)
    elif entry["kind"] == "sound":
        r = subprocess.run(["ffprobe", "-v", "error", "-show_entries", "format=duration", "-of", "csv=p=0", str(f)], capture_output=True, text=True)
        entry["size"] = round(float(r.stdout.strip() or 0), 3)


def nice(v, n=4):
    return [round(float(x), n) + 0.0 for x in v]


def register_fbx(t, name, f, file, model_id=None, real=None, real_size=None):
    """model + its meshes into the table. `real` = {mesh name: known mesh id}"""
    import meshes
    old = t.d.get(name)
    parts = meshes.read_fbx(f)
    if not parts:
        raise Trouble(f"{f}: no mesh inside")
    names = [p["name"] for p in parts]
    if len(set(names)) != len(names):
        raise Trouble(f"{f}: two meshes have the same name {sorted(x for x in names if names.count(x) > 1)}")
    if model_id is None and old and not old["fake"]:
        model_id = old["id"]
    m = {"id": model_id or (old["id"] if old else t.new_id()), "fake": not model_id, "kind": "model", "file": file, "meshes": names}
    t.d[name] = m
    for k in [k for k in t.d if k.startswith(name + "/") and k.split("/", 1)[1] not in names]:
        _clear(t.d[k]["id"], None)
        del t.d[k]
    for p in parts:
        k = f"{name}/{p['name']}"
        i = (real or {}).get(p["name"])
        was = t.d.get(k)
        lo, hi = meshes.box(p["pos"])
        t.d[k] = {"id": i or (was["id"] if was else t.new_id()), "fake": not i and (was is None or was["fake"]), "kind": "mesh", "file": file,
                  "model": None if m["fake"] else m["id"], "mesh": p["name"], "size": nice(hi - lo), "at": nice((lo + hi) / 2), "tris": len(p["pos"])}
        if real_size and p["name"] in real_size:
            t.d[k]["real_size"] = real_size[p["name"]]
    return m


def add(files, name=None, keep=True):
    STORE.mkdir(parents=True, exist_ok=True)
    done = []
    with Table() as t:
        for f in map(Path, files):
            if not f.exists():
                raise Trouble(f"{f} does not exist")
            n = name if name and len(files) == 1 else f.stem
            ext = f.suffix.lower()
            kind = "image" if ext in PICTURE else "sound" if ext in SOUND else "model" if ext == ".fbx" else None
            if not kind:
                raise Trouble(f"{f.name}: only png jpg ogg mp3 fbx")
            old = t.d.get(n)
            if old and old["kind"] != kind:
                raise Trouble(f"{n} is already a {old['kind']}, take another name")
            try:
                file = str(f.resolve().relative_to(REPO))
            except ValueError:  # from outside of the repo: keep a copy, else the store can not be built again
                file = None
            if file is None:
                if keep:
                    FILES.mkdir(parents=True, exist_ok=True)
                    shutil.copyfile(f, FILES / (n + ext))
                    f = FILES / (n + ext)
                    file = str(f.relative_to(REPO))
                else:
                    file = "outside:" + str(f)
            if kind == "model":
                register_fbx(t, n, f, file)
                put_fbx(n, t.d, f)
                done.append(f"{n}: model {t.d[n]['id']} with " + ", ".join(f"{m} {t.d[n + '/' + m]['size']}" for m in t.d[n]["meshes"]))
            else:
                e = {"id": old["id"] if old else t.new_id(), "fake": old["fake"] if old else True, "kind": kind, "file": file, "model": None, "mesh": None}
                measure(e, f)
                t.d[n] = e
                put_plain(e, f)
                done.append(f"{n}: {kind} {e['id']} {e['size']}")
                if kind == "image" and max(e["size"]) > 1024:
                    done.append("   careful: Roblox shows pictures at 1024 at most")
    return done


def _hash(f):
    return hashlib.md5(f.read_bytes()).hexdigest()


def fill(force=False, only=None):
    """store = table + sources. only = names: just these (fast)"""
    STORE.mkdir(parents=True, exist_ok=True)
    t = Table()
    made_file = STORE / "made.json"
    made = json.loads(made_file.read_text()) if made_file.exists() and not force else {}
    bad, new = [], 0
    jobs = [(n, e) for n, e in t.d.items() if "/" not in n or e["file"].startswith(("tar:", "roblox"))]
    if only is not None:
        tops = set(only) | {n.split("/")[0] for n in only}
        jobs = [(n, e) for n, e in jobs if n in tops]

    def work(job):
        n, e = job
        try:
            return n, e, source(e["file"], e["id"]), None
        except Trouble as x:
            return n, e, None, str(x)

    with ThreadPoolExecutor(6) as pool:
        for n, e, f, trouble in pool.map(work, jobs):
            if trouble:
                bad.append(f"{n}: {trouble}")
                continue
            parts = [t.d[f"{n}/{m}"]["id"] for m in e.get("meshes", [])] or [e["id"]]
            mark = _hash(f) + ":" + ",".join(map(str, parts))
            if made.get(n) == mark and all(there(i) for i in parts):
                continue
            if e.get("meshes"):
                put_fbx(n, t.d, f)
            elif e["file"].startswith("tar:"):
                put_corners(e, f)
            else:
                put_plain(e, f)
            made[n] = mark
            new += 1
    made_file.write_text(json.dumps(made))
    return new, bad


def small():
    """a second store for tests: the pictures of materials (_C _N _R _M _E) 256 wide, everything else the same files. Gives its folder"""
    to = STORE.with_name(STORE.name + "_small")
    if not any(STORE.iterdir()):
        return STORE
    to.mkdir(exist_ok=True)
    mats = {str(e["id"]) for n, e in core.Table().d.items() if e["kind"] == "image" and re.search(r"_[CNRME]$", n)}
    have, want = {f.name for f in to.iterdir() if not f.name.startswith(".")}, set()
    note = to / ".full"  # material pictures that are small already
    full = set(note.read_text().split()) if note.exists() else set()
    was = len(full)
    for f in STORE.iterdir():
        if f.name.startswith("."):
            continue
        want.add(f.name)
        g, st = to / f.name, f.stat()
        shrink = f.suffix in (".png", ".jpg") and f.stem in mats
        if f.name in have and g.stat().st_mtime >= st.st_mtime and not (shrink and g.stat().st_ino == st.st_ino and f.name not in full):
            continue
        tmp = to / f".{f.name}.{os.getpid()}"
        if shrink:
            from PIL import Image
            try:
                im = Image.open(f)
                im.load()
            except (OSError, SyntaxError, ValueError):  # somebody is writing it right now
                continue
            if max(im.size) <= 256:
                full.add(f.name)
            else:
                k = 256 / max(im.size)
                im = im.convert("RGBA" if "A" in im.getbands() or "transparency" in im.info else "RGB")
                im = im.resize((max(1, round(im.width * k)), max(1, round(im.height * k))), Image.BOX)
                im.save(tmp, "PNG", compress_level=1) if f.suffix == ".png" else im.save(tmp, "JPEG", quality=90)
        if not tmp.exists():
            try:
                os.link(f, tmp)
            except OSError:
                shutil.copy2(f, tmp)
        os.replace(tmp, g)
    for n in have - want:
        (to / n).unlink(missing_ok=True)
    if len(full) > was:
        note.write_text(" ".join(sorted(full)))
    return to


def remove(name):
    """out of the table and the store, a model with all its meshes"""
    with Table() as t:
        for n in [k for k in t.d if k == name or k.startswith(name + "/")]:
            _clear(t.d[n]["id"], None)
            del t.d[n]


def missing(names=None):
    t = Table()
    out = []
    have = {x.name.split(".")[0] for x in STORE.iterdir()} if STORE.exists() else set()  # one look at the folder, not one for every asset
    for n, e in t.d.items():
        if names is not None and n not in names:
            continue
        if e["kind"] == "model" and e.get("meshes"):
            continue
        if str(e["id"]) not in have:
            out.append(n)
    return out


def main():
    p = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    s = p.add_subparsers(dest="do", required=True)
    a = s.add_parser("add")
    a.add_argument("files", nargs="+")
    a.add_argument("--name")
    a.add_argument("--no-keep", action="store_true", help="do not copy the file into assets/files")
    f = s.add_parser("font")
    f.add_argument("id", type=int)
    f.add_argument("name")
    s.add_parser("id").add_argument("name")
    s.add_parser("list").add_argument("word", nargs="?", default="")
    s.add_parser("fill").add_argument("--force", action="store_true")
    s.add_parser("check")
    s.add_parser("remove").add_argument("name")
    a = p.parse_args()
    if a.do == "add":
        print("\n".join(add(a.files, a.name, not a.no_keep)))
    elif a.do == "font":
        source("roblox", a.id)
        with Table() as t:
            t.d["Font/" + a.name] = {"id": a.id, "fake": False, "kind": "font", "file": "roblox", "model": None, "mesh": None}
        print("Font/" + a.name, "%d new" % fill()[0])
    elif a.do == "id":
        t = Table().d
        if a.name not in t:
            raise Trouble(f"{a.name}: not in the table")
        for n in [a.name] + [a.name + "/" + m for m in t[a.name].get("meshes", [])]:
            print(n, t[n]["id"], "" if t[n]["fake"] else "real")
    elif a.do == "list":
        for n, e in sorted(Table().d.items()):
            if a.word.lower() in n.lower():
                print(f"{n:42} {e['kind']:6} {e['id']:<16}{'fake' if e['fake'] else 'real'} {e.get('size') or ''}")
    elif a.do == "fill":
        new, bad = fill(a.force)
        print(f"{new} new, {len(Table().d)} names in the table, {len(bad)} problems")
        print("\n".join(bad[:40]))
        sys.exit(1 if bad else 0)
    elif a.do == "check":
        m = missing()
        print("nothing is missing" if not m else f"{len(m)} missing: " + ", ".join(m[:60]))
        sys.exit(1 if m else 0)
    elif a.do == "remove":
        remove(a.name)
        print("removed", a.name)


if __name__ == "__main__":
    try:
        main()
    except Trouble as e:
        print("ERROR", e)
        sys.exit(1)
