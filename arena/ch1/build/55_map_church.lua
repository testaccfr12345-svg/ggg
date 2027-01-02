-- Map_Church: the small church at the end of Mission 4. All numbers come from maps/Map_Church/layout.json (written by make.py there), this file only knows what a thing looks like.
-- You arrive in the forecourt (z 28, y -2.4), porch y -0.6, church floor y 0. The way in is the small side door (x 16): it leads into the side aisle with the lamp that wants a coin. -z = altar.
-- Surfaces: 54_map_church_materials.lua. Own things: assets/files/Church_*.fbx (maps/Map_Church/make/things.py), every mesh is one material (DRESS). The rest comes from the kits of models/money, m4, docks, square, house (M:prop).
local V, CF, A = Vector3.new, CFrame.new, CFrame.Angles
local rad = math.rad
local Tags = game:GetService("CollectionService")
local L = K.data("layout.json")
local M = K.map("Map_Church")
local F = M.F
for _, n in { "Moving", "Marks", "Areas", "Uses", "Paths" } do
	F[n] = K.new("Folder", M.map, { Name = n })
end
local NO = { CanCollide = false, CanQuery = false }
local LOOK = {
	Lime = { "Concrete", "Church_Lime", { 255, 255, 255 } }, Dado = { "Concrete", "Church_Dado", { 255, 255, 255 } }, DadoLine = { "Concrete", "Church_Dado", { 120, 104, 92 } }, Blue = { "Concrete", "Church_Lime", { 170, 188, 198 } },
	Stone = { "Concrete", "Church_Stone", { 255, 255, 255 } }, Slabs = { "Slate", "Church_Floor", { 200, 196, 192 } }, StoneWet = { "Slate", "Church_Floor", { 176, 180, 186 } }, Cobble = { "Cobblestone", "Church_Cobble", { 255, 255, 255 } },
	Fresh = { "Concrete", "", { 206, 203, 192 } },
	Outside = { "Concrete", "Church_Outside", { 255, 255, 255 } }, OutFoot = { "Concrete", "Church_Outside", { 142, 122, 112 } }, SlabWet = { "Concrete", "M1_SlabWet" }, AsphaltWet = { "Asphalt", "M1_AsphaltWet" }, BrickGrey = { "Brick", "M1_BrickGrey" },
	Boards = { "WoodPlanks", "Church_Boards", { 176, 176, 178 } }, Beam = { "Wood", "Church_Oak", { 176, 176, 178 } }, Oak = { "Wood", "Church_Oak", { 255, 255, 255 } }, OakDark = { "Wood", "Church_Oak", { 214, 208, 202 } }, Roof = { "Slate", "Church_Tiles", { 210, 206, 206 } },
	Iron = { "Metal", "HitMetal", { 40, 41, 43 } }, Brass = { "Metal", "HitMetal", { 128, 104, 62 } }, Tin = { "Metal", "HitMetal", { 88, 91, 92 } }, Linen = { "Fabric", "HitFabric", { 172, 168, 157 } }, Red = { "Fabric", "HitFabric", { 82, 47, 44 } }, Card = { "Cardboard", "HitCardboard", { 164, 138, 106 } }, Bag = { "Fabric", "HitFabric", { 168, 146, 114 } },
	-- plain ones: too small for a picture
	Sand = { "Sand", "", { 112, 102, 86 } }, Wax = { "SmoothPlastic", "", { 214, 202, 172 } }, Wick = { "SmoothPlastic", "", { 24, 20, 18 } }, Dark = { "SmoothPlastic", "", { 18, 18, 19 } }, Paper = { "SmoothPlastic", "", { 206, 202, 188 } }, Leaf = { "SmoothPlastic", "", { 70, 86, 62 } }, Ivory = { "SmoothPlastic", "", { 192, 184, 160 } },
	PaperRed = { "SmoothPlastic", "", { 74, 36, 33 } }, PaperGreen = { "SmoothPlastic", "", { 62, 84, 66 } }, Honey = { "SmoothPlastic", "", { 140, 92, 36 } }, Bread = { "Sandstone", "", { 142, 100, 62 } }, Onion = { "SmoothPlastic", "", { 150, 104, 62 } }, Jar = { "Glass", "", { 190, 204, 200 } }, Water = { "SmoothPlastic", "", { 38, 44, 50 } }, StoneStep = { "Slate", "Church_Floor", { 205, 205, 205 } },
}
local function finish(p, look)
	local l = LOOK[look]
	p.Material, p.MaterialVariant, p.Color = Enum.Material[l[1]], l[2], l[3] and Color3.fromRGB(table.unpack(l[3])) or Color3.new(1, 1, 1)
	return p
