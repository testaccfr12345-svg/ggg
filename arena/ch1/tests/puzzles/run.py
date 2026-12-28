#!/usr/bin/env python3
"""run.py rules : the rules of the three small games in plain Luau, no engine (2 s)"""
import subprocess, sys, tempfile
from pathlib import Path

HERE = Path(__file__).resolve().parent
sys.path.insert(0, str(HERE.parents[1] / "tools"))
import core


def rules():
    src = (HERE.parents[1] / "src/shared/PuzzleRules.lua").read_text()
    with tempfile.TemporaryDirectory(dir=core.SCRATCH) as d:
        f = Path(d) / "t.luau"
        f.write_text("local Rules = (function()\n" + src + "\nend)()\n" + (HERE / "rules.luau").read_text())
        r = subprocess.run([str(core.LUAU / "luau"), "-O1", str(f)], capture_output=True, text=True)
    print(r.stdout + r.stderr)
    return r.returncode == 0 and "RULES OK" in r.stdout


if __name__ == "__main__":
    sys.exit(0 if {"rules": rules}[sys.argv[1] if len(sys.argv) > 1 else "rules"]() else 1)
