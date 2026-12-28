-- THE HIT: the look of the map (ReplicatedStorage.Graphics, client): sky, haze, colours, which lamps burn, levels LOW MEDIUM HIGH. The only script that writes Lighting and lamps
-- What a map looks like stands in RS.Look.<map> (form: head of LookKit, how to: maps/LOOK_GUIDE.md). What the list does not say is taken from the attributes of the map. A map without a list gets sane numbers for a day or a night, and its lamps burn by distance.
--   Graphics.look(map | nil)                 from now on this map (MapLife does it with workspace.MapReady). The same map again: begin once more, guests and film stay
--   Graphics.level() -> 0..3 · mode() -> "auto" | 0..3 · set("auto" | 0..3) · changed(fn) -> stop · pick()     how much is drawn. pick measures behind the loading screen, about 2 s
--   Graphics.rain(0..1, seconds) · flash(0..1)     weather. flash = lightning, two peaks
--   Graphics.scene(look | nil, lamps | nil)  a film or a scene: other air (words of the list), other lamps instead of those of the map. nil = the map again. Both in the same picture
--   Graphics.guest(id, lights | nil, { shadow, shine })     lamps that come and go: flashlight, passing car. Brightness = attribute B0 of the light
--   Graphics.dark(position) -> boolean       no lamp makes you visible there (the server asks Senses.lit, the same rules)
--   Graphics.broke(id)                       a lamp that was shot, in this picture
-- Flags of the map (attributes F_..) it obeys: dark_<zone> dark_all broke_<id> · the flag of a lamp · time = name of another hour (list.times)
local RunService = game:GetService("RunService")
local Lighting = game:GetService("Lighting")
local Tags = game:GetService("CollectionService")

local folder = script.Parent
local Kit = require(folder:WaitForChild("LookKit"))
local Flicker = require(folder:WaitForChild("Flicker"))
local Judge = require(folder:WaitForChild("Judge"))
local Shine = require(folder:WaitForChild("Shine"))
local Rain = require(folder:WaitForChild("Rain"))
local Air = require(folder:WaitForChild("Air"))

local Graphics = {
	softFlash = false, -- true with CAMERA SHAKE off: lightning is one soft peak
	hands = 1, -- how much light your own hands and gun get in the dark, 0 = none
}

local STEP = "Look"
local ON = { [0] = 4, 6, 9, 9 } -- lamps at the same time
local SHADOWS = { [0] = 0, 0, 1, 2 }
local SHARE = { [0] = 0.25, 0.4, 0.7, 1 }
local FADE = 0.4
local rgb = Color3.fromRGB

-- what counts when neither the map nor its list says anything. NIGHT = the alley (art 9.1)
local NIGHT = {
	ClockTime = 10, -- a high sun is our moon: at night hours a sky made of pictures goes black
	GeographicLatitude = 75,
	Brightness = 0.3,
	BrightnessLow = 0.1,
	ColorShift_Top = rgb(200, 215, 255),
	Ambient = rgb(66, 75, 93),
	AmbientLow = rgb(76, 87, 108),
	OutdoorAmbient = rgb(80, 92, 114),
	EnvDiffuse = 0.2,
	EnvSpecular = 1,
	Exposure = 0.2,
	AtmoDensity = 0.30,
	AtmoOffset = 0,
	AtmoHaze = 1.4,
	AtmoGlare = 0,
	AtmoColor = rgb(62, 72, 90),
	AtmoDecay = rgb(44, 50, 64),
	AtmoStart = 30,
	CCContrast = 0.03,
	CCBrightness = 0.01,
	CCSaturation = -0.06,
	CCTint = rgb(250, 252, 255),
	BloomIntensity = 0.55,
	BloomSize = 20,
	BloomThreshold = 1.1,
}
local DAY = {
	ClockTime = 10.4,
	GeographicLatitude = 38,
	Brightness = 2.4,
	BrightnessLow = 1.3, -- LOW has no shadows: less sun and more sky, else it is flat and white
	ColorShift_Top = rgb(20, 14, 4),
	Ambient = rgb(76, 78, 84),
	AmbientLow = rgb(122, 126, 134),
	OutdoorAmbient = rgb(108, 112, 120),
	EnvDiffuse = 0.5,
	EnvSpecular = 0.7,
	Exposure = 0,
	AtmoDensity = 0.3,
	AtmoOffset = 0.1,
	AtmoHaze = 1.2,
	AtmoGlare = 0,
	AtmoColor = rgb(190, 200, 210),
	AtmoDecay = rgb(124, 136, 152),
	AtmoStart = 30,
	CCContrast = 0.08,
	CCBrightness = 0,
	CCSaturation = -0.06,
	CCTint = rgb(255, 253, 249),
	BloomIntensity = 0.2,
	BloomSize = 16,
	BloomThreshold = 1.7,
}
local ALIAS = { GeographicLatitude = "Latitude", ColorShift_Top = "ShiftTop" } -- short names on the map
local WRITES = { "ClockTime", "GeographicLatitude", "Brightness", "ColorShift_Top", "Ambient", "OutdoorAmbient", "EnvironmentDiffuseScale", "EnvironmentSpecularScale", "ExposureCompensation", "GlobalShadows", "FogStart", "FogEnd" }

local TV0, TV1 = rgb(176, 196, 255), rgb(206, 224, 255)
local GLASS, DARK = rgb(22, 24, 26), rgb(70, 20, 18)

