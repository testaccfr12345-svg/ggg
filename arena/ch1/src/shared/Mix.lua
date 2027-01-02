-- THE HIT: every sound goes through here (ReplicatedStorage.Mix, client only). The one writer of the volume of every SoundGroup.
-- All names, takes and what they are: audio/SOUNDS.md. Numbers: SoundData (made by audio/tools/build.py). A name or a file that is not there stays silent, it is never an error.
--
-- Mix.at(where, name, o) -> Sound, take       one short sound. where = part, attachment or model (it follows), Vector3, name of a mark, or nil = at your own hands
--     o = { take, loud (times the usual), volume (exact), speed, near, far, group, now = true: starts at the contact, for a hit that is on the screen already,
--           hits = seconds until the contact shall come: a long sound (car_arrive: it stands, car_pass: it is nearest) starts so far inside that it fits }
-- Mix.lead(name) -> seconds from the start of a sound to the moment things touch. Start so much earlier and it lands on the frame. 0 for a name nobody knows
-- Mix.loop(where, name, o) -> handle          what keeps on sounding (engine, generator, alarm): handle:volume(times, seconds) :speed(x, seconds) :stop(seconds) .sound. o = { loud, speed, fade, near, far, group, keep }
-- Mix.hush()                                  ends every short sound and every loop without o.keep (after a fall, new part)
-- Mix.state(name)                             what you are doing: play read puzzle takedown down pause talk stage scene out menu end. scene = the intro film (only the group Scene sounds), stage = a scene in the running map
-- Mix.music(words)                            how tense it is. No instruments in this game: the place itself gets louder: a low bed and a pulse, both real machines or wind of that map
--     PLACE QUIET PULSE "PULSE fast" SILENCE (the story), with another machine: "PULSE tone_clock", "PULSE fast tone_press": it stays until another one is named or a new map starts
--     tone_ mains train ship screw cables mast fan blades pump hum press counter wind shutter clock. Finer steps: none place uneasy watched hunted fight boss coming silence still talk after
--     Mission 1 has its own: WAKE STREET CALL HUNTED QUIET WORKSHOP BALCONY FACE FISTS SILENCE COMING GUNS CHIME LIGHT HOME DOOR
-- Mix.duck(dB) your own shot 6, somebody else's near you 3 · Mix.deaf(seconds, dB) dull ears that come back · Mix.talk(on) somebody speaks, the rest steps back (Voice does it)
-- Mix.warm(files) Mix.cool(files)             gets files ready, throws them out of the memory again. Mix.list() -> Sounds for ContentProvider:PreloadAsync (Loader)
-- Mix.slider("Sound" | "Voices", 0..10)       comes from Settings by itself
-- Mix.G                                       groups: Guns World Air (Out In) Tone Scene Ui · Voice (Radio Phone Head). Whoever makes a Sound of his own puts it into one of them
-- Mix.find(where) name of a mark, thing or man -> the place or the thing · Mix.spot(where) -> Vector3 · Mix.behind(position) -> a wall in between? · Mix.soft() -> list of all that is no wall for a ray
local PhysicsService = game:GetService("PhysicsService")
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local SoundService = game:GetService("SoundService")
local Terrain = workspace.Terrain
local D = require(RS:WaitForChild("SoundData"))
local Fetch = require(RS:WaitForChild("Fetch"))

local Mix = {}
local function lin(db)
	return 10 ^ (db / 20)
end

-- ===== groups =====
local G = {}
Mix.G = G
local function group(name, parent, ears)
	local g = Instance.new("SoundGroup")
	g.Name = name
	if ears then
		local e = Instance.new("EqualizerSoundEffect")
		e.HighGain, e.MidGain, e.LowGain, e.Parent = 0, 0, 0, g
		G[name .. "EQ"] = e
	end
	g.Parent, G[name] = parent, g
	return g
end
group("Sound", SoundService, true)
for _, n in ipairs({ "Guns", "World", "Air", "Tone", "Scene", "Ui" }) do
	group(n, G.Sound)
