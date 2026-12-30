-- THE HIT: every text, icon, strip, line and button of the game is made here (client). Nobody else types a font, a size or a colour.
-- px = pixels of the design: points on an iPhone 11 in the HUD (other screens: x Ui.k()), pixels of the 1280 x 720 canvas in the menus. Ui knows by the parent
-- which of the two it is, so the parent has to hang in its gui already. Everything made here finds its size again by itself; what YOU place: again on Ui.changed.
--
-- SCREEN
-- Ui.k() -> number: size of the HUD on this screen, 1 on an iPhone 11. Ui.px(n) -> whole points for n px
-- Ui.changed:Connect(fn): screen or input device is another one now
-- Ui.screen() -> width, height of the whole screen in points
-- Ui.safe() -> left, top, right, bottom: points that are taken at the edges of the whole screen (notch, Roblox bar, home line)
-- Ui.device() -> "touch" | "keys" | "pad" (last input wins). Ui.touch() -> boolean
-- Ui.gui(name, order, insets) -> ScreenGui, made once, stays over respawns. insets = "safe" (without the notch) | "full" (whole screen) | "top" (free part of Roblox's bar)
--    orders: crosshair 1, film bars 2, HurtFlash 3, Use 4, buttons 5, words 6, SKIP 7, black 8, main menu 10, menus 12
-- Ui.canvas(gui, side) -> Frame 1280 x 720 with the scale "Fit". side = "left" (default) | "middle" | "right"
--
-- WORDS
-- Ui.text(parent, { text, css = px, weight = "Bold" | "SemiBold" | "Medium" | "Regular", color, caps, space = px between letters, line = px from line to line,
--    wrap = px at most wide, even = true: all lines about as long, no word alone in the last one (centred words always do that), lines = at most so many (then it gets smaller), fit = px one line may be wide (then it gets smaller), align = "left" | "center" | "right",
--    family = "Merriweather" (what people say, only Regular; nothing said: Oswald), shadow = true, rich = true (*words* between stars are red), sized = function(text): width or height are new (other words, other screen, letters loaded), name })
--    most = letters in a line -> text: .gui (Frame, put AnchorPoint and Position on it), .width, .height (points), :set(text), :color(c), :size(css), :wrap(px), .rows, .real = css it has now (smaller when it did not fit)
-- Ui.width(text, css, weight, space, family) -> px, known at once, also before the font is loaded. Ui.base(css, line, family) -> px from the top of a line of words down to where the letters stand. Ui.upper(text): capitals, also of á é ñ
-- Ui.font(weight) -> Font
--
-- THINGS
-- Ui.ready(seconds) -> boolean: yields until the small pictures (buttons, brush, menu) are here. They are asked for first of all, see Fetch
-- Ui.icon(parent, name, px, color) -> ImageLabel. Ui.image(name, quiet) -> "rbxassetid://.." ("Run" = the asset Icon_Run or Ui_Run), "" if nobody has it (and a warning, unless quiet)
-- Ui.strip(parent, kind) -> { gui, :fit(width, height), :fade(on, seconds), :fresh(), :side("left" | "right" | nil, hot), :light(part, seconds) }: the dark behind words
--    "say" = what people say: a black strip with torn ends, like one stroke of a wide brush. :fresh() = the next line gets another stroke. side = he stands there and you do not see him: a small triangle, red if hot (a shout)
--    "glass" (line above) | "goal" "answer" (line below) | "note" (small, line below: a word at a thing) = NIGHT GLASS: its two ends fade out softly, one light hairline. light = how bright it is, 1 = as normal, up to 3 (chosen)
--    gui = the place of the words (width x height points), the dark runs out of it on all sides. Put the words INTO gui, then they fade together
-- Ui.line(parent, { w, h, color, back, tick }) -> { gui, :to(part 0..1, seconds) }: thin line that fills (loading, holding a key, ammo, life of a boss)
-- Ui.round(parent, { right, bottom, size, icon, word, red, name }) -> button of the HUD: .gui, .down, .up (signals), :show(on), :on(boolean) (outline stays bright),
--    :word(text), :icon(name), :release() (lets go of the finger), .held (InputObject of the finger or nil). right, bottom = to the MIDDLE of the button, left / top work too
-- Ui.flat(parent, { x, y, w, h, word, red, css, center, arrow, back }) -> button of a menu: .gui, .tapped (signal), :word(text), :enable(on), :press(), :look(on) (chosen by pad or keys)
-- Ui.focus({ button, button .. , back = function }) = order for pad and keys, from top to bottom, false = off. A row that is no button: { gui, press, look, side = function(self, -1 | 1) }
-- Ui.choose(entry): the ring of the running list goes to this one (cards that stand side by side)
-- Ui.show(object, seconds, strength), Ui.hide(object, seconds, after): soft fade of a whole tree, nothing slides, nothing pops. strength 0..1 = how much of it (1). seconds may be a TweenInfo.
--    after() is called when it is gone, not if somebody showed it again meanwhile. A faded thing inside of a faded thing is right
-- Ui.tick(): the click of the menu
local Ui = {}

local ContentProvider = game:GetService("ContentProvider")
local GuiService = game:GetService("GuiService")
local Lighting = game:GetService("Lighting")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local SoundService = game:GetService("SoundService")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local Fetch = require(script.Parent:WaitForChild("Fetch"))
local UiFont = require(script.Parent:WaitForChild("UiFont"))
local rgb = Color3.fromRGB

-- ============================================================ THE LOOK: all numbers of the design, only here
Ui.C = {
	W = rgb(236, 230, 216), -- titles, words on dark, white paint
	GOLD = rgb(224, 166, 42), -- the yellow paint: chosen, important
	INK = rgb(15, 12, 8), -- words on yellow paint
	RED = rgb(214, 48, 38), -- only danger
	WHITE = Color3.new(1, 1, 1), -- on red, icons, outlines
	GREY = rgb(163, 157, 146), -- small and quiet things
	BG = rgb(14, 14, 15), -- ground of the menus
	SAY = rgb(243, 241, 237), -- sentences
	WHO = rgb(217, 138, 111), -- who speaks
	FROM = rgb(201, 196, 188), -- who writes
	LABEL = rgb(222, 216, 202), -- second line of a prompt
	HELP = rgb(169, 164, 156), -- help lines
	LOCK = rgb(74, 72, 70), -- not open yet
	PANEL = rgb(22, 22, 23), -- cards
	FILL = rgb(28, 32, 28), -- round buttons
	BLACK = Color3.new(0, 0, 0),
}
local C = Ui.C
local LOOK = {
	scale = { base = 414, power = 0.7, least = 0.9, phone = 1.35, big = 2.4 }, -- k = (height / base) ^ power
	home = 21, -- the line at the lower edge of phones without a button
	bar = 58, -- Roblox's bar if it does not say how high it is
	low = 355, -- lower areas make the round buttons smaller
	fonts = { -- line: TextSize of Roblox = height of the line, CSS = size of the letters. base: where the letters stand, from the middle of the line
		Londrina = { file = "rbxassetid://113086061264643", line = 1.183, base = 0.3535 }, -- everything but talking. Heavy and Regular
		Oswald = { file = "rbxasset://fonts/families/Oswald.json", line = 1.482, base = 0.452 },
		Merriweather = { file = "rbxasset://fonts/families/Merriweather.json", line = 1.257, base = 0.3555, dot = 1 }, -- dot: so many pixels bigger than TextSize says, on every screen (measured in the engine)
	},
	caps = 0.0075, -- capitals stand so much (of css) under the middle of their line: buttons lift them
	shadow = { blur = 3, down = 1, clear = 0.45 },
	show = { 0.20, Enum.EasingStyle.Sine, Enum.EasingDirection.Out },
	hide = { 0.15, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut },
	strip = { -- out = how far the paint goes over the words, over = how much higher than they it is
		talk = { out = 26, over = 1.92, side = true, three = { 1024, 272, 130 } }, -- what people say (user, 2026-12-30): a flat black strip, short bristles at both ends. three = its picture, wide, high, and how much of it each end is
		say = { out = 40, over = 1.85, side = true }, glass = { out = 46, over = 1.7 }, goal = { out = 40, over = 1.8 }, answer = { out = 40, over = 1.72 }, note = { out = 28, over = 1.6 }, gold = { out = 40, over = 1.72, gold = true },
	},
	round = {
		size = 1.04, icon = 0.42, danger = rgb(226, 62, 48), press = 0.88,
		alone = 0.27, -- word without a picture, part of the button
		on = { 0.05, Enum.EasingStyle.Sine, Enum.EasingDirection.Out },
		off = { 0.2, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut },
		show = 0.14,
	},
	flat = { out = 34, over = 1.78, wait = 0.13, off = 0.35, sweep = 0.24, away = 0.12 },
	tick = { "rbxassetid://75625082576648", 0.13 },
}
-- icons: the drawn part of the 512 px picture {x, y, wide, high} and its size on a round button
local ICONS = {
	Run = { { 75, 38, 369, 442 }, 0.42 },
	Crouch = { { 132, 49, 252, 422 }, 0.42 },
	Jump = { { 81, 92, 350, 350 }, 0.36 },
	Reload = { { 40, 40, 432, 432 }, 0.38 },
	Fire = { { 173, 32, 166, 444 }, 0.42 },
	Fist = { { 86, 106, 340, 332 }, 0.46 },
	Knife = { { 65, 56, 372, 429 }, 0.46 },
	Block = { { 78, 42, 356, 436 }, 0.46 },
	Hand = { { 94, 69, 301, 391 }, 0.46 },
	Pistol = { { 60, 144, 394, 284 }, 0.46 },
	Arrow = { { 102, 36, 308, 440 }, 0.4 },
	Mark = { { 22, 61, 468, 380 }, 0.4 },
}

-- ============================================================ small helpers
local function round(n)
	return math.floor(n + 0.5)
end
local function make(class, parent, props)
	local o = Instance.new(class)
	for k, v in props do
		o[k] = v
	end
	o.Parent = parent
	return o
end
local function signal() -- something to fire, something to connect
	local b = Instance.new("BindableEvent")
	return b, b.Event
end
local function info(t, seconds)
	return TweenInfo.new(seconds or t[1], t[2], t[3])
end
local function step(list, size) -- { { from, value }, .. } biggest first
	for _, e in list do
		if size >= e[1] then
			return e[2]
		end
	end
	return list[#list][2]
end

-- ============================================================ the screen
local player = Players.LocalPlayer
local pg = player:WaitForChild("PlayerGui")
local INSETS = { safe = Enum.ScreenInsets.DeviceSafeInsets, full = Enum.ScreenInsets.None, top = Enum.ScreenInsets.TopbarSafeInsets }

local guis = {}
function Ui.gui(name, order, insets)
	local g = guis[name]
	if g and g.Parent then
		return g
	end
	g = Instance.new("ScreenGui")
	g.Name = name
	g.DisplayOrder = order or 0
	g.ResetOnSpawn = false
	g.AutoLocalize = false
	g.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	g.ScreenInsets = INSETS[insets or "safe"] or error("Ui.gui: insets " .. tostring(insets), 2)
	g.ClipToDeviceSafeArea = false -- the dark behind words may run on under the notch
	g.Parent = pg
	guis[name] = g
	return g
end
local whole, clear = Ui.gui("UiWhole", -20, "full"), Ui.gui("UiSafe", -20, "safe") -- two empty ones, they know how big the screen is

local width, height, k = 896, 414, 1
local left, top, right, bottom = 0, LOOK.bar, 0, 0
local function phone()
	return UserInputService.TouchEnabled and not UserInputService.MouseEnabled
end
local function measure()
	local size, at = whole.AbsoluteSize, whole.AbsolutePosition
	local s, p = clear.AbsoluteSize, clear.AbsolutePosition
	if size.X < 1 or size.Y < 1 or s.X < 1 then -- the window is closed right now
		return
	end
	width, height = size.X, size.Y
	left, right = math.max(0, p.X - at.X), math.max(0, at.X + size.X - p.X - s.X)
	bottom = math.max(0, at.Y + size.Y - p.Y - s.Y)
	if phone() and bottom < LOOK.home and math.max(left, right) >= 20 then
		bottom = LOOK.home -- a phone with a notch has the line too, but not every system tells
	end
	local bar = GuiService.TopbarInset
	top = bar.Height > 0 and bar.Max.Y or LOOK.bar
	local n = LOOK.scale
	k = math.clamp(round((height / n.base) ^ n.power * 100) / 100, n.least, phone() and n.phone or n.big)
end
measure()

function Ui.k()
	return k
end
function Ui.px(n)
	return round(n * k)
end
function Ui.screen()
	return width, height
end
function Ui.safe()
	return left, top, right, bottom
end

local T = Enum.UserInputType
local DEVICE = { [T.Touch] = "touch", [T.Keyboard] = "keys", [T.MouseMovement] = "keys", [T.MouseWheel] = "keys", [T.MouseButton1] = "keys", [T.MouseButton2] = "keys", [T.MouseButton3] = "keys" }
for i = 1, 8 do
	DEVICE[T["Gamepad" .. i]] = "pad"
end
local function deviceOf(input)
	local d = DEVICE[input]
	return if d == "keys" and phone() and not UserInputService.KeyboardEnabled then nil else d -- some phones report a mouse with every finger
end
local device = deviceOf(UserInputService:GetLastInputType())
	or (UserInputService.TouchEnabled and not UserInputService.MouseEnabled and "touch")
	or (UserInputService.GamepadEnabled and not UserInputService.KeyboardEnabled and "pad")
	or "keys"
function Ui.device()
	return device
end
function Ui.touch()
	return device == "touch"
end

local changed
changed, Ui.changed = signal()
local live = {} -- [gui] = function that fits it to the screen again
local function keep(gui, fit)
	live[gui] = fit
	gui.Destroying:Once(function()
		live[gui] = nil
	end)
end
local waiting, refit = false, false
local function later(onlyDevice) -- many news in one frame are one change
	refit = refit or onlyDevice ~= true
	if waiting then
		return
	end
	waiting = true
	task.defer(function()
		waiting = false
		if refit then
			refit = false
			measure()
			for _, fit in live do
				fit()
			end
		end
		changed:Fire()
	end)
end
for _, g in { whole, clear } do
	g:GetPropertyChangedSignal("AbsoluteSize"):Connect(function()
		later()
	end)
	g:GetPropertyChangedSignal("AbsolutePosition"):Connect(function()
		later()
	end)
end
GuiService:GetPropertyChangedSignal("TopbarInset"):Connect(function()
	later()
end)
UserInputService.LastInputTypeChanged:Connect(function(input)
	local d = deviceOf(input)
	if d and d ~= device then
		device = d
		later(true)
	end
end)

local function scaleOf(parent) -- how big one px of the design is in here
	local o = parent
	while o do
		if o:GetAttribute("Canvas") or o:IsA("SurfaceGui") then
			return false -- own pixels
		end
		if o:IsA("LayerCollector") then
			return true
		end
		o = o.Parent
	end
	return true
end

local SIDE = { left = 0, middle = 0.5, right = 1 }
function Ui.canvas(gui, side, w, h) -- w, h: another size of the design than 1280 x 720
	w, h = w or 1280, h or 720
	local x = SIDE[side or "left"]
	local f = make("Frame", nil, {
		Name = "Canvas", BackgroundTransparency = 1, AnchorPoint = Vector2.new(x, 0.5), Position = UDim2.fromScale(x, 0.5), Size = UDim2.fromOffset(w, h),
	})
	f:SetAttribute("Canvas", true)
	local scale = make("UIScale", f, { Name = "Fit" })
	f.Parent = gui
	local function fit()
		local size = gui.AbsoluteSize
		if size.X > 0 and size.Y > 0 then
			scale.Scale = math.min(size.X / w, size.Y / h)
		end
	end
	fit()
	gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(function() -- not only the screen: a gui that was switched off has no size until now
		fit()
		later()
	end)
	keep(f, fit)
	return f
end
local function fitOf(o) -- scale of the canvas something hangs in
	while o do
		if o:GetAttribute("Canvas") then
			return o.Fit.Scale
		end
		o = o.Parent
	end
	return 1
end
local function hairline(stroke, points) -- stays so many points thick, how small the canvas may be
	local function fit()
		stroke.Thickness = points / math.max(fitOf(stroke.Parent), 0.01)
	end
	fit()
	keep(stroke, fit)
end

-- ============================================================ soft fades
local FADES = {
	TextLabel = { "TextTransparency", "BackgroundTransparency" },
	TextButton = { "TextTransparency", "BackgroundTransparency" },
	TextBox = { "TextTransparency", "BackgroundTransparency" },
	ImageLabel = { "ImageTransparency", "BackgroundTransparency" },
	ImageButton = { "ImageTransparency", "BackgroundTransparency" },
	ViewportFrame = { "ImageTransparency", "BackgroundTransparency" },
	Frame = { "BackgroundTransparency" },
	ScrollingFrame = { "BackgroundTransparency", "ScrollBarImageTransparency" },
	CanvasGroup = { "GroupTransparency" },
	UIStroke = { "Transparency" },
	UIShadow = { "Transparency" },
}
-- How clear a part is when it is fully there stands on the part itself (attributes Rest1, Rest2; Look = said by a button), not in a table: a table that only
-- borrows its instances forgets them in Roblox. What is seen = that x the strength of every faded thing it hangs in
local roots = {} -- [thing that was faded] = { strength, run = number of the fade that is on its way or nil }
local function each(o, s, calm, fn, top) -- all parts below top. s = how strong they should be, calm = right now they look as they should
	local r = o ~= top and roots[o]
	if r then
		if r.strength == 0 and not r.run then
			return -- gone for itself: it stays gone
		end
		s *= r.strength
		calm = calm and r.strength == 1 and not r.run
	end
	if FADES[o.ClassName] then
		fn(o, s, calm)
	end
	if o.ClassName ~= "CanvasGroup" then
		for _, c in o:GetChildren() do
			each(c, s, calm, fn, top)
		end
	end
end
local function above(o) -- strength of everything it hangs in, and whether nothing of it moves
	local s, calm = 1, true
	o = o.Parent
	while o do
		local r = roots[o]
		if r then
			s *= r.strength
			calm = calm and r.strength == 1 and not r.run
		end
		o = o.Parent
	end
	return s, calm
end
local REST = { "Rest1", "Rest2" }
local function remember(o, _, calm)
	for i, p in FADES[o.ClassName] do
		if calm or o:GetAttribute(REST[i]) == nil then
			local v = i == 1 and o:GetAttribute("Look") or o[p]
			if o:GetAttribute(REST[i]) ~= v then
				o:SetAttribute(REST[i], v)
			end
		end
	end
end
local function clean(o) -- fully clear at once, before it comes
	for i, p in FADES[o.ClassName] do
		if o:GetAttribute(REST[i]) < 1 then
			o[p] = 1
		end
	end
end
local function fade(object, strength, t, seconds, after)
	local root = if typeof(object) == "Instance" then object else object.gui
	local r = roots[root]
	if not r then
		r = { strength = root.Visible and 1 or 0, count = 0, fresh = true }
		roots[root] = r
		root.Destroying:Once(function()
			roots[root] = nil
		end)
	elseif r.strength == strength and not after then
		return -- it is so already, or on its way
	end
	local how
	if typeof(seconds) == "TweenInfo" then
		how, seconds = seconds, seconds.DelayTime + seconds.Time
	else
		seconds = seconds or t[1]
		how = if seconds > 0 then info(t, seconds) else nil
	end
	local s, calm = above(root)
	each(root, 1, calm and (r.fresh or r.strength == 1) and not r.run, remember, root)
	if strength > 0 and r.strength == 0 and not r.run then
		each(root, 1, false, clean, root)
	end
	r.fresh, r.strength, r.count = nil, strength, r.count + 1
	r.run = r.count
	if strength > 0 then
		root.Visible = true
	end
	each(root, s * strength, false, function(o, now)
		local goal
		for i, p in FADES[o.ClassName] do
			local full = o:GetAttribute(REST[i])
			if full < 1 then
				if how then
					goal = goal or {}
					goal[p] = 1 - (1 - full) * now
				else
					o[p] = 1 - (1 - full) * now
				end
			end
		end
		if goal then
			TweenService:Create(o, how, goal):Play()
		end
	end, root)
	local n = r.count
	local function done()
		if r.run == n then
			r.run = nil
			if strength == 0 then
				root.Visible = false
			end
			if after then
				after()
			end
		end
	end
	if how then
		task.delay(seconds, done)
	else
		done()
	end
end
function Ui.show(object, seconds, strength)
	fade(object, strength or 1, LOOK.show, seconds)
end
function Ui.hide(object, seconds, after)
	fade(object, 0, LOOK.hide, seconds, after)
end
local function settle(o, value, how) -- a new look of a line around something, right also while the whole thing is faded
	o:SetAttribute("Look", value)
	o:SetAttribute(REST[1], value)
	local goal, name = 1 - (1 - value) * above(o), FADES[o.ClassName][1]
	if how then
		TweenService:Create(o, how, { [name] = goal }):Play()
	else
		o[name] = goal
	end
end

-- ============================================================ words
local fonts, wide, close = {}, {}, {}
local WEIGHT = { Bold = "Heavy", SemiBold = "Heavy", Medium = "Regular", Regular = "Regular" }
local function fontKey(weight, family) -- as it stands in UiFont: Londrina is the normal one, it has two weights
	if not family then
		return "Londrina" .. WEIGHT[weight], WEIGHT[weight]
	end
	return family ~= "Oswald" and family .. weight or weight, weight
end
function Ui.font(weight, family)
	weight = weight or "Bold"
	local key, real = fontKey(weight, family)
	if not fonts[key] then
		fonts[key] = Font.new(LOOK.fonts[family or "Londrina"].file, Enum.FontWeight[real])
	end
	return fonts[key]
end
local function tables(weight, family)
	local key = fontKey(weight, family)
	if not wide[key] then
		local raw = UiFont[key] or error("Ui: no letters " .. tostring(key) .. " (tools/ui_font.py)", 3)
		local w, c, i, numbers = {}, {}, 0, string.split(raw.wide, ",")
		for a, b in utf8.graphemes(UiFont.CHARS) do
			i += 1
			w[string.sub(UiFont.CHARS, a, b)] = tonumber(numbers[i]) / 1000
		end
		for pair in string.gmatch(raw.close, "%S+") do
			c[string.sub(pair, 1, 2)] = tonumber(string.sub(pair, 3)) / 1000
		end
		wide[key], close[key] = w, c
	end
	return wide[key], close[key]
end
function Ui.base(css, line, family)
	return (line or css * LOOK.fonts[family or "Londrina"].line) / 2 + css * LOOK.fonts[family or "Londrina"].base
end

local UPPER = { ["á"] = "Á", ["é"] = "É", ["í"] = "Í", ["ó"] = "Ó", ["ú"] = "Ú", ["ü"] = "Ü", ["ñ"] = "Ñ" }
function Ui.upper(words)
	return (string.gsub(string.upper(words), "[\195][\128-\191]", UPPER))
end
local function letters(words, stars) -- list of letters, list of who is red
	local list, hot, red = {}, {}, false
	for a, b in utf8.graphemes(words) do
		local ch = string.sub(words, a, b)
		if stars and ch == "*" then
			red = not red
		else
			table.insert(list, ch)
			table.insert(hot, red)
		end
	end
	return list, hot
end
local function places(list, em, weight, space, family) -- where every letter begins and how wide it is, all in one line
	local w, c = tables(weight, family)
	local at, size, x = {}, {}, 0
	for i, ch in list do
		at[i], size[i] = x, (w[ch] or 0.46) * em
		x += size[i] + space
		local nextOne = list[i + 1]
		if nextOne then
			x += (c[ch .. nextOne] or 0) * em
		end
	end
	return at, size
end
function Ui.width(words, css, weight, space, family)
	local list = letters(words)
	local n = #list
	if n == 0 then
		return 0
	end
	local at, size = places(list, css, weight or "Bold", space or 0, family)
	return at[n] + size[n]
end

local function fold(list, at, size, limit, most) -- lines { first, last } no wider than limit and with at most so many letters, and the widest of them
	local rows, widest, from, cut, n = {}, 0, 1, nil, #list
	local function row(to)
		table.insert(rows, { from, to })
		if to >= from then
			widest = math.max(widest, at[to] + size[to] - at[from])
		end
	end
	for i = 1, n + 1 do
		local ch = list[i]
		if ch == nil or ch == " " or ch == "\n" then
			if cut and i - 1 >= from and (at[i - 1] + size[i - 1] - at[from] > limit or most and i - from > most) then
				row(cut - 1)
				from = cut + 1
			end
			if ch == " " then
				cut = i
			else
				row(i - 1)
				from, cut = i + 1, nil
			end
		end
	end
	return rows, widest
end
local BREATH = { [","] = 0.3, [";"] = 0.3, [":"] = 0.3, ["–"] = 0.3, ["—"] = 0.3, ["."] = 0.7, ["?"] = 0.7, ["!"] = 0.7, ["…"] = 0.7 } -- how gladly a line ends there: a whole sentence before a comma
local HANG = {} -- small words that belong to what follows: no line ends with one
for w in string.gmatch("a an the he she it i we they you and or but of to in on at for with from by as his her my your our their its is was are if so no not that who when where", "%a+") do
	HANG[w] = true
end
local function hangs(list, i) -- the word that ends just before i
	local w = {}
	for n = i - 1, math.max(1, i - 6), -1 do
		if list[n] == " " then
			break
		end
		table.insert(w, 1, list[n])
	end
	return HANG[string.lower(table.concat(w))] == true
end
local function balance(list, at, size, limit, most) -- as few lines as possible, broken where one breathes, all about as long, no single word alone in the last one
	local rows, widest = fold(list, at, size, limit, most)
	if #rows == 2 and not table.find(list, "\n") then
		local n, best = #list, nil
		for i = 2, n - 1 do
			if list[i] == " " then
				local one, two = at[i - 1] + size[i - 1], at[n] + size[n] - at[i + 1]
				if one <= limit and two <= limit and (not most or i - 1 <= most and n - i <= most) then
					local cost = math.abs(one - two) + (one > two and limit * 0.04 or 0) - limit * (BREATH[list[i - 1]] or 0) + (hangs(list, i) and limit * 0.25 or 0)
					if not best or cost < best then
						best, rows, widest = cost, { { 1, i - 1 }, { i + 1, n } }, math.max(one, two)
					end
				end
			end
		end
	elseif #rows > 2 then
		local lo, hi = 0, widest
		for _ = 1, 8 do
			local try = (lo + hi) / 2
			local r, w = fold(list, at, size, try, most)
			if #r == #rows and w <= try then
				rows, widest, hi = r, w, w
			else
				lo = try
			end
		end
	end
	return rows, widest
end

local ESCAPE = { ["&"] = "&amp;", ["<"] = "&lt;", [">"] = "&gt;", ['"'] = "&quot;", ["'"] = "&apos;" }
local XALIGN = { left = Enum.TextXAlignment.Left, center = Enum.TextXAlignment.Center, right = Enum.TextXAlignment.Right }
local hasShadow = pcall(Instance.new, "UIShadow") -- old apps do not know it: then without

local Text = {}
Text.__index = Text

function Text:label(i, under) -- number i out of the box of labels, a new one if there are not enough
	local box = under and self.dark or self.box
	local l = box[i]
	if not l then
		l = Instance.new("TextLabel")
		l.Name = "L" .. i
		l.BackgroundTransparency = 1
		l.TextWrapped = false
		l.TextYAlignment = Enum.TextYAlignment.Center
		l.FontFace = Ui.font(self.o.weight, self.o.family)
		l.ZIndex = under and 1 or 2
		if self.shade and (under or not self.apart) then
			local s = Instance.new("UIShadow")
			s.Color, s.Transparency, s.Mode = C.BLACK, LOOK.shadow.clear, Enum.ApplyShadowMode.Text
			s.Parent = l
		end
		if self.o.edge and not under then -- a dark edge: readable on a white shirt too (the name of who talks)
			local e = Instance.new("UIStroke")
			e.Color, e.Transparency, e.Thickness, e.LineJoinMode, e.Parent = C.BLACK, 0.3, self.o.edge * (self.grows and k or 1), Enum.LineJoinMode.Round, l
		end
		l.Parent = self.gui
		box[i] = l
	end
	l.Visible = true
	return l
end
function Text:shadow(l, big) -- the shadow has the same softness on every size of letters
	local s = l:FindFirstChildOfClass("UIShadow")
	if s then
		local n = (self.grows and k or 1) / big
		s.BlurRadius, s.Offset = UDim.new(0, round(LOOK.shadow.blur * n)), UDim2.fromOffset(0, round(LOOK.shadow.down * n))
	end
end
function Text:layout()
	local o = self.o
	local by = if self.grows then k else 1
	local list, hot = self.list, self.hot
	local css, space = o.css * by, (o.space or 0) * by
	-- Roblox makes the letters one pixel of the screen higher than TextSize says: 3 % on small words. In the menus its rounding down of the scale eats that up
	local dot = if self.hud then (phone() and 0.5 or 1) else 0
	-- how it breaks, smaller if it must
	local at, size, rows, widest
	for _ = 1, 10 do
		at, size = places(list, css, o.weight, space, o.family)
		if o.wrap then
			rows, widest = ((o.align == "center" or o.even) and balance or fold)(list, at, size, o.wrap * by, o.most and math.floor(o.most * o.css * by / css + 0.01))
			if #rows <= (o.lines or 99) and widest <= o.wrap * by + 0.5 then
				break
			end
		else
			rows, widest = fold(list, at, size, math.huge)
			if not o.fit or widest <= o.fit * by then
				break
			end
		end
		css, space = css * 0.96, space * 0.96
	end
	-- Roblox: TextSize is a whole number up to 100. Bigger words get a scale. Single letters always sit in a big box that is scaled down: so they can stand
	-- between two points, else the gaps are uneven ("TI TO")
	local font = LOOK.fonts[o.family or "Londrina"]
	local high = font.line
	local ts = math.max(1, round(css * high - (font.dot or dot)))
	local inner = self.apart and 100 or math.min(ts, 100)
	local big = ts / inner
	if big ~= 1 and not self.big then
		self.big = make("UIScale", self.gui, { Name = "Big" })
	end
	if self.big then
		self.big.Scale = big + 0.0002 -- the engine rounds TextSize x scale down: never a hair under the whole number
	end
	local n = 0
	if not self.apart then -- the engine knows best how wide a line is
		local real = 0
		for r, row in rows do
			local words, red, any = {}, false, false
			for i = row[1], row[2] do
				if hot[i] ~= red then
					red, any = hot[i], true
					table.insert(words, red and '<font color="#' .. C.GOLD:ToHex() .. '">' or "</font>")
				end
				table.insert(words, o.rich and ESCAPE[list[i]] or list[i])
			end
			if red then
				table.insert(words, "</font>")
			end
			local l = self:label(r)
			l.RichText, l.Text, l.TextSize, l.TextColor3 = o.rich or any, table.concat(words), inner, self.tint
			real = math.max(real, l.TextBounds.X * big)
			n = r
		end
		if real > 0 and not self.hud then -- in a canvas the engine may answer in points of the screen: then the gold brush was too long on every big screen and TRY AGAIN stood left on it
			local s = fitOf(self.gui)
			if s > 0 and math.abs(real / s - widest) < math.abs(real - widest) then
				real /= s
			end
		end
		widest = real > 0 and real or widest
	end
	local pitch = o.line and o.line * css / o.css or css * high
	local w = math.ceil(widest / 2) * 2 -- even: its middle is a whole point too
	local h = math.max(1, round(#rows * pitch))
	for r, row in rows do
		local y = round(((r - 1) * pitch + (pitch - ts) / 2) / big)
		if not self.apart then
			local l = self.box[r]
			l.TextXAlignment = XALIGN[o.align or "left"]
			l.Position, l.Size = UDim2.fromOffset(0, y), UDim2.fromOffset(round(w / big), inner)
			self:shadow(l, big)
		elseif row[2] >= row[1] then
			local from = at[row[1]]
			local long = at[row[2]] + size[row[2]] - from
			local x = if o.align == "center" then (w - long) / 2 elseif o.align == "right" then w - long else 0
			for i = row[1], row[2] do
				if list[i] ~= " " and list[i] ~= "\u{00A0}" then
					n += 1
					for pass = 1, self.shade and 2 or 1 do -- letters throw their shadow from a layer of their own, else it falls on the letter beside them
						local l = self:label(n, pass == 2)
						l.Text, l.TextSize = list[i], inner
						l.TextXAlignment = Enum.TextXAlignment.Left
						l.TextColor3 = if pass == 2 then C.BLACK elseif hot[i] then C.GOLD else self.tint
						l.Position, l.Size = UDim2.fromOffset(round((x + at[i] - from) / big), y), UDim2.fromOffset(math.ceil(size[i] / big) + 4, inner)
						self:shadow(l, big)
					end
				end
			end
		end
	end
	for _, box in { self.box, self.dark } do
		for i = n + 1, #box do
			box[i].Visible = false
		end
	end
	self.rows, self.real = #rows, css / by
	if w ~= self.width or h ~= self.height then
		self.gui.Size = UDim2.fromOffset(round(w / big), round(h / big))
		self.width, self.height = w, h
		if o.sized then
			o.sized(self)
		end
	end
end
function Text:read(words)
	self.words = words
	self.list, self.hot = letters(if self.o.caps then Ui.upper(words) else words, self.o.rich)
end
function Text:set(words)
	words = tostring(words)
	if words ~= self.words then
		self:read(words)
		self:layout()
	end
	return self
end
function Text:color(c)
	if c ~= self.tint then
		self.tint = c
		if self.apart then
			local i = 0
			for n, ch in self.list do
				if ch ~= " " and ch ~= "\n" and ch ~= "\u{00A0}" then
					i += 1
					if self.box[i] and not self.hot[n] then
						self.box[i].TextColor3 = c
					end
				end
			end
		else
			for _, l in self.box do
				l.TextColor3 = c
			end
		end
	end
	return self
end
function Text:size(css)
	if css ~= self.o.css then
		self.o.css = css
		self:layout()
	end
	return self
end
function Text:wrap(px)
	if px ~= self.o.wrap then
		self.o.wrap = px
		self:layout()
	end
	return self
end

function Ui.text(parent, o)
	o = table.clone(o)
	o.weight = o.weight or "Bold"
	o.css = o.css or 17
	if not o.family then -- these letters stand well as they are, no space between them
		o.space = nil
	end
	local self = setmetatable({ o = o, box = {}, dark = {}, tint = o.color or C.W, width = 0, height = 0, rows = 0 }, Text)
	self.hud = scaleOf(parent) -- true = points of the screen, false = pixels of a canvas
	self.grows = self.hud and o.k ~= false -- k = false: the same size on every screen (words on round buttons)
	self.apart = (o.space or 0) >= 0.5 -- Roblox has no space between letters: every letter is its own label
	self.shade = o.shadow and hasShadow or false
	self.gui = make("Frame", parent, { Name = o.name or "Text", BackgroundTransparency = 1, Size = UDim2.fromOffset(0, 0) }) -- first in its place: only there the engine measures
	self:read(tostring(o.text or ""))
	self:layout()
	keep(self.gui, function()
		self:layout()
	end)
	return self
end

-- ============================================================ pictures
local ids
local lost = {}
function Ui.image(name, quiet)
	if not ids then
		ids = {}
		for _, m in { "Ids", "UiIds" } do -- UiIds = made by the build out of assets/ids.json
			local module = ReplicatedStorage:FindFirstChild(m)
			for key, id in module and require(module) or {} do
				ids[key] = if type(id) == "number" then string.format("rbxassetid://%d", id) else id
			end
		end
	end
	local id = ids["Icon_" .. name] or ids["Ui_" .. name] or ids[name]
	if not id and not quiet and not lost[name] then
		lost[name] = true
		warn("Ui.image: nobody has the picture " .. tostring(name))
	end
	return id or ""
end
local toLoad = {}
local function warm(o) -- loads a picture before anybody sees it, also when it is still hidden
	table.insert(toLoad, o)
	if #toLoad == 1 then
		task.defer(function()
			local list = toLoad
			toLoad = {}
			Fetch.job(list, 2)
		end)
	end
end
-- the small pictures come before everything else the game loads: the buttons, the brush behind the words, the menu. Together 1 MB. The papers, photos and locks are loaded with their mission
local FIRST = { "^Ui_P_", "^Icon_", "^Ui_Aware" }
local small
function Ui.ready(seconds) -- yields until they are here, at most so long -> boolean
	return Fetch.wait(small, seconds)
end
do
	Ui.image("", true) -- reads the numbers
	local list = {}
	for _, kind in FIRST do
		for name, id in ids do
			if string.find(name, kind) then
				table.insert(list, make("ImageLabel", nil, { Name = name, Image = id }))
			end
		end
	end
	small = Fetch.job(list, 1)
end
local function picture(o, name)
	local e = ICONS[name]
	o.Image = Ui.image(name)
	local r = e and e[1]
	o.ImageRectOffset = r and Vector2.new(r[1], r[2]) or Vector2.zero
	o.ImageRectSize = r and Vector2.new(r[3], r[4]) or Vector2.zero
	warm(o)
end
function Ui.icon(parent, name, px, color)
	local o = make("ImageLabel", nil, { Name = name, BackgroundTransparency = 1, ScaleType = Enum.ScaleType.Fit, ImageColor3 = color or C.WHITE })
	picture(o, name)
	local hud = scaleOf(parent)
	local function fit()
		local n = round(px * (hud and k or 1))
		o.Size = UDim2.fromOffset(n, n)
	end
	fit()
	o.Parent = parent
	keep(o, fit)
	return o
end

-- ============================================================ PAINT: brush strokes, painted bars, gold things
-- Ui.paint(parent, name, x, y, w, h, props) -> ImageLabel of a picture Ui_P_<name>. Ui.sweep(image, seconds, back): the brush draws it from left to right (back = takes it away)
-- Ui.worn(parent, color, w, h, x, y): places where the paint is off, in the colour of the ground, over words
-- Ui.gold(parent, what, px) -> Frame with the gold picture of a thing or a person: "keys" "usp" "van", or the name in RS.People
function Ui.paint(parent, name, x, y, w, h, props)
	local o = make("ImageLabel", nil, { Name = name, BackgroundTransparency = 1, Position = UDim2.fromOffset(x, y), Size = UDim2.fromOffset(w, h), Image = Ui.image("P_" .. name) })
	for key, v in props or {} do
		o[key] = v
	end
	warm(o)
	o.Parent = parent
	return o
end
local EDGE = 0.07
local sweeping = setmetatable({}, { __mode = "k" })
function Ui.sweep(image, seconds, back, wait)
	local g = image:FindFirstChild("Sweep") or make("UIGradient", image, { Name = "Sweep", Rotation = 4, Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(0.5 - EDGE, 0), NumberSequenceKeypoint.new(0.5 - EDGE / 3, 0.35), NumberSequenceKeypoint.new(0.5 + EDGE, 1), NumberSequenceKeypoint.new(1, 1),
	}) })
	local from, to = Vector2.new(back and 0.6 or -0.62, 0), Vector2.new(back and -0.62 or 0.6, 0)
	local n = (sweeping[image] or 0) + 1
	sweeping[image] = n
	g.Enabled, g.Offset = true, from
	local how = TweenInfo.new(seconds, back and Enum.EasingStyle.Quad or Enum.EasingStyle.Quart, back and Enum.EasingDirection.In or Enum.EasingDirection.Out, 0, false, wait or 0)
	TweenService:Create(g, how, { Offset = to }):Play()
	if not back then
		task.delay(seconds + (wait or 0) + 0.02, function()
			if sweeping[image] == n then
				g.Enabled = false
			end
		end)
	end
end
function Ui.worn(parent, color, w, h, x, y)
	return Ui.paint(parent, "Worn", 0, 0, w, h, { ImageColor3 = color, ImageRectOffset = Vector2.new(x or 0, y or 0), ImageRectSize = Vector2.new(1024, 1024 * h / w), ZIndex = 5 })
end
local GOLD_LIGHT, GOLD_SHADE = rgb(255, 236, 190), rgb(200, 190, 165)
local function golden(p)
	if p:IsA("MeshPart") then
		p.TextureID = ""
		local s = p:FindFirstChildOfClass("SurfaceAppearance")
		if s then
			s:Destroy()
		end
	end
	p.Color, p.Material, p.Reflectance = rgb(250, 238, 214), Enum.Material.SmoothPlastic, 0 -- the yellow comes from the glass over all of it
end
function Ui.gold(parent, what, px)
	local box = make("Frame", nil, { Name = "Gold", BackgroundTransparency = 1 })
	local hud = scaleOf(parent)
	local function fit()
		local n = round(px * (hud and k or 1))
		box.Size = UDim2.fromOffset(n, n)
	end
	fit()
	keep(box, fit)
	local self = { gui = box }
	local pic, view
	function self.set(_, name)
		if self.name == name then
			return self
		end
		self.name = name
		if view then
			view:Destroy()
			view = nil
		end
		local image = Ui.image("P_Obj_" .. string.lower(name), true)
		if pic then
			pic.Visible = image ~= ""
		end
		if image ~= "" then
			pic = pic or make("ImageLabel", box, { Name = "Pic", BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), ScaleType = Enum.ScaleType.Fit })
			pic.Image, pic.Visible = image, true
			self.empty = false
			warm(pic)
			return self
		end
		-- a person we have no picture of: his real head, gold, seen a little from the side like on the painted ones
		local people = ReplicatedStorage:FindFirstChild("People")
		local man = people and people:FindFirstChild(string.upper(name))
		local head = man and man:FindFirstChild("Head")
		self.empty = head == nil
		if head then
			view = make("ViewportFrame", box, { Name = "View", ImageColor3 = rgb(255, 194, 66), BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), LightColor = GOLD_LIGHT, Ambient = GOLD_SHADE, LightDirection = Vector3.new(-0.6, -0.8, 0.7) })
			local world = make("WorldModel", view, {})
			for _, p in man:GetDescendants() do
				if p:IsA("BasePart") and (p.Position - head.Position).Magnitude < 1.1 and p.Size.Magnitude < 4.4 and p.Transparency < 1 and not string.find(p.Name, "Clothes") and p.Name ~= "Torso" and p.Name ~= "HumanoidRootPart" and not string.find(p.Name, "Arm") then
					local c = p:Clone()
					for _, x in c:GetDescendants() do
						if x:IsA("JointInstance") or x:IsA("WeldConstraint") then
							x:Destroy()
						end
					end
					if string.find(p.Name, "^Eyes_") or string.find(p.Name, "^Mouth_") or string.find(p.Name, "Face") then
						c.Color = C.INK -- eyes and mouth stay dark
					else
						golden(c)
					end
					c.Anchored, c.CFrame = true, head.CFrame:ToObjectSpace(p.CFrame)
					c.Parent = world
				end
			end
			local cam = make("Camera", view, { FieldOfView = 18.5 })
			cam.CFrame = CFrame.lookAt(Vector3.new(-1.5, 0.25, -4.6), Vector3.new(0, 0.08, 0))
			view.CurrentCamera = cam
			return self
		end
		-- a thing of the game: the thing itself, gold, from its broad side
		local model
		for _, box_ in { "MenGuns", "Guns", "Things" } do
			local f = ReplicatedStorage:FindFirstChild(box_)
			model = model or f and (f:FindFirstChild(name) or f:FindFirstChild("It_" .. name)) or nil
		end
		if model and (model:IsA("Model") or model:IsA("BasePart")) then
			self.empty = false
			view = make("ViewportFrame", box, { Name = "View", ImageColor3 = rgb(255, 194, 66), BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), LightColor = GOLD_LIGHT, Ambient = GOLD_SHADE, LightDirection = Vector3.new(-0.5, -1, -0.6) })
			local c = model:Clone()
			if c:IsA("BasePart") then
				local m = make("Model", nil, {})
				c.Parent = m
				c = m
			end
			for _, p in c:GetDescendants() do
				if p:IsA("BasePart") and p.Transparency < 1 then
					golden(p)
					p.Anchored = true
				elseif p:IsA("Decal") or p:IsA("BaseScript") then
					p:Destroy()
				end
			end
			c.Parent = make("WorldModel", view, {})
			local cf, size = c:GetBoundingBox()
			local thin = if size.Y < 0.3 * math.min(size.X, size.Z) then cf.UpVector elseif size.X <= size.Z then cf.RightVector else cf.LookVector
			local up = math.abs(thin.Y) > 0.7 and cf.LookVector or Vector3.yAxis
			local cam = make("Camera", view, { FieldOfView = 20 })
			cam.CFrame = CFrame.lookAt(cf.Position + (thin + up * 0.18).Unit * math.max(size.X, size.Y, size.Z) * 2.95, cf.Position, up) * CFrame.Angles(0, 0, math.rad(-28))
			view.CurrentCamera = cam
		end
		return self
	end
	if what then
		self:set(what)
	end
	box.Parent = parent
	return self
