-- THE HIT: plays a scene that is written as a list (ReplicatedStorage.Stage, client). People, camera, words, light, sound. All times come from the voices.
--   Stage.play(id, o) -> "end" | "skip" | "stop" | "error"    yields. "intro" and "home" are the film LIGHT (Film)
--   Stage.stop()            throws the scene away now, everything is as it was
--   Stage.warm(id)          loads what the scene needs, behind black or a loading picture. Stage.things(id) = the list of it, for a film
--   Stage.length(id) -> seconds, list of { second, word, what }    the finished timetable, for the preview tool: film/tools/preview.py scene <id> out.mp4
--   Stage.man(who) -> the copy of a person while a scene runs
-- HOW TO WRITE A SCENE: src/missions/<ID>_Scenes.lua returns { [scene id] = scene }. Example with every word: src/missions/LAB_Scenes.lua. Guide with pictures: film/README.md
--   scene = {
--     mode = "film"  our camera, film bars, SKIP (default) | "eyes" his own eyes: he stands still, looks around a little, is led | "free" nothing is taken from him, people just act and talk
--     at = "Mark"    numbers { x, y, z } in this scene are seen from this mark (default: the world)
--     air, lamps     light of the scene for Graphics.scene and rows of lamps (SceneLamps). Default: the light of the map stays
--     cast = { ELENA = "E1", YOU = { at = "Y1", pose = "stand", hold = "pistol", mood = "tired", body = "YOU" } }   copies of RS.People. The real ones are out of sight meanwhile
--     stay = true    his people stay where they are at the end until the next scene or beat: a choice comes in between
--     side = 1       on which side of the two people the camera stays (1 or -1), seen from the first of the cast to the second
--     after = { look = place, tool = name or false }   how the player finds himself afterwards
--     { word, ... }, { word, ... } ... }   the list, from top to bottom
--   PLACES: "Mark" · "WHO" (his face) · { "WHO", x, y, z } (seen from his feet: x right, y up, -z in front) · { "Mark", x, y, z } · { x, y, z } · Vector3 · "you" (the player)
--   CAMERA { "shot", from, to, lens = 40, hand = .15, move = { from, to, lens = 34, secs = 3, ease = "soft" } }   a cut. It stays until the next shot or move: so it is as long as the words in it
--          { "shot", close = "ELENA" } · half = "ELENA" (head to belt) · over = { "YOU", "ELENA" } (over his shoulder) · two = { "YOU", "ELENA" }   ready pictures that keep the block arms out of the frame. push = .12: slowly nearer
--          { "move", from, to, lens =, secs =, ease = }   goes on from where the camera is. No secs = until the next shot or move
--          { "step", "Mark", 1.5 }   only "eyes" with a stand: he walks there in so many seconds, his look stays his own
--          { "lead", place, secs = .8, hold = 1 }   only "eyes" and "free": his look is led there, softly, and is his own again
--   WORDS  { "line", id, over = .3, wait = false, radio = true }   the list goes on when it is said. over = the next word comes so much earlier
--   PEOPLE { "act", WHO, name, secs, look = place, hold = thing } · { "pose", WHO, name, seat = "Mark" } · { "look", WHO, place or false } · { "turn", WHO, place } · { "walk", WHO, "Mark" or { marks }, gait or speed }
--          { "hold", WHO, thing or "none" } · { "mood", WHO, name } · { "put", WHO, "Mark" } · { "face", WHO, eyes, mouth } · { "leave", WHO }
--          { "clip", WHO, "BETRAY", now = true, from = 0 }   he plays a recording of a real person (film/lab/payback.py), false = ends it
--   THINGS { "flag", name, value }   doors, shutters, lamps of the map that follow a flag. Only seen here, afterwards it is as the server has it · { "slide", "Thing", place or CFrame, secs, ease } · { "lamp", name, brightness, secs }
--   WORLD  { "wait", secs } · { "black", 0 to 1, secs } · { "sound", name, place, loud } · { "rain", 0 to 1, secs } · { "thunder", 1 to 3 } · { "caption", id } · { "shake", degrees, secs } · { "run", function(scene) end }
--   every word may have late = seconds (it starts so much later, the list does not wait for that) and wait = true or false (does the list wait until it is over). line, wait and black wait by themselves, the others do not
local RS = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Tags = game:GetService("CollectionService")
local Players = game:GetService("Players")
local here = script.Parent
local Core = require(here:WaitForChild("CutCore"))
local Shell = require(here:WaitForChild("SceneShell"))
local Lamps = require(here:WaitForChild("SceneLamps"))
local Control = require(here:WaitForChild("Control"))
local Clock = require(here:WaitForChild("Clock"))
local Places = require(here:WaitForChild("Places"))
local Lines = require(here:WaitForChild("Lines"))
local HudText = require(here:WaitForChild("HudText"))
local Voice = require(here:WaitForChild("Voice"))
local Face = require(here:WaitForChild("Face"))
local Graphics = require(here:WaitForChild("Graphics"))

