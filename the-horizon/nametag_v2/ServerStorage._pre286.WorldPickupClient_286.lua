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

prompt.Triggered:Connect(function()
	if target and target.Parent then
		remote:FireServer(target)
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
			anchor.WorldPosition = bestPos
			prompt.Enabled = true
		else
			prompt.Enabled = false
		end
	end
end