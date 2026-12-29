-- M2 HIS GUNS: the beats. fence > salt > lamp > hall > locker > office > cage > night > quay > van
-- Words: M2_Words (script). Men, rounds, uses: M2_Data. The film: M2_Scenes. Lamps, torches, the camera and steps on salt are the brains' and the map's.
-- Flags: fence · loud (the hall knows) · crate · quietGun · put_down · case · heldRing · cageKey · cage · charge1..3 · gate · power_all · gunsGone
local data = require(script.Parent.M2_Data)
local RS = game:GetService("ReplicatedStorage")
local SSS = game:GetService("ServerScriptService")
local Players = game:GetService("Players")

local S = {} -- what has happened since this beat began. What has to survive a fall stands in the flags
local function hub()
	return require(SSS.EnemyHub)
end
local function set(name, v)
	return { "flag", name, v == nil or v }
end
local function fresh()
	table.clear(S)
end
local function hint(beat, n)
	return { "hint", beat .. (n or 1) }
end
local function when(test, list)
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
local function say(line) -- one line of the man who says it. He is down: it is left out
	return { "talk", data.lines[line].who, { line } }
end
local function calmly(line) -- only while he has no idea
	return { "talk", data.lines[line].who, { line }, state = "calm" }
end
local function calm(G, who)
	local s = G.state(who)
	return s == "calm"
end
local function once(name, fn)
	return function(G)
		if not S[name] then
			S[name] = true
			fn(G)
		end
	end
end
local function spare(who) -- nothing can hurt him any more
	for _, m in ipairs(hub().men(who)) do
		m:SetAttribute("Spare", true)
	end
end
local function quietShot()
	local p = Players:GetPlayers()[1]
	return p ~= nil and p:GetAttribute("ShotQuiet") == true
end
local function sound(name, where)
	return { "sound", name, where }
end

-- ===== loud: the whole hall comes. A second way, never a restart
local HALL = { "M2_3", "M2_4", "M2_5", "M2_6" }
local function comeAll(G)
	if G.flags.loud then
		return
	end
	G.play({ set("loud"), { "alarm", "on", "hall" } })
	for _, who in ipairs(HALL) do
		if G.alive(who) > 0 then
			hub().order(who, "attack")
		end
	end
	G.run({ { "wait", 7 }, set("smalldoor"), { "spawn", "M2_7", "M2_8" }, function(G)
		for who, mark in pairs({ M2_7 = "LoudIn1", M2_8 = "LoudIn2" }) do
			if G.alive(who) > 0 then
				hub().order(who, "place", mark == "LoudIn1" and "Loud1" or "Loud2")
				hub().order(who, "attack")
			end
		end
	end })
end
local INSIDE = { hall = true, locker = true }
local function alarmed(G)
	if INSIDE[G.beat] then
		comeAll(G)
	end
end

-- ===== 2.1 the fence
local fence = {
	enter = {
		fresh, { "checkpoint", "FENCE", now = true }, { "objective", 1 }, { "music", "PLACE" }, { "rain", 0 },
		function(G)
			if G.flags.fence or G.again then
				G.play({ { "peace", "off" } })
				return
			end
			-- he stands beside the van from the start, she talks through the window (user, 2026-12-29: "whats even happening it put me up and its asking me to go out of car")
			G.play({ { "spawn", "ROSA" }, { "peace", "off" }, { "place", "VanOut", cut = true }, { "caption", "card" }, { "wait", 1.6 },
				say("M2_ROSA_01"), { "wait", 0.8 }, say("M2_ROSA_02"), { "wait", 0.4 }, say("M2_YOU_01"), say("M2_ROSA_03"), function()
					S.talked = true
				end, { "wait", 0.6 }, say("M2_ROSA_04"), { "wait", 1 }, { "text", "M2_U01", "M2_U02" } })
		end,
	},
	on = {
		["use:sticker"] = { again = true, { "caption", "sticker" } },
		["after:15"] = { when(isnt("fence"), { hint("fence") }) },
		["use:fence"] = { set("fence"), sound("prop_wire", "FENCE"), { "wait", 1.5 }, { "vehicle", "Van", "vanleave" }, { "clear", "ROSA" } },
		["enter:SALTYARD"] = { { "go", "salt" } },
	},
}

