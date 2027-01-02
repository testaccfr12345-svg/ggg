-- THE HIT: every full screen that is no game (client, ReplicatedStorage.Menus): main menu, chapters, credits, settings, pause, YOU FELL, Chapter 2. The look = ui/paint/ui.html, approved by the owner page by page
--   Menus.start(gui)      once, by the script in StarterGui.MainMenu: the game begins with the main menu · Menus.main() back to it
--   Menus.pause(on)       over the running game · Menus.settings(from) from = "main" | "pause"
--   Menus.fell(again)     YOU FELL: TRY AGAIN calls again()
--   Menus.card()          end of the chapter. Yields until it is over
--   Menus.open() -> boolean      a menu lies over everything. MissionClient asks ten times a second: open = the world stands still
--   Menus.close()         whatever is open goes (the director starts something by himself)
-- The director is told: RS.Mission:FireServer("play", id, goOn) ("retry", Run) ("quit"). Products for SUPPORT: attributes Product25, Product100, Product500 of the gui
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

-- ============================================================ THE LOOK: the approved paint pages (ui/paint/ui.html). All numbers are points of that design, 896 x 414
local S, D = Enum.EasingStyle, Enum.EasingDirection
local W, H = 896, 414
local LOOK = { out = 0.16, into = 0.22, slab = { 70, 0.5 }, row = { 22, 0.3, 0.045 }, drift = { 1.07, 9 }, quick = 0.12, book = 3, card = { dark = 1.2, fade = 0.7, stay = 5, tap = 2 } }
local OUT, INTO = TweenInfo.new(LOOK.out, S.Linear), TweenInfo.new(LOOK.into, S.Quad, D.Out)
local ALL = { "camera", "look", "move", "act", "arms", "hud" }
local SEEN = { "look", "move", "act", "hud" } -- the pause: his hands and the picture stay
local INK, SHADOW = C.INK, Color3.fromRGB(11, 11, 11)
local WHY = { -- the pause: who or what it is about now, and why
	M1 = { "TITO", "He guarded the door the night Marco died.", "He has the key to the shop." }, H1 = { "ROSA", "She drives you to the docks.", "There Vargo keeps his guns." },
	M2 = { "HIS GUNS", "Vargo keeps his guns here.", "No guns, no war." }, H2 = { "ROSA", "She drives you to the laundry roof.", "His men watch your street." },
	M3 = { "HIS EYES", "His men stand on the roofs.", "They see everything you do." }, H3 = { "ROSA", "She drives you to the garage.", "Vargo parks his car there at midnight." },
	M4 = { "THE GARAGE", "Vargo parks his car here at midnight.", "Something is wrong." }, H4 = { "ELENA", "She knows where his money is.", "No money, no men." },
	M5 = { "HIS MONEY", "On Friday he pays his men.", "Not this Friday." }, H5 = { "ELENA", "Vargo is alone now.", "He still wears Marco's necklace." },
	M6 = { "VARGO", "He shot your brother.", "He wears Marco's necklace. Take it back." }, H6 = { "ELENA", "It is over.", "Take her away from here." },
}

-- ============================================================ small helpers
local Menus = {}
local function make(class, parent, props)
	local o = Instance.new(class)
	for k, v in props do
		o[k] = v
	end
	o.Parent = parent
	return o
end
local function text(parent, name, x, y, o)
	o.name = name
	local t = Ui.text(parent, o)
	local side = o.align == "center" and 0.5 or o.align == "right" and 1 or 0
	t.gui.AnchorPoint, t.gui.Position = Vector2.new(side, 0), UDim2.fromOffset(x, y)
	return t
end
local function shift(gui, dx, t, wait) -- comes from the side into its place, soft at the end
	local home = gui:GetAttribute("Home") or gui.Position
	gui:SetAttribute("Home", home)
	gui.Position = home + UDim2.fromOffset(dx, 0)
	TweenService:Create(gui, TweenInfo.new(t, S.Quint, D.Out, 0, false, wait or 0), { Position = home }):Play()
