local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local StarterPack = game:GetService("StarterPack")
local ItemTools = game:GetService("ServerStorage"):WaitForChild("ItemTools")
local DataStoreService = game:GetService("DataStoreService")
local RunService = game:GetService("RunService")

local folder = ReplicatedStorage:WaitForChild("Inventory")
local Shared = require(folder:WaitForChild("Items"))
local remote = folder:WaitForChild("Remote")
local HeldItems = ReplicatedStorage:WaitForChild("HeldItems")
local BandagePose = require(ReplicatedStorage:WaitForChild("BandagePose"))

local ITEMS = Shared.ITEMS
local ARMOR_WEAR = 0.5
local BP, HB = Shared.BACKPACK_SLOTS, Shared.HOTBAR_SLOTS

local SAVE_IN_STUDIO = false
local TEST_STORAGE_LIVE = false
local START_ITEMS_LIVE = false
local INFINITE_IN_STUDIO = true
local INFINITE_LIVE = true
local INFINITE_IDS = { "planks", "stone", "leaves", "rope", "fiber", "scrap", "plastic", "nails", "hide", "metal_ore", "metal_ingot" }
local INFINITE_AMOUNT = 9999
local SPAWN_WITH = { "hoe" }
local STORE_NAME = "HorizonInventory_v1"
local AUTOSAVE_TIME = 120
local LOCK_STALE = 150
local RESPAWN_WINDOW = 3
local STORAGE_RANGE = 14
local MAX_COUNT = 100000
local STORAGE_SIZES = { Small = 18, Large = 36, Vault = 64, Barrel = 46 }
local CHEST_SOUND = { open = "rbxassetid://86433731275827", close = "rbxassetid://100215186794890" }
function CHEST_SOUND.lid(st, open)
	local model = st.model
	if st.lid == nil then
		st.lid = false
		st.lidAngle = 0
		for _, d in ipairs(model:GetDescendants()) do
			if d:IsA("BasePart") and string.match(string.lower(d.Name), "lid$") then
				st.lid = d
				st.lidRel = model:GetPivot():ToObjectSpace(d.CFrame)
				st.lidHinge = Vector3.new(0, st.lidRel.Y + d.Size.Y / 2, st.lidRel.Z + d.Size.Z / 2)
				for _, b in ipairs(model:GetDescendants()) do
					if b:IsA("BasePart") and string.match(string.lower(b.Name), "body$") then
						st.lidHinge = Vector3.new(0, math.min(st.lidHinge.Y, model:GetPivot():ToObjectSpace(b.CFrame).Y + b.Size.Y / 2), st.lidHinge.Z)
					end
				end
				break
			end
		end
	end
	local lid = st.lid
	if not lid then
		return
	end
	st.lidGoal = open and math.rad(100) or 0
	if st.lidMoving then
		return
	end
	st.lidMoving = true
	task.spawn(function()
		while lid.Parent and st.lidAngle ~= st.lidGoal do
			local dt = task.wait()
			local a = st.lidAngle + (st.lidGoal - st.lidAngle) * math.min(1, dt * 12)
			if math.abs(st.lidGoal - a) < 0.01 then
				a = st.lidGoal
			end
			st.lidAngle = a
			lid.CFrame = model:GetPivot() * CFrame.new(st.lidHinge) * CFrame.Angles(a, 0, 0) * CFrame.new(-st.lidHinge) * st.lidRel
		end
		st.lidMoving = false
	end)
end
function CHEST_SOUND.play(st, which)
	if not st.model or (st.kind ~= "Small" and st.kind ~= "Large") then
		return
	end
	if st.kind ~= "Barrel" then
		CHEST_SOUND.lid(st, which == "open" or next(st.viewers) ~= nil)
	end
	local part = st.model.PrimaryPart or st.model:FindFirstChildWhichIsA("BasePart", true)
	if not part then
		return
	end
	local s = Instance.new("Sound")
	s.SoundId = CHEST_SOUND[which]
	s.Volume = 0.8
	s.RollOffMaxDistance = 40
	s.Parent = part
	s:Play()
	game:GetService("Debris"):AddItem(s, 3)
end
local LOOT_BAG_TIME = 300
local function bagInfo(st)
	if st.kind == "LootBag" and st.model then
		local list = {}
		for i = 1, st.size do
			local e = st.items[i]
			if e then
				table.insert(list, { id = e.id, n = e.n, d = e.d })
			end
		end
		st.model:SetAttribute("Loot", game:GetService("HttpService"):JSONEncode(list))
	end
end

local IS_STUDIO = RunService:IsStudio()
local SAVING = not IS_STUDIO or SAVE_IN_STUDIO
local INFINITE = {}
if (IS_STUDIO and INFINITE_IN_STUDIO) or (not IS_STUDIO and INFINITE_LIVE) then
	for _, id in ipairs(INFINITE_IDS) do
		INFINITE[id] = true
	end
end
local store = nil
if SAVING then
	local ok, result = pcall(function()
		return DataStoreService:GetDataStore(STORE_NAME)
	end)
	store = ok and result or nil
end

local WEARABLE = {}
for _, slot in ipairs(Shared.WEAR_SLOTS) do
	WEARABLE[slot] = true
end

local data = {}
local storages = {}

local function defOf(p, id)
	return ITEMS[id] or p.defs[id]
end

local function isLoose(id)
	return type(id) == "string" and id:sub(1, 2) == "x:"
end

local function isUnique(p, id)
	local def = defOf(p, id)
	return def ~= nil and (def.Tool ~= nil or def.Durability ~= nil or def.Wear ~= nil or isLoose(id))
end

local function alive(tool)
	return tool ~= nil and tool.Parent ~= nil
end

local function freshSpoil(id)
	local life = ITEMS[id] and ITEMS[id].Spoil
	return life and os.time() + life or nil
end

local function spoilMix(e, n, d)
	local fresh = freshSpoil(e.id)
	if fresh then
		e.d = ((e.d or fresh) * e.n + (d or fresh) * n) / (e.n + n)
	end
end

local function respawning(p)
	return os.clock() < p.respawnUntil
end

local function encodeList(list, size)
	local out = {}
	for i = 1, size do
		local e = list[i]
		if e then
			table.insert(out, { i = i, id = e.id, n = e.n, d = e.d, t = alive(e.t) and e.t or nil })
		end
	end
	return out
end

local function encodeWorn(worn)
	local out = {}
	for _, slot in ipairs(Shared.WEAR_SLOTS) do
		local e = worn[slot]
		if e then
			table.insert(out, { s = slot, id = e.id, n = e.n, d = e.d })
		end
	end
	return out
end

local function craftState(p)
	local q = {}
	for _, job in ipairs(p.queue) do
		table.insert(q, { id = job.id, count = job.count, total = job.total })
	end
	return {
		q = q,
		started = p.started,
		elapsed = p.started and (os.clock() - p.startAt) or 0,
		done = p.done,
		lastId = p.lastId,
		lastTotal = p.lastTotal,
	}
end

local function sendState(p, reject)
	if p.gone or not p.loaded then
		return
	end
	remote:FireClient(p.player, "state", {
		v = p.v,
		bp = encodeList(p.bp, BP),
		hb = encodeList(p.hb, HB),
		worn = encodeWorn(p.worn),
		defs = p.defs,
		craft = craftState(p),
		reject = reject or nil,
	})
end

local function held(p)
	local character = p.player.Character
	local arm = character and character:FindFirstChild("Right Arm")
	if not arm then
		return
	end
	local e = p.holdSlot and p.hb[p.holdSlot]
	local id = e and HeldItems:FindFirstChild(e.id) and e.id or nil
	local model = character:FindFirstChild("HeldItem")
	if character:GetAttribute("HeldItem") == id and (model ~= nil) == (id ~= nil) then
		return
	end
	if model then
		model:Destroy()
	end
	character:SetAttribute("HeldItem", id)
	if not id then
		return
	end
	model = HeldItems[id]:Clone()
	model.Name = "HeldItem"
	for _, d in model:GetDescendants() do
		if d:IsA("BasePart") then
			d.Anchored = false
			d.CanCollide = false
			d.CanQuery = false
			d.CanTouch = false
			d.Massless = true
		end
	end
	local weld = Instance.new("Weld")
	weld.Part0 = arm
	weld.Part1 = model.PrimaryPart
	weld.C0 = CFrame.new(0, -0.85, -0.45) * CFrame.Angles(-math.pi / 2, 0, 0)
	weld.Parent = model.PrimaryPart
	model.Parent = character
end

local function setWorn(p)
	local worn = {}
	for _, slot in ipairs(Shared.WEAR_SLOTS) do
		if p.worn[slot] then
			table.insert(worn, p.worn[slot].id)
		end
	end
	p.player:SetAttribute("Worn", table.concat(worn, ","))
end

