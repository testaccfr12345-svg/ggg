#!/usr/bin/env python3
"""run.py TEST [name=value ...] [+ TEST ...] [--place P.rbxl] [--secs N] [--client] [--watch N]: runs tests/brains/TEST.lua as a script of the server in the empty place and prints what it says.
The place: tools/build.py OUT.rbxl --map none. Values come into the test as W.<name> (numbers or words). Without pictures it takes about as long as the game time; --watch N makes N pictures a second.
life.luau needs no engine: lune run tests/brains/life.luau"""
import argparse, os, re, sys
from pathlib import Path
HERE = Path(__file__).resolve().parent
sys.path.insert(0, str(HERE.parents[1] / "tools"))
import core, play


def quote(text):
    n = 0
    while "]" + "=" * n + "]" in text:
        n += 1
    return f"[{'=' * n}[\n{text}]{'=' * n}]"


def main():
    p = argparse.ArgumentParser(description=__doc__)
    p.add_argument("test", nargs="+", help="TEST name=value ... + TEST name=value ...   several tests one after the other in one engine")
    p.add_argument("--place", default=str(core.SCRATCH / "brains/t1.rbxl"))
    p.add_argument("--secs", type=float)
    p.add_argument("--fps", type=int, default=30)
    p.add_argument("--lag", type=int, default=0)
    p.add_argument("--watch", type=float)
    p.add_argument("--look", default="light")
    p.add_argument("--size")
    p.add_argument("--out")
    p.add_argument("--cam", help="with --watch: a free camera x,y,z:x,y,z:fov (from, to, angle). Several with @second, separated by spaces. Without it the test says it itself: Y.cam()")
    p.add_argument("--limit", type=int, default=600)
    p.add_argument("--all", action="store_true", help="also the lines TRK")
    a = p.parse_args()
    jobs, first = [[]], (HERE / "lib.lua").read_text()
    for x in a.test:
        if x == "+":
            jobs.append([])
        else:
            jobs[-1].append(x)
    box = core.RUNS / "brains"
    box.mkdir(parents=True, exist_ok=True)
    code, secs, heads = "", 0, []
    for i, job in enumerate(jobs, 1):
        test, lib = (HERE / f"{job[0]}.lua").read_text(), first
        for x in re.findall(r"^-- use (\w+)", test, re.M):
            lib += "local %s = (function()\n%s\nreturn L end)()\n" % (x, (HERE / f"{x}.lua").read_text())
        values = [f"i = {i}"] + ["%s = %s" % (k, v if re.fullmatch(r"-?[\d.]+|true|false", v) else '"%s"' % v) for k, v in (x.split("=", 1) for x in job[1:])]
        head = "local W = { " + ", ".join(values) + " }\n"
        heads.append((job[0], (head + lib).count("\n")))
        length = float((re.search(r"^-- secs (\d+)", test, re.M) or [0, 60])[1])
        secs += length + 1
        # as scripts of the game, not of the harness: only so they have the same modules in their hands
        code += f'print("===== {" ".join(job)}")\n' \
            f'local RS = game:GetService("ReplicatedStorage") for _, x in {{ {{ "Look", "Yard{i}", "return _G.YardLook{i}" }}, {{ "Missions", "YARD{i}", "return _G.YardMission{i}" }} }} do ' \
            'local f = RS:FindFirstChild(x[1]) or Instance.new("Folder") f.Name, f.Parent = x[1], RS local m = Instance.new("ModuleScript") m.Name, m.Source, m.Parent = x[2], x[3], f end\n' \
            f'do local s = Instance.new("Script") s.Name = "BrainTest{i}" s.Source = ' + quote(head + lib + test) + ' s.Parent = game:GetService("ServerScriptService") end\n' \
            f'local stop = os.clock() + {length} repeat task.wait() until workspace:GetAttribute("TestOver") ~= nil or os.clock() > stop\n' \
            f'if workspace:GetAttribute("TestOver") == nil then print("BAD the time of this test is up") end\n' \
            + ('task.wait(0.3) workspace:SetAttribute("TestOver", nil)\n' if i < len(jobs) else 'task.wait(0.1) T.stop(tostring(workspace:GetAttribute("TestOver")))\n')
    secs = a.secs or secs
    f = box / ("_".join(j[0] for j in jobs) + f"_{os.getpid()}.lua")
    f.write_text(code)
    a.test = "+".join(j[0] for j in jobs)
    more = {}
    if a.watch:
        more = dict(quick=False, watch=a.watch, look=a.look)
        if a.size:
            more.update(device="none", size=a.size)
        more["make_video"] = True
    else:
        more = dict(quick=True)
    if a.cam:
        code_ = "T.clean(true)\n"
        for c in a.cam.split():
            c, _, at = c.partition("@")
            eye, to, angle = (c.split(":") + ["50"])[:3]
            code_ += f"T.untilTrue(function() return T.now() >= {at or 0} end, 999) T.cam(Vector3.new({eye}), Vector3.new({to}), {angle})\n"
        (box / "cam.lua").write_text(code_)
        more["client"] = [f"{box / 'cam.lua'}@0.4"]
    elif a.watch:  # the test says itself where the camera stands: Y.cam(from, to, angle)
        (box / "cam.lua").write_text("""T.clean(true)
local last
while true do
	local c = workspace:GetAttribute("YardCam")
	if c and c ~= last then
		last = c
		local n = {} for x in c:gmatch("[^,:]+") do table.insert(n, tonumber(x)) end
		T.cam(Vector3.new(n[1], n[2], n[3]), Vector3.new(n[4], n[5], n[6]), n[7])
	end
	task.wait()
end
""")
        more["client"] = [f"{box / 'cam.lua'}@0.1"]
    if a.out:
        more["out"] = a.out
    if "cost" in a.test:  # what SoldierAnim takes of a picture (BindToRenderStep 198)
        probe = box / "probe.lua"
        probe.write_text("""local RunService = game:GetService("RunService")
local list, c = {}, 0
RunService:BindToRenderStep("ProbeA", 197, function() c = os.clock() end)
RunService:BindToRenderStep("ProbeB", 199, function() table.insert(list, (os.clock() - c) * 1000) end)
task.wait(6) table.clear(list) task.wait(20) table.sort(list)
local sum = 0 for _, x in list do sum += x end
print(string.format("RESULT client: middle %.2f ms a picture, half of them under %.2f, 9 of 10 under %.2f, worst %.2f (%d pictures)", sum / #list, list[#list // 2], list[math.floor(#list * 0.9)], list[#list], #list))
""")
        more["client"] = [f"{probe}@1"]
    r = play.run(a.place, secs=secs, fps=a.fps, server=[f"{f}@0.3"], limit=a.limit, lag=a.lag, **more)
    said = [re.sub(r"^\[(Server|Client)\] |  —  .*$", "", l) for l in r["prints"]]
    for l in said:
        if a.all or not l.startswith("TRK"):
            print("  ", l[:400])
    mine = r"BrainTest|Senses|Stealth|SoldierA|SoldierL|SoldierM|SoldierF|GuardCam|Barks|Sweep"
    errors = [e for e in r["errors"] if re.search(mine, e[0])]
    for t, k in errors:
        print("ERROR", k, re.sub(r"BrainTest(\d+)(?::|', Line )(\d+)", lambda m: f"{heads[int(m[1]) - 1][0]}.lua:{int(m[2]) - heads[int(m[1]) - 1][1]}", t)[:900])
    for t, k in r["errors"]:
        if (t, k) not in [tuple(e) for e in errors]:
            print("error of others", k, t[:160].replace("\n", " "))
    for t, k in r["warnings"]:
        if re.search(mine, t):
            print("WARN", k, t[:400])
    bad = sum(l.startswith("BAD") for l in said)
    print(f"{a.test}: {bad} bad, {len(errors)} errors, {r['secs']:g} s game in {r['took']:.1f} s, ended {r['value']}, log {r['folder']}/log.txt")
    return 1 if bad or errors or sum(l.startswith("OVER") for l in said) < len(jobs) else 0


if __name__ == "__main__":
    sys.exit(main())
