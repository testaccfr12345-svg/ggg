-- THE HIT, visit H2 (half a minute): his eyes are next. Then M3.
local C = require(script.Parent.H_Common)

local function phone(G)
	C.open(G, 2, "h2_morning")
	G.play({ { "flag", "shutter", false }, { "flag", "phoneAtCot" }, { "flag", "lamp" }, { "flag", "salLight" }, { "rain", 0, seconds = 0 }, { "checkpoint", "EVENING" }, { "place", "EVENING", cut = true }, { "music", "PLACE" }, { "fade", "in", 1.2 }, { "caption", "day_h2b" }, { "sound", "phone_buzz" } })
	if not C.hand(G, "phoneCot", { obj = 1 }) then
		return
	end
	C.text(G, "H2_U11")
	C.text(G, "H2_U12")
	if C.van(G, "h2_van") then
		G.play({ { "next" } })
	end
end
return C.part(2, { place = "EVENING", start = "H2_phone", beats = { H2_phone = phone } })
