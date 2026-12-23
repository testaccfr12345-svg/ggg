local Players = game:GetService("Players")
local UserInputService = game:GetService("UserInputService")
local TweenService = game:GetService("TweenService")
local TextService = game:GetService("TextService")
local GuiService = game:GetService("GuiService")
local Lighting = game:GetService("Lighting")

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")

local CONFIG = {
	ShowTest = false,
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
	Sheet = "rbxassetid://0",
	IconNames = "user backpack paw-print cloud-sun users server rotate-ccw x bird ghost brick-wall shield drumstick swords waves scan-eye dna hammer infinity eye-off footprints chevrons-up maximize-2 search trash minus plus chevron-right chevron-left heart cloud-rain skull arrow-up sunrise sun moon cloud-rain-wind cloud-lightning gauge zap activity package feather megaphone map-pin magnet eye snowflake cage rocket crosshair hand refresh-cw check shield-user users-round",
	MaxItem = 9999,
	MaxAnimals = 20,
}

local W = { Size = Vector2.new(1080, 560), X = 202, Width = 860, Top = 84, Card = 272, Grid = 572, H = 458 }
local S = { on = {}, sliders = {}, page = nil, open = false, amount = 1, spawn = 1, size = 2, chip = {}, search = { "", "", "" }, fx = {}, lists = {}, target = nil, weather = "Clear", playerState = {}, icons = {} }
local UI = {}
local K = {}
local P = {}
local Q = {}

local touch = UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled
local MID = Enum.TextXAlignment.Center
local RIGHT = Enum.TextXAlignment.Right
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
		t[k] = v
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
		if input.UserInputType == Enum.UserInputType.Touch then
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
	label = K.text(b, 25, name, 57, 0, w - 105, { Size = UDim2.fromOffset(w - 105, h) })
	state = K.text(b, 22, "Off", w - 66, 0, 50, { Size = UDim2.fromOffset(50, h), TextXAlignment = RIGHT })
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
		if input.UserInputType == Enum.UserInputType.Touch or input.UserInputType == Enum.UserInputType.MouseButton1 then
			S.drag = { input = input, fn = fn, x = input.Position.X }
			fn(input.Position.X, false)
		end
	end)
	return hit
end

