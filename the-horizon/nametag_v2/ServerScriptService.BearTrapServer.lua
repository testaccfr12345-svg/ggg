-- BearTrapServer (Script, ServerScriptService) - 2026-12-10, UPDATE 280
-- A placed Bear Trap (Workspace.Deployables, Deployable = "BearTrap") is armed (jaws open). Whatever steps in it
-- gets caught: the jaws snap shut and it is held there.
--   players            - SNAP_DAMAGE, then BLEED every BLEED_EVERY s while held (root anchored), character attribute
--                        Trapped; looking down and holding
--                        E for FREE_TIME s frees them (BearTrapClient: "hold" / "stop" / "free"), PRY_DAMAGE more
--   zombies / cavemen  - NPC_DAMAGE, held the same way
--   land animals       - held where they stand: model attribute TrapAt (BuildCover.step / keep pin them on the
--                        screen that runs them); their positions come from AnimalSyncServer (ServerStorage.AnimalPositions)
-- Anything still caught after HOLD s gets free. The jaws open again once the freed one has moved off the trap.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")
local RunService = game:GetService("RunService")
local CollectionService = game:GetService("CollectionService")

local HOLD = 300
local FREE_TIME = 4
local SNAP_DAMAGE = 25
local PRY_DAMAGE = 10
local NPC_DAMAGE = 25
local BLEED = 2
local BLEED_EVERY = 1
local ANIMAL_SNAP = 25
local ANIMAL_BLEED = 1
local ANIMAL_BLEED_EVERY = 2
local RADIUS = 1.7
local CLEAR = 3.2
local REARM_AFTER = 2
local ARM_DELAY = 1.5
local CLOSE_ANGLE = math.rad(84)
local SNAP_TIME = 0.07
local OPEN_TIME = 0.7
local SNAP_SOUND = "rbxassetid://101485619351203"
local OPEN_SOUND = "rbxassetid://122762496153697"
local NOT_CAUGHT = { "Elephant", "Snake", "Eagle", "Fish", "Shark", "Whale", "Orca", "Dolphin", "Squid", "Chimp" }

local remote = ReplicatedStorage:FindFirstChild("BearTrap")
if not remote then
	remote = Instance.new("RemoteEvent")
	remote.Name = "BearTrap"
	remote.Parent = ReplicatedStorage
end

local traps = {}
local caughtBy = {}

local function jawsOf(model)
	local pivot = model:GetPivot()
	local rod = model:FindFirstChild("rod", true)
	local hinge = CFrame.new(rod and rod:IsA("BasePart") and pivot:PointToObjectSpace(rod.Position) or Vector3.new(0, 0.18, 0))
	local jaws = {}
	for _, name in ipairs({ "jaw a", "jaw b" }) do
		local holder = model:FindFirstChild(name)
		local part = holder and (holder:IsA("BasePart") and holder or holder:FindFirstChildWhichIsA("BasePart", true))
		if part then
			local rest = pivot:ToObjectSpace(part.CFrame)
			table.insert(jaws, { part = part, rest = rest, sign = rest.Z > 0 and -1 or 1 })
		end
	end
	return jaws, hinge
end

local function poseJaws(t, k)
	local pivot = t.model:GetPivot()
	for _, j in ipairs(t.jaws) do
		if j.part.Parent then
			j.part.CFrame = pivot * t.hinge * CFrame.Angles(j.sign * CLOSE_ANGLE * k, 0, 0) * t.hinge:Inverse() * j.rest
		end
	end
	t.k = k
end

local function moveJaws(t, to, time)
	t.anim = (t.anim or 0) + 1
	local my, from, started = t.anim, t.k or 0, os.clock()
	task.spawn(function()
		while t.anim == my and t.model.Parent do
			local a = math.min(1, (os.clock() - started) / time)
			local e = to > from and a * a or 1 - (1 - a) * (1 - a)
			poseJaws(t, from + (to - from) * e)
			if a >= 1 then
				break
			end
			RunService.Heartbeat:Wait()
		end
	end)
end

local function hurt(humanoid, amount)
	if humanoid and humanoid.Health > 0 then
		humanoid.Health = math.max(0, humanoid.Health - amount)
	end
end

local function playAt(t, id, volume)
	local a = Instance.new("Attachment")
	a.WorldPosition = t.model:GetPivot().Position + Vector3.new(0, 0.3, 0)
	local s = Instance.new("Sound")
	s.SoundId = id
	s.Volume = volume
	s.RollOffMode = Enum.RollOffMode.InverseTapered
	s.RollOffMinDistance = 8
	s.RollOffMaxDistance = 70
	s.Parent = a
	a.Parent = workspace.Terrain
	s:Play()
	task.delay(4, function()
		a:Destroy()
	end)
