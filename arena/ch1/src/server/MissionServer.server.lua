--@off the client half (MissionClient, HudText, Use ...) does not exist yet. Take this line out when it does
-- THE HIT: mission director (server). A mission is a table of beats: what happens when a beat starts, and what every event does in it.
-- Everything here can be thrown away and started again at any moment: each start has a number (turn), old threads see that theirs is over and stop.
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local SS = game:GetService("ServerStorage")
local SSS = game:GetService("ServerScriptService")
local RunService = game:GetService("RunService")
local function need(name)
	return require(SSS:WaitForChild(name))
end
local Hub, Vitals, Loadout, Maps, Saves = need("EnemyHub"), need("Vitals"), need("Loadout"), need("Maps"), need("Saves")

local remote = RS:FindFirstChild("Mission") or Instance.new("RemoteEvent")
remote.Name, remote.Parent = "Mission", RS

local M, D, map, P -- mission, its places and words, the map in the world, the player
local turn, run = 0, 0 -- turn: new with every beat, run: new with every try
local beat, snap, first = nil, nil, nil
local did, done, timers, arrived, inside = 0, {}, {}, {}, {} -- did: how many lines of the beat's list have run
local once = {} -- events of the whole mission that count only once. Not in the flags: those become attributes of the map, and a name with ":" is an error there
local flags, secrets, show = {}, {}, {} -- show: objective, music and rain that are on right now
local stats, knew, fell = {}, {}, {} -- knew: men who knew about him, fell: men who are down and how
local where = { cp = {}, men = {}, marks = {} } -- the places as parts
local G = { my = {} } -- what a mission may use in its own functions. my: scratch paper of one beat
local lastHere, away, stopped = 0, false, false -- away: the app is in the background, stopped: he pressed pause
local lying = 0 -- seconds since he fell, only while his app is in front
local wanted, calm, falls, solid = nil, 0, 0, nil -- a checkpoint that waits for a quiet moment, seconds of quiet, falls since the last one, last good place
local event, enterBeat

local function phase(p, ...)
	workspace:SetAttribute("Phase", p)
	remote:FireClient(P, "phase", p, ...)
end
local function safe(why, on)
	Vitals.safe(P, why, on)
end
-- one broken line may cost that line, never the mission
local function guard(what, fn, ...)
	local ok, err = xpcall(fn, debug.traceback, ...)
	if not ok then
		warn("MISSION " .. tostring(beat) .. " " .. what .. ": " .. tostring(err))
	end
	return ok
