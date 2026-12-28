-- Map_M6: Vargo's mansion on the hill, night, storm (Mission 6). All numbers: data/m6_layout.json, made by maps/Map_M6/layout.py (names, ways, marks: maps/Map_M6/README.md)
-- The player goes from the hill (z +) to the house (z -). West = x -. Garden and hall y 0, upper floor 12, cellar -12, roof 25, hill 30.
local V, CF = Vector3.new, CFrame.new
local L = K.data("m6_layout.json")
local M = K.map("Map_M6")
local F = M.F
for _, n in { "Moving", "Marks", "Areas", "Uses", "Paths" } do
	F[n] = K.new("Folder", M.map, { Name = n })
end

local LOOK = { -- { material, variant, colour }
	earth = { "Ground", "", { 110, 106, 96 } }, mud = { "Mud", "", { 122, 114, 102 } }, grass = { "Grass", "", { 104, 122, 104 } }, lawn = { "Grass", "", { 112, 134, 108 } }, gravel = { "Pebble", "", { 128, 126, 120 } },
	rock = { "Rock", "", { 86, 88, 90 } }, stone = { "Limestone", "", { 138, 136, 130 } }, ditch = { "Concrete", "M1_ConcreteWet", { 190, 194, 198 } }, road = { "Asphalt", "M1_AsphaltWet", { 255, 255, 255 } }, log = { "Wood", "", { 92, 74, 58 } },
	hedge = { "LeafyGrass", "", { 92, 120, 88 } }, lime = { "Plaster", "", { 176, 172, 160 } }, peeled = { "Plaster", "", { 138, 138, 130 } }, wallpaper = { "Plaster", "", { 126, 138, 132 } }, tilewall = { "Plaster", "", { 168, 176, 172 } },
	stonefloor = { "Slate", "", { 110, 110, 108 } }, claytile = { "Slate", "", { 132, 110, 98 } }, check = { "Marble", "", { 176, 176, 172 } }, marble = { "Marble", "", { 206, 204, 198 } }, boards = { "WoodPlanks", "", { 104, 82, 66 } },
	carpet = { "Fabric", "", { 92, 46, 50 } }, concrete = { "Concrete", "M1_ConcreteDry", { 255, 255, 255 } }, roof = { "Slate", "", { 84, 86, 90 } }, tiles = { "Slate", "", { 120, 92, 82 } }, iron = { "Metal", "", { 50, 53, 57 } }, glass = { "Glass", "", { 150, 176, 196 } }, bar = { "Wood", "", { 96, 88, 78 } },
}
local BODY = { -- colours of the plain bodies that keep the place of a finished model
	wood = { "Wood", 140, 116, 94 }, bark = { "Wood", 74, 62, 54 }, van = { "Metal", 176, 178, 178 }, case = { "Plastic", 52, 56, 54 }, iron = { "Metal", 104, 108, 112 }, stone = { "Limestone", 150, 148, 142 }, hedge = { "LeafyGrass", 58, 78, 56 },
	cloth = { "Fabric", 118, 122, 116 }, white = { "SmoothPlastic", 188, 188, 180 }, leather = { "Leather", 82, 56, 46 }, hat = { "Fabric", 214, 204, 180 }, curtain = { "Fabric", 70, 84, 82 },
}
local OFF = { CanCollide = false, CanQuery = false }
local function attrs(p, t)
	for k, v in t or {} do
		p:SetAttribute(k, v)
	end
	return p
end

-- ===== floors, walls, hedges
for _, b in L.boxes do
	local r = b.b
	local p = M:box(r[1], r[2], r[3], r[4], r[5], r[6], LOOK[b.look], b.f or "Ground", b.n, b.solid == false and OFF or nil)
	p.Material = Enum.Material[LOOK[b.look][1]]
	if b.noise then
		p:SetAttribute("Noise", b.noise)
	end
	if b.look == "glass" then -- a closed window: feet and shoulders stop, light goes through
		p.Transparency, p.CanCollide, p.CanQuery = 0.7, true, false
	elseif b.shadow or b.f == "Buildings" or p.Size.Magnitude > 20 then
		p.CastShadow = true
	end
