local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local TweenService = game:GetService("TweenService")
local GuiService = game:GetService("GuiService")
local Lighting = game:GetService("Lighting")

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")

local CONFIG = {
	ShowTest = true,
	MaxPins = 10,
	NameMax = 20,
	Range = 300,
	FontScale = 1.354,
	Font = Enum.Font.PatrickHand,
	Text = Color3.fromRGB(237, 232, 220),
	Panel = Color3.fromRGB(16, 21, 19),
	Accent = Color3.fromRGB(233, 185, 73),
	Dark = Color3.fromRGB(27, 26, 20),
	Red = Color3.fromRGB(244, 164, 151),
	RedIcon = Color3.fromRGB(240, 148, 138),
	DimColor = Color3.fromRGB(12, 11, 6),
	PanelTransparency = 0.32,
	DimTransparency = 0.16,
	BlurSize = 12,
	Colors = {
		Color3.fromRGB(233, 185, 73),
		Color3.fromRGB(126, 200, 238),
		Color3.fromRGB(154, 212, 136),
		Color3.fromRGB(232, 133, 122),
		Color3.fromRGB(194, 168, 238),
		Color3.fromRGB(237, 232, 220),
	},
	Icons = {
		Pins = "rbxassetid://76947395101661",
		Drop = "rbxassetid://119656993543070",
		Eye = "rbxassetid://124247173941479",
		EyeOff = "rbxassetid://130681082026071",
		Edit = "rbxassetid://121904159882271",
		Delete = "rbxassetid://110363980848113",
		Plus = "rbxassetid://125977219594497",
		Close = "rbxassetid://92823476806948",
		Arrow = "rbxassetid://128158067063257",
		Haze = "rbxassetid://124518107594960",
	},
	Bar = { W = 300, Span = 300 / 3.6, Top = 4 },
	Window = { Tile = Vector2.new(100, 72), Gap = 6, Cols = 3, Pad = 10 },
}

local PinHooks = {}
local S = { pins = {}, nextId = 1, holding = false, barOn = true, barA = 1, open = nil, heading = -999, aimOk = false, aimPos = nil, edit = nil, color = 2, touchBefore = nil }
local UI = {}
local K = {}

local touch = UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled

function K.new(className, props, parent)
	local o = Instance.new(className)
	for k, v in pairs(props or {}) do
		o[k] = v
	end
	o.Parent = parent
	return o
end

function K.corner(o, r)
	return K.new("UICorner", { CornerRadius = typeof(r) == "UDim" and r or UDim.new(0, r) }, o)
end

