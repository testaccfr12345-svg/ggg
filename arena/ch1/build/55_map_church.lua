-- Map_Church: the small church at the end of Mission 4. All numbers come from maps/Map_Church/layout.json (written by make.py there), this file only knows what a thing looks like.
-- You arrive in the forecourt (z 28, y -2.4), porch y -0.6, church floor y 0. The way in is the small side door (x 16): it leads into the side aisle with the lamp that wants a coin. -z = altar.
-- A finished model of the kit (ChurchPew, ChurchColumn, ChurchArch, ChurchWindowA..C, ChurchDoor ..) takes the place of the simple one as soon as catalog.json and the asset table know it.
local V, CF, A = Vector3.new, CFrame.new, CFrame.Angles
local rad = math.rad
local L = K.data("layout.json")
local M = K.map("Map_Church")
local F = M.F
for _, n in { "Moving", "Marks", "Areas", "Uses", "Paths" } do
	F[n] = K.new("Folder", M.map, { Name = n })
end
local NO = { CanCollide = false, CanQuery = false }
local WET, DRY = "M1_ConcreteWet", "M1_ConcreteDry"
local LOOK = {
	Lime = { "Concrete", "M1_Plaster", { 214, 208, 190 } }, Ox = { "Concrete", "M1_Plaster", { 134, 84, 72 } }, Blue = { "Concrete", "M1_Plaster", { 112, 128, 140 } },
	Stone = { "Concrete", DRY, { 176, 170, 158 } }, StoneWet = { "Concrete", WET, { 168, 170, 172 } }, Tile = { "Concrete", DRY, { 150, 122, 106 } }, SlabWet = { "Concrete", "M1_SlabWet" }, AsphaltWet = { "Asphalt", "M1_AsphaltWet" }, BrickGrey = { "Brick", "M1_BrickGrey" },
	Boards = { "Wood", "HitWood", { 104, 82, 66 } }, Beam = { "Wood", "HitWood", { 84, 64, 50 } }, Oak = { "Wood", "HitWood", { 122, 88, 62 } }, OakDark = { "Wood", "HitWood", { 88, 62, 46 } }, Roof = { "Brick", "HitBrickB", { 84, 62, 56 } },
	Iron = { "Metal", "HitMetal", { 52, 54, 56 } }, Brass = { "Metal", "HitMetal", { 172, 138, 78 } }, Linen = { "Fabric", "HitFabric", { 206, 200, 184 } }, Red = { "Fabric", "HitFabric", { 104, 40, 38 } }, Green = { "Fabric", "HitFabric", { 66, 84, 66 } },
}
local function finish(p, look)
	local l = LOOK[look]
	p.Material, p.MaterialVariant, p.Color = Enum.Material[l[1]], l[2], l[3] and Color3.fromRGB(table.unpack(l[3])) or Color3.new(1, 1, 1)
	return p
end
-- one part of a thing, seen from the place `at` of the thing
local function piece(host, at, size, cf, look, o)
	local p = finish(M:part(size, at * (typeof(cf) == "Vector3" and CF(cf) or cf), { 255, 255, 255 }, "SmoothPlastic", host, o), look)
	return p
end
local function round(host, at, d, h, x, y, z, look, o) -- standing cylinder, y = its foot
	local p = piece(host, at, V(h, d, d), CF(x, y + h / 2, z) * A(0, 0, math.pi / 2), look, o or NO)
	p.Shape = Enum.PartType.Cylinder
	return p
end
local function thing(name, attr, folder)
	local m = K.new("Model", F[folder or "Props"], { Name = name })
	for k, v in attr or {} do
		m:SetAttribute(k, v)
	end
	return m
end
local function solid(host, at, size, cf, material) -- what stops feet and bullets behind a fine look
	local p = M:part(size, at * CF(cf), { 90, 80, 70 }, material or "Wood", host, { Name = "Solid", Transparency = 1 })
	p:SetAttribute("Surface", true)
	return p
end
local catalog = K.data("catalog.json")
local function kit(name) -- is the finished model there
	return name and catalog[name] ~= nil and K.has(name)
end

-- ===== walls, floors, stairs
for _, b in L.blocks do
	local o = table.clone(b[10] or {})
	local p = M:box(b[2], b[3], b[4], b[5], b[6], b[7], LOOK[b[8]], b[9], b[1], o)
	p.CastShadow = b[9] == "Buildings" and string.sub(b[1], 1, 4) ~= "Next" and string.sub(b[1], 1, 3) ~= "End"
end
for _, s in L.stairs do
	M:stairs(s[1], s[2], s[3], s[4], s[5], s[6], s[7], LOOK[s[8]])
end
for _, w in L.wedges do
	if w[1] == "slab" then
		local _, name, x0, y0, x1, y1, z0, z1, thick, look = table.unpack(w)
		local a, b = V(x0, y0, (z0 + z1) / 2), V(x1, y1, (z0 + z1) / 2)
		local along = (b - a).Unit
		local up = along.X > 0 and V(-along.Y, along.X, 0) or V(along.Y, -along.X, 0)
		local p = finish(M:part(V((b - a).Magnitude, thick, math.abs(z1 - z0)), CFrame.fromMatrix((a + b) / 2 - up * thick / 2, along.X > 0 and along or -along, up), { 255, 255, 255 }, "Wood", "Buildings", { Name = name, CastShadow = true }), look)
		p:SetAttribute("Surface", true)
	else -- a corner of a gable: high at x1
		local _, name, x0, x1, y0, y1, z0, z1, look = table.unpack(w)
		local back = V(x1 > x0 and 1 or -1, 0, 0)
		local p = K.new("WedgePart", nil, { Name = name, Anchored = true, CanTouch = false, CastShadow = true, TopSurface = Enum.SurfaceType.Smooth, BottomSurface = Enum.SurfaceType.Smooth })
		p.Size = V(math.abs(z1 - z0), y1 - y0, math.abs(x1 - x0))
		p.CFrame = CFrame.fromMatrix(V((x0 + x1) / 2, (y0 + y1) / 2, (z0 + z1) / 2), Vector3.yAxis:Cross(back), Vector3.yAxis, back)
		finish(p, look)
		p:SetAttribute("Surface", true)
		p.Parent = F.Buildings
	end
