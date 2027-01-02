local Players = game:GetService("Players")
local UserInputService = game:GetService("UserInputService")
local TweenService = game:GetService("TweenService")
local TextService = game:GetService("TextService")
local GuiService = game:GetService("GuiService")
local Lighting = game:GetService("Lighting")

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")

local CONFIG = {
	Items = {
		{ Name = "SON", Id = "son", Image = "", Tab = "All" },
	},
	Animals = {
		{ Name = "SON", Tab = "All" },
	},
	ShowTest = @TEST@,
	Admins = {},
	OpenKey = Enum.KeyCode.F4,
	MenuScale = 1,
	FontScale = 1.354,
	Font = Enum.Font.PatrickHand,
	Text = Color3.fromRGB(237, 232, 220),
	Panel = Color3.fromRGB(16, 21, 19),
	Accent = Color3.fromRGB(233, 185, 73),
	Dark = Color3.fromRGB(27, 26, 20),
	Red = Color3.fromRGB(196, 85, 63),
	White = Color3.new(1, 1, 1),
	Black = Color3.new(0, 0, 0),
	DimColor = Color3.fromRGB(12, 11, 6),
	PanelTransparency = 0.3,
	DimTransparency = 0.16,
	BlurSize = 12,
	HoldTime = 1,
	Sheet = "@SHEET@",
	IconNames = "@ICONS@",
	MaxItem = 9999,
	MaxAnimals = 20,
}

local W = { Size = Vector2.new(1080, 560), X = 202, Width = 860, Top = 84, Card = 272, Grid = 572, H = 458, Row = 146, Low = 396 }
local S = { on = {}, sliders = {}, page = nil, open = false, amount = 1, spawn = 1, size = 2, chip = {}, search = { "", "", "" }, fx = {}, lists = {}, target = nil, weather = "Clear", playerState = {}, icons = {} }
local UI = {}
local K = {}
local P = {}
local Q = {}

local touch = UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled
local MID = Enum.TextXAlignment.Center
local RIGHT = Enum.TextXAlignment.Right
local QUINT, QUAD, TYPE = Enum.EasingStyle.Quint, Enum.EasingStyle.Quad, Enum.UserInputType
local OUT = TweenInfo.new(0.14, Enum.EasingStyle.Sine, Enum.EasingDirection.Out)

do
	local i = 0
	for name in string.gmatch(CONFIG.IconNames, "%S+") do
		S.icons[name] = Vector2.new((i % 8) * 128, math.floor(i / 8) * 128)
		i += 1
	end
end

function K.new(className, props, parent)
	local o = Instance.new(className)
	for k, v in pairs(props or {}) do
		o[k] = v
	end
	o.Parent = parent
	return o
end

function K.corner(o, r)
	return K.new("UICorner", { CornerRadius = r == "round" and UDim.new(0.5, 0) or UDim.new(0, r or 10) }, o)
end

function K.text(parent, px, text, x, y, w, props)
	local h = math.ceil(px * 1.36)
	local t = K.new("TextLabel", {
		Name = "Text",
		BackgroundTransparency = 1,
		Font = CONFIG.Font,
		Text = text,
		TextSize = math.floor(px * CONFIG.FontScale + 0.5),
		TextColor3 = CONFIG.Text,
		TextXAlignment = Enum.TextXAlignment.Left,
		Position = UDim2.fromOffset(x, y),
		Size = UDim2.fromOffset(w or 300, h),
	}, parent)
	for k, v in pairs(props or {}) do
		if k == "H" then
			t.Size = UDim2.fromOffset(w, v)
		elseif k == "Cut" then
			t.TextTruncate = Enum.TextTruncate.AtEnd
		elseif k == "T" then
			t.TextTransparency = v
		else
			t[k] = v
		end
	end
	return t
end

function K.width(text, px)
	return TextService:GetTextSize(text, math.floor(px * CONFIG.FontScale + 0.5), CONFIG.Font, Vector2.new(4000, 200)).X
end

function K.icon(parent, name, size, x, y, t, color)
	return K.new("ImageLabel", {
		Name = "Icon",
		BackgroundTransparency = 1,
		Image = CONFIG.Sheet,
		ImageRectOffset = S.icons[name] or Vector2.zero,
		ImageRectSize = Vector2.new(128, 128),
		ImageColor3 = color or CONFIG.Text,
		ImageTransparency = t or 0,
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromOffset(x, y),
		Size = UDim2.fromOffset(size * 1.23, size * 1.23),
	}, parent)
