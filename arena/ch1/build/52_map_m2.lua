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
	for i = 1, 6 do -- what stops feet and bullets follows the dome in six steps. (One block as wide as the heap stopped shots over it: "i shoot his head but it counted as ground")
		local y0, y1 = h.h * (i - 1) / 6, h.h * i / 6
		local r = h.r * math.sqrt(1 - ((y0 + y1) / 2 / h.h) ^ 2)
		for _, yaw in { 0, 45 } do
			local s = M:part(V(r * 1.46, y1 - y0, r * 1.46), CF(h.at[1], (y0 + y1) / 2, h.at[3]) * CFrame.Angles(0, math.rad(yaw), 0), D.looks.saltheap[3], D.looks.saltheap[1], F.Ground, { Name = h.n, Transparency = 1 })
			s:SetAttribute("Surface", true)
		end
	end
	M:wall(h.at[1] - h.r * 0.71, h.at[1] + h.r * 0.71, 0, h.h * 0.94, h.at[3] - h.r * 0.71, h.at[3] + h.r * 0.71) -- only for him: nobody climbs on it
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
	for n, s in { SeatDriver = { -1.3, 3.35, -3.6 }, SeatPassenger = { 1.62, 3.35, -3.6 }, StandBack = { 0, 2.35, 7.3 }, SeatBack = { 2.3, 3.95, 5 } } do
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

-- ===== the finished look. Grey boxes stay as the bodies (invisible), models and details are only to look at
local rng = Random.new(7)
local function hide(o)
	for _, q in if o:IsA("BasePart") then { o } else o:GetDescendants() do
		if q:IsA("BasePart") then
			q.Transparency, q.CastShadow = 1, false
		end
	end
end
local function put(name, cf, o, folder) -- a finished model, only to look at
	o = o or {}
	o.solid, o.light = false, false
	local ok, m = pcall(K.prop, name, o)
	if not ok then -- not in this table of assets yet: a plain stand-in, and the build says so
		K.say("Map_M2: missing model " .. name)
		local d = K.about(name)
		m = Instance.new("Model")
		m.Name = name
		local k = o.scale or 1
		for _, c in d.colliders or {} do
			local q = M:part(V(table.unpack(c.size)) * k, CF(V(table.unpack(c.at)) * k), { 128, 104, 78 }, "WoodPlanks", m, { CanCollide = false, CanQuery = false, Name = "StandIn" })
			q.CFrame *= CFrame.Angles(0, math.rad(c.yaw or 0), 0)
		end
		m.WorldPivot = CF()
	end
	m:PivotTo(cf)
	m.Parent = folder or F.Props
	return m
end
local function at(x, y, z, yaw)
	return CF(x, y, z) * CFrame.Angles(0, math.rad(yaw or 0), 0)
end
local function deco(size, cf, color, mat, o, folder)
	local p = M:part(size, cf, color, mat, folder or F.Props, { CanCollide = false, CanQuery = false, Name = "Detail" })
	for k, v in o or {} do
		p[k] = v
	end
	return p
end
local function bx(x0, x1, y0, y1, z0, z1, color, mat, o, folder)
	return deco(V(x1 - x0, y1 - y0, z1 - z0), CF((x0 + x1) / 2, (y0 + y1) / 2, (z0 + z1) / 2), color, mat, o, folder)
end
local function rod(a, b, t, color, mat, folder)
	return M:bar(a, b, t, color, mat or "Metal", folder or F.Props)
end
local function disc(c, d, h, color, mat, o) -- a flat round thing on the ground
	local p = deco(V(h, d, d), CF(c) * CFrame.Angles(0, 0, math.pi / 2), color, mat, o)
	p.Shape = Enum.PartType.Cylinder
	return p
end
local function wheel(cf, d, w) -- axle along x of cf
	for _, q in { { w, d, { 26, 27, 29 }, "Rubber" }, { w + 0.1, d * 0.5, { 120, 112, 96 }, "CorrodedMetal" }, { w + 0.2, d * 0.18, { 60, 60, 62 }, "Metal" } } do
		deco(V(q[1], q[2], q[2]), cf, q[3], q[4]).Shape = Enum.PartType.Cylinder
	end
end

-- ----- things that stand about
local RUST, DARK, STEEL, WOOD = { 112, 78, 58 }, { 34, 36, 38 }, { 96, 102, 104 }, { 128, 104, 78 }
local CONT = { ContRust = "Rust", ContPetrol = "Petrol", ContPale = "Pale" }
local SAME = { SaltPallet = true, SaltTower = true, PalletStack = true, GunStack = true, Cartons = true, CartonWall = true, NailCrate = true, RackSacks = true, RackBoxes = true, RackFull = true, RackLow = true, Forklift = true, SackHeap = true, HoistStack = true, SteelDesk = true, OfficeChair = true, Locker = true, QuayCrane = true, Bollard = true }
local MADE = {}
function MADE.Drum(c)
	disc(c * V(0, 1.45, 0), 1.5, 2.9, { 62, 84, 86 }, "CorrodedMetal")
	for _, y in { 0.15, 1, 1.95, 2.8 } do
		disc(c * V(0, y, 0), 1.64, 0.14, RUST, "CorrodedMetal")
	end
