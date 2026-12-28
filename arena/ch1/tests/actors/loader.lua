-- secs 150
-- use m1arena
-- Mission 1: the loader puts prices on Marco's tools, carries a box beside the door, looks out, goes back. Then you make a noise, then he sees you, then it is too much for him
A.player(Vector3.new(13.5, 0, -52), Vector3.new(0, 0, 0)) -- far away, nobody sees you there
local m = M.spawn("LOADER")
local r = m.HumanoidRootPart
local seen, order = {}, {}
local function note() local a = m:GetAttribute("Act") if order[#order] ~= a then table.insert(order, a) end seen[a] = (seen[a] or 0) + 1 end
m:GetAttributeChangedSignal("ActAt"):Connect(note)
local carried = false
m:GetAttributeChangedSignal("Hold"):Connect(function() if m:GetAttribute("Hold") == "box" then task.wait(0.3) carried = m:GetAttribute("NoGrab") == true end end)
task.wait(1)
A.check(m:GetAttribute("Pose") == "work_bench" and m:GetAttribute("NoGrab") == nil, "works at the bench, one may take him from behind")
local function boxes() local f = workspace:FindFirstChild("Loose") return f and #f:GetChildren() or 0 end
A.wait(function() return boxes() == 1 end, 25, "the first box beside the door")
A.check(carried, "nobody grabs him while he carries")
A.wait(function() return (r.Position - Vector3.new(6, 3, 64.6)).Magnitude < 0.4 and r.CFrame.LookVector.Z < -0.9 end, 8, "he looks out of the door")
A.say("looks out at", r.Position)
A.wait(function() return (r.Position - Vector3.new(3.5, 3, 74)).Magnitude < 0.4 and r.CFrame.LookVector.Z > 0.95 end, 12, "back at the bench")
A.say("one round took", A.now() - 1, "order", table.concat(order, " "))
-- a bottle breaks outside: he looks, goes there, comes back
A.Hub.noise(Vector3.new(6, 1, 55), 30)
A.wait(function() return m:GetAttribute("State") == "curious" end, 1, "curious")
A.wait(function() return m:GetAttribute("State") == "calm" end, 25, "calm again")
A.say("calm again at", r.Position)
A.wait(function() return boxes() == 2 end, 45, "goes on with the second box")
-- you walk in while he carries the third one: the box falls, he talks first
A.wait(function() return m:GetAttribute("Hold") == "box" end, 45, "the third box")
task.wait(0.6)
A.jumps = true
A.player(Vector3.new(8, 0, 56), Vector3.new(6, 0, 70))
task.wait(0.1) A.jumps = false
A.wait(function() return m:GetAttribute("State") == "warn" end, 8, "he has seen you")
task.wait(0.2)
A.check(m:GetAttribute("Hold") == "none" and boxes() == 3, "he let the box fall", m:GetAttribute("Hold"), boxes())
A.check(m:GetAttribute("LookAt") == "you" and m:GetAttribute("NoGrab") == nil, "looks at you", m:GetAttribute("LookAt"))
A.wait(function() return m:GetAttribute("State") == "combat" end, 9, "three seconds and it is enough")
A.wait(function() return m:GetAttribute("Duel") == true end, 6, "the fists begin")
local gap = ((r.Position - Players:GetPlayers()[1].Character.HumanoidRootPart.Position) * Vector3.new(1, 0, 1)).Magnitude
A.check(gap < 8.2 and r.Anchored and m.Torso.CollisionGroup == "Held" and m:GetAttribute("Man") == "bull", "handed over to the fists", gap, m.Torso.CollisionGroup, m:GetAttribute("Man"))
task.wait(1.5)
A.Hub.gone(m, "fists")
task.wait(0.2)
A.check(m:GetAttribute("Dead") and A.Hub.first("LOADER") == nil, "he is down")
A.over()
