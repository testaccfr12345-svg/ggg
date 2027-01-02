#!/usr/bin/env python3
"""models.py: all finished models of all sets (models/*/models.json, film/sets/models.json) in one form.

  models.py register [SET or NAME ..] [--take]   every finished model and its pictures into the table of assets and into the store. Only what is new or changed.
                                                 What another computer has in its table (ids_b.json ..) stays there. --take: change it here all the same
  models.py list [WORD]                          which models there are: set, size, hinges, lamps, skins, poses
  models.py check [SET or NAME ..]               does the file fit the numbers of models.json? missing files, names twice
  models.py show OUT.jpg NAME .. [--night] [--pose HINGE=1] [--skin X] [--size 320x240]     pictures out of the engine, the way K.prop builds them

A build step takes them with K.prop(name, o), see build/kit.lua. The sets write their models.json a little differently, read() understands all of them.
"""
import argparse, hashlib, json, math, re, sys, time
from pathlib import Path

sys.path.insert(0, str(Path(__file__).parent))
import core
from core import CH1, REPO, Table, Trouble

LETTERS = "CNRME"
# what a thing is made of -> material of its invisible boxes (steps, bullet marks, sound)
MADE = {"metal": "Metal", "wood": "Wood", "stone": "Concrete", "concrete": "Concrete", "glass": "Glass", "cloth": "Fabric", "plastic": "Plastic", "cardboard": "Cardboard", "paper": "Cardboard",
        "ceramic": "Marble", "plant": "LeafyGrass", "salt": "Sand", "sand": "Sand", "rubber": "Rubber", "cash": "Fabric", "bag": "Fabric", "candle": "Metal", "lamp": "Metal", "camera": "Metal",
        "radio": "Plastic", "machine": "Metal", "door": "Metal", "screen": "Plastic", "screens": "Plastic", "keypad": "Plastic", "laptop": "Plastic", "counter": "Metal", "safe": "Metal",
        "server": "Metal", "phone": "Plastic"}
SMALL_LEVER = re.compile(r"Lever|Handle|Toggle|Switch|Dial|Knob|Key|Bar$|Bolt|Nut|Hand$|Hour|Minute")


def files():
    return sorted((CH1 / "models").glob("*/models.json")) + [f for f in (CH1 / "film/sets/models.json",) if f.exists()]


def vec(v):
    return [round(float(x), 5) + 0.0 for x in v]


def _axis(a):
    if isinstance(a, str):
        return {"x": [1, 0, 0], "y": [0, 1, 0], "z": [0, 0, 1]}[a.lower().strip("+")]
    n = math.sqrt(sum(float(x) ** 2 for x in a)) or 1
    return vec(float(x) / n for x in a)


