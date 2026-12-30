-- Map_M1: the alley in the rain (Mission 1), ready to play. Every place and number: arena/ch1/maps/Map_M1/data.py (python3 make.py writes layout.json out of it). What is where: maps/Map_M1/README.md
-- x+ is on your LEFT when you walk into the alley (+z). Road -0.6, sidewalks and alley 0, upper way 4
local V, CF, A = Vector3.new, CFrame.new, CFrame.Angles
local rad = math.rad
local RS = game:GetService("ReplicatedStorage")
local L = K.data("layout.json")
local M = K.map("Map_M1")
local F = M.F
for _, n in { "Moving", "Marks", "Areas", "Uses", "Paths", "Cams" } do
	F[n] = K.new("Folder", M.map, { Name = n })
end

local LOOK = {
	AsphaltWet = { "Asphalt", "M1_AsphaltWet" }, SlabWet = { "Concrete", "M1_SlabWet" }, ConcreteWet = { "Concrete", "M1_ConcreteWet" }, ConcreteDry = { "Concrete", "M1_ConcreteDry" }, Concrete = { "Concrete", "M1_ConcreteWet" },
	BrickSoot = { "Brick", "M1_BrickSoot" }, BrickGrey = { "Brick", "M1_BrickGrey" }, Plaster = { "Concrete", "M1_Plaster" }, Trim = { "Concrete", "M1_ConcreteWet", { 200, 204, 208 } },
}
local NO = { CanCollide = false, CanQuery = false }
local HIDDEN = { CanCollide = false, CanQuery = false, Transparency = 1 }
local function v3(t)
	return V(t[1], t[2], t[3])
end
local function attr(o, t)
	for k, v in t or {} do
		o:SetAttribute(k, if type(v) == "table" then v3(v) else v)
	end
	return o
end
local function group(p, name) -- fences: players and men stop there, bullets and eyes go through (rays of the group Sight, and CanQuery is off)
	p.CollisionGroup, p.CanQuery = name, false
	p:SetAttribute("Surface", nil)
end
local function body(name, b, material, folder, yaw) -- an invisible box: x0, x1, y0, y1, z0, z1
	local p = M:part(V(b[2] - b[1], b[4] - b[3], b[6] - b[5]), CF((b[1] + b[2]) / 2, (b[3] + b[4]) / 2, (b[5] + b[6]) / 2) * A(0, rad(yaw or 0), 0), { 84, 80, 76 }, material, folder, { Transparency = 1 })
	p.Name = name
	return p
end

-- ===== ground, steps
for _, g in L.ground do
	M:box(g[3], g[4], g[5], g[6], g[7], g[8], LOOK[g[2]], "Ground", g[1])
end
for _, s in L.stairs do
	M:stairs(s[2], s[3], s[4], s[5], s[6], s[7], s[8], LOOK.ConcreteWet)
end

-- ===== houses: invisible bodies, the fronts stand on their faces
for _, h in L.houses do
	attr(M:house(h[2], h[3], h[4], h[5], h[6], h[7], LOOK[h[8]][1], h[1]), { Slam = "wall" })
end
for _, w in L.walls do
	attr(M:box(w[3], w[4], w[5], w[6], w[7], w[8], LOOK[w[2]], "Buildings", w[1]), { Slam = "wall" })
end
for _, b in L.far do -- far dark blocks, you never get there
	M:part(v3(b[2]), v3(b[1]), { 40, 44, 50 }, "Concrete", "Buildings", NO)
end

-- ===== the edge, fences, bodies of small things
for _, e in L.edge do
	local w = M:wall(e[2], e[3], e[4], e[5], e[6], e[7])
	w:SetAttribute("Edge", e[1])
	K.new("PathfindingModifier", w, { PassThrough = true }) -- Tito's men come in through the car gate
end
for _, f in L.fences do
	local p = body(f[1], { table.unpack(f, 2, 7) }, "Metal", "Bounds")
	group(p, "SeeThrough")
	p:SetAttribute("Slam", "fence")
