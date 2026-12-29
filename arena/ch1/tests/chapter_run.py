#!/usr/bin/env python3
"""chapter_run.py [--from ID] [--place FILE] [--log]: the whole chapter in one go, M1 H1 .. M6 H6, the real brains and the bots of every part one after the other.
A conductor in the game starts the right bot (and its server half) when the part changes. Says one line per part; exit 0 = got to the end page of H6."""
import argparse, sys, time
from pathlib import Path
HERE = Path(__file__).resolve().parent
sys.path[:0] = [str(HERE.parent / "tools"), str(HERE)]
import build, core
from studio import Game, BOT
import M2_run, M4_run

p = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
p.add_argument("--from", dest="first", default="M1"); p.add_argument("--place"); p.add_argument("--log", action="store_true"); p.add_argument("--stuck", type=float, default=600)
a = p.parse_args()
place = Path(a.place) if a.place else core.SCRATCH / "runs/chapter/ch1.rbxl"
if not a.place:
    place.parent.mkdir(parents=True, exist_ok=True)
    build.build(str(place), quiet=True)

def src(name):
    return (HERE / name).read_text()
def lua(text):
    return "[=====[" + "\n" + text + "]=====]"
def bot(*files, cut=()):
    t = "\n".join(src(f) for f in files)
    for old in cut:  # in the chapter the director starts every part itself
        assert old in t, old
        t = t.replace(old, "")
    return BOT + t

BOTS = {"M1": bot("bot_kit.luau", "bot_m1.lua"), "M2": bot("M2_bot.lua"), "M3": bot("M3_bot.lua"), "M4": bot("M4_bot.lua"), "M5": bot("M5_bot.lua"),
        "M6": bot("M6_bot.lua", cut=['remote:FireServer("play", "M6", from ~= nil)']),
        "H": bot("H_bot.lua", cut=['remote:FireServer("play", ID)', 'remote:FireServer("next")'])}
HALF = {"M2": M2_run.SERVER, "M4": M4_run.SERVER, "M6": src("M6_men.lua")}  # server halves beside bot_men.lua
STILL = "T.stop = function() end\n"  # no half ends the run when its part is over

SERVER = f"""
workspace:SetAttribute("Bot", "real")
T.script({lua(src("bot_men.lua"))})
local HALF = {{ {", ".join(f"{k} = {lua(BOT + STILL + v)}" for k, v in HALF.items())} }}
task.spawn(function()
	local last
	while true do
		task.wait(0.1)
		local id = workspace:GetAttribute("Mission")
		if id and id ~= last then
			last = id
			workspace:SetAttribute("Run_", string.sub(id, 1, 1) == "H" and "right" or "quiet")
			workspace:SetAttribute("Visit", id)
			workspace:SetAttribute("BotReady", true)
			workspace:SetAttribute("BotDone", nil)
			workspace:SetAttribute("Start", "chapter") -- the bots do not ask for their part themselves
			if HALF[id] then T.script(HALF[id]) end
			print(string.format("PART %s at %d s, %d things, %d KB", id, T.now(), #workspace:GetDescendants(), gcinfo()))
			workspace:SetAttribute("Conduct", id)
		end
	end
end)
"""
CLIENT = f"""
local BOTS = {{ {", ".join(f"{k} = {lua(v)}" for k, v in BOTS.items())} }}
local remote = game:GetService("ReplicatedStorage"):WaitForChild("Mission")
local running, id
task.spawn(function()
	T.untilTrue(function() return workspace:GetAttribute("Phase") == "menu" end, 60, "the menu")
	remote:FireServer("play", "{a.first}")
	local ended = 0
	while true do
		task.wait(0.25)
		local now = workspace:GetAttribute("Conduct")
		if now ~= id then
			id, ended = now, 0
			if running then running:Destroy() end
			running = T.script(BOTS[id] or BOTS.H)
		end
		if workspace:GetAttribute("Phase") == "end" and id ~= "H6" and workspace:GetAttribute("Mission") == id then
			ended += 0.25
			if ended >= 8 then ended = 0 remote:FireServer("next") end
		end
	end
end)
"""
# what the runners of the single parts pass over, too
LATER = M2_run.LATER + ("Ui.image: nobody has the picture", "Player died; respawning", "Attempt to connect failed")
seen, good, part, since, t0 = set(), False, None, 0, time.time()
def news(g):
    global part, since
    for l in str(g.log()).splitlines():
        if l.startswith("Info: PART"):
            part, since = l.split()[2], clock
        keep = a.log or "PART " in l or "WRONG" in l or "BOT " in l and ("DONE" in l or " END" in l) or l.startswith(("Error", "Warn")) and not any(x in l for x in LATER)
        if keep and (l not in seen or "PART " in l):
            seen.add(l)
            print(l[:260], flush=True)
with Game(place, quick=True, name=None) as g:
    g.play()
    g.run(2)
    g.lua(SERVER, "server")
    g.lua(CLIENT, "client")
    clock = 0
    while True:
        g.run(10)
        clock += 10
        news(g)
        now = g.lua("return tostring(workspace:GetAttribute('Phase')) .. ' ' .. tostring(workspace:GetAttribute('Mission')) .. ' ' .. tostring(workspace:GetAttribute('Beat'))", "client")
        if now.startswith("end H6"):
            good = True
            g.run(5); news(g)
            break
        if clock - since > a.stuck:
            print("STUCK", now, "after", a.stuck, "s of game in this part")
            break
    print(f"{'OK: the end of the chapter' if good else 'BAD: not to the end'} ({now}), {clock} s of game, {time.time() - t0:.0f} s")
sys.exit(0 if good else 1)
