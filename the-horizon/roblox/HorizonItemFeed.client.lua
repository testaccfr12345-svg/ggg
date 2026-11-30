local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local TextService = game:GetService("TextService")

local SHOW_TEST_BUTTONS = true
local SHOW_LOOK_TEST = false

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")

local existing = playerGui:FindFirstChild("HorizonItemFeed")
if existing then
	existing:Destroy()
end

local CONFIG = {
	Added = Color3.fromRGB(237, 232, 220),
	Removed = Color3.fromRGB(224, 122, 110),
	Shadow = Color3.fromRGB(24, 19, 15),
	FontEnum = Enum.Font.PatrickHand,
	FontScale = 1.354,
	TextSize = 16,
	IconSize = 16,
	LetterSpacing = 0.6,
	Top = 8,
	LineHeight = 25,
	MaxLines = 3,
	RankAlpha = { 1, 0.7, 0.4 },
	ShowTime = 2,
	FadeInTime = 0.18,
	FadeOutTime = 0.25,
	MoveTime = 0.18,
	DesignWidth = 896,
	DesignHeight = 414,
	Icons = {
		Wood = "",
		Planks = "rbxassetid://78387750873126",
		Stone = "rbxassetid://127351259030040",
		Thatch = "",
		Fiber = "rbxassetid://85899584797851",
		Rope = "rbxassetid://94728420315409",
		Leaves = "rbxassetid://94252892154991",
		Scrap = "rbxassetid://123247338574784",
		Plastic = "rbxassetid://126538877519520",
		Nails = "rbxassetid://100720163739756",
		Hide = "rbxassetid://137106848150031",
	},
}

local TEST_ITEMS = { "Planks", "Stone", "Leaves" }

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

local function spaced(str, px)
	local gap = '<font size="' .. math.max(1, math.floor(px * CONFIG.FontScale / 0.24 + 0.5)) .. '"> </font>'
	local chars = {}
	for _, code in utf8.codes(str) do
		table.insert(chars, utf8.char(code))
	end
	return table.concat(chars, gap)
end

