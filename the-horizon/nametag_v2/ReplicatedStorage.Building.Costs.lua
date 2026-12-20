local Shared = require(script.Parent:WaitForChild("Shared"))

local Costs = {}

Costs.ITEM = { Planks = "planks", Stone = "stone", Metal = "metal_ingot" }
Costs.MATERIAL = { wood = "Planks", stone = "Stone", metal = "Metal" }
Costs.MAX_HEALTH = { wood = 250, stone = 500, metal = 1000 }
Costs.REFUND = 0.5
Costs.STONE_EXTRA = 1

Costs.SHAPES = {
	{ "Wooden Platform", "Foundation", 4 },
	{ "Triangle Platform", "TriFoundation", 2 },
	{ "Wall", "Wall", 4 },
	{ "Half Wall", "HalfWall", 2 },
	{ "Low Wall", "LowWall", 1 },
	{ "Window Wall", "WindowWall", 3 },
	{ "Door Wall", "DoorWall", 3 },
	{ "Ceiling", "Floor", 4 },
	{ "Triangle Ceiling", "TriFloor", 2 },
	{ "Stairs", "Stairs", 4 },
	{ "Roof", "Roof", 4 },
	{ "Window", "Window", 2 },
	{ "Door", "Door", 3 },
	{ "Raised Platform", "Mahmoud", 4 },
}

local byName, bySuffix = {}, {}
for _, entry in ipairs(Costs.SHAPES) do
	byName[entry[1]] = entry
	bySuffix[entry[2]] = entry
end

local function split(id)
	if type(id) ~= "string" then
		return nil, nil
	end
	return string.match(id, "^(%u%l+)(.+)$")
end

function Costs.idFor(uiName, stone)
	local entry = byName[uiName]
	if not entry then
		return nil
	end
	local id = (stone == "metal" and "Metal" or stone and "Stone" or "Wood") .. entry[2]
	if Shared.Pieces[id] then
		return id
	end
	return nil
end

function Costs.uiName(id)
	local d = Shared.Pieces[id]
	local _, suffix = split(id)
	local entry = suffix and bySuffix[suffix]
	if not d or not entry or d.mat == "metal" then
		return d and d.name or tostring(id), false, false
	end
	return entry[1], d.mat == "stone", true
end

function Costs.place(id)
	local d = Shared.Pieces[id]
	local _, suffix = split(id)
	local entry = suffix and bySuffix[suffix]
	if not d or not entry then
		return nil, 0
	end
	if d.mat == "wood" then
		return "Planks", entry[3]
	elseif d.mat == "stone" then
		return "Stone", entry[3] + Costs.STONE_EXTRA
	elseif d.mat == "metal" then
		return "Metal", entry[3]
	end
	return nil, 0
end

function Costs.upgradeTo(id)
	local d = Shared.Pieces[id]
	local _, suffix = split(id)
	if not d or (d.mat ~= "wood" and d.mat ~= "stone") or not suffix then
		return nil
	end
	local to = (d.mat == "stone" and "Metal" or "Stone") .. suffix
	if Shared.Pieces[to] then
		return to
	end
	return nil
end

function Costs.repair(id, health, maxHealth)
	local material, amount = Costs.place(id)
	if not material then
		return nil, 0
	end
	maxHealth = math.max(1, tonumber(maxHealth) or 1)
	health = math.clamp(tonumber(health) or maxHealth, 0, maxHealth)
	if health >= maxHealth then
		return material, 0
	end
	return material, math.max(1, math.ceil(amount * (1 - health / maxHealth)))
end

function Costs.refund(id)
	local material, amount = Costs.place(id)
	if not material then
		return nil, 0
	end
	return material, math.max(1, math.floor(amount * Costs.REFUND))
end

return Costs
