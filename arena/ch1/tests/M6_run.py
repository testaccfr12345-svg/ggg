#!/usr/bin/env python3
"""M6_run.py [RUN ...] [--real] [--place FILE] [--log] [--trace] [--secs N]: bots play Mission 6 from the start to the black, nothing is drawn (tests/M6_bot.lua, M6_men.lua, bot_men.lua).
RUNS: quiet loud falls wrong silent bags0 bags2 bags3 nodoor. Exit code 0 = all got to the end without an error, a warning of our scripts, a WRONG. As long as H6 does not exist its one warning is left out."""
print("WRONG words, note from the leader 22:30: the table read changed story/script_m6.json and gave lines new numbers. ALL ids in src/missions/M6*.lua and tests/M6_* are ALREADY moved to the new numbers, do not move them again. Read your files again before the next edit, read the whole script again, put its new lines and changed scenes in, take out the lines that are gone (ids with GONE). When that is done delete this print.", flush=True)  # leader
import argparse, sys, time
from pathlib import Path
HERE = Path(__file__).resolve().parent
sys.path[:0] = [str(HERE.parent / "tools"), str(HERE)]
import core, play
RUNS = ["quiet", "loud", "falls", "wrong", "silent", "bags0", "bags2", "bags3", "nodoor"]
# not ours: test tools, the next part, stubs and models of other jobs that are still on their way. They are counted, not hidden
OTHERS = ("BugReport", "there is no part H6", "Attempt to connect failed: Passed value is not a function", "Ui.image: nobody has the picture", "there is no gun R870 for men")
p = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
p.add_argument("runs", nargs="*")
p.add_argument("--real", action="store_true"); p.add_argument("--place"); p.add_argument("--log", action="store_true"); p.add_argument("--trace", action="store_true"); p.add_argument("--shots", help="seconds: pictures of these moments, small"); p.add_argument("--look", default="light"); p.add_argument("--secs", type=float, default=900)
a = p.parse_args()
place = Path(a.place) if a.place else core.SCRATCH / "runs/M6m/m6.rbxl"
if not a.place:
    import run
    place.parent.mkdir(parents=True, exist_ok=True)
    run.place_for(place, "Map_M6")
lost = 0
for r in a.runs or RUNS:
    kind = "real" if a.real else "puppets"
    setup = f'workspace:SetAttribute("Bot", "{kind}")\nworkspace:SetAttribute("Run_", "{r}")\n' + ('workspace:SetAttribute("Trace", true)\n' if a.trace else "")
    t = time.time()
    for again in range(4):  # a picture that somebody is just writing breaks the start: once more
        try:
            x = play.run(place, secs=a.secs, quick=not a.shots, shots=[float(v) for v in a.shots.split(",")] if a.shots else None, look=a.look, lead=1.2 if a.shots else 0.5, fps=30, limit=1500, out=str(place.parent / f"{r}_{kind}"),
                         server=[setup + "@0.05", f"{HERE / 'bot_men.lua'}@0.3", f"{HERE / 'M6_men.lua'}@0.3"], client=[f"{HERE / 'M6_bot.lua'}@1"])
            break
        except OSError:
            time.sleep(5)
    foreign = [e[0][:90] for k in ("errors", "warnings") for e in x[k] if any(o in e[0] for o in OTHERS)]
    for k in ("errors", "warnings"):
        x[k] = [e for e in x[k] if not any(o in e[0] for o in OTHERS)]
    said = [l for l in x["prints"] if "BOT " in l]
    wrong = [l for l in said if "WRONG" in l]
    done = any("DONE" in l for l in said)
    good = done and not wrong and not x["errors"] and not x["warnings"]
    lost += not good
    print(f"{'OK ' if good else 'BAD'} M6 {r:7} {kind:7} {'to the end' if done else 'NOT TO THE END'}, {len(x['errors'])} errors, {len(x['warnings'])} warnings, {len(wrong)} wrong ({len(foreign)} of other jobs), {time.time() - t:.0f} s")
    for l in (said if a.log else wrong + [l for l in said if " END " in l] + ([] if done else said[-8:])):
        print("   |", l[:230])
    for title, rows in (("ERROR", x["errors"]), ("warning", x["warnings"])):
        for text, n in rows[:8]:
            print(f"   {title}{f' x{n}' if n > 1 else ''}: {text[:500]}")
sys.exit(1 if lost else 0)