end

-- ===== slopes and stairs: the ramp carries the feet, the steps are to look at
local TURN = { ["+z"] = 0, ["-z"] = 180, ["+x"] = 90, ["-x"] = -90 }
for _, w in L.wedges do
	local r = w.b
	local long = string.sub(w.up, 2) == "x"
	local size = if long then V(r[6] - r[5], r[4] - r[3], r[2] - r[1]) else V(r[2] - r[1], r[4] - r[3], r[6] - r[5])
	local p = K.new("WedgePart", nil, { Name = w.n, Anchored = true, CanTouch = false, CastShadow = not w.hidden, Size = size, Transparency = if w.hidden then 1 else 0, Material = Enum.Material[LOOK[w.look][1]], Color = Color3.fromRGB(table.unpack(LOOK[w.look][3])) })
	p.CFrame = CF((r[1] + r[2]) / 2, (r[3] + r[4]) / 2, (r[5] + r[6]) / 2) * CFrame.Angles(0, math.rad(TURN[w.up]), 0)
	if w.hidden then
		p:SetAttribute("Surface", true)
	end
	if w.noise then
		p:SetAttribute("Noise", w.noise)
	end
	p.Parent = F.Ground
end
for _, s in L.steps do
	local r, n = s.b, s.count
	local long, up = string.sub(s.up, 2) == "x", string.sub(s.up, 1, 1) == "+"
	local a, z = if long then r[1] else r[5], if long then r[2] else r[6]
	for i = 0, n - 1 do
		local k = if up then i else n - 1 - i
		local from, to = a + (z - a) * k / n, a + (z - a) * (k + 1) / n
		local top = r[3] + (r[4] - r[3]) * (i + 1) / n
		local low = math.max(r[3] - 0.01, top - 2)
		local p = if long then M:box(from, to, low, top, r[5], r[6], LOOK[s.look], "Ground", "Step", OFF) else M:box(r[1], r[2], low, top, from, to, LOOK[s.look], "Ground", "Step", OFF)
		p.CastShadow = true
	end
end

-- ===== things: exact places for finished models. A model that is there stands there, else a plain body of its size
local function crown(p) -- a pine: three dark layers
	local at, s = V(table.unpack(p.at)), p.scale or 1
	for i, d in { { 8, 13 }, { 14, 10 }, { 19.5, 6.5 } } do
		local c = M:part(V(d[2], 5.4, d[2]) * s, CF(at + V(0, d[1] * s, 0)) * CFrame.Angles(0, i * 0.7, 0), { 38 + i * 4, 52 + i * 4, 46 + i * 3 }, "LeafyGrass", "Props", OFF)
		c.Name, c.CastShadow = "Pine", true
	end
end
for _, p in L.props do
	local cf = CF(table.unpack(p.at)) * CFrame.Angles(0, math.rad(p.yaw), 0)
	if p.ghost then
		continue
	end
	local c = BODY[p.col]
	local s = V(table.unpack(p.size))
	local b = M:part(s, cf * CF(0, s.Y / 2, 0), { c[2], c[3], c[4] }, c[1], "Props", { Name = p.model, CanCollide = p.solid, CanQuery = p.solid, CastShadow = s.Y > 2 })
	b:SetAttribute("Place", p.model)
	if p.id then
		b:SetAttribute("Id", p.id)
	end
	if p.crown then
		crown(p)
	end
end

-- ===== where he can not go
for _, w in L.walls do
	local r = w.b
	local p = M:wall(r[1], r[2], r[3], r[4], r[5], r[6])
	if w.flag then
		attrs(p, { Flag = w.flag, On = "open" })
	end
end

