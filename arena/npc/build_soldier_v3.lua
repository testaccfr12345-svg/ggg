-- default hold = user-approved idle (2026-12-21): blade -12, left hand target, stock on shoulder
HOLD = HOLD or "blade"; BLADE = BLADE or -12; if LT == false then LT = nil else LT = LT or Vector3.new(-0.45,-1.1,-0.95) end; STX = STX or 0.7; STY = STY or 0.6
-- Builds the Soldier (cartel gunman): R6 body (from the Rookie rig), 3D clothes made in Blender (soldier_v3_blender.py),
-- Roblox hair "Short and Sleek - Black", face "Serious Scarred Ninja", AKM in his hands.
-- Result: ServerStorage.Enemies.Soldier + a preview copy in workspace.SoldierPreview.
-- AFTER this one always run arena/enemies/pose/apply_hold.lua: it gives him the real hold (numbers from SoldierAnim) and the smaller gun.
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

-- AKM hold (researched: real shooters stand BLADED - torso turned so the support shoulder is forward, head still
-- facing the target - which is what lets the support hand reach the handguard). Idle = low ready: stock in the
-- right shoulder pocket, muzzle pitched down. Arms: rigid R6 blocks aimed from the shoulder at their hand point;
-- if the point is closer than an arm length the arm keeps its top at the shoulder, else it slides in (Roblox R6 trick).
if HOLD == "oldshoulder" then
	-- idle: the old NPC pose (left arm as it was), but the stock rests on the right shoulder and the front of the gun
	-- sits on the left hand; only the right arm is re-aimed onto the grip
	local tcf = t.CFrame
	local ak = RS.Guns.AKM:Clone()
	ak.Name = "AKM"
	for _, dd in ipairs(ak:GetDescendants()) do
		if dd:IsA("Script") or dd:IsA("LocalScript") or dd:IsA("Sound") or dd:IsA("ParticleEmitter") or dd:IsA("JointInstance") or dd:IsA("WeldConstraint") then dd:Destroy() end
	end
	ak:ScaleTo(GS or 1.1)
	local handle = ak.PrimaryPart
	local lgLocal = handle.CFrame:PointToObjectSpace(ak:FindFirstChild("LeftGrip", true).WorldPosition)
	local stockW = tcf * (SHO or Vector3.new(0.72, 0.62, -0.5))
	local lHand = m["Left Arm"].CFrame * Vector3.new(0, -(LHY or 1.05), LHZ or 0)
	local f = (lHand - stockW).Unit
	local up = (tcf.UpVector - f * tcf.UpVector:Dot(f)).Unit
	local rot = CFrame.lookAt(Vector3.zero, f, up) * CFrame.Angles(0, 0, math.rad(GROLL or 0))
	-- place the gun so its handguard point (LeftGrip) is on the left hand
	local gunCF = rot + (lHand - (rot * lgLocal))
	ak:PivotTo(gunCF * handle.CFrame:ToObjectSpace(ak:GetPivot()))
	local gripW = handle.Position
	local pivotW = tcf * Vector3.new(1.5, 0.5, 0)
	local d = (gripW - pivotW).Unit
	local Y = -d
	local X = Y:Cross(tcf.LookVector)
	if X.Magnitude < 0.1 then X = tcf.RightVector end
	X = X.Unit
	if X:Dot(tcf.RightVector) < 0 then X = -X end
	local armCF = CFrame.fromMatrix(gripW - d * 1, X, Y, X:Cross(Y).Unit)
	t["Right Shoulder"].C0 = tcf:ToObjectSpace(armCF)
	t["Right Shoulder"].C1 = CFrame.new()
	m["Right Arm"].CFrame = armCF
	local cl = m.Clothes_RightArm cl.CFrame = armCF * cl:FindFirstChildOfClass("Weld").C0
	for _, p in ipairs(ak:GetDescendants()) do
		if p:IsA("BasePart") then
			p.Anchored = false p.CanCollide = false p.CanQuery = false p.Massless = true
			if p ~= handle then local w = Instance.new("WeldConstraint") w.Part0 = handle w.Part1 = p w.Parent = p end
		end
	end
	local hw = Instance.new("Weld")
	hw.Part0 = m["Right Arm"] hw.Part1 = handle hw.C0 = m["Right Arm"].CFrame:ToObjectSpace(handle.CFrame) hw.Parent = handle
	ak.Parent = m
	local stockEnd = 0
	for _, p in ipairs(ak:GetDescendants()) do if p:IsA("BasePart") then stockEnd = math.max(stockEnd, handle.CFrame:PointToObjectSpace(p.Position).Z) end end
	REACH = string.format("stock->shoulder %.2f  grip->pivot %.2f", ((handle.CFrame * Vector3.new(0, 0, stockEnd)) - stockW).Magnitude, (gripW - pivotW).Magnitude)
