-- secs 85
-- place Map_M1
-- the three men of Mission 1 on the real map (tools/build.py --map Map_M1), without the director: Beto's call and back to his seat, the loader's round, Nuevo's story. Nobody goes through a wall, nobody stays stuck
local boss = SSS:FindFirstChild("MissionServer") if boss then boss.Disabled = true boss:Destroy() end
task.wait(0.5)
A.Hub.clear()
workspace:SetAttribute("Mission", "M1")
A.map("Map_M1")
local D = require(RS.Missions.M1_Data)
for n, m in D.marks do local old = A.spot(n) if old then old:Destroy() end A.mark(n, m[1], m[2], m[3], m[4], m[5]) end -- as the director: the data wins
A.player(Vector3.new(13.5, 0.2, -52), Vector3.new(0, 0, 0))
local men = {}
for _, who in { "BETO", "LOADER", "NUEVO" } do
	local d = D.men[who]
	men[who] = A.man(who, d.kind, d.at[1], d.at[2], d.at[3], d.look[1], d.look[3], { Group = d.group or who, sees = d.sees, k = d.k, hearWalk = d.hearWalk, hearRun = d.hearRun, health = d.health })
end
local function at(who, mark, r) local a, b = men[who].HumanoidRootPart.Position, A.spot(mark).Position return ((a - b) * Vector3.new(1, 0, 1)).Magnitude < (r or 0.6) end
task.wait(3)
A.check(at("BETO", "BetoSeat") and men.BETO:GetAttribute("Seat") == "BetoSeat", "Beto sits on his crate")
A.order("BETO", "phone", "BetoPhone") A.order("NUEVO", "story", "NuevoStory")
local been = {}
local c = RunService.Heartbeat:Connect(function() for _, n in { "LoaderBench", "LoaderBoxes", "LoaderPile" } do if at("LOADER", n) then been[n] = true end end end)
A.wait(function() return at("BETO", "BetoPhone") end, 14, "Beto at the place where he always talks")
A.reached("NUEVO", "NuevoStory", 16)
task.wait(8)
A.order("BETO", "loop") A.order("NUEVO", "loop")
A.wait(function() return men.BETO:GetAttribute("Seat") == "BetoSeat" and at("BETO", "BetoSeat", 0.3) end, 16, "Beto on his seat again")
A.wait(function() return at("NUEVO", "NuevoPost") or at("NUEVO", "NuevoFire") end, 18, "Nuevo at his post again")
A.wait(function() return been.LoaderBench and been.LoaderBoxes and been.LoaderPile end, 30, "the loader at his three places")
for who, m in men do A.check(m:GetAttribute("State") == "calm", who, "calm, stands at", m.HumanoidRootPart.Position) end
c:Disconnect()
A.over()