end
function MADE.CableDrum(c)
	for _, x in { -2.2, 2.2 } do
		deco(V(0.35, 3.4, 3.4), c * CF(x, 1.7, 0), WOOD, "WoodPlanks").Shape = Enum.PartType.Cylinder
		deco(V(0.5, 0.8, 0.8), c * CF(x, 1.7, 0), STEEL, "Metal").Shape = Enum.PartType.Cylinder
	end
	deco(V(4.1, 2.4, 2.4), c * CF(0, 1.7, 0), DARK, "Rubber").Shape = Enum.PartType.Cylinder
	for x = -1.6, 1.6, 0.55 do
		deco(V(0.3, 2.56, 2.56), c * CF(x, 1.7, 0), { 24, 24, 26 }, "Rubber").Shape = Enum.PartType.Cylinder
	end
end
function MADE.RoadBarrier(c)
	local col = { 150, 150, 146 }
	deco(V(5.2, 0.8, 1.5), c * CF(0, 0.4, 0), col, "Concrete")
	deco(V(5.2, 2.4, 0.7), c * CF(0, 2, 0), col, "Concrete")
	for x = -2, 2, 1.33 do
		deco(V(0.6, 0.7, 0.74), c * CF(x, 2.6, 0) * CFrame.Angles(0, 0, 0.5), { 176, 62, 44 }, "SmoothPlastic")
	end
end
function MADE.Skip(c)
	for _, x in { -3.1, 3.1 } do
		deco(V(0.3, 3.4, 12.4), c * CF(x, 2.1, 0), { 120, 92, 50 }, "CorrodedMetal")
		for z = -5, 5, 2.5 do
			deco(V(0.5, 3.4, 0.35), c * CF(x, 2.1, z), RUST, "CorrodedMetal")
		end
		deco(V(0.6, 0.35, 12.6), c * CF(x, 3.9, 0), RUST, "CorrodedMetal")
	end
	for _, z in { -6.15, 6.15 } do
		deco(V(6.5, 3.4, 0.3), c * CF(0, 2.1, z), { 120, 92, 50 }, "CorrodedMetal")
	end
	deco(V(6.2, 0.4, 12.4), c * CF(0, 0.5, 0), RUST, "CorrodedMetal")
	for i = 1, 14 do
		deco(V(rng:NextNumber(1, 3), 0.25, rng:NextNumber(0.4, 1.4)), c * CF(rng:NextNumber(-2, 2), rng:NextNumber(1.5, 3.2), rng:NextNumber(-5, 5)) * CFrame.Angles(rng:NextNumber(-0.4, 0.4), rng:NextNumber(0, 3), rng:NextNumber(-0.4, 0.4)), WOOD, "Wood")
	end
end
function MADE.FilingCabinet(c)
	deco(V(1.6, 4.6, 2.2), c * CF(0, 2.3, 0), { 92, 104, 92 }, "Metal")
	for i = 0, 3 do
		deco(V(1.45, 1, 0.1), c * CF(0, 0.6 + i * 1.12, 1.14), { 104, 116, 102 }, "Metal")
		deco(V(0.6, 0.12, 0.14), c * CF(0, 0.85 + i * 1.12, 1.24), { 190, 188, 178 }, "Metal")
		deco(V(0.5, 0.25, 0.04), c * CF(0, 0.55 + i * 1.12, 1.21), { 214, 206, 180 }, "SmoothPlastic")
	end
end
function MADE.WorkBench(c)
	for i = 0, 3 do
		deco(V(6.4, 0.3, 0.5), c * CF(0, 2.35, -0.78 + i * 0.52), { 132 - i * 5, 104, 72 }, "WoodPlanks")
	end
	for _, x in { -3, 3 } do
		for _, z in { -0.85, 0.85 } do
			deco(V(0.25, 2.2, 0.25), c * CF(x, 1.1, z), STEEL, "Metal")
		end
	end
	deco(V(6.2, 0.2, 1.8), c * CF(0, 0.7, 0), RUST, "CorrodedMetal")
	put("Hd_ToolBox", c * CF(-1.8, 2.5, 0))
	put("Hd_Vice", c * CF(2.4, 2.5, 0.4))
end
function MADE.Bench(c)
	for _, x in { -0.45, 0, 0.45 } do
		deco(V(0.4, 0.2, 6), c * CF(x, 1.5, 0), WOOD, "Wood")
	end
	for _, z in { -2.6, 2.6 } do
		deco(V(1.2, 1.4, 0.2), c * CF(0, 0.7, z), DARK, "Metal")
	end
