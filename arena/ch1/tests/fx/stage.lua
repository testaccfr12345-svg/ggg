-- the test stage of the effects: a salt hall at a quay, a yard with heaps, lamps, a van. Plain blocks, only for looking at the effects.
-- run.py puts this in front of every film. Stage.hall(day) -> model, Stage.van() -> model, back window
local Stage = {}
local Tags, C = game:GetService("CollectionService"), Color3.fromRGB
local M, V = Enum.Material, Vector3.new
local map
local function P(name, size, cf, color, mat, more)
	local p = Instance.new("Part")
	p.Name, p.Size, p.CFrame, p.Color, p.Material, p.Anchored = name, size, typeof(cf) == "Vector3" and CFrame.new(cf) or cf, color, mat or M.Concrete, true
	p.TopSurface, p.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
	for k, v in more or {} do
		p[k] = v
	end
	p.Parent = map
	return p
end
Stage.part = P
function Stage.adopt(m) -- a real map is the stage
	map, Stage.map = m, m
end
Stage.ids = {} -- the lamps of this stage, in the order they get light
local function lamp(id, at, look, color, bright, range, angle)
	table.insert(Stage.ids, id)
	local holder = P("Holder_" .. id, V(0.4, 0.4, 0.4), at, C(30, 32, 36), M.Metal)
	local a = Instance.new("Attachment")
	a.CFrame = CFrame.lookAlong(V(), look)
	a.Parent = holder
	local l = Instance.new(angle and "SpotLight" or "PointLight")
	l.Color, l.Range, l.Brightness = color, range, bright
	if angle then
		l.Angle, l.Face = angle, Enum.NormalId.Front
	end
	for k, v in { Id = id, B0 = bright, Zone = "Street", Flicker = "no", Shadow = 1 } do
		l:SetAttribute(k, v)
	end
	l.Parent = a
	P("Glass", V(0.9, 0.2, 0.9), CFrame.new(at - V(0, 0.3, 0)), color, M.Neon)
	return l
end
Stage.lamp = lamp
function Stage.look(day)
	local D = require(game:GetService("ReplicatedStorage").LookKit).Data -- the look of the alley of Mission 1 is only borrowed: no rain, no steam, no roofs of it here
	for _, k in { "steam", "glints", "covers", "curtains", "drips", "streams", "puddles", "runoff" } do
		if D and type(D[k]) == "table" then
			table.clear(D[k])
		end
	end
	if D then
		D.zones, D.zoneBoxes = { Street = Stage.ids }, {} -- one place, its own lamps
	end
	local L = {}
	if day then
		L = { ClockTime = 15.2, Latitude = 36, Brightness = 2.6, Ambient = C(112, 118, 128), OutdoorAmbient = C(140, 148, 160), Exposure = 0, ShiftTop = C(255, 238, 214), AtmoDensity = 0.28, AtmoHaze = 1.2, AtmoColor = C(186, 198, 212), AtmoDecay = C(140, 128, 112), CCTint = C(255, 252, 246), CCSaturation = 0, EnvDiffuse = 1, EnvSpecular = 1 }
	end
	for k, v in L do
		map:SetAttribute(k, v)
	end
	if day then
		local s = Instance.new("Sky")
		s.Parent = map
	end
