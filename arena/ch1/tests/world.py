#!/usr/bin/env python3
"""world.py lab|m1|m2 .. [RUN ...] [--log] [--start M1:PISTOL] [--chaos N] [--lag S] [--secs N]: the bots of run.py in a simulated world, no engine: a whole part in a few seconds.
For every change of the director, MissionClient, Props or a mission file. The truth is still tests/run.py.
A new part needs only its bot: tests/bot_m2.lua, its first line `-- runs: quiet loud` names the runs (workspace attribute Run_). The maps come out of the real build steps.
`world.py check M2` = is everything there that the mission names: words, lines, marks, boxes, uses, men, ways.
`world.py maps [Map_M2 ..]` = does a map speak the language of Props (kinds, flags, uses, marks).
--chaos 10 = ten times with pauses, app away, quit + CONTINUE and falls at random moments: it has to get to the end all the same. `world.py saves` = he leaves and comes back, with a slow store and one that is down."""
import argparse, json, re, subprocess, sys, time
from pathlib import Path

HERE = Path(__file__).resolve().parent
sys.path.insert(0, str(HERE.parent / "tools"))
import core, models
SRC = HERE.parent / "src"
BUILD = HERE.parent / "build"


def bots():
    """part -> (file, runs, pieces): `-- pieces: :back Back:` = a run in two short ones, from a checkpoint until a beat (they come first in the line of the engines)"""
    out = {}
    for f in sorted(HERE.glob("bot_*.lua")):
        runs = re.match(r"-- runs: (.+)", f.read_text())
        if runs:
            pieces = re.search(r"^-- pieces: (.+)", f.read_text(), re.M)
            out[f.stem[4:]] = (f.name, runs[1].split(), [x.split(":") for x in pieces[1].split()] if pieces else [["", ""]])
    return out


RUNS = bots()


# what a player does to a game that nobody planned: at random moments, seeded, so a bad run can be played again
CHAOS = """
if _G.LEAVE then -- he closes the app a moment after this checkpoint
	while workspace:GetAttribute("Checkpoint") ~= _G.LEAVE do task.wait(0.1) end
	task.wait(3) local from, w = NOW, _G.store.writes player._p.sig.x = nil service("Players").PlayerRemoving:Fire(player) task.wait(_G.store.slow * 2 + 1)
	log("print", "BOT", "LEFT, writes", w, _G.store.writes) rawprint("@@STORE " .. _G.storeText()) _G.DONE = true
end
if not _G.CHAOS then return end
local seed = _G.CHAOS * 7919 + 13
local function rnd() seed = (seed * 1103515245 + 12345) % 2147483648 return seed / 2147483648 end
local remote, ask = RSs:WaitForChild("Mission"), RSs:WaitForChild("BotAsk")
local first = nil
local function say(what) log("print", "BOT", "CHAOS " .. what .. " in " .. tostring(workspace:GetAttribute("Phase")) .. " " .. tostring(workspace:GetAttribute("Beat"))) end
local function away(s) say("app away") _G.AWAY = true task.wait(s) _G.AWAY = false _G.back() end
local function quit() say("quit") _G.menu(false) remote:FireServer("quit") task.wait(rnd() * 1.5) if rnd() < 0.2 then remote:FireServer("quit") end
	while workspace:GetAttribute("Phase") ~= "menu" do task.wait(0.1) end task.wait(rnd() * 2) remote:FireServer("play", first, true) if rnd() < 0.3 then remote:FireServer("play", first, true) end end
while true do
	task.wait(rnd() < 0.2 and rnd() * 1.5 or 3 + rnd() * 16 * _G.CALM)
	if _G.DONE then return end
	local phase, k = workspace:GetAttribute("Phase"), rnd()
	first = first or workspace:GetAttribute("Mission")
	if phase == "play" then
		if k < 0.25 then say("pause") _G.menu(true) task.wait(rnd() * 6) if rnd() < 0.25 then say("last checkpoint") remote:FireServer("retry", workspace:GetAttribute("Run")) task.wait(0.1) end _G.menu(false)
		elseif k < 0.5 then say("fall") ask:InvokeServer("hurt")
		elseif k < 0.6 then say("dies past Vitals") ask:InvokeServer("kill")
		elseif k < 0.75 then away(rnd() * 8)
		elseif k < 0.9 then quit()
		else say("out of the world") player.Character:PivotTo(CFrame.new(400, -90, 400)) end
	elseif phase == "down" and k < 0.3 then quit()
	elseif phase == "down" and k < 0.6 then away(rnd() * 8)
	elseif phase == "loading" and k < 0.3 then away(rnd() * 5)
	elseif phase == "loading" and k < 0.5 then quit() end
end
"""


