-- AnimalSync (ModuleScript, ReplicatedStorage) - UPDATE 140, 2026-12-06
-- (user video 17_46_19: "the animals on my screen are on location A for the other player the animal is on location B and
-- when they die they show wherever the player kills them so fix this ... MAKE SURE NOTHING LIKE IT IS IN THE GAME AT ALL")
-- Every animal's AI (the species brains, the Life / Swim scripts, FishBrain) used to run on every player's screen on its
-- own: each screen had its own animals, in their own places. Now ONE screen runs each species - its owner
-- (AnimalSyncServer picks the player with the most of that species around them, and hands it over when someone else
-- has more for a few seconds) - and sends what it shows to the others: the body's place, every bone's pose, the
-- colliders, its sounds and its Doing. Their screens show exactly that, smoothly (0.1 - 0.5 s behind, more far away).
-- A hit the owner's animal lands on another player goes to that player's own screen, which reports it as before (the
-- servers' checks unchanged). One player alone: nothing is sent.
-- Brains: their loop calls an animal's update only where M.owns(species); M.near() is how far the nearest player (or
-- this camera) is, for their LOD; M.onGain(species, fn) restarts them from where the animals now are when this screen
-- takes a species over. Life / Swim scripts and FishBrain: the same gate in their frame loop; restarted the same way.
-- Things the scripts make on the animal (colliders, sound attachments) are made with M.instances (their `Instance`),
-- so a restart can clear them (M.cleanLocal).
local RunService = game:GetService("RunService")
local Players = game:GetService("Players")
local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local M = {}
M.TAG = "SyncAnimal" -- (on every synced animal model, set by AnimalSyncServer with attributes SyncId / SyncSpecies)
M.LOCAL_TAG = "AnimalLocal" -- (on the things a script made on an animal on this screen)
M.NET = "AnimalSyncNet"
M.MAX_PACKET = 880

-- ============================================================================================
-- packing: a rotation in 4 bytes (the three smallest quaternion parts, 10 bits each - ~0.16 deg)
-- ============================================================================================
local SQ2 = math.sqrt(2)
local function quatOf(cf)
	local axis, angle = cf:ToAxisAngle()
	if angle ~= angle or axis.X ~= axis.X then
		return 0, 0, 0, 1
	end
	local h = angle * 0.5
	local s = math.sin(h)
	return axis.X * s, axis.Y * s, axis.Z * s, math.cos(h)
end
local function q10(v)
	return math.floor((math.clamp(v * SQ2, -1, 1) + 1) * 511.5 + 0.5)
end
function M.packRot(cf)
	local x, y, z, w = quatOf(cf)
	local ax, ay, az, aw = math.abs(x), math.abs(y), math.abs(z), math.abs(w)
	local a, b, c, i
	if aw >= ax and aw >= ay and aw >= az then
		i = 3
		if w < 0 then x, y, z = -x, -y, -z end
		a, b, c = x, y, z
	elseif ax >= ay and ax >= az then
		i = 0
		if x < 0 then y, z, w = -y, -z, -w end
		a, b, c = y, z, w
	elseif ay >= az then
		i = 1
		if y < 0 then x, z, w = -x, -z, -w end
		a, b, c = x, z, w
	else
		i = 2
		if z < 0 then x, y, w = -x, -y, -w end
		a, b, c = x, y, w
	end
	return bit32.bor(bit32.lshift(i, 30), bit32.lshift(q10(a), 20), bit32.lshift(q10(b), 10), q10(c))
end
function M.unpackRot(n, px, py, pz)
	local i = bit32.rshift(n, 30)
	local a = (bit32.band(bit32.rshift(n, 20), 1023) / 511.5 - 1) / SQ2
	local b = (bit32.band(bit32.rshift(n, 10), 1023) / 511.5 - 1) / SQ2
	local c = (bit32.band(n, 1023) / 511.5 - 1) / SQ2
	local d = math.sqrt(math.max(0, 1 - a * a - b * b - c * c))
	local x, y, z, w
	if i == 3 then
		x, y, z, w = a, b, c, d
	elseif i == 0 then
		x, y, z, w = d, a, b, c
	elseif i == 1 then
		x, y, z, w = a, d, b, c
	else
		x, y, z, w = a, b, d, c
	end
	return CFrame.new(px or 0, py or 0, pz or 0, x, y, z, w)
end
M.ID_ROT = M.packRot(CFrame.identity)
local function i16(v, scale)
	return math.clamp(math.floor(v * scale + 0.5), -32767, 32767)
end

-- ============================================================================================
-- an animal's parts: its root (the part its script moves), its bones, its colliders
-- ============================================================================================
local function rootOf(model)
	local r = model:FindFirstChild("RootPart") or model:FindFirstChild("fish")
	if r and r:IsA("BasePart") then
		return r
	end
	local best, most = nil, -1
	for _, p in ipairs(model:GetChildren()) do
		if p:IsA("BasePart") then
			local n = 0
			for _, d in ipairs(p:GetDescendants()) do
				if d:IsA("Bone") then
					n += 1
				end
			end
			if n > most then
				best, most = p, n
			end
		end
	end
	return best or model.PrimaryPart
end
M.rootOf = rootOf
-- (every bone, in the same order on every screen: by its path)
local function bonesOf(model)
	local list = {}
	for _, d in ipairs(model:GetDescendants()) do
		if d:IsA("Bone") then
			table.insert(list, d)
		end
	end
	local key = {}
	for _, b in ipairs(list) do
		key[b] = b:GetFullName()
	end
	table.sort(list, function(a, b)
		return key[a] < key[b]
	end)
	return list
end
local function collidersOf(model)
	local list = {}
	for _, d in ipairs(model:GetDescendants()) do
		if d:IsA("BasePart") and d.Name:sub(-8) == "Collider" then
			table.insert(list, d)
		end
	end
	table.sort(list, function(a, b)
		return a.Name < b.Name
	end)
	return list
end

-- the things a script makes on an animal: tagged, so a restart can clear them (`local Instance = AnimalSync.instances`)
M.instances = setmetatable({
	new = function(className, parent)
		local x = Instance.new(className)
		pcall(CollectionService.AddTag, CollectionService, x, M.LOCAL_TAG)
		if parent then
			x.Parent = parent
		end
		return x
	end,
}, { __index = Instance })
function M.cleanLocal(model)
	for _, d in ipairs(model:GetDescendants()) do
		if d.Parent and CollectionService:HasTag(d, M.LOCAL_TAG) then
			d:Destroy()
		end
	end
end

-- where it lives: the home its script worked out the first time it started where it was placed (sent to the server,
-- SyncHome) - the same after a restart on another screen, from wherever the animal is then. `start` = the script's
-- own start spot now (returned until that's known)
local net, stateRemote, eventRemote
local pendingHomes = {}
local function sendHome(id, start)
	if eventRemote then
		eventRemote:FireServer("home", id, start)
	else
		pendingHomes[id] = start
	end
end
function M.home(model, start)
	local h = model:GetAttribute("SyncHome")
	if typeof(h) == "Vector3" then
		return h
	end
	local placed = model:GetAttribute("SyncPlaced")
	local id = model:GetAttribute("SyncId")
	if typeof(start) == "Vector3" and typeof(placed) == "Vector3" and type(id) == "number"
		and Vector2.new(start.X - placed.X, start.Z - placed.Z).Magnitude < 3 then
		sendHome(id, start)
	end
	return start
end

-- ============================================================================================
-- CLIENT
-- ============================================================================================
local IS_CLIENT = RunService:IsClient()
local localPlayer = IS_CLIENT and Players.LocalPlayer or nil
local legacy = false -- (no AnimalSyncServer: every screen runs everything, as before)
local function getNet()
	if net or legacy then
		return net
	end
	net = ReplicatedStorage:FindFirstChild(M.NET)
	return net
end

-- this screen runs `species`
function M.owns(species)
	local n = getNet()
	if not n then
		return legacy
	end
	local owner = n:GetAttribute("Owner_" .. tostring(species))
	return owner ~= nil and localPlayer ~= nil and owner == localPlayer.UserId
end

-- how far the nearest player is from `pos` (or this camera, `camPos`) - the brains' LOD: the screen running a species
-- runs it as well for the animals round the other players
local playerRoots, rootsAt = {}, -1
local function refreshRoots()
	local t = os.clock()
	if t - rootsAt < 0.25 then
		return
	end
	rootsAt = t
	table.clear(playerRoots)
	for _, p in ipairs(Players:GetPlayers()) do
		local r = p.Character and p.Character:FindFirstChild("HumanoidRootPart")
		if r then
			table.insert(playerRoots, { player = p, root = r })
		end
	end
end
function M.near(pos, camPos)
	refreshRoots()
	local d = camPos and (pos - camPos).Magnitude or math.huge
	for _, e in ipairs(playerRoots) do
		local x = (e.root.Position - pos).Magnitude
		if x < d then
			d = x
		end
	end
	return d
end
-- the nearest OTHER player's distance (who would see it on their screen)
function M.otherNear(pos)
	refreshRoots()
	local d = math.huge
	for _, e in ipairs(playerRoots) do
		if e.player ~= localPlayer then
			local x = (e.root.Position - pos).Magnitude
			if x < d then
				d = x
			end
		end
	end
	return d
end

-- `fn` runs whenever this screen takes `species` over (the AI starts again from where its animals are now)
local gainFns = {}
function M.onGain(species, fn)
	gainFns[species] = gainFns[species] or {}
	table.insert(gainFns[species], fn)
end
-- (and for any species: fn(species))
local anyGainFns = {}
function M.onAnyGain(fn)
	table.insert(anyGainFns, fn)
end
-- every species (Owner_<species>) and whether this screen runs it
function M.species()
	local out = {}
	local n = getNet()
	for name in pairs(n and n:GetAttributes() or {}) do
		local s = name:match("^Owner_(.+)$")
		if s then
			out[s] = M.owns(s)
		end
	end
	return out
end

-- the owner's animal hits another player: that player's own screen sends `remote:FireServer(...)` (and shakes)
function M.strike(player, remote, ...)
	if eventRemote and typeof(player) == "Instance" and player:IsA("Player") and player ~= localPlayer then
		eventRemote:FireServer("strike", player, remote, ...)
	end
end
-- and the shove that hit gives them (their character moves on their own screen only): `how` nil = `velocity` added, "jump"
-- = their velocity set to it as they're thrown up, a number = knocked over that many seconds (velocity set) - each the
-- way the animal's script shoves its own screen's player
function M.knock(player, velocity, how)
	if eventRemote and typeof(player) == "Instance" and player:IsA("Player") and player ~= localPlayer and typeof(velocity) == "Vector3" then
		eventRemote:FireServer("knock", player, velocity, how)
	end
end

-- a short camera shake for a hit from an animal another screen runs
local trauma = 0
function M.shake(amount)
	trauma = math.min(1, trauma + (amount or 0.6))
end

-- ---- the animals this screen knows
local recs = {} -- [model] = rec
local byId = {} -- [id] = rec
local function register(model)
	if recs[model] or not model:IsA("Model") then
		return
	end
	local id = model:GetAttribute("SyncId")
	local species = model:GetAttribute("SyncSpecies")
	local root = rootOf(model)
	if type(id) ~= "number" or type(species) ~= "string" or not root then
		return
	end
	local rec = {
		model = model, id = id, species = species, root = root, bones = bonesOf(model), colliders = collidersOf(model),
		collidersAt = os.clock(),
		-- (the parts that move with the root as one, as the scripts move them)
		rigid = {},
		-- sending
		sentRot = {}, sentT = {}, lastSend = -1e9, lastKey = -1e9, lastBeat = -1e9, beatPos = nil,
		slotOf = {}, nextSlot = 0, soundConns = {},
		-- showing
		snaps = {}, curRot = {}, curT = {}, haveKey = false, lastT = -1e9, avgDt = 0.25, frame = 0,
		rxSounds = {},
	}
	for _, p in ipairs(model:GetDescendants()) do
		if p:IsA("BasePart") and p ~= root and p.Name:sub(-8) ~= "Collider" then
			table.insert(rec.rigid, { part = p, rel = root.CFrame:ToObjectSpace(p.CFrame) })
		end
	end
	recs[model] = rec
	byId[id] = rec
	model.AncestryChanged:Connect(function()
		if not model:IsDescendantOf(workspace) then
			recs[model] = nil
			if byId[id] == rec then
				byId[id] = nil
			end
			for _, c in ipairs(rec.soundConns) do
				c:Disconnect()
			end
		end
	end)
	-- (its sounds: the owner sends each one it plays; its Doing)
	local function watchSound(so)
		if not so:IsA("Sound") or rec.slotOf[so] then
			return
		end
		rec.nextSlot += 1
		rec.slotOf[so] = rec.nextSlot
		table.insert(rec.soundConns, so.Played:Connect(function()
			if eventRemote and M.owns(rec.species) and not CollectionService:HasTag(so, "AnimalSyncRx") then
				local parent = so.Parent
				local wp = (parent and parent:IsA("Attachment") and parent.WorldPosition) or (parent and parent:IsA("BasePart") and parent.Position)
					or rec.root.Position
				eventRemote:FireServer("sound", rec.id, rec.slotOf[so], so.SoundId, rec.root.CFrame:PointToObjectSpace(wp), so.Volume,
					so.PlaybackSpeed, so.TimePosition, so.RollOffMinDistance, so.RollOffMaxDistance, so.Looped)
			end
		end))
		table.insert(rec.soundConns, so.Stopped:Connect(function()
			if eventRemote and M.owns(rec.species) then
				eventRemote:FireServer("stop", rec.id, rec.slotOf[so])
			end
		end))
	end
	for _, d in ipairs(model:GetDescendants()) do
		watchSound(d)
	end
	table.insert(rec.soundConns, model.DescendantAdded:Connect(watchSound))
	table.insert(rec.soundConns, model:GetAttributeChangedSignal("Doing"):Connect(function()
		local v = model:GetAttribute("Doing")
		if eventRemote and M.owns(rec.species) and type(v) == "string" and rec.sentDoing ~= v then
			rec.sentDoing = v
			eventRemote:FireServer("doing", rec.id, v:sub(1, 60))
		end
	end))
end

-- ---- sending (the owner): its pose, as often as the nearest other player's distance asks
local function intervalFor(d)
	if d < 70 then
		return 0.1
	elseif d < 160 then
		return 0.2
	elseif d < 350 then
		return 0.4
	elseif d < 750 then
		return 1
	end
	return nil
end
local KEY_EVERY = 1.0 -- s: every bone in (a lost packet never leaves one wrong for long)
local BEAT_EVERY = 2.0 -- s: its place for the server when nobody else needs the pose
local BUDGET = 30000 -- bytes a second at most
local sentBytes, budgetAt = 0, 0
local wbuf = buffer.create(1200)
local function encode(rec, now, key)
	local root = rec.root
	local cf = root.CFrame
	local nb = #rec.bones
	if nb > 255 then
		return nil
	end
	local o = 0
	buffer.writeu8(wbuf, o, 1)
	buffer.writeu16(wbuf, o + 1, rec.id)
	buffer.writef64(wbuf, o + 3, now)
	buffer.writef32(wbuf, o + 11, cf.X)
	buffer.writef32(wbuf, o + 15, cf.Y)
	buffer.writef32(wbuf, o + 19, cf.Z)
	buffer.writeu32(wbuf, o + 23, M.packRot(cf))
	buffer.writeu8(wbuf, o + 27, nb)
	buffer.writeu8(wbuf, o + 28, key and 1 or 0)
	o = 29
	local maskLen = math.ceil(nb / 8)
	-- rotations: every one on a key packet, else only the ones that changed (a bit each)
	local rotMaskAt = o
	if not key then
		for k = 0, maskLen - 1 do
			buffer.writeu8(wbuf, rotMaskAt + k, 0)
		end
		o += maskLen
	end
	local changed = key
	for i, bone in ipairs(rec.bones) do
		local n = M.packRot(bone.Transform)
		if key or n ~= rec.sentRot[i] then
			if not key then
				local byte = rotMaskAt + (i - 1) // 8
				buffer.writeu8(wbuf, byte, bit32.bor(buffer.readu8(wbuf, byte), bit32.lshift(1, (i - 1) % 8)))
			end
			buffer.writeu32(wbuf, o, n)
			o += 4
			rec.sentRot[i] = n
			changed = true
		end
	end
	-- translations: on a key packet every one that isn't zero, else the ones that moved
	local tMaskAt = o
	for k = 0, maskLen - 1 do
		buffer.writeu8(wbuf, tMaskAt + k, 0)
	end
	o += maskLen
	for i, bone in ipairs(rec.bones) do
		local p = bone.Transform.Position
		local last = rec.sentT[i] or Vector3.zero
		if (key and p.Magnitude > 0.001) or (not key and (p - last).Magnitude > 0.002) then
			if o + 6 > M.MAX_PACKET - 140 then -- (room left for the colliders: 8 x 16 bytes)
				break
			end
			local byte = tMaskAt + (i - 1) // 8
			buffer.writeu8(wbuf, byte, bit32.bor(buffer.readu8(wbuf, byte), bit32.lshift(1, (i - 1) % 8)))
			buffer.writei16(wbuf, o, i16(p.X, 1000))
			buffer.writei16(wbuf, o + 2, i16(p.Y, 1000))
			buffer.writei16(wbuf, o + 4, i16(p.Z, 1000))
			o += 6
			rec.sentT[i] = p
			changed = true
		elseif key then
			rec.sentT[i] = p
		end
	end
	-- colliders (relative to the root)
	if os.clock() - rec.collidersAt > 2 then
		rec.colliders = collidersOf(rec.model)
		rec.collidersAt = os.clock()
	end
	local np = math.min(#rec.colliders, 8)
	buffer.writeu8(wbuf, o, np)
	o += 1
	for k = 1, np do
		local rel = cf:ToObjectSpace(rec.colliders[k].CFrame)
		buffer.writei16(wbuf, o, i16(rel.X, 200))
		buffer.writei16(wbuf, o + 2, i16(rel.Y, 200))
		buffer.writei16(wbuf, o + 4, i16(rel.Z, 200))
		buffer.writeu32(wbuf, o + 6, M.packRot(rel))
		-- (and its size: some change with the pose - lying down, rearing up)
		local sz = rec.colliders[k].Size
		buffer.writei16(wbuf, o + 10, i16(sz.X, 100))
		buffer.writei16(wbuf, o + 12, i16(sz.Y, 100))
		buffer.writei16(wbuf, o + 14, i16(sz.Z, 100))
		o += 16
	end
	local moved = not rec.sentCF or (rec.sentCF.Position - cf.Position).Magnitude > 0.01
		or rec.sentCF.LookVector:Dot(cf.LookVector) < 0.99999 or rec.sentCF.UpVector:Dot(cf.UpVector) < 0.99999
	if not (changed or moved) then
		return nil
	end
	rec.sentCF = cf
	local out = buffer.create(o)
	buffer.copy(out, 0, wbuf, 0, o)
	return out
end
local function beat(rec, now)
	local p = rec.root.Position
	if rec.beatPos and (rec.beatPos - p).Magnitude < 1 then
		return
	end
	rec.beatPos = p
	local b = buffer.create(15)
	buffer.writeu8(b, 0, 2)
	buffer.writeu16(b, 1, rec.id)
	buffer.writef32(b, 3, p.X)
	buffer.writef32(b, 7, p.Y)
	buffer.writef32(b, 11, p.Z)
	stateRemote:FireServer(b)
end
local function sendStep()
	local now = workspace:GetServerTimeNow()
	local t = os.clock()
	if t - budgetAt >= 1 then
		budgetAt = t
		sentBytes = 0
	end
	for _, rec in pairs(recs) do
		if M.owns(rec.species) and rec.root.Parent then
			local d = M.otherNear(rec.root.Position)
			local every = intervalFor(d)
			if every and sentBytes > BUDGET and d >= 70 then
				every *= 3
			end
			if every and t - rec.lastSend >= every then
				rec.lastSend = t
				local key = t - rec.lastKey >= KEY_EVERY
				local b = encode(rec, now, key)
				if b then
					if key then
						rec.lastKey = t
					end
					stateRemote:FireServer(b)
					sentBytes += buffer.len(b)
					rec.lastBeat = t
					rec.beatPos = rec.root.Position
				end
			elseif t - rec.lastBeat >= BEAT_EVERY then
				rec.lastBeat = t
				beat(rec, now)
			end
		end
	end
end

-- ---- showing (everyone else): the owner's packets, kept and played back a little behind, between two of them
local function decode(b)
	if buffer.len(b) < 30 or buffer.readu8(b, 0) ~= 1 then
		return
	end
	local rec = byId[buffer.readu16(b, 1)]
	if not rec or M.owns(rec.species) then
		return
	end
	local t = buffer.readf64(b, 3)
	if t <= rec.lastT then
		return -- (an old one, late)
	end
	local nb = buffer.readu8(b, 27)
	if nb ~= #rec.bones then
		rec.bones = bonesOf(rec.model)
		if nb ~= #rec.bones then
			return
		end
	end
	local key = buffer.readu8(b, 28) == 1
	if not key and not rec.haveKey then
		return -- (no whole pose yet to change)
	end
	local o = 29
	local maskLen = math.ceil(nb / 8)
	local rotMaskAt = o
	if not key then
		o += maskLen
	end
	for i = 1, nb do
		local has = key or bit32.btest(buffer.readu8(b, rotMaskAt + (i - 1) // 8), bit32.lshift(1, (i - 1) % 8))
		if has then
			rec.curRot[i] = buffer.readu32(b, o)
			o += 4
		end
	end
	local tMaskAt = o
	o += maskLen
	for i = 1, nb do
		if bit32.btest(buffer.readu8(b, tMaskAt + (i - 1) // 8), bit32.lshift(1, (i - 1) % 8)) then
			rec.curT[i] = Vector3.new(buffer.readi16(b, o) / 1000, buffer.readi16(b, o + 2) / 1000, buffer.readi16(b, o + 4) / 1000)
			o += 6
		elseif key then
			rec.curT[i] = Vector3.zero
		end
	end
	local parts, sizes = {}, {}
	local np = buffer.readu8(b, o)
	o += 1
	if buffer.len(b) < o + np * 16 then
		return
	end
	for k = 1, np do
		local x, y, z = buffer.readi16(b, o) / 200, buffer.readi16(b, o + 2) / 200, buffer.readi16(b, o + 4) / 200
		parts[k] = M.unpackRot(buffer.readu32(b, o + 6), x, y, z)
		sizes[k] = Vector3.new(buffer.readi16(b, o + 10) / 100, buffer.readi16(b, o + 12) / 100, buffer.readi16(b, o + 14) / 100)
		o += 16
	end
	rec.haveKey = true
	local bones = table.create(nb)
	for i = 1, nb do
		local p = rec.curT[i] or Vector3.zero
		bones[i] = M.unpackRot(rec.curRot[i] or M.ID_ROT, p.X, p.Y, p.Z)
	end
	local cf = M.unpackRot(buffer.readu32(b, 23), buffer.readf32(b, 11), buffer.readf32(b, 15), buffer.readf32(b, 19))
	if rec.lastT > 0 then
		rec.avgDt += (math.clamp(t - rec.lastT, 0.03, 3) - rec.avgDt) * 0.3
	end
	rec.lastT = t
	table.insert(rec.snaps, { t = t, cf = cf, bones = bones, parts = parts, sizes = sizes })
	if #rec.snaps > 6 then
		table.remove(rec.snaps, 1)
	end
end

local function showStep()
	local now = workspace:GetServerTimeNow()
	local camera = workspace.CurrentCamera
	local camPos = camera and camera.CFrame.Position or Vector3.zero
	for _, rec in pairs(recs) do
		local snaps = rec.snaps
		if #snaps > 0 and not M.owns(rec.species) and rec.root.Parent then
			rec.frame += 1
			if not rec.anchored then
				rec.anchored = true
				rec.root.Anchored = true
				for _, r in ipairs(rec.rigid) do
					r.part.Anchored = true
				end
			end
			local delay = math.clamp(rec.avgDt * 1.6 + 0.05, 0.12, 2)
			local rt = now - delay
			local a, b, k = snaps[1], snaps[1], 0
			if rt >= snaps[#snaps].t then
				a, b = snaps[#snaps], snaps[#snaps]
			elseif rt > snaps[1].t then
				for i = 1, #snaps - 1 do
					if rt >= snaps[i].t and rt < snaps[i + 1].t then
						a, b = snaps[i], snaps[i + 1]
						k = (rt - a.t) / math.max(b.t - a.t, 1e-3)
						break
					end
				end
			end
			-- (far off: the bones less often)
			local dist = (a.cf.Position - camPos).Magnitude
			local every = dist < 120 and 1 or dist < 300 and 2 or dist < 600 and 4 or 0
			local sameAsLast = rec.shownA == a and rec.shownB == b and rec.shownK == k
			if not sameAsLast then
				rec.shownA, rec.shownB, rec.shownK = a, b, k
				local cf = a.cf:Lerp(b.cf, k)
				rec.root.CFrame = cf
				for _, r in ipairs(rec.rigid) do
					if r.part.Parent then
						r.part.CFrame = cf * r.rel
					end
				end
				if os.clock() - rec.collidersAt > 2 then
					rec.colliders = collidersOf(rec.model)
					rec.collidersAt = os.clock()
				end
				for i, p in ipairs(rec.colliders) do
					local pa, pb = a.parts[i], b.parts[i]
					if pa then
						p.CFrame = cf * (pb and pa:Lerp(pb, k) or pa)
						local sz = (k < 0.5 or not b.sizes[i]) and a.sizes[i] or b.sizes[i]
						if sz and sz.X > 0.05 and sz.Y > 0.05 and sz.Z > 0.05 and p.Size ~= sz then
							p.Size = sz
						end
					end
				end
				if every > 0 and rec.frame % every == 0 then
					local ab, bb = a.bones, b.bones
					for i, bone in ipairs(rec.bones) do
						local x, y = ab[i], bb[i]
						if x then
							bone.Transform = (k > 0 and y) and x:Lerp(y, k) or x
						end
					end
				else
					rec.shownA = nil -- (bones still to catch up)
				end
			end
		end
	end
end

-- the owner's sounds, here
local function onSound(id, slot, soundId, offset, volume, speed, timePos, rmin, rmax, looped)
	local rec = byId[id]
	if not rec or M.owns(rec.species) or type(soundId) ~= "string" or typeof(offset) ~= "Vector3" then
		return
	end
	local s = rec.rxSounds[slot]
	if not s or not s.att.Parent then
		local att = M.instances.new("Attachment")
		att.Name = "SyncSound"
		att.Parent = rec.root
		local so = M.instances.new("Sound")
		CollectionService:AddTag(so, "AnimalSyncRx")
		so.RollOffMode = Enum.RollOffMode.LinearSquare
		so.Parent = att
		s = { att = att, so = so, token = 0 }
		rec.rxSounds[slot] = s
	end
	s.token += 1
	local so = s.so
	s.att.Position = offset
	so.SoundId = soundId
	so.Volume = tonumber(volume) or 0.5
	so.PlaybackSpeed = tonumber(speed) or 1
	so.RollOffMinDistance = tonumber(rmin) or 10
	so.RollOffMaxDistance = tonumber(rmax) or 100
	so.Looped = looped == true
	so.TimePosition = tonumber(timePos) or 0
	so:Play()
end
local function onStop(id, slot)
	local rec = byId[id]
	local s = rec and rec.rxSounds[slot]
	if s and s.so.IsPlaying then
		s.token += 1
		local token = s.token
		local so = s.so
		local v = so.Volume
		game:GetService("TweenService"):Create(so, TweenInfo.new(0.12), { Volume = 0 }):Play()
		task.delay(0.12, function()
			if s.token == token then
				so:Stop()
				so.Volume = v
			end
		end)
	end
end

local started = false
function M.startClient()
	if started or not IS_CLIENT then
		return
	end
	started = true
	net = ReplicatedStorage:WaitForChild(M.NET, 20)
	if not net then
		legacy = true -- (no AnimalSyncServer in this place: every screen runs every animal, as it used to)
		warn("AnimalSync: no " .. M.NET .. " - every screen runs its own animals")
		return
	end
	stateRemote = net:WaitForChild("State")
	eventRemote = net:WaitForChild("Event")
	for id, start in pairs(pendingHomes) do
		sendHome(id, start)
	end
	table.clear(pendingHomes)
	for _, m in ipairs(CollectionService:GetTagged(M.TAG)) do
		register(m)
	end
	CollectionService:GetInstanceAddedSignal(M.TAG):Connect(function(m)
		task.defer(register, m)
	end)
	-- (a model tagged before its attributes came)
	task.spawn(function()
		while true do
			task.wait(3)
			for _, m in ipairs(CollectionService:GetTagged(M.TAG)) do
				if not recs[m] and m:IsDescendantOf(workspace) then
					register(m)
				end
			end
		end
	end)
	stateRemote.OnClientEvent:Connect(function(b)
		if typeof(b) == "buffer" then
			decode(b)
		end
	end)
	eventRemote.OnClientEvent:Connect(function(kind, ...)
		if kind == "sound" then
			onSound(...)
		elseif kind == "stop" then
			onStop(...)
		elseif kind == "doing" then
			local id, v = ...
			local rec = byId[id]
			if rec and not M.owns(rec.species) and type(v) == "string" then
				rec.model:SetAttribute("Doing", v)
			end
		elseif kind == "strike" then
			-- (the owner's animal hit me: I send it as my own, as I would have)
			local remote, args = ..., table.pack(select(2, ...))
			if typeof(remote) == "Instance" and remote:IsA("RemoteEvent") then
				M.shake(0.8)
				remote:FireServer(table.unpack(args, 1, args.n))
			end
		elseif kind == "knock" then
			-- (and its shove on me)
			local v, how = ...
			local character = localPlayer.Character
			local root = character and character:FindFirstChild("HumanoidRootPart")
			local humanoid = character and character:FindFirstChildOfClass("Humanoid")
			if typeof(v) == "Vector3" and root and humanoid and humanoid.Health > 0 and not root.Anchored then
				if type(how) == "number" and how > 0 then
					humanoid.PlatformStand = true
					humanoid:ChangeState(Enum.HumanoidStateType.Physics)
					root.AssemblyLinearVelocity = v
					task.delay(math.min(how, 2), function()
						if humanoid.Parent and humanoid.Health > 0 then
							humanoid.PlatformStand = false
							humanoid:ChangeState(Enum.HumanoidStateType.Freefall)
						end
					end)
				elseif how == "jump" then
					humanoid:ChangeState(Enum.HumanoidStateType.Jumping)
					root.AssemblyLinearVelocity = v
				else
					root.AssemblyLinearVelocity += v
				end
			end
		end
	end)
	-- (who runs what: on taking a species over, its AI starts again from where its animals are)
	local was = {}
	local function check()
		for name, v in pairs(net:GetAttributes()) do
			local species = name:match("^Owner_(.+)$")
			if species then
				local mine = v == localPlayer.UserId
				if mine and not was[species] then
					was[species] = true
					for _, rec in pairs(recs) do
						if rec.species == species then
							table.clear(rec.snaps)
							rec.haveKey, rec.lastT = false, -1e9
						end
					end
					for _, fn in ipairs(gainFns[species] or {}) do
						task.spawn(fn)
					end
					for _, fn in ipairs(anyGainFns) do
						task.spawn(fn, species)
					end
				elseif not mine and was[species] then
					was[species] = nil
					for _, rec in pairs(recs) do
						if rec.species == species then
							rec.sentCF, rec.lastKey = nil, -1e9
							table.clear(rec.sentRot)
							table.clear(rec.sentT)
						end
					end
				end
			end
		end
	end
	net.AttributeChanged:Connect(check)
	check()
	RunService.PostSimulation:Connect(sendStep)
	RunService.PreRender:Connect(showStep)
	RunService:BindToRenderStep("AnimalSyncShake", Enum.RenderPriority.Camera.Value + 2, function(dt)
		if trauma > 0 then
			local camera = workspace.CurrentCamera
			local s = trauma * trauma
			local t = os.clock() * 25
			if camera then
				camera.CFrame *= CFrame.Angles(math.noise(t, 0) * s * math.rad(2), math.noise(0, t) * s * math.rad(2), math.noise(t, t) * s * math.rad(1))
			end
			trauma = math.max(0, trauma - dt * 2.5)
		end
	end)
end

return M