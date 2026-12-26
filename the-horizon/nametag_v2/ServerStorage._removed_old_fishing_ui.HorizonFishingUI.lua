local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local RunService = game:GetService("RunService")
local ContextActionService = game:GetService("ContextActionService")

local SHOW_TEST_BUTTONS = false

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")

for _, name in ipairs({ "HorizonFishingUI", "HorizonFishingTest" }) do
	local existing = playerGui:FindFirstChild(name)
	if existing then
		existing:Destroy()
	end
end

local CONFIG = {
	Accent = Color3.fromRGB(233, 185, 73),
	Text = Color3.fromRGB(237, 232, 220),
	Lose = Color3.fromRGB(244, 164, 124),
	PanelColor = Color3.fromRGB(16, 21, 19),
	PanelTransparency = 0.32,
	FontEnum = Enum.Font.PatrickHand,
	FontScale = 1.354,
	DesignWidth = 896,
	DesignHeight = 414,
	BottomGap = 104,
	FishIcon = "",
	StartProgress = 0.25,
	FillRate = 0.27,
	DrainRate = 0.3,
	BarWidth = 0.28,
	BarSpeed = 1.2,
	BarAccel = 12,
	FishSize = 30,
	FishSpeed = 0.6,
	FishDartSpeed = 1.6,
	FishDartChance = 0.25,
	FishTurnMin = 0.35,
	FishTurnMax = 1.3,
	ResultTime = 1.1,
	KeysLeft = { Enum.KeyCode.A, Enum.KeyCode.Left },
	KeysRight = { Enum.KeyCode.D, Enum.KeyCode.Right },
}

local FishingHooks = {}

function FishingHooks.StartFishing(options) end

function FishingHooks.FishCaught() end

function FishingHooks.FishEscaped() end

local FONT = Font.fromEnum(CONFIG.FontEnum)

local function new(className, props, parent)
	local object = Instance.new(className)
	for key, value in pairs(props) do
		object[key] = value
	end
	if parent then
		object.Parent = parent
	end
	return object
end

local function ts(size)
	return math.floor(size * CONFIG.FontScale + 0.5)
end

local function corner(parent, radius)
	return new("UICorner", { CornerRadius = UDim.new(0, radius) }, parent)
end

local gui = new("ScreenGui", {
	Name = "HorizonFishingUI",
	ResetOnSpawn = false,
	ScreenInsets = Enum.ScreenInsets.DeviceSafeInsets,
	ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
	DisplayOrder = 12,
}, playerGui)

local stage = new("Frame", {
	Name = "Stage",
	AnchorPoint = Vector2.new(0.5, 0),
	Position = UDim2.fromScale(0.5, 0),
	Size = UDim2.fromOffset(CONFIG.DesignWidth, CONFIG.DesignHeight),
	BackgroundTransparency = 1,
}, gui)
local stageScale = new("UIScale", {}, stage)

local function updateScale()
	local size = gui.AbsoluteSize
	if size.X < 1 or size.Y < 1 then
		return
	end
	local sc = math.min(size.X / CONFIG.DesignWidth, size.Y / CONFIG.DesignHeight)
	stageScale.Scale = sc
	stage.Size = UDim2.fromOffset(size.X / sc, size.Y / sc)
end
gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(updateScale)
updateScale()

local PANEL_W, PANEL_H = 420, 104
local ARROW, GAP, PAD = 44, 8, 14
local TRACK_W = PANEL_W - PAD * 2 - ARROW * 2 - GAP * 2
local TRACK_H = 44

local panel = new("Frame", {
	Name = "Fishing",
	AnchorPoint = Vector2.new(0.5, 1),
	Position = UDim2.new(0.5, 0, 1, -CONFIG.BottomGap),
	Size = UDim2.fromOffset(PANEL_W, PANEL_H),
	BackgroundColor3 = CONFIG.PanelColor,
	BackgroundTransparency = CONFIG.PanelTransparency,
	BorderSizePixel = 0,
	Visible = false,
}, stage)
corner(panel, 13)
local panelScale = new("UIScale", { Scale = 1 }, panel)