function K.stroke(o, color, t, th)
	local s = K.new("UIStroke", { Color = color, Transparency = t, Thickness = th or 1, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, o)
	return s
end

function K.text(parent, px, props)
	local t = K.new("TextLabel", {
		BackgroundTransparency = 1,
		Font = CONFIG.Font,
		TextSize = math.floor(px * CONFIG.FontScale + 0.5),
		TextColor3 = CONFIG.Text,
		TextXAlignment = Enum.TextXAlignment.Left,
	}, parent)
	for k, v in pairs(props or {}) do
		t[k] = v
	end
	return t
end

function K.image(parent, id, size, props)
	local i = K.new("ImageLabel", { BackgroundTransparency = 1, Image = id, Size = UDim2.fromOffset(size, size), ScaleType = Enum.ScaleType.Fit }, parent)
	for k, v in pairs(props or {}) do
		i[k] = v
	end
	return i
end

function K.dist(d)
	if d >= 1000 then
		return string.format("%.1fk studs", d / 1000)
	end
	return string.format("%d studs", math.floor(d + 0.5))
end

function K.root()
	local c = player.Character
	return c and c:FindFirstChild("HumanoidRootPart")
end

function K.bearing(v)
	return (math.deg(math.atan2(v.X, -v.Z)) + 360) % 360
end

function K.wrap(a)
	return (a + 180) % 360 - 180
end

function PinHooks.GetPins()
	return S.pins
end
function PinHooks.AddPin(pos, name, color) end
function PinHooks.EditPin(id, name, color) end
function PinHooks.DeletePin(id) end
function PinHooks.SetVisible(id, visible) end

UI.gui = K.new("ScreenGui", { Name = "HorizonPins", ResetOnSpawn = false, IgnoreGuiInset = true, DisplayOrder = 12, ZIndexBehavior = Enum.ZIndexBehavior.Sibling }, playerGui)
pcall(function()
	UI.gui.ScreenInsets = Enum.ScreenInsets.None
end)
UI.barHolder = K.new("Frame", { Name = "CompassBar", AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.fromScale(0.5, 0), Size = UDim2.fromOffset(896, 70), BackgroundTransparency = 1, Visible = false }, UI.gui)
UI.barFit = K.new("UIScale", {}, UI.barHolder)
UI.stage = K.new("Frame", { Name = "Stage", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(896, 414), BackgroundTransparency = 1 }, UI.gui)
UI.fit = K.new("UIScale", {}, UI.stage)
UI.dim = K.new("TextButton", { Name = "Dim", Text = "", AutoButtonColor = false, Modal = true, Size = UDim2.fromScale(1, 1), BackgroundColor3 = CONFIG.DimColor, BackgroundTransparency = 1, BorderSizePixel = 0, Visible = false, ZIndex = 0 }, UI.gui)
UI.blur = K.new("BlurEffect", { Name = "HorizonPinsBlur", Size = 0, Enabled = false }, Lighting)

function K.fit()
	local s = UI.gui.AbsoluteSize
	if s.X < 1 then
		return
	end
	local k = math.min(s.Y / 414, s.X / 480)
	UI.fit.Scale = k
	UI.barFit.Scale = k
end
UI.gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(K.fit)
K.fit()

local BAR = CONFIG.Bar
UI.bar = { labels = {}, pins = {} }
UI.barHaze = K.image(UI.barHolder, CONFIG.Icons.Haze, 0, { Name = "Haze", AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.fromOffset(448, BAR.Top - 22), Size = UDim2.fromOffset(BAR.W + 60, 66), ImageColor3 = Color3.new(0, 0, 0), ImageTransparency = 0.84, ScaleType = Enum.ScaleType.Stretch })
for a = 0, 345, 15 do
	local L = ({ [0] = "N", [90] = "E", [180] = "S", [270] = "W" })[a]
	local o
	if L then
		o = K.text(UI.barHolder, 21, { Text = L, AnchorPoint = Vector2.new(0.5, 0), Size = UDim2.fromOffset(30, 22), Position = UDim2.fromOffset(448, BAR.Top + 1), TextXAlignment = Enum.TextXAlignment.Center })
	elseif a % 45 == 0 then
		o = K.new("Frame", { AnchorPoint = Vector2.new(0.5, 0), Size = UDim2.fromOffset(1.5, 10), Position = UDim2.fromOffset(448, BAR.Top + 6), BackgroundColor3 = CONFIG.Text, BackgroundTransparency = 0.3, BorderSizePixel = 0 }, UI.barHolder)
		K.corner(o, 1)
	else
		o = K.text(UI.barHolder, 14, { Text = tostring(a), AnchorPoint = Vector2.new(0.5, 0), Size = UDim2.fromOffset(30, 15), Position = UDim2.fromOffset(448, BAR.Top + 5), TextXAlignment = Enum.TextXAlignment.Center })
	end
	table.insert(UI.bar.labels, { o = o, a = a, base = o:IsA("TextLabel") and (L and 0 or 0.15) or 0.3 })
end
UI.barArrow = K.image(UI.barHolder, CONFIG.Icons.Arrow, 9, { Name = "Arrow", AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.fromOffset(448, BAR.Top - 3), ImageColor3 = CONFIG.Accent })
UI.bearing = K.text(UI.barHolder, 17, { Name = "Bearing", Text = "0", AnchorPoint = Vector2.new(0.5, 0), Size = UDim2.fromOffset(40, 20), Position = UDim2.fromOffset(448, BAR.Top + 4), TextXAlignment = Enum.TextXAlignment.Center, TextColor3 = CONFIG.Accent })

function K.edgeRight(gui, name)
	local g = playerGui:FindFirstChild(gui)
	local o = g and g.Enabled and g:FindFirstChild(name, true)
	if o and o:IsA("GuiObject") and o.Visible and o.AbsoluteSize.X > 0 then
		return o.AbsolutePosition.X + o.AbsoluteSize.X
	end
end

function K.edgeLeft(gui, name)
	local g = playerGui:FindFirstChild(gui)
	local o = g and g.Enabled and g:FindFirstChild(name, true)
	if o and o:IsA("GuiObject") and o.Visible and o.AbsoluteSize.X > 0 then
		return o.AbsolutePosition.X
	end
end

function K.layoutBar()
	local k = math.max(UI.barFit.Scale, 0.01)
	local origin = UI.gui.AbsolutePosition.X
	local screenW = UI.gui.AbsoluteSize.X
	local left = GuiService.TopbarInset.Min.X + origin
	for _, r in ipairs({ K.edgeRight("HorizonPlayerList", "PlayersButton"), K.edgeRight("HorizonSettingsGear", "SettingsButton"), K.edgeRight("HorizonPCSettingsGear", "SettingsButton") }) do
		left = math.max(left, r)
	end
	local right = K.edgeLeft("HorizonFps", "Haze") or (origin + screenW)
	local margin = 10 * k
	local cx = origin + screenW / 2
	local half = math.min(cx - left, right - cx) - margin
	local w = math.floor(math.clamp(half * 2 / k - 70, 0, 340))
	local y = 0
	if w < 120 then
		cx = (left + right) / 2
		w = math.floor(math.clamp((right - left - 2 * margin) / k - 70, 0, 340))
		if w < 120 then
			cx = origin + screenW / 2
			w = 300
			y = GuiService.TopbarInset.Max.Y + 2 - (UI.gui.AbsolutePosition.Y + GuiService:GetGuiInset().Y)
		end
	end
	if w ~= BAR.W or cx ~= S.barX or y ~= S.barY then
		BAR.W = w
		BAR.Span = w / 3.6
		S.barX, S.barY = cx, y
		UI.barHolder.Position = UDim2.fromOffset(cx - origin, math.max(0, y))
		UI.barHaze.Size = UDim2.fromOffset(w + 60, 66)
		K.updateBar(true)
	end
end

function K.barPin(i)
	local e = UI.bar.pins[i]
	if e then
		return e
	end
	local f = K.new("Frame", { AnchorPoint = Vector2.new(0.5, 0), Size = UDim2.fromOffset(90, 32), BackgroundTransparency = 1 }, UI.barHolder)
	local drop = K.image(f, CONFIG.Icons.Drop, 14, { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 0) })
	local name = K.text(f, 12, { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 16), Size = UDim2.fromOffset(70, 13), TextXAlignment = Enum.TextXAlignment.Center, TextTruncate = Enum.TextTruncate.AtEnd })
	e = { f = f, drop = drop, name = name }
	UI.bar.pins[i] = e
	return e
end

