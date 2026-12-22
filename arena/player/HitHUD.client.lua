local Players = game:GetService("Players")
local UIS = game:GetService("UserInputService")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local player = Players.LocalPlayer
local pg = player:WaitForChild("PlayerGui")

local W = Color3.fromRGB(233, 230, 225)
local RED = Color3.fromRGB(216, 69, 42)
local GREY = Color3.fromRGB(143, 138, 131)
local FILL = Color3.fromRGB(28, 32, 28)
local ICONS = {
	Run = "rbxassetid://126835466659325",
	Crouch = "rbxassetid://134293526104722",
	Jump = "rbxassetid://136453091126775",
	Reload = "rbxassetid://78260709949321",
	Fire = "rbxassetid://87957337954711",
	Inspect = "rbxassetid://0",
}
local ICON_K = { Run = 0.42, Crouch = 0.42, Jump = 0.36, Reload = 0.38, Fire = 0.42, Inspect = 0.44 }
local ICON_RECT = {
	Run = { 75, 38, 369, 442 },
	Crouch = { 132, 49, 252, 422 },
	Jump = { 81, 92, 350, 350 },
	Reload = { 40, 40, 432, 432 },
	Fire = { 173, 32, 166, 444 },
	Inspect = { 24, 96, 464, 320 },
}
local LAYOUT = {
	Jump = { right = 48, bottom = 46, d = 64, label = "JUMP", text = 9 },
	Run = { right = 67, bottom = 133, d = 56, label = "RUN", text = 8 },
	Crouch = { right = 124, bottom = 35, d = 56, label = "CROUCH", text = 8 },
	Fire = { right = 196, bottom = 112, d = 74, label = "FIRE", text = 10 },
	Reload = { right = 67, bottom = 214, d = 52, label = "RELOAD", text = 8 },
	Inspect = { right = 67, bottom = 283, d = 44, label = "INSPECT", text = 7 },
}
local PRESS_ON = TweenInfo.new(0.06, Enum.EasingStyle.Sine, Enum.EasingDirection.Out)
local PRESS_OFF = TweenInfo.new(0.16, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut)

local function osw(weight)
	return Font.new("rbxasset://fonts/families/Oswald.json", weight)
end

local function new(class, parent, props)
	local o = Instance.new(class)
	for k, v in props do
		o[k] = v
	end
	o.Parent = parent
	return o
end

local function tracked(parent, name, text, size, weight, color, gap, order)
	local f = new("Frame", parent, {
		Name = name,
		BackgroundTransparency = 1,
		AutomaticSize = Enum.AutomaticSize.X,
		Size = UDim2.fromOffset(0, size),
		LayoutOrder = order or 0,
	})
	new("UIListLayout", f, {
		FillDirection = Enum.FillDirection.Horizontal,
		HorizontalAlignment = Enum.HorizontalAlignment.Center,
		VerticalAlignment = Enum.VerticalAlignment.Center,
		Padding = UDim.new(0, gap),
		SortOrder = Enum.SortOrder.LayoutOrder,
	})
	local letters = {}
	local function set(t)
		for _, l in letters do
			l:Destroy()
		end
		table.clear(letters)
		for i = 1, #t do
			local ch = t:sub(i, i)
			table.insert(letters, new("TextLabel", f, {
				Name = "L" .. i,
				LayoutOrder = i,
				BackgroundTransparency = 1,
				AutomaticSize = Enum.AutomaticSize.X,
				Size = UDim2.fromOffset(0, size),
				Text = ch == " " and "\u{00A0}" or ch,
				FontFace = osw(weight),
				TextSize = size,
				TextColor3 = color,
			}))
		end
	end
	set(text)
	local function paint(c, t)
		for _, l in letters do
			l.TextColor3 = c
			l.TextTransparency = t or 0
		end
	end
	return f, set, paint
end

local gui = new("ScreenGui", pg, {
	Name = "HitHUD",
	ResetOnSpawn = false,
	ScreenInsets = Enum.ScreenInsets.DeviceSafeInsets,
	DisplayOrder = 5,
})
local fireDown = new("BindableEvent", gui, { Name = "FireDown" })
local fireUp = new("BindableEvent", gui, { Name = "FireUp" })
local reloadEv = new("BindableEvent", gui, { Name = "ReloadPressed" })
local inspectEv = new("BindableEvent", gui, { Name = "InspectPressed" })

