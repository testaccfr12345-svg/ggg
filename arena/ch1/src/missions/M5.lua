-- THE HIT, Mission 5 HIS MONEY (language: MissionServer). Beats: nail shelf eyes press safe count bigman bags bag2 bag3 run.
-- Elena's voice means go, her silence means stand still. Later her silence is grief, and in the dark her voice is the danger.
-- Flags in: fact roof (H4). Out: facts saidOne, bags (1 to 3). Photo 5 is only seen here: Rosa keeps it, he gets it in M6.
-- One bag is always in one place: flag carry = its number (in his hand), flag bagfloor = "n x y z" (it lies there), flag bagin = how many lie in the van.
local RunService = game:GetService("RunService")
local data = require(script.Parent.M5_Data)
if RunService:IsClient() then -- the hands of this mission: lamp, bag, prompts without a place
	task.spawn(function()
		require(script.Parent:WaitForChild("M5_Scenes")).hands(data)
	end)
end
local Lamp, BIG = data.lamp, data.big
local FLAT, UP = Vector3.new(1, 0, 1), Vector3.yAxis
local LOUD = { nail = true, shelf = true, eyes = true, press = true }
local EAGLE = { ["Desert Eagle"] = { 9, 18 } }

local told = {} -- what he has heard does not come again after a fall. Empty at every new start
local function first(key)
	local new = not told[key]
	told[key] = true
	return new
end
local goalNow
local function goal(n)
	return function(G)
		if G.again or goalNow ~= n then
			goalNow = n
			G.run({ { "objective", n or false } })
		end
	end
end
local function once(key, list) -- only the first time in this try from the start
	return function(G)
		if first(key) then
			G.play(list)
		end
	end
end

local function heard(key, list) -- the same, but what a fall has cut off he hears again
	return function(G)
		if not told[key] then
			local since = G.since
			G.play(list)
			if G.since == since and not game:GetService("Players"):GetPlayers()[1]:GetAttribute("Down") then
				told[key] = true
			end
		end
	end
end

-- ===== server: what the brains know =====
local Hub, Senses
local function world() -- only here where they exist (tests without an engine have no Senses)
	if not Hub then
		local SSS = game:GetService("ServerScriptService")
		Hub = require(SSS:WaitForChild("EnemyHub"))
		local s = SSS:FindFirstChild("Senses")
		Senses = s and require(s)
	end
	return Hub, Senses
end
local function you()
	local p = game:GetService("Players"):GetPlayers()[1]
	local c = p and p.Character
	return p, c and c:FindFirstChildOfClass("Humanoid"), c and c:FindFirstChild("HumanoidRootPart")
end
local function rootOf(who)
	local m = world().first(who)
	return m and m:FindFirstChild("HumanoidRootPart"), m
end
local function far(G, who) -- studs to him, nil = he is down
	local r = rootOf(who)
	return r and ((r.Position - G.pos) * FLAT).Magnitude
end
local function nearUse(G, id, reach) -- a thing one uses, by its place in the map
	local map = require(game:GetService("ReplicatedStorage"):WaitForChild("Places")).map()
	local p = map and map:FindFirstChild("Uses") and map.Uses:FindFirstChild(id)
	return p ~= nil and ((p.Position - G.pos) * FLAT).Magnitude < reach and math.abs(p.Position.Y - G.pos.Y) < 6
end
local function hint(id) -- at its moment, once
	return function(G)
		if first("hint_" .. id) then
			G.run({ { "hint", id } })
		end
	end
end
local HUNTS = { alert = true, warn = true, combat = true, search = true }
local function hunted(G, ...)
	for _, who in ipairs({ ... }) do
		if HUNTS[G.state(who) or ""] then
			return true
		end
	end
	return false
end
local function still(on) -- he stands in the niche and does not move: nobody sees him
	local p = you()
	if p and (p:GetAttribute("Unseen") == true) ~= on then
		p:SetAttribute("Unseen", on or nil)
	end
end

-- ===== the bag =====
local function drop(G, at) -- it lies at this place from now on
	local n = G.flags.carry
	if n then
		G.play({ { "flag", "carry", false }, { "flag", "bagfloor", string.format("%d %.2f %.2f %.2f", n, at.X, at.Y, at.Z) } })
	end
end
local function feet(G)
	local s = world() and Senses
	local floor = s and s.ground(G.pos, 4)
	return (floor or G.pos) - Vector3.new(0, 3, 0)
end
local function bagUp(G)
	local n, x, y, z = string.match(G.flags.bagfloor or "", "^(%d) (%S+) (%S+) (%S+)$")
	if n and not G.flags.carry and (G.pos - Vector3.new(tonumber(x), tonumber(y) + 3, tonumber(z))).Magnitude < 9 then
		G.play({ { "flag", "bagfloor", false }, { "flag", "carry", tonumber(n) }, { "sound", "cloth_grab" } })
	end
end
local health = 100
local function hits(G) -- a hit knocks the bag out of his hand, and they shoot worse at a man who carries one: nobody wants to explain a hole in it
	local p, hum = you()
	if not hum then
		return
	end
	local now = hum.Health
	local lost = health - now
	health = now
	if lost > 2.5 and G.flags.carry and not p:GetAttribute("Down") then
		if G.beat ~= "bigman" then
			hum.Health = math.min(hum.MaxHealth, now + lost * 0.4)
			health = hum.Health
		end
		if (G.my.dropAt or -9) < G.time then
			G.my.dropAt = G.time + 1.2
			drop(G, feet(G))
			G.run({ { "sound", "cloth_grab" } })
		end
	end
end

-- ===== the lamp: the same function as on his screen, so what he sees is what they see =====
local entry, entryMap
local function lamp(G)
	local _, S = world()
	if not S then
		return
	end
	local lamps, map = S.lamps()
	if map ~= entryMap then
		entry, entryMap = nil, map
		for _, l in ipairs(lamps) do
			if l.id == Lamp.id then
				entry = { l = l, at = l.at, lit = l.lit, far = l.far, of = Lamp.of(map) }
			end
		end
	end
	if not entry or not entry.of then
		return
	end
	local l, from = entry.l, G.flags.swing
	if from then
		local pool = Lamp.pool(entry.of.hook, entry.of.push, Lamp.angle(Hub.now(), from, G.flags.swingstop or nil), entry.at.Y - 3.6)
		l.at, l.lit, l.far = Vector3.new(pool.X, entry.at.Y, pool.Z), Lamp.RADIUS, Lamp.RADIUS
	elseif l.at ~= entry.at then
		l.at, l.lit, l.far = entry.at, entry.lit, entry.far
	end
