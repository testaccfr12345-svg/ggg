-- secs 110
-- use m1arena
-- Mission 1: Beto sits on his crate and knocks, his phone rings, he turns his back and walks up the alley, talks from K1 to K6, hangs up, sits down again: K7.
-- You stand on the other side of the road all the time: he may not notice you
A.player(Vector3.new(13.5, 0, -52), Vector3.new(0, 0, 0))
local m = M.spawn("BETO")
local r = m.HumanoidRootPart
task.wait(0.3)
A.check(r.Anchored and m:GetAttribute("Pose") == "sit_stool" and m:GetAttribute("Seat") == "BetoSeat" and (r.Position - Vector3.new(-4.8, 3, 16.2)).Magnitude < 0.05, "he sits on his crate from the first moment", r.Position, m:GetAttribute("Pose"))
A.check(m:GetAttribute("NoGrab") == true, "nobody grabs a man who sits")
local stabs = 0
m:GetAttributeChangedSignal("ActAt"):Connect(function() if m:GetAttribute("Act") == "stab" then stabs += 1 end end)
task.wait(11)
A.check(stabs >= 3 and stabs <= 5, "the knife knocks on the lid every 2.4 to 3.4 s:", stabs, "times in 11 s")
-- it rings
local t0 = A.now()
A.order("BETO", "phone", "BetoPhone")
task.wait(0.1)
A.check(m:GetAttribute("Act") == "ring" and m:GetAttribute("Hold") == "phone", "it rings, the phone is in his hand")
A.wait(function() return m:GetAttribute("State") == "phone" end, 4, "state phone")
A.say("on the phone after", A.now() - t0)
A.wait(function() return r.CFrame.LookVector.Z > 0.3 end, 6, "his back to the street")
A.say("back to the street after", A.now() - t0)
task.wait(math.max(0, 5 - (A.now() - t0)))
A.say("at K1 he stands at", r.Position, "looks", r.CFrame.LookVector)
local worst = 0
local con = RunService.Heartbeat:Connect(function() if A.now() - t0 > 7 and m:GetAttribute("State") == "phone" then worst = math.max(worst, math.deg(math.acos(math.clamp(r.CFrame.LookVector.Z, -1, 1)))) end end)
A.check(M.talk(m, { "K1", 1.8, "K2", 2.2, "K3", 2.0, "K4", 2.4, "K5", 1.6 }, "phone"), "nobody disturbs his call")
A.check((r.Position - Vector3.new(-0.6, 3, 21.8)).Magnitude < 0.3, "he stands on his place", r.Position)
M.talk(m, { "K6" }, "phone")
con:Disconnect()
A.check(worst < 24 and worst > 3, "turns on the spot, at most 20 degrees:", worst)
A.order("BETO", "loop")
task.wait(0.8)
A.check(m:GetAttribute("State") == "calm", "hung up", m:GetAttribute("Act"))
task.wait(2.2)
M.talk(m, { "K7" }, "calm")
A.check(A.wait(function() return r.Anchored and m:GetAttribute("Seat") == "BetoSeat" and m:GetAttribute("Pose") == "sit_stool" end, 14, "he sits again"), "he sits again", r.Position)
A.say("sits again", A.now() - t0, "s after the first ring")
-- his loop: up to the dog's door, bangs on it, stands there, comes back
A.wait(function() return m:GetAttribute("Act") == "bang" end, 40, "bang on the door")
A.check((r.Position - Vector3.new(4.4, 3, 24.8)).Magnitude < 0.3 and r.CFrame.LookVector.X > 0.95, "he bangs on the dog's door", r.Position, r.CFrame.LookVector)
A.wait(function() return r.Anchored and m:GetAttribute("Seat") == "BetoSeat" and m:GetAttribute("Pose") == "sit_stool" end, 25, "back on the crate")
A.check(m:GetAttribute("Aware") == nil and m:GetAttribute("State") == "calm", "he never noticed anybody")
A.over()