end
function MADE.GunRack(c)
	put("GunRackEmpty", c)
end
function MADE.RadioShelf(c)
	for _, y in { 0.9, 2.5 } do
		deco(V(4.4, 0.18, 1.3), c * CF(0, y, 0), WOOD, "Wood")
	end
	for _, x in { -2.1, 2.1 } do
		deco(V(0.18, 2.6, 1.2), c * CF(x, 1.3, 0), STEEL, "Metal")
	end
	put("RadioSet", c * CF(0, 2.6, 0))
	put("It_Mug", c * CF(1.5, 2.6, 0.2))
	put("It_Folder", c * CF(-1.2, 1, 0))
end
function MADE.Loader(c)
	local Y = { 168, 128, 40 }
	deco(V(5.6, 2.2, 8.6), c * CF(0, 3, 3.2), Y, "CorrodedMetal")
	deco(V(5.2, 1.6, 3), c * CF(0, 4.9, 5.9), Y, "Metal")
	for i = -2, 2 do
		deco(V(4.4, 0.14, 0.12), c * CF(0, 4.9 + i * 0.25, 7.45), DARK, "Metal")
	end
	for _, x in { -2.2, 2.2 } do
		for _, z in { -0.4, 3.5 } do
			deco(V(0.3, 4.4, 0.3), c * CF(x, 6.6, z), DARK, "Metal")
		end
		rod(c * V(x, 4.6, -0.6), c * V(x, 2.6, -8.6), 0.7, Y, "CorrodedMetal")
		rod(c * V(x * 0.6, 3, -1.2), c * V(x * 0.6, 3.1, -6), 0.35, { 170, 172, 170 })
		for _, z in { -3, 5 } do
			wheel(c * CF(x * 1.42, 2, z), 4, 1.3)
			deco(V(1.6, 0.3, 4.6), c * CF(x * 1.42, 4.2, z), Y, "CorrodedMetal")
		end
	end
	deco(V(5, 0.35, 4.6), c * CF(0, 8.9, 1.6), Y, "CorrodedMetal")
	deco(V(4.4, 3.2, 0.08), c * CF(0, 6.8, -0.5), { 120, 140, 146 }, "Glass", { Transparency = 0.6 })
	disc(c * V(0, 9.3, 1.6), 0.7, 0.45, { 214, 138, 30 }, "Neon")
	deco(V(7.8, 3.2, 0.35), c * CF(0, 2, -7.7), RUST, "CorrodedMetal")
	deco(V(7.8, 0.35, 3.4), c * CF(0, 0.35, -9.2), STEEL, "CorrodedMetal")
	for _, x in { -3.75, 3.75 } do
		deco(V(0.3, 2.4, 3.2), c * CF(x, 1.5, -9.2), RUST, "CorrodedMetal")
	end
	for x = -3.2, 3.2, 1.28 do
		deco(V(0.4, 0.25, 0.9), c * CF(x, 0.3, -11.2), STEEL, "Metal")
	end
	for i = 1, 8 do
		deco(V(2, 0.8, 1.6), c * CF(rng:NextNumber(-2.6, 2.6), 0.9, rng:NextNumber(-9.8, -8.6)) * CFrame.Angles(rng:NextNumber(-0.3, 0.3), rng:NextNumber(0, 3), 0.2), { 226, 228, 228 }, "Salt")
	end
end
function MADE.Truck(c)
	local body, cab = { 76, 96, 98 }, { 112, 52, 40 }
	deco(V(8.2, 9, 15.4), c * CF(0, 6.4, 2.9), body, "Metal", { CastShadow = true })
	for _, x in { -4.2, 4.2 } do
		for z = -4.4, 10.4, 1.48 do
			deco(V(0.2, 8.8, 0.35), c * CF(x, 6.4, z), { 62, 80, 84 }, "CorrodedMetal")
		end
		deco(V(0.3, 0.5, 15.6), c * CF(x, 10.8, 2.9), STEEL, "Metal")
		deco(V(0.3, 0.6, 15.6), c * CF(x, 1.9, 2.9), RUST, "CorrodedMetal")
		for _, z in { -8, 5, 8.2 } do
			wheel(c * CF(x * 0.92, 1.5, z), 3, 1.2)
		end
		deco(V(0.1, 2.4, 3), c * CF(x * 0.96, 6.6, -8.6), { 40, 52, 60 }, "Glass", { Reflectance = 0.15 })
		rod(c * V(x, 5.4, -10.4), c * V(x * 1.14, 7.4, -10.4), 0.2, DARK)
		deco(V(0.25, 1.4, 0.6), c * CF(x * 1.14, 7, -10.4), DARK, "SmoothPlastic")
	end
	for _, x in { -1.9, 1.9 } do
		for _, dx in { -1.4, 1.4 } do
			rod(c * V(x + dx, 2.4, 10.75), c * V(x + dx, 10.4, 10.75), 0.18, STEEL)
		end
		deco(V(0.8, 0.5, 0.15), c * CF(x * 1.8, 1.8, 10.75), { 190, 40, 30 }, "Neon")
		deco(V(1.1, 0.7, 0.2), c * CF(x * 1.5, 2.6, -10.75), { 250, 236, 200 }, "Neon")
	end
	deco(V(7.8, 5.2, 5.4), c * CF(0, 4.6, -7.9), cab, "CorrodedMetal", { CastShadow = true })
	deco(V(7.4, 2.4, 4.6), c * CF(0, 8.2, -7.6), cab, "Metal")
	deco(V(6.8, 2.2, 0.12), c * CF(0, 7.9, -9.95), { 40, 52, 60 }, "Glass", { Reflectance = 0.2 })
	for i = 0, 5 do
		deco(V(4.6, 0.18, 0.2), c * CF(0, 3.2 + i * 0.36, -10.65), STEEL, "Metal")
	end
	deco(V(8.2, 0.8, 0.7), c * CF(0, 1.8, -10.6), DARK, "Metal")
	deco(V(5, 0.5, 19), c * CF(0, 1.9, 0), DARK, "Metal")
