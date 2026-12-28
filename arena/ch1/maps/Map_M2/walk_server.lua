-- test bot (server): the path finder of the engine must reach every mark of Map_M2, first with all doors shut (nobody gets in, nobody gets upstairs), then open. play.py PLACE --quick --server walk_server.lua@2 --client walk_client.lua@2
local PFS = game:GetService("PathfindingService")
local map = workspace:WaitForChild("Map_M2", 30) or error("no Map_M2 in the world")
local function feet(n) local p = map.Marks[n] return p.Position - Vector3.new(0, p.Size.Y / 2, 0) end
local function way(from, to, radius)
	local path = PFS:CreatePath({ AgentRadius = radius, AgentHeight = 5, AgentCanJump = false })
	path:ComputeAsync(from + Vector3.new(0, 1, 0), to + Vector3.new(0, 1, 0))
	task.wait()
	local w = path:GetWaypoints()
	local last = w[#w]
	return path.Status == Enum.PathStatus.Success and (last.Position - to).Magnitude < 3.2, path
end
print("BOT shut: door of the hall", way(feet("FENCE"), feet("HALLIN"), 1), "yard", way(feet("FENCE"), feet("RAMP"), 1), "far stairs", way(feet("HALLIN"), feet("Lookout"), 1), "quay", way(feet("HALLIN"), feet("M2_9"), 1), "(all must be false)")
for _, m in map.Moving:GetChildren() do -- every door open: what Maps.flag does
	if m:GetAttribute("Kind") == "door" or m:GetAttribute("Kind") == "swing" or m:GetAttribute("Kind") == "shutter" then
		for _, p in m:GetDescendants() do if p:IsA("BasePart") then p.CanCollide = false end end
		map:SetAttribute("F_" .. m:GetAttribute("Flag"), true)
	end
end
task.wait(0.5)
local good, bad = 0, 0
local from = feet("HALLIN")
for _, m in map.Marks:GetChildren() do
	if string.match(m.Name, "^Cam[VBR]") or m.Name == "VanSeat" then continue end
	local at = feet(m.Name)
	if m:GetAttribute("Seat") then at = (m.CFrame * CFrame.new(0, 0, -2.2)).Position - Vector3.new(0, 0.2, 0) end
	local man = string.match(m.Name, "^M2_") or string.match(m.Name, "^GOYO") or string.match(m.Name, "^Leave") or string.match(m.Name, "^Pass") or string.match(m.Name, "Work")
	local ok, path = way(from, at, if man then 1.6 else 1)
	if ok then good += 1 else bad += 1 print("BOT NO WAY", m.Name, path.Status.Name, tostring(at)) end
	local rp = RaycastParams.new() rp.FilterDescendantsInstances = { T.char(), map.Bounds }
	local floor = workspace:Raycast(at + Vector3.new(0, 2, 0), Vector3.new(0, -4, 0), rp)
	if not floor or math.abs(floor.Position.Y - at.Y) > 0.4 then bad += 1 print("BOT NO FLOOR", m.Name, floor and floor.Position.Y) end
end
print("BOT PATHS good", good, "bad", bad)
workspace:SetAttribute("PathsDone", true)
