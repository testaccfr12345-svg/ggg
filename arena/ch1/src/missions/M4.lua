-- THE HIT, Mission 4 THE TRAP?: the beats. booth > car > taps > hold > rows > van > ride (bridge) > signal > church
-- Words: M4_Words (script). Men, uses, numbers: M4_Data. Talks and scenes: M4_Scenes. The car key: M4_Key (server half), M4_Play.client (button, lights, horn, what his hands and eyes do).
-- What he did before counts here: early (he left at once: half an hour earlier, two men are still looking for their places) · toldHer (Rosa knew, she comes 45 s sooner) · letGo (the spy left the van out: one car less)
-- Flags for the client: keyAt, honk, flash2 .. flash11, out2 .. out11 (M4_Key) · press = the third PRESS is wanted · held = he can only look, both hands are full · lead = "mark": his look is led there · tap = 1 2 3 · torch · gunLies · three = what lies in the van at the end
local data = require(script.Parent.M4_Data)
local Scenes = require(script.Parent.M4_Scenes)
local Key = require(script.Parent.M4_Key)
local SSS = game:GetService("ServerScriptService")

local SIX = { "M4_1", "M4_2", "M4_3", "M4_4", "M4_5", "M4_6" }
local LEAST = { ["USP Compact"] = { 12, 24 }, ["USP Compact SD"] = { 12, 24 }, AKM = { 30, 60 } }
local S = {} -- what has happened since this beat began. What has to survive a fall stands in the flags
local function hub()
	return require(SSS.EnemyHub)
end
local function set(name, v)
	return { "flag", name, v == nil or v }
end
local function fresh() -- first line of every beat
	table.clear(S)
end
local function hint(beat, n) -- that line, not the next one
	return { "hint", data.hints[beat][n] }
end
local function when(test, list) -- a list that runs only if this is true at that moment, and is waited for
	return function(G)
		if test(G) then
			G.play(list)
		end
	end
end
local function is(name)
	return function(G)
		return G.flags[name] == true
	end
end
local function isnt(name)
	return function(G)
		return not G.flags[name]
	end
end
local function speak(line) -- only if he still stands there
	return function(G)
		local who = data.lines[line].who
		if data.men[who] and data.men[who].kind == "Actor" or G.alive(who) > 0 then
			G.play({ Scenes.say(line) })
		end
	end
end
local function each(list, ...) -- the same order for everybody of them who still stands
	for _, who in ipairs(list) do
		hub().order(who, ...)
	end
end
local function step(G, plan) -- plan = { { second, list or function }, ... } of a beat, one after the other
	local e = plan[(S.step or 0) + 1]
	if e and G.time >= e[1] then
		S.step = (S.step or 0) + 1
		if type(e[2]) == "function" then
			e[2](G)
		else
			G.run(e[2])
		end
	end
end
local function calm(G, who)
	local s = G.state(who)
	return s == nil or s == "calm"
end

-- ===== the booth
local booth = {
	enter = {
		fresh, function(G) -- choices of other parts
			for _, name in ipairs({ "early", "toldHer", "letGo" }) do
				G.play({ set(name, G.facts[name] == true) })
			end
		end,
		set("dark_row1"), set("dark_row2"), set("dark_row3"), set("dark_row4"), -- the emergency tubes sleep
		{ "checkpoint", "BOOTH", now = true }, { "peace", "on", pace = 12 }, { "objective", 1 }, { "music", "PULSE" }, { "rain", 0.8 },
		{ "spawn", "ROSA" }, { "vehicle", "RosaVanOut", "van_stand", put = true }, { "place", "DropStart", cut = true }, { "order", "ROSA", "ride", "RosaVanOut", { seat = "SeatRosa", pose = "drive" } },
		function(G)
			G.play(Scenes.list("m4_drop", { done = false, to = 4 }))
			G.play({ { "vehicle", "RosaVanOut", "van_away" }, { "wait", 2 } })
			S.gone = true
			G.event("text")
		end,
		{ "wait", 6 }, { "clear", "ROSA" }, { "vehicle", "RosaVanOut", false },
	},
	on = {
		["text"] = { { "text", "M4_U01" } }, -- once, also when he runs into the booth before she is round the corner
		["enter:BOOTH"] = { function(G)
			G.event("text")
		end, set("torch"), { "wait", 3.2 }, { "caption", "nosignal" } },
		["use:key2"] = { { "caption", "key2" }, function()
			S.key = true
		end, { "wait", 2 }, hint("booth", 2) },
		["nokey"] = { again = true, { "hint" }, { "mark", "KeyBoard", 5 } },
		["after:12"] = { when(isnt("key2"), { hint("booth", 1) }) },
		["after:35"] = { when(isnt("key2"), { { "mark", "KeyBoard", 8 } }) },
		["after:75"] = { when(isnt("key2"), { { "mark", "KeyBoard", 12 } }) },
		["enter:DECK"] = { { "go", "car" } },
	},
}
local other = { function(G) -- the three other keys: each is one more car that answers
	if not S.other then
		S.other = true
		G.play({ { "caption", "keys" } })
	end
end }

