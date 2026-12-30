-- THE HIT: muzzle flash, light, gun smoke, shells, bullet impacts and shot sounds of every gun (client only, ReplicatedStorage).
-- One place for all guns. Everything is made once and reused, nothing is created or destroyed while shooting.
-- The gun scripts only say where the port is (place), that a shot was fired (shot) and what it hit (GunFx.hit).
-- Flash and smoke: the user wants the look of the first version (small golden star, soft glow, very little smoke), every gun its own (2026-12-22).
-- Big realistic fireballs and thick smoke were rejected. Do not make them bigger.
-- new(name, muzzle, big) -> gun :place(port, velocity) :shot() :eject() · other(name, muzzle) = the same for a man (name also DEAGLE_GOLD) · hit(ray result, small, direction) · blood · nick
-- limit(shells, holes, clouds) for weak phones · clear() = a new start, nothing of the last fight lies there any more
-- Every hit that is no man also fires ReplicatedStorage.Struck(instance, "bullet", point, direction): lamps, glass and doors listen there
local GunFx = {}

local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Fetch = require(ReplicatedStorage:WaitForChild("Fetch"))
local SoundService = game:GetService("SoundService")
local TweenService = game:GetService("TweenService")
local player = game:GetService("Players").LocalPlayer
local camera = workspace.CurrentCamera

local V3, ZERO, UP = Vector3.new, Vector3.zero, Vector3.yAxis
local random, clamp, min = math.random, math.clamp, math.min
local NONE = "rbxassetid://0" -- a picture that is not uploaded yet: its part of the effect stays off
local LIMIT = { shells = 14, holes = 40, clouds = 56 } -- how many exist at once

GunFx.TEX = {
	Flash = { "rbxassetid://129601674159879", "rbxassetid://100601335369827", "rbxassetid://78303964923788", "rbxassetid://106897958959119", "rbxassetid://121086473214481" },
	Side = { "rbxassetid://105351628561684", "rbxassetid://73008001060642", "rbxassetid://71064639702569", "rbxassetid://131209131786921" },
	Glow = "rbxassetid://78615440676567",
	Spark = "rbxassetid://115254309039535",
	Smoke = "rbxassetid://115713613702198",
	ChipStone = "rbxassetid://120272873745376", -- 2x2 each
	ChipWood = "rbxassetid://114629784341835",
	ChipGlass = "rbxassetid://72941688619685",
	HoleStone = "rbxassetid://106772930517072",
	HoleMetal = "rbxassetid://103307374759077",
	HoleWood = "rbxassetid://119527643885698",
	HoleGlass = "rbxassetid://74613841937516",
}
local TEX = GunFx.TEX

