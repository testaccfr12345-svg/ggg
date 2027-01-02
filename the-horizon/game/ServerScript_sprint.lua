local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

game:GetService("StarterPlayer").CameraMode = Enum.CameraMode.LockFirstPerson

local sprintRequest = ReplicatedStorage:FindFirstChild("SprintRequest")
if not sprintRequest then
	sprintRequest = Instance.new("RemoteEvent")
	sprintRequest.Name = "SprintRequest"
	sprintRequest.Parent = ReplicatedStorage
end

local swimSprintStates = {}

Players.PlayerRemoving:Connect(function(player)
	swimSprintStates[player] = nil
end)

sprintRequest.OnServerEvent:Connect(function(player, sprinting, crouching)
	if typeof(sprinting) ~= "boolean" then
		return
	end

	if crouching == nil then
		crouching = false
	end
	if typeof(crouching) ~= "boolean" then
		return
	end

	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if not humanoid then
		return
	end

	local sprintState = swimSprintStates[player]
	if not sprintState or sprintState.character ~= character then
		sprintState = {character = character, sprinting = false, nextStart = 0}
		swimSprintStates[player] = sprintState
	end
	if humanoid:GetState() == Enum.HumanoidStateType.Swimming then
		if sprinting and not sprintState.sprinting and os.clock() < sprintState.nextStart then
			sprintRequest:FireClient(player, false)
			return
		end
		if not sprinting and sprintState.sprinting then
			sprintState.nextStart = os.clock() + 0.5
		end
	end
	sprintState.sprinting = sprinting

	humanoid.WalkSpeed = crouching and 8 or (sprinting and 24 or 16)
end)

local function setCharacterAnimations(character)
	local humanoid = character:WaitForChild("Humanoid")
	local animator = humanoid:WaitForChild("Animator")

	humanoid.WalkSpeed = 16

	-- (2026-12-06, user video: other players' walks didn't show - "why the animations dont show") the default Animate
	-- keeps Roblox's own R6 walk / run / idle / jump: the walk, run, idle and jump everyone sees are StarterPlayerScripts'
	-- LocalScript's tracks. Roblox sends a player's animations to the others by animation id - two tracks with the same
	-- id (this Animate's and the LocalScript's, the Animate's muted to weight 0 by the LocalScript) came out as one, muted
	-- or stopped: the legs stood still on everyone else's screen. (No more stopping every track here on spawn either - it
	-- could stop the LocalScript's first idle for the others while it went on playing on the player's own screen.)
	local animateScript = character:WaitForChild("Animate")
	animateScript.walk.WalkAnim.AnimationId = "http://www.roblox.com/asset/?id=180426354"
	animateScript.run.RunAnim.AnimationId = "http://www.roblox.com/asset/?id=180426354"
	animateScript.jump.JumpAnim.AnimationId = "http://www.roblox.com/asset/?id=125750702"
	animateScript.idle.Animation1.AnimationId = "http://www.roblox.com/asset/?id=180435571"
	animateScript.idle.Animation2.AnimationId = "http://www.roblox.com/asset/?id=180435792"
end

local function setupPlayer(player)
	player.CameraMode = Enum.CameraMode.LockFirstPerson
	player.CharacterAppearanceLoaded:Connect(setCharacterAnimations)
	player.CharacterAdded:Connect(setCharacterAnimations) -- (the Caveman StarterCharacter never loads an avatar appearance)

	if player.Character then
		setCharacterAnimations(player.Character)
	end
end

Players.PlayerAdded:Connect(setupPlayer)

for _, player in ipairs(Players:GetPlayers()) do
	setupPlayer(player)
end
