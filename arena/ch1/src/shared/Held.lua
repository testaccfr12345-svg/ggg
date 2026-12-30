-- THE HIT: real things in his left hand with something to read: phone, paper, photo (ReplicatedStorage.Held, client). No windows: the thing comes up from below, his arm holds it, he may look around.
-- Held.phone(thread, o)       his phone. thread = list of { from, words, clock, picture }, or nil. "YOU" = he wrote it
--     o = { who = name on top, now = true: it is up already (the film ends with it) or the clock on it ("22:46"), answer = { a, b } he can send one of them, id = name for Away, cracked = true: Tito's phone, stay = true: only AWAY ends it }
-- Held.book(b)                his phone with his contacts (Contacts): b = { list() -> { { who, last, new } }, thread(who), seen(who) }. A finger on a name opens the talk, on the top of the glass goes back. Keys: 1 to 5, Q
-- Held.reads() -> who he reads right now · Held.fresh() something in it is new
-- Held.add(from, words, o)    a message comes in (three dots before it), or he writes one, letter by letter. o = { picture = name, clock }. After the last one the phone goes down by itself.
--     Nothing in his hand: the words stand on the screen like every message
-- Held.paper(id)              data.papers[id] = { title, kind = "note" | "list" | "book" | "photo", lines, font, below = words under it, page = lines on one page, other_hand = { numbers of the lines somebody else wrote }, sheet = look }
-- Held.photo(id)              the same with a picture (asset Photo_<id>): first the picture, USE turns it round
-- Held.close(quick)           what USE does: the next page, the back of the photo, and then away. quick = true: gone at once (a scene, a fall)
-- Held.word() -> "AWAY" | "TURN" | "NEXT"      what USE does right now
-- Held.up() -> "phone" | "paper" | false       in his hand and not on its way down
-- Held.rename(name)           another name stands on the phone from now on
-- Held.screen(gui, o) -> screen      the picture of a phone on any SurfaceGui with a canvas of 360 x 705 (film, phones that lie somewhere). o = { who, clock, bars = 0..4 }
--     screen:set(thread) · :add(from, words, { picture, silent }) · :dots(true | false) · :type(words) what he is writing right now, nil = nothing · :who(name) · :clock(text) · :bars(n)
-- Held.Away                   fires with "phone" or the id of what he put away, "closed" when somebody took it from him with close(true)
-- Held.Answer                 fires with the number of the answer, when it is sent
-- It goes down by itself: he is hit, somebody hunts him, he walks on with a paper before his eyes.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local TweenService = game:GetService("TweenService")
local RS = script.Parent
local Arms = require(RS:WaitForChild("Arms"))
local Clock = require(RS:WaitForChild("Clock"))
local Control = require(RS:WaitForChild("Control"))
local HudText = require(RS:WaitForChild("HudText"))
local Late = require(RS:WaitForChild("Late"))
local Lines = require(RS:WaitForChild("Lines"))
local Motion = require(RS:WaitForChild("GunMotion"))
local Places = require(RS:WaitForChild("Places"))
local Ui = require(RS:WaitForChild("Ui"))
local player = Players.LocalPlayer
local V, CF, A, rad = Vector3.new, CFrame.new, CFrame.Angles, math.rad
local rgb = Color3.fromRGB

-- ============================================================ THE LOOK: all numbers, only here
local INK = { blue = rgb(38, 52, 104), pen = rgb(44, 62, 122), black = rgb(26, 24, 24), pencil = rgb(74, 70, 66), print = rgb(42, 42, 44), red = rgb(158, 36, 28) }
local LOOK = {
	-- place from the eye, studs, x right, y up, -z ahead. hand = the end of his arm on the thing, arm = where the arm comes from
	phone = { at = CF(-0.42, -0.10, -1.55) * A(rad(-6), rad(4), 0), hand = V(-0.42, -0.45, -0.22), arm = V(-0.55, -1, 0.75), roll = 18, scale = 2.18, glass = V(0.71, 1.39, 0.01), front = 0.068, pace = 9 },
	paper = { at = CF(-0.02, -0.02, -1.36) * A(rad(-8), 0, rad(1.5)), arm = V(-0.62, -1, 0.62), roll = 18, pace = 9 },
	below = CF(-0.34, -1.75, 0.3), tilt = A(rad(-42), rad(16), rad(12)), -- where it comes from
	up = { 2.3, 0.86, 1.9, 0.8 }, down = { 3.1, 0.95, 3.4, 0.95 }, -- springs: Hz and damping of the way, Hz and damping of the wrist, which comes a little later
	quick = 0.13,
	sway = 0.018, breath = 0.004, step = 0.011,
	canvas = 360, high = 705,
	screen = {
		ground = rgb(14, 15, 19), line = rgb(46, 48, 56), text = rgb(240, 240, 243), grey = rgb(150, 154, 164), his = rgb(52, 55, 64), mine = rgb(168, 55, 31), warm = rgb(255, 236, 214),
		size = 38, name = 34, small = 28, corner = 24, wide = 306, edge = 18, pad = { 20, 10 }, gap = 12, top = 160, low = 26, other = 26, field = 84,
		light = 1.15, glow = { rgb(196, 206, 232), 0.5, 5 },
	},
	contact = { high = 106, most = 5 }, -- one line of his contacts, px of the glass
	turn = 0.42, -- a photo goes round
	dim = 0.35, -- how much the light of the place counts on a paper: it stays readable in the dark
	-- papers: size in studs, canvas in px, where the words may stand { left, top, right, bottom }, letters from .. to, font and ink when the data says nothing
	sheet = {
		note = { size = Vector2.new(1.22, 1.5), canvas = Vector2.new(620, 762), room = { 58, 66, 48, 60 }, letters = { 50, 30 }, font = "Kalam", ink = "blue", color = rgb(222, 214, 194) },
		list = { size = Vector2.new(1.3, 1.56), canvas = Vector2.new(660, 792), room = { 52, 74, 40, 52 }, letters = { 46, 27 }, font = "PatrickHand", ink = "pencil", color = rgb(224, 219, 204) },
		book = { size = Vector2.new(1.12, 1.5), canvas = Vector2.new(570, 762), room = { 66, 62, 40, 56 }, letters = { 48, 29 }, font = "PatrickHand", ink = "pencil", color = rgb(228, 222, 204) },
		board = { size = Vector2.new(1.5, 1.42), canvas = Vector2.new(760, 720), room = { 60, 58, 50, 50 }, letters = { 50, 30 }, font = "PermanentMarker", ink = "black", color = rgb(176, 138, 96) },
		slip = { size = Vector2.new(0.9, 1.05), canvas = Vector2.new(460, 536), room = { 40, 90, 40, 60 }, letters = { 54, 34 }, font = "RobotoMono", ink = "print", color = rgb(232, 230, 224) },
		news = { size = Vector2.new(1.36, 1.5), canvas = Vector2.new(690, 762), room = { 52, 52, 44, 48 }, letters = { 54, 30 }, font = "Merriweather", ink = "print", color = rgb(212, 203, 180) },
		tape = { size = Vector2.new(1.9, 0.5), canvas = Vector2.new(960, 252), room = { 50, 40, 50, 40 }, letters = { 64, 36 }, font = "PermanentMarker", ink = "black", color = rgb(214, 206, 180) },
		card = { size = Vector2.new(1.5, 1.0), canvas = Vector2.new(760, 508), room = { 70, 80, 60, 60 }, letters = { 70, 40 }, font = "IndieFlower", ink = "black", color = rgb(240, 236, 226) },
		photo = { size = Vector2.new(1.72, 1.24), canvas = Vector2.new(872, 628), room = { 80, 80, 70, 70 }, letters = { 66, 34 }, font = "PatrickHand", ink = "pencil", color = rgb(232, 229, 220), rim = 34 },
	},
	rule = { color = rgb(120, 138, 158), clear = 0.62, at = 0.86, kinds = { list = true, book = true } }, -- lines on the paper, his words stand on them. at = part of a line's height
	pitch = 1.12, -- from line to line, times the letters
	special = { -- papers of the scripts that are more than handwriting: first column printed, words that are stamped, one font for all
		WO = { print = true }, shift = { print = "head" }, list = { stamp = "FOR FRIDAY" }, shelf = { stamp = "closed", font = "SpecialElite" }, news_marco = { head = true }, news_elena = { head = true },
	},
	print = { font = "RobotoCondensed", weight = "Bold", smaller = 0.62, color = rgb(70, 84, 104) },
	stamp = { font = "SpecialElite", smaller = 0.68, color = rgb(176, 44, 34), turn = 2.2 },
	inks = { PatrickHand = "pencil", PermanentMarker = "black", IndieFlower = "blue", Kalam = "pen", Fondamento = "black", RobotoMono = "print", SpecialElite = "print", Merriweather = "print" },
	other = { font = "IndieFlower", ink = "black", bigger = 1.22 }, -- the second hand on a paper: big, round, friendly
}
local DOTS = 0.9 -- seconds he writes before a message comes
local TYPE = 14 -- own letters a second
local AFTER = { least = 2.4, plus = 1.2 } -- after the last message: so long, or 1.2 s + letters / 14
local HUNT = { alert = true, combat = true }

local Held = {}
Held.Away = Instance.new("BindableEvent")
Held.Answer = Instance.new("BindableEvent")
local NONE = {}
local now -- what is in his hand: { kind, id, thing, .. }
local mix = Late.get("Mix")
local function sound(name)
	pcall(mix.at, nil, name)
end
local function letters(words)
	return utf8.len(words) or #words
end

-- ============================================================ the picture of a phone
local Screen = {}
Screen.__index = Screen
local SANS = "rbxasset://fonts/families/BuilderSans.json"
local function make(class, parent, props)
	local o = Instance.new(class)
	for k, v in props do
		o[k] = v
	end
	o.Parent = parent
	return o
end
local function label(parent, name, words, size, weight, color, more)
	local l = make("TextLabel", nil, {
		Name = name, BackgroundTransparency = 1, Text = words, TextSize = size, FontFace = Font.new(SANS, Enum.FontWeight[weight or "Medium"]), TextColor3 = color,
		TextXAlignment = Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Center,
	})
	for k, v in more or NONE do
		l[k] = v
	end
	l.Parent = parent
	return l
end
function Screen:who(name)
	self.name = name
	self.title.Text = name
end
function Screen:clock(words)
	self.time.Text = words
end
function Screen:bars(n)
	for i, b in self.signal do
		b.BackgroundTransparency = i <= n and 0 or 0.75
	end
end
function Screen:place(soft) -- the newest one is always seen
	local look = LOOK.screen
	local y = 0
	for i, m in self.list do
		if i > 1 then
			y += self.list[i - 1].mine == m.mine and look.gap or look.other
		end
		m.box.Position = UDim2.fromOffset(m.mine and LOOK.canvas - look.edge - m.w or look.edge, y)
		y += m.h
	end
	local open = LOOK.high - look.top - (self.field.Visible and look.field or look.low)
	local up = math.min(0, open - y)
	self.window.Size = UDim2.new(1, 0, 0, open)
	if soft and up ~= self.scrolled then
		TweenService:Create(self.inner, TweenInfo.new(0.16, Enum.EasingStyle.Sine), { Position = UDim2.fromOffset(0, up) }):Play()
	else
		self.inner.Position = UDim2.fromOffset(0, up)
	end
	self.scrolled = up
end
function Screen:bubble(mine)
	local look = LOOK.screen
	local m = { mine = mine, w = 0, h = 0 }
	m.box = make("Frame", self.inner, { Name = mine and "Mine" or "His", BackgroundColor3 = mine and look.mine or look.his, BorderSizePixel = 0 })
	make("UICorner", m.box, { CornerRadius = UDim.new(0, look.corner) })
	return m
end
function Screen:add(from, words, o)
	o = o or NONE
	self:dots(false)
	local look = LOOK.screen
	local mine = from == "YOU"
	local m = self:bubble(mine)
	local w, h = 0, 0
	local picture = o.picture and Ui.image("Photo_" .. o.picture, true)
	if picture and picture ~= "" then
		w, h = look.wide, math.floor(look.wide * 0.72)
		local p = make("ImageLabel", m.box, { Name = "Picture", Image = picture, BackgroundTransparency = 1, ScaleType = Enum.ScaleType.Crop, Size = UDim2.fromOffset(w, h) })
		make("UICorner", p, { CornerRadius = UDim.new(0, look.corner) })
	end
	if words and words ~= "" then
		local pad = look.pad
		local l = label(m.box, "Text", words, look.size, "Medium", look.text, { TextWrapped = true, TextYAlignment = Enum.TextYAlignment.Top, Size = UDim2.fromOffset(look.wide - pad[1] * 2, 1000) })
		local b = l.TextBounds
		local tw, th = math.min(math.ceil(b.X) + 2, look.wide - pad[1] * 2), math.ceil(b.Y)
		l.Size, l.Position = UDim2.fromOffset(tw, th), UDim2.fromOffset(pad[1], h + pad[2])
		w, h = math.max(w, tw + pad[1] * 2), h + th + pad[2] * 2
	end
	m.w, m.h = w, h
	m.box.Size = UDim2.fromOffset(w, h)
	table.insert(self.list, m)
	while #self.list > 14 do
		table.remove(self.list, 1).box:Destroy()
	end
	self:place(#self.list > 1 and not o.silent)
end
function Screen:dots(on)
	local look = LOOK.screen
	if on and not self.wait then
		local m = self:bubble(false)
		m.w, m.h = 112, look.size + look.pad[2] * 2 - 4
		m.box.Size = UDim2.fromOffset(m.w, m.h)
		m.dots = {}
		for i = 1, 3 do
			local d = make("Frame", m.box, { Name = "Dot" .. i, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0, 31 + (i - 1) * 25, 0.5, 0), Size = UDim2.fromOffset(13, 13), BackgroundColor3 = look.grey, BorderSizePixel = 0 })
			make("UICorner", d, { CornerRadius = UDim.new(1, 0) })
			m.dots[i] = d
		end
		self.wait = m
		table.insert(self.list, m)
		self:place(true)
	elseif not on and self.wait then
		table.remove(self.list, table.find(self.list, self.wait))
		self.wait.box:Destroy()
		self.wait = nil
		self:place()
	end
end
function Screen:type(words)
	local on = words ~= nil
	if on ~= self.field.Visible then
		self.field.Visible = on
		self:place()
	end
	if on and words ~= self.typed then
		self.typed = words
		self.writes.Text = words .. "|"
	end
end
function Screen:step(t) -- the dots take turns
	local w = self.wait
	if w then
		local i = math.floor(t / 0.35) % 3 + 1
		if i ~= w.at then
			w.at = i
			for n, d in w.dots do
				d.BackgroundTransparency = n == i and 0 or 0.6
			end
		end
	end
end
function Screen:contacts(rows, keys) -- the names under each other. nil = away
	for _, r in self.rows or NONE do
		r:Destroy()
	end
	self.rows = nil
	self.back.Visible = false
	if not rows then
		return
	end
	self:set(nil)
	self:who("CONTACTS")
	self.rows = {}
	local look, one = LOOK.screen, LOOK.contact
	self.inner.Position = UDim2.fromOffset(0, 0)
	self.scrolled = 0
	for i, r in rows do
		if i > one.most then
			break
		end
		local f = make("Frame", self.inner, { Name = "Contact" .. i, BackgroundTransparency = 1, Position = UDim2.fromOffset(0, (i - 1) * one.high), Size = UDim2.new(1, 0, 0, one.high) })
		local face = make("Frame", f, { Name = "Face", Position = UDim2.fromOffset(18, 20), Size = UDim2.fromOffset(58, 58), BackgroundColor3 = r.new > 0 and look.mine or look.his, BorderSizePixel = 0 })
		make("UICorner", face, { CornerRadius = UDim.new(1, 0) })
		label(face, "Letter", keys and tostring(i) or string.sub(r.who, 1, 1), 32, "Bold", look.text, { Size = UDim2.fromScale(1, 1), TextXAlignment = Enum.TextXAlignment.Center })
		label(f, "Name", r.who, 38, "Bold", look.text, { Position = UDim2.fromOffset(92, 12), Size = UDim2.fromOffset(200, 42) })
		label(f, "Last", r.last, 30, "Medium", r.new > 0 and look.text or look.grey, { Position = UDim2.fromOffset(92, 54), Size = UDim2.fromOffset(252, 36), TextTruncate = Enum.TextTruncate.AtEnd })
		if r.new > 0 then
			local n = make("Frame", f, { Name = "New", AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -18, 0, 16), Size = UDim2.fromOffset(34, 34), BackgroundColor3 = look.mine, BorderSizePixel = 0 })
			make("UICorner", n, { CornerRadius = UDim.new(1, 0) })
			label(n, "Count", tostring(r.new), 24, "Bold", look.text, { Size = UDim2.fromScale(1, 1), TextXAlignment = Enum.TextXAlignment.Center })
		end
		make("Frame", f, { Name = "Line", AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 92, 1, 0), Size = UDim2.new(1, -92, 0, 2), BackgroundColor3 = look.line, BorderSizePixel = 0 })
		table.insert(self.rows, f)
	end