end
group("Out", G.Air, true) -- rain, town, thunder: gets dull when you stand inside
group("In", G.Air) -- what sounds in the room you are in
group("Voice", SoundService, true)
-- a small loudspeaker: nothing low, nothing high, a little broken. A phone is cleaner than a radio, a thought is close and soft
local function speaker(name, low, mid, high, level, squeeze) -- low = under 400 Hz, high = over 4000 Hz
	local g = group(name, G.Voice)
	local e = Instance.new("EqualizerSoundEffect")
	e.LowGain, e.MidGain, e.HighGain, e.Priority, e.Parent = low, mid, high, 1, g
	if level > 0 then
		local d = Instance.new("DistortionSoundEffect")
		d.Level, d.Priority, d.Parent = level, 3, g
	end
	if squeeze then
		local c = Instance.new("CompressorSoundEffect")
		c.Threshold, c.Ratio, c.Attack, c.Release, c.GainMakeup, c.Priority, c.Parent = -24, 6, 0.005, 0.12, 5, 2, g
	end
	return g
end
speaker("Radio", -40, 3, -38, 0.35, true)
speaker("Phone", -26, 2, -24, 0.12, true)
local head = speaker("Head", -3, 0, -7, 0, false)
do
	local r = Instance.new("ReverbSoundEffect")
	r.DryLevel, r.WetLevel, r.DecayTime, r.Density, r.Diffusion, r.Priority, r.Parent = -1, -17, 1.1, 1, 1, 0, head
end
SoundService.DopplerScale = 0 -- the cars have their own Doppler in the recording
SoundService.AmbientReverb = Enum.ReverbType.NoReverb -- so do the rooms
local function adopt(g) -- the groups of GunFx hang in the tree too, and keep their room
	if g:IsA("SoundGroup") and (g.Name == "Guns" or g.Name == "LoudGuns") and g.Parent == SoundService then
		g.Parent = G.Guns
	end
end
for _, g in ipairs(SoundService:GetChildren()) do
	adopt(g)
end
SoundService.ChildAdded:Connect(function(g)
	task.defer(adopt, g)
end)

-- ===== what you are doing: Guns World Air Tone Ui Voice, dB of the highs, dB of the middle, seconds =====
local STATE = {
	play = { 1, 1, 1, 1, 1, 1, 0, 0, 0.5 },
	read = { 0.9, 0.8, 0.8, 0.7, 1, 1, 0, 0, 0.25 },
	puzzle = { 1, 0.8, 0.6, 0.7, 1, 1, -3, 0, 0.4 },
	talk = { 0.8, 0.9, 0.8, 0.6, 1, 1, 0, 0, 0.5 },
	takedown = { 0.5, 1, 0.6, 0.6, 1, 1, -8, -2, 0.25 },
	down = { 0.3, 0.3, 0.4, 0.3, 1, 0.5, -30, -14, 0.4 },
	pause = { 0, 0, 0.4, 0.25, 1, 1, -20, -8, 0.25 },
	stage = { 1, 1, 0.85, 0.7, 1, 1, 0, 0, 0.4 },
	scene = { 0, 0, 0, 0, 1, 1, 0, 0, 0.25 },
	out = { 0, 1, 1, 1, 1, 1, 0, 0, 0.6 },
	menu = { 0, 0, 0.6, 0, 1, 1, 0, 0, 0.5 },
	["end"] = { 0, 0, 0.6, 0.2, 1, 1, 0, 0, 0.8 },
}
local ORDER = { "Guns", "World", "Air", "Tone", "Ui", "Voice" }
local now, goal, took, stateName = { 1, 1, 1, 1, 1, 1, 0, 0 }, STATE.play, 0.5, "play"
function Mix.state(name)
	stateName = STATE[name] and name or "play"
	goal = STATE[stateName]
	took = goal[9]