end
for _, b in L.bars do -- timber of the roof, square
	local a, e = V(table.unpack(b[2])), V(table.unpack(b[3]))
	local d = e - a
	finish(M:part(V(b[4], b[4], d.Magnitude), CFrame.lookAt((a + e) / 2, e, math.abs(d.Unit.Y) > 0.99 and Vector3.xAxis or Vector3.yAxis), { 255, 255, 255 }, "Wood", "Buildings", { Name = b[1], CanCollide = false, CanQuery = false }), b[5])
end

-- ===== arcade
for _, c in L.columns do
	local at = CF(c[1], c[2], c[3])
	if kit("ChurchColumn") then
		M:put("ChurchColumn", at, { folder = "Buildings" })
		continue
	end
	local m = thing("Column", nil, "Buildings")
	piece(m, at, V(2.7, 0.5, 2.7), V(0, 0.25, 0), "Ox")
	round(m, at, 2.5, 0.53, 0, 0.5, 0, "Ox")
	round(m, at, 2.06, 2.37, 0, 1.03, 0, "Ox")
	round(m, at, 1.98, 6.65, 0, 3.4, 0, "Lime")
	round(m, at, 2.3, 0.25, 0, 10.05, 0, "Stone")
	piece(m, at, V(2.8, 0.42, 2.8), V(0, 10.79, 0), "Stone", NO)
	round(m, at, 2.5, 0.35, 0, 10.3, 0, "Stone")
	piece(m, at, V(2.96, 0.45, 2.96), V(0, 11.225, 0), "Stone", NO)
	solid(m, at, V(1.9, 11, 1.9), V(0, 5.5, 0), "Concrete")
end
local R0, R1 = 4.05, 4.8 -- opening and outer edge of the ring, wall over it 5.6 high
for _, a in L.arches do
	local at = CF(a[1], a[2], a[3]) * A(0, rad(a[4]), 0)
	if a[5] and kit("ChurchArch") then
		M:put("ChurchArch", at, { folder = "Buildings" })
		continue
	end
	local m = thing("Arch", nil, "Buildings")
	local cuts = { 5.5, 4.05, 3.8, 3.3, 2.7, 2.0, 1.1, 0 }
	for i = 1, a[5] and #cuts - 1 or 0 do -- the wall over the round opening, in slices behind the ring
		local out, into = cuts[i], cuts[i + 1]
		local foot = i == 1 and 0 or math.sqrt(math.max(0, R0 ^ 2 - into ^ 2)) + 0.08
		for _, s in { -1, 1 } do
			local p = piece(m, at, V(out - into, 5.6 - foot, 1.9), V(s * (out + into) / 2, foot + (5.6 - foot) / 2, 0), "Lime", { CastShadow = true })
			p:SetAttribute("Surface", true)
		end
	end
	local n = 14
	for i = 0, n - 1 do -- stones of the ring
		local t = math.pi * (i + 0.5) / n
		local r = (R0 + R1) / 2
		piece(m, at, V(R1 - R0, 2 * R1 * math.tan(math.pi / n / 2) + 0.02, 2.1 + (i % 2) * 0.05), CF(math.cos(t) * r, math.sin(t) * r, 0) * A(0, 0, t), "Stone", NO)
	end
end

-- ===== windows: glass 3.44 x 11 with a round top in the middle of the wall
local GLASS = { A = { 214, 186, 140 }, B = { 140, 178, 188 }, C = { 188, 160, 158 } }
for _, w in L.windows do
	local at = CF(w[1], w[2], w[3]) * A(0, rad(w[4]), 0)
	if kit("ChurchWindow" .. w[5]) then
		M:put("ChurchWindow" .. w[5], at, { folder = "Buildings" })
		continue
	end
	local m = thing("Window", nil, "Buildings")
	local moon = w[6] and 1 or 0.62
	local c = GLASS[w[5]]
	local col = Color3.fromRGB(c[1] * 0.42 * moon, c[2] * 0.52 * moon, c[3] * 0.72 * moon) -- night behind it
	for k, s in { { 3.44, 9.28, 4.64 }, { 3.1, 0.75, 9.66 }, { 2.4, 0.5, 10.28 }, { 1.4, 0.45, 10.72 } } do
		local g = M:part(V(s[1], s[2], 0.08), at * CF(0, s[3], 0), col, "Neon", m, { Name = "Glass", Transparency = 0.25, CanCollide = k == 1 })
		g.CollisionGroup = "Default"
	end
	for _, x in { -0.58, 0.58 } do -- lead
		piece(m, at, V(0.09, 10.7, 0.2), V(x, 5.35, 0), "Iron", NO)
	end
	for i = 1, 6 do
		piece(m, at, V(3.44, 0.07, 0.2), V(0, i * 1.55, 0), "Iron", NO)
	end
	for _, z in { 0.62, -0.62 } do -- stone around it, both sides
		piece(m, at, V(5, 0.44, 0.7), V(0, -0.2, z), "Stone", NO)
		for _, x in { -2.02, 2.02 } do
			piece(m, at, V(0.62, 9.3, 0.36), V(x, 4.64, z), "Stone", NO)
		end
		for i = 0, 8 do
			local t = math.pi * (i + 0.5) / 9
			piece(m, at, V(0.62, 0.83, 0.36), CF(math.cos(t) * 2.02, 9.28 + math.sin(t) * 2.02, z) * A(0, 0, t), "Stone", NO)
		end
	end
