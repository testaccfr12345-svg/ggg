local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local playerGui = Players.LocalPlayer:WaitForChild("PlayerGui")
local remote = ReplicatedStorage:WaitForChild("Inventory"):WaitForChild("Remote")
local action = ReplicatedStorage:WaitForChild("Stations"):WaitForChild("Action")

local UIS = {
	Campfire = { gui = "HorizonCampfireUI", open = "OpenCampfire", close = "CloseCampfire", state = "SetCampfireState" },
	Furnace = { gui = "HorizonForgeUI", open = "OpenForge", close = "CloseForge", state = "SetForgeState" },
	WallTorch = { gui = "HorizonWallTorchUI", open = "OpenWallTorch", close = "CloseWallTorch", state = "SetWallTorchState" },
	GroundTorch = { as = "WallTorch", title = "Ground Torch" },
	DryingRack = { gui = "HorizonDryingRackUI", open = "OpenDryingRack", close = "CloseDryingRack", state = "SetDryingRackState" },
	CompostBin = { gui = "HorizonCompostBinUI", open = "OpenCompostBin", close = "CloseCompostBin", state = "SetCompostBinState" },
	FishTrap = { gui = "HorizonFishTrapUI", open = "OpenFishTrap", close = "CloseFishTrap", state = "SetFishTrapState" },
	PreservingBox = { gui = "HorizonPreservingBoxUI", open = "OpenPreservingBox", close = "ClosePreservingBox", state = "SetPreservingBoxState" },
	RainCollector = { gui = "HorizonRainCollectorUI", open = "OpenRainCollector", close = "CloseRainCollector", state = "SetRainCollectorState" },
	CropPlot = { gui = "HorizonCropPlotUI", open = "OpenCropPlot", close = "CloseCropPlot", state = "SetCropPlotState" },
	LootBag = { gui = "HorizonLootBagUI", open = "OpenLootBag", close = "CloseLootBag", items = "SetLootBagItems" },
}

local openId = {}
local pending = {}
local hooked = {}
-- (UPDATE 286, bad ping) contents the server sends ahead for loot bags / stations near you ("peek", as for the chests)
local peeks = setmetatable({}, { __mode = "k" })
local waiting = {}

local function event(kind, name)
	local ui = UIS[kind]
	local gui = playerGui:FindFirstChild(ui.gui) or playerGui:WaitForChild(ui.gui, 10)
	return gui and gui:FindFirstChild(name)
end

local function stateFor(info, items, size)
	local state = {}
	for k, v in pairs(type(info) == "table" and info or {}) do
		state[k] = v
	end
	if type(state.TimeLeft) == "number" and type(state.At) == "number" and (state.Burning or state.Drying) then
		state.TimeLeft = math.max(state.TimeLeft - (Workspace:GetServerTimeNow() - state.At), 0)
	end
	state.At = nil
	if items then
		local slots = {}
		for i = 1, size or 0 do
			slots[i] = false
		end
		for _, e in ipairs(items) do
			slots[e.i] = { id = e.id, n = e.n, d = e.d }
		end
		state.Items = slots
	end
	return state
end

local openNow

local function hook(kind)
	if hooked[kind] then
		return
	end
	local changed = event(kind, "Changed")
	if not changed then
		return
	end
	hooked[kind] = true
	changed.Event:Connect(function(what)
		if what ~= "closed" then
			return
		end
		local id = openId[kind]
		openId[kind] = nil
		if id then
			remote:FireServer("closeStorage", id)
		end
		local nextInfo = pending[kind]
		pending[kind] = nil
		if nextInfo then
			openNow(nextInfo)
		end
	end)
end

function openNow(info)
	local ui = UIS[info.kind]
	hook(info.kind)
	openId[info.kind] = info.id
	if ui.items then
		local open = event(info.kind, ui.open)
		if open then
			open:Fire(info.id, info.items, info.title)
		end
		return
	end
	local state = event(info.kind, ui.state)
	local open = event(info.kind, ui.open)
	if state and open then
		state:Fire(stateFor(info.state, info.items, info.size))
		open:Fire(info.id, info.title)
	end
end

local function show(info)
	local ui = UIS[info.kind]
	waiting[info.kind] = nil
	if openId[info.kind] == info.id then
		if ui.items then
			local items = event(info.kind, ui.items)
			if items then
				items:Fire(info.items)
			end
		else
			local state = event(info.kind, ui.state)
			if state then
				state:Fire(stateFor(info.state, info.items, info.size))
			end
		end
	elseif openId[info.kind] then
		pending[info.kind] = info
		local close = event(info.kind, ui.close)
		if close then
			close:Fire()
		end
	else
		openNow(info)
	end
end

remote.OnClientEvent:Connect(function(kind, a, b)
	if kind == "peek" and type(a) == "table" and typeof(b) == "Instance" then
		peeks[b] = a
		return
	end
	if kind == "storage" then
		if type(a) == "table" then
			local ui = UIS[a.kind]
			if ui then
				if ui.as then
					a.title = ui.title
					a.kind = ui.as
				end
				task.spawn(show, a)
			end
		else
			for k in pairs(openId) do
				pending[k] = nil
				local close = event(k, UIS[k].close)
				if close then
					close:Fire()
				end
			end
		end
	elseif kind == "stationState" then
		for k, id in pairs(openId) do
			if id == a and UIS[k].state then
				local state = event(k, UIS[k].state)
				if state then
					state:Fire(stateFor(b))
				end
			end
		end
	end
end)

-- (UPDATE 286) E on a loot bag / station opens it at once from what was sent ahead; the server's own reply then
-- confirms it (show), or it closes again after 6 s (refused / too far)
game:GetService("ProximityPromptService").PromptTriggered:Connect(function(prompt, who)
	if who ~= Players.LocalPlayer or prompt.ActionText ~= "Open" then
		return
	end
	local info
	local a = prompt.Parent
	while a and a ~= Workspace and not info do
		info = peeks[a]
		a = a.Parent
	end
	local ui = info and UIS[info.kind]
	if not ui then
		return
	end
	info = table.clone(info)
	if ui.as then
		info.title = ui.title
		info.kind = ui.as
		ui = UIS[ui.as]
	end
	if openId[info.kind] or (ui.items and #(info.items or {}) == 0) then
		return
	end
	local inv = playerGui:FindFirstChild("HorizonInventoryUI")
	local predict = inv and inv:FindFirstChild("PredictStorage")
	if predict then
		predict:Fire(info)
	end
	local token = {}
	waiting[info.kind] = token
	openNow(info)
	task.delay(6, function()
		if waiting[info.kind] == token then
			waiting[info.kind] = nil
			if openId[info.kind] == info.id then
				local close = event(info.kind, ui.close)
				if close then
					close:Fire()
				end
			end
		end
	end)
end)

action.OnClientEvent:Connect(function(what, id)
	if what == "table" then
		local inv = playerGui:FindFirstChild("HorizonInventoryUI")
		local host = inv and inv:FindFirstChild("Station")
		if host then
			host:Fire("table")
		end
		return
	end
	if what == "sign" and type(id) == "string" then
		local gui = playerGui:FindFirstChild("HorizonSignUI")
		local open = gui and gui:FindFirstChild("OpenSign")
		if open then
			open:Fire(id)
		end
	end
end)
