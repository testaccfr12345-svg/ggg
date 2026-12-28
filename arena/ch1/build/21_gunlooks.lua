-- the new looks: every old part of a gun becomes a MeshPart with pictures, on the same place, with the same joints
local LOOKS = { -- install file, model, pictures
	{ "AKM", "Look_AKM" },
	{ "DesertEagle", "Look_DesertEagle" },
	{ "DesertEagle_Gold", "Look_DeagleGold" },
	{ "R870", "Look_R870" },
	{ "USP_Compact", "Look_USP_Compact" },
	{ "Uzi", "Look_Uzi" },
}
local function find(path)
	local o = game
	for w in string.gmatch(path, "[^%.]+") do
		o = o:FindFirstChild(w) or error("not there: " .. path)
	end
	return o
end
local function partOf(gun, name) -- a joint can have the same name
	for _, p in gun:GetDescendants() do
		if p.Name == name and p:IsA("BasePart") then
			return p
		end
	end
	error(gun:GetFullName() .. " has no part " .. name)
end
for _, l in LOOKS do
	local d = K.data(l[1] .. "/install.json")
	for _, path in d.models or { "ReplicatedStorage.Guns." .. d.gun } do
		local gun = find(path)
		if gun:GetAttribute("Look") then
			continue
		end
		for _, s in d.parts do
			local old = partOf(gun, s.part)
			local p = K.mesh(l[2] .. "/" .. (s.same_mesh_as or s.mesh), nil, "Precise")
			local k = old.Size.Magnitude / Vector3.new(table.unpack(s.old_part_size)).Magnitude -- the gun may stand here in another scale
			p.Name = s.part
			p.Size = Vector3.new(table.unpack(s.size)) * k
			p.CFrame = old.CFrame * CFrame.new(Vector3.new(s.offset[1], s.offset[2], s.offset[3]) * k)
			p.Anchored, p.CastShadow, p.Massless = old.Anchored, old.CastShadow, old.Massless
			p.Color = if s.Color then Color3.fromHex(s.Color) else Color3.new(1, 1, 1)
			p.Material, p.Reflectance = Enum.Material.SmoothPlastic, 0
			p.Transparency = if s.part == "P14" or s.part == "P16" then 1 else 0 -- these two lie doubled in the AKM
			K.skin(p, l[2])
			p.Parent = old.Parent -- now already: the joints that move over with it are looked for in the whole gun
			for _, c in old:GetChildren() do
				if not (c:IsA("SurfaceAppearance") or c:IsA("DataModelMesh") or c:IsA("Decal")) then
					c.Parent = p
				end
			end
			for _, w in gun:GetDescendants() do
				if w:IsA("JointInstance") or w:IsA("WeldConstraint") then
					if w.Part0 == old then w.Part0 = p end
					if w.Part1 == old then w.Part1 = p end
				end
			end
			if gun:IsA("Model") and gun.PrimaryPart == old then
				gun.PrimaryPart = p
			end
			old:Destroy()
		end
		gun:SetAttribute("Look", "final1")
	end
end
