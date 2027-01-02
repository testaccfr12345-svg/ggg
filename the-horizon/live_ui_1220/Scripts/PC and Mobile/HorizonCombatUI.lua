local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")
local TextService = game:GetService("TextService")

local SHOW_TEST_BUTTONS = false

local CONFIG = {
	Text = "IN COMBAT",
	Font = Enum.Font.PatrickHand,
	TextSize = 24.15,
	LetterSpacing = 2.5,
	SkullIcon = "rbxassetid://118010739512401",
	SkullSize = 18,
	Gap = 5.25,
	Color = Color3.fromRGB(224, 87, 74),
	SkullShadowIcon = "rbxassetid://139491548724328",
	SkullShadowScale = 1.297,
	ShadowDrop = 1,
	ShadowBlur = 3,
	ShadowTransparency = 0.55,
	AboveHotbar = 52,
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
	local ok, shadow = pcall(function()
		local u = Instance.new("UIShadow")
		u.Mode = Enum.ApplyShadowMode.Text
		u.Color = Color3.new(0, 0, 0)
		u.Offset = UDim2.fromOffset(0, CONFIG.ShadowDrop)
		u.BlurRadius = UDim.new(0, CONFIG.ShadowBlur)
		u.Transparency = 1
		u.Parent = t
		return u
	end)
	if ok and shadow then
		table.insert(parts, { inst = shadow, prop = "Transparency", on = CONFIG.ShadowTransparency })
	end
end
local function addSkull(x, shadow)
	local i = Instance.new("ImageLabel")
	i.Name = shadow and "SkullShadow" or "Skull"
	i.BackgroundTransparency = 1
	i.Image = shadow and CONFIG.SkullShadowIcon or CONFIG.SkullIcon
	i.ImageColor3 = shadow and Color3.new(0, 0, 0) or CONFIG.Color
	i.ImageTransparency = 1
	i.ScaleType = Enum.ScaleType.Fit
	local size = shadow and CONFIG.SkullSize * CONFIG.SkullShadowScale or CONFIG.SkullSize
	i.AnchorPoint = Vector2.new(0.5, 0.5)
	i.Position = UDim2.new(0, x + CONFIG.SkullSize / 2, 0.5, shadow and CONFIG.ShadowDrop or 0)
	i.Size = UDim2.fromOffset(size, size)
	i.ZIndex = shadow and 1 or 2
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
	addSkull(x, true)
	addSkull(x, false)
	x += CONFIG.SkullSize
	holder.Size = UDim2.fromOffset(x, math.max(CONFIG.TextSize, CONFIG.SkullSize))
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
local promptGui
local function promptTop()
	promptGui = promptGui and promptGui.Parent and promptGui or playerGui:FindFirstChild("HorizonInteractionPrompt")
	local area = promptGui and promptGui:FindFirstChild("SafeArea")
	local top
	for _, s in ipairs(area and area:GetChildren() or {}) do
		if s:IsA("GuiObject") and s.Visible and s.AbsoluteSize.Y > 0 then
			local y = s.AbsolutePosition.Y - gui.AbsolutePosition.Y
			top = top and math.min(top, y) or y
		end
	end
	return top
end
topY = function()
	local k = scale.Scale
	local h = holder.Size.Y.Offset * k / 2
	local hb = findHotbar()
	local y = gui.AbsoluteSize.Y - CONFIG.FallbackBottom * k - h
	if hb and hb.Visible and hb.AbsoluteSize.Y > 0 then
		y = hb.AbsolutePosition.Y - gui.AbsolutePosition.Y - CONFIG.AboveHotbar * k - h
	end
	local top = promptTop()
	if top and y + h > top - 14 * k then
		y = top - 14 * k - h
	end
	return y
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
local lifted
task.spawn(function()
	while true do
		task.wait(0.1)
		if shown and holder.Visible then
			local y = topY()
			if not lifted or math.abs(y - lifted) > 1 then
				lifted = y
				TweenService:Create(holder, TweenInfo.new(0.18, Enum.EasingStyle.Quint, Enum.EasingDirection.Out), { Position = UDim2.new(0.5, 0, 0, y) }):Play()
			end
		else
			lifted = nil
		end
	end
end)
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
local function fromUntil()
	local left = (tonumber(player:GetAttribute("CombatUntil")) or 0) - workspace:GetServerTimeNow()
	if left > 0 then
		ping(left)
	else
		endsAt = 0
		show(false)
	end
end
player:GetAttributeChangedSignal("CombatUntil"):Connect(fromUntil)
fromUntil()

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
