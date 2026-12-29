-- THE HIT, visit H3 (half a minute): his car, at midnight. Then M4.
local C = require(script.Parent.H_Common)

local function phone(G)
	C.open(G, 3, "h3_evening")
	G.play({ { "flag", "shutter", false }, { "flag", "phoneAtCot" }, { "flag", "lamp" }, { "flag", "salLight" }, { "rain", 0, seconds = 0 }, { "checkpoint", "EVENING" }, { "place", "EVENING", cut = true }, { "music", "PLACE" }, { "fade", "in", 1.2 }, { "caption", "day_h3" }, { "sound", "phone_buzz" } })
	if not C.hand(G, "phoneCot", { obj = 1 }) then
		return
	end
	C.text(G, "H3_U11")
	C.text(G, "H3_Y11")
	C.text(G, "H3_U13")
	if C.van(G, "h3_van") then
		G.play({ { "next" } })
	end
end
return C.part(3, { place = "EVENING", start = "H3_phone", beats = { H3_phone = phone } })
