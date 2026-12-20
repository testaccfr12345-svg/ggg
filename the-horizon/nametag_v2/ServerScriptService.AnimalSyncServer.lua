-- AnimalSyncServer (Script, ServerScriptService) - UPDATE 140, 2026-12-06
-- One screen runs each animal species and the others show what it shows (ReplicatedStorage.AnimalSync). Here:
--   * every animal is numbered (attributes SyncId / SyncSpecies / SyncHome, tag SyncAnimal): the species brains' tags,
--     the models with a Life / Swim script, the fish (SKM_Fish)
--   * who runs each species (ReplicatedStorage.AnimalSyncNet attribute Owner_<species> = UserId): the player with the
--     most of it around them; another player takes it over after having clearly more for 3 s, or at once when the
--     owner leaves
--   * the owner's packets go on to the players near the animal; its sounds / Doing to the players who can hear / see it;
--     its hits on another player to that player's screen (which reports them as its own - the usual checks)
local Players = game:GetService("Players")
local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local TAG = "SyncAnimal"
local BRAIN_TAGS = { "Chimp", "Cow", "Buffalo", "Reindeer", "Deer", "Hippo", "Lion", "Tiger", "Boar", "Pig", "Panda", "Bear",
	"Giraffe", "Elephant", "Wolf", "Starfish", "Shark", "Orca", "Hen", "Pigeon", "Whale", "Eagle" }
local RELAY_RANGE = 800 -- studs: players further off than this from an animal get none of its packets
local STRIKE_RANGE = 120 -- studs: an animal's hit on a player this close to where it last was

local net = ReplicatedStorage:FindFirstChild("AnimalSyncNet") or Instance.new("Folder")
net.Name = "AnimalSyncNet"
local stateRemote = net:FindFirstChild("State") or Instance.new("UnreliableRemoteEvent")
stateRemote.Name = "State"
stateRemote.Parent = net
local eventRemote = net:FindFirstChild("Event") or Instance.new("RemoteEvent")
eventRemote.Name = "Event"
eventRemote.Parent = net
net.Parent = ReplicatedStorage

local reg = {} -- [id] = { model, species, pos }
local idOf = {} -- [model] = id
local species = {} -- [name] = { ids = { [id] = true }, owner = Player?, pending = 0, cand = nil }
local nextId = 0

local function rootOf(model)
	local r = model:FindFirstChild("RootPart") or model:FindFirstChild("fish")
	if r and r:IsA("BasePart") then
		return r
	end
	return model.PrimaryPart or model:FindFirstChildWhichIsA("BasePart")
end

local function register(model, name)
	if idOf[model] or not model:IsA("Model") or not model:IsDescendantOf(workspace) then
		return
	end
	local root = rootOf(model)
	if not root then
		return
	end
	nextId += 1
	if nextId > 65000 then
		nextId = 1
	end
	local id = nextId
	idOf[model] = id
	local pos = root.Position
	reg[id] = { model = model, species = name, pos = pos }
	species[name] = species[name] or { ids = {}, pending = 0 }
	species[name].ids[id] = true
	-- (where it was placed: its home is the one its script works out the first time it starts there - "home" below)
	model:SetAttribute("SyncPlaced", pos)
	model:SetAttribute("SyncId", id)
	model:SetAttribute("SyncSpecies", name)
	CollectionService:AddTag(model, TAG)
	-- (killed: AnimalHealth keeps it in ServerStorage and puts it back at its home later - the same animal, the same id;
	-- out of the world it counts for no one)
	model.AncestryChanged:Connect(function()
		if model:IsDescendantOf(workspace) then
			if not reg[id] then
				local r = rootOf(model)
				reg[id] = { model = model, species = name, pos = r and r.Position or model:GetPivot().Position }
				species[name].ids[id] = true
			end
		elseif reg[id] then
			reg[id] = nil
			species[name].ids[id] = nil
		end
	end)
end

-- the brains' animals
for _, tag in ipairs(BRAIN_TAGS) do
	for _, m in ipairs(CollectionService:GetTagged(tag)) do
		register(m, tag)
	end
	CollectionService:GetInstanceAddedSignal(tag):Connect(function(m)
		task.defer(register, m, tag)
	end)
