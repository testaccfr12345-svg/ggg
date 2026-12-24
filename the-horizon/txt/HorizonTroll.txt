local Players = game:GetService("Players")
local UserInputService = game:GetService("UserInputService")
local TweenService = game:GetService("TweenService")
local TextService = game:GetService("TextService")
local GuiService = game:GetService("GuiService")
local Lighting = game:GetService("Lighting")

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")

local CONFIG = {
	FakeKick = true,
	Trolls = {
		{ Name = "Slap", Text = "A giant hand", Time = 1 },
		{ Name = "Banana", Text = "They slip and fall", Time = 3 },
		{ Name = "Chicken army", Text = "Hens follow them", Time = 20 },
		{ Name = "Dancing bear", Text = "Then it dances", Time = 10 },
		{ Name = "Zombie hug", Text = "Runs up and hugs", Time = 6 },
		{ Name = "Fake pirates", Text = "Then they dance", Time = 15 },
		{ Name = "Fake death", Text = "Just kidding", Time = 4 },
		{ Name = "Fake kick", Text = "Just kidding", Time = 5 },
		{ Name = "UFO", Text = "Lifts them up", Time = 8 },
		{ Name = "Jumpscare", Text = "Bear in their face", Time = 1 },
		{ Name = "Shadow man", Text = "Gone when close", Time = 20 },
		{ Name = "Scary sounds", Text = "Steps behind them", Time = 15 },
		{ Name = "Dizzy", Text = "Can't walk straight", Time = 10 },
	},
	Disguises = { "Off", "Rock", "Tree", "Animal" },
	JumpscareModel = "Bear",
	JumpscareSound = "",
	ButtonIcon = "rbxassetid://107762382307922",
	Sheet = "rbxassetid://112996419136515",
	Icons = { "Slap", "Banana", "Chicken army", "Dancing bear", "Zombie hug", "Fake pirates", "Fake death", "Fake kick", "UFO", "Jumpscare", "Shadow man", "Scary sounds", "Dizzy", "Disguise", "Rock", "Tree", "Animal" },
	PeopleIcon = "rbxassetid://114433010356989",
	DiedImage = "rbxassetid://131110407134601",
	OpenKey = Enum.KeyCode.F7,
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
}

local W = { Size = Vector2.new(900, 540), X = 18, Top = 96, H = 426, Side = 232, GridX = 262, Grid = 620 }
local S = { open = false, fx = {}, lists = {}, running = {}, ends = {}, disguise = "Off", tiles = {} }
local UI = {}
local K = {}
local V = {}

local MID = Enum.TextXAlignment.Center
local QUINT, QUAD, TYPE = Enum.EasingStyle.Quint, Enum.EasingStyle.Quad, Enum.UserInputType
local OUT = TweenInfo.new(0.14, Enum.EasingStyle.Sine, Enum.EasingDirection.Out)

if not CONFIG.FakeKick then
	for i = #CONFIG.Trolls, 1, -1 do
		if CONFIG.Trolls[i].Name == "Fake kick" then
			table.remove(CONFIG.Trolls, i)
		end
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

function K.head(parent, userId, size, x, y)
	return K.new("ImageLabel", { Name = "Head", Image = K.face(userId), BackgroundColor3 = Color3.fromRGB(56, 66, 62), BorderSizePixel = 0, Position = UDim2.fromOffset(x, y), Size = UDim2.fromOffset(size, size) }, parent)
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

function K.turn(o, goal)
	if S.building then
		for k, v in pairs(goal) do
			o[k] = v
		end
	else
		K.tween(o, goal)
	end
end

function K.button(parent, x, y, w, h, text, o, fn)
	o = o or {}
	local b = K.press(parent, x, y, w, h, o.red and 0.76 or 0.915, fn, o.red and CONFIG.Red or nil)
	K.corner12(b)
	K.text(b, o.px or 28, text, 0, 0, w, { Name = "Label", Size = UDim2.fromScale(1, 1), TextXAlignment = MID })
	return b
end

