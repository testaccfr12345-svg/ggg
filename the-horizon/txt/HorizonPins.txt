local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local TweenService = game:GetService("TweenService")
local GuiService = game:GetService("GuiService")
local Lighting = game:GetService("Lighting")

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")

local CONFIG = {
	ShowTest = false,
	MaxPins = 9,
	MenuScale = 0.738,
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
	Window = { Tile = Vector2.new(261, 196), Gap = 14, Cols = 3, Pad = 24, Top = 90, Fade = 80 },
}

local S = { pins = {}, nextId = 1, holding = false, barOn = true, barA = 1, open = nil, heading = -999, aimOk = false, aimPos = nil, edit = nil, color = 2, touchBefore = nil, fx = {} }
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

function K.push()
	if not S.remote or not S.loaded then
		return
	end
	local list = {}
	for _, p in ipairs(S.pins) do
		table.insert(list, { n = p.name, c = p.color, x = p.pos.X, y = p.pos.Y, z = p.pos.Z, h = not p.visible })
	end
	S.remote:FireServer("save", list)
end

function K.receive(list)
	if S.loaded or type(list) ~= "table" then
		return
	end
	S.loaded = true
	local mine = S.pins
	S.pins = {}
	for _, q in ipairs(list) do
		table.insert(S.pins, { id = S.nextId, name = q.n, color = q.c, pos = Vector3.new(q.x, q.y, q.z), visible = not q.h })
		S.nextId += 1
	end
	for _, p in ipairs(mine) do
		if #S.pins < CONFIG.MaxPins then
			table.insert(S.pins, p)
		end
	end
	if #mine > 0 then
		K.push()
	end
	K.updateBar(true)
	if S.open == "list" then
		K.buildTiles()
	end
end

UI.gui = K.new("ScreenGui", { Name = "HorizonPins", ResetOnSpawn = false, IgnoreGuiInset = true, DisplayOrder = 12, ZIndexBehavior = Enum.ZIndexBehavior.Sibling }, playerGui)
pcall(function()
	UI.gui.ScreenInsets = Enum.ScreenInsets.None
end)
UI.barHolder = K.new("Frame", { Name = "CompassBar", AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.fromScale(0.5, 0), Size = UDim2.fromOffset(896, 70), BackgroundTransparency = 1, Visible = false }, UI.gui)
UI.barFit = K.new("UIScale", {}, UI.barHolder)
UI.stage = K.new("Frame", { Name = "Stage", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(896, 414), BackgroundTransparency = 1 }, UI.gui)
UI.fit = K.new("UIScale", {}, UI.stage)
UI.menu = K.new("Frame", { Name = "Menu", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(1558, 720), BackgroundTransparency = 1 }, UI.gui)
UI.menuFit = K.new("UIScale", {}, UI.menu)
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
	UI.menuFit.Scale = k * 414 / 720 * CONFIG.MenuScale
end
UI.gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(K.fit)
K.fit()

local BAR = CONFIG.Bar
UI.bar = { labels = {}, pins = {} }
UI.barHaze = K.image(UI.barHolder, CONFIG.Icons.Haze, 0, { Name = "Haze", AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.fromOffset(448, BAR.Top - 22), Size = UDim2.fromOffset(BAR.W + 60, 66), ImageColor3 = Color3.new(0, 0, 0), ImageTransparency = 0.95, ScaleType = Enum.ScaleType.Stretch })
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

function K.layoutBar()
	local origin = UI.gui.AbsolutePosition.X
	local cx = origin + UI.gui.AbsoluteSize.X / 2
	local w = 300
	local y = GuiService.TopbarInset.Max.Y + 2 - (UI.gui.AbsolutePosition.Y + GuiService:GetGuiInset().Y)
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
	UI.barHaze.ImageTransparency = 1 - 0.05 * S.barA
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
	local p = K.new("Frame", { Name = name, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(w, h), BackgroundColor3 = CONFIG.Panel, BackgroundTransparency = CONFIG.PanelTransparency, BorderSizePixel = 0, Visible = false, Active = true }, UI.menu)
	K.corner(p, 14)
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
UI.list = K.panel("PinsWindow", 860, 520)
K.text(UI.list, 40, { Name = "Title", Text = "Pins", Position = UDim2.fromOffset(26, 16), Size = UDim2.fromOffset(300, 54) })
UI.listClose = K.iconButton(UI.list, CONFIG.Icons.Close, 48, 26)
UI.listClose.Position = UDim2.new(1, -58, 0, 9)
UI.grid = K.new("ScrollingFrame", { Name = "Grid", Position = UDim2.fromOffset(WIN.Pad, WIN.Top), Size = UDim2.fromOffset(WIN.Cols * WIN.Tile.X + (WIN.Cols - 1) * WIN.Gap, 2 * WIN.Tile.Y + WIN.Gap), BackgroundTransparency = 1, BorderSizePixel = 0, ScrollBarThickness = 0, ScrollingDirection = Enum.ScrollingDirection.Y, CanvasSize = UDim2.new(), ElasticBehavior = Enum.ElasticBehavior.Never }, UI.list)
UI.tiles = {}