end
-- one part of a thing, seen from the place `at` of the thing
local function piece(host, at, size, cf, look, o)
	return finish(M:part(size, at * (typeof(cf) == "Vector3" and CF(cf) or cf), { 255, 255, 255 }, "SmoothPlastic", host, o), look)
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
local THIN = { Paper = true, Linen = true, Blue = true, Leaf = true } -- open sheets: seen from both sides
local SHADOW = { Oak = true, OakDark = true, Stone = true, Lime = true }
local function own(name, at, host, tint) -- one of the things only this church has
	local m = K.model("Church_" .. name)
	for _, p in m:GetChildren() do
		finish(p, p.Name)
		p.CastShadow, p.DoubleSided = SHADOW[p.Name] == true, THIN[p.Name] == true
		p.Transparency = if p.Name == "Jar" then 0.55 else 0
		if p.Name == "Water" then
			p.Reflectance = 0.25
		end
		M.meshes += 1
	end
	m.WorldPivot = CF()
	m:PivotTo(at)
	m.Name, m.Parent = name, host or F.Props
	return m
end
-- a model of a kit. Stone, wood and doors wear the surfaces of this church (one lime, one dark oak everywhere); small things keep their own pictures when these are there
local CLAD = { MN_ChurchWood = "Oak", MN_ChurchStone = "Lime", MN_ChurchDoor = "Oak", MN_ChurchSmall = "Brass" }
local OURS = { MN_ChurchWood = true, MN_ChurchStone = true, MN_ChurchDoor = true }
local CLADMESH = { Cloth = "Linen", CurtainL = "Red", CurtainR = "Red", Bell = "Brass", Clapper = "Iron", Yoke = "OakDark" }
local function kit(name, at, o)
	local m = M:prop(name, at, o)
	local about = K.about(name).meshes
	for _, p in m:GetDescendants() do
		if p:IsA("MeshPart") and string.sub(p.Name, 1, 5) == "Flame" then -- flames are ours, see candles
			p:Destroy()
			continue
		end
		local e = p:IsA("MeshPart") and about[p.Name]
		if e and e.set and (OURS[e.set] or not K.has(e.set .. "_C")) and not (o and o.skin) and (CLADMESH[p.Name] or CLAD[e.set]) then
			p:ClearAllChildren()
			p.TextureID = ""
			finish(p, CLADMESH[p.Name] or CLAD[e.set])
		end
	end
	if o and o.tint then
		for _, p in m:GetDescendants() do
			if p:IsA("SurfaceAppearance") then
				p.Color = Color3.fromRGB(table.unpack(o.tint))
			end
		end
	end
	return m
end
-- dirt, wear, paper: a picture with alpha on an invisible sheet. `at` = its middle, LookVector = away from the wall, tile = studs one picture covers sideways (else one picture for the whole sheet)
local dirt = K.new("Folder", F.Fx, { Name = "Dirt" })
local function stain(picture, at, w, h, o)
	o = o or {}
	local p = M:part(V(w, h, 0.02), at, { 255, 255, 255 }, "SmoothPlastic", o.host or dirt, { Name = "Stain", Transparency = 1, CanCollide = false, CanQuery = false })
	local d = K.new(if o.tile then "Texture" else "Decal", nil, { Name = picture, Face = Enum.NormalId.Front, Texture = K.url("Church_" .. picture), Transparency = o.clear or 0, Color3 = o.color and Color3.fromRGB(table.unpack(o.color)) or Color3.new(1, 1, 1) })
	if o.tile then
		d.StudsPerTileU, d.StudsPerTileV = o.tile, o.high or h
		d.OffsetStudsU = o.shift or 0
	end
	d.Parent = p
	return p
end
local up = 0
local function lying(picture, x, y, z, w, h, o) -- on the floor; h along z, o.yaw turns it. Every sheet a hair higher than the one before
	up = (up + 1) % 9
	return stain(picture, CF(x, y + 0.02 + up * 0.003, z) * A(0, rad(o and o.yaw or 0), 0) * A(math.pi / 2, 0, 0), w, h, o)
