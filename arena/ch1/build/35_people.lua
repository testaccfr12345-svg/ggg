-- everybody of the game: ReplicatedStorage.People.<WHO> out of people/<WHO>/person.json (made by people/kit/make.py) and people/FacePlates.json
-- R6 as the brains, the acting and the film want it: six blocks + HumanoidRootPart, Motor6D with C1 = identity, C0 = place of the block, PrimaryPart = Head.
-- Clothes, hair, hats, faces = MeshParts welded to their block, only to look at. Attributes: Face, Skin, Woman, Size (1.12, already scaled), Variants (GUARD_A, GUARD_A_2, GUARD_A_3)
local RS = game:GetService("ReplicatedStorage")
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

local url = K.url

local function vec(t)
	return V3(t[1], t[2], t[3])
end

local function look(p) -- nothing of it is touched or hit, the blocks do that
	p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.Massless = false, false, false, false, true
	p.TopSurface, p.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
	return p
end

local function mesh(name, size)
	local p = K.mesh(name, nil, "Precise") -- never a rough version: thin cloth would tear open
	if size then
		p.Size = vec(size)
	end
	return look(p)
end

local function weld(block, p, offset)
	p.CFrame = block.CFrame * CF(offset)
	local w = Instance.new("Weld")
	w.Part0, w.Part1, w.C0 = block, p, CF(offset)
	if string.sub(p.Name, 1, 5) == "Prop_" then -- what he holds: the takedown and the brains look for this name
		w.Name = "Grip"
	end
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
	-- the head = the real round R6 head, the face plates fit it exactly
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
		if e.glow then -- the dial of the bodyguard's watch: plain colour without a picture, so SoldierAnim can let it shine
			p.Color, p.Material = Color3.fromRGB(e.glow[1], e.glow[2], e.glow[3]), Enum.Material.SmoothPlastic
		elseif e.skin then
			p.Color, p.Material = skin, Enum.Material.SmoothPlastic
		else
			p.Color, p.Material = Color3.new(1, 1, 1), Enum.Material.SmoothPlastic
			p.TextureID = url(who .. "_C") -- seen when the SurfaceAppearance is off
			local a = Instance.new("SurfaceAppearance")
			a.ColorMap, a.NormalMap, a.RoughnessMap = url(who .. "_C"), url(who .. "_N"), url(who .. "_R")
			a.Parent = p
		end
		if name == "Hair" and (d.hair.style == "crop" or d.hair.style == "shaved") and (who == "MARCO" or not b.pieces.Hat) then -- short hair lay so close that the skull came through at the back
			p.Size *= V3(1.045, 1.027, 1.045)
		end
		p.CastShadow = not (name == "Extra_Glasses" or name == "Dial")
		p.DoubleSided = name == "Hat" -- in the opening film Vargo holds it in his hand: seen from below it had no inside
		p.Parent = m
		weld(block[e.block], p, vec(e.offset))
	end
	for _, n in { "Left Arm", "Right Arm" } do -- the skin of an arm is its own piece: only what one sees of it. Under a sleeve there is none, so on a phone nothing flickers through (his video, 30 Dec 2026)
		if m:FindFirstChild("Skin_" .. (string.gsub(n, " ", ""))) then
			block[n].Transparency = 1
		end
	end
	if d.hair and d.hair.style == "roblox" then -- a hair of the Roblox catalogue
		local a = d.hair.asset
		local p = mesh(a .. "/Handle")
		p.Name, p.Size, p.Color = "Hair", p.Size * d.hair.scale, Color3.new(1, 1, 1)
		p.TextureID = url(a .. "_T")
		local s = Instance.new("SurfaceAppearance")
		s.ColorMap, s.NormalMap, s.RoughnessMap, s.MetalnessMap = url(a .. "_C"), url(a .. "_N"), url(a .. "_R"), url(a .. "_M")
		s.Parent = p
		p.Parent = m
		weld(head, p, vec(d.hair.at))
	end
	if m:FindFirstChild("HoodUp") and m:FindFirstChild("HoodDown") then -- one of the two is seen, scripts swap them
		m.HoodDown.Transparency = 1
	end

	for _, n in d.hidden or {} do -- things he has with him but does not wear at first
		m[n].Transparency = 1
	end

	if not d.noface then
		-- ten thin plates, two are seen at a time: one Eyes_*, one Mouth_*. The picture _F has the skin under the lines and no clear pixels: shown = Transparency 0
		for name, e in plates.plates do
			if name ~= "Head" then
				local p = mesh("FacePlates/" .. name, e.size)
				p.Name, p.Color, p.Material, p.TextureID = name, Color3.new(1, 1, 1), Enum.Material.SmoothPlastic, url(who .. "_F")
				p.CastShadow = false
				p.Transparency = (name == "Eyes_open" or name == "Mouth_rest") and 0 or 1
				p.Parent = m
				weld(head, p, vec(e.offset))
			end
		end
	end
	if not d.noface then
		m:SetAttribute("Face", who .. "_F")
	end
	m:SetAttribute("Skin", skin)
	m:SetAttribute("Woman", d.woman == true)
	if d.variants then -- there are GUARD_A, GUARD_A_2, GUARD_A_3: the same kind of man, other head and colours
		m:SetAttribute("Variants", d.variants)
	end
	if d.scale and d.scale ~= 1 then -- a big man: blocks, joints and clothes together
		m:SetAttribute("Size", d.scale)
		m:ScaleTo(d.scale)
	end
	return m
end

local plates = K.data("FacePlates.json")
local folder = K.fresh(RS, "Folder", "People")
local names = {}
for file in _G.BUILD_DATA do
	if string.find(file, "person.json", 1, true) then
		local d = K.data(file)
		if d.build then -- finished by make.py
			build(d, plates).Parent = folder
			table.insert(names, d.who)
		end
	end
end
table.sort(names)
K.say("people", #names, table.concat(names, " "))
