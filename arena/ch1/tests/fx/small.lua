-- all small effects, one after the other, each with its own camera. DAY=1 by day
--@part candles 5.0 : 0.3 0.4 1.05 1.15 1.25 1.4 1.6 1.9 2.4 3.2 3.9 4.6
--@part fuse 2.4 : 0.05 0.1 0.14 0.2 0.3 0.45 0.6 0.9 1.6 2.2
--@part dying 6.0 : 0.05 0.1 0.3 0.68 0.75 1.0 1.6 1.9 2.2 2.5 2.62 2.75 3.3 4.5
--@part metal 1.6 : 0.05 0.1 0.15 0.22 0.3 0.45 0.65 0.85 1.05 1.2
--@part tyre 4.0 : 0.3 0.8 1.4 2.0 3.0 3.6
--@part motes 1.5 : 0.5 1.2
--@part papers 6.0 : 0.15 0.4 0.8 1.4 2.0 2.6 3.4 4.6
--@part money 6.0 : 0.15 0.4 0.8 1.4 2.0 2.6 3.4 4.6
--@part breath 4.5 : 0.4 0.8 1.2 1.8 2.6 3.4 4.2
--@part drops 5.0 : 0.6 1.6 2.4 2.6 2.8 3.0 3.6 4.6
--@part salt 5.4 : 0.6 1.3 2.2 3.2 3.5 3.7 3.9 4.2 5.2
--@part tap 2.0 : 0.02 0.06 0.1 0.16 0.25 0.45 0.9
--@part scrape 1.8 : 0.1 0.25 0.5 0.8 1.2
--@part spill 3.0 : 0.15 0.35 0.6 1.0 1.6 2.4
--@part steam 2.0 : 0.3 0.8 1.6
--@part fire 2.0 : 0.6 0.9 1.6
local RS = game:GetService("ReplicatedStorage")
local Graphics = require(RS.Graphics)
local V, C, M = Vector3.new, Color3.fromRGB, Enum.Material
Stage.hall(DAY)
Stage.look(DAY)
local P = Stage.part
-- a corner of a room at x 0..40, z 100..120: stone wall, floor, a lamp
P("RoomFloor", V(120, 1, 40), V(60, 20, 110), C(78, 76, 74), M.Slate)
P("RoomWall", V(120, 16, 1), V(60, 28, 95), C(104, 100, 96), M.Concrete)
P("RoomLeft", V(1, 16, 30), V(0, 28, 110), C(96, 92, 88), M.Concrete)
Graphics.look(Stage.map)
Graphics.set(LEVEL)
Graphics.rain(0, 0)
local Flames = require(RS.Flames)
T.clean()
local DO = {}
function DO.candles()
	local list = {}
	for row = 0, 2 do
		P("Step", V(9, 1.2, 1.4), V(8, 21.1 + row * 0.9, 98.4 - row * 1.4), C(88, 82, 76), M.Marble)
		for i = 0, 12 do
			local h = 0.5 + 0.7 * math.abs(math.noise(i * 3.3, row * 7.7))
			local x, y, z = 4.2 + i * 0.63 + 0.1 * math.noise(i, row), 21.7 + row * 0.9, 98.4 - row * 1.4 + 0.25 * math.noise(i * 1.7, row * 2.1)
			P("Wax", V(h, 0.26, 0.26), CFrame.new(x, y + h / 2, z) * CFrame.Angles(0, 0, math.pi / 2), C(226, 214, 188), M.SmoothPlastic, { Shape = Enum.PartType.Cylinder })
			P("Wick", V(0.03, 0.09, 0.03), V(x, y + h + 0.04, z), C(30, 24, 20), M.SmoothPlastic)
			table.insert(list, V(x, y + h + 0.05, z))
		end
	end
	T.cam(V(6.2, 24.2, 102.8), V(7.6, 23.0, 97.4), 50)
	local c = Flames.candles(list)
	task.wait(1)
	c:draft(V(1, 0, 0.25), 0.95, 0.9)
	task.wait(2)
	c:out(7) c:out(20) c:out(33)
	task.wait(1.6)
	c:stop()
end
function DO.fuse()
	local b = P("Box", V(1.6, 2.2, 0.4), V(20, 25, 95.7), C(120, 124, 122), M.Metal)
	T.cam(V(18.4, 25.2, 101.5), V(20.2, 24.2, 95.7), 60)
	Flames.fuse(CFrame.lookAlong(b.Position + V(0, 0, 0.2), V(0, 0, 1)), { strength = 1 })
