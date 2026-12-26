local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")

local NODE_HEALTH = 100
local RESPAWN_TIME = 300
local REACH = 12
local HIT_GAP = 0.3
local HIDE = 0.1

local KINDS = {
	{ name = "stone boulder", item = "stone", amount = 12 },
	{ name = "metal boulder", item = "metal_ore", amount = 6 },
	{ name = "coal boulder", item = "coal", amount = 8 },
}
local TOOLS = {
	Fists = { damage = 3, yield = 0.25, kind = "fist" },
	PickaxeSwingAnim1 = { damage = 17, yield = 1, kind = "pick" },
	MetalPickaxeSwingAnim1 = { damage = 25, yield = 1.5, kind = "pick" },
	AxeChopAnim1 = { damage = 8, yield = 0.5, kind = "tool" },
	MetalAxeChopAnim1 = { damage = 10, yield = 0.5, kind = "tool" },
}
local OTHER = { damage = 5, yield = 0.4, kind = "tool" }
local SPARK = {
	hit = 0.9,
	damage = 1.5,
	yield = 1.5,
	turnMin = 20,
	turnMax = 55,
	upMin = 8,
	upMax = 42,
	apart = 1.2,
	lift = 0.06,
	floor = 0.5,
}
local STAGES = { { below = 66, scale = 0.87 }, { below = 33, scale = 0.74 } }

local function make(parent, class, name)
	local found = parent:FindFirstChild(name)
	if not found then
		found = Instance.new(class)
		found.Name = name
		found.Parent = parent
	end
	return found
end

local hitEvent = make(ServerStorage, "BindableEvent", "TreeHit")
local oreFx = make(ReplicatedStorage, "RemoteEvent", "OreFx")
local mined = make(ServerStorage, "Folder", "MinedBoulders")

local states = {}
local lastHit = {}
local rng = Random.new()

