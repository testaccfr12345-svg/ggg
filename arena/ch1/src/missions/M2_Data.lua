-- M2 HIS GUNS: men, rounds, uses and numbers for the director. Words come out of M2_Words (made from the script), places out of Map_M2 (folders Marks, Areas, Uses).
local W = require(script.Parent.M2_Words)

-- a line with fx goes to no body: only radio and phone stay so. What your brother says is in your head
for _, l in pairs(W.lines) do
	if l.fx ~= "radio" and l.fx ~= "phone" then
		l.fx = l.who == "MARCO" and "head" or nil
	end
end
W.lines.M2_CONTA_01.name = "MAN" -- nobody has said his name yet

local hints = table.clone(W.hints) -- one of them at its moment: { "hint", "salt1" }
for beat, list in pairs(W.hints) do
	for i, words in ipairs(list) do
		hints[beat .. i] = { words }
	end
end

local function hall(mark, voice, more)
	local m = more or {}
	m.dmg = m.dmg or 11 -- in here he has to stay unseen: whoever is caught is down in two seconds (user, 2026-12-29)
	m.kind, m.group, m.mark, m.voice = m.kind or "Soldier", m.group or "hall", mark, voice
	m.sees, m.k, m.walk = m.sees or 26, m.k or 0.6, m.walk or 2 -- they drag their feet when something is odd. night shift among their own crates: awake, but not looking for anybody. In the dark a few stacks away is nothing to them
	return m
end
local function quay(mark, voice, group)
	return { kind = "Soldier", group = group or "quay", mark = mark, voice = voice }
end

local function round(list) -- { mark, seconds there }
	local out = {}
	for _, e in ipairs(list) do
		table.insert(out, { mark = e[1], from = e[2] or 0, to = e[2] or 0, ["do"] = "stand", speed = 3 })
	end
	return out
end

return {
	lines = W.lines, phone = W.phone, objectives = W.objectives, captions = W.captions, hints = hints, papers = W.papers,
	names = { M2_1 = "MAN", M2_2 = "MAN", M2_3 = "MAN", M2_4 = "MAN", M2_5 = "MAN", M2_6 = "MAN", M2_7 = "MAN", M2_8 = "MAN", CONTA = "MAN", NEPHEW = "GUARD", ROSA = "ROSA", GOYO = "GOYO", MARCO = "" },
	choices = {},
	checkpoints = { { name = "FENCE" }, { name = "RAMP" }, { name = "LOCKER" }, { name = "OFFICE" }, { name = "CAGE" }, { name = "QUAY" } },

	men = {
		ROSA = { kind = "Actor", at = { -4.28, 0, 126.9 }, look = { -6, 0, 60 }, body = "ROSA", pose = "drive" },
		GOYO = { kind = "Street", group = "yard", temper = "GOYO", sees = 10 }, -- an old man bent over his shovel: he hears more than he sees
		M2_1 = { kind = "Gunman", group = "yard", voice = "V1", light = true, sees = 32, ear = 0.4 }, -- the wind over the salt yard in his ears; fog and salt dust: he sees what his torch reaches, not the whole yard
		M2_2 = { kind = "Gunman", group = "ramp", voice = "V3", sees = 28, k = 0.4, walk = 2 }, -- tired, under his own lamp: the dark beyond it is black to him, and he drags his feet to the switch
		M2_3 = hall("M2_3", "V6"),
		M2_4 = hall("M2_4", "V4"),
		M2_5 = hall("M2_5", "V5"),
		M2_6 = hall("M2_6", "V2", { sees = 24 }), -- on the stairs, half asleep on his feet
		M2_7 = { kind = "Soldier", group = "gate", voice = "V8" },
		M2_8 = { kind = "Soldier", group = "gate", voice = "V4" },
		CONTA = { kind = "Actor", body = "CONTA" },
		NEPHEW = { kind = "Actor", body = "NEPHEW" },
		M2_9 = quay("M2_9", "V5"),
		M2_10 = quay("M2_10", "V6"),
		M2_11 = quay("M2_11", "V3"),
		M2_12 = quay("M2_12", "V2"),
		M2_13 = quay("M2_13", "V1", "car"),
		M2_14 = quay("M2_14", "V8", "car"),
		M2_15 = quay("M2_15", "V4", "memo"),
		M2_16 = quay("M2_16", "V7", "memo"),
	},
	loops = {
		GOYO = { { mark = "GOYO1", ["do"] = "shovel", times = 4 }, { mark = "GOYO2", ["do"] = "shovel" }, { mark = "GOYO3", ["do"] = "shovel" }, { mark = "GOYO4", ["do"] = "shovel" } },
		M2_1 = round({ { "M2_1", 14 }, { "M2_1_2" }, { "M2_1_3" }, { "M2_1_4" }, { "M2_1_5" }, { "M2_1_6" } }),
		-- the first stop is where the two talk about their rifles
		M2_3 = round({ { "M2_3", 18 }, { "M2_3_1" }, { "M2_3_2" }, { "M2_3_3" }, { "M2_3_4" } }),
		M2_5 = round({ { "M2_5", 18 }, { "M2_5_1" }, { "M2_5_2" }, { "M2_5_3", 5 }, { "M2_5_4" }, { "M2_5_5", 5 } }),
		M2_4 = round({ { "M2_4_1", 5 }, { "M2_4_2" }, { "M2_4_3" }, { "M2_4_2" } }),
		M2_6 = round({ { "M2_6_1", 3 }, { "M2_6_2", 3 } }),
	},
	fix = { ramp = "RampSwitch", lane1 = "LampWork1", lane2 = "LampWork2", lane3 = "LampWork3", stairs = "LampWorkStairs" },

	looks = { camera = { at = { 27, 12.4, -28.3 }, reach = 45, cone = 9, hold = 1.5 } },
	uses = {
		sticker = { again = true },
		switch = { again = true },
		cord1 = { again = true }, cord2 = { again = true }, cord3 = { again = true },
		shift = { at = { 26, 8.4, -44.3 }, verb = "READ", label = "NIGHT SHIFT", paper = "shift", reach = 6 },
		boots = { paper = "boots" },
		list = { paper = "list", label = "CRATE LIST" },
		receiver = { keep = true, hold = 34 },
		vandooropen = { need = "never" }, -- he is out already
		put_down = { need = "never" }, -- he does it himself
		envelope = { need = "paid,!cageKey" }, -- once, then it is gone
		cage = { need = "cageKey", hold = 0.8, verb = "UNLOCK" },
	},
}