end

-- ===== BIGMAN: slow, he goes to where he last saw or heard something. In the light he sees you, and you him =====
local function bigStart(G)
	world()
	local r, m = rootOf("BIGMAN")
	if not r then
		return
	end
	local my = G.my
	my.life, my.goal, my.search = BIG.life, nil, 0
	local hum = m:FindFirstChildOfClass("Humanoid")
	if not hum then -- a puppet of the tests
		return
	end
	m:SetAttribute("Life", 1)
	m:SetAttribute("NoGrab", true)
	hum.HealthChanged:Connect(function(h) -- his life is counted here: no single bullet ends him
		if h >= hum.MaxHealth or m:GetAttribute("Killed") then
			return
		end
		local lit = not Senses or my.catch ~= nil or Senses.lit(r.Position) >= BIG.light
		my.life -= math.min(lit and BIG.lit or BIG.dark, hum.MaxHealth - h) * (my.catch and BIG.stun or 1)
		my.hurt = Hub.now()
		hum.Health = hum.MaxHealth
		m:SetAttribute("Life", math.max(0, my.life / BIG.life))
	end)
end
local function bigDown(G, m)
	local my = G.my
	my.over = true
	if m:GetAttribute("Duel") then
		m:SetAttribute("Duel", nil)
	end
	if my.holds then
		my.holds = nil
		m:SetAttribute("Hold", "none")
		local at = m:GetPivot().Position + m:GetPivot().LookVector * 2.5
		drop(G, Vector3.new(at.X, G.at("BigYou").Y, at.Z))
	end
	Hub.order("BIGMAN", "calm")
	Hub.order("BIGMAN", "stop")
	Hub.order("BIGMAN", "act", "fall_sit", { len = 1.6, look = false })
	m:SetAttribute("Killed", "beaten")
	m:SetAttribute("State", "beaten")
	m:SetAttribute("Pose", "sit_floor")
	m:SetAttribute("Spare", true) -- nothing can hurt him any more, the gun sinks
	m:SetAttribute("Lies", m:GetPivot().Position - UP * 3)
	local r = m:FindFirstChild("HumanoidRootPart")
	if r then
		r.Anchored = true
	end
	Hub.gone(m, "beaten")
end
local function bigThink(G)
	local my = G.my
	local r, m = rootOf("BIGMAN")
	if not r or not my.life or my.over then
		return
	elseif my.life <= 0 then
		return bigDown(G, m)
	end
	local S = Senses
	local y = S and S.you()
	local t = Hub.now()
	if G.time > 24 then
		hint("bigman2")(G)
	end
	if not y or Hub.held(m) then
		return
	end
	local gap = ((y.at - r.Position) * FLAT).Magnitude
	-- the bag flies: he can not help it, both arms
	if my.catch then
		if t < my.catch then
			return
		end
		my.catch, my.holds = nil, nil
		Hub.order("BIGMAN", "hold", "none")
		local at = r.Position + r.CFrame.LookVector * 2.2
		drop(G, Vector3.new(at.X, r.Position.Y - 3, at.Z))
		my.goal, my.knew = y.at, t
	end
	local lit = y.lit >= BIG.light
	local free = S.clear(r.Position + UP * 1.5, y.chest) or S.clear(r.Position + UP * 1.5, y.head)
	local heard = y.speed > BIG.step and not y.crouch and gap < BIG.ear
	local shot = (you()):GetAttribute("ShotAt") or 0
	heard = heard or my.shot ~= nil and shot ~= my.shot
	my.shot = shot
	local sees = lit and free
	if m:GetAttribute("Duel") then -- his fists are at you. You get away in the dark, or by a few steps: he does not run after anybody
		my.lost = (sees or gap < 5) and 0 or (my.lost or 0) + 0.1
		if gap > BIG.lose or gap > 5.6 and my.lost > 1.4 then
			m:SetAttribute("Duel", nil)
			my.goal, my.knew, my.lost, my.sent = y.at, t, 0, nil
		end
		return
	end
	if my.listen then -- after TAP TAP he looks past you
		if t < my.listen and not my.hurt and not (my.shotAt and shot ~= my.shotAt) then
			return
		end
		my.listen = nil
	end
	if m:GetAttribute("State") ~= "calm" then
		Hub.order("BIGMAN", "calm")
		my.sent = nil
	end
	if sees or heard or my.voice or gap < 3.5 and free then
		my.goal, my.knew = y.at, t
		if sees and told.stayout and first("bagdown") then -- the light goes over him, he has seen the bag
			G.run({ { "talk", "BIGMAN", { "M5_BIGMAN_02" } } })
		end
	elseif my.hurt and t - my.hurt < 0.3 then
		my.goal, my.knew = y.at, t
	end
	if gap < BIG.grab and free and (sees or heard or my.voice or gap < 4) then
		my.voice = nil
		Hub.order("BIGMAN", "attack")
		return
	end
	if my.knew and t - my.knew > 3.5 or not my.goal then -- nothing any more: a round about the lamp and the press, slowly
		if not my.round or ((my.round - r.Position) * FLAT).Magnitude < 2.5 or t - my.roundAt > 9 then
			my.search = my.search % 4 + 1
			local at = G.at(({ "BigWalk1", "BigWalk4", "BigLamp", "BigWalk3" })[my.search])
			my.round, my.roundAt = at and at + UP * 3 or r.Position, t
			Hub.order("BIGMAN", "look", "free")
		end
		my.goal = my.round
	else
		my.round = nil
	end
	local moved = my.sent and ((my.sent - my.goal) * FLAT).Magnitude
	if not my.sent or moved > 2 and t - my.sentAt > 0.3 or t - my.sentAt > 4 and ((my.goal - r.Position) * FLAT).Magnitude > 3 then
		my.sent, my.sentAt = my.goal, t
		Hub.order("BIGMAN", "walk", my.goal - UP * 3, 4.6)
		if my.knew and t - my.knew < 1 then
			Hub.order("BIGMAN", "look", my.goal)
		end
	end