function K.grad(o)
	local g = K.new("UIGradient", { Name = "EdgeFade", Rotation = 90 }, o)
	return g
end

function K.paintFade()
	local sc = UI.grid
	local viewH = sc.AbsoluteWindowSize.Y
	if viewH < 1 then
		return
	end
	local unit = UI.menuFit.Scale
	local top = sc.AbsolutePosition.Y
	local y = sc.CanvasPosition.Y
	local rest = sc.AbsoluteCanvasSize.Y - viewH
	local above = math.clamp(y / (40 * unit), 0, 1)
	local below = rest > 2 and math.clamp((rest - y) / (40 * unit), 0, 1) or 0
	local band = WIN.Fade * unit
	for _, t in ipairs(UI.tiles) do
		for _, g in ipairs(t.grads) do
			local o = g.Parent
			if o then
				local y0 = o.AbsolutePosition.Y - top
				local hh = math.max(1, o.AbsoluteSize.Y)
				local kps = {}
				for i = 0, 6 do
					local yy = y0 + i / 6 * hh
					local a = above * math.clamp(1 - yy / band, 0, 1)
					a = math.max(a, below * math.clamp(1 - (viewH - yy) / band, 0, 1))
					kps[i + 1] = NumberSequenceKeypoint.new(i / 6, a)
				end
				g.Transparency = NumberSequence.new(kps)
			end
		end
	end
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

