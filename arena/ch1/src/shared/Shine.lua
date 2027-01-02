-- the long shine of lamps on wet ground: one flat glowing band per lamp, laid where the lamp's mirror picture would be
local Kit = require(script.Parent:WaitForChild("LookKit"))
local Shine = {}

local WATER = 0.06 -- so much over the ground. The top of a puddle lies at 0.035: at the same height both would flicker
local FAR0, FAR1 = 60, 95 -- fades out between these
local MOST = { [0] = 4, 4, 6, 6 } -- bands at the same time per level
local SPOTS, STEPS = 40, 40 -- where the brightest place lies, how bright it is

type Strip = { near: number, mid: number, far: number, half: number, light: number }

-- c = eye over the ground, h = lamp over the ground, D = flat distance eye to lamp, tilt = degrees the wet grain is tilted
function Shine.strip(c: number, hTop: number, hLow: number, D: number, tilt: number, lampWidth: number): Strip?
	if c < 0.5 or hLow < 0.2 or D < 4 then
		return nil
	end
	local T = math.tan(math.rad(2 * tilt))
	local function near(h: number): number
		local b = c + h + T * D
		return (b - math.sqrt(math.max(0, b * b - 4 * T * (c * D - T * c * h)))) / (2 * T)
	end
	local function far(h: number): number
		local b = c + h - T * D
		return (-b + math.sqrt(math.max(0, b * b + 4 * T * (c * D + T * c * h)))) / (2 * T)
	end
	local h = (hTop + hLow) / 2
	local mid = D * c / (c + h)
	local cosine = c / math.sqrt(c * c + mid * mid)
	return {
		near = math.max(0.3, near(hTop)),
		mid = mid,
		far = math.min(D - 0.3, far(hLow)),
		half = c * T + lampWidth / 2 * c / (c + h),
		light = 0.02 + 0.98 * (1 - cosine) ^ 5, -- water mirrors more the flatter you look at it
	}
end

----------------------------------------------------------------- the bands
local rows, byId = {}, {} -- guests stand first, in the order they came
local guests = 0
local params, turn, sortAt, filterAt = nil, 0, 0, 0

local seqs = {} -- [spot][step], made when first needed
local function sequence(spot, step)
	local list = seqs[spot]
	if not list then
		list = {}
		seqs[spot] = list
	end
	local s = list[step]
	if not s then
		s = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 1),
			NumberSequenceKeypoint.new(spot / SPOTS, 1 - step / STEPS),
			NumberSequenceKeypoint.new(1, 1),
		})
		list[step] = s
	end
	return s
end

local function band(id, top, low, width, tilt, strength, picture, colour)
	local texture = Kit.picture(picture)
	local a0, a1 = Kit.attach(), Kit.attach()
	return {
		id = id,
		top = top,
		low = low,
		width = width,
		tilt = tilt,
		strength = strength,
		a0 = a0,
		a1 = a1,
		spot = 0,
		step = 0,
		score = 0, -- how much it wants to be seen
		on = 0, -- fades when it gets a place or loses it
		open = 1, -- 0 = something stands between lamp and floor
		free = true, -- what the last ray said
		chosen = false,
		guest = false,
		order = 0,
		x = 0,
		y = 0,
		z = 0,
		mx = 0, -- middle of the band
		my = 0,
		mz = 0,
		beam = Kit.make("Beam", {
			Texture = texture or "",
			TextureMode = Enum.TextureMode.Stretch,
			TextureLength = 1,
			TextureSpeed = 0,
			LightEmission = 1,
			LightInfluence = 0,
			Brightness = picture == "GlintDiner" and 3 or 1.5, -- the sign has to stand in the wet road from the first second
			Segments = 16, -- the bright place lies between two of them, with 8 a sixth of it got lost
			ZOffset = 0.1,
			FaceCamera = false,
			Color = ColorSequence.new(colour),
			Transparency = NumberSequence.new(1),
			Attachment0 = a0,
			Attachment1 = a1,
			Enabled = false,
		}, texture and Kit.anchor or nil),
	}
