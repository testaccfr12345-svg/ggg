local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local ContextActionService = game:GetService("ContextActionService")
local TextChatService = game:GetService("TextChatService")
local Lighting = game:GetService("Lighting")

local Settings = require(ReplicatedStorage:WaitForChild("HorizonSettings"))

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")

local HUD = {
	HorizonSurvivalHUD = true,
	HorizonClockHUD = true,
	HorizonItemFeed = "feed",
	HorizonLookInfo = true,
	HorizonCrosshair = true,
	HorizonPlayerList = true,
	HorizonFps = "fps",
}
local PERF_EFFECTS = { "BloomEffect", "SunRaysEffect", "DepthOfFieldEffect" }

local fpsGui = Instance.new("ScreenGui")
fpsGui.Name = "HorizonFps"
fpsGui.ResetOnSpawn = false
fpsGui.DisplayOrder = 6
fpsGui.Enabled = false
pcall(function()
	fpsGui.ScreenInsets = Enum.ScreenInsets.DeviceSafeInsets
end)
local fpsLabel = Instance.new("TextLabel")
fpsLabel.Name = "Text"
fpsLabel.AnchorPoint = Vector2.new(1, 0)
fpsLabel.Position = UDim2.new(1, -14, 0, 86)
fpsLabel.Size = UDim2.fromOffset(200, 24)
fpsLabel.BackgroundTransparency = 1
fpsLabel.Font = Enum.Font.PatrickHand
fpsLabel.TextSize = 22
fpsLabel.TextColor3 = Color3.fromRGB(237, 232, 220)
fpsLabel.TextXAlignment = Enum.TextXAlignment.Right
fpsLabel.Text = ""
local fpsStroke = Instance.new("UIStroke")
fpsStroke.Color = Color3.fromRGB(24, 19, 15)
fpsStroke.Transparency = 0.5
fpsStroke.Parent = fpsLabel
fpsLabel.Parent = fpsGui
fpsGui.Parent = playerGui

local function refreshHud()
	local hidden = Settings.get("hidehud") == true
	for name, extra in pairs(HUD) do
		local gui = playerGui:FindFirstChild(name)
		if gui and gui:IsA("ScreenGui") then
			local on = not hidden
			if extra == "feed" then
				on = on and Settings.get("feed") ~= false
			elseif extra == "fps" then
				on = on and Settings.get("fps") == true
			end
			gui.Enabled = on
		end
	end
end
playerGui.ChildAdded:Connect(function(child)
	if HUD[child.Name] then
		task.defer(refreshHud)
	end
end)

local frames, frameStart = 0, os.clock()
RunService.RenderStepped:Connect(function()
	frames += 1
	local now = os.clock()
	if now - frameStart >= 0.5 then
		if fpsGui.Enabled then
			local ping = 0
			pcall(function()
				ping = player:GetNetworkPing() * 1000
			end)
			fpsLabel.Text = string.format("%d FPS  |  %d ms", math.floor(frames / (now - frameStart) + 0.5), math.floor(ping + 0.5))
		end
		frames, frameStart = 0, now
	end
end)

local function applyFov()
	local camera = workspace.CurrentCamera
	local fov = Settings.get("fov")
	if camera and type(fov) == "number" then
		camera.FieldOfView = Settings.get("perf") == true and 80 or math.clamp(fov, 80, 90)
	end
end
workspace:GetPropertyChangedSignal("CurrentCamera"):Connect(function()
	if Settings.loaded then
		applyFov()
	end
end)

local panMoved = false
UserInputService.TouchMoved:Connect(function(_, processed)
	if not processed then
		panMoved = true
	end
end)
local function touchOnly()
	local ok, pref = pcall(function()
		return UserInputService.PreferredInput
	end)
	if ok and pref then
		return pref == Enum.PreferredInput.Touch
	end
	return UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled
end
local gyro = { yaw = 0, pitch = 0, last = nil }
local function screenAxes()
	local g = gyro.gravity
	if g then
		local flat = Vector3.new(g.X, g.Y, 0)
		if flat.Magnitude > 0.25 then
			local up = -flat.Unit
			return up, up:Cross(Vector3.new(0, 0, 1))
		end
	end
	local orientation = playerGui.CurrentScreenOrientation
	if orientation == Enum.ScreenOrientation.Portrait then
		return Vector3.new(0, 1, 0), Vector3.new(1, 0, 0)
	end
	return Vector3.new(0, 1, 0), Vector3.new(1, 0, 0)
