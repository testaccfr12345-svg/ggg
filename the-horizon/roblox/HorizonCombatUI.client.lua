local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")
local TextService = game:GetService("TextService")

local SHOW_TEST_BUTTONS = true

local CONFIG = {
	Text = "IN COMBAT",
	Font = Enum.Font.PatrickHand,
	TextSize = 24.15,
	LetterSpacing = 2.5,
	SkullIcon = "rbxassetid://127291044189297",
	SkullSize = 18,
	Gap = 5.25,
	Color = Color3.fromRGB(224, 87, 74),
	HazeTransparency = 0.98,
	HazeLayers = 5,
	HazePadX = 14,
	HazeHeight = 14,
	AboveHotbar = 10,
	FallbackBottom = 68,
	Duration = 10,
	FadeIn = 0.2,
	FadeOut = 0.35,
	Slide = 4,
}

local CombatHooks = {}
function CombatHooks.OnCombatChanged(inCombat) end

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")
local old = playerGui:FindFirstChild("HorizonCombatUI")
if old then
	old:Destroy()
end

local gui = Instance.new("ScreenGui")
gui.Name = "HorizonCombatUI"
gui.ResetOnSpawn = false
gui.IgnoreGuiInset = true
gui.DisplayOrder = 7
gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
pcall(function()
	gui.ScreenInsets = Enum.ScreenInsets.None
end)
gui.Parent = playerGui

local holder = Instance.new("Frame")
holder.Name = "Combat"
holder.AnchorPoint = Vector2.new(0.5, 0.5)
holder.BackgroundTransparency = 1
holder.Visible = false
holder.Parent = gui
local scale = Instance.new("UIScale")
scale.Parent = holder

local parts = {}
local topY
local function addLabel(char, x, width)
	local t = Instance.new("TextLabel")
	t.Name = "Char"
	t.BackgroundTransparency = 1
	t.Font = CONFIG.Font
	t.TextSize = CONFIG.TextSize
	t.Text = char
	t.TextColor3 = CONFIG.Color
	t.TextTransparency = 1
	t.AnchorPoint = Vector2.new(0, 0.5)
	t.Position = UDim2.new(0, x, 0.5, 0)
	t.Size = UDim2.fromOffset(width, CONFIG.TextSize)
	t.ZIndex = 2
	t.Parent = holder
	table.insert(parts, { inst = t, prop = "TextTransparency", on = 0 })
end
local function addSkull(x)
	local i = Instance.new("ImageLabel")
	i.Name = "Skull"
	i.BackgroundTransparency = 1
	i.Image = CONFIG.SkullIcon
	i.ImageColor3 = CONFIG.Color
	i.ImageTransparency = 1
	i.ScaleType = Enum.ScaleType.Fit
	i.AnchorPoint = Vector2.new(0.5, 0.5)
	i.Position = UDim2.new(0, x + CONFIG.SkullSize / 2, 0.5, 0)
	i.Size = UDim2.fromOffset(CONFIG.SkullSize, CONFIG.SkullSize)
	i.ZIndex = 2
	i.Parent = holder
	table.insert(parts, { inst = i, prop = "ImageTransparency", on = 0 })
end

do
	local x = 0
	local chars = {}
	for c in string.gmatch(CONFIG.Text, ".") do
		table.insert(chars, c)
	end
	for i, c in ipairs(chars) do
		local w = TextService:GetTextSize(c, CONFIG.TextSize, CONFIG.Font, Vector2.new(1000, 1000)).X
		if c ~= " " then
			addLabel(c, x, w)
		end
		x += w
		if i < #chars then
			x += CONFIG.LetterSpacing
		end
	end
	x += CONFIG.Gap
	addSkull(x)
	x += CONFIG.SkullSize
	holder.Size = UDim2.fromOffset(x, math.max(CONFIG.TextSize, CONFIG.SkullSize))
	for layer = 0, CONFIG.HazeLayers - 1 do
		local haze = Instance.new("Frame")
		haze.Name = "Haze"
		haze.BackgroundColor3 = Color3.new(0, 0, 0)
		haze.BackgroundTransparency = 1
		haze.BorderSizePixel = 0
		haze.AnchorPoint = Vector2.new(0.5, 0.5)
		haze.Position = UDim2.fromScale(0.5, 0.5)
		haze.Size = UDim2.fromOffset(x + CONFIG.HazePadX * 2 + layer * 9, CONFIG.HazeHeight + layer * 6)
		haze.ZIndex = 1
		haze.Parent = holder
		local hazeCorner = Instance.new("UICorner")
		hazeCorner.CornerRadius = UDim.new(0.5, 0)
		hazeCorner.Parent = haze
		local hazeFade = Instance.new("UIGradient")
		hazeFade.Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 1),
			NumberSequenceKeypoint.new(0.22, 0),
			NumberSequenceKeypoint.new(0.78, 0),
			NumberSequenceKeypoint.new(1, 1),
		})
		hazeFade.Parent = haze
		table.insert(parts, { inst = haze, prop = "BackgroundTransparency", on = CONFIG.HazeTransparency })
	end