end
function DO.dying()
	P("Gen", V(4.2, 2.6, 2.2), V(30, 21.8, 97.2), C(70, 86, 70), M.Metal)
	P("Panel", V(1.8, 1.3, 0.1), V(30, 22.2, 98.35), C(40, 42, 44), M.Metal)
	T.cam(V(27, 24.4, 104.5), V(30.2, 22.0, 97.4), 60)
	Flames.dying(CFrame.lookAlong(V(30, 22.3, 98.5), V(0, 0, 1)), {})
end
function DO.metal()
	local door = P("CarDoor", V(7, 3.2, 0.2), V(42, 22.2, 97.5), C(28, 30, 34), M.SmoothPlastic, { Reflectance = 0.12 })
	P("Road", V(16, 0.1, 10), V(42, 20.55, 100), C(56, 58, 62), M.Asphalt)
	T.cam(V(38.6, 23.6, 104), V(42.2, 22.0, 97.6), 60)
	for i, p in { V(41.2, 22.6, 97.62), V(42.9, 22.1, 97.62), V(43.6, 22.9, 97.62), V(40.4, 21.9, 97.62) } do
		Flames.metal({ Position = p, Normal = V(0, 0, 1) }, (p - V(38.6, 23.6, 104)).Unit)
		task.wait(i == 1 and 0.6 or 0.1)
	end
	door.Parent = nil
end
function DO.tyre()
	P("Road2", V(18, 0.1, 24), V(56, 20.55, 104), C(56, 58, 62), M.Asphalt)
	P("Body", V(5.4, 3, 11), V(56, 23.4, 104), C(150, 152, 150), M.SmoothPlastic)
	local list = {}
	for i, x in { -2.4, 2.4 } do
		P("Wheel", V(1, 2.4, 2.4), V(56 + x, 21.8, 107), C(24, 24, 26), M.SmoothPlastic, { Shape = Enum.PartType.Cylinder })
		list[i] = Flames.tyre(V(56 + x, 20.7, 107.6), { kind = OPT.KIND or "smoke", flow = V(0, 0, 34) })
	end
	T.cam(V(47.6, 24.2, 114.5), V(56.4, 21.8, 107), 60)
	for _, h in list do
		h:slip(1)
	end
	task.wait(2.2)
	for _, h in list do
		h:slip(0)
	end
end
function DO.motes()
	T.cam(V(68, 25, 106), V(74, 25.4, 98.5), 60)
	P("Shade", V(1.6, 0.5, 1.6), V(74, 30.4, 98.5), C(40, 44, 42), M.Metal)
	if not DAY then
		local a = Instance.new("Attachment")
		a.CFrame = CFrame.lookAlong(V(74, 30, 98.5), V(0, -1, 0))
		a.Parent = workspace.Terrain
		local l = Instance.new("SpotLight")
		l.Range, l.Angle, l.Color = 16, 70, C(255, 214, 160)
		l:SetAttribute("B0", 5)
		l.Parent = a
		Graphics.guest("cone", { l }, {})
		task.delay(1.4, Graphics.guest, "cone", nil)
	end
	local f = Flames.fx
	local a, b = f.at(V(74, 30.1, 98.5)), f.at(V(74, 20.6, 98.5))
	local cone = f.beam("Cone", { Attachment0 = a, Attachment1 = b, Width0 = 1.4, Width1 = 9, Color = ColorSequence.new(C(255, 214, 160)), Transparency = NumberSequence.new(0.86) })
	Flames.motes(V(74, 30, 98.5), { dir = V(0, -1, 0), long = 9.4, r0 = 0.7, r1 = 4.2 })
	task.delay(1.45, function() cone:Destroy() end)
end
local function sheets(kind, x)
	T.cam(V(x - 5, 24.6, 108), V(x, 23, 98.6), 62)
	Flames.papers(V(x, 25.6, 99), { kind = kind, count = 34, up = 7, box = V(1.5, 0.6, 1.2), wind = V(1.2, 0, 0.6) })