end

function K.frame(parent, x, y, w, h, t, color, r)
	local f = K.new("Frame", { Position = UDim2.fromOffset(x, y), Size = UDim2.fromOffset(w, h), BackgroundColor3 = color or CONFIG.White, BackgroundTransparency = t, BorderSizePixel = 0 }, parent)
	if r ~= 0 then
		K.corner(f, r)
	end
	return f
end

function K.tap(b, fn)
	local last = 0
	local down
	local function fire()
		if os.clock() - last < 0.08 then
			return
		end
		last = os.clock()
		fn()
	end
	b.Activated:Connect(fire)
	b.InputBegan:Connect(function(input)
		if input.UserInputType == TYPE.Touch then
			down = { input = input, at = os.clock(), pos = Vector2.new(input.Position.X, input.Position.Y) }
		end
	end)
	b.InputEnded:Connect(function(input)
		if down and input == down.input then
			local moved = (Vector2.new(input.Position.X, input.Position.Y) - down.pos).Magnitude
			if moved < 10 and os.clock() - down.at < 0.5 then
				fire()
			end
			down = nil
		end
	end)
end

function K.press(parent, x, y, w, h, t, fn, color)
	local b = K.new("TextButton", { Text = "", AutoButtonColor = false, Position = UDim2.fromOffset(x, y), Size = UDim2.fromOffset(w, h), BackgroundColor3 = color or CONFIG.White, BackgroundTransparency = t, BorderSizePixel = 0 }, parent)
	K.corner(b, 10)
	if fn then
		K.tap(b, fn)
	end
	return b
end

function K.tween(o, goal, time)
	for _, fx in pairs(S.fx) do
		for _, e in ipairs(fx.list) do
			if e.o == o and goal[e.p] ~= nil then
				e.v = goal[e.p]
			end
		end
	end
	TweenService:Create(o, time and TweenInfo.new(time, Enum.EasingStyle.Sine, Enum.EasingDirection.Out) or OUT, goal):Play()
end

function K.select(b, on, instant)
	local fill = b:FindFirstChild("SelectFill")
	if not fill then
		if not on then
			return
		end
		fill = K.new("Frame", { Name = "SelectFill", Size = UDim2.fromScale(1, 1), BackgroundColor3 = CONFIG.Text, BackgroundTransparency = 1, BorderSizePixel = 0, ZIndex = 0 }, b)
		K.corner(fill, 10)
		K.new("UIGradient", { Rotation = -90, Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.65), NumberSequenceKeypoint.new(0.75, 1), NumberSequenceKeypoint.new(1, 1) }) }, fill)
	end
	if instant or S.building then
		fill.BackgroundTransparency = on and 0 or 1
	else
		K.tween(fill, { BackgroundTransparency = on and 0 or 1 })
	end
end

function K.button(parent, x, y, w, h, text, o, fn)
	o = o or {}
	local b = K.press(parent, x, y, w, h, (o.yellow or o.red) and 0 or 0.915, fn, o.yellow and CONFIG.Accent or o.red and CONFIG.Red or nil)
	local color = o.yellow and CONFIG.Dark or CONFIG.Text
	local px = o.px or 25
	local isz = o.isz or 25
	local label = K.text(b, px, text, 0, 0, w, { Name = "Label", Size = UDim2.fromScale(1, 1), TextXAlignment = MID, TextColor3 = color })
	local icon
	local function place(t)
		label.Text = t
		if icon then
			local tw = K.width(t, px)
			local gap = t == "" and 0 or 10
			icon.Position = UDim2.new(0.5, -(tw + gap) / 2, 0.5, 0)
			label.Position = UDim2.fromOffset((isz + gap) / 2, 0)
		end
	end
	if o.icon then
		icon = K.icon(b, o.icon, isz, 0, 0, 0.08, color)
	end
	place(text)
	return b, place
end

