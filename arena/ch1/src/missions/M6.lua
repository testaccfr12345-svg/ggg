-- THE HIT, Mission 6 VARGO: the beats. Words: M6_Words (made from the script), men and rounds: M6_Data, film and last scene: M6_Scenes, places: maps/Map_M6.
-- Flags in: bags (facts.bags, none = 1) = men who went home, nuevoDead. Flags out: photo5, photo6 in his book. The end is the black after the last line, then H6.
local RS = game:GetService("ReplicatedStorage")
local W = require(script.Parent.M6_Words)
local data = require(script.Parent.M6_Data)
local V3 = Vector3.new
local FLAT = V3(1, 0, 1)
local LAMPS = { "lamp1", "lamp2", "lamp3", "lamp4" }
local LEAST = { ["USP Compact"] = { 12, 24 }, ["USP Compact SD"] = { 12, 24 }, AKM = { 30, 30 }, M4A1 = { 30, 30 }, ["Mini Uzi"] = { 32, 32 }, ["Remington 870"] = { 6, 12 }, ["Desert Eagle"] = { 9, 9 } }

-- ===== small helpers =====
local function srv(name) -- this module is read on both sides, the beats run only on the server
	return require(game:GetService("ServerScriptService")[name])
end
local function places()
	return require(RS.Places)
end
local function bags(G)
	local n = tonumber(G.facts.bags) or 1
	return math.clamp(n, 0, 3)
end
local function dead(G)
	return G.facts.nuevoDead == true
end
local function live(G) -- true as long as the same start of the same beat runs
	local since, beat = G.since, G.beat
	return function()
		return G.since == since and G.beat == beat
	end
end
local function tellAll(G, list)
	for _, a in ipairs(list) do
		G.play({ a })
	end
