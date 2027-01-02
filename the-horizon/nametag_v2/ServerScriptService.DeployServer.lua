local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local CollectionService = game:GetService("CollectionService")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")

local Folder = ReplicatedStorage:WaitForChild("Deployables")
local Shared = require(Folder:WaitForChild("Shared"))
local Templates = Folder:WaitForChild("Templates")
local Remote = Folder:WaitForChild("Deploy")
local Building = ReplicatedStorage:WaitForChild("Building")
local Demolish = Building:WaitForChild("Demolish")
local Place = Building:WaitForChild("Place")
local Fx = Building:WaitForChild("Fx")

local FX_RANGE = 220
local HIT_RESET = 5
local OPEN_ANGLE = math.rad(95)
local SWING = TweenInfo.new(1.6, Enum.EasingStyle.Quad, Enum.EasingDirection.InOut)

local deployables = Workspace:FindFirstChild("Deployables")
if not deployables then
	deployables = Instance.new("Folder")
	deployables.Name = "Deployables"
	deployables.Parent = Workspace
end

local boxCache = {}
local lastPlace, lastHit = {}, {}

local function boxesFor(kind)
	if not boxCache[kind] then
		boxCache[kind] = Shared.boxes(Templates:WaitForChild(kind))
	end
	return boxCache[kind]
end

local function fxNear(kind, model, mat)
	local cf, size = model:GetBoundingBox()
	for _, plr in Players:GetPlayers() do
		local root = plr.Character and plr.Character:FindFirstChild("HumanoidRootPart")
		if root and (root.Position - cf.Position).Magnitude < FX_RANGE then
			Fx:FireClient(plr, kind, cf, size, mat, model:GetAttribute("Deployable"), model:GetPivot())
		end
	end
end

local function alive(player)
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if not humanoid or humanoid.Health <= 0 or not root then
		return nil
	end
	return character, root
end

local function finite(cf)
	for _, v in { cf:GetComponents() } do
		if v ~= v or v == math.huge or v == -math.huge then
			return false
		end
	end
	return true
end

local function deny(player, reason)
	Remote:FireClient(player, "Denied", reason)
end

local function furnitureAction(player, action, model)
	if typeof(model) ~= "Instance" or model.Parent ~= deployables then
		return
	end
	local d = Shared.Defs[model:GetAttribute("Deployable") or ""]
	local character, root = alive(player)
	if not d or not character or not character:FindFirstChild(Shared.HAMMER) then
		return
	end
	local now = os.clock()
	if now - (lastHit[player] or 0) < 0.25 then
		return
	end
	lastHit[player] = now
	local cf, size = model:GetBoundingBox()
	local l = cf:PointToObjectSpace(root.Position)
	local half = size / 2
	local nearest = Vector3.new(math.clamp(l.X, -half.X, half.X), math.clamp(l.Y, -half.Y, half.Y), math.clamp(l.Z, -half.Z, half.Z))
	if (l - nearest).Magnitude > Shared.REACH + 4 then
		Place:FireClient(player, "Denied", "Too far away")
		return
	end
	if model:GetAttribute("Caught") then
		Place:FireClient(player, "Denied", "Something is caught in it", d.item)
		return
	end
	local owner = model:GetAttribute("Owner")
	if owner and owner ~= player.UserId and action == "PickUp" then
		Place:FireClient(player, "Denied", "That isn't yours to pick up", d.item)
		return
	end
	if action == "PickUp" and ((model:GetAttribute("WaterCups") or 0) > 0 or (model:GetAttribute("Buckets") or 0) > 0) then
		Place:FireClient(player, "Denied", "Take the water out first", d.item)
		return
	end
	if action == "Break" then
		fxNear("demolish", model, d.mat)
		model:Destroy()
		return
	end
	if not d.item then
		return
	end
	local ServerStorage = game:GetService("ServerStorage")
	local stations = ServerStorage:FindFirstChild("StationApi")
	local okHolds, holds = false, nil
	if stations then
		okHolds, holds = pcall(function()
			return stations:Invoke("holds", model)
		end)
	end
	if not okHolds or holds ~= false then
		Place:FireClient(player, "Denied", "Take the items out first", d.item)
		return
	end
	local api = ServerStorage:FindFirstChild("InventoryApi")
	local ok, given = pcall(function()
		return api:Invoke("give", player, d.item, 1)
	end)
	if ok and given == true then
		local sounds = require(ReplicatedStorage:WaitForChild("WorldSound"))
		sounds.others(player, model:GetPivot().Position, "pick", 0.8, 0.85, 40)
		model:Destroy()
	else
		Place:FireClient(player, "Denied", "Inventory full", d.item)
	end
