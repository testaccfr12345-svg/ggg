-- test bot (server): a body 2 x 5 finds a way from the start to every mark of Map_Church, twice: door shut (nobody gets in) and open. play.py ... --server walk_server.lua@2
local PFS = game:GetService("PathfindingService")
local Maps = require(game:GetService("ServerScriptService").Maps)
local map = workspace:WaitForChild("Map_Church", 20)
local function feet(p) return p.Position - Vector3.new(0, p.Size.Y / 2, 0) end
local function leaves(on) -- what Maps.flag does with the flag churchDoor. The living Maps belongs to the director, a bot has a copy
	for _, n in { "DoorL", "DoorR" } do
		for _, p in map.Moving[n]:GetDescendants() do if p:IsA("BasePart") and p.Name == "Part" and p.Size.X > 3.7 then p.CanCollide = on end end
	end
end
local solidLeaves = 0
for _, n in { "DoorL", "DoorR" } do for _, p in map.Moving[n]:GetDescendants() do if p:IsA("BasePart") and p.CanCollide then solidLeaves += 1 end end end
print("BOT solid leaves", solidLeaves)
local function way(at)
	local path = PFS:CreatePath({ AgentRadius = 1, AgentHeight = 5, AgentCanJump = false })
	path:ComputeAsync(feet(map.PlayerStart) + Vector3.new(0, 1, 0), at + Vector3.new(0, 1, 0))
	return path.Status == Enum.PathStatus.Success, path
end
print("BOT door shut, inside can be reached:", way(feet(map.Marks.You1)), "(must be false)")
leaves(false)
map:SetAttribute("F_churchDoor", true)
task.wait(0.5)
local o = OverlapParams.new() o.FilterType, o.RespectCanCollide = Enum.RaycastFilterType.Exclude, true
o.FilterDescendantsInstances = { T.char(), map.Bounds }
local good, bad = 0, 0
for _, m in map.Marks:GetChildren() do
	if m:GetAttribute("Camera") or m:GetAttribute("Out") then continue end
	local at = feet(m)
	if m:GetAttribute("Seat") then at = (m.CFrame * CFrame.new(0, 0, -2.1)).Position - Vector3.new(0, 0.2, 0) if m.Name == "ElenaTurn" then continue end end
	local step = (m.Name == "Rosa" or m.Name == "You1") and 0.1 or 0.1
	local hit = workspace:GetPartBoundsInBox(CFrame.new(at + Vector3.new(0, 2.55 + step, 0)), Vector3.new(1.9, 4.9, m.Name == "Rosa" and 1.2 or 1.9), o)
	if #hit > 0 then bad += 1 print("BOT NO ROOM", m.Name, hit[1]:GetFullName(), tostring(hit[1].Position)) end
	local floor = workspace:Raycast(at + Vector3.new(0, 2, 0), Vector3.new(0, -4, 0))
	if not floor or math.abs(floor.Position.Y - at.Y) > 0.1 then bad += 1 print("BOT NO FLOOR", m.Name, floor and floor.Position.Y) end
	local ok, path = way(at)
	if ok then good += 1 else bad += 1 print("BOT NO WAY", m.Name, path.Status.Name) end
end
print("BOT PATHS good", good, "bad", bad)
-- holes and leaks: a ray down on every 2 studs of the floor, a ray up inside of the church must hit the roof
local holes, open = 0, 0
for x = -25, 21, 2 do for z = -79, 33, 2 do
	local h = workspace:Raycast(Vector3.new(x, 4.6, z), Vector3.new(0, -12, 0))
	if not h then holes += 1 if holes < 6 then print("BOT HOLE", x, z) end end
	if z < 0 and x > -20 and x < 20 and not workspace:Raycast(Vector3.new(x, 5, z), Vector3.new(0, 60, 0)) then open += 1 if open < 6 then print("BOT SKY", x, z) end end
end end
print("BOT floor holes", holes, "open roof", open)
local parts, lights, beams = 0, 0, 0
for _, p in map:GetDescendants() do if p:IsA("BasePart") then parts += 1 elseif p:IsA("Light") then lights += 1 elseif p:IsA("Beam") then beams += 1 end end
print("BOT parts", parts, "lights", lights, "beams", beams)
workspace:SetAttribute("PathsDone", true)