function K.pic(parent, name, x, y, size, fade)
	local i = (table.find(CONFIG.Icons, name) or 1) - 1
	return K.new("ImageLabel", {
		Name = "Icon",
		BackgroundTransparency = 1,
		Image = CONFIG.Sheet,
		ImageColor3 = CONFIG.Text,
		ImageTransparency = fade or 0,
		ImageRectOffset = Vector2.new(i % 8 * 128, math.floor(i / 8) * 128),
		ImageRectSize = Vector2.new(128, 128),
		Position = UDim2.fromOffset(x, y),
		Size = UDim2.fromOffset(size, size),
	}, parent)
end

function K.nameOf(id)
	if id == "all" then
		return "Everyone"
	end
	local p = id and Players:GetPlayerByUserId(id)
	return p and p.DisplayName or nil
end

function K.short(name, n)
	return #name > n and string.sub(name, 1, n - 1) .. "..." or name
end

function K.header()
	local name = K.nameOf(S.target)
	local a, b = name and "Trolling" or "Pick a player", name and K.short(name, 18) or ""
	local wa, wb = K.width(a, 29), K.width(b, 29)
	local x = (560 - wa - wb - (name and 9 or 0)) / 2
	UI.lead.Text, UI.who.Text = a, b
	UI.lead.Position = UDim2.fromOffset(x, 0)
	UI.lead.Size = UDim2.fromOffset(wa + 4, 64)
	UI.who.Position = UDim2.fromOffset(x + wa + 9, 0)
	UI.who.Size = UDim2.fromOffset(wb + 4, 64)
end

function K.pick(id)
	S.target = id
	for key, b in pairs(UI.rows) do
		K.select(b, key == id)
	end
	K.header()
	K.paint(false)
end