function K.updateBar(force)
	local cam = workspace.CurrentCamera
	if not cam then
		return
	end
	local h = K.bearing(cam.CFrame.LookVector)
	if not force and math.abs(K.wrap(h - S.heading)) < 0.15 then
		return
	end
	S.heading = h
	local half = BAR.Span / 2
	for _, l in ipairs(UI.bar.labels) do
		local rel = K.wrap(l.a - h)
		local show = math.abs(rel) <= half
		l.o.Visible = show
		if show then
			local dx = rel / BAR.Span * BAR.W
			l.o.Position = UDim2.fromOffset(448 + dx, l.o.Position.Y.Offset)
			local k = math.max(UI.barFit.Scale, 0.01)
			local hw = l.o:IsA("TextLabel") and l.o.TextBounds.X / 2 / k or 1
			local gap = math.abs(dx) - hw - UI.bearing.TextBounds.X / 2 / k
			local cover = math.clamp(1 - (gap - 1) / 6, 0, 1)
			local fade = math.max(1 - math.clamp(1 - (math.abs(rel) / half) ^ 4, 0, 1), cover)
			local t = 1 - (1 - (l.base + (1 - l.base) * fade)) * S.barA
			if l.o:IsA("TextLabel") then
				l.o.TextTransparency = t
			else
				l.o.BackgroundTransparency = t
			end
		end
	end
	UI.bearing.Text = tostring(math.floor(h + 0.5) % 360)
	UI.bearing.TextTransparency = 1 - S.barA
	UI.barArrow.ImageTransparency = 1 - S.barA
	UI.barHaze.ImageTransparency = 1 - 0.16 * S.barA
	local root = K.root()
	local n = 0
	local order = {}
	for _, p in ipairs(S.pins) do
		if p.visible and root then
			table.insert(order, { p = p, d = (p.pos - root.Position).Magnitude })
		end
	end
	table.sort(order, function(a, b)
		return a.d < b.d
	end)
	local taken = {}
	for _, it in ipairs(order) do
		local p = it.p
		do
			n += 1
			local e = K.barPin(n)
			local raw = K.wrap(K.bearing(p.pos - root.Position) - h)
			local off = math.abs(raw) > half
			local rel = math.clamp(raw, -half, half)
			local dim = math.clamp((math.abs(raw) - (half - 14)) / 14, 0, 1) * 0.5
			e.f.Visible = true
			e.f.Position = UDim2.fromOffset(448 + rel / BAR.Span * BAR.W, BAR.Top + 26)
			e.drop.ImageColor3 = CONFIG.Colors[p.color] or CONFIG.Text
			e.drop.ImageTransparency = 1 - (1 - dim) * S.barA
			e.name.Text = (off and raw < 0 and "‹" or "") .. p.name .. (off and raw > 0 and "›" or "")
			e.name.TextTransparency = 1 - (1 - dim) * S.barA
			local x = e.f.Position.X.Offset
			local clash = false
			for _, tx in ipairs(taken) do
				if math.abs(tx - x) < 50 then
					clash = true
				end
			end
			e.name.Visible = not clash
			if not clash then
				table.insert(taken, x)
			end
		end
	end
	for i = n + 1, #UI.bar.pins do
		UI.bar.pins[i].f.Visible = false
	end
end

UI.btnGui = K.new("ScreenGui", { Name = "HorizonPinsButton", ResetOnSpawn = false, DisplayOrder = 13, ZIndexBehavior = Enum.ZIndexBehavior.Sibling, Enabled = touch }, playerGui)
pcall(function()
	UI.btnGui.ScreenInsets = Enum.ScreenInsets.DeviceSafeInsets
end)
do
	local b = K.new("TextButton", { Name = "Pins", Text = "", AutoButtonColor = false, AnchorPoint = Vector2.new(0.5, 0.5), Size = UDim2.fromOffset(48, 48), BackgroundColor3 = CONFIG.Panel, BackgroundTransparency = 0.5, BorderSizePixel = 0, Visible = false }, UI.btnGui)
	K.corner(b, UDim.new(0.5, 0))
	local st = K.stroke(b, CONFIG.Text, 0.75, 1)
	pcall(function()
		st.BorderStrokePosition = Enum.BorderStrokePosition.Inner
	end)
	local inner = K.new("Frame", { Name = "Content", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(48, 48), BackgroundTransparency = 1 }, b)
	local fit = K.new("UIScale", {}, inner)
	local top = (48 - (16 + 1 + 11)) / 2
	K.image(inner, CONFIG.Icons.Pins, 16, { Name = "Icon", AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, top), ImageColor3 = Color3.new(1, 1, 1) })
	K.new("TextLabel", { Name = "Label", AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, top + 17), Size = UDim2.new(1, 0, 0, 11), BackgroundTransparency = 1, Font = CONFIG.Font, Text = "Pins", TextSize = 15, TextColor3 = CONFIG.Text }, inner)
	local press = TweenInfo.new(0.1, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
	local hold
	b.InputBegan:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.Touch or input.UserInputType == Enum.UserInputType.MouseButton1 then
			hold = input
			TweenService:Create(b, press, { BackgroundTransparency = 0.46 }):Play()
		end
	end)
	UserInputService.InputEnded:Connect(function(input)
		if input == hold then
			hold = nil
			TweenService:Create(b, press, { BackgroundTransparency = 0.5 }):Play()
		end
	end)
	UI.pinsButton = b
end

function K.placeButton()
	local cx, cy
	local tg = playerGui:FindFirstChild("TouchGui")
	local frame = tg and tg:FindFirstChild("TouchControlFrame")
	local jump = frame and frame:FindFirstChild("JumpButton")
	if jump and jump.AbsoluteSize.X > 0 then
		local p = jump.AbsolutePosition - UI.btnGui.AbsolutePosition
		cx, cy = p.X + jump.AbsoluteSize.X / 2, p.Y + jump.AbsoluteSize.Y / 2
	else
		local v = UI.btnGui.AbsoluteSize
		local small = math.min(v.X, v.Y) <= 500
		local size = small and 70 or 120
		cx, cy = v.X + (small and -95 or -170) + size / 2, v.Y + (small and -90 or -210) + size / 2
	end
	UI.pinsButton.Position = UDim2.fromOffset(cx + 26.5, cy - 131)
end
UI.btnGui:GetPropertyChangedSignal("AbsoluteSize"):Connect(K.placeButton)
task.defer(K.placeButton)

function K.panel(name, w, h)
	local p = K.new("Frame", { Name = name, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(448, 207), Size = UDim2.fromOffset(w, h), BackgroundColor3 = CONFIG.Panel, BackgroundTransparency = CONFIG.PanelTransparency, BorderSizePixel = 0, Visible = false, Active = true }, UI.stage)
	K.corner(p, 15)
	K.new("UIScale", { Name = "Pop" }, p)
	return p
end

function K.iconButton(parent, icon, size, iconSize, color, bg, bgT)
	local b = K.new("ImageButton", { AutoButtonColor = false, Size = UDim2.fromOffset(size, size), BackgroundColor3 = bg or Color3.new(1, 1, 1), BackgroundTransparency = bgT or 0.93, BorderSizePixel = 0, Image = "" }, parent)
	K.corner(b, size >= 30 and UDim.new(0.5, 0) or UDim.new(0, 7))
	local i = K.image(b, icon, iconSize, { Name = "Icon", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), ImageColor3 = color or CONFIG.Text })
	return b, i
end