def literal(v):
    if isinstance(v, dict):
        return "{" + ",".join(f"[{json.dumps(k, ensure_ascii=False)}]={literal(x)}" for k, x in v.items() if x is not None) + "}"
    if isinstance(v, list):
        return "{" + ",".join(literal(x) for x in v) + "}"
    return quote(v) if isinstance(v, str) and ("\\" in v or "\n" in v) else json.dumps(v, ensure_ascii=False)


# the real BuildKit without the engine: a mesh is a part of its size, a picture is only a name
KIT = """local Content = { fromUri = function(x) return x end }
local K = (function() local script = make("ModuleScript", "BuildKit") %s
end)() K.start(IDS) K.data = function(f) return deep(DATA[string.match(f, "[^/]+$")] or error("no data " .. f)) end K.folder(SS, "Maps") K.folder(RSs, "Look") K.require = function(f) return LUA[string.match(f, "[^/]+$")]() end
"""


THINGS = 'do local b = Instance.new("Folder") b.Name = "Things" b.Parent = RSs local k = Instance.new("Part") k.Name = "Knife" k.Parent = b end'


# what Props, Maps, Places and Drive would stumble over in a map
LINT = """
local KIND = {} for w in string.gmatch("door slide lever shutter swing gate drop spin show hide item dark car lamp neon bottle glass radio camera bin can barrel alarm sheet dog crate plaster carglass", "%S+") do KIND[w] = true end
local MOVER = {} for w in string.gmatch("door slide lever shutter swing gate drop spin show hide dark", "%S+") do MOVER[w] = true end
for _, map in SS.Maps:GetChildren() do
	local n, flags, ids = 0, {}, {}
	local function bad(x, text) n += 1 rawprint(string.format("%s %s: %s", map.Name, x and string.gsub(x:GetFullName(), "^.-%.Maps%.[^%.]+%.", "") or "", text)) end
	for _, x in map:GetDescendants() do
		if x:IsA("BasePart") or x:IsA("Model") then
			local kind, flag, on = x:GetAttribute("Kind"), x:GetAttribute("Flag"), x:GetAttribute("On")
			local use = x.Parent and (x.Parent.Name == "Uses" or x.Parent.Name == "Marks" or x.Parent.Name == "Areas")
			if kind and not KIND[kind] and x.Parent.Name ~= "Loop" then bad(x, "nobody knows Kind = " .. tostring(kind)) end
			if type(flag) == "string" and flag ~= "" and not use and not x:GetAttribute("Noise") and not x:GetAttribute("Room") then
				flags[string.gsub(flag, "^!", "")] = true
				if not kind and not on and not x:GetAttribute("Spin") and x:GetAttribute("Flag") and not x:FindFirstChildWhichIsA("Light", true) then bad(x, "Flag " .. flag .. " without Kind or On: nothing happens") end
				if not string.match(flag, "^!?[%w_]+$") then bad(x, "a flag may only have letters, digits and _: " .. flag) end
				if kind and MOVER[kind] and x:IsA("Model") and not x:FindFirstChildWhichIsA("BasePart", true) then bad(x, "is empty") end
				local o = x:GetAttribute("Open")
				if (kind == "door" or kind == "slide" or kind == "lever") and typeof(o) ~= "CFrame" and not x:GetAttribute("Move") and not x:GetAttribute("Angle") and kind == "slide" then bad(x, "slide needs Open (CFrame) or Move (Vector3)") end
				if kind == "shutter" and not x:GetAttribute("Top") then bad(x, "shutter without Top: it is seen over its drum") end
			end
			local id = x:GetAttribute("Id")
			if id and kind and kind ~= "item" then if ids[id] then bad(x, "two things with Id " .. tostring(id)) end ids[id] = true end
			if x:IsA("Model") and kind == "car" and not x:FindFirstChild("Body", true) and not x.PrimaryPart then bad(x, "a car without Body and without PrimaryPart") end
		elseif x:IsA("Light") and x:GetAttribute("Flag") then
			flags[string.gsub(x:GetAttribute("Flag"), "^!", "")] = true
		end
	end
	local box = map:FindFirstChild("Uses")
	for _, u in box and box:GetChildren() or {} do
		if not u:GetAttribute("Verb") then bad(u, "a use without Verb") end
		local f = u:GetAttribute("Flag")
		if type(f) == "string" and f ~= "" and not flags[f] and not string.match(f, "^dark_") then bad(u, "sets the flag " .. f .. ", nothing in the map follows it") end
	end
	local seen = {}
	for _, m in map:FindFirstChild("Marks") and map.Marks:GetChildren() or {} do if seen[m.Name] then bad(m, "two marks with one name") end seen[m.Name] = true end
	for _, name in { "Marks", "Areas", "Uses" } do if not map:FindFirstChild(name) then bad(nil, "has no folder " .. name) end end
	if not map:FindFirstChild("PlayerStart") and not seen.PlayerStart then bad(nil, "has no PlayerStart") end
	local function count(f) return map:FindFirstChild(f) and #map[f]:GetChildren() or 0 end
	rawprint(string.format("%s %s: %d things, %d marks, %d areas, %d uses, %d paths, %d to look at", n == 0 and "OK " or "LOOK", map.Name, #map:GetDescendants(), count("Marks"), count("Areas"), count("Uses"), count("Paths"), n))
end
"""


