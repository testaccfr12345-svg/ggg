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
		{ Name = "SON", Image = "", Tab = "All" },
	},
	Pirates = {
		{ Name = "Marksman", Text = "Shoots from far away", Image = "" },
		{ Name = "Swordsman", Text = "Fights up close", Image = "" },
		{ Name = "Captain", Text = "The boss of the crew", Image = "" },
	},
	ButtonIcon = "rbxassetid://103149563656273",
	OpenKey = Enum.KeyCode.F6,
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
	MaxItem = 9999,
	MaxAnimals = 20,
	MaxPirates = 20,
}

local W = { Size = Vector2.new(900, 540), X = 18, Width = 864, Top = 96, Grid = 560, CardX = 590, Card = 292, H = 426, Row = 222 }
local S = { on = { friendly = false }, sliders = {}, open = false, amount = 1, spawn = 1, crew = 1, size = 2, chip = {}, search = { "", "" }, fx = {}, lists = {}, pages = {}, weather = "Clear" }
local UI = {}
local K = {}
local P = {}
local Q = {
	Pages = { "Items", "Animals", "Pirates", "World", "Me" },
	ItemChips = { "All", "Tools", "Weapons", "Armor", "Food", "Parts", "Builds" },
	AnimalChips = { "All", "Land", "Sea", "Birds", "Zombies" },
	Speeds = { "0.5x", "1x", "1.5x", "2x", "3x", "4x", "5x", "7x", "10x" },
	World = { "Stopped", "0.25x", "0.5x", "1x", "2x", "3x", "5x", "10x" },
	Weather = { "Clear", "Rain", "Heavy rain", "Storm" },
	Powers = {
		{ "Fly", "fly" }, { "Noclip", "noclip" }, { "No damage", "nodamage" }, { "No hunger", "nohunger" },
		{ "One hit kill", "onehit" }, { "All genetics", "genetics" }, { "Infinite building", "infinitebuild" }, { "Nothing runs out", "infinite" },
	},
}

local MID = Enum.TextXAlignment.Center
local RIGHT = Enum.TextXAlignment.Right
local QUINT, QUAD, TYPE = Enum.EasingStyle.Quint, Enum.EasingStyle.Quad, Enum.UserInputType
local OUT = TweenInfo.new(0.14, Enum.EasingStyle.Sine, Enum.EasingDirection.Out)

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

function K.corner12(b)
	b:FindFirstChildOfClass("UICorner").CornerRadius = UDim.new(0, 12)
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

function K.press(parent, x, y, w, h, t, fn, color)
	local b = K.new("TextButton", { Text = "", AutoButtonColor = false, Position = UDim2.fromOffset(x, y), Size = UDim2.fromOffset(w, h), BackgroundColor3 = color or CONFIG.White, BackgroundTransparency = t, BorderSizePixel = 0 }, parent)
	K.corner(b, 10)
	if fn then
		K.tap(b, fn)
	end
	return b
end

function K.select(b, on, instant)
	local fill = b:FindFirstChild("SelectFill")
	if not fill then
		if not on then
			return
		end
		fill = K.new("Frame", { Name = "SelectFill", Size = UDim2.fromScale(1, 1), BackgroundColor3 = CONFIG.Text, BackgroundTransparency = 1, BorderSizePixel = 0, ZIndex = 0 }, b)
		K.corner(fill, b:FindFirstChildOfClass("UICorner").CornerRadius.Offset)
		K.new("UIGradient", { Rotation = -90, Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.65), NumberSequenceKeypoint.new(0.75, 1), NumberSequenceKeypoint.new(1, 1) }) }, fill)
	end
	if instant or S.building then
		fill.BackgroundTransparency = on and 0 or 1
	else
		K.tween(fill, { BackgroundTransparency = on and 0 or 1 })
	end
end

function K.fire(name, ...)
	UI.action:Fire(name, ...)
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

