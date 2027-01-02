local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local DEFAULTS = {
	fov = 80,
	perf = false,
	names = true,
	bubbles = true,
	hit = true,
	dmg = true,
	feed = true,
	keys = true,
	fps = false,
	hidehud = false,
	sens = 45,
	camsens = 5,
	padsens = 5,
	padinvert = false,
	sprint = "Toggle",
	crouch = "Toggle",
}
local BIND_DEFAULTS = {
	Sprint = Enum.KeyCode.LeftShift,
	Crouch = Enum.KeyCode.C,
	Jump = Enum.KeyCode.Space,
	Inventory = Enum.KeyCode.Tab,
	Throw = Enum.KeyCode.Q,
	Unlock = Enum.KeyCode.M,
}
local PAD_BIND_DEFAULTS = {
	Jump = Enum.KeyCode.ButtonA,
	Crouch = Enum.KeyCode.ButtonB,
	Sprint = Enum.KeyCode.ButtonL3,
	Interact = Enum.KeyCode.ButtonX,
	Inventory = Enum.KeyCode.ButtonY,
	PrevItem = Enum.KeyCode.ButtonL1,
	NextItem = Enum.KeyCode.ButtonR1,
	PutAway = Enum.KeyCode.ButtonR3,
	Attack = Enum.KeyCode.ButtonR2,
	Aim = Enum.KeyCode.ButtonL2,
	Settings = Enum.KeyCode.ButtonSelect,
}
local LAYOUT_NAMES = { "Jump", "Sprint", "Crouch" }

local Settings = { DEFAULTS = DEFAULTS, BIND_DEFAULTS = BIND_DEFAULTS, PAD_BIND_DEFAULTS = PAD_BIND_DEFAULTS, values = {}, binds = {}, padbinds = {}, layout = {}, loaded = false }
for key, value in pairs(DEFAULTS) do
	Settings.values[key] = value
end
for id, key in pairs(BIND_DEFAULTS) do
	Settings.binds[id] = key
end
for id, key in pairs(PAD_BIND_DEFAULTS) do
	Settings.padbinds[id] = key
end

function Settings.isPadKey(key)
	if typeof(key) ~= "EnumItem" or key.EnumType ~= Enum.KeyCode or key == Enum.KeyCode.ButtonStart then
		return false
	end
	return key.Name:sub(1, 6) == "Button" or key.Name:sub(1, 4) == "DPad"
end

local changed = Instance.new("BindableEvent")
Settings.Changed = changed.Event
local waiting = {}
local remote = RunService:IsClient() and ReplicatedStorage:WaitForChild("SettingsRemote", 30) or nil

local saveQueued = false
local function save()
	if not remote or saveQueued then
		return
	end
	saveQueued = true
	task.delay(1, function()
		saveQueued = false
		local binds = {}
		for id, key in pairs(Settings.binds) do
			binds[id] = key.Name
		end
		local padbinds = {}
		for id, key in pairs(Settings.padbinds) do
			padbinds[id] = key.Name
		end
		remote:FireServer("save", { values = Settings.values, binds = binds, padbinds = padbinds, layout = Settings.layout })
	end)
end

local function finishLoad()
	if Settings.loaded then
		return
	end
	Settings.loaded = true
	for key, value in pairs(Settings.values) do
		changed:Fire(key, value)
	end
	changed:Fire("binds")
	changed:Fire("padbinds")
	changed:Fire("layout")
	local list = waiting
	waiting = {}
	for _, fn in ipairs(list) do
		task.spawn(fn)
	end
end

function Settings.get(key)
	return Settings.values[key]
end

function Settings.set(key, value)
	if DEFAULTS[key] == nil or type(value) ~= type(DEFAULTS[key]) or Settings.values[key] == value then
		return
	end
	Settings.values[key] = value
	changed:Fire(key, value)
	save()
end

function Settings.bind(id)
	return Settings.binds[id]
end

function Settings.setBinds(binds)
	local any = false
	for id in pairs(BIND_DEFAULTS) do
		local key = binds[id]
		if typeof(key) == "EnumItem" and key.EnumType == Enum.KeyCode and Settings.binds[id] ~= key then
			Settings.binds[id] = key
			any = true
		end
	end
	if any then
		changed:Fire("binds")
		save()
	end
end

function Settings.padBind(id)
	return Settings.padbinds[id]
end

function Settings.setPadBind(id, key)
	if not PAD_BIND_DEFAULTS[id] or not Settings.isPadKey(key) or Settings.padbinds[id] == key then
		return
	end
	local old = Settings.padbinds[id]
	for other, k in pairs(Settings.padbinds) do
		if other ~= id and k == key then
			Settings.padbinds[other] = old
		end
	end
	Settings.padbinds[id] = key
	changed:Fire("padbinds")
	save()
end

function Settings.resetPadBinds()
	local any = false
	for id, key in pairs(PAD_BIND_DEFAULTS) do
		if Settings.padbinds[id] ~= key then
			Settings.padbinds[id] = key
			any = true
		end
	end
	if any then
		changed:Fire("padbinds")
		save()
	end
end

function Settings.getLayout(name)
	return Settings.layout[name]
end

function Settings.setLayout(name, x, y, size)
	if not table.find(LAYOUT_NAMES, name) then
		return
	end
	local old = Settings.layout[name]
	if old and old.x == x and old.y == y and old.size == size then
		return
	end
	Settings.layout[name] = { x = x, y = y, size = size }
	save()
end

function Settings.whenLoaded(fn)
	if Settings.loaded then
		task.spawn(fn)
	else
		table.insert(waiting, fn)
	end
end

if remote then
	remote.OnClientEvent:Connect(function(kind, data)
		if kind ~= "load" or Settings.loaded then
			return
		end
		if type(data) == "table" then
			for key, value in pairs(type(data.values) == "table" and data.values or {}) do
				if DEFAULTS[key] ~= nil and type(value) == type(DEFAULTS[key]) then
					Settings.values[key] = value
				end
			end
			for id, name in pairs(type(data.binds) == "table" and data.binds or {}) do
				if BIND_DEFAULTS[id] and type(name) == "string" then
					local ok, key = pcall(function()
						return Enum.KeyCode[name]
					end)
					if ok and key then
						Settings.binds[id] = key
					end
				end
			end
			local used, loadedIds = {}, {}
			for id in pairs(PAD_BIND_DEFAULTS) do
				local name = type(data.padbinds) == "table" and data.padbinds[id]
				if type(name) == "string" and not used[name] then
					local ok, key = pcall(function()
						return Enum.KeyCode[name]
					end)
					if ok and Settings.isPadKey(key) then
						used[name] = true
						loadedIds[id] = true
						Settings.padbinds[id] = key
					end
				end
			end
			for id, key in pairs(Settings.padbinds) do
				if not loadedIds[id] and used[key.Name] then
					for _, free in pairs(PAD_BIND_DEFAULTS) do
						if not used[free.Name] then
							used[free.Name] = true
							Settings.padbinds[id] = free
							break
						end
					end
				end
			end
			for name, l in pairs(type(data.layout) == "table" and data.layout or {}) do
				if table.find(LAYOUT_NAMES, name) and type(l) == "table" then
					Settings.layout[name] = { x = tonumber(l.x) or 0, y = tonumber(l.y) or 0, size = tonumber(l.size) or 100 }
				end
			end
		end
		finishLoad()
	end)
	remote:FireServer("ready")
	task.delay(15, finishLoad)
else
	task.defer(finishLoad)
end

return Settings
