-- VoiceChoiceClient (LocalScript, StarterPlayerScripts) - 2026-11-25
-- On join: pick a voice - Masculine (J) or Feminine (H), or click / tap a card. Sent to VoiceServer, which plays
-- that voice's hurt / death / breathing / attack sounds. Shown once per join.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local player = Players.LocalPlayer
local voiceEvent = ReplicatedStorage:WaitForChild("VoiceEvent")
if player:GetAttribute("Voice") then
	return
end

local FONT = Enum.Font.FredokaOne
local DARK = Color3.fromRGB(24, 22, 36)
local CHOICES = {
	{ voice = "Masculine", key = Enum.KeyCode.J, letter = "J", top = Color3.fromRGB(96, 178, 255), bottom = Color3.fromRGB(38, 92, 214) },
	{ voice = "Feminine", key = Enum.KeyCode.H, letter = "H", top = Color3.fromRGB(255, 150, 206), bottom = Color3.fromRGB(196, 62, 150) },
}

local function make(class, props, parent)
	local o = Instance.new(class)
	for k, v in pairs(props) do
		o[k] = v
	end
	o.Parent = parent
	return o
end
local function corner(parent, scale)
	return make("UICorner", { CornerRadius = UDim.new(scale or 0.12, 0) }, parent)
end
local function tween(o, t, props, style, dir)
	local tw = TweenService:Create(o, TweenInfo.new(t, style or Enum.EasingStyle.Quad, dir or Enum.EasingDirection.Out), props)
	tw:Play()
	return tw
end
-- outlines that keep their thickness in step with the screen size
local strokes = {}
local function stroke(parent, color, ratio, base)
	local s = make("UIStroke", { Color = color, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, parent)
	table.insert(strokes, { s = s, ratio = ratio, base = base })
	return s
end

local gui = make("ScreenGui", {
	Name = "VoiceChoice",
	IgnoreGuiInset = true,
	ResetOnSpawn = false,
	DisplayOrder = 50,
	ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
}, player:WaitForChild("PlayerGui"))

local dim = make("Frame", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.new(0, 0, 0), BackgroundTransparency = 1, BorderSizePixel = 0 }, gui)

local panel = make("Frame", {
	AnchorPoint = Vector2.new(0.5, 0.5),
	Position = UDim2.fromScale(0.5, 1.3),
	Size = UDim2.fromScale(0.62, 0.62),
	BackgroundTransparency = 1,
}, gui)
make("UIAspectRatioConstraint", { AspectRatio = 1.45 }, panel)
make("UISizeConstraint", { MaxSize = Vector2.new(760, 524) }, panel)
local panelScale = make("UIScale", { Scale = 0.6 }, panel)

local title = make("TextLabel", {
	Size = UDim2.fromScale(1, 0.15),
	BackgroundTransparency = 1,
	Font = FONT,
	Text = "CHOOSE YOUR VOICE",
	TextColor3 = Color3.new(1, 1, 1),
	TextScaled = true,
}, panel)
stroke(title, DARK, 0.006, 2).ApplyStrokeMode = Enum.ApplyStrokeMode.Contextual
local sub = make("TextLabel", {
	Position = UDim2.fromScale(0, 0.15),
	Size = UDim2.fromScale(1, 0.07),
	BackgroundTransparency = 1,
	Font = FONT,
	Text = "Press J or K  -  or tap a card",
	TextColor3 = Color3.fromRGB(230, 230, 240),
	TextScaled = true,
}, panel)
stroke(sub, DARK, 0.004, 1.5).ApplyStrokeMode = Enum.ApplyStrokeMode.Contextual

local row = make("Frame", { Position = UDim2.fromScale(0, 0.27), Size = UDim2.fromScale(1, 0.73), BackgroundTransparency = 1 }, panel)
make("UIListLayout", {
	FillDirection = Enum.FillDirection.Horizontal,
	HorizontalAlignment = Enum.HorizontalAlignment.Center,
	VerticalAlignment = Enum.VerticalAlignment.Center,
	SortOrder = Enum.SortOrder.LayoutOrder,
	Padding = UDim.new(0.06, 0),
}, row)

-- a white bar with a dark outline (for the drawn symbols)
local function bar(parent, pos, size, rot)
	local b = make("Frame", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = pos,
		Size = size,
		Rotation = rot or 0,
		BackgroundColor3 = Color3.new(1, 1, 1),
		BorderSizePixel = 0,
	}, parent)
	corner(b, 0.5)
	stroke(b, DARK, 0.012, 2)
	return b