function K.button(parent, label, w, h, yellow, px)
	local b = K.new("TextButton", { AutoButtonColor = false, Size = UDim2.fromOffset(w, h), BackgroundColor3 = yellow and CONFIG.Accent or Color3.new(1, 1, 1), BackgroundTransparency = yellow and 0 or 0.93, BorderSizePixel = 0, Text = "" }, parent)
	K.corner(b, 12)
	if not yellow then
		K.stroke(b, CONFIG.Text, 0.86, 1)
	end
	local t = K.text(b, px or 18, { Name = "Label", Text = label, Size = UDim2.fromScale(1, 1), TextXAlignment = Enum.TextXAlignment.Center, TextColor3 = yellow and CONFIG.Dark or CONFIG.Text })
	return b, t
end

local WIN = CONFIG.Window
UI.list = K.panel("PinsWindow", WIN.Pad * 2 + WIN.Cols * WIN.Tile.X + (WIN.Cols - 1) * WIN.Gap, 46 + 2 * WIN.Tile.Y + WIN.Gap + WIN.Pad)
K.text(UI.list, 28, { Name = "Title", Text = "Pins", Position = UDim2.fromOffset(14, 4), Size = UDim2.fromOffset(60, 38) })
do
	local pill = K.new("Frame", { Name = "Count", Position = UDim2.fromOffset(68, 15), Size = UDim2.fromOffset(46, 20), BackgroundColor3 = Color3.new(1, 1, 1), BackgroundTransparency = 0.93, BorderSizePixel = 0 }, UI.list)
	K.corner(pill, 9)
	UI.count = K.text(pill, 15, { Text = "0 / 10", Size = UDim2.fromScale(1, 1), TextXAlignment = Enum.TextXAlignment.Center, TextTransparency = 0.25 })
	UI.countPill = pill
end
UI.listClose = K.iconButton(UI.list, CONFIG.Icons.Close, 30, 16)
UI.listClose.AnchorPoint = Vector2.new(1, 0)
UI.listClose.Position = UDim2.new(1, -8, 0, 8)
UI.grid = K.new("ScrollingFrame", { Name = "Grid", Position = UDim2.fromOffset(WIN.Pad, 46), Size = UDim2.fromOffset(WIN.Cols * WIN.Tile.X + (WIN.Cols - 1) * WIN.Gap, 2 * WIN.Tile.Y + WIN.Gap), BackgroundTransparency = 1, BorderSizePixel = 0, ScrollBarThickness = 0, ScrollingDirection = Enum.ScrollingDirection.Y, CanvasSize = UDim2.new(), ElasticBehavior = Enum.ElasticBehavior.Never }, UI.list)
UI.tiles = {}

function K.grad(o)
	local g = K.new("UIGradient", { Name = "EdgeFade", Rotation = 90 }, o)
	return g
end

function K.makeDashes(f, w, h)
	local c = CONFIG.Text
	local list = {}
	for _, a in ipairs({ Vector2.new(0, 0), Vector2.new(1, 0), Vector2.new(1, 1), Vector2.new(0, 1) }) do
		local clip = K.new("Frame", { BackgroundTransparency = 1, ClipsDescendants = true, AnchorPoint = a, Position = UDim2.fromScale(a.X, a.Y), Size = UDim2.fromOffset(6.5, 6.5) }, f)
		local arc = K.new("Frame", { BackgroundTransparency = 1, AnchorPoint = a, Position = UDim2.new(a.X, 2 - 4 * a.X, a.Y, 2 - 4 * a.Y), Size = UDim2.fromOffset(20, 20) }, clip)
		K.corner(arc, 6)
		K.stroke(arc, c, 0.45, 2)
	end
	local function bar(cx, cy, horizontal)
		local d = K.new("Frame", { BorderSizePixel = 0, BackgroundColor3 = c, BackgroundTransparency = 0.45, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(cx, cy), Size = horizontal and UDim2.fromOffset(8, 2) or UDim2.fromOffset(2, 8) }, f)
		K.corner(d, UDim.new(1, 0))
		table.insert(list, d)
	end
	local half = math.pi * 7 / 4
	for _, side in ipairs({ { w, true }, { h, false } }) do
		local seg = side[1] - 16 + half * 2
		local k = math.max(0, math.floor(seg / 15 + 0.5) - 1)
		for j = 1, k do
			local t = 8 + seg * j / (k + 1) - half
			if side[2] then
				bar(t, 1, true)
				bar(t, h - 1, true)
			else
				bar(1, t, false)
				bar(w - 1, t, false)
			end
		end
	end
	return list
end

function K.paintFade()
	local sc = UI.grid
	local viewH = sc.AbsoluteWindowSize.Y
	if viewH < 1 then
		return
	end
	local top = sc.AbsolutePosition.Y
	local canvasH = sc.AbsoluteCanvasSize.Y
	local y = sc.CanvasPosition.Y * (UI.fit.Scale)
	local above = sc.CanvasPosition.Y > 1
	local below = sc.CanvasPosition.Y + sc.AbsoluteWindowSize.Y / UI.fit.Scale < canvasH / UI.fit.Scale - 1
	local band = viewH * 0.38
	for _, t in ipairs(UI.tiles) do
		for _, g in ipairs(t.grads) do
			local o = g.Parent
			if o then
				local y0 = o.AbsolutePosition.Y - top
				local hh = math.max(1, o.AbsoluteSize.Y)
				local kps = {}
				for s = 0, 4 do
					local tt = s / 4
					local yy = y0 + tt * hh
					local a = 0
					if above then
						a = math.max(a, 1 - yy / band)
					end
					if below then
						a = math.max(a, 1 - (viewH - yy) / band)
					end
					table.insert(kps, NumberSequenceKeypoint.new(tt, math.clamp(a, 0, 1) * 0.92))
				end
				g.Transparency = NumberSequence.new(kps)
			end
		end
	end
	return y
end
UI.grid:GetPropertyChangedSignal("CanvasPosition"):Connect(K.paintFade)