end

-- ============================================================ the dark behind words: one stroke of a wide brush. The whole stroke gets longer. NEVER ScaleType.Slice: real Roblox draws it wrong (his videos, 30 Dec 2026: the paint lay beside the words, THE HIT was cut), our engine does not show that
local BRUSH = { full = 0.8, over = 1.32, out = 24, dark = 0.94 } -- full = part of the stroke that covers, over = how much higher than its words
local Strip = {}
Strip.__index = Strip
function Strip:layout()
	local by = self.hud and k or 1
	self.gui.Size = UDim2.fromOffset(self.w, self.h)
	local out, high = round(self.look.out * by), round(self.h * self.look.over)
	local three = self.look.three
	if three then -- both ends keep their form, only the middle gets longer
		local wide, tip = self.w + 2 * out, round(high * three[3] / three[2])
		self.back.Position, self.back.Size = UDim2.fromOffset(-out, round((self.h - high) / 2)), UDim2.fromOffset(wide, high)
		for i, o in self.parts do
			o.Position = UDim2.fromOffset(i == 1 and 0 or i == 2 and tip or wide - tip, 0)
			o.Size = UDim2.fromOffset(i == 2 and wide - 2 * tip or tip, high)
		end
	end
	local wide = round(math.max(self.w + 2.9 * out, (self.w + 0.5 * out) / 0.76)) -- the torn ends always lie outside of the words
	if not three then
		self.back.Position, self.back.Size = UDim2.fromOffset(round((self.w - wide) / 2), round((self.h - high) / 2)), UDim2.fromOffset(wide, high)
	end
	if self.sign then
		local n = round(9 * by)
		local right = self.at == "right"
		self.sign.Size, self.sign.Rotation = UDim2.fromOffset(n, n), right and -90 or 90 -- the picture points down
		self.sign.Position = UDim2.fromOffset(right and self.w + round(8 * by) or -round(8 * by), round(self.h / 2))
	end