end
-- Phones with a notch, and Roblox's own round buttons at the top left (his phone, 30 Dec 2026: they lay on THE HIT). first = where the first word of the page stands in the design.
-- What stands at the edges keeps EDGE points away from the notch, and a page whose first word would lie under the buttons goes down as far as it must
local EDGE, UNDER = 6, 12
local function room(first, own) -- own = it hangs at the top of the screen, not in the middle of it
	local w, h = Ui.screen()
	local left, top, right = Ui.safe()
	local s = math.min(w / W, h / H)
	local y = (own and 0 or (h - H * s) / 2) + (first or H) * s
	return math.ceil(math.max(0, left + EDGE - 46 * s)), math.ceil(math.max(0, top + UNDER - y)), -math.ceil(math.max(0, right + EDGE - 44 * s))
end
local function canvas(p, side, z, first) -- a design of 896 x 414 at the left, in the middle or at the right of the screen
	local c = Ui.canvas(p.frame, side, W, H)
	c.ZIndex, c.Name = z or 3, "Canvas_" .. side
	local function fit()
		local l, down, r = room(first)
		local w, h = Ui.screen()
		local up = math.max(0, (h - H * math.min(w / W, h / H)) / 2) -- BACK stays at the top of a tablet, too
		c.Position = side == "left" and UDim2.new(0, l, 0.5, down) or side == "right" and UDim2.new(1, r, 0.5, -up) or UDim2.fromScale(0.5, 0.5)
	end
	Ui.changed:Connect(fit)
	fit()
	return c
end
local function photo(p, name, from) -- a black and white picture that fills the screen from there on, and never quite stands still
	local clip = make("Frame", p.frame, { Name = "Photo", BackgroundTransparency = 1, ClipsDescendants = true, Size = UDim2.fromScale(1, 1), ZIndex = 1 })
	local o = Ui.paint(clip, name, 0, 0, 0, 0, { AnchorPoint = Vector2.new(0.5, 0.5), ScaleType = Enum.ScaleType.Crop })
	local function fit()
		local w, h = Ui.screen()
		local x = (from or 0) * h / H
		clip.Position, clip.Size = UDim2.fromOffset(x, 0), UDim2.fromOffset(w - x, h)
		o.Position, o.Size = UDim2.fromScale(0.5, 0.5), UDim2.fromScale(1, 1)
	end
	Ui.changed:Connect(fit)
	fit()
	local zoom = make("UIScale", o, { Name = "Drift" })
	function p.drift()
		zoom.Scale = LOOK.drift[1]
		TweenService:Create(zoom, TweenInfo.new(LOOK.drift[2], S.Sine, D.Out), { Scale = 1 }):Play()
	end
	return o
end
local TITLE = 36 -- THE HIT is painted on SlabGold, its first line begins here
local function slab(p, name, w) -- torn paper from the left edge, w wide in the design. As high as the screen, however high that is
	local o, head
	if name == "SlabGold" then -- the same picture in four pieces: the empty paper over and under THE HIT grows, THE HIT itself never. Plain pieces: real Roblox draws Slice together with ImageRect wrong (his phone, version 10)
		o = make("Frame", p.frame, { Name = "SlabGold", BackgroundTransparency = 1, ZIndex = 2 })
		head = {}
		for i, y in { 0, 80, 440, 640 } do
			head[i] = Ui.paint(o, name, 0, 0, 0, 0, { Name = "Piece" .. i, ImageRectOffset = Vector2.new(0, y), ImageRectSize = Vector2.new(860, ({ 80, 360, 200, 260 })[i]) })
		end
	else
		o = Ui.paint(p.frame, name, 0, 0, 0, 0, { ZIndex = 2 })
	end
	local function fit()
		local sw, sh = Ui.screen()
		local s = math.min(sw / W, sh / H)
		o.Position, o.Size = UDim2.fromOffset(-30 * s, -14 * s), UDim2.fromOffset(w * s, sh + 60 * s)
		if head then -- THE HIT stands on it: never pressed out of shape
			local l, down = room(TITLE, true)
			local k = w * s / 860 -- points for one pixel of the picture
			o.Position = UDim2.fromOffset(l - 30 * s, -14 * s)
			local more = math.max(0, sh + 14 * s - 900 * k - down) -- a tablet is higher than the picture
			local y = 0
			for i, h in { 80 * k + down, 360 * k, 200 * k + more, 260 * k } do
				local to = math.round(y + h)
				head[i].Position, head[i].Size = UDim2.fromOffset(0, math.round(y)), UDim2.fromOffset(w * s, to - math.round(y))
				y += h
			end
		end
		o:SetAttribute("Home", nil)
	end
	Ui.changed:Connect(fit)
	fit()
	p.slab = o
	return o
