#!/usr/bin/env python3
"""dump.py OUT.txt : builds Map_M1 with the real build step in the simulated world of tests/world.py (no engine, a few seconds) and writes one line per body: food for walk.py and top.py"""
import json, subprocess, sys
from pathlib import Path
sys.dont_write_bytecode = True
HERE = Path(__file__).resolve().parent
CH1 = HERE.parents[1]
sys.path[:0] = [str(CH1 / "tests"), str(CH1 / "tools")]
import core, world


MORE = """
local function deep(v) if realtype(v) ~= "table" or getmetatable(v) then return v end local o = {} for k, x in v do o[k] = deep(x) end return o end
function Inst:GetBoundingBox() -- a real one, turned like the pivot
	local at = self:GetPivot()
	local lo, hi = { 1e9, 1e9, 1e9 }, { -1e9, -1e9, -1e9 }
	for _, p in self:GetDescendants() do
		if p:IsA("BasePart") then
			local s = p.Size
			for i = -0.5, 0.5 do for j = -0.5, 0.5 do for k = -0.5, 0.5 do
				local q = at:PointToObjectSpace((p.CFrame * CFrame.new(s.X * i, s.Y * j, s.Z * k)).Position)
				for a, v in { q.X, q.Y, q.Z } do lo[a], hi[a] = math.min(lo[a], v), math.max(hi[a], v) end
			end end end
		end
	end
	return at * CFrame.new((lo[1] + hi[1]) / 2, (lo[2] + hi[2]) / 2, (lo[3] + hi[3]) / 2), Vector3.new(hi[1] - lo[1], hi[2] - lo[2], hi[3] - lo[3])
end
do local s, m = Instance.new("Folder"), Instance.new("Model") s.Name, m.Name = "Sets", "ShopBurnt" m.Parent, s.Parent = s, RSs end -- the shop is there: its bodies count
"""


def steps(part="m1", names=None):
    """the build steps of the maps of this part, with the finished props of all sets (K.prop, build/propkit.lua), which tests/world.py does not know"""
    import data, models
    have = models.for_kit(models.read())
    want = names or {p[0] for p in data.PROPS}
    kit = (world.BUILD / "propkit.lua").read_text().replace('game:GetService("HttpService")', "{ JSONDecode = function() return PROPS_TABLE end }").replace("return function(K)", "return function(K) local V, CF, rad = Vector3.new, CFrame.new, math.rad", 1)
    head = "PROPS_TABLE = " + world.literal({n: have[n] for n in want if n in have}) + "\nlocal pk = (function() " + kit + "\nend)()\n"
    ids = {k: {x: v[x] for x in ("id", "kind", "meshes", "mesh", "size", "at") if x in v} for k, v in core.Table().d.items() if isinstance(v, dict)}  # the numbers of this computer
    out = world.maps(part)
    out[0] = "local IDS = " + world.literal(ids) + " function Inst:CreateMeshPartAsync() return Instance.new('MeshPart') end"
    return [head + x.replace(" mk(K)\n", " mk(K) pk(K)\n") if " mk(K)\n" in x else x for x in out]


def main():
    out = [(CH1 / "tests/bot_world.luau").read_text().replace("LAG_VALUE", "0"), MORE] + steps() + ["local K = { say = function(s) rawprint(s) end }\n" + (HERE / "dump.lua").read_text()]
    f = core.SCRATCH / "runs/map_m1_dump.luau"
    f.parent.mkdir(parents=True, exist_ok=True)
    f.write_text("local rawprint = print\n" + "\n".join(out))
    r = subprocess.run([str(core.LUAU / "luau"), "-O1", str(f)], capture_output=True, text=True, timeout=300)
    lines = [l.split("DUMP ", 1)[1] for l in r.stdout.splitlines() if l.startswith("DUMP ")]
    if r.returncode or not lines:
        sys.exit("it did not build: " + (r.stderr or r.stdout)[-1500:])
    Path(sys.argv[1]).write_text("\n".join(lines) + "\n")
    print("\n".join(l for l in r.stdout.splitlines() if not l.startswith("DUMP "))[-600:])
    print(len(lines), "bodies")


if __name__ == "__main__":
    main()