end

local function solidOnly(m) -- the grey boxes of a thing: still in the way of feet and bullets, nothing to see
	for _, p in m:GetChildren() do
		if p.Name == "Solid" then
			hide(p)
		end
	end
end
for _, d in D.props do
	local c = CF(table.unpack(d.at)) * CFrame.Angles(0, math.rad(d.yaw), 0)
	local folder = F[d.to or "Props"]
	if d.vehicle then
		local m = folder:FindFirstChild(d.n)
		local v = put("RosaVan", c, nil, folder)
		for _, p in m:GetChildren() do
			if p.Name ~= "Seat" and not string.find(p.Name, "Seat") and p.Name ~= "StandBack" then
				hide(p)
			end
		end
		for _, q in v:GetChildren() do
			local old = m:FindFirstChild(q.Name)
			if old and q.Name ~= "Body" then
				old:Destroy()
			elseif q.Name == "Body" then
				q.Name = "Shell"
			end
			q.Parent = m
		end
		v:Destroy()
	elseif CONT[d.m] or SAME[d.m] or d.m == "NoticeBoardStand" or MADE[d.m] then
		local m = folder:FindFirstChild(d.n)
		for _, o in folder:GetChildren() do -- several of one name: the one on this spot
			if o.Name == d.n and o:IsA("Model") and (o.WorldPivot.Position - c.Position).Magnitude < 0.1 then
				m = o
			end
		end
		solidOnly(m)
		if MADE[d.m] then
			MADE[d.m](c)
		elseif CONT[d.m] then
			put("ContClosed", c, { skin = CONT[d.m], scale = d.s }, folder)
		else
			put(if d.m == "NoticeBoardStand" then "NoticeBoard" elseif d.m == "GunStack" then ({ "GunStack", "GunStackB", "GunStackC" })[rng:NextInteger(1, 3)] else d.m, c, { scale = d.s }, folder)
		end
	end
end
for _, h in D.heaps do
	for _, o in F.Ground:GetChildren() do
		if o.Name == h.n and o.Transparency == 0 then
			hide(o)
		end
	end
	for _, q in put("SaltHeapYard", at(h.at[1], 0, h.at[3], rng:NextInteger(0, 359)), { scale = h.r * 2 / 16.4 }, F.Ground):GetDescendants() do
		if q:IsA("SurfaceAppearance") then
			q.Color = Color3.fromRGB(216, 204, 184) -- dirty road salt, not snow
		end
	end
end