end

Remote.OnServerEvent:Connect(function(player, action, kind, cf)
	if player:GetAttribute("Sleeping") then
		return
	end
	if action == "Break" or action == "PickUp" then
		furnitureAction(player, action, kind)
		return
	end
	if action ~= "Place" or typeof(kind) ~= "string" or typeof(cf) ~= "CFrame" or not finite(cf) then
		return
	end
	local d = Shared.Defs[kind]
	local template = Templates:FindFirstChild(kind)
	if not d or not template then
		return
	end
	local now = os.clock()
	if now - (lastPlace[player] or 0) < 0.35 then
		return
	end
	lastPlace[player] = now
	local character, root = alive(player)
	local tool = character and character:FindFirstChildWhichIsA("Tool")
	local viaHammer = tool ~= nil and tool.Name == Shared.HAMMER and d.cost ~= nil
	if not tool or (tool:GetAttribute("Deployable") ~= kind and not viaHammer) then
		return
	end
	if (Vector3.new(cf.X, root.Position.Y, cf.Z) - root.Position).Magnitude > Shared.REACH + 6 then
		deny(player, "Too far away")
		return
	end
	local fit, why, wall, raft = Shared.fit(kind, cf.Position, Shared.yawOf(cf))
	if not fit then
		deny(player, why)
		return
	end
	local reason = Shared.blocked(kind, fit, boxesFor(kind), wall and { wall } or nil)
	if reason then
		deny(player, reason)
		return
	end
	if viaHammer then
		local api = game:GetService("ServerStorage"):FindFirstChild("InventoryApi")
		local ok, paid = pcall(function()
			return api:Invoke("take", player, d.cost[1], d.cost[2])
		end)
		if not (ok and paid == true) then
			deny(player, d.cost[1] == "stone" and "Not enough Stone" or "Not enough Planks")
			return
		end
	end
	if not viaHammer and d.item then
		local api = game:GetService("ServerStorage"):FindFirstChild("InventoryApi")
		local ok, paid = pcall(function()
			return api:Invoke("take", player, d.item, 1)
		end)
		if not (ok and paid == true) then
			deny(player, "You don't have one to place")
			return
		end
	end
	local model = template:Clone()
	model:PivotTo(fit)
	model:SetAttribute("Owner", player.UserId)
	model:SetAttribute("Deployable", kind)
	model:SetAttribute("PlacedAt", Workspace:GetServerTimeNow())
	if raft then
		model:SetAttribute("Raft", raft:GetAttribute("RaftId"))
	end
	model.Parent = deployables
	if kind == "Bed" or kind == "SleepingMat" then
		for _, other in ipairs(deployables:GetChildren()) do
			if other ~= model and other:GetAttribute("RespawnFor") == player.UserId then
				other:SetAttribute("RespawnFor", nil)
			end
		end
		model:SetAttribute("RespawnFor", player.UserId)
	end
	Remote:FireClient(player, "Placed", kind)
	fxNear("place", model, d.mat)
end)

Demolish.OnServerEvent:Connect(function(player, model)
	if typeof(model) ~= "Instance" or model.Parent ~= deployables or player:GetAttribute("Sleeping") then
		return
	end
	local d = Shared.Defs[model:GetAttribute("Deployable") or ""]
	local character, root = alive(player)
	if not d or not character or not character:FindFirstChild(Shared.HAMMER) then
		return
	end
	local now = os.clock()
	if now - (lastHit[player] or 0) < 0.25 then
		return
	end
	lastHit[player] = now
	local cf, size = model:GetBoundingBox()
	local l = cf:PointToObjectSpace(root.Position)
	local half = size / 2
	local nearest = Vector3.new(math.clamp(l.X, -half.X, half.X), math.clamp(l.Y, -half.Y, half.Y), math.clamp(l.Z, -half.Z, half.Z))
	if (l - nearest).Magnitude > Shared.REACH + 4 then
		Place:FireClient(player, "Denied", "Too far away")
		return
	end
	local hits = 0
	if now - (model:GetAttribute("HitAt") or 0) < HIT_RESET then
		hits = model:GetAttribute("Hits") or 0
	end
	hits += 1
	model:SetAttribute("Hits", hits)
	model:SetAttribute("HitAt", now)
	if hits < d.hits then
		fxNear("hit", model, d.mat)
		return
	end
	fxNear("demolish", model, d.mat)
	model:Destroy()
end)