end
local function title(parent, words, x, y, css, tilt) -- white paint, worn off in places
	local t = text(parent, "Title", x, y, { text = words, css = css })
	t.gui.Rotation = tilt or -1.5
	Ui.worn(t.gui, SHADOW, t.width + 8, t.height, 180, 240)
	return t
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
		if name then
			Ui.sound("page")
		end
		task.wait(LOOK.out)
	end
	if turn ~= mine then
		return false
	end
	current = name and page(name) or nil
	mouse.Visible = current ~= nil
	bg.Visible = current ~= nil and current.solid == true
	if current then
		local p = current
		if p.come then
			p.come(...)
		end
		Ui.show(p.frame, INTO)
		if p.slab then
			shift(p.slab, -LOOK.slab[1], LOOK.slab[2])
		end
		if p.drift then
			p.drift()
		end
		for i, m in p.moves or {} do -- one line after the other
			local o = typeof(m) == "Instance" and m or m.gui
			shift(o, -LOOK.row[1], LOOK.row[2], 0.06 + i * LOOK.row[3])
			Ui.hide(o, 0)
			Ui.show(o, TweenInfo.new(0.18, S.Quad, D.Out, 0, false, 0.06 + i * LOOK.row[3]))
		end
		for _, b in p.list do -- the word that has the paint gets it now, before his eyes
			if type(b) == "table" and b.brush and b.o.red then
				b:brush(false)
				b.back.Visible, b.painted = false, false
				task.delay(0.24, function()
					if current == p then
						b:look(true)
					end
				end)
			end
		end
		Ui.focus(p.list)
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
local function button(parent, x, y, word, css, o) -- a word one can press. The finger has more room than the letters
	o = o or {}
	o.name, o.word, o.css = o.name or word, word, css
	o.w, o.h = o.w or 260, o.h or 37
	o.x, o.y = x, y
	return Ui.flat(parent, o)
end
local function back(parent, fn, y) -- BACK, always at the top right
	Ui.paint(parent, "LongDark", W - 128, (y or 30) - 11, 118, 46, { ZIndex = 0 }) -- white on a white wall cannot be read
	local b = button(parent, W - 44 - 120, (y or 30) - 9, "BACK", 22, { w = 120, h = 44, right = true, plain = true, color = C.W, name = "Back" })
	tapped(b, fn)
	return b
end