local Stage = {}
local V = Vector3.new
local FLAT = V(1, 0, 1)
local SPEED = { calm = 3, tired = 2.4, fast = 5.5, sneaking = 2.2, run = 12.5, run_scared = 13, wounded_free = 2 }
local E = Core.E

local function ease(kind, u)
	u = math.clamp(u, 0, 1)
	if kind == "even" then
		return u
	elseif kind == "in" then
		return u * u
	elseif kind == "out" then
		return 1 - (1 - u) * (1 - u)
	end
	return u * u * (3 - 2 * u)
end
local said = {}
local function complain(...) -- a wrong name never stops a scene, it is said once
	local text = table.concat({ ... }, " ")
	if not said[text] then
		said[text] = true
		warn("[Stage] " .. text)
	end
end

-- ===== finding scenes
local books
local function find(id)
	if not books then
		books = {}
		for _, m in RS:WaitForChild("Missions"):GetChildren() do
			if string.sub(m.Name, -7) == "_Scenes" then
				local ok, t = pcall(require, m)
				if ok and type(t) == "table" then
					for name, scene in t do
						books[name] = scene
					end
				else
					warn("[Stage] " .. m.Name .. ": " .. tostring(t))
				end
			end
		end
	end
	return books[id]
end

-- ===== people: copies that walk by themselves. The drawing is done by PeopleAnim, like everywhere in the game: it reads the attributes and the movement of the root
local Actor = {}
Actor.__index = Actor
local function folder()
	local f = workspace:FindFirstChild("StageCast")
	if not f then
		f = Instance.new("Folder")
		f.Name = "StageCast"
		f.Parent = workspace
	end
	return f
end
function Actor.new(run, who, o)
	local source = RS:FindFirstChild("People") and RS.People:FindFirstChild(o.body or who)
	if not source then
		complain("nobody is called", o.body or who, "in RS.People")
		return nil
	end
	local m = source:Clone()
	m.Name = who
	local root = m:FindFirstChild("HumanoidRootPart")
	local hum = m:FindFirstChildOfClass("Humanoid")
	if hum then
		hum.PlatformStand, hum.EvaluateStateMachine = true, false
	end
	root.Anchored = true
	for _, p in m:GetDescendants() do
		if p:IsA("BasePart") then
			p.CanCollide, p.CanTouch, p.CanQuery = false, false, false
		end
	end
	local self = setmetatable({ run = run, who = who, model = m, root = root, high = root.Size.Y * 1.5, way = nil, look = nil }, Actor)
	m:SetAttribute("Who", who)
	m:SetAttribute("Stage", true)
	m:SetAttribute("Pose", o.pose or "stand")
	m:SetAttribute("Gait", o.gait or "calm")
	m:SetAttribute("Mood", o.mood or "calm")
	m:SetAttribute("Hold", o.hold or "none")
	if o.seat then
		m:SetAttribute("Seat", o.seat)
	end
	self:put(o.at or who)
	m.Parent = folder()
	Tags:AddTag(m, "Person")
	pcall(Face.auto, m, true)
	return self
end
function Actor:put(place)
	local cf = self.run:mark(place)
	self.feet = cf
	self.way = nil
	self.root.CFrame = cf * CFrame.new(0, self.high, 0)
end
function Actor:head()
	local h = self.model:FindFirstChild("Head")
	return h and h.Position or self.feet.Position + V(0, 4.5, 0)
end
local function yawTo(from, dir) -- turn on the spot toward a direction, as much as this picture allows
	local a = math.atan2(-dir.X, -dir.Z)
	local b = math.atan2(-from.X, -from.Z)
	return (a - b + math.pi) % (2 * math.pi) - math.pi
end
function Actor:turnBy(dir, dt, rate)
	local d = yawTo(self.feet.LookVector, dir)
	local step = math.clamp(d, -rate * dt, rate * dt)
	self.feet *= CFrame.Angles(0, step, 0)
	return math.abs(d - step) < 0.02
end
function Actor.time(from, points, speed) -- how long a walk takes, the same sum as in step
	local long, at = 0, from
	for _, p in points do
		long += ((p.Position - at) * FLAT).Magnitude
		at = p.Position
	end
	return long / speed + 0.55
end
function Actor:walk(points, speed, gait)
	self.way, self.speed, self.now = points, speed, 0
	self.model:SetAttribute("Gait", gait or (speed > 9 and "run" or speed > 4.5 and "fast" or "calm"))
