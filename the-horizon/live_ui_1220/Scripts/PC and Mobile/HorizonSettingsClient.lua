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
pcall(function()
	fpsGui.ClipToDeviceSafeArea = false
end)
local CREAM = Color3.fromRGB(237, 232, 220)
local fpsStage = Instance.new("Frame")
fpsStage.Name = "Stage"
fpsStage.BackgroundTransparency = 1
fpsStage.AnchorPoint = Vector2.new(1, 0)
fpsStage.Position = UDim2.fromScale(1, 0)
fpsStage.Size = UDim2.fromOffset(896, 414)
fpsStage.Parent = fpsGui
local fpsScale = Instance.new("UIScale")
fpsScale.Parent = fpsStage
local function fitFps()
	local sz = fpsGui.AbsoluteSize
	if sz.X > 0 and sz.Y > 0 then
		fpsScale.Scale = math.min(sz.X / 896, sz.Y / 414)
	end
end
fpsGui:GetPropertyChangedSignal("AbsoluteSize"):Connect(fitFps)
fitFps()
local fpsHolder = Instance.new("Frame")
fpsHolder.Name = "Fps"
fpsHolder.AnchorPoint = Vector2.new(0.5, 0.5)
fpsHolder.Position = UDim2.new(1, -244, 0, 23.5)
fpsHolder.Size = UDim2.fromOffset(240, 30)
fpsHolder.BackgroundTransparency = 1
fpsHolder.Parent = fpsStage
local fpsHaze = Instance.new("ImageLabel")
fpsHaze.Name = "Haze"
fpsHaze.AnchorPoint = Vector2.new(0.5, 0.5)
fpsHaze.Position = UDim2.fromScale(0.5, 0.5)
fpsHaze.Size = UDim2.fromOffset(170, 42)
fpsHaze.BackgroundTransparency = 1
fpsHaze.Image = "rbxassetid://124518107594960"
fpsHaze.ImageColor3 = Color3.new(0, 0, 0)
fpsHaze.ImageTransparency = 0.88
fpsHaze.ZIndex = 0
fpsHaze.Parent = fpsHolder
local fpsRow = Instance.new("Frame")
fpsRow.Name = "Row"
fpsRow.Size = UDim2.fromScale(1, 1)
fpsRow.BackgroundTransparency = 1
fpsRow.Parent = fpsHolder
local fpsList = Instance.new("UIListLayout")
fpsList.FillDirection = Enum.FillDirection.Horizontal
fpsList.HorizontalAlignment = Enum.HorizontalAlignment.Center
fpsList.VerticalAlignment = Enum.VerticalAlignment.Center
fpsList.SortOrder = Enum.SortOrder.LayoutOrder
fpsList.Padding = UDim.new(0, 4)
fpsList.Parent = fpsRow
fpsList:GetPropertyChangedSignal("AbsoluteContentSize"):Connect(function()
	local k = fpsScale.Scale > 0 and fpsScale.Scale or 1
	fpsHaze.Size = UDim2.fromOffset(fpsList.AbsoluteContentSize.X / k + 30, 42)
end)
local function fpsText(order, size, padRight, faded)
	local t = Instance.new("TextLabel")
	t.BackgroundTransparency = 1
	t.AutomaticSize = Enum.AutomaticSize.X
	t.Size = UDim2.fromOffset(0, 30)
	t.Font = Enum.Font.PatrickHand
	t.TextSize = size
	t.TextColor3 = CREAM
	t.TextTransparency = faded and 0.25 or 0
	t.TextYAlignment = Enum.TextYAlignment.Bottom
	t.Text = ""
	t.LayoutOrder = order
	local pad = Instance.new("UIPadding")
	pad.PaddingRight = UDim.new(0, padRight)
	pad.PaddingBottom = UDim.new(0, faded and 4 or 2)
	pad.Parent = t
	t.Parent = fpsRow
	return t
end
local function fpsIcon(order, image)
	local i = Instance.new("ImageLabel")
	i.BackgroundTransparency = 1
	i.Size = UDim2.fromOffset(15, 15)
	i.Image = image
	i.ImageColor3 = CREAM
	i.ScaleType = Enum.ScaleType.Fit
	i.LayoutOrder = order
	i.Parent = fpsRow
	return i
end
local SIGNAL_ICONS = { "rbxassetid://125412216458911", "rbxassetid://115232059827555", "rbxassetid://136753705952023", "rbxassetid://110576567999815" }
fpsIcon(1, "rbxassetid://109692820389331")
local fpsValue = fpsText(2, 27, 0, false)
fpsText(3, 17.6, 11, true).Text = "fps"
local signalIcon = fpsIcon(4, SIGNAL_ICONS[4])
local pingValue = fpsText(5, 27, 0, false)
fpsText(6, 17.6, 0, true).Text = "ms"
local function signalLevel(ms)
	if ms <= 80 then
		return 4
	elseif ms <= 150 then
		return 3
	elseif ms <= 250 then
		return 2
	end
	return 1