end
local function under(x, y, z, w, d, yaw) -- the shadow a thing stands on
	return lying("Blob", x, y, z, w * 1.45, d * 1.45, { yaw = yaw, clear = 0.15 })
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

-- ===== arcade: columns and arches of the church kit; the painted foot goes on round every column
for _, c in L.columns do
	local at = CF(c[1], c[2], c[3])
	local m = kit("ChurchColumn", at, { folder = "Buildings" })
	round(m, at, 2.115, 2.4, 0, 1.02, 0, "Dado")
	round(m, at, 2.14, 0.1, 0, 3.4, 0, "DadoLine")
	under(c[1], 0, c[3], 2.9, 2.9)
end
local R0, R1 = 4.05, 4.8
for _, a in L.arches do
	local at = CF(a[1], a[2], a[3]) * A(0, rad(a[4]), 0)
	if a[5] then
		kit("ChurchArch", at, { folder = "Buildings" })
	else -- blind arch over the big door, outside
		local m, n = thing("Arch", nil, "Buildings"), 11
		for i = 0, n - 1 do
			local t = math.pi * (i + 0.5) / n
			local r = (R0 + R1) / 2
			piece(m, at, V(R1 - R0 + (i % 2) * 0.14, 2 * R1 * math.tan(math.pi / n / 2) - 0.02, 2.1 + (i % 2) * 0.05), CF(math.cos(t) * r, math.sin(t) * r, 0) * A(0, 0, t), "Stone", NO)
		end
	end
end

-- ===== windows: old pale glass in the stone frames of the kit. Left = moon behind it
for _, w in L.windows do
	local at = CF(w[1], w[2], w[3]) * A(0, rad(w[4]), 0)
	local m = kit("ChurchWindow" .. w[5], at, { folder = "Buildings", skin = { MN_ChurchGlass = "Church_Glass" }, name = "Window" })
	local frame, glass = m:FindFirstChild("Frame"), m:FindFirstChild("Glass")
	if frame then
		frame:ClearAllChildren()
		frame.TextureID = ""
		finish(frame, "Stone")
	end
	local a = glass:FindFirstChildOfClass("SurfaceAppearance")
	glass.CastShadow = false
	if a then
		pcall(function()
			a.EmissiveStrength = w[6] and L.glass.moon or L.glass.dark
		end)
		a.Color = w[6] and Color3.fromRGB(238, 238, 236) or Color3.fromRGB(110, 118, 130)
	end
	-- rain that comes in under the sill
	local face = w[1] < 0 and 0.68 or -0.68
	stain("Leak", CFrame.lookAt(V(w[1] + face, w[2] - 3.4, w[3]), V(w[1] + face * 3, w[2] - 3.4, w[3])), 5, 6, { clear = 0.12 })
end

-- ===== pews: they look to the altar. What people left on them
for i, p in L.pews do
	kit("ChurchPew", CF(p[1], p[2], p[3]) * A(0, math.pi, 0), { name = "Pew" .. p[4], pose = if i % 5 == 2 then { Kneeler = 1 } else nil })
	lying("Blob", p[1], 0, p[3], 12.4, 3.4, { clear = 0.25 })
end
for _, b in L.books do
	own("Book", CF(b[1], b[2], b[3]) * A(0, rad(b[4]), 0))
end

-- ===== single things
local MAKE = {}
function MAKE.Altar(m, at)
	kit("ChurchAltar", at, { folder = m })
	for _, x in { -2.6, 2.6 } do
		kit("AltarCandle", at * CF(x, 3.38, 0), { folder = m })
	end
end
function MAKE.SideAltar(m, at) -- a table of stone against the wall, paper flowers in a jug, a shallow round niche in blue
	own("SideAltar", at, m)
	solid(m, at, V(2.6, 3.4, 7), V(0.1, 1.7, 0), "Concrete")
	solid(m, at, V(0.8, 8, 7), V(1.1, 7, 0), "Concrete")
end
function MAKE.CandleStand(m, at) -- three rows, each one step higher
	own("Candles", at, m)
	solid(m, at, V(7.6, 3.4, 3), V(0, 1.7, 0.1), "Metal")
	solid(m, at, V(7.6, 1.6, 1.4), V(0, 4.2, -0.7), "Metal")
