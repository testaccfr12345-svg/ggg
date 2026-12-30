-- THE HIT: the air of a place (ReplicatedStorage.City, client): rain, town, water, wind, the small machines of a map and what is heard from far away. Starts by itself when a map stands in the world.
--
-- For whoever builds a map (nothing else to do, City finds it):
--   a part or attachment with the attribute Noise = name of a loop ("spot_neon", "spot_water" .. audio/SOUNDS.md) keeps sounding there. Name of a short sound ("drip", "sign_knock"): now and then, attribute Every = seconds or NumberRange
--       more attributes: Loud = times · Lamp = id of a lamp (silent when it is out) · Flag = "power" (only while that flag is set) or "-radio1" (only until it is set) · Rain = true (follows the rain) · In = true (is in a room, never dull)
--   an invisible part with the attribute Room = name of a room below: while your head is in it the place sounds like that. The smallest one counts. A map without rooms: a roof over your head is enough
--   tubes, neon signs and fires of RS.Look.<Map> hum by themselves
-- City.start(map) City.stop()
-- City.rainTo(0..1, seconds)                  the rain, together with Graphics.rain
-- City.thunder(n, near)                       the clap, 1.3 s after the flash. n = 1..3 which one. near = right above (Map_M6 by itself)
-- City.broke(id) City.fixed()                 a lamp is out, all are whole again · City.off(name, true) every place with that sound is silent
-- City.shot = true                            somebody has fired: no siren any more, nobody comes
-- City.rain 0..1 · City.room name of the room you are in · City.inside 0..1 · City.wet 0..1 how wet the ground sounds where you stand (Steps)
local RS = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local SoundService = game:GetService("SoundService")
local Terrain = workspace.Terrain
local D = require(RS:WaitForChild("SoundData"))
local Mix = require(RS:WaitForChild("Mix"))
local Start = require(RS:WaitForChild("Start"))
local G = Mix.G
local V3 = Vector3.new

local City = { rain = 0, room = "street", inside = 0, wet = 0, shot = false }
local function lin(db)
	return 10 ^ (db / 20)
end

-- ===== rooms: rain = beds of the weather in dB, town = the world outside in dB, own = beds of the room itself, dull = dB of the highs that do not come in =====
local ROOM = {
	street = { rain = { bed_rain_street = 0 }, town = 0 },
	alley = { rain = { bed_rain_alley = 0 }, town = -5 },
	corner = { rain = { bed_rain_alley = -2, bed_rain_street = -7 }, town = -4 },
	yard = { rain = { bed_rain_street = -1, bed_rain_alley = -8 }, town = -1 },
	awning = { rain = { bed_rain_street = -3 }, town = 0 },
	passage = { rain = { bed_rain_alley = -9 }, town = -9, dull = -8 },
	tinroof = { rain = { bed_rain_roof = 0, bed_rain_street = -8 }, town = -4 }, -- open at the sides
	roof = { rain = { bed_rain_street = 0 }, town = 0 }, -- on top of a house
	quay = { rain = { bed_rain_street = 0 }, town = 1 },
	garden = { rain = { bed_rain_street = 0 }, town = 0 },
	room = { rain = { bed_rain_in = 0 }, town = -16, own = { bed_house = 0 }, dull = -14, wet = 0 },
	shop = { rain = { bed_rain_in = 0 }, town = -14, dull = -14, wet = 0 }, -- a burnt house: it lives by its drops
	office = { rain = { bed_rain_in = -4 }, town = -18, own = { bed_house = -2 }, dull = -16, wet = 0 },
	hall = { rain = { bed_rain_roof = -5 }, town = -13, own = { bed_hall = 0 }, dull = -12, wet = 0 }, -- a big warehouse
	cellar = { town = -28, own = { bed_house = -5 }, dull = -24, wet = 0 },
	garage = { rain = { bed_rain_in = -12 }, town = -18, own = { bed_garage = 0 }, dull = -16, wet = 0 },
	ramp = { rain = { bed_rain_street = -6 }, town = -7, own = { bed_garage = -8 }, dull = -5, wet = 0.5 },
	church = { rain = { bed_rain_in = -3 }, town = -22, own = { bed_church = 0 }, dull = -16, wet = 0 },
	van = { rain = { bed_rain_in = -4 }, town = -22, own = { bed_van = 0 }, dull = -12, wet = 0 },
}