end
UserInputService.DeviceGravityChanged:Connect(function(gravity)
	gyro.gravity = gravity.Position
end)
pcall(function()
	local gravity = UserInputService:GetDeviceGravity()
	if gravity then
		gyro.gravity = gravity.Position
	end
end)
local function gyroMode()
	local mode = Settings.get("gyro")
	if mode ~= "Always" and mode ~= "Aim only" then
		return nil
	end
	if not UserInputService.GyroscopeEnabled then
		return nil
	end
	if mode == "Aim only" then
		local camera = workspace.CurrentCamera
		local fov = Settings.get("fov")
		if not camera or type(fov) ~= "number" or camera.FieldOfView > math.min(fov, 80) - 3 then
			return nil
		end
	end
	return mode
end
local function onDeviceRotation(_, rotation)
	if not gyroMode() then
		gyro.last = nil
		return
	end
	local last = gyro.last
	local now = os.clock()
	local lastAt = gyro.at or now
	gyro.last, gyro.at = rotation, now
	if not last then
		return
	end
	local axis, angle = (last:Inverse() * rotation):ToAxisAngle()
	if angle ~= angle or angle > 1 then
		return
	end
	local dt = math.max(now - lastAt, 1 / 240)
	if angle / dt < 0.02 then
		return
	end
	local spin = axis * angle
	local up, right = screenAxes()
	gyro.yaw += spin:Dot(up)
	gyro.pitch += spin:Dot(right)
end
UserInputService.DeviceRotationChanged:Connect(onDeviceRotation)
local lastYaw, lastPitch = nil, nil
RunService:BindToRenderStep("HorizonCameraSens", Enum.RenderPriority.Camera.Value + 1, function()
	local camera = workspace.CurrentCamera
	if not camera then
		return
	end
	local look = camera.CFrame.LookVector
	local yaw = math.atan2(-look.X, -look.Z)
	local pitch = math.asin(math.clamp(look.Y, -1, 1))
	local level = Settings.get("camsens")
	local k = (touchOnly() and type(level) == "number") and math.clamp(level, 1, 20) / 5 or 1
	local changed = false
	if lastYaw and panMoved and k ~= 1 then
		local dy = (yaw - lastYaw + math.pi) % (2 * math.pi) - math.pi
		local dp = pitch - lastPitch
		if math.abs(dy) < 1 and math.abs(dp) < 1 then
			yaw = lastYaw + dy * k
			pitch = lastPitch + dp * k
			changed = true
		end
	end
	if gyro.yaw ~= 0 or gyro.pitch ~= 0 then
		local pct = Settings.get("gyrosens")
		local g = (type(pct) == "number" and math.clamp(pct, 10, 400) or 300) / 100
		if gyroMode() then
			yaw += gyro.yaw * g
			pitch += gyro.pitch * g
			changed = true
		end
		gyro.yaw, gyro.pitch = 0, 0
	end
	if changed then
		pitch = math.clamp(pitch, math.rad(-80), math.rad(80))
		camera.CFrame = CFrame.new(camera.CFrame.Position) * CFrame.fromOrientation(pitch, yaw, 0)
	end
	panMoved = false
	lastYaw, lastPitch = yaw, pitch
end)

local perfSaved = nil
local perfOn = false
local PERF = { DECAL_FAR = 80, ANIMAL_FAR = 220, PARTICLE_RATE = 0.25 }
local perfTrack = { surfaces = {}, decals = {}, particles = {}, trails = {}, lights = {}, blurs = {} }
local function perfTake(inst)
	if inst:IsA("SurfaceAppearance") then
		if not perfTrack.surfaces[inst] and inst.Parent then
			perfTrack.surfaces[inst] = inst.Parent
			inst.Parent = nil
		end
	elseif inst:IsA("Decal") then
		perfTrack.decals[inst] = true
	elseif inst:IsA("ParticleEmitter") then
		if perfTrack.particles[inst] == nil then
			perfTrack.particles[inst] = inst.Rate
			inst.Rate = inst.Rate * PERF.PARTICLE_RATE
		end
	elseif inst:IsA("Trail") then
		if perfTrack.trails[inst] == nil then
			perfTrack.trails[inst] = inst.Enabled
			inst.Enabled = false
		end
	elseif inst:IsA("Light") then
		if perfTrack.lights[inst] == nil then
			perfTrack.lights[inst] = inst.Shadows
			inst.Shadows = false
		end
	elseif inst:IsA("BlurEffect") then
		perfTrack.blurs[inst] = true
	end
end
workspace.DescendantAdded:Connect(function(inst)
	if perfOn then
		task.defer(function()
			if perfOn and inst.Parent then
				perfTake(inst)
			end
		end)
	end
end)
Lighting.DescendantAdded:Connect(function(inst)
	if perfOn and inst:IsA("BlurEffect") then
		perfTrack.blurs[inst] = true
	end
end)
local function isAnimal(m)
	if not m:IsA("Model") or Players:GetPlayerFromCharacter(m) then
		return false
	end
	return m:GetAttribute("AnimalId") ~= nil or m:FindFirstChildOfClass("Humanoid") ~= nil or m.Name:sub(1, 4) == "SKM_"