end

-- ===== pews: they look to the altar
for _, p in L.pews do
	local at = CF(p[1], p[2], p[3]) * A(0, math.pi, 0)
	if kit("ChurchPew") then
		M:put("ChurchPew", at, { name = "Pew" .. p[4] })
		continue
	end
	local m = thing("Pew" .. p[4])
	piece(m, at, V(9.6, 0.12, 1.42), CF(0, 1.44, 0.12) * A(rad(2.5), 0, 0), "Oak", NO)
	piece(m, at, V(9.6, 0.36, 0.08), V(0, 1.2, 0.62), "Oak", NO)
	piece(m, at, V(9.6, 0.82, 0.1), CF(0, 1.92, -0.66) * A(rad(-9.6), 0, 0), "Oak", NO)
	piece(m, at, V(9.6, 0.82, 0.1), CF(0, 2.77, -0.8) * A(rad(-9.6), 0, 0), "Oak", NO)
	piece(m, at, V(9.6, 0.16, 0.28), CF(0, 3.28, -0.9) * A(rad(-9.6), 0, 0), "Oak", NO)
	piece(m, at, V(9.6, 0.06, 0.34), V(0, 2.3, -0.96), "OakDark", NO) -- shelf for the song books
	piece(m, at, V(9.2, 0.13, 0.52), V(0, 0.74, -1.36), "Red", NO) -- kneeler of the row behind
	for _, x in { -4.88, 4.88 } do
		piece(m, at, V(0.22, 1.5, 2), V(x, 0.75, 0), "OakDark", NO)
		piece(m, at, V(0.24, 0.3, 1.5), CF(x, 1.75, 0.1) * A(rad(6), 0, 0), "OakDark", NO)
		piece(m, at, V(0.22, 2.1, 0.62), CF(x, 2.45, -0.74) * A(rad(-9.6), 0, 0), "OakDark", NO)
	end
	solid(m, at, V(10, 3.5, 0.55), V(0, 1.75, -0.8))
	solid(m, at, V(10, 1.5, 1.5), V(0, 0.75, 0.12))
end

-- ===== single things
local MAKE = {}
function MAKE.Altar(m, at)
	piece(m, at, V(7, 0.16, 2.7), V(0, 3.27, 0), "Oak", NO)
	for _, x in { -3.1, 3.1 } do
		piece(m, at, V(0.4, 3.2, 2.4), V(x, 1.6, 0), "OakDark", NO)
	end
	piece(m, at, V(7.2, 0.06, 2.9), V(0, 3.38, 0), "Linen", NO)
	piece(m, at, V(7.2, 1.5, 0.06), V(0, 2.63, 1.46), "Linen", NO)
	piece(m, at, V(1.9, 1.9, 0.08), V(0, 2.45, 1.52), "Green", NO)
	solid(m, at, V(7.1, 3.4, 2.9), V(0, 1.7, 0))
end
function MAKE.SideAltar(m, at) -- a table against the wall, a jug with white paper flowers, a shallow round niche behind
	piece(m, at, V(2.6, 3.2, 6.4), V(0.15, 1.6, 0), "Stone")
	piece(m, at, V(3, 0.3, 7), V(0, 3.35, 0), "Stone")
	piece(m, at, V(0.06, 0.8, 5.6), V(-1.52, 2.9, 0), "Linen", NO)
	piece(m, at, V(2.9, 0.05, 5.6), V(0, 3.52, 0), "Linen", NO)
	piece(m, at, V(0.12, 5.6, 4.4), V(1.45, 6.6, 0), "Blue", NO)
	for i = 0, 8 do
		local t = math.pi * (i + 0.5) / 9
		piece(m, at, V(0.4, 0.94, 0.5), CF(1.35, 9.4 + math.sin(t) * 2.4, math.cos(t) * 2.4) * A(-t, 0, 0), "Stone", NO)
	end
	round(m, at, 4.4, 0.12, 0, 0, 0, "Blue", NO).CFrame = at * CF(1.45, 9.4, 0)
	for _, z in { -2.4, 2.4 } do
		piece(m, at, V(0.4, 5.8, 0.5), V(1.35, 6.5, z), "Stone", NO)
	end
	round(m, at, 0.8, 0.9, 0.5, 3.55, 0, "Ox")
	round(m, at, 0.45, 0.4, 0.5, 4.45, 0, "Ox")
	for i = 1, 9 do
		local t = i * 2.4
		local p = piece(m, at, V(0.42, 0.34, 0.42), V(0.5 + math.cos(t) * 0.12 * (i ^ 0.5) * 1.3, 5.25 + (9 - i) * 0.07, math.sin(t) * 0.2 * (i ^ 0.5) * 1.3), "Linen", NO)
		p.Shape = Enum.PartType.Ball
		p.Size = V(0.42, 0.42, 0.42)
	end
	for _, z in { -2.1, 2.1 } do
		round(m, at, 0.4, 0.5, 0.4, 3.55, z, "Brass")
		round(m, at, 0.18, 1.1, 0.4, 4.05, z, "Linen")
	end