end

local function drop(row)
	row.beam:Destroy()
	row.a0:Destroy()
	row.a1:Destroy()
	byId[row.id] = nil
	table.remove(rows, table.find(rows, row))
end

-- how far you get on wet floor of the same height from x, z along u
local function reach(x, z, ux, uz, y, len)
	local done = 0
	for _ = 1, 5 do
		local _, p = Kit.ground(x, z, y)
		if not p or p.dry or p.ramp or math.abs(p.y - y) > 0.1 then
			return math.max(0, done - 0.05)
		end
		local tx = ux > 1e-6 and (p.x1 - x) / ux or ux < -1e-6 and (p.x0 - x) / ux or 1e9
		local tz = uz > 1e-6 and (p.z1 - z) / uz or uz < -1e-6 and (p.z0 - z) / uz or 1e9
		local t = math.min(tx, tz) + 0.05
		done += t
		if done >= len then
			return len
		end
		x += ux * t
		z += uz * t
	end
	return math.min(len, done)
end

-- numbers of a band for the eye as it stands now. Gives back the strip, its strength and the height of the floor
local function solve(row)
	local eye = Kit.eye
	local dx, dz = row.x - eye.X, row.z - eye.Z
	local D = math.sqrt(dx * dx + dz * dz)
	if D < 4 or D > FAR1 then
		return nil, 0, 0, 0, 0
	end
	local ux, uz = dx / D, dz / D
	local g = Kit.ground(eye.X, eye.Z, eye.Y) or Kit.ground(row.x, row.z, eye.Y)
	if not g then -- nothing is known about the floor here
		return nil, 0, 0, 0, 0
	end
	local s, y, piece
	for _ = 1, 2 do -- the floor under the middle can be lower than the one you stand on
		s = Shine.strip(eye.Y - g, row.top - g, row.low - g, D, row.tilt, row.width)
		if not s then
			return nil, 0, 0, 0, 0
		end
		y, piece = Kit.ground(eye.X + ux * s.mid, eye.Z + uz * s.mid, eye.Y)
		if not piece or piece.dry or piece.ramp then
			return nil, 0, 0, 0, 0
		elseif math.abs(y - g) < 0.01 then
			break
		end
		g = y
	end
	local k = math.min(0.85, 3 * s.light) * row.strength * row.power * Kit.Data.wet
	if D > FAR0 then
		k *= (FAR1 - D) / (FAR1 - FAR0)
	end
	return s, k, g, ux, uz
end

local function read(row) -- where the lamp is and how strong it is now
	local light = row.light
	if light then
		local p = light.Parent
		if not p or not light.Enabled then
			row.power = 0
			return
		end
		local v = p.WorldPosition
		row.x, row.y, row.z = v.X, v.Y, v.Z
		row.power = math.min(1.2, light.Brightness / row.b0)
	elseif row.lamp then
		row.power = row.lamp.power
	end
end

local function before(a, b)
	if a.guest ~= b.guest then
		return a.guest
	elseif a.guest then
		return a.order < b.order
	elseif a.score ~= b.score then
		return a.score > b.score
	end
	return a.id < b.id
end

local function rank()
	for _, row in rows do
		read(row)
		local s, k = nil, 0
		if row.power > 0.02 then
			s, k = solve(row)
		end
		row.score = s and k * row.b0 * (row.free and 1 or 0.02) or 0
	end
	table.sort(rows, before)
	local left = MOST[Kit.level]
	for _, row in rows do
		row.chosen = row.score > 0 and left > 0
		if row.chosen and row.free then
			left -= 1
		end
	end
end

local clear = {} -- what light goes through: wire fences, invisible walls that only hold the player, invisible parts of moving things
local THROUGH = { Bounds = true, PlayerWalls = true, Moving = true }