function K.input(parent, px, props)
	K.new("UIStroke", { Color = CONFIG.Text, Transparency = 0.84, Thickness = 1, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, parent)
	local box = K.new("TextBox", { Name = "Input", Text = "", ClearTextOnFocus = false, Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Font = CONFIG.Font, TextSize = math.floor(px * CONFIG.FontScale + 0.5), TextColor3 = CONFIG.Text, PlaceholderColor3 = Color3.fromRGB(130, 127, 119), ClipsDescendants = true })
	for k, v in pairs(props) do
		box[k] = v
	end
	box.Parent = parent
	return box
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

function K.enter(o)
	K.slide(o, UDim2.new(), -12, 0, 0.3, QUINT)
	K.fade(o, true, 0.3, nil, QUINT)
end

function K.pageFrame(name)
	return K.new("Frame", { Name = name, Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Visible = false }, UI.window)
end

function K.card(parent, x, y, w, h)
	return K.frame(parent, x, y, w, h, 0.78, CONFIG.Black)
end

function K.clock(h)
	local m = math.floor(h * 60 + 0.5) % 1440
	local hh = math.floor(m / 60)
	return string.format("%d:%02d %s", (hh + 11) % 12 + 1, m % 60, hh < 12 and "AM" or "PM")
end

function K.note(text)
	S.noteId = (S.noteId or 0) + 1
	local id = S.noteId
	local label, stroke = UI.note, UI.noteStroke
	local base = UDim2.new(0.5, 0, 0, 8)
	local time = TweenInfo.new(0.4, QUINT, Enum.EasingDirection.Out)
	label.Text = text
	label.TextTransparency = 1
	stroke.Transparency = 1
	K.slide(label, base, -28, 0, 0.4, QUINT)
	TweenService:Create(label, time, { TextTransparency = 0 }):Play()
	TweenService:Create(stroke, time, { Transparency = 0.7 }):Play()
	task.delay(2.4, function()
		if S.noteId == id then
			local out = TweenInfo.new(0.2, QUAD, Enum.EasingDirection.In)
			K.slide(label, base, 0, -14, 0.2, QUAD)
			TweenService:Create(label, out, { TextTransparency = 1 }):Play()
			TweenService:Create(stroke, out, { Transparency = 1 }):Play()
		end
	end)
end

function K.sheet(w, h, title)
	local card = K.new("Frame", { Name = "Popup", Active = true, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(w, h), BackgroundColor3 = CONFIG.Panel, BackgroundTransparency = 0, BorderSizePixel = 0, Visible = false }, UI.overStage)
	K.corner(card, 14)
	K.text(card, 34, title, 24, 18, w - 48, { Name = "Title", Cut = true })
	local function close()
		if S.cover ~= card then
			return
		end
		S.cover = nil
		K.tween(UI.over, { BackgroundTransparency = 1 }, 0.14)
		K.fade(card, false, 0.12, function()
			card:Destroy()
			if not S.cover then
				UI.over.Visible = false
			end
		end)
	end
	S.closeCover = close
	S.cover = card
	return card, close, function()
		UI.over.Visible = true
		K.tween(UI.over, { BackgroundTransparency = 0.3 }, 0.18)
		K.slide(card, UDim2.fromScale(0.5, 0.5), -20, 0, 0.32, QUINT)
		K.fade(card, true, 0.32, nil, QUINT)
	end
end

function K.hold(b, fn)
	local fill = K.new("Frame", { Name = "HoldFill", Size = UDim2.fromScale(1, 1), BackgroundColor3 = CONFIG.Red, BorderSizePixel = 0, ZIndex = 0 }, b)
	K.corner(fill, 12)
	local grad = K.new("UIGradient", { Offset = Vector2.new(-0.501, 0), Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(0.5, 0), NumberSequenceKeypoint.new(0.501, 1), NumberSequenceKeypoint.new(1, 1) }) }, fill)
	local id, done = 0, false
	local running
	local function go(x, info)
		if running then
			running:Cancel()
		end
		running = TweenService:Create(grad, info, { Offset = Vector2.new(x, 0) })
		running:Play()
	end
	local function mine(input)
		return input.UserInputType == TYPE.Touch or input.UserInputType == TYPE.MouseButton1
	end
	b.InputBegan:Connect(function(input)
		if done or not mine(input) then
			return
		end
		id += 1
		local now = id
		local left = (0.499 - grad.Offset.X) * CONFIG.HoldTime
		go(0.499, TweenInfo.new(left, Enum.EasingStyle.Linear))
		task.delay(left, function()
			if id == now and not done then
				done = true
				fn()
			end
		end)
	end)
	b.InputEnded:Connect(function(input)
		if mine(input) and not done then
			id += 1
			go(-0.501, TweenInfo.new(0.2, QUAD, Enum.EasingDirection.Out))
		end
	end)
end

function K.turn(o, goal, time)
	if S.opening or S.building then
		for k, v in pairs(goal) do
			o[k] = v
		end
	else
		K.tween(o, goal, time)
	end
end

function K.button(parent, x, y, w, h, text, o, fn)
	o = o or {}
	local b = K.press(parent, x, y, w, h, o.yellow and 0 or o.red and 0.76 or 0.915, fn, o.yellow and CONFIG.Accent or o.red and CONFIG.Red or nil)
	K.corner12(b)
	local label = K.text(b, o.px or 28, text, 0, 0, w, { Name = "Label", Size = UDim2.fromScale(1, 1), TextXAlignment = MID, TextColor3 = o.yellow and CONFIG.Dark or CONFIG.Text })
	return b, function(t)
		label.Text = t
	end
end

