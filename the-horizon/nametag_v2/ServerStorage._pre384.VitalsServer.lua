local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local STAMINA = { drain = 10, regen = 20, regenEmpty = 14, waitStop = 0.4, waitEmpty = 0.6, jump = 10, sprintSpeed = 20, back = 10 }
local BREATH = { time = 15, refill = 80, damage = 10, every = 1 }
local NEEDS = { hunger = 2400, thirst = 1680, sprint = 1.6, sleep = 0.5, damage = 2, every = 4 }
local STEP = 0.1

local surfaceRay = RaycastParams.new()
surfaceRay.FilterType = Enum.RaycastFilterType.Include
surfaceRay.FilterDescendantsInstances = { workspace.Terrain }
surfaceRay.IgnoreWater = false

local floorRay = RaycastParams.new()
floorRay.FilterType = Enum.RaycastFilterType.Exclude

local states = {}

local function waterCell(p)
	local low = Vector3.new(math.floor(p.X / 4) * 4, math.floor(p.Y / 4) * 4, math.floor(p.Z / 4) * 4)
	local ok, materials, occupancy = pcall(function()
		return workspace.Terrain:ReadVoxels(Region3.new(low, low + Vector3.new(4, 4, 4)), 4)
	end)
	return ok and materials[1][1][1] == Enum.Material.Water and occupancy[1][1][1] > 0.5
end

local function headUnder(head)
	local p = head.Position
	local hit = workspace:Raycast(p + Vector3.new(0, 200, 0), Vector3.new(0, -200, 0), surfaceRay)
	if not hit then
		return false
	end
	if hit.Material == Enum.Material.Water then
		return p.Y < hit.Position.Y - 0.2
	end
	return waterCell(p + Vector3.new(0, 1.5, 0))
end

local function exhaust(player, s, humanoid, now)
	s.stamina = 0
	s.out = true
	s.rest = now + STAMINA.waitEmpty
	player:SetAttribute("Exhausted", true)
	if humanoid.WalkSpeed >= STAMINA.sprintSpeed then
		humanoid.WalkSpeed = 16
	end
	local remote = ReplicatedStorage:FindFirstChild("SprintRequest")
	if remote then
		remote:FireClient(player, false)
	end
end

local function publish(player, s)
	local stamina, breath = math.floor(s.stamina + 0.5), math.floor(s.breath + 0.5)
	if s.sentStamina ~= stamina then
		s.sentStamina = stamina
		player:SetAttribute("Stamina", stamina)
	end
	if s.sentBreath ~= breath then
		s.sentBreath = breath
		player:SetAttribute("Breath", breath)
	end
	local hunger, thirst = math.ceil(s.hunger), math.ceil(s.thirst)
	if s.sentHunger ~= hunger then
		s.sentHunger = hunger
		player:SetAttribute("Hunger", hunger)
	end
	if s.sentThirst ~= thirst then
		s.sentThirst = thirst
		player:SetAttribute("Thirst", thirst)
	end
	if s.sentUnder ~= s.under then
		s.sentUnder = s.under
		player:SetAttribute("Underwater", s.under)
	end
end

local FAINT = { time = 8, every = 45 }

