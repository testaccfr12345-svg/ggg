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

-- same AK hold as the old AK NPCs (arena/NPCAnim.lua idle pose: joint C1 = identity, C0 = pose)
local CF = CFrame.new
local POSE = {
	gun = CF(-0.583096504, -1.87343168, 0.0918724537, 0.808914721, -0.582031429, 0.0830438882, -0.166903317, -0.0918986499, 0.981681228, -0.56373775, -0.807956576, -0.171481162),
	rs = CF(1.32261992, 0.220639229, -0.279059082, 0.766044497, 0.604022682, -0.219846413, -0.492403805, 0.331587851, -0.804728508, -0.413175881, 0.724711061, 0.551434159),
	ls = CF(-1.16202736, -0.00836706161, -0.880517244, 0.939692557, -0.342020094, -2.98023224e-08, 0.171009958, 0.46984598, -0.866025567, 0.296198159, 0.813797832, 0.499999642),
	lh = CF(-0.599619389, -1.99128425, 0, 0.996194661, 0.087155968, 0, -0.087155968, 0.996194661, 0, 0, 0, 1),
	rh = CF(0.599619389, -1.99128449, 0, 0.996194661, -0.087155968, 0, 0.087155968, 0.996194661, 0, 0, 0, 1),
	neck = CF(0, 1.5, 0),
}
local t = m.Torso
m:PivotTo(CFrame.new(0, 3, 0))
local J = { { t["Right Shoulder"], POSE.rs }, { t["Left Shoulder"], POSE.ls }, { t["Right Hip"], POSE.rh }, { t["Left Hip"], POSE.lh }, { t.Neck, POSE.neck } }
m.HumanoidRootPart.RootJoint.C0 = CF()
m.HumanoidRootPart.RootJoint.C1 = CF()
t.CFrame = m.HumanoidRootPart.CFrame
for _, j in ipairs(J) do
	j[1].C0 = j[2]
	j[1].C1 = CF()
	j[1].Part1.CFrame = t.CFrame * j[2]
end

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

-- AKM: right hand on the grip, gun runs from the right hand toward the left hand (old NPC carry line),
-- left arm re-aimed so the left hand sits on the handguard. Gun a bit smaller (1.15).
local GUN_SCALE = 1.15
local ak = RS.Guns.AKM:Clone()
ak.Name = "AKM"
for _, d in ipairs(ak:GetDescendants()) do
	if d:IsA("Script") or d:IsA("LocalScript") or d:IsA("Sound") or d:IsA("ParticleEmitter") or d:IsA("JointInstance") or d:IsA("WeldConstraint") then d:Destroy() end
end
ak:ScaleTo(GUN_SCALE)
local handle = ak.PrimaryPart
local lgAtt = ak:FindFirstChild("LeftGrip", true)
local lgLocal = handle.CFrame:PointToObjectSpace(lgAtt.WorldPosition)
local tcf = t.CFrame
local rArm, lArm = m["Right Arm"], m["Left Arm"]
local rHand = rArm.CFrame * Vector3.new(0, -0.95, 0)
local lHand0 = lArm.CFrame * Vector3.new(0, -1, 0)
local f = (lHand0 - rHand).Unit
local up = (tcf.UpVector - f * tcf.UpVector:Dot(f)).Unit
local gunCF = CFrame.lookAt(rHand, rHand + f, up)
ak:PivotTo(gunCF * handle.CFrame:ToObjectSpace(ak:GetPivot()))
local lTarget = gunCF * lgLocal
local pivot = lArm.CFrame * Vector3.new(0, 1, 0)
local d = (lTarget - pivot).Unit
local Y = -d
local X = tcf.UpVector:Cross(Y)
if X.Magnitude < 0.1 then X = tcf.RightVector end
X = X.Unit
local Z = X:Cross(Y).Unit
local lCF = CFrame.fromMatrix(lTarget - d * 1, X, Y, Z)
t["Left Shoulder"].C0 = tcf:ToObjectSpace(lCF)
t["Left Shoulder"].C1 = CFrame.new()
lArm.CFrame = lCF
local lw = m:FindFirstChild("Clothes_LeftArm"):FindFirstChildOfClass("Weld")
m.Clothes_LeftArm.CFrame = lArm.CFrame * lw.C0
for _, p in ipairs(ak:GetDescendants()) do
	if p:IsA("BasePart") then
		p.Anchored = false
		p.CanCollide = false
		p.CanQuery = false
		p.Massless = true
		if p ~= handle then
			local w = Instance.new("WeldConstraint")
			w.Part0 = handle
			w.Part1 = p
			w.Parent = p
		end
	end
end
local hw = Instance.new("Weld")
hw.Part0 = rArm
hw.Part1 = handle
hw.C0 = rArm.CFrame:ToObjectSpace(handle.CFrame)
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