function K.toggle(parent, x, y, w, h, name, key)
	local b, label, state
	local function paint(instant)
		local on = S.on[key] == true
		K.select(b, on, instant)
		state.Text = on and "On" or "Off"
		for o, t in pairs({ [label] = on and 0 or 0.25, [state] = on and 0 or 0.5 }) do
			if instant then
				o.TextTransparency = t
			else
				K.tween(o, { TextTransparency = t })
			end
		end
	end
	b = K.press(parent, x, y, w, h, 0.945, function()
		S.on[key] = not S.on[key]
		K.fire("Toggle", key, S.on[key])
		paint(false)
	end)
	b.Name = key
	label = K.text(b, 28, name, 22, 0, w - 100, { H = h })
	state = K.text(b, 23, "Off", w - 82, 0, 60, { H = h, TextXAlignment = RIGHT })
	paint(true)
	return b
end

function K.slider(parent, x, y, w, name, key, stops, base)
	local n = #stops
	S.sliders[key] = base
	K.text(parent, 26, name, x, y, w - 120)
	local value = K.text(parent, 26, "", x + w - 120, y, 120, { TextXAlignment = RIGHT })
	local track = K.frame(parent, x, y + 48, w, 8, 0.4, CONFIG.Black, 4)
	local fill = K.frame(track, 0, 0, 0, 8, 0, CONFIG.Accent, 4)
	local dot = K.frame(track, 0, 0, 28, 28, 0, CONFIG.Text, "round")
	dot.AnchorPoint = Vector2.new(0.5, 0.5)
	local current
	local function paint(i, instant)
		current = i
		local p = (i - 1) / (n - 1)
		value.Text = stops[i]
		if instant then
			fill.Size = UDim2.new(p, 0, 1, 0)
			dot.Position = UDim2.fromScale(p, 0.5)
		else
			K.tween(fill, { Size = UDim2.new(p, 0, 1, 0) }, 0.08)
			K.tween(dot, { Position = UDim2.fromScale(p, 0.5) }, 0.08)
		end
	end
	paint(base, true)
	K.drag(parent, x - 14, y + 14, w + 28, 76, function(px, done)
		local p = math.clamp((px - track.AbsolutePosition.X) / math.max(1, track.AbsoluteSize.X), 0, 1)
		local i = math.floor(p * (n - 1) + 0.5) + 1
		if i ~= current then
			paint(i, false)
		end
		if done and S.sliders[key] ~= current then
			S.sliders[key] = current
			K.fire("Slider", key, stops[current])
		end
	end).Name = "Drag" .. key
end

function K.search(parent, x, y, w, hint, fn)
	local box = K.frame(parent, x, y, w, 54, 0.66, CONFIG.Black)
	local input = K.input(box, 25, { PlaceholderText = hint, Position = UDim2.fromOffset(18, 0), Size = UDim2.new(1, -36, 1, 0), TextXAlignment = Enum.TextXAlignment.Left })
	input:GetPropertyChangedSignal("Text"):Connect(function()
		fn(string.lower(input.Text))
	end)
	return input
end

function K.stepper(parent, x, y, w, get, set, high)
	local input
	local function put(v)
		v = math.clamp(math.floor(v), 1, high)
		set(v)
		input.Text = tostring(v)
	end
	K.button(parent, x, y, 64, 64, "-", { px = 36 }, function()
		put(get() - 1)
	end).Name = "Less"
	K.button(parent, x + w - 64, y, 64, 64, "+", { px = 36 }, function()
		put(get() + 1)
	end).Name = "More"
	local box = K.frame(parent, x + 72, y, w - 144, 64, 0.66, CONFIG.Black)
	input = K.input(box, 32, { Name = "Amount", Text = tostring(get()), ClearTextOnFocus = true, TextXAlignment = MID })
	input.FocusLost:Connect(function()
		put(tonumber((string.gsub(input.Text, "%D", ""))) or get())
	end)
	return put
end

function K.quick(c, y, values, put)
	local w = (W.Card - 56) / #values
	local list = {}
	for i, v in ipairs(values) do
		list[v] = K.button(c, 16 + (i - 1) * (w + 8), y, w, 54, tostring(v), { px = 23 }, function()
			put(v)
		end)
	end
	return function(amount)
		for v, b in pairs(list) do
			K.select(b, v == amount)
		end
	end
end

function K.look()
	local cam = workspace.CurrentCamera
	local params = RaycastParams.new()
	params.FilterDescendantsInstances = { player.Character }
	local hit = workspace:Raycast(cam.CFrame.Position, cam.CFrame.LookVector * 1000, params)
	return hit and hit.Position or cam.CFrame.Position + cam.CFrame.LookVector * 60
end

