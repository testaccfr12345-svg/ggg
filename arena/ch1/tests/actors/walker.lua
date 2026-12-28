-- secs 60
-- the legs alone: round a corner, through a door, onto a chair, over a gap, along a plank, two people meeting
A.box("floor", -40, 40, -40, 40, -2, 0)
local Walker = require(SSS.Walker) -- a copy of its own is fine here: nobody else uses it in this test
A.box("wall", -10, 10, 0, 1, 0, 10)
A.box("wallL", -20, -14, 0, 1, 0, 10)
A.box("wallR", 14, 30, 0, 1, 0, 10)
A.box("door1", 20, 22, 10, 11, 0, 10) A.box("door2", 26, 28, 10, 11, 0, 10)
A.box("table", -3, 3, 14, 17, 0, 3)
A.box("chair", -1, 1, 17.4, 19.2, 0, 1.5)
local men = workspace:FindFirstChild("Enemies") or Instance.new("Folder") men.Name, men.Parent = "Enemies", workspace
local function man(name, x, z, yaw)
	local m = Walker.body("Nobody", CFrame.new(x, 0, z) * CFrame.Angles(0, yaw or 0, 0), men)
	m.Name = name
	A.track(m, name)
	return m, Walker.new(m)
end
local m1, w1 = man("Ann", 0, -10)
local m2, w2 = man("Bob", 0, -20, math.pi)
local steps = { w1, w2 }
RunService.Heartbeat:Connect(function(dt) for _, w in steps do w:step(dt) end end)
task.wait(1)
A.check(m1.HumanoidRootPart.Anchored, "a man who stands is fixed")
local over = {}
local function go(w, name, goal, o)
	o = o or {}
	o.done = function(ok) over[name] = ok and "yes" or "no" end
	over[name] = nil
	w:go(goal, o)
end
go(w1, "a", Vector3.new(0, 0, 10), { speed = 3 })
A.wait(function() return over.a end, 20, "Ann around the wall")
local at = m1.HumanoidRootPart.Position
A.check(over.a == "yes" and (at - Vector3.new(0, 3, 10)).Magnitude < 0.15, "exact place", at, "speed", m1.HumanoidRootPart.AssemblyLinearVelocity.Magnitude)
local turned
w1:turn(Vector3.new(0, 0, -100), function() turned = true end)
A.wait(function() return turned end, 3, "turn")
A.check(m1.HumanoidRootPart.CFrame.LookVector.Z < -0.99, "turned around", m1.HumanoidRootPart.CFrame.LookVector)
-- through the door, meeting Bob who comes the other way
A.jumps = true w2:put(CFrame.new(24, 0, 20) * CFrame.Angles(0, 0, 0))
go(w1, "a", Vector3.new(24, 0, 24), { speed = 4 })
go(w2, "b", Vector3.new(-5, 0, 9), { speed = 4 })
A.wait(function() return over.a and over.b end, 25, "two through one door")
A.check(over.a == "yes" and over.b == "yes", "met in the door", over.a, over.b)
-- sits down behind the table: comes from the side, glides in
go(w2, "b", Vector3.new(3.2, 0, 19), { speed = 3 })
A.wait(function() return over.b end, 15, "to the chair")
local sat
w2:glide(CFrame.lookAt(Vector3.new(0, 0, 18.3), Vector3.new(0, 0, 0)), 1.1, function() sat = true end, true)
A.wait(function() return sat end, 3, "sits")
A.check(m2.HumanoidRootPart.Anchored and (m2.HumanoidRootPart.Position - Vector3.new(0, 3, 18.3)).Magnitude < 0.01 and m2.Torso.CollisionGroup ~= "Ghost", "sits on the chair", m2.HumanoidRootPart.Position, m2.Torso.CollisionGroup)
task.wait(1)
local up
w2:glide(CFrame.lookAt(Vector3.new(3.2, 0, 19), Vector3.new(10, 0, 19)), 0.9, function() up = true end)
A.wait(function() return up end, 3, "gets up")
task.wait(0.2)
A.check(math.abs(m2.HumanoidRootPart.Position.Y - 3) < 0.05, "stands on the floor again", m2.HumanoidRootPart.Position.Y)
-- a gap between two roofs, run and jump, 3 lower
A.box("roof1", 50, 70, -40, -30, 8, 20) A.box("roof2", 80, 100, -40, -30, 8, 17)
A.jumps = true w1:put(CFrame.new(54, 20, -35) * CFrame.Angles(0, -math.pi / 2, 0))
local down
w1:go(Vector3.new(69, 20, -35), { speed = 19, through = true, done = function()
	A.say("takes off at", m1.HumanoidRootPart.Position, "speed", w1.speed)
	local T = w1:leap(Vector3.new(82, 17, -35), { speed = 19 }, function() down = true w1:go(Vector3.new(94, 17, -35), { speed = 19 }) end)
	A.say("flies", T)
end })
A.wait(function() return down end, 6, "lands")
A.say("landed at", m1.HumanoidRootPart.Position)
task.wait(1.6)
A.check((m1.HumanoidRootPart.Position - Vector3.new(94, 20, -35)).Magnitude < 0.3, "runs on and stops", m1.HumanoidRootPart.Position)
A.over()
