local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local player = Players.LocalPlayer
player.CameraMode = Enum.CameraMode.LockFirstPerson
local sprintRequest = ReplicatedStorage:WaitForChild("SprintRequest")
local HorizonSettings = require(ReplicatedStorage:WaitForChild("HorizonSettings"))
local sprinting = false
local crouching = false
local refreshAnimation
local cleanupCharacter
local generation = 0
local sentSprinting
local sentCrouching
local nextSwimSprintTime = 0
local LAND_ANIMATION_ID = "rbxassetid://99413416460353"
local MIN_LAND_AIR_TIME = 0.2
local JUMP_ANIMATION_ID = "rbxassetid://112355985088985"
local JUMP_ANIMATION_LENGTH = 0.467
local LAND_FADE_IN = 0.12
local LAND_BLEND_OUT_AT = 0.3
local LAND_FADE_OUT = 0.35
local CROUCH_WALK_TOOL_ANIMATION_ID = ""
local CROUCH_WALK_SPEED = 8

local function wantedSpeed()
	return crouching and 8 or (sprinting and 24 or 16)
end

local function applySpeed()
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if humanoid and humanoid.WalkSpeed > 0 then
		humanoid.WalkSpeed = wantedSpeed()
	end
end

local function publish()
	player:SetAttribute("Sprinting", sprinting)
	player:SetAttribute("Crouching", crouching)
end

local function setSprinting(value)
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	local swimming = humanoid and humanoid:GetState() == Enum.HumanoidStateType.Swimming
	if swimming then
		if value and not sprinting and os.clock() < nextSwimSprintTime then
			publish()
			return
		end
		if not value and sprinting then
			nextSwimSprintTime = os.clock() + 0.5
		end
	end
	sprinting = value
	applySpeed()
	if sentSprinting ~= sprinting or sentCrouching ~= crouching then
		sentSprinting = sprinting
		sentCrouching = crouching
		sprintRequest:FireServer(sprinting, crouching)
	end
	publish()
	if refreshAnimation then
		refreshAnimation()
	end
end

sprintRequest.OnClientEvent:Connect(function(accepted)
	if accepted == false then
		setSprinting(false)
	end
end)