def _hinges(m):
    """all four ways to write a hinge -> [{mesh, with, at, axis, kind, from, to}] : turned `from` degrees = shut (0), `to` = open (1), 0 degrees = the way the file stands. move = studs of the open one"""
    raw = m.get("hinges") or []
    raw = [dict(h, mesh=k) for k, h in raw.items()] if isinstance(raw, dict) else raw
    out, taken = [], {}
    for h in raw:
        w = h.get("with") or []
        w = [w] if isinstance(w, str) else list(w)
        at = vec(h.get("at") or [0, 0, 0])
        x = {"mesh": h["mesh"], "with": [n for n in w if n in m["meshes"]], "at": at, "axis": _axis(h.get("axis") or [0, 1, 0])}
        kind, open_, slide, spin = h.get("kind"), h.get("open"), h.get("slide"), h.get("spin")
        if isinstance(h.get("with"), str) and m.get("hinges", {}).__class__ is dict:  # "with": "Man" = this one hangs on Man
            x["with"], x["on"] = [], h["with"]
        lo, hi = open_ if isinstance(open_, list) else (0, open_)
        if kind == "scale":  # a curtain that is pushed together round its point
            x["kind"], x["from"], x["to"] = "scale", vec(open_[0]), vec(open_[1])
        elif spin or h.get("free") or kind == "spin":
            speed = h.get("speed") or spin
            x["kind"], x["speed"] = "spin", float(speed) if isinstance(speed, (int, float)) and not isinstance(speed, bool) else 360
        elif kind in ("wind", "swing") or "swing" in h:
            x["kind"] = "wind" if kind == "wind" else "swing"
            x["from"], x["to"] = (float(lo), float(hi)) if isinstance(open_, list) else (-float(h.get("swing") or 5), float(h.get("swing") or 5))
        elif slide is True or kind == "slide":
            x["kind"], x["from"], x["to"] = "slide", 0, 1
            x["move"] = vec(c * (float(hi) - float(lo)) for c in x["axis"])
        elif isinstance(slide, list):
            x["kind"], x["from"], x["to"], x["move"] = "slide", 0, 1, vec(slide)
        else:
            x["kind"] = "turn"
            if "shut" in h:
                x["from"], x["to"] = float(h["shut"]), 0.0
            elif "closed" in h:
                x["from"], x["to"] = float(h["closed"]), float(open_ or 0)
            elif "min" in h and open_ is None:
                x["from"], x["to"] = float(h["min"]), float(h["max"])
            elif "down" in h:
                x["from"], x["to"] = 0.0, float(h["down"])
            elif open_ is None:
                x["from"], x["to"] = 0.0, float(h.get("max") or (360 if h.get("step") else 90))
            else:
                x["from"], x["to"] = float(lo), float(hi)
        x["small"] = bool(SMALL_LEVER.search(h["mesh"]))
        if h.get("step"):
            x["step"] = float(h["step"])
        # the same turn written for a second mesh (lamp glass, screen) = it goes along with the first
        same = next((o for o in out if o["kind"] == x["kind"] and o["at"] == at and o["axis"] == x["axis"] and o.get("from") == x.get("from") and o.get("to") == x.get("to") and o.get("move") == x.get("move") and x["kind"] != "spin"), None)
        if same and (h["mesh"] in same["with"] or not x["with"] and "on" not in x and x["kind"] != "slide"):
            if h["mesh"] not in same["with"]:
                same["with"].append(h["mesh"])
            continue
        out.append(x)
    for x in out:
        if x.pop("on", None):
            pass
    names = {x["mesh"]: x for x in out}
    for h in raw:  # "with": "Steer" (square): the one that carries takes it along
        if isinstance(h.get("with"), str) and h["with"] in names and h["mesh"] in names and h["mesh"] not in names[h["with"]]["with"]:
            names[h["with"]]["with"].append(h["mesh"])
    return out


def _boxes(m, hinges):
    out = []
    for c in list(m.get("colliders") or []) + [dict(h["collider"], mesh=h["mesh"]) for h in (m.get("hinges") if isinstance(m.get("hinges"), list) else []) or [] if h.get("collider")]:
        note, b = str(c.get("note") or ""), {}
        if "ramp" in c:  # one tilted box under the line from low to high
            r = c["ramp"]
            lo, hi, w, thick = r["low"], r["high"], float(r.get("width", 4)), 0.4
            d = [h - l for l, h in zip(lo, hi)]
            flat = math.hypot(d[0], d[2])
            long = math.sqrt(sum(x * x for x in d))
            yaw, pitch = math.atan2(-d[0], -d[2]), math.atan2(d[1], flat)
            up = [math.sin(yaw) * math.sin(pitch), math.cos(pitch), math.cos(yaw) * math.sin(pitch)]
            b = {"at": vec((l + h) / 2 - u * thick / 2 for l, h, u in zip(lo, hi, up)), "size": vec([w, thick, long]), "yaw": round(math.degrees(yaw), 3), "pitch": round(math.degrees(pitch), 3)}
        else:
            b = {"at": vec(c.get("at") or c["position"]), "size": vec(max(0.05, abs(float(x))) for x in c["size"])}
            for k in ("yaw", "pitch"):
                if c.get(k):
                    b[k] = float(c[k])
        on = c.get("part") or c.get("mesh")
        if on:
            b["mesh"] = on
        if re.search(r"bullets (may )?go through", note):
            b["through"] = True
        if "closed window" in note:
            b["pane"] = True
        out.append(b)
    return out