local ammo = new("Frame", gui, {
	Name = "Ammo",
	Visible = false,
	BackgroundTransparency = 1,
	AnchorPoint = Vector2.new(1, 0),
	Position = UDim2.new(1, -14, 0, 18),
	Size = UDim2.fromOffset(160, 70),
})
new("UIListLayout", ammo, {
	FillDirection = Enum.FillDirection.Vertical,
	HorizontalAlignment = Enum.HorizontalAlignment.Right,
	SortOrder = Enum.SortOrder.LayoutOrder,
	Padding = UDim.new(0, 2),
})
local _, setGunName = tracked(ammo, "Gun", "", 9, Enum.FontWeight.SemiBold, GREY, 2, 1)
local row = new("Frame", ammo, {
	Name = "Count",
	LayoutOrder = 2,
	BackgroundTransparency = 1,
	AutomaticSize = Enum.AutomaticSize.X,
	Size = UDim2.fromOffset(0, 42),
})
new("UIListLayout", row, {
	FillDirection = Enum.FillDirection.Horizontal,
	HorizontalAlignment = Enum.HorizontalAlignment.Right,
	VerticalAlignment = Enum.VerticalAlignment.Bottom,
	SortOrder = Enum.SortOrder.LayoutOrder,
	Padding = UDim.new(0, 5),
})
local count = new("TextLabel", row, {
	Name = "Mag",
	LayoutOrder = 1,
	BackgroundTransparency = 1,
	AutomaticSize = Enum.AutomaticSize.X,
	Size = UDim2.fromOffset(0, 42),
	FontFace = osw(Enum.FontWeight.Bold),
	TextSize = 40,
	TextColor3 = W,
	Text = "0",
})
local reserve = new("TextLabel", row, {
	Name = "Reserve",
	LayoutOrder = 2,
	BackgroundTransparency = 1,
	AutomaticSize = Enum.AutomaticSize.X,
	Size = UDim2.fromOffset(0, 24),
	FontFace = osw(Enum.FontWeight.SemiBold),
	TextSize = 16,
	TextColor3 = GREY,
	Text = "/ 0",
})
local line = new("Frame", ammo, {
	Name = "Line",
	LayoutOrder = 3,
	BackgroundColor3 = Color3.new(1, 1, 1),
	BackgroundTransparency = 0.88,
	BorderSizePixel = 0,
	Size = UDim2.fromOffset(110, 2),
})
local fill = new("Frame", line, { Name = "Fill", BackgroundColor3 = RED, BorderSizePixel = 0, Size = UDim2.fromScale(1, 1) })
local tick = new("Frame", line, {
	Name = "Tick",
	BackgroundColor3 = RED,
	BorderSizePixel = 0,
	AnchorPoint = Vector2.new(0.5, 0.5),
	Position = UDim2.fromScale(1, 0.5),
	Size = UDim2.fromOffset(5, 6),
})
new("UICorner", tick, { CornerRadius = UDim.new(0, 1) })

local function showAmmo()
	local name = player:GetAttribute("GunName")
	ammo.Visible = name ~= nil
	if not name then
		return
	end
	setGunName(string.upper(name))
	local a = player:GetAttribute("Ammo") or 0
	local r = player:GetAttribute("AmmoReserve") or 0
	local m = math.max(1, player:GetAttribute("AmmoMax") or 1)
	count.Text = tostring(a)
	reserve.Text = "/ " .. tostring(r)
	local u = math.clamp(a / m, 0, 1)
	fill.Size = UDim2.fromScale(u, 1)
	tick.Position = UDim2.fromScale(u, 0.5)
	tick.Visible = u > 0
end
for _, k in { "GunName", "Ammo", "AmmoReserve", "AmmoMax" } do
	player:GetAttributeChangedSignal(k):Connect(showAmmo)
end
showAmmo()

if not UIS.TouchEnabled then
	return
end

local buttons = {}
local function makeButton(name)
	local spot = LAYOUT[name]
	local d = spot.d
	local fire = name == "Fire"
	local b = new("TextButton", gui, {
		Name = name,
		Text = "",
		AutoButtonColor = false,
		Active = true,
		AnchorPoint = Vector2.new(0, 0),
		Size = UDim2.fromOffset(d, d),
		BackgroundColor3 = fire and RED or FILL,
		BackgroundTransparency = fire and 0 or 0.5,
		BorderSizePixel = 0,
	})
	new("UICorner", b, { CornerRadius = UDim.new(0.5, 0) })
	local stroke = new("UIStroke", b, {
		Color = Color3.new(1, 1, 1),
		Transparency = fire and 0.25 or 0.4,
		Thickness = 1,
		ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
	})
	pcall(function()
		stroke.BorderStrokePosition = Enum.BorderStrokePosition.Inner
	end)
	local content = new("Frame", b, { Name = "Content", BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1) })
	new("UIListLayout", content, {
		FillDirection = Enum.FillDirection.Vertical,
		HorizontalAlignment = Enum.HorizontalAlignment.Center,
		VerticalAlignment = Enum.VerticalAlignment.Center,
		SortOrder = Enum.SortOrder.LayoutOrder,
		Padding = UDim.new(0, 3),
	})
	local icon = new("ImageLabel", content, {
		Name = "Icon",
		LayoutOrder = 1,
		BackgroundTransparency = 1,
		Image = ICONS[name],
		ImageColor3 = Color3.new(1, 1, 1),
		ImageTransparency = 0,
		ScaleType = Enum.ScaleType.Fit,
	})
	local r = ICON_RECT[name]
	icon.ImageRectOffset = Vector2.new(r[1], r[2])
	icon.ImageRectSize = Vector2.new(r[3], r[4])
	local isz = math.floor(d * ICON_K[name] + 0.5)
	icon.Size = UDim2.fromOffset(isz, isz)
	local _, _, paint = tracked(content, "Label", spot.label, spot.text, Enum.FontWeight.SemiBold, Color3.new(1, 1, 1), 1, 2)
	local t = { button = b, stroke = stroke, icon = icon, paint = paint, fire = fire }
	buttons[name] = t
	return t
