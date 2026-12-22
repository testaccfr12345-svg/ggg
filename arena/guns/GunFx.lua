-- THE HIT: muzzle flash, light, gun smoke, shells, bullet impacts and shot sounds of every gun (client only, ReplicatedStorage).
-- One place for all guns. Everything is made once and reused, nothing is created or destroyed while shooting.
-- The gun scripts only say where the port is (place), that a shot was fired (shot) and what it hit (GunFx.hit).
-- Flash and smoke are the looks the user picked (2026-12-22): small, short, only a little smoke. Do not make them bigger.
local GunFx = {}

local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ContentProvider = game:GetService("ContentProvider")
local SoundService = game:GetService("SoundService")
local TweenService = game:GetService("TweenService")
local player = game:GetService("Players").LocalPlayer
local camera = workspace.CurrentCamera

local V3, ZERO, UP = Vector3.new, Vector3.zero, Vector3.yAxis
local random, clamp, min = math.random, math.clamp, math.min
local NONE = "rbxassetid://0" -- a picture that is not uploaded yet: its part of the effect stays off

GunFx.TEX = {
	Flash = { "rbxassetid://129601674159879", "rbxassetid://100601335369827", "rbxassetid://78303964923788", "rbxassetid://106897958959119", "rbxassetid://121086473214481" },
	Side = { "rbxassetid://105351628561684", "rbxassetid://73008001060642", "rbxassetid://71064639702569", "rbxassetid://131209131786921" },
	Glow = "rbxassetid://78615440676567",
	Spark = "rbxassetid://115254309039535",
	Smoke = "rbxassetid://115713613702198",
	ChipStone = NONE, -- 2x2 each
	ChipWood = NONE,
	ChipGlass = NONE,
	HoleStone = "rbxassetid://106772930517072",
	HoleMetal = NONE,
	HoleWood = NONE,
	HoleGlass = NONE,
}
local TEX = GunFx.TEX

-- { a, b } = a + b * random. flash = size, glow = size, sparks = how many, beam = width, taper, length, how often it shows, light = range, strength
-- puff = smoke sprites per shot. barrel = the wisp after shooting: wait, length, length per heat, rate, rate per heat, heat it needs, opacity, size
-- shell = model, wait, right / up / forward speed in gun axes, spin, scale of the model (the guns are not all built at the same scale)
GunFx.GUNS = {
	AKM = { heat = 1, flash = { 0.32, 0.22 }, second = 0.6, grow = 1.15, glow = { 0.7, 0.3 }, sparks = { 0, 4 }, beam = { { 0.14, 0.10 }, { 0.4, 0.4 }, { 0.30, 0.25 }, 0.85 }, light = { 12, { 2, 1.5 } }, puff = 2,
		barrel = { 0.3, 0.3, 0.035, 5, 0.45, 1, { 0.24, 0.13 }, { 0.025, 0.10, 0.20 } },
		shell = { "Casing762", 0.025, { 3.6, 5.0 }, { 5.6, 7.2 }, { 0.6, 2.2 }, 26, 0.68 } },
	UZI = { heat = 1, flash = { 0.26, 0.18 }, second = 0.6, grow = 1.15, glow = { 0.7, 0.3 }, sparks = { 0, 4 }, beam = { { 0.11, 0.08 }, { 0.4, 0.4 }, { 0.22, 0.18 }, 0.85 }, light = { 12, { 2, 1.5 } }, puff = 0,
		barrel = { 0.5, 0.25, 0.02, 1.2, 0.12, 5, { 0.14, 0.07 }, { 0.025, 0.10, 0.20 } },
		shell = { "Casing9mm", 0.016, { 4.4, 6.0 }, { 4.6, 6.2 }, { -0.8, 0.6 }, 34, 0.66 } },
	R870 = { heat = 4, fire = true, flash = { 0.8, 0.3 }, second = 1, grow = 1.25, glow = { 1.7, 0.5 }, sparks = { 10, 18 }, beam = { { 0.30, 0.12 }, { 0.55, 0.35 }, { 0.75, 0.35 }, 1 }, light = { 18, { 8, 2 } }, puff = 9,
		barrel = { 0.3, 0.3, 0.035, 6, 0.5, 1, { 0.26, 0.14 }, { 0.03, 0.12, 0.24 } },
		shell = { "Shell12", nil, { 4.2, 5.4 }, { 4.8, 6.2 }, { -1.4, 0.2 }, 15, 0.68 } },
	USP = { pistol = true, light = { 10, { 3, 0 } }, puff = 2,
		shell = { "Casing45", 0.025, { 5.6, 7.4 }, { 5.6, 7.4 }, { -1.6, -0.2 }, 30, 1.24 } },
	USPSD = { pistol = true, quiet = true, light = { 10, { 0, 0 } }, puff = 1,
		shell = { "Casing45", 0.025, { 5.6, 7.4 }, { 5.6, 7.4 }, { -1.6, -0.2 }, 30, 1.24 } },
	DEAGLE = { pistol = true, light = { 10, { 3, 0 } }, puff = 2,
		shell = { "Casing357", 0.032, { 5.4, 7.0 }, { 6.4, 8.2 }, { -2.0, -0.4 }, 24, 1.0 } },
}