function K.tap(parent, pos, size, fn)
	local hit = K.new("TextButton", { Name = "Hit", Text = "", AutoButtonColor = false, BackgroundTransparency = 1, Position = UDim2.fromOffset(pos.X, pos.Y), Size = UDim2.fromOffset(size.X, size.Y), ZIndex = 5 }, parent)
	local last = 0
	local down
	local function fire()
		if os.clock() - last < 0.3 then
			return
		end
		last = os.clock()
		fn()
	end
	hit.Activated:Connect(fire)
	hit.InputBegan:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.Touch then
			down = { input = input, at = os.clock(), pos = Vector2.new(input.Position.X, input.Position.Y) }
		end
	end)
	hit.InputEnded:Connect(function(input)
		if down and input == down.input then
			local moved = (Vector2.new(input.Position.X, input.Position.Y) - down.pos).Magnitude
			if moved < 14 and os.clock() - down.at < 0.5 then
				fire()
			end
			down = nil
		end
	end)
	return hit
end

function K.swapIcon(icon, image, target)
	local out = TweenService:Create(icon, TweenInfo.new(0.1, Enum.EasingStyle.Sine, Enum.EasingDirection.In), { ImageTransparency = 1 })
	out.Completed:Connect(function(state)
		if state ~= Enum.PlaybackState.Completed then
			return
		end
		icon.Image = image
		TweenService:Create(icon, TweenInfo.new(0.12, Enum.EasingStyle.Sine, Enum.EasingDirection.Out), { ImageTransparency = target }):Play()
	end)
	out:Play()
end

function K.buildTiles()
	for _, t in ipairs(UI.tiles) do
		t.f:Destroy()
	end
	UI.tiles = {}
	local items = {}
	for _, p in ipairs(S.pins) do
		table.insert(items, p)
	end
	if #S.pins < CONFIG.MaxPins then
		table.insert(items, "new")
	end
	local T = WIN.Tile
	for i, p in ipairs(items) do
		local x = ((i - 1) % WIN.Cols) * (T.X + WIN.Gap)
		local y = math.floor((i - 1) / WIN.Cols) * (T.Y + WIN.Gap)
		local grads = {}
		local f
		if p == "new" then
			f = K.new("TextButton", { Name = "NewPin", Text = "", AutoButtonColor = false, Position = UDim2.fromOffset(x, y), Size = UDim2.fromOffset(T.X, T.Y), BackgroundTransparency = 1 }, UI.grid)
			for _, d in ipairs(K.makeDashes(f, T.X, T.Y)) do
				table.insert(grads, K.grad(d))
			end
			local plus = K.image(f, CONFIG.Icons.Plus, 20, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 0.5, -10), ImageColor3 = CONFIG.Text })
			local lbl = K.text(f, 16, { Text = "New pin", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 0.5, 12), Size = UDim2.fromOffset(T.X, 20), TextXAlignment = Enum.TextXAlignment.Center, TextTransparency = 0.12 })
			table.insert(grads, K.grad(plus))
			table.insert(grads, K.grad(lbl))
			f.Activated:Connect(function()
				K.startAim()
			end)
		else
			f = K.new("Frame", { Name = "Pin", Position = UDim2.fromOffset(x, y), Size = UDim2.fromOffset(T.X, T.Y), BackgroundColor3 = Color3.new(1, 1, 1), BackgroundTransparency = 0.94, BorderSizePixel = 0 }, UI.grid)
			K.corner(f, 12)
			table.insert(grads, K.grad(f))
			local drop = K.image(f, CONFIG.Icons.Drop, 18, { Position = UDim2.fromOffset(6, 7), ImageColor3 = CONFIG.Colors[p.color] or CONFIG.Text })
			table.insert(grads, K.grad(drop))
			local eye, eyeIcon = K.iconButton(f, p.visible and CONFIG.Icons.Eye or CONFIG.Icons.EyeOff, 24, 15)
			eye.AnchorPoint = Vector2.new(1, 0)
			eye.Position = UDim2.new(1, -33, 0, 6)
			eyeIcon.ImageTransparency = p.visible and 0 or 0.6
			local edit, editIcon = K.iconButton(f, CONFIG.Icons.Edit, 24, 15)
			edit.AnchorPoint = Vector2.new(1, 0)
			edit.Position = UDim2.new(1, -6, 0, 6)
			for _, o in ipairs({ eye, eyeIcon, edit, editIcon }) do
				table.insert(grads, K.grad(o))
			end
			local name = K.text(f, 18, { Text = p.name, Position = UDim2.fromOffset(9, 33), Size = UDim2.fromOffset(T.X - 16, 20), TextTruncate = Enum.TextTruncate.AtEnd })
			local dist = K.text(f, 13, { Name = "Dist", Text = "", Position = UDim2.fromOffset(9, 55), Size = UDim2.fromOffset(T.X - 16, 14), TextTransparency = 0.45 })
			table.insert(grads, K.grad(name))
			table.insert(grads, K.grad(dist))
			K.tap(f, Vector2.new(T.X - 60, 0), Vector2.new(30, 40), function()
				p.visible = not p.visible
				PinHooks.SetVisible(p.id, p.visible)
				K.swapIcon(eyeIcon, p.visible and CONFIG.Icons.Eye or CONFIG.Icons.EyeOff, p.visible and 0 or 0.6)
				K.updateBar(true)
			end)
			K.tap(f, Vector2.new(T.X - 30, 0), Vector2.new(30, 40), function()
				K.openEdit(p)
			end)
			p.distLabel = dist
		end
		table.insert(UI.tiles, { f = f, grads = grads })
	end
	local rows = math.ceil(#items / WIN.Cols)
	UI.grid.CanvasSize = UDim2.fromOffset(0, rows * (T.Y + WIN.Gap) - WIN.Gap)
	UI.count.Text = #S.pins .. " / " .. CONFIG.MaxPins
	UI.countPill.Size = UDim2.fromOffset(#S.pins >= 10 and 52 or 46, 20)
	K.updateDistances()
	task.defer(K.paintFade)
end

function K.updateDistances()
	local root = K.root()
	for _, p in ipairs(S.pins) do
		if p.distLabel and p.distLabel.Parent then
			p.distLabel.Text = root and K.dist((p.pos - root.Position).Magnitude) or ""
		end
	end
end


UI.form = K.panel("PinForm", 320, 196)
do
	local f = UI.form
	UI.formDrop = K.image(f, CONFIG.Icons.Drop, 20, { Position = UDim2.fromOffset(13, 13) })
	UI.formTitle = K.text(f, 26, { Text = "New pin", Position = UDim2.fromOffset(38, 8), Size = UDim2.fromOffset(200, 30) })
	UI.formClose = K.iconButton(f, CONFIG.Icons.Close, 30, 16)
	UI.formClose.AnchorPoint = Vector2.new(1, 0)
	UI.formClose.Position = UDim2.new(1, -10, 0, 10)
	local box = K.new("Frame", { Name = "NameBox", Position = UDim2.fromOffset(12, 52), Size = UDim2.fromOffset(296, 40), BackgroundColor3 = Color3.new(1, 1, 1), BackgroundTransparency = 0.93, BorderSizePixel = 0 }, f)
	K.corner(box, 10)
	K.stroke(box, CONFIG.Text, 0.84, 1)
	UI.input = K.new("TextBox", { Name = "Input", Text = "", PlaceholderText = "Name it", ClearTextOnFocus = false, Position = UDim2.fromOffset(12, 0), Size = UDim2.new(1, -64, 1, 0), BackgroundTransparency = 1, Font = CONFIG.Font, TextSize = math.floor(20 * CONFIG.FontScale + 0.5), TextColor3 = CONFIG.Text, PlaceholderColor3 = Color3.fromRGB(150, 147, 138), TextXAlignment = Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Center }, box)
	UI.counter = K.text(box, 14, { Text = "0/20", AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -10, 0, 0), Size = UDim2.fromOffset(44, 40), TextXAlignment = Enum.TextXAlignment.Right, TextTransparency = 0.6 })
	UI.swatches = {}
	for i, col in ipairs(CONFIG.Colors) do
		local cx = 12 + 296 * (2 * i - 1) / (2 * #CONFIG.Colors)
		local s = K.new("TextButton", { Name = "Color" .. i, Text = "", AutoButtonColor = false, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(cx, 121), Size = UDim2.fromOffset(44, 40), BackgroundTransparency = 1 }, f)
		local dot = K.new("Frame", { Name = "Swatch", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(26, 26), BackgroundColor3 = col, BorderSizePixel = 0 }, s)
		K.corner(dot, UDim.new(0.5, 0))
		K.stroke(dot, Color3.new(1, 1, 1), 0.88, 1)
		local ring = K.new("Frame", { Name = "Ring", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(34, 34), BackgroundTransparency = 1 }, s)
		K.corner(ring, UDim.new(0.5, 0))
		local rs = K.stroke(ring, CONFIG.Text, 1, 2)
		pcall(function()
			rs.BorderStrokePosition = Enum.BorderStrokePosition.Inner
		end)
		UI.swatches[i] = rs
		s.Activated:Connect(function()
			K.pickColor(i, true)
		end)
	end
	UI.del = K.new("ImageButton", { Name = "Delete", AutoButtonColor = false, Image = "", Size = UDim2.fromOffset(42, 38), Position = UDim2.new(0, 12, 1, -50), BackgroundColor3 = CONFIG.RedIcon, BackgroundTransparency = 0.88, BorderSizePixel = 0 }, f)
	K.corner(UI.del, 12)
	K.stroke(UI.del, CONFIG.RedIcon, 0.7, 1)
	K.image(UI.del, CONFIG.Icons.Delete, 19, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), ImageColor3 = CONFIG.RedIcon })
	UI.cancel = K.button(f, "Cancel", 96, 38, false, 18)
	UI.save, UI.saveLabel = K.button(f, "Save pin", 190, 38, true, 18)
