-- TEST: a plain R6 rig named grovelgraves that walks around near the spawn (for checking the name tag)
local Players = game:GetService("Players")
local folder = workspace:FindFirstChild("TagTestRigs") or Instance.new("Folder")
folder.Name = "TagTestRigs"
folder.Parent = workspace
local desc = Instance.new("HumanoidDescription")
for _, k in ipairs({ "HeadColor", "LeftArmColor", "RightArmColor" }) do desc[k] = Color3.fromRGB(204, 142, 105) end
desc.TorsoColor = Color3.fromRGB(230, 230, 228) desc.LeftLegColor = Color3.fromRGB(150, 130, 90) desc.RightLegColor = Color3.fromRGB(150, 130, 90)
local rig = Players:CreateHumanoidModelFromDescription(desc, Enum.HumanoidRigType.R6)
rig.Name = "grovelgraves"
rig:PivotTo(CFrame.new(8, 4, 0))
rig.Humanoid.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
rig.Humanoid.WalkSpeed = 10
rig.Parent = folder
local animator = rig.Humanoid:FindFirstChildOfClass("Animator") or Instance.new("Animator", rig.Humanoid)
local a = Instance.new("Animation") a.AnimationId = "rbxassetid://180426354" -- Roblox R6 walk
local walk = animator:LoadAnimation(a)
local i = Instance.new("Animation") i.AnimationId = "rbxassetid://180435571" -- Roblox R6 idle
local idle = animator:LoadAnimation(i)
idle:Play()
rig.Humanoid.Running:Connect(function(speed)
	if speed > 0.5 then if not walk.IsPlaying then walk:Play() idle:Stop() end else if walk.IsPlaying then walk:Stop() idle:Play() end end
end)
task.spawn(function()
	while rig.Parent do
		local p = Vector3.new(math.random(-30, 30), 3, math.random(-30, 30))
		rig.Humanoid:MoveTo(p)
		rig.Humanoid.MoveToFinished:Wait()
		task.wait(math.random(5, 15) / 10)
	end
end)
