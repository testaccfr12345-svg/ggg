-- THE HIT, visit H6: the ride out of the black, the nut on the sign, what Elena has to say, the last picture. Then the end page, and the shop stays open (beat `after`).
local C = require(script.Parent.H_Common)

local function open(G)
	C.open(G, 6, "h6_dawn")
	C.flags(G, { "herThings", "lampHers", "stoolGiven", "phoneInVise", "viseShut", "ladder", "wrenchThere", "salLight", "salBlinds" })
end
local function nut(G)
	open(G)
	C.flags(G, { "wrenchTape", "cross", "van" })
	G.play({ { "flag", "shutter", false }, { "flag", "nutOnSign", false }, { "checkpoint", "NUT" }, { "music", "PLACE" } })
	C.scene(G, "h6_ride") -- no picture, only sound and words
	G.play({ { "place", "NUT", cut = true } })
	C.man(G, "ROSA", "VanSeat", "drive")
	G.play({ { "fade", "in", 1.5 }, { "caption", "day_h6" } })
	C.scene(G, "h6_sign", { hands = {
		{ "wrench", obj = 18, before = function() G.play({ { "clear", "friends" }, { "vehicle", "Van", "van_out" } }) end, after = function() G.play({ { "flag", "wrenchTape", false }, { "sound", "tape_peel" } }) end },
		{ "nut" },
		{ "bolt", after = function() G.play({ { "flag", "nutOnSign" }, { "music", "SILENCE" } }) end },
		{ "shutter", obj = 19, done = function() return G.flags.shutter end },
	} })
	G.play({ { "go", "H6_say" } })
end
local function say(G)
	G.play({ { "checkpoint", "SAY" }, { "flag", "photo4OnBench" }, { "flag", "photo4Pinned", false }, { "flag", "newsHung", false }, { "flag", "newsElena", false }, { "music", "SILENCE" } })
	C.man(G, "ELENA", "ElenaStool", "sit_chair")
	C.scene(G, "h6_say", { hands = {
		{ "shutterDown", obj = 19, after = function() G.play({ { "flag", "shutter", false } }) end },
		{ "seat", after = function() G.play({ { "objective", false }, { "place", "SeatYou" }, { "peace", "on", pace = 0.01 } }) end },
		{ "light", after = function() G.play({ { "flag", "lamp", false }, { "flag", "lampHers", false } }) end },
	}, with = { -- her body says it with her (the acts of the script)
		H6_ELENA_02 = function() G.play({ { "order", "ELENA", "look", "free" }, { "order", "ELENA", "act", "put_down" } }) end,
		H6_ELENA_03 = function() G.play({ { "order", "ELENA", "act", "shake_head" }, { "wait", 0.8 } }) end,
		H6_ELENA_04 = function() G.play({ { "order", "ELENA", "look", "you" }, { "wait", 0.6 } }) end,
		H6_ELENA_05 = function() G.play({ { "order", "ELENA", "act", "point" } }) end,
		H6_ELENA_06 = function() C.flags(G, { "newsTurned" }) end,
	} })
	G.play({ { "fade", "out", 0.2 }, { "flag", "lamp" }, { "flag", "lampHers" }, { "flag", "van", false }, { "clear", "friends" } })
	G.play({ { "scene", "h6_curb", wait = true }, { "fade", "out", 0 }, { "caption", "chapter2" }, { "card", "chapter2" }, { "wait", 4 } })
	G.play({ { "fact", "chapterDone" }, { "finish" } })
end
local function after(G)
	open(G)
	C.flags(G, { "dentedYours", "dentedHers", "photo5", "photo4OnBench" })
	C.flags(G, { "shutter", "newsHung", "newsElena", "photo4Pinned" }, false)
	local six = C.found("M6:photo6")
	if six then
		C.flags(G, { "photo6" })
	end
	G.play({ { "checkpoint", "AFTER" }, { "place", "AFTER", cut = true }, { "peace", "on", pace = 9 }, { "music", "PLACE" }, { "objective", false }, { "fade", "in", 1.5 } })
	-- everything that is left is free: each word waits on its own
	local function free(id, flag, more)
		G.play({ { "flag", "on_" .. id } })
		task.spawn(function()
			while G.beat == "after" and not G.my["u_" .. id] do
				task.wait(0.2)
			end
			if G.beat == "after" then
				G.play({ { "flag", "on_" .. id, false }, { "flag", flag } })
				if more then
					more()
				end
			end
		end)
	end
	G.play({ { "flag", "photo4OnBench" } })
	local nails = 0
	local all = six and C.photo1()
	local function nail()
		nails += 1
		if nails == 3 and all then
			free("write", "crooked", function() G.play({ { "scene", "h_crooked" } }) end)
		end
	end
	free("nail4", "photo4", function() G.play({ { "flag", "photo4OnBench", false } }) nail() end)
	free("nail5", "photo5", nail)
	if six then
		free("nail6", "photo6", nail)
	end
	free("wrenchWall", "wrenchHung", function() G.play({ { "flag", "wrenchThere", false }, { "flag", "pistolOnBench" }, { "flag", "gun_USP", false }, { "caption", "wrench" } }) end)
end
local part = C.part(6, { place = "NUT", start = "H6_start", after = "H6", beats = {
	H6_start = function(G)
		G.play({ { "go", G.facts.chapterDone and "after" or "H6_nut" } })
	end,
	H6_nut = nut, H6_say = say, after = after,
} })
return part
