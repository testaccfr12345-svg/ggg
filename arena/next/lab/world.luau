-- the server side of the place: template soldier (built and fastened like build_soldier_v3.lua + apply_hold.lua do it), spawn parts, a player with a head
local SS, RS, Players = game:GetService("ServerStorage"), game:GetService("ReplicatedStorage"), game:GetService("Players")
local store = Instance.new("Folder") store.Name = "Enemies" store.Parent = SS
local folder = Instance.new("Folder") folder.Name = "Enemies" folder.Parent = workspace
local m = Instance.new("Model") m.Name = "Soldier"
local function part(name, size, parent) local p = Instance.new("Part") p.Name = name p.Size = size p.CanCollide = true p.Transparency = 0 p.LocalTransparencyModifier = 0 p.Parent = parent or m return p end
local hrp = part("HumanoidRootPart", Vector3.new(2, 2, 1)) hrp.Transparency = 1 hrp.CanCollide = false
hrp.CFrame = CFrame.new(0, 0, 0)
local torso = part("Torso", Vector3.new(2, 2, 1))
local function joint(name, a, b, c0, parent) local j = Instance.new("Motor6D") j.Name = name j.Part0 = a j.Part1 = b j.C0 = c0 j.C1 = CFrame.new() j.Parent = parent return j end
joint("RootJoint", hrp, torso, CFrame.new(), hrp)
local head = part("Head", Vector3.new(1.2, 1.2, 1.2))
local face = Instance.new("Decal") face.Name = "face" face.Transparency = 0 face.LocalTransparencyModifier = 0 face.Parent = head
joint("Neck", torso, head, CFrame.new(0, 1.5, 0), torso)
local ra = part("Right Arm", Vector3.new(1, 2, 1))
joint("Right Shoulder", torso, ra, CFrame.new(1.5, 0, 0), torso)
joint("Left Shoulder", torso, part("Left Arm", Vector3.new(1, 2, 1)), CFrame.new(-1.5, 0, 0), torso)
joint("Right Hip", torso, part("Right Leg", Vector3.new(1, 2, 1)), CFrame.new(0.6, -2, 0), torso)
joint("Left Hip", torso, part("Left Leg", Vector3.new(1, 2, 1)), CFrame.new(-0.6, -2, 0), torso)
m.PrimaryPart = head
local h = Instance.new("Humanoid") h.Parent = m rawget(h, "_p")._npc = true
local ak = Instance.new("Model") ak.Name = "AKM"
local handle = part("Handle", Vector3.new(0.18, 0.18, 0.18), ak) handle.Transparency = 1 handle.CanCollide = false handle.CanQuery = false handle.Massless = true
ak.PrimaryPart = handle
local w = Instance.new("Weld") w.Part0 = ra w.Part1 = handle w.C0 = CFrame.new(0, -1, 0) w.C1 = CFrame.new() w.Parent = handle
for _, r in { { "P1", CFrame.new(-0.1205, 0.2927, -0.3091, 1.0000, -0.0220, -0.0030, 0.0220, 0.9980, 0.0530, 0.0020, -0.0530, 0.9990), Vector3.new(0.0681, 0.0902, 0.5412) }, { "P2", CFrame.new(-0.0230, 0.3214, -1.3776, 1.0000, -0.0220, -0.0030, 0.0220, 0.9980, 0.0530, 0.0020, -0.0530, 0.9990), Vector3.new(0.2263, 0.3657, 0.7159) }, { "P3", CFrame.new(-0.0205, 0.2321, 1.2628, 1.0000, -0.0220, -0.0030, 0.0220, 0.9980, 0.0530, 0.0020, -0.0530, 0.9990), Vector3.new(0.1640, 0.4690, 0.0492) }, { "P4", CFrame.new(-0.0197, 0.2042, 0.6134, 1.0000, -0.0220, -0.0030, 0.0220, 0.9980, 0.0530, 0.0020, -0.0530, 0.9990), Vector3.new(0.1738, 0.4953, 1.3071) }, { "P5", CFrame.new(0.0508, 0.3674, -1.2743, 1.0000, -0.0220, -0.0030, 0.0220, 0.9980, 0.0530, 0.0020, -0.0530, 0.9990), Vector3.new(0.2485, 0.1353, 1.3981) }, { "Mag", CFrame.new(-0.0115, -0.1410, -0.7823, 1.0000, 0.0220, 0.0030, 0.0220, -0.9980, -0.0530, 0.0020, 0.0530, -0.9990), Vector3.new(0.1132, 0.9020, 0.7216) }, { "P7", CFrame.new(-0.0623, 0.2017, 0.6732, 1.0000, -0.0220, -0.0030, 0.0220, 0.9980, 0.0530, 0.0020, -0.0530, 0.9990), Vector3.new(0.1320, 0.4625, 1.1997) }, { "P8", CFrame.new(0.0164, 0.2042, -0.3354, 1.0000, -0.0220, -0.0030, 0.0220, 0.9980, 0.0530, 0.0020, -0.0530, 0.9990), Vector3.new(0.1574, 0.3157, 0.6765) }, { "P9", CFrame.new(-0.0205, 0.2321, -2.7667, 1.0000, -0.0220, -0.0030, 0.0220, 0.9980, 0.0530, 0.0020, -0.0530, 0.9990), Vector3.new(0.1132, 0.0902, 0.1804) }, { "P10", CFrame.new(-0.0271, 0.4149, -1.6154, 1.0000, -0.0220, -0.0030, 0.0220, 0.9980, 0.0530, 0.0020, -0.0530, 0.9990), Vector3.new(0.1132, 0.1353, 0.8479) }, { "P11", CFrame.new(-0.0344, 0.5232, -1.0250, 1.0000, -0.0220, -0.0030, 0.0220, 0.9980, 0.0530, 0.0020, -0.0530, 0.9990), Vector3.new(0.1132, 0.0902, 0.2706) }, { "P12", CFrame.new(-0.0451, 0.2542, -1.7425, 1.0000, -0.0220, -0.0030, 0.0220, 0.9980, 0.0530, 0.0020, -0.0530, 0.9990), Vector3.new(0.2034, 0.1804, 0.0902) }, { "P13", CFrame.new(-0.0205, 0.4526, -0.4116, 1.0000, -0.0220, -0.0030, 0.0220, 0.9980, 0.0530, 0.0020, -0.0530, 0.9990), Vector3.new(0.1574, 0.1804, 1.0373) }, { "P14", CFrame.new(-0.0451, 0.2542, -1.7425, 1.0000, -0.0220, -0.0030, 0.0220, 0.9980, 0.0530, 0.0020, -0.0530, 0.9990), Vector3.new(0.2034, 0.1804, 0.0902) }, { "P15", CFrame.new(-0.0115, 0.3428, -1.8827, 1.0000, -0.0220, -0.0030, 0.0220, 0.9980, 0.0530, 0.0020, -0.0530, 0.9990), Vector3.new(0.1041, 0.3157, 1.5875) }, { "P16", CFrame.new(-0.0271, 0.4149, -1.6154, 1.0000, -0.0220, -0.0030, 0.0220, 0.9980, 0.0530, 0.0020, -0.0530, 0.9990), Vector3.new(0.1132, 0.1353, 0.8479) }, { "P17", CFrame.new(-0.0213, 0.3083, -0.3993, 1.0000, -0.0220, -0.0030, 0.0220, 0.9980, 0.0530, 0.0020, -0.0530, 0.9990), Vector3.new(0.1132, 0.5412, 1.3981) }, { "P18", CFrame.new(-0.0000, 0.0000, -0.0000, 1.0000, -0.0220, -0.0030, 0.0220, 0.9980, 0.0530, 0.0020, -0.0530, 0.9990), Vector3.new(0.1296, 0.5166, 0.3518) } } do
	local p = part(r[1], r[3], ak)
	p.CanCollide, p.CanQuery, p.Massless = false, false, true
	p.CFrame = handle.CFrame * r[2]
	local k = Instance.new("WeldConstraint") k.Part0 = handle k.Part1 = p k.Parent = p rawget(k, "_p")._rel = r[2]