-- ===== what moves
for _, m in L.moving do
	local o = K.new("Model", F.Moving, { Name = m.n })
	for _, q in m.parts do
		local p = M:part(V(table.unpack(q.size)), V(table.unpack(q.at)), q.col, q.mat, o, { Name = q.n, CanCollide = q.solid ~= false and m.attr.Kind ~= "dark", CanQuery = q.solid ~= false and m.attr.Kind ~= "dark", Transparency = q.tr or 0 })
		p.CastShadow = m.attr.Kind == "door"
	end
	o.WorldPivot = CF(table.unpack(m.pivot))
	local a = table.clone(m.attr)
	if a.Tilt then
		a.Open = CFrame.Angles(math.rad(a.Tilt[1]), math.rad(a.Tilt[2]), math.rad(a.Tilt[3]))
		a.Tilt, a.Angle = nil, nil
	end
	attrs(o, a)
	if m.model then
		o:SetAttribute("Place", m.model)
	end
end

-- ===== lamps. zone "house" dies at the main switch, "battery" burns when its flag is set, "sky" always
for _, l in L.lamps do
	local h = M:lamp(l.id, l.pos, l.color, l.brightness, l.range, l.angle, if l.aim then V(table.unpack(l.aim)) else nil, l.zone, l.flicker, l.shadow)
	local light = h:FindFirstChildWhichIsA("Light", true)
	if l.flag then
		light:SetAttribute("Flag", l.flag)
		light.Enabled = false
	end
	if l.kind ~= "moon" then
		M:part(V(0.5, 0.35, 0.5), V(table.unpack(l.pos)) + V(0, 0.2, 0), l.color, if l.flag then "Glass" else "Neon", h, { Name = "Glass", CanCollide = false, CanQuery = false })
	end
end

-- ===== marks, areas, uses, ways of cars: invisible
local function hint(size, cf, folder, name, attr)
	return attrs(M:part(size, cf, { 255, 200, 60 }, "SmoothPlastic", folder, { Name = name, Transparency = 1, CanCollide = false, CanQuery = false }), attr)
end
for _, m in L.marks do
	local x, y, z = table.unpack(m.at)
	hint(V(1, 0.4, 1), CFrame.lookAt(V(x, y + 0.2, z), V(m.look[1], y + 0.2, m.look[2])), "Marks", m.n, m.attr)
end
for _, a in L.areas do
	local r = a.b
	hint(V(r[2] - r[1], r[4] - r[3], r[6] - r[5]), CF((r[1] + r[2]) / 2, (r[3] + r[4]) / 2, (r[5] + r[6]) / 2), "Areas", a.n, a.attr)
end
for _, u in L.uses do
	hint(V(0.4, 0.4, 0.4), CF(table.unpack(u.at)), "Uses", u.n, u.attr)
end
for _, p in L.paths do
	local f = attrs(K.new("Folder", F.Paths, { Name = p.n }), p.attr)
	for i, at in p.points do
		hint(V(1, 0.4, 1), CF(at[1], at[2] + 0.2, at[3]), f, tostring(i))
	end
end

local s = L.start
M:start(V(s[1], s[2], s[3]), V(s[4], s[5], s[6]))
M:sky("M1_SkySide", "M1_SkyUp", "M1_SkyDown")
local C = Color3.fromRGB
M:look({ -- storm: cold and blue, but a phone must still show where the wall ends and the door begins
	ClockTime = 10, Latitude = 75, Brightness = 0.9, Ambient = C(104, 116, 140), OutdoorAmbient = C(112, 126, 154), EnvDiffuse = 0.2, EnvSpecular = 1, Exposure = 0.25, ShiftTop = C(196, 212, 255),
	AtmoDensity = 0.27, AtmoOffset = 0, AtmoHaze = 1.5, AtmoColor = C(58, 70, 92), AtmoDecay = C(40, 48, 66),
	CCContrast = 0.04, CCSaturation = -0.05, CCBrightness = 0.01, CCTint = C(248, 251, 255),
	BloomIntensity = 0.5, BloomSize = 20, BloomThreshold = 1.1,
})
M:done()
