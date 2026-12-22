local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")
local ContentProvider = game:GetService("ContentProvider")

local TEST_ON_START = false

local ACHIEVEMENTS = {
	{ Key = "Crab", Name = "Crab hunter", Text = "Catch 25 crabs", Stars = 2, Image = "rbxassetid://117580687518212", Photo = true },
	{ Key = "Planks", Name = "Woodworker", Text = "Get your first planks", Stars = 1, Image = "rbxassetid://78387750873126" },
	{ Key = "Stone", Name = "Rock solid", Text = "Collect 100 stone", Stars = 3, Image = "rbxassetid://127351259030040" },
	{ Key = "Fiber", Name = "Fiber collector", Text = "Collect 50 fiber", Stars = 2, Image = "rbxassetid://85899584797851" },
	{ Key = "Rope", Name = "Tied up", Text = "Craft a rope", Stars = 1, Image = "rbxassetid://94728420315409" },
}

local CONFIG = {
	Title = "Achievement",
	Star = "rbxassetid://133040329827392",
	MaxStars = 4,
	Hold = 4,
	SlideIn = 0.6,
	SlideOut = 0.45,
	Between = 0.25,
	DesignWidth = 896,
	DesignHeight = 414,
	Right = 10,
	CenterY = 116,
	Circle = 60,
	Ring = 1.6,
	StarSize = 17,
	TextGap = 11,
	Font = Enum.Font.PatrickHand,
	FontScale = 1.354,
	Yellow = Color3.fromRGB(233, 185, 73),
	Cream = Color3.fromRGB(237, 232, 220),
	White = Color3.new(1, 1, 1),
	Outline = Color3.new(0, 0, 0),
	OutlineThickness = 1,
	OutlineTransparency = 0.4,
	SceneTop = Color3.fromRGB(139, 94, 92),
	SceneBottom = Color3.fromRGB(70, 47, 37),
}

local WIDTH = 420
local AWAY = 140
local MIDDLE = Vector2.new(0.5, 0.5)
local CENTER = UDim2.fromScale(0.5, 0.5)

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

local gui = Instance.new("ScreenGui")
gui.Name = "HorizonAchievements"
gui.ResetOnSpawn = false
gui.IgnoreGuiInset = true
gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
gui.DisplayOrder = 7
pcall(function()
	gui.ScreenInsets = Enum.ScreenInsets.DeviceSafeInsets
end)
pcall(function()
	gui.ClipToDeviceSafeArea = false
end)
gui.Parent = playerGui

local stage = make("Frame", gui, {
	Name = "Stage",
	Size = UDim2.fromOffset(CONFIG.DesignWidth, CONFIG.DesignHeight),
	BackgroundTransparency = 1,
})
local stageScale = make("UIScale", stage, {})

local function layout()
	local size = gui.AbsoluteSize
	if size.X < 1 or size.Y < 1 then
		return
	end
	local s = math.min(size.X / CONFIG.DesignWidth, size.Y / CONFIG.DesignHeight)
	stageScale.Scale = s
	stage.Size = UDim2.fromOffset(size.X / s, size.Y / s)
end
gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(layout)
layout()

local SHOWN = UDim2.new(1, -CONFIG.Right, 0, CONFIG.CenterY)
local HIDDEN = UDim2.new(1, WIDTH + AWAY, 0, CONFIG.CenterY)

local popup = make("Frame", stage, {
	Name = "Popup",
	AnchorPoint = Vector2.new(1, 0.5),
	Position = HIDDEN,
	Size = UDim2.fromOffset(WIDTH, CONFIG.Circle),
	BackgroundTransparency = 1,
	Visible = false,
})

local function label(name, y, size, color)
	local l = make("TextLabel", popup, {
		Name = name,
		AnchorPoint = Vector2.new(1, 0.5),
		Position = UDim2.new(1, -(CONFIG.Circle + CONFIG.TextGap), 0.5, y),
		Size = UDim2.fromOffset(WIDTH - CONFIG.Circle - CONFIG.TextGap, math.ceil(size * CONFIG.FontScale)),
		BackgroundTransparency = 1,
		Font = CONFIG.Font,
		TextSize = size * CONFIG.FontScale,
		TextColor3 = color,
		TextXAlignment = Enum.TextXAlignment.Right,
		TextYAlignment = Enum.TextYAlignment.Center,
		Text = "",
	})
	make("UIStroke", l, {
		Color = CONFIG.Outline,
		Thickness = CONFIG.OutlineThickness,
		Transparency = CONFIG.OutlineTransparency,
	})
	return l
