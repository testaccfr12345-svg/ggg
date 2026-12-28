-- secs 150
-- every word of the director, noises, somebody who lies there, the pause, a new try
Y.box("Wall", -2, 2, -30, -10, 0, 8) Y.box("Low", 10, 16, -22, -20.6, 0, 3.2)
Y.lamp("H", 0, 0, 40)
for n, m in { A1 = { -10, -10, -10, -20 }, A2 = { -10, -24, -20, -24 }, A3 = { 12, -26, 12, 0 }, Far = { 30, -30, 40, -30 }, Post = { 12, -24, 12, 0 }, Exit = { -40, -30, -50, -30 }, Tube = { 0, 0, 0, 5 } } do Y.mark(n, m[1], m[2], m[3], m[4]) end
Y.F.Marks.Tube.CFrame = CF(-20, 6, 4)
Y.area("BOX", 4, 24, -34, -14)
Y.data.loops = { LOOPER = { { mark = "A1", from = 1, to = 1.5, reach = true }, { mark = "A2", from = 1, to = 1.5, ["do"] = "search", act = "nod", reach = true } } }
Y.open(false)
Y.god = true
Y.player(-190, 190, -190, 230)
local plr = Players:GetPlayers()[1]
local at = {} -- WHO:mark -> times
Y.Hub.Reached:Connect(function(m, mark) local k = tostring(m:GetAttribute("Who")) .. ":" .. mark at[k] = (at[k] or 0) + 1 end)
local order = Y.Hub.order
-- 1. rounds
local a = Y.man("LOOPER", "Gunman", -10, -6, -10, -20, { group = "A", belt = true })
local acted = false
a:GetAttributeChangedSignal("Act"):Connect(function() if a:GetAttribute("Act") == "nod" then acted = true end end)
Y.check(a:GetAttribute("Drawn") == false, "gun in the belt")
Y.wait(function() return (at["LOOPER:A2"] or 0) >= 2 end, 40, "two rounds")
Y.check(acted, "does what the round says")
Y.check(Y.st(a) == "calm" and (a.HumanoidRootPart.Position - V(-10, 3, -24)).Magnitude < 0.3, "exactly on his mark", a.HumanoidRootPart.Position)
task.wait(0.9)
Y.check(a.HumanoidRootPart.CFrame.LookVector.X < -0.9, "looks where the mark looks", a.HumanoidRootPart.CFrame.LookVector)
-- 2. a noise
Y.Hub.noise(V(-20, 1, 0), 40)
Y.wait(function() return Y.st(a) == "curious" end, 1, "he heard it")
Y.check(a:GetAttribute("Drawn") == true, "the gun is out")
Y.wait(function() return (a.HumanoidRootPart.Position - V(-20, 3, 0)).Magnitude < 7 end, 12, "he goes there")
Y.wait(function() return Y.st(a) == "calm" end, 12, "calm again")
-- 3. words
order("LOOPER", "stop") task.wait(0.3)
order("LOOPER", "act", "look_around", { len = 1 }) task.wait(0.2)
Y.check(a:GetAttribute("Act") == "look_around", "acts") task.wait(1.2)
Y.check(a:GetAttribute("Act") == nil, "and the act ends")
order("LOOPER", "shoot", "Tube", 3) task.wait(0.2)
Y.check(a:GetAttribute("Aim") == true, "gun up for the lamp") task.wait(3)
Y.check(a:GetAttribute("Aim") == false, "and down again")
order("LOOPER", "aim", "you") task.wait(0.3)
local c0 = Y.Senses.count.shots
Y.check(a:GetAttribute("Aim") == true, "aims at you") task.wait(1.5)
Y.check(Y.Senses.count.shots == c0, "without a shot")
order("LOOPER", "aim", false) order("LOOPER", "fire", "on")
order("LOOPER", "walk", "A3", 4.5)
Y.wait(function() return at["LOOPER:A3"] end, 14, "walks to a mark")
order("LOOPER", "sit", "A1")
Y.wait(function() return a:GetAttribute("Seat") == "A1" end, 16, "sits")
order("LOOPER", "stand") task.wait(0.1)
Y.check(a:GetAttribute("Seat") == nil, "gets up")
Y.player(-190, 190, -190, 230) order("LOOPER", "calm") order("LOOPER", "place", "Exit") task.wait(0.3) -- far away from what comes now
Y.say("LOOPER is at", a.HumanoidRootPart.Position, a.HumanoidRootPart.CFrame.LookVector)
-- 4. somebody lies there
local b = Y.man("LIES", "Soldier", -10, -14, -10, -30, { group = "B" })
local c = Y.man("FINDS", "Soldier", 12, -27, 12, -40, { group = "B" })
local third = Y.man("THIRD", "Soldier", 34, -8, 60, -8, { group = "B" })
task.wait(0.5)
b.Humanoid.Health = 0
task.wait(1.2)
Y.check(Y.st(c) == "calm", "a wall between them: he knows nothing", Y.st(c))
order("FINDS", "walk", "A1", 4.5)
Y.wait(function() return Y.news["found:LIES"] end, 20, "he finds him")
Y.check(Y.st(c) == "search", "searches", Y.st(c))
Y.wait(function() return Y.st(third) == "search" end, 6, "and tells the other one")
Y.wait(function() return Y.st(c) == "calm" and Y.st(third) == "calm" end, 60, "they give up")
task.wait(3)
Y.check(Y.Stealth.level("B") == 1, "stays careful", Y.Stealth.level("B"))
Y.check(c:GetAttribute("Wary") == true, "gun half up from now on")
third:Destroy()
-- 5. headlights
order("FINDS", "attack") task.wait(1)
order("FINDS", "calm") task.wait(0.2)
Y.player(12, 14, 12, -20)
order("FINDS", "place", "A3") task.wait(0.2)
order("FINDS", "attack")
Y.wait(function() return Y.Senses.count.shots > c0 end, 5, "he shoots")
local list = Y.Stealth.dazzle(V(12, 3, 10), V(0, 0, -1), 80, 30, 3)
Y.check(#list == 1 and c:GetAttribute("Dazzled") ~= nil, "headlights in his face", #list)
task.wait(0.3)
Y.Hub.order("LOOPER", "fire", "off") -- only he counts here
local c1 = Y.Senses.count.shots
task.wait(2.4)
Y.check(Y.Senses.count.shots == c1, "blind for three seconds", Y.Senses.count.shots - c1)
Y.wait(function() return Y.Senses.count.shots > c1 end, 6, "then he shoots again")
-- 6. a post, an area
order("FINDS", "hold", "Post", 4)
Y.wait(function() return (c.HumanoidRootPart.Position - V(12, 3, -24)).Magnitude < 5 end, 8, "to his post")
local far = 0
for _ = 1, 40 do task.wait(0.1) far = math.max(far, ((c.HumanoidRootPart.Position - V(12, 3, -24)) * V(1, 0, 1)).Magnitude) end
Y.check(far < 5, "stays at his post", far)
order("FINDS", "hold", nil) order("FINDS", "area", "BOX")
local out = 0
for _ = 1, 60 do task.wait(0.1) local p = c.HumanoidRootPart.Position if p.X < 3 or p.X > 25 or p.Z < -35 or p.Z > -13 then out += 1 end end
Y.check(out == 0, "stays in his area", out)
-- 7. the pause: nothing moves, nobody shoots, his clock goes on where it stopped
local n0, p0, s0 = Y.Hub.now(), nil, Y.Senses.count.shots + Y.Senses.count.pins
Y.Hub.pause(true) task.wait(0.15)
p0 = c.HumanoidRootPart.Position n0 = Y.Hub.now() s0 = Y.Senses.count.shots + Y.Senses.count.pins
task.wait(2)
Y.check((c.HumanoidRootPart.Position - p0).Magnitude < 0.05 and Y.Hub.now() == n0 and Y.Senses.count.shots + Y.Senses.count.pins == s0, "the pause stops everything")
Y.Hub.pause(false)
-- 8. he has had enough
local d = Y.man("MEMO", "Gunman", -30, -10, -30, 10, { group = "C", scared = true, exit = "Exit" })
Y.player(-30, 10, -30, -10)
order("MEMO", "attack") task.wait(0.8)
order("MEMO", "flee", "Exit")
Y.wait(function() return at["MEMO:MemoTurns"] end, 6, "he turns")
Y.wait(function() return at["MEMO:Exit"] end, 12, "and is gone")
Y.player(-190, 190, -190, 230) order("LOOPER", "calm")
order("LOOPER", "leave", "Far", 10)
Y.wait(function() return a.Parent == nil end, 20, "walks away for good")
-- 9. a new try
Y.player(-190, 190, -190, 230)
Y.Hub.clear() task.wait(0.2)
Y.check(#Y.Hub.men() == 0 and next(Y.Senses.men) == nil and #Y.Senses.lying == 0 and Y.Stealth.level("B") == 0, "nobody remembers anything")
local e = Y.man("NEW", "Uzi", 0, -40, 0, 0, { group = "B" }) task.wait(0.5)
Y.check(Y.st(e) == "calm", "a new man is calm", Y.st(e))
Y.over()