local status = new("TextLabel", {
	Name = "Status",
	Position = UDim2.fromOffset(PAD, 8),
	Size = UDim2.new(1, -PAD * 2, 0, 22),
	BackgroundTransparency = 1,
	FontFace = FONT,
	TextSize = ts(16),
	TextColor3 = CONFIG.Text,
	TextTransparency = 0.4,
	TextXAlignment = Enum.TextXAlignment.Center,
	Text = "Keep the fish in the bar",
}, panel)

local ROW_Y = 34

local function arrowButton(name, x, pointLeft)
	local button = new("TextButton", {
		Name = name,
		Position = UDim2.fromOffset(x, ROW_Y),
		Size = UDim2.fromOffset(ARROW, ARROW),
		BackgroundColor3 = Color3.new(1, 1, 1),
		BackgroundTransparency = 0.91,
		BorderSizePixel = 0,
		AutoButtonColor = false,
		Text = "",
	}, panel)
	corner(button, 8)
	local sign = pointLeft and -1 or 1
	for _, rotation in ipairs({ 45, -45 }) do
		local line = new("Frame", {
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.new(0.5, -sign * 2, 0.5, rotation * sign < 0 and -4 or 4),
			Size = UDim2.fromOffset(3, 13),
			Rotation = rotation,
			BackgroundColor3 = CONFIG.Text,
			BorderSizePixel = 0,
		}, button)
		corner(line, 2)
	end
	return button
end

local leftButton = arrowButton("Left", PAD, true)
local rightButton = arrowButton("Right", PANEL_W - PAD - ARROW, false)

local track = new("Frame", {
	Name = "Track",
	Position = UDim2.fromOffset(PAD + ARROW + GAP, ROW_Y),
	Size = UDim2.fromOffset(TRACK_W, TRACK_H),
	BackgroundColor3 = Color3.new(1, 1, 1),
	BackgroundTransparency = 0.93,
	BorderSizePixel = 0,
	ClipsDescendants = true,
}, panel)
corner(track, 9)

local catchBar = new("Frame", {
	Name = "CatchBar",
	Position = UDim2.fromScale(0, 0),
	Size = UDim2.fromScale(CONFIG.BarWidth, 1),
	BackgroundColor3 = CONFIG.Accent,
	BackgroundTransparency = 0.7,
	BorderSizePixel = 0,
	ZIndex = 2,
}, track)
corner(catchBar, 9)
local barStroke = new("UIStroke", {
	Color = CONFIG.Accent,
	Thickness = 2,
	Transparency = 0.4,
	ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
}, catchBar)

local fish = new("Frame", {
	Name = "Fish",
	AnchorPoint = Vector2.new(0.5, 0.5),
	Position = UDim2.fromScale(0.5, 0.5),
	Size = UDim2.fromOffset(CONFIG.FishSize, CONFIG.FishSize),
	BackgroundTransparency = 1,
	ZIndex = 4,
}, track)
new("ImageLabel", {
	Name = "Icon",
	Size = UDim2.fromScale(1, 1),
	BackgroundTransparency = 1,
	Image = CONFIG.FishIcon,
	ScaleType = Enum.ScaleType.Fit,
	ZIndex = 4,
	Visible = CONFIG.FishIcon ~= "",
}, fish)
local fishMarker = new("Frame", {
	Name = "Marker",
	AnchorPoint = Vector2.new(0.5, 0.5),
	Position = UDim2.fromScale(0.5, 0.5),
	Size = UDim2.fromOffset(16, 16),
	BackgroundColor3 = CONFIG.Text,
	BorderSizePixel = 0,
	ZIndex = 4,
	Visible = CONFIG.FishIcon == "",
}, fish)
corner(fishMarker, 8)
new("UIStroke", { Color = CONFIG.PanelColor, Thickness = 2, Transparency = 0.2 }, fishMarker)