-- ===== maps: out / into = room without and with a roof over your head, town = its beds, low and beat = what gets louder when it gets tense: real machines and wind of that place =====
-- far = { sound, weight, where it comes from (world) or dir (from you), most times }
local ALLEY = { -- Mission 1 and the shop lie in the same street
	{ "far_car", 4, at = V3(70, 0, -30) }, { "far_dog", 3, at = V3(-90, 25, 190) }, 
	{ "far_plane", 1, at = V3(20, 300, 60), most = 1 }, { "far_train", 1, at = V3(-260, 20, -30), most = 2 }, { "far_siren", 1, at = V3(240, 30, -120), most = 1, quiet = true },
}
local MAP = {
	Map_M1 = { out = "street", into = "room", town = { bed_city = -14 }, low = "tone_mains", beat = "tone_train", far = ALLEY, -- the goods train on the bridge at the end of the street
		rooms = { -- x0 x1 z0 z1, first one wins
			{ "shop", 10, 30, -86, -60.6 }, { "room", -5, 12, 60.5, 78 }, { "tinroof", 29.5, 46.5, 146, 159.2 }, { "awning", 9.5, 30.5, -60, -53 }, { "passage", 13, 27, 74, 94 },
			{ "street", -140, 140, -60.6, 0 }, { "alley", -7, 7, 0, 39.6 }, { "corner", -7, 27, 39.6, 66 }, { "alley", 27, 57, 40, 110 }, { "corner", 13, 27, 66, 116 }, { "yard", -15, 130, 110, 175 },
		},
		places = { -- sound, x, y, z, rain, lamp or flag
			{ "spot_canvas", 20, 9, -55.5, true }, { "spot_gutter", 29.6, 1, -59.3, true }, { "spot_drain", -22, -0.5, -15.6, true }, { "spot_drain", 44, -0.5, -44.4, true },
			{ "spot_canvas", -14, 3, -19.6, true }, { "spot_canvas", 50, 3, -40.4, true }, { "spot_metal", 34, 3, -19.4, true }, { "spot_neon", -4.4, 15, 0.4, lamp = "N1" },
			{ "spot_mains", 33, 10.6, -1.4, lamp = "W1" }, { "spot_steam", 2, -0.5, -28 }, { "spot_steam", 65, 9.2, -38.5 }, { "spot_fan", -6.5, 6.5, 30 }, { "spot_steam", 6.8, 3.2, 20.6 },
			{ "spot_trickle", 2.7, 1, 20, true }, { "spot_trickle", -2.7, 1, 36, true }, { "spot_metal", 4.7, 3, 10, true }, { "spot_mains", 5.2, 9.3, 25, lamp = "A2" },
			{ "spot_gutter", -6.4, 1, 41.2, true }, { "spot_metal", -3.7, 4, 53, true }, { "spot_mains", 25.6, 8.9, 55, lamp = "K2" }, { "spot_steam", 17, 0, 57.4 }, { "spot_trickle", 8, 1, 59.6, true },
			{ "spot_radio", 11, 4.4, 70, flag = "-radio1", inside = true }, { "spot_mains", 20, 14.2, 79, lamp = "P1" }, { "spot_mains", 20, 14.2, 90, lamp = "P2" }, { "spot_steam", 26.2, 12.6, 84 },
			{ "spot_trickle", 20, 5, 73.5, true }, { "spot_trickle", 20, 5, 94.5, true }, { "spot_gutter", 56.3, 1, 88, true }, { "spot_metal", 54.6, 3, 62, true }, { "spot_mains", 48.8, 8.9, 75, lamp = "G1" },
			{ "spot_steam", 47.3, 5, 101 }, { "spot_roof", 38, 9, 146.1, true }, { "spot_fire", 38, 3.4, 149 }, { "spot_radio", 35, 1.7, 154, flag = "-radio2" }, { "spot_metal", 47, 10, 121, true },
			{ "spot_canvas", 52.8, 3, 129.4, true }, { "spot_metal", 7, 4, 146, true }, { "spot_gutter", 3.7, 1, 126.5, true }, { "spot_steam", 20, 0, 148 },
			{ "drip", 16, 4, 78, every = { 3, 9 } }, { "drip", 23, 4, 86, every = { 3, 9 } }, { "drip", 18, 4, 92, every = { 3, 9 } }, { "drip", 54, 0, 66, every = { 2, 6 } }, { "drip", 52, 0, 81, every = { 2, 6 } },
			{ "drip", 18, 0, -70, every = { 3, 8 }, inside = true }, { "drip", 24, 0, -78, every = { 4, 10 }, inside = true },
		},
	},
	Map_Hideout = { out = "street", into = "shop", town = { bed_city = -14 }, low = "tone_mains", beat = "tone_train", more = {
			{ "spot_clock", 12, 3, -78, inside = true, loud = 0.6 }, { "spot_laptop", 26, 4, -77, flag = "herThings", inside = true }, { "keys_laptop", 26, 4, -77, flag = "herThings", every = { 5, 16 }, inside = true, loud = 0.6 },
			{ "spot_fridge", -16, 2, 18, inside = true }, { "spot_fan", -20, 8, 6, inside = true, loud = 0.35 }, { "spot_neon", -22, 9, 0, loud = 0.8 }, { "spot_gutter", 29.6, 1, -59.3, rain = true }, { "spot_drain", -22, -0.5, -15.6, rain = true }, { "spot_canvas", 20, 9, -55.5, rain = true },
		}, -- your own street, with a church somewhere behind it
		far = { { "far_car", 3, dir = V3(1, 0, -0.4) }, { "far_dog", 3, dir = V3(-0.5, 0.1, 1) }, { "far_bell", 2, dir = V3(0.3, 0.2, 1), most = 2 }, { "far_train", 1, dir = V3(-1, 0.1, 0), most = 1 }, } },
	Map_M2 = { out = "quay", into = "hall", town = { bed_harbour = 0, bed_city = -7 }, low = "tone_ship", beat = "tone_screw", more = {
			{ "spot_water", -22, -4, -80 }, { "spot_water", 64, -4, -80 }, { "spot_pontoon", 8, -4, -80 }, { "spot_pump", -112, -2, -84 }, { "spot_chain", 24, 12, -70, loud = 0.8 }, { "spot_mains", 8, 9, -45 }, { "spot_mains", -24, 4, 46 },
			{ "spot_gutter", -43, 1, -58, rain = true }, { "spot_drain", 0, -0.5, -54, rain = true }, { "spot_metal", 51, 8, -71, rain = true }, { "spot_metal", -29, 8, -70, rain = true }, { "spot_camera", 27, 13, -29, inside = true },
			{ "spot_clock", 35, 25, -38, inside = true }, { "drip", -14, 1, 2, every = { 4, 11 }, inside = true }, { "drip", 10, 1, 22, every = { 5, 12 }, inside = true }, { "wood_creak", -9, 6, 20, every = { 20, 45 }, inside = true },
			{ "spot_timer", 21.6, 19.9, 23.8, flag = "charge1", loud = 0.7, inside = true }, { "spot_timer", 30.4, 19.9, 28, flag = "charge2", loud = 0.7, inside = true }, { "spot_timer", 24.2, 19.9, 34, flag = "charge3", loud = 0.7, inside = true },
		}, -- a ship lies there with its engine on
		far = { { "far_horn", 3, dir = V3(-0.6, 0, 1), most = 3 }, { "far_dog", 2, dir = V3(1, 0.1, -0.4) }, { "far_train", 1, dir = V3(1, 0, 0.3), most = 1 }, { "far_chain", 3, dir = V3(-1, 0.2, 0.2) } } },
	Map_M3 = { out = "roof", into = "room", town = { bed_day = 0, bed_square = -5 }, low = "tone_mains", beat = "tone_mast", more = { { "spot_dryer", 38, 38, 98 } }, -- wind in the cables, a rope beats on its mast. No far bell here: the bell is a part of the mission
		far = { { "far_wings", 4, dir = V3(1, 0.3, 0.5) }, { "far_dog", 2, dir = V3(-1, -0.2, 0.7) }, { "far_plane", 1, dir = V3(0, 1, 0.2), most = 1 }, } },
	Map_M4 = { out = "garage", town = { bed_city = -14 }, low = "tone_fan", beat = "tone_blades", far = { { "far_siren", 1, dir = V3(1, 0, 0), most = 1, quiet = true }, { "far_drop", 4, dir = V3(-1, 0.5, 0.4) }, { "far_train", 1, dir = V3(0, 0, 1), most = 1 } } }, -- the big fan of the garage
	Map_M4b = { out = "van", town = { bed_city = -14 } }, -- the engine of the van is loud enough
	Map_Church = { out = "church", into = "church", town = { bed_city = -14 }, low = "tone_mains", far = { { "far_dog", 1, dir = V3(-1, 0, 1), most = 1 } } },
	Map_M5 = { out = "street", into = "room", town = { bed_city = -14 }, low = "tone_hum", beat = "tone_press", more = {
			{ "spot_counter", 2, 8, -17, flag = "-counted", inside = true }, { "spot_press", -5, 9, -44, flag = "press", inside = true }, { "spot_ac", 5, 20, -20 }, { "spot_fan", -17, 19, -6 }, { "spot_mains", 7, 10, -25, flag = "-dark_house", inside = true },
			{ "spot_camera", -23, 15, -44, flag = "-hack_cam1", inside = true }, { "spot_camera", -26, 15, -68, flag = "-hack_cam2", inside = true }, { "spot_clock", 2, 13, -24, inside = true }, { "spot_alarm", 12, 16, -26, flag = "alarm", loud = 0.3, inside = true },
			{ "spot_gutter", 19, 1, 2, rain = true }, { "spot_gutter", -21, 6, 1, rain = true }, { "spot_drain", 24, -0.5, 14, rain = true }, { "spot_metal", -17, 18, -6, rain = true }, { "drip", -12, 7, -50, every = { 5, 12 }, inside = true },
		}, -- the old printing press
		far = { { "far_car", 3, dir = V3(1, 0, 0) }, { "far_dog", 3, dir = V3(-1, 0.1, 0.4) }, { "far_siren", 1, dir = V3(0, 0, -1), most = 1, quiet = true }, { "far_train", 1, dir = V3(-1, 0, -1), most = 1 } } },
	Map_M6 = { out = "garden", into = "room", town = { bed_city = -14 }, storm = true, low = "tone_mains", beat = "tone_shutter", more = { { "clock_strike", 24, 8, -25, every = { 70, 130 }, inside = true, loud = 0.8 }, { "spot_clock", -27, 15, -62, inside = true, loud = 0.7 }, { "spot_clock", 51, 18, -62, inside = true, loud = 0.7 } }, -- a shutter of the house beats in the storm
		far = { { "far_dog", 1, dir = V3(-1, 0, 0.6), most = 1 } } },
}
local PLAIN = { out = "street", into = "room", town = { bed_city = -14 }, low = "tone_mains", far = {} }
local STORM = {} -- the owner does not like wind (29 Dec 2026): also in a storm only the rain is heard. No gusts, no wind beds anywhere, the air of the town very low
local HUM = { tube = "spot_tube", neon = "spot_neon", fire = "spot_fire" } -- kinds of lamps that are heard

