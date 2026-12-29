-- THE HIT, visit H2: salt on the floor, the pictures, light off; Sal and his broom, the van. Then M3.
local C = require(script.Parent.H_Common)

local function salt(G)
	C.open(G, 2, "h2_night")
	C.flags(G, { "case", "canSpare" })
	C.flags(G, { "tape2", "pictures1" }, false)
	G.play({ { "flag", "shutter", false }, { "flag", "lamp", false }, { "checkpoint", "SALT" }, { "place", "ShutterIn", cut = true }, { "music", "SILENCE" }, { "fade", "in", 1.5 }, { "caption", "day_h2a" } })
	C.scene(G, "h2_case", { hands = {
		{ "lamp", done = function() return G.flags.lamp end, after = function() G.play({ { "music", "QUIET" }, { "caption", "case" } }) end },
		{ "phone" },
		{ "canDoor", obj = 20, before = function() -- first the can from the bench
			C.hand(G, "canTake", { obj = 22 })
			G.play({ { "flag", "canSpare", false } })
		end, after = function() G.play({ { "flag", "canSpare", false }, { "flag", "canAtDoor" } }) end },
	} })
	C.scene(G, "h2_twenty", { hands = {
		{ "pictures", obj = 6, after = function()
			for i = 1, 4 do
				G.play({ { "flag", "pictures" .. i }, { "sound", "paper_take" } })
				G.wait(0.5 - 0.08 * i)
			end
		end },
		{ "tito" },
		{ "lamp", obj = 7, done = function() return not G.flags.lamp end, after = function() G.play({ { "music", "SILENCE" }, { "flag", "on_slat" } }) end },
		{ "cot" },
	} })
	G.play({ { "objective", false }, { "fade", "out", 1.5 }, { "wait", 1.5 }, { "go", "H2_broom" } })
end
local function broom(G)
	G.play({ { "fade", "out", 0 }, { "flag", "time", "h2_morning" }, { "flag", "on_slat", false }, { "flag", "tool2" }, { "flag", "salBlinds" }, { "flag", "salCup" }, { "flag", "shutter", false },
		{ "checkpoint", "BROOM" }, { "place", "BROOM", cut = true }, { "music", "PLACE" } })
	C.man(G, "SAL", "SalCurb")
	G.play({ { "sound", "broom", "SalCurb" }, { "fade", "in", 1.2 }, { "caption", "day_h2b" } })
	C.hand(G, "shutter", { obj = 21, done = function() return G.flags.shutter end })
	C.scene(G, "h2_broom", { near = "CurbYou", with = { H2_SAL_04 = function() G.play({ { "walk", "SAL", "SalCurb2" } }) end } })
	G.play({ { "flag", "salDoor" }, { "walk", "SAL", "SalDoorIn" } })
	C.text(G, "H2_U03")
	C.hand(G, "case", { obj = 4, after = false })
	G.play({ { "flag", "case", false } })
	C.scene(G, "h2_tape", { from = 2, hands = {
		{ "tape", obj = 4, after = function() C.flags(G, { "tape2" }) end },
		{ "tool", after = function() G.play({ { "flag", "tool2", false }, { "caption", "tool_strap" } }) end },
	} })
	if C.van(G, "h2_van") then
		G.play({ { "next" } })
	end
end
local part = C.part(2, { place = "SALT", start = "H2_salt", beats = { H2_salt = salt, H2_broom = broom } })
part.on["use:slat"] = { function(G)
	G.play({ { "flag", "spyPhone" }, { "wait", 1 }, { "flag", "spyPhone", false } })
end }
return part
