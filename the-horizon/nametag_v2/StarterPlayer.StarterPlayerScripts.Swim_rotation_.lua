local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local correctionAngle = math.rad(90)
local swimIds = {
	["88755426558295"] = true,
	["105647010089731"] = true,
}
local characters = {}
local playerConnections = {}

local function undoCorrection(record)
	if record.applied and record.joint and record.joint.Parent then
		record.joint.Transform = record.applied:Inverse() * record.joint.Transform
	end
	record.applied = nil
end

local function removeCharacter(character)
	local record = characters[character]
	if not record then
		return
	end
	undoCorrection(record)
	if record.addedConnection then
		record.addedConnection:Disconnect()
	end
	characters[character] = nil
end

local function addCharacter(character)
	if characters[character] then
		return
	end
	local record = {}
	characters[character] = record

	local function inspect(item)
		if item:IsA("Humanoid") then
			record.humanoid = item
		elseif item:IsA("Animator") and item.Parent and item.Parent:IsA("Humanoid") then
			record.animator = item
		elseif item:IsA("Motor6D") or item:IsA("AnimationConstraint") then
			if item.Part0 and item.Part1 and item.Part0.Name == "HumanoidRootPart" and item.Part1.Name == "Torso" then
				record.joint = item
			end
		end
	end

	record.addedConnection = character.DescendantAdded:Connect(inspect)
	for _, item in ipairs(character:GetDescendants()) do
		inspect(item)
	end
end

local function addPlayer(player)
	if playerConnections[player] then
		return
	end
	playerConnections[player] = {
		player.CharacterAdded:Connect(addCharacter),
		player.CharacterRemoving:Connect(removeCharacter),
	}
	if player.Character then
		addCharacter(player.Character)
	end
end

Players.PlayerAdded:Connect(addPlayer)
Players.PlayerRemoving:Connect(function(player)
	if player.Character then
		removeCharacter(player.Character)
	end
	local connections = playerConnections[player]
	if connections then
		for _, connection in ipairs(connections) do
			connection:Disconnect()
		end
	end
	playerConnections[player] = nil
end)

for _, player in ipairs(Players:GetPlayers()) do
	addPlayer(player)
end

RunService.PreAnimation:Connect(function()
	for _, record in pairs(characters) do
		undoCorrection(record)
	end
end)

RunService.PreSimulation:Connect(function()
	for character, record in pairs(characters) do
		local humanoid = record.humanoid
		local animator = record.animator
		local joint = record.joint
		if character.Parent and humanoid and humanoid.Parent and animator and animator.Parent and joint and joint.Parent and humanoid.Health > 0 and humanoid:GetState() == Enum.HumanoidStateType.Swimming then
			local weight = 0
			for _, track in ipairs(animator:GetPlayingAnimationTracks()) do
				local animation = track.Animation
				local id = animation and animation.AnimationId:match("%d+")
				if id and swimIds[id] then
					weight = weight + track.WeightCurrent
				end
			end
			weight = math.clamp(weight, 0, 1)
			if weight > 0.001 then
				local basis = joint.C0.Rotation
				local correction = basis:Inverse() * CFrame.Angles(correctionAngle * weight, 0, 0) * basis
				joint.Transform = correction * joint.Transform
				record.applied = correction
			end
		end
	end
end)