end

function K.pickColor(i, animate)
	S.color = i
	local info = TweenInfo.new(0.12, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
	for j, rs in ipairs(UI.swatches) do
		if animate then
			TweenService:Create(rs, info, { Transparency = j == i and 0 or 1 }):Play()
		else
			rs.Transparency = j == i and 0 or 1
		end
	end
	UI.formDrop.ImageColor3 = CONFIG.Colors[i]
end

function K.layoutForm(editing)
	UI.del.Visible = editing
	if editing then
		UI.cancel.Position = UDim2.new(0, 62, 1, -50)
		UI.cancel.Size = UDim2.fromOffset(88, 38)
		UI.save.Position = UDim2.new(1, -162, 1, -50)
		UI.save.Size = UDim2.fromOffset(150, 38)
		UI.saveLabel.Text = "Save"
		UI.formTitle.Text = "Edit pin"
	else
		UI.cancel.Position = UDim2.new(0, 12, 1, -50)
		UI.cancel.Size = UDim2.fromOffset(96, 38)
		UI.save.Position = UDim2.new(1, -202, 1, -50)
		UI.save.Size = UDim2.fromOffset(190, 38)
		UI.saveLabel.Text = "Save pin"
		UI.formTitle.Text = "New pin"
	end
end

UI.input:GetPropertyChangedSignal("Text"):Connect(function()
	local t = UI.input.Text:gsub("[\n\r\t]", "")
	if #t > CONFIG.NameMax then
		t = t:sub(1, CONFIG.NameMax)
	end
	if t ~= UI.input.Text then
		UI.input.Text = t
		return
	end
	UI.counter.Text = #t .. "/" .. CONFIG.NameMax
end)

UI.aim = K.new("Frame", { Name = "Aim", Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Visible = false }, UI.stage)
UI.aimDot = K.image(UI.aim, "rbxassetid://123785513666688", 8, { Name = "Dot", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(448, 207), ImageRectOffset = Vector2.new(0, 0), ImageRectSize = Vector2.new(128, 128), ImageColor3 = Color3.new(1, 1, 1) })
UI.aimText = K.text(UI.aim, 16, { Text = "Pin this spot", AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.fromOffset(448, 216), Size = UDim2.fromOffset(300, 22), TextXAlignment = Enum.TextXAlignment.Center, TextColor3 = Color3.new(1, 1, 1) })
UI.aimCancel = K.button(UI.aim, "Cancel", 110, 34, false, 17)
UI.aimCancel.BackgroundColor3 = CONFIG.Panel
UI.aimCancel.BackgroundTransparency = 0.45
UI.aimCancel.Position = UDim2.fromOffset(448 - 118, 306)
UI.aimPin, UI.aimPinLabel = K.button(UI.aim, "Pin here", 110, 34, true, 17)
UI.aimPin.Position = UDim2.fromOffset(448 + 8, 306)
UI.aimPinLabel.Size = UDim2.new(1, -18, 1, 0)
UI.aimPinLabel.Position = UDim2.fromOffset(18, 0)
UI.aimPinIcon = K.image(UI.aimPin, CONFIG.Icons.Pins, 15, { AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 16, 0.5, 0), ImageColor3 = CONFIG.Dark })
UI.aimHint = K.text(UI.aim, 13, { Text = "Click to pin  ·  Right click to cancel", AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.fromOffset(448, 344), Size = UDim2.fromOffset(300, 16), TextXAlignment = Enum.TextXAlignment.Center, TextTransparency = 0.4, Visible = not touch })

