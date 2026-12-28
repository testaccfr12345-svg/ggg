#!/usr/bin/env python3
"""run.py NAME [play.py options] : one test of the light (tests/look/NAME.lua) in the real engine, on the empty ground (--build = with the newest scripts). NEW=1 puts the newest look modules into an old place instead.
  run.py lists --quick --secs 60      every light list of RS.Look: read, lamps, flags, hours, cost per level
  run.py rooms --shots ...            the light sets in their test rooms, see rooms.lua
PLACE=file.rbxl in the environment = another place (default: the empty ground, built once into the scratch folder; --build builds it again)"""
import os, subprocess, sys
from pathlib import Path

HERE = Path(__file__).resolve().parent
CH1 = HERE.parents[1]
sys.path.insert(0, str(CH1 / "tools"))
import core  # noqa: E402

WORK = core.SCRATCH / "look"
MODULES = ["Ids", "LookKit", "Flicker", "Judge", "Shine", "Rain", "Air", "Graphics", "AlleyData"]


def quote(text):
    n = 1
    while "]" + "=" * n + "]" in text:
        n += 1
    e = "=" * n
    return f"[{e}[\n{text}]{e}]"


def main():
    a = sys.argv[1:]
    build = "--build" in a
    a = [x for x in a if x != "--build"]
    name, rest = a[0], a[1:]
    place = Path(os.environ.get("PLACE") or WORK / "none.rbxl")
    if build or not place.exists():
        r = subprocess.run([sys.executable, str(CH1 / "tools/build.py"), str(place), "--map", "none"], capture_output=True, text=True)
        if not place.exists():
            print(r.stdout[-1500:], r.stderr[-1500:])
            return 2
    opt = {k[4:]: v for k, v in os.environ.items() if k.startswith("OPT_")}
    bot = "local OPT = {" + ", ".join(f"{k} = {quote(v)}" for k, v in opt.items()) + "}\n" + "shared.T = T\n"
    if os.environ.get("NEW") == "1":  # the living scripts of the place are taken out before they start, ours come in
        bot += "local RS = game:GetService('ReplicatedStorage')\nlocal function new(name, source, home) local box = home or RS local m = box:FindFirstChild(name) if m then m:Destroy() end m = Instance.new('ModuleScript') m.Name, m.Source = name, source m.Parent = box end\n"
        for m in MODULES:
            bot += f"new('{m}', {quote((CH1 / f'src/shared/{m}.lua').read_text())})\n"
        for f in sorted((CH1 / "src/shared/Look").glob("*.lua")):
            bot += f"new('{f.stem}', {quote(f.read_text())}, RS.Look)\n"
        bot += "local old = T.plr():WaitForChild('PlayerScripts'):FindFirstChild('MapLife') if old then old:Destroy() end\n"
        bot += "T.script(" + quote((CH1 / "src/client/MapLife.client.lua").read_text()) + ").Name = 'MapLife'\n"
    bot += "T.char()\nT.script(" + quote("local T = shared.T\nlocal OPT = {" + ", ".join(f"{k} = {quote(v)}" for k, v in opt.items()) + "}\nlocal good, why = xpcall(function()\n" + (HERE / f"{name}.lua").read_text() + "\nend, debug.traceback)\nif not good then print('TEST ERROR', why) end\n") + ")\n"
    f = WORK / f"bot_{name}_{os.getpid()}.lua"
    f.write_text(bot)
    try:
        return subprocess.run([sys.executable, str(CH1 / "tools/play.py"), str(place), "--client", f"{f}@0.3", *rest]).returncode
    finally:
        if not os.environ.get("KEEP"):
            f.unlink(missing_ok=True)


if __name__ == "__main__":
    sys.exit(main())