end
function MAKE.CandleStand(m, at) -- three rows, each one step higher
	for i, x in { -1.1, -0.15, 0.8 } do
		local y = 2.7 + (i - 1) * 0.55
		piece(m, at, V(0.9, 0.08, 7.5), V(x, y, 0), "Iron", NO)
		piece(m, at, V(0.05, 0.18, 7.5), V(x - 0.45, y + 0.06, 0), "Iron", NO)
		for _, z in { -3.6, 3.6 } do
			piece(m, at, V(0.12, y, 0.12), V(x, y / 2, z), "Iron", NO)
		end
	end
	piece(m, at, V(0.08, 0.1, 7.3), V(0.8, 0.5, 0), "Iron", NO)
	piece(m, at, V(1.9, 0.1, 0.1), V(-0.15, 0.5, 3.6), "Iron", NO)
	piece(m, at, V(1.9, 0.1, 0.1), V(-0.15, 0.5, -3.6), "Iron", NO)
	piece(m, at, V(0.6, 0.8, 0.9), V(-1.2, 1.9, 2.6), "Iron", NO)
	solid(m, at, V(2.9, 3.8, 7.5), V(-0.1, 1.9, 0), "Metal")
end
function MAKE.CoinBox(m, at) -- a stone pillar of its own, the box on its front, the lamp hangs before it on an arm
	piece(m, at, V(2.1, 0.9, 2.1), V(0, 0.45, 0), "Stone")
	piece(m, at, V(1.5, 11.4, 1.5), V(0, 6.6, 0), "Stone")
	piece(m, at, V(2, 0.5, 2), V(0, 12.5, 0), "Stone", NO)
	piece(m, at, V(1, 1.3, 0.55), V(0, 3.75, 0.95), "Green", NO).Material = Enum.Material.Metal
	piece(m, at, V(1.1, 0.1, 0.62), V(0, 4.45, 0.95), "Iron", NO)
	piece(m, at, V(0.4, 0.5, 0.04), V(0, 3.95, 1.24), "Brass", NO)
	piece(m, at, V(0.05, 0.28, 0.03), V(0, 3.98, 1.27), "Iron", NO).Color = Color3.fromRGB(8, 8, 8) -- the slot
	piece(m, at, V(0.5, 0.3, 0.12), V(0, 3.3, 1.25), "Iron", NO)
	piece(m, at, V(0.12, 6.7, 0.12), V(0.2, 7.8, 0.8), "Iron", NO) -- cable to the lamp
end
function MAKE.CoinLamp(m, at) -- shade on an arm from the pillar. What glows hangs in Lights.Lamp_K1
	piece(m, at, V(0.16, 0.16, 3), V(0.7, 1, -1.4), "Iron", NO)
	piece(m, at, V(0.12, 0.12, 2.2), CF(0.7, 0.2, -2.1) * A(rad(45), 0, 0), "Iron", NO)
	piece(m, at, V(0.8, 0.14, 0.14), V(0.35, 1, 0), "Iron", NO)
	piece(m, at, V(0.1, 0.8, 0.1), V(0, 0.7, 0), "Iron", NO)
	round(m, at, 0.7, 0.35, 0, 0.32, 0, "Green")
	round(m, at, 1.3, 0.22, 0, 0.12, 0, "Green")
	round(m, at, 1.8, 0.18, 0, -0.06, 0, "Green")
	round(m, at, 0.5, 0.3, 0, -0.34, 0, "Linen").Color = Color3.fromRGB(70, 68, 62) -- the dark bulb
end
function MAKE.Confession(m, at) -- three parts, the middle with a door, curtains at the sides
	piece(m, at, V(10.8, 8.2, 0.2), V(0, 4.1, -1.65), "OakDark")
	for _, x in { -5.3, -1.75, 1.75, 5.3 } do
		piece(m, at, V(0.24, 8.2, 3.4), V(x, 4.1, 0), "OakDark")
		piece(m, at, V(0.44, 8.2, 0.3), V(x, 4.1, 1.62), "Oak", NO)
	end
	piece(m, at, V(11, 1, 0.35), V(0, 8, 1.6), "Oak", NO)
	piece(m, at, V(11.4, 0.35, 3.9), V(0, 8.6, 0.05), "Oak", NO)
	piece(m, at, V(10.4, 0.25, 3.3), V(0, 8.9, 0), "OakDark", NO)
	piece(m, at, V(3.1, 3.2, 0.16), V(0, 1.9, 1.6), "Oak")
	piece(m, at, V(3.1, 0.3, 0.16), V(0, 7.3, 1.6), "Oak", NO)
	for i = -3, 3 do
		piece(m, at, V(0.1, 3.7, 0.08), V(i * 0.42, 5.3, 1.6), "Oak", NO)
	end
	for _, x in { -3.5, 3.5 } do
		for i = 0, 6 do
			piece(m, at, V(0.44, 6.4, 0.16), CF(x - 1.35 + i * 0.45, 4.2, 1.45 + (i % 2) * 0.16) * A(0, rad(i % 2 == 0 and 18 or -18), 0), "Red", NO)
		end
	end
	solid(m, at, V(10.8, 8.4, 3.3), V(0, 4.2, 0))
