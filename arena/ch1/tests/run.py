#!/usr/bin/env python3
"""run.py lab|m1|m2 .. [RUN ...] [--real] [--place FILE] [--secs N] [--lag MS] [--log]: bots play whole parts in the engine, nothing is drawn.

  run.py lab                     all runs of the test part: walk falls pause quit lost
  run.py m1 quiet loud           some runs of Mission 1
  --whole   in one go. Else in the pieces the bot names (`-- pieces: :back Back:` from a checkpoint until a beat): 90 s at most, they come first in the line of the engines
  --real    the real brains instead of puppets (the bot still says who falls)
Any part: tests/bot_<part>.lua, its first line `-- runs: ..` names the runs, at the end it calls ask:InvokeServer("done"). First tests/world.py (seconds, no engine), then this.
Builds the place first (tools/build.py), keeps it in the scratch folder. Exit code 0 = every run got to its end without an error, a warning of our scripts, a WRONG.
"""
import argparse, os, re, subprocess, sys, time
from pathlib import Path

HERE = Path(__file__).resolve().parent
sys.path.insert(0, str(HERE.parent / "tools"))
import build, core, play
from world import RUNS

# what other jobs have not finished yet: said once, it does not count against the director
LATER = [r"Ui\.image: nobody has the picture", r"nobody is called \w+ in RS.People", r"\[Stage\] no mark", r"\[Stage\] not in the cast"]


def map_of(part):
    if part == "lab":
        return "Map_Lab"
    text = (HERE.parent / "src/missions/Chapter.lua").read_text()
    m = re.search(rf"^\t{part.upper()} = .*?map = \"(\w+)\"", text, re.M)
    return m[1] if m else "Map_Hideout"


EVENT = "function event(name) -- did anybody want it, will he want it again\n"


def traced(source):
    """the director says every event: only in the place of a test"""
    assert EVENT in source, "tests: the director has no function event any more"
    return source.replace(EVENT, EVENT + '\tprint(string.format("MISSION %6.1f %-8s %s", stats.time or 0, tostring(beat), tostring(name)))\n')


def patched(out, name):
    """the place of the last run with the scripts of now: one second, no engine. Only when no map and no build step has changed since"""
    lune, tool, c = core.SCRATCH / "dl_lune/lune", HERE.parent / "anim/tools/patch.luau", HERE.parent
    if not (out.exists() and lune.exists() and tool.exists()):
        return False
    others = {l.split()[0] for l in (c / "build/manifest.txt").read_text().splitlines() if re.search(r"\bmap=", l) and not l.startswith("#") and f"map={name} " not in l + " "}
    made = [*(f for f in (c / "build").glob("*.lua") if f.name not in others), *(c / "maps" / name).glob("*.json"), *(c / "maps" / name).glob("*.lua"), *(c / "dev").glob("*.lua")]
    if max(f.stat().st_mtime for f in made) > out.stat().st_mtime:
        return False
    r = subprocess.run([str(lune), "run", str(tool), str(out), str(out) + ".new"], capture_output=True, text=True, timeout=60)
    if r.returncode or not Path(str(out) + ".new").exists():
        return False
    was = out.stat()
    Path(str(out) + ".new").replace(out)
    os.utime(out, (was.st_atime, was.st_mtime))  # its age is the one of its map
    print("  build: only the scripts are new")
    return True