elseif HOLD == "shoulder2" then
	-- shoulder carry as R6 games pose it: right arm raised forward, rifle lying along the top of the forearm, grip in the
	-- hand, muzzle running back up over the right shoulder; left arm hangs relaxed
	local tcf = t.CFrame
	local pr, yr = math.rad(SP or 35), math.rad(SY or 12)
	local dl = Vector3.new(-math.sin(yr) * math.cos(pr), -math.sin(pr), -math.cos(yr) * math.cos(pr))
	local d = tcf:VectorToWorldSpace(dl)
	local Y = -d
	local X = Y:Cross(tcf.UpVector)
	if X.Magnitude < 0.1 then X = tcf.RightVector end
	X = X.Unit
	if X:Dot(tcf.RightVector) < 0 then X = -X end
	local Z = X:Cross(Y).Unit
	local armCF = CFrame.fromMatrix(tcf * Vector3.new(1.5, 0.5, 0) + d, X, Y, Z)
	t["Right Shoulder"].C0 = tcf:ToObjectSpace(armCF)
	t["Right Shoulder"].C1 = CFrame.new()
	m["Right Arm"].CFrame = armCF
	local lcf = tcf * CFrame.new(-1.5, 0, 0) * CFrame.Angles(math.rad(4), 0, math.rad(-4))
	t["Left Shoulder"].C0 = tcf:ToObjectSpace(lcf)
	t["Left Shoulder"].C1 = CFrame.new()
	m["Left Arm"].CFrame = lcf
	for _, n in ipairs({ "Clothes_RightArm", "Clothes_LeftArm" }) do
		local cl = m[n] local w = cl:FindFirstChildOfClass("Weld") cl.CFrame = w.Part0.CFrame * w.C0
	end
	local ak = RS.Guns.AKM:Clone()
	ak.Name = "AKM"
	for _, dd in ipairs(ak:GetDescendants()) do
		if dd:IsA("Script") or dd:IsA("LocalScript") or dd:IsA("Sound") or dd:IsA("ParticleEmitter") or dd:IsA("JointInstance") or dd:IsA("WeldConstraint") then dd:Destroy() end
	end
	ak:ScaleTo(GS or 1.1)
	local handle = ak.PrimaryPart
	-- "above the forearm" = the arm side facing up
	local upSide = (tcf.UpVector - d * tcf.UpVector:Dot(d)).Unit
	local f = -d
	local grip = armCF * Vector3.new(0, -(GY or 0.85), 0) + upSide * (GU or 0.55)
	local gunCF = CFrame.lookAt(grip, grip + f, upSide)
	ak:PivotTo(gunCF * handle.CFrame:ToObjectSpace(ak:GetPivot()))
	for _, p in ipairs(ak:GetDescendants()) do
		if p:IsA("BasePart") then
			p.Anchored = false p.CanCollide = false p.CanQuery = false p.Massless = true
			if p ~= handle then local w = Instance.new("WeldConstraint") w.Part0 = handle w.Part1 = p w.Parent = p end
		end
	end
	local hw = Instance.new("Weld")
	hw.Part0 = m["Right Arm"] hw.Part1 = handle hw.C0 = m["Right Arm"].CFrame:ToObjectSpace(handle.CFrame) hw.Parent = handle
	ak.Parent = m
	REACH = "shoulder2"