end
function Stage.hall(day)
	local base = workspace:FindFirstChild("Baseplate")
	if base then
		base.Parent = nil
	end
	map = Instance.new("Model")
	map.Name = "Map_FxTest"
	Stage.map = map
	local STEEL, DARK, RUST = C(98, 108, 114), C(30, 32, 35), C(120, 74, 52)
	P("Quay", V(300, 2, 250), V(0, -1, 0), C(92, 94, 98), M.Concrete)
	P("Water", V(900, 1, 900), V(0, -3, 0), C(16, 24, 32), M.SmoothPlastic, { Reflectance = 0.12 })
	for i = -6, 6 do -- joints of the slabs, bollards at the edge
		P("Joint", V(0.25, 0.02, 250), V(i * 22, 0.01, 0), C(70, 72, 75))
	end
	-- hall: 120 x 26 x 90, front to +z at z = -65
	local W, H, D, z = 120, 26, 90, -65
	local wall = { M.Metal }
	local function front(x0, x1, y0, y1)
		P("Front", V(x1 - x0, y1 - y0, 0.6), V((x0 + x1) / 2, (y0 + y1) / 2, z), STEEL, wall[1])
	end
	front(-60, -35.3, 0, H) front(-22.3, 22.3, 0, H) front(35.3, 60, 0, H) front(-35.3, -22.3, 11.5, H) front(22.3, 35.3, 11.5, H)
	for x = -59, 59, 2.95 do
		local over = math.abs(math.abs(x) - 28.8) < 6.8
		P("Rib", V(0.5, over and H - 11.5 or H, 0.35), V(x, over and (H + 11.5) / 2 or H / 2, z + 0.4), STEEL:Lerp(C(60, 66, 70), 0.35), wall[1])
	end
	P("Side", V(0.6, H, D), V(-60, H / 2, z - D / 2), STEEL, wall[1])
	P("Side", V(0.6, H, D), V(60, H / 2, z - D / 2), STEEL, wall[1])
	P("Back", V(W, H, 0.6), V(0, H / 2, z - D), STEEL, wall[1])
	P("Floor", V(W, 0.4, D), V(0, 0.0, z - D / 2), C(70, 70, 70))
	for _, s in { -1, 1 } do
		Tags:AddTag(P("RoofSlab", V(W + 3, 0.5, D / 2 + 2), CFrame.new(0, H + 2.6, z - D / 2 + s * D / 4) * CFrame.Angles(math.rad(s * 6.8), 0, 0), C(66, 72, 78), wall[1]), "BlastRoof")
	end
	Tags:AddTag(P("Ridge", V(W + 3, 1.2, 2.2), V(0, H + 5.4, z - D / 2), C(52, 56, 60), wall[1]), "BlastRoof")
	for x = -50, 50, 12.5 do -- windows under the roof
		if math.abs(math.abs(x) - 0) > 1 then
			local w = P("Pane", V(6, 2.6, 0.15), V(x, 19.5, z + 0.45), C(36, 44, 52), M.Glass, { Transparency = 0.15, Reflectance = 0.1 })
			w:SetAttribute("Wave", "pane")
			Tags:AddTag(w, "Wave")
			local g = P("Gap", V(5.6, 2.2, 0.1), CFrame.lookAlong(V(x, 19.5, z + 0.42), V(0, 0, 1)), C(255, 255, 255), nil, { Transparency = 1, CanCollide = false, CanQuery = false })
			g:SetAttribute("Crack", true)
			Tags:AddTag(g, "BlastGap")
		end
	end
	for i, x in { -28.8, 28.8 } do -- two roll doors: one open, one half down
		local g = P("Gap", V(13, 11.5, 0.2), CFrame.lookAlong(V(x, 5.75, z), V(0, 0, 1)), C(255, 255, 255), nil, { Transparency = 1, CanCollide = false, CanQuery = false })
		Tags:AddTag(g, "BlastGap")
		if i == 1 then
			local leaf = P("RollDoor", V(13, 6.4, 0.25), V(x, 8.3, z + 0.25), C(128, 134, 138), M.CorrodedMetal)
			Tags:AddTag(leaf, "BlastSheet")
		end
	end
	for _, q in { { -30, -92 }, { 0, -96 }, { 28, -90 }, { -12, -118 }, { 34, -122 } } do -- salt in the hall
		P("Heap", V(20, 12, 20), V(q[1], 0, q[2]), C(224, 228, 232), M.Sand, { Shape = Enum.PartType.Ball, CanCollide = false })
	end
	-- the yard
	for _, q in { { -48, -30, 17 }, { -36, -14, 11 }, { 46, -34, 19 }, { 56, -12, 13 } } do
		P("Heap", V(q[3], q[3], q[3]), V(q[1], -q[3] * 0.18, q[2]), C(222, 226, 230), M.Sand, { Shape = Enum.PartType.Ball })
	end
	P("Box1", V(20, 8.6, 8.4), CFrame.new(10, 4.3, -38) * CFrame.Angles(0, 0.35, 0), RUST, M.CorrodedMetal)
	P("Box2", V(20, 8.6, 8.4), CFrame.new(-66, 4.3, 14) * CFrame.Angles(0, 1.2, 0), C(48, 70, 88), M.CorrodedMetal)
	for _, x in { -40, -15, 18, 44 } do
		P("Bollard", V(2, 1.6, 1.6), CFrame.new(x, 1, 60) * CFrame.Angles(0, 0, math.pi / 2), DARK, M.Metal, { Shape = Enum.PartType.Cylinder })
	end
	for i, x in { -44, 40 } do
		P("Post", V(0.7, 20, 0.7), V(x, 10, 6), C(60, 63, 66), M.Metal)
		P("Arm", V(0.4, 0.4, 5), V(x, 20, 3.8), C(60, 63, 66), M.Metal)
		if not day then
			lamp("S" .. i, V(x, 19.7, 1.4), V(0, -1, 0), C(255, 196, 128), 3.2, 56, 118)
		end
	end
	-- near the eye: a shed roof with a hanging lamp, a window
	P("ShedPost", V(0.6, 11, 0.6), V(17, 5.5, 30), C(74, 66, 58), M.Wood)
	P("ShedRoof", V(12, 0.4, 9), V(21, 11, 33), C(64, 60, 56), M.Wood)
	local hang = Instance.new("Model")
	hang.Name = "HangLamp"
	local cord = P("Cord", V(0.08, 2.6, 0.08), V(16.4, 9.5, 30.6), DARK, M.Metal)
	local shade = P("Shade", V(1.5, 0.5, 1.5), V(16.4, 8.1, 30.6), C(46, 58, 52), M.Metal)
	local bulb = P("Glass", V(0.4, 0.4, 0.4), V(16.4, 7.85, 30.6), C(255, 214, 160), day and M.Glass or M.Neon, { Shape = Enum.PartType.Ball })
	for _, p in { cord, shade, bulb } do
		p.Parent = hang
	end
	hang.Parent = map
	hang:SetAttribute("Wave", "hang")
	Tags:AddTag(hang, "Wave")
	local shedWall = P("ShedWall", V(0.4, 11, 9), V(26.8, 5.5, 33), C(86, 80, 74), M.WoodPlanks)
	local pane = P("ShedPane", V(0.1, 3, 4), V(26.5, 5.8, 32), C(170, 190, 196), M.Glass, { Transparency = 0.55, Reflectance = 0.1 })
	pane:SetAttribute("Wave", "pane")
	pane:SetAttribute("Breaks", "glass")
	Tags:AddTag(pane, "Wave")
	map.Parent = workspace
	return map