function K.collect(root)
	local list = {}
	local function add(o, prop)
		table.insert(list, { o = o, p = prop, v = o[prop] })
	end
	local all = root:GetDescendants()
	table.insert(all, root)
	for _, o in ipairs(all) do
		if o:IsA("GuiObject") then
			add(o, "BackgroundTransparency")
			if o:IsA("TextLabel") or o:IsA("TextButton") or o:IsA("TextBox") then
				add(o, "TextTransparency")
			end
			if o:IsA("ImageLabel") or o:IsA("ImageButton") then
				add(o, "ImageTransparency")
			end
		elseif o:IsA("UIStroke") then
			add(o, "Transparency")
		end
	end
	return list
end

function K.fade(root, show, done)
	local list = K.collect(root)
	local Sine, Quint = Enum.EasingStyle.Sine, Enum.EasingStyle.Quint
	local Out, In = Enum.EasingDirection.Out, Enum.EasingDirection.In
	local pop = root:FindFirstChild("Pop")
	if show then
		for _, e in ipairs(list) do
			e.o[e.p] = 1
		end
		root.Visible = true
		if pop then
			pop.Scale = 0.985
			TweenService:Create(pop, TweenInfo.new(0.26, Quint, Out), { Scale = 1 }):Play()
		end
		for _, e in ipairs(list) do
			TweenService:Create(e.o, TweenInfo.new(0.2, Sine, Out), { [e.p] = e.v }):Play()
		end
		return
	end
	if pop then
		TweenService:Create(pop, TweenInfo.new(0.12, Sine, In, 0, false, 0.06), { Scale = 0.96 }):Play()
	end
	for _, e in ipairs(list) do
		local textual = e.p == "TextTransparency"
		TweenService:Create(e.o, TweenInfo.new(textual and 0.07 or 0.18, Sine, In), { [e.p] = 1 }):Play()
	end
	task.delay(0.18, function()
		if S.shown ~= root then
			root.Visible = false
		end
		for _, e in ipairs(list) do
			e.o[e.p] = e.v
		end
		if pop then
			pop.Scale = 1
		end
		if done then
			done()
		end
	end)
end

function K.backdrop(on)
	local Sine = Enum.EasingStyle.Sine
	local info = on and TweenInfo.new(0.2, Sine, Enum.EasingDirection.Out) or TweenInfo.new(0.16, Sine, Enum.EasingDirection.In)
	if on then
		UI.dim.Visible = true
		UI.blur.Enabled = true
		if S.touchBefore == nil then
			S.touchBefore = GuiService.TouchControlsEnabled
			GuiService.TouchControlsEnabled = false
		end
	else
		task.delay(0.16, function()
			if not S.open or S.open == "aim" then
				UI.dim.Visible = false
				UI.blur.Enabled = false
			end
		end)
		if S.touchBefore ~= nil then
			GuiService.TouchControlsEnabled = S.touchBefore
			S.touchBefore = nil
		end
	end
	TweenService:Create(UI.dim, info, { BackgroundTransparency = on and CONFIG.DimTransparency or 1 }):Play()
	TweenService:Create(UI.blur, info, { Size = on and CONFIG.BlurSize or 0 }):Play()
end

function K.inventoryOpen()
	local inv = playerGui:FindFirstChild("HorizonInventoryUI")
	local unlock = inv and inv:FindFirstChild("MouseUnlock")
	return unlock ~= nil and unlock.Visible and inv.Enabled
end

function K.show(which, instant)
	local prev = S.open
	if prev == which then
		return
	end
	local now = os.clock()
	if not instant and (prev == nil or which == nil) and now < (S.lockUntil or 0) then
		return
	end
	if prev == nil or which == nil then
		S.lockUntil = now + (which and 0.26 or 0.18) + 0.1
	end
	S.open = which
	local windows = { list = UI.list, form = UI.form, aim = UI.aim }
	S.shown = which and windows[which] or nil
	if which and which ~= "aim" then
		player:SetAttribute("OpenUI", "Pins")
	end
	if prev and windows[prev] then
		if instant or prev == "aim" then
			windows[prev].Visible = false
		else
			K.fade(windows[prev], false)
		end
	end
	if which == "aim" then
		K.backdrop(false)
		UI.aimDot.Visible = playerGui:FindFirstChild("HorizonCrosshair") == nil
		UI.aim.Visible = true
	elseif which then
		if not prev or prev == "aim" then
			K.backdrop(true)
		end
		K.fade(windows[which], true)
	else
		if instant then
			UI.dim.Visible = false
			UI.dim.BackgroundTransparency = 1
			UI.blur.Size = 0
			UI.blur.Enabled = false
			if S.touchBefore ~= nil then
				GuiService.TouchControlsEnabled = S.touchBefore
				S.touchBefore = nil
			end
		else
			K.backdrop(false)
		end
	end
	UI.pinsButton.Visible = touch and S.holding and not K.inventoryOpen()
end

player:GetAttributeChangedSignal("OpenUI"):Connect(function()
	if S.open and S.open ~= "aim" and player:GetAttribute("OpenUI") ~= "Pins" then
		K.show(nil, true)
	end
end)

function K.togglePins()
	if not S.holding or K.inventoryOpen() then
		return
	end
	if S.open then
		K.show(nil)
	else
		K.openList()
	end
end

function K.openList()
	K.buildTiles()
	UI.grid.CanvasPosition = Vector2.zero
	K.show("list")
	task.defer(K.paintFade)
end

function K.startAim()
	S.edit = nil
	K.show("aim")
end

