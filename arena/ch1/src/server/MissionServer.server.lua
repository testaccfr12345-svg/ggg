-- THE HIT: the director (server). One for the whole chapter. A part (mission or visit to the shop) is a table of beats: what happens when a beat starts, and what every event does in it.
-- Everything here can be thrown away and started again at any moment: each start has a number (turn), old threads see that theirs is over and stop.
--
-- A PART returns { id, version, data, start = beat, beats = { <beat> = { enter = list, on = { [event] = list }, tick = fn(G, dt) } }, on = { [event] = list }, tick = fn(G, dt), people = { WHO.. }, points = { [checkpoint] = {..} } }
--   more fields, all optional: map (else the one of Chapter), place = mark where he starts (else the first checkpoint, else PlayerStart), guns = list | function(G) (else all he owns by then), papers = { ids that count at the end },
--   keep = { flags that become facts when the part is over: what he did counts in later parts }, warm = { scenes that are loaded behind the title, before he sees anything }
--   data = { men = { WHO = { kind, at, look | mark, group, any numbers and words for his brain } }, checkpoints, marks, boxes, uses, looks, targets, drives, loot, rounds, choices, names, objectives, phone, lines, captions, hints, papers }
--   Places may stand in the map instead (folders Marks, Areas, Uses, Paths: see Places). A checkpoint is a mark of that name.
-- A LIST holds lines { word, ... } and functions fn(G). One after the other; what has to wait says so.
-- WORDS of the server
--   spawn WHO.. · clear WHO|group|nothing · order WHO|group, what, mark, more · reinforce group, { marks }, order = "attack", kind = "Soldier", n = 3
--   talk WHO, { id, pause, id }, state = · chatter WHO, { ids }, every = { a, b }, state =     a line is said by who the words name: YOU in his head, the others by their model, else over the radio
--   act WHO, name, seconds, { hold, look, mood } · look WHO, "you"|mark|WHO|false · walk WHO, mark, speed (wait = true: until he is there)
--   give tool, mag =, reserve = · take tool · ammo tool, n · carry { tools } (gun table: what he takes into the next mission) · peace on|off (no gun, no fist, walks at most `pace`)
--   body NAME, on|off|value (attribute of the player for guns, hands, brains: OneHand = his left hand is busy, Bag = the money on his back. Comes again after a fall)
--   flag name, value · alarm on|off, group · power zone, on|off · camera id, on|off · noise mark, reach · count key, n | "+1", of, "LABEL" · fact name, value (remembered in later parts)
--   vehicle name, path, options (wait = true: until it is there; path false: gone) · ride on|off, car =, seat =, stand =, limit =, at = mark
--   place mark (cut = true: without the black picture) · map name, mark (another map in the middle of the part) · checkpoint name, least = , now = true · save
--   clock s, "LABEL" | s | false (a clock that runs on through all beats and is kept at a checkpoint. It can jump. At zero: event clock) · fail | fail checkpoint (black and back, without a fall: he was too late, he lost somebody)
--   cover s (so loud that nobody hears a step or a shot) · dazzle mark|car, reach, half, seconds (headlights go on, men who look into them are blind)
--   go beat · wait s · thunder n · safe on · secret id · photo id · card id · finish · next id (no result screen; no id = what comes next in the chapter)
-- EVERY OTHER WORD goes to the client as it is (MissionClient.SHOW): objective text line caption toast mark music rain scene warm fx drive door lamps blink fade choice timer boss wave hack pick dial scope glass ring sign hint teach shake sound
--   wait = true: the list goes on when the client says it is over (scene at most 240 s, text 60, choice and puzzles 180, others 20)
-- EVENTS: enter:BOX leave:BOX · use:ID hold:ID free:ID (a use with Keep) · down:WHO dead:group seen:WHO · spotted alarm alarm:group calm:group · reached:WHO:mark · after:s · shot · chose:ID:n · hack:ID pick:ID dial:ID, left:ID (gave up), step:ID:n (a number, a pin), slip:ID:n (a mistake one hears)
--   count:KEY:n · broke:ID shotAt:ID · look:NAME away:ID car:NAME car:NAME:point glass:WHO rounds:WHO noblade · clock · flag:NAME:on|off (the brains changed something) · over:word:argument. What the client tells may also be written with event: in front.
--   In a beat each counts once (again = true in its list: every time), in `on` of the part every time (once = true: one time in the whole part).
-- A part he has done before is played again: results, papers and photos count, the story (CONTINUE, choices, rounds) stays where it stands.
-- G in functions: time pos speed crouch hand shotAt inside flags secrets photos facts counts chose fell again beat scene my book · now() clock() (seconds left) state(who) has(tool) alive(who|group) near(mark, r) at(mark) noise(reach, at) run(list) play(list) wait(s) event(name)
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
task.spawn(function() -- the story: from the first evening on Vargo wears Marco's necklace, the brother gets it back at the end. The film takes it off everybody (Film: OFF)
	local people = RS:WaitForChild("People", 30)
	local you, vargo = people and people:WaitForChild("YOU", 30), people and people:WaitForChild("VARGO", 30)
	local chain = you and you:FindFirstChild("Extra_Chain")
	if not (chain and vargo and you:FindFirstChild("Torso") and vargo:FindFirstChild("Torso")) or vargo:FindFirstChild("Extra_Chain") then
		return
	end
	local new, from, to = chain:Clone(), you.Torso, vargo.Torso
	for _, w in new:GetDescendants() do
		if w:IsA("JointInstance") or w:IsA("WeldConstraint") then
			w:Destroy()
		end
	end
	local long = 1.45 -- longer on him: the nut hangs under his own gold medal, over the waistcoat
	local size = chain.Size
	new.Size = Vector3.new(size.X * 1.12, size.Y * long, size.Z * 1.5)
	local at = from.CFrame:ToObjectSpace(chain.CFrame) * CFrame.new(0, -size.Y * (long - 1) / 2, -0.06)
	new.CFrame, new.Parent = to.CFrame * at, vargo
	local weld = Instance.new("Weld")
	weld.Part0, weld.Part1, weld.C0, weld.Parent = to, new, at, new
	chain:Destroy()
end)
local SS = game:GetService("ServerStorage")
local SSS = game:GetService("ServerScriptService")
local RunService = game:GetService("RunService")
local function need(name)
	return require(SSS:WaitForChild(name))
end
local Hub, Vitals, Loadout, Maps, Saves = need("EnemyHub"), need("Vitals"), need("Loadout"), need("Maps"), need("Saves")
local Places, Lines, Drive = require(RS:WaitForChild("Places")), require(RS:WaitForChild("Lines")), require(RS:WaitForChild("Drive"))
local Chapter, Voices = require(RS:WaitForChild("Missions"):WaitForChild("Chapter")), require(RS:WaitForChild("VoiceData"))
local Stealth, Senses = SSS:FindFirstChild("Stealth"), SSS:FindFirstChild("Senses") -- cameras, alarm, what is found, what is heard: only when the brains have it
Stealth, Senses = Stealth and require(Stealth), Senses and require(Senses)

local remote = RS:FindFirstChild("Mission") or Instance.new("RemoteEvent")
remote.Name, remote.Parent = "Mission", RS

local M, D, map, P, part -- the part, its places and words, the map in the world, the player, its line in the chapter
local turn, run = 0, 0 -- turn: new with every beat, run: new with every try
local beat, snap, first = nil, nil, nil
local did, done, timers, arrived, inside = 0, {}, {}, {}, {} -- did: how many lines of the beat's list have run
local once = {} -- events of the whole mission that count only once. Not in the flags: those become attributes of the map, and a name with ":" is an error there
local flags, secrets, photos, show = {}, {}, {}, {} -- show: what is on right now (objective, music, rain, timer, count ...), told again after a fall
local stats, knew, fell, used, facts, counts, chose, vehicles = {}, {}, {}, {}, {}, {}, {}, {} -- knew: men who knew about him, fell: men who are down and how, used: things that are gone
local men, boxes, uses = {}, {}, {} -- WHO -> the part he comes out of
local G = { my = {} } -- what a mission may use in its own functions. my: scratch paper of one beat
local lastHere, away, stopped = 0, false, false -- away: the app is in the background, stopped: he pressed pause
local lying = 0 -- seconds since he fell, only while his app is in front
local wanted, calm, falls, solid = nil, 0, 0, nil -- a checkpoint that waits for a quiet moment, seconds of quiet, falls since the last one, last good place
local dark, ride, idle, recalled = false, nil, 0, 0 -- dark: the list has faded to black, ride: he sits in a car, idle: seconds without any news
local loading -- a map is on its way
local clock -- { ends, label }: a clock of the part, it does not care about beats
local snaps, back = {}, nil -- every checkpoint of this part by its name, back = the one he has to go back to
local replay = false -- he plays a part again that lies behind him: the story stands where it stood, only results and finds count
local hunting = {} -- groups that look for him
local event, enterBeat, quit, keepStats
local went = {} -- every event of this beat so far: the mark of the way asks for it

local serial, told = 0, nil -- the last phase, in case the client was not there yet when it came
local function phase(p, info)
	serial += 1
	told = { p, info or {}, serial }
	workspace:SetAttribute("Phase", p)
	remote:FireClient(P, "phase", p, told[2], serial)
end
local function safe(why, on)
	Vitals.safe(P, why, on)