end
fpsGui.Parent = playerGui

local HIDE = { guards = setmetatable({}, { __mode = "k" }), wanted = setmetatable({}, { __mode = "k" }), forced = setmetatable({}, { __mode = "k" }), list = {
	HorizonInventoryUI = true, HorizonInventoryMotion = true, HorizonMobileButtons = true, HorizonTraitButtons = true,
	HorizonBuildButtons = true, HorizonBuildPrompt = true, HorizonBuildPieceMenu = true, HorizonRaftUI = true,
	HorizonRaftButtons = true, HorizonStaminaUI = true, HorizonBreathUI = true, HorizonCombatUI = true,
	HorizonCombatTest = true, HorizonDamageNumbers = true, HorizonInteractionPrompt = true, HorizonKeyHints = true,
	HorizonTestMenu = true, HorizonNameTag = true,
} }
function HIDE.hide(g)
	if HIDE.guards[g] then
		return
	end
	HIDE.wanted[g] = g.Enabled
	g:SetAttribute("HudWanted", g.Enabled)
	HIDE.guards[g] = g:GetPropertyChangedSignal("Enabled"):Connect(function()
		if not g.Enabled and HIDE.forced[g] then
			HIDE.forced[g] = nil
			return
		end
		HIDE.wanted[g] = g.Enabled
		g:SetAttribute("HudWanted", g.Enabled)
		if g.Enabled then
			HIDE.forced[g] = true
			g.Enabled = false
		end
	end)
	if g.Enabled then
		HIDE.forced[g] = true
		g.Enabled = false
	end
end
function HIDE.show(g)
	local c = HIDE.guards[g]
	if not c then
		return
	end
	c:Disconnect()
	HIDE.guards[g] = nil
	HIDE.forced[g] = nil
	local w = HIDE.wanted[g]
	HIDE.wanted[g] = nil
	g:SetAttribute("HudWanted", nil)
	if w ~= nil and not HUD[g.Name] then
		g.Enabled = w
	end
end

local function refreshHud()
	local hidden = Settings.get("hidehud") == true and player:GetAttribute("HudEditing") ~= true
	for _, g in ipairs(playerGui:GetChildren()) do
		if (g:IsA("ScreenGui") or g:IsA("BillboardGui")) and (HUD[g.Name] or HIDE.list[g.Name]) then
			if hidden then
				HIDE.hide(g)
			else
				HIDE.show(g)
			end
		end
	end
	if hidden then
		return
	end
	for name, extra in pairs(HUD) do
		local gui = playerGui:FindFirstChild(name)
		if gui and gui:IsA("ScreenGui") and not (name == "HorizonPlayerList" and player:GetAttribute("HudEditing") == true) then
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
	if HUD[child.Name] or HIDE.list[child.Name] then
		task.defer(refreshHud)
	end
end)
player:GetAttributeChangedSignal("HudEditing"):Connect(refreshHud)

local FPS_AVOID = { { "HorizonNotification", "Canvas", "Notification" }, { "CombatTimer", "Pill" }, { "HorizonTraitFX", "Toast" } }
local function fpsBlocked()
	local p, s = fpsHaze.AbsolutePosition, fpsHaze.AbsoluteSize
	for _, path in ipairs(FPS_AVOID) do
		local g = playerGui
		for _, n in ipairs(path) do
			g = g and g:FindFirstChild(n)
		end
		local gui = g and g:FindFirstAncestorWhichIsA("ScreenGui")
		if gui and gui.Enabled and g:IsA("GuiObject") and g.Visible then
			local q, z = g.AbsolutePosition, g.AbsoluteSize
			if q.X < p.X + s.X + 8 and q.X + z.X > p.X - 8 and q.Y < p.Y + s.Y + 70 and q.Y + z.Y > -10 then
				return true
			end
		end
	end
	return false
end