end
function Strip:fit(w, h)
	if w ~= self.w or h ~= self.h then
		self.w, self.h = w, h
		self:layout()
	end
	return self
end
function Strip:fresh() -- another line: painted once more, the other way round
	if self.parts then
		return self
	end
	self.back.Rotation = self.back.Rotation == 0 and 180 or 0
	return self
end
function Strip:side(where, hot) -- "left" | "right" = on this side of you he stands and you do not see him, nil = none. hot = he shouts
	hot = hot == true
	if self.look.side and (where ~= self.at or hot ~= self.hot) then
		if where and not self.sign then
			self.sign = Ui.paint(self.gui, "Mark", 0, 0, 9, 9, { Name = "Side", AnchorPoint = Vector2.new(0.5, 0.5), ZIndex = 3 })
		end
		self.at, self.hot = where, hot
		if self.sign then
			self.sign.Visible = where ~= nil
			self:layout()
		end
	end
	return self
end
function Strip:light()
	return self
end
function Strip:fade(on, seconds)
	if on then
		Ui.show(self, seconds)
		if not self.parts then
			Ui.sweep(self.back, 0.26)
		end
	else
		Ui.hide(self, seconds)
	end
end
function Ui.strip(parent, kind)
	local look = LOOK.strip[kind] or error("Ui.strip: no kind " .. tostring(kind), 2)
	local self = setmetatable({ look = look, w = 0, h = 0, hud = scaleOf(parent) }, Strip)
	self.gui = make("Frame", nil, { Name = "Strip_" .. kind, BackgroundTransparency = 1 })
	if look.three then
		local p, t = {}, look.three
		self.back = make("Frame", self.gui, { Name = "Back", BackgroundTransparency = 1, ZIndex = 0 })
		for i, x in { 0, t[3], t[1] - t[3] } do
			p[i] = Ui.paint(self.back, "Talk", 0, 0, 10, 10, { Name = "Part" .. i, ZIndex = 0, ImageRectOffset = Vector2.new(x, 0), ImageRectSize = Vector2.new(i == 2 and t[1] - 2 * t[3] or t[3], t[2]) })
		end
		self.parts = p
	else
		self.back = Ui.paint(self.gui, look.gold and "LongGold" or "LongDark", 0, 0, 10, 10, { Name = "Back", ZIndex = 0, ImageTransparency = 1 - BRUSH.dark })
	end
	self:layout()
	if (self.parts and self.parts[1] or self.back).Image == "" then -- nobody has the picture: a plain dark ground, words stay readable
		self.back.BackgroundColor3, self.back.BackgroundTransparency = C.BLACK, 0.2
	end
	self.gui.Parent = parent
	keep(self.gui, function()
		self:layout()
	end)
	return self
