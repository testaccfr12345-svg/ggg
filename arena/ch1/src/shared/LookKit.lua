-- shared by Graphics, Rain, Shine and Air (ReplicatedStorage.LookKit, client): reads the light list of the map, makes beams and emitters, knows the ground, the roofs and the lamps
--
-- THE LIGHT LIST OF A MAP = ReplicatedStorage.Look.<name of the map>, a ModuleScript that returns a table. How to write one in ten minutes: maps/LOOK_GUIDE.md
-- Studs, colours { 255, 220, 178 } or Color3, places { x, y, z } or Vector3. EVERY key may be missing.
--   look = { ClockTime, Latitude, Brightness, ShiftTop, Ambient, OutdoorAmbient, EnvDiffuse, EnvSpecular, Exposure, AtmoDensity, AtmoOffset, AtmoHaze, AtmoGlare, AtmoColor, AtmoDecay, AtmoStart,
--            CCContrast, CCBrightness, CCSaturation, CCTint, BloomIntensity, BloomSize, BloomThreshold, BrightnessLow, AmbientLow }      sky light, air, colours
--   set = "rain_street"    a finished look out of LookSets: stands in for every word that is missing in look (after it: the attributes of the map, then a plain night or day)
--   day = true | false     is it day. Nothing said: the set tells it, else day when Brightness is 1.5 or more
--   sun = { x, y, z }      direction TO the sun or moon, instead of ClockTime and Latitude
--   times = { name = { the same words as look, Sky = "day" | "night" (a Sky in the folder Skies of the map), rain = 0..1 } }      other hours of the same place: flag time = name
--   rain = 0..1            how hard it rains when the map begins (the director's word rain changes it). Nothing said: 1 when the list has curtains, else 0
--   wet = 0..1             how much the ground shines under the lamps
--   lamps = { { id, kind, pos, color, brightness, range, angle (0 = to all sides), aim, zone, shadow (1 = from MEDIUM, 2 = only HIGH), flicker, lit, flag, sign, glow } }
--        kind: cobra barn tube flood neon fire head bulb candle shop hang moon (names of models are understood too: StreetLamp, TubeLampWall ..) = which cone and glow it gets
--        zone: the circuit it hangs on. Flag dark_<zone> or dark_all on the map = no power. broke_<id> = shot
--        flag: it only burns while the map has that flag ("!name" = until then) · flicker: neon bad slow fire candle tv swing · lit: radius on the floor in which one is seen, 0 = nobody sees you by it
--        sign: name of a model whose words (TextLabel) go out with it · glow = { x, y, z } middle of its glow when it is not where the light hangs
--   more = { [lamp id] = { sign, glow, .. } }      more fields for single lamps, when the rows are written by a tool
--   zoneBoxes = { { name, x0, x1, z0, z1, y0, y1 } }      where the eye is. Boxes with heights are asked first, then the first one that fits
--   zones = { name = { lamp ids, the most important first } }      4, 6, 9 of them burn at the same time (LOW, MEDIUM, HIGH). Without zones: the nearest ones
--   first = name of the zone it begins with
--   ground = { { name, x0, x1, z0, z1, y, "asphalt" | "slab" | "concrete" | "dry" } }, ramps = { { name, x0, x1, zLow, zHigh, yLow, yHigh } }      dry = no shine and nothing wet
--   covers = { { name, x0, x1, y0, y1, z0, z1 } } roofs: no rain under them · curtains = { { name of the cover, x0, x1, y0, y1, z0, z1 } } the opening in which one sees it fall from inside
--   panes = { { x0, x1, y0, y1, z } } windows with water running down
--   glints = { { lamp id, top y, low y, width, tilt, strength, "Glint" } } long shine of a lamp on wet ground. Nothing said: made by itself for every lamp over wet ground
--   steam = { { name, x, y, z, { direction }, rate, size0, size1, life, { colour }, strength, hides men } } · candles = { { x, y, z } } foot of every small flame
--   cams = { name = { pos, look } }, tour = { { cam, true } } places at which Graphics.pick measures how much the phone can draw
--   start(map), step(t, eye, level), stop() = own things of the map that move with the light (wind). Everything else in the list is left alone
local RS = game:GetService("ReplicatedStorage")
local Ids = require(script.Parent:WaitForChild("Ids"))
local Sets = require(script.Parent:WaitForChild("LookSets"))

local Kit = {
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
	return typeof(c) == "Color3" and c or Color3.fromRGB(c[1], c[2], c[3])
end

----------------------------------------------------------------- the list of the map
local function v3(p)
	return typeof(p) == "Vector3" and p or Vector3.new(p[1], p[2], p[3])
end

local KIND = {}
for _, k in { "cobra", "barn", "tube", "flood", "neon", "fire", "head", "bulb", "candle", "shop", "hang", "moon" } do
	KIND[k] = k
end
local WORDS = { { "moon", "moon" }, { "sky", "moon" }, { "street", "cobra" }, { "cobra", "cobra" }, { "barn", "barn" }, { "hang", "hang" }, { "tube", "tube" }, { "flood", "flood" }, { "head", "head" }, { "neon", "neon" }, { "candle", "candle" }, { "fire", "fire" }, { "shop", "shop" } }
function Kit.kind(name) -- a kind, or the name of a lamp model
	name = string.lower(tostring(name or "bulb"))
	if KIND[name] then
		return KIND[name]
	end
	for _, w in WORDS do
		if string.find(name, w[1], 1, true) then
			return w[2]
		end
	end
	return "bulb"
end

local LONG = { Latitude = "GeographicLatitude", ShiftTop = "ColorShift_Top" }
local function air(t) -- one way to write it for all: long names, real colours
	local out = {}
	for k, v in t do
		out[LONG[k] or k] = type(v) == "table" and #v == 3 and Kit.rgb(v) or v
	end
	return out
end

local function lampRow(l, more)
	if more then
		l = table.clone(l)
		for k, v in more do
			l[k] = v
		end
	end
	local dir = l.aim and v3(l.aim) or nil
	return {
		id = tostring(l.id),
		kind = Kit.kind(l.kind),
		pos = l.pos and v3(l.pos) or nil,
		color = l.color and Kit.rgb(l.color) or nil,
		brightness = l.brightness,
		range = l.range or 24,
		angle = l.angle or 0,
		dir = dir and dir.Magnitude > 0.01 and dir.Unit or nil,
		zone = l.zone,
		flicker = l.flicker,
		shadow = l.shadow == true and 1 or l.shadow or 0,
		lit = l.lit,
		flag = l.flag,
		sign = l.sign,
		glow = l.glow and v3(l.glow) or nil,
	}
end

local pieces, covers, high, flat = {}, {}, {}, {}

local function lists(raw, set)
	local d = {
		raw = raw,
		look = air(type(raw.look) == "table" and raw.look or {}),
		set = set and air(set) or {},
		day = raw.day,
		times = {},
		lamps = {},
		row = {}, -- the lamps by id
		zones = raw.zones or {},
		first = raw.first,
		glints = raw.glints, -- nil = Shine makes its own
		curtains = raw.curtains or {},
		panes = raw.panes or {},
		steam = raw.steam or {},
		candles = raw.candles,
		tour = raw.tour or {},
		cams = {},
		wet = raw.wet or 1,
		sun = raw.sun and v3(raw.sun).Unit or nil,
	}
	if d.day == nil and set then
		d.day = set.day == true
	end
	d.rain = raw.rain or #d.curtains > 0 and 1 or 0
	for name, t in raw.times or {} do
		d.times[name] = air(t)
	end
	for _, l in raw.lamps or {} do
		local row = lampRow(l, raw.more and raw.more[l.id])
		table.insert(d.lamps, row)
		d.row[row.id] = row
	end
	for name, c in raw.cams or {} do -- { P01 = { pos, look } } or { { name, at, look } }
		local at = c.pos or c.at
		if at and c.look then
			d.cams[c.name or name] = CFrame.lookAt(v3(at), v3(c.look))
		end
	end
	table.clear(high)
	table.clear(flat)
	for _, b in raw.zoneBoxes or {} do
		table.insert(b[6] and high or flat, b)
	end
	d.boxed = #high + #flat > 0 and next(d.zones) ~= nil
	table.clear(pieces)
	table.clear(covers)
	for _, r in raw.ramps or {} do -- the steps lie over the yard, so they come first
		local z0, z1, y0, y1 = r[4], r[5], r[6], r[7]
		if z0 > z1 then
			z0, z1, y0, y1 = z1, z0, y1, y0
		end
		table.insert(pieces, { name = r[1], x0 = r[2], x1 = r[3], z0 = z0, z1 = z1, y = y0, y1 = y1, kind = "concrete", ramp = true, dry = false })
	end
	for _, g in raw.ground or {} do
		table.insert(pieces, { name = g[1], x0 = g[2], x1 = g[3], z0 = g[4], z1 = g[5], y = g[6], y1 = g[6], kind = g[7], ramp = false, dry = g[7] == "dry" })
	end
	for _, c in raw.covers or {} do
		table.insert(covers, { name = c[1], x0 = c[2], x1 = c[3], y0 = c[4], y1 = c[5], z0 = c[6], z1 = c[7] })
	end
	return d
end

local function module(m)
	if not m then
		return nil
	end
	local ok, t = pcall(require, m)
	if ok and type(t) == "table" then
		return t
	end
	tell("list" .. m.Name, "the light list " .. m.Name .. " can not be read: " .. tostring(t))
	return nil
end

local STREET = { Map_M1 = true, Map_Hideout = true } -- Marco's street stands in both: the water on Hollis' pane and the words of the red sign are written in AlleyData

-- the list of this map becomes the one everybody reads (Kit.Data). A map without one gets an empty list: then the numbers for a day or a night count and the lamps that hang in it
function Kit.load(map)
	local raw = {}
	if map then
		local box = RS:FindFirstChild("Look")
		raw = module(box and box:FindFirstChild(map.Name)) or raw
		if STREET[map.Name] then
			local old = module(RS:FindFirstChild("AlleyData")) or {}
			raw = table.clone(raw)
			raw.panes, raw.more = raw.panes or old.panes, raw.more or old.more
		end
	end
	local name = raw.set or map and Sets.of[map.Name]
	if name and not Sets[name] then
		tell("set" .. tostring(name), "there is no set " .. tostring(name) .. " in LookSets")
	end
	Kit.Data = lists(raw, name and Sets[name])
	Kit.covers = covers
	return Kit.Data
end
Kit.Data = lists({})
Kit.covers = covers

-- the zone of a place, nil = between all boxes
function Kit.zone(x, y, z)
	for _, b in high do
		if x >= b[2] and x <= b[3] and z >= b[4] and z <= b[5] and y >= b[6] and y <= (b[7] or 1e9) then
			return b[1]
		end
	end
	for _, b in flat do
		if x >= b[2] and x <= b[3] and z >= b[4] and z <= b[5] then
			return b[1]
		end
	end
	return nil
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
-- height of the floor and the piece it belongs to. nil = no floor there. With y: the highest floor that is not above y, for houses with floors over each other
function Kit.ground(x, z, y)
	local best, piece = nil, nil
	for _, p in pieces do
		if x >= p.x0 and x <= p.x1 and z >= p.z0 and z <= p.z1 then
			local h = p.ramp and p.y + (p.y1 - p.y) * (z - p.z0) / (p.z1 - p.z0) or p.y
			if not y then
				return h, p
			elseif h <= y + 0.6 and (not best or h > best + 0.01) then
				best, piece = h, p
			end
		end
	end
	return best, piece
end

local down = RaycastParams.new()
down.FilterType = Enum.RaycastFilterType.Exclude
down.RespectCanCollide = true
-- the floor under a lamp: out of the list, else a look straight down
function Kit.floor(x, y, z)
	local h, piece = Kit.ground(x, z, y - 1)
	if h then
		return h, piece
	end
	local hit = workspace:Raycast(Vector3.new(x, y - 1.2, z), Vector3.new(0, -60, 0), down)
	return hit and hit.Position.Y or y - 10, nil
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
