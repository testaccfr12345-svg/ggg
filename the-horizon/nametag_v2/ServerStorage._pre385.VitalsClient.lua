local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local SoundService = game:GetService("SoundService")

local WorldSound = require(ReplicatedStorage:WaitForChild("WorldSound"))
local player = Players.LocalPlayer
local rng = Random.new()

local WARN = { at = 15, gap = { 30, 50 }, first = 2 }
local FX = { blur = 14, dark = 0.3, sway = 0.05, roll = 0.08, rate = 1.4 }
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

local weight, was, clock = 0, false, 0
RunService:BindToRenderStep("FaintCamera", Enum.RenderPriority.Camera.Value + 2, function(dt)
	local character = player.Character
	local fainted = character ~= nil and character:GetAttribute("Fainted") == true
	if fainted and not was then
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
	clock += dt * FX.rate
	blur.Size = FX.blur * w
	tint.Saturation = -0.6 * w
	tint.Brightness = -0.08 * w
	shade.BackgroundTransparency = 1 - FX.dark * w
	if camera then
		camera.CFrame *= CFrame.Angles(math.sin(clock * 0.9) * FX.sway * w, math.sin(clock * 0.6) * FX.sway * w, math.sin(clock * 0.7) * FX.roll * w)
	end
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