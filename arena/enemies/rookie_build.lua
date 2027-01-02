local Players = game:GetService("Players")
local SS = game:GetService("ServerStorage")
local C = Color3.fromRGB

local store = SS:FindFirstChild("Enemies") or Instance.new("Folder")
store.Name = "Enemies"
store.Parent = SS
local old = store:FindFirstChild("Rookie")
if old then old:Destroy() end

local SKIN = C(204, 142, 105)
local HOODIE = C(58, 66, 80)
local JEANS = C(48, 62, 92)
local BLACK = C(22, 22, 24)

local d = Instance.new("HumanoidDescription")
d.HeadColor, d.LeftArmColor, d.RightArmColor = SKIN, HOODIE, HOODIE
d.TorsoColor, d.LeftLegColor, d.RightLegColor = HOODIE, JEANS, JEANS
local m = Players:CreateHumanoidModelFromDescription(d, Enum.HumanoidRigType.R6)
m.Name = "Rookie"
for _, x in ipairs(m:GetDescendants()) do
	if x:IsA("LuaSourceContainer") or x:IsA("Accessory") or x:IsA("Shirt") or x:IsA("Pants") or x:IsA("ShirtGraphic") then x:Destroy() end
end
local hum = m:FindFirstChildOfClass("Humanoid")
hum.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
hum.BreakJointsOnDeath = false
local animator = hum:FindFirstChildOfClass("Animator")
if animator then animator:Destroy() end
local face = m.Head:FindFirstChild("face") or Instance.new("Decal")
face.Name = "face"
face.Face = Enum.NormalId.Front
face.Texture = "rbxassetid://277939506"
face.Parent = m.Head

local function add(to, name, size, cf, color, mat, shape, mesh)
	local p = Instance.new("Part")
	p.Name = name
	p.Size = size
	p.Color = color
	p.Material = mat or Enum.Material.SmoothPlastic
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.CanCollide = false
	p.CanTouch = false
	p.Massless = true
	p.CastShadow = false
	if shape then p.Shape = shape end
	if mesh then
		local sm = Instance.new("SpecialMesh")
		sm.MeshType = mesh
		sm.Parent = p
	end
	local base = m[to]
	p.CFrame = base.CFrame * cf
	local w = Instance.new("Weld")
	w.Part0 = base
	w.Part1 = p
	w.C0 = cf
	w.Parent = p
	p.Parent = m
	return p
end

add("Torso", "Hood", Vector3.new(1.5, 0.5, 0.55), CFrame.new(0, 1.05, 0.6) * CFrame.Angles(math.rad(-20), 0, 0), C(52, 59, 72), Enum.Material.Fabric)
add("Torso", "Pocket", Vector3.new(1.3, 0.55, 0.05), CFrame.new(0, -0.5, -0.51), C(50, 57, 70), Enum.Material.Fabric)
add("Torso", "StringL", Vector3.new(0.06, 0.6, 0.04), CFrame.new(-0.22, 0.62, -0.53), C(225, 225, 225))
add("Torso", "StringR", Vector3.new(0.06, 0.6, 0.04), CFrame.new(0.22, 0.62, -0.53), C(225, 225, 225))
add("Torso", "Pistol", Vector3.new(0.22, 0.55, 0.36), CFrame.new(0.55, -0.85, 0.55) * CFrame.Angles(0, 0, math.rad(-8)), BLACK, Enum.Material.Metal)
add("Head", "Cap", Vector3.new(0.4, 1.26, 1.26), CFrame.new(0, 0.55, 0.02) * CFrame.Angles(0, 0, math.pi / 2), BLACK, Enum.Material.Fabric, Enum.PartType.Cylinder)
add("Head", "Visor", Vector3.new(1, 0.08, 0.55), CFrame.new(0, 0.42, 0.78), BLACK, Enum.Material.Fabric)
add("Left Leg", "ShoeL", Vector3.new(1.04, 0.3, 1.12), CFrame.new(0, -0.86, -0.04), C(235, 235, 232))
add("Right Leg", "ShoeR", Vector3.new(1.04, 0.3, 1.12), CFrame.new(0, -0.86, -0.04), C(235, 235, 232))
add("Left Arm", "CuffL", Vector3.new(1.04, 0.2, 1.04), CFrame.new(0, -0.62, 0), C(50, 57, 70), Enum.Material.Fabric)
add("Right Arm", "CuffR", Vector3.new(1.04, 0.2, 1.04), CFrame.new(0, -0.62, 0), C(50, 57, 70), Enum.Material.Fabric)
for _, n in ipairs({ "Left Arm", "Right Arm" }) do
	local hand = add(n, "Hand", Vector3.new(1.02, 0.42, 1.02), CFrame.new(0, -0.79, 0), SKIN)
	hand.Name = n == "Left Arm" and "HandL" or "HandR"
end

m:SetAttribute("Enemy", "Rookie")
m.Parent = store
return #m:GetDescendants()