end
-- a line goes to the client as two tables, its words and its options: a RemoteEvent loses the keys of a mixed one
local function tellShow(a)
	local opts = {}
	for k, v in pairs(a) do
		if type(k) ~= "number" then
			opts[k] = v
		end
	end
	remote:FireClient(P, "do", table.move(a, 1, #a, 1, {}), opts)
end

-- ===== places =====
-- They are numbers in the data of the mission, not parts in the map: who writes the mission can move them alone.
local function places()
	local old = SS:FindFirstChild("Places")
	if old then
		old:Destroy()
	end
	local folder = Instance.new("Folder")
	folder.Name = "Places"
	local function spot(name, at, look)
		local p = Instance.new("Part")
		p.Name, p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.Transparency, p.Size = name, true, false, false, false, 1, Vector3.new(2, 1, 2)
		local from = Vector3.new(at[1], at[2] + 0.5, at[3])
		p.CFrame = look and CFrame.lookAt(from, Vector3.new(look[1], from.Y, look[3])) or CFrame.new(from)
		p.Parent = folder
		return p
	end
	where = { cp = {}, men = {}, marks = {} }
	for _, c in ipairs(D.checkpoints) do
		where.cp[c.name] = spot(c.name, c.at, c.look)
	end
	for name, man in pairs(D.men) do
		local p = spot(name, man.at, man.look)
		p:SetAttribute("Enemy", man.kind or "Soldier")
		p:SetAttribute("Who", name)
		p:SetAttribute("Group", man.group or name)
		for k, v in pairs(man) do -- his numbers (sees, k, hearWalk, fight ...) go along, his brain reads them from here
			if type(v) == "number" or type(v) == "string" and k ~= "kind" and k ~= "group" then
				p:SetAttribute(k, v)
			end
		end
		where.men[name] = p
	end
	for name, m in pairs(D.marks or {}) do -- x, y, z and where somebody looks who stands there: x, z
		where.marks[name] = spot(name, m, m[4] and { m[4], 0, m[5] })
	end
	folder.Parent = SS
end
local function put(cf)
	P.Character:PivotTo(cf + Vector3.new(0, 2.5, 0))
end

-- ===== checkpoints =====
-- as plain text and numbers, for the save. Another version of the mission does not take it, and it is good for a day
local function pack(s)
	local alive = {}
	for _, p in ipairs(s.alive) do
		table.insert(alive, p.Name)
	end
	return { v = M.version, at = os.time(), beat = s.beat, cp = s.cp, did = s.did, done = s.done, once = s.once, flags = s.flags, show = s.show, knew = s.knew, fell = s.fell, have = s.have, alive = alive, stats = table.clone(stats) }
end
local function unpack(t)
	if type(t) ~= "table" or t.v ~= M.version or not M.beats[t.beat] or not where.cp[t.cp] or os.time() - t.at > 86400 then
		return nil
	end
	local s = table.clone(t)
	s.alive, s.bodies = {}, {}
	for _, name in ipairs(t.alive) do
		table.insert(s.alive, where.men[name])
	end
	return s
end
local function savePoint(a)
	snap = { beat = beat, cp = a[2], least = a.least, did = did, done = table.clone(done), once = table.clone(once), flags = table.clone(flags), show = table.clone(show), knew = table.clone(knew),
		fell = table.clone(fell), have = Loadout.have(P), alive = Hub.parts(), bodies = Hub.bodies() }
	first = first or snap
	falls = 0
	workspace:SetAttribute("Falls", 0)
	workspace:SetAttribute("Checkpoint", a[2])
	Saves.data(P).point = pack(snap)
	Saves.changed(P)
	remote:FireClient(P, "cp", a[2])
end

-- ===== what a mission can do. { name, ... } in the data =====
local ACT = {}
function ACT.spawn(a)
	for i = 2, #a do
		if not Hub.first(a[i]) and not fell[a[i]] then
			Hub.spawn(where.men[a[i]])
		end
	end
end
function ACT.clear(a) -- a man, a group, or everybody who still lives. Bodies stay
	Hub.clear(a[2], Hub.bodies())
end
function ACT.give(a)
	Loadout.give(P, a[2], a.mag, a.reserve)
end
function ACT.take(a)
	Loadout.take(P, a[2])
end
function ACT.ammo(a) -- { "ammo", "USP Compact", 24 }: found rounds go into the pocket
	Loadout.more(P, a[2], a[3])
	tellShow(a)
end
function ACT.flag(a)
	flags[a[2]] = a[3] == nil or a[3]
	Maps.flag(map, a[2], flags[a[2]])
end
function ACT.checkpoint(a) -- least = { ["USP Compact"] = { 12, 24 } }: nobody has to start a fight again with an empty gun
	if snap then
		wanted = a -- written as soon as nobody hunts him and he is well (see the tick), so nobody wakes up in a fight he cannot win
	else
		savePoint(a)
	end
end
function ACT.go(a)
	enterBeat(a[2])
end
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
function ACT.wait(a, over)
	sleep(a[2], over)
end
function ACT.thunder(a) -- the flash now, the clap 1.3 s later (client), and nobody hears steps under it (brains: Hub.deaf)
	Hub.thunder()
	tellShow(a)
end
function ACT.safe(a)
	safe("mission", a[2])
end
function ACT.secret(a) -- found is found: also after a fall and in the next run
	if not secrets[a[2]] then
		secrets[a[2]] = true
		Maps.taken(map, a[2])
		remote:FireClient(P, "secret", a[2])
		Saves.data(P).secrets[a[2]] = true
		Saves.changed(P)
	end
end
function ACT.finish()
	turn += 1
	local people, seen = {}, 0
	for _, who in ipairs(M.people) do
		seen += knew[who] and 1 or 0
		table.insert(people, { who = who, seen = knew[who] == true, alive = fell[who] == nil or fell[who] == "beaten" }) -- beaten: he gave up and lives (GameRules.GUN_KILLS = false)
	end
	local data = Saves.data(P)
	local before = data.best[M.id]
	data.point = nil
	data.best[M.id] = Saves.better(before, { time = stats.time, seen = seen })
	Saves.changed(P)
	phase("end", { time = stats.time, falls = stats.falls, seen = seen, people = people, secrets = secrets, before = before })
end
-- lines of one man, one after the other. A number is a pause (the other end of his phone talks). He stops when he is not in this state any more, down or grabbed
local function speaks(who, state)
	local m = Hub.first(who)
	return m and not Hub.held(m) and (state == nil or m:GetAttribute("State") == state) and m or nil
end
local function line(m, id, alone) -- alone = he only mumbles, everything else is more important
	remote:FireClient(P, "say", m, id, alone)
	return D.lines[id].stay
end
local talking = {} -- who -> the talk that runs, he does not mumble in between
function ACT.talk(a, over)
	local function stop()
		return over() or talking[a[2]] ~= a or not speaks(a[2], a.state)
	end
	talking[a[2]] = a
	local whole = true
	for _, x in ipairs(a[3]) do
		if stop() or not sleep(type(x) == "number" and x or line(speaks(a[2], a.state), x), stop) then
			whole = false
			break
		end
	end
	if talking[a[2]] == a then
		talking[a[2]] = nil
	end
	if whole then
		event("over:talk:" .. a[2])
	end
end
-- what he mumbles alone: every now and then one of the lines, never the same twice in a row
function ACT.chatter(a, over)
	local last
	task.spawn(function()
		while sleep(a.every[1] + math.random() * (a.every[2] - a.every[1]), over) do
			local m = not talking[a[2]] and speaks(a[2], a.state)
			if m then
				local id
				repeat
					id = a[3][math.random(#a[3])]
				until id ~= last or #a[3] == 1
				last = id
				line(m, id, "alone")
			end
		end
	end)
end
function ACT.order(a) -- { "order", "MEMO", "walk", "Knuckle" }: what his brain can do is in his brain
	Hub.order(a[2], a[3], where.marks[a[4]] or a[4], a[5])
end
-- everything else is shown by the client: objective, music, rain, text, scene, caption, toast, mark, hand, sound. wait = true: go on when he says it is over
local WAIT = { scene = 240, text = 60 }
setmetatable(ACT, { __index = function(_, name)
	return function(a, over)
		local id = name .. ":" .. tostring(a[#a])
		arrived[id] = nil
		if name == "objective" or name == "music" or name == "rain" then
			show[name] = a[2]
		end
		tellShow(a)
		if a.wait then
			local limit = Hub.now() + (WAIT[name] or 20) -- game time: a phone call in the middle of the film does not end the film
			safe("scene", name == "scene")
			G.scene = name == "scene"
			while not arrived[id] and not over() and Hub.now() < limit do
				task.wait()
			end
			safe("scene", false)
			G.scene = false
		end
	end
end })
-- after a fall everything is put back as it was at the checkpoint. Of the beat's list only this runs again: what goes on for a while, functions, and lines with always = true
local AGAIN = { chatter = true, order = true }

local function perform(list, whole, again) -- whole = goes on when the beat changes (secrets), again = after a fall: lines up to here had run before
	local my, mine = turn, run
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
		if not whole and list == M.beats[beat].enter and not over() then
			did = math.max(did, i)
		end
	end
end
function G.run(list)
	task.spawn(perform, list)
end
function G.event(name)
	event(name)
end
function G.state(who)
	local m = Hub.first(who)
	return m and m:GetAttribute("State")
end
function G.has(name) -- carries it, in the hand or not
	return P ~= nil and Loadout.find(P, name) ~= nil
end
function enterBeat(id, s) -- s = the checkpoint after a fall
	turn += 1
	beat, did, done = id, s and s.did or 0, s and table.clone(s.done) or {}
	G.flags, G.fell, G.since, G.again, G.beat, G.scene = flags, fell, Hub.now(), s ~= nil, id, false
	table.clear(G.my)
	table.clear(timers)
	table.clear(inside) -- who already stands in a box when the beat starts has to be seen again
	local B = assert(M.beats[id], "mission: no beat " .. tostring(id))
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
local function trace(what) -- one line per event for the tests
	if workspace:GetAttribute("Trace") then
		print(string.format("MISSION %6.1f %-8s %s", stats.time, tostring(beat), what))
	end
end
function event(name)
	if workspace:GetAttribute("Phase") ~= "play" then
		return
	end
	trace(name)
	local B = M.beats[beat]
	local mine, all = B.on and B.on[name], M.on and M.on[name]
	if mine and not done[name] then
		done[name] = true
		task.spawn(perform, mine)
	end
	if all and not (all.once and once[name]) then
		if all.once then
			once[name] = true -- part of the snapshot, so that a retry from before it hears it again
		end
		task.spawn(perform, all, true)
	end
end

-- ===== start, fall, start again =====
local function fresh(at) -- at = the checkpoint he stands at
	stopped, away, lastHere, wanted, calm = false, false, os.clock(), nil, 0
	G.pos, G.speed, G.crouch, G.time, G.inside, G.secrets, G.hand = at and where.cp[at].Position or Vector3.zero, 0, false, 0, inside, secrets, nil
	Vitals.heal(P)
	P:SetAttribute("Unseen", nil)
	Hub.pause(false)
end
local function restore(s)
	run += 1
	turn += 1
	fresh(s.cp)
	Hub.clear(nil, s.bodies)
	local loose = workspace:FindFirstChild("Loose")
	if loose then
		loose:ClearAllChildren()
	end
	flags, once, show, knew, fell = table.clone(s.flags), table.clone(s.once), table.clone(s.show), table.clone(s.knew), table.clone(s.fell)
	Maps.flags(map, flags)
	Loadout.set(P, s.have)
	put(where.cp[s.cp].CFrame)
	P:SetAttribute("Unseen", true) -- his screen is still black: nobody finds him in that second
	local mine = run
	task.delay(1.4, function()
		if run == mine then
			P:SetAttribute("Unseen", nil)
		end
	end)
	snap = s
	workspace:SetAttribute("Checkpoint", s.cp)
	workspace:SetAttribute("Falls", math.min(falls, 3))
	workspace:SetAttribute("Run", run)
	phase("play", { cp = s.cp, again = true })
	for _, p in ipairs(s.alive) do
		Hub.spawn(p)
	end
	for name, value in pairs(show) do
		tellShow({ name, value })
	end
	enterBeat(s.beat, s)
end
local born, saved -- saved: where he left off last time
local function start(player, id)
	P, M = player, require(RS:WaitForChild("Missions"):WaitForChild(id))
	D = M.data
	workspace:SetAttribute("Mission", id)
	map = Maps.load(M.map)
	places()
	run, turn, falls, snap, first = run + 1, turn + 1, 0, nil, nil
	flags, once, secrets, show, knew, fell = {}, {}, table.clone(Saves.data(P).secrets), {}, {}, {}
	stats = { time = 0, falls = 0 }
	if not born then -- he fell out of the world: Roblox gives him a new body, the mission puts it back
		born = P.CharacterAdded:Connect(function(c)
			c:WaitForChild("HumanoidRootPart")
			task.wait(0.2)
			local now = workspace:GetAttribute("Phase")
			if snap and (now == "play" or now == "down") and P.Character == c then
				restore(snap)
			end
		end)
	end
	workspace:SetAttribute("Run", run)
	phase("loading")
end
local function begin()
	local s = unpack(saved)
	saved = nil
	first = { beat = M.start, cp = D.checkpoints[1].name, did = 0, done = {}, once = {}, flags = {}, show = {}, knew = {}, fell = {}, have = {}, alive = {}, bodies = {} }
	if s then
		stats = table.clone(s.stats)
		restore(s)
		return
	end
	fresh(first.cp)
	Hub.clear()
	Maps.flags(map, flags)
	Loadout.set(P, {})
	put(where.cp[first.cp].CFrame)
	phase("play", { cp = first.cp })
	enterBeat(M.start)
end

-- ===== the world talks =====
Hub.Died:Connect(function(m, how)
	local who, group = m:GetAttribute("Who"), m:GetAttribute("Group")
	if who then
		fell[who] = how
		event("down:" .. who)
	end
	if group and Hub.alive(group) == 0 then
		event("dead:" .. group)
	end
end)
Hub.Alarm:Connect(function(m, s)
	local who, group = m:GetAttribute("Who"), m:GetAttribute("Group")
	if who and (s == "warn" or s == "combat") and not knew[who] then -- he knows about him: counts at the end
		knew[who] = true
		event("seen:" .. who)
	end
	if s == "combat" then
		event("alarm")
		event("alarm:" .. tostring(group))
	end
end)
Hub.Reached:Connect(function(m, mark)
	event("reached:" .. tostring(m:GetAttribute("Who")) .. ":" .. mark)
end)
Hub.Said:Connect(function(m, words)
	remote:FireAllClients("say", m, words)
end)
Vitals.Down:Connect(function(_, kind)
	if workspace:GetAttribute("Phase") == "play" then
		stats.falls += 1
		falls += 1
		turn += 1
		lying = 0
		phase("down", { kind = kind, falls = falls, beat = beat })
	end
end)
local function hold() -- the world stands still while he paused it or while his app is away
	local on = stopped or away
	Hub.pause(on)
	safe("still", on)
end
local acc, heard = 0, nil -- heard: the last shot of the player the mission knows
local sick = {} -- tick function -> beat it threw in: reported once per beat, the timers and the next tick go on
RunService.Heartbeat:Connect(function(dt)
	if workspace:GetAttribute("Phase") == "down" and os.clock() - lastHere < 1.5 then -- his client should ask for a new try after 0.9 s. It is there but says nothing: then without it
		lying += dt
		if lying > 6 then
			warn("MISSION: no retry came, starting again by itself")
			lying = 0
			restore(snap or first)
		end
	end
	if workspace:GetAttribute("Phase") ~= "play" then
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
	local at, v = root.Position, root.AssemblyLinearVelocity
	if at.Y < (D.bottom or -20) then -- under the map: back to the last good place, nothing lost
		tellShow({ "blink", 0.3 })
		put(solid or where.cp[snap.cp].CFrame)
		root.AssemblyLinearVelocity = Vector3.zero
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
	for name, b in pairs(D.boxes) do
		local now = at.X > b[1] and at.X < b[2] and at.Z > b[3] and at.Z < b[4] and at.Y > (b[5] or -1e4) and at.Y < (b[6] or 1e4)
		if now ~= (inside[name] == true) then
			inside[name] = now or nil
			event((now and "enter:" or "leave:") .. name)
		end
	end
	local tool = P.Character:FindFirstChildOfClass("Tool")
	G.pos, G.speed, G.crouch, G.time, G.hand = at, Vector3.new(v.X, 0, v.Z).Magnitude, P.Character:GetAttribute("Crouching") == true, Hub.now() - G.since, tool and tool.Name
	local shot = P:GetAttribute("ShotAt")
	if shot ~= heard then
		heard = shot
		event("shot")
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
	for name, t in pairs(timers) do
		if Hub.now() >= t then
			timers[name] = nil
			event(name)
		end
	end
end)

-- ===== what the client says =====
local HEAR = {}
function HEAR.ready()
	if workspace:GetAttribute("Phase") == "loading" then
		begin()
	end
end
function HEAR.use(id)
	event("use:" .. tostring(id))
end
function HEAR.over(id) -- a scene, a message is finished
	arrived[id] = true
	event("over:" .. tostring(id))
end
function HEAR.noise(pos, reach) -- something broke or fell on his side
	Hub.noise(pos, math.min(reach, 160))
end
function HEAR.behind() -- the prompt for a takedown is on his screen
	P:SetAttribute("BehindAt", Hub.now())
end
function HEAR.reading(on) -- while he reads nobody notices him
	P:SetAttribute("Unseen", on == true or nil)
end
function HEAR.event(name)
	if workspace:GetAttribute("Phase") ~= "play" then
		return
	end
	local lamp = string.match(tostring(name), "^broke:([%w_]+)$")
	if lamp then -- stays broken after a fall if it was at the checkpoint, and that place is dark for the brains
		ACT.flag({ "flag", "broke_" .. lamp })
	end
	event("event:" .. tostring(name))
end
function HEAR.ammo(t)
	if snap then
		Loadout.note(snap.have, t, snap.least)
		Saves.data(P).point = pack(snap)
	end
end
function HEAR.retry(from) -- after a fall, or LAST CHECKPOINT in the pause. from = workspace.Run he wants to leave: a second message on its way does nothing
	local now = workspace:GetAttribute("Phase")
	if from == run and (now == "down" or now == "play") then
		restore(snap or first)
	end
end
function HEAR.restart(from)
	if first and from == run then
		stats.time, stats.falls, falls = 0, 0, 0
		restore(first)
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
function HEAR.play(id, on) -- on = go on where he left off last time
	if workspace:GetAttribute("Phase") ~= "loading" then
		saved = on and Saves.data(P).point or nil
		start(P or Players:GetPlayers()[1], id)
	end
end
function HEAR.quit()
	turn += 1
	run += 1
	fresh()
	Hub.clear()
	Loadout.set(P, {})
	workspace:SetAttribute("Mission", nil)
	phase("menu")
end
-- settings and progress: the client asks once, and tells every change of a setting
local save = RS:FindFirstChild("Save") or Instance.new("RemoteEvent")
save.Name, save.Parent = "Save", RS
local function tell(player)
	local d = Saves.data(player)
	if d then
		save:FireClient(player, "book", { settings = d.settings, best = d.best, secrets = d.secrets, point = d.point and d.point.cp or nil })
	end
end
Saves.loaded = tell
save.OnServerEvent:Connect(function(player, what, t)
	local d = Saves.data(player)
	if what == "hello" then
		tell(player)
	elseif what == "settings" and d and type(t) == "table" then
		d.settings = t
		Saves.changed(player)
	end
end)
-- tests: workspace attribute Start (never in the finished place, check_install.py looks) = "yard" (all guns, no mission), "M1", or "M1:PISTOL" = at this checkpoint, with what M1.points says he has there
local function quick(player)
	local id, cp = string.match(workspace:GetAttribute("Start") or "menu", "^(%w+):?(%w*)$")
	if id == "yard" then
		Maps.load("Map_Yard")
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
	elseif id ~= "menu" then
		start(player, id)
		local point = M.points and M.points[cp]
		if point then
			saved = { v = M.version, at = os.time(), beat = point.beat, cp = cp, did = 0, done = {}, once = {}, flags = point.flags or {}, show = {}, knew = {}, fell = point.fell or {}, have = point.have or {},
				alive = point.alive or {}, stats = { time = 0, falls = 0 } }
		end
	end
end
local function join(player)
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
	local f = HEAR[what]
	if f then
		f(...)
	end
end)
