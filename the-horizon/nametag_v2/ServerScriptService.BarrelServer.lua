-- Breakable barrels (UPDATE 281): scattered on the island's land, broken with fists (many hits) or axes (few);
-- every melee hit arrives through ServerStorage.MineHit (BowServer: slash and punch). On the last hit the barrel goes,
-- every screen near it plays BarrelClient's break-apart, and the breaker gets 3-4 kinds of loot (a bag at their feet
-- for what doesn't fit). A broken barrel comes back somewhere else after RESPAWN seconds.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")
local PhysicsService = game:GetService("PhysicsService")

local COUNT = 30
local RESPAWN = 300
local HP = 100
local HIT = { Fists = 10, AxeChopAnim1 = 25, MetalAxeChopAnim1 = 34 } -- (fists 10 hits, stone axe 4, metal axe 3)
local OTHER_HIT = 17 -- (any other melee tool: 6 hits)
local HIT_GAP = 0.25
local FX_RANGE = 160
local AREA = { -1140, 740, -1080, 430 } -- (x min, x max, z min, z max of the island's land)
local SPACING = 40
local COMMON = 0.25
local LOOT = {
	{ id = "plastic", min = 1, max = 3, chance = 0.45 },
	{ id = "planks", min = 2, max = 5, chance = 0.40 },
	{ id = "stone", min = 2, max = 5, chance = 0.35 },
	{ id = "rope", min = 1, max = 2, chance = 0.30 },
	{ id = "string", min = 1, max = 3, chance = 0.30 },
	{ id = "nails", min = 2, max = 5, chance = 0.25 },
	{ id = "bread", min = 1, max = 1, chance = 0.15 },
	{ id = { "cup_empty", "cup_clean" }, min = 1, max = 1, chance = 0.10 },
	{ id = { "potato_seeds", "carrot_seeds", "wheat_seeds" }, min = 2, max = 3, chance = 0.10 },
	{ id = "metal_ingot", min = 1, max = 1, chance = 0.05 },
	{ id = "jerky", min = 1, max = 1, chance = 0.05 },
}

local template = ReplicatedStorage:WaitForChild("Barrels"):WaitForChild("Breakable")
local api = ServerStorage:WaitForChild("InventoryApi")

local mineHit = ServerStorage:FindFirstChild("MineHit")
if not mineHit then
	mineHit = Instance.new("BindableEvent")
	mineHit.Name = "MineHit"
	mineHit.Parent = ServerStorage
end

local remote = ReplicatedStorage:FindFirstChild("BarrelEvent")
if not remote then
	remote = Instance.new("RemoteEvent")
	remote.Name = "BarrelEvent"
	remote.Parent = ReplicatedStorage
end

pcall(function()
	PhysicsService:RegisterCollisionGroup("BarrelBits")
	PhysicsService:CollisionGroupSetCollidable("BarrelBits", "BarrelBits", false)
end)

local folder = Instance.new("Folder")
folder.Name = "BreakableBarrels"
folder.Parent = workspace

local groundParams = RaycastParams.new()
groundParams.FilterType = Enum.RaycastFilterType.Include
groundParams.FilterDescendantsInstances = { workspace.Terrain }
groundParams.IgnoreWater = false
local overlap = OverlapParams.new()
overlap.FilterType = Enum.RaycastFilterType.Exclude
overlap.FilterDescendantsInstances = { workspace.Terrain }

local lastHit = {}

local function findSpot()
	for _ = 1, 80 do
		local x = math.random() * (AREA[2] - AREA[1]) + AREA[1]
		local z = math.random() * (AREA[4] - AREA[3]) + AREA[3]
		local hit = workspace:Raycast(Vector3.new(x, 500, z), Vector3.new(0, -1000, 0), groundParams)
		if hit and hit.Material ~= Enum.Material.Water and hit.Normal.Y > 0.9 then
			local at = hit.Position
			local free = true
			for _, b in folder:GetChildren() do
				if (b:GetPivot().Position - at).Magnitude < SPACING then
					free = false
					break
				end
			end
			if free and #workspace:GetPartBoundsInBox(CFrame.new(at + Vector3.new(0, 1.5, 0)), Vector3.new(4.4, 2.6, 4.4), overlap) == 0 then
				-- (lying on its side: the ground under both ends decides the tilt)
				local yaw = math.random() * math.pi * 2
				local along = Vector3.new(math.cos(yaw), 0, math.sin(yaw)) * 2
				local a = workspace:Raycast(at + along + Vector3.new(0, 6, 0), Vector3.new(0, -12, 0), groundParams)
				local b = workspace:Raycast(at - along + Vector3.new(0, 6, 0), Vector3.new(0, -12, 0), groundParams)
				if a and b and a.Material ~= Enum.Material.Water and b.Material ~= Enum.Material.Water
					and math.abs(a.Position.Y - b.Position.Y) < 1 and at.Y - (a.Position.Y + b.Position.Y) / 2 < 0.4 then
					local length = (a.Position - b.Position).Unit
					local side = length:Cross(Vector3.yAxis).Unit
					local centre = (a.Position + b.Position) / 2 + side:Cross(length) * 1.3
					return CFrame.fromMatrix(centre - length * 1.865, side, length) * CFrame.Angles(0, math.random() * math.pi * 2, 0)
				end
			end
		end
	end
	return nil
end

local function spawnBarrel()
	local cf = findSpot()
	if not cf then
		return false
	end
	local barrel = template:Clone()
	barrel:SetAttribute("HP", HP)
	barrel:PivotTo(cf)
	barrel.Parent = folder
	return true
end

local function pickLoot()
	local want = math.random(3, 4)
	local got, pool = {}, {}
	for _, e in LOOT do
		if math.random() < e.chance then
			table.insert(got, e)
		elseif e.chance >= COMMON then
			table.insert(pool, e)
		end
	end
	while #got > want do
		local commons = {}
		for i, e in got do
			if e.chance >= COMMON then
				table.insert(commons, i)
			end
		end
		table.remove(got, #commons > 0 and commons[math.random(#commons)] or math.random(#got))
	end
	while #got < want and #pool > 0 do
		local total = 0
		for _, e in pool do
			total += e.chance
		end
		local r = math.random() * total
		local i = 1
		while i < #pool and r > pool[i].chance do
			r -= pool[i].chance
			i += 1
		end
		table.insert(got, table.remove(pool, i))
	end
	return got
end

local function fxNear(position, ...)
	for _, plr in Players:GetPlayers() do
		local root = plr.Character and plr.Character:FindFirstChild("HumanoidRootPart")
		if root and (root.Position - position).Magnitude < FX_RANGE then
			remote:FireClient(plr, ...)
		end
	end
end

mineHit.Event:Connect(function(player, part, viewModel)
	if typeof(player) ~= "Instance" or not player:IsA("Player") or player.Parent ~= Players then
		return
	end
	if typeof(part) ~= "Instance" or not part:IsDescendantOf(folder) then
		return
	end
	local barrel = part
	while barrel.Parent ~= folder do
		barrel = barrel.Parent
	end
	local hp = barrel:GetAttribute("HP")
	local now = os.clock()
	if not hp or hp <= 0 or now - (lastHit[player] or 0) < HIT_GAP then
		return
	end
	lastHit[player] = now
	local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
	local pivot = barrel:GetPivot()
	local dir = root and (pivot.Position + pivot.UpVector * 1.865 - root.Position) * Vector3.new(1, 0, 1)
	dir = dir and dir.Magnitude > 0.05 and dir.Unit or pivot.LookVector
	hp -= HIT[viewModel] or OTHER_HIT
	barrel:SetAttribute("HP", math.max(hp, 0))
	if hp > 0 then
		fxNear(pivot.Position, "hit", barrel, dir, hp / HP)
		return
	end
	barrel:Destroy()
	fxNear(pivot.Position, "break", pivot, dir)
	for _, e in pickLoot() do
		local id = type(e.id) == "table" and e.id[math.random(#e.id)] or e.id
		api:Invoke("giveOrBag", player, id, math.random(e.min, e.max))
	end
	task.delay(RESPAWN, function()
		for _ = 1, 10 do
			if spawnBarrel() then
				return
			end
			task.wait(30)
		end
	end)
end)

Players.PlayerRemoving:Connect(function(player)
	lastHit[player] = nil
end)

for _ = 1, COUNT do
	spawnBarrel()
end