local function changed(p)
	held(p)
	local arrows = 0
	for _, list in ipairs({ p.bp, p.hb }) do
		for _, e in pairs(list) do
			if e.id == "stone_arrows" then
				arrows += e.n
			end
		end
	end
	p.player:SetAttribute("Arrows", arrows)
	setWorn(p)
	p.v += 1
	p.dirty = true
	if p.sendQueued then
		return
	end
	p.sendQueued = true
	task.defer(function()
		p.sendQueued = false
		sendState(p)
	end)
end

local function toast(p, id, message)
	if not p.gone then
		remote:FireClient(p.player, "toast", id, message)
	end
end

local function armorWear(p, lost)
	local hit = false
	for _, slot in ipairs(Shared.WEAR_SLOTS) do
		local e = p.worn[slot]
		local max = e and ITEMS[e.id].Durability
		if max then
			hit = true
			e.d = math.max((e.d or max) - lost * ARMOR_WEAR, 0)
			if e.d <= 0 then
				p.worn[slot] = nil
				toast(p, e.id, "Broke")
			end
		end
	end
	if hit then
		changed(p)
	end
end

local function storageData(st)
	return { id = st.id, kind = st.kind, size = st.size, items = encodeList(st.items, st.size), v = st.v, state = st.state, title = st.title }
end

local function pushStorage(st, except)
	for viewer in pairs(st.viewers) do
		local vp = data[viewer]
		if vp and vp ~= except and not vp.gone then
			remote:FireClient(viewer, "storage", storageData(st))
		end
	end
end

local function closeStorage(p, silent)
	local st = p.storage
	if not st then
		return
	end
	st.viewers[p.player] = nil
	p.storage = nil
	if next(st.viewers) == nil then
		CHEST_SOUND.play(st, "close")
	end
	if not silent and not p.gone then
		remote:FireClient(p.player, "storage", nil)
	end
end

local function openStorage(p, st)
	if p.storage == st then
		return
	end
	closeStorage(p, true)
	p.storage = st
	local first = next(st.viewers) == nil
	st.viewers[p.player] = true
	if first then
		CHEST_SOUND.play(st, "open")
	end
	remote:FireClient(p.player, "storage", storageData(st))
end

-- (chests near a player: their contents are sent ahead (again whenever they change), so that screen can open the
-- chest the moment E is pressed instead of waiting for the server - moves are still checked here against st.v)
local PEEK_RANGE = 18
task.spawn(function()
	while true do
		task.wait(0.5)
		for player, p in pairs(data) do
			local root = p.loaded and not p.gone and player.Character and player.Character:FindFirstChild("HumanoidRootPart")
			if root then
				p.peeked = p.peeked or {}
				for _, st in pairs(storages) do
					if st.model and p.peeked[st.id] ~= st.v then -- (UPDATE 286: loot bags and stations too)
						local part = st.model.PrimaryPart or st.model:FindFirstChildWhichIsA("BasePart", true)
						if part and (part.Position - root.Position).Magnitude < PEEK_RANGE then
							p.peeked[st.id] = st.v
							remote:FireClient(player, "peek", storageData(st), st.model)
						end
					end
				end
			end
		end
	end
end)

local function inRange(p, st)
	if not st.model then
		return true
	end
	local character = p.player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if not root or not st.model.Parent then
		return false
	end
	return (root.Position - (st.model:GetBoundingBox()).Position).Magnitude <= STORAGE_RANGE
end

local bindTool
local dropOnDeath
local dropBag

local function placeEntry(p, entry, preferArea, preferIndex)
	if preferArea then
		local list = preferArea == "bp" and p.bp or p.hb
		if not list[preferIndex] then
			list[preferIndex] = entry
			return true
		end
	end
	for _, area in ipairs({ { p.hb, HB }, { p.bp, BP } }) do
		for i = 1, area[2] do
			if not area[1][i] then
				area[1][i] = entry
				return true
			end
		end
	end
	return false
end

local function countOf(p, id)
	local total = 0
	for _, area in ipairs({ { p.bp, BP }, { p.hb, HB } }) do
		for i = 1, area[2] do
			local e = area[1][i]
			if e and e.id == id then
				total += e.n
			end
		end
	end
	return total
end

local function removeCount(p, id, amount)
	if INFINITE[id] then
		return
	end
	for _, area in ipairs({ { p.bp, BP }, { p.hb, HB } }) do
		for i = area[2], 1, -1 do
			if amount <= 0 then
				return
			end
			local e = area[1][i]
			if e and e.id == id then
				local take = math.min(e.n, amount)
				e.n -= take
				amount -= take
				if e.n <= 0 then
					area[1][i] = nil
					if alive(e.t) then
						e.t:Destroy()
					end
				end
			end
		end
	end
end

local function addItem(p, id, amount, d, back)
	local def = ITEMS[id]
	if not def then
		return false
	end
	local cap = def.Stack
	if cap and not (def.Tool or def.Durability or def.Wear) then
		local room = 0
		for _, area in ipairs({ { p.bp, BP }, { p.hb, HB } }) do
			for i = 1, area[2] do
				local e = area[1][i]
				room += e and (e.id == id and math.max(0, cap - e.n) or 0) or cap
			end
		end
		if room < amount then
			return false
		end
		for _, area in ipairs({ { p.bp, BP }, { p.hb, HB } }) do
			for i = 1, area[2] do
				local e = area[1][i]
				if amount > 0 and e and e.id == id and e.n < cap then
					local put = math.min(amount, cap - e.n)
					spoilMix(e, put, d)
					e.n += put
					amount -= put
				end
			end
		end
		for _, area in ipairs(back and { { p.bp, BP }, { p.hb, HB } } or { { p.hb, HB }, { p.bp, BP } }) do
			for i = 1, area[2] do
				if amount > 0 and not area[1][i] then
					local put = math.min(amount, cap)
					area[1][i] = { id = id, n = put, d = d or freshSpoil(id) }
					amount -= put
				end
			end
		end
		return true
	end
	if not (def.Tool or def.Durability or def.Wear) then
		for _, area in ipairs({ { p.bp, BP }, { p.hb, HB } }) do
			for i = 1, area[2] do
				local e = area[1][i]
				if e and e.id == id then
					spoilMix(e, amount, d)
					e.n += amount
					return true
				end
			end
		end
	end
	for _, area in ipairs(back and { { p.bp, BP }, { p.hb, HB } } or { { p.hb, HB }, { p.bp, BP } }) do
		for i = 1, area[2] do
			if not area[1][i] then
				area[1][i] = { id = id, n = amount, d = d or freshSpoil(id) }
				return true
			end
		end
	end
	return false
end

local function backpackOf(p)
	return p.player:FindFirstChildOfClass("Backpack")
end

local function ensureTools(p)
	if p.gone or respawning(p) then
		return
	end
	local backpack = backpackOf(p)
	if not backpack then
		return
	end
	for _, list in ipairs({ p.hb, p.bp }) do
		for _, e in pairs(list) do
			local def = ITEMS[e.id]
			if def and def.Tool and not alive(e.t) then
				local template = StarterPack:FindFirstChild(def.Tool) or ItemTools:FindFirstChild(def.Tool)
				if template and template:IsA("Tool") then
					local tool = template:Clone()
					bindTool(p, e, tool)
					tool.Parent = backpack
				end
			end
		end
	end
end

local function findEntryByTool(p, tool)
	for _, area in ipairs({ { p.bp, "bp" }, { p.hb, "hb" } }) do
		for i, e in pairs(area[1]) do
			if e.t == tool then
				return e, area[2], i
			end
		end
	end
	return nil
end

local function toolGone(p, tool)
	if p.gone then
		return
	end
	local e, area, i = findEntryByTool(p, tool)
	if not e then
		return
	end
	e.t = nil
	if isLoose(e.id) then
		p.looseSlot[e.id] = { area, i }
		local list = area == "bp" and p.bp or p.hb
		list[i] = nil
		changed(p)
	elseif not respawning(p) then
		local list = area == "bp" and p.bp or p.hb
		list[i] = nil
		changed(p)
	end
end

function bindTool(p, e, tool)
	e.t = tool
	tool:SetAttribute("InvOwner", p.player.UserId)
	tool.Destroying:Connect(function()
		task.defer(toolGone, p, tool)
	end)
end

local function watchLoose(p, e, tool)
	local function update()
		if e.t ~= tool then
			return
		end
		local n = Shared.looseCount(tool)
		if n ~= e.n then
			e.n = n
			changed(p)
		end
	end
	tool:GetPropertyChangedSignal("Name"):Connect(update)
	tool:GetAttributeChangedSignal("Count"):Connect(update)
end

