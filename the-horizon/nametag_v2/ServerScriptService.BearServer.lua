-- BearServer: ONE server script for every brown bear (CollectionService tag "Bear"). For each bear it makes the
-- "Strike" RemoteEvent and the "Hit" BindableEvent, checks the attacks players' clients report (the swipe and the
-- bite that knock you down, the bites into you while you're down), deals the damage, does the knock-down ragdoll,
-- keeps you down while it mauls you, and keeps track of who hit it. Put it in ServerScriptService. (Built from
-- TigerServer.)
-- WIRING LATER: weapons call bearModel.Hit:Fire(player) when a player hits a bear -> it goes for them (BearBrain).
local Players = game:GetService("Players")
-- (the shield - 2026-11-27: an attack it meets doesn't land - ShieldBlock)
local ShieldModule = game:GetService("ServerStorage"):WaitForChild("ShieldBlock", 10)
local Shield = ShieldModule and require(ShieldModule) or { blocked = function() return false end }
local CollectionService = game:GetService("CollectionService")

-- the swipe (a forepaw through them) and the charging bite knock the player down: this much off their health, they're
-- knocked away and lie there a while. Bites into someone already down (the bear mauling them) do MAUL_DAMAGE each and
-- keep them down MAUL_HOLD seconds longer (up to MAUL_MAX seconds down in all).
local SWIPE_DAMAGE = 50
local BITE_DAMAGE = 45
local MAUL_DAMAGE = 18
local HIT_COOLDOWN = 1.0
local MAUL_COOLDOWN = 0.9
-- (bites into someone down from all the bears together: no faster than this)
local MAUL_ANY_COOLDOWN = 0.5
local RAGDOLL_TIME = 1.1
local MAUL_HOLD = 0.8
local MAUL_MAX = 2.2
-- the knock-down throws the player away and up (studs/s)
local KNOCK_SPEED = 20
local KNOCK_UP = 10
-- hits only count this close to where the bear was put (its territory, plus how far past the edge it chases)
local DEFAULT_TERRITORY = 50
local RANGE_SLACK = 80
-- (its home moves on the players' screens - AnimalRelocate, 70-130 studs a time after a far shot or a near miss; this
-- server's copy stays at the spawn: room for that - a report only ever hurts its own sender, 2026-11-29)
local RELOCATE_SLACK = 400
local ATTACK_TIME = 25
local TEST_RANGE = 40

-- characters lying ragdolled right now (any bear), and the last bite into each player while they were down (any bear)
local active = {}
local lastMaulAny = {}

-- ============================================================================================
-- one bear
-- ============================================================================================
local function setupBear(model)
	local body = model:FindFirstChild("RootPart")
	local waited = os.clock()
	while not body and os.clock() - waited < 10 do
		task.wait(0.25)
		body = model:FindFirstChild("RootPart")
	end
	if not body or not body:IsA("BasePart") or model:GetAttribute("BearServerReady") then
		return
	end
	model:SetAttribute("BearServerReady", true)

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
				a0.Name = "BearRagdoll0"
				a0.CFrame = motor.C0
				a0.Parent = motor.Part0
				local a1 = Instance.new("Attachment")
				a1.Name = "BearRagdoll1"
				a1.CFrame = motor.C1
				a1.Parent = motor.Part1
				local socket = Instance.new("BallSocketConstraint")
				socket.Name = "BearRagdoll"
				socket.Attachment0 = a0
				socket.Attachment1 = a1
				socket.LimitsEnabled = true
				socket.UpperAngle = 55
				socket.TwistLimitsEnabled = true
				socket.TwistLowerAngle = -45
				socket.TwistUpperAngle = 45
				socket.Parent = motor.Part0
				local noCollide = Instance.new("NoCollisionConstraint")
				noCollide.Name = "BearRagdoll"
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
						socket.Name = "BearRagdoll"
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
					noCollide.Name = "BearRagdoll"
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
		-- (they get up when the time runs out - later, if a bear is mauling them)
		rec.startT = os.clock()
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

	-- weapons call model.Hit:Fire(player) when a player hits the bear: it goes for them, every time it is hit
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
		if (kind ~= "bite" and kind ~= "swipe" and kind ~= "maul") or typeof(dir) ~= "Vector3" or dir ~= dir then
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
		if kind ~= "maul" and Shield.blocked(character, push, model) then
			return
		end
		local now = os.clock()
		-- bites into someone down: only while they're down; they're kept down a little longer each time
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
			local rec = active[character]
			if rec and humanoid.Health > 0 then
				local untilT = math.min(math.max(rec.untilT or 0, now + MAUL_HOLD), (rec.startT or now) + MAUL_MAX)
				if untilT > (rec.untilT or 0) + 0.05 then
					rec.untilT = untilT
					-- (their own client keeps them down as long: a small push down into the ground, no fling)
					strike:FireClient(player, "ragdoll", Vector3.new(0, -2, 0), untilT - now)
				end
			end
			return
		end
		if lastBite[player] and now - lastBite[player] < HIT_COOLDOWN then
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
-- every bear, including ones added later
-- ============================================================================================
for _, m in ipairs(CollectionService:GetTagged("Bear")) do
	task.spawn(setupBear, m)
end
CollectionService:GetInstanceAddedSignal("Bear"):Connect(function(m)
	task.spawn(setupBear, m)
end)