-- secs 140
-- men of the street without a story: a noise, a friend who is called, a worker who runs away and tells the others, a grab that fails, a bullet, a pause in the middle of sitting down and of a jump
A.box("ground", -60, 60, -60, 60, -2, 0)
A.box("wall", -20, 20, 0, 1, 0, 10)
A.mark("Door1", 50, 0, 50) A.mark("Door2", -50, 0, 50) A.mark("Stool", 30, 0, 20, 30, 0) A.mark("Jump1", -40, 0, -20) A.mark("Jump2", -30, 0, -20, nil, nil, { By = "jump" }) A.mark("Jump3", -20, 0, -20)
A.player(Vector3.new(0, 0, -50), Vector3.new(0, 0, 0))
local plr = Players:GetPlayers()[1]
local function near(m, x, z, r) return ((m.HumanoidRootPart.Position - Vector3.new(x, 3, z)) * Vector3.new(1, 0, 1)).Magnitude < r end
local g1 = A.man("G1", "Street", -10, 0, 20, -10, 40, { Group = "gang", temper = "guard" })
local g2 = A.man("G2", "Street", 14, 0, 24, 14, 40, { Group = "gang", temper = "guard" })
task.wait(1)
-- a bottle behind him
A.Hub.noise(Vector3.new(-26, 0.5, 12), 25)
A.wait(function() return g1:GetAttribute("State") == "curious" end, 1, "he hears it")
A.check(g2:GetAttribute("State") == "calm", "the other one is too far away")
A.wait(function() return near(g1, -26, 12, 7) end, 12, "goes and looks")
A.wait(function() return g1:GetAttribute("State") == "calm" end, 12, "nothing there")
A.wait(function() return near(g1, -10, 20, 0.5) and g1.HumanoidRootPart.CFrame.LookVector.Z > 0.95 end, 12, "back on his place, looks where he looked")
-- he sees you: warns, then fights and calls the other one
A.jumps = true A.player(Vector3.new(-10, 0, 48), Vector3.new(0, 0, 0)) task.wait(0.1) A.jumps = false
A.wait(function() return g1:GetAttribute("State") == "warn" end, 8, "he warns you")
A.wait(function() return g1:GetAttribute("State") == "combat" end, 8, "then it is enough")
A.wait(function() return g2:GetAttribute("State") == "search" or g2:GetAttribute("State") == "combat" or g2:GetAttribute("State") == "warn" end, 4, "the other one heard him")
A.wait(function() return g1:GetAttribute("Duel") end, 8, "fists")
-- somebody grabs the second one from behind, and has to let him go
A.wait(function() return not g2:GetAttribute("NoGrab") end, 4, "g2 slow enough")
A.check(A.Hub.hold(g2, true) and g2.HumanoidRootPart.Anchored, "he is held")
local at = g2.HumanoidRootPart.Position
task.wait(1.5)
A.check((g2.HumanoidRootPart.Position - at).Magnitude < 0.01, "and does not move")
g2:SetAttribute("Stun", Clock.now() + 1.2) A.Hub.hold(g2, false)
task.wait(0.6)
A.check(g2.HumanoidRootPart.AssemblyLinearVelocity.Magnitude < 0.5, "dazed")
A.wait(function() return g2:GetAttribute("State") == "combat" end, 2, "then he comes")
-- a bullet
A.jumps = true A.player(Vector3.new(0, 0, -50), Vector3.new(0, 0, 0)) task.wait(0.1) A.jumps = false
g1:SetAttribute("Duel", nil)
A.order("gang", "calm")
A.wait(function() return g1:GetAttribute("State") == "calm" and g2:GetAttribute("State") == "calm" end, 2, "calm by order")
g2:SetAttribute("HitFrom", Vector3.new(0, 3, -50)) g2.Humanoid:TakeDamage(34)
A.wait(function() return g2:GetAttribute("State") == "combat" end, 1, "hit: he comes")
g2.Humanoid:TakeDamage(200)
A.wait(function() return g2:GetAttribute("Dead") end, 1, "dead")
A.check(g2.HumanoidRootPart.Anchored and not g2.Torso.CanCollide and A.Hub.first("G2") == nil, "lies there, nobody trips over him")
A.wait(function() return g1:GetAttribute("State") == "search" or g1:GetAttribute("State") == "combat" end, 12, "the first one finds him or hears him fall")
A.Hub.gone(g1, "choke")
-- a worker: runs to the door that is farther from you
local w = A.man("W", "Street", 20, 0, -20, 20, -40, { Group = "gang", temper = "worker", flee = "Door" })
A.wait(function() return w:GetAttribute("State") == "combat" end, 9, "he sees you")
A.check(w:GetAttribute("Mood") == "afraid", "afraid")
A.wait(function() return table.find(A.heard, "W:Door1") or table.find(A.heard, "W:Door2") end, 14, "at a door")
A.check(w:GetAttribute("Pose") == "crouch" and w:GetAttribute("Duel") == nil, "hides there, never fights")
-- the pause: everything stops where it is and goes on
local s = A.man("SIT", "Actor", 24, 0, 20, 30, 20)
A.order("SIT", "sit", "Stool", "sit_stool")
A.wait(function() return s:GetAttribute("Act") == "sit_down" end, 9, "sits down")
task.wait(0.4)
A.Hub.pause(true)
at = s.HumanoidRootPart.Position
task.wait(2)
A.check((s.HumanoidRootPart.Position - at).Magnitude < 0.01, "stands still in the pause", at)
A.Hub.pause(false)
A.reached("SIT", "Stool", 3)
local j = A.man("JUMP", "Actor", -44, 0, -20, 0, -20)
A.order("JUMP", "escape", "Jump1")
A.wait(function() return j:GetAttribute("Act") == "jump" end, 6, "jumps")
task.wait(0.2)
A.Hub.pause(true)
at = j.HumanoidRootPart.Position
task.wait(1)
A.check((j.HumanoidRootPart.Position - at).Magnitude < 0.01 and at.Y > 3.3, "hangs in the air in the pause", at)
A.Hub.pause(false)
A.reached("JUMP", "Jump3", 4)
task.wait(0.5)
A.check(math.abs(j.HumanoidRootPart.Position.Y - 3) < 0.05, "and lands", j.HumanoidRootPart.Position)
-- everybody is taken away: nothing is left over
A.Hub.clear()
task.wait(0.3)
A.check(A.Hub.alive() == 0 and #workspace.Enemies:GetChildren() == 0, "nobody left", A.Hub.alive(), #workspace.Enemies:GetChildren())
A.over()
