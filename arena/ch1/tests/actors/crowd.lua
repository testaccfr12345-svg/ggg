-- secs 90
-- a square with fourteen people: two pairs, two on their round, two at a table, two on the phone, the rest stands. A shot far away, then one close by
A.box("ground", -60, 60, -60, 60, -2, 0)
A.box("house N", -60, 60, 50, 60, 0, 20) A.box("house W", -60, -50, -60, 50, 0, 20) A.box("house E1", 50, 60, -60, -6, 0, 20) A.box("house E2", 50, 60, 6, 50, 0, 20)
A.box("fountain", -5, 5, -5, 5, 0, 3) A.box("table", 19, 21.4, 9, 11.4, 0, 3) A.box("stall", -30, -22, 20, 26, 0, 4)
A.mark("SqPairA1", -14, 0, 10, -11.2, 10) A.mark("SqPairA2", -11.2, 0, 10, -14, 10) A.mark("SqPairB1", 12, 0, -20, 12, -17.2) A.mark("SqPairB2", 12, 0, -17.2, 12, -20)
for i, p in { { -20, -12 }, { 20, -12 }, { 24, 18 }, { 0, 24 }, { -18, 16 }, { -24, 0 } } do A.mark("SqWalkA" .. i, p[1], 0, p[2], 0, 0) end
A.mark("SqSit1", 20.2, 0, 7.6, 20.2, 20) A.mark("SqSit2", 20.2, 0, 12.8, 20.2, 0) A.box("chair1", 19.4, 21, 6.8, 8.4, 0, 1.5) A.box("chair2", 19.4, 21, 12, 13.6, 0, 1.5)
A.mark("SqPhone1", 34, 0, 30, 0, 0) A.mark("SqPhone2", -38, 0, -30, 0, 0)
A.mark("SqStand1", -26, 0, 18, -26, 23) A.mark("SqStand2", 7, 0, 3, 0, 0, { Act = "feed", Who = "PIGEONS", Body = "CIV_M2" }) A.mark("SqStand3", 30, 0, -30, 0, 0) A.mark("SqStand4", 0, 0, 40, 0, 0)
A.mark("SqExit1", 54, 0, 0, 60, 0) A.mark("SqExit2", -20, 0, -56, -20, -60) A.mark("SqExit3", 25, 0, -56, 25, -60) A.mark("SqHide1", -20, 0, 28, -26, 20)
A.player(Vector3.new(-56, 0, -58)) -- far away in the corner
local plr = Players:GetPlayers()[1]
local top, part = A.man("SQUARE", "Crowd", 0, 0, 0, 0, -10, { marks = "Sq", people = 14, hears = 200 })
local folk = {}
for _, c in workspace.Crowd:GetChildren() do if c:IsA("Model") then table.insert(folk, c) A.track(c, (c:GetAttribute("Who") or c.Name) .. "_" .. #folk) end end
A.check(#folk == 14, "people on the square:", #folk)
local sit, chat = 0, 0
local poses = {}
local spared = true
for _, c in folk do local p = c:GetAttribute("Pose") poses[p] = (poses[p] or 0) + 1 spared = spared and c:GetAttribute("Spare") and CS:HasTag(c, "Person") end
A.check(spared, "nobody can hurt them")
for k, v in poses do A.say("pose", k, v) end
A.check(poses.sit_chair == 2 and poses.feed == 1, "two sit, one feeds the birds")
local talks, listens = 0, 0
for _, c in folk do c:GetAttributeChangedSignal("ActAt"):Connect(function() local a = c:GetAttribute("Act") if a == "talk" then talks += 1 elseif a == "listen" then listens += 1 end end) end
task.wait(24)
A.check(talks > 10 and listens > 10, "they talk and listen", talks, listens)
local moving = 0
for _, c in folk do if not c.HumanoidRootPart.Anchored then moving += 1 end end
A.check(moving <= 3, "only who walks costs something, not fixed:", moving)
-- a shot 50 studs away
A.say("SHOT far")
plr:SetAttribute("ShotPos", Vector3.new(-56, 3, -58)) plr:SetAttribute("ShotAt", Clock.now())
task.wait(3)
local fast, slow = 0, 0
for _, c in folk do local v = c.HumanoidRootPart.AssemblyLinearVelocity.Magnitude if v > 8 then fast += 1 elseif v > 3.6 then slow += 1 end end
A.check(slow >= 5 and fast <= 3, "they leave, fast but not running: walking", slow, "running", fast)
A.say("SHOT near")
plr:SetAttribute("ShotAt", Clock.now())
task.wait(1.6)
fast = 0
for _, c in folk do if c.Parent and c.HumanoidRootPart.AssemblyLinearVelocity.Magnitude > 8 then fast += 1 end end
A.check(fast >= 7, "now they run:", fast)
A.wait(function() local n = 0 for _, c in folk do if c.Parent then n += 1 end end return n <= 1 end, 20, "the square is empty")
local left = {}
for _, c in folk do if c.Parent then table.insert(left, c.Name .. " " .. tostring(c:GetAttribute("Pose"))) end end
A.say("still there:", table.concat(left, ", "))
A.Hub.clear("SQUARE")
task.wait(0.2)
A.check(#workspace.Crowd:GetChildren() == 0, "cleared")
-- after a fall the director fills it again
A.Hub.spawn(part)
task.wait(0.5)
A.check(#workspace.Crowd:GetChildren() == 15, "filled again", #workspace.Crowd:GetChildren())
A.over()