-- ----- what moves: the lamps, small things on the desk, doors with frames
for _, t in D.things do
	local m = F[t["in"]]:FindFirstChild(t.n)
	local b = t.parts[1].b
	local c = V((b[1] + b[2]) / 2, (b[3] + b[4]) / 2, (b[5] + b[6]) / 2)
	local lamp = string.match(t.n, "^Hang_(%a+%d?)")
	if lamp then
		local glass
		for _, p in m:GetChildren() do
			if p.Name == "Glass" then
				glass = p
			else
				hide(p)
			end
		end
		if glass then
			glass.Shape, glass.Size = Enum.PartType.Ball, V(0.55, 0.55, 0.55)
			local h = put("HangLamp", at(glass.Position.X, glass.Position.Y - 0.3, glass.Position.Z), nil, m)
			for _, q in h:GetDescendants() do
				if q:IsA("BasePart") and q.Material == Enum.Material.Neon then
					q.Transparency = 1
				end
			end
			rod(V(c.X, glass.Position.Y + 3.8, c.Z), V(c.X, if lamp == "ramp" then 13.9 elseif lamp == "stairs" then 17.5 else 27.6, c.Z), 0.09, DARK, "Metal")
		end
	elseif t.a.Kind == "door" and t.parts[1].look ~= "wire" and t.n ~= "NailLid" then
		local w, h, d = b[2] - b[1], b[4] - b[3], b[6] - b[5]
		local alongX = w > d
		local len, th = if alongX then w else d, if alongX then d else w
		local base = CF(c) * CFrame.Angles(0, if alongX then 0 else math.pi / 2, 0)
		for _, side in { -1, 1 } do
			local z = side * (th / 2 + 0.04)
			for _, q in { { len - 0.3, 0.35, 0, h / 2 - 0.4 }, { len - 0.3, 0.35, 0, -0.4 }, { len - 0.3, 0.8, 0, -h / 2 + 0.6 }, { 0.3, h - 0.3, len / 2 - 0.3, 0 }, { 0.3, h - 0.3, -len / 2 + 0.3, 0 } } do
				deco(V(q[1], q[2], 0.09), base * CF(q[3], q[4], z), if t.parts[1].look == "plaster" then { 140, 132, 112 } else { 66, 84, 80 }, "Metal", nil, m)
			end
			deco(V(0.7, 0.16, 0.22), base * CF(len / 2 - 0.9, -0.5, z + side * 0.1), { 176, 170, 150 }, "Metal", nil, m)
		end
	elseif t.n == "CamLane3" then
		hide(m)
		put("GuardCamera", at(27, 12.7, -28.7, 0), nil, m)
	elseif t.n == "DeskLamp" then
		hide(m.Lamp)
		put("DeskLamp", at(28.6, 20.92, -34.9, 180), nil, m)
		local glow = m:FindFirstChild("Glow") -- of the grey stand-in: it hung in the air beside the new lamp
		if glow then
			glow.Size, glow.CFrame = V(0.16, 0.1, 0.16), CF(28.56, 23.05, -34.37)
		end
	elseif t.n == "WallClock" then
		hide(m)
		put("WallClock", at(34.95, 24.6, -38.2, -90), nil, m)
	elseif t.n == "Envelope" then
		hide(m)
		put("It_Envelope", at(29, 21.05, -36.8, 12), nil, m)
	elseif t.n == "CrateList" then
		hide(m)
		put("It_Clipboard", at(27.35, 20.92, -37.2, -8), nil, m)
	elseif t.n == "DeskPhone" then
		hide(m)
		put("It_Phone", at(28.8, 20.92, -39.4, 20), nil, m)
		put("It_RadioSet", at(28.8, 20.92, -38.5, -90), nil, m)
		deco(V(0.4, 0.2, 1.56), CF(29.66, 21.02, -38.49), { 34, 38, 32 }, "Metal", nil, m) -- a foot under the cooling ribs: from his side of the desk they ended in torn teeth
	elseif t.n == "GreyCase" then
		hide(m)
		put("It_RifleCase", at(26.6, 18, -44, 0), nil, m)
	end
end
put("RollerGate", at(0, 4, -45.2, 0), nil).Name = "GateFrame"
for _, p in F.Props.GateFrame:GetDescendants() do
	if p:IsA("BasePart") and string.find(p.Name, "Curtain") then
		p:Destroy()
	end
end

-- ----- the hall: steel walls of the docks set, ribs, girts, trusses, columns, pipes, cables
local HOLES = { [45] = { { -31.5, -26.5 }, { -12.25, -7.75 } }, [-45] = { { -29.25, -24.75 }, { -7, 7 } } }
local function clear(z, a, b)
	for _, h in HOLES[z] do
		if a < h[2] and b > h[1] then
			return false
		end
	end
	return true
end
for _, y in { 4, 14 } do
	for x = -30, 30, 10 do
		for z, yaw in { [45] = 0, [-45] = 180 } do
			if y > 4 or clear(z, x - 5, x + 5) then
				put("SteelWall", at(x, y, z, yaw + 180), nil, F.Buildings)
			end
		end
	end
	for z = -40, 40, 10 do
		put("SteelWall", at(-35, y, z, -90), nil, F.Buildings)
		put("SteelWall", at(35, y, z, 90), nil, F.Buildings)
	end
end
for z = -40, 40, 5 do
	for _, x in { -34.8, 34.8 } do
		bx(x - 0.18, x + 0.18, 24, 30, z - 0.12, z + 0.12, STEEL, "CorrodedMetal")
	end
end
for x = -32.5, 32.5, 5 do
	bx(x - 0.12, x + 0.12, 24, 30 + (36 - math.abs(x)) * 0.14, -44.95, -44.6, STEEL, "CorrodedMetal")
	bx(x - 0.12, x + 0.12, 24, 30 + (36 - math.abs(x)) * 0.14, 44.6, 44.95, STEEL, "CorrodedMetal")