function K.paintPin(p, time)
	local look = p.look
	if not look then
		return
	end
	local on = p.visible
	for _, e in ipairs({ { look.drop, "ImageTransparency", on and 0 or 0.6 }, { look.name, "TextTransparency", on and 0 or 0.5 }, { look.dist, "TextTransparency", on and 0.35 or 0.68 } }) do
		if time > 0 then
			TweenService:Create(e[1], TweenInfo.new(time, Enum.EasingStyle.Sine, Enum.EasingDirection.Out), { [e[2]] = e[3] }):Play()
		else
			e[1][e[2]] = e[3]
		end
	end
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
	local MID = Enum.TextXAlignment.Center
	for i, p in ipairs(items) do
		local x = ((i - 1) % WIN.Cols) * (T.X + WIN.Gap)
		local y = math.floor((i - 1) / WIN.Cols) * (T.Y + WIN.Gap)
		local parts = {}
		local f
		if p == "new" then
			f = K.new("TextButton", { Name = "NewPin", Text = "", AutoButtonColor = false, Position = UDim2.fromOffset(x, y), Size = UDim2.fromOffset(T.X, T.Y), BackgroundColor3 = Color3.new(1, 1, 1), BackgroundTransparency = 0.97, BorderSizePixel = 0 }, UI.grid)
			K.corner(f, 10)
			local plus = K.image(f, CONFIG.Icons.Plus, 54, { Name = "Plus", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 0, 74), ImageColor3 = CONFIG.Text })
			local label = K.text(f, 30, { Name = "Label", Text = "New pin", Position = UDim2.fromOffset(0, 116), Size = UDim2.new(1, 0, 0, 40), TextXAlignment = MID })
			parts = { f, plus, label }
			f.Activated:Connect(K.startAim)
		else
			f = K.new("Frame", { Name = "Pin", Position = UDim2.fromOffset(x, y), Size = UDim2.fromOffset(T.X, T.Y), BackgroundColor3 = Color3.new(1, 1, 1), BackgroundTransparency = 0.94, BorderSizePixel = 0 }, UI.grid)
			K.corner(f, 10)
			local drop = K.image(f, CONFIG.Icons.Drop, 84, { Name = "Drop", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 0, 57), ImageColor3 = CONFIG.Colors[p.color] or CONFIG.Text })
			local eye = K.image(f, p.visible and CONFIG.Icons.Eye or CONFIG.Icons.EyeOff, 32, { Name = "Eye", Position = UDim2.fromOffset(15, 13), ImageColor3 = CONFIG.Text, ImageTransparency = p.visible and 0.2 or 0.55 })
			local edit = K.image(f, CONFIG.Icons.Edit, 30, { Name = "Edit", AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -15, 0, 14), ImageColor3 = CONFIG.Text, ImageTransparency = 0.2 })
			local name = K.text(f, 34, { Name = "PinName", Text = p.name, Position = UDim2.fromOffset(12, 101), Size = UDim2.new(1, -24, 0, 46), TextXAlignment = MID, TextTruncate = Enum.TextTruncate.AtEnd })
			local dist = K.text(f, 22, { Name = "Dist", Text = "", Position = UDim2.fromOffset(12, 154), Size = UDim2.new(1, -24, 0, 30), TextXAlignment = MID })
			parts = { f, drop, eye, edit, name, dist }
			p.look = { drop = drop, name = name, dist = dist }
			K.paintPin(p, 0)
			K.tap(f, Vector2.new(0, 0), Vector2.new(104, 104), function()
				p.visible = not p.visible
				K.push()
				K.swapIcon(eye, p.visible and CONFIG.Icons.Eye or CONFIG.Icons.EyeOff, p.visible and 0.2 or 0.55)
				K.paintPin(p, 0.2)
				K.updateBar(true)
			end)
			K.tap(f, Vector2.new(T.X - 104, 0), Vector2.new(104, 104), function()
				K.openEdit(p)
			end)
			p.distLabel = dist
		end
		local grads = {}
		for _, o in ipairs(parts) do
			table.insert(grads, K.grad(o))
		end
		table.insert(UI.tiles, { f = f, grads = grads })
	end
	local rows = math.ceil(#items / WIN.Cols)
	UI.grid.CanvasSize = UDim2.fromOffset(0, rows * (T.Y + WIN.Gap) - WIN.Gap)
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


UI.form = K.panel("PinForm", 760, 350)
do
	local f = UI.form
	local MID = Enum.TextXAlignment.Center
	UI.formTitle = K.text(f, 40, { Name = "Title", Text = "New pin", Position = UDim2.fromOffset(26, 16), Size = UDim2.fromOffset(400, 54) })
	local card = K.new("Frame", { Name = "Preview", Position = UDim2.fromOffset(24, 90), Size = UDim2.fromOffset(236, 236), BackgroundColor3 = Color3.new(1, 1, 1), BackgroundTransparency = 0.94, BorderSizePixel = 0 }, f)
	K.corner(card, 10)
	UI.formDrop = K.image(card, CONFIG.Icons.Drop, 110, { Name = "Drop", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 0, 76) })
	UI.formName = K.text(card, 36, { Name = "PinName", Text = "", Position = UDim2.fromOffset(12, 133), Size = UDim2.new(1, -24, 0, 50), TextXAlignment = MID, TextTruncate = Enum.TextTruncate.AtEnd })
	UI.formDist = K.text(card, 22, { Name = "Dist", Text = "", Position = UDim2.fromOffset(12, 190), Size = UDim2.new(1, -24, 0, 30), TextXAlignment = MID, TextTransparency = 0.35 })
	local box = K.new("Frame", { Name = "NameBox", Position = UDim2.fromOffset(280, 90), Size = UDim2.fromOffset(456, 66), BackgroundColor3 = Color3.new(0, 0, 0), BackgroundTransparency = 0.66, BorderSizePixel = 0 }, f)
	K.corner(box, 10)
	K.stroke(box, CONFIG.Text, 0.82, 1)
	UI.input = K.new("TextBox", { Name = "Input", Text = "", PlaceholderText = "Name it", ClearTextOnFocus = false, Position = UDim2.fromOffset(20, 0), Size = UDim2.new(1, -40, 1, 0), BackgroundTransparency = 1, Font = CONFIG.Font, TextSize = math.floor(28 * CONFIG.FontScale + 0.5), TextColor3 = CONFIG.Text, PlaceholderColor3 = Color3.fromRGB(130, 127, 119), TextXAlignment = Enum.TextXAlignment.Left, ClipsDescendants = true }, box)
	UI.swatches = {}
	for i, col in ipairs(CONFIG.Colors) do
		local s = K.new("TextButton", { Name = "Color" .. i, Text = "", AutoButtonColor = false, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(math.floor(310 + (i - 1) * 79.2 + 0.5), 206), Size = UDim2.fromOffset(78, 78), BackgroundTransparency = 1 }, f)
		local dot = K.new("Frame", { Name = "Swatch", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(52, 52), BackgroundColor3 = col, BorderSizePixel = 0 }, s)
		K.corner(dot, UDim.new(0.5, 0))
		local ring = K.new("Frame", { Name = "Ring", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(60, 60), BackgroundTransparency = 1 }, s)
		K.corner(ring, UDim.new(0.5, 0))
		UI.swatches[i] = K.stroke(ring, Color3.new(1, 1, 1), 1, 4)
		s.Activated:Connect(function()
			if S.color ~= i then
				K.pickColor(i, true)
			end
		end)
	end
	UI.del = K.new("ImageButton", { Name = "Delete", AutoButtonColor = false, Image = "", Size = UDim2.fromOffset(64, 64), Position = UDim2.fromOffset(280, 262), BackgroundColor3 = Color3.new(1, 1, 1), BackgroundTransparency = 0.92, BorderSizePixel = 0 }, f)
	K.corner(UI.del, 10)
	K.image(UI.del, CONFIG.Icons.Delete, 32, { Name = "Icon", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), ImageColor3 = CONFIG.Text })
	UI.cancel = K.button(f, "Cancel", 150, 64, false, 27)
	UI.save, UI.saveLabel = K.button(f, "Save pin", 274, 64, true, 30)
	for _, b in ipairs({ UI.cancel, UI.save }) do
		b:FindFirstChildOfClass("UICorner").CornerRadius = UDim.new(0, 10)
	end
	UI.cancel:FindFirstChildOfClass("UIStroke"):Destroy()
	UI.cancel.BackgroundTransparency = 0.92
