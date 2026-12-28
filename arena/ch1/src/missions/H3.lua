-- THE HIT, visit H3: her frame on the bench, the answer, his clock, the van. Then M4.
local C = require(script.Parent.H_Common)

local function frame(G)
	C.open(G, 3, "h3_evening")
	C.flags(G, { "frameThere", "tool3" })
	C.flags(G, { "tape3", "notebookPinned", "photo3" }, false)
	G.play({ { "flag", "shutter", false }, { "checkpoint", "FRAME" }, { "music", "PLACE" }, { "fade", "in", 1.5 }, { "caption", "day_h3" } })
	C.hand(G, "shutter", { obj = 21, done = function() return G.flags.shutter end })
	C.scene(G, "h3_frame", { hands = {
		{ "frame", obj = 8, after = function() G.play({ { "flag", "frameThere", false } }) end },
		{ "turn", done = function() return G.my.turned end, mark = false },
		{ "nail3", after = function() G.play({ { "flag", "photo3" }, { "photo", "photo3" } }) end },
		{ "notebook", after = function() C.flags(G, { "notebookPinned" }) end },
	} })
	C.hand(G, "phone", { obj = 9 })
	C.scene(G, "h3_answer")
	G.play({ { "music", "QUIET" } })
	C.hand(G, "clock", { obj = 10, after = false })
	G.play({ { "caption", "clock" }, { "sound", "clock_strike" } })
	C.scene(G, "h3_clock", { hands = { { "tape", after = function() G.play({ { "flag", "tape3" }, { "flag", "tool3", false }, { "caption", "tool_torch" } }) end } } })
	G.play({ { "fade", "out", 1 }, { "wait", 1.5 }, { "place", "CotYou", cut = true }, { "fade", "in", 1 } })
	G.play({ { "flag", "shutter", false } })
	if C.van(G, "h3_van") then
		G.play({ { "next" } })
	end
end
return C.part(3, { place = "FRAME", start = "H3_frame", beats = { H3_frame = frame } })
