-- THE HIT, Mission 1 "First Step" as data for the director (format: systems spec 3.2). Words, places and numbers: M1_Data = flow/mission_data.lua.
-- What a man says because of what he notices (H, G5 to G8, C7, C8, D, E, A, M2 to M7, barks) belongs to his brain. The rest is here.
local data = require(script.Parent.M1_Data)
data.uses.rope.without = "noblade" -- he touches the rope without the knife: event:noblade
data.threads = { thread = { who = "TITO", lines = function(map) -- Nuevo's phone. That Beto does not answer stands there only when he is down
	local list = {}
	for _, m in ipairs(data.thread) do
		if m.id ~= (map:GetAttribute("D_BETO") and "N5b" or "N5") then
			table.insert(list, m)
		end
	end
	return list
end } }
data.loot = { -- what lies beside a fallen man (Loot)
	pistol = { who = "NUEVO", thing = "Pistol", verb = "TAKE", goal = 7, away = 1.8, at = { 35.4, 0.15, 143.2 }, box = { 3, 60, 110, 160 } },
	thread = { who = "NUEVO", thing = "Phone", verb = "READ", side = "left", away = 2, at = { 36.5, 0.15, 141.5 }, box = { 3, 60, 110, 160 }, when = "thread", gone = "threadRead", thread = "thread" },
	keys = { who = "TITO", thing = "Keys", verb = "TAKE", goal = 10, away = 2, at = { 58, 0.15, 136 }, box = { 3, 59, 118, 158 }, when = "keysLie" },
}
local LEAST = { ["USP Compact"] = { 12, 24 } }
local told = {} -- what he has read once does not come again after a fall. Empty at every new start
local goalNow -- the objective that is on
local film = false -- AGAIN on the end screen starts at the door, without the film

local storm = 40 -- seconds of play until the next thunder. Under it nobody hears steps: no text says so, who notices uses it
local function weather(G, dt)
	storm -= dt
	if storm > 0 then
		return
	elseif G.scene or G.state("NUEVO") == "warn" or G.my.coming or G.flags.light then -- not in the film, not in the talk, not before the car, not in the shop
		storm = 5
		return
	end
	storm = G.flags.rope and 70 + 50 * math.random() or 35 + 20 * math.random()
	G.run({ { "thunder", math.random(3) } })
end
local function near(G, mark, r)
	local m = data.marks[mark]
	return (G.pos - Vector3.new(m[1], G.pos.Y, m[3])).Magnitude < r
end
local function first(key)
	local new = not told[key]
	told[key] = true
	return new
end
local function text(when, ...) -- a message only if this is true at that moment
	local line = { "text", ... }
	return function(G)
		if when(G) then
			G.run({ line })
		end
	end
end

local function goal(n) -- the same one is not shown twice. After a fall the director has put the old one back, so then always
	return function(G)
		if G.again or goalNow ~= n then
			goalNow = n
			G.run({ { "objective", n or false } })
		end
	end
end
-- one small step after the other (user, 31 Dec 2026: "just make it objective to take down him then shit and that and step by step"). The number says itself from what is done already, in every picture
local CROSS, LOOKOUT, KNIFE, ROPE, LOADER, GUARD, GUN, HIDE, CREW, KEYS, LAST, BACK, UNLOCK, LIFT, LIGHT, ORDER = 1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12, 13, 14, 15, 16
local STEP = {
	call = function(G)
		local s = G.state("BETO")
		return G.flags.knife and ROPE or (G.my.near or s == "combat" or s == "search" or s == "warn") and LOOKOUT or CROSS
	end,
	knife = function(G)
		return G.flags.knife and ROPE or KNIFE
	end,
	lockup = function(G)
		return G.fell.LOADER and GUARD or LOADER
	end,
	guard = function(G)
		return G.fell.NUEVO and GUN or GUARD
	end,
	yard = function(G)
		return not G.has("USP Compact") and GUN or G.fell.TITO and G.fell.FLACO and G.fell.RAFA and KEYS or CREW
	end,
	keys = function(G)
		return G.my.last and not G.fell.MEMO and not G.flags.memoRan and LAST or BACK
	end,
	home = function(G)
		return G.flags.light and ORDER or G.flags.shutter and LIGHT or G.flags.lock and LIFT or UNLOCK
	end,
}
local function step(name) -- at the start of a beat: said again after a fall
	return function(G)
		goal(STEP[name](G))(G)
	end