end
function MAKE.CoinBox(m, at) -- a stone pillar of its own, the box on its front, over it the lamp on its arm
	piece(m, at, V(2.1, 0.9, 2.1), V(0, 0.45, 0), "Stone")
	piece(m, at, V(1.5, 11.4, 1.5), V(0, 6.6, 0), "Lime")
	piece(m, at, V(1.56, 2.5, 1.56), V(0, 2.15, 0), "Dado", NO)
	piece(m, at, V(1.8, 0.24, 1.8), V(0, 11.9, 0), "Stone", NO)
	piece(m, at, V(2.1, 0.42, 2.1), V(0, 12.23, 0), "Stone", NO)
	kit("CoinBox", at * CF(0, 3.1, 0.76), { folder = m, pose = { Lever = 1 }, flag = "dark_coin" }) -- its lever stands as long as the coin lasts, then it falls back with the clack
	piece(m, at, V(0.12, 3.2, 0.12), V(-0.02, 8.6, 0.84), "Iron", NO) -- its pipe goes on to the lamp
	stain("Soot", at * CF(0, 9.2, 0.77) * A(0, math.pi, 0), 1.46, 4, { host = m, clear = 0.45 })
	under(at.X, 0, at.Z, 2.1, 2.1)
end
function MAKE.CoinLamp(m, at) -- the glowing glass hangs in Lights.Lamp_K1 (goes out with the coin), the dark one stays
	kit("AltarSpot", at, { folder = m, scale = 2.4, name = "Shade" })
	round(m, at * CF(0, -0.85, 0.02) * A(math.pi / 2, 0, 0), 1.5, 0.1, 0, 0, 0, "Iron")
end
function MAKE.Confession(m, at)
	kit("ConfessionBox", at, { folder = m })
	under(at.X, 0, at.Z, 11.4, 4)
end
function MAKE.Organ(m, at)
	own("Harmonium", at, m)
	solid(m, at, V(5, 5.3, 2.2), V(0, 2.65, -1.6))
	solid(m, at, V(2.9, 1.7, 1.1), V(0, 0.85, 1.55))
	under(at.X, 0, at.Z, 5.4, 4.6)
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
function MAKE.FoodShelf(m, at) -- what people leave for people
	own("FoodShelf", at, m)
	round(m, CF(-18.9, 5.97, -13.9), 0.44, 0.62, 0, 0, 0, "Jar").Transparency = 0.7 -- a candle in a jam jar on top
	round(m, CF(-18.9, 5.99, -13.9), 0.36, 0.4, 0, 0, 0, "Wax")
	solid(m, at, V(1.8, 6.2, 6.2), V(0, 3.1, 0))
	under(at.X, 0, at.Z, 2, 6.4)
end
function MAKE.Bucket(m, at) -- the roof leaks here
	own("Bucket", at, m)
	lying("Pool", at.X, 0, at.Z, 4.4, 4, { clear = 0.2 })
	solid(m, at, V(1.4, 1.4, 1.4), V(0, 0.7, 0), "Metal")
end
function MAKE.Ladder(m, at) -- the wall is being limed again
	own("Ladder", at, m)
	solid(m, at, V(2, 6.7, 2.6), V(0, 3.35, -0.3))
	lying("Worn", at.X, 0, at.Z, 5, 5, { clear = 0.1 })
end
function MAKE.Umbrella(m, at)
	own("Umbrella", at, m)
end
function MAKE.Rope(m, at) -- the rope of the bell comes through the gallery, its end is tied up so that nobody trips
	for i, q in { { 0, 11, 0, 0.1, 5.6, 0.05 }, { 0.1, 5.6, 0.05, -0.16, 4.1, 0.3 }, { -0.16, 4.1, 0.3, 0.02, 4.9, 0.42 } } do
		M:bar(at * V(q[1], q[2], q[3]), at * V(q[4], q[5], q[6]), 0.15, { 134, 116, 88 }, "Fabric", m)
	end
	local b = piece(m, at, V(0.4, 0.5, 0.4), V(0.06, 5.2, 0.2), "Linen", NO)
	b.Shape, b.Size, b.Color = Enum.PartType.Ball, V(0.46, 0.46, 0.46), Color3.fromRGB(112, 60, 52)
