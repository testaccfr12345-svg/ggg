-- the air around things: light cones and glow of the lamps, steam, fire. Reads how strong a lamp is now, so flicker, power cuts and breaking work by themselves
local Kit = require(script.Parent:WaitForChild("LookKit"))
local Air = {}

-- cone: width at the lamp, at the foot, length (nil = to the floor), see-through. glow: width, height, see-through
local KINDS = {
	cobra = { cone = { 1.2, 20, nil, 0.90 }, glow = { 9, 9, 0.35 } },
	barn = { cone = { 0.8, 10.8, nil, 0.86 }, glow = { 5, 5, 0.30 } },
	tube = { cone = { 3.2, 9, 6, 0.92 }, glow = { 7, 4, 0.45 } },
	flood = { cone = { 3.6, 44, 60, 0.93 }, glow = { 14, 14, 0.25 } },
	neon = { glow = { 9, 20, 0.72 } },
	fire = { glow = { 10, 10, 0.55 } },
	head = { cone = { 1.2, 16, 34, 0.88 }, glow = { 8, 8, 0.20 } },
	bulb = { glow = { 4, 4, 0.40 } },
	hang = { cone = { 0.8, 10, nil, 0.88 }, glow = { 5, 5, 0.34 } },
	candle = { glow = { 1.6, 1.6, 0.55 } },
}
local NEAR0, NEAR1 = 6, 9 -- closer to its middle line than this a cone is off
local STEAM_FAR = 120
local FAR0, FAR1 = 125, 150 -- lamps farther than this lose cone and glow: the haze has them

local cones, glows, puffs = {}, {}, {}
local level, slowAt = nil, 0
local quiet = {} -- plain flames that the map brought along

local function beam(picture, clear, colour, w0, w1, z, segments)
	return Kit.beam(picture, clear, "flat", {
		Color = ColorSequence.new(colour),
		FaceCamera = true,
		LightEmission = 1,
		LightInfluence = 0,
		TextureMode = Enum.TextureMode.Stretch,
		TextureLength = 1,
		TextureSpeed = 0,
		Width0 = w0,
		Width1 = w1,
		ZOffset = z,
		Segments = segments,
	})
end

function Air.lamp(lamp)
	local kind = KINDS[lamp.kind]
	if not kind then
		return
	end
	local at = Vector3.new(lamp.x, lamp.y, lamp.z)
	local c = kind.cone
	if c then
		local dir = -Vector3.yAxis
		if lamp.kind == "flood" or lamp.kind == "head" then
			dir = lamp.dir
		end
		local long = c[3] or math.max(2, lamp.y - Kit.floor(lamp.x, lamp.y, lamp.z))
		if c[3] and dir.Y < -0.9 then
			long = math.min(long, math.max(2, lamp.y - Kit.floor(lamp.x, lamp.y, lamp.z)))
		end
		local b = beam("Cone", c[4], lamp.color, c[1], c[2], 0, 10)
		Kit.ends(b, at, at + dir * long)
		b.lamp, b.at, b.dir, b.long = lamp, at, dir, long
		b.moves = lamp.flicker == "swing" or lamp.kind == "hang"
		table.insert(cones, b)
	end
	local g = kind.glow
	local b = beam("Glow", g[3], lamp.color, g[1], g[1], 1, 1)
	b.lamp, b.half, b.at, b.up = lamp, g[2] / 2, lamp.glow or at, nil
	b.round = g[1] == g[2]
	b.moves = lamp.flicker == "swing" or lamp.kind == "head" or lamp.kind == "hang"
	table.insert(glows, b)
end

----------------------------------------------------------------- steam and fire
local function puff(name, at, dir, picture, r, props)
	local texture = Kit.picture(picture)
	local side = math.abs(dir.X) < 0.9 and Vector3.xAxis or Vector3.zAxis
	local right = dir:Cross(side).Unit
	local a = Kit.attach(CFrame.fromMatrix(at, right, dir)) -- an emitter blows along the upper side of its attachment
	a.Name = name
	props.Texture = texture or ""
	props.Rate = 0
	props.Enabled = false
	props.EmissionDirection = Enum.NormalId.Top
	local e = Kit.make("ParticleEmitter", props, texture and a or nil)
	table.insert(puffs, { e = e, at = at, base = r, rate = 0, on = false, lamp = nil })
	return puffs[#puffs]
end

local function steam(s)
	local strength = s[11]
	puff(s[1], Vector3.new(s[2], s[3], s[4]), Vector3.new(s[5][1], s[5][2], s[5][3]).Unit, "Smoke", s[6], {
		Size = NumberSequence.new(s[7], s[8]),
		Lifetime = NumberRange.new(s[9] * 0.8, s[9] * 1.1),
		Speed = NumberRange.new(2, 4),
		Drag = 0.6,
		SpreadAngle = Vector2.new(9, 9),
		Rotation = NumberRange.new(0, 360),
		RotSpeed = NumberRange.new(-14, 14),
		Color = ColorSequence.new(Kit.rgb(s[10])),
		LightInfluence = 0.35,
		LightEmission = 0.25,
		Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 1),
			NumberSequenceKeypoint.new(0.25, 1 - strength),
			NumberSequenceKeypoint.new(1, 1),
		}),
	})
end