end
function Actor:step(dt)
	local way = self.way
	if way then
		local goal = way[1]
		local d = (goal.Position - self.feet.Position) * FLAT
		local left = d.Magnitude
		if #way > 1 and left < 0.6 or left < 0.05 then
			table.remove(way, 1)
			if #way == 0 then
				self.way, self.faceTo, self.now = nil, goal.LookVector, 0
			end
		else
			local ready = self:turnBy(d, dt, self.speed > 9 and 9 or 4.5)
			local want = self.speed * (ready and 1 or 0.25)
			if #way == 1 then -- he slows down before he stands
				want = math.min(want, math.sqrt(2 * 7 * left) + 0.15)
			end
			self.now += math.clamp(want - self.now, -14 * dt, 8 * dt)
			local go = math.min(left, self.now * dt)
			local at = self.feet.Position + d.Unit * go
			at = V(at.X, self.feet.Position.Y + (goal.Position.Y - self.feet.Position.Y) * math.min(1, go / math.max(left, 0.01)), at.Z)
			self.feet = self.feet.Rotation + at
		end
	elseif self.faceTo then
		if self:turnBy(self.faceTo, dt, 3.2) then
			self.faceTo = nil
		end
	end
	self.root.CFrame = self.feet * CFrame.new(0, self.high, 0)
	if self.look then -- the eyes follow a thing that moves
		local p = self.run:point(self.look)
		if p and (not self.looked or (p - self.looked).Magnitude > 0.05) then
			self.looked = p
			self.model:SetAttribute("LookAt", p)
		end
	end
end
function Actor:act(name, secs)
	self.model:SetAttribute("ActLen", secs)
	self.model:SetAttribute("Act", name)
	self.model:SetAttribute("ActAt", Clock.now())
end

-- ===== places
local Run = {}
Run.__index = Run
function Run:mark(name) -- where somebody stands: feet and direction
	if typeof(name) == "CFrame" then
		return name
	elseif type(name) == "table" then
		local who = type(name[1]) == "string" and (self.stands and self.stands[name[1]] or self.cast[name[1]] and self.cast[name[1]].feet)
		if who then -- a place beside a person: he stands there and looks at that person
			local at = who * V(name[2] or 0, name[3] or 0, name[4] or 0)
			local to = V(who.X, at.Y, who.Z)
			return (to - at).Magnitude > 0.1 and CFrame.lookAt(at, to) or who.Rotation + at
		end
		return CFrame.new(self:point(name)) * self.frame.Rotation
	end
	local cf = Places.mark(name)
	if not cf then
		complain("no mark", tostring(name))
		return self.frame
	end
	return cf
end
local function part(name) -- a mark for a camera or a lamp: the middle of the part
	local map = Places.map()
	local box = map and map:FindFirstChild("Marks")
	return box and box:FindFirstChild(name)
end
function Run:point(p)
	if typeof(p) == "Vector3" then
		return p
	elseif typeof(p) == "CFrame" then
		return p.Position
	elseif type(p) == "string" then
		if p == "you" then
			return self.cast.YOU and self.cast.YOU:head() or workspace.CurrentCamera.CFrame.Position
		elseif self.cast[p] then
			return self.cast[p]:head()
		end
		local m = part(p)
		if m then
			return m.Position
		end
		local man = Places.man(p)
		local head = man and man:FindFirstChild("Head")
		if head then
			return head.Position
		end
		local t = Places.thing(p)
		if t then
			return t:IsA("Model") and t:GetPivot().Position or t.Position
		end
		return self:mark(p).Position + V(0, 4.5, 0)
	elseif type(p) == "table" then
		if type(p[1]) == "string" then
			local o = V(p[2] or 0, p[3] or 0, p[4] or 0)
			local a = self.cast[p[1]]
			if a then
				return a.feet * o
			end
			local m = part(p[1])
			return (m and m.CFrame or self:mark(p[1])) * o
		end
		return self.frame * V(p[1], p[2], p[3])
	end
	complain("this is no place:", tostring(p))
	return self.frame.Position
end

-- ===== camera: a list of pieces, every piece knows where it starts and where it goes
local function other(self, who) -- whom somebody talks to: the next one of the cast
	for name, a in self.cast do
		if name ~= who and (a.feet.Position - self.cast[who].feet.Position).Magnitude < 14 then
			return a
		end
	end
	return nil
end
local PICTURE = {} -- ready pictures: camera, looks at, lens. Made for blocks: arms stay under the edge, nothing between lens and face
function PICTURE.close(self, who)
	local a = self.cast[who]
	local head = a:head()
	local front = a.feet.LookVector
	local b = other(self, who)
	if b then -- stay on one side of the two
		front = ((b.feet.Position - a.feet.Position) * FLAT).Unit
	end
	local side = front:Cross(Vector3.yAxis) * (self.side * (b and self:first(who, b.who) and 1 or -1) * (b and 1 or -1))
	return head + front * 3.7 + side * 1.5 + V(0, 0.05, 0), head - V(0, 0.1, 0), 24
end
function PICTURE.half(self, who)
	local pos, look = PICTURE.close(self, who)
	local a = self.cast[who]
	return look + (pos - look) * 1.9 + V(0, -0.35, 0), a:head() - V(0, 0.75, 0), 32
end
function PICTURE.over(self, from, to)
	local a, b = self.cast[from], self.cast[to]
	local p, q = a:head(), b:head()
	local way = ((q - p) * FLAT).Unit
	local side = way:Cross(Vector3.yAxis) * (self.side * (self:first(from, to) and 1 or -1))
	return p - way * 2.3 + side * 1.45 + V(0, 0.35, 0), q - way * 0.2 - V(0, 0.15, 0), 27
