local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local DataStoreService = game:GetService("DataStoreService")
local Workspace = game:GetService("Workspace")

local STORE_NAME = "HorizonPins_v1"
local MAX_PINS = 9
local NAME_MAX = 20
local COLORS = 6
local LIMIT = 100000
local AUTOSAVE = 60
local BURST = 12

local remote = ReplicatedStorage:FindFirstChild("PinsRemote")
if not remote then
	remote = Instance.new("RemoteEvent")
	remote.Name = "PinsRemote"
	remote.Parent = ReplicatedStorage
end

local store
pcall(function()
	store = DataStoreService:GetDataStore(STORE_NAME)
end)

local data = {}
local pending = 0

local function worldKey()
	local id = Workspace:GetAttribute("WorldId")
	if (type(id) == "string" and id ~= "") or type(id) == "number" then
		return tostring(id)
	end
	if game.PrivateServerId ~= "" then
		return game.PrivateServerId
	end
	return "main"
end

local function coordinate(n)
	if type(n) ~= "number" or n ~= n or n < -LIMIT or n > LIMIT then
		return nil
	end
	return math.floor(n * 10 + 0.5) / 10
end

local function clean(raw)
	local out = {}
	if type(raw) ~= "table" then
		return out
	end
	for i = 1, MAX_PINS do
		local pin = raw[i]
		if type(pin) ~= "table" then
			break
		end
		local x, y, z = coordinate(pin.x), coordinate(pin.y), coordinate(pin.z)
		local name, color = pin.n, pin.c
		if x and y and z and type(name) == "string" and type(color) == "number" then
			name = string.sub(string.gsub(name, "%c", ""), 1, NAME_MAX)
			if name ~= "" and color >= 1 and color <= COLORS and color % 1 == 0 then
				table.insert(out, { n = name, c = color, x = x, y = y, z = z, h = pin.h == true })
			end
		end
	end
	return out
end

local function save(p)
	pending += 1
	while p.saving do
		task.wait(0.1)
	end
	if p.loaded and p.dirty and store then
		p.saving = true
		for attempt = 1, 3 do
			p.dirty = false
			local snapshot = { v = 1, pins = p.pins }
			local ok = pcall(function()
				store:SetAsync(p.key, snapshot)
			end)
			if ok then
				break
			end
			p.dirty = true
			task.wait(attempt * 2)
		end
		p.saving = false
	end
	pending -= 1
end

local function load(player)
	if data[player] then
		return
	end
	local p = { loaded = false, dirty = false, saving = false, pins = {}, tokens = BURST, at = os.clock() }
	p.key = "u" .. player.UserId .. "_" .. string.sub(worldKey(), 1, 36)
	data[player] = p
	local wait = 2
	while store and data[player] == p do
		local ok, result = pcall(function()
			return store:GetAsync(p.key)
		end)
		if ok then
			p.pins = clean(type(result) == "table" and result.pins or nil)
			break
		end
		task.wait(wait)
		wait = math.min(wait * 2, 30)
	end
	if data[player] ~= p then
		return
	end
	p.loaded = true
	remote:FireClient(player, "load", p.pins)
end

remote.OnServerEvent:Connect(function(player, command, payload)
	local p = data[player]
	if not p or not p.loaded or command ~= "save" or type(payload) ~= "table" then
		return
	end
	local now = os.clock()
	p.tokens = math.min(BURST, p.tokens + (now - p.at) * 4)
	p.at = now
	if p.tokens < 1 then
		return
	end
	p.tokens -= 1
	p.pins = clean(payload)
	p.dirty = true
end)

Players.PlayerAdded:Connect(load)
for _, player in ipairs(Players:GetPlayers()) do
	task.spawn(load, player)
end

Players.PlayerRemoving:Connect(function(player)
	local p = data[player]
	data[player] = nil
	if p then
		save(p)
	end
end)

task.spawn(function()
	while true do
		task.wait(AUTOSAVE)
		for _, p in pairs(data) do
			if p.dirty then
				task.spawn(save, p)
			end
		end
	end
end)

game:BindToClose(function()
	for player, p in pairs(data) do
		data[player] = nil
		task.spawn(save, p)
	end
	local start = os.clock()
	while pending > 0 and os.clock() - start < 25 do
		task.wait(0.1)
	end
end)