local map, look, saved, parked, links = nil, nil, nil, {}, {}
local Data, hour, own = Kit.Data, nil, nil -- the list of the map, the hour of its flag `time`, its own module when it has start, step, stop
local effects = {} -- sky, haze, colour, glow: ours
local mode, level, judge, shadows = "auto", 3, nil, true
local zone, dirty = nil, true
local film, guests, listeners = nil, {}, {}
local queue, hidden = {}, {} -- small things out of the world on LOW
local flash = nil
local broken = {}
local checkAt, fights, earlyTill = 0, 0, 0

----------------------------------------------------------------- Lighting
-- who says it first: the film, the hour (flag `time`), the list of the map, the attributes of the map (start values of the grey map), the night or day above. Gives back the value and which of them it was
local function field(name)
	local v = film and film.look and film.look[name]
	if v ~= nil then
		return v, 1
	end
	v = hour and hour[name]
	if v ~= nil then
		return v, 2
	end
	v = Data.look[name]
	if v ~= nil then
		return v, 3
	end
	if map then
		v = map:GetAttribute(name)
		if v == nil and ALIAS[name] then
			v = map:GetAttribute(ALIAS[name])
		end
		if v ~= nil then
			return v, 4
		end
	end
	return look[name], 5
end

-- LOW has no shadows of sun and moon and then only Ambient counts: less sun, more sky. Own numbers for LOW count when they come from the same place as the number itself, a film keeps what it asked for
local LOWS = { Brightness = "BrightnessLow", Ambient = "AmbientLow", OutdoorAmbient = "AmbientLow" }
local function daylight()
	if hour and hour.Sky then
		return hour.Sky == "day"
	end
	return look == DAY
end
local function dimmed(name)
	local v, from = field(name)
	if shadows then
		return v
	end
	local low, lowFrom = field(LOWS[name])
	if lowFrom <= from then
		return low
	elseif from == 1 then
		return v
	elseif name == "Brightness" then
		return v * (daylight() and 0.5 or 0.35)
	end
	return Color3.new(math.min(1, v.R * 1.15), math.min(1, v.G * 1.15), math.min(1, v.B * 1.15))
end

local function put(i, name, value)
	pcall(function()
		i[name] = value
	end)
end

-- a list may say where the sun (or the moon) stands instead of an hour. Asked from the engine, because its sky decides
local sunAt = nil
local function sun()
	sunAt = nil
	local goal = Data.sun
	if not goal or Data.look.ClockTime then
		return
	end
	local best, clock, lat = -2, math.deg(math.atan2(goal.Y, goal.X)) / 15 + 6, math.deg(math.asin(math.clamp(goal.Z, -1, 1))) + 23.5 -- how the engine turns its sky: east x+, noon up, the earth leans 23.5
	local got = { clock, lat }
	pcall(function() -- and a look around, should it not be quite so
		for c = -0.6, 0.6, 0.2 do
			for l = -9, 9, 3 do
				Lighting.ClockTime, Lighting.GeographicLatitude = clock + c, lat + l
				local d = Lighting:GetSunDirection():Dot(goal)
				if d > best + 1e-4 then
					best = d
					got[1], got[2] = clock + c, lat + l
				end
			end
		end
	end)
	sunAt = got
end

local function applyLook()
	local other = sunAt and not hour and not (film and film.look and film.look.ClockTime)
	put(Lighting, "ClockTime", other and sunAt[1] or field("ClockTime"))
	put(Lighting, "GeographicLatitude", other and sunAt[2] or field("GeographicLatitude"))
	put(Lighting, "Brightness", dimmed("Brightness"))
	put(Lighting, "ColorShift_Top", field("ColorShift_Top"))
	put(Lighting, "Ambient", dimmed("Ambient"))
	put(Lighting, "OutdoorAmbient", dimmed("OutdoorAmbient"))
	put(Lighting, "EnvironmentDiffuseScale", field("EnvDiffuse"))
	put(Lighting, "EnvironmentSpecularScale", field("EnvSpecular"))
	put(Lighting, "ExposureCompensation", field("Exposure"))
	put(Lighting, "GlobalShadows", shadows)
	put(Lighting, "FogStart", 0)
	put(Lighting, "FogEnd", 100000)
	local a = effects.air
	put(a, "Density", field("AtmoDensity"))
	put(a, "Offset", field("AtmoOffset"))
	put(a, "Haze", field("AtmoHaze"))
	put(a, "Glare", field("AtmoGlare"))
	put(a, "Color", field("AtmoColor"))
	put(a, "Decay", field("AtmoDecay"))
	put(a, "StartDistance", field("AtmoStart")) -- new, not in every engine
	local c = effects.grade
	put(c, "Contrast", field("CCContrast"))
	put(c, "Brightness", field("CCBrightness"))
	put(c, "Saturation", field("CCSaturation"))
	put(c, "TintColor", field("CCTint"))
	local b = effects.bloom
	put(b, "Intensity", field("BloomIntensity"))
	put(b, "Size", field("BloomSize") * (level >= 3 and 1 or 0.5))
	put(b, "Threshold", field("BloomThreshold"))
	put(b, "Enabled", level >= 2)
end

-- sky, haze and effects of the last map go out of the way and come back later. Never those of other scripts: the grey when you are hurt lives here too
local KEEP = { HurtColor = true }
local function park()
	for _, i in Lighting:GetChildren() do
		if (i:IsA("Sky") or i:IsA("Atmosphere") or i:IsA("PostEffect") and i.Enabled) and not KEEP[i.Name] and not i:GetAttribute("Look") and not i:GetAttribute("Keep") then
			table.insert(parked, i)
			i.Parent = nil
		end
	end
end