-- ===== 2.2 the salt
local function goyo(G) -- the ear learns the yard: he hums, he works; he stops, he listens
	G.run({ calmly("M2_GOYO_01"), { "wait", 1.5 }, calmly("M2_1_01"), calmly("M2_GOYO_02"), { "wait", 3 }, calmly("M2_GOYO_01"), { "wait", 2.5 }, function(G)
		if calm(G, "GOYO") and calm(G, "M2_1") then
			if G.facts.memoRan then
				G.play({ say("M2_1_03"), say("M2_GOYO_04") })
			else
				G.play({ say("M2_1_02"), say("M2_GOYO_03") })
			end
		end
	end })
end
local salt = {
	enter = {
		fresh, { "peace", "off" }, { "objective", 1 }, { "music", "PLACE" }, { "clear", "ROSA" }, { "spawn", "GOYO", "M2_1", "M2_2" }, goyo,
	},
	tick = function(G)
		if not S.salt and G.speed > 2 and not G.crouch and G.pos.Z < 103 and math.abs(G.pos.X + 4.5) > 6 then
			S.salt = true
			G.run({ { "caption", "salt" }, hint("salt", 1) })
		end
	end,
	on = {
		["after:25"] = { hint("salt", 2) },
		["enter:RAMP"] = { { "go", "lamp" } },
		["enter:HALL"] = { { "go", "hall" } },
	},
}

-- ===== 2.3 the lamp of the door
local lamp = {
	enter = {
		fresh, { "checkpoint", "RAMP" }, { "objective", 1 }, { "music", "QUIET" }, { "spawn", "M2_2" }, { "wait", 1.4 }, sound("lamp_flicker", "RampSwitch"), calmly("M2_2_01"),
	},
	tick = function(G)
		if not S.marco and G.near("RampSwitch", 9) then
			S.marco = true
			G.run({ say("M2_MARCO_01") })
		end
	end,
	on = {
		["after:12"] = { when(isnt("dark_ramp"), { hint("lamp", 1) }) },
		["use:switch"] = { again = true, { "power", "ramp", "off" }, sound("switch_big", "RampSwitch"), { "wait", 1.5 }, calmly("M2_2_02"), once("h2", function(G)
			G.run({ hint("lamp", 2) })
		end) },
		["enter:HALL"] = { { "go", "hall" } },
	},
}

-- ===== 2.4 the hall
local function cord(n)
	return { again = true, { "power", "lane" .. n, "off" }, sound("lamp_cord", "LampWork" .. n), function(G)
		S.out = (S.out or 0) + 1
		if S.out == 2 then
			G.play({ calmly("M2_4_02") })
		end
	end }
end
local hall = {
	enter = {
		fresh, { "objective", 5 }, { "music", "PULSE" }, { "spawn", "M2_3", "M2_4", "M2_5", "M2_6", "NEPHEW" },
		{ "chatter", "M2_4", { "M2_4_01" }, every = { 30, 45 }, state = "calm" },
		{ "wait", 0.8 }, { "text", "M2_Y01", "M2_U03", hand = true, wait = true },
		calmly("M2_3_01"), calmly("M2_5_01"), { "wait", 1.4 }, calmly("M2_3_02"), { "wait", 1.2 }, calmly("M2_5_02"),
		{ "wait", 20 }, when(isnt("crate"), { hint("hall", 1) }), { "wait", 8 }, hint("hall", 2), { "wait", 12 }, hint("hall", 3),
	},
	tick = function(G)
		if G.flags.crate and S.read then
			S.read = false
			G.event("read")
		end
		if not S.nails and not G.flags.crate and (G.inside.LOCKER or G.inside.STAIRS) then
			S.nails = true
			G.run({ { "text", "M2_U10" }, { "mark", "crate", 8 } })
		end
	end,
	on = {
		["use:cord1"] = cord(1), ["use:cord2"] = cord(2), ["use:cord3"] = cord(3),
		["look:camera"] = { { "text", "M2_Y02", "M2_U04", hand = true } },
		["use:crate"] = { set("crate"), sound("crate_open", "crate"), { "caption", "crate" }, { "wait", 3.4 }, { "text", "M2_Y03", "M2_U05", hand = true }, { "wait", 3 }, function()
			S.read = true
		end },
		["read"] = { { "go", "locker" } },
		["after:100"] = { when(isnt("crate"), { { "mark", "crate", 8 } }) },
		["enter:STAIRTOP"] = { when(is("crate"), { { "go", "office" } }) },
	},
}