function K.people()
	local was = S.building
	S.building = true
	UI.list.clear()
	UI.rows = {}
	local list = { { id = "all", name = "Everyone" } }
	for _, p in ipairs(Players:GetPlayers()) do
		if p ~= player then
			table.insert(list, { id = p.UserId, name = p.DisplayName })
		end
	end
	table.sort(list, function(a, b)
		if a.id == "all" or b.id == "all" then
			return a.id == "all" and b.id ~= "all"
		end
		return string.lower(a.name) < string.lower(b.name)
	end)
	if not S.target or not K.nameOf(S.target) then
		S.target = list[2] and list[2].id or nil
	end
	for i, p in ipairs(list) do
		local y = (i - 1) * 72
		local b = K.press(UI.list.sc, 0, y, W.Side, 64, 0.945, function()
			K.pick(p.id)
		end)
		b.Name = tostring(p.id)
		if p.id == "all" then
			local disc = K.frame(b, 12, 12, 40, 40, 0.9, CONFIG.White, "round")
			K.new("ImageLabel", { Name = "Icon", BackgroundTransparency = 1, Image = CONFIG.PeopleIcon, ImageColor3 = CONFIG.Text, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(21, 21) }, disc)
		else
			K.corner(K.head(b, p.id, 40, 12, 12), "round")
		end
		K.text(b, 26, p.name, 64, 0, W.Side - 74, { H = 64, Cut = true })
		K.select(b, p.id == S.target, true)
		UI.rows[p.id] = b
		UI.list.add(b, y, 64)
	end
	UI.alone.Visible = #list == 1
	UI.list.finish(#list * 72 - 8, true)
	S.building = was
	K.header()
	K.paint(true)
end

function K.left(name)
	local ends = S.ends[tostring(S.target) .. "/" .. name]
	return ends and math.max(0, math.ceil(ends - os.clock())) or 0
end

function K.paint(instant)
	for _, t in ipairs(S.tiles) do
		local left = K.left(t.name)
		if t.left ~= left or instant then
			t.count.Text = left > 0 and left .. "s left" or t.text
			t.count.TextColor3 = left > 0 and CONFIG.Accent or CONFIG.Text
			K.turn(t.count, { TextTransparency = left > 0 and 0 or 0.5 })
			if (left > 0) ~= t.lit or instant then
				t.lit = left > 0
				K.select(t.b, t.lit, instant)
			end
			t.left = left
		end
	end
end

function K.troll(troll, id)
	local name = K.nameOf(id)
	if not name then
		K.note("Pick a player first")
		return
	end
	local key = tostring(id) .. "/" .. troll.Name
	local ends = S.ends[key]
	if ends and ends > os.clock() and troll.Time > 3 then
		S.ends[key] = nil
		K.fire("StopTroll", troll.Name, id)
		K.note(troll.Name .. " stopped")
	else
		S.ends[key] = os.clock() + troll.Time
		S.last = { troll = troll, id = id }
		K.fire("Troll", troll.Name, id)
		K.note(troll.Name .. ": " .. K.short(name, 18))
	end
	K.quick()
	K.paint(false)
end

function K.quick()
	local last = S.last
	local name = last and K.nameOf(last.id)
	if last and not name then
		S.last = nil
	end
	UI.again.Visible = name ~= nil
	if name then
		local text = last.troll.Name .. " " .. K.short(name, 12)
		UI.againText.Text = text
		UI.again.Size = UDim2.fromOffset(math.ceil(K.width(text, 16)) + 32, 44)
	end
end

function K.disguise(f, col, row, cw, rh)
	local w = cw * 2 + 8
	local c = K.frame(f, W.GridX + col * (cw + 8), W.Top + row * (rh + 8), w, rh, 0.945)
	c.Name = "Disguise"
	K.pic(c, "Disguise", 11, (rh - 38) / 2, 38)
	K.text(c, 25, "Disguise", 59, 12, 108)
	K.text(c, 19, "You look like a", 59, 43, 108, { T = 0.5 })
	local seg = K.frame(c, 170, 8, w - 178, rh - 16, 0.58, CONFIG.Black)
	local sw = (w - 186) / #CONFIG.Disguises
	local list = {}
	local function paint()
		for name, o in pairs(list) do
			K.select(o.b, name == S.disguise)
			K.tween(o.t, { TextTransparency = name == S.disguise and 0 or 0.35 })
			if o.i then
				K.tween(o.i, { ImageTransparency = name == S.disguise and 0 or 0.35 })
			end
		end
	end
	for i, name in ipairs(CONFIG.Disguises) do
		local b = K.press(seg, 4 + (i - 1) * sw, 4, sw, rh - 24, 1, function()
			if S.disguise == name then
				return
			end
			S.disguise = name
			K.fire("Disguise", name ~= "Off" and name or nil)
			K.note(name == "Off" and "You look normal again" or "You look like " .. (name == "Animal" and "an animal" or "a " .. string.lower(name)))
			paint()
		end)
		b.Name = name
		local fade = name == S.disguise and 0 or 0.35
		local pic = name ~= "Off"
		list[name] = {
			b = b,
			i = pic and K.pic(b, name, (sw - 25) / 2, 5, 25, fade) or nil,
			t = K.text(b, pic and 17 or 22, name, 0, pic and 31 or 0, sw, { H = pic and 20 or rh - 24, TextXAlignment = MID, T = fade }),
		}
		K.select(b, name == S.disguise, true)
	end
end

function K.page()
	local f = UI.window
	UI.list = K.list(f, W.X, W.Top, W.Side, W.H)
	UI.alone = K.text(f, 22, "Nobody else is here", W.X, W.Top + 90, W.Side, { TextXAlignment = MID, T = 0.5, Visible = false })
	local cw = (W.Grid - 16) / 3
	local n = #CONFIG.Trolls
	local col, row = n % 3, math.floor(n / 3)
	if col == 2 then
		col, row = 0, row + 1
	end
	local rh = (W.H - 8 * row) / (row + 1)
	for i, troll in ipairs(CONFIG.Trolls) do
		local b = K.press(f, W.GridX + (i - 1) % 3 * (cw + 8), W.Top + math.floor((i - 1) / 3) * (rh + 8), cw, rh, 0.945, function()
			K.troll(troll, S.target)
		end)
		b.Name = troll.Name
		K.pic(b, troll.Name, 11, (rh - 38) / 2, 38)
		K.text(b, 25, troll.Name, 59, 12, cw - 64)
		local count = K.text(b, 19, troll.Text, 59, 43, cw - 64, { Name = "Count", T = 0.5 })
		S.tiles[i] = { b = b, name = troll.Name, text = troll.Text, count = count, lit = false, left = 0 }
	end
	K.disguise(f, col, row, cw, rh)
end

function K.show(on)
	if S.open == on or os.clock() < (S.lock or 0) then
		return
	end
	S.open = on
	S.lock = os.clock() + 0.22
	if on then
		player:SetAttribute("OpenUI", "Troll")
		UI.stage.Visible = true
		UI.dim.Visible = true
		UI.blur.Enabled = true
		if S.touchBefore == nil then
			S.touchBefore = GuiService.TouchControlsEnabled
			GuiService.TouchControlsEnabled = false
		end
		K.settle(UI.window)
		K.people()
		K.slide(UI.window, UDim2.fromScale(0.5, 0.5), -28, 0, 0.4, QUINT)
		K.fade(UI.window, true, 0.4)
		task.defer(UI.list.paint)
		task.spawn(function()
			while S.open do
				K.paint(false)
				task.wait(0.25)
			end
		end)
	else
		if S.touchBefore ~= nil then
			GuiService.TouchControlsEnabled = S.touchBefore
			S.touchBefore = nil
		end
		if player:GetAttribute("OpenUI") == "Troll" then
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
		K.quick()
	end
	for _, b in ipairs({ UI.openButton, UI.again }) do
		b.Interactable = not on
		K.tween(b, { BackgroundTransparency = on and 1 or 0.08 })
	end
	K.tween(UI.openIcon, { ImageTransparency = on and 1 or 0 })
	K.tween(UI.againText, { TextTransparency = on and 1 or 0 })
	K.tween(UI.dim, { BackgroundTransparency = on and CONFIG.DimTransparency or 1 }, on and 0.18 or 0.14)
	K.tween(UI.blur, { Size = on and CONFIG.BlurSize or 0 }, on and 0.18 or 0.14)
end

function K.allowed()
	return player:GetAttribute("Troll") == true or player:GetAttribute("Admin") == true
end

function K.pill(gui, name, w)
	local b = K.new("TextButton", { Name = name, Text = "", AutoButtonColor = false, Size = UDim2.fromOffset(w, 44), BackgroundColor3 = Color3.fromRGB(17, 18, 22), BackgroundTransparency = 0.08, BorderSizePixel = 0 }, gui)
	K.corner(b, "round")
	local glow = K.frame(b, 4, 4, 0, 0, 1, CONFIG.White, "round")
	glow.Size = UDim2.new(1, -8, 1, -8)
	b.InputBegan:Connect(function(input)
		if input.UserInputType == TYPE.Touch or input.UserInputType == TYPE.MouseButton1 then
			K.tween(glow, { BackgroundTransparency = 0.93 }, 0.08)
		end
	end)
	b.InputEnded:Connect(function()
		K.tween(glow, { BackgroundTransparency = 1 }, 0.12)
	end)
	return b
end

function K.openButton()
	local gui = K.new("ScreenGui", { Name = "HorizonTrollButton", ResetOnSpawn = false, DisplayOrder = 39, ZIndexBehavior = Enum.ZIndexBehavior.Sibling }, playerGui)
	pcall(function()
		gui.ScreenInsets = Enum.ScreenInsets.DeviceSafeInsets
		gui.ClipToDeviceSafeArea = false
	end)
	UI.buttons = gui
	UI.openButton = K.pill(gui, "Open", 44)
	UI.openIcon = K.new("ImageLabel", { Name = "Icon", BackgroundTransparency = 1, Image = CONFIG.ButtonIcon, ImageColor3 = CONFIG.White, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(21, 21) }, UI.openButton)
	UI.again = K.pill(gui, "Again", 100)
	UI.againText = K.text(UI.again, 16, "", 0, 0, 100, { Name = "Label", Size = UDim2.fromScale(1, 1), TextXAlignment = MID, TextColor3 = CONFIG.White })
	UI.again.Visible = false
	K.tap(UI.openButton, function()
		K.show(true)
	end)
	K.tap(UI.again, function()
		if S.last and not S.open then
			K.fire("Troll", S.last.troll.Name, S.last.id)
			S.ends[tostring(S.last.id) .. "/" .. S.last.troll.Name] = os.clock() + S.last.troll.Time
			K.quick()
		end
	end)
	task.spawn(function()
		while gui.Parent do
			local at
			for _, n in ipairs({ { "HorizonCreativeButton", "Open" }, { "HorizonAdminButton", "Open" }, { "HorizonPlayerList", "PlayersButton" } }) do
				local other = playerGui:FindFirstChild(n[1])
				local shown = other and other.Enabled
				other = shown and other:FindFirstChild(n[2], true)
				if not at and other and other.AbsoluteSize.X > 1 then
					at = other.AbsolutePosition - gui.AbsolutePosition + Vector2.new(other.AbsoluteSize.X + 8, 0)
				end
			end
			at = at or Vector2.new(math.max(0, GuiService.TopbarInset.Min.X - gui.AbsolutePosition.X) + 104, 12)
			UI.openButton.Position = UDim2.fromOffset(at.X, at.Y)
			UI.again.Position = UDim2.fromOffset(at.X + 52, at.Y)
			task.wait(1)
		end
	end)
end

function K.build()
	UI.gui = K.new("ScreenGui", { Name = "HorizonTroll", ResetOnSpawn = false, IgnoreGuiInset = true, DisplayOrder = 59, ZIndexBehavior = Enum.ZIndexBehavior.Sibling }, playerGui)
	pcall(function()
		UI.gui.ScreenInsets = Enum.ScreenInsets.None
	end)
	UI.action = K.new("BindableEvent", { Name = "Action" }, UI.gui)
	UI.blur = K.new("BlurEffect", { Name = "HorizonTrollBlur", Size = 0, Enabled = false }, Lighting)
	UI.dim = K.new("TextButton", { Name = "Dim", Text = "", AutoButtonColor = false, Modal = true, Size = UDim2.fromScale(1, 1), BackgroundColor3 = CONFIG.DimColor, BackgroundTransparency = 1, BorderSizePixel = 0, Visible = false }, UI.gui)
	UI.stage = K.new("Frame", { Name = "Stage", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(1558, 720), BackgroundTransparency = 1, Visible = false }, UI.gui)
	UI.fit = K.new("UIScale", {}, UI.stage)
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
	local bar = K.frame(UI.window, 166, 18, 560, 64, 0.58, CONFIG.Black, 12)
	UI.lead = K.text(bar, 29, "", 0, 0, 200, { H = 64, T = 0.4 })
	UI.who = K.text(bar, 29, "", 0, 0, 200, { H = 64, TextColor3 = CONFIG.Accent })
	K.button(UI.window, 738, 18, 144, 64, "Stop all", { red = true, px = 27 }, function()
		S.ends = {}
		K.fire("StopAll")
		K.paint(false)
		K.note("All trolls stopped")
	end).Name = "StopAll"
	S.building = true
	K.page()
	S.building = false
	player:GetAttributeChangedSignal("OpenUI"):Connect(function()
		if S.open and player:GetAttribute("OpenUI") ~= "Troll" then
			S.lock = 0
			K.show(false)
		end
	end)
	local function changed()
		if S.open then
			K.people()
		end
		K.quick()
	end
	Players.PlayerAdded:Connect(changed)
	Players.PlayerRemoving:Connect(function()
		task.defer(changed)
	end)
	UserInputService.InputBegan:Connect(function(input, processed)
		if not processed and input.KeyCode == CONFIG.OpenKey and not UserInputService:GetFocusedTextBox() and K.allowed() then
			K.show(not S.open)
		end
	end)
	K.openButton()
end

function V.cover(shade)
	V.id = (V.id or 0) + 1
	if V.root then
		V.root:Destroy()
	end
	V.root = K.new("TextButton", { Name = "Screen", Text = "", AutoButtonColor = false, Modal = true, Size = UDim2.fromScale(1, 1), BackgroundColor3 = CONFIG.Black, BackgroundTransparency = 1, BorderSizePixel = 0 }, V.gui)
	V.gui.Enabled = true
	if V.touch == nil then
		V.touch = GuiService.TouchControlsEnabled
		GuiService.TouchControlsEnabled = false
	end
	if shade then
		K.tween(V.root, { BackgroundTransparency = shade }, 0.5)
	end
	return V.root, V.id
end

function V.finish(id, time)
	if V.id ~= id or V.ending == id then
		return
	end
	V.ending = id
	local root = V.root
	TweenService:Create(V.blur, TweenInfo.new(time), { Size = 0 }):Play()
	if V.touch ~= nil then
		GuiService.TouchControlsEnabled = V.touch
		V.touch = nil
	end
	root.Modal = false
	local face = root:FindFirstChild("Face")
	if face then
		K.tween(face, { ImageTransparency = 1 }, time)
	end
	K.fade(root, false, time, function()
		if V.id == id then
			V.gui.Enabled = false
			V.blur.Enabled = false
			root:Destroy()
			V.root = nil
		end
	end)
end

function V.after(id, time, fn)
	task.delay(time, function()
		if V.id == id then
			fn()
		end
	end)
end

V.play = {}

V.play["Fake death"] = function()
	V.blur.Enabled = false
	local root, id = V.cover(0.14)
	local v = V.gui.AbsoluteSize
	local k = math.max(math.min(v.X / 1280, v.Y / 720), 0.2)
	local stage = K.new("Frame", { Name = "Stage", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.48), Size = UDim2.fromOffset(1280, 200), BackgroundTransparency = 1 }, root)
	K.new("UIScale", { Scale = k }, stage)
	local died = K.new("ImageLabel", { Name = "Died", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(330, 70), BackgroundTransparency = 1, Image = CONFIG.DiedImage, ImageTransparency = 1 }, stage)
	K.new("UIGradient", { Name = "Blood", Color = ColorSequence.new(Color3.fromRGB(255, 190, 194), Color3.fromRGB(214, 96, 110)), Rotation = 8 }, died)
	local words = K.text(stage, 60, "just kidding", 0, 0, 1280, { Name = "Joke", Size = UDim2.fromScale(1, 1), TextXAlignment = MID, T = 1 })
	V.after(id, 0.35, function()
		K.tween(died, { ImageTransparency = 0 }, 0.6)
	end)
	V.after(id, 2.4, function()
		K.tween(died, { ImageTransparency = 1 }, 0.25)
	end)
	V.after(id, 2.65, function()
		K.tween(words, { TextTransparency = 0 }, 0.25)
	end)
	V.after(id, 4, function()
		V.finish(id, 0.4)
	end)
