local L = game:GetService("Lighting")
for _, c in ipairs(L:GetChildren()) do c:Destroy() end
L.ClockTime = 10.4; L.GeographicLatitude = 20; L.Brightness = 3; L.Ambient = Color3.fromRGB(150, 146, 136); L.OutdoorAmbient = Color3.fromRGB(150, 146, 136); L.FogEnd = 1e6; L.GlobalShadows = true; L.ExposureCompensation = 0.25; L.EnvironmentDiffuseScale = 0; L.EnvironmentSpecularScale = 0; L.ColorShift_Top = Color3.fromRGB(40, 26, 8)
local wall = Instance.new("Part"); wall.Anchored = true; wall.Size = Vector3.new(400, 400, 1); wall.CFrame = CFrame.new(0, 500, 60); wall.Material = Enum.Material.Neon; wall.Color = Color3.new(0, 0, 0); wall.CastShadow = false; wall.Parent = workspace
local src = game.ServerStorage:FindFirstChild("Zombies", true)
local A = CFrame.Angles
local r = math.rad
for i, look in ipairs({ { "Zombie 2", 30, 84, 66 }, { "Zombie 2", -24, 62, 80 }, { "Zombie 1", 30, 84, 66 } }) do
	local m = src[look[1]]:Clone()
	local hum = m:FindFirstChildOfClass("Humanoid") if hum then hum:Destroy() end
	local t = m.Torso
	local limb = { ["Right Arm"] = { "R_Arm" }, ["Left Arm"] = { "L_Arm" }, Head = { "Hat" }, Torso = { "Body" } }
	local rel = {}
	for p, list in pairs(limb) do for _, n in ipairs(list) do if m:FindFirstChild(n) then rel[m[n]] = { m[p], m[p].CFrame:Inverse() * m[n].CFrame } end end end
	local J = {}
	for _, n in ipairs({ "Right Shoulder", "Left Shoulder", "Neck" }) do local j = t:FindFirstChild(n) J[n] = { j.Part1, j.C0, j.C1 } end
	for _, d in ipairs(m:GetDescendants()) do
		if d:IsA("JointInstance") or d:IsA("WeldConstraint") then d:Destroy() elseif d:IsA("BasePart") then d.Anchored = true d.CanCollide = false end
	end
	for _, n in ipairs({ "Left Leg", "Right Leg", "L_Leg", "R_Leg" }) do if m:FindFirstChild(n) then m[n]:Destroy() end end
	t.CFrame = CFrame.new((i - 2) * 8, 500, 0) * A(0, r(look[2]), 0) * A(r(-9), 0, 0)
	local function set(n, a) local j = J[n] j[1].CFrame = t.CFrame * j[2] * a * j[3]:Inverse() end
	set("Right Shoulder", A(0, 0, r(look[3]))) set("Left Shoulder", A(0, 0, r(-look[4]))) set("Neck", A(r(5), 0, r(-6)))
	for part, x in pairs(rel) do part.CFrame = x[1].CFrame * x[2] end
	m.Parent = workspace
end
task.delay(6, function() wall.Color = Color3.new(0.45, 0.45, 0.45) end)
