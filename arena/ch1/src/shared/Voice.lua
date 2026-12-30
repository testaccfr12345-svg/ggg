-- THE HIT: the only one who lets people speak (ReplicatedStorage.Voice, client). Voice and words start in the same frame, end together and are cut off together.
-- One person = one mouth: a new line of the same person ends the old one, wherever he speaks from. Without a sound file everything runs the same way, with the words and the right times.
--
-- Voice.play(id, where, o) -> seconds the voice takes, seconds until the next line (one breath more)
--     id = a line (Lines.get), or plain words. where = model (from his head, 4 to 60 studs) | part | attachment | Vector3 | name of a mark or a man | "radio" | "phone" | "head" = a thought or a memory. nil = what the line says (fx), else his model by name, else "head"
--     o = { alone = he mumbles, shout = heard far away, quiet, who, name = shown before the words, words, stay, silent = no words on the screen, loud = times }, everything in it goes on to HudText.say
-- Voice.bark(model, group, name) -> seconds   one of his own shouts: the words of Barks.of / .only for his voice, else of data.barks or Barks, in his voice (attribute Voice, else Who), never the same twice. name = who fell, for the words with {name}
-- Voice.stop(who)                             model, name of a person, or nil = everybody. The words go too
-- Voice.speaking(who) -> id, seconds since the start, seconds in all | nil      model or name of a person. For mouth and hands
-- Voice.loud(who) -> 0..1                     how wide the mouth is right now: loudness table of the line, 12 values a second. Without a voice made out of the letters
-- A man with the attribute Hum = true hums at his work (head, 3D); he breaks off when he speaks, is grabbed or falls
-- Voice.time(id) -> the same two numbers as play, without a word said
-- Voice.warm(part or files) Voice.cool(files) loads and forgets. The files of the part that runs (workspace.Mission) come by themselves
local RS = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local SoundService = game:GetService("SoundService")
local Terrain = workspace.Terrain
local Barks = require(RS:WaitForChild("Barks"))
local Clock = require(RS:WaitForChild("Clock"))
local Fetch = require(RS:WaitForChild("Fetch"))
local Grabbed = require(RS:WaitForChild("Grabbed"))
local HudText = require(RS:WaitForChild("HudText"))
local Lines = require(RS:WaitForChild("Lines"))
local Mix = require(RS:WaitForChild("Mix"))
local Places = require(RS:WaitForChild("Places"))
local Data = require(RS:WaitForChild("VoiceData"))

local V = {}
local Cuts = require(RS:WaitForChild("Cuts"))
if not Data.cut then -- the long files lie in pieces of a minute
	Data.cut = true
	for _, v in Data do
		if type(v) == "table" and v.file and v.start then
			local file, from = Cuts.find(v.file, v.start)
			v.file, v.start = file, v.start - from
		end
	end
	for _, files in Data.PARTS or {} do
		for i = #files, 1, -1 do
			local pieces = Cuts.list[files[i]]
			if pieces then
				table.remove(files, i)
				for _, piece in pieces do
					table.insert(files, piece[1])
				end
			end
		end
	end
end
local NONE = {}
local TABLE = 12 -- loudness values a second
local SMALL = { radio = "Radio", phone = "Phone", head = "Head" } -- groups of Mix with a small loudspeaker in it
local EARLY = 0.09 -- the click of the radio comes first