end
function Screen:set(thread)
	for _, m in self.list do
		m.box:Destroy()
	end
	table.clear(self.list)
	self.wait = nil
	for _, m in thread or NONE do
		self:add(m[1], m[2], { picture = m[4], silent = true })
	end
	self:place()
end
function Held.screen(gui, o)
	o = o or NONE
	local look = LOOK.screen
	local self = setmetatable({ gui = gui, list = {}, signal = {}, scrolled = 0 }, Screen)
	self.root = make("Frame", gui, { Name = "Screen", Size = UDim2.fromScale(1, 1), BackgroundColor3 = look.ground, BorderSizePixel = 0, ClipsDescendants = true })
	self.time = label(self.root, "Clock", o.clock or "", look.small, "Bold", look.text, { Position = UDim2.fromOffset(24, 18), Size = UDim2.fromOffset(140, 32) })
	for i = 1, 4 do
		self.signal[i] = make("Frame", self.root, { Name = "Bar" .. i, BackgroundColor3 = look.text, BorderSizePixel = 0, Size = UDim2.fromOffset(6, 6 + i * 4), AnchorPoint = Vector2.new(0, 1), Position = UDim2.fromOffset(292 + i * 9, 44) })
	end
	self.title = label(self.root, "Who", o.who or "", look.name, "Bold", look.text, { Position = UDim2.fromOffset(20, 80), Size = UDim2.fromOffset(320, 44), TextXAlignment = Enum.TextXAlignment.Center })
	self.back = label(self.root, "Back", "<", 44, "Bold", look.text, { Position = UDim2.fromOffset(20, 76), Size = UDim2.fromOffset(44, 50), Visible = false })
	make("Frame", self.root, { Name = "Line", Position = UDim2.fromOffset(0, 140), Size = UDim2.new(1, 0, 0, 2), BackgroundColor3 = look.line, BorderSizePixel = 0 })
	self.window = make("Frame", self.root, { Name = "Window", BackgroundTransparency = 1, ClipsDescendants = true, Position = UDim2.fromOffset(0, look.top), Size = UDim2.new(1, 0, 0, LOOK.high - look.top - look.low) })
	self.inner = make("Frame", self.window, { Name = "List", BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1) })
	self.field = make("Frame", self.root, { Name = "Field", Visible = false, BackgroundColor3 = look.ground, BorderSizePixel = 0, AnchorPoint = Vector2.new(0, 1), Position = UDim2.fromScale(0, 1), Size = UDim2.new(1, 0, 0, look.field) })
	make("Frame", self.field, { Name = "Line", Size = UDim2.new(1, 0, 0, 2), BackgroundColor3 = look.line, BorderSizePixel = 0 })
	self.writes = label(self.field, "Writes", "", look.size - 4, "Medium", look.text, { Position = UDim2.fromOffset(24, 10), Size = UDim2.new(1, -48, 1, -18), TextTruncate = Enum.TextTruncate.None, ClipsDescendants = true })
	self:bars(o.bars or 4)
	return self