end
-- the models with their own Life / Swim script (run on the screens: RunContext Client), and the fish
local function lifeScript(s)
	if s:IsA("Script") and s.RunContext == Enum.RunContext.Client and s.Enabled and (s.Name:match("Life$") or s.Name:match("Swim$"))
		and s.Name ~= "FishSwim" and s.Parent and s.Parent:IsA("Model") then
		register(s.Parent, s.Name)
	end
end
local function fish(m)
	if m:IsA("Model") and m.Name == "SKM_Fish" and m.Parent == workspace then
		register(m, "Fish")
	end
end
for _, d in ipairs(workspace:GetDescendants()) do
	lifeScript(d)
end
for _, m in ipairs(workspace:GetChildren()) do
	fish(m)
end
workspace.DescendantAdded:Connect(function(d)
	if d:IsA("Script") then
		task.defer(lifeScript, d)
	end
end)
workspace.ChildAdded:Connect(function(m)
	task.defer(fish, m)
end)

-- ============================================================================================
-- who runs each species
-- ============================================================================================
local function weight(d)
	return d < 150 and 1 or d < 300 and 0.5 or d < 700 and 0.1 or 0
end
local function pickOwners()
	local roots = {}
	for _, p in ipairs(Players:GetPlayers()) do
		local r = p.Character and p.Character:FindFirstChild("HumanoidRootPart")
		roots[p] = r and r.Position or nil
	end
	for name, s in pairs(species) do
		local scores = {}
		local best, bestScore = nil, -1
		for _, p in ipairs(Players:GetPlayers()) do
			local at = roots[p]
			local sc = 0
			if at then
				for id in pairs(s.ids) do
					local e = reg[id]
					if e then
						sc += weight((e.pos - at).Magnitude)
					end
				end
			end
			scores[p] = sc
			if sc > bestScore then
				best, bestScore = p, sc
			end
		end
		local cur = s.owner
		if not cur or cur.Parent ~= Players then
			s.owner = best
			s.pending = 0
		elseif best and best ~= cur and bestScore > (scores[cur] or 0) + 0.99 then
			s.pending = s.cand == best and s.pending + 1 or 1
			s.cand = best
			if s.pending >= 3 then
				s.owner = best
				s.pending = 0
			end
		else
			s.pending = 0
		end
		local uid = s.owner and s.owner.UserId or 0
		if net:GetAttribute("Owner_" .. name) ~= uid then
			net:SetAttribute("Owner_" .. name, uid)
		end
	end
end
Players.PlayerRemoving:Connect(function()
	task.defer(pickOwners)
end)
task.spawn(function()
	while true do
		pcall(pickOwners)
		task.wait(1)
	end
end)

local positions = Instance.new("BindableFunction")
positions.Name = "AnimalPositions"
positions.Parent = game:GetService("ServerStorage")
positions.OnInvoke = function()
	local list = {}
	for _, e in pairs(reg) do
		if e.model.Parent then
			table.insert(list, { model = e.model, pos = e.pos, species = e.species })
		end
	end
	return list
end

local function ownerOf(id)
	local e = reg[id]
	return e and species[e.species] and species[e.species].owner, e
end
local function playersNear(pos, range, except)
	local list = {}
	for _, p in ipairs(Players:GetPlayers()) do
		if p ~= except then
			local r = p.Character and p.Character:FindFirstChild("HumanoidRootPart")
			if r and (r.Position - pos).Magnitude < range then
				table.insert(list, p)
			end
		end
	end
	return list
end

-- ============================================================================================
-- the owner's packets / events
-- ============================================================================================
local budget = {} -- [player] = { t, n }
local function allow(player, max)
	local now = os.clock()
	local b = budget[player]
	if not b or now - b.t >= 1 then
		b = { t = now, n = 0 }
		budget[player] = b
	end
	b.n += 1
	return b.n <= max
end
Players.PlayerRemoving:Connect(function(p)
	budget[p] = nil
end)

local function finite(v)
	return v == v and math.abs(v) < 1e6
end
stateRemote.OnServerEvent:Connect(function(player, b)
	if typeof(b) ~= "buffer" or buffer.len(b) < 15 or buffer.len(b) > 900 or not allow(player, 900) then
		return
	end
	local kind = buffer.readu8(b, 0)
	local owner, e = ownerOf(buffer.readu16(b, 1))
	if owner ~= player or not e then
		return
	end
	local at = kind == 1 and 11 or 3
	if buffer.len(b) < at + 12 then
		return
	end
	local x, y, z = buffer.readf32(b, at), buffer.readf32(b, at + 4), buffer.readf32(b, at + 8)
	if not (finite(x) and finite(y) and finite(z)) then
		return
	end
	e.pos = Vector3.new(x, y, z)
	if kind == 1 then
		for _, p in ipairs(playersNear(e.pos, RELAY_RANGE, player)) do
			stateRemote:FireClient(p, b)
		end
	end
end)