local function skyOf()
	local box = map:FindFirstChild("Skies")
	local s = hour and hour.Sky and box and box:FindFirstChild(hour.Sky) or map:FindFirstChildOfClass("Sky")
	if s then
		return s:Clone()
	elseif look == DAY then
		return Kit.make("Sky", { CelestialBodiesShown = false }) -- the clouds of the engine
	end
	local side, up, down = Kit.picture("SkySide"), Kit.picture("SkyUp"), Kit.picture("SkyDown")
	return side and up and down and Kit.make("Sky", { SkyboxBk = side, SkyboxFt = side, SkyboxLf = side, SkyboxRt = side, SkyboxUp = up, SkyboxDn = down, CelestialBodiesShown = false, StarCount = 0 }) or nil
end

local function makeEffects()
	effects.sky = skyOf()
	effects.air = Instance.new("Atmosphere")
	effects.grade = Instance.new("ColorCorrectionEffect")
	effects.bloom = Instance.new("BloomEffect")
	for name, i in effects do
		i.Name = "Look_" .. name
		i:SetAttribute("Look", true)
	end
end

-- flag `time` of the map: another hour of the same place, all in one picture (behind black)
local function clock()
	local name = map:GetAttribute("F_time")
	local new = type(name) == "string" and Data.times[name] or nil
	if name and not new then
		Kit.tell("time" .. tostring(name), "the list of " .. map.Name .. " has no time " .. tostring(name))
	end
	if new == hour then
		return false
	end
	local before = hour and hour.Sky
	hour = new
	if (new and new.Sky) ~= before then
		local sky = skyOf()
		if sky then
			if effects.sky then
				effects.sky:Destroy()
			end
			effects.sky = sky
			sky.Name = "Look_sky"
			sky:SetAttribute("Look", true)
			sky.Parent = Lighting
		end
	end
	applyLook()
	Rain.base(new and new.rain or Data.rain)
	return true
end

----------------------------------------------------------------- lamps
local parts = {}
local begin, finish = debug.profilebegin or function() end, debug.profileend or function() end
local function run(name, fn, arg) -- one broken part must not take the others with it
	if parts[name] then
		return
	end
	begin(name)
	local ok, err = pcall(fn, arg)
	finish()
	if not ok then
		parts[name] = true
		warn("[Look] " .. name .. " stopped: " .. tostring(err))
	end
end

local function flag(name)
	return map ~= nil and map:GetAttribute(name) or false
end

-- does it have power and a reason to burn. Asked when a flag of the map changes, not in every frame
local FREE = { moon = true, candle = true, fire = true, head = true } -- dark_all is a power cut: these burn without a wire
local function check(lamp, t)
	local on = not lamp.broken and lamp.light.Parent ~= nil
	if on and (lamp.zoneA and (flag(lamp.zoneA) or flag(lamp.zoneB)) or not FREE[lamp.kind] and flag("F_dark_all")) then
		on = false
	end
	if on and lamp.flag then
		on = (flag(lamp.flag) and true or false) ~= lamp.never and not (lamp.flag == "F_car" and flag("F_carDead"))
	end
	if on ~= lamp.live then
		if on and lamp.live == false then
			lamp.born = t -- it comes back: a tube needs a moment, see Flicker.strike
		end
		lamp.live = on
		dirty = true
	end
end

local function glassOf(light, id)
	local list = {}
	local model = light:FindFirstAncestorOfClass("Model")
	if model and model ~= map and model:GetAttribute("Id") == id or model and model.Name == id then
		for _, p in model:GetDescendants() do
			if p:IsA("BasePart") and (p.Name == "Glass" or p.Material == Enum.Material.Neon) then
				table.insert(list, { part = p, color = p.Color, material = p.Material, letter = p:GetAttribute("Letter") or (p.Name == "N" and "N") or nil, now = 1 })
			end
		end
	end
	return list
end

-- the letters of the sign are words on a board
local function lettersOf(name)
	local list = {}
	local board = name and map:FindFirstChild(name, true)
	if board then
		for _, i in board:GetDescendants() do
			if i:IsA("TextLabel") then
				table.insert(list, { label = i, color = i.TextColor3, n = i.Name == "N" })
			end
		end
	end
	return list
end

-- on what circle of floor under it one is seen, or how far in its beam. The same rules as Senses on the server
local function reachOf(lamp, d, light)
	local wide = d.angle > 0 and d.angle < 179 and math.rad(d.angle / 2) or nil
	if d.dir and math.abs(d.dir.Y) < 0.55 then -- a headlight, a floodlight on a wall
		lamp.beam, lamp.far = math.cos(math.min(wide or 0.44, 0.6)), d.lit or light.Range * 0.66
	else
		local high = lamp.y - Kit.floor(lamp.x, lamp.y, lamp.z)
		lamp.far = d.lit or math.min(light.Range * 0.45, wide and high * math.tan(math.min(wide, 1.35)) or 1e3)
	end
end