function K.toggle(parent, x, y, w, h, icon, name, key, get, set)
	local ic, label, state
	local b
	local function paint(instant)
		local on = get()
		K.select(b, on, instant)
		state.Text = on and "On" or "Off"
		local goals = { { ic, "ImageTransparency", on and 0 or 0.4 }, { label, "TextTransparency", on and 0 or 0.28 }, { state, "TextTransparency", on and 0 or 0.58 } }
		for _, g in ipairs(goals) do
			if instant then
				g[1][g[2]] = g[3]
			else
				K.tween(g[1], { [g[2]] = g[3] })
			end
		end
	end
	b = K.press(parent, x, y, w, h, 0.945, function()
		set(not get())
		paint(false)
	end)
	b.Name = key
	ic = K.icon(b, icon, 29, 31, h / 2, 0.4)
	label = K.text(b, 25, name, 57, 0, w - 105, { H = h })
	state = K.text(b, 22, "Off", w - 66, 0, 50, { H = h, TextXAlignment = RIGHT })
	paint(true)
	return b, paint
end

function K.square(parent, x, y, w, h, icon, name, fn)
	local b = K.press(parent, x, y, w, h, 0.945, fn)
	b.Name = name
	K.icon(b, icon, 34, w / 2, h * 0.34, 0.15)
	K.text(b, w < 180 and 22 or 24, name, 0, h * 0.54, w, { TextXAlignment = MID })
	return b
end

function K.fire(name, ...)
	UI.action:Fire(name, ...)
end

function K.slider(parent, x, y, w, icon, name, stops, get, set)
	local n = #stops
	K.icon(parent, icon, 27, x + 13, y + 14, 0.2)
	K.text(parent, 24, name, x + 38, y - 2, w - 100)
	local value = K.text(parent, 24, "", x + w - 120, y - 2, 120, { TextXAlignment = RIGHT })
	local track = K.frame(parent, x, y + 46, w, 8, 0.4, CONFIG.Black, 4)
	local fill = K.frame(track, 0, 0, 0, 8, 0, CONFIG.Accent, 4)
	local dot = K.frame(track, 0, 0, 26, 26, 0, CONFIG.Text, "round")
	dot.AnchorPoint = Vector2.new(0.5, 0.5)
	local current
	local function paint(i, instant)
		current = i
		local p = (i - 1) / (n - 1)
		value.Text = stops[i]
		local a, b = { Size = UDim2.new(p, 0, 1, 0) }, { Position = UDim2.fromScale(p, 0.5) }
		if instant then
			fill.Size = a.Size
			dot.Position = b.Position
		else
			K.tween(fill, a, 0.08)
			K.tween(dot, b, 0.08)
		end
	end
	paint(get(), true)
	K.drag(parent, x - 14, y + 18, w + 28, 62, function(px, done)
		local p = math.clamp((px - track.AbsolutePosition.X) / math.max(1, track.AbsoluteSize.X), 0, 1)
		local i = math.floor(p * (n - 1) + 0.5) + 1
		if i ~= current then
			paint(i, false)
		end
		if done then
			set(current)
		end
	end)
	return function(instant)
		paint(get(), instant)
	end
end

function K.drag(parent, x, y, w, h, fn)
	local hit = K.new("TextButton", { Name = "Drag", Text = "", AutoButtonColor = false, BackgroundTransparency = 1, Position = UDim2.fromOffset(x, y), Size = UDim2.fromOffset(w, h), ZIndex = 4 }, parent)
	hit.InputBegan:Connect(function(input)
		if input.UserInputType == TYPE.Touch or input.UserInputType == TYPE.MouseButton1 then
			S.drag = { input = input, fn = fn, x = input.Position.X }
			fn(input.Position.X, false)
		end
	end)
	return hit
end

UserInputService.InputChanged:Connect(function(input)
	local d = S.drag
	if d and (input == d.input or input.UserInputType == TYPE.MouseMovement and d.input.UserInputType == TYPE.MouseButton1) then
		d.x = input.Position.X
		d.fn(d.x, false)
	end
end)
UserInputService.InputEnded:Connect(function(input)
	local d = S.drag
	if d and input == d.input then
		S.drag = nil
		d.fn(d.x, true)
	end
end)