end
local function stayOut(G) -- the first one hears of him: out of the dark, for the two men in the corridor door
	if first("stayout") and G.alive("BIGMAN") > 0 then
		G.play({ { "talk", "BIGMAN", { "M5_BIGMAN_01" } } })
	end
end
local function throw(G)
	local my = G.my
	local r, m = rootOf("BIGMAN")
	local gap = far(G, "BIGMAN")
	if not G.flags.carry or not gap or gap > BIG.throw + 3 or my.over or my.catch then
		return
	end
	my.catch, my.holds = Hub.now() + 0.45 + BIG.catch, true
	my.goal, my.sent, my.listen = nil, nil, nil
	G.wait(0.4)
	if m:GetAttribute("Duel") then
		m:SetAttribute("Duel", nil)
	end
	Hub.order("BIGMAN", "calm")
	Hub.order("BIGMAN", "stop")
	Hub.order("BIGMAN", "act", "take", { len = 0.5, hold = "bag", look = "you" })
	Hub.order("BIGMAN", "hold", "bag")
	G.run({ { "sound", "cloth_grab", "BIGMAN" }, { "sound", "leather_creak", "BIGMAN" } })
end

-- ===== the beats bags, bag2, bag3: the same way three times, every time another wave =====
local function handover(G) -- into Rosa's arms, or into the van
	local n = G.flags.carry
	if not n then
		return
	end
	local new = (G.flags.bagin or 0) + 1
	G.play({ { "flag", "carry", false }, { "flag", "bagin", new }, { "sound", "cloth_grab", "ROSA" }, { "act", "ROSA", "take", 0.6, { hold = "bag" } }, { "count", "bags", new, 3, "BAGS" }, { "wait", 0.5 } })
	G.run({ { "act", "ROSA", "put", 0.8, { hold = "none" } } })
	G.event("in:" .. new)
end
local function bagBeat(n, more)
	local on = {
		["handover"] = { again = true, handover }, ["use:load"] = { again = true, handover },
		["use:van"] = { again = true, function(G)
			if (G.flags.bagin or 0) > 0 and not G.flags.carry then
				G.run({ { "go", "run" } })
			end
		end },
	}
	for k, v in pairs(more.on) do
		on[k] = v
	end
	return { enter = more.enter, on = on, tick = more.tick }
end

local function run(who, line) -- a shout, only if he still lives
	return function(G)
		if G.alive(who) > 0 then
			G.run({ { "talk", who, { line } } })
		end
	end
end