end
for z = -30, 30, 15 do
	for _, x in { -25, -5, 15 } do
		put("RoofTruss", at(x + 5, 28.2, z), nil, F.Buildings)
	end
	for _, x in { -11.67, 11.67 } do
		for _, dz in { -0.56, 0.56 } do
			bx(x - 0.62, x + 0.62, 4, 28, z + dz - 0.08, z + dz + 0.08, { 112, 96, 76 }, "CorrodedMetal")
		end
		bx(x - 0.8, x + 0.8, 4, 4.25, z - 0.8, z + 0.8, DARK, "Metal")
		bx(x - 0.64, x + 0.64, 4.25, 6.4, z - 0.66, z + 0.66, { 196, 158, 40 }, "Metal")
		for _, y in { 4.7, 5.6 } do
			bx(x - 0.66, x + 0.66, y, y + 0.4, z - 0.68, z + 0.68, DARK, "Metal")
		end
	end
end
for _, y in { { 23.2, 0.7, { 130, 56, 40 } }, { 22.3, 0.4, { 88, 110, 96 } } } do
	for _, x in { -34.3, 34.3 } do
		rod(V(x, y[1], -44.5), V(x, y[1], 44.5), y[2], y[3], "CorrodedMetal")
		for z = -36, 36, 18 do
			bx(x - 0.45, x + 0.45, y[1] - 0.5, y[1] + 0.5, z - 0.15, z + 0.15, DARK, "Metal")
		end
	end
end
for _, x in { -34.4, -23.3, 0, 23.3 } do
	for z = -40, 25, 16 do
		local y = if x < -30 then 17 else 27.4
		rod(V(x, y, z), V(x, y - 0.6, z + 8), 0.12, DARK, "Rubber")
		rod(V(x, y - 0.6, z + 8), V(x, y, z + 16), 0.12, DARK, "Rubber")
	end
end
for _, q in { { -34.3, -30 }, { -34.3, 12 }, { 34.3, -10 }, { 34.3, 36 } } do
	rod(V(q[1], 4, q[2]), V(q[1], 23, q[2]), 0.5, { 130, 56, 40 }, "CorrodedMetal")
	bx(q[1] - 0.3, q[1] + 0.3, 7, 9, q[2] + 0.8, q[2] + 2.2, { 92, 104, 100 }, "Metal")
end
for i = 1, 46 do -- rust running down the tin, wet at the foot
	local side, u = rng:NextInteger(1, 2) * 2 - 3, rng:NextNumber(-42, 42)
	bx(side * 34.46 - 0.02, side * 34.46 + 0.02, 4, 4 + rng:NextNumber(0.6, 4), u, u + rng:NextNumber(0.5, 3), RUST, "CorrodedMetal", { Transparency = 0.45 })
end

-- the office: its own plaster over the steel of the shed, a wooden foot and a few pictures of the trade
for _, q in { { 18, 27.5, { 176, 164, 136 }, "Concrete" }, { 18, 21.2, { 108, 86, 62 }, "WoodPlanks" } } do
	bx(34.3, 34.45 - (if q[2] < 25 then 0.2 else 0), q[1], q[2], -45, -31.3, q[3], q[4])
	bx(18.5, 34.3, q[1], q[2], -44.5 - (if q[2] < 25 then 0 else 0.08), -44.35 - (if q[2] < 25 then 0 else 0.08), q[3], q[4])
end

-- ----- stairs, decks: stringers and edges
for _, q in { { "IronSteel", 12.4, 18.1, -20, -31 }, { "FarSteel", -11.1, -6.3, -31, -20 } } do
	for _, x in { q[2], q[3] } do
		rod(V(x, 8, q[4]), V(x, 18, q[5]), 0.45, { 80, 70, 58 }, "CorrodedMetal")
	end
end
for _, d in D.blocks do
	if string.find(d.n, "^Deck") or string.find(d.n, "^Catwalk") then
		local b = d.b
		for _, x in { b[1], b[2] } do
			bx(x - 0.12, x + 0.12, b[3] - 0.35, b[4] - 0.05, b[5], b[6], { 150, 128, 52 }, "CorrodedMetal")
		end
		for _, z in { b[5], b[6] } do
			bx(b[1], b[2], b[3] - 0.35, b[4] - 0.05, z - 0.12, z + 0.12, { 150, 128, 52 }, "CorrodedMetal")
		end
	end
end

-- ----- salt: trampled ways, spills, grit
local function patch(x, y, z, a, b, color, mat, tr, yaw)
	return deco(V(a, 0.04, b), at(x, y + 0.02 + rng:NextNumber(0, 0.02), z, yaw or rng:NextInteger(0, 179)), color, mat, { Transparency = tr })
end
for i = 1, 70 do
	patch(rng:NextNumber(-22, 30), 0, rng:NextNumber(48, 105), rng:NextNumber(1, 5), rng:NextNumber(1, 4), { 150, 142, 130 }, "Sand", rng:NextNumber(0.45, 0.75))