-- ===== what runs =====
local map, plan
local rainGoal, rainStep = 0, 1
local beds, places, drops, rooms, broken, off = {}, {}, {}, {}, {}, {}
local boxes -- of the plan
local far, clap
local MOST = 8 -- small sounds at the same time, 5 on a weak phone
local function carry(d, near, reach) -- what is left of a sound at that distance (InverseTapered)
	return d <= near and 1 or d >= reach and 0 or math.min(near / d, ((reach - d) / (reach - near)) ^ 2)
end
local function bed(name) -- its player, made when it is needed for the first time
	local b = beds[name]
	if b == nil then
		local inside = name == "bed_rain_in" or name == "bed_rain_roof" or name == "bed_storm_in"
		local own = name == "bed_house" or name == "bed_hall" or name == "bed_garage" or name == "bed_church" or name == "bed_van"
		local s, d = Mix.make(name, SoundService, (inside or own) and G.In or G.Out)
		b = s and { s = s, d = d, v = 0, goal = 0 } or false
		beds[name] = b
	end
	return b
end
local function add(name, at, o) -- a small sound at its place
	local loud = (o.loud or 1)
	if D.loop[name] then
		local a = Instance.new("Attachment")
		a.Name = "City"
		a.Parent = Terrain
		a.WorldPosition = typeof(at) == "Vector3" and at or Mix.spot(at) or V3(0, 0, 0)
		local s, d = Mix.make(name, a, o.inside and G.In or G.Out)
		if not s then
			a:Destroy()
			return
		end
		table.insert(places, { name = name, s = s, d = d, a = a, at = a.WorldPosition, part = typeof(at) == "Instance" and not (at:IsA("BasePart") and at.Anchored) and at or nil, base = d.volume * loud, near = d.near or 6, far = d.far or 40, rain = o.rain, lamp = o.lamp, flag = o.flag, v = 0, g = 0, wall = 1, on = false })
	elseif D.pack[name] then
		local e = o.every
		local from, to = 3, 9
		if type(e) == "number" then
			from, to = e, e
		elseif typeof(e) == "NumberRange" then
			from, to = e.Min, e.Max
		elseif type(e) == "table" then
			from, to = e[1], e[2]
		end
		table.insert(drops, { name = name, at = at, from = from, to = to, loud = loud, flag = o.flag, lamp = o.lamp, rain = o.rain, inside = o.inside, next = os.clock() + from + math.random() * (to - from) })
	end