local function wire(part)
	local group, name, home = part.CollisionGroup, part.Name, part.Parent and part.Parent.Name or ""
	return group == "SeeThrough" or group == "PlayerWall" or name == "PlayerWall" or string.find(name, "Fence") ~= nil or string.find(home, "Fence") ~= nil
end

local function filter()
	local list = table.clone(clear)
	table.insert(list, Kit.folder)
	table.insert(list, workspace.CurrentCamera)
	local player = game:GetService("Players").LocalPlayer
	for _, i in { player and player.Character, workspace:FindFirstChild("Enemies"), workspace:FindFirstChild("Loose"), Kit.map and Kit.map:FindFirstChild("Lamps"), Kit.map and Kit.map:FindFirstChild("Lights") } do
		if i then
			table.insert(list, i)
		end
	end
	params.FilterDescendantsInstances = list
end

-- one lamp per frame: does anything stand between it and the middle of its band
local function look()
	local n = #rows
	for _ = 1, n do
		turn = turn % n + 1
		local row = rows[turn]
		if row.chosen then
			local from = Vector3.new(row.x, row.y, row.z)
			local hit = workspace:Raycast(from, Vector3.new(row.mx, row.my + 0.1, row.mz) - from, params)
			row.free = hit == nil or wire(hit.Instance)
			return
		end
	end
end

function Shine.start()
	params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.RespectCanCollide = true -- walls are boxes that collide, small things are not worth a flicker
	pcall(function()
		if game:GetService("PhysicsService"):IsCollisionGroupRegistered("Sight") then
			params.CollisionGroup = "Sight"
		end
	end)
	turn, sortAt, filterAt = 0, 0, 0
	table.clear(clear)
	for _, i in Kit.map and Kit.map:GetDescendants() or {} do -- once: the ray has to go on behind them, so they are left out from the start
		if THROUGH[i.Name] or i:IsA("BasePart") and wire(i) then
			table.insert(clear, i)
		end
	end
end

-- what a kind of lamp looks like on wet ground, when the list of the map has no glints: over the light, under it, width, tilt, strength
local KINDS = {
	cobra = { 0.5, 0, 1.8, 7, 1 }, barn = { 0.3, -0.2, 0.9, 7, 0.9 }, hang = { 0.3, -0.2, 0.9, 7, 0.9 }, tube = { 0.2, -0.2, 3, 7, 0.6 }, flood = { 0.7, -0.7, 3.6, 7, 1 }, head = { 0.25, -0.25, 1.2, 7, 1 }, fire = { 1.6, -1.8, 1.8, 8, 1 },
	neon = { 1.5, -1.5, 3, 4, 0.8 }, shop = { 1.5, -2.5, 5, 5, 0.45 },
}
local function add(lamp, top, low, wide, tilt, strength, picture)
	if byId[lamp.id] then
		return
	end
	local own = picture ~= "Glint" -- the sign brings its own colours
	local row = band(lamp.id, top, low, wide, tilt, strength, picture, own and Color3.new(1, 1, 1) or lamp.color)
	row.lamp, row.b0, row.power = lamp, lamp.b0, 0
	row.x, row.y, row.z = lamp.x, math.min(lamp.y, top), lamp.z
	byId[lamp.id] = row
	table.insert(rows, row)
end

-- a lamp of the map came: its row of the table begins to work
function Shine.lamp(lamp)
	local glints, k = Kit.Data.glints, KINDS[lamp.kind]
	if glints then
		for _, g in glints do
			if g[1] == lamp.id then
				add(lamp, g[2], g[3], g[4], g[5], g[6], g[7] or "Glint")
			end
		end
	elseif k and Kit.Data.wet > 0 then
		local _, piece = Kit.floor(lamp.x, lamp.y, lamp.z)
		if piece and not piece.dry then
			add(lamp, lamp.y + k[1], lamp.y + k[2], k[3], k[4], k[5], "Glint")
		end
	end