return {
	id = "M5", version = 1, map = "Map_M5", place = "NAIL", start = "nail", data = data,
	people = { "M5_1", "M5_2", "M5_3", "M5_4", "M5_5", "BIGMAN", "M5_6", "M5_7", "M5_8", "M5_9", "M5_10", "M5_11" },
	papers = { "shelf", "sheet", "book" },
	points = { -- tests: start right here
		NAIL = { beat = "nail" },
		ROOF = { beat = "nail", cp = "NAIL", facts = { roof = true } },
		EYES = { beat = "eyes", alive = { "M5_3", "M5_4", "M5_5" }, flags = { wiped = true, backdoor = true, door_corr = true } },
		PRESS = { beat = "press", cp = "EYES", alive = { "M5_5" }, flags = { backdoor = true, door_corr = true, hacked = true, hack_cam1 = true, hack_cam2 = true, door_press = true } },
		SAFE = { beat = "safe", flags = { backdoor = true, door_corr = true, door_press = true, door_store = true, press = true, hacked = true, hack_cam1 = true, hack_cam2 = true } },
		COUNT = { beat = "count", cp = "SAFE", have = { { "Desert Eagle", 9, 27 } }, flags = { backdoor = true, door_corr = true, door_press = true, door_store = true, press = true, safe = true, eagle = true, bookread = true } },
		LAMP = { beat = "bigman", have = { { "Desert Eagle", 9, 27 } }, flags = { backdoor = true, door_corr = true, door_press = true, door_store = true, safe = true, eagle = true, bookread = true, counted = true, carry = 1, dark_house = true }, used = { bag1 = true, gun = true, book = true, envelope = true } },
		BAG1 = { beat = "bags", have = { { "Desert Eagle", 9, 27 } }, fell = { BIGMAN = "beaten" }, flags = { backdoor = true, door_corr = true, door_press = true, door_store = true, safe = true, eagle = true, bookread = true, counted = true, carry = 1, dark_house = true }, used = { bag1 = true, gun = true, book = true, envelope = true } },
	},
	tick = function(G)
		world()
		lamp(G)
		hits(G)
	end,
	on = { -- in every beat
		["bagup"] = { bagUp },
		["shot"] = { function(G) -- a loud shot before the phone call: two come at once. Nobody calls Vargo about it, they are afraid to
			if LOUD[G.beat] and not G.flags.press and not G.flags.extra then
				G.play({ { "flag", "extra" }, { "flag", "door_corr" }, { "wait", 2 }, G.beat == "nail" and { "flag", "door_west" } or { "wait", 1 }, { "reinforce", "extra", G.beat == "nail" and { "WestIn", "M5_1" } or { "Extra1", "M5_8" } } })
			end
		end },
		["use:machine"] = { once = true, { "caption", "count" } },
		["use:friday"] = { { "secret", "shelf" }, once("envelopes", { { "caption", "envelopes" } }) },
		["sheet"] = { once = true, { "secret", "sheet" }, { "flag", "sheet" }, { "caption", "sheet" } },
		["use:sheet"] = { once = true, { "secret", "sheet" }, { "caption", "sheet" } },
		["use:calendar"] = { again = true, { "hint", "safe" } },
		["noeagle"] = { { "mark", "SafeKneel", 4 } },
		["use:m4"] = { once = true, { "give", "M4A1", mag = 30, reserve = 60 }, { "fact", "m4a1" }, { "caption", "m4" } },
		["use:pipedown"] = { { "place", "PipeFoot" } },
		["look:press"] = { once = true, { "caption", "press" } },
	},
	beats = {
		-- 5.1 -----------------------------------------------------------------------------------
		nail = {
			enter = { { "checkpoint", "NAIL" }, function(G)
				if not G.again then
					table.clear(told)
					goalNow = nil
				end
				health = 100
				still(false)
				if G.facts.roof then
					G.play({ { "flag", "roof" } })
				end
			end, goal(1), { "music", "PLACE" }, { "spawn", "ROSA", "M5_1", "COUNTER_M", "COUNTER_F", "M5_2" }, { "order", "ROSA", "ride", "Van", "SeatD" }, { "order", "COUNTER_M", "sit", "COUNTER_M", "sit_chair" }, { "order", "COUNTER_F", "sit", "COUNTER_F", "sit_chair" },
				{ "act", "COUNTER_M", "type", 1 }, function(G)
					G.run({ { "order", "M5_2", "guard", "M5_2" }, { "wait", 1.5 }, heard("rosa", { { "look", "ROSA", "you" }, { "talk", "ROSA", { "M5_ROSA_02", "M5_YOU_13", "M5_ROSA_03" } } }), function()
						G.my.free = true
					end, { "wait", 0.8 }, { "look", "ROSA", false } })
				end },
			on = {
				["enter:BACKYARD"] = { function(G) -- one voice at a time: first Rosa, then the radio, then the man with the phone
					while not G.my.free and G.wait(0.1) do
					end
				end, { "wait", 0.8 }, function(G)
					if G.state("M5_1") == "calm" then
						G.run({ { "act", "M5_1", "on_phone", 16, { hold = "phone" } } })
					end
					if told.taps then
						G.event("tap")
					elseif not G.my.wall then
						G.run({ { "sound", "radio_click" }, { "flag", "tapon" }, { "talk", "radio", { "M5_ELENA_01", 4 } }, function()
							if not G.my.tapped then
								G.event("tap")
							end
						end })
					end
				end },
				["tap"] = { function(G)
					G.my.tapped = true
				end, { "flag", "tapon", false }, { "sound", "radio_tap" }, { "wait", 0.5 }, function(G)
					if not G.my.wall then
						G.run({ heard("taps", { { "talk", "radio", { "M5_ELENA_17" } }, { "wait", 1.5 }, { "caption", "silence" } }) })
					end
				end, { "wait", 3 }, { "talk", "M5_1", { "M5_1_01", 2.2, "M5_1_02", 1.8, "M5_1_03" }, state = "calm" } },
				["look:iron"] = { { "caption", "nohandle" } },
				["use:wipe"] = { { "flag", "tapon", false }, function(G)
					G.my.wall, G.my.tapped = true, true
				end, { "caption", "white" }, heard("wall", { function(G)
					while (far(G, "M5_1") or 99) < 16 and G.wait(0.2) do -- not while he stands near
					end
				end, { "talk", "radio", { "M5_YOU_01", 1.6, "M5_ELENA_02", 1.4, "M5_ELENA_03", "M5_YOU_02", 1.2 } } }), function(G)
					G.my.walled = true
					if G.flags.roof then
						G.run({ { "talk", "radio", { "M5_ELENA_19" } } })
					end
				end },
				["use:lock"] = { again = true, hint("nail3"), { "pick", "lock", 1, wait = true } }, -- he may leave it and come back
				["pick:lock"] = { { "flag", "picked" }, function(G)
					while G.my.wall and not G.my.walled and G.wait(0.1) do -- first they finish talking about the key
					end
				end, { "talk", "radio", { "M5_ELENA_18" } } },
				["lift"] = { function(G)
					if G.flags.picked then
						G.play({ { "flag", "backdoor" } })
					end
				end },
				["scrape"] = { again = true, { "sound", "door_scrape", "InsideDoor" }, { "noise", "InsideDoor", 24 } },
				["use:pipe"] = { again = true, { "place", "PipeTop" } },
				["use:skylight"] = { { "sound", "dust_fall", "SkylightDrop" } },
				["enter:COUNTING"] = { { "go", "shelf" } },
			},
			tick = function(G, dt)
				G.my.porch = (G.my.porch or 0) + (G.inside.PORCH and not G.flags.wiped and dt or 0)
				if G.my.porch > 12 then
					hint("nail1")(G)
				end
				if G.time > 22 and not G.inside.BACKYARD and not G.my.shown then
					G.my.shown = true
					G.run({ { "mark", "Gate", 5 } })
				end
			end,
		},
		-- 5.2 -----------------------------------------------------------------------------------
		shelf = {
			enter = { { "flag", "tapon", false }, goal(2), { "music", "PULSE" }, { "spawn", "M5_3", "M5_4", "M5_5" }, { "order", "M5_3", "loop" }, { "order", "M5_4", "guard", "M5_4" }, { "order", "M5_5", "guard", "M5_5" }, { "wait", 0.8 },
				{ "talk", "M5_2", { "M5_2_01", "M5_COUNTER_M_01", "M5_2_02", 1.2, "M5_COUNTER_F_02", 1.8 }, state = "calm" }, function(G)
					G.my.said = true
				end },
			on = {
				["eight"] = { { "flag", "eighton", false }, { "flag", "asked" }, { "sound", "paper_take", "friday" }, { "caption", "print" }, { "choice", "print", wait = true }, function(G)
					local n = G.chose.print or 1
					G.my.asked = false
					G.play({ { "fact", "saidOne", n == 2 }, { "talk", "radio", data.answers.print[n] }, { "music", "QUIET" }, { "wait", 1.8 }, { "talk", "COUNTER_F", { "M5_COUNTER_F_01", "M5_YOU_15", "M5_COUNTER_M_02", "M5_YOU_16", 1.8, "M5_COUNTER_F_03" } }, { "wait", 1.2 },
						{ "act", "COUNTER_F", "stand_up", 0.9 }, { "act", "COUNTER_M", "stand_up", 0.9 }, { "flag", "backdoor" }, { "order", "COUNTER_F", "leave", "Gate", 4.2 }, { "wait", 0.8 }, { "order", "COUNTER_M", "leave", "Gate", 3.6 }, function(G)
						G.my.quiet = G.time -- their machine stands still: that brings him back
					end, { "mark", "CamCorridor", 4 } })
				end },
				["enter:CORRIDOR"] = { { "go", "eyes" } },
				["reached:M5_2:Extra1"] = { function(G) -- at the front door the man with the news: you hear it through the open corridor door
					if not G.facts.nuevoDead and first("nuevo") then
						G.run({ { "wait", 0.8 }, { "talk", "M5_2", { "B_GUNMAN_B_71", "B_SOLDIER_A_75", "B_GUNMAN_B_72", "B_SOLDIER_A_76" }, cast = { GUNMAN_B = "M5_4", SOLDIER_A = "M5_2" }, state = "calm" } })
					end
				end },
			},
			tick = function(G)
				local my = G.my
				if G.time > 6 and my.went then
					hint("shelf1")(G)
				end
				-- eleven o'clock is near: he goes and looks if the front door is shut. 45 s
				if my.said and not my.went and G.state("M5_2") == "calm" and G.time > 3 then
					my.went = G.time
					G.run({ { "flag", "door_corr" }, { "order", "M5_2", "walk", "Extra1", 4.5 } })
				elseif my.went and not my.back and (G.time - my.went > 45 or my.quiet and G.time - my.quiet > 20) and G.state("M5_2") == "calm" then
					my.back = true
					G.run({ G.alive("COUNTER_M") > 0 and { "order", "M5_2", "walk", "M5_2", 4.5 } or { "order", "M5_2", "search", "COUNTER_M" } })
				end
				-- the shelf: when he is out of the room or down, and nobody hunts
				local gap = far(G, "M5_2")
				local gone = gap == nil or my.went and gap > 24
				if not my.ask and gone and not hunted(G, "M5_2", "M5_3", "M5_4") and (nearUse(G, "friday", 9) or my.gone and G.time - my.gone > 9) then
					my.ask = true
					if not G.flags.asked then
						G.run({ { "wait", 1 }, { "talk", "radio", { "M5_YOU_14", 1.6, "M5_ELENA_04" } }, { "flag", "eighton" }, { "mark", "friday", 5 } })
					end
				end
				my.gone = my.gone or gone and G.time or nil
				if hunted(G, "M5_2") and not my.scared then -- under the table with them
					my.scared = true
					G.run({ { "act", "COUNTER_M", "crouch", 1 }, { "act", "COUNTER_F", "crouch", 1 } })
				end
			end,
		},
		-- 5.3 -----------------------------------------------------------------------------------
		eyes = {
			enter = { { "flag", "eighton", false }, { "checkpoint", "EYES" }, goal(2), { "music", "QUIET" }, { "spawn", "M5_3", "M5_4", "M5_5" }, { "order", "M5_3", "loop" }, { "order", "M5_4", "guard", "M5_4" }, { "order", "M5_5", "guard", "M5_5" }, { "order", "M5_2", "guard", "Extra1" }, function(G)
				if G.flags.hacked then
					G.my.eyes = true
				elseif first("bigone") then
					G.run({ { "wait", 0.6 }, { "talk", "M5_3", { "B_GUNMAN_B_69", "B_SOLDIER_B_74", "B_GUNMAN_B_70", "B_SOLDIER_B_75", 2 }, cast = { GUNMAN_B = "M5_4", SOLDIER_B = "M5_3" }, state = "calm" }, { "talk", "M5_3", { "M5_3_01", "M5_4_01", "M5_3_02" }, state = "calm" }, { "wait", 0.8 }, { "talk", "radio", { "M5_ELENA_21", "M5_ELENA_22" } } })
				else
					G.run({ { "wait", 1 }, { "talk", "radio", { "M5_ELENA_22" } } })
				end
			end },
			on = {
				["use:box"] = { again = true, hint("eyes1"), { "hack", "box", 1, wait = true } },
				["left:box"] = { again = true, { "mark", "CamCorridor", 2 } },
				["hack:box"] = { { "flag", "hacked" }, { "flag", "hack_cam1" }, { "flag", "hack_cam2" }, { "camera", "cam1", "off" }, { "camera", "cam2", "off" }, { "checkpoint", "EYES" }, { "wait", 1.2 }, { "talk", "radio", { "M5_ELENA_06" } }, { "wait", 1 }, function(G)
					G.my.eyes = true
				end },
				["reached:M5_4:M5_4_1"] = { { "order", "M5_4", "walk", "M5_4_2", 4.5 } },
				["reached:M5_4:M5_4_2"] = { { "talk", "M5_4", { "M5_4_02" }, state = "calm" }, { "wait", 2.4 }, { "order", "M5_4", "walk", "M5_4", 4.5 }, { "wait", 3.2 }, function(G)
					G.my.left = true
				end },
				["enter:PRESSROOM"] = { { "go", "press" } },
			},
			tick = function(G)
				local my = G.my
				if not my.eyes then
					return
				end
				local a, b = G.at("EYES"), G.at("M5_4_2")
				local way = (b - a) * FLAT
				local u = ((G.pos - a) * FLAT):Dot(way.Unit) / way.Magnitude -- how far he is along the wall
				local both = not G.state("M5_3") and not G.state("M5_4")
				local loud = hunted(G, "M5_3", "M5_4", "M5_2")
				-- he comes to the turn: "Wait. Wait. Now." falls on his back
				if not my.now and G.state("M5_3") == "calm" and G.near("EYES", 12) then
					local r = rootOf("M5_3")
					local turn = G.at("M5_3_1")
					my.since = my.since or G.time
					if r and ((r.Position - turn) * FLAT).Magnitude < 1.6 or G.time - my.since > 17 then -- his round takes 14 s: he does not walk it any more, then without him
						my.now = G.time
						G.run({ { "talk", "radio", { "M5_ELENA_07" } } })
						G.run({ { "wait", 1.9 }, { "order", "M5_3", "walk", "M5_4", 4.5 }, { "wait", 0.6 }, { "talk", "radio", { "M5_ELENA_35" } }, hint("eyes2") }) -- round the corner. Another one will come out
					end
				end
				my.now = my.now or not G.state("M5_3") and G.time or nil
				if my.now and not my.blue and u > 0.38 and not loud then
					my.blue = true
					if first("blue") then
						G.run({ { "talk", "radio", { "M5_ELENA_23" } }, function()
							my.can = true
						end })
					else
						my.can = true
					end
				end
				if my.can and not my.stop and u > 0.6 and u < 1.1 and not loud then
					my.stop = G.time
					if both or not G.state("M5_4") then -- nobody left who could come: she does not stop
						G.run({ { "talk", "radio", { "M5_ELENA_24", "M5_ELENA_25" } } })
						my.done = true
					else
						G.run({ { "talk", "radio", { "M5_ELENA_24" } }, { "flag", "silent" }, { "order", "M5_4", "walk", "M5_4_1", 5 } })
						my.walks = true
					end
				end
				if my.walks and not my.done then
					local gap = far(G, "M5_4")
					if not gap or loud or my.left or G.time - my.stop > 25 then
						my.done = true
						still(false)
						G.run({ { "flag", "silent", false }, { "wait", 1 }, function()
							if not hunted(G, "M5_2", "M5_3", "M5_4") then
								G.run({ { "talk", "radio", { "M5_ELENA_25" } } })
							end
						end })
					else
						still(G.speed < 1.5) -- who stands still is not seen, who moves is
					end
				end
			end,
		},
		-- 5.4 -----------------------------------------------------------------------------------
		press = {
			enter = { { "flag", "silent", false }, function()
				still(false)
			end, goal(3), { "music", "PULSE" }, { "spawn", "M5_5" }, { "order", "M5_5", "guard", "M5_5" }, function(G)
				if G.flags.press then
					G.my.on = G.time
				else
					G.run({ heard("oneman", { { "talk", "radio", { "M5_ELENA_26", 0.8, "M5_ELENA_27" } } }) })
				end
			end },
			on = {
				["use:press"] = { { "flag", "door_store" }, { "flag", "silent" }, function(G)
					G.my.on = G.time
				end, { "wait", 2.2 }, { "talk", "M5_5", { "M5_5_01" }, state = "calm" }, { "order", "M5_5", "walk", "Press", 4.5 } },
				["reached:M5_5:Press"] = { { "talk", "M5_5", { "M5_5_02" }, state = "calm" }, { "wait", 8 }, function(G)
					G.my.back = true
				end, { "order", "M5_5", "guard", "M5_5" } },
				["enter:STORE"] = { { "go", "safe" } },
			},
			tick = function(G)
				local my = G.my
				if not my.on and G.time > 10 then
					hint("press1")(G)
				end
				if not my.on or my.said then
					return
				end
				local gap = far(G, "M5_5")
				local near = gap and gap < 20 and not my.back
				if near or hunted(G, "M5_5") or G.time - my.on < 5 then
					my.alone = nil
				else
					my.alone = my.alone or G.time -- he is down or far away, and she still says nothing
					if G.time - my.alone > 4 and not told.grief then
						my.said, told.grief = true, true
						G.run({ { "flag", "silent", false }, { "talk", "radio", { "M5_ELENA_08", "M5_YOU_17", "M5_ELENA_28" } } })
					end
				end
			end,
		},
		-- 5.5 -----------------------------------------------------------------------------------
		safe = {
			enter = { { "flag", "door_store" }, { "checkpoint", "SAFE" }, goal(3), function(G)
				local list = { { "wait", 1 }, { "flag", "silent", false } }
				if first("grief") then -- he was quick: she says it here
					table.insert(list, { "talk", "radio", { "M5_ELENA_08", "M5_YOU_17", "M5_ELENA_28" } })
				end
				table.insert(list, heard("nocamera", { { "talk", "radio", { "M5_ELENA_29", 1.4 } } }))
				table.insert(list, function()
					G.my.ready = true
				end)
				G.run(list)
			end },
			on = {
				["use:safenote"] = { function(G)
					G.my.note = true
				end, { "wait", 0.6 }, { "talk", "radio", { "M5_YOU_07", 2, "M5_ELENA_13" } } },
				["use:dial"] = { again = true, hint("safe1"), function(G)
					local n = (G.flags.dialed or 0) + 1
					if n == 1 and not G.my.note then -- the strip of tape sticks right over it: he reads it first
						G.my.note = true
						G.play({ { "talk", "radio", { "M5_YOU_07", 2, "M5_ELENA_13" } } })
					end
					G.run({ { "dial", ({ "nine", "seventeen", "thirty" })[n], 1, wait = true } })
				end },
				["dial:nine"] = { { "flag", "dialed", 1 }, { "sound", "safe_bolt", "SafeKneel" }, { "talk", "radio", { "M5_YOU_08", "M5_ELENA_14" } }, { "caption", "steth" } },
				["dial:seventeen"] = { { "flag", "dialed", 2 }, { "sound", "safe_bolt", "SafeKneel" }, { "talk", "radio", { "M5_YOU_18", "M5_ELENA_30", 1.2, "M5_YOU_19" } }, { "flag", "silent" }, { "wait", 6 }, function(G)
					if not G.my.thirty then
						hint("safe2")(G)
					end
				end, { "wait", 2 }, function(G)
					if not G.my.thirty then
						G.my.thirty = true
						G.run({ { "talk", "YOU", { "M5_YOU_09" } } })
					end
				end },
				["dial:thirty"] = { { "flag", "dialed", 3 }, function(G)
					if not G.my.thirty then
						G.my.thirty = true
						G.play({ { "talk", "YOU", { "M5_YOU_09" } } })
					end
				end, { "wait", 1.6 }, { "sound", "safe_bolt", "SafeKneel" }, { "flag", "safe" }, { "flag", "silent", false } },
				["use:gun"] = { { "give", "Desert Eagle", mag = 9, reserve = 27 }, { "flag", "eagle" }, { "caption", "eagle" } },
				["use:book"] = { { "secret", "book" } },
				["away:book"] = { { "talk", "radio", { "M5_YOU_24", "M5_ELENA_36", "M5_YOU_25", 1.8, "M5_ELENA_15" } }, { "flag", "bookread" }, { "mark", "SafeKneel", 3 } },
				["use:envelope"] = { { "caption", "thumb" }, { "wait", 1.4 }, { "talk", "radio", { "M5_YOU_26", "M5_ELENA_37", "M5_YOU_27", 1 } }, { "flag", "closeon" } },
				["closed"] = { { "flag", "closeon", false }, { "go", "count" } },
			},
		},
		-- 5.6 -----------------------------------------------------------------------------------
		count = {
			enter = { { "checkpoint", "SAFE", now = true, least = EAGLE }, { "music", "SILENCE" }, goal(false), { "wait", 1.5 }, function(G)
				if G.flags.counted then
					return
				end
				G.run({ { "flag", "rings" }, { "mark", "PhoneStand", 5 } })
				for i = 1, 6 do -- he lets it ring six times, then he sends somebody
					if G.my.up then
						return
					end
					G.run({ { "sound", "phone_ring", "PhoneStand" } })
					if not G.wait(4) then
						return
					end
				end
				if not G.my.up then
					G.event("wrong")
				end
			end },
			on = {
				["use:phone"] = { function(G)
					G.my.up = true
				end, { "flag", "rings", false }, { "sound", "phone_pick", "PhoneStand" }, { "wait", 1.2 }, { "caption", "tik" }, { "sound", "ring_tap", "PhoneStand" }, { "wait", 0.6 }, { "caption", "tik" }, { "sound", "ring_tap", "PhoneStand" }, { "wait", 0.6 }, { "caption", "tik" }, { "sound", "ring_tap", "PhoneStand" }, { "wait", 0.8 },
					{ "choice", "count", wait = true }, function(G)
						local n = G.chose.count or 1
						local good = data.answers.count[n][2] == "M5_VARGO_01"
						local words = data.answers.count[n]
						G.play({ { "talk", "phone", { words[1], words[2] } }, { "wait", good and 1.4 or 0.3 }, { "sound", "phone_dead", "PhoneStand" } })
						G.play({ { "talk", "radio", { "M5_ELENA_09", "M5_YOU_06", 2 } }, { "flag", "counted" }, goal(4), { "mark", "BAG1", 5 } })
						if not good then -- the two have spoken: now they come
							G.event("wrong")
						end
					end },
				["wrong"] = { function(G)
					G.my.wrongAt = G.time
				end, { "flag", "rings", false }, { "flag", "wrongCount" }, { "flag", "counted" }, goal(4), { "wait", 2 }, { "music", "PULSE fast" }, { "alarm", "on", "house" }, { "flag", "door_press" }, { "flag", "door_corr" }, { "wait", 1 }, { "reinforce", "extra", { "M5_4_1", "M5_4_2" } } },
				["use:bag1"] = { { "flag", "carry", 1 }, { "caption", "bag" }, { "sound", "cloth_grab" } },
				["use:gun"] = { { "give", "Desert Eagle", mag = 9, reserve = 27 }, { "flag", "eagle" }, { "caption", "eagle" } }, -- he had left it lying
			},
			tick = function(G)
				if G.my.on or not (G.flags.carry or G.flags.bagfloor) or not G.inside.PRESSROOM then
					return
				end
				if G.flags.wrongCount and (G.time - (G.my.wrongAt or G.time) < 5 and not G.flags.extra or G.alive("extra") > 0) then
					return
				end
				if G.flags.bagfloor then -- it has fallen in the fight: he takes it first
					return
				end
				G.my.on = true
				G.run({ { "go", "bigman" } })
			end,
		},
		-- 5.7 -----------------------------------------------------------------------------------
		bigman = {
			enter = { { "alarm", "off", "house" }, { "clear", "house" }, { "clear", "press" }, { "clear", "extra" }, { "clear", "COUNTER_M" }, { "clear", "COUNTER_F" }, function(G)
				if not G.again then
					G.play({ { "objective", false }, { "music", "SILENCE" }, { "scene", "m5_switch", wait = true } })
				end
			end, { "power", "house", "off" }, { "flag", "press", false }, { "vehicle", "Van", "vanGate", { sound = false } }, { "spawn", "ROSA" }, { "order", "ROSA", "place", "PipeFoot", "stand" }, function(G)
				if not G.flags.swing then
					G.play({ { "flag", "swing", world().now() } })
				end
			end, { "checkpoint", "LAMP", now = true, least = EAGLE }, goal(4), { "music", "SILENCE" }, { "spawn", "BIGMAN" }, function(G)
				bigStart(G)
				if G.again then
					G.my.voice = nil
					return
				end
				local my = G.my
				my.listen = Hub and Hub.now() + 30
				G.play({ { "place", "BigYou", cut = true }, { "wait", 0.6 }, { "look", "BIGMAN", "you" }, { "flag", "tapon" }, hint("bigman1") })
				G.run({ { "talk", "radio", { "M5_ELENA_10" } }, { "wait", 3 }, function()
					if not my.tapped then -- she goes on, and he comes to the voice
						my.listen, my.voice = nil, true
						G.play({ { "talk", "radio", { "M5_ELENA_31" } }, { "flag", "tapon", false }, stayOut })
						my.voice = nil
					end
				end })
			end },
			on = {
				["tap"] = { function(G)
					local my = G.my
					my.tapped, my.voice, my.sent, my.goal, my.knew, my.round = true, nil, nil, nil, nil, nil
					G.run({ { "flag", "tapon", false }, { "sound", "radio_tap" }, { "talk", "radio", {} } }) -- she is silent at once (his screen cuts her off)
					-- he has lost you: four studs away he stops and listens past you. The first hit is yours
					my.listen, my.shotAt = Hub.now() + 4.4, (you()):GetAttribute("ShotAt") or 0
					Hub.order("BIGMAN", "calm")
					Hub.order("BIGMAN", "walk", Hub.mark("Big4"), 4.6)
					Hub.order("BIGMAN", "look", false)
				end, { "wait", 1.2 }, stayOut },
				["throw"] = { again = true, throw },
				["down:BIGMAN"] = { { "flag", "tapon", false }, function(G)
					G.my.over = true
					G.play({ { "flag", "swingstop", world().now() }, { "wait", 3.6 }, { "talk", "radio", { "M5_YOU_22", "M5_ELENA_32" } }, { "go", "bags" } })
				end },
			},
			tick = bigThink,
		},
		-- 5.8 -----------------------------------------------------------------------------------
		bags = bagBeat(1, {
			enter = { { "checkpoint", "BAG1", now = true, least = EAGLE }, goal(4), { "count", "bags", 0, 3, "BAGS" }, hint("bags1"), { "flag", "door_press" }, { "spawn", "ROSA" }, { "order", "ROSA", "place", "PipeFoot", "stand" }, { "reinforce", "w1", { "M5_4_2", "M5_4_1" }, order = "stop" }, { "order", "w1", "area", "CORRIDOR" }, function(G)
				if G.alive("w1") > 0 and not G.again then
					G.run({ { "talk", "M5_6", { "M5_6_01", "M5_7_01" } } })
					G.wait(8)
				elseif G.again then
					G.wait(4)
				end
				G.play({ { "music", "PULSE fast" }, { "alarm", "on", "w1" }, { "order", "w1", "area", false }, { "order", "w1", "attack" }, { "order", "yard", "attack" } })
				local more = 0 -- whoever he let live comes with the first wave, never more than six at once
				for _, who in ipairs({ "M5_2", "M5_5", "M5_4", "M5_3" }) do
					if not G.fell[who] and G.alive("w1") + G.alive("yard") + more < 6 then
						more += 1
						G.play({ { "wait", 6 }, { "spawn", who }, { "order", who, "attack" } })
					end
				end
			end },
			on = {
				["enter:STAIRS"] = { { "wait", 0.3 }, once("throwit", { { "talk", "ROSA", { "M5_ROSA_04" } } }) },
				["in:1"] = { { "wait", 1.4 }, once("everybody", { { "talk", "radio", { "M5_ELENA_33", 1, "M5_ELENA_34" } } }), { "go", "bag2" } },
			},
		}),
		bag2 = bagBeat(2, {
			enter = { { "checkpoint", "BAG2", now = true, least = EAGLE }, goal(4), { "music", "PULSE fast" }, { "count", "bags", 1, 3, "BAGS" }, { "spawn", "ROSA" }, { "order", "ROSA", "place", "PipeFoot", "stand" }, { "mark", "BAG2", 4 } },
			on = {
				["use:bag2"] = { { "flag", "carry", 2 }, { "sound", "cloth_grab" } },
				["leave:STORE"] = { again = true, function(G)
					if (G.flags.carry == 2 or G.flags.bagfloor) and not G.flags.wave2 then -- one goes and counts, the other one shouts
						G.play({ { "flag", "wave2" }, { "reinforce", "w2", { "M5_8", "CorridorIn" } }, { "order", "M5_9", "walk", "SAFE", 6 }, { "wait", 1.2 }, { "talk", "M5_8", { "M5_8_01" } }, { "wait", 0.4 }, run("M5_9", "M5_9_01"), { "wait", 1.5 }, { "order", "M5_9", "attack" } })
					end
				end },
				["in:2"] = { { "wait", 0.4 }, once("third", { { "talk", "ROSA", { "M5_ROSA_05", "M5_ELENA_11" } } }), { "go", "bag3" } },
			},
		}),
		bag3 = bagBeat(3, {
			enter = { { "checkpoint", "BAG3", now = true, least = EAGLE }, goal(4), { "music", "PULSE fast" }, { "count", "bags", 2, 3, "BAGS" }, { "spawn", "ROSA" }, { "order", "ROSA", "place", "PipeFoot", "stand" }, { "mark", "Load", 4 } }, -- GET IN stands on the van now, the third bag up in the store: his feet decide
			on = {
				["use:bag3"] = { { "flag", "carry", 3 }, { "sound", "cloth_grab" }, { "spawn", "M5_10", "M5_11" }, { "order", "w3", "aim", "you" }, { "order", "w3", "fire", "off" }, function(G)
					G.my.deal = "wait"
				end },
				["putdown"] = { function(G)
					if G.my.deal == "talk" then
						G.my.deal = "done"
						drop(G, feet(G))
						G.run({ { "flag", "deal", false }, { "sound", "cloth_grab" }, { "order", "M5_10", "walk", "PaperIn", 3.6 }, { "order", "M5_11", "walk", "BigWalk3", 3.6 }, { "order", "w3", "fire", "off" }, { "music", "QUIET" }, { "mark", "Load", 5 } })
					end
				end },
				["in:3"] = { { "wait", 0.4 }, { "talk", "ROSA", { "M5_ROSA_06" } }, { "go", "run" } },
			},
			tick = function(G)
				local my = G.my
				if my.deal == "done" then
					still(true) -- they said it: you ran
					return
				elseif not my.deal and G.flags.carry == 3 and G.alive("w3") > 0 then -- after a fall there is no second offer
					my.deal = "over"
					G.run({ { "order", "w3", "attack" } })
				elseif my.deal == "wait" and G.alive("w3") > 0 and G.inside.PRESSROOM and math.min(far(G, "M5_10") or 99, far(G, "M5_11") or 99) < 24 then
					my.deal, my.at, my.shot = "talk", G.time, (you()):GetAttribute("ShotAt")
					G.run({ { "talk", "M5_10", { "M5_10_01" } }, function()
						if my.deal == "talk" then -- he shot while the man still spoke: then PUT DOWN must not come any more, it would hide THROW for ever
							G.run({ { "flag", "deal" } })
						end
					end })
				elseif my.deal == "talk" or my.deal == "wait" then
					local shot = (you()):GetAttribute("ShotAt")
					my.shot = my.shot or shot
					if my.deal == "talk" and (G.time - my.at > 5 + 2.2 or shot ~= my.shot) or G.alive("w3") < 2 then
						my.deal = "over"
						G.run({ { "flag", "deal", false }, { "order", "w3", "fire", "on" }, { "order", "w3", "attack" } })
					end
				end
			end,
		}),
		-- 5.9 -----------------------------------------------------------------------------------
		run = {
			enter = { { "safe", "on" }, { "flag", "carry", false }, { "flag", "deal", false }, function(G)
				still(false)
				local n = math.clamp(G.flags.bagin or 1, 1, 3)
				G.play({ { "fact", "bags", n } })
			end, { "checkpoint", "RUN", now = true }, goal(false), { "fade", "out", 0.4, wait = true }, { "clear" }, { "alarm", "off" }, { "music", "PLACE" }, { "spawn", "ROSA" }, { "order", "ROSA", "ride", "Van", "SeatD" }, { "ride", "on", car = "Van", seat = "SeatP", limit = 105 },
				{ "power", "house", "on" }, { "flag", "press" }, { "fade", "in", 0.6 }, { "vehicle", "Van", "vanOut", { sound = true } }, { "wait", 4.4 }, { "talk", "radio", { "M5_ELENA_12" } }, { "wait", 1.8 }, { "talk", "ROSA", { "M5_ROSA_01" } }, { "wait", 1.6 },
				{ "shake", 0.25 }, { "sound", "visor_drop" }, { "flag", "photo" }, { "wait", 3 }, { "talk", "YOU", { "M5_YOU_23" } }, { "wait", 2.2 }, { "act", "ROSA", "take", 0.8 }, { "flag", "photo", false }, { "wait", 4 }, { "fade", "out", 1.6, wait = true }, { "wait", 3 }, { "ride", "off" }, { "finish" } },
		},
	},
}