end

-- ============================================================ a painted bar that fills. o = { w, h = how thick the paint is, color, slant = both ends cut aslant, back = how clear the rest is }
local PAINT = 2.45 -- so much higher than its paint is the picture
local Line = {}
Line.__index = Line
function Line:to(part, seconds)
	part = math.clamp(part, 0, 1)
	if part == self.part and not self.tween then
		return
	end
	self.part = part
	if self.tween then
		self.tween:Cancel()
		self.tween = nil
	end
	if seconds and seconds > 0 then
		self.tween = TweenService:Create(self.fill, TweenInfo.new(seconds, Enum.EasingStyle.Linear), { Size = UDim2.fromScale(part, 1) })
		self.tween:Play()
	else
		self.fill.Size = UDim2.fromScale(part, 1)
	end
end
function Line:color(c)
	self.paint.ImageColor3 = c
end
function Ui.line(parent, o)
	local self = setmetatable({ part = 1 }, Line)
	local hud = scaleOf(parent)
	local name = o.slant and "StrokeSlant" or "Stroke"
	self.gui = make("Frame", nil, { Name = o.name or "Line", BackgroundTransparency = 1 })
	self.back = Ui.paint(self.gui, name, 0, 0, 0, 0, { Name = "Rest", ImageColor3 = o.back or C.WHITE, ImageTransparency = 1 - (o.rest or 0.22), AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.fromScale(0, 0.5) })
	self.fill = make("Frame", self.gui, { Name = "Fill", BackgroundTransparency = 1, ClipsDescendants = true, Size = UDim2.fromScale(1, 1), ZIndex = 2 })
	self.paint = Ui.paint(self.fill, name, 0, 0, 0, 0, { Name = "Paint", ImageColor3 = o.color or C.GOLD })
	local function fit()
		local by = hud and k or 1
		local w, h = round(o.w * by), math.max(3, (o.h or 4) * by)
		local high = round(h * PAINT)
		self.gui.Size = UDim2.fromOffset(w, high)
		self.back.Size, self.paint.Size = UDim2.new(1, 0, 0, high), UDim2.fromOffset(w, high)
	end
	fit()
	self.gui.Parent = parent
	keep(self.gui, fit)
	return self