elseif HOLD == "shoulder" then
	-- over-the-shoulder carry (searched offline: arena/npc/shoulder_search.py): right arm forward-down 30 deg holding the
	-- grip, barrel resting on the right shoulder, muzzle up and back; left arm hangs relaxed
	local tcf = t.CFrame
	local pr, yr = math.rad(SP or 30), math.rad(SY or 0)
	local dl = Vector3.new(-math.sin(yr) * math.cos(pr), -math.sin(pr), -math.cos(yr) * math.cos(pr))
	local d = tcf:VectorToWorldSpace(dl)
	local Y = -d
	local X = Y:Cross(tcf.LookVector)
	if X.Magnitude < 0.1 then X = tcf.RightVector end
	X = X.Unit
	if X:Dot(tcf.RightVector) < 0 then X = -X end
	local armCF = CFrame.fromMatrix(tcf * Vector3.new(1.5, 0.5, 0) + d * (1 + (SSL or -0.3)), X, Y, X:Cross(Y).Unit)
	t["Right Shoulder"].C0 = tcf:ToObjectSpace(armCF)
	t["Right Shoulder"].C1 = CFrame.new()
	m["Right Arm"].CFrame = armCF
	local lcf = tcf * CFrame.new(-1.5, 0, 0) * CFrame.Angles(math.rad(4), 0, math.rad(-4))
	t["Left Shoulder"].C0 = tcf:ToObjectSpace(lcf)
	t["Left Shoulder"].C1 = CFrame.new()
	m["Left Arm"].CFrame = lcf
	for _, n in ipairs({ "Clothes_RightArm", "Clothes_LeftArm" }) do
		local cl = m[n] local w = cl:FindFirstChildOfClass("Weld") cl.CFrame = w.Part0.CFrame * w.C0
	end
	local ak = RS.Guns.AKM:Clone()
	ak.Name = "AKM"
	for _, dd in ipairs(ak:GetDescendants()) do
		if dd:IsA("Script") or dd:IsA("LocalScript") or dd:IsA("Sound") or dd:IsA("ParticleEmitter") or dd:IsA("JointInstance") or dd:IsA("WeldConstraint") then dd:Destroy() end
	end
	ak:ScaleTo(1.15)
	local handle = ak.PrimaryPart
	local grip = armCF * Vector3.new(0, -1.0, SGZ or -0.6)
	local rest = tcf * Vector3.new(SRX or 0.85, SRY or 1.15, SRZ or -0.2)
	local f = (rest - grip).Unit
	local up = (tcf.UpVector - f * tcf.UpVector:Dot(f)).Unit
	local gunCF = CFrame.lookAt(grip, grip + f, up) * CFrame.Angles(0, 0, math.rad(SROLL or 40))
	ak:PivotTo(gunCF * handle.CFrame:ToObjectSpace(ak:GetPivot()))
	for _, p in ipairs(ak:GetDescendants()) do
		if p:IsA("BasePart") then
			p.Anchored = false p.CanCollide = false p.CanQuery = false p.Massless = true
			if p ~= handle then local w = Instance.new("WeldConstraint") w.Part0 = handle w.Part1 = p w.Parent = p end
		end
	end
	local hw = Instance.new("Weld")
	hw.Part0 = m["Right Arm"] hw.Part1 = handle hw.C0 = m["Right Arm"].CFrame:ToObjectSpace(handle.CFrame) hw.Parent = handle
	ak.Parent = m
	REACH = "shoulder"
elseif HOLD == "old" then
	-- old NPC pose kept exactly; only the gun is smaller and placed so the grip is in the right hand and the gun
	-- runs toward the left hand (left hand ends on the front of the gun)
	local ak = RS.Guns.AKM:Clone()
	ak.Name = "AKM"
	for _, d in ipairs(ak:GetDescendants()) do
		if d:IsA("Script") or d:IsA("LocalScript") or d:IsA("Sound") or d:IsA("ParticleEmitter") or d:IsA("JointInstance") or d:IsA("WeldConstraint") then d:Destroy() end
	end
	ak:ScaleTo(GSCALE or 1.15)
	local handle = ak.PrimaryPart
	-- placement found by a clip search (arena/npc/clipsearch.lua): no gun point inside either arm block,
	-- both hand ends within 0.22 studs of the gun
	local rHand = m["Right Arm"].CFrame * Vector3.new(0, -1.40, -0.2)
	local lHand = m["Left Arm"].CFrame * Vector3.new(0, -1.35, 0)
	local f = (lHand - rHand).Unit
	local up = (t.CFrame.UpVector - f * t.CFrame.UpVector:Dot(f)).Unit
	local gunCF = CFrame.lookAt(rHand, rHand + f, up) * CFrame.Angles(0, 0, math.rad(-10))
	ak:PivotTo(gunCF * handle.CFrame:ToObjectSpace(ak:GetPivot()))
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
	hw.Part0 = m["Right Arm"]
	hw.Part1 = handle
	hw.C0 = m["Right Arm"].CFrame:ToObjectSpace(handle.CFrame)
	hw.Parent = handle
	ak.Parent = m
	REACH = string.format("hands %.2f apart", (lHand - rHand).Magnitude)