end
local function flagged(flag)
	if not flag or not map then
		return true
	end
	if string.sub(flag, 1, 1) == "-" then
		return not map:GetAttribute("F_" .. string.sub(flag, 2))
	end
	return map:GetAttribute("F_" .. flag) == true
end
local function read(i) -- a thing of the map that says how it sounds
	local noise = i:GetAttribute("Noise")
	if noise then
		add(noise, i, { loud = i:GetAttribute("Loud"), lamp = i:GetAttribute("Lamp"), flag = i:GetAttribute("Flag"), rain = i:GetAttribute("Rain"), inside = i:GetAttribute("In"), every = i:GetAttribute("Every") })
	end
	local room = i:GetAttribute("Room")
	if room and ROOM[room] and i:IsA("BasePart") then
		table.insert(rooms, { name = room, cf = i.CFrame, half = i.Size / 2, big = i.Size.X * i.Size.Y * i.Size.Z })
	end
end
function City.stop()
	for _, p in ipairs(places) do
		p.a:Destroy()
	end
	table.clear(places)
	table.clear(drops)
	table.clear(rooms)
	table.clear(broken)
	table.clear(off)
	for _, b in pairs(beds) do
		if b then
			b.goal = 0
		end
	end
	Mix.tones(nil, nil)
	map, plan, boxes = nil, nil, nil
	City.shot = false