end

local function hurtAnimal(t, model, pos, amount)
	local ev = ServerStorage:FindFirstChild("AnimalDamage")
	if not ev or not model:IsDescendantOf(workspace) then
		return
	end
	local root = model:FindFirstChild("RootPart") or model.PrimaryPart or model:FindFirstChildWhichIsA("BasePart")
	local body = nil
	for _, p in ipairs(model:GetChildren()) do
		if p:IsA("BasePart") and p:FindFirstChildWhichIsA("Bone", true) then
			body = p
			break
		end
	end
	body = body or model:FindFirstChildWhichIsA("MeshPart")
	local cf = body and root and pos and body.CFrame + (pos - root.Position) or nil
	ev:Fire(model, amount, Players:GetPlayerByUserId(tonumber(t.model:GetAttribute("Owner")) or 0), cf)
end

local function release(t)
	local v = t.victim
	if not v then
		return
	end
	t.victim = nil
	t.holdAt = nil
	caughtBy[v.ref] = nil
	if v.kind == "animal" then
		if v.ref:GetAttribute("TrapAt") ~= nil then
			v.ref:SetAttribute("TrapAt", nil)
		end
	else
		if v.root.Parent then
			v.root.Anchored = false
		end
		if v.character.Parent then
			v.character:SetAttribute("Trapped", nil)
		end
	end
	t.left = v
	t.rearmAt = os.clock() + REARM_AFTER
	t.model:SetAttribute("Caught", nil)
	playAt(t, OPEN_SOUND, 0.9)
end

local function catch(t, kind, ref, character, root, humanoid, pos)
	t.armed = false
	t.model:SetAttribute("Armed", false)
	t.model:SetAttribute("Caught", kind)
	moveJaws(t, 1, SNAP_TIME)
	playAt(t, SNAP_SOUND, 1)
	local v = { kind = kind, ref = ref, character = character, root = root, pos = pos, at = os.clock(), bleedAt = os.clock() + BLEED_EVERY }
	t.victim = v
	caughtBy[ref] = t
	if kind == "animal" then
		ref:SetAttribute("TrapAt", t.model:GetPivot().Position)
		hurtAnimal(t, ref, pos, ANIMAL_SNAP)
		return
	end
	local at = t.model:GetPivot().Position
	root.Anchored = true
	root.CFrame += Vector3.new(at.X - root.Position.X, 0, at.Z - root.Position.Z)
	character:SetAttribute("Trapped", true)
	hurt(humanoid, kind == "player" and SNAP_DAMAGE or NPC_DAMAGE)
end

local function setup(model)
	if traps[model] or not model:IsA("Model") or model:GetAttribute("Deployable") ~= "BearTrap" then
		return
	end
	local jaws, hinge = jawsOf(model)
	local t = { model = model, jaws = jaws, hinge = hinge, k = 0, armed = model:GetAttribute("Armed") ~= false, armAt = os.clock() + ARM_DELAY }
	if not t.armed then
		poseJaws(t, 1)
	end
	model:SetAttribute("Armed", t.armed)
	traps[model] = t
	model.Destroying:Connect(function()
		release(t)
		traps[model] = nil
	end)
	model.AncestryChanged:Connect(function()
		if not model:IsDescendantOf(workspace) then
			release(t)
			traps[model] = nil
		end
	end)
end

local deployables = workspace:WaitForChild("Deployables")
for _, m in ipairs(deployables:GetChildren()) do
	task.defer(setup, m)
end
deployables.ChildAdded:Connect(function(m)
	task.defer(function()
		if m.Parent then
			setup(m)
		end
	end)
end)

local function onTrap(t, p, up, down)
	local at = t.model:GetPivot().Position
	local dy = p.Y - at.Y
	return dy >= down and dy <= up and Vector2.new(p.X - at.X, p.Z - at.Z).Magnitude <= RADIUS
end

local function caughtAnimalOk(species)
	for _, k in ipairs(NOT_CAUGHT) do
		if string.find(species, k, 1, true) then
			return false
		end
	end
	return true
end

