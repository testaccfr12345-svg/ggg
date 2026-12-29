-- LAB: people, places and words of the test part. The form of every <ID>_Data.lua. Places that stand in the map (Marks, Areas, Uses, Paths of Map_Lab) are not repeated here: only what the map does not know.
-- A real part takes its words out of <ID>_Words.lua (made from the script by tools/script2words.py): local W = require(script.Parent.M2_Words), then lines = W.lines, phone = W.phone ...
return {
	-- who = { kind = brain, mark = where he stands (else a mark with his name), group, and any number his brain reads }
	men = {
		TOM = { kind = "Actor", mark = "Tom" },
		ANA = { kind = "Actor", mark = "Ana" },
		GUARD = { kind = "Gunman", group = "yard", mark = "Guard", sees = 60 },
		WATCH = { kind = "Gunman", group = "room", mark = "Watch", sees = 30 },
		W1 = { kind = "Gunman", group = "wave", mark = "Wave1" }, W2 = { kind = "Gunman", group = "wave", mark = "Wave2" },
		PRIEST = { kind = "Actor", mark = "Ana2", map = "Map_LabB" }, -- map = he belongs to another map of this part
	},
	names = { TOM = "MAN" }, -- what stands before his words as long as nobody has said his name
	-- what he has to look at: event look:<name>. at = place, or mark = a mark or a man
	looks = { sign = { at = { 8, 6, 21 }, reach = 60, cone = 9, hold = 0.4 }, ana = { mark = "ANA", reach = 40, cone = 8, hold = 0.3 } },
	-- the red mark when nothing has happened for 90 s, one for each objective
	targets = { { 0, 4, 21 }, { 15, 4, -10 }, "GUARD" },
	uses = { box = { label = "CRATE" }, bag3 = { need = "key" }, valve = { at = { -4, 3, 19.4 }, verb = "HOLD", label = "VALVE", hold = 1, keep = true } }, -- wins over the part in the map, the rest stays
	boxes = { BAGS = { { -6, 0, -56, -48 }, { 0, 6, -56, -48 } } }, -- { x0, x1, z0, z1, y0, y1 }, or several
	drives = { pass = { marks = { "Far1", "Far2" }, speed = 40 }, arrive = { marks = { "Far2", "DarkStop" }, speed = 30, stop = true } },
	marks = { Far1 = { 36, 0, 62 }, Far2 = { 36, 0, -58 }, DarkStop = { 22, 0, -56, 0, -56 }, VanDoor = { 24, 0, -44, 0, -44 } },
	loot = { rifle = { who = "GUARD", thing = "Knife", verb = "TAKE", label = "HIS GUN", side = "right", away = 2, at = { 4, 0.1, -36 } } },
	threads = { guardphone = { who = "BOSS", lines = { { "GUARD", "where are you", "22:01" }, { "BOSS", "inside", "22:02" } } } },
	choices = { tap = { "Tap twice." }, price = { "Yes.", "No." } }, -- a last answer "..." = he may also say nothing

	objectives = { "OPEN THE DOOR", "FIND A WAY OUT", "GET PAST THE GUARD" },
	hints = { yard = { "Use the door." }, room = { "The key is on the table.", "Lift with the key." }, back = { "Stay low.", "Move when they reload." }, ride = { "Get into the van." }, church = { "Talk to him." } },
	captions = { key = { title = "KEY", line = "It fits the shutter." } },
	phone = {
		T1 = { who = "UNKNOWN", text = "Somebody waits in the yard." }, T2 = { who = "UNKNOWN", text = "He knows the way." }, T3 = { who = "UNKNOWN", text = "Be quick." },
		T4 = { who = "YOU", text = "got it" }, T5 = { who = "UNKNOWN", text = "Then go." },
	},
	papers = { S1 = { title = "THE NOTE", font = "PatrickHand", lines = { "The van leaves at ten.", "Do not wait." } } },
	lines = {
		A1 = { who = "TOM", text = "You found it." }, A2 = { who = "TOM", text = "Ana. Show him the door." }, A3 = { who = "TOM", text = "Watch the glass.", shout = true },
		B1 = { who = "ANA", text = "This way." }, B2 = { who = "ANA", text = "Quiet today." }, B3 = { who = "ANA", text = "He is late again." },
		Y1 = { who = "YOU", text = "Who are you?" }, Y2 = { who = "YOU", text = "The van. Now." },
		E1 = { who = "ELENA", text = "I can hear you.", fx = "radio" }, E2 = { who = "ELENA", text = "Two at the gate.", fx = "radio" },
		G1 = { who = "GUARD", text = "Anybody there?" }, P1 = { who = "PRIEST", text = "Sit down." },
	},
}