def _lamps(m):
    out = []
    for i, l in enumerate(m.get("lights") or []):
        d = l.get("dir") or l.get("aim")
        angle = float(l.get("angle") or 0)
        if str(l.get("kind", "")).lower() == "point":
            angle = 0
        if str(l.get("kind", "")).lower() == "view":
            out.append({"name": "Lens", "at": vec(l["at"]), "dir": vec(d or [0, 0, 1]), "view": True, "mesh": l.get("mesh")})
            continue
        out.append({"name": l.get("name") or f"Lamp{i + 1}", "at": vec(l["at"]), "dir": vec(d) if d else ([0, -1, 0] if angle else None), "angle": angle, "range": float(l.get("range") or 20),
                    "color": l.get("color") or [255, 220, 176], "bright": float(l.get("bright") or 1), "mesh": l.get("mesh"), "flicker": l.get("flicker"), "when": l.get("when")})
    return out


def _one(m, where, folder, pics, tell):
    """one model of one set in the common form"""
    n = m["name"]
    attr = {k: v for k, v in (m.get("attributes") or {}).items()}
    made = str(m.get("kind") or attr.get("Kind") or "metal").lower()
    hinges = _hinges(m)
    meshes = {}
    for k, h in m["meshes"].items():
        e = {"at": vec(h["offset"]), "size": vec(h["size"])}
        s = h.get("set")
        if s:
            e["set"] = s
            if h.get("color") or h.get("tint"):
                e["tint"] = h.get("tint") or h["color"]
            if h.get("alpha") or pics.get(s, {}).get("alpha"):
                e["alpha"] = True
            if h.get("glow") or h.get("screen"):
                e["glow"] = float(h.get("glow") or 1)
            if s not in pics:
                tell.append(f"{where}/{n}: the picture set {s} of {k} is not in models.json")
        else:
            e["col"] = h.get("color") or [120, 120, 120]
            e["mat"] = "Neon" if h.get("neon") or h.get("material") == "Neon" else h.get("material") or "SmoothPlastic"
            if h.get("rough") is not None and float(h["rough"]) <= 0.15 and e["mat"] == "SmoothPlastic":
                e["shine"] = 0.08
        if h.get("transparency"):
            e["tr"] = float(h["transparency"])
        meshes[k] = e
    breaks = m.get("breaks") or {}
    breaks = {k: "glass" for k in breaks} if isinstance(breaks, list) else dict(breaks)
    x = {"name": n, "where": where, "file": str((folder / m["file"]).relative_to(REPO)), "size": vec(m["size"]) if m.get("size") else None, "meshes": meshes, "solid": _boxes(m, hinges), "hinges": hinges,
         "lamps": _lamps(m), "made": made, "mat": MADE.get(made, "Metal"), "tags": [t for t in m.get("tags") or []], "breaks": breaks}
    for k in ("spots", "skins", "poses", "note", "hole", "castShadow", "pivot"):
        if m.get(k) is not None:
            x[k] = m[k]
    x["attr"] = {k: v for k, v in attr.items() if k not in ("Kind", "Seats", "Seat", "NoCollide") and isinstance(v, (int, float, str, bool))}
    seats = dict(attr.get("Seats") or {})
    if isinstance(attr.get("Seat"), list):
        seats[""] = attr["Seat"]
    if seats:
        x["seats"] = seats
    if attr.get("NoCollide") and not x["solid"]:
        x["solid"] = []
    used = {h["set"] for h in meshes.values() if h.get("set")} | {b for s in (m.get("skins") or {}).values() if isinstance(s, dict) for b in s.values() if isinstance(b, str)}
    x["pics"] = {s: {k: v for k, v in pics[s].items() if k != "files"} for s in sorted(used) if s in pics}
    x["picfiles"] = sorted({q for s in used if s in pics for q in pics[s]["files"]})
    return x


