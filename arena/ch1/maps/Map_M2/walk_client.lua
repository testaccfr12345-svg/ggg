-- test bot (client): the real body walks the whole mission along found ways, takes the second way in, and runs and jumps against the edges
local PFS = game:GetService("PathfindingService")
local map = workspace:WaitForChild("Map_M2", 30)
T.untilTrue(function() return workspace:GetAttribute("PathsDone") end, 200, "paths")
local bad, t0 = 0, T.now()
local function feet(n) local p = map.Marks[n] return p.Position - Vector3.new(0, p.Size.Y / 2, 0) end
local function to(n, at)
	at = at or feet(n)
	local path
	for _ = 1, 3 do
		path = PFS:CreatePath({ AgentRadius = 1, AgentHeight = 5, AgentCanJump = false, WaypointSpacing = 6 })
		path:ComputeAsync(T.root().Position - Vector3.new(0, 2.5, 0), at + Vector3.new(0, 0.5, 0))
		for _, w in path:GetWaypoints() do if not T.go(w.Position, 6, 1) then break end end
		local d = T.root().Position - at - Vector3.new(0, 3, 0)
		if (d * Vector3.new(1, 0, 1)).Magnitude < 1.8 and math.abs(d.Y) < 1.2 then return true end
	end
	bad += 1
	print("BOT STUCK to", n, path.Status.Name, tostring(T.root().Position))
	T.root().CFrame = CFrame.new(at + Vector3.new(0, 3.1, 0))
	task.wait(0.3)
end
for _, n in { "FENCE", "GOYO4", "GOYO2", "RAMP", "RampWait", "RampSwitch", "M2_2", "HALLIN", "M2_3", "M2_3_3", "M2_5_5", "LampWork2", "LampWork3", "M2_4", "LOCKER", "M2_6_2", "M2_6", "OFFICE", "ScenePlayer", "ContaKnock", "CAGE" } do to(n) end
print("BOT upstairs at", math.floor(T.now() - t0), "s")
for i = 1, 3 do local u = map.Uses["charge" .. i].Position to("charge" .. i, Vector3.new(u.X + (if i == 2 then -2.4 else 0), 18, u.Z + (if i == 1 then 2.4 elseif i == 3 then -2.4 else 0))) end
for _, n in { "Lookout", "QUAY", "Pass3", "M2_10", "M2_12_1", "VAN" } do to(n) end
print("BOT at the van after", math.floor(T.now() - t0), "s")
-- the second way in: along heap 1 to the belt, up, through the hatch, down the heap
T.root().CFrame = CFrame.new(feet("FENCE") + Vector3.new(0, 3.1, 0)) task.wait(0.3)
to("belt foot", Vector3.new(-29, 0, 89.5))
for _, p in { Vector3.new(-29, 0, 82), Vector3.new(-29, 0, 60), Vector3.new(-29, 0, 44), Vector3.new(-29, 0, 36), Vector3.new(-26, 0, 26) } do T.go(p, 12, 1) end
print("BOT through the hatch to", tostring(T.root().Position), "(must be about -26, 7, 26)")
if math.abs(T.root().Position.Y - 7) > 1 or T.root().Position.Z > 28 then bad += 1 end
-- behind the loader
T.root().CFrame = CFrame.new(feet("FENCE") + Vector3.new(0, 3.1, 0)) task.wait(0.3)
for _, p in { { -1.6, 104.4 }, { 22, 104 }, { 35.6, 92 }, { 36.2, 70 }, { 32, 53.6 }, { 3, 54.6 } } do to("way 2: " .. p[1], Vector3.new(p[1], 0, p[2])) end
-- against the edges, running and jumping: must stay in
for _, e in { { "FENCE", -40, 113 }, { "FENCE", 40, 120 }, { "FENCE", 10, 90 }, { "M2_12", 44, -90 }, { "M2_9", -60, -62 }, { "VAN", 100, -50 }, { "Lookout", 10, -8 }, { "CAGE", -10, 27 }, { "M2_6", 14, 0 } } do
	T.root().CFrame = CFrame.new(feet(e[1]) + Vector3.new(0, 3.1, 0)) task.wait(0.3)
	local y = T.root().Position.Y
	for _ = 1, 5 do T.jump() T.go(Vector3.new(e[2], 0, e[3]), 1.6) end
	local p = T.root().Position
	if p.X < -47 or p.X > 83 or p.Z < -76.5 or p.Z > 131.5 or p.Y < y - 6 or (e[1] == "FENCE" and p.Z < 106) then bad += 1 print("BOT OUT from", e[1], tostring(p)) end
end
print("BOT WALK done, faults", bad, "after", math.floor(T.now()), "s")