end

-- ============================================================ the things themselves
local box -- the folder in front of his eyes
local function folder()
	if not box then
		box = Instance.new("Folder")
		box.Name = "Held"
	end
	return box
end
local function quiet(p)
	p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = true, false, false, false, false
	return p
end
local function gui(part, face, canvas, influence)
	return make("SurfaceGui", part, {
		Name = "Gui", Face = face, SizingMode = Enum.SurfaceGuiSizingMode.FixedSize, CanvasSize = canvas, LightInfluence = influence, Brightness = 1, ClipsDescendants = true, ResetOnSpawn = false,
		ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
	})
end
local function thing(parts) -- parts = { { part, place in the thing } }
	local t = { parts = parts }
	local sizes, small = {}, 1
	for i, p in parts do
		sizes[i] = p[1].Size
	end
	function t.put(cf, k) -- k < 1: smaller and as much nearer, the eye sees the same
		k = k or 1
		local new = k ~= small
		small = k
		for i, p in parts do
			if new then
				p[1].Size = sizes[i] * k
			end
			p[1].CFrame = cf * (k == 1 and p[2] or p[2].Rotation + p[2].Position * k)
		end
	end
	function t.show(on)
		for _, p in parts do
			p[1].Parent = on and folder() or nil
		end
	end
	return t