end

V.play["Fake kick"] = function()
	if not CONFIG.FakeKick then
		return
	end
	local root, id = V.cover()
	V.blur.Enabled = true
	V.blur.Size = 24
	local w = math.min(400, V.gui.AbsoluteSize.X - 40)
	local grey = Color3.fromRGB(57, 59, 61)
	local box = K.new("Frame", { Name = "Box", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(w, 215), BackgroundColor3 = grey, BorderSizePixel = 0 }, root)
	local function line(y, h, text, size, font, color)
		return K.new("TextLabel", { Name = "Line", Position = UDim2.fromOffset(0, y), Size = UDim2.new(1, 0, 0, h), BackgroundTransparency = 1, Text = text, TextSize = size, Font = font, TextColor3 = color }, box)
	end
	line(10, 28, "Disconnected", 27, Enum.Font.SourceSansSemibold, CONFIG.White)
	K.new("Frame", { Name = "Split", Position = UDim2.fromOffset(20, 50), Size = UDim2.new(1, -40, 0, 1), BackgroundColor3 = Color3.fromRGB(190, 191, 191), BorderSizePixel = 0 }, box)
	local words = line(73, 63, "You were kicked from this experience:\nYou have been kicked.\n(Error Code: 267)", 21, Enum.Font.SourceSans, Color3.fromRGB(189, 190, 190))
	words.Name = "Words"
	local leave = K.new("TextButton", { Name = "Leave", AutoButtonColor = false, Position = UDim2.fromOffset(20, 156), Size = UDim2.new(1, -40, 0, 39), BackgroundColor3 = CONFIG.White, BorderSizePixel = 0, Text = "Leave", TextSize = 21, Font = Enum.Font.SourceSans, TextColor3 = grey }, box)
	K.corner(leave, 8)
	local joked = false
	local function joke()
		if V.id ~= id then
			return
		end
		if joked then
			V.finish(id, 0.25)
			return
		end
		joked = true
		words.Text = "You were kicked from this experience:\njust kidding\n(Error Code: LOL)"
		V.after(id, 2, function()
			V.finish(id, 0.25)
		end)
	end
	K.tap(leave, joke)
	V.after(id, 3, function()
		if not joked then
			joke()
		end
	end)
