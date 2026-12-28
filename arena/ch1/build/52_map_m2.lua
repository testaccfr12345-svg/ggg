-- Map_M2: the salt warehouse at the docks (Mission 2, HIS GUNS). Everything stands in maps/Map_M2/layout.json, made by maps/Map_M2/layout.py: change it there, never here.
-- You walk in along -Z, +X is on your right. Yard 0, hall and quay 4, gallery 18. Handrails and wire stop men and you, but no eye and no bullet (group SeeThrough).
local V, CF, C = Vector3.new, CFrame.new, Color3.fromRGB
local D = K.data("layout.json")
local M = K.map(D.name)
local F = M.F
for _, n in { "Moving", "Marks", "Areas", "Uses", "Paths" } do
	F[n] = K.new("Folder", M.map, { Name = n })
end
local NO = { CanCollide = false, CanQuery = false }

local function value(v) -- numbers out of the json: { x, y, z } = degrees of an opened door or a way
	return if type(v) == "table" then CFrame.Angles(math.rad(v[1]), math.rad(v[2]), math.rad(v[3])) else v
end
local function attributes(o, list)
	for k, v in list or {} do
		o:SetAttribute(k, value(v))
	end
end
local function make(size, cf, d, folder)
	local look = D.looks[d.look]
	local p = M:part(size, cf, look[3], look[1], folder, { Name = d.n, MaterialVariant = look[2] })
	if d.solid == false then
		p.CanCollide, p.CanQuery = false, false
	elseif d.group then
		p.CollisionGroup = d.group
		p.CanQuery = d.group ~= "PlayerWall"
	end
	p.Transparency = d.tr or 0
	if d.solid ~= false and not d.group and folder ~= F.Ground then
		p:SetAttribute("Surface", true)
	end
	p.CastShadow = d.cast == true or d.solid ~= false and not d.tr and size.Magnitude > 9
	attributes(p, d.a)
	return p
end
local function box(d, folder)
	local b = d.b
	return make(V(b[2] - b[1], b[4] - b[3], b[6] - b[5]), CF((b[1] + b[2]) / 2, (b[3] + b[4]) / 2, (b[5] + b[6]) / 2), d, folder)
end

-- ===== ground, walls, slopes
for _, d in D.blocks do
	box(d, F[d["in"]])
end
for _, d in D.parts do
	make(V(table.unpack(d.s)), CF(table.unpack(d.cf)), d, F[d["in"]])
end
local TURN = { ["+z"] = 0, ["-z"] = 180, ["+x"] = 90, ["-x"] = -90 }
for _, d in D.wedges do
	local b, along = d.b, string.sub(d.up, 2) == "x"
	local w, h, l = b[2] - b[1], b[4] - b[3], b[6] - b[5]
	local look = d.look and D.looks[d.look]
	local p = K.new("WedgePart", nil, { Name = d.n, Anchored = true, CanTouch = false, CastShadow = look ~= nil, Transparency = if look then 0 else 1, Material = Enum.Material[if look then look[1] else d.mat or "Concrete"], TopSurface = Enum.SurfaceType.Smooth, BottomSurface = Enum.SurfaceType.Smooth })
	if look then
		p.Color, p.MaterialVariant = C(table.unpack(look[3])), look[2]
	end
	p.Size = if along then V(l, h, w) else V(w, h, l)
	p.CFrame = CF((b[1] + b[2]) / 2, (b[3] + b[4]) / 2, (b[5] + b[6]) / 2) * CFrame.Angles(0, math.rad(TURN[d.up]), 0)
	attributes(p, d.a)
	p.Parent = F[d["in"]]
end
for _, h in D.heaps do -- road salt: a dome to look at, two blocks nobody climbs on
	local p = M:part(V(h.r * 2, h.h, h.r * 2), CF(h.at[1], h.at[2], h.at[3]), D.looks.saltheap[3], D.looks.saltheap[1], F.Ground, { Name = h.n, CanCollide = false, CanQuery = false, CastShadow = true })
	K.new("SpecialMesh", p, { MeshType = Enum.MeshType.Sphere, Scale = V(1, 2, 1) })
	for _, yaw in { 0, 45 } do
		local s = M:part(V(h.r * 1.42, h.h * 0.94, h.r * 1.42), CF(h.at[1], h.h * 0.47, h.at[3]) * CFrame.Angles(0, math.rad(yaw), 0), D.looks.saltheap[3], D.looks.saltheap[1], F.Ground, { Name = h.n, Transparency = 1 })
		s:SetAttribute("Surface", true)
	end
end
for _, w in D.walls do
	M:wall(table.unpack(w))
end