local progressBack = new("Frame", {
	Name = "Progress",
	Position = UDim2.fromOffset(PAD, ROW_Y + ARROW + 10),
	Size = UDim2.new(1, -PAD * 2, 0, 8),
	BackgroundColor3 = Color3.new(1, 1, 1),
	BackgroundTransparency = 0.9,
	BorderSizePixel = 0,
}, panel)
corner(progressBack, 4)
local progressFill = new("Frame", {
	Name = "Fill",
	Size = UDim2.fromScale(CONFIG.StartProgress, 1),
	BackgroundColor3 = CONFIG.Accent,
	BorderSizePixel = 0,
}, progressBack)
corner(progressFill, 4)

local baseLook = {}
for _, d in ipairs(panel:GetDescendants()) do
	if d:IsA("GuiObject") then
		local props = { BackgroundTransparency = d.BackgroundTransparency }
		if d:IsA("TextLabel") then
			props.TextTransparency = d.TextTransparency
		elseif d:IsA("ImageLabel") then
			props.ImageTransparency = d.ImageTransparency
		end
		baseLook[d] = props
	elseif d:IsA("UIStroke") then
		baseLook[d] = { Transparency = d.Transparency }
	end
end
baseLook[panel] = { BackgroundTransparency = panel.BackgroundTransparency }

local function restoreLook()
	for d, props in pairs(baseLook) do
		for prop, value in pairs(props) do
			d[prop] = value
		end
	end
end

local function inside(input, button)
	local p, s = button.AbsolutePosition, button.AbsoluteSize
	return input.Position.X >= p.X and input.Position.X <= p.X + s.X and input.Position.Y >= p.Y and input.Position.Y <= p.Y + s.Y
end

local fadeEntries = {}
local fadeValue = new("NumberValue", { Value = 0 }, gui)
local function collectFade()
	table.clear(fadeEntries)
	local list = panel:GetDescendants()
	table.insert(list, panel)
	for _, d in ipairs(list) do
		local props = nil
		if d:IsA("GuiObject") then
			props = { BackgroundTransparency = d.BackgroundTransparency }
			if d:IsA("TextLabel") then
				props.TextTransparency = d.TextTransparency
			elseif d:IsA("ImageLabel") then
				props.ImageTransparency = d.ImageTransparency
			end
		elseif d:IsA("UIStroke") then
			props = { Transparency = d.Transparency }
		end
		if props then
			table.insert(fadeEntries, { d, props })
		end
	end
end
local fading = false
fadeValue.Changed:Connect(function(a)
	if not fading then
		return
	end
	for _, entry in ipairs(fadeEntries) do
		for prop, base in pairs(entry[2]) do
			entry[1][prop] = 1 - (1 - base) * a
		end
	end
end)

local state = {
	Active = false,
	Ended = false,
	Progress = CONFIG.StartProgress,
	Bar = 0.35,
	BarVel = 0,
	Fish = 0.5,
	FishVel = 0,
	FishTarget = 0.5,
	FishMax = CONFIG.FishSpeed,
	NextTurn = 0,
	Difficulty = 1,
	Inside = false,
	Time = 0,
}
local held = { Left = false, Right = false }
local keysHeld = { Left = 0, Right = 0 }
local touchInputs = {}
local fadeTween = nil

local function setInsideLook(on)
	if state.Inside == on then
		return
	end
	state.Inside = on
	TweenService:Create(catchBar, TweenInfo.new(0.12, Enum.EasingStyle.Sine, Enum.EasingDirection.Out), { BackgroundTransparency = on and 0.45 or 0.7 }):Play()
	TweenService:Create(barStroke, TweenInfo.new(0.12, Enum.EasingStyle.Sine, Enum.EasingDirection.Out), { Transparency = on and 0 or 0.4 }):Play()
	TweenService:Create(progressFill, TweenInfo.new(0.12, Enum.EasingStyle.Sine, Enum.EasingDirection.Out), { BackgroundColor3 = on and CONFIG.Accent or CONFIG.Lose }):Play()
