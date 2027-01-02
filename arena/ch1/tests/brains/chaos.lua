-- secs 330
-- five minutes of nonsense: random orders, noises, lamps, pauses, grabs, wounds, deaths, new tries. Nobody may throw an error, hang, leave the world, or keep the right to shoot for ever
W.mute = true
local R = math.random
Y.box("RowA", -14, -8, -12, 22, 0, 8) Y.box("RowB", 6, 12, -12, 22, 0, 8) Y.box("Low1", -4, 0, 24, 26, 0, 3.2) Y.box("Low2", 1, 5, -20, -18, 0, 3.2) Y.box("Low3", 18, 24, -4, -2.6, 0, 3.2) Y.box("Low4", -26, -20, -6, -4.6, 0, 3.2)
Y.lamp("A", -21, 6, 9, { zone = "A" }) Y.lamp("B", 0, 4, 8, { zone = "B" }) Y.lamp("C", 21, -8, 9, { flag = "lampc" }) Y.lamp("D", 1, -26, 8)
Y.camera("cam1", 20, 7, -30, 1, -10, { Sweep = 34, Sees = 45, Group = "G1" })
local marks = {}
for i = 1, 10 do marks[i] = "M" .. i Y.mark(marks[i], R(-28, 28), R(-28, 40), 0, 0) end
Y.area("BOX", -30, -6, -30, 40) Y.area("HOLE", -4, 4, -14, 14, { Quiet = 0.2 }) Y.area("STEAM", 14, 20, 10, 16, { Blind = 6 })
Y.data.loops = {}
for i = 1, 8 do Y.data.loops["P" .. i] = { { mark = marks[R(10)], from = 0, to = 0 }, { mark = marks[R(10)], from = 1, to = 2, act = "nod" }, { mark = marks[R(10)], from = 1, to = 3, ["do"] = "search" } } end
Y.open(true) Y.god = true
Y.player(0, 34, 0, 0)
local KINDS = { "Soldier", "Gunman", "Uzi", "Heavy", "Bodyguard", "Boss", "Soldier", "Gunman" }
local SHAPE = { calm = true, suspicious = true, curious = true, alert = true, combat = true, search = true, flee = true, beaten = true }
local n = 0
local function born(i)
	n += 1
	local k = KINDS[i]
	return Y.man("P" .. i, k, R(-28, 28), R(-28, 20), 0, 40, { group = i % 2 == 0 and "G1" or "G2", light = R() < 0.3 and true or R() < 0.3 and "dark" or nil, belt = k == "Gunman" or nil, scared = i == 8 or nil, exit = "M1", k = 0.5 + R(), places = { "M2", "M3", "M4" }, last = "M5", lamps = R() < 0.5 and { "A", "B", "C" } or nil, says = { spot = "X" } })