local function adoptLoose(p, tool)
	local name = Shared.looseName(tool.Name)
	local id = "x:" .. name
	local base, k = id, 1
	while true do
		local taken = false
		for _, list in ipairs({ p.bp, p.hb }) do
			for _, e in pairs(list) do
				if e.id == id and alive(e.t) and e.t ~= tool then
					taken = true
				end
			end
		end
		if not taken then
			break
		end
		k += 1
		id = base .. "#" .. k
	end
	p.defs[id] = { Name = name, Image = Shared.looseIcon(name, tool.TextureId), Desc = tool.ToolTip ~= "" and tool.ToolTip or nil }
	local e = { id = id, n = Shared.looseCount(tool) }
	local slot = p.looseSlot[id]
	if not placeEntry(p, e, slot and slot[1], slot and slot[2]) then
		toast(p, nil, "Backpack is full")
		return
	end
	bindTool(p, e, tool)
	watchLoose(p, e, tool)
	changed(p)
end

local function takeFromOwner(tool, newOwner)
	local ownerId = tool:GetAttribute("InvOwner")
	if not ownerId or ownerId == newOwner.player.UserId then
		return
	end
	for _, other in pairs(data) do
		if other.player.UserId == ownerId then
			local e, area, i = findEntryByTool(other, tool)
			if e then
				local list = area == "bp" and other.bp or other.hb
				list[i] = nil
				changed(other)
			end
		end
	end
	tool:SetAttribute("InvOwner", nil)
end

local function foreignTool(p, tool, spawnBatch)
	if p.gone or not tool:IsA("Tool") or not tool.Parent then
		return
	end
	if tool:GetAttribute("InvOwner") == p.player.UserId and findEntryByTool(p, tool) then
		return
	end
	if not p.loaded then
		table.insert(p.pending, tool)
		return
	end
	takeFromOwner(tool, p)
	local id = Shared.TOOL_ITEM[tool.Name]
	if not id then
		adoptLoose(p, tool)
		return
	end
	for _, list in ipairs({ p.hb, p.bp }) do
		for _, e in pairs(list) do
			if e.id == id and not alive(e.t) then
				bindTool(p, e, tool)
				changed(p)
				return
			end
		end
	end
	if (respawning(p) or spawnBatch) and not p.fresh then
		tool:Destroy()
		return
	end
	local e = { id = id, n = 1 }
	if not placeEntry(p, e) then
		toast(p, id, "Backpack is full")
		tool:Destroy()
		return
	end
	bindTool(p, e, tool)
	changed(p)
end

local function watchContainer(p, container)
	if not container then
		return
	end
	container.ChildAdded:Connect(function(child)
		if child:IsA("Tool") then
			foreignTool(p, child)
		end
	end)
	for _, child in ipairs(container:GetChildren()) do
		if child:IsA("Tool") then
			foreignTool(p, child)
		end
	end
end

local function decodeSaved(p, saved)
	local function fill(list, arr, size)
		for _, e in ipairs(type(arr) == "table" and arr or {}) do
			if type(e) == "table" and ITEMS[e.id] and type(e.i) == "number" and e.i >= 1 and e.i <= size and not list[e.i] and type(e.n) == "number" and e.n >= 1 then
				list[e.i] = { id = e.id, n = math.floor(e.n), d = type(e.d) == "number" and e.d or nil }
			end
		end
	end
	fill(p.bp, saved.bp, BP)
	fill(p.hb, saved.hb, HB)
	for _, e in ipairs(type(saved.hb) == "table" and saved.hb or {}) do
		if type(e) == "table" and ITEMS[e.id] and type(e.i) == "number" and e.i > HB and type(e.n) == "number" and e.n >= 1 then
			local placed = false
			for _, spot in ipairs({ { p.bp, BP }, { p.hb, HB } }) do
				for i = 1, spot[2] do
					if not placed and not spot[1][i] then
						spot[1][i] = { id = e.id, n = math.floor(e.n), d = type(e.d) == "number" and e.d or nil }
						placed = true
					end
				end
			end
		end
	end
	for _, e in ipairs(type(saved.worn) == "table" and saved.worn or {}) do
		if type(e) == "table" and WEARABLE[e.s] and ITEMS[e.id] and ITEMS[e.id].Wear == e.s then
			p.worn[e.s] = { id = e.id, n = 1, d = type(e.d) == "number" and e.d or nil }
		end
	end
end

local function saveBlob(p)
	local function pack(list, size)
		local out = {}
		for i = 1, size do
			local e = list[i]
			if e and not isLoose(e.id) then
				table.insert(out, { i = i, id = e.id, n = e.n, d = e.d })
			end
		end
		return out
	end
	local worn = {}
	for _, slot in ipairs(Shared.WEAR_SLOTS) do
		local e = p.worn[slot]
		if e then
			table.insert(worn, { s = slot, id = e.id, d = e.d })
		end
	end
	local bp, hb = pack(p.bp, BP), pack(p.hb, HB)
	if p.started and p.queue[1] then
		local recipe = Shared.findRecipe(p.queue[1].id)
		for _, mat in ipairs(recipe and recipe.mats or {}) do
			table.insert(bp, { i = 0, id = mat[1], n = mat[2] })
		end
	end
	return { bp = bp, hb = hb, worn = worn }
end

local function refundInto(blob)
	local extra = {}
	local kept = {}
	for _, e in ipairs(blob.bp) do
		if e.i == 0 then
			table.insert(extra, e)
		else
			table.insert(kept, e)
		end
	end
	blob.bp = kept
	for _, mat in ipairs(extra) do
		local done = false
		for _, list in ipairs({ blob.bp, blob.hb }) do
			for _, e in ipairs(list) do
				if not done and e.id == mat.id and not (ITEMS[e.id].Durability or ITEMS[e.id].Tool) then
					e.n += mat.n
					done = true
				end
			end
		end
		if not done then
			local used = {}
			for _, e in ipairs(blob.bp) do
				used[e.i] = true
			end
			for i = 1, BP do
				if not used[i] then
					table.insert(blob.bp, { i = i, id = mat.id, n = mat.n })
					break
				end
			end
		end
	end
	return blob
end

local function save(p, releasing)
	if not store or p.noSave or not p.loaded then
		return
	end
	local key = "u_" .. p.player.UserId
	local blob = refundInto(saveBlob(p))
	for attempt = 1, 3 do
		local ok = pcall(function()
			store:UpdateAsync(key, function(old)
				if type(old) == "table" and old.lock and old.lock.job ~= game.JobId and os.time() - (old.lock.t or 0) < LOCK_STALE then
					return nil
				end
				blob.lock = (not releasing) and { job = game.JobId, t = os.time() } or nil
				return blob
			end)
		end)
		if ok then
			p.dirty = false
			return
		end
		task.wait(attempt)
	end
end

local function load(p)
	if not store then
		return nil, true
	end
	local key = "u_" .. p.player.UserId
	for attempt = 1, 6 do
		local result, lockedOut = nil, false
		local ok = pcall(function()
			store:UpdateAsync(key, function(old)
				if type(old) == "table" and old.lock and old.lock.job ~= game.JobId and os.time() - (old.lock.t or 0) < LOCK_STALE then
					lockedOut = true
					return nil
				end
				local blob = type(old) == "table" and old or {}
				blob.lock = { job = game.JobId, t = os.time() }
				result = blob
				return blob
			end)
		end)
		if ok and not lockedOut then
			return result, false
		end
		if p.gone then
			return nil, false
		end
		task.wait(lockedOut and 5 or attempt)
	end
	return nil, true
end

local function setupPlayer(player)
	local p = {
		player = player,
		bp = {},
		hb = {},
		worn = {},
		defs = {},
		looseSlot = {},
		pending = {},
		v = 0,
		loaded = false,
		noSave = false,
		fresh = false,
		dirty = false,
		gone = false,
		respawnUntil = math.huge,
		queue = {},
		started = false,
		startAt = 0,
		done = 0,
		lastId = nil,
		lastTotal = 0,
		bucket = 40,
		bucketAt = os.clock(),
		storage = nil,
	}
	data[player] = p

	player.ChildAdded:Connect(function(child)
		if child:IsA("Backpack") then
			watchContainer(p, child)
		end
	end)
	watchContainer(p, player:FindFirstChildOfClass("Backpack"))

	local function onCharacter(character)
		p.respawnUntil = os.clock() + RESPAWN_WINDOW
		watchContainer(p, character)
		local humanoid = character:WaitForChild("Humanoid", 10)
		if humanoid then
			local lastHealth, lastMax, maxAt = humanoid.Health, humanoid.MaxHealth, 0
			humanoid.HealthChanged:Connect(function(health)
				if humanoid.MaxHealth ~= lastMax then
					lastMax, maxAt = humanoid.MaxHealth, os.clock()
				end
				local lost = lastHealth - health
				lastHealth = health
				if lost > 0 and health > 0 and os.clock() - maxAt > 0.2 and not p.gone then
					armorWear(p, lost)
				end
			end)
			humanoid.Died:Connect(function()
				p.respawnUntil = math.huge
				closeStorage(p)
				if dropOnDeath then
					dropOnDeath(p, character)
				end
			end)
		end
		task.delay(RESPAWN_WINDOW + 0.1, function()
			if p.gone or player.Character ~= character then
				return
			end
			if p.loaded then
				for _, id in ipairs(SPAWN_WITH) do
					if countOf(p, id) == 0 then
						addItem(p, id, 1, nil, true)
					end
				end
			end
			p.fresh = false
			ensureTools(p)
			changed(p)
		end)
	end
	player.CharacterAdded:Connect(onCharacter)
	player.CharacterRemoving:Connect(function()
		p.respawnUntil = math.huge
		closeStorage(p, true)
	end)
	if player.Character then
		task.spawn(onCharacter, player.Character)
	end

	task.spawn(function()
		local saved, failed = nil, false
		if SAVING then
			saved, failed = load(p)
		end
		if p.gone then
			return
		end
		if failed and SAVING then
			p.noSave = true
		end
		if saved and (saved.bp or saved.hb or saved.worn) then
			decodeSaved(p, saved)
		else
			p.fresh = true
			if IS_STUDIO or START_ITEMS_LIVE then
				for _, item in ipairs(Shared.START_ITEMS) do
					addItem(p, item[1], item[2], nil, true)
				end
			end
		end
		for _, id in ipairs(INFINITE_IDS) do
			if INFINITE[id] then
				addItem(p, id, math.max(INFINITE_AMOUNT - countOf(p, id), 0), nil, true)
			end
		end
		for _, id in ipairs(SPAWN_WITH) do
			if countOf(p, id) == 0 then
				addItem(p, id, 1, nil, true)
			end
		end
		p.loaded = true
		local pending = p.pending
		p.pending = {}
		for _, tool in ipairs(pending) do
			if tool.Parent then
				foreignTool(p, tool, true)
			end
		end
		if not respawning(p) then
			p.fresh = false
			ensureTools(p)
		end
		changed(p)
	end)
