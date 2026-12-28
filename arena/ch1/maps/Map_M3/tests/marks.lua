-- server: every mark on firm ground with room for a man, lines of sight by rays of the engine
local V = Vector3.new
T.untilTrue(function() return workspace:FindFirstChild("Map_M3") end, 20, "map") T.wait(0.5)
local map = workspace.Map_M3
local p = RaycastParams.new() p.FilterType = Enum.RaycastFilterType.Include p.FilterDescendantsInstances = { map }
local o = OverlapParams.new() o.FilterType = Enum.RaycastFilterType.Include o.FilterDescendantsInstances = { map } o.RespectCanCollide = true
local n, bad = 0, 0
for _, m in map.Marks:GetChildren() do
	if m:GetAttribute("Camera") or m.Name == "SpyHang" or m.Name == "CapFalls" or m:GetAttribute("Seat") or m.Name == "MarcoFrame" then continue end
	n += 1
	local f = m.Position - V(0, 0.2, 0)
	local r = workspace:Raycast(f + V(0, 1.5, 0), V(0, -3, 0), p)
	if not r or math.abs(r.Position.Y - f.Y) > 0.35 then bad += 1 T.log("GROUND", m.Name, f, r and r.Position.Y) end
	for _, q in workspace:GetPartBoundsInBox(CFrame.new(f + V(0, 3.3, 0)), V(2, 4, 2), o) do
		if q.CollisionGroup ~= "PlayerWall" then bad += 1 T.log("ROOM", m.Name, f, q.Name) break end
	end
end
T.log("MARKS", n, "bad", bad)
local eye, hit = V(0, 44.5, 2.4), 0
for _, m in map.Marks:GetChildren() do
	if (string.sub(m.Name, 1, 2) == "Sq" and not string.match(m.Name, "Exit") and not string.match(m.Name, "Hide")) or m.Name == "SPY" or m.Name == "ELENA" or m.Name == "BellHands" or string.match(m.Name, "^M3_[123][b_]?") then
		for _, y in { 2.6, 4.5 } do
			local to = m.Position + V(0, y, 0)
			local r = workspace:Raycast(eye, (to - eye) * 0.995, p)
			if r then hit += 1 T.log("HIDDEN", m.Name, y, r.Instance.Name) end
		end
	end
end
local parts = 0 for _, q in map:GetDescendants() do if q:IsA("BasePart") then parts += 1 end end
T.log("SIGHT hidden", hit, "parts", parts, "ready", workspace:GetAttribute("MapReady"))
