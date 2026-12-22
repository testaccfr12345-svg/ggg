-- the rain hangs on the camera: thin sheets, a few near drops, splashes on the floor. Never under a roof, there it falls in the opening
local Kit = require(script.Parent:WaitForChild("LookKit"))
local Data = Kit.Data
local Rain = {}

local GREY = ColorSequence.new(Color3.fromRGB(150, 165, 190))
local RAIN = { [0] = 0.2, 0.35, 0.65, 1 } -- share of the rates per level
local LIT = { [0] = 2, 2, 4, 4 }
local RINGS_NEAR = { [0] = 2, 2, 3, 3 } -- puddles with rings
-- distance, width, picture length, speed, see-through. The art text has .80 .84 .88: drawn over the grey map that was
-- two to three times as much rain as in the approved pictures, so they are thinner here. This is the place to change it
local SHEETS = {
	[0] = { { 16, 12, 21, 3.3, 0.90 } },
	{ { 16, 12, 21, 3.3, 0.90 } },
	{ { 12, 9, 16, 4.4, 0.91 }, { 28, 21, 37, 1.9, 0.93 } },
	{ { 12, 9, 16, 4.4, 0.91 }, { 22, 16.5, 29, 2.4, 0.93 }, { 36, 27, 48, 1.5, 0.94 } },
}
local SLANT = math.tan(math.rad(4)) -- toward -x
local DROP = CFrame.Angles(0, 0, math.rad(-4))
local LITLAMPS = { S1 = 1, S2 = 1, A1 = 1, A2 = 1, K1 = 1, B1 = 1, Y1 = 1, HL = 1, HR = 1 }

local want, now, speed = 1, 1, 0 -- how hard it rains
local inside, told = 0, -1
local sheets, sheetLevel = {}, nil
local drops, splashes, rings, drips, curtains, lit, water = {}, {}, {}, {}, {}, {}, {}
local hit, turn, slowAt = nil, 0, 0
local last = CFrame.new(0, 1e5, 0)

local function emitter(parent, picture, props)
	local texture = Kit.picture(picture)
	props.Texture = texture or ""
	props.Rate = 0
	return Kit.make("ParticleEmitter", props, texture and parent or nil)
end

local function rate(p, r)
	r = math.floor(r * 2 + 0.5) / 2
	if r ~= p.rate then
		p.rate = r
		p.e.Rate = r
	end
end

----------------------------------------------------------------- start: everything is made once
local function makeSheets()
	for _, s in sheets do
		s.beam:Destroy()
		s.a0:Destroy()
		s.a1:Destroy()
	end
	table.clear(sheets)
	sheetLevel = Kit.level
	for r, row in SHEETS[Kit.level] do
		for n = -1, 1 do
			local s = Kit.beam("RainSheet", row[5], "soft", {
				Color = GREY,
				FaceCamera = true,
				LightEmission = 0.4,
				LightInfluence = 0,
				TextureMode = Enum.TextureMode.Wrap,
				TextureLength = row[3],
				TextureSpeed = row[4] * Kit.FALL,
				Width0 = row[2],
				Width1 = row[2],
				Segments = 7, -- soft ends need them
			})
			pcall(function()
				s.beam:SetTextureOffset((r * 0.37 + n * 0.29) % 1)
			end)
			s.far, s.sin, s.cos, s.on = row[1], math.sin(math.rad(40 * n)), math.cos(math.rad(40 * n)), 0
			table.insert(sheets, s)
		end
	end
	last = CFrame.new(0, 1e5, 0)
end

local function splashEmitter(part)
	return emitter(part, "Splash", {
		Size = NumberSequence.new(0.5, 0.8), -- the crown grows
		Lifetime = NumberRange.new(0.28),
		Speed = NumberRange.new(0.01),
		FlipbookLayout = Enum.ParticleFlipbookLayout.Grid4x4,
		FlipbookMode = Enum.ParticleFlipbookMode.OneShot,
		Orientation = Enum.ParticleOrientation.FacingCameraWorldUp,
		EmissionDirection = Enum.NormalId.Top,
		SpreadAngle = Vector2.new(0, 0),
		Transparency = NumberSequence.new(0.15),
		ZOffset = 0.2,
		LightInfluence = 1,
		LightEmission = 0.1,
	})
end

