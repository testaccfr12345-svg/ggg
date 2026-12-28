local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local SS = game:GetService("ServerStorage")
local Lighting = game:GetService("Lighting")

local remote = RS:WaitForChild("StartChapter")
local MISSIONS = { "Map_M1", "Map_Warehouse" }
local ONLY = workspace:GetAttribute("StartMap") -- build.py --map NAME: right into this map without the menu, "none" = stay on the empty ground
local current

local function applyLook(m)
	local g = function(k) return m:GetAttribute(k) end
	Lighting.ClockTime = g("ClockTime")
	Lighting.GeographicLatitude = g("Latitude") or 41.7
	Lighting.ColorShift_Top = g("ShiftTop") or Color3.new()
	Lighting.Brightness = g("Brightness")
	Lighting.Ambient = g("Ambient")
	Lighting.OutdoorAmbient = g("OutdoorAmbient")
	Lighting.EnvironmentDiffuseScale = g("EnvDiffuse")
	Lighting.EnvironmentSpecularScale = g("EnvSpecular")
	Lighting.ExposureCompensation = g("Exposure")
	Lighting.GlobalShadows = true
	Lighting.FogEnd = 100000
	for _, c in ipairs(Lighting:GetChildren()) do
		if c:IsA("Atmosphere") or c:IsA("PostEffect") or c:IsA("Sky") then c:Destroy() end
	end
	local at = Instance.new("Atmosphere")
	at.Density = g("AtmoDensity")
	at.Offset = g("AtmoOffset")
	at.Color = g("AtmoColor")
	at.Decay = g("AtmoDecay")
	at.Glare = 0
	at.Haze = g("AtmoHaze")
	at.Parent = Lighting
	local sky = m:FindFirstChildOfClass("Sky")
	if sky then sky:Clone().Parent = Lighting end
	local cc = Instance.new("ColorCorrectionEffect")
	cc.Contrast = g("CCContrast")
	cc.Saturation = g("CCSaturation")
	cc.TintColor = g("CCTint")
	cc.Brightness = g("CCBrightness") or 0
	cc.Parent = Lighting
	local bl = Instance.new("BloomEffect")
	bl.Intensity = g("BloomIntensity")
	bl.Size = g("BloomSize")
	bl.Threshold = g("BloomThreshold")
	bl.Parent = Lighting
end

local function loadMap(name)
	if current and current.Name == name then return current end
	if current then current:Destroy() end
	workspace:SetAttribute("MapReady", nil)
	for _, n in ipairs({ "EnemyTestYard", "Baseplate" }) do -- the empty test ground stands in the way
		local x = workspace:FindFirstChild(n)
		if x then x.Parent = SS end
	end
	current = SS.Maps[name]:Clone()
	current.Parent = workspace
	applyLook(current)
	workspace:SetAttribute("MapReady", name)
	return current
end

local started = {}

local function place(player, c)
	if ONLY == "none" then return end
	local root = c:WaitForChild("HumanoidRootPart")
	local start = started[player] and current and current:FindFirstChild("PlayerStart")
	if start then
		c:PivotTo(start.CFrame + Vector3.new(0, 3, 0))
		root.Anchored = false
	else
		root.Anchored = true
	end
end

local function start(player)
	if started[player] then return end
	started[player] = true
	if ONLY == "none" then return end
	loadMap(ONLY or MISSIONS[1])
	if player.Character then place(player, player.Character) end
end

Players.PlayerAdded:Connect(function(player)
	player.CharacterAdded:Connect(function(c) place(player, c) end)
	if player.Character then place(player, player.Character) end
	if not game:GetService("StarterGui"):FindFirstChild("MainMenu") then start(player) end
end)

remote.OnServerEvent:Connect(function(player, chapter)
	if chapter ~= 1 then return end
	start(player)
end)
Players.PlayerRemoving:Connect(function(p) started[p] = nil end)
