#!/usr/bin/env python3
"""build.py OUT.rbxl [--dev] [--map NAME] [--phone] [--fresh] : the whole game place out of the sources, by one command.

  --dev        test tools go in too (dev/: GunTuner, BugReport, Fly, soldiers on the test ground)
  --map NAME   only this map, and the game starts right in it, without the menu (NAME as in build/manifest.txt, "none" = the empty ground)
  --phone      our meshes and pictures lie inside the file: for Rustudio on the iPhone, nothing has to be uploaded (tools/phone.py). New sounds stay silent
  --real       for real Roblox: the true sizes of the uploaded meshes go into the file (tools/native.py). WITHOUT IT EVERYTHING IS A GIANT SHAPE THERE. Not for tests here: our store holds small meshes
  --fresh      forget the cache, run every step
Runs the steps of build/manifest.txt in an edit window without a screen. What a step with makes=... built is kept: next time it is only
put in again, unless the step, its data or an asset it uses has changed. Comes out the same every time.
"""
import argparse, base64, glob, hashlib, json, os, re, sys, time
from pathlib import Path

sys.path.insert(0, str(Path(__file__).parent))
import core, assets
from core import CH1, REPO, SCRATCH, Table, Trouble, LuaError

BUILD, CACHE = CH1 / "build", SCRATCH / "cache/build"
PLACES = {"shared": (["ReplicatedStorage"], "ModuleScript"), "client": (["StarterPlayer", "StarterPlayerScripts"], "LocalScript"),
          "server": (["ServerScriptService"], "Script"), "missions": (["ReplicatedStorage", "Missions"], "ModuleScript"),
          "gui": (["StarterGui", "MainMenu"], "LocalScript")}


def listen(name, src):
    """SOUND_LOG=1: the place writes down every sound: SND second kind name loudness where, and what was asked for and stayed silent (tests/sounds.py reads it). Never for a place that is published"""
    def wrap(what, fn, body):
        return f"\ndo local old = {what}.{fn} {what}.{fn} = function(...) local a, r, n = {{ ... }}, old(...) {body} return r, n end end\n"
    out = lambda text, more: text[: text.rindex("return ")] + more + text[text.rindex("return "):]
    if name == "Mix":
        src = out(src, wrap("Mix", "at", """local p = D.pack[a[2]]
            local where = a[1] == nil and "me" or typeof(a[1]) == "Instance" and a[1].Name or type(a[1]) == "string" and a[1] or "spot"
            local to = a[1] ~= nil and find(a[1])
            to = to and spot(to)
            local far = to and math.floor((to - workspace.CurrentCamera.CFrame.Position).Magnitude) or 0
            print(string.format("SND %.2f %s %s %.2f %s %d", os.clock(), r and "at" or not p and "NONAME" or not url(p.file) and "NOFILE" or a[1] ~= nil and not to and "NOPLACE" or "far", tostring(a[2]), r and r.Volume or 0, (string.gsub(where, "%s", "_")), far))"""))
        src = out(src, wrap("Mix", "make", """print(string.format("SND %.2f %s %s", os.clock(), r and "loop" or D.loop[a[1]] and "NOFILE" or "NONAME", tostring(a[1])))"""))
        src = out(src, wrap("Mix", "music", """print(string.format("SND %.2f music %s", os.clock(), (string.gsub(tostring(a[1]), "%s", "_"))))"""))
    elif name == "GunSounds":
        for fn, k in (("play", 1), ("at", 2), ("film", 1), ("shot", 1)):
            src = out(src, wrap("GunSounds", fn, f"""print(string.format("SND %.2f %s %s", os.clock(), LIST[a[{k}]] and "gun" or "gun?", tostring(a[{k}])))"""))
    elif name == "Steps":
        for fn in ("mine", "npc", "at", "shards"):
            src = out(src, wrap("Steps", fn, f"""print(string.format("SND %.2f step {fn}", os.clock()))"""))
    elif name == "Voice":
        src = src.replace("local function sound(t, v, o)\n", """local function sound(t, v, o)\n\tprint(string.format("SND %.2f voice %s %s", os.clock(), tostring(t.id or v.file), url(v.file) and v.file or "NOFILE"))\n""", 1)
    elif name == "City":
        src = src.replace("local function fire(e, name, n, to, loud)\n", """local function fire(e, name, n, to, loud)\n\tprint(string.format("SND %.2f %s %s", os.clock(), D.pack[name] and "city" or "NONAME", tostring(name)))\n""", 1)
    elif name == "MissionClient":
        src = src.replace("\tlocal fn = SHOW[word]\n", """\tlocal fn = SHOW[word]\n\tprint(string.format("SND %.2f DO %s %s %s", os.clock(), tostring(word), (string.gsub(tostring(a[2]), "%s", "_")), (string.gsub(tostring(a[3]), "%s", "_"))))\n""", 1)
    elif name == "Use":
        src = src.replace("function Use.reached(id)", """function Use.reached(id)\n\tprint(string.format("SND %.2f USE %s %s", os.clock(), tostring(id), all[id] and string.gsub(tostring(all[id].word or all[id].verb or all[id].text), "%s", "_") or ""))\n\t""", 1)
    return src


