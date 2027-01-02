local Workspace = game:GetService("Workspace")

local Shared = {}

Shared.REACH = 30
Shared.SNAP = 3.5
Shared.ALIGN = math.rad(12)
Shared.TURN_RATE = math.rad(120)
Shared.HAMMER = "Hammer"

Shared.Defs = {
	HighStoneWall = { name = "High External Stone Wall", mat = "stone", hits = 6, foot = { -10, 10, -1.8, 1.8 }, sink = 4, ends = 10 },
	HighStoneGate = { name = "High External Stone Gate", mat = "stone", hits = 6, foot = { -10, 10, -1.8, 1.8 }, sink = 2.5, ends = 10 },
	HighWoodWall = { name = "High External Wooden Wall", mat = "wood", hits = 4, foot = { -10, 10, -1, 1 }, sink = 4, ends = 10 },
	HighWoodGate = { name = "High External Wooden Gate", mat = "wood", hits = 4, foot = { -10, 10, -1, 1 }, sink = 2.5, ends = 10 },
	WoodBarricade = { name = "Wooden Barricade Cover", mat = "wood", hits = 2, foot = { -3.1, 3.1, -2.5, 0.6 }, sink = 0.9 },
	Campfire = { name = "Campfire", mat = "wood", hits = 2, sink = 1, item = "campfire", ui = "Campfire", floor = true },
	Furnace = { name = "Forge", mat = "stone", hits = 4, sink = 1, item = "forge", ui = "Furnace", floor = true },
	DryingRack = { name = "Drying Rack", mat = "wood", hits = 2, sink = 1.2, item = "drying_rack", ui = "Drying Rack", floor = true },
	CompostBin = { name = "Compost Bin", mat = "wood", hits = 2, sink = 0.8, item = "compost_bin", ui = "Compost Bin", floor = true },
	PreservingBox = { name = "Preserving Box", mat = "wood", hits = 3, sink = 0.8, item = "preserving_box", ui = "Preserving Box", floor = true },
	Chest = { name = "Chest", mat = "wood", hits = 2, sink = 0.6, cost = { "planks", 10 }, ui = "Chest", floor = true },
	BigChest = { name = "Big Chest", mat = "wood", hits = 3, sink = 0.8, cost = { "planks", 20 }, ui = "Big Chest", floor = true },
	WoodenSign = { name = "Wooden Sign", mat = "wood", hits = 1, sink = 1, cost = { "planks", 4 }, ui = "Wooden Sign", floor = true },
	FishTrap = { name = "Fish Trap", mat = "wood", hits = 1, item = "fish_trap", ui = "Fish Trap", water = true, dip = 0.9 },
	CraftingTable = { name = "Crafting Table", mat = "wood", hits = 3, sink = 0.8, item = "crafting_table", floor = true },
	WallTorch = { name = "Wall Torch", mat = "wood", hits = 1, cost = { "planks", 3 }, ui = "Wall Torch", wall = true },
}
Shared.UI = {}
for kind, d in pairs(Shared.Defs) do
	if d.ui then
		Shared.UI[d.ui] = kind
	end
end
Shared.Order = { "HighStoneWall", "HighStoneGate", "HighWoodWall", "HighWoodGate", "WoodBarricade" }

local terrainOnly = RaycastParams.new()
terrainOnly.FilterType = Enum.RaycastFilterType.Include
terrainOnly.FilterDescendantsInstances = { Workspace.Terrain }
terrainOnly.IgnoreWater = false

local surfaces = RaycastParams.new()
surfaces.FilterType = Enum.RaycastFilterType.Include

local depthOnly = RaycastParams.new()
depthOnly.FilterType = Enum.RaycastFilterType.Include
depthOnly.FilterDescendantsInstances = { Workspace.Terrain }
depthOnly.IgnoreWater = true

local function surfaceList()
	local buildings = Workspace:FindFirstChild("Buildings")
	surfaces.FilterDescendantsInstances = buildings and { Workspace.Terrain, buildings } or { Workspace.Terrain }
	return surfaces
end

local footCache = {}
local function footOf(kind)
	if not footCache[kind] then
		local template = script.Parent:WaitForChild("Templates"):WaitForChild(kind)
		local f = { -0.5, 0.5, -0.5, 0.5 }
		for _, b in Shared.boxes(template) do
			local h = b.size / 2
			f = { math.min(f[1], b.cf.X - h.X), math.max(f[2], b.cf.X + h.X), math.min(f[3], b.cf.Z - h.Z), math.max(f[4], b.cf.Z + h.Z) }
		end
		footCache[kind] = { f[1] * 0.85, f[2] * 0.85, f[3] * 0.85, f[4] * 0.85 }
	end
	return footCache[kind]
end