local function wireGate(gate)
	if not gate:IsDescendantOf(Workspace) then
		return
	end
	local pp = gate:FindFirstChild("PromptPart")
	local prompt = pp and pp:FindFirstChildWhichIsA("ProximityPrompt")
	if not prompt or prompt:GetAttribute("Wired") then
		return
	end
	prompt:SetAttribute("Wired", true)
	local leaves = {}
	for name, sign in { LeafL = 1, LeafR = -1 } do
		local leaf = gate:FindFirstChild(name)
		local hinge = leaf and leaf:FindFirstChild("Hinge")
		if hinge then
			table.insert(leaves, { hinge = hinge, sign = sign })
		end
	end
	local busy = false
	prompt.Triggered:Connect(function()
		if busy then
			return
		end
		busy = true
		local open = not gate:GetAttribute("Open")
		gate:SetAttribute("Open", open)
		prompt.ActionText = open and "Close" or "Open"
		local last
		for _, l in leaves do
			if open then
				l.closed = l.hinge.CFrame
			end
			local goal = open and l.closed * CFrame.Angles(0, l.sign * OPEN_ANGLE, 0) or l.closed
			if goal then
				last = TweenService:Create(l.hinge, SWING, { CFrame = goal })
				last:Play()
			end
		end
		if last then
			last.Completed:Wait()
		end
		busy = false
	end)
end

local function wireStand(model)
	if model:GetAttribute("Deployable") ~= "ArmorStand" or model:GetAttribute("Raft") then
		return
	end
	local torso = model:FindFirstChild("Torso")
	if not torso or torso:FindFirstChildWhichIsA("ProximityPrompt") then
		return
	end
	local poses = Shared.ArmorPoses
	local armor = Instance.new("ProximityPrompt")
	armor.Name = "ArmorPrompt"
	armor.ActionText = "Take All"
	armor.HoldDuration = 0
	armor.MaxActivationDistance = 0
	armor.RequiresLineOfSight = false
	armor.Parent = torso
	local prompt = Instance.new("ProximityPrompt")
	prompt.Name = "PosePrompt"
	prompt.ActionText = "Change Pose"
	prompt.KeyboardKeyCode = Enum.KeyCode.F
	prompt.GamepadKeyCode = Enum.KeyCode.ButtonY
	prompt.HoldDuration = 0
	prompt.MaxActivationDistance = 8
	prompt.RequiresLineOfSight = false
	local function show()
		local i = model:GetAttribute("Pose") or 1
		prompt:SetAttribute("Sub", poses[i][1] .. " (" .. i .. "/" .. #poses .. ")")
		prompt.ObjectText = poses[i][1]
	end
	show()
	local last = 0
	prompt.Triggered:Connect(function(player)
		local now = os.clock()
		if now - last < 0.3 or not alive(player) then
			return
		end
		last = now
		model:SetAttribute("Pose", (model:GetAttribute("Pose") or 1) % #poses + 1)
		show()
	end)
	prompt.Parent = torso
end
for _, model in deployables:GetChildren() do
	task.spawn(wireStand, model)
end
deployables.ChildAdded:Connect(function(model)
	task.defer(wireStand, model)
end)

for _, gate in CollectionService:GetTagged("HighGate") do
	task.spawn(wireGate, gate)
end
CollectionService:GetInstanceAddedSignal("HighGate"):Connect(function(gate)
	task.defer(wireGate, gate)
end)

Players.PlayerRemoving:Connect(function(player)
	lastPlace[player], lastHit[player] = nil, nil
end)

local lostAt, recheckQueued = {}, false
local function recheckSupport()
	recheckQueued = false
	local spots = lostAt
	lostAt = {}
	for _, model in deployables:GetChildren() do
		local kind = model:GetAttribute("Deployable") or ""
		local d = Shared.Defs[kind]
		if d and (d.wall or d.floor) and model:IsA("Model") and model:GetAttribute("Raft") == nil then
			local pivot = model:GetPivot()
			for _, p in spots do
				if (p - pivot.Position).Magnitude < 40 then
					local fit = Shared.fit(kind, pivot.Position, Shared.yawOf(pivot))
					if not fit or (fit.Position - pivot.Position).Magnitude > 0.5 then
						fxNear("demolish", model, d.mat)
						model:Destroy()
					end
					break
				end
			end
		end
	end
end

task.spawn(function()
	Workspace:WaitForChild("Buildings").ChildRemoved:Connect(function(piece)
		if piece:IsA("PVInstance") then
			table.insert(lostAt, piece:GetPivot().Position)
			if not recheckQueued then
				recheckQueued = true
				task.delay(0.6, recheckSupport)
			end
		end
	end)
end)
