#!/usr/bin/env python3
"""seat.py [--mb 1500] -- COMMAND ... : starts something heavy (Blender, a bake, a voice model) as soon as there is room for it.

It waits until so many MB are free (and 600 more), one start after the other, together with the engines of play.py, build.py and studio.py.
The seat is free again when the command ends. Example: seat.py --mb 2500 -- python src/pool.py out/pool1.json
"""
import argparse, os, sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).parent))
import core


def main():
    p = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    p.add_argument("--mb", type=int, default=1500, help="the most memory it will take")
    p.add_argument("--wait", type=int, default=3600)
    p.add_argument("command", nargs="+")
    a = p.parse_args()
    who = " ".join(Path(x).name for x in a.command[:3])[:60]
    s = core.Slot("heavy", who, a.wait, a.mb)
    s.note(who=who, pid=os.getpid())
    os.set_inheritable(s.fileno(), True)  # the lock lives as long as the command
    os.execvp(a.command[0], a.command)


if __name__ == "__main__":
    try:
        main()
    except (core.Trouble, OSError) as e:
        print("ERROR", e)
        sys.exit(2)