end
function PICTURE.two(self, one, two)
	local p, q = self.cast[one]:head(), self.cast[two]:head()
	local way = (q - p) * FLAT
	local side = way.Unit:Cross(Vector3.yAxis) * (self.side * (self:first(one, two) and 1 or -1))
	local mid = (p + q) / 2
	return mid + side * math.max(6.5, way.Magnitude * 1.7) + V(0, 0.1, 0), mid - V(0, 0.65, 0), 32
end
function Run:first(a, b) -- the line between two people always runs the same way
	return (self.order[a] or 99) < (self.order[b] or 99)
end
function Run:blast() -- the shake of an explosion that a word { "run", .. } has set off: whoever has the camera puts it on
	if not self.ran then
		return CFrame.identity
	end
	local ok, q = pcall(function()
		return require(here:FindFirstChild("Blast")).turn()
	end)
	return ok and typeof(q) == "Vector3" and CFrame.Angles(math.rad(q.X), math.rad(q.Y), math.rad(q.Z)) or CFrame.identity
end
local function aimed(self, w) -- the picture of one word: camera, looks at, lens
	for name, fn in PICTURE do
		local who = w[name]
		if who then
			local list = type(who) == "table" and who or { who }
			for _, n in list do
				if not self.cast[n] then
					complain("not in the cast:", tostring(n))
					return nil
				end
			end
			local pos, look, lens = fn(self, table.unpack(list))
			if w.up then
				pos += V(0, w.up, 0)
			end
			return pos, look, w.lens or lens, list[#list]
		end
	end
	local from, to = w[2] or w.from, w[3] or w.to
	return from and self:point(from), to and self:point(to), w.lens, type(to) == "string" and self.cast[to] and to or nil
end
function Run:camera(T, dt)
	local n = self.cam.n
	local list = self.cam.list
	while list[n + 1] and list[n + 1].at <= T + 1e-6 do
		n += 1
		local k = list[n]
		local pos, look, lens, who = aimed(self, k.word)
		local old = self.cam
		if k.kind == "move" then
			k.from = { old.pos or pos, old.look or look, old.lens or lens or 40 }
			k.to = { pos or k.from[1], look or k.from[2], lens or k.from[3] }
		else
			k.from = { pos or old.pos or self.frame.Position + V(0, 5, 10), look or old.look or self.frame.Position, lens or 40 }
			k.to = k.from
			if k.word.push then
				k.to = { k.from[1]:Lerp(k.from[2], k.word.push), k.from[2], k.from[3] }
			end
		end
		k.who, k.offset = who, who and self.cast[who] and k.to[2] - self.cast[who]:head() or nil
		self.cam.n = n
		self.cam.since = T
	end
	local k = list[n]
	if not k then
		return nil
	end
	local u = k.secs > 0 and ease(k.word.ease or (k.word.push and "even") or "soft", (T - k.at) / k.secs) or 1
	local target = k.to[2]
	if k.offset and k.word.follow ~= false then -- the camera man keeps the head where it was, a moment late
		local want = self.cast[k.who]:head() + k.offset
		k.now = k.now and k.now:Lerp(want, 1 - math.exp(-dt * 7)) or want
		target = k.now
	end
	local pos, look = k.from[1]:Lerp(k.to[1], u), (k.kind == "move" and k.from[2] or target):Lerp(target, u)
	local lens = k.from[3] + (k.to[3] - k.from[3]) * u
	self.cam.pos, self.cam.look, self.cam.lens = pos, look, lens
	local cf = Core.aim(pos, look, T, n * 3 + 1, k.word.hand or 0.15)
	if self.shake and T < self.shake.till then
		local s = self.shake
		local v = s.much * (s.till - T) / s.secs
		cf *= CFrame.Angles(math.rad(v * math.noise(T * 21, 1.3) * 2), math.rad(v * math.noise(T * 19, 7.7) * 2), 0)
	end
	return cf * self:blast(), lens
end

-- ===== the timetable: which word starts when, how long it takes
local WAITS = { line = true, wait = true, black = true }
local function long(run, w) -- seconds one word takes, feet = where people stand by then
	local kind = w[1]
	if kind == "line" then
		local l = Lines.get(w[2])
		if not l then
			complain("no line", tostring(w[2]))
		end
		return l and l.stay or 1.5
	elseif kind == "wait" then
		return w[2] or 0.5
	elseif kind == "black" or kind == "rain" or kind == "lamp" or kind == "shake" then
		return w[3] or w.secs or 0.5
	elseif kind == "slide" then
		return w[4] or w.secs or 1
	elseif kind == "act" then
		return w[4] or w.secs or 1.2
	elseif kind == "lead" then
		return (w.secs or 0.8) + (w.hold or 0.8)
	elseif kind == "walk" then
		local who, marks, how = w[2], w[3], w[4]
		if type(marks) ~= "table" or type(marks[2]) == "number" then -- one place, not a list of places
			marks = { marks }
		end
		w.points = {}
		for i, m in marks do
			w.points[i] = run:mark(m)
		end
		w.speed = type(how) == "number" and how or SPEED[how or "calm"] or 3
		w.gait = type(how) == "string" and how or nil
		local from = run.stands[who]
		run.stands[who] = w.points[#w.points]
		return from and Actor.time(from.Position, w.points, w.speed) or 2
	elseif kind == "put" then
		run.stands[w[2]] = run:mark(w[3])
	elseif kind == "turn" then
		return 0.8
	end
	return w.secs or 0
end
local function timetable(run, scene)
	local events, cams, now, last = {}, {}, 0, 0
	run.stands = {}
	for who, o in scene.cast or {} do
		run.stands[who] = run:mark(type(o) == "table" and o.at or type(o) == "string" and o or who)
	end
	for i, w in ipairs(scene) do
		local start = now + (w.late or 0)
		local secs = long(run, w)
		table.insert(events, { at = start, secs = secs, word = w, n = i })
		if w[1] == "shot" or w[1] == "move" then
			table.insert(cams, { at = start, kind = w[1], word = w })
			if type(w.move) == "table" then
				local m = table.clone(w.move)
				table.insert(m, 1, "move")
				table.insert(cams, { at = start + (m.late or 0.0001), kind = "move", word = m })
			end
		end
		local waits = w.wait
		if waits == nil then
			waits = WAITS[w[1]] or false
		end
		if waits then
			now = math.max(now, start + secs - (w.over or 0))
		end
		last = math.max(last, w[1] == "walk" and waits == false and 0 or start + (waits and secs or 0))
	end
	table.sort(events, function(a, b)
		return a.at < b.at or a.at == b.at and a.n < b.n
	end)
	table.sort(cams, function(a, b)
		return a.at < b.at
	end)
	local over = math.max(now, last)
	for i, c in cams do
		local till = cams[i + 1] and cams[i + 1].at or over
		c.secs = c.word.secs or (c.kind == "move" or c.word.push) and math.max(till - c.at, 0.05) or 0
	end
	return events, cams, over
end

-- ===== what every word does when its second has come
local DO = {}
function DO.line(run, w, e)
	local l = Lines.get(w[2])
	local who = l and l.who
	local a = who and run.cast[who]
	local where = w.radio and "radio" or w.phone and "phone" or a and a.model
	if not where and l then
		where = w.at and part(w.at) or l.fx or who ~= "YOU" and Places.man(who) or "head" -- his own voice has no place, you hear it in your head
	end
	if a then
		a.model:SetAttribute("Talk", w[2])
		a.model:SetAttribute("TalkAt", Clock.now())
	end
	Voice.play(w[2], where or "head", { scene = true, quiet = w.quiet, shout = w.shout })
	if who then
		run.spoke[who] = true
	end
	return e
end
function DO.act(run, w, e)
	local a = run.cast[w[2]]
	if a then
		if w.hold then
			a.model:SetAttribute("Hold", w.hold)
		end
		if w.look ~= nil then
			a.look, a.looked = w.look or nil, nil
			if not w.look then
				a.model:SetAttribute("LookAt", nil)
			end
		end
		a:act(w[3], e.secs)
	end
end
function DO.pose(run, w)
	local a = run.cast[w[2]]
	if a then
		if w.seat then
			a:put(w.seat)
			a.model:SetAttribute("Seat", w.seat)
		end
		a.model:SetAttribute("Pose", w[3])
	end
end
function DO.clip(run, w) -- { "clip", WHO, "BETRAY" } a recording of a real person (CutData2), false = back to what he does by himself
	local a = run.cast[w[2]]
	if a then
		a.model:SetAttribute("ClipSpace", CFrame.new(a.feet.Position) * a.feet.Rotation)
		a.model:SetAttribute("ClipAt", Clock.now() - (w.from or 0))
		a.model:SetAttribute("ClipCut", w.now or nil)
		a.model:SetAttribute("Clip", w[3] or nil)
	end
end
function DO.look(run, w)
	local a = run.cast[w[2]]
	if a then
		a.look, a.looked = w[3] or nil, nil
		if not w[3] then
			a.model:SetAttribute("LookAt", nil)
		end
	end
end
function DO.turn(run, w)
	local a = run.cast[w[2]]
	if a then
		a.faceTo = (run:point(w[3]) - a.feet.Position) * FLAT
	end
end
function DO.walk(run, w)
	local a = run.cast[w[2]]
	if a and w.points then
		a:walk(table.clone(w.points), w.speed, w.gait)
	end
end
function DO.hold(run, w)
	local a = run.cast[w[2]]
	if a then
		a.model:SetAttribute("Hold", w[3] or "none")
	end
end
function DO.mood(run, w)
	local a = run.cast[w[2]]
	if a then
		a.model:SetAttribute("Mood", w[3])
	end
end
function DO.put(run, w)
	local a = run.cast[w[2]]
	if a then
		a:put(w[3])
	end
end
function DO.face(run, w)
	local a = run.cast[w[2]]
	if a then
		Face.set(a.model, w[3], w[4])
	end
end
function DO.leave(run, w)
	local a = run.cast[w[2]]
	if a then
		run.cast[w[2]] = nil
		a.model:Destroy()
	end
end
function DO.flag(run, w)
	local map = Places.map()
	if map then
		local name = "F_" .. w[2]
		if run.flags[name] == nil then
			run.flags[name] = { map:GetAttribute(name) }
		end
		map:SetAttribute(name, w[3] == nil and true or w[3])
	end
end
function DO.slide(run, w, e)
	local t = Places.thing(w[2])
	if not t then
		complain("no thing", tostring(w[2]))
		return
	end
	local from = t:GetPivot()
	if not run.things[t] then
		run.things[t] = from
	end
	local to = typeof(w[3]) == "CFrame" and w[3] or from.Rotation + run:point(w[3])
	table.insert(run.slides, { thing = t, from = from, to = to, at = e.at, secs = math.max(e.secs, 0.03), ease = w[5] or w.ease })
end
function DO.lamp(run, w, e)
	local l = run.lamps and run.lamps:get(w[2])
	if l then
		table.insert(run.fades, { lamp = l, from = l.b or l.bright or 0, to = w[3] or 0, at = e.at, secs = math.max(e.secs, 0.03) })
	else
		complain("no lamp", tostring(w[2]))
	end
end
function DO.black(run, w, e)
	run.dark = { from = run.black or 0, to = w[2] or 1, at = e.at, secs = e.secs }
end
local mixer
function DO.sound(run, w)
	if mixer == nil then
		local ok, m = pcall(function()
			return require(here:FindFirstChild("Mix"))
		end)
		mixer = ok and m or false
	end
	if mixer then
		mixer.at(w[3] and run:point(w[3]) or nil, w[2], { loud = w[4] or w.loud, group = mixer.G and mixer.G.Scene, take = w.take })
	end
end
function DO.rain(run, w, e)
	run.rained = true
	Graphics.rain(w[2] or 0, e.secs)
end
function DO.thunder(_, w)
	if Graphics.flash then
		Graphics.flash((w[2] or 2) / 3)
	end
end
function DO.caption(_, w)
	HudText.caption(w[2])
end
function DO.shake(run, w, e)
	run.shake = { much = w[2] or 1, till = e.at + e.secs, secs = math.max(e.secs, 0.05) }
end
function DO.lead(run, w, e)
	run.leads = { to = w[2], at = e.at, secs = w.secs or 0.8, till = e.at + e.secs }
end
function DO.step(run, w, e) -- only "eyes": he goes there while he looks and listens
	run.goes = { to = run:mark(w[2]).Position, at = e.at, secs = w[3] or 1.5 }
end
function DO.run(run, w)
	run.ran = true
	w[2](run)
end
DO.wait = function() end
DO.shot, DO.move = DO.wait, DO.wait

-- ===== one showing
local function begin(id, scene)
	local run = setmetatable({ id = id, scene = scene, T = 0, cast = {}, order = {}, spoke = {}, flags = {}, things = {}, slides = {}, fades = {}, next = 1, side = scene.side or 1, black = 0, cam = { list = {}, n = 0 } }, Run)
	run.frame = CFrame.new()
	if scene.at then
		run.frame = run:mark(scene.at)
	end
	local names = {}
	for who in scene.cast or {} do
		table.insert(names, who)
	end
	table.sort(names, function(a, b) -- YOU is always the first of two
		return (a == "YOU" and "" or a) < (b == "YOU" and "" or b)
	end)
	for i, who in names do
		run.order[who] = i
		local o = scene.cast[who]
		run.cast[who] = Actor.new(run, who, type(o) == "table" and o or { at = o })
	end
	run.events, run.cam.list, run.over = timetable(run, scene)
	return run
end
local function hideReal(run) -- the man of the mission steps out of the picture while his copy plays
	run.hidden = {}
	for who in run.cast do
		local man = Places.man(who)
		if man and not man:GetAttribute("Stage") then
			for _, p in man:GetDescendants() do
				if p:IsA("BasePart") or p:IsA("Decal") then
					table.insert(run.hidden, { p, p.LocalTransparencyModifier })
					p.LocalTransparencyModifier = 1
				end
			end
		end
	end
end
function Run:clean()
	for who in self.spoke do
		pcall(Voice.stop, who)
	end
	for _, a in self.cast do
		pcall(Voice.stop, a.model)
		a.model:Destroy()
	end
	table.clear(self.cast)
	for _, r in self.hidden or {} do
		r[1].LocalTransparencyModifier = r[2]
	end
	local map = Places.map()
	for name, v in self.flags do
		if map then
			map:SetAttribute(name, v[1])
		end
	end
	for t, cf in self.things do
		if t.Parent then
			t:PivotTo(cf)
		end
	end
	if self.lit then
		Graphics.scene(nil)
	end
	if self.lamps then
		self.lamps:close()
	end
	if self.rained then
		Graphics.rain(workspace:GetAttribute("Rain") or 0, 0.5)
	end
end
function Run:light()
	local scene = self.scene
	if scene.air or scene.lamps then
		local air = scene.air
		if type(air) == "string" then
			local looks = RS:FindFirstChild("Look")
			local m = looks and looks:FindFirstChild(air)
			air = m and require(m) or nil
			air = air and (air.look or air) or {}
		end
		self.lamps = Lamps.new()
		self.lit = true
		Graphics.scene(air or {}, scene.lamps and self.lamps:cut(scene.lamps) or nil)
	end
end
function Run:step(dt)
	self.T += dt
	local T = self.T
	while true do
		local e = self.events[self.next]
		if not e or e.at > T then
			break
		end
		self.next += 1
		local fn = DO[e.word[1]]
		if fn then
			local ok, err = pcall(fn, self, e.word, e)
			if not ok then
				complain(self.id, "word", tostring(e.n), tostring(e.word[1]) .. ":", tostring(err))
			end
		else
			complain(self.id, "nobody knows the word", tostring(e.word[1]))
		end
	end
	for _, a in self.cast do
		a:step(dt)
	end
	for i = #self.slides, 1, -1 do
		local s = self.slides[i]
		local u = (T - s.at) / s.secs
		s.thing:PivotTo(s.from:Lerp(s.to, ease(s.ease, u)))
		if u >= 1 then
			table.remove(self.slides, i)
		end
	end
	for i = #self.fades, 1, -1 do
		local f = self.fades[i]
		local u = math.clamp((T - f.at) / f.secs, 0, 1)
		f.lamp.b = f.from + (f.to - f.from) * u
		if u >= 1 then
			table.remove(self.fades, i)
		end
	end
	if self.lamps then
		self.lamps:step(CFrame.identity, function(p)
			return self:point(p)
		end, T)
	end
	local d = self.dark
	if d then
		self.black = d.from + (d.to - d.from) * (d.secs > 0 and math.clamp((T - d.at) / d.secs, 0, 1) or 1)
	end
	return T < self.over
end

-- ===== playing
local current
local function film(run, o) -- our camera
	local shell
	shell = Shell.open({
		tag = run.id,
		longest = run.over + 30,
		skip = run.scene.skip ~= false and not o.still,
		cam = function(dt)
			if not run:step(dt) then
				local a = run.scene.after or {}
				local look = a.look and (run:point(a.look) - workspace.CurrentCamera.CFrame.Position)
				shell:close("end", { look = look and look.Magnitude > 0.1 and look.Unit or nil, blend = a.blend or 0, tool = a.tool })
				return run.last, run.lastFov
			end
			local cf, lens = run:camera(run.T, dt)
			cf, lens = cf or run.last or workspace.CurrentCamera.CFrame, lens or 40
			local size = workspace.CurrentCamera.ViewportSize
			local fov, bar = Core.screen(lens, size.X, size.Y)
			shell:frame(bar, run.black, 0)
			run.last, run.lastFov = cf, fov
			return cf, fov
		end,
	})
	return shell
end
local function eyes(run) -- his own eyes: a place, a direction he is led to, and a little freedom around it
	local stand = run.scene.stand and run:mark(run.scene.stand)
	local look = stand and stand.LookVector or workspace.CurrentCamera.CFrame.LookVector
	local free = run.scene.free or { 55, 30 }
	local own = Vector2.zero
	local start = workspace.CurrentCamera.CFrame
	local shell
	shell = Shell.open({
		tag = run.id,
		longest = run.over + 30,
		skip = run.scene.skip ~= false,
		things = run.scene.arms and { "camera", "look", "move", "act", "arms", "hud" } or { "camera", "look", "move", "act", "hud" },
		cam = function(dt)
			if not run:step(dt) then
				run.ended = true
				shell:close("end", { look = run.last and run.last.LookVector, blend = 0, tool = run.scene.after and run.scene.after.tool })
				return run.last, 70
			end
			local l = run.leads
			local g = run.goes
			if stand and g then -- some steps: soft at both ends, the head goes a little down with each of them
				g.from = g.from or stand.Position
				local u = math.clamp((run.T - g.at) / g.secs, 0, 1)
				stand = CFrame.new(g.from:Lerp(g.to, ease("soft", u)) - V(0, u < 1 and 0.07 * math.abs(math.sin((run.T - g.at) * 6)) * math.sin(math.pi * u) or 0, 0))
			end
			local eye = stand and stand.Position + V(0, 4.5, 0) or Control.eye(look).Position
			if l and run.T <= l.till then
				local way = (run:point(l.to) - eye).Unit
				local k = 1 - math.exp(-dt * 3.2 / math.max(l.secs, 0.1))
				look = look:Lerp(way, k).Unit
				own = own:Lerp(Vector2.zero, k)
			end
			own = Vector2.new(math.clamp(own.X, -free[1], free[1]), math.clamp(own.Y, -free[2], free[2]))
			local cf = CFrame.lookAt(eye, eye + look) * CFrame.Angles(0, math.rad(own.X), 0) * CFrame.Angles(math.rad(own.Y), 0, 0)
			local up, side = Core.hand(run.T, 5, 0.18) -- he breathes
			cf *= CFrame.Angles(math.rad(up), math.rad(side), 0)
			local into = E(run.T, 0, 0.6) -- from where he looked into the scene, softly
			if into < 1 then
				cf = start:Lerp(cf, into)
			end
			shell:frame(0, run.black, 0)
			run.last = cf
			return cf * run:blast(), 70
		end,
	})
	if shell then
		for _, c in Shell.thumb(function(d)
			own += d
		end) do
			shell:own(c)
		end
	end
	return shell
end
local kept -- a scene with stay = true: its people stay as they are (a choice comes in between) until the next scene, the next beat or Stage.stop
local function keep(run)
	kept = run
	local beat, phase = workspace:GetAttribute("Beat"), workspace:GetAttribute("Phase")
	task.spawn(function()
		while kept == run do
			if workspace:GetAttribute("Beat") ~= beat or workspace:GetAttribute("Phase") ~= phase then
				Stage.stop()
				return
			end
			task.wait(0.2)
		end
	end)
end
function Stage.play(id, o)
	o = o or {}
	if id == "intro" or id == "home" then
		return require(here:WaitForChild("Film")).play(id, o)
	end
	local scene = find(id)
	if not scene then
		complain("no scene is called", tostring(id))
		return "error"
	end
	local before = kept -- the people of the piece before stand there until the new ones do
	kept = nil
	Stage.stop()
	local ok, run = pcall(begin, id, scene)
	if before then
		before:clean()
	end
	if not ok then
		warn("[Stage] " .. id .. ": " .. tostring(run))
		return "error"
	end
	current = run
	local how = "error"
	if scene.mode == "free" then
		hideReal(run)
		run:light()
		run.sleeper = coroutine.running()
		run.link = RunService.PreRender:Connect(function(dt)
			if Control.still() then -- the pause lies over everything
				return
			end
			local fine, more = pcall(run.step, run, math.min(dt, 0.1))
			local l = run.leads
			if fine and more and l and run.T <= l.till and Control.free("look") then
				local cam = workspace.CurrentCamera.CFrame
				local way = run:point(l.to) - cam.Position
				local yaw = yawTo(cam.LookVector, way)
				local pitch = math.asin(math.clamp(way.Unit.Y, -1, 1)) - math.asin(math.clamp(cam.LookVector.Y, -1, 1))
				local k = 1 - math.exp(-dt * 3 / math.max(l.secs, 0.1))
				Control.turn(math.deg(yaw) * k, math.deg(pitch) * k)
			end
			if not fine then
				warn("[Stage] " .. id .. ": " .. tostring(more))
				run:over_("error")
			elseif not more then
				run:over_("end")
			end
		end)
		function run.over_(self, result)
			if self.link then
				self.link:Disconnect()
				self.link = nil
				self:clean()
				self.how = result
				local s = self.sleeper
				self.sleeper = nil
				if s then
					task.spawn(s)
				end
			end
		end
		if not run.how then
			coroutine.yield()
		end
		how = run.how
	else
		local shell
		if scene.mode == "eyes" then
			shell = eyes(run)
		else
			shell = film(run, o)
		end
		if not shell then
			run:clean()
			current = nil
			return "error"
		end
		hideReal(run)
		run:light()
		run.shell = shell
		shell:own(function()
			if scene.stay and run.ended then
				keep(run)
			else
				run:clean()
			end
		end)
		if mixer ~= false then
			pcall(function()
				local M = require(here:FindFirstChild("Mix"))
				M.state("stage")
				shell:own(function()
					M.state("play")
				end)
			end)
		end
		how = shell:wait()
	end
	if current == run then
		current = nil
	end
	return how
end
function Stage.stop()
	if kept then
		kept:clean()
		kept = nil
	end
	local run = current
	if run then
		current = nil
		if run.over_ then
			run:over_("stop")
		elseif run.shell then
			run.shell:close("stop")
		end
	end
	Shell.stop()
end
function Stage.warm(id)
	if id == "intro" or id == "home" then
		require(here:WaitForChild("Film")).warm(id)
		return
	end
	local scene = find(id)
	local people = RS:FindFirstChild("People")
	local list = {}
	for who, o in scene and scene.cast or {} do
		local m = people and people:FindFirstChild(type(o) == "table" and o.body or who)
		if m then
			table.insert(list, m)
		end
	end
	if #list > 0 then
		game:GetService("ContentProvider"):PreloadAsync(list)
	end
end
function Stage.things(id) -- what a film that waits (Stage.warm) needs from the net: the Loader asks for it first
	return (id == "intro" or id == "home") and require(here:WaitForChild("Film")).things() or {}
end
function Stage.length(id)
	local scene = find(id)
	if not scene then
		return 0, {}
	end
	local run = begin(id, scene)
	local rows = {}
	for _, e in run.events do
		table.insert(rows, { e.at, e.word[1], tostring(e.word[2]) })
	end
	local over = run.over
	run:clean()
	return over, rows
end
function Stage.man(who)
	local a = current and current.cast[who]
	return a and a.model
end
function Stage.now() -- id and second of the scene that runs
	return current and current.id, current and current.T
end

return Stage