function K.picture(parent, entry, size, x, y)
	local place = { BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(x, y), Size = UDim2.fromOffset(size, size) }
	local image = tostring(entry.Image or "")
	if image ~= "" then
		place.Name = "Picture"
		place.Image = tonumber(image) and "rbxassetid://" .. image or image
		place.ScaleType = Enum.ScaleType.Fit
		return K.new("ImageLabel", place, parent)
	end
	local source = UI.models and UI.models:FindFirstChild(entry.Name)
	if not source or not source:IsA("Model") then
		return nil
	end
	place.Name = "Model"
	place.Ambient = Color3.fromRGB(170, 170, 170)
	place.LightColor = CONFIG.White
	place.LightDirection = Vector3.new(-1, -1, -0.6)
	local view = K.new("ViewportFrame", place, parent)
	local copy = source:Clone()
	copy.Parent = view
	local cf, box = copy:GetBoundingBox()
	local cam = K.new("Camera", { FieldOfView = 30 }, view)
	local far = box.Magnitude / 2 / math.tan(math.rad(15)) * 1.05
	cam.CFrame = CFrame.lookAt(cf.Position + (cf.LookVector * 0.8 + cf.RightVector * 0.6 + Vector3.new(0, 0.3, 0)).Unit * far, cf.Position)
	view.CurrentCamera = cam
	return view
end

function K.browse(E, f, slot, hint, chips, entries, high)
	S.chip[slot] = 1
	E.input = K.search(f, W.X, W.Top, W.Grid, hint, function(t)
		S.search[slot] = t
		E.fill()
	end)
	K.chips(f, W.X, 158, chips, function()
		return S.chip[slot]
	end, function(i)
		S.chip[slot] = i
		E.fill()
	end)
	E.list = K.list(f, W.X, W.Row, W.Grid, high)
	E.none = K.text(f, 25, "Nothing found", W.X, W.Row + high / 2 - 17, W.Grid, { TextXAlignment = MID, T = 0.5, Visible = false })
	local tw = (W.Grid - 24) / 4
	function E.choose(e, tile)
		E.pick = e
		if E.tile then
			K.select(E.tile, false)
		end
		E.tile = tile
		K.select(tile, true)
		E.name.Text = e.Name
		if E.changed then
			E.changed()
		end
	end
	function E.fill()
		local was = S.building
		S.building = true
		E.list.clear()
		E.tile = nil
		local n = 0
		for _, e in ipairs(entries) do
			local kind = e.Tab or "All"
			if (S.chip[slot] == 1 or kind == "All" or kind == chips[S.chip[slot]]) and (S.search[slot] == "" or string.find(string.lower(e.Name), S.search[slot], 1, true)) then
				local y = math.floor(n / 4) * 112
				local b
				b = K.press(E.list.sc, (n % 4) * (tw + 8), y, tw, 104, 0.945, function()
					E.choose(e, b)
				end)
				b.Name = e.Name
				local shown = K.picture(b, e, 64, tw / 2, 40)
				K.text(b, shown and 21 or 27, e.Name, 6, shown and 72 or 0, tw - 12, { H = shown and 28 or 104, TextXAlignment = MID, Cut = true })
				E.list.add(b, y, 104)
				if E.pick == e then
					E.tile = b
					K.select(b, true, true)
				end
				n += 1
			end
		end
		E.none.Visible = n == 0
		E.list.finish(math.ceil(n / 4) * 112 - 8)
		S.building = was
	end
end

function K.start(E, entries)
	E.fill()
	if entries[1] then
		E.choose(entries[1], E.list.rows[1].f)
	end
end

function P.Items()
	local f = K.pageFrame("Items")
	local E = { f = f }
	UI.items = E
	K.browse(E, f, 1, "Search items", Q.ItemChips, CONFIG.Items, 300)
	local c = K.card(f, W.CardX, W.Top, W.Card, W.H)
	E.name = K.text(c, 40, "", 12, 26, W.Card - 24, { TextXAlignment = MID, Cut = true })
	local lit
	local put = K.stepper(c, 16, 108, W.Card - 32, function()
		return S.amount
	end, function(v)
		S.amount = v
		lit(v)
	end, CONFIG.MaxItem)
	lit = K.quick(c, 184, { 1, 100, 999, 9999 }, put)
	lit(S.amount)
	K.button(c, 16, 262, W.Card - 32, 72, "Take", { yellow = true, px = 32 }, function()
		local e = E.pick
		if e then
			K.fire("GiveItem", e.Id or e.Name, S.amount)
			K.note("You got " .. S.amount .. " " .. e.Name)
		end
	end)
	K.button(c, 16, 346, W.Card - 32, 64, "Clear inventory", { red = true, px = 26 }, function()
		K.ask("Clear inventory", "All your items", "Items and armor are gone for good.", "Hold to clear", function()
			K.fire("ClearInventory")
			K.note("Inventory cleared")
		end)
	end)
	K.start(E, CONFIG.Items)
	return E
end

