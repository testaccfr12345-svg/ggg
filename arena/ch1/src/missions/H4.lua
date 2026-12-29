-- THE HIT, visit H4 (half a minute): Elena in the shop, the plan for his money, door or roof. Then M5.
local C = require(script.Parent.H_Common)

local function plan(G)
	C.open(G, 4, "h4_wednesday")
	C.flags(G, { "herThings", "lamp", "lampHers", "newsElena", "salLight" })
	C.flags(G, { "pinDoor", "pinRoof" }, false)
	G.play({ { "flag", "shutter", false }, { "checkpoint", "FRONT" }, { "place", "FRONT", cut = true }, { "music", "QUIET" } })
	C.man(G, "ELENA", "ElenaBoard")
	G.play({ { "fade", "in", 1.2 }, { "caption", "day_h4c" } })
	C.scene(G, "h4_front", { near = "BenchYou", with = { H4_ELENA_06 = function() G.play({ { "look", "ELENA", "you" }, { "act", "ELENA", "nod", 0.9 } }) end, H4_ELENA_07 = function() G.play({ { "look", "ELENA", false }, { "act", "ELENA", "point", 1.6 } }) end } })
	local roof = G.chose.h4_way == 2
	G.play({ { "flag", roof and "pinRoof" or "pinDoor" }, { "fact", "roof", roof }, { "walk", "ELENA", "ElenaLaptop" } })
	if C.van(G, "h4_van") then
		G.play({ { "next" } })
	end
end
return C.part(4, { place = "FRONT", start = "H4_plan", beats = { H4_plan = plan } })