function K.openNew(pos)
	S.edit = nil
	S.newPos = pos
	UI.input.Text = ""
	K.layoutForm(false)
	K.pickColor(2, false)
	K.show("form")
end

function K.openEdit(p)
	S.edit = p
	UI.input.Text = p.name
	K.layoutForm(true)
	K.pickColor(p.color, false)
	K.show("form")
end

function K.save()
	local name = UI.input.Text:gsub("^%s+", ""):gsub("%s+$", "")
	if S.edit then
		local p = S.edit
		p.name = name ~= "" and name or p.name
		p.color = S.color
		PinHooks.EditPin(p.id, p.name, p.color)
	elseif S.newPos then
		if #S.pins >= CONFIG.MaxPins then
			return
		end
		local p = { id = S.nextId, name = name ~= "" and name or ("Pin " .. (#S.pins + 1)), color = S.color, pos = S.newPos, visible = true }
		S.nextId += 1
		table.insert(S.pins, p)
		PinHooks.AddPin(p.pos, p.name, p.color)
	end
	K.updateBar(true)
	K.openList()
end

function K.delete()
	local p = S.edit
	if not p then
		return
	end
	for i, q in ipairs(S.pins) do
		if q == p then
			table.remove(S.pins, i)
			break
		end
	end
	PinHooks.DeletePin(p.id)
	K.updateBar(true)
	K.openList()
end

UI.pinsButton.Activated:Connect(K.togglePins)
UI.listClose.Activated:Connect(function()
	K.show(nil)
end)
UI.formClose.Activated:Connect(function()
	K.openList()
end)
UI.cancel.Activated:Connect(function()
	K.openList()
end)
UI.save.Activated:Connect(K.save)
UI.del.Activated:Connect(K.delete)
UI.aimCancel.Activated:Connect(function()
	K.openList()
end)
UI.aimPin.Activated:Connect(function()
	if S.aimOk and S.aimPos then
		K.openNew(S.aimPos)
	end
end)
UI.input.FocusLost:Connect(function(enter)
	if enter and S.open == "form" then
		K.save()
	end
end)

UI.rayParams = RaycastParams.new()
UI.rayParams.FilterType = Enum.RaycastFilterType.Exclude
UI.rayParams.IgnoreWater = false

function K.aimCheck()
	local cam = workspace.CurrentCamera
	if not cam then
		return
	end
	local list = { cam }
	if player.Character then
		table.insert(list, player.Character)
	end
	UI.rayParams.FilterDescendantsInstances = list
	local ray = cam:ViewportPointToRay(cam.ViewportSize.X / 2, cam.ViewportSize.Y / 2)
	local hit = workspace:Raycast(ray.Origin, ray.Direction * 2000, UI.rayParams)
	local root = K.root()
	local state
	if not hit or (hit.Instance == workspace.Terrain and hit.Material == Enum.Material.Water) then
		state = "no"
	elseif root and (hit.Position - root.Position).Magnitude > CONFIG.Range then
		state = "far"
	else
		state = "ok"
	end
	S.aimOk = state == "ok"
	S.aimPos = hit and hit.Position or nil
	if state ~= S.aimState then
		S.aimState = state
		UI.aimText.Text = state == "ok" and "Pin this spot" or state == "far" and "Too far to pin" or "Can't pin here"
		UI.aimText.TextColor3 = state == "ok" and Color3.new(1, 1, 1) or CONFIG.Red
		local info = TweenInfo.new(0.12, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
		TweenService:Create(UI.aimPin, info, { BackgroundTransparency = state == "ok" and 0 or 0.65 }):Play()
		TweenService:Create(UI.aimPinLabel, info, { TextTransparency = state == "ok" and 0 or 0.45 }):Play()
		TweenService:Create(UI.aimPinIcon, info, { ImageTransparency = state == "ok" and 0 or 0.45 }):Play()
	end
end

function K.setHolding(on)
	if S.holding == on then
		return
	end
	S.holding = on
	UI.barHolder.Visible = on and S.barA > 0
	if on then
		K.updateBar(true)
	elseif S.open then
		K.show(nil)
	end
	UI.pinsButton.Visible = touch and on and not K.inventoryOpen()
end

function K.heldCompass()
	return true
end

UserInputService.InputBegan:Connect(function(input, processed)
	if processed or UserInputService:GetFocusedTextBox() then
		return
	end
	if input.KeyCode == Enum.KeyCode.P then
		K.togglePins()
	elseif S.open == "aim" and not touch then
		if input.UserInputType == Enum.UserInputType.MouseButton1 then
			if S.aimOk and S.aimPos then
				K.openNew(S.aimPos)
			end
		elseif input.UserInputType == Enum.UserInputType.MouseButton2 then
			K.openList()
		end
	end
end)

do
	local tick = 0
	RunService.RenderStepped:Connect(function(dt)
		local target = S.barOn and 1 or 0
		if S.barA ~= target then
			S.barA = target > S.barA and math.min(1, S.barA + dt / 0.18) or math.max(0, S.barA - dt / 0.14)
			UI.barHolder.Visible = S.holding and S.barA > 0
			K.updateBar(true)
		elseif S.holding and S.barA > 0 then
			K.updateBar(false)
		end
		tick += dt
		if tick < 0.1 then
			return
		end
		tick = 0
		K.setHolding(K.heldCompass())
		S.layoutT = (S.layoutT or 0) + 1
		if S.layoutT % 10 == 1 then
			K.layoutBar()
		end
		if S.holding then
			K.updateBar(true)
		end
		UI.pinsButton.Visible = touch and S.holding and not K.inventoryOpen()
		if S.open == "aim" then
			K.aimCheck()
		elseif S.open == "list" then
			K.updateDistances()
		end
	end)
end

if CONFIG.ShowTest then
	S.pins = {
		{ id = 1, name = "Home", color = 1, pos = Vector3.new(60, 3, -40), visible = true },
		{ id = 2, name = "Copper", color = 2, pos = Vector3.new(150, 3, 120), visible = true },
		{ id = 3, name = "Farm", color = 3, pos = Vector3.new(-40, 3, 30), visible = true },
		{ id = 4, name = "Big cave", color = 5, pos = Vector3.new(-200, 3, 900), visible = false },
	}
	S.nextId = 5
end
