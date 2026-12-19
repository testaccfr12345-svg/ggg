local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local DataStoreService = game:GetService("DataStoreService")
local Workspace = game:GetService("Workspace")

local STORE_NAME = "HorizonSettings_v1"
local AUTOSAVE = 120
local SAVE_GAP = 0.5

local BOOLS = { perf = true, names = true, bubbles = true, hit = true, dmg = true, feed = true, keys = true, fps = true, hidehud = true, padinvert = true }
local NUMBERS = { fov = { 80, 90 }, sens = { 1, 100 }, camsens = { 1, 20 }, padsens = { 1, 20 } }
local CHOICES = { sprint = { "Toggle", "Hold" }, crouch = { "Toggle", "Hold" } }
local BIND_IDS = { Sprint = true, Crouch = true, Jump = true, Inventory = true, Throw = true, Unlock = true }
local PAD_BIND_IDS = { Jump = true, Crouch = true, Sprint = true, Interact = true, Inventory = true, PrevItem = true, NextItem = true, PutAway = true, Attack = true, Aim = true, Settings = true }
local BLOCKED_KEYS = { Unknown = true, Escape = true }
local LAYOUT_NAMES = { Jump = true, Sprint = true, Crouch = true }

local remote = ReplicatedStorage:FindFirstChild("SettingsRemote")
if not remote then
	remote = Instance.new("RemoteEvent")
	remote.Name = "SettingsRemote"
	remote.Parent = ReplicatedStorage
end
local kickRemote = ReplicatedStorage:FindFirstChild("KickRequest")
if not kickRemote then
	kickRemote = Instance.new("RemoteEvent")
	kickRemote.Name = "KickRequest"
	kickRemote.Parent = ReplicatedStorage
end

if game.PrivateServerOwnerId and game.PrivateServerOwnerId > 0 then
	Workspace:SetAttribute("WorldOwner", game.PrivateServerOwnerId)
end

local store
pcall(function()
	store = DataStoreService:GetDataStore(STORE_NAME)
end)

local data = {}

local function finite(n)
	return type(n) == "number" and n == n and n > -math.huge and n < math.huge
end

local function clean(raw)
	local out = { values = {}, binds = {}, padbinds = {}, layout = {} }
	if type(raw) ~= "table" then
		return out
	end
	local values = type(raw.values) == "table" and raw.values or {}
	for key in pairs(BOOLS) do
		if type(values[key]) == "boolean" then
			out.values[key] = values[key]
		end
	end
	for key, range in pairs(NUMBERS) do
		if finite(values[key]) then
			out.values[key] = math.clamp(math.floor(values[key] + 0.5), range[1], range[2])
		end
	end
	for key, options in pairs(CHOICES) do
		if table.find(options, values[key]) then
			out.values[key] = values[key]
		end
	end
	local binds = type(raw.binds) == "table" and raw.binds or {}
	local used = {}
	for id in pairs(BIND_IDS) do
		local name = binds[id]
		if type(name) == "string" and #name <= 30 and not BLOCKED_KEYS[name] and not used[name] then
			local ok, key = pcall(function()
				return Enum.KeyCode[name]
			end)
			if ok and key then
				out.binds[id] = name
				used[name] = true
			end
		end
	end
	local padbinds = type(raw.padbinds) == "table" and raw.padbinds or {}
	local padUsed = {}
	for id in pairs(PAD_BIND_IDS) do
		local name = padbinds[id]
		if type(name) == "string" and #name <= 30 and name ~= "ButtonStart" and not padUsed[name] and (name:sub(1, 6) == "Button" or name:sub(1, 4) == "DPad") then
			local ok, key = pcall(function()
				return Enum.KeyCode[name]
			end)
			if ok and key then
				out.padbinds[id] = name
				padUsed[name] = true
			end
		end
	end
	local layout = type(raw.layout) == "table" and raw.layout or {}
	for name in pairs(LAYOUT_NAMES) do
		local l = layout[name]
		if type(l) == "table" and finite(l.x) and finite(l.y) and finite(l.size) then
			out.layout[name] = {
				x = math.clamp(l.x, -2000, 2000),
				y = math.clamp(l.y, -2000, 2000),
				size = math.clamp(l.size, 60, 140),
			}
		end
	end
	return out
end

local function save(player)
	local p = data[player]
	if not p or not p.loaded or not p.dirty or not store then
		return
	end
	p.dirty = false
	local snapshot = p.settings
	local ok = false
	for attempt = 1, 3 do
		ok = pcall(function()
			store:SetAsync("u" .. player.UserId, snapshot)
		end)
		if ok then
			break
		end
		task.wait(attempt * 2)
	end
	if not ok then
		p.dirty = true
	end
end

local function load(player)
	local p = { loaded = false, dirty = false, settings = clean(nil), lastSave = 0 }
	data[player] = p
	local saved
	if store then
		for attempt = 1, 3 do
			local ok, result = pcall(function()
				return store:GetAsync("u" .. player.UserId)
			end)
			if ok then
				saved = result
				break
			end
			task.wait(attempt * 2)
		end
	end
	if data[player] ~= p then
		return
	end
	p.settings = clean(saved)
	p.loaded = true
	remote:FireClient(player, "load", p.settings)
end

remote.OnServerEvent:Connect(function(player, command, payload)
	local p = data[player]
	if not p then
		return
	end
	if command == "ready" then
		if p.loaded then
			remote:FireClient(player, "load", p.settings)
		end
	elseif command == "save" then
		if not p.loaded or type(payload) ~= "table" then
			return
		end
		local now = os.clock()
		if now - p.lastSave < SAVE_GAP then
			return
		end
		p.lastSave = now
		p.settings = clean(payload)
		p.dirty = true
	end
end)

local lastKick = {}
kickRemote.OnServerEvent:Connect(function(player, userId)
	if type(userId) ~= "number" then
		return
	end
	local now = os.clock()
	if now - (lastKick[player] or 0) < 1 then
		return
	end
	lastKick[player] = now
	local owner = Workspace:GetAttribute("WorldOwner")
	if type(owner) ~= "number" or player.UserId ~= owner or userId == owner then
		return
	end
	local target = Players:GetPlayerByUserId(userId)
	if target and target ~= player then
		target:Kick("You were removed from this world by its owner.")
	end
end)

Players.PlayerAdded:Connect(load)
for _, player in ipairs(Players:GetPlayers()) do
	task.spawn(load, player)
end

Players.PlayerRemoving:Connect(function(player)
	save(player)
	data[player] = nil
	lastKick[player] = nil
end)

task.spawn(function()
	while true do
		task.wait(AUTOSAVE)
		for _, player in ipairs(Players:GetPlayers()) do
			task.spawn(save, player)
		end
	end
end)

game:BindToClose(function()
	local left = 0
	for _, player in ipairs(Players:GetPlayers()) do
		left += 1
		task.spawn(function()
			save(player)
			left -= 1
		end)
	end
	local start = os.clock()
	while left > 0 and os.clock() - start < 20 do
		task.wait(0.2)
	end
end)