end

local hotbar = nil
local function findHotbar()
	if hotbar and hotbar.Parent then
		return hotbar
	end
	hotbar = nil
	local inv = playerGui:FindFirstChild("HorizonInventoryUI")
	local hb = inv and inv:FindFirstChild("HotbarGroup", true)
	if hb and hb:IsA("GuiObject") then
		hotbar = hb
		hb:GetPropertyChangedSignal("AbsolutePosition"):Connect(function()
			if hotbar == hb and holder.Visible then
				holder.Position = UDim2.new(0.5, 0, 0, topY())
			end
		end)
	end
	return hotbar
end
topY = function()
	local k = scale.Scale
	local h = holder.Size.Y.Offset * k / 2
	local hb = findHotbar()
	if hb and hb.Visible and hb.AbsoluteSize.Y > 0 then
		return hb.AbsolutePosition.Y - gui.AbsolutePosition.Y - CONFIG.AboveHotbar * k - h
	end
	return gui.AbsoluteSize.Y - CONFIG.FallbackBottom * k - h
end
local function place(offset)
	local s = gui.AbsoluteSize
	if s.X > 0 and s.Y > 0 then
		scale.Scale = math.min(s.X / 896, s.Y / 414)
	end
	holder.Position = UDim2.new(0.5, 0, 0, topY() + (offset or 0))
end
gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(function()
	place()
end)
place()

local shown = false
local token = 0
local function show(on)
	if shown == on then
		return
	end
	shown = on
	token += 1
	local my = token
	CombatHooks.OnCombatChanged(on)
	local info = TweenInfo.new(on and CONFIG.FadeIn or CONFIG.FadeOut, Enum.EasingStyle.Quint, Enum.EasingDirection.Out)
	if on then
		holder.Visible = true
		place(-CONFIG.Slide)
		TweenService:Create(holder, info, { Position = UDim2.new(0.5, 0, 0, topY()) }):Play()
	end
	for _, p in ipairs(parts) do
		TweenService:Create(p.inst, info, { [p.prop] = on and p.on or 1 }):Play()
	end
	if not on then
		task.delay(CONFIG.FadeOut, function()
			if token == my then
				holder.Visible = false
			end
		end)
	end
end

local endsAt = 0
local function ping(seconds)
	endsAt = math.max(endsAt, os.clock() + (tonumber(seconds) or CONFIG.Duration))
	show(true)
	local mine = endsAt
	task.delay(endsAt - os.clock(), function()
		if endsAt == mine and player:GetAttribute("InCombat") ~= true then
			show(false)
		end
	end)
end

local pingEvent = Instance.new("BindableEvent")
pingEvent.Name = "CombatPing"
pingEvent.Parent = gui
pingEvent.Event:Connect(ping)
local setEvent = Instance.new("BindableEvent")
setEvent.Name = "SetCombat"
setEvent.Parent = gui
setEvent.Event:Connect(function(on)
	if on then
		show(true)
	else
		endsAt = 0
		show(false)
	end
end)
player:GetAttributeChangedSignal("InCombat"):Connect(function()
	if player:GetAttribute("InCombat") == true then
		show(true)
	elseif os.clock() >= endsAt then
		show(false)
	end
end)
if player:GetAttribute("InCombat") == true then
	show(true)
end

if SHOW_TEST_BUTTONS then
	local testGui = Instance.new("ScreenGui")
	testGui.Name = "HorizonCombatTest"
	testGui.ResetOnSpawn = false
	pcall(function()
		testGui.ScreenInsets = Enum.ScreenInsets.DeviceSafeInsets
	end)
	testGui.Parent = playerGui
	local b = Instance.new("TextButton")
	b.Name = "Combat"
	b.AnchorPoint = Vector2.new(0, 0.5)
	b.Position = UDim2.new(0, 12, 0.5, 40)
	b.Size = UDim2.fromOffset(90, 30)
	b.BackgroundColor3 = Color3.fromRGB(16, 21, 19)
	b.BackgroundTransparency = 0.3
	b.Font = CONFIG.Font
	b.TextSize = 20
	b.TextColor3 = Color3.fromRGB(237, 232, 220)
	b.Text = "Combat"
	b.Parent = testGui
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(0, 8)
	c.Parent = b
	b.Activated:Connect(function()
		ping(CONFIG.Duration)
	end)
end
