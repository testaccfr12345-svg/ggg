#!/usr/bin/env python3
"""run.py NAME [play.py options] : one film or test of the effects (tests/fx/NAME.lua) on the test stage, in the real engine.
  run.py logic --quick            numbers only
  run.py blast_near --shots 3,4 --scale 1        pictures near the real thing (--normal) and every frame is drawn, else the smoke has no past
The place is built once into the scratch folder (--build builds it again). DAY=1 in the environment = the same by day, LEVEL=1..3 = quality level, more words: OPT_X=.. is OPT.X, OPT_PLACE=file.rbxl = that place"""
import json, os, re, subprocess, sys
from pathlib import Path

HERE = Path(__file__).resolve().parent
CH1 = HERE.parents[1]
sys.path.insert(0, str(CH1 / "tools"))
import core  # noqa: E402

WORK = core.SCRATCH / "work_fx"
LATE = 0.24


def main():
    a = sys.argv[1:]
    build = "--build" in a
    a = [x for x in a if x != "--build"]
    name, rest = a[0], a[1:]
    place = WORK / "fx.rbxl"
    if build or not place.exists():
        new = place.with_name(f"fx_{os.getpid()}.rbxl")  # others may be playing the old one right now
        r = subprocess.run([sys.executable, str(CH1 / "tools/build.py"), str(new), "--map", "none"], capture_output=True, text=True)
        print("\n".join(l for l in r.stdout.splitlines() if "PROBLEM" in l or "ERROR" in l)[:1500])
        if not new.exists():
            print(r.stdout[-1500:], r.stderr[-1500:])
            return 2
        new.replace(place)
        if a == ["only"]:
            return 0
    opt = {k[4:]: v for k, v in os.environ.items() if k.startswith("OPT_")}
    if opt.get("PLACE"):  # another place, one with a real map (build.py X.rbxl --map Map_M2)
        place = Path(opt["PLACE"])
    body = f"""local DAY, LEVEL = {'true' if os.environ.get('DAY') else 'false'}, {os.environ.get('LEVEL', '3')}
local OPT = game:GetService("HttpService"):JSONDecode({json.dumps(json.dumps(opt))})
local Stage = (function()
{(HERE / 'stage.lua').read_text()}
return Stage
end)()
""".replace("return Stage\n\nend)()", "return Stage end)()")
    test = (HERE / f"{name}.lua").read_text()
    # a film in chapters: lines "--@part NAME LENGTH : SHOT SHOT .." (seconds from the start of the chapter). OPT_ONLY=a,b = only these. They run one after the other from second 2.5 on
    parts, shots, t = [], [], 2.5  # a picture shows the world LATE seconds before its own time
    for n, long, at in re.findall(r"^--@part (\w+) ([\d.]+) ?:(.*)$", test, re.M):
        if opt.get("ONLY") and n not in opt["ONLY"].split(","):
            continue
        parts.append({"name": n, "at": t, "long": float(long)})
        shots += [round(t + LATE + float(x), 3) for x in at.split()]
        t += float(long)
    if parts:
        body += "local PARTS = game:GetService(\"HttpService\"):JSONDecode(" + json.dumps(json.dumps(parts)) + ")\n"
        if "--quick" in rest:
            rest += ["--secs", f"{t:g}"]
        elif "--shots" not in rest and "--watch" not in rest:
            rest += ["--shots", ",".join(f"{x:g}" for x in sorted(set(shots)))]
    if "--quick" not in rest and not {"--every-frame", "--lead"} & set(rest):  # smoke is only there when every frame before it was drawn too
        rest += ["--every-frame"]
    if "--quick" not in rest and not {"--look", "--fast", "--normal", "--best"} & set(rest):
        rest += ["--normal"]
    game = body + "\nlocal T = shared.T\n" + test
    # runs as a real script of the game: only there require() gives the modules the game uses
    bot = "shared.T = T\nlocal RS = game:GetService('ReplicatedStorage')\nlocal function new(name, source) local m = RS:FindFirstChild(name) if m then m:Destroy() end m = Instance.new('ModuleScript') m.Name, m.Source = name, source m.Parent = RS end\n"
    for m in ("Flames", "Debris", "Blast"):  # always the newest text of our own modules, without a new build
        bot += f"new('{m}', {quote((CH1 / f'src/shared/{m}.lua').read_text())})\n"
    ids = {k: v["id"] for k, v in core.Table().d.items() if re.match(r"Fx[A-Z]", k)}
    bot += "new('FxIds', " + quote("return {" + ", ".join(f"{k} = {v}" for k, v in ids.items()) + "}") + ")\n"
    bot += "T.char()\nT.script(" + quote(game) + ")\n"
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
