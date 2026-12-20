-- DeathRagdoll (Script, ServerScriptService) - 2026-11-25
-- Characters ragdoll when they die instead of Roblox's break-apart: players, zombies and every other Humanoid,
-- also ones added later. Each body joint (Motor6D) becomes a loose ball socket with limits (like the animals'
-- knock-down ragdoll), the limbs collide with the ground, and joined parts don't collide with each other.

local Players = game:GetService("Players")
local CollectionService = game:GetService("CollectionService")

local LIMIT = 65 -- how far a joint may swing (degrees)
local TWIST = 50 -- how far a joint may twist (degrees)
local NECK_LIMIT = 40

local function ragdoll(character, humanoid)
	-- (zombies have their own: ZombieRagdoll - 2026-11-26)
	-- (a player named "Zombie..." is still a player: ragdolled here - 2026-11-29)
	if (character.Name:match("^Zombie") or CollectionService:HasTag(character, "Zombie"))
		and not Players:GetPlayerFromCharacter(character) then
		return
	end
	local root = character:FindFirstChild("HumanoidRootPart")
	local limbs = {}
	for _, motor in ipairs(character:GetDescendants()) do
		if motor:IsA("Motor6D") and motor.Part0 and motor.Part1 and motor.Part0 ~= root and motor.Part1 ~= root then
			limbs[motor.Part0], limbs[motor.Part1] = true, true
			local a0 = Instance.new("Attachment")
			a0.Name = "RagdollA0"
			a0.CFrame = motor.C0
			a0.Parent = motor.Part0
			local a1 = Instance.new("Attachment")
			a1.Name = "RagdollA1"
			a1.CFrame = motor.C1
			a1.Parent = motor.Part1
			local socket = Instance.new("BallSocketConstraint")
			socket.Name = "Ragdoll"
			socket.Attachment0, socket.Attachment1 = a0, a1
			socket.LimitsEnabled = true
			socket.UpperAngle = motor.Name == "Neck" and NECK_LIMIT or LIMIT
			socket.TwistLimitsEnabled = true
			socket.TwistLowerAngle, socket.TwistUpperAngle = -TWIST, TWIST
			socket.Parent = motor.Part0
			local noCollide = Instance.new("NoCollisionConstraint")
			noCollide.Name = "Ragdoll"
			noCollide.Part0, noCollide.Part1 = motor.Part0, motor.Part1
			noCollide.Parent = motor.Part0
			motor.Enabled = false
		end
	end
	-- the jointed body parts rest on the ground (not the root; clothing / hat overlay parts welded on stay as they are)
	for part in pairs(limbs) do
		part.CanCollide = true
	end
	if root then
		root.CanCollide = false
	end
	local animator = humanoid:FindFirstChildOfClass("Animator")
	if animator then
		for _, track in ipairs(animator:GetPlayingAnimationTracks()) do
			track:Stop(0)
		end
	end
end

local function setup(humanoid)
	if humanoid:GetAttribute("DeathRagdollReady") then
		return
	end
	humanoid:SetAttribute("DeathRagdollReady", true)
	humanoid.BreakJointsOnDeath = false
	humanoid.Died:Connect(function()
		local character = humanoid.Parent
		if character and character:IsA("Model") then
			ragdoll(character, humanoid)
		end
	end)
end

for _, d in ipairs(workspace:GetDescendants()) do
	if d:IsA("Humanoid") then
		setup(d)
	end
end
workspace.DescendantAdded:Connect(function(d)
	if d:IsA("Humanoid") then
		setup(d)
	end
end)
-- (players' characters: set before anything can kill them)
Players.PlayerAdded:Connect(function(player)
	player.CharacterAdded:Connect(function(character)
		local humanoid = character:WaitForChild("Humanoid", 10)
		if humanoid then
			setup(humanoid)
		end
	end)
end)