end

local function pickFishTarget(now)
	local minPos = 0.06
	local maxPos = 0.94
	local dart = math.random() < CONFIG.FishDartChance * state.Difficulty
	local jump = dart and (0.35 + math.random() * 0.45) or (0.1 + math.random() * 0.35)
	local direction = math.random() < 0.5 and -1 or 1
	if state.Fish + jump * direction > maxPos or state.Fish + jump * direction < minPos then
		direction = -direction
	end
	state.FishTarget = math.clamp(state.Fish + jump * direction, minPos, maxPos)
	state.FishMax = (dart and CONFIG.FishDartSpeed or CONFIG.FishSpeed * (0.55 + math.random() * 0.7)) * state.Difficulty
	state.NextTurn = now + CONFIG.FishTurnMin + math.random() * (CONFIG.FishTurnMax - CONFIG.FishTurnMin) / state.Difficulty
end

local function render()
	catchBar.Position = UDim2.fromScale(state.Bar, 0)
	local half = CONFIG.FishSize / 2 / TRACK_W
	local x = half + state.Fish * (1 - half * 2)
	fish.Position = UDim2.fromScale(x, 0.5)
	fish.Rotation = math.clamp(state.FishVel * 18, -18, 18) + math.sin(state.Time * 14) * 4
	progressFill.Size = UDim2.fromScale(state.Progress, 1)
end

local sinkAction = "HorizonFishingKeys"
local function onKey(_, inputState, input)
	local side = nil
	for _, key in ipairs(CONFIG.KeysLeft) do
		if input.KeyCode == key then
			side = "Left"
		end
	end
	for _, key in ipairs(CONFIG.KeysRight) do
		if input.KeyCode == key then
			side = "Right"
		end
	end
	if side then
		if inputState == Enum.UserInputState.Begin then
			keysHeld[side] += 1
		elseif inputState == Enum.UserInputState.End or inputState == Enum.UserInputState.Cancel then
			keysHeld[side] = math.max(0, keysHeld[side] - 1)
		end
	end
	return Enum.ContextActionResult.Sink
end

local function bindKeys(on)
	if on then
		local keys = {}
		for _, key in ipairs(CONFIG.KeysLeft) do
			table.insert(keys, key)
		end
		for _, key in ipairs(CONFIG.KeysRight) do
			table.insert(keys, key)
		end
		ContextActionService:BindActionAtPriority(sinkAction, onKey, false, Enum.ContextActionPriority.High.Value + 50, table.unpack(keys))
	else
		ContextActionService:UnbindAction(sinkAction)
		keysHeld.Left, keysHeld.Right = 0, 0
	end
end

local function setButtonLook(button, on)
	TweenService:Create(button, TweenInfo.new(0.08, Enum.EasingStyle.Sine, Enum.EasingDirection.Out), { BackgroundTransparency = on and 0.78 or 0.91 }):Play()
end

local hideToken = 0
local function hideUI(delayTime)
	hideToken += 1
	local token = hideToken
	task.delay(delayTime, function()
		if token ~= hideToken or state.Active then
			return
		end
		collectFade()
		fading = true
		fadeValue.Value = 1
		if fadeTween then
			fadeTween:Cancel()
		end
		fadeTween = TweenService:Create(fadeValue, TweenInfo.new(0.18, Enum.EasingStyle.Sine, Enum.EasingDirection.In), { Value = 0 })
		TweenService:Create(panelScale, TweenInfo.new(0.18, Enum.EasingStyle.Sine, Enum.EasingDirection.In), { Scale = 0.96 }):Play()
		fadeTween.Completed:Once(function(playback)
			if playback == Enum.PlaybackState.Completed and token == hideToken then
				panel.Visible = false
				fadeValue.Value = 1
				fading = false
			end
		end)
		fadeTween:Play()
	end)
end

local endedEvent = new("BindableEvent", { Name = "FishingEnded" }, gui)

