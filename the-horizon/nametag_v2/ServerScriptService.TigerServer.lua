-- TigerServer: ONE server script for every tiger (CollectionService tag "Tiger"). For each tiger it makes the
-- "Strike" RemoteEvent and the "Hit" BindableEvent, checks the attacks players' clients report (bites, paw strikes,
-- bites into someone down), deals the damage, does the ragdoll (flung out of the territory), and keeps track of who
-- hit it. Put it in ServerScriptService. (Built from LionServer.)
-- WIRING LATER: weapons call tigerModel.Hit:Fire(player) when a player hits a tiger -> it goes for them (TigerBrain).
local Players = game:GetService("Players")
-- (the shield - 2026-11-27: an attack it meets doesn't land - ShieldBlock)
local ShieldModule = game:GetService("ServerStorage"):WaitForChild("ShieldBlock", 10)
local Shield = ShieldModule and require(ShieldModule) or { blocked = function() return false end }
local CollectionService = game:GetService("CollectionService")

-- a bite (on the run or up close), a paw strike and the leap knock the player down: this much off their health, and they're flung
-- (outward, away from the middle of the territory) and lie there a while. Bites into someone already down (the pride
-- mauling them) do MAUL_DAMAGE each, no fling.
local BITE_DAMAGE = 35
local SWIPE_DAMAGE = 25
local MAUL_DAMAGE = 8
local HIT_COOLDOWN = 1.0
local MAUL_COOLDOWN = 1.0
-- (bites into someone down from all the lions together: no faster than this)
local MAUL_ANY_COOLDOWN = 0.5
local RAGDOLL_TIME = 2
-- the leap at someone up out of its reach (a ledge, a tree): the jaws drag them down - this much off their health, and
-- they're pulled off (back the way the tiger leapt up) and lie there a while; leapt down on, they're knocked flat
local POUNCE_DAMAGE = 30
local POUNCE_KNOCK = 24
local POUNCE_UP = 10
local POUNCE_TIME = 2.5
-- the attack flings the player away and up (studs/s)
local KNOCK_SPEED = 46
local KNOCK_UP = 16
-- hits only count this close to where the lion was put (its territory, plus how far past the edge it chases)
local DEFAULT_TERRITORY = 250
local RANGE_SLACK = 120
-- (its home moves on the players' screens - AnimalRelocate, 70-130 studs a time after a far shot or a near miss; this
-- server's copy stays at the spawn: room for that - a report only ever hurts its own sender, 2026-11-29)
local RELOCATE_SLACK = 400
local ATTACK_TIME = 25
local TEST_RANGE = 40

-- characters lying ragdolled right now (any lion), and the last bite into each player while they were down (any lion)
local active = {}
local lastMaulAny = {}

-- ============================================================================================
-- one lion
-- ============================================================================================
local function setupLion(model)
	local body = model:FindFirstChildWhichIsA("MeshPart")
	local waited = os.clock()
	while not body and os.clock() - waited < 10 do
		task.wait(0.25)
		body = model:FindFirstChildWhichIsA("MeshPart")
	end
	if not body or model:GetAttribute("TigerServerReady") then
		return
	end
	model:SetAttribute("TigerServerReady", true)

	local home = body.Position

	local strike = model:FindFirstChild("Strike")
	if not strike then
		strike = Instance.new("RemoteEvent")
		strike.Name = "Strike"
		strike.Parent = model
	end

	local hit = model:FindFirstChild("Hit")
	if not hit then
		hit = Instance.new("BindableEvent")
		hit.Name = "Hit"
		hit.Parent = model
	end

	local lastBite = {}
	local lastMaul = {}

	local function range()
		local value = model:GetAttribute("Territory")
		return (typeof(value) == "number" and value > 0 and value or DEFAULT_TERRITORY) + RANGE_SLACK
	end

	local function restore(character)
		local rec = active[character]
		if not rec then
			return
		end
		active[character] = nil
		for _, inst in ipairs(rec.made) do
			inst:Destroy()
		end
		-- (died while down: the joints stay off - DeathRagdoll's loose body, not a stiff one, 2026-11-30)
		local deadNow = (character:FindFirstChildOfClass("Humanoid") or { Health = 0 }).Health <= 0
		for _, motor in ipairs(rec.motors) do
			if motor.Parent and not deadNow then
				motor.Enabled = true
			end
		end
		local humanoid = character:FindFirstChildOfClass("Humanoid")
		if humanoid then
			humanoid.RequiresNeck = rec.requiresNeck
		end
		character:SetAttribute("Ragdolled", nil)
	end

	-- swaps every body joint (R6 or R15) for a loose ball socket; the root joint stays so the camera keeps following
	local function ragdoll(player, character, humanoid, root, dir, knock, up, time)
		if character:GetAttribute("Ragdolled") ~= true and math.random() < (character:GetAttribute("RagdollResist") or 0) then
			return
		end
		-- (already down from another animal: that one has them - not knocked down twice over, 2026-11-29)
		if character:GetAttribute("Ragdolled") == true and not active[character] then
			return
		end
		knock, up, time = knock or KNOCK_SPEED, up or KNOCK_UP, time or RAGDOLL_TIME
		local rec = { made = {}, motors = {}, requiresNeck = humanoid.RequiresNeck }
		humanoid.RequiresNeck = false
		for _, motor in ipairs(character:GetDescendants()) do
			if motor:IsA("Motor6D") and motor.Enabled and motor.Part0 and motor.Part1 and motor.Part0 ~= root and motor.Part1 ~= root then
				local a0 = Instance.new("Attachment")
				a0.Name = "TigerRagdoll0"
				a0.CFrame = motor.C0
				a0.Parent = motor.Part0
				local a1 = Instance.new("Attachment")
				a1.Name = "TigerRagdoll1"
				a1.CFrame = motor.C1
				a1.Parent = motor.Part1
				local socket = Instance.new("BallSocketConstraint")
				socket.Name = "TigerRagdoll"
				socket.Attachment0 = a0
				socket.Attachment1 = a1
				socket.LimitsEnabled = true
				socket.UpperAngle = 55
				socket.TwistLimitsEnabled = true
				socket.TwistLowerAngle = -45
				socket.TwistUpperAngle = 45
				socket.Parent = motor.Part0
				local noCollide = Instance.new("NoCollisionConstraint")
				noCollide.Name = "TigerRagdoll"
				noCollide.Part0 = motor.Part0
				noCollide.Part1 = motor.Part1
				noCollide.Parent = motor.Part0
				table.insert(rec.made, socket)
				table.insert(rec.made, noCollide)
				table.insert(rec.made, a0)
				table.insert(rec.made, a1)
				motor.Enabled = false
				table.insert(rec.motors, motor)
			elseif motor:IsA("AnimationConstraint") and motor.Enabled and motor.Attachment0 and motor.Attachment1 then
				-- newer R15 rigs: joints are AnimationConstraints with ball sockets already built in; switching the
				-- AnimationConstraint off lets the socket take over (one is added if the rig has none)
				local p0, p1 = motor.Attachment0.Parent, motor.Attachment1.Parent
				if p0 ~= root and p1 ~= root and p0:IsA("BasePart") and p1:IsA("BasePart") then
					local hasSocket = false
					for _, other in ipairs(character:GetDescendants()) do
						if other:IsA("BallSocketConstraint") and other.Enabled and other.Attachment0 and other.Attachment1 then
							local q0, q1 = other.Attachment0.Parent, other.Attachment1.Parent
							if (q0 == p0 and q1 == p1) or (q0 == p1 and q1 == p0) then
								hasSocket = true
								break
							end
						end
					end
					if not hasSocket then
						local socket = Instance.new("BallSocketConstraint")
						socket.Name = "TigerRagdoll"
						socket.Attachment0 = motor.Attachment0
						socket.Attachment1 = motor.Attachment1
						socket.LimitsEnabled = true
						socket.UpperAngle = 55
						socket.TwistLimitsEnabled = true
						socket.TwistLowerAngle = -45
						socket.TwistUpperAngle = 45
						socket.Parent = p1
						table.insert(rec.made, socket)
					end
					local noCollide = Instance.new("NoCollisionConstraint")
					noCollide.Name = "TigerRagdoll"
					noCollide.Part0 = p0
					noCollide.Part1 = p1
					noCollide.Parent = p1
					table.insert(rec.made, noCollide)
					motor.Enabled = false
					table.insert(rec.motors, motor)
				end
			end
		end
		active[character] = rec
		character:SetAttribute("Ragdolled", true)
		strike:FireClient(player, "ragdoll", dir * knock + Vector3.new(0, up, 0), time)
		humanoid.Died:Once(function()
			restore(character)
		end)
		-- (they get up when the time runs out - later, if a tiger landed on them meanwhile)
		rec.untilT = os.clock() + time
		local function check()
			if active[character] ~= rec then
				return
			end
			local left = rec.untilT - os.clock()
			if left > 0.05 then
				task.delay(left, check)
				return
			end
			restore(character)
			if player.Parent == Players then
				strike:FireClient(player, "getup")
			end
		end
		task.delay(time, check)
	end

	-- weapons call model.Hit:Fire(player) when a player hits the lion: the pride goes for them, every time it is hit
	hit.Event:Connect(function(player)
		if typeof(player) ~= "Instance" or not player:IsA("Player") or player.Parent ~= Players then
			return
		end
		model:SetAttribute("AttackTarget", player.UserId)
		model:SetAttribute("AttackUntil", workspace:GetServerTimeNow() + ATTACK_TIME)
	end)

	-- the player's own client reports the bite / swipe connecting; the server checks it
	-- (one report per player at most every 0.2 s: a blocked one tells every screen - spamming it flooded them, 2026-11-29)
	local lastReport = setmetatable({}, { __mode = "k" })
	strike.OnServerEvent:Connect(function(player, kind, dir, way)
		if lastReport[player] and os.clock() - lastReport[player] < 0.2 then
			return
		end
		lastReport[player] = os.clock()
		if (model:GetAttribute("Health") or 1) <= 0 or model:GetAttribute("Dying") then return end -- (dead: hurts nobody - its last bite can arrive just after the kill)
		if (kind ~= "bite" and kind ~= "swipe" and kind ~= "maul" and kind ~= "pounce") or typeof(dir) ~= "Vector3" or dir ~= dir then
			return
		end
		local character = player.Character
		local humanoid = character and character:FindFirstChildOfClass("Humanoid")
		local root = character and character:FindFirstChild("HumanoidRootPart")
		if not humanoid or not root or humanoid.Health <= 0 then
			return
		end
		-- (a client can only report a hit on its own character)
		local flat = Vector3.new(root.Position.X - home.X, 0, root.Position.Z - home.Z)
		if flat.Magnitude > range() + RELOCATE_SLACK then
			return
		end
		local push = Vector3.new(dir.X, 0, dir.Z)
		if push.Magnitude < 0.1 or push.Magnitude > 10 then
			return
		end
		-- (the shield took it; a bite into someone already down isn't blocked)
		-- (the shield: judged on where the animal is - its brain sends that way; the push is the fling's own way)
		local sway = typeof(way) == "Vector3" and way == way and Vector3.new(way.X, 0, way.Z) or push
		if sway.Magnitude < 0.1 or sway.Magnitude > 1e4 then
			sway = push
		end
		if kind ~= "maul" and Shield.blocked(character, sway, model) then
			return
		end
		local now = os.clock()
		-- bites into someone down: only while they're down; damage only
		if kind == "maul" then
			if not (active[character] or character:GetAttribute("Ragdolled") == true) then
				return
			end
			if (lastMaul[player] and now - lastMaul[player] < MAUL_COOLDOWN) or (lastMaulAny[player] and now - lastMaulAny[player] < MAUL_ANY_COOLDOWN) then
				return
			end
			lastMaul[player] = now
			lastMaulAny[player] = now
			humanoid:TakeDamage(MAUL_DAMAGE)
			return
		end
		if lastBite[player] and now - lastBite[player] < HIT_COOLDOWN then
			return
		end
		-- the leap: knocked down - or, already down, landed on: hurt and kept down longer
		if kind == "pounce" then
			lastBite[player] = now
			humanoid:TakeDamage(POUNCE_DAMAGE)
			if humanoid.Health > 0 then
				-- (landing on them it asks for a short push - knocked flat where they are; dragged off a ledge, the full one)
				local strength = math.clamp(push.Magnitude, 0.3, 1)
				local rec = active[character]
				if rec then
					rec.untilT = math.max(rec.untilT or 0, os.clock() + POUNCE_TIME)
					strike:FireClient(player, "ragdoll", push.Unit * POUNCE_KNOCK * strength * 0.5 + Vector3.new(0, 2, 0), POUNCE_TIME)
				else
					ragdoll(player, character, humanoid, root, push.Unit, POUNCE_KNOCK * strength, POUNCE_UP * strength, POUNCE_TIME)
				end
			end
			return
		end
		-- (already down: the knock-down strikes wait till they're up)
		if active[character] then
			return
		end
		lastBite[player] = now
		humanoid:TakeDamage(kind == "bite" and BITE_DAMAGE or SWIPE_DAMAGE)
		if humanoid.Health > 0 and not active[character] then
			ragdoll(player, character, humanoid, root, push.Unit)
		end
	end)

	Players.PlayerRemoving:Connect(function(player)
		lastBite[player] = nil
		lastMaul[player] = nil
		lastMaulAny[player] = nil
		if model:GetAttribute("AttackTarget") == player.UserId then
			model:SetAttribute("AttackTarget", nil)
			model:SetAttribute("AttackUntil", nil)
		end
	end)

	if model:GetAttribute("TestAggro") == nil then
		model:SetAttribute("TestAggro", false)
	end

	local function scare(player)
		model:SetAttribute("AttackTarget", player.UserId)
		model:SetAttribute("AttackUntil", workspace:GetServerTimeNow() + ATTACK_TIME)
	end

	task.spawn(function()
	while model.Parent do
		local untilTime = model:GetAttribute("AttackUntil")
		local isActive = model:GetAttribute("AttackTarget") ~= nil and typeof(untilTime) == "number" and workspace:GetServerTimeNow() < untilTime
		if model:GetAttribute("AttackTarget") ~= nil and not isActive then
			model:SetAttribute("AttackTarget", nil)
			model:SetAttribute("AttackUntil", nil)
		end
		if model:GetAttribute("TestAggro") and not isActive then
			local best, bestDist = nil, TEST_RANGE
			local center = body.Position
			for _, player in ipairs(Players:GetPlayers()) do
				local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
				if root then
					local d = (root.Position - center).Magnitude
					if d < bestDist then
						best, bestDist = player, d
					end
				end
			end
			if best then
				scare(best)
			end
		end
		task.wait(0.5)
	end
	end)
end

-- ============================================================================================
-- every lion, including ones added later
-- ============================================================================================
for _, m in ipairs(CollectionService:GetTagged("Tiger")) do
	task.spawn(setupLion, m)
end
CollectionService:GetInstanceAddedSignal("Tiger"):Connect(function(m)
	task.spawn(setupLion, m)
end)