end
function MAKE.Tree(m, at)
	kit("Sq_TreeOrange", at * CF(0, 0.45, 0), { folder = m })
	for i = 0, 9 do -- ring of stones that do not match
		local t = i * math.pi / 5
		piece(m, at, V(1.6, 0.6 + (i % 3) * 0.08, 0.7), CF(math.cos(t) * 2.5, 0.3, math.sin(t) * 2.5) * A(0, -t + math.pi / 2 + (i % 2) * 0.06, 0), "Stone", {}).Color = Color3.fromRGB(150, 154, 156)
	end
	round(m, at, 4.9, 0.42, 0, 0, 0, "Sand", {}).Color = Color3.fromRGB(52, 44, 38)
	kit("Sq_Litter", at * CF(3.6, 0.03, 2) * A(0, 0.7, 0), { folder = m })
end
function MAKE.Board(m, at) -- under a little roof of its own
	piece(m, at, V(4.9, 3.5, 0.2), V(0, 5, 0.1), "Oak", NO)
	for _, x in { -2.45, 2.45 } do
		piece(m, at, V(0.16, 3.8, 0.4), V(x, 5, 0.2), "OakDark", NO)
	end
	piece(m, at, V(5.4, 0.12, 1.1), CF(0, 6.98, 0.45) * A(rad(16), 0, 0), "OakDark", NO)
	piece(m, at, V(5.06, 0.16, 0.4), V(0, 3.2, 0.2), "OakDark", NO)
end
function MAKE.Bench(m, at)
	kit("Sq_Bench", at, { folder = m })
	under(at.X, at.Y, at.Z, 5.8, 2.3)
end
function MAKE.Folder(m, at)
	local f = kit("It_Folder", at, { folder = m })
	for _, p in f:GetDescendants() do
		if p:IsA("SurfaceAppearance") then
			p.Color = Color3.fromRGB(150, 164, 190) -- a grey one, out of the print shop
		end
	end
end
function MAKE.Phone(m, at) -- hers, face down
	kit("It_Phone", at * CF(0, 0.06, 0) * A(0, 0, math.pi), { folder = m, near = true })
end
function MAKE.Coin(m, at)
	kit("OldCoin", at, { folder = m, near = true })
end
function MAKE.Van(m, at)
	m:Destroy()
	local v = kit("RosaVan", at, { folder = "Moving", name = "Van" })
	solid(v, at, V(6.6, 8.6, 18.4), V(0, 4.5, 0), "Metal") -- closed here: nobody can climb in
	return v
end
for _, t in L.things do
	if t.id then
		continue -- a lamp body: after the lamps
	end
	local at = CF(table.unpack(t.at)) * A(0, rad(t.yaw or 0), 0)
	local m
	if t.kind then
		m = thing(t.name, nil, t.where)
		m = MAKE[t.kind](m, at) or m
		m.WorldPivot = at
	elseif t.kit then
		m = kit(t.kit, at, { name = t.name, folder = t.where or "Props", scale = t.scale, solid = t.solid, pose = t.pose, tint = t.tint })
	else
		m = M:put(t.model, at, { name = t.name, folder = t.where or "Props" })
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

-- ===== candles. Tag Candle = Flames puts a living flame on it; the small bright core is there without it too
local flames = K.new("Folder", F.Fx, { Name = "Flames" })
for _, f in L.flames do
	local p = M:part(V(0.1, 0.27, 0.1), V(f[1], f[2] + 0.13, f[3]), { 255, 208, 134 }, "Neon", flames, { Name = "Flame", CanCollide = false, CanQuery = false })
	K.new("SpecialMesh", p, { MeshType = Enum.MeshType.Sphere })
	local a = K.new("Attachment", p, { Name = "Wick", Position = V(0, -0.13, 0) })
	a:SetAttribute("Size", f[4])
	Tags:AddTag(a, "Candle")
end

-- ===== doors. hinge = pivot. Flag sideDoor opens the small one, the big one is shut for years
for _, d in L.doors do
	local m = thing(d.name, { Kind = "door", Flag = "sideDoor", Open = A(0, rad(d.open), 0), Seconds = 1.3, Sound = "door_open", SoundShut = "door_shut" }, "Moving")
	local at = CF(table.unpack(d.hinge))
	local fine = own("SideDoor", at, m)
	for _, p in fine:GetChildren() do
		p.Parent = m
	end
	fine:Destroy()
	piece(m, at, V(d.wide - 0.03, d.high, 0.3), V(-d.wide / 2, d.high / 2 + 0.03, 0), "Oak", { Transparency = 1, Name = "Leaf" }):SetAttribute("Surface", true)
	m.WorldPivot = at
	local f = thing("SideDoorFrame", nil, "Buildings")
	local mid = at * CF(-d.wide / 2, 0, 0)
	own("SideFrame", mid, f)
	for _, s in { -1, 1 } do
		solid(f, mid, V(0.5, d.high + 0.4, 1.3), V(s * (d.wide / 2 + 0.25), d.high / 2 + 0.2, 0.35), "Concrete")
	end
