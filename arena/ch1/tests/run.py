#!/usr/bin/env python3
"""run.py lab|m1 [RUN ...] [--real] [--place FILE] [--secs N] [--lag MS] [--log]: bots play whole parts in the engine, nothing is drawn.

  run.py lab                     all runs of the test part: walk falls pause quit lost
  run.py m1 quiet loud           runs of Mission 1 (quiet loud rush wrong falls papers late bottles patient nopistol)
  --real    the real brains instead of puppets (the bot still says who falls)
Builds the place first (tools/build.py), keeps it in the scratch folder. Exit code 0 = every run got to its end without an error, a warning of our scripts, a WRONG.
"""
import argparse, re, sys, time
from pathlib import Path

HERE = Path(__file__).resolve().parent
sys.path.insert(0, str(HERE.parent / "tools"))
import build, core, play

RUNS = {"lab": ("Map_Lab", "bot_lab.lua", {"walk": 260, "falls": 420, "pause": 300, "quit": 420, "lost": 420}),
        "m1": ("Map_M1", "bot_m1.lua", {"quiet": 480, "loud": 620, "rush": 420, "wrong": 720, "falls": 760, "papers": 520, "late": 620, "bottles": 480, "patient": 560, "nopistol": 760})}


def place_for(out, name):
    """builds the place. A step of somebody who is in the middle of his work (sets, men, menu) is left out: here only the logic counts"""
    every, out_of = build.manifest, set()
    while True:
        build.manifest = lambda: [s for s in every() if s.name not in out_of]
        try:
            for x in build.build(out, True, name, quiet=True)[:6]:
                print("  build:", x)
            return
        except core.Trouble as e:
            step = re.match(r"step (\S+?):? stopped", str(e))
            if not step or step[1] in out_of or step[1][:2] in ("00", "22", "50", "59", "90"):
                raise
            out_of.add(step[1])
            print(f"  build: without {step[1]}, it does not run at the moment: {str(e)[:160]}")


def main():
    p = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    p.add_argument("part", choices=RUNS)
    p.add_argument("runs", nargs="*")
    p.add_argument("--real", action="store_true")
    p.add_argument("--place")
    p.add_argument("--secs", type=float)
    p.add_argument("--lag", type=int, default=0)
    p.add_argument("--fps", type=int, default=30)
    p.add_argument("--log", action="store_true", help="print everything the bot says")
    p.add_argument("--trace", action="store_true", help="every event of the director")
    a = p.parse_args()
    name, bot, all_ = RUNS[a.part]
    place = Path(a.place) if a.place else core.SCRATCH / f"runs/bots/{a.part}.rbxl"
    if not a.place:
        place_for(place, name)
    lost = 0
    for r in a.runs or all_:
        kind = "real" if a.real else "puppets"
        setup = f'workspace:SetAttribute("Bot", "{kind}")\nworkspace:SetAttribute("Run_", "{r}")\n' + ('workspace:SetAttribute("Trace", true)\n' if a.trace else "")
        t = time.time()
        x = play.run(place, secs=a.secs or all_.get(r, 400), quick=True, fps=a.fps, lag=a.lag, limit=1500,
                     server=[setup + "@0.05", f"{HERE / 'bot_men.lua'}@0.3"], client=[f"{HERE / bot}@1"])
        for k in ("errors", "warnings"):  # test tools of dev/ are not the game
            x[k] = [e for e in x[k] if "BugReport" not in e[0]]
        said = [l for l in x["prints"] if "BOT " in l]
        wrong = [l for l in said if "WRONG" in l]
        done = any("BOT" in l and "DONE" in l for l in said)
        good = done and not wrong and not x["errors"] and not x["warnings"]
        lost += not good
        print(f"{'OK ' if good else 'BAD'} {a.part} {r:9} {kind:7} {'to the end' if done else 'NOT TO THE END'}, {len(x['errors'])} errors, {len(x['warnings'])} warnings, {len(wrong)} wrong, {time.time() - t:.0f} s  {x['folder']}")
        for l in (said if a.log else wrong + [l for l in said if " END " in l] + ([] if done else said[-6:])):
            print("   |", l[:260])
        for title, rows in (("ERROR", x["errors"]), ("warning", x["warnings"])):
            for text, n in rows[:8]:
                print(f"   {title}{f' x{n}' if n > 1 else ''}: {text[:600]}")
    return 1 if lost else 0


if __name__ == "__main__":
    try:
        sys.exit(main())
    except core.Trouble as e:
        print("ERROR", e)
        sys.exit(2)