end
-- a scene of the script as it is written: its lines and its pauses, one after the other. o = from, to and the keys of with: id of a line, name of a choice, "after:" + one of them = the pause behind it ("after:X:2" = the second one), "start" = the pause before the first line.
-- with = { [key] = list to run just before it },
-- radio = WHO (what comes over the radio comes out of his), who + calm: ends as soon as this man is not calm any more, choices = the words of the hands are shown
local function seq(G, id, o)
	o = o or {}
	local ok, order = live(G), W.scenes[id].order
	local function key(i) -- what this entry is called
		local e, n, k = order[i], 1, i - 1
		if e.line or e.choice then
			return e.line or e.choice
		end
		while order[k] and not (order[k].line or order[k].choice) do
			n, k = n + 1, k - 1
		end
		return (order[k] and "after:" .. (order[k].line or order[k].choice) or "start") .. (n > 1 and ":" .. n or "")
	end
	local function find(x, or_)
		for i in ipairs(order) do
			if x ~= nil and key(i) == x then
				return i
			end
		end
		return or_
	end
	for i = find(o.from, 1), find(o.to, #order) do
		local e = order[i]
		if not ok() or o.calm and (G.state(o.who) or "calm") ~= "calm" then
			return false
		end
		local with = o.with and o.with[key(i)]
		if with then
			tellAll(G, with)
			if not ok() then
				return false
			end
		end
		if e.line then
			local l = W.lines[e.line]
			if l.fx == "radio" and o.radio then
				if G.alive(o.radio) > 0 then
					G.play({ { "line", e.line, o.radio, wait = true } })
				end
			else
				local who = l.fx == "radio" and "radio" or l.who
				G.play({ { "talk", who, { e.line }, state = o.calm and "calm" or nil } })
			end
		elseif e.wait then
			G.wait(e.wait)
		elseif e.choice and o.choices then
			G.play({ { "choice", e.choice, wait = true } })
		end
	end
	return ok()
end
local function flat(a, b)
	return ((a - b) * FLAT).Magnitude
end
local function through(G, door, seconds) -- waits until he has really gone through this door: nobody shuts it into his back. false = the beat is over
	local limit, at = G.time + seconds, places().uses()[door].at
	while G.time < limit and flat(G.pos, at) < 3.2 do
		if not G.wait(0.1) then
			return false
		end
	end
	return true
end
local function shut(G, box, door, name) -- it falls shut once he stands in this room and well away from it, never while he looks in from outside
	local ok, at = live(G), places().uses()[door].at
	while ok() do
		if G.inside[box] and flat(G.pos, at) > 3.2 then
			G.play({ { "flag", name, false } })
			return
		end
		G.wait(0.1)
	end
end
local function hunted()
	return not srv("EnemyHub").calm()
end
local function hero(name) -- a thing of the map that somebody carries away: it lies somewhere else until the next try
	return function(cf)
		local thing = places().thing(name)
		if thing then
			srv("Maps").park(thing, cf)
		end
	end
end
local hat = hero("VargoHat")

-- ===== the storm: one clock for the flash and the clap =====
-- one line of help at its moment, each only the first time (times: story/READ_THROUGH.md, Hint times). late = seconds until it comes
local hinted = {} -- not a flag: a fall sets the flags back, and he has read it already
local function hint(beat, n, late)
	return function(G)
		local id = "hint_" .. beat .. n
		if not hinted[id] then
			hinted[id] = true
			G.run({ { "wait", late or 0 }, { "hint", W.hints[beat][n] } })
		end
	end
end

local sky = { t = 0, next = 6, clap = -99, covered = true }
local PACE = { hill = { 15, 22 }, roof = { 7, 10 }, door = { 13, 20 }, switch = { 18, 26 }, marble = { 11, 17 }, cards = { 15, 24 }, lamps = { 10, 15 }, study = { 9, 13 } } -- seconds between two flashes
local function flash(G, n)
	sky.clap, sky.covered = sky.t + 1.3, false
	G.run({ { "thunder", n or math.random(2, 3) } })
	if G.beat == "roof" then
		hint("roof", 1, 1.6)(G)
	end
end
local function weather(G, dt)
	sky.t += dt
	if not sky.covered and sky.t >= sky.clap then -- the first 1.2 s of the clap swallow a shot
		sky.covered = true
		G.run({ { "cover", 1.2 } })
	end
	local p = PACE[G.beat]
	if not p or G.scene then
		return
	end
	sky.next -= dt
	if sky.next <= 0 then
		if G.beat == "study" and G.flags.vargo3 then
			p = { 4, 4 }
		elseif G.beat == "study" and G.flags.vargo2 and bags(G) >= 3 then -- nobody brings a light: the sky has to show him
			p = { 5, 6.5 }
		end
		sky.next = p[1] + (p[2] - p[1]) * math.random()
		flash(G)
	end
end
local function underThunder()
	local late = sky.t - sky.clap
	return late > -0.05 and late < 1.35
end

local function mood(G, calm, loud) -- the pulse of the place follows who hunts him
	local now = hunted() and loud or calm
	if G.my.mood ~= now then
		G.my.mood = now
		G.run({ { "music", now } })
	end
end

-- ===== 6.1 the van =====
local function van() -- pivot, name of his seat and of hers, the open side beside the driver
	local model = places().thing("RosaVan")
	if not model or not model:IsA("Model") then
		return nil
	end
	local mine = model:FindFirstChild("SeatP", true) or model:FindFirstChild("SeatPassenger", true)
	local hers = model:FindFirstChild("SeatD", true) or model:FindFirstChild("SeatDriver", true)
	return model, mine and mine.Name, hers and hers.Name
end
local function window() -- where somebody stands who talks to Rosa, and which way the road comes from
	local model, _, hers = van()
	local rosa = places().mark("RosaVan")
	local pivot = model and model:GetPivot() or rosa
	if hers then
		local seat = model:FindFirstChild(hers, true)
		local at = seat:IsA("Attachment") and seat.WorldPosition or seat.Position
		local out = pivot:PointToObjectSpace(at).X < 0 and -pivot.RightVector or pivot.RightVector
		local feet = V3(at.X, rosa.Y, at.Z) + out * 3.6
		return CFrame.lookAt(feet, feet - out), pivot
	end
	local feet = rosa.Position + rosa.LookVector * 4.2
	return CFrame.lookAt(feet, V3(rosa.X, feet.Y, rosa.Z)), pivot
end
local function pay(G) -- m6_pay: the men he can not pay go home
	local ok = live(G)
	if bags(G) == 0 then -- nobody has left yet
		G.wait(4)
		return ok()
	end
	local at, pivot = window()
	local floor = at.Y
	local function by(name, right, ahead) -- a mark of the map, else a place seen from the van
		local cf = places().mark(name)
		local p = pivot.Position + pivot.RightVector * right + pivot.LookVector * ahead
		return cf or CFrame.new(p.X, floor, p.Z)
	end
	local side = pivot:PointToObjectSpace(at.Position).X < 0 and -1 or 1
	local from, round_, gone = by("PayStart", side * 6, -14), by("PayTurn", -side * 1.5, 12), by("PayGone", -side * 6.2, -13) -- they come from behind, past his window, and go round the van
	local two = CFrame.new(0, 0, 3.2)
	G.play({ { "spawn", "M6_6", "M6_9" }, { "order", "M6_6", "place", from }, { "order", "M6_9", "place", from * two }, { "order", "M6_6", "hold", "bag" }, { "order", "M6_9", "hold", "box" } })
	G.wait(1.4)
	G.play({ { "order", "M6_6", "walk", at, 4.2 } })
	G.run({ { "wait", 1.4 }, { "order", "M6_9", "walk", round_, 3.6 } })
	seq(G, "m6_pay", { to = "start:2" })
	local limit = G.time + 7
	while ok() and G.time < limit do -- he is at the window before he talks
		local m = places().man("M6_6")
		if not m or flat(m:GetPivot().Position, at.Position) < 2.5 then
			break
		end
		G.wait(0.1)
	end
	seq(G, "m6_pay", { from = "start:3", to = "M6_6_02", with = {
		["start:3"] = { { "scene", "glance_window" }, { "look", "M6_6", "ROSA" }, { "act", "M6_6", "knock", 0.8 }, { "look", "ROSA", "M6_6" } },
		M6_ROSA_02 = { { "look", "ROSA", false } }, ["after:M6_ROSA_02"] = { { "look", "M6_6", "you" } }, M6_6_02 = { { "act", "M6_6", "wave_off", 1 } },
	} })
	G.play({ { "look", "M6_6", false }, { "order", "M6_9", "leave", gone, 4 } })
	G.run({ { "order", "M6_6", "walk", round_, 4.4 }, { "wait", 5 }, { "order", "M6_6", "leave", gone, 4.4 } })
	G.wait(2.5)
	return ok()
end
local function hill(G)
	local ok = live(G)
	local _, mine, hers = van()
	local lamps = {}
	for _, l in ipairs(LAMPS) do -- the four lamps upstairs burn: he sees them from here, and in the film somebody puts them out
		table.insert(lamps, { "flag", l })
	end
	tellAll(G, lamps)
	G.play({ { "flag", "nuevoDead", dead(G) }, { "spawn", "ROSA" } })
	if hers then
		srv("EnemyHub").order("ROSA", "ride", "RosaVan", { seat = hers, pose = "drive" }) -- straight to her: a mark has the same name as the van
	end
	if mine then
		G.play({ { "ride", "on", car = "RosaVan", seat = mine, limit = 130 } })
	end
	if not pay(G) or not ok() then
		return
	end
	-- m6_six_years. The photo waits for his hand, after 20 s she lays it on his knee
	seq(G, "m6_six_years", { to = "after:M6_ROSA_03", with = { start = { { "act", "ROSA", "turn_thing", 1.2 }, { "music", "SILENCE" } }, M6_ROSA_03 = { { "act", "ROSA", "point", 1.4 } }, ["after:M6_ROSA_03"] = { { "scene", "glance_rosa" }, { "act", "ROSA", "hand_over", 1.6, hold = "photo" } } } })
	if not ok() then
		return
	end
	G.play({ { "flag", "photoOut" } })
	local limit = G.time + 20
	while ok() and not G.my.photo and G.time < limit do
		G.wait(0.1)
	end
	if not ok() then
		return
	end
	G.play({ { "photo", "photo5" }, { "flag", "photo5" } })
	limit = G.time + 12
	while ok() and G.my.photo and not G.my.closed and G.time < limit do
		G.wait(0.1)
	end
	seq(G, "m6_six_years", { from = "M6_ROSA_01", with = { M6_ROSA_01 = { { "look", "ROSA", false }, { "music", "PLACE" } } } })
	if not ok() then
		return
	end
	if mine then
		G.play({ { "ride", "off", at = "VanDoor" } })
	end
	seq(G, "m6_before", { choices = true })
	if ok() then
		G.play({ { "flag", "briefed" }, { "objective", 1 } })
	end
end
local function rifle(G) -- the long rifle is lent for this hill. As long as the game has no AWM he shoots with what he brought
	local tool = game:GetService("ServerStorage").Tools:FindFirstChild("AWM") and "AWM" or "AKM"
	local full = srv("Loadout").full(tool)
	G.play({ { "give", tool, mag = full[1], reserve = full[2] }, { "flag", "rifle" }, { "peace", "off" }, { "go", "roof" } })
end

-- ===== 6.2 four men on the roof =====
local function shots(G)
	G.my.shots = (G.my.shots or 0) + 1
	if G.my.shots % 12 == 0 then -- nobody stands on this hill with an empty rifle
		G.run({ { "ammo", G.has("AWM") and "AWM" or "AKM", 10 } })
	end
	if underThunder() or G.alive("roof") == 0 then
		return
	end
	if not G.flags.hillHeard then
		G.run({ { "flag", "hillHeard" } })
		hint("roof", 2, 1.5)(G)
	end
	if G.my.duck then
		return
	end
	G.my.duck = true
	G.run({ { "music", "PULSE fast" }, { "order", "roof", "attack", "Sniper" }, { "order", "roof", "fire", "off" }, { "wait", 8 }, { "order", "roof", "fire", "on" }, function()
		G.my.duck = nil
	end })
end
local function roofFalls(G)
	local n = 4 - G.alive("roof")
	if n >= 3 then
		G.run({ { "order", "M6_4", "loop" } })
	end
	if n == 2 and not G.flags.asked then
		G.play({ { "flag", "asked" } })
		local ok = live(G)
		G.wait(3)
		if not ok() or not seq(G, "m6_thunder", { from = "M6_ELENA_02", to = "M6_ELENA_02" }) then
			return
		end
		G.run({ { "choice", "tap_there", none = 6 } }) -- only TAP TAP stands there, for 6 s. With it she breathes out, without it she answers herself
	end
end

-- ===== 6.3 the garden =====
local function rollCall(G)
	local ok = live(G)
	if G.flags.hillHeard and G.state("M6_5") == "calm" then -- he stands behind the gate and shines at the trees
		G.play({ { "look", "M6_5", "GARDEN" }, { "talk", "M6_5", { "M6_5_04" }, state = "calm" }, { "wait", 3 }, { "order", "M6_5", "loop" } })
	elseif G.alive("M6_5") > 0 and not G.flags.hillHeard and not G.flags.called then
		G.play({ { "flag", "called" } })
		seq(G, "m6_roll_call", { radio = "M6_5", who = "M6_5", calm = true, with = { M6_5_02 = { { "act", "M6_5", "press_radio", 1.4 } }, ["after:M6_10_06"] = { { "look", "M6_5", "M6_2" } }, M6_5_01 = { { "look", "M6_5", "GARDEN" }, { "act", "M6_5", "press_radio", 1.4 } }, ["after:M6_10_07"] = { { "look", "M6_5", false } } } })
	end
	if ok() and dead(G) and G.alive("M6_16") > 0 then
		seq(G, "m6_kitchen_call", { radio = "M6_16", who = "M6_16", calm = true })
	end
end
local function goHome(G) -- two men for every bag walk over the bridge while he stands under it
	local n = bags(G) * 2
	for i = 1, n do
		G.run({ { "spawn", "HOME" .. i }, { "order", "HOME" .. i, "hold", i % 2 == 0 and "box" or "bag" }, { "wait", (i - 1) // 2 * 5 + 0.1 }, { "walk", "HOME" .. i, "Home4", 4.6, wait = true, limit = 45 }, { "walk", "HOME" .. i, "Home6", 4.6, wait = true, limit = 45 }, { "order", "HOME" .. i, "leave", "Home8", 4.6 } })
	end
end
local function nuevo(G)
	G.play({ { "spawn", "NUEVO" }, { "wait", 0.4 }, { "flag", "kitchenOpen" }, { "peace", "on", pace = 6 }, { "scene", "glance_nuevo" }, { "walk", "NUEVO", "NuevoHold", 3.4, wait = true, limit = 4 }, { "look", "NUEVO", "you" } })
	seq(G, "m6_kitchen_door", { from = "start:2", with = { M6_NUEVO_01 = { { "order", "NUEVO", "mood", "sad" } }, M6_NUEVO_02 = { { "act", "NUEVO", "look_back", 1 } }, ["after:M6_YOU_01"] = { { "order", "NUEVO", "pose", "hold_wall" } } } })
	G.my.let = true
	G.run({ { "peace", "off" } })
end

-- ===== 6.5 the dark hall =====
local function marble(G)
	local ok = live(G)
	if G.flags.heavyGone or G.flags.loudHouse then
		return
	end
	local function calm()
		return ok() and not G.flags.loudHouse
	end
	seq(G, "m6_marble", { to = "M6_7_02", who = "M6_7", calm = true })
	if not calm() or G.alive("M6_10") == 0 then
		return
	end
	if not seq(G, "m6_marble", { from = "after:M6_7_02", who = "M6_10", calm = true, with = { M6_10_01 = { { "act", "M6_10", "press_radio", 1.5 } }, M6_10_02 = { { "act", "M6_10", "press_radio", 1.5 } } } }) or not calm() then
		return
	end
	G.run({ function() -- the two who walk round the table (chat_button): once, it stops as soon as one of them notices something
		G.wait(15)
		if calm() and not G.flags.chatButton and G.alive("M6_7") > 0 and G.alive("M6_8") > 0 then
			G.play({ { "flag", "chatButton" } })
			for _, id in ipairs({ "B_SOLDIER_C_76", "B_SOLDIER_B_76", "B_SOLDIER_C_77", "B_SOLDIER_B_77", "B_SOLDIER_C_78" }) do
				if not calm() or hunted() then
					return
				end
				G.play({ { "talk", "M6_8", { id }, cast = { SOLDIER_C = "M6_8", SOLDIER_B = "M6_7" } } })
				G.wait(id == "B_SOLDIER_C_77" and 1.4 or 0.3)
			end
		end
	end })
	G.play({ { "flag", "heavyGone" }, { "flag", "boltOpen" }, { "order", "M6_10", "walk", "KITCHEN", 3.6 }, { "wait", 20 } })
	if calm() then
		G.run({ { "order", "M6_10", "guard", "M6_10" } })
	end
end
local function loudHouse(G)
	if G.flags.loudHouse then
		return
	end
	local ok = live(G)
	G.play({ { "flag", "loudHouse" }, { "talk", "M6_10", { "M6_10_10" } }, { "reinforce", "floor", { "DownMarble" } } })
	if bags(G) <= 1 then
		G.play({ { "wait", 1.5 }, { "reinforce", "floor2", { "DownWindow", "DownServants" }, gap = 2 } })
	else
		G.wait(3)
		if ok() then
			G.play({ { "talk", "M6_8", { "M6_8_02" } }, { "talk", "M6_7", { "M6_7_04" } } })
		end
	end
end
local FOUND = { { "talk", "M6_7", { "M6_7_03" } } } -- his light has found you

-- ===== 6.6 the cards =====
local function atDoor() -- in front of the door of the long room, face to the wood
	local door = places().uses().longdoor
	local inside_ = places().mark("LAMPS")
	local out = ((door.at - inside_.Position) * FLAT)
	out = out.Magnitude > 0.1 and out.Unit or V3(-1, 0, 0)
	local feet = V3(door.at.X, inside_.Y, door.at.Z) + out * 2.8
	return CFrame.lookAt(feet, feet - out), CFrame.lookAt(feet + V3(0, 0, 3), feet - out * 2.8)
end
local function floor1(G)
	if G.flags.loudHouse then
		return -- they came down to him
	end
	local a, b = atDoor()
	G.play({ { "spawn", "M6_11" }, { "order", "M6_11", "guard", a } })
	if bags(G) <= 1 then
		G.play({ { "spawn", "M6_12", "M6_13" }, { "order", "M6_12", "guard", b }, { "order", "M6_12", "hold", "phone" } })
	end
end
local function glow(model) -- a phone in front of a face: the light of its screen. Gives back what is to be destroyed
	local head = model and model:FindFirstChild("Head")
	if not head then
		return nil
	end
	local at = Instance.new("Attachment")
	at.Name, at.Position = "PhoneLight", V3(0, -0.7, -1.3)
	local light = Instance.new("PointLight")
	light.Color, light.Brightness, light.Range, light.Shadows, light.Parent = Color3.fromRGB(168, 200, 236), 2.4, 9, false, at
	at.Parent = head
	return at
end
local function numbers(G) -- they do not know what he counts, you will in a moment
	local ok = live(G)
	G.wait(2)
	if not ok() or G.my.told or G.state("M6_11") ~= "calm" then
		return
	end
	G.my.told = true
	local two = G.alive("M6_12") > 0
	local light = glow(places().man(two and "M6_12" or "M6_11"))
	seq(G, two and "m6_numbers" or "m6_numbers_alone", { who = "M6_11", calm = true })
	if light then
		light:Destroy()
	end
end
local function buzz(G) -- his third door: a message on Tito's phone, the screen lights up your face as it lit up theirs, and who stands near hears it
	if G.flags.buzzed then
		return
	end
	local ok = live(G)
	G.play({ { "flag", "buzzed" }, { "sound", "phone_buzz" }, { "text", "M6_V01", hand = true } })
	local you = game:GetService("Players"):GetPlayers()[1]
	local light = glow(you and you.Character)
	srv("EnemyHub").noise(G.pos, 17)
	local limit = G.time + 5
	while ok() and G.time < limit and not G.my.away do
		G.wait(0.1)
	end
	if light then
		light:Destroy()
	end
end
local function door(G) -- Vargo counts the doors he hears. The one from the stairs was the first
	G.my.doors = (G.my.doors or 1) + 1
	if G.my.doors == 2 then
		G.run({ numbers })
	elseif G.my.doors >= 3 then
		buzz(G)
	end
end
local ROOM = { door }
local function office(G) -- the small office has two doors: in at one side of the furniture, out at the other
	G.my.officeIn = G.pos
	door(G)
end
local function officeOut(G)
	if G.my.officeIn and flat(G.pos, G.my.officeIn) > 9 and not G.my.officeOut then
		G.my.officeOut = true
		door(G)
	end
end

-- ===== 6.7 four lamps =====
local function lamp(id)
	return { again = true, { "flag", id }, function(G)
		if not G.flags.lampSeen then
			G.run({ { "flag", "lampSeen" }, { "caption", "lamp" } })
		end
	end }
end

-- ===== 6.8 Vargo =====
local function wound(n) -- after a fall: the phases he has won stay won
	for i = 1, n do
		local m = places().man("VARGO")
		local hum = m and m:FindFirstChildOfClass("Humanoid")
		if hum then
			hum:TakeDamage(151)
		end
		if i < n then
			task.wait(1.1)
		end
	end
end
local function second(G) -- he puts the hat on and calls for light
	local ok = live(G)
	hat(CFrame.new(0, -200, 0))
	if bags(G) >= 3 then
		seq(G, "m6_nobody_comes", { to = "M6_VARGO_16" })
		return
	end
	if not seq(G, "m6_bring_a_light", { to = "M6_VARGO_02" }) then
		return
	end
	G.play({ { "spawn", "M6_14", "M6_15" }, { "order", "lights", "fire", "off" }, { "flag", "closetOpen" }, { "wait", 0.7 }, { "order", "M6_14", "walk", "LightIn1", 7 }, { "wait", 0.5 }, { "order", "M6_15", "walk", "LightIn2", 7 }, { "wait", 0.8 } })
	seq(G, "m6_bring_a_light", { from = "M6_14_01", with = { M6_VARGO_17 = { { "look", "lights", "VARGO" }, { "act", "VARGO", "shield_eyes", 1.4 } } } })
	if ok() then
		G.play({ { "order", "lights", "fire", "on" }, { "order", "lights", "attack" } })
	end
end
local function third(G)
	hat(CFrame.new(0, -200, 0))
	flash(G, 3)
	sky.next = 4
	G.play({ { "flag", "balconyOpen" }, { "music", "PULSE fast" } })
end
local function study(G)
	local ok = live(G)
	G.run({ function()
		shut(G, "STUDY", "studydoor", "studyOpen")
	end })
	G.play({ { "spawn", "VARGO" }, { "wait", 0.3 } })
	if G.flags.vargo2 then
		G.play({ { "order", "VARGO", "attack" }, { "boss", "VARGO", W.title } })
		wound(G.flags.vargo3 and 2 or 1)
		if ok() then
			(G.flags.vargo3 and third or second)(G)
		end
		return
	end
	if not through(G, "studydoor", 8) then
		return
	end
	seq(G, "m6_raining_in", { to = "M6_VARGO_01" })
	if not ok() then
		return
	end
	G.play({ { "wait", 2.5 }, { "order", "VARGO", "attack" }, { "boss", "VARGO", W.title } }) -- the three taps are his own
end

-- ===== 6.9 the chair =====
local function buzzing(G) -- the phone on the desk does not stop before a hand takes it
	local ok = live(G)
	while ok() and not G.my.answered do
		G.play({ { "sound", "phone_buzz", "VargoPhone" } })
		G.wait(1.6)
	end
end
local function friday(G)
	local ok = live(G)
	G.play({ { "safe", "on" }, { "boss", "VARGO", false }, { "objective", false }, { "peace", "on", pace = 7 }, { "clear", "lights" }, { "caption", "gold" }, { "music", "PLACE" }, { "flag", "studyOpen" } })
	G.run({ { "walk", "VARGO", "VargoWalk2", 3, wait = true, limit = 6 }, { "walk", "VARGO", "VargoHome1", 3, wait = true, limit = 8 }, { "walk", "VARGO", "VargoHome2", 3, wait = true, limit = 8 }, { "order", "VARGO", "sit", "VargoChair" } })
	local seat, limit = places().mark("VargoChair"), 22
	while ok() and G.time < limit do -- he walks past you and sits down by himself. You follow him
		local m = places().man("VARGO")
		if m and flat(m:GetPivot().Position, seat.Position) < 3 and G.near("SceneYou", 9) then
			break
		end
		G.wait(0.1)
	end
	if not ok() then
		return
	end
	hat(seat * CFrame.new(0.2, 2.5, -1.5) * CFrame.Angles(math.rad(-6), 0, 0)) -- on his knee
	local vargo = places().man("VARGO")
	local worn = vargo and vargo:FindFirstChild("Hat", true)
	if worn and worn:IsA("BasePart") then
		worn.Transparency = 1 -- one hat: the one on his knee
	end
	G.play({ { "blink", 0.5 }, { "wait", 0.16 }, { "place", "SceneYou", cut = true }, { "order", "VARGO", "place", "VargoChair", "sit_chair" }, { "peace", "on", pace = 1 }, { "wait", 0.2 }, { "scene", "friday1", wait = true }, { "flag", "nutOut" } })
	while ok() and not G.my.held do
		G.wait(0.1)
	end
	if not ok() then
		return
	end
	G.play({ { "scene", "friday2", wait = true }, { "flag", "rings" } })
	G.run({ buzzing })
	while ok() and not G.my.answered do
		G.wait(0.1)
	end
	if ok() then
		G.play({ { "scene", "friday3", wait = true }, { "fade", "out", 0 }, { "give", "Gold Desert Eagle" }, { "next" } })
	end
end
local function open(G) -- the first look at the garden: who walks there tonight
	local list = { "spawn", "M6_5" }
	if bags(G) == 0 then
		table.insert(list, "M6_6G")
	end
	if dead(G) then
		table.insert(list, "M6_16")
	end
	G.play({ { "flag", "nuevoDead", dead(G) }, list, G.flags.hillHeard and { "order", "M6_5", "guard", "GardenA5" } or nil })
end

local BEFORE = { hillDone = true, gateCut = true, lamp1 = true, lamp2 = true, lamp3 = true, lamp4 = true } -- for the points below
local DARK = { hillDone = true, gateCut = true, kitchenOpen = true, cellarOpen = true, leverL = true, leverR = true, dark_house = true }
local UP = { hillDone = true, gateCut = true, dark_house = true, leverL = true, leverR = true, cardsRead = true, photo6 = true, longOpen = true, buzzed = true }
local LIT = table.clone(UP)
LIT.lamp1, LIT.lamp2, LIT.lamp3, LIT.lamp4, LIT.guardDown, LIT.studyOpen, LIT.longOpen = true, true, true, true, true, true, nil
local GUNS = { { "Knife", -1, -1 }, { "USP Compact SD", 12, 36 }, { "AKM", 30, 90 }, { "Remington 870", 6, 24 } }

return {
	id = "M6", version = 1, map = "Map_M6", place = "HILL", start = "hill", data = data, tick = weather, papers = { "sheet", "slip", "cards" },
	guns = function(G) -- what he took from the gun table. The rifle waits in the van; nobody goes in there without a knife and one gun
		local list, gun = {}, false
		for _, name in ipairs(G.book.carry or require(script.Parent.Chapter).owned("M6")) do
			if name ~= "AWM" then
				table.insert(list, name)
				gun = gun or name ~= "Knife"
			end
		end
		if not table.find(list, "Knife") then
			table.insert(list, 1, "Knife")
		end
		if not gun then
			table.insert(list, "USP Compact SD")
		end
		return list
	end,
	points = { -- for tests: start right here
		HILL = { beat = "hill" }, BAGS0 = { beat = "hill", cp = "HILL", facts = { bags = 0 }, have = GUNS }, BAGS2 = { beat = "hill", cp = "HILL", facts = { bags = 2 }, have = GUNS }, BAGS3 = { beat = "hill", cp = "HILL", facts = { bags = 3 }, have = GUNS },
		NODOOR = { beat = "hill", cp = "HILL", facts = { nuevoDead = true }, have = GUNS },
		ROOF = { beat = "roof", cp = "HILL", have = GUNS, flags = { lamp1 = true, lamp2 = true, lamp3 = true, lamp4 = true, briefed = true } },
		GARDEN = { beat = "door", have = GUNS, flags = BEFORE }, SWITCH = { beat = "marble", have = GUNS, flags = DARK }, CARDS = { beat = "cards", have = GUNS, flags = DARK },
		LAMPS = { beat = "lamps", have = GUNS, flags = UP }, STUDY = { beat = "study", have = GUNS, flags = LIT }, STUDY3 = { beat = "study", cp = "STUDY", have = GUNS, flags = LIT, facts = { bags = 3 } },
		END = { beat = "friday", cp = "BALCONY", have = GUNS, flags = LIT, alive = { "VARGO" } },
	},
	on = {
		["use:S1"] = { once = true, { "secret", "sheet" } }, ["use:S2"] = { once = true, { "secret", "slip" } },
		["look:clock"] = { once = true, { "caption", "clock" } }, ["look:frames"] = { once = true, { "caption", "frames" } }, ["look:bed"] = { once = true, { "caption", "bed" } },
		["use:table"] = { once = true, { "caption", "table" } },
	},
	beats = {
		hill = {
			enter = { function(G)
				if not G.again then
					table.clear(hinted)
				end
			end, { "checkpoint", "HILL" }, { "objective", false }, { "music", "PLACE" }, { "rain", 1, seconds = 0 }, { "peace", "on", pace = 8 }, hill, { "wait", 10 }, hint("hill", 1) },
			on = {
				["use:van"] = { function(G) G.my.photo = true end }, ["away:photo5"] = { function(G) G.my.closed = true end },
				["use:rifle"] = { rifle },
			},
		},
		roof = {
			enter = { { "checkpoint", "HILL", now = true }, { "objective", 1 }, { "music", "PULSE" }, { "spawn", "M6_1", "M6_2", "M6_3", "M6_4" }, { "order", "M6_4", "stop" }, function(G)
				local ok, limit = live(G), G.time + 14
				sky.next = 20
				while ok() and not G.near("Sniper", 8) and G.time < limit do -- the hill waits until he lies behind the stone
					G.wait(0.1)
				end
				sky.next = G.again and 2.5 or 6.5 -- the first flash only teaches
				if not G.again and ok() then
					seq(G, "m6_thunder", { to = "M6_ELENA_06" })
				end
			end },
			on = {
				["shot"] = { again = true, shots },
				["after:40"] = { { "order", "M6_4", "loop" } },
				["down:M6_1"] = { roofFalls }, ["down:M6_2"] = { roofFalls }, ["down:M6_3"] = { roofFalls }, ["down:M6_4"] = { roofFalls },
				["chose:tap_there:0"] = { { "talk", "radio", { "M6_ELENA_07" } } },
				["dead:roof"] = { { "music", "PLACE" }, { "wait", 1.4 }, { "flag", "hillDone" }, { "go", "door" } },
			},
		},
		door = {
			enter = { { "take", "AWM" }, { "checkpoint", "HILL" }, { "objective", 2 }, open },
			on = {
				["enter:DITCH"] = { goHome },
				["use:chain"] = { { "caption", "pliers" }, { "checkpoint", "GARDEN", least = LEAST }, { "wait", 2 }, rollCall },
				["spotted"] = { function(G)
					G.my.seen = true
				end, { "wait", 2 }, { "flag", "frontOpen" }, { "flag", "pairOut" }, { "reinforce", "pair", { "M6_5", "M6_6" }, gap = 0.9 } },
				["seen:M6_7"] = FOUND,
				["use:key"] = { { "flag", "kitchenKey" } },
				["use:kitchen"] = { { "flag", "kitchenOpen" } },
			},
			tick = function(G, dt)
				local my = G.my
				mood(G, "PLACE", "PULSE fast")
				if not G.flags.gateCut and G.near("GARDEN", 12) then
					hint("door", 1)(G)
				elseif not G.flags.kitchenOpen and hunted() and G.near("NUEVO", 8.5) then
					hint("door", 3)(G)
				end
				my.quiet = hunted() and 0 or (my.quiet or 99) + dt
				if not dead(G) and not my.opened and not G.flags.kitchenOpen and my.quiet >= (my.seen and 10 or 0) and G.near("NUEVO", 8.5) then
					my.opened = true
					G.run({ nuevo })
				elseif G.flags.kitchenOpen and (my.let or dead(G)) and G.inside.KITCHEN and not my.gone then
					my.gone = true
					G.run({ { "go", "switch" } })
				end
			end,
		},
		switch = {
			enter = { { "checkpoint", "KITCHEN", least = LEAST }, { "peace", "off" }, { "objective", 3 }, { "music", "QUIET" }, { "order", "NUEVO", "leave", "GARDEN", 4.2 } },
			on = {
				["enter:CELLAR"] = { { "wait", 5 }, hint("switch", 1) },
				["use:switch"] = { { "flag", "leverL" }, { "flag", "leverR" }, { "flag", "dark_house" }, { "music", "SILENCE" }, { "talk", "YOU", { "M6_YOU_02" } }, { "wait", 0.8 },
					{ "flag", "lamp1", false }, { "flag", "lamp2", false }, { "flag", "lamp3", false }, { "flag", "lamp4", false }, { "clear", "pair" }, { "clear", "M6_6G" }, { "clear", "M6_16" }, { "clear", "home" }, { "clear", "NUEVO" }, { "flag", "frontOpen", false },
					{ "scene", "dark_house", wait = true }, function(G)
						if G.state("M6_5") == "calm" then
							seq(G, "m6_no_light", { to = "M6_5_03", who = "M6_5", calm = true })
							G.play({ { "order", "M6_5", "leave", "GARDEN", 4.5 }, { "wait", 1 } })
						else
							G.play({ { "clear", "M6_5" } })
						end
					end, { "go", "marble" } },
			},
		},
		marble = {
			enter = { { "checkpoint", "SWITCH", now = true, least = LEAST }, { "objective", 4 }, function(G)
				G.play({ { "spawn", "M6_10" }, bags(G) == 0 and { "spawn", "M6_9S" } or nil })
				if not G.flags.pairOut then -- who has run out into the garden is missing in here
					G.play({ { "spawn", "M6_7", "M6_8" } })
				end
			end },
			on = {
				["after:40"] = { hint("marble", 2) },
				["enter:HALLM"] = { hint("marble", 1), marble }, -- he comes up into the middle of them
				["spotted"] = { loudHouse }, ["seen:M6_7"] = FOUND,
				["enter:FLOOR1"] = { { "go", "cards" } },
			},
			tick = function(G)
				mood(G, "QUIET tone_clock", "PULSE fast")
			end,
		},
		cards = {
			enter = { { "checkpoint", "CARDS", least = LEAST }, { "objective", 4 }, floor1 },
			on = {
				["enter:ROOM1"] = ROOM, ["enter:ROOM2"] = { office }, ["enter:ROOM3"] = ROOM, ["enter:ROOM4"] = ROOM, ["leave:ROOM2"] = { again = true, officeOut },
				["away:phone"] = { function(G) G.my.away = true end },
				["use:cards"] = { { "secret", "cards" } },
				["away:cards"] = { { "flag", "cardsRead" }, function(G)
					seq(G, "m6_you_stopped", { choices = true })
				end },
				["use:photo6"] = { { "photo", "photo6" }, { "flag", "photo6" } },
				["seen:M6_13"] = { { "order", "M6_13", "fire", "off" }, { "talk", "M6_13", { "M6_13_01" } }, { "wait", 9 }, { "order", "M6_13", "fire", "on" } }, -- he does not shoot before you do
				["shot"] = { { "order", "M6_13", "fire", "on" } },
				["use:longdoor"] = { { "flag", "longOpen" }, { "clear", "pair" }, hint("cards", 2, 1.5), buzz },
				["enter:LONGROOM"] = { { "go", "lamps" } },
			},
			tick = function(G)
				mood(G, "QUIET", "PULSE fast")
			end,
		},
		lamps = {
			enter = { { "checkpoint", "LAMPS", now = true, least = LEAST }, { "objective", 4 }, { "music", "PULSE fast" }, function(G)
				if not through(G, "longdoor", 8) then
					return
				end
				G.run({ function()
					shut(G, "LONGROOM", "longdoor", "longOpen")
				end })
				G.play({ { "clear", "floor" }, { "clear", "floor2" }, { "clear", "hall" }, { "clear", "pair" }, { "spawn", "BODYGUARD" }, hint("lamps", 1), { "wait", G.again and 0.6 or 1.6 }, { "order", "BODYGUARD", "attack" } })
			end },
			on = {
				["use:lamp1"] = lamp("lamp1"), ["use:lamp2"] = lamp("lamp2"), ["use:lamp3"] = lamp("lamp3"), ["use:lamp4"] = lamp("lamp4"),
				["down:BODYGUARD"] = { { "flag", "guardDown" }, { "music", "QUIET" } },
				["use:studydoor"] = { { "flag", "studyOpen" }, { "music", "SILENCE" } },
				["enter:STUDY"] = { { "go", "study" } },
			},
			tick = function(G, dt) -- he has lost you: he comes again
				G.my.idle = G.state("BODYGUARD") and not hunted() and G.time > 6 and (G.my.idle or 0) + dt or 0
				if G.my.idle > 4 then
					G.my.idle = 0
					G.run({ { "order", "BODYGUARD", "attack" } })
				end
			end,
		},
		study = {
			enter = { { "checkpoint", "STUDY", now = true, least = LEAST }, { "objective", 4 }, { "music", "SILENCE" }, study },
			on = {
				["look:hat"] = { function(G)
					if not G.flags.vargo2 then
						G.run({ { "caption", "hat" } })
					end
				end },
				["boss:VARGO:2"] = { { "flag", "vargo2" }, { "checkpoint", "STUDY", now = true, least = LEAST }, { "music", "PULSE" }, second },
				["boss:VARGO:3"] = { { "flag", "vargo3" }, { "checkpoint", "STUDY", now = true, least = LEAST }, third },
				["beaten:VARGO"] = { { "safe", "on" }, { "go", "friday" } },
			},
			tick = function(G, dt) -- he never forgets you, but he may have lost you behind a door
				local m = places().man("VARGO")
				local tap = m and m:GetAttribute("TapAt")
				if tap and tap ~= G.my.tap then -- his ring on the wood
					G.my.tap, G.my.taps = tap, (G.my.taps or 0) + 1
					hint("study", 1, 1.5)(G)
					if G.my.taps == 3 then
						hint("study", 2, 4.5)(G) -- after the two shots that follow the third tap
					end
					G.run({ { "caption", "tik" } })
				end
				G.my.idle = G.state("VARGO") and not hunted() and G.time > 14 and (G.my.idle or 0) + dt or 0
				if G.my.idle > 3 then
					G.my.idle = 0
					G.run({ { "order", "VARGO", "attack" } })
				end
			end,
		},
		friday = {
			enter = { friday },
			on = { ["use:hand"] = { function(G) G.my.held = true end }, ["use:phone"] = { function(G) G.my.answered = true end } },
		},
	},
}
