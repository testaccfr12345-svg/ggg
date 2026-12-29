#!/usr/bin/env python3
"""H_run.py [RUN ...] [--place FILE] [--log] [--shots S,S]: a bot plays a visit to the shop from start to end (tests/H_bot.lua). RUN = H4 or H4:wrong or H5:bags3 | saidOne | memoRan.
No RUN = all six right, all six wrong, and the variants. Exit code 0 = all got to the end without an error, a warning of our scripts, a WRONG."""
import argparse, sys, time
from pathlib import Path
HERE = Path(__file__).resolve().parent
sys.path[:0] = [str(HERE.parent / "tools"), str(HERE)]
import core, play
VISITS = [f"H{i}" for i in range(1, 7)]
ALL = VISITS + [v + ":wrong" for v in VISITS] + ["H5:bags1", "H5:bags3", "H5:saidOne", "H1:memoRan"]
FACTS = {"bags1": "bags = 1", "bags3": "bags = 3", "saidOne": "saidOne = true, bags = 2", "memoRan": "memoRan = true"}
OTHERS = ("BugReport", "Ui.image: nobody has the picture", "Map_M", "there is no part", "Player died; respawning", "Attempt to connect failed: Passed value is not a function")
p = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
p.add_argument("runs", nargs="*"); p.add_argument("--place"); p.add_argument("--log", action="store_true"); p.add_argument("--shots"); p.add_argument("--secs", type=float, default=330); p.add_argument("--out")
a = p.parse_args()
place = Path(a.place) if a.place else core.SCRATCH / "runs/H/h.rbxl"
if not a.place:
    import run
    place.parent.mkdir(parents=True, exist_ok=True)
    run.place_for(place, "Map_Hideout")
lost = 0
for r in a.runs or ALL:
    visit, _, kind = r.partition(":")
    facts = FACTS.get(kind, "")
    server = f"""workspace:SetAttribute("Visit", "{visit}") workspace:SetAttribute("Run_", "{kind or "right"}")
task.spawn(function()
	local Players = game:GetService("Players")
	local plr = Players:GetPlayers()[1] or Players.PlayerAdded:Wait()
	local Saves = require(game:GetService("ServerScriptService").Saves)
	while not Saves.data(plr) do task.wait(0.1) end
	local book = Saves.data(plr)
	for _, id in {{ "M1", "M2", "M3", "M4", "M5", "M6" }} do if tonumber(string.sub(id, 2)) <= tonumber(string.sub("{visit}", 2)) then book.done[id] = true end end
	for k, v in pairs({{ {facts} }}) do book.facts[k] = v end
	workspace:SetAttribute("BotReady", true)
end)"""
    t = time.time()
    x = play.run(place, secs=a.secs, quick=not a.shots, shots=[float(v) for v in a.shots.split(",")] if a.shots else None, look="light", lead=1.2 if a.shots else 0.5, fps=30, limit=1500,
                 out=a.out or str(place.parent / r.replace(":", "_")), server=[server + "@0.3"], client=[f"{HERE / 'H_bot.lua'}@1"])
    for k in ("errors", "warnings"):
        x[k] = [e for e in x[k] if not any(o in e[0] for o in OTHERS)]
    said = [l for l in x["prints"] if "BOT " in l]
    wrong = [l for l in said if "WRONG" in l]
    done = any("DONE" in l for l in said)
    good = done and not wrong and not x["errors"] and not x["warnings"]
    lost += not good
    print(f"{'OK ' if good else 'BAD'} {r:11} {'to the end' if done else 'NOT TO THE END'}, {len(x['errors'])} errors, {len(x['warnings'])} warnings, {len(wrong)} wrong, {time.time() - t:.0f} s", flush=True)
    for l in (said if a.log else wrong[:5] + ([] if done else said[-8:])):
        print("   |", l[:230])
    moved = [l for l in said if "MOVED" in l]
    if moved:
        print(f"   | moved {len(moved)}x:", moved[0][:200])
    for title, rows in (("ERROR", x["errors"]), ("warning", x["warnings"])):
        for text, n in rows[:5]:
            print(f"   {title}{f' x{n}' if n > 1 else ''}: {text[:400]}")
sys.exit(1 if lost else 0)
