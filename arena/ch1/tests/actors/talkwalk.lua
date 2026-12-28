-- secs 75
-- story people: two walk side by side and talk, through a narrow door one behind the other; one sits down at a table; one leads the player and waits for him; one follows; one goes away
A.box("floor", -60, 60, -60, 60, -2, 0)
A.box("houseW", -12, -4, 0, 1, 0, 12) A.box("houseE", 1, 14, 0, 1, 0, 12) -- a door 5 wide
A.box("table", 18, 22, 10, 12.4, 0, 3) A.box("chair", 19.2, 20.8, 12.6, 14.2, 0, 1.5)
A.mark("Far", -1.5, 0, 24, -1.5, 60) A.mark("Chair", 20, 0, 13.4, 20, 0) A.mark("Corner", -30, 0, -30, 0, 0) A.mark("Gone", 40, 0, -30) A.mark("Lamp", 8, 0, 30)
A.player(Vector3.new(-40, 0, -50))
local rosa = A.man("ROSA", "Actor", -1, 0, -24, -1, 0)
local sal = A.man("SAL", "Actor", 2, 0, -25, 2, 0)
task.wait(1)
A.check(rosa:GetAttribute("Spare") and rosa:GetAttribute("NoGrab") and CS:HasTag(rosa, "Person") and rosa.Parent.Name == "Enemies", "Rosa is a person nobody can hurt")
A.order("SAL", "beside", "ROSA", { side = 1 })
A.order("ROSA", "walk", "Far", 3)
task.spawn(function() -- the director lets them talk while they walk
	for i, t in { { rosa, "K1" }, { sal, "K2" }, { rosa, "K3" }, { sal, "K4" } } do
		task.wait(2.5)
		t[1]:SetAttribute("Talk", t[2]) t[1]:SetAttribute("TalkAt", Clock.now())
		task.wait(1)
		A.check((i % 2 == 1 and sal or rosa):GetAttribute("LookAt") == (i % 2 == 1 and "ROSA" or "SAL"), "who listens looks at the one who talks", sal:GetAttribute("LookAt"), rosa:GetAttribute("LookAt"))
	end
end)
local widest, near = 0, 99
local con = RunService.Heartbeat:Connect(function()
	local d = (rosa.HumanoidRootPart.Position - sal.HumanoidRootPart.Position).Magnitude
	if A.now() > 4 and not table.find(A.heard, "ROSA:Far") then widest, near = math.max(widest, d), math.min(near, d) end
end)
A.reached("ROSA", "Far", 30)
con:Disconnect()
A.check(widest < 5.5 and near > 1.9, "they stay together: nearest, widest", near, widest)
task.wait(1.5)
A.check((sal.HumanoidRootPart.Position - rosa.HumanoidRootPart.Position).Magnitude < 4, "Sal stands beside her", (sal.HumanoidRootPart.Position - rosa.HumanoidRootPart.Position).Magnitude)
-- Sal sits down at the table: he has to come from the side
A.order("SAL", "sit", "Chair", "sit_chair")
A.reached("SAL", "Chair", 20)
local r = sal.HumanoidRootPart
A.check(r.Anchored and (r.Position - Vector3.new(20, 3, 13.4)).Magnitude < 0.02 and r.CFrame.LookVector.Z < -0.99 and sal:GetAttribute("Pose") == "sit_chair" and sal:GetAttribute("Seat") == "Chair", "Sal sits", r.Position, r.CFrame.LookVector, sal:GetAttribute("Pose"))
-- Rosa shows the way
A.jumps = true
A.player(Vector3.new(-6, 0, 24))
task.wait(0.1) A.jumps = false
A.order("ROSA", "walk", "Corner", { speed = 4.5, lead = 14 })
task.wait(6)
local at = rosa.HumanoidRootPart.Position
A.check(rosa:GetAttribute("LookAt") == "you", "she waits and looks back", at)
task.wait(1.5)
A.check((rosa.HumanoidRootPart.Position - at).Magnitude < 0.3, "she stands", (rosa.HumanoidRootPart.Position - at).Magnitude)
task.spawn(A.walk, { Vector3.new(-14, 0, 4), Vector3.new(-26, 0, -22) }, 7)
A.reached("ROSA", "Corner", 25)
-- she follows
A.order("ROSA", "follow", "you", { near = 6 })
A.walk({ Vector3.new(-10, 0, -20), Vector3.new(10, 0, -20) }, 9)
task.wait(2.5)
local gap = (rosa.HumanoidRootPart.Position - Players:GetPlayers()[1].Character.HumanoidRootPart.Position).Magnitude
A.check(gap > 4.5 and gap < 9, "she keeps her distance", gap)
A.order("ROSA", "leave", "Gone", 6)
A.reached("ROSA", "Gone", 20)
task.wait(0.3)
A.check(not rosa.Parent and not A.Hub.first("ROSA"), "she is gone")
A.order("SAL", "walk", "Lamp", 3)
A.reached("SAL", "Lamp", 20)
A.check(not r.Anchored or sal:GetAttribute("Seat") == nil, "Sal got up", sal:GetAttribute("Seat"))
A.over()
