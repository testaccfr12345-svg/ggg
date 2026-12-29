-- M4 THE TRAP?: men, marks, uses, choices and numbers for the director. Words come out of M4_Words (made from the script), places out of Map_M4, Map_M4b, Map_Church (folders Marks, Areas, Uses).
local W = require(script.Parent.M4_Words)

W.lines.M4_ELENA_01.name = "UNKNOWN" -- she has not said her name yet
local hints = table.clone(W.hints)
hints.bridge = W.hints.ride -- the bridge is a beat of its own: he comes back there

local function hired(who, mark, voice, model, more) -- a man of the garage
	local m = more or {}
	m.kind, m.mark, m.voice, m.model, m.map = m.kind or "Gunman", mark, voice, model, "Map_M4"
	m.group = m.group or "six"
	return m
end
return {
	bottom = -30,
	lines = W.lines, phone = W.phone, objectives = W.objectives, captions = W.captions, hints = hints, papers = W.papers,
	choices = { send = { "SEND" }, coin = { "COIN" }, folder = { "TAKE" }, open = { "OPEN" } },

	men = {
		-- people of the story live on three maps: they are born anywhere and put on their mark by the beat
		ROSA = { kind = "Actor", at = { 0, -60, 0 } },
		ELENA = { kind = "Actor", at = { 0, -60, 0 } },
		VARGO = { kind = "Actor", mark = "BlackCarRear", map = "Map_M4" },
		SPY = { kind = "Actor", mark = "StairFoot", map = "Map_M4" },
		BODYGUARD = { kind = "Actor", at = { 0, -60, 0 } },
		-- the six. The fan is loud: they hear steps only from near
		M4_1 = hired("M4_1", "Pillar9", "V2", "GUARD_A", { k = 0.45, hearWalk = 6, hearRun = 15 }),
		M4_2 = hired("M4_2", "Pillar12", "V5", "GUARD_B", { k = 0.55, hearWalk = 6, hearRun = 15 }),
		M4_3 = hired("M4_3", "LaneLeft", "V3", "GUARD_C"),
		M4_4 = hired("M4_4", "LaneRight", "V1", "GUARD_A"),
		M4_5 = hired("M4_5", "Pillar14", "V6", nil, { kind = "Soldier" }),
		M4_6 = hired("M4_6", "Pillar15", "V4", nil, { kind = "Soldier" }),
		-- the second wave, behind the stair door
		M4_7 = hired("M4_7", "FuseBox", "V8", nil, { kind = "Soldier", group = "rows" }),
		M4_8 = hired("M4_8", "StairDoor1", "V4", nil, { kind = "Soldier", group = "rows" }),
		M4_9 = hired("M4_9", "StairDoor3", "V3", nil, { kind = "Soldier", group = "rows" }),
		M4_10 = hired("M4_10", "StairDoor2", "V6", nil, { kind = "Soldier", group = "rows" }),
		M4_11 = hired("M4_11", "StairDoor", "V7", nil, { kind = "Heavy", group = "rows" }),
	},
	marks = {
		TalkA = { 14, 0, 47, 17, 53 }, TalkB = { 17, 0, 53, 14, 47 }, -- where the two look for their places
		Beam2 = { -18, 1.4, 89.1, -18, 0 }, Beam5 = { 18, 1.4, 19.9, 18, 100 }, Beam8 = { -33.4, 1.4, 19.9, -33.4, 100 }, Beam11 = { 7.9, 1.4, 88, 60, 88 }, -- both headlamps of the four cars, and where they shine
		Row1A = { 31, 0, 36, 0, 36 }, Row2A = { 18, 0, 32, -18, 40 }, Row2B = { 24, 0, 78, -18, 78 }, Row3A = { 6, 0, 32, -18, 50 }, Row3B = { 6, 0, 64, -18, 64 }, -- the dark comes nearer, and they with it
		-- the four flashes: M4_1 = A .. M4_6 = F
		A1 = { -16, 0, 30, -13, 98 }, A2 = { -15, 0, 48, -13, 98 }, A3 = { -15, 0, 64, -13, 98 }, A4 = { -15.5, 0, 79, -13, 98 },
		B1 = { 12.2, 0, 81.5, -13, 98 }, B2 = { 5, 0, 81.5, -13, 98 }, B3 = { -2, 0, 81.5, -13, 98 }, B4 = { -7, 0, 81.5, -13, 98 },
		C1 = { -31, 0, 58, -13, 98 }, C2 = { -24, 0, 64, -13, 98 }, C3 = { -21, 0, 70, -13, 98 }, C4 = { -19.5, 0, 76, -13, 98 },
		D1 = { 18, 0, 55, -13, 98 }, D2 = { 10, 0, 60, -13, 98 }, D3 = { 2, 0, 64, -13, 98 }, D4 = { -5, 0, 66, -13, 98 },
		E1 = { 24, 0, 44, -13, 98 }, E2 = { 12, 0, 46, -13, 98 }, E3 = { 2, 0, 48, -13, 98 }, E4 = { -6, 0, 54, -13, 98 },
		F1 = { 24, 0, 71, -13, 98 }, F2 = { 17, 0, 76, -13, 98 }, F3 = { 13, 0, 79, -13, 98 }, F4 = { 11, 0, 81, -13, 98 },
		FlashLook = { 10, 0, 65, 10, 0 },
		GunLies = { -18, 0, 40, -18, 0 },
	},
	targets = { "CapUse", nil, "VanJump", nil },
	uses = {
		cap = { need = "car_open" }, wait = { need = "waiting", again = true }, van = { need = "kick", again = true },
		shotgun2 = { at = { -18, 0.6, 40 }, verb = "TAKE", label = "SHOTGUN", reach = 7, need = "gunLies" }, -- the one he left lying, on his way to the van
		doors = { beats = { "signal" }, map = "Map_M4b" }, -- not while he shoots out of them
		capfloor = { need = "capfloor", gone = "capHand", map = "Map_M4b" }, -- it has slid out of his jacket: only then the word stands there
	},
	loot = { shotgun = { who = "M4_11", thing = "Shotgun", verb = "TAKE", label = "SHOTGUN", side = "right", away = 2, at = { 4, 0.1, 60 }, gone = "shotgun" } },

	-- the key
	key = { again = 12, dark = 12, lit = 3, uses = 2, reach = 75, half = 24 }, -- seconds between two presses, the same when its lamps are gone (then it only honks and blinks), how long it blinds, how often one car can
	cars = { [2] = "HerCar", [5] = "Car5", [8] = "Car8", [11] = "Car11" },
	blink = { n = 4, on = 0.34, off = 0.26 }, -- orange: client draws it, server moves the men in the dark between two
	-- seconds of the second wave: row1, row2, the big man, row3, row4, two honks, the van. told = Rosa knew and comes 45 s earlier
	rows = { calm = { 2, 20, 30, 40, 60, 70, 78 }, told = { 2, 10, 12, 18, 26, 28, 35 } },
	hold = 80,
}
