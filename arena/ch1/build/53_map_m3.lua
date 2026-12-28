-- Map_M3: the poor quarter above the square, Sunday 11:45 (Mission 3). All measures: arena/ch1/maps/Map_M3/layout.json, written by layout.py beside it (change them THERE).
-- You stand on LAUNDRY and look to -z over the square, the roofs run to +z, east = +x. The way over the roofs is marked by boards of worn wood (Lip), not by words.
local V, CF = Vector3.new, CFrame.new
local L = K.data("layout.json")
local M = K.map("Map_M3")
local F = M.F
for _, n in { "Moving", "Marks", "Areas", "Uses" } do
	F[n] = K.new("Folder", M.map, { Name = n })
end

-- ===== the one place where surfaces are named: { Material, MaterialVariant, colour }
local LOOK = {
	Street = { "Asphalt", "", { 150, 148, 144 } }, Slab = { "Concrete", "", { 206, 200, 188 } }, Dirt = { "Sand", "", { 176, 164, 146 } },
	RoofTar = { "Concrete", "", { 158, 158, 156 } }, RoofClay = { "Slate", "", { 168, 132, 116 } }, RoofTin = { "DiamondPlate", "", { 168, 178, 182 } },
	LimeWhite = { "Concrete", "", { 232, 228, 216 } }, LimeBlue = { "Concrete", "", { 158, 190, 194 } }, LimePink = { "Concrete", "", { 214, 178, 166 } }, Brick = { "Concrete", "", { 184, 160, 144 } },
	Trim = { "Concrete", "", { 204, 200, 190 } }, Concrete = { "Concrete", "", { 178, 176, 170 } }, ConcreteRaw = { "Concrete", "", { 190, 190, 186 } }, BlockRaw = { "Concrete", "", { 168, 166, 162 } },
	Wood = { "Wood", "", { 176, 156, 132 } }, Plank = { "Wood", "", { 206, 178, 140 } }, Metal = { "Metal", "", { 146, 150, 152 } }, Cable = { "Metal", "", { 52, 54, 58 } }, Bell = { "Metal", "", { 150, 124, 74 } },
	Grate = { "DiamondPlate", "", { 122, 128, 130 } }, Paper = { "SmoothPlastic", "", { 232, 226, 208 } },
	Plastic = { "SmoothPlastic", "", { 92, 106, 116 } }, CaseDark = { "SmoothPlastic", "", { 44, 48, 50 } }, PaintGreen = { "SmoothPlastic", "", { 84, 120, 104 } }, Leaf = { "Grass", "", { 104, 128, 78 } },
	Sheet = { "Fabric", "", { 244, 244, 240 } }, Cloth = { "Fabric", "", { 196, 186, 164 } }, ClothRed = { "Fabric", "", { 172, 62, 52 } }, CapRed = { "Fabric", "", { 186, 44, 38 } }, Yellow = { "Fabric", "", { 238, 192, 62 } }, Rope = { "Fabric", "", { 168, 148, 112 } },
}
local function look(name)
	return LOOK[name] or error("Map_M3: no look " .. tostring(name))
end
local OFF = { CanCollide = false, CanQuery = false }

-- ===== boxes, bars, stairs, the slope of the tin roof
for _, b in L.blocks do
	local p = M:box(b.x0, b.x1, b.y0, b.y1, b.z0, b.z1, look(b.look), b.folder, b.name, if b.solid == false then OFF else nil)
	p.CastShadow = p.Size.Magnitude > 3 and p.Name ~= "Street"
	p:SetAttribute("Look", b.look)
	if b.cloth then
		p:SetAttribute("Cloth", true) -- hangs on a line: the look moves it in the wind
	elseif b.bell then
		p:SetAttribute("Bell", true)
	end
end
for _, b in L.bars do
	local p = M:bar(V(table.unpack(b[1])), V(table.unpack(b[2])), b[3], look(b[4])[3], look(b[4])[1], "Props", { CanCollide = b[5], CanQuery = b[5] })
	p.Name = if b[4] == "Cable" then "Cable" else "Bar"
	p:SetAttribute("Look", b[4])
end
for _, s in L.stairs do
	M:stairs(s.x0, s.x1, s.zLow, s.zHigh, s.y0, s.y1, s.steps, LOOK.Concrete)
