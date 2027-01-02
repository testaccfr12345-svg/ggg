-- LAB: example scenes, every word of Stage once. How to write them: head of ReplicatedStorage.Stage and film/README.md. Look at one without playing: python3 film/tools/preview.py scene labscene out.mp4 --map Map_LabB
return {
	-- a film scene: two people talk in a room. Nobody types a time for the pictures: a shot stays as long as the words in it
	labscene = {
		cast = {
			YOU = { at = "Church", pose = "stand", mood = "tired" },
			PRIEST = { at = "Ana2", body = "VARGO", pose = "hands_table", mood = "cold" },
		},
		side = 1,
		air = { Ambient = Color3.fromRGB(46, 48, 58), OutdoorAmbient = Color3.fromRGB(60, 64, 76), Brightness = 0.4, ExposureCompensation = 0 },
		lamps = {
			{ name = "key", kind = "spot", at = { "PRIEST", 3, 7.5, -3 }, to = "PRIEST", color = Color3.fromRGB(255, 206, 150), bright = 6, range = 18, angle = 70, shadow = true },
			{ name = "rim", kind = "point", at = { "YOU", -2, 6, 2.5 }, color = Color3.fromRGB(150, 175, 235), bright = 2, range = 9 },
		},
		{ "black", 1, 0 },
		{ "shot", two = { "YOU", "PRIEST" }, push = 0.12, hand = 0.1 },
		{ "black", 0, 0.6, wait = false },
		{ "walk", "YOU", { "PRIEST", 0, 0, -4.2 }, "tired" }, -- a place seen from him: 4.2 studs in front
		{ "look", "PRIEST", "YOU" },
		{ "wait", 1.4 },
		{ "shot", close = "PRIEST" },
		{ "act", "PRIEST", "nod", 0.8, late = 0.3 },
		{ "line", "P1" },
		{ "wait", 0.3 },
		{ "shot", over = { "PRIEST", "YOU" } },
		{ "look", "YOU", "PRIEST" },
		{ "line", "Y1", over = 0.2 }, -- the next picture cuts into the end of his words
		{ "shot", half = "PRIEST" },
		{ "hold", "PRIEST", "phone" },
		{ "act", "PRIEST", "talk", 1.2, look = "YOU", late = 0.2 },
		{ "sound", "phone_buzz", "PRIEST", 0.6 },
		{ "line", "A1" },
		{ "shot", { "PRIEST", 2.6, 1.2, -6 }, { "PRIEST", 0, 3.4, 0 }, lens = 38, move = { { "PRIEST", 1.4, 2.2, -5 }, "PRIEST", lens = 30 } }, -- goes on until the next shot
		{ "lamp", "key", 2, 0.8 },
		{ "mood", "PRIEST", "angry" },
		{ "line", "A2" },
		{ "turn", "PRIEST", { 0, 4, -10 } },
		{ "wait", 0.8 },
		{ "black", 1, 0.5 },
	},
	-- his own eyes: he stands still, may look around a little, and is led to what counts
	labeyes = {
		mode = "eyes",
		cast = { ANA = { at = "Ana2", body = "ELENA", mood = "calm" } },
		{ "lead", "ANA", secs = 0.8, hold = 1 },
		{ "look", "ANA", "you" },
		{ "line", "B1" },
		{ "walk", "ANA", "Church", "calm", wait = true },
		{ "act", "ANA", "point", 1.2 },
		{ "line", "B2" },
		{ "shake", 1.5, 0.5 },
		{ "wait", 0.6 },
	},
	-- nothing is taken from him: people act while he walks around them
	labfree = {
		mode = "free",
		cast = { ANA = { at = "Ana2", body = "ELENA" }, TOM = { at = "Church", body = "VARGO" } },
		{ "look", "ANA", "TOM" },
		{ "look", "TOM", "ANA" },
		{ "line", "A2" },
		{ "line", "B3" },
		{ "walk", "ANA", "Church", "fast" },
		{ "wait", 1 },
	},
}