def read(troubles=None):
    """{name: model} of all sets in one form. troubles = a list that gets the lines of what is wrong"""
    out, tell = {}, troubles if troubles is not None else []
    for f in files():
        folder = f.parent
        try:
            d = json.loads(f.read_text())
        except (OSError, ValueError) as e:
            tell.append(f"{f.relative_to(CH1)} can not be read: {e}")
            continue
        where = folder.name if folder.parent.name == "models" else "film"
        pics = {}
        for s, v in {**(d.get("surfaces") or {}), **(d.get("textures") or {}), **(d.get("sets") or {})}.items():
            # a file of the set · "registered" = <set>_<letter> of the table · "asset:NAME" = that name of the table
            pics[s] = {k: (x[6:] if x.startswith("asset:") else f"{s}_{k}" if x == "registered" else Path(x).stem) for k, x in v.items() if k in LETTERS and isinstance(x, str)}
            pics[s]["files"] = [str((folder / x).relative_to(REPO)) for k, x in v.items() if k in LETTERS and isinstance(x, str) and not x.startswith("asset:") and x != "registered"]
            if v.get("alpha"):
                pics[s]["alpha"] = True
        models = d.get("models") or []
        models = [dict(m, name=n) for n, m in models.items()] if isinstance(models, dict) else models
        for m in models:
            n = m["name"]
            if m.get("planned"):
                continue
            if n in out:
                tell.append(f"the name {n} is there twice: {out[n]['where']} and {where}")
                out[n].setdefault("twice", [out[n]["where"]]).append(where)
                continue
            try:
                out[n] = _one(m, where, folder, pics, tell)
            except (KeyError, TypeError, ValueError, IndexError, AttributeError) as e:  # somebody is writing it right now, or found a new way to write it
                tell.append(f"{where}/{n} can not be read: {type(e).__name__} {e}")
    return out


def for_kit(props):
    """what goes into the build window: without the things only this file needs"""
    return {n: {k: v for k, v in p.items() if k not in ("picfiles", "file", "note", "pivot")} for n, p in props.items()}


# ---------------------------------------------------------------- into the table
def md5(f):
    return hashlib.md5(f.read_bytes()).hexdigest()[:12]


def register(want=(), take=False, quiet=False):
    import assets
    bad = []
    props = read(bad)
    chosen = [p for p in props.values() if not want or p["name"] in want or p["where"] in want]
    todo, seen, foreign, stems = [], set(), [], {}
    t = Table()
    mine = json.loads(core.IDS_MINE.read_text()) if core.IDS_MINE.exists() else {}
    for p in chosen:
        for i, file in enumerate([p["file"], *p["picfiles"]]):
            f = REPO / file
            if file in seen:
                continue
            seen.add(file)
            n = f.stem
            if n in stems and stems[n] != file:
                bad.append(f"two files with the name {n}: {stems[n]} and {file}: only the first one is in the table")
                continue
            stems[n] = file
            if not f.exists():
                bad.append(f"{p['where']}/{p['name']}: {f.name} is missing")
                continue
            e, sha = t.d.get(n), md5(f)
            if e and e.get("sha") == sha and e["file"] == file and (not e.get("meshes") or all(f"{n}/{k}" in t.d for k in e["meshes"])):
                continue
            if e and e["file"] != file and not str(e["file"]).startswith("arena/ch1/" + ("models" if p["where"] != "film" else "film")):
                bad.append(f"the name {n} belongs to {e['file']} already, {file} is left out")
                continue
            if e and n in t.other and n not in mine and not take:
                foreign.append((n, sha, e))
                continue
            todo.append((n, f, sha))
    new = changed = 0
    if not want:  # files that were renamed or thrown away by their set
        named = {q for p in props.values() for q in [p["name"], *(v for s in p["pics"].values() for k, v in s.items() if k in LETTERS)]}
        old = [n for n, e in mine.items() if e.get("fake") and "/" not in n and str(e["file"]).startswith(("arena/ch1/models/", "arena/ch1/film/")) and n not in named and not (REPO / e["file"]).exists()]
        for n in old:
            assets.remove(n)
        if old and not quiet:
            print(f"out of the table, their files are gone: {', '.join(old[:8])}{' ...' if len(old) > 8 else ''}")
    if todo:
        new = sum(n not in t.d for n, _, _ in todo)
        changed = len(todo) - new
        for k in range(0, len(todo), 40):  # in small bites: others want to write too
            try:
                assets.add([f for _, f, _ in todo[k:k + 40]])
            except Trouble as e:  # one broken file must not stop the others
                for n, f, _ in todo[k:k + 40]:
                    try:
                        assets.add([f])
                    except (Trouble, ValueError, KeyError, IndexError) as e:
                        bad.append(f"{f.relative_to(REPO)}: {e}")
        with Table() as t:
            for n, f, sha in todo:
                if n in t.d:
                    t.d[n]["sha"] = sha
    stale = [n for n, sha, e in foreign if e.get("sha") and e["sha"] != sha]
    if stale:
        bad.append(f"changed, but another computer has them in its table (run it there, or --take): {', '.join(stale[:12])}{' ...' if len(stale) > 12 else ''}")
    filled, lost = assets.fill()
    bad += [f"not in the store: {x}" for x in lost if any(x.startswith(p["name"]) for p in chosen)]
    if not quiet:
        print(f"{len(props)} finished models in {len(set(p['where'] for p in props.values()))} sets, {sum(len(p['meshes']) for p in props.values())} meshes. New {new}, changed {changed}, of other computers {len(foreign)}. {filled} files into the store")
        for x in dict.fromkeys(bad):
            print("  !", x)
    return bad


