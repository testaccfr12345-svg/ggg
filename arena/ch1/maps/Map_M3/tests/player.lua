-- client: a body with the real controller walks and jumps over the whole map. play.py A.rbxl --quick --client player.lua --server flags.lua --secs 480
-- shared.only (one line in front of it) = "jumps" "run" "way": only this part. RUNS (at the end): the whole chase in one go, perfect and like a normal player, with the times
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
		if edge and not jumped then -- edge[4] = -1: he runs towards smaller numbers
			local at, sign = if edge[1] == "x" then root.Position.X else root.Position.Z, edge[4] or 1
			if (edge[2] - at) * sign <= edge[3] then jumped = true hum.Jump = true end
		end
		if root.Position.Y < 27 then return false end
		RSv.RenderStepped:Wait()
	end
	return false
end
local J = {
	{ "G1", V(12, 40, 19), V(39, 37, 19), "x", 25, 37 }, { "G2", V(55, 37, 34), V(55, 36, 56), "z", 44, 36 }, { "G3", V(47, 36, 62), V(47, 31, 88), "z", 73, 31 }, { "G4", V(54, 34, 95), V(54, 33, 130), "z", 114, 33 },
	{ "G5", V(43, 33, 127), V(43, 38, 164), "z", 150, 38 }, { "G6", V(43, 39, 228), V(43, 38, 252), "z", 240, 38 }, { "G7", V(94, 42, 111), V(118, 40, 111), "x", 104, 40 },
	{ "G8 table", V(123.5, 43, 188), V(123.5, 38, 219), "z", 204.8, 38 }, { "G8 floor", V(118.5, 40, 194), V(118.5, 38, 219), "z", 206, 38 }, { "G9", V(122, 38, 289), V(98, 38, 289), "x", 112, 38, -1 }, { "G10", V(46, 38, 298), V(46, 30, 327), "z", 311, 30 },
}
if not shared.only or shared.only == "jumps" then
for _, j in J do
	local good, all, txt = 0, 0, ""
	for _, before in { 0.4, 1, 1.8, 2.6, 3.4 } do
		for _, side in { -2, 2 } do
			local off = if j[4] == "x" then V(0, 0, side) else V(side, 0, 0)
			put(j[2] + off)
			local ok = go(j[3] + off, 5, { j[4], j[5], before, j[7] })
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
	{ "G1", V(29, 30, 25), V(31.2, 30, 23.4), V(31.2, 37, 38.8), V(37.2, 37, 38.8), 37 },
	{ "G2", V(53.5, 30, 47.5), V(59.6, 30, 49.2), V(47, 36, 49.2), V(47, 36, 55.2), 36 },
	{ "G3", V(51, 26, 77.5), V(49.4, 26, 80.2), V(60.2, 31, 80.2), V(60.2, 31, 86.2), 31 },
	{ "G4", V(53, 28, 119), V(58.6, 28, 122.2), V(47, 33, 122.2), V(47, 33, 128.2), 33 },
	{ "G5", V(47.5, 32, 154), V(42.4, 32, 156.2), V(55, 38, 156.2), V(55, 38, 162.2), 38 },
	{ "G6", V(47.5, 32, 243.5), V(42.4, 32, 245.2), V(55, 38, 245.2), V(55, 38, 251.2), 38 },
	{ "G7", V(108, 34, 117.8), V(110.2, 34, 114.4), V(110.2, 40, 128), V(116.2, 40, 128), 40 },
	{ "G8", V(124.5, 32, 209.5), V(128.6, 32, 211.2), V(115.5, 38, 211.2), V(115.5, 38, 217.2), 38 },
	{ "G9", V(108.5, 32, 289), V(106.8, 32, 293.6), V(106.8, 38, 280.8), V(100.8, 38, 280.8), 38 },
	{ "Plank", V(74, 32, 291.8), V(69.8, 32, 298.6), V(69.8, 38, 285.4), V(63.8, 38, 285.4), 38 },
	{ "G10", V(43.5, 27, 316), V(47, 27, 319.2), V(38, 30, 319.2), V(38, 30, 325.2), 30 },
}
if not shared.only or shared.only == "jumps" then
for _, l in LED do -- fell on the walkway: down in the middle, up the stairs, on the roof
	local h = hum.Health
	put(l[2] + V(0, 11, 0)) T.wait(0.9)
	local t = T.now()
	local ok = go(l[3], 4) and go(l[4], 4) and go(l[5], 4) and feet().Y > l[6] - 0.6
	T.log("LEDGE", l[1], if ok then "ok" else "FAIL", string.format("%.1f s", T.now() - t), feet())
