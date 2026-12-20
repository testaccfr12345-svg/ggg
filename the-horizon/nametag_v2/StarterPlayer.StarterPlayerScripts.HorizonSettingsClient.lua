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

local function touchOnly()
	local ok, pref = pcall(function()
		return UserInputService.PreferredInput
	end)
	if ok and pref then
		return pref == Enum.PreferredInput.Touch
	end
	return UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled
end
local function applyFov()
	local camera = workspace.CurrentCamera
	local fov = Settings.get("fov")
	if camera and type(fov) == "number" then
		local touch = touchOnly()
		camera.FieldOfView = math.clamp(fov, touch and 80 or 30, touch and 90 or 120)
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
local lastYaw, lastPitch = nil, nil
RunService:BindToRenderStep("HorizonCameraSens", Enum.RenderPriority.Camera.Value + 1, function()
	local camera = workspace.CurrentCamera
	if not camera or camera.CameraType ~= Enum.CameraType.Custom then
		panMoved = false
		lastYaw = nil
		return
	end
	local look = camera.CFrame.LookVector
	local yaw = math.atan2(-look.X, -look.Z)
	local pitch = math.asin(math.clamp(look.Y, -1, 1))
	local level = Settings.get("camsens")
	local k = (touchOnly() and type(level) == "number") and math.clamp(level, 1, 20) / 5 or 1
	if lastYaw and panMoved and k ~= 1 then
		local dy = (yaw - lastYaw + math.pi) % (2 * math.pi) - math.pi
		local dp = pitch - lastPitch
		if math.abs(dy) < 1 and math.abs(dp) < 1 then
			yaw = lastYaw + dy * k
			pitch = math.clamp(lastPitch + dp * k, math.rad(-80), math.rad(80))
			local focus = camera.Focus.Position
			local dist = (camera.CFrame.Position - focus).Magnitude
			camera.CFrame = CFrame.new(focus) * CFrame.fromOrientation(pitch, yaw, 0) * CFrame.new(0, 0, dist)
		end
	end
	panMoved = false
	lastYaw, lastPitch = yaw, pitch
end)

local perfSaved = nil
local function applyPerf()
	local on = Settings.get("perf") == true and not touchOnly()
	if on and not perfSaved then
		perfSaved = { shadows = Lighting.GlobalShadows, effects = {} }
		Lighting.GlobalShadows = false
		for _, child in ipairs(Lighting:GetChildren()) do
			if table.find(PERF_EFFECTS, child.ClassName) then
				perfSaved.effects[child] = child.Enabled
				child.Enabled = false
			end
		end
	elseif not on and perfSaved then
		Lighting.GlobalShadows = perfSaved.shadows
		for effect, enabled in pairs(perfSaved.effects) do
			if effect.Parent then
				effect.Enabled = enabled
			end
		end
		perfSaved = nil
	end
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
	for _, name in ipairs(Settings.LAYOUT_NAMES) do
		local l = Settings.getLayout(name)
		if l then
			gui:SetAttribute(name .. "X", l.x)
			gui:SetAttribute(name .. "Y", l.y)
			gui:SetAttribute(name .. "Size", l.size)
		end
	end
	layoutConnection = gui.AttributeChanged:Connect(function(attr)
		local name = attr:match("^(%a-)[XY]$") or attr:match("^(%a-)Size$")
		if name and table.find(Settings.LAYOUT_NAMES, name) then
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
	elseif key == "perf" then
		applyPerf()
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