end
function MAKE.Organ(m, at) -- small harmonium, looks to the side
	piece(m, at, V(5, 2.6, 2), V(0, 1.4, -1.6), "OakDark")
	piece(m, at, V(5.2, 0.16, 2.6), V(0, 2.75, -1.4), "Oak", NO)
	piece(m, at, V(5, 2, 0.9), V(0, 3.8, -2.1), "OakDark")
	piece(m, at, V(5.3, 0.16, 1.2), V(0, 4.85, -2.1), "Oak", NO)
	piece(m, at, V(4, 0.1, 0.6), V(0, 2.88, -0.5), "Linen", NO)
	piece(m, at, V(2.8, 0.2, 1.1), V(0, 1.6, 1.4), "Oak", NO)
	for _, x in { -1.2, 1.2 } do
		piece(m, at, V(0.2, 1.5, 0.9), V(x, 0.75, 1.4), "OakDark", NO)
	end
	solid(m, at, V(2.8, 1.7, 1.1), V(0, 0.85, 1.4))
end
function MAKE.GalleryDoor(m, at) -- to the gallery stairs, shut
	piece(m, at, V(0.35, 7.6, 4.4), V(0.1, 3.8, 0), "OakDark", NO)
	for i = -2, 2 do
		piece(m, at, V(0.12, 7, 0.68), V(0.34, 3.5, i * 0.72), "Oak", NO)
	end
	for _, y in { 1.2, 5.8 } do
		piece(m, at, V(0.06, 0.24, 3), V(0.43, y, -0.3), "Iron", NO)
	end
	round(m, at, 0.24, 0.24, 0.5, 3.3, 1.3, "Brass")
end
function MAKE.FoodShelf(m, at) -- what people leave for people: shelf along the wall
	for _, y in { 0.5, 2.3, 4.1, 5.9 } do
		piece(m, at, V(1.7, 0.14, 6), V(0, y, 0), "Oak", NO)
	end
	for _, z in { -2.9, 0, 2.9 } do
		piece(m, at, V(1.7, 6.2, 0.16), V(0, 3.1, z), "OakDark", NO)
	end
	for i = 0, 22 do
		local s = i % 3
		local y = ({ 0.57, 2.37, 4.17 })[s + 1]
		local z = -2.6 + math.floor(i / 3) * 0.72
		if i % 5 == 4 then
			piece(m, at, V(0.9, 0.7, 0.6), V(0.1, y + 0.35, z), "Linen", NO)
		else
			round(m, at, 0.46, 0.62 + (i % 4) * 0.08, 0.2 - (i % 2) * 0.3, y, z, ({ "Red", "Green", "Brass" })[i % 3 + 1])
		end
	end
	solid(m, at, V(1.8, 6.2, 6), V(0, 3.1, 0))
end
function MAKE.Bucket(m, at) -- the roof leaks here
	round(m, at, 1.5, 1.4, 0, 0, 0, "Iron")
	round(m, at, 1.35, 0.03, 0, 1.38, 0, "Blue")
	piece(m, at, V(2.4, 0.05, 2.2), CF(0.1, 0.03, 0.1) * A(0, 0.4, 0), "Linen", NO).Color = Color3.fromRGB(120, 116, 108)
	solid(m, at, V(1.4, 1.4, 1.4), V(0, 0.7, 0), "Metal")
end
function MAKE.FloorCandle(m, at)
	round(m, at, 1.2, 0.2, 0, 0, 0, "Brass")
	round(m, at, 0.26, 4, 0, 0.2, 0, "Brass")
	round(m, at, 0.72, 0.12, 0, 4.18, 0, "Brass")
	solid(m, at, V(0.6, 4.4, 0.6), V(0, 2.2, 0), "Metal")
end
function MAKE.Bench(m, at)
	for i = 0, 2 do
		piece(m, at, V(5.8, 0.14, 0.42), V(0, 1.4, -0.4 + i * 0.5), "Oak", NO)
		piece(m, at, V(5.8, 0.4, 0.12), CF(0, 1.95 + i * 0.5, -0.8 - i * 0.08) * A(rad(-10), 0, 0), "Oak", NO)
	end
	for _, x in { -2.6, 2.6 } do
		piece(m, at, V(0.2, 1.4, 1.5), V(x, 0.7, 0), "Iron", NO)
	end
	solid(m, at, V(5.8, 1.5, 1.6), V(0, 0.75, 0))
	solid(m, at, V(5.8, 1.7, 0.4), V(0, 2.2, -0.95))
end
function MAKE.Tree(m, at) -- old orange tree in a ring of stones
	round(m, at, 5.4, 0.7, 0, 0, 0, "StoneWet", {})
	round(m, at, 0.9, 6, 0, 0.6, 0, "Beam", {})
	for i, c in { { 0, 8.6, 0, 6 }, { 2.2, 7.6, 1, 4.4 }, { -2, 7.9, -1.2, 4.6 }, { 0.6, 7.4, -2.2, 4 }, { -1.2, 7.2, 2, 4 } } do
		local p = M:part(V(c[4], c[4], c[4]), at * CF(c[1], c[2], c[3]), { 34 + i * 2, 50 + i * 3, 40 }, "Fabric", m, { CanCollide = false, CanQuery = false, Name = "Leaves" })
		p.Shape = Enum.PartType.Ball
	end
