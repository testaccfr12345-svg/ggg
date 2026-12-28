-- THE HIT: the rules of the three small games, only numbers (ReplicatedStorage.PuzzleRules). No picture, no sound, no clock of its own: Puzzle draws what stands here,
-- tests/puzzles/rules.luau plays every level thousands of times without the engine. Three levels each, always possible: whoever fails gets it a little easier.
--
-- HACK  one line from the left side to the right side, round the dark fields. The clock runs. Touching a dark field or no time left = a mistake: locked for some seconds, somebody may hear it.
--   local h = Rules.hack(level, random)   h.w h.h (fields) · h.from h.to (first and last field) · h.dark[field] · h.line = { fields } · h.left = seconds · h.locked = seconds or nil · h.bad = the dark field he touched last
--   h:at(col, row) -> field number · h:where(field) -> col, row · h:down(x, y) finger touches (in fields, 0..w, 0..h) · h:move(x, y) · h:key(dx, dy) one field further
--   h:up() the line waits a second for the finger to come back to its end, then it is gone · h:step(dt) -> event · all of them give "step" "back" "dark" "late" "open" (the lock is over) "done" or nil
-- PICK  pins that have to be lifted to the right height, one after the other: stop on the click, wait a moment, it stays. Too high = it slips and falls.
--   local p = Rules.pick(level, random)   p.pins = { { at = height, set, lift } } · p.now = number of the pin under the pick · p.busy = seconds the pick is off · p.turned 0..1 how far the lock gives
--   p:want(0..1) where the thumb wants it · p:step(dt) -> event: "click" "soft" (a false one, level 3) "set" "slip" "fell" (one that was set) "done"
-- DIAL  the wheel of a safe, 100 numbers, turned to and fro: right, left, right. Close to a number the needle trembles, on it the click is deeper. Stand still there and it falls.
--   local d = Rules.dial(level, random, { numbers } or nil, state or nil)   state = { list, n, pos, angle, last = only up to this one } · d.pos = number under the mark (0 to 100) · d.angle = turns of the wheel in numbers, without end · d.n = which number he looks for ·
--   d.way = 1 right, -1 left · d.near 0..1 how much the needle trembles · d.off = seconds the needle is off · d.list
--   d:turn(numbers) + = to the right (with the clock: the numbers go down) · d:step(dt) -> event: "fell" "slip" "done" · d.ticks, d.deep = clicks since the last step · d:state() to go on later
local Rules = {}