end

V.play["Jumpscare"] = function()
	local source = game:GetService("ReplicatedStorage"):FindFirstChild("AnimalPreviews")
	source = source and source:FindFirstChild(CONFIG.JumpscareModel)
	if not source or not source:IsA("Model") then
		return
	end
	V.blur.Enabled = false
	local root, id = V.cover()
	local view = K.new("ViewportFrame", { Name = "Face", Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Ambient = Color3.fromRGB(150, 150, 150), LightColor = CONFIG.White, LightDirection = Vector3.new(0, -0.4, -1) }, root)
	local copy = source:Clone()
	copy.Parent = view
	local cf, size = copy:GetBoundingBox()
	local front = cf.Position + cf.LookVector * size.Z / 2 + cf.UpVector * size.Y * 0.22
	local cam = K.new("Camera", { FieldOfView = 50, CFrame = CFrame.lookAt(front + cf.LookVector * size.Z * 3, front) }, view)
	view.CurrentCamera = cam
	if CONFIG.JumpscareSound ~= "" then
		local sound = K.new("Sound", { SoundId = CONFIG.JumpscareSound, Volume = 1 }, V.gui)
		sound:Play()
		task.delay(5, function()
			sound:Destroy()
		end)
	end
	TweenService:Create(cam, TweenInfo.new(0.28, QUAD, Enum.EasingDirection.In), { CFrame = CFrame.lookAt(front + cf.LookVector * size.Y * 0.45, front) }):Play()
	V.after(id, 1, function()
		V.finish(id, 0.25)
	end)
