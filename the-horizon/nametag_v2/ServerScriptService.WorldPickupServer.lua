local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")

local TAG = "WorldPickup"
local RANGE = 12
local RESPAWN = 300

local ITEMS = require(ReplicatedStorage:WaitForChild("Inventory"):WaitForChild("Items")).ITEMS
local InvApi = ServerStorage:WaitForChild("InventoryApi")

local remote = Instance.new("RemoteEvent")
remote.Name = "WorldPickup"
remote.Parent = ReplicatedStorage

local last = {}
local reachAt = {}

local function posOf(inst)
	if inst:IsA("Model") then
		return inst:GetPivot().Position
	end
	return inst.Position
end

local function roll(inst)
	local lo, hi = inst:GetAttribute("AmountMin"), inst:GetAttribute("AmountMax")
	if type(lo) == "number" and type(hi) == "number" and hi >= lo then
		inst:SetAttribute("Amount", math.random(math.floor(lo), math.floor(hi)))
	end
end

local function prepare(inst)
	roll(inst)
	if inst:IsA("Model") then
		inst.ModelStreamingMode = Enum.ModelStreamingMode.Atomic
	end
	local parts = inst:IsA("BasePart") and { inst } or {}
	for _, d in ipairs(inst:GetDescendants()) do
		if d:IsA("BasePart") then
			table.insert(parts, d)
		end
	end
	for _, p in ipairs(parts) do
		p.Anchored = true
		p.CanCollide = false
		p.CanTouch = false
	end
end

for _, inst in ipairs(CollectionService:GetTagged(TAG)) do
	prepare(inst)
end
CollectionService:GetInstanceAddedSignal(TAG):Connect(prepare)

remote.OnServerEvent:Connect(function(player, inst, kind)
	if inst == "reach" then
		local now = os.clock()
		if now - (reachAt[player] or 0) >= 0.4 then
			reachAt[player] = now
			for _, other in ipairs(Players:GetPlayers()) do
				if other ~= player then
					remote:FireClient(other, player, (kind == 2 or kind == 3 or kind == 4) and kind or 1)
				end
			end
		end
		return
	end
	if typeof(inst) ~= "Instance" or not CollectionService:HasTag(inst, TAG) or not inst:IsDescendantOf(workspace) then
		return
	end
	local now = os.clock()
	if now - (last[player] or 0) < 0.2 then
		return
	end
	last[player] = now
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if not root or not humanoid or humanoid.Health <= 0 or (root.Position - posOf(inst)).Magnitude > RANGE then
		return
	end
	local id = inst:GetAttribute("Item")
	local n = inst:GetAttribute("Amount") or 1
	if type(id) ~= "string" or not ITEMS[id] or type(n) ~= "number" then
		return
	end
	local home = inst.Parent
	inst.Parent = nil
	if not InvApi:Invoke("give", player, id, math.max(1, math.floor(n))) then
		inst.Parent = home
		return
	end
	task.delay(RESPAWN, function()
		if home:IsDescendantOf(workspace) then
			roll(inst)
			inst.Parent = home
		end
	end)
end)

Players.PlayerRemoving:Connect(function(player)
	last[player] = nil
	reachAt[player] = nil
end)