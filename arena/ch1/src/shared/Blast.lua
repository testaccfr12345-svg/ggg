-- THE HIT: the gun store in the salt warehouse goes up (ReplicatedStorage.Blast, client only).
-- No ball of fire: the hall is full of salt, and that is what comes out. Two charges, one behind each door: white light draws every crack of the building, then the pressure:
-- the ground turns white in rows that run toward you, doors and roof sheets fly, salt dust shoots out. When it reaches you, lamps swing, windows rattle, your head goes back.
-- The tin roof lifts in one piece, a wall of light stands under it, and it falls back crooked.
-- Then it gets dark. After a second the light comes back, low and red, from inside only: heavy smoke, lit from below. Rounds go off in the crates. At the end it snows salt.
--
-- Blast.near(pos, size, o) -> handle      seen from the quay
-- Blast.far(pos, size, o) -> handle       seen from far away, through the back window of a van that drives off. A third of the cost
--   pos  = middle of the hall on its floor: Part (a mark or a box as big as the hall, its front looks to the quay), CFrame or Vector3 (then the front looks to the eye)
--   size = Vector3: width, height, depth of the hall, or a number: 1 = the salt hall, 120 x 26 x 90. nil = the size of the box, else 1
--   o.gaps    = openings: list of parts (front = out) or { cf, width, height }. Not given: parts with the tag BlastGap in the map, else two doors in the front wall. Roof = { x, z } where the roof tears open
--   o.map     = where to look for the tags (default: the Map_... in workspace)     o.window = part, the back window of the van: flash and fire light up the inside through it
--   o.late = seconds until sound and wave reach the eye (a film is cut to it: 0.8), nil = the real distance
--   o.seconds = 40: after so long it dies away by itself · o.snow = false · o.shake = 1 · o.quiet = true: no sound · o.wind = Vector3 (3, 0, 1)
--   handle.arrives = seconds until the wave reaches the eye · handle.power = how bright it is right now (0..1) · handle:stop() dies away · handle:kill()
-- Blast.wave(pos, strength 0..1, o)       only the pressure: what the map has tagged, dust from the ground, the head
-- Blast.turn() -> Vector3                 the shake of this moment in degrees (pitch, yaw, roll). Control.lean gets it by itself; a film or a ride that owns the camera has to put it on
-- Blast.WAVE = studs a second the pressure runs
--
-- What it changes in the map is put back with a new try (workspace.Run). Tags a map can give (CollectionService): BlastGap (invisible part in a door, window, crack: light, dust and fire come out of its front; attribute Crack = true: only light)
--   BlastRoof (the whole roof: part, model or all its sheets and skylights. Without the tag: parts with the attribute RoofPiece or the name Skylight in the folder Buildings) · BlastSheet (part that flies off: door, roof sheet, board) · BlastHide (gone from then on) · BlastShow (only there from then on)
--   Wave (hangs or stands loose) with the attribute Wave = "hang" (turns around its upper end) "car" (rocks on its springs, parts named Wheel stand) "pane" (rattles; breaks when it is near and has Breaks = "glass")
local RS = game:GetService("ReplicatedStorage")
local Lighting = game:GetService("Lighting")
local Tags = game:GetService("CollectionService")
local Flames = require(RS:WaitForChild("Flames"))
local Debris = require(RS:WaitForChild("Debris"))
local Late = require(RS:WaitForChild("Late"))
local Control, Mix = Late.get("Control"), Late.get("Mix")
local Fx = Flames.fx

local V3, ZERO, UP = Vector3.new, Vector3.zero, Vector3.yAxis
local random, clamp, noise, exp, min, max, floor = math.random, math.clamp, math.noise, math.exp, math.min, math.max, math.floor
local rgb, seq, tint, spread, between = Color3.fromRGB, Fx.seq, Fx.tint, Fx.spread, Fx.between
local FLIP = { FlipbookLayout = Enum.ParticleFlipbookLayout.Grid4x4, FlipbookMode = Enum.ParticleFlipbookMode.OneShot, FlipbookBlendFrames = true }
local SMALL = { FlipbookLayout = Enum.ParticleFlipbookLayout.Grid2x2, FlipbookMode = Enum.ParticleFlipbookMode.Loop, FlipbookStartRandom = true, FlipbookFramerate = NumberRange.new(0) }

local Blast = { WAVE = 520 }
local HALL = V3(120, 26, 90)
local COLD, WARM = rgb(224, 234, 255), rgb(255, 160, 88)

local function with(base, more)
	local t = table.clone(base)
	for k, v in more do
		t[k] = v
	end
	return t
end
local function smooth(a, b, x)
	x = clamp((x - a) / (b - a), 0, 1)
	return x * x * (3 - 2 * x)
end
local function mapOf(o)
	if o and o.map then
		return o.map
	end
	for _, i in workspace:GetChildren() do
		if string.sub(i.Name, 1, 4) == "Map_" then
			return i
		end
	end
	return nil
end
local function tagged(tag, map)
	local list = {}
	for _, i in Tags:GetTagged(tag) do
		if i:IsDescendantOf(map or workspace) then
			table.insert(list, i)
		end
	end
	return list
end
local broken = {} -- what a blast has changed in the map: part -> how it was. A new try puts it back
local function touch(p)
	if not broken[p] then
		broken[p] = { p.CFrame, p.LocalTransparencyModifier }
	end
end
local function see(p, v)
	touch(p)
	p.LocalTransparencyModifier = v and 0 or 1
end
Fx.onReset(function()
	for p, was in broken do
		if p.Parent then
			p.CFrame, p.LocalTransparencyModifier = was[1], was[2]
		end
	end
	table.clear(broken)
end)
local function day() -- 0 = our night (a weak high sun is the moon), 1 = a sunny noon
	return clamp((Lighting.Brightness - 0.6) / 1.9, 0, 1)
end