local function finish(caught)
	if not state.Active then
		return
	end
	state.Active = false
	state.Ended = true
	bindKeys(false)
	held.Left, held.Right = false, false
	table.clear(touchInputs)
	setButtonLook(leftButton, false)
	setButtonLook(rightButton, false)
	status.Text = caught and "Caught!" or "It got away..."
	status.TextColor3 = caught and CONFIG.Accent or CONFIG.Lose
	status.TextTransparency = 0
	TweenService:Create(panelScale, TweenInfo.new(0.1, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Scale = 1.03 }):Play()
	task.delay(0.1, function()
		if not state.Active then
			TweenService:Create(panelScale, TweenInfo.new(0.16, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Scale = 1 }):Play()
		end
	end)
	if caught then
		FishingHooks.FishCaught()
	else
		FishingHooks.FishEscaped()
	end
	endedEvent:Fire(caught)
	hideUI(CONFIG.ResultTime)
end

local function startFishing(options)
	if state.Active then
		return
	end
	options = type(options) == "table" and options or {}
	hideToken += 1
	if fadeTween then
		fadeTween:Cancel()
	end
	if fading then
		fadeValue.Value = 1
		fading = false
	end
	restoreLook()
	state.Active = true
	state.Ended = false
	state.Difficulty = math.clamp(tonumber(options.Difficulty) or 1, 0.4, 3)
	state.Progress = CONFIG.StartProgress
	state.Bar = (1 - CONFIG.BarWidth) / 2
	state.BarVel = 0
	state.Fish = 0.5
	state.FishVel = 0
	state.Time = 0
	state.Inside = true
	catchBar.BackgroundTransparency = 0.45
	barStroke.Transparency = 0
	progressFill.BackgroundColor3 = CONFIG.Accent
	pickFishTarget(os.clock())
	status.Text = "Keep the fish in the bar"
	status.TextColor3 = CONFIG.Text
	status.TextTransparency = 0.4
	render()
	FishingHooks.StartFishing(options)
	bindKeys(true)
	updateScale()
	panel.Visible = true
	collectFade()
	fading = true
	fadeValue.Value = 0
	panelScale.Scale = 0.985
	fadeTween = TweenService:Create(fadeValue, TweenInfo.new(0.2, Enum.EasingStyle.Sine, Enum.EasingDirection.Out), { Value = 1 })
	fadeTween.Completed:Once(function(playback)
		if playback == Enum.PlaybackState.Completed and state.Active then
			fading = false
		end
	end)
	fadeTween:Play()
	TweenService:Create(panelScale, TweenInfo.new(0.26, Enum.EasingStyle.Quint, Enum.EasingDirection.Out), { Scale = 1 }):Play()
end

local function stopFishing()
	if not state.Active then
		return
	end
	state.Active = false
	bindKeys(false)
	held.Left, held.Right = false, false
	table.clear(touchInputs)
	hideUI(0)
end

for side, button in pairs({ Left = leftButton, Right = rightButton }) do
	button.InputBegan:Connect(function(input)
		if not state.Active then
			return
		end
		if input.UserInputType == Enum.UserInputType.Touch or input.UserInputType == Enum.UserInputType.MouseButton1 then
			touchInputs[input] = side
			held[side] = true
			setButtonLook(button, true)
		end
	end)
end

UserInputService.InputEnded:Connect(function(input)
	local side = touchInputs[input]
	if not side and input.UserInputType == Enum.UserInputType.MouseButton1 then
		for stored, storedSide in pairs(touchInputs) do
			if stored.UserInputType == Enum.UserInputType.MouseButton1 then
				touchInputs[stored] = nil
				side = storedSide
			end
		end
	end
	if not side then
		return
	end
	touchInputs[input] = nil
	local still = false
	for _, other in pairs(touchInputs) do
		if other == side then
			still = true
		end
	end
	if not still then
		held[side] = false
		setButtonLook(side == "Left" and leftButton or rightButton, false)
	end
end)