end
function City.start(which)
	City.stop()
	map = which
	plan = MAP[which.Name] or PLAIN
	for _, i in ipairs(which:GetDescendants()) do
		if i:GetAttribute("Noise") or i:GetAttribute("Room") then
			read(i)
		end
	end
	local told = #places > 0 -- the builder has put his own sounds in
	table.sort(rooms, function(a, b)
		return a.big < b.big
	end)
	boxes = #rooms == 0 and plan.rooms or nil
	if not told then
		for _, p in ipairs(plan.places or {}) do
			add(p[1], V3(p[2], p[3], p[4]), { rain = p[5], lamp = p.lamp, flag = p.flag, inside = p.inside, every = p.every })
		end
	end
	local look = RS:FindFirstChild("Look")
	look = look and look:FindFirstChild(which.Name)
	local ok, data = pcall(function()
		return look and require(look) or nil
	end)
	for _, l in ipairs(ok and type(data) == "table" and data.lamps or {}) do
		local hum = HUM[l.kind]
		if hum and l.pos and not (plan.places and not told) then
			add(hum, V3(l.pos[1], l.pos[2], l.pos[3]), { lamp = l.id, inside = true })
		end
	end
	for _, p in ipairs(plan.more or {}) do -- small machines and water nobody has built a mark for
		add(p[1], V3(p[2], p[3], p[4]), { rain = p.rain, lamp = p.lamp, flag = p.flag, inside = p.inside, every = p.every, loud = p.loud })
	end
	Mix.tones(plan.low, plan.beat)
	City.rain = rainGoal
	far.next = os.clock() + 12
	far.count = {}
	far.bag = {}
	local okS, S = pcall(function()
		return require(RS.Settings)
	end)
	local level = okS and S.get and S.get("graphics")
	MOST = (level == 1 or level == "1") and 5 or 8
