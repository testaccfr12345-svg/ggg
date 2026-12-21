-- Builds the Soldier (cartel gunman): R6 body (from the Rookie rig), 3D clothes made in Blender (soldier_v3_blender.py),
-- Roblox hair "Short and Sleek - Black", face "Serious Scarred Ninja", AKM in his hands.
-- Result: ServerStorage.Enemies.Soldier + a preview copy in workspace.SoldierPreview.
local IS = game:GetService("InsertService")
local SS = game:GetService("ServerStorage")
local RS = game:GetService("ReplicatedStorage")
local E = SS.Enemies

local SKIN = Color3.fromRGB(160, 112, 78)
local FACE = 255828374
local ATLAS = "rbxassetid://113716920381282"
local HAIR_ACC = 9243992729
local CLOTHES = {
	-- part, model id, size (X, Y, Z), offset from the part centre
	{ "Torso", 105495645578967, Vector3.new(2.1086, 2.0800, 1.1943), Vector3.new(-0.0023, 0.0400, -0.0329) },
	{ "Left Arm", 129550588107585, Vector3.new(1.1596, 0.9464, 1.1541), Vector3.new(0.0019, 0.5432, 0.0019) },
	{ "Right Arm", 88885153691173, Vector3.new(1.1596, 0.9464, 1.1541), Vector3.new(0.0019, 0.5432, 0.0019) },
	{ "Left Leg", 128016894986736, Vector3.new(1.1276, 2.0633, 1.1835), Vector3.new(-0.0014, -0.0234, -0.0043) },
	{ "Right Leg", 118365388314800, Vector3.new(1.1276, 2.0633, 1.1835), Vector3.new(-0.0014, -0.0234, -0.0043) },
}

local function weld(part0, part1, c0)
	part1.CFrame = part0.CFrame * c0
	local w = Instance.new("Weld")
	w.Part0 = part0
	w.Part1 = part1
	w.C0 = c0
	w.Parent = part1
end

local function firstMeshPart(model)
	for _, d in ipairs(model:GetDescendants()) do
		if d:IsA("MeshPart") then return d end
	end
end

local old = E:FindFirstChild("Soldier")
if old then old:Destroy() end
local m = E.Rookie:Clone()
m.Name = "Soldier"
local keep = { Head = true, Torso = true, ["Left Arm"] = true, ["Right Arm"] = true, ["Left Leg"] = true, ["Right Leg"] = true, HumanoidRootPart = true, Humanoid = true, ["Body Colors"] = true }
for _, c in ipairs(m:GetChildren()) do
	if not keep[c.Name] then c:Destroy() end
end
for _, n in ipairs({ "Head", "Torso", "Left Arm", "Right Arm", "Left Leg", "Right Leg" }) do
	m[n].Color = SKIN
end
local bc = m:FindFirstChild("Body Colors")
if bc then
	for _, p in ipairs({ "HeadColor3", "TorsoColor3", "LeftArmColor3", "RightArmColor3", "LeftLegColor3", "RightLegColor3" }) do bc[p] = SKIN end
end
local logo = m.Torso:FindFirstChild("roblox")
if logo then logo:Destroy() end
m.Head.face.Texture = "rbxassetid://" .. FACE

-- ready stance: both arms forward to hold the rifle (set before welding so the arm parts are already posed)
local t = m.Torso
m:PivotTo(CFrame.new(0, 3, 0))
local RY, RS_, LY, LS = math.rad(RYAW or 20), math.rad(RSW or 75), math.rad(LYAW or -45), math.rad(LSW or -80)
t["Right Shoulder"].C0 = t["Right Shoulder"].C0 * CFrame.Angles(0, RY, 0) * CFrame.Angles(0, 0, RS_)
t["Left Shoulder"].C0 = t["Left Shoulder"].C0 * CFrame.Angles(0, LY, 0) * CFrame.Angles(0, 0, LS)
local function poseCF(motor)
	return motor.Part0.CFrame * motor.C0 * motor.C1:Inverse()
end
m["Right Arm"].CFrame = poseCF(t["Right Shoulder"])
m["Left Arm"].CFrame = poseCF(t["Left Shoulder"])

for _, c in ipairs(CLOTHES) do
	local mp = firstMeshPart(IS:LoadAsset(c[2]))
	mp.Name = "Clothes_" .. c[1]:gsub(" ", "")
	mp.TextureID = ATLAS
	mp.Size = c[3]
	mp.Anchored = false
	mp.CanCollide = false
	mp.CanQuery = false
	mp.CanTouch = false
	mp.Massless = true
	mp.Parent = m
	weld(m[c[1]], mp, CFrame.new(c[4]))
end

local acc = IS:LoadAsset(HAIR_ACC):FindFirstChildWhichIsA("Accessory", true)
local hair = acc:FindFirstChild("Handle"):Clone()
for _, d in ipairs(hair:GetChildren()) do
	if not d:IsA("SurfaceAppearance") then d:Destroy() end
end
hair.Name = "Hair"
hair.Size = hair.Size * 2.55
hair.Anchored = false
hair.CanCollide = false
hair.CanQuery = false
hair.CanTouch = false
hair.Massless = true
hair.Parent = m
weld(m.Head, hair, CFrame.new(0, 0.1, 0.1))

-- AKM in the right hand, pointing forward
local ak = RS.Guns.AKM:Clone()
ak.Name = "AKM"
for _, d in ipairs(ak:GetDescendants()) do
	if d:IsA("BasePart") then
		d.Anchored = false
		d.CanCollide = false
		d.CanQuery = false
		d.Massless = true
	end
end
local handle = ak.PrimaryPart
local c0 = CFrame.new(0, -1.05, -0.15) * CFrame.Angles(math.rad(-90), 0, 0)
local target = m["Right Arm"].CFrame * c0
ak:PivotTo(target * handle.CFrame:Inverse() * ak:GetPivot())
for _, d in ipairs(ak:GetDescendants()) do
	if d:IsA("BasePart") and d ~= handle then
		local w = Instance.new("WeldConstraint")
		w.Part0 = handle
		w.Part1 = d
		w.Parent = d
	end
end
local hw = Instance.new("Weld")
hw.Part0 = m["Right Arm"]
hw.Part1 = handle
hw.C0 = c0
hw.Parent = handle
ak.Parent = m
m.Parent = E

local pv = workspace:FindFirstChild("SoldierPreview")
if pv then pv:Destroy() end
pv = m:Clone()
pv.Name = "SoldierPreview"
pv.HumanoidRootPart.Anchored = true
pv:PivotTo(CFrame.new(0, 3.05, -10) * CFrame.Angles(0, math.rad(180), 0))
pv:PivotTo(pv:GetPivot() + Vector3.new(0, 3.02 - pv.Torso.Position.Y, 0))
pv.Parent = workspace
return "ok"