end
for _, x in { -1.6, 2.6 } do -- tyre marks of the loader and the van
	for i = 0, 17 do
		patch(x + math.sin(i / 3) * 1.4 + 22, 0, 50 + i * 3, 0.9, 3.2, { 92, 88, 82 }, "Sand", 0.35, math.cos(i / 3) * 26)
		patch(x - 3, 0, 108 + i * 1.3, 0.8, 1.4, { 30, 30, 32 }, "SmoothPlastic", 0.5, 0)
	end
end
for _, q in { { -30, 4, 27, 1.2 }, { -20, 4, 24, 0.9 }, { -3, 4, 19, 0.8 }, { 27, 4, 33, 1 }, { -26, 4, 31, 1.6 }, { 16, 0, 90, 1.4 }, { -18, 0, 55, 1.2 }, { 4, 0, 57, 0.8 }, { -22, 4, -28, 0.8 } } do
	put("SaltSpill", at(q[1], q[2], q[3], rng:NextInteger(0, 359)), { scale = q[4] })
end
for i = 1, 90 do
	local s = rng:NextNumber(0.12, 0.4)
	patch(rng:NextNumber(-33, 33), 4, rng:NextNumber(-22, 44), s, s, { 224, 226, 224 }, "Salt", 0)
end
for _, z in { -14, 6, 24 } do -- lane paint, worn
	for _, x in { -30.8, -16.4, -7, 7, 16.4, 30.8 } do
		bx(x - 0.2, x + 0.2, 4.01, 4.03, z - 7, z + 7, { 178, 144, 40 }, "Concrete", { Transparency = 0.45 })
	end
end

-- ----- water, puddles, paper, small life
for i = 1, 26 do
	local x, z = rng:NextNumber(-60, 140), rng:NextNumber(-74, -48)
	if i > 16 then
		x, z = rng:NextNumber(-30, 30), rng:NextNumber(108, 129)
	end
	local y = if i > 16 then 0 else 4
	disc(V(x, y + 0.015 + i * 0.001, z), rng:NextNumber(2, 7), 0.03, { 22, 28, 34 }, "SmoothPlastic", { Reflectance = 0.28, Transparency = 0.3 })
end
for i = 1, 60 do -- ripples on the black water
	deco(V(rng:NextNumber(5, 22), 0.05, 0.25), at(rng:NextNumber(-90, 150), -4.96, rng:NextNumber(-200, -80), rng:NextInteger(-8, 8)), { 46, 62, 78 }, "Glass", { Transparency = 0.4 })
end
for i = 1, 34 do
	local x, y, z = rng:NextNumber(-30, 30), 4, rng:NextNumber(-44, 42)
	if i > 26 then
		x, y, z = rng:NextNumber(20, 33), 18, rng:NextNumber(-43, -33)
	end
	patch(x, y, z, 0.7, 0.95, { 206, 198, 176 }, "SmoothPlastic", 0, rng:NextInteger(0, 359))
end
put("CoatRow", at(34.6, 8.5, -31.5, 90))
put("Hd_ToolWall", at(17.2, 21.5, 38.6, 180))
for _, q in { { 16.6, 4.12, -37.2, "It_Torch" }, { 28.9, 5.7, -40, "It_Mug" }, { 27, 20.92, -35.4, "It_Mug" }, { 28.3, 5.6, -39, "It_Keys" }, { -4.9, 7.3, 16.5, "It_Clipboard" }, { 28.6, 7.3, 17.5, "It_Flask" } } do
	put(q[4], at(q[1], q[2], q[3], rng:NextInteger(0, 359)))
end

do -- crate 9: the painted lid is the one that opens. It stayed shut under the grey stand-in, nobody ever saw the ten rifles
	local box, lid
	for _, d in M.map:GetDescendants() do
		if d.Name == "NailCrate" and d:FindFirstChild("Lid") then
			box = d
		elseif d.Name == "NailLid" and d:IsA("Model") then
			lid = d
		end
	end
	if box and lid then
		for _, p in lid:GetChildren() do
			if p:IsA("BasePart") then
				p.Transparency = 1
			end
		end
		for _, p in box.Lid:GetChildren() do
			if p:IsA("BasePart") then
				p.Name, p.Parent = "Painted", lid
			end
		end
		box.Lid:Destroy()
	else
		warn("52_map_m2: no crate 9")
	end
end

-- ----- quay: ropes, tyres, ladders, chains, floodlights, small red and green lights
for _, x in { -30, -6, 22, 38, 108, 138 } do
	put("TyreFender", at(x, 1.6, -76.02, 180))
end
for _, x in { -44, -14, 17, 45, 122 } do
	put("MooringRope", at(x, 0.6, -75.6, 180))
end
for _, x in { 8, 60 } do
	put("PierLadder", at(x, -4, -76.2, 180))
