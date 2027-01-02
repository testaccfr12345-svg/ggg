local Players = game:GetService("Players")
-- (the shield - 2026-11-27: an attack it meets doesn't land - ShieldBlock)
local ShieldModule = game:GetService("ServerStorage"):WaitForChild("ShieldBlock", 10)
local Shield = ShieldModule and require(ShieldModule) or { blocked = function() return false end }

local model = script.Parent
local body = model:WaitForChild("Goat")

local RAGDOLL_TIME = 3
local KNOCK_SPEED = 30
local KNOCK_UP = 18
local COOLDOWN = 6
local TERRITORY_DEFAULT = 80

local home = body.Position

local remote = model:FindFirstChild("Butt")
if not remote then
	remote = Instance.new("RemoteEvent")
	remote.Name = "Butt"
	remote.Parent = model
end

local lastButt = {}
local active = {}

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
	local rec = { made = {}, motors = {}, requiresNeck = humanoid.RequiresNeck }
	humanoid.RequiresNeck = false
	for _, motor in ipairs(character:GetDescendants()) do
		if motor:IsA("Motor6D") and motor.Enabled and motor.Part0 and motor.Part1 and motor.Part0 ~= root and motor.Part1 ~= root then
			local a0 = Instance.new("Attachment")
			a0.Name = "GoatRagdoll0"
			a0.CFrame = motor.C0
			a0.Parent = motor.Part0
			local a1 = Instance.new("Attachment")
			a1.Name = "GoatRagdoll1"
			a1.CFrame = motor.C1
			a1.Parent = motor.Part1
			local socket = Instance.new("BallSocketConstraint")
			socket.Name = "GoatRagdoll"
			socket.Attachment0 = a0
			socket.Attachment1 = a1
			socket.LimitsEnabled = true
			socket.UpperAngle = 55
			socket.TwistLimitsEnabled = true
			socket.TwistLowerAngle = -45
			socket.TwistUpperAngle = 45
			socket.Parent = motor.Part0
			local noCollide = Instance.new("NoCollisionConstraint")
			noCollide.Name = "GoatRagdoll"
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
					socket.Name = "GoatRagdoll"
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
				noCollide.Name = "GoatRagdoll"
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
	remote:FireClient(player, "ragdoll", dir * KNOCK_SPEED + Vector3.new(0, KNOCK_UP, 0), RAGDOLL_TIME)
	humanoid.Died:Once(function()
		restore(character)
	end)
	task.delay(RAGDOLL_TIME, function()
		if active[character] == rec then
			restore(character)
			if player.Parent == Players then
				remote:FireClient(player, "getup")
			end
		end
	end)
end

-- a client reports only its own player being butted; the server checks it before doing anything
remote.OnServerEvent:Connect(function(player, dir)
	if (model:GetAttribute("Health") or 1) <= 0 or model:GetAttribute("Dying") then return end -- (dead: hurts nobody - its last bite can arrive just after the kill)
	if typeof(dir) ~= "Vector3" or dir ~= dir then
		return
	end
	local flat = Vector3.new(dir.X, 0, dir.Z)
	if flat.Magnitude < 0.1 or flat.Magnitude > 10 then
		return
	end
	flat = flat.Unit
	local now = os.clock()
	if lastButt[player] and now - lastButt[player] < COOLDOWN then
		return
	end
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if not humanoid or not root or humanoid.Health <= 0 or active[character] or character:GetAttribute("Ragdolled") == true then
		return
	end
	local territory = model:GetAttribute("Territory")
	if typeof(territory) ~= "number" then
		territory = TERRITORY_DEFAULT
	end
	if (root.Position - home).Magnitude > territory + 25 + 400 then -- (+400: it moves home on the players' screens - 2026-11-29)
		return
	end
	lastButt[player] = now
	if Shield.blocked(character, flat, model) then
		return -- (the shield took it)
	end
	ragdoll(player, character, humanoid, root, flat)
end)

-- (dying: everyone it has down is stood up now - a second later it's taken out of the world, its get-up timer with it;
-- they stayed lying there for good, 2026-11-29)
model:GetAttributeChangedSignal("Dying"):Connect(function()
	if not model:GetAttribute("Dying") then
		return
	end
	for character in pairs(active) do
		restore(character)
		local p = Players:GetPlayerFromCharacter(character)
		if p then
			remote:FireClient(p, "getup")
		end
	end
end)

Players.PlayerRemoving:Connect(function(player)
	lastButt[player] = nil
end)