# ---------------------------------------------------------------- does the file fit the numbers?
def check(want=()):
    import meshes
    import numpy as np
    bad, gone = [], {}
    props = read(bad)
    n = 0
    for p in props.values():
        if want and p["name"] not in want and p["where"] not in want:
            continue
        n += 1
        f = REPO / p["file"]
        if not f.exists():
            bad.append(f"{p['where']}/{p['name']}: no file {f.name}")
            continue
        for q in p["picfiles"]:
            if not (REPO / q).exists():
                gone.setdefault((p["where"], Path(q).name), []).append(p["name"])
        try:
            parts = {x["name"]: x for x in meshes.read_fbx(f)}
        except (ValueError, IndexError, KeyError) as e:
            bad.append(f"{p['where']}/{p['name']}: {f.name} can not be read ({e}), {f.stat().st_size} bytes")
            continue
        for k in set(parts) ^ set(p["meshes"]):
            bad.append(f"{p['where']}/{p['name']}: mesh {k} is only in the {'file' if k in parts else 'json'}")
        for k in set(parts) & set(p["meshes"]):
            lo, hi = meshes.box(parts[k]["pos"])
            size, at, j = hi - lo, (hi + lo) / 2, p["meshes"][k]
            ds, da = float(np.abs(size - j["size"]).max()), float(np.abs(at - j["at"]).max())
            if ds > 0.02 + 0.01 * max(j["size"]) or da > 0.02 + 0.01 * max(map(abs, j["at"])):
                flip = float(np.abs(at * np.array([-1, 1, -1]) - j["at"]).max()) < 0.02 + 0.01 * max(map(abs, j["at"]))
                bad.append(f"{p['where']}/{p['name']}/{k}: file says size {np.round(size, 2).tolist()} at {np.round(at, 2).tolist()}, json says {np.round(j['size'], 2).tolist()} at {np.round(j['at'], 2).tolist()}{' (turned by 180 degrees)' if flip and da > 0.03 else ''}")
            uv = parts[k]["uv"]
            if j.get("set") and float(np.ptp(uv.reshape(-1, 2), axis=0).max()) < 1e-6:
                bad.append(f"{p['where']}/{p['name']}/{k}: has pictures but no UV")
        for h in p["hinges"]:
            if h["mesh"] not in p["meshes"]:
                bad.append(f"{p['where']}/{p['name']}: hinge for {h['mesh']}, there is no such mesh")
        for b in p["solid"]:
            if b.get("mesh") and b["mesh"] not in p["meshes"]:
                bad.append(f"{p['where']}/{p['name']}: box for {b['mesh']}, there is no such mesh")
    bad += [f"{w}: no picture {q}, {len(l)} models wear it ({', '.join(l[:3])}{' ...' if len(l) > 3 else ''})" for (w, q), l in sorted(gone.items())]
    print(f"{n} models looked at, {len(dict.fromkeys(bad))} things wrong")
    for x in dict.fromkeys(bad):
        print("  !", x)
    return bad


