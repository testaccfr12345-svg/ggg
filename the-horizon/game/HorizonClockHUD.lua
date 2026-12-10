local Players = game:GetService("Players")
local Lighting = game:GetService("Lighting")
local UserInputService = game:GetService("UserInputService")
local TweenService = game:GetService("TweenService")
local TextService = game:GetService("TextService")

local SHOW_TEST_BUTTONS = false

local COLD_MAX = 10
local HOT_MIN = 28
local FREEZE_WARN = 0
local HEAT_WARN = 35

local CONFIG = {
	Cream = Color3.fromRGB(237, 232, 220),
	Blue = Color3.fromRGB(142, 201, 234),
	Orange = Color3.fromRGB(242, 146, 90),
	FontEnum = Enum.Font.PatrickHand,
	FontScale = 1.354,
	Ascent = 1.042,
	CapHeight = 0.661,
	DesignWidth = 896,
	DesignHeight = 414,
	Right = 5,
	Top = 6,
	Line2Top = 34,
	TimeSize = 24,
	TempSize = 19,
	TextToIcon = 17,
	TimeIconDrop = 1,
	TempIconDrop = 3,
	TimeIconSlot = 32,
	WarnTime = 0.25,
	MessageTop = 3,
	MessageLineGap = -3,
	MessageShadow = 0.55,
	MessageShadowDrop = 1,
	MessageShadowBlur = 3,
	FreezeTop = Color3.fromRGB(255, 255, 255),
	FreezeBottom = Color3.fromRGB(142, 201, 234),
	HotTop = Color3.fromRGB(255, 214, 107),
	HotBottom = Color3.fromRGB(238, 123, 79),
	UpdateEvery = 0.5,
	Haze = "rbxassetid://124518107594960",
	HazeTransparency = 0.88,
	HazePadX = 15,
	HazePadY = 7.5,
	HazeTall = 1.9,
	TextInk = 0.72,
	IconInk = 0.55,
	Icons = {
		Sun = { Image = "rbxassetid://76346199364539", Size = 42 },
		Moon = { Image = "rbxassetid://110725796272024", Size = 42 },
		Cold = { Image = "rbxassetid://106049028984223", Size = 35 },
		Normal = { Image = "rbxassetid://78891740843126", Size = 35 },
		Hot = { Image = "rbxassetid://94030415428041", Size = 42 },
	},
	ColdGlow = "rbxassetid://72818275267853",
	HotGlow = "rbxassetid://103919958330946",
}

local testTemperature = 18

local function GetTemperature()
	local temperature = Players.LocalPlayer:GetAttribute("Temperature")
	if type(temperature) == "number" then
		return temperature
	end
	return testTemperature
end

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")
local FONT = Font.fromEnum(CONFIG.FontEnum)

for _, name in ipairs({ "HorizonClockHUD", "HorizonClockTest" }) do
	local old = playerGui:FindFirstChild(name)
	if old then
		old:Destroy()
	end
end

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

local function textCenter(top, size)
	return top + (CONFIG.Ascent - CONFIG.CapHeight / 2) * size
end

local gui = new("ScreenGui", {
	Name = "HorizonClockHUD",
	ResetOnSpawn = false,
	ScreenInsets = Enum.ScreenInsets.DeviceSafeInsets,
	ClipToDeviceSafeArea = false,
	ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
	DisplayOrder = 8,
}, playerGui)

local stage = new("Frame", {
	Name = "Stage",
	AnchorPoint = Vector2.new(0.5, 0),
	Position = UDim2.fromScale(0.5, 0),
	Size = UDim2.fromOffset(CONFIG.DesignWidth, CONFIG.DesignHeight),
	BackgroundTransparency = 1,
}, gui)
local stageScale = new("UIScale", {}, stage)

local function shadowFor(label)
	return new("UIShadow", {
		Mode = Enum.ApplyShadowMode.Text,
		Color = Color3.new(0, 0, 0),
		Offset = UDim2.fromOffset(0, CONFIG.MessageShadowDrop),
		BlurRadius = UDim.new(0, CONFIG.MessageShadowBlur),
		Transparency = 1,
	}, label)
