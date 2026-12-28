-- THE HIT, Mission 5 HIS MONEY: people, looks, numbers. All words come from M5_Words (made out of the script), all places from Map_M5 (marks, areas, uses: maps/Map_M5/README.md).
-- Here is also the hanging lamp: ONE function of time that model, light, and the question "is he in the light" share (Data.lamp).
local Words = require(script.Parent.M5_Words)
local D = {}

-- ===== words =====
-- where a voice sounds (room, whisper, shout) is no loudspeaker: such a line belongs to the man who says it. Only radio and phone stay
for _, l in pairs(Words.lines) do
	if l.fx == "shout" then
		l.shout = true
	end
	if l.fx ~= "radio" and l.fx ~= "phone" then
		l.fx = nil
	end
end
-- the answers and what follows them stand in the scenes of the script
D.choices, D.answers = {}, {}
for _, scene in pairs(Words.scenes) do
	for _, step in ipairs(scene.order) do
		if step.choice then
			D.choices[step.choice], D.answers[step.choice] = {}, {}
			for i, o in ipairs(step.options) do
				D.choices[step.choice][i], D.answers[step.choice][i] = o.text, o["goto"]
			end
		end
	end
end
D.hints = { bag2 = Words.hints.bags, bag3 = Words.hints.bags, bags = Words.hints.bags }
for beat, list in pairs(Words.hints) do -- one of them at its moment: { "hint", "nail1" } (times: story/READ_THROUGH.md)
	for i, words in ipairs(list) do
		D.hints[beat .. i] = { words }
	end
end
D.names = { ROSA = "ROSA", ELENA = "ELENA", VARGO = "VARGO", BIGMAN = "MAN", COUNTER_M = "OLD MAN", COUNTER_F = "OLD WOMAN" }
for i = 1, 13 do
	D.names["M5_" .. i] = "MAN"
end

-- ===== people =====
D.checkpoints = { { name = "NAIL" }, { name = "EYES" }, { name = "SAFE" }, { name = "LAMP" }, { name = "BAG1" }, { name = "BAG2" }, { name = "BAG3" }, { name = "RUN" } }
D.men = {
	ROSA = { kind = "Actor", pose = "drive", body = "ROSA" },
	M5_1 = { kind = "Gunman", group = "yard", voice = "V1", hearWalk = 8, says = { suspicious = "M5_1_04", spot = "M5_1_04" }, model = "GUARD_A" }, -- on the phone: he hears half as much
	COUNTER_M = { kind = "Actor", body = "COUNTER_M", pose = "sit_chair" },
	COUNTER_F = { kind = "Actor", body = "COUNTER_F", pose = "sit_chair" },
	M5_2 = { kind = "Soldier", group = "house", voice = "V4" },
	M5_3 = { kind = "Gunman", group = "house", voice = "V5", model = "GUARD_B" },
	M5_4 = { kind = "Gunman", group = "house", voice = "V2", model = "GUARD_C" },
	M5_5 = { kind = "Soldier", group = "press", voice = "V3" }, -- alone: the press covers every shot
	M5_6 = { kind = "Soldier", group = "w1", mark = "M5_4_2", voice = "V6", light = "dark", says = { spot = "M5_6_02" } },
	M5_7 = { kind = "Soldier", group = "w1", mark = "M5_4_1", voice = "V2", light = "dark", says = { push = "M5_7_02", pin = "M5_7_02" } },
	M5_8 = { kind = "Soldier", group = "w2", voice = "V4", light = "dark" },
	M5_9 = { kind = "Soldier", group = "w2", mark = "CorridorIn", voice = "V1", light = "dark" },
	M5_10 = { kind = "Heavy", group = "w3", mark = "M5_5", voice = "V7" }, -- between STORE and STAIRS
	M5_11 = { kind = "Heavy", group = "w3", mark = "BigWalk2", voice = "V8" },
	M5_12 = { kind = "Soldier", group = "extra", mark = "Extra1", voice = "V5", says = { spot = "M5_12_01" } },
	M5_13 = { kind = "Soldier", group = "extra", mark = "M5_8", voice = "V3" },
	BIGMAN = { kind = "Street", group = "big", mark = "BigLamp", health = 1300, voice = "BIGMAN", temper = "BIGMAN" },
}
-- 14 s, always the same: that is how one can learn it
D.loops = { M5_3 = { { mark = "M5_3_1", from = 2.2, to = 2.2, speed = 4.5, ["do"] = "stand" }, { mark = "M5_3", from = 1, to = 1, speed = 4.5, ["do"] = "stand" } } }
D.temper = {
	-- he finds nobody by himself: the mission leads him by light and noise (M5.lua, the beat bigman), the fists are his own
	BIGMAN = { like = "street", stroll = 4.6, walk = 4.6, run = 5.2, fight = "big", gap = 7, call = 0, search = 60, ignore = { "PRESSROOM", "STORE", "CORRIDOR", "STAIRS", "COUNTING", "BACKYARD" } },
}
D.cues = {
	M5_10_01 = { act = "nod", len = 0.8 },
	M5_COUNTER_F_03 = { look = "you" },
	M5_ROSA_02 = { act = "point", len = 1.2 },
}
D.fists = { -- his way to fight, as a line of FightRules.MAN and one of FightRules.MOOD: slow, every blow told long before, three of them and you lie
	man = { big = { life = 170, hard = 3.2, sloppy = 0.5, tell = 1.35, poise = 220, moods = { { 1, "big" } }, ends = 0, how = "beaten", circle = 1.4, stance = 1.25, first = { "power" } } },
	mood = { big = { style = "cold", pace = 0.75, gap = { 1.1, 2 }, ring = 4.8, guard = { 0.6, 0.3, 0.1 }, damage = 1, likes = { power = 5, uppercut = 3, shove = 2 } } },
}
D.big = { life = 300, lit = 45, dark = 20, stun = 1.5, light = 0.4, step = 7, ear = 18, grab = 6.6, lose = 9, catch = 1.5, throw = 22 } -- lit, dark = the most one bullet takes in the light and out of it: one shoots at what one sees. stun = times, while he holds the bag