# ---------------------------------------------------------------- pictures out of the engine
STAGE = """
local K = require(game:GetService("ServerStorage").BuildKit)
local L = game:GetService("Lighting")
for _, c in L:GetChildren() do c:Destroy() end
workspace:FindFirstChild("Baseplate"):Destroy()
if workspace:FindFirstChild("Show") then workspace.Show:Destroy() end
local s = Instance.new("Folder") s.Name = "Show" s.Parent = workspace
local night = %s
L.LightingStyle, L.PrioritizeLightingQuality, L.GlobalShadows = Enum.LightingStyle.Realistic, true, true
L.ClockTime = if night then 0 else 13.5
L.GeographicLatitude = 38
L.Brightness, L.ExposureCompensation = if night then 0.4 else 2.6, if night then 0.5 else 0
L.Ambient, L.OutdoorAmbient = if night then Color3.fromRGB(18, 20, 28) else Color3.fromRGB(96, 98, 104), if night then Color3.fromRGB(26, 30, 42) else Color3.fromRGB(140, 142, 148)
L.EnvironmentDiffuseScale, L.EnvironmentSpecularScale = if night then 0.2 else 0.8, 0.6
local f = K.new("Part", s, { Name = "Floor", Anchored = true, Size = Vector3.new(400, 1, 400), Position = Vector3.new(0, -0.5, 0), Color = Color3.fromRGB(122, 120, 116), Material = Enum.Material.Concrete })
_G.ShowFloor = f
"""
ONE = """
local K = require(game:GetService("ServerStorage").BuildKit)
local s = workspace.Show
if s:FindFirstChild("Now") then s.Now:Destroy() end
local m = K.prop(%s, game:GetService("HttpService"):JSONDecode(%s))
m.Name = "Now"
m.Parent = s
local cf, size = m:GetBoundingBox()
local low = cf.Position.Y - size.Y / 2
m:PivotTo(m:GetPivot() + Vector3.new(0, 0.001 - low, 0))
cf, size = m:GetBoundingBox()
for _, o in s:GetChildren() do if o.Name == "Lamp" then o:Destroy() end end
local r = math.max(size.Magnitude, 0.6)
if %s then
	local function lamp(at, color, bright)
		local p = K.new("Part", s, { Name = "Lamp", Anchored = true, Transparency = 1, CanCollide = false, Size = Vector3.one * 0.2, Position = at })
		K.new("PointLight", p, { Range = math.min(60, r * 4 + 10), Brightness = bright, Color = color, Shadows = true })
	end
	lamp(cf.Position + Vector3.new(r * 0.9, r * 0.9, r * 1.1), Color3.fromRGB(255, 214, 160), 2.2)
	lamp(cf.Position + Vector3.new(-r * 1.2, r * 0.5, r * 0.6), Color3.fromRGB(120, 150, 210), 0.8)
end
local n = 0
for _, d in m:GetDescendants() do if d:IsA("BasePart") then n += 1 end end
return { cf.Position.X, cf.Position.Y, cf.Position.Z, size.X, size.Y, size.Z, n }
"""


