local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local player = Players.LocalPlayer
local template = ReplicatedStorage:WaitForChild("BareFistAnim1")
local viewModel = template:Clone()
-- (drawn small and close - ViewModelLook.VM_SCALE: never into the ground / walls / bodies; the Animator's animation
-- scales with the model, its placement is scaled below)
local VM_SCALE = require(ReplicatedStorage:WaitForChild("ViewModelLook")).VM_SCALE
viewModel:ScaleTo(VM_SCALE)
local root = viewModel:WaitForChild("HumanoidRootPart")
local controller = viewModel:WaitForChild("Animation")
local animator = controller:WaitForChild("Animator")
local offset = CFrame.new(0.05, -0.01, 0.1)
local offsetModule = viewModel:FindFirstChild("offset")
if offsetModule and offsetModule:IsA("ModuleScript") then
	local success, value = pcall(require, offsetModule)
	if success and typeof(value) == "CFrame" then
		offset = value
	end
end

local armParts = {}
local originalTransparency = {}
for _, item in ipairs(viewModel:GetDescendants()) do
	if item:IsA("BasePart") then
		item.Anchored = item == root
		item.CanCollide = false
		item.CanTouch = false
		item.CanQuery = false
		item.CastShadow = false
		item.Massless = true
		if item.Name == "Left Arm" or item.Name == "Right Arm" then
			table.insert(armParts, item)
			originalTransparency[item] = item.Transparency
		else
			item.Transparency = 1
		end
		item.LocalTransparencyModifier = 1
	elseif item:IsA("Trail") or item:IsA("ParticleEmitter") or item:IsA("Beam") then
		item.Enabled = false
	elseif item:IsA("BaseScript") then
		item.Enabled = false
	end
end

-- (the arms in the player's own skin colour and shirt, a little bigger; smooth sway / walk bob - ViewModelLook)
local Look = require(ReplicatedStorage:WaitForChild("ViewModelLook"))
local motion = Look.newMotion()
local dressConnection
local armorConnection
local function dressFor(char)
	if dressConnection then
		dressConnection:Disconnect()
		dressConnection = nil
	end
	if armorConnection then
		armorConnection:Disconnect()
		armorConnection = nil
	end
	Look.dress(viewModel, char, Look.ARM * VM_SCALE)
	if char then
		-- (the avatar's shirt / colours can arrive a moment after the character)
		dressConnection = char.ChildAdded:Connect(function(c)
			if c:IsA("Shirt") or c:IsA("BodyColors") then
				task.defer(Look.dress, viewModel, char, Look.ARM * VM_SCALE)
			end
		end)
		armorConnection = char:GetAttributeChangedSignal("ArmorSet"):Connect(function()
			task.defer(Look.dress, viewModel, char, Look.ARM * VM_SCALE)
		end)
	end
end
dressFor(player.Character)

local rootToPivot = root.CFrame:ToObjectSpace(viewModel:GetPivot())
viewModel.Parent = workspace.CurrentCamera or workspace

local function loadTrack(id, priority, looped)
	local animation = Instance.new("Animation")
	animation.AnimationId = "rbxassetid://" .. id
	animation.Parent = viewModel
	local track = animator:LoadAnimation(animation)
	track.Priority = priority
	track.Looped = looped
	return track
end

local idle = loadTrack("71537188856877", Enum.AnimationPriority.Idle, true)
local leftPunch = loadTrack("138859618478076", Enum.AnimationPriority.Action, false)
local rightPunch = loadTrack("73686184800980", Enum.AnimationPriority.Action, false)
local visible = false
local nextLeft = true
local nextPunchTime = 0
local character = player.Character
local humanoid
local head

local function setVisible(value)
	if visible == value then
		return
	end
	visible = value
	for _, part in ipairs(armParts) do
		part.Transparency = originalTransparency[part]
		part.LocalTransparencyModifier = value and 0 or 1
	end
	for _, piece in ipairs(viewModel:GetChildren()) do
		if piece:GetAttribute("VMArmor") then
			piece.LocalTransparencyModifier = value and 0 or 1
		end
	end
	if value then
		idle:Play(0.1)
	else
		idle:Stop(0)
		leftPunch:Stop(0)
		rightPunch:Stop(0)
		nextPunchTime = 0
		nextLeft = true
	end
end

local function onCharacterAdded(newCharacter)
	character = newCharacter
	humanoid = nil
	head = nil
	setVisible(false)
	dressFor(newCharacter)
end

local addedConnection = player.CharacterAdded:Connect(onCharacterAdded)
local removingConnection = player.CharacterRemoving:Connect(function(oldCharacter)
	if character == oldCharacter then
		character = nil
		humanoid = nil
		head = nil
		setVisible(false)
	end
end)

local fistPull = {} -- (ViewModelLook.wallPull's state for the fists)
local renderConnection = RunService.RenderStepped:Connect(function(dt)
	local camera = workspace.CurrentCamera
	if not camera or not character or not character.Parent then
		setVisible(false)
		return
	end
	humanoid = humanoid or character:FindFirstChildOfClass("Humanoid")
	head = head or character:FindFirstChild("Head")
	if viewModel.Parent ~= camera then
		viewModel.Parent = camera
	end
	-- (first person: the camera on its focus - sprinting leans the head away from the camera)
	local firstPerson = head and ((camera.CFrame.Position - camera.Focus.Position).Magnitude < 1
		or (camera.CFrame.Position - head.Position).Magnitude < 1)
	-- (no fists while a tool is held: ToolViewModelClient shows that tool's arms instead)
	local shouldShow = firstPerson and humanoid and humanoid.Health > 0 and camera.CameraSubject == humanoid
		and not character:FindFirstChildOfClass("Tool")
	-- (smooth: sway behind a turn, walk bob, lean, landing dip - always updated so it never jumps when shown)
	local sway = Look.motion(motion, dt, camera, character, 1)
	if shouldShow then
		-- (up against a wall: pulled back toward the eye, not through it - ViewModelLook.wallPull)
		local place = Look.wallPull(fistPull, camera.CFrame, Vector3.new(0.4, -0.6, -3.6), VM_SCALE) * sway * offset
		viewModel:PivotTo(camera.CFrame * (place.Rotation + place.Position * VM_SCALE) * rootToPivot)
	end
	setVisible(shouldShow == true)
end)

local inputConnection = UserInputService.InputBegan:Connect(function(input, gameProcessed)
	if gameProcessed or input.UserInputType ~= Enum.UserInputType.MouseButton1 or not visible or UserInputService:GetFocusedTextBox() then
		return
	end
	if os.clock() < nextPunchTime or leftPunch.IsPlaying or rightPunch.IsPlaying then
		return
	end
	local track = nextLeft and leftPunch or rightPunch
	nextLeft = not nextLeft
	nextPunchTime = os.clock() + 0.2
	track:Play(0.05)
	-- (attack grunt in the player's chosen voice - VoiceServer)
	local voiceEvent = ReplicatedStorage:FindFirstChild("VoiceEvent")
	if voiceEvent then
		voiceEvent:FireServer("attack")
	end
end)

script.Destroying:Connect(function()
	renderConnection:Disconnect()
	inputConnection:Disconnect()
	addedConnection:Disconnect()
	removingConnection:Disconnect()
	if dressConnection then
		dressConnection:Disconnect()
	end
	if armorConnection then
		armorConnection:Disconnect()
	end
	viewModel:Destroy()
end)