local abs, max, min, floor, exp = math.abs, math.max, math.min, math.floor, math.exp
local function pickOf(list, level)
	return list[max(1, min(#list, floor(tonumber(level) or 1)))]
end

-- ===================================================================== HACK
-- dark = how many dark fields, least = fields of the shortest way at least, seen = how much of the dark fields one still sees while the finger is on the glass
Rules.HACK = {
	{ w = 5, h = 3, dark = 5, least = 7, time = 14, lock = 5, seen = 1 },
	{ w = 6, h = 4, dark = 8, least = 9, time = 12, lock = 5, seen = 1 },
	{ w = 7, h = 4, dark = 10, least = 11, time = 12, lock = 5, seen = 0 },
}
local TOUCH, DARK = 0.46, 0.36 -- a field counts so far from its middle, a dark one only when the finger is really on it
local WAITS = 1.0 -- seconds a line stays without a finger
local Hack = {}
Hack.__index = Hack

function Hack:at(col, row)
	return (row - 1) * self.w + col
end
function Hack:where(field)
	return (field - 1) % self.w + 1, floor((field - 1) / self.w) + 1
end
local function near(self, a, b) -- side by side?
	local c1, r1 = self:where(a)
	local c2, r2 = self:where(b)
	return abs(c1 - c2) + abs(r1 - r2) == 1
end
local function way(self) -- fields of the shortest way, nil = there is none
	local list, far, i = { self.from }, { [self.from] = 1 }, 1
	while list[i] do
		local f = list[i]
		if f == self.to then
			return far[f]
		end
		local c, r = self:where(f)
		for k = 1, 4 do
			local c2, r2 = c + (k == 1 and 1 or k == 2 and -1 or 0), r + (k == 3 and 1 or k == 4 and -1 or 0)
			if c2 >= 1 and c2 <= self.w and r2 >= 1 and r2 <= self.h then
				local g = self:at(c2, r2)
				if not self.dark[g] and not far[g] then
					far[g] = far[f] + 1
					list[#list + 1] = g
				end
			end
		end
		i += 1
	end
	return nil
end
function Hack:new() -- other dark fields
	local L, rnd = self.level, self.rnd
	local best, bestWay
	for _ = 1, 600 do
		self.from, self.to = self:at(1, rnd(1, self.h)), self:at(self.w, rnd(1, self.h))
		local dark, n = {}, 0
		while n < L.dark do
			local f = rnd(1, self.w * self.h)
			if not dark[f] and f ~= self.from and f ~= self.to then
				dark[f] = true
				n += 1
			end
		end
		self.dark = dark
		local long = way(self)
		if long and (not best or abs(long - L.least) < abs(bestWay - L.least)) then
			best, bestWay = { self.from, self.to, dark }, long
		end
		if long and long >= L.least and long <= L.least + 2 then
			break
		end
	end
	self.from, self.to, self.dark, self.long = best[1], best[2], best[3], bestWay
end
function Rules.hack(level, random)
	local L = pickOf(Rules.HACK, level)
	local self = setmetatable({ level = L, rnd = random or math.random, w = L.w, h = L.h, line = {}, slips = 0, left = L.time, locked = nil, touched = false }, Hack)
	self:new()
	return self
end
function Hack:seen() -- how well the dark fields are seen right now
	return (not self.touched or self.slips >= 2) and 1 or self.level.seen
end
local function wrong(self, what, field)
	self.slips += 1
	self.bad = field
	self.locked = self.level.lock
	self.touched, self.last, self.waits = false, nil, nil
	table.clear(self.line)
	return what
end
local function cell(self, x, y, reach) -- the field under a point, nil = between two of them or outside
	local c, r = floor(x) + 1, floor(y) + 1
	if c < 1 or c > self.w or r < 1 or r > self.h then
		return nil
	end
	if abs(x - c + 0.5) > reach or abs(y - r + 0.5) > reach then
		return nil
	end
	return self:at(c, r)
end
local function enter(self, f) -- the line goes on to this field
	local line = self.line
	local head = line[#line]
	if f == head then
		return nil
	end
	for i = 1, #line - 1 do
		if line[i] == f then -- back over himself: the loop is gone
			for k = #line, i + 1, -1 do
				line[k] = nil
			end
			return "back"
		end
	end
	if not near(self, head, f) then
		local c1, r1 = self:where(head)
		local c2, r2 = self:where(f)
		if abs(c1 - c2) ~= 1 or abs(r1 - r2) ~= 1 then
			return nil -- too far away: the line waits for the finger
		end
		local a, b = self:at(c2, r1), self:at(c1, r2) -- over the corner: through the light field beside it
		local mid = not self.dark[a] and not table.find(line, a) and a or not self.dark[b] and not table.find(line, b) and b
		if not mid then
			return nil
		end
		line[#line + 1] = mid
	end
	line[#line + 1] = f
	if f == self.to then
		self.done, self.touched = true, false
		return "done"
	end
	return "step"
end
function Hack:down(x, y)
	if self.locked or self.done then
		return nil
	end
	self.touched, self.last = true, nil
	local n = #self.line
	if n > 0 and self.waits then -- back to the end of his line: he goes on
		local c, r = self:where(self.line[n])
		if max(abs(x - c + 0.5), abs(y - r + 0.5)) < 0.9 then
			self.waits, self.last = nil, { c - 0.5, r - 0.5 }
			return self:move(x, y)
		end
	end
	self.waits = nil
	table.clear(self.line)
	local c, r = self:where(self.from)
	if abs(y - r + 0.5) < 0.75 and x < c + 0.25 then -- on the first field or on the edge beside it
		self.line[1] = self.from
		self.last = { x, y }
		return "step"
	end
	return self:move(x, y)
end
function Hack:move(x, y)
	if self.locked or self.done or not self.touched then
		return nil
	end
	local a = self.last
	if not a then -- he began somewhere else and gets to the first field now
		if cell(self, x, y, TOUCH) == self.from then
			self.line[1] = self.from
			self.last = { x, y }
			return "step"
		end
		return nil
	end
	local far = max(abs(x - a[1]), abs(y - a[2]))
	local n = max(1, math.ceil(far / 0.18)) -- a fast finger leaves no field out
	local x0, y0, said = a[1], a[2], nil
	for i = 1, n do
		local px, py = x0 + (x - x0) * i / n, y0 + (y - y0) * i / n
		local f = cell(self, px, py, TOUCH)
		if f and self.dark[f] then
			if cell(self, px, py, DARK) then
				return wrong(self, "dark", f)
			end
		elseif f then
			local e = enter(self, f)
			if e == "done" then
				return e
			end
			said = e or said
		end
	end
	a[1], a[2] = x, y
	return said
end
function Hack:up()
	if self.done then
		return nil
	end
	self.touched, self.last = false, nil
	self.waits = #self.line > 0 and WAITS or nil
	return nil
end
function Hack:key(dx, dy) -- one field with a key. He begins on the first field
	if self.locked or self.done then
		return nil
	end
	self.touched, self.waits = true, nil
	if #self.line == 0 then
		self.line[1] = self.from
		if dx <= 0 and dy == 0 then
			return "step"
		end
	end
	local c, r = self:where(self.line[#self.line])
	c, r = c + dx, r + dy
	if c < 1 or c > self.w or r < 1 or r > self.h then
		return nil
	end
	local f = self:at(c, r)
	if self.dark[f] then
		return wrong(self, "dark", f)
	end
	return enter(self, f)
end
function Hack:step(dt)
	if self.done then
		return nil
	end
	if self.locked then
		self.locked -= dt
		if self.locked <= 0 then
			self.locked = nil
			self.left = self.level.time + min(self.slips, 4) * 2
			if self.fresh then -- the time ran out: other fields. After a dark one he keeps what he has learned
				self.fresh = nil
				self:new()
			end
			return "open"
		end
		return nil
	end
	self.left = max(0, self.left - dt)
	if self.left <= 0 then
		self.fresh = true
		return wrong(self, "late")
	end
	if self.waits then
		self.waits -= dt
		if self.waits <= 0 then
			self.waits = nil
			table.clear(self.line)
			return "back"
		end
	end
	return nil
end

-- ===================================================================== PICK
-- band = how exactly he has to stop (part of the whole way), over = so much too high and it slips, stay = seconds on the click, falls = a slip takes the last pin along, soft = pins with a false click
Rules.PICK = {
	{ pins = 3, band = 0.060, over = 0.075, stay = 0.20, falls = false, soft = 0 },
	{ pins = 4, band = 0.048, over = 0.060, stay = 0.24, falls = false, soft = 1 },
	{ pins = 5, band = 0.040, over = 0.050, stay = 0.26, falls = true, soft = 2 },
}
local OFF = 1.1 -- seconds until the pick is back after a slip
local Pick = {}
Pick.__index = Pick

function Rules.pick(level, random)
	local L = pickOf(Rules.PICK, level)
	local rnd = random or math.random
	local pins, last = {}, 0
	for i = 1, L.pins do
		local at
		repeat
			at = 0.46 + rnd(0, 40) / 100
		until abs(at - last) >= 0.09
		last = at
		pins[i] = { at = at, lift = 0, set = false }
	end
	for _ = 1, L.soft do
		local p = pins[rnd(1, L.pins)]
		p.soft = p.at - 0.17 - rnd(0, 5) / 100
	end
	return setmetatable({ level = L, pins = pins, now = 1, goal = 0, v = 0, held = 0, busy = 0, slips = 0, turned = 0, clicked = false }, Pick)
end
function Pick:band()
	return self.level.band * (1 + 0.15 * min(self.slips, 6))
end
function Pick:want(lift)
	self.goal = max(0, min(1, lift))
end
function Pick:step(dt)
	local p = self.pins[self.now]
	if self.done or not p then
		return nil
	end
	local got = (self.now - 1) / #self.pins
	self.turned += (got - self.turned) * (1 - exp(-14 * dt)) -- the lock gives a little with every pin
	if self.busy > 0 then
		self.busy = max(0, self.busy - dt)
		p.lift *= exp(-22 * dt)
		self.goal, self.held, self.clicked, self.softly = 0, 0, false, false
		return nil
	end
	local was = p.lift
	p.lift += (self.goal - p.lift) * (1 - exp(-20 * dt)) -- steel on a spring: it follows the thumb a moment later
	self.v = dt > 0 and (p.lift - was) / dt or 0
	local band = self:band()
	if p.lift > p.at + band + self.level.over then
		self.slips += 1
		self.busy = OFF
		local fell = self.level.falls and self.now > 1
		if fell then
			self.now -= 1
			self.pins[self.now].set = false
			p.lift = 0
		end
		return fell and "fell" or "slip"
	end
	if p.lift < p.at - band - 0.04 then
		self.clicked, self.held = false, 0
		if p.soft and p.lift > p.soft and not self.softly then
			self.softly = true
			return "soft"
		elseif p.soft and p.lift < p.soft - 0.05 then
			self.softly = false
		end
		return nil
	end
	if p.lift >= p.at - band then
		if not self.clicked then
			self.clicked, self.held = true, 0
			return "click"
		end
		if abs(self.v) < 0.45 then
			self.held += dt
		end
		if self.held >= self.level.stay then
			p.set, p.lift = true, p.at
			self.now += 1
			self.goal, self.held, self.clicked, self.softly = 0, 0, false, false
			if self.now > #self.pins then
				self.done, self.turned = true, 1
				return "done"
			end
			return "set"
		end
	end
	return nil
end

-- ===================================================================== DIAL
-- wide = so many numbers away the needle begins to tremble, exact = how exactly he has to stop, stay = seconds he has to stand still, lies = places where it trembles a little for nothing
Rules.DIAL = {
	{ count = 3, wide = 8, exact = 1.3, stay = 0.40, lies = 0 },
	{ count = 3, wide = 6, exact = 1.0, stay = 0.50, lies = 1 },
	{ count = 3, wide = 5, exact = 0.9, stay = 0.55, lies = 2 },
}
local QUIET, LOUD = 16, 60 -- numbers a second: slower = he hears everything, faster = nothing any more
local RIP, RIPS = 135, 0.12 -- so fast for so long: the needle jumps off the steel
local GONE = 1.4 -- seconds until it is back
local HELP = 14 -- after so many seconds for one number it gets easier
local Dial = {}
Dial.__index = Dial

local function apart(a, b) -- from b to a, -50 .. 50
	return (a - b + 50) % 100 - 50
end
local function aim(self) -- the next number: how far it is in the right direction
	local goal = self.list[self.n]
	if not goal then
		return
	end
	local far = (self.way == 1 and self.pos - goal or goal - self.pos) % 100 -- to the right the numbers go down
	self.arm = min(14, 0.6 * far) -- it only counts when he comes from the right side
	self.gone, self.armed, self.since, self.held = 0, self.arm <= 0, 0, 0
end
function Rules.dial(level, random, numbers, state)
	local L = pickOf(Rules.DIAL, level)
	local rnd = random or math.random
	local list = {}
	if state and state.list then
		list = table.clone(state.list)
	elseif numbers and #numbers > 0 then
		for i, n in numbers do
			list[i] = n % 100
		end
	else
		local at, dir = 0, 1
		for i = 1, L.count do
			at = (at - dir * rnd(28, 78)) % 100
			list[i] = at
			dir = -dir
		end
	end
	local lies = {}
	for i = 1, L.lies do
		lies[i] = rnd(0, 99)
	end
	local n = state and state.n or 1
	local self = setmetatable({ level = L, list = list, lies = lies, n = n, way = n % 2 == 1 and 1 or -1, pos = state and state.pos or 0, angle = state and state.angle or 0,
		v = 0, near = 0, off = 0, fast = 0, slips = 0, ticks = 0, deep = false, moved = 0 }, Dial)
	self.last = state and state.last or #list
	aim(self)
	self.done = n > self.last
	return self
end
function Dial:state()
	return { list = table.clone(self.list), n = self.n, pos = self.pos, angle = self.angle, last = self.last }
end
function Dial:turn(numbers)
	if self.done then
		return
	end
	local was, goal = self.pos, self.list[self.n]
	self.moved += numbers
	self.angle += numbers
	self.pos = (self.pos - numbers) % 100
	self.gone = max(0, self.gone + numbers * self.way)
	self.armed = self.armed or self.gone >= self.arm
	-- the clicks he has passed
	local a, b = was, was - numbers
	local lo, hi = min(a, b), max(a, b)
	for mark = math.ceil(lo), floor(hi) do
		if mark ~= a then
			self.ticks += 1
			if self.armed and self.off <= 0 and mark % 100 == goal then
				self.deep = true
			end
		end
	end
end
function Dial:step(dt)
	if self.done then
		return nil
	end
	local v = dt > 0 and self.moved / dt or 0
	self.moved = 0
	self.v += (v - self.v) * (1 - exp(-16 * dt))
	local speed, L = abs(self.v), self.level
	self.since += dt
	self.fast = speed > RIP and self.fast + dt or 0
	if self.off > 0 then
		self.off = max(0, self.off - dt)
		self.near, self.held = 0, 0
		return nil
	end
	if self.fast > RIPS then
		self.fast, self.off, self.near = 0, GONE, 0
		self.slips += 1
		aim(self)
		return "slip"
	end
	local goal = self.list[self.n]
	local help = max(0, self.since - HELP) / 4 -- the longer he looks for it, the wider it trembles
	local wide = min(20, L.wide + help * 2)
	if v == 0 and speed < 4 then -- nobody turns it any more: it comes to rest on a number, not between two
		local rest = (self.pos + 0.5) % 1 - 0.5
		local go = rest * (1 - exp(-9 * dt))
		self.pos = (self.pos - go) % 100
		self.angle += go
	end
	local d = abs(apart(self.pos, goal))
	local exact = L.exact + min(help, 2) * 0.4
	local hears = 1 - max(0, min(1, (speed - QUIET) / (LOUD - QUIET)))
	local feel = self.armed and max(0, min(1, 1 - (d - exact) / (wide - exact))) or 0
	for _, lie in self.lies do
		feel = max(feel, 0.4 * max(0, 1 - abs(apart(self.pos, lie)) / 3))
	end
	local now = feel ^ 1.6 * hears
	self.near += (now - self.near) * (1 - exp(-24 * dt))
	if self.armed and d <= exact and speed < 3 then
		self.held += dt
		if self.held >= L.stay then
			self.n += 1
			self.near = 0
			if self.n > self.last then
				self.done = true
				return "done"
			end
			self.way = -self.way
			aim(self)
			return "fell"
		end
	else
		self.held = 0
	end
	return nil
end

return Rules
