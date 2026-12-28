-- test bot (server): path finding with a body 2 x 5 to every mark of Map_M4, then every point where such a body does not fit. play.py ... --server walk_server.lua@2
local PFS = game:GetService("PathfindingService")
local map = workspace:WaitForChild("Map_M4", 20)
for _, n in { "ExitDoor", "ServiceDoor", "SmallGate", "HerDoor" } do -- all doors open
	for _, p in map.Moving[n]:GetDescendants() do if p:IsA("BasePart") then p.CanCollide = false end end
end
map.Moving.StairGate.CanCollide = false
for _, n in { "RosaVan", "RosaVanOut" } do map.Moving[n]:Destroy() end
task.wait(1)
local function feet(p) return p.Position - Vector3.new(0, p.Size.Y / 2, 0) end
local bad, good, long = 0, 0, 0
local o = OverlapParams.new() o.FilterType, o.RespectCanCollide = Enum.RaycastFilterType.Exclude, true
o.FilterDescendantsInstances = { T.char(), map.Bounds }
local rp = RaycastParams.new() rp.FilterDescendantsInstances = { T.char(), map.Bounds }
for _, m in map.Marks:GetChildren() do
	if not m:GetAttribute("Camera") and m.Name ~= "HatSeat" and m.Name ~= "VanRide" and m.Name ~= "Rosa" and m.Name ~= "RampTop" and m.Name ~= "VanStop" and m.Name ~= "BlackCarRear" and m.Name ~= "BlackCarFront" then
		local at = feet(m)
		local slope = at.Z < -10 and at.Z > -70
		local hit = workspace:GetPartBoundsInBox(CFrame.new(at + Vector3.new(0, slope and 3.2 or 2.8, 0)), Vector3.new(2, slope and 4.2 or 5, 2), o)
		if #hit > 0 then bad += 1 print("BOT NO ROOM", m.Name, hit[1]:GetFullName()) end
		local floor = workspace:Raycast(at + Vector3.new(0, 2, 0), Vector3.new(0, -4, 0), rp)
		if not floor or math.abs(floor.Position.Y - at.Y) > 0.25 then bad += 1 print("BOT NO FLOOR", m.Name, floor and floor.Position.Y) end
		local path = PFS:CreatePath({ AgentRadius = 1, AgentHeight = 5, AgentCanJump = false })
		path:ComputeAsync(feet(map.PlayerStart) + Vector3.new(0, 1, 0), at + Vector3.new(0, 1, 0))
		if path.Status == Enum.PathStatus.Success then good += 1 long = math.max(long, #path:GetWaypoints()) else bad += 1 print("BOT NO WAY", m.Name, path.Status.Name) end
	end
end
print("BOT PATHS good", good, "bad", bad, "longest", long)
workspace:SetAttribute("PathsDone", true)
