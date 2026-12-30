#!/usr/bin/env python3
"""chapter_run.py [--from ID] [--place FILE] [--log]: the whole chapter in one go, M1 H1 .. M6 H6, the real brains and the bots of every part one after the other.
A conductor in the game starts the right bot (and its server half) when the part changes. Says one line per part; exit 0 = got to the end page of H6."""
import argparse, re, sys, time
from pathlib import Path
HERE = Path(__file__).resolve().parent
sys.path[:0] = [str(HERE.parent / "tools"), str(HERE)]
import build, core
from studio import Game, BOT
import M2_run, M4_run

p = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
p.add_argument("--from", dest="first", default="M1"); p.add_argument("--place"); p.add_argument("--point", help="M3:CABLE = begins at this checkpoint (M3.points)"); p.add_argument("--log", action="store_true"); p.add_argument("--stuck", type=float, default=600)
p.add_argument("--film", help="folder: a picture every --every seconds, named by its second, part and beat"); p.add_argument("--every", type=float, default=3); p.add_argument("--prof", type=float, default=0, help="a place built with PROFILE=1: print what each script costs every N seconds"); p.add_argument("--look", default="light"); p.add_argument("--device", default="iphone_11"); p.add_argument("--till", help="stops when this part begins")
a = p.parse_args()
if a.point:
    a.first = a.point[:2]
place = Path(a.place) if a.place else core.SCRATCH / "runs/chapter/ch1.rbxl"
if not a.place:
    place.parent.mkdir(parents=True, exist_ok=True)
    build.build(str(place), quiet=True)

def src(name):
    return (HERE / name).read_text()
def lua(text):
    return "[======[\n" + text + "]======]"
def plain(text):  # a real script may not write another one's Source: what a half or bot would start that way, runs inside it
    text = re.sub(r'T\.script\("([^"\n]*)"\)', lambda m: "do " + m[1] + " end", text)
    return re.sub(r"(?:T\.script\(|s\.Source = )\[(=*)\[(.*?)\]\1\]\)?", lambda m: "do " + m[2] + "\nend", text, flags=re.S)
def script(part, text):  # sleeps until its part comes, is gone when it is over
    return BOT + f"""T.script = true -- what it would have started stands inside already
repeat task.wait() until workspace:GetAttribute("Mission") == "{part}"
task.spawn(function() repeat task.wait(0.1) until workspace:GetAttribute("Mission") ~= "{part}" script:Destroy() end)
""" + text

ORDER = [f"{k}{i}" for i in range(1, 7) for k in "MH"]
BOTS = {k: src(f"{k}_bot.lua") for k in ("M2", "M4", "M6")}
for k, name in (("M1", "bot_m1.lua"), ("M3", "M3_bot.lua"), ("M5", "M5_bot.lua")):  # these three stand on the kit, as in run.py
    BOTS[k] = src("bot_kit.luau") + "\n" + src(name)
for part, text in (("M6", 'remote:FireServer("play", "M6", from ~= nil)'),):
    assert text in BOTS[part]
    BOTS[part] = BOTS[part].replace(text, "")
H = src("H_bot.lua")
for text in ('remote:FireServer("play", ID)', 'remote:FireServer("next")'):
    assert text in H, text
    H = H.replace(text, "")
CLIENT = {}
for part in ORDER:
    head = f"""workspace:SetAttribute("Run_", "{"right" if part[0] == "H" else "quiet"}") workspace:SetAttribute("Visit", "{part}")
workspace:SetAttribute("BotReady", true) workspace:SetAttribute("Start", "chapter")
_G.press, _G.DONE, _G.LAST, _G.falls = nil, nil, nil, nil -- _G is one for all scripts: a bot before this one must not count
"""  # his side only: the bots read what is theirs, and do not ask for their part themselves
    CLIENT[part] = script(part, head + plain(BOTS.get(part, H)))