function FAINT.down(player, s, character, humanoid, root, now)
	local rec = { made = {}, motors = {}, requiresNeck = humanoid.RequiresNeck, character = character }
	humanoid.RequiresNeck = false
	for _, motor in ipairs(character:GetDescendants()) do
		if motor:IsA("Motor6D") and motor.Enabled and motor.Part0 and motor.Part1 and motor.Part0 ~= root and motor.Part1 ~= root then
			local a0 = Instance.new("Attachment")
			a0.Name = "FaintRagdoll0"
			a0.CFrame = motor.C0
			a0.Parent = motor.Part0
			local a1 = Instance.new("Attachment")
			a1.Name = "FaintRagdoll1"
			a1.CFrame = motor.C1
			a1.Parent = motor.Part1
			local socket = Instance.new("BallSocketConstraint")
			socket.Name = "FaintRagdoll"
			socket.Attachment0 = a0
			socket.Attachment1 = a1
			socket.LimitsEnabled = true
			socket.UpperAngle = 55
			socket.TwistLimitsEnabled = true
			socket.TwistLowerAngle = -45
			socket.TwistUpperAngle = 45
			socket.Parent = motor.Part0
			local noCollide = Instance.new("NoCollisionConstraint")
			noCollide.Name = "FaintRagdoll"
			noCollide.Part0 = motor.Part0
			noCollide.Part1 = motor.Part1
			noCollide.Parent = motor.Part0
			table.insert(rec.made, socket)
			table.insert(rec.made, noCollide)
			table.insert(rec.made, a0)
			table.insert(rec.made, a1)
			motor.Enabled = false
			table.insert(rec.motors, motor)
		end
	end
	s.faint, s.faintUntil = rec, now + FAINT.time
	exhaust(player, s, humanoid, now)
	character:SetAttribute("Ragdolled", true)
	character:SetAttribute("Fainted", true)
	require(ReplicatedStorage:WaitForChild("WorldSound")).play(root, require(ReplicatedStorage:WaitForChild("WorldSound")).IDS.faint, 0.9, 1, 50)
end

function FAINT.up(s, now)
	local rec = s.faint
	s.faint, s.faintUntil = nil, nil
	s.nextFaint = now + FAINT.every
	if not rec then
		return
	end
	for _, inst in ipairs(rec.made) do
		inst:Destroy()
	end
	local character = rec.character
	local humanoid = character:FindFirstChildOfClass("Humanoid")
	local alive = humanoid ~= nil and humanoid.Health > 0
	for _, motor in ipairs(rec.motors) do
		if motor.Parent and alive then
			motor.Enabled = true
		end
	end
	if humanoid then
		humanoid.RequiresNeck = rec.requiresNeck
	end
	if character:GetAttribute("Fainted") then
		character:SetAttribute("Fainted", nil)
		character:SetAttribute("Ragdolled", nil)
	end
end

local function step(player, s, dt, now)
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	local root = character and character:FindFirstChild("HumanoidRootPart")
	local head = character and character:FindFirstChild("Head")
	if not (humanoid and root and head) or humanoid.Health <= 0 then
		return
	end
	local v = root.AssemblyLinearVelocity
	local swimming = humanoid:GetState() == Enum.HumanoidStateType.Swimming
	if not swimming then
		floorRay.FilterDescendantsInstances = { character }
		local floor = workspace:Raycast(root.Position, Vector3.new(0, -6, 0), floorRay)
		if floor and not floor.Instance:IsA("Terrain") then
			v -= floor.Instance:GetVelocityAtPosition(floor.Position)
		end
	end
	local moving = not humanoid.Sit and (swimming and v.Magnitude or Vector3.new(v.X, 0, v.Z).Magnitude) > 2
	if not s.out and humanoid.WalkSpeed >= STAMINA.sprintSpeed and moving then
		s.stamina = math.max(0, s.stamina - STAMINA.drain * dt)
		s.rest = now + STAMINA.waitStop
		if s.stamina <= 0 then
			exhaust(player, s, humanoid, now)
		end
	elseif now >= s.rest and s.stamina < 100 then
		s.stamina = math.min(100, s.stamina + (s.out and STAMINA.regenEmpty or STAMINA.regen) * dt)
		if s.stamina >= STAMINA.back and s.out then
			s.out = false
			player:SetAttribute("Exhausted", false)
		end
	end
	s.under = headUnder(head)
	if s.under then
		local bonus = tonumber(character:GetAttribute("BreathBonus")) or 0
		s.breath = math.max(0, s.breath - 100 / (BREATH.time * (1 + math.max(bonus, 0))) * dt)
		if s.breath <= 0 then
			s.drown += dt
			if s.drown >= BREATH.every then
				s.drown -= BREATH.every
				humanoid:TakeDamage(BREATH.damage)
			end
		end
	else
		s.breath = math.min(100, s.breath + BREATH.refill * dt)
		s.drown = 0
	end
	local pace = player:GetAttribute("Sleeping") and NEEDS.sleep or (humanoid.WalkSpeed >= STAMINA.sprintSpeed and moving) and NEEDS.sprint or 1
	s.hunger = math.max(0, s.hunger - 100 / NEEDS.hunger * pace * dt)
	s.thirst = math.max(0, s.thirst - 100 / NEEDS.thirst * pace * dt)
	if s.hunger <= 0 or s.thirst <= 0 then
		s.starve += dt
		if s.starve >= NEEDS.every then
			s.starve -= NEEDS.every
			humanoid:TakeDamage(NEEDS.damage * ((s.hunger <= 0 and 1 or 0) + (s.thirst <= 0 and 1 or 0)))
		end
	else
		s.starve = 0
	end
	if s.faint then
		s.stamina, s.out, s.rest = 0, true, now + STAMINA.waitEmpty
		if now >= s.faintUntil or s.faint.character ~= character then
			FAINT.up(s, now)
		end
	elseif s.hunger <= 0 and now >= (s.nextFaint or 0) and not character:GetAttribute("Ragdolled") and not player:GetAttribute("Sleeping") and not swimming then
		FAINT.down(player, s, character, humanoid, root, now)
	end
	publish(player, s)