local frames, frameStart = 0, os.clock()
RunService.RenderStepped:Connect(function()
	frames += 1
	local now = os.clock()
	local clear = not (fpsGui.Enabled and fpsBlocked())
	if fpsHolder.Visible ~= clear then
		fpsHolder.Visible = clear
	end
	if now - frameStart >= 0.5 then
		if fpsGui.Enabled then
			local ping = 0
			pcall(function()
				ping = player:GetNetworkPing() * 1000
			end)
			local ms = math.floor(ping + 0.5)
			fpsValue.Text = tostring(math.floor(frames / (now - frameStart) + 0.5))
			pingValue.Text = tostring(ms)
			signalIcon.Image = SIGNAL_ICONS[signalLevel(ms)]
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
local panTouches = {}
UserInputService.TouchStarted:Connect(function(touch, processed)
	if not processed then
		panTouches[touch] = true
	end
end)
UserInputService.TouchMoved:Connect(function(touch, processed)
	if not processed or panTouches[touch] then
		panMoved = true
	end
end)
UserInputService.TouchEnded:Connect(function(touch)
	panTouches[touch] = nil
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

local TextService = game:GetService("TextService")
pcall(function()
	game:GetService("StarterGui"):SetCoreGuiEnabled(Enum.CoreGuiType.Health, false)
end)
local nameTags = {}
local TAG_H, TAG_PAD, TAG_TEXT = 1, 0.22, 0.74
local function quietHumanoid(humanoid)
	humanoid.HealthDisplayType = Enum.HumanoidHealthDisplayType.AlwaysOff
	humanoid.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
	humanoid:GetPropertyChangedSignal("HealthDisplayType"):Connect(function()
		if humanoid.HealthDisplayType ~= Enum.HumanoidHealthDisplayType.AlwaysOff then
			humanoid.HealthDisplayType = Enum.HumanoidHealthDisplayType.AlwaysOff
		end
	end)
	humanoid:GetPropertyChangedSignal("DisplayDistanceType"):Connect(function()
		if humanoid.DisplayDistanceType ~= Enum.HumanoidDisplayDistanceType.None then
			humanoid.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
		end
	end)
end
local function dropTag(other)
	if nameTags[other] then
		nameTags[other]:Destroy()
		nameTags[other] = nil
	end
end
local function makeTag(other, character)
	dropTag(other)
	local head = character:WaitForChild("Head", 10)
	if other.Character ~= character then
		return
	end
	local name = other.DisplayName
	local w = TextService:GetTextSize(name, 100, Enum.Font.PatrickHand, Vector2.new(10000, 1000)).X / 100
	local bb = Instance.new("BillboardGui")
	bb.Name = "HorizonNameTag"
	bb.Adornee = head
	local k = w * TAG_H * TAG_TEXT * 1.05 + TAG_PAD * 2
	bb.Size = UDim2.new(k * 0.6, math.round(k * 14), TAG_H * 0.6, 14)
	bb.StudsOffsetWorldSpace = Vector3.new(0, 1.55, 0)
	bb.MaxDistance = 300
	bb.AlwaysOnTop = true
	bb.LightInfluence = 0
	bb.ResetOnSpawn = false
	bb.Enabled = Settings.get("names") ~= false
	local box = Instance.new("Frame")
	box.Size = UDim2.fromScale(1, 1)
	box.BackgroundColor3 = Color3.fromRGB(16, 21, 19)
	box.BackgroundTransparency = 0.45
	box.BorderSizePixel = 0
	box.Parent = bb
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0.06, 0)
	corner.Parent = box
	local label = Instance.new("TextLabel")
	label.AnchorPoint = Vector2.new(0.5, 0.5)
	label.Position = UDim2.fromScale(0.5, 0.5)
	label.Size = UDim2.fromScale(1, TAG_TEXT)
	label.BackgroundTransparency = 1
	label.Font = Enum.Font.PatrickHand
	label.TextScaled = true
	label.TextColor3 = CREAM
	label.Text = name
	label.Parent = box
	local stroke = Instance.new("UIStroke")
	stroke.Color = Color3.fromRGB(16, 21, 19)
	stroke.Transparency = 0.6
	stroke.Parent = label
	bb.Parent = playerGui
	nameTags[other] = bb
end
local function applyNames()
	local on = Settings.get("names") ~= false
	for _, tag in pairs(nameTags) do
		tag.Enabled = on
	end
end
local function watchCharacter(other, character)
	local humanoid = character:WaitForChild("Humanoid", 10)
	if humanoid then
		quietHumanoid(humanoid)
	end
	if other ~= player then
		makeTag(other, character)
	end
end
local function watchPlayer(other)
	other.CharacterAdded:Connect(function(character)
		watchCharacter(other, character)
	end)
	other.CharacterRemoving:Connect(function()
		dropTag(other)
	end)
	if other.Character then
		task.spawn(watchCharacter, other, other.Character)
	end
end
Players.PlayerRemoving:Connect(dropTag)
task.spawn(function()
	while true do
		task.wait(0.5)
		for other, tag in pairs(nameTags) do
			local head = other.Character and other.Character:FindFirstChild("Head")
			if head and tag.Adornee ~= head then
				tag.Adornee = head
			end
		end
	end
end)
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
		local name = attr:match("^(%w-)[XY]$") or attr:match("^(%w-)Size$")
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