-- ===== 2.5 the locker
local locker = {
	enter = {
		fresh, { "checkpoint", "LOCKER" }, { "objective", 2 }, { "music", "QUIET" }, { "spawn", "M2_6", "NEPHEW" }, { "wait", 1.2 }, calmly("M2_6_01"), say("M2_NEPHEW_01"),
	},
	on = {
		["use:pistol"] = { set("quietGun"), { "give", "USP Compact SD" }, { "take", "USP Compact" }, { "caption", "pistol" }, { "wait", 1 }, { "teach", "swap" }, { "wait", 1 }, { "text", "M2_Y04", "M2_U06", hand = true, wait = true }, { "wait", 1 }, hint("locker") },
		["enter:STAIRTOP"] = { { "go", "office" } },
	},
}

-- ===== 2.6 the office
-- what Conta does between the lines: the act notes of the script
local function conta(verb, what, more)
	return { "order", "CONTA", verb, what, more }
end
local PHONE, WINDOW = Vector3.new(28.8, 21, -39.4), Vector3.new(10, 6, -20)
local function faceYou(G) -- he turns his chair to where you stand, so you see his face and not his back
	local seat = require(RS.Places).mark("CONTA")
	if seat and G.pos then
		local to = Vector3.new(G.pos.X, seat.Position.Y, G.pos.Z)
		if (to - seat.Position).Magnitude > 1 then
			G.play({ conta("place", CFrame.lookAt(seat.Position, to), "sit_chair"), conta("look", "you") })
		end
	end
end
local function ring()
	return function(G)
		G.play({ sound("phone_ring", "receiver"), { "wait", 1.2 } })
	end
end
local function talking(G) -- his hand is on the receiver: the rings go on only while it lies there
	local plan = { say("M2_YOU_05"), ring(), say("M2_CONTA_09"), ring(), say("M2_CONTA_10"), say("M2_YOU_06"), say("M2_CONTA_11"), ring(), say("M2_CONTA_12"), ring(), say("M2_CONTA_13") }
	local acts = { [3] = conta("look", PHONE), [5] = conta("look", "NEPHEW"), [7] = conta("act", "shake_head", 1.4), [9] = conta("look", PHONE), [11] = conta("stand") }
	while (S.at or 0) < #plan do
		if not S.holding then
			return
		end
		S.at = (S.at or 0) + 1
		if acts[S.at] then
			G.play({ acts[S.at] })
		end
		G.play({ plan[S.at] })
	end
	S.fifth = true
end
local function after(held) -- he let go after the fifth ring, or he held on
	return function(G)
		S.decided = true
		local tik = { sound("phone_dead", "receiver"), { "caption", "tik" }, { "wait", 1.2 } }
		faceYou(G)
		G.play({ conta("stand") })
		if held then
			G.play({ set("heldRing"), ring(), conta("look", PHONE), { "wait", 1 } })
			G.play(tik)
			G.play({ say("M2_CONTA_17"), say("M2_YOU_08"), say("M2_CONTA_16") })
		else
			G.play({ conta("act", "wipe", 1), { "wait", 0.8 }, conta("pose", "on_phone"), say("M2_CONTA_14") })
			G.play({ conta("pose", "stand"), conta("act", "put_down", 1) })
			G.play(tik)
			G.play({ say("M2_YOU_07"), say("M2_CONTA_15"), say("M2_YOU_08"), say("M2_CONTA_16") })
		end
		G.play({ { "wait", 1.4 }, conta("look", "you"), say("M2_CONTA_18"), say("M2_YOU_09"), conta("act", "point", 1.4), say("M2_CONTA_19"), { "wait", 1 }, conta("look", PHONE), conta("act", "pick_up", 1.4), set("case"), { "wait", 1 },
			conta("look", "you"), say("M2_CONTA_20"), conta("act", "hand_over", 1.6), say("M2_CONTA_21"), conta("act", "put", 1.2), say("M2_CONTA_22"), function()
				S.case = true
			end, set("paid"), { "mark", "envelope", 8 } })
	end