end
local slider = { Sound = 1, Voices = 1 }
function Mix.slider(what, step) -- SOUND 8 and VOICES 9 are what everything is mixed for
	local usual = what == "Voices" and 9 or 8
	step = math.clamp(tonumber(step) or usual, 0, 10)
	slider[what] = step <= usual and (step / usual) ^ 1.6 or 1 + 0.12 * (step - usual)
end
task.spawn(function() -- the settings come later than the first sound
	local m = RS:WaitForChild("Settings", 30)
	local ok, S = pcall(require, m)
	if ok and type(S) == "table" then
		for setting, what in pairs({ sound = "Sound", voices = "Voices" }) do
			Mix.slider(what, S.get(setting))
			S.changed(setting, function(v)
				Mix.slider(what, v)
			end)
		end
	end
end)
local duck, deaf, deafFall, talking, talkNow = 0, 0, 1, 0, 0 -- dB, dB, dB a second, how many speak, 0..1
function Mix.duck(db) -- half of it is over after 0.21 s
	duck = math.max(duck, db or 6)
end
function Mix.deaf(seconds, db)
	db = math.abs(db or 20)
	if db > deaf then
		deaf, deafFall = db, db / math.max(seconds, 0.05)
	end
end
function Mix.talk(on)
	talking = math.max(0, talking + (on and 1 or -1))
end

-- ===== short sounds =====
local Ids = RS:FindFirstChild("SoundIds") -- numbers of the files, made by the build out of assets/ids.json
Ids = Ids and require(Ids) or {}
local Cuts = require(RS:WaitForChild("Cuts"))
local Start = require(RS:WaitForChild("Start"))
if not D.cut then -- the long files lie in pieces of a minute: every sound learns in which one, and where in it
	D.cut = true
	for _, p in D.pack do
		local file, from = Cuts.find(p.file, math.min(table.unpack(p.at)))
		for i, t in p.at do
			p.at[i] = t - from
		end
		p.file = file
	end
	for _, p in D.loop do
		local file, from = Cuts.find(p.file, p.from)
		p.file, p.from, p.to = file, p.from - from, p.to - from
	end
	for old, pieces in Cuts.list do
		if D.id[old] then
			D.id[old] = nil
			for _, piece in pieces do
				D.id[piece[1]] = 0
			end
		end
	end
end
for name, piece in table.clone(D.pack) do -- the sounds of 30 Dec 2026 (audio/recipes/el.py) go before the old ones. A file that is not up yet: the old one stays
	local own = string.match(name, "^el_(.+)")
	if own and (Ids[piece.file] or D.id[piece.file] or 0) ~= 0 then
		D.pack[own] = piece
	end
end
for name, f in pairs(D.film) do -- the names of the opening films are good everywhere (ring_touch, envelope_down, steps_wet ...)
	local p = D.pack[f.pack]
	if not D.pack[name] and p then
		local x = table.clone(p)
		x.at, x.long = {}, {}
		for i, n in ipairs(f.take) do
			x.at[i], x.long[i] = p.at[n], p.long[n]
		end
		x.speed = f.speed
		D.pack[name] = x
	end
end
for name, same in { -- names other jobs use for a sound that is there under another name
	phone_up = "phone_pick", phone_down = "phone_on_wood", phone_put = "phone_on_wood", hang_up = "phone_hang", paper_up = "paper", paper_down = "envelope_down", paper_take = "paper",
	dog_growl = "dog_door", dog_bark = "dog_door", coin_drop = "coin_down", coin_slide = "coin_push", door_scrape = "table_push", dust_fall = "stone_fall", lock_turn = "key_turn",
	radio_tap = "tap_mic", far_chain = "chain_big", far_drop = "drip", car_leave = "car_start", charge_stick = "charge_set", knife_out_of_wood = "knife_wood_out", safe_bolt = "safe_open", switch_big = "main_switch", visor_drop = "clasp",
} do
	D.pack[name] = D.pack[name] or D.pack[same]
end
local function url(file) -- address of a file, nil = not there: silent
	local id = Ids[file] or D.id[file]
	if not id or id == 0 or id == "" then
		return nil
	end
	return type(id) == "number" and "rbxassetid://" .. string.format("%d", id) or id