-- ===== things he uses. What the map does not say itself =====
D.uses = {
	pipe = { need = "roof,wiped", again = true },
	lock = { need = "!backdoor,!roof,!picked,wiped", again = true },
	dial = { again = true }, box = { need = "!hacked", again = true },
	storedoor = { beats = {} }, -- one switch for the press and the iron door: it runs open with the press
	friday = { paper = "shelf" },
	safenote = { paper = "note" },
	gun = { paper = "card" },
	envelope = { hold = 1.2, need = "bookread" },
	bag1 = { need = "counted,eagle", without = "noeagle" },
	bag2 = { need = "bagin", beats = { "bag2" } },
	bag3 = { need = "bagin", beats = { "bag3" } },
	load = { need = "carry" },
	van = { need = "bagin,!carry", again = true },
	phone = { need = "rings", beats = { "count" } },
}
D.looks = {
	iron = { mark = "PipeFoot", reach = 13, cone = 14, hold = 0.5 },
	press = { mark = "Press", reach = 26, cone = 14, hold = 0.6 },
}
D.loot = { m4 = { who = "M5_9", thing = "M4A1", verb = "TAKE", label = "M4A1", side = "right", away = 1.8, always = true } }
D.puzzles = { lock = { level = 1 }, box = { level = 1 }, nine = { level = 1, numbers = { 9 } }, seventeen = { level = 1, numbers = { 17 } }, thirty = { level = 1, numbers = { 30 } } } -- the safe in three turns: people talk in between
D.drives = { vanOut = { speed = 11, stop = true } } -- slow, lights off: it lasts as long as the talk in the van
D.pace = 9 -- with a bag nobody runs
D.targets = { "Gate", "EYES", "SafeKneel", "Load" }

-- ===== the hanging lamp =====
-- angle(t): t = the clock of the world (Clock.now), from = when he pushed it, stop = when nobody pushes it any more. Without from it hangs still.
-- One swing there and back 1.85 s. He keeps it going, so it is always the same height; afterwards it dies away.
local L = { PERIOD = 1.85, SWING = math.rad(37), RADIUS = 8, CONE = 100, id = "PL" }
function L.angle(t, from, stop)
	if not from or t < from then
		return 0
	end
	local far = L.SWING
	if stop and t > stop then
		far *= math.exp(-(t - stop) / 5)
	end
	return far * math.sin(2 * math.pi * (t - from) / L.PERIOD)
end
-- hook = its pivot (CFrame, y up), push = direction he pushed it (flat)
function L.turn(hook, push, angle)
	return CFrame.new(hook.Position) * CFrame.fromAxisAngle(Vector3.yAxis:Cross(push).Unit, -angle) * hook.Rotation
end
-- middle of the light at the height y, and how far it reaches from there: it leans with the lamp, so it wanders farther than the glass
function L.pool(hook, push, angle, y)
	local down = hook.Position.Y - y
	return hook.Position + push * math.tan(angle) * down
end
function L.of(map) -- the parts of the map it needs
	local lamp = map and map:FindFirstChild("Lights") and map.Lights:FindFirstChild("Lamp_PL")
	if not lamp then
		return nil
	end
	local marks = map:FindFirstChild("Marks")
	local mark = marks and marks:FindFirstChild("BigLamp")
	local push = mark and mark.CFrame.LookVector * Vector3.new(1, 0, 1) or Vector3.xAxis
	return { model = lamp, hook = lamp.WorldPivot, push = push.Unit }
end
D.lamp = L

return D
