local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")
local HttpService = game:GetService("HttpService")
local ProximityPromptService = game:GetService("ProximityPromptService")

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

local IDLE = { Burning = false, Drying = false, HasFuel = false, TimeLeft = 0 }
local PREDICT_TIME = 1

local openId = {}
local pending = {}
local hooked = {}
local seen = {}
local predicted = nil
local signWait = nil

local function event(kind, name)
	local ui = UIS[kind]
	local gui = playerGui:FindFirstChild(ui.gui) or playerGui:WaitForChild(ui.gui, 10)
	return gui and gui:FindFirstChild(name)
end

local function unpredict()
	local p = predicted
	predicted = nil
	local gui = p and playerGui:FindFirstChild(UIS[p.kind].gui)
	if gui then
		gui:SetAttribute("PredictId", nil)
	end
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
		if predicted and predicted.kind == kind then
			unpredict()
			id = nil
		end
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
	if predicted and predicted.kind == info.kind then
		unpredict()
	end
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
	if kind == "storage" then
		if type(a) == "table" then
			local ui = UIS[a.kind]
			if ui then
				if type(a.id) == "string" then
					seen[a.id] = a.state
				end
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
		if type(a) == "string" then
			seen[a] = b
		end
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
		if signWait and signWait.id == id then
			signWait = nil
		end
		local gui = playerGui:FindFirstChild("HorizonSignUI")
		local open = gui and gui:FindFirstChild("OpenSign")
		if open then
			open:Fire(id)
		end
	end
end)

ProximityPromptService.PromptTriggered:Connect(function(prompt, player)
	if player ~= Players.LocalPlayer or predicted or next(openId) then
		return
	end
	local model = prompt.Parent
	while model and not (model:IsA("Model") and (model:GetAttribute("Deployable") or model:GetAttribute("Loot"))) do
		model = model.Parent
	end
	if not model then
		return
	end
	local loot = model:GetAttribute("Loot")
	local kind = loot and "LootBag" or model:GetAttribute("Deployable")
	local id = model:GetAttribute(loot and "StorageId" or "StationId")
	if type(id) ~= "string" then
		return
	end
	if kind == "WoodenSign" then
		local owner = model:GetAttribute("Owner")
		local gui = playerGui:FindFirstChild("HorizonSignUI")
		local open = gui and gui:FindFirstChild("OpenSign")
		local close = gui and gui:FindFirstChild("CloseSign")
		if prompt.ActionText ~= "Write" or (owner and owner ~= player.UserId) or not open or not close then
			return
		end
		local token = { id = id }
		signWait = token
		open:Fire(id)
		task.delay(PREDICT_TIME, function()
			if signWait == token then
				signWait = nil
				close:Fire()
			end
		end)
		return
	end
	local ui = UIS[kind]
	if not ui or prompt.ActionText ~= "Open" then
		return
	end
	local info = { kind = kind, id = id, items = {}, state = seen[id] or IDLE }
	if ui.as then
		info.title = ui.title
		info.kind = ui.as
		ui = UIS[ui.as]
	end
	if ui.items then
		local ok, list = pcall(HttpService.JSONDecode, HttpService, loot)
		if not ok or type(list) ~= "table" or #list == 0 then
			return
		end
		info.items = list
	end
	local gui = playerGui:FindFirstChild(ui.gui)
	if not gui then
		return
	end
	local token = { kind = info.kind, id = id }
	predicted = token
	gui:SetAttribute("PredictId", id)
	openNow(info)
	task.delay(PREDICT_TIME, function()
		if predicted ~= token then
			return
		end
		unpredict()
		if openId[token.kind] == id then
			openId[token.kind] = nil
			local close = event(token.kind, ui.close)
			if close then
				close:Fire()
			end
		end
	end)
end)
