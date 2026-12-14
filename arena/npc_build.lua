local Players = game:GetService("Players")
local old = workspace:FindFirstChild("NPCs")
if old then old:Destroy() end
local folder = Instance.new("Folder")
folder.Name = "NPCs"
folder.Parent = workspace

local C = Color3.fromRGB
local SKIN = { C(234, 184, 146), C(176, 128, 96), C(124, 92, 70), C(204, 142, 105) }
local GOLD = C(255, 196, 60)
local BLACK = C(22, 22, 24)

local SS = game:GetService("ServerStorage")
local tb = SS:FindFirstChild("Gun NPC Killer") or workspace:FindFirstChild("Gun NPC Killer")
tb.Parent = SS
local base = tb:Clone()
for _, d in ipairs(base:GetDescendants()) do
	if d:IsA("Shirt") or d:IsA("Pants") or d:IsA("ShirtGraphic") or d:IsA("Accessory") or d:IsA("Hat") or d:IsA("BodyColors") or d:IsA("CharacterMesh") or d:IsA("Sound") or d:IsA("RemoteEvent") or d:IsA("Camera") or d:IsA("LuaSourceContainer") then
		d:Destroy()
	elseif d:IsA("Decal") and d.Parent and d.Parent.Name == "Head" then
		d:Destroy()
	end
end
base.HumanoidRootPart.Anchored = false

local function rig(head, torso, arms, legs, face)
	local m = base:Clone()
	m.Head.Color = head
	m.Torso.Color = torso
	m["Left Arm"].Color = arms
	m["Right Arm"].Color = arms
	m["Left Leg"].Color = legs
	m["Right Leg"].Color = legs
	local f = Instance.new("Decal")
	f.Name = "face"
	f.Texture = "rbxassetid://" .. face
	f.Face = Enum.NormalId.Front
	f.Parent = m.Head
	m.Humanoid.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
	return m
end

local function add(m, to, name, size, cf, color, mat, shape, mesh)
	local p = Instance.new("Part")
	p.Name = name
	p.Size = size
	p.Color = color
	p.Material = mat or Enum.Material.SmoothPlastic
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.CanCollide = false
	p.Massless = true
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

local function glasses(m, frame)
	add(m, "Head", "Glasses", Vector3.new(1.02, 0.2, 0.08), CFrame.new(0, 0.12, -0.6), BLACK, Enum.Material.Glass)
	if frame then add(m, "Head", "Frame", Vector3.new(1.08, 0.05, 0.1), CFrame.new(0, 0.235, -0.6), frame, Enum.Material.Metal) end
end

