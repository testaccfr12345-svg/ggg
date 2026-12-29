#!/usr/bin/env python3
"""offline.py [Map_M1 ..] : the look modules on the REAL maps (out of their real build steps) in the simulated world of tests/world.py, no engine, a few seconds a map.
Says for every map: which lamps burn at every camera of its list, whether flags, hours, power cuts and broken lamps work, and what in the list and in the map does not fit together."""
import os, subprocess, sys
from pathlib import Path

HERE = Path(__file__).resolve().parent
CH1 = HERE.parents[1]
sys.path.insert(0, str(CH1 / "tools"))
sys.path.insert(0, str(CH1 / "tests"))
import core, world  # noqa: E402

SHARED = CH1 / "src/shared"
EXTRA = """
function Inst:GetSunDirection() local h, l = math.rad((self.ClockTime - 6) * 15), math.rad(self.GeographicLatitude - 23.5) return v3(math.cos(h) * math.cos(l), math.sin(h) * math.cos(l), math.sin(l)) end
function Inst:SetTextureOffset() end function Inst:Emit() end function Inst:Clear() end function Inst:IsCollisionGroupRegistered() return false end
do local L = service("Lighting") for k, v in { ClockTime = 14, GeographicLatitude = 41, Brightness = 1, ColorShift_Top = Color3.new(), Ambient = Color3.new(), OutdoorAmbient = Color3.new(), EnvironmentDiffuseScale = 0, EnvironmentSpecularScale = 0, ExposureCompensation = 0, GlobalShadows = true, FogStart = 0, FogEnd = 1e5 } do L[k] = v end end
do local old = Instance.new Instance = { new = function(c, parent) local i = old(c, parent) if c == "PointLight" or c == "SpotLight" then for k, v in { Range = 8, Color = Color3.new(1, 1, 1), Shadows = false, Angle = 90 } do i._p.props[k] = v end elseif c == "Part" and not i._p.props.Orientation then i._p.props.Orientation = v3(0, 0, 0) end return i end } end
workspace._p.props.GlobalWind = v3(0, 0, 0)
do local was = MT.__index MT.__index = function(self, k) local p = rawget(self, "_p") if p.class == "Attachment" and (k == "Position" or k == "WorldPosition") then return k == "Position" and (p.props.CFrame or CFrame.new()).Position or self.WorldCFrame.Position end return was(self, k) end end
function Inst:JSONDecode(s) local i = 1 local function at() i = string.find(s, "%S", i) or #s + 1 return string.sub(s, i, i) end
	local function val() local c = at()
		if c == "{" then i += 1 local o = {} if at() == "}" then i += 1 return o end while true do at() local k = val() at() i += 1 o[k] = val() local d = at() i += 1 if d == "}" then return o end end
		elseif c == "[" then i += 1 local o, n = {}, 0 if at() == "]" then i += 1 return o end while true do n += 1 o[n] = val() local d = at() i += 1 if d == "]" then return o end end
		elseif c == '"' then local j = i + 1 while true do local q = string.find(s, '["\\]', j) if string.sub(s, q, q) == '"' then local t = string.sub(s, i + 1, q - 1) i = q + 1 return (string.gsub(t, "\\(.)", "%1")) end j = q + 2 end
		else local _, e, w = string.find(s, "^([%w%.%+%-]+)", i) i = e + 1 if w == "true" then return true elseif w == "false" then return false elseif w == "null" then return nil end return tonumber(w) end end
	return val() end
VM.Abs = function(a) return v3(math.abs(a.X), math.abs(a.Y), math.abs(a.Z)) end VM.Max = function(a, b) return v3(math.max(a.X, b.X), math.max(a.Y, b.Y), math.max(a.Z, b.Z)) end VM.Min = function(a, b) return v3(math.min(a.X, b.X), math.min(a.Y, b.Y), math.min(a.Z, b.Z)) end
local function deep(v) if realtype(v) ~= "table" or getmetatable(v) then return v end local o = {} for k, x in v do o[k] = deep(x) end return o end
"""

# we only look at lamps: a prop whose pictures are not here is an empty box that has every part one asks it for, and the tools of the material steps (K.m3 ..) do nothing
STAND_IN = """do local was = K.prop K.prop = function(...) local ok, m = pcall(was, ...) if ok and m then return m end
	m = Instance.new('Model') rawset(m, 'FindFirstChild', function(self, name) local p = Instance.new('Part') p.Name = name p.Parent = self return p end) return m end end
for _, name in { 'm3', 'm4', 'church' } do K[name] = K[name] or setmetatable({ LOOK = {} }, { __index = function() return function() return Instance.new('Model') end end }) end
"""


def play(n, test):
    """runs a test text (offline.lua, preview.lua) on the real map n, gives back what it printed"""
    out = ["local rawprint = print", (CH1 / "tests/bot_world.luau").read_text().replace("LAG_VALUE", "0"), EXTRA]

    def mod(name, parent, path):
        out.append(f"module({name!r}, {parent}, function(script)\n{path.read_text()}\nend)")
    for m in ("Clock", "Late", "Ids", "LookKit", "Flicker", "Judge", "Shine", "Rain", "Air", "Graphics", "AlleyData"):
        mod(m, "RSs", SHARED / f"{m}.lua")
    out.append('module("Flames", RSs, function() return { map = function() end, candles = function() return {} end } end)')
    out.extend(world.maps("", {n}) if n != "Map_Nobody" else ["local IDS = {} local f = Instance.new('Folder') f.Name = 'Maps' f.Parent = SS local l = Instance.new('Folder') l.Name = 'Look' l.Parent = RSs"])
    kit = "local pk = (function() " + (CH1 / "build/propkit.lua").read_text() + "\nend)() pk(K)\n" + STAND_IN
    out = [x.replace("end)() mk(K)\n", "end)() mk(K)\n" + kit) for x in out]
    lst = SHARED / "Look" / f"{n}.lua"
    if lst.exists():
        mod(n, "RSs.Look", lst)
    out.append(f"run('MapLife', function(script)\n{(CH1 / 'src/client/MapLife.client.lua').read_text()}\nend)")
    out.append(f"run('test', function(script)\nlocal NAME = {n!r}\n{test}\nend)")
    out.append('for _ = 1, 12000 do advance(1 / 30) if _G.DONE then break end end rawprint(table.concat(LOG, "\\n"))')
    f = core.SCRATCH / f"runs/bots/look_{n}_{os.getpid()}.luau"
    f.parent.mkdir(parents=True, exist_ok=True)
    f.write_text("\n".join(out))
    try:
        r = subprocess.run([str(core.LUAU / "luau"), "-O1", str(f)], capture_output=True, text=True, timeout=600)
    finally:
        f.unlink(missing_ok=True)
    return r.stdout + r.stderr


def main():
    names = sys.argv[1:] or [f.stem for f in sorted((SHARED / "Look").glob("*.lua"))]
    lost = 0
    for n in names:
        text = play(n, (HERE / "offline.lua").read_text())
        keep = [l[14:] if l[:7].strip().replace(".", "").isdigit() and l[8:14] == "print " else l for l in text.splitlines()]
        print("\n".join(keep)[-6000:], flush=True)
        lost += "ALL GOOD" not in text
    return 1 if lost else 0


if __name__ == "__main__":
    sys.exit(main())
