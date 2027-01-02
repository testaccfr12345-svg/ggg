-- BuffaloServer: ONE server script for every buffalo (CollectionService tag "Buffalo"). For each buffalo it makes the
-- "Strike" RemoteEvent and the "Hit" BindableEvent, checks the hooks players' clients report, deals the damage, does
-- the ragdoll (thrown back and up), and keeps track of who the buffalo is angry with. Put it in ServerScriptService.
-- WIRING LATER: weapons call buffaloModel.Hit:Fire(player) when a player hits a buffalo -> it (and its herd mates)
-- go for them (BuffaloBrain).
local Players = game:GetService("Players")
-- (the shield - 2026-11-27: an attack it meets doesn't land - ShieldBlock)
local ShieldModule = game:GetService("ServerStorage"):WaitForChild("ShieldBlock", 10)
local Shield = ShieldModule and require(ShieldModule) or { blocked = function() return false end }
local CollectionService = game:GetService("CollectionService")

local RAM_DAMAGE = 30
local RAM_COOLDOWN = 3
local RAGDOLL_TIME = 3
-- the rear kick (both hind legs): less than a hook, a shorter knock-down
local KICK_DAMAGE = 15
local KICK_COOLDOWN = 1.5
local KICK_RAGDOLL = 1.4
local KICK_SPEED = 30
local KICK_UP = 16
-- the hook throws the player back and up (studs/s)
local KNOCK_SPEED = 38
local KNOCK_UP = 24
-- hooks only count this close to where the buffalo was put (it grazes about with its herd)
local DEFAULT_TERRITORY = 150
local RANGE_SLACK = 25
-- (its home moves on the players' screens - AnimalRelocate, 70-130 studs a time after a far shot or a near miss; this
-- server's copy stays at the spawn: room for that - a report only ever hurts its own sender, 2026-11-29)
local RELOCATE_SLACK = 400
local ATTACK_TIME = 25
local TEST_RANGE = 40

-- characters lying ragdolled right now (any buffalo)
local active = {}

-- ============================================================================================
-- one buffalo
-- ============================================================================================
local function setupBuffalo(model)
	local body = model:WaitForChild("Buffalo-cape", 10)
	if not body or model:GetAttribute("BuffaloServerReady") then
		return
	end
	model:SetAttribute("BuffaloServerReady", true)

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

	local lastRam = {}
	local lastKick = {}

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
				a0.Name = "BuffaloRagdoll0"
				a0.CFrame = motor.C0
				a0.Parent = motor.Part0
				local a1 = Instance.new("Attachment")
				a1.Name = "BuffaloRagdoll1"
				a1.CFrame = motor.C1
				a1.Parent = motor.Part1
				local socket = Instance.new("BallSocketConstraint")
				socket.Name = "BuffaloRagdoll"
				socket.Attachment0 = a0
				socket.Attachment1 = a1
				socket.LimitsEnabled = true
				socket.UpperAngle = 55
				socket.TwistLimitsEnabled = true
				socket.TwistLowerAngle = -45
				socket.TwistUpperAngle = 45
				socket.Parent = motor.Part0
				local noCollide = Instance.new("NoCollisionConstraint")
				noCollide.Name = "BuffaloRagdoll"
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
						socket.Name = "BuffaloRagdoll"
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
					noCollide.Name = "BuffaloRagdoll"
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
		task.delay(time, function()
			if active[character] == rec then
				restore(character)
				if player.Parent == Players then
					strike:FireClient(player, "getup")
				end
			end
		end)
	end

	-- weapons call model.Hit:Fire(player) when a player hits the buffalo: it goes for them, every time it is hit
	hit.Event:Connect(function(player)
		if typeof(player) ~= "Instance" or not player:IsA("Player") or player.Parent ~= Players then
			return
		end
		model:SetAttribute("AttackTarget", player.UserId)
		model:SetAttribute("AttackUntil", workspace:GetServerTimeNow() + ATTACK_TIME)
	end)

	-- the hooked player's own client reports the hook connecting; the server checks it
	-- (one report per player at most every 0.2 s: a blocked one tells every screen - spamming it flooded them, 2026-11-29)
	local lastReport = setmetatable({}, { __mode = "k" })
	strike.OnServerEvent:Connect(function(player, kind, dir, way)
		if lastReport[player] and os.clock() - lastReport[player] < 0.2 then
			return
		end
		lastReport[player] = os.clock()
		if (model:GetAttribute("Health") or 1) <= 0 or model:GetAttribute("Dying") then return end -- (dead: hurts nobody - its last bite can arrive just after the kill)
		if (kind ~= "ram" and kind ~= "kick") or typeof(dir) ~= "Vector3" or dir ~= dir then
			return
		end
		local character = player.Character
		local humanoid = character and character:FindFirstChildOfClass("Humanoid")
		local root = character and character:FindFirstChild("HumanoidRootPart")
		if not humanoid or not root or humanoid.Health <= 0 then
			return
		end
		-- (any player can be hooked: the one who hit it, one its herd mates are defending against, or someone who
		-- crowds it / comes up to the sleeping herd at night; a client can only report a hook on its own character)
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
		if active[character] or character:GetAttribute("Ragdolled") == true then
			return -- (already down: not hit again - 2026-11-29)
		end
		local now = os.clock()
		if kind == "kick" then
			if lastKick[player] and now - lastKick[player] < KICK_COOLDOWN then
				return
			end
			lastKick[player] = now
			humanoid:TakeDamage(KICK_DAMAGE)
			if humanoid.Health > 0 and not active[character] then
				ragdoll(player, character, humanoid, root, push.Unit, KICK_SPEED, KICK_UP, KICK_RAGDOLL)
			end
			return
		end
		if lastRam[player] and now - lastRam[player] < RAM_COOLDOWN then
			return
		end
		lastRam[player] = now
		humanoid:TakeDamage(RAM_DAMAGE)
		if humanoid.Health > 0 and not active[character] then
			ragdoll(player, character, humanoid, root, push.Unit)
		end
	end)

	Players.PlayerRemoving:Connect(function(player)
		lastRam[player] = nil
		lastKick[player] = nil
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
-- every buffalo, including ones added later
-- ============================================================================================
for _, m in ipairs(CollectionService:GetTagged("Buffalo")) do
	task.spawn(setupBuffalo, m)
end
CollectionService:GetInstanceAddedSignal("Buffalo"):Connect(function(m)
	task.spawn(setupBuffalo, m)
end)