end

function V.build()
	V.gui = K.new("ScreenGui", { Name = "HorizonTrollScreens", ResetOnSpawn = false, IgnoreGuiInset = true, DisplayOrder = 1200, Enabled = false, ZIndexBehavior = Enum.ZIndexBehavior.Sibling }, playerGui)
	pcall(function()
		V.gui.ScreenInsets = Enum.ScreenInsets.None
	end)
	V.blur = K.new("BlurEffect", { Name = "HorizonTrollScreensBlur", Size = 0, Enabled = false }, Lighting)
	K.new("BindableEvent", { Name = "Play" }, V.gui).Event:Connect(function(name)
		if V.play[name] then
			V.play[name]()
		end
	end)
	K.new("BindableEvent", { Name = "Stop" }, V.gui).Event:Connect(function()
		if V.root then
			V.finish(V.id, 0.2)
		end
	end)
end

function K.refresh()
	local on = K.allowed()
	if on and not UI.gui then
		K.build()
	end
	if UI.gui then
		UI.buttons.Enabled = on
		if not on and S.open then
			S.lock = 0
			K.show(false)
		end
	end
end

V.build()
K.refresh()
player:GetAttributeChangedSignal("Troll"):Connect(K.refresh)
player:GetAttributeChangedSignal("Admin"):Connect(K.refresh)
