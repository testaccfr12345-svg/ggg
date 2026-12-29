-- THE HIT, visit H5: the envelopes, her phone in the vise, Sal's counter, the food, the van. Then M6.
local C = require(script.Parent.H_Common)

local function bags(G)
	return math.clamp(tonumber(G.facts.bags) or 1, 1, 3)
end
local function names(G)
	C.open(G, 5, "h5_afternoon")
	C.flags(G, { "herThings", "stoolGiven", "ladder", "wrenchThere", "wrenchTape", "money", G.facts.saidOne and "eightDrawer" or "eightLaptop" })
	for i = 1, bags(G) do
		C.flags(G, { "names" .. i })
	end
	G.play({ { "flag", "shutter" }, { "checkpoint", "NAMES" }, { "music", "PLACE" } })
	C.man(G, "ELENA", "ElenaBench")
	C.man(G, "ROSA", "RosaSill")
	G.play({ { "fade", "in", 1.5 }, { "caption", "day_h5" } })
	local function pay(id, flag)
		return { id, obj = 14, after = function() G.play({ { "flag", "paid_" .. string.sub(id, 5) }, { "flag", flag }, { "sound", "paper_take" } }) end }
	end
	C.scene(G, "h5_names", { near = "BenchYou", hands = { pay("pay_shoe", "env_shoe"), bags(G) > 1 and pay("pay_laundry", "env_laundry"), pay("pay_sal", "env_sal") },
		with = { H5_ROSA_01 = function() G.play({ { "walk", "ELENA", "ElenaOut1", wait = true } }) end } })
	G.play({ { "objective", false }, { "walk", "ELENA", "ElenaRadio", wait = true, limit = 8 }, { "walk", "ELENA", "ElenaOut3", wait = true, limit = 6 }, { "clear", "friends" }, { "flag", "money", false }, { "flag", "herPhone" } })
	G.play({ { "sound", "car_doors" }, { "go", "H5_vise" } })
end
local function vise(G)
	G.play({ { "checkpoint", "VISE" }, { "music", "SILENCE" } })
	G.play({ { "caption", G.facts.saidOne and "eight_drawer" or "eight_laptop" } })
	if G.facts.saidOne then
		G.play({ { "flag", "on_drawer" } }) -- free: the drawer of the bench
	end
	C.scene(G, "h5_vise", { hands = {
		{ "vise", obj = 15, after = function() G.play({ { "flag", "phoneInVise" }, { "scene", "h_unsent" } }) end },
		{ "vise", after = function() G.play({ { "flag", "viseShut" }, { "sound", "phone_dead" } }) end },
		{ "photo4pin", after = function() G.play({ { "flag", "photo4Pinned" }, { "photo", "photo4" } }) end },
	} })
	G.play({ { "go", "H5_counter" } })
end
local function counter(G)
	G.play({ { "flag", "time", "h5_dusk" }, { "flag", "cross" }, { "flag", "salLight" }, { "flag", "salClosed" }, { "flag", "salVisit" }, { "flag", "shutter", false }, { "checkpoint", "COUNTER" }, { "music", "QUIET" } })
	C.man(G, "SAL", "SalCounter")
	C.hand(G, "shutter", { obj = 16, done = function() return G.flags.shutter end })
	C.hand(G, "salDoor", { obj = 16 })
	G.play({ { "flag", "salDoor" }, { "sound", "door_open", "SalDoorOut" } })
	C.scene(G, "h5_counter", { near = "CounterYou", hands = {
		{ "envelope", after = function() G.play({ { "flag", "envelopeDown" } }) end },
		{ "bag", obj = 17, after = function() G.play({ { "flag", "bagPacked", false }, { "fact", "salPaid" } }) end },
	}, with = { H5_SAL_07 = function() C.flags(G, { "cansOut" }) end, H5_SAL_09 = function() G.play({ { "flag", "cansOut", false }, { "flag", "bagPacked" } }) end } })
	G.play({ { "go", "H5_bag" } })
end
local function bag(G)
	G.play({ { "checkpoint", "BAG" }, { "flag", "bagPacked", false }, { "flag", "tool5" }, { "flag", "salBlinds" }, { "flag", "salClosed", false }, { "flag", "lamp" }, { "flag", "shutter", false }, { "music", "PLACE" },
		{ "rain", 0.7 }, { "body", "OneHand", true }, { "clear", "friends" }, { "clear", "street" } })
	C.man(G, "SAL", "SalBlinds")
	C.man(G, "ELENA", "ElenaVise")
	local open = function() return G.flags.shutter end
	C.scene(G, "h5_bag", { hands = {
		{ "shutter", obj = 17, done = open },
		{ "bagDown", after = function() G.play({ { "body", "OneHand", false }, { "flag", "bagOnBench" } }) end },
		{ "food", after = function() C.flags(G, { "foodGiven", "dentedYours", "dentedHers" }) end },
		{ "tape", obj = 4, after = function() G.play({ { "flag", "tape5" }, { "flag", "tool5", false }, { "caption", "tool_pliers" }, { "flag", "shutter", false } }) end },
		{ "shutter", obj = 21, done = open },
	}, with = { H5_ELENA_09 = function() G.play({ { "caption", "day_h5b" } }) end } })
	if C.van(G, "h5_van") then
		G.play({ { "next" } })
	end
end
local part = C.part(5, { place = "NAMES", start = "H5_names", beats = { H5_names = names, H5_vise = vise, H5_counter = counter, H5_bag = bag } })
part.on["use:drawer"] = { function(G)
	G.play({ { "flag", "drawerOpen" }, { "flag", "on_drawer", false }, { "sound", "prop_wood" } })
end }
return part
