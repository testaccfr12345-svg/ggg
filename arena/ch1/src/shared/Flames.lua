-- THE HIT: the small things that live (ReplicatedStorage.Flames, client only): candle flames, fire behind a door, sparks, the last arc of a generator, bullets on a car,
-- steam, tyre smoke, dust in a beam of light, papers and money in the wind, breath in the cold, drops on a windscreen.
--
-- `at` = Vector3, CFrame, Part, Model or Attachment (with the last three the effect goes along). Everything long gives back a handle:
--   handle:stop() it dies away by itself · handle:kill() gone at once · handle:dim(0..1) weaker, stronger
-- Nothing stays behind: when the map goes, after a fall (workspace.Run) and with Flames.clear() all of it is gone. A pause (workspace.PausedAt) holds every particle where it is.
-- How much is shown follows Graphics.level(), also while it runs.
--
-- Flames.candles(list, { size = 0.36, light = true }) -> church     list of places: the foot of every flame (the end of the wick)
--     church:draft(direction, strength 0..1, seconds)   a door opens: the flames lean one after the other, the gust runs through the room
--     church:out(i or nil) church:light(i)              one goes out with a thread of smoke, one is lit    church.power = 0..1.2 how bright all of them are together
-- Flames.fire(at, width, height, { heat = 1 }) -> handle            fire on the floor of a room, seen from a distance. Two or three pictures, no light of its own
-- Flames.fuse(at, { dir, strength = 1, seconds = 0.45, light = true, smoke = true })      a fuse box spits: one short bang of light, sparks that jump again on the floor
-- Flames.arc(a, b, { width = 0.5, up = Vector3, light = true }) -> handle                 a burning arc between two contacts
-- Flames.dying(at, { a, b, power = function(0..1), dark = function() }) -> handle         a generator dies: three coughs, one long last arc, dark, an ember. power leads the lamps of the house. Flames.DYING = seconds until it is dark
-- Flames.metal(hit, dir, { car = velocity })                        a bullet on the sheet metal of a car, on top of GunFx.hit: sparks in long bows. hit = RaycastResult or { Position, Normal }
-- Flames.steam(at, { dir, strength = 1 }) -> handle                 a radiator that was shot
-- Flames.tyre(at, { kind = "smoke" | "dust" | "salt" | "wet", flow = Vector3 }) -> handle   handle:slip(0..1, flow or nil) as often as you like. at = where the tyre touches the road, flow = how the road runs under it
-- Flames.scrape(at, { flow = Vector3 }) -> handle                   a car slides along a wall: handle:press(0..1, flow or nil). flow = how fast the car goes, the sparks trail behind it
-- Flames.tap(at, { normal, k = 1 })                                 a heavy ring taps on wood: the dust around it jumps once
-- Flames.spill(at, { width = 4, seconds = 1.5, kind = "salt" | "dust" }) -> handle      falls off an edge like a curtain (roof of a van, shelf, crate). at = middle of the edge, its RightVector runs along it
-- Flames.motes(at, { dir, long, r0, r1 } or { box = Vector3 }) -> handle                  dust in the cone of a lamp (at = the lamp), or in a box
-- Flames.papers(at, { kind = "paper" | "money", count = 30, seconds = nil, box = Vector3, wind = Vector3, floor = y }) -> handle      seconds = nil: all at once
-- Flames.breath(at or nil, { wind = Vector3 }) -> handle            nil = my own. handle.pace = 1 calm .. 2 after running, handle:say() a word goes out into the cold
-- Flames.drops(glass, { kind = "rain" | "salt", rain = 1 }) -> handle     drops on a pane. handle:rain(0..1) · handle:wipe(0..1) where the wiper is right now · handle.speed = studs a second of the car
-- Flames.wisp(at, seconds) -> handle                                a thread of smoke
-- Flames.map(map)                                                   what a map has tagged comes to life (MapLife calls it once the map stands), CollectionService:
--     Candle (part: flame on its upper side, or attachment; attribute Size), or the list `candles` in RS.Look.<map> = feet of the flames · Motes (attachment or part with Long, R0, R1: cone along its front; without Long the part is the box) · Steam (blows along its front, Strength)
--     Fire (part: width and height of the flames) · Papers (Kind paper or money, Every = seconds, Wind = Vector3: a few now and then)     attribute Lamp = id: goes out with that lamp of Graphics
-- Flames.draft(dir, strength, seconds)                              the gust for all candles there are
-- Flames.word({ "fx", name, place, more .. })                       the director's word fx: fuse THING · dying THING · papers MARK money 40 · steam THING 1 · metal THING · tap THING · scrape THING 1.3 · spill MARK salt 2 · draft MARK 0.8 · candles out | light · breath on | off | WHO
--                                                                   blast MARK 1 · blastfar MARK 1 · wave MARK 0.5 · off (all but what belongs to the place)
-- Flames.clear()                                                    everything of Flames, Debris and Blast. Flames.clear(true): what Flames.map has put up stays
-- Flames.fx                                                         tools for Debris and Blast, see below
local RS = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Late = require(RS:WaitForChild("Late")) -- modules that ask for us too, or that may not be there

local V3, ZERO, UP = Vector3.new, Vector3.zero, Vector3.yAxis
local random, clamp, noise, floor, min, max = math.random, math.clamp, math.noise, math.floor, math.min, math.max
local rgb = Color3.fromRGB

local Flames, Fx = {}, {}
Flames.fx = Fx

-- ===== tools =====
local SHARE = { [0] = 0.3, 0.45, 0.72, 1 } -- how much of everything on the four levels of the picture
local Graphics -- asked for late: it may want something from us one day
local function graphics()
	Graphics = Graphics or require(RS:WaitForChild("Graphics"))
	return Graphics
end
Fx.graphics = graphics
function Fx.level() -- 0 emergency, 1 low, 2 medium, 3 high
	return graphics().level()
end
function Fx.share()
	return SHARE[Fx.level()]
end
function Fx.many(n) -- so many of n on this phone, never none
	return max(1, floor(n * Fx.share() + 0.5))
end
function Fx.between(a, b)
	return a + (b - a) * random()
end

local pictures = {} -- FxIds is made by build/26_fx.lua, Ids are the pictures of the map look
for _, name in { "FxIds", "Ids" } do
	local m = RS:FindFirstChild(name)
	if m then
		table.insert(pictures, require(m))
	end
end
function Fx.picture(name) -- nil = not there (yet): that part of an effect stays away
	for _, list in pictures do
		local id = list[name]
		if type(id) == "number" then
			return "rbxassetid://" .. string.format("%.0f", id)
		elseif type(id) == "string" and string.find(id, "%d") then
			return string.find(id, "://", 1, true) and id or "rbxassetid://" .. id
		end
	end
	return nil
end

