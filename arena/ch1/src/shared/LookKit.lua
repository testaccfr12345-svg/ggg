-- shared by Graphics, Rain, Shine and Air: makes beams and emitters, knows the ground, the roofs and the lamps
local Data = require(script.Parent:WaitForChild("AlleyData"))
local Ids = require(script.Parent:WaitForChild("Ids"))

local Kit = {
	Data = Data,
	FALL = 1, -- a beam picture runs from the first end to the second. -1 when the rain goes up in some engine
	STEPS = 40, -- so many steps of see-through per beam: no new sequence per frame
	lamps = {}, -- every lamp of the map, filled by Graphics
	lamp = {}, -- the same by Id
	level = 3,
	share = 1, -- particles: 0.4 LOW, 0.7 MEDIUM, 1 HIGH
	t = 0,
	eye = Vector3.zero,
	look = Vector3.new(0, 0, -1),
	up = Vector3.yAxis,
	front = Vector3.new(0, 0, -1), -- where the camera looks, flat
	side = Vector3.xAxis,
}

local told = {}
local function tell(key, text)
	if not told[key] then
		told[key] = true
		warn("[Look] " .. text)
	end
end
Kit.tell = tell

function Kit.rgb(c)
	return Color3.fromRGB(c[1], c[2], c[3])
end

function Kit.picture(name)
	local id = Ids[name]
	if type(id) == "number" then
		return "rbxassetid://" .. string.format("%.0f", id)
	elseif type(id) == "string" and string.find(id, "%d") then
		return string.find(id, "://", 1, true) and id or "rbxassetid://" .. id
	end
	tell("pic" .. name, "no picture " .. name .. " in Ids")
	return nil
end

local function set(i, k, v)
	i[k] = v
end

local loose = {} -- things without a picture stay out of the world, thrown away with the rest

-- a property that this engine does not know is left out and named once
function Kit.make(class, props, parent)
	local i = Instance.new(class)
	for k, v in props do
		if not pcall(set, i, k, v) then
			tell(class .. k, class .. "." .. k .. " can not be set here")
		end
	end
	if parent then
		i.Parent = parent
	else
		table.insert(loose, i)
	end
	return i
end

-- one invisible part in the middle of the world carries all ends of beams, so Position of an end = place in the world
function Kit.open()
	Kit.close()
	local folder = Instance.new("Folder")
	folder.Name = "LookFx"
	Kit.folder = folder
	Kit.anchor = Kit.plate("Anchor", 0.2, 0.2, 0.2)
	Kit.anchor.CFrame = CFrame.new()
	folder.Parent = workspace
end

function Kit.close()
	if Kit.folder then
		Kit.folder:Destroy()
		Kit.folder, Kit.anchor = nil, nil
	end
	for _, i in loose do
		i:Destroy()
	end
	table.clear(loose)
end

function Kit.plate(name, x, y, z)
	return Kit.make("Part", {
		Name = name,
		Size = Vector3.new(x, y, z),
		Anchored = true,
		CanCollide = false,
		CanQuery = false,
		CanTouch = false,
		CastShadow = false,
		Transparency = 1,
	}, Kit.folder)
end

function Kit.attach(cframe)
	return Kit.make("Attachment", { CFrame = cframe or CFrame.new() }, Kit.anchor)
end

----------------------------------------------------------------- beams
local seqs = {}
-- all steps of see-through of one kind of beam, made once. "soft" = both ends fade out, "flat" = the same everywhere.
-- The engine reads the see-through only where two segments meet: "soft" needs 7 segments, with 1 the beam can not be seen at all
local function sequences(clear, shape)
	local key = clear .. shape
	local list = seqs[key]
	if not list then
		list = {}
		for i = 0, Kit.STEPS do
			local t = 1 - (1 - clear) * i / Kit.STEPS
			if shape == "soft" then
				list[i] = NumberSequence.new({
					NumberSequenceKeypoint.new(0, 1),
					NumberSequenceKeypoint.new(1 / 7, t),
					NumberSequenceKeypoint.new(6 / 7, t),
					NumberSequenceKeypoint.new(1, 1),
				})
			else
				list[i] = NumberSequence.new(t)
			end
		end
		seqs[key] = list
	end
	return list
end