eventRemote.OnServerEvent:Connect(function(player, kind, id, ...)
	if type(kind) ~= "string" or not allow(player, 120) then
		return
	end
	if kind == "home" then
		-- (an animal's home, as its script worked it out starting where it was placed - from any screen, once)
		local e = reg[id]
		local v = ...
		local placed = e and e.model:GetAttribute("SyncPlaced")
		if e and typeof(v) == "Vector3" and typeof(placed) == "Vector3" and e.model:GetAttribute("SyncHome") == nil
			and Vector2.new(v.X - placed.X, v.Z - placed.Z).Magnitude < 3 and math.abs(v.Y - placed.Y) < 25 then
			e.model:SetAttribute("SyncHome", v)
		end
		return
	end
	if kind == "strike" then
		-- (id = the player hit, then the animal's RemoteEvent and its arguments)
		local victim, remote = id, ...
		if typeof(victim) ~= "Instance" or not victim:IsA("Player") or victim.Parent ~= Players or victim == player then
			return
		end
		if typeof(remote) ~= "Instance" or not remote:IsA("RemoteEvent") then
			return
		end
		local model = remote:FindFirstAncestorWhichIsA("Model")
		while model and not idOf[model] do
			model = model.Parent and model.Parent:FindFirstAncestorWhichIsA("Model")
		end
		local mid = model and idOf[model]
		local owner, e = ownerOf(mid or -1)
		local r = victim.Character and victim.Character:FindFirstChild("HumanoidRootPart")
		if owner ~= player or not e or not r or (r.Position - e.pos).Magnitude > STRIKE_RANGE then
			return
		end
		eventRemote:FireClient(victim, "strike", ...)
		return
	end
	if kind == "knock" then
		-- (that hit's shove: id = the player hit, then its velocity and how - only from a screen running an animal close to
		-- them, never harder than any animal shoves)
		local victim, v, how = id, ...
		if typeof(victim) ~= "Instance" or not victim:IsA("Player") or victim.Parent ~= Players or victim == player
			or typeof(v) ~= "Vector3" or v ~= v or v.Magnitude > 120 then
			return
		end
		if not (how == nil or how == "jump" or (type(how) == "number" and how > 0 and how <= 2)) then
			return
		end
		local r = victim.Character and victim.Character:FindFirstChild("HumanoidRootPart")
		if not r then
			return
		end
		for _, e in pairs(reg) do
			local s = species[e.species]
			if s and s.owner == player and (r.Position - e.pos).Magnitude <= STRIKE_RANGE then
				eventRemote:FireClient(victim, "knock", v, how)
				return
			end
		end
		return
	end
	if type(id) ~= "number" then
		return
	end
	local owner, e = ownerOf(id)
	if owner ~= player or not e then
		return
	end
	if kind == "sound" then
		local slot, soundId, offset, volume, speed, timePos, rmin, rmax, looped = ...
		if type(slot) ~= "number" or type(soundId) ~= "string" or #soundId > 200 or typeof(offset) ~= "Vector3" or offset.Magnitude > 100 then
			return
		end
		local range = math.clamp(tonumber(rmax) or 100, 10, 600) + 30
		for _, p in ipairs(playersNear(e.pos, range, player)) do
			eventRemote:FireClient(p, "sound", id, slot, soundId, offset, volume, speed, timePos, rmin, rmax, looped)
		end
	elseif kind == "stop" then
		local slot = ...
		if type(slot) == "number" then
			for _, p in ipairs(playersNear(e.pos, 630, player)) do
				eventRemote:FireClient(p, "stop", id, slot)
			end
		end
	elseif kind == "doing" then
		local v = ...
		if type(v) == "string" and #v <= 60 then
			e.doing = v
			for _, p in ipairs(playersNear(e.pos, RELAY_RANGE, player)) do
				eventRemote:FireClient(p, "doing", id, v)
			end
		end
	end
end)