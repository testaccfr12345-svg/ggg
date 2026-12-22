local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")
local TextService = game:GetService("TextService")

local TEST_ON_START = true

local ACHIEVEMENTS = {
	{ Key = "Fiber", Name = "Fiber collector", Text = "Collect 3 fiber", Image = "rbxassetid://85899584797851" },
	{ Key = "Planks", Name = "Woodworker", Text = "Make your first planks", Image = "rbxassetid://78387750873126" },
	{ Key = "Stone", Name = "Rock solid", Text = "Collect 10 stone", Image = "rbxassetid://127351259030040" },
	{ Key = "Rope", Name = "Tied up", Text = "Craft a rope", Image = "rbxassetid://94728420315409" },
}

local CONFIG = {
	Title = "Achievement",
	Hold = 3.8,
	CenterY = 116,
	DesignWidth = 896,
	DesignHeight = 414,
	FontScale = 1.354,
	Font = Enum.Font.PatrickHand,
	Yellow = Color3.fromRGB(233, 185, 73),
	Cream = Color3.fromRGB(237, 232, 220),
	Panel = Color3.fromRGB(18, 22, 19),
	Track = Color3.fromRGB(108, 116, 109),
	Inner = Color3.fromRGB(71, 80, 73),
}

local CIRCLE = 82
local RING = 78
local INSIDE = 66
local PICTURE = 50
local BOX_HEIGHT = 74
local TEXT_X = 50
local TEXT_END = 22

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")
local old = playerGui:FindFirstChild("HorizonAchievements")
if old then
	old:Destroy()
end

local function make(class, parent, props)
	local o = Instance.new(class)
	for k, v in pairs(props) do
		o[k] = v
	end
	o.Parent = parent
	return o
end

local function tween(o, t, style, dir, goal)
	local tw = TweenService:Create(o, TweenInfo.new(t, style, dir), goal)
	tw:Play()
	return tw
end

local QUAD, QUINT, BACK = Enum.EasingStyle.Quad, Enum.EasingStyle.Quint, Enum.EasingStyle.Back
local IN, OUT, INOUT = Enum.EasingDirection.In, Enum.EasingDirection.Out, Enum.EasingDirection.InOut
local MIDDLE = Vector2.new(0.5, 0.5)
local CENTER = UDim2.fromScale(0.5, 0.5)

local gui = Instance.new("ScreenGui")
gui.Name = "HorizonAchievements"
gui.ResetOnSpawn = false
gui.IgnoreGuiInset = true
gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
gui.DisplayOrder = 7
pcall(function()
	gui.ScreenInsets = Enum.ScreenInsets.None
end)
gui.Parent = playerGui

local badge = make("Frame", gui, {
	Name = "Badge",
	AnchorPoint = MIDDLE,
	Size = UDim2.fromOffset(0, CIRCLE),
	BackgroundTransparency = 1,
	Visible = false,
})
local badgeScale = make("UIScale", badge, {})

local function layout()
	local size = gui.AbsoluteSize
	local s = math.max(math.min(size.X / CONFIG.DesignWidth, size.Y / CONFIG.DesignHeight), 0.2)
	badgeScale.Scale = s
	badge.Position = UDim2.new(0.5, 0, 0, math.floor(CONFIG.CenterY * s + 0.5))
end
gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(layout)
layout()

local box = make("Frame", badge, {
	Name = "Box",
	AnchorPoint = Vector2.new(0, 0.5),
	Position = CENTER,
	Size = UDim2.fromOffset(0, BOX_HEIGHT),
	BackgroundColor3 = CONFIG.Panel,
	BackgroundTransparency = 0.1,
	BorderSizePixel = 0,
	ClipsDescendants = true,
	ZIndex = 1,
})
make("UICorner", box, { CornerRadius = UDim.new(0, 12) })

local function label(name, y, size, color)
	return make("TextLabel", box, {
		Name = name,
		Position = UDim2.fromOffset(TEXT_X, y),
		Size = UDim2.fromOffset(600, size),
		BackgroundTransparency = 1,
		Font = CONFIG.Font,
		TextSize = size * CONFIG.FontScale,
		TextColor3 = color,
		TextXAlignment = Enum.TextXAlignment.Left,
		TextYAlignment = Enum.TextYAlignment.Center,
		Text = "",
	})
end
local titleLabel = label("Title", 7, 13, CONFIG.Yellow)
local nameLabel = label("AchievementName", 20, 27, CONFIG.Cream)
local textLabel = label("Description", 51, 15, CONFIG.Cream)
titleLabel.Text = CONFIG.Title

local circle = make("Frame", badge, {
	Name = "Circle",
	AnchorPoint = MIDDLE,
	Position = CENTER,
	Size = UDim2.fromOffset(CIRCLE, CIRCLE),
	BackgroundTransparency = 1,
	ZIndex = 2,
})
local circleScale = make("UIScale", circle, { Scale = 0 })

local function disc(parent, name, size, color, z)
	local d = make("Frame", parent, {
		Name = name,
		AnchorPoint = MIDDLE,
		Position = CENTER,
		Size = UDim2.fromOffset(size, size),
		BackgroundColor3 = color,
		BorderSizePixel = 0,
		ZIndex = z,
	})
	make("UICorner", d, { CornerRadius = UDim.new(0.5, 0) })
	return d