def place_for(out, name):
    """builds the place. A step of somebody who is in the middle of his work (sets, men, menu) is left out: here only the logic counts"""
    every, out_of, patience = build.manifest, set(), 6
    while True:
        build.manifest = lambda: [s for s in every() if s.name not in out_of]
        try:
            for x in build.build(out, True, name, quiet=True)[:6]:
                print("  build:", x)
            return
        except (OSError, ValueError) as e:  # somebody writes a picture or a table at this moment
            patience -= 1
            if not patience:
                raise
            print(f"  build: {str(e)[:120]}, once more in 20 s")
            time.sleep(20)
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
    p.add_argument("--whole", action="store_true", help="in one go instead of in pieces (waits longer for its engine)")
    p.add_argument("--piece", help="only this one, for example Back:ride")
    p.add_argument("--place")
    p.add_argument("--secs", type=float)
    p.add_argument("--lag", type=int, default=0)
    p.add_argument("--fps", type=int, default=30)
    p.add_argument("--log", action="store_true", help="print everything the bot says")
    p.add_argument("--trace", action="store_true", help="every event of the director")
    a = p.parse_args()
    if a.trace:
        every = build.scripts
        build.scripts = lambda *x: [dict(s, source=traced(s["source"])) if s["name"] == "MissionServer" else s for s in every(*x)]
    name, (bot, all_, pieces) = map_of(a.part), RUNS[a.part]
    pieces = [["", ""]] if a.whole else [p for p in pieces if not a.piece or f"{p[0]}:{p[1]}" == a.piece]
    place = Path(a.place) if a.place else core.SCRATCH / f"runs/bots/{a.part}.rbxl"
    if not a.place and (a.trace or not patched(place, name)):
        place_for(place, name)
    client = place.with_name(f"{a.part}_bot.lua")
    client.write_text((HERE / "bot_kit.luau").read_text() + "\n" + (HERE / bot).read_text())
    lost = 0
    for r, (since, until) in [(r, p) for r in a.runs or all_ for p in pieces]:
        kind = "real" if a.real else "puppets"
        piece = f'workspace:SetAttribute("From", "{since}")\n' * bool(since) + f'workspace:SetAttribute("Until", "{until}")\n' * bool(until)
        setup = piece + f'workspace:SetAttribute("Bot", "{kind}")\nworkspace:SetAttribute("Run_", "{r}")\ntask.spawn(function() T.untilTrue(function() return workspace:GetAttribute("BotDone") end, 1e6) task.wait(1.5) T.stop(true) end)\n'
        t = time.time()
        for left in range(5, -1, -1):
            try:
                x = play.run(place, secs=a.secs or (780 if a.whole else 90), quick=True, fps=a.fps, lag=a.lag, limit=1500,
                             server=[setup + "@0.05", f"{HERE / 'bot_men.lua'}@0.3"], client=[f"{client}@1"])
                break
            except (OSError, ValueError) as e:
                if not left:
                    raise
                print(f"  play: {str(e)[:120]}, once more in 20 s")
                time.sleep(20)
        for k in ("errors", "warnings"):  # test tools of dev/ are not the game
            x[k] = [e for e in x[k] if "BugReport" not in e[0]]
        later = [e for e in x["warnings"] if any(re.search(l, e[0]) for l in LATER)]
        x["warnings"] = [e for e in x["warnings"] if e not in later]
        said = [l for l in x["prints"] if "BOT " in l]
        wrong = [l for l in said if "WRONG" in l]
        done = any("BOT" in l and "DONE" in l for l in said)
        good = done and not wrong and not x["errors"] and not x["warnings"]
        lost += not good
        print(f"{'OK ' if good else 'BAD'} {a.part} {r:9} {since + ':' + until:14} {kind:7} {'to the end' if done else 'NOT TO THE END'}, {len(x['errors'])} errors, {len(x['warnings'])} warnings, {len(wrong)} wrong, {time.time() - t:.0f} s  {x['folder']}")
        said = [l for l in x["prints"] if "BOT " in l or "MISSION " in l] if a.trace else said
        for l in (said if a.log or a.trace else wrong + [l for l in said if " END " in l] + ([] if done else said[-6:])):
            print("   |", l[:260])
        for title, rows in (("ERROR", x["errors"]), ("warning", x["warnings"]), ("later", later[:2])):
            for text, n in rows[:8]:
                print(f"   {title}{f' x{n}' if n > 1 else ''}: {text[:600]}")
    return 1 if lost else 0


if __name__ == "__main__":
    try:
        sys.exit(main())
    except core.Trouble as e:
        print("ERROR", e)
        sys.exit(2)
