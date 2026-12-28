-- makes ReplicatedStorage.People.<WHO> out of people/*/person.json + people/FacePlates.json (edit mode, can run again and again)
-- Line for build/manifest.txt (copy this file to build/NN_people.lua):
--   NN_people.lua   -   arena/ch1/people/*/person.json  arena/ch1/people/FacePlates.json
-- Inside the build K gives the assets (tools/assets.py add VARGO.fbx VARGO_C.png VARGO_N.png VARGO_R.png VARGO_F.png, FacePlates.fbx).
-- Without K two globals are enough: ID(name) -> asset number, and PEOPLE = { ["VARGO"] = <text of person.json>, FacePlates = <text> }.
-- Names: "VARGO/Clothes_Torso" = a mesh of VARGO.fbx, "VARGO_C" = a picture.
local AssetService = game:GetService("AssetService")
local HttpService = game:GetService("HttpService")
local RS = game:GetService("ReplicatedStorage")
local K = K
local ID = ID or function(name) return K.id(name) end
local CF, V3 = CFrame.new, Vector3.new

local BLOCKS = { -- name, size, place seen from the torso
	{ "HumanoidRootPart", V3(2, 2, 1), V3(0, 0, 0) },
	{ "Torso", V3(2, 2, 1), V3(0, 0, 0) },
	{ "Left Arm", V3(1, 2, 1), V3(-1.5, 0, 0) },
	{ "Right Arm", V3(1, 2, 1), V3(1.5, 0, 0) },
	{ "Left Leg", V3(1, 2, 1), V3(-0.5, -2, 0) },
	{ "Right Leg", V3(1, 2, 1), V3(0.5, -2, 0) },
}
local JOINTS = { -- name, parent block, block. C1 is always identity, C0 = place of the block (contract of all poses)
	{ "RootJoint", "HumanoidRootPart", "Torso", V3(0, 0, 0) },
	{ "Neck", "Torso", "Head", V3(0, 1.5, 0) },
	{ "Right Shoulder", "Torso", "Right Arm", V3(1.5, 0, 0) },
	{ "Left Shoulder", "Torso", "Left Arm", V3(-1.5, 0, 0) },
	{ "Right Hip", "Torso", "Right Leg", V3(0.5, -2, 0) },
	{ "Left Hip", "Torso", "Left Leg", V3(-0.5, -2, 0) },
}

local function url(name)
	return "rbxassetid://" .. string.format("%d", ID(name))
end

local function vec(t)
	return V3(t[1], t[2], t[3])
end

local function look(p) -- nothing of it is touched or hit, the blocks do that
	p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.Massless = false, false, false, false, true
	p.TopSurface, p.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
	return p
end

local loaded = {}
local function mesh(name, size)
	if not loaded[name] then
		if K then
			loaded[name] = K.mesh(name, nil, "Precise") -- never a rough version: thin cloth would tear open
		else
			loaded[name] = AssetService:CreateMeshPartAsync(Content.fromUri(url(name)), { CollisionFidelity = Enum.CollisionFidelity.Box, RenderFidelity = Enum.RenderFidelity.Precise })
		end
	end
	local p = loaded[name]:Clone()
	p.Size = vec(size)
	return look(p)
end

local function weld(block, p, offset)
	p.CFrame = block.CFrame * CF(offset)
	local w = Instance.new("Weld")
	w.Part0, w.Part1, w.C0 = block, p, CF(offset)
	w.Parent = p
end

