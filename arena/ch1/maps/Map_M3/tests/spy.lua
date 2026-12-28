-- secs 75
task.wait(1)
local map = workspace.Map_M3
A.top = map workspace:SetAttribute("MapReady", "Map_M3")
local n = 0
for i = 1, 40 do local m = map.Marks:FindFirstChild("Run" .. i) if m then n = i local f = m.Position - Vector3.new(0, 0.2, 0) local l = f + m.CFrame.LookVector * 5 A.mark("Run" .. i, f.X, f.Y, f.Z, l.X, l.Z, m:GetAttributes()) end end
A.jumps = true
A.player(Vector3.new(14, 40, 14), Vector3.new(50, 37, 14))
local char = Players:GetPlayers()[1].Character
char.HumanoidRootPart.Anchored = true
local m = A.man("CAP", "Actor", 53.4, 37, 13.4, 53, 30)
local r = m.HumanoidRootPart
task.wait(0.5)
A.order("CAP", "escape", "Run1", { near = 24 })
local t0, way, low = A.now(), {}, 99
local con = RunService.Heartbeat:Connect(function() table.insert(way, r.Position) low = math.min(low, r.Position.Y - 3) if #way > 66 then char:PivotTo(CFrame.new(way[#way - 66])) end end)
for i = 2, n do A.reached("CAP", "Run" .. i, 9) print("[bot] at Run" .. i, string.format("%.1f", A.now() - t0), (r.Position - Vector3.new(0, 3, 0))) end
con:Disconnect()
A.check(low > 29, "never lower than the lowest roof", low)
A.say("spy needs", A.now() - t0)