def scripts(dev=False, menu=True):
    """[{file, parent, class, name, source, off}] of src/ (and dev/). Name.lua = ModuleScript, Name.client.lua, Name.server.lua. First line `--@off why` = built in, but switched off, `--@in StarterGui.Name` = put it there"""
    out = []
    folders = [(CH1 / "src" / k, k) for k in PLACES] + ([(CH1 / "dev", "dev")] if dev else [])
    for top, kind in folders:
        for f in sorted(top.rglob("*.lua")):
            if kind == "gui" and not menu or kind == "missions" and f.name.startswith("LAB") and not dev:
                continue
            m = re.match(r"(.+?)(\.client|\.server)?\.lua$", f.name)
            cls = {".client": "LocalScript", ".server": "Script"}.get(m[2], "ModuleScript")
            if kind == "dev":
                if f.parent != top:
                    continue
                parent = PLACES["client"][0] if m[2] == ".client" else PLACES["server"][0] if m[2] == ".server" else None
                if parent is None:
                    continue
            else:
                parent = PLACES[kind][0] + list(f.parent.relative_to(top).parts)
            src = f.read_text()
            if os.environ.get("SOUND_LOG"):
                src = listen(f.stem.split(".")[0], src)
            home = re.match(r"--@in ([\w.]+)", src)  # first line `--@in StarterGui.BugReport` = put it there
            if home:
                parent = home[1].split(".")
            off = re.match(r"--@off ?(.*)", src)
            if cls != "ModuleScript" and kind != "gui" or kind == "gui" and cls == "LocalScript":  # the base points first (src/shared/Pivots.lua). On the first line of code, so every line keeps its number
                at = src.index("\n") + 1 if src.startswith("--!") else 0
                src = src[:at] + 'require(game:GetService("ReplicatedStorage"):WaitForChild("Pivots")) ' + src[at:]
            if os.environ.get("PROFILE"):  # a place that counts what every script costs per frame: tools/profile.lua
                if m[1] == "Pivots":
                    out.append({"file": "tools/profile.lua", "parent": parent, "class": "ModuleScript", "name": "Prof", "source": (CH1 / "tools/profile.lua").read_text(), "off": None})
                src = src.replace('game:GetService("RunService")', f'require(game:GetService("ReplicatedStorage"):WaitForChild("Prof"))("{m[1]}")')
            out.append({"file": str(f.relative_to(CH1)), "parent": parent, "class": cls, "name": m[1], "source": src, "off": (off[1].strip() or "no reason given") if off else None})
    seen = {}
    for s in out:
        k = ("/".join(s["parent"]), s["name"])
        if k in seen:
            raise Trouble(f"two scripts with the same place and name: {seen[k]} and {s['file']}")
        seen[k] = s["file"]
    return out


