#!/usr/bin/env python3
"""run.py NAME [play.py options] : one film or test of the effects (tests/fx/NAME.lua) on the test stage, in the real engine.
  run.py logic --quick            numbers only
  run.py blast_near --shots 0.5,1 --scale 1        the script gets Stage, T, FX (the modules of the game) and `now` = second 0 of the effect
The place is built once into the scratch folder (--build builds it again). DAY=1 in the environment = the same by day, LEVEL=1..3 = quality level, more words: OPT_X=.. is OPT.X"""
import json, os, subprocess, sys
from pathlib import Path

HERE = Path(__file__).resolve().parent
CH1 = HERE.parents[1]
sys.path.insert(0, str(CH1 / "tools"))
import core  # noqa: E402

WORK = core.SCRATCH / "work_fx"


def main():
    a = sys.argv[1:]
    build = "--build" in a
    a = [x for x in a if x != "--build"]
    name, rest = a[0], a[1:]
    place = WORK / "fx.rbxl"
    if build or not place.exists():
        r = subprocess.run([sys.executable, str(CH1 / "tools/build.py"), str(place), "--map", "none"], capture_output=True, text=True)
        print("\n".join(l for l in r.stdout.splitlines() if "FxIds" in l or "effects" in l or "PROBLEM Repl" in l or "ERROR" in l))
        if not place.exists():
            print(r.stdout[-1500:], r.stderr[-1500:])
            return 2
    opt = {k[4:]: v for k, v in os.environ.items() if k.startswith("OPT_")}
    body = f"""local DAY, LEVEL = {'true' if os.environ.get('DAY') else 'false'}, {os.environ.get('LEVEL', '3')}
local OPT = game:GetService("HttpService"):JSONDecode({json.dumps(json.dumps(opt))})
local Stage = (function()
{(HERE / 'stage.lua').read_text()}
return Stage
end)()
""".replace("return Stage\n\nend)()", "return Stage end)()")
    test = (HERE / f"{name}.lua").read_text()
    game = body + "\nlocal T = shared.T\n" + test
    # runs as a real script of the game: only there require() gives the modules the game uses
    bot = "shared.T = T\nT.char()\nT.script(" + quote(game) + ")\n"
    f = WORK / f"bot_{name}_{os.getpid()}.lua"
    f.write_text(bot)
    try:
        return subprocess.run([sys.executable, str(CH1 / "tools/play.py"), str(place), "--client", f"{f}@0.3", *rest]).returncode
    finally:
        f.unlink(missing_ok=True)


def quote(text):
    n = 1
    while "]" + "=" * n + "]" in text:
        n += 1
    e = "=" * n
    return f"[{e}[\n{text}]{e}]"


if __name__ == "__main__":
    sys.exit(main())