local function addLamp(light)
	local id = map and light:GetAttribute("Id") -- a late one may come when the map is gone already
	if not id or Kit.lamp[id] or not light:IsA("Light") or not light.Parent or not light.Parent:IsA("Attachment") then
		return
	end
	local at = light.Parent
	local p = at.WorldPosition
	local d = Data.row[id] or { -- not in the list: what hangs there tells it
		kind = Kit.kind(light:GetAttribute("Kind")), brightness = light.Brightness, range = light.Range, angle = light:IsA("SpotLight") and light.Angle or 0,
		dir = light:IsA("SpotLight") and at.WorldCFrame.LookVector or nil, lit = light:GetAttribute("Lit"),
	}
	local why, zoneName = light:GetAttribute("Flag") or d.flag, d.zone or light:GetAttribute("Zone")
	local lamp = {
		id = id,
		light = light,
		at = at,
		home = at.Position,
		kind = d.kind,
		x = p.X,
		y = p.Y,
		z = p.Z,
		dir = d.dir or -Vector3.yAxis,
		color = light.Color,
		b0 = light:GetAttribute("B0") or d.brightness or 20,
		flicker = light:GetAttribute("Flicker") or d.flicker or "no",
		flag = type(why) == "string" and why ~= "" and "F_" .. string.gsub(why, "^!", "") or nil,
		never = type(why) == "string" and string.sub(why, 1, 1) == "!",
		zoneA = zoneName and zoneName ~= "" and "F_dark_" .. zoneName or nil,
		zoneB = zoneName and zoneName ~= "" and "F_dark_" .. string.lower(zoneName) or nil,
		shadow = light:GetAttribute("Shadow") or d.shadow or 0,
		broken = broken[id] or flag("F_broke_" .. id) and true or false,
		live = nil,
		born = -10,
		glow = d.glow,
		cone = light:IsA("SpotLight") and math.cos(math.rad(light.Angle / 2)) or nil,
		power = 0, -- how bright the lamp itself is, 0 to about 1.2. Glow, cone and shine read this
		zone = 0, -- its light fades with the place you are in
		want = false,
		wrote = -1,
		glass = glassOf(light, id),
		letters = lettersOf(d.sign),
		glassAt = 1,
		tv = -1,
	}
	light.Enabled = false
	light.Shadows = false
	if d.range > 60 and light.Range == 60 then -- built with the old limit of 60. The engine takes 120, and the flood needs it to reach the yard
		light.Range = d.range
	end
	reachOf(lamp, d, light)
	Kit.lamp[id] = lamp
	table.insert(Kit.lamps, lamp)
	check(lamp, Kit.t)
	run("Shine", Shine.lamp, lamp)
	run("Rain", Rain.lamp, lamp)
	run("Air", Air.lamp, lamp)
	dirty = true
end

-- without zones in the list: the nearest ones, a strong lamp counts from farther away
local near = {}
local function closer(a, b)
	if a.away ~= b.away then
		return a.away < b.away
	end
	return a.id < b.id
end
local function byDistance()
	table.clear(near)
	local e = Kit.eye
	for _, lamp in Kit.lamps do
		local x, y, z = lamp.x - e.X, lamp.y - e.Y, lamp.z - e.Z
		lamp.away = math.sqrt(x * x + y * y + z * z) - lamp.light.Range * 0.5 - (lamp.want and 4 or 0) -- one that burns stays on a little longer
		if lamp.live and lamp.away < 140 then
			table.insert(near, lamp)
		end
	end
	table.sort(near, closer)
	for i, lamp in near do
		near[i] = lamp.id
	end
	return near
end

-- which lamps burn: the first ones of the list of the place, broken ones are skipped
local function choose()
	dirty = false
	local shade = SHADOWS[level]
	for _, g in guests do
		if g.shadow and shade > 0 then
			shade -= 1
			g.casts = true
		else
			g.casts = false
		end
	end
	for _, lamp in Kit.lamps do
		lamp.want, lamp.casts = false, false
	end
	local left = ON[level]
	local least = level == 2 and 1 or 2 -- MEDIUM: only lamps with shadow 1
	for _, id in Data.boxed and (Data.zones[zone or Data.first or ""] or {}) or byDistance() do
		local lamp = Kit.lamp[id]
		if lamp and left > 0 and lamp.live then
			left -= 1
			lamp.want = true
			if shade > 0 and lamp.shadow > 0 and lamp.shadow <= least then
				shade -= 1
				lamp.casts = true
			end
		end
	end
end

local function write(o, light, b)
	if b < 0.05 then
		b = 0
	end
	if b == 0 then
		if o.wrote ~= 0 then
			o.wrote = 0
			light.Enabled = false
		end
	elseif math.abs(b - o.wrote) > o.b0 * 0.006 then
		if o.wrote <= 0 then
			light.Enabled = true
		end
		o.wrote = b
		light.Brightness = b
	end
end

local function shade(o, light, want)
	want = want and true or false
	if o.shadowOn ~= want then
		o.shadowOn = want
		light.Shadows = want
	end
end

local function glass(lamp)
	local v = math.min(1, lamp.power)
	if math.abs(v - lamp.glassAt) < 0.03 and (v > 0) == (lamp.glassAt > 0) then
		return
	end
	lamp.glassAt = v
	for _, w in lamp.letters do -- only the N goes out, a broken sign is dark
		w.label.TextColor3 = (v <= 0 or w.n and v < 0.95) and DARK or w.color
	end
	for _, g in lamp.glass do
		if lamp.kind == "neon" and v > 0 then -- the sign: only its letter N goes out
			g.part.Color = g.letter == "N" and v < 0.95 and GLASS or g.color
		else
			g.part.Color = GLASS:Lerp(g.color, v)
			if lamp.broken then
				put(g.part, "Material", Enum.Material.Glass)
			end
		end
	end
end

