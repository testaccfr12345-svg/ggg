local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local SoundService = game:GetService("SoundService")

local WorldSound = require(ReplicatedStorage:WaitForChild("WorldSound"))
local player = Players.LocalPlayer
local rng = Random.new()

local WARN = { at = 15, gap = { 30, 50 }, first = 2 }
local FX = { blur = 14, dark = 0.3 }
local due = 0
local below = false

local blur = Instance.new("BlurEffect")
blur.Size = 0
blur.Enabled = false
local tint = Instance.new("ColorCorrectionEffect")
tint.Enabled = false

local gui = Instance.new("ScreenGui")
gui.Name = "FaintFade"
gui.IgnoreGuiInset = true
gui.ResetOnSpawn = false
gui.DisplayOrder = 50
local shade = Instance.new("Frame")
shade.Size = UDim2.fromScale(1, 1)
shade.BackgroundColor3 = Color3.new(0, 0, 0)
shade.BackgroundTransparency = 1
shade.BorderSizePixel = 0
shade.Active = false
shade.Parent = gui
gui.Parent = player:WaitForChild("PlayerGui")

local function growl()
	WorldSound.play(SoundService, WorldSound.IDS.growl, 0.75, 1, 10)
end

local weight, was = 0, false
RunService:BindToRenderStep("FaintCamera", Enum.RenderPriority.Camera.Value + 2, function(dt)
	local character = player.Character
	local fainted = character ~= nil and character:GetAttribute("Fainted") == true
	if fainted and not was and (tonumber(player:GetAttribute("Hunger")) or 1) <= 0 then
		growl()
		due = os.clock() + rng:NextNumber(WARN.gap[1], WARN.gap[2])
	end
	was = fainted
	weight = math.clamp(weight + (fainted and dt / 1.2 or -dt / 1.5), 0, 1)
	local camera = workspace.CurrentCamera
	if blur.Parent ~= camera then
		blur.Parent = camera
		tint.Parent = camera
	end
	local on = weight > 0.001
	blur.Enabled, tint.Enabled = on, on
	if not on then
		shade.BackgroundTransparency = 1
		return
	end
	local w = weight * weight * (3 - 2 * weight)
	blur.Size = FX.blur * w
	tint.Saturation = -0.6 * w
	tint.Brightness = -0.08 * w
	shade.BackgroundTransparency = 1 - FX.dark * w
end)

local edge = Instance.new("ImageLabel")
edge.BackgroundTransparency = 1
edge.Size = UDim2.fromScale(1, 1)
edge.Image = "rbxassetid://114253340374061"
edge.ImageTransparency = 1
edge.ZIndex = 0
edge.Parent = gui
local needTint = Instance.new("ColorCorrectionEffect")
needTint.Enabled = false
local needBlur = Instance.new("BlurEffect")
needBlur.Size = 0
needBlur.Enabled = false
local need = { starve = 0, dry = 0, hurt = 0 }
RunService:BindToRenderStep("NeedFx", Enum.RenderPriority.Camera.Value + 3, function(dt)
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	local alive = humanoid ~= nil and humanoid.Health > 0
	local hp = alive and humanoid.Health / math.max(humanoid.MaxHealth, 1) or 1
	local k = math.min(1, dt * 1.5)
	need.starve += ((alive and (tonumber(player:GetAttribute("Hunger")) or 100) <= 0 and 1 or 0) - need.starve) * k
	need.dry += ((alive and (tonumber(player:GetAttribute("Thirst")) or 100) <= 0 and 1 or 0) - need.dry) * k
	need.hurt += ((alive and math.clamp((0.35 - hp) / 0.25, 0, 1) or 0) - need.hurt) * k
	local camera = workspace.CurrentCamera
	if needTint.Parent ~= camera then
		needTint.Parent = camera
		needBlur.Parent = camera
	end
	local hungry = math.max(need.starve, need.dry)
	local red = need.hurt
	local on = hungry > 0.01 or red > 0.01
	needTint.Enabled = on
	needBlur.Enabled = need.dry > 0.01
	if not on then
		edge.ImageTransparency = 1
		return
	end
	local t = os.clock()
	local slow = 0.5 + 0.5 * math.sin(t * 1.6)
	local beat = math.max(0, math.sin(t * 7.5)) ^ 6 + 0.6 * math.max(0, math.sin(t * 7.5 - 1.1)) ^ 6
	edge.ImageTransparency = 1 - math.max(hungry * (0.35 + 0.15 * slow), red * (0.45 + 0.4 * beat))
	edge.ImageColor3 = Color3.fromRGB(14, 8, 6):Lerp(Color3.fromRGB(150, 8, 8), red / (red + hungry))
	needTint.Saturation = -0.35 * hungry - 0.25 * red
	needTint.Brightness = -0.04 * hungry
	needTint.TintColor = Color3.new(1, 1, 1):Lerp(Color3.fromRGB(255, 236, 205), need.dry * 0.6)
	needBlur.Size = need.dry * (1 + 2.5 * slow)
end)

player.CharacterAdded:Connect(function()
	weight, was = 0, false
end)

while true do
	task.wait(1)
	local value = tonumber(player:GetAttribute("Hunger"))
	local now = os.clock()
	if not value or value > WARN.at then
		below = false
	else
		if not below then
			below = true
			due = math.max(due, now + WARN.first)
		end
		local character = player.Character
		local humanoid = character and character:FindFirstChildOfClass("Humanoid")
		if now >= due and humanoid and humanoid.Health > 0 and not player:GetAttribute("Sleeping") then
			due = now + rng:NextNumber(WARN.gap[1], WARN.gap[2])
			growl()
		end
	end
end
