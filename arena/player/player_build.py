import json, os
D = os.path.dirname(os.path.abspath(__file__))
cli = open(os.path.join(D, "PlayerController.client.lua")).read()
srv = open(os.path.join(D, "PlayerServer.server.lua")).read()
fists = open(os.path.join(D, "AKM_Fists.client.lua")).read()
btns = open(os.path.join(D, "TouchButtons.client.lua")).read()
code = '''
local SP = game:GetService("StarterPlayer")
local SSS = game:GetService("ServerScriptService")
local L = game:GetService("Lighting")
local function put(parent, cls, name, src, disabled)
	local s = parent:FindFirstChild(name)
	if s then s:Destroy() end
	s = Instance.new(cls)
	s.Name = name
	if src then s.Source = src end
	if disabled ~= nil then s.Disabled = disabled end
	s.Parent = parent
	return s
end
put(SP.StarterPlayerScripts, "LocalScript", "PlayerController", [==[''' + cli + ''']==])
local old = SP.StarterPlayerScripts:FindFirstChild("FistsView")
if old then old:Destroy() end
put(SP.StarterPlayerScripts, "LocalScript", "AKM_Fists", [==[''' + fists + ''']==])
put(SP.StarterPlayerScripts, "LocalScript", "TouchButtons", [==[''' + btns + ''']==])
for _, n in ipairs({ "HurtFlash", "EnemyAnim" }) do
	local x = SP.StarterPlayerScripts:FindFirstChild(n)
	if x then x:Destroy() end
end
for _, n in ipairs({ "EnemyAI" }) do
	local x = SSS:FindFirstChild(n)
	if x then x:Destroy() end
end
for _, n in ipairs({ "Punch", "PunchSwing", "PlayerHit" }) do
	local x = game:GetService("ReplicatedStorage"):FindFirstChild(n)
	if x then x:Destroy() end
end
for _, n in ipairs({ "Enemies", "EnemySpawns" }) do
	local x = workspace:FindFirstChild(n)
	if x then x:Destroy() end
end
put(SSS, "Script", "PlayerServer", [==[''' + srv + ''']==])
put(SP.StarterCharacterScripts, "Script", "Health", "", true)
SP.CameraMode = Enum.CameraMode.LockFirstPerson
SP.CameraMaxZoomDistance = 0.5
SP.CharacterWalkSpeed = 16
SP.CharacterUseJumpPower = false
SP.CharacterJumpHeight = 4.5
local ml = SSS:FindFirstChild("MapLoader")
if ml then ml.Disabled = true end
for _, n in ipairs({ "Map_Alley", "Map_Warehouse", "PreviewTmp" }) do
	local m = workspace:FindFirstChild(n)
	if m then m:Destroy() end
end
local bp = workspace:FindFirstChild("Baseplate") or Instance.new("Part")
bp.Name = "Baseplate"
bp.Size = Vector3.new(512, 4, 512)
bp.Position = Vector3.new(0, -2, 0)
bp.Anchored = true
bp.Material = Enum.Material.Concrete
bp.Color = Color3.fromRGB(99, 95, 98)
bp.TopSurface = Enum.SurfaceType.Smooth
bp.Parent = workspace
local sp = workspace:FindFirstChildOfClass("SpawnLocation")
if sp then sp.Position = Vector3.new(0, 0.5, 0) sp.Anchored = true end
for _, c in ipairs(L:GetChildren()) do
	if c:IsA("Atmosphere") or c:IsA("PostEffect") or c:IsA("Sky") then c:Destroy() end
end
L.ClockTime = 14
L.Brightness = 2
L.Ambient = Color3.fromRGB(70, 70, 70)
L.OutdoorAmbient = Color3.fromRGB(128, 128, 128)
L.ExposureCompensation = 0
L.EnvironmentDiffuseScale = 1
L.EnvironmentSpecularScale = 1
L.FogEnd = 100000
return true
'''
print(json.dumps({"target": "edit", "code": code}))