local lit = 0 -- lamps that burn
local function stepLamps(dt)
	local t = Kit.t
	local room = ON[level] + 3 - lit -- old and new lamps cross, but never too many at once
	lit = 0
	local off = true -- one light per frame may be switched off, that keeps it smooth
	for _, lamp in Kit.lamps do
		local light = lamp.light
		local live = lamp.live
		if live and not light.Parent then
			check(lamp, t)
			live = false
		end
		lamp.power = live and Flicker.at(lamp.flicker, t) * (t - lamp.born < 1.2 and Flicker.strike(lamp.kind, t - lamp.born) or 1) or 0
		glass(lamp)
		local target = lamp.want and live and not (film and film.lamps) and 1 or 0
		if film and film.lamps or lamp.broken or not live then -- no power: dark in this picture, not in a third of a second
			lamp.zone = target
		elseif target == 0 or lamp.zone > 0 or room > 0 then
			if target == 1 and lamp.zone == 0 then
				room -= 1
			end
			lamp.zone = Kit.toward(lamp.zone, target, dt / FADE)
		end
		local b = lamp.b0 * lamp.power * lamp.zone
		if b < 0.05 and lamp.wrote > 0 and target == 0 and not film and not lamp.broken then
			if off then
				off = false
			else
				b = 0.06 -- next frame
			end
		end
		if lamp.zone > 0 or lamp.wrote ~= 0 then
			write(lamp, light, b)
			shade(lamp, light, lamp.casts and lamp.zone > 0)
			if lamp.flicker == "tv" and math.abs(lamp.power - lamp.tv) > 0.01 then
				lamp.tv = lamp.power
				light.Color = TV0:Lerp(TV1, math.clamp((lamp.power - 0.5) / 0.7, 0, 1))
			elseif lamp.flicker == "fire" and level >= 3 and lamp.zone > 0 then
				lamp.at.Position = lamp.home + Vector3.new(math.noise(t * 3.1, 1.5), math.noise(t * 2.7, 4.5), math.noise(t * 3.4, 8.5)) * 0.3
			end
		end
		if lamp.zone > 0 or lamp.wrote > 0 then
			lit += 1
		end
	end
	for _, g in guests do
		for _, o in g.rows do
			o.b0 = o.light:GetAttribute("B0") or o.b0
			write(o, o.light, o.b0)
			shade(o, o.light, g.casts and o == g.rows[1])
		end
	end
	if film and film.lamps then
		local left = SHADOWS[level]
		for i, o in film.lamps do
			o.b0 = o.light:GetAttribute("B0") or o.b0
			write(o, o.light, i <= math.max(9, ON[level]) and o.b0 or 0)
			local s = left > 0 and (o.light:GetAttribute("Shadow") or 1) > 0
			shade(o, o.light, s)
			if s then
				left -= 1
			end
		end
	end
end

local function rowsOf(list)
	local rows = {}
	for _, light in list do
		table.insert(rows, { light = light, b0 = light:GetAttribute("B0") or light.Brightness, wrote = -1 })
	end
	return rows
end

local function switchOff(rows)
	for _, o in rows do
		if o.light.Parent then
			o.light.Enabled = false
		end
	end
end

----------------------------------------------------------------- light on your own hands
-- No lamp of a map is made for what is held right in front of the eye: at night gun and hands were one black lump. A very small lamp without a shadow goes along, left over the hands and a little in front of the eye.
-- It reaches 3.5 studs: hands and gun, not the floor (crouched neither) and no wall that is farther than an arm. The darker the place, the more of it, under a lamp half; by day it is out. A little of its colour comes from the strongest lamp around.
local HAND = { at = Vector3.new(-0.75, 0.72, -0.85), range = 3.5, most = 0.34, plain = rgb(255, 238, 218), enough = 0.5 }
local hand = nil -- { light, at, now, goal, askAt }
local wallAhead = RaycastParams.new()
wallAhead.FilterType = Enum.RaycastFilterType.Exclude
wallAhead.RespectCanCollide = true

local function square(c)
	return 0.34 * c.R * c.R + 0.55 * c.G * c.G + 0.11 * c.B * c.B
end

local function handLight()
	local a = Kit.attach()
	a.Name = "Hands"
	hand = { at = a, now = 0, goal = 0, askAt = 0, light = Kit.make("PointLight", { Range = HAND.range, Color = HAND.plain, Brightness = 0, Enabled = false, Shadows = false }, a) }
end

-- how light it is where the eye is, in the sum the engine works with: dark street 0.1, under a lamp 1, day 1.5
local function lightHere()
	local e = Kit.eye
	local sum = square(Lighting.Ambient) + 0.5 * math.max(0, square(Lighting.OutdoorAmbient) - square(Lighting.Ambient)) + (daylight() and 0.25 or 0.12) * Lighting.Brightness
	local best, much = nil, 0.02
	for _, lamp in Kit.lamps do
		if lamp.wrote > 0 then
			local x, y, z = e.X - lamp.x, e.Y - lamp.y, e.Z - lamp.z
			local d = math.sqrt(x * x + y * y + z * z)
			local range = lamp.light.Range
			if d < range then
				local k = lamp.wrote * square(lamp.color) * math.min(1, (range - d) / (range * 0.3))
				if lamp.cone then -- a spot light: only inside its cone
					local c = (x * lamp.dir.X + y * lamp.dir.Y + z * lamp.dir.Z) / math.max(d, 0.1)
					local in_ = math.clamp((c - lamp.cone) / (1 - lamp.cone), 0, 1)
					k *= in_ * in_
				end
				sum += k * 0.5
				if k > much then
					best, much = lamp, k
				end
			end
		end
	end
	return sum, best
end