else
local YAW = math.rad(BLADE or -38)
local PITCH = math.rad(PITCH_DEG or -28)
local GUN_SCALE = GSCALE or 1.1
local hrp = m.HumanoidRootPart
local rj = hrp.RootJoint
rj.C0 = CFrame.Angles(0, YAW, 0)
rj.C1 = CFrame.new()
t.CFrame = hrp.CFrame * rj.C0
t.Neck.C0 = CFrame.new(0, 1.5, 0) * CFrame.Angles(math.rad(-6), -YAW, 0)
for _, j in ipairs({ t["Right Hip"], t["Left Hip"], t.Neck }) do
	j.Part1.CFrame = t.CFrame * j.C0
end
for _, c in ipairs({ "Clothes_Torso", "Clothes_LeftLeg", "Clothes_RightLeg", "Hair" }) do
	local cl = m:FindFirstChild(c)
	if cl then local w = cl:FindFirstChildOfClass("Weld") cl.CFrame = w.Part0.CFrame * w.C0 end
end
local ak = RS.Guns.AKM:Clone()
ak.Name = "AKM"
for _, d in ipairs(ak:GetDescendants()) do
	if d:IsA("Script") or d:IsA("LocalScript") or d:IsA("Sound") or d:IsA("ParticleEmitter") or d:IsA("JointInstance") or d:IsA("WeldConstraint") then d:Destroy() end
end
ak:ScaleTo(GUN_SCALE)
local handle = ak.PrimaryPart
local lgLocal = handle.CFrame:PointToObjectSpace(ak:FindFirstChild("LeftGrip", true).WorldPosition)
local stockZ = 0
for _, d in ipairs(ak:GetDescendants()) do
	if d:IsA("BasePart") then
		stockZ = math.max(stockZ, handle.CFrame:PointToObjectSpace(d.Position).Z)
	end
end
local tcf = t.CFrame
local f = (hrp.CFrame * CFrame.Angles(PITCH, 0, 0)).LookVector
if LT then f = ((t.CFrame * LT) - (t.CFrame * Vector3.new(STX or 0.62, STY or 0.55, STZ or -0.5))).Unit end
local up = (Vector3.yAxis - f * Vector3.yAxis:Dot(f)).Unit
local stockW = tcf * Vector3.new(STX or 0.62, STY or 0.55, STZ or -0.5)
local gripW = stockW + f * stockZ
local gunCF = CFrame.lookAt(gripW, gripW + f, up)
ak:PivotTo(gunCF * handle.CFrame:ToObjectSpace(ak:GetPivot()))
local function aimArm(arm, motor, pivotLocal, target)
	local pivotW = tcf * pivotLocal
	local dist = (target - pivotW).Magnitude
	local d = (target - pivotW).Unit
	local center = target - d * 1
	local Y = -d
	local X = Y:Cross(tcf.LookVector)
	if X.Magnitude < 0.1 then X = tcf.RightVector end
	X = X.Unit
	if X:Dot(tcf.RightVector) < 0 then X = -X end
	local cf = CFrame.fromMatrix(center, X, Y, X:Cross(Y).Unit)
	motor.C0 = tcf:ToObjectSpace(cf)
	motor.C1 = CFrame.new()
	arm.CFrame = cf
	local cl = m:FindFirstChild("Clothes_" .. arm.Name:gsub(" ", ""))
	if cl then cl.CFrame = cf * cl:FindFirstChildOfClass("Weld").C0 end
	return dist
end
-- HUNDER: hands sit UNDER the gun (gun rests on top of them, stays visible)
local dR = aimArm(m["Right Arm"], t["Right Shoulder"], Vector3.new(1.5, 0.5, 0), gripW - up * (HUNDER and 0.2 or 0))
local dL = aimArm(m["Left Arm"], t["Left Shoulder"], Vector3.new(-1.5, 0.5, 0), gunCF * lgLocal - up * (HUNDER and 0.42 or 0))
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
hw.Part0 = m["Right Arm"]
hw.Part1 = handle
hw.C0 = m["Right Arm"].CFrame:ToObjectSpace(handle.CFrame)
hw.Parent = handle
ak.Parent = m
REACH = string.format("R %.2f L %.2f", dR, dL)
end
m.Parent = E

local pv = workspace:FindFirstChild("SoldierPreview")
if pv then pv:Destroy() end
pv = m:Clone()
pv.Name = "SoldierPreview"
pv.HumanoidRootPart.Anchored = true
pv:PivotTo(CFrame.new(0, 3.05, -10) * CFrame.Angles(0, math.rad(180), 0))
pv:PivotTo(pv:GetPivot() + Vector3.new(0, 3.02 - pv.Torso.Position.Y, 0))
pv.Parent = workspace
return "ok " .. tostring(REACH)