end
local function put(G)
	G.play({ set("put_down"), sound("phone_put", "put_down"), conta("pose", "sit_chair"), { "wait", 0.6 } })
	faceYou(G)
	G.play({ { "wait", 0.8 } })
	if G.flags.loud then
		G.play({ say("M2_YOU_03"), { "wait", 1.6 }, say("M2_NEPHEW_04"), { "wait", 1.5 }, conta("look", "you"), say("M2_CONTA_26"), { "wait", 1.4 } })
	else
		G.play({ say("M2_YOU_02") })
		if not G.facts.memoRan then
			G.play({ conta("pose", "hold_edges"), say("M2_CONTA_02") })
		end
		G.play({ say("M2_YOU_03"), { "wait", 1.6 }, say("M2_NEPHEW_02"), { "wait", 1.5 }, conta("look", "you"), say("M2_CONTA_03"), { "wait", 1.2 } })
	end
	G.play({ conta("pose", "sit_lean"), say("M2_CONTA_04"), say("M2_YOU_04"), conta("pose", "sit_chair"), conta("look", "NEPHEW"), say("M2_CONTA_05"), conta("look", WINDOW), say("M2_CONTA_06"),
		conta("look", PHONE), say("M2_CONTA_07"), { "wait", 1.2 }, sound("phone_ring", "receiver"), conta("act", "take", 1.6), function()
		S.rings = true
	end })
end
local function begin(G) -- the talk
	local loud = G.flags.loud
	G.play({ conta("pose", "write"), { "music", "SILENCE" }, { "wait", 2 } })
	if not loud and not G.facts.memoRan then
		G.play({ say("M2_CONTA_01") })
	elseif loud then
		G.play({ say("M2_CONTA_02") })
	end
	S.phone, S.put = true, true -- he puts Tito's phone on the desk by himself ("what even is this bro remove ts")
	G.play({ { "wait", 0.6 } })
	put(G)
end
local function gone(G) -- both go, then what lies in the envelope
	G.play({ conta("look", "ContaKnock"), say("M2_CONTA_23") })
	if not G.flags.loud then
		G.play({ say("M2_NEPHEW_03"), say("M2_CONTA_24") })
	end
	G.play({ set("nephew"), set("nephewout"), { "walk", "CONTA", "ContaKnock", 3 }, { "wait", 2.2 }, conta("act", "open_door", 0.8), { "wait", 0.8 }, { "order", "CONTA", "place", "Leave1" }, { "order", "NEPHEW", "place", "Leave2" },
		{ "wait", 1.4 }, { "photo", "photo2" }, { "wait", 2.4 }, say("M2_YOU_10"), { "wait", 2.2 }, { "text", "M2_Y05", "M2_U07", hand = true, wait = true }, { "go", "cage" } })
end
local office = {
	enter = {
		fresh, { "checkpoint", "OFFICE" }, { "objective", 2 }, { "music", "QUIET" }, { "spawn", "CONTA", "NEPHEW" }, { "order", "CONTA", "sit", "CONTA" },
	},
	tick = function(G)
		if not S.in_ and G.inside.OFFICE then
			S.in_ = true
			if not G.flags.loud then
				G.run({ { "peace", "on" } }) -- they only talk: no gun in here (user, 2026-12-29)
			end
			G.run({ begin })
		end
		if S.rings and S.holding and not S.busy and not S.fifth and not S.decided then
			S.busy = true
			task.spawn(function()
				talking(G)
				S.busy = false
			end)
		end
	end,
	on = {
		["use:put_down"] = { again = true, when(function()
			return S.phone and not S.put
		end, { function(G)
			S.put = true
			put(G)
		end }) },
		["hold:receiver"] = { again = true, function()
			S.holding = true
		end },
		["free:receiver"] = { again = true, function(G)
			S.holding = false
			if S.fifth and not S.decided then
				after(false)(G)
			elseif S.rings and not S.decided then
				G.run({ hint("office", 2) })
			end
		end },
		["use:receiver"] = { again = true, function(G) -- he held on for six rings
			S.holding = true
			if S.rings and not S.decided then
				S.decided = true
				while not S.fifth do
					if not S.busy then
						S.busy = true
						talking(G)
						S.busy = false
					end
					if not G.wait(0.2) then
						return
					end
				end
				after(true)(G)
			end
		end },
		["use:envelope"] = { again = true, function(G)
			if S.case and not S.taken then
				S.taken = true
				G.play({ set("cageKey"), { "caption", "key" }, { "wait", 1 } })
				gone(G)
			end
		end },
	},
}