local function stepHand(dt)
	local camera = workspace.CurrentCamera
	if Kit.t >= hand.askAt then
		hand.askAt = Kit.t + 0.2
		hand.goal = 0
		if not (film and film.lamps) and camera:FindFirstChildWhichIsA("BasePart", true) then -- hands hang on the camera
			local here, lamp = lightHere()
			hand.goal = HAND.most * Graphics.hands * math.clamp(1 - here / HAND.enough, daylight() and 0 or 0.5, 1)
			local player = game:GetService("Players").LocalPlayer
			wallAhead.FilterDescendantsInstances = { camera, player and player.Character or camera }
			local hit = hand.goal > 0 and workspace:Raycast(Kit.eye, Kit.look * 3.6, wallAhead)
			if hit then -- close to a wall it would be a spot on the wall
				hand.goal *= math.clamp((hit.Distance - 0.8) / 2.8, 0.2, 1)
			end
			local c = lamp and HAND.plain:Lerp(lamp.color, 0.2) or HAND.plain
			hand.color = (hand.color or c):Lerp(c, 0.35)
			hand.light.Color = hand.color
		end
	end
	hand.now = Kit.toward(hand.now, hand.goal, dt * 1.2)
	local on = hand.now > 0.01
	if on ~= hand.on then
		hand.on = on
		hand.light.Enabled = on
	end
	if on then
		hand.at.Position = Kit.cframe * HAND.at
		if math.abs(hand.now - (hand.wrote or 0)) > 0.004 then
			hand.wrote = hand.now
			hand.light.Brightness = hand.now
		end
	end
end

----------------------------------------------------------------- small things that only strong phones show
local function wanted(model)
	if Tags:HasTag(model, "Q3") then
		return level >= 3
	end
	return level >= 2
end

local function show(model, on)
	if on and hidden[model] then
		local home = hidden[model]
		hidden[model] = nil
		if home.Parent then
			model.Parent = home
		else
			model:Destroy()
		end
	elseif not on and not hidden[model] and model.Parent then
		hidden[model] = model.Parent
		model.Parent = nil
	end
end

local function small(now)
	table.clear(queue)
	local list = {}
	for _, tag in { "Q3", "Q2" } do
		for _, m in Tags:GetTagged(tag) do
			if map and m:IsDescendantOf(map) then
				table.insert(list, m)
			end
		end
	end
	for m in hidden do
		table.insert(list, m)
	end
	for _, m in list do
		if wanted(m) ~= (hidden[m] == nil) then
			if now then
				show(m, wanted(m))
			else
				table.insert(queue, m)
			end
		end
	end
end

local function work() -- at most a thousandth of a second per frame
	local t0 = os.clock()
	while #queue > 0 and os.clock() - t0 < 0.001 do
		local m = table.remove(queue)
		show(m, wanted(m))
	end
end

-- emitters that the map brought itself: tag Fx, attribute Rate
local function emitters()
	for _, e in Tags:GetTagged("Fx") do
		if map and e:IsDescendantOf(map) and e:IsA("ParticleEmitter") then
			if e:GetAttribute("Rate") == nil then
				e:SetAttribute("Rate", e.Rate)
			end
			e.Rate = e:GetAttribute("Rate") * SHARE[level]
		end
	end
end

----------------------------------------------------------------- levels
-- hard = everything at once, only behind black or from the settings. Else shadows of the moon stay until the next cut
local function setLevel(n, hard)
	level = n
	Kit.level, Kit.share = n, SHARE[n]
	dirty = true
	if hard then
		shadows = n >= 2
	end
	if map then
		applyLook()
		emitters()
		small(hard)
	end
	if judge then
		judge.level = n
		judge:rest(2)
	end
	for _, fn in listeners do
		task.spawn(fn, n)
	end
end

function Graphics.level()
	return level
end

function Graphics.mode()
	return mode
end

function Graphics.set(v)
	mode = v
	if v == "auto" then
		judge = Judge.new(level, false)
		judge:rest(4)
	else
		judge = nil
		setLevel(math.clamp(math.floor(v), 0, 3), true)
	end
end

function Graphics.changed(fn)
	table.insert(listeners, fn)
	return function()
		local i = table.find(listeners, fn)
		if i then
			table.remove(listeners, i)
		end
	end
end

-- behind the loading screen: looks at the test places and picks the level. Waits about two seconds
function Graphics.pick(over) -- over = function: true = it took too long, he plays already: hands off his camera
	if not map then
		return level
	end
	local camera = workspace.CurrentCamera
	local kind, place = camera.CameraType, camera.CFrame
	local spots = {}
	for _, s in Data.tour do
		if s[2] and Data.cams[s[1]] then
			table.insert(spots, Data.cams[s[1]])
		end
	end
	if #spots == 0 then -- no tour in the list: three of its cameras, else where he stands
		for _, cf in Data.cams do
			if #spots < 3 then
				table.insert(spots, cf)
			end
		end
		if #spots == 0 then
			table.insert(spots, place)
		end
	end
	camera.CameraType = Enum.CameraType.Scriptable
	local n, _, held = Judge.pick(function(l)
		setLevel(l, true)
		local times = {}
		for _, cf in spots do
			for i = 1, 22 do
				if over and over() then
					table.insert(times, 1 / 30)
					break
				end
				camera.CFrame = cf
				local dt = RunService.RenderStepped:Wait()
				if i > 4 then
					table.insert(times, dt)
				end
			end
		end
		return times
	end)
	if not (over and over()) then
		camera.CameraType, camera.CFrame = kind, place
	end
	mode = "auto"
	setLevel(n, true)
	judge = Judge.new(n, held)
	judge:rest(4)
	return n
end

----------------------------------------------------------------- for others
function Graphics.rain(v, seconds)
	Rain.set(v, seconds)
end

-- film: other look and other lamps, nil = the map again. Both in the same picture
function Graphics.scene(newLook, lamps)
	if film and film.lamps then
		switchOff(film.lamps)
	end
	film = (newLook or lamps) and { look = newLook, lamps = lamps and rowsOf(lamps) } or nil
	dirty = true
	shadows = level >= 2
	if map then
		applyLook()
	end
	if judge then
		judge:rest(2)
	end
end