end
Mix.url = url
local NONE = {}
local pool, live, last = {}, {}, {}
local function players(file, flat) -- every file has its own players from the start, so nothing is loaded in the moment it is needed
	local key = flat and file .. " flat" or file
	local p = pool[key]
	if not p then
		p = { at = 0 }
		local cut = string.find(file, "_%d%d$") ~= nil -- a piece holds only a few sounds
		for i = 1, cut and (flat and 2 or 4) or (flat and 4 or 7) do
			local s = Instance.new("Sound")
			s.Name, s.SoundId, s.SoundGroup, s.RollOffMode = file, url(file), G.World, Enum.RollOffMode.InverseTapered
			local a
			if flat then
				s.Parent = SoundService
			else
				a = Instance.new("Attachment")
				a.Name = "Mix"
				a.Parent, s.Parent = Terrain, a
			end
			p[i] = { s = s, a = a, stop = 0, on = false }
		end
		pool[key] = p
	end
	return p
end
local KITS = { "HitMoves", "HitThings", "HitClicks", "HitNewA", "HitNewB", "HitNewC" }
for _, file in ipairs({ "HitHands", "HitFar" }) do
	for _, piece in ipairs(Cuts.list[file] or {}) do
		table.insert(KITS, piece[1])
	end
end -- the big ones come later, Loader and whoever plays them
function Mix.warm(files)
	local all = {}
	for _, f in ipairs(files or KITS) do
		if url(f) then
			for _, flat in ipairs({ false, true }) do
				for _, e in ipairs(players(f, flat)) do -- every single one: a phone gets each of them ready by itself
					table.insert(all, e.s)
				end
			end
		end
	end
	if #all > 0 then
		Fetch.job(all, 3)
	end
end
function Mix.cool(files)
	for _, f in ipairs(type(files) == "table" and files or { files }) do
		for _, key in ipairs({ f, f .. " flat" }) do
			for _, e in ipairs(pool[key] or NONE) do
				e.stop = -1 -- the step takes it out of its list
				(e.a or e.s):Destroy()
			end
			pool[key] = nil
		end
	end
end
local ready -- one silent player for every sound file of the game. They stay, so the phone never throws a file away again
function Mix.list()
	if ready then
		return ready
	end
	ready = {}
	local box = Instance.new("Folder")
	box.Name = "Ready"
	box.Parent = SoundService
	for _, file in Ids do
		local s = Instance.new("Sound")
		s.Name, s.SoundId, s.Volume, s.Parent = tostring(file), type(file) == "number" and "rbxassetid://" .. string.format("%d", file) or tostring(file), 0, box
		s:Play() -- silent: some phones only fetch what is played
		table.insert(ready, s)
	end
	return ready
end
local Places
local function find(where) -- name of a mark -> a place in the world
	if type(where) ~= "string" then
		return where
	end
	Places = Places or require(RS:WaitForChild("Places"))
	local cf = Places.mark(where)
	return cf and cf.Position + Vector3.new(0, 3, 0) or Places.thing(where) or Places.man(where) or nil
end
Mix.find = find
local function spot(where)
	if typeof(where) == "Vector3" then
		return where
	elseif where:IsA("Attachment") then
		return where.WorldPosition
	elseif where:IsA("Model") then
		local h = where:FindFirstChild("Head")
		return h and h.Position or where:GetPivot().Position
	end
	return where:IsA("BasePart") and where.Position or nil
end
Mix.spot = spot
local look = RaycastParams.new()
look.FilterType, look.IgnoreWater = Enum.RaycastFilterType.Exclude, true
if PhysicsService:IsCollisionGroupRegistered("Sight") then
	look.CollisionGroup = "Sight"
