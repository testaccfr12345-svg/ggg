-- THE HIT, visit H4: her laptop (Monday), the doors (Tuesday), the plan and the stool (Wednesday), the van (Thursday). Then M5.
local C = require(script.Parent.H_Common)

local function stool(G)
	C.open(G, 4, "h4_monday")
	C.flags(G, { "herThings", "lamp", "lampHers", "newsElena" })
	C.flags(G, { "capOnHook", "tape4", "pinDoor", "pinRoof" }, false)
	G.play({ { "flag", "shutter", false }, { "checkpoint", "STOOL" }, { "music", "PLACE" }, { "rain", 0.6, seconds = 0 } })
	C.man(G, "ELENA", "ElenaLaptop")
	G.play({ { "fade", "in", 1.5 }, { "caption", "day_h4a" } })
	C.scene(G, "h4_stool", { near = "BenchYou", hands = { { "cap", obj = 11, after = function() C.flags(G, { "capOnHook" }) end } } })
	C.hand(G, "shutter", { obj = 21, done = function() return G.flags.shutter end })
	G.play({ { "objective", false }, { "fade", "out", 0.5 }, { "wait", 1.5 }, { "go", "H4_doors" } })
end
local function doors(G)
	G.play({ { "fade", "out", 0 }, { "flag", "time", "h4_tuesday" }, { "rain", 0, seconds = 0 }, { "flag", "shutter" }, { "flag", "vanBack" }, { "flag", "ladder" }, { "flag", "wrenchThere" }, { "flag", "wrenchTape" },
		{ "checkpoint", "DOORS" }, { "place", "DOORS", cut = true } })
	C.man(G, "ROSA", "VanBackSeat", "drive")
	C.man(G, "SAL", "SalCurb")
	G.play({ { "fade", "in", 1.2 }, { "caption", "day_h4b" } })
	C.scene(G, "h4_doors", { hands = { { "greaseL", obj = 12 }, { "greaseR" } }, with = { H4_ROSA_01 = function() G.play({ { "flag", "salDoor" }, { "walk", "SAL", "SalDoorIn" } }) end } })
	G.play({ { "fact", "doorsDone" }, { "objective", false }, { "fade", "out", 0.5 }, { "wait", 1.5 }, { "clear", "friends" }, { "go", "H4_front" } })
end
local function front(G)
	G.play({ { "fade", "out", 0 }, { "flag", "time", "h4_wednesday" }, { "flag", "vanBack", false }, { "flag", "tool4" }, { "flag", "shutter", false }, { "checkpoint", "FRONT" }, { "place", "FRONT", cut = true }, { "music", "QUIET" } })
	C.man(G, "ELENA", "ElenaBoard")
	G.play({ { "fade", "in", 1.2 }, { "caption", "day_h4c" } })
	C.hand(G, "front", { obj = 13 })
	C.scene(G, "h4_front", { near = "BenchYou", hands = { { "tape", after = function() G.play({ { "flag", "tape4" }, { "flag", "tool4", false }, { "caption", "tool_stethoscope" } }) end } },
		with = { H4_ELENA_09 = function()
			local roof = G.chose.h4_way == 2
			G.play({ { "flag", roof and "pinRoof" or "pinDoor" }, { "fact", "roof", roof }, { "walk", "ELENA", "ElenaLaptop" } })
		end } })
	G.play({ { "objective", false }, { "fade", "out", 0.8 }, { "wait", 1 }, { "flag", "time", "h4_night" }, { "flag", "lamp", false }, { "flag", "lampHers", false }, { "flag", "night" } })
	C.man(G, "ELENA", "ElenaLaptop")
	G.play({ { "place", "NIGHT", cut = true }, { "fade", "in", 1 } })
	C.scene(G, "h4_night", { hands = { { "stool", after = function()
		G.play({ { "flag", "stoolGiven" }, { "order", "ELENA", "place", "ElenaStool", "sit_chair" } })
	end } } })
	G.play({ { "fade", "out", 1 }, { "wait", 1.5 }, { "flag", "time", "h4_thursday" }, { "flag", "lamp" }, { "flag", "lampHers" }, { "flag", "night", false }, { "fade", "in", 1 }, { "caption", "day_h4d" } })
	if C.van(G, "h4_van") then
		G.play({ { "next" } })
	end
end
return C.part(4, { place = "STOOL", start = "H4_stool", beats = { H4_stool = stool, H4_doors = doors, H4_front = front } })