end

UI.sure = K.panel("PinDelete", 520, 346)
do
	local f = UI.sure
	local MID = Enum.TextXAlignment.Center
	K.text(f, 40, { Name = "Title", Text = "Delete pin", Position = UDim2.fromOffset(26, 16), Size = UDim2.fromOffset(400, 54) })
	UI.sureDrop = K.image(f, CONFIG.Icons.Drop, 84, { Name = "Drop", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 0, 120) })
	UI.sureName = K.text(f, 34, { Name = "PinName", Text = "", Position = UDim2.fromOffset(24, 162), Size = UDim2.new(1, -48, 0, 46), TextXAlignment = MID, TextTruncate = Enum.TextTruncate.AtEnd })
	K.text(f, 22, { Name = "Note", Text = "This cannot be undone.", Position = UDim2.fromOffset(24, 211), Size = UDim2.new(1, -48, 0, 30), TextXAlignment = MID, TextTransparency = 0.35 })
	UI.sureNo = K.button(f, "Cancel", 230, 64, false, 27)
	UI.sureNo.Position = UDim2.fromOffset(24, 258)
	UI.sureNo:FindFirstChildOfClass("UIStroke"):Destroy()
	UI.sureNo.BackgroundTransparency = 0.92
	local label
	UI.sureYes, label = K.button(f, "Delete", 230, 64, true, 30)
	UI.sureYes.Position = UDim2.fromOffset(266, 258)
	UI.sureYes.BackgroundColor3 = Color3.fromRGB(196, 85, 63)
	label.TextColor3 = CONFIG.Text
	for _, b in ipairs({ UI.sureNo, UI.sureYes }) do
		b:FindFirstChildOfClass("UICorner").CornerRadius = UDim.new(0, 10)
	end
end

function K.pickColor(i, animate)
	S.color = i
	local info = TweenInfo.new(0.15, Enum.EasingStyle.Sine, Enum.EasingDirection.Out)
	for j, rs in ipairs(UI.swatches) do
		if animate then
			TweenService:Create(rs, info, { Transparency = j == i and 0 or 1 }):Play()
		else
			rs.Transparency = j == i and 0 or 1
		end
	end
	if animate then
		TweenService:Create(UI.formDrop, info, { ImageColor3 = CONFIG.Colors[i] }):Play()
	else
		UI.formDrop.ImageColor3 = CONFIG.Colors[i]
	end
end

function K.previewName()
	local t = UI.input.Text
	UI.formName.Text = t ~= "" and t or "Name"
	UI.formName.TextColor3 = t ~= "" and CONFIG.Text or Color3.fromRGB(130, 127, 119)
end