end
local ICON_CENTER_X = CONFIG.Right + CONFIG.TimeIconSlot / 2

local clock = new("Frame", {
	Name = "Clock",
	AnchorPoint = Vector2.new(1, 0),
	Position = UDim2.fromScale(1, 0),
	Size = UDim2.fromOffset(260, 70),
	BackgroundTransparency = 1,
}, stage)

local clockScale = new("UIScale", {}, clock)

local function isTouch()
	local ok, pref = pcall(function()
		return UserInputService.PreferredInput
	end)
	if ok and pref then
		return pref == Enum.PreferredInput.Touch
	end
	return UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled
end

local function updateScale()
	local size = gui.AbsoluteSize
	if size.X < 1 or size.Y < 1 then
		return
	end
	local sc = math.min(size.X / CONFIG.DesignWidth, size.Y / CONFIG.DesignHeight)
	stageScale.Scale = sc
	stage.Size = UDim2.fromOffset(size.X / sc, size.Y / sc)
	local mobile = playerGui:FindFirstChild("HorizonMobileButtons")
	local dx, dy, k = 0, 0, 1
	if mobile and isTouch() then
		dx = tonumber(mobile:GetAttribute("ClockX")) or 0
		dy = tonumber(mobile:GetAttribute("ClockY")) or 0
		k = (tonumber(mobile:GetAttribute("ClockSize")) or 100) / 100
	end
	clock.Position = UDim2.new(1, dx / sc, 0, dy / sc)
	clockScale.Scale = k
end
gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(updateScale)
pcall(function()
	UserInputService:GetPropertyChangedSignal("PreferredInput"):Connect(updateScale)
end)
local layoutWatch = { gui = nil, connection = nil }
local function watchLayout()
	local mobile = playerGui:FindFirstChild("HorizonMobileButtons")
	if mobile ~= layoutWatch.gui then
		if layoutWatch.connection then
			layoutWatch.connection:Disconnect()
		end
		layoutWatch.gui = mobile
		layoutWatch.connection = mobile and mobile.AttributeChanged:Connect(function(attr)
			if attr:sub(1, 5) == "Clock" then
				updateScale()
			end
		end)
	end
	updateScale()
end
playerGui.ChildAdded:Connect(function(child)
	if child.Name == "HorizonMobileButtons" then
		task.defer(watchLayout)
	end
end)
watchLayout()

local function hazeFor(name)
	return new("ImageLabel", {
		Name = name,
		AnchorPoint = Vector2.new(0.5, 0.5),
		BackgroundTransparency = 1,
		Image = CONFIG.Haze,
		ImageColor3 = Color3.new(0, 0, 0),
		ImageTransparency = CONFIG.HazeTransparency,
		ZIndex = 0,
	}, clock)
end
local timeHaze = hazeFor("TimeHaze")
local tempHaze = hazeFor("TempHaze")

local timeLabel = new("TextLabel", {
	Name = "Time",
	AnchorPoint = Vector2.new(1, 0),
	Position = UDim2.new(1, -(ICON_CENTER_X + CONFIG.TextToIcon), 0, CONFIG.Top),
	Size = UDim2.fromOffset(220, ts(CONFIG.TimeSize)),
	BackgroundTransparency = 1,
	FontFace = FONT,
	TextSize = ts(CONFIG.TimeSize),
	TextColor3 = CONFIG.Cream,
	TextXAlignment = Enum.TextXAlignment.Right,
	Text = "",
}, clock)

local timeIcon = new("ImageLabel", {
	Name = "TimeIcon",
	AnchorPoint = Vector2.new(0.5, 0.5),
	Position = UDim2.new(1, -ICON_CENTER_X, 0, textCenter(CONFIG.Top, CONFIG.TimeSize) + CONFIG.TimeIconDrop),
	Size = UDim2.fromOffset(CONFIG.Icons.Sun.Size, CONFIG.Icons.Sun.Size),
	BackgroundTransparency = 1,
	ImageColor3 = Color3.new(1, 1, 1),
	ScaleType = Enum.ScaleType.Fit,
}, clock)