end
end
local function mark(n) local m = map.Marks[n] return m.Position - V(0, 0.2, 0) end
-- the whole chase in one go. { point, edge } ; "walk" = the cable, 3.2 s as M3_Grip does it ; fall = where the clumsy one falls: he takes the walkway
local WAY = {
	{ V(24, 40, 17) }, { V(39, 37, 19), { "x", 25, 1.2 }, fall = "G1" }, { V(47.4, 37, 27) }, { V(47.8, 37, 34) }, { V(54, 37, 37) }, { V(54.5, 36, 56), { "z", 44, 1.2 } }, { V(47.5, 36, 63) }, { V(47.5, 31, 88), { "z", 73, 1.2 }, fall = "G3" },
	{ V(54, 34, 100) }, { V(53, 33, 128), { "z", 114, 1.2 } }, { V(43.6, 33, 128.6) }, { V(43, 38, 162), { "z", 150, 1.2 }, fall = "G5" }, { V(54.6, 38, 162.4) }, { V(55, 46, 182.6) }, "cable",
	{ V(43, 38, 251), { "z", 240, 1.2 } }, { V(43.6, 38, 257.6) }, { V(62, 28, 258) }, { V(92.6, 28, 257.6) }, { V(94, 28, 233) }, { V(94, 28, 226) }, { V(94, 42, 185) }, { V(94, 42, 112.4) }, { V(116, 40, 111.4), { "x", 104, 1.2 }, fall = "G7" },
	{ V(122.6, 40, 117) }, { V(123.5, 40, 132), { "z", 126, 3.4 } }, { V(123.5, 40, 144), { "z", 138, 3.4 } }, { V(123.5, 43, 180), { "z", 176, 5 } }, { V(123.5, 38, 217), { "z", 204.8, 1.2 }, fall = "G8" }, { V(117, 38, 228) }, { V(117, 42.5, 241) }, { V(118, 38, 255) }, { V(121, 38, 288) }, { V(100, 38, 289), { "x", 112, 1.2, -1 }, fall = "G9" },
	{ V(82, 38, 289) }, { V(66, 38, 289) }, { V(56, 38, 293) }, { V(55.5, 30, 323), { "z", 311, 1.2 } },
}
local function chase(name, rest, clumsy)
	put(mark("RUN"))
	if shared.spy then T.untilTrue(function() return workspace:GetAttribute("SpyBorn") end, 30, "the spy") T.wait(1) else T.wait(0.4) end -- chase.py: the real spy runs in front
	local t0, at, last, down = T.now(), T.now(), "RUN", 0
	for i, w in WAY do
		if w == "cable" then
			T.wait(3.2) put(mark("CABLE")) t0 += 0.25 T.log(name, "cable", string.format("%.1f s", T.now() - t0)) at = T.now() continue
		end
		if rest > 0 then T.wait(rest) end
		local l
		if clumsy and w.fall and table.find(clumsy, w.fall) then for _, q in LED do if q[1] == w.fall then l = q end end end
		if l then -- no jump: down, up the stairs, on
			down += 1
			go(l[2] * V(1, 0, 1), 2.5) T.wait(0.6)
			if not (go(l[3], 4) and go(l[4], 4) and go(l[5], 4)) then T.log("FAIL", name, "walkway", w.fall, feet()) put(l[5]) end
		end
		if not go(w[1], 8, not l and w[2] or nil) then T.log("FAIL", name, i, w[1], feet()) put(w[1]) end
		if rest == 0 and i % 4 == 0 then T.log(name, i, string.format("%.1f s", T.now() - t0), feet()) end
	end
	T.log("RUNS", name, string.format("%.1f s", T.now() - t0), "falls", down)