end

local function decodeArea(arr, size)
	if type(arr) ~= "table" then
		return nil
	end
	local list, count = {}, 0
	for _, e in ipairs(arr) do
		count += 1
		if count > size or type(e) ~= "table" then
			return nil
		end
		local i, id, n = e.i, e.id, e.n
		if type(i) ~= "number" or i % 1 ~= 0 or i < 1 or i > size or list[i] then
			return nil
		end
		if type(id) ~= "string" or type(n) ~= "number" or n % 1 ~= 0 or n < 1 or n > MAX_COUNT then
			return nil
		end
		list[i] = { id = id, n = n }
	end
	return list
end

local function decodeWornArea(arr)
	if type(arr) ~= "table" then
		return nil
	end
	local worn, count = {}, 0
	for _, e in ipairs(arr) do
		count += 1
		if count > #Shared.WEAR_SLOTS or type(e) ~= "table" then
			return nil
		end
		if type(e.s) ~= "string" or not WEARABLE[e.s] or worn[e.s] or type(e.id) ~= "string" or e.n ~= 1 then
			return nil
		end
		worn[e.s] = { id = e.id, n = 1 }
	end
	return worn
end

local function submit(p, payload)
	if type(payload) ~= "table" or payload.v ~= p.v then
		return false
	end
	local st = p.storage
	local withStorage = payload.st ~= nil
	if withStorage then
		if not st or payload.sid ~= st.id or payload.sv ~= st.v then
			return false
		end
		if not inRange(p, st) then
			closeStorage(p)
			return false
		end
	end
	local newBp = decodeArea(payload.bp, BP)
	local newHb = decodeArea(payload.hb, HB)
	local newWorn = decodeWornArea(payload.worn)
	local newSt = withStorage and decodeArea(payload.st, st.size) or nil
	if not newBp or not newHb or not newWorn or (withStorage and not newSt) then
		return false
	end

	local oldUnique = {}
	local oldTotals = {}
	local function addOld(areaName, list, keyOf)
		for k, e in pairs(list) do
			if isUnique(p, e.id) then
				oldUnique[e.id] = oldUnique[e.id] or {}
				table.insert(oldUnique[e.id], { e = e, area = areaName, k = k, used = false })
			else
				oldTotals[e.id] = (oldTotals[e.id] or 0) + e.n
				oldTotals[e.id .. "#max"] = math.max(oldTotals[e.id .. "#max"] or 0, e.n)
			end
		end
	end
	addOld("bp", p.bp)
	addOld("hb", p.hb)
	addOld("worn", p.worn)
	if withStorage then
		addOld("st", st.items)
	end

	local newTotals = {}
	local pendingUnique = {}
	local function check(areaName, list)
		for k, e in pairs(list) do
			local def = defOf(p, e.id)
			if not def then
				return false
			end
			if areaName == "worn" and def.Wear ~= k then
				return false
			end
			if isLoose(e.id) and areaName ~= "bp" and areaName ~= "hb" then
				return false
			end
			if isUnique(p, e.id) then
				if not isLoose(e.id) and e.n ~= 1 then
					return false
				end
				table.insert(pendingUnique, { e = e, area = areaName, k = k })
			else
				if def.Stack and e.n > def.Stack and e.n > (oldTotals[e.id .. "#max"] or 0) then
					return false
				end
				newTotals[e.id] = (newTotals[e.id] or 0) + e.n
			end
		end
		return true
	end
	if not (check("bp", newBp) and check("hb", newHb) and check("worn", newWorn) and (not withStorage or check("st", newSt))) then
		return false
	end
	if withStorage and st.kind ~= "LootBag" then
		for k, e in pairs(newSt) do
			local old = st.items[k]
			if e.n > (st.cap or Shared.STACK_MAX) and not isUnique(p, e.id) and not (old and old.id == e.id and e.n <= old.n) then
				return false
			end
			if st.only and (k == st.slot) ~= (e.id == st.only) and not (old and old.id == e.id) then
				return false
			end
		end
	end
	for id, n in pairs(newTotals) do
		if n > (oldTotals[id] or 0) then
			return false
		end
	end
	if withStorage and st.accept then
		local had, has = {}, {}
		for _, e in pairs(st.items) do
			had[e.id] = (had[e.id] or 0) + e.n
		end
		for _, e in pairs(newSt) do
			has[e.id] = (has[e.id] or 0) + e.n
		end
		for id, n in pairs(has) do
			if not st.accept[id] and n > (had[id] or 0) then
				return false
			end
		end
	end

	for _, pass in ipairs({ true, false }) do
		for _, item in ipairs(pendingUnique) do
			if not item.match then
				for _, old in ipairs(oldUnique[item.e.id] or {}) do
					if not old.used and (not pass or (old.area == item.area and old.k == item.k)) then
						old.used = true
						item.match = old
						break
					end
				end
			end
		end
	end
	for _, item in ipairs(pendingUnique) do
		if not item.match then
			return false
		end
		if isLoose(item.e.id) and item.e.n ~= item.match.e.n then
			return false
		end
	end
	for id, list in pairs(oldUnique) do
		if isLoose(id) then
			for _, old in ipairs(list) do
				if not old.used then
					return false
				end
			end
		end
	end

	local spoilLeft, spoilMixed = {}, {}
	do
		local now = os.time()
		local pool = {}
		for _, side in ipairs({ { "bp", p.bp }, { "hb", p.hb }, { "st", withStorage and st.items or {} } }) do
			for k, e in pairs(side[2]) do
				local life = ITEMS[e.id] and ITEMS[e.id].Spoil
				if life then
					pool[e.id] = pool[e.id] or {}
					table.insert(pool[e.id], { n = e.n, d = e.d or now + life, a = side[1], k = k })
				end
			end
		end
		local wants = {}
		for _, side in ipairs({ { "bp", newBp }, { "hb", newHb }, { "st", newSt or {} } }) do
			for k, e in pairs(side[2]) do
				if pool[e.id] then
					local w = { e = e, a = side[1], got = 0, sum = 0, from = 0 }
					for _, b in ipairs(pool[e.id]) do
						if b.a == w.a and b.k == k and b.n > 0 then
							local take = math.min(b.n, e.n)
							b.n -= take
							w.got += take
							w.sum += take * b.d
							w.from += 1
						end
					end
					table.insert(wants, w)
				end
			end
		end
		for _, w in ipairs(wants) do
			local list = pool[w.e.id]
			table.sort(list, function(x, y)
				return x.d < y.d
			end)
			for _, b in ipairs(list) do
				if w.got >= w.e.n then
					break
				end
				if b.n > 0 then
					local take = math.min(b.n, w.e.n - w.got)
					b.n -= take
					w.got += take
					w.sum += take * b.d
					w.from += 1
				end
			end
			w.e.d = w.got > 0 and w.sum / w.got or nil
			if w.from > 1 then
				spoilMixed[w.a] = true
			end
		end
		for id, list in pairs(pool) do
			local n, sum = 0, 0
			for _, b in ipairs(list) do
				n += b.n
				sum += b.n * b.d
			end
			if n > 0 then
				spoilLeft[id] = sum / n
			end
		end
	end

	local keepTools = {}
	for _, item in ipairs(pendingUnique) do
		local old = item.match.e
		item.e.d = old.d
		if (item.area == "bp" or item.area == "hb") and alive(old.t) then
			item.e.t = old.t
			keepTools[old.t] = true
		end
	end
	for _, list in pairs(oldUnique) do
		for _, old in ipairs(list) do
			local t = old.e.t
			if alive(t) and not keepTools[t] then
				old.e.t = nil
				t:Destroy()
			end
		end
	end

	local feed = {}
	for _, side in ipairs({ { -1, p.bp, p.hb, p.worn }, { 1, newBp, newHb, newWorn } }) do
		for k = 2, 4 do
			for _, e in pairs(side[k]) do
				feed[e.id] = (feed[e.id] or 0) + e.n * side[1]
			end
		end
	end
	for id, n in pairs(feed) do
		if n == 0 then
			feed[id] = nil
		end
	end
	p.feed = next(feed) and feed or nil
	p.bp, p.hb, p.worn = newBp, newHb, newWorn
	setWorn(p)
	p.v += 1
	p.dirty = true
	if withStorage then
		local before = encodeList(st.items, st.size)
		local after = encodeList(newSt, st.size)
		local same = #before == #after
		if same then
			for i, a in ipairs(before) do
				local b = after[i]
				if a.i ~= b.i or a.id ~= b.id or a.n ~= b.n then
					same = false
					break
				end
			end
		end
		st.items = newSt
		if not same then
			st.by = p.player
			st.v += 1
			pushStorage(st, p)
			bagInfo(st)
		end
		if st.kind == "LootBag" and next(newSt) == nil and st.model then
			task.defer(function()
				if st.model then
					st.model:Destroy()
				end
			end)
		end
	end
	if payload.drop == true then
		local lost = {}
		for id, n in pairs(oldTotals) do
			local left = n - (newTotals[id] or 0)
			if left > 0 and ITEMS[id] then
				table.insert(lost, { id = id, n = left, d = spoilLeft[id] })
			end
		end
		for _, list in pairs(oldUnique) do
			for _, old in ipairs(list) do
				if not old.used then
					table.insert(lost, { id = old.e.id, n = old.e.n, d = old.e.d })
				end
			end
		end
		if #lost > 0 and dropBag then
			task.spawn(dropBag, p, lost, payload.aim, payload.from)
		end
	end
	ensureTools(p)
	if spoilMixed.st and withStorage then
		remote:FireClient(p.player, "storage", storageData(st))
	end
	if spoilMixed.bp or spoilMixed.hb then
		task.defer(sendState, p)
	end
	return true