function P.Animals()
	local f = K.pageFrame("Animals")
	local E = { f = f }
	UI.animals = E
	K.browse(E, f, 2, "Search animals", Q.AnimalChips, CONFIG.Animals, 224)
	K.toggle(f, W.X, 458, 274, 64, "All friendly", "friendly")
	K.button(f, W.X + 286, 458, 274, 64, "Remove all", { red = true, px = 27 }, function()
		K.ask("Remove all animals", "Every animal in this world", "Zombies too.", "Hold to remove", function()
			K.fire("RemoveAnimals")
			K.note("All animals are gone")
		end)
	end)
	local c = K.card(f, W.CardX, W.Top, W.Card, W.H)
	E.name = K.text(c, 40, "", 12, 26, W.Card - 24, { TextXAlignment = MID, Cut = true })
	local seg = K.frame(c, 16, 98, W.Card - 32, 64, 0.58, CONFIG.Black, 12)
	local w = (W.Card - 40) / 3
	local sizes = {}
	local function paintSize()
		for i, o in ipairs(sizes) do
			K.select(o.b, i == S.size)
			K.turn(o.t, { TextTransparency = i == S.size and 0 or 0.4 })
		end
	end
	for i, name in ipairs({ "Tiny", "Normal", "Giant" }) do
		local b = K.press(seg, 4 + (i - 1) * w, 4, w, 56, 1, function()
			S.size = i
			paintSize()
		end)
		sizes[i] = { b = b, t = K.text(b, 25, name, 0, 0, w, { Size = UDim2.fromScale(1, 1), TextXAlignment = MID }) }
	end
	S.building = true
	paintSize()
	local go, be
	K.stepper(c, 16, 178, W.Card - 32, function()
		return S.spawn
	end, function(v)
		S.spawn = v
		go("Spawn " .. v)
	end, CONFIG.MaxAnimals)
	local _
	_, go = K.button(c, 16, 262, W.Card - 32, 72, "Spawn " .. S.spawn, { yellow = true, px = 32 }, function()
		local e = E.pick
		if e then
			K.fire("SpawnAnimal", e.Name, S.spawn, S.size, K.look())
			K.note("Spawned " .. S.spawn .. " " .. e.Name)
		end
	end)
	_, be = K.button(c, 16, 346, W.Card - 32, 64, "Be this animal", { px = 26 }, function()
		local e = E.pick
		if S.animal then
			S.animal = nil
			K.fire("BeAnimal", nil)
			K.note("You are yourself again")
		elseif e then
			S.animal = e
			K.fire("BeAnimal", e.Name, S.size)
			K.note("You are now " .. e.Name)
		end
		be(S.animal and "Be yourself again" or "Be this animal")
	end)
	K.start(E, CONFIG.Animals)
	return E
end