-- ============================================================ one window for every question: the question, one small line, answers that look the same
local ask -- { root, .. } made once per question
local function question(words, small, answers, after) -- answers = { { word, fn }, .. }, a tap beside it or BACK = nothing happens
	if ask then
		return
	end
	open()
	local x = {}
	ask = x
	x.root = make("Frame", gui, { Name = "Question", BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), Visible = false, ZIndex = 20 })
	local dim = make("TextButton", x.root, { Name = "Dim", Text = "", AutoButtonColor = false, Selectable = false, BackgroundColor3 = C.BLACK, BackgroundTransparency = 0.27, BorderSizePixel = 0, Size = UDim2.fromScale(1, 1) })
	local m = Ui.canvas(x.root, "middle", W, H)
	m.ZIndex = 2
	local one = Ui.paint(m, "LongDark", 88, 74, 720, 262, { ZIndex = 1 })
	local two = Ui.paint(m, "LongDark", 108, 84, 680, 242, { ZIndex = 1, Rotation = 180 })
	local q = text(m, "Words", 448, 122, { text = words, css = 44, align = "center", fit = 600 })
	local l = text(m, "Small", 448, 176, { text = small or " ", css = 17, family = "Merriweather", weight = "Regular", color = C.LABEL, align = "center" })
	q.gui.ZIndex, l.gui.ZIndex = 3, 3
	local before = current and current.list
	local list = {}
	local function shut(fn)
		if ask ~= x then
			return
		end
		ask = nil
		Ui.focus(false)
		Ui.sound("close")
		Ui.sweep(one, 0.16, true)
		Ui.sweep(two, 0.16, true)
		Ui.hide(x.root, 0.17, function()
			x.root:Destroy()
		end)
		if fn then
			fn()
		elseif current then
			Ui.focus(before or current.list)
		end
	end
	x.shut = shut
	local n, wide = #answers, 0
	local made = {}
	for i, a in answers do
		local b = button(m, 0, 226, a[1], 27, { w = 60, h = 46, center = true, name = "Answer" .. i, out = 30 })
		b.o.w = math.max(110, b.label.width + 44)
		b.gui.Size = UDim2.fromOffset(b.o.w, 46)
		b:layout()
		b.gui.ZIndex = 3
		wide += b.o.w + (i > 1 and 34 or 0)
		made[i] = b
		b.tapped:Connect(function()
			shut(a[2])
		end)
	end
	local at = 448 - wide / 2
	for i, b in made do
		b.gui.Position = UDim2.fromOffset(at, 226)
		at += b.o.w + 34
		list[i] = b
	end
	list.back = function()
		Ui.tick()
		shut()
	end
	dim.Activated:Connect(list.back)
	Ui.sound("open")
	Ui.show(x.root, 0.14)
	Ui.sweep(one, 0.3)
	Ui.sweep(two, 0.34, false, 0.04)
	for i, b in made do -- all of them on yellow paint: no answer is the better one
		b.look = function() end
		task.delay(0.14 + i * 0.06, function()
			if ask == x then
				b:brush(true)
			end
		end)
	end
	Ui.focus(list)
	return x
end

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
local function continue() -- the mission he had reached, from its beginning
	local book = Settings.book()
	start(book.part or Chapter.order[1], true)
end
local function begun(book) -- has he played at all
	return book.part ~= nil and (book.point ~= nil or next(book.done or {}) ~= nil)
end

-- ============================================================ main menu
function build.Main(p)
	p.solid = true
	photo(p, "PicGang", 112)
	slab(p, "SlabGold", 430)
	local c = canvas(p, "left", nil, TITLE)
	local group = {}
	local function row(y, word, o)
		o = o or {}
		o.group, o.dark, o.color, o.out = group, true, INK, 38
		return button(c, 46, y, word, 28, o)
	end
	local play, settings, credits = row(232, "PLAY", { red = true }), row(269, "SETTINGS"), row(306, "CREDITS")
	p.list, p.moves = { play, settings, credits }, { play, settings, credits }
	tapped(play, function()
		go("Chapters")
	end)
	tapped(settings, function()
		Menus.settings("main")
	end)
	tapped(credits, function()
		go("Credits")
	end)
end