end
ak.Parent = m
m.Parent = store
local c = Players.LocalPlayer.Character
local root = c.HumanoidRootPart
for _, r in { { "Head", Vector3.new(1.2, 1.2, 1.2), CFrame.new(0, 1.5, 0) }, { "Torso", Vector3.new(2, 2, 1), CFrame.new() } } do
	local p = Instance.new("Part") p.Name = r[1] p.Size = r[2] p.CanCollide = true p.Transparency = 0 p.LocalTransparencyModifier = 1 p.Parent = c
	local j = Instance.new("Weld") j.Part0 = root j.Part1 = p j.C0 = r[3] j.C1 = CFrame.new() j.Parent = p
end
local yard = Instance.new("Model") yard.Name = "Yard"
for i, s in WORLD_SPAWNS do
	local p = Instance.new("Part") p.Name = "Spawn" .. i p.Size = Vector3.new(2, 1, 2) p.Anchored = true p.CanCollide = false p.CanQuery = false p.Transparency = 1
	p.CFrame = CFrame.lookAt(Vector3.new(s[1], -2.5, s[2]), Vector3.new(s[3], -2.5, s[4]))
	for k, v in s[5] do p:SetAttribute(k, v) end
	p.Parent = yard
end
for i, b in WORLD_BOXES or {} do -- { x, z, width, height, depth }: standing on the ground at y = -3
	local p = Instance.new("Part") p.Name = "Box" .. i p.Size = Vector3.new(b[3], b[4], b[5]) p.CFrame = CFrame.new(b[1], -3 + b[4] / 2, b[2]) p.Anchored = true p.CanCollide = true p.Transparency = 0 p.Material = Enum.Material.Concrete p.Parent = yard
end
yard.Parent = workspace