-- ===== things that stand about: the boxes one bumps into always come from the layout, so the way through the map never changes
local function vehicle(d, cf) -- grey, with the names Drive knows: front to -Z
	local m = K.new("Model", F.Moving, { Name = d.n })
	local function p(n, size, x, y, z, look, o)
		local q = make(size, cf * CF(x, y, z), { n = n, look = look }, m)
		for k, v in o or {} do
			q[k] = v
		end
		return q
	end
	p("Body", V(6.2, 0.32, 11.1), 0, 2.18, 3.15, "white")
	p("SideL", V(0.3, 5.8, 11), -3.16, 5.2, 3.2, "white")
	p("SideR", V(0.3, 5.8, 11), 3.16, 5.2, 3.2, "white")
	p("Roof", V(6.6, 0.4, 14), 0, 8.2, 1.5, "white")
	p("Wall", V(6.2, 5.7, 0.2), 0, 5.1, -2.34, "white")
	p("Nose", V(6.4, 2.6, 5.8), 0, 3, -6.3, "white")
	p("CabTop", V(6.4, 0.4, 3.8), 0, 8.2, -4.4, "white")
	p("Glass", V(6.1, 2.6, 0.12), 0, 6.1, -6.6, "glass", { Transparency = 0.5, CollisionGroup = "SeeThrough" })
	for n, x in { DoorFL = -3.16, DoorFR = 3.16 } do
		p(n, V(0.3, 5.9, 3.6), x, 4.5, -4.19, "white").PivotOffset = CF(0, 0, -1.8)
	end
	for n, x in { DoorRL = -1.4, DoorRR = 1.4 } do
		p(n, V(2.7, 5.4, 0.24), x, 4.85, 8.74, "white").PivotOffset = CF(x * 0.97, 0, 0)
	end
	for n, w in { WheelFL = { -2.9, -5.6 }, WheelFR = { 2.9, -5.6 }, WheelRL = { -2.9, 5.6 }, WheelRR = { 2.9, 5.6 } } do
		p(n, V(0.8, 2.3, 2.3), w[1], 1.15, w[2], "rubber", NO)
	end
	for n, x in { HeadL = -2.2, HeadR = 2.2 } do
		p(n, V(1, 0.6, 0.2), x, 2.9, -9.25, "glowcold", NO)
	end
	for n, x in { TailL = -2.96, TailR = 2.96 } do
		p(n, V(0.5, 1, 0.2), x, 3.6, 8.95, "red", NO)
	end
	for n, s in { SeatDriver = { -1.62, 3.35, -3.6 }, SeatPassenger = { 1.62, 3.35, -3.6 }, StandBack = { 0, 2.35, 7.3 }, SeatBack = { 2.3, 3.95, 5 } } do
		p(n, V(1.4, 0.1, 1.4), s[1], s[2], s[3], "dark", { CanCollide = false, CanQuery = false, Transparency = if n == "StandBack" then 1 else 0 })
	end
	m.WorldPivot = cf
end
local function stand(d)
	local cf = CF(table.unpack(d.at)) * CFrame.Angles(0, math.rad(d.yaw), 0)
	if d.vehicle then
		return vehicle(d, cf)
	end
	local kind = D.stand[d.m]
	local m = K.new("Model", F[d.to or "Props"], { Name = d.n })
	for i, b in kind.col do
		make(V(b[4], b[5], b[6]) * d.s, cf * CF(b[1] * d.s, b[2] * d.s, b[3] * d.s), { n = "Solid", look = kind.look }, m)
	end
	m.WorldPivot = cf
end
for _, d in D.props do
	stand(d)
end

-- ===== what moves, breaks, shows and hides (attributes: head of Props.client)
for _, t in D.things do
	local m = K.new("Model", F[t["in"]], { Name = t.n })
	local at = if t.pivot then CF(table.unpack(t.pivot)) else CF()
	for _, d in t.parts do
		local p = box(d, m)
		if d.headto then
			local to = V(table.unpack(d.headto))
			p.CFrame = CFrame.lookAt(p.Position, to)
		end
	end
	m.WorldPivot = at
	attributes(m, t.a)
end

-- ===== lamps
for _, l in D.lamps do
	local h = M:lamp(l.id, l.pos, l.color, l.brightness, l.range, l.angle, if l.aim then V(table.unpack(l.aim)) else nil, l.zone, l.flicker, l.shadow)
	h:SetAttribute("Zone", l.zone)
	if l.flag then
		h.Source.Light:FindFirstChildWhichIsA("Light"):SetAttribute("Flag", l.flag)
		h.Source.Light:FindFirstChildWhichIsA("Light").Enabled = false
	end
end

-- ===== places. A mark: its lower side stands on the ground, it looks along -Z
local function plate(size, cf, name, folder, a)
	local p = M:part(size, cf, { 255, 200, 60 }, "SmoothPlastic", folder, { Name = name, Transparency = 1, CanCollide = false, CanQuery = false })
	attributes(p, a)
	return p
end
for _, m in D.marks do
	local x, y, z = table.unpack(m.at)
	local at, to = V(x, y + 0.2, z), V(m.look[1], y + 0.2, m.look[2])
	plate(V(1, 0.4, 1), CFrame.lookAt(at, to), m.n, F.Marks, m.a)
	if m.n == "PlayerStart" then
		M:start(V(x, y + 0.1, z), to)
	end
end
for _, a in D.areas do
	local b = a.b
	plate(V(b[2] - b[1], b[4] - b[3], b[6] - b[5]), CF((b[1] + b[2]) / 2, (b[3] + b[4]) / 2, (b[5] + b[6]) / 2), a.n, F.Areas, a.a)
end
for _, u in D.uses do
	plate(V(0.4, 0.4, 0.4), CF(table.unpack(u.at)), u.n, F.Uses, u.a)
end
for name, w in D.paths do
	local f = K.new("Folder", F.Paths, { Name = name })
	attributes(f, w.a)
	for i, at in w.p do
		plate(V(1, 0.4, 1), CF(at[1], at[2] + 0.2, at[3]), tostring(i), f)
	end
end

-- ===== light and air (the client's Graphics reads the same out of RS.Look.Map_M2)
local look = {}
for k, v in D.light do
	look[k] = if type(v) == "table" then C(table.unpack(v)) else v
end
M:look(look)
M:sky("M1_SkySide", "M1_SkyUp", "M1_SkyDown")
M:done()