-- ===== 2.7 the cage
local function charge(n)
	return { set("charge" .. n), sound("charge_stick", "charge" .. n), function(G)
		S.n = (S.n or 0) + 1
		if S.n == 1 then
			G.run({ { "music", "PULSE tone_clock" }, hint("cage", 2) })
		elseif S.n == 3 then
			G.play({ { "clock", 240 }, { "text", "M2_Y06", "M2_U08", hand = true }, { "objective", 4 }, { "wait", 1 }, { "go", "night" } })
		end
	end }
end
local cage = {
	enter = { fresh, { "peace", "off" }, { "clock", false }, { "checkpoint", "CAGE", now = true }, { "objective", 3 }, { "music", "QUIET" }, hint("cage", 1) },
	on = { ["use:charge1"] = charge(1), ["use:charge2"] = charge(2), ["use:charge3"] = charge(3) },
}

-- ===== 2.8 night
local function switch(G) -- the big switch: your own dark is over, the clock jumps to 1:20
	if G.flags.power_all then
		return
	end
	G.play({ set("power_all"), sound("switch_big", "M2_8"), { "clock", 80 }, { "music", "PULSE fast tone_clock" }, { "power", "ramp", "on" }, { "power", "lane1", "on" }, { "power", "lane2", "on" }, { "power", "lane3", "on" }, { "power", "stairs", "on" } })
	for who, mark in pairs({ M2_7 = "M2_7In", M2_8 = "M2_8In" }) do
		if G.alive(who) > 0 and not G.flags.loud then
			G.run({ { "walk", who, mark, 3 } })
		end
	end
	G.run({ { "wait", 2 }, hint("night", 2) })
end
local function leaving(G) -- Conta and the nephew cross the light and are gone
	for _, who in ipairs({ "CONTA", "NEPHEW" }) do
		spare(who)
		hub().order(who, "leave", "Pass5", 4)
	end
	if G.alive("GOYO") > 0 then
		spare("GOYO")
		hub().order("GOYO", "hum", true)
		hub().order("GOYO", "leave", "PlayerStart")
	end
end
local function passing(G)
	if S.passed then
		return
	end
	S.passed = true
	for who, mark in pairs({ CONTA = "Leave5", NEPHEW = "Leave4" }) do
		hub().order(who, "place", mark)
		hub().order(who, "walk", "Pass1", 3)
	end
	if not G.flags.loud then
		G.play({ { "wait", 1.4 }, say("M2_7_01"), { "wait", 1.6 }, say("M2_CONTA_25") })
	end
	leaving(G)
	G.play({ { "wait", 2 } })
	if not G.flags.loud and (G.flags.dark_lane1 or G.flags.dark_lane2 or G.flags.dark_lane3) then
		G.play({ say("M2_7_02") })
	end
	G.play({ { "wait", 1.2 } })
	switch(G)
end
local night = {
	enter = {
		fresh, { "objective", 4 }, { "spawn", "M2_7", "M2_8", "CONTA", "NEPHEW" }, { "vehicle", "Van", "vanquay", put = true }, set("gate"), hint("night", 1),
	},
	on = {
		["enter:LOOKOUT"] = { passing },
		["after:25"] = { passing },
		["shot"] = { function(G) -- a shot from the gallery: both come at once
			S.passed = true
			leaving(G)
			switch(G)
			G.play({ set("loud") })
			for _, who in ipairs({ "M2_7", "M2_8" }) do
				if G.alive(who) > 0 then
					hub().order(who, "attack")
				end
			end
		end },
		["enter:QUAY"] = { { "go", "quay" } },
	},
}

-- ===== 2.9 the quay
local QUAY = { "M2_9", "M2_10", "M2_11", "M2_12", "M2_13", "M2_14", "M2_15", "M2_16" }
local STICKS = { M2_9 = true, M2_11 = true, M2_14 = true, M2_16 = true } -- rust: after the first burst the bolt stops
local function come(...)
	local list = { ... }
	return function(G)
		G.play({ { "spawn", table.unpack(list) } })
		for _, who in ipairs(list) do
			if G.alive(who) > 0 then
				hub().order(who, "attack")
			end
		end
	end
