local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local SoundService = game:GetService("SoundService")
local TweenService = game:GetService("TweenService")

local WorldSound = require(ReplicatedStorage:WaitForChild("WorldSound"))
local player = Players.LocalPlayer
local rng = Random.new()

local WARN = { at = 15, gap = { 30, 50 }, first = 2 }
local due = { Hunger = 0, Thirst = 0 }
local below = { Hunger = false, Thirst = false }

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

local function limbs(character, on)
	for _, part in ipairs(character:GetChildren()) do
		if part:IsA("BasePart") and (part.Name:find("Arm") or part.Name:find("Leg")) then
			part.CanCollide = on
		end
	end
end

local fainted = false
RunService.Stepped:Connect(function()
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if not humanoid then
		return
	end
	if character:GetAttribute("Fainted") then
		if not fainted then
			fainted = true
			local root = character:FindFirstChild("HumanoidRootPart")
			if root then
				root.AssemblyLinearVelocity += root.CFrame.LookVector * 3
			end
			TweenService:Create(shade, TweenInfo.new(1.2), { BackgroundTransparency = 0.25 }):Play()
		end
		limbs(character, true)
		local state = humanoid:GetState()
		if state ~= Enum.HumanoidStateType.Physics and state ~= Enum.HumanoidStateType.Dead then
			humanoid:ChangeState(Enum.HumanoidStateType.Physics)
		end
	elseif fainted then
		fainted = false
		limbs(character, false)
		TweenService:Create(shade, TweenInfo.new(0.8), { BackgroundTransparency = 1 }):Play()
		if humanoid.Health > 0 then
			humanoid:ChangeState(Enum.HumanoidStateType.GettingUp)
		end
	end
end)

player.CharacterAdded:Connect(function()
	fainted = false
	shade.BackgroundTransparency = 1
end)

local function warn(name, kind)
	local value = tonumber(player:GetAttribute(name))
	local now = os.clock()
	if not value or value > WARN.at then
		below[name] = false
		return
	end
	if not below[name] then
		below[name] = true
		due[name] = math.max(due[name], now + WARN.first)
	end
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if now >= due[name] and humanoid and humanoid.Health > 0 and not player:GetAttribute("Sleeping") then
		due[name] = now + rng:NextNumber(WARN.gap[1], WARN.gap[2])
		WorldSound.play(SoundService, WorldSound.IDS[kind], kind == "growl" and 0.7 or 0.6, 1, 10)
	end
end

while true do
	task.wait(1)
	warn("Hunger", "growl")
	warn("Thirst", "thirst")
end