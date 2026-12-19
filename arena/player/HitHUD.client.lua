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
local RIM = Color3.fromRGB(190, 200, 175)
local INK = Color3.fromRGB(222, 226, 212)
local ICONS = {
	Run = "rbxassetid://83186946157480",
	Crouch = "rbxassetid://96556375173182",
	Jump = "rbxassetid://113162045466335",
	Reload = "rbxassetid://131760245971668",
}
local ICON_SIZE = { Run = 0.4, Crouch = 0.4, Jump = 0.4, Reload = 0.37, Fire = 0.4 }
local LAYOUT = {
	Jump = { right = 48, bottom = 46, d = 70, label = "JUMP", text = 9 },
	Run = { right = 67, bottom = 133, d = 58, label = "RUN", text = 8 },
	Crouch = { right = 124, bottom = 28, d = 54, label = "CROUCH", text = 8 },
	Fire = { right = 196, bottom = 112, d = 86, label = "FIRE", text = 9 },
	Reload = { right = 67, bottom = 214, d = 50, label = "RELOAD", text = 8 },
}
local PRESS = TweenInfo.new(0.08, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)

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

local function bullet(parent)
	local box = new("Frame", parent, { Name = "Icon", BackgroundTransparency = 1, LayoutOrder = 1 })
	local function part(x, y, w, h, round)
		local f = new("Frame", box, {
			BackgroundColor3 = Color3.new(1, 1, 1),
			BorderSizePixel = 0,
			Position = UDim2.fromScale(x / 24, y / 24),
			Size = UDim2.fromScale(w / 24, h / 24),
		})
		new("UICorner", f, { CornerRadius = round and UDim.new(0.5, 0) or UDim.new(0, 1) })
		return f
	end
	part(9.1, 1.8, 5.8, 8.2, true)
	part(9.1, 6, 5.8, 4, false)
	part(9.1, 11.2, 5.8, 7.6, false)
	part(8.4, 19.6, 7.2, 2.4, false)
	return box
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
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.new(1, -spot.right, 1, -spot.bottom),
		Size = UDim2.fromOffset(d, d),
		BackgroundColor3 = fire and RED or FILL,
		BackgroundTransparency = fire and 0 or 0.5,
		BorderSizePixel = 0,
	})
	new("UICorner", b, { CornerRadius = UDim.new(0.5, 0) })
	local stroke = new("UIStroke", b, {
		Color = RIM,
		Transparency = fire and 1 or 0.55,
		Thickness = 1,
		ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
	})
	local scale = new("UIScale", b, {})
	local content = new("Frame", b, { Name = "Content", BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1) })
	new("UIListLayout", content, {
		FillDirection = Enum.FillDirection.Vertical,
		HorizontalAlignment = Enum.HorizontalAlignment.Center,
		VerticalAlignment = Enum.VerticalAlignment.Center,
		SortOrder = Enum.SortOrder.LayoutOrder,
		Padding = UDim.new(0, 3),
	})
	local icon
	if fire then
		icon = bullet(content)
	else
		icon = new("ImageLabel", content, {
			Name = "Icon",
			LayoutOrder = 1,
			BackgroundTransparency = 1,
			Image = ICONS[name],
			ImageColor3 = INK,
			ImageTransparency = 0.08,
			ScaleType = Enum.ScaleType.Fit,
		})
	end
	local isz = math.floor(d * ICON_SIZE[name] + 0.5)
	icon.Size = UDim2.fromOffset(isz, isz)
	local _, _, paint = tracked(content, "Label", spot.label, spot.text, Enum.FontWeight.SemiBold, fire and Color3.new(1, 1, 1) or INK, spot.text >= 9 and 2 or 1, 2)
	if not fire then
		paint(INK, 0.22)
	end
	local t = { button = b, stroke = stroke, scale = scale, icon = icon, paint = paint, fire = fire }
	buttons[name] = t
	return t
end

for _, n in { "Jump", "Run", "Crouch", "Fire", "Reload" } do
	makeButton(n)
end

local function pressLook(t, on)
	TweenService:Create(t.scale, PRESS, { Scale = on and 0.95 or 1 }):Play()
	if not t.fire then
		TweenService:Create(t.button, PRESS, { BackgroundTransparency = on and 0.4 or 0.5 }):Play()
	end
end

local function activeLook(t, on)
	t.stroke.Color = on and RED or RIM
	t.stroke.Thickness = on and 1.5 or 1
	t.stroke.Transparency = on and 0 or 0.55
	if t.icon:IsA("ImageLabel") then
		t.icon.ImageColor3 = on and RED or INK
		t.icon.ImageTransparency = on and 0 or 0.08
	end
	t.paint(on and RED or INK, on and 0 or 0.22)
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
releases.Run = hold("Run", function()
	local on = not (player:GetAttribute("Sprint") == true)
	if on then
		player:SetAttribute("Crouch", false)
	end
	player:SetAttribute("Sprint", on)
end)
releases.Crouch = hold("Crouch", function()
	player:SetAttribute("Crouch", not (player:GetAttribute("Crouch") == true))
end)

UIS.InputEnded:Connect(function(i)
	for name, input in held do
		if input == i then
			releases[name]()
		end
	end
end)

RunService.Heartbeat:Connect(function()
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
