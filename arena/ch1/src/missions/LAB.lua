-- LAB: the test part. It uses every word of the director once, so it is also the example for whoever writes a mission. The language stands at the top of MissionServer.
-- tests/run.py lab plays it in the engine: start, falls, pause, quit, CONTINUE, end screen, next part.
local data = require(script.Parent.LAB_Data)
local told = {} -- once per try from the start: what he has heard does not come again after a fall

return {
	id = "LAB", version = 1, map = "Map_Lab", place = "Start", start = "yard", data = data, after = "LAB2",
	people = { "GUARD", "WATCH", "W1", "W2" }, -- who counts on the end screen
	points = { -- workspace attribute Start = "LAB:Room": right there, with what he would have by then (tests)
		Room = { beat = "room", flags = { door1 = true } },
		Back = { beat = "back", have = { { "Knife", -1, -1 }, { "USP Compact", 12, 24 } }, flags = { door1 = true, key = true, shutter1 = true }, alive = { "GUARD" } },
	},
	on = { -- in every beat
		["use:S1"] = { { "secret", "S1" } }, -- Props opens the paper, the director remembers it
		["shot"] = { once = true, { "flag", "loud" } },
		["event:broke:lamp1"] = { once = true, { "toast", "DARK" } },
		["leave:SIDE"] = { once = true, { "fact", "sawSide" } }, -- remembered in all later parts
	},
	tick = function(G) -- ten times a second in every beat
		G.my.ticks = (G.my.ticks or 0) + 1
	end,
	beats = {
		yard = { -- people, talk, everything he reads
			enter = {
				{ "checkpoint", "Start" }, function() table.clear(told) end, { "objective", 1 }, { "music", "STREET" }, { "rain", 0.2 }, { "peace", "on", pace = 9 },
				{ "spawn", "TOM", "ANA" }, { "wait", 0.5 }, { "text", "T1", "T2", wait = true },
				{ "look", "TOM", "you" }, { "talk", "TOM", { "A1", 0.4, "Y1", 0.3, "A2" } }, -- three people in one talk: the line knows who says it
				{ "act", "TOM", "point", 1.2, { look = "ANA" } }, { "walk", "TOM", "TomWalk", 4, wait = true },
				{ "chatter", "ANA", { "B2", "B3" }, every = { 2, 4 } }, { "talk", "radio", { "E1" } }, { "line", "E2", "Phone", wait = true },
				{ "sound", "phone_ring", "Phone" }, { "mark", "ANA", 3 }, { "caption", "key" }, { "toast", "+1" }, { "hint" }, { "thunder", 1 }, { "shake", 0.4 },
				{ "peace", "off" }, { "flag", "told" },
			},
			on = {
				["enter:SIDE"] = { again = true, { "count", "sides", "+1", 2, "SIDES" } }, -- in a beat an event counts once, again = every time
				["look:sign"] = { { "flag", "sawSign" } },
				["enter:DOOR"] = { { "go", "room" } },
			},
		},
		room = { -- things he uses, puzzles, the place itself
			enter = { { "checkpoint", "Room" }, { "peace", "off" }, { "objective", 2 }, { "music", "QUIET" }, { "spawn", "WATCH" }, { "text", "T3" } },
			on = {
				["use:key"] = { { "flag", "key" }, { "give", "Knife" }, { "caption", "key" }, { "give", "USP Compact", mag = 6, reserve = 12 }, { "ammo", "USP Compact", 24 }, { "toast", "+24" } },
				["use:cut"] = { { "flag", "cut" } },
				["event:noblade"] = { { "toast", "NO BLADE" } },
				["use:box"] = { again = true, { "count", "boxes", "+1", 2, "BOXES" } },
				["count:boxes:2"] = { { "photo", "P1" } },
				["use:terminal"] = { { "hack", "t1", 1, wait = true }, { "pick", "l1", 1, wait = true }, { "dial", "d1", 1, wait = true }, { "flag", "solved" } },
				["hack:t1"] = { { "camera", "cam1", "off" }, { "power", "room", "off" }, { "wait", 0.5 }, { "power", "room", "on" }, { "camera", "cam1", "on" } },
				["use:shutter1"] = { { "noise", "Watch", 40 } }, -- the shutter sets its own flag, the mission only adds something
				["enter:BACK"] = { { "go", "back" } },
			},
		},
		back = { -- a fight
			enter = {
				{ "checkpoint", "Back", least = { ["USP Compact"] = { 12, 24 } } }, { "objective", 3 }, { "music", "GUNS" }, { "clear", "room" }, { "spawn", "GUARD" }, { "order", "GUARD", "loop" }, { "boss", "GUARD", "GUARD" },
				{ "timer", 60, "TIME" }, { "talk", "GUARD", { "G1" }, state = "calm" }, { "wave", 1, 2 },
			},
			on = {
				["after:3"] = { { "flag", "late" } },
				["down:GUARD"] = { { "boss", "GUARD", false }, { "alarm", "on" }, { "wave", 2, 2 }, { "reinforce", "wave", { "Wave1", "Wave2" } }, { "reinforce", "late", { "Wave1" }, kind = "Gunman", n = 1 } },
				["dead:wave"] = { { "alarm", "off" }, { "timer", false }, { "flag", "wave" } },
				["use:bag1"] = { { "count", "bags", 1, 3, "BAGS" } }, ["use:bag2"] = { { "count", "bags", "+1", 3, "BAGS" } }, ["use:bag3"] = { { "count", "bags", "+1", 3, "BAGS" } },
				["count:bags:3"] = { { "clear" }, { "go", "ride" } },
			},
		},
		ride = { -- cars
			enter = {
				{ "checkpoint", "End", now = true }, { "objective", false }, { "music", "DOOR" }, { "safe", "on" }, { "drive", "PassingCar", "pass" }, { "flag", "carHere" }, { "blink", 0.5 },
				{ "place", "Van" }, { "ride", "on", car = "Van", seat = "SeatP", limit = 110 }, { "talk", "YOU", { "Y2" } },
				{ "vehicle", "Van", "lane", wait = true }, { "ride", "off", at = "VanDoor" }, { "safe", "off" }, { "flag", "arrived" }, { "wait", 0.5 }, { "go", "church" },
			},
			on = { ["car:Van:3"] = { { "flag", "half" } } }, -- the third point of its way
		},
		church = { -- another map, a scene, the end
			enter = {
				{ "map", "Map_LabB", "Church" }, { "checkpoint", "Church", now = true }, { "spawn", "PRIEST" }, { "talk", "PRIEST", { "P1" } },
				{ "choice", "price", wait = true }, function(G)
					if G.chose.price == 1 then -- one after the other: G.play waits, G.run does not
						G.play({ { "fact", "paid", true }, { "toast", "PAID" } })
					end
				end,
				{ "glass", "on" }, { "wait", 0.4 }, { "glass", "off" }, { "scope", "on" }, { "wait", 0.4 }, { "scope", "off" },
				{ "take", "Knife" }, { "carry", { "USP Compact" } }, { "text", "T4", "T5", hand = true, wait = true }, { "fade", "out", 0.3, wait = true }, { "scene", "labscene", wait = true }, { "fade", "in", 0.3 },
				{ "card", "lab" }, { "save" }, { "finish" },
			},
		},
	},
}