-- ============================================================ chapters
function build.Chapters(p)
	p.solid = true
	local c = canvas(p, "left", nil, 22)
	title(c, "CHAPTERS", 50, 20, 38, 0)
	local one = make("TextButton", c, { Name = "Payback", Text = "", AutoButtonColor = false, Selectable = false, BackgroundTransparency = 1, Position = UDim2.fromOffset(34, 76), Size = UDim2.fromOffset(548, 262) })
	local grow = make("UIScale", one, { Name = "Push" })
	Ui.paint(one, "PicTorn", 0, 0, 548, 232, { Rotation = -0.7 })
	local brush = Ui.paint(one, "LongGold", -28, 186, 330, 76, { Rotation = -1.5, ZIndex = 2 })
	local name = text(one, "Name", 28, 200, { text = "1. " .. string.upper(Chapter.title), css = 40, color = INK })
	name.gui.ZIndex, name.gui.Rotation = 3, -1.5
	local small = text(c, "Small", 62, 346, { text = "They killed your brother.", css = 15, family = "Merriweather", weight = "Regular", color = C.LABEL })
	local two = make("Frame", c, { Name = "Soon", BackgroundTransparency = 1, Position = UDim2.fromOffset(608, 84), Size = UDim2.fromOffset(262, 240) })
	Ui.paint(two, "PicVargo", 0, 0, 262, 208, { Rotation = 1.3, ImageColor3 = Color3.fromRGB(66, 66, 66) })
	text(two, "Name", 32, 192, { text = "2. SOON", css = 32, color = Color3.fromRGB(119, 113, 106) }).gui.ZIndex = 3
	local card = { gui = one, enabled = true, o = { red = true } }
	function card.look(_, on)
		TweenService:Create(grow, TweenInfo.new(0.15, S.Quad, D.Out), { Scale = on and 1.012 or 1 }):Play()
	end
	local tapping = false
	function card.press()
		if busy or tapping then
			return
		end
		tapping = true
		Ui.tick()
		grow.Scale = 0.975
		TweenService:Create(grow, TweenInfo.new(0.24, S.Back, D.Out), { Scale = 1 }):Play()
		task.wait(0.15)
		tapping = false
		local book = Settings.book()
		local last = Chapter.order[#Chapter.order]
		if begun(book) and not (book.part == last and (book.done or {})[last]) then
			question("PLAY CHAPTER 1", "You have a saved game.", { { "CONTINUE", continue }, { "START OVER", function()
				start(Chapter.order[1], false, true)
			end } })
		else
			start(Chapter.order[1], false, true)
		end
	end
	one.Activated:Connect(card.press)
	local out = back(canvas(p, "right", 4), function()
		go("Main")
	end)
	p.list = { card, out, back = function()
		out:press()
	end }
	p.moves = { one, small, two }
	p.come = function()
		Settings.ask()
		Ui.sweep(brush, 0.4, false, 0.25)
	end
end

-- ============================================================ credits and support
function build.Credits(p)
	p.solid = true
	photo(p, "PicGang", 150)
	slab(p, "SlabDark", 500)
	local c = canvas(p, "left")
	local by = text(c, "MadeBy", 50, 112, { text = "Made by", css = 17, family = "Merriweather", weight = "Regular", color = Color3.fromRGB(184, 177, 164) })
	local name = title(c, "CROWCRUMB", 48, 136, 52, -1.2)
	local thanks = text(c, "Thanks", 50, 205, { text = "Thanks for playing.", css = 17, family = "Merriweather", weight = "Regular", color = Color3.fromRGB(184, 177, 164) })
	local support = button(c, 50, 268, "SUPPORT", 29, { red = true, h = 44 })
	local out = back(canvas(p, "right", 4), function()
		go("Main")
	end)
	tapped(support, function()
		local list = {}
		for i, robux in { 25, 100, 500 } do
			list[i] = { "R$ " .. robux, function()
				local id = gui:GetAttribute("Product" .. robux) or 0
				if id > 0 then
					MarketplaceService:PromptProductPurchase(player, id)
				end
			end }
		end
		question("SUPPORT", "Pick what you want to give. Thank you!", list)
	end)
	p.list = { support, out, back = function()
		out:press()
	end }
	p.moves = { by, name, thanks, support }
end

-- ============================================================ settings
local ROWS = { { "look", "LOOK SPEED", 1 }, { "sound", "SOUND", 0 }, { "voices", "VOICES", 0 }, { "shake", "CAMERA SHAKE", 0 }, { "subs", "SUBTITLES", off = "off", on = "normal" }, { "aim", "AIM HELP", off = false, on = true } }
function build.Settings(p)
	photo(p, "PicShop", 250)
	slab(p, "SlabDark", 640)
	local c = canvas(p, "left", nil, 24)
	p.list, p.moves = {}, {}
	table.insert(p.moves, title(c, "SETTINGS", 48, 20, 50))
	for i, e in ROWS do
		local key, y = e[1], 94 + (i - 1) * 44
		local r = { enabled = true }
		r.gui = make("TextButton", c, { Name = key, Text = "", AutoButtonColor = false, Selectable = false, BackgroundTransparency = 1, Position = UDim2.fromOffset(50, y), Size = UDim2.fromOffset(480, 44) })
		local word = text(r.gui, "Name", 0, 6, { text = e[2], css = 25 })
		local show
		if e[3] then -- a painted bar: a finger pulls it
			local line = Ui.line(r.gui, { w = 206, h = 7 })
			line.gui.AnchorPoint, line.gui.Position = Vector2.new(0, 0.5), UDim2.fromOffset(260, 22)
			function show(quick)
				line:to(Settings.get(key) / 10, quick and 0.08 or nil)
			end
			local function set(n)
				n = math.clamp(math.floor(n + 0.5), e[3], 10)
				if n ~= Settings.get(key) then
					Settings.set(key, n)
					Ui.tick(0.5)
					show(true)
				end
			end
			function r.side(_, by)
				set(Settings.get(key) + by)
			end
			local finger
			local function pull(input)
				local at, size = line.gui.AbsolutePosition.X, line.gui.AbsoluteSize.X
				set((input.Position.X - at) / size * 10)
			end
			r.gui.InputBegan:Connect(function(input)
				local t = input.UserInputType
				if (t == Enum.UserInputType.Touch or t == Enum.UserInputType.MouseButton1) and not busy and input.Position.X > line.gui.AbsolutePosition.X - 20 then
					finger = input
					pull(input)
				end
			end)
			UIS.InputChanged:Connect(function(input)
				if finger and (input == finger or finger.UserInputType == Enum.UserInputType.MouseButton1 and input.UserInputType == Enum.UserInputType.MouseMovement) then
					pull(input)
				end
			end)
			UIS.InputEnded:Connect(function(input)
				if input == finger or finger and input.UserInputType == finger.UserInputType then
					finger = nil
				end
			end)
		else -- ON has the paint, OFF is grey
			local value = Ui.flat(r.gui, { name = "Value", x = 256, y = 0, w = 110, h = 44, word = "ON", css = 25, out = 26, plain = true })
			local was
			function show()
				local on = Settings.get(key) ~= e.off
				if on ~= was then
					was = on
					value:word(on and "ON" or "OFF")
					value.o.color = on and C.W or C.GREY
					value.painted = nil
					value:brush(on)
				end
			end
			function r.side()
				Settings.set(key, Settings.get(key) == e.off and e.on or e.off)
				show()
			end
			r.press = function()
				Ui.tick()
				value.push.Scale = 0.9
				TweenService:Create(value.push, TweenInfo.new(0.22, S.Back, D.Out), { Scale = 1 }):Play()
				r.side()
			end
			value.gui.Active, value.gui.Interactable = false, false
			r.gui.Activated:Connect(function()
				if not busy then
					r.press()
				end
			end)
		end
		function r.look(_, on)
			word:color(on and C.GOLD or C.W)
		end
		r.show = show
		table.insert(p.list, r)
		table.insert(p.moves, r.gui)
	end
	local out = back(canvas(p, "right", 4), function()
		if p.from == "pause" then
			go("Pause", true)
		else
			go("Main")
		end
	end)
	table.insert(p.list, out)
	p.list.back = function()
		out:press()
	end
	p.come = function(from)
		p.from, p.solid = from, true
		bg.Visible = true
		for _, r in p.list do
			if type(r) == "table" and r.show then
				r.show()
			end
		end
	end
end

-- ============================================================ pause
function build.Pause(p)
	p.solid = true
	photo(p, "PicGun", 0)
	slab(p, "SlabDark", 410)
	local c = canvas(p, "left", nil, 32)
	local head = title(c, "PAUSED", 48, 26, 58)
	local group = {}
	local resume = button(c, 50, 120, "RESUME", 29, { red = true, group = group, h = 46 })
	local settings, quit = button(c, 50, 166, "SETTINGS", 29, { group = group, h = 46 }), button(c, 50, 212, "QUIT", 29, { group = group, h = 46 })
	local m = canvas(p, "middle", 3)
	local who = text(m, "Who", 440, 132, { text = " ", css = 44, shadow = true })
	local small = { family = "Merriweather", weight = "Regular", css = 17, text = " ", shadow = true }
	local a, b = text(m, "Why1", 440, 190, table.clone(small)), text(m, "Why2", 440, 218, table.clone(small))
	tapped(resume, function()
		Menus.pause(false)
	end)
	tapped(settings, function()
		Menus.settings("pause")
	end)
	tapped(quit, function()
		question("QUIT TO THE MENU?", "This mission starts again next time.", { { "YES", function()
			HudText.fade(1, 0.2)
			Menus.pause(false)
			tell("quit")
		end }, { "NO" } })
	end)
	p.list = { resume, settings, quit, back = function()
		resume:press()
	end }
	p.moves = { head, resume, settings, quit, who, a, b }
	p.come = function()
		local why = WHY[workspace:GetAttribute("Mission") or ""] or { HudText.goal() or " ", " ", " " }
		who:set(why[1])
		a:set(why[2])
		b:set(why[3] or " ")
	end
end

-- ============================================================ he fell: TRY AGAIN from the last checkpoint, or QUIT
function build.Fell(p)
	p.solid = true
	photo(p, "PicGun", 0)
	make("Frame", p.frame, { Name = "Dark", BackgroundColor3 = C.BLACK, BackgroundTransparency = 0.35, BorderSizePixel = 0, Size = UDim2.fromScale(1, 1), ZIndex = 2 })
	local c = canvas(p, "middle")
	local head = text(c, "Title", 448, 92, { text = "YOU FELL", css = 92, align = "center" })
	Ui.worn(head.gui, SHADOW, head.width + 10, head.height, 90, 300)
	local group = {}
	local again = button(c, 328, 230, "TRY AGAIN", 31, { red = true, group = group, center = true, w = 240, h = 52, out = 46 })
	local quit = button(c, 368, 290, "QUIT", 24, { group = group, center = true, w = 160, h = 44, color = C.GREY })
	tapped(again, function()
		local fn = p.again
		Menus.close()
		if fn then
			fn()
		end
	end)
	tapped(quit, function()
		HudText.fade(1, 0.2)
		Menus.close()
		tell("quit")
	end)
	p.list = { again, quit }
	p.come = function(fn)
		p.again = fn
	end
end

-- ============================================================ the end of the chapter
function build.Card(p)
	make("Frame", p.frame, { Name = "Ground", BackgroundColor3 = C.BLACK, BorderSizePixel = 0, Size = UDim2.fromScale(1, 1), ZIndex = 0 })
	local c = canvas(p, "middle")
	p.words = make("Frame", c, { Name = "Words", BackgroundTransparency = 1, Size = UDim2.fromOffset(W, H) })
	local name = text(p.words, "Title", 448, 138, { text = "CHAPTER 2", css = 76, align = "center" })
	Ui.worn(name.gui, C.BLACK, name.width + 8, name.height, 180, 240)
	p.line = Ui.paint(p.words, "Line", 338, 226, 220, 21, {})
	text(p.words, "Soon", 448, 256, { text = "Get Elena back.", css = 19, family = "Merriweather", weight = "Regular", color = C.LABEL, align = "center" })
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
	if ask then
		ask.root:Destroy()
		ask = nil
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
function Menus.settings(from)
	open()
	take(from == "pause" and "pause" or "main")
	go("Settings", from)
end
local since = 0 -- when the pause came
function Menus.pause(on)
	if on == false then
		if kind == "pause" then
			Ui.sound("close")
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
		Ui.sound("open")
		go("Pause")
	end
end
UIS.InputBegan:Connect(function(input, typed) -- the key that opened it closes it, too
	local k = input.KeyCode
	if not typed and kind == "pause" and not busy and not ask and os.clock() - since > 0.3 and (k == Enum.KeyCode.P or k == Enum.KeyCode.Tab or k == Enum.KeyCode.ButtonSelect) then
		Menus.close()
	end
end)
function Menus.fell(again) -- again() = he presses TRY AGAIN
	open()
	if take("end") then
		go("Fell", again)
	end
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
	Ui.sweep(p.line, 0.7, false, l.fade * 0.6)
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
