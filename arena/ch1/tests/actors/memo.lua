-- secs 170
-- use m1arena
-- Mission 1: Memo (kind Gunman, brain of the job BRAINS) walks in with his flashlight, finds Beto, goes on through the alley, sees you in the yard, shoots, gets afraid and runs away
A.player(Vector3.new(13.5, 0, -52), Vector3.new(0, 0, 0))
local beto = M.spawn("BETO")
task.wait(0.5)
A.order("BETO", "place", "BetoPhone")
task.wait(0.3)
A.Hub.gone(beto, "choke")
A.player(Vector3.new(40, 0, 116), Vector3.new(40, 0, 140)) -- behind the truck in the yard
local d = D.men.MEMO
local m = A.man("MEMO", d.kind, d.at[1], d.at[2], d.at[3], d.look[1], d.look[3], { Group = "MEMO", sees = d.sees, k = d.k, hearWalk = d.hearWalk, hearRun = d.hearRun, health = d.health, light = true, scared = true, exit = "MemoOut" })
if not m then A.over() return end
local r = m.HumanoidRootPart
local been, order = {}, {}
local c = RunService.Heartbeat:Connect(function()
	for i = 1, 10 do
		if not been[i] and (r.Position - A.spot("Memo" .. i).Position - Vector3.new(0, 2.5, 0)).Magnitude < 1.5 then been[i] = true table.insert(order, i) A.say("MEMO at", i, "light", m:GetAttribute("Light"), "bark", m:GetAttribute("BarkGroup"), m:GetAttribute("Talk")) end
	end
end)
A.order("MEMO", "loop")
A.wait(function() return been[8] end, 90, "Memo at his eighth mark")
A.say("order of marks", table.concat(order, " "))
A.player(Vector3.new(14, 0, 52), Vector3.new(9, 0, 50))
A.wait(function() return m:GetAttribute("State") == "combat" or m:GetAttribute("State") == "alert" end, 8, "he sees you")
A.reached("MEMO", "MemoTurns", 40)
A.reached("MEMO", "MemoOut", 25)
c:Disconnect()
A.over()
