#!/usr/bin/env python3
"""writes a bot that counts what is in the picture at 5 places, on level 1 and 3: python3 measure.py OUT.lua, then tools/play.py PLACE --client OUT.lua@3 --secs 20 --every-frame"""
import json, sys
from pathlib import Path
CH1 = Path(__file__).resolve().parents[3]; T = {}
for f in sorted((CH1 / 'assets').glob('ids*.json')):
    for k, v in json.loads(f.read_text()).items():
        if v.get('kind') == 'mesh' and v.get('tris'): T[str(v['id'])] = v['tris']
open(sys.argv[1], 'w').write('local TRI = { ' + ', '.join(f'["{k}"]={v}' for k, v in T.items()) + ' }\n' + '''
local map = workspace:WaitForChild("Map_M4", 20)
T.clean()
local V = { street = { -8, 19.5, -104, -15, 20, -84 }, foot = { -14, 4.5, -3, -9, 4.6, 60 }, car = { -12.6, 4.5, 103, -18, 2.6, 92 }, cross = { 25, 4.5, 56, -36, 4.2, 50 }, road = { -8, 19.5, -99, 22, 21, -128 } }
local G = T.script([[ shared.look = require(game.ReplicatedStorage.Graphics) ]])
task.wait(0.3)
local all, meshes = 0, 0
for _, p in map:GetDescendants() do if p:IsA("BasePart") then all += 1 if p:IsA("MeshPart") then meshes += 1 end end end
print("COUNT parts", all, "meshes", meshes)
for _, level in { 1, 3 } do
	shared.look.set(level)
	for n, v in V do
		T.cam(Vector3.new(v[1], v[2], v[3]), Vector3.new(v[4], v[5], v[6]))
		task.wait(0.6)
		local cam, tri, parts, lamps, shadow = workspace.CurrentCamera, 0, 0, 0, 0
		local cf, size = cam.CFrame, cam.ViewportSize
		local ty = math.tan(math.rad(cam.FieldOfView / 2)); local tx = ty * size.X / size.Y
		for _, p in map:GetDescendants() do
			if p:IsA("BasePart") and p.Transparency < 1 and p.LocalTransparencyModifier < 1 then
				local q, r = cf:PointToObjectSpace(p.Position), p.Size.Magnitude / 2
				if -q.Z > -r and math.abs(q.X) - r * 1.3 < math.max(-q.Z, 0) * tx + 1 and math.abs(q.Y) - r * 1.2 < math.max(-q.Z, 0) * ty + 1 then
					parts += 1
					tri += p:IsA("MeshPart") and (TRI[string.match(p.MeshId, "%d+") or ""] or 0) or 12
				end
			elseif p:IsA("Light") and p.Enabled then lamps += 1 shadow += p.Shadows and 1 or 0 end
		end
		local t0, k = os.clock(), 0
		for _ = 1, 12 do game:GetService("RunService").RenderStepped:Wait() k += 1 end
		print(string.format("COUNT level %d %s: parts %d, triangles %d, lamps %d (shadow %d), frame %.1f ms", level, n, parts, tri, lamps, shadow, (os.clock() - t0) / k * 1000))
	end
end
''')