local function setupCharacter(character)
	generation = generation + 1
	local currentGeneration = generation
	nextSwimSprintTime = 0
	crouching = false
	setSprinting(false)
	if cleanupCharacter then
		cleanupCharacter()
	end

	local humanoid = character:WaitForChild("Humanoid")
	humanoid:GetPropertyChangedSignal("WalkSpeed"):Connect(function()
		local speed = humanoid.WalkSpeed
		if (speed == 8 or speed == 16 or speed == 24) and speed ~= wantedSpeed() then
			humanoid.WalkSpeed = wantedSpeed()
		end
	end)
	applySpeed()
	local animator = humanoid:WaitForChild("Animator")
	local animateScript = character:WaitForChild("Animate")
	if generation ~= currentGeneration or player.Character ~= character then
		return
	end

	local animation = Instance.new("Animation")
	animation.AnimationId = "rbxassetid://121782670580932"
	local runTrack = animator:LoadAnimation(animation)
	runTrack.Looped = true
	runTrack.Priority = Enum.AnimationPriority.Movement
	local walkAnimation = Instance.new("Animation")
	walkAnimation.AnimationId = "rbxassetid://93094589519202"
	local walkTrack = animator:LoadAnimation(walkAnimation)
	walkTrack.Looped = true
	walkTrack.Priority = Enum.AnimationPriority.Movement
	local crouchIdleAnimation = Instance.new("Animation")
	crouchIdleAnimation.AnimationId = "rbxassetid://107065804871620"
	local crouchIdleTrack = animator:LoadAnimation(crouchIdleAnimation)
	crouchIdleTrack.Looped = true
	crouchIdleTrack.Priority = Enum.AnimationPriority.Movement
	local crouchWalkAnimation = Instance.new("Animation")
	crouchWalkAnimation.AnimationId = "rbxassetid://95636932582973"
	local crouchWalkTrack = animator:LoadAnimation(crouchWalkAnimation)
	crouchWalkTrack.Looped = true
	crouchWalkTrack.Priority = Enum.AnimationPriority.Movement
	local crouchWalkToolAnimation
	local crouchWalkToolTrack
	if CROUCH_WALK_TOOL_ANIMATION_ID ~= "" then
		crouchWalkToolAnimation = Instance.new("Animation")
		crouchWalkToolAnimation.AnimationId = CROUCH_WALK_TOOL_ANIMATION_ID
		crouchWalkToolTrack = animator:LoadAnimation(crouchWalkToolAnimation)
		crouchWalkToolTrack.Looped = true
		crouchWalkToolTrack.Priority = Enum.AnimationPriority.Movement
	end
	local idleAnimation = Instance.new("Animation")
	idleAnimation.AnimationId = "rbxassetid://138098611167547"
	local idleTrack = animator:LoadAnimation(idleAnimation)
	idleTrack.Looped = true
	idleTrack.Priority = Enum.AnimationPriority.Idle
	local swimIdleAnimation = Instance.new("Animation")
	swimIdleAnimation.AnimationId = "rbxassetid://124967657686211"
	local swimIdleTrack = animator:LoadAnimation(swimIdleAnimation)
	swimIdleTrack.Looped = true
	swimIdleTrack.Priority = Enum.AnimationPriority.Movement
	local swimSlowAnimation = Instance.new("Animation")
	swimSlowAnimation.AnimationId = "rbxassetid://88755426558295"
	local swimSlowTrack = animator:LoadAnimation(swimSlowAnimation)
	swimSlowTrack.Looped = true
	swimSlowTrack.Priority = Enum.AnimationPriority.Movement
	local swimFastAnimation = Instance.new("Animation")
	swimFastAnimation.AnimationId = "rbxassetid://105647010089731"
	local swimFastTrack = animator:LoadAnimation(swimFastAnimation)
	swimFastTrack.Looped = true
	swimFastTrack.Priority = Enum.AnimationPriority.Movement
	local landAnimation
	local landTrack
	if LAND_ANIMATION_ID ~= "" then
		landAnimation = Instance.new("Animation")
		landAnimation.AnimationId = LAND_ANIMATION_ID
		landTrack = animator:LoadAnimation(landAnimation)
		landTrack.Looped = false
		landTrack.Priority = Enum.AnimationPriority.Action3
	end
	local airAnimation = Instance.new("Animation")
	airAnimation.AnimationId = JUMP_ANIMATION_ID
	local airTrack = animator:LoadAnimation(airAnimation)
	airTrack.Looped = false
	airTrack.Priority = Enum.AnimationPriority.Action2
	local airToken = 0
	local landToken = 0
	local airStartTime

	local function getAirLength()
		return airTrack.Length > 0 and airTrack.Length or JUMP_ANIMATION_LENGTH
	end

	local function stopAirPose(fadeTime)
		airToken = airToken + 1
		if airTrack.IsPlaying then
			airTrack:Stop(fadeTime)
		end
	end

	local function playAirPose(fromStart)
		airToken = airToken + 1
		local token = airToken
		local length = getAirLength()
		if fromStart then
			airTrack:Play(0.1, 1, 1)
			airTrack.TimePosition = 0
			task.delay(length - 0.03, function()
				if token == airToken and airTrack.IsPlaying then
					airTrack.TimePosition = length - 0.01
					airTrack:AdjustSpeed(0)
				end
			end)
		else
			airTrack:Play(0.25, 1, 0)
			airTrack.TimePosition = length - 0.01
		end
	end

	local function stopLanding(fadeTime)
		landToken = landToken + 1
		if landTrack and landTrack.IsPlaying then
			landTrack:Stop(fadeTime)
		end
	end

	local function playLanding(weight)
		landToken = landToken + 1
		local token = landToken
		landTrack:Play(LAND_FADE_IN, weight, 1)
		stopAirPose(LAND_FADE_IN)
		task.delay(LAND_BLEND_OUT_AT, function()
			if token == landToken and landTrack.IsPlaying then
				landTrack:Stop(LAND_FADE_OUT)
			end
		end)
	end
	local movementTracks = {runTrack, walkTrack, crouchIdleTrack, crouchWalkTrack, idleTrack, swimIdleTrack, swimSlowTrack, swimFastTrack}
	if crouchWalkToolTrack then
		table.insert(movementTracks, crouchWalkToolTrack)
	end
	local activeTrack
	local connections = {}
	local mutedTracks = {}

	local function isLocomotion(track)
		if table.find(movementTracks, track) or not track.Animation then
			return false
		end
		for _, name in ipairs({"walk", "run", "idle", "swim", "swimidle", "jump"}) do -- (UPDATE 141: and its jump)
			local folder = animateScript:FindFirstChild(name)
			if folder then
				for _, item in ipairs(folder:GetDescendants()) do
					if item:IsA("Animation") and item.AnimationId == track.Animation.AnimationId then
						return true
					end
				end
			end
		end
		return false
	end

	local function muteTrack(track)
		if isLocomotion(track) then
			if mutedTracks[track] == nil then
				mutedTracks[track] = track.WeightTarget
			end
			-- (UPDATE 141, 2026-12-06, user video 18_46_59: arms flailing walking on the raft) at once, no fade: since UPDATE
			-- 140 the default Animate's walk / run / idle / jump are Roblox's own R6 ones (big arm swings), not our clips -
			-- the 0.1 s fade-outs showed them on every step on / off the ground
			track:AdjustWeight(0, 0)
		end
	end

	local function restoreWalking()
		for track, weight in pairs(mutedTracks) do
			if track.IsPlaying then
				track:AdjustWeight(weight > 0 and weight or 1, 0.1)
			end
		end
		table.clear(mutedTracks)
	end

	refreshAnimation = function()
		local state = humanoid:GetState()
		local moving = humanoid.MoveDirection.Magnitude > 0.01
		local grounded = state == Enum.HumanoidStateType.Running or state == Enum.HumanoidStateType.RunningNoPhysics
		local nextTrack
		if state == Enum.HumanoidStateType.Swimming and humanoid.Health > 0 then
			if moving then
				nextTrack = sprinting and swimFastTrack or swimSlowTrack
			else
				nextTrack = swimIdleTrack
			end
		elseif grounded and humanoid.Health > 0 then
			if crouching then
				if moving then
					nextTrack = (crouchWalkToolTrack and character:FindFirstChildOfClass("Tool")) and crouchWalkToolTrack or crouchWalkTrack
				else
					nextTrack = crouchIdleTrack
				end
			elseif moving then
				nextTrack = sprinting and runTrack or walkTrack
			else
				nextTrack = idleTrack
			end
		end
		local syncTrack
		if crouchWalkToolTrack and nextTrack == crouchWalkToolTrack and crouchWalkTrack.IsPlaying then
			syncTrack = crouchWalkTrack
		elseif crouchWalkToolTrack and nextTrack == crouchWalkTrack and crouchWalkToolTrack.IsPlaying then
			syncTrack = crouchWalkToolTrack
		end
		local syncTime = syncTrack and syncTrack.TimePosition
		local syncSpeed = syncTrack and syncTrack.Speed
		activeTrack = nextTrack
		for _, track in ipairs(movementTracks) do
			if track ~= nextTrack and track.IsPlaying then
				track:Stop(0.1)
			end
		end
		if nextTrack then
			if not nextTrack.IsPlaying then
				-- (2026-12-06, user: "going back and forth" standing on the raft - the idle leans the torso 5.7 deg every 2 s) the idle
				-- plays at 0.4 weight: the same breathing, a 2.3 deg lean
				nextTrack:Play(0.1, nextTrack == idleTrack and 0.4 or 1)
				if syncTime then
					nextTrack.TimePosition = syncTime
					nextTrack:AdjustSpeed(syncSpeed)
				end
			end
			for _, track in ipairs(animator:GetPlayingAnimationTracks()) do
				muteTrack(track)
			end
			-- (UPDATE 141: and none of ours - in the air, climbing, sitting: the default Animate's walk / run / idle / jump stay
			-- muted all the same - they're Roblox's own R6 ones now, never ours; its climb / sit / fall still play)
		end
	end

	table.insert(connections, humanoid.Running:Connect(refreshAnimation))
	table.insert(connections, humanoid.Running:Connect(function(speed)
		local rate = math.clamp(speed / CROUCH_WALK_SPEED, 0.5, 1.5)
		crouchWalkTrack:AdjustSpeed(rate)
		if crouchWalkToolTrack then
			crouchWalkToolTrack:AdjustSpeed(rate)
		end
	end))
	table.insert(connections, character.ChildAdded:Connect(function(child)
		if child:IsA("Tool") and refreshAnimation then
			refreshAnimation()
		end
	end))
	table.insert(connections, character.ChildRemoved:Connect(function(child)
		if child:IsA("Tool") and refreshAnimation then
			refreshAnimation()
		end
	end))
	table.insert(connections, humanoid.Swimming:Connect(refreshAnimation))
	table.insert(connections, humanoid.StateChanged:Connect(function(_, state)
		if state == Enum.HumanoidStateType.Jumping then
			stopLanding(0.1)
			playAirPose(true)
		elseif state == Enum.HumanoidStateType.Freefall then
			airStartTime = os.clock()
			if not airTrack.IsPlaying then
				playAirPose(false)
			end
		elseif state == Enum.HumanoidStateType.Landed then
			if landTrack and airStartTime and os.clock() - airStartTime >= MIN_LAND_AIR_TIME and humanoid.Health > 0 then
				playLanding(humanoid.MoveDirection.Magnitude > 0.01 and 0.5 or 1)
			else
				stopAirPose(0.2)
			end
			airStartTime = nil
		elseif state == Enum.HumanoidStateType.Swimming or state == Enum.HumanoidStateType.Dead or state == Enum.HumanoidStateType.Climbing or state == Enum.HumanoidStateType.Seated then
			stopLanding(0.1)
			stopAirPose(0.15)
		end
		if state == Enum.HumanoidStateType.Jumping then
			crouching = false
			setSprinting(false)
		elseif state == Enum.HumanoidStateType.Swimming and crouching then
			crouching = false
			setSprinting(false)
		end
		refreshAnimation()
	end))
	table.insert(connections, humanoid:GetPropertyChangedSignal("MoveDirection"):Connect(refreshAnimation))
	table.insert(connections, animator.AnimationPlayed:Connect(function(track)
		muteTrack(track) -- (UPDATE 141: always - not only while one of ours plays)
	end))
	-- (2026-12-04, user video: standing still on a raft someone else sails, after a jump on it, the legs walked) the
	-- default Animate plays its walk whenever the Humanoid's speed > 0 - on a sailing raft that's the raft's own speed -
	-- and one let back in during the jump (restoreWalking) went on playing unmuted. Every frame: any of its locomotion
	-- tracks showing again while ours plays is muted again
	local locoById = {}
	-- (2026-12-05, user: "when i swim faster it gets faster") the crawl's strokes keep pace with the swim: speed / 16
	-- (the swim WalkSpeed - 24 sprinting = 1.5x), eased; the first-person arms (ToolViewModelClient SWIM) follow the clip
	local swimRate = 1
	table.insert(connections, game:GetService("RunService").PreAnimation:Connect(function(dt)
		if activeTrack == swimSlowTrack or activeTrack == swimFastTrack then
			local root = character:FindFirstChild("HumanoidRootPart")
			local rate = root and math.clamp(root.AssemblyLinearVelocity.Magnitude / 16, 0.7, 1.6) or 1
			swimRate += (rate - swimRate) * math.min(1, dt * 4)
			if math.abs(activeTrack.Speed - swimRate) > 0.01 then
				activeTrack:AdjustSpeed(swimRate)
			end
		end
	end))
	table.insert(connections, game:GetService("RunService").PreAnimation:Connect(function()
		-- (UPDATE 141: every frame, whether one of ours plays or not)
		for _, track in ipairs(animator:GetPlayingAnimationTracks()) do
			if track.WeightTarget > 0 and track.Animation and not table.find(movementTracks, track) then -- (ours share its walk's id)
				local id = track.Animation.AnimationId
				if locoById[id] == nil then
					locoById[id] = isLocomotion(track)
				end
				if locoById[id] then
					muteTrack(track)
				end
			end
		end
	end))

	cleanupCharacter = function()
		refreshAnimation = nil
		for _, connection in ipairs(connections) do
			connection:Disconnect()
		end
		activeTrack = nil
		for _, track in ipairs(movementTracks) do
			track:Stop(0)
		end
		restoreWalking()
		for _, track in ipairs(movementTracks) do
			track:Destroy()
		end
		airToken = airToken + 1
		landToken = landToken + 1
		airTrack:Stop(0)
		airTrack:Destroy()
		airAnimation:Destroy()
		if landTrack then
			landTrack:Stop(0)
			landTrack:Destroy()
		end
		if landAnimation then
			landAnimation:Destroy()
		end
		if crouchWalkToolAnimation then
			crouchWalkToolAnimation:Destroy()
		end
		swimIdleAnimation:Destroy()
		swimSlowAnimation:Destroy()
		swimFastAnimation:Destroy()
		crouchIdleAnimation:Destroy()
		crouchWalkAnimation:Destroy()
		idleAnimation:Destroy()
		walkAnimation:Destroy()
		animation:Destroy()
		cleanupCharacter = nil
	end
	refreshAnimation()
end

local function isKey(input, id)
	local key = HorizonSettings.bind(id)
	if not key then
		return false
	end
	if input.KeyCode == key then
		return true
	end
	return key == Enum.KeyCode.LeftShift and input.KeyCode == Enum.KeyCode.RightShift
end

local function keyHeld(id)
	local key = HorizonSettings.bind(id)
	if not key then
		return false
	end
	return UserInputService:IsKeyDown(key) or (key == Enum.KeyCode.LeftShift and UserInputService:IsKeyDown(Enum.KeyCode.RightShift))
end

local pad = { modals = {}, menuAt = -10 }
do
	local GuiService = game:GetService("GuiService")
	local playerGui = player:WaitForChild("PlayerGui")
	local function trackModal(d)
		if d:IsA("GuiButton") and d.Modal then
			table.insert(pad.modals, d)
		end
	end
	for _, d in ipairs(playerGui:GetDescendants()) do
		trackModal(d)
	end
	playerGui.DescendantAdded:Connect(trackModal)
	local function modalShown()
		for i = #pad.modals, 1, -1 do
			local b = pad.modals[i]
			if not b:IsDescendantOf(playerGui) then
				table.remove(pad.modals, i)
			elseif b.Modal then
				local node, shown = b, true
				while node and not node:IsA("LayerCollector") do
					if node:IsA("GuiObject") and not node.Visible then
						shown = false
						break
					end
					node = node.Parent
				end
				if shown and node and node.Enabled then
					return true
				end
			end
		end
		return false
	end
	pad.menuOpen = function()
		return GuiService.SelectedObject ~= nil or modalShown()
	end
	game:GetService("RunService").Heartbeat:Connect(function()
		if pad.menuOpen() then
			pad.menuAt = os.clock()
		end
	end)
	pad.free = function()
		return os.clock() - pad.menuAt > 0.2 and not pad.menuOpen()
	end
end

do
	local ContextActionService = game:GetService("ContextActionService")
	local GuiService = game:GetService("GuiService")
	local function setJump(on)
		pad.jumpHeld = on or nil
		local character = player.Character
		local humanoid = character and character:FindFirstChildOfClass("Humanoid")
		if humanoid then
			humanoid.Jump = on
		end
	end
	local function jumpAction(_, state)
		if state == Enum.UserInputState.Begin then
			if pad.free() and not UserInputService:GetFocusedTextBox() then
				setJump(true)
				return Enum.ContextActionResult.Sink
			end
		elseif pad.jumpHeld then
			setJump(false)
			return Enum.ContextActionResult.Sink
		end
		return Enum.ContextActionResult.Pass
	end
	local function blockA()
		if GuiService.SelectedObject == nil then
			return Enum.ContextActionResult.Sink
		end
		return Enum.ContextActionResult.Pass
	end
	local function applyJump()
		ContextActionService:UnbindAction("HorizonPadJump")
		ContextActionService:UnbindAction("HorizonPadJumpBlock")
		if pad.jumpHeld then
			setJump(false)
		end
		local key = HorizonSettings.padBind("Jump")
		if key and key ~= Enum.KeyCode.ButtonA then
			ContextActionService:BindActionAtPriority("HorizonPadJump", jumpAction, false, Enum.ContextActionPriority.High.Value, key)
			ContextActionService:BindActionAtPriority("HorizonPadJumpBlock", blockA, false, Enum.ContextActionPriority.High.Value - 1, Enum.KeyCode.ButtonA)
		end
	end
	game:GetService("RunService"):BindToRenderStep("HorizonPadJump", Enum.RenderPriority.Input.Value + 1, function()
		if not pad.jumpHeld then
			return
		end
		if pad.menuOpen() then
			setJump(false)
			return
		end
		local character = player.Character
		local humanoid = character and character:FindFirstChildOfClass("Humanoid")
		if humanoid then
			humanoid.Jump = true
		end
	end)
	HorizonSettings.Changed:Connect(function(name)
		if name == "padbinds" then
			applyJump()
			if pad.sprintHeld then
				pad.sprintHeld = nil
				if HorizonSettings.get("sprint") == "Hold" and not keyHeld("Sprint") then
					setSprinting(false)
				end
			end
			pad.crouchHeld = nil
		end
	end)
	applyJump()
end

local function canCrouch()
	if player:GetAttribute("Grappling") then
		return false
	end
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	return not (humanoid and humanoid:GetState() == Enum.HumanoidStateType.Swimming)
end

local function setCrouching(value)
	crouching = value
	setSprinting(false)
	if refreshAnimation then
		refreshAnimation()
	end
end

UserInputService.InputBegan:Connect(function(input, gameProcessed)
	local padCrouch = input.KeyCode == HorizonSettings.padBind("Crouch") and pad.free()
	local padSprint = input.KeyCode == HorizonSettings.padBind("Sprint") and pad.free()
	if gameProcessed and not (padCrouch or padSprint) then
		return
	end
	if padCrouch then
		pad.crouchHeld = true
	elseif padSprint then
		pad.sprintHeld = true
	end
	if isKey(input, "Crouch") or padCrouch then
		if not canCrouch() then
			return
		end
		if HorizonSettings.get("crouch") == "Hold" then
			setCrouching(true)
		else
			setCrouching(not crouching)
		end
	elseif isKey(input, "Sprint") or padSprint then
		if HorizonSettings.get("sprint") == "Hold" then
			if not crouching then
				setSprinting(true)
			end
		elseif sprinting then
			setSprinting(false)
		else
			crouching = false
			setSprinting(true)
		end
	end
end)

UserInputService.InputEnded:Connect(function(input)
	local padCrouch = input.KeyCode == HorizonSettings.padBind("Crouch") and pad.crouchHeld
	local padSprint = input.KeyCode == HorizonSettings.padBind("Sprint") and pad.sprintHeld
	if padCrouch then
		pad.crouchHeld = nil
	elseif padSprint then
		pad.sprintHeld = nil
	end
	if isKey(input, "Sprint") or padSprint then
		if HorizonSettings.get("sprint") == "Hold" and not keyHeld("Sprint") and not pad.sprintHeld then
			setSprinting(false)
		end
	elseif isKey(input, "Crouch") or padCrouch then
		if HorizonSettings.get("crouch") == "Hold" and crouching then
			setCrouching(false)
		end
	end
end)

player:GetAttributeChangedSignal("Sprinting"):Connect(function()
	local want = player:GetAttribute("Sprinting") == true
	if want == sprinting then
		return
	end
	if want then
		crouching = false
	end
	setSprinting(want)
end)

player:GetAttributeChangedSignal("Crouching"):Connect(function()
	local want = player:GetAttribute("Crouching") == true
	if want == crouching then
		return
	end
	if want and not canCrouch() then
		publish()
		return
	end
	setCrouching(want)
end)

UserInputService.WindowFocusReleased:Connect(function()
	setSprinting(false)
end)

player.CharacterRemoving:Connect(function()
	crouching = false
	generation = generation + 1
	setSprinting(false)
	if cleanupCharacter then
		cleanupCharacter()
	end
end)

player.CharacterAdded:Connect(setupCharacter)
if player.Character then
	task.spawn(setupCharacter, player.Character)
end

local crouchView = { w = 0 }
game:GetService("RunService"):BindToRenderStep("CrouchCameraUndo", Enum.RenderPriority.Camera.Value - 1, function()
	local camera = workspace.CurrentCamera
	if crouchView.applied and camera then
		camera.CFrame += Vector3.new(0, crouchView.applied, 0)
		camera.Focus += Vector3.new(0, crouchView.applied, 0)
	end
	crouchView.applied = nil
end)
game:GetService("RunService"):BindToRenderStep("CrouchCamera", Enum.RenderPriority.Camera.Value + 1, function(dt)
	local camera = workspace.CurrentCamera
	local humanoid = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
	local want = (crouching and humanoid and humanoid.Health > 0 and camera and camera.CameraSubject == humanoid) and 1 or 0
	crouchView.w += (want - crouchView.w) * math.min(1, dt * 8)
	if crouchView.w < 0.001 or not camera then
		return
	end
	local drop = 1.1 * crouchView.w
	camera.CFrame -= Vector3.new(0, drop, 0)
	camera.Focus -= Vector3.new(0, drop, 0)
	crouchView.applied = drop
end)
