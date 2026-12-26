local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local player = Players.LocalPlayer

local gui = Instance.new("ScreenGui")
gui.Name = "HitFx"
gui.IgnoreGuiInset = true
gui.ScreenInsets = Enum.ScreenInsets.None
gui.ResetOnSpawn = false
gui.DisplayOrder = 0
gui.Parent = player:WaitForChild("PlayerGui")

local edge = Instance.new("ImageLabel")
edge.Name = "HitEdge"
edge.BackgroundTransparency = 1
edge.Size = UDim2.fromScale(1, 1)
edge.Image = "rbxassetid://114253340374061"
edge.ImageColor3 = Color3.fromRGB(165, 10, 10)
edge.ImageTransparency = 1
edge.Parent = gui

local flash = Instance.new("Frame")
flash.Name = "HitFlash"
flash.BorderSizePixel = 0
flash.Size = UDim2.fromScale(1, 1)
flash.BackgroundColor3 = Color3.fromRGB(255, 70, 50)
flash.BackgroundTransparency = 1
flash.Parent = gui

local grade = nil
local hitAt = -10
local power = 0
local side = 1
local idle = true

local function onHit(k)
	local now = os.clock()
	local left = math.max(0, 1 - (now - hitAt) / 0.8)
	power = math.max(power * left, k)
	hitAt = now
	side = math.random() < 0.5 and -1 or 1
	idle = false
	local camera = workspace.CurrentCamera
	if not (grade and grade.Parent == camera) and camera then
		if grade then
			grade:Destroy()
		end
		grade = Instance.new("ColorCorrectionEffect")
		grade.Name = "HitFx"
		grade.Enabled = false
		grade.Parent = camera
	end
end

local function watch(character)
	local humanoid = character:WaitForChild("Humanoid", 10)
	if not humanoid then
		return
	end
	local last = humanoid.Health
	local lastMax, maxAt = humanoid.MaxHealth, 0
	humanoid.HealthChanged:Connect(function(health)
		if humanoid.MaxHealth ~= lastMax then
			lastMax, maxAt = humanoid.MaxHealth, os.clock()
		end
		local drop = last - health
		if drop > 0.5 and last > 0 and os.clock() - maxAt > 0.2 then
			onHit(health <= 0 and 1 or math.clamp(0.35 + drop / 40, 0.35, 1))
		end
		last = health
	end)
end

player.CharacterAdded:Connect(watch)
if player.Character then
	task.spawn(watch, player.Character)
end

RunService:BindToRenderStep("HitFx", Enum.RenderPriority.Camera.Value + 1, function()
	if idle then
		return
	end
	local t = os.clock() - hitAt
	if t > 0.85 then
		idle = true
		power = 0
		edge.ImageTransparency = 1
		flash.BackgroundTransparency = 1
		if grade then
			grade.Enabled = false
		end
		return
	end
	local rise = math.clamp(t / 0.05, 0, 1)
	local a = power * rise * (math.max(0, 1 - math.max(0, t - 0.05) / 0.8) ^ 1.5)
	edge.ImageTransparency = 1 - 0.85 * a
	flash.BackgroundTransparency = 1 - 0.16 * power * math.max(0, 1 - t / 0.12)
	if grade then
		grade.Enabled = true
		grade.Saturation = -0.35 * a
		grade.Contrast = 0.08 * a
		grade.TintColor = Color3.new(1, 1 - 0.1 * a, 1 - 0.1 * a)
	end
	local camera = workspace.CurrentCamera
	if camera then
		local e = power * math.clamp(t / 0.03, 0, 1) * math.exp(-t * 9) * math.cos(t * 22)
		camera.CFrame *= CFrame.Angles(math.rad(2.2) * e, 0, math.rad(1.6) * e * side)
	end
end)