local function nodeOf(part)
	local template = workspace:FindFirstChild("Folder")
	local a = part.Parent
	while a and a ~= workspace do
		if a:IsA("Model") then
			local n = a.Name:lower()
			for index, kind in ipairs(KINDS) do
				if n:sub(1, #kind.name) == kind.name then
					if template and a:IsDescendantOf(template) then
						return nil
					end
					return a, index
				end
			end
		end
		a = a.Parent
	end
	return nil
end

local function flat(v)
	return Vector3.new(v.X, 0, v.Z)
end

local function placeSpark(node, s, head, avoid)
	local box, size = node:GetBoundingBox()
	local centre = box.Position
	local toward = flat(head.Position - centre)
	local base = toward.Magnitude > 0.05 and math.atan2(toward.Z, toward.X) or 0
	local reach = size.Magnitude
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Include
	params.FilterDescendantsInstances = { node }
	local found
	for try = 1, 14 do
		local yaw = base + math.rad(rng:NextNumber(SPARK.turnMin, SPARK.turnMax)) * (rng:NextNumber() < 0.5 and -1 or 1)
		local pitch = math.rad(rng:NextNumber(SPARK.upMin, SPARK.upMax))
		local dir = Vector3.new(math.cos(yaw) * math.cos(pitch), math.sin(pitch), math.sin(yaw) * math.cos(pitch))
		local hit = workspace:Raycast(centre + dir * reach, -dir * reach, params)
		if hit and hit.Position.Y > centre.Y - size.Y / 2 + SPARK.floor and (try > 9 or (hit.Position - avoid).Magnitude > SPARK.apart) then
			found = hit.Position + hit.Normal * SPARK.lift
			break
		end
	end
	if not found then
		local hit = workspace:Raycast(centre + Vector3.new(0, reach, 0), Vector3.new(0, -reach * 2, 0), params)
		found = hit and hit.Position + hit.Normal * SPARK.lift or nil
	end
	s.spark = found
	node:SetAttribute("SparkAt", found)
end

local function onSpark(s, head, position)
	local m = s.spark
	if not m then
		return false
	end
	if (position - m).Magnitude <= SPARK.hit then
		return true
	end
	local ray = position - head.Position
	if ray.Magnitude < 0.05 then
		return false
	end
	local along = (m - head.Position):Dot(ray.Unit)
	return along > 0 and along < ray.Magnitude + SPARK.hit and (head.Position + ray.Unit * along - m).Magnitude <= SPARK.hit * 0.6
end

local function shatter(node, s, index)
	s.broken = true
	s.spark = nil
	node:SetAttribute("SparkAt", nil)
	node:SetAttribute("OreHealth", 0)
	local box, size = node:GetBoundingBox()
	oreFx:FireAllClients("break", node, box.Position, size, index)
	local home = node.Parent
	task.delay(HIDE, function()
		if not node.Parent then
			states[node] = nil
			return
		end
		node.Parent = mined
		task.delay(RESPAWN_TIME, function()
			if node.Parent == mined and home and home.Parent then
				node:ScaleTo(s.scale)
				node:SetAttribute("OreHealth", nil)
				states[node] = nil
				node.Parent = home
			end
		end)
	end)
end

hitEvent.Event:Connect(function(player, part, position, normal, toolName)
	if typeof(player) ~= "Instance" or not player:IsA("Player") or player.Parent ~= Players then
		return
	end
	if typeof(part) ~= "Instance" or not part:IsA("BasePart") or not part:IsDescendantOf(workspace) then
		return
	end
	if typeof(position) ~= "Vector3" or typeof(normal) ~= "Vector3" or not (normal.Magnitude > 0.5) then
		return
	end
	local node, index = nodeOf(part)
	if not node then
		return
	end
	local s = states[node]
	if s and s.broken then
		return
	end
	local head = player.Character and player.Character:FindFirstChild("Head")
	if not head or (position - head.Position).Magnitude > REACH + 3 then
		return
	end
	local now = os.clock()
	if lastHit[player] and now - lastHit[player] < HIT_GAP then
		return
	end
	lastHit[player] = now
	if not s then
		s = { health = NODE_HEALTH, owed = 0, stage = 0, scale = node:GetScale() }
		states[node] = s
		CollectionService:AddTag(node, "OreNode")
	end

	local kind = KINDS[index]
	local tool = TOOLS[toolName] or OTHER
	local sparked = onSpark(s, head, position)
	local sparkAt = sparked and s.spark or nil
	s.streak = sparked and (s.streak or 0) + 1 or 0
	local dealt = math.min(tool.damage * (sparked and SPARK.damage or 1), s.health)
	s.owed += dealt / NODE_HEALTH * kind.amount * tool.yield * (sparked and SPARK.yield or 1)
	local amount = math.floor(s.owed + (dealt >= s.health and 0.5 or 0.001))
	if amount > 0 then
		s.owed -= amount
		local api = ServerStorage:FindFirstChild("InventoryApi")
		if api then
			task.spawn(function()
				pcall(function()
					api:Invoke("give", player, kind.item, amount)
				end)
			end)
		end
	end
	oreFx:FireAllClients("hit", player.UserId, node, position, normal.Unit, tool.kind, s.streak, sparkAt, index)
	s.health -= dealt
	if s.health <= 0 then
		shatter(node, s, index)
		return
	end
	node:SetAttribute("OreHealth", s.health)
	local stage = 0
	for i, step in ipairs(STAGES) do
		if s.health < step.below then
			stage = i
		end
	end
	if stage ~= s.stage then
		s.stage = stage
		node:ScaleTo(s.scale * STAGES[stage].scale)
		oreFx:FireAllClients("stage", node, index)
		placeSpark(node, s, head, position)
	elseif sparked or not s.spark then
		placeSpark(node, s, head, position)
	end
end)

Players.PlayerRemoving:Connect(function(player)
	lastHit[player] = nil
end)