end
if not shared.only or shared.only == "run" then
	local HOW = { perfect = { 0 }, normal = { 0.3, { "G3", "G8" } }, clumsy = { 0.45, { "G1", "G3", "G5", "G7", "G8", "G9" } } } -- seconds he needs at every turn, gaps he misses
	for _, n in if shared.how then { shared.how } else { "perfect", "normal", "clumsy" } do chase(n, table.unpack(HOW[n])) end
end
-- every place, both ways round the tin, down from every side
local t0 = T.now()
local function leg(name, p, edge, walk) local ok = go(p, 8, edge, walk) T.log(if ok then "ok  " else "FAIL", name, string.format("%.1f s", T.now() - t0), feet()) if not ok then put(p) end end
if not shared.only or shared.only == "way" then
	put(mark("CASE"))
	leg("chair and case", V(-10.5, 40, 4.6)) leg("Nest", mark("Nest"), nil, true) leg("RUN", mark("RUN"))
	put(mark("Back7")) leg("Back7 to the door", V(43.6, 38, 258)) leg("down", V(62, 28, 258)) leg("corner", V(93, 28, 257.6)) leg("window, no jump", V(94, 28, 224)) leg("tiles", V(94, 42, 185)) leg("his post", V(88, 42, 122)) leg("on", V(94, 42, 112))
	put(mark("Back9")) leg("round the garden", V(115, 40, 128)) leg("round the garden 2", V(130.4, 40, 134)) leg("round the garden 3", V(130.4, 40, 142)) leg("beside the table", V(118.9, 40, 176)) leg("beside the table 2", V(115, 40, 200)) put(mark("Back9")) leg("right of it", V(132, 40, 182)) leg("G8 right", V(132, 38, 218), { "z", 206, 1.2 })
	leg("tin is down", V(125, 38, 236)) T.wait(0.6) leg("into the tin", V(125, 38, 238.6)) T.log("the tin stops him:", not go(V(125, 38, 244), 1.5), feet())
	leg("right side", V(134.5, 38, 238)) leg("through the washing", V(134.5, 38, 254)) leg("back in the middle", V(125, 38, 262))
	put(mark("Back11")) leg("plank", V(66, 38, 289), nil, true) put(mark("Back12")) leg("G10", V(46, 30, 325), { "z", 311, 1.2 }) leg("Hold", mark("Hold"), nil, true)
	leg("Pulled", mark("Pulled")) leg("sit", V(50, 30, 330)) leg("END", mark("END")) leg("uzi", V(62, 30, 327))
	put(V(56, 37, 22)) leg("over the wall", V(56, 37, 37), { "z", 31, 3 })
	-- short cuts that must not work: he jumps where he should not
	for _, c in { { "R7 roof east", V(56, 38, 250.5), V(80, 38, 250.5), { "x", 60, 1 } }, { "R8 wall", V(97, 42, 180), V(114, 40, 180), { "x", 103, 1 } }, { "tiles", V(98, 33, 208), V(114, 40, 208), { "x", 103, 1 } }, { "R7 south", V(40, 38, 252), V(40, 38, 285), { "z", 262, 1 } } } do
		put(c[2]) T.log("SHORT CUT", c[1], if go(c[3], 2.5, c[4]) then "WORKS, BAD" else "closed", feet())
	end
end
T.log("END top speed", fast)
shared.done = true