end
local function on(name, G) -- all the time: the next one as soon as this one is done
	local n = STEP[name](G)
	if goalNow ~= n then
		goalNow = n
		G.run({ { "objective", n } })
	end
end
local function both(id, words, after) -- words he reads once, then what follows. Second time only what follows
	return function(G)
		if first(id) then
			G.run(table.move(after, 1, #after, #words + 1, table.clone(words)))
		else
			G.run(after)
		end
	end
end

local function mood(G, who, calm, warn, fight) -- the music follows what he knows
	local s = G.state(who)
	local now = s == "warn" and warn or (s == "combat" or s == "search") and fight or calm
	if G.my.mood ~= now then
		G.my.mood = now
		G.run({ { "music", now } })
	end
end

-- ===== B2: he does not hang up while you are right behind him =====
local function hangUp(n)
	return function(G)
		if G.state("BETO") ~= "phone" then
			return
		elseif n > 0 and near(G, "BetoPhone", 22) then
			G.run({ { "talk", "BETO", { "K5b", 2.4 }, state = "phone" }, hangUp(n - 1) })
		else
			G.run({ { "talk", "BETO", { "K6" }, state = "phone" }, { "flag", "callOver" }, { "order", "BETO", "loop" }, { "wait", 3 }, function()
				if G.pos.Z > -45 and G.state("BETO") == "calm" then
					G.run({ { "talk", "BETO", { "K7" }, state = "calm" } })
				end
			end, { "wait", 2.4 },
				{ "chatter", "BETO", { "K8", "K9", "K10" }, every = { 25, 40 }, state = "calm" } })
		end
	end
end

-- ===== B4: 3 s after the knife, but never on top of what UNKNOWN says about Beto =====
local function robbed(G)
	if G.flags.knife and not G.my.busy and first("Y02") then
		G.run({ { "text", "Y02", "U11" } })
	end
end

-- ===== B5: Marco's tools =====
local function tools(G)
	if G.inside.LOCKUP and G.state("LOADER") ~= "combat" and first("tools") then
		G.run({ { "wait", 4 }, { "text", "Y03", "U14" } })
	end
end

-- Beto and the loader, if they still live, come to the first shot. Also to the one in the struggle, and again after a fall
local function friends(G)
	if G.again or not G.flags.friends then
		G.run({ { "flag", "friends" }, { "order", "BETO", "run", "YardDoor" }, { "order", "LOADER", "run", "YardDoor" }, { "talk", "LOADER", { "G9" } } })
	end
end

-- ===== B6, B7: two ways to Nuevo, the same beat with another place to start again =====
local function story(G) -- he practises what he will tell. Once
	if G.state("NUEVO") == "calm" and first("story") then
		G.run({ { "talk", "NUEVO", { "R1", 1.0, "R2", 2.0, "R3", 2.4, "R4", 2.0, "R5" }, state = "calm" }, function()
			if G.state("NUEVO") == "calm" then
				G.run({ { "flag", "heard" }, { "order", "NUEVO", "loop" }, { "wait", 3 }, text(function() -- still up there: so he learns that there is another way
					return G.inside.LISTEN and not G.inside.YARD and G.pos.Z > 109 and G.state("NUEVO") == "calm"
				end, "U17b"), { "chatter", "NUEVO", { "R6" }, every = { 14, 20 }, state = "calm" } })
			end
		end })
	end
end
local function listen(G) -- you are on your way to the balcony: he walks to the place under it, so that you see his hands. Until the loop goes on he notices nobody up there
	if G.state("NUEVO") == "calm" and not told.story then
		G.my.walks = true
		G.run({ { "order", "NUEVO", "story", "NuevoStory" }, { "wait", 8 }, story }) -- 8 s: he did not get there, then he tells it where he is
	end
end
local function talks(G) -- he has seen you and does not want to hit you. His brain ends it: you come within 7 studs, you hit him, you are gone
	if G.state("NUEVO") ~= "warn" then
		return
	end
	local words
	if first("C") then
		local knife = G.flags.knife and G.hand == "Knife"
		words = knife and { "C2", 0.6, "C2k", 1.4, "C6" } or { "C2", 0.6, "C3", 1.4, "C4", 1.0, G.flags.heard and "C5b" or "C5", 0.8, "C6" }
	else
		words = { "C2", 0.6, "C6" }
	end
	G.run({ { "talk", "NUEVO", words, state = "warn" }, function()
		if G.state("NUEVO") == "warn" then
			G.run({ { "wait", 5 }, { "talk", "NUEVO", { "C7w" }, state = "warn" }, function()
				if G.state("NUEVO") == "warn" then
					G.run({ { "order", "NUEVO", "attack" } })
				end
			end })
		end
	end })
end
local function pistol(G) -- it lies on the ground. Never a second one, never new rounds on top of the ones from the struggle
	if not G.has("USP Compact") then
		G.run({ { "give", "USP Compact", mag = 12, reserve = 24 } })
	end
	G.run({ { "flag", "pistol" } })
end
local function way(name, other)
	return {
		enter = { { "checkpoint", name }, step("guard") },
		on = {
			["enter:LISTEN"] = { listen },
			["reached:NUEVO:NuevoStory"] = { { "wait", 0.6 }, story },
			["enter:YARD"] = { { "wait", 0.5 }, function(G)
				if not G.my.walks then
					story(G)
				end
			end },
			["seen:NUEVO"] = { talks },
			["use:pistol"] = { pistol, { "go", "quiet" } }, -- it lay beside him
			["down:NUEVO"] = { { "music", "SILENCE" } },
			["enter:" .. other] = { { "go", string.lower(other) } },
		},
		tick = function(G, dt)
			on("guard", G)
			local my = G.my
			local armed = G.has("USP Compact") and not G.flags.pistol -- out of the struggle, with the rounds that are left
			my.armed = armed and (my.armed or 0) + dt or 0
			if armed and (not G.state("NUEVO") or my.armed > 45) then -- first he gets up and comes again. One shot was fired there
				G.run({ { "flag", "pistol" }, { "flag", "loud" }, { "flag", "windows" }, friends, { "go", "quiet" } })
			elseif not G.state("NUEVO") then -- he is down and you do not take the gun: they come anyway
				my.left = (my.left or 0) + dt
				if my.left > 45 and not my.gone then
					my.gone = true
					G.run({ { "go", "yard" } })
				end
			else
				mood(G, "NUEVO", "BALCONY", "FACE", "FISTS")
			end
		end,
	}
end

local rounds = { once = true, { "ammo", "USP Compact", 8 }, { "toast", "+8" } }
local function paper(id)
	return { { "secret", id } }
end

return {
	id = "M1", version = 2, map = "Map_M1", start = "door", data = data, tick = weather, keep = { "memoRan", "nuevoDead" }, -- keep: M2 and H1 ask for it
	people = { "BETO", "LOADER", "NUEVO", "TITO", "FLACO", "RAFA", "MEMO" },
	points = { -- for tests: start right here (systems spec 14)
		START = { beat = "door" },
		CORNER = { beat = "call", alive = { "BETO" } },
		KNIFE = { beat = "knife", fell = { BETO = "choke" }, flags = { callOver = true } },
		ROPE = { beat = "lockup", have = { { "Knife", -1, -1 } }, fell = { BETO = "choke" }, flags = { knife = true, rope = true } },
		ABOVE = { beat = "above", alive = { "NUEVO" }, have = { { "Knife", -1, -1 } }, fell = { BETO = "choke", LOADER = "knife" }, flags = { knife = true, rope = true } },
		GANGWAY = { beat = "gangway", alive = { "NUEVO" }, have = { { "Knife", -1, -1 } }, fell = { BETO = "choke", LOADER = "knife" }, flags = { knife = true, rope = true } },
		PISTOL = { beat = "quiet", have = { { "Knife", -1, -1 }, { "USP Compact", 12, 24 } }, fell = { BETO = "choke", LOADER = "knife", NUEVO = "shot" }, flags = { knife = true, rope = true, loud = true, windows = true } },
		KEYS = { beat = "keys", have = { { "Knife", -1, -1 }, { "USP Compact", 12, 24 } }, fell = { BETO = "choke", LOADER = "knife", NUEVO = "shot", TITO = "shot", FLACO = "shot", RAFA = "shot" }, flags = { knife = true, rope = true, loud = true, windows = true, car = true, keys = true } },
	},
	on = { -- in every beat
		["shot"] = { once = true, { "flag", "loud" }, { "flag", "windows" }, friends },
		["use:S1"] = paper("S1"), ["use:S2"] = paper("S2"), ["use:S3"] = paper("S3"), ["use:S4"] = paper("S4"), ["use:S5"] = paper("S5"),
		["use:knife"] = { once = true, { "give", "Knife" }, { "flag", "knife" }, { "caption", "knife" }, { "wait", 3 }, robbed },
		["use:rope"] = { once = true, { "flag", "rope" } },
		["use:ammo"] = { once = true, { "ammo", "USP Compact", 24 }, { "flag", "ammo" }, { "caption", "ammo" } },
		["use:radio1"] = { once = true, { "flag", "radio1" } }, ["use:radio2"] = { once = true, { "flag", "radio2" } },
		["seen:BETO"] = { { "flag", "seenBeto" } },
		["enter:LOCKUP"] = { tools }, ["down:LOADER"] = { tools },
		["event:look:lock"] = { once = true, { "caption", "lock" } }, ["event:look:chest"] = { once = true, { "caption", "chest" } },
		["event:look:camera"] = { once = true, { "text", "U30" } }, ["event:broke:camera"] = { once = true, { "text", "U31" } },
		["enter:END_W"] = { once = true, { "text", "U33" } }, ["enter:END_E"] = { once = true, { "text", "U33" } },
		["event:rounds:TITO"] = rounds, ["event:rounds:FLACO"] = rounds, ["event:rounds:RAFA"] = rounds, ["event:rounds:MEMO"] = rounds, -- he walks over the pistol of somebody who is down
		["dead:yard"] = { once = true, { "wait", 26.5 }, { "flag", "carDead" } }, -- the headlights die and the open door stops chiming, also when he has gone long ago
	},
	beats = {
		door = { -- B1
			enter = { { "checkpoint", "START" }, function() table.clear(told) goalNow, storm = nil, 40 end, { "rain", 0.6 }, { "spawn", "BETO" }, function(G)
				local start = { { "music", "STREET" }, { "wait", 1 }, { "text", "U01", "U02", "U03", wait = true }, function()
					if not G.my.turned then
						G.run({ { "teach", "look" } })
					end
				end, { "wait", 7 }, function()
					if not G.my.turned then
						G.run({ { "text", "U03b" } })
					end
				end }
				if not film then
					film = true
					table.insert(start, 1, { "scene", "intro", wait = true }) -- it ends in the first picture of the game, then the phone sinks
				end
				G.run(start)
			end },
			on = {
				["event:look:alley"] = { function(G)
					G.my.turned = true
					if not G.inside.ROAD then
						G.run({ { "flag", "kerb" }, { "drive", "PassingCar", "pass" }, { "wait", 2.4 }, { "flag", "kerb", false } }) -- a wall on the kerb while it passes
					end
				end, { "wait", 2.6 }, { "mark", "BETO", 3 }, { "text", "U04", "U05", wait = true }, goal(CROSS), { "teach", "walk" }, { "wait", 5 }, { "go", "call" } },
				["enter:ROAD"] = { { "go", "call" } },
			},
		},
		call = { -- B2, B3
			enter = { { "checkpoint", "CORNER" }, { "flag", "kerb", false }, { "rain", 0.7 }, step("call"), function(G) -- his phone rings. After a fall it rings again: it is the chance
				G.run({ { "wait", G.again and 6 or 0 }, { "order", "BETO", "phone", "BetoPhone" }, { "wait", 3 }, text(function() return G.pos.Z < -3 and G.state("BETO") == "phone" end, "U07"), { "wait", 2 },
					{ "talk", "BETO", { "K1", 1.8, "K2", 2.2, "K3", 2.0, "K4", 2.4, "K5", 1.6 }, state = "phone" }, hangUp(4) })
			end },
			on = {
				["enter:MOUTH"] = { function(G) G.my.near = true end },
				["down:BETO"] = { { "go", "knife" } },
				["enter:KNUCKLE"] = { { "go", "lockup" } }, -- took the knife behind his back
			},
			tick = function(G)
				on("call", G)
				mood(G, "BETO", "CALL", "HUNTED", "HUNTED")
				local s = G.state("BETO")
				if not G.crouch and (s == "phone" or s == "calm") and G.time > 3 and near(G, "BetoPhone", 24) and not G.my.low then
					G.my.low, told.low = true, true
					G.run({ { "text", "U08" }, { "teach", "crouch" } })
				end
			end,
		},
		knife = { -- B4
			enter = { { "checkpoint", "KNIFE" }, step("knife"), { "music", "QUIET" }, function(G)
				if not first("U10") then
					return
				end
				G.my.busy = true
				local after = { { "wait", 1 }, function() G.my.busy = false end, robbed }
				if G.flags.seenBeto or told.low then -- after a fight the phone stays quiet, and one hint about him is enough: at most nine messages before the rope
					if not G.flags.callOver then
						table.insert(after, 1, { "line", "K0", "BetoPhone" })
					end
					G.run(after)
				elseif G.flags.callOver then
					G.run({ { "wait", 2 }, { "text", "U10", wait = true }, table.unpack(after) })
				else -- his phone was still on
					G.run({ { "wait", 1.5 }, { "line", "K0", "BetoPhone" }, { "wait", 3 }, { "text", "U10c", wait = true }, table.unpack(after) })
				end
			end },
			on = {
				["event:noblade"] = { { "caption", "rope" }, { "wait", 3 }, { "text", "U13" } }, -- he touches the rope and has no knife
				["enter:KNUCKLE"] = { { "go", "lockup" } },
			},
			tick = function(G)
				on("knife", G)
			end,
		},
		lockup = { -- B5
			enter = { { "checkpoint", "ROPE" }, step("lockup"), { "spawn", "LOADER", "NUEVO" }, both("U15", { { "wait", 1.5 }, { "text", "U15", "U17", wait = true } },
				{ { "wait", 1 }, { "talk", "LOADER", { "G1" }, state = "calm" }, { "chatter", "LOADER", { "G2", "G3", "G4", "G1" }, every = { 3.5, 6 }, state = "calm" } }) },
			on = { ["enter:ABOVE"] = { { "go", "above" } }, ["enter:GANGWAY"] = { { "go", "gangway" } } },
			tick = function(G)
				on("lockup", G)
				mood(G, "LOADER", "WORKSHOP", "HUNTED", "HUNTED")
			end,
		},
		above = way("ABOVE", "GANGWAY"), gangway = way("GANGWAY", "ABOVE"), -- B6, B7
		quiet = { -- B8
			enter = { { "checkpoint", "PISTOL", least = LEAST }, function(G)
				if G.again and G.flags.loud then
					friends(G)
				end
			end, goal(HIDE), { "rain", 0.85 }, { "music", "SILENCE" }, { "flag", "thread" }, function(G)
				if first("U18") then
					told.loud = G.flags.loud
					G.run({ { "caption", "gun" }, { "wait", 3.5 }, { "teach", "gun" }, function() -- a shot in these seconds has said it already
						if G.flags.loud == told.loud then
							G.run({ { "text", G.flags.loud and "U18b" or "U18" } })
						end
					end })
				end
			end },
			on = {
				["use:thread"] = { function(G) G.my.open = true end },
				["event:away:thread"] = { function(G) G.my.read = G.time end },
				["shot"] = { function(G) -- the quiet way is over, say so at once
					G.my.shot = G.time
					if not told.loud then
						told.loud = true
						G.run({ { "text", "U18b" } })
					end
				end },
			},
			tick = function(G) -- when does the car come, in seconds after the pistol
				local my = G.my
				local at = 18
				if G.again then
					at = 9
				elseif my.shot then
					at = my.shot + 14
				elseif G.flags.loud then
					at = 14
				elseif my.open then -- he reads what is coming: they give him the time
					at = my.read and math.clamp(my.read + 6, 18, 28) or 28
				end
				if G.time > 6 and not my.far and not G.again then -- somebody turns behind the fence
					my.far = true
					G.run({ { "drive", "PassingCar", "far" } })
				end
				if G.time > at - 8 and not my.coming then
					my.coming = true
					G.run({ { "music", "COMING" } })
				end
				if G.time > at and not my.gone then
					my.gone = true
					G.run({ { "go", "yard" } })
				end
			end,
		},
		yard = { -- B9, B10
			enter = { function(G)
				if not G.flags.pistol then -- he left it lying: without this he would have to do Nuevo again
					G.run({ { "checkpoint", "ABOVE" } })
				end
			end, step("yard"), function(G) -- after a fall before its lights came it has to drive in again. Later the flag alone puts it there (Props)
				if not G.flags.car then
					G.run({ { "drive", "TitosCar", "tito" } })
				end
			end, { "wait", 3 }, { "flag", "car" }, { "rain", 1 }, { "music", "GUNS" }, { "wait", 2.9 }, { "pocket" }, { "spawn", "TITO", "FLACO", "RAFA" }, function(G)
				G.run({ { "order", "yard", G.flags.loud and "arriveLoud" or "arriveQuiet", "CrewFire" } })
			end },
			on = {
				["use:pistol"] = { pistol }, -- had left it lying
				["down:TITO"] = { { "flag", "keysLie" } }, -- beside him from now on
				["dead:yard"] = { { "wait", 1.5 }, { "music", "CHIME" }, { "rain", 0.7 } },
				["use:keys"] = { { "go", "keys" } },
			},
			tick = function(G)
				on("yard", G)
				if G.pos.Z < 39 and G.state("TITO") and first("U32") then -- he goes home without the key
					G.run({ { "text", "U32" } })
				end
			end,
		},
		keys = { -- B11
			enter = { { "checkpoint", "KEYS", least = LEAST }, { "flag", "keys" }, { "rain", 0.6 }, { "spawn", "MEMO" }, { "order", "MEMO", "loop" }, both("Y04", { { "caption", "keys" }, { "wait", 3.5 }, { "text", "Y04", "U19", wait = true }, { "wait", 2 }, { "text", "U20", wait = true } },
				{ function(G) G.my.last = true end, { "music", "LIGHT" } }), step("keys") },
			on = {
				["down:MEMO"] = { { "music", "HOME" } },
				["reached:MEMO:MemoTurns"] = { { "flag", "memoRan" } }, -- from here on no bullet touches him: nobody is shot in the back
				["reached:MEMO:MemoOut"] = { { "clear", "MEMO" }, { "flag", "memoRan" }, { "music", "HOME" } },
				["enter:HOME"] = { { "go", "home" } },
				["alarm:MEMO"] = { { "music", "HUNTED" } },
			},
			tick = function(G)
				on("keys", G)
			end,
		},
		home = { -- B12
			enter = { step("home"), { "rain", 0.4 }, function(G) -- one of three, so his name comes on every way through the mission
				local lives, how = false, G.fell.NUEVO
				for name in pairs(data.men) do
					lives = lives or name ~= "NUEVO" and G.state(name) ~= nil
				end
				if how and how ~= "beaten" and how ~= "fists" then
					G.run({ { "flag", "nuevoDead" } }) -- Mission 6 asks for it: then nobody opens the kitchen door
				end
				if G.state("MEMO") and not G.flags.memoRan then
					G.run({ { "flag", "memoRan" } }) -- he still stands at the lift: he lives, so he talks
				end
				G.run({ { "text", G.flags.memoRan and "U21b" or lives and "U21c" or "U21" } })
			end },
			on = {
				["reached:MEMO:MemoTurns"] = { { "flag", "memoRan" } },
				["reached:MEMO:MemoOut"] = { { "clear", "MEMO" }, { "flag", "memoRan" } },
				["use:lock"] = { { "flag", "lock" } },
				["use:shutter"] = { { "flag", "shutter" }, { "clear" }, { "rain", 0.25 }, { "music", "HOME" } }, -- nobody comes any more
				["use:light"] = { { "flag", "light" }, { "music", "DOOR" } },
				["event:away:WO"] = { function(G) G.my.read = true end, goal(nil), { "wait", 1.2 }, { "text", "Y05", "U22", hand = true, wait = true }, function(G)
					local n = 0
					for id in pairs(G.secrets or {}) do
						n += id ~= "WO" and 1 or 0
					end
					local list = { { "wait", 1.6 }, { "music", "SILENCE" }, { "caption", "phone" }, { "wait", 3 }, { "text", "V1", "V2", G.flags.memoRan and "V3b" or "V3", hand = true, wait = true }, -- Tito's phone in your pocket
						{ "wait", 1.2 }, { "blink", 1.4 }, { "wait", 0.5 }, { "music", "DOOR" }, { "scene", "home", wait = true }, { "wait", 0.3 }, { "finish" } } -- dark, then the street again: you stand in his door
					if n == 5 then
						table.insert(list, 1, { "text", "U23", hand = true, wait = true })
					end
					G.run(list)
				end },
			},
			tick = function(G)
				if not G.my.read then
					on("home", G)
				end
			end,
		},
	},
}