local function ringEmitter(part, from, to)
	return emitter(part, "Ring", {
		Size = NumberSequence.new(from, to),
		Lifetime = NumberRange.new(0.55, 0.7),
		Speed = NumberRange.new(0.02),
		Orientation = Enum.ParticleOrientation.VelocityPerpendicular,
		EmissionDirection = Enum.NormalId.Top,
		SpreadAngle = Vector2.new(0, 0),
		Transparency = NumberSequence.new(0.55, 1),
		LightInfluence = 1,
		LightEmission = 0.1,
	})
end

function Rain.start()
	inside, told, slowAt = 0, -1, 0
	makeSheets()
	for i = 0, 3 do
		local part = Kit.plate("Drops", 13, 0.2, 13)
		table.insert(drops, {
			part = part,
			i = i % 2 - 0.5,
			k = i // 2 - 0.5,
			rate = 0,
			wx = 0,
			wz = 0,
			e = emitter(part, "Drop", {
				Size = NumberSequence.new(0.5),
				Squash = NumberSequence.new(2),
				Lifetime = NumberRange.new(0.24, 0.28),
				Speed = NumberRange.new(70),
				SpreadAngle = Vector2.new(0, 0),
				EmissionDirection = Enum.NormalId.Bottom,
				Orientation = Enum.ParticleOrientation.VelocityParallel,
				Transparency = NumberSequence.new(0.45),
				LightInfluence = 0.6,
				LightEmission = 0.15,
			}),
		})
	end
	for i = 0, 3 do
		local part = Kit.plate("Splashes", 9, 0.05, 9)
		table.insert(splashes, { part = part, i = i % 2 - 0.5, k = i // 2 - 0.5, rate = 0, wx = 0, wz = 0, e = splashEmitter(part) })
	end
	for _ = 1, 3 do
		local part = Kit.plate("Rings", 4, 0.05, 4)
		table.insert(rings, { part = part, rate = 0, e = ringEmitter(part, 0.2, 1.7), at = nil })
	end
	local part = Kit.plate("StepSplash", 0.4, 0.05, 0.4)
	hit = { part = part, splash = splashEmitter(part), ring = ringEmitter(part, 0.3, 2.2) }

	for _, d in Data.drips do -- edges that drip, in pieces 5 wide
		local edge = { x0 = d[2], x1 = d[3], z0 = d[6], z1 = d[7], y = (d[4] + d[5]) / 2, beams = {}, on = 0, near = false }
		local long = math.max(d[3] - d[2], d[7] - d[6])
		local n = math.max(1, math.floor(long / 5 + 0.5))
		for i = 1, n do
			local f = (i - 0.5) / n
			local x, z = d[2] + (d[3] - d[2]) * f, d[6] + (d[7] - d[6]) * f
			local b = Kit.beam("Drip", 0.62, "flat", {
				FaceCamera = false, -- they hang along the edge. Turned to the camera they stood across the alley when you look along it
				LightInfluence = 0.7,
				LightEmission = 0.1,
				TextureMode = Enum.TextureMode.Wrap,
				TextureLength = 30, -- art says 12: the drops looked like fat teeth, now they are thin streaks. Same speed in studs
				TextureSpeed = 0.96 * Kit.FALL,
				Width0 = math.min(5, long / n),
				Width1 = math.min(5, long / n),
				Segments = 1,
			})
			pcall(function()
				b.beam:SetTextureOffset(i * 0.37 % 1)
			end)
			Kit.lay(b, Vector3.new(x, d[4], z), Vector3.new(x, d[5], z), d[3] - d[2] > d[7] - d[6] and Vector3.xAxis or Vector3.zAxis)
			table.insert(edge.beams, b)
		end
		table.insert(drips, edge)
	end

	for _, c in Data.curtains do -- the rain you see from inside, in the opening
		local flat = c[7] - c[6] < c[3] - c[2]
		local long = math.max(c[3] - c[2], c[7] - c[6])
		local n = math.ceil(long / 9)
		local list = { name = c[1], beams = {}, on = 0 }
		for i = 1, n do
			local f = (i - 0.5) / n
			local x, z = c[2] + (c[3] - c[2]) * f, c[6] + (c[7] - c[6]) * f
			local b = Kit.beam("RainSheet", 0.72, "flat", {
				Color = GREY,
				FaceCamera = false,
				LightEmission = 0.4,
				LightInfluence = 0,
				TextureMode = Enum.TextureMode.Wrap,
				TextureLength = 16,
				TextureSpeed = 4.4 * Kit.FALL,
				Width0 = long / n,
				Width1 = long / n,
				Segments = 1,
			})
			pcall(function()
				b.beam:SetTextureOffset(i * 0.43 % 1)
			end)
			Kit.lay(b, Vector3.new(x, c[5], z), Vector3.new(x, c[4], z), flat and Vector3.xAxis or Vector3.zAxis)
			table.insert(list.beams, b)
		end
		table.insert(curtains, list)
	end

	-- water that runs: gutters flat on the floor, pipe ends, the shop pane
	local function run(picture, clear, p0, p1, side, wide, long, fast, emission, reach)
		local b = Kit.beam(picture, clear, "flat", {
			FaceCamera = side == nil,
			LightEmission = emission,
			LightInfluence = 0.7,
			TextureMode = Enum.TextureMode.Wrap,
			TextureLength = long,
			TextureSpeed = fast * Kit.FALL,
			Width0 = wide,
			Width1 = wide,
			ZOffset = 0.1,
			Segments = 1,
		})
		if side then
			Kit.lay(b, p0, p1, side)
		else
			Kit.ends(b, p0, p1)
		end
		b.p0, b.p1, b.reach, b.on = p0, p1, reach, 0
		table.insert(water, b)
		return b
	end
	for _, r in Data.runoff do -- a little higher than written: puddles lie over the written height and would cover it
		local along = r[3] - r[2] > r[6] - r[5]
		run("Flow", 0.9, Vector3.new(r[2], r[4] + 0.03, r[5]), Vector3.new(r[3], r[4] + 0.03, r[6]), along and Vector3.zAxis or Vector3.xAxis, r[7], 6, 0.25, 0.2, 55)
	end
	for _, s in Data.streams do
		local foot = Vector3.new(s[2], s[4], s[5])
		local b = run("Stream", 0.35, Vector3.new(s[2], s[3], s[5]), foot, nil, s[6], 8, 1.6, 0.15, 70)
		b.foot = Kit.plate("PipeSplash", 0.6, 0.05, 0.6)
		b.foot.CFrame = CFrame.new(foot + Vector3.new(0, 0.2, 0))
		b.splash = { e = splashEmitter(b.foot), rate = 0 }
	end
	run("Stream", 0.7, Vector3.new(40, 9.2, -59.85), Vector3.new(40, 1.8, -59.85), Vector3.xAxis, 17.6, 9, 0.05, 0.1, 60)
	run("Stream", 0.85, Vector3.new(40, 9.2, -59.83), Vector3.new(40, 1.8, -59.83), Vector3.xAxis, 17.6, 9, 0.13, 0.1, 60)
end

-- bright rain in the light of a lamp
function Rain.lamp(lamp)
	if not LITLAMPS[lamp.id] or lit[lamp.id] then
		return
	end
	local x, y, z, wide = lamp.x, lamp.y - 0.4, lamp.z, lamp.kind == "cobra" and 16 or 8.6
	local top = 2
	if lamp.kind == "head" then -- upright, a little in front of the car
		x, y, z, wide, top = x - 9, 5.2, z, 6, 6
	end
	local foot = Kit.ground(x, z) or 0
	local b = Kit.beam("RainLit", 0.66, "flat", {
		Color = ColorSequence.new(lamp.color),
		FaceCamera = true,
		LightEmission = 1,
		LightInfluence = 0,
		TextureMode = Enum.TextureMode.Wrap,
		TextureLength = 16,
		TextureSpeed = 4.4 * Kit.FALL,
		Width0 = wide * 0.62, -- the same width all the way: a beam that widens bends its picture into zigzags
		Width1 = wide * 0.62,
		Segments = 6,
	})
	Kit.ends(b, Vector3.new(x, y, z), Vector3.new(x - (y - foot) * SLANT, foot, z))
	b.lamp, b.on, b.near, b.d, b.x, b.z = lamp, 0, false, 0, x, z
	lit[lamp.id] = b
end

----------------------------------------------------------------- for others
-- v 0 to 1, over so many seconds
function Rain.set(v, seconds)
	want = math.clamp(v, 0, 1)
	speed = seconds and seconds > 0 and math.abs(want - now) / seconds or 1e3
end

function Rain.ground(p)
	local y, piece = Kit.ground(p.X, p.Z)
	if not piece or piece.dry then
		return "dry"
	end
	for _, q in Data.puddles do
		local dx, dz = (p.X - q[2]) / q[4], (p.Z - q[3]) / q[5]
		if dx * dx + dz * dz < 1 and math.abs(y - q[6]) < 0.3 then
			return "puddle"
		end
	end
	return "wet"
end

-- a foot in a puddle
function Rain.splash(p)
	if hit then
		hit.part.CFrame = CFrame.new(p.X, p.Y + 0.05, p.Z)
		hit.splash:Emit(3)
		hit.ring:Emit(1)
	end
end

----------------------------------------------------------------- the frame
local function segment(edge, eye) -- square of the distance to an edge
	local x = eye.X - math.clamp(eye.X, edge.x0, edge.x1)
	local z = eye.Z - math.clamp(eye.Z, edge.z0, edge.z1)
	local y = eye.Y - edge.y
	return x * x + z * z + y * y * 0.25
end

-- marks the n nearest of a list, list[..].d is the distance
local function nearest(list, n, most)
	for _, o in list do
		o.near = false
	end
	for _ = 1, n do
		local best, d
		for _, o in list do
			if not o.near and o.d < most and (not d or o.d < d) then
				best, d = o, o.d
			end
		end
		if not best then
			return
		end
		best.near = true
	end
end

local puddles = {}
for _, q in Data.puddles do
	table.insert(puddles, { x = q[2], z = q[3], y = q[6], w = q[4], h = q[5], d = 0, near = false, by = nil })
end

local function slow()
	local eye, level = Kit.eye, Kit.level
	for _, e in drips do
		e.d = segment(e, eye)
	end
	nearest(drips, 3, 60 * 60)
	for _, b in lit do
		local dx, dz = b.x - eye.X, b.z - eye.Z
		b.d = b.lamp.power > 0.02 and dx * dx + dz * dz or 1e9
	end
	nearest(lit, LIT[level], 100 * 100)
	for _, p in puddles do
		local dx, dz = p.x - eye.X, p.z - eye.Z
		p.d = dx * dx + dz * dz
	end
	nearest(puddles, RINGS_NEAR[level], 45 * 45)
	for _, r in rings do -- one that lost its puddle takes a new one
		if r.at and not r.at.near then
			r.at.by = nil
			r.at = nil
		end
	end
	for _, p in puddles do
		if p.near and not p.by then
			for _, r in rings do
				if not r.at then
					r.at, p.by = p, r
					r.part.Size = Vector3.new(p.w * 1.3, 0.05, p.h * 1.3)
					r.part.CFrame = CFrame.new(p.x, p.y + 0.1, p.z) -- over the top of the puddle
					break
				end
			end
		end
	end
	for _, b in water do
		local p0, p1 = b.p0, b.p1
		local dx = eye.X - math.clamp(eye.X, math.min(p0.X, p1.X), math.max(p0.X, p1.X))
		local dz = eye.Z - math.clamp(eye.Z, math.min(p0.Z, p1.Z), math.max(p0.Z, p1.Z))
		b.on = dx * dx + dz * dz < b.reach * b.reach and 1 or 0
	end
end

local function placeSheets(dt, open)
	if sheetLevel ~= Kit.level then
		makeSheets()
	end
	if open <= 0 then
		for _, s in sheets do
			Kit.alpha(s, 0)
		end
		return
	end
	local eye, f, r = Kit.eye, Kit.front, Kit.side
	local cam = Kit.cframe
	local moved = (cam.Position - last.Position).Magnitude > 0.02 or cam.RightVector:Dot(last.RightVector) < 0.99999
	if moved then
		last = cam
	end
	for _, s in sheets do
		local dx, dz = f.X * s.cos + r.X * s.sin, f.Z * s.cos + r.Z * s.sin
		local x, z = eye.X + dx * s.far, eye.Z + dz * s.far
		if moved or s.dry == nil then
			s.dry = Kit.cover(x, eye.Y, z) ~= nil
			local top, foot = 2.6 * s.far, 1.2 * s.far
			s.a0.Position = Vector3.new(x + top * SLANT, eye.Y + top, z)
			s.a1.Position = Vector3.new(x - foot * SLANT, eye.Y - foot, z)
		end
		s.on = Kit.toward(s.on, s.dry and 0 or 1, dt / 0.25)
		Kit.alpha(s, s.on * open)
	end
end

local function placeDrops(share)
	local eye, f = Kit.eye, Kit.front
	local cx, cz = eye.X + f.X * 8, eye.Z + f.Z * 8
	for _, p in drops do
		local r = 0
		if share > 0 then
			local x, z = cx + p.i * 13, cz + p.k * 13
			local x0, x1, z0, z1 = Kit.outside(x - 6.5, x + 6.5, z - 6.5, z + 6.5, eye.Y)
			if x0 and x1 - x0 > 0.5 and z1 - z0 > 0.5 then
				local wx, wz = math.floor((x1 - x0) * 2) / 2, math.floor((z1 - z0) * 2) / 2 -- never bigger, or it drips under the edge of a roof
				if wx ~= p.wx or wz ~= p.wz then
					p.wx, p.wz = wx, wz
					p.part.Size = Vector3.new(wx, 0.2, wz)
				end
				p.part.CFrame = CFrame.new((x0 + x1) / 2 + 13 * SLANT, eye.Y + 13, (z0 + z1) / 2) * DROP
				r = 35 * share * wx * wz / 169
			end
		end
		rate(p, r)
	end
end

local function placeSplash(p, share) -- one plate per frame
	local eye, f = Kit.eye, Kit.front
	local r = 0
	if share > 0 then
		local x, z = eye.X + f.X * 5 + p.i * 9, eye.Z + f.Z * 5 + p.k * 9
		local y, g = Kit.ground(x, z)
		if g and not g.ramp and not g.dry and eye.Y > y then
			local x0, x1, z0, z1 = Kit.outside(math.max(x - 4.5, g.x0), math.min(x + 4.5, g.x1), math.max(z - 4.5, g.z0), math.min(z + 4.5, g.z1), y + 0.5)
			if x0 and x1 - x0 > 0.5 and z1 - z0 > 0.5 then
				local wx, wz = math.floor((x1 - x0) * 2) / 2, math.floor((z1 - z0) * 2) / 2
				if wx ~= p.wx or wz ~= p.wz then
					p.wx, p.wz = wx, wz
					p.part.Size = Vector3.new(wx, 0.05, wz)
				end
				p.part.CFrame = CFrame.new((x0 + x1) / 2, y + 0.2, (z0 + z1) / 2) -- the picture has its foot under its middle
				r = 17.5 * share * wx * wz / 81
			end
		end
	end
	rate(p, r)
end

function Rain.step(dt)
	now = Kit.toward(now, want, speed * dt)
	local eye = Kit.eye
	local roof = Kit.cover(eye.X, eye.Y, eye.Z)
	inside = Kit.toward(inside, roof and 1 or 0, dt / 0.35)
	local open = now * (1 - inside)
	local share = RAIN[Kit.level]
	local cover = math.floor(inside * 10 + 0.5) / 10
	if cover ~= told then -- for whoever wants to know (sound)
		told = cover
		local player = game:GetService("Players").LocalPlayer
		if player then
			player:SetAttribute("RainCover", cover)
		end
	end
	if Kit.t >= slowAt then
		slowAt = Kit.t + 0.25
		slow()
	end
	placeSheets(dt, open)
	placeDrops(open * share)
	turn = turn % 4 + 1
	placeSplash(splashes[turn], now * share * (roof and 0.4 or 1))
	for _, r in rings do
		rate(r, r.at and 9 * now * share or 0)
	end
	for _, c in curtains do
		c.on = Kit.toward(c.on, roof and roof.name == c.name and 1 or 0, dt / 0.35)
		for _, b in c.beams do
			Kit.alpha(b, c.on * now)
		end
	end
	for _, e in drips do
		e.on = Kit.toward(e.on, e.near and 1 or 0, dt / 0.4)
		for _, b in e.beams do
			Kit.alpha(b, e.on * math.min(1, now * 2))
		end
	end
	for _, b in lit do
		b.on = Kit.toward(b.on, b.near and 1 or 0, dt / 0.4)
		Kit.alpha(b, b.on * now * b.lamp.power)
	end
	for _, b in water do
		Kit.alpha(b, b.on * math.min(1, now * 2))
		if b.splash then
			rate(b.splash, b.on * 8 * now * share)
		end
	end
end

function Rain.stop()
	for _, list in { sheets, drops, splashes, rings, drips, curtains, lit, water } do
		table.clear(list)
	end
	for _, p in puddles do
		p.by, p.near = nil, false
	end
	hit = nil
	local player = game:GetService("Players").LocalPlayer
	if player then
		player:SetAttribute("RainCover", nil)
	end
end

return Rain