end
for _, b in L.blocks do
	local p = body(b[1], { table.unpack(b, 2, 7) }, b[9], "Bounds", b[8])
	p.CanQuery = false
	p:SetAttribute("Slam", b[10])
end

-- ===== lamps, then the finished fronts and things (a lamp body hangs itself into its lamp)
for _, l in L.lamps do
	local h = M:lamp(l.id, v3(l.pos), l.color, l.brightness, l.range, l.angle, if l.aim then v3(l.aim) else nil, l.zone, l.flicker, l.shadow)
	attr(h:FindFirstChildWhichIsA("Light", true), { Kind = l.kind, Flag = l.flag, Lit = l.lit })
end
local fronts = {}
for _, n in L.fronts do
	fronts[n] = M:put("House_" .. n, CF(), { folder = "Houses" })
end
for _, b in L.back do -- the same fronts where the town goes on: nobody gets there, nothing to bump into
	local m = M:put("House_" .. b[1], CF(b[4], 0, b[5]) * A(0, rad(b[6]), 0) * CF(-b[2], 0, -b[3]), { folder = "Houses", name = "Back_" .. b[1] })
	for _, p in m:GetChildren() do
		p.CastShadow = false
	end
end
for _, p in fronts.N_main:GetChildren() do -- the wall behind the fire: grey under the soot, else the fire paints it orange
	local a = string.find(p.Name, "Brick") and p:FindFirstChildOfClass("SurfaceAppearance")
	if a then
		a.Color = Color3.fromRGB(138, 158, 178)
	end
end
for n, b in L.dark do -- the dark room behind the windows of these fronts would stand inside the lock-up and the shop: cut to size
	local d = fronts[n].Dark
	d.Size, d.CFrame = V(b[2] - b[1], b[4] - b[3], b[6] - b[5]), CF((b[1] + b[2]) / 2, (b[3] + b[4]) / 2, (b[5] + b[6]) / 2)
end
for _, n in L.baked do
	for _, p in M:put(n, CF()):GetChildren() do
		if p.Name == "Solid" and string.find(n, "^Small_") then -- pallets sound of wood, tyres of rubber
			p.Material = if p.Size.X > 3.9 and p.Size.Y < 0.55 then Enum.Material.WoodPlanks elseif p.Size.Y < 0.65 then Enum.Material.Rubber else p.Material
		end
	end
end
for n, o in L.own do -- sheets and painted letters made for the fronts of today
	if not K.has(o.model) then
		K.say("!! " .. o.model .. " is not in the table of assets (tools/assets.py add)")
		continue
	end
	local m = K.model(o.model)
	for _, p in m:GetChildren() do
		K.off(p)
		p.CastShadow, p.Material = false, Enum.Material.Concrete
		K.skin(p, o.set, { alpha = o.alpha ~= false })
	end
	m.Name, m.WorldPivot, m.Parent = n, CF(), F.Things
end
local WIRE = { RopeGate = true, YardFenceN = true, YardFenceS = true } -- their bodies stand in the list of fences
local function id(m, name) -- its name in the events shotAt:, broke:
	if m:GetAttribute("Kind") and name ~= "" then
		m:SetAttribute("Id", name)
	end
end
for _, t in L.things do
	local at = if type(t[4]) == "table" then CF(t[3][1], t[3][2], t[3][3], table.unpack(t[4])) else CF(v3(t[3])) * A(0, rad(t[4]), 0)
	local m = M:put(t[1], at, { id = if t[2] ~= "" then t[2] else nil, scale = t[5] })
	id(m, t[2])
	for _, p in m:GetChildren() do
		if p.Name == "Solid" and WIRE[t[1]] then
			p:Destroy()
		elseif p.Name == "Solid" and L.solids[t[1]] then -- what a bullet and a shoulder find there
			p.Material = Enum.Material[L.solids[t[1]]]
		end
	end
end