-- One kind of flash, six characters. All numbers: { a, b } = a + b * random, directions are gun axes (right, up, back).
-- star = pictures, size, how it is turned (degrees clockwise, + - random; none = any way). hot = size of the orange star behind it, glow = soft light around it
-- flames = direction, width, length, how often. life = seconds the fire lives, light = range, strength
-- beat = how strong the shots of a burst are, one after the other. sparks = how many
-- smoke = streaks: wait, direction, speed, soft clouds in it, size it opens to, life, opacity of one cloud, every n-th shot, at the port instead of the muzzle
-- barrel = the thin smoke when the gun gets quiet: shots it needs, wait, how long, how long more per shot, opacity, size
-- shell = model, wait, right / up / forward speed in gun axes, spin, scale of the model (the guns are not all built at the same scale)
GunFx.GUNS = {
	AKM = { -- the slanted brake throws the fire up and to the right
		star = { { 4, 2 }, { 0.42, 0.18 }, { 222, 26 } }, hot = 1.30, glow = { 0.62, 0.22 }, life = 0.046, light = { 13, { 2.4, 1.2 } }, beat = { 1, 0.78, 0.92, 0.70 }, sparks = { 1, 4 },
		flames = { { V3(0.62, 0.66, -0.42), { 0.13, 0.06 }, { 0.30, 0.18 }, 0.9 }, { V3(-0.10, 0.05, -1), { 0.10, 0.05 }, { 0.22, 0.20 }, 0.55 } },
		smoke = { { 0.034, V3(0.40, 0.55, -0.55), 2.4, 3, 0.34, 0.55, 0.115, 1 }, { 0.040, V3(0, 0.12, -1), 3.2, 2, 0.32, 0.60, 0.10, 2 } },
		barrel = { 2, 0.24, 0.45, 0.055, 0.22, 0.18 },
		shell = { "Casing762", 0.025, { 3.6, 5.0 }, { 5.6, 7.2 }, { 0.6, 2.2 }, 26, 0.68 } },
	USP = { -- short barrel, soft .45: a quick little pop, gone at once
		star = { { 3, 1 }, { 0.40, 0.12 } }, hot = 1.20, glow = { 0.44, 0.12 }, life = 0.040, light = { 9, { 1.7, 0.6 } }, beat = { 1, 0.8 }, sparks = { 0, 1 },
		flames = { { V3(0, 0.05, -1), { 0.08, 0.03 }, { 0.12, 0.10 }, 0.4 } },
		smoke = { { 0.032, V3(0, 0.25, -1), 2.2, 3, 0.26, 0.50, 0.11, 1 }, { 0.026, V3(0.8, 0.6, 0.1), 1.1, 2, 0.13, 0.32, 0.09, 1, true } },
		barrel = { 3, 0.30, 0.35, 0.04, 0.17, 0.14 },
		shell = { "Casing45", 0.025, { 5.6, 7.4 }, { 5.6, 7.4 }, { -1.6, -0.2 }, 30, 1.24 } },
	USPSD = { -- the can eats the fire: only a dull ember now and then, the gas comes out slowly, also at the port
		ember = 0.3, glow = { 0.13, 0.05 }, life = 0.030, light = { 5, { 0, 0 } }, beat = { 1 }, sparks = { 0, 0 }, flames = {},
		smoke = { { 0.016, V3(0, 0.20, -1), 1.4, 3, 0.30, 0.75, 0.13, 1 }, { 0.026, V3(0.8, 0.7, 0.2), 1.2, 2, 0.19, 0.48, 0.12, 1, true } },
		barrel = { 2, 0.26, 0.50, 0.05, 0.20, 0.15 },
		shell = { "Casing45", 0.025, { 5.6, 7.4 }, { 5.6, 7.4 }, { -1.6, -0.2 }, 30, 1.24 } },
	DEAGLE = { -- magnum: a big star with a long tongue and a flame straight up, it stays a frame longer
		star = { { 5, 2 }, { 0.56, 0.18 }, { 0, 40 } }, hot = 1.40, glow = { 0.95, 0.25 }, life = 0.058, light = { 16, { 3.6, 0.8 } }, beat = { 1 }, sparks = { 3, 7 },
		flames = { { V3(0, 0.06, -1), { 0.17, 0.06 }, { 0.50, 0.25 }, 1 }, { V3(0.05, 1, -0.45), { 0.11, 0.05 }, { 0.24, 0.12 }, 0.85 } },
		smoke = { { 0.048, V3(-0.30, 0.35, -0.90), 2.8, 3, 0.44, 0.65, 0.12, 1 }, { 0.048, V3(0.35, 0.50, -0.80), 2.6, 3, 0.42, 0.70, 0.12, 1 }, { 0.055, V3(0, 0.05, -1), 4.6, 3, 0.46, 0.75, 0.10, 1 }, { 0.034, V3(0.8, 0.6, 0.2), 1.2, 2, 0.18, 0.36, 0.10, 1, true } },
		barrel = { 1, 0.30, 0.55, 0.10, 0.22, 0.19 },
		shell = { "Casing357", 0.032, { 5.4, 7.0 }, { 6.4, 8.2 }, { -2.0, -0.4 }, 24, 1.0 } },
	R870 = { -- 12 gauge: a ragged ball of fire and a long wide tongue full of sparks
		star = { { 1, 5, 4 }, { 0.74, 0.24 } }, hot = 1.55, glow = { 1.55, 0.40 }, life = 0.068, light = { 18, { 5.6, 1.2 } }, beat = { 1 }, sparks = { 10, 17 },
		flames = { { V3(0, 0.02, -1), { 0.30, 0.10 }, { 0.85, 0.35 }, 1 }, { V3(0.02, 0.05, -1), { 0.42, 0.12 }, { 0.50, 0.20 }, 1 } },
		smoke = { { 0.058, V3(-0.28, 0.22, -1), 4.6, 4, 0.60, 0.80, 0.125, 1 }, { 0.058, V3(0.28, 0.28, -1), 4.2, 4, 0.58, 0.85, 0.125, 1 }, { 0.064, V3(0, 0.05, -1), 6.6, 4, 0.64, 0.95, 0.11, 1 }, { 0.068, V3(0.05, 0.70, -0.6), 2.2, 3, 0.46, 0.90, 0.11, 1 } },
		barrel = { 1, 0.36, 0.70, 0.08, 0.23, 0.21 },
		shell = { "Shell12", nil, { 4.2, 5.4 }, { 4.8, 6.2 }, { -1.4, 0.2 }, 15, 0.68 } },
	UZI = { -- a flicker: small spiky stars, every shot another strength, off again before the next one. Hardly any smoke
		star = { { 3, 1, 2 }, { 0.38, 0.14 } }, hot = 1.15, glow = { 0.46, 0.16 }, life = 0.030, light = { 9, { 1.4, 0.9 } }, beat = { 1, 0.55, 0.85, 0.40, 0.95, 0.65 }, sparks = { 0, 2 },
		flames = { { V3(0, 0.05, -1), { 0.09, 0.04 }, { 0.14, 0.14 }, 0.55 } },
		smoke = { { 0.030, V3(0, 0.50, -0.85), 1.8, 2, 0.20, 0.42, 0.08, 3 } },
		barrel = { 6, 0.45, 0.35, 0.02, 0.13, 0.13 },
		shell = { "Casing9mm", 0.016, { 4.4, 6.0 }, { 4.6, 6.2 }, { -0.8, 0.6 }, 34, 0.66 } },
	M4A1 = { -- the cage in front lets the fire out through its slots: a short narrow star, two thin tongues up and to the sides, hardly anything ahead
		star = { { 2, 4 }, { 0.36, 0.14 } }, hot = 1.20, glow = { 0.54, 0.18 }, life = 0.038, light = { 11, { 2.0, 1.0 } }, beat = { 1, 0.70, 0.88, 0.62, 0.80 }, sparks = { 0, 3 },
		flames = { { V3(0.75, 0.50, -0.55), { 0.07, 0.04 }, { 0.20, 0.12 }, 0.55 }, { V3(-0.60, 0.72, -0.50), { 0.07, 0.04 }, { 0.18, 0.12 }, 0.45 } },
		smoke = { { 0.032, V3(0.05, 0.40, -0.85), 2.4, 2, 0.28, 0.50, 0.10, 2 } },
		barrel = { 3, 0.26, 0.45, 0.045, 0.19, 0.16 },
		shell = { "Casing556", 0.020, { 4.4, 6.0 }, { 3.8, 5.2 }, { -0.6, 1.0 }, 30, 1.0 } },
	AWM = { -- the brake throws it out to both sides and a little back, ahead there is only a short tongue. The shell comes out by hand (eject)
		star = { { 1, 5 }, { 0.50, 0.14 } }, hot = 1.35, glow = { 1.05, 0.25 }, life = 0.060, light = { 17, { 3.8, 0.8 } }, beat = { 1 }, sparks = { 2, 5 },
		flames = { { V3(1, 0.12, 0.30), { 0.16, 0.05 }, { 0.42, 0.18 }, 1 }, { V3(-1, 0.12, 0.30), { 0.16, 0.05 }, { 0.42, 0.18 }, 1 }, { V3(0, 0.04, -1), { 0.13, 0.05 }, { 0.34, 0.16 }, 0.8 } },
		smoke = { { 0.050, V3(1, 0.20, 0.15), 3.2, 3, 0.46, 0.75, 0.12, 1 }, { 0.050, V3(-1, 0.20, 0.15), 3.2, 3, 0.46, 0.75, 0.12, 1 }, { 0.058, V3(0, 0.10, -1), 4.0, 3, 0.44, 0.80, 0.10, 1 } },
		barrel = { 1, 0.40, 0.80, 0.10, 0.22, 0.20 },
		shell = { "Casing338", nil, { 3.6, 4.6 }, { 3.4, 4.4 }, { -1.8, -0.8 }, 13, 1.0 } },
}
GunFx.GUNS.DEAGLE_GOLD = GunFx.GUNS.DEAGLE

local function between(r)
	return r[1] + (r[2] - r[1]) * random()
end
local function roll(r)
	return r[1] + r[2] * random()