def lint(names):
    """world.py maps [Map_M2 ..]: does every map speak the language of Props, Maps and Places"""
    out = []
    for l in (BUILD / "manifest.txt").read_text().splitlines():
        m = re.search(r"makes=(\S*Maps\.Map_\S+)", l)
        for n in re.findall(r"Map_\w+", m[1])[:1] if m and not l.startswith("#") else []:  # one step may make two maps: they come together
            if (not names or n in names) and n not in out:
                out.append(n)
    for n in out:
        code = "local rawprint = print\n" + (HERE / "bot_world.luau").read_text().replace("LAG_VALUE", "0") + "\n" + (HERE / "bot_fakes.luau").read_text() + "\n" + THINGS + "\n" + "\n".join(maps("", {n})) + LINT
        f = core.SCRATCH / f"runs/bots/lint_{n}.luau"
        f.write_text(code)
        r = subprocess.run([str(core.LUAU / "luau"), str(f)], capture_output=True, text=True, timeout=120)
        print((r.stdout + r.stderr).strip()[-3000:])
    return 0


def check(part):
    """world.py check M2: everything the mission names is there"""
    server, client = (SRC / "server/MissionServer.server.lua").read_text(), (SRC / "client/MissionClient.client.lua").read_text()
    words = lambda text, table: "{" + ",".join(f"[{json.dumps(w)}]=true" for w in sorted(set(re.findall(rf'^function {table}\.(\w+)|^{table}\["(\w+)"\]', text, re.M)) | {("hack", ""), ("pick", ""), ("dial", "")}) for w in w if w) + "}"
    out = ["local rawprint = print", (HERE / "bot_world.luau").read_text().replace("LAG_VALUE", "0"), (HERE / "bot_fakes.luau").read_text()]
    for n in ("Clock", "Places", "Lines", "Loot"):
        out.append(f"module({n!r}, RSs, function(script)\n{(SRC / 'shared' / (n + '.lua')).read_text()}\nend)")
    out.append('module("VoiceData", RSs, function() return {} end)')
    out += [f"module({f.stem!r}, Missions, function(script)\n{f.read_text()}\nend)" for f in sorted((SRC / "missions").glob("*.lua"))]
    out += maps(part)
    out.append(f"local ID, ACTS, SHOWS = {part.upper()!r}, {words(server, 'ACT')}, {words(client, 'SHOW')}\n" + (HERE / "bot_check.luau").read_text())
    f = core.SCRATCH / f"runs/bots/check_{part}.luau"
    f.write_text("\n".join(out))
    r = subprocess.run([str(core.LUAU / "luau"), str(f)], capture_output=True, text=True, timeout=120)
    text = (r.stdout + r.stderr).strip()
    print(text[-9000:])
    return 0 if "\nOK " in "\n" + text else 1


