-- THE HIT: every full screen that is no game (client, ReplicatedStorage.Menus): main menu, chapters, the six missions, credits, settings, pause, the end of a mission, the end of the chapter.
--   Menus.start(gui)      once, by the script in StarterGui.MainMenu: the game begins with the main menu
--   Menus.main()          back to the main menu · Menus.select() the page with the six missions
--   Menus.pause(on)       over the running game · Menus.settings(from) from = "main" | "pause"
--   Menus.finish(info)    result of a mission { id, title, n, time, falls, seen, people = { { who, seen, alive } }, papers = { found, of }, before, after = { id, title, kind } }
--   Menus.card(id)        end of the chapter. Yields until it is over
--   Menus.open() -> boolean      a menu lies over everything. MissionClient asks ten times a second: open = the world stands still
--   Menus.close()         whatever is open goes (the director starts something by himself)
-- Pictures of the missions: put a picture Ui_Mission_M1 .. Ui_Mission_M6 into assets (tools/assets.py add), high format 1 : 2, nothing else is needed. Without one the card stays plain.
-- The director is told: RS.Mission:FireServer("play", id, goOn) ("next") ("restart", Run) ("retry", Run) ("quit").
local GuiService = game:GetService("GuiService")
local MarketplaceService = game:GetService("MarketplaceService")
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local UIS = game:GetService("UserInputService")
local player = Players.LocalPlayer

local Ui = require(RS:WaitForChild("Ui"))
local Control = require(RS:WaitForChild("Control"))
local Settings = require(RS:WaitForChild("Settings"))
local Loader = require(RS:WaitForChild("Loader"))
local Late = require(RS:WaitForChild("Late"))
local Chapter = require(RS:WaitForChild("Missions"):WaitForChild("Chapter"))
local HudText = Late.get("HudText")
local C = Ui.C

-- ============================================================ THE LOOK: all numbers, only here. px of the 1280 x 720 canvas
local S, D = Enum.EasingStyle, Enum.EasingDirection
local LOOK = {
	left = 96, -- everything begins here
	-- the approved menu
	title = { x = 96, y = 113, css = 112, space = 2 },
	red = { w = 380, h = 92, y = 298 },
	row = { h = 64, gap = 12 },
	glow = { 8, 1.25, 0.985 }, -- frames, each so much bigger, how clear
	boss = { x = 0.714, high = 720, wide = 560 }, -- middle of him: part of the screen's width. The picture (ui/boss.py) stands on the lower edge
	-- chapters
	back = { h = 74, top = 48, bar = 8, chapters = 268, credits = 236, page = 250 },
	cards = { y = 190, under = 124, h = 420, big = { 96, 680, 0.7 }, small = { 796, 388, 0.6 }, name = { 64, 1.9, 29, 309 }, dark = { 54, 2.2, 29, 321 }, arrow = { 25, 36, 625, 351.5 }, lock = { 330.5, 348.5 } },
	-- the six missions: one week off the calendar in the shop
	week = { y = 214, w = 171, h = 330, gap = 12, night = 24, day = { 24, 2, 14, 14 }, name = { 30, 1, 14, 40 }, lock = 40, strike = 3, line = { 26, 28 }, best = { 20, 66 } },
	-- pause, settings, end
	pause = { title = { 64, 2, 88 }, goal = { 25, 172 }, y = 214, red = 84, row = 76, gap = 8, log = { 690, 246, 21, 26, 46, 150 } },
	set = { y = 128, h = 84, gap = 8, w = 1088, name = { 28, 2, 26 }, value = { 28, 2 }, box = 454, arrow = { 14, 24, 34 }, steps = { 290, 18, 6, 0.14 }, tab = { 26, 3, 40 } },
	-- css, space, y · line: wide, y · tally: one stroke wide, high, gap, more after five, y
	finish = { n = { 24.3, 5.2, 103 }, title = { 92, 1.7, 118 }, line = { 456, 254 }, tally = { 5.2, 59, 10.4, 15.6, 285 }, seen = { 38.3, 1.4, 358 }, fact = { 22.6, 2.6, 0.9, 418, 14, 38 }, y = 490, red = 84, row = 64, gap = 14,
		dark = 0.62, side = { 0.368, 0.279, 360 } }, -- the glass over the picture · its left half once more: solid so far, soft end so wide (parts of the screen), one tile high
	card = { css = 96, space = 1.3, y = 350.5, line = 413, soon = { 26, 6, 452 }, dark = 1.5, fade = 1.4, stay = 5, tap = 3 },
	grounds = { -- how solid the dark is from left to right
		pause = { { 0, 0.94 }, { 0.38, 0.86 }, { 1, 0.35 } },
		set = { { 0, 0.93 }, { 1, 0.93 } },
	},
	-- motion of the approved menu
	out = 0.15, into = 0.25, pop = { 0.96, 0.3, S.Quint, D.Out }, after = 0.12, flash = { 0.65, 0.4, S.Quad, D.Out },
	quick = 0.12, sure = 2.5,
	book = 3, -- s the first page waits at most for what he has done so far
}
local OUT, INTO = TweenInfo.new(LOOK.out, S.Linear), TweenInfo.new(LOOK.into, S.Quint, D.Out)
local ALL = { "camera", "look", "move", "act", "arms", "hud" }
local SEEN = { "look", "move", "act", "hud" } -- the pause: his hands and the picture stay

-- ============================================================ small helpers
local Menus = {}
local function info(t, from)
	return TweenInfo.new(t[from], t[from + 1], t[from + 2])
end
local function make(class, parent, props)
	local o = Instance.new(class)
	for k, v in props do
		o[k] = v
	end
	o.Parent = parent
	return o
end
local function box(parent, name, x, y, w, h, props)
	props = props or {}
	props.Name, props.BorderSizePixel = name, 0
	props.Position, props.Size = UDim2.fromOffset(x, y), UDim2.fromOffset(w, h)
	if props.BackgroundColor3 == nil then
		props.BackgroundTransparency = 1
	end
	return make("Frame", parent, props)
end
local function corner(parent, r)
	make("UICorner", parent, { CornerRadius = UDim.new(0, r or 4) })
end
local function text(parent, name, x, y, o)
	o.name = name
	local t = Ui.text(parent, o)
	local side = o.align == "center" and 0.5 or o.align == "right" and 1 or 0
	t.gui.AnchorPoint, t.gui.Position = Vector2.new(side, 0), UDim2.fromOffset(x, y)
	return t
end
local pictures
local function picture(name) -- its number, or nil without a word when nobody has made it yet
	if pictures == nil then
		pictures = {}
		for _, m in RS:GetChildren() do -- UiIds is made by the build
			if m.Name == "UiIds" then
				pictures = require(m)
			end
		end
	end
	return pictures["Ui_" .. name] and Ui.image(name) or nil
