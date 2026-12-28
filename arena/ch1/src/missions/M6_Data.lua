-- THE HIT, Mission 6 VARGO: men, rounds and what the map does not know. Words come from M6_Words, places from the map (maps/Map_M6/README.md): only names of marks stand here.
local W = require(script.Parent.M6_Words)

local choices = {} -- the words of his hands stand in the scenes of the script
for _, scene in pairs(W.scenes) do
	for _, e in ipairs(scene.order) do
		if e.choice then
			local list = {}
			for i, o in ipairs(e.options) do
				list[i] = o.text
			end
			choices[e.choice] = list
		end
	end
end
choices.tap_there = { choices.tap_there[1] } -- the second one is his silence, that is no button

local function round(prefix, order, from, to, what) -- marks of the map as a round
	local list = {}
	for i, n in ipairs(order) do
		list[i] = { mark = prefix .. n, from = from, to = to, ["do"] = what or "look" }
	end
	return list
end
local function on(kind, group, more)
	local man = { kind = kind, group = group }
	for k, v in pairs(more or {}) do
		man[k] = v
	end
	return man
end
local ROOF = { gun = "AKM", sees = 240, post = 9, skill = 0.3 } -- he sees the fire of your rifle over the road, and stays up there
local HOME = { "GUARD_B", "GUARD_A", "GUARD_C", "GUARD_A", "GUARD_B", "GUARD_C" }

local men = {
	ROSA = on("Actor", "friends", { mark = "RosaVan" }),
	NUEVO = on("Actor", "friends", { mark = "KITCHEN" }),
	-- 6.1: the two of the first bag come to the van. The same two names inside the house (no bag) are M6_6G and M6_9S
	M6_6 = on("Actor", "home", { mark = "RosaVan", body = "GUARD_B" }), M6_9 = on("Actor", "home", { mark = "RosaVan", body = "GUARD_A" }),
	-- 6.2
	M6_1 = on("Soldier", "roof", ROOF), M6_2 = on("Soldier", "roof", ROOF), M6_3 = on("Soldier", "roof", ROOF), M6_4 = on("Soldier", "roof", ROOF),
	-- 6.3
	M6_5 = on("Gunman", "garden", { gun = "USP", model = "GUARD_C", light = true }),
	M6_6G = on("Gunman", "garden", { gun = "USP", model = "GUARD_B", light = true, mark = "M6_6" }),
	M6_16 = on("Soldier", "garden", { gun = "AKM", mark = "M6_5S", post = 7 }),
	-- 6.5
	M6_7 = on("Soldier", "pair", { gun = "USP", light = true, mark = "HallA3", k = 0.7, skill = 0.5 }), M6_8 = on("Soldier", "pair", { gun = "USP", light = true, k = 0.7, skill = 0.5 }),
	M6_9S = on("Soldier", "hall", { gun = "USP", light = true, mark = "M6_9", k = 0.7, skill = 0.5 }), M6_10 = on("Heavy", "hall", { gun = "R870", skill = 0.7 }),
	-- 6.6
	M6_11 = on("Soldier", "floor", { gun = "AKM" }), M6_12 = on("Soldier", "floor2", { gun = "AKM" }), M6_13 = on("Soldier", "floor2", { gun = "AKM", light = true }),
	-- 6.7
	BODYGUARD = on("Bodyguard", "long", { area = "LONGROOM", lamps = { "L1", "L2", "L3", "L4" }, places = { "Dark1", "Dark2", "Dark3", "Dark4", "Dark5", "Dark6" } }),
	-- 6.8
	VARGO = on("Boss", "vargo", { places = { "Stand1", "Stand2", "Stand3", "Stand4", "Stand5" }, last = "VargoBalcony" }),
	M6_14 = on("Soldier", "lights", { gun = "AKM", light = true }), M6_15 = on("Soldier", "lights", { gun = "AKM", light = true }),
}
for i, body in ipairs(HOME) do -- who has not been paid walks home over the bridge, two for every bag
	men["HOME" .. i] = on("Actor", "home", { mark = "HomeA" .. i, body = body })
end

return {
	men = men,
	loops = {
		M6_1 = round("RoofA", { 1, 4 }, 9, 14), M6_2 = round("RoofB", { 1, 2 }, 9, 14), M6_3 = round("RoofB", { 3, 1 }, 3, 3), M6_4 = round("RoofD", { 1, 3 }, 6, 10),
		M6_5 = round("GardenA", { 1, 2, 3, 4, 5 }, 2, 5), M6_6G = round("GardenB", { 1, 2, 3, 4, 5 }, 2, 5),
		M6_7 = round("HallA", { 3, 4, 5, 6, 1, 2 }, 2.5, 5), M6_8 = round("HallB", { 1, 2, 3, 4 }, 1.5, 4), M6_9S = round("HallC", { 1, 2, 3, 4 }, 2, 5),
		M6_13 = round("FloorA", { 1, 2, 3 }, 2, 5),
	},
	checkpoints = { { name = "HILL" }, { name = "GARDEN" }, { name = "KITCHEN" }, { name = "SWITCH" }, { name = "CARDS" }, { name = "LAMPS" }, { name = "STUDY" } },
	choices = choices,
	targets = { "Sniper", "NUEVO", "SWITCH", "STUDY" },
	looks = { -- captions of what he really looks at
		clock = { mark = "SeeClock", reach = 22, cone = 9, hold = 0.6 }, frames = { mark = "SeeFrames", reach = 16, cone = 12, hold = 0.6 },
		bed = { mark = "SeeBed", reach = 16, cone = 12, hold = 0.6 }, hat = { mark = "SeeHat", reach = 40, cone = 8, hold = 0.5 },
	},
	uses = { -- wins over the part in the map
		van = { verb = choices.take_photo[1], photo = "photo5", need = "photoOut", reach = 9, beats = { "hill" } },
		rifle = { need = "briefed", beats = { "hill" } },
		kitchen = { verb = "UNLOCK", hold = 0.8, need = "kitchenKey,nuevoDead", beats = { "door" } },
		cellar = { need = "kitchenOpen", beats = { "door", "switch" } },
		switch = { verb = choices.hold_switch[1], beats = { "switch" } },
		leverL = { beats = {} }, leverR = { beats = {} },
		S1 = { paper = "sheet" }, S2 = { paper = "slip", reach = 9 }, -- behind the bed
		cards = { paper = "cards", again = true, beats = { "cards" } },
		photo6 = { photo = "photo6", need = false, beats = { "cards" } },
		longdoor = { beats = { "cards" } },
		studydoor = { need = "lamp1,lamp2,lamp3,lamp4,guardDown", beats = { "lamps" } },
		lamp1 = { again = true, need = "!lamp1", beats = { "lamps" } }, lamp2 = { again = true, need = "!lamp2", beats = { "lamps" } },
		lamp3 = { again = true, need = "!lamp3", beats = { "lamps" } }, lamp4 = { again = true, need = "!lamp4", beats = { "lamps" } },
		hand = { verb = choices.hold_out[1], need = "nutOut", beats = { "friday" } },
		phone = { verb = choices.answer[1], need = "rings", beats = { "friday" } },
	},
	loot = { key = { who = "M6_16", thing = "Keys", verb = "TAKE", label = "KEY", side = "left", away = 2, gone = "kitchenKey" } },
}
