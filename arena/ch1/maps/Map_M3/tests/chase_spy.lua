-- server half of chase.py: the real spy in front of the real controller. Says how far you are behind him at every third mark
task.wait(0.4)
A.map("Map_M3")
local map = A.top
local n = 0
while map.Marks:FindFirstChild("Run" .. n + 1) do n += 1 end
local o = map.Marks.SpyOut.Position
local m = A.man("SPY", "Actor", o.X, o.Y - 0.2, o.Z, 40, 14)
local r = m.HumanoidRootPart
workspace:SetAttribute("SpyBorn", true)
local char = Players:GetPlayers()[1].Character
local root = char:WaitForChild("HumanoidRootPart")
while not workspace:GetAttribute("GoNow") and root.Position.X < 15.5 do task.wait() end
A.order("SPY", "escape", "Run1", { near = 30, speed = 23 })
local t0 = A.now()
local least, most, sum, k = 1e9, 0, 0, 0
RunService.Heartbeat:Connect(function() local d = (r.Position - root.Position).Magnitude least, most, sum, k = math.min(least, d), math.max(most, d), sum + d, k + 1 end)
for i = 2, n do
	A.reached("SPY", "Run" .. i, 40)
	local sets = map.Marks["Run" .. i]:GetAttribute("Sets") if sets then map:SetAttribute("F_" .. sets, true) end
	if i % 3 == 0 then print(string.format("[bot] SPY Run%d %.1f s, you %.0f behind on the way, %.0f away (least %.0f most %.0f)", i, A.now() - t0, m:GetAttribute("Gap") or 0, (r.Position - root.Position).Magnitude, least, most)) least, most = 1e9, 0 end
end
print("[bot] SPY there", A.now() - t0)
