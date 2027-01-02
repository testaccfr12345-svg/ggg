-- light rain (the user wants it slight: no puddles, no water hitting the ground). It hangs on the camera: thin sheets, a few near drops. Never under a roof, there it falls in the opening
-- How hard it rains: the map's list says how it begins (rain, times.<hour>.rain), the director's word rain x (Rain.set) wins from then on
local Kit = require(script.Parent:WaitForChild("LookKit"))
local Rain = {}

local GREY = ColorSequence.new(Color3.fromRGB(150, 165, 190))
local RAIN = { [0] = 0.2, 0.35, 0.65, 1 } -- share of the rates per level
local LIT = { [0] = 2, 2, 4, 4 }
local SLIGHT = 0.5 -- how hard it rains at most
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
local LITLAMPS = { cobra = 16, barn = 8.6, head = 6, hang = 8.6 } -- kinds in whose light one sees it fall, how wide

local want, now, speed = 0, 0, 0 -- how hard it rains
local asked = false -- the mission has said how hard it rains
local inside, told = 0, -1
local sheets, sheetLevel = {}, nil
local drops, curtains, lit, water = {}, {}, {}, {}
local slowAt = 0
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
	for _, c in Kit.Data.curtains do -- the rain you see from inside, in the opening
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

	-- water that runs down a window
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
	for _, p in Kit.Data.panes do -- { x0, x1, y0, y1, z }: two layers at different speed
		local x, wide = (p[1] + p[2]) / 2, p[2] - p[1]
		run("Stream", 0.7, Vector3.new(x, p[4], p[5]), Vector3.new(x, p[3], p[5]), Vector3.xAxis, wide, 9, 0.05, 0.1, 60)
		run("Stream", 0.85, Vector3.new(x, p[4], p[5] + 0.02), Vector3.new(x, p[3], p[5] + 0.02), Vector3.xAxis, wide, 9, 0.13, 0.1, 60)
	end
end

-- bright rain in the light of a lamp. Only outside
function Rain.lamp(lamp)
	local wide = LITLAMPS[lamp.kind]
	if not wide or lit[lamp.id] or Kit.cover(lamp.x, lamp.y - 1, lamp.z) then
		return
	end
	local x, y, z = lamp.x, lamp.y - 0.4, lamp.z
	if lamp.kind == "head" then -- upright, a little in front of the car
		x, y, z = x + lamp.dir.X * 9, y + 3.6, z + lamp.dir.Z * 9
	end
	local foot, piece = Kit.floor(x, y, z)
	if piece and piece.dry or y - foot < 3 then
		return
	end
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
	asked = true
	want = math.clamp(tonumber(v) or 0, 0, 1) * SLIGHT
	speed = seconds and seconds > 0 and math.abs(want - now) / seconds or 1e3
end

function Rain.base(v) -- what the list of the map says, as long as the mission has said nothing
	if not asked then
		want = math.clamp(v, 0, 1) * SLIGHT
		now = want
	end
end

function Rain.forget() -- another map
	asked = false
	want, now = 0, 0
end

function Rain.ground(p)
	local _, piece = Kit.ground(p.X, p.Z, p.Y)
	if not piece or piece.dry then
		return "dry"
	end
	return "wet"
end

----------------------------------------------------------------- the frame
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

local function slow()
	local eye, level = Kit.eye, Kit.level
	for _, b in lit do
		local dx, dz = b.x - eye.X, b.z - eye.Z
		b.d = b.lamp.power > 0.02 and dx * dx + dz * dz or 1e9
	end
	nearest(lit, LIT[level], 100 * 100)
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
	for _, c in curtains do
		c.on = Kit.toward(c.on, roof and roof.name == c.name and 1 or 0, dt / 0.35)
		for _, b in c.beams do
			Kit.alpha(b, c.on * now)
		end
	end
	for _, b in lit do
		b.on = Kit.toward(b.on, b.near and 1 or 0, dt / 0.4)
		Kit.alpha(b, b.on * now * b.lamp.power)
	end
	for _, b in water do
		Kit.alpha(b, b.on * math.min(1, now * 2))
	end
end

function Rain.stop()
	for _, list in { sheets, drops, curtains, lit, water } do
		table.clear(list)
	end
	local player = game:GetService("Players").LocalPlayer
	if player then
		player:SetAttribute("RainCover", nil)
	end
end

return Rain