-- lamps that come and go: a flashlight, a passing car. o.shadow = takes the last shadow, o.shine = fields for Shine.add
function Graphics.guest(id, list, o)
	for i, g in guests do
		if g.id == id then
			switchOff(g.rows)
			if g.shine then
				Shine.remove("guest" .. id)
			end
			table.remove(guests, i)
			break
		end
	end
	dirty = true
	if not list then
		return
	end
	o = o or {}
	if #guests >= 3 then -- the oldest gives way
		Graphics.guest(guests[1].id, nil)
	end
	local g = { id = id, rows = rowsOf(list), shadow = o.shadow, shine = o.shine, casts = false }
	if not map then -- the empty ground: nobody steps the lamps there
		for _, r in g.rows do
			r.light.Brightness, r.light.Enabled = r.b0, true
		end
	end
	table.insert(guests, g)
	if o.shine then
		local f = type(o.shine) == "table" and table.clone(o.shine) or {}
		f.light = f.light or list[1]
		Shine.add("guest" .. id, f)
	end
end

-- lightning. Two peaks, never two flashes in one second
function Graphics.flash(strength)
	if not flash or os.clock() - flash.at > 1 then
		flash = { at = os.clock(), k = math.clamp(strength or 1, 0, 1) }
	end
end

-- no lamp makes you visible here
function Graphics.dark(p)
	if not map or daylight() then
		return false
	end
	for _, lamp in Kit.lamps do
		if lamp.live and lamp.far > 0 then
			local dx, dy, dz = p.X - lamp.x, p.Y - lamp.y, p.Z - lamp.z
			if lamp.beam then
				local d = math.sqrt(dx * dx + dy * dy + dz * dz)
				if d < lamp.far and (dx * lamp.dir.X + dy * lamp.dir.Y + dz * lamp.dir.Z) / math.max(d, 0.01) > lamp.beam then
					return false
				end
			elseif dy < 2 and dy > -lamp.light.Range and dx * dx + dz * dz < lamp.far * lamp.far then -- not on the roof over it
				return false
			end
		end
	end
	return true
end

-- a lamp that was shot. The map's flag broke_<Id> does the same
function Graphics.broke(id)
	broken[id] = true
	local lamp = Kit.lamp[id]
	if lamp then
		lamp.broken = true
		lamp.glassAt = 2
		check(lamp, Kit.t)
		dirty = true
	end
end

----------------------------------------------------------------- the frame
local function peak(t, soft)
	if soft then
		return t < 0.45 and math.sin(t / 0.45 * math.pi) * 0.5 or 0
	elseif t < 0.08 then
		return 1
	elseif t < 0.13 then
		return 0.1
	elseif t < 0.25 then
		return 0.75
	end
	return math.max(0, 0.75 * (1 - (t - 0.25) / 0.3))
end

local BLUE = rgb(170, 186, 220)
local function stepFlash()
	local t = os.clock() - flash.at
	local a, o, b = dimmed("Ambient"), dimmed("OutdoorAmbient"), dimmed("Brightness")
	local v = peak(t, Graphics.softFlash) * flash.k
	Lighting.Ambient = a:Lerp(BLUE, v * 0.45)
	Lighting.OutdoorAmbient = o:Lerp(BLUE, v * 0.75)
	Lighting.Brightness = b + 1.6 * v
	if t > 0.6 then
		flash = nil
	end
end

-- another script (the old map loader, the gun tuner) wrote its own light: put ours back
local function guard()
	if Kit.t < earlyTill then -- the loader's own haze and colours arrive a moment after the map: they would count twice
		park()
	end
	if fights > 8 or flash then
		return
	end
	local want = sunAt and not hour and not (film and film.look and film.look.ClockTime) and sunAt[1] or field("ClockTime")
	local ambient = dimmed("Ambient")
	local now = Lighting.Ambient
	if math.abs(Lighting.ClockTime - want) > 0.02 or math.abs(now.R - ambient.R) + math.abs(now.B - ambient.B) > 0.02 then
		fights += 1
		if fights > 8 then
			warn("[Look] another script keeps writing Lighting, the map look gives up")
			return
		end
		park()
		applyLook()
	end
end

local nearAt = 0 -- lamps by distance: asked twice a second
local function lampsAndSky(dt)
	local at = Kit.eye
	local z = Kit.zone(at.X, at.Y, at.Z)
	if z and z ~= zone then
		zone, dirty = z, true
	end
	if not Data.boxed and Kit.t >= nearAt then
		nearAt, dirty = Kit.t + 0.5, true
	end
	if dirty then
		choose()
	end
	stepLamps(dt)
	if flash then
		stepFlash()
	end
	if #queue > 0 then
		work()
	end
	if Kit.t >= checkAt then
		checkAt = Kit.t + 1
		guard()
	end
end

local function stepOwn()
	own.step(Kit.t, Kit.eye, level)
end

local function step(dt)
	local camera = workspace.CurrentCamera
	if not camera or not map then
		return
	end
	local real = dt
	dt = math.min(dt, 0.1)
	local cf = camera.CFrame
	local r = cf.RightVector
	local flat = math.sqrt(r.X * r.X + r.Z * r.Z)
	Kit.t = os.clock()
	Kit.cframe, Kit.eye, Kit.look, Kit.up = cf, cf.Position, cf.LookVector, cf.UpVector
	if flat > 0.01 then
		Kit.side = Vector3.new(r.X / flat, 0, r.Z / flat)
		Kit.front = Vector3.new(r.Z / flat, 0, -r.X / flat)
	end
	run("Graphics", lampsAndSky, dt)
	run("Hands", stepHand, dt)
	run("Shine", Shine.step, dt)
	run("Rain", Rain.step, dt)
	run("Air", Air.step, dt)
	if own and own.step then
		run("Map", stepOwn)
	end
	if judge and not film then
		local phase = workspace:GetAttribute("Phase")
		if phase == nil or phase == "play" then
			local n = judge:frame(real)
			if n then
				setLevel(n, false)
			end
		end
	end
