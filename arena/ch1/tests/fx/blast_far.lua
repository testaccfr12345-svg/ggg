-- the same through the back doors of the van that drives away. Second 2.5 = second 0. OPT_FROM = studs behind the quay the van is at that moment
local RS, RunService = game:GetService("ReplicatedStorage"), game:GetService("RunService")
local Graphics = require(RS.Graphics)
Stage.hall(DAY)
Stage.look(DAY)
Stage.part("Road", Vector3.new(60, 2, 900), Vector3.new(0, -1.02, 560), Color3.fromRGB(58, 60, 64), Enum.Material.Asphalt)
for i = 0, 40 do
	Stage.part("Dash", Vector3.new(0.5, 0.04, 6), Vector3.new(0, 0, 130 + i * 20), Color3.fromRGB(180, 180, 176), Enum.Material.SmoothPlastic)
	if i % 3 == 0 then
		Stage.part("Post", Vector3.new(0.6, 18, 0.6), Vector3.new(-18, 9, 130 + i * 20), Color3.fromRGB(60, 62, 66), Enum.Material.Metal)
	end
end
Graphics.look(Stage.map)
Graphics.set(LEVEL)
Graphics.rain(0, 0)
local Blast = require(RS.Blast)
T.clean()
local z0 = tonumber(OPT.FROM or "120")
local van, window = Stage.van(CFrame.new(0, 1.6, z0))
local start
local z = z0
T.cam(Vector3.new(0.4, 5.6, z0 + 3.4), Vector3.new(0, 9, -65), 70)
RunService:BindToRenderStep("TestVan", 202, function(dt)
	if start then
		z += math.min(34, (T.now() - start) * 9 + 14) * dt
	end
	local t = T.now()
	local bump = 0.05 * math.noise(t * 3.1, 0.3) + 0.03 * math.noise(t * 9.2, 4)
	van:PivotTo(CFrame.new(0, 1.6 + bump, z) * CFrame.Angles(bump * 0.02, 0, 0.012 * math.noise(t * 1.4, 7)))
end)
RunService:BindToRenderStep("TestShake", 3001, function()
	local cam = workspace.CurrentCamera
	local q = Blast.turn()
	cam.CFrame = van:GetPivot() * CFrame.lookAt(Vector3.new(0.5, 3.4, -3.6), Vector3.new(-0.1, 3.9, -12)) * CFrame.Angles(math.rad(q.X), math.rad(q.Y), math.rad(q.Z))
	cam.Focus = cam.CFrame * CFrame.new(0, 0, -10)
end)
task.wait(2.5 - T.now())
start = T.now()
local h = Blast.far(CFrame.lookAlong(Vector3.new(0, 0, -110), Vector3.zAxis), 1, { window = window })
print(string.format("starts at %.3f, the wave arrives after %.3f", T.now(), h.arrives))