end
label("Title", -23, 15, CONFIG.Yellow).Text = CONFIG.Title
local nameLabel = label("AchievementName", -2, 27, CONFIG.White)
local textLabel = label("Description", 21, 15, CONFIG.White)

local ring = make("Frame", popup, {
	Name = "Ring",
	AnchorPoint = Vector2.new(1, 0.5),
	Position = UDim2.fromScale(1, 0.5),
	Size = UDim2.fromOffset(CONFIG.Circle, CONFIG.Circle),
	BackgroundColor3 = CONFIG.Cream,
	BorderSizePixel = 0,
})
make("UICorner", ring, { CornerRadius = UDim.new(0.5, 0) })

local inside = CONFIG.Circle - CONFIG.Ring * 2
local scene = make("Frame", ring, {
	Name = "Scene",
	AnchorPoint = MIDDLE,
	Position = CENTER,
	Size = UDim2.fromScale(inside / CONFIG.Circle, inside / CONFIG.Circle),
	BackgroundColor3 = CONFIG.White,
	BorderSizePixel = 0,
	ZIndex = 1,
})
make("UICorner", scene, { CornerRadius = UDim.new(0.5, 0) })
make("UIGradient", scene, { Color = ColorSequence.new(CONFIG.SceneTop, CONFIG.SceneBottom), Rotation = 90 })

local picture = make("ImageLabel", scene, {
	Name = "Picture",
	AnchorPoint = MIDDLE,
	Position = CENTER,
	Size = UDim2.fromScale(1, 1),
	BackgroundTransparency = 1,
	Image = "",
	ZIndex = 1,
})
local pictureCorner = make("UICorner", picture, { CornerRadius = UDim.new(0.5, 0) })

local stars = {}
for i = 1, CONFIG.MaxStars do
	stars[i] = make("ImageLabel", ring, {
		Name = "Star" .. i,
		AnchorPoint = MIDDLE,
		Size = UDim2.fromOffset(CONFIG.StarSize, CONFIG.StarSize),
		BackgroundTransparency = 1,
		Image = CONFIG.Star,
		ScaleType = Enum.ScaleType.Fit,
		Visible = false,
		ZIndex = 2,
	})
end

local function fill(item)
	nameLabel.Text = item.Name
	textLabel.Text = item.Text
	picture.Image = item.Image
	picture.ScaleType = item.Photo and Enum.ScaleType.Crop or Enum.ScaleType.Fit
	picture.Size = item.Photo and UDim2.fromScale(1, 1) or UDim2.fromScale(0.78, 0.78)
	pictureCorner.CornerRadius = UDim.new(item.Photo and 0.5 or 0, 0)
	local count = math.clamp(item.Stars or 1, 1, CONFIG.MaxStars)
	for i, star in ipairs(stars) do
		star.Visible = i <= count
		star.Position = UDim2.new(0.5, (i - (count + 1) / 2) * CONFIG.StarSize * 0.9, 1, -2)
	end
end

local function slide(goal, time, direction)
	TweenService:Create(popup, TweenInfo.new(time, Enum.EasingStyle.Quint, direction), { Position = goal }):Play()
	task.wait(time)
end

local function show(item)
	fill(item)
	popup.Position = HIDDEN
	popup.Visible = true
	slide(SHOWN, CONFIG.SlideIn, Enum.EasingDirection.Out)
	task.wait(CONFIG.Hold)
	slide(HIDDEN, CONFIG.SlideOut, Enum.EasingDirection.In)
	popup.Visible = false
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
			task.wait(CONFIG.Between)
		end
		playing = false
	end)
end

local unlockEvent = Instance.new("BindableEvent")
unlockEvent.Name = "Unlock"
unlockEvent.Parent = gui
unlockEvent.Event:Connect(unlock)

task.spawn(function()
	local list = { CONFIG.Star }
	for _, item in ipairs(ACHIEVEMENTS) do
		table.insert(list, item.Image)
	end
	pcall(function()
		ContentProvider:PreloadAsync(list)
	end)
end)

if TEST_ON_START then
	task.delay(2, function()
		unlock(ACHIEVEMENTS[1].Key)
	end)
end
