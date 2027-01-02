-- test bot (client): the real body of the player walks to the marks one after the other along found paths. play.py ... --client walk_client.lua@2
local PFS = game:GetService("PathfindingService")
local map = workspace:WaitForChild("Map_M4", 20)
T.untilTrue(function() return workspace:GetAttribute("PathsDone") end, 60, "paths")
local LIST = { "DropStart", "KeyBoard", "BoothWindow", "SmallGate", "Push6", "Push7", "Pillar9", "Corner6", "Near2", "LaneLeft", "Hide9", "CapUse", "CAP", "HOLD", "Hat1", "Hat2", "SpyOut", "StairFoot", "Hat5", "Hat6", "Hat7", "StairDoor", "FuseBox", "Push2", "Service1", "Service2", "SvcIn1", "Service4", "Push3", "Hide4", "ROWS", "Hide2", "EndWall1", "Pillar12", "Pillar14", "LaneRight", "Push5", "Push8", "VAN", "VanJump" }
for _, w in map.Bounds:GetChildren() do if w.Name == "PlayerWall" and w.Position.Z > -90 then w.CanCollide = false end end -- he may go where only men go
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
