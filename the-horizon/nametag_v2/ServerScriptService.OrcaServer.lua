-- OrcaServer: ONE server script for every orca (CollectionService tag "Orca"). For each orca it makes the "Strike"
-- RemoteEvent (an angry orca's bite / ram / tail strike landing on a player is reported by that player's own client; the
-- server checks it and does the damage) and the "Hit" BindableEvent (weapons fire it when a player hits an orca: its
-- whole pod gets angry at that player). It also makes ReplicatedStorage.OrcaTestAnger for the U test key.
-- Put it in ServerScriptService.
-- WIRING LATER: weapons call orcaModel.Hit:Fire(player) when a player hits an orca.
local Players = game:GetService("Players")
-- (the shield - 2026-11-27: an attack it meets doesn't land - ShieldBlock; the client sends the attack's way)
local ShieldModule = game:GetService("ServerStorage"):WaitForChild("ShieldBlock", 10)
local Shield = ShieldModule and require(ShieldModule) or { blocked = function() return false end }
local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

-- TEST: the U key turns the orcas' anger at yourself on / off (set false - here and in OrcaBrain - once weapons work)
local TEST_U_KEY = false -- (off 2026-11-29: weapons hit orcas now)
-- what each strike does; at most one strike per STRIKE_COOLDOWN s per player per orca, and only from an orca angry at
-- that player, within RANGE studs of where it was put
local DAMAGE = { bite = 60, ram = 45, tail = 50 }
local STRIKE_COOLDOWN = 0.9
local RANGE = 400
-- a weapon hit: the pod (the orcas within POD_RANGE of this one) stays angry at that player ANGER_TIME s after the last
-- hit; the U key: angry until it's pressed again
local POD_RANGE = 300
local ANGER_TIME = 75
local FOREVER = 1e9

local homes = {}

local function angryKey(player)
	return "Angry_" .. player.UserId
end
local function isAngry(model, player)
	local v = model:GetAttribute(angryKey(player))
	return typeof(v) == "number" and v > workspace:GetServerTimeNow()
end
-- the anger of the orcas near a spot (all of them if no spot) at a player: until a time (nil = calm)
local function setAnger(player, untilT, near)
	for _, m in ipairs(CollectionService:GetTagged("Orca")) do
		local h = homes[m]
		if not near or (h and (h - near).Magnitude <= POD_RANGE) then
			if untilT == nil then
				m:SetAttribute(angryKey(player), nil)
			else
				local old = m:GetAttribute(angryKey(player))
				m:SetAttribute(angryKey(player), math.max(typeof(old) == "number" and old or 0, untilT))
			end
		end
	end
end

local function setup(model)
	if not model:IsA("Model") or model:FindFirstChild("Strike") then
		return
	end
	local body = model:FindFirstChildWhichIsA("MeshPart")
	while not body and model.Parent do
		task.wait(0.5)
		body = model:FindFirstChildWhichIsA("MeshPart")
	end
	if not body then
		return
	end
	local home = body.Position
	homes[model] = home
	local strike = Instance.new("RemoteEvent")
	strike.Name = "Strike"
	strike.Parent = model
	local hit = Instance.new("BindableEvent")
	hit.Name = "Hit"
	hit.Parent = model
	local lastStrike = {}

	-- (one report per player at most every 0.2 s: a blocked one tells every screen - spamming it flooded them, 2026-11-29)
	local lastReport = setmetatable({}, { __mode = "k" })
	strike.OnServerEvent:Connect(function(player, kind, dir, way)
		if lastReport[player] and os.clock() - lastReport[player] < 0.2 then
			return
		end
		lastReport[player] = os.clock()
		if (model:GetAttribute("Health") or 1) <= 0 or model:GetAttribute("Dying") then return end -- (dead: hurts nobody - its last bite can arrive just after the kill)
		local damage = DAMAGE[kind]
		if not damage or not isAngry(model, player) then
			return
		end
		-- (a client can only report a strike on its own character, alive, near the orca's water)
		local character = player.Character
		local humanoid = character and character:FindFirstChildOfClass("Humanoid")
		local root = character and character:FindFirstChild("HumanoidRootPart")
		if not humanoid or not root or humanoid.Health <= 0 then
			return
		end
		if Vector3.new(root.Position.X - home.X, 0, root.Position.Z - home.Z).Magnitude > RANGE then
			return
		end
		local now = os.clock()
		if lastStrike[player] and now - lastStrike[player] < STRIKE_COOLDOWN then
			return
		end
		if Shield.blocked(character, dir, model) then
			lastStrike[player] = now
			return -- (the shield took it)
		end
		lastStrike[player] = now
		humanoid:TakeDamage(damage)
	end)

	hit.Event:Connect(function(player)
		if typeof(player) ~= "Instance" or not player:IsA("Player") or player.Parent ~= Players then
			return
		end
		setAnger(player, workspace:GetServerTimeNow() + ANGER_TIME, home)
	end)

	Players.PlayerRemoving:Connect(function(player)
		lastStrike[player] = nil
	end)
	if model:GetAttribute("TestAggro") == nil then
		model:SetAttribute("TestAggro", false)
	end
end

for _, m in ipairs(CollectionService:GetTagged("Orca")) do
	task.spawn(setup, m)
end
CollectionService:GetInstanceAddedSignal("Orca"):Connect(function(m)
	task.spawn(setup, m)
end)
Players.PlayerRemoving:Connect(function(player)
	setAnger(player, nil)
end)

-- TEST: the U key (OrcaBrain fires this): every orca's anger at that player on / off; the answer tells their screen
if TEST_U_KEY then
	local remote = ReplicatedStorage:FindFirstChild("OrcaTestAnger")
	if not remote then
		remote = Instance.new("RemoteEvent")
		remote.Name = "OrcaTestAnger"
		remote.Parent = ReplicatedStorage
	end
	local lastPress = {}
	remote.OnServerEvent:Connect(function(player)
		local now = os.clock()
		if lastPress[player] and now - lastPress[player] < 0.5 then
			return
		end
		lastPress[player] = now
		local on = false
		for _, m in ipairs(CollectionService:GetTagged("Orca")) do
			if isAngry(m, player) then
				on = true
				break
			end
		end
		if on then
			setAnger(player, nil)
		else
			setAnger(player, workspace:GetServerTimeNow() + FOREVER)
		end
		remote:FireClient(player, not on)
	end)
	Players.PlayerRemoving:Connect(function(player)
		lastPress[player] = nil
	end)
end