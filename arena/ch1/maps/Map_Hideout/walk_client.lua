-- test bot (client): the real body walks through the shop, the lane, over the road into the diner and up the ladder, looks at every use as Use.lua does, then runs against the borders. See walk_server.lua
local PFS = game:GetService("PathfindingService")
T.untilTrue(function() return workspace:GetAttribute("PathsDone") end, 120, "the ways")
local map = workspace.Map_Hideout
local bad, t0 = workspace:GetAttribute("PathsDone"), T.now()
local function feet(n) local m = map.Marks[n] return m.Position - Vector3.new(0, m.Size.Y / 2, 0) end
local function go(to, near)
	local p = PFS:CreatePath({ AgentRadius = 1, AgentHeight = 5, AgentCanJump = false, AgentCanClimb = false, WaypointSpacing = 4 })
	p:ComputeAsync(T.root().Position - Vector3.new(0, 2.4, 0), to + Vector3.new(0, 0.5, 0))
	local ok = p.Status == Enum.PathStatus.Success
	local w = p:GetWaypoints()
	for i = 2, #w do ok = T.go(w[i].Position, 6, i == #w and (near or 1) or 1.6) and ok end
	return ok, p.Status.Name
end
local function to(name, at)
	local ok, why = go(at)
	local d = T.root().Position - Vector3.new(0, 3, 0) - at
	if not ok or (d * Vector3.new(1, 0, 1)).Magnitude > 2.4 or math.abs(d.Y) > 1 then
		bad += 1
		print("BOT STUCK on the way to", name, why, "stands at", tostring(T.root().Position), "should be", tostring(at))
		T.root().CFrame = CFrame.new(at + Vector3.new(0, 3.2, 0))
		T.wait(0.3)
	end
end
local WAY = "SalDoorOut CounterYou SalUnder SalBlinds CurbYou LadderFoot SignYou VanDoor CART CartTop Hook GunWall WrenchWall ClockYou CotYou PhotoWall BackDoorYou LaneDoor LaneShoot BackDoorYou BenchYou PicturesYou ElenaLaptop ElenaBoard Calendar Slat EVENING SAY"
for _, n in string.split(WAY, " ") do to(n, feet(n)) end
-- the ladder by foot, without the path finder: straight up from its foot, down again
to("LadderFoot", feet("LadderFoot"))
T.go(feet("SignYou"), 6, 0.7)
local up = T.root().Position.Y - 3
T.wait(0.5)
T.go(feet("LadderFoot"), 6, 0.7)
local down = T.root().Position.Y - 3
if math.abs(up - 3.9) > 0.4 or math.abs(down) > 0.4 then bad += 1 end
print("BOT LADDER up at", string.format("%.1f", up), "(3.9), down at", string.format("%.1f", down), "(0)")
print("BOT WALK", #string.split(WAY, " "), "marks in", math.floor(T.now() - t0), "s")

-- every use: is there a place to stand from which the word comes? floor under him, room for his body, near enough, nothing in between
local sight = RaycastParams.new() sight.FilterType = Enum.RaycastFilterType.Exclude
pcall(function() sight.CollisionGroup = "Sight" end)
sight.FilterDescendantsInstances = { T.char(), map.Marks, map.Areas, map.Uses }
local solid = RaycastParams.new() solid.FilterType = Enum.RaycastFilterType.Exclude solid.FilterDescendantsInstances = { T.char(), map.Marks, map.Areas, map.Uses }
local room = OverlapParams.new() room.FilterType = Enum.RaycastFilterType.Exclude room.FilterDescendantsInstances = { T.char(), map.Marks, map.Areas, map.Uses }
local function free(p)
	for _, x in workspace:GetPartBoundsInBox(CFrame.new(p + Vector3.new(0, 3.2, 0)), Vector3.new(1.6, 4, 1), room) do if x.CanCollide then return false end end
	return true
end
local good, none = 0, {}
for _, u in map.Uses:GetChildren() do
	if u.Name == "cart" then continue end -- the cart is inside in this visit
	local reach, best, block = u:GetAttribute("Reach") or 6, nil, nil
	for r = 1.5, reach, 0.5 do
		for a = 0, 345, 15 do
			local p = u.Position + Vector3.new(math.cos(math.rad(a)) * r, 0, math.sin(math.rad(a)) * r)
			local f = workspace:Raycast(Vector3.new(p.X, u.Position.Y + 0.4, p.Z), Vector3.new(0, -9, 0), solid)
			if not f or not free(f.Position) then continue end
			local eye = f.Position + Vector3.new(0, 4.5, 0)
			local d = u.Position - eye
			if d.Magnitude > reach - 0.2 then continue end
			local hit = workspace:Raycast(eye, d * 1.05, sight)
			if not hit or hit.Instance == u or (hit.Position - eye).Magnitude > d.Magnitude - 1.1 then best = eye break end
			block = hit.Instance:GetFullName()
		end
		if best then break end
	end
	if best then good += 1 else table.insert(none, u.Name .. " (" .. tostring(block) .. ")") end
end
bad += #none
print("BOT USES", good, "can be done", #none == 0 and "" or "WRONG: " .. table.concat(none, ", "))

-- the borders: he runs and jumps against them and must stay inside
local lo, hi = Vector3.new(-41.5, -2, -100), Vector3.new(45.6, 20, 19.5)
for _, e in { { "VanDoor", 60, -48 }, { "VanDoor", 20, -20 }, { "CurbYou", -60, -48 }, { "SalDoorOut", -60, -8 }, { "SalDoorOut", 60, -8 }, { "LaneDoor", 60, -93 }, { "LaneShoot", -60, -93 }, { "SignYou", 12.4, -40 }, { "SignYou", 20, -50 }, { "SalUnder", -17, 40 } } do
	T.root().CFrame = CFrame.new(feet(e[1]) + Vector3.new(0, 3.2, 0))
	T.wait(0.2)
	for _ = 1, 5 do T.jump() T.go(Vector3.new(e[2], 0, e[3]), 0.8) end
	local p = T.root().Position
	if p.X < lo.X or p.X > hi.X or p.Z < lo.Z or p.Z > hi.Z or p.Y < lo.Y or p.Y > hi.Y then bad += 1 print("BOT OUT of the map from", e[1], tostring(p)) else print("BOT border", e[1], "stays at", string.format("%.0f %.0f %.0f", p.X, p.Y, p.Z)) end
end
print(bad == 0 and "BOT ALL GOOD" or "BOT " .. bad .. " WRONG", math.floor(T.now()), "s")
