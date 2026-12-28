-- client: a body with the real controller walks and jumps over the whole map
local RSv = game:GetService("RunService")
local V = Vector3.new
T.untilTrue(function() return workspace:FindFirstChild("Map_M3") end, 20, "map") T.wait(1)
local map = workspace.Map_M3
local cam = workspace.CurrentCamera
local root, hum = T.root(), T.hum()
local want
local fast = 0
RSv:BindToRenderStep('BotLegs', 199, function() if want then cam.CFrame = CFrame.lookAt(cam.CFrame.Position, cam.CFrame.Position + want) T.plr():Move(want) end end)
local function put(p) want = nil T.char():PivotTo(CFrame.new(p + V(0, 3, 0))) root.AssemblyLinearVelocity = Vector3.zero T.wait(0.25) end
local function feet() return root.Position - V(0, 3, 0) end
-- runs to p; edge = { axis, value, before }: presses jump when he is so near
local function go(p, secs, edge, walk)
	local stop, jumped = T.now() + (secs or 8), false
	while T.now() < stop do
		local d = (p - root.Position) * V(1, 0, 1)
		if d.Magnitude < 1.3 and (not edge or hum.FloorMaterial ~= Enum.Material.Air) then want = nil return true end
		want = d.Unit
		if not walk and T.plr():GetAttribute("Sprint") ~= true then T.sprint(true) elseif walk then T.sprint(false) end
		fast = math.max(fast, hum.WalkSpeed)
		if edge and not jumped then
			local at = if edge[1] == "x" then root.Position.X else root.Position.Z
			if edge[2] - at <= edge[3] then jumped = true hum.Jump = true end
		end
		if root.Position.Y < 27 then return false end
		RSv.RenderStepped:Wait()
	end
	return false
end
local J = {
	{ "G1", V(12, 40, 19), V(39, 37, 19), "x", 25, 37 }, { "G2", V(55, 37, 34), V(55, 36, 56), "z", 44, 36 }, { "G3", V(47, 36, 62), V(47, 31, 88), "z", 73, 31 }, { "G4", V(54, 34, 95), V(54, 33, 130), "z", 114, 33 },
	{ "G5", V(43, 33, 127), V(43, 38, 164), "z", 150, 38 }, { "G6", V(43, 39, 228), V(43, 38, 252), "z", 240, 38 }, { "G7", V(55, 38, 276), V(55, 38, 301), "z", 289, 38 }, { "G8", V(46, 38, 298), V(46, 30, 327), "z", 311, 30 },
}
if shared.only ~= "way" then
for _, j in J do
	local good, all, txt = 0, 0, ""
	for _, before in { 0.4, 1, 1.8, 2.6, 3.4 } do
		for _, side in { -2, 2 } do
			local off = if j[4] == "x" then V(0, 0, side) else V(side, 0, 0)
			put(j[2] + off)
			local ok = go(j[3] + off, 5, { j[4], j[5], before })
			ok = ok and feet().Y > j[6] - 0.6
			all += 1
			if ok then good += 1 end
			txt ..= string.format(" %.1f%s", before, if ok then "+" else "-")
		end
	end
	T.log("JUMP", j[1], good .. "/" .. all, txt)
end
end
local LED = {
{ "G1", V(29.0,30,25.0), V(31.2,30,23.4), V(31.2,37,38.8), V(37.2,37,38.8), 37 },
{ "G2", V(53.5,30,47.5), V(59.6,30,49.199999999999996), V(47.0,36,49.199999999999996), V(47.0,36,55.199999999999996), 36 },
{ "G3", V(51.0,26,77.5), V(49.4,26,80.2), V(60.2,31,80.2), V(60.2,31,86.2), 31 },
{ "G4", V(53.0,28,119.0), V(58.6,28,122.2), V(47.0,33,122.2), V(47.0,33,128.2), 33 },
{ "G5", V(47.5,32,154.0), V(42.4,32,156.20000000000002), V(55.0,38,156.20000000000002), V(55.0,38,162.20000000000002), 38 },
{ "G6", V(47.5,32,243.5), V(42.4,32,245.20000000000002), V(55.0,38,245.20000000000002), V(55.0,38,251.20000000000002), 38 },
{ "Plank", V(42.2,32,267.0), V(39.4,32,271.2), V(52.2,38,271.2), V(52.2,38,277.2), 38 },
{ "G7", V(51.5,32,292.5), V(55.6,32,294.2), V(43.0,38,294.2), V(43.0,38,300.2), 38 },
{ "G8", V(43.5,27,316.0), V(47.0,27,319.2), V(38.0,30,319.2), V(38.0,30,325.2), 30 }
}
for _, l in LED do -- fell on the walkway: down in the middle, up the stairs, on the roof
	local h = hum.Health
	put(l[2] + V(0, 11, 0)) T.wait(0.9)
	local t = T.now()
	local ok = go(l[3], 4) and go(l[4], 4) and go(l[5], 4) and feet().Y > l[6] - 0.6
	T.log("LEDGE", l[1], if ok then "ok" else "FAIL", string.format("%.1f s", T.now() - t), feet())
end
-- the whole way in one go, then every place of the player
local function mark(n) local m = map.Marks[n] return m.Position - V(0, 0.2, 0) end
local t0 = T.now()
put(mark("CASE"))
local function leg(name, p, edge, walk) local ok = go(p, 8, edge, walk) T.log(if ok then "ok  " else "FAIL", name, string.format("%.1f s", T.now() - t0), feet()) if not ok then put(p) end end
leg("chair and case", V(-10.5, 40, 4.6)) leg("Nest", mark("Nest"), nil, true) leg("RUN", mark("RUN"))
t0 = T.now()
leg("G1", V(39, 37, 19), { "x", 25, 1.2 }) leg("Back1", mark("Back1")) leg("wall round", V(47.6, 37, 27)) leg("wall round 2", V(47.6, 37, 34))
leg("before G2", V(55, 37, 36)) leg("G2", V(55, 36, 56), { "z", 44, 1.2 }) leg("Back2", mark("Back2")) leg("R2", V(47, 36, 62)) leg("G3", V(47, 31, 88), { "z", 73, 1.2 }) leg("Back3", mark("Back3")) leg("tin", V(54, 34, 98))
leg("G4", V(54, 33, 128), { "z", 114, 1.2 }) leg("stairs", V(43, 33, 128)) leg("G5", V(43, 38, 163), { "z", 150, 1.2 }) leg("HALF", V(43, 38, 162)) leg("stairs2", V(55, 38, 162)) leg("CableTop", mark("CableTop"))
put(mark("CABLE")) t0 -= 2.6
leg("G6", V(43, 38, 252), { "z", 240, 1.2 }) leg("plank", V(35.2, 38, 259.5)) leg("Back8 over the plank", mark("Back8")) leg("R8", V(55, 38, 278)) leg("G7", V(55, 38, 301), { "z", 289, 1.2 }) leg("Back9", mark("Back9"))
leg("R9", V(47, 38, 302.4)) leg("G8", V(46, 30, 325), { "z", 311, 1.2 }) leg("Hold", mark("Hold"), nil, true)
T.log("RUN time", T.now() - t0)
leg("Pulled", mark("Pulled")) leg("sit", V(50, 30, 330)) leg("END", mark("END")) leg("uzi", V(62, 30, 327))
-- the wall in the way: over it with a jump
put(V(56, 37, 22)) leg("over the wall", V(56, 37, 37), { "z", 31, 3 })
T.log("END top speed", fast)
shared.done = true