local function step()
	local now = os.clock()
	local anyArmed = false
	local animals
	local function animalList()
		if animals == nil then
			animals = false
			local api = ServerStorage:FindFirstChild("AnimalPositions")
			if api then
				local ok, list = pcall(function()
					return api:Invoke()
				end)
				animals = ok and type(list) == "table" and list or false
			end
		end
		return animals or nil
	end
	for _, t in pairs(traps) do
		local v = t.victim
		if v then
			local alive = true
			if v.kind == "animal" then
				alive = v.ref:IsDescendantOf(workspace)
			else
				local hum = v.character:FindFirstChildOfClass("Humanoid")
				alive = v.character:IsDescendantOf(workspace) and v.root.Parent ~= nil and hum ~= nil and hum.Health > 0
			end
			if alive and v.kind == "animal" and now >= v.bleedAt then
				v.bleedAt = now + ANIMAL_BLEED_EVERY
				hurtAnimal(t, v.ref, v.pos, ANIMAL_BLEED)
			elseif alive and v.kind ~= "animal" and now >= v.bleedAt then
				v.bleedAt = now + BLEED_EVERY
				hurt(v.character:FindFirstChildOfClass("Humanoid"), BLEED)
			end
			if not alive or now - v.at >= HOLD then
				release(t)
			end
		elseif not t.armed and t.rearmAt and now >= t.rearmAt then
			local left = t.left
			local p = left and left.kind ~= "animal" and left.root.Parent and left.root.Position
			if left and left.kind == "animal" and left.ref:IsDescendantOf(workspace) then
				for _, a in ipairs(animalList() or {}) do
					if a.model == left.ref then
						p = a.pos
						break
					end
				end
			end
			local at = t.model:GetPivot().Position
			if not p or Vector2.new(p.X - at.X, p.Z - at.Z).Magnitude > CLEAR then
				t.left, t.rearmAt = nil, nil
				t.armed = true
				t.armAt = now + OPEN_TIME
				t.model:SetAttribute("Armed", true)
				moveJaws(t, 0, OPEN_TIME)
			end
		end
		if t.armed and now >= t.armAt then
			anyArmed = true
		end
	end
	if not anyArmed then
		return
	end
	animals = animalList()
	for _, t in pairs(traps) do
		if t.armed and now >= t.armAt and t.model.Parent then
			local done = false
			for _, player in ipairs(Players:GetPlayers()) do
				local c = player.Character
				local root = c and c:FindFirstChild("HumanoidRootPart")
				local hum = c and c:FindFirstChildOfClass("Humanoid")
				if root and hum and hum.Health > 0 and not caughtBy[player] and not root.Anchored and onTrap(t, root.Position, 5, -1) then
					catch(t, "player", player, c, root, hum)
					done = true
					break
				end
			end
			if not done then
				for _, m in ipairs(CollectionService:GetTagged("Zombie")) do
					local root = m:FindFirstChild("HumanoidRootPart")
					local hum = m:FindFirstChildOfClass("Humanoid")
					if root and hum and hum.Health > 0 and m:IsDescendantOf(workspace) and not caughtBy[m] and not root.Anchored and onTrap(t, root.Position, 5, -1) then
						catch(t, "npc", m, m, root, hum)
						done = true
						break
					end
				end
			end
			if not done and animals then
				for _, a in ipairs(animals) do
					local m = a.model
					if typeof(m) == "Instance" and typeof(a.pos) == "Vector3" and type(a.species) == "string" and not caughtBy[m]
						and m:GetAttribute("TrapAt") == nil and caughtAnimalOk(a.species) and onTrap(t, a.pos, 6, -2) then
						catch(t, "animal", m, nil, nil, nil, a.pos)
						break
					end
				end
			end
		end
	end
end

task.spawn(function()
	while true do
		task.wait(0.1)
		local ok, err = pcall(step)
		if not ok then
			warn("BearTrapServer: " .. tostring(err))
		end
	end
end)

remote.OnServerEvent:Connect(function(player, verb)
	local t = caughtBy[player]
	local v = t and t.victim
	if not v or v.ref ~= player then
		return
	end
	if verb == "hold" then
		t.holdAt = t.holdAt or os.clock()
	elseif verb == "stop" then
		t.holdAt = nil
	elseif verb == "free" then
		if t.holdAt and os.clock() - t.holdAt >= FREE_TIME - 0.4 then
			local hum = v.character:FindFirstChildOfClass("Humanoid")
			release(t)
			if hum then
				hurt(hum, PRY_DAMAGE)
			end
		end
	end
end)

Players.PlayerRemoving:Connect(function(player)
	local t = caughtBy[player]
	if t then
		release(t)
	end
end)
