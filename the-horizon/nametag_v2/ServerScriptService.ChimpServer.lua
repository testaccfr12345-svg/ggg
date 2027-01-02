-- ChimpServer: ONE server script for every chimpanzee (instead of a ChimpAttack inside each model). For each chimp
-- (CollectionService tag "Chimp") it makes the "Strike" RemoteEvent and the "Hit" BindableEvent, checks and deals
-- the damage players' clients report, does the ragdoll, and keeps track of who the chimp is angry with.
-- Put it in ServerScriptService.
local Players = game:GetService("Players")
-- (the shield - 2026-11-27: an attack it meets doesn't land - ShieldBlock)
local ShieldModule = game:GetService("ServerStorage"):WaitForChild("ShieldBlock", 10)
local Shield = ShieldModule and require(ShieldModule) or { blocked = function() return false end }
local CollectionService = game:GetService("CollectionService")

local POUNCE_DAMAGE = 45
-- the combo after the pounce: slap, grab-and-bite, overhead smash
local HIT_DAMAGE = { m1 = 10, m2 = 13, m3 = 18 }
local POUNCE_COOLDOWN = 6
local M1_COOLDOWN = 0.45
local RAGDOLL_TIME = 3
-- the smash knocks the player back a step (studs/s along the hit, and up)
local SMASH_PUSH = 18
local SMASH_LIFT = 7
local KNOCK_SPEED = 26
local KNOCK_UP = 14
-- hits only count this close to where the chimp lives (it roams the whole island: the trees, the lake ring)
local DEFAULT_TERRITORY = 220
local RANGE_SLACK = 25
-- (its home moves on the players' screens - AnimalRelocate, 70-130 studs a time after a far shot or a near miss; this
-- server's copy stays at the spawn: room for that - a report only ever hurts its own sender, 2026-11-29)
local RELOCATE_SLACK = 400
local ATTACK_TIME = 25
local TEST_RANGE = 40

-- characters lying ragdolled right now (any chimp)
local active = {}

-- ============================================================================================
-- one chimp
-- ============================================================================================
local function setupChimp(model)
	local body = model:WaitForChild("chimpanzee", 10)
	if not body or model:GetAttribute("ChimpServerReady") then
		return
	end
	model:SetAttribute("ChimpServerReady", true)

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

	local lastPounce = {}
	local lastM1 = {}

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
	local function ragdoll(player, character, humanoid, root, dir)
		if character:GetAttribute("Ragdolled") ~= true and math.random() < (character:GetAttribute("RagdollResist") or 0) then
			return
		end
		-- (already down from another animal: that one has them - not knocked down twice over, 2026-11-29)
		if character:GetAttribute("Ragdolled") == true and not active[character] then
			return
		end
		local rec = { made = {}, motors = {}, requiresNeck = humanoid.RequiresNeck }
		humanoid.RequiresNeck = false
		for _, motor in ipairs(character:GetDescendants()) do
			if motor:IsA("Motor6D") and motor.Enabled and motor.Part0 and motor.Part1 and motor.Part0 ~= root and motor.Part1 ~= root then
				local a0 = Instance.new("Attachment")
				a0.Name = "ChimpRagdoll0"
				a0.CFrame = motor.C0
				a0.Parent = motor.Part0
				local a1 = Instance.new("Attachment")
				a1.Name = "ChimpRagdoll1"
				a1.CFrame = motor.C1
				a1.Parent = motor.Part1
				local socket = Instance.new("BallSocketConstraint")
				socket.Name = "ChimpRagdoll"
				socket.Attachment0 = a0
				socket.Attachment1 = a1
				socket.LimitsEnabled = true
				socket.UpperAngle = 55
				socket.TwistLimitsEnabled = true
				socket.TwistLowerAngle = -45
				socket.TwistUpperAngle = 45
				socket.Parent = motor.Part0
				local noCollide = Instance.new("NoCollisionConstraint")
				noCollide.Name = "ChimpRagdoll"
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
						socket.Name = "ChimpRagdoll"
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
					noCollide.Name = "ChimpRagdoll"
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
		strike:FireClient(player, "ragdoll", dir * KNOCK_SPEED + Vector3.new(0, KNOCK_UP, 0), RAGDOLL_TIME)
		humanoid.Died:Once(function()
			restore(character)
		end)
		task.delay(RAGDOLL_TIME, function()
			if active[character] == rec then
				restore(character)
				if player.Parent == Players then
					strike:FireClient(player, "getup")
				end
			end
		end)
	end

	-- weapons call model.Hit:Fire(player) when a player hits the chimp: it goes for them, every time it is hit (even
	-- after it let them go), from the ground, the trunk or its seat
	hit.Event:Connect(function(player)
		if typeof(player) ~= "Instance" or not player:IsA("Player") or player.Parent ~= Players then
			return
		end
		model:SetAttribute("AttackTarget", player.UserId)
		model:SetAttribute("AttackUntil", workspace:GetServerTimeNow() + ATTACK_TIME)
	end)

	-- a player's own client reports the chimp's pounce or one of its combo hits connecting with them; the server checks it
	-- (one report per player at most every 0.2 s: a blocked one tells every screen - spamming it flooded them, 2026-11-29)
	local lastReport = setmetatable({}, { __mode = "k" })
	strike.OnServerEvent:Connect(function(player, kind, dir, way)
		if lastReport[player] and os.clock() - lastReport[player] < 0.2 then
			return
		end
		lastReport[player] = os.clock()
		if (model:GetAttribute("Health") or 1) <= 0 or model:GetAttribute("Dying") then return end -- (dead: hurts nobody - its last bite can arrive just after the kill)
		if kind ~= "pounce" and not HIT_DAMAGE[kind] then
			return
		end
		local character = player.Character
		local humanoid = character and character:FindFirstChildOfClass("Humanoid")
		local root = character and character:FindFirstChild("HumanoidRootPart")
		if not humanoid or not root or humanoid.Health <= 0 then
			return
		end
		local flat = Vector3.new(root.Position.X - home.X, 0, root.Position.Z - home.Z)
		if flat.Magnitude > range() + RELOCATE_SLACK then
			return
		end
		local now = os.clock()
		if kind == "pounce" then
			if typeof(dir) ~= "Vector3" or dir ~= dir then
				return
			end
			local push = Vector3.new(dir.X, 0, dir.Z)
			if push.Magnitude < 0.1 or push.Magnitude > 10 then
				return
			end
			if Shield.blocked(character, push, model) then
				return -- (the shield took it)
			end
			if active[character] or character:GetAttribute("Ragdolled") == true then
				return -- (already down: the pounce doesn't land again - 2026-11-30)
			end
			if lastPounce[player] and now - lastPounce[player] < POUNCE_COOLDOWN then
				return
			end
			lastPounce[player] = now
			humanoid:TakeDamage(POUNCE_DAMAGE)
			if humanoid.Health > 0 and not active[character] then
				ragdoll(player, character, humanoid, root, push.Unit)
			end
		else
			if lastM1[player] and now - lastM1[player] < M1_COOLDOWN then
				return
			end
			if typeof(dir) == "Vector3" and dir == dir and Shield.blocked(character, dir, model) then
				lastM1[player] = now
				return -- (the shield took it)
			end
			lastM1[player] = now
			humanoid:TakeDamage(HIT_DAMAGE[kind])
			if kind == "m3" and humanoid.Health > 0 and not active[character] and typeof(dir) == "Vector3" and dir == dir then
				local push = Vector3.new(dir.X, 0, dir.Z)
				if push.Magnitude > 0.1 and push.Magnitude < 10 then
					strike:FireClient(player, "knock", push.Unit * SMASH_PUSH + Vector3.new(0, SMASH_LIFT, 0))
				end
			end
		end
	end)

	Players.PlayerRemoving:Connect(function(player)
		lastPounce[player] = nil
		lastM1[player] = nil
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
-- every chimp, including ones added later
-- ============================================================================================
for _, m in ipairs(CollectionService:GetTagged("Chimp")) do
	task.spawn(setupChimp, m)
end
CollectionService:GetInstanceAddedSignal("Chimp"):Connect(function(m)
	task.spawn(setupChimp, m)
end)