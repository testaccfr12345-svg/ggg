-- secs 100
-- use m1arena
-- Mission 1: Memo finds Beto. He looks around there, is afraid from now on, and goes on with his round: he does not know where you are
A.player(Vector3.new(40, 0, 126), Vector3.new(40, 0, 140))
local beto = M.spawn("BETO")
task.wait(0.5)
A.jumps = true
A.order("BETO", "place", "BetoPhone")
task.wait(0.3)
A.jumps = false
A.Hub.gone(beto, "choke")
local d = D.men.MEMO
local m = A.man("MEMO", d.kind, d.at[1], d.at[2], d.at[3], d.look[1], d.look[3], { Group = "MEMO", sees = d.sees, k = d.k, hearWalk = d.hearWalk, hearRun = d.hearRun, health = d.health, light = true, scared = true, exit = "MemoOut" })
if not m then A.over() return end
local r, hunts = m.HumanoidRootPart, false
m:GetAttributeChangedSignal("State"):Connect(function() hunts = hunts or m:GetAttribute("State") == "combat" or m:GetAttribute("State") == "alert" end)
A.order("MEMO", "loop")
A.wait(function() return m:GetAttribute("State") == "search" end, 20, "he finds Beto")
A.wait(function() return m:GetAttribute("State") == "calm" end, 40, "he looked everywhere")
A.wait(function() return (r.Position - A.spot("Memo4").Position - Vector3.new(0, 2.5, 0)).Magnitude < 1.5 end, 45, "Memo at his fourth mark")
A.check(not hunts, "nobody told him where you are")
A.over()
