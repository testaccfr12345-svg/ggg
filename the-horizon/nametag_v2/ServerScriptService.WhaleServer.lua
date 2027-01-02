-- WhaleServer: ONE server script for every whale (CollectionService tag "Whale"). For each whale it makes the "Strike"
-- RemoteEvent (an angry whale's tail slap landing on a player is reported by that player's own client; the server
-- checks it and does the damage) and the "Hit" BindableEvent (weapons fire it when a player hits a whale: that whale gets
-- angry at that player). It also makes ReplicatedStorage.WhaleTestAnger for the Y test key.
-- Put it in ServerScriptService.
-- WIRING LATER: weapons call whaleModel.Hit:Fire(player) when a player hits a whale.
local Players = game:GetService("Players")
-- (the shield - 2026-11-27: an attack it meets doesn't land - ShieldBlock; the client sends the attack's way)
local ShieldModule = game:GetService("ServerStorage"):WaitForChild("ShieldBlock", 10)
local Shield = ShieldModule and require(ShieldModule) or { blocked = function() return false end }
local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

-- TEST: the Y key turns the whales' anger at yourself on / off (set false - here and in WhaleBrain - once weapons work)
local TEST_ANGER_KEY = false -- (off 2026-11-29: weapons hit whales now)
-- what a slap does; at most one per STRIKE_COOLDOWN s per player per whale, and only from a whale angry at that player,
-- within RANGE studs of where it was put
local DAMAGE = { slap = 50 }
local STRIKE_COOLDOWN = 1.2
local RANGE = 400
-- a weapon hit: the whale stays angry at that player ANGER_TIME s after the last hit; the Y key: until pressed again
local ANGER_TIME = 45
local FOREVER = 1e9

local function angryKey(player)
	return "Angry_" .. player.UserId
end
local function isAngry(model, player)
	local v = model:GetAttribute(angryKey(player))
	return typeof(v) == "number" and v > workspace:GetServerTimeNow()
end
local function setAnger(model, player, untilT)
	if untilT == nil then
		model:SetAttribute(angryKey(player), nil)
	else
		local old = model:GetAttribute(angryKey(player))
		model:SetAttribute(angryKey(player), math.max(typeof(old) == "number" and old or 0, untilT))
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
		-- (a client can only report a slap on its own character, alive, near the whale's water)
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
		setAnger(model, player, workspace:GetServerTimeNow() + ANGER_TIME)
	end)

	Players.PlayerRemoving:Connect(function(player)
		lastStrike[player] = nil
		model:SetAttribute(angryKey(player), nil)
	end)
	if model:GetAttribute("TestAggro") == nil then
		model:SetAttribute("TestAggro", false)
	end
end

for _, m in ipairs(CollectionService:GetTagged("Whale")) do
	task.spawn(setup, m)
end
CollectionService:GetInstanceAddedSignal("Whale"):Connect(function(m)
	task.spawn(setup, m)
end)

-- TEST: the Y key (WhaleBrain fires this): every whale's anger at that player on / off; the answer tells their screen
if TEST_ANGER_KEY then
	local remote = ReplicatedStorage:FindFirstChild("WhaleTestAnger")
	if not remote then
		remote = Instance.new("RemoteEvent")
		remote.Name = "WhaleTestAnger"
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
		for _, m in ipairs(CollectionService:GetTagged("Whale")) do
			if isAngry(m, player) then
				on = true
				break
			end
		end
		for _, m in ipairs(CollectionService:GetTagged("Whale")) do
			setAnger(m, player, (not on) and (workspace:GetServerTimeNow() + FOREVER) or nil)
		end
		remote:FireClient(player, not on)
	end)
	Players.PlayerRemoving:Connect(function(player)
		lastPress[player] = nil
	end)
end