end
local function button(parent, o) -- a button of Ui that can grow out of its middle
	local b = Ui.flat(parent, o)
	b.gui.AnchorPoint, b.gui.Position = Vector2.new(0.5, 0.5), UDim2.fromOffset(o.x + o.w / 2, o.y + o.h / 2)
	b.pop = make("UIScale", b.gui, { Name = "Pop" })
	return b
end
local function blink(flash) -- the white light over something that comes
	flash.BackgroundTransparency = LOOK.flash[1]
	TweenService:Create(flash, info(LOOK.flash, 2), { BackgroundTransparency = 1 }):Play()
end
local function pop(list) -- one after the other: a bit bigger, a white light
	for i, e in list do
		for _, s in e.pops do
			s.Scale = LOOK.pop[1]
		end
		task.delay((i - 1) * LOOK.after, function()
			for _, s in e.pops do
				TweenService:Create(s, info(LOOK.pop, 2), { Scale = 1 }):Play()
			end
			if e.flash then
				blink(e.flash)
			end
		end)
	end
end
local function ground(parent, points) -- dark from left to right
	local g = make("Frame", parent, { Name = "Ground", BackgroundColor3 = C.BG, BorderSizePixel = 0, Size = UDim2.fromScale(1, 1), ZIndex = 0 })
	local keys = {}
	for _, p in points do
		table.insert(keys, NumberSequenceKeypoint.new(p[1], 1 - p[2]))
	end
	make("UIGradient", g, { Transparency = NumberSequence.new(keys) })
	return g
end

-- ============================================================ the gui and its pages
local gui, bg, mouse
local function open(own)
	if gui then
		return
	end
	gui = own or player:WaitForChild("PlayerGui"):FindFirstChild("MainMenu") or Ui.gui("MainMenu", 10, "full")
	bg = gui:FindFirstChild("Bg") or make("Frame", gui, { Name = "Bg", BackgroundColor3 = C.BG, BorderSizePixel = 0, Size = UDim2.fromScale(1, 1), ZIndex = 0, Visible = false })
	mouse = make("TextButton", gui, { Name = "Mouse", Text = "", Modal = true, AutoButtonColor = false, Selectable = false, BackgroundTransparency = 1, Size = UDim2.fromOffset(1, 1), Visible = false }) -- first person holds the mouse, a modal button lets it go
end
local pages, build = {}, {}
local current, busy = nil, false
local token, kind = nil, nil -- what a page has taken: kind = "main" | "pause" | "end"
local turn = 0 -- a new number with every page: old threads stop
local function take(what)
	if kind == what and token and token.alive then
		return true
	end
	if token then
		token:free()
	end
	kind = what
	if what == "pause" then
		token = Control.take("menu", SEEN, { tag = "pause", over = true })
	else
		token = Control.take("menu", ALL, { tag = what, noStick = true, longest = math.huge })
	end
	if not token then
		kind = nil
	end
	return token ~= nil
end
local function give()
	if token then
		token:free()
	end
	token, kind = nil, nil
end
local function page(name)
	open()
	local p = pages[name]
	if not p then
		p = { name = name, list = {} }
		p.frame = make("Frame", gui, { Name = name, BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), Visible = false, ZIndex = 2 })
		pages[name] = p
		build[name](p)
	end
	return p
end
local function go(name, ...) -- the old page goes, the new one comes. name = nil: nothing is open any more
	turn += 1
	local mine, old = turn, current
	busy = true
	if old then
		if old.leave then
			old.leave()
		end
		Ui.focus(false)
		Ui.hide(old.frame, OUT)
		task.wait(LOOK.out)
	end
	if turn ~= mine then
		return false
	end
	current = name and page(name) or nil
	mouse.Visible = current ~= nil
	bg.Visible = current ~= nil and current.solid == true
	if current then
		if current.come then
			current.come(...)
		end
		Ui.show(current.frame, INTO)
		if current.pops then
			pop(current.pops())
		end
		Ui.focus(current.list)
	end
	busy = false
	return true
end
local function tapped(b, fn) -- one thing at a time: a button of a page that is on its way out does nothing
	b.tapped:Connect(function()
		if not busy then
			fn()
		end
	end)
end
local function tell(...)
	RS:WaitForChild("Mission"):FireServer(...)
end
local tops = {} -- back buttons stay clear of Roblox's own buttons
local function under(back, fn)
	local function fit()
		local w, h = Ui.screen()
		local s = math.min(w / 1280, h / 720)
		local inset = GuiService.TopbarInset.Height
		local y = math.max(LOOK.back.top, (inset + LOOK.back.bar - (h - 720 * s) / 2) / s) + 6
		back.gui.Position = UDim2.fromOffset(LOOK.left + back.o.w / 2, y + back.o.h / 2)
		if fn then
			fn(y)
		end
	end
	table.insert(tops, fit)
	fit()
end
Ui.changed:Connect(function()
	for _, fit in tops do
		fit()
	end
end)

-- ============================================================ a part of the chapter starts
local function start(id, goOn, anew) -- the loading picture comes over the menu, then the menu goes
	local part = Chapter.get(goOn and id or Chapter.way(id, Settings.book().done or {})) -- a new mission begins with the visit to the shop before it
	turn += 1
	local mine = turn
	busy = true
	Ui.focus(false)
	Loader.begin({ title = part.title, line = part.line, day = part.day })
	task.wait(0.36)
	if current then
		if current.leave then
			current.leave()
		end
		Ui.hide(current.frame, 0)
		current = nil
	end
	bg.Visible, mouse.Visible = false, false
	give()
	local was = workspace:GetAttribute("Phase")
	tell("play", id, goOn == true, anew == true)
	local stop = os.clock() + 8
	while workspace:GetAttribute("Phase") == was and os.clock() < stop and turn == mine do
		task.wait()
	end
	busy = false
	if workspace:GetAttribute("Phase") == was and turn == mine then -- the director does not know this part: back to where he was
		Loader.away()
		Menus.main()
	end
end
local function continue() -- where the chapter stands, from the last checkpoint
	local book = Settings.book()
	start(book.part or Chapter.order[1], true)
end
local function begun(book) -- has he played at all
	return book.part ~= nil and (book.point ~= nil or next(book.done or {}) ~= nil)
end

