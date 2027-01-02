-- LAB: the test part. It uses every word of the director once, so it is also the example for whoever writes a mission. The language stands at the top of MissionServer.
-- tests/run.py lab plays it in the engine: start, falls, pause, quit, CONTINUE, end screen, next part.
local data = require(script.Parent.LAB_Data)
local told = {} -- once per try from the start: what he has heard does not come again after a fall

return {
	id = "LAB", version = 1, map = "Map_Lab", place = "Start", start = "yard", data = data, after = "LAB2",
	people = { "GUARD", "WATCH", "W1", "W2" }, -- who counts on the end screen
	keep = { "solved" }, -- a flag that is remembered in later parts (G.facts.solved)
	warm = { "labscene" }, -- loaded behind the title. Later in the part: the word warm, some seconds before the scene
	points = { -- workspace attribute Start = "LAB:Room": right there, with what he would have by then (tests)
		Room = { beat = "room", flags = { door1 = true } },
		Back = { beat = "back", have = { { "Knife", -1, -1 }, { "USP Compact", 12, 24 } }, flags = { door1 = true, key = true, shutter1 = true }, alive = { "GUARD" } },
		End = { beat = "ride", have = { { "Knife", -1, -1 }, { "USP Compact", 12, 24 } }, flags = { door1 = true, key = true, shutter1 = true, solved = true } },
	},
	on = { -- in every beat
		["use:S1"] = { { "secret", "S1" } }, -- Props opens the paper, the director remembers it
		["shot"] = { once = true, { "flag", "loud" } },
		["event:broke:lamp1"] = { once = true, { "toast", "DARK" } },
		["leave:SIDE"] = { once = true, { "fact", "sawSide" } }, -- remembered in all later parts
		["clock"] = { { "fail", "Room" } }, -- too late: black, and back to an earlier checkpoint. Without a name: the last one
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
				{ "sound", "phone_ring", "Phone" }, { "mark", "ANA", 3 }, { "caption", "key" }, { "toast", "+1" }, { "hint" }, { "teach", "walk" }, { "thunder", 1 }, { "shake", 0.4 }, { "fx", "papers", "Phone", "paper", 12 },
				{ "peace", "off" }, { "flag", "told" },
			},
			on = {
				["enter:SIDE"] = { again = true, { "count", "sides", "+1", 2, "SIDES" } }, -- in a beat an event counts once, again = every time
				["look:sign"] = { { "flag", "sawSign" } },
				["enter:DOOR"] = { { "go", "room" } },
			},
		},
		room = { -- things he uses, puzzles, the place itself
			enter = { { "checkpoint", "Room" }, { "peace", "off" }, { "objective", 2 }, { "music", "QUIET" }, { "spawn", "WATCH" }, { "text", "T3" }, { "timer", 90, "ROOM" } },
			on = {
				["use:lever"] = { { "cover", 1 }, { "dazzle", "Watch", 20, 24, 1 }, function(G) G.noise(10) end }, -- so loud that nobody hears a step or a shot, so bright that nobody sees
				["hold:valve"] = { again = true, { "flag", "valve1" } }, ["free:valve"] = { again = true, { "flag", "valve1", false }, { "count", "slips", "+1" } }, ["use:valve"] = { { "flag", "valve2" } }, -- a use with Keep: his hand decides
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
				{ "timer", false }, { "clock", 25, "TIME" }, { "talk", "GUARD", { "G1" }, state = "calm" }, { "wave", 1, 2 }, -- the clock runs on through all beats, a timer is only a number on the screen
			},
			on = {
				["after:3"] = { { "flag", "late" } },
				["down:GUARD"] = { { "clock", 20 }, { "boss", "GUARD", false }, { "alarm", "on" }, { "wave", 2, 2 }, { "reinforce", "wave", { "Wave1", "Wave2" } }, { "reinforce", "late", { "Wave1" }, kind = "Gunman", n = 1 } },
				["dead:wave"] = { { "alarm", "off" }, { "clock", false }, { "flag", "wave" } },
				["use:bag1"] = { { "count", "bags", 1, 3, "BAGS" } }, ["use:bag2"] = { { "count", "bags", "+1", 3, "BAGS" } }, ["use:bag3"] = { { "count", "bags", "+1", 3, "BAGS" } },
				["count:bags:3"] = { { "count", "bags", false }, { "body", "Bag" }, { "clear" }, { "go", "ride" } }, -- the brains and the guns read it
			},
		},
		ride = { -- cars
			enter = {
				{ "checkpoint", "End", now = true }, { "objective", false }, { "music", "DOOR" }, { "safe", "on" }, { "drive", "PassingCar", "pass" }, { "flag", "carHere" }, { "blink", 0.5 },
				{ "place", "Van" }, { "ride", "on", car = "Van", seat = "SeatP", limit = 110 }, { "lamps", "Van", "on" }, { "talk", "YOU", { "Y2" } },
				{ "vehicle", "Van", "lane", wait = true }, { "door", "Van", "FR", 70, 0.4 }, { "wait", 0.5 }, { "ride", "off", at = "VanDoor" }, { "door", "Van", "FR", 0, 0.4 }, { "lamps", "Van", "off" }, { "safe", "off" }, { "flag", "arrived" }, { "wait", 0.5 }, { "go", "church" },
			},
			on = { ["car:Van:3"] = { { "flag", "half" } } }, -- the third point of its way
		},
		church = { -- another map, a scene, the end
			enter = {
				{ "map", "Map_LabB", "Church" }, { "checkpoint", "Church", now = true }, { "warm", "labscene" }, { "body", "Bag", "off" }, { "spawn", "PRIEST" }, { "talk", "PRIEST", { "P1" } },
				{ "choice", "tap", none = 2, wait = true }, { "choice", "price", wait = true }, function(G) -- none = he may say nothing: chose:tap:0
					if G.chose.price == 1 then -- one after the other: G.play waits, G.run does not
						G.play({ { "fact", "paid", true }, { "toast", "PAID" } })
					end
				end,
				{ "glass", "on" }, { "wait", 0.4 }, { "glass", "off" }, { "scope", "on" }, { "ring", 0.3 }, { "sign", "PRIEST", "on" }, { "wait", 0.4 }, { "sign" }, { "scope", "off" },
				{ "take", "Knife" }, { "carry", { "USP Compact" } }, { "text", "T4", "T5", hand = true, wait = true }, { "fade", "out", 0.3, wait = true }, { "scene", "labscene", wait = true }, { "fade", "in", 0.3 },
				{ "card", "lab" }, { "save" }, { "finish" },
			},
			on = { ["chose:tap:0"] = { { "fact", "saidNothing" } } },
		},
	},
}
