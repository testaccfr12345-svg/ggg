-- M3 HIS EYES: men, uses, choices and numbers for the director. Words come out of M3_Words (made from the script), places out of Map_M3 (folders Marks, Areas, Uses).
local W = require(script.Parent.M3_Words)

-- what stands before the words of a man. MAN until somebody says his name on the radio, then that name: it depends on the line, so it is written on the line
local NAME = { M3_1 = "BANK", M3_2 = "STORE", M3_3 = "DEPOT", SPY = "RED CAP", M3_4 = "MAN", M3_5 = "MAN" }
for id, l in pairs(W.lines) do
	l.name = NAME[l.who]
end
for _, id in ipairs({ "M3_2_01", "M3_2_02", "M3_3_01" }) do -- before the word falls
	if W.lines[id] then
		W.lines[id].name = "MAN"
	end
end

local choices = {} -- the short answers, in the order of the script. The first one counts when he says nothing
for _, s in pairs(W.scenes) do
	for _, e in ipairs(s.order) do
		if e.choice then
			local list = {}
			for _, o in ipairs(e.options) do
				table.insert(list, o.text)
			end
			choices[e.choice] = list
		end
	end
end

return {
	bottom = -30,
	lines = W.lines, phone = W.phone, objectives = W.objectives, captions = W.captions, hints = W.hints, papers = W.papers, choices = choices,

	men = {
		-- the three on the roofs: each one alone, nobody hears the other fall
		M3_1 = { kind = "Soldier", area = "FAR1", k = 0, ear = 0 },
		M3_2 = { kind = "Soldier", area = "FAR2", k = 0, ear = 0 },
		M3_3 = { kind = "Soldier", area = "FAR3", k = 0, ear = 0 },
		-- the square
		SQUARE = { kind = "Crowd", at = { -6, 0, -75 }, marks = "Sq", people = 14, hears = 0 },
		SPY = { kind = "Actor", mark = "SPY" },
		ELENA = { kind = "Actor", mark = "ElenaOut" },
		-- the way over the roofs. post = they stay at their place, nobody jumps after him
		M3_4 = { kind = "Gunman", model = "GUARD_A", post = 9 },
		M3_5 = { kind = "Gunman", model = "GUARD_B", post = 9 },
		M3_6 = { kind = "Gunman", model = "GUARD_C", post = 7 },
		M3_7 = { kind = "Gunman", model = "GUARD_A", post = 7 },
		UZI = { kind = "Uzi", health = 70, k = 0, ear = 0 }, -- he has not come for you: he only turns round when you shoot
	},
	kinds = {
		-- they see as far as you do, but they never notice a man between the sheets by themselves. After a shot that was heard they shoot badly over 180 studs: you have time for the wall
		Soldier = { sight = 260, hearLoud = 0, hearQuiet = 0, hit = { 0.2, 0.13 }, burst = { 5, 10 }, pause = { 0.7, 1.5 } },
	},
	loops = {
		M3_3 = { { mark = "M3_3b", from = 2, to = 2, ["do"] = "stand", speed = 3.6 }, { mark = "M3_3", from = 2, to = 2, ["do"] = "stand", speed = 3.6 } }, -- 9 s each way: M3 writes the speed out of the length of his roof
	},
	uses = {
		putdown = { at = { -12.5, 43.9, 1.2 }, verb = "PUT DOWN", label = "THE CASE", reach = 7, need = "!casedown" }, -- he comes with the long case in his hand
		case = { need = "casedown" },
		glass = { need = "case" }, rifle = { need = "case" }, -- what lies in the case shows only when it is open
		posts = { paper = "posts" }, -- ids of the script
		cable = { again = true, need = "!strap" }, -- he may slip off and take it again
		grab = { need = "edge" }, pull = { need = "canPull" }, book = { need = "bookLies", paper = "book", reach = 8 }, uzi = { reach = 8 },
	},
	glass = { MarcoFrame = { mark = "Frame", size = 1.6 } }, -- a thing one can stay on with the glass (Scope)
	marks = {
		UziEdge = { 61, 30, 322.8, 61, 310 }, -- where he stands and looks down: beside the broken piece, not on you
		Hold = { 55.5, 30, 322.05, 55.5, 310 }, SpyHang = { 55.5, 24.4, 319.7, 55.5, 330 }, -- so near to the edge that you see his face under it
		Pulled = { 57, 30, 328.6, 55.5, 324.4 }, -- you sit there and look at him, he lies before the edge
		Frame = { -33.3, 3.6, -68.1 }, -- the picture of the two brothers on the tool stall
		ElenaOut = { 38, 0.8, -123.4, 20, -100 }, -- out of the church door
	},
	targets = { "CASE", "M3_2", "SPY", nil },

	-- the bell: seconds between the twelve strokes, never the same, so that nobody only counts. Client and tests read them here
	bell = {
		first = 3.4, -- seconds after he has the rifle: time to find the tower
		gaps = { 4.2, 3.6, 4.8, 3.2, 4.4, 3, 4.6, 3.4, 5, 3.8, 4 },
		creak = 0.8, window = 0.35, last = 3.6, -- last = the thirteenth after the twelfth, and every one after it
	},
	find = { three = 1.5, caps = 1 }, -- seconds a man has to stay in the middle of the glass
	lost = { far = 90, seconds = 6 },
	grip = { slips = 3, wait = 2.6, again = 1.1, pull = 6 }, -- HOLD: seconds until he has to have his thumb on it, between two slips, and to pull him up
	edge = 8, -- seconds the man with the Uzi needs to the edge
}