local function floorFit(kind, d, pos, yaw)
	local base = CFrame.new(pos.X, 0, pos.Z) * CFrame.Angles(0, yaw, 0)
	local f = footOf(kind)
	local params = surfaceList()
	local lo, hi = math.huge, -math.huge
	for _, c in { { 0, 0 }, { f[1], f[3] }, { f[1], f[4] }, { f[2], f[3] }, { f[2], f[4] } } do
		local p = base * Vector3.new(c[1], 0, c[2])
		local hit = Workspace:Raycast(Vector3.new(p.X, pos.Y + 2.5, p.Z), Vector3.new(0, -8, 0), params)
		if not hit then
			return nil, "No ground here"
		end
		if hit.Material == Enum.Material.Water then
			return nil, "Can't place on water"
		end
		lo, hi = math.min(lo, hit.Position.Y), math.max(hi, hit.Position.Y)
	end
	if hi - lo > d.sink then
		return nil, "Too steep here"
	end
	return CFrame.new(pos.X, lo + 0.05, pos.Z) * CFrame.Angles(0, yaw, 0)
end

local function waterFit(d, pos, yaw)
	local hit = Workspace:Raycast(Vector3.new(pos.X, pos.Y + 6, pos.Z), Vector3.new(0, -20, 0), terrainOnly)
	if not hit or hit.Material ~= Enum.Material.Water then
		return nil, "Place it in water"
	end
	local surface = hit.Position.Y
	local bottom = Workspace:Raycast(Vector3.new(pos.X, surface, pos.Z), Vector3.new(0, -30, 0), depthOnly)
	if bottom and surface - bottom.Position.Y < 1.5 then
		return nil, "Too shallow here"
	end
	return CFrame.new(pos.X, surface - d.dip, pos.Z) * CFrame.Angles(0, yaw, 0)
end

local function wallFit(pos, yaw)
	local look = CFrame.Angles(0, yaw, 0).LookVector
	local hit = Workspace:Raycast(pos + look * 0.8, -look * 2, surfaceList())
	if not hit or math.abs(hit.Normal.Y) > 0.35 then
		return nil, "Aim at a wall"
	end
	local flat = Vector3.new(hit.Normal.X, 0, hit.Normal.Z).Unit
	if flat:Dot(look) < 0.8 then
		return nil, "Aim at a wall"
	end
	return CFrame.lookAt(hit.Position, hit.Position + flat), nil, hit.Instance
end

function Shared.yawOf(cf)
	local look = cf.LookVector
	return math.atan2(-look.X, -look.Z)
end

function Shared.fit(kind, pos, yaw)
	local d = Shared.Defs[kind]
	if d.wall then
		return wallFit(pos, yaw)
	elseif d.water then
		return waterFit(d, pos, yaw)
	elseif d.floor then
		return floorFit(kind, d, pos, yaw)
	end
	local base = CFrame.new(pos.X, 0, pos.Z) * CFrame.Angles(0, yaw, 0)
	local f = d.foot
	local lo, hi = math.huge, -math.huge
	for i = 0, 4 do
		local x = f[1] + (f[2] - f[1]) * i / 4
		for _, z in { f[3], f[4] } do
			local p = base * Vector3.new(x, 0, z)
			local hit = Workspace:Raycast(Vector3.new(p.X, pos.Y + 30, p.Z), Vector3.new(0, -80, 0), terrainOnly)
			if not hit then
				return nil, "No ground here"
			end
			if hit.Material == Enum.Material.Water then
				return nil, "Can't place on water"
			end
			lo, hi = math.min(lo, hit.Position.Y), math.max(hi, hit.Position.Y)
		end
	end
	if hi - lo > d.sink then
		return nil, "Too steep here"
	end
	return CFrame.new(pos.X, lo + 0.12, pos.Z) * CFrame.Angles(0, yaw, 0)
end

function Shared.boxes(template)
	local out = {}
	local pivot = template:GetPivot()
	for _, p in template:GetDescendants() do
		if p:IsA("BasePart") and string.match(p.Name, "^Collider") then
			table.insert(out, { cf = pivot:ToObjectSpace(p.CFrame), size = p.Size })
		end
	end
	return out
end

local function describe(p)
	local deps = Workspace:FindFirstChild("Deployables")
	if deps and p:IsDescendantOf(deps) then
		local leaf = p.Parent and string.match(p.Parent.Name, "^Leaf")
		return leaf and "A gate door is in the way" or "Another wall is in the way"
	end
	local buildings = Workspace:FindFirstChild("Buildings")
	if buildings and p:IsDescendantOf(buildings) then
		return "A building is in the way"
	end
	if p.Name == "PlotBounds" then
		return "A farm plot is in the way"
	end
	for _, name in { "Nature", "Biomes", "Swamp" } do
		local f = Workspace:FindFirstChild(name)
		if f and p:IsDescendantOf(f) then
			return string.find(p:GetFullName(), "Rock") and "A rock is in the way" or "A tree is in the way"
		end
	end
	return "Something is in the way"
