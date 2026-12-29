#!/usr/bin/env python3
"""M2_run.py [RUN ...] [--log] [--snaps a,b] [--place FILE]: Mission 2 from the van to the end screen, real brains. Bot = M2_bot.lua.
  quiet unseen, holds on for six rings · loud a shot in the hall, the second way, memoRan · falls after every checkpoint and clock zero · wrong wrong order, lets go too early · sneak no god, nobody removed, unseen from the van to the locker · fight no god, real shots in hall and quay"""
import argparse, re, sys, time
from pathlib import Path

HERE = Path(__file__).resolve().parent
sys.path.insert(0, str(HERE.parent / "tools"))
import build, core, play

CLIENT = [f"{HERE / 'M2_bot.lua'}@1"]
MAPS = {"Map_M2"}
LATER = ("nobody is called", "[Stage] no mark", "assets are missing", "BugReport", "there is no gun R870 for men", "Sheet_slip")
SERVER = r"""
local SSS, RS = game:GetService("ServerScriptService"), game:GetService("ReplicatedStorage")
T.script([==[
	local SSS, RS = game:GetService("ServerScriptService"), game:GetService("ReplicatedStorage")
	local Hub, Vitals, Saves, Loadout = require(SSS.EnemyHub), require(SSS.Vitals), require(SSS.Saves), require(SSS.Loadout)
	local ask = Instance.new("RemoteFunction") ask.Name = "M2Ask"
	local god, hits = false, 0
	local DO = {}
	local facts = { loud = { memoRan = true }, fight = { memoRan = true } }
	task.spawn(function() -- what he did in other parts, before the first map stands
		repeat task.wait() until game.Players:GetPlayers()[1] and Saves.data(game.Players:GetPlayers()[1])
		for k, v in facts[workspace:GetAttribute("Run_")] or {} do Saves.data(game.Players:GetPlayers()[1]).facts[k] = v end
	end)
	function DO.facts(plr, t) for k, v in t do Saves.data(plr).facts[k] = v end end
	function DO.god(_, on) god = on end
	function DO.fall(_, who, how) local m = Hub.first(who) local h = m and m:FindFirstChildOfClass("Humanoid") if h then m:SetAttribute("Killed", how or "shot") h:TakeDamage(1e4) h.Health = 0 return true end return false end
	function DO.hurt(plr) return Vitals.hurt(plr, 500, nil, "bullet") end
	function DO.alive(_, who) return Hub.alive(who) end
	function DO.where(_, who) local m = Hub.first(who) return m and m:GetPivot().Position, m and m:GetAttribute("State") end
	function DO.watch() local t = {} for _, m in Hub.men() do local p = m:GetPivot().Position table.insert(t, { who = tostring(m:GetAttribute("Who")), state = tostring(m:GetAttribute("State")), aware = m:GetAttribute("Aware") or 0, at = p, look = m:GetPivot().LookVector }) end local Tags = game:GetService("CollectionService") for _, w in Tags:GetTagged("Watcher") do if not w:GetAttribute("Who") then table.insert(t, { who = w.Name, state = "cam", aware = w:GetAttribute("Aware") or 0, at = w:IsA("Model") and w:GetPivot().Position or w:IsA("BasePart") and w.Position or Vector3.zero, look = Vector3.zero }) end end return t end
	function DO.shot(plr) plr:SetAttribute("ShotAt", Hub.now()) end
	function DO.book(plr) local d = Saves.data(plr) return { done = d.done, facts = d.facts, photos = d.photos, secrets = d.secrets, guns = d.guns } end
	function DO.men() local t, fire = {}, 0 for _, m in Hub.men() do table.insert(t, tostring(m:GetAttribute("Who")) .. "=" .. tostring(m:GetAttribute("State"))) end table.sort(t) return t end
	function DO.done() workspace:SetAttribute("BotDone", true) end
	ask.OnServerInvoke = function(plr, what, ...) return DO[what](plr, ...) end
	ask.Parent = RS
	game:GetService("RunService").Heartbeat:Connect(function()
		local plr = game.Players:GetPlayers()[1]
		local h = plr and plr.Character and plr.Character:FindFirstChildOfClass("Humanoid")
		if h then
			if h.Health < 100 and god and not plr:GetAttribute("Down") then hits += 100 - h.Health h.Health = 100 workspace:SetAttribute("BotHurt", hits) end
			local n, armed = 0, 0
			for _, m in Hub.men() do if m:GetAttribute("Gun") then armed += 1 end end
			
		end
	end)
]==])
task.spawn(function() T.untilTrue(function() return workspace:GetAttribute("BotDone") end, 1e6) task.wait(1.5) T.stop(true) end)
"""