end
local phones = {}
local function phoneOf(cracked) -- Body out of the build, the glass is a part of our own with the picture on it
	local key = cracked and "cracked" or "his"
	if phones[key] then
		return phones[key]
	end
	local look = LOOK.phone
	local parts = {}
	local from = RS:FindFirstChild("HeldThings") and RS.HeldThings:FindFirstChild("Phone")
	if from then
		for _, p in from:GetChildren() do
			if p:IsA("BasePart") and (p.Name ~= "Cracks" or cracked) and p.Name ~= "Screen" then
				local c = quiet(p:Clone())
				table.insert(parts, { c, p.CFrame })
			end
		end
	else
		local body = quiet(make("Part", nil, { Name = "Body", Size = V(0.8, 1.64, 0.12), Color = rgb(23, 23, 26), Material = Enum.Material.SmoothPlastic }))
		table.insert(parts, { body, CF(0, 0, 0) })
	end
	local glass = quiet(make("Part", nil, { Name = "Display", Size = look.glass, Color = rgb(8, 9, 12), Material = Enum.Material.SmoothPlastic }))
	table.insert(parts, { glass, CF(0, 0, look.front) })
	local s = LOOK.screen
	local g = gui(glass, Enum.NormalId.Back, Vector2.new(LOOK.canvas, LOOK.high), 0)
	g.Brightness = s.light
	local lamp = make("SurfaceLight", glass, { Name = "Glow", Face = Enum.NormalId.Back, Color = cracked and s.warm or s.glow[1], Brightness = s.glow[2], Range = s.glow[3], Angle = 130, Shadows = false })
	local t = thing(parts)
	t.lamp, t.glass = lamp, glass
	t.screen = Held.screen(g, NONE)
	if cracked then
		t.screen.root.BackgroundColor3 = s.ground:Lerp(s.warm, 0.05)
	end
	phones[key] = t
	return t
end
local sheets = {}
local function sheetOf(kind) -- two sides, a painted paper on each (Ui_Sheet_<kind>): its rim may be torn, so nothing solid is behind it
	if sheets[kind] then
		return sheets[kind]
	end
	local look = LOOK.sheet[kind]
	local plate = quiet(make("Part", nil, { Name = "Sheet", Size = V(look.size.X, look.size.Y, 0.004), Transparency = 1 }))
	local t = thing({ { plate, CF() } })
	t.look, t.kind = look, kind
	local picture = Ui.image("Sheet_" .. kind)
	for name, face in { front = Enum.NormalId.Back, back = Enum.NormalId.Front } do
		local g = gui(plate, face, look.canvas, LOOK.dim)
		if picture ~= "" then
			make("ImageLabel", g, { Name = "Paper", Image = picture, BackgroundTransparency = 1, ScaleType = Enum.ScaleType.Stretch, Size = UDim2.fromScale(1, 1) })
		else
			make("Frame", g, { Name = "Paper", BackgroundColor3 = look.color, BorderSizePixel = 0, Size = UDim2.fromScale(1, 1) })
		end
		t[name] = make("Frame", g, { Name = "Words", BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), ZIndex = 2 })
	end
	sheets[kind] = t
	return t
end

-- ===== what stands on a paper
local function family(name, weight)
	return Font.new("rbxasset://fonts/families/" .. name .. ".json", Enum.FontWeight[weight or "Regular"])
end
local function cells(words) -- three blanks and more are a new column
	local list = {}
	for c in string.gmatch(words .. "   ", "(.-)%s%s%s+") do
		table.insert(list, c)
	end
	return #list > 0 and list or { "" }
end
local function rough(seed) -- the same little unevenness every time he takes the same paper
	return (math.sin(seed * 12.9898) * 43758.5453) % 1 - 0.5