function K.list(parent, x, y, w, h, band)
	local sc = K.new("ScrollingFrame", { Name = "List", Position = UDim2.fromOffset(x, y), Size = UDim2.fromOffset(w, h), BackgroundTransparency = 1, BorderSizePixel = 0, ScrollBarThickness = 0, ScrollingDirection = Enum.ScrollingDirection.Y, CanvasSize = UDim2.new(), ElasticBehavior = Enum.ElasticBehavior.Never }, parent)
	local list = { sc = sc, rows = {}, h = h, w = w, band = band or 80 }
	function list.clear()
		for _, r in ipairs(list.rows) do
			r.f:Destroy()
		end
		list.rows = {}
	end
	function list.add(f, ry, rh)
		table.insert(list.rows, { f = f, y = ry, h = rh })
	end
	function list.finish(total, keep)
		sc.CanvasSize = UDim2.fromOffset(0, total)
		list.total = total
		if not keep then
			sc.CanvasPosition = Vector2.zero
		end
		list.paint()
	end
	function list.grads(r)
		if r.g then
			return r.g
		end
		r.g = {}
		local all = r.f:GetDescendants()
		table.insert(all, r.f)
		for _, o in ipairs(all) do
			if o:IsA("GuiObject") and o.Name ~= "SelectFill" then
				table.insert(r.g, { g = K.new("UIGradient", { Name = "EdgeFade", Rotation = 90 }, o), o = o })
			end
		end
		return r.g
	end
	function list.paint()
		local k = UI.fit.Scale
		local top = sc.CanvasPosition.Y / k
		local rest = (list.total or 0) - h - top
		local above = math.clamp(top / 40, 0, 1)
		local below = math.clamp(rest / 40, 0, 1)
		for _, r in ipairs(list.rows) do
			local y0 = r.y - top
			local y1 = y0 + r.h
			local edge = (above > 0 and y0 < list.band and y1 > 0) or (below > 0 and y1 > h - list.band and y0 < h)
			r.f.Visible = y1 > -20 and y0 < h + 20
			if edge then
				for _, e in ipairs(list.grads(r)) do
					local oy = y0
					local oh = r.h
					if e.o ~= r.f and e.o.AbsoluteSize.Y > 0 then
						oy = y0 + (e.o.AbsolutePosition.Y - r.f.AbsolutePosition.Y) / k
						oh = e.o.AbsoluteSize.Y / k
					end
					local keys = {}
					for i = 0, 4 do
						local yy = oy + i / 4 * oh
						local a = above * math.clamp(1 - yy / list.band, 0, 1)
						a = math.max(a, below * math.clamp(1 - (h - yy) / list.band, 0, 1))
						keys[i + 1] = NumberSequenceKeypoint.new(i / 4, a)
					end
					e.g.Transparency = NumberSequence.new(keys)
				end
				r.faded = true
			elseif r.faded then
				r.faded = false
				for _, e in ipairs(r.g) do
					e.g.Transparency = NumberSequence.new(0)
				end
			end
		end
	end
	sc:GetPropertyChangedSignal("CanvasPosition"):Connect(list.paint)
	table.insert(S.lists, list)
	return list
end

function K.face(id)
	return "rbxthumb://type=AvatarHeadShot&id=" .. id .. "&w=150&h=150"
end