-- ===== her car
local car = {
	enter = {
		fresh, { "checkpoint", "BOOTH", now = true }, set("torch", false), { "peace", "off" }, { "objective", 1 }, { "music", "PULSE" }, { "clear", "ROSA" }, { "vehicle", "RosaVanOut", false }, hint("car", 1),
		function(G)
			if not G.flags.early then
				G.play({ set("car_light"), set("car_open") })
				return
			end
			G.play({ set("waiting"), { "spawn", "M4_1", "M4_2" } })
			hub().order("M4_1", "place", "Push3")
			hub().order("M4_2", "place", "Push2")
			G.run({ { "order", "M4_1", "walk", "TalkA", 4.5 }, { "order", "M4_2", "walk", "TalkB", 4.5 } })
		end,
	},
	tick = function(G)
		if not G.flags.early or G.flags.car_light then
			return
		end
		if not S.five and G.flags.waiting and (S.down or G.near("CapUse", 9)) then -- the dark corner
			S.five = true
			G.run({ { "objective", 5 }, { "mark", "Corner6", 6 }, hint("car", 3) })
		end
		if G.alive("M4_1") + G.alive("M4_2") == 0 then
			G.run({ { "wait", 1 }, set("waiting", false), set("car_light"), set("car_open"), { "objective", 1 } })
			S.done = true
			G.flags.car_light = true -- at once, else the next tick does it again
		elseif not S.talk and G.time > 4 and (G.near("TalkA", 40) or G.time > 60) and calm(G, "M4_1") and calm(G, "M4_2") then
			S.talk = true
			G.run({ { "look", "M4_1", "M4_2" }, function()
				G.play(Scenes.list("m4_places", { state = "calm", done = false, to = 4, acts = { [2] = { { "act", "M4_2", "point", 1.4 } }, [3] = { { "order", "M4_1", "walk", "Row3B", 3 } } } }))
				G.play(Scenes.list("m4_places", { state = "calm", done = "places", from = 5, acts = { [5] = { { "order", "M4_1", "walk", "TalkA", 3 } }, [8] = { { "order", "M4_2", "walk", "TalkB", 3 } }, [12] = { { "order", "M4_2", "guard", "Pillar12" } } } }))
			end })
		end
	end,
	on = {
		["done:places"] = { function()
			S.down = true
		end, when(function(G)
			return calm(G, "M4_1")
		end, { { "look", "M4_1", false }, { "order", "M4_1", "guard", "Pillar9" } }) },
		["use:wait"] = { again = true, function(G)
			if not calm(G, "M4_1") or not calm(G, "M4_2") or S.done then
				return
			end
			S.done = true
			G.play({ { "safe", "on" }, { "fade", "out", 0.5, wait = true } })
			for who, mark in pairs({ M4_1 = "Pillar9", M4_2 = "Pillar12" }) do
				hub().order(who, "place", mark)
			end
			G.play({ { "caption", "wait" }, { "wait", 1.5 }, set("waiting", false), set("car_light"), set("car_open"), { "objective", 1 }, { "fade", "in", 0.8, wait = true }, { "safe", "off" } })
		end },
		["use:cap"] = { set("cap"), set("waiting", false), { "go", "taps" } },
		["after:12"] = { when(isnt("pressed2"), { { "hint" } }) },
		["after:45"] = { when(is("waiting"), { { "mark", "Corner6", 6 } }) },
		["after:70"] = { when(is("car_open"), { { "mark", "CapUse", 6 } }) },
	},
}

-- ===== the trap shuts. Nobody says a word: first the sound goes, then the light, then the hat
local function tap(n)
	return { { "sound", "ring_tap", "BlackCarRear" }, set("tap", n), { "caption", "tik" } }