class Step:
    def __init__(s, line):
        w = line.split()
        s.file, s.name = BUILD / w[0], w[0]
        s.flags, s.data = {}, []
        for x in w[1:]:
            if "/" in x and "=" not in x:
                s.data.append(x)
            elif x != "-":
                k, _, v = x.partition("=")
                s.flags[k] = v or True
        if not s.file.exists():
            raise Trouble(f"build/manifest.txt names {s.name}, the file is not there")
        s.makes = str(s.flags["makes"]).split(",") if "makes" in s.flags else []

    def files(s):
        """{name for K.data: text}"""
        out = {}
        for d in s.data:
            fixed = d.split("*")[0].rsplit("/", 1)[0]
            found = sorted(glob.glob(str(REPO / d)))
            if not found:
                raise Trouble(f"{s.name}: no data file {d}")
            for f in found:
                key = str(Path(f).relative_to(REPO / fixed)) if "*" in d else Path(f).name
                out[key] = Path(f).read_text()
        return out


def manifest():
    lines = {}
    for l in (BUILD / "manifest.txt").read_text().splitlines():
        if l.strip() and not l.startswith(("#", "<<<<", "====", ">>>>")):
            name = l.split()[0]
            if name in lines:  # two lines for one step: a merge of two computers. The later one counts
                core.say(f"[build] build/manifest.txt names {name} twice, the later line counts")
            lines[name] = l
    return [Step(l) for l in lines.values()]


def sha(*x):
    h = hashlib.sha1()
    for t in x:
        h.update(t if isinstance(t, bytes) else str(t).encode())
        h.update(b"\0")
    return h.hexdigest()[:20]


def friendly(text, name):
    return text.replace("mcp:", name + ":")


HEAD = 'local K = require(game:GetService("ServerStorage").BuildKit) '
TAKE = """local out = Instance.new("Folder")
for i, path in game:GetService("HttpService"):JSONDecode([==[%s]==]) do
	local o = game
	for w in string.gmatch(path, "[^%%.]+") do o = if o == game then game:GetService(w) else o:FindFirstChild(w) if not o then error(path .. " was not made") end end
	local c = o:Clone() c:SetAttribute("BuildPath", path) c.Parent = out
end
local b = game:GetService("SerializationService"):SerializeInstancesAsync({ out })
return buffer.tostring(game:GetService("EncodingService"):Base64Encode(b))"""
PUT = """local b = game:GetService("EncodingService"):Base64Decode(buffer.fromstring(_G.BUILD_MODEL)) _G.BUILD_MODEL = nil
local top = game:GetService("SerializationService"):DeserializeInstancesAsync(b)[1]
for _, o in top:GetChildren() do
	local path = o:GetAttribute("BuildPath") o:SetAttribute("BuildPath", nil)
	local p = game
	local words = string.split(path, ".")
	for i = 1, #words - 1 do p = if p == game then game:GetService(words[i]) else p:FindFirstChild(words[i]) or K.folder(p, words[i]) end
	local old = p:FindFirstChild(words[#words]) if old then old:Destroy() end
	o.Parent = p
end"""


def kit(w, table, props=None, flags="{}"):
    """puts the helpers K into an edit window"""
    import models
    props = models.read() if props is None else props
    text = lambda n: quote((BUILD / n).read_text())
    w.lua("local m = Instance.new('ModuleScript') m.Name = 'BuildKit' m.Source = " + text("kit.lua") + " local x = Instance.new('ModuleScript') x.Name = 'MapKit' x.Source = " + text("mapkit.lua") + " x.Parent = m "
          "local y = Instance.new('ModuleScript') y.Name = 'PropKit' y.Source = " + text("propkit.lua") + " y.Parent = m m.Parent = game:GetService('ServerStorage')\n"
          "require(m).start(game:GetService('HttpService'):JSONDecode(" + quote(json.dumps(table)) + "))\n"
          "_G.BUILD_PROPS = " + quote(json.dumps(models.for_kit(props))) + f" _G.BUILD_FLAGS = {flags}")