end
local function any(list)
	return list[random(1, #list)]
end
local function seq(...) -- seq(time, value, time, value, ...)
	local a, k = { ... }, {}
	for i = 1, #a, 2 do
		k[#k + 1] = NumberSequenceKeypoint.new(a[i], a[i + 1])
	end
	return NumberSequence.new(k)
end
local function tint(...) -- tint(time, colour, time, colour, ...)
	local a, k = { ... }, {}
	for i = 1, #a, 2 do
		k[#k + 1] = ColorSequenceKeypoint.new(a[i], a[i + 1])
	end
	return ColorSequence.new(k)
end
local function emitter(parent, texture, set)
	local e = Instance.new("ParticleEmitter")
	e.Rate = 0
	e.Texture = texture
	e.Speed = NumberRange.new(0)
	for k, v in pairs(set) do
		e[k] = v
	end
	e.Parent = parent
	return e
end
local host = Instance.new("Part") -- carries smoke and bullet hits, stands still, nobody sees or touches it
host.Name, host.Size, host.Transparency, host.Anchored = "GunFx", V3(0.1, 0.1, 0.1), 1, true
host.CanCollide, host.CanQuery, host.CanTouch, host.CastShadow = false, false, false, false
host.CFrame = CFrame.identity

-- ===== smoke =====
-- Small soft clouds. Each one hangs on its own point: it is pushed out, brakes, then floats up while the gun moves away from it.
local now, frame = os.clock(), 1 / 60 -- frame = how long a picture takes on this device
local GREY = ColorSequence.new(Color3.fromRGB(205, 206, 210))
local TURN = NumberRange.new(0, 360)
local BRAKE, RISE = 5.0, 0.55
local clouds, cloudAt = {}, 0
local function cloud(pos, vel, from, to, life, strength, own)
	cloudAt = cloudAt % LIMIT.clouds + 1
	local c = clouds[cloudAt]
	if not c then
		c = { at = Instance.new("Attachment") }
		c.at.Parent = host
		c.e = emitter(c.at, TEX.Smoke, { Color = GREY, Rotation = TURN, RotSpeed = NumberRange.new(-22, 22), LightEmission = 0, LightInfluence = 0.6, LockedToPart = true })
		clouds[cloudAt] = c
	end
	if c.off then
		c.e:Clear()
	end
	c.pos, c.vel, c.off, c.sway, c.own = pos, vel, now + life, random() * 6, own
	c.at.Position = pos
	c.e.Lifetime = NumberRange.new(life)
	c.e.Size = seq(0, from, 0.12, from + (to - from) * 0.42, 0.4, from + (to - from) * 0.72, 1, to) -- opens fast, then only drifts apart
	c.e.Transparency = seq(0, 1, 0.08, 1 - strength, 0.35, 1 - strength * 0.72, 0.7, 1 - strength * 0.28, 1, 1)
	c.e:Emit(1)
end
local function stepClouds(dt, carry)
	local slow = math.exp(-dt * BRAKE)
	for _, c in ipairs(clouds) do
		if c.off then
			if now > c.off then
				c.off = nil
			else
				c.vel = c.vel * slow + V3(0, RISE * dt * (1 - slow) * 6, 0)
				c.pos += (c.vel + V3(math.sin(now * 2.6 + c.sway) * 0.05, RISE * 0.5, math.cos(now * 2.1 + c.sway) * 0.05) + (c.own and carry or ZERO)) * dt
				c.at.Position = c.pos
			end
		end
	end
end

-- ===== the gun in the hand =====
-- the fire of one shot: white-gold, then orange, then a dull red rest. The colours and the fading do the timing, so it looks the same at 30 and 60 frames
local BURN = tint(0, Color3.fromRGB(255, 252, 240), 0.35, Color3.fromRGB(255, 214, 140), 0.75, Color3.fromRGB(240, 120, 50), 1, Color3.fromRGB(160, 50, 20))
local HOT = tint(0, Color3.fromRGB(255, 190, 95), 0.5, Color3.fromRGB(240, 120, 45), 1, Color3.fromRGB(150, 45, 15))
local BEAM, BEAM_LATE = ColorSequence.new(Color3.new(1, 1, 1)), ColorSequence.new(Color3.fromRGB(255, 150, 70))
local EMBER = ColorSequence.new(Color3.fromRGB(255, 130, 50))
local FADE, FADE_HOT, FADE_GLOW = seq(0, 0, 0.35, 0.12, 0.72, 0.72, 1, 1), seq(0, 0.30, 0.4, 0.45, 1, 1), seq(0, 0.42, 0.45, 0.72, 1, 1)
local Gun = {}
Gun.__index = Gun
local held -- the gun that was placed last
-- muzzle = attachment at the end of the barrel, its -Z looks out of it. big = 1 in the player's hands, about 3 for a gun seen from a distance
function GunFx.new(name, muzzle, big)
	local c = GunFx.GUNS[name]
	big = big or 1
	local g = setmetatable({ c = c, big = big, own = big == 1, muzzle = muzzle, port = nil, vel = ZERO, heat = 0, last = -10, seen = -10, shots = 0, due = {}, later = {}, flames = {} }, Gun)
	local function shine(texture, set)
		local e = emitter(muzzle, texture, { LightEmission = 1, LightInfluence = 0, Lifetime = NumberRange.new(c.life), Rotation = TURN, LockedToPart = true })
		for k, v in pairs(set) do
			e[k] = v
		end
		return e
	end
	g.glow = shine(TEX.Glow, { Transparency = FADE_GLOW, Lifetime = NumberRange.new(c.life * 1.15), Color = c.ember and EMBER or nil })
	if c.star then
		g.back = shine(TEX.Flash[1], { Color = HOT, Transparency = FADE_HOT, Lifetime = NumberRange.new(c.life * 1.2) })
		g.core = shine(TEX.Flash[1], { Color = BURN, Transparency = FADE, ZOffset = 0.02 })
		g.sparks = shine(TEX.Spark, { LockedToPart = false, Speed = NumberRange.new(14, 30), Lifetime = NumberRange.new(0.05, 0.15), SpreadAngle = Vector2.new(20, 20), Drag = 7, Acceleration = V3(0, -26, 0), EmissionDirection = Enum.NormalId.Front, Color = tint(0, Color3.fromRGB(255, 226, 160), 1, Color3.fromRGB(255, 120, 40)), Size = seq(0, 0.05 * big ^ 0.6, 1, 0.012 * big ^ 0.6) })
	end
	for i, f in ipairs(c.flames) do
		local tip = Instance.new("Attachment")
		tip.Name, tip.Parent = "FlameTip" .. i, muzzle.Parent
		local b = Instance.new("Beam")
		b.Attachment0, b.Attachment1 = muzzle, tip
		b.FaceCamera, b.LightInfluence, b.LightEmission, b.Segments = true, 0, 1, 1
		b.TextureMode, b.Enabled = Enum.TextureMode.Stretch, false
		b.Parent = muzzle.Parent
		g.flames[i] = { beam = b, tip = tip, dir = f[1].Unit }
	end
	local l = Instance.new("PointLight")
	l.Color, l.Range, l.Brightness, l.Shadows = Color3.fromRGB(255, 180, 90), c.light[1] * (big > 1 and 1.25 or 1), 0, false
	l.Parent = muzzle
	g.light = l
	return g
end
function Gun:off() -- put away
	self.light.Brightness = 0
	table.clear(self.due)
	table.clear(self.later)
	for _, f in ipairs(self.flames) do
		f.beam.Enabled = false
	end
end
-- every frame after the gun was moved: where the port is (right = out of the port), how fast the player moves
function Gun:place(port, vel)
	if held ~= self then
		if held then
			held:off()
		end
		self:off() -- nothing left over from the last time it was out
	end
	self.port, self.vel, self.seen = port, vel, os.clock()
	held = self
end
function Gun:shot()
	local c = self.c
	local t = os.clock()
	self.shots = t - self.last < 0.35 and self.shots + 1 or 1
	self.last = t
	self.heat = min(self.heat + 1, 14)
	if c.shell[2] then
		self.due[#self.due + 1] = t + c.shell[2]
	end
	for _, s in ipairs(c.smoke) do -- first the fire, then the smoke
		if (self.shots - 1) % s[8] == 0 then
			self.later[#self.later + 1] = { t + s[1], s }
		end
	end
	local power = c.beat[(self.shots - 1) % #c.beat + 1] * (0.9 + 0.2 * random()) -- no two shots of a burst are the same
	self.life = math.max(c.life, frame * 1.7) * (self.own and 1 or 1.2) -- on a slow phone the fire must not fall between two pictures
	local big = self.big
	if not self.own then -- from far away it would only be a dot: you must see where the shot came from
		big *= clamp((self.muzzle.WorldPosition - camera.CFrame.Position).Magnitude / 16, 1, 2)
	end
	self.glow.Lifetime = NumberRange.new(self.life * 1.15)
	self.bright = roll(c.light[2]) * power
	self.light.Brightness = self.bright
	if c.ember then
		if random() < c.ember then
			self.glow.Size = NumberSequence.new(roll(c.glow) * big)
			self.glow:Emit(1)
		end
		return
	end
	local size = roll(c.star[2]) * power * big
	local turn = c.star[3] and c.star[3][1] + (random() * 2 - 1) * c.star[3][2] or random() * 360
	self.core.Lifetime, self.back.Lifetime = NumberRange.new(self.life), NumberRange.new(self.life * 1.2)
	self.core.Texture, self.core.Rotation, self.core.Size = TEX.Flash[any(c.star[1])], NumberRange.new(turn), seq(0, size * 0.86, 0.35, size * 1.08, 1, size * 1.25)
	self.core:Emit(1)
	self.back.Texture, self.back.Rotation, self.back.Size = any(TEX.Flash), NumberRange.new(turn + 30 + random() * 40), seq(0, size * c.hot * 0.8, 1, size * c.hot * 1.2)
	self.back:Emit(1)
	local w = roll(c.glow) * (0.6 + 0.4 * power) * big
	self.glow.Size = seq(0, w, 1, w * 1.2)
	self.glow:Emit(1)
	local n = random(c.sparks[1], c.sparks[2])
	if n > 0 then
		self.sparks:Emit(n)
	end
	for i, f in ipairs(self.flames) do
		local d = c.flames[i]
		f.on = random() < d[4] * (0.5 + 0.5 * power)
		if f.on then
			f.width, f.reach = roll(d[2]) * power * big, roll(d[3]) * power * big
			f.beam.Texture = any(TEX.Side)
		end
	end
end
local function stepGun(g)
	local c, since = g.c, now - g.last
	-- light and flames: full in the frame of the shot, half burnt out in the next, then gone
	local u = since / (g.life or c.life)
	g.light.Brightness = u < 0.3 and g.bright or u < 0.75 and (g.bright or 0) * 0.35 or 0
	for _, f in ipairs(g.flames) do
		local on = f.on and u < 0.85
		if on then
			local grow = u < 0.3 and 1 or 1.25
			f.tip.Position = g.muzzle.Position + f.dir * (f.reach * grow)
			f.beam.Width0, f.beam.Width1 = f.width * (u < 0.3 and 1 or 0.7), f.width * 0.55
			f.beam.Transparency = NumberSequence.new(u < 0.3 and 0 or 0.55)
			f.beam.Color = u < 0.3 and BEAM or BEAM_LATE
		end
		f.beam.Enabled = on or false
	end
	for i = #g.later, 1, -1 do
		local s = g.later[i]
		if now >= s[1] then
			table.remove(g.later, i)
			local d, at = s[2], g.muzzle.WorldCFrame
			if d[9] and g.port then
				at = g.port
			end
			local out, force = at:VectorToWorldSpace(d[2].Unit), d[3] * (0.8 + 0.4 * random())
			for k = 1, d[4] do -- the fast ones run ahead and open wide, the slow ones stay thin at the barrel: together one streak
				local q = k / d[4]
				local side = V3(random() - 0.5, random() - 0.5, random() - 0.5) * (0.5 * q)
				cloud(at.Position + out * 0.03, (out + side) * (force * (0.25 + 0.75 * q) * g.big ^ 0.7), 0.03 * g.big, d[5] * g.big ^ 0.85 * (0.45 + 0.55 * q) * (0.85 + 0.3 * random()), d[6] * g.big ^ 0.3 * (0.7 + 0.4 * random()), d[7] * (1.15 - 0.3 * q), g.own)
			end
		end
	end
	-- the barrel smokes when it was used and gets quiet: thickest at the start, then a thin thread that dies out
	local b = c.barrel
	local long = b[3] + g.heat * b[4]
	if g.heat >= b[1] and since > b[2] and since < b[2] + long then
		local v = (since - b[2]) / long
		if now >= (g.wisp or 0) then
			g.wisp = now + 0.085 + 0.10 * v
			cloud(g.muzzle.WorldPosition, V3((random() - 0.5) * 0.16, 0.42, (random() - 0.5) * 0.16), 0.02 * g.big, b[6] * g.big ^ 0.8 * (0.8 + 0.4 * random()), 0.75 + 0.35 * random(), b[5] * (1 - v) ^ 0.8, g.own)
		end
	elseif since >= b[2] + long then
		g.heat = 0
	end
end

-- ===== shells: thrown out of the port, bounce twice, lie on the floor for a few seconds, then make room =====
local SHELL_STAY, SHELL_PULL = 6, 80 -- seconds on the floor, gravity (slower than Roblox: they fly right in front of the eye)
local shells, pool = {}, {}
local foley -- asked for when the first shell lands or the first bullet hits
local rays = RaycastParams.new()
rays.FilterType = Enum.RaycastFilterType.Exclude
rays.IgnoreWater = true
local COPPER, RED = Color3.fromRGB(172, 116, 74), Color3.fromRGB(150, 22, 18)
local function still(p)
	p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = true, false, false, false, false
end
-- a shell with its base toward -Z, size changed to fit the gun it comes out of. returns the thing and its radius
local function makeShell(kind, scale)
	local folder = ReplicatedStorage:FindFirstChild("GunFX")
	if kind == "Shell12" and folder then
		local m, hull, head = Instance.new("Model"), folder.Shell12Hull:Clone(), folder.Shell12Head:Clone()
		hull.Size, hull.Color = hull.Size * scale, RED
		head.Size = V3(head.Size.X * 1.33, head.Size.Y, head.Size.Z) * scale
		hull.CFrame, head.CFrame = CFrame.identity, CFrame.new(0.1397 * scale, 0, 0)
		still(hull)
		still(head)
		hull.Parent, head.Parent = m, m
		m.WorldPivot = CFrame.lookAt(ZERO, Vector3.xAxis)
		m.Name = "Casing"
		return m, hull.Size.Y / 2
	end
	local t = folder and folder:FindFirstChild(kind)
	local p = t and t:Clone() or Instance.new("Part")
	if not t then
		p.Size, p.Color, p.Material = V3(0.05, 0.05, 0.13), Color3.fromRGB(196, 158, 72), Enum.Material.Metal
	end
	if kind == "Casing762" then
		p.Color = COPPER
	end
	p.Size *= scale
	p.Name = "Casing"
	still(p)
	return p, min(p.Size.X, p.Size.Y, p.Size.Z) / 2
end
local function drop(s) -- back into the box
	s.part.Parent = nil
	pool[s.kind] = pool[s.kind] or {}
	table.insert(pool[s.kind], s)
end
function Gun:eject()
	local c, port = self.c.shell, self.port
	if not port then
		return
	end
	local n, first = 0, nil -- the soldiers have places of their own, theirs must not push the player's shells away
	for i, s in ipairs(shells) do
		if s.own == self.own then
			n, first = n + 1, first or i
		end
	end
	if n >= (self.own and LIMIT.shells or 6) then
		drop(table.remove(shells, first))
	end
	local kind = self.own and c[1] or c[1] .. "Far"
	local s = pool[kind] and table.remove(pool[kind])
	if not s then
		local part, r = makeShell(c[1], c[7] * (self.own and 1 or 1.64)) -- his gun is built bigger than the one in front of the eye
		s = { kind = kind, part = part, r = r }
	end
	s.pos = port.Position
	s.vel = self.vel + port.RightVector * between(c[3]) + port.UpVector * between(c[4]) + port.LookVector * between(c[5])
	s.rot = port.Rotation * CFrame.Angles(0, math.pi, 0) -- base to the back, like it sat in the chamber
	s.axis = (port.UpVector * (0.7 + random()) + port.RightVector * (random() - 0.5) + port.LookVector * (random() - 0.5)).Unit
	s.spin = c[6] * (0.75 + random() * 0.5)
	s.hits, s.rest, s.born, s.own = 0, nil, now, self.own
	-- where is the floor, is there a wall next to the port? two rays, then the flight is only arithmetic
	local skip = { camera, player.Character }
	skip[#skip + 1] = workspace:FindFirstChild("Enemies") -- his own arm is not the floor
	rays.FilterDescendantsInstances = skip
	local flat = V3(s.vel.X, 0, s.vel.Z)
	local wall = flat.Magnitude > 1 and workspace:Raycast(s.pos, flat * 0.5, rays)
	s.wall = wall and { p = wall.Position, n = wall.Normal } or nil
	local reach = wall and (wall.Position - s.pos).Magnitude / flat.Magnitude or 0.42
	local floor = workspace:Raycast(s.pos + flat * (min(reach, 0.42) * 0.9), V3(0, -30, 0), rays)
	s.floor, s.normal = floor and floor.Position.Y, floor and floor.Normal
	s.part.Parent = camera
	s.part:PivotTo(CFrame.new(s.pos) * s.rot)
	table.insert(shells, s)
end
local function stepShells(dt)
	for i = #shells, 1, -1 do
		local s = shells[i]
		if s.rest then
			if now - s.rest > SHELL_STAY then
				table.remove(shells, i)
				drop(s)
			end
		elseif not s.floor and now - s.born > 0.8 then
			table.remove(shells, i)
			drop(s)
		else
			s.vel -= V3(0, SHELL_PULL * dt, 0)
			local p = s.pos + s.vel * dt
			if s.wall and (p - s.wall.p):Dot(s.wall.n) < s.r then
				local out = s.vel:Dot(s.wall.n)
				s.vel -= s.wall.n * (out * 1.35)
				p = s.pos + s.vel * dt
				s.wall = nil
			end
			s.rot = CFrame.fromAxisAngle(s.axis, s.spin * dt) * s.rot
			if s.floor and p.Y <= s.floor + s.r and s.vel.Y < 0 then
				s.hits += 1
				if s.hits == 1 then
					foley = foley or require(ReplicatedStorage:WaitForChild("Foley"))
					foley.shell(p, string.find(s.kind, "Shell12") or string.find(s.kind, "338"))
				end
				p = V3(p.X, s.floor + s.r, p.Z)
				if s.hits >= 3 or s.vel.Y > -3 then
					-- it lies down: long side flat on the floor
					local n = s.normal or UP
					local along = s.rot.LookVector
					along -= n * along:Dot(n)
					along = along.Magnitude > 0.05 and along.Unit or n:Cross(Vector3.xAxis).Unit
					s.rot = CFrame.lookAt(ZERO, along, n)
					s.rest = now
				else
					s.vel = V3(s.vel.X * 0.45 + (random() - 0.5) * 2, -s.vel.Y * 0.30, s.vel.Z * 0.45 + (random() - 0.5) * 2)
					s.spin *= 0.55
				end
			end
			s.pos = p
			s.part:PivotTo(CFrame.new(p) * s.rot)
		end
	end
end

-- ===== what a bullet does to the thing it hits =====
local KIND = {} -- material name -> kind
for kind, list in pairs({
	metal = { "Metal", "DiamondPlate", "CorrodedMetal", "Foil" },
	wood = { "Wood", "WoodPlanks" },
	stone = { "Concrete", "Brick", "Cobblestone", "Granite", "Marble", "Slate", "Pavement", "Limestone", "Basalt", "Rock", "Asphalt", "Sandstone", "Plaster", "CeramicTiles", "RoofShingles", "ClayRoofTiles", "Pebble" },
	dirt = { "Ground", "Mud", "Grass", "LeafyGrass", "Sand", "Snow", "Salt" },
	glass = { "Glass", "Ice", "Glacier" },
}) do
	for _, n in ipairs(list) do
		KIND[n] = kind
	end
end
-- Kept calm on purpose (user, 2026-12-22): one short burst, no clouds.
-- chips = picture, how many, size, speed, how much of the wall colour. dust = how many, end size, strength, colour it goes to, how far
-- spark = how many. hole = picture, size, how much white is mixed into the wall colour
local PALE, SOIL = Color3.fromRGB(214, 209, 199), Color3.fromRGB(150, 120, 88)
local HIT = {
	metal = { spark = { 4, 7 }, dust = { 1, 0.30, 0.22, PALE, 0.5 }, hole = { "HoleMetal", { 0.18, 0.26 }, 0.45 } },
	wood = { chips = { "ChipWood", { 2, 4 }, { 0.12, 0.22 }, { 5, 11 }, 0.25 }, dust = { 2, 0.42, 0.32, PALE, 0.4 }, hole = { "HoleWood", { 0.24, 0.34 }, 0.45 } },
	stone = { chips = { "ChipStone", { 2, 4 }, { 0.08, 0.16 }, { 6, 13 }, 0.6 }, dust = { 3, 0.55, 0.30, PALE, 0.35 }, spark = { 0, 2 }, hole = { "HoleStone", { 0.26, 0.36 }, 0.45 } },
	dirt = { chips = { "ChipStone", { 3, 5 }, { 0.07, 0.14 }, { 5, 10 }, 0.95 }, dust = { 3, 0.62, 0.52, SOIL, 0.5 } },
	glass = { chips = { "ChipGlass", { 3, 5 }, { 0.10, 0.20 }, { 5, 11 }, 0 }, dust = { 1, 0.35, 0.20, Color3.new(1, 1, 1), 0.6 }, hole = { "HoleGlass", { 0.45, 0.65 }, 1 } },
	soft = { dust = { 2, 0.36, 0.30, PALE, 0.35 }, hole = { "HoleStone", { 0.20, 0.28 }, 0.45 } },
}
-- eight bursts take turns, so a hit never moves or recolours the one before it. Their emitters are made the first time they are needed
local BURST = {
	dust = { "Smoke", { Speed = NumberRange.new(0.6, 1.6), Lifetime = NumberRange.new(0.35, 0.65), SpreadAngle = Vector2.new(25, 25), LightEmission = 0, LightInfluence = 1, EmissionDirection = Enum.NormalId.Front, Rotation = TURN, RotSpeed = NumberRange.new(-30, 30) } },
	spark = { "Spark", { Speed = NumberRange.new(8, 20), Lifetime = NumberRange.new(0.06, 0.16), SpreadAngle = Vector2.new(45, 45), Drag = 3, Acceleration = V3(0, -50, 0), LightEmission = 1, LightInfluence = 0, EmissionDirection = Enum.NormalId.Front, Orientation = Enum.ParticleOrientation.VelocityParallel, Color = ColorSequence.new(Color3.fromRGB(255, 232, 180), Color3.fromRGB(255, 130, 50)), Size = seq(0, 0.075, 1, 0.015), Squash = NumberSequence.new(1.6) } },
}
local CHIP = { SpreadAngle = Vector2.new(48, 48), Lifetime = NumberRange.new(0.25, 0.50), Drag = 1.5, Acceleration = V3(0, -62, 0), RotSpeed = NumberRange.new(-420, 420), Rotation = TURN, LightEmission = 0, LightInfluence = 1, EmissionDirection = Enum.NormalId.Front, Transparency = seq(0, 0, 0.8, 0, 1, 1), FlipbookLayout = Enum.ParticleFlipbookLayout.Grid2x2, FlipbookMode = Enum.ParticleFlipbookMode.Loop, FlipbookStartRandom = true, FlipbookFramerate = NumberRange.new(0) }
local bursts, burstAt = {}, 0
local function part(b, name) -- one emitter of a burst
	if not b[name] then
		local d = BURST[name] or { name, CHIP }
		b[name] = emitter(b.at, TEX[d[1]], d[2])
	end
	return b[name]
end

local holes, holeAt = {}, 0
local holeFolder
local function wallColour(hit)
	local i = hit.Instance
	if i:IsA("Terrain") then
		local ok, c = pcall(function()
			return workspace.Terrain:GetMaterialColor(hit.Material)
		end)
		return ok and c or Color3.fromRGB(130, 130, 125)
	end
	return i.Color
end
-- hit = RaycastResult, small = one of many pellets (the mark and a little dust), dir = where the bullet flew
local struck
function GunFx.hit(hit, small, dir)
	local inst, n, pos = hit.Instance, hit.Normal, hit.Position
	local ground = inst:IsA("Terrain")
	local wall = not ground and inst:GetAttribute("Surface") -- the invisible box of a house wall: its Material and Color are what one sees there. "flat" = dust, but no hole
	if not ground and inst.Transparency > 0.95 and not wall then
		return -- an invisible border
	end
	struck = struck or ReplicatedStorage:FindFirstChild("Struck")
	if struck then
		struck:Fire(inst, "bullet", pos, dir or -n)
	end
	local kind = KIND[hit.Material.Name] or "soft" -- plastic, cloth, carpet, rubber
	local h, tint = HIT[kind], wallColour(hit)
	if not small then
		foley = foley or require(ReplicatedStorage:WaitForChild("Foley"))
		foley.bullet(kind, inst, pos)
	end
	local up = math.abs(n.Y) > 0.95 and Vector3.xAxis or UP -- floors and ceilings need another "up"
	burstAt = burstAt % 8 + 1
	local b = bursts[burstAt]
	if not b then
		b = { at = Instance.new("Attachment") }
		b.at.Parent = host
		bursts[burstAt] = b
	end
	b.at.WorldCFrame = CFrame.lookAt(pos + n * 0.02, pos + n, up)
	local c, d = h.chips, h.dust
	if c and TEX[c[1]] ~= NONE then
		local e, z = part(b, c[1]), between(c[3])
		e.Size = seq(0, z, 1, z * 0.85)
		e.Speed = NumberRange.new(c[4][1], c[4][2])
		e.Color = ColorSequence.new(Color3.new(1, 1, 1):Lerp(tint, c[5]))
		e:Emit(small and 1 or random(c[2][1], c[2][2]))
	end
	if h.spark and not (small and kind ~= "metal") then
		part(b, "spark"):Emit(small and 2 or random(h.spark[1], h.spark[2]))
	end
	local e = part(b, "dust")
	e.Size = seq(0, d[2] * 0.25, 0.3, d[2] * 0.7, 1, d[2])
	e.Transparency = seq(0, 1 - d[3], 1, 1)
	e.Color = ColorSequence.new(tint:Lerp(d[4], d[5]))
	e:Emit(small and 1 or d[1])
	local q = h.hole
	if not q or wall == "flat" or not ground and (inst.Size.Magnitude < 0.6 or inst.Transparency > 0.6 and kind ~= "glass" and not wall) then
		return
	end
	holeAt = holeAt % LIMIT.holes + 1
	local o = holes[holeAt]
	if o and not pcall(function()
		o.part.Parent = nil
	end) then
		o = nil -- it was stuck to something that got destroyed
	end
	if not o then
		local p = Instance.new("Part")
		p.Name, p.Transparency, p.Massless = "Hole", 1, true
		p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = false, false, false, false
		local mark = Instance.new("Decal")
		mark.Face = Enum.NormalId.Front
		mark.Parent = p
		local w = Instance.new("WeldConstraint")
		w.Enabled = false
		w.Part0 = p
		w.Parent = p
		o = { part = p, decal = mark, weld = w }
		holes[holeAt] = o
	end
	if not holeFolder or not holeFolder.Parent then
		holeFolder = workspace:FindFirstChild("BulletHoles") or Instance.new("Folder")
		holeFolder.Name, holeFolder.Parent = "BulletHoles", workspace
	end
	local size = between(q[2])
	o.weld.Enabled, o.weld.Part1 = false, nil
	o.part.Anchored = true
	o.part.Size = V3(size, size, 0.02)
	if kind == "wood" and not ground then -- torn along the grain: Roblox wood runs sideways on every face
		local cf = inst.CFrame
		up = math.abs(cf.RightVector:Dot(n)) < 0.7 and cf.RightVector or cf.LookVector
	end
	o.part.CFrame = CFrame.lookAt(pos + n * 0.012, pos + n * 2, up) * CFrame.Angles(0, 0, kind == "wood" and (random() - 0.5) * 0.2 or random() * math.pi * 2)
	o.decal.Texture, o.decal.Transparency = TEX[q[1]] ~= NONE and TEX[q[1]] or TEX.HoleStone, 0
	o.decal.Color3 = tint:Lerp(Color3.new(1, 1, 1), q[3])
	o.part.Parent = holeFolder
	if inst:IsA("BasePart") and not inst:IsA("Terrain") and not inst.Anchored then
		o.part.Anchored = false
		o.weld.Part1 = inst
		o.weld.Enabled = true
	end
	o.gone = now + 60
end

-- ===== the place around you =====
-- Outside a shot is dry and its echo rolls away. In a room the echo is cut and the walls answer: louder in the low end, dull, short in a small room,
-- long in a hall. An alley (walls but no roof) gives a little of it. One ray every 0.05 s looks around, the whole picture is never older than half a second
local Room = { inside = false, wet = 0, size = 0, tail = 1, seen = {}, at = 0, next = 0, look = { UP } }
for i = 0, 7 do
	table.insert(Room.look, (CFrame.Angles(0, i * math.pi / 4, 0) * CFrame.Angles(math.rad(10), 0, 0)).LookVector)
end
GunFx.Sounds = Instance.new("SoundGroup") -- every sound of the guns in your hands
GunFx.Sounds.Name, GunFx.Sounds.Volume = "Guns", 1
Room.echo = Instance.new("ReverbSoundEffect")
Room.echo.DryLevel, Room.echo.WetLevel, Room.echo.Density, Room.echo.Diffusion, Room.echo.Enabled = 0, -80, 1, 0.8, false
Room.echo.Parent = GunFx.Sounds
Room.tone = Instance.new("EqualizerSoundEffect")
Room.tone.LowGain, Room.tone.MidGain, Room.tone.HighGain, Room.tone.Enabled = 0, 0, 0, false
Room.tone.Parent = GunFx.Sounds
GunFx.Sounds.Parent = SoundService
GunFx.Loud = Instance.new("SoundGroup") -- shots that have their room in the recording: no echo on top
GunFx.Loud.Name, GunFx.Loud.Volume, GunFx.Loud.Parent = "LoudGuns", 1, SoundService
local function lookAround()
	if now < Room.next then
		return
	end
	Room.next = now + 0.05
	Room.at = Room.at % #Room.look + 1
	rays.FilterDescendantsInstances = { camera, player.Character }
	local hit = workspace:Raycast(camera.CFrame.Position, Room.look[Room.at] * 70, rays)
	Room.seen[Room.at] = hit and (hit.Instance.Transparency < 0.9 or hit.Instance:GetAttribute("Surface")) and hit.Distance or nil -- invisible borders of the map do not echo, house walls do
	local walls, far = 0, 0
	for i = 2, #Room.look do
		if Room.seen[i] then
			walls += 1 / 8
			far += Room.seen[i]
		end
	end
	local size = walls > 0 and far / (walls * 8) or 0
	local goal = Room.seen[1] and math.max(walls - 0.25, 0) / 0.75 or walls > 0.4 and 0.30 * (1 - size / 70) or 0
	Room.wet += (goal - Room.wet) * 0.16
	Room.size += (size - Room.size) * 0.2
	local w = Room.wet
	local on = w > 0.04
	Room.echo.Enabled, Room.tone.Enabled = on, on
	if on then
		Room.echo.WetLevel = -26 + 22 * math.sqrt(w)
		Room.echo.DecayTime = clamp(0.35 + Room.size * 0.045, 0.4, 2.4)
		Room.tone.LowGain, Room.tone.MidGain, Room.tone.HighGain = 2.5 * w, 1 * w, -4 * w
	end
	Room.tail = 1 - 0.75 * w
end
-- Many sounds lie one after the other in one file (few uploads). This plays one of them and stops it in the silence before the next one
local over = {} -- sound -> when to stop. A newer play of the same sound moves it, so that one is never cut
function GunFx.piece(s, start, length)
	if not s.IsLoaded then -- a phone still gets it ready: a moment late instead of not at all
		local asked = os.clock()
		s.Loaded:Once(function()
			if s.Parent and os.clock() - asked < 0.6 then
				GunFx.piece(s, start, length)
			end
		end)
		return
	end
	s.TimePosition = start or 0
	s:Play()
	over[s] = length and os.clock() + length / s.PlaybackSpeed + 0.1 or nil -- 0.1: a phone may begin a little late
end
local voices = {} -- sound -> eight copies that take turns, so nothing piles up in full auto
function GunFx.bang(sound, pitch, start, length) -- plays a shot
	local v = voices[sound]
	if not v then
		v = { n = 0, fade = {} }
		for i = 1, 8 do
			v[i] = sound:Clone()
			v[i].SoundGroup = GunFx.Sounds
			v[i].Parent = SoundService
		end
		voices[sound] = v
	end
	v.n = v.n % 8 + 1
	local s = v[v.n]
	if v.fade[v.n] then
		v.fade[v.n]:Cancel()
		v.fade[v.n] = nil
	end
	s.PlaybackSpeed, s.Volume = pitch, sound.Volume
	GunFx.piece(s, start, length)
	if Room.wet > 0.25 then -- the recorded outdoor echo does not belong in a room
		v.fade[v.n] = TweenService:Create(s, TweenInfo.new(0.6, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { Volume = sound.Volume * (1 - 0.85 * Room.wet) })
		v.fade[v.n]:Play()
	end
end
function GunFx.inside() -- a roof and walls around you? An alley without a roof is outside (wet 0.3 at most). Two limits, so a doorway does not flip it with every shot
	Room.inside = Room.wet > (Room.inside and 0.32 or 0.42)
	return Room.inside
end
function GunFx.echo(volume) -- how loud the echo sample of a gun is here
	return volume * Room.tail
end

-- ===== guns in other hands (soldiers) =====
-- the very same fire as in the player's hands, only made for looking at it from a distance
local others = {}
function GunFx.other(name, muzzle) -- call :shot() for a shot (set .port before, that is where the shell comes out), :gone() when nobody holds it any more
	local g = GunFx.new(name, muzzle, 3)
	others[g] = true
	return g
end
function Gun:gone()
	others[self] = nil
	self:off()
end

-- ===== blood =====
-- Only a red puff and a few drops that are gone again at once. NOTHING STAYS: no puddle, no spots, no stains on clothes (user, 2026-12-22).
-- Roblox calls blood that pools, splatters or stains "realistic", red particles are "unrealistic": this keeps the rating low. BLOOD = false turns all of it off.
GunFx.BLOOD = true
do
	local rules = ReplicatedStorage:FindFirstChild("GameRules")
	local ok, r = pcall(function()
		return rules and require(rules)
	end)
	if ok and r and r.Blood == false then
		GunFx.BLOOD = false
	end
end
local MIST, FRESH = Color3.fromRGB(88, 8, 8), Color3.fromRGB(74, 5, 6)
local DROPS = 32 -- how many exist at once
local drops, dropAt, puffs, puffAt = {}, 0, {}, 0
local function red() -- a round drop: a ball that can be squeezed to any shape
	local p = Instance.new("Part")
	p.Material, p.Color, p.TopSurface, p.BottomSurface = Enum.Material.SmoothPlastic, FRESH, Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
	p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = true, false, false, false, false
	p.Name = "Red"
	local m = Instance.new("SpecialMesh")
	m.MeshType = Enum.MeshType.Sphere
	m.Parent = p
	return p
end
local function spread(dir, wide) -- dir, turned away from itself by up to `wide`
	return (dir + V3(random() - 0.5, random() - 0.5, random() - 0.5) * (2 * wide)).Unit
end
local bloodRays = RaycastParams.new()
bloodRays.FilterType, bloodRays.IgnoreWater = Enum.RaycastFilterType.Exclude, true
local function spray(pos, vel, size)
	dropAt = dropAt % DROPS + 1
	local d = drops[dropAt]
	if not d then
		d = { part = red() }
		drops[dropAt] = d
	end
	d.pos, d.vel, d.size, d.born, d.live = pos, vel, size, now, true
	d.part.Parent = host.Parent and host or camera
end
-- the clothes stand a little outside of the body blocks, the head you see is a round one inside its block
local CLOTH = { Torso = V3(0.075, 0.05, 0.11), ["Left Leg"] = V3(0.08, 0.04, 0.10), ["Right Leg"] = V3(0.08, 0.04, 0.10), ["Left Arm"] = V3(0.09, 0.03, 0.09), ["Right Arm"] = V3(0.09, 0.03, 0.09) }
local function skin(part, pos, normal, dir) -- the place you would see it at, and which way it looks there (both in the space of the part)
	local p, n = part.CFrame:PointToObjectSpace(pos), part.CFrame:VectorToObjectSpace(normal)
	if part.Name == "Head" then
		local d = part.CFrame:VectorToObjectSpace(dir)
		local flat, back = V3(d.X, 0, d.Z), V3(p.X, 0, p.Z)
		if flat.Magnitude < 0.05 then
			return p, n
		end
		flat = flat.Unit
		local side = back - flat * back:Dot(flat) -- how far the bullet passes beside the middle
		side = side.Magnitude > 0.5 and side.Unit * 0.5 or side
		local out = side - flat * math.sqrt(0.64 ^ 2 - side.Magnitude ^ 2)
		return V3(out.X, math.clamp(p.Y, -0.5, 0.5), out.Z), out.Unit
	end
	local c = CLOTH[part.Name]
	if c and not (part.Name:find("Arm") and p.Y < 0.1) then -- short sleeves
		p += V3(n.X * c.X, n.Y * c.Y, n.Z * c.Z)
	end
	return p, n
end
-- a bullet goes into a body: hit = the raycast result, dir = where the bullet flies, lies = he is dead already (then it is much less), few = one more pellet of the same shot
function GunFx.blood(hit, dir, lies, few)
	if not GunFx.BLOOD then
		return
	end
	local part, pos = hit.Instance, hit.Position
	local body = part:FindFirstAncestorOfClass("Model")
	local head = part.Name == "Head"
	bloodRays.FilterDescendantsInstances = { camera, player.Character, body, workspace:FindFirstChild("Enemies") }
	local at, out = skin(part, pos, hit.Normal, dir)
	-- most of it leaves on the far side with the bullet, a little jumps back to the shooter and to the sides
	for _ = 1, (lies or few) and 2 or head and 8 or random(4, 6) do
		spray(pos + dir * (0.7 + 0.4 * random()), spread(dir, 0.32) * between({ 7, lies and 10 or 19 }) + V3(0, 1.5 * random(), 0), 0.035 + 0.05 * random() ^ 2)
	end
	for _ = 1, few and 0 or lies and 1 or random(2, 3) do
		spray(part.CFrame * at, spread(part.CFrame:VectorToWorldSpace(out), 0.9) * between({ 3, lies and 5 or 9 }) + V3(0, lies and 1 or 3, 0), 0.03 + 0.035 * random())
	end
	if not few then
		puffAt = puffAt % 5 + 1
		local e = puffs[puffAt]
		if not e then
			local a = Instance.new("Attachment")
			a.Parent = host
			e = emitter(a, "rbxasset://textures/particles/smoke_main.dds", { Color = ColorSequence.new(MIST), Rotation = TURN, Lifetime = NumberRange.new(0.12, 0.28), Speed = NumberRange.new(1, 9), SpreadAngle = Vector2.new(75, 75), Drag = 10, Transparency = seq(0, 0.45, 0.4, 0.66, 1, 1), LightEmission = 0, LightInfluence = 1 })
			puffs[puffAt] = e
		end
		local from = part.CFrame * at - dir * 0.12 -- in front of his clothes, inside the body nobody would see it
		e.Parent.WorldCFrame = CFrame.lookAt(from, from - dir) * CFrame.Angles(-math.pi / 2, 0, 0) -- opens toward the eye that looks at it
		local big = lies and 0.45 or head and 1.2 or 0.9
		e.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.2 * big), NumberSequenceKeypoint.new(0.35, 0.62 * big, 0.25 * big), NumberSequenceKeypoint.new(1, big, 0.3 * big) }) -- no two puffs the same size
		e:Emit(lies and 3 or head and 8 or 6)
	end
end
-- a blade: one puff as big as a coin for a tenth of a second. No drops, nothing lands
local nick
function GunFx.nick(hit, dir)
	if not GunFx.BLOOD then
		return
	end
	if not nick then
		local a = Instance.new("Attachment")
		a.Parent = host
		nick = emitter(a, "rbxasset://textures/particles/smoke_main.dds", { Color = ColorSequence.new(MIST), Rotation = TURN, Lifetime = NumberRange.new(0.10), Speed = NumberRange.new(1, 3), SpreadAngle = Vector2.new(60, 60), Drag = 8, Size = seq(0, 0.10, 1, 0.22), Transparency = seq(0, 0.5, 1, 1), LightEmission = 0, LightInfluence = 1 })
	end
	local at = skin(hit.Instance, hit.Position, hit.Normal, dir)
	nick.Parent.WorldCFrame = CFrame.new(hit.Instance.CFrame * at - dir * 0.1)
	nick:Emit(3)
end
local function stepBlood(dt)
	for _, d in ipairs(drops) do
		if d.live then
			d.vel = d.vel * (1 - min(1, 0.9 * dt)) - V3(0, 58 * dt, 0)
			local move = d.vel * dt
			local hit = workspace:Raycast(d.pos, move, bloodRays)
			if hit or now - d.born > 0.7 then
				d.live, d.part.Parent = false, nil -- it lands and is gone
			else
				d.pos += move
				local v = d.vel.Magnitude
				d.part.Size = V3(d.size, d.size, d.size * (1 + min(3, v * 0.14)))
				d.part.CFrame = CFrame.lookAt(d.pos, d.pos + d.vel)
			end
		end
	end
end

function GunFx.limit(shellMax, holeMax, cloudMax)
	LIMIT.shells, LIMIT.holes, LIMIT.clouds = shellMax or LIMIT.shells, holeMax or LIMIT.holes, cloudMax or LIMIT.clouds
end
function GunFx.clear()
	for i = #shells, 1, -1 do
		drop(table.remove(shells, i))
	end
	for _, o in ipairs(holes) do
		o.gone = nil
		pcall(function()
			o.part.Parent = nil
		end)
	end
	for _, c in ipairs(clouds) do
		c.off = nil
		c.e:Clear()
	end
	for _, d in ipairs(drops) do
		d.live, d.part.Parent = false, nil
	end
end

-- ===== every frame, after the guns were moved =====
local function step(dt)
	now = os.clock()
	dt = min(dt, 0.1)
	frame += (dt - frame) * 0.1
	if host.Parent ~= camera then
		host.Parent = camera
	end
	for s, t in pairs(over) do
		if now > t then
			over[s] = nil
			s:Stop()
		end
	end
	local g = held
	if g then
		stepGun(g)
		if now - g.seen < 0.05 then
			lookAround()
			while g.due[1] and now >= g.due[1] do
				table.remove(g.due, 1)
				g:eject()
			end
		else
			g:off()
			held = nil
		end
	end
	for o in pairs(others) do
		stepGun(o)
		while o.due[1] and now >= o.due[1] do
			table.remove(o.due, 1)
			o:eject()
		end
	end
	stepClouds(dt, held and held.vel * 0.93 or ZERO)
	stepShells(dt)
	stepBlood(dt)
	for _, o in ipairs(holes) do
		if o.gone and now > o.gone then
			o.decal.Transparency = min(1, o.decal.Transparency + dt)
			if o.decal.Transparency >= 1 then
				o.gone = nil
				pcall(function()
					o.part.Parent = nil
				end)
			end
		end
	end
end
RunService:BindToRenderStep("GunFx", Enum.RenderPriority.Camera.Value + 5, step)

task.spawn(function() -- load the pictures before the first shot
	local list = {}
	for _, t in pairs(TEX) do
		for _, id in ipairs(type(t) == "table" and t or { t }) do
			if id ~= NONE then
				list[#list + 1] = id
			end
		end
	end
	Fetch.job(list, 5)
end)

return GunFx
