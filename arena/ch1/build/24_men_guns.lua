-- the guns men carry: RS.MenGuns.<AKM R870 UZI USP DEAGLE DEAGLE_GOLD>, a Model with PrimaryPart Body and its Mag (the shotgun: Pump), together under 3000 triangles, with the pictures of the player's guns.
-- The CFrame of both parts is the middle of the pistol grip, -Z along the barrel. Attribute ExtraAt = where the middle of magazine or pump is. How they are made: arena/ch1/guns/kit/men.py
local RS = game:GetService("ReplicatedStorage")
local box = K.fresh(RS, "Folder", "MenGuns")
for name, d in K.data("men.json") do
	local m = K.new("Model", nil, { Name = name })
	local function piece(kind)
		local p = K.mesh("MenGuns/" .. name .. "_" .. kind, { Name = kind, CFrame = CFrame.new(), Massless = true, Anchored = false })
		K.skin(p, d.look).NormalMap = "" -- the fine relief belongs to the big mesh, on the light one it would show wrong shadows
		p.Parent = m
		return p
	end
	local body, extra = piece("Body"), piece(d.extra)
	m.PrimaryPart = body
	K.weld(body, extra)
	m:SetAttribute("ExtraAt", Vector3.new(table.unpack(d.extraAt)))
	m.Parent = box
end
-- the same guns to lie on a table, on a wall or on the floor: RS.GunShow.<AKM R870 UZI USP DEAGLE DEAGLE_GOLD AWM M4A1>, in their real size (1 stud = 35 cm), anchored, 0 = the grip, -Z along the barrel
local REAL = { AKM = 0.55, R870 = 0.55, UZI = 0.655, USP = 0.52, DEAGLE = 0.52, DEAGLE_GOLD = 0.52 }
local show = K.fresh(RS, "Folder", "GunShow")
local function still(m)
	for _, p in m:GetDescendants() do
		if p:IsA("BasePart") then
			p.Anchored = true
		end
	end
	m.Parent = show
end
for name, k in REAL do
	local m = box[name]:Clone()
	m:SetAttribute("ExtraAt", nil)
	m:ScaleTo(k)
	still(m)
end
for name, sets in { AWM = { "AWM_A", "AWM_B" }, M4A1 = { "M4_A", "M4_B" } } do
	local m = K.new("Model", nil, { Name = name })
	for i, set in sets do
		local p = K.mesh("GunShow/" .. set, { Name = if i == 1 then "Body" else "Front", CFrame = CFrame.new(), Massless = true })
		K.skin(p, set)
		p.Parent = m
	end
	m.PrimaryPart = m.Body
	still(m)
end