def build(out, dev=False, only=None, fresh=False, quiet=False, wait=1200, phone=False, opened=False, real=False, tools=False):
    t0 = time.time()
    table = Table().d
    lost = assets.missing()
    if lost:
        _, bad = assets.fill(only=lost)
        if bad:
            core.say(f"[build] {len(bad)} assets have no source file any more: " + "; ".join(x.split(":")[0] for x in bad[:6]))
    steps = manifest()
    maps = [s.flags["map"] for s in steps if "map" in s.flags]
    if only and only != "none" and only not in maps:
        raise Trouble(f"--map {only}: the manifest knows {', '.join(maps) or 'no map'} (and none)")
    steps = [s for s in steps if (dev or "dev" not in s.flags) and ("map" not in s.flags or not only or s.flags["map"] == only) and not (only and "menu" in s.flags)]
    kit_text, mapkit, propkit, base = (BUILD / "kit.lua").read_text(), (BUILD / "mapkit.lua").read_text(), (BUILD / "propkit.lua").read_text(), BUILD / "base.rbxlx"
    import models
    props = models.for_kit(models.read())
    CACHE.mkdir(parents=True, exist_ok=True)
    used_hash = lambda names: sha(*[n + (json.dumps(props.get(n[5:])) + propkit if n.startswith("prop:") else json.dumps(table.get(n))) for n in sorted(names)])
    keys, lines, times = {}, [], []
    with core.Window(base, who="build " + Path(out).name, wait=wait, seat="build") as w:
        t1 = time.time()
        kit(w, table, props, f"{{ dev = {str(dev).lower()}, opened = {str(opened).lower()}, tools = {str(tools).lower()}, map = {quote(only) if only else 'nil'} }}")
        more = []
        for s in steps:
            t = time.time()

            def failed(why):
                """one broken step must not stop everybody: say so, take the last good one, go on"""
                last = CACHE / f"last_{s.name}.b64"
                if s.makes and last.exists():
                    w.lua("_G.BUILD_MODEL = " + quote(last.read_text()))
                    w.lua(HEAD + PUT)
                    why += "\n          (the last good " + ", ".join(s.makes) + " is in the place instead)"
                more.append(f"step {s.name} stopped: {why}")
                keys[s.name] = "failed"
                times.append(f"{s.name.split('.')[0]} FAILED")
            try:
                code, data = s.file.read_text(), s.files()
            except Trouble as e:
                failed(str(e))
                continue
            if s.name.startswith("90_scripts"):
                data["scripts"] = json.dumps(scripts(dev, not only))
            mark = sha(kit_text, mapkit if s.data and any("catalog.json" in d for d in s.data) or "map" in s.flags else "", code, *[k + v for k, v in sorted(data.items())], *[keys.get(a, "") for a in str(s.flags.get("after", "")).split(",")])
            keys[s.name] = mark
            meta, how = CACHE / f"{mark}.json", "built"
            if s.makes and not fresh and meta.exists():
                m = json.loads(meta.read_text())
                f = CACHE / f"{mark}_{used_hash(m['used'])}.b64"
                keys[s.name] = f.stem
                if f.exists():
                    w.lua("_G.BUILD_MODEL = " + quote(f.read_text()))
                    w.lua(HEAD + PUT)
                    lines += [f"{s.name}: {x}" for x in m["lines"]]
                    how = "kept"
            if how == "built":
                w.lua("_G.BUILD_DATA = {}\n" + "\n".join(f"_G.BUILD_DATA[ {quote(k)} ] = {quote(v)}" for k, v in data.items()) + "\n" + HEAD + "K.used = {}")
                try:
                    try:
                        printed, _ = w.lua(HEAD + code)
                    except LuaError as e:
                        if "models.py register" not in str(e):
                            raise
                        gone = [n for n, p in props.items() if n not in table or any(f"{n}/{k}" not in table for k in p["meshes"])]
                        core.say(f"[build] {len(gone)} new models come into the table first")
                        models.register(gone, quiet=True)
                        table.update(Table().d)
                        w.lua(HEAD + "K.start(game:GetService('HttpService'):JSONDecode(" + quote(json.dumps(table)) + ")) K.lines()")
                        printed, _ = w.lua(HEAD + code)
                except LuaError as e:
                    failed(friendly(str(e), "build/" + s.name))
                    continue
                _, back = w.lua(HEAD + "local u = {} for n in K.used do table.insert(u, n) end return game:GetService('HttpService'):JSONEncode({ lines = K.lines(), used = u })")
                m = json.loads(back[0])
                m["used"] = m["used"] or []
                m["lines"] = [friendly(x, s.name) for x in printed] + (m["lines"] or [])
                lines += [f"{s.name}: {x}" for x in m["lines"]]
                if s.makes:
                    try:
                        _, back = w.lua(TAKE % json.dumps(s.makes))
                    except LuaError as e:
                        failed(str(e))
                        continue
                    f = CACHE / f"{mark}_{used_hash(m['used'])}.b64"
                    f.write_text(back[0])
                    (CACHE / f"last_{s.name}.b64").write_text(back[0])
                    meta.write_text(json.dumps(m))
                    keys[s.name] = f.stem
            times.append(f"{s.name.split('.')[0]} {time.time() - t:.1f}{'' if how == 'built' else ' (kept)'}")
        if only:
            w.lua(f"workspace:SetAttribute('StartMap', {quote(only)})")
        t2 = time.time()
        _, back = w.lua(HEAD + (BUILD / "check.lua").read_text())
        report = json.loads(back[0])
        w.lua("game:GetService('ServerStorage').BuildKit:Destroy() _G.BUILD_DATA, _G.BUILD_PROPS = nil, nil")
        w.lua("for _, m in game:GetDescendants() do if m:IsA('Model') and not m:IsA('WorldRoot') and not m.PrimaryPart then m.WorldPivot = m:GetPivot() end end")
        # real Roblox forgets these pivots and takes the middle of the model: they lie in the attribute Piv once more, src/shared/Pivots.lua sets them. PIVOT_TEST=1 makes a place that is as wrong as Roblox
        _, back = w.lua("""local tags, n = game:GetService("CollectionService"), 0
            for _, m in game:GetDescendants() do
                if m:IsA("Model") and not m:IsA("WorldRoot") and not m.PrimaryPart and m:FindFirstChildWhichIsA("BasePart", true) then
                    local p, b = m:GetPivot(), m:GetBoundingBox()
                    if (p.Position - b.Position).Magnitude > 0.003 or p.LookVector.Z > -0.99999 or p.UpVector.Y < 0.99999 then
                        m:SetAttribute("Piv", p) tags:AddTag(m, "Piv") n += 1
                        if %s then m.WorldPivot = CFrame.new(b.Position) end
                    end
                end
            end return n""" % ("true" if os.environ.get("PIVOT_TEST") else "false"))
        print(f"  {back[0]} models keep their base point in Piv")
        # only the colour of things: their other three pictures were most of the download, a phone on a bad line saw white things without skin for minutes (29 Dec 2026). Guns in his hand keep all of them
        w.lua("""for _, s in game:GetDescendants() do
            if s:IsA("SurfaceAppearance") then
                local way = s:GetFullName()
                if not (string.find(way, "Viewmodel") or string.find(way, "ReplicatedStorage.Guns.") or string.find(way, "HeldThings")) then
                    s.NormalMap, s.RoughnessMap, s.MetalnessMap = "", "", ""
                end
            end
        end""")
        # Roblox only lets a game load what lies in the file as an object. A number that only a script knows is refused ("Requester does not have permission", seen on the owner's phone):
        # so every picture and sound the scripts name lies here once more
        _, back = w.lua("""local all, out = {}, {}
            for _, o in game:GetDescendants() do
                if o:IsA("LuaSourceContainer") then for n in string.gmatch(o.Source, "%d+") do if #n >= 9 then all[n] = true end end end
            end
            for n in all do table.insert(out, n) end
            return game:GetService("HttpService"):JSONEncode(out)""")
        kinds = {str(e["id"]): e["kind"] for e in table.values()}
        said = sorted(i for i in json.loads(back[0]) if kinds.get(i) in ("image", "sound"))
        w.lua("""local box = Instance.new("Folder") box.Name = "Own" box.Parent = game:GetService("ReplicatedStorage")
            for _, e in game:GetService("HttpService"):JSONDecode([==[%s]==]) do
                local o = Instance.new(e[2] == "sound" and "Sound" or "Decal")
                o.Name = e[1]
                o[e[2] == "sound" and "SoundId" or "Texture"] = "rbxassetid://" .. e[1]
                o.Parent = box
            end""" % json.dumps([[i, kinds[i]] for i in said]))
        lines.append(f"Own: {len(said)} pictures and sounds that only scripts name lie in the file now")
        if phone:
            import phone as box
            told, bad = box.embed(w, table)
            lines += told
            more += bad
        out = Path(out).resolve()
        out.parent.mkdir(parents=True, exist_ok=True)
        tmp = out.with_name(out.stem + ".building.rbxl")
        w.call("save_place", {"file": str(tmp)})
        t3 = time.time()
    problems = list(report["problems"] or []) + more
    ids = {}
    for n, e in table.items():
        ids[str(e["id"])] = n
    for i, where in (report["ids"] or {}).items():
        if i not in ids:
            problems.append(f"asset {i} is not in assets/ids.json, used by {where}")
        elif not assets.there(i):
            problems.append(f"asset {ids[i]} ({i}) is not in the store, used by {where}")
    for s in scripts(dev, not only):  # numbers typed into scripts
        for i in sorted(set(re.findall(r"rbxassetid://(\d{5,16})\b|\b(\d{12,16})\b", re.sub(r'mouth = "\d*"', "", s["source"])))):
            i = i[0] or i[1]
            if i not in ids:
                problems.append(f"{s['file']}: asset {i} is not in assets/ids.json")
    if real:
        import native
        n, lost = native.patch(tmp)
        lines.append(f"native: {n} meshes have their true size now")
        problems += [f"native: nobody knows the true size of mesh {ids.get(k, k)}: ch1-meshes.yml, then native.py read" for k in lost]
    os.replace(tmp, out)
    if not quiet:
        for l in lines:
            print(" ", l)
        print(f"{out}  {out.stat().st_size / 1e6:.1f} MB  fingerprint {hashlib.sha1(out.read_bytes()).hexdigest()[:10]}")
        print(f"  {report['text']}")
        print(f"  {time.time() - t0:.1f} s: start {t1 - t0:.1f}, " + ", ".join(times) + f", check {t3 - t2:.1f}")
        for p in problems[:40]:
            print("  PROBLEM", p)
        if len(problems) > 40:
            print(f"  ... and {len(problems) - 40} more")
    return problems


