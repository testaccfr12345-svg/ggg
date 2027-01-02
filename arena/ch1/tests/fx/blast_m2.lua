-- the salt hall of the real map of mission 2 goes up, from a van that drives away (mark CamBlast, way vanout). Needs a place built with --map Map_M2: OPT_PLACE is read by run.py. Second 6 = second 0
local RS, RunService = game:GetService("ReplicatedStorage"), game:GetService("RunService")
local V = Vector3.new
local map = T.untilTrue(function()
	local n = workspace:GetAttribute("MapReady")
	return n and workspace:FindFirstChild(n)
end, 20)
local Blast = require(RS.Blast)
Stage.adopt(map)
T.clean()
local x0 = tonumber(OPT.FROM or "118")
local van, window = Stage.van(CFrame.new(x0, 4, -60) * CFrame.Angles(0, math.rad(90), 0))
local start
local x = x0
RunService:BindToRenderStep("TestVan", 202, function(dt)
	if start then
		x += math.min(20, (T.now() - start) * 6 + 9) * dt
	end
	local t = T.now()
	local bump = 0.05 * math.noise(t * 3.1, 0.3) + 0.03 * math.noise(t * 9.2, 4)
	van:PivotTo(CFrame.new(x, 5.4 + bump, -60) * CFrame.Angles(0, math.rad(90), 0) * CFrame.Angles(bump * 0.02, 0, 0.012 * math.noise(t * 1.4, 7)))
end)
T.cam(V(x0, 9, -60), V(20, 14, -30), 70)
RunService:BindToRenderStep("TestShake", 3001, function()
	local cam = workspace.CurrentCamera
	local q = Blast.turn()
	cam.CFrame = CFrame.lookAt(van:GetPivot() * V(-0.6, 3.4, -5.4), V(6, 20, -22)) * CFrame.Angles(math.rad(q.X), math.rad(q.Y), math.rad(q.Z)) -- he kneels at the open door and looks back at the hall
	cam.Focus = cam.CFrame * CFrame.new(0, 0, -10)
end)
task.wait(6 - T.now())
start = T.now()
local north = V(0, 0, -1)
local h = Blast.far(CFrame.lookAlong(V(0, 4, 0), north), V(72, 26, 92), { window = window, late = 0.8, gaps = { { CFrame.lookAlong(V(0, 9, -46), north), 12, 10 }, { CFrame.lookAlong(V(-27, 7.8, -46), north), 4.5, 7.5 } } })
print(string.format("starts at %.3f, the wave arrives after %.3f", T.now(), h.arrives))