local function guard(i)
	local shirt = ({ C(58, 64, 46), C(40, 42, 46), C(92, 84, 62), C(58, 64, 46) })[i]
	local m = rig(SKIN[(i - 1) % #SKIN + 1], shirt, shirt, C(34, 35, 38), i % 2 == 1 and 277939506 or 255828374)
	m.Name = "Guard"
	local vest = C(30, 32, 28)
	add(m, "Torso", "Vest", Vector3.new(2.1, 1.35, 1.18), CFrame.new(0, 0.22, 0), vest)
	for k = -1, 1 do
		add(m, "Torso", "Pouch", Vector3.new(0.45, 0.5, 0.22), CFrame.new(k * 0.55, 0.05, -0.68), C(44, 46, 40))
	end
	add(m, "Torso", "Radio", Vector3.new(0.22, 0.38, 0.16), CFrame.new(0.68, 0.62, -0.66), BLACK)
	add(m, "Torso", "Antenna", Vector3.new(0.05, 0.5, 0.05), CFrame.new(0.74, 1.05, -0.66), BLACK)
	add(m, "Torso", "Belt", Vector3.new(2.06, 0.2, 1.06), CFrame.new(0, -0.9, 0), BLACK)
	add(m, "Right Leg", "Holster", Vector3.new(0.3, 0.6, 0.5), CFrame.new(0.55, 0.45, 0), BLACK)
	if i % 2 == 1 then
		add(m, "Head", "Helmet", Vector3.new(1.42, 0.78, 1.48), CFrame.new(0, 0.5, 0.03), C(52, 56, 44), Enum.Material.SmoothPlastic, nil, Enum.MeshType.Sphere)
		add(m, "Head", "Strap", Vector3.new(1.24, 0.08, 1.04), CFrame.new(0, -0.15, 0.05), BLACK)
	else
		add(m, "Head", "Cap", Vector3.new(0.4, 1.28, 1.28), CFrame.new(0, 0.55, 0.02) * CFrame.Angles(0, 0, math.pi / 2), BLACK, nil, Enum.PartType.Cylinder)
		add(m, "Head", "Visor", Vector3.new(1, 0.08, 0.55), CFrame.new(0, 0.42, -0.78), BLACK)
	end
	return m
end

local function bodyguard(i)
	local suit = C(26, 26, 30)
	local m = rig(SKIN[i + 1], suit, suit, suit, 20612916)
	m.Head.face:SetAttribute("NoEarpiece", true)
	m.Name = "Bodyguard"
	add(m, "Torso", "Shirt", Vector3.new(0.55, 1.3, 0.04), CFrame.new(0, 0.3, -0.51), C(240, 240, 240))
	add(m, "Torso", "Tie", Vector3.new(0.18, 1.05, 0.04), CFrame.new(0, 0.3, -0.535), BLACK)
	add(m, "Torso", "LapelL", Vector3.new(0.18, 0.9, 0.04), CFrame.new(-0.34, 0.45, -0.53) * CFrame.Angles(0, 0, math.rad(-18)), C(16, 16, 18))
	add(m, "Torso", "LapelR", Vector3.new(0.18, 0.9, 0.04), CFrame.new(0.34, 0.45, -0.53) * CFrame.Angles(0, 0, math.rad(18)), C(16, 16, 18))
	add(m, "Head", "Hair", Vector3.new(1.22, 0.22, 1.22), CFrame.new(0, 0.55, 0.04), C(30, 24, 20))
	add(m, "Head", "Earpiece", Vector3.new(0.1, 0.18, 0.1), CFrame.new(0.62, 0, 0), C(220, 220, 220))
	add(m, "Head", "Coil", Vector3.new(0.04, 0.7, 0.04), CFrame.new(0.62, -0.42, 0.1), C(220, 220, 220))
	return m
end

local function boss()
	local suit = C(232, 224, 206)
	local m = rig(C(198, 140, 100), suit, suit, suit, 255828374)
	m.Name = "Boss"
	add(m, "Torso", "Shirt", Vector3.new(0.8, 1.4, 0.04), CFrame.new(0, 0.28, -0.51), C(20, 20, 22))
	add(m, "Torso", "LapelL", Vector3.new(0.22, 1.05, 0.05), CFrame.new(-0.45, 0.4, -0.53) * CFrame.Angles(0, 0, math.rad(-16)), C(214, 204, 184))
	add(m, "Torso", "LapelR", Vector3.new(0.22, 1.05, 0.05), CFrame.new(0.45, 0.4, -0.53) * CFrame.Angles(0, 0, math.rad(16)), C(214, 204, 184))
	add(m, "Torso", "ChainL", Vector3.new(0.08, 0.75, 0.05), CFrame.new(-0.17, 0.62, -0.545) * CFrame.Angles(0, 0, math.rad(24)), GOLD, Enum.Material.Metal)
	add(m, "Torso", "ChainR", Vector3.new(0.08, 0.75, 0.05), CFrame.new(0.17, 0.62, -0.545) * CFrame.Angles(0, 0, math.rad(-24)), GOLD, Enum.Material.Metal)
	add(m, "Torso", "Pendant", Vector3.new(0.24, 0.24, 0.06), CFrame.new(0, 0.24, -0.55), GOLD, Enum.Material.Metal)
	add(m, "Torso", "Pocket", Vector3.new(0.35, 0.12, 0.04), CFrame.new(-0.62, 0.55, -0.55), C(170, 20, 30))
	add(m, "Torso", "Belt", Vector3.new(2.06, 0.2, 1.06), CFrame.new(0, -0.9, 0), C(70, 44, 26))
	add(m, "Torso", "Buckle", Vector3.new(0.32, 0.22, 0.06), CFrame.new(0, -0.9, -0.54), GOLD, Enum.Material.Metal)
	add(m, "Left Arm", "Watch", Vector3.new(1.06, 0.22, 1.06), CFrame.new(0, -0.62, 0), GOLD, Enum.Material.Metal)
	add(m, "Right Arm", "Ring", Vector3.new(0.2, 0.12, 0.2), CFrame.new(0.2, -0.95, -0.42), GOLD, Enum.Material.Metal)
	add(m, "Head", "Brim", Vector3.new(0.08, 1.95, 1.95), CFrame.new(0, 0.5, 0) * CFrame.Angles(0, 0, math.pi / 2), suit, nil, Enum.PartType.Cylinder)
	add(m, "Head", "Crown", Vector3.new(0.6, 1.22, 1.22), CFrame.new(0, 0.8, 0) * CFrame.Angles(0, 0, math.pi / 2), suit, nil, Enum.PartType.Cylinder)
	add(m, "Head", "Band", Vector3.new(0.14, 1.25, 1.25), CFrame.new(0, 0.6, 0) * CFrame.Angles(0, 0, math.pi / 2), BLACK, nil, Enum.PartType.Cylinder)
	add(m, "Head", "Mustache", Vector3.new(0.75, 0.12, 0.06), CFrame.new(0, -0.1, -0.6), C(30, 22, 18))
	glasses(m, GOLD)
	m["AK-47"]:Destroy()
	m.AKM:Destroy()
	local T = m.Torso
	T["Right Shoulder"].C0 = CFrame.new(1.5, 0, 0) * CFrame.Angles(0, 0, math.rad(6))
	T["Left Shoulder"].C0 = CFrame.new(-1.5, 0, 0) * CFrame.Angles(0, 0, math.rad(-6))
	return m
end

local params = RaycastParams.new()
params.FilterType = Enum.RaycastFilterType.Exclude
params.FilterDescendantsInstances = { folder }
local function place(m, x, z, yaw)
	local r = workspace:Raycast(Vector3.new(x, 20, z), Vector3.new(0, -40, 0), params)
	local y = (r and r.Position.Y or 1) + 3
	m:PivotTo(CFrame.new(x, y, z) * CFrame.Angles(0, math.rad(yaw), 0))
	m.Parent = folder
	return r and r.Instance.Name, y
end

local out = {}
local spots = { { -35, -8, 180 }, { 35, -15, 200 }, { -25, -40, 160 }, { 28, -42, 180 } }
for i, s in ipairs(spots) do
	local n, y = place(guard(i), s[1], s[2], s[3])
	table.insert(out, "G" .. i .. ":" .. tostring(n) .. ":" .. y)
end
local n, y = place(boss(), 0, -64, 180)
table.insert(out, "B:" .. tostring(n) .. ":" .. y)
for i, x in ipairs({ -4, 3 }) do
	local n2, y2 = place(bodyguard(i), x, -57, 180)
	table.insert(out, "BG" .. i .. ":" .. tostring(n2) .. ":" .. y2)
end
return table.concat(out, " ")