end

disc(circle, "Edge", CIRCLE, CONFIG.Panel, 1)
disc(circle, "Track", RING, CONFIG.Track, 2)

local function half(name, side)
	local clip = make("Frame", circle, {
		Name = name,
		Position = UDim2.fromScale(side, 0),
		Size = UDim2.fromScale(0.5, 1),
		BackgroundTransparency = 1,
		ClipsDescendants = true,
		ZIndex = 3,
	})
	local d = disc(clip, "Fill", RING, CONFIG.Yellow, 1)
	d.Position = UDim2.fromScale(1 - side * 2, 0.5)
	return make("UIGradient", d, {
		Rotation = side * 360 == 180 and 0 or 180,
		Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 0),
			NumberSequenceKeypoint.new(0.5, 0),
			NumberSequenceKeypoint.new(0.501, 1),
			NumberSequenceKeypoint.new(1, 1),
		}),
	})
end
local rightFill = half("Right", 0.5)
local leftFill = half("Left", 0)
local fullRing = disc(circle, "Full", RING, CONFIG.Yellow, 4)
fullRing.Visible = false
disc(circle, "Inside", INSIDE, CONFIG.Inner, 5)

local picture = make("ImageLabel", circle, {
	Name = "Picture",
	AnchorPoint = MIDDLE,
	Position = CENTER,
	Size = UDim2.fromOffset(PICTURE, PICTURE),
	BackgroundTransparency = 1,
	ScaleType = Enum.ScaleType.Fit,
	Image = "",
	ZIndex = 6,
})
local pictureScale = make("UIScale", picture, {})

local turn = Instance.new("NumberValue")
turn.Name = "Turn"
turn.Parent = gui
local function paintRing(v)
	rightFill.Rotation = math.clamp(v, 0, 180)
	leftFill.Rotation = math.clamp(v, 180, 360)
end
turn.Changed:Connect(paintRing)

local function textWidth(str, size)
	return TextService:GetTextSize(str, size * CONFIG.FontScale, CONFIG.Font, Vector2.new(4000, 4000)).X
end

local function show(item)
	nameLabel.Text = item.Name
	textLabel.Text = item.Text
	picture.Image = item.Image
	local wide = math.max(textWidth(CONFIG.Title, 13), textWidth(item.Name, 27), textWidth(item.Text, 15))
	local boxWidth = math.ceil(TEXT_X + wide + TEXT_END)
	local x = -math.floor((boxWidth + CIRCLE / 2) / 2 - CIRCLE / 2 + 0.5)
	local open = UDim2.new(0.5, x, 0.5, 0)

	turn.Value = 0
	paintRing(0)
	fullRing.Visible = false
	pictureScale.Scale = 1
	circleScale.Scale = 0
	circle.Position = CENTER
	box.Position = CENTER
	box.Size = UDim2.fromOffset(0, BOX_HEIGHT)
	box.Visible = false
	badge.Visible = true

	tween(circleScale, 0.4, BACK, OUT, { Scale = 1 })
	task.wait(0.22)
	tween(turn, 0.8, QUAD, INOUT, { Value = 360 })
	task.wait(0.3)
	box.Visible = true
	tween(circle, 0.6, QUINT, OUT, { Position = open })
	tween(box, 0.6, QUINT, OUT, { Position = open, Size = UDim2.fromOffset(boxWidth, BOX_HEIGHT) })
	task.wait(0.52)
	fullRing.Visible = true
	tween(pictureScale, 0.12, QUAD, OUT, { Scale = 1.14 })
	task.wait(0.13)
	tween(pictureScale, 0.3, QUAD, INOUT, { Scale = 1 })
	task.wait(CONFIG.Hold)

	tween(circle, 0.4, QUINT, INOUT, { Position = CENTER })
	tween(box, 0.4, QUINT, INOUT, { Position = CENTER, Size = UDim2.fromOffset(0, BOX_HEIGHT) })
	task.wait(0.38)
	box.Visible = false
	tween(circleScale, 0.24, BACK, IN, { Scale = 0 })
	task.wait(0.26)
	badge.Visible = false
end

local byKey = {}
for _, item in ipairs(ACHIEVEMENTS) do
	byKey[item.Key] = item
end

local waiting = {}
local shown = {}
local playing = false

local function unlock(key)
	local item = byKey[key]
	if not item or shown[key] then
		return
	end
	shown[key] = true
	table.insert(waiting, item)
	if playing then
		return
	end
	playing = true
	task.spawn(function()
		while #waiting > 0 do
			show(table.remove(waiting, 1))
			task.wait(0.25)
		end
		playing = false
	end)
end

local unlockEvent = Instance.new("BindableEvent")
unlockEvent.Name = "Unlock"
unlockEvent.Parent = gui
unlockEvent.Event:Connect(unlock)

if TEST_ON_START then
	task.delay(2, function()
		unlock(ACHIEVEMENTS[1].Key)
	end)
end
