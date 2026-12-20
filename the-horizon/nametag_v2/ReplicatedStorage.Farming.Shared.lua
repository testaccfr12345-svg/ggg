local Workspace = game:GetService("Workspace")

local FarmShared = {}

FarmShared.SIZE = Vector2.new(16, 12)
FarmShared.ROWS = { -4.5, -1.5, 1.5, 4.5 }
FarmShared.COLS = { -6, -3, 0, 3, 6 }
FarmShared.REACH = 26
FarmShared.HOE = "Hoe"
FarmShared.SLOTS = 21
FarmShared.WATER_SLOT = 21
FarmShared.MAX_WATER = 200
FarmShared.BUCKET_WATER = 100

FarmShared.SOIL_OF = {
	[Enum.Material.Grass] = "Mud",
	[Enum.Material.LeafyGrass] = "Mud",
	[Enum.Material.Ground] = "Mud",
	[Enum.Material.Mud] = "Mud",
	[Enum.Material.Sand] = "Ground",
}
FarmShared.SOILS = {
	Mud = { name = "Rich soil", material = Enum.Material.Mud, speed = 1 },
	Ground = { name = "Sandy soil", material = Enum.Material.Ground, speed = 0.7 },
}

FarmShared.CROPS = {
	carrot = {
		name = "Carrot",
		seed = "carrot_seeds",
		stages = { "carrot crop stage 1", "carrot crop stage 2", "carrot crop stage 3" },
		time = 150,
		yield = { 2, 3 },
	},
	potato = {
		name = "Potato",
		seed = "potato_seeds",
		stages = { "potato crop stage 1", "potato crop stage 2", "potato crop stage 3", "potato crop stage 4" },
		time = 200,
		yield = { 2, 4 },
	},
	wheat = {
		name = "Wheat",
		seed = "wheat_seeds",
		stages = { "wheat crop stage 1", "wheat crop stage 2", "wheat crop stage 3", "wheat crop stage 4", "wheat crop stage 5" },
		time = 180,
		yield = { 2, 3 },
	},
}
FarmShared.ORDER = { "carrot", "potato", "wheat" }

function FarmShared.growTime(crop, soil)
	local d = FarmShared.CROPS[crop]
	local s = FarmShared.SOILS[soil]
	return d.time / (s and s.speed or 1)
end

local terrainOnly = RaycastParams.new()
terrainOnly.FilterType = Enum.RaycastFilterType.Include
terrainOnly.FilterDescendantsInstances = { Workspace.Terrain }
terrainOnly.IgnoreWater = false

function FarmShared.ground(p, fromY)
	return Workspace:Raycast(Vector3.new(p.X, fromY, p.Z), Vector3.new(0, -80, 0), terrainOnly)
end

local function reasonFor(mat)
	if mat == Enum.Material.Water then
		return "Can't farm on water"
	elseif mat == Enum.Material.Snow or mat == Enum.Material.Glacier or mat == Enum.Material.Ice then
		return "Too cold to farm here"
	elseif mat == Enum.Material.Rock or mat == Enum.Material.Slate or mat == Enum.Material.Basalt
		or mat == Enum.Material.Limestone or mat == Enum.Material.Sandstone then
		return "Too rocky to farm here"
	end
	return "Can't farm here"
end

function FarmShared.fit(pos, yaw)
	local base = CFrame.new(pos.X, 0, pos.Z) * CFrame.Angles(0, yaw, 0)
	local hx, hz = FarmShared.SIZE.X / 2 - 0.6, FarmShared.SIZE.Y / 2 - 0.6
	local lo, hi, sum, n = math.huge, -math.huge, 0, 0
	local votes = {}
	for _, fx in { -1, -0.5, 0, 0.5, 1 } do
		for _, fz in { -1, -0.33, 0.33, 1 } do
			local p = base * Vector3.new(fx * hx, 0, fz * hz)
			local hit = FarmShared.ground(p, pos.Y + 30)
			if not hit then
				return nil, "No ground here"
			end
			local soil = FarmShared.SOIL_OF[hit.Material]
			if not soil then
				return nil, reasonFor(hit.Material)
			end
			votes[soil] = (votes[soil] or 0) + 1
			lo, hi = math.min(lo, hit.Position.Y), math.max(hi, hit.Position.Y)
			sum += hit.Position.Y
			n += 1
		end
	end
	if hi - lo > 3.5 then
		return nil, "Too steep for a farm plot"
	end
	local soil, best = "Mud", -1
	for k, v in votes do
		if v > best then
			soil, best = k, v
		end
	end
	return CFrame.new(pos.X, sum / n, pos.Z) * CFrame.Angles(0, yaw, 0), nil, soil
end

local probe = Instance.new("Part")
probe.Anchored = true
probe.CanCollide = false
probe.CanQuery = false
probe.CanTouch = false

function FarmShared.blocked(cf, exclude)
	probe.Size = Vector3.new(FarmShared.SIZE.X - 0.6, 5, FarmShared.SIZE.Y - 0.6)
	probe.CFrame = cf * CFrame.new(0, 3, 0)
	local params = OverlapParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	local list = { Workspace.Terrain }
	for _, x in exclude or {} do
		table.insert(list, x)
	end
	params.FilterDescendantsInstances = list
	params.MaxParts = 8
	for _, p in Workspace:GetPartsInPart(probe, params) do
		local model = p:FindFirstAncestorOfClass("Model")
		if not (model and model:FindFirstChildOfClass("Humanoid")) and (p.CanCollide or p.Name == "PlotBounds") then
			if p.Name == "PlotBounds" then
				return "Another plot is here"
			end
			return "Something is in the way"
		end
	end
	return nil
end

function FarmShared.snap(pos, yaw, plots)
	local best, bestD = nil, 7
	for _, plot in plots do
		local cf = plot:GetAttribute("CF")
		if typeof(cf) == "CFrame" and (cf.Position - pos).Magnitude < 40 then
			for _, off in {
				Vector3.new(FarmShared.SIZE.X, 0, 0), Vector3.new(-FarmShared.SIZE.X, 0, 0),
				Vector3.new(0, 0, FarmShared.SIZE.Y), Vector3.new(0, 0, -FarmShared.SIZE.Y),
			} do
				local c = cf * off
				local d = (Vector3.new(c.X, 0, c.Z) - Vector3.new(pos.X, 0, pos.Z)).Magnitude
				if d < bestD then
					best, bestD = cf * CFrame.new(off), d
				end
			end
		end
	end
	if best then
		local _, y = best:ToEulerAnglesYXZ()
		return Vector3.new(best.X, pos.Y, best.Z), y
	end
	return pos, yaw
end

function FarmShared.plotAt(pos, plots, margin)
	margin = margin or 0.5
	for _, plot in plots do
		local cf = plot:GetAttribute("CF")
		if typeof(cf) == "CFrame" then
			local l = cf:PointToObjectSpace(pos)
			if math.abs(l.X) <= FarmShared.SIZE.X / 2 + margin and math.abs(l.Z) <= FarmShared.SIZE.Y / 2 + margin and math.abs(l.Y) < 8 then
				return plot
			end
		end
	end
	return nil
end

return FarmShared