-- ===== files: a part needs those with its own lines ("M2_CONTA_01"), and the shouts ("V3_spot_2") belong to every mission. PARTS in the table wins =====
local url = Mix.url
local function filesOf(part)
	local own = type(Data.PARTS) == "table" and Data.PARTS[part]
	if own then
		return own
	end
	local list = {}
	for id, v in pairs(Data) do
		local file = type(v) == "table" and v.file
		if file and not table.find(list, file) then
			local group = string.match(id, "_(%l+)_%d+") -- <VOICE>_<group>_<n>
			if string.sub(id, 1, #part + 1) == part .. "_" or group and Barks[group] then
				table.insert(list, file)
			end
		end
	end
	return list
end

-- ===== players: some for every file, they are used again and again =====
local pool = {}
local function player(file, flat)
	local key = flat and file .. " flat" or file
	local p = pool[key]
	if not p then
		p = {}
		pool[key] = p
	end
	for _, e in ipairs(p) do
		if not e.busy then
			return e
		end
	end
	if #p >= 6 then
		return nil
	end
	local s = Instance.new("Sound")
	s.Name, s.SoundId, s.SoundGroup, s.RollOffMode = file, url(file), Mix.G.Voice, Enum.RollOffMode.InverseTapered
	local e = { s = s }
	if flat then
		s.Parent = SoundService
	else
		e.a = Instance.new("Attachment")
		e.a.Name = "Voice"
		e.eq = Instance.new("EqualizerSoundEffect") -- a wall in between
		e.eq.LowGain, e.eq.MidGain, e.eq.HighGain, e.eq.Enabled, e.eq.Parent = 0, -4, -18, false, s
		e.a.Parent, s.Parent = Terrain, e.a
	end
	table.insert(p, e)
	return e
end
function V.warm(what)
	local files = type(what) == "table" and what or filesOf(what)
	if #files == 0 then
		files = { what }
	end
	local all = {}
	for _, f in ipairs(files) do
		if url(f) then
			table.insert(all, player(f, false).s)
		end
	end
	if #all > 0 then
		Fetch.job(all, 3)
	end
	return all
end
function V.cool(files)
	for _, f in ipairs(type(files) == "table" and files or { files }) do
		for _, key in ipairs({ f, f .. " flat" }) do
			local left = {}
			for _, e in ipairs(pool[key] or NONE) do
				if e.busy then
					table.insert(left, e)
				else
					(e.a or e.s):Destroy()
				end
			end
			pool[key] = #left > 0 and left or nil
		end
	end
end

-- ===== who speaks right now =====
local talks = {} -- all that are open
local humming -- a man who hums stops for his own words
local noise -- the hiss of the radio, one for all
local function hiss(on)
	if on and not noise then
		noise = Mix.loop(nil, "radio_noise", { group = Mix.G.Radio, loud = 0, keep = true })
	end
	if noise then
		noise:volume(on and 1 or 0, on and 0.04 or 0.18)
	end
end
local function headOf(where)
	if typeof(where) == "Vector3" then
		return where
	elseif typeof(where) ~= "Instance" then
		return nil
	end
	if where:IsA("Model") then
		return where:FindFirstChild("Head") or where.PrimaryPart or where:FindFirstChildWhichIsA("BasePart", true)
	end
	return (where:IsA("BasePart") or where:IsA("Attachment")) and where or nil
end
local function close(t, cut)
	local i = table.find(talks, t)
	if not i then
		return
	end
	table.remove(talks, i)
	if t.model and humming then
		task.defer(humming, t.model)
	end
	if t.e then
		t.e.s:Stop()
		t.e.busy = false
	end
	if t.story then
		Mix.talk(false)
	end
	if t.where == "radio" then
		Mix.at(nil, "radio_click", { take = 2, group = Mix.G.Radio })
		local more = false
		for _, q in ipairs(talks) do
			more = more or q.where == "radio"
		end
		if not more then
			hiss(false)
		end
	end
	if cut and not t.silent then
		local ok, err = pcall(HudText.quiet, t.name or t.model)
		if not ok then
			warn("[Voice] HudText.quiet: " .. tostring(err))
		end
	end
end
local function of(who)
	for _, t in ipairs(talks) do
		if who == nil or t.model == who or t.who ~= nil and t.who == who then
			return t
		end
	end
	return nil
end
function V.stop(who)
	for i = #talks, 1, -1 do
		local t = talks[i]
		if t and (who == nil or t.model == who or t.who ~= nil and t.who == who) then
			close(t, true)
		end
	end
end

local function letters(text)
	return utf8.len(text) or #text
end
local seen = {}
local function line(id, o)
	local l = Lines.get(id)
	if not l and not (o and o.words) and not string.find(tostring(id), "[%s%.%?!]") and not seen[id] then
		seen[id] = true
		warn("[Voice] nobody wrote the line " .. tostring(id))
	end
	return l
end
local function times(id, l, o)
	local v = Lines.voice(id, l and l.part)
	local text = o.words or l and l.text or tostring(id)
	local stay = o.stay or l and not o.words and l.stay or math.max(1.2, 0.6 + letters(text) / 14)
	if v then
		return v.len, math.max(stay, v.len + 0.15), v, text
	end
	return math.max(0.7, stay - 0.35), stay, nil, text
end
function V.time(id, o)
	o = o or NONE
	local len, stay = times(id, Lines.get(id), o)
	return len, stay
end

local function wall(t) -- a house between us: half as loud and dull
	local shut = Mix.behind(t.e.a.WorldPosition)
	if shut ~= t.shut then
		t.shut = shut
		t.e.eq.Enabled = shut
		t.e.s.Volume = t.volume * (shut and 0.55 or 1)
	end
end
local function sound(t, v, o)
	local flat = t.at == nil
	local e = url(v.file) and player(v.file, flat)
	if not e then
		return
	end
	local s = e.s
	t.e, e.busy = e, true
	t.volume = (v.volume or 1) * (o.loud or 1) * (o.shout and 1.2 or o.quiet and 0.6 or o.alone and 0.7 or 1)
	s.Volume = t.volume
	s.SoundGroup = Mix.G[SMALL[t.where] or "Voice"]
	if not flat then
		e.a.WorldPosition = Mix.spot(t.at)
		s.RollOffMinDistance, s.RollOffMaxDistance = o.near or o.shout and 18 or o.quiet and 5 or 9, o.far or o.shout and 140 or o.quiet and 28 or 60
		t.shut = nil
		wall(t)
	end
	t.from = v.start - t.early
	if s.IsLoaded then
		s.TimePosition = t.from
		s:Play()
	else -- the file is still on its way: he comes in at the right word
		s.Loaded:Once(function()
			local gone = Clock.now() - t.start
			if t.e == e and e.busy and gone < t.len and table.find(talks, t) then
				s.TimePosition = t.from + gone
				s:Play()
			end
		end)
	end
end

local function speak(id, l, where, o, story)
	local len, stay, v, text = times(id, l, o)
	local who = o.who or l and l.who or nil
	if where == nil then
		where = l and l.fx or who and Places.man(who) or "head"
	end
	if type(where) == "string" and not SMALL[where] then
		where = Mix.find(where) or "head"
	end
	local at = headOf(where)
	local model = typeof(where) == "Instance" and where:IsA("Model") and where or nil
	for i = #talks, 1, -1 do -- his old line ends
		local q = talks[i]
		if q.model ~= nil and q.model == model or who ~= nil and q.who == who then
			close(q, false)
		end
	end
	local t = { id = id, who = who, name = o.name or l and l.name or nil, model = model, where = SMALL[where] and where or nil, at = at, start = Clock.now(), len = len, story = story, silent = o.silent, mouth = v and v.mouth, text = text, early = 0 }
	if t.where == "radio" then
		t.early = v and EARLY or 0
		Mix.at(nil, "radio_click", { take = 1, group = Mix.G.Radio })
		hiss(true)
	end
	t.len += t.early
	table.insert(talks, t)
	if model and humming then
		humming(model)
	end
	if story then
		Mix.talk(true)
	end
	if v then
		sound(t, v, o)
	end
	if not o.silent then
		local say = table.clone(o)
		say.who, say.shout = who, o.shout or l and l.shout or nil
		if t.where then
			say[t.where == "head" and "ghost" or t.where] = true
		elseif typeof(at) == "Vector3" then
			say.side = say.side or at
		end
		local ok, err = pcall(HudText.say, model or typeof(at) == "Instance" and at or nil, t.name, text, stay + t.early, say)
		if not ok then
			warn("[Voice] HudText.say: " .. tostring(err))
		end
	end
	return t.len, stay + t.early
end
function V.play(id, where, o)
	o = o or NONE
	local l = line(id, o)
	if l and (l.shout and o.shout == nil or l.quiet and o.quiet == nil) then -- the writer said how
		o = table.clone(o)
		o.shout, o.quiet = o.shout or l.shout or nil, o.quiet or l.quiet or nil
	end
	return speak(id, l, where, o, true)
end

-- ===== shouts =====
local LOUD = { spot = true, alarm = true, around = true, pin = true, push = true, empty = true, hit = true, down = true, body = true, alone = true, shots = true }
local FIRST = { spot = true, alarm = true, down = true, body = true, hit = true, shots = true } -- these cut into what he was just saying
local lastOf, lastAt = setmetatable({}, { __mode = "k" }), {}
function V.bark(model, group, name)
	local mine = Places.data().barks
	local voice = model and (model:GetAttribute("Voice") or model:GetAttribute("Who"))
	local mission = workspace:GetAttribute("Mission")
	local own = Barks.of[voice] and Barks.of[voice][group] -- his own words first
	local words = own or mine and mine[group] or Barks[group]
	local more = mission and Barks.only[mission] and Barks.only[mission][voice]
	if more and more[group] then -- his extra ones in this mission, with their own numbers
		words = table.clone(words or {})
		for n, text in pairs(more[group]) do
			words[n] = text
		end
	end
	local never = mission and Barks.notIn[mission] or NONE
	local hands = model and Grabbed.who(model)
	if not words or not model or model:GetAttribute("Dead") or hands ~= nil and hands ~= "duel" then
		return 0
	end
	local t = of(model)
	if t and t.story and not FIRST[group] then
		return 0
	end
	local now = Clock.now()
	if lastAt[group] and now - lastAt[group] < 0.9 and now >= lastAt[group] then -- two men do not shout the same thing in one breath
		return 0
	end
	name = name or model:GetAttribute("BarkName")
	local can, voiced = {}, {}
	for n, text in pairs(words) do
		local id = tostring(voice) .. "_" .. group .. "_" .. n
		if not never[id] and (name or not string.find(text, "{name}", 1, true)) then
			if string.find(text, "{name}", 1, true) then
				id ..= "_" .. tostring(name)
			end
			local one = { n = n, id = id, text = name and string.gsub(text, "{name}", (string.gsub(name, "%%", ""))) or text }
			table.insert(can, one)
			if voice and Lines.voice(id) then
				table.insert(voiced, one)
			end
		end
	end
	if #voiced > 0 then
		can = voiced
	end
	if #can == 0 then
		return 0
	end
	local old = lastOf[model] or {}
	lastOf[model] = old
	local pick = math.random(#can)
	if #can > 1 and (can[pick].n == old[group] or can[pick].n == lastAt[group .. "n"]) then
		pick = pick % #can + 1
		if #can > 2 and can[pick].n == old[group] then
			pick = pick % #can + 1
		end
	end
	local one = can[pick]
	old[group], lastAt[group], lastAt[group .. "n"] = one.n, now, one.n
	return (speak(one.id, nil, model, { words = one.text, shout = LOUD[group] or nil, bark = true, who = model:GetAttribute("Who") }, false))
end

-- ===== mouth and gestures =====
function V.speaking(who)
	local t = who ~= nil and of(who)
	if not t then
		return nil
	end
	return t.id, math.max(0, Clock.now() - t.start - t.early), t.len - t.early
end
local OPEN = { a = 0.95, e = 0.7, i = 0.55, o = 0.8, u = 0.5, y = 0.5, [" "] = 0, ["."] = 0, [","] = 0.05, ["?"] = 0, ["!"] = 0 }
function V.loud(who)
	local t = who ~= nil and of(who)
	if not t then
		return 0
	end
	local at = Clock.now() - t.start - t.early
	if at < 0 or at > t.len - t.early then
		return 0
	end
	local m = t.mouth
	if m and #m > 0 then
		local x = at * TABLE
		local i = math.floor(x)
		local a, b = (string.byte(m, i + 1) or 48) - 48, (string.byte(m, i + 2) or 48) - 48
		return (a + (b - a) * (x - i)) / 9
	end
	local text = t.text -- no voice yet: the letters he would be saying now
	local x = at / math.max(t.len - t.early, 0.1) * #text
	local i = math.floor(x)
	local a = OPEN[string.lower(string.sub(text, i + 1, i + 1))] or 0.3
	local b = OPEN[string.lower(string.sub(text, i + 2, i + 2))] or 0.3
	return a + (b - a) * (x - i)
end

-- ===== every frame =====
local still = false -- the game is paused
local ray = 0
RunService.Heartbeat:Connect(function(dt)
	if #talks == 0 then
		return
	end
	local paused = workspace:GetAttribute("PausedAt") ~= nil
	if paused ~= still then
		still = paused
		for _, t in ipairs(talks) do
			if t.e then
				if paused then
					t.e.s:Pause()
				else
					t.e.s:Resume()
				end
			end
		end
	end
	if paused then
		return
	end
	local now = Clock.now()
	ray += dt
	local check = ray > 0.25
	if check then
		ray = 0
	end
	for i = #talks, 1, -1 do
		local t = talks[i]
		if now - t.start >= t.len + 0.04 then
			close(t, false)
		elseif t.model and (not t.model.Parent or t.model:GetAttribute("Dead")) then -- he falls: not one word more
			close(t, true)
		elseif t.e and t.e.a then
			if typeof(t.at) == "Instance" and t.at.Parent then
				t.e.a.WorldPosition = Mix.spot(t.at)
			end
			if check then
				wall(t)
			end
		end
	end
end)
Grabbed.changed:Connect(function(model, who) -- a hand over his mouth, or he falls. In a fist fight he may talk
	if who ~= nil and who ~= "duel" then
		V.stop(model)
	end
end)

-- ===== a man who hums at his work: attribute Hum. The song breaks off when he speaks, falls or listens =====
local hums = setmetatable({}, { __mode = "k" })
local function hum(m)
	local on = m:GetAttribute("Hum") == true and not m:GetAttribute("Dead") and Grabbed.who(m) == nil and of(m) == nil
	local h = hums[m]
	if on and not h then
		hums[m] = Mix.loop(m:FindFirstChild("Head") or m, "hum", { group = Mix.G.Voice, fade = 0.5 })
	elseif not on and h then
		h:stop(0.12)
		hums[m] = nil
	end
end
humming = hum
local function watch(folder)
	local function man(m)
		if m:IsA("Model") then
			m:GetAttributeChangedSignal("Hum"):Connect(function()
				hum(m)
			end)
			hum(m)
		end
	end
	folder.ChildAdded:Connect(man)
	for _, m in ipairs(folder:GetChildren()) do
		man(m)
	end
end
for _, name in ipairs({ "Enemies", "Crowd", "StageCast" }) do
	local f = workspace:FindFirstChild(name)
	if f then
		watch(f)
	end
end
workspace.ChildAdded:Connect(function(f)
	if f.Name == "Enemies" or f.Name == "Crowd" or f.Name == "StageCast" then
		watch(f)
	end
end)

-- the voices of the part that runs
local function part()
	local id = workspace:GetAttribute("Mission")
	local own = id and filesOf(id) or NONE
	if #own == 0 then
		return
	end
	V.warm(own) -- nothing is thrown away any more: all voices stay ready (user, 30 Dec 2026)
end
workspace:GetAttributeChangedSignal("Mission"):Connect(part)
task.defer(part)
return V
