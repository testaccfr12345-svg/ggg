-- THE HIT: every word on the screen while he plays (ReplicatedStorage.HudText, client). Look (ui/final/UI_SPEC.md): what people say and write = black torn strip and Merriweather, everything else NIGHT GLASS and Oswald. Everything to read stands at one place, bottom middle, one thing at a time:
-- somebody speaks > a message on his phone > what a thing is (caption) > help > somebody mumbles to himself. A lower one waits until the higher one is through.
-- Speech comes at once, two people at most, the older line goes up. Messages are never lost: cut off too early they come again.
-- What he has to do has its own line right under that. While somebody talks it is gone (never two strips under each other) and its time stands still.
--
-- WORDS
-- T.use(data)                       the words of the part that runs: objectives, phone, captions, hints, names (what is missing: Lines.word)
-- T.say(model, who, words, stay, o) subtitle, called by Voice only. model = who speaks (Model, part, attachment) or nil, who = name shown or nil, stay = seconds
--     o = { shout, radio, phone, ghost = a memory in his head, alone = he mumbles (goes away for everything else), bark = a shout in a fight, side = Vector3: from there, who = WHO }
--     who = "YOU" is himself: no name stands before it. A name with a number or a line in it (M2_4) is nobody's name: not shown
-- T.quiet(who)                      his line was cut off, the words go too. who = the name, the model or the WHO
-- T.line(id, mark)                  a voice from a place, not from a man (goes through Voice)
-- T.objective(n, done)              number in data.objectives (or the words themselves), false = away. done = true: a line goes through the old one first. The one key word is red: "FIND THE *KEY*"
-- T.recall()                        the running one once more · T.goal() -> its words or nil
-- T.text(id)                        message on his phone (data.phone[id]). One buzz for a burst
-- T.tell(words, who, stay)          the same for words that stand nowhere in the data (who = nil: a line without a sender, like the small one under a caption)
-- T.remember(who, words) · T.buzz()      for messages that he reads on his phone (Contacts)
-- T.log() -> { { who, words } }     the last 20 messages, for the pause
-- T.caption(id)                     what he has found (data.captions[id] = { title, line }), or the title of a film (only a text)
-- T.hint(id)                        one line of data.hints[id], every time the next one
-- T.toast(words)                    small, on the right: +24
-- T.choice(list, o) -> number       yields. Two or three short answers. No answer for 12 s = 1. o.none = seconds: he may say nothing, a thin line runs out, then 0. "..." as the last one = the same, it is picked by itself after 8 s.
--     Thrown away by clear() it never comes back
-- T.keys(list, seconds)             help line { { "E", "OPEN" }, .. }: key and word. touch = other words for a finger, touch = false = not for a finger. false = away
-- NUMBERS AND SIGNS
-- T.mark(name, seconds)             red mark on a man (WHO), a mark or a thing of the map. seconds = false: away
-- T.timer(seconds, label)           counts down by Clock.now(), false = away. Another number while it runs: the figures run there, he sees it
-- T.count(key, n, of, label)        BAGS and three strokes, n = false: away · T.wave(n, of)
-- T.boss(name, model)               thin line with the life of a man (attribute Life 0..1, else his Humanoid), false = away
-- PICTURE
-- T.fade(to, seconds) black 0..1 · T.lids(to, seconds) his eyelids · T.bars(on, seconds) film bars · T.skip(on) the word SKIP, T.Skipped fires when a finger hits it
-- T.down(line | true | false)       black picture of a fall: GET UP. and one line of help
-- T.clear()                         every word is gone, the black stays as it is
-- T.reading() -> "say" "text" "caption" "goal" "hint" | nil      what stands at the reading place
local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local RS = script.Parent
local Clock = require(RS:WaitForChild("Clock"))
local Control = require(RS:WaitForChild("Control"))
local Late = require(RS:WaitForChild("Late"))
local Lines = require(RS:WaitForChild("Lines"))
local Places = require(RS:WaitForChild("Places"))
local Ui = require(RS:WaitForChild("Ui"))
local C = Ui.C
local player = Players.LocalPlayer

-- ============================================================ THE LOOK: all numbers, only here (px of the design = points on an iPhone 11, colours in Ui.C)
local LOOK = {
	-- the reading place: from the lower edge of the free area (home line) to the lower edge of the words. keys = more on a computer, least = free area ends at least so far from the glass, air = between two people, side = free of his thumbs
	low = { say = 35, goal = 3, keys = 26, least = 14, air = 3, side = 4, edge = 40 },
	stick = 152, -- so far from the left edge his left thumb moves
	thumbs = { { 124, 35, 56 }, { 196, 112, 74 }, { 280, 122, 58 } }, -- CROUCH, FIRE, BLOCK of HitHUD: right, bottom (their middle), size
	short = 355, -- lower areas make the round buttons smaller
	card = {
		-- strip = kind of Ui.strip, step = from line to line, wide = the longest line (with the name), name = before the words
		say = { strip = "say", family = "Merriweather", css = 15, step = 24, weight = "Regular", color = C.W, wide = 460, most = 62, name = { color = C.GOLD, css = 17, face = 38, gap = 9 } },
		text = { strip = "say", family = "Merriweather", css = 15, step = 24, weight = "Regular", color = C.W, wide = 460, most = 62, name = { color = C.GOLD, css = 17, face = 38, gap = 9 }, dots = ". . ." },
		ghost = { strip = "say", family = "Merriweather", css = 15, step = 24, weight = "Regular", color = Color3.fromRGB(184, 177, 164), wide = 460, most = 62 }, -- a voice only he hears: no name, a little darker
		goal = { strip = "goal", css = 15, weight = "SemiBold", color = C.W, wide = 372, caps = true, space = 1.2 },
		hint = { strip = "glass", css = 17, step = 24, weight = "Regular", color = C.W, wide = 372 },
		caption = { strip = "glass", css = 21, weight = "SemiBold", color = C.W, wide = 372, caps = true, under = { css = 14, weight = "Regular", family = "Merriweather", color = C.LABEL, gap = 0 } },
		film = { css = 54, weight = "SemiBold", color = C.W, wide = 800, caps = true, line = { 220, 13, 4 } },
	},
	dots = { first = 0.7, next = 0.35, out = 0.08 }, -- UNKNOWN writes: seconds before the first message and before the next one
	back = { words = 0.42, line = 0.4, seconds = 0.2 }, -- what he has to do while somebody talks
	size = { small = 0.85, normal = 1, large = 1.3 }, -- setting SUBTITLES
	-- in, out = seconds of the fade
	fade = { say = { 0.08, 0.08 }, text = { 0.08, 0.08 }, goal = { 0.24, 0.4 }, hint = { 0.2, 0.2 }, caption = { 0.2, 0.25 }, film = { 0.8, 0.8 }, cut = 0, hud = 0.15 },
	tick = { h = 2, over = 5, clear = 0.05, words = 0.5, draw = 0.35, hold = 0.35, off = 0.25 }, -- line through what is done: over = longer than the words on both sides
	toast = { right = 26, top = 66, css = 20, weight = "SemiBold", space = 1, stay = 1.6, least = 0.7 },
	count = { right = 26, top = 66, css = 18, weight = "SemiBold", space = 1, stroke = { 22, 2.5 }, gap = 4, line = 4, clear = 0.7, most = 6, stay = 3 },
	mark = { w = 32, h = 15, css = 21, weight = "SemiBold", up = 1.2, edge = 64, right = { 70, 140 }, words = { 330, 178 }, metre = 0.3, near = 1, gone = 7, show = 0.2, hide = 0.3 }, -- up = studs over a head, metre = metres in a stud, near = metres
	timer = { top = 12, css = 34, weight = "Bold", cell = 19, colon = 10, line = 1, clear = 0.65, gap = 1, red = 30, run = 0.9, label = { css = 12, weight = "SemiBold", space = 2 } },
	boss = { top = 8, css = 30, weight = "SemiBold", w = 322, h = 8, under = -5, gap = 5, loss = 0.5, below = 66, parts = { VARGO = 3 } },
	wave = { css = 26, weight = "SemiBold", space = 3, stay = 2.6 },
	keys = { css = 15, weight = "SemiBold", space = 1, right = 48, box = 20, letter = 13, gap = 8, apart = 18, stay = 6 },
	choice = { css = 18, step = 25, weight = "Medium", left = 0.52, high = 44, down = 7, middle = 0.5894, clear = 0.2, lit = 3, finger = 40, least = 200, key = 20, go = 0.16, hold = 0.3, wait = 12, quiet = 8, line = { 2, 9, 220 } }, -- down = from the top of a row to its words, line = high, under the last row, wide
	skip = { css = 21, weight = "SemiBold", space = 2, right = 14, top = 14, w = 96, h = 44 },
	down = { css = 64, line = { css = 18, weight = "Regular", gap = 14, wide = 520 } },
	bars = 2.2, -- wide : high of the film
	goal = { x = 48, y = 58, icon = 44, gap = 8, css = 22, small = 14 }, -- top left: the gold thing, a big word, a small line
	lash = 0.12, -- the soft edge of an eyelid, part of the height
}
-- ============================================================ THE RULES of the reading place
local KIND = { -- rank, least = seconds it stays before something of a higher rank may take the place, wait = seconds it waits at most, then: lost, or (keep) it stands above the speech, scene = also in a film
	text = { rank = 5, least = 1.2, wait = 6, keep = true },
	caption = { rank = 4, least = 1.8, wait = 4, scene = true },
	film = { rank = 4, least = 2, wait = 4, scene = true },
	hint = { rank = 2, least = 1.2, wait = 6 },
}
local AIR = { say = 0.5, other = 0.15 } -- seconds of nothing after speech before something else comes, and between two other things
local SLOW = 0 -- so fast runs the time of what he has to do while somebody talks
local STAY = { goal = 10, recall = 6, caption = 3.5, film = 3.2, hint = 4.5 }
local LETTERS = 17 -- nobody reads faster than so many letters a second
local FAR = { calm = 48, shout = 120 } -- studs: from there on his words are not shown
local BURST = 5 -- seconds without a message: the next one buzzes again
local KEEP = 20 -- messages for the pause

local T = {}
T.Skipped = Instance.new("BindableEvent")
local NONE = {}
local data = NONE

local function word(kind, id) -- out of the part that runs
	local t = data[kind]
	if t and t[id] ~= nil then
		return t[id]
	end
	return Lines.word(kind, id)
end
local function letters(words)
	return utf8.len(words) or #words
end
local function sound(name)
	if Late.has("Mix", "at") then
		pcall(Late.get("Mix").at, nil, name)
	end
end
local setting = { subs = "normal", names = true }
local function big()
	return LOOK.size[setting.subs] or 1
end

