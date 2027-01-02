-- THE HIT, visit H1 (half a minute): his guns are next, Rosa drives. Then M2.
local C = require(script.Parent.H_Common)

local function phone(G)
	C.open(G, 1, "h1_evening")
	G.play({ { "flag", "shutter", false }, { "flag", "phoneAtCot" }, { "flag", "lamp" }, { "flag", "salLight" }, { "rain", 0.4, seconds = 0 }, { "checkpoint", "EVENING" }, { "place", "EVENING", cut = true }, { "music", "PLACE" }, { "fade", "in", 1.2 }, { "caption", "day_h1b" }, { "sound", "phone_buzz" } })
	if not C.hand(G, "phoneCot", { obj = 1 }) then
		return
	end
	C.text(G, "H1_U11")
	C.text(G, "H1_U12")
	if C.van(G, "h1_van") then
		G.play({ { "next" } })
	end
end
return C.part(1, { place = "EVENING", start = "H1_phone", beats = { H1_phone = phone } })
