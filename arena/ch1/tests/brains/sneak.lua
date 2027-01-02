-- secs 190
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
Y.player(-2, 44, -2, 30)
local a = Y.man("ONE", "Soldier", -21, 24, -21, 10, { group = "Y", light = true, k = 0.6 })
local b = Y.man("TWO", "Soldier", 21, 20, 21, 10, { group = "Y", light = true, k = 0.6 })
Y.track(a, 1) Y.track(b, 1)
local worst, loud = { 0, 0, 0 }, false
task.spawn(function()
	while not Y.dead do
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
Y.check(Y.sneak({ { -2, 31 } }), "behind the first crate")
Y.check(Y.sneak({ { 3, 26 }, { 3, 20 } }), "between the rows")
Y.say("between the rows, worst so far", worst[1], worst[2], worst[3], loud)
Y.check(Y.sneak({ { 4.6, 14 }, { 4.6, -9 } }), "through the light of B while nobody looks")
Y.say("lamp B passed, worst so far", worst[1], worst[2], worst[3], loud)
-- the lamp at the gate goes out (he presses a switch), somebody comes to turn it on: the way is free behind his back
Y.Stealth.flag("dark_GATE", true)
local t0 = Y.now()
Y.wait(function() return Y.st(a) == "curious" or Y.st(b) == "curious" end, 4, "somebody comes to the lamp")
local who = Y.st(a) == "curious" and a or b
Y.wait(function() return (who.HumanoidRootPart.Position - V(1, 3, -26)).Magnitude < 2.5 end, 25, "he stands under it")
Y.say("he is at the lamp after", Y.now() - t0, "looks", who.HumanoidRootPart.CFrame.LookVector)
local from = who.HumanoidRootPart.Position - who.HumanoidRootPart.CFrame.LookVector * 5
Y.walk({ { from.X, from.Z } }, 6)
Y.say("behind him", (plr.Character.HumanoidRootPart.Position - who.HumanoidRootPart.Position).Magnitude)
Y.check(not loud and Y.st(who) == "curious", "one can stand behind him while he works", Y.st(who), who:GetAttribute("Aware"))
Y.walk({ { 4.6, -9 } }, 6)
Y.wait(function() return Y.news["fixed:D"] end, 25, "the lamp burns again")
Y.say("lamp fixed after", Y.now() - t0, "worst", worst[1], worst[2], worst[3], loud)
Y.check(not loud and Y.news.spotted == nil, "nobody has seen him so far")
task.wait(1)
-- now the camera: not through the light of its lamp, but dark. He waits behind the low crate until both men are away
Y.Hub.order("ONE", "guard", "L1") Y.Hub.order("TWO", "guard", "R1") -- (sent to the other end of the yard)
Y.player(-80, 80, -80, 0) -- out of sight until both stand there
Y.wait(function() return Y.news.dummy or (a.HumanoidRootPart.Position.Z > 20 and b.HumanoidRootPart.Position.Z > 20) end, 40, "both men are away from the gate")
Y.check(not loud, "still nobody")
Y.player(6.3, -18.5, 0, -30) task.wait(0.4)
Y.Stealth.flag("dark_GATE", true)
worst = { 0, 0, 0 }
Y.walk({ { 4, -24 }, { 1, -36 }, { -8, -40 } }, 6)
Y.say("through the gate, camera worst", worst[3])
Y.check(worst[3] == 0 and not loud, "past the camera in the dark")
Y.check(Y.news["alarm:Y"] == nil, "no alarm")
Y.Stealth.flag("dark_GATE", false)
-- the stupid way back: upright, running, through the light
worst = { 0, 0, 0 }
Y.crouch(false)
task.wait(1)
local t1 = Y.now()
local hit = Y.walk({ { 1, -36 }, { 1, -26 } }, 12, function() return worst[3] >= 1 end)
Y.wait(function() return worst[3] >= 1 end, 12, "the camera sees him in the light") -- (its head turns away and comes back)
Y.say("camera needed", Y.now() - t1)
Y.wait(function() return loud end, 6, "the men come")
Y.check(Y.news["alarm:Y"] ~= nil and Y.Stealth.level("Y") == 2, "alarm in the yard")
-- he hides: they search, give up, go back to their rounds, but stay careful
Y.god = true
task.wait(3)
Y.player(-190, 190, -190, 230) Y.crouch(true) -- he got away
Y.wait(function() return Y.st(a) == "search" and Y.st(b) == "search" end, 40, "they search")
Y.wait(function() return Y.st(a) == "calm" and Y.st(b) == "calm" end, 60, "calm again")
task.wait(4)
Y.check(Y.Stealth.level("Y") == 1, "calm, but careful", Y.Stealth.level("Y"))
Y.over()