-- clear = Transparency at full strength. Starts switched off; without a picture it never comes into the world
function Kit.beam(picture, clear, shape, props)
	local texture = Kit.picture(picture)
	local b = { a0 = Kit.attach(), a1 = Kit.attach(), seqs = sequences(clear, shape), step = 0 }
	props.Texture = texture or ""
	props.Attachment0, props.Attachment1 = b.a0, b.a1
	props.Transparency = b.seqs[0]
	props.Enabled = false
	b.beam = Kit.make("Beam", props, texture and Kit.anchor or nil)
	return b
end

-- strength 0 to 1. Writes only when the eye could see it
function Kit.alpha(b, a)
	local step = math.floor(math.clamp(a, 0, 1) * Kit.STEPS + 0.5)
	if step == b.step then
		return
	end
	if step == 0 then
		b.beam.Enabled = false
	else
		b.beam.Transparency = b.seqs[step]
		if b.step == 0 then
			b.beam.Enabled = true
		end
	end
	b.step = step
end

-- from p0 to p1, the band stands or lies so that its width runs along side
function Kit.lay(b, p0, p1, side)
	local d = (p1 - p0).Unit -- X runs along the beam, Y across it: the way the engine reads both ends
	b.a0.CFrame = CFrame.fromMatrix(p0, d, side)
	b.a1.CFrame = CFrame.fromMatrix(p1, d, side)
end

function Kit.ends(b, p0, p1)
	b.a0.Position = p0
	b.a1.Position = p1
end

function Kit.toward(now, goal, step)
	if now < goal then
		return math.min(goal, now + step)
	end
	return math.max(goal, now - step)
end

----------------------------------------------------------------- ground and roofs
local pieces, covers = {}, {}
for _, r in Data.ramps do -- the steps lie over the yard, so they come first
	local z0, z1, y0, y1 = r[4], r[5], r[6], r[7]
	if z0 > z1 then
		z0, z1, y0, y1 = z1, z0, y1, y0
	end
	table.insert(pieces, { name = r[1], x0 = r[2], x1 = r[3], z0 = z0, z1 = z1, y = y0, y1 = y1, kind = "concrete", ramp = true, dry = false })
end
for _, g in Data.ground do
	table.insert(pieces, { name = g[1], x0 = g[2], x1 = g[3], z0 = g[4], z1 = g[5], y = g[6], y1 = g[6], kind = g[7], ramp = false, dry = g[7] == "dry" })
end
for _, c in Data.covers do
	table.insert(covers, { name = c[1], x0 = c[2], x1 = c[3], y1 = c[5], z0 = c[6], z1 = c[7] })
end
Kit.covers = covers

-- height of the floor and the piece it belongs to. nil = no floor there
function Kit.ground(x, z)
	for _, p in pieces do
		if x >= p.x0 and x <= p.x1 and z >= p.z0 and z <= p.z1 then
			if p.ramp then
				return p.y + (p.y1 - p.y) * (z - p.z0) / (p.z1 - p.z0), p
			end
			return p.y, p
		end
	end
	return nil, nil
end

-- only the height of the roof counts. The passage lies 4 higher than the knuckle: with its floor in the question it rained inside for a crouched eye
function Kit.cover(x, y, z)
	for _, c in covers do
		if x > c.x0 and x < c.x1 and z > c.z0 and z < c.z1 and y < c.y1 then
			return c
		end
	end
	return nil
end

-- cuts the part under a roof off a flat box, so it never rains inside. nil = all of it is inside
function Kit.outside(x0, x1, z0, z1, y)
	for _, c in covers do
		if y < c.y1 and x0 < c.x1 and x1 > c.x0 and z0 < c.z1 and z1 > c.z0 then
			local a, b, d, e = (c.x0 - x0) * (z1 - z0), (x1 - c.x1) * (z1 - z0), (c.z0 - z0) * (x1 - x0), (z1 - c.z1) * (x1 - x0)
			local best = math.max(a, b, d, e)
			if best <= 0 then
				return nil
			elseif best == a then
				x1 = c.x0
			elseif best == b then
				x0 = c.x1
			elseif best == d then
				z1 = c.z0
			else
				z0 = c.z1
			end
		end
	end
	return x0, x1, z0, z1
end

return Kit
