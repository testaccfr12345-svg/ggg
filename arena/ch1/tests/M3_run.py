#!/usr/bin/env python3
"""M3_run.py [RUN ...] [options of run.py]: Mission 3 from the laundry to the end screen, nothing is drawn. Same as tests/run.py, bot = M3_bot.lua.
  quiet    everybody on the bell, he puts the gun away · loud  a shot beside the bell, all men fight, he keeps the gun
  falls    falls once after every checkpoint, lets go of the strap and of the red cap · nothing  wrong order, no shot, no answer: help and the thirteenth stroke have to bring him through
--start=BELL RUN CABLE SHELL END begins there. --pictures = look at it. Real brains by default, --puppets for men of straw."""
import re, sys
from pathlib import Path

HERE = Path(__file__).resolve().parent
sys.path.insert(0, str(HERE))
import run

run.RUNS["m3"] = ("M3_bot.lua", ["quiet", "loud", "falls", "nothing"], [["", ""]])
run.LATER.append(r"there is no gun UZI for men")  # the light guns for men (RS.MenGuns) are not made yet
a = sys.argv[1:]
if "--puppets" in a:
    a.remove("--puppets")
else:
    a.append("--real")
start = next((x[8:] for x in a if x.startswith("--start=")), None)  # --start=RUN: right at this checkpoint (M3.points)
a = [x for x in a if not x.startswith("--start=")]
real_run = run.play.run


where = "--where" in a  # says every second where he and the spy are
a = [x for x in a if x != "--where"]


pics = "--pictures" in a  # a quick run first, it says when something worth seeing happens (T.snap in the bot); then the same run with a picture of each of these moments
a = [x for x in a if x != "--pictures"]


def played(place, **o):
    if where:
        o["server"] = ['workspace:SetAttribute("Where", true)\n' + o["server"][0]] + o["server"][1:]
    if start:
        o["server"] = [f'workspace:SetAttribute("Start", "M3:{start}")\n' + o["server"][0]] + o["server"][1:]
    if not pics:
        return real_run(place, **o)
    o["server"] = ['workspace:SetAttribute("Snaps", true)\n' + o["server"][0]] + o["server"][1:]
    first = real_run(place, **o)
    times = [float(t) for l in first["prints"] for t in re.findall(r"SNAP \w+ ([\d.]+)", l)]
    print("  moments:", " ".join(f"{t:.1f}" for t in times))
    if not times:
        return first
    return real_run(place, **dict(o, quick=False, shots=times, secs=max(times) + 0.5, lead=0.4))


run.play.run = played
with_dev = run.build.build
run.build.build = lambda out, dev, name, **k: with_dev(out, False, name, **k)  # no test tools: they lie over the picture
sys.argv = [sys.argv[0], "m3", "--whole"] + a
if __name__ == "__main__":
    try:
        sys.exit(run.main())
    except run.core.Trouble as e:
        print("ERROR", e)
        sys.exit(2)