local function fire(id, FIRE) -- FIRE = just over the embers
	local up = Vector3.yAxis
	local flame = puff("flames", FIRE, up, "Flame", 14, {
		Size = NumberSequence.new(1.5, 0.2),
		Lifetime = NumberRange.new(0.45, 0.7),
		Speed = NumberRange.new(3, 5),
		Drag = 1.5, -- keeps the tips under 2.5 over the rim
		SpreadAngle = Vector2.new(8, 8),
		FlipbookLayout = Enum.ParticleFlipbookLayout.Grid2x2,
		FlipbookMode = Enum.ParticleFlipbookMode.Random,
		FlipbookStartRandom = true,
		FlipbookFramerate = NumberRange.new(9, 13),
		Orientation = Enum.ParticleOrientation.FacingCameraWorldUp,
		Color = ColorSequence.new({
			ColorSequenceKeypoint.new(0, Color3.fromRGB(255, 214, 120)),
			ColorSequenceKeypoint.new(0.45, Color3.fromRGB(255, 110, 30)),
			ColorSequenceKeypoint.new(1, Color3.fromRGB(120, 30, 10)),
		}),
		Transparency = NumberSequence.new(0.35, 1),
		LightEmission = 1,
		LightInfluence = 0,
	})
	local sparks = puff("sparks", FIRE + up * 0.3, up, "Glow", 5, {
		Size = NumberSequence.new(0.06),
		Lifetime = NumberRange.new(0.8, 1.6),
		Speed = NumberRange.new(4, 8),
		Drag = 1,
		SpreadAngle = Vector2.new(25, 25),
		Color = ColorSequence.new(Color3.fromRGB(255, 170, 80)),
		Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 0),
			NumberSequenceKeypoint.new(0.7, 0.2),
			NumberSequenceKeypoint.new(1, 1),
		}),
		LightEmission = 1,
		LightInfluence = 0,
	})
	local smoke = puff("smoke", FIRE + up * 1.4, up, "Smoke", 4, {
		Size = NumberSequence.new(1, 4),
		Lifetime = NumberRange.new(2.2, 3),
		Speed = NumberRange.new(2, 3),
		Drag = 0.3,
		SpreadAngle = Vector2.new(10, 10),
		Rotation = NumberRange.new(0, 360),
		RotSpeed = NumberRange.new(-20, 20),
		Color = ColorSequence.new(Color3.fromRGB(40, 40, 44)),
		Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 1),
			NumberSequenceKeypoint.new(0.15, 0.75),
			NumberSequenceKeypoint.new(1, 1),
		}),
		LightEmission = 0,
		LightInfluence = 0.6,
	})
	flame.id, sparks.id, smoke.id = id, id, id
end

function Air.start()
	level, slowAt = nil, 0
	for _, s in Kit.Data.steam do
		steam(s)
	end
	local burns = false
	for _, l in Kit.Data.lamps do -- every lamp of the kind fire is a barrel that burns, its light hangs 1 over the embers
		if l.kind == "fire" and l.pos then
			burns = true
			fire(l.id, l.pos - Vector3.yAxis)
		end
	end
	local barrel = burns and Kit.map and Kit.map:FindFirstChild("FireBarrel", true)
	if barrel then
		for _, i in barrel:GetDescendants() do
			if i:IsA("ParticleEmitter") and i.Enabled and Kit.picture("Flame") then
				i.Enabled = false
				table.insert(quiet, i)
			end
		end
	end
end

----------------------------------------------------------------- the frame
local function amounts() -- far steam is off, the rest by the level
	local eye = Kit.eye
	for _, p in puffs do
		local lamp = p.id and Kit.lamp[p.id]
		local on = (p.at - eye).Magnitude < STEAM_FAR and (not p.id or lamp ~= nil and lamp.live == true)
		local r = math.floor(p.base * Kit.share * 2 + 0.5) / 2
		if r ~= p.rate then
			p.rate = r
			p.e.Rate = r
		end
		if on ~= p.on then
			p.on = on
			p.e.Enabled = on
		end
	end
end

function Air.step(dt)
	if Kit.t >= slowAt or level ~= Kit.level then
		slowAt, level = Kit.t + 0.5, Kit.level
		amounts()
	end
	local eye, up = Kit.eye, Kit.up
	for _, b in cones do
		local a = b.lamp.power
		if a > 0 and b.moves and b.lamp.light.Parent then -- a lamp that swings takes its cone along
			local cf = b.lamp.at.WorldCFrame
			if (cf.Position - b.at).Magnitude > 0.02 then
				b.at, b.dir = cf.Position, b.lamp.light:IsA("SpotLight") and cf.LookVector or -cf.UpVector
				Kit.ends(b, b.at, b.at + b.dir * b.long)
			end
		end
		if a > 0 then
			local rel = eye - b.at -- distance to the middle line of the cone
			local s = math.clamp(rel:Dot(b.dir), 0, b.long)
			local d = (rel - b.dir * s).Magnitude
			a *= math.clamp((d - NEAR0) / (NEAR1 - NEAR0), 0, 1) * math.clamp((FAR1 - d) / (FAR1 - FAR0), 0, 1)
		end
		Kit.alpha(b, a)
	end
	for _, b in glows do
		local lamp = b.lamp
		local a = lamp.power
		if a > 0 then
			if b.moves and lamp.light.Parent then
				local p = lamp.light.Parent.WorldPosition
				if (p - b.at).Magnitude > 0.01 then
					b.at, b.up = p, nil
				end
			end
			local d = (eye - b.at).Magnitude
			a *= math.clamp((d - 2.5) / 2.5, 0, 1) * math.clamp((FAR1 - d) / (FAR1 - FAR0), 0, 1) -- no white card in the face
			local axis = b.round and up or Vector3.yAxis
			if a > 0 and (b.up == nil or axis:Dot(b.up) < 0.9995) then -- a round glow stays round when you look up
				b.up = axis
				Kit.ends(b, b.at + axis * b.half, b.at - axis * b.half)
			end
		end
		Kit.alpha(b, a)
	end
end

function Air.stop()
	table.clear(cones)
	table.clear(glows)
	table.clear(puffs)
	for _, i in quiet do
		i.Enabled = true
	end
	table.clear(quiet)
end

return Air
