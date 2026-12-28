-- secs 100
-- Mission 2: Goyo shovels salt from board to board and hums. When the hum breaks off he listens for 3 seconds: steps that nobody heard before are heard now. Then he sees you, has no gun, runs away and calls the others
A.box("ground", -60, 60, -60, 60, -2, 0)
A.box("heap3", -20, -12, 0, 14, 0, 6) A.box("heap4", 2, 12, 0, 14, 0, 6) A.box("wall", -60, 60, -41, -40, 0, 9)
for i, p in { { -7.6, 18, -5.4, 7 }, { -6.4, 13, -5, 0 }, { -5.4, 9, -5, -10 }, { -4.8, 23, -8, 16 } } do A.mark("GOYO" .. i, p[1], 0, p[2], p[3], p[4]) end
A.mark("Away1", 30, 0, -34, 30, -40) A.mark("Away2", -40, 0, 40, -60, 40)
local Senses = require(SSS.Senses)
local LOOPS = { GOYO = { { mark = "GOYO1", ["do"] = "shovel", times = 4 }, { mark = "GOYO2", ["do"] = "shovel" }, { mark = "GOYO3", ["do"] = "shovel" }, { mark = "GOYO4", ["do"] = "shovel" } } }
local loop = Senses.loop
Senses.loop = function(who) return LOOPS[who] or loop(who) end
A.player(Vector3.new(50, 0, 50), Vector3.new(0, 0, 0))
local m = A.man("GOYO", "Street", -7.6, 0, 18, -5.4, 7, { Group = "yard", flee = "Away" })
local r = m.HumanoidRootPart
local other = A.man("PAL", "Street", 20, 0, -30, 40, -30, { Group = "yard", temper = "guard" })
local acts, boards, breaks, at0 = {}, {}, {}, nil
m:GetAttributeChangedSignal("Hum"):Connect(function()
	if m:GetAttribute("Hum") then if at0 then table.insert(breaks, A.now() - at0) end at0 = nil elseif m:GetAttribute("State") == "calm" then at0 = A.now() acts.hark = (acts.hark or 0) + 1 end
end)
local c = RunService.Heartbeat:Connect(function() for i = 1, 4 do if (r.Position - A.spot("GOYO" .. i).Position - Vector3.new(0, 2.5, 0)).Magnitude < 0.3 then boards[i] = true end end end)
task.wait(1.5)
A.check(m:GetAttribute("Hum") == true and m:GetAttribute("Pose") == "sweep" and m:GetAttribute("Hold") == "shovel" and m:GetAttribute("Man") == nil, "he shovels and hums, and he is nobody to fight with")
A.wait(function() return acts.hark end, 34, "the hum breaks off")
A.check(m:GetAttribute("Hum") == nil and m:GetAttribute("Pose") == "stand", "quiet, and he stands still")
A.wait(function() return #breaks >= 1 end, 5, "it comes back by itself")
A.check(math.abs((breaks[1] or 0) - 3) < 0.25, "after 3 seconds", breaks[1])
A.wait(function() return boards[1] and boards[2] and boards[3] end, 30, "from board to board")
-- you walk 22 studs behind him: too far for his ears while he hums
local function steps(seconds) local s = A.now() + seconds local i = 0 while A.now() < s and m:GetAttribute("State") == "calm" do i += 1 A.walk({ Vector3.new(i % 2 == 0 and -14 or -10, 3, r.Position.Z + 21.5) }, 12) end end
A.wait(function() return m:GetAttribute("Hum") end, 5)
A.jumps = true A.player(Vector3.new(-12, 0, r.Position.Z + 22), Vector3.new(-12, 0, 60)) task.wait(0.1) A.jumps = false
steps(2.5)
A.check(m:GetAttribute("State") == "calm", "he hums and hears nothing")
local before = acts.hark or 0
A.wait(function() return (acts.hark or 0) > before end, 34, "the next pause")
task.wait(0.2)
steps(2.7)
A.wait(function() return m:GetAttribute("State") ~= "calm" end, 1, "now he hears you")
A.wait(function() return m:GetAttribute("State") == "combat" end, 8, "he sees you")
A.check(m:GetAttribute("Mood") == "afraid" and m:GetAttribute("Hum") == nil, "afraid")
A.wait(function() return table.find(A.heard, "GOYO:Away1") or table.find(A.heard, "GOYO:Away2") end, 16, "he runs away")
A.wait(function() return other:GetAttribute("State") ~= "calm" and other:GetAttribute("State") ~= "curious" end, 6, "the others know it")
A.check(m:GetAttribute("Duel") == nil, "never fights")
c:Disconnect()
A.over()