end

-- ============================================================ round buttons of the HUD
local Round = {}
Round.__index = Round
local fingers = {} -- [InputObject] = the button it holds
local function letGo(input)
	local b = fingers[input]
	if b then
		b:release()
	end
end
UserInputService.InputEnded:Connect(letGo)
UserInputService.WindowFocusReleased:Connect(function() -- a call comes in: no finger is on the glass any more
	for input in table.clone(fingers) do
		letGo(input)
	end
end)

function Round:edge()
	local held, look = self.held ~= nil, LOOK.round
	local bright = held or self.lit
	local color = if self.red then (held and C.WHITE or look.danger) elseif bright then C.GOLD else C.WHITE
	TweenService:Create(self.ring, info(bright and look.on or look.off), { ImageColor3 = color }):Play()
	if held ~= self.pressed then -- it gives way under the thumb and comes back with a little life
		self.pressed = held
		TweenService:Create(self.push, if held then TweenInfo.new(0.05, Enum.EasingStyle.Quad, Enum.EasingDirection.Out) else TweenInfo.new(0.24, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = held and look.press or 1 }):Play()
	end
end
function Round:release()
	local input = self.held
	if input then
		self.held = nil
		fingers[input] = nil
		self:edge()
		self.ups:Fire(input)
	end
end
function Round:on(lit)
	lit = lit == true
	if lit ~= self.lit then
		self.lit = lit
		self:edge()
	end