def show(out, names, night=False, options=None, size="320x240", look="light", back=False):
    """pictures of props out of the engine -> one sheet"""
    import build, play
    from PIL import Image
    props = read()
    for n in names:
        if n not in props:
            raise Trouble(f"no finished model {n} (models.py list)")
    register([n for n in names], quiet=True)
    out, tmp = Path(out).resolve(), core.RUNS / f"show_{time.strftime('%H%M%S')}"
    tmp.mkdir(parents=True, exist_ok=True)
    out.parent.mkdir(parents=True, exist_ok=True)
    extra = {"RUSTUDIO_CORE_SCRIPTS": "0", **play.LOOKS[look]}
    if look != "best":
        import assets
        extra["RUSTUDIO_LOCAL_ASSETS"] = str(assets.small())
    pics, notes, tries = [], [], 0
    todo = list(names)
    while todo and tries < 6:  # a fresh window for every 14 models: the pictures of all of them together need too much memory
        try:
            with core.Window(build.BUILD / "base.rbxlx", kind="render", size=size, who=f"models show {len(todo)}", args=["--fixed-dt", "1/30"], extra=extra) as w:
                build.kit(w, Table().d, props)
                w.lua(build.HEAD + (build.BUILD / "00_settings.lua").read_text())
                w.lua(STAGE % str(night).lower())
                for n in todo[:14]:
                    try:
                        _, b = w.lua(ONE % (build.quote(n), build.quote(json.dumps(options or {})), str(night).lower()))
                    except core.LuaError as e:
                        notes.append(f"{n}: {str(e)[:300]}")
                        todo.remove(n)
                        continue
                    x, y, z, sx, sy, sz, count = b[0] if isinstance(b[0], list) else b
                    r = max(0.5, math.sqrt(sx * sx + sy * sy + sz * sz) / 2)
                    fov = 32
                    d = r / math.sin(math.radians(fov / 2)) * 0.98
                    yaw, pitch = math.radians(205 if back else 28), math.radians(20)
                    if "vehicle" in props[n]["tags"]:  # they look along -z
                        yaw += math.pi
                    cam = [x + d * math.sin(yaw) * math.cos(pitch), y + d * math.sin(pitch), z + d * math.cos(yaw) * math.cos(pitch)]
                    w.call("set_camera", {"position": cam, "yaw": math.degrees(yaw), "pitch": -math.degrees(pitch), "fov": fov})
                    w.lua("task.wait(0.35)")
                    f = tmp / f"{n}.png"
                    w.call("screenshot", {"path": str(f)})
                    pics.append(f)
                    todo.remove(n)
                    print(f"  {n}: {sx:.1f} x {sy:.1f} x {sz:.1f}, {int(count)} parts", flush=True)
                told = w.lua("return table.concat(require(game:GetService('ServerStorage').BuildKit).lines(), '\\n')")[1]
                notes += [x for x in str(told[0] if told else "").split("\n") if x.startswith("!!")]
        except (OSError, Trouble, ValueError) as e:  # most of the time: the machine ran out of memory
            tries += 1
            core.say(f"[show] the window is gone ({type(e).__name__}), a new one")
    if pics:
        play.sheet(pics, out, width=1600, labels=[f.stem for f in pics])
        print(out)
    for x in notes:
        print("  !", x)
    return out


def main():
    p = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    q = p.add_subparsers(dest="do", required=True)
    a = q.add_parser("register")
    a.add_argument("want", nargs="*")
    a.add_argument("--take", action="store_true")
    a = q.add_parser("list")
    a.add_argument("word", nargs="?", default="")
    a = q.add_parser("check")
    a.add_argument("want", nargs="*")
    a = q.add_parser("show")
    a.add_argument("out")
    a.add_argument("names", nargs="+")
    a.add_argument("--night", action="store_true")
    a.add_argument("--back", action="store_true", help="seen from behind")
    a.add_argument("--pose", action="append", default=[], metavar="HINGE=0..1")
    a.add_argument("--skin")
    a.add_argument("--solid", action="store_true", help="shows the invisible boxes")
    a.add_argument("--size", default="320x240")
    a.add_argument("--look", default="light")
    a = p.parse_args()
    if a.do == "register":
        register(a.want, a.take)
        return 0  # a missing file is told, it is no reason to stop a loop
    if a.do == "check":
        return 1 if check(a.want) else 0
    if a.do == "show":
        o = {}
        if a.pose:
            o["pose"] = {k: float(v) for k, v in (x.split("=") for x in a.pose)}
        if a.skin:
            o["skin"] = a.skin
        if a.solid:
            o["see"] = True
        show(a.out, a.names, a.night, o, a.size, a.look, a.back)
        return 0
    for n, m in sorted(read().items(), key=lambda x: (x[1]["where"], x[0])):
        if a.word.lower() in (n + " " + m["where"]).lower():
            s = m["size"] or [0, 0, 0]
            more = [f"hinges {' '.join(h['mesh'] for h in m['hinges'])}"] if m["hinges"] else []
            more += [f"lamps {len(m['lamps'])}"] if m["lamps"] else []
            more += [f"{k} {' '.join(m[k])}" for k in ("skins", "poses", "spots") if m.get(k)]
            print(f"{m['where']:7} {n:22} {s[0]:5.1f} x {s[1]:5.1f} x {s[2]:5.1f}  " + " · ".join(more))
    return 0


if __name__ == "__main__":
    try:
        sys.exit(main())
    except Trouble as e:
        print("ERROR", e)
        sys.exit(2)
