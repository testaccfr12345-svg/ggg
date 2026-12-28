-- test bot (client): the real body of the player walks to the marks one after the other along found paths. play.py ... --client walk_client.lua@2
local PFS = game:GetService("PathfindingService")
local map = workspace:WaitForChild("Map_M4", 20)
T.untilTrue(function() return workspace:GetAttribute("PathsDone") end, 60, "paths")
local LIST = { "KeyBoard", "BoothWindow", "HeavyIn", "Push7", "Hide5", "M4_1W1", "M4_1W2", "M4_1", "M4_3", "CapUse", "HOLD", "Hat2", "SpyOut", "SPY", "Hat5", "Hat6", "Hat7", "M4_7", "Push2", "M4_2W1", "M4_2W2", "M4_9", "M4_2W4", "Push3", "Hide4", "ROWS", "Hide2", "M4_4", "M4_5", "Push5", "Push8", "Push6", "VAN", "VanJump" }
for _, w in map.Bounds:GetChildren() do if w.Name == "PlayerWall" and w.Position.Z > 0 then w.CanCollide = false end end -- he may go where only men go
local bad = 0
for _, n in LIST do
	local m = map.Marks[n]
	local path = PFS:CreatePath({ AgentRadius = 1.2, AgentHeight = 5, AgentCanJump = false })
	path:ComputeAsync(T.root().Position - Vector3.new(0, 2, 0), m.Position + Vector3.new(0, 1, 0))
	local ok = path.Status == Enum.PathStatus.Success
	for _, w in path:GetWaypoints() do ok = ok and T.go(w.Position, 12, 1) end
	local d = (T.root().Position - m.Position - Vector3.new(0, 2.8, 0))
	if not ok or d.Magnitude > 3 then bad += 1 print("BOT STUCK to", n, path.Status.Name, tostring(T.root().Position)) T.root().CFrame = m.CFrame + Vector3.new(0, 3, 0) task.wait(0.3) end
end
print("BOT WALK", #LIST, "marks, bad", bad, "at", math.floor(T.now()), "s")