end
local hiddenAnimals = {}
local function setHidden(m, hide)
	for _, d in ipairs(m:GetDescendants()) do
		if d:IsA("BasePart") or d:IsA("Decal") then
			d.LocalTransparencyModifier = hide and 1 or 0
		end
	end
end
local perfStep = 0
RunService.Heartbeat:Connect(function(dt)
	if not perfOn then
		return
	end
	for blur in pairs(perfTrack.blurs) do
		if blur.Parent and blur.Enabled then
			blur.Enabled = false
		end
	end
	for trail in pairs(perfTrack.trails) do
		if trail.Parent and trail.Enabled then
			trail.Enabled = false
		end
	end
	perfStep += dt
	if perfStep < 0.5 then
		return
	end
	perfStep = 0
	local camera = workspace.CurrentCamera
	if not camera then
		return
	end
	local eye = camera.CFrame.Position
	for decal in pairs(perfTrack.decals) do
		local part = decal.Parent
		if part and part:IsA("BasePart") then
			decal.LocalTransparencyModifier = (part.Position - eye).Magnitude > PERF.DECAL_FAR and 1 or 0
		elseif not decal.Parent then
			perfTrack.decals[decal] = nil
		end
	end
	for _, m in ipairs(workspace:GetChildren()) do
		if isAnimal(m) then
			local far = (m:GetPivot().Position - eye).Magnitude > PERF.ANIMAL_FAR
			if far ~= (hiddenAnimals[m] == true) then
				hiddenAnimals[m] = far or nil
				setHidden(m, far)
			end
		end
	end
	for m in pairs(hiddenAnimals) do
		if not m.Parent then
			hiddenAnimals[m] = nil
		end
	end
end)
local function applyPerf()
	local on = Settings.get("perf") == true
	if on and not perfSaved then
		local terrain = workspace.Terrain
		local atmosphere = Lighting:FindFirstChildOfClass("Atmosphere")
		perfSaved = {
			shadows = Lighting.GlobalShadows,
			effects = {},
			diffuse = Lighting.EnvironmentDiffuseScale,
			specular = Lighting.EnvironmentSpecularScale,
			atmosphere = atmosphere and { inst = atmosphere, density = atmosphere.Density, haze = atmosphere.Haze, glare = atmosphere.Glare },
			water = { terrain.WaterWaveSize, terrain.WaterWaveSpeed, terrain.WaterReflectance },
			decoration = nil,
		}
		Lighting.GlobalShadows = false
		for _, child in ipairs(Lighting:GetChildren()) do
			if table.find(PERF_EFFECTS, child.ClassName) then
				perfSaved.effects[child] = child.Enabled
				child.Enabled = false
			end
		end
		Lighting.EnvironmentDiffuseScale = 0
		Lighting.EnvironmentSpecularScale = 0
		if atmosphere then
			atmosphere.Density = 0
			atmosphere.Haze = 0
			atmosphere.Glare = 0
		end
		terrain.WaterWaveSize = 0
		terrain.WaterWaveSpeed = 0
		terrain.WaterReflectance = 0
		pcall(function()
			perfSaved.decoration = terrain.Decoration
			terrain.Decoration = false
		end)
		perfOn = true
		for _, inst in ipairs(workspace:GetDescendants()) do
			perfTake(inst)
		end
		for _, inst in ipairs(Lighting:GetDescendants()) do
			if inst:IsA("BlurEffect") then
				perfTrack.blurs[inst] = true
			end
		end
	elseif not on and perfSaved then
		perfOn = false
		local terrain = workspace.Terrain
		Lighting.GlobalShadows = perfSaved.shadows
		for effect, enabled in pairs(perfSaved.effects) do
			if effect.Parent then
				effect.Enabled = enabled
			end
		end
		Lighting.EnvironmentDiffuseScale = perfSaved.diffuse
		Lighting.EnvironmentSpecularScale = perfSaved.specular
		local a = perfSaved.atmosphere
		if a and a.inst.Parent then
			a.inst.Density, a.inst.Haze, a.inst.Glare = a.density, a.haze, a.glare
		end
		terrain.WaterWaveSize, terrain.WaterWaveSpeed, terrain.WaterReflectance = perfSaved.water[1], perfSaved.water[2], perfSaved.water[3]
		if perfSaved.decoration ~= nil then
			pcall(function()
				terrain.Decoration = perfSaved.decoration
			end)
		end
		for sa, parent in pairs(perfTrack.surfaces) do
			if parent.Parent then
				sa.Parent = parent
			end
		end
		for decal in pairs(perfTrack.decals) do
			if decal.Parent then
				decal.LocalTransparencyModifier = 0
			end
		end
		for p, rate in pairs(perfTrack.particles) do
			if p.Parent then
				p.Rate = rate
			end
		end
		for t, enabled in pairs(perfTrack.trails) do
			if t.Parent then
				t.Enabled = enabled
			end
		end
		for l, shadows in pairs(perfTrack.lights) do
			if l.Parent then
				l.Shadows = shadows
			end
		end
		for m in pairs(hiddenAnimals) do
			if m.Parent then
				setHidden(m, false)
			end
		end
		hiddenAnimals = {}
		perfTrack = { surfaces = {}, decals = {}, particles = {}, trails = {}, lights = {}, blurs = {} }
		perfSaved = nil
	end
	applyFov()