function K.layoutForm(editing)
	UI.del.Visible = editing
	UI.cancel.Position = UDim2.fromOffset(editing and 356 or 280, 262)
	UI.cancel.Size = UDim2.fromOffset(editing and 150 or 170, 64)
	UI.save.Position = UDim2.fromOffset(editing and 518 or 462, 262)
	UI.save.Size = UDim2.fromOffset(editing and 218 or 274, 64)
	UI.saveLabel.Text = editing and "Save" or "Save pin"
	UI.formTitle.Text = editing and "Edit pin" or "New pin"
	local root = K.root()
	local at = editing and S.edit.pos or S.newPos
	UI.formDist.Text = root and at and K.dist((at - root.Position).Magnitude) or ""
	K.previewName()
end

function K.liftForm(up)
	local goal = up and UDim2.new(0.5, 0, 0, 199) or UDim2.fromScale(0.5, 0.5)
	TweenService:Create(UI.form, TweenInfo.new(0.22, Enum.EasingStyle.Sine, Enum.EasingDirection.Out), { Position = goal }):Play()
end
UI.input.Focused:Connect(function()
	if touch then
		K.liftForm(true)
	end
end)

UI.input:GetPropertyChangedSignal("Text"):Connect(function()
	local t = UI.input.Text:gsub("[\n\r\t]", "")
	if #t > CONFIG.NameMax then
		t = t:sub(1, CONFIG.NameMax)
	end
	if t ~= UI.input.Text then
		UI.input.Text = t
		return
	end
	K.previewName()
end)

UI.aim = K.new("Frame", { Name = "Aim", Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Visible = false }, UI.stage)
UI.aimDot = K.image(UI.aim, "rbxassetid://123785513666688", 8, { Name = "Dot", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(448, 207), ImageRectOffset = Vector2.new(0, 0), ImageRectSize = Vector2.new(128, 128), ImageColor3 = Color3.new(1, 1, 1) })
UI.aimText = K.text(UI.aim, 16, { Text = "Pin this spot", AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.fromOffset(448, 216), Size = UDim2.fromOffset(300, 22), TextXAlignment = Enum.TextXAlignment.Center, TextColor3 = Color3.new(1, 1, 1) })
UI.aimCancel = K.button(UI.aim, "Cancel", 96, 30, false, 15)
UI.aimCancel.BackgroundColor3 = CONFIG.Panel
UI.aimCancel.BackgroundTransparency = 0.45
UI.aimCancel.Position = UDim2.fromOffset(448 - 102, 308)
UI.aimPin, UI.aimPinLabel = K.button(UI.aim, "Pin here", 96, 30, true, 15)
UI.aimPin.Position = UDim2.fromOffset(448 + 6, 308)
UI.aimPinLabel.Size = UDim2.new(1, -16, 1, 0)
UI.aimPinLabel.Position = UDim2.fromOffset(16, 0)
for _, b in ipairs({ UI.aimCancel, UI.aimPin }) do
	b:FindFirstChildOfClass("UICorner").CornerRadius = UDim.new(0, 7)
end
UI.aimPinIcon = K.image(UI.aimPin, CONFIG.Icons.Pins, 14, { AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 13, 0.5, 0), ImageColor3 = CONFIG.Dark })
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

function K.settle(root)
	local fx = S.fx[root]
	if not fx then
		return
	end
	S.fx[root] = nil
	for _, tw in ipairs(fx.tweens) do
		tw:Cancel()
	end
	for _, e in ipairs(fx.list) do
		e.o[e.p] = e.v
	end
	root.Pop.Scale = 1
end