-- ============================================================ the pictures they lie in
local screen = Ui.gui("HudText", 6, "full")
local function group(name, parent)
	local f = Instance.new("Frame")
	f.Name, f.BackgroundTransparency, f.Size = name, 1, UDim2.fromScale(1, 1)
	f.Parent = parent
	return f
end
local talk = group("Talk", screen) -- also there in a film
local play = group("Play", screen) -- only while the HUD is his
local reposition = {} -- functions: the screen is another one
local function each(fn)
	table.insert(reposition, fn)
	return fn
end
Ui.changed:Connect(function()
	for _, fn in reposition do
		fn()
	end
end)
local function round(n)
	return math.floor(n + 0.5)
end
local function room(top) -- half of the width that is free around the middle, for letters that reach so many points up from the lower edge of the free area
	local W, H = Ui.screen()
	local L, _, R, B = Ui.safe()
	if not Ui.touch() or top <= 0 then
		return W / 2 - Ui.px(LOOK.low.edge)
	end
	local low = math.min(1, (H - B) / LOOK.short)
	local half = W / 2 - L - LOOK.stick * low
	for _, b in LOOK.thumbs do -- round buttons: only what the circle takes away at this height
		local r, up = b[3] / 2 * low, b[2] * low - top
		if up < r then
			half = math.min(half, W / 2 - R - b[1] * low - math.sqrt(r * r - math.max(up, 0) ^ 2))
		end
	end
	return half - LOOK.low.side
end
local function filmBar() -- the lower bar of a film: the words stand above it
	local frame = player.PlayerGui:FindFirstChild("SceneFrame")
	local low = frame and frame.Enabled and frame:FindFirstChild("Low")
	return low and low.Visible and low.AbsoluteSize.Y or 0
end
local function base(what) -- points from the lower edge of the screen to the lowest line of words: "say" or "goal"
	local _, _, _, B = Ui.safe()
	local low = LOOK.low
	return math.max(math.max(B, Ui.px(low.least)) + Ui.px(low[what] + (Ui.touch() and 0 or low.keys)), filmBar() + Ui.px(low.least))
end
-- ============================================================ a card: one thing to read. A strip (or only the words), a name before it, a second line under it
local Card = {}
Card.__index = Card
local function frame(parent, name)
	local f = Instance.new("Frame")
	f.Name, f.BackgroundTransparency, f.BorderSizePixel = name, 1, 0
	f.Parent = parent
	return f
end
function Card:fit() -- the parts beside each other, the strip around them
	if not self.ready then
		return
	end
	local look = self.look
	local w, h = self.words.width, self.words.height
	if self.name then
		local x, on = 0, self.name.words ~= ""
		local n = self.look.name
		local face = on and self.face and not self.face.empty and Ui.px(n.face * self.scale) or 0
		if self.face then
			self.face.gui.Visible = face > 0
			self.face.gui.Size, self.face.gui.Position = UDim2.fromOffset(face, face), UDim2.fromOffset(0, round((h - face) / 2) - Ui.px(1))
		end
		if on then -- his gold face, his name, one line
			x = face > 0 and face + Ui.px(7) or 0
			self.name.gui.Position = UDim2.fromOffset(x, round((h - self.name.height) / 2))
			x += self.name.width + Ui.px(n.gap)
		end
		self.words.gui.Position = UDim2.fromOffset(x, 0)
		if self.dots then
			self.dots.gui.Position = UDim2.fromOffset(x, 0)
		end
		w += x
	elseif self.under then
		local title, on = self.words.words ~= "", self.under.words ~= ""
		self.words.gui.Visible, self.under.gui.Visible = title, on
		if not title then
			w, h = 0, 0
		end
		if on then
			local wide, gap = math.max(w, self.under.width), title and Ui.px(look.under.gap) or 0
			self.words.gui.Position = UDim2.fromOffset(round((wide - w) / 2), 0)
			self.under.gui.Position = UDim2.fromOffset(round((wide - self.under.width) / 2), h + gap)
			w, h = wide, h + gap + self.under.height
		else
			self.words.gui.Position = UDim2.fromOffset(0, 0)
		end
	end
	self.w, self.h = w, h
	if self.strip then
		self.strip:fit(w, h)
	else
		self.root.Size = UDim2.fromOffset(w, h)
	end
	if self.paint then
		local l = look.line
		self.paint.Position, self.paint.Size = UDim2.new(0.5, 0, 1, Ui.px(l[3])), UDim2.fromOffset(Ui.px(l[1]), Ui.px(l[2]))
	end
	if self.stroke then
		local a = LOOK.tick
		self.stroke.Position = UDim2.fromOffset(-Ui.px(a.over), round((Ui.base(look.css, look.step) - look.css * 0.405) * Ui.k()))
		self.stroke.Size = UDim2.fromOffset(self.stroke.Size.X.Offset > 0 and w + 2 * Ui.px(a.over) or 0, Ui.px(a.h))
	end
	if self.moved then
		self.moved()
	end
end
function Card:wrap() -- how long a line may be here
	local look = self.look
	local k, scale = Ui.k(), self.scale or 1
	local function limit(lines) -- the higher the words reach, the nearer are the buttons
		local top = self.kind == "film" and 0 or Ui.px(LOOK.low.say + (look.css * 1.06 + (lines - 1) * (look.step or look.css * 1.482)) * scale)
		local ends = lines == 1 and self.strip and self.strip.look.out * 1.2 or 0 -- torn ends do not lie under CROUCH. The upper corner of two lines may touch FIRE, words never do
		local px = math.min(look.wide * math.max(1, scale), room(top) * 2 / k - ends)
		if self.name and self.name.words ~= "" then
			px -= self.name.width / k + (self.look.name.gap + self.look.name.face + 7) * scale
		end
		return math.max(80, math.floor(px))
	end
	self.one = limit(1)
	self.words:wrap(self.one)
	if self.words.rows > 1 then
		self.words:wrap(limit(2))
	end
	if self.under then
		self.under:wrap(limit(2))
	end
	if self.name and self.name.words ~= "" then -- too long, so the words got smaller: the name does too
		self.name:size(look.name.css * self.words.real / look.css)
	end
end
function Card:set(words, name, o)
	self.ready, self.parts = false, nil
	o = o or NONE
	local look = self.look
	local scale = o.scale or 1
	if self.strip then
		self.strip:fresh(scale)
	end
	if scale ~= self.scale then
		self.scale = scale
		self.words.o.line = look.step and look.step * scale
		self.words:size(look.css * scale)
	end
	if self.name then
		self.name:set(name or "")
		if o.face then
			self.face:set(o.face)
		end
		self.name.gui.Visible = (name or "") ~= ""
	end
	if self.under then
		self.under:set(o.under or "")
	end
	if self.stroke then
		self.stroke.Size = UDim2.fromOffset(0, Ui.px(LOOK.tick.h))
	end
	self.words:set(words)
	self:wrap()
	self.ready = true
	self:fit()
end
local function card(kind)
	local look = LOOK.card[kind]
	local self = setmetatable({ kind = kind, look = look, w = 0, h = 0, scale = 1 }, Card)
	if look.strip then
		self.strip = Ui.strip(talk, look.strip)
		self.root = self.strip.gui
	else
		self.root = frame(talk, "Words_" .. kind)
	end
	self.root.Name = "Card_" .. kind
	self.root.AnchorPoint = Vector2.new(0.5, 1)
	self.root.Visible = false
	local function sized()
		self:fit()
	end
	if look.name then
		self.face = Ui.gold(self.root, nil, look.name.face)
		self.face.empty = true
		self.name = Ui.text(self.root, { text = "", css = look.name.css, color = look.name.color, caps = true, sized = sized, name = "Who" })
	end
	self.words = Ui.text(self.root, {
		text = "", family = look.family, most = look.most, css = look.css, line = look.step, weight = look.weight, color = look.color, caps = look.caps, space = look.space, wrap = look.wide, lines = 2, even = true, rich = true, shadow = look.shadow,
		align = look.name and "left" or "center", sized = sized, name = "Words",
	})
	if look.dots then
		self.dots = Ui.text(self.root, { text = look.dots, family = look.family, css = look.css, line = look.step, weight = look.weight, color = look.color, name = "Dots" })
		self.dots.gui.Visible = false
	end
	if look.under then
		local u = look.under
		self.under = Ui.text(self.root, { text = "", css = u.css, weight = u.weight, family = u.family, color = u.color, wrap = look.wide, lines = 2, shadow = look.shadow, align = "center", sized = sized, name = "Under" })
	end
	if look.line then
		self.paint = Ui.paint(self.root, "Line", 0, 0, 0, 0, { Name = "Paint", AnchorPoint = Vector2.new(0.5, 0) })
	end
	if kind == "goal" then
		self.stroke = frame(self.root, "Done")
		self.stroke.BackgroundColor3, self.stroke.BackgroundTransparency, self.stroke.ZIndex = C.W, LOOK.tick.clear, 5
	end
	self.ready = true
	return self
end
local cards = {} -- kind -> all we made
local function free(kind) -- one that nobody sees any more
	cards[kind] = cards[kind] or {}
	for _, c in cards[kind] do
		if not c.busy then
			c.busy = true
			return c
		end
	end
	local c = card(kind)
	c.busy = true
	table.insert(cards[kind], c)
	return c
end
local function away(c, seconds)
	Ui.hide(c.root, seconds, function()
		c.busy = false
	end)
end