local function build(d, plates)
	local who, b = d.who, d.build
	local skin = Color3.fromRGB(d.skin[1], d.skin[2], d.skin[3])
	local m = Instance.new("Model")
	m.Name = who
	local hum = Instance.new("Humanoid")
	hum.RigType = Enum.HumanoidRigType.R6
	hum.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
	hum.HealthDisplayType = Enum.HumanoidHealthDisplayType.AlwaysOff
	hum.Parent = m
	local colors = Instance.new("BodyColors")
	colors.Name = "Body Colors"
	for _, n in { "HeadColor3", "TorsoColor3", "LeftArmColor3", "RightArmColor3", "LeftLegColor3", "RightLegColor3" } do
		colors[n] = skin
	end
	colors.Parent = m

	local block = {}
	for _, e in BLOCKS do
		local p = Instance.new("Part")
		p.Name, p.Size, p.CFrame = e[1], e[2], CF(V3(0, 3, 0) + e[3])
		p.Color, p.Material = skin, Enum.Material.SmoothPlastic
		p.TopSurface, p.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
		p.CanCollide = e[1] == "Torso" or e[1] == "HumanoidRootPart"
		block[e[1]] = p
		p.Parent = m
	end
	block.HumanoidRootPart.Transparency = 1
	for _, n in b.hide do -- covered all round by the clothes
		block[n].Transparency = 1
	end
	-- the head is our own mesh with the shape of the classic round one, so the face plates fit it exactly
	local h = plates.plates.Head
	local head = mesh("FacePlates/Head", h.size)
	head.Name, head.Color, head.Material, head.CFrame = "Head", skin, Enum.Material.SmoothPlastic, CF(0, 4.5, 0)
	head.CanCollide, head.CanQuery, head.CanTouch, head.Massless = true, true, true, false
	head.Parent = m
	block.Head = head
	m.PrimaryPart = head

	for _, j in JOINTS do
		local w = Instance.new("Motor6D")
		w.Name, w.Part0, w.Part1 = j[1], block[j[2]], block[j[3]]
		w.C0, w.C1 = CF(j[4]), CFrame.identity
		w.Parent = block[j[2]]
	end

	for name, e in b.pieces do
		local p = mesh(who .. "/" .. name, e.size)
		p.Name = name
		if string.sub(name, 1, 5) == "Skin_" then
			p.Color, p.Material = skin, Enum.Material.SmoothPlastic
		else
			p.Color, p.Material = Color3.new(1, 1, 1), Enum.Material.SmoothPlastic
			p.TextureID = url(who .. "_C") -- seen when the SurfaceAppearance is off
			local a = Instance.new("SurfaceAppearance")
			a.ColorMap, a.NormalMap, a.RoughnessMap = url(who .. "_C"), url(who .. "_N"), url(who .. "_R")
			a.Parent = p
		end
		p.CastShadow = not (name == "Extra_Glasses")
		p.Parent = m
		weld(block[e.block], p, vec(e.offset))
	end

	-- ten thin plates, two are seen at a time: one Eyes_*, one Mouth_*
	for name, e in plates.plates do
		if name ~= "Head" then
			local p = mesh("FacePlates/" .. name, e.size)
			p.Name, p.Color, p.Material, p.TextureID = name, skin, Enum.Material.SmoothPlastic, url(who .. "_F")
			p.CastShadow = false
			p.Transparency = (name == "Eyes_open" or name == "Mouth_rest") and 0 or 1
			p.Parent = m
			weld(head, p, vec(e.offset))
		end
	end
	m:SetAttribute("Face", who .. "_F")
	m:SetAttribute("Skin", skin)
	m:SetAttribute("Woman", d.woman == true)
	return m
end

local texts, plates = {}, nil
if K then
	for key, text in _G.BUILD_DATA do
		if string.find(key, "FacePlates.json", 1, true) then
			plates = text
		elseif string.find(key, "person.json", 1, true) then
			table.insert(texts, text)
		end
	end
else
	for key, text in PEOPLE do
		if key == "FacePlates" then
			plates = text
		else
			table.insert(texts, text)
		end
	end
end
plates = HttpService:JSONDecode(plates)
local folder = RS:FindFirstChild("People") or Instance.new("Folder")
folder.Name, folder.Parent = "People", RS
local names = {}
for _, text in texts do
	local d = HttpService:JSONDecode(text)
	if d.build then -- finished by make.py
		local old = folder:FindFirstChild(d.who)
		if old then
			old:Destroy()
		end
		build(d, plates).Parent = folder
		table.insert(names, d.who)
	end
end
table.sort(names)
if K then
	K.say("people", table.concat(names, " "))
end
return "people " .. table.concat(names, " ")