end
function MAKE.Board(m, at)
	piece(m, at, V(4.4, 3.2, 0.2), V(0, 5, 0.1), "OakDark", NO)
	piece(m, at, V(4.8, 0.3, 0.7), V(0, 6.8, 0.3), "Beam", NO)
	for i, p in { { -1.3, 5.6, 1.2, 1.5 }, { 0.2, 5.3, 1, 1.3 }, { 1.4, 5.7, 0.9, 1.2 }, { -1, 4.1, 0.9, 0.9 }, { 0.9, 4.2, 1.5, 0.9 } } do
		piece(m, at, V(p[3], p[4], 0.03), CF(p[1], p[2], 0.23) * A(0, 0, rad(i % 2 == 0 and 2 or -1.5)), "Linen", NO)
	end
end
function MAKE.Folder(m, at)
	piece(m, at, V(1.2, 0.05, 1.5), V(0, 0.03, 0), "Oak", NO).Color = Color3.fromRGB(150, 128, 92)
	piece(m, at, V(1.1, 0.02, 1.4), CF(0.06, 0.06, 0.03) * A(0, 0.03, 0), "Linen", NO)
end
function MAKE.Phone(m, at) -- hers, face down
	piece(m, at, V(0.37, 0.06, 0.75), V(0, 0.03, 0), "Iron", NO).Color = Color3.fromRGB(22, 23, 26)
end
function MAKE.Coin(m, at)
	round(m, at, 0.27, 0.045, 0, 0, 0, "Brass").Color = Color3.fromRGB(196, 178, 132)
end
function MAKE.Van(m, at) -- Rosa's van in the names Drive knows; the finished one of models/docks takes its place
	local white = { Name = "Body" }
	local function p(n, size, x, y, z, color, mat, o)
		local t = { Name = n }
		for k, v in o or {} do
			t[k] = v
		end
		return M:part(size, at * CF(x, y, z), color, mat, m, t)
	end
	local W, D = { 206, 206, 200 }, { 34, 36, 38 }
	p(white.Name, V(6.6, 0.6, 18.4), 0, 1.5, 0, D, "Metal")
	p("Body", V(6.6, 2.4, 2.6), 0, 2.9, -7.8, W, "Metal")
	p("Roof", V(6.6, 0.4, 13.6), 0, 8.5, 2.2, W, "Metal")
	p("SideL", V(0.2, 6.6, 11), -3.2, 5.1, 3.6, W, "Metal")
	p("SideR", V(0.2, 6.6, 6.4), 3.2, 5.1, 5.9, W, "Metal")
	p("Back", V(6.2, 6.6, 0.2), 0, 5.1, 9, W, "Metal")
	p("SideDoor", V(0.24, 6.2, 4.4), 3.24, 5.1, 0.4, { 196, 196, 190 }, "Metal")
	p("GlassF", V(6, 3, 0.12), 0, 6.3, -5, { 20, 24, 28 }, "Glass", { CanCollide = false }).CFrame = at * CF(0, 6.2, -5.4) * A(rad(-32), 0, 0)
	for n, x in { DoorFL = -3.2, DoorFR = 3.2 } do
		p(n, V(0.2, 5.4, 3.7), x, 4.4, -4, W, "Metal").PivotOffset = CF(0, 0, -1.85)
	end
	for n, w in { WheelFL = { -2.9, -6.3 }, WheelFR = { 2.9, -6.3 }, WheelRL = { -2.9, 5.4 }, WheelRR = { 2.9, 5.4 } } do
		local r = p(n, V(0.8, 2.3, 2.3), w[1], 1.15, w[2], { 24, 24, 26 }, "SmoothPlastic", { CanCollide = false })
		r.Shape = Enum.PartType.Cylinder
	end
	for n, x in { HeadL = -2.2, HeadR = 2.2 } do
		p(n, V(1, 0.7, 0.2), x, 2.9, -9.15, { 236, 232, 214 }, "Neon", { CanCollide = false })
	end
	for n, x in { TailL = -2.9, TailR = 2.9 } do
		p(n, V(0.4, 1.4, 0.2), x, 3.3, 9.15, { 120, 24, 20 }, "Glass", { CanCollide = false })
	end
	for n, x in { SeatFL = -2, SeatM = 0, SeatFR = 2 } do
		p(n, V(1.7, 0.4, 1.7), x, 3.3, -2.6, { 44, 46, 50 }, "Fabric", { CanCollide = false })
	end
	solid(m, at, V(6.6, 8.6, 18.4), V(0, 4.5, 0), "Metal") -- closed here: nobody can climb in
end
for _, t in L.things do
	local at = CF(table.unpack(t.at)) * A(0, rad(t.yaw or 0), 0)
	local m
	if t.id then
		continue -- a lamp body: after the lamps
	elseif kit(t.model) then
		m = M:put(t.model, at, { name = t.name, folder = t.where or "Props" })
	elseif t.kind then
		m = thing(t.name, nil, t.where)
		MAKE[t.kind](m, at)
		m.WorldPivot = at
	end
	if t.kind == "Folder" or t.kind == "Phone" then -- flags folderTaken, phoneTaken: she picks it up
		m:SetAttribute("Kind", "hide")
		m:SetAttribute("Flag", string.lower(t.kind) .. "Taken")
	elseif t.name == "Coin1" or t.name == "Coin3" then -- she takes them one after the other: flags coin1, coin3
		m:SetAttribute("Kind", "hide")
		m:SetAttribute("Flag", string.lower(t.name))
	elseif t.name == "Coin2" then -- in the dark she pushes it into the line: flag coinStraight
		m:SetAttribute("Kind", "slide")
		m:SetAttribute("Flag", "coinStraight")
		m:SetAttribute("Move", V(0, 0, -0.16))
		m:SetAttribute("Seconds", 0.5)
	end