end

local function sendAck(p)
	local refs = {}
	for _, area in ipairs({ { p.bp, "bp" }, { p.hb, "hb" } }) do
		for i, e in pairs(area[1]) do
			if alive(e.t) then
				table.insert(refs, { a = area[2], i = i, t = e.t })
			end
		end
	end
	local feed = p.feed
	p.feed = nil
	remote:FireClient(p.player, "ack", { v = p.v, refs = refs, feed = feed })
end

local function reserved(p)
	local need = {}
	for index, job in ipairs(p.queue) do
		local units = job.count - ((index == 1 and p.started) and 1 or 0)
		local recipe = Shared.findRecipe(job.id)
		for _, mat in ipairs(recipe and recipe.mats or {}) do
			need[mat[1]] = (need[mat[1]] or 0) + mat[2] * units
		end
	end
	return need
end

local function sendCraft(p)
	remote:FireClient(p.player, "craft", craftState(p))
end

local function nearTable(p)
	local character = p.player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	local placed = workspace:FindFirstChild("Deployables")
	if not root or not placed then
		return false
	end
	for _, model in ipairs(placed:GetChildren()) do
		if model:GetAttribute("Deployable") == "CraftingTable" and ((model:GetBoundingBox()).Position - root.Position).Magnitude <= STORAGE_RANGE then
			return true
		end
	end
	return false
end