end
local men = {}
for i = 1, 8 do men[i] = born(i) end
local O = { "loop", "guard", "walk", "run", "search", "attack", "hold", "area", "light", "calm", "stop", "look", "aim", "shoot", "fire", "flee", "phase", "places", "draw", "arriveLoud", "arriveQuiet", "act", "pose", "mood", "sit", "stand", "down", "place" }
local function mark() return marks[R(10)] end
local WHERE = { light = function() return ({ true, false, "dark" })[R(3)] end, look = function() return ({ "you", mark(), "P" .. R(8), false })[R(4)] end, aim = function() return ({ "you", mark(), false })[R(3)] end, area = function() return R() < 0.3 and "BOX" or false end, hold = function() return R() < 0.5 and mark() or nil end, fire = function() return ({ "on", "off" })[R(2)] end, phase = function() return R(3) end, places = function() return { mark(), mark() } end, draw = function() return ({ "on", "off" })[R(2)] end, act = function() return "nod" end, pose = function() return "guard" end, mood = function() return "tired" end, down = function() return 2 end, stand = function() return R() < 0.5 and mark() or nil end }
local held, stop = {}, Y.now() + (W.secs or 300)
local walks = false
task.spawn(function()
	while not Y.dead do
		if R() < 0.3 then task.wait(R() * 3) else Y.crouch(R() < 0.5) Y.walk({ { R(-30, 30), R(-30, 40) } }, ({ 6, 12, 20 })[R(3)], function() return Y.dead or R() < 0.004 end) end
		task.wait()
	end
end)
local plr = Players:GetPlayers()[1]
local slowest, shots = 0, 0
while Y.now() < stop do
	task.wait(R() * 0.5)
	local a = R(100)
	if a <= 55 then
		local w = O[R(#O)]
		Y.Hub.order(R() < 0.8 and "P" .. R(8) or "G" .. R(2), w, (WHERE[w] or mark)(), w == "act" and { len = 1 } or w == "walk" and R(2, 5) or w == "hold" and 5 or w == "shoot" and 3 or nil)
	elseif a <= 62 then Y.Hub.noise(V(R(-30, 30), 1, R(-30, 30)), R(20, 60))
	elseif a <= 67 then Y.Stealth.flag(({ "dark_A", "dark_B", "lampc", "broke_D", "dark_all" })[R(5)], R() < 0.5)
	elseif a <= 70 then Y.Stealth.dazzle(V(R(-20, 20), 3, 36), V(0, 0, -1), 80, 30, 2)
	elseif a <= 73 then Y.Stealth.alarm(R() < 0.6, R() < 0.5 and "G1" or nil, V(R(-20, 20), 3, R(-20, 20)))
	elseif a <= 76 then Y.Hub.pause(true) task.wait(0.4) Y.Hub.pause(false)
	elseif a <= 80 then -- somebody grabs him for a second
		local m = men[R(8)]
		if m and m.Parent and not held[m] and m.Humanoid.Health > 0 and not m:GetAttribute("NoGrab") then
			held[m] = true
			Y.Hub.hold(m, true) plr:SetAttribute("Takes", 0.5)
			task.delay(1.2, function() held[m] = nil plr:SetAttribute("Takes", nil) if m.Parent then if R() < 0.5 then m:SetAttribute("Killed", "choke") m.Humanoid.Health = 0 Y.Hub.gone(m, "choke") else m:SetAttribute("Stun", Y.Hub.now() + 1) Y.Hub.hold(m, false) end end end)
		end
	elseif a <= 90 then -- shot
		local m = men[R(8)]
		if m and m.Parent and m.Humanoid.Health > 0 then m:SetAttribute("HitFrom", plr.Character.HumanoidRootPart.Position) m.Humanoid:TakeDamage(R(5, 60)) end
		plr:SetAttribute("ShotPos", plr.Character.HumanoidRootPart.Position) plr:SetAttribute("ShotDir", V(0, 0, -1)) plr:SetAttribute("ShotAt", Y.now())
	elseif a <= 92 then workspace:SetAttribute("Falls", R(0, 3))
	elseif a <= 93 then Y.Hub.clear() task.wait(0.1) Y.check(next(Y.Senses.men) == nil, "a new try leaves nobody") held = {} for i = 1, 8 do men[i] = born(i) end
	else
		for i, m in men do if not m.Parent or m:GetAttribute("Dead") then men[i] = born(i) break end end
	end
	for i, m in men do
		local r = m:FindFirstChild("HumanoidRootPart")
		if m.Parent and r then
			local p = r.Position
			if p.X ~= p.X or math.abs(p.X) > 120 or math.abs(p.Z) > 120 or p.Y < 1 or p.Y > 12 then Y.fail("P" .. i, "is at", p, Y.st(m)) m:Destroy() end
			if not SHAPE[Y.st(m)] then Y.fail("P" .. i, "state", Y.st(m)) end
		end
	end
end
-- after all that: does a man still get his turn to shoot?
Y.Hub.clear() Y.Stealth.flag("dark_all", false) workspace:SetAttribute("Falls", nil) plr:SetAttribute("Takes", nil)
Y.dead = true task.wait(1.5) Y.crouch(false)
Y.player(0, 34, 0, 0)
local s0 = Y.Senses.count.shots
Y.track(Y.man("LAST", "Soldier", 0, 6, 0, 34, { group = "L" }), 0.5)
if not Y.wait(function() return Y.Senses.count.shots > s0 end, 6, "somebody shoots after all this") then
	for _, E in Y.Senses.men do
		local y = Y.Senses.you()
		Y.say(E.state, "sees", E.visible, "aware", E.aware, "up", E.up, "hiding", E.hiding, "quiet", E.quiet, E.hush, "after", E.fireAfter - Y.Hub.now(), "waits", E.waitsAt, "ammo", E.ammo, "held", E.held, "paused", Y.Hub.paused, "you", y and y.lit, y and y.unseen, y and y.takes, "at", E.hrp.Position)
	end
end
Y.say(n, "men were born")
Y.over()