def maps(part, only=None):
    """the maps this part speaks of, out of their real build steps"""
    text = "".join(f.read_text() for f in (SRC / "missions").glob(f"{part.upper()}*.lua")) + "".join(re.findall(rf"^\t{part.upper()} = .*$", (SRC / "missions/Chapter.lua").read_text(), re.M))
    ids = {k: {x: v[x] for x in ("id", "kind", "meshes", "mesh", "size", "at") if x in v} for f in sorted((HERE.parent / "assets").glob("ids*.json")) for k, v in json.loads(f.read_text()).items() if isinstance(v, dict)}
    want, out = set(re.findall(r"Map_\w+", text)), ["local IDS = " + literal(ids) + " function Inst:CreateMeshPartAsync() return Instance.new('MeshPart') end function Inst:JSONDecode(x) return x end function Inst:JSONEncode() return 'skin' end _G.BUILD_PROPS = " + literal(models.for_kit(models.read()))]
    want = only or want
    if part.upper().startswith("H"):
        want.add("Map_Hideout")
    steps = {l.split()[0]: l for l in (BUILD / "manifest.txt").read_text().splitlines() if l.strip() and not l.startswith("#")}  # merged twice: the last line counts
    for l in steps.values():
        w = l.split()
        if len(w) > 1 and want & set(re.findall(r"Map_\w+", " ".join(x for x in w if x.startswith("makes=")))):
            data = {Path(x).name: json.loads((HERE.parents[2] / x).read_text()) for x in w[1:] if x.endswith(".json") and (HERE.parents[2] / x).exists()}
            code = {Path(x).name: (HERE.parents[2] / x).read_text() for x in w[1:] if x.endswith(".lua") and "/" in x and (HERE.parents[2] / x).exists()}
            out.append("do local DATA = " + literal(data) + " local LUA = {} " + "".join(f"LUA[{json.dumps(k)}] = function()\n{v}\nend\n" for k, v in code.items()) + KIT % (BUILD / "kit.lua").read_text() + "local mk = (function() " + (BUILD / "mapkit.lua").read_text() + "\nend)() mk(K)\nif not K.prop then local pk = (function() " + (BUILD / "propkit.lua").read_text() + "\nend)() pk(K) end\n" + "".join(f"do\n{(BUILD / m).read_text()}\nend\n" for m in re.findall(r"\b\w+_materials\.lua", " ".join(x for x in w if x.startswith("after=")))) + (BUILD / w[0]).read_text() + "\nend")
    return out