end

local function joined(kind, cf)
	local d = Shared.Defs[kind]
	local deps = Workspace:FindFirstChild("Deployables")
	local out = {}
	if not d.ends or not deps then
		return out, false
	end
	local mine = { cf * Vector3.new(-d.ends, 0, 0), cf * Vector3.new(d.ends, 0, 0) }
	local sharp = false
	for _, m in deps:GetChildren() do
		local od = Shared.Defs[m:GetAttribute("Deployable") or ""]
		if od and od.ends then
			local pv = m:GetPivot()
			if (pv.Position - cf.Position).Magnitude < 45 then
				local touching = false
				for _, sx in { -1, 1 } do
					local e = pv * Vector3.new(sx * od.ends, 0, 0)
					for _, g in mine do
						if Vector2.new(e.X - g.X, e.Z - g.Z).Magnitude < 0.35 then
							touching = true
						end
					end
				end
				if touching then
					for _, c in m:GetChildren() do
						if not string.match(c.Name, "^Leaf") then
							table.insert(out, c)
						end
					end
					if Vector2.new(pv.X - cf.X, pv.Z - cf.Z).Magnitude < d.ends then
						sharp = true
					end
				end
			end
		end
	end
	return out, sharp
end

function Shared.blocked(kind, cf, boxes, ignore)
	local d = Shared.Defs[kind]
	local params = OverlapParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	local list = { Workspace.Terrain }
	for _, x in ignore or {} do
		table.insert(list, x)
	end
	local wild = Workspace:FindFirstChild("WildPlants")
	if wild then
		table.insert(list, wild)
	end
	local near, sharp = joined(kind, cf)
	if sharp then
		return "That corner is too sharp"
	end
	for _, x in near do
		table.insert(list, x)
	end
	params.FilterDescendantsInstances = list
	for _, b in boxes do
		local reachesEnd = d.ends and math.abs(b.cf.X) + b.size.X / 2 > d.ends - 0.2
		local sx = reachesEnd and math.min(4, b.size.X * 0.5) or 0.3
		local size = Vector3.new(math.max(b.size.X - sx, 0.2), math.max(b.size.Y - 0.4, 0.2), math.max(b.size.Z - 0.3, 0.2))
		for _, p in Workspace:GetPartBoundsInBox(cf * b.cf, size, params) do
			local model = p:FindFirstAncestorOfClass("Model")
			if model and model:FindFirstChildOfClass("Humanoid") then
				return "Someone is in the way"
			end
			-- (not on top of an animal - its body doesn't collide. Client only: the server only knows where it started -
			-- BuildCover, 2026-12-01)
			if game:GetService("RunService"):IsClient() and require(game:GetService("ReplicatedStorage"):WaitForChild("BuildCover")).isAnimal(p) then
				return "An animal is in the way"
			end
			if p.CanCollide or string.match(p.Name, "^Collider") or p.Name == "PlotBounds" then
				return describe(p)
			end
		end
	end
	return nil
end

function Shared.snap(kind, cf, placed)
	local d = Shared.Defs[kind]
	if not d.ends then
		return cf, false
	end
	local mine = { cf * Vector3.new(-d.ends, 0, 0), cf * Vector3.new(d.ends, 0, 0) }
	local best, bestD = nil, Shared.SNAP
	for _, m in placed do
		local od = Shared.Defs[m:GetAttribute("Deployable") or ""]
		if od and od.ends then
			local pv = m:GetPivot()
			if (pv.Position - cf.Position).Magnitude < 45 then
				for _, sx in { -1, 1 } do
					local e = pv * Vector3.new(sx * od.ends, 0, 0)
					for i, g in mine do
						local dist = Vector2.new(e.X - g.X, e.Z - g.Z).Magnitude
						if dist < bestD then
							best, bestD = { e = e, i = i, pv = pv }, dist
						end
					end
				end
			end
		end
	end
	if not best then
		return cf, false
	end
	local yaw = Shared.yawOf(cf)
	local oyaw = Shared.yawOf(best.pv)
	local diff = (yaw - oyaw + math.pi) % (2 * math.pi) - math.pi
	if math.abs(diff) < Shared.ALIGN then
		yaw = oyaw
	elseif math.abs(math.abs(diff) - math.pi) < Shared.ALIGN then
		yaw = oyaw + math.pi
	end
	local turned = CFrame.new(cf.Position) * CFrame.Angles(0, yaw, 0)
	local g = turned * Vector3.new((best.i == 1 and -1 or 1) * d.ends, 0, 0)
	return turned + Vector3.new(best.e.X - g.X, 0, best.e.Z - g.Z), true
end

return Shared
