-- secs 110
task.wait(1)
local map = workspace.Map_M3
A.top = map workspace:SetAttribute("MapReady", "Map_M3")
local n = 0
for i = 1, 60 do local m = map.Marks:FindFirstChild("Run" .. i) if m then n = i local f = m.Position - Vector3.new(0, 0.2, 0) local l = f + m.CFrame.LookVector * 5 A.mark("Run" .. i, f.X, f.Y, f.Z, l.X, l.Z, m:GetAttributes()) end end
A.jumps = true
A.player(Vector3.new(14, 40, 14), Vector3.new(50, 37, 14))
local char = Players:GetPlayers()[1].Character
char.HumanoidRootPart.Anchored = true
local m = A.man("CAP", "Actor", 53.4, 37, 13.4, 53, 30)
local r = m.HumanoidRootPart
task.wait(0.5)
A.order("CAP", "escape", "Run1", { near = 24 })
local t0, way, low = A.now(), {}, 99
local BEHIND = 36 -- pictures (1/30 s) you are behind him: 1.2 s = about 24 studs
local rays = RaycastParams.new() rays.FilterType = Enum.RaycastFilterType.Include rays.FilterDescendantsInstances = { map }
local hidden, longest, where, all = 0, 0, nil, 0
local con = RunService.Heartbeat:Connect(function(dt)
	table.insert(way, r.Position) low = math.min(low, r.Position.Y - 3)
	if #way <= BEHIND then return end
	local eye = way[#way - BEHIND] + Vector3.new(0, 1.5, 0)
	char:PivotTo(CFrame.new(way[#way - BEHIND]))
	if workspace:Raycast(eye, r.Position - eye, rays) then hidden += dt all += dt if hidden > longest then longest, where = hidden, r.Position end else hidden = 0 end
end)
for i = 2, n do A.reached("CAP", "Run" .. i, 9) local sets = map.Marks["Run" .. i]:GetAttribute("Sets") if sets then map:SetAttribute("F_" .. sets, true) end print("[bot] at Run" .. i, string.format("%.1f", A.now() - t0), (r.Position - Vector3.new(0, 3, 0))) end
con:Disconnect()
A.check(low > 27.5, "never lower than the floor of the corridor (28)", low)
A.say("spy needs", A.now() - t0)
A.say("hidden behind something, all and the longest time in one go", all, longest, where)
A.check(longest < 5, "never 5 s out of sight", longest)