end
local unseen = {}
local function hidden(why, on) -- nobody notices him: he reads, a scene runs, his screen is still black
	unseen[why] = on or nil
	P:SetAttribute("Unseen", next(unseen) ~= nil or nil)
end
-- one broken line may cost that line, never the mission
local function guard(what, fn, ...)
	local ok, err = xpcall(fn, debug.traceback, ...)
	if not ok then
		warn("MISSION " .. tostring(M and M.id) .. "." .. tostring(beat) .. " " .. what .. ": " .. tostring(err))
	end
	return ok
end
-- a line goes to the client as two tables, its words and its options: a RemoteEvent loses the keys of a mixed one
local function split(a)
	local opts = {}
	for k, v in pairs(a) do
		if type(k) ~= "number" then
			opts[k] = v
		end
	end
	return table.move(a, 1, #a, 1, {}), opts
end
local function tellShow(a)
	remote:FireClient(P, "do", split(a))
end

-- ===== places =====
-- Marks, men and checkpoints as parts in ServerStorage.Places, so a brain gets a CFrame and the attributes of the mark in the map. The middle of a part is 0.5 over the ground.
local function places()
	local old = SS:FindFirstChild("Places")
	if old then
		old:Destroy()
	end
	local top, marks, people = Instance.new("Folder"), Instance.new("Folder"), Instance.new("Folder")
	top.Name, marks.Name, people.Name = "Places", "Marks", "Men"
	marks.Parent, people.Parent = top, top
	local function spot(name, cf, box, from)
		local p = Instance.new("Part")
		p.Name, p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.Transparency, p.Size = name, true, false, false, false, 1, Vector3.new(2, 1, 2)
		p.CFrame = cf + Vector3.new(0, 0.5, 0)
		for k, v in pairs(from and from:GetAttributes() or {}) do
			p:SetAttribute(k, v)
		end
		p.Parent = box
		return p
	end
	local inMap = map:FindFirstChild("Marks")
	local seen = {}
	local function mark(name)
		if not seen[name] then
			seen[name] = true
			spot(name, Places.mark(name), marks, inMap and inMap:FindFirstChild(name))
		end
	end
	for name in pairs(D.marks or {}) do
		mark(name)
	end
	for _, c in ipairs(D.checkpoints or {}) do
		if Places.mark(c.name) then
			mark(c.name)
		end
	end
	for _, p in ipairs(inMap and inMap:GetChildren() or {}) do
		if p:IsA("BasePart") then
			mark(p.Name)
		end
	end
	if Places.mark("PlayerStart") then
		mark("PlayerStart")
	end
	men = {}
	for name, man in pairs(D.men or {}) do
		man.voice = man.voice or Voices.men and Voices.men[name] -- he shouts in the voice he talks with
		local cf
		if man.at then
			local at = Vector3.new(man.at[1], man.at[2], man.at[3])
			cf = man.look and CFrame.lookAt(at, Vector3.new(man.look[1], at.Y, man.look[3])) or CFrame.new(at)
		else
			cf = Places.mark(man.mark or name)
		end
		if cf then
			local p = spot(name, cf, people, not man.at and inMap and inMap:FindFirstChild(man.mark or name))
			p:SetAttribute("Enemy", man.kind or "Soldier")
			p:SetAttribute("Who", name)
			p:SetAttribute("Group", man.group or name)
			for k, v in pairs(man) do -- his numbers (sees, k, hearWalk, fight, light ...) go along, his brain reads them from here
				local t = type(v)
				if t == "number" or t == "boolean" or t == "string" and k ~= "kind" and k ~= "group" then
					p:SetAttribute(k, v)
				end
			end
			men[name] = p
		elseif (man.map or M.map or part.map) == map.Name then -- map = he belongs to another map of this part
			warn("MISSION: no place for " .. name .. " (mark " .. tostring(man.mark or name) .. ")")
		end
	end
	top.Parent = SS
	boxes, uses = Places.boxes(), Places.uses()
end
local function anchor(on) -- in the menu and while a map is on its way there is nothing under his feet
	local root = P.Character and P.Character:FindFirstChild("HumanoidRootPart")
	if root then
		root.Anchored = on
	end
end
local function put(cf) -- cf = CFrame of a part of a mark
	local c = P.Character or P.CharacterAdded:Wait()
	local root = c:WaitForChild("HumanoidRootPart")
	c:PivotTo((cf + Vector3.new(0, 2.5, 0)) * root.CFrame:ToObjectSpace(c:GetPivot()))
	root.AssemblyLinearVelocity = Vector3.zero
	solid = nil
end
local function cp(name)
	return Hub.mark(name) or Hub.mark("PlayerStart")
end

-- ===== checkpoints =====
local function copy(t) -- tables inside too, the clock goes on in the old ones
	local out = {}
	for k, v in pairs(t) do
		out[k] = type(v) == "table" and copy(v) or v
	end
	return out
end
-- as plain text and numbers, for the save. Another version of the mission does not take it, and it is good for a day
local function pack(s)
	local alive = {}
	for _, p in ipairs(s.alive) do
		local more = p:GetAttribute("Extra")
		table.insert(alive, { p.Name, p:GetAttribute("At") or "", more and p:GetAttribute("Group") or nil, more and p:GetAttribute("Enemy") or nil })
	end
	local t = copy({ beat = s.beat, cp = s.cp, map = s.map, did = s.did, done = s.done, once = s.once, flags = s.flags, show = s.show, knew = s.knew, fell = s.fell, have = s.have, used = s.used,
		facts = s.facts, counts = s.counts, chose = s.chose, vehicles = s.vehicles, clock = s.clock, stats = stats })
	t.id, t.v, t.at, t.alive = M.id, M.version or 1, os.time(), alive
	return t
end
local EMPTY = { "done", "once", "flags", "show", "knew", "fell", "have", "used", "facts", "counts", "chose", "vehicles", "alive" }
local function full(s) -- a checkpoint written by hand (points) or by an older version has only some of the fields
	for _, k in ipairs(EMPTY) do
		s[k] = s[k] or {}
	end
	s.did, s.stats = s.did or 0, s.stats or { time = 0, falls = 0 }
	return s
end
local function unpack(t)
	if type(t) ~= "table" or t.id ~= M.id or t.v ~= (M.version or 1) or not M.beats[t.beat] or os.time() - (t.at or 0) > 86400 then
		return nil
	end
	return full(copy(t))
end
local function extra(who, group, kind) -- a man who does not stand in the data: one more of a wave
	if not men[who] then
		local p = Instance.new("Part")
		p.Name, p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.Transparency, p.Size = who, true, false, false, false, 1, Vector3.new(2, 1, 2)
		for k, v in pairs({ Enemy = kind, Who = who, Group = group, Extra = true }) do
			p:SetAttribute(k, v)
		end
		p.Parent = SS.Places.Men
		men[who] = p
	end
	return men[who]
end
local function guest(who, at) -- a man at another place than his own: reinforcements come through doors
	local p, mark = men[who], at and Hub.mark(at)
	if p and mark then
		p.CFrame = mark.CFrame
		p:SetAttribute("At", at)
	end
	return p
end
local function savePoint(a)
	snap = { beat = beat, cp = a[2], map = map.Name, least = a.least, did = did, done = table.clone(done), once = table.clone(once), flags = table.clone(flags), show = copy(show), knew = table.clone(knew),
		fell = table.clone(fell), used = table.clone(used), facts = table.clone(facts), counts = table.clone(counts), chose = table.clone(chose), vehicles = copy(vehicles),
		have = Loadout.have(P), alive = Hub.parts(), bodies = Hub.bodies(), clock = clock and { clock.ends - Hub.now(), clock.label } or nil }
	snaps[a[2]] = snap
	first = first or snap
	falls = 0
	workspace:SetAttribute("Falls", 0)
	workspace:SetAttribute("Checkpoint", a[2])
	if not replay then
		Saves.data(P).point = pack(snap)
		Saves.changed(P, "point", "part")
	end
	remote:FireClient(P, "cp", a[2])
end

-- ===== what a mission can do. { name, ... } in the data =====
local ACT = {}
local function sleep(s, over) -- in game time: it stands still while the game is paused
	local t = Hub.now() + s
	while Hub.now() < t do
		if over() then
			return false
		end
		task.wait(0.05)
	end
	return not over()
end
local function bring(p) -- one man into the world. A kind nobody knows may not stop the story: he counts as gone
	local kind, who = p:GetAttribute("Enemy"), p:GetAttribute("Who")
	local limit = os.clock() + 3
	while not Hub.known(kind) and os.clock() < limit do -- his brain may still be starting
		task.wait(0.1)
	end
	if Hub.known(kind) then
		Hub.spawn(p)
		return true
	end
	warn("MISSION: nobody knows the kind " .. tostring(kind) .. " (" .. tostring(who) .. "), he counts as gone")
	fell[who] = "missing"
	event("down:" .. who)
	if Hub.alive(p:GetAttribute("Group")) == 0 then
		event("dead:" .. p:GetAttribute("Group"))
	end
	return false
end
function ACT.spawn(a)
	for i = 2, #a do
		if not men[a[i]] then
			warn("MISSION: data.men has no " .. tostring(a[i]))
		elseif not Hub.first(a[i]) and not fell[a[i]] then
			bring(men[a[i]])
		end
	end
end
function ACT.reinforce(a, over) -- everybody of this group who is not there yet comes in through these marks and goes for him. kind and n: nameless men, <group>1, <group>2 ..
	local group, marks = a[2], type(a[3]) == "table" and a[3] or { a[3] }
	local list = {}
	for who, p in pairs(men) do
		if p:GetAttribute("Group") == group and not fell[who] and not Hub.first(who) then
			table.insert(list, who)
		end
	end
	table.sort(list)
	for i = 1, a.n or a.kind and 1 or 0 do
		local who = group .. i
		if not men[who] then
			extra(who, group, a.kind or "Soldier")
			table.insert(list, who)
		end
	end
	for i, who in ipairs(list) do
		local p = guest(who, marks[(i - 1) % math.max(1, #marks) + 1])
		if bring(p) then
			Hub.order(who, a.order or "attack", nil, a.more)
		end
		if i < #list and not sleep(a.gap or 0.35, over) then -- not out of the door as one block
			return
		end
	end
end
function ACT.clear(a) -- a man, a group, or everybody who still lives. Bodies stay
	Hub.clear(a[2], Hub.bodies())
end
function ACT.give(a)
	if Loadout.give(P, a[2], a.mag, a.reserve) then
		Saves.data(P).guns[a[2]] = Saves.data(P).guns[a[2]] or Loadout.full(a[2]) -- his from now on
		Saves.changed(P, "guns")
	end
end
function ACT.take(a)
	Loadout.take(P, a[2])
end
function ACT.ammo(a) -- { "ammo", "USP Compact", 24 }: found rounds go into the pocket
	Loadout.more(P, a[2], a[3])
	tellShow(a)
end
local worn = {} -- names of the attributes below
function ACT.body(a) -- { "body", "Bag" }: what he carries or can do right now, an attribute of the player for guns, hands, brains. It comes again after a fall and goes with the part
	local name, v = a[2], a[3]
	if v == nil or v == "on" then
		v = true
	elseif v == false or v == "off" then
		v = nil
	end
	worn[name] = true
	P:SetAttribute(name, v)
	show["body:" .. name] = v ~= nil and { { "body", name, v }, {} } or nil
end
function ACT.carry(a)
	Saves.data(P).carry = a[2]
	Saves.changed(P, "carry")
end
function ACT.flag(a)
	flags[a[2]] = a[3] == nil or a[3]
	Maps.flag(map, a[2], flags[a[2]])
end
local function onoff(v)
	return v == nil or v == true or v == "on"
end
function ACT.power(a) -- off: the lamps of this zone go out ("all" = every lamp), it is dark there for the brains too
	ACT.flag({ "flag", "dark_" .. tostring(a[2]), not onoff(a[3]) })
end
function ACT.camera(a) -- a guard camera. off: hacked, its picture stands still (flag hack_<id>, cameras read it). { "camera", id, "off", 20 }: only for so long
	if a[4] and not onoff(a[3]) and Stealth then
		Stealth.camera(a[2], false, a[4])
	else
		ACT.flag({ "flag", "hack_" .. tostring(a[2]), not onoff(a[3]) })
	end
end
function ACT.alarm(a) -- the whole place is awake, or gives up
	ACT.flag({ "flag", "alarm", onoff(a[2]) })
	if Stealth and Stealth.alarm then
		Stealth.alarm(onoff(a[2]), a[3])
	else
		Hub.order(a[3], onoff(a[2]) and "alarm" or "calm")
	end
	event(onoff(a[2]) and "alarm" or "calm")
end
function ACT.noise(a)
	local p = Hub.mark(a[2])
	if p then
		Hub.noise(p.Position + Vector3.new(0, 2, 0), a[3] or 30)
	end
end
function ACT.cover(a)
	Hub.cover(a[2] or 1)
	if Senses and Senses.mute then -- also a shot right beside them
		Senses.mute(a[2] or 1)
	end
end
function ACT.dazzle(a)
	local p = Hub.mark(a[2])
	local thing = not p and Places.thing(a[2])
	local cf = p and p.CFrame + Vector3.new(0, 2, 0) or thing and thing:GetPivot() * CFrame.new(0, 2, -7)
	if cf and Stealth and Stealth.dazzle then
		Stealth.dazzle(cf.Position, cf.LookVector, a[3] or 60, a[4] or 24, a[5] or 3)
	end
end
function ACT.clock(a)
	clock = a[2] and { ends = Hub.now() + a[2], label = a[3] or clock and clock.label } or nil
	tellShow({ "timer", clock and a[2] or false, clock and clock.label })
end
function ACT.checkpoint(a) -- least = { ["USP Compact"] = { 12, 24 } }: nobody has to start a fight again with an empty gun
	if snap and not a.now then
		wanted = a -- written as soon as nobody hunts him and he is well (see the tick), so nobody wakes up in a fight he cannot win
	else
		wanted = nil
		savePoint(a)
	end
end
function ACT.save()
	Saves.changed(P)
	Saves.flush(P)
end
function ACT.go(a)
	enterBeat(a[2])
end
function ACT.wait(a, over)
	sleep(a[2], over)
end
function ACT.thunder(a) -- the flash now, the clap 1.3 s later (client), and nobody hears steps under it (brains: Hub.deaf)
	Hub.thunder()
	tellShow(a)
end
function ACT.safe(a)
	safe("mission", onoff(a[2]))
end
local function found(set, name, id) -- found is found: also after a fall and in the next run
	if not set[id] then
		set[id] = true
		used[id] = true
		Maps.taken(map, used)
		remote:FireClient(P, "secret", id, name)
		Saves.data(P)[name][M.id .. ":" .. id] = true
		Saves.changed(P, name)
	end
end
function ACT.secret(a)
	found(secrets, "secrets", a[2])
end
function ACT.photo(a)
	found(photos, "photos", a[2])
end
function ACT.fact(a) -- choices that count later. Written into his book when the part is over
	facts[a[2]] = a[3] == nil or a[3]
end
function ACT.count(a) -- n = false: away with it
	local key, n = a[2], a[3]
	if n == false then
		counts[key], show["count:" .. key] = nil, nil
		tellShow(a)
		return
	end
	local step = type(n) == "string" and tonumber(n)
	counts[key] = step and (counts[key] or 0) + step or tonumber(n) or 0
	show["count:" .. key] = (not a[4] or counts[key] < a[4]) and { { "count", key, counts[key], a[4], a[5] }, {} } or nil -- all of them: nothing to show again after a fall
	tellShow({ "count", key, counts[key], a[4], a[5] })
	event("count:" .. key .. ":" .. counts[key])
end

-- ===== the end of a part =====
local left = {} -- rounds the client told last
local function following()
	return M.after or not replay and Chapter.after(M.id) or replay and Saves.data(P).part or nil
end
local function leave() -- what he takes with him: guns, choices, this part is done
	local book = Saves.data(P)
	book.done[M.id] = true
	if not replay then
		for _, e in ipairs(Loadout.have(P)) do
			local l = left[e[1]]
			book.guns[e[1]] = l and { l[1], l[2] } or book.guns[e[1]] or Loadout.full(e[1])
		end
		for _, name in ipairs(M.keep or {}) do
			facts[name] = flags[name] or nil
		end
		book.facts = table.clone(facts)
		book.point, book.part = nil, following() or part.kind ~= "test" and M.id or nil -- after the last one it stays: the shop is still open
	end
	Saves.changed(P)
	Saves.flush(P)
end
local function results() -- how this part went: the numbers of the end page, the best of them go into his book
	local people, seen, all = {}, 0, M.people
	if not all then -- everybody who could have noticed him
		all = {}
		for who, man in pairs(D.men or {}) do
			if man.kind ~= "Actor" and man.kind ~= "Crowd" then
				table.insert(all, who)
			end
		end
		table.sort(all)
	end
	for _, who in ipairs(all) do
		seen += knew[who] and 1 or 0
		table.insert(people, { who = who, seen = knew[who] == true, alive = fell[who] == nil or fell[who] == "beaten" }) -- beaten: he gave up and lives (GameRules.GUN_KILLS = false)
	end
	local book = Saves.data(P)
	local before = book.best[M.id]
	book.best[M.id] = Saves.better(before, { time = stats.time, seen = seen, falls = stats.falls })
	local papers, n = M.papers or Lines.papers(), 0
	for _, id in ipairs(papers) do
		n += secrets[id] and 1 or 0
	end
	return { id = M.id, title = part.title, n = part.n, time = stats.time, falls = stats.falls, seen = seen, people = people, secrets = secrets, papers = { n, #papers }, before = before }
end
function ACT.finish()
	-- owner, 29 Dec 2026: the chapter plays through, no page between two missions and none at its end. Only a test (Bot) still stops at the page and reads the numbers
	if part.kind ~= "test" and not (workspace:GetAttribute("Bot") and workspace:GetAttribute("EndPage") ~= false) then
		if Chapter.after(M.id) then
			return ACT["next"]({ "next" })
		end
		turn += 1 -- the chapter is over: the menu. CONTINUE goes to the shop that stays open, a tap on Chapter 1 is a new game
		leave()
		task.defer(quit)
		return
	end
	turn += 1
	local info = results()
	leave()
	-- after the last visit of the story the page is the end of the chapter, with what the last mission was
	if not Chapter.after(M.id) and facts.lastMission then
		info = table.clone(facts.lastMission)
		info.head, info.n, info.title = "END OF CHAPTER " .. Chapter.number, nil, Chapter.title
	end
	safe("end", true)
	local after = following()
	info.after = after and { id = after, title = Chapter.get(after).title, kind = Chapter.get(after).kind } or nil
	phase("end", info)
end
local start
ACT["next"] = function(a)
	turn += 1
	local id = a[2] or following()
	if part.kind == "mission" then -- no end page of its own (Mission 6 runs into the shop): its numbers are kept all the same
		local info = results()
		info.secrets, facts.lastMission = nil, not replay and info or facts.lastMission
	end
	leave()
	if id then
		task.defer(start, id, replay) -- this list belongs to a part that is over now
	else
		task.defer(quit)
	end
end

-- ===== talk =====
-- lines of one man or of several, one after the other. A number is a pause (the other end of his phone talks). He stops when he is not in this state any more, down or grabbed
local NOBODY = { YOU = "head", radio = "radio", phone = "phone", head = "head" }
local function speaks(who, state)
	local m = Hub.first(who)
	return m and not Hub.held(m) and (state == nil or m:GetAttribute("State") == state) and m or nil
end
local function mouth(l, who, cast) -- the model that says this line, or "radio" "phone" "head". cast: the name in the words -> the man here
	local by = cast and cast[l.who] or l.who
	if by == "YOU" then
		return nil, "head"
	elseif l.fx then
		return nil, l.fx
	elseif by and by ~= "MAN" and by ~= who then -- somebody else than the one the talk belongs to: he stands here, or he is only a voice
		if men[by] or Hub.first(by) then
			return speaks(by), nil
		end
		return nil, NOBODY[who or ""] or "radio"
	end
	local own = who and not NOBODY[who] and Hub.first(who)
	return own, not own and (NOBODY[who or ""] or not who and "radio") or nil
end
local function line(id, who, how, cast) -- how = "alone": he only mumbles, everything else is more important. Seconds until the next one
	local l = Lines.get(id)
	if not l then
		warn("MISSION: no line " .. tostring(id))
		return 0
	end
	local m, where = mouth(l, who, cast)
	if not m and not where then
		return 0 -- he is down: his line is left out, the others go on
	end
	if m then
		m:SetAttribute("Talk", l.id)
		m:SetAttribute("TalkAt", Hub.now())
	end
	remote:FireClient(P, "say", m, id, how, where)
	return l.stay
end
local talking = {} -- who -> the talk that runs, he does not mumble in between
function ACT.talk(a, over)
	local who = a[2] or "radio"
	local function stop()
		for _, m in pairs(a.cast or {}) do -- a talk of two ends as soon as one of them notices something
			if not speaks(m, a.state) then
				return true
			end
		end
		return over() or talking[who] ~= a or not NOBODY[who] and not speaks(who, a.state)
	end
	talking[who] = a
	local whole = true
	for _, x in ipairs(a[3]) do
		if stop() or not sleep(type(x) == "number" and x or line(x, who, nil, a.cast), stop) then
			whole = false
			break
		end
	end
	if talking[who] == a then
		talking[who] = nil
		if not whole then -- cut off in the middle: the voice stops too
			remote:FireClient(P, "hush", who)
		end
	end
	if whole then
		event("over:talk:" .. who)
	end
end
-- what he mumbles alone: every now and then one of the lines, never the same twice in a row
function ACT.chatter(a, over)
	local last
	task.spawn(function()
		while sleep(a.every[1] + math.random() * (a.every[2] - a.every[1]), over) do
			if not talking[a[2]] and speaks(a[2], a.state) then
				local id
				repeat
					id = a[3][math.random(#a[3])]
				until id ~= last or #a[3] == 1
				last = id
				line(id, a[2], "alone")
			end
		end
	end)
end

-- ===== what a man does. What his brain can do is in his brain, nobody else moves him =====
local function markOr(name)
	return type(name) == "string" and Hub.mark(name) or name
end
local OWN = { Street = true, Actor = true, Crowd = true } -- these brains write the attributes for the picture themselves
local function pose(who, fn)
	for _, m in ipairs(Hub.men(who)) do
		if not OWN[m:GetAttribute("Kind")] then
			fn(m)
		end
	end
end
function ACT.order(a) -- { "order", "MEMO", "walk", "Knuckle" }
	Hub.order(a[2], a[3], markOr(a[4]), a[5])
end
function ACT.walk(a, over)
	local who, mark = a[2], a[3]
	local there = false
	local c = Hub.Reached:Connect(function(m, name)
		there = there or name == mark and m:GetAttribute("Who") == who
	end)
	Hub.order(who, "walk", markOr(mark), a[4])
	if a.wait then
		local limit = Hub.now() + (a.limit or 30)
		while not there and not over() and Hub.now() < limit and speaks(who) do
			task.wait(0.05)
		end
	end
	c:Disconnect()
end
function ACT.act(a) -- { "act", "CONTA", "sit_down", 1.2, { hold = "phone", look = "you" } }
	local o = type(a[5]) == "table" and a[5] or a
	Hub.order(a[2], "act", a[3], { len = a[4], hold = o.hold, look = o.look, mood = o.mood })
	pose(a[2], function(m)
		m:SetAttribute("Act", a[3] or nil)
		m:SetAttribute("ActLen", a[4])
		m:SetAttribute("ActAt", Hub.now())
		for k, name in pairs({ hold = "Hold", look = "LookAt", mood = "Mood" }) do
			if o[k] ~= nil then
				m:SetAttribute(name, o[k] or nil)
			end
		end
	end)
end
function ACT.look(a)
	Hub.order(a[2], "look", a[3])
	pose(a[2], function(m)
		m:SetAttribute("LookAt", a[3] or nil)
	end)
end

-- ===== the player goes somewhere =====
function ACT.place(a)
	local p, mine = Hub.mark(a[2]), run
	if not p then
		warn("MISSION: place: no mark " .. tostring(a[2]))
		return
	end
	local function gone()
		return run ~= mine
	end
	local black = dark or a.cut
	if not black then
		tellShow({ "fade", "out", 0.25 })
		if not sleep(0.3, gone) then
			return
		end
	end
	put(p.CFrame)
	tellShow({ "place", a[2], look = p.CFrame.LookVector })
	if not black and sleep(0.2, gone) then
		tellShow({ "fade", "in", 0.35 })
	end
end
function ACT.fade(a, over)
	dark = a[2] == "out" or a[2] == 1
	tellShow(a)
	if a.wait then
		sleep(a[3] or 0.3, over)
	end
end
local function where(name) -- the car right now, its axles
	local model, v = Places.thing(name), vehicles[name]
	if not model then
		return nil
	end
	if v and v.path and not v.there then
		return Drive.where(v.path, Hub.now() - v.at, v.o), model
	end
	return model:GetPivot(), model
end
function ACT.vehicle(a, over) -- the client draws the way, here it is a thing with a place: at the end of its way it stands there for everybody
	local name, path = a[2], a[3]
	local model = Places.thing(name)
	if not model then
		warn("MISSION: no vehicle " .. tostring(name))
		return
	end
	local _, o = split(type(a[4]) == "table" and a[4] or a)
	o.wait = nil
	if not path then
		vehicles[name] = { path = false, there = true }
		Maps.park(model, CFrame.new(0, -200, 0))
		tellShow({ "vehicle", name, false })
		return
	end
	o.axles = Drive.axles(model)
	local mine = { path = path, o = o, at = Hub.now(), there = false }
	vehicles[name] = mine
	o.at = mine.at
	remote:FireClient(P, "do", { "vehicle", name, path }, o)
	local W = Drive.way(path, o)
	if W.loop then
		return
	end
	local my = run
	local function arrive()
		if sleep(W.time - (Hub.now() - mine.at), function()
			return run ~= my or vehicles[name] ~= mine
		end) then
			mine.there = true
			Maps.park(model, W.stop and Drive.where(path, W.time, o) or CFrame.new(0, -200, 0))
			event("car:" .. name)
		end
	end
	if a.wait then
		arrive()
	else
		task.spawn(arrive)
	end
end
function ACT.ride(a) -- he sits in a car (or stands in it). Here his body goes along ten times a second, the client moves it with every picture
	local on = onoff(a[2])
	ride = on and { car = a.car, seat = a.seat, stand = a.stand, limit = a.limit } or nil
	show.ride = on and { split(a) } or nil
	P:SetAttribute("Riding", on or nil)
	if on then
		anchor(true)
		tellShow(a)
		return
	end
	tellShow(a) -- first his client lets go of the seat and puts himself beside the car, else it would pull him back into it
	anchor(false)
	local p, mine = a.at and Hub.mark(a.at), run
	if p then
		put(p.CFrame)
		task.delay(0.6, function()
			local root = P.Character and P.Character:FindFirstChild("HumanoidRootPart")
			if run == mine and not ride and root and (root.Position - p.Position).Magnitude > 9 then
				put(p.CFrame)
			end
		end)
	end
end

-- everything else is shown by the client. wait = true: go on when he says it is over
local WAIT = { scene = 240, text = 60, choice = 180, hack = 180, pick = 180, dial = 180, line = 30, card = 60 }
local KEEP = { objective = true, music = true, rain = true, timer = true, boss = true, scope = true, glass = true, peace = true }
local function showNow(a, over)
	local name = a[1]
	local id = name .. ":" .. tostring(a[#a])
	arrived[id] = nil
	if KEEP[name] then
		show[name] = a[2] ~= false and a[2] ~= "off" and a[2] ~= nil and { split(a) } or nil
	end
	tellShow(a)
	if a.wait then
		local limit = Hub.now() + (WAIT[name] or 20) -- game time: a phone call in the middle of the film does not end the film
		local film = name == "scene"
		if film then
			safe("scene", true)
			hidden("scene", true)
			G.scene = true
		end
		while not arrived[id] and not over() and Hub.now() < limit do
			task.wait()
		end
		if not arrived[id] and not over() then -- the client never said that it is through: he stood there and nothing went on
			warn("MISSION stuck: waited " .. (WAIT[name] or 20) .. " s for " .. id .. " in " .. tostring(M and M.id) .. "/" .. tostring(beat))
		end
		if film then
			safe("scene", false)
			hidden("scene", false)
			G.scene = false
		end
	end
end
setmetatable(ACT, { __index = function()
	return showNow
end })
-- after a fall everything is put back as it was at the checkpoint. Of the beat's list only this runs again: what goes on for a while, functions, and lines with always = true
local AGAIN = { chatter = true, order = true, act = true, look = true, walk = true }

local function perform(list, whole, again, mine, my) -- whole = goes on when the beat changes (secrets), again = after a fall: lines up to here had run before
	my, mine = my or turn, mine or run
	local function over()
		return run ~= mine or not whole and turn ~= my
	end
	for i, a in ipairs(list or {}) do
		if over() then
			return
		end
		local fn = type(a) == "function"
		if not again or i > again or fn or a.always or AGAIN[a[1]] then
			if fn then
				if not guard("function " .. i, a, G) and sleep(1, over) then -- something was not there yet: one more try, the story hangs on some of these
					guard("function " .. i .. " again", a, G)
				end
			else
				guard("line " .. i .. " " .. tostring(a[1]), ACT[a[1]], a, over)
			end
		end
		if not whole and not over() and list == M.beats[beat].enter then
			did = math.max(did, i)
		end
	end
end
function G.run(list) -- beside everything else
	task.spawn(perform, list)
end
function G.play(list) -- one after the other: the function goes on when the list is through
	perform(list)
end
function G.wait(s) -- game time. false = the beat is over
	local my, mine = turn, run
	return sleep(s, function()
		return run ~= mine or turn ~= my
	end)
end
function G.event(name)
	event(name)
end
G.now = Hub.now
function G.clock() -- seconds left on the clock of the part
	return clock and math.max(0, clock.ends - Hub.now()) or nil
end
function G.noise(reach, at) -- he makes a noise: steps on salt, a chair
	Hub.noise(at or G.pos, reach)
end
function G.state(who)
	local m = Hub.first(who)
	return m and m:GetAttribute("State")
end
function G.has(name) -- carries it, in the hand or not
	return P ~= nil and Loadout.find(P, name) ~= nil
end
function G.alive(who) -- how many of them
	return Hub.alive(who)
end
function G.at(name)
	local p = Hub.mark(name)
	return p and p.Position - Vector3.new(0, 0.5, 0)
end
function G.near(name, r)
	local at = G.at(name)
	return at ~= nil and (G.pos - Vector3.new(at.X, G.pos.Y, at.Z)).Magnitude < r and math.abs(G.pos.Y - 3 - at.Y) < 6
end
function enterBeat(id, s) -- s = the checkpoint after a fall
	local B = M.beats[id]
	if not B then
		warn("MISSION: " .. M.id .. " has no beat " .. tostring(id))
		return
	end
	turn += 1
	beat, did, done = id, s and s.did or 0, s and table.clone(s.done) or {}
	G.flags, G.fell, G.since, G.again, G.beat, G.scene, G.facts, G.counts, G.chose = flags, fell, Hub.now(), s ~= nil, id, false, facts, counts, chose
	table.clear(G.my)
	table.clear(timers)
	table.clear(went)
	table.clear(inside) -- who already stands in a box when the beat starts has to be seen again
	idle, recalled = 0, 0
	for name in pairs(B.on or {}) do
		local wait = tonumber(string.match(name, "^after:(.+)"))
		if wait then
			timers[name] = Hub.now() + wait
		end
	end
	workspace:SetAttribute("Beat", id)
	remote:FireClient(P, "beat", id, s ~= nil)
	task.spawn(perform, B.enter, false, s and s.did)
end
function event(name) -- did anybody want it, will he want it again
	if workspace:GetAttribute("Phase") ~= "play" then
		return false, false
	end
	idle, recalled = 0, 0
	went[name] = true
	local B = M.beats[beat]
	local mine, all = B.on and B.on[name], M.on and M.on[name]
	local took, again = false, false
	if mine and (mine.again or not done[name]) then
		done[name] = true
		took, again = true, mine.again == true
		task.spawn(perform, mine)
	end
	if all and not (all.once and once[name]) then
		if all.once then
			once[name] = true -- part of the snapshot, so that a retry from before it hears it again
		end
		took, again = true, again or not all.once
		task.spawn(perform, all, true)
	end
	return took, again
end

-- ===== start, fall, start again =====
local function fresh(at) -- at = the checkpoint he stands at
	stopped, away, lastHere, wanted, calm, dark, ride, idle, recalled = false, false, os.clock(), nil, 0, false, nil, 0, 0
	clock, back = nil, nil
	table.clear(unseen)
	table.clear(talking)
	table.clear(hunting)
	P:SetAttribute("Riding", nil)
	for name in pairs(worn) do
		P:SetAttribute(name, nil)
	end
	G.pos, G.speed, G.crouch, G.time, G.inside, G.secrets, G.photos, G.hand, G.book = at and cp(at) and cp(at).Position or Vector3.zero, 0, false, 0, inside, secrets, photos, nil, Saves.data(P)
	Vitals.heal(P)
	P:SetAttribute("Unseen", nil)
	Hub.pause(false)
end
local function load(name, info, go) -- another map stands in the world before anything goes on. Both sides say when they are through
	local mine = { go = go }
	loading = mine
	Hub.pause(true)
	safe("loading", true) -- nobody falls between two places
	info.map = name
	phase("loading", info)
	task.spawn(function()
		local limit = os.clock() + 1.5
		while loading == mine and not mine.dark and os.clock() < limit do -- his screen gets black first
			task.wait()
		end
		if loading ~= mine then
			return
		end
		anchor(true)
		Hub.clear()
		local ok, err = pcall(function()
			map = Maps.load(name)
			places()
		end)
		if not ok then
			warn("MISSION: " .. tostring(err))
			loading = nil
			quit()
			return
		end
		limit = os.clock() + 400 -- a slow phone downloads for more than a minute the first time
		while loading == mine and not mine.ready and os.clock() < limit do
			task.wait()
		end
		if loading == mine then
			loading = nil
			guard("begin", go)
		end
	end)
end
function ACT.map(a) -- { "map", "Map_Church", "Door" }: the flags stay, the men of the old one are gone
	local mine, there = run, false
	load(a[2], { id = M.id, short = true }, function()
		vehicles, ride, dark, solid, lastHere = {}, nil, false, nil, os.clock()
		Maps.flags(map, flags)
		Maps.taken(map, used)
		Maps.fallen(map, {})
		local p = cp(a[3])
		if p then
			put(p.CFrame)
		end
		anchor(false)
		Hub.pause(false)
		safe("loading", false)
		there = true
		phase("play", { cp = a[3], look = p and p.CFrame.LookVector, beat = beat, moved = true })
	end)
	while not there and run == mine do
		task.wait()
	end
end
local function restore(s)
	run += 1
	turn += 1
	if s.map and s.map ~= map.Name then -- the checkpoint lies on another map of this part
		load(s.map, { id = M.id, title = part.title, short = true }, function()
			restore(s)
		end)
		return
	end
	fresh(s.cp)
	Hub.clear(nil, s.bodies)
	local loose = workspace:FindFirstChild("Loose")
	if loose then
		loose:ClearAllChildren()
	end
	flags, once, show, knew, fell, used = table.clone(s.flags), table.clone(s.once), copy(s.show), table.clone(s.knew), table.clone(s.fell), table.clone(s.used)
	facts, counts, chose, vehicles = table.clone(s.facts), table.clone(s.counts), table.clone(s.chose), copy(s.vehicles)
	for id in pairs(secrets) do
		used[id] = true
	end
	for id in pairs(photos) do
		used[id] = true
	end
	Maps.home()
	Maps.flags(map, flags)
	Maps.taken(map, used)
	Maps.fallen(map, fell)
	Loadout.set(P, s.have)
	put(cp(s.cp).CFrame)
	anchor(false)
	hidden("start", true) -- his screen is still black: nobody finds him in that second
	local mine = run
	task.delay(1.4, function()
		if run == mine then
			hidden("start", false)
		end
	end)
	snap, snaps[s.cp] = s, s
	if s.clock then
		ACT.clock({ "clock", s.clock[1], s.clock[2] })
	end
	workspace:SetAttribute("Checkpoint", s.cp)
	workspace:SetAttribute("Falls", math.min(falls, 3))
	workspace:SetAttribute("Run", run)
	phase("play", { cp = s.cp, again = true, look = cp(s.cp).CFrame.LookVector, beat = s.beat })
	local back = {}
	for _, e in ipairs(s.alive) do -- a part, his name, or { WHO, mark, group, kind } out of the save
		if type(e) == "string" then
			e = { e }
		end
		if type(e) == "table" and e[4] then
			extra(e[1], e[3], e[4])
		end
		local p = typeof(e) == "Instance" and men[e.Name] or type(e) == "table" and guest(e[1], e[2]) or nil
		if p then
			table.insert(back, p)
			if bring(p) and p:GetAttribute("At") then
				Hub.order(p:GetAttribute("Who"), "attack")
			end
		end
	end
	s.alive = back
	for name, v in pairs(vehicles) do -- what had started before stands where it wanted to go
		local model = Places.thing(name)
		if model then
			v.there = true
			local stop = v.path and Drive.way(v.path, v.o).stop
			Maps.park(model, stop and Drive.where(v.path, Drive.time(v.path, v.o), v.o) or CFrame.new(0, -200, 0))
			remote:FireClient(P, "do", { "vehicle", name, stop and v.path or false }, { put = true })
		end
	end
	for _, v in pairs(show) do
		if v[1][1] == "ride" then
			local a = table.clone(v[1])
			for k, x in pairs(v[2]) do
				a[k] = x
			end
			ACT.ride(a)
		elseif v[1][1] == "body" then
			ACT.body(v[1])
		else
			remote:FireClient(P, "do", v[1], v[2])
		end
	end
	enterBeat(s.beat, s)
end
local function guns() -- what he has in his hands when a part begins
	local book, want = Saves.data(P), M.guns
	if type(want) == "function" then
		want = want(G)
	end
	local own = Chapter.owned(M.id)
	want = want or part.kind == "visit" and {} or part.kind == "mission" and book.carry or own
	local list = {}
	for _, e in ipairs(want) do
		local name = type(e) == "table" and e[1] or e
		local full, kept = Loadout.full(name), book.guns[name]
		if SS:WaitForChild("Tools"):FindFirstChild(name) then
			table.insert(list, { name, type(e) == "table" and e[2] or full[1], type(e) == "table" and e[3] or kept and full[2] > 0 and math.clamp(kept[2] or 0, full[2] // 2, full[2] * 2) or full[2] })
		end
	end
	return list
end
local function mine(set) -- "M1:S1" -> S1, only those of this part
	local out = {}
	for key in pairs(set) do
		local id, name = string.match(key, "^([^:]+):(.+)$")
		if id == M.id then
			out[name] = true
		end
	end
	return out
end
local function begin(saved)
	local s = unpack(saved)
	local at = M.place or D.checkpoints and D.checkpoints[1] and D.checkpoints[1].name or "PlayerStart"
	local book = Saves.data(P)
	flags, once, show, knew, fell, used, counts, chose, vehicles = {}, {}, {}, {}, {}, {}, {}, {}, {}
	secrets, photos, facts = mine(book.secrets), mine(book.photos), table.clone(book.facts)
	G.facts, G.book = facts, book
	first = full({ beat = M.start, cp = at, map = map.Name, facts = table.clone(facts), have = guns(), bodies = {} })
	if s then
		stats = s.stats
		restore(s)
		return
	end
	fresh(at)
	for id in pairs(secrets) do
		used[id] = true
	end
	Hub.clear()
	Maps.home()
	Maps.flags(map, flags)
	Maps.taken(map, used)
	Maps.fallen(map, fell)
	Loadout.set(P, first.have)
	local spot = cp(at)
	if spot then
		put(spot.CFrame)
	else
		warn("MISSION: " .. M.id .. " has no place to start, neither a checkpoint nor PlayerStart")
	end
	anchor(false)
	phase("play", { cp = at, look = spot and spot.CFrame.LookVector, beat = M.start })
	enterBeat(M.start)
end
local born
local begun = {} -- parts he has started since he came
function start(id, goOn, hand) -- hand = a checkpoint written by hand (tests)
	local box = RS.Missions:FindFirstChild(id)
	if not box then
		warn("MISSION: there is no part " .. tostring(id))
		if workspace:GetAttribute("Phase") ~= "menu" then
			quit()
		end
		return
	end
	local ok, made = pcall(require, box)
	if not ok or type(made) ~= "table" or not made.beats then
		warn("MISSION: the part " .. id .. " does not start: " .. tostring(made))
		if workspace:GetAttribute("Phase") ~= "menu" then
			quit()
		end
		return
	end
	run += 1
	turn += 1
	M, part = made, Chapter.get(id)
	D = M.data or {}
	M.data = D
	workspace:SetAttribute("Mission", id)
	workspace:SetAttribute("Beat", nil)
	falls, snap, first, left, snaps = 0, nil, nil, {}, {}
	stats = { time = 0, falls = 0 }
	local book = Saves.data(P)
	replay = book.done[id] == true and book.part ~= id
	local point = hand or goOn and not replay and book.point and book.point.id == id and book.point or nil
	if part.kind ~= "test" and not replay then
		book.part = id
		Saves.changed(P, "part")
	end
	if not born then -- he fell out of the world: Roblox gives him a new body, the mission puts it back
		born = P.CharacterAdded:Connect(function(c)
			local root = c:WaitForChild("HumanoidRootPart")
			local now = workspace:GetAttribute("Phase")
			if now ~= "play" and now ~= "down" and now ~= "free" then
				root.Anchored = true
				return
			end
			task.wait(0.2)
			if (snap or first) and now ~= "free" and P.Character == c then
				restore(snap or first)
			end
		end)
	end
	workspace:SetAttribute("Run", run)
	local warm = point == nil and not begun[id] and (M.warm or part.warm) or nil -- the film at the beginning comes once
	begun[id] = true
	load(point and point.map or M.map or part.map or "Map_" .. id, { id = id, title = part.title, day = part.day, line = part.line, kind = part.kind, n = part.n, goOn = point ~= nil, warm = warm }, function()
		begin(point)
	end)
end
function keepStats() -- his time and his falls go on where they were, also when he quits and continues
	local point = Saves.data(P) and Saves.data(P).point
	if M and point and point.id == M.id and not replay then
		point.stats = copy(stats)
		Saves.changed(P, "point")
	end
end
function quit() -- back to the menu. His missions stay, the checkpoint does not: when he plays again this mission begins at its first second (owner, 30 Dec 2026)
	local book = Saves.data(P)
	if M and book and book.point and book.point.id == M.id and not replay then
		book.point = nil
		Saves.changed(P, "point")
	end
	turn += 1
	run += 1
	loading = nil
	fresh()
	Hub.clear()
	Loadout.set(P, {})
	anchor(true)
	M, beat, snap, first = nil, nil, nil, nil
	for _, name in ipairs({ "Mission", "Beat", "Checkpoint" }) do
		workspace:SetAttribute(name, nil)
	end
	Maps.clear()
	workspace:SetAttribute("Run", run) -- whatever still runs for this try stops (smoke, fights, sounds)
	phase("menu")
end

-- ===== the world talks =====
local lastNews = {} -- a word may come from the brains and from us in the same moment: it counts once
local function report(word)
	if os.clock() - (lastNews[word] or -9) > 0.4 then
		lastNews[word] = os.clock()
		local name, on = string.match(word, "^flag:([%w_]+):(o[nf]+)$") -- a man has turned a lamp on again: the map shows it already, here it is remembered
		if name and M then
			flags[name] = on == "on" or nil
		end
		event(word)
	end
end
Hub.Died:Connect(function(m, how)
	local who, group = m:GetAttribute("Who"), m:GetAttribute("Group")
	if who and M then
		fell[who] = how
		Maps.fallen(map, fell)
		event("down:" .. who)
	end
	if group and M and Hub.alive(group) == 0 then
		event("dead:" .. group)
	end
end)
local HUNTS = { alert = true, warn = true, combat = true, search = true }
Hub.Alarm:Connect(function(m, s)
	if not M then
		return
	end
	local who, group = m:GetAttribute("Who"), tostring(m:GetAttribute("Group"))
	if who and (s == "warn" or s == "combat") and not knew[who] then -- he knows about him: counts at the end
		knew[who] = true
		event("seen:" .. who)
	end
	if s == "combat" then
		report("spotted")
		report("alarm")
		report("alarm:" .. group)
	end
	if HUNTS[s] then
		hunting[group] = true
	elseif hunting[group] and Hub.calm(group) then
		hunting[group] = nil
		report("calm:" .. group)
	end
end)
Hub.Reached:Connect(function(m, mark)
	event("reached:" .. tostring(m:GetAttribute("Who")) .. ":" .. tostring(mark))
end)
Hub.Said:Connect(function(m, words)
	local l = Lines.get(words)
	if l then
		m:SetAttribute("Talk", l.id)
		m:SetAttribute("TalkAt", Hub.now())
	end
	remote:FireAllClients("say", m, words)
end)
Hub.News:Connect(report)
local function lost(kind, name) -- he lies on the ground, or it went wrong: black, a line of help, and once more from the checkpoint
	if workspace:GetAttribute("Phase") == "play" then
		stats.falls += 1
		falls += 1
		turn += 1
		lying = 0
		back = snaps[name or ""]
		keepStats()
		phase("down", { kind = kind, falls = falls, beat = beat })
	end
end
Vitals.Down:Connect(function(_, kind)
	lost(kind)
end)
function ACT.fail(a)
	safe("fail", true) -- until he stands at the checkpoint again
	lost("lost", a[2])
end
local function hold() -- the world stands still while he paused it or while his app is away
	local on = stopped or away
	Hub.pause(on)
	safe("still", on)
end
local acc, heard = 0, nil -- heard: the last shot of the player the mission knows
local sick = {} -- tick function -> beat it threw in: reported once per beat, the timers and the next tick go on
local function carried(root) -- his body goes with the car he sits in
	local cf, model
	if ride.car then
		cf, model = where(ride.car)
		cf = cf and cf * Drive.seat(model, ride.seat)
	else
		local p = Hub.mark(ride.seat)
		cf = p and p.CFrame - Vector3.new(0, 0.5, 0)
	end
	if cf then
		local look = cf.LookVector * Vector3.new(1, 0, 1)
		local at = cf.Position + Vector3.new(0, ride.stand and 3 or 1, 0)
		root.CFrame = CFrame.lookAt(at, at + (look.Magnitude > 0.01 and look or -Vector3.zAxis))
	end
end
RunService.Heartbeat:Connect(function(dt)
	local now = workspace:GetAttribute("Phase")
	if now == "down" and os.clock() - lastHere < 1.5 then -- his client should ask for a new try after 0.9 s. It is there but says nothing: then without it
		lying += dt
		if lying > 6 then
			warn("MISSION: no retry came, starting again by itself")
			lying = 0
			restore(back or snap or first)
		end
	end
	if now ~= "play" or not M then
		return
	end
	if not away and os.clock() - lastHere > 1.5 then -- a call, another app, the lift: nobody gets shot meanwhile
		away = true
		hold()
	end
	if Hub.paused then
		return
	end
	stats.time += dt
	acc += dt
	if acc < 0.1 then
		return
	end
	local step = acc
	acc = 0
	local root, hum = P.Character and P.Character:FindFirstChild("HumanoidRootPart"), Vitals.hum(P)
	if not (root and hum) then
		return
	end
	if ride then
		carried(root)
	end
	local at, v = root.Position, root.AssemblyLinearVelocity
	if at.Y < (D.bottom or map:GetAttribute("Bottom") or -20) then -- under the map: back to the last good place, nothing lost
		tellShow({ "blink", 0.3 })
		put(solid or cp(snap and snap.cp or first.cp).CFrame)
		return
	elseif math.abs(v.Y) < 0.5 and hum.FloorMaterial ~= Enum.Material.Air then
		solid = root.CFrame - Vector3.new(0, 2.5, 0)
	end
	calm = Hub.calm() and hum.Health >= 0.6 * hum.MaxHealth and calm + step or 0
	if wanted and calm >= 2 then
		local a = wanted
		wanted = nil
		savePoint(a)
	end
	for name, list in pairs(boxes) do
		local there = false
		for _, b in ipairs(list) do
			there = there or Places.inside(b, at)
		end
		if there ~= (inside[name] == true) then
			inside[name] = there or nil
			event((there and "enter:" or "leave:") .. name)
		end
	end
	local tool = P.Character:FindFirstChildOfClass("Tool")
	G.pos, G.speed, G.crouch, G.time, G.hand = at, Vector3.new(v.X, 0, v.Z).Magnitude, P.Character:GetAttribute("Crouching") == true, Hub.now() - G.since, tool and tool.Name
	local shot = P:GetAttribute("ShotAt")
	G.shotAt = shot
	if shot ~= heard then
		heard = shot
		event("shot")
	end
	if clock and Hub.now() >= clock.ends then
		clock = nil
		tellShow({ "timer", false })
		event("clock")
	end
	for _, tick in ipairs({ M.beats[beat].tick or false, M.tick or false }) do -- M.tick: rules that hold in every beat (thunder)
		if tick then
			local ok, err = xpcall(tick, debug.traceback, G, step)
			if not ok and sick[tick] ~= beat then
				sick[tick] = beat
				warn("MISSION tick of " .. tostring(beat) .. ": " .. tostring(err))
			end
		end
	end
	local due = {}
	for name, t in pairs(timers) do
		if Hub.now() >= t then
			table.insert(due, name)
		end
	end
	for _, name in ipairs(due) do -- one of them may start another beat with its own timers
		if timers[name] then
			timers[name] = nil
			event(name)
		end
	end
	-- nothing happens any more: the objective again after 45 s, after 90 s and then every 60 s also the red mark
	idle = (calm > 0 and not G.scene and not next(talking) and not next(unseen) and not ride) and idle + step or idle
	if show.objective and idle > (recalled == 0 and 45 or 30 + 60 * recalled) then
		recalled += 1
		local n = show.objective[1][2]
		local target = recalled > 1 and (D.targets and D.targets[n]) and (type(D.targets[n]) == "string" and D.targets[n] or "Target" .. n) or nil
		tellShow({ "recall", target })
	end
end)

-- ===== the way: the attribute WayAt of the world = where he has to go next, nil = nowhere (Missions.Way says it, HudText draws it) =====
local Way = require(RS.Missions:WaitForChild("Way"))
local function may(need) -- the same rule as in Props
	for word in string.gmatch(tostring(need or ""), "[^,]+") do
		local no, name = string.match(word, "^(!?)(.+)$")
		local has = flags[name] and flags[name] ~= 0 or G.has(name)
		if (no == "!") == (has and true or false) then
			return false
		end
	end
	return true
end
local function middle(list, from) -- the nearest of these boxes
	local best, far
	for _, b in ipairs(list or {}) do
		local at = b.cf.Position
		local d = (at - from).Magnitude
		if not far or d < far then
			best, far = at, d
		end
	end
	return best
end
local function target(word) -- -> done, place or nil
	local plain, off = string.match(word, "^([^!]+)!?(.*)$")
	local kind, name = string.match(plain, "^(%a+):(.+)$")
	if went[plain] or off ~= "" and flags[off] then
		return true
	elseif kind == "enter" then
		return inside[name] == true, middle(boxes[name], G.pos)
	elseif kind == "use" then
		local u = uses[name] or Places.uses()[name]
		if used[name] then
			return true
		end
		return false, u and may(u.need) and u.at or nil
	elseif kind == "down" or kind == "man" then
		if kind == "down" and fell[name] then
			return true
		end
		local man = Places.man(name)
		return false, man and man:GetPivot().Position + Vector3.new(0, 1.5, 0) or nil
	end
	local cf = Places.mark(name)
	return false, cf and cf.Position + Vector3.new(0, 3, 0) or nil
end
local function nextPlace()
	local steps = Way[M.id] and Way[M.id][beat]
	if not steps then
		if string.match(M.id, "^H%d") and not flags.riding then -- the shop: the thing that waits for his hand
			for id, u in pairs(Places.uses()) do
				if flags["on_" .. id] and not used[id] then
					return u.at
				end
			end
		end
		return nil
	end
	for _, step in ipairs(steps) do
		local best, far, open = nil, nil, false
		for word in string.gmatch(step, "[^|]+") do
			local through, at = target(word)
			open = open or not through
			local d = not through and at and (at - G.pos).Magnitude
			if d and (not far or d < far) then
				best, far = at, d
			end
		end
		if open then
			return best
		end
	end
	return nil
end
task.spawn(function()
	while true do
		task.wait(0.3)
		local at = nil
		if M and beat and workspace:GetAttribute("Phase") == "play" and not G.scene and G.pos then
			local ok, got = pcall(nextPlace)
			if ok then
				at = got
			elseif not once.way then
				once.way = true
				warn("MISSION way: " .. tostring(got))
			end
		end
		if workspace:GetAttribute("WayAt") ~= at then
			workspace:SetAttribute("WayAt", at)
		end
	end
end)

-- ===== what the client says =====
local HEAR = {}
function HEAR.hello() -- his script started after we had already said something
	if told then
		remote:FireClient(P, "phase", told[1], told[2], told[3])
	end
end
function HEAR.dark() -- his screen is black, the world may change
	if loading then
		loading.dark = true
	end
end
function HEAR.ready()
	if loading then
		loading.dark, loading.ready = true, true
	end
end
function HEAR.use(id)
	id = tostring(id)
	local u = uses[id]
	if workspace:GetAttribute("Phase") ~= "play" or used[id] then
		return
	end
	local took, again = event("use:" .. id)
	if u and type(u.flag) == "string" and u.flag ~= "" then -- a door that needs no line in the mission
		ACT.flag({ "flag", u.flag, not (u.toggle and flags[u.flag]) })
		took, again = true, again or u.toggle == true or u.again == true
	end
	if took and not again and not (u and u.again) and string.match(id, "^[%w_]+$") then
		used[id] = true
		Maps.taken(map, used)
	end
end
function HEAR.over(id) -- a scene, a message is finished
	arrived[id] = true
	event("over:" .. tostring(id))
end
function HEAR.noise(pos, reach) -- something broke or fell on his side
	if typeof(pos) == "Vector3" and tonumber(reach) then
		Hub.noise(pos, math.min(reach, 160))
	end
end
function HEAR.behind() -- the prompt for a takedown is on his screen
	P:SetAttribute("BehindAt", Hub.now())
end
function HEAR.reading(on) -- while he reads nobody notices him
	hidden("read", on == true)
end
function HEAR.event(name)
	name = tostring(name)
	if workspace:GetAttribute("Phase") ~= "play" then
		return
	end
	local lamp = string.match(name, "^broke:([%w_]+)$")
	if lamp and not flags["broke_" .. lamp] then -- stays broken after a fall if it was at the checkpoint, and that place is dark for the brains
		ACT.flag({ "flag", "broke_" .. lamp })
	end
	local id, n = string.match(name, "^chose:(.+):(%d+)$")
	if id then
		chose[id] = tonumber(n)
	end
	local who = string.match(name, "^rounds:(.+)$")
	if who and used["rounds_" .. who] then -- one gun is emptied once
		return
	end
	local a, b = event("event:" .. name), event(name)
	if who then
		used["rounds_" .. who] = true
		if not a and not b then -- the part has no line for it: rounds for a gun he owns
			local m = Places.man(who)
			local gun, rounds = Loadout.found(P, m and m:GetAttribute("Gun") or D.men and D.men[who] and D.men[who].gun or "")
			if gun then
				Loadout.more(P, gun, rounds)
				tellShow({ "toast", "+" .. rounds })
			end
		end
	end
end
local TAKES = { AKM = { "AKM", 18, 30 }, UZI = { "Mini Uzi", 22, 32 }, R870 = { "Remington 870", 4, 8 }, USP = { "USP Compact", 8, 12 }, DEAGLE = { "Desert Eagle", 5, 7 } }
function HEAR.gun(m) -- he takes the gun of somebody who is down
	local gun = typeof(m) == "Instance" and m:IsA("Model") and m:IsDescendantOf(workspace) and TAKES[m:GetAttribute("Gun") or ""]
	local root, at = P.Character and P.Character.PrimaryPart, gun and m:GetPivot().Position
	if gun and not m:GetAttribute("GunTaken") and root and (root.Position - at).Magnitude < 24 and (m:GetAttribute("Dead") or m:GetAttribute("Disarmed")) and not Loadout.find(P, gun[1]) then
		m:SetAttribute("GunTaken", true)
		ACT.give({ "give", gun[1], mag = gun[2], reserve = gun[3] })
	end
end
function HEAR.ammo(t)
	if type(t) ~= "table" then
		return
	end
	left = t
	local now = workspace:GetAttribute("Phase")
	if snap and now == "play" then
		Loadout.note(snap.have, t, snap.least)
	end
	if replay then
		return
	elseif snap and now == "play" then
		Saves.data(P).point = pack(snap)
		Saves.changed(P, "point")
	elseif now == "end" or now == "loading" then -- the last word about his guns comes a moment after the end
		for name, e in pairs(t) do
			if Saves.data(P).guns[name] and type(e) == "table" and tonumber(e[1]) and tonumber(e[2]) then
				Saves.data(P).guns[name] = { e[1], e[2] }
				Saves.changed(P, "guns")
			end
		end
	end
end
function HEAR.retry(from) -- after a fall, or LAST CHECKPOINT in the pause. from = workspace.Run he wants to leave: a second message on its way does nothing
	local now = workspace:GetAttribute("Phase")
	if from == run and M and (now == "down" or now == "play") then
		restore(now == "down" and back or snap or first)
	end
end
function HEAR.restart(from) -- AGAIN on the end screen
	if first and M and from == run then
		stats, snaps = { time = 0, falls = 0 }, {}
		falls, replay = 0, Saves.data(P).done[M.id] == true and Saves.data(P).part ~= M.id
		restore(copy(first))
	end
end
function HEAR.pause(on)
	if workspace:GetAttribute("Phase") == "play" then
		stopped = on == true
		hold()
	end
end
function HEAR.here() -- twice a second while the app is in front, in the phases play and down
	lastHere = os.clock()
	if away then
		away = false
		hold()
	end
end
local asked = false
function HEAR.play(id, on, anew) -- the card of the chapter or CONTINUE (on = true: the part he had reached, from its beginning). No id = where the chapter stands. anew = the whole chapter from its first second
	if workspace:GetAttribute("Phase") == "loading" or asked then
		return
	end
	asked = true
	local limit = os.clock() + 12
	while not Saves.ready(P) and os.clock() < limit do -- where he was stands in his book, it may still be on its way
		task.wait(0.1)
	end
	asked = false
	local book = Saves.data(P)
	if not book then
		return
	end
	if anew == true and workspace:GetAttribute("Phase") == "menu" then -- what he found and his best times stay
		book.guns, book.facts, book.carry, book.point, book.part = {}, {}, nil, nil, Chapter.order[1]
		Saves.changed(P, "guns", "facts", "carry", "point", "part")
		table.clear(begun)
		id = Chapter.order[1]
	end
	id = type(id) == "string" and id or book.part or Chapter.order[1]
	if not on then
		id = Chapter.way(id, book.done)
	end
	start(id) -- always from its beginning: a checkpoint only counts for TRY AGAIN (owner, 30 Dec 2026)
end
HEAR["next"] = function() -- NEXT on the end screen
	if workspace:GetAttribute("Phase") == "end" and M then
		local id = following()
		if id then
			start(id)
		else
			quit()
		end
	end
end
function HEAR.startover(from) -- START OVER in the pause: this mission from its first second
	local id = M and M.id
	if id and from == run and not loading then
		quit()
		HEAR.play(id, false)
	end
end
function HEAR.quit()
	if workspace:GetAttribute("Phase") ~= "menu" then
		quit()
	end
end
-- settings and progress: the client asks once, and tells every change of a setting
local save = RS:FindFirstChild("Save") or Instance.new("RemoteEvent")
save.Name, save.Parent = "Save", RS
local function tell(player)
	local d = Saves.data(player)
	if d then
		save:FireClient(player, "book", { ready = Saves.ready(player), settings = d.settings, seen = d.seen, best = d.best, secrets = d.secrets, photos = d.photos, done = d.done, guns = d.guns, facts = d.facts, part = d.part,
			point = d.point and d.point.id == d.part and d.point.cp or nil })
	end
end
Saves.loaded = tell
save.OnServerEvent:Connect(function(player, what, t)
	local d = Saves.data(player)
	if not d then
		return
	elseif what == "hello" then
		tell(player)
	elseif what == "settings" and type(t) == "table" then
		d.settings = t
		Saves.changed(player, "settings")
	elseif what == "seen" and type(t) == "string" and #t < 60 then -- a hint, once in a lifetime
		d.seen[t] = true
		Saves.changed(player, "seen")
	end
end)
-- tests: workspace attribute Start (never in the finished place) = "yard" (all guns, no mission), "M1", "M1:PISTOL" = at this checkpoint, with what M1.points says he has there, or "M1@yard" = this beat.
-- StartMap (tools/build.py --map) = this map without a mission, "none" = the empty ground
local function quick(player)
	local only = workspace:GetAttribute("StartMap")
	local id, how, name = string.match(workspace:GetAttribute("Start") or "", "^([%w_]+)([:@]?)([%w_]*)$")
	if id and id ~= "yard" and id ~= "menu" then
		local m = require(RS.Missions:WaitForChild(id))
		local point = how == ":" and m.points and m.points[name] or how == "@" and { beat = name }
		local hand
		if point then
			hand = full(copy(point))
			hand.id, hand.v, hand.at, hand.cp = id, m.version or 1, os.time(), point.cp or how == ":" and name or m.place or m.data and m.data.checkpoints and m.data.checkpoints[1].name or "PlayerStart"
		end
		start(id, false, hand)
		return
	end
	if only and only ~= "none" then
		map = Maps.load(only)
		local spot = Places.mark("PlayerStart")
		player.CharacterAdded:Connect(function(c)
			c:WaitForChild("HumanoidRootPart")
			if workspace:GetAttribute("Phase") == "free" and spot then
				put(spot + Vector3.new(0, 0.5, 0))
			end
		end)
		phase("free")
		if spot then
			put(spot + Vector3.new(0, 0.5, 0))
		end
	elseif only == "none" or id == "yard" then
		phase("free")
		local function arm()
			player:WaitForChild("Backpack")
			for _, t in ipairs(SS:WaitForChild("Tools"):GetChildren()) do
				Loadout.give(player, t.Name)
			end
		end
		player.CharacterAdded:Connect(arm)
		if player.Character then
			arm()
		end
	else -- the menu: he stands somewhere and waits
		phase("menu")
		local function stay(c)
			c:WaitForChild("HumanoidRootPart")
			if workspace:GetAttribute("Phase") == "menu" then
				anchor(true)
			end
		end
		player.CharacterAdded:Connect(stay)
		if player.Character then
			stay(player.Character)
		end
	end
end
local function join(player)
	P = P or player
	Saves.open(player)
	quick(player)
end
for _, p in ipairs(Players:GetPlayers()) do
	task.spawn(join, p)
end
Players.PlayerAdded:Connect(join)
Players.PlayerRemoving:Connect(Saves.close)
game:BindToClose(Saves.closeAll)
remote.OnServerEvent:Connect(function(player, what, ...)
	P = P or player
	local f = type(what) == "string" and HEAR[what]
	if f and Saves.data(P) then
		guard("client says " .. what, f, ...)
	end
end)
