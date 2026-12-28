-- everything that breaks, one after the other
--@part pane 3.4 : 0.02 0.06 0.1 0.15 0.2 0.27 0.35 0.45 0.6 0.8 1.1 1.6 2.4 3.2
--@part pane2 1.6 : 0.02 0.06 0.1 0.2 0.35 0.6 1.2
--@part crate 3.0 : 0.02 0.06 0.1 0.16 0.24 0.34 0.5 0.75 1.1 1.8 2.8
--@part plaster 2.6 : 0.02 0.06 0.12 0.2 0.35 0.6 1.0 2.0
--@part bottle 2.0 : 0.02 0.06 0.1 0.16 0.25 0.4 0.7 1.5
--@part lamp 1.8 : 0.02 0.06 0.1 0.2 0.35 0.6 1.2
--@part car 1.8 : 0.02 0.06 0.12 0.25 0.45 0.8 1.5
local RS = game:GetService("ReplicatedStorage")
local Graphics = require(RS.Graphics)
local V, C, M = Vector3.new, Color3.fromRGB, Enum.Material
Stage.hall(DAY)
Stage.look(DAY)
local P = Stage.part
P("RoomFloor", V(120, 1, 40), V(60, 20, 110), C(78, 76, 74), M.Concrete)
P("RoomWall", V(120, 16, 1), V(60, 28, 95), C(148, 140, 126), M.Plaster)
Graphics.look(Stage.map)
Graphics.set(LEVEL)
Graphics.rain(0, 0)
local Debris = require(RS.Debris)
local Fx = require(RS.Flames).fx
Debris.warm()
T.clean()
local DO = {}
local function light(at) -- a room lamp over the place
	if DAY then
		return
	end
	local a = Instance.new("Attachment")
	a.Position = at
	a.Parent = workspace.Terrain
	local l = Instance.new("PointLight")
	l.Range, l.Color = 26, C(255, 222, 180)
	l:SetAttribute("B0", 3)
	l.Parent = a
	Graphics.guest("room", { l }, { shadow = true })
end
local function window(x)
	for _, q in { { V(0.3, 5.4, 0.5), V(-2.65, 0, 0) }, { V(0.3, 5.4, 0.5), V(2.65, 0, 0) }, { V(5.6, 0.3, 0.5), V(0, 2.65, 0) }, { V(5.6, 0.3, 0.7), V(0, -2.65, 0) } } do
		P("Frame", q[1], V(x, 24.6, 100) + q[2], C(66, 58, 50), M.Wood)
	end
	P("Under", V(5.6, 1.5, 0.4), V(x, 21.2, 100), C(120, 112, 100), M.Plaster)
	return P("Glass", V(5, 5, 0.1), V(x, 24.6, 100), C(188, 206, 210), M.Glass, { Transparency = 0.5, Reflectance = 0.08 })
end
local w1 = window(6)
function DO.pane()
	light(V(4, 27.5, 104))
	T.cam(V(2.6, 24.6, 107), V(6.2, 23.4, 100), 60)
	Debris.glass(w1, V(6.9, 25.3, 100), V(0.25, -0.05, -1), { hide = true })
end
function DO.pane2()
	T.cam(V(10, 24.6, 93.5) * V(1, 1, 1) + V(0, 0, 14), V(18, 23.4, 100), 60)
	light(V(16, 27.5, 104))
	local w2 = window(18)
	task.wait()
	Debris.glass(w2, V(16.4, 23.2, 100), V(0.6, -0.1, -0.8), { hide = true })
end
function DO.crate()
	light(V(28, 27.5, 104))
	local c = P("Crate", V(3.4, 3, 3), CFrame.new(30, 22, 100) * CFrame.Angles(0, 0.4, 0), C(150, 118, 80), M.WoodPlanks)
	T.cam(V(26, 24.4, 106.5), V(30, 21.8, 100), 60)
	task.wait()
	Debris.crate(c, c.Position + V(0.3, 0.3, 1.5), V(0.4, 0, -0.9), { hide = true, inside = OPT.INSIDE })
end
function DO.plaster()
	light(V(42, 27.5, 102))
	T.cam(V(39, 25.4, 102.5), V(42, 24.6, 95.6), 60)
	for i, q in { V(42, 25.4, 95.5), V(43.8, 24.2, 95.5), V(40.6, 24.0, 95.5) } do
		task.delay((i - 1) * 0.5, Debris.plaster, { Position = q, Normal = V(0, 0, 1), Instance = Stage.map.RoomWall }, V(0, 0, -1))
	end
end
function DO.bottle()
	light(V(52, 27.5, 102))
	P("Table", V(4, 0.3, 2.4), V(54, 23.2, 99), C(96, 72, 50), M.Wood)
	local list = {}
	for i = 0, 2 do
		list[i] = P("Bottle", V(1.1, 0.34, 0.34), CFrame.new(53 + i, 23.9, 99) * CFrame.Angles(0, 0, math.pi / 2), C(170, 200, 214), M.Glass, { Transparency = 0.45, Shape = Enum.PartType.Cylinder })
	end
	T.cam(V(51.6, 25, 103), V(54.2, 23.6, 99), 56)
	task.wait()
	Debris.bottle(list[1], list[1].Position, V(0.35, 0, -0.93), { hide = true })
end
function DO.lamp()
	light(V(62, 27.5, 102))
	local m = Instance.new("Model")
	P("Cord", V(0.06, 3, 0.06), V(66, 29.2, 99), C(30, 30, 32), M.Metal).Parent = m
	P("Shade", V(1.6, 0.5, 1.6), V(66, 27.6, 99), C(50, 62, 56), M.Metal).Parent = m
	P("Glass", V(0.5, 0.5, 0.5), V(66, 27.2, 99), C(255, 224, 180), M.Neon, { Shape = Enum.PartType.Ball }).Parent = m
	m.Parent = Stage.map
	T.cam(V(62.6, 25, 105), V(66, 25.4, 99), 60)
	task.wait()
	Debris.lamp(m, V(66, 27.2, 99), V(0.3, 0.2, -0.9), { hide = true })
end
function DO.car()
	light(V(76, 27.5, 102))
	P("Door", V(5, 2, 0.3), V(80, 21.6, 99), C(90, 30, 28), M.SmoothPlastic)
	local g = P("Glass", V(4.4, 1.7, 0.08), V(80, 23.4, 99), C(60, 74, 78), M.Glass, { Transparency = 0.4 })
	T.cam(V(76.6, 24.2, 104.6), V(80, 22.6, 99), 56)
	task.wait()
	Debris.carglass(g, V(80.4, 23.6, 99), V(0.3, 0, -0.95), { hide = true })
end
for _, p in PARTS do
	task.wait(math.max(0, p.at - T.now()))
	print(string.format("%s starts at %.3f, %d parts in use", p.name, T.now(), Debris.count()), time())
	task.spawn(DO[p.name])
end