end

-- lamps that move or live only for a while. Fields: pos or light, top, low, width, tilt, strength, colour, picture
function Shine.add(id, f)
	if not Kit.anchor then
		return
	end
	if byId[id] then
		drop(byId[id])
	end
	local pos = f.pos or f.light and f.light.Parent and f.light.Parent.WorldPosition or Vector3.zero
	local row = band(id, f.top or pos.Y + 0.25, f.low or pos.Y - 0.25, f.width or 0.9, f.tilt or 7, f.strength or 1, f.picture or "Glint", f.colour or f.light and f.light.Color or Color3.new(1, 1, 1))
	row.light, row.power = f.light, 1
	row.b0 = math.max(1, f.light and (f.light:GetAttribute("B0") or f.light.Brightness) or 50)
	row.x, row.y, row.z = pos.X, pos.Y, pos.Z
	guests += 1
	row.guest, row.order = true, guests
	byId[id] = row
	table.insert(rows, row)
	sortAt = 0
end

function Shine.set(id, f)
	local row = byId[id]
	if not row then
		return
	end
	for _, k in { "top", "low", "width", "tilt", "strength", "power" } do
		if f[k] ~= nil then
			row[k] = f[k]
		end
	end
	if f.pos then
		row.x, row.y, row.z = f.pos.X, f.pos.Y, f.pos.Z
	end
	if f.colour then
		row.beam.Color = ColorSequence.new(f.colour)
	end
end

function Shine.remove(id)
	if byId[id] then
		drop(byId[id])
	end
end

function Shine.step(dt)
	if #rows == 0 then
		return
	end
	if Kit.t >= filterAt then
		filterAt = Kit.t + 2
		filter()
	end
	if Kit.t >= sortAt then
		sortAt = Kit.t + 0.15
		rank()
	end
	look()
	for _, row in rows do
		row.on = Kit.toward(row.on, row.chosen and 1 or 0, dt / 0.2)
		row.open = Kit.toward(row.open, row.free and 1 or 0, dt / 0.15)
		local step = 0
		if row.on > 0 then
			read(row)
			local s, k, g, ux, uz = nil, 0, 0, 0, 0
			if row.power > 0 then
				s, k, g, ux, uz = solve(row)
			end
			if s then
				local eye = Kit.eye
				local mx, mz = eye.X + ux * s.mid, eye.Z + uz * s.mid
				row.mx, row.my, row.mz = mx, g, mz
				step = math.floor(math.min(0.85, k * row.on * row.open) * STEPS + 0.5)
				if step > 0 then
					local far = reach(mx, mz, ux, uz, g, s.far - s.mid)
					local near = reach(mx, mz, -ux, -uz, g, s.mid - s.near)
					if far + near < 1.5 then
						step = 0
					else
						local y = g + WATER
						Kit.lay(row, Vector3.new(mx - ux * near, y, mz - uz * near), Vector3.new(mx + ux * far, y, mz + uz * far), Vector3.new(-uz, 0, ux))
						local wide = math.floor(s.half * 2 * 50 + 0.5) / 50
						if wide ~= row.wide then
							row.wide = wide
							row.beam.Width0, row.beam.Width1 = wide, wide
						end
						local spot = math.clamp(math.floor(near / (near + far) * SPOTS + 0.5), 2, SPOTS - 2)
						if step ~= row.step or spot ~= row.spot then
							row.spot = spot
							row.beam.Transparency = sequence(spot, step)
						end
					end
				end
			end
		end
		if step ~= row.step then
			if (step == 0) ~= (row.step == 0) then
				row.beam.Enabled = step > 0
			end
			row.step = step
		end
	end
end

function Shine.stop()
	table.clear(rows)
	table.clear(byId)
	table.clear(clear)
	guests = 0
end

return Shine