end
for x = -62, 58, 6 do
	bx(x, x + 3, 4.7, 4.72, -76, -75.2, { 190, 156, 40 }, "Concrete")
end
for x = -64, 56, 12 do
	rod(V(x, 4.02, -63), V(x + 12, 4.02, -63), 0.1, { 60, 56, 52 }, "Metal")
end
for _, x in { -9, 34 } do
	put("Floodlight", at(x, 21.6, -46.5, 180))
	rod(V(x, 4, -46.2), V(x, 21, -46.2), 0.2, DARK)
end
for _, q in { { -40, { 255, 60, 40 } }, { 10, { 60, 230, 120 } }, { 54, { 255, 60, 40 } }, { 96, { 60, 230, 120 } } } do
	rod(V(q[1], 4, -75), V(q[1], 7, -75), 0.25, DARK)
	local p = deco(V(0.55, 0.55, 0.55), CF(q[1], 7.2, -75), q[2], "Neon", { Shape = Enum.PartType.Ball })
	K.new("PointLight", p, { Color = p.Color, Range = 9, Brightness = 1.4, Shadows = false })
end
-- road lamp and loader lamp have a body
rod(V(-26, 0, 112.6), V(-26, 21.3, 112.6), 0.6, STEEL, "CorrodedMetal")
rod(V(-26, 21.2, 112.6), V(-26, 21.2, 111), 0.3, STEEL)
bx(-26.7, -25.3, 20.95, 21.4, 110.2, 111.6, DARK, "Metal")
deco(V(0.5, 0.9, 1.1), CF(23.9, 8.8, 76.6), DARK, "Metal")

-- ----- yard walls and the shed outside: coping, pillars, gutters, downpipes, signs
for _, x in { -41, 41 } do
	bx(x - 0.7, x + 0.7, 14, 14.6, 45, 107, { 120, 118, 112 }, "Concrete")
	for z = 52, 100, 12 do
		bx(x - 0.6, x + 0.6, 0, 14, z - 0.9, z + 0.9, { 128, 100, 88 }, "Brick")
	end
	rod(V(x, 15.4, 45), V(x, 15.4, 107), 0.12, DARK)
	for z = 48, 106, 2 do
		rod(V(x - 0.4, 15, z), V(x + 0.4, 15.8, z + 0.6), 0.07, STEEL)
	end
end
for x = -34, 34, 4 do
	bx(x - 0.15, x + 0.15, if x == -10 then 12.2 else 4, 29.6, 46, 46.25, { 82, 92, 94 }, "CorrodedMetal") -- not over the door of the ramp
	bx(x - 0.15, x + 0.15, 14.5, 29.6, -46.25, -46, { 82, 92, 94 }, "CorrodedMetal")
end
for _, z in { 46.4, -46.4 } do
	rod(V(-36, 29.8, z), V(36, 29.8, z), 0.8, RUST, "CorrodedMetal")
	for _, x in { -35.4, 18, 35.4 } do
		rod(V(x, 4, z), V(x, 29.8, z), 0.55, STEEL, "CorrodedMetal")
	end
end
local function sign(text, size, cf, back, ink)
	local p = deco(size, cf, back, "Metal")
	local g = K.new("SurfaceGui", p, { Face = Enum.NormalId.Front, SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud, PixelsPerStud = 40, LightInfluence = 1 })
	K.new("TextLabel", g, { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Text = text, TextScaled = true, Font = Enum.Font.Oswald, TextColor3 = Color3.fromRGB(table.unpack(ink)) })
end
sign("SALT STORE  3", V(16, 2.6, 0.2), at(8, 20, 46.4, 180), { 190, 184, 166 }, { 40, 44, 52 })
sign("BERTH 7  NO MOORING", V(13, 2, 0.2), at(16, 17, -46.4, 0), { 168, 138, 40 }, { 24, 24, 24 })
sign("DANGER  400 V", V(3, 1.2, 0.1), at(-24.5, 6.2, 46.55, 180), { 190, 160, 40 }, { 30, 20, 20 })
sign("KEEP LANE CLEAR", V(8, 1.3, 0.1), at(0, 15.5, -44.3, 180), { 70, 90, 76 }, { 220, 216, 200 })
-- the sheds around: rows of panes, a few still lit
for _, x in { 41.9, -45.9 } do
	for z = 0, 100, 9 do
		for _, y in { 17, 22 } do
			local lit = y == 17 and rng:NextNumber() < 0.14
			bx(x - 0.06, x + 0.06, y, y + 2.2, z, z + 3.4, if lit then { 214, 168, 100 } else { 30, 40, 52 }, if lit then "Neon" else "Glass")
		end
		bx(x - 0.3, x + 0.3, 0, 24, z + 6, z + 6.5, { 40, 44, 50 }, "CorrodedMetal")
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