end

-- ===== candles. Attachments "Flame" in Fx.Flames: places for Flames.candles
local flames = K.new("Folder", F.Fx, { Name = "Flames" })
for i, w in L.wax do
	local x, y, z, h, on = table.unpack(w)
	local p = round(flames, CF(x, y, z), 0.26, h, 0, 0, 0, "Linen")
	p.Name, p.Color = "Wax", Color3.fromRGB(222, 208, 174)
	if on then
		local f = M:part(V(0.13, 0.34, 0.13), V(x, y + h + 0.2, z), { 255, 196, 112 }, "Neon", flames, { Name = "Flame", CanCollide = false, CanQuery = false })
		K.new("SpecialMesh", f, { MeshType = Enum.MeshType.Sphere })
	end
end

-- ===== doors. hinge = pivot. Flag sideDoor opens the small one, the big one is shut for years
local function leaf(m, at, s, w, h) -- s = to which side of the hinge it goes
	piece(m, at, V(w - 0.03, h, 0.22), V(s * w / 2, h / 2 + 0.03, 0), "Oak").Name = "Leaf"
	for _, k in { 0.055, 0.5, 0.945 } do
		for _, z in { 0.15, -0.15 } do
			piece(m, at, V(0.36, h - 0.08, 0.1), V(s * w * k, h / 2 + 0.03, z), "OakDark", NO)
		end
	end
	local n = math.floor(h / 2 + 0.5)
	for i = 0, n do
		for _, z in { 0.15, -0.15 } do
			piece(m, at, V(w - 0.12, 0.36, 0.09), V(s * w / 2, 0.24 + (h - 0.45) * i / n, z), "OakDark", NO)
		end
	end
	for _, z in { 0.27, -0.27 } do
		round(m, at, 0.3, 0.3, s * (w - 0.4), h * 0.44, z, "Brass")
	end
end
for _, d in L.doors do
	local m = thing(d.name, { Kind = "door", Flag = "sideDoor", Open = A(0, rad(d.open), 0), Seconds = 1.3, Sound = "door_open", SoundShut = "door_shut" }, "Moving")
	local at = CF(table.unpack(d.hinge))
	leaf(m, at, -1, d.wide, d.high)
	m.WorldPivot = at
	local f = thing("SideDoorFrame", nil, "Buildings")
	local mid = at * CF(-d.wide / 2, 0, 0.35)
	for _, s in { -1, 1 } do
		piece(f, mid, V(0.4, d.high + 0.4, 1.4), V(s * (d.wide / 2 + 0.2), d.high / 2 + 0.2, 0), "OakDark")
		piece(f, mid, V(0.7, d.high + 0.6, 0.3), V(s * (d.wide / 2 + 0.55), d.high / 2 + 0.3, 0.75), "Stone", NO)
	end
	piece(f, mid, V(d.wide + 0.8, 0.4, 1.4), V(0, d.high + 0.2, 0), "OakDark")
	piece(f, mid, V(d.wide + 2.2, 0.7, 0.4), V(0, d.high + 0.75, 0.8), "Stone", NO)
end
do
	local at = CF(-4.4, 0, 0.65)
	local m = kit("ChurchDoor") and M:put("ChurchDoor", at, { name = "BigDoor", folder = "Buildings" }) or thing("BigDoor", nil, "Buildings")
	if not kit("ChurchDoor") then
		leaf(m, at * CF(-3.75, 0, 0), 1, 3.74, 10.2)
		leaf(m, at * CF(3.75, 0, 0), -1, 3.74, 10.2)
		for _, x in { -4, 4 } do
			piece(m, at, V(0.5, 10.3, 1.3), V(x, 5.15, 0), "OakDark")
		end
		piece(m, at, V(8.5, 0.6, 1.3), V(0, 10.56, 0), "OakDark")
	end
	piece(m, at, V(7.8, 0.42, 0.24), V(0, 4.2, -0.5), "Beam", NO) -- the bar across it, inside
end

-- ===== lamps
for _, l in L.lamps do
	M:lamp(l.id, l.pos, l.color, l.brightness, l.range, l.angle, l.aim and V(table.unpack(l.aim)) or nil, l.zone, l.flicker, l.shadow)
end
for _, id in { "K1", "K2" } do -- the lamp that wants a coin: `power coin, off` = flag dark_coin. Light and glowing glass vanish, the dark bulb stays
	local h = F.Lights["Lamp_" .. id]
	h:SetAttribute("Kind", "hide")
	h:SetAttribute("Flag", "dark_coin")
	h:SetAttribute("Sound", "prop_lamp")
	h:SetAttribute("Thin", true)
end
for _, t in L.things do
	if t.kind == "CoinLamp" then
		local g = round(F.Lights.Lamp_K1, CF(table.unpack(t.at)), 0.56, 0.36, 0, -0.38, 0, "Linen")
		g.Name, g.Material, g.MaterialVariant, g.Color = "Glass", Enum.Material.Neon, "", Color3.fromRGB(255, 232, 196)
	end
end
for _, t in L.things do
	if t.id then
		M:put(t.model, CF(table.unpack(t.at)) * A(0, rad(t.yaw or 0), 0), { id = t.id, scale = t.scale })
	end
end
for _, t in L.things do
	if t.model and string.sub(t.model, 1, 6) == "House_" then
		for _, p in F.Houses:GetChildren() do
			for _, q in p:GetChildren() do
				q.CastShadow = false
			end
		end
	end
end