function K.fade(root, show)
	K.settle(root)
	local list = K.collect(root)
	local Sine, Quint = Enum.EasingStyle.Sine, Enum.EasingStyle.Quint
	local Out, In = Enum.EasingDirection.Out, Enum.EasingDirection.In
	local fx = { list = list, tweens = {} }
	S.fx[root] = fx
	local function play(o, info, goal)
		local tw = TweenService:Create(o, info, goal)
		table.insert(fx.tweens, tw)
		tw:Play()
	end
	if show then
		for _, e in ipairs(list) do
			e.o[e.p] = 1
		end
		root.Visible = true
		root.Pop.Scale = 0.985
		play(root.Pop, TweenInfo.new(0.26, Quint, Out), { Scale = 1 })
		for _, e in ipairs(list) do
			if e.v < 1 then
				play(e.o, TweenInfo.new(0.2, Sine, Out), { [e.p] = e.v })
			end
		end
		task.delay(0.28, function()
			if S.fx[root] == fx then
				S.fx[root] = nil
			end
		end)
		return
	end
	play(root.Pop, TweenInfo.new(0.16, Sine, In), { Scale = 0.97 })
	for _, e in ipairs(list) do
		if e.v < 1 then
			play(e.o, TweenInfo.new(e.p == "TextTransparency" and 0.09 or 0.16, Sine, In), { [e.p] = 1 })
		end
	end
	task.delay(0.17, function()
		if S.fx[root] == fx then
			root.Visible = false
			K.settle(root)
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
	local windows = { list = UI.list, form = UI.form, sure = UI.sure, aim = UI.aim }
	S.shown = which and windows[which] or nil
	if which and which ~= "aim" then
		player:SetAttribute("OpenUI", "Pins")
	end
	if prev and windows[prev] then
		if instant or prev == "aim" then
			K.settle(windows[prev])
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
	K.settle(UI.list)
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
	K.settle(UI.form)
	UI.input.Text = ""
	K.layoutForm(false)
	K.pickColor(2, false)
	K.show("form")
end

function K.openEdit(p)
	S.edit = p
	K.settle(UI.form)
	UI.input.Text = p.name
	K.layoutForm(true)
	K.pickColor(p.color, false)
	K.show("form")
end

function K.save()
	if S.open ~= "form" then
		return
	end
	local name = UI.input.Text:gsub("^%s+", ""):gsub("%s+$", "")
	if S.edit then
		local p = S.edit
		p.name = name ~= "" and name or p.name
		p.color = S.color
	elseif S.newPos then
		if #S.pins >= CONFIG.MaxPins then
			return
		end
		local p = { id = S.nextId, name = name ~= "" and name or ("Pin " .. (#S.pins + 1)), color = S.color, pos = S.newPos, visible = true }
		S.nextId += 1
		table.insert(S.pins, p)
	end
	K.push()
	K.updateBar(true)
	K.openList()
end

function K.askDelete()
	local p = S.edit
	if not p or S.open ~= "form" then
		return
	end
	K.settle(UI.sure)
	UI.sureDrop.ImageColor3 = CONFIG.Colors[p.color] or CONFIG.Text
	UI.sureName.Text = p.name
	K.show("sure")
end

function K.delete()
	local p = S.edit
	if not p or S.open ~= "sure" then
		return
	end
	for i, q in ipairs(S.pins) do
		if q == p then
			table.remove(S.pins, i)
			break
		end
	end
	K.push()
	K.updateBar(true)
	K.openList()
end

UI.pinsButton.Activated:Connect(K.togglePins)
K.tap(UI.listClose, Vector2.new(-28, -28), Vector2.new(104, 104), function()
	K.show(nil)
end)
function K.wideTap(b, side, extra, fn)
	local hit = K.tap(b, Vector2.new(-side, -16), Vector2.new(0, 0), fn)
	hit.Size = UDim2.new(1, side + extra, 0, 104)
end
K.wideTap(UI.cancel, 6, 6, function()
	if S.open == "form" then
		K.openList()
	end
end)
K.wideTap(UI.save, 6, 24, K.save)
K.wideTap(UI.del, 24, 6, K.askDelete)
K.wideTap(UI.sureNo, 24, 6, function()
	if S.open == "sure" then
		K.show("form")
	end
end)
K.wideTap(UI.sureYes, 6, 24, K.delete)
K.tap(UI.aimCancel, Vector2.new(-10, -8), Vector2.new(112, 46), function()
	K.openList()
end)
K.tap(UI.aimPin, Vector2.new(-6, -8), Vector2.new(112, 46), function()
	if S.aimOk and S.aimPos then
		K.openNew(S.aimPos)
	end
end)
UI.input.FocusLost:Connect(function(enter)
	K.liftForm(false)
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
		local target = S.barOn and (not S.open or S.open == "aim") and 1 or 0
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

task.spawn(function()
	local remote = game:GetService("ReplicatedStorage"):WaitForChild("PinsRemote", 60)
	if not remote then
		return
	end
	S.remote = remote
	remote.OnClientEvent:Connect(function(command, list)
		if command == "load" then
			K.receive(list)
		end
	end)
end)

if CONFIG.ShowTest then
	S.pins = {
		{ id = 1, name = "Home", color = 1, pos = Vector3.new(60, 3, -40), visible = true },
		{ id = 2, name = "Copper", color = 2, pos = Vector3.new(150, 3, 120), visible = true },
		{ id = 3, name = "Farm", color = 3, pos = Vector3.new(-40, 3, 30), visible = true },
		{ id = 4, name = "Big cave", color = 5, pos = Vector3.new(-200, 3, 900), visible = false },
	}
	S.nextId = 5
end