local gui = new("ScreenGui", {
	Name = "HorizonItemFeed",
	ResetOnSpawn = false,
	ScreenInsets = Enum.ScreenInsets.DeviceSafeInsets,
	ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
	DisplayOrder = 15,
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

local lines = {}

local feedColumn = new("Frame", {
	Name = "FeedColumn",
	Position = UDim2.new(0.5, 0, 0, 0),
	Size = UDim2.fromOffset(0, 0),
	BackgroundTransparency = 1,
}, stage)
local feedAnchor = new("NumberValue", { Value = 0.5 }, feedColumn)
feedAnchor.Changed:Connect(function(value)
	for _, child in ipairs(feedColumn:GetChildren()) do
		if child:IsA("Frame") then
			child.AnchorPoint = Vector2.new(value, 0)
		end
	end
end)

local function applyLine(line)
	local alpha = line.Fade.Value * line.RankAlpha.Value
	line.Label.TextTransparency = 1 - alpha
	line.Icon.ImageTransparency = 1 - alpha
	line.Shadow.Transparency = 1 - 0.6 * alpha
end

local MOVE = TweenInfo.new(CONFIG.MoveTime, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
local function layout()
	for index, line in ipairs(lines) do
		local position = UDim2.new(0, 0, 0, CONFIG.Top + (index - 1) * CONFIG.LineHeight)
		local rankAlpha = CONFIG.RankAlpha[index] or 0
		if line.Placed then
			if line.Rank ~= index then
				TweenService:Create(line.Frame, MOVE, { Position = position }):Play()
				TweenService:Create(line.RankAlpha, MOVE, { Value = rankAlpha }):Play()
			end
		else
			line.Placed = true
			line.Frame.Position = position - UDim2.fromOffset(0, 10)
			line.RankAlpha.Value = rankAlpha
			TweenService:Create(line.Frame, MOVE, { Position = position }):Play()
		end
		line.Rank = index
		applyLine(line)
	end
end

local function setText(line)
	local sign = line.Amount > 0 and "+" or "-"
	line.Label.Text = spaced(sign .. math.abs(line.Amount) .. " " .. line.Item, CONFIG.LetterSpacing)
end

local function removeLine(line, pushed)
	local index = table.find(lines, line)
	if index then
		table.remove(lines, index)
	end
	line.Removed = true
	if line.Tween then
		line.Tween:Cancel()
	end
	local out = TweenService:Create(line.Fade, TweenInfo.new(CONFIG.FadeOutTime, Enum.EasingStyle.Sine, Enum.EasingDirection.In), { Value = 0 })
	line.Tween = out
	out.Completed:Once(function()
		line.Frame:Destroy()
	end)
	out:Play()
	if pushed then
		TweenService:Create(line.Frame, TweenInfo.new(CONFIG.FadeOutTime, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
			Position = UDim2.new(0, 0, 0, CONFIG.Top + CONFIG.MaxLines * CONFIG.LineHeight),
		}):Play()
	end
	layout()
end

local function startTimer(line)
	line.Token += 1
	local token = line.Token
	task.delay(CONFIG.ShowTime, function()
		if line.Token == token and not line.Removed then
			removeLine(line)
		end
	end)
end

local function makeLine(item, amount)
	local color = amount > 0 and CONFIG.Added or CONFIG.Removed
	local frame = new("Frame", {
		Name = "Line",
		AnchorPoint = Vector2.new(feedAnchor.Value, 0),
		Size = UDim2.fromOffset(0, CONFIG.LineHeight),
		AutomaticSize = Enum.AutomaticSize.X,
		BackgroundTransparency = 1,
	}, feedColumn)
	new("UIListLayout", {
		FillDirection = Enum.FillDirection.Horizontal,
		HorizontalAlignment = Enum.HorizontalAlignment.Center,
		VerticalAlignment = Enum.VerticalAlignment.Center,
		SortOrder = Enum.SortOrder.LayoutOrder,
		Padding = UDim.new(0, 6),
	}, frame)
	local iconId = CONFIG.Icons[item] or ""
	local icon = new("ImageLabel", {
		Name = "Icon",
		LayoutOrder = 1,
		Size = UDim2.fromOffset(CONFIG.IconSize, CONFIG.IconSize),
		BackgroundTransparency = 1,
		ScaleType = Enum.ScaleType.Fit,
		Image = iconId,
		ImageColor3 = Color3.new(1, 1, 1),
		ImageTransparency = 1,
		Visible = iconId ~= "",
	}, frame)
	local label = new("TextLabel", {
		Name = "Text",
		LayoutOrder = 2,
		Size = UDim2.fromOffset(0, CONFIG.LineHeight),
		AutomaticSize = Enum.AutomaticSize.X,
		BackgroundTransparency = 1,
		FontFace = FONT,
		TextSize = math.floor(CONFIG.TextSize * CONFIG.FontScale + 0.5),
		TextColor3 = color,
		TextTransparency = 1,
		RichText = true,
		Text = "",
	}, frame)
	local shadow = new("UIShadow", {
		Mode = Enum.ApplyShadowMode.Text,
		Color = CONFIG.Shadow,
		Offset = UDim2.fromOffset(0, 2),
		BlurRadius = UDim.new(0, 3),
		Transparency = 1,
	}, label)
	local fade = new("NumberValue", { Value = 0 }, frame)
	local rankAlpha = new("NumberValue", { Value = 1 }, frame)
	local line = {
		Item = item,
		Added = amount > 0,
		Amount = amount,
		Frame = frame,
		Icon = icon,
		Label = label,
		Shadow = shadow,
		Fade = fade,
		RankAlpha = rankAlpha,
		Placed = false,
		Rank = 1,
		Token = 0,
		Removed = false,
	}
	fade.Changed:Connect(function()
		applyLine(line)
	end)
	rankAlpha.Changed:Connect(function()
		applyLine(line)
	end)
	setText(line)
	return line
end

local ItemFeed = {}

function ItemFeed.Add(itemName, amount)
	amount = math.floor(tonumber(amount) or 0)
	if amount == 0 or type(itemName) ~= "string" or itemName == "" then
		return
	end
	local line = makeLine(itemName, amount)
	table.insert(lines, 1, line)
	while #lines > CONFIG.MaxLines do
		local oldest = lines[#lines]
		table.remove(lines, #lines)
		removeLine(oldest, true)
	end
	layout()
	line.Tween = TweenService:Create(line.Fade, TweenInfo.new(CONFIG.FadeInTime, Enum.EasingStyle.Sine, Enum.EasingDirection.Out), { Value = 1 })
	line.Tween:Play()
	startTimer(line)
end

local feedEvent = new("BindableEvent", { Name = "ItemFeedAdd" }, gui)
feedEvent.Event:Connect(ItemFeed.Add)

local LOOK = {
	Yellow = Color3.fromRGB(233, 185, 73),
	Cream = Color3.fromRGB(237, 232, 220),
	Panel = Color3.fromRGB(16, 21, 19),
	FillColor = Color3.fromRGB(78, 140, 134),
	Top = 8,
	FeedGap = 14,
	CornerLength = 10,
	CornerThickness = 2,
	PadTop = 6,
	PadBottom = 7,
	PadSide = 20,
	Line1Height = 24,
	Line2Height = 22,
	StripGap = 4,
	StripWidth = 148,
	StripHeight = 20,
	StripTextSize = 12,
	FillGap = 1,
	RestartBlink = 0.13,
}

local function ts(size)
	return math.floor(size * CONFIG.FontScale + 0.5)
end

local lookGroup = new("Frame", {
	Name = "LookInfo",
	Size = UDim2.fromOffset(200, 37),
	BackgroundTransparency = 1,
	Visible = false,
}, gui)

local brackets = {}
local lookBox = new("Frame", {
	Name = "Box",
	Size = UDim2.fromOffset(200, 37),
	BackgroundColor3 = LOOK.Panel,
	BackgroundTransparency = 1,
	BorderSizePixel = 0,
}, lookGroup)
local lookContent = new("Frame", {
	Name = "Content",
	AnchorPoint = Vector2.new(0.5, 0.5),
	Position = UDim2.fromScale(0.5, 0.5),
	Size = UDim2.fromOffset(200, 37),
	BackgroundTransparency = 1,
}, lookBox)
local contentScale = new("UIScale", {}, lookContent)
local function lookText(size, y, height)
	return new("TextLabel", {
		Position = UDim2.fromOffset(0, y),
		Size = UDim2.new(1, 0, 0, height),
		BackgroundTransparency = 1,
		FontFace = FONT,
		TextSize = ts(size),
		TextColor3 = LOOK.Cream,
		TextXAlignment = Enum.TextXAlignment.Center,
		RichText = true,
		Text = "",
	}, lookContent)
end
local lookLine1 = lookText(20, LOOK.PadTop, LOOK.Line1Height)
local lookLine2 = lookText(18, LOOK.PadTop + LOOK.Line1Height, LOOK.Line2Height)

local function plainWidth(str, size)
	return TextService:GetTextSize(str, ts(size), CONFIG.FontEnum, Vector2.new(4000, 200)).X
end

local corners = {}
for _, spec in ipairs({ { 0, 0 }, { 1, 0 }, { 0, 1 }, { 1, 1 } }) do
	local h = new("Frame", {
		Name = "CornerH",
		BackgroundColor3 = LOOK.Yellow,
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		ZIndex = 3,
	}, lookBox)
	local v = new("Frame", {
		Name = "CornerV",
		BackgroundColor3 = LOOK.Yellow,
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		ZIndex = 3,
	}, lookBox)
	table.insert(brackets, h)
	table.insert(brackets, v)
	table.insert(corners, { X = spec[1], Y = spec[2], H = h, V = v })
end

local lookStrip = new("Frame", {
	Name = "RefiningStrip",
	Size = UDim2.fromOffset(LOOK.StripWidth, LOOK.StripHeight),
	BackgroundColor3 = LOOK.Panel,
	BackgroundTransparency = 0.2,
	BorderSizePixel = 0,
	Visible = false,
}, lookGroup)
local lookTrack = new("Frame", {
	Name = "Track",
	BackgroundTransparency = 1,
}, lookStrip)
local lookFill = new("Frame", {
	Name = "Fill",
	Size = UDim2.fromScale(0, 1),
	BackgroundColor3 = LOOK.FillColor,
	BorderSizePixel = 0,
}, lookTrack)
local stripTextHolder = new("Frame", {
	AnchorPoint = Vector2.new(0.5, 0.5),
	Position = UDim2.fromScale(0.5, 0.5),
	Size = UDim2.fromOffset(LOOK.StripWidth, LOOK.StripHeight),
	BackgroundTransparency = 1,
	ZIndex = 2,
}, lookStrip)
local stripTextScale = new("UIScale", {}, stripTextHolder)
local lookStripText = new("TextLabel", {
	Size = UDim2.fromScale(1, 1),
	BackgroundTransparency = 1,
	FontFace = FONT,
	TextSize = ts(LOOK.StripTextSize),
	TextColor3 = Color3.new(1, 1, 1),
	TextStrokeTransparency = 1,
	Text = "",
	ZIndex = 2,
}, stripTextHolder)

local lookDesign = { W = 200, H = 37 }

local function px(value)
	return math.floor(value + 0.5)
end

local function layoutLook()
	local sc = stageScale.Scale
	local w = 2 * px(lookDesign.W * sc / 2)
	local h = px(lookDesign.H * sc)
	local thick = math.max(1, px(LOOK.CornerThickness * sc))
	local length = math.max(thick + 1, px(LOOK.CornerLength * sc))
	local out = math.floor(thick / 2)
	local stripW = 2 * px(LOOK.StripWidth * sc / 2)
	local stripH = px(LOOK.StripHeight * sc)
	local stripY = h + px(LOOK.StripGap * sc)
	lookGroup.Position = UDim2.fromOffset(px((gui.AbsoluteSize.X - w) / 2), px(LOOK.Top * sc))
	lookGroup.Size = UDim2.fromOffset(w, stripY + stripH)
	lookBox.Size = UDim2.fromOffset(w, h)
	lookContent.Size = UDim2.fromOffset(lookDesign.W, lookDesign.H)
	contentScale.Scale = sc
	for _, c in ipairs(corners) do
		local hx = c.X == 0 and -out or w + out - length
		local vx = c.X == 0 and -out or w + out - thick
		local hy = c.Y == 0 and -out or h + out - thick
		local vy = c.Y == 0 and -out or h + out - length
		c.H.Position = UDim2.fromOffset(hx, hy)
		c.H.Size = UDim2.fromOffset(length, thick)
		c.V.Position = UDim2.fromOffset(vx, vy)
		c.V.Size = UDim2.fromOffset(thick, length)
	end
	lookStrip.Position = UDim2.fromOffset((w - stripW) / 2, stripY)
	lookStrip.Size = UDim2.fromOffset(stripW, stripH)
	stripTextScale.Scale = sc
	local gap = math.max(1, px(LOOK.FillGap * sc))
	lookTrack.Position = UDim2.fromOffset(gap, gap)
	lookTrack.Size = UDim2.fromOffset(stripW - gap * 2, stripH - gap * 2)
end
stageScale:GetPropertyChangedSignal("Scale"):Connect(layoutLook)
gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(layoutLook)
layoutLook()

local function sizeLookBox(line1Plain)
	local width = plainWidth(line1Plain, 20)
	if lookLine2.Visible then
		width = math.max(width, plainWidth(lookLine2.Text, 18))
	end
	lookDesign.W = 2 * math.floor((width + LOOK.PadSide * 2) / 2 + 0.5)
	lookDesign.H = LOOK.PadTop + LOOK.Line1Height + (lookLine2.Visible and LOOK.Line2Height or 0) + LOOK.PadBottom
	layoutLook()
end

local stripAlpha = new("NumberValue", { Value = 0 }, lookStrip)
local lookAlpha = new("NumberValue", { Value = 0 }, lookGroup)
local function applyLookAlpha()
	local g = lookAlpha.Value
	local a = stripAlpha.Value * g
	lookBox.BackgroundTransparency = 1 - 0.72 * g
	for _, bar in ipairs(brackets) do
		bar.BackgroundTransparency = 1 - g
	end
	lookLine1.TextTransparency = 1 - g
	lookLine2.TextTransparency = 1 - g
	lookStrip.BackgroundTransparency = 1 - 0.8 * a
	lookFill.BackgroundTransparency = 1 - a
	lookStripText.TextTransparency = 1 - a
end
stripAlpha.Changed:Connect(applyLookAlpha)
lookAlpha.Changed:Connect(applyLookAlpha)
applyLookAlpha()

local lookState = { Shown = false, Data = nil, SetAt = 0, Strip = false, BlinkUntil = 0, Blinking = false }
local lookTween, stripTween = nil, nil
local SLIDE = TweenInfo.new(0.25, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)

local function placeFeed()
	if lookState.Shown then
		local boxWidth = lookBox.AbsoluteSize.X / math.max(stageScale.Scale, 0.01)
		TweenService:Create(feedColumn, SLIDE, { Position = UDim2.new(0.5, boxWidth / 2 + LOOK.FeedGap, 0, 0) }):Play()
		TweenService:Create(feedAnchor, SLIDE, { Value = 0 }):Play()
	else
		TweenService:Create(feedColumn, SLIDE, { Position = UDim2.new(0.5, 0, 0, 0) }):Play()
		TweenService:Create(feedAnchor, SLIDE, { Value = 0.5 }):Play()
	end
end
lookBox:GetPropertyChangedSignal("AbsoluteSize"):Connect(function()
	if lookState.Shown then
		placeFeed()
	end
end)

local function setStrip(on, instant)
	if instant then
		if stripTween then
			stripTween:Cancel()
			stripTween = nil
		end
		lookState.Strip = on
		stripAlpha.Value = on and 1 or 0
		lookStrip.Visible = on and not lookState.Blinking
		return
	end
	if lookState.Strip == on then
		return
	end
	lookState.Strip = on
	if stripTween then
		stripTween:Cancel()
	end
	if on and not lookState.Blinking then
		lookStrip.Visible = true
	end
	local t = TweenService:Create(stripAlpha, TweenInfo.new(0.15, Enum.EasingStyle.Sine, Enum.EasingDirection.Out), { Value = on and 1 or 0 })
	stripTween = t
	t.Completed:Once(function(state)
		if state == Enum.PlaybackState.Completed and stripTween == t and not lookState.Strip then
			lookStrip.Visible = false
		end
	end)
	t:Play()
end

local function formatTime(seconds)
	seconds = math.max(0, math.floor(seconds))
	return string.format("%d:%02d", math.floor(seconds / 60), seconds % 60)
end

local function lookTimeLeft(data, at)
	return (tonumber(data.RefineTimeLeft) or 0) - (os.clock() - at)
end

local function startBlink()
	lookState.BlinkUntil = os.clock() + LOOK.RestartBlink
	lookState.Blinking = true
	lookStrip.Visible = false
end

local function applyLook(data)
	local old = lookState.Data
	local fresh = not lookState.Shown or not old or old.Name ~= data.Name
	if lookState.Shown and lookState.Strip and old and old.IsRefining and old.Name == data.Name and data.IsRefining == true and old ~= data then
		if (tonumber(data.RefineTimeLeft) or 0) > lookTimeLeft(old, lookState.SetAt) + 0.5 then
			startBlink()
		end
	end
	lookState.Data = data
	lookState.SetAt = os.clock()
	local health = math.floor((tonumber(data.Health) or 0) + 0.5)
	local maxHealth = math.floor((tonumber(data.MaxHealth) or 0) + 0.5)
	local name = tostring(data.Name or "")
	lookLine1.Text = '<font color="#E9B949">' .. name .. ':</font> ' .. health .. "/" .. maxHealth
	local fuel = tonumber(data.Fuel)
	if fuel ~= nil then
		lookLine2.Visible = true
		if fuel > 0 then
			lookLine2.Text = "Fuel: " .. math.floor(fuel + 0.5)
		else
			lookLine2.Text = "No Fuel"
		end
	else
		lookLine2.Visible = false
	end
	sizeLookBox(name .. ": " .. health .. "/" .. maxHealth)
	setStrip(data.IsRefining == true and (data.RefineTotalTime or 0) > 0, fresh)
end

local function ShowLookInfo(data)
	if type(data) ~= "table" then
		return
	end
	applyLook(data)
	if lookState.Shown then
		return
	end
	lookState.Shown = true
	if lookTween then
		lookTween:Cancel()
	end
	lookGroup.Visible = true
	lookTween = TweenService:Create(lookAlpha, TweenInfo.new(0.08, Enum.EasingStyle.Sine, Enum.EasingDirection.Out), { Value = 1 })
	lookTween:Play()
	task.defer(placeFeed)
end

local function UpdateLookInfo(data)
	if type(data) == "table" and lookState.Shown then
		applyLook(data)
	end
end

local function HideLookInfo()
	if not lookState.Shown then
		return
	end
	lookState.Shown = false
	if lookTween then
		lookTween:Cancel()
	end
	local t = TweenService:Create(lookAlpha, TweenInfo.new(0.11, Enum.EasingStyle.Sine, Enum.EasingDirection.In), { Value = 0 })
	lookTween = t
	t.Completed:Once(function(state)
		if state == Enum.PlaybackState.Completed and lookTween == t and not lookState.Shown then
			lookGroup.Visible = false
		end
	end)
	t:Play()
	placeFeed()
end

RunService.RenderStepped:Connect(function()
	local data = lookState.Data
	if not (lookState.Shown and data and data.IsRefining) then
		return
	end
	local now = os.clock()
	if lookState.Blinking then
		if now < lookState.BlinkUntil then
			return
		end
		lookState.Blinking = false
		lookStrip.Visible = lookState.Strip
	end
	local total = math.max(tonumber(data.RefineTotalTime) or 1, 0.01)
	local left = lookTimeLeft(data, lookState.SetAt)
	if data.TestLoop and left <= 0 then
		data.RefineTimeLeft = total
		lookState.SetAt = now + LOOK.RestartBlink
		startBlink()
		left = 0
	end
	left = math.clamp(left, 0, total)
	lookFill.Size = UDim2.fromScale(1 - left / total, 1)
	lookStripText.Text = "Refining... (" .. formatTime(left) .. ")"
end)

local LOOK_TARGETS = {
	["Refining Forge"] = { Health = 2500, MaxHealth = 2500, Fuel = 14, IsRefining = true, RefineTotalTime = 12, TestLoop = true },
	["Small Storage"] = { Health = 1500, MaxHealth = 1500 },
	["Large Storage"] = { Health = 2500, MaxHealth = 2500 },
	["Campfire"] = { Health = 500, MaxHealth = 500, Fuel = 0 },
	["Rock"] = { Health = 1500, MaxHealth = 1500, Own = false },
}
local LOOK_RANGE = 14

local OUTLINE = {
	Own = Color3.fromRGB(127, 211, 107),
	Other = Color3.fromRGB(233, 185, 73),
	FadeInTime = 0.2,
	HoldTime = 0.8,
	DimTo = 0.3,
	DimTime = 0.6,
	FadeOutTime = 0.15,
	GlowPoints = { 1, 2 },
	GlowTransparency = { 0.35, 0.7 },
	MaxGlowParts = 80,
}

local function outlineHighlight(name)
	return new("Highlight", {
		Name = name,
		FillTransparency = 1,
		OutlineTransparency = 1,
		OutlineColor = OUTLINE.Other,
		DepthMode = Enum.HighlightDepthMode.Occluded,
		Adornee = nil,
	}, workspace)
end

local lookOutline = outlineHighlight("HorizonLookOutline")
local glowLayers = {}
for index = 1, #OUTLINE.GlowPoints do
	glowLayers[index] = { Highlight = outlineHighlight("HorizonLookGlow" .. index), Shell = nil, Entries = {}, Offset = 0 }
end
local outlinePower = new("NumberValue", { Value = 0 })
local outlineBright = new("NumberValue", { Value = 1 })
local outlineTarget = nil

local function applyOutline()
	local power = outlinePower.Value
	local bright = outlineBright.Value
	lookOutline.OutlineTransparency = 1 - power * (1 - OUTLINE.DimTo + OUTLINE.DimTo * bright)
	for index, layer in ipairs(glowLayers) do
		layer.Highlight.OutlineTransparency = 1 - power * bright * (1 - OUTLINE.GlowTransparency[index])
	end
end
outlinePower.Changed:Connect(applyOutline)
outlineBright.Changed:Connect(applyOutline)

local function clearShells()
	for _, layer in ipairs(glowLayers) do
		layer.Highlight.Adornee = nil
		if layer.Shell then
			layer.Shell:Destroy()
		end
		layer.Shell = nil
		layer.Entries = {}
		layer.Offset = 0
	end
end

local function targetParts(target)
	local parts = {}
	if target:IsA("BasePart") then
		table.insert(parts, target)
	end
	for _, item in ipairs(target:GetDescendants()) do
		if item:IsA("BasePart") and item.Transparency < 1 then
			table.insert(parts, item)
		end
	end
	return parts
end

local function buildShells(target)
	clearShells()
	local parts = targetParts(target)
	if #parts == 0 or #parts > OUTLINE.MaxGlowParts then
		return
	end
	for _, layer in ipairs(glowLayers) do
		local shell = Instance.new("Model")
		shell.Name = "HorizonGlowShell"
		for _, part in ipairs(parts) do
			local archivable = part.Archivable
			part.Archivable = true
			local copy = part:Clone()
			part.Archivable = archivable
			if copy then
				local meshes = {}
				for _, child in ipairs(copy:GetChildren()) do
					if child:IsA("SpecialMesh") and child.MeshType == Enum.MeshType.FileMesh then
						table.insert(meshes, { Mesh = child, Scale = child.Scale })
					elseif not child:IsA("DataModelMesh") then
						child:Destroy()
					end
				end
				copy.Anchored = true
				copy.CanCollide = false
				copy.CanQuery = false
				copy.CanTouch = false
				copy.CastShadow = false
				copy.Transparency = 0.99
				copy.Parent = shell
				table.insert(layer.Entries, { Copy = copy, Source = part, Size = part.Size, Meshes = meshes })
			end
		end
		shell.Parent = workspace
		layer.Shell = shell
		layer.Highlight.Adornee = shell
	end
end

local function studsPerPoint(target)
	local camera = workspace.CurrentCamera
	if not camera or camera.ViewportSize.Y < 1 then
		return 0
	end
	local position = target:IsA("BasePart") and target.Position or target:GetPivot().Position
	local distance = (camera.CFrame.Position - position).Magnitude
	return 2 * distance * math.tan(math.rad(camera.FieldOfView) / 2) / camera.ViewportSize.Y
end

local function sizeShells(force)
	if not outlineTarget or not outlineTarget.Parent then
		return
	end
	local unit = studsPerPoint(outlineTarget)
	for index, layer in ipairs(glowLayers) do
		local offset = OUTLINE.GlowPoints[index] * unit
		if force or layer.Offset <= 0 or math.abs(offset - layer.Offset) > layer.Offset * 0.1 then
			layer.Offset = offset
			for _, entry in ipairs(layer.Entries) do
				local size = entry.Size + Vector3.one * offset * 2
				entry.Copy.Size = size
				entry.Copy.CFrame = entry.Source.CFrame
				for _, mesh in ipairs(entry.Meshes) do
					mesh.Mesh.Scale = mesh.Scale * size / entry.Size
				end
			end
		end
	end
end

RunService.RenderStepped:Connect(function()
	if outlineTarget and outlinePower.Value > 0 and outlineBright.Value > 0 then
		sizeShells(false)
	end
end)

gui.Destroying:Connect(function()
	clearShells()
	lookOutline:Destroy()
	for _, layer in ipairs(glowLayers) do
		layer.Highlight:Destroy()
	end
end)

local outlineToken = 0
local outlineTweens = {}

local function stopOutline()
	outlineToken += 1
	for _, t in ipairs(outlineTweens) do
		t:Cancel()
	end
	table.clear(outlineTweens)
	return outlineToken
end

local function playOutline(value, time, direction, goal)
	local t = TweenService:Create(value, TweenInfo.new(time, Enum.EasingStyle.Sine, direction), { Value = goal })
	table.insert(outlineTweens, t)
	t:Play()
	return t
end

local function GetLookTargetModel(target)
	return target
end

local function IsOwnTarget(target)
	local own = target:GetAttribute("IsOwn")
	if own ~= nil then
		return own == true
	end
	local base = LOOK_TARGETS[target.Name]
	return not (base and base.Own == false)
end

local function ClearLookOutline()
	local token = stopOutline()
	if not outlineTarget then
		return
	end
	local t = playOutline(outlinePower, OUTLINE.FadeOutTime, Enum.EasingDirection.Out, 0)
	t.Completed:Once(function(state)
		if state == Enum.PlaybackState.Completed and outlineToken == token then
			outlineTarget = nil
			lookOutline.Adornee = nil
			clearShells()
		end
	end)
end

local function SetLookOutline(model, isOwn)
	if not model then
		ClearLookOutline()
		return
	end
	local token = stopOutline()
	local color = isOwn and OUTLINE.Own or OUTLINE.Other
	outlineTarget = model
	outlinePower.Value = 0
	outlineBright.Value = 1
	lookOutline.Adornee = model
	lookOutline.OutlineColor = color
	buildShells(model)
	for _, layer in ipairs(glowLayers) do
		layer.Highlight.OutlineColor = color
	end
	sizeShells(true)
	applyOutline()
	playOutline(outlinePower, OUTLINE.FadeInTime, Enum.EasingDirection.Out, 1)
	task.delay(OUTLINE.FadeInTime + OUTLINE.HoldTime, function()
		if outlineToken ~= token then
			return
		end
		playOutline(outlineBright, OUTLINE.DimTime, Enum.EasingDirection.InOut, 0)
	end)
end

local crosshairGui = new("ScreenGui", {
	Name = "HorizonCrosshair",
	ResetOnSpawn = false,
	IgnoreGuiInset = true,
	ScreenInsets = Enum.ScreenInsets.None,
	DisplayOrder = 14,
}, playerGui)
local dot = new("Frame", {
	Name = "Dot",
	AnchorPoint = Vector2.new(0.5, 0.5),
	Position = UDim2.fromScale(0.5, 0.5),
	Size = UDim2.fromOffset(5, 5),
	BackgroundColor3 = Color3.new(1, 1, 1),
	BackgroundTransparency = 0.1,
	BorderSizePixel = 0,
}, crosshairGui)
new("UICorner", { CornerRadius = UDim.new(1, 0) }, dot)
new("UIStroke", { Color = Color3.new(0, 0, 0), Thickness = 1, Transparency = 0.5 }, dot)
gui.Destroying:Connect(function()
	crosshairGui:Destroy()
end)

local function findLookTarget()
	local camera = workspace.CurrentCamera
	if not camera then
		return nil
	end
	local ray = camera:ViewportPointToRay(camera.ViewportSize.X / 2, camera.ViewportSize.Y / 2)
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = { player.Character }
	local result = workspace:Raycast(ray.Origin, ray.Direction * LOOK_RANGE, params)
	local current = result and result.Instance
	while current and current ~= workspace do
		if LOOK_TARGETS[current.Name] then
			return current
		end
		current = current.Parent
	end
	return nil
end

local function lookData(target)
	local base = LOOK_TARGETS[target.Name]
	local function attr(name, default)
		local value = target:GetAttribute(name)
		if value == nil then
			return default
		end
		return value
	end
	return {
		Name = target.Name,
		Health = attr("Health", base.Health),
		MaxHealth = attr("MaxHealth", base.MaxHealth),
		Fuel = attr("Fuel", base.Fuel),
		IsRefining = attr("IsRefining", base.IsRefining == true),
		RefineTimeLeft = attr("RefineTimeLeft", base.RefineTotalTime or 0),
		RefineTotalTime = attr("RefineTotalTime", base.RefineTotalTime or 0),
		TestLoop = target:GetAttribute("IsRefining") == nil and base.TestLoop == true,
	}
end

local LOOK_DELAY = 0
local lookTarget = nil
local lookCandidate = nil
local lookCandidateAt = 0
local lookCheckAt = 0
RunService.RenderStepped:Connect(function()
	local now = os.clock()
	if now < lookCheckAt then
		return
	end
	lookCheckAt = now
	local target = findLookTarget()
	if target and target ~= lookTarget then
		if target ~= lookCandidate then
			lookCandidate = target
			lookCandidateAt = now
		end
		if now - lookCandidateAt < LOOK_DELAY then
			return
		end
	else
		lookCandidate = nil
	end
	if target ~= lookTarget then
		lookTarget = target
		if target then
			ShowLookInfo(lookData(target))
			SetLookOutline(GetLookTargetModel(target), IsOwnTarget(target))
		else
			HideLookInfo()
			ClearLookOutline()
		end
	elseif target then
		local data = lookData(target)
		local old = lookState.Data
		if not old or old.Health ~= data.Health or old.MaxHealth ~= data.MaxHealth or old.Fuel ~= data.Fuel or old.IsRefining ~= data.IsRefining or old.RefineTotalTime ~= data.RefineTotalTime then
			UpdateLookInfo(data)
		end
	end
end)

for name, fn in pairs({ ShowLookInfo = ShowLookInfo, UpdateLookInfo = UpdateLookInfo, HideLookInfo = HideLookInfo }) do
	new("BindableEvent", { Name = name }, gui).Event:Connect(fn)
end

if SHOW_LOOK_TEST then
	local panel = new("Frame", {
		Name = "LookTestButtons",
		AnchorPoint = Vector2.new(0, 0.5),
		Position = UDim2.new(0, 94, 0.5, 0),
		Size = UDim2.fromOffset(110, 174),
		BackgroundTransparency = 1,
	}, stage)
	new("UIListLayout", { SortOrder = Enum.SortOrder.LayoutOrder, Padding = UDim.new(0, 6) }, panel)
	local tests = {
		{ "Refining", { Name = "Refining Forge", Health = 2500, MaxHealth = 2500, Fuel = 14, IsRefining = true, RefineTimeLeft = 12, RefineTotalTime = 12, TestLoop = true } },
		{ "Lit", { Name = "Refining Forge", Health = 2500, MaxHealth = 2500, Fuel = 14, IsRefining = false } },
		{ "No Fuel", { Name = "Refining Forge", Health = 1800, MaxHealth = 2500, Fuel = 0, IsRefining = false } },
		{ "Chest", { Name = "Small Storage", Health = 1500, MaxHealth = 1500, IsRefining = false } },
		{ "Hide", nil },
	}
	for order, test in ipairs(tests) do
		local button = new("TextButton", {
			Name = test[1],
			LayoutOrder = order,
			Size = UDim2.fromOffset(110, 30),
			BackgroundColor3 = LOOK.Panel,
			BackgroundTransparency = 0.4,
			AutoButtonColor = false,
			FontFace = FONT,
			TextSize = 20,
			TextColor3 = LOOK.Cream,
			Text = test[1],
		}, panel)
		new("UICorner", { CornerRadius = UDim.new(0, 8) }, button)
		button.Activated:Connect(function()
			if test[2] then
				local data = table.clone(test[2])
				if lookState.Shown then
					UpdateLookInfo(data)
				else
					ShowLookInfo(data)
				end
			else
				HideLookInfo()
			end
		end)
	end
end

if SHOW_TEST_BUTTONS then
	local testButtons = new("Frame", {
		Name = "TestButtons",
		AnchorPoint = Vector2.new(0, 0.5),
		Position = UDim2.new(0, 12, 0.5, 0),
		Size = UDim2.fromOffset(74, 66),
		BackgroundTransparency = 1,
	}, stage)
	new("UIListLayout", {
		FillDirection = Enum.FillDirection.Vertical,
		SortOrder = Enum.SortOrder.LayoutOrder,
		Padding = UDim.new(0, 6),
	}, testButtons)
	for order, entry in ipairs({ { "+ Item", 1 }, { "- Item", -1 } }) do
		local button = new("TextButton", {
			Name = entry[2] > 0 and "AddItem" or "RemoveItem",
			LayoutOrder = order,
			Size = UDim2.fromOffset(74, 30),
			BackgroundColor3 = Color3.fromRGB(16, 21, 19),
			BackgroundTransparency = 0.4,
			AutoButtonColor = false,
			FontFace = FONT,
			TextSize = 20,
			TextColor3 = entry[2] > 0 and CONFIG.Added or CONFIG.Removed,
			Text = entry[1],
		}, testButtons)
		new("UICorner", { CornerRadius = UDim.new(0, 8) }, button)
		button.Activated:Connect(function()
			ItemFeed.Add(TEST_ITEMS[math.random(1, #TEST_ITEMS)], math.random(1, 6) * entry[2])
		end)
	end
end