-- ===== moonlight you can see: rain runs through it on the panes and as shadows over the floor. Only beams, they move by themselves
local host = M:part(V(0.2, 0.2, 0.2), V(0, 0, 0), { 0, 0, 0 }, "SmoothPlastic", "Fx", { Name = "Beams", Transparency = 1, CanCollide = false, CanQuery = false })
for _, b in L.beams do
	local a, e = V(table.unpack(b.a)), V(table.unpack(b.b))
	local side = b.side and V(table.unpack(b.side)) or Vector3.zAxis
	local d = (e - a).Unit
	side = (side - d * side:Dot(d)).Unit
	local function beam(texture, color, clear, w0, w1, o)
		local p = { Name = b.kind, FaceCamera = false, LightEmission = 1, LightInfluence = 0, Segments = 1, Texture = K.url(texture), Color = ColorSequence.new(Color3.fromRGB(table.unpack(color))), Transparency = NumberSequence.new(clear), Width0 = w0, Width1 = w1, TextureMode = Enum.TextureMode.Stretch, TextureLength = 1, TextureSpeed = 0 }
		for k, v in o or {} do
			p[k] = v
		end
		p.Attachment0 = K.new("Attachment", host, { CFrame = CFrame.fromMatrix(a, d, side) })
		p.Attachment1 = K.new("Attachment", host, { CFrame = CFrame.fromMatrix(e, d, side) })
		return K.new("Beam", host, p)
	end
	if b.kind == "rainfloor" then -- from the sill to the round top: on the floor the water runs back towards the window
		beam("M1_Stream", { 150, 184, 240 }, 0.72, b.wide, b.wide, { TextureMode = Enum.TextureMode.Wrap, TextureLength = 7, TextureSpeed = -0.16, Segments = 4 })
		beam("M1_Stream", { 120, 150, 210 }, 0.82, b.wide, b.wide, { TextureMode = Enum.TextureMode.Wrap, TextureLength = 12, TextureSpeed = -0.07, Segments = 4 })
	elseif b.kind == "rainglass" then
		local c = b.moon and { 160, 190, 236 } or { 90, 108, 140 }
		beam("M1_Stream", c, 0.7, b.wide, b.wide, { TextureMode = Enum.TextureMode.Wrap, TextureLength = 8, TextureSpeed = 0.12 })
	else
		beam("M1_Cone", { 140, 172, 230 }, 0.9, b.w0, b.w1, { FaceCamera = true, Segments = 8 })
	end
end

-- ===== nobody leaves
for _, w in L.walls do
	M:wall(w[1], w[2], w[3], w[4], w[5], w[6])
end

-- ===== places
for _, m in L.marks do
	local n, x, y, z, lx, lz, attr = table.unpack(m)
	local at = V(x, y + 0.2, z)
	local p = M:part(V(1, 0.4, 1), CFrame.lookAt(at, V(lx, at.Y, lz)), { 255, 200, 60 }, "Neon", "Marks", { Name = n, Transparency = 1, CanCollide = false, CanQuery = false })
	for k, v in attr do
		p:SetAttribute(k, v)
	end
end
for _, a in L.areas do
	local n, x0, x1, z0, z1, y0, y1 = table.unpack(a)
	M:part(V(x1 - x0, y1 - y0, math.abs(z1 - z0)), V((x0 + x1) / 2, (y0 + y1) / 2, (z0 + z1) / 2), { 80, 200, 120 }, "ForceField", "Areas", { Name = n, Transparency = 1, CanCollide = false, CanQuery = false })
end
for _, u in L.uses do
	local p = M:part(V(0.4, 0.4, 0.4), V(table.unpack(u[2])), { 230, 90, 60 }, "Neon", "Uses", { Name = u[1], Transparency = 1, CanCollide = false, CanQuery = false })
	for k, v in u[3] do
		p:SetAttribute(k, v)
	end
end
for _, w in L.paths do
	local f = K.new("Folder", F.Paths, { Name = w[1] })
	for k, v in w[2] do
		f:SetAttribute(k, v)
	end
	for i, q in w[3] do
		M:part(V(1, 0.4, 1), V(q[1], q[2] + 0.2, q[3]), { 60, 120, 230 }, "Neon", f, { Name = tostring(i), Transparency = 1, CanCollide = false, CanQuery = false })
	end
end
for _, r in L.rooms do
	M:part(V(r[3] - r[2], r[5] - r[4], r[7] - r[6]), V((r[2] + r[3]) / 2, (r[4] + r[5]) / 2, (r[6] + r[7]) / 2), { 0, 0, 0 }, "SmoothPlastic", "Fx", { Name = "Room_" .. r[1], Transparency = 1, CanCollide = false, CanQuery = false }):SetAttribute("Room", r[1])
end
for _, n in L.noises do
	local p = M:part(V(0.2, 0.2, 0.2), V(n[2], n[3], n[4]), { 0, 0, 0 }, "SmoothPlastic", "Fx", { Name = "Noise_" .. n[1], Transparency = 1, CanCollide = false, CanQuery = false })
	p:SetAttribute("Noise", n[1])
	for k, v in n[5] do
		p:SetAttribute(k, v)
	end
end

M:start(V(L.start[1], L.start[2], L.start[3]), V(L.start[4], 0, L.start[5]))
M:sky("M1_SkySide", "M1_SkyUp", "M1_SkyDown")
local look = {}
for k, v in L.look do
	look[k] = type(v) == "table" and Color3.fromRGB(table.unpack(v.rgb)) or v
end
M:look(look)
M:done()