end
for _, f in L.flights do -- the iron stairs from a ledge up to the next roof, along x or z: steps to look at, an invisible ramp to walk on. solid = stone steps down to the floor (inside the house)
	local name = f.look or "Grate"
	local n = math.max(3, math.floor((f.y1 - f.y0) / 0.7 + 0.5))
	for i = 1, n do
		local a, b, y = f.low + (f.high - f.low) * (i - 1) / n, f.low + (f.high - f.low) * i / n, f.y0 + (f.y1 - f.y0) * i / n
		local lo, hi = math.min(a, b), math.max(a, b)
		local under = if f.solid then f.y0 else y - 0.25
		local p = if f.axis == "x" then M:box(lo, hi, under, y, f.a, f.b, look(name), "Ground", "LedgeStep", OFF) else M:box(f.a, f.b, under, y, lo, hi, look(name), "Ground", "LedgeStep", OFF)
		p:SetAttribute("Look", name)
	end
	local mid, up = (f.a + f.b) / 2, if f.high > f.low then 1 else -1
	local at = if f.axis == "x" then V((f.low + f.high) / 2, (f.y0 + f.y1) / 2, mid) else V(mid, (f.y0 + f.y1) / 2, (f.low + f.high) / 2)
	local w = K.new("WedgePart", nil, { Name = "Ramp", Anchored = true, Transparency = 1, Material = Enum.Material.Metal, CanTouch = false, CastShadow = false })
	w.Size = V(f.b - f.a, f.y1 - f.y0, math.abs(f.high - f.low))
	w.CFrame = CFrame.lookAt(at, at - (if f.axis == "x" then V(up, 0, 0) else V(0, 0, up))) -- a wedge is high at its back (+z)
	w.Parent = F.Ground
end
for _, w in L.wedges do -- rises towards z1, with back = true towards z0
	local d = look(w.look)
	local p = K.new("WedgePart", nil, { Name = w.name, Anchored = true, CanTouch = false, CastShadow = true, Material = Enum.Material[d[1]], Color = Color3.fromRGB(table.unpack(d[3])) })
	p.Size, p.CFrame = V(w.x1 - w.x0, w.y1 - w.y0, w.z1 - w.z0), CF((w.x0 + w.x1) / 2, (w.y0 + w.y1) / 2, (w.z0 + w.z1) / 2) * CFrame.Angles(0, if w.back then math.pi else 0, 0)
	p:SetAttribute("Look", w.look)
	p.Parent = F.Ground
end
for _, w in L.walls do
	M:wall(table.unpack(w))
end

-- ===== what moves with a flag (Props, Maps)
for _, t in L.things do
	local m = K.new("Model", F.Moving, { Name = t.name })
	m:SetAttribute("Kind", t.kind)
	for k, v in t.attr do
		if k == "Tip" then -- a flap: turns around the x of its pivot, degrees
			m:SetAttribute("Open", CFrame.Angles(math.rad(v), 0, 0))
		else
			m:SetAttribute(k, v)
		end
	end
	local p = M:box(t.b[1], t.b[2], t.b[3], t.b[4], t.b[5], t.b[6], look(t.look), m, "Leaf")
	p:SetAttribute("Look", t.look)
	m.WorldPivot = if t.pivot then CF(table.unpack(t.pivot)) else p.CFrame
	if t.ajar then -- stands open in the map, its flag shuts it
		m:PivotTo(m.WorldPivot * CFrame.Angles(0, math.rad(t.ajar), 0))
	end
end

-- ===== marks (lower side = ground, looks along -Z), cameras, areas, uses
for _, m in L.marks do
	local at = V(table.unpack(m.at))
	local p = M:part(V(1, 0.4, 1), CF(at), { 255, 200, 60 }, "SmoothPlastic", "Marks", { Name = m.name, Transparency = 1, CanCollide = false, CanQuery = false })
	if m.aim then
		p.CFrame = CFrame.lookAt(at, V(table.unpack(m.aim)))
	else
		at += V(0, 0.2, 0)
		p.CFrame = CFrame.lookAt(at, V(m.look[1], at.Y, m.look[2]))
	end
	for k, v in m.attr do
		p:SetAttribute(k, v)
	end
end
for _, a in L.areas do
	local b = a.b
	M:part(V(b[2] - b[1], b[4] - b[3], b[6] - b[5]), V((b[1] + b[2]) / 2, (b[3] + b[4]) / 2, (b[5] + b[6]) / 2), { 80, 200, 120 }, "SmoothPlastic", "Areas", { Name = a.name, Transparency = 1, CanCollide = false, CanQuery = false })
end
for _, u in L.uses do
	local p = M:part(V(0.4, 0.4, 0.4), V(table.unpack(u.at)), { 230, 90, 60 }, "SmoothPlastic", "Uses", { Name = u.name, Transparency = 1, CanCollide = false, CanQuery = false })
	for k, v in u.attr do
		p:SetAttribute(k, v)
	end
end

local s = L.start
M:start(V(s.at[1], s.at[2] + 0.1, s.at[3]), V(s.look[1], s.at[2], s.look[2]))

-- ===== first simple daylight: high noon sun, blue shade, clean air after the rain
local C = Color3.fromRGB
M:look({
	ClockTime = 11.75, Latitude = 28, Brightness = 2.6, Ambient = C(112, 110, 108), OutdoorAmbient = C(150, 148, 146), EnvDiffuse = 0.35, EnvSpecular = 0.6, Exposure = 0, ShiftTop = C(255, 240, 214),
	AtmoDensity = 0.24, AtmoOffset = 0.1, AtmoHaze = 1.1, AtmoColor = C(212, 216, 220), AtmoDecay = C(150, 160, 172),
	CCContrast = 0.04, CCSaturation = 0.04, CCBrightness = 0, CCTint = C(255, 252, 246), BloomIntensity = 0.2, BloomSize = 18, BloomThreshold = 1.5,
})
M:done()
