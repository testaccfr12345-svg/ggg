local RS = game:GetService("ReplicatedStorage")
local old = workspace:FindFirstChild("AKM_Viewmodel") if old then old:Destroy() end
local ORIGIN = CFrame.new(0, 60, 120)
local HIP = CFrame.new(0.42, -0.66, -0.95) * CFrame.Angles(math.rad(3), math.rad(8), math.rad(-2))
local RSH = Vector3.new(1.1, -3.0, 0.3)
local LSH = Vector3.new(0.295, -1.015, -0.55)
local LEFT_OFF = Vector3.new(0.063, -0.132, 0.335)

local M = Instance.new("Model")
M.Name = "AKM_Viewmodel"
local root = Instance.new("Part")
root.Name = "HumanoidRootPart"
root.Size = Vector3.new(0.2, 0.2, 0.2)
root.Transparency = 1
root.Anchored = true
root.CanCollide = false
root.CanQuery = false
root.CFrame = ORIGIN
root.Parent = M
M.PrimaryPart = root

local gun = RS.Guns.AKM:Clone()
local handle = gun.PrimaryPart
local mag = gun:FindFirstChild("Mag", true)
local anchor = handle:FindFirstChild("Anchor").CFrame
local handleCam = HIP * anchor:Inverse()
gun:PivotTo(ORIGIN * handleCam)
for _, p in ipairs(gun:GetDescendants()) do
	if p:IsA("WeldConstraint") or p:IsA("Weld") then p:Destroy() end
end
for _, p in ipairs(gun:GetDescendants()) do
	if p:IsA("BasePart") then
		p.Anchored = false
		p.CanCollide = false
		p.CanQuery = false
		p.CanTouch = false
		p.CastShadow = false
		p.Massless = true
	end
end
handle.Name = "Gun"
local hm = Instance.new("Motor6D")
hm.Name = "Gun"
hm.Part0 = root
hm.Part1 = handle
hm.C0 = handleCam
hm.C1 = CFrame.new()
hm.Parent = root
for _, p in ipairs(gun:GetDescendants()) do
	if p:IsA("BasePart") and p ~= handle then
		local j
		if p == mag then
			j = Instance.new("Motor6D")
			j.Name = "Mag"
		else
			j = Instance.new("Weld")
		end
		j.Part0 = handle
		j.Part1 = p
		j.C0 = handle.CFrame:ToObjectSpace(p.CFrame)
		j.C1 = CFrame.new()
		j.Parent = j:IsA("Motor6D") and handle or p
	end
end
for _, p in ipairs(gun:GetChildren()) do p.Parent = M end
gun:Destroy()

local function armCF(handWorld, shoulderWorld, len)
	local dir = (shoulderWorld - handWorld).Unit
	local right = ORIGIN.RightVector
	right = (right - dir * right:Dot(dir)).Unit
	return CFrame.fromMatrix(handWorld + dir * (len / 2 - 0.12), right, -dir)
end
local function arm(name, handWorld, shoulderCam)
	local a = RS.ViewArms:FindFirstChild(name):Clone()
	a.Size = a.Size * Vector3.new(0.62, 0.8, 0.62)
	a.Anchored = false
	a.CanCollide = false
	a.CanQuery = false
	a.CanTouch = false
	a.CastShadow = false
	a.Massless = true
	a.CFrame = armCF(handWorld, ORIGIN:PointToWorldSpace(shoulderCam), a.Size.Y)
	a.Parent = M
	local j = Instance.new("Motor6D")
	j.Name = name
	j.Part0 = handle
	j.Part1 = a
	j.C0 = handle.CFrame:ToObjectSpace(a.CFrame)
	j.C1 = CFrame.new()
	j.Parent = handle
	return a
end
local leftGrip = handle:FindFirstChild("LeftGrip")
arm("RightArm", (handle.CFrame * CFrame.Angles(math.rad(-15), 0, 0)).Position, RSH)
arm("LeftArm", handle.CFrame:PointToWorldSpace(leftGrip.Position + LEFT_OFF), LSH)

local ac = Instance.new("AnimationController")
ac.Parent = M
Instance.new("Animator").Parent = ac
M.Parent = workspace
local n = 0
for _, d in ipairs(M:GetDescendants()) do if d:IsA("BasePart") then n += 1 end end
return "rig", n, tostring(handle.CFrame.Position)