local tempLabel = new("TextLabel", {
	Name = "Temperature",
	AnchorPoint = Vector2.new(1, 0),
	Position = UDim2.new(1, -(ICON_CENTER_X + CONFIG.TextToIcon), 0, CONFIG.Line2Top + CONFIG.TempIconDrop),
	Size = UDim2.fromOffset(220, ts(CONFIG.TempSize)),
	BackgroundTransparency = 1,
	FontFace = FONT,
	TextSize = ts(CONFIG.TempSize),
	TextColor3 = CONFIG.Cream,
	TextXAlignment = Enum.TextXAlignment.Right,
	Text = "",
}, clock)

local tempHolder = new("Frame", {
	Name = "TempIcon",
	AnchorPoint = Vector2.new(0.5, 0.5),
	Position = UDim2.new(1, -ICON_CENTER_X, 0, textCenter(CONFIG.Line2Top, CONFIG.TempSize) + CONFIG.TempIconDrop),
	Size = UDim2.fromOffset(32, 32),
	BackgroundTransparency = 1,
}, clock)
local tempGlow = new("ImageLabel", {
	Name = "Glow",
	AnchorPoint = Vector2.new(0.5, 0.5),
	Position = UDim2.fromScale(0.5, 0.5),
	Size = UDim2.fromOffset(25, 25),
	BackgroundTransparency = 1,
	ImageColor3 = Color3.new(1, 1, 1),
	ImageTransparency = 1,
	ScaleType = Enum.ScaleType.Fit,
	ZIndex = 1,
}, tempHolder)
local tempIcon = new("ImageLabel", {
	Name = "Icon",
	AnchorPoint = Vector2.new(0.5, 0.5),
	Position = UDim2.fromScale(0.5, 0.5),
	Size = UDim2.fromOffset(25, 25),
	BackgroundTransparency = 1,
	ImageColor3 = Color3.new(1, 1, 1),
	ScaleType = Enum.ScaleType.Fit,
	ZIndex = 2,
}, tempHolder)

local function placeHaze(haze, text, size, top, iconSize)
	local width = TextService:GetTextSize(text, ts(size), CONFIG.FontEnum, Vector2.new(1000, 100)).X
	local left = ICON_CENTER_X + CONFIG.TextToIcon + width
	local right = ICON_CENTER_X - iconSize * CONFIG.IconInk / 2
	local ink = math.max(size * CONFIG.TextInk, iconSize * CONFIG.IconInk)
	haze.Position = UDim2.new(1, -(left + right) / 2, 0, textCenter(top, size))
	haze.Size = UDim2.fromOffset(left - right + CONFIG.HazePadX * 2, ink * CONFIG.HazeTall + CONFIG.HazePadY * 2)
end

local message = new("Frame", {
	Name = "WarningMessage",
	AnchorPoint = Vector2.new(0.5, 0),
	Position = UDim2.new(0.5, 0, 0, CONFIG.MessageTop),
	Size = UDim2.fromOffset(600, 60),
	BackgroundTransparency = 1,
	Visible = false,
}, stage)
local slide = new("Frame", {
	Name = "Slide",
	Size = UDim2.fromScale(1, 1),
	BackgroundTransparency = 1,
}, message)
local messageTitle = new("TextLabel", {
	Name = "Title",
	AnchorPoint = Vector2.new(0.5, 0),
	Position = UDim2.new(0.5, 0, 0, 0),
	Size = UDim2.new(1, 0, 0, ts(26)),
	BackgroundTransparency = 1,
	FontFace = FONT,
	TextSize = ts(26),
	TextColor3 = Color3.new(1, 1, 1),
	TextTransparency = 1,
	Text = "",
}, slide)
local messageTitleShadow = shadowFor(messageTitle)
local messageTitleGradient = new("UIGradient", { Rotation = 90 }, messageTitle)
local messageBody = new("TextLabel", {
	Name = "Body",
	AnchorPoint = Vector2.new(0.5, 0),
	Position = UDim2.new(0.5, 0, 0, ts(26) + CONFIG.MessageLineGap),
	Size = UDim2.new(1, 0, 0, ts(17)),
	BackgroundTransparency = 1,
	FontFace = FONT,
	TextSize = ts(17),
	TextColor3 = Color3.new(1, 1, 1),
	TextTransparency = 1,
	Text = "",
}, slide)
local messageBodyShadow = shadowFor(messageBody)