end

local function reset(player)
	local s = states[player]
	if not s then
		return
	end
	s.stamina, s.breath, s.out, s.rest, s.drown, s.under = 100, 100, false, 0, 0, false
	s.hunger, s.thirst, s.starve = 100, 100, 0
	s.faint, s.faintUntil, s.nextFaint = nil, nil, nil
	player:SetAttribute("Exhausted", false)
	publish(player, s)
end

local function watchCharacter(player, character)
	reset(player)
	local humanoid = character:WaitForChild("Humanoid", 10)
	if not humanoid then
		return
	end
	humanoid.StateChanged:Connect(function(old, new)
		local s = states[player]
		local grounded = old == Enum.HumanoidStateType.Running or old == Enum.HumanoidStateType.RunningNoPhysics or old == Enum.HumanoidStateType.Landed
		if new ~= Enum.HumanoidStateType.Jumping or not grounded or not s or player.Character ~= character or humanoid.Health <= 0 then
			return
		end
		local now = os.clock()
		s.stamina = math.max(0, s.stamina - STAMINA.jump)
		s.rest = math.max(s.rest, now + STAMINA.waitStop)
		if s.stamina <= 0 and not s.out then
			exhaust(player, s, humanoid, now)
		end
		publish(player, s)
	end)
end

local function setup(player)
	states[player] = { stamina = 100, breath = 100, out = false, rest = 0, drown = 0, under = false, hunger = 100, thirst = 100, starve = 0 }
	player:SetAttribute("Exhausted", false)
	publish(player, states[player])
	player.CharacterAdded:Connect(function(character)
		watchCharacter(player, character)
	end)
	if player.Character then
		task.spawn(watchCharacter, player, player.Character)
	end
end

local feed = Instance.new("BindableEvent")
feed.Name = "VitalsFeed"
feed.Event:Connect(function(player, hunger, thirst, health)
	local s = states[player]
	local humanoid = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
	if not s or not humanoid or humanoid.Health <= 0 then
		return
	end
	s.hunger = math.clamp(s.hunger + hunger, 0, 100)
	s.thirst = math.clamp(s.thirst + thirst, 0, 100)
	if health < 0 then
		humanoid:TakeDamage(-health)
	elseif health > 0 then
		humanoid.Health = math.min(humanoid.MaxHealth, humanoid.Health + health)
	end
	publish(player, s)
end)
feed.Parent = game:GetService("ServerStorage")

Players.PlayerAdded:Connect(setup)
Players.PlayerRemoving:Connect(function(player)
	states[player] = nil
end)
for _, player in ipairs(Players:GetPlayers()) do
	setup(player)
end

local acc = 0
RunService.Heartbeat:Connect(function(dt)
	acc += dt
	if acc < STEP then
		return
	end
	local now = os.clock()
	for player, s in pairs(states) do
		step(player, s, acc, now)
	end
	acc = 0
end)