def bundle(part, run, lag, extra, secs, start):
    out = [(HERE / "bot_world.luau").read_text().replace("LAG_VALUE", str(lag))]
    def mod(name, parent, path):
        out.append(f"module({name!r}, {parent}, function(script)\n{path.read_text()}\nend)")
    def script(name, text):
        out.append(f"run({name!r}, function(script)\n{text}\nend)")
    for n in ("Clock", "Places", "Lines", "Loot", "Late", "Drive", "GameRules"):
        mod(n, "RSs", SRC / "shared" / f"{n}.lua")
    out.append('module("VoiceData", RSs, function() return {} end)')
    for f in sorted((SRC / "missions").glob("*.lua")):
        mod(f.stem, "Missions", f)
    for n in ("EnemyHub", "Vitals", "Loadout", "Saves", "Maps"):
        mod(n, "SSS", SRC / "server" / f"{n}.lua")
    out.append((HERE / "bot_fakes.luau").read_text())
    out.append('do local b = Instance.new("Folder") b.Name = "Tools" b.Parent = SS for _, n in { "Knife", "USP Compact", "USP Compact SD", "AKM", "Mini Uzi", "Remington 870", "Desert Eagle", "Gold Desert Eagle", "AWM", "M4A1" } do local t = Instance.new("Tool") t.Name = n t.Parent = b end end '
               + THINGS)
    out += maps(part)
    out.append(f'workspace:SetAttribute("Bot", "puppets") workspace:SetAttribute("Run_", {run!r}) {extra}')
    if start:
        out.append(f'workspace:SetAttribute("Start", {start!r})')
    for n in ("MissionServer", "PlayerServer"):
        script(n, (SRC / "server" / f"{n}.server.lua").read_text())
    men = re.search(r"s\.Source = \[==\[\n(.*?)\n\]==\]", (HERE / "bot_men.lua").read_text(), re.S)[1]
    script("BotMen", men)
    for n in ("MissionClient", "Props"):
        script(n, (SRC / "client" / f"{n}.client.lua").read_text())
    T = """local T = {} function T.now() return NOW - T0 end function T.plr() return player end function T.root() return player.Character.HumanoidRootPart end function T.char() return player.Character end
function T.untilTrue(fn, s, what) local e = NOW + (s or 10) while not fn() do if NOW > e then error("waited in vain for " .. tostring(what)) end task.wait() end end
function T.look(at) camera._p.props.CFrame = CFrame.lookAt(camera.CFrame.Position, at) end function T.crouch() end function T.wait(s) return task.wait(s) end
"""
    script("bot", T + (HERE / "bot_kit.luau").read_text() + "\n" + (HERE / RUNS[part][0]).read_text())
    script("chaos", CHAOS)
    out.append(f"""
local dt, max = 1 / 30, {secs}
while NOW - T0 < max do advance(dt) if _G.DONE then break end end
rawprint(table.concat(LOG, "\\n")) rawprint(string.format("@@ %s %.0f", tostring(_G.DONE == true), NOW - T0))""")
    return "local rawprint = print\n" + "\n".join(out)


def play(part, run, lag=0.05, extra="", secs=900, start=None, keep=None):
    f = core.SCRATCH / f"runs/bots/world_{part}_{run}_{keep or 0}.luau"
    f.parent.mkdir(parents=True, exist_ok=True)
    f.write_text(bundle(part, run, lag, extra, secs, start))
    r = subprocess.run([str(core.LUAU / "luau"), "-O1", str(f)], capture_output=True, text=True, timeout=600)
    text = r.stdout
    if r.returncode or "@@ " not in text:
        return False, 0, [r.stderr[-1500:] + text[-1500:]], text
    head, tail = text.rsplit("@@ ", 1)
    ok, t = tail.split()
    lines = head.splitlines()
    wild = "_G.CHAOS" in extra # then the bot's own plan is torn: only errors, warnings and the end count
    bad, take = [], False
    for l in lines:
        if re.match(r"\s*[\d.]+ (ERROR|WARN|WRONG)", l) or " WRONG " in l and not wild:
            bad.append(l)
            take = True
        elif re.match(r"\s*[\d.]+ ", l):
            take = False
        elif take and l.strip():
            bad[-1] += "\n        " + l
    return ok == "true", float(t), bad, head