function Fx.seq(...) -- seq(time, value, time, value ..)
	local a, k = { ... }, {}
	for i = 1, #a, 2 do
		k[#k + 1] = NumberSequenceKeypoint.new(a[i], a[i + 1])
	end
	return NumberSequence.new(k)
end
function Fx.spread(share, ...) -- the same, every particle up to share bigger or smaller
	local a, k = { ... }, {}
	for i = 1, #a, 2 do
		k[#k + 1] = NumberSequenceKeypoint.new(a[i], a[i + 1], a[i + 1] * share)
	end
	return NumberSequence.new(k)
end
function Fx.tint(...) -- tint(time, colour, time, colour ..)
	local a, k = { ... }, {}
	for i = 1, #a, 2 do
		k[#k + 1] = ColorSequenceKeypoint.new(a[i], a[i + 1])
	end
	return ColorSequence.new(k)
end
local seq, spread, tint, between = Fx.seq, Fx.spread, Fx.tint, Fx.between
local TURN = NumberRange.new(0, 360)
Fx.TURN = TURN

local folder, host
function Fx.ghost(name, size, cframe, parent) -- a part nobody sees or touches
	local p = Instance.new("Part")
	p.Name, p.Size, p.CFrame, p.Transparency, p.Anchored = name, size, cframe, 1, true
	p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = false, false, false, false
	p.Parent = parent or Fx.folder()
	return p
end
function Fx.folder()
	if not folder or folder.Parent ~= workspace then
		folder = Instance.new("Folder")
		folder.Name = "Effects"
		folder.Parent = workspace
	end
	return folder
end
function Fx.host() -- stands at 0: Position of an attachment in it = place in the world
	if not host or not host:IsDescendantOf(workspace) then
		host = Fx.ghost("Host", V3(0.2, 0.2, 0.2), CFrame.identity)
	end
	return host
end
function Fx.aim(at, dir) -- a CFrame whose upper side looks along dir: that is the way an emitter blows
	local d = dir.Magnitude > 1e-4 and dir.Unit or UP
	local side = d:Cross(math.abs(d.X) < 0.9 and Vector3.xAxis or Vector3.zAxis).Unit
	return CFrame.fromMatrix(at, side, d)
end
function Fx.at(at) -- an attachment there, and whether it is ours
	if typeof(at) == "Instance" then
		if at:IsA("Attachment") then
			return at, false
		end
		local a = Instance.new("Attachment")
		a.Parent = at:IsA("Model") and (at.PrimaryPart or at:FindFirstChildWhichIsA("BasePart", true)) or at
		return a, true
	end
	local a = Instance.new("Attachment")
	a.CFrame = typeof(at) == "CFrame" and at or CFrame.new(at)
	a.Parent = Fx.host()
	return a, true
end
local function spot(at) -- only the place, as a CFrame
	if typeof(at) == "Instance" then
		return at:IsA("Attachment") and at.WorldCFrame or at:IsA("Model") and at:GetPivot() or at.CFrame
	end
	return typeof(at) == "CFrame" and at or CFrame.new(at)
end
Fx.spot = spot

local rays = RaycastParams.new()
rays.FilterType, rays.IgnoreWater = Enum.RaycastFilterType.Exclude, true
function Fx.ray(from, way) -- what stands in the way in the world: no people, no camera things, no invisible borders
	local c = game:GetService("Players").LocalPlayer
	local skip = { workspace.CurrentCamera, folder, c and c.Character, workspace:FindFirstChild("Enemies"), workspace:FindFirstChild("BulletHoles") }
	local list = {}
	for _, i in pairs(skip) do
		table.insert(list, i)
	end
	rays.FilterDescendantsInstances = list
	for _ = 1, 3 do
		local hit = workspace:Raycast(from, way, rays)
		if not hit or hit.Instance.Transparency < 0.95 or hit.Instance:IsA("Terrain") or hit.Instance:GetAttribute("Surface") then -- Surface = the invisible wall behind a house front
			return hit
		end
		table.insert(list, hit.Instance)
		rays.FilterDescendantsInstances = list
	end
	return nil
end

-- how much light a place gets from the map's lamps, the sky and the sun. For small bursts at a wall: there the engine lights particles from cells of 4 studs, and in a cell
-- that is half wall it is night, so white plaster dust would be black smoke. Emitters that use it have LightInfluence 0
local Kit = Late.get("LookKit")
local Lighting = game:GetService("Lighting")
local function square(c)
	return V3(c.R * c.R, c.G * c.G, c.B * c.B)
end
function Fx.lit(p, tint)
	local sum = square(Lighting.Ambient) + (square(Lighting.OutdoorAmbient) - square(Lighting.Ambient)):Max(ZERO) * 0.6
	local sun = Lighting:GetSunDirection()
	if sun.Y > 0.02 and not Fx.ray(p, sun * 60) then
		sum += V3(1, 0.97, 0.92) * (0.5 * Lighting.Brightness)
	end
	if Late.has("LookKit", "rgb") then
		local best, second, k1, k2 = nil, nil, 0.03, 0.03
		for _, lamp in Kit.lamps do
			local l = lamp.light
			if l.Enabled and l.Parent then
				local k = 0.055 * l.Brightness * (l.Range + 4 - (l.Parent.WorldPosition - p).Magnitude) -- in a straight line down to nothing, as Studio does it for effects
				if k > k1 then
					best, second, k1, k2 = l, best, k, k1
				elseif k > k2 then
					second, k2 = l, k
				end
			end
		end
		for l, k in { [best or 1] = k1, [second or 2] = k2 } do
			if type(l) ~= "number" then
				local way = l.Parent.WorldPosition - p
				local hit = Fx.ray(p, way)
				if not hit or (hit.Position - p).Magnitude > way.Magnitude - 1.6 then -- its own shade does not count
					sum += square(l.Color) * min(k, 1.2)
				end
			end
		end
	end
	tint = tint or Color3.new(1, 1, 1)
	return Color3.new(tint.R * min(1, sum.X) ^ 0.5, tint.G * min(1, sum.Y) ^ 0.5, tint.B * min(1, sum.Z) ^ 0.5)
end

local frozen = false
local made = setmetatable({}, { __mode = "k" }) -- every emitter there is, for the pause
function Fx.emitter(parent, picture, set) -- blows along the upper side of its attachment. Without its picture it never comes into the world
	local e, id = Instance.new("ParticleEmitter"), Fx.picture(picture)
	e.Enabled, e.Rate, e.Texture = false, 0, id or ""
	for k, v in set do
		e[k] = v
	end
	if frozen then
		e.TimeScale = 0
	end
	made[e] = true
	e.Parent = id and parent or nil
	return e
end
function Fx.beam(picture, set)
	local b, id = Instance.new("Beam"), Fx.picture(picture)
	b.Texture, b.TextureMode, b.TextureLength, b.TextureSpeed = id or "", Enum.TextureMode.Stretch, 1, 0
	b.FaceCamera, b.LightEmission, b.LightInfluence, b.Segments = true, 1, 0, 1
	for k, v in set do
		b[k] = v
	end
	b.Parent = id and Fx.host() or nil
	return b
end

local Mix = Late.get("Mix")
function Fx.sound(where, name, o) -- a name Mix does not know stays silent
	pcall(Mix.at, where, name, o)
end
function Fx.loop(where, name, o) -- handle:stop(seconds) :volume(times, seconds), also when there is nothing to hear
	local ok, h = pcall(Mix.loop, where, name, o)
	return ok and h or { stop = function() end, volume = function() end, speed = function() end }
end

-- lamps of an effect. rows = { { kind = "PointLight", at = CFrame, color, range, angle, face } .. }. Only Graphics switches them on; we tell it how bright (attribute B0)
local Lamps = {}
Lamps.__index = Lamps
function Fx.lamps(id, rows, shadow)
	local list, ends = {}, {}
	for i, r in rows do
		local a = Fx.at(r.at)
		local l = Instance.new(r.kind or "PointLight")
		l.Color, l.Range, l.Brightness, l.Shadows, l.Enabled = r.color, r.range, 0, false, false
		if r.kind == "SpotLight" then
			l.Angle, l.Face = r.angle or 90, Enum.NormalId.Front
		end
		l:SetAttribute("B0", 0)
		l.Parent = a
		list[i], ends[i] = l, a
	end
	graphics().guest(id, list, { shadow = shadow })
	return setmetatable({ id = id, list = list, ends = ends }, Lamps)
end
function Lamps:set(i, brightness, color)
	local l = self.list[i]
	if l then
		l:SetAttribute("B0", brightness)
		if color then
			l.Color = color
		end
	end
end
function Lamps:gone()
	if self.id then
		graphics().guest(self.id, nil)
		self.id = nil
		for _, a in self.ends do
			a:Destroy()
		end
	end
end

-- everything that lives. o.step(o, dt, now) every frame · o.things = goes with it · o.till = when it stops by itself · o.last = seconds it needs to die away after stop()
-- o.off = told to stop · o.gone = at the very end · o.anchor = when this leaves the world the effect ends · o.quality = the level of the picture changed
local live, bound = {}, false
local standing = false -- while Flames.map puts up what belongs to the place
local watchAt = 0
Fx.now = 0 -- the clock of all effects: stands still in a pause
local Life = {}
Life.__index = Life
function Life:stop()
	if not self.ends and not self.dead then
		self.ends = Fx.now + (self.last or 0)
		if self.off then
			self:off()
		end
	end
end
function Life:kill()
	if not self.dead then
		self.dead = true
		if self.gone then
			self:gone()
		end
		for _, i in self.things do
			i:Destroy()
		end
		table.clear(self.things)
	end
end
function Life:dim() end
local function freeze(on)
	frozen = on
	for e in made do
		e.TimeScale = on and 0 or 1
	end
end
local told = {}
local function fail(o, err) -- one broken effect must not take the others with it
	o:kill()
	if not told[err] then
		told[err] = true
		warn("[Effects] " .. tostring(err))
	end
end
local function frame(dt)
	local paused = workspace:GetAttribute("PausedAt") ~= nil
	if paused ~= frozen then
		freeze(paused)
	end
	if paused then
		return
	end
	debug.profilebegin("Effects")
	dt = min(dt, 0.1)
	local now = Fx.now + dt
	Fx.now = now
	local look = now >= watchAt
	if look then
		watchAt = now + 0.5
	end
	for i = #live, 1, -1 do
		local o = live[i]
		if not o.dead then
			if o.ends and now >= o.ends or look and o.anchor and not o.anchor:IsDescendantOf(workspace) then
				o:kill()
			elseif o.till and now >= o.till then
				o:stop()
			end
			if not o.dead and o.step then
				local ok, err = pcall(o.step, o, dt, now)
				if not ok then
					fail(o, err)
				end
			end
		end
		if o.dead then
			table.remove(live, i)
		end
	end
	if #live == 0 then
		RunService:UnbindFromRenderStep("Effects")
		bound = false
	end
	debug.profileend()
end
function Fx.live(o)
	setmetatable(o, o.kind or Life)
	o.born, o.things, o.place = Fx.now, o.things or {}, standing
	table.insert(live, o)
	if not bound then
		bound = true
		RunService:BindToRenderStep("Effects", 208, frame) -- after the cars, the guns and the camera
	end
	return o
end
function Fx.later(seconds, fn) -- on the clock of the effects
	return Fx.live({ till = Fx.now + seconds, off = fn })
end
function Fx.count()
	return #live
end
local resets, watching = {}, false
local home -- the map whose tags are alive
function Fx.onReset(fn)
	table.insert(resets, fn)
end
function Flames.clear(places) -- true = what belongs to the place stays
	for _, o in table.clone(live) do
		if not (places and o.place) then
			o:kill()
		end
	end
	if places then
		return
	end
	for _, fn in resets do
		fn()
	end
	if folder then
		folder:Destroy()
		folder, host = nil, nil
	end
end
local function watch() -- once: what ends everything
	if watching then
		return
	end
	watching = true
	workspace:GetAttributeChangedSignal("Run"):Connect(function() -- a new try after a fall. What belongs to the place begins anew: candles that were blown out burn again
		Flames.clear()
		if home and home:IsDescendantOf(workspace) then
			Flames.map(home)
		end
	end)
	workspace.ChildRemoved:Connect(function(i)
		if string.sub(i.Name, 1, 4) == "Map_" then
			Flames.clear()
		end
	end)
	graphics().changed(function(level)
		for _, o in live do
			if o.quality and not o.dead and not o.ends then
				local ok, err = pcall(o.quality, o, level)
				if not ok then
					fail(o, err)
				end
			end
		end
	end)
end
task.spawn(watch)

-- ===== smoke and sparks that several of them use =====
local SOFT = "Smoke" -- the small soft cloud of the guns
local SPARK = {
	LightEmission = 1, LightInfluence = 0, Brightness = 3, Orientation = Enum.ParticleOrientation.VelocityParallel,
	Color = tint(0, rgb(255, 250, 235), 0.25, rgb(255, 214, 140), 0.7, rgb(255, 140, 56), 1, rgb(170, 52, 16)),
	Transparency = seq(0, 0, 0.7, 0.1, 1, 1),
}
local function sparks(parent, set) -- flying metal: long while it is fast. A particle that follows its way flies toward the right edge of its picture, minus = long that way
	local all = table.clone(SPARK)
	for k, v in set do
		all[k] = v
	end
	return Fx.emitter(parent, "FxSpark", all)
end
Fx.sparks = sparks
local HOP = { -- sparks that hit the floor jump once more
	Size = spread(0.4, 0, 0.09, 1, 0.03), Squash = NumberSequence.new(-1.5), Speed = NumberRange.new(4, 13), SpreadAngle = Vector2.new(72, 72),
	Lifetime = NumberRange.new(0.12, 0.34), Drag = 1.5, Acceleration = V3(0, -58, 0),
}

function Flames.wisp(at, seconds, o)
	o = o or {}
	local a, own = Fx.at(at)
	local home = Fx.at(a.WorldPosition)
	local big = o.size or 1
	local e = Fx.emitter(home, SOFT, {
		Size = seq(0, 0.03 * big, 0.3, 0.09 * big, 1, 0.34 * big), Lifetime = NumberRange.new(1.5, 2.3), Speed = NumberRange.new(0.75, 0.95), SpreadAngle = Vector2.new(3, 3),
		Rotation = TURN, RotSpeed = NumberRange.new(-20, 20), Color = ColorSequence.new(o.color or rgb(196, 200, 208)), LightInfluence = 0.55,
		Transparency = seq(0, 1, 0.06, 0.72, 0.5, 0.86, 1, 1), Acceleration = o.wind or ZERO,
	})
	local rate = 9 + 13 * Fx.share()
	e.Rate, e.Enabled = rate, true
	return Fx.live({
		things = { e, home, own and a or nil }, till = Fx.now + seconds, last = 2.3, anchor = a,
		step = function(self, _, now)
			if not self.ends then -- the foot of the thread wanders a little: that is what makes it curl
				local t = now * 1.3
				home.CFrame = CFrame.new(a.WorldPosition + V3(noise(t, 0.3, self.born), 0, noise(t, 7.7, self.born)) * (0.10 * big))
				e.Rate = rate * clamp((self.till - now) / seconds * 1.6, 0.25, 1)
			end
		end,
		off = function()
			e.Enabled = false
		end,
	})
end

-- ===== candles =====
-- one Beam per flame, from the wick to the tip. The tip is moved, so the flame bends in the real direction from wherever one looks
local Church = setmetatable({}, { __index = Life })
Church.__index = Church
local STILL = NumberSequence.new(0)
function Church:draft(dir, strength, seconds)
	local flat = V3(dir.X, 0, dir.Z)
	self.gust = { dir = flat.Magnitude > 0.01 and flat.Unit or Vector3.xAxis, k = clamp(strength or 0.7, 0, 1), long = seconds or 1.6, at = Fx.now, from = math.huge }
	for _, f in self.flames do
		self.gust.from = min(self.gust.from, f.foot:Dot(self.gust.dir))
	end
end
local function blow(g, f, now) -- how strong the gust is at this candle now: it runs through the room, comes fast, goes slowly, and is never even
	local t = now - g.at - (f.foot:Dot(g.dir) - g.from) / 22
	if t <= 0 then
		return 0
	end
	local k = t < 0.16 and t / 0.16 or t < g.long and 1 or math.exp(-(t - g.long) * 2.6)
	if k < 0.004 then
		return 0, t > g.long + 3
	end
	return g.k * k * (0.72 + 0.42 * noise(now * 2.3, f.seed) + 0.34 * noise(now * 7.1, f.seed + 9))
end
function Church:out(i)
	for k, f in self.flames do
		if (i == nil or i == k) and f.want > 0 then
			f.want = 0
			if self.smokes < Fx.many(8) then
				self.smokes += 1
				Flames.wisp(f.at or f.foot, 1.5 + random(), { size = self.size * 2.4 })
				Fx.later(3, function()
					self.smokes -= 1
				end)
			end
		end
	end
end
function Church:light(i)
	local f = self.flames[i]
	if f and f.want == 0 then
		f.want, f.pop = 1, 1
	end
end
function Church:lit()
	local n = 0
	for _, f in self.flames do
		n += f.want
	end
	return n
end
function Church:quality(level)
	self.near = level >= 3 and 60 or level == 2 and 40 or 24 -- studs in which every flame moves in every frame
	for i, h in self.halos do
		h.glow.Enabled = i <= Fx.many(#self.halos)
	end
end
function Church:step(dt, now)
	self.n += 1
	local eye = workspace.CurrentCamera.CFrame.Position
	local g, over, sum = self.gust, true, 0
	for i, f in self.flames do
		local close = (f.foot - eye).Magnitude < self.near
		if close or (i + self.n) % 5 == 0 or f.life ~= f.want then
			local dt2 = close and dt or dt * 5
			if f.life ~= f.want then
				f.life = f.want > f.life and min(1, f.life + dt * 3.2) or max(0, f.life - dt * 7)
				f.beam.Enabled = f.life > 0.02
			end
			f.pop = max(0, f.pop - dt * 1.8)
			local k = 0
			if g then
				local s, done = blow(g, f, now)
				k, over = s, over and done
			end
			if f.at then -- somebody carries it: the flame stays a little behind
				local p = f.at.WorldPosition
				f.drag = f.drag:Lerp((p - f.foot) / max(dt2, 1e-3), min(1, dt2 * 9))
				f.foot = p
				f.a0.CFrame = CFrame.fromMatrix(p, UP, Vector3.xAxis)
			end
			-- where the tip wants to be, and a flame has hardly any weight: a quick soft spring
			local push = (g and g.dir * (k * 1.35) or ZERO) - f.drag * 0.10 + V3(noise(now * 0.7, f.seed), 0, noise(now * 0.6, f.seed + 4)) * 0.09
			f.v += (V3(push.X, 0, push.Z) - f.lean) * (dt2 * 900) - f.v * min(0.9, dt2 * 26)
			f.lean += f.v * min(dt2, 0.05)
			local l = f.lean.Magnitude
			local a = math.atan(l) -- radians from upright
			local side = l > 1e-3 and f.lean / l or Vector3.xAxis
			local wild = min(1, k)
			local tall = f.h * f.life * (1 + 0.05 * noise(now * 1.1, f.seed + 2) + 0.03 * noise(now * 6, f.seed + 3) - 0.38 * wild + 0.20 * wild * noise(now * 11, f.seed) + 0.35 * f.pop * (1 - f.pop) * 4 * 0.5)
			local tip = f.foot + (UP * math.cos(a) + side * math.sin(a)) * tall
			local b = min(1.45, a * 1.5) -- the tip bends more than the foot
			f.a1.CFrame = CFrame.fromMatrix(tip, UP * math.cos(b) + side * math.sin(b), UP:Cross(side))
			f.beam.CurveSize0, f.beam.CurveSize1 = tall * 0.42, tall * 0.34
			local wide = (f.w * (1 - 0.18 * wild)) * (0.4 + 0.6 * f.life)
			if math.abs(wide - f.wide) > f.w * 0.03 then
				f.wide = wide
				f.beam.Width0, f.beam.Width1 = wide, wide
			end
			f.shine = f.life * (1 - 0.45 * wild)
		else
			over = false
		end
		sum += f.shine
	end
	if g and over then
		self.gust = nil
	end
	local n = max(1, #self.flames)
	self.power = sum / n * (1 + 0.07 * noise(now * 2.1, 3.3) + 0.04 * noise(now * 6.3, 8.8))
	if self.n % 3 == 0 then
		for _, h in self.halos do
			local s = 0
			for _, f in h.list do
				s += f.shine
			end
			s = floor(clamp(s / #h.list * (1 + 0.06 * noise(now * 3, h.seed)), 0, 1) * 24 + 0.5)
			if s ~= h.s then
				h.s = s
				h.glow.Brightness = s / 24 * 1.25
			end
			local f = h.list[1]
			if f.at then
				h.at.Position = f.foot + UP * f.h * 0.5
			end
		end
	end
end
function Church:off()
	for _, h in self.halos do
		h.glow.Enabled = false
	end
end
function Church:gone()
	self.power = 0
end
function Flames.candles(list, o)
	o = o or {}
	local size = o.size or 0.36
	local self = { kind = Church, flames = {}, halos = {}, things = {}, n = 0, smokes = 0, size = size, power = 1, near = 60 }
	for i, at in list do
		local moves = typeof(at) == "Instance"
		local a = moves and Fx.at(at) or nil
		local foot = a and a.WorldPosition or spot(at).Position
		local h = size * between(0.84, 1.14)
		local f = {
			at = a, foot = foot, h = h, w = h * 0.64, wide = 0, seed = random() * 200, lean = ZERO, v = ZERO, drag = ZERO, life = 1, want = 1, pop = 0, shine = 1,
			a0 = Fx.at(CFrame.fromMatrix(foot, UP, Vector3.xAxis)), a1 = Fx.at(foot + UP * h),
		}
		f.beam = Fx.beam("FxFlame", { Attachment0 = f.a0, Attachment1 = f.a1, Segments = 6, Transparency = STILL, Brightness = 1.7 })
		self.flames[i] = f
		for _, x in { f.beam, f.a0, f.a1 } do
			table.insert(self.things, x)
		end
		if a and a ~= at then
			table.insert(self.things, a)
		end
	end
	if o.light ~= false then -- soft light in the air, one for candles that stand together
		for _, f in self.flames do
			local best
			for _, h in self.halos do
				if not f.at and not h.list[1].at and (h.list[1].foot - f.foot).Magnitude < size * 4.5 then
					best = h
					break
				end
			end
			if best then
				table.insert(best.list, f)
			else
				table.insert(self.halos, { list = { f }, seed = random() * 90, s = -1 })
			end
		end
		for _, h in self.halos do -- particles, not beams: they fade softly where they meet a wall. A few lie over each other and come and go, so the light lives by itself
			local mid = ZERO
			for _, f in h.list do
				mid += f.foot + UP * f.h * 0.5
			end
			mid /= #h.list
			h.at = Fx.at(mid)
			h.glow = Fx.emitter(h.at, "Glow", {
				Size = spread(0.12, 0, size * (2.0 + 0.5 * math.sqrt(#h.list)), 1, size * (2.1 + 0.55 * math.sqrt(#h.list))), Lifetime = NumberRange.new(2.4, 4.2), Speed = NumberRange.new(0), LockedToPart = h.list[1].at ~= nil,
				LightEmission = 1, LightInfluence = 0, Color = ColorSequence.new(rgb(255, 176, 92)), Transparency = seq(0, 1, 0.25, 0.80, 0.75, 0.80, 1, 1), ZOffset = 0.05,
			})
			table.insert(self.things, h.at)
			h.glow.Rate = 0.75
			h.glow:Emit(2)
		end
	end
	Fx.live(self)
	self:quality(Fx.level())
	return self
end

-- ===== fire on the floor of a room =====
function Flames.fire(at, width, height, o)
	o = o or {}
	local cf = spot(at)
	local size = max(width * 0.62, height * 1.02) -- the flames fill the lower half of their picture, their foot is near its lower edge
	local home = Fx.ghost("Fire", V3(max(0.2, width * 0.55), 0.2, 0.6), cf * CFrame.new(0, size * 0.86, 0))
	local e = Fx.emitter(home, "FxFire", {
		Size = spread(0.16, 0, size * 0.92, 0.5, size, 1, size * 0.94), Lifetime = NumberRange.new(2.4, 3.6), Speed = NumberRange.new(0), Rotation = NumberRange.new(-3, 3),
		FlipbookLayout = Enum.ParticleFlipbookLayout.Grid4x4, FlipbookMode = Enum.ParticleFlipbookMode.Loop, FlipbookStartRandom = true, FlipbookFramerate = NumberRange.new(11, 16), FlipbookBlendFrames = true,
		Orientation = Enum.ParticleOrientation.FacingCameraWorldUp, LightEmission = 1, LightInfluence = 0, Brightness = 1.4 * (o.heat or 1),
		Color = ColorSequence.new(o.color or rgb(255, 176, 118)), Transparency = seq(0, 1, 0.2, 0.12, 0.8, 0.12, 1, 1),
	})
	local self = {
		things = { e, home }, last = 1.2, power = 1,
		dim = function(self, v)
			self.power = v
			e.Brightness = 1.4 * (o.heat or 1) * v
			e.Enabled = v > 0.02
		end,
		quality = function()
			e.Rate = 0.55 + 0.75 * Fx.share()
		end,
		off = function()
			e.Enabled = false
		end,
	}
	Fx.live(self)
	self:quality()
	e.Enabled = true
	e:Emit(Fx.level() >= 2 and 2 or 1)
	return self
end

-- ===== electricity =====
local COLD = rgb(196, 212, 255)
local function glint(parent, size, color) -- one short soft flash in the air
	return Fx.emitter(parent, "Glow", {
		Size = seq(0, size * 0.8, 1, size), Lifetime = NumberRange.new(0.06), Speed = NumberRange.new(0), Rotation = TURN, Color = ColorSequence.new(color or COLD), Transparency = seq(0, 0.30, 0.5, 0.55, 1, 1),
		LightEmission = 1, LightInfluence = 0, Brightness = 2, ZOffset = 0.3,
	})
end
Fx.glint = glint
local arcs = 0
function Flames.arc(a, b, o)
	o = o or {}
	arcs += 1
	local A, ownA = Fx.at(a)
	local B, ownB = Fx.at(b)
	local up = o.up or UP
	local wide = o.width or 0.5
	local p0, p1 = Fx.at(A.WorldPosition), Fx.at(B.WorldPosition)
	local things = { p0, p1, ownA and A or nil, ownB and B or nil }
	local beams = {}
	for i = 1, 2 do -- the arc, and the one before it that still glows
		beams[i] = Fx.beam("FxArc", { Attachment0 = p0, Attachment1 = p1, Segments = 8, TextureLength = 0.25, Brightness = i == 1 and 4 or 1.6, Transparency = NumberSequence.new(i == 1 and 0 or 0.45), ZOffset = 0.05 })
		table.insert(things, beams[i])
	end
	local spit = sparks(p0, { Size = spread(0.4, 0, 0.11, 1, 0.03), Squash = NumberSequence.new(-1.8), Speed = NumberRange.new(5, 17), SpreadAngle = Vector2.new(60, 60), Lifetime = NumberRange.new(0.25, 0.6), Drag = 0.8, Acceleration = V3(0, -60, 0) })
	local halo = glint(p0, (A.WorldPosition - B.WorldPosition).Magnitude * 0.8 + 0.5)
	table.insert(things, spit)
	table.insert(things, halo)
	local lamp = o.light ~= false and Fx.lamps("arc" .. arcs, { { at = A.WorldPosition:Lerp(B.WorldPosition, 0.5) + up * 0.6, color = COLD, range = o.range or 26 } }) or nil
	local hum = Fx.loop(A, "arc_loop", { fade = 0.02 })
	return Fx.live({
		things = things, last = 0.35, next = 0, climb = 0, strength = 1, anchor = A,
		step = function(self, dt, now)
			if self.ends or now < self.next then
				return
			end
			self.next = now + 0.022 + 0.05 * random()
			local k = self.strength * (0.55 + 0.45 * random())
			local q0, q1 = A.WorldPosition, B.WorldPosition
			local way = q1 - q0
			local long = way.Magnitude
			self.climb = self.climb + dt * 3.2 + 0.03 -- hot air lifts it until it tears and starts anew at the bottom
			if self.climb > 0.55 + 0.6 * random() then
				self.climb = 0
			end
			local lift = up * (long * (0.12 + self.climb)) + V3(random() - 0.5, random() - 0.5, random() - 0.5) * (long * 0.35)
			local d0, d1 = (way * 0.5 + lift * 1.3).Unit, (way * 0.5 - lift * 1.3).Unit
			p0.CFrame, p1.CFrame = CFrame.lookAlong(q0, d0) * CFrame.Angles(0, math.pi / 2, 0), CFrame.lookAlong(q1, d1) * CFrame.Angles(0, math.pi / 2, 0) -- X runs along the arc
			local curve = long * (0.35 + 0.4 * self.climb)
			for i, x in beams do
				x:SetTextureOffset(random(0, 3) / 4)
				x.CurveSize0, x.CurveSize1 = curve * (i == 1 and 1 or 0.8), curve * (i == 1 and 1 or 0.8)
				local w = wide * (0.7 + 0.6 * random()) * (i == 1 and 1 or 1.3)
				x.Width0, x.Width1 = w, w
				x.Enabled = k > 0.05 and (i == 1 or random() < 0.6)
			end
			if lamp then
				lamp:set(1, (o.bright or 4) * k)
			end
			halo:Emit(1)
			if random() < 0.4 * k then
				spit:Emit(random(1, 3))
			end
		end,
		off = function()
			for _, x in beams do
				x.Enabled = false
			end
			if lamp then
				lamp:gone()
			end
			hum:stop(0.03)
		end,
		gone = function(self)
			if not self.ends then
				self:off()
			end
		end,
	})
end

local function hop(p, n, wait) -- sparks reach the floor and jump again
	local hit = Fx.ray(p, V3(0, -14, 0))
	if not hit then
		return
	end
	local h = p.Y - hit.Position.Y
	Fx.later((wait or 0) + math.sqrt(max(0.1, 2 * h / 60)) * between(0.9, 1.15), function()
		local pad = Fx.ghost("Hop", V3(1.2 + h * 0.8, 0.05, 1.2 + h * 0.8), CFrame.new(hit.Position + UP * 0.05))
		local e = sparks(pad, HOP)
		e:Emit(Fx.many(n))
		Fx.live({ things = { e, pad }, till = Fx.now + 0.4 })
	end)
end

function Flames.fuse(at, o)
	o = o or {}
	local cf = spot(at)
	local dir = (o.dir or cf.LookVector).Unit
	local k, long = o.strength or 1, o.seconds or 0.45
	local p = cf.Position + dir * 0.12
	local a = Fx.at(Fx.aim(p, (dir + UP * 0.25).Unit))
	local spit = sparks(a, { Size = spread(0.45, 0, 0.17, 1, 0.04), Squash = NumberSequence.new(-2.2), Speed = NumberRange.new(9, max(12, 30 * k ^ 0.5)), SpreadAngle = Vector2.new(48, 48), Lifetime = NumberRange.new(0.3, 0.8), Drag = 1.1, Acceleration = V3(0, -60, 0) })
	local flash = glint(a, 1.5 * k)
	local side = dir:Cross(UP).Magnitude > 0.1 and dir:Cross(UP).Unit or Vector3.xAxis
	local arc = Flames.arc(p - side * 0.28 * k - UP * 0.10, p + side * 0.24 * k + UP * 0.12, { width = 0.42 * k, light = o.light, bright = 5 * k, range = 24 })
	arc.till = Fx.now + long
	flash:Emit(2)
	spit:Emit(Fx.many(20 * k))
	hop(p, 12 * k)
	Fx.sound(cf.Position, "fuse_blow", { loud = k })
	if o.smoke ~= false then
		Fx.later(0.08, function()
			Flames.wisp(CFrame.new(p), 2.2, { size = 1.8 })
		end)
	end
	return Fx.live({
		things = { spit, flash, a }, till = Fx.now + long, last = 0.9, next = Fx.now + 0.12,
		step = function(self, _, now)
			if not self.ends and now >= self.next then -- it coughs a few more times, always less
				self.next = now + between(0.07, 0.17)
				local left = clamp((self.till - now) / long, 0, 1)
				spit:Emit(Fx.many(7 * k * left))
				flash:Emit(1)
			end
		end,
		gone = function()
			arc:kill()
		end,
	})
end

-- second, how long the arc burns, sparks, how much light the house has left afterwards
local COUGH = { { 0, 0.09, 9, 0.84 }, { 0.62, 0.15, 15, 0.66 }, { 0.98, 0.06, 5, 0.60 }, { 1.46, 1.12, 4, 0 } }
Flames.DYING = 2.58
function Flames.dying(at, o)
	o = o or {}
	local cf = spot(at)
	local a, b = o.a or cf * V3(-0.45, 0.1, -0.1), o.b or cf * V3(0.45, 0.1, -0.1)
	local mid = (spot(a).Position + spot(b).Position) / 2
	local home = Fx.at(Fx.aim(mid, UP))
	local spit = sparks(home, { Size = spread(0.45, 0, 0.17, 1, 0.04), Squash = NumberSequence.new(-2.2), Speed = NumberRange.new(8, 26), SpreadAngle = Vector2.new(75, 75), Lifetime = NumberRange.new(0.3, 0.85), Drag = 0.9, Acceleration = V3(0, -60, 0) })
	local ember = glint(home, 0.5, rgb(255, 96, 30))
	ember.Lifetime, ember.Transparency = NumberRange.new(2.6), seq(0, 0.2, 0.3, 0.45, 1, 1)
	local self = { things = { spit, ember, home }, last = 3, i = 0, power = 1, base = 1, till = Fx.now + Flames.DYING + 0.1 }
	function self.step(self, _, now)
		local t = now - self.born
		local c = COUGH[self.i + 1]
		if c and t >= c[1] then
			self.i += 1
			self.now, self.till2 = c, now + c[2]
			self.arc = Flames.arc(a, b, { width = 0.6, bright = 5, range = 30, up = o.up })
			spit:Emit(Fx.many(c[3]))
			hop(mid, c[3] * 0.7)
			Fx.sound(cf.Position, self.i < 4 and "generator_cough" or "generator_die", {})
		end
		local p = self.base
		if self.arc then
			local u = clamp(1 - (self.till2 - now) / self.now[2], 0, 1)
			if self.i == 4 then -- the last one: it takes all the light there is and gives it back in pieces
				self.arc.strength = 1.25 - 0.55 * u
				p = (1 - u) ^ 0.8 * self.base * (0.42 + 0.50 * noise(now * 17, 2.2)) + 0.06
			else
				p = self.base * (0.30 + 0.25 * noise(now * 23, 5.1))
			end
			if now >= self.till2 then
				self.arc:stop()
				self.arc, self.base = nil, self.now[4]
				if self.i == 4 then
					spit:Emit(Fx.many(26))
					hop(mid, 18)
					ember:Emit(1)
					Flames.wisp(CFrame.new(mid), 5, { size = 2.2 })
					Fx.later(0.7, function()
						if not self.dead then
							spit:Emit(2)
							hop(mid, 2)
						end
					end)
					if o.dark then
						task.spawn(o.dark)
					end
				end
			end
		elseif self.i > 0 and self.i < 4 then -- it catches itself, a bit weaker, and swings back
			local since = now - self.till2
			p = self.base * (1 - 0.22 * math.exp(-since * 5) * math.cos(since * 21))
		end
		p = clamp(p, 0, 1.1)
		if math.abs(p - self.power) > 0.01 or p == 0 and self.power ~= 0 then
			self.power = p
			if o.power then
				o.power(p)
			end
		end
	end
	function self.gone(self)
		if self.arc then
			self.arc:kill()
		end
	end
	return Fx.live(self)
end

-- ===== the chase =====
local hits, hitAt = {}, 0
Fx.onReset(function()
	hits = {}
end)
function Flames.metal(hit, dir, o)
	o = o or {}
	local p, n = hit.Position, hit.Normal
	local d = dir and dir.Unit or -n
	hitAt = hitAt % 6 + 1
	local h = hits[hitAt]
	if not h or not h.at:IsDescendantOf(workspace) then
		h = { at = Fx.at(p) }
		h.fly = sparks(h.at, { Size = spread(0.45, 0, 0.15, 1, 0.035), Squash = NumberSequence.new(-2.4), Speed = NumberRange.new(14, 44), SpreadAngle = Vector2.new(34, 34), Lifetime = NumberRange.new(0.18, 0.55), Drag = 1.3, Acceleration = V3(0, -62, 0) })
		h.flash = glint(h.at, 0.42, rgb(255, 214, 150))
		h.dust = Fx.emitter(h.at, SOFT, { Size = seq(0, 0.10, 0.3, 0.30, 1, 0.55), Lifetime = NumberRange.new(0.3, 0.55), Speed = NumberRange.new(1.5, 5), SpreadAngle = Vector2.new(28, 28), Drag = 4, Rotation = TURN, Transparency = seq(0, 0.55, 1, 1), LightInfluence = 1 })
		hits[hitAt] = h
	end
	h.at.CFrame = Fx.aim(p + n * 0.05, (d - n * (2 * d:Dot(n))) * 0.75 + n * 0.6 + UP * 0.15) -- they leave about the way a ball would bounce
	local color = typeof(hit) == "RaycastResult" and hit.Instance:IsA("BasePart") and hit.Instance.Color or rgb(120, 122, 128)
	h.dust.Color = ColorSequence.new(color:Lerp(rgb(190, 190, 190), 0.4))
	local flow = o.car or ZERO -- what comes off a moving car goes on with it
	h.fly.Acceleration = V3(0, -62, 0) + flow * 0.9
	h.fly:Emit(Fx.many(random(8, 14)))
	h.flash:Emit(1)
	h.dust:Emit(2)
	if random() < 0.5 then
		hop(p, 4)
	end
end

function Flames.steam(at, o)
	o = o or {}
	local a, own = Fx.at(at)
	local k = o.strength or 1
	local home = Fx.at(Fx.aim(a.WorldPosition, o.dir or a.WorldCFrame.LookVector))
	local e = Fx.emitter(home, "FxDust", {
		Size = spread(0.25, 0, 0.20, 0.25, 0.85, 1, 2.3 * k ^ 0.5), Lifetime = NumberRange.new(0.8, 1.6), Speed = NumberRange.new(6 * k, 16 * k), SpreadAngle = Vector2.new(9, 9), Drag = 2.6, Acceleration = V3(0, 3.4, 0) + (o.wind or ZERO),
		FlipbookLayout = Enum.ParticleFlipbookLayout.Grid4x4, FlipbookMode = Enum.ParticleFlipbookMode.OneShot, FlipbookBlendFrames = true, Rotation = TURN, RotSpeed = NumberRange.new(-50, 50),
		Color = ColorSequence.new(rgb(232, 236, 240)), LightInfluence = 0.75, Transparency = seq(0, 0.8, 0.08, 0.56, 0.5, 0.76, 1, 1),
	})
	local hiss = Fx.loop(a, "steam_hiss", { fade = 0.05 })
	local self = {
		things = { e, home, own and a or nil }, last = 1.5, anchor = a, power = 1,
		step = function(self, _, now) -- the pressure comes in pushes
			home.CFrame = Fx.aim(a.WorldPosition, o.dir or a.WorldCFrame.LookVector)
			if not self.ends then
				e.Rate = 42 * Fx.share() * self.power * (0.8 + 0.5 * noise(now * 3.1, self.born))
			end
		end,
		dim = function(self, v)
			self.power = v
			hiss:volume(v, 0.2)
		end,
		off = function()
			e.Enabled = false
			hiss:stop(0.4)
		end,
		gone = function(self)
			if not self.ends then
				hiss:stop(0)
			end
		end,
	}
	e.Enabled = true
	return Fx.live(self)
end

-- size at the end, seconds, colour, how thick, how much it rises, how many per second at full slip, how fast it is thrown (part of the road's speed)
local TYRE = {
	smoke = { 3.4, { 1.0, 1.9 }, rgb(206, 208, 212), 0.56, 2.2, 26, 0.42 },
	dust = { 3.1, { 0.9, 1.8 }, rgb(168, 146, 118), 0.58, 0.9, 24, 0.55 },
	salt = { 2.9, { 0.8, 1.6 }, rgb(236, 238, 242), 0.52, 0.5, 28, 0.58 },
	wet = { 2.4, { 0.35, 0.8 }, rgb(170, 182, 200), 0.62, 0.0, 34, 0.75 },
}
function Flames.tyre(at, o)
	o = o or {}
	local t = TYRE[o.kind or "smoke"] or TYRE.smoke
	local a, own = Fx.at(at)
	local home = Fx.at(a.WorldPosition)
	local e = Fx.emitter(home, "FxDust", {
		Size = spread(0.25, 0, 0.35, 0.18, t[1] * 0.42, 1, t[1]), Lifetime = NumberRange.new(t[2][1], t[2][2]), SpreadAngle = Vector2.new(13, 13), Drag = 1.5, Acceleration = V3(0, t[5], 0),
		FlipbookLayout = Enum.ParticleFlipbookLayout.Grid4x4, FlipbookMode = Enum.ParticleFlipbookMode.OneShot, FlipbookBlendFrames = true, Rotation = TURN, RotSpeed = NumberRange.new(-60, 60),
		Color = ColorSequence.new(o.color or t[3]), LightInfluence = 1, Transparency = seq(0, 0.9, 0.07, t[4], 0.45, t[4] + (1 - t[4]) * 0.45, 1, 1),
	})
	local grit = Fx.emitter(home, o.kind == "wet" and "FxDrops" or o.kind == "salt" and "FxSalt" or "ChipStone", { -- small stones, grains, drops
		Size = spread(0.4, 0, o.kind == "salt" and 0.9 or 0.05, 1, o.kind == "salt" and 0.8 or 0.04), Lifetime = NumberRange.new(0.25, 0.55), SpreadAngle = Vector2.new(20, 20), Drag = 0.6, Acceleration = V3(0, -50, 0),
		FlipbookLayout = Enum.ParticleFlipbookLayout.Grid2x2, FlipbookMode = Enum.ParticleFlipbookMode.Loop, FlipbookStartRandom = true, FlipbookFramerate = NumberRange.new(0), Rotation = TURN, RotSpeed = NumberRange.new(-400, 400),
		Color = ColorSequence.new(o.kind == "wet" and rgb(200, 210, 225) or (o.color or t[3]):Lerp(rgb(110, 104, 98), 0.4)), LightInfluence = 1, Transparency = seq(0, 0.1, 0.8, 0.2, 1, 1),
	})
	local self = {
		things = { e, grit, home, own and a or nil }, last = t[2][2], anchor = a, now = 0, flow = o.flow or V3(0, 0, 30),
		slip = function(self, v, flow)
			self.want, self.flow = clamp(v, 0, 1), flow or self.flow
		end,
		step = function(self)
			home.CFrame = Fx.aim(a.WorldPosition, self.flow.Unit + UP * 0.16)
			local v = self.ends and 0 or self.want or 0
			if math.abs(v - self.now) > 0.04 or v == 0 and self.now ~= 0 then
				self.now = v
				local s = Fx.share()
				local fast = self.flow.Magnitude * t[7]
				e.Rate, e.Enabled = t[6] * s * v, v > 0.03
				e.Speed = NumberRange.new(fast * 0.7, fast * 1.1)
				grit.Rate, grit.Enabled = (o.kind == "smoke" or o.kind == nil) and 5 * s * v or 22 * s * v, v > 0.25
				grit.Speed = NumberRange.new(fast * 0.6, fast * 1.4)
			end
		end,
		off = function()
			e.Enabled, grit.Enabled = false, false
		end,
	}
	return Fx.live(self)
end

function Flames.scrape(at, o)
	o = o or {}
	local a, own = Fx.at(at)
	local home = Fx.at(a.WorldPosition)
	local fly = sparks(home, { Size = spread(0.45, 0, 0.14, 1, 0.03), Squash = NumberSequence.new(-2.6), Speed = NumberRange.new(4, 20), SpreadAngle = Vector2.new(16, 24), Lifetime = NumberRange.new(0.22, 0.6), Drag = 0.8 })
	local grit = Fx.emitter(home, "FxDust", { -- what is ground off the wall
		Size = spread(0.25, 0, 0.2, 0.2, 0.7, 1, 1.7), Lifetime = NumberRange.new(0.5, 1.0), Speed = NumberRange.new(2, 7), SpreadAngle = Vector2.new(22, 22), Drag = 2, FlipbookLayout = Enum.ParticleFlipbookLayout.Grid4x4, FlipbookMode = Enum.ParticleFlipbookMode.OneShot,
		FlipbookBlendFrames = true, Rotation = TURN, Color = ColorSequence.new(o.color or rgb(168, 164, 156)), LightInfluence = 1, Transparency = seq(0, 0.7, 0.3, 0.72, 1, 1),
	})
	local self = {
		things = { fly, grit, home, own and a or nil }, last = 1, anchor = a, flow = o.flow or V3(0, 0, 30), want = 1, now = -1, down = 0,
		press = function(self, v, flow)
			self.want, self.flow = clamp(v, 0, 1), flow or self.flow
		end,
		step = function(self, _, now)
			local back = self.flow.Magnitude > 0.1 and -self.flow.Unit or UP
			home.CFrame = Fx.aim(a.WorldPosition, back + UP * 0.35)
			local v = self.ends and 0 or self.want * (0.7 + 0.6 * noise(now * 9, self.born)) -- metal on stone: it catches and lets go
			if math.abs(v - self.now) > 0.06 or v == 0 and self.now ~= 0 then
				self.now = v
				fly.Rate, fly.Enabled = 95 * Fx.share() * v, v > 0.03
				grit.Rate, grit.Enabled = 12 * Fx.share() * v, v > 0.1
				fly.Acceleration = V3(0, -60, 0) + self.flow * 0.5 -- they still have part of the speed of the car
			end
			if v > 0.3 and now > self.down then
				self.down = now + 0.16
				hop(a.WorldPosition + back * 1.5, 4)
			end
		end,
		off = function()
			fly.Enabled, grit.Enabled = false, false
		end,
	}
	return Fx.live(self)
end

function Flames.tap(at, o)
	o = o or {}
	local cf = spot(at)
	local n, k = o.normal or UP, o.k or 1
	local pad = Fx.ghost("Tap", V3(1.1 * k, 0.02, 1.1 * k), Fx.aim(cf.Position + n * 0.03, n))
	local light = Fx.lit(cf.Position + n * 0.6, rgb(206, 196, 178))
	local grains = Fx.emitter(pad, "FxMotes", { -- hop as high as a finger is wide and lie down again
		Size = spread(0.3, 0, 0.26, 1, 0.24), Lifetime = NumberRange.new(0.16, 0.30), Speed = NumberRange.new(1.2 * k, 2.6 * k), SpreadAngle = Vector2.new(24, 24), Acceleration = n * -17,
		FlipbookLayout = Enum.ParticleFlipbookLayout.Grid2x2, FlipbookMode = Enum.ParticleFlipbookMode.Loop, FlipbookStartRandom = true, FlipbookFramerate = NumberRange.new(0), Rotation = TURN,
		Color = ColorSequence.new(light), LightInfluence = 0, Transparency = seq(0, 0.25, 0.8, 0.35, 1, 1),
	})
	local haze = Fx.emitter(pad, "FxDust", {
		Size = spread(0.25, 0, 0.10 * k, 1, 0.42 * k), Lifetime = NumberRange.new(0.5, 0.9), Speed = NumberRange.new(0.25, 0.7), SpreadAngle = Vector2.new(50, 50), Drag = 2, FlipbookLayout = Enum.ParticleFlipbookLayout.Grid4x4, FlipbookMode = Enum.ParticleFlipbookMode.OneShot,
		FlipbookBlendFrames = true, Rotation = TURN, Color = ColorSequence.new(light), LightInfluence = 0, Transparency = seq(0, 0.8, 0.3, 0.84, 1, 1),
	})
	grains:Emit(Fx.many(9 * k))
	haze:Emit(Fx.many(4 * k))
	return Fx.live({ things = { grains, haze, pad }, till = Fx.now + 1 })
end

function Flames.spill(at, o)
	o = o or {}
	local cf = spot(at)
	local moves = typeof(at) == "Instance"
	local wide, dust = o.width or 4, o.kind == "dust"
	local hit = Fx.ray(cf.Position - UP * 0.1, V3(0, -40, 0))
	local high = o.high or hit and cf.Y - hit.Position.Y or 8
	local fall = math.sqrt(2 * max(0.5, high) / 44)
	local edge = Fx.ghost("Spill", V3(wide, 0.1, 0.25), cf)
	local color = o.color or dust and rgb(170, 160, 146) or rgb(236, 239, 244)
	local grains = Fx.emitter(edge, "FxSalt", {
		Size = spread(0.35, 0, 1.0, 1, 1.2), Lifetime = NumberRange.new(fall * 0.92, fall * 1.02), Speed = NumberRange.new(0, 0.8), EmissionDirection = Enum.NormalId.Bottom, SpreadAngle = Vector2.new(12, 12), Acceleration = V3(0, -44, 0), Squash = seq(0, 0, 1, 1.1),
		FlipbookLayout = Enum.ParticleFlipbookLayout.Grid2x2, FlipbookMode = Enum.ParticleFlipbookMode.Loop, FlipbookStartRandom = true, FlipbookFramerate = NumberRange.new(0), Color = ColorSequence.new(color), LightInfluence = 0.9, Transparency = seq(0, 0.2, 0.9, 0.3, 1, 1),
	})
	local veil = Fx.emitter(edge, "FxDust", {
		Size = spread(0.25, 0, 0.4, 0.4, 1.0, 1, 1.9), Lifetime = NumberRange.new(fall * 1.2, fall * 2), Speed = NumberRange.new(1, 3), EmissionDirection = Enum.NormalId.Bottom, SpreadAngle = Vector2.new(10, 10), Acceleration = V3(0, -17, 0) + (o.wind or ZERO), Drag = 0.6,
		FlipbookLayout = Enum.ParticleFlipbookLayout.Grid4x4, FlipbookMode = Enum.ParticleFlipbookMode.OneShot, FlipbookBlendFrames = true, Rotation = TURN, Color = ColorSequence.new(color), LightInfluence = 0.95, Transparency = seq(0, 0.75, 0.3, 0.74, 1, 1),
	})
	local long, wake = o.seconds or 1.5, 0
	return Fx.live({
		things = { grains, veil, edge }, till = Fx.now + long, last = fall * 2, anchor = moves and at or nil,
		step = function(self, _, now)
			if moves then
				edge.CFrame = spot(at)
			end
			if self.ends then
				return
			end
			local v = clamp((self.till - now) / long * 1.5, 0, 1) * (0.75 + 0.5 * noise(now * 4, self.born)) -- much at first, then it trickles
			grains.Rate, veil.Rate = 9 * wide * v * Fx.share(), 3.2 * wide * v * Fx.share()
			grains.Enabled, veil.Enabled = true, true
			if hit and now > wake and now > self.born + fall then -- where it lands it steams up
				wake = now + 0.13
				local p = edge.Position
				Fx.puff(V3(p.X, hit.Position.Y + 0.2, p.Z) + edge.CFrame.RightVector * (wide * between(-0.45, 0.45)), UP, color)
			end
		end,
		off = function()
			grains.Enabled, veil.Enabled = false, false
		end,
	})
end
local heaps, heapAt = {}, 0
Fx.onReset(function()
	heaps = {}
end)
function Fx.puff(p, dir, color, big) -- one small cloud of dust, four emitters take turns
	heapAt = heapAt % 4 + 1
	local h = heaps[heapAt]
	if not h or not h.at:IsDescendantOf(workspace) then
		h = { at = Fx.at(p) }
		h.e = Fx.emitter(h.at, "FxDust", {
			Lifetime = NumberRange.new(0.5, 1.0), Speed = NumberRange.new(0.6, 2.2), SpreadAngle = Vector2.new(75, 75), Drag = 3, FlipbookLayout = Enum.ParticleFlipbookLayout.Grid4x4, FlipbookMode = Enum.ParticleFlipbookMode.OneShot, FlipbookBlendFrames = true,
			Rotation = TURN, LightInfluence = 0.95, Transparency = seq(0, 0.7, 0.3, 0.78, 1, 1),
		})
		heaps[heapAt] = h
	end
	big = big or 1
	h.at.CFrame = Fx.aim(p, dir)
	h.e.Size = spread(0.25, 0, 0.3 * big, 1, 1.2 * big)
	h.e.Color = ColorSequence.new(color)
	h.e:Emit(2)
end

-- ===== in the air =====
function Flames.motes(at, o)
	o = o or {}
	local cf = spot(at)
	local size, home
	if o.box then
		size = o.box
		home = Fx.ghost("Motes", size, cf)
	else -- a cone lies along X of its part, the thin end at +X, there hangs the lamp
		local dir = (o.dir or -UP).Unit
		local long, r0, r1 = o.long or 9, o.r0 or 0.6, o.r1 or 4
		size = V3(long, r1 * 2, r1 * 2)
		home = Fx.ghost("Motes", size, CFrame.fromMatrix(cf.Position + dir * long / 2, -dir, dir:Cross(math.abs(dir.X) < 0.9 and Vector3.xAxis or Vector3.zAxis).Unit))
		o.partial = r0 / r1
	end
	local room = o.box and size.X * size.Y * size.Z or size.X * size.Y * size.Z * 0.35
	local e = Fx.emitter(home, "FxMotes", { -- seven grains in every picture
		Size = spread(0.35, 0, 0.9, 1, 1.0), Lifetime = NumberRange.new(5, 9), Speed = NumberRange.new(0.05, 0.22), SpreadAngle = Vector2.new(180, 180), Acceleration = o.wind or V3(0.012, -0.020, 0.008),
		Shape = o.box and Enum.ParticleEmitterShape.Box or Enum.ParticleEmitterShape.Cylinder, ShapeStyle = Enum.ParticleEmitterShapeStyle.Volume, ShapePartial = o.partial or 1,
		FlipbookLayout = Enum.ParticleFlipbookLayout.Grid2x2, FlipbookMode = Enum.ParticleFlipbookMode.Loop, FlipbookStartRandom = true, FlipbookFramerate = NumberRange.new(0), Rotation = TURN, RotSpeed = NumberRange.new(-5, 5),
		Color = ColorSequence.new(o.color or rgb(255, 238, 208)), LightEmission = 1, LightInfluence = 0, Transparency = seq(0, 1, 0.2, 0.42, 0.45, 0.72, 0.65, 0.40, 1, 1),
	})
	local self = {
		things = { e, home }, last = 9, anchor = typeof(at) == "Instance" and at or nil,
		dim = function(_, v) -- with the lamp
			e.Brightness = v
		end,
		quality = function()
			e.Rate = clamp(room / 26, 5, 34) * (o.much or 1) * Fx.share() / 7
		end,
		off = function()
			e.Enabled = false
		end,
	}
	Fx.live(self)
	self:quality()
	e.Enabled = true
	e:Emit(floor(e.Rate * 6)) -- it hangs there already when one comes in
	return self
end

function Flames.papers(at, o)
	o = o or {}
	local money = o.kind == "money"
	local cf = spot(at)
	local box = o.box or V3(2, 1, 2)
	local ground = o.floor
	if not ground then
		local hit = Fx.ray(cf.Position, V3(0, -60, 0))
		ground = hit and hit.Position.Y
	end
	local wind = o.wind or V3(0, 0, 0)
	local count = Fx.many(o.count or 30)
	local fall, high = 3.4, ground and max(0.5, cf.Position.Y - ground) or 14
	local long = clamp((high + (o.up or 5) * 0.35) / fall, 0.8, 9)
	local home = Fx.ghost("Papers", box, cf)
	local size = money and 0.42 or 0.64
	local e = Fx.emitter(home, money and "FxNote" or "FxPaper", {
		Size = spread(0.10, 0, size, 1, size), Lifetime = NumberRange.new(long * 0.86, long * 1.12), Speed = NumberRange.new((o.up or 5) * 0.3, (o.up or 5) * 1.4), SpreadAngle = Vector2.new(65, 65),
		Drag = 1.8, Acceleration = V3(wind.X * 1.25, -fall * 1.25, wind.Z * 1.25), -- the air holds a sheet: it falls evenly and goes with the wind
		FlipbookLayout = Enum.ParticleFlipbookLayout.Grid4x4, FlipbookMode = Enum.ParticleFlipbookMode.Loop, FlipbookStartRandom = true, FlipbookFramerate = NumberRange.new(9, 22), FlipbookBlendFrames = false,
		Rotation = TURN, RotSpeed = NumberRange.new(-120, 120), LightInfluence = 1, Transparency = seq(0, 0, 0.94, 0, 1, 1),
	})
	local pad, down
	if ground then -- what has come down lies there, flat, for a while
		pad = Fx.ghost("Down", V3(box.X + high * 1.2, 0.05, box.Z + high * 1.2), CFrame.new(cf.X + wind.X * long * 0.55, ground + 0.06, cf.Z + wind.Z * long * 0.55))
		down = Fx.emitter(pad, money and "FxNoteDown" or "FxPaperDown", {
			Size = NumberSequence.new(size), Lifetime = NumberRange.new(9, 14), Speed = NumberRange.new(0.002), Orientation = Enum.ParticleOrientation.VelocityPerpendicular, EmissionDirection = Enum.NormalId.Top,
			FlipbookLayout = Enum.ParticleFlipbookLayout.Grid2x2, FlipbookMode = Enum.ParticleFlipbookMode.Loop, FlipbookStartRandom = true, FlipbookFramerate = NumberRange.new(0), Rotation = TURN,
			LightInfluence = 1, Transparency = seq(0, 1, 0.012, 0, 0.88, 0, 1, 1),
		})
	end
	local self = { things = { e, home, pad, down }, last = long * 1.12 + (down and 14 or 0), till = Fx.now + (o.seconds or 0), low = 0, high = 0 }
	if o.seconds then
		e.Rate, e.Enabled = count / o.seconds, true
	else
		e:Emit(count)
	end
	function self.step(self, _, now)
		if down then -- as many come to rest as were let go one flight earlier
			local t = now - self.born - long * 0.9
			local due = o.seconds and clamp(t / o.seconds, 0, 1) or clamp(t / (long * 0.25), 0, 1)
			local n = floor(due * count * 0.8)
			if n > self.low then
				down:Emit(n - self.low)
				self.low = n
			end
		end
	end
	function self.off()
		e.Enabled = false
	end
	Fx.sound(cf.Position, money and "money_fly" or "paper_fly", {})
	return Fx.live(self)
end

function Flames.breath(at, o)
	o = o or {}
	local me = at == nil
	local a, own
	if me then
		a, own = Fx.at(workspace.CurrentCamera.CFrame.Position), true
	else
		a, own = Fx.at(at)
	end
	local home = Fx.at(a.WorldPosition)
	local thick = me and 0.93 or 0.80
	local e = Fx.emitter(home, "FxDust", {
		Size = spread(0.25, 0, me and 0.03 or 0.07, 0.3, me and 0.13 or 0.26, 1, me and 0.36 or 0.62), Lifetime = NumberRange.new(0.8, 1.5), Speed = NumberRange.new(1.8, 2.8), SpreadAngle = Vector2.new(9, 9), Drag = 2.2,
		FlipbookLayout = Enum.ParticleFlipbookLayout.Grid4x4, FlipbookMode = Enum.ParticleFlipbookMode.OneShot, FlipbookBlendFrames = true, Rotation = TURN, RotSpeed = NumberRange.new(-40, 40),
		Color = ColorSequence.new(rgb(214, 222, 236)), LightInfluence = 0.6, Transparency = seq(0, 1, 0.12, thick, 0.5, thick + (1 - thick) * 0.45, 1, 1),
	})
	local self = {
		things = { e, home, own and a or nil }, last = 1.5, anchor = not me and a or nil, pace = 1, wind = o.wind or ZERO, phase = random(), word = 0,
		say = function(self)
			self.word = Fx.now + 0.22
		end,
	}
	function self.step(self, dt, now)
		local cf
		if me then
			cf = workspace.CurrentCamera.CFrame * CFrame.new(0, -0.52, -0.62)
		else
			local head = a.WorldCFrame
			cf = own and head * CFrame.new(0, -0.18, -0.62) or head
		end
		home.CFrame = Fx.aim(cf.Position, cf.LookVector + UP * (me and -0.15 or -0.25))
		self.phase = (self.phase + dt * self.pace / 3.5) % 1
		local blows = not self.ends and (self.phase < 0.30 or now < self.word)
		if blows ~= self.on then
			self.on = blows
			e.Enabled = blows
			if blows then -- stronger after running, with the wind of this moment
				e.Rate = 17 * (0.5 + 0.5 * Fx.share()) * min(1.7, self.pace)
				e.Acceleration = self.wind * 1.1 + V3(0, 0.5, 0)
			end
		end
	end
	return Fx.live(self)
end

-- ===== a pane of glass with drops =====
-- the drops lie flat on the outside. The pane is cut into upright strips with an emitter each: where the wiper has just been, a strip is wiped
function Flames.drops(glass, o)
	o = o or {}
	local salt = o.kind == "salt"
	local s = glass.Size
	local axes = { { s.X, Vector3.xAxis }, { s.Y, Vector3.yAxis }, { s.Z, Vector3.zAxis } }
	table.sort(axes, function(p, q)
		return p[1] < q[1]
	end)
	local cf = glass.CFrame
	local through, a, b = axes[1], axes[2], axes[3]
	if math.abs(cf:VectorToWorldSpace(a[2]).Y) > math.abs(cf:VectorToWorldSpace(b[2]).Y) then
		a, b = b, a -- b = the way up in the pane
	end
	local up = b[2] * (cf:VectorToWorldSpace(b[2]).Y < 0 and -1 or 1)
	local out = through[2]
	local eye = o.eye or workspace.CurrentCamera.CFrame.Position
	if o.out and cf:VectorToWorldSpace(out):Dot(o.out) < 0 or not o.out and (eye - cf.Position):Dot(cf:VectorToWorldSpace(out)) > 0 then
		out = -out -- the rain is on the other side than the eye
	end
	if glass.Material == Enum.Material.Glass then -- Roblox draws no particles behind the material Glass: then they lie on this side, nobody sees the difference
		out = -out
	end
	local face = CFrame.fromMatrix(out * (through[1] / 2 + 0.012), up:Cross(-out), up, -out)
	local wide, high = a[1], b[1]
	local n = Fx.level() >= 3 and 10 or Fx.level() == 2 and 8 or 6
	local strips, parts, rel, cfs, things = {}, {}, {}, {}, {}
	for i = 1, n do
		rel[i] = face * CFrame.new(((i - 0.5) / n - 0.5) * wide, 0, 0)
		local p = Fx.ghost("Drops", V3(wide / n, high, 0.02), cf * rel[i])
		local size = o.size or 0.055
		strips[i] = Fx.emitter(p, salt and "FxSalt" or "FxDrops", {
			Size = salt and spread(0.4, 0, 0.32, 1, 0.32) or NumberSequence.new({ NumberSequenceKeypoint.new(0, size * 0.55, size * 0.3), NumberSequenceKeypoint.new(0.02, size, size * 0.6), NumberSequenceKeypoint.new(0.9, size, size * 0.6), NumberSequenceKeypoint.new(1, size * 0.7, 0) }),
			Lifetime = salt and NumberRange.new(2, 7) or NumberRange.new(2.5, 6.5), Speed = NumberRange.new(0.0005), LockedToPart = true, Orientation = Enum.ParticleOrientation.VelocityPerpendicular, EmissionDirection = Enum.NormalId.Front,
			FlipbookLayout = Enum.ParticleFlipbookLayout.Grid2x2, FlipbookMode = Enum.ParticleFlipbookMode.Loop, FlipbookStartRandom = true, FlipbookFramerate = NumberRange.new(0),
			Rotation = salt and TURN or NumberRange.new(-20, 20), LightInfluence = salt and 0.8 or 0.35, Transparency = seq(0, 0.35, 0.03, salt and 0.15 or 0.05, 0.85, 0.2, 1, 1),
		})
		parts[i] = p
		table.insert(things, p)
	end
	local all = Fx.ghost("Runs", V3(wide, high, 0.02), cf * face)
	local runs = Fx.emitter(all, "FxDrops", { -- some get too heavy and run down, the wind of the road pushes them up again
		Size = spread(0.35, 0, 0.05, 0.6, 0.06, 1, 0.03), Squash = NumberSequence.new(-0.9), LockedToPart = true, Lifetime = NumberRange.new(1.0, 2.4), EmissionDirection = Enum.NormalId.Bottom, SpreadAngle = Vector2.new(0, 7),
		Speed = NumberRange.new(0.25, 1.3), Orientation = Enum.ParticleOrientation.VelocityParallel, FlipbookLayout = Enum.ParticleFlipbookLayout.Grid2x2, FlipbookMode = Enum.ParticleFlipbookMode.Loop, FlipbookStartRandom = true,
		FlipbookFramerate = NumberRange.new(0), LightInfluence = 0.35, Transparency = seq(0, 1, 0.1, 0.1, 0.8, 0.25, 1, 1),
	})
	table.insert(things, all)
	local self = { things = things, last = 0.4, anchor = glass, amount = o.rain ~= nil and o.rain or 1, speed = 0, was = nil, seen = cf }
	function self.rain(self, v)
		self.amount = v
		self:quality()
	end
	function self.quality(self)
		local k = Fx.share() * self.amount
		for _, e in strips do
			e.Rate, e.Enabled = 90 * k / n, k > 0.01
		end
		runs.Rate, runs.Enabled = 5 * k, k > 0.05 and not salt
	end
	function self.wipe(self, u)
		local was = self.was or u
		for i, e in strips do
			local x = (i - 0.5) / n
			if x > min(was, u) - 0.5 / n and x < max(was, u) + 0.5 / n and was ~= u then
				e:Clear()
			end
		end
		self.was = u
	end
	function self.step(self)
		if glass.CFrame ~= self.seen then
			self.seen = glass.CFrame
			for i = 1, n do
				cfs[i] = self.seen * rel[i]
			end
			cfs[n + 1] = self.seen * face
			parts[n + 1] = all
			workspace:BulkMoveTo(parts, cfs, Enum.BulkMoveMode.FireCFrameChanged)
		end
		local fast = self.speed > 24
		if fast ~= self.fast then
			self.fast = fast
			runs.EmissionDirection = fast and Enum.NormalId.Top or Enum.NormalId.Bottom
			runs.Speed = fast and NumberRange.new(1.2, 3.4) or NumberRange.new(0.25, 1.3)
		end
	end
	function self.off()
		for _, e in strips do
			e.Enabled = false
		end
		runs.Enabled = false
	end
	Fx.live(self)
	self:quality()
	for _, e in strips do
		e:Emit(floor(e.Rate * 2.5))
	end
	return self
end

-- ===== what a map brings along, and what the director says =====
local churches, stood = {}, {}
Fx.onReset(function()
	churches, stood = {}, {}
end)
local function top(p) -- middle of the upper side, however the part lies
	if p:IsA("Attachment") then
		return p.WorldPosition
	end
	local s, cf = p.Size, p.CFrame
	return cf.Position + UP * (math.abs(cf.RightVector.Y) * s.X + math.abs(cf.UpVector.Y) * s.Y + math.abs(cf.LookVector.Y) * s.Z) / 2
end
local EACH = {
	Motes = function(x)
		local long = x:GetAttribute("Long")
		return Flames.motes(x, long and { dir = spot(x).LookVector, long = long, r0 = x:GetAttribute("R0"), r1 = x:GetAttribute("R1"), color = x:GetAttribute("Color") } or { box = x:IsA("BasePart") and x.Size or V3(8, 6, 8), color = x:GetAttribute("Color") })
	end,
	Steam = function(x)
		return Flames.steam(x, { strength = x:GetAttribute("Strength") })
	end,
	Fire = function(x)
		local s = x:IsA("BasePart") and x.Size or V3(4, 4, 1)
		return Flames.fire(spot(x) * CFrame.new(0, -s.Y / 2, 0), s.X, s.Y, { heat = x:GetAttribute("Heat") })
	end,
	Papers = function(x)
		local every = x:GetAttribute("Every") or 9
		return Fx.live({
			things = {}, next = Fx.now + random() * 3, anchor = x,
			step = function(self, _, now)
				if now >= self.next then
					self.next = now + every * between(0.6, 1.5)
					if (spot(x).Position - workspace.CurrentCamera.CFrame.Position).Magnitude < 110 then
						Flames.papers(x, { kind = x:GetAttribute("Kind"), count = x:GetAttribute("Count") or 5, up = 2, wind = x:GetAttribute("Wind") or V3(5, 0, 2), box = x:IsA("BasePart") and x.Size or nil })
					end
				end
			end,
		})
	end,
}
function Flames.map(map)
	if not map or stood[map] then
		return
	end
	stood[map], home, standing = true, map, true
	local ok, err = pcall(Flames.stand, map)
	standing = false
	if not ok then
		warn("[Effects] " .. tostring(err))
	end
end
function Flames.stand(map) -- only for Flames.map
	local Tags = game:GetService("CollectionService")
	local candles = {}
	for _, x in Tags:GetTagged("Candle") do
		if x:IsDescendantOf(map) then
			local size = x:GetAttribute("Size") or 0.36
			candles[size] = candles[size] or {}
			table.insert(candles[size], top(x))
		end
	end
	local look = RS:FindFirstChild("Look")
	look = look and look:FindFirstChild(map.Name)
	local ok, data = pcall(function()
		return look and require(look)
	end)
	if ok and data and data.candles then -- the list of a map: foot of every flame. The small glowing balls that stood in for them go away
		candles[0.36] = candles[0.36] or {}
		for _, p in data.candles do
			table.insert(candles[0.36], typeof(p) == "Vector3" and p or V3(p[1], p[2], p[3]))
		end
		local box = map:FindFirstChild("Fx")
		box = box and box:FindFirstChild("Flames")
		for _, p in box and box:GetChildren() or {} do
			if p.Name == "Flame" and p:IsA("BasePart") then
				p.LocalTransparencyModifier = 1
			end
		end
	end
	for size, list in candles do
		table.insert(churches, Flames.candles(list, { size = size }))
	end
	local lamps = {}
	for tag, fn in EACH do
		for _, x in Tags:GetTagged(tag) do
			if x:IsDescendantOf(map) then
				local h = fn(x)
				local id = x:GetAttribute("Lamp")
				if id then
					table.insert(lamps, { h, id, 1 })
				end
			end
		end
	end
	if #lamps > 0 then -- dust is only seen while its lamp burns
		Fx.live({
			next = 0,
			step = function(self, _, now)
				if now < self.next then
					return
				end
				self.next = now + 0.1
				for _, l in lamps do
					local lamp = Late.has("LookKit", "rgb") and Kit.lamp[l[2]] or nil
					local v = lamp and clamp(lamp.power or 1, 0, 1) or 1
					if math.abs(v - l[3]) > 0.05 or v == 0 and l[3] ~= 0 then
						l[3] = v
						l[1]:dim(v)
					end
				end
			end,
		})
	end
end
function Flames.draft(dir, strength, seconds)
	for _, c in churches do
		c:draft(dir, strength, seconds)
	end
end

local cold = {} -- who breathes visibly: name -> handle
function Flames.word(a)
	local name, where, more = a[2], a[3], a[4]
	local Places = Late.get("Places")
	local function thing()
		return where and (Places.thing(where) or Places.man(where) or Places.mark(where)) or nil
	end
	if name == "off" then
		Flames.clear(true)
	elseif name == "fuse" then
		Flames.fuse(thing(), { strength = tonumber(more) })
	elseif name == "dying" then
		Flames.dying(thing(), {})
	elseif name == "papers" then
		Flames.papers(thing(), { kind = more, count = tonumber(a[5]) })
	elseif name == "steam" then
		Flames.steam(thing(), { strength = tonumber(more) })
	elseif name == "metal" then
		local cf = spot(thing())
		Flames.metal({ Position = cf.Position, Normal = cf.LookVector }, -cf.LookVector)
	elseif name == "tap" then
		Flames.tap(thing(), { k = tonumber(more) })
	elseif name == "scrape" then
		local h = Flames.scrape(thing(), {})
		h.till = Fx.now + (tonumber(more) or 1.3)
	elseif name == "spill" then
		Flames.spill(thing(), { kind = more, seconds = tonumber(a[5]) })
	elseif name == "draft" then
		local cf = Places.mark(where)
		Flames.draft(cf and cf.LookVector or Vector3.zAxis, tonumber(more) or 0.8, tonumber(a[5]))
	elseif name == "candles" then
		for _, c in churches do
			for i in c.flames do
				if where == "out" then
					c:out(i)
				else
					c:light(i)
				end
			end
		end
	elseif name == "breath" then
		local who = where == "off" and nil or where
		if who == nil then
			for _, h in cold do
				h:stop()
			end
			cold = {}
		else
			local man = who ~= "on" and Places.man(who) or nil
			if cold[who] then
				cold[who]:stop()
			end
			cold[who] = Flames.breath(man and (man:FindFirstChild("Head") or man) or nil, {})
		end
	elseif name == "blast" or name == "blastfar" or name == "wave" then
		local Blast = Late.get("Blast")
		local at = Places.thing(where) or Places.mark(where)
		if name == "wave" then
			Blast.wave(at, tonumber(more) or 0.5)
		else
			(name == "blast" and Blast.near or Blast.far)(at, tonumber(more))
		end
	end
end
Fx.onReset(function()
	cold = {}
end)

return Flames
