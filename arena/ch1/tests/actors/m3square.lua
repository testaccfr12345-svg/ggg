-- secs 75
-- place Map_M3
-- Mission 3: the 14 people of the real square live 25 seconds, then it bangs on the roof: they go home, at the second bang they run. Nobody stays stuck at a stall
A.map("Map_M3")
local cam = require(RS.Places).mark("Nest").Position
A.player(cam, cam + Vector3.new(0, 0, -10))
local at = require(RS.Places).mark("SqStand1").Position
local S = A.man("SQUARE", "Crowd", at.X, at.Y, at.Z, at.X, at.Z + 5, { marks = "Sq" })
if not S then A.over() return end
local function folk() local t = {} for _, m in workspace.Crowd:GetChildren() do if m:IsA("Model") then table.insert(t, m) end end return t end
local n = 0
for _, m in folk() do n += 1 A.track(m, m.Name .. "_" .. n) end
A.check(n == 14, "people on the square", n)
local moved = {}
local from = {}
for _, m in folk() do from[m] = m.HumanoidRootPart.Position end
task.wait(25)
local walkers = 0
for m, p in from do if (m.HumanoidRootPart.Position - p).Magnitude > 3 then walkers += 1 end end
A.check(walkers >= 2, "some walk their round", walkers)
A.say("SHOT far")
A.Hub.noise(cam + Vector3.new(0, 3, 0), 200)
task.wait(5)
local going, running = 0, 0
for _, m in folk() do local v = m.HumanoidRootPart.AssemblyLinearVelocity.Magnitude if v > 8 then running += 1 elseif v > 2 then going += 1 end end
A.check(going >= 5 and running <= 2, "they go home", going, running)
A.say("SHOT again")
A.Hub.noise(cam + Vector3.new(0, 3, 0), 200)
A.wait(function() for _, m in folk() do if m:GetAttribute("Pose") ~= "crouch" then return false end end return #folk() <= 3 end, 22, "the square is empty, who is left hides")
for _, m in folk() do A.say("still there", m.Name, m:GetAttribute("Pose"), m.HumanoidRootPart.Position) end
for _, m in folk() do A.check(m:GetAttribute("Pose") == "crouch", m.Name, "hides") end
A.over()