UserInputService.InputChanged:Connect(function(input)
	local side = touchInputs[input]
	if not side or input.UserInputType ~= Enum.UserInputType.Touch then
		return
	end
	local button = side == "Left" and leftButton or rightButton
	local other = side == "Left" and rightButton or leftButton
	if not inside(input, button) and inside(input, other) then
		local otherSide = side == "Left" and "Right" or "Left"
		touchInputs[input] = otherSide
		held[side] = false
		held[otherSide] = true
		setButtonLook(button, false)
		setButtonLook(other, true)
	end
end)

RunService.RenderStepped:Connect(function(dt)
	if not state.Active then
		return
	end
	dt = math.min(dt, 1 / 20)
	local now = os.clock()
	state.Time += dt

	local dir = 0
	if held.Left or keysHeld.Left > 0 then
		dir -= 1
	end
	if held.Right or keysHeld.Right > 0 then
		dir += 1
	end
	local targetVel = dir * CONFIG.BarSpeed
	state.BarVel += (targetVel - state.BarVel) * math.min(1, dt * CONFIG.BarAccel)
	state.Bar += state.BarVel * dt
	local maxBar = 1 - CONFIG.BarWidth
	if state.Bar <= 0 then
		state.Bar = 0
		state.BarVel = math.max(0, state.BarVel)
	elseif state.Bar >= maxBar then
		state.Bar = maxBar
		state.BarVel = math.min(0, state.BarVel)
	end

	if now >= state.NextTurn or math.abs(state.FishTarget - state.Fish) < 0.02 then
		pickFishTarget(now)
	end
	local desired = math.clamp((state.FishTarget - state.Fish) * 6, -state.FishMax, state.FishMax)
	desired += math.sin(state.Time * 9.3) * 0.06 * state.Difficulty
	state.FishVel += (desired - state.FishVel) * math.min(1, dt * 7)
	state.Fish = math.clamp(state.Fish + state.FishVel * dt, 0, 1)
	if state.Fish <= 0 or state.Fish >= 1 then
		state.FishVel = 0
		pickFishTarget(now)
	end

	local half = CONFIG.FishSize / 2 / TRACK_W
	local fishCenter = half + state.Fish * (1 - half * 2)
	local isInside = fishCenter >= state.Bar and fishCenter <= state.Bar + CONFIG.BarWidth
	setInsideLook(isInside)
	if isInside then
		state.Progress = math.min(1, state.Progress + CONFIG.FillRate * dt)
	else
		state.Progress = math.max(0, state.Progress - CONFIG.DrainRate * dt)
	end
	render()
	if state.Progress >= 1 then
		finish(true)
	elseif state.Progress <= 0 then
		finish(false)
	end
end)

local startEvent = new("BindableEvent", { Name = "StartFishing" }, gui)
local stopEvent = new("BindableEvent", { Name = "StopFishing" }, gui)
startEvent.Event:Connect(startFishing)
stopEvent.Event:Connect(stopFishing)

if SHOW_TEST_BUTTONS then
	local testGui = new("ScreenGui", {
		Name = "HorizonFishingTest",
		ResetOnSpawn = false,
		ScreenInsets = Enum.ScreenInsets.DeviceSafeInsets,
		DisplayOrder = 12,
	}, playerGui)
	local testButton = new("TextButton", {
		Name = "Fish",
		AnchorPoint = Vector2.new(0, 0.5),
		Position = UDim2.new(0, 16, 0.5, 0),
		Size = UDim2.fromOffset(90, 36),
		BackgroundColor3 = CONFIG.PanelColor,
		BackgroundTransparency = 0.4,
		AutoButtonColor = false,
		FontFace = FONT,
		TextSize = 22,
		TextColor3 = CONFIG.Text,
		Text = "Fish",
	}, testGui)
	corner(testButton, 8)
	testButton.Activated:Connect(function()
		startFishing({ Difficulty = 1 })
	end)
	gui.Destroying:Connect(function()
		testGui:Destroy()
	end)
end

gui.Destroying:Connect(function()
	bindKeys(false)
end)