-- ===== the head =====
local shakes = {}
local turn = ZERO
local function shakeStep(_, _, now)
	local sum = ZERO
	for i = #shakes, 1, -1 do
		local s = shakes[i]
		local t = now - s.at
		if t > 4 then
			table.remove(shakes, i)
		elseif t >= 0 then
			local k = s.k
			local hit = -2.4 * k * (t / 0.05) * exp(1 - t / 0.05) -- the push itself: the chin goes up and comes back
			local rough = k * exp(-t * 3.1) * min(1, t / 0.03) -- trembling
			local slow = k * exp(-t * 1.25) * min(1, t / 0.4) -- he sways a moment longer
			sum += V3(
				-hit + rough * 1.5 * noise(now * 13.1, 1.7) + slow * 0.55 * noise(now * 1.6, 9.2),
				rough * 1.0 * noise(now * 11.3, 4.4) + slow * 0.4 * noise(now * 1.3, 2.6),
				rough * 1.3 * noise(now * 9.7, 7.9) + slow * 0.7 * noise(now * 1.1, 5.5)
			)
		end
	end
	turn = sum
	Control.lean("Blast", #shakes > 0 and sum or nil)
end
local head
local function shake(k, wait)
	table.insert(shakes, { at = Fx.now + (wait or 0), k = k })
	if not head or head.dead then
		head = Fx.live({
			step = function(self, dt, now)
				shakeStep(self, dt, now)
				if #shakes == 0 then
					self:kill()
				end
			end,
			gone = function()
				table.clear(shakes)
				turn = ZERO
				Control.lean("Blast", nil)
			end,
		})
	end
end
function Blast.turn()
	return turn * (Late.has("Control", "lean") and Control.shake or 1)
end

-- ===== what the pressure does to things of the map =====
local rocking = {} -- things that still move -> how they stood
local function partsOf(x, skip)
	local list = x:IsA("BasePart") and { x } or {}
	for _, p in x:GetDescendants() do
		if p:IsA("BasePart") and not (skip and string.find(p.Name, skip)) then
			table.insert(list, p)
		end
	end
	return list
end
local function sway(x, kind, dir, k, wait)
	if rocking[x] then
		return
	end
	local list = partsOf(x, kind == "car" and "Wheel" or nil)
	if #list == 0 or #list > 160 then
		return
	end
	local cf, size
	if x:IsA("Model") then
		cf, size = x:GetBoundingBox()
	else
		cf, size = x.CFrame, x.Size
	end
	local home, cfs = {}, {}
	for i, p in list do
		home[i] = p.CFrame
	end
	local flat = V3(dir.X, 0, dir.Z)
	flat = flat.Magnitude > 0.01 and flat.Unit or Vector3.xAxis
	local axis = UP:Cross(flat)
	local high = max(0.6, math.abs(cf.UpVector.Y) * size.Y + math.abs(cf.RightVector.Y) * size.X + math.abs(cf.LookVector.Y) * size.Z)
	local top = cf.Position + UP * high / 2
	local foot = cf.Position - UP * high / 2
	local beat = math.sqrt(33 / high) -- a real pendulum of this length
	local seed = random() * 50
	local through = size.X < size.Z and cf.RightVector or cf.LookVector
	rocking[x] = Fx.live({
		wait = Fx.now + (wait or 0),
		till = Fx.now + (wait or 0) + (kind == "hang" and 9 or kind == "car" and 2.6 or 0.9),
		anchor = x,
		step = function(self, _, now)
			local t = now - self.wait
			if t < 0 or self.ends then
				return
			end
			local move
			if kind == "hang" then
				local a = math.rad(34) * k * exp(-t * 0.42) * math.sin(beat * t)
				local b = math.rad(9) * k * exp(-t * 0.35) * math.sin(beat * 0.93 * t + noise(seed) * 2) -- never in one plane only
				move = CFrame.new(top) * CFrame.fromAxisAngle(axis, -a) * CFrame.fromAxisAngle(flat, b) * CFrame.new(-top)
			elseif kind == "car" then
				local a = math.rad(2.6) * k * exp(-t * 2.1) * math.sin(t * 10.4)
				move = CFrame.new(foot + flat * (0.10 * k * exp(-t * 2.6) * math.sin(t * 10.4))) * CFrame.fromAxisAngle(axis, -a) * CFrame.fromAxisAngle(flat, a * 0.35 * noise(seed)) * CFrame.new(-foot)
			else
				local q = 0.035 * k * exp(-t * 5.5) * math.sin(t * 190 + seed)
				move = CFrame.new(through * q)
			end
			for i, h in home do
				cfs[i] = move * h
			end
			workspace:BulkMoveTo(list, cfs, Enum.BulkMoveMode.FireCFrameChanged)
		end,
		gone = function() -- exactly back
			rocking[x] = nil
			for i, p in list do
				if p.Parent then
					p.CFrame = home[i]
				end
			end
		end,
	})
end
local function pressure(from, k, map, o, speed) -- everything the map has tagged feels it when the wave is there
	local most = Fx.level() >= 3 and 16 or Fx.level() == 2 and 10 or 5
	local list = tagged("Wave", map)
	local eye = workspace.CurrentCamera.CFrame.Position
	local at = {}
	for _, x in list do
		at[x] = x:IsA("Model") and x:GetPivot().Position or x:IsA("BasePart") and x.Position or eye
	end
	table.sort(list, function(a, b)
		return (at[a] - eye).Magnitude < (at[b] - eye).Magnitude
	end)
	for i = 1, min(most, #list) do
		local x = list[i]
		local way = at[x] - from
		local d = way.Magnitude
		local s = k * clamp(1.25 - d / 420, 0.12, 1)
		local wait = d / (speed or Blast.WAVE)
		local kind = x:GetAttribute("Wave") or "hang"
		if kind == "pane" and x:IsA("BasePart") and s > 0.72 and x:GetAttribute("Breaks") == "glass" and x.LocalTransparencyModifier < 1 then
			Fx.later(wait, function()
				Debris.glass(x, x.Position + V3(random() - 0.5, random() - 0.5, random() - 0.5) * x.Size, way.Unit, { hide = true, quiet = o and o.quiet })
			end)
		else
			sway(x, kind, way, s, wait)
			if kind == "pane" and not (o and o.quiet) and i <= 6 then
				Fx.later(wait, function()
					Fx.sound(at[x], "glass_rattle", { loud = s })
				end)
			end
		end
	end
end

-- ===== salt that jumps off the ground, row by row, from the wall toward you =====
local ROWS = { 5, 15, 27, 41, 57, 75, 95, 118 }
local function rows(front, wide, o, k, speed, late) -- late = so long ago the wave set out
	local n = Fx.level() >= 3 and 8 or Fx.level() == 2 and 6 or 4
	for i = 1, n do
		local d = ROWS[i] * (o.reach or 1)
		local w = wide * 0.8 + d * 1.1
		local p = front * V3(0, 0, -d)
		local hit = Fx.ray(p + UP * 8, V3(0, -30, 0))
		if not hit then
			continue -- water, or the end of the quay
		end
		local pad = Fx.ghost("Row", V3(w, 0.4, 7), CFrame.new(p.X, hit.Position.Y + 0.5, p.Z) * front.Rotation)
		local fades = 1 - 0.075 * i
		local e = Fx.emitter(pad, "FxDust", with(FLIP, { -- wide and flat: a sheet that lifts off, no balls
			Size = spread(0.3, 0, 2.6, 0.2, 5.2 * fades + 1, 1, 8.6 * fades + 1.6), Squash = NumberSequence.new({ NumberSequenceKeypoint.new(0, -1.5), NumberSequenceKeypoint.new(1, -0.55) }), Lifetime = NumberRange.new(1.5, 3.2), Speed = NumberRange.new(2.5 * fades, 8 * fades),
			SpreadAngle = Vector2.new(24, 24), Drag = 2.6, Acceleration = V3(0, -1.6, 0) + front.LookVector * 8, Rotation = NumberRange.new(-9, 9), RotSpeed = NumberRange.new(-6, 6), Color = ColorSequence.new(rgb(236, 240, 246)), LightInfluence = 0.9,
			Transparency = seq(0, 1, 0.05, 0.62 + 0.02 * i, 0.4, 0.78 + 0.015 * i, 1, 1),
		}))
		local grit = Fx.emitter(pad, "FxSalt", with(SMALL, {
			Size = spread(0.3, 0, 1.8, 1, 1.6), Lifetime = NumberRange.new(0.35, 0.75), Speed = NumberRange.new(7, 17), SpreadAngle = Vector2.new(30, 30), Acceleration = V3(0, -46, 0), Rotation = Fx.TURN, Color = ColorSequence.new(rgb(240, 244, 250)), LightInfluence = 0.75, Transparency = seq(0, 0.1, 0.8, 0.2, 1, 1),
		}))
		Fx.live({ things = { e, grit, pad }, till = Fx.now + max(0, d / speed - late), last = 3, off = function()
			e:Emit(max(3, floor(Fx.many(w / 6) * k)))
			if i <= 6 then
				grit:Emit(Fx.many(w / 7))
			end
		end })
	end
end
-- and off whatever stands around: some rays from the eye find walls, posts, roofs, and dust jumps off there when the wave passes
local function shed(from, k, o, speed, late)
	local n = Fx.level() >= 3 and 16 or Fx.level() == 2 and 9 or 5
	local cam = workspace.CurrentCamera.CFrame
	local pool, turn_ = {}, 0
	local home = { things = {}, till = Fx.now + 2.5, last = 2.5 }
	Fx.live(home)
	for i = 1, n do
		local yaw = ((i - 0.5) / n * 2 - 1) * 46 + between(-4, 4)
		local hit = Fx.ray(cam.Position, (cam * CFrame.Angles(0, math.rad(-yaw), 0) * CFrame.Angles(math.rad(between(-7, 13)), 0, 0)).LookVector * 130)
		if hit and hit.Distance > 9 then
			local d = (hit.Position - from).Magnitude
			Fx.later(max(0, d / (speed or Blast.WAVE) - (late or 0)), function()
				if home.dead then
					return
				end
				turn_ = turn_ % 5 + 1
				local e = pool[turn_]
				if not e then
					local at = Fx.at(hit.Position)
					e = { at = at, dust = Fx.emitter(at, "FxDust", with(FLIP, { Size = spread(0.3, 0, 0.5, 0.25, 1.5, 1, 3.0), Lifetime = NumberRange.new(1.0, 2.1), Speed = NumberRange.new(2, 8), SpreadAngle = Vector2.new(40, 40), Drag = 2.4, Acceleration = V3(0, -4.5, 0), Rotation = Fx.TURN,
						RotSpeed = NumberRange.new(-40, 40), Color = ColorSequence.new(rgb(226, 230, 236)), LightInfluence = 0.95, Transparency = seq(0, 0.75, 0.1, 0.50, 0.5, 0.74, 1, 1) })) }
					pool[turn_] = e
					table.insert(home.things, at)
				end
				e.at.CFrame = Fx.aim(hit.Position + hit.Normal * 0.4, hit.Normal + (hit.Position - from).Unit * 0.7)
				e.dust:Emit(Fx.many(3))
			end)
		end
	end
end
function Blast.wave(pos, strength, o)
	o = o or {}
	local k = strength or 0.6
	local from = Fx.spot(pos).Position
	local eye = workspace.CurrentCamera.CFrame.Position
	pressure(from, k, mapOf(o), o)
	shed(from, k, o)
	shake(k * (o.shake or 1), (eye - from).Magnitude / Blast.WAVE)
end

-- ===== the light: how bright each of the two doors is, how much fire =====
local function peak(t, soft) -- the same two beats as Graphics.flash, so sky and doors go together
	if t < 0 then
		return 0, 0
	elseif soft then
		local v = t < 0.45 and math.sin(t / 0.45 * math.pi) * 0.5 or 0
		return v, v
	end
	local a = t < 0.07 and 1 or 0.85 * exp(-(t - 0.07) * 17) + 0.10 * exp(-(t - 0.07) * 3)
	local u = t - 0.13
	local b = u < 0 and 0 or u < 0.07 and 1 or 0.88 * exp(-(u - 0.07) * 11) + 0.12 * exp(-(u - 0.07) * 2.6)
	return a, b
end

local SKYLIGHT = { rgb(52, 58, 72), rgb(176, 180, 186) } -- what the smoke gets from above, night and day
local SALT = { rgb(118, 126, 146), rgb(216, 218, 220) } -- and the salt: it is white, it takes all the light there is
local function smokeColors(sky) -- nine looks of the smoke: from no fire under it to all of it. Red in the picture is the light from below, blue the light from above
	local list = {}
	for i = 0, 8 do
		local f = i / 8
		local low = rgb(18, 17, 18):Lerp(rgb(214, 104, 52), f)
		list[i] = tint(0, low:Lerp(sky, 0.12), 0.08, low:Lerp(sky, 0.34), 0.22, low:Lerp(sky, 0.80 - 0.12 * f):Lerp(rgb(30, 26, 26), 0.25), 0.50, sky:Lerp(rgb(34, 32, 34), 0.30), 1, sky)
	end
	return list
end

-- the tin roof in one piece: tag BlastRoof on it (part, model or every sheet), or sheets with the attribute RoofPiece
local function lidOf(map)
	local list = {}
	for _, x in tagged("BlastRoof", map) do
		for _, p in partsOf(x) do
			table.insert(list, p)
		end
	end
	if #list == 0 and map then
		for _, p in (map:FindFirstChild("Buildings") or map):GetChildren() do
			if p:IsA("BasePart") and (p:GetAttribute("RoofPiece") or p.Name == "Skylight") then
				table.insert(list, p)
			end
		end
	end
	return #list <= 260 and list or {}
end
local DOWN = 1.552 -- seconds until it is down again
local function lidWay(t) -- height, lean to the side, lean to the front (degrees), shift. Studs for the salt hall
	if t <= 0 then
		return 0, 0, 0, 0
	elseif t < DOWN then
		local up, down = smooth(0, 0.8, t), smooth(0.9, DOWN, t)
		return 24 * t - 16 * t * t, 5.5 * up - 1.8 * down, 1.6 * down - 3.4 * up, 1.8 * smooth(0, DOWN, t)
	end
	local q = t - DOWN
	local w = exp(-q * 6) * math.sin(q * 27)
	return -1.3 + 0.45 * w, 3.7 + 0.5 * w, -1.8, 1.8
end

-- one hall. far = seen from a distance
local function hall(pos, size, o, far)
	o = o or {}
	local level = Fx.level()
	local eye = workspace.CurrentCamera.CFrame.Position
	local cf = Fx.spot(pos)
	if typeof(pos) == "Instance" and pos:IsA("BasePart") then -- a mark or the box of the hall: its lower side is the floor
		cf *= CFrame.new(0, -pos.Size.Y / 2, 0)
		if not size and pos.Size.X > 20 then
			size = pos.Size
		end
	end
	if typeof(pos) == "Vector3" then
		cf = CFrame.lookAt(pos, V3(eye.X, pos.Y, eye.Z))
	else
		local l = cf.LookVector
		cf = CFrame.lookAt(cf.Position, cf.Position + V3(l.X, 0, l.Z))
	end
	local S = typeof(size) == "Vector3" and size or HALL * (size or 1)
	local k = S.Y / HALL.Y -- how big against the salt hall
	local W, H, D = S.X, S.Y, S.Z
	local map = mapOf(o)
	local wind = o.wind or V3(3, 0, 1)
	local front = cf * CFrame.new(0, 0, -D / 2)
	local middle = cf * V3(0, H * 0.45, 0)
	local share = Fx.share()
	local light = day()
	local soft = Fx.graphics().softFlash
	local way = max(1, (eye - middle).Magnitude - D * 0.3)
	local arrives = o.late or way / Blast.WAVE
	local speed = way / max(0.02, arrives)
	local self = { things = {}, arrives = arrives, power = 0, till = Fx.now + (o.seconds or 40), last = 13, fire = 0 }
	local function keep(x)
		table.insert(self.things, x)
		return x
	end
	local function loud(where, name, more)
		if not o.quiet then
			Fx.sound(where, name, more)
		end
	end

	local plan = {} -- what happens when. What is needed later is made later: nothing piles up in the picture of the flash
	local function when(t, fn)
		table.insert(plan, { t, fn })
	end

	-- the openings
	local doors, cracks = {}, {}
	local function gap(g)
		local c, w, h, crack
		if typeof(g) == "Instance" then
			c, w, h, crack = g.CFrame, g.Size.X, g.Size.Y, g:GetAttribute("Crack")
		else
			c, w, h, crack = g[1], g[2], g[3], g[4]
		end
		table.insert((crack or w * h < 14) and cracks or doors, { cf = c, w = w, h = h })
	end
	for _, g in o.gaps or tagged("BlastGap", map) do
		gap(g)
	end
	if #doors == 0 then
		gap({ front * CFrame.new(-W * 0.24, 5.75 * k, 0), 13 * k, 11.5 * k })
		gap({ front * CFrame.new(W * 0.24, 5.75 * k, 0), 13 * k, 11.5 * k })
	end
	if #cracks == 0 and not o.gaps then
		gap({ front * CFrame.new(0, H * 0.90, 0), W * 0.86, 0.45, true })
	end
	table.sort(doors, function(a, b) -- the biggest first, they get the lamps
		return a.w * a.h > b.w * b.h
	end)
	local roof = cf * V3(o.roof and o.roof[1] or W * 0.10, H, o.roof and o.roof[2] or -D * 0.14)

	-- white light behind every opening
	local planes = {}
	local function plane(g, side, deep)
		local a, b = keep(Fx.at(g.cf * CFrame.new(-g.w / 2, 0, deep))), keep(Fx.at(g.cf * CFrame.new(g.w / 2, 0, deep)))
		local x = keep(Fx.beam("Glow", { Attachment0 = a, Attachment1 = b, Width0 = g.h, Width1 = g.h, FaceCamera = false, Color = ColorSequence.new(COLD), Brightness = 7, Enabled = false }))
		x.Texture = "" -- a plain sheet of light
		x.Parent = Fx.host()
		table.insert(planes, { beam = x, side = side, now = -1 })
	end
	for i, g in doors do
		plane(g, i % 2 == 1 and 1 or 2, 0.5)
	end
	for i, g in cracks do
		if i <= 6 then
			plane(g, i % 2 == 1 and 1 or 2, 0.1)
		end
	end
	-- and its way through the salty air
	local shafts = {}
	if not far or level >= 2 then
		for i, g in doors do
			if i > (level >= 3 and 3 or 2) then
				break
			end
			for j = -1, 1 do
				if j ~= 0 or level >= 2 then
					local out = (g.cf.LookVector + g.cf.RightVector * (j * 0.42) - UP * 0.10).Unit
					local p = g.cf.Position + g.cf.RightVector * (j * g.w * 0.26)
					local a, b = keep(Fx.at(p)), keep(Fx.at(p + out * (between(38, 56) * k)))
					local x = keep(Fx.beam("FxShaft", { Attachment0 = a, Attachment1 = b, Width0 = g.w * 0.42, Width1 = g.w * 1.5, Color = ColorSequence.new(COLD), Enabled = false, Brightness = 1.6 }))
					table.insert(shafts, { beam = x, side = i % 2 == 1 and 1 or 2, now = -1 })
				end
			end
		end
	end
	-- the haze behind the hall lights up: for a moment the roof is a black line
	local away = V3(middle.X - eye.X, 0, middle.Z - eye.Z).Unit
	local behind = middle + away * (D * 0.55 + 4) + UP * H * 0.35
	local haze = {}
	for i, q in { { 1.5, 4.2 }, { 3.6, 7.5 } } do
		local tall, wide = H * q[2], W * q[1]
		local a, b = keep(Fx.at(behind - UP * tall / 2)), keep(Fx.at(behind + UP * tall / 2))
		haze[i] = { beam = keep(Fx.beam("Glow", { Attachment0 = a, Attachment1 = b, Width0 = wide, Width1 = wide, Enabled = false, Brightness = i == 1 and 1.9 or 1.4 })), now = -1, warm = nil }
	end

	-- the tin roof lifts in one piece and a wall of light stands under it. Then it comes down again, crooked, and what burns glows through the gap
	local lid, lidWas, lidTo, walls, eaves = lidOf(map), {}, {}, {}, {}
	if #lid > 0 then
		for i, p in lid do
			touch(p)
			lidWas[i] = broken[p][1]
		end
		local over = RaycastParams.new()
		over.FilterType, over.FilterDescendantsInstances = Enum.RaycastFilterType.Include, lid
		local c = { cf * V3(-W / 2, H, -D / 2), cf * V3(W / 2, H, -D / 2), cf * V3(W / 2, H, D / 2), cf * V3(-W / 2, H, D / 2) }
		for i, q in c do
			local r = c[i % 4 + 1]
			local mid = (q + r) / 2
			local out = (mid - cf * V3(0, H, 0)).Unit
			if out:Dot(eye - mid) > 0 then -- only the sides one can see
				local hit = workspace:Raycast(mid - out * 1.5 + UP * (60 * k), UP * (-80 * k), over)
				local top = hit and mid + UP * (hit.Position.Y - mid.Y) or mid
				local along = (r - q).Unit
				for _, w in top.Y - mid.Y > 1.5 * k and { { q, top }, { top, r } } or { { q, r } } do -- under a gable the light stands on the two slopes
					local way_ = (w[2] - w[1]).Unit
					local turn_ = CFrame.fromMatrix(ZERO, way_, way_:Cross(UP):Cross(way_).Unit)
					local a, b = keep(Fx.at(turn_ + w[1])), keep(Fx.at(turn_ + w[2]))
					local x = keep(Fx.beam("Glow", { Attachment0 = a, Attachment1 = b, Width0 = 0, Width1 = 0, FaceCamera = false, Color = ColorSequence.new(COLD), Brightness = 7, Enabled = false }))
					x.Texture = ""
					x.Parent = Fx.host()
					table.insert(walls, { beam = x, a = a, b = b, q = w[1] - way_ * 0.4, r = w[2] + way_ * 0.4, now = -1 })
				end
				table.insert(eaves, { (r - q).Magnitude, Fx.aim(mid + out, out + UP * 0.12), along })
			end
		end
	end
	local lidStill = false
	local function lidStep(t, light_)
		if not lidStill then
			local y, roll, pitch, side = lidWay(t)
			local P = cf * V3(0, H, 0)
			local move = CFrame.new(P + UP * (y * k) + cf.RightVector * (side * k)) * CFrame.fromAxisAngle(cf.LookVector, math.rad(roll)) * CFrame.fromAxisAngle(cf.RightVector, math.rad(pitch)) * CFrame.new(-P)
			for i, h in lidWas do
				lidTo[i] = move * h
			end
			workspace:BulkMoveTo(lid, lidTo, Enum.BulkMoveMode.FireCFrameChanged)
			for _, w in walls do
				local g0, g1 = max(0, (move * w.q).Y - w.q.Y), max(0, (move * w.r).Y - w.r.Y)
				w.a.Position, w.b.Position = w.q + UP * (g0 / 2), w.r + UP * (g1 / 2)
				w.beam.Width0, w.beam.Width1 = g0, g1
			end
			lidStill = t > DOWN + 1
		end
		local hot = t < 0.04 and 0 or t < 0.46 and 1 or exp(-(t - 0.46) * 3.4)
		local red = light_ * 0.6
		for _, w in walls do
			local cold = hot >= red
			if cold ~= w.cold then
				w.cold = cold
				w.beam.Color = ColorSequence.new(cold and COLD or rgb(255, 96, 30))
				w.beam.Brightness = cold and 7 or 1.6
			end
			local v = floor(clamp(max(hot, red), 0, 1) * 30 + 0.5)
			if v ~= w.now then
				w.now = v
				w.beam.Enabled, w.beam.Transparency = v > 0, NumberSequence.new(1 - v / 30)
			end
		end
		return hot
	end

	-- lamps. In a van the third one shines in through the window
	local rowsOf = {}
	for i = 1, 2 do
		local g = doors[i] or doors[1]
		rowsOf[i] = { kind = "SpotLight", at = g.cf * CFrame.new(0, g.h * 0.30, g.w * 1.1) * CFrame.Angles(-0.10, 0, 0), color = COLD, range = 120, angle = 78 } -- deep inside: a wedge as wide as the door falls out over the ground, no hot spot in front of it
	end
	if o.window then
		local n = o.window.CFrame:VectorToObjectSpace((o.window.Position - middle).Unit)
		local a = keep(Instance.new("Attachment"))
		a.CFrame = CFrame.lookAlong(-n * 15 + V3(0, 1.4, 0), n - V3(0, 0.05, 0)) -- far outside: its light comes in nearly level, as from the hall, and burns no spots into the walls next to the doors
		a.Parent = o.window
		rowsOf[3] = { kind = "SpotLight", at = a, color = COLD, range = 46, angle = 38 }
	else
		rowsOf[3] = { at = #lid > 0 and cf * V3(0, H - 3 * k, 0) or roof + UP * 10 * k, color = COLD, range = 120 }
	end
	local lamps = Fx.lamps("blast", rowsOf, true)

	-- salt out of the doors: a hard push, then what still hangs in the air. Heavy smoke later, first through the doors, then through the roof
	-- (a lamp that reaches 120 studs lights particles fully even when it is weak: so what salt and smoke look like is told here, not asked from the engine)
	local sky = SKYLIGHT[1]:Lerp(SKYLIGHT[2], light)
	local white0, salts = SALT[1]:Lerp(SALT[2], light), {}
	local function salt(host_, set)
		set.LightInfluence, set.Color = 0, ColorSequence.new(white0)
		local e = keep(Fx.emitter(host_, "FxDust", with(FLIP, set)))
		table.insert(salts, e)
		return e
	end
	local looks = smokeColors(sky)
	local smokes = {}
	local function smokeFrom(host_, s0, s1, life, v, rise, rate, first)
		local e = keep(Fx.emitter(host_, "FxSmoke", with(FLIP, {
			Size = spread(0.22, 0, s0, 0.25, s0 + (s1 - s0) * 0.42, 1, s1), Lifetime = NumberRange.new(life * 0.82, life * 1.1), Speed = NumberRange.new(v * 0.75, v * 1.2), SpreadAngle = Vector2.new(13, 13), Drag = 0.16,
			Acceleration = wind * 0.62 + UP * rise, Rotation = NumberRange.new(-24, 24), RotSpeed = NumberRange.new(-5, 5), LightInfluence = 0, Color = looks[0],
			Transparency = seq(0, 1, 0.07, 0.10, 0.45, 0.24, 0.78, 0.62, 1, 1),
		})))
		table.insert(smokes, { e = e, rate = rate, first = first })
		return e
	end
	local jets = {}
	for i, g in doors do
		if i > 3 then
			break
		end
		local mouth = keep(Fx.at(Fx.aim(g.cf * V3(0, -g.h * 0.08, -0.5), g.cf.LookVector + UP * 0.05)))
		local push = salt(mouth, {
			Size = spread(0.3, 0, g.h * 0.22, 0.12, g.h * 0.55, 1, g.h * 1.25), Lifetime = NumberRange.new(1.5, 3.4), Speed = NumberRange.new(24 * k, 122 * k), SpreadAngle = Vector2.new(17, 11), Drag = 2.7, Acceleration = V3(0, 1.2, 0) + wind * 0.3,
			Rotation = Fx.TURN, RotSpeed = NumberRange.new(-30, 30), Transparency = seq(0, 0.4, 0.04, 0.08, 0.35, 0.36, 1, 1),
		})
		local hot = keep(Fx.emitter(mouth, "FxDust", with(FLIP, { -- the same salt while the light still stands behind it
			Size = seq(0, g.h * 0.25, 1, g.h * 0.75), Lifetime = NumberRange.new(0.16, 0.30), Speed = NumberRange.new(40 * k, 130 * k), SpreadAngle = Vector2.new(20, 12), Drag = 3, Rotation = Fx.TURN,
			LightInfluence = 0, LightEmission = 0.75, Brightness = 2.2, Color = tint(0, COLD, 0.5, rgb(170, 180, 205), 1, rgb(90, 84, 90)), Transparency = seq(0, 0.25, 1, 1),
		})))
		jets[i] = { push = push, hot = hot, at = i % 2 == 1 and 0.02 or 0.14 }
		if not far or i == 1 then
			when(0.6 + 0.2 * i, function()
				local top = keep(Fx.at(Fx.aim(g.cf * V3(0, g.h * 0.34, 0.4), g.cf.LookVector * 0.8 + UP * 0.6)))
				smokeFrom(top, g.h * 0.24, g.h * 0.92, 6.4, 5 * k, 2.6, 2.6, 0.7 + 0.35 * i)
			end)
		end
	end
	local hole = keep(Fx.ghost("Roof", V3(46 * k, 1, 9 * k), CFrame.new(roof) * front.Rotation)) -- it tears open along the ridge: a long low bank of smoke, never one round cloud
	local puffUp = salt(hole, {
		Size = spread(0.3, 0, 3 * k, 0.2, 8 * k, 1, 17 * k), Lifetime = NumberRange.new(2.4, 4.6), Speed = NumberRange.new((#lid > 0 and 8 or 18) * k, (#lid > 0 and 34 or 74) * k), SpreadAngle = Vector2.new(20, 20), Drag = 1.9, Acceleration = V3(0, -2, 0) + wind,
		Rotation = Fx.TURN, RotSpeed = NumberRange.new(-18, 18), Transparency = seq(0, 0.5, 0.05, 0.16, 0.4, 0.46, 1, 1),
	})
	local breath = {} -- salt that is pressed out under the lifted roof, and again when it comes down: it falls along the wall like a curtain
	for i, e in eaves do
		local g = keep(Fx.ghost("Eave", V3(e[1] * 0.96, 1, 1), CFrame.fromMatrix(e[2].Position, e[3], e[2].UpVector)))
		breath[i] = salt(g, {
			Size = spread(0.3, 0, 3.4 * k, 0.2, 7 * k, 1, 12.5 * k), Squash = seq(0, -0.7, 1, -0.25), Lifetime = NumberRange.new(1.3, 2.7), Speed = NumberRange.new(7 * k, 27 * k), SpreadAngle = Vector2.new(20, 12), Drag = 1.7, Acceleration = V3(0, -15 * k, 0) + wind * 0.6,
			Rotation = NumberRange.new(-14, 14), RotSpeed = NumberRange.new(-10, 10), Transparency = seq(0, 0.85, 0.12, 0.45, 0.45, 0.62, 1, 1),
		})
	end
	when(0.36, function()
		smokeFrom(hole, 6.5 * k, 25 * k, far and 12 or 14, 7.5 * k, 0.40, far and 2.4 or 3.3, 0.36)
	end)

	-- fire: only inside, on the floor behind the doors
	local fires = {}
	for i, g in doors do
		if i <= (level >= 2 and 3 or 2) then
			when(0.9 + 0.12 * i, function()
				for j = 1, (far or level < 2) and 1 or 2 do
					local x = (j == 1 and -0.12 or 0.30) * g.w
					local f = Flames.fire(g.cf * CFrame.new(x, -g.h / 2, 7 * k + 6 * k * j), g.w * (j == 1 and 0.85 or 0.62), g.h * (j == 1 and 0.62 or 0.46))
					f:dim(0)
					table.insert(fires, f)
				end
				local a, b = keep(Fx.at(g.cf * CFrame.new(-g.w * 0.75, -g.h * 0.08, 22 * k))), keep(Fx.at(g.cf * CFrame.new(g.w * 0.75, -g.h * 0.08, 22 * k)))
				local x = keep(Fx.beam("Glow", { Attachment0 = a, Attachment1 = b, Width0 = g.h * 1.7, Width1 = g.h * 1.7, FaceCamera = false, Color = ColorSequence.new(rgb(255, 92, 26)), Enabled = false, Brightness = 1.5 }))
				table.insert(planes, { beam = x, side = 3, now = -1 })
			end)
		end
	end
	local spit = keep(Fx.at(Fx.aim(doors[1].cf * V3(0, -1, 1), doors[1].cf.LookVector + UP * 0.35)))
	local sparks = keep(Fx.sparks(spit, { Size = spread(0.4, 0, 0.30 * k, 1, 0.08), Squash = NumberSequence.new(-2), Speed = NumberRange.new(22, 62), SpreadAngle = Vector2.new(34, 26), Lifetime = NumberRange.new(0.5, 1.2), Drag = 1, Acceleration = V3(0, -34, 0) }))

	-- pieces: roof sheets go up and come down, boards and a door leaf come out of the doors. Nothing lands near the eye
	local reachMax = max(18, (V3(eye.X, 0, eye.Z) - V3(front.X, 0, front.Z)).Magnitude - 34)
	local function out(v, high) -- keeps the way of a piece under the limit
		local flat = V3(v.X, 0, v.Z)
		local t = (v.Y + math.sqrt(v.Y * v.Y + 2 * 38 * max(0.1, high))) / 38
		local far2 = flat.Magnitude * t * 0.8
		return far2 > reachMax and V3(v.X * reachMax / far2, v.Y, v.Z * reachMax / far2) or v
	end
	local clangs = 0
	local function landed(big)
		return function(p, into)
			local d = (p - workspace.CurrentCamera.CFrame.Position).Magnitude
			Debris.puff(p, UP, "FxDust", big and 4 or 1, rgb(226, 230, 236), big and 3.2 or 1.6)
			clangs += 1
			if clangs <= 7 then
				loud(p, big and "sheet_fall" or "wood_fall", { loud = clamp(into / 40, 0.4, 1) })
			end
			if big and d < 90 then
				shake(0.10 * (1 - d / 90))
			end
		end
	end
	local STEEL = { Color = rgb(104, 110, 116), Material = Enum.Material.CorrodedMetal }
	local PLANK = { Color = rgb(118, 92, 64), Material = Enum.Material.Wood }
	local function pieces()
		local own = tagged("BlastSheet", map)
		local many = level >= 3 and 9 or level == 2 and 6 or 4
		if far then
			many = floor(many / 2)
		end
		if #lid > 0 then
			many = max(#own, floor(many * 0.6)) -- the roof itself flies
		end
		for i = 1, many do
			local x = own[i]
			local s = x and x.Size or V3(between(5, 8.5), 0.10, between(2.6, 3.8)) * k
			local at = x and x.CFrame or CFrame.new(roof + V3(random() - 0.5, 0, random() - 0.5) * 24 * k) * CFrame.Angles(0, random() * 6, 0)
			local up = at.Position.Y > cf.Y + H * 0.6
			local v = up and V3(0, between(26, 58) * k, 0) + front.LookVector * between(-4, 19) * k + front.RightVector * between(-15, 15) * k or front.LookVector * between(26, 60) * k + UP * between(6, 17) * k + front.RightVector * between(-9, 9) * k
			if x then
				see(x, false)
				-- the thin way of a sheet is Y in Debris
				if s.Z < s.Y and s.Z < s.X then
					at, s = at * CFrame.Angles(math.pi / 2, 0, 0), V3(s.X, s.Z, s.Y)
				elseif s.X < s.Y and s.X < s.Z then
					at, s = at * CFrame.Angles(0, 0, math.pi / 2), V3(s.Y, s.X, s.Z)
				end
			end
			Debris.throw({
				size = s, at = at, v = out(v, at.Position.Y - cf.Y), w = V3(between(-3.4, 3.4), between(-1.5, 1.5), between(-3.4, 3.4)), look = x or STEEL, pull = 38, drag = 0.34, spring = 0.14, rub = 0.5, stay = 60,
				wait = (up and 0.10 or 0.04) + 0.10 * random(), landed = landed(true),
			})
		end
		for i = 1, far and 0 or level >= 3 and 9 or level == 2 and 6 or 3 do
			local g = doors[(i - 1) % min(2, #doors) + 1]
			local p = g.cf * V3(between(-0.4, 0.4) * g.w, between(-0.3, 0.4) * g.h, 1)
			local v = g.cf.LookVector * between(20, 66) * k + UP * between(5, 24) * k + g.cf.RightVector * between(-13, 13) * k
			Debris.throw({
				size = V3(between(2.6, 7), 0.24, between(0.6, 1.1)), at = CFrame.new(p) * CFrame.Angles(random() * 6, random() * 6, 0), v = out(v, g.h), w = V3(between(-6, 6), between(-6, 6), between(-6, 6)), look = PLANK, pull = 42, drag = 0.2, spring = 0.24,
				stay = 60, wait = jets[(i - 1) % #jets + 1].at + 0.03 * random(), landed = landed(false), jumps = 2,
			})
		end
	end

	-- salt and ash that come down around you. A ring: nothing falls right in front of the eye, nothing inside the van
	local snow, ash, lies, sheet
	if o.snow ~= false then
		when(1.4, function()
			local r = far and 34 or 27
			sheet = keep(Fx.ghost("Snow", V3(r * 2, 0.2, r * 2), CFrame.new(eye + UP * 15)))
			local ring = { Shape = Enum.ParticleEmitterShape.Disc, ShapeStyle = Enum.ParticleEmitterShapeStyle.Surface, ShapePartial = far and 0.74 or 0.90, EmissionDirection = Enum.NormalId.Bottom }
			snow = keep(Fx.emitter(sheet, "FxSalt", with(with(SMALL, ring), {
				Size = spread(0.25, 0, 3, 1, 3), Lifetime = NumberRange.new(2.1, 2.7), Speed = NumberRange.new(7.5, 11), SpreadAngle = Vector2.new(5, 5), Acceleration = wind * 0.25, Rotation = Fx.TURN, RotSpeed = NumberRange.new(-24, 24),
				Color = ColorSequence.new(rgb(236, 240, 248)), LightInfluence = 0.62, LightEmission = 0.12, Transparency = seq(0, 1, 0.12, 0.12, 0.85, 0.25, 1, 1),
			})))
			ash = keep(Fx.emitter(sheet, "FxAsh", with(with(SMALL, ring), {
				Size = spread(0.3, 0, 0.8, 1, 0.8), Lifetime = NumberRange.new(5, 7), Speed = NumberRange.new(2.2, 3.6), SpreadAngle = Vector2.new(20, 20), Acceleration = wind * 0.22, Rotation = Fx.TURN, RotSpeed = NumberRange.new(-70, 70),
				Color = ColorSequence.new(rgb(120, 118, 120)), LightInfluence = 0.9, Transparency = seq(0, 1, 0.1, 0.15, 0.85, 0.3, 1, 1),
			})))
			if not far and level >= 3 then
				lies = keep(Fx.emitter(keep(Fx.ghost("Lies", V3(34, 0.05, 34), CFrame.new(eye))), "FxSalt", with(SMALL, {
					Size = spread(0.2, 0, 1.6, 1, 1.6), Lifetime = NumberRange.new(11, 17), Speed = NumberRange.new(0.002), Orientation = Enum.ParticleOrientation.VelocityPerpendicular, EmissionDirection = Enum.NormalId.Top, Rotation = Fx.TURN,
					Color = ColorSequence.new(rgb(228, 232, 240)), LightInfluence = 1, Transparency = seq(0, 1, 0.03, 0.2, 0.85, 0.3, 1, 1),
				})))
			end
		end)
	end

	-- the rounds in the crates: small cold flickers behind the smoke, never more than two in a second
	local pops, nextPop = {}, between(1.5, 1.9)
	while nextPop < 13 do
		table.insert(pops, { nextPop, between(0.35, 1), random(1, 2) })
		nextPop += between(0.55, 1.1) * (1 + nextPop * 0.10)
	end
	local pop, popAt, popK, popSide = 1, -9, 0, 1

	-- what happens when
	local now0, hum = Fx.now, nil
	when(0, function()
		Fx.graphics().flash(far and 0.55 or 1)
		for tag, v in { BlastHide = false, BlastShow = true } do
			for _, x in tagged(tag, map) do
				for _, p in partsOf(x) do
					see(p, v)
				end
			end
		end
		pressure(middle, far and 0.6 or 1, map, o, speed)
		shake(0.07, 0.02) -- the ground is faster than the air
		shake((far and 0.55 or 1) * (o.shake or 1), arrives)
	end)
	if not far then -- one picture later each, so the picture of the flash has less to do
		when(0.02, function()
			rows(CFrame.lookAlong(front.Position, front.LookVector), W, o, 1, speed, Fx.now - now0)
		end)
		when(0.08, function()
			shed(middle, 1, o, speed, Fx.now - now0)
		end)
	end
	when(0.05, pieces)
	when(0.12, function()
		puffUp:Emit(Fx.many(far and 7 or 13))
	end)
	for _, j in jets do
		when(j.at, function()
			j.hot:Emit(Fx.many(far and 3 or 6))
			j.push:Emit(Fx.many(far and 6 or 15))
			j.push.Rate, j.push.Enabled = 30 * share * (far and 0.4 or 1), true
		end)
		when(j.at + 0.55, function() -- the push is over, slower salt follows
			j.push.Speed, j.push.Rate = NumberRange.new(5 * k, 22 * k), 6 * share
		end)
		when(j.at + 2.4, function()
			j.push.Enabled = false
		end)
	end
	when(arrives, function()
		loud(middle, far and "blast_far" or "blast_near", {})
		if not o.quiet and not far then
			pcall(Mix.deaf, 2.4, 13)
		end
	end)
	if #lid > 0 then
		for _, q in { { 0.10, far and 8 or 13 }, { 0.32, 6 }, { DOWN + 0.04, 9 } } do
			when(q[1], function()
				for _, e in breath do
					e:Emit(Fx.many(q[2]))
				end
			end)
		end
		when(DOWN + 0.04 + arrives, function()
			loud(roof, "sheet_fall", { loud = far and 0.7 or 1.3 })
			shake(far and 0.05 or 0.14)
		end)
	end
	when(max(2.2, arrives + 0.1), function()
		if not o.quiet then
			hum = Fx.loop(doors[1].cf.Position, "fire_big", { fade = 2.5, loud = far and 0.5 or 1 })
		end
	end)
	table.sort(plan, function(a, b)
		return a[1] < b[1]
	end)

	local step = 1
	local function show(p, v, base) -- strength 0..1 of a sheet of light. Written only when the eye could see it
		local s = floor(clamp(v, 0, 1) * 30 + 0.5)
		if s ~= p.now then
			p.now = s
			p.beam.Enabled = s > 0
			p.beam.Transparency = NumberSequence.new(1 - (1 - base) * s / 30)
		end
	end
	function self.step(self, _, now)
		local t = now - now0
		while plan[step] and t >= plan[step][1] do
			plan[step][2]()
			step += 1
		end
		local going = self.ends and clamp((self.ends - now) / 9, 0, 1) or 1
		local a, b = peak(t, soft)
		-- falls to nearly nothing, then the fire takes hold: slow, uneven, never higher than a third of the flash
		local fire = smooth(1.0, 5.5, t) * going * (0.78 + 0.26 * noise(t * 0.9, 3.7) + 0.20 * noise(t * 2.9, 8.1) + 0.10 * noise(t * 7.7, 1.3))
		fire = clamp(fire, 0, 1)
		if pops[pop] and t >= pops[pop][1] and going > 0.9 then
			popAt, popK, popSide = t, pops[pop][2] * (soft and 0.4 or 1), pops[pop][3]
			pop += 1
			if popK > 0.75 then
				sparks:Emit(Fx.many(5))
			end
			local g = doors[min(popSide, #doors)]
			local wait = (eye - g.cf.Position).Magnitude / speed
			Fx.later(wait, function()
				loud(g.cf.Position, "blast_pop", { loud = popK })
			end)
		end
		local small = t - popAt
		small = popK * (small < 0.05 and 1 or exp(-(small - 0.05) * 22))
		local pa, pb = popSide == 1 and small or 0, popSide == 2 and small or 0
		local wall = #lid > 0 and lidStep(t - 0.05, fire) or 0
		self.power, self.fire = max(a, b, wall, fire * 0.35), fire

		-- lamps
		local glow = 1 - 0.55 * light -- by day the sun is stronger
		local fa, fb = max(a, pa * 0.09), max(b, pb * 0.09)
		local hotA, hotB = fa * 26, fb * 26
		local fl = fire * 2.6 * glow
		lamps:set(1, max(hotA, fl), hotA > fl and COLD or WARM)
		lamps:set(2, max(hotB, fl * 0.8), hotB > fl * 0.8 and COLD or WARM)
		if o.window then
			local h = max(a, b, wall * 0.8) * 9 + max(pa, pb) * 0.4
			lamps:set(3, max(h, fire * 0.8), h > fire * 0.8 and COLD or WARM)
		else
			local h = max(a * 0.45, b, wall) * 9
			lamps:set(3, max(h, fire * 0.7 * glow), h > fire * 0.7 and COLD or WARM)
		end
		for _, p in planes do
			show(p, p.side == 1 and max(a, pa * 0.2) or p.side == 2 and max(b, pb * 0.2) or fire * 0.85, 0)
		end
		for _, p in shafts do
			show(p, (p.side == 1 and a or b) * (1 - 0.5 * light), 0.30)
		end
		for i, q in haze do
			local h = max(a * 0.55, b, wall * 0.8) + small * 0.14
			local v = max(h, fire * (i == 1 and 0.34 or 0.17) * glow)
			local warm = h < fire * 0.3
			if warm ~= q.warm then
				q.warm = warm
				q.beam.Color = ColorSequence.new(warm and rgb(255, 104, 38) or i == 1 and COLD or rgb(176, 186, 214))
			end
			show(q, v, i == 1 and 0.05 or 0.35)
		end
		for _, f in fires do
			f:dim(fire)
		end
		-- smoke: lit from below by what burns, and for two blinks by the flash
		local lit = floor(clamp(max(fire * 0.95, max(a, b) * 0.5, small * 0.35), 0, 1) * 8 + 0.5)
		if lit ~= self.lit then
			self.lit = lit
			for _, s in smokes do
				s.e.Color = looks[lit]
			end
		end
		if t < 9 then
			local h = floor(clamp(max(a, b, wall * 0.9), 0, 1) ^ 0.45 * 12 + 0.5) * 20 + floor(fire * 12 + 0.5)
			if h ~= self.saltLit then -- the flash stands in it, then only the sky, then the fire touches it from inside
				self.saltLit = h
				local white, red = floor(h / 20) / 12, h % 20 / 12
				local c = ColorSequence.new(white0:Lerp(rgb(208, 142, 104), red * 0.45 * (1 - 0.7 * light)):Lerp(rgb(240, 244, 253), white))
				for _, e in salts do
					e.Color = c
				end
			end
		end
		for _, s in smokes do
			local on = t >= s.first and not self.ends
			if on ~= s.on then
				s.on = on
				s.e.Enabled, s.e.Rate = on, s.rate * share
				if on then
					s.e:Emit(s.first < 0.5 and Fx.many(5) or 2)
				end
			elseif on and t > 9 and not s.thin then
				s.thin = true
				s.e.Rate = s.rate * share * 0.8
			end
		end
		-- salt
		if snow then
			local cam = workspace.CurrentCamera.CFrame
			sheet.CFrame = CFrame.new(cam.Position + UP * 15 + V3(cam.LookVector.X, 0, cam.LookVector.Z) * (far and 0 or 9))
			local from = max(1.8, arrives + 1.2)
			local s = smooth(from, from + 2.2, t) * (1 - smooth(from + 13, from + 25, t)) * going
			local q = floor(s * 12 + 0.5)
			if q ~= self.snows then
				self.snows = q
				snow.Rate, snow.Enabled = 46 * share * q / 12, q > 0
				ash.Rate, ash.Enabled = (level >= 2 and 7 or 3) * share * q / 12, q > 2
				if lies then
					lies.Rate, lies.Enabled = 9 * q / 12, q > 1
				end
			end
			if lies and now >= (self.askAt or 0) then
				self.askAt = now + 1.5
				local hit = Fx.ray(cam.Position, V3(0, -14, 0))
				lies.Parent.CFrame = CFrame.new(cam.X, hit and hit.Position.Y + 0.05 or -500, cam.Z)
			end
		end
	end
	function self.off(self)
		for _, j in jets do
			j.push.Enabled = false
		end
		for _, s in smokes do
			s.e.Enabled = false
		end
		if hum then
			hum:stop(8)
		end
	end
	function self.gone(self)
		if #lid > 0 and not lidStill then -- it must not hang in the air
			lidStep(DOWN + 2, 0)
		end
		lamps:gone()
		for _, f in fires do
			f:kill()
		end
		if hum then
			hum:stop(0.3)
		end
	end
	Fx.live(self)
	self.step(self, 0, Fx.now) -- the first light is in this very frame
	return self
end

function Blast.near(pos, size, o)
	return hall(pos, size, o, false)
end
function Blast.far(pos, size, o)
	return hall(pos, size, o, true)
end

return Blast