local messageAlpha = new("NumberValue", { Value = 0 }, message)
messageAlpha.Changed:Connect(function(a)
	messageTitle.TextTransparency = 1 - a
	messageBody.TextTransparency = 1 - a
	messageTitleShadow.Transparency = 1 - (1 - CONFIG.MessageShadow) * a
	messageBodyShadow.Transparency = 1 - (1 - CONFIG.MessageShadow) * a
end)

local DROP_FROM = -16
local LIFT_TO = -8
local function messageAt(dy)
	return UDim2.fromOffset(0, dy)
end

local messageSeq = 0
local messageTweens = {}
local function stopMessageTweens()
	for _, t in ipairs(messageTweens) do
		t:Cancel()
	end
	messageTweens = {}
end
local function messagePlay(object, info, goal)
	local t = TweenService:Create(object, info, goal)
	table.insert(messageTweens, t)
	t:Play()
	return t
end

local MESSAGES = {
	Freezing = { Title = "Freezing", Body = "Get to a fire or wear warmer clothes", Top = CONFIG.FreezeTop, Bottom = CONFIG.FreezeBottom },
	Overheating = { Title = "Overheating", Body = "Find shade or drink water", Top = CONFIG.HotTop, Bottom = CONFIG.HotBottom },
}

local function showMessage(kind)
	local data = MESSAGES[kind]
	if not data then
		return
	end
	messageSeq += 1
	stopMessageTweens()
	messageTitle.Text = data.Title
	messageTitleGradient.Color = ColorSequence.new({
		ColorSequenceKeypoint.new(0, data.Top),
		ColorSequenceKeypoint.new(0.15, data.Top),
		ColorSequenceKeypoint.new(0.8, data.Bottom),
		ColorSequenceKeypoint.new(1, data.Bottom),
	})
	messageBody.Text = data.Body
	message.Visible = true
	slide.Position = messageAt(DROP_FROM)
	messageAlpha.Value = 0
	local inInfo = TweenInfo.new(0.4, Enum.EasingStyle.Quint, Enum.EasingDirection.Out)
	messagePlay(messageAlpha, inInfo, { Value = 1 })
	messagePlay(slide, inInfo, { Position = messageAt(0) })
end