end
do
	local at = CF(-4.4, 0, 0.65)
	local m = kit("ChurchDoor", at, { name = "BigDoor", folder = "Buildings" })
	for _, p in m:GetDescendants() do
		for _, a in { "Flag", "Kind", "Open" } do
			p:SetAttribute(a, nil)
		end
	end
	piece(m, at, V(7.8, 0.42, 0.24), V(0, 4.2, -0.62), "Beam", NO) -- the bar across it, inside
	for _, x in { -3.2, 3.2 } do
		piece(m, at, V(0.3, 0.7, 0.4), V(x, 4.15, -0.62), "Iron", NO)
	end
	solid(m, at, V(7.6, 10.4, 0.6), V(0, 5.2, 0))
end
do -- the bell over the front, its gable stands on the wall
	local at = CF(-4.4, 41, 0.65)
	kit("BellGable", at, { folder = "Buildings", solid = false })
	kit("ChurchBell", at * CF(0, 5.35, 0), { folder = "Buildings", scale = 0.95, solid = false })
end

-- ===== wear, damp, paper
for _, d in L.dirt do
	if d.lie then
		lying(d.pic, d.at[1], d.at[2], d.at[3], d.w, d.h, d)
	else
		local at = V(table.unpack(d.at))
		stain(d.pic, CFrame.lookAt(at, at + V(table.unpack(d.face))) * A(0, 0, rad(d.tilt or 0)), d.w, d.h, d)
	end
end
for _, p in L.papers do -- field of the picture (4 x 3), the sheet stands off the wall by its thickness
	local at = V(table.unpack(p.at))
	local s = M:part(V(p.w, p.w, 0.02), CFrame.lookAt(at, at + V(table.unpack(p.face))) * A(0, 0, rad(p.tilt or 0)), { 255, 255, 255 }, "SmoothPlastic", dirt, { Name = "Paper", Transparency = 1, CanCollide = false, CanQuery = false })
	K.new("Texture", s, { Name = "Papers", Face = Enum.NormalId.Front, Texture = K.url("Church_Papers"), StudsPerTileU = p.w * 4, StudsPerTileV = p.w * 3, OffsetStudsU = p.w * (p.n % 4), OffsetStudsV = p.w * math.floor(p.n / 4) })
end
for _, b in L.bits do
	own("Bits", CF(b[1], b[2], b[3]) * A(0, rad(b[4]), 0))
end
for _, c in L.cables do -- every light here was put in later: the wire runs over the lime
	for i = 1, #c.at - 1 do
		M:bar(V(table.unpack(c.at[i])), V(table.unpack(c.at[i + 1])), c.thick, c.color, "SmoothPlastic", "Props")
	end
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
do
	local bulb = F.Props.CoinLamp:FindFirstChild("Bulb", true)
	local dark = bulb:Clone()
	dark.Name, dark.Material, dark.Color, dark.Size = "DarkBulb", Enum.Material.SmoothPlastic, Color3.fromRGB(74, 71, 64), bulb.Size * 0.94
	dark.Parent = bulb.Parent
	bulb.Name, bulb.Color, bulb.Parent = "Glass", Color3.fromRGB(255, 232, 196), F.Lights.Lamp_K1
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
		beam("M1_Stream", { 168, 180, 200 }, 0.74, b.wide, b.wide, { TextureMode = Enum.TextureMode.Wrap, TextureLength = 7, TextureSpeed = -0.16, Segments = 4 })
		beam("M1_Stream", { 140, 152, 176 }, 0.84, b.wide, b.wide, { TextureMode = Enum.TextureMode.Wrap, TextureLength = 12, TextureSpeed = -0.07, Segments = 4 })
	elseif b.kind == "rainglass" then
		local c = b.moon and { 176, 188, 206 } or { 92, 100, 112 }
		beam("M1_Stream", c, 0.7, b.wide, b.wide, { TextureMode = Enum.TextureMode.Wrap, TextureLength = 8, TextureSpeed = 0.12 })
	else
		beam("M1_Cone", { 158, 172, 200 }, 0.92, b.w0, b.w1, { FaceCamera = true, Segments = 8 })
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
