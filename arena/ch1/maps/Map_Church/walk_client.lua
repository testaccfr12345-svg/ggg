-- test bot (client): the real body walks to the marks one after the other, along found ways, and against the borders. play.py ... --client walk_client.lua@2
local PFS = game:GetService("PathfindingService")
local map = workspace:WaitForChild("Map_Church", 20)
T.untilTrue(function() return workspace:GetAttribute("PathsDone") end, 90, "paths")
local LIST = { "YouPorch", "Enter", "Row6", "Row4", "Row3End", "CoinBox", "ElenaAtBox", "ElenaStep", "ElenaStand", "Folder", "Candles", "Altar", "BigDoor", "ElenaOut", "SideDoor", "RosaCar", "CHURCH" }
local function go(at, near)
	local path = PFS:CreatePath({ AgentRadius = 1, AgentHeight = 5, AgentCanJump = false })
	path:ComputeAsync(T.root().Position - Vector3.new(0, 2, 0), at + Vector3.new(0, 1, 0))
	local ok = path.Status == Enum.PathStatus.Success
	for _, w in path:GetWaypoints() do ok = ok and T.go(w.Position, 10, near or 0.8) end
	return ok, path
end
local bad = 0
local function to(n, at)
	local ok, path = go(at)
	local d = T.root().Position - at - Vector3.new(0, 3, 0)
	if not ok or (d * Vector3.new(1, 0, 1)).Magnitude > 1.6 or math.abs(d.Y) > 0.8 then
		bad += 1
		print("BOT STUCK to", n, path.Status.Name, tostring(T.root().Position))
		T.root().CFrame = CFrame.new(at + Vector3.new(0, 3.1, 0))
		task.wait(0.3)
	end
end
for _, n in LIST do to(n, map.Marks[n].Position - Vector3.new(0, 0.2, 0)) end
for _, p in { { -18, -40 }, { 16, -27 }, { 16, -70 }, { -15, -62 }, { -4.4, -74 }, { -15, -70 }, { 9, -13 }, { -23, 6 }, { 3, 8 }, { -24, 31 } } do -- corners
	local y = p[2] < -61 and p[1] < 9 and 1 or p[2] < 0 and 0 or -2.4
	to(p[1] .. " " .. p[2], Vector3.new(p[1], y, p[2]))
end
for _, w in { { 15.5, 60 }, { -40, 20 }, { 40, 20 } } do -- runs against the edge with jumps, must stay in
	T.go(Vector3.new(4, 0, 24), 8)
	for _ = 1, 4 do T.jump() T.go(Vector3.new(w[1], 0, w[2]), 1.2) end
	local p = T.root().Position
	if p.X < -26.5 or p.X > 21.8 or p.Z > 36 then bad += 1 print("BOT OUT", tostring(p)) end
end
print("BOT WALK", #LIST + 13, "goals, bad", bad, "at", math.floor(T.now()), "s")