def saves(lag):
    """he closes the app in the middle and comes back with CONTINUE. The store answers at once, slowly, or not at all at first"""
    lost = 0
    for name, cp, a, b in (("quick store", "PISTOL", "", ""), ("slow store", "ABOVE", "_G.store.slow = 5", "_G.store.slow = 5"), ("store down", "KNIFE", "_G.store.down = 7", "_G.store.down = 6")):
        test = 'workspace:SetAttribute("SaveTest", true) '
        ok, t, bad, text = play("m1", "quiet", lag, test + f'_G.LEAVE = "{cp}" {a}', 900, None, "leave")
        kept = re.search(r"^@@STORE (.*)$", text, re.M)
        ok2, t2, bad2, text2 = play("m1", "quiet", lag, test + f'workspace:SetAttribute("Continue", true) _G.store.data = {kept[1] if kept else "{}"} {b}', 1200, None, "back")
        first = re.search(r"BOT +[\d.]+ PHASE play (\S*)", text2)
        good = ok and ok2 and not [x for x in bad + bad2 if "Saves: could not" not in x] and first and first[1] == cp and "papers 2 of 5" in text2
        lost += not good
        print(f"{'OK ' if good else 'BAD'} saves, {name}: left after {cp}, came back at {first and first[1]}, {'to the end' if ok2 else 'NOT TO THE END'}")
        for l in (bad + bad2)[:6] + [l for l in (text + text2).splitlines() if " END " in l or " LEFT" in l]:
            print("   ", l[:400])
    # he plays part 1 again while the story stands in part 2: nothing of the story may move
    old = '{ User_1 = { v = 1, done = { M1 = true, H1 = true }, part = "M2", point = { id = "M2", v = 1, beat = "x", at = 1766000000 }, facts = { memoRan = true }, guns = { Knife = { -1, -1 }, ["USP Compact"] = { 3, 7 } }, best = { M1 = { time = 9999, seen = 9, falls = 9 } } } }'
    ok, t, bad, text = play("m1", "rush", lag, f'workspace:SetAttribute("SaveTest", true) _G.store.data = {old}', 900, None, "again")
    said = re.search(r"BOOK .*", text)
    good = ok and not bad and said and said[0].split() == "BOOK done true part M2 point M2 memoRan true best true".split() and "next M2" in text
    lost += not good
    print(f"{'OK ' if good else 'BAD'} saves, part 1 again: {said and said[0]}")
    for b in bad[:6]:
        print("   ", b[:400])
    return 1 if lost else 0


def main():
    p = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    p.add_argument("part", choices=[*RUNS, "saves", "maps", "check"])
    p.add_argument("runs", nargs="*")
    p.add_argument("--lag", type=float, default=0.05)
    p.add_argument("--secs", type=float, default=1500)
    p.add_argument("--log", action="store_true")
    p.add_argument("--start")
    p.add_argument("--set", default="", help="Luau that runs before everything")
    p.add_argument("--chaos", type=int, default=0, help="so many runs with random pauses, falls, quits")
    a = p.parse_args()
    if a.part in ("saves", "maps"):
        return saves(a.lag) if a.part == "saves" else lint(a.runs)
    if a.part == "check":
        return max([check(x) for x in a.runs] or [0])
    lost = 0
    jobs = [(r, a.set, 0) for r in a.runs or RUNS[a.part][1]] if not a.chaos else [(r, f"{a.set} _G.CHAOS = {s} _G.CALM = {7 if a.part == 'm1' else 1}", s) for s in range(1, a.chaos + 1) for r in a.runs or RUNS[a.part][1][:1]]
    for r, extra, s in jobs:
        t = time.time()
        ok, secs, bad, text = play(a.part, r, a.lag, extra, a.secs, a.start, s)
        lost += not ok or bool(bad)
        print(f"{'OK ' if ok and not bad else 'BAD'} {a.part} {r:9}{f' chaos {s}' if s else ''} {'to the end' if ok else 'NOT TO THE END'}, {secs:.0f} s of play, {len(bad)} mistakes, {time.time() - t:.1f} s")
        if a.log:
            print(text)
        else:
            for b in bad[:8]:
                print("   ", b[:900])
            if not ok:
                print("\n".join("    . " + l for l in text.splitlines()[-14:]))
            for l in text.splitlines():
                if " END " in l:
                    print("   ", l[:240])
    return 1 if lost else 0


if __name__ == "__main__":
    sys.exit(main())