end
function DO.papers() sheets("paper", 84) end
function DO.money() sheets("money", 84) end
function DO.breath()
	local head = P("Head", V(1.2, 1.2, 1.2), CFrame.lookAlong(V(96, 25.2, 99), V(0.8, 0, 0.6)), C(214, 170, 136), M.SmoothPlastic, { Shape = Enum.PartType.Ball })
	P("Torso", V(2, 2, 1), CFrame.lookAlong(V(96, 23.6, 99), V(0.8, 0, 0.6)), C(40, 42, 48), M.Fabric)
	T.cam(V(97.6, 25.6, 104.6), V(97.2, 25.0, 99), 46)
	local h = Flames.breath(head, { wind = V(0.6, 0, 0) })
	h.phase = 0
	h.pace = 1.3
end
local function shield(kind, x, wipeAt, more) -- a windscreen seen from the seat, two lamps behind it, the wiper goes once
	local z = 104
	local g = P("Shield", V(6, 2.6, 0.08), CFrame.new(x, 25, z) * CFrame.Angles(math.rad(-22), 0, 0), C(190, 205, 210), M.Glass, { Transparency = 0.86 })
	P("Lamp1", V(0.5, 0.5, 0.5), V(x - 2.4, 26.6, 96), C(255, 206, 140), M.Neon)
	P("Lamp2", V(0.4, 0.4, 0.4), V(x + 2.6, 25.4, 96), C(255, 90, 60), M.Neon)
	T.cam(V(x, 25.0, z + 2.6), V(x, 24.9, z), 70)
	task.wait()
	local h = Flames.drops(g, { kind = kind, rain = kind == "rain" and 1 or 0, out = V(0, 0, -1) })
	if more then
		more(h)
	end
	local arm = P("Arm", V(0.09, 2.5, 0.05), g.CFrame, C(20, 20, 22), M.SmoothPlastic)
	arm.Transparency = 1
	task.wait(wipeAt)
	arm.Transparency = 0
	local t0 = T.now()
	while T.now() - t0 < 0.8 do
		local u = (T.now() - t0) / 0.8
		h:wipe(u)
		arm.CFrame = g.CFrame * CFrame.new((u - 0.5) * 6, -0.05, -0.06) * CFrame.Angles(0, 0, (0.5 - u) * 0.5)
		task.wait()
	end
end
function DO.drops()
	shield("rain", 110, 2.3)
end
function DO.salt() -- one grain on the windscreen, then thousands
	shield("salt", 116.5, 3.2, function(h)
		h:rain(0.05)
		task.delay(1.0, h.rain, h, 1.4)
	end)
end
function DO.tap() -- a heavy ring on a dark door that lies there as a table
	P("Desk", V(5, 0.3, 3), V(40, 23, 99), C(34, 28, 24), M.Wood)
	T.cam(V(38.6, 24.7, 101.6), V(40.1, 23.1, 99.2), 44)
	for i = 0, 2 do
		task.delay(i * 0.6, Flames.tap, V(40.2, 23.15, 99.2))
	end
end
function DO.scrape() -- the side of a car along the wall, it drives to the right
	local x = 46
	local side = P("Side", V(9, 2.4, 0.4), V(x, 22, 96.2), C(150, 152, 150), M.SmoothPlastic)
	T.cam(V(x + 2, 24.6, 106), V(x + 6, 22, 96), 62)
	local h = Flames.scrape(side, { flow = V(9, 0, 0) })
	local t0 = T.now()
	while T.now() - t0 < 1.5 do
		side.CFrame = CFrame.new(x + (T.now() - t0) * 9, 22, 96.2)
		task.wait()
	end
	h:stop()
end
function DO.spill() -- salt slides off the roof of a van
	P("Van", V(10, 6, 4), V(86, 23.5, 99), C(196, 198, 196), M.SmoothPlastic)
	T.cam(V(81, 24.6, 109), V(86, 24, 100), 60)
	Flames.spill(CFrame.new(86, 26.5, 101.1), { width = 9, seconds = 1.6 })
end
function DO.steam()
	P("Grill", V(5, 1.6, 0.4), V(30, 22.4, 97.5), C(30, 32, 36), M.Metal)
	T.cam(V(26, 24.4, 104), V(30.5, 23.2, 97.5), 60)
	Flames.steam(CFrame.lookAlong(V(30.4, 22.6, 97.75), V(0.3, 0.7, 0.7)))
end
function DO.fire()
	T.cam(V(8, 25, 124), V(8, 24.4, 97), 60)
	Flames.fire(CFrame.new(8, 20.5, 98.5), 11, 7)
end
for i, p in PARTS do
	task.wait(math.max(0, p.at - T.now()))
	Flames.clear()
	print(string.format("%s starts at %.3f", p.name, T.now()))
	task.spawn(DO[p.name])
end
