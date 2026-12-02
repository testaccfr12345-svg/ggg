local Players = game:GetService("Players")
local Lighting = game:GetService("Lighting")
local TweenService = game:GetService("TweenService")
local TextService = game:GetService("TextService")

local SHOW_TEST_BUTTONS = true
local SHOW_TUNER = true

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
	Top = 5,
	Line2Top = 32,
	TimeSize = 24,
	TempSize = 19,
	TextToIcon = 17,
	TimeIconDrop = 1,
	TempIconDrop = 2,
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
		Normal = { Image = "rbxassetid://78891740843126", Size = 32 },
		Hot = { Image = "rbxassetid://94030415428041", Size = 42 },
	},
	ColdGlow = "rbxassetid://72818275267853",
	HotGlow = "rbxassetid://103919958330946",
}

local testTemperature = 18

local function GetTemperature()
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
	Position = UDim2.new(1, -(ICON_CENTER_X + CONFIG.TextToIcon), 0, CONFIG.Line2Top),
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

local function runTuner(gui, root)
	local UserInputService = game:GetService("UserInputService")
	local RunService = game:GetService("RunService")
	local function escapeRich(str)
		return (str:gsub("&", "&amp;"):gsub("<", "&lt;"):gsub(">", "&gt;"))
	end

	local function renderSpacing(label)
		local px = label:GetAttribute("LetterSpacing") or 0
		local raw = label:GetAttribute("RawText") or ""
		local out
		if px <= 0 then
			out = escapeRich(raw)
		else
			local gap = '<font size="' .. math.max(1, math.floor(px * 5 + 0.5)) .. '"> </font>'
			local chars = {}
			for _, code in utf8.codes(raw) do
				table.insert(chars, escapeRich(utf8.char(code)))
			end
			out = table.concat(chars, gap)
		end
		label:SetAttribute("RenderedText", out)
		label.Text = out
	end

	local function letterSpacing(label, px)
		if label:GetAttribute("RawText") == nil then
			label:SetAttribute("RawText", label.Text)
			label.RichText = true
			label:GetPropertyChangedSignal("Text"):Connect(function()
				if label.Text ~= label:GetAttribute("RenderedText") then
					label:SetAttribute("RawText", label.Text)
					renderSpacing(label)
				end
			end)
		end
		label:SetAttribute("LetterSpacing", math.max(0, px))
		renderSpacing(label)
	end

	local playerGui = Players.LocalPlayer:WaitForChild("PlayerGui")
	local target = root or gui
	local oldTuner = playerGui:FindFirstChild("HorizonClockTuner")
	if oldTuner then
		oldTuner:Destroy()
	end

	local T_ACCENT = Color3.fromRGB(233, 185, 73)
	local T_TEXT = Color3.fromRGB(237, 232, 220)
	local T_BG = Color3.fromRGB(16, 21, 19)
	local T_FONT = Enum.Font.GothamMedium
	local T_STEPS = { 1, 0.1, 2, 5, 10 }
	local W = 236

	local tunerGui = Instance.new("ScreenGui")
	tunerGui.Name = "HorizonClockTuner"
	tunerGui.ResetOnSpawn = false
	tunerGui.IgnoreGuiInset = true
	tunerGui.DisplayOrder = 1000
	tunerGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	tunerGui.Parent = playerGui

	local function make(className, props, parent)
		local o = Instance.new(className)
		for k, v in pairs(props) do
			o[k] = v
		end
		o.Parent = parent
		return o
	end
	local function round(parent, r)
		make("UICorner", { CornerRadius = UDim.new(0, r) }, parent)
	end

	local catcher = make("TextButton", {
		Size = UDim2.fromScale(1, 1),
		BackgroundTransparency = 1,
		Text = "",
		AutoButtonColor = false,
		Visible = false,
		ZIndex = 1,
	}, tunerGui)
	local highlight = make("Frame", { BackgroundTransparency = 1, Visible = false, ZIndex = 2 }, tunerGui)
	make("UIStroke", { Color = T_ACCENT, Thickness = 2 }, highlight)

	local panel = make("Frame", {
		Position = UDim2.fromOffset(140, 60),
		Size = UDim2.fromOffset(W, 316),
		BackgroundColor3 = T_BG,
		BackgroundTransparency = 0.05,
		ZIndex = 10,
	}, tunerGui)
	round(panel, 8)
	make("UIStroke", { Color = T_ACCENT, Thickness = 1, Transparency = 0.4 }, panel)

	local function label(parent, text, x, y, w, h, size)
		return make("TextLabel", {
			Position = UDim2.fromOffset(x, y),
			Size = UDim2.fromOffset(w, h),
			BackgroundTransparency = 1,
			Font = T_FONT,
			Text = text,
			TextSize = size or 12,
			TextColor3 = T_TEXT,
			TextXAlignment = Enum.TextXAlignment.Left,
			TextTruncate = Enum.TextTruncate.AtEnd,
			ZIndex = 11,
		}, parent)
	end
	local function button(parent, text, x, y, w, h)
		local b = make("TextButton", {
			Position = UDim2.fromOffset(x, y),
			Size = UDim2.fromOffset(w, h),
			BackgroundColor3 = Color3.new(1, 1, 1),
			BackgroundTransparency = 0.88,
			AutoButtonColor = true,
			Font = T_FONT,
			Text = text,
			TextSize = 12,
			TextColor3 = T_TEXT,
			ZIndex = 11,
		}, parent)
		round(b, 5)
		return b
	end

	local titleBar = make("Frame", { Size = UDim2.new(1, 0, 0, 24), BackgroundTransparency = 1, ZIndex = 11 }, panel)
	label(titleBar, "UI Tuner  (drag here)", 8, 0, 170, 24, 12).TextColor3 = T_ACCENT
	local minButton = button(titleBar, "–", W - 28, 3, 22, 18)

	local body = make("Frame", {
		Position = UDim2.fromOffset(0, 24),
		Size = UDim2.new(1, 0, 1, -24),
		BackgroundTransparency = 1,
		ZIndex = 11,
	}, panel)

	local pickButton = button(body, "Pick", 8, 0, 52, 24)
	local dragButton = button(body, "Drag", 64, 0, 52, 24)
	local upButton = button(body, "Bigger part", 120, 0, 74, 24)
	local stepButton = button(body, "x1", 198, 0, 30, 24)

	local nameLabel = label(body, "Tap Pick, then tap something", 8, 28, W - 16, 16, 12)
	nameLabel.TextColor3 = T_ACCENT
	local changeLabel = label(body, "", 8, 44, W - 16, 30, 11)
	changeLabel.TextWrapped = true
	changeLabel.TextTruncate = Enum.TextTruncate.None
	changeLabel.TextYAlignment = Enum.TextYAlignment.Top

	local selected = nil
	local originals = {}
	local stepIndex = 1
	local mode = "none"

	local function step()
		return T_STEPS[stepIndex]
	end
	local function isText(o)
		return o:IsA("TextLabel") or o:IsA("TextButton") or o:IsA("TextBox")
	end

	local NAMED = {
		Stage = "Whole HUD",
		Clock = "Whole clock (time, temp, shadows)",
		Time = "Time text",
		TimeIcon = "Sun/Moon icon",
		Temperature = "Temperature text",
		TempIcon = "Temp icon holder",
		Glow = "Cold/hot glow",
		Icon = "Temp icon",
		TimeHaze = "Time shadow",
		TempHaze = "Temp shadow",
		WarningMessage = "Warning message",
		Title = "Warning title",
		Body = "Warning line",
	}

	local friendly
	friendly = function(o)
		if not o or o == target then
			return "HUD"
		end
		if NAMED[o.Name] then
			return NAMED[o.Name]
		end
		if isText(o) and o.Text ~= "" then
			local t = o.Text
			if #t > 22 then
				t = t:sub(1, 20) .. "…"
			end
			return '"' .. t .. '" text'
		end
		return "Part of " .. friendly(o.Parent)
	end

	local function remember(o)
		if originals[o] then
			return
		end
		local entry = { Position = o.Position, Size = o.Size, compX = 0, compY = 0, Spacing = o:GetAttribute("LetterSpacing") or 0 }
		if isText(o) then
			entry.TextSize = o.TextSize
		end
		originals[o] = entry
	end

	local function changes(o)
		local orig = originals[o]
		if not orig then
			return {}
		end
		local list = {}
		local dx = math.floor((o.Position.X.Offset - orig.Position.X.Offset - orig.compX) * 10 + 0.5) / 10
		local dy = math.floor((o.Position.Y.Offset - orig.Position.Y.Offset - orig.compY) * 10 + 0.5) / 10
		if dx ~= 0 then
			table.insert(list, "moved " .. math.abs(dx) .. (dx < 0 and " left" or " right"))
		end
		if dy ~= 0 then
			table.insert(list, "moved " .. math.abs(dy) .. (dy < 0 and " up" or " down"))
		end
		local dw = math.floor((o.Size.X.Offset - orig.Size.X.Offset) * 10 + 0.5) / 10
		local dh = math.floor((o.Size.Y.Offset - orig.Size.Y.Offset) * 10 + 0.5) / 10
		if dw ~= 0 then
			table.insert(list, (dw < 0 and "narrower " or "wider ") .. math.abs(dw))
		end
		if dh ~= 0 then
			table.insert(list, (dh < 0 and "shorter " or "taller ") .. math.abs(dh))
		end
		local ds = math.floor(((o:GetAttribute("LetterSpacing") or 0) - orig.Spacing) * 10 + 0.5) / 10
		if ds ~= 0 then
			table.insert(list, "letters " .. (ds < 0 and "closer " or "wider ") .. math.abs(ds))
		end
		if orig.TextSize and o.TextSize ~= orig.TextSize then
			local dt = math.floor((o.TextSize - orig.TextSize) * 10 + 0.5) / 10
			table.insert(list, "text " .. (dt < 0 and "smaller " or "bigger ") .. math.abs(dt))
		end
		return list
	end

	local function refreshInfo()
		if not selected or not selected.Parent then
			selected = nil
			nameLabel.Text = "Tap Pick, then tap something"
			changeLabel.Text = ""
			return
		end
		nameLabel.Text = friendly(selected)
		local list = changes(selected)
		changeLabel.Text = #list > 0 and table.concat(list, ", ") or "No changes yet"
	end

	local function selectObject(o)
		selected = o
		refreshInfo()
	end

	local function setMode(m)
		mode = mode == m and "none" or m
		catcher.Visible = mode ~= "none"
		pickButton.TextColor3 = mode == "pick" and T_ACCENT or T_TEXT
		dragButton.TextColor3 = mode == "drag" and T_ACCENT or T_TEXT
		pickButton.BackgroundTransparency = mode == "pick" and 0.6 or 0.88
		dragButton.BackgroundTransparency = mode == "drag" and 0.6 or 0.88
	end

	local function effectiveScale(o)
		local sc = 1
		local cur = o.Parent
		while cur and cur ~= target do
			local u = cur:FindFirstChildOfClass("UIScale")
			if u then
				sc *= u.Scale
			end
			cur = cur.Parent
		end
		return sc
	end

	local function apply(kind, a, b)
		local o = selected
		if not o then
			return
		end
		remember(o)
		local n = step()
		if kind == "move" then
			local p = o.Position
			o.Position = UDim2.new(p.X.Scale, p.X.Offset + a * n, p.Y.Scale, p.Y.Offset + b * n)
		elseif kind == "size" and isText(o) and b == 0 and a ~= 0 then
			letterSpacing(o, (o:GetAttribute("LetterSpacing") or 0) + a * math.max(n, 1))
		elseif kind == "size" then
			local sz = o.Size
			local dw, dh = a * n, b * n
			o.Size = UDim2.new(sz.X.Scale, sz.X.Offset + dw, sz.Y.Scale, sz.Y.Offset + dh)
			local shiftX = -dw * (0.5 - o.AnchorPoint.X)
			local shiftY = -dh * (0.5 - o.AnchorPoint.Y)
			if shiftX ~= 0 or shiftY ~= 0 then
				local p = o.Position
				o.Position = UDim2.new(p.X.Scale, p.X.Offset + shiftX, p.Y.Scale, p.Y.Offset + shiftY)
				local orig = originals[o]
				orig.compX += shiftX
				orig.compY += shiftY
			end
		elseif kind == "text" and isText(o) then
			o.TextSize = math.clamp(o.TextSize + a * n, 1, 100)
		end
		refreshInfo()
	end

	local function holdButton(b, fn)
		local holding = false
		b.InputBegan:Connect(function(input)
			if input.UserInputType ~= Enum.UserInputType.MouseButton1 and input.UserInputType ~= Enum.UserInputType.Touch then
				return
			end
			holding = true
			fn()
			local function again()
				if holding then
					fn()
					task.delay(0.07, again)
				end
			end
			task.delay(0.35, again)
		end)
		b.InputEnded:Connect(function(input)
			if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
				holding = false
			end
		end)
		b.MouseLeave:Connect(function()
			holding = false
		end)
	end

	local sections = {
		{ "Move", { { "Left", "move", -1, 0 }, { "Right", "move", 1, 0 }, { "Up", "move", 0, -1 }, { "Down", "move", 0, 1 } } },
		{ "Size", { { "Smaller", "size", -1, -1 }, { "Bigger", "size", 1, 1 } } },
		{ "Text", { { "Smaller", "text", -1, 0 }, { "Bigger", "text", 1, 0 } } },
		{ "Width", { { "Narrower", "size", -1, 0 }, { "Wider", "size", 1, 0 } } },
		{ "Height", { { "Shorter", "size", 0, -1 }, { "Taller", "size", 0, 1 } } },
	}
	local y = 78
	for _, section in ipairs(sections) do
		label(body, section[1], 8, y, 50, 24, 12).TextTransparency = 0.25
		local count = #section[2]
		local x0, total = 58, W - 58 - 8
		local bw = (total - (count - 1) * 4) / count
		for i, spec in ipairs(section[2]) do
			local b = button(body, spec[1], x0 + (i - 1) * (bw + 4), y, bw, 24)
			holdButton(b, function()
				apply(spec[2], spec[3], spec[4])
			end)
		end
		y += 30
	end

	local resetButton = button(body, "Undo this", 8, y + 2, 70, 22)
	local resetAllButton = button(body, "Undo all", 82, y + 2, 64, 22)
	local copyButton = button(body, "Copy all", 150, y + 2, W - 158, 22)
	copyButton.BackgroundColor3 = T_ACCENT
	copyButton.BackgroundTransparency = 0
	copyButton.TextColor3 = Color3.fromRGB(27, 26, 20)
	panel.Size = UDim2.fromOffset(W, 24 + y + 30)
	local fullHeight = 24 + y + 30

	local exportFrame = make("Frame", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.new(0.96, 0, 0.92, 0),
		BackgroundColor3 = T_BG,
		BackgroundTransparency = 0,
		Visible = false,
		ZIndex = 20,
	}, tunerGui)
	round(exportFrame, 8)
	make("UIStroke", { Color = T_ACCENT, Thickness = 1 }, exportFrame)
	label(exportFrame, "Screenshot this (scroll for more) and send it", 10, 4, 400, 22, 13).ZIndex = 21
	local closeExport = button(exportFrame, "Close", 0, 4, 60, 22)
	closeExport.AnchorPoint = Vector2.new(1, 0)
	closeExport.Position = UDim2.new(1, -8, 0, 4)
	closeExport.ZIndex = 21
	local exportScroll = make("ScrollingFrame", {
		Position = UDim2.fromOffset(8, 30),
		Size = UDim2.new(1, -16, 1, -84),
		BackgroundTransparency = 1,
		CanvasSize = UDim2.new(),
		AutomaticCanvasSize = Enum.AutomaticSize.Y,
		ScrollBarThickness = 6,
		ZIndex = 21,
	}, exportFrame)
	local copyHint = label(exportFrame, "Tap the box below, hold, Select All, Copy, then send it:", 10, 0, 600, 18, 12)
	copyHint.AnchorPoint = Vector2.new(0, 1)
	copyHint.Position = UDim2.new(0, 10, 1, -46)
	copyHint.TextColor3 = T_ACCENT
	copyHint.ZIndex = 21
	local copyBox = make("TextBox", {
		AnchorPoint = Vector2.new(0, 1),
		Position = UDim2.new(0, 8, 1, -8),
		Size = UDim2.new(1, -16, 0, 34),
		BackgroundColor3 = Color3.new(1, 1, 1),
		BackgroundTransparency = 0.9,
		ClearTextOnFocus = false,
		TextEditable = true,
		MultiLine = false,
		TextWrapped = false,
		ClipsDescendants = true,
		Font = Enum.Font.Code,
		TextSize = 13,
		TextColor3 = T_TEXT,
		TextXAlignment = Enum.TextXAlignment.Left,
		Text = "",
		ZIndex = 21,
	}, exportFrame)
	round(copyBox, 6)
	local copyCode = ""
	local copyParts = {}
	local copyIndex = 1
	local partButton = button(exportFrame, "Next part", 0, 0, 90, 22)
	partButton.AnchorPoint = Vector2.new(1, 1)
	partButton.Position = UDim2.new(1, -8, 1, -46)
	partButton.ZIndex = 21
	partButton.Visible = false
	local function showPart()
		copyCode = copyParts[copyIndex] or ""
		copyBox.Text = copyCode
		if #copyParts > 1 then
			copyHint.Text = "Part " .. copyIndex .. " of " .. #copyParts .. ": tap box, hold, Select All, Copy, send. Then Next part."
		else
			copyHint.Text = "Tap the box below, hold, Select All, Copy, then send it:"
		end
		partButton.Visible = #copyParts > 1
	end
	partButton.Activated:Connect(function()
		copyBox:ReleaseFocus()
		copyIndex = copyIndex % math.max(#copyParts, 1) + 1
		showPart()
	end)
	copyBox.Focused:Connect(function()
		if copyBox.Text ~= copyCode then
			copyBox:ReleaseFocus()
			copyBox.Text = copyCode
			return
		end
		task.defer(function()
			copyBox.SelectionStart = 1
			copyBox.CursorPosition = #copyCode + 1
		end)
	end)
	copyBox.FocusLost:Connect(function()
		copyBox.Text = copyCode
	end)
	copyBox:GetPropertyChangedSignal("Text"):Connect(function()
		if copyBox.Text ~= copyCode and not copyBox:IsFocused() then
			copyBox.Text = copyCode
		end
	end)
	local exportBox = make("TextLabel", {
		Size = UDim2.new(1, -8, 0, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		BackgroundTransparency = 1,
		TextWrapped = true,
		Font = Enum.Font.Code,
		TextSize = 14,
		TextColor3 = T_TEXT,
		TextXAlignment = Enum.TextXAlignment.Left,
		TextYAlignment = Enum.TextYAlignment.Top,
		Text = "",
		ZIndex = 21,
	}, exportScroll)

	local function pathOf(o)
		local parts = {}
		local cur = o
		while cur and cur ~= target do
			local name = cur.Name
			local parent = cur.Parent
			if parent then
				local same, index = 0, 0
				for _, c in ipairs(parent:GetChildren()) do
					if c.Name == name then
						same += 1
						if c == cur then
							index = same
						end
					end
				end
				if same > 1 then
					name = name .. "#" .. index
				end
			end
			table.insert(parts, 1, name)
			cur = parent
		end
		return table.concat(parts, "/")
	end
	local function udim2(u)
		return string.format("%g,%g,%g,%g", u.X.Scale, u.X.Offset, u.Y.Scale, u.Y.Offset)
	end

	local function buildCode()
		local parts = {}
		for o, orig in pairs(originals) do
			if o.Parent and #changes(o) > 0 then
				local entry = pathOf(o) .. "=P" .. udim2(o.Position) .. "/S" .. udim2(o.Size)
				if orig.TextSize then
					entry ..= "/T" .. o.TextSize
				end
				if (o:GetAttribute("LetterSpacing") or 0) ~= 0 then
					entry ..= "/L" .. o:GetAttribute("LetterSpacing")
				end
				table.insert(parts, entry)
			end
		end
		table.sort(parts)
		return "HZT " .. table.concat(parts, " ; ") .. " ; COUNT=" .. #parts
	end

	local function buildExport()
		local lines = {}
		for o, orig in pairs(originals) do
			if o.Parent then
				local list = changes(o)
				if #list > 0 then
					local exact = "P " .. udim2(o.Position) .. "  S " .. udim2(o.Size)
					if orig.TextSize then
						exact ..= "  T " .. o.TextSize
					end
					table.insert(lines, "• " .. friendly(o) .. ": " .. table.concat(list, ", ") .. "\n   " .. pathOf(o) .. "  " .. exact)
				end
			end
		end
		table.sort(lines)
		if #lines == 0 then
			return "No changes yet"
		end
		local cam = workspace.CurrentCamera
		local vp = cam and cam.ViewportSize or Vector2.zero
		table.insert(lines, 1, string.format("HorizonUITuner export, screen %dx%d", vp.X, vp.Y))
		return table.concat(lines, "\n")
	end

	local function pickAt(pos)
		for _, o in ipairs(playerGui:GetGuiObjectsAtPosition(pos.X, pos.Y)) do
			if o:IsDescendantOf(target) and o.Name ~= "Slide" then
				return o
			end
		end
		return nil
	end

	local dragging = nil
	catcher.InputBegan:Connect(function(input)
		if input.UserInputType ~= Enum.UserInputType.MouseButton1 and input.UserInputType ~= Enum.UserInputType.Touch then
			return
		end
		if mode == "pick" then
			local o = pickAt(input.Position)
			if o then
				selectObject(o)
			end
		elseif mode == "drag" and selected then
			remember(selected)
			dragging = { start = input.Position, pos = selected.Position, scale = effectiveScale(selected) }
		end
	end)

	local panelDrag = nil
	titleBar.InputBegan:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
			panelDrag = { start = input.Position, pos = panel.Position }
		end
	end)

	UserInputService.InputChanged:Connect(function(input)
		if input.UserInputType ~= Enum.UserInputType.MouseMovement and input.UserInputType ~= Enum.UserInputType.Touch then
			return
		end
		if panelDrag then
			local d = input.Position - panelDrag.start
			panel.Position = UDim2.fromOffset(panelDrag.pos.X.Offset + d.X, panelDrag.pos.Y.Offset + d.Y)
		elseif dragging and selected then
			local d = (input.Position - dragging.start) / math.max(dragging.scale, 0.01)
			local p = dragging.pos
			selected.Position = UDim2.new(p.X.Scale, p.X.Offset + math.floor(d.X + 0.5), p.Y.Scale, p.Y.Offset + math.floor(d.Y + 0.5))
			refreshInfo()
		end
	end)
	UserInputService.InputEnded:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
			dragging = nil
			panelDrag = nil
		end
	end)

	pickButton.Activated:Connect(function()
		setMode("pick")
	end)
	dragButton.Activated:Connect(function()
		setMode("drag")
	end)
	upButton.Activated:Connect(function()
		if selected and selected.Parent and selected.Parent ~= target then
			local up = selected.Parent
			if up.Name == "Slide" and up.Parent then
				up = up.Parent
			end
			selectObject(up)
		end
	end)
	stepButton.Activated:Connect(function()
		stepIndex = stepIndex % #T_STEPS + 1
		stepButton.Text = "x" .. step()
	end)

	local function restore(o)
		local orig = originals[o]
		if not orig then
			return
		end
		o.Position = orig.Position
		o.Size = orig.Size
		if orig.TextSize then
			o.TextSize = orig.TextSize
		end
		if (o:GetAttribute("LetterSpacing") or 0) ~= orig.Spacing then
			letterSpacing(o, orig.Spacing)
		end
		originals[o] = nil
	end
	resetButton.Activated:Connect(function()
		if selected then
			restore(selected)
			refreshInfo()
		end
	end)
	resetAllButton.Activated:Connect(function()
		for o in pairs(originals) do
			if o.Parent then
				restore(o)
			end
		end
		table.clear(originals)
		refreshInfo()
	end)
	local exportNumber = 0
	copyButton.Activated:Connect(function()
		copyBox:ReleaseFocus()
		exportNumber += 1
		exportBox.Text = "Export #" .. exportNumber .. "\n" .. buildExport()
		local all = buildCode()
		table.clear(copyParts)
		local current = ""
		for entry in (all:gsub("^HZT ", "") .. " ; "):gmatch("(.-) ; ") do
			if entry ~= "" then
				if #current + #entry > 500 and current ~= "" then
					table.insert(copyParts, "HZT#" .. exportNumber .. " " .. current)
					current = ""
				end
				current = current == "" and entry or (current .. " ; " .. entry)
			end
		end
		table.insert(copyParts, "HZT#" .. exportNumber .. " " .. current)
		copyIndex = 1
		showPart()
		exportFrame.Visible = true
	end)
	closeExport.Activated:Connect(function()
		copyBox:ReleaseFocus()
		exportFrame.Visible = false
	end)

	local minimized = false
	minButton.Activated:Connect(function()
		minimized = not minimized
		body.Visible = not minimized
		panel.Size = UDim2.fromOffset(W, minimized and 24 or fullHeight)
		minButton.Text = minimized and "+" or "–"
	end)

	RunService.RenderStepped:Connect(function()
		local shown = selected ~= nil and selected.Parent ~= nil and selected:IsA("GuiObject")
		local current = selected
		while shown and current and current ~= game do
			if (current:IsA("GuiObject") and not current.Visible) or (current:IsA("ScreenGui") and not current.Enabled) then
				shown = false
			end
			current = current.Parent
		end
		if shown then
			highlight.Visible = true
			local origin = tunerGui.AbsolutePosition
			highlight.Position = UDim2.fromOffset(selected.AbsolutePosition.X - origin.X, selected.AbsolutePosition.Y - origin.Y)
			highlight.Size = UDim2.fromOffset(selected.AbsoluteSize.X, selected.AbsoluteSize.Y)
		else
			highlight.Visible = false
		end
	end)

	gui.Destroying:Connect(function()
		tunerGui:Destroy()
	end)
end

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

if SHOW_TUNER then
	runTuner(gui, stage)
end