end
function Round:show(on, seconds)
	on = on ~= false
	if on ~= self.shown then
		self.shown = on
		self.gui.Interactable = on
		seconds = seconds or LOOK.round.show
		if on then
			Ui.show(self.gui, seconds)
			if seconds > 0 then
				self.push.Scale = 0.8
				TweenService:Create(self.push, TweenInfo.new(seconds + 0.12, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play()
			end
		else
			self:release()
			Ui.hide(self.gui, seconds)
		end
	end
end
function Round:layout()
	local o, look = self.o, LOOK.round
	local size = self.gui.Parent and self.gui.Parent.AbsoluteSize
	if not size or size.X < 1 or size.Y < 1 then
		return
	end
	local low = math.min(1, size.Y / LOOK.low)
	local d = round(o.size * LOOK.round.size * low)
	local x = if o.left then o.left * low else size.X - o.right * low
	local y = if o.top then o.top * low else size.Y - o.bottom * low
	self.gui.Size = UDim2.fromOffset(d, d)
	self.gui.Position = UDim2.fromOffset(round(x - d / 2), round(y - d / 2))
	-- the picture stands alone, a word only where there is no picture of it, or beside the ring (o.side)
	local picked = self.picked
	local css = (o.css or o.size * look.alone) * low
	self.label:size(css)
	local n = picked and round(o.size * (ICONS[picked] and ICONS[picked][2] or look.icon) * low) or 0
	self.image.Visible = picked ~= nil and not self.drawn
	self.image.Size, self.image.Position = UDim2.fromOffset(n, n), UDim2.new(0.5, -round(n / 2), 0.5, -round(n / 2))
	self.label.gui.Visible = picked == nil or o.side == true
	if o.side then
		self.label.gui.Position = UDim2.fromOffset(-self.label.width - round(8 * low), round((d - self.label.height) / 2))
	else
		self.label.gui.Position = UDim2.fromOffset(round((d - self.label.width) / 2), round((d - self.label.height) / 2))
	end
end
function Round:word(words)
	if words ~= self.label.words then
		self.label:set(words or "")
		self:layout()
	end
end
function Round:icon(name)
	if name ~= self.picked then
		self.picked = name
		if name then
			picture(self.image, name)
		end
		self:layout()
	end
end
local rings = 0
function Ui.round(parent, o)
	local look, red = LOOK.round, o.red == true
	local self = setmetatable({ o = o, red = red, lit = false, shown = true, picked = o.icon }, Round)
	self.downs, self.down = signal()
	self.ups, self.up = signal()
	local g = make("TextButton", nil, { Name = o.name or o.icon or o.word, Text = "", AutoButtonColor = false, Active = true, Selectable = false, BorderSizePixel = 0, BackgroundTransparency = 1 })
	self.gui = g
	make("UICorner", g, { CornerRadius = UDim.new(0.5, 0) })
	self.inside = make("Frame", g, { Name = "Inside", BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(1, 1) })
	self.push = make("UIScale", self.inside, { Name = "Push" })
	rings = rings % 6 + 1 -- no two rings beside each other are the same stroke
	self.ring = Ui.paint(self.inside, "Ring" .. rings - 1, 0, 0, 0, 0, { Name = "Ring", Size = UDim2.fromScale(1, 1), ImageColor3 = red and look.danger or C.WHITE })
	self.image = make("ImageLabel", self.inside, { Name = "Icon", BackgroundTransparency = 1, ScaleType = Enum.ScaleType.Fit, ImageColor3 = C.WHITE, ZIndex = 2 })
	if o.icon then
		picture(self.image, o.icon)
	end
	self.label = Ui.text(self.inside, { text = o.word or "", css = o.css or 18, weight = "Bold", color = C.W, caps = true, k = false, shadow = true, name = "Word" })
	self.label.gui.ZIndex = 2
	g.InputBegan:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.Touch and not self.held and self.shown then
			self.held = input
			fingers[input] = self
			self:edge()
			self.downs:Fire(input)
		end
	end)
	g.Parent = parent
	self:layout()
	local sized = parent:GetPropertyChangedSignal("AbsoluteSize"):Connect(function()
		self:layout()
	end)
	keep(g, function()
		self:layout()
	end)
	g.Destroying:Once(function()
		sized:Disconnect()
		self:release()
	end)
	return self
end

-- ============================================================ buttons of the menus
local click = Instance.new("Sound")
click.Name, click.SoundId, click.Volume = "Tick", LOOK.tick[1], LOOK.tick[2]
click.Parent = SoundService
function Ui.tick(loud) -- loud = part of the normal one (the mouse only passes over it)
	local group = SoundService:FindFirstChild("Ui", true)
	click.SoundGroup = group and group:IsA("SoundGroup") and group or nil
	click.Volume, click.PlaybackSpeed = LOOK.tick[2] * (loud or 1), 0.97 + math.random() * 0.06
	SoundService:PlayLocalSound(click)
end
local SOUNDS = { open = "paper_fly", close = "paper_turn", page = "page" }
function Ui.sound(what, loud) -- "open" a page comes, "close" it goes, "page" from one page to the next
	pcall(function()
		require(ReplicatedStorage.Mix).at(nil, SOUNDS[what] or what, { loud = loud, group = require(ReplicatedStorage.Mix).G.Ui })
	end)
end

local Flat = {}
Flat.__index = Flat
local closed = 0 -- one tap at a time in the whole menu
function Flat:brush(on, seconds) -- the yellow stroke behind the word: painted when it is chosen, gone when another one is
	on = on == true
	if on == self.painted then
		return
	end
	if on and self.made and os.clock() - self.made > 0.3 then -- not while the page comes
		Ui.sound("ui_brush", 0.35)
	end
	self.made = self.made or os.clock()
	self.painted = on
	self.label:color(on and (self.o.dark and C.W or C.INK) or self.o.color or C.W)
	if on then
		self.back.Visible = true
		Ui.sweep(self.back, seconds or LOOK.flat.sweep)
	else
		Ui.sweep(self.back, LOOK.flat.away, true)
		task.delay(LOOK.flat.away, function()
			if not self.painted then
				self.back.Visible = false
			end
		end)
	end
end
function Flat:look(on) -- chosen by a finger, the mouse, pad or keys. In a group exactly one word has the paint
	local group = self.o.group
	if on then
		for _, b in group or {} do
			if b ~= self then
				b:brush(false)
			end
		end
		if not self.o.plain then
			self:brush(true)
		end
	elseif not self.o.red then
		self:brush(false)
		for _, b in group or {} do
			if b.o.red then
				b:brush(true)
			end
		end
	end
end
function Flat:press()
	local now = os.clock()
	if not self.enabled or not self.gui.Visible or now < closed then
		return
	end
	closed = now + LOOK.flat.wait
	Ui.tick()
	self:look(true)
	self.push.Scale = 0.93
	TweenService:Create(self.push, TweenInfo.new(0.22, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play()
	task.delay(LOOK.flat.wait, function()
		self.taps:Fire()
	end)
end
function Flat:word(words)
	self.label:set(words)
	self:layout()
	return self
end
function Flat:enable(on)
	on = on ~= false
	if on ~= self.enabled then
		self.enabled = on
		self.gui.Interactable = on
		Ui.show(self.inside, 0.12, on and 1 or LOOK.flat.off)
	end
	return self
end
function Flat:layout()
	local o, look = self.o, LOOK.flat
	local w, h = self.label.width, o.css * look.over
	local x = o.center and (o.w - w) / 2 or o.right and o.w - w or 0
	self.label.gui.Position = UDim2.fromOffset(round(x), round((o.h - self.label.height) / 2))
	local out = o.out or look.out
	self.back.Position, self.back.Size = UDim2.fromOffset(round(x - out), round((o.h - h) / 2)), UDim2.fromOffset(round(w + 2 * out), round(h))
end
-- o = { x, y, w, h, word, css, red = true (has the paint until another one is chosen), center | right, color, plain = true (never paint: BACK), group = list it belongs to, tilt }
function Ui.flat(parent, o)
	local self = setmetatable({ o = o, enabled = true, painted = false }, Flat)
	self.taps, self.tapped = signal()
	o.css = o.css or 29
	local g = make("TextButton", nil, { Name = o.name or o.word, Text = "", AutoButtonColor = false, Selectable = false, BorderSizePixel = 0, BackgroundTransparency = 1, Position = UDim2.fromOffset(o.x or 0, o.y or 0), Size = UDim2.fromOffset(o.w, o.h) })
	self.gui = g
	self.inside = make("Frame", g, { Name = "Inside", BackgroundTransparency = 1, AnchorPoint = Vector2.new(o.center and 0.5 or o.right and 1 or 0, 0.5), Position = UDim2.fromScale(o.center and 0.5 or o.right and 1 or 0, 0.5), Size = UDim2.fromScale(1, 1), Rotation = o.tilt or 0 })
	self.push = make("UIScale", self.inside, { Name = "Push" })
	self.back = Ui.paint(self.inside, o.dark and "LongDark" or "LongGold", 0, 0, 0, 0, { Name = "Brush", Visible = false, ZIndex = 1 })
	g.Parent = parent
	self.label = Ui.text(self.inside, { text = o.word, css = o.css, weight = o.weight or "Bold", color = o.color or C.W, caps = true, name = "Label", sized = function()
		if self.label then
			self:layout()
		end
	end })
	self.label.gui.ZIndex = 2
	self:layout()
	if o.group then
		table.insert(o.group, self)
	end
	g.Activated:Connect(function()
		self:press()
	end)
	g.MouseEnter:Connect(function()
		if device == "keys" and self.enabled and not self.painted and not o.plain then
			Ui.tick(0.4)
			self:look(true)
		end
	end)
	return self
end

-- ============================================================ pad and keys in a menu
local K = Enum.KeyCode
local MOVE = { [K.Up] = -1, [K.W] = -1, [K.DPadUp] = -1, [K.Down] = 1, [K.S] = 1, [K.DPadDown] = 1 }
local SIDEWAYS = { [K.Left] = -1, [K.A] = -1, [K.DPadLeft] = -1, [K.Right] = 1, [K.D] = 1, [K.DPadRight] = 1 }
local PRESS = { [K.Return] = true, [K.KeypadEnter] = true, [K.Space] = true, [K.E] = true, [K.ButtonA] = true }
local BACK = { [K.Backspace] = true, [K.ButtonB] = true }
local focus = { at = 0, seen = false, links = {} }
local function look(i, on)
	local e = focus.list and focus.list[i]
	if e and e.look then
		e:look(on)
	end
end
local function choose(i)
	look(focus.at, false)
	focus.at, focus.seen = i, true
	look(i, true)
end
local function usable(e)
	return e.enabled ~= false and e.gui.Visible
end
local function walk(by)
	local list = focus.list
	if not focus.seen then -- the first key only shows where you are
		return choose(focus.at)
	end
	local i = focus.at
	for _ = 1, #list do
		i = (i - 1 + by) % #list + 1
		if usable(list[i]) then
			return choose(i)
		end
	end
end
local function key(code)
	local list = focus.list
	local e = list[focus.at]
	if MOVE[code] then
		walk(MOVE[code])
	elseif SIDEWAYS[code] and e and e.side then
		e:side(SIDEWAYS[code])
	elseif PRESS[code] and not focus.seen then -- as with the arrows: the first key only shows where you are
		choose(focus.at)
	elseif PRESS[code] and e and e.press then
		e:press()
	elseif BACK[code] and list.back then
		list.back()
	end
end
function Ui.choose(entry)
	local i = focus.list and table.find(focus.list, entry)
	if i and usable(entry) then
		choose(i)
	end
end
function Ui.focus(list)
	look(focus.at, false)
	for _, c in focus.links do
		c:Disconnect()
	end
	table.clear(focus.links)
	focus.list, focus.at, focus.seen = list or nil, 1, false
	if not list or #list == 0 then
		focus.list = nil
		return
	end
	for i, e in list do -- it begins on the red one
		if type(e) == "table" and e.o and e.o.red and usable(e) then
			focus.at = i
			break
		end
	end
	if device == "pad" then
		choose(focus.at)
	end
	local stick, again = 0, 0
	table.insert(focus.links, UserInputService.InputBegan:Connect(function(input)
		if focus.list == list then
			key(input.KeyCode)
		end
	end))
	table.insert(focus.links, UserInputService.InputChanged:Connect(function(input)
		if focus.list ~= list then
			return
		end
		if input.KeyCode == K.Thumbstick1 then -- one step for one push, a held stick goes on
			local y, now = input.Position.Y, os.clock()
			local way = if y > 0.6 then -1 elseif y < -0.6 then 1 else 0
			if way ~= 0 and (way ~= stick or now > again) then
				again = now + (way ~= stick and 0.4 or 0.16)
				walk(way)
			end
			stick = way
		elseif input.UserInputType == Enum.UserInputType.MouseMovement and focus.seen and device == "keys" and input.Delta.Magnitude > 2 then
			look(focus.at, false) -- the mouse took over
			focus.seen = false
		end
	end))
	table.insert(focus.links, Ui.changed:Connect(function()
		if focus.list == list then
			if device == "pad" and not focus.seen then
				choose(focus.at)
			elseif device == "touch" and focus.seen then
				look(focus.at, false)
				focus.seen = false
			end
		end
	end))
end

-- ============================================================ the letters are loaded before the first word is said
task.spawn(function()
	local list = {}
	for _, f in { { "Bold" }, { "SemiBold" }, { "Medium" }, { "Regular" }, { "Regular", "Merriweather" } } do
		table.insert(list, make("TextLabel", whole, {
			Name = "Load" .. f[1], Text = "THE HIT the hit 0123", FontFace = Ui.font(f[1], f[2]), TextSize = 100, BackgroundTransparency = 1, TextTransparency = 0.99,
			Position = UDim2.fromOffset(-3000, -3000), Size = UDim2.fromOffset(900, 100),
		}))
	end
	pcall(ContentProvider.PreloadAsync, ContentProvider, list)
	local was = 0
	for _ = 1, 40 do -- 10 seconds: until then letters of a stand-in font may be on the screen. Every time their width changes everything fits itself again
		local sum = 0
		for _, l in list do
			sum += l.TextBounds.X
		end
		if sum ~= was then
			was = sum
			later()
		end
		task.wait(0.25)
	end
	for _, l in list do
		l:Destroy()
	end
end)

return Ui