end
function Stage.van(cf) -- Rosa's van from inside: the back doors stand open a little. Returns the model and the window
	local van = Instance.new("Model")
	van.Name = "Van"
	local was = map
	map = van
	local IN, OUT = C(52, 54, 58), C(206, 208, 206)
	P("Floor", V(6.4, 0.3, 14), V(0, 0, 0), C(44, 44, 46), M.DiamondPlate)
	P("Roof", V(6.4, 0.3, 14), V(0, 6.2, 0), IN, M.SmoothPlastic)
	P("L", V(0.3, 6.2, 14), V(-3.2, 3.1, 0), IN, M.SmoothPlastic)
	P("R", V(0.3, 6.2, 14), V(3.2, 3.1, 0), IN, M.SmoothPlastic)
	for _, s in { -1, 1 } do -- door leaves with a window each, held by a strap
		local hinge = CFrame.new(s * 3.1, 3.1, -7) * CFrame.Angles(0, s * math.rad(24), 0)
		P("Leaf", V(3, 2.2, 0.25), hinge * CFrame.new(-s * 1.5, -1.9, 0), OUT:Lerp(IN, 0.6), M.SmoothPlastic)
		P("Leaf", V(3, 0.7, 0.25), hinge * CFrame.new(-s * 1.5, 2.65, 0), OUT:Lerp(IN, 0.6), M.SmoothPlastic)
		for _, q in { 0.25, 2.75 } do
			P("Leaf", V(0.5, 3.1, 0.25), hinge * CFrame.new(-s * q, 0.75, 0), OUT:Lerp(IN, 0.6), M.SmoothPlastic)
		end
	end
	local w = P("Window", V(6, 5.6, 0.1), V(0, 3.1, -7), C(200, 210, 215), M.Glass, { Transparency = 1, CanQuery = false, CanCollide = false })
	van.WorldPivot = CFrame.new()
	van:PivotTo(cf or CFrame.new())
	map = was
	van.Parent = workspace
	return van, w
end