end

----------------------------------------------------------------- map comes, map goes
local function stop()
	RunService:UnbindFromRenderStep(STEP)
	if own and own.stop then
		pcall(own.stop)
	end
	own = nil
	for _, c in links do
		c:Disconnect()
	end
	table.clear(links)
	if film and film.lamps then
		switchOff(film.lamps)
	end
	for _, g in guests do
		switchOff(g.rows)
	end
	film, flash = nil, nil
	table.clear(guests)
	Shine.stop()
	Rain.stop()
	Air.stop()
	Kit.close()
	local stays = map.Parent ~= nil
	for _, lamp in Kit.lamps do
		if stays and lamp.light.Parent then
			lamp.light.Enabled = false
			lamp.at.Position = lamp.home
			for _, g in lamp.glass do
				g.part.Color = g.color
				g.part.Material = g.material
			end
			for _, w in lamp.letters do
				w.label.TextColor3 = w.color
			end
		end
	end
	table.clear(Kit.lamps)
	table.clear(Kit.lamp)
	table.clear(queue)
	table.clear(broken)
	for m, home in hidden do
		if stays and home.Parent then
			m.Parent = home
		else
			m:Destroy()
		end
	end
	table.clear(hidden)
	for _, i in effects do
		i:Destroy()
	end
	table.clear(effects)
	for k, v in saved do
		put(Lighting, k, v)
	end
	for _, i in parked do
		pcall(function()
			i.Parent = Lighting
		end)
	end
	table.clear(parked)
	table.clear(parts)
	map, zone, hour, sunAt, hand, Kit.map = nil, nil, nil, nil, nil, nil
end

-- day or night, when nobody says it: the strength of the sun tells it
local function isDay()
	if Data.day ~= nil then
		return Data.day
	end
	local b = Data.look.Brightness or map:GetAttribute("Brightness")
	if b then
		return b >= 1.5
	end
	local c = Data.look.ClockTime or map:GetAttribute("ClockTime")
	return c ~= nil and c ~= 10 and c > 6.5 and c < 17.5
end

-- the look of this map from now on, nil = as it was before
function Graphics.look(new)
	local same = new ~= nil and new == map
	local filmNow, guestsNow, flashNow = film, table.clone(guests), flash -- the map came in pieces and we begin once more: what others brought along stays
	if map then
		stop()
	end
	if not same then
		Rain.forget()
	end
	Data = Kit.load(new)
	if not new then
		return
	end
	map, Kit.map = new, new
	look = isDay() and DAY or NIGHT
	hour = Data.times[new:GetAttribute("F_time") or ""]
	saved = {}
	for _, k in WRITES do
		pcall(function()
			saved[k] = Lighting[k]
		end)
	end
	park()
	sun()
	Kit.open() -- before the sky is made: it also clears what is left of last time
	handLight()
	makeEffects()
	shadows = level >= 2
	Kit.level, Kit.share = level, SHARE[level]
	if same then
		film, flash = filmNow, flashNow
		for _, r in film and film.lamps or {} do
			r.wrote, r.shadowOn = -1, nil
		end
	end
	applyLook()
	for _, i in effects do
		i.Parent = Lighting
	end
	Kit.t = os.clock()
	fights, checkAt, earlyTill, nearAt = 0, Kit.t + 0.5, Kit.t + 15, 0
	local camera = workspace.CurrentCamera
	if camera then
		Kit.eye = camera.CFrame.Position
	end
	Rain.base(hour and hour.rain or Data.rain)
	run("Shine", Shine.start)
	run("Rain", Rain.start)
	run("Air", Air.start)
	for _, i in map:GetDescendants() do
		if i:IsA("Light") then
			addLamp(i)
		end
	end
	if same then
		for _, g in guestsNow do
			table.insert(guests, g)
			for _, r in g.rows do
				r.wrote, r.shadowOn = -1, nil
			end
			if g.shine and g.rows[1] then
				local f = type(g.shine) == "table" and table.clone(g.shine) or {}
				f.light = f.light or g.rows[1].light
				Shine.add("guest" .. g.id, f)
			end
		end
	end
	table.insert(links, map.DescendantAdded:Connect(function(i) -- the map may still be arriving
		if i:IsA("Light") then
			task.defer(addLamp, i)
		end
	end))
	table.insert(links, map.AttributeChanged:Connect(function(name)
		if string.sub(name, 1, 2) ~= "F_" then
			return
		elseif name == "F_time" then
			clock()
			return
		elseif string.sub(name, 1, 8) == "F_broke_" then
			local lamp = Kit.lamp[string.sub(name, 9)]
			if lamp then
				lamp.broken = map:GetAttribute(name) and true or false
				lamp.glassAt = 2
				if not lamp.broken then
					broken[lamp.id] = nil
					for _, g in lamp.glass do
						g.part.Material = g.material
					end
				end
			end
		end
		for _, lamp in Kit.lamps do
			check(lamp, Kit.t)
		end
	end))
	emitters()
	small(true)
	own = type(Data.raw.start) == "function" and Data.raw or nil
	if own then
		run("Map", own.start, map)
	end
	if mode == "auto" and not judge then
		judge = Judge.new(level, false)
	end
	if judge then
		judge:rest(8) -- loading still stutters
	end
	RunService:BindToRenderStep(STEP, 205, step)
end

return Graphics