def place(out):
    every = build.manifest
    build.manifest = lambda: [s for s in every() if "menu" not in s.flags and ("map" not in s.flags or s.flags["map"] in MAPS)]
    for x in build.build(out, False, None, quiet=True):
        if "m2" in x or "stopped" in x or "broken" in x.lower():
            print("  build:", x)
    build.manifest = every


def main():
    p = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    p.add_argument("runs", nargs="*")
    p.add_argument("--start")
    p.add_argument("--log", action="store_true")
    p.add_argument("--snaps")
    p.add_argument("--place")
    p.add_argument("--secs", type=float, default=900)
    p.add_argument("--scale", type=float, default=0.5)
    p.add_argument("--look", default="light")
    a = p.parse_args()
    f = Path(a.place) if a.place else core.SCRATCH / "runs/bots/m2.rbxl"
    if not a.place:
        f.parent.mkdir(parents=True, exist_ok=True)
        place(f)
    lost = 0
    for r in a.runs or ["quiet", "loud", "falls", "wrong"]:
        t = time.time()
        head = f'workspace:SetAttribute("Run_", "{r}")\n' + (f'workspace:SetAttribute("Start_", "{a.start}") workspace:SetAttribute("Start", "M2:{a.start}")\n' if a.start else 'workspace:SetAttribute("Start", "M2")\n') + (f'workspace:SetAttribute("Snaps", ",{a.snaps},")\n' if a.snaps else "")
        def once(**more):
            return play.run(f, secs=a.secs, fps=30, limit=1700, server=[head + SERVER + "@0.05"], client=CLIENT, **more) if "secs" not in more else play.run(f, fps=30, limit=1700, server=[head + SERVER + "@0.05"], client=CLIENT, **more)
        x = once(quick=True)
        if a.snaps:  # the first run says when, the second one draws only these moments: both run by the same clock
            when = {}
            for l in x["prints"]:
                m = re.search(r"SNAP (\w+) ([\d.]+)", l)
                if m:
                    when.setdefault(m[1], float(m[2]) + 0.05)
            print("   moments:", {k: round(v, 1) for k, v in when.items()})
            if when:
                x = once(secs=max(when.values()) + 0.4, shots=sorted(when.values()), scale=a.scale, look=a.look, lead=1.0)
        bad = {k: [e for e in x[k] if not any(l in e[0] for l in LATER)] for k in ("errors", "warnings")}
        said = [l for l in x["prints"] if "BOT " in l]
        wrong = [l for l in said if "WRONG" in l]
        done = any("DONE" in l for l in said)
        good = done and not wrong and not bad["errors"] and not bad["warnings"]
        lost += not good
        print(f"{'OK ' if good else 'BAD'} m2 {r:7} {'to the end' if done else 'NOT TO THE END'}, {len(bad['errors'])} errors, {len(bad['warnings'])} warnings, {len(wrong)} wrong, {time.time() - t:.0f} s  {x['folder']}")
        for l in said if a.log else wrong[:12] + [l for l in said if " END " in l or " BEAT " in l] + ([] if done else said[-8:]):
            print("   |", l[:230])
        for title in ("errors", "warnings"):
            for text, n in bad[title][:8]:
                print(f"   {title} x{n}: {text[:500]}")
    return 1 if lost else 0


if __name__ == "__main__":
    try:
        sys.exit(main())
    except core.Trouble as e:
        print("ERROR", e)
        sys.exit(2)