-- ===== things of the other sets (models/*, film/sets), dressed by build/propkit.lua. The simulated world of tests/world.py has no K.prop: there only their bodies are missing
if K.prop then
	for _, p in L.props do
		local o = p[4]
		if next(o) == nil then
			o = {}
		end
		o.yaw = p[3]
		M:prop(p[1], p[2], o)
	end
end

-- ===== small things made of parts
for _, b in L.joists do
	M:box(b[1], b[2], b[3], b[4], b[5], b[6], { "WoodPlanks", nil, { 92, 78, 62 } }, "Props", "Joist", NO)
end
do -- Marco's floor jack
	local at = CF(v3(L.jack[1])) * A(0, rad(L.jack[2]), 0)
	local RED, STEEL, DARK = { 142, 34, 28 }, { 128, 130, 132 }, { 34, 35, 37 }
	local m = K.new("Model", F.Props, { Name = "Jack" })
	local function b(x, y, z, sx, sy, sz, c, turn)
		return M:part(V(sx, sy, sz), at * CF(x, y, z) * (turn or CF()), c, "Metal", m, NO)
	end
	local function wheel(x, y, z, d, w, c, turn)
		b(x, y, z, w, d, d, c or DARK, turn).Shape = Enum.PartType.Cylinder
	end
	b(-0.42, 0.46, 0, 0.09, 0.4, 2.6, RED) b(0.42, 0.46, 0, 0.09, 0.4, 2.6, RED) b(0, 0.5, 0.8, 0.76, 0.42, 0.9, RED)
	b(0, 0.68, -0.4, 0.34, 0.2, 1.75, STEEL, A(rad(9), 0, 0))
	wheel(-0.56, 0.28, -1.1, 0.56, 0.18) wheel(0.56, 0.28, -1.1, 0.56, 0.18) wheel(-0.5, 0.2, 1.15, 0.4, 0.14) wheel(0.5, 0.2, 1.15, 0.4, 0.14)
	wheel(0, 0.92, -1.18, 0.56, 0.14, STEEL, A(0, 0, rad(90)))
	M:bar(at * V(0, 0.62, 1.15), at * V(0, 2.95, 2.1), 0.13, STEEL, "Metal", m) M:bar(at * V(0, 2.5, 1.92), at * V(0, 3.05, 2.14), 0.19, DARK, "Rubber", m)
end
for _, r in L.rails do -- iron rail on the steps
	M:bar(v3(r[1]), v3(r[2]), 0.2, { 34, 36, 38 }, "Metal")
end
for _, l in L.laundry do -- cloth on the lines of the gangway: the line sags, every piece hangs on it
	local a, b = v3(l[1]), v3(l[2])
	local function on(t)
		return a:Lerp(b, t) - V(0, 2.4 * t * (1 - t), 0)
	end
	for i = 1, 4 do
		M:bar(on((i - 1) / 4), on(i / 4), 0.07, { 30, 30, 32 }, "Fabric")
	end
	for i = 1, 3 do
		local q = on(i / 4) - V(0, 1.31, 0)
		M:part(V(2, 2.6, 0.06), CFrame.lookAt(q, q + (b - a):Cross(Vector3.yAxis)), { 96 - i * 12, 98 - i * 10, 104 - i * 8 }, "Fabric", "Props", NO)
	end
end
local function item(name, scale) -- a finished small model of models/square: layout.looks says what every mesh wears
	local m = K.model(name, "Precise")
	for _, p in m:GetChildren() do
		local s = L.looks[name][p.Name]
		if s.set then
			K.skin(p, s.set, { alpha = s.alpha })
		else
			p.Color, p.Material, p.Transparency = Color3.fromRGB(s.col[1], s.col[2], s.col[3]), Enum.Material[s.mat], s.tr or 0
		end
	end
	if scale and scale ~= 1 then
		m:ScaleTo(scale)
	end
	return m
end
local function into(m, folder, name, at) -- a model gets its pivot and its place
	m.Name = name
	m:PivotTo(at)
	m.Parent = folder
	return m
end

-- ===== what moves, breaks or is taken
local MADE = {}
function MADE.shutter(m, at) -- 20 slats, lowest first, and the hasp of the new lock on the lowest one
	for i = 1, 20 do
		local s = K.finished("House_Slat"):FindFirstChildWhichIsA("MeshPart"):Clone()
		s.Name, s.CastShadow = "Slat" .. i, true
		s.CFrame += V(0, 0.215 + (i - 1) * 0.43, 0)
		s.Parent = m
		M.meshes += 1
	end
	M:part(V(0.62, 0.3, 0.07), at * CF(0, 0.42, 0.13), { 118, 120, 122 }, "Metal", m, { Name = "Hasp", CanCollide = false, CanQuery = false })
	M:part(V(0.12, 0.34, 0.12), at * CF(0, 0.5, 0.2), { 150, 152, 154 }, "Metal", m, { Name = "Staple", CanCollide = false, CanQuery = false })
end
function MADE.rollgate(m, at) -- the car gate: 16 long, on three wheels, five panels of the same wire as the rope gate
	local STEEL = { 70, 74, 78 }
	local function bar(a, b, thick)
		M:bar(at * a, at * b, thick, STEEL, "Metal", m).Name = "Bar"
	end
	for _, y in { 0.42, 8.18 } do
		bar(V(0, y, -8.05), V(0, y, 8.05), 0.24)
	end
	for i = 0, 5 do
		bar(V(0, 0.42, -8.05 + i * 3.22), V(0, 8.18, -8.05 + i * 3.22), 0.2)
	end
	bar(V(0.05, 0.5, -8), V(0.05, 8.1, -4.83), 0.12) bar(V(0.05, 0.5, 8), V(0.05, 8.1, 4.83), 0.12)
	local wire = K.finished("RopeGateWingL").Wire
	for i = 0, 4 do
		local w = wire:Clone()
		w.CFrame = at * CF(0, 4.3, -6.44 + i * 3.22) * A(0, rad(90), 0)
		w.Parent = m
		M.meshes += 1
	end
	for _, z in { -7, 0, 7 } do
		local w = M:part(V(0.16, 0.5, 0.5), at * CF(0.1, 0.25, z), { 40, 42, 44 }, "Metal", m, { Name = "Wheel", CanCollide = false, CanQuery = false })
		w.Shape = Enum.PartType.Cylinder
	end
	group(M:part(V(0.3, 8.2, 16.2), at * CF(0, 4.1, 0), STEEL, "Metal", m, { Name = "Solid", Transparency = 1 }), "SeeThrough")
end
function MADE.lock(m, at) -- the only new thing on this front
	local p = item("It_Padlock", 1.7)
	p:PivotTo(at)
	for _, x in p:GetChildren() do
		x.Parent = m
	end
end
function MADE.knife(m, at) -- the blade 0.3 deep in the lid, leaning a little
	local k = K.mesh("Knife/Knife", { Name = "Knife" }, "Precise")
	K.skin(k, "Knife")
	k.Size *= 1.5
	k.CFrame = at * A(rad(7), rad(35), rad(-9)) * A(0, 0, math.pi)
	k.Parent = m
end
function MADE.ammo(m, at) -- an open carton with 24 rounds standing in it, 6 x 4
	M:part(V(0.86, 0.3, 0.6), at * CF(0, 0.15, 0), { 96, 74, 52 }, "Cardboard", m, { Name = "Carton", CanCollide = false })
	M:part(V(0.86, 0.02, 0.56), at * CF(0, 0.5, -0.36) * A(rad(-64), 0, 0), { 112, 88, 62 }, "Cardboard", m, { Name = "Flap", CanCollide = false })
	for x = 0, 5 do
		for z = 0, 3 do
			local r = M:part(V(0.2, 0.085, 0.085), at * CF(-0.33 + x * 0.132, 0.33, -0.2 + z * 0.133) * A(0, 0, rad(90)), { 164, 124, 62 }, "Metal", m, { Name = "Round", CanCollide = false, CanQuery = false })
			r.Shape = Enum.PartType.Cylinder
		end
	end
end
for _, e in L.moving do
	local at = CF(v3(e.at)) * A(0, rad(e.yaw or 0), 0)
	local m
	if e.made then
		m = K.new("Model", nil, { Name = e.name })
		MADE[e.made](m, at)
		m.WorldPivot = at
		m.Parent = F.Moving
	elseif e.front then -- a wing out of a house front, its pivot goes into the hinge
		m = K.new("Model", F.Moving, { Name = e.name })
		for _, n in e.mesh do
			fronts[e.front][n].Parent = m
		end
		m.WorldPivot = at
		m:PivotTo(at * A(0, rad(e.turn or 0), 0))
		local cf, size = m:GetBoundingBox()
		local p = M:part(V(math.max(size.X, 0.25), size.Y, math.max(size.Z, 0.25)), cf, { 84, 80, 76 }, "Metal", m, { Name = "Solid", Transparency = 1 })
		attr(p, { Surface = true, Slam = "wall" })
	else
		m = K.finished(e.model)
		for _, p in m:GetChildren() do
			if e.mesh and not table.find(e.mesh, p.Name) and p.Name ~= "Solid" or p.Name == "Solid" and e.solid == false then
				p:Destroy()
			elseif p.Name == "Solid" and e.solid then
				group(p, e.solid)
			end
		end
		into(m, F.Moving, e.name, at)
		for _, p in m:GetChildren() do
			M.meshes += if p:IsA("MeshPart") then 1 else 0
		end
	end
	for k in m:GetAttributes() do -- words of the finished model (Kind gate, Slam ..): here the list says what it is
		m:SetAttribute(k, nil)
	end
	attr(m, e.attr)
end
F.Moving.StreetCamera.Head.PivotOffset = CF(0, 0, -0.255) -- the joint at its foot
for _, n in { "HeadL", "HeadR" } do -- the headlights of Tito's car can be shot out
	attr(F.Moving.TitosCar[n], { Kind = "lamp", Id = if n == "HeadL" then "HL" else "HR" })
end
do -- the grey radio stands on two of the bottle crates
	local c = K.finished("RadioRed").Crates:Clone()
	c.CFrame = CF(35, 1.72, 154) * A(0, rad(180), 0) * c.CFrame
	c.Parent = F.Things
	local p = body("RadioCrates", { 34.1, 35.9, 0, 1.72, 153.24, 154.76 }, "Plastic", "Bounds")
	p.CanQuery = false
end
for _, g in L.gates do
	local p = body(g.name, g.box, g.material or "SmoothPlastic", "Moving", g.yaw)
	attr(p, g.attr)
	if g.group then
		p.CollisionGroup, p.CanQuery = g.group, false
	end
end

-- ===== what he can read
local PAPER = {}
function PAPER.card(m, at) -- in a clear sleeve, leaning on the candles
	at *= A(rad(-22), 0, 0)
	M:part(V(0.62, 0.014, 0.86), at, { 226, 220, 204 }, "SmoothPlastic", m, NO)
	M:part(V(0.72, 0.03, 0.98), at, { 200, 212, 216 }, "Glass", m, { CanCollide = false, CanQuery = false, Transparency = 0.62 })
	M:part(V(0.24, 0.036, 0.12), at * CF(0.1, 0, -0.45) * A(0, rad(12), 0), { 188, 178, 150 }, "SmoothPlastic", m, NO) -- a strip of tape
end
function PAPER.book(m, at)
	local b = item("It_Notebook", 1.35)
	b.Cover.CFrame = CF(-0.256 * 1.35, 0.08 * 1.35, 0) * A(0, 0, rad(170)) * CF(0.256 * 1.35, -0.08 * 1.35, 0) * b.Cover.CFrame -- open: the first page is written full
	b:PivotTo(at)
	b.Parent = m
end
function PAPER.clipwall(m, at) -- hangs on the wall behind the truck
	local b = item("It_Clipboard", 1.25)
	b:PivotTo(at * A(rad(90), 0, rad(-3)))
	b.Parent = m
end
function PAPER.photo(m, at) -- half burnt, on the shelves in the skip
	local b = item("It_Photo6", 1.2)
	b:PivotTo(at * A(rad(-80), 0, 0))
	b.Parent = m
end
function PAPER.clip(m, at) -- a burnt steel cabinet beside the pickup. The paper is left because it lay in its top drawer
	local STEEL = { 64, 58, 54 }
	local function box(x0, x1, y0, y1, z0, z1, c)
		return M:part(V(x1 - x0, y1 - y0, z1 - z0), CF(16.85 + (x0 + x1) / 2, (y0 + y1) / 2, -73.35 + (z0 + z1) / 2), c or STEEL, "Metal", m, NO)
	end
	box(-0.85, -0.79, 0.15, 3.95, -0.7, 0.7) box(0.79, 0.85, 0.15, 3.95, -0.7, 0.7) box(-0.85, 0.85, 3.89, 3.95, -0.7, 0.7) box(-0.85, 0.85, 0.15, 3.95, -0.7, -0.64) box(-0.79, 0.79, 0.15, 0.3, -0.7, 0.62)
	for i, y in { 0.34, 1.26, 2.18 } do -- three shut drawers, the top one is pulled out
		box(-0.77, 0.77, y, y + 0.88, -0.6, 0.7, { 76 - i * 5, 68 - i * 5, 62 - i * 5 })
		box(-0.3, 0.3, y + 0.55, y + 0.62, 0.7, 0.82, { 92, 88, 84 })
	end
	box(-0.75, 0.75, 3.14, 3.2, 0.72, 2, { 52, 46, 42 }) box(-0.77, -0.71, 3.14, 3.82, 0.5, 2) box(0.71, 0.77, 3.14, 3.82, 0.5, 2) box(-0.77, 0.77, 3.1, 3.86, 1.96, 2.04) box(-0.3, 0.3, 3.5, 3.57, 2.04, 2.16, { 92, 88, 84 })
	for _, x in { -0.7, 0.7 } do
		box(x - 0.09, x + 0.09, 0, 0.15, -0.6, -0.42, { 24, 24, 25 }) box(x - 0.09, x + 0.09, 0, 0.15, 0.42, 0.6, { 24, 24, 25 })
	end
	local b = item("It_Clipboard", 1.02)
	b:PivotTo(CF(16.86, 3.62, -72.02) * A(rad(31), rad(7), 0)) -- leans in the drawer, the clip up
	b.Parent = m
end
for _, p in L.papers do
	local m = K.new("Model", F.Props, { Name = "Paper_" .. p[1] })
	PAPER[p[2]](m, CF(v3(p[3])) * A(0, rad(p[4]), 0))
end

-- ===== Marco's shop inside. The look comes from RS.Sets.ShopBurnt (job STAGE, 40_film_sets.lua): front, awning, sign, slats, boards, candles and lamp are here already
local set = RS:FindFirstChild("Sets") and RS.Sets:FindFirstChild("ShopBurnt")
for _, s in L.shop do
	local p = M:box(s[2], s[3], s[4], s[5], s[6], s[7], LOOK[s[8]], "Buildings", s[1])
	p.Transparency = if set then 1 else 0
end
if set then
	local home = CF(18.05, 0, -60)
	local m = K.new("Model", F.Things, { Name = "ShopInside" })
	local OURS = { Front = true, Awning = true, Sign = true, Slats = true, Boards = true, Candles = true, Lamp = true, Lock = true, Cart = true }
	for _, x in set:Clone():GetChildren() do
		if not OURS[x.Name] and (x:IsA("Model") or x:IsA("BasePart") or x:IsA("Folder")) then
			x.Parent = m
		end
	end
	for _, p in m:GetDescendants() do
		if p:IsA("BasePart") then
			p.CFrame = home * p.CFrame
			p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch = true, false, false, false
		end
	end
	for _, b in L.shopbodies do
		attr(body(b[1], { table.unpack(b, 2, 7) }, b[8], "Bounds", b[10]), { Surface = true, Slam = b[9] })
	end
end
do -- the shop before he has lit the lamp: a little night comes in, and the cord of the lamp can be found (owner: "veryyy dark, maybe make it slightly show")
	for _, l in { { V(20, 6.2, -68), Color3.fromRGB(150, 172, 214), 1.5, 24 }, { V(20, 5, -79), Color3.fromRGB(150, 172, 214), 1, 20 }, { V(14.65, 5.6, -65.8), Color3.fromRGB(255, 196, 120), 0.45, 8 } } do
		local p = M:part(V(0.2, 0.2, 0.2), l[1], { 0, 0, 0 }, "SmoothPlastic", "Things", HIDDEN)
		p.Name = "NightIn"
		K.new("PointLight", p, { Color = l[2], Brightness = l[3], Range = l[4], Shadows = false })
	end
end

-- ===== places: invisible parts, the name counts (src/shared/Places.lua)
for _, m in L.marks do
	local at = V(m[2], m[3] + 0.2, m[4])
	local to = V(m[5], at.Y, m[6])
	M:part(V(1, 0.4, 1), CFrame.lookAt(at, to), { 255, 200, 60 }, "Neon", "Marks", HIDDEN).Name = m[1]
end
for _, a in L.areas do
	local p = body(a[1], { a[2], a[3], a[6], a[7], a[4], a[5] }, "ForceField", "Areas")
	p.CanCollide, p.CanQuery = false, false
end
for _, u in L.uses do
	local p = M:part(V(0.4, 0.4, 0.4), v3(u.at), { 230, 90, 60 }, "Neon", "Uses", HIDDEN)
	p.Name = u.id
	attr(p, u.words)
end
for _, w in L.paths do
	local f = attr(K.new("Folder", F.Paths, { Name = w.name }), w.attr)
	for i, p in w.points do
		M:part(V(1, 0.4, 1), v3(p) + V(0, 0.2, 0), { 60, 120, 230 }, "Neon", f, HIDDEN).Name = tostring(i)
	end
end
for _, c in L.cams do -- the 14 eyes of the art job: CFrame = camera
	M:part(V(0.4, 0.4, 0.8), CFrame.lookAt(v3(c[2]), v3(c[3])), { 180, 80, 220 }, "Neon", "Cams", HIDDEN).Name = c[1]
end

for _, p in M.map and M.map:GetDescendants() or F.Buildings.Parent:GetDescendants() do -- the TV in the window of the radio shop: an old tube that runs, not a white square (it was the brightest thing of the night)
	if p.Name == "Screen" and p:IsA("BasePart") and p.Parent.Name == "ShopFront" then
		p.Color = Color3.fromRGB(38, 52, 74)
	end
end
for _, p in F.Buildings:GetChildren() do -- big walls you see throw a shadow
	if p.Transparency == 0 and p.Size.Magnitude > 14 then
		p.CastShadow = true
	end
end
M:start(V(13.5, 0.1, -52), V(-3.5, 0.1, 8))
M:sky("M1_SkySide", "M1_SkyUp", "M1_SkyDown")
local air = {}
for k, v in L.air do
	air[k] = if type(v) == "table" then Color3.fromRGB(v[1], v[2], v[3]) else v
end
M:look(air)
K.say(#L.marks .. " marks, " .. #L.areas .. " areas, " .. #L.uses .. " uses, " .. #L.moving + #L.gates .. " moving things" .. (if set then "" else ", the inside of the shop is still empty (no RS.Sets.ShopBurnt)"))
M:done()