end

local function nameMode()
	return Settings.get("names") == false and Enum.HumanoidDisplayDistanceType.None or Enum.HumanoidDisplayDistanceType.Viewer
end
local function applyNameTo(character)
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if humanoid then
		humanoid.DisplayDistanceType = nameMode()
	end
end
local function applyNames()
	for _, other in ipairs(Players:GetPlayers()) do
		if other ~= player then
			applyNameTo(other.Character)
		end
	end
end
local function watchPlayer(other)
	if other == player then
		return
	end
	other.CharacterAdded:Connect(function(character)
		character:WaitForChild("Humanoid", 10)
		if Settings.loaded then
			applyNameTo(character)
		end
	end)
end
Players.PlayerAdded:Connect(watchPlayer)
for _, other in ipairs(Players:GetPlayers()) do
	watchPlayer(other)
end

local function applyBubbles()
	pcall(function()
		local config = TextChatService:FindFirstChildOfClass("BubbleChatConfiguration")
		if config then
			config.Enabled = Settings.get("bubbles") ~= false
		end
	end)
end

local JUMP_SINK = "HorizonJumpKeySink"
local jumpHeld = nil
local function applyJumpBind()
	ContextActionService:UnbindAction(JUMP_SINK)
	local key = Settings.bind("Jump")
	if key and key ~= Enum.KeyCode.Space then
		ContextActionService:BindActionAtPriority(JUMP_SINK, function()
			return Enum.ContextActionResult.Sink
		end, false, Enum.ContextActionPriority.High.Value + 50, Enum.KeyCode.Space)
	end
end
local function humanoid()
	local character = player.Character
	return character and character:FindFirstChildOfClass("Humanoid")
end
UserInputService.InputBegan:Connect(function(input, processed)
	if processed or UserInputService:GetFocusedTextBox() then
		return
	end
	local key = Settings.bind("Jump")
	if key and key ~= Enum.KeyCode.Space and input.KeyCode == key then
		jumpHeld = input.KeyCode
		local h = humanoid()
		if h then
			h.Jump = true
		end
	end
end)
UserInputService.InputEnded:Connect(function(input)
	if jumpHeld and input.KeyCode == jumpHeld then
		jumpHeld = nil
	end
end)
RunService.Heartbeat:Connect(function()
	if jumpHeld then
		local h = humanoid()
		if h then
			h.Jump = true
		end
	end
end)

local layoutConnection
local function bindMobileButtons(gui)
	if layoutConnection then
		layoutConnection:Disconnect()
		layoutConnection = nil
	end
	if not gui then
		return
	end
	for _, name in ipairs({ "Jump", "Sprint", "Crouch" }) do
		local l = Settings.getLayout(name)
		if l then
			gui:SetAttribute(name .. "X", l.x)
			gui:SetAttribute(name .. "Y", l.y)
			gui:SetAttribute(name .. "Size", l.size)
		end
	end
	layoutConnection = gui.AttributeChanged:Connect(function(attr)
		local name = attr:match("^(%a-)[XY]$") or attr:match("^(%a-)Size$")
		if name == "Jump" or name == "Sprint" or name == "Crouch" then
			Settings.setLayout(name, tonumber(gui:GetAttribute(name .. "X")) or 0, tonumber(gui:GetAttribute(name .. "Y")) or 0, tonumber(gui:GetAttribute(name .. "Size")) or 100)
		end
	end)
end
playerGui.ChildAdded:Connect(function(child)
	if child.Name == "HorizonMobileButtons" and Settings.loaded then
		task.defer(bindMobileButtons, child)
	end
end)

Settings.Changed:Connect(function(key)
	if not Settings.loaded then
		return
	end
	if key == "fov" then
		applyFov()
	elseif key == "names" then
		applyNames()
	elseif key == "bubbles" then
		applyBubbles()
	elseif key == "hidehud" or key == "feed" or key == "fps" then
		refreshHud()
	elseif key == "binds" then
		applyJumpBind()
	end
end)

Settings.whenLoaded(function()
	applyFov()
	applyPerf()
	applyNames()
	applyBubbles()
	refreshHud()
	applyJumpBind()
	bindMobileButtons(playerGui:FindFirstChild("HorizonMobileButtons"))
end)