def quote(text):
    """a Luau long string that can hold anything"""
    n = 0
    while "]" + "=" * n + "]" in text or text.endswith("]" + "=" * n):
        n += 1
    e = "=" * n
    return f"[{e}[\n{text}]{e}]"


def main():
    p = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    p.add_argument("out")
    p.add_argument("--dev", action="store_true")
    p.add_argument("--map")
    p.add_argument("--phone", action="store_true")
    p.add_argument("--fresh", action="store_true")
    p.add_argument("--open", action="store_true", help="for the owner's tests: every mission can be picked from the start. Never for the published game")
    p.add_argument("--tools", action="store_true", help="with the BUG and REPORT buttons and the test line at the top")
    p.add_argument("--real", action="store_true", help="for real Roblox: true mesh sizes")
    p.add_argument("--wait", type=int, default=1200, help="seconds to wait for a free engine")
    a = p.parse_args()
    if not a.out.endswith((".rbxl", ".rbxlx")):
        raise Trouble("OUT has to end with .rbxl")
    return 1 if build(a.out, a.dev, a.map, a.fresh, wait=a.wait, phone=a.phone, opened=a.open, real=a.real, tools=a.tools) else 0


if __name__ == "__main__":
    try:
        sys.exit(main())
    except Trouble as e:
        print("ERROR", e)
        sys.exit(2)
