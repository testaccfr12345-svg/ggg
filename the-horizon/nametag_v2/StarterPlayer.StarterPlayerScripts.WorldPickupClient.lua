local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local TAG = "WorldPickup"
local CELL = 16
local REACH = 8
local CHECK = 0.1

local ITEMS = require(ReplicatedStorage:WaitForChild("Inventory"):WaitForChild("Items")).ITEMS
local remote = ReplicatedStorage:WaitForChild("WorldPickup")
local player = Players.LocalPlayer

local cells = {}
local where = {}
local skip = {}
local target = nil

local function posOf(inst)
	if inst:IsA("Model") then
		return inst:GetPivot().Position
	end
	return inst.Position
end

local function add(inst)
	if where[inst] or not (inst:IsA("Model") or inst:IsA("BasePart")) then
		return
	end
	local p = posOf(inst)
	local k = math.floor(p.X / CELL) .. "," .. math.floor(p.Z / CELL)
	cells[k] = cells[k] or {}
	cells[k][inst] = p
	where[inst] = k
end

local function remove(inst)
	local k = where[inst]
	if k then
		where[inst] = nil
		skip[inst] = nil
		cells[k][inst] = nil
		if next(cells[k]) == nil then
			cells[k] = nil
		end
	end
end

for _, inst in ipairs(CollectionService:GetTagged(TAG)) do
	add(inst)
end
CollectionService:GetInstanceAddedSignal(TAG):Connect(add)
CollectionService:GetInstanceRemovedSignal(TAG):Connect(remove)

local anchor = Instance.new("Attachment")
anchor.Name = "WorldPickupPoint"
local prompt = Instance.new("ProximityPrompt")
prompt.ActionText = "Pick up"
prompt.HoldDuration = 0
prompt.MaxActivationDistance = REACH + 4
prompt.RequiresLineOfSight = false
prompt.Enabled = false
prompt.Parent = anchor
anchor.Parent = workspace.Terrain

-- (UPDATE 286) the item line for a pick-up is shown now (HorizonItemFeed), if there is room for it
local function feedPredict(id, n)
	local feed = player.PlayerGui:FindFirstChild("HorizonItemFeed")
	local e = feed and feed:FindFirstChild("ItemFeedPredict")
	if e then
		e:Fire(id, n)
	end
end

prompt.Triggered:Connect(function()
	if target and target.Parent then
		remote:FireServer(target)
		local id, n = target:GetAttribute("Item"), math.max(1, math.floor(target:GetAttribute("Amount") or 1))
		if type(id) == "string" and shared.InvRoom and not shared.InvRoom(id, n) then
			return -- (full: the server says so; nothing taken)
		end
		if type(id) == "string" then
			feedPredict(id, n)
		end
		local taken = target
		local parts = taken:IsA("BasePart") and { taken } or {}
		for _, d in ipairs(taken:GetDescendants()) do
			if d:IsA("BasePart") then
				table.insert(parts, d)
			end
		end
		for _, p in ipairs(parts) do
			p.LocalTransparencyModifier = 1
		end
		task.delay(2, function()
			for _, p in ipairs(parts) do
				p.LocalTransparencyModifier = 0
			end
		end)
		skip[target] = os.clock() + 2
		target = nil
		prompt.Enabled = false
	end
end)

-- (UPDATE 286) the other things picked up with E - arrows / spears lying or stuck in something, wild plants, crops:
-- gone from this screen at once (the item line too, where it's known), back after 2.5 s if the server didn't take it
local PICK_TEXT = { ["Pick up"] = true, Collect = true, Harvest = true }
local WILD_YIELD = 2 -- (FarmServer)
local function partsOf(inst, into)
	if inst:IsA("BasePart") then
		table.insert(into, inst)
	end
	for _, d in ipairs(inst:GetDescendants()) do
		if d:IsA("BasePart") then
			table.insert(into, d)
		end
	end
	return into
end
game:GetService("ProximityPromptService").PromptTriggered:Connect(function(pp, who)
	local holder = pp.Parent
	if who ~= player or pp == prompt or not PICK_TEXT[pp.ActionText] or not (holder and holder:IsA("BasePart")) then
		return
	end
	local parts, feed = {}, {}
	local model = holder:FindFirstAncestorWhichIsA("Model")
	if pp.ActionText == "Collect" and model and model:GetAttribute("WildCrop") then
		local crop = model:GetAttribute("WildCrop")
		local farming = ReplicatedStorage:FindFirstChild("Farming")
		local ok, F = pcall(require, farming and farming:FindFirstChild("Shared"))
		local d = ok and type(F) == "table" and F.CROPS and F.CROPS[crop]
		if d then
			feed = { { d.seed, 1 }, { crop, WILD_YIELD } }
		end
		partsOf(model, parts)
	elseif holder.Name == "Anchor" then
		-- (a crop plot's plant: the plant standing at that spot)
		for _, m in ipairs(holder.Parent:GetChildren()) do
			if m:IsA("Model") and ((m:GetPivot().Position - holder.Position) * Vector3.new(1, 0, 1)).Magnitude < 1.5 then
				partsOf(m, parts)
			end
		end
	else
		-- (an arrow / a spear: the part, or the spear model it's in)
		partsOf(holder.Parent:IsA("Model") and holder.Parent or holder, parts)
		if pp.ObjectText == "Arrow" then
			feed = { { "stone_arrows", 1 } }
		end
	end
	for _, f in ipairs(feed) do
		if shared.InvRoom and not shared.InvRoom(f[1], f[2]) then
			return
		end
	end
	for _, p in ipairs(parts) do
		p.LocalTransparencyModifier = 1
	end
	pp.Enabled = false
	for _, f in ipairs(feed) do
		feedPredict(f[1], f[2])
	end
	task.delay(2.5, function()
		for _, p in ipairs(parts) do
			p.LocalTransparencyModifier = 0
		end
		if pp.Parent then
			pp.Enabled = true
		end
	end)
end)

while true do
	task.wait(CHECK)
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	local best, bestPos, bestD = nil, nil, REACH
	if root then
		local rp = root.Position
		local now = os.clock()
		local cx, cz = math.floor(rp.X / CELL), math.floor(rp.Z / CELL)
		for x = cx - 1, cx + 1 do
			for z = cz - 1, cz + 1 do
				local list = cells[x .. "," .. z]
				if list then
					for inst, p in pairs(list) do
						local d = (p - rp).Magnitude
						if d <= bestD and not (skip[inst] and skip[inst] > now) then
							best, bestPos, bestD = inst, p, d
						end
					end
				end
			end
		end
	end
	if best ~= target then
		target = best
		if best then
			local item = ITEMS[best:GetAttribute("Item") or ""]
			prompt.ObjectText = item and item.Name or ""
			prompt.ActionText = best:GetAttribute("PickText") or "Pick up"
			anchor.WorldPosition = bestPos
			prompt.Enabled = true
		else
			prompt.Enabled = false
		end
	end
end