end

for _, n in { "Jump", "Run", "Crouch", "Fire", "Reload", "Inspect" } do
	makeButton(n)
end

local function placeButtons()
	local size = gui.AbsoluteSize
	for name, t in buttons do
		local spot = LAYOUT[name]
		local x = math.floor(size.X - spot.right - spot.d / 2 + 0.5)
		local y = math.floor(size.Y - spot.bottom - spot.d / 2 + 0.5)
		t.button.Position = UDim2.fromOffset(x, y)
	end
end
gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(placeButtons)
placeButtons()

local function outline(t)
	local base = t.fire and 0.25 or 0.4
	local bright = t.pressed or t.active
	TweenService:Create(t.stroke, bright and PRESS_ON or PRESS_OFF, { Transparency = bright and 0 or base }):Play()
end

local function pressLook(t, on)
	t.pressed = on
	outline(t)
end

local function activeLook(t, on)
	t.active = on
	outline(t)
end

local held = {}
local function hold(name, onDown, onUp)
	local t = buttons[name]
	t.button.InputBegan:Connect(function(i)
		if i.UserInputType ~= Enum.UserInputType.Touch or held[name] then
			return
		end
		held[name] = i
		pressLook(t, true)
		onDown()
	end)
	return function()
		if held[name] then
			held[name] = nil
			pressLook(t, false)
			if onUp then
				onUp()
			end
		end
	end
end

local releases = {}
releases.Jump = hold("Jump", function() end)
releases.Fire = hold("Fire", function()
	fireDown:Fire()
end, function()
	fireUp:Fire()
end)
releases.Reload = hold("Reload", function()
	reloadEv:Fire()
end)
releases.Inspect = hold("Inspect", function()
	inspectEv:Fire()
end)
releases.Run = hold("Run", function()
	player:SetAttribute("Crouch", false)
	player:SetAttribute("Sprint", true)
end, function()
	player:SetAttribute("Sprint", false)
end)
releases.Crouch = hold("Crouch", function()
	player:SetAttribute("Sprint", false)
	player:SetAttribute("Crouch", true)
end, function()
	player:SetAttribute("Crouch", false)
end)

UIS.InputEnded:Connect(function(i)
	for name, input in held do
		if input == i then
			releases[name]()
		end
	end
end)

RunService.Heartbeat:Connect(function()
	if held.Run and player:GetAttribute("Sprint") ~= true then
		player:SetAttribute("Sprint", true)
	end
	if held.Crouch and player:GetAttribute("Crouch") ~= true then
		player:SetAttribute("Crouch", true)
	end
	if held.Jump then
		local c = player.Character
		local h = c and c:FindFirstChildOfClass("Humanoid")
		if h then
			h.Jump = true
		end
	end
end)

local function showStates()
	activeLook(buttons.Run, player:GetAttribute("Sprint") == true)
	activeLook(buttons.Crouch, player:GetAttribute("Crouch") == true)
end
player:GetAttributeChangedSignal("Sprint"):Connect(showStates)
player:GetAttributeChangedSignal("Crouch"):Connect(showStates)
showStates()

local function showGunButtons()
	local on = player:GetAttribute("GunName") ~= nil
	buttons.Fire.button.Visible = on
	buttons.Reload.button.Visible = on
	buttons.Inspect.button.Visible = on
	if not on then
		releases.Fire()
		releases.Reload()
	end
end
player:GetAttributeChangedSignal("GunName"):Connect(showGunButtons)
showGunButtons()

local nativeJump
local function hideNative()
	if nativeJump and nativeJump.Visible then
		nativeJump.Visible = false
	end
end
task.spawn(function()
	while not nativeJump do
		local tg = pg:FindFirstChild("TouchGui")
		nativeJump = tg and tg:FindFirstChild("JumpButton", true)
		if not nativeJump then
			task.wait(0.5)
		end
	end
	nativeJump:GetPropertyChangedSignal("Visible"):Connect(hideNative)
	hideNative()
end)