-- ===== the owner: ALWAYS ONE LINE. A sentence that is too long comes in parts, one after the other, cut at a comma or a full stop
function Card:pieces(words)
	local look = self.look
	local function fits(text)
		return #text <= look.most and Ui.width(text, look.css * (self.scale or 1), look.weight, 0, look.family) <= self.one
	end
	local function pack(bits, most) -- as many as fit beside each other
		local out, part = {}, ""
		for _, bit in bits do
			local both = part == "" and bit or part .. " " .. bit
			if part == "" or #both <= most and fits(both) then
				part = both
			else
				table.insert(out, part)
				part = bit
			end
		end
		table.insert(out, part)
		return out
	end
	local bits, clause = {}, {}
	local function close() -- a clause that is too long is cut into even halves or thirds, no lonely last word
		if #clause == 0 then
			return
		end
		local whole = table.concat(clause, " ")
		if fits(whole) then
			table.insert(bits, whole)
		else
			local n = #pack(clause, #whole)
			local most = math.ceil(#whole / n)
			while most < #whole and #pack(clause, most) > n do
				most += 1
			end
			for _, x in pack(clause, most) do
				table.insert(bits, x)
			end
		end
		clause = {}
	end
	for word in string.gmatch(words, "%S+") do
		table.insert(clause, word)
		if string.find(word, "[%.,%?!;:]$") or string.find(word, "…$") then
			close()
		end
	end
	close()
	local out = pack(bits, math.huge)
	return out
end
function Card:say(words, name, o, from, till) -- each part as long as its share of the voice
	self:set(words, name, o)
	if not self.one then
		return
	end
	local list = self:pieces(words)
	if #list < 2 then
		return
	end
	local total, done, rest = 0, 0, {}
	for _, x in list do
		total += #x
	end
	for i = 2, #list do
		done += #list[i - 1]
		table.insert(rest, { words = list[i], at = from + (till - from) * done / total })
	end
	self:set(list[1], name, o)
	self.parts, self.partName, self.partO = rest, name, o
end
function Card:nextPart(t)
	local rest = self.parts
	if rest and rest[1] and t >= rest[1].at then
		local x = table.remove(rest, 1)
		self:set(x.words, self.partName, self.partO)
		self.parts = rest
	end
end

-- ============================================================ the reading place: who stands where
local rows = {} -- people who speak right now, the newest first (lowest)
local now = nil -- what else stands there: { kind, card, from, till, item }
local queue = {} -- what waits
local restAt = -9 -- until then nothing new
local top, topMoved = 0, nil -- points from the lower edge of the screen to the upper edge of all that; the help line for fingers stands above it
local raised = false -- a phone or a paper is up: the speech stands at the top of the screen, one strip only
local function stack() -- from the bottom up. What is there already moves only when somebody new needs the place under it
	local y = base("say")
	local air = Ui.px(LOOK.low.air)
	local function put(c)
		local out = NONE -- glass to glass
		if c.y ~= y then
			c.y = y
			c.root.Position = UDim2.new(0.5, 0, 1, -y)
		end
		y += c.h + Ui.px(out[2] or 0) + Ui.px(out[4] or 0) + air
	end
	if raised then
		local c = rows[1] and rows[1].card or now and now.card
		local _, H = Ui.screen()
		local _, up = Ui.safe()
		for _, list in cards do
			for _, o in list do
				if o.busy and o ~= c and (now and o == now.card or o == (rows[2] and rows[2].card)) then
					o.y, o.root.Position = nil, UDim2.new(0.5, 0, 0, -1000)
				end
			end
		end
		if c then
			local out = NONE
			local at = math.max(up, Ui.px(8)) + c.h + Ui.px(out[2] or 0) -- its lower edge, from the top
			c.y = H - at
			c.root.Position = UDim2.new(0.5, 0, 1, -c.y)
		end
		if y ~= top then
			top = y
			if topMoved then
				topMoved()
			end
		end
		return
	end
	for _, r in rows do
		put(r.card)
	end
	if now then
		if now.over then -- it stands above the people who speak and does not come down again
			y = math.max(y, now.up or 0)
			now.up = y
		end
		put(now.card)
	end
	if y ~= top then
		top = y
		if topMoved then
			topMoved()
		end
	end
end
local function restack()
	for _, r in rows do
		r.card.y = nil
	end
	if now then
		now.card.y = nil
	end
	stack()
end
function T.raise(on) -- Held says it every frame
	on = on and true or false
	if on ~= raised then
		raised = on
		restack()
	end
end
each(function()
	if now then
		now.up = nil
	end
	for _, list in cards do
		for _, c in list do
			if c.busy then
				c:wrap()
				c:fit()
			end
		end
	end
	restack()
end)

-- ===== speech
local spoke = -9 -- when the last word of a story line was over
local buzzed = -99 -- when the last message came
local function position(from) -- where a voice comes from right now
	if typeof(from) == "Vector3" then
		return from
	elseif typeof(from) ~= "Instance" or not from:IsDescendantOf(workspace) then
		return nil
	elseif from:IsA("Attachment") then
		return from.WorldPosition
	elseif from:IsA("BasePart") then
		return from.Position
	end
	local head = from:FindFirstChild("Head") or from.PrimaryPart or from:FindFirstChildWhichIsA("BasePart", true)
	return head and head.Position
end
local function sideOf(p) -- "left" or "right": he can not see who speaks
	local cam = workspace.CurrentCamera
	local q = cam.CFrame:PointToObjectSpace(p)
	local W, H = Ui.screen()
	local f = H / 2 / math.tan(math.rad(cam.FieldOfView) / 2)
	if q.Z < -0.5 and math.abs(q.X / q.Z) * f < W / 2 and math.abs(q.Y / q.Z) * f < H / 2 then
		return nil
	end
	return q.X < 0 and "left" or "right"
end
local function drop(r, seconds) -- a line goes
	local i = table.find(rows, r)
	if i then
		table.remove(rows, i)
		if not r.quiet then
			spoke = Clock.now()
		end
		if r.shown then
			away(r.card, seconds)
		else
			r.card.busy = false
		end
	end
end
local function hear(r) -- near enough, and on which side
	local p = r.from and position(r.from)
	local shown, side = true, nil
	if p then
		local d = (p - workspace.CurrentCamera.CFrame.Position).Magnitude
		shown = r.side ~= nil or d < r.far + (r.shown and 3 or 0)
		side = d > 4 and sideOf(p) or nil
	end
	if side ~= r.edge and r.card.strip then
		r.edge = side
		r.card.strip:side(side, r.shout)
	end
	if shown ~= r.shown then
		r.shown = shown
		if shown then
			Ui.show(r.card.root, LOOK.fade.say[1])
		else
			Ui.hide(r.card.root, LOOK.fade.say[2])
		end
	end
end
local LOWER = { ["Á"] = "á", ["É"] = "é", ["Í"] = "í", ["Ó"] = "ó", ["Ú"] = "ú", ["Ü"] = "ü", ["Ñ"] = "ñ" }
local names = {} -- RED CAP -> Red Cap
local function normal(who) -- the data writes names in capitals, on the screen they are normal words
	local said = names[who]
	if not said then
		said = who
		if string.upper(who) == who then
			said = string.gsub(who, "(%S)(%S*)", function(first, rest)
				return first .. string.gsub(string.lower(rest), "[\195][\128-\191]", LOWER)
			end)
		end
		names[who] = said
	end
	return said
end
local function called(who) -- M2_4 is a number, no name
	who = who and tostring(who) or ""
	if not setting.names or who == "" or who == "YOU" or string.find(who, "[%d_]") then
		return nil
	end
	return normal(who)
end
local cut -- further down: something else gives the place away
function T.say(model, who, words, stay, o)
	o = o or NONE
	words = tostring(words or "")
	if setting.subs == "off" or words == "" then
		return
	end
	local own = who == "YOU" or o.who == "YOU"
	local ghost = o.ghost and not own
	local quiet = o.alone or o.bark or false -- not important enough to keep other things waiting
	if o.alone and (#rows > 0 or now) or o.bark and now and now.kind ~= "hint" then
		return
	end
	local key = model or who or "?"
	-- never two strips: only the more important one. A story line, then a shout, then a shout said low, then a mumble
	local rank = o.alone and 0 or o.bark and (o.shout and 2 or 1) or 3
	local old = rows[1]
	if old then
		if old.shown and old.rank > rank and old.key ~= key then
			return
		end
		drop(old, LOOK.fade.cut)
	end
	if now and not now.over then
		cut()
	end
	local c = free(ghost and "ghost" or "say")
	local t = Clock.now()
	local till = t + math.max(stay or 0, 0.4 + letters(words) / LETTERS)
	c:say(words, not ghost and not own and called(who) or nil, { scale = big(), face = who }, t, till)
	local r = {
		rank = rank, key = key, who = who, id = o.who, model = model, card = c, quiet = quiet, alone = o.alone, from = not ghost and not o.radio and not o.phone and not own and (o.side or model) or nil, side = o.side,
		shout = o.shout, far = o.shout and FAR.shout or FAR.calm, till = till, shown = nil, next = 0,
	}
	c.moved = nil
	table.insert(rows, 1, r)
	if c.strip then
		c.strip:side(nil)
	end
	hear(r)
	if not r.shown then
		c.root.Visible = false
	end
	restack()
	c.moved = function()
		if c.busy then
			restack()
		end
	end
end
function T.quiet(who)
	if who == nil then
		return
	end
	for i = #rows, 1, -1 do
		local r = rows[i]
		if r.model == who or r.who == who or r.id == who or typeof(r.model) == "Instance" and r.model:GetAttribute("Who") == who then
			drop(r, LOOK.fade.cut)
		end
	end
end
function T.line(id, mark)
	local cf = mark and mark ~= "radio" and mark ~= "phone" and Places.mark(mark)
	local voice = Late.get("Voice")
	if cf then
		local a = Instance.new("Attachment")
		a.Name, a.Parent, a.WorldPosition = "Line_" .. tostring(id), workspace.Terrain, cf.Position + Vector3.new(0, 4, 0)
		task.delay(20, a.Destroy, a)
		voice.play(id, a)
	else
		voice.play(id, mark or "radio")
	end
end

-- ===== everything else that is read, one after the other
local function held() -- he holds a phone or a paper before his eyes
	return Late.has("Held", "up") and Late.get("Held").up()
end
local function allowed(kind)
	local up = held() -- he reads already: only what comes in on that phone
	if KIND[kind].scene then
		return not (up and kind == "caption") -- it would lie over the first lines of his paper: it comes when he puts it away
	elseif not Control.free("hud") then
		return false
	end
	return not up or up == "phone" and kind == "text"
end
local function insert(item) -- the same thing twice is once
	item.asked = Clock.now()
	for i = #queue, 1, -1 do
		if queue[i].kind == item.kind and (item.only or queue[i].id ~= nil and queue[i].id == item.id) then
			table.remove(queue, i)
		end
	end
	table.insert(queue, item)
end
local function finish(seconds) -- what stands there goes
	local n = now
	if n then
		now = nil
		away(n.card, seconds or LOOK.fade[n.kind][2])
		n.card.moved = nil
		restAt = Clock.now() + (seconds or LOOK.fade[n.kind][2]) + AIR.other
	end
	return n
end
function cut() -- somebody more important wants the place: what he could not read yet comes again
	local n = now
	if not n then
		return
	end
	local t = Clock.now()
	local seen, whole = t - n.from, n.till - n.from
	finish(LOOK.fade.cut)
	restAt = t + 0.08
	if (KIND[n.kind].keep or n.kind == "caption" and held()) and n.item.words and seen < whole * 0.6 and not n.item.again then -- (a goal that only goes away has no new words)
		n.item.again, n.item.asked = true, t
		table.insert(queue, 1, n.item)
	end
end
local function show(item, over) -- over = above the people who speak
	local kind = item.kind
	local t = Clock.now()
	local c = free(kind)
	now = { kind = kind, card = c, from = t, item = item, over = over }
	local scale = kind == "text" and math.max(1, big()) or 1
	now.till = t + math.max(item.stay, 0.8 + letters(item.words) / LETTERS)
	if kind == "text" then
		c:say(item.words, item.name and normal(item.name), { scale = scale }, t, now.till)
	else
		c:set(item.words, item.name and normal(item.name), { under = item.under, scale = scale })
	end
	if c.dots then
		local wait = item.dots and not item.again and (t - buzzed > BURST and LOOK.dots.first or LOOK.dots.next) or 0
		c.dots.gui.Visible = wait > 0
		if wait > 0 then -- somebody writes: the glass is there, then his words
			Ui.show(c.dots, 0)
			Ui.hide(c.words, 0)
			now.writes = t + wait
			now.till += wait
		else
			Ui.show(c.words, 0)
		end
	end
	c.moved = nil
	c.y = nil
	stack()
	c.moved = restack
	Ui.show(c.root, LOOK.fade[kind][1])
	if item.shown then
		item.shown()
	end
end
local function pick(t) -- the next one: the highest rank, among equals who came first
	local best
	for _, item in queue do
		if allowed(item.kind) and (not best or KIND[item.kind].rank > KIND[best.kind].rank) then
			best = item
		end
	end
	return best, best and t - best.asked
end
local function read(t)
	if now then
		if now.writes and t >= now.writes then
			now.writes = nil
			Ui.hide(now.card.dots, LOOK.dots.out)
			Ui.show(now.card.words, LOOK.fade.text[1])
		end
		if t >= now.till then
			finish()
		elseif not allowed(now.kind) then
			cut()
		end
	end
	if #queue == 0 then
		return
	end
	for i = #queue, 1, -1 do -- waited too long
		local item = queue[i]
		if item.kind == "caption" and held() then
			item.asked = t -- what a thing is waits until he has read
		elseif not KIND[item.kind].keep and t - item.asked > KIND[item.kind].wait then
			table.remove(queue, i)
		end
	end
	local item, waited = pick(t)
	if not item then
		return
	end
	if now then -- only something higher takes the place of what is there, or the next message of the same burst
		local mine, his = KIND[now.kind], KIND[item.kind]
		if his.rank < mine.rank or his.rank == mine.rank and item.kind ~= "text" or t - now.from < mine.least + (now.writes and now.writes - now.from or 0) then
			return
		end
		if his.rank == mine.rank then
			finish(LOOK.fade.cut)
			restAt = t + 0.08
		else
			cut()
		end
	end
	local talking = false
	for _, r in rows do
		talking = talking or not r.quiet and r.shown
	end
	local over = talking or t - spoke < AIR.say
	if t < restAt or over and (waited < KIND[item.kind].wait or not KIND[item.kind].keep) then
		return
	end
	for i = #rows, 1, -1 do -- a shout or somebody who mumbles makes room
		if rows[i].quiet then
			drop(rows[i], LOOK.fade.cut)
		end
	end
	table.remove(queue, table.find(queue, item))
	show(item, over)
end

-- ===== what he has to do: a line of its own, under the people who speak
local goal -- the words of the running one
local duty -- what stands there: { card, words, left = seconds, from, old = true (a line goes through it), step, back }
local due -- what comes next: { words, left }
local dutyAt = -9 -- until then nothing new
local function objective(n)
	if n == nil or n == false then
		return nil
	end
	return type(n) == "string" and n or word("objectives", n) or word("objectives", tostring(n)) or nil
end
local function placeDuty()
	if duty then
		duty.card.root.Position = UDim2.new(0.5, 0, 1, -base("goal"))
	end
end
each(placeDuty)
local function dutyBack(on, seconds) -- somebody talks: it steps back
	local d = duty
	d.back = on
	local a = LOOK.back
	Ui.show(d.card.words, seconds or a.seconds, (on and a.words or 1) * (d.old and LOOK.tick.words or 1))
	d.card.strip:light(on and a.line or 1, seconds or a.seconds)
	Ui.show(d.card.root, seconds or a.seconds, on and 0 or 1) -- the owner: never two strips under each other. It is gone while somebody talks and comes back
end
local function dutyOff(seconds)
	local d = duty
	if d then
		duty = nil
		away(d.card, seconds)
		dutyAt = Clock.now() + seconds + 0.05
	end
end
local function dutyOn(words, left, busy)
	local c = free("goal")
	c:set(words)
	c.moved = nil
	duty = { card = c, words = words, left = left, from = Clock.now() }
	placeDuty()
	dutyBack(busy, 0)
	if not busy then
		Ui.show(c.root, LOOK.fade.goal[1])
	end
end
local function strike(d) -- it is done
	d.old, d.step, d.left = true, d.from + LOOK.fade.goal[1], math.huge
end
local function dutyStep(t, dt)
	local may = Control.free("hud") and not (Late.has("Held", "up") and Late.get("Held").up())
	local busy = now ~= nil and now.kind ~= "film"
	for _, r in rows do
		busy = busy or r.shown == true
	end
	local d = duty
	if d and not may then -- a film, a paper before his eyes: it comes back for a moment afterwards
		if not d.old and not due and d.words == goal then
			due = { words = d.words, left = math.max(d.left, STAY.recall / 2) }
		end
		dutyOff(LOOK.fade.hud)
	elseif d then
		if busy ~= d.back then
			dutyBack(busy)
		end
		if d.step and t >= d.step then
			d.step, d.left = nil, LOOK.tick.draw + LOOK.tick.hold
			TweenService:Create(d.card.stroke, TweenInfo.new(LOOK.tick.draw, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut), { Size = UDim2.fromOffset(d.card.w + 2 * Ui.px(LOOK.tick.over), Ui.px(LOOK.tick.h)) }):Play()
			dutyBack(busy, LOOK.tick.draw)
		end
		d.left -= busy and not d.old and dt * SLOW or dt
		if d.left <= 0 then
			dutyOff(d.old and LOOK.tick.off or LOOK.fade.goal[2])
		end
	elseif due and may and t >= dutyAt then
		local x = due
		due = nil
		dutyOn(x.words, x.left, busy)
	end
end
local struck = false -- the running one was done, not only replaced
function T.objective(n, done)
	local new = objective(n)
	if n and not new then
		warn("HudText: no objective " .. tostring(n))
	end
	struck = done == true and goal ~= nil and goal ~= new
	goal = new
end
-- ===== the corner: a gold picture of the thing, a big word, a small line. "THE KEY|Tito has it.|keys" in data.objectives
local function split(words)
	local a, b, c = string.match(words or "", "^([^|]*)|?([^|]*)|?([^|]*)$")
	return string.gsub(a or "", "%*", ""), b or "", c or ""
end
task.defer(function()
	local l = LOOK.goal
	local x = frame(play, "Goal")
	x.Visible = false
	local thing = Ui.gold(x, nil, l.icon)
	thing.gui.AnchorPoint = Vector2.new(0.5, 0.5)
	local arrow = Ui.paint(x, "Mark", 0, 0, 0, 0, { Name = "Arrow", AnchorPoint = Vector2.new(0.5, 0.5), Rotation = -90 })
	local one = Ui.text(x, { text = " ", css = l.css, color = C.W, caps = true, shadow = true, name = "Big" })
	local two = Ui.text(x, { text = " ", css = l.small, weight = "Regular", color = C.LABEL, shadow = true, name = "Small" })
	local stroke = Ui.paint(x, "Line", 0, 0, 0, 0, { Name = "Done", ZIndex = 5, Visible = false })
	local grow = Instance.new("UIScale")
	grow.Parent = thing.gui
	local function place()
		local n = Ui.px(l.icon)
		local L = Ui.safe()
		x.Position, x.Size = UDim2.fromOffset(math.max(Ui.px(l.x), L + Ui.px(10)), Ui.px(l.y)), UDim2.fromOffset(Ui.px(260), n)
		thing.gui.Position, arrow.Position, arrow.Size = UDim2.fromOffset(n / 2, n / 2), UDim2.fromOffset(n / 2, n / 2), UDim2.fromOffset(round(n * 0.62), round(n * 0.62))
		one.gui.Position = UDim2.fromOffset(n + Ui.px(l.gap), Ui.px(2))
		two.gui.Position = UDim2.fromOffset(n + Ui.px(l.gap), Ui.px(24))
		stroke.Position, stroke.Size = UDim2.fromOffset(n + Ui.px(l.gap) - Ui.px(4), Ui.px(10)), UDim2.fromOffset(one.width + Ui.px(14), Ui.px(9))
	end
	each(place)
	place()
	local was, small, metres = nil, "", nil
	local hid = false -- a phone or a paper is before his eyes: no word lies on it
	local function come(words)
		local big_, line, icon = split(words)
		small, metres = line, nil
		one:set(big_)
		two:set(line)
		thing:set(icon ~= "" and icon or "none")
		arrow.Visible, thing.gui.Visible = thing.empty == true, thing.empty ~= true
		if icon ~= "" and Ui.image("P_Obj_" .. string.lower(icon), true) ~= "" then
			arrow.Visible, thing.gui.Visible = false, true
		end
		stroke.Visible = false
		place()
		sound("ui_goal")
		grow.Scale = 0.6
		Ui.show(x, 0.25)
		TweenService:Create(grow, TweenInfo.new(0.4, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play()
		for i, t in { one, two } do -- the words slide out from behind the picture
			local home = t.gui.Position
			t.gui.Position = home - UDim2.fromOffset(Ui.px(16), 0)
			TweenService:Create(t.gui, TweenInfo.new(0.32, Enum.EasingStyle.Quint, Enum.EasingDirection.Out, 0, false, i * 0.05), { Position = home }):Play()
		end
	end
	while true do
		if goal ~= was then
			local old = was
			was = goal
			if old and x.Visible then
				if struck then -- done: a stroke through it, then the next one
					struck = false
					stroke.Visible = true
					Ui.sweep(stroke, 0.3)
					sound("pencil_line")
					task.wait(0.75)
				end
				Ui.hide(x, 0.18)
				task.wait(0.2)
			end
			if goal and goal == was then
				hid = false
				come(goal)
			end
		end
		if goal and hid ~= (held() ~= false) then
			hid = not hid
			local change = hid and Ui.hide or Ui.show
			change(x, 0.18)
		end
		if x.Visible and small ~= "" then -- how far it still is
			local at = workspace:GetAttribute("LootAt") or workspace:GetAttribute("WayAt")
			local m = at and round((at - workspace.CurrentCamera.CFrame.Position).Magnitude * LOOK.mark.metre)
			if m ~= metres then
				metres = m
				two:set(m and m > 1 and small .. " " .. m .. " m" or small)
			end
		end
		task.wait(0.1)
	end
end)
function T.goal()
	return goal and (string.gsub(string.match(goal, "^[^|]*"), "%*", "")) or nil
end
function T.isGoal(n) -- is this one on
	return goal ~= nil and goal == objective(n)
end
function T.recall() -- it stands in the corner all the time
end

-- ===== his phone in the pocket
local log = {}
function T.remember(who, words) -- a message he reads on his phone: it stands among the last ones of the pause
	table.insert(log, { who, words })
	if #log > KEEP then
		table.remove(log, 1)
	end
end
function T.buzz() -- something came in: one buzz for a burst
	local t = Clock.now()
	if t - buzzed > BURST then
		sound("phone_buzz")
	end
	buzzed = t
end
function T.text(id)
	local m = Lines.phone(id)
	if not m then
		warn("HudText: no message " .. tostring(id))
		return
	end
	table.insert(log, { m.who, m.text })
	if #log > KEEP then
		table.remove(log, 1)
	end
	insert({ kind = "text", id = id, name = m.who, words = m.text, stay = m.stay, dots = m.who ~= "YOU", shown = function()
		local t = Clock.now()
		if m.who ~= "YOU" then
			if t - buzzed > BURST then
				sound("phone_buzz")
			else
				Ui.tick()
			end
		end
		buzzed = t
	end })
end
function T.tell(words, who, stay)
	words = tostring(words or "")
	if words == "" then
		return
	elseif who then
		table.insert(log, { who, words })
		if #log > KEEP then
			table.remove(log, 1)
		end
		insert({ kind = "text", name = who, words = words, stay = stay or 3 })
	else
		insert({ kind = "caption", words = "", under = words, stay = stay or STAY.caption })
	end
end
function T.log()
	return log
end

function T.caption(id, stay) -- stay = seconds of a title that has to be gone before the picture opens again
	local c = word("captions", id)
	if not c then
		warn("HudText: no caption " .. tostring(id))
	elseif type(c) == "string" then
		insert({ kind = "film", id = id, words = c, stay = stay or STAY.film })
	else
		insert({ kind = "caption", id = id, words = c.title or "", under = c.line, stay = math.max(STAY.caption, 1 + letters((c.title or "") .. (c.line or "")) / LETTERS) })
	end
end
local helped = {} -- id -> number of the line he saw last
function T.hint(id)
	local list = id ~= nil and word("hints", id) or nil
	local words = list
	if type(list) == "table" then
		local n = (helped[id] or 0) % math.max(#list, 1) + 1
		helped[id] = n
		words = list[n]
	elseif not list and type(id) == "string" and string.find(id, " ") then
		words = id
	end
	if words and words ~= "" then
		insert({ kind = "hint", words = words, stay = math.max(STAY.hint, 1.2 + letters(words) / LETTERS), only = true })
	end
end
function T.reading()
	for _, r in rows do
		if r.shown then
			return "say"
		end
	end
	return now and now.kind or duty and "goal" or nil
end

-- ============================================================ small things at the edges of the picture
local function hold(make) -- made when it is needed for the first time. (true) = only if it is there already
	local thing
	return function(only)
		if not thing and not only then
			thing = make()
		end
		return thing
	end
end
local function on(x, yes, seconds)
	if x.on ~= yes then
		x.on = yes
		if yes then
			Ui.show(x.root, seconds or LOOK.fade.hud)
		else
			Ui.hide(x.root, seconds or LOOK.fade.hud)
		end
	end
end

-- ===== +24
local toasts = {}
local placeCounts -- further down: BAGS stands above it
local toast = hold(function()
	local look = LOOK.toast
	local x = { till = 0, from = 0 }
	x.text = Ui.text(play, { text = "", css = look.css, weight = look.weight, space = look.space, caps = true, shadow = true, color = C.W, align = "right", name = "Toast" })
	x.root = x.text.gui
	x.root.AnchorPoint, x.root.Visible = Vector2.new(1, 0), false
	x.put = each(function()
		local _, _, R = Ui.safe()
		x.root.Position = UDim2.new(1, -(R + Ui.px(look.right)), 0, Ui.px(look.top + (x.low or 0)))
	end)
	x.put()
	return x
end)
function T.toast(words)
	words = tostring(words or "")
	if words ~= "" then
		table.insert(toasts, words)
		if #toasts > 4 then
			table.remove(toasts, 1)
		end
		if not toast(true) then
			toast()
			placeCounts()
		end
	end
end

-- ===== BAGS and three strokes
local counts, order = {}, {}
function placeCounts()
	local look = LOOK.count
	local _, _, R = Ui.safe()
	local y = look.top
	for _, key in order do
		local x = counts[key]
		if x.on then
			x.root.Position = UDim2.new(1, -(R + Ui.px(look.right)), 0, Ui.px(y))
			y += look.css * 1.482 + look.line + look.stroke[2] + 10
		end
	end
	local t = toast(true)
	if t then
		t.low = y - look.top
		t.put()
	end
end
each(placeCounts)
local function counter(key)
	local look = LOOK.count
	local x = { strokes = {}, till = nil }
	x.root = frame(play, "Count_" .. key)
	x.root.AnchorPoint, x.root.Visible = Vector2.new(1, 0), false
	function x.fit()
		if not x.label then
			return
		end
		local many = x.of and x.of <= look.most
		local sw, sh, g = Ui.px(look.stroke[1]), math.max(1, Ui.px(look.stroke[2])), Ui.px(look.gap)
		local wide = many and x.of * sw + (x.of - 1) * g or 0
		local w = math.max(x.label.width, wide)
		x.label.gui.Position = UDim2.fromOffset(w - x.label.width, 0)
		for i = 1, math.max(#x.strokes, many and x.of or 0) do
			local s = x.strokes[i]
			if not s then
				s = frame(x.root, "Stroke" .. i)
				x.strokes[i] = s
			end
			s.Visible = many and i <= x.of or false
			if s.Visible then
				s.BackgroundColor3, s.BackgroundTransparency = C.WHITE, i <= x.n and 0 or look.clear
				s.Size, s.Position = UDim2.fromOffset(sw, sh), UDim2.fromOffset(w - wide + (i - 1) * (sw + g), x.label.height + Ui.px(look.line))
			end
		end
		x.root.Size = UDim2.fromOffset(w, x.label.height + (many and Ui.px(look.line) + sh or 0))
	end
	x.label = Ui.text(x.root, { text = "", css = look.css, weight = look.weight, space = look.space, caps = true, shadow = true, color = C.W, name = "Label", sized = function()
		x.fit()
	end })
	each(x.fit)
	return x
end
function T.count(key, n, of, label)
	key = tostring(key)
	local x = counts[key]
	if n == false or n == nil then
		if x then
			on(x, false)
			placeCounts()
		end
		return
	end
	if not x then
		x = counter(key)
		counts[key] = x
		table.insert(order, key)
	end
	x.n, x.of = n, of
	local name = tostring(label or key)
	x.label:set(of and of <= LOOK.count.most and name or name .. " " .. n .. (of and " / " .. of or ""))
	x.fit()
	x.till = of and n >= of and Clock.now() + LOOK.count.stay or nil
	on(x, true)
	placeCounts()
end

-- ===== the clock
local timer = hold(function()
	local look = LOOK.timer
	local x = { cells = {} }
	x.root = frame(play, "Timer")
	x.root.AnchorPoint, x.root.Visible = Vector2.new(0.5, 0), false
	x.over, x.low = frame(x.root, "Over"), frame(x.root, "Low")
	for _, l in { x.over, x.low } do
		l.BackgroundColor3, l.BackgroundTransparency = C.WHITE, look.clear
	end
	for i = 1, 5 do
		x.cells[i] = Ui.text(x.root, { text = "", css = look.css, weight = look.weight, color = C.W, shadow = true, align = "center", name = "Figure" .. i })
		x.cells[i].gui.AnchorPoint = Vector2.new(0.5, 0)
	end
	x.label = Ui.text(x.root, { text = "", css = look.label.css, weight = look.label.weight, space = look.label.space, caps = true, color = C.HELP, shadow = true, align = "center", name = "Label" })
	x.label.gui.AnchorPoint = Vector2.new(0.5, 0)
	function x.put()
		local at, g = 0, Ui.px(look.gap)
		for i, ch in x.said or NONE do
			local wide = Ui.px(ch == ":" and look.colon or look.cell)
			x.cells[i].gui.Position = UDim2.fromOffset(at + round(wide / 2), g)
			at += wide
		end
		local h = x.cells[1].height
		x.root.Size, x.root.Position = UDim2.fromOffset(at, h + g * 2), UDim2.new(0.5, 0, 0, Ui.px(look.top))
		x.over.Size, x.over.Position = UDim2.new(1, 0, 0, look.line), UDim2.fromOffset(0, 0)
		x.low.Size, x.low.Position = UDim2.new(1, 0, 0, look.line), UDim2.fromOffset(0, h + g * 2 - look.line)
		x.label.gui.Position = UDim2.new(0.5, 0, 0, h + g * 2 + Ui.px(2))
	end
	each(x.put)
	return x
end)
local function figures(x, left) -- 4:00, only what changes is written
	local all = math.max(0, math.ceil(left - 0.001))
	if all ~= x.all then
		x.all = all
		local s = string.format("%d:%02d", all // 60, all % 60)
		local long = x.said and #x.said
		x.said = x.said or {}
		table.clear(x.said)
		for i = 1, 5 do
			local ch = string.sub(s, i, i)
			x.cells[i].gui.Visible = ch ~= ""
			if ch ~= "" then
				x.said[i] = ch
				x.cells[i]:set(ch)
			end
			x.cells[i]:color(all <= LOOK.timer.red and C.RED or C.W)
		end
		if long ~= #x.said then
			x.put()
		end
	end
end
function T.timer(seconds, label)
	if not seconds then
		local x = timer(true)
		if x then
			x.ends = nil
			on(x, false, 0.3)
		end
		return
	end
	local x = timer()
	local t = Clock.now()
	if x.on and x.ends and math.abs(x.ends - t - seconds) > 1.5 then -- he sees the time run away
		x.jump = { from = x.ends - t, t = t }
	else
		x.jump = nil
	end
	x.ends = t + seconds
	x.label:set(label and tostring(label) or "")
	if not x.jump then
		figures(x, seconds)
	end
	x.put()
	on(x, true, 0.3)
end

-- ===== the life of a man
local boss = hold(function()
	local look = LOOK.boss
	local x = { lines = {}, parts = 0 }
	x.root = frame(play, "Boss")
	x.root.AnchorPoint, x.root.Visible = Vector2.new(0.5, 0), false
	function x.put()
		if not x.name then
			return
		end
		local w, h, g = Ui.px(look.w), math.max(2, Ui.px(look.h)), Ui.px(look.gap)
		local n = math.max(1, x.parts)
		local one = math.floor((w - g * (n - 1)) / n)
		local y = x.name.height + Ui.px(look.under)
		x.name.gui.Position = UDim2.new(0.5, 0, 0, 0)
		for i = 1, math.max(#x.lines, n) do
			local l = x.lines[i]
			if not l then
				l = { bar = Ui.line(x.root, { name = "Life" .. i, w = 104, h = look.h, color = C.RED, back = C.BLACK, rest = 0.62 }) }
				l.back = l.bar.gui
				x.lines[i] = l
			end
			l.back.Visible = i <= n
			l.back.Position = UDim2.fromOffset((i - 1) * (one + g), y)
		end
		local clock = timer(true)
		x.root.Size = UDim2.fromOffset(one * n + g * (n - 1), y + h)
		x.root.Position = UDim2.new(0.5, 0, 0, Ui.px(clock and clock.on and look.below or look.top))
	end
	x.name = Ui.text(x.root, { text = "", css = look.css, weight = look.weight, space = look.space, caps = true, color = C.W, shadow = true, align = "center", name = "Name", sized = x.put })
	x.name.gui.AnchorPoint = Vector2.new(0.5, 0)
	each(x.put)
	return x
end)
local function life(x, u, hard) -- the red goes at once, what the last hit took stays white for a moment
	u = math.clamp(u, 0, 1)
	if u == x.life and not hard then
		return
	end
	x.life = u
	local n = math.max(1, x.parts)
	for i, l in x.lines do
		if i <= n then
			local part = math.clamp(u * n - (n - i), 0, 1) -- the first line gets empty first
			l.bar:to(part, not hard and 0.16 or nil)
		end
	end
end
local function lifeOf(model)
	local u = model:GetAttribute("Life")
	local hum = not u and model:FindFirstChildOfClass("Humanoid")
	return u or hum and hum.MaxHealth > 0 and hum.Health / hum.MaxHealth or 1
end
function T.boss(name, model)
	local x = boss(not name)
	if x then
		for _, c in x.links or NONE do
			c:Disconnect()
		end
		x.links = nil
	end
	if not name then
		if x then
			on(x, false, 0.4)
		end
		return
	end
	x.parts = typeof(model) == "Instance" and (model:GetAttribute("Phases") or LOOK.boss.parts[model:GetAttribute("Who") or ""]) or 1
	x.name:set(tostring(name))
	x.put()
	life(x, typeof(model) == "Instance" and lifeOf(model) or 1, true)
	if typeof(model) == "Instance" then
		local function hurt()
			life(x, lifeOf(model))
		end
		x.links = { model:GetAttributeChangedSignal("Life"):Connect(hurt), model.Destroying:Connect(function()
			on(x, false, 0.4)
		end) }
		local hum = model:FindFirstChildOfClass("Humanoid")
		if hum then
			table.insert(x.links, hum.HealthChanged:Connect(hurt))
		end
	end
	on(x, true, 0.4)
end

local wave = hold(function()
	local look = LOOK.wave
	local x = {}
	x.text = Ui.text(play, { text = "", css = look.css, weight = look.weight, space = look.space, caps = true, shadow = true, color = C.W, align = "center", name = "Wave" })
	x.root = x.text.gui
	x.root.AnchorPoint, x.root.Visible = Vector2.new(0.5, 0), false
	x.put = each(function()
		local clock = timer(true)
		x.root.Position = UDim2.new(0.5, 0, 0, Ui.px(clock and clock.on and LOOK.boss.below or LOOK.timer.top))
	end)
	return x
end)
function T.wave(n, of)
	local x = wave(not n)
	if x and n then
		x.text:set("Wave " .. n .. (of and " / " .. of or ""))
		x.put()
		x.till = Clock.now() + LOOK.wave.stay
		on(x, true, 0.24)
	elseif x then
		on(x, false)
	end
end

-- ============================================================ marks: where is he, where is it
local marks = {}
local function newMark()
	local look = LOOK.mark
	local x = {}
	x.root = frame(play, "Mark")
	x.root.Visible = false
	x.sign = Ui.paint(x.root, "Mark", 0, 0, 0, 0, { AnchorPoint = Vector2.new(0.5, 0.5) })
	x.metres = Ui.text(x.root, { text = "", css = look.css, weight = look.weight, color = C.W, shadow = true, align = "center", name = "Metres" })
	x.metres.gui.AnchorPoint = Vector2.new(0.5, 0)
	return x
end
local WAY = "@way" -- the next place of the mission (attribute WayAt of the world, the director says it)
local function wayAt() -- a key that lies on the ground goes first (Props: attribute LootAt)
	local loot = workspace:GetAttribute("LootAt")
	return loot and loot + Vector3.new(0, 1.1, 0) or workspace:GetAttribute("WayAt")
end
local function spot(name) -- a head, a place, a thing: asked again and again, it may move
	if name == WAY then
		return wayAt()
	end
	local man = Places.man(name)
	local head = man and man:FindFirstChild("Head")
	if head then
		return head.Position + Vector3.new(0, LOOK.mark.up, 0)
	end
	local cf = Places.mark(name)
	if cf then
		return cf.Position + Vector3.new(0, 3.5, 0)
	end
	local thing = Places.thing(name)
	return thing and thing:IsA("PVInstance") and thing:GetPivot().Position + Vector3.new(0, 1.5, 0) or nil
end
function T.mark(name, seconds)
	if not name then
		return
	end
	local x
	for _, m in marks do
		if m.goal == name then
			x = m
		end
	end
	if seconds == false then
		if x then
			x.till = -1
		end
		return
	end
	local p = spot(name)
	if not p then
		warn("HudText: nobody knows the place " .. tostring(name))
		return
	end
	if not x then
		for _, m in marks do
			if not m.goal then
				x = m
			end
		end
		if not x then
			x = newMark()
			table.insert(marks, x)
		end
	end
	x.goal, x.at, x.ask, x.said = name, p, 0, nil
	x.till = Clock.now() + (tonumber(seconds) or 6)
	x.on = nil
	on(x, true, LOOK.mark.show)
end
local function way()
	T.mark(WAY, wayAt() and math.huge or false)
end
workspace:GetAttributeChangedSignal("WayAt"):Connect(way)
workspace:GetAttributeChangedSignal("LootAt"):Connect(way)
task.defer(way)
local function aim(x, t, cam, W, H, f) -- where the mark stands on the glass
	local look = LOOK.mark
	if t >= x.ask then
		x.ask = t + 0.25
		x.at = spot(x.goal) or x.at
	end
	local man = Places.man(x.goal)
	local head = man and man:FindFirstChild("Head")
	local p = head and head.Position + Vector3.new(0, look.up, 0) or x.at
	local q = cam:PointToObjectSpace(p)
	local e = Ui.px(look.edge)
	local beat = Ui.px(look.w) * (1 + 0.05 * math.sin(t * 3.2)) -- it breathes a little
	x.sign.Size = UDim2.fromOffset(beat, beat)
	local cx, cy = W / 2, H / 2
	local sx, sy = q.X, -q.Y
	local ahead = q.Z < -0.3
	if ahead then
		sx, sy = q.X / -q.Z * f, -q.Y / -q.Z * f
	else -- behind him: to the side he has to turn
		sx, sy = (q.X < 0 and -1 or 1) * W, sy * 20
	end
	local hw, hh = cx - e, cy - e
	local over = math.max(math.abs(sx) / hw, math.abs(sy) / hh)
	local turn = 0
	if over > 1 then
		turn = math.deg(math.atan2(sy, sx)) - 90
		sx, sy = sx / over, sy / over
		if goal and cx + sx < Ui.px(look.words[1]) and cy + sy < Ui.px(look.words[2]) then -- what he has to do and his phone stand in that corner
			if math.abs(sx) / hw >= math.abs(sy) / hh then
				sy = Ui.px(look.words[2]) - cy
			else
				sx = Ui.px(look.words[1]) - cx
			end
		end
		if Ui.touch() and sx > hw * 0.6 then -- his right hand lies there
			local top, low = Ui.px(look.right[1]) - cy, Ui.px(look.right[2]) - cy
			sy = math.clamp(sy, top, low)
		elseif Ui.touch() and cx + sx < Ui.px(LOOK.stick) + Ui.px(40) then -- and his left thumb there: never on the stick
			sy = math.min(sy, H - Ui.px(190) - cy)
		end
	end
	if math.abs(sx) < Ui.px(230) then -- what is said stands there
		sy = math.min(sy, H - Ui.px(158) - cy)
	end
	x.root.Position = UDim2.fromOffset(round(cx + sx), round(cy + sy))
	-- he stands there: the word of the thing itself says the rest. And never over his phone or a paper
	x.root.Visible = not held() and (x.goal ~= WAY or workspace:GetAttribute("LootAt") ~= nil or (p - cam.Position).Magnitude > look.gone) -- a small thing keeps its pointer to the end
	if x.goal == WAY and x.root.Visible then -- a second pointer to the same thing: one is enough
		for _, y in marks do
			if y ~= x and y.on and y.at and (y.at - x.at).Magnitude < 14 then
				x.root.Visible = false
				break
			end
		end
	end
	if x.sign.Rotation ~= turn then
		x.sign.Rotation = turn
	end
	local m = round((p - cam.Position).Magnitude * look.metre)
	if m ~= x.said then
		x.said = m
		x.metres:set(m > look.near and m .. " m" or "")
		x.metres.gui.Position = UDim2.fromOffset(0, Ui.px(look.h))
	end
end

-- ============================================================ key and word
local PICTURE = { ButtonA = true, ButtonB = true, ButtonX = true, ButtonY = true, ButtonR1 = true, ButtonR2 = true, ButtonL1 = true, ButtonL2 = true, ButtonR3 = true, ButtonL3 = true, DPadUp = true, DPadDown = true, DPadLeft = true, DPadRight = true, Thumbstick1 = true, Thumbstick2 = true }
local KEYNAME = { RightMouse = "RIGHT MOUSE", LeftMouse = "LEFT MOUSE", LeftShift = "SHIFT", LeftControl = "CTRL", Return = "ENTER" }
local function keycap(parent, look) -- a letter in a square, on the pad Roblox's own picture
	local x = {}
	x.root = frame(parent, "Key")
	x.box = frame(x.root, "Box")
	x.box.Size = UDim2.fromScale(1, 1)
	local corner, edge = Instance.new("UICorner"), Instance.new("UIStroke")
	corner.CornerRadius = UDim.new(0, 3)
	edge.Color, edge.Transparency, edge.Thickness, edge.ApplyStrokeMode, edge.BorderStrokePosition = C.WHITE, 0.45, 1, Enum.ApplyStrokeMode.Border, Enum.BorderStrokePosition.Inner
	corner.Parent, edge.Parent = x.box, x.box
	x.letter = Ui.text(x.box, { text = "", css = look.letter or 13, weight = "SemiBold", color = C.WHITE, name = "Letter" })
	x.letter.gui.AnchorPoint, x.letter.gui.Position = Vector2.new(0.5, 0.5), UDim2.fromScale(0.5, 0.5)
	x.pad = Instance.new("ImageLabel")
	x.pad.Name, x.pad.BackgroundTransparency, x.pad.Size, x.pad.ScaleType, x.pad.Visible = "Pad", 1, UDim2.fromScale(1, 1), Enum.ScaleType.Fit, false
	x.pad.Parent = x.root
	function x.set(key) -- returns its width
		local picture = PICTURE[key]
		local n = Ui.px(look.box or look.key or 20)
		x.box.Visible, x.pad.Visible = not picture, picture == true
		local w = n
		if picture then
			x.pad.Image = UserInputService:GetImageForKeyCode(Enum.KeyCode[key])
		else
			x.letter:set(KEYNAME[key] or key)
			w = math.max(n, x.letter.width + Ui.px(10))
		end
		x.root.Size = UDim2.fromOffset(w, n)
		return w, n
	end
	return x
end
local keys = hold(function()
	local look = LOOK.keys
	local x = { items = {} }
	x.strip = Ui.strip(play, "note")
	x.root = x.strip.gui
	x.root.AnchorPoint, x.root.Visible = Vector2.new(1, 1), false
	function x.put()
		local at, high = 0, 0
		for i, it in x.items do
			it.key.root.Visible, it.word.gui.Visible = false, false
			local e = x.list and x.list[i]
			local touch = Ui.touch()
			if e and not (touch and e.touch == false) then
				local key = Ui.device() == "pad" and e.pad or e[1]
				it.word:set(touch and e.touch or e[2] or "")
				high = math.max(high, it.word.height)
				if not touch and key then
					local w, n = it.key.set(key)
					it.key.root.Visible = true
					it.key.root.Position = UDim2.fromOffset(at, round((it.word.height - n) / 2))
					at += w + Ui.px(look.gap)
				end
				it.word.gui.Visible = true
				it.word.gui.Position = UDim2.fromOffset(at, 0)
				at += it.word.width + Ui.px(look.apart)
			end
		end
		x.strip:fit(math.max(0, at - Ui.px(look.apart)), high)
		local W, H = Ui.screen()
		local _, _, R, B = Ui.safe()
		if Ui.touch() then -- in the middle, over what is read
			x.root.AnchorPoint, x.root.Position = Vector2.new(0.5, 1), UDim2.new(0.5, 0, 1, -math.max(base("say") + Ui.px(80), top + Ui.px(8)))
		else
			x.root.AnchorPoint, x.root.Position = Vector2.new(1, 1), UDim2.new(1, -(R + Ui.px(look.right)), 1, -(B + Ui.px(LOOK.low.keys + LOOK.low.goal)))
		end
	end
	each(x.put)
	topMoved = function()
		if x.on and Ui.touch() then
			x.put()
		end
	end
	return x
end)
function T.keys(list, seconds)
	local x = keys(not list)
	if not x then
		return
	elseif not list or #list == 0 then
		on(x, false)
		return
	end
	local look = LOOK.keys
	x.list = list
	for i, e in list do
		local it = x.items[i]
		if not it then
			it = { key = keycap(x.root, look), word = Ui.text(x.root, { text = "", css = look.css, weight = look.weight, space = look.space, caps = true, color = C.W, name = "Word" }) }
			x.items[i] = it
		end
		it.word:set(e[2] or "")
	end
	local any = not Ui.touch() -- a finger does not need the names of buttons he sees
	for _, e in list do
		any = any or e.touch ~= false
	end
	if not any then
		on(x, false)
		return
	end
	x.put()
	x.till = Clock.now() + (seconds or look.stay)
	on(x, true, 0.2)
end

-- ============================================================ his answer
local answer -- { list, n, thread, token, rows, at, till }
local function choose(n) -- this one: the others go, it stays for a moment, then his voice says it
	local a = answer
	if not a or a.done or not a.rows[n] and n ~= a.fallback then
		return
	end
	a.done = true
	local look = LOOK.choice
	for i, r in a.rows do
		if i ~= n then
			Ui.hide(r.root, look.go)
		else
			Ui.tick()
			r.lit(true)
		end
	end
	Ui.hide(a.line.gui, look.go)
	task.delay(look.go + look.hold, function()
		Ui.hide(a.root, look.go, function()
			a.root:Destroy()
		end)
		if a.token then
			a.token:free()
		end
		if answer == a then
			answer = nil
			task.spawn(a.thread, n)
		end
	end)
end
local function closeChoice() -- nobody wants to hear it any more
	local a = answer
	if a then
		answer = nil
		a.done = true
		a.root:Destroy()
		if a.token then
			a.token:free()
		end
	end
end
local function lightOne(a, i) -- keys and pad: on this one he stands
	a.at = i
	for n, r in a.rows do
		r.lit(n == i)
	end
end
function T.choice(list, o)
	closeChoice()
	local look = LOOK.choice
	local a = { rows = {}, at = 0, from = Clock.now() }
	a.root = group("Choice", talk)
	a.root.Visible = false
	local none = o and tonumber(o.none)
	local silent = list[#list] == "..."
	a.fallback = none and 0 or silent and #list or 1
	a.wait = none or silent and look.quiet or look.wait
	for i, words in list do
		local r = {}
		r.root = Instance.new("TextButton")
		r.root.Name, r.root.Text, r.root.BackgroundTransparency, r.root.AutoButtonColor, r.root.Selectable = "Answer" .. i, "", 1, false, false
		r.root.Parent = a.root
		local gold = not (o and o.right) or o.right == i -- the right one is yellow, the wrong one is black
		r.push = Instance.new("UIScale")
		r.push.Parent = r.root
		r.strip = Ui.strip(r.root, gold and "gold" or "answer")
		r.words = Ui.text(r.strip.gui, { text = words, css = 23, caps = true, color = gold and C.INK or C.W, name = "Words" })
		r.key = keycap(r.strip.gui, look)
		r.lit = function(yes)
			if r.on ~= yes then
				r.on = yes
				TweenService:Create(r.push, TweenInfo.new(yes and 0.06 or 0.2, yes and Enum.EasingStyle.Quad or Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = yes and 1.06 or 1 }):Play()
			end
		end
		r.root.InputBegan:Connect(function(input)
			if input.UserInputType == Enum.UserInputType.Touch and not a.done and not a.finger then
				a.finger = input
				lightOne(a, i)
			end
		end)
		r.root.Activated:Connect(function() -- the finger left the glass on it
			if a.finger then
				choose(i)
			end
		end)
		a.rows[i] = r
	end
	a.line = Ui.line(a.root, { w = 150, h = 3, color = C.W, rest = 0.12 })
	function a.put() -- beside each other, over whoever speaks
		local W, H = Ui.screen()
		local high, gap, wide = math.max(Ui.px(44), 44), Ui.px(46), 0
		for i, r in a.rows do
			local w = 0
			r.key.root.Visible = not Ui.touch() and (Ui.device() ~= "pad" or r.on == true)
			if not Ui.touch() then
				local kw, kn = r.key.set(Ui.device() == "pad" and "ButtonA" or tostring(i))
				r.key.root.Position = UDim2.fromOffset(0, round((r.words.height - kn) / 2))
				w = kw + Ui.px(8)
			end
			r.words.gui.Position = UDim2.fromOffset(w, 0)
			r.strip:fit(w + r.words.width, r.words.height)
			r.w = w + r.words.width + Ui.px(52)
			wide += r.w + (i > 1 and gap - Ui.px(26) or 0)
		end
		local x, y = round((W - wide) / 2), round(H - base("say") - Ui.px(44) - high)
		for _, r in a.rows do
			r.root.Position, r.root.Size = UDim2.fromOffset(x, y), UDim2.fromOffset(r.w, high)
			r.strip.gui.Position = UDim2.fromOffset(Ui.px(26), round((high - r.words.height) / 2))
			x += r.w + gap - Ui.px(26)
		end
		a.line.gui.Position = UDim2.fromOffset(round((W - a.line.gui.Size.X.Offset) / 2), y - Ui.px(14))
	end
	answer = a
	for _, r in a.rows do
		r.on = true
		r.lit(false)
	end
	a.put()
	if not Ui.touch() and Ui.device() == "pad" then
		lightOne(a, 1)
	end
	a.token = Control.take("talk", { "act" }, { tag = "choice", stay = true })
	Ui.show(a.root, 0.14)
	Ui.sound("open")
	for i, r in a.rows do
		Ui.sweep(r.strip.back, 0.26, false, (i - 1) * 0.08)
	end
	a.thread = coroutine.running()
	return coroutine.yield()
end
each(function()
	if answer and not answer.done then
		answer.put()
	end
end)
UserInputService.InputEnded:Connect(function(input) -- slid off: nothing is said
	local a = answer
	if a and a.finger == input then
		task.defer(function()
			if a.finger == input then
				a.finger = nil
				if not a.done then
					lightOne(a, 0)
				end
			end
		end)
	end
end)
local K = Enum.KeyCode
local PICK = { [K.One] = 1, [K.Two] = 2, [K.Three] = 3, [K.KeypadOne] = 1, [K.KeypadTwo] = 2, [K.KeypadThree] = 3 }
local WALK = { [K.Up] = -1, [K.DPadUp] = -1, [K.Down] = 1, [K.DPadDown] = 1 }
local YES = { [K.E] = true, [K.Return] = true, [K.ButtonA] = true, [K.ButtonX] = true }
UserInputService.InputBegan:Connect(function(input, typed)
	local a = answer
	if not a or a.done or Control.still() then
		return
	end
	local code = input.KeyCode
	if PICK[code] and a.rows[PICK[code]] and not typed then
		choose(PICK[code])
	elseif WALK[code] then
		lightOne(a, (math.max(a.at, WALK[code] > 0 and 0 or 1) - 1 + WALK[code]) % #a.rows + 1)
		a.put()
	elseif YES[code] and a.at > 0 then
		choose(a.at)
	end
end)

-- ============================================================ black, eyelids, film bars, SKIP
local dark = Ui.gui("HudBlack", 8, "full")
local black = frame(dark, "Black")
black.Size, black.BackgroundColor3, black.Visible = UDim2.fromScale(1, 1), C.BLACK, false
local fading
function T.fade(to, seconds)
	to = math.clamp(to or 0, 0, 1)
	if fading then
		fading:Cancel()
		fading = nil
	end
	if to > 0 then
		black.Visible = true
	end
	if not seconds or seconds <= 0 then
		black.BackgroundTransparency = 1 - to
		black.Visible = to > 0
		return
	end
	fading = TweenService:Create(black, TweenInfo.new(seconds, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut), { BackgroundTransparency = 1 - to })
	fading.Completed:Once(function(state)
		if state == Enum.PlaybackState.Completed and to == 0 then
			black.Visible = false
		end
	end)
	fading:Play()
end
local lids -- two of them, black with a soft edge
local function lid(top)
	local f = frame(dark, top and "LidTop" or "LidLow")
	f.BackgroundColor3, f.BackgroundTransparency = C.BLACK, 0
	f.AnchorPoint, f.Position, f.Size = Vector2.new(0, top and 0 or 1), UDim2.fromScale(0, top and 0 or 1), UDim2.fromScale(1, 0)
	local soft = frame(f, "Lash")
	soft.BackgroundColor3, soft.BackgroundTransparency = C.BLACK, 0
	soft.AnchorPoint, soft.Position = Vector2.new(0, top and 0 or 1), UDim2.fromScale(0, top and 1 or 0)
	local g = Instance.new("UIGradient")
	g.Rotation = top and 90 or -90
	g.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(0.35, 0.35), NumberSequenceKeypoint.new(1, 1) })
	g.Parent = soft
	return { f, soft }
end
local lidTween = {}
function T.lids(to, seconds)
	to = math.clamp(to or 0, 0, 1)
	if not lids then
		if to == 0 then
			return
		end
		lids = { lid(true), lid(false) }
	end
	for i, l in lids do
		if lidTween[i] then
			lidTween[i]:Cancel()
			lidTween[i] = nil
		end
		local _, H = Ui.screen()
		l[2].Size = UDim2.new(1, 0, 0, round(H * LOOK.lash))
		l[1].Visible = true
		local goal = UDim2.new(1, 0, to * 0.5, to >= 1 and 1 or 0)
		if to == 0 then -- the soft edge leaves the picture, too
			goal = UDim2.new(1, 0, -LOOK.lash, 0)
		end
		if seconds and seconds > 0 then
			if l[1].Size.Y.Scale == 0 then
				l[1].Size = UDim2.new(1, 0, -LOOK.lash, 0)
			end
			local tw = TweenService:Create(l[1], TweenInfo.new(seconds, Enum.EasingStyle.Sine, to > 0 and Enum.EasingDirection.In or Enum.EasingDirection.Out), { Size = goal })
			lidTween[i] = tw
			tw.Completed:Once(function(state)
				if state == Enum.PlaybackState.Completed and to == 0 then
					l[1].Visible = false
				end
			end)
			tw:Play()
		else
			l[1].Size = goal
			l[1].Visible = to > 0
		end
	end
end
local film -- { top, low }
local function barHigh()
	local W, H = Ui.screen()
	return math.max(0, math.ceil((H - W / LOOK.bars) / 2))
end
function T.bars(yes, seconds)
	if not film then
		if not yes then
			return
		end
		local g = Ui.gui("HudBars", 2, "full")
		film = { root = group("Bars", g), frame(g, "Top"), frame(g, "Low") }
		film.root.Visible = false
		for i = 1, 2 do
			film[i].BackgroundColor3, film[i].BackgroundTransparency = C.BLACK, 0
			film[i].AnchorPoint, film[i].Position = Vector2.new(0, i - 1), UDim2.fromScale(0, i - 1)
			film[i].Parent = film.root
		end
		each(function()
			for i = 1, 2 do
				film[i].Size = UDim2.new(1, 0, 0, barHigh())
			end
		end)()
	end
	if yes then
		Ui.show(film.root, seconds or 0.3)
	else
		Ui.hide(film.root, seconds or 0.3)
	end
end

local skip = hold(function()
	local look = LOOK.skip
	local g = Ui.gui("HudSkip", 7, "full")
	local x = {}
	x.root = Instance.new("TextButton")
	x.root.Name, x.root.Text, x.root.BackgroundTransparency, x.root.AutoButtonColor, x.root.Selectable, x.root.Visible = "Skip", "", 1, false, false, false
	x.root.AnchorPoint = Vector2.new(1, 0)
	x.root.Parent = g
	x.strip = Ui.strip(x.root, "note")
	x.word = Ui.text(x.strip.gui, { text = "Skip", css = look.css, weight = look.weight, space = look.space, caps = true, color = C.W, name = "Word" })
	x.key = keycap(x.strip.gui, { box = 20, letter = 12 })
	function x.put()
		local _, _, R = Ui.safe()
		local from = 0
		x.key.root.Visible = not Ui.touch()
		if not Ui.touch() then
			local w, n = x.key.set(Ui.device() == "pad" and "ButtonA" or "SPACE")
			x.key.root.Position = UDim2.fromOffset(0, round((x.word.height - n) / 2))
			from = w + Ui.px(8)
		end
		x.word.gui.Position = UDim2.fromOffset(from, 0)
		x.strip:fit(from + x.word.width, x.word.height)
		local w, h = math.max(Ui.px(look.w), from + x.word.width + Ui.px(24)), Ui.px(look.h)
		x.root.Size, x.root.Position = UDim2.fromOffset(w, h), UDim2.new(1, -(R + Ui.px(look.right)), 0, Ui.px(look.top))
		x.strip.gui.Position = UDim2.fromOffset(w - Ui.px(12) - from - x.word.width, round((h - x.word.height) / 2))
	end
	x.put()
	each(x.put)
	x.root.Activated:Connect(function()
		if x.on then
			T.Skipped:Fire()
		end
	end)
	return x
end)
function T.skip(yes)
	local x = skip(not yes)
	if x then
		on(x, yes and true or false, 0.15)
	end
end

local fallen = hold(function()
	local look = LOOK.down
	local x = {}
	x.root = group("Down", dark)
	x.root.ZIndex, x.root.Visible = 3, false
	x.word = Ui.text(x.root, { text = "Get up.", css = look.css, weight = "Bold", color = C.W, caps = true, align = "center", name = "Word" })
	x.word.gui.AnchorPoint = Vector2.new(0.5, 1)
	x.help = Ui.text(x.root, { text = "", css = look.line.css, weight = look.line.weight, color = C.HELP, align = "center", wrap = look.line.wide, lines = 2, name = "Help" })
	x.help.gui.AnchorPoint = Vector2.new(0.5, 0)
	x.put = each(function()
		local half = round((x.word.height * 0.62 + Ui.px(look.line.gap) + x.help.height) / 2)
		local y = -half + round(x.word.height * 0.62)
		x.word.gui.Position = UDim2.new(0.5, 0, 0.5, y + round(x.word.height * 0.19))
		x.help.gui.Position = UDim2.new(0.5, 0, 0.5, y + Ui.px(look.line.gap))
	end)
	return x
end)
function T.down(line)
	local x = fallen(not line)
	if x and line then
		x.help:set(type(line) == "string" and line or "")
		x.put()
		on(x, true, 0.12)
	elseif x then
		on(x, false, 0.12)
	end
end

-- ============================================================ every frame: only what is on
local hudOn, stillOn = true, true
local lookAt = 0
RunService:BindToRenderStep("HudText", Enum.RenderPriority.Camera.Value + 6, function(dt)
	local still = Control.still()
	if still ~= not stillOn then -- the pause lies over everything: the words are there again when it is over, their time stood still
		stillOn = not still
		if still then
			Ui.hide(talk, LOOK.fade.hud)
		else
			Ui.show(talk, LOOK.fade.hud)
		end
	end
	local hud = not still and Control.free("hud")
	if hud ~= hudOn then
		hudOn = hud
		if hud then
			Ui.show(play, LOOK.fade.hud)
		else
			Ui.hide(play, LOOK.fade.hud)
		end
	end
	if still then
		return
	end
	local t = Clock.now()
	for i = #rows, 1, -1 do
		local r = rows[i]
		if t >= r.till then
			drop(r, LOOK.fade.say[2])
		else
			r.card:nextPart(t)
		end
	end
	if now and now.kind == "text" and not now.writes then
		now.card:nextPart(t)
	end
	if now or #queue > 0 then
		read(t)
	end
	if duty or due then
		dutyStep(t, dt)
	end
	lookAt -= dt
	if lookAt <= 0 then -- ten times a second is enough for these
		lookAt = 0.1
		for _, r in rows do
			if r.from then
				hear(r)
			end
		end
		local x = toast(true)
		if x then
			if x.on and (t >= x.till or #toasts > 0 and t - x.from >= LOOK.toast.least) then
				on(x, false, 0.12)
				x.from = t
			elseif not x.on and #toasts > 0 and hud and t - x.from > 0.12 then
				x.text:set(table.remove(toasts, 1))
				x.put()
				x.from, x.till = t, t + LOOK.toast.stay
				on(x, true, 0.12)
			end
		end
		for _, key in order do
			local c = counts[key]
			if c.till and t >= c.till then
				c.till = nil
				on(c, false, 0.3)
			end
		end
		local w, k = wave(true), keys(true)
		if w and w.on and t >= w.till then
			on(w, false, 0.4)
		end
		if k and k.on and t >= k.till then
			on(k, false)
		end
	end
	local a = answer
	if a and not a.done then
		local left = 1 - (t - a.from) / a.wait
		a.line:to(left)
		if left <= 0 then
			choose(a.fallback)
		end
	end
	local clock = timer(true)
	if clock and clock.ends and clock.on then
		local left = clock.ends - t
		local j = clock.jump
		if j then
			local u = math.min(1, (t - j.t) / LOOK.timer.run)
			left = j.from + (left - j.from) * u
			if u >= 1 then
				clock.jump = nil
			end
		end
		figures(clock, left)
	end
	local cam, W, H, f
	if workspace:GetAttribute("WayAt") then -- a new part or a fall has wiped it away
		local there = false
		for _, x in marks do
			there = there or x.goal == WAY
		end
		if not there then
			way()
		end
	end
	for _, x in marks do
		if x.goal then
			if t >= x.till then
				x.goal = nil
				on(x, false, LOOK.mark.hide)
			elseif hud then
				if not cam then
					local c = workspace.CurrentCamera
					cam = c.CFrame
					W, H = Ui.screen()
					f = H / 2 / math.tan(math.rad(c.FieldOfView) / 2)
				end
				aim(x, t, cam, W, H, f)
			end
		end
	end
end)

-- ============================================================ settings, a new part, a new try
task.defer(function()
	Late.wait({ "Settings" }, 30)
	if Late.has("Settings", "changed") then
		local S = Late.get("Settings")
		S.changed("subs", function(v)
			setting.subs = v
			if v == "off" then
				for i = #rows, 1, -1 do
					drop(rows[i], LOOK.fade.cut)
				end
			end
			for _, r in rows do
				r.card.scale = nil
			end
		end)
		S.changed("names", function(v)
			setting.names = v ~= false
		end)
	end
end)
function T.use(d)
	data = d or NONE
end
function T.clear()
	for i = #rows, 1, -1 do
		drop(rows[i], LOOK.fade.cut)
	end
	table.clear(queue)
	finish(LOOK.fade.cut)
	restAt, spoke, buzzed = -9, -9, -99
	goal, due = nil, nil
	dutyOff(LOOK.fade.cut)
	table.clear(toasts)
	closeChoice()
	for _, x in { toast(true) or false, wave(true) or false, keys(true) or false } do
		if x then
			on(x, false, LOOK.fade.cut)
		end
	end
	for _, key in order do
		counts[key].till = nil
		on(counts[key], false, LOOK.fade.cut)
	end
	T.timer(false)
	T.boss(false)
	for _, x in marks do
		if x.goal then
			x.goal = nil
			on(x, false, LOOK.fade.cut)
		end
	end
	T.skip(false)
	T.bars(false, 0)
	T.lids(0, 0)
end
return T
