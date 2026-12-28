-- server, beside player.lua: does what the mission does when the spy passes a mark with the attribute Sets (he is 20 studs ahead of you)
T.untilTrue(function() return workspace:FindFirstChild("Map_M3") end, 20, "map")
local map = workspace.Map_M3
while true do
	T.wait(0.1)
	local c = game:GetService("Players"):GetPlayers()[1]
	local r = c and c.Character and c.Character:FindFirstChild("HumanoidRootPart")
	for _, m in if r then map.Marks:GetChildren() else {} do
		if m:GetAttribute("Sets") and (m.Position - r.Position).Magnitude < 22 and math.abs(m.Position.Y - r.Position.Y) < 6 then map:SetAttribute("F_" .. m:GetAttribute("Sets"), true) end
	end
end