function P.Pirates()
	local f = K.pageFrame("Pirates")
	local E = { f = f, rows = {} }
	UI.pirates = E
	local c = K.card(f, W.CardX, W.Top, W.Card, W.H)
	E.name = K.text(c, 40, "", 12, 26, W.Card - 24, { TextXAlignment = MID, Cut = true })
	local go, lit
	local put = K.stepper(c, 16, 108, W.Card - 32, function()
		return S.crew
	end, function(v)
		S.crew = v
		lit(v)
		go("Spawn " .. v)
	end, CONFIG.MaxPirates)
	lit = K.quick(c, 184, { 1, 5, 10, 20 }, put)
	lit(S.crew)
	local _
	_, go = K.button(c, 16, 262, W.Card - 32, 72, "Spawn " .. S.crew, { yellow = true, px = 32 }, function()
		local e = E.pick
		if e then
			K.fire("SpawnPirate", e.Name, S.crew, K.look())
			K.note("Spawned " .. S.crew .. " " .. e.Name)
		end
	end)
	K.button(c, 16, 346, W.Card - 32, 64, "Remove all", { red = true, px = 26 }, function()
		K.ask("Remove all pirates", "Every pirate in this world", "The animals stay.", "Hold to remove", function()
			K.fire("RemovePirates")
			K.note("All pirates are gone")
		end)
	end)
	local function choose(e)
		E.pick = e
		E.name.Text = e.Name
		for o, b in pairs(E.rows) do
			K.select(b, o == e)
		end
	end
	local high = (W.H - 12 * (#CONFIG.Pirates - 1)) / #CONFIG.Pirates
	for i, e in ipairs(CONFIG.Pirates) do
		local b = K.press(f, W.X, W.Top + (i - 1) * (high + 12), W.Grid, high, 0.945, function()
			choose(e)
		end)
		b.Name = e.Name
		E.rows[e] = b
		K.text(b, 36, e.Name, 26, high / 2 - 45, 380)
		K.text(b, 25, e.Text or "", 26, high / 2 + 5, 380, { T = 0.4 })
		K.picture(b, e, high - 20, W.Grid - high / 2 - 10, high / 2)
	end
	if CONFIG.Pirates[1] then
		choose(CONFIG.Pirates[1])
	end
	return E
end

function P.World()
	local f = K.pageFrame("World")
	local E = { f = f }
	local c = K.card(f, W.X, W.Top, W.Width, 142)
	local label = K.text(c, 46, "", 24, 16, 220)
	local part = K.text(c, 24, "", 26, 80, 200, { T = 0.45 })
	local tw = 574
	local track = K.frame(c, 262, 66, tw, 10, 0, CONFIG.White, 5)
	local night, dawn, day = Color3.fromRGB(58, 70, 104), Color3.fromRGB(217, 154, 99), Color3.fromRGB(169, 203, 216)
	K.new("UIGradient", { Name = "Day", Color = ColorSequence.new({ ColorSequenceKeypoint.new(0, night), ColorSequenceKeypoint.new(0.24, dawn), ColorSequenceKeypoint.new(0.34, day), ColorSequenceKeypoint.new(0.64, day), ColorSequenceKeypoint.new(0.76, dawn), ColorSequenceKeypoint.new(0.86, night), ColorSequenceKeypoint.new(1, Color3.fromRGB(38, 46, 74)) }) }, track)
	local dot = K.frame(track, 0, 0, 30, 30, 0, CONFIG.Text, "round")
	dot.AnchorPoint = Vector2.new(0.5, 0.5)
	for i, name in ipairs({ "Night", "Morning", "Day", "Evening", "Night" }) do
		local t = K.text(c, 20, name, 262 + (i - 1) * tw / 4, 92, 120, { T = 0.5, TextXAlignment = i == 1 and Enum.TextXAlignment.Left or i == 5 and RIGHT or MID })
		t.AnchorPoint = Vector2.new(i == 1 and 0 or i == 5 and 1 or 0.5, 0)
	end
	local function paint(h)
		dot.Position = UDim2.fromScale(h / 24, 0.5)
		label.Text = K.clock(h)
		part.Text = h >= 5 and h < 11 and "Morning" or h >= 11 and h < 17 and "Day" or h >= 17 and h < 21 and "Evening" or "Night"
	end
	K.drag(c, 246, 32, tw + 32, 78, function(px, done)
		local p = math.clamp((px - track.AbsolutePosition.X) / math.max(1, track.AbsoluteSize.X), 0, 1)
		S.hour = math.min(math.floor(p * 288 + 0.5) / 12, 23.9)
		paint(S.hour)
		if done then
			K.fire("Time", S.hour)
		end
	end).Name = "DragTime"
	K.text(f, 26, "Weather", 20, 252, 300)
	local tiles = {}
	local function paintWeather()
		for name, b in pairs(tiles) do
			K.select(b, S.weather == name)
		end
	end
	for i, name in ipairs(Q.Weather) do
		tiles[name] = K.button(f, 18 + (i - 1) * 219, 294, 207, 74, name, nil, function()
			S.weather = name
			K.fire("Weather", name)
			paintWeather()
		end)
	end
	paintWeather()
	local s = K.card(f, W.X, 382, W.Width, 140)
	K.slider(s, 24, 38, 500, "World speed", "world", Q.World, 4)
	K.text(s, 24, "Slows down or speeds up\neverything except you.", 572, 36, 280, { H = 68, T = 0.45 })
	function E.show()
		if not S.drag then
			S.hour = Lighting.ClockTime
			paint(S.hour)
		end
	end
	return E
end

function P.Me()
	local f = K.pageFrame("Me")
	for i, p in ipairs(Q.Powers) do
		K.toggle(f, W.X + (i - 1) % 2 * 438, W.Top + math.floor((i - 1) / 2) * 74, 426, 66, p[1], p[2])
	end
	local c = K.card(f, W.X, 400, W.Width, 122)
	K.slider(c, 26, 24, 376, "Walk speed", "walk", Q.Speeds, 2)
	K.slider(c, 462, 24, 376, "Jump height", "jump", Q.Speeds, 2)
	return { f = f }
end

function K.ask(title, name, text, yes, fn)
	if S.cover then
		return
	end
	local card, close, open = K.sheet(500, 240, title)
	K.text(card, 26, name, 26, 72, 448, { Cut = true })
	K.text(card, 23, text, 26, 108, 448, { T = 0.45, Cut = true })
	K.button(card, 24, 156, 220, 64, "Cancel", { px = 27 }, close)
	K.hold(K.button(card, 256, 156, 220, 64, yes, { red = true, px = 27 }), function()
		close()
		fn()
	end)
	open()
end

function K.goto(i)
	local prev = S.page
	if prev == i and S.open and not S.opening then
		return
	end
	K.turn(UI.pill, { Position = UDim2.fromOffset(4 + (i - 1) * UI.tabWidth, 4) }, 0.18)
	for j, t in ipairs(UI.tabs) do
		K.turn(t, { TextColor3 = j == i and CONFIG.Dark or CONFIG.Text, TextTransparency = j == i and 0 or 0.25 }, 0.18)
	end
	local e = S.pages[i]
	if not e then
		S.building = true
		e = P[Q.Pages[i]]()
		S.building = false
		S.pages[i] = e
	end
	if prev and prev ~= i then
		K.settle(S.pages[prev].f)
		S.pages[prev].f.Visible = false
	end
	S.page = i
	e.f.Visible = true
	if e.show then
		e.show()
	end
	task.defer(function()
		if S.page == i and e.list then
			e.list.paint()
		end
	end)
	if prev ~= i and S.open and not S.opening then
		K.enter(e.f)
	end
end

function K.show(on)
	if S.open == on or os.clock() < (S.lock or 0) then
		return
	end
	S.open = on
	S.lock = os.clock() + 0.22
	if on then
		player:SetAttribute("OpenUI", "Creative")
		UI.stage.Visible = true
		UI.dim.Visible = true
		UI.blur.Enabled = true
		if S.touchBefore == nil then
			S.touchBefore = GuiService.TouchControlsEnabled
			GuiService.TouchControlsEnabled = false
		end
		S.opening = true
		K.settle(UI.window)
		K.goto(S.page or 1)
		S.opening = false
		K.slide(UI.window, UDim2.fromScale(0.5, 0.5), -28, 0, 0.4, QUINT)
		K.fade(UI.window, true, 0.4)
	else
		if S.closeCover then
			S.closeCover()
		end
		S.drag = nil
		if S.touchBefore ~= nil then
			GuiService.TouchControlsEnabled = S.touchBefore
			S.touchBefore = nil
		end
		if player:GetAttribute("OpenUI") == "Creative" then
			player:SetAttribute("OpenUI", nil)
		end
		S.noteId = (S.noteId or 0) + 1
		K.tween(UI.note, { TextTransparency = 1 })
		K.tween(UI.noteStroke, { Transparency = 1 })
		K.slide(UI.window, UDim2.fromScale(0.5, 0.5), 0, -14, 0.16, QUAD)
		K.fade(UI.window, false, 0.16, function()
			UI.stage.Visible = false
			UI.dim.Visible = false
			UI.blur.Enabled = false
		end)
	end
	UI.open.Interactable = not on
	K.tween(UI.open, { BackgroundTransparency = on and 1 or 0.08 })
	K.tween(UI.openIcon, { ImageTransparency = on and 1 or 0 })
	K.tween(UI.dim, { BackgroundTransparency = on and CONFIG.DimTransparency or 1 }, on and 0.18 or 0.14)
	K.tween(UI.blur, { Size = on and CONFIG.BlurSize or 0 }, on and 0.18 or 0.14)
end

function K.build()
	UI.gui = K.new("ScreenGui", { Name = "HorizonCreative", ResetOnSpawn = false, IgnoreGuiInset = true, DisplayOrder = 59, ZIndexBehavior = Enum.ZIndexBehavior.Sibling }, playerGui)
	pcall(function()
		UI.gui.ScreenInsets = Enum.ScreenInsets.None
	end)
	UI.action = K.new("BindableEvent", { Name = "Action" }, UI.gui)
	UI.models = game:GetService("ReplicatedStorage"):FindFirstChild("AnimalPreviews")
	UI.blur = K.new("BlurEffect", { Name = "HorizonCreativeBlur", Size = 0, Enabled = false }, Lighting)
	UI.dim = K.new("TextButton", { Name = "Dim", Text = "", AutoButtonColor = false, Modal = true, Size = UDim2.fromScale(1, 1), BackgroundColor3 = CONFIG.DimColor, BackgroundTransparency = 1, BorderSizePixel = 0, Visible = false }, UI.gui)
	UI.stage = K.new("Frame", { Name = "Stage", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(1558, 720), BackgroundTransparency = 1, Visible = false }, UI.gui)
	UI.fit = K.new("UIScale", {}, UI.stage)
	UI.over = K.new("TextButton", { Name = "Over", Text = "", AutoButtonColor = false, Size = UDim2.fromScale(1, 1), BackgroundColor3 = CONFIG.DimColor, BackgroundTransparency = 1, BorderSizePixel = 0, ZIndex = 5, Visible = false }, UI.gui)
	UI.overStage = K.new("Frame", { Name = "OverStage", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(1558, 720), BackgroundTransparency = 1 }, UI.over)
	UI.overFit = K.new("UIScale", {}, UI.overStage)
	local top = K.new("Frame", { Name = "NoteStage", AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.fromScale(0.5, 0), Size = UDim2.fromOffset(1280, 60), BackgroundTransparency = 1, ZIndex = 9 }, UI.gui)
	UI.noteFit = K.new("UIScale", {}, top)
	UI.note = K.new("TextLabel", { Name = "Note", AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 8), Size = UDim2.fromOffset(900, 46), BackgroundTransparency = 1, Font = CONFIG.Font, TextSize = 42, TextColor3 = CONFIG.White, TextTransparency = 1, Text = "" }, top)
	UI.noteStroke = K.new("UIStroke", { Color = CONFIG.Black, Thickness = 1, Transparency = 1 }, UI.note)
	local function fit()
		local v = UI.gui.AbsoluteSize
		if v.X > 1 then
			local under = math.max(GuiService.TopbarInset.Max.Y, 36) + 6
			local high = math.max(v.Y * (v.Y > 600 and 0.6 or 0.72), 320)
			high = math.min(high, v.Y - under - 26, v.X * 0.9 * W.Size.Y / W.Size.X)
			UI.fit.Scale = high / W.Size.Y * CONFIG.MenuScale
			UI.stage.Position = UDim2.new(0.5, 0, 0, math.max(v.Y / 2, under + high / 2))
			UI.overFit.Scale = UI.fit.Scale
			UI.noteFit.Scale = math.max(math.min(v.Y / 720, v.X / 1280), 0.2)
		end
	end
	UI.gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(fit)
	GuiService:GetPropertyChangedSignal("TopbarInset"):Connect(fit)
	fit()
	UI.window = K.new("Frame", { Name = "Window", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(W.Size.X, W.Size.Y), BackgroundColor3 = CONFIG.Panel, BackgroundTransparency = CONFIG.PanelTransparency, BorderSizePixel = 0, Active = true }, UI.stage)
	K.corner(UI.window, 14)
	K.button(UI.window, 18, 18, 136, 64, "Back", nil, function()
		K.show(false)
	end).Name = "Back"
	local bar = K.frame(UI.window, 166, 18, 716, 64, 0.58, CONFIG.Black, 12)
	UI.tabWidth = 708 / #Q.Pages
	UI.pill = K.frame(bar, 4, 4, UI.tabWidth, 56, 0, CONFIG.Accent)
	UI.tabs = {}
	for i, name in ipairs(Q.Pages) do
		local b = K.press(bar, 4 + (i - 1) * UI.tabWidth, 0, UI.tabWidth, 64, 1, function()
			K.goto(i)
		end)
		b.Name = "Tab" .. name
		UI.tabs[i] = K.text(b, 28, name, 0, 0, UI.tabWidth, { Size = UDim2.fromScale(1, 1), TextXAlignment = MID })
	end
	player:GetAttributeChangedSignal("OpenUI"):Connect(function()
		if S.open and player:GetAttribute("OpenUI") ~= "Creative" then
			S.lock = 0
			K.show(false)
		end
	end)
	UserInputService.InputBegan:Connect(function(input, processed)
		if not processed and input.KeyCode == CONFIG.OpenKey and not UserInputService:GetFocusedTextBox() and K.allowed() then
			K.show(not S.open)
		end
	end)
	K.openButton()
end

function K.allowed()
	return player:GetAttribute("Creative") == true
end

function K.openButton()
	local gui = K.new("ScreenGui", { Name = "HorizonCreativeButton", ResetOnSpawn = false, DisplayOrder = 39, ZIndexBehavior = Enum.ZIndexBehavior.Sibling, Enabled = K.allowed() }, playerGui)
	pcall(function()
		gui.ScreenInsets = Enum.ScreenInsets.DeviceSafeInsets
		gui.ClipToDeviceSafeArea = false
	end)
	local b = K.new("TextButton", { Name = "Open", Text = "", AutoButtonColor = false, Size = UDim2.fromOffset(44, 44), BackgroundColor3 = Color3.fromRGB(17, 18, 22), BackgroundTransparency = 0.08, BorderSizePixel = 0 }, gui)
	K.corner(b, "round")
	local glow = K.frame(b, 4, 4, 36, 36, 1, CONFIG.White, "round")
	UI.open = b
	UI.openIcon = K.new("ImageLabel", { Name = "Icon", BackgroundTransparency = 1, Image = CONFIG.ButtonIcon, ImageColor3 = CONFIG.White, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(20, 20) }, b)
	b.InputBegan:Connect(function(input)
		if input.UserInputType == TYPE.Touch or input.UserInputType == TYPE.MouseButton1 then
			K.tween(glow, { BackgroundTransparency = 0.93 }, 0.08)
		end
	end)
	b.InputEnded:Connect(function()
		K.tween(glow, { BackgroundTransparency = 1 }, 0.12)
	end)
	K.tap(b, function()
		K.show(true)
	end)
	local function place()
		local at
		for _, n in ipairs({ { "HorizonAdminButton", "Open" }, { "HorizonPlayerList", "PlayersButton" } }) do
			local other = playerGui:FindFirstChild(n[1])
			other = other and other:FindFirstChild(n[2], true)
			if not at and other and other.AbsoluteSize.X > 1 then
				at = other.AbsolutePosition - gui.AbsolutePosition + Vector2.new(other.AbsoluteSize.X + 8, 0)
			end
		end
		at = at or Vector2.new(math.max(0, GuiService.TopbarInset.Min.X - gui.AbsolutePosition.X) + 104, 12)
		b.Position = UDim2.fromOffset(at.X, at.Y)
	end
	player:GetAttributeChangedSignal("Creative"):Connect(function()
		gui.Enabled = K.allowed()
		if not gui.Enabled and S.open then
			S.lock = 0
			K.show(false)
		end
	end)
	task.spawn(function()
		while gui.Parent do
			place()
			task.wait(1)
		end
	end)
end

K.build()
