-- client: walks the whole mission on his own feet, by the path finder of the engine, then the second stairs
local PFS = game:GetService("PathfindingService")
T.untilTrue(function() return workspace:GetAttribute("AllOpen") end, 60, "the doors")
T.wait(1)
local map = workspace.Map_M6
local last, bad = nil, 0
local function walk(name, tries)
	local m = map.Marks[name]
	local to = m.Position - Vector3.new(0, m.Size.Y / 2, 0)
	for n = 1, tries or 4 do
		local p = PFS:CreatePath({ AgentRadius = 1, AgentHeight = 5, AgentCanJump = false, WaypointSpacing = 6 })
		p:ComputeAsync(T.root().Position - Vector3.new(0, 2.5, 0), to)
		if p.Status ~= Enum.PathStatus.Success then
			T.log(name, "NO PATH from", T.root().Position)
			bad += 1
			return false
		end
		for _, w in p:GetWaypoints() do
			if not T.go(w.Position, 5, 1.2) then break end
		end
		local d = T.root().Position - Vector3.new(0, 3, 0) - to
		if (d * Vector3.new(1, 0, 1)).Magnitude < 2.5 and math.abs(d.Y) < 2 then
			return true
		end
	end
	T.log(name, "STUCK at", T.root().Position)
	bad += 1
	return false
end
local t = T.now()
for _, n in { "Sniper", "CutTop", "CutLow", "Ditch", "UnderRoad", "GARDEN", "GardenA3", "GardenHide1", "KITCHEN", "SWITCH", "HALLM", "HallCover3", "CARDS", "FloorB2", "FloorC3", "LAMPS", "Lamp1", "Lamp2", "Lamp3", "Lamp4", "STUDY", "LightIn1", "M6_15", "BALCONY", "VargoBalcony", "LAMPS", "FloorC4", "DownServants", "HallB1", "HallA4" } do
	walk(n)
	T.log(n, string.format("%.0f s", T.now() - t), T.root().Position)
end
T.log("WALK DONE, faults:", bad)
shared.done = true
