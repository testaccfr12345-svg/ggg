local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local TextService = game:GetService("TextService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local SHOW_LOOK_TEST = false

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")

local existing = playerGui:FindFirstChild("HorizonLookInfo")
if existing then
	existing:Destroy()
end

local CONFIG = {
	FontEnum = Enum.Font.PatrickHand,
	FontScale = 1.354,
	DesignWidth = 896,
	DesignHeight = 414,
}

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

local gui = new("ScreenGui", {
	Name = "HorizonLookInfo",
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

local LOOK = {
	Yellow = Color3.fromRGB(233, 185, 73),
	Cream = Color3.fromRGB(237, 232, 220),
	Panel = Color3.fromRGB(16, 21, 19),
	FillColor = Color3.fromRGB(78, 140, 134),
	Top = 8,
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

local LOOT = {
	ITEMS = require(ReplicatedStorage:WaitForChild("Inventory"):WaitForChild("Items")).ITEMS,
	Tile = (game:GetService("UserInputService").TouchEnabled and not game:GetService("UserInputService").KeyboardEnabled) and 30 or 26,
	Gap = 3,
	Cols = 6,
	Rows = 2,
	Low = Color3.fromRGB(196, 85, 63),
	tiles = {},
	W = 0,
	H = 0,
}
LOOT.grid = new("CanvasGroup", {
	Name = "Loot",
	AnchorPoint = Vector2.new(0.5, 0),
	BackgroundTransparency = 1,
	GroupTransparency = 1,
	Visible = false,
}, lookContent)
function LOOT.tile(i)
	if LOOT.tiles[i] then
		return LOOT.tiles[i]
	end
	local s = LOOT.Tile
	local f = new("Frame", { Size = UDim2.fromOffset(s, s), BackgroundColor3 = LOOK.Cream, BackgroundTransparency = 0.88, BorderSizePixel = 0 }, LOOT.grid)
	new("UICorner", { CornerRadius = UDim.new(0, 4) }, f)
	local t = {
		F = f,
		Icon = new("ImageLabel", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(s - 6, s - 6), BackgroundTransparency = 1, ScaleType = Enum.ScaleType.Fit }, f),
		Glyph = new("TextLabel", { Position = UDim2.fromOffset(2, 2), Size = UDim2.new(1, -4, 1, -4), BackgroundTransparency = 1, FontFace = FONT, TextScaled = true, TextWrapped = true, TextColor3 = LOOK.Cream, Text = "" }, f),
		Count = new("TextLabel", { AnchorPoint = Vector2.new(1, 1), Size = UDim2.new(1, -4, 0, math.floor(s * 0.42)), BackgroundTransparency = 1, FontFace = FONT, TextScaled = true, TextXAlignment = Enum.TextXAlignment.Right, TextColor3 = LOOK.Cream, TextStrokeTransparency = 0.35, Text = "", ZIndex = 3 }, f),
		Track = new("Frame", { Position = UDim2.new(0, 3, 1, -4), Size = UDim2.new(1, -6, 0, 2), BackgroundColor3 = Color3.new(0, 0, 0), BackgroundTransparency = 0.45, BorderSizePixel = 0, ZIndex = 3 }, f),
	}
	new("UITextSizeConstraint", { MaxTextSize = ts(9) }, t.Glyph)
	new("UITextSizeConstraint", { MaxTextSize = ts(9) }, t.Count)
	t.Fill = new("Frame", { Size = UDim2.fromScale(1, 1), BorderSizePixel = 0, ZIndex = 3 }, t.Track)
	LOOT.tiles[i] = t
	return t
end
function LOOT.set(json)
	local ok, list = pcall(function()
		return game:GetService("HttpService"):JSONDecode(json)
	end)
	local shown, stacks = {}, {}
	for _, e in ipairs(ok and type(list) == "table" and list or {}) do
		local item = type(e) == "table" and LOOT.ITEMS[e.id]
		if item then
			local n = math.max(1, math.floor(tonumber(e.n) or 1))
			local single = item.Tool or item.Durability or item.Wear
			if not single and stacks[e.id] then
				stacks[e.id].n += n
			else
				local s = { n = n, d = tonumber(e.d), item = item, single = single }
				table.insert(shown, s)
				if not single then
					stacks[e.id] = s
				end
			end
		end
	end
	local max = LOOT.Cols * LOOT.Rows
	local more = #shown > max and #shown - (max - 1) or 0
	local count = math.min(#shown, max)
	local step = LOOT.Tile + LOOT.Gap
	for i = 1, math.max(count, #LOOT.tiles) do
		local t = i <= count and LOOT.tile(i) or LOOT.tiles[i]
		t.F.Visible = i <= count
		if i <= count then
			local s = shown[i]
			local extra = more > 0 and i == count
			local image = not extra and s.item.Image or ""
			t.F.Position = UDim2.fromOffset(((i - 1) % LOOT.Cols) * step, math.floor((i - 1) / LOOT.Cols) * step)
			t.Icon.Image = image
			t.Icon.Visible = image ~= ""
			t.Glyph.Text = extra and ("+" .. more) or (image == "" and (s.item.Glyph or s.item.Name) or "")
			local dmax = not extra and s.item.Durability or nil
			local f = dmax and math.clamp((s.d or dmax) / dmax, 0, 1) or nil
			t.Track.Visible = f ~= nil
			if f then
				t.Fill.Size = UDim2.fromScale(f, 1)
				t.Fill.BackgroundColor3 = f <= 0.1 and LOOT.Low or f <= 0.3 and LOOK.Yellow or LOOK.Cream
			end
			t.Count.Text = (not extra and not s.single) and (s.n .. "x") or ""
			t.Count.Position = UDim2.new(1, -2, 1, f and -5 or -1)
		end
	end
	local cols = math.min(count, LOOT.Cols)
	local rows = math.ceil(count / LOOT.Cols)
	LOOT.W = math.max(0, cols * step - LOOT.Gap)
	LOOT.H = math.max(0, rows * step - LOOT.Gap)
	LOOT.grid.Size = UDim2.fromOffset(LOOT.W, LOOT.H)
	LOOT.grid.Position = UDim2.new(0.5, 0, 0, LOOK.PadTop + LOOK.Line1Height + 2)
end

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
	if LOOT.grid.Visible then
		width = math.max(width, LOOT.W)
	end
	if lookLine2.Visible then
		width = math.max(width, plainWidth(lookLine2.Text, 18))
	end
	lookDesign.W = 2 * math.floor((width + LOOK.PadSide * 2) / 2 + 0.5)
	lookDesign.H = LOOK.PadTop + LOOK.Line1Height + (lookLine2.Visible and LOOK.Line2Height or 0) + (LOOT.grid.Visible and LOOT.H + 6 or 0) + LOOK.PadBottom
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
	LOOT.grid.GroupTransparency = 1 - g
	lookStrip.BackgroundTransparency = 1 - 0.8 * a
	lookFill.BackgroundTransparency = 1 - a
	lookStripText.TextTransparency = 1 - a
end
stripAlpha.Changed:Connect(applyLookAlpha)
lookAlpha.Changed:Connect(applyLookAlpha)
applyLookAlpha()

local lookState = { Shown = false, Data = nil, SetAt = 0, Strip = false, BlinkUntil = 0, Blinking = false }
function lookState.mark()
	gui:SetAttribute("LookBottom", lookState.Shown and (LOOK.Top + lookDesign.H + (lookState.Strip and LOOK.StripGap + 20 or 0)) or nil)
end
local lookTween, stripTween = nil, nil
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

function LOOT.title(data)
	local name = '<font color="#E9B949">' .. tostring(data.Name)
	if type(data.Expires) ~= "number" then
		return name .. "</font>"
	end
	return name .. ":</font> " .. formatTime(data.Expires - workspace:GetServerTimeNow())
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
	LOOT.grid.Visible = data.Loot ~= nil
	if data.Loot then
		lookLine1.Text = LOOT.title(data)
		lookLine2.Visible = false
		LOOT.set(data.Loot)
		sizeLookBox(tostring(data.Name) .. (type(data.Expires) == "number" and ": 0:00" or ""))
		setStrip(false, fresh)
		return
	end
	if data.Crop then
		local ripe = data.Stage >= data.Stages
		lookLine1.Text = '<font color="#E9B949">' .. tostring(data.Name) .. ":</font> " .. data.Grow .. "%"
		lookLine2.Visible = true
		lookLine2.Text = ripe and "Ready to harvest" or data.Dry and "Needs water" or "Growing"
		sizeLookBox(tostring(data.Name) .. ": " .. data.Grow .. "%")
		setStrip(false, fresh)
		return
	end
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
		lookState.mark()
		return
	end
	lookState.Shown = true
	lookState.mark()
	if lookTween then
		lookTween:Cancel()
	end
	lookGroup.Visible = true
	lookTween = TweenService:Create(lookAlpha, TweenInfo.new(0.08, Enum.EasingStyle.Sine, Enum.EasingDirection.Out), { Value = 1 })
	lookTween:Play()
end

local function UpdateLookInfo(data)
	if type(data) == "table" and lookState.Shown then
		applyLook(data)
		lookState.mark()
	end
end

local function HideLookInfo()
	if not lookState.Shown then
		return
	end
	lookState.Shown = false
	lookState.mark()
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
end

RunService.RenderStepped:Connect(function()
	local data = lookState.Data
	if lookState.Shown and data and data.Loot and data.Expires then
		lookLine1.Text = LOOT.title(data)
	end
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
local BuildCosts = require(ReplicatedStorage:WaitForChild("Building"):WaitForChild("Costs"))
local DeployShared = require(ReplicatedStorage:WaitForChild("Deployables"):WaitForChild("Shared"))
local FarmShared = require(ReplicatedStorage:WaitForChild("Farming"):WaitForChild("Shared"))
local HIT_RESET = 5
local hitsSeen = setmetatable({}, { __mode = "k" })

local function gameTarget(object)
	if not object:IsA("Model") then
		return nil
	end
	if object:GetAttribute("Crop") and object:GetAttribute("Stage") then
		return "crop"
	end
	if type(object:GetAttribute("Loot")) == "string" then
		return "loot"
	end
	if type(object:GetAttribute("Piece")) == "string" then
		return "piece"
	end
	local kind = object:GetAttribute("Deployable")
	if type(kind) == "string" and DeployShared.Defs[kind] then
		return "deploy"
	end
	return nil
end

local function gameLookData(target, kind)
	if kind == "crop" then
		local d = FarmShared.CROPS[target:GetAttribute("Crop")]
		return { Name = d and d.name or "Plant", Crop = true, Stage = tonumber(target:GetAttribute("Stage")) or 1, Stages = d and #d.stages or 1, Grow = tonumber(target:GetAttribute("Grow")) or 0, Dry = target:GetAttribute("Dry") == true, Health = 0, MaxHealth = 0, IsRefining = false, RefineTimeLeft = 0, RefineTotalTime = 0 }
	end
	if kind == "loot" then
		return { Name = target:GetAttribute("LootName") or "Loot Bag", Loot = target:GetAttribute("Loot"), Expires = target:GetAttribute("Expires"), Health = 0, MaxHealth = 0, IsRefining = false, RefineTimeLeft = 0, RefineTotalTime = 0 }
	end
	if kind == "piece" then
		local name, stone, structure = BuildCosts.uiName(target:GetAttribute("Piece"))
		name = tostring(name or "Building")
		if structure then
			name = (stone and "Stone " or "Wooden ") .. (name:gsub("^Wooden ", ""))
		end
		local maxHealth = tonumber(target:GetAttribute("MaxHealth")) or 250
		return { Name = name, Health = tonumber(target:GetAttribute("Health")) or maxHealth, MaxHealth = maxHealth, IsRefining = false, RefineTimeLeft = 0, RefineTotalTime = 0 }
	end
	local d = DeployShared.Defs[target:GetAttribute("Deployable")]
	local maxHealth = BuildCosts.MAX_HEALTH[d.mat] or 250
	local hits = tonumber(target:GetAttribute("Hits")) or 0
	local hitAt = target:GetAttribute("HitAt")
	local seen = hitsSeen[target]
	if not seen then
		seen = { hitAt = hitAt, at = -math.huge }
		hitsSeen[target] = seen
	elseif seen.hitAt ~= hitAt then
		seen.hitAt, seen.at = hitAt, os.clock()
	end
	if os.clock() - seen.at >= HIT_RESET then
		hits = 0
	end
	local health = maxHealth * math.max(0, 1 - hits / math.max(1, tonumber(d.hits) or 1))
	return { Name = d.name, Health = health, MaxHealth = maxHealth, IsRefining = false, RefineTimeLeft = 0, RefineTotalTime = 0 }
end

local OUTLINE = {
	Own = Color3.fromRGB(127, 211, 107),
	Other = Color3.fromRGB(233, 185, 73),
	FadeInTime = 0.2,
	HoldTime = 1.3,
	DimTo = 0.4,
	DimTime = 2,
	FadeOutTime = 0.15,
	GlowPoints = { 1, 2 },
	GlowTransparency = { 0.35, 0.7 },
	MaxGlowParts = 80,
	Piece = Color3.fromRGB(86, 176, 255),
	Furniture = Color3.fromRGB(255, 255, 255),
}
function OUTLINE.pick(model, isOwn)
	local tool = player.Character and player.Character:FindFirstChildOfClass("Tool")
	local kind = tool and tool.Name == "Hammer" and model and gameTarget(model)
	if kind and kind ~= "loot" and kind ~= "crop" then
		return kind == "piece" and OUTLINE.Piece or OUTLINE.Furniture
	end
	return isOwn and OUTLINE.Own or OUTLINE.Other
end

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
	local shell = new("Model", { Name = "HorizonGlowShell" }, workspace)
	glowLayers[index] = { Highlight = outlineHighlight("HorizonLookGlow" .. index), Shell = shell, Entries = {}, Offset = 0 }
	glowLayers[index].Highlight.Adornee = shell
end
local outlinePower = new("NumberValue", { Value = 0 })
local outlineBright = new("NumberValue", { Value = 1 })
local outlineTarget = nil
function OUTLINE.enable(on)
	lookOutline.Enabled = on
	for _, layer in ipairs(glowLayers) do
		layer.Highlight.Enabled = on
	end
end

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
		layer.Shell:ClearAllChildren()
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
		local shell = layer.Shell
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
		else
			for _, entry in ipairs(layer.Entries) do
				if entry.Copy.CFrame ~= entry.Source.CFrame then
					entry.Copy.CFrame = entry.Source.CFrame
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
		layer.Shell:Destroy()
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
	if gameTarget(target) == "crop" then
		local plot = target.Parent and target.Parent.Parent
		return plot ~= nil and plot:GetAttribute("Owner") == player.UserId
	end
	if gameTarget(target) then
		return target:GetAttribute("Owner") == player.UserId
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
			OUTLINE.enable(false)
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
	local color = OUTLINE.pick(model, isOwn)
	outlineTarget = model
	outlinePower.Value = 0
	outlineBright.Value = 1
	if lookOutline.Adornee ~= model then
		lookOutline.Adornee = model
	end
	lookOutline.OutlineColor = color
	buildShells(model)
	OUTLINE.enable(true)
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
local CROSS_SHEET = "rbxassetid://123785513666688"
local CROSS_YELLOW = Color3.fromRGB(233, 185, 73)
local MOBILE = (function()
	local UIS = game:GetService("UserInputService")
	local ok, pref = pcall(function()
		return UIS.PreferredInput
	end)
	if ok and pref then
		return pref == Enum.PreferredInput.Touch
	end
	return UIS.TouchEnabled and not UIS.KeyboardEnabled
end)()
local dot
if MOBILE then
	dot = new("ImageLabel", {
		Name = "Dot",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromOffset(8, 8),
		BackgroundTransparency = 1,
		Image = CROSS_SHEET,
		ImageRectSize = Vector2.new(128, 128),
		ImageRectOffset = Vector2.new(0, 0),
	}, crosshairGui)
else
	dot = new("Frame", {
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
end
local penRing = new("ImageLabel", {
	Name = "PromptRing",
	AnchorPoint = Vector2.new(0.5, 0.5),
	Position = UDim2.fromScale(0.5, 0.5),
	Size = UDim2.fromOffset(34, 34),
	BackgroundTransparency = 1,
	Image = CROSS_SHEET,
	ImageRectSize = Vector2.new(128, 128),
	ImageColor3 = CROSS_YELLOW,
	Visible = false,
}, crosshairGui)
local ringP = 0
gui.Destroying:Connect(function()
	crosshairGui:Destroy()
end)
local modals = {}
local function trackModal(d)
	if d:IsA("GuiButton") and d.Modal then
		table.insert(modals, d)
	end
end
for _, d in ipairs(playerGui:GetDescendants()) do
	trackModal(d)
end
playerGui.DescendantAdded:Connect(trackModal)
local function menuOpen()
	for i = #modals, 1, -1 do
		local b = modals[i]
		if not b:IsDescendantOf(playerGui) then
			table.remove(modals, i)
		else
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
RunService.RenderStepped:Connect(function(dt)
	local bowCrosshair = playerGui:FindFirstChild("BowCrosshair")
	if not MOBILE then
		dot.Visible = not (bowCrosshair and bowCrosshair.Enabled) and not game:GetService("UserInputService").MouseIconEnabled and player:GetAttribute("FishingOut") ~= true
		return
	end
	dot.Visible = not (bowCrosshair and bowCrosshair.Enabled) and not menuOpen() and player:GetAttribute("FishingOut") ~= true
	local promptOn = dot.Visible and player:GetAttribute("PromptAim") == true
	ringP = promptOn and math.min(1, ringP + dt / 0.1) or math.max(0, ringP - dt / 0.08)
	local ringFrame = math.clamp(math.ceil(ringP * 8 - 0.05), 0, 8)
	penRing.Visible = dot.Visible and ringFrame > 0
	if ringFrame > 0 then
		local cell = 1 + ringFrame
		penRing.ImageRectOffset = Vector2.new(cell % 4 * 128, math.floor(cell / 4) * 128)
		penRing.ImageTransparency = 1 - math.min(1, ringP * 3)
	end
	local px = promptOn and 6.4 or 8
	dot.Size = UDim2.fromOffset(px, px)
	dot.ImageColor3 = promptOn and CROSS_YELLOW or Color3.new(1, 1, 1)
end)

local HELM = { PARTS = { Tiller = true, TillerPost = true, TillerMount = true, Helm = true }, looks = {}, copies = {}, seatOf = {}, base = setmetatable({}, { __mode = "k" }) }
function HELM.at(part)
	local raft = HELM.PARTS[part.Name] and part.Parent
	local seat = raft and raft:FindFirstChild("Helm")
	local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
	if not seat or not seat:IsA("VehicleSeat") or seat.Occupant or not root or (root.Position - seat.Position).Magnitude > 8 then
		return nil
	end
	local look = HELM.looks[raft]
	if not look then
		look = Instance.new("Model")
		look.Name = "HelmLook"
		HELM.looks[raft] = look
		HELM.copies[look] = {}
		for name in HELM.PARTS do
			local src = raft:FindFirstChild(name)
			if src and src:IsA("BasePart") and src.Transparency < 1 then
				local archivable = src.Archivable
				src.Archivable = true
				local copy = src:Clone()
				src.Archivable = archivable
				for _, child in copy:GetChildren() do
					if not (child:IsA("DataModelMesh") or child:IsA("SurfaceAppearance") or child:IsA("Decal")) then
						child:Destroy()
					end
				end
				copy.Anchored = true
				copy.CanCollide = false
				copy.CanQuery = false
				copy.CanTouch = false
				copy.Transparency = 1
				copy.Parent = look
				table.insert(HELM.copies[look], { copy, src })
			end
		end
		look.Parent = workspace
		raft.Destroying:Once(function()
			look:Destroy()
		end)
	end
	HELM.seatOf[look] = seat
	return look
end
function HELM.swap(look, on)
	for _, e in HELM.copies[look] or {} do
		e[1].Transparency = on and e[2].Transparency or 1
		e[2].LocalTransparencyModifier = on and 1 or 0
	end
end
function HELM.prompts(target)
	local aimed = target and HELM.seatOf[target]
	local show = aimed and target or nil
	if HELM.shown ~= show then
		if HELM.shown then
			HELM.swap(HELM.shown, false)
		end
		if show then
			HELM.swap(show, true)
		end
		HELM.shown = show
	end
	for _, e in show and HELM.copies[show] or {} do
		if e[1].CFrame ~= e[2].CFrame then
			e[1].CFrame = e[2].CFrame
		end
	end
	for _, raft in game:GetService("CollectionService"):GetTagged("Raft") do
		local seat = raft:FindFirstChild("Helm")
		local prompt = seat and seat:FindFirstChildOfClass("ProximityPrompt")
		if prompt then
			local want = seat == aimed and 8 or 0
			if prompt.MaxActivationDistance ~= want then
				prompt.MaxActivationDistance = want
			end
		end
	end
end

local function findLookTarget()
	local camera = workspace.CurrentCamera
	if not camera or not game:GetService("ProximityPromptService").Enabled then
		return nil
	end
	local ray = camera:ViewportPointToRay(camera.ViewportSize.X / 2, camera.ViewportSize.Y / 2)
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	local skip = { player.Character }
	for _, part in ipairs(shared.AimSkip and shared.AimSkip() or {}) do
		table.insert(skip, part)
	end
	local farms = workspace:FindFirstChild("Farms")
	for _, plot in ipairs(farms and farms:GetChildren() or {}) do
		local bounds = plot:FindFirstChild("PlotBounds")
		if bounds then
			table.insert(skip, bounds)
		end
	end
	params.FilterDescendantsInstances = skip
	local result = workspace:Raycast(ray.Origin, ray.Direction * LOOK_RANGE, params)
	if farms and game:GetService("PhysicsService"):IsCollisionGroupRegistered("CropLook") then
		params.FilterType = Enum.RaycastFilterType.Include
		params.FilterDescendantsInstances = { farms }
		params.CollisionGroup = "CropLook"
		local plant = workspace:Raycast(ray.Origin, ray.Direction * (result and result.Distance or LOOK_RANGE), params)
		local model = plant and plant.Instance:FindFirstAncestorOfClass("Model")
		if model and model:GetAttribute("Crop") and plant.Position.Y >= (model:GetAttribute("Ground") or -math.huge) then
			return model
		end
	end
	local current = result and result.Instance
	local helm = current and HELM.at(current)
	if helm then
		return helm
	end
	while current and current ~= workspace do
		if LOOK_TARGETS[current.Name] or gameTarget(current) then
			return current
		end
		current = current.Parent
	end
	return nil
end

local function lookData(target)
	local gameKind = gameTarget(target)
	if gameKind then
		return gameLookData(target, gameKind)
	end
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
	local target = not (player.Character and player.Character:GetAttribute("Trapped")) and findLookTarget() or nil
	HELM.prompts(target)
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
		if target and HELM.seatOf[target] then
			HideLookInfo()
			SetLookOutline(target, true)
		elseif target then
			ShowLookInfo(lookData(target))
			SetLookOutline(GetLookTargetModel(target), IsOwnTarget(target))
		else
			HideLookInfo()
			ClearLookOutline()
		end
	elseif target and not HELM.seatOf[target] then
		local color = outlineTarget and OUTLINE.pick(outlineTarget, IsOwnTarget(target))
		if color and lookOutline.OutlineColor ~= color then
			lookOutline.OutlineColor = color
			for _, layer in ipairs(glowLayers) do
				layer.Highlight.OutlineColor = color
			end
		end
		local data = lookData(target)
		local old = lookState.Data
		if not old or old.Loot ~= data.Loot or old.Expires ~= data.Expires or old.Health ~= data.Health or old.MaxHealth ~= data.MaxHealth or old.Fuel ~= data.Fuel or old.IsRefining ~= data.IsRefining or old.RefineTotalTime ~= data.RefineTotalTime or old.Stage ~= data.Stage or old.Grow ~= data.Grow or old.Dry ~= data.Dry then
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