UserInputService.InputChanged:Connect(function(input)
	local d = S.drag
	if d and (input == d.input or input.UserInputType == Enum.UserInputType.MouseMovement and d.input.UserInputType == Enum.UserInputType.MouseButton1) then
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

function K.search(parent, x, y, w, hint, fn)
	local box = K.frame(parent, x, y, w, 54, 0.66, CONFIG.Black)
	K.new("UIStroke", { Color = CONFIG.Text, Transparency = 0.84, Thickness = 1, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, box)
	K.icon(box, "search", 25, 29, 27, 0.3)
	local input = K.new("TextBox", { Name = "Input", Text = "", PlaceholderText = hint, ClearTextOnFocus = false, Position = UDim2.fromOffset(54, 0), Size = UDim2.new(1, -66, 1, 0), BackgroundTransparency = 1, Font = CONFIG.Font, TextSize = math.floor(25 * CONFIG.FontScale + 0.5), TextColor3 = CONFIG.Text, PlaceholderColor3 = Color3.fromRGB(130, 127, 119), TextXAlignment = Enum.TextXAlignment.Left, ClipsDescendants = true }, box)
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
		local b = K.press(parent, px, y, w, 48, 0.945, function()
			if get() == i then
				return
			end
			set(i)
			for j, o in ipairs(buttons) do
				K.select(o.b, j == i)
				K.tween(o.t, { TextTransparency = j == i and 0 or 0.28 })
			end
		end)
		local t = K.text(b, 24, name, 0, 0, w, { Size = UDim2.fromScale(1, 1), TextXAlignment = MID, TextTransparency = i == get() and 0 or 0.28 })
		K.select(b, i == get(), true)
		buttons[i] = { b = b, t = t }
		px += w + 8
	end
end

function K.head(parent, userId, size, x, y)
	return K.new("ImageLabel", { Name = "Head", Image = "rbxthumb://type=AvatarHeadShot&id=" .. userId .. "&w=150&h=150", BackgroundColor3 = Color3.fromRGB(56, 66, 62), BorderSizePixel = 0, Position = UDim2.fromOffset(x, y), Size = UDim2.fromOffset(size, size) }, parent)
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
	K.new("UIStroke", { Color = CONFIG.Text, Transparency = 0.84, Thickness = 1, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, box)
	input = K.new("TextBox", { Name = "Amount", Text = tostring(get()), ClearTextOnFocus = true, Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Font = CONFIG.Font, TextSize = math.floor(30 * CONFIG.FontScale + 0.5), TextColor3 = CONFIG.Text, TextXAlignment = MID }, box)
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
	elseif root:IsA("UIStroke") then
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

function K.fade(root, show, time, after)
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
	local info = TweenInfo.new(time, Enum.EasingStyle.Sine, show and Enum.EasingDirection.Out or Enum.EasingDirection.In)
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
function K.pageFrame(name)
	return K.new("Frame", { Name = name, Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Visible = false }, UI.window)
end

function K.card(parent, x, y, w, h)
	return K.frame(parent, x, y, w, h, 0.78, CONFIG.Black)
end

function K.get(key)
	return function()
		return S.on[key] == true
	end
end

function K.set(key)
	return function(v)
		S.on[key] = v
		K.fire("Toggle", key, v)
	end
end

function K.addToggle(page, ...)
	local a = { ... }
	local key = a[7]
	local _, paint = K.toggle(page, a[1], a[2], a[3], a[4], a[5], a[6], key, K.get(key), K.set(key))
	table.insert(S.paints, paint)
end

function K.addSlider(parent, x, y, w, icon, name, key, stops, base)
	S.sliders[key] = S.sliders[key] or base
	local paint = K.slider(parent, x, y, w, icon, name, stops, function()
		return S.sliders[key]
	end, function(i)
		S.sliders[key] = i
		K.fire("Slider", key, stops[i])
	end)
	table.insert(S.resets, function()
		S.sliders[key] = base
		paint(false)
	end)
end

S.paints = {}
S.resets = {}

Q.Speeds = { "0.5x", "1x", "1.5x", "2x", "3x", "4x", "5x", "7x", "10x" }
Q.Sizes = { "Tiny", "Small", "Normal", "Big", "Giant" }
Q.World = { "Stopped", "0.25x", "0.5x", "1x", "2x", "3x", "5x", "10x" }
Q.Weather = { { "sun", "Clear" }, { "cloud-rain", "Rain" }, { "cloud-rain-wind", "Heavy rain" }, { "cloud-lightning", "Storm" } }
Q.Powers = {
	{ "bird", "Fly", "fly" }, { "ghost", "Ghost", "ghost" }, { "brick-wall", "Noclip", "noclip" },
	{ "shield", "No damage", "nodamage" }, { "drumstick", "No hunger", "nohunger" }, { "swords", "One hit kill", "onehit" },
	{ "waves", "Walk on water", "waterwalk" }, { "scan-eye", "X-ray", "xray" }, { "dna", "All genetics", "genetics" },
	{ "hammer", "Free building", "freebuild" }, { "infinity", "Nothing runs out", "infinite" }, { "eye-off", "Hide UI", "hideui" },
}
Q.ItemChips = { "All", "Recent", "Tools", "Armor", "Food", "Parts", "Build" }
Q.AnimalChips = { "All", "Land", "Sea", "Birds", "Zombies" }
Q.Items = {}
for row in string.gmatch("planks|Planks|129088461418397|Parts;stone|Stone|122804890575974|Parts;leaves|Leaves|82470519762109|Parts;rope|Rope|81966258522603|Parts;fiber|Fiber|113015461498077|Parts;scrap|Scrap|118791823989532|Parts;plastic|Plastic|98348879058478|Parts;nails|Nails|72961033569368|Parts;hide|Hide|118631008408737|Parts;cup_clean|Clean Water Cup|136595056395928|Food;cup_sea|Seawater Cup|118764254337614|Food;cup_empty|Empty Cup|119082157686558|Parts;stone_axe|Stone Axe|110300861855927|Tools;stone_pickaxe|Stone Pickaxe|84184771172270|Tools;stone_spear|Stone Spear|138204638081343|Tools;wooden_club|Wooden Club|77083485217621|Tools;stone_sword|Stone Sword|88615123507235|Tools;torch|Torch|100571972523224|Tools;bow|Bow|130103911939072|Tools;stone_arrows|Stone Arrows|74364960087355|Tools;wooden_shield|Wooden Shield|104624286311499|Tools;building_hammer|Building Hammer|76759990540222|Tools;hide_helmet|Leather Helmet|117121110655857|Armor;hide_chest|Leather Chestplate|104913321021217|Armor;hide_gloves|Leather Gloves|75089366205178|Armor;hide_legs|Leather Leggings|112153135369550|Armor;hide_boots|Leather Boots|128266658952321|Armor;fur_helmet|Reinforced Helmet|127283964841228|Armor;fur_chest|Reinforced Chestplate|103330538548199|Armor;fur_gloves|Reinforced Gloves|133588759280218|Armor;fur_legs|Reinforced Leggings|129513837280779|Armor;fur_boots|Reinforced Boots|127544292395636|Armor;metal_helmet|Metal Helmet|119088424260203|Armor;metal_chest|Metal Chestplate|92345987826327|Armor;metal_gloves|Metal Gloves|84350319899609|Armor;metal_legs|Metal Leggings|108944459176389|Armor;metal_boots|Metal Boots|109473064591853|Armor;goggles|Snorkel Goggles|102701063505862|Armor;map|Map||Tools;compass|Compass||Tools;grappling_hook|Grappling Hook|102285712083860|Tools;iron_sword|Iron Sword|78111284241816|Tools;cutlass|Cutlass|112284488051687|Tools;captain_cutlass|Captain Cutlass|135758669773644|Tools;iron_spear|Iron Spear|79879936496416|Tools;metal_axe|Metal Axe|125777492394826|Tools;metal_pickaxe|Metal Pickaxe|140469688295433|Tools;knife|Knife|137066772736595|Tools;fishing_rod|Fishing Rod|128362225839181|Tools;hoe|Hoe|115021336591817|Tools;building_plan|Building Plan|131151985925398|Tools;high_stone_wall|High External Stone Wall|78933244212353|Build;high_wood_wall|High External Wooden Wall|132305955671811|Build;high_stone_gate|High External Stone Gate|92726586271337|Build;high_wood_gate|High External Wooden Gate|73690647285641|Build;wood_barricade|Wooden Barricade Cover|116047983077857|Build;crafting_table|Crafting Table|77660650469145|Build;campfire|Campfire|93947364989112|Build;forge|Forge|91620766368422|Build;drying_rack|Drying Rack|120068116177287|Build;compost_bin|Compost Bin|103964804193322|Build;preserving_box|Preserving Box|79294207627116|Build;fish_trap|Fish Trap|107607537583621|Build;chest|Chest|70784583582289|Build;big_chest|Big Chest|139782369718145|Build;wooden_sign|Wooden Sign|132419593722671|Build;wall_torch|Wall Torch|84819173291890|Build;ground_torch|Ground Torch|108607877043130|Build;bed|Bed|76489627063424|Build;sleeping_mat|Sleeping Mat|136516912256855|Build;wooden_table|Wooden Table|123332647540133|Build;chair|Chair|74027615161615|Build;cooking_pot|Cooking Pot|131599955851243|Build;rain_collector|Rain Collector|80909783306050|Build;bear_trap|Bear Trap|136753581668149|Tools;armor_stand|Armor Stand|125171351783402|Build;raw_meat|Raw Meat|132967065978289|Food;cooked_meat|Cooked Meat|121214031929295|Food;spoiled_food|Spoiled Food|126648767821539|Food;jerky|Jerky|95433575860289|Food;spoiled_jerky|Spoiled Jerky|108567777603534|Food;berries|Berries|117861979917399|Food;bread|Bread|100143290058866|Food;soup|Soup|101561840508174|Food;bandage|Bandage|75081476016791|Food;wooden_bucket|Wooden Bucket|136749813499033|Tools;bucket_sand|Bucket of Sand|110822296475492|Tools;bucket_seawater|Bucket of Seawater|97882506747401|Tools;barrel_storage|Storage Barrel|97604290698264|Build;barrel_water|Water Barrel|122559868213528|Build;string|String|74525926632919|Parts;vault|Vault|100597573148765|Build;fertilizer|Fertilizer||Parts;metal_ore|Metal Ore|120363095737311|Parts;coal|Coal|75577022616992|Parts;metal_ingot|Metal Ingot|120251139279768|Parts;glass|Glass|124800573504389|Parts;salt|Salt|97152920787432|Parts;carrot|Carrot|77236087233843|Food;potato|Potato|71429057009457|Food;wheat|Wheat|74495187023868|Parts;carrot_seeds|Carrot Seeds|82989312491076|Parts;potato_seeds|Potato Seeds|80751593222607|Parts;wheat_seeds|Wheat Seeds|72739257254088|Parts;raw_fish|Raw Fish|75522883477679|Food;raw_clownfish|Raw Clownfish|124193573749956|Food;raw_blue_tang|Raw Blue Tang|136113339450277|Food;raw_damsel|Raw Yellowbelly Damsel|104950596914823|Food;raw_sergeant_major|Raw Sergeant Major|118924954387782|Food;cooked_fish|Cooked Fish|76633596253258|Food;cooked_clownfish|Cooked Clownfish|132052099846055|Food;cooked_blue_tang|Cooked Blue Tang|73714496568156|Food;cooked_damsel|Cooked Yellowbelly Damsel|107586290778062|Food;cooked_sergeant_major|Cooked Sergeant Major|104114599816258|Food", "[^;]+") do
	local id, name, image, kind = string.match(row, "^([^|]*)|([^|]*)|([^|]*)|([^|]*)$")
	table.insert(Q.Items, { id = id, name = name, image = image ~= "" and "rbxassetid://" .. image or "", kind = kind })
end
Q.Animals = {}
for kind, names in string.gmatch("Land:Bear,Beaver,Boar,Buffalo,Camel,Capybara,Chimpanzee,Cockroach,Cow,Deer,Elephant,Giraffe,Goat,Hippo,Lion,Panda,Pig,Rabbit,Rat,Reindeer,Snake,Squirrel,Tiger,Wolf;Sea:Crab,Crocodile,Dolphin,Fish,Octopus,Orca,Penguin,Seal,Shark,Starfish,Walrus,Whale;Birds:Dove,Eagle,Hen;Zombies:Zombie;", "(%a+):([^;]+);") do
	for name in string.gmatch(names, "[^,]+") do
		table.insert(Q.Animals, { name = name, kind = kind })
	end
end
table.sort(Q.Animals, function(a, b)
	if (a.kind == "Zombies") ~= (b.kind == "Zombies") then
		return b.kind == "Zombies"
	end
	return a.name < b.name
end)
Q.ItemById = {}
for _, it in ipairs(Q.Items) do
	Q.ItemById[it.id] = it
end

function K.itemPicture(parent, item, size, x, y, px)
	local img = K.new("ImageLabel", { Name = "Picture", BackgroundTransparency = 1, Image = item.image, ScaleType = Enum.ScaleType.Fit, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(x, y), Size = UDim2.fromOffset(size, size) }, parent)
	local name = K.text(parent, px or 17, item.name, x - size / 2 - 9, y - size / 2, size + 18, { Name = "Fallback", Size = UDim2.fromOffset(size + 18, size), TextXAlignment = MID, TextWrapped = true, Visible = item.image == "" })
	return img, name
end

function K.checkPictures(list)
	S.pictureJob = (S.pictureJob or 0) + 1
	local job = S.pictureJob
	task.delay(1.5, function()
		if S.pictureJob ~= job then
			return
		end
		for _, e in ipairs(list) do
			if e[1].Parent then
				e[2].Visible = not e[1].IsLoaded
			end
		end
	end)
end

function K.modelPicture(parent, name, size, x, y)
	local source = UI.models and UI.models:FindFirstChild(name)
	if not source then
		return K.icon(parent, name == "Zombie" and "skull" or "paw-print", size * 0.62, x, y, 0.35)
	end
	local view = K.new("ViewportFrame", { Name = "Model", BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(x, y), Size = UDim2.fromOffset(size, size), Ambient = Color3.fromRGB(170, 170, 170), LightColor = CONFIG.White, LightDirection = Vector3.new(-1, -1, -0.6) }, parent)
	local copy = source:Clone()
	copy.Parent = view
	local cf, box = copy:GetBoundingBox()
	local cam = K.new("Camera", { FieldOfView = 30 }, view)
	local far = box.Magnitude / 2 / math.tan(math.rad(15)) * 1.05
	cam.CFrame = CFrame.lookAt(cf.Position + (cf.LookVector * 0.8 + cf.RightVector * 0.6 + Vector3.new(0, 0.3, 0)).Unit * far, cf.Position)
	view.CurrentCamera = cam
	return view
end

function P.Me()
	local f = K.pageFrame("Me")
	K.text(f, 27, "Your powers", W.X, 22, 400, { TextTransparency = 0.25 })
	local w = (W.Width - 24) / 3
	for i, m in ipairs(Q.Powers) do
		K.addToggle(f, W.X + ((i - 1) % 3) * (w + 12), W.Top + math.floor((i - 1) / 3) * 84, w, 74, m[1], m[2], m[3])
	end
	local c = K.card(f, W.X, 424, W.Width, 118)
	K.addSlider(c, 26, 28, 242, "footprints", "Walk speed", "walk", Q.Speeds, 2)
	K.addSlider(c, 309, 28, 242, "chevrons-up", "Jump height", "jump", Q.Speeds, 2)
	K.addSlider(c, 592, 28, 242, "maximize-2", "Your size", "size", Q.Sizes, 3)
	return f
end

function K.players()
	local list = {}
	for _, p in ipairs(Players:GetPlayers()) do
		table.insert(list, { id = p.UserId, name = p.DisplayName, user = p.Name, me = p == player })
	end
	if CONFIG.ShowTest then
		for _, q in ipairs({ { 261, "Shedletsky", "Shedletsky" }, { 2, "Nova", "novaaa22" }, { 156, "Milo", "milo_builds" }, { 3, "Jane Doe", "Jane_Doe" }, { 1, "Sam", "sam_b" } }) do
			table.insert(list, { id = q[1], name = q[2], user = q[3] })
		end
	end
	table.sort(list, function(a, b)
		if a.me ~= b.me then
			return a.me == true
		end
		return string.lower(a.name) < string.lower(b.name)
	end)
	return list
end

function K.playerById(id)
	for _, p in ipairs(K.players()) do
		if p.id == id then
			return p
		end
	end
end

function K.look()
	local cam = workspace.CurrentCamera
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = { player.Character }
	local hit = workspace:Raycast(cam.CFrame.Position, cam.CFrame.LookVector * 1000, params)
	return hit and hit.Position or cam.CFrame.Position + cam.CFrame.LookVector * 60
end

function P.Items()
	local f = K.pageFrame("Items")
	local E = { f = f }
	UI.items = E
	K.search(f, W.X, 18, 340, "Search items", function(t)
		S.search[1] = t
		E.fill()
	end)
	K.button(f, W.X + 352, 18, 220, 54, "Clear inventory", { icon = "trash", px = 23, isz = 23 }, function()
		K.ask("Clear inventory", "Everything you carry is gone for good.", "Clear", function()
			K.fire("ClearInventory", player.UserId)
		end)
	end)
	S.chip.items = 1
	K.chips(f, W.X, W.Top, Q.ItemChips, function()
		return S.chip.items
	end, function(i)
		S.chip.items = i
		E.fill()
	end)
	E.list = K.list(f, W.X, 144, W.Grid, 398)
	E.none = K.text(f, 24, "Nothing found", W.X, 310, W.Grid, { TextXAlignment = MID, TextTransparency = 0.5, Visible = false })
	local c = K.card(f, W.X + 588, W.Top, W.Card, W.H)
	E.card = c
	E.picture = K.new("Frame", { Name = "Big", BackgroundTransparency = 1, Position = UDim2.fromOffset(0, 12), Size = UDim2.fromOffset(W.Card, 100) }, c)
	E.name = K.text(c, 29, "", 10, 111, W.Card - 20, { TextXAlignment = MID, TextTruncate = Enum.TextTruncate.AtEnd })
	E.kind = K.text(c, 22, "", 10, 147, W.Card - 20, { TextXAlignment = MID, TextTransparency = 0.45 })
	local quick = {}
	local function paintQuick()
		for v, b in pairs(quick) do
			K.select(b, v == S.amount)
		end
	end
	local put = K.stepper(c, 16, 186, W.Card - 32, function()
		return S.amount
	end, function(v)
		S.amount = v
		paintQuick()
	end, 1, CONFIG.MaxItem)
	local qw = (W.Card - 32 - 24) / 4
	for i, v in ipairs({ 1, 100, 999, 9999 }) do
		local b = K.button(c, 16 + (i - 1) * (qw + 8), 250, qw, 48, tostring(v), { px = 22 }, function()
			put(v)
		end)
		quick[v] = b
	end
	paintQuick()
	local who = K.press(c, 16, 308, W.Card - 32, 58, 0.945, function()
		E.openWho()
	end)
	E.head = K.head(who, player.UserId, 40, 12, 9)
	K.corner(E.head, "round")
	E.who = K.text(who, 24, "To you", 64, 0, W.Card - 140, { Size = UDim2.fromOffset(W.Card - 140, 58), TextTruncate = Enum.TextTruncate.AtEnd })
	K.icon(who, "chevron-right", 24, W.Card - 56, 29, 0.4)
	E.give, E.giveText = K.button(c, 16, 382, W.Card - 32, 60, "Take", { yellow = true, px = 30 }, function()
		local it = E.pick
		if not it then
			return
		end
		if S.loot then
			K.fire("LootDrop", it.id, S.amount, K.look())
			K.note("Loot is falling")
			return
		end
		K.fire("GiveItem", S.target or player.UserId, it.id, S.amount)
		for i, id in ipairs(S.recent) do
			if id == it.id then
				table.remove(S.recent, i)
				break
			end
		end
		table.insert(S.recent, 1, it.id)
		S.recent[29] = nil
		local p = S.target and K.playerById(S.target)
		K.note(p and not p.me and "Gave " .. S.amount .. " " .. it.name .. " to " .. p.name or "You got " .. S.amount .. " " .. it.name)
	end)
	function E.paintWho()
		local p = S.target and K.playerById(S.target)
		if p and p.me then
			p = nil
		end
		if not p then
			S.target = nil
		end
		who.Visible = not S.loot
		E.head.Image = "rbxthumb://type=AvatarHeadShot&id=" .. (p and p.id or player.UserId) .. "&w=150&h=150"
		E.who.Text = p and "To " .. p.name or "To you"
		E.giveText(S.loot and "Drop it" or p and "Give" or "Take")
	end
	function E.openWho()
		K.choose(c, "Who gets it?", function(p)
			S.target = p.id
			E.paintWho()
		end)
	end
	function E.choose(it, tile)
		E.pick = it
		if E.tile then
			K.select(E.tile, false)
		end
		E.tile = tile
		if tile then
			K.select(tile, true)
		end
		for _, o in ipairs(E.picture:GetChildren()) do
			o:Destroy()
		end
		local img, name = K.itemPicture(E.picture, it, 98, W.Card / 2, 50, 24)
		name.Visible = false
		if it.image == "" then
			name.Visible = true
		end
		E.name.Text = it.name
		E.kind.Text = it.kind
	end
	function E.fill()
		local was = S.building
		S.building = true
		E.list.clear()
		E.tile = nil
		local source = Q.Items
		if S.chip.items == 2 then
			source = {}
			for _, id in ipairs(S.recent) do
				table.insert(source, Q.ItemById[id])
			end
		end
		local kind = Q.ItemChips[S.chip.items]
		local n = 0
		local pictures = {}
		for _, it in ipairs(source) do
			if (S.chip.items <= 2 or it.kind == kind) and (S.search[1] == "" or string.find(string.lower(it.name), S.search[1], 1, true)) then
				local x, y = (n % 7) * 82.6, math.floor(n / 7) * 83
				local b
				b = K.press(E.list.sc, x, y, 76, 76, 0.945, function()
					E.choose(it, b)
				end)
				b.Name = it.id
				local img, name = K.itemPicture(b, it, 58, 38, 38, 16)
				table.insert(pictures, { img, name })
				E.list.add(b, y, 76)
				if E.pick == it then
					E.tile = b
					K.select(b, true, true)
				end
				n += 1
			end
		end
		E.none.Visible = n == 0
		E.none.Text = S.chip.items == 2 and #S.recent == 0 and "Items you take show up here" or "Nothing found"
		E.list.finish(math.ceil(n / 7) * 83 - 7)
		K.checkPictures(pictures)
		S.building = was
	end
	E.fill()
	E.choose(Q.Items[1], E.list.rows[1].f)
	function E.show()
		E.paintWho()
		if S.chip.items == 2 then
			E.fill()
		end
	end
	return f, E
end

function P.Animals()
	local f = K.pageFrame("Animals")
	local E = { f = f }
	UI.animals = E
	K.search(f, W.X, 18, 340, "Search animals", function(t)
		S.search[2] = t
		E.fill()
	end)
	K.button(f, W.X + 352, 18, 220, 54, "Remove all", { icon = "trash", px = 23, isz = 23 }, function()
		K.ask("Remove all animals", "Every animal and zombie in this world goes away.", "Remove", function()
			K.fire("RemoveAnimals")
		end)
	end)
	S.chip.animals = 1
	K.chips(f, W.X, W.Top, Q.AnimalChips, function()
		return S.chip.animals
	end, function(i)
		S.chip.animals = i
		E.fill()
	end)
	E.list = K.list(f, W.X, 144, W.Grid, 300)
	E.none = K.text(f, 24, "Nothing found", W.X, 270, W.Grid, { TextXAlignment = MID, TextTransparency = 0.5, Visible = false })
	for i, m in ipairs({ { "heart", "Friendly", "friendly" }, { "paw-print", "Army", "army" }, { "cloud-rain", "Raining", "raining" }, { "skull", "Zombie waves", "waves" } }) do
		K.squareToggle(f, W.X + (i - 1) * 145, 456, 137, 86, m[1], m[2], m[3])
	end
	local c = K.card(f, W.X + 588, W.Top, W.Card, W.H)
	E.picture = K.new("Frame", { Name = "Big", BackgroundTransparency = 1, Position = UDim2.fromOffset(0, 8), Size = UDim2.fromOffset(W.Card, 104) }, c)
	E.name = K.text(c, 29, "", 10, 110, W.Card - 20, { TextXAlignment = MID })
	local seg = K.frame(c, 16, 158, W.Card - 32, 56, 0.55, CONFIG.Black)
	local pill = K.frame(seg, 3, 3, (W.Card - 38) / 3, 50, 0.8, CONFIG.Text, 8)
	local texts = {}
	for i, name in ipairs({ "Tiny", "Normal", "Giant" }) do
		local w = (W.Card - 38) / 3
		local b = K.press(seg, 3 + (i - 1) * w, 3, w, 50, 1, function()
			if S.size == i then
				return
			end
			S.size = i
			E.paintSize(false)
		end)
		texts[i] = K.text(b, 23, name, 0, 0, w, { Size = UDim2.fromScale(1, 1), TextXAlignment = MID })
	end
	function E.paintSize(instant)
		local goal = { Position = UDim2.fromOffset(3 + (S.size - 1) * (W.Card - 38) / 3, 3) }
		if instant then
			pill.Position = goal.Position
		else
			K.tween(pill, goal, 0.18)
		end
		for i, t in ipairs(texts) do
			t.TextTransparency = i == S.size and 0 or 0.4
		end
	end
	E.paintSize(true)
	E.normal = K.new("Frame", { Name = "Normal", BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1) }, c)
	K.stepper(E.normal, 16, 224, W.Card - 32, function()
		return S.spawn
	end, function(v)
		S.spawn = v
		E.paint()
	end, 1, CONFIG.MaxAnimals)
	local hw = (W.Card - 42) / 2
	E.be = K.button(E.normal, 16, 290, hw, 62, "Be it", { icon = "user" }, function()
		K.fire("BeAnimal", player.UserId, E.pick.name, S.size)
		K.note("You are now a " .. string.lower(E.pick.name))
	end)
	E.ride = K.button(E.normal, 26 + hw, 290, hw, 62, "Ride it", { icon = "arrow-up" }, function()
		K.fire("RideAnimal", E.pick.name, S.size)
		K.show(false)
	end)
	E.who = K.new("Frame", { Name = "Who", BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), Visible = false }, c)
	E.whoHead = K.head(E.who, player.UserId, 76, W.Card / 2 - 38, 230)
	K.corner(E.whoHead, "round")
	E.whoText = K.text(E.who, 24, "", 10, 318, W.Card - 20, { TextXAlignment = MID, TextTransparency = 0.2 })
	local _, setGo = K.button(c, 16, 382, W.Card - 32, 60, "Spawn", { yellow = true, px = 29 }, function()
		local a = E.pick
		local m = S.animalFor
		if m then
			local p = K.playerById(m.id)
			if p then
				K.fire(m.kind == "send" and "SendAnimal" or "BeAnimal", p.id, a.name, S.size)
				K.note(m.kind == "send" and "The " .. string.lower(a.name) .. " hunts " .. p.name or p.name .. " is now a " .. string.lower(a.name))
			end
			K.goto(5)
			return
		end
		K.fire("SpawnAnimal", a.name, S.spawn, S.size, K.look())
		K.note("Spawned " .. S.spawn .. " " .. a.name)
	end)
	function E.paint()
		local m = S.animalFor
		local p = m and K.playerById(m.id)
		E.normal.Visible = m == nil
		E.who.Visible = m ~= nil
		if m and p then
			E.whoHead.Image = "rbxthumb://type=AvatarHeadShot&id=" .. p.id .. "&w=150&h=150"
			E.whoText.Text = m.kind == "send" and "It hunts " .. p.name or p.name .. " turns into it"
		end
		setGo(m and (m.kind == "send" and "Send it" or "Turn into it") or "Spawn " .. S.spawn)
	end
	function E.choose(a, tile)
		E.pick = a
		if E.tile then
			K.select(E.tile, false)
		end
		E.tile = tile
		if tile then
			K.select(tile, true)
		end
		for _, o in ipairs(E.picture:GetChildren()) do
			o:Destroy()
		end
		K.modelPicture(E.picture, a.name, 102, W.Card / 2, 52)
		E.name.Text = a.name
	end
	function E.fill()
		local was = S.building
		S.building = true
		E.list.clear()
		E.tile = nil
		local kind = Q.AnimalChips[S.chip.animals]
		local n = 0
		for _, a in ipairs(Q.Animals) do
			if (S.chip.animals == 1 or a.kind == kind) and (S.search[2] == "" or string.find(string.lower(a.name), S.search[2], 1, true)) then
				local x, y = (n % 5) * 116, math.floor(n / 5) * 112
				local b
				b = K.press(E.list.sc, x, y, 108, 104, 0.945, function()
					E.choose(a, b)
				end)
				b.Name = a.name
				K.modelPicture(b, a.name, 66, 54, 41)
				K.text(b, 21, a.name, 0, 72, 108, { TextXAlignment = MID, TextTransparency = 0.15 })
				E.list.add(b, y, 104)
				if E.pick == a then
					E.tile = b
					K.select(b, true, true)
				end
				n += 1
			end
		end
		E.none.Visible = n == 0
		E.list.finish(math.ceil(n / 5) * 112 - 8)
		S.building = was
	end
	E.fill()
	E.choose(Q.Animals[1], E.list.rows[1].f)
	E.show = E.paint
	return f, E
end

function K.squareToggle(f, x, y, w, h, icon, name, key)
	local paint
	local b = K.square(f, x, y, w, h, icon, name, function()
		K.set(key)(not S.on[key])
		paint(false)
	end)
	function paint(instant)
		K.select(b, S.on[key] == true, instant)
	end
	paint(true)
	table.insert(S.paints, paint)
end

function K.clock(h)
	local m = math.floor(h * 60 + 0.5) % 1440
	local hh = math.floor(m / 60)
	return string.format("%d:%02d %s", (hh + 11) % 12 + 1, m % 60, hh < 12 and "AM" or "PM")
end

function P.World()
	local f = K.pageFrame("World")
	local E = { f = f }
	K.text(f, 27, "Time and weather", W.X, 22, 400, { TextTransparency = 0.25 })
	local c = K.card(f, W.X, W.Top, W.Width, 120)
	local label = K.text(c, 48, "", 24, 6, 210)
	local part = K.text(c, 23, "", 26, 70, 180, { TextTransparency = 0.4 })
	local tw = W.Width - 262
	for _, m in ipairs({ { "sunrise", 1 / 24 }, { "sun", 7 / 24 }, { "moon", 19 / 24 } }) do
		K.icon(c, m[1], 26, 236 + tw * m[2], 34, 0.35)
	end
	local track = K.frame(c, 236, 76, tw, 10, 0, CONFIG.White, 5)
	local night, dawn, day = Color3.fromRGB(58, 70, 104), Color3.fromRGB(217, 154, 99), Color3.fromRGB(169, 203, 216)
	K.new("UIGradient", { Color = ColorSequence.new({ ColorSequenceKeypoint.new(0, night), ColorSequenceKeypoint.new(0.045, dawn), ColorSequenceKeypoint.new(0.13, day), ColorSequenceKeypoint.new(0.46, day), ColorSequenceKeypoint.new(0.56, dawn), ColorSequenceKeypoint.new(0.64, night), ColorSequenceKeypoint.new(1, Color3.fromRGB(38, 46, 74)) }) }, track)
	local dot = K.frame(track, 0, 0, 30, 30, 0, CONFIG.Text, "round")
	dot.AnchorPoint = Vector2.new(0.5, 0.5)
	local function paint(h)
		dot.Position = UDim2.fromScale(((h - 5) % 24) / 24, 0.5)
		label.Text = K.clock(h)
		part.Text = h >= 5 and h < 11 and "Morning" or h >= 11 and h < 17 and "Day" or h >= 17 and h < 21 and "Evening" or "Night"
	end
	K.drag(c, 220, 48, tw + 32, 68, function(px, done)
		local p = math.clamp((px - track.AbsolutePosition.X) / math.max(1, track.AbsoluteSize.X), 0, 0.9999)
		S.hour = (5 + math.floor(p * 288 + 0.5) / 12) % 24
		paint(S.hour)
		if done then
			K.fire("Time", S.hour)
		end
	end)
	local w4 = (W.Width - 36) / 4
	local tiles = {}
	for i, m in ipairs(Q.Weather) do
		tiles[i] = K.square(f, W.X + (i - 1) * (w4 + 12), 216, w4, 84, m[1], m[2], function()
			S.weather = m[2]
			K.fire("Weather", m[2])
			E.paint()
		end)
	end
	function E.paint()
		for i, m in ipairs(Q.Weather) do
			K.select(tiles[i], S.weather == m[2])
		end
	end
	local s = K.card(f, W.X, 312, W.Width, 90)
	K.addSlider(s, 26, 16, W.Width / 2 - 60, "gauge", "World speed", "world", Q.World, 4)
	K.text(s, 22, "Slows down or speeds up\neverything except you", W.Width / 2 + 20, 14, 400, { Size = UDim2.fromOffset(400, 60), TextTransparency = 0.4 })
	K.text(f, 25, "Chaos", W.X, 412, 300, { TextTransparency = 0.4 })
	K.square(f, W.X, 458, w4, 84, "zap", "Lightning", function()
		K.fire("Lightning", K.look())
		K.show(false)
	end)
	K.square(f, W.X + w4 + 12, 458, w4, 84, "activity", "Earthquake", function()
		K.fire("Earthquake")
		K.show(false)
	end)
	K.square(f, W.X + 2 * (w4 + 12), 458, w4, 84, "package", "Loot drop", function()
		K.goto(2, function()
			S.loot = true
		end)
	end)
	K.squareToggle(f, W.X + 3 * (w4 + 12), 458, w4, 84, "feather", "Low gravity", "lowgravity")
	function E.show()
		if not S.drag then
			S.hour = Lighting.ClockTime
			paint(S.hour)
		end
		S.building = true
		E.paint()
		S.building = false
	end
	table.insert(S.resets, function()
		S.weather = "Clear"
		E.paint()
	end)
	return f, E
end
function K.note(text)
	S.noteId = (S.noteId or 0) + 1
	local id = S.noteId
	UI.note.Text = text
	K.tween(UI.note, { TextTransparency = 0 }, 0.15)
	task.delay(2, function()
		if S.noteId == id then
			K.tween(UI.note, { TextTransparency = 1 }, 0.25)
		end
	end)
end

function K.sheet(w, h)
	local cover = K.new("TextButton", { Name = "Cover", Text = "", AutoButtonColor = false, Active = true, Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.fromRGB(8, 10, 9), BackgroundTransparency = 0.35, BorderSizePixel = 0, ZIndex = 20, Visible = false }, UI.window)
	K.corner(cover, 14)
	local card = K.frame(cover, 0, 0, w, h, 0, Color3.fromRGB(24, 29, 27), 14)
	card.AnchorPoint = Vector2.new(0.5, 0.5)
	card.Position = UDim2.fromScale(0.5, 0.5)
	card.Active = true
	local function close()
		if S.cover ~= cover then
			return
		end
		S.cover = nil
		K.fade(cover, false, 0.12, function()
			cover:Destroy()
		end)
	end
	S.closeCover = close
	S.cover = cover
	return card, close, function()
		K.fade(cover, true, 0.14)
	end
end

function K.ask(title, note, yes, fn)
	if S.cover then
		return
	end
	local card, close, open = K.sheet(540, 226)
	K.text(card, 34, title, 26, 20, 480)
	K.text(card, 24, note, 26, 74, 490, { TextTransparency = 0.35 })
	K.button(card, 24, 138, 240, 64, "Cancel", { px = 27 }, close)
	K.button(card, 276, 138, 240, 64, yes, { red = true, px = 29 }, function()
		close()
		fn()
	end)
	open()
end

function K.message()
	if S.cover then
		return
	end
	local card, close, open = K.sheet(680, 264)
	K.text(card, 34, "Big message", 26, 20, 400)
	local count = K.text(card, 21, "0 / 80", 534, 32, 120, { TextXAlignment = RIGHT, TextTransparency = 0.45 })
	local box = K.frame(card, 24, 84, 632, 72, 0.5, CONFIG.Black)
	K.new("UIStroke", { Color = CONFIG.Text, Transparency = 0.84, Thickness = 1, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, box)
	local input = K.new("TextBox", { Name = "Input", Text = "", PlaceholderText = "Shows on everyone's screen", ClearTextOnFocus = false, Position = UDim2.fromOffset(20, 0), Size = UDim2.new(1, -40, 1, 0), BackgroundTransparency = 1, Font = CONFIG.Font, TextSize = math.floor(27 * CONFIG.FontScale + 0.5), TextColor3 = CONFIG.Text, PlaceholderColor3 = Color3.fromRGB(130, 127, 119), TextXAlignment = Enum.TextXAlignment.Left, ClipsDescendants = true }, box)
	input:GetPropertyChangedSignal("Text"):Connect(function()
		if #input.Text > 80 then
			input.Text = string.sub(input.Text, 1, 80)
			return
		end
		count.Text = #input.Text .. " / 80"
	end)
	input.Focused:Connect(function()
		if touch then
			K.tween(card, { Position = UDim2.fromScale(0.5, 0.24) }, 0.2)
		end
	end)
	input.FocusLost:Connect(function()
		K.tween(card, { Position = UDim2.fromScale(0.5, 0.5) }, 0.2)
	end)
	K.button(card, 24, 176, 240, 64, "Cancel", { px = 27 }, close)
	K.button(card, 276, 176, 380, 64, "Send to everyone", { yellow = true, px = 29 }, function()
		local t = string.gsub(string.gsub(input.Text, "^%s+", ""), "%s+$", "")
		if t == "" then
			return
		end
		close()
		K.fire("BigMessage", t)
		K.note("Message sent")
	end)
	open()
end

function K.choose(card, title, fn)
	local o = K.new("TextButton", { Name = "Choose", Text = "", AutoButtonColor = false, Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.fromRGB(20, 25, 23), BackgroundTransparency = 0, BorderSizePixel = 0, ZIndex = 10, Visible = false }, card)
	K.corner(o, 10)
	S.chooser = o
	local function close()
		K.fade(o, false, 0.1, function()
			o:Destroy()
		end)
	end
	K.button(o, 12, 12, 56, 52, "", { icon = "chevron-left" }, close)
	K.text(o, 25, title, 80, 20, W.Card - 90)
	local list = K.list(o, 12, 74, W.Card - 24, 372, 60)
	local people = K.players()
	for i, p in ipairs(people) do
		local b = K.press(list.sc, 0, (i - 1) * 68, W.Card - 24, 62, 0.945, function()
			fn(p)
			close()
		end)
		K.corner(K.head(b, p.id, 42, 12, 10), "round")
		K.text(b, 24, p.me and "You" or p.name, 66, 0, W.Card - 100, { Size = UDim2.fromOffset(W.Card - 100, 62), TextTruncate = Enum.TextTruncate.AtEnd })
		list.add(b, (i - 1) * 68, 62)
	end
	list.finish(#people * 68 - 6)
	K.fade(o, true, 0.12)
end

function K.state(id)
	S.playerState[id] = S.playerState[id] or { speed = 2, size = 3 }
	return S.playerState[id]
end

function P.Players()
	local f = K.pageFrame("Players")
	local E = { f = f }
	UI.players = E
	E.count = K.text(f, 27, "", W.X, 22, 230, { TextTransparency = 0.25 })
	K.button(f, W.X + 230, 18, 208, 54, "Bring everyone", { icon = "users-round", px = 23, isz = 24 }, function()
		K.fire("BringAll")
		K.note("Everyone is with you")
	end)
	K.button(f, W.X + 446, 18, 138, 54, "Heal all", { icon = "heart", px = 23, isz = 23 }, function()
		K.fire("HealAll")
		K.note("Everyone is healed")
	end)
	K.button(f, W.X + 592, 18, 184, 54, "Big message", { icon = "megaphone", px = 23, isz = 24 }, K.message)
	E.list = K.list(f, W.X, W.Top, 262, W.H)
	local cw = W.Width - 276
	local c = K.card(f, W.X + 276, W.Top, cw, W.H)
	E.head = K.head(c, player.UserId, 52, 16, 13)
	K.corner(E.head, "round")
	E.name = K.text(c, 28, "", 80, 7, 270, { TextTruncate = Enum.TextTruncate.AtEnd })
	E.user = K.text(c, 21, "", 80, 40, 270, { TextTransparency = 0.45, TextTruncate = Enum.TextTruncate.AtEnd })
	local function one(name, note)
		return function()
			K.fire(name, S.who)
			if note then
				K.note(string.format(note, E.pick.name))
			end
		end
	end
	E.send = K.button(c, cw - 206, 12, 190, 54, "Send animal", { icon = "crosshair", px = 24, isz = 24 }, function()
		local id = S.who
		K.goto(3, function()
			S.animalFor = { id = id, kind = "send" }
		end)
	end)
	local bw = (cw - 52) / 3
	local marks = {}
	local function flip(key, event)
		return function()
			local st = K.state(S.who)
			st[key] = not st[key]
			K.fire(event, S.who, st[key])
			K.select(marks[key], st[key])
		end
	end
	local acts = {
		{ "map-pin", "Go to", function() K.fire("GoTo", S.who) K.show(false) end },
		{ "magnet", "Bring", one("Bring", "%s is with you") },
		{ "eye", "Watch", function() K.fire("Watch", S.who) K.show(false) end },
		{ "backpack", "Inventory", function() K.goto(7) end },
		{ "heart", "Heal", one("Heal", "%s is healed") },
		{ "paw-print", "Make animal", function()
			local id = S.who
			K.goto(3, function()
				S.animalFor = { id = id, kind = "be" }
			end)
		end },
		{ "snowflake", "Freeze", flip("freeze", "Freeze"), "freeze" },
		{ "cage", "Cage", flip("cage", "Cage"), "cage" },
		{ "rocket", "Launch", one("Launch", "%s is flying") },
	}
	for i, a in ipairs(acts) do
		local b = K.press(c, 16 + ((i - 1) % 3) * (bw + 10), 78 + math.floor((i - 1) / 3) * 70, bw, 62, 0.945, a[3])
		b.Name = a[2]
		K.icon(b, a[1], 28, 28, 31, 0.1)
		K.text(b, 24, a[2], 52, 0, bw - 54, { Size = UDim2.fromOffset(bw - 54, 62) })
		if a[4] then
			marks[a[4]] = b
		end
	end
	local paints = {}
	local hw = (cw - 42) / 2
	for i, m in ipairs({ { "bird", "Can fly", "fly" }, { "shield", "No damage", "nodamage" } }) do
		local _, paint = K.toggle(c, 16 + (i - 1) * (hw + 10), 288, hw, 62, m[1], m[2], m[3], function()
			return S.who ~= nil and K.state(S.who)[m[3]] == true
		end, function(v)
			K.state(S.who)[m[3]] = v
			K.fire("PlayerToggle", S.who, m[3], v)
		end)
		table.insert(paints, paint)
	end
	for i, m in ipairs({ { "footprints", "Speed", "speed", Q.Speeds }, { "maximize-2", "Size", "size", Q.Sizes } }) do
		local sw = (cw - 92) / 2
		table.insert(paints, K.slider(c, 26 + (i - 1) * (sw + 40), 372, sw, m[1], m[2], m[4], function()
			return S.who and K.state(S.who)[m[3]] or (m[3] == "speed" and 2 or 3)
		end, function(v)
			K.state(S.who)[m[3]] = v
			K.fire("PlayerSlider", S.who, m[3], m[4][v])
		end))
	end
	function E.choose(p, tile)
		S.who = p.id
		E.pick = p
		if E.tile and E.tile ~= tile then
			K.select(E.tile, false)
		end
		E.tile = tile
		K.select(tile, true)
		E.head.Image = "rbxthumb://type=AvatarHeadShot&id=" .. p.id .. "&w=150&h=150"
		E.name.Text = p.name
		E.user.Text = "@" .. p.user
		for key, b in pairs(marks) do
			K.select(b, K.state(p.id)[key] == true, true)
		end
		for _, paint in ipairs(paints) do
			paint(true)
		end
	end
	function E.fill()
		local was = S.building
		S.building = true
		E.list.clear()
		E.tile = nil
		local people = K.players()
		E.count.Text = #people .. " in this world"
		local first, picked
		for i, p in ipairs(people) do
			local b
			b = K.press(E.list.sc, 0, (i - 1) * 76, 262, 68, 0.945, function()
				if S.who ~= p.id then
					E.choose(p, b)
				end
			end)
			b.Name = p.user
			K.corner(K.head(b, p.id, 46, 12, 11), "round")
			K.text(b, 25, p.name, 70, 0, p.me and 132 or 182, { Size = UDim2.fromOffset(p.me and 132 or 182, 68), TextTruncate = Enum.TextTruncate.AtEnd })
			if p.me then
				K.text(b, 21, "You", 198, 0, 50, { Size = UDim2.fromOffset(50, 68), TextXAlignment = RIGHT, TextTransparency = 0.45 })
			end
			E.list.add(b, (i - 1) * 76, 68)
			if i == math.min(2, #people) then
				first = { p, b }
			end
			if p.id == S.who then
				picked = { p, b }
			end
		end
		E.list.finish(#people * 76 - 8, true)
		picked = picked or first
		if picked then
			E.choose(picked[1], picked[2])
		end
		S.building = was
	end
	E.show = E.fill
	return f, E
end

function P.Inventory()
	local f = K.pageFrame("Inventory")
	local E = { f = f, slots = {} }
	UI.inventory = E
	K.button(f, W.X, 18, 56, 54, "", { icon = "chevron-left" }, function()
		K.goto(5)
	end)
	E.head = K.head(f, player.UserId, 46, W.X + 68, 22)
	K.corner(E.head, "round")
	E.title = K.text(f, 29, "", W.X + 126, 24, 440, { TextTruncate = Enum.TextTruncate.AtEnd })
	K.button(f, W.X + 588, 18, 188, 54, "Clear all", { icon = "trash", px = 23, isz = 23 }, function()
		local p = K.playerById(S.who)
		if p then
			K.ask("Clear everything", p.name .. " loses all items and armor.", "Clear", function()
				local inv = K.inventory(p.id)
				inv.armor, inv.bag, inv.bar = {}, {}, {}
				K.fire("ClearInventory", p.id)
				E.fill()
			end)
		end
	end)
	local function label(text, x, y)
		K.text(f, 22, text, x, y, 200, { TextTransparency = 0.4 })
	end
	label("Armor", W.X, 80)
	label("Backpack", W.X + 100, 80)
	label("Hotbar", W.X + 100, 432)
	local function slot(area, i, x, y, s)
		local b
		b = K.press(f, x, y, s, s, 0.945, function()
			E.choose(area, i)
		end)
		b.Name = area .. i
		table.insert(E.slots, { b = b, area = area, i = i, s = s })
	end
	for i = 1, 5 do
		slot("armor", i, W.X, 114 + (i - 1) * 87.5, 78)
	end
	for i = 1, 24 do
		slot("bag", i, W.X + 100 + ((i - 1) % 6) * 79, 114 + math.floor((i - 1) / 6) * 79, 72)
	end
	for i = 1, 6 do
		slot("bar", i, W.X + 100 + (i - 1) * 79, 470, 72)
	end
	local c = K.card(f, W.X + 588, W.Top, W.Card, W.H)
	E.picture = K.new("Frame", { Name = "Big", BackgroundTransparency = 1, Position = UDim2.fromOffset(0, 14), Size = UDim2.fromOffset(W.Card, 100) }, c)
	E.name = K.text(c, 29, "", 10, 114, W.Card - 20, { TextXAlignment = MID, TextTruncate = Enum.TextTruncate.AtEnd })
	E.amount = K.text(c, 22, "", 10, 150, W.Card - 20, { TextXAlignment = MID, TextTransparency = 0.45 })
	local function remove(event, note)
		return function()
			local p = K.playerById(S.who)
			local entry = p and E.area and K.inventory(p.id)[E.area][E.index]
			if not entry then
				return
			end
			K.inventory(p.id)[E.area][E.index] = nil
			K.fire(event, p.id, E.area, E.index, entry[1], entry[2])
			K.note(string.format(note, Q.ItemById[entry[1]].name))
			E.fill()
		end
	end
	E.take = K.button(c, 16, 198, W.Card - 32, 60, "Take it", { icon = "hand" }, remove("TakeItem", "You took %s"))
	E.delete = K.button(c, 16, 268, W.Card - 32, 60, "Delete it", { icon = "trash" }, remove("DeleteItem", "%s deleted"))
	K.button(c, 16, 382, W.Card - 32, 60, "Put an item in", { yellow = true, px = 28 }, function()
		local id = S.who
		K.goto(2, function()
			S.target = id
		end)
	end)
	function E.choose(area, i)
		local entry = K.inventory(S.who)[area][i]
		if not entry then
			area, i = nil, nil
		end
		E.area, E.index = area, i
		for _, s in ipairs(E.slots) do
			K.select(s.b, s.area == area and s.i == i)
		end
		for _, o in ipairs(E.picture:GetChildren()) do
			o:Destroy()
		end
		local it = entry and Q.ItemById[entry[1]]
		E.take.Visible = it ~= nil
		E.delete.Visible = it ~= nil
		E.name.Text = it and it.name or "Pick an item"
		E.amount.Text = it and (area == "armor" and "Wearing it" or "Amount " .. entry[2]) or ""
		if it then
			K.itemPicture(E.picture, it, 98, W.Card / 2, 50, 24)
		end
	end
	function E.fill()
		local p = K.playerById(S.who)
		if not p then
			K.goto(5)
			return
		end
		S.building = true
		E.head.Image = "rbxthumb://type=AvatarHeadShot&id=" .. p.id .. "&w=150&h=150"
		E.title.Text = p.me and "Your inventory" or p.name .. "'s inventory"
		local inv = K.inventory(p.id)
		local pictures = {}
		for _, s in ipairs(E.slots) do
			for _, n in ipairs({ "Picture", "Fallback", "Count" }) do
				local o = s.b:FindFirstChild(n)
				if o then
					o:Destroy()
				end
			end
			local entry = inv[s.area][s.i]
			local it = entry and Q.ItemById[entry[1]]
			if it then
				local img, name = K.itemPicture(s.b, it, 54, s.s / 2, s.s / 2, 16)
				table.insert(pictures, { img, name })
				if s.area ~= "armor" and entry[2] > 1 then
					K.text(s.b, 20, tostring(entry[2]), 0, s.s - 28, s.s - 7, { Name = "Count", TextXAlignment = RIGHT })
				end
			end
		end
		K.checkPictures(pictures)
		E.choose(E.area or "", E.index or 0)
		S.building = false
	end
	function E.show()
		E.area, E.index = nil, nil
		E.fill()
	end
	return f, E
end

function K.inventory(id)
	S.inventories = S.inventories or {}
	local inv = S.inventories[id]
	if not inv then
		inv = { armor = {}, bag = {}, bar = {} }
		if CONFIG.ShowTest then
			inv.armor = { [1] = { "hide_helmet", 1 }, [2] = { "hide_chest", 1 }, [5] = { "hide_boots", 1 } }
			inv.bag = { { "planks", 64 }, { "stone", 40 }, { "rope", 12 }, { "leaves", 99 }, { "nails", 30 }, [7] = { "hide", 7 }, [8] = { "fiber", 55 }, [9] = { "cup_clean", 2 }, [11] = { "stone_sword", 1 }, [14] = { "scrap", 18 }, [15] = { "map", 1 } }
			inv.bar = { { "stone_axe", 1 }, { "torch", 5 }, { "stone_spear", 1 }, { "wooden_shield", 1 } }
		end
		S.inventories[id] = inv
		K.fire("GetInventory", id)
	end
	inv.armor = inv.armor or {}
	inv.bag = inv.bag or {}
	inv.bar = inv.bar or {}
	setmetatable(inv, { __index = function() return {} end })
	return inv
end

function P.Servers()
	local f = K.pageFrame("Servers")
	local E = { f = f }
	UI.serversPage = E
	K.search(f, W.X, 18, 370, "Player, world or code", function(t)
		S.search[3] = t
		E.fill()
	end)
	E.count = K.text(f, 24, "", W.X + 388, 27, 320, { RichText = true })
	K.button(f, W.X + 712, 18, 64, 54, "", { icon = "refresh-cw" }, function()
		K.fire("GetServers")
	end)
	E.list = K.list(f, W.X, W.Top, 500, W.H)
	E.none = K.text(f, 24, "Nothing found", W.X, 300, 500, { TextXAlignment = MID, TextTransparency = 0.5, Visible = false })
	local cw = W.Width - 514
	local c = K.card(f, W.X + 514, W.Top, cw, W.H)
	E.name = K.text(c, 28, "", 20, 9, cw - 40, { TextTruncate = Enum.TextTruncate.AtEnd })
	E.info = K.text(c, 22, "", 20, 43, cw - 40, { TextTransparency = 0.45 })
	K.frame(c, 20, 80, cw - 40, 1, 0.88, CONFIG.Text, 0)
	E.people = K.list(c, 0, 89, cw, 230, 60)
	E.hint = K.new("Frame", { Name = "Hint", BackgroundTransparency = 1, Position = UDim2.fromOffset(0, 326), Size = UDim2.fromOffset(cw, 32) }, c)
	local hw = K.width("Nobody can see you there", 22)
	K.icon(E.hint, "ghost", 25, cw / 2 - hw / 2 - 6, 16, 0.25)
	K.text(E.hint, 22, "Nobody can see you there", cw / 2 - hw / 2 + 16, 1, hw + 10, { TextTransparency = 0.25 })
	local function join(hidden)
		return function()
			if E.pick then
				K.fire("JoinServer", E.pick.id, hidden)
				K.note(hidden and "Joining hidden..." or "Joining...")
			end
		end
	end
	local jb = K.button(c, 16, 368, 106, 74, "Join\nnormal", { px = 22 }, join(false))
	E.go = K.button(c, 132, 368, cw - 148, 74, "Join hidden", { yellow = true, px = 31 }, join(true))
	function E.choose(s, tile)
		E.pick = s
		if E.tile and E.tile ~= tile then
			K.select(E.tile, false)
		end
		E.tile = tile
		K.select(tile, true)
		E.name.Text = s.name
		E.info.Text = s.mode .. "  ·  open " .. s.time
		E.people.clear()
		for i, p in ipairs(s.players) do
			local r = K.new("Frame", { Name = p.name, BackgroundTransparency = 1, Position = UDim2.fromOffset(20, (i - 1) * 54), Size = UDim2.fromOffset(cw - 40, 50) }, E.people.sc)
			K.corner(K.head(r, p.id, 42, 0, 4), "round")
			K.text(r, 25, p.name, 58, 0, cw - 180, { Size = UDim2.fromOffset(cw - 180, 50), TextTruncate = Enum.TextTruncate.AtEnd })
			if p.owner then
				K.text(r, 21, "Owner", cw - 140, 0, 100, { Size = UDim2.fromOffset(100, 50), TextXAlignment = RIGHT, TextTransparency = 0.45 })
			end
			E.people.add(r, (i - 1) * 54, 50)
		end
		E.people.finish(#s.players * 54 - 4)
	end
	function E.fill()
		local was = S.building
		S.building = true
		E.list.clear()
		E.tile = nil
		local total, n = 0, 0
		local first, picked
		for _, s in ipairs(S.servers) do
			total += #s.players
			local hit = S.search[3] == "" or string.find(string.lower(s.name .. " " .. (s.code or "")), S.search[3], 1, true)
			for _, p in ipairs(s.players) do
				hit = hit or string.find(string.lower(p.name), S.search[3], 1, true)
			end
			if hit then
				local b
				b = K.press(E.list.sc, 0, n * 86, 500, 78, 0.945, function()
					if E.pick ~= s then
						E.choose(s, b)
					end
				end)
				b.Name = "Server" .. s.id
				K.text(b, 26, s.name, 18, 5, 270, { TextTruncate = Enum.TextTruncate.AtEnd })
				K.text(b, 22, s.mode .. "  ·  " .. s.time, 18, 39, 270, { TextTransparency = 0.45 })
				local shown = math.min(4, #s.players)
				for i = 1, shown do
					local h = K.head(b, s.players[i].id, 40, 356 - (shown - i) * 27, 19)
					h.ZIndex = 1 + i
					K.corner(h, "round")
				end
				K.text(b, 25, #s.players .. " / " .. s.max, 384, 0, 100, { Size = UDim2.fromOffset(100, 78), TextXAlignment = RIGHT, TextTransparency = #s.players >= s.max and 0.5 or 0 })
				E.list.add(b, n * 86, 78)
				first = first or { s, b }
				if E.pick and E.pick.id == s.id then
					picked = { s, b }
				end
				n += 1
			end
		end
		E.none.Visible = n == 0
		c.Visible = n > 0
		E.list.finish(n * 86 - 8)
		E.count.Text = string.format('<font color="#E9B949">%d</font> servers   <font color="#E9B949">%d</font> players', #S.servers, total)
		picked = picked or first
		if picked then
			E.choose(picked[1], picked[2])
		end
		S.building = was
	end
	function E.show()
		K.fire("GetServers")
		E.fill()
	end
	return f, E
end

Q.Tabs = { { "user", "Me" }, { "backpack", "Items" }, { "paw-print", "Animals" }, { "cloud-sun", "World" }, { "users", "Players" }, { "server", "Servers" } }
Q.Order = { "Me", "Items", "Animals", "World", "Players", "Servers", "Inventory" }
S.servers = {}
S.recent = {}
S.pages = {}

function K.goto(i, before)
	S.loot = false
	S.animalFor = nil
	if i ~= 2 then
		S.target = nil
	end
	if before then
		before()
	end
	if S.chooser and S.chooser.Parent then
		S.chooser:Destroy()
	end
	S.chooser = nil
	local prev = S.page
	local tab = i == 7 and 5 or i
	for j, t in ipairs(UI.tabs) do
		local on = j == tab
		local color = on and CONFIG.Dark or CONFIG.Text
		for _, g in ipairs({ { t.b, { BackgroundColor3 = on and CONFIG.Accent or CONFIG.White, BackgroundTransparency = on and 0 or 0.96 } }, { t.icon, { ImageColor3 = color, ImageTransparency = on and 0 or 0.2 } }, { t.text, { TextColor3 = color } } }) do
			if S.opening then
				for prop, v in pairs(g[2]) do
					g[1][prop] = v
				end
			else
				K.tween(g[1], g[2])
			end
		end
	end
	local e = S.pages[i]
	if not e then
		S.building = true
		local f, api = P[Q.Order[i]]()
		S.building = false
		e = { f = f, api = api }
		S.pages[i] = e
	end
	if prev and prev ~= i then
		K.settle(S.pages[prev].f)
		S.pages[prev].f.Visible = false
	end
	S.page = i
	e.f.Visible = true
	if e.api and e.api.show then
		e.api.show()
	end
	task.defer(function()
		for _, l in ipairs(S.lists) do
			if S.page == i and l.sc:IsDescendantOf(e.f) then
				l.paint()
			end
		end
	end)
	if prev ~= i and S.open then
		K.fade(e.f, true, 0.12)
	end
end

function K.resetAll()
	for key in pairs(S.on) do
		S.on[key] = false
	end
	S.playerState = {}
	for _, paint in ipairs(S.paints) do
		paint(false)
	end
	for _, reset in ipairs(S.resets) do
		reset()
	end
	K.fire("ResetAll")
	if S.page == 5 then
		UI.players.fill()
	end
	K.note("Everything is back to normal")
end

function K.show(on)
	if S.open == on or os.clock() < (S.lock or 0) then
		return
	end
	S.open = on
	S.lock = os.clock() + 0.22
	if on then
		player:SetAttribute("OpenUI", "Admin")
		UI.stage.Visible = true
		UI.dim.Visible = true
		UI.blur.Enabled = true
		if S.touchBefore == nil then
			S.touchBefore = GuiService.TouchControlsEnabled
			GuiService.TouchControlsEnabled = false
		end
		S.opening = true
		K.goto(S.page == 7 and 5 or S.page or 1)
		S.opening = false
		UI.pop.Scale = 0.985
		TweenService:Create(UI.pop, TweenInfo.new(0.26, Enum.EasingStyle.Quint, Enum.EasingDirection.Out), { Scale = 1 }):Play()
		K.fade(UI.window, true, 0.2)
	else
		if S.closeCover then
			S.closeCover()
		end
		if S.touchBefore ~= nil then
			GuiService.TouchControlsEnabled = S.touchBefore
			S.touchBefore = nil
		end
		K.fade(UI.window, false, 0.15, function()
			UI.stage.Visible = false
			UI.dim.Visible = false
			UI.blur.Enabled = false
		end)
	end
	K.tween(UI.dim, { BackgroundTransparency = on and CONFIG.DimTransparency or 1 }, 0.16)
	K.tween(UI.blur, { Size = on and CONFIG.BlurSize or 0 }, 0.16)
end

function K.build()
	UI.gui = K.new("ScreenGui", { Name = "HorizonAdmin", ResetOnSpawn = false, IgnoreGuiInset = true, DisplayOrder = 60, ZIndexBehavior = Enum.ZIndexBehavior.Sibling }, playerGui)
	pcall(function()
		UI.gui.ScreenInsets = Enum.ScreenInsets.None
	end)
	UI.action = K.new("BindableEvent", { Name = "Action" }, UI.gui)
	UI.setServers = K.new("BindableEvent", { Name = "SetServers" }, UI.gui)
	UI.setInventory = K.new("BindableEvent", { Name = "SetInventory" }, UI.gui)
	UI.models = game:GetService("ReplicatedStorage"):FindFirstChild("AnimalPreviews")
	UI.blur = K.new("BlurEffect", { Name = "HorizonAdminBlur", Size = 0, Enabled = false }, Lighting)
	UI.dim = K.new("TextButton", { Name = "Dim", Text = "", AutoButtonColor = false, Modal = true, Size = UDim2.fromScale(1, 1), BackgroundColor3 = CONFIG.DimColor, BackgroundTransparency = 1, BorderSizePixel = 0, Visible = false }, UI.gui)
	UI.stage = K.new("Frame", { Name = "Stage", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(1558, 720), BackgroundTransparency = 1, Visible = false }, UI.gui)
	UI.fit = K.new("UIScale", {}, UI.stage)
	local function fit()
		local v = UI.gui.AbsoluteSize
		if v.X > 1 then
			local top = math.max(GuiService.TopbarInset.Max.Y, 36)
			local share = v.Y > 600 and 0.64 or 0.72
			UI.fit.Scale = math.min(v.Y * share / W.Size.Y, (v.Y - top - 20) / W.Size.Y, v.X * 0.9 / W.Size.X) * CONFIG.MenuScale
			UI.stage.Position = UDim2.new(0.5, 0, 0, top + (v.Y - top) / 2 - 2)
		end
	end
	UI.gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(fit)
	GuiService:GetPropertyChangedSignal("TopbarInset"):Connect(fit)
	fit()
	UI.window = K.new("Frame", { Name = "Window", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(W.Size.X, W.Size.Y), BackgroundColor3 = CONFIG.Panel, BackgroundTransparency = CONFIG.PanelTransparency, BorderSizePixel = 0, Active = true }, UI.stage)
	K.corner(UI.window, 14)
	UI.pop = K.new("UIScale", {}, UI.window)
	UI.note = K.text(UI.stage, 26, "", 279, 38, 1000, { Name = "Note", TextXAlignment = MID, TextTransparency = 1 })
	K.text(UI.window, 40, "Admin", 24, 14, 160, { Name = "Title" })
	local x = K.press(UI.window, W.Size.X - 66, 20, 48, 48, 0.915, nil)
	x:FindFirstChildOfClass("UICorner").CornerRadius = UDim.new(0.5, 0)
	K.icon(x, "x", 25, 24, 24)
	local hit = K.new("TextButton", { Name = "CloseHit", Text = "", AutoButtonColor = false, BackgroundTransparency = 1, Position = UDim2.fromOffset(W.Size.X - 90, 4), Size = UDim2.fromOffset(86, 80), ZIndex = 6 }, UI.window)
	K.tap(hit, function()
		K.show(false)
	end)
	UI.tabs = {}
	for i, t in ipairs(Q.Tabs) do
		local b = K.press(UI.window, 18, 84 + (i - 1) * 66, 168, 58, 0.96, function()
			if S.page ~= i or S.loot or S.animalFor then
				K.goto(i)
			end
		end)
		b.Name = "Tab" .. t[2]
		UI.tabs[i] = { b = b, icon = K.icon(b, t[1], 28, 31, 29, 0.2), text = K.text(b, 26, t[2], 57, 0, 110, { Size = UDim2.fromOffset(110, 58) }) }
	end
	K.button(UI.window, 18, 484, 168, 58, "Reset all", { icon = "rotate-ccw", px = 23, isz = 23 }, K.resetAll)

	UI.setServers.Event:Connect(function(list)
		if type(list) ~= "table" then
			return
		end
		S.servers = list
		if S.page == 6 and S.open then
			UI.serversPage.fill()
		end
	end)
	UI.setInventory.Event:Connect(function(id, inv)
		if type(inv) ~= "table" then
			return
		end
		S.inventories = S.inventories or {}
		S.inventories[id] = inv
		if S.page == 7 and S.who == id then
			UI.inventory.fill()
		end
	end)
	player:GetAttributeChangedSignal("OpenUI"):Connect(function()
		if S.open and player:GetAttribute("OpenUI") ~= "Admin" then
			S.lock = 0
			K.show(false)
		end
	end)
	local function peopleChanged()
		if S.open and S.page == 5 then
			UI.players.fill()
		elseif S.open and S.page == 7 then
			UI.inventory.fill()
		end
	end
	Players.PlayerAdded:Connect(peopleChanged)
	Players.PlayerRemoving:Connect(function()
		task.defer(peopleChanged)
	end)
	UserInputService.InputBegan:Connect(function(input, processed)
		if not processed and input.KeyCode == CONFIG.OpenKey and not UserInputService:GetFocusedTextBox() then
			K.show(not S.open)
		end
	end)
	K.openButton()
	if CONFIG.ShowTest then
		K.testServers()
	end
end

function K.openButton()
	local gui = K.new("ScreenGui", { Name = "HorizonAdminButton", ResetOnSpawn = false, DisplayOrder = 39, ZIndexBehavior = Enum.ZIndexBehavior.Sibling }, playerGui)
	pcall(function()
		gui.ScreenInsets = Enum.ScreenInsets.DeviceSafeInsets
		gui.ClipToDeviceSafeArea = false
	end)
	local b = K.new("TextButton", { Name = "Open", Text = "", AutoButtonColor = false, Size = UDim2.fromOffset(44, 44), BackgroundColor3 = Color3.fromRGB(17, 18, 22), BackgroundTransparency = 0.08, BorderSizePixel = 0 }, gui)
	K.corner(b, "round")
	local glow = K.frame(b, 4, 4, 36, 36, 1, CONFIG.White, "round")
	K.icon(b, "shield-user", 21, 22, 22, 0, CONFIG.White)
	b.InputBegan:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.Touch or input.UserInputType == Enum.UserInputType.MouseButton1 then
			K.tween(glow, { BackgroundTransparency = 0.93 }, 0.08)
		end
	end)
	b.InputEnded:Connect(function()
		K.tween(glow, { BackgroundTransparency = 1 }, 0.12)
	end)
	K.tap(b, function()
		K.show(not S.open)
	end)
	local function place()
		local list = playerGui:FindFirstChild("HorizonPlayerList")
		local pill = list and list:FindFirstChild("PlayersButton", true)
		if pill and pill.AbsoluteSize.X > 1 then
			local p = pill.AbsolutePosition - gui.AbsolutePosition
			b.Position = UDim2.fromOffset(p.X + pill.AbsoluteSize.X + 8, p.Y)
		else
			b.Position = UDim2.fromOffset(math.max(0, GuiService.TopbarInset.Min.X - gui.AbsolutePosition.X) + 104, math.max(0, 70 - 58))
		end
	end
	task.spawn(function()
		while gui.Parent do
			place()
			task.wait(1)
		end
	end)
end

function K.testServers()
	local people = { { id = 261, name = "Shedletsky" }, { id = 3, name = "Jane Doe" }, { id = 2, name = "Nova" }, { id = 1, name = "Sam" }, { id = 156, name = "Milo" } }
	local names = { "Shedletsky's world", "Iron Valley", "Milo's playground", "Island 7", "Fish town", "Base camp", "Night camp", "Copper hill" }
	local sizes = { 8, 5, 10, 3, 4, 1, 6, 2 }
	local times = { "2h 14m", "48m", "5h 02m", "12m", "1h 30m", "3m", "36m", "22m" }
	for i, name in ipairs(names) do
		local s = { id = i, name = name, mode = (i == 3 or i == 6) and "Creative" or "Survival", time = times[i], max = 10, code = "KB4" .. i, players = {} }
		for j = 1, sizes[i] do
			local p = people[(i + j - 2) % #people + 1]
			s.players[j] = { id = p.id, name = j > #people and p.name .. " " .. j or p.name, owner = j == 1 }
		end
		S.servers[i] = s
	end
end

function K.isAdmin()
	if CONFIG.ShowTest or player:GetAttribute("Admin") == true then
		return true
	end
	for _, id in ipairs(CONFIG.Admins) do
		if id == player.UserId then
			return true
		end
	end
	return false
end

if K.isAdmin() then
	K.build()
else
	local wait
	wait = player:GetAttributeChangedSignal("Admin"):Connect(function()
		if K.isAdmin() then
			wait:Disconnect()
			K.build()
		end
	end)
end
