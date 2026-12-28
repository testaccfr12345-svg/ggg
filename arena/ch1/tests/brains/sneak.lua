-- secs 130
-- the story of Mission 2 small: a dark yard with three lamps, two men with flashlights on their rounds, one camera at the door. First the bot goes the good way, then the stupid way.
-- walls: a container row in the middle, crates. You start at z 40 and want to z -44
Y.box("RowA", -14, -8, -12, 22, 0, 8) Y.box("RowB", 6, 12, -12, 22, 0, 8) Y.box("Crate1", -4, 0, 24, 28, 0, 5) Y.box("Crate2", 1, 4, -20, -17, 0, 3.2)
Y.box("WallL", -30, -4, -32, -31, 0, 9) Y.box("WallR", 5, 30, -32, -31, 0, 9) -- a gap of 9 between them, the camera looks at it
Y.box("SideL", -31, -30, -60, 50, 0, 9) Y.box("SideR", 30, 31, -60, 50, 0, 9)
Y.lamp("A", -21, 6, 9) Y.lamp("B", 0, 4, 8) Y.lamp("C", 21, -8, 9) Y.lamp("D", 1, -26, 8, { zone = "GATE" })
Y.camera("cam1", 12, 7, -30.6, 1, -20, { Sweep = 34, Turn = 14, Wait = 1.6, Sees = 40, Half = 22, Group = "Y" })
for i, m in { { "L1", -21, 24, -21, 10 }, { "L2", -21, -18, -21, -30 }, { "L3", -2, -20, 0, -10 }, { "R1", 21, 24, 21, 10 }, { "R2", 21, -20, 21, -30 }, { "R3", 15, 30, 0, 30 } } do Y.mark(m[1], m[2], m[3], m[4], m[5]) end
Y.data.loops = { ONE = { { mark = "L1", from = 3, to = 4 }, { mark = "L2", from = 4, to = 5 }, { mark = "L3", from = 3, to = 4 }, { mark = "L2", from = 1, to = 1 } }, TWO = { { mark = "R1", from = 3, to = 4 }, { mark = "R2", from = 4, to = 5 }, { mark = "R1", from = 1, to = 2 }, { mark = "R3", from = 3, to = 4 } } }
Y.open(true)
Y.player(26, 46, 26, 40)
local a = Y.man("ONE", "Soldier", -21, 24, -21, 10, { group = "Y", light = true, k = 0.6 })
local b = Y.man("TWO", "Soldier", 21, 20, 21, 10, { group = "Y", light = true, k = 0.6 })
Y.track(a, 1) Y.track(b, 1)
local worst, loud = { 0, 0, 0 }, false
task.spawn(function()
	while true do
		for i, m in { a, b, map:FindFirstChild("Cam_cam1") } do worst[i] = math.max(worst[i], m:GetAttribute("Aware") or 0) if Y.st(m) == "alert" or Y.st(m) == "combat" then loud = true end end
		task.wait()
	end
end)
local S = Y.Senses
local plr = Players:GetPlayers()[1]
Y.say("lit: under lamp B", S.lit(V(0, 3, 4)), "beside it", S.lit(V(0, 3, 14)), "gate", S.lit(V(1, 3, -26)), "dark corner", S.lit(V(26, 3, 40)))
Y.check(S.lit(V(0, 3, 4)) == 1 and S.lit(V(0, 3, 16)) == 0, "lamps make round pools of light")
-- the good way: crouched, behind the backs, past the pools
Y.crouch(true)
task.wait(0.5)
Y.check(plr:GetAttribute("Dark") == true, "his screen knows that he stands in the dark")
local function behind(m) -- he has turned away from me and is not close
	local r, me = m.HumanoidRootPart, plr.Character.HumanoidRootPart
	local d = (me.Position - r.Position) * V(1, 0, 1)
	return d.Magnitude > 9 and (d.Unit:Dot(r.CFrame.LookVector) < 0.1 or d.Magnitude > 45)
end
local function safe(points) -- goes only when nobody looks there
	for _, p in points do
		Y.wait(function() return behind(a) and behind(b) end, 25)
		Y.walk({ p }, 6)
	end
end
safe({ { 16, 40 }, { 3, 38 }, { 3, 22 } })
Y.say("between the rows, worst so far", worst[1], worst[2], worst[3], loud)
safe({ { 9.5, 25 }, { 3, 12 } }) -- the middle is lit by lamp B: along the edge
Y.say("lamp B passed next")
Y.wait(function() return behind(a) and behind(b) end, 25)
Y.walk({ { 4.8, 4 }, { 4.8, -8 } }, 6)
Y.say("through the light of B", worst[1], worst[2], worst[3], loud)
-- the lamp at the gate goes out (he presses a switch), somebody comes to turn it on: the way is free behind his back
Y.walk({ { 9, -16 } }, 6)
Y.Stealth.flag("dark_GATE", true)
local t0 = Y.now()
Y.wait(function() return Y.st(a) == "curious" or Y.st(b) == "curious" end, 4, "somebody comes to the lamp")
Y.wait(function() return Y.news["fixed:D"] end, 25, "the lamp burns again")
Y.say("lamp fixed after", Y.now() - t0, "worst", worst[1], worst[2], worst[3], loud)
Y.check(not loud and Y.news.spotted == nil, "nobody has seen him so far")
-- now the camera: not through its light, but dark
Y.Stealth.flag("dark_GATE", true)
task.wait(0.3)
Y.wait(function() local y = map.Cam_cam1:GetAttribute("Yaw") return y == nil and require(RS.Sweep).yaw(require(RS.Sweep).numbers(map.Cam_cam1)) > 12 end, 20)
Y.walk({ { 4, -24 }, { 1, -36 }, { -8, -40 } }, 6)
Y.say("through the gate, camera worst", worst[3])
Y.check(worst[3] < 1 and not loud, "past the camera in the dark")
Y.check(Y.news["alarm:Y"] == nil, "no alarm")
-- the stupid way back: upright, running, through the light
worst = { 0, 0, 0 }
Y.crouch(false)
Y.wait(function() return Y.news["fixed:D"] and Y.news["fixed:D"] > 1 end, 25)
local t1 = Y.now()
local hit = Y.walk({ { 1, -36 }, { 1, -26 } }, 12, function() return worst[3] >= 1 end)
Y.wait(function() return worst[3] >= 1 end, 3, "the camera sees him in the light")
Y.say("camera needed", Y.now() - t1)
Y.wait(function() return loud end, 6, "the men come")
Y.check(Y.news["alarm:Y"] ~= nil and Y.Stealth.level("Y") == 2, "alarm in the yard")
-- he hides: they search, give up, go back to their rounds, but stay careful
Y.god = true
Y.player(-27, -56, -20, -56) Y.crouch(true)
Y.wait(function() return Y.st(a) == "search" or Y.st(b) == "search" end, 30, "they search")
Y.wait(function() return Y.st(a) == "calm" and Y.st(b) == "calm" end, 60, "calm again")
Y.check(Y.Stealth.level("Y") == 1, "calm, but careful", Y.Stealth.level("Y"))
Y.over()