local function between(r)
	return r[1] + (r[2] - r[1]) * random()
end
local function roll(r)
	return r[1] + r[2] * random()
end
local function seq(...) -- seq(time, value, time, value, ...)
	local a, k = { ... }, {}
	for i = 1, #a, 2 do
		k[#k + 1] = NumberSequenceKeypoint.new(a[i], a[i + 1])
	end
	return NumberSequence.new(k)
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

-- ===== the gun in the hand =====
local now = os.clock()
local GREY = ColorSequence.new(Color3.fromRGB(205, 206, 210))
local TURN = NumberRange.new(0, 360)
local function shine(at, texture, life, set) -- something that glows and sits on the muzzle
	local e = emitter(at, texture, { LightEmission = 1, LightInfluence = 0, Lifetime = NumberRange.new(life), Rotation = TURN, LockedToPart = true })
	for k, v in pairs(set or {}) do
		e[k] = v
	end
	return e
end
local Gun = {}
Gun.__index = Gun
local held -- the gun that was placed last
-- muzzle = attachment at the end of the barrel, tip = attachment that can be moved in front of it (long guns)
function GunFx.new(name, muzzle, tip)
	local c = GunFx.GUNS[name]
	local g = setmetatable({ c = c, muzzle = muzzle, tip = tip, port = nil, vel = ZERO, heat = 0, last = -10, seen = -10, due = {} }, Gun)
	g.puff = emitter(muzzle, TEX.Smoke, { Color = GREY, Size = seq(0, 0.02, 1, 0.16), Transparency = seq(0, 1, 0.15, 0.8, 1, 1), Lifetime = NumberRange.new(0.7), Speed = NumberRange.new(0.12, 0.25), Acceleration = V3(0, 0.5, 0), Rotation = TURN, LightEmission = 0, LightInfluence = 0.6, LockedToPart = true })
	local l = Instance.new("PointLight")
	l.Color, l.Range, l.Brightness, l.Shadows = Color3.fromRGB(255, 180, 90), c.light[1], 0, false
	l.Parent = muzzle
	g.light = l
	if c.pistol then
		g.core = shine(muzzle, TEX.Flash[1], 0.035, { Size = NumberSequence.new(0.32) })
		g.glow = shine(muzzle, TEX.Glow, 0.05, { Size = NumberSequence.new(0.55), Transparency = seq(0, 0.45, 1, 1) })
		return g
	end
	local big = c.fire
	g.core = shine(muzzle, TEX.Flash[1], big and 0.05 or 0.04)
	g.glow = shine(muzzle, TEX.Glow, big and 0.09 or 0.06, { Transparency = seq(0, big and 0.3 or 0.35, 1, 1) })
	g.sparks = shine(muzzle, TEX.Spark, 0.1, { LockedToPart = false, Speed = NumberRange.new(14, 26), Lifetime = NumberRange.new(0.05, 0.11), SpreadAngle = Vector2.new(22, 22), Drag = 8, Size = seq(0, 0.045, 1, 0.01), EmissionDirection = Enum.NormalId.Front })
	local function flame()
		local b = Instance.new("Beam")
		b.Attachment0, b.Attachment1 = muzzle, tip
		b.FaceCamera, b.LightInfluence, b.LightEmission, b.Segments = true, 0, 1, 1
		b.TextureMode, b.Transparency, b.Enabled = Enum.TextureMode.Stretch, NumberSequence.new(0), false
		b.Parent = muzzle.Parent
		return b
	end
	g.side = flame()
	g.dir = (tip.Position - muzzle.Position).Unit
	if big then
		g.puff.Size, g.puff.Transparency = seq(0, 0.05, 1, 0.36), seq(0, 1, 0.15, 0.76, 1, 1)
		g.puff.Lifetime, g.puff.Speed, g.puff.SpreadAngle = NumberRange.new(0.8), NumberRange.new(0.15, 0.35), Vector2.new(10, 10)
		g.core.Color = ColorSequence.new(Color3.fromRGB(255, 236, 190), Color3.fromRGB(255, 170, 80))
		g.glow.Color = ColorSequence.new(Color3.fromRGB(255, 170, 90))
		g.sparks.Speed, g.sparks.Lifetime, g.sparks.SpreadAngle = NumberRange.new(20, 40), NumberRange.new(0.06, 0.18), Vector2.new(20, 20)
		g.sparks.Color, g.sparks.Size = ColorSequence.new(Color3.fromRGB(255, 210, 120), Color3.fromRGB(255, 120, 40)), seq(0, 0.05, 1, 0.01)
		g.fire = shine(muzzle, TEX.Flash[2], 0.05, { Lifetime = NumberRange.new(0.045, 0.06), Color = ColorSequence.new(Color3.fromRGB(255, 160, 60), Color3.fromRGB(230, 90, 30)), Transparency = seq(0, 0.15, 1, 0.9) }) -- orange fireball behind the core
		g.side2 = flame() -- shorter and wider, so the side view is full
		g.side2.Color = ColorSequence.new(Color3.fromRGB(255, 170, 80))
	end
	local b = c.barrel
	g.wisp = emitter(muzzle, TEX.Smoke, { Color = GREY, Transparency = seq(0, 1, 0.15, 1 - b[7][1], 0.6, 1 - b[7][2], 1, 1), Size = seq(0, b[8][1], 0.5, b[8][2], 1, b[8][3]), Lifetime = NumberRange.new(0.6, 0.9), Speed = NumberRange.new(0.12, 0.25), SpreadAngle = Vector2.new(4, 4), Acceleration = V3(0, 0.5, 0), Drag = 2, Rotation = TURN, RotSpeed = NumberRange.new(-15, 15), LightInfluence = 0.6, LightEmission = 0, EmissionDirection = Enum.NormalId.Top, LockedToPart = true })
	return g
end
-- every frame after the gun was moved: where the port is (right = out of the port), how fast the player moves
function Gun:off() -- put away
	self.light.Brightness = 0
	table.clear(self.due)
	if self.side then
		self.side.Enabled, self.wisp.Rate = false, 0
	end
	if self.side2 then
		self.side2.Enabled = false
	end
end
function Gun:place(port, vel)
	if held and held ~= self then
		held:off()
	end
	self.port, self.vel, self.seen = port, vel, os.clock()
	held = self
end
local function any(list)
	return list[random(1, #list)]
end
function Gun:shot()
	local c = self.c
	self.last = os.clock()
	if c.shell[2] then
		self.due[#self.due + 1] = self.last + c.shell[2]
	end
	if c.puff > 0 then
		self.puff:Emit(c.puff)
	end
	self.bright = roll(c.light[2])
	self.light.Brightness = self.bright
	if c.quiet then
		return
	end
	self.core.Texture = any(TEX.Flash)
	if c.pistol then
		self.core:Emit(1)
		self.glow:Emit(1)
		return
	end
	local s = roll(c.flash)
	self.core.Size = seq(0, s, 1, s * c.grow)
	self.core:Emit(1)
	if random() < c.second then
		self.core.Texture = any(TEX.Flash)
		self.core.Size = NumberSequence.new(s * (0.55 + random() * (self.fire and 0.25 or 0.3)))
		self.core:Emit(1)
	end
	if self.fire then
		local f = s * (1.35 + random() * 0.3)
		self.fire.Texture = any(TEX.Flash)
		self.fire.Size = seq(0, f * 0.8, 1, f * 1.2)
		self.fire:Emit(1)
	end
	local w = roll(c.glow)
	self.glow.Size = seq(0, w, 1, w * 1.3)
	self.glow:Emit(1)
	self.sparks:Emit(random(c.sparks[1], c.sparks[2]))
	w = roll(c.beam[1])
	self.side.Texture, self.side.Width0, self.side.Width1 = any(TEX.Side), w, w * roll(c.beam[2])
	self.tip.Position = self.muzzle.Position + self.dir * roll(c.beam[3])
	self.side.Enabled = random() < c.beam[4]
	if self.side2 then
		self.side2.Texture, self.side2.Width0, self.side2.Width1, self.side2.Enabled = any(TEX.Side), w * 1.35, w * 0.9, true
	end
	self.heat = min(self.heat + c.heat, 14)
	if self.last < (self.smoking or 0) then -- the next shot blows the old smoke away
		self.wisp.Acceleration = camera.CFrame.LookVector * 30 + V3(0, 3, 0)
		self.blow, self.smoking = self.last + 0.16, 0
	end
end
local function stepGun(g, dt)
	local c, since = g.c, now - g.last
	if c.pistol then
		g.light.Brightness = math.max(0, g.light.Brightness - dt * 40)
		return
	end
	local long = g.side2 and 1 / 25 or 1 / 40
	if since >= long and g.light.Brightness > 0 then
		g.side.Enabled = false
		g.light.Brightness = g.side2 and since < 1 / 15 and 2 or 0
	end
	if g.side2 and since >= 1 / 40 then
		g.side2.Enabled = false
	end
	if g.blow and now >= g.blow then
		g.wisp:Clear()
		g.wisp.Acceleration = V3(0, 0.5, 0)
		g.blow = nil
	end
	local b = c.barrel
	local dur = b[2] + g.heat * b[3]
	local on = g.heat >= b[6] and not g.blow and since >= b[1] and since < b[1] + dur
	g.wisp.Rate = on and (b[4] + g.heat * b[5]) * math.sin((since - b[1]) / dur * math.pi) or 0
	if on then
		g.smoking = now + 0.9
	elseif since >= b[1] + dur then
		g.heat = 0
	end
end

-- ===== shells: thrown out of the port, bounce twice, lie on the floor for a few seconds, then make room =====
local SHELL_MAX, SHELL_STAY, SHELL_PULL = 14, 6, 80 -- how many exist, seconds on the floor, gravity (slower than Roblox: they fly right in front of the eye)
local shells, pool = {}, {}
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
	if #shells >= SHELL_MAX then
		drop(table.remove(shells, 1))
	end
	local kind = c[1]
	local s = pool[kind] and table.remove(pool[kind])
	if not s then
		local part, r = makeShell(kind, c[7])
		s = { kind = kind, part = part, r = r }
	end
	s.pos = port.Position
	s.vel = self.vel + port.RightVector * between(c[3]) + port.UpVector * between(c[4]) + port.LookVector * between(c[5])
	s.rot = port.Rotation * CFrame.Angles(0, math.pi, 0) -- base to the back, like it sat in the chamber
	s.axis = (port.UpVector * (0.7 + random()) + port.RightVector * (random() - 0.5) + port.LookVector * (random() - 0.5)).Unit
	s.spin = c[6] * (0.75 + random() * 0.5)
	s.hits, s.rest, s.born = 0, nil, now
	-- where is the floor, is there a wall next to the port? two rays, then the flight is only arithmetic
	rays.FilterDescendantsInstances = { camera, player.Character }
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
			if now - s.rest > SHELL_STAY or #shells > SHELL_MAX then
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
	stone = { chips = { "ChipStone", { 2, 4 }, { 0.08, 0.16 }, { 6, 13 }, 0.6 }, dust = { 3, 0.55, 0.44, PALE, 0.55 }, spark = { 0, 2 }, hole = { "HoleStone", { 0.26, 0.36 }, 0.45 } },
	dirt = { chips = { "ChipStone", { 3, 5 }, { 0.07, 0.14 }, { 5, 10 }, 0.95 }, dust = { 3, 0.62, 0.52, SOIL, 0.5 } },
	glass = { chips = { "ChipGlass", { 3, 5 }, { 0.10, 0.20 }, { 5, 11 }, 0 }, dust = { 1, 0.35, 0.28, Color3.new(1, 1, 1), 0.8 }, hole = { "HoleGlass", { 0.45, 0.65 }, 1 } },
	soft = { dust = { 2, 0.36, 0.30, PALE, 0.35 }, hole = { "HoleStone", { 0.20, 0.28 }, 0.45 } },
}
-- eight bursts take turns, so a hit never moves or recolours the one before it. Their emitters are made the first time they are needed
local BURST = {
	dust = { "Smoke", { Speed = NumberRange.new(0.6, 1.6), Lifetime = NumberRange.new(0.35, 0.65), SpreadAngle = Vector2.new(25, 25), LightEmission = 0, LightInfluence = 1, EmissionDirection = Enum.NormalId.Front, Rotation = TURN, RotSpeed = NumberRange.new(-30, 30) } },
	spark = { "Spark", { Speed = NumberRange.new(8, 20), Lifetime = NumberRange.new(0.06, 0.16), SpreadAngle = Vector2.new(45, 45), Drag = 3, Acceleration = V3(0, -50, 0), LightEmission = 1, LightInfluence = 0, EmissionDirection = Enum.NormalId.Front, Orientation = Enum.ParticleOrientation.VelocityParallel, Color = ColorSequence.new(Color3.fromRGB(255, 232, 180), Color3.fromRGB(255, 130, 50)), Size = seq(0, 0.075, 1, 0.015), Squash = NumberSequence.new(1.6) } },
}
local CHIP = { SpreadAngle = Vector2.new(48, 48), Lifetime = NumberRange.new(0.25, 0.50), Drag = 1.5, Acceleration = V3(0, -62, 0), RotSpeed = NumberRange.new(-420, 420), Rotation = TURN, LightEmission = 0, LightInfluence = 1, EmissionDirection = Enum.NormalId.Front, Transparency = seq(0, 0, 0.8, 0, 1, 1), FlipbookLayout = Enum.ParticleFlipbookLayout.Grid2x2, FlipbookMode = Enum.ParticleFlipbookMode.Loop, FlipbookStartRandom = true, FlipbookFramerate = NumberRange.new(0) }
local host = Instance.new("Part")
host.Name, host.Size, host.Transparency, host.Anchored = "GunHits", V3(0.1, 0.1, 0.1), 1, true
host.CanCollide, host.CanQuery, host.CanTouch, host.CastShadow = false, false, false, false
local bursts, burstAt = {}, 0
local function part(b, name) -- one emitter of a burst
	if not b[name] then
		local d = BURST[name] or { name, CHIP }
		b[name] = emitter(b.at, TEX[d[1]], d[2])
	end
	return b[name]
end

local HOLES, holes, holeAt = 40, {}, 0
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
-- hit = RaycastResult, small = one of many pellets (the mark and a little dust)
function GunFx.hit(hit, small)
	local inst, n, pos = hit.Instance, hit.Normal, hit.Position
	local ground = inst:IsA("Terrain")
	if not ground and inst.Transparency > 0.95 then
		return -- an invisible border
	end
	local kind = KIND[hit.Material.Name] or "soft" -- plastic, cloth, carpet, rubber
	local h, tint = HIT[kind], wallColour(hit)
	local up = math.abs(n.Y) > 0.95 and Vector3.xAxis or UP -- floors and ceilings need another "up"
	if host.Parent ~= camera then
		host.Parent = camera
	end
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
	if not q or not ground and (inst.Size.Magnitude < 0.6 or inst.Transparency > 0.6 and kind ~= "glass") then
		return
	end
	holeAt = holeAt % HOLES + 1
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
	if kind == "wood" and inst:IsA("BasePart") then -- torn along the plank: the longest side of the part that lies in this face
		local box, cf, best = inst.Size, inst.CFrame, 0
		for _, a in ipairs({ { box.X, cf.RightVector }, { box.Y, cf.UpVector }, { box.Z, cf.LookVector } }) do
			if a[1] > best and math.abs(a[2]:Dot(n)) < 0.7 then
				best, up = a[1], a[2]
			end
		end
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
local Room = { wet = 0, size = 0, tail = 1, seen = {}, at = 0, next = 0, look = { UP } }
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
local function lookAround()
	if now < Room.next then
		return
	end
	Room.next = now + 0.05
	Room.at = Room.at % #Room.look + 1
	rays.FilterDescendantsInstances = { camera, player.Character }
	local hit = workspace:Raycast(camera.CFrame.Position, Room.look[Room.at] * 70, rays)
	Room.seen[Room.at] = hit and hit.Instance.Transparency < 0.9 and hit.Distance or nil -- invisible borders of the map do not echo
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
local voices = {} -- sound -> eight copies that take turns, so nothing piles up in full auto
function GunFx.bang(sound, pitch) -- plays a shot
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
	s.PlaybackSpeed, s.Volume, s.TimePosition = pitch, sound.Volume, 0
	s:Play()
	if Room.wet > 0.25 then -- the recorded outdoor echo does not belong in a room
		v.fade[v.n] = TweenService:Create(s, TweenInfo.new(0.6, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { Volume = sound.Volume * (1 - 0.85 * Room.wet) })
		v.fade[v.n]:Play()
	end
end
function GunFx.echo(volume) -- how loud the echo sample of a gun is here
	return volume * Room.tail
end

-- ===== every frame, after the guns were moved =====
local function step(dt)
	now = os.clock()
	dt = min(dt, 0.1)
	local g = held
	if g then
		stepGun(g, dt)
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
	stepShells(dt)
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
RunService:BindToRenderStep("GunFx", Enum.RenderPriority.Camera.Value + 3, step)

task.spawn(function() -- load the pictures before the first shot
	local list = {}
	for _, t in pairs(TEX) do
		for _, id in ipairs(type(t) == "table" and t or { t }) do
			if id ~= NONE then
				list[#list + 1] = id
			end
		end
	end
	pcall(function()
		ContentProvider:PreloadAsync(list)
	end)
end)

return GunFx