end
local function join(...)
	local out = {}
	for _, list in ipairs({ ... }) do
		table.move(list, 1, #list, #out + 1, out)
	end
	return out
end
local function unseen(on) -- they stand there like posts until the last flash
	local player = game:GetService("Players"):GetPlayers()[1]
	if player then
		player:SetAttribute("Unseen", on or nil)
	end
end
local function flashes(G) -- the third PRESS. Marks A1 .. F4 (M4_Data): where each of the six stands in the four flashes, always nearer
	unseen(true)
	G.play({ set("press", false), { "spawn", table.unpack(SIX) } })
	each(SIX, "fire", false)
	Key.honk(G, 2)
	local b = data.blink
	for i = 1, b.n do
		for n, who in ipairs(SIX) do
			hub().order(who, "place", string.char(64 + n) .. i)
			hub().order(who, i == b.n and "aim" or "look", "you")
		end
		if i == b.n then
			G.play({ { "clear", "SPY" } })
		end
		G.wait(b.on + b.off)
	end
	unseen(false)
	G.play({ { "go", "hold" } })
end
local taps = {
	enter = join({
		fresh, { "checkpoint", "CAP", now = true }, { "safe", "on" }, set("held"), set("tap", false), { "music", "PULSE" }, { "peace", "on", pace = 0.01 }, { "caption", "cap" },
		{ "spawn", "VARGO", "BODYGUARD" }, { "order", "BODYGUARD", "ride", "HatCar", { seat = "SeatFL" } }, { "order", "VARGO", "ride", "HatCar", { seat = "SeatRR" } }, { "clear", "SPY" },
		{ "wait", 1.4 }, { "music", "SILENCE" }, set("fan_off"), { "wait", 2.6 },
		{ "sound", "switch_big", "FuseBox" }, { "power", "main", "off" }, { "spawn", "SPY" }, { "wait", 0.35 }, set("grille"), { "wait", 0.85 },
		set("lead", "BlackCarRear"), { "wait", 2.2 },
	}, tap(1), { { "wait", 0.9 } }, tap(2), { { "wait", 0.9 } }, tap(3), {
		{ "wait", 1.6 }, { "sound", "car_doors", "BlackCarRear" }, { "order", "VARGO", "place", "Hat3" }, set("lead", "Hat3"), { "wait", 0.9 }, set("stair_door"), { "sound", "door_open", "StairDoor" },
		{ "order", "VARGO", "walk", "Hat4", 4.5 }, { "wait", 1.4 }, { "order", "VARGO", "walk", "Hat5", 4.5 }, set("lead", "Hat4"), { "wait", 3.4 }, { "clear", "VARGO" },
		set("stair_gate"), set("stair_door", false), { "sound", "door_shut", "StairDoor" }, { "wait", 0.5 }, { "sound", "lock_turn", "StairFoot" }, set("lead", "FlashLook"), { "wait", 0.5 },
		function()
			S.ready = true
		end, set("press"), { "wait", 4 }, { "hint" }, { "wait", 8 }, function(G) -- he does nothing: the men begin without it
			if S.ready then
				S.ready = nil
				G.play({ set("press", false), { "clear", "SPY" }, { "go", "hold" } })
			end
		end,
	}),
	on = {
		["press3"] = { function(G)
			if S.ready then
				S.ready = nil
				flashes(G)
			end
		end },
	},
}

-- ===== hold out
local function leave(G) -- whoever still stands of the six runs back to the stair. Somebody opens for them and locks again
	if S.over then
		return
	end
	S.over = true
	G.run({ function()
		if G.alive("six") > 0 then
			G.play({ set("stair_gate", false), { "sound", "door_open", "StairFoot" } })
			each(SIX, "fire", false)
			each(SIX, "leave", "Hat4", 13)
			local limit = G.time + 7
			while G.alive("six") > 0 and G.time < limit and G.wait(0.2) do end
			G.play({ { "clear", "six" }, set("stair_gate"), { "sound", "door_shut", "StairFoot" } })
		end
	end, { "wait", 3 }, { "go", "rows" } })
end
local hold = {
	enter = {
		function(G)
			fresh()
			unseen(false)
			Key.fresh(G)
		end,
		set("held", false), set("lead", false), set("press", false), set("tap", false), set("capGone"), set("fan_off"), set("dark_main"), set("grille"), set("stair_gate"), { "clear", "SPY", }, { "clear", "VARGO" }, { "peace", "off" },
		{ "spawn", table.unpack(SIX) }, { "checkpoint", "HOLD", now = true, least = LEAST }, { "safe", "on" },
		function()
			each(SIX, "attack")
			each(SIX, "fire", false)
			hub().order("M4_2", "hold", "Pillar12", 12)
			S.hand = true
		end,
		{ "power", "row4", "on" }, { "wait", 0.35 }, { "power", "row3", "on" }, { "music", "PULSE fast" }, set("fan_off", false), { "wait", 0.3 }, { "power", "row2", "on" }, { "wait", 0.3 }, { "power", "row1", "on" }, { "safe", "off" }, { "wait", 0.6 },
		{ "objective", 2 }, function()
			each(SIX, "fire", true)
		end, { "wait", 0.8 }, speak("M4_3_11"), { "wait", 3.2 }, { "hint" },
	},
	tick = function(G)
		if G.time > 4 and G.alive("six") == 0 or G.time > data.hold then
			leave(G)
		end
		if not S.shout and G.time > 14 and G.shotAt ~= S.shot then
			S.shot, S.quiet = G.shotAt, G.time
		elseif not S.shout and G.time > 14 and G.time > (S.quiet or 0) + 6 then -- nobody has come forward for a while: one of them thinks of the man on the stairs
			S.shout = true
			G.run({ speak("M4_5_11"), function()
				hub().order("M4_5", "attack")
			end })
		end
		if not S.behind and G.time > 40 then
			S.behind = true
			hub().order("M4_6", "run", "EndWall1")
		end
	end,
	on = {
		["reached:M4_6:EndWall1"] = { function()
			hub().order("M4_6", "run", "EndWall2")
		end },
		["reached:M4_6:EndWall2"] = { function()
			hub().order("M4_6", "attack")
		end },
		["horn"] = { again = true, function(G)
			hub().order("M4_4", "down", 2)
			if not S.horn then
				S.horn = true
				G.play({ { "wait", 0.4 }, speak("M4_4_11"), G.alive("M4_1") > 0 and speak("M4_1_01") or speak("M4_3_01") })
			end
		end },
		["dead:six"] = { function(G)
			leave(G)
		end },
	},
}

-- ===== the light goes row by row
local WAVE = { "M4_7", "M4_8", "M4_9", "M4_10", "M4_11" }
local function dark(n, first, second) -- a row goes out, the two of the lanes come as far as the dark goes
	return function(G)
		G.run({ { "sound", "switch_big", "FuseBox" }, { "power", "row" .. n, "off" }, function()
			hub().order("M4_8", "hold", first, 10)
			hub().order("M4_10", "hold", second, 10)
		end })
	end
end
local rows = {
	enter = {
		function(G)
			fresh()
			Key.fresh(G) -- also after a fall
			S.t = data.rows[G.flags.toldHer and "told" or "calm"]
		end,
		{ "power", "row1", "on" }, { "power", "row2", "on" }, { "power", "row3", "on" }, { "power", "row4", "on" }, set("stair_gate"),
		{ "checkpoint", "ROWS", now = true, least = LEAST }, { "safe", "off" }, { "objective", 2 }, { "music", "PULSE fast" },
		set("stair_gate", false), set("stair_door"), { "sound", "door_open", "StairDoor" }, { "spawn", "M4_7", "M4_8", "M4_10" },
		function()
			hub().order("M4_7", "hold", "FuseBox", 2)
			hub().order("M4_8", "attack")
			hub().order("M4_10", "attack")
			hub().order("M4_8", "hold", "Row1A", 10)
			hub().order("M4_10", "hold", "Row1B", 10)
		end,
	},
	tick = function(G)
		local t = S.t
		if not t then
			return
		end
		if not S.plan then
			S.plan = {
				{ t[1], function(g) g.run({ speak("M4_7_11") }) dark(1, "Row1A", "Push3")(g) end },
				{ t[2], function(g) g.run({ speak("M4_7_12") }) dark(2, "Row2A", "Row2B")(g) end },
				{ t[3], { { "spawn", "M4_11" }, { "order", "M4_11", "attack" }, { "wait", 0.6 }, speak("M4_11_01"), { "wait", 3 }, hint("rows", 2) } },
				{ t[4], function(g) g.run({ speak("M4_7_13") }) dark(3, "Row3A", "Row3B")(g) end },
				{ t[5], function(g)
					g.run({ speak("M4_7_14") })
					dark(4)(g) -- no border any more
					g.run({ { "wait", 1 }, hint("rows", 1), { "order", "M4_7", "hold", false }, { "order", "M4_7", "attack" } })
				end },
				{ t[6], { { "sound", "car_horn", "RampTop" }, { "wait", 0.45 }, { "sound", "car_horn", "RampTop" }, { "objective", 3 }, { "wait", 0.7 }, speak("M4_8_11"), { "spawn", "M4_9" }, function()
					each(WAVE, "fire", false) -- they take the van for one of theirs
					hub().order("M4_9", "walk", "Push1", 6)
				end, speak("M4_9_11"), { "wait", 0.6 }, function()
					each(WAVE, "fire", true)
					hub().order("M4_9", "attack")
				end } },
				{ t[7], { { "go", "van" } } },
			}
		end
		if (S.step or 0) >= 3 and (S.step or 0) < 6 and G.alive("M4_8") + G.alive("M4_10") + G.alive("M4_11") == 0 then -- nobody left to be afraid of: it goes on faster
			S.skip = (S.skip or 0) + 0.3
		end
		local e = S.plan[(S.step or 0) + 1]
		if e and G.time + (S.skip or 0) >= e[1] then
			S.step = (S.step or 0) + 1
			if type(e[2]) == "function" then
				e[2](G)
			else
				G.run(e[2])
			end
		end
	end,
}

-- ===== the driver who never comes in comes in, backwards
local van = {
	enter = {
		fresh, { "safe", "on" }, function(G)
			each(WAVE, "fire", false)
			for who, mark in pairs({ M4_7 = "Pillar15", M4_8 = "LaneLeft", M4_9 = "Push1", M4_10 = "LaneRight" }) do
				if G.alive(who) > 0 then
					hub().order(who, "place", mark)
				end
			end
			G.play({ { "clear", "M4_11" }, { "spawn", "ROSA" }, set("dark_row1"), set("dark_row2"), set("dark_row3"), set("dark_row4"), set("stair_gate", false), { "music", "SILENCE" } })
			G.run({ { "vehicle", "RosaVan", "van_in" } })
			G.run({ { "wait", 2.2 }, set("barrier"), { "wait", 2.7 }, set("grille", false), set("grille_torn") })
			if G.has("Remington 870") == false then
				G.play({ set("gunLies") })
			end
		end,
		{ "order", "ROSA", "ride", "RosaVan", { seat = "SeatRosa", pose = "drive" } }, { "wait", 0.3 }, { "place", "VAN", cut = true }, { "wait", 0.9 }, { "scene", "m4_van", wait = true }, set("barrier"), set("grille", false), set("grille_torn"), { "wait", 0.3 },
		{ "checkpoint", "VAN", now = true, least = LEAST },
		{ "lamps", "RosaVan", "on" }, { "objective", 3 }, { "music", "SILENCE" }, { "order", "ROSA", "ride", "RosaVan", { seat = "SeatRosa", pose = "drive" } }, set("kick"), { "safe", "off" }, hint("van", 1), Scenes.say("M4_ROSA_01"),
		function() -- their rifles are down for three seconds
			each(WAVE, "fire", false)
			S.up = true
		end, { "wait", 1.6 }, function()
			for _, who in ipairs(WAVE) do
				hub().order(who, "fire", true)
				hub().order(who, "attack")
				hub().order(who, "hold", who == "M4_8" and "LaneLeft" or who == "M4_10" and "LaneRight" or "Row3B", 14) -- nobody follows him into the van
			end
		end, { "wait", 8 }, { "mark", "VanJump", 6 },
	},
	tick = function(G)
		if G.flags.kick and not S.low and not S.kicks and G.near("VanJump", 6) then
			S.near = (S.near or 0) + 0.1
			if S.near > 1.6 then
				S.low = true
				G.run({ Scenes.say("M4_ROSA_13") })
			end
		end
	end,
	on = {
		["use:van"] = { again = true, function(G)
			if S.inside then
				return
			end
			S.kicks = (S.kicks or 0) + 1
			G.play({ set("kicked", S.kicks), { "sound", "sheet_clang", "VanJump" }, { "shake", 0.45 } })
			if S.kicks == 1 then
				G.play({ { "door", "RosaVan", "RL", 13, 0.12 } })
				if not S.low then
					S.low = true
					G.play({ Scenes.say("M4_ROSA_13") })
				end
				return
			end
			S.inside = true
			G.play({
				{ "safe", "on" }, { "door", "RosaVan", "RL", 108, 0.25 }, { "door", "RosaVan", "RR", 108, 0.4 }, { "wait", 0.35 }, { "blink", 0.4 }, { "wait", 0.05 },
				{ "vehicle", "RosaVan", false }, { "ride", "on", car = "RosaVanOut", seat = "StandBack", stand = true, limit = 60 }, { "vehicle", "RosaVanOut", "van_out" }, { "door", "RosaVanOut", "RL", 108, 0.05 }, { "door", "RosaVanOut", "RR", 108, 0.05 }, { "lamps", "RosaVanOut", "on" },
				{ "order", "ROSA", "ride", "RosaVanOut", { seat = "SeatRosa", pose = "drive" } }, { "wait", 1.5 }, set("flash2"), { "wait", 0.5 }, set("flash2", false), { "wait", 1 }, -- far behind two headlamps go on and off again
				set("kick", false), { "go", "ride" },
			})
		end },
	},
}

-- ===== the ride: 0 to 58 s the streets, then the bridge
local function flagline(name, value)
	return { set(name, value) }
end
local function rider(G, who, mark) -- a person of the story on this map
	if #hub().men(who) == 0 then
		G.play({ { "spawn", who } })
	end
	hub().order(who, "place", mark, "sit_car")
end
local bad = { -- a burst went into the van
	["ride:hit:1"] = { { "shake", 0.6 } }, ["ride:hit:2"] = { { "shake", 0.8 }, { "wait", 0.4 }, function(G)
		if not G.flags.oneMore then -- once in the whole ride
			G.play({ set("oneMore"), Scenes.say("M4_ROSA_28") })
		end
	end },
	["ride:hit:3"] = { { "shake", 1 }, { "wait", 0.3 }, { "fail" } },
}
local function also(on, more)
	for k, v in pairs(more) do
		on[k] = on[k] or v
	end
	return on
end
local RIDE = {
	{ 2, { Scenes.say("M4_ROSA_02") } }, { 3, { Scenes.say("M4_ROSA_03") } }, { 6, { Scenes.say("M4_ROSA_14") } },
	{ 7.4, flagline("loop_Car1", "near") }, { 9, { Scenes.say("M4_ROSA_04"), hint("ride", 1) } }, { 17, { hint("ride", 2) } },
	{ 34, function(G)
		G.run({ Scenes.say("M4_ROSA_15") })
		if not G.flags.broke_Car1 then -- he was not good enough: the car has had enough of it, not he
			G.run(flagline("loop_Car1", "leave"))
		end
	end },
	{ 36, function(G)
		if not G.flags.letGo then -- the spy told them about the van
			G.run(flagline("loop_Car2", "side"))
		end
	end },
	{ 38, function(G)
		if not G.flags.letGo then
			G.run({ Scenes.say("M4_ROSA_16") })
		end
	end },
	{ 44, function(G)
		if G.flags.letGo then
			G.run({ Scenes.say("M4_ROSA_17") })
		end
	end },
	{ 56, { set("loop_road", "bridge") } }, -- the next free piece of the way: it takes 3 to 8 s
	{ 72, { { "go", "bridge" } } }, -- if the event does not come
}
local ride = {
	enter = {
		{ "fade", "out", 0.4, wait = true }, { "ride", "off" }, { "map", "Map_M4b", "VAN" }, fresh, { "checkpoint", "VAN", now = true, least = LEAST }, { "objective", false }, { "music", "SILENCE" }, { "rain", 0.8 }, { "peace", "off" }, { "safe", "on" },
		function(G)
			rider(G, "ROSA", "VanDriver")
		end,
		{ "ride", "on", seat = "Gunner", stand = true, limit = 80 }, set("loop_road", "streets"), set("loop_fire", false), set("loop", "go"), { "safe", "off" }, { "wait", 9 }, set("loop_fire"),
	},
	tick = function(G)
		step(G, RIDE)
	end,
	on = also({
		["ride:bridge"] = { { "go", "bridge" } },
	}, bad),
}
local bridge = {
	enter = {
		fresh, set("loop_road", "bridge"), set("loop", "go"), set("loop_Black", false), set("loop_shut", false), { "checkpoint", "BRIDGE", now = true, least = LEAST }, { "safe", "off" },
		function(G)
			rider(G, "ROSA", "VanDriver")
			G.play({ { "spawn", "BODYGUARD" }, { "order", "BODYGUARD", "ride", "Black", { seat = "SeatD" } } })
			for _, name in ipairs({ "Car1", "Car2" }) do -- nobody follows on to the bridge
				if G.flags["loop_" .. name] and not G.flags["broke_" .. name] then
					G.play({ set("loop_" .. name, "leave") })
				end
			end
		end,
		{ "ride", "on", seat = "Gunner", stand = true, limit = 120 }, { "wait", 0.4 }, set("loop_Black", "come"), { "wait", 2 }, Scenes.say("M4_ROSA_18"), { "wait", 1.2 }, set("strap", false),
		function()
			S.strap = "wanted"
		end, Scenes.say("M4_ROSA_19"), { "wait", 1 }, set("loop_Black", "ram"),
	},
	on = also({
		["use:strap"] = { again = true, function(G)
			if S.strap == "wanted" then
				S.strap = "held"
				G.play({ set("strap"), { "sound", "leather_creak", "Strap" } })
			end
		end },
		["ride:rammed:Black"] = { again = true, function(G)
			local held = S.strap == "held"
			S.strap = nil
			G.play({ { "shake", held and 0.7 or 1 }, set("strap", false) })
			if not held then -- he slides to the edge and has to come back
				G.play({ set("slides"), { "ride", "on", seat = "VanIn", stand = true, limit = 180 }, { "wait", 2 }, { "ride", "on", seat = "Gunner", stand = true, limit = 120 }, set("slides", false) })
			end
			G.play({ { "wait", held and 1.4 or 0.2 }, Scenes.say("M4_ROSA_20"), set("loop", "brake" .. (S.brakes or "")), { "wait", 3 } })
			G.run({ { "hint" } })
		end },
		["broke:Black"] = { function(G)
			S.won = true
			G.play({ set("loop", "slow"), { "order", "BODYGUARD", "ride", "Black", { seat = "Stand", pose = "stand" } }, { "wait", 6.5 }, { "go", "signal" } })
		end },
	}, bad),
	tick = function(G) -- not stopped in the first go: she does it again, and there is a box with rounds under the bench
		if not S.won and G.time > 22 + 13 * (S.brakes or 0) then
			S.brakes = (S.brakes or 0) + 1
			G.run({ set("loop", "brake" .. S.brakes), { "ammo", "AKM", 15 }, { "toast", "+15" }, Scenes.say("M4_ROSA_20") })
		end
	end,
}

-- ===== quiet
local function tail(G) -- the talk that depends on what he told her this evening
	local id = G.flags.toldHer and "m4_signal_told" or "m4_signal_quiet"
	local last = G.flags.toldHer and 5 or 8
	G.play(Scenes.list(id, { done = false, acts = { [last - 1] = { set("tower"), { "wait", 2.5 }, set("loop", "stop") } } }))
	G.play({ { "wait", 0.6 }, { "fade", "out", 0.5, wait = true }, { "ride", "off" }, { "go", "church" } })
end
local signal = {
	enter = {
		fresh, { "peace", "on", pace = 0.01 }, { "safe", "on" }, { "checkpoint", "BRIDGE", now = true }, set("loop", "slow"), set("loop_road", "streets"), set("loop_fire", false), set("loop_Black", "leave"), { "clear", "BODYGUARD" }, { "music", "SILENCE" }, { "rain", 0.5 },
		function(G)
			rider(G, "ROSA", "VanDriver")
		end,
		{ "ride", "on", seat = "Gunner", stand = true, limit = 100 }, { "wait", 1.2 }, Scenes.say("M4_ROSA_21"), function()
			S.pull = true
		end, { "wait", 14 }, when(isnt("loop_shut"), { { "mark", "doors", 5 } }),
	},
	on = {
		["use:doors"] = {
			set("loop_shut"), { "wait", 1 }, { "blink", 0.5 }, { "ride", "on", seat = "SitFloor", limit = 100 }, set("capfloor"), { "wait", 1.9 }, Scenes.say("M4_ROSA_22"), { "wait", 1.4 }, when(is("capfloor"), { Scenes.say("M4_ROSA_23") }), { "wait", 12 },
			when(is("capfloor"), { { "hint" }, { "mark", "capfloor", 6 } }),
		},
		["use:capfloor"] = {
			set("capfloor", false), set("capHand"), { "wait", 2.2 }, { "text", "M4_U02", "M4_U03", "M4_U04", hand = true, now = "00:02", wait = true }, { "objective", 4 }, Scenes.say("M4_YOU_01"), tail,
		},
	},
}

-- ===== UNKNOWN gets a face
local function coin(name) -- the client hears it in the scene, the lamp burns here
	return { again = true, { "power", "coin", name } }
end
local function sit(G, who, mark, pose)
	if #hub().men(who) == 0 then
		G.play({ { "spawn", who } })
	end
	hub().order(who, "place", mark, pose)
end
local church = {
	enter = {
		{ "map", "Map_Church", "CHURCH" }, fresh, set("dark_coin", false), set("coin1", false), set("coinStraight", false), set("folderTaken", false), set("sideDoor", false), set("capHand", false), { "checkpoint", "CHURCH", now = true },
		{ "peace", "on", pace = 9 }, { "safe", "on" }, { "objective", 4 }, { "music", "PLACE" }, { "rain", 0.6 }, function(G)
			sit(G, "ELENA", "Row3", "sit_stool")
		end,
	},
	tick = function(G)
		if not S.on and (G.near("Row6", 5) or G.near("Row4", 5) or G.near("Row3End", 5) or G.near("CoinBox", 5) or G.near("Altar", 24)) then
			S.on = true
			G.event("sees")
		end
	end,
	on = {
		["enter:PORCH"] = { set("sideDoor") },
		["enter:AISLE"] = { { "wait", 1 }, set("sideDoor", false) },
		["after:40"] = { { "mark", "Row6", 6 } },
		["lampOut"] = coin("off"), ["lampOn1"] = { set("coin1"), { "power", "coin", "on" } }, ["straight"] = { set("coinStraight") },
		["rosa"] = { set("sideDoor") },
		["sees"] = {
			{ "peace", "on", pace = 0.01 }, { "place", "Row6" }, { "objective", false }, { "scene", "m4_church1", wait = true }, set("phone", "old"), { "wait", 0.9 }, { "choice", "send", wait = true }, { "text", "M4_Y01", hand = true }, { "wait", 2 }, set("phone", false), { "scene", "m4_church2", wait = true },
			set("coin1"), set("coinStraight"), { "power", "coin", "off" }, function(G)
				sit(G, "ELENA", "Row3Side", "sit_stool")
			end,
			{ "place", "CoinBox", cut = true }, { "choice", "coin", wait = true }, { "sound", "coin_drop", "CoinBox" }, { "caption", "coin" }, { "wait", 0.5 }, { "sound", "switch_big", "CoinBox" }, { "power", "coin", "on" }, { "wait", 1.2 },
			{ "scene", "m4_church3", wait = true }, set("sideDoor"), function(G)
				sit(G, "ELENA", "ElenaStand", "stand")
				sit(G, "ROSA", "SideDoor", "stand")
				G.play({ { "look", "ELENA", "you" }, { "order", "ELENA", "hold", "book" } }) -- her folder is in her hand, TAKE takes something
			end,
			{ "place", "Folder", cut = true }, { "choice", "folder", wait = true }, set("folderTaken"), { "order", "ELENA", "hold", "none" }, { "photo", "photo4" }, set("elena"), { "fact", "elena" }, { "caption", "folder" }, { "wait", 1.2 }, set("phone", "name"), { "wait", 3.6 }, set("phone", false),
			{ "fade", "out", 0.6, wait = true }, { "go", "three" },
		},
	},
}
-- the last picture, without a word
local three = {
	enter = {
		{ "map", "Map_M4b", "VAN" }, fresh, { "checkpoint", "CHURCH", now = true }, { "safe", "on" }, { "peace", "on", pace = 0.01 }, { "objective", false }, { "music", "SILENCE" }, { "rain", 0.5 },
		set("loop_road", "streets"), set("loop_fire", false), set("loop_shut"), set("loop_Car1", false), set("loop_Car2", false), set("loop_Black", false), set("tower", false), set("capfloor", false), set("loop", "cruise"), set("three", 1),
		function(G)
			rider(G, "ROSA", "VanDriver")
			rider(G, "ELENA", "SeatMiddle")
			G.play({ { "look", "ROSA", "CamCab" }, { "look", "ELENA", "CamCab" } })
		end,
		{ "ride", "on", seat = "SeatPassenger", limit = 110 }, { "wait", 2.4 }, { "choice", "open", wait = true }, set("three", 2), { "wait", 2.6 }, set("three", 3), { "wait", 2.6 }, set("three", 4), { "wait", 2.6 }, { "fade", "out", 1.6, wait = true },
		function(G)
			if not G.has("Remington 870") then -- he left it lying: Rosa has it in the van
				G.play({ { "give", "Remington 870" } })
			end
		end, { "finish" },
	},
}

local function shotgun(G)
	G.play({ { "give", "Remington 870" }, set("shotgun"), set("gunLies", false), { "caption", "shotgun" } })
end
local HAVE = { { "Knife", -1, -1 }, { "USP Compact", 12, 36 }, { "AKM", 30, 90 }, { "Mini Uzi", 32, 96 } }
return {
	id = "M4", version = 1, map = "Map_M4", place = "DropStart", start = "booth", data = data,
	people = join(SIX, WAVE), papers = { "ticket" }, keep = { "shotgun", "elena" },
	on = {
		["use:key5"] = other, ["use:key8"] = other, ["use:key11"] = other,
		["use:ticket"] = { once = true, { "secret", "ticket" } },
		["use:shotgun"] = { shotgun }, ["use:shotgun2"] = { shotgun },
		["carkey:2"] = Key.press(2), ["carkey:5"] = Key.press(5), ["carkey:8"] = Key.press(8), ["carkey:11"] = Key.press(11),
	},
	points = { -- workspace attribute Start = "M4:HOLD": right there (tests)
		CAP = { have = HAVE, beat = "car", flags = { key2 = true, small_gate = true, car_light = true, car_open = true, dark_row1 = true, dark_row2 = true, dark_row3 = true, dark_row4 = true } },
		HOLD = { have = HAVE, beat = "hold", flags = { key2 = true, key5 = true, key8 = true, key11 = true, cap = true } },
		ROWS = { have = HAVE, beat = "rows", flags = { key2 = true, key5 = true, cap = true, dark_main = true, grille = true, stair_gate = true } },
		VAN = { have = HAVE, beat = "van", flags = { key2 = true, cap = true, dark_main = true, grille = true } },
		BRIDGE = { have = HAVE, beat = "bridge", map = "Map_M4b" },
		CHURCH = { have = HAVE, beat = "church", map = "Map_Church" },
	},
	beats = { booth = booth, car = car, taps = taps, hold = hold, rows = rows, van = van, ride = ride, bridge = bridge, signal = signal, church = church, three = three },
}