function K.input(parent, px, props)
	K.new("UIStroke", { Color = CONFIG.Text, Transparency = 0.84, Thickness = 1, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, parent)
	local box = K.new("TextBox", { Name = "Input", Text = "", ClearTextOnFocus = false, Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Font = CONFIG.Font, TextSize = math.floor(px * CONFIG.FontScale + 0.5), TextColor3 = CONFIG.Text, PlaceholderColor3 = Color3.fromRGB(130, 127, 119), ClipsDescendants = true })
	for k, v in pairs(props) do
		box[k] = v
	end
	box.Parent = parent
	return box
end

function K.enter(o)
	K.slide(o, UDim2.new(), -12, 0, 0.3, QUINT)
	K.fade(o, true, 0.3, nil, QUINT)
end

function K.search(parent, x, y, w, hint, fn)
	local box = K.frame(parent, x, y, w, 54, 0.66, CONFIG.Black)
	K.icon(box, "search", 25, 29, 27, 0.3)
	local input = K.input(box, 25, { PlaceholderText = hint, Position = UDim2.fromOffset(54, 0), Size = UDim2.new(1, -66, 1, 0), TextXAlignment = Enum.TextXAlignment.Left })
	input:GetPropertyChangedSignal("Text"):Connect(function()
		fn(string.lower(input.Text))
	end)
	return input
end

function K.chips(parent, x, y, names, get, set)
	local buttons = {}
	local px = x
	local total = 0
	for _, name in ipairs(names) do
		total += K.width(name, 24)
	end
	local pad = math.min(42, (W.Grid - (#names - 1) * 8 - total) / #names)
	for i, name in ipairs(names) do
		local w = math.floor(K.width(name, 24) + pad)
		local b = K.press(parent, px, y, w, 54, 0.945, function()
			if get() == i then
				return
			end
			set(i)
			for j, o in ipairs(buttons) do
				K.select(o.b, j == i)
				K.tween(o.t, { TextTransparency = j == i and 0 or 0.28 })
			end
		end)
		local t = K.text(b, 24, name, 0, 0, w, { Size = UDim2.fromScale(1, 1), TextXAlignment = MID, T = i == get() and 0 or 0.28 })
		K.select(b, i == get(), true)
		buttons[i] = { b = b, t = t }
		px += w + 8
	end
end

function K.head(parent, userId, size, x, y)
	return K.new("ImageLabel", { Name = "Head", Image = K.face(userId), BackgroundColor3 = Color3.fromRGB(56, 66, 62), BorderSizePixel = 0, Position = UDim2.fromOffset(x, y), Size = UDim2.fromOffset(size, size) }, parent)
end

function K.stepper(parent, x, y, w, get, set, low, high)
	local input
	local function put(v)
		v = math.clamp(math.floor(v), low, high)
		set(v)
		input.Text = tostring(v)
	end
	K.button(parent, x, y, 60, 56, "", { icon = "minus" }, function()
		put(get() - 1)
	end)
	K.button(parent, x + w - 60, y, 60, 56, "", { icon = "plus" }, function()
		put(get() + 1)
	end)
	local box = K.frame(parent, x + 68, y, w - 136, 56, 0.66, CONFIG.Black)
	input = K.input(box, 30, { Name = "Amount", Text = tostring(get()), ClearTextOnFocus = true, TextXAlignment = MID })
	input.FocusLost:Connect(function()
		put(tonumber((string.gsub(input.Text, "%D", ""))) or get())
	end)
	return put
end

function K.collect(root, list)
	list = list or {}
	if root:IsA("GuiObject") then
		if not root.Visible then
			return list
		end
		table.insert(list, { o = root, p = "BackgroundTransparency", v = root.BackgroundTransparency })
		if root:IsA("TextLabel") or root:IsA("TextButton") or root:IsA("TextBox") then
			table.insert(list, { o = root, p = "TextTransparency", v = root.TextTransparency })
		end
		if root:IsA("ImageLabel") or root:IsA("ImageButton") then
			table.insert(list, { o = root, p = "ImageTransparency", v = root.ImageTransparency })
		end
	elseif root:IsA("UIStroke") or root:IsA("UIShadow") then
		table.insert(list, { o = root, p = "Transparency", v = root.Transparency })
	end
	for _, c in ipairs(root:GetChildren()) do
		K.collect(c, list)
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
		if e.o.Parent then
			e.o[e.p] = e.v
		end
	end
end

function K.slide(o, base, from, to, time, style)
	o.Position = base + UDim2.fromOffset(0, from)
	TweenService:Create(o, TweenInfo.new(time, style, to == 0 and Enum.EasingDirection.Out or Enum.EasingDirection.In), { Position = base + UDim2.fromOffset(0, to) }):Play()
end

function K.fade(root, show, time, after, style)
	for r in pairs(S.fx) do
		if r == root or r:IsDescendantOf(root) or root:IsDescendantOf(r) then
			K.settle(r)
		end
	end
	if show then
		root.Visible = true
	end
	local list = K.collect(root)
	local fx = { list = list, tweens = {} }
	S.fx[root] = fx
	local info = TweenInfo.new(time, style or QUAD, show and Enum.EasingDirection.Out or Enum.EasingDirection.In)
	for _, e in ipairs(list) do
		if e.v < 1 then
			if show then
				e.o[e.p] = 1
			end
			local tw = TweenService:Create(e.o, info, { [e.p] = show and e.v or 1 })
			table.insert(fx.tweens, tw)
			tw:Play()
		end
	end
	task.delay(time + 0.02, function()
		if S.fx[root] ~= fx then
			return
		end
		if not show then
			root.Visible = false
		end
		K.settle(root)
		if after then
			after()
		end
	end)
end