local function craft(p, id, amount)
	if type(id) ~= "string" or type(amount) ~= "number" or amount % 1 ~= 0 or amount < 1 or amount > 50 then
		return
	end
	local recipe = Shared.findRecipe(id)
	if not recipe or not recipe.mats then
		return
	end
	if recipe.table and not IS_STUDIO and not nearTable(p) then
		toast(p, id, "Stand at a crafting table")
		sendCraft(p)
		return
	end
	local last = p.queue[#p.queue]
	if not ((last and last.id == id) or #p.queue < Shared.QUEUE_MAX) then
		return
	end
	local need = reserved(p)
	for _, mat in ipairs(recipe.mats) do
		if countOf(p, mat[1]) - (need[mat[1]] or 0) < mat[2] * amount then
			sendCraft(p)
			return
		end
	end
	if last and last.id == id then
		last.count += amount
		last.total += amount
	else
		table.insert(p.queue, { id = id, count = amount, total = amount })
	end
	sendCraft(p)
end

local function clearQueue(p)
	if #p.queue == 0 then
		return
	end
	if p.started then
		local recipe = Shared.findRecipe(p.queue[1].id)
		local left = {}
		for _, mat in ipairs(recipe and recipe.mats or {}) do
			if not addItem(p, mat[1], mat[2]) then
				table.insert(left, { id = mat[1], n = mat[2] })
			end
		end
		p.started = false
		if #left > 0 then
			dropBag(p, left)
		end
	end
	p.queue = {}
	changed(p)
	sendCraft(p)
end

local function stepCraft(p)
	local job = p.queue[1]
	if not job or not p.loaded then
		return
	end
	local recipe = Shared.findRecipe(job.id)
	if not p.started then
		local ok = recipe and recipe.mats ~= nil
		for _, mat in ipairs(recipe and recipe.mats or {}) do
			if countOf(p, mat[1]) < mat[2] then
				ok = false
				break
			end
		end
		if ok then
			for _, mat in ipairs(recipe.mats) do
				removeCount(p, mat[1], mat[2])
			end
			p.started = true
			p.startAt = os.clock()
		else
			table.remove(p.queue, 1)
		end
		changed(p)
		return
	end
	if os.clock() - p.startAt < (Shared.CRAFT_TIME[job.id] or 3) then
		return
	end
	if not addItem(p, job.id, 1) then
		if os.clock() - (p.fullToast or 0) > 3 then
			p.fullToast = os.clock()
			toast(p, job.id, "Backpack is full")
		end
		return
	end
	p.started = false
	job.count -= 1
	p.done += 1
	p.lastId = job.id
	p.lastTotal = job.total
	if job.count <= 0 then
		table.remove(p.queue, 1)
	end
	ensureTools(p)
	changed(p)
end

local function storageFor(p, id)
	if type(id) ~= "string" then
		return nil
	end
	local kind = id:match("^test:(%a+)$")
	if not kind or not STORAGE_SIZES[kind] or not (IS_STUDIO or TEST_STORAGE_LIVE) then
		return nil
	end
	local key = "test:" .. kind .. ":" .. p.player.UserId
	local st = storages[key]
	if not st then
		st = { id = key, kind = kind, size = STORAGE_SIZES[kind], items = {}, v = 0, viewers = {} }
		storages[key] = st
	end
	return st
end

local worldCount = 0
local bagCount = 0
local spawnBag

local function watchGone(st)
	st.model.Destroying:Connect(function()
		for viewer in pairs(st.viewers) do
			local vp = data[viewer]
			if vp then
				closeStorage(vp)
			end
		end
		storages[st.id] = nil
		if st.kind ~= "LootBag" and next(st.items) then
			local list = {}
			for i = 1, st.size do
				if st.items[i] then
					table.insert(list, st.items[i])
				end
			end
			st.items = {}
			spawnBag(st.model:GetPivot().Position, list)
		end
		st.model = nil
	end)
end

local function setupWorldStorage(model)
	local kind = model:GetAttribute("Storage")
	if type(kind) ~= "string" or not STORAGE_SIZES[kind] or model:GetAttribute("StorageReady") then
		return
	end
	local part = model.PrimaryPart or model:FindFirstChildWhichIsA("BasePart", true)
	if not part then
		return
	end
	model:SetAttribute("StorageReady", true)
	worldCount += 1
	local st = { id = "w:" .. worldCount, kind = kind, size = STORAGE_SIZES[kind], items = {}, v = 0, viewers = {}, model = model }
	storages[st.id] = st
	local prompt = Instance.new("ProximityPrompt")
	prompt.ActionText = "Open"
	prompt.ObjectText = kind == "Vault" and "Vault" or kind == "Barrel" and "Storage Barrel" or kind == "Large" and "Large Storage" or "Small Storage"
	prompt.HoldDuration = 0
	prompt.MaxActivationDistance = 10
	prompt.RequiresLineOfSight = false
	prompt.Parent = part
	prompt.Triggered:Connect(function(player)
		local p = data[player]
		if p and p.loaded and inRange(p, st) then
			openStorage(p, st)
		end
	end)
	watchGone(st)
end

for _, d in ipairs(workspace:GetDescendants()) do
	if d:IsA("Model") and d:GetAttribute("Storage") then
		setupWorldStorage(d)
	end
end
workspace.DescendantAdded:Connect(function(d)
	if d:IsA("Model") and d:GetAttribute("Storage") then
		setupWorldStorage(d)
	end
end)

local groundParams = RaycastParams.new()
groundParams.FilterType = Enum.RaycastFilterType.Include
local throwParams = RaycastParams.new()
throwParams.FilterType = Enum.RaycastFilterType.Exclude
throwParams.RespectCanCollide = true
local THROW_RANGE = 9
local BAG_MERGE = 6
local BAG_MAX = 48

local function loosen(bag, part, throw, ghost)
	for _, d in ipairs(bag:GetDescendants()) do
		if d:IsA("BasePart") then
			if d ~= part then
				local weld = Instance.new("WeldConstraint")
				weld.Part0, weld.Part1 = part, d
				weld.Parent = part
				d.Massless = true
			end
			d.CanCollide = d == part and not ghost
			d.CanQuery = not ghost
			d.CanTouch = false
			d.Anchored = false
		end
	end
	part.CustomPhysicalProperties = PhysicalProperties.new(2, 1, 0, 100, 100)
	pcall(part.SetNetworkOwner, part, throw and throw.player or nil)
	if throw then
		local sounds = require(ReplicatedStorage:WaitForChild("WorldSound"))
		sounds.play(throw.from, sounds.IDS.whoosh, 0.45, 1.25, 40)
		task.delay(throw.t, function()
			sounds.play(throw.to, sounds.IDS.land, 0.75, 1, 40)
		end)
		part.AssemblyLinearVelocity = throw.vel
		part.AssemblyAngularVelocity = Vector3.new(math.random() - 0.5, math.random() - 0.5, math.random() - 0.5) * 6
		task.delay(throw.t + 1, function()
			if part.Parent then
				pcall(part.SetNetworkOwner, part, nil)
				if (part.Position - throw.to).Magnitude > 10 then
					part.AssemblyLinearVelocity = Vector3.zero
					bag:PivotTo(CFrame.new(throw.to))
				end
			end
		end)
	end
end

function spawnBag(position, list, dropper, throw, box)
	local template = folder:FindFirstChild(box and "LootBox" or "LootBag")
	if not template or #list == 0 then
		return
	end
	local items = {}
	for i, e in ipairs(list) do
		items[i] = { id = e.id, n = e.n, d = e.d }
	end
	local buildings = workspace:FindFirstChild("Buildings")
	groundParams.FilterDescendantsInstances = buildings and { workspace.Terrain, buildings } or { workspace.Terrain }
	local hit = workspace:Raycast(position + Vector3.new(0, 3, 0), Vector3.new(0, -60, 0), groundParams)
	local ground = hit and hit.Position + Vector3.new(0, 0.8, 0) or position
	local bag = template:Clone()
	bag:PivotTo(CFrame.new(throw and throw.from or ground) * CFrame.Angles(0, math.random() * math.pi * 2, 0))
	local part = bag.PrimaryPart or bag:FindFirstChildWhichIsA("BasePart", true)
	if not part then
		bag:Destroy()
		return
	end
	bagCount += 1
	local st = { id = "b:" .. bagCount, kind = "LootBag", size = #items, items = items, v = 0, viewers = {}, model = bag, accept = {}, dropper = dropper, title = box and "Loot Box" or nil }
	storages[st.id] = st
	bag:SetAttribute("LootName", st.title)
	bagInfo(st)
	local prompt = Instance.new("ProximityPrompt")
	prompt.ActionText = "Open"
	prompt.ObjectText = box and "Loot Box" or "Loot Bag"
	prompt.HoldDuration = 0
	prompt.MaxActivationDistance = 10
	prompt.RequiresLineOfSight = false
	prompt.Parent = part
	prompt.Triggered:Connect(function(player)
		local p = data[player]
		if p and p.loaded and inRange(p, st) then
			openStorage(p, st)
		end
	end)
	bag.Parent = workspace
	loosen(bag, part, throw)
	watchGone(st)
	st.expires = os.clock() + LOOT_BAG_TIME
	bag:SetAttribute("Expires", workspace:GetServerTimeNow() + LOOT_BAG_TIME)
	task.spawn(function()
		while st.model and os.clock() < st.expires do
			task.wait(st.expires - os.clock())
		end
		if st.model then
			st.model:Destroy()
		end
	end)
end

function dropBag(p, list, aim, origin)
	local character = p.player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if not root then
		return
	end
	local look = root.CFrame.LookVector * Vector3.new(1, 0, 1)
	look = look.Magnitude > 0.01 and look.Unit or Vector3.zAxis
	if typeof(aim) ~= "Vector3" or aim ~= aim or aim.Magnitude < 0.5 or aim.Magnitude > 1.5 then
		aim = look
	end
	aim = aim.Unit
	local flat = aim * Vector3.new(1, 0, 1)
	look = flat.Magnitude > 0.1 and flat.Unit or look
	throwParams.FilterDescendantsInstances = { character }
	local base = root.Position
	if typeof(origin) == "Vector3" and origin == origin and Vector3.new(origin.X - base.X, 0, origin.Z - base.Z).Magnitude < 10 and math.abs(origin.Y - base.Y) < 6 and not workspace:Raycast(base, origin - base, throwParams) then
		base = origin
	end
	local vel = root.AssemblyLinearVelocity * Vector3.new(1, 0, 1)
	vel = vel.Magnitude > 30 and vel.Unit * 30 or vel
	local lag = vel * math.clamp(p.player:GetNetworkPing() * 2, 0, 0.35)
	if workspace:Raycast(base, lag, throwParams) then
		lag = Vector3.zero
	end
	local eye = base + Vector3.new(0, 1.5, 0)
	local hit = workspace:Raycast(eye, aim * THROW_RANGE, throwParams)
	local to = hit and hit.Position + hit.Normal * 0.6 or eye + aim * THROW_RANGE
	local short = 3 + vel.Magnitude * 0.25 - (to - (eye + lag + vel * 0.4)):Dot(look)
	if short > 0 then
		to += look * short
		local wall = workspace:Raycast(eye, to - eye, throwParams)
		to = wall and wall.Position - (to - eye).Unit * 0.6 or to
	end
	local ground = workspace:Raycast(to + Vector3.new(0, 1, 0), Vector3.new(0, -60, 0), throwParams)
	to = (ground and ground.Position or to) + Vector3.new(0, 0.8, 0)
	local hand = base + lag + Vector3.new(0, 1, 0)
	local block = workspace:Raycast(hand, look * 1.4, throwParams)
	local from = block and block.Position - look * 0.5 or hand + look * 1.4
	local t = math.clamp(0.25 + (to - from).Magnitude * 0.02, 0.3, 0.45)
	local throw = { from = from, vel = (to - from) / t + Vector3.new(0, workspace.Gravity * t / 2, 0), to = to, t = t, player = p.player }
	local best, bestD = nil, BAG_MERGE
	for _, st in pairs(storages) do
		if st.kind == "LootBag" and not st.title and st.model and next(st.viewers) == nil and st.size < BAG_MAX then
			local pos = (st.model:GetBoundingBox()).Position
			local dist = Vector3.new(pos.X - to.X, 0, pos.Z - to.Z).Magnitude
			if dist <= bestD and math.abs(pos.Y - to.Y) < 4 then
				best, bestD = st, dist
			end
		end
	end
	if best then
		local st = best
		for _, e in ipairs(list) do
			local def = ITEMS[e.id]
			local same = nil
			if def and not (def.Tool or def.Durability or def.Wear) then
				for i = 1, st.size do
					if st.items[i] and st.items[i].id == e.id then
						same = st.items[i]
						break
					end
				end
			end
			if same then
				spoilMix(same, e.n, e.d)
				same.n += e.n
			else
				local i = 1
				while st.items[i] do
					i += 1
				end
				st.items[i] = { id = e.id, n = e.n, d = e.d }
				st.size = math.max(st.size, i)
			end
		end
		st.v += 1
		bagInfo(st)
		st.expires = os.clock() + LOOT_BAG_TIME
		st.model:SetAttribute("Expires", workspace:GetServerTimeNow() + LOOT_BAG_TIME)
		local at = (st.model:GetBoundingBox()).Position
		t = math.clamp(0.25 + (at - from).Magnitude * 0.02, 0.3, 0.45)
		throw = { from = from, vel = (at - from) / t + Vector3.new(0, workspace.Gravity * t / 2, 0), to = at, t = t, player = p.player }
		local template = folder:FindFirstChild("LootBag")
		local ghost = template and template:Clone()
		local part = ghost and (ghost.PrimaryPart or ghost:FindFirstChildWhichIsA("BasePart", true))
		if part then
			ghost:PivotTo(CFrame.new(from))
			ghost.Parent = workspace
			loosen(ghost, part, throw, true)
			task.delay(t, function()
				ghost:Destroy()
			end)
		end
		return
	end
	spawnBag(to, list, p.player.UserId, throw)
end

function dropOnDeath(p, character)
	if not p.loaded or p.gone then
		return
	end
	local root = character:FindFirstChild("HumanoidRootPart")
	if not root then
		return
	end
	local list = {}
	for _, area in ipairs({ { p.hb, HB }, { p.bp, BP } }) do
		for i = 1, area[2] do
			local e = area[1][i]
			if e and not isLoose(e.id) then
				area[1][i] = nil
				local t = e.t
				e.t = nil
				if alive(t) then
					t:Destroy()
				end
				table.insert(list, e)
			end
		end
	end
	for _, slot in ipairs(Shared.WEAR_SLOTS) do
		local e = p.worn[slot]
		if e then
			p.worn[slot] = nil
			table.insert(list, e)
		end
	end
	if #list == 0 then
		return
	end
	changed(p)
	spawnBag(root.Position, list, nil, nil, true)
end

local standArmor = {}

local function useStand(player, model, only)
	local p = data[player]
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if not p or p.gone or not p.loaded or respawning(p) or not root or (root.Position - model:GetPivot().Position).Magnitude > 14 then
		return false
	end
	local a = standArmor[model]
	if not a then
		a = {}
		standArmor[model] = a
		model.Destroying:Connect(function()
			local list = {}
			for _, slot in ipairs(Shared.WEAR_SLOTS) do
				if a[slot] then
					table.insert(list, a[slot])
				end
			end
			table.clear(a)
			spawnBag(model:GetPivot().Position, list)
		end)
	end
	local e = p.holdSlot and p.hb[p.holdSlot]
	local wear = e and ITEMS[e.id] and ITEMS[e.id].Wear
	local moved
	if wear and character:GetAttribute("HeldItem") == e.id then
		p.hb[p.holdSlot] = a[wear]
		a[wear] = e
		moved = e.id
	elseif next(a) then
		for _, slot in ipairs(Shared.WEAR_SLOTS) do
			local x = a[slot]
			if x and (only == nil or only == slot) then
				if not addItem(p, x.id, 1, x.d) then
					toast(p, x.id, "Backpack is full")
					break
				end
				a[slot] = nil
				moved = moved or x.id
			end
		end
	else
		return false
	end
	local worn = {}
	for _, slot in ipairs(Shared.WEAR_SLOTS) do
		if a[slot] then
			table.insert(worn, a[slot].id)
		end
	end
	model:SetAttribute("Worn", table.concat(worn, ","))
	local eq = moved and Shared.EQUIP_SOUNDS[ITEMS[moved].Equip or ""]
	if eq then
		require(ReplicatedStorage:WaitForChild("WorldSound")).play(model:GetPivot().Position + Vector3.new(0, 3, 0), eq, 0.8, 1, 35)
	end
	changed(p)
	return true
end

local stationApi = Instance.new("BindableFunction")
stationApi.Name = "StationApi"
stationApi.OnInvoke = function(command, a, b, c, d, e)
	if command == "add" then
		if typeof(a) ~= "Instance" or not a:IsA("Model") or type(b) ~= "string" or type(c) ~= "number" then
			return nil
		end
		worldCount += 1
		local accept = nil
		if type(d) == "table" then
			accept = {}
			for _, id in ipairs(d) do
				accept[id] = true
			end
		end
		local st = { id = "w:" .. worldCount, kind = b, size = c, items = {}, v = 0, viewers = {}, model = a, accept = accept, cap = type(e) == "table" and e.cap or nil, slot = type(e) == "table" and e.slot or nil, only = type(e) == "table" and e.only or nil }
		storages[st.id] = st
		watchGone(st)
		return st.id
	end
	if command == "holds" then
		if standArmor[a] and next(standArmor[a]) then
			return true
		end
		for _, s in pairs(storages) do
			if s.model == a and next(s.items) then
				return true
			end
		end
		return false
	end
	local st = storages[a]
	if not st then
		return nil
	end
	if command == "open" then
		local p = data[b]
		if p and p.loaded and not p.gone and inRange(p, st) then
			openStorage(p, st)
			return true
		end
		return false
	elseif command == "get" then
		return encodeList(st.items, st.size)
	elseif command == "set" then
		local items = {}
		for _, e in ipairs(type(b) == "table" and b or {}) do
			local i, n = tonumber(e.i), tonumber(e.n)
			if i and n and n >= 1 and i >= 1 and i <= st.size and ITEMS[e.id] then
				items[i] = { id = e.id, n = math.floor(n), d = e.d }
			end
		end
		st.items = items
		st.v += 1
		if c ~= nil then
			st.state = c
		end
		pushStorage(st)
		return true
	elseif command == "state" then
		st.state = b
		for viewer in pairs(st.viewers) do
			local vp = data[viewer]
			if vp and not vp.gone then
				remote:FireClient(viewer, "stationState", st.id, b)
			end
		end
		return true
	elseif command == "by" then
		return st.by and st.by.Parent and st.by or nil
	elseif command == "viewers" then
		local n = 0
		for _ in pairs(st.viewers) do
			n += 1
		end
		return n
	end
	return nil
end
stationApi.Parent = game:GetService("ServerStorage")

local function allow(p)
	local now = os.clock()
	p.bucket = math.min(40, p.bucket + (now - p.bucketAt) * 20)
	p.bucketAt = now
	if p.bucket < 1 then
		return false
	end
	p.bucket -= 1
	return true
end

local api = Instance.new("BindableFunction")
api.Name = "InventoryApi"
api.OnInvoke = function(command, player, id, amount)
	local p = data[player]
	if not p or p.gone or not p.loaded or type(id) ~= "string" or not ITEMS[id] then
		return false
	end
	if command == "count" then
		return countOf(p, id)
	end
	if command == "room" then
		local cap = ITEMS[id].Stack or math.huge
		local room = 0
		for _, area in ipairs({ { p.bp, BP }, { p.hb, HB } }) do
			for i = 1, area[2] do
				local e = area[1][i]
				room += e and (e.id == id and math.max(0, cap - e.n) or 0) or cap
			end
		end
		return room
	end
	if command == "swap" then
		local to = type(amount) == "string" and ITEMS[amount]
		local tool = player.Character and player.Character:FindFirstChildOfClass("Tool")
		local e = tool and findEntryByTool(p, tool)
		if not (to and to.Tool and e and e.id == id) then
			return false
		end
		e.id = amount
		tool.Name = to.Tool
		changed(p)
		return true
	end
	amount = tonumber(amount)
	if not amount or amount % 1 ~= 0 or amount < 1 or amount > MAX_COUNT then
		return false
	end
	if command == "take" then
		if countOf(p, id) < amount then
			return false
		end
		removeCount(p, id, amount)
		if INFINITE[id] then
			remote:FireClient(p.player, "feed", id, -amount)
		end
		changed(p)
		return true
	elseif command == "give" or command == "giveOrBag" then
		if addItem(p, id, amount) then
			ensureTools(p)
			changed(p)
			return true
		end
		toast(p, id, "Backpack is full")
		local root = command == "giveOrBag" and player.Character and player.Character:FindFirstChild("HumanoidRootPart")
		if root then
			spawnBag(root.Position, { { id = id, n = amount } })
		end
		return false
	end
	return false
end
api.Parent = game:GetService("ServerStorage")

local function stopWrap(p, token)
	if token and p.wrap ~= token then
		return
	end
	local character = p.wrap and p.wrap.character
	if character and character:GetAttribute("Bandaging") == p.wrap.stamp then
		character:SetAttribute("Bandaging", nil)
	end
	p.wrap = nil
end

local function heldBandage(p)
	local e = p.holdSlot and p.hb[p.holdSlot]
	return e and e.id == "bandage" and e.n >= 1 and e or nil
end

local function wrap(p)
	local player = p.player
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if p.wrap or not humanoid or humanoid.Sit or not heldBandage(p) or not BandagePose.canUse(player, character) then
		return
	end
	local token = { character = character, stamp = workspace:GetServerTimeNow() }
	p.wrap = token
	character:SetAttribute("Bandaging", token.stamp)
	task.delay(BandagePose.HEAL_AT, function()
		local e = heldBandage(p)
		if p.wrap ~= token or p.gone or not e or player.Character ~= character or humanoid.Health <= 0 or player:GetAttribute("Sleeping") then
			stopWrap(p, token)
			return
		end
		e.n -= 1
		if e.n <= 0 then
			p.hb[p.holdSlot] = nil
		end
		changed(p)
		for _ = 1, 10 do
			if humanoid.Health <= 0 or humanoid.Parent == nil then
				break
			end
			humanoid.Health = math.min(humanoid.MaxHealth, humanoid.Health + BandagePose.HEAL / 10)
			task.wait(0.1)
		end
	end)
	task.delay(BandagePose.TIME, function()
		stopWrap(p, token)
	end)
end

local Meal = { Pose = require(ReplicatedStorage:WaitForChild("EatPose")) }

function Meal.stop(p, token)
	if token and p.eat ~= token then
		return
	end
	local character = p.eat and p.eat.character
	if character and character:GetAttribute("Eating") == p.eat.stamp then
		character:SetAttribute("Eating", nil)
	end
	p.eat = nil
end

function Meal.held(p)
	local e = p.holdSlot and p.hb[p.holdSlot]
	return e and Meal.Pose.FOODS[e.id] and e.n >= 1 and e or nil
end

function Meal.eat(p)
	local player = p.player
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	local first = Meal.held(p)
	if p.eat or p.wrap or not humanoid or not first or Meal.Pose.FOODS[first.id].fill or character:GetAttribute("HeldItem") ~= first.id
		or not Meal.Pose.canUse(player, character, first.id) then
		return
	end
	local id, slot = first.id, p.holdSlot
	local token = { character = character, stamp = workspace:GetServerTimeNow() }
	p.eat = token
	character:SetAttribute("Eating", token.stamp)
	task.delay(Meal.Pose.AT, function()
		local e = Meal.held(p)
		if p.eat ~= token or p.gone or not e or e.id ~= id or p.holdSlot ~= slot or player.Character ~= character
			or humanoid.Health <= 0 or player:GetAttribute("Sleeping") then
			Meal.stop(p, token)
			return
		end
		local food = Meal.Pose.FOODS[id]
		e.n -= 1
		if e.n <= 0 then
			p.hb[slot] = food.leaves and { id = food.leaves, n = 1 } or nil
		elseif food.leaves and not addItem(p, food.leaves, 1) then
			local root = character:FindFirstChild("HumanoidRootPart")
			if root then
				spawnBag(root.Position, { { id = food.leaves, n = 1 } })
			end
		end
		changed(p)
		local feed = game:GetService("ServerStorage"):FindFirstChild("VitalsFeed")
		if feed then
			feed:Fire(player, food.hunger or 0, food.thirst or 0, food.health or 0)
		end
	end)
	task.delay(Meal.Pose.TIME, function()
		Meal.stop(p, token)
	end)
end

function Meal.water(point)
	local region = Region3.new(point - Vector3.new(2, 4, 2), point + Vector3.new(2, 2, 2)):ExpandToGrid(4)
	local ok, materials, occupancy = pcall(function()
		return workspace.Terrain:ReadVoxels(region, 4)
	end)
	if not ok then
		return false
	end
	for x = 1, #materials do
		for y = 1, #materials[x] do
			for z = 1, #materials[x][y] do
				if occupancy[x][y][z] > 0 and materials[x][y][z] == Enum.Material.Water then
					return true
				end
			end
		end
	end
	return false
end

function Meal.splash(point)
	local holder = Instance.new("Attachment")
	holder.WorldPosition = point
	holder.Parent = workspace.Terrain
	local s = Instance.new("Sound")
	s.SoundId = "rbxassetid://132465816704865"
	s.Volume = 0.4
	s.PlaybackSpeed = 1.3
	s.RollOffMinDistance = 5
	s.RollOffMaxDistance = 40
	s.Parent = holder
	s:Play()
	task.delay(3, holder.Destroy, holder)
end

function Meal.fill(p, point)
	local player = p.player
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	local head = character and character:FindFirstChild("Head")
	local first = Meal.held(p)
	local fill = Meal.Pose.FILL
	if p.eat or p.wrap or not humanoid or not head or not first or first.id ~= fill.FROM
		or character:GetAttribute("HeldItem") ~= first.id or not Meal.Pose.canUse(player, character, first.id)
		or typeof(point) ~= "Vector3" or point ~= point or (point - head.Position).Magnitude > fill.REACH + 3
		or not Meal.water(point) then
		return
	end
	local slot = p.holdSlot
	local token = { character = character, stamp = workspace:GetServerTimeNow() }
	p.eat = token
	character:SetAttribute("Eating", token.stamp)
	task.delay(fill.AT, function()
		local e = Meal.held(p)
		if p.eat ~= token or p.gone or not e or e.id ~= fill.FROM or p.holdSlot ~= slot or player.Character ~= character
			or humanoid.Health <= 0 or player:GetAttribute("Sleeping") then
			Meal.stop(p, token)
			return
		end
		e.n -= 1
		if e.n <= 0 then
			p.hb[slot] = { id = fill.TO, n = 1 }
		elseif not addItem(p, fill.TO, 1) then
			e.n += 1
		end
		changed(p)
		Meal.splash(point)
	end)
	task.delay(fill.TIME, function()
		Meal.stop(p, token)
	end)
end

remote.OnServerEvent:Connect(function(player, command, a, b)
	local p = data[player]
	if not p or p.gone or not allow(p) then
		return
	end
	if command == "ready" then
		if p.loaded then
			ensureTools(p)
			sendState(p)
		end
	elseif not p.loaded then
		return
	elseif command == "submit" then
		if submit(p, a) then
			sendAck(p)
		else
			sendState(p, true)
			if p.storage then
				remote:FireClient(player, "storage", storageData(p.storage))
			end
		end
	elseif command == "stand" then
		local deployables = workspace:FindFirstChild("Deployables")
		if typeof(a) == "Instance" and deployables and a.Parent == deployables and a:GetAttribute("Deployable") == "ArmorStand" and not a:GetAttribute("Raft") and (b == nil or WEARABLE[b] == true) then
			useStand(player, a, b)
		end
	elseif command == "hold" then
		local slot = type(a) == "number" and a >= 1 and a <= HB and a % 1 == 0 and a or nil
		if slot ~= p.holdSlot then
			stopWrap(p)
			Meal.stop(p)
		end
		p.holdSlot = slot
		held(p)
	elseif command == "bandage" then
		wrap(p)
	elseif command == "eat" then
		Meal.eat(p)
	elseif command == "fill" then
		Meal.fill(p, a)
	elseif command == "craft" then
		craft(p, a, b)
	elseif command == "clear" then
		clearQueue(p)
	elseif command == "openStorage" then
		local st = storageFor(p, a)
		if st then
			openStorage(p, st)
		end
	elseif command == "closeStorage" then
		if a == nil or (p.storage and p.storage.id == a) then
			closeStorage(p, true)
		end
	end
end)

Players.PlayerAdded:Connect(setupPlayer)
for _, player in ipairs(Players:GetPlayers()) do
	task.spawn(setupPlayer, player)
end

Players.PlayerRemoving:Connect(function(player)
	local p = data[player]
	if not p then
		return
	end
	closeStorage(p, true)
	p.gone = true
	save(p, true)
	data[player] = nil
	for key, st in pairs(storages) do
		if key:match(":" .. player.UserId .. "$") then
			storages[key] = nil
		end
	end
end)

game:BindToClose(function()
	if not store then
		return
	end
	local left = 0
	for _, p in pairs(data) do
		left += 1
		task.spawn(function()
			save(p, true)
			left -= 1
		end)
	end
	local start = os.clock()
	while left > 0 and os.clock() - start < 25 do
		task.wait(0.2)
	end
end)

task.spawn(function()
	while true do
		task.wait(AUTOSAVE_TIME)
		for _, p in pairs(data) do
			if p.dirty and p.loaded and not p.gone then
				task.spawn(save, p, false)
			end
		end
	end
end)

local rangeClock = 0
RunService.Heartbeat:Connect(function(dt)
	for _, p in pairs(data) do
		if #p.queue > 0 then
			stepCraft(p)
		end
	end
	rangeClock += dt
	if rangeClock >= 0.5 then
		rangeClock = 0
		for _, p in pairs(data) do
			if p.storage and not inRange(p, p.storage) then
				closeStorage(p)
			end
		end
	end
end)

task.spawn(function()
	local last = os.clock()
	while true do
		task.wait(1)
		local now, dt = os.time(), os.clock() - last
		last = os.clock()
		local function rot(list, slow)
			local hit = false
			for _, e in pairs(list) do
				local life = ITEMS[e.id] and ITEMS[e.id].Spoil
				if life then
					if not e.d then
						e.d = now + life
						hit = true
					elseif slow then
						e.d += dt * (1 - 1 / slow)
					end
					if e.d <= now then
						e.id = e.id == "jerky" and "spoiled_jerky" or "spoiled_food"
						e.d = nil
						hit = true
					end
				end
			end
			return hit
		end
		for _, p in pairs(data) do
			if p.loaded and not p.gone then
				local a = rot(p.bp)
				local b = rot(p.hb)
				if a or b then
					changed(p)
				end
			end
		end
		for _, st in pairs(storages) do
			if rot(st.items, Shared.PRESERVE[st.kind]) then
				st.v += 1
				pushStorage(st)
				bagInfo(st)
			end
		end
	end
end)