local function hideMessage()
	if not message.Visible then
		return
	end
	messageSeq += 1
	local my = messageSeq
	stopMessageTweens()
	local outInfo = TweenInfo.new(0.2, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
	messagePlay(messageAlpha, outInfo, { Value = 0 })
	messagePlay(slide, outInfo, { Position = messageAt(LIFT_TO) }).Completed:Connect(function(state)
		if state == Enum.PlaybackState.Completed and my == messageSeq then
			message.Visible = false
		end
	end)
end

local function formatTime(clockTime)
	local totalMinutes = math.floor(clockTime * 60) % (24 * 60)
	local hour = math.floor(totalMinutes / 60)
	local minute = totalMinutes % 60
	local h12 = hour % 12
	if h12 == 0 then
		h12 = 12
	end
	return string.format("%d:%02d %s", h12, minute, hour < 12 and "AM" or "PM"), hour >= 6 and hour < 18
end

local warnTweens = {}
local function warnTween(object, goal)
	local t = TweenService:Create(object, TweenInfo.new(CONFIG.WarnTime, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), goal)
	table.insert(warnTweens, t)
	t:Play()
end

local shown = { Time = nil, Day = nil, Temp = nil, Icon = nil, Warn = false }

local function setWarning(kind)
	if shown.Warn == kind then
		return
	end
	local previous = shown.Warn
	shown.Warn = kind
	for _, t in ipairs(warnTweens) do
		t:Cancel()
	end
	warnTweens = {}
	if kind then
		tempGlow.Image = kind == "Freezing" and CONFIG.ColdGlow or CONFIG.HotGlow
		warnTween(tempLabel, { TextColor3 = kind == "Freezing" and CONFIG.Blue or CONFIG.Orange })
		warnTween(tempGlow, { ImageTransparency = 0.1 })
		showMessage(kind)
	else
		warnTween(tempLabel, { TextColor3 = CONFIG.Cream })
		warnTween(tempGlow, { ImageTransparency = 1 })
		hideMessage()
	end
	return previous
end

local function update()
	local text, isDay = formatTime(Lighting.ClockTime)
	if text ~= shown.Time then
		shown.Time = text
		timeLabel.Text = text
		placeHaze(timeHaze, text, CONFIG.TimeSize, CONFIG.Top, CONFIG.Icons.Sun.Size)
	end
	if isDay ~= shown.Day then
		shown.Day = isDay
		timeIcon.Image = isDay and CONFIG.Icons.Sun.Image or CONFIG.Icons.Moon.Image
	end
	local temp = math.floor((tonumber(GetTemperature()) or 0) + 0.5)
	if temp ~= shown.Temp then
		shown.Temp = temp
		tempLabel.Text = temp .. "°C"
		local iconName = temp <= COLD_MAX and "Cold" or (temp >= HOT_MIN and "Hot" or "Normal")
		if iconName ~= shown.Icon then
			shown.Icon = iconName
			local info = CONFIG.Icons[iconName]
			tempIcon.Image = info.Image
			tempIcon.Size = UDim2.fromOffset(info.Size, info.Size)
			tempGlow.Size = UDim2.fromOffset(info.Size, info.Size)
		end
		placeHaze(tempHaze, tempLabel.Text, CONFIG.TempSize, CONFIG.Line2Top, CONFIG.Icons[iconName].Size)
		local warn = false
		if temp <= FREEZE_WARN then
			warn = "Freezing"
		elseif temp >= HEAT_WARN then
			warn = "Overheating"
		end
		setWarning(warn)
	end
end

local function tick()
	if not gui.Parent then
		return
	end
	update()
	task.delay(CONFIG.UpdateEvery, tick)
end
tick()

if SHOW_TEST_BUTTONS then
	local testGui = new("ScreenGui", {
		Name = "HorizonClockTest",
		ResetOnSpawn = false,
		ScreenInsets = Enum.ScreenInsets.DeviceSafeInsets,
		DisplayOrder = 8,
	}, playerGui)
	local holder = new("Frame", {
		Name = "TestButtons",
		AnchorPoint = Vector2.new(0, 0.5),
		Position = UDim2.new(0, 16, 0.5, 0),
		Size = UDim2.fromOffset(100, 4 * 42 - 6),
		BackgroundTransparency = 1,
	}, testGui)
	new("UIListLayout", { SortOrder = Enum.SortOrder.LayoutOrder, Padding = UDim.new(0, 6) }, holder)
	local function testButton(order, text, fn)
		local button = new("TextButton", {
			Name = text,
			LayoutOrder = order,
			Size = UDim2.fromOffset(100, 36),
			BackgroundColor3 = Color3.fromRGB(16, 21, 19),
			BackgroundTransparency = 0.4,
			AutoButtonColor = false,
			FontFace = FONT,
			TextSize = 22,
			TextColor3 = CONFIG.Cream,
			Text = text,
		}, holder)
		new("UICorner", { CornerRadius = UDim.new(0, 8) }, button)
		button.Activated:Connect(function()
			fn(button)
			update()
		end)
		return button
	end
	testButton(1, "Normal", function()
		testTemperature = 21
	end)
	testButton(2, "Hot", function()
		testTemperature = 41
	end)
	testButton(3, "Cold", function()
		testTemperature = -6
	end)
	testButton(4, "Day / Night", function()
		local hour = Lighting.ClockTime
		if hour >= 6 and hour < 18 then
			Lighting.ClockTime = 3 + 40 / 60
		else
			Lighting.ClockTime = 11 + 5 / 60
		end
	end)
	gui.Destroying:Connect(function()
		testGui:Destroy()
	end)
end
