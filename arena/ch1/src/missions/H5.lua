-- THE HIT, visit H5 (half a minute): Vargo is alone. Rosa asks who gets the city. Then M6.
local C = require(script.Parent.H_Common)

local function plan(G)
	C.open(G, 5, "h5_dusk")
	C.flags(G, { "herThings", "stoolGiven", "lamp", "lampHers", "salLight" })
	G.play({ { "flag", "shutter" }, { "rain", 0.6, seconds = 0 }, { "checkpoint", "NAMES" }, { "place", "NAMES", cut = true }, { "music", "QUIET" } })
	C.man(G, "ELENA", "ElenaBench")
	C.man(G, "ROSA", "RosaSill")
	G.play({ { "fade", "in", 1.2 }, { "caption", "day_h5b" } })
	C.scene(G, "h5_plan", { near = "BenchYou", with = {
		H5_ELENA_12 = function() G.play({ { "look", "ELENA", "you" } }) end,
		H5_ELENA_13 = function() G.play({ { "act", "ELENA", "nod", 0.9 } }) end,
		H5_ROSA_02 = function() G.play({ { "look", "ROSA", "ELENA" }, { "act", "ROSA", "shift", 1.2 } }) end,
		H5_ELENA_14 = function() G.play({ { "look", "ELENA", "ROSA" }, { "act", "ELENA", "shake_head", 1.1 } }) end,
		H5_ROSA_03 = function() G.play({ { "look", "ROSA", false }, { "walk", "ROSA", "CurbYou" } }) end,
	} })
	G.play({ { "wait", 1.5 }, { "clear", "street" } })
	if C.van(G, "h5_van") then
		G.play({ { "next" } })
	end
end
return C.part(5, { place = "NAMES", start = "H5_plan", beats = { H5_plan = plan } })