end
local function write(t, side, data, from, to) -- lines from .. to of the paper on this side of it
	side:ClearAllChildren()
	local look, more = t.look, data.special or NONE
	local room = look.room
	local wide, high = look.canvas.X - room[1] - room[3], look.canvas.Y - room[2] - room[4]
	local font = more.font or data.font or look.font
	local ink = INK[data.ink or LOOK.inks[font] or look.ink]
	local rows, many = {}, 0
	for i = from, to do
		local r = { cells = cells(data.lines[i] or ""), n = i, other = data.other_hand and table.find(data.other_hand, i) ~= nil, labels = {}, by = {}, rows = {} }
		many = math.max(many, #r.cells)
		table.insert(rows, r)
	end
	for n, r in rows do
		for c, words in r.cells do
			local l = make("TextLabel", side, {
				Name = "Line" .. r.n .. "_" .. c, BackgroundTransparency = 1, Text = words, FontFace = family(r.other and LOOK.other.font or font), TextColor3 = r.other and INK[LOOK.other.ink] or ink,
				TextXAlignment = Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Bottom, TextWrapped = true, LineHeight = LOOK.pitch,
			})
			r.by[c] = r.other and LOOK.other.bigger or 1
			local as = more.stamp == words and LOOK.stamp or (more.print == true and #r.cells > 1 and c == 1 or more.print == "head" and n == 1) and LOOK.print or nil
			if as then -- printed on the form, or a stamp
				l.FontFace, l.TextColor3 = family(as.font, as.weight), as.color
				r.by[c] = as.smaller
				l.Rotation = as.turn and as.turn * (0.6 + rough(n)) or 0
				l:SetAttribute("Still", true)
			elseif more.head and n == 1 then
				l.FontFace = family(font, "Bold")
				r.by[c] = 1.3
			end
			r.labels[c] = l
		end
	end
	local rules = {}
	local function layout()
		for _, r in rules do
			r:Destroy()
		end
		table.clear(rules)
		local size, y, col = look.letters[1], 0, {}
		while true do -- as big as it fits
			local x = 0
			table.clear(col)
			for c = 1, many - 1 do -- the last column takes what is left
				local w = 0
				for _, r in rows do
					if #r.cells > c then
						local l = r.labels[c]
						l.TextSize, l.Size = math.floor(size * r.by[c]), UDim2.fromOffset(2000, 200)
						w = math.max(w, l.TextBounds.X)
					end
				end
				col[c] = x
				x += math.ceil(w) + size * 0.7
			end
			col[many] = x
			y = 0
			local fits = x < wide * 0.72 or many == 1
			for _, r in rows do
				local lines = 1
				table.clear(r.rows)
				for c, l in r.labels do
					local s = math.floor(size * r.by[c])
					local left = #r.cells == 1 and 0 or col[c]
					local w = c == #r.cells and wide - left or (col[c + 1] or wide) - left
					l.TextSize, l.Size = s, UDim2.fromOffset(w, 900)
					local b = l.TextBounds
					r.rows[c] = math.max(1, math.floor(b.Y / (s * LOOK.pitch) * math.max(1, r.by[c]) + 0.6))
					lines = math.max(lines, r.rows[c])
					if b.X > w + 1 then
						fits = false
					end
				end
				r.y, r.lines = y, r.cells[1] == "" and #r.cells == 1 and 0.6 or lines
				y += r.lines * size * LOOK.pitch
			end
			if fits and y <= high or size <= look.letters[2] then
				break
			end
			size -= 2
		end
		local pitch = size * LOOK.pitch
		local down = math.floor(math.max(0, (high - y) * (#rows <= 3 and 0.42 or 0.1))) -- few words stand in the middle
		for _, r in rows do
			for c, l in r.labels do
				local left = #r.cells == 1 and 0 or col[c]
				local still = l:GetAttribute("Still")
				local dx, dy = still and 0 or rough(r.n * 7 + c) * size * 0.16, still and 0 or rough(r.n * 3 + c) * size * 0.08
				l.Size = UDim2.fromOffset(l.Size.X.Offset, math.ceil((#r.cells == 1 and r.lines or r.rows[c]) * pitch)) -- a short word stands beside the first line of a long one
				l.Position = UDim2.fromOffset(math.floor(room[1] + left + dx), math.floor(room[2] + down + r.y + dy))
				if not still then
					l.Rotation = rough(r.n * 5 + c) * (LOOK.inks[font] == "print" and 0.1 or 0.9)
				end
			end
		end
		if LOOK.rule.kinds[t.kind] and not more.font then -- the lines of the paper run under the words
			for i = 0, math.floor((high - down) / pitch + 0.4) do
				rules[i + 1] = make("Frame", side, {
					Name = "Rule", BackgroundColor3 = LOOK.rule.color, BackgroundTransparency = LOOK.rule.clear, BorderSizePixel = 0, ZIndex = 0,
					Position = UDim2.fromOffset(room[1] - 14, math.floor(room[2] + down + (i + LOOK.rule.at) * pitch)), Size = UDim2.fromOffset(wide + 26, 2),
				})
			end
		end
	end
	local function seen() -- a label nobody has drawn yet says it is 0 wide: on his phone the first column was squeezed to one letter
		local sum = 0
		for _, r in rows do
			for _, l in r.labels do
				sum += l.TextBounds.X
			end
		end
		return sum
	end
	layout()
	task.spawn(function()
		local was = seen()
		for _ = 1, 20 do
			task.wait(0.05)
			local sum = side.Parent and seen() or was
			if math.abs(sum - was) > 1 then
				layout()
				was = seen()
			end
		end
	end)
end

-- ============================================================ up and down
local atOnce -- something else comes into his hand, further down
local function lower(quick, say) -- it goes down. say = what Away tells
	local n = now
	if not n or n.falls then
		return
	end
	n.falls = quick and LOOK.quick or 1
	n.say = say
	n.quick = quick
	if n.kind == "phone" then
		n.thing.screen:type(nil)
	end
	HudText.keys(false)
	if quick == 0 then
		n.gone()
	else
		sound(n.kind == "phone" and "phone_down" or "paper_down")
	end
end
local function gone(n) -- out of the picture
	if n.out then
		return
	end
	n.out = true
	n.thing.show(false)
	if now == n then
		now = nil
		HudText.keys(false)
	end
	if n.token and n.token.alive then
		n.token:free()
	end
	Held.Away:Fire(n.say or n.id)
end
local function help(n) -- keys and pad: on the glass the button USE says it
	if Ui.touch() then
		HudText.keys(false)
	else
		local list = { { "E", Held.word(), pad = "ButtonX" } }
		if n and n.book then
			table.insert(list, 1, n.with and { "Q", "BACK", pad = "ButtonB" } or { "1", "OPEN", pad = "ButtonA" })
		end
		HudText.keys(list, 1e6)
	end
end
local function raise(n, already)
	local token
	token = Control.take("read", { "arms", "act" }, {
		tag = n.kind, pace = LOOK[n.kind].pace, longest = 600,
		lost = function() -- a takedown, a scene, a fall: his hands are somewhere else
			if n.token == token then
				n.token = nil
				n.say = n.say or n.id
				n.gone()
			end
		end,
	})
	if not token then
		return false
	end
	n.token = token
	n.gone = function()
		gone(n)
	end
	n.way, n.wrist = { p = already and 1 or 0, v = 0 }, { p = already and 1 or 0, v = 0 }
	n.sway = Motion.vec()
	n.look = workspace.CurrentCamera.CFrame
	n.t, n.walk = 0, 0
	local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
	n.from = root and root.Position
	now = n
	n.thing.show(true)
	if folder().Parent ~= workspace.CurrentCamera then
		folder().Parent = workspace.CurrentCamera
	end
	if not already then
		sound(n.kind == "phone" and "phone_up" or "paper_up")
	end
	help(n)
	return true
end
local pending -- his hands are busy for a moment: it comes as soon as they are free
local WAIT = 3 -- seconds. Then it is said on the screen, nobody waits for it for ever
local function bring(n, already, failed)
	pending = nil
	if not now and raise(n, already) then
		return
	end
	pending = n
	task.spawn(function()
		local t = Clock.now()
		while pending == n and not now and Clock.now() - t < WAIT do
			task.wait(0.05)
			if pending == n and not now and raise(n, already) then
				pending = nil
				return
			end
		end
		if pending == n then
			pending = nil
			Held.Away:Fire(n.id)
			if failed then
				failed()
			end
		end
	end)
end
local rays = RaycastParams.new()
local ROOM = { deep = 2.15, least = 0.3, V(0, 0, -1), V(-0.42, 0.1, -1), V(0.42, 0.1, -1), V(-0.2, -0.35, -1), V(0.2, -0.35, -1) }
local function room(eye) -- a door or a wall right before him: what he holds would stand in it
	rays.FilterDescendantsInstances = { player.Character or workspace.CurrentCamera, workspace.CurrentCamera }
	local free = ROOM.deep
	for _, d in ipairs(ROOM) do
		local hit = workspace:Raycast(eye.Position, eye:VectorToWorldSpace(d) * ROOM.deep, rays)
		if hit and (hit.Instance.CanCollide or hit.Instance.Transparency < 0.9) then
			free = math.min(free, -eye:PointToObjectSpace(hit.Position).Z)
		end
	end
	return math.clamp((free - 0.08) / (ROOM.deep - 0.08), ROOM.least, 1)
end
local function put(n, dt, eye) -- where it is in this frame, and his arm on it
	local look = LOOK[n.kind]
	local goal = n.falls and 0 or 1
	local s = n.falls and LOOK.down or LOOK.up
	local faster = n.quick and 2.2 or 1
	local u = Motion.spring(n.way, goal, s[1] * faster, s[2], dt)
	local w = Motion.spring(n.wrist, goal, s[3] * faster, s[4], dt)
	n.t += dt
	-- it hangs a little behind his look
	local d = n.look:ToObjectSpace(eye)
	n.look = eye
	local l = d.LookVector
	local rate = V(math.clamp(l.Y, -0.3, 0.3), math.clamp(-l.X, -0.3, 0.3), 0) / math.max(dt, 1 / 240)
	local lag = Motion.spring(n.sway, V(math.clamp(rate.X, -4, 4), math.clamp(rate.Y, -4, 4), 0) * -LOOK.sway, 3.2, 0.75, dt)
	local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
	local v = root and (root.AssemblyLinearVelocity * V(1, 0, 1)).Magnitude or 0
	n.walk += v * dt * 0.62
	local bob = LOOK.step * math.min(1, v / 9)
	local rest = look.at * CF(lag.Y * 0.35 + math.sin(n.walk) * bob * 0.5, LOOK.breath * math.sin(n.t * 1.6) - math.abs(math.cos(n.walk)) * bob - lag.X * 0.35, 0) * A(lag.X * 0.5, lag.Y * 0.6, 0)
	local below = CF(LOOK.below.Position * (1 - u))
	local P = eye * below * rest * CF():Lerp(LOOK.tilt, 1 - w)
	local turned = n.turn or 0 -- a photo goes round
	local k = room(eye)
	n.k = n.k and (k < n.k and k or n.k + (k - n.k) * math.min(1, dt * 6)) or k
	k = n.k > 0.995 and 1 or n.k
	P = eye:ToObjectSpace(P)
	P = eye * (P.Rotation + P.Position * k)
	n.thing.put(turned == 0 and P or P * CF(0, math.sin(turned) * 0.05 * k, math.sin(turned) * 0.1 * k) * A(0, turned, 0), k)
	local hand = (n.hand or look.hand) * k
	local E = P * hand
	local left = Arms.world(eye, E, E + P:VectorToWorldSpace(look.arm), k, look.roll) -- the arm turns with what it holds: it never slides on it
	local right
	if n.right then
		local R = P * (n.right * k)
		right = Arms.world(eye, R, R + P:VectorToWorldSpace(look.arm * V(-1, 1, 1)), k, -look.roll)
	end
	Arms.pose("read", right, left, { scale = k })
	return u
end

-- ===== what comes in while it is up
local function later(n) -- when it may go down by itself
	n.idle = 0
end
local function work(n, t, dt) -- one after the other: dots, the message, his own words
	local s = n.thing.screen
	s:step(t)
	local job = n.jobs[1]
	if not job then
		if n.answer and n.way.p > 0.9 and not n.asked then
			n.asked = true
			task.spawn(function()
				local i = HudText.choice(n.answer)
				if now == n and not n.falls then
					n.sent = i
					table.insert(n.jobs, { from = "YOU", words = n.answer[i] or "", answer = i })
				end
			end)
		end
		if not n.stay and not (n.answer and not n.sent) and n.way.p > 0.9 then
			n.idle += dt
			if n.idle > n.rest then
				lower(false)
			end
		end
		return
	end
	n.idle = 0
	if n.way.p < 0.85 then
		return
	end
	if not job.at then
		job.at = t
		if job.from ~= "YOU" then
			s:dots(true)
		end
	end
	local since = t - job.at
	if job.from == "YOU" then
		local count = math.min(letters(job.words), math.floor(since * TYPE))
		if count ~= job.count then
			job.count = count
			s:type(string.sub(job.words, 1, (utf8.offset(job.words, count + 1) or #job.words + 1) - 1))
			sound("phone_key")
		end
		if since < letters(job.words) / TYPE + 0.28 then
			return
		end
		s:type(nil)
	elseif since < DOTS then
		return
	end
	table.remove(n.jobs, 1)
	s:add(job.from, job.words, { picture = job.picture })
	sound(job.from == "YOU" and "phone_sent" or "phone_buzz")
	n.rest = math.max(AFTER.least, AFTER.plus + letters(job.words) / 14)
	n.idle = 0
	if job.answer then
		n.answer = nil
		Held.Answer:Fire(job.answer)
	end
end
local hunted, huntAt = false, 0
local function hunt(t) -- somebody is after him
	if t - huntAt > 0.3 then
		huntAt, hunted = t, false
		local men = workspace:FindFirstChild("Enemies")
		for _, m in men and men:GetChildren() or NONE do
			if HUNT[m:GetAttribute("State")] and not m:GetAttribute("Dead") and not m:GetAttribute("Killed") then
				hunted = true
				break
			end
		end
	end
	return hunted
end
RunService:BindToRenderStep("Held", Enum.RenderPriority.Camera.Value + 3, function(dt)
	HudText.raise(Held.up()) -- the words get out of the way of what he holds
	local n = now
	if not n or Control.still() then
		return
	end
	dt = math.min(dt, 0.1)
	local eye = workspace.CurrentCamera.CFrame
	if n.turning then
		n.turning = math.min(1, n.turning + dt / LOOK.turn)
		local u = n.turning
		n.turn = math.pi * u * u * (3 - 2 * u)
		if u >= 1 then
			n.turning = nil
		end
	end
	local u = put(n, dt, eye)
	if n.falls then
		n.falls -= dt
		if u < 0.02 or n.falls <= 0 and (n.quick or u < 0.1) or n.falls < -1 then
			n.gone()
		end
		return
	end
	if n.kind == "phone" then
		work(n, Clock.now(), dt)
	end
	if now ~= n or n.falls then
		return
	end
	if hunt(Clock.now()) then
		lower(true)
	elseif n.kind == "paper" and n.from and n.t > 0.5 then
		local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
		if root and ((root.Position - n.from) * V(1, 0, 1)).Magnitude > 1.6 then -- he walks on
			lower(false)
		end
	end
end)
task.spawn(function() -- a hit: he drops what he reads
	local hit = RS:WaitForChild("PlayerHit", 60)
	if hit and hit:IsA("RemoteEvent") then
		hit.OnClientEvent:Connect(function()
			lower(true)
		end)
	end
end)
Ui.changed:Connect(function()
	if now and not now.falls then
		help(now)
	end
end)

-- ============================================================ phone
local start -- when the clock of the part began to run
local function clockNow() -- the clock of the part and what has gone by since
	local c = Places.data().clock
	local h, m = string.match(type(c) == "string" and c or "", "^(%d+):(%d+)")
	if not h then
		return ""
	end
	start = start or Clock.now()
	local all = tonumber(h) * 60 + tonumber(m) + math.floor((Clock.now() - start) / 60)
	return string.format("%02d:%02d", all // 60 % 24, all % 60)
end
workspace:GetAttributeChangedSignal("Mission"):Connect(function()
	start = nil
end)
function Held.phone(thread, o)
	o = o or NONE
	local clock = type(o.now) == "string" and o.now or nil
	if not clock and thread and #thread > 0 and thread[#thread][3] and thread[#thread][3] ~= "now" then
		clock = thread[#thread][3]
	end
	if now and now.kind == "phone" and not now.falls then -- it is up: another talk on the same glass
		local n = now
		if n.book then
			n.book, n.with = nil, nil
			n.thing.screen:contacts(nil)
		end
		n.id = o.id or n.id
		n.thing.screen:who(o.who or n.thing.screen.name or "")
		n.thing.screen:set(thread)
		n.answer, n.asked, n.sent, n.stay = o.answer, nil, nil, o.stay or o.id ~= nil
		later(n)
		return
	elseif now and o.now then
		atOnce(now)
	elseif now then -- he puts down what he reads, then he takes the phone out (bring waits for it)
		lower(true)
	end
	local t = phoneOf(o.cracked)
	local s = t.screen
	s:contacts(nil)
	s:who(o.who or "")
	s:clock(clock or clockNow())
	s:type(nil)
	s:dots(false)
	s:set(thread)
	local n = { kind = "phone", id = o.id or "phone", thing = t, jobs = {}, answer = o.answer, stay = o.stay or o.id ~= nil, idle = 0, rest = AFTER.least + 1 }
	bring(n, o.now == true, function() -- he can not take it out: the last message stands on the screen, his answer too
		local last = thread and thread[#thread]
		if last then
			HudText.tell(last[2], last[1], 1.2 + letters(last[2] or "") / 14)
		end
		for _, job in n.jobs do
			HudText.tell(job.words, job.from, 1.2 + letters(job.words) / 14)
		end
		if o.answer then
			Held.Answer:Fire(HudText.choice(o.answer))
		end
	end)
end
function Held.add(from, words, o)
	o = o or NONE
	local n = now or pending
	if n and n.kind == "phone" and not n.falls then
		if o.clock then
			n.thing.screen:clock(o.clock)
		end
		table.insert(n.jobs, { from = from, words = words or "", picture = o.picture })
	elseif words and words ~= "" then -- his hands are full: he hears it buzz and reads it like all the others
		HudText.tell(words, from, 1.2 + letters(words) / 14)
	end
end
-- ===== his contacts
local function leaf(n, who) -- who = nil: the list
	local s = n.thing.screen
	n.with = who
	if who then
		s:contacts(nil)
		s:who(who)
		s:set(n.book.thread(who))
		s.back.Visible = true
		n.book.seen(who)
	else
		n.rows = n.book.list()
		s:contacts(n.rows, not Ui.touch())
	end
	if now == n then
		help(n)
	end
end
function Held.book(b)
	if now or pending then
		return
	end
	local t = phoneOf()
	local s = t.screen
	s:clock(clockNow())
	s:type(nil)
	s:dots(false)
	local n = { kind = "phone", id = "contacts", thing = t, jobs = {}, stay = true, idle = 0, rest = 1, book = b }
	leaf(n, nil)
	if not raise(n) then
		n.book = nil
	end
end
function Held.reads()
	return now and not now.falls and now.with or nil
end
function Held.fresh()
	if now and now.book and not now.falls then
		leaf(now, now.with)
	end
end
local function choose(i) -- 0 = back
	local n = now
	if not (n and n.book and not n.falls) or n.way.p < 0.7 then
		return
	elseif i == 0 then
		if n.with then
			sound("phone_key")
			leaf(n, nil)
		end
	elseif not n.with and n.rows[i] and i <= LOOK.contact.most then
		sound("phone_key")
		leaf(n, n.rows[i].who)
	end
end
local NUMBER = { [Enum.KeyCode.One] = 1, [Enum.KeyCode.Two] = 2, [Enum.KeyCode.Three] = 3, [Enum.KeyCode.Four] = 4, [Enum.KeyCode.Five] = 5, [Enum.KeyCode.Q] = 0, [Enum.KeyCode.ButtonB] = 0 }
local presses = {} -- [finger] = where it came down
local function touched(x, y) -- a finger on the glass: where on it
	local n = now
	local glass = n and n.book and not n.falls and n.thing.glass
	if not glass then
		return
	end
	local ray = workspace.CurrentCamera:ScreenPointToRay(x, y)
	local from, way = glass.CFrame:PointToObjectSpace(ray.Origin), glass.CFrame:VectorToObjectSpace(ray.Direction)
	if math.abs(way.Z) < 1e-4 then
		return
	end
	local p = from + way * ((glass.Size.Z / 2 - from.Z) / way.Z)
	local px, py = (p.X / glass.Size.X + 0.5) * LOOK.canvas, (0.5 - p.Y / glass.Size.Y) * LOOK.high
	if px < -20 or px > LOOK.canvas + 20 or py < 0 or py > LOOK.high then
		return
	elseif n.with then
		if py < LOOK.screen.top then
			choose(0)
		end
	elseif py >= LOOK.screen.top then
		choose(math.floor((py - LOOK.screen.top) / LOOK.contact.high) + 1)
	end
end
UserInputService.InputBegan:Connect(function(input, typed)
	if NUMBER[input.KeyCode] and not typed then
		choose(NUMBER[input.KeyCode])
	elseif input.KeyCode == Enum.KeyCode.ButtonA and now and now.book and not now.with then -- pad: the newest one
		choose(1)
	elseif input.UserInputType == Enum.UserInputType.Touch and now and now.book then
		presses[input] = input.Position
	end
end)
UserInputService.InputEnded:Connect(function(input)
	local p = presses[input]
	if p then
		presses[input] = nil
		if (input.Position - p).Magnitude < 14 then -- else he turned his view
			touched(p.X, p.Y)
		end
	end
end)
function Held.rename(name)
	for _, t in phones do
		t.screen:who(name)
	end
end

-- ============================================================ paper and photo
local SHEET = { ticket = "slip", S2 = "board", news_marco = "news", news_elena = "news", card = "card", note = "tape" } -- papers of the scripts that are no ordinary sheet
local function kindOf(id, p)
	if p.sheet and LOOK.sheet[p.sheet] then
		return p.sheet
	elseif SHEET[id] and p.kind ~= "photo" then
		return SHEET[id]
	end
	return LOOK.sheet[p.kind or "note"] and p.kind or "note"
end
local function page(n) -- which lines stand on the page that is open
	local p = n.data
	local per = p.page or #p.lines
	return (n.page - 1) * per + 1, math.min(#p.lines, n.page * per)
end
local function read(id, photo)
	local p = Lines.word("papers", id)
	if not p then
		warn("Held: nobody wrote the paper " .. tostring(id))
		Held.Away:Fire(id) -- nobody waits for it for ever
		return
	end
	if now then
		atOnce(now)
	end
	local lines = {}
	for _, l in p.lines or NONE do
		if type(l) == "string" and not string.match(l, "^%(small, below") then -- an old stage direction is no writing
			table.insert(lines, l)
		end
	end
	p = table.clone(p)
	p.lines, p.special = lines, LOOK.special[id]
	local kind = photo and "photo" or kindOf(id, p)
	local t = sheetOf(kind)
	local n = { kind = "paper", id = id, thing = t, data = p, page = 1, pages = p.page and math.max(1, math.ceil(#lines / p.page)) or 1 }
	t.back:ClearAllChildren()
	if kind == "photo" then
		local picture = Ui.image("Photo_" .. tostring(p.photo or id), true)
		n.back = #lines > 0
		if picture ~= "" then
			t.front:ClearAllChildren()
			local rim = t.look.rim
			make("ImageLabel", t.front, { Name = "Picture", Image = picture, BackgroundTransparency = 1, ScaleType = Enum.ScaleType.Crop, Position = UDim2.fromOffset(rim, rim), Size = UDim2.new(1, -2 * rim, 1, -2 * rim) })
			if n.back then
				write(t, t.back, p, 1, #lines)
			end
			n.canTurn = n.back
		else -- no picture yet: the back tells the story
			write(t, t.front, p, 1, #lines)
		end
	else
		write(t, t.front, p, page(n))
	end
	local size = t.look.size
	n.hand = V(-size.X / 2 + 0.03, -size.Y * 0.3, -0.11)
	if size.X > 1.2 then
		n.right = V(size.X / 2 - 0.03, -size.Y * 0.34, -0.11)
	end
	bring(n, false)
	if p.below then
		task.delay(0.9, function()
			if now == n and not n.falls or pending == n then
				HudText.tell(p.below, nil, 2 + letters(p.below) / 14)
			end
		end)
	end
end
function atOnce(n)
	n.falls, n.say = 0, n.say or n.id
	n.gone()
end
function Held.paper(id)
	local p = Lines.word("papers", id)
	read(id, p and p.kind == "photo")
end
function Held.photo(id)
	read(id, true)
end
function Held.word()
	local n = now
	if n and n.kind == "paper" then
		if n.canTurn then
			return "TURN"
		elseif n.page < n.pages then
			return "NEXT"
		end
	end
	return "AWAY"
end
function Held.close(quick)
	local n = now
	if pending then -- it never came up
		local id = pending.id
		pending = nil
		Held.Away:Fire(quick and "closed" or id)
	end
	if not n or n.falls and not quick then
		return
	end
	if quick then
		n.falls, n.say = 0, "closed"
		HudText.keys(false)
		n.gone()
	elseif n.canTurn then
		n.canTurn = nil
		n.turning = 0
		sound("paper_turn")
		help(n)
	elseif n.kind == "paper" and n.page < n.pages then
		n.page += 1
		write(n.thing, n.thing.front, n.data, page(n))
		sound("paper_turn")
		help(n)
	else
		lower(false)
	end
end
function Held.up()
	return now ~= nil and not now.falls and now.kind or false
end
return Held