end
function City.rainTo(x, seconds)
	rainGoal = math.clamp(tonumber(x) or 0, 0, 1)
	rainStep = math.abs(rainGoal - City.rain) / math.max(seconds or 3, 0.05)
end
function City.broke(id)
	broken[id] = true
end
function City.fixed()
	table.clear(broken)
end
function City.off(name, dead)
	off[name] = dead or nil
end

-- ===== far away: one at a time, never in a fight, a talk or a scene =====
local function single() -- a player out of the file with the long sounds, only the direction counts
	local a = Instance.new("Attachment")
	a.Name = "City"
	a.Parent = Terrain
	local s = Instance.new("Sound")
	s.RollOffMinDistance, s.RollOffMaxDistance, s.SoundGroup, s.Parent = 5000, 9000, G.Out, a
	return { a = a, s = s, next = 0, stop = 0, count = {}, bag = {}, base = 0 }
end
local function fire(e, name, n, to, loud)
	local p = D.pack[name]
	local id = p and Mix.url(p.file)
	if not id then
		return false
	end
	if e.s.SoundId ~= id then
		e.s.SoundId = id
	end
	n = n and math.clamp(n, 1, #p.at) or math.random(#p.at)
	e.a.WorldPosition = to
	e.base = p.volume * (loud or 1)
	e.s.Volume = e.base
	e.stop = os.clock() + p.long[n] + 1.5
	Start.play(e.s, p.at[n], p.long[n], function(late)
		e.stop = os.clock() + p.long[n] - (late and p.long[n] > 2 and late or 0)
	end)
	return true
end
function City.thunder(n, near)
	n = tonumber(n) or math.random(3)
	if near == nil then
		near = plan and plan.storm
	end
	local ear = workspace.CurrentCamera.CFrame.Position
	local a = math.random() * 2 * math.pi
	fire(clap, near and "thunder_near" or "thunder", n, ear + V3(math.cos(a) * 180, 120, math.sin(a) * 180))
	far.next = math.max(far.next, os.clock() + 9) -- nothing else is heard after it
end
local function farStep(t, dt, ear)
	local allowed = Mix.far()
	local s = far.s
	if s.IsPlaying then
		if t >= far.stop then
			s:Stop()
		elseif not allowed then
			s.Volume = math.max(0, s.Volume - far.base * dt / 1.5)
		end
	end
	if clap.s.IsPlaying and t >= clap.stop then
		clap.s:Stop()
	end
	if t < far.next or s.IsPlaying or not allowed or #plan.far == 0 then
		return
	end
	far.next = t + 14 + 21 * math.random()
	if #far.bag == 0 then -- a bag with all of them, so that nothing comes back soon
		for i, f in ipairs(plan.far) do
			for _ = 1, f[2] do
				table.insert(far.bag, i)
			end
		end
	end
	local i = table.remove(far.bag, math.random(#far.bag))
	local f = plan.far[i]
	local count = far.count[i] or 0
	if count >= (f.most or 99) or f.quiet and City.shot or f[1] == "far_car" and City.room == "street" then
		return
	end
	if fire(far, f[1], nil, f.at or ear + f.dir.Unit * 200) then
		far.count[i] = count + 1
	end
end

-- ===== ten times a second =====
local look = RaycastParams.new()
look.FilterType, look.IgnoreWater = Enum.RaycastFilterType.Exclude, true
local roof, roofAt = 0, 0
local SKY = { V3(0, 60, 0), V3(18, 50, 0), V3(-9, 50, 16), V3(-9, 50, -16) }
local function overhead(ear, dt) -- without rooms in the map: is there a roof? One ray at a time
	roofAt = roofAt % #SKY + 1
	if roofAt == 1 then
		look.FilterDescendantsInstances = Mix.soft()
	end
	local hit = workspace:Raycast(ear, SKY[roofAt], look)
	local seen = hit ~= nil and hit.Instance.Transparency < 0.95
	roof += ((seen and 1 or 0) - roof) * math.min(1, dt * 2.5)
	return roof
end
local function roomOf(ear, dt)
	for _, r in ipairs(rooms) do
		local p = r.cf:PointToObjectSpace(ear)
		if math.abs(p.X) <= r.half.X and math.abs(p.Y) <= r.half.Y and math.abs(p.Z) <= r.half.Z then
			return r.name
		end
	end
	if boxes then
		for _, b in ipairs(boxes) do
			if ear.X >= b[2] and ear.X <= b[3] and ear.Z >= b[4] and ear.Z <= b[5] then
				return b[1]
			end
		end
	end
	if plan.into and #rooms == 0 and not boxes and overhead(ear, dt) > (City.room == plan.into and 0.35 or 0.6) then
		return plan.into
	end
	return plan.out
end
local best = {}
local function louder(a, b) -- one that is on stays on unless another is 3 dB louder
	return a.g * (a.v > 0 and 1.41 or 1) > b.g * (b.v > 0 and 1.41 or 1)
end
local function want(list, db, times)
	for name, x in pairs(list) do
		local b = bed(name)
		if b then
			b.goal += lin(x + db) * times * b.d.volume
		end
	end
end
local turn, wait = 0, 0
function City.step(dt)
	wait += dt
	if wait < 0.1 then
		return
	end
	dt, wait = wait, 0
	local t = os.clock()
	local ear = workspace.CurrentCamera.CFrame.Position
	local ease = 1 - math.exp(-dt / 0.35)
	for _, b in pairs(beds) do
		if b then
			b.goal = 0
		end
	end
	if plan then
		City.rain += math.clamp(rainGoal - City.rain, -rainStep * dt, rainStep * dt)
		City.room = roomOf(ear, dt)
		local r = ROOM[City.room]
		local rain = City.rain
		if r.rain and rain > 0.01 then
			for name, db in pairs(r.rain) do
				name = plan.storm and STORM[name] or name
				local b = bed(name)
				if b then -- on a roof above you it never gets as quiet as outside
					local under = name == "bed_rain_in" or name == "bed_storm_in"
					b.goal = math.max(b.goal, lin(db) * b.d.volume * (under and math.max(rain, 0.25) or rain))
				end
			end
		end
		want(plan.town, r.town or 0, 1)
		if r.own then
			want(r.own, 0, 1)
		end
		local dull = r.dull or 0
		if math.abs(G.OutEQ.HighGain - dull) > 0.05 then
			G.OutEQ.HighGain += (dull - G.OutEQ.HighGain) * ease
		end
		City.inside += ((dull <= -10 and 1 or 0) - City.inside) * ease
		City.wet += ((r.wet or 1) * rain - City.wet) * ease
	end
	for _, b in pairs(beds) do
		if b then
			b.v += (b.goal - b.v) * ease
			if b.v > 0.003 then
				b.s.Volume = b.v
				if not b.s.IsPlaying then
					Mix.start(b.s, b.d)
				end
			elseif b.s.IsPlaying and b.goal == 0 then
				b.s:Stop()
			end
		end
	end
	if not plan then
		return
	end
	-- the small sounds: the eight that are loudest at your ear
	table.clear(best)
	for _, p in ipairs(places) do
		if p.part then
			p.at = Mix.spot(p.part) or p.at
			p.a.WorldPosition = p.at
		end
		p.x = p.base * (p.rain and City.rain / 0.7 or 1)
		if off[p.name] or p.lamp and broken[p.lamp] or not flagged(p.flag) then
			p.x = 0
		end
		p.g = p.x * carry((p.at - ear).Magnitude, p.near, p.far)
		p.on = false
		if p.g > 0.004 then
			table.insert(best, p)
		end
	end
	table.sort(best, louder)
	for i = 1, math.min(MOST, #best) do
		best[i].on = true
	end
	turn = turn % math.max(1, math.min(#best, MOST)) + 1
	local q = best[turn]
	if q then
		q.wall = Mix.behind(q.at) and 0.45 or 1 -- one ray per step
	end
	for _, p in ipairs(places) do
		local x = p.on and p.x * p.wall or 0
		if p.v ~= x then
			p.v += math.clamp(x - p.v, -p.base * dt / 0.8, p.base * dt / 0.5)
			p.s.Volume = p.v
			if p.v > 0 and not p.s.IsPlaying then
				p.s.PlaybackSpeed = 0.96 + 0.08 * math.random()
				Mix.start(p.s, p.d)
			elseif p.v <= 0 and p.s.IsPlaying then
				p.s:Stop()
			end
		end
	end
	for _, d in ipairs(drops) do -- now and then: a drop, a sign that knocks
		if t >= d.next then
			d.next = t + d.from + math.random() * (d.to - d.from)
			if flagged(d.flag) and not (d.lamp and broken[d.lamp]) and not off[d.name] and (not d.rain or City.rain > 0.05) then
				Mix.at(d.at, d.name, { loud = d.loud, group = d.inside and G.In or G.Out })
			end
		end
	end
	farStep(t, dt, ear)
end

far, clap = single(), single()
RunService.Heartbeat:Connect(City.step)
local ready
function ready() -- the map stands in the world, or another one does
	local name = workspace:GetAttribute("MapReady")
	local m = name and workspace:FindFirstChild(name)
	if name and not m then -- the word may be here before the map itself
		task.spawn(function()
			if workspace:WaitForChild(name, 60) and workspace:GetAttribute("MapReady") == name then
				ready()
			end
		end)
	end
	if m ~= map then
		if m then
			City.start(m)
		else
			City.stop()
		end
	end
end
workspace:GetAttributeChangedSignal("MapReady"):Connect(function()
	task.defer(ready)
end)
task.defer(ready)
return City