-- ============================================================ main menu
function build.Main(p)
	p.solid = true
	local l = LOOK.boss
	local boss = picture("Boss")
	if boss then -- the picture has its own dark around him, it ends in the colour of the ground
		local him = make("ImageLabel", p.frame, { Name = "Boss", BackgroundTransparency = 1, Image = boss, ScaleType = Enum.ScaleType.Fit, AnchorPoint = Vector2.new(0.5, 1), ZIndex = 1 })
		local function fit()
			local w, h = Ui.screen()
			local s = math.min(w / 1280, h / 720)
			him.Size = UDim2.fromOffset(l.wide * s, l.high * s)
			him.Position = UDim2.fromScale(l.x, 1)
		end
		Ui.changed:Connect(fit)
		fit()
	end
	local canvas = Ui.canvas(p.frame, "left")
	canvas.ZIndex = 2
	local t, r, row = LOOK.title, LOOK.red, LOOK.row
	text(canvas, "Title", t.x, t.y, { text = "THE HIT", css = t.css, space = t.space })
	local glow = box(canvas, "Glow", t.x + r.w / 2, r.y + r.h / 2, r.w, r.h, { AnchorPoint = Vector2.new(0.5, 0.5) })
	local grow = make("UIScale", glow, { Name = "Pop" })
	for i = 1, LOOK.glow[1] do
		local e = i * LOOK.glow[2]
		local g = make("Frame", glow, { Name = "G" .. i, BackgroundColor3 = C.RED, BackgroundTransparency = LOOK.glow[3], BorderSizePixel = 0, Position = UDim2.fromOffset(-e, -e), Size = UDim2.new(1, e * 2, 1, e * 2) })
		corner(g, 4 + e)
	end
	local play = button(canvas, { name = "Play", x = t.x, y = r.y, w = r.w, h = r.h, word = "PLAY", red = true, arrow = true })
	local rows = {}
	local function add(name, word)
		local b = button(canvas, { name = name, x = t.x, y = r.y + r.h + row.gap, w = r.w, h = row.h, word = word })
		table.insert(rows, b)
		return b
	end
	local chapters, settings, credits = add("Chapters", "CHAPTERS"), add("Settings", "SETTINGS"), add("Credits", "CREDITS")
	local again = false -- he has a game that goes on
	local function lay()
		again = begun(Settings.book())
		play:word(again and "CONTINUE" or "PLAY")
		local y = r.y + r.h + row.gap
		table.clear(p.list)
		table.insert(p.list, play)
		for _, b in rows do
			b.gui.Visible = b ~= chapters or again
			if b.gui.Visible then
				b.gui.Position = UDim2.fromOffset(t.x + r.w / 2, y + row.h / 2)
				y += row.h + row.gap
				table.insert(p.list, b)
			end
		end
	end
	Settings.booked(function()
		lay()
		if current == p and not busy then
			Ui.focus(p.list)
		end
	end)
	tapped(play, function()
		if again then
			continue()
		else
			go("Chapters")
		end
	end)
	tapped(chapters, function()
		go("Chapters")
	end)
	tapped(settings, function()
		Menus.settings("main")
	end)
	tapped(credits, function()
		go("Credits")
	end)
	p.pops = function()
		local list = { { pops = { play.pop, grow }, flash = play.flash } }
		for _, b in rows do
			if b.gui.Visible then
				table.insert(list, { pops = { b.pop }, flash = b.flash })
			end
		end
		return list
	end
end

-- ============================================================ chapters: the approved page
local function lock(parent, x, y, color) -- a small padlock out of frames
	local f = box(parent, "Lock", x, y, 26, 32)
	corner(box(f, "Body", 2, 13, 22, 17, { BackgroundColor3 = color, ZIndex = 2 }), 2)
	local s = box(f, "Shackle", 8.5, 4.5, 9, 14)
	make("UICorner", s, { CornerRadius = UDim.new(0.5, 0) })
	make("UIStroke", s, { Color = color, Thickness = 3, ApplyStrokeMode = Enum.ApplyStrokeMode.Border })
	return f
end
local function arrow(parent, x, y, w, h, color)
	return make("ImageLabel", parent, { Name = "Arrow", BackgroundTransparency = 1, Image = Ui.image("Arrow"), ImageRectOffset = Vector2.new(102, 36), ImageRectSize = Vector2.new(308, 440), ScaleType = Enum.ScaleType.Stretch, ImageColor3 = color, Position = UDim2.fromOffset(x, y), Size = UDim2.fromOffset(w, h), ZIndex = 3 })
end
local function card(parent, name, x, y, w, h, o) -- a picture that sinks into the dark, something to press. o = { image, rect, fade, border }
	local c = make("TextButton", parent, { Name = name, Text = "", AutoButtonColor = false, Selectable = false, BackgroundColor3 = C.PANEL, BorderSizePixel = 0, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(x + w / 2, y + h / 2), Size = UDim2.fromOffset(w, h) })
	corner(c)
	if o.image then
		local pic = make("ImageLabel", c, { Name = "Pic", BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), Image = o.image, ScaleType = Enum.ScaleType.Crop, ImageColor3 = o.tint or C.WHITE })
		if o.rect then
			pic.ImageRectSize = o.rect
		end
		corner(pic)
		local g = make("Frame", c, { Name = "Fade", BackgroundColor3 = C.PANEL, BorderSizePixel = 0, Size = UDim2.fromScale(1, 1), ZIndex = 2 })
		corner(g)
		make("UIGradient", g, { Rotation = 90, Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(1 - o.fade, 1), NumberSequenceKeypoint.new(o.solid or 0.82, 0), NumberSequenceKeypoint.new(1, 0) }) })
	end
	local ring = make("Frame", c, { Name = "Border", BackgroundTransparency = 1, Position = UDim2.fromOffset(3, 3), Size = UDim2.new(1, -6, 1, -6), ZIndex = 4 })
	corner(ring, 1)
	local red = make("UIStroke", ring, { Color = C.RED, Thickness = 3, ApplyStrokeMode = Enum.ApplyStrokeMode.Border, Enabled = o.border == true })
	local flash = make("Frame", c, { Name = "Flash", BackgroundColor3 = C.WHITE, BackgroundTransparency = 1, BorderSizePixel = 0, Size = UDim2.fromScale(1, 1), ZIndex = 5 })
	flash:SetAttribute("Look", 1)
	corner(flash)
	local self = { gui = c, flash = flash, pop = make("UIScale", c, { Name = "Pop" }), ring = red, enabled = true, border = o.border == true, o = { red = o.border == true } }
	function self.press()
		if self.enabled and not busy and self.tap then
			busy = true
			Ui.tick()
			flash.BackgroundTransparency = LOOK.flash[1]
			TweenService:Create(flash, TweenInfo.new(0.35, S.Quad, D.Out), { BackgroundTransparency = 1 }):Play()
			task.delay(0.15, function()
				busy = false
				self.tap()
			end)
		end
	end
	function self.look(_, on) -- chosen by pad or keys
		red.Enabled = on or self.border
	end
	c.Activated:Connect(self.press)
	return self
end
local function sure(b, word, fn) -- asks once: the word becomes SURE?, the second tap does it
	local n = 0
	tapped(b, function()
		if b.asked then
			b.asked = nil
			b:word(word)
			fn()
			return
		end
		n += 1
		local mine = n
		b.asked = true
		b:word("SURE?")
		task.delay(LOOK.sure, function()
			if n == mine and b.asked then
				b.asked = nil
				b:word(word)
			end
		end)
	end)
	return function()
		n += 1
		b.asked = nil
		b:word(word)
	end