HALF = {"M2": M2_run.SERVER, "M4": M4_run.SERVER, "M6": src("M6_men.lua")}  # server halves beside bot_men.lua
HALF = {part: script(part, "T.stop = function() end\n" + plain(text)) for part, text in HALF.items()}
HALF["men"] = BOT + plain(src("bot_men.lua"))
NEXT = """local remote, n = game:GetService("ReplicatedStorage"):WaitForChild("Mission"), 0
while true do
	task.wait(0.25)
	local id = workspace:GetAttribute("Mission")
	n = workspace:GetAttribute("Phase") == "end" and id ~= "H6" and n + 1 or 0
	if n > 32 then n = 0 remote:FireServer("next") end
end
"""
def make(kind, name, where, source):
    return f"""do local s = Instance.new("{kind}") s.Name, s.Source = "{name}", {lua(source)} s.Parent = {where} end\n"""
SERVER_MAKE = 'workspace:SetAttribute("Bot", "real") workspace:SetAttribute("EndPage", false)\n' + "".join(make("Script", "Half_" + k, 'game:GetService("ServerScriptService")', v) for k, v in HALF.items())
MINE = 'game.Players:GetPlayers()[1]:WaitForChild("PlayerScripts")'
CLIENT_MAKE = [make("LocalScript", "Bot_" + k, MINE, v) for k, v in CLIENT.items()] + [make("LocalScript", "Next", MINE, NEXT)]
if a.prof:
    PROF = f"while true do task.wait({a.prof}) print('PROF at', workspace:GetAttribute('Mission'), workspace:GetAttribute('Beat'), workspace:GetAttribute('Phase')) if _G.PROF then _G.PROF(18) end end"
    CLIENT_MAKE.append(make("LocalScript", "ProfC", MINE, PROF)); SERVER_MAKE += make("Script", "ProfS", 'game:GetService("ServerScriptService")', PROF)

# what the runners of the single parts pass over, too
LATER = M2_run.LATER + ("Ui.image: nobody has the picture", "Player died; respawning", "Attempt to connect failed")
seen, good, part, since, t0 = set(), False, None, 0, time.time()
def news(g):
    x = g.log()
    rows = [t for t in x.prints if a.log or "BOT " in t and any(w in t for w in ("WRONG", "DONE", " END"))]
    rows += [f"{kind}: {e if isinstance(e, str) else e[0]}" for kind, es in (("ERROR", x.errors), ("warning", x.warnings)) for e in es if not any(w in (e if isinstance(e, str) else e[0]) for w in LATER)]
    for l in rows:
        if l not in seen:
            seen.add(l)
            print(l[:260], flush=True)
ASK = "local w = workspace return string.format('%s %s %s|%d|%d', tostring(w:GetAttribute('Phase')), tostring(w:GetAttribute('Mission')), tostring(w:GetAttribute('Beat')), #w:GetDescendants(), gcinfo())"
with Game(place, quick=not a.film, name="chapter", look=a.look, device=a.device, scale=0.55) as g:
    if a.point:
        g.lua(f'workspace:SetAttribute("Start", "{a.point}")')
    g.play()
    g.run(2)
    g.lua(SERVER_MAKE, "server")
    for code in CLIENT_MAKE:
        g.lua(code, "client")
    g.run(2)
    if not a.point:
        g.lua(f'game:GetService("ReplicatedStorage").Mission:FireServer("play", "{a.first}")', "client")
    clock = 0
    while True:
        if a.film:
            for _ in range(round(6 / a.every)):
                g.run(a.every)
                where = g.lua("return tostring(workspace:GetAttribute('Mission')) .. '_' .. tostring(workspace:GetAttribute('Beat')) .. '_' .. tostring(workspace:GetAttribute('Phase'))", "client")
                clock += a.every
                g.shot(f"{a.film}/{clock:07.1f}_{where}.png")
        else:
            g.run(5)
            clock += 5
        news(g)
        now, things, mem = g.lua(ASK, "client").split("|")
        if now.split()[1] != part and now.split()[0] == "play":
            part, since = now.split()[1], clock
            print(f"PART {part} at {clock} s, {things} things, {mem} KB", flush=True)
        if a.till and part == a.till:
            good = True
            break
        if part == "H6" and now.startswith("menu"):  # no pages between the parts and none at the end
            good = True
            g.run(5)
            news(g)
            break
        if clock - since > a.stuck:
            print("STUCK", now, "after", a.stuck, "s of game in this part", flush=True)
            break
    print(f"{'OK: the end of the chapter' if good else 'BAD: not to the end'} ({now}), {clock} s of game, {time.time() - t0:.0f} s")
sys.exit(0 if good else 1)
