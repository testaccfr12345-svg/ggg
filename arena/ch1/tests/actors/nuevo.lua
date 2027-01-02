-- secs 150
-- use m1arena
-- Mission 1: Nuevo tells his story under the balcony, then you come over the steps: he thinks it is Tito, then he talks to you with his hand at the pistol. Three ways out: you go, you come too close, or time is up
A.player(Vector3.new(20, 4, 100), Vector3.new(20, 4, 140))
local m = M.spawn("NUEVO")
local r = m.HumanoidRootPart
local acts = {}
m:GetAttributeChangedSignal("ActAt"):Connect(function() table.insert(acts, m:GetAttribute("Act")) A.say("ACT", m:GetAttribute("Act")) end)
task.wait(1)
A.order("NUEVO", "story", "NuevoStory")
A.reached("NUEVO", "NuevoStory", 9)
A.player(Vector3.new(20, 4, 112), Vector3.new(20, 4, 140)) -- on the balcony, upright: he does not see you there until his story is over
task.wait(0.6)
A.check(M.talk(m, { "R1", 1.0, "R2", 2.0, "R3", 2.4, "R4", 2.0, "R5" }, "calm"), "nobody disturbs his story")
A.check(table.find(acts, "draw") ~= nil, "he drew the pistol after R2", table.concat(acts, " "))
A.order("NUEVO", "loop")
A.player(Vector3.new(6.5, 4, 100), Vector3.new(6.5, 4, 124))
A.wait(function() return (r.Position - Vector3.new(34, 3, 144.5)).Magnitude < 0.4 end, 12, "back at his post")
-- the director: he has seen you
local cut, runs = 0, 0
A.Hub.Alarm:Connect(function(who, s)
	if who == m and s == "warn" then
		runs += 1
		local words = runs == 1 and { "C2", 0.6, "C3", 1.4, "C4", 1.0, "C5", 0.8, "C6" } or { "C2", 0.6, "C6" }
		task.spawn(function()
			if M.talk(m, words, "warn") and M.talk(m, { 5, "C7w" }, "warn") then A.order("NUEVO", "attack") A.say("ORDER attack") else cut += 1 end
		end)
	end
end)
-- 1. steps on the stairs behind the corner, then he sees you; you stand 14 away, listen until C5 and go away again
A.walk({ Vector3.new(6.5, 0, 125), Vector3.new(12, 0, 129), Vector3.new(22, 0, 136) }, 12)
A.wait(function() return m:GetAttribute("State") == "warn" end, 8, "he talks")
A.wait(function() return m:GetAttribute("Talk") == "C4" end, 14, "C4")
task.wait(0.2)
A.check(m:GetAttribute("Pose") == "atback", "at C4 his hand goes to the pistol at his back", m:GetAttribute("Pose"))
A.wait(function() return m:GetAttribute("Talk") == "C5" end, 8, "C5")
A.walk({ Vector3.new(12, 0, 129), Vector3.new(5, 0, 122), Vector3.new(6.5, 4, 113), Vector3.new(20, 4, 100) }, 16)
A.wait(function() return m:GetAttribute("State") == "calm" end, 18, "calm again")
A.check(cut == 1, "his talk was cut off when you left")
-- 2. you come back and walk right up to him: C7, and he comes
A.wait(function() return (r.Position - Vector3.new(34, 3, 144.5)).Magnitude < 0.5 or (r.Position - Vector3.new(35.8, 3, 146.6)).Magnitude < 0.5 end, 12, "at his post")
A.walk({ Vector3.new(6.5, 4, 113), Vector3.new(6.5, 0, 125), Vector3.new(16, 0, 131), Vector3.new(20, 0, 136) }, 12)
A.wait(function() return m:GetAttribute("State") == "warn" end, 8, "he talks again")
A.walk({ Vector3.new(29.5, 0, 142.5) }, 8)
A.wait(function() return m:GetAttribute("Duel") == true end, 5, "too close")
A.check(m:GetAttribute("Talk") == "C7" and m:GetAttribute("Man") == "rookie", "Don't.", m:GetAttribute("Talk"))
-- the fists lose you: he searches, sees you, comes again
task.wait(1)
A.jumps = true
A.player(Vector3.new(8, 0, 154), Vector3.new(30, 0, 140))
task.wait(0.1) A.jumps = false
m:SetAttribute("Duel", nil)
A.wait(function() return m:GetAttribute("State") == "combat" and m:GetAttribute("Duel") == nil end, 12, "comes after you again")
A.wait(function() return m:GetAttribute("Duel") == true end, 9, "and gets you")
m:SetAttribute("State", "beaten") -- as the fists do it when he gives up
A.Hub.gone(m, "beaten")
task.wait(0.3)
A.check(m.Parent ~= nil and not m:GetAttribute("Dead") and r.Anchored, "he gave up and lives")
A.over()
