-- walks to every mark a man can walk to while the street runs past at full speed, tries to fall out of the back, asks the path finder with a capsule 2 x 5
-- python3 arena/ch1/tools/play.py M4b.rbxl --quick --server .../ride_server.lua@0.3 --client .../walk_client.lua@0.3 --secs 40
T.char()
local map = workspace:WaitForChild("Map_M4b")
local WALK = { "VAN", "Gunner", "BRIDGE", "GunnerDeep", "Strap", "VanIn", "VanMiddle", "SitFloor" }
local Paths = game:GetService("PathfindingService")
T.untilTrue(function() return workspace:FindFirstChild("StreetLoopFx") end, 20, "loop")
T.wait(1)
local bad = 0
for round = 1, 2 do
	for _, n in WALK do
		local m = map.Marks[n]
		local p = Paths:CreatePath({ AgentRadius = 1, AgentHeight = 5, AgentCanJump = false })
		p:ComputeAsync(T.root().Position, m.Position + Vector3.new(0, 0.5, 0))
		local ok = T.go(m.Position, 4, 0.7)
		local y = T.root().Position.Y - 3 - (m.Position.Y - 0.2)
		if not ok or math.abs(y) > 0.4 then bad += 1 end
		T.log(string.format("%-11s %s path %s height %.2f", n, ok and "reached" or "NOT REACHED", p.Status.Name, y))
	end
end
T.go(Vector3.new(0, 0, 40), 3)
T.log("out of the back: stopped at z", T.root().Position.Z, T.root().Position.Z < 8.7 and "good" or "BAD")
T.jump() T.go(Vector3.new(2, 0, 40), 2)
T.log("jumping out: z", T.root().Position.Z, "y", T.root().Position.Y)
T.log(bad == 0 and "WALK OK" or "WALK BAD " .. bad)
local seen = {}
for _, f in { "Marks", "Areas", "Uses", "Paths", "Loop", "Moving" } do seen[#seen + 1] = f .. " " .. #map[f]:GetChildren() end
T.log(table.concat(seen, ", "))
