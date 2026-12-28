-- THE HIT, visit H1: the cart comes home, the wall, sleep first; midnight, the van. Then M2.
local C = require(script.Parent.H_Common)

local function cart(G)
	C.open(G, 1, "h1_morning")
	C.flags(G, { "tool1" }, false)
	G.play({ { "checkpoint", "CART" }, { "flag", "shutter" }, { "music", "PLACE" }, { "fade", "in", 1.5 }, { "caption", "day_h1a" } })
	C.scene(G, "h1_cart", { hands = { { "cart", obj = 1, done = function() return G.flags.cartIn end } } })
	C.scene(G, "h1_wall", { hands = {
		{ "order", obj = 2, after = function() C.flags(G, { "orderHung" }) end },
		{ "news", after = function() C.flags(G, { "newsHung" }) end },
		{ "calendar", after = function() C.flags(G, { "calendarHung" }) G.play({ { "mark", Vector3.new(25.6, 5.4, -65.9), 2 } }) end },
		{ "gun_USP", done = function() return G.flags.gun_USP end },
	} })
	if C.scene(G, "h1_answer", { hands = { { "phone", obj = 3 }, { "cot", obj = 3 } } }) then
		G.play({ { "objective", false }, { "fade", "out", 1.5 }, { "wait", 1.5 }, { "go", "H1_honk" } })
	end
end
local function honk(G)
	G.play({ { "fade", "out", 0 }, { "flag", "time", "h1_evening" }, { "flag", "shutter", false }, { "flag", "tool1" }, { "flag", "phoneAtCot" }, { "flag", "salLight" }, { "flag", "salBlinds" }, { "flag", "salCup" },
		{ "checkpoint", "EVENING" }, { "place", "EVENING", cut = true }, { "music", "PLACE" } })
	C.man(G, "SPY", "DinerWindow", "sit_chair")
	G.play({ { "fade", "in", 1.2 }, { "caption", "day_h1b" }, { "sound", "phone_buzz" } })
	if not C.hand(G, "phoneCot") then
		return
	end
	C.text(G, "H1_U02")
	C.text(G, "H1_U03")
	C.text(G, G.facts.memoRan and "H1_U05" or "H1_U04")
	C.scene(G, "h1_tape", { hands = {
		{ "tool", obj = 4, after = function() G.play({ { "flag", "tool1", false }, { "caption", "tool_cutters" } }) end },
		{ "tape", after = function() C.flags(G, { "tape1" }) end },
	} })
	if C.van(G, "h1_van") then
		G.play({ { "next" } })
	end
end
return C.part(1, { place = "CART", start = "H1_cart", beats = { H1_cart = cart, H1_honk = honk } })