end
function build.Chapters(p)
	p.solid = true
	local canvas = Ui.canvas(p.frame, "left")
	local l = LOOK.cards
	local back = button(canvas, { name = "Back", x = LOOK.left, y = 80, w = LOOK.back.chapters, h = LOOK.back.h, word = "CHAPTERS", back = true })
	local rect = Vector2.new(716, 544)
	local one = card(canvas, "Payback", l.big[1], l.y, l.big[2], l.h, { image = Ui.image("Menu_Chapter1"), rect = rect, fade = l.big[3], border = true })
	local n = l.name
	text(one.gui, "Label", n[3], n[4], { text = Chapter.title, css = n[1], space = n[2] }).gui.ZIndex = 3
	arrow(one.gui, l.arrow[3], l.arrow[4], l.arrow[1], l.arrow[2], C.RED)
	local two = card(canvas, "Locked", l.small[1], l.y, l.small[2], l.h, { image = Ui.image("Menu_Chapter2"), rect = rect, fade = l.small[3] })
	n = l.dark
	text(two.gui, "Label", n[3], n[4], { text = "???", css = n[1], space = n[2], color = C.LOCK }).gui.ZIndex = 3
	lock(two.gui, l.lock[1], l.lock[2], C.LOCK).ZIndex = 3
	under(back, function(y)
		local top = math.max(l.y, y + l.under)
		one.gui.Position = UDim2.fromOffset(l.big[1] + l.big[2] / 2, top + l.h / 2)
		two.gui.Position = UDim2.fromOffset(l.small[1] + l.small[2] / 2, top + l.h / 2)
	end)
	-- owner, 29 Dec 2026: a tap on Chapter 1 plays, no page with missions. It goes on where he stopped, START OVER is the whole chapter from its first second
	local over = button(canvas, { name = "StartOver", x = 1194 - 284, y = 80, w = 284, h = LOOK.back.h, word = "START OVER", css = 30 })
	under(back, function(y)
		over.gui.Position = UDim2.fromOffset(1194 - 142, y + LOOK.back.h / 2)
	end)
	one.tap = function()
		local book = Settings.book()
		local last = Chapter.order[#Chapter.order]
		if begun(book) and not (book.part == last and (book.done or {})[last]) then
			continue()
		else
			start(Chapter.order[1], false, true)
		end
	end
	local calm = sure(over, "START OVER", function()
		start(Chapter.order[1], false, true)
	end)
	tapped(back, function()
		go("Main")
	end)
	local function lay()
		over.gui.Visible = begun(Settings.book())
		p.list = { back, one, back = function()
			back:press()
		end }
		if over.gui.Visible then
			table.insert(p.list, over)
		end
	end
	lay()
	Settings.booked(function()
		lay()
		if current == p and not busy then
			Ui.focus(p.list)
		end
	end)
	p.come = function()
		calm()
		Settings.ask()
	end
	p.pops = function()
		return { { pops = { one.pop }, flash = one.flash }, { pops = { two.pop }, flash = two.flash } }
	end
end

-- ============================================================ the six missions: one week off the calendar
local DAYS = { M1 = "FRI 21", M2 = "SAT 22", M3 = "SUN 23", M4 = "MIDNIGHT", M5 = "THU 27", M6 = "FRI 28" }
local function clock(s)
	return string.format("%d:%02d", s // 60, s % 60)
end
function build.Missions(p)
	p.solid = true
	local canvas = Ui.canvas(p.frame, "left")
	local l = LOOK.week
	local back = button(canvas, { name = "Back", x = LOOK.left, y = 80, w = LOOK.back.page, h = LOOK.back.h, word = Chapter.title, back = true })
	local over = button(canvas, { name = "StartOver", x = 900, y = 80, w = 284, h = LOOK.back.h, word = "START OVER", css = 30 })
	local words = text(canvas, "Line", LOOK.left, 0, { text = " ", css = l.line[1], weight = "Regular", color = C.SAY })
	local best = text(canvas, "Best", LOOK.left, 0, { text = " ", css = l.best[1], weight = "Medium", color = C.GREY, space = 2, caps = true })
	local cards = {}
	local x = LOOK.left
	for i, m in Chapter.missions() do
		if m.id == "M5" then
			x += l.night -- three days nobody played
		end
		local c = card(canvas, m.id, x, l.y, l.w, l.h, { image = picture("Mission_" .. m.id), fade = 0.7, solid = 0.86 })
		c.x, c.part = x, m
		c.day = text(c.gui, "Day", l.day[3], l.day[4], { text = DAYS[m.id] or m.day or "", css = l.day[1], space = l.day[2], weight = "SemiBold" })
		c.name = text(c.gui, "Label", l.name[3], l.h - l.name[4] - l.name[1], { text = m.title, css = l.name[1], space = l.name[2], fit = l.w - 2 * l.name[3] })
		c.strike = box(c.gui, "Strike", l.day[3] - 4, l.day[4] + math.floor(l.day[1] * 0.79), 10, l.strike, { BackgroundColor3 = C.RED, ZIndex = 4 })
		c.lock = lock(c.gui, l.name[3] - 2, l.h - l.name[4] - l.name[1] - l.lock, C.LOCK)
		c.day.gui.ZIndex, c.name.gui.ZIndex, c.lock.ZIndex = 3, 3, 3
		cards[i] = c
		x += l.w + l.gap
	end
	local chosen
	local function choose(c) -- the words under the row belong to this one
		chosen = c
		words:set(c.part.line or " ")
		local b = (Settings.book().best or {})[c.part.id]
		best:set(b and b.time and string.format("%s   %s", clock(b.time), b.seen == 0 and "NOBODY SAW YOU" or (b.seen or 0) .. " SAW YOU") or " ")
	end
	local function lay()
		local book = Settings.book()
		local done = book.done or {}
		local nextOne
		table.clear(p.list)
		table.insert(p.list, back)
		for _, c in cards do
			local state = Chapter.state(c.part.id, done)
			local locked = state == "locked"
			c.state, c.enabled, c.border, c.o.red = state, not locked, state == "next", state == "next"
			c.ring.Enabled = c.border
			c.strike.Visible, c.lock.Visible = state == "done", locked
			c.strike.Size = UDim2.fromOffset(c.day.width + 8, l.strike)
			c.day:color(state == "next" and C.W or locked and C.LOCK or C.GREY)
			c.name:color(locked and C.LOCK or C.W)
			local pic = c.gui:FindFirstChild("Pic")
			if pic then
				pic.ImageColor3 = locked and Color3.fromRGB(46, 46, 48) or C.WHITE
			end
			nextOne = nextOne or state == "next" and c or nil
			if not locked then
				table.insert(p.list, c)
			end
		end
		p.nextOne = nextOne
		local inside = nextOne ~= nil and book.point ~= nil and book.part == nextOne.part.id
		over.gui.Visible = inside
		if inside then
			table.insert(p.list, over)
		end
		p.list.back = function()
			back:press()
		end
		choose(nextOne or cards[#cards])
	end
	for _, c in cards do
		c.tap = function()
			local book = Settings.book()
			if c.state == "next" and book.part and (book.part == c.part.id or book.part == Chapter.way(c.part.id, book.done or {})) then
				continue()
			else
				start(c.part.id, false)
			end
		end
		local look = c.look
		c.look = function(self, on)
			look(self, on)
			if on then
				choose(c)
			end
		end
		c.side = function(self, by)
			local i = table.find(p.list, self)
			local to = i and p.list[i + by]
			Ui.choose(to and to.part and to or self) -- left and right stay in the week, up and down also reach the buttons over it
		end
	end
	under(back, function(y)
		local top = math.max(l.y, y + LOOK.cards.under)
		for _, c in cards do
			c.gui.Position = UDim2.fromOffset(c.x + l.w / 2, top + l.h / 2)
		end
		words.gui.Position = UDim2.fromOffset(LOOK.left, top + l.h + l.line[2])
		best.gui.Position = UDim2.fromOffset(LOOK.left, top + l.h + l.best[2])
		over.gui.Position = UDim2.fromOffset(1194 - 142, y + LOOK.back.h / 2)
	end)
	tapped(over, function()
		start(p.nextOne.part.id, false)
	end)
	tapped(back, function()
		go("Chapters")
	end)
	Settings.booked(function()
		lay()
		if current == p and not busy then
			Ui.focus(p.list)
		end
	end)
	p.come = function()
		Settings.ask()
	end
	p.pops = function()
		local list = {}
		for i, c in cards do
			list[i] = { pops = { c.pop } }
		end
		return list
	end
end

-- ============================================================ credits and support: the approved pages
function build.Credits(p)
	p.solid = true
	local rect = Vector2.new(716, 544)
	make("ImageLabel", p.frame, { Name = "Pic", BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), Image = Ui.image("Menu_Chapter1"), ImageRectSize = rect, ScaleType = Enum.ScaleType.Crop, ImageColor3 = Color3.fromRGB(82, 82, 82) })
	local shade = make("Frame", p.frame, { Name = "Shade", BackgroundColor3 = C.BG, BorderSizePixel = 0, Size = UDim2.fromScale(1, 1), ZIndex = 2 })
	make("UIGradient", shade, { Rotation = 90, Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(0.35, 1), NumberSequenceKeypoint.new(0.65, 1), NumberSequenceKeypoint.new(1, 0) }) })
	local left, mid = Ui.canvas(p.frame, "left"), Ui.canvas(p.frame, "middle")
	left.ZIndex, left.Name, mid.ZIndex, mid.Name = 3, "Left", 3, "Mid"
	local back = button(left, { name = "Back", x = LOOK.left, y = 80, w = LOOK.back.credits, h = LOOK.back.h, word = "CREDITS", back = true })
	under(back)
	text(mid, "MadeBy", 640, 239, { text = "MADE BY", css = 18, weight = "SemiBold", color = C.RED, space = 6, align = "center" })
	text(mid, "Name", 640, 260, { text = "CROWCRUMB", css = 54, space = 3, align = "center" })
	text(mid, "Thanks", 640, 378, { text = "THANKS FOR PLAYING", css = 20, weight = "Medium", color = C.GREY, space = 6, align = "center" })
	local support = button(mid, { name = "Support", x = 510, y = 433, w = 260, h = 64, word = "SUPPORT", red = true, center = true, css = 30 })
	-- the little window
	local window = make("Frame", p.frame, { Name = "Popup", BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), Visible = false, ZIndex = 10 })
	local dim = make("TextButton", window, { Name = "Dim", Text = "", AutoButtonColor = false, Selectable = false, BackgroundColor3 = C.BLACK, BackgroundTransparency = 0.35, BorderSizePixel = 0, Size = UDim2.fromScale(1, 1) })
	local m = Ui.canvas(window, "middle")
	m.ZIndex, m.Name = 2, "Mid"
	local panel = make("Frame", m, { Name = "Panel", BackgroundColor3 = C.PANEL, BorderSizePixel = 0, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(640, 360), Size = UDim2.fromOffset(520, 276) })
	corner(panel)
	local edge = make("UIStroke", panel, { Color = C.WHITE, Transparency = 0.88, ApplyStrokeMode = Enum.ApplyStrokeMode.Border })
	local function thin()
		edge.Thickness = 1 / math.max(m.Fit.Scale, 0.01)
	end
	Ui.changed:Connect(thin)
	thin()
	local grow = make("UIScale", panel, { Name = "Pop" })
	text(panel, "Title", 260, 25, { text = "SUPPORT", css = 40, space = 3, align = "center" })
	local list = { back = nil }
	for i, robux in { 25, 100, 500 } do
		local b = button(panel, { name = "R" .. robux, x = 37 + (i - 1) * 152.65, y = 105, w = 140.7, h = 64, word = "R$ " .. robux, center = true, css = 30 })
		b.gui:SetAttribute("ProductId", 0)
		tapped(b, function()
			local id = b.gui:GetAttribute("ProductId")
			if id and id > 0 then
				MarketplaceService:PromptProductPurchase(player, id)
			end
		end)
		table.insert(list, b)
	end
	local close = button(panel, { name = "Close", x = 37, y = 181, w = 446, h = 64, word = "CLOSE", red = true, center = true, css = 30 })
	table.insert(list, close)
	local function shut()
		Ui.hide(window, LOOK.out)
		TweenService:Create(grow, TweenInfo.new(LOOK.out), { Scale = LOOK.pop[1] }):Play()
		Ui.focus(p.list)
	end
	list.back = shut
	tapped(support, function()
		pop({ { pops = { grow } } })
		Ui.show(window, LOOK.pop[2])
		Ui.focus(list)
	end)
	tapped(close, shut)
	dim.Activated:Connect(function()
		Ui.tick()
		shut()
	end)
	tapped(back, function()
		go("Main")
	end)
	p.list = { back, support, back = function()
		back:press()
	end }
	p.leave = function()
		Ui.hide(window, LOOK.out)
	end
