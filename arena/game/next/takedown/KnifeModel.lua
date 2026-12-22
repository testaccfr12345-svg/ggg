-- THE HIT: the knife you see in the first person (ReplicatedStorage.KnifeModel). One mesh: ReplicatedStorage.Things.Knife (knife/knife_build.lua makes it after the upload).
-- Knife space: 0 = middle of the handle, +Y to the tip, -Z edge, X thickness. As long as the mesh is not in the place, five plain blocks stand in for it.
local RS = game:GetService("ReplicatedStorage")
local KnifeModel = {}
KnifeModel.__index = KnifeModel
local CF, V3 = CFrame.new, Vector3.new
local BLOCKS = { -- place, size, colour, material
	{ V3(0, 0.53, -0.006), V3(0.024, 0.40, 0.145), Color3.fromRGB(150, 152, 156), Enum.Material.Metal },
	{ V3(0, 0.80, 0.010), V3(0.014, 0.20, 0.085), Color3.fromRGB(150, 152, 156), Enum.Material.Metal },
	{ V3(0, 0.316, -0.009), V3(0.075, 0.027, 0.17), Color3.fromRGB(150, 114, 62), Enum.Material.Metal },
	{ V3(0, 0.10, -0.004), V3(0.095, 0.40, 0.135), Color3.fromRGB(46, 29, 20), Enum.Material.Wood },
	{ V3(0, -0.19, -0.010), V3(0.100, 0.20, 0.155), Color3.fromRGB(20, 20, 21), Enum.Material.Fabric },
}
local function prepare(p)
	p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow, p.Massless = true, false, false, false, false, true
	return p
end
function KnifeModel.new()
	local self = setmetatable({ parts = {}, size = 0 }, KnifeModel)
	local things = RS:FindFirstChild("Things")
	local mesh = things and things:FindFirstChild("Knife")
	if mesh and mesh:IsA("BasePart") then
		self.parts[1] = { part = prepare(mesh:Clone()), at = -mesh.PivotOffset.Position, size = mesh.Size }
	else
		for i, b in ipairs(BLOCKS) do
			local p = prepare(Instance.new("Part"))
			p.Color, p.Material = b[3], b[4]
			self.parts[i] = { part = p, at = b[1], size = b[2] }
		end
	end
	for _, q in ipairs(self.parts) do
		q.part.Name = "Knife"
	end
	return self
end
function KnifeModel:show(cf, scale, parent) -- cf = middle of the handle in the world
	local s = scale or 1
	local new = math.abs(s - self.size) > 1e-3
	self.size = new and s or self.size
	for _, q in ipairs(self.parts) do
		if new then
			q.part.Size = q.size * s
		end
		q.part.CFrame = cf * CF(q.at * s)
		if q.part.Parent ~= parent then
			q.part.Parent = parent
		end
	end
end
function KnifeModel:hide()
	for _, q in ipairs(self.parts) do
		if q.part.Parent then
			q.part.Parent = nil
		end
	end
end
return KnifeModel
