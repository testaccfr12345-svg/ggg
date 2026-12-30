-- THE HIT, the visits: the end of the chapter in his own eyes, in two parts: between them he gives Rosa the gold gun. Rosa's acting is a recording (CutData2, film/lab/payback.py).
return {
	h6_end1 = {
		mode = "eyes", stand = "EndYou", free = { 40, 20 }, skip = false, stay = true,
		cast = { ELENA = { at = "EndElena0", pose = "stand", mood = "calm" }, ROSA = { at = "EndRosa", pose = "stand", mood = "calm" } },
		{ "flag", "van", true }, { "black", 1, 0 }, { "walk", "ELENA", { "EndElenaB", "EndElena1" }, "fast" }, { "lead", "ELENA", secs = 0.1, hold = 4.6 }, { "black", 0, 1.2 },
		{ "wait", 2.1 }, { "look", "ELENA", "you" }, { "turn", "ELENA", "you" }, { "act", "ELENA", "hand_chest", 1.6, late = 0.3 },
		{ "line", "H6_ELENA_10" }, { "line", "H6_YOU_05" }, { "act", "ELENA", "nod_slow", 1.4 }, { "line", "H6_ELENA_11" },
		{ "look", "ELENA", false }, { "walk", "ELENA", "EndElena2", "calm" }, { "lead", "ELENA", secs = 0.6, hold = 1 }, { "wait", 1.6 },
		{ "lead", "ROSA", secs = 0.9, hold = 1.4 }, { "look", "ROSA", "you" }, { "line", "H6_ROSA_04" }, { "sound", "car_doors", "EndElena2" }, { "act", "ROSA", "hand_over", 1.6 },
	},
	h6_end2 = {
		mode = "eyes", stand = "EndYou", free = { 30, 16 }, skip = false,
		cast = { ROSA = { at = "EndRosa", pose = "stand", mood = "calm", hold = "pistol" } },
		{ "flag", "van", true }, { "lead", "ROSA", secs = 0.4, hold = 2 }, { "clip", "ROSA", "BETRAY", now = true }, { "wait", 3.4 },
		{ "line", "H6_ROSA_05" }, { "line", "H6_ROSA_06" }, { "line", "H6_YOU_06" }, { "line", "H6_ROSA_07" }, { "line", "H6_ROSA_08" },
		{ "sound", "bang_door", "EndElena2" }, { "lead", { "EndElena2", 0, 4, 2 }, secs = 0.35, hold = 0.9 }, { "line", "H6_ELENA_12", at = "EndElena2" }, { "lead", "ROSA", secs = 0.4, hold = 1 }, { "line", "H6_YOU_07" }, { "line", "H6_ROSA_09" }, { "line", "H6_ROSA_10" },
		{ "clip", "ROSA", false }, { "look", "ROSA", false }, { "walk", "ROSA", { "EndRosa2" }, "calm" }, { "wait", 2.2 }, { "sound", "car_door_shut", "VanDoor" },
	},
}