end
-- the symbol: a ring with an arrow (masculine) or a cross (feminine)
local function drawSymbol(parent, voice)
	local box = make("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.4), Size = UDim2.fromScale(0.62, 0.62), BackgroundTransparency = 1 }, parent)
	make("UIAspectRatioConstraint", { AspectRatio = 1 }, box)
	local ringPos = voice == "Masculine" and UDim2.fromScale(0.42, 0.58) or UDim2.fromScale(0.5, 0.38)
	if voice == "Masculine" then
		-- arrow out of the ring to the upper right: shaft at 45 degrees, head = a corner at the tip
		bar(box, UDim2.fromScale(0.75, 0.25), UDim2.fromScale(0.11, 0.38), 45)
		bar(box, UDim2.fromScale(0.785, 0.12), UDim2.fromScale(0.3, 0.11))
		bar(box, UDim2.fromScale(0.88, 0.215), UDim2.fromScale(0.11, 0.3))
	else
		bar(box, UDim2.fromScale(0.5, 0.83), UDim2.fromScale(0.11, 0.32))
		bar(box, UDim2.fromScale(0.5, 0.84), UDim2.fromScale(0.42, 0.11))
	end
	local outer = make("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = ringPos, Size = UDim2.fromScale(0.58, 0.58), BackgroundTransparency = 1 }, box)
	corner(outer, 0.5)
	stroke(outer, DARK, 0.17, 0)
	local inner = make("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = ringPos, Size = UDim2.fromScale(0.58, 0.58), BackgroundTransparency = 1 }, box)
	corner(inner, 0.5)
	stroke(inner, Color3.new(1, 1, 1), 0.105, 0)
end

local cards = {}
for i, c in ipairs(CHOICES) do
	local card = make("TextButton", {
		Name = c.voice,
		LayoutOrder = i,
		Size = UDim2.fromScale(0.4, 0.92),
		AutoButtonColor = false,
		Text = "",
		BackgroundColor3 = Color3.new(1, 1, 1),
		BorderSizePixel = 0,
	}, row)
	make("UIAspectRatioConstraint", { AspectRatio = 0.78 }, card)
	corner(card, 0.1)
	make("UIGradient", { Rotation = 90, Color = ColorSequence.new(c.top, c.bottom) }, card)
	stroke(card, DARK, 0.016, 3)
	local scale = make("UIScale", { Scale = 1 }, card)
	-- shine along the top
	local shine = make("Frame", { Position = UDim2.fromScale(0.06, 0.03), Size = UDim2.fromScale(0.88, 0.16), BackgroundColor3 = Color3.new(1, 1, 1), BackgroundTransparency = 0.78, BorderSizePixel = 0 }, card)
	corner(shine, 0.5)
	drawSymbol(card, c.voice)
	local label = make("TextLabel", {
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.fromScale(0.5, 0.7),
		Size = UDim2.fromScale(0.9, 0.12),
		BackgroundTransparency = 1,
		Font = FONT,
		Text = string.upper(c.voice),
		TextColor3 = Color3.new(1, 1, 1),
		TextScaled = true,
	}, card)
	stroke(label, DARK, 0.006, 2).ApplyStrokeMode = Enum.ApplyStrokeMode.Contextual
	-- the key badge
	local badge = make("Frame", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.95),
		Size = UDim2.fromScale(0.26, 0.26),
		BackgroundColor3 = Color3.fromRGB(255, 255, 255),
		BorderSizePixel = 0,
	}, card)
	make("UIAspectRatioConstraint", { AspectRatio = 1 }, badge)
	corner(badge, 0.28)
	stroke(badge, DARK, 0.012, 3)
	make("UIGradient", { Rotation = 90, Color = ColorSequence.new(Color3.fromRGB(255, 255, 255), Color3.fromRGB(205, 208, 222)) }, badge)
	make("TextLabel", {
		Size = UDim2.fromScale(1, 1),
		BackgroundTransparency = 1,
		Font = FONT,
		Text = c.letter,
		TextColor3 = DARK,
		TextScaled = true,
	}, badge)
	cards[c.voice] = { card = card, scale = scale, choice = c }
end

-- outline thickness follows the panel's size
local function updateStrokes()
	local w = panel.AbsoluteSize.X
	for _, e in ipairs(strokes) do
		local parent = e.s.Parent
		local size = parent and parent.AbsoluteSize.X or w
		e.s.Thickness = math.max(1, e.base + size * e.ratio)
	end
end
panel:GetPropertyChangedSignal("AbsoluteSize"):Connect(updateStrokes)
task.defer(updateStrokes)

-- open: dim in, panel slides up with a bounce
tween(dim, 0.35, { BackgroundTransparency = 0.45 })
tween(panel, 0.55, { Position = UDim2.fromScale(0.5, 0.5) }, Enum.EasingStyle.Back)
tween(panelScale, 0.55, { Scale = 1 }, Enum.EasingStyle.Back)

local chosen = false
local function choose(voice)
	if chosen then
		return
	end
	chosen = true
	voiceEvent:FireServer("choose", voice)
	local picked = cards[voice]
	for name, e in pairs(cards) do
		if name ~= voice then
			tween(e.scale, 0.2, { Scale = 0.85 })
			tween(e.card, 0.2, { BackgroundTransparency = 0.5 })
		end
	end
	-- the picked card pops, then everything squashes and slides away
	tween(picked.scale, 0.12, { Scale = 1.16 }, Enum.EasingStyle.Back).Completed:Wait()
	tween(picked.scale, 0.18, { Scale = 1.08 })
	task.wait(0.35)
	tween(panelScale, 0.12, { Scale = 0.92 }).Completed:Wait()
	tween(panel, 0.35, { Position = UDim2.fromScale(0.5, -0.4) }, Enum.EasingStyle.Back, Enum.EasingDirection.In)
	tween(dim, 0.35, { BackgroundTransparency = 1 }).Completed:Wait()
	gui:Destroy()
end

for voice, e in pairs(cards) do
	e.card.MouseEnter:Connect(function()
		if not chosen then
			tween(e.scale, 0.15, { Scale = 1.06 }, Enum.EasingStyle.Back)
		end
	end)
	e.card.MouseLeave:Connect(function()
		if not chosen then
			tween(e.scale, 0.15, { Scale = 1 })
		end
	end)
	e.card.MouseButton1Down:Connect(function()
		if not chosen then
			tween(e.scale, 0.08, { Scale = 0.94 })
		end
	end)
	e.card.Activated:Connect(function()
		choose(voice)
	end)
end

local inputConnection
inputConnection = UserInputService.InputBegan:Connect(function(input, gameProcessed)
	if gameProcessed or chosen or UserInputService:GetFocusedTextBox() then
		return
	end
	for _, c in ipairs(CHOICES) do
		if input.KeyCode == c.key then
			inputConnection:Disconnect()
			choose(c.voice)
			return
		end
	end
end)