end
local function run(G) -- one hears it ticking: they all run, nobody shoots any more
	if S.ran then
		return
	end
	S.ran = true
	G.run({ say("M2_12_01") })
	for i, who in ipairs(QUAY) do
		if G.alive(who) > 0 then
			spare(who)
			hub().order(who, "fire", false)
			hub().order(who, "leave", i % 2 == 0 and "Pass5" or "Pass1", 13)
		end
	end
	for _, who in ipairs({ "M2_7", "M2_8" }) do
		if G.alive(who) > 0 then
			spare(who)
			hub().order(who, "fire", false)
			hub().order(who, "leave", "Pass1", 13)
		end
	end
end
local quayBeat = {
	enter = {
		fresh, { "clear", "hall" }, { "clear", "yard" }, { "clear", "ramp" }, { "clear", "GOYO" }, { "clear", "CONTA" }, { "clear", "NEPHEW" }, set("gate"), set("power_all"),
		{ "body", "LongBreath" }, { "clock", 80 }, { "checkpoint", "QUAY", now = true }, { "objective", 4 }, { "music", "PULSE fast" }, { "vehicle", "Van", "vanquay", put = true },
		{ "text", "M2_U09" }, { "wait", 1.5 }, sound("car_horn", "VAN"), { "wait", 0.5 }, sound("car_horn", "VAN"), { "mark", "VAN", 6 }, come("M2_9", "M2_10"), hint("quay", 1),
		{ "wait", 6 }, when(function(G)
			return G.facts.memoRan == true
		end, { come("M2_15", "M2_16"), say("M2_15_01") }),
		{ "wait", 4 }, come("M2_11", "M2_12"), hint("quay", 2),
		{ "wait", 5 }, when(is("heldRing"), { come("M2_13", "M2_14"), say("M2_13_01") }),
	},
	tick = function(G)
		local left = G.clock()
		if left and left <= 20 then
			run(G)
		end
		for who in pairs(STICKS) do
			if not S[who] and G.state(who) == "combat" then
				S[who] = G.time + 3
			elseif type(S[who]) == "number" and G.time > S[who] then
				S[who] = true
				hub().order(who, "down", 2.5)
			end
		end
	end,
	on = {
		["use:climb"] = { run, { "go", "van" } },
	},
}

-- ===== 2.10 the van
local van = {
	enter = {
		fresh, { "clock", false }, { "safe", "on" }, { "music", "SILENCE" }, { "spawn", "ROSA" }, function()
			hub().order("ROSA", "place", Vector3.new(63, 4, -62))
		end, { "place", "VAN" }, hint("van", 1),
	},
	on = {
		["use:pulldoor"] = { { "wait", 1.2 }, say("M2_YOU_11"), say("M2_ROSA_05"), { "wait", 1 }, set("gunsGone"), { "clear", "quay" }, { "clear", "car" }, { "clear", "memo" }, { "clear", "gate" }, { "objective", false }, { "scene", "salt_snow", wait = true }, { "finish" } },
	},
}

return {
	id = "M2", version = 1, map = "Map_M2", place = "VanSeat", start = "fence", data = data, warm = { "salt_snow" },
	papers = { "boots", "shift", "list" }, keep = { "heldRing", "crateList" },
	people = { "M2_1", "GOYO", "M2_2", "M2_3", "M2_4", "M2_5", "M2_6", "M2_7", "M2_8", "M2_9", "M2_10", "M2_11", "M2_12" },
	on = {
		["spotted"] = { again = true, alarmed },
		["shot"] = { again = true, function(G)
			if not quietShot() then
				alarmed(G)
			end
		end },
		["clock"] = { { "fail", "CAGE" } },
		["use:boots"] = { { "secret", "boots" } },
		["use:shift"] = { { "secret", "shift" } },
		["use:list"] = { { "secret", "list" }, set("crateList") },
		["use:ak"] = { { "give", "AKM" }, { "caption", "ak" } },
	},
	beats = { fence = fence, salt = salt, lamp = lamp, hall = hall, locker = locker, office = office, cage = cage, night = night, quay = quayBeat, van = van },
}