end
function Mix.soft() -- men, my own body and loose things are no walls and no floor
	local me = Players.LocalPlayer
	local list = { workspace.CurrentCamera }
	if me and me.Character then
		table.insert(list, me.Character)
	end
	for _, name in ipairs({ "Enemies", "Loose", "Crowd", "StageCast" }) do
		local f = workspace:FindFirstChild(name)
		if f then
			table.insert(list, f)
		end
	end
	return list
end
local lookAt = -9
function Mix.behind(to) -- a wall between that place and your ear?
	local camera = workspace.CurrentCamera
	local ear = camera.CFrame.Position
	local way = to - ear
	if way.Magnitude < 12 then
		return false
	end
	local t = os.clock()
	if t - lookAt > 2 then
		lookAt = t
		look.FilterDescendantsInstances = Mix.soft()
	end
	return workspace:Raycast(ear, way * 0.95, look) ~= nil
end
function Mix.lead(name)
	local p = D.pack[name]
	return p and p.contact or 0
end
function Mix.at(where, name, o)
	local p = D.pack[name]
	if not p and D.loop[name] then -- something that keeps on sounding, asked for like a short one: some seconds of it (o.secs)
		local h = Mix.loop(where, name, { loud = o and o.loud, group = o and o.group, fade = 0.4 })
		task.delay(o and o.secs or 6, function()
			h:stop(0.8)
		end)
		return h.sound
	end
	if not p or not url(p.file) then
		return nil
	end
	o = o or NONE
	local to
	if where ~= nil then
		where = find(where)
		to = where and spot(where)
		if not to then
			return nil
		end
	end
	local near, far = o.near or p.near, o.far or p.far
	if to and far <= 0 then -- made for your own hands or the film
		near, far = 8, 60
	end
	if to and (to - workspace.CurrentCamera.CFrame.Position).Magnitude > far then
		return nil
	end
	local n = o.take or math.random(#p.at)
	if n == last[name] and #p.at > 1 and not o.take then -- never the same one twice
		n = n % #p.at + 1
	end
	n = math.clamp(n, 1, #p.at)
	last[name] = n
	local v = players(p.file, to == nil)
	local e
	for _ = 1, #v do -- the next free one, else the one that would end first
		v.at = v.at % #v + 1
		local q = v[v.at]
		if not q.on then
			e = q
			break
		end
		if not e or q.stop < e.stop then
			e = q
		end
	end
	local s, speed = e.s, (o.speed or 1) * (p.speed or 1) * (1 + p.wobble * (2 * math.random() - 1))
	if e.on then
		s:Stop()
	end
	s = Start.fresh(s)
	e.s = s
	local volume = o.volume or p.volume * (o.loud or 1)
	s.SoundGroup, s.PlaybackSpeed = o.group or G.World, speed
	if to then
		s.RollOffMinDistance, s.RollOffMaxDistance = near, far
		e.a.WorldPosition = to
		if Mix.behind(to) then
			volume *= 0.5
		end
	end
	s.Volume = volume
	e.follow = typeof(where) == "Instance" and where or nil
	local skip = o.now and math.max(0, p.contact - 0.01) or o.hits and math.max(0, p.contact - o.hits) or 0
	local from, long, asked = p.at[n] + skip, (p.long[n] - skip) / speed, os.clock()
	e.ask = asked
	e.stop = asked + long + (Start.loaded(s) and 0.05 or 1.5) -- while a phone still gets it ready it is not cut off
	Start.play(s, from, long, function(late)
		if late and e.ask == asked and e.on then
			e.stop = os.clock() + long - (long > 2 and late or 0) + 0.05
		end
	end)
	if not e.on then
		e.on = true
		table.insert(live, e)
	end
	return s, n
end

-- ===== what keeps on sounding =====
function Mix.region(s, d) -- plays only its own stretch of the file, round and round. Sample exact, the engine knows the way back before it gets there
	s.PlaybackRegionsEnabled, s.PlaybackRegion, s.LoopRegion, s.Looped = true, NumberRange.new(d.from, d.to), NumberRange.new(d.from, d.to), true
end
function Mix.start(s, d) -- from somewhere in the middle, so two of a kind are never in step
	Start.play(s, d.from + math.random() * (d.to - d.from) * 0.9, 1)
end
function Mix.make(name, parent, grp) -- the player of a loop, silent. nil if there is no such file
	local d = D.loop[name]
	local id = d and url(d.file)
	if not id then
		return nil
	end
	local s = Instance.new("Sound")
	s.Name, s.SoundId, s.Volume, s.SoundGroup = name, id, 0, grp or G.World
	if d.near then
		s.RollOffMode, s.RollOffMinDistance, s.RollOffMaxDistance = Enum.RollOffMode.InverseTapered, d.near, d.far
	end
	Mix.region(s, d)
	s.Parent = parent or SoundService
	return s, d
end
local loops = {}
local Loop = {}
Loop.__index = Loop
function Loop:volume(x, seconds)
	self.want, self.rate = x * self.base, math.abs(x * self.base - self.v) / math.max(seconds or 0.3, 0.02)
end
function Loop:speed(x, seconds)
	self.pitch, self.turn = x, math.abs(x - self.p) / math.max(seconds or 0.3, 0.02)
end
function Loop:stop(seconds)
	self.dying = true
	self:volume(0, seconds or 0.3)
end
function Mix.loop(where, name, o)
	o = o or NONE
	local parent, own = SoundService, nil
	if where ~= nil then
		where = find(where)
		if typeof(where) == "Vector3" then
			own = Instance.new("Attachment")
			own.Name = "MixLoop"
			own.Parent = Terrain
			own.WorldPosition = where
			parent = own
		elseif where and where:IsA("Model") then
			parent = where.PrimaryPart or where:FindFirstChildWhichIsA("BasePart", true)
		else
			parent = where
		end
	end
	local s, d
	if parent then
		s, d = Mix.make(name, parent, o.group)
	end
	if not s then
		if own then
			own:Destroy()
		end
		return setmetatable({ base = 0, v = 0, p = 1, want = 0, pitch = 1, rate = 1, turn = 1, dead = true }, Loop) -- the file is not there: everything works, nothing sounds
	end
	if where ~= nil and (o.near or o.far or not d.near) then
		s.RollOffMode, s.RollOffMinDistance, s.RollOffMaxDistance = Enum.RollOffMode.InverseTapered, o.near or d.near or 8, o.far or d.far or 60
	end
	local h = setmetatable({ sound = s, own = own, keep = o.keep, base = d.volume, v = 0, p = o.speed or 1, pitch = o.speed or 1, turn = 1, want = 0, rate = 1 }, Loop)
	s.PlaybackSpeed = h.p
	h:volume(o.loud or 1, o.fade or 0.15)
	Mix.start(s, d)
	table.insert(loops, h)
	return h
end
function Mix.hush()
	for _, e in ipairs(live) do
		e.stop = 0
	end
	for _, h in ipairs(loops) do
		if not h.keep then
			h:stop(0.15)
		end
	end
	duck, deaf = 0, 0
end

-- ===== how tense it is =====
-- low, beat = dB of the two beds of this map (nil = off), speed = how fast the machine runs, air = dB by which rain and town step back, far = dogs, trains, sirens may be heard, up / down = seconds
local TENSION = {
	none = { air = 0, far = false, up = 1.5, down = 3 },
	place = { air = 0, far = true, up = 4, down = 5 },
	quiet = { low = -11, air = 0, far = true, up = 4, down = 4 },
	uneasy = { low = -7, air = 0, far = true, up = 5, down = 4 },
	watched = { low = -2, beat = -15, air = -1, far = false, up = 2, down = 4 },
	pulse = { low = -8, beat = -5, air = -1, far = false, up = 2, down = 2.5 },
	hunted = { low = -4, beat = -5, air = -2, far = false, up = 0.6, down = 5 },
	fight = { low = -8, beat = 0, air = -3, far = false, up = 0.5, down = 6, speed = 1.12 },
	boss = { low = -2, beat = 0, air = -2, far = false, up = 1, down = 4 },
	coming = { low = -9, beat = -3, air = -1, far = false, up = 24, down = 4 }, -- something comes nearer: 24 s
	talk = { low = -13, air = -2, far = false, up = 1.5, down = 1.5 },
	silence = { air = -16, far = false, up = 0.2, down = 0.25, back = 1.6 }, -- everything is gone, after 1.6 s the rain comes back (Mission 1)
	still = { air = -12, far = false, up = 0.25, down = 0.3 }, -- the place holds its breath until the next word (SILENCE of all other missions)
	after = { air = 0, far = true, up = 4, down = 4 },
}
local WORDS = {
	PLACE = "place", QUIET = "quiet", PULSE = "pulse", ["PULSE fast"] = "fight", SILENCE = "silence",
	WAKE = "uneasy", STREET = "place", CALL = "uneasy", HUNTED = "hunted", WORKSHOP = "none", BALCONY = "uneasy", FACE = "talk", FISTS = "hunted",
	COMING = "coming", GUNS = "fight", CHIME = "after", LIGHT = "uneasy", HOME = "place", DOOR = "none",
}
local tension, tensionName, tensionAt = TENSION.none, "none", 0
local tone, gone, airNow = { low = { v = 0 }, beat = { v = 0 } }, {}, 0
local function machine(part, name) -- another one takes over, the old one fades
	local t = tone[part]
	if t.name == (name or nil) then
		return
	end
	if t.s then
		if t.v > 0 then
			table.insert(gone, t)
		else
			t.s:Destroy()
		end
	end
	local s, d
	if name then
		s, d = Mix.make(name, SoundService, G.Tone)
	end
	tone[part] = { name = name or nil, s = s, d = d, v = 0, p = 1 }
end
function Mix.tones(low, beat) -- names of loops, or nil. City calls it for every map
	machine("low", low)
	machine("beat", beat)
end
function Mix.music(words)
	local name = {}
	for word in string.gmatch(tostring(words or "none"), "%S+") do
		if D.loop[word] then
			machine("beat", word)
		else
			table.insert(name, word)
		end
	end
	name = table.concat(name, " ")
	if name == "SILENCE" and workspace:GetAttribute("Mission") ~= "M1" then
		name = "still"
	end
	name = WORDS[name] or TENSION[name] and name or "none"
	if name == tensionName then
		return
	end
	tension, tensionName, tensionAt = TENSION[name], name, os.clock()
end
function Mix.now()
	return tensionName, tone.low.v, tone.beat.v, stateName
end
function Mix.far() -- may the town make a noise now?
	return tension.far and talkNow < 0.1
end
local function tones(dt)
	for part, t in pairs(tone) do
		if t.s then
			local db = tension[part]
			local want = db and lin(db) or 0
			if want > t.v then
				t.v = math.min(want, t.v + dt / tension.up * (tensionName == "coming" and math.max(want, 0.05) or 1))
			else
				t.v = math.max(want, t.v - dt / tension.down)
			end
			local volume = t.d.volume * t.v
			if volume ~= t.is then
				t.is = volume
				t.s.Volume = volume
			end
			if t.v > 0.002 and not t.s.IsPlaying then
				Mix.start(t.s, t.d)
			elseif t.v <= 0 and t.s.IsPlaying then
				t.s:Stop()
			end
			local speed = part == "beat" and tension.speed or 1
			if t.p ~= speed then -- a machine needs a second to run faster
				t.p += math.clamp(speed - t.p, -0.1 * dt, 0.1 * dt)
				t.s.PlaybackSpeed = t.p
			end
		end
	end
	for i = #gone, 1, -1 do
		local t = gone[i]
		t.v -= dt / 1.5
		if t.v <= 0 then
			t.s:Destroy()
			table.remove(gone, i)
		else
			t.s.Volume = t.d.volume * t.v
		end
	end
	local air = tension.air
	if tension.back and os.clock() - tensionAt > tension.back then
		air = 0
	end
	local fast = air < airNow and 60 / math.max(tension.up, 0.05) or 8
	airNow += math.clamp(air - airNow, -fast * dt, fast * dt)
end

-- ===== every frame =====
local LOUD = 3 -- on his iPhone everything was far too quiet (29 Dec 2026: "sounds barely appear"). The guns were loud enough, they go up only a little
local set = {}
local function volume(name, v)
	if math.abs((set[name] or -1) - v) > 0.0005 then
		set[name] = v
		G[name].Volume = v
	end
end
local function ears(e, key, high, mid)
	if math.abs((set[key] or 99) - high) > 0.05 or math.abs((set[key .. "m"] or 99) - mid) > 0.05 then
		set[key], set[key .. "m"] = high, mid
		e.HighGain, e.MidGain = high, mid
	end
end
function Mix.step(dt)
	for i = 1, 8 do
		local way = goal[i] - now[i]
		if way ~= 0 then
			local most = dt / took * (i > 6 and 30 or 1)
			now[i] += math.clamp(way, -most, most)
		end
	end
	duck = duck < 0.05 and 0 or duck * 0.5 ^ (dt / 0.21)
	deaf = math.max(0, deaf - deafFall * dt)
	talkNow += math.clamp((talking > 0 and 1 or 0) - talkNow, -dt / 0.6, dt / 0.15)
	tones(dt)
	volume("Guns", now[1] * 0.6)
	volume("World", now[2] * (talkNow > 0 and lin(-1.5 * talkNow) or 1))
	volume("Air", now[3] * lin(airNow - duck - 3 * talkNow))
	volume("Tone", now[4] * lin(-0.6 * duck - 5 * talkNow))
	volume("Ui", now[5])
	volume("Voice", now[6] * slider.Voices * LOUD)
	volume("Sound", slider.Sound * LOUD)
	local high, mid = math.max(-80, now[7] - deaf), now[8] - 0.4 * deaf
	ears(G.SoundEQ, "ear", high, mid)
	ears(G.VoiceEQ, "mouth", 0.6 * math.max(-80, (stateName == "down" and now[7] or 0) - deaf), stateName == "down" and 0.5 * now[8] or -0.2 * deaf)
	local t = os.clock()
	for i = #live, 1, -1 do
		local e = live[i]
		if t >= e.stop then
			if e.stop >= 0 then
				Start.stop(e.s)
			end
			e.on, e.follow = false, nil
			live[i] = live[#live]
			live[#live] = nil
		elseif e.follow then
			if e.follow:IsDescendantOf(workspace) then
				e.a.WorldPosition = spot(e.follow)
			else
				e.follow = nil -- he is gone, the sound rings out where he was
			end
		end
	end
	for i = #loops, 1, -1 do
		local h = loops[i]
		local s = h.sound
		if h.v ~= h.want then
			h.v += math.clamp(h.want - h.v, -h.rate * dt, h.rate * dt)
			s.Volume = h.v
		end
		if h.p ~= h.pitch then
			h.p += math.clamp(h.pitch - h.p, -h.turn * dt, h.turn * dt)
			s.PlaybackSpeed = h.p
		end
		if h.dying and h.v <= 0 or not s.Parent then
			(h.own or s):Destroy()
			h.dead = true
			table.remove(loops, i)
		end
	end
end
RunService.Heartbeat:Connect(Mix.step)
task.defer(Mix.warm)
task.spawn(function() -- one line in the error report of the game when a phone has trouble with the sounds: nobody sees it while he plays
	repeat
		task.wait(1)
	until workspace:GetAttribute("Phase") == "play"
	task.wait(75)
	local n, all = 0, Mix.list()
	for _, s in all do
		n += s.IsLoaded and 1 or 0
	end
	local c = Start.count
	Mix.check = string.format("SOUND CHECK: files ready %d of %d, started %d, came late %d, never said loaded %d", n, #all, c.asked, c.late, c.never)
	if (n < #all or c.never > 0) and not RunService:IsStudio() then
		error(Mix.check, 0)
	end
end)
return Mix