end

-- ============================================================ settings
local ON_OFF = { { true, "ON" }, { false, "OFF" } }
local ROWS = { -- tab = { word, rows { name of the setting, word, its values or nothing for steps } }
	{ "GAME", {
		{ "look", "LOOK SPEED", from = 1 }, { "aim", "AIM HELP", ON_OFF }, { "crouch", "CROUCH", { { "hold", "HOLD" }, { "tap", "TAP" } } },
		{ "shake", "CAMERA SHAKE", { { 0, "OFF" }, { 5, "HALF" }, { 10, "FULL" } } },
		{ "subs", "SUBTITLES", { { "off", "OFF" }, { "small", "SMALL" }, { "normal", "NORMAL" }, { "large", "LARGE" } } }, { "names", "NAMES", ON_OFF },
	} },
	{ "SOUND AND PICTURE", {
		{ "voices", "VOICES", from = 0 }, { "sound", "SOUND", from = 0 }, { "graphics", "GRAPHICS", { { "auto", "AUTO" }, { 1, "LOW" }, { 2, "MEDIUM" }, { 3, "HIGH" } } },
	} },
}
local LEVEL = { [0] = "LOW", "LOW", "MEDIUM", "HIGH" }
function build.Settings(p)
	ground(p.frame, LOOK.grounds.set)
	local canvas = Ui.canvas(p.frame, "left")
	canvas.ZIndex = 2
	local l = LOOK.set
	local back = button(canvas, { name = "Back", x = LOOK.left, y = 40, w = LOOK.back.page, h = LOOK.back.h, word = "SETTINGS", back = true })
	local tabs, sheets = {}, {}
	local function row(sheet, i, e)
		local name, word, values = e[1], e[2], e[3]
		local r = { enabled = true, o = { red = i == 1 } } -- pad and keys begin on the first row
		r.gui = make("TextButton", sheet, { Name = name, Text = "", AutoButtonColor = false, Selectable = false, BackgroundColor3 = C.WHITE, BackgroundTransparency = 0.95, BorderSizePixel = 0, Position = UDim2.fromOffset(LOOK.left, (i - 1) * (l.h + l.gap)), Size = UDim2.fromOffset(l.w, l.h) })
		corner(r.gui)
		local edge = make("UIStroke", r.gui, { Color = C.WHITE, Transparency = 0.88, ApplyStrokeMode = Enum.ApplyStrokeMode.Border })
		local function thin()
			edge.Thickness = 1 / math.max(canvas.Fit.Scale, 0.01)
		end
		Ui.changed:Connect(thin)
		thin()
		local title = text(r.gui, "Name", l.name[3], 0, { text = word, css = l.name[1], space = l.name[2], weight = "Medium" })
		title.gui.AnchorPoint, title.gui.Position = Vector2.new(0, 0.5), UDim2.new(0, l.name[3], 0.5, -2)
		for _, side in { -1, 1 } do -- the two small angles
			local x = side < 0 and l.w - l.box or l.w - l.arrow[3]
			local a = make("Frame", r.gui, { Name = side < 0 and "Less" or "More", BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0, x, 0.5, 0), Size = UDim2.fromOffset(l.arrow[1], l.arrow[2]) })
			for _, s in { 1, -1 } do
				make("Frame", a, { BackgroundColor3 = C.W, BorderSizePixel = 0, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 0.5, -s * 5.2), Size = UDim2.fromOffset(17, 3.5), Rotation = side * s * 45 })
			end
		end
		local middle = l.w - (l.box + l.arrow[3]) / 2
		local shown, blocks
		if values then
			shown = text(r.gui, "Value", 0, 0, { text = " ", css = l.value[1], space = l.value[2], weight = "SemiBold", align = "center" })
			shown.gui.AnchorPoint, shown.gui.Position = Vector2.new(0.5, 0.5), UDim2.new(0, middle, 0.5, -2)
		else
			blocks = {}
			local w = (l.steps[1] - 9 * l.steps[3]) / 10
			for n = 1, 10 do
				blocks[n] = make("Frame", r.gui, { Name = "Step" .. n, BackgroundColor3 = C.W, BorderSizePixel = 0, AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, middle - l.steps[1] / 2 + (n - 1) * (w + l.steps[3]), 0.5, 0), Size = UDim2.fromOffset(w, l.steps[2]) })
			end
		end
		local function at()
			for n, v in values do
				if v[1] == Settings.get(name) then
					return n
				end
			end
			return 1
		end
		local function show()
			if values then
				local w = values[at()][2]
				if name == "graphics" and Settings.get(name) == "auto" and Late.has("Graphics", "level") then
					w = "AUTO (" .. (LEVEL[Late.get("Graphics").level()] or "MEDIUM") .. ")"
				end
				shown:set(w)
			else
				for n, b in blocks do
					b.BackgroundTransparency = n <= Settings.get(name) and 0 or 1 - l.steps[4]
				end
			end
		end
		function r.side(_, by)
			Ui.tick()
			if values then
				Settings.set(name, values[(at() - 1 + by) % #values + 1][1])
			else
				Settings.set(name, math.clamp(Settings.get(name) + by, e.from, 10))
			end
			show()
		end
		function r.press()
			r.side(r, 1)
		end
		function r.look(_, on)
			edge.Transparency, r.gui.BackgroundTransparency = on and 0.5 or 0.88, on and 0.91 or 0.95
		end
		r.gui.Activated:Connect(function(input) -- the left half is less, the right half more: no small targets
			if not busy then
				r.side(r, input.Position.X < r.gui.AbsolutePosition.X + r.gui.AbsoluteSize.X * (1 - (l.box + l.arrow[3]) / 2 / l.w) and -1 or 1)
			end
		end)
		r.show = show
		return r
	end
	local at = 1
	local function turnTo(n)
		at = n
		for i, sheet in sheets do
			sheet.gui.Visible = i == n
			tabs[i].word:color(i == n and C.W or C.GREY)
			tabs[i].line.Visible = i == n
		end
		p.list = { back, back = function()
			back:press()
		end }
		for _, t in tabs do
			table.insert(p.list, t)
		end
		for _, r in sheets[n].rows do
			table.insert(p.list, r)
			r.show()
		end
		if current == p then
			Ui.focus(p.list)
		end
	end
	local x = LOOK.left + LOOK.back.page + 48
	for i, tab in ROWS do
		local sheet = { gui = box(canvas, "Sheet" .. i, 0, l.y, 1280, 592, { Visible = false }), rows = {} }
		for n, e in tab[2] do
			sheet.rows[n] = row(sheet.gui, n, e)
		end
		sheets[i] = sheet
		local t = { enabled = true }
		t.gui = make("TextButton", canvas, { Name = "Tab" .. i, Text = "", AutoButtonColor = false, Selectable = false, BackgroundTransparency = 1, Position = UDim2.fromOffset(x, 40), Size = UDim2.fromOffset(100, LOOK.back.h) })
		t.word = text(t.gui, "Word", 0, 0, { text = tab[1], css = l.tab[1], space = l.tab[2], weight = "SemiBold" })
		t.word.gui.AnchorPoint, t.word.gui.Position = Vector2.new(0, 0.5), UDim2.new(0, 0, 0.5, -1)
		t.gui.Size = UDim2.fromOffset(t.word.width, LOOK.back.h)
		t.line = make("Frame", t.gui, { Name = "Line", BackgroundColor3 = C.RED, BorderSizePixel = 0, AnchorPoint = Vector2.new(0, 1), Position = UDim2.fromScale(0, 1), Size = UDim2.new(1, 0, 0, 3) })
		function t.press()
			if not busy and at ~= i then
				Ui.tick()
				turnTo(i)
			end
		end
		function t.look(_, on)
			t.word:color((on or at == i) and C.W or C.GREY)
		end
		function t.side(_, by)
			local to = tabs[at + by]
			if to then
				to.press()
			end
		end
		t.gui.Activated:Connect(t.press)
		tabs[i] = t
		x += t.word.width + l.tab[3]
	end
	turnTo(1)
	p.come = function(from)
		p.from = from
		p.solid = from ~= "pause"
		bg.Visible = p.solid
		turnTo(1)
	end
	tapped(back, function()
		if p.from == "pause" then
			go("Pause", true)
		else
			go("Main")
		end
	end)
end

-- ============================================================ pause
function build.Pause(p)
	ground(p.frame, LOOK.grounds.pause)
	local canvas = Ui.canvas(p.frame, "left")
	canvas.ZIndex = 2
	local l = LOOK.pause
	text(canvas, "Title", LOOK.left, l.title[3], { text = "PAUSED", css = l.title[1], space = l.title[2] })
	local goal = text(canvas, "Goal", LOOK.left + 2, l.goal[2], { text = " ", css = l.goal[1], weight = "Regular", color = C.LABEL })
	local y, list = l.y, {}
	local function add(name, word, red)
		local h = red and l.red or l.row
		local b = button(canvas, { name = name, x = LOOK.left, y = y, w = 380, h = h, word = word, red = red, arrow = red, css = red and 38 or 30 })
		y += h + l.gap
		table.insert(list, b)
		return b
	end
	local resume, settings = add("Resume", "RESUME", true), add("Settings", "SETTINGS")
	local again, over, quit = add("LastCheckpoint", "LAST CHECKPOINT"), add("StartOver", "START MISSION OVER"), add("Quit", "QUIT TO MENU")
	local g = l.log
	local head = text(canvas, "LogTitle", g[1], g[2], { text = "LAST MESSAGES", css = g[3], space = 4, weight = "SemiBold", color = C.GREY })
	local log = {}
	for i = 1, 5 do
		local line = g[2] + 46 + (i - 1) * g[5]
		log[i] = { text(canvas, "Who" .. i, g[1], line + 5, { text = " ", css = 20, space = 2, weight = "SemiBold", color = C.GREY, caps = true }), text(canvas, "Words" .. i, g[1] + g[6], line, { text = " ", css = g[4], weight = "Regular", color = C.W }) }
	end
	tapped(resume, function()
		Menus.pause(false)
	end)
	tapped(settings, function()
		Menus.settings("pause")
	end)
	local calm1 = sure(again, "LAST CHECKPOINT", function()
		local run = workspace:GetAttribute("Run")
		HudText.fade(1, 0.2)
		Menus.pause(false)
		tell("retry", run)
	end)
	local calm3 = sure(over, "START MISSION OVER", function()
		local run = workspace:GetAttribute("Run")
		HudText.fade(1, 0.2)
		Menus.pause(false)
		tell("startover", run)
	end)
	local calm2 = sure(quit, "QUIT TO MENU", function()
		HudText.fade(1, 0.2)
		Menus.pause(false)
		tell("quit")
	end)
	list.back = function()
		resume:press()
	end
	p.list = list
	p.come = function()
		calm1()
		calm2()
		calm3()
		local now = HudText.goal()
		goal:set(now and now ~= "" and now or " ")
		local said = HudText.log() or {}
		head.gui.Visible = #said > 0
		for i, e in log do
			local m = said[#said - math.min(#said, 5) + i]
			e[1]:set(m and m[1] or " ")
			e[2]:set(m and m[2] or " ")
			e[2]:color(m and m[1] == "YOU" and C.HELP or C.W)
		end
	end
end

-- ============================================================ the end of a mission
function build.Finish(p)
	local l = LOOK.finish
	make("Frame", p.frame, { Name = "Dark", BackgroundColor3 = C.BLACK, BackgroundTransparency = 1 - l.dark, BorderSizePixel = 0, Size = UDim2.fromScale(1, 1), ZIndex = 0 })
	make("Frame", p.frame, { Name = "Side", BackgroundColor3 = C.BLACK, BackgroundTransparency = 1 - l.dark, BorderSizePixel = 0, Size = UDim2.fromScale(l.side[1], 1), ZIndex = 1 })
	make("ImageLabel", p.frame, { Name = "SoftEnd", BackgroundTransparency = 1, Image = picture("GlassSide") or "", ImageColor3 = C.BLACK, ImageTransparency = 1 - l.dark, Position = UDim2.fromScale(l.side[1], 0), Size = UDim2.fromScale(l.side[2], 1), ScaleType = Enum.ScaleType.Tile, TileSize = UDim2.fromScale(1, 0.5), ZIndex = 1 })
	local canvas = Ui.canvas(p.frame, "left")
	canvas.ZIndex = 2
	local x = LOOK.left
	local number = text(canvas, "Number", x + 2, l.n[3], { text = " ", css = l.n[1], space = l.n[2], weight = "SemiBold", color = C.RED, caps = true })
	local name = text(canvas, "Title", x, l.title[3], { text = " ", css = l.title[1], space = l.title[2], caps = true, fit = 1080 })
	local line = box(canvas, "Line", x, l.line[2], l.line[1], 1.5, { BackgroundColor3 = C.WHITE, BackgroundTransparency = 0.7 })
	local tally = box(canvas, "Tally", x, l.tally[5], 1000, l.tally[2])
	local seen = text(canvas, "Seen", x, l.seen[3], { text = " ", css = l.seen[1], space = l.seen[2], caps = true })
	local facts = box(canvas, "Facts", x, l.fact[4], 900, 34)
	local cells = {}
	for i = 1, 3 do -- word grey, number bright
		cells[i] = { text(facts, "Word" .. i, 0, 0, { text = " ", css = l.fact[1], space = l.fact[2], weight = "SemiBold", color = C.GREY, caps = true }), text(facts, "Number" .. i, 0, 0, { text = " ", css = l.fact[1], space = l.fact[3], weight = "SemiBold", color = C.W, caps = true }) }
	end
	local nextOne = button(canvas, { name = "Next", x = x, y = l.y, w = 380, h = l.red, word = "NEXT", red = true, arrow = true, css = 44 })
	local again = button(canvas, { name = "Again", x = x, y = l.y + l.red + l.gap, w = 380, h = l.row, word = "AGAIN", css = 30 })
	p.list = { nextOne, again }
	tapped(nextOne, function()
		local to = p.info.after
		if to then
			local part = Chapter.get(to.id)
			busy = true
			Loader.begin({ title = part.title, line = part.line, day = part.day })
			task.wait(0.36)
			Menus.close()
			tell("next")
		else
			Menus.close()
			tell("quit")
		end
	end)
	tapped(again, function()
		local run = workspace:GetAttribute("Run")
		HudText.fade(1, 0.25)
		task.wait(0.25)
		Menus.close()
		tell("restart", run)
	end)
	p.come = function(o)
		p.info = o
		number:set(o.head or o.n and "MISSION " .. o.n or " ")
		name:set(o.title or " ")
		local people = o.people or {}
		local n, saw = #people, o.seen or 0
		seen:set(n == 0 and " " or saw == 0 and "NOBODY SAW YOU" or saw == n and "ALL " .. n .. " SAW YOU" or saw .. " OF " .. n .. " SAW YOU")
		tally:ClearAllChildren()
		local t, at = l.tally, 0
		for i, man in people do -- the way they count here: one stroke for a man, a gap after every five
			local s = box(tally, "Stroke", at, 0, t[1], t[2], { BackgroundColor3 = man.seen and C.RED or C.W })
			if man.alive then
				s.BackgroundTransparency = 1
				make("UIStroke", s, { Color = man.seen and C.RED or C.W, Thickness = 1.5, Transparency = 0.3, ApplyStrokeMode = Enum.ApplyStrokeMode.Border })
			end
			at += t[1] + t[3] + (i % 5 == 0 and t[4] or 0)
		end
		local before = o.before or {}
		local list = { { "TIME", clock(o.time or 0), before.time ~= nil and (o.time or 0) < before.time } } -- red = better than ever before
		if o.papers and o.papers[2] and o.papers[2] > 0 then
			table.insert(list, { "FOUND", string.format("%d OF %d", o.papers[1], o.papers[2]) })
		end
		if (o.falls or 0) > 0 then
			table.insert(list, { "FALLS", tostring(o.falls) })
		end
		local right = 0
		for i, e in cells do
			local f = list[i]
			e[1].gui.Visible, e[2].gui.Visible = f ~= nil, f ~= nil
			if f then
				e[1]:set(f[1])
				e[2]:set(f[2]):color(f[3] and C.RED or C.W)
				e[1].gui.Position, e[2].gui.Position = UDim2.fromOffset(right, 0), UDim2.fromOffset(right + e[1].width + l.fact[5], 0)
				right += e[1].width + l.fact[5] + e[2].width + l.fact[6]
			end
		end
		nextOne:word(o.after and "NEXT" or "MENU")
		local parts = { number.gui, name.gui, line, tally, seen.gui, facts, nextOne.gui, again.gui }
		for i, g in parts do -- one after the other, nothing counts up
			Ui.hide(g, 0)
			task.delay(0.1 + i * LOOK.after, function()
				if current == p and p.info == o then
					Ui.show(g, 0.2)
				end
			end)
		end
	end
end

-- ============================================================ the end of the chapter: the loading picture once more, its line stays empty
function build.Card(p)
	make("Frame", p.frame, { Name = "Ground", BackgroundColor3 = C.BLACK, BorderSizePixel = 0, Size = UDim2.fromScale(1, 1), ZIndex = 0 })
	local canvas = Ui.canvas(p.frame, "middle")
	canvas.ZIndex = 2
	local l = LOOK.card
	p.words = box(canvas, "Words", 0, 0, 1280, 720)
	local name = text(p.words, "Title", 640, 0, { text = "CHAPTER 2", css = l.css, space = l.space, align = "center" })
	name.gui.AnchorPoint, name.gui.Position = Vector2.new(0.5, 0.5), UDim2.fromOffset(640, l.y)
	box(p.words, "Line", 490, l.line, 300, 2, { BackgroundColor3 = C.WHITE, BackgroundTransparency = 0.88 })
	text(p.words, "Soon", 640, l.soon[3], { text = "GET ELENA BACK", css = l.soon[1], space = l.soon[2], weight = "Medium", color = C.GREY, align = "center" })
end

-- ============================================================ what the others call
function Menus.open()
	return current ~= nil or busy and kind ~= nil
end
function Menus.close()
	turn += 1
	busy = false
	if current then
		if current.leave then
			current.leave()
		end
		Ui.focus(false)
		Ui.hide(current.frame, LOOK.quick)
		current = nil
	end
	if gui then
		mouse.Visible, bg.Visible = false, false
	end
	give()
end
function Menus.main()
	open()
	take("main")
	Settings.ask()
	bg.Visible = true
	go("Main")
end
function Menus.start(own) -- the dark ground is there already. The first page waits for his book, so that PLAY does not turn into CONTINUE before his eyes
	open(own)
	take("main")
	mouse.Visible = true
	local stop, mine = os.clock() + LOOK.book, turn
	while (next(Settings.book()) == nil or Settings.book().ready == false) and os.clock() < stop do
		task.wait()
	end
	if turn == mine then
		go("Main")
	end
end
function Menus.select()
	open()
	take("main")
	bg.Visible = true
	go("Missions")
end
function Menus.settings(from)
	open()
	take(from == "pause" and "pause" or "main")
	go("Settings", from)
end
local since = 0 -- when the pause came
function Menus.pause(on)
	if on == false then
		if kind == "pause" then
			Menus.close()
		end
		return
	end
	if current or busy then
		return
	end
	open()
	if take("pause") then
		since = os.clock()
		go("Pause")
	end
end
UIS.InputBegan:Connect(function(input, typed) -- the key that opened it closes it, too
	local k = input.KeyCode
	if not typed and kind == "pause" and not busy and os.clock() - since > 0.3 and (k == Enum.KeyCode.P or k == Enum.KeyCode.Tab or k == Enum.KeyCode.ButtonSelect) then
		Menus.close()
	end
end)
function Menus.finish(o)
	open()
	take("end")
	go("Finish", o)
end
function Menus.card()
	open()
	local l = LOOK.card
	if not take("end") then
		return
	end
	local p = page("Card")
	Ui.hide(p.words, 0)
	go("Card")
	local mine, tap = turn, false
	local function nap(t, skip)
		local stop = os.clock() + t
		while turn == mine and os.clock() < stop and not (skip and tap) do
			task.wait()
		end
	end
	nap(l.dark)
	Ui.show(p.words, l.fade)
	nap(l.fade + l.tap)
	local link = UIS.InputBegan:Connect(function(input) -- only now: a thumb that still walks must not skip the end
		tap = tap or input.UserInputType ~= Enum.UserInputType.MouseMovement
	end)
	nap(l.stay, true)
	link:Disconnect()
	if turn == mine then
		Menus.close()
		task.wait(LOOK.quick)
	end
end

return Menus
