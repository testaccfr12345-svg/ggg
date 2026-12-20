local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Lighting = game:GetService("Lighting")
local Workspace = game:GetService("Workspace")

local SleepPose = require(ReplicatedStorage:WaitForChild("SleepPose"))

local remote = ReplicatedStorage:FindFirstChild("Sleep")
if not remote then
	remote = Instance.new("RemoteEvent")
	remote.Name = "Sleep"
	remote.Parent = ReplicatedStorage
end

local RANGE = 14
local WALK_MAX = 2.5
local FAR = 7
local ALL_ASLEEP = 3
local SHORT_WAKE = 0.4
local RESPAWN_UP = 4.7
local MORNING = 7
local HOURS = 10

local sleepers = {}
local beds = {}
local lastAsk = {}
local skipping = false

local function now()
	return Workspace:GetServerTimeNow()
end

local function count()
	local n = 0
	for _, s in pairs(sleepers) do
		if s.phase ~= "wake" and s.phase ~= "up" then
			n += 1
		end
	end
	Workspace:SetAttribute("Sleepers", n)
	Workspace:SetAttribute("SleepNeed", #Players:GetPlayers())
end

local function setPhase(s, phase, hold)
	s.phase = phase
	s.at = now()
	if s.character.Parent then
		s.character:SetAttribute("SleepAt", s.at)
		s.character:SetAttribute("SleepHold", hold)
		s.character:SetAttribute("SleepPhase", phase)
	end
end

local function release(player, stand)
	local s = sleepers[player]
	if not s then
		return
	end
	sleepers[player] = nil
	for _, c in ipairs(s.conns) do
		c:Disconnect()
	end
	if s.bed:GetAttribute("Sleeper") == player.UserId then
		s.bed:SetAttribute("Sleeper", nil)
	end
	if s.prompt.Parent then
		s.prompt.Enabled = true
	end
	if s.anchored and s.root.Parent then
		if stand and s.bed:IsDescendantOf(Workspace) then
			s.root.CFrame = s.bed:GetPivot() * SleepPose.key(s.side, "stand", s.kind).cf
		end
		s.root.Anchored = false
	end
	if s.character.Parent then
		for _, name in ipairs({ "SleepPhase", "SleepAt", "SleepHold", "SleepSide", "SleepFrom", "Sleeping", "SleepRespawn" }) do
			s.character:SetAttribute(name, nil)
		end
		local link = s.character:FindFirstChild("SleepBed")
		if link then
			link:Destroy()
		end
	end
	if player.Parent then
		player:SetAttribute("Sleeping", nil)
	end
	count()
end

local function wake(player, hold)
	local s = sleepers[player]
	if not s then
		return
	end
	if s.phase == "down" then
		s.leave = true
		return
	end
	if s.phase ~= "lie" then
		return
	end
	setPhase(s, "wake", hold)
	count()
	local sounds = require(ReplicatedStorage:WaitForChild("WorldSound"))
	task.delay(hold, function()
		if s.root.Parent then
			sounds.play(s.root, sounds.IDS.bed, 0.6, 1.1, 35)
		end
	end)
	local at = s.at
	task.delay(hold, function()
		if sleepers[player] ~= s or s.at ~= at then
			return
		end
		setPhase(s, "up")
		task.delay(SleepPose.UP, function()
			if sleepers[player] == s and s.phase == "up" then
				release(player, true)
			end
		end)
	end)
end

local function lieDown(player)
	local s = sleepers[player]
	if not s or s.phase ~= "walk" then
		return
	end
	local humanoid = s.character:FindFirstChildOfClass("Humanoid")
	if not s.root.Parent or not humanoid or humanoid.Health <= 0 or not s.bed:IsDescendantOf(Workspace) then
		release(player)
		return
	end
	local pivot = s.bed:GetPivot()
	local rel = pivot:ToObjectSpace(s.root.CFrame)
	if (rel.Position - SleepPose.key(s.side, "stand", s.kind).cf.Position).Magnitude > FAR then
		release(player)
		return
	end
	local _, yaw = rel:ToOrientation()
	s.character:SetAttribute("SleepFrom", CFrame.new(rel.Position) * CFrame.fromOrientation(0, yaw, 0))
	s.anchored = true
	s.root.Anchored = true
	s.root.CFrame = pivot * SleepPose.key(s.side, "back", s.kind).cf
	s.pivot = pivot
	setPhase(s, "down")
	local sounds = require(ReplicatedStorage:WaitForChild("WorldSound"))
	sounds.play(s.root, sounds.IDS.bed, 0.7, 1, 35)
	local at = s.at
	task.delay(SleepPose.DOWN, function()
		if sleepers[player] ~= s or s.at ~= at then
			return
		end
		setPhase(s, "lie")
		s.lyingAt = os.clock()
		count()
		if s.leave then
			wake(player, SHORT_WAKE)
		end
	end)
end

local function startSleep(player, model, prompt)
	if sleepers[player] or skipping or model:GetAttribute("Sleeper") or not model:IsDescendantOf(Workspace) then
		return
	end
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if not humanoid or not root or humanoid.Health <= 0 or humanoid.Sit or root.Anchored or character:GetAttribute("Ragdolled") then
		return
	end
	if humanoid:GetState() == Enum.HumanoidStateType.Swimming then
		return
	end
	local rel = model:GetPivot():PointToObjectSpace(root.Position)
	if rel.Magnitude > RANGE then
		return
	end
	local side = rel.X < 0 and -1 or 1
	model:SetAttribute("Sleeper", player.UserId)
	if model:GetAttribute("Owner") == player.UserId and model.Parent then
		for _, other in ipairs(model.Parent:GetChildren()) do
			if other ~= model and other:GetAttribute("RespawnFor") == player.UserId then
				other:SetAttribute("RespawnFor", nil)
			end
		end
		model:SetAttribute("RespawnFor", player.UserId)
	end
	prompt.Enabled = false
	humanoid:UnequipTools()
	local s = { bed = model, prompt = prompt, side = side, kind = SleepPose.kind(model), character = character, root = root, conns = {}, health = humanoid.Health }
	sleepers[player] = s
	local link = Instance.new("ObjectValue")
	link.Name = "SleepBed"
	link.Value = model
	link.Parent = character
	character:SetAttribute("SleepSide", side)
	character:SetAttribute("Sleeping", true)
	player:SetAttribute("Sleeping", true)
	table.insert(s.conns, humanoid.HealthChanged:Connect(function(health)
		if health <= 0 then
			release(player)
		elseif health < s.health - 0.5 then
			wake(player, SHORT_WAKE)
		end
		s.health = health
	end))
	table.insert(s.conns, character.AncestryChanged:Connect(function()
		if not character:IsDescendantOf(Workspace) then
			release(player)
		end
	end))
	table.insert(s.conns, model.AncestryChanged:Connect(function()
		if not model:IsDescendantOf(Workspace) then
			release(player)
		end
	end))
	setPhase(s, "walk")
	count()
	local at = s.at
	task.delay(WALK_MAX, function()
		if sleepers[player] == s and s.at == at then
			lieDown(player)
		end
	end)
end

local function skip()
	skipping = true
	local from = Lighting.ClockTime
	local to = (from >= 18 or from < 6) and MORNING or (from + HOURS) % 24
	local span = (to - from) % 24
	Workspace:SetAttribute("SleepSkip", now())
	local started = os.clock()
	while true do
		local k = math.min(1, (os.clock() - started) / SleepPose.SKIP)
		Lighting.ClockTime = (from + span * k * k * (3 - 2 * k)) % 24
		if k >= 1 then
			break
		end
		RunService.Heartbeat:Wait()
	end
	Workspace:SetAttribute("SleepSkip", nil)
	for player, s in pairs(sleepers) do
		if s.phase == "lie" then
			wake(player, SleepPose.WAKE)
		end
	end
	skipping = false
end

local function setupBed(model)
	local kind = model:IsA("Model") and model:GetAttribute("Deployable")
	if (kind ~= "Bed" and kind ~= "SleepingMat") or beds[model] then
		return
	end
	local part = model:FindFirstChild(kind == "Bed" and "mattress" or "sleeping mat", true)
	if part and part:IsA("Model") then
		part = part:FindFirstChildWhichIsA("BasePart", true)
	end
	if not (part and part:IsA("BasePart")) then
		part = model.PrimaryPart or model:FindFirstChildWhichIsA("BasePart", true)
	end
	if not part then
		return
	end
	local prompt = Instance.new("ProximityPrompt")
	prompt.Name = "SleepPrompt"
	prompt.ActionText = "Sleep"
	prompt.ObjectText = kind == "Bed" and "Bed" or "Sleeping Mat"
	prompt.HoldDuration = 0
	prompt.MaxActivationDistance = 8
	prompt.RequiresLineOfSight = false
	prompt.Parent = part
	beds[model] = prompt
	prompt.Triggered:Connect(function(player)
		startSleep(player, model, prompt)
	end)
	model.Destroying:Connect(function()
		beds[model] = nil
	end)
end

local deployables = Workspace:WaitForChild("Deployables")
local function watch(model)
	task.defer(function()
		if model.Parent then
			setupBed(model)
		end
	end)
end
for _, model in ipairs(deployables:GetChildren()) do
	watch(model)
end
deployables.ChildAdded:Connect(watch)

local respawnHook = Instance.new("BindableEvent")
respawnHook.Name = "SleepRespawn"
respawnHook.Parent = game:GetService("ServerStorage")
respawnHook.Event:Connect(function(player, model, elapsed)
	local prompt = beds[model]
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if sleepers[player] or not prompt or not humanoid or not root or humanoid.Health <= 0 or model:GetAttribute("Sleeper") or not model:IsDescendantOf(Workspace) then
		return
	end
	model:SetAttribute("Sleeper", player.UserId)
	prompt.Enabled = false
	local s = { bed = model, prompt = prompt, side = 1, kind = SleepPose.kind(model), character = character, root = root, conns = {}, health = humanoid.Health }
	sleepers[player] = s
	local link = Instance.new("ObjectValue")
	link.Name = "SleepBed"
	link.Value = model
	link.Parent = character
	character:SetAttribute("SleepSide", 1)
	character:SetAttribute("SleepRespawn", true)
	character:SetAttribute("Sleeping", true)
	player:SetAttribute("Sleeping", true)
	table.insert(s.conns, humanoid.HealthChanged:Connect(function(health)
		if health <= 0 then
			release(player)
		end
	end))
	table.insert(s.conns, character.AncestryChanged:Connect(function()
		if not character:IsDescendantOf(Workspace) then
			release(player)
		end
	end))
	table.insert(s.conns, model.AncestryChanged:Connect(function()
		if not model:IsDescendantOf(Workspace) then
			release(player)
		end
	end))
	s.anchored = true
	root.Anchored = true
	s.pivot = model:GetPivot()
	root.CFrame = s.pivot * SleepPose.key(1, "back", s.kind).cf
	s.phase = "lie"
	wake(player, math.max(SleepPose.WAKE, RESPAWN_UP - (tonumber(elapsed) or 0)))
end)

remote.OnServerEvent:Connect(function(player, verb)
	local t = os.clock()
	if t - (lastAsk[player] or 0) < 0.25 then
		return
	end
	lastAsk[player] = t
	local s = sleepers[player]
	if not s then
		return
	end
	if verb == "settle" and s.phase == "walk" then
		lieDown(player)
	elseif verb == "leave" then
		if s.phase == "walk" then
			release(player)
		elseif not skipping and (s.phase == "lie" or s.phase == "down") then
			wake(player, SHORT_WAKE)
		end
	end
end)

Players.PlayerAdded:Connect(count)
Players.PlayerRemoving:Connect(function(player)
	release(player)
	lastAsk[player] = nil
	task.defer(count)
end)
count()

RunService.Heartbeat:Connect(function()
	for _, s in pairs(sleepers) do
		if s.anchored and s.pivot and s.root.Parent and s.bed.Parent then
			local pivot = s.bed:GetPivot()
			if (pivot.Position - s.pivot.Position).Magnitude > 0.05 or pivot.LookVector:Dot(s.pivot.LookVector) < 0.9999 then
				s.pivot = pivot
				s.root.CFrame = pivot * SleepPose.key(s.side, "back", s.kind).cf
			end
		end
	end
end)

while true do
	task.wait(0.25)
	if not skipping then
		local total = #Players:GetPlayers()
		local ready = 0
		for _, s in pairs(sleepers) do
			if s.phase == "lie" and not s.leave and os.clock() - s.lyingAt >= ALL_ASLEEP then
				ready += 1
			end
		end
		if total > 0 and ready >= total then
			skip()
		end
	end
end