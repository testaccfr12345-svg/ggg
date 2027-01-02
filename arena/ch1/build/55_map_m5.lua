-- Map_M5: the old print shop, Vargo's money house (Mission 5). Every number stands in maps/Map_M5/layout.py -> layout.json, names and flags in maps/Map_M5/README.md
-- x+ is RIGHT when you stand in the yard and look at the house (-z). Yard y 0, rooms and front street y 6, roof y 18.
local V, CF = Vector3.new, CFrame.new
local L = K.data("layout.json")
local M = K.map("Map_M5")
for _, n in { "Moving", "Marks", "Areas", "Uses", "Paths" } do
	M.F[n] = K.new("Folder", M.map, { Name = n })
end
local F = M.F
local NO = { CanCollide = false, CanQuery = false }

local LOOK = { -- material, our picture for it, colour
	Asphalt = { "Asphalt", "M1_AsphaltWet", { 210, 212, 216 } }, Slab = { "Concrete", "M1_SlabWet" }, Concrete = { "Concrete", "M4_Floor", { 225, 225, 222 } }, Dark = { "Concrete", "M1_ConcreteDry", { 120, 124, 130 } },
	White = { "Concrete", "M3_PlasterLime", { 236, 236, 232 } }, Plaster = { "Concrete", "M3_PlasterBroken", { 232, 228, 214 } }, Brick = { "Brick", "M1_BrickGrey" }, Trim = { "Concrete", "M1_ConcreteDry", { 200, 202, 204 } },
	Lino = { "Slate", "Church_Tiles", { 196, 196, 186 } }, Tile = { "Slate", "Church_Floor", { 186, 186, 180 } }, Boards = { "WoodPlanks", "Church_Boards", { 186, 176, 166 } }, Roof = { "Concrete", "M1_ConcreteWet", { 74, 78, 84 } },
	Wood = { "Wood", "HitWood", { 124, 106, 88 } }, Metal = { "Metal", "HitMetal", { 104, 112, 118 } }, Black = { "SmoothPlastic", "", { 38, 40, 44 } }, Paper = { "Cardboard", "HitCardboard", { 188, 186, 176 } }, Paint = { "Concrete", "M3_PlasterLime", { 255, 255, 250 } },
	Plastic = { "SmoothPlastic", "", { 206, 214, 218 } }, Glass = { "Glass", "", { 150, 170, 184 } }, Lit = { "Neon", "", { 128, 120, 98 } }, Lamp = { "Neon", "", { 255, 236, 196 } }, Alarm = { "Neon", "", { 255, 60, 44 } }, Red = { "SmoothPlastic", "", { 150, 40, 34 } },
	Bag = { "Fabric", "HitFabric", { 70, 74, 62 } }, Sign = { "SmoothPlastic", "", { 196, 200, 190 } },
}
local function vec(t)
	return V(t[1], t[2], t[3])
end
local function dress(p, look)
	local l = LOOK[look]
	p.Material, p.MaterialVariant, p.Color = Enum.Material[l[1]], l[2], Color3.fromRGB(table.unpack(l[3] or { 255, 255, 255 }))
end
local function attributes(x, t)
	for k, v in t do
		x:SetAttribute(k, if type(v) == "table" then vec(v) else v)
	end
end

-- finished models on the grey boxes: the box stays (hidden) for walking, bullets and eyes
local FIXED = { PressOld = { -5, 6, -44 }, Skylight = { -8, 18, -12 }, NameWall = { -3.6, 7.2, 1 }, MainSwitch = { 7, 10.2, -25 }, CameraBox = { -22, 10.2, -25.8 }, WallPhone = { 4, 10.3, -70 }, CalendarFriday = { 1.3, 10.7, -62 }, ShopFrontWhite = { -11, 6.35, -79 }, LampPress = { 8, 24.7, -43 } }
local placed = {} -- names placed once at their fixed point
-- ===== things no set has: built of parts inside their grey box (look only, the box stays for walking and bullets)
local function piece(parent, size, at, col, mat, var, shape)
	local p = M:part(size, if typeof(at) == "CFrame" then at else CF(at), col, mat, parent, { Name = "Dress", CanCollide = false, CanQuery = false, MaterialVariant = var or "" })
	p.CastShadow = size.Magnitude > 4 and math.min(size.X, size.Y, size.Z) > 0.3
	if shape then
		p.Shape = Enum.PartType[shape]
	end
	return p
end
local STEEL, RUST, BLACK = { 98, 106, 112 }, { 112, 82, 62 }, { 34, 34, 36 }
local MAKE = {}
local function container(parent, lo, hi, col) -- a bin or a skip: ribs, rim, lids, wheels
	local size, mid = hi - lo, (lo + hi) / 2
	local long = if size.X >= size.Z then V(1, 0, 0) else V(0, 0, 1)
	local side = V(long.Z, 0, long.X)
	local L2, W = size:Dot(long), size:Dot(side)
	local function at(a, y, b)
		return V(mid.X, lo.Y + y, mid.Z) + long * a + side * b
	end
	local function dim(a, y, b)
		return long * a + V(0, y, 0) + side * b
	end
	local H = size.Y
	piece(parent, dim(L2 - 0.5, H - 0.9, W - 0.4), at(0, (H - 0.9) / 2 + 0.45, 0), col, "Metal", "HitMetal")
	piece(parent, dim(L2, 0.22, W), at(0, H - 0.45, 0), STEEL, "Metal", "HitMetal")
	piece(parent, dim(L2 - 0.3, 0.3, W - 0.2), at(0, 0.55, 0), RUST, "CorrodedMetal")
	for i = -2, 2 do
		for _, b in { -1, 1 } do
			piece(parent, dim(0.22, H - 1.3, 0.14), at(i * (L2 - 1) / 4.4, H / 2, b * (W / 2 - 0.14)), col, "Metal", "HitMetal")
		end
	end
	for _, a in { -1, 1 } do
		piece(parent, dim(L2 / 2 - 0.15, 0.18, W), CF(at(a * L2 / 4, H - 0.18, 0)), { 44, 48, 52 }, "Plastic")
		for _, b in { -1, 1 } do
			piece(parent, dim(0.55, 0.55, 0.3), at(a * (L2 / 2 - 0.7), 0.28, b * (W / 2 - 0.4)), BLACK, "Rubber")
		end
	end
end
function MAKE.Dumpster(parent, lo, hi)
	container(parent, lo, hi, { 62, 92, 84 })
end
function MAKE.Skip(parent, lo, hi)
	local size, mid = hi - lo, (lo + hi) / 2
	local H, col = size.Y, { 156, 118, 52 }
	piece(parent, V(size.X - 2.4, H - 0.6, size.Z), V(mid.X, lo.Y + (H - 0.6) / 2, mid.Z), col, "CorrodedMetal")
	for _, a in { -1, 1 } do -- the slanted ends
		local w = K.new("WedgePart", parent, { Name = "Dress", Anchored = true, CanCollide = false, CanQuery = false, CanTouch = false, Material = Enum.Material.CorrodedMetal, Color = Color3.fromRGB(table.unpack(col)) })
		w.Size = V(size.Z, H - 0.6, 1.2)
		w.CFrame = CF(mid.X + a * (size.X / 2 - 0.6), lo.Y + (H - 0.6) / 2, mid.Z) * CFrame.Angles(0, math.rad(-90 * a), 0) * CFrame.Angles(0, 0, math.pi)
	end
	for _, b in { -1, 1 } do
		piece(parent, V(size.X, 0.25, 0.25), V(mid.X, hi.Y - 0.55, mid.Z + b * size.Z / 2), RUST, "Metal", "HitMetal")
		for i = -1, 1 do
			piece(parent, V(0.25, H - 0.9, 0.16), V(mid.X + i * 1.9, lo.Y + H / 2 - 0.3, mid.Z + b * (size.Z / 2 + 0.05)), RUST, "Metal", "HitMetal")
		end
	end
	for i, r in { { -2.2, 0.6, 24, 2.6, 0.3 }, { 0.4, -0.5, -38, 3, 0.25 }, { 1.6, 0.8, 70, 1.8, 0.7 }, { -0.8, -0.9, 8, 1.4, 0.9 }, { 2.4, -0.7, 130, 2.2, 0.2 } } do -- rubble
		piece(parent, V(r[4], r[5], 0.9), CF(mid.X + r[1], hi.Y - 0.55 + r[5] / 2, mid.Z + r[2]) * CFrame.Angles(math.rad(i * 5 - 14), math.rad(r[3]), math.rad(12 - i * 4)), if i % 2 == 0 then { 150, 132, 108 } else { 168, 170, 168 }, if i % 2 == 0 then "Wood" else "Concrete", if i % 2 == 0 then "HitWood" else "M1_ConcreteDry")
	end
end
function MAKE.WasteBales(parent, lo, hi)
	local size = hi - lo
	local w = size.X / 2
	for i, b in { { 0, 0 }, { 1, 0 }, { 0.5, 1 } } do
		local at = V(lo.X + w * (b[1] + 0.5), lo.Y + size.Y / 2 * (b[2] + 0.5), (lo.Z + hi.Z) / 2)
		local turn = CF(at) * CFrame.Angles(0, math.rad(i * 3 - 6), 0)
		piece(parent, V(w - 0.12, size.Y / 2 - 0.06, size.Z - 0.2), turn, { 172 - i * 9, 164 - i * 9, 144 - i * 9 }, "Cardboard", "HitCardboard")
		for _, a in { -0.28, 0.28 } do
			piece(parent, V(0.1, size.Y / 2, size.Z - 0.12), turn * CF(a * w, 0, 0), BLACK, "Metal")
		end
	end
end
function MAKE.YardGate(parent, lo, hi) -- a sheet iron wing, standing open
	local size, mid = hi - lo, (lo + hi) / 2
	piece(parent, V(0.14, size.Y - 0.8, size.Z - 0.2), mid, { 70, 88, 86 }, "CorrodedMetal")
	for _, y in { 0.45, size.Y * 0.5, size.Y - 0.35 } do
		piece(parent, V(0.34, 0.3, size.Z), V(mid.X, lo.Y + y, mid.Z), BLACK, "Metal", "HitMetal")
	end
	for i = 0, 6 do
		local z = lo.Z + 0.12 + (size.Z - 0.24) * i / 6
		piece(parent, V(0.24, size.Y - 0.1, 0.16), V(mid.X, mid.Y, z), BLACK, "Metal", "HitMetal")
		piece(parent, V(0.3, 0.5, 0.3), V(mid.X, hi.Y + 0.1, z), STEEL, "Metal", "HitMetal")
	end
end
function MAKE.Chimney(parent, lo, hi)
	local size, mid = hi - lo, (lo + hi) / 2
	piece(parent, V(size.X, size.Y - 0.9, size.Z), V(mid.X, lo.Y + (size.Y - 0.9) / 2, mid.Z), { 176, 160, 150 }, "Brick", "M1_BrickGrey")
	piece(parent, V(size.X + 0.5, 0.35, size.Z + 0.5), V(mid.X, hi.Y - 0.75, mid.Z), { 190, 190, 186 }, "Concrete", "M1_ConcreteDry")
	for _, a in { -0.7, 0.7 } do
		piece(parent, V(0.9, 0.9, 0.9), CF(mid.X + a, hi.Y - 0.15, mid.Z) * CFrame.Angles(0, 0, math.pi / 2), { 132, 82, 64 }, "Concrete", "M1_ConcreteDry", "Cylinder")
	end
end

-- things that are another set's model: name -> { model, scale, how many high, how many along }
local SUB = { CoveredCar = { "StationWagonParked", 0.8, 1, 1 }, Vent = { "Rf_VentTurbine", 1.3, 1, 1 }, AirCon = { "Rf_Cooler", 0.66, 1, 1 }, PaperStackTall = { "PaperPallet", 0.68, 3, 1 }, Lockers = { "Locker", 1, 1, 2 }, PaperTrolley = { "PaperPallet", 0.6, 1, 2 } }
local function stand(name, parent, scale, at, yaw) -- a finished model with the middle of its foot at a point
	local m = K.prop(name, { solid = false, scale = scale })
	m.Parent = parent
	m:PivotTo(CFrame.Angles(0, math.rad(yaw), 0))
	local c, s = m:GetBoundingBox()
	m:PivotTo(CF(at + V(0, s.Y / 2, 0) - c.Position) * m:GetPivot())
	return m, s
end
function MAKE.RoofPipe(parent, lo, hi)
	local x, z = (lo.X + hi.X) / 2, (lo.Z + hi.Z) / 2
	stand("DrainPipe", parent, 1, V(x, lo.Y + 1.2, z), 180)
	stand("DrainPipe", parent, 0.8, V(x, lo.Y + 11, z), 180)
	stand("DrainFoot", parent, 1, V(x, lo.Y, z), 180)
	stand("DrainTop", parent, 1, V(x, hi.Y - 1.6, z), 180)
end
local function fill(name, lo, hi, yaw, parent)
	if MAKE[name] then
		MAKE[name](parent, lo, hi)
		return true
	end
	local t = SUB[name]
	if not t then
		return false
	end
	local size, mid = hi - lo, (lo + hi) / 2
	local long = if size.X >= size.Z then V(1, 0, 0) else V(0, 0, 1)
	if name == "Lockers" then
		yaw = -90
	elseif name == "CoveredCar" then
		yaw = 0
	end
	for i = 1, t[4] do
		local y = lo.Y
		for k = 1, t[3] do
			local _, s = stand(t[1], parent, t[2], V(mid.X, y, mid.Z) + long * ((i - (t[4] + 1) / 2) * size:Dot(long) / t[4]), yaw + (k - 2) * (if t[3] > 1 then 5 else 0))
			y += s.Y - 0.05
		end
	end
	return true
end

local function finish(text, lo, hi, yaw, parent)
	local twice = string.find(text, " x2") ~= nil
	local done = false
	for piece in string.gmatch(string.gsub(text, " x2", ""), "[^+]+") do
		local name = string.match(piece, "^%s*m5:(%a%w*)") or string.match(piece, "^%s*(%u%w*)")
		if not name then
			continue
		end
		if fill(name, lo, hi, yaw, parent) then
			done = true
			continue
		end
		if FIXED[name] and placed[name] then
			done = true
			continue
		end
		local size, mid = hi - lo, (lo + hi) / 2
		local long = if size.X >= size.Z then V(size.X / 4, 0, 0) else V(0, 0, size.Z / 4)
		for i = 1, if twice then 2 else 1 do
			local ok, m = pcall(K.prop, name, { solid = false })
			if not ok then
				warn("Map_M5: no model " .. name)
				break
			end
			m.Parent = parent
			if FIXED[name] then
				placed[name] = true
				m:PivotTo(CF(vec(FIXED[name])) * CFrame.Angles(0, math.rad(yaw), 0))
			else
				local turn = yaw
				m:PivotTo(CFrame.Angles(0, math.rad(turn), 0))
				local _, s = m:GetBoundingBox()
				if (s.X > s.Z * 1.3 and size.Z > size.X * 1.3) or (s.Z > s.X * 1.3 and size.X > size.Z * 1.3) then
					turn += 90
					m:PivotTo(CFrame.Angles(0, math.rad(turn), 0))
				end
				local c, s2 = m:GetBoundingBox()
				local at = if twice then mid + long * (if i == 1 then -1 else 1) else mid
				-- a second thing of the same box stands on top of it
				local y = if name == "CashTable" then lo.Y + 2.45 elseif string.find(text, "+", 1, true) and name == "MoneyCounter" then hi.Y else lo.Y
				m:PivotTo(CF(V(at.X, y + s2.Y / 2, at.Z) - c.Position) * m:GetPivot())
			end
			done = true
		end
	end
	return done
end

-- ===== floors, walls, things
for _, b in L.boxes do
	local n = b.b
	local p = M:box(n[1], n[2], n[3], n[4], n[5], n[6], LOOK[b.look], b.folder, b.name)
	if b.far then
		p.CanCollide, p.CanQuery = false, false
	elseif b.soft or b.glow then
		p.CanCollide, p.CanQuery = false, b.glow == true
	end
	if b.nosight then
		p.CanCollide, p.CanQuery = false, false
	end
	p.Transparency = b.tr or 0
	p.CastShadow = b.folder ~= "Props" and not b.far
	if b.model then
		p:SetAttribute("Model", b.model) -- the finished thing that stands here
		if finish(b.model, V(n[1], n[3], n[5]), V(n[2], n[4], n[6]), b.yaw or 0, p.Parent) then
			p.Transparency, p.CastShadow = 1, false
		end
	end
	if b.look == "Lit" then -- panes: a frame and bars, and the light goes out with the house
		p:SetAttribute("Flag", "dark_house")
		p:SetAttribute("Kind", "dark")
		p:SetAttribute("Delay", 0.2)
		local x0, x1, y0, y1, z = n[1], n[2], n[3], n[4], n[6] + 0.02
		local function bar(sx, sy, x, y)
			M:part(V(sx, sy, 0.1), V(x, y, z), { 44, 50, 54 }, "Metal", "Props", { Name = "Frame", CanCollide = false, CanQuery = false, CastShadow = false })
		end
		local k = math.max(2, math.round((x1 - x0) / 2))
		for i = 0, k do
			bar(if i == 0 or i == k then 0.34 else 0.16, y1 - y0, x0 + (x1 - x0) * i / k, (y0 + y1) / 2)
		end
		for i = 0, 2 do
			bar(x1 - x0 + 0.34, if i == 1 then 0.16 else 0.34, (x0 + x1) / 2, y0 + (y1 - y0) * i / 2)
		end
	end
	if b.name == "FrontShutter" then
		for y = n[3] + 0.5, n[4] - 0.3, 0.75 do
			M:part(V(n[2] - n[1], 0.18, 0.16), V((n[1] + n[2]) / 2, y, n[5] - 0.05), { 70, 76, 80 }, "Metal", "Props", { Name = "Slat", CanCollide = false, CanQuery = false, CastShadow = false, MaterialVariant = "HitMetal" })
		end
	end
	local inner = b.look == "Plaster" or string.match(b.name, "^West") or string.match(b.name, "^CorridorS") or string.match(b.name, "^East[SN]")
	if inner and b.folder == "Buildings" and not b.far and n[3] <= 6.1 and n[4] > 10 then -- the old painted dado on both faces of the inner walls
		local x, z = n[2] - n[1], n[6] - n[5]
		for _, k in { -1, 1 } do
			local at = V((n[1] + n[2]) / 2 + (if x < z then k * (x / 2 + 0.03) else 0), 7.8, (n[5] + n[6]) / 2 + (if x < z then 0 else k * (z / 2 + 0.03)))
			for _, q in { { 3.6, 0, "Church_Dado", { 128, 146, 134 } }, { 0.22, 1.85, "HitWood", { 92, 76, 62 } }, { 0.5, -1.55, "HitWood", { 74, 62, 52 } } } do
				local out = if q[1] < 1 then 0.14 else 0.05
				M:part(if x < z then V(out, q[1], z) else V(x, q[1], out), at + V(0, q[2], 0), q[4], if q[3] == "HitWood" then "Wood" else "Concrete", "Buildings", { Name = "Dado", CanCollide = false, CanQuery = false, CastShadow = false, MaterialVariant = q[3] })
			end
		end
	end
	if b.name == "FrontDoor" then
		p.Transparency, p.CastShadow = 1, false
	end
	if b.folder == "Props" and not b.soft then
		p:SetAttribute("Surface", true)
	end
end

-- a slope: what you see is what you walk on
local function slope(name, x0, x1, lowAt, highAt, y0, y1, axis, seen)
	local len, h = math.abs(highAt - lowAt), y1 - y0
	local w = K.new("WedgePart", nil, { Name = name, Anchored = true, CanTouch = false, CastShadow = false, Transparency = if seen then 0 else 1, Material = Enum.Material.Concrete })
	w.Size = V(x1 - x0, h, len)
	local at, up = (lowAt + highAt) / 2, if highAt > lowAt then 1 else -1 -- a wedge climbs along its +Z
	if axis == "x" then
		w.CFrame = CFrame.fromMatrix(V(at, (y0 + y1) / 2, (x0 + x1) / 2), V(0, 0, -up), V(0, 1, 0), V(up, 0, 0))
	else
		w.CFrame = CFrame.fromMatrix(V((x0 + x1) / 2, (y0 + y1) / 2, at), V(up, 0, 0), V(0, 1, 0), V(0, 0, up))
	end
	if seen then
		dress(w, seen)
	end
	w.Parent = F.Ground
	return w
end
for _, s in L.slopes do
	slope(s.name, s.x0, s.x1, s.zLow, s.zHigh, s.y0, s.y1, "z", s.look)
	if s.y0 > 0 then -- the kerb under it
		local d = math.abs(s.zHigh - s.zLow)
		M:box(s.x0, s.x1, -1, s.y0, s.zHigh, s.zLow, LOOK[s.look], "Ground", s.name .. "Kerb")
		assert(d > 1)
	end
end
for _, s in L.stairs do
	local run, rise = (s.high - s.low) / s.steps, (s.y1 - s.y0) / s.steps
	for i = 0, s.steps - 1 do
		local a, b = s.low + run * i, s.low + run * (i + 1)
		local p0, p1, top = math.min(a, b), math.max(a, b), s.y0 + rise * (i + 1)
		local n = if s.axis == "z" then { s.a0, s.a1, s.y0, top, p0, p1 } else { p0, p1, s.y0, top, s.a0, s.a1 }
		M:box(n[1], n[2], n[3], n[4], n[5], n[6], LOOK[s.look], "Ground", "Step", NO)
	end
	slope(s.name .. "Ramp", s.a0, s.a1, s.low, s.high, s.y0, s.y1, s.axis)
end
for _, w in L.playerwalls do
	M:wall(w[2], w[3], w[4], w[5], w[6], w[7])
end

-- ===== things that move, are taken, are hidden (Props reads the attributes)
local function thing(d, parent)
	local m = K.new("Model", parent, { Name = d.name })
	for _, p in d.parts do
		local l = LOOK[p.look]
		local soft = d.attr.Thin or d.attr.Kind == nil or nil
		local x = M:part(vec(p.size), vec(p.at), l[3] or { 255, 255, 255 }, l[1], m, { Name = p.name, Transparency = p.tr or 0, CanCollide = not soft, CanQuery = not soft, MaterialVariant = l[2] })
		if d.light then
			K.new("PointLight", x, { Color = Color3.fromRGB(table.unpack(d.light.color)), Brightness = d.light.brightness, Range = d.light.range, Shadows = false })
		end
		if p.text then -- the painted name, until its own picture is there
			local g = K.new("SurfaceGui", x, { Name = "Name", Face = Enum.NormalId.Back, SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud, PixelsPerStud = 40 })
			K.new("TextLabel", g, { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Text = p.text, TextScaled = true, Font = Enum.Font.Garamond, TextColor3 = Color3.fromRGB(44, 62, 58) })
		end
	end
	m.WorldPivot = CF(vec(d.pivot))
	attributes(m, d.attr)
	if d.open then
		m:SetAttribute("Open", CFrame.Angles(0, math.rad(d.open), 0))
	elseif d.pitch then
		m:SetAttribute("Open", CFrame.Angles(math.rad(d.pitch), 0, 0))
	elseif d.roll then
		m:SetAttribute("Open", CFrame.Angles(0, 0, math.rad(d.roll)))
	elseif d.move then
		m:SetAttribute("Move", vec(d.move))
	end
	if d.model then
		m:SetAttribute("Model", d.model)
		local lo, hi = Vector3.one * math.huge, -Vector3.one * math.huge
		local grey = {}
		for _, p in d.parts do
			lo, hi = lo:Min(vec(p.at) - vec(p.size) / 2), hi:Max(vec(p.at) + vec(p.size) / 2)
		end
		for _, x in m:GetChildren() do
			table.insert(grey, x)
		end
		if finish(d.model, lo, hi, d.yaw or 0, m) then
			for _, x in grey do
				x.Transparency = 1
			end
		end
	end
	return m
end
local hanging = {} -- lamp id -> its body
for _, d in L.moving do
	if d.lamp then
		hanging[d.lamp] = d
	else
		thing(d, F.Moving)
	end
end

-- the safe: the finished safe has its own door with dial and handle, that one swings. The grey plate of the plan hid it and stays only as a thing that is not seen
for _, x in M.map:GetDescendants() do
	if x.Name == "Door" and x:IsA("Model") and x:GetAttribute("Hinge") and x:FindFirstAncestor("SafeBig") then
		x:SetAttribute("Flag", "safe")
		x:SetAttribute("Seconds", 1.6)
		for _, p in F.Moving.SafeDoor:GetDescendants() do
			if p:IsA("BasePart") then
				p.Transparency, p.CanCollide, p.CanQuery = 1, false, false
			end
		end
	end
end

-- ===== guard cameras: Head turns, its lens looks along -Z
for _, c in L.cameras do
	local m = K.new("Model", F.Props, { Name = "Camera_" .. c.id })
	M:part(V(0.5, 0.5, 1.3), CFrame.lookAt(vec(c.at), vec(c.look)), { 60, 64, 68 }, "Metal", m, { Name = "Head", CanCollide = false })
	M:part(V(0.3, 1, 0.3), vec(c.at) + V(0, 0.6, 0), { 60, 64, 68 }, "Metal", m, { Name = "Foot", CanCollide = false, CanQuery = false })
	m:SetAttribute("GuardCamera", c.id)
	m:SetAttribute("Kind", "camera")
	m:SetAttribute("Id", c.id)
	attributes(m, c.attr)
end

-- ===== lamps. PL hangs on its cord: Lights.Lamp_PL has its pivot in the hook, Swing = seconds of one swing to and fro
for _, l in L.lamps do
	local h = M:lamp(l.id, vec(l.pos), l.color, l.brightness, l.range, l.angle, if l.aim then vec(l.aim) else nil, l.zone, l.flicker, l.shadow)
	local d = hanging[l.id]
	if d then
		local body = thing(d, F.Lights)
		for _, p in body:GetChildren() do
			p.Parent = h
		end
		h.WorldPivot = body.WorldPivot
		attributes(h, d.attr)
		body:Destroy()
	elseif l.zone ~= "moon" and l.zone ~= "street" then -- a plain glowing glass until the finished lamp hangs here
		M:part(V(1.6, 0.18, 0.4), vec(l.pos) + V(0, 0.2, 0), l.color, "Neon", h, { Name = "Glass", CanCollide = false, CanQuery = false })
	end
end

-- ===== Rosa's van: grey boxes in the places of the finished meshes, so that Drive finds its parts
do
	local at = CF(vec(L.van.at)) * CFrame.Angles(0, math.rad(L.van.yaw), 0)
	local van = K.new("Model", F.Moving, { Name = "Van" })
	local d = L.van.model
	for _, c in d.colliders do
		if not c.part then
			M:part(vec(c.size), at * CF(vec(c.at)), { 206, 208, 206 }, "SmoothPlastic", van, { Name = "Shell" }):SetAttribute("Surface", true)
		end
	end
	local hinge = {}
	for _, h in d.hinges do
		if h.at and h.axis and h.axis[2] == 1 then
			hinge[h.mesh] = vec(h.at)
		end
	end
	for name, s in d.meshes do
		if name == "Body" or name == "Cargo" or name == "Cab" then
			continue
		end
		local glass = string.sub(name, 1, 5) == "Glass"
		local color = if glass then { 22, 26, 30 } elseif string.sub(name, 1, 5) == "Wheel" then { 28, 28, 30 } elseif string.sub(name, 1, 4) == "Tail" then { 130, 30, 24 } elseif string.sub(name, 1, 4) == "Head" then { 240, 236, 220 } else { 196, 198, 196 }
		local p = M:part(V(math.max(s.size[1], 0.05), math.max(s.size[2], 0.05), math.max(s.size[3], 0.05)), at * CF(vec(s.offset)), color, if glass or string.sub(name, 1, 4) == "Head" then "Glass" else "SmoothPlastic", van, { Name = name, CanCollide = false, CanQuery = not glass, Transparency = if glass then 0.5 else 0 })
		if hinge[name] then
			p.PivotOffset = CF(hinge[name] - vec(s.offset))
		end
	end
	for name, p in { SeatD = V(-1.62, 3.35, -3.6), SeatP = V(1.62, 3.35, -3.6), SeatBack = V(-2.3, 3.95, 1), StandBack = V(0, 2.36, 4) } do -- the surface of the seat
		M:part(V(1.2, 0.1, 1.2), at * CF(p), { 40, 42, 46 }, "Fabric", van, { Name = name, CanCollide = false, CanQuery = false, Transparency = 1 })
	end
	van.WorldPivot = at
	-- the finished van over the grey plan (as in Mission 2): meshes of the same name take the place of the grey ones, the grey walls stay, not seen
	local v = K.prop("RosaVan", { solid = false })
	v:PivotTo(at)
	for _, p in van:GetChildren() do
		if p:IsA("BasePart") then
			p.Transparency = 1
		end
	end
	for _, q in v:GetChildren() do
		local old = van:FindFirstChild(q.Name)
		if old and q.Name ~= "Body" then
			old:Destroy()
		elseif q.Name == "Body" then
			q.Name = "Shell"
		end
		q.Parent = van
	end
	v:Destroy()
	van.WorldPivot = at
end

-- ===== places: marks, areas, uses, ways
for _, m in L.marks do
	local at = vec(m.at)
	local p = M:part(V(1, 0.4, 1), CFrame.lookAt(at + V(0, 0.2, 0), V(m.look[1], at.Y + 0.2, m.look[2])), { 255, 200, 60 }, "Neon", "Marks", { Name = m.name, Transparency = 1, CanCollide = false, CanQuery = false })
	attributes(p, m.attr)
end
for _, a in L.areas do
	local n = a.b
	local p = M:part(V(n[2] - n[1], n[4] - n[3], n[6] - n[5]), V((n[1] + n[2]) / 2, (n[3] + n[4]) / 2, (n[5] + n[6]) / 2), { 80, 200, 120 }, "SmoothPlastic", "Areas", { Name = a.name, Transparency = 1, CanCollide = false, CanQuery = false })
	attributes(p, a.attr)
end
for _, u in L.uses do
	local p = M:part(V(0.4, 0.4, 0.4), vec(u.at), { 230, 90, 60 }, "SmoothPlastic", "Uses", { Name = u.name, Transparency = 1, CanCollide = false, CanQuery = false })
	attributes(p, u.attr)
end
for name, path in L.paths do
	local f = K.new("Folder", F.Paths, { Name = name })
	for i, at in path.points do
		M:part(V(1, 0.4, 1), vec(at) + V(0, 0.2, 0), { 60, 120, 230 }, "SmoothPlastic", f, { Name = tostring(i), Transparency = 1, CanCollide = false, CanQuery = false })
	end
	for _, k in { "Speed", "Start", "Stop" } do
		f:SetAttribute(k, path[k])
	end
end

-- ===== dressing: only seen, against walls and on roofs
do
	local D = K.new("Folder", M.map, { Name = "Dressing" })
	local function put(name, x, y, z, yaw, scale)
		local m = K.prop(name, { solid = false, scale = scale })
		m.Parent = D
		m:PivotTo(CF(x, y, z) * CFrame.Angles(0, math.rad(yaw or 0), 0))
	end
	-- the neighbours' fronts: windows where the eye goes. face = the plane, yaw: 0 looks -z, -90 +x, 90 -x, 180 +z
	local function front(axis, plane, a0, a1, floors, yaw, pattern)
		local n = math.floor((a1 - a0) / 10)
		for f = 0, floors - 1 do
			for i = 0, n - 1 do
				local a = a0 + 5 + i * 10
				local name = pattern[(i * 2 + f * 3) % #pattern + 1]
				if f == 0 then
					name = if (i % 3) == 1 then "Tn_BackDoor" else "Tn_BackPipes"
				end
				if axis == "z" then
					put(name, a, f * 10, plane, yaw)
				else
					put(name, plane, f * 10, a, yaw)
				end
			end
		end
		for i = 0, n - 1 do
			local a = a0 + 5 + i * 10
			if axis == "z" then
				put("Tn_Cornice", a, floors * 10, plane, yaw)
			else
				put("Tn_Cornice", plane, floors * 10, a, yaw)
			end
		end
	end
	local BACK = { "Tn_BackWindow", "Tn_WindowUp", "Tn_BackWindow", "Tn_WallUp" }
	front("z", 31.9, -31, 19, 2, 180, BACK)
	front("x", -33.9, 0, 30, 2, 90, BACK)
	front("x", 45.9, -20, 60, 2, -90, BACK)
	front("z", -79.1, -104, -34, 2, 180, { "Tn_WindowUp", "Tn_WindowUpB", "Tn_WindowUp", "Tn_WallUpB" })
	front("z", -111.9, -64, 16, 2, 0, { "Tn_WindowUpB", "Tn_WindowUp", "Tn_WallUp" })
	put("NoticeBoard", -22.1, 9.4, -36, 90)
	put("PictureHarbour", -29.9, 10.6, -52, -90)
	put("Cartons", -28.6, 6, -20.6, 12, 0.6)
	put("WallCandles", -29.8, 11, -28, -90)
	put("ShopFrontWhite", -11, 6.35, -79.05, 180)
	-- counting: the lamp of the woman at table B, boxes under the north wall
	put("DeskLamp", 4.3, 8.45, -8.3, -120)
	put("CashBundle", 0.2, 8.5, -7.6, 20)
	put("LedgerFriday", -0.8, 8.5, -8.6, -15)
	put("BoxStack", -18.6, 6, -1.4, 6, 0.8)
	put("PictureHarbour", 8.93, 11, -8, 90)
	put("NoticeBoard", -10, 9.4, -23.92, 180)
	put("WallClock", 2, 13.4, -23.92, 180)
	-- yard
	put("Sq_WashLine12", -14, 13.5, 30.6, 0)
	put("Sq_LampWall", -10, 7, 30.9, 180)
	put("Sq_CratesEmpty", 5, 0, 29.6, 8)
	put("Sq_PlantCans", -5.5, 6, 1.8, 0)
	put("Sq_Litter", -6, 0.02, 20, 30)
	put("Sq_Litter", 15, 0.02, 27, 110)
	put("OilStain", 14, 0.03, 23, 20)
	put("OilStain", -3, 0.03, 12, 140, 1.4)
	put("DrainPipe", 20.4, 6, 1.4, 180)
	put("DrainPipe", -20.6, 6, 1.4, 180)
	put("DrainPipe", -20.6, 0, 1.4, 180, 0.6)
	-- street
	for z = 36, 56, 10 do
		put("Sq_Bollard", 21.6, 0.35, z, 0)
	end
	put("Sq_Litter", 27, 0.03, 12, 75)
	-- roof
	put("Rf_Antenna", -17, 18, -20, 30, 0.8)
	put("Rf_Pipes", -16, 18, -1.6, 0)
	put("Rf_Pipes", 3, 18, -1.6, 0)
	put("Rf_DishSmall", 17, 18, -10, -60)
	put("Rf_BlockStack", 16, 18, -4, 15, 0.6)
	for x = -15, 15, 10 do -- the parapet towards the yard
		put("Tn_ParapetLow", x, 18, -0.3, 180)
	end
end

-- the skylight and the main switch, the same way: the finished ones move, the grey ones of the plan are only felt (30 Dec 2026: he saw a grey pane swing away and the real wing stayed shut)
for _, q in { { "Skylight", "WingA", "skylight", 1.2 }, { "MainSwitch", "Lever", "dark_house", 0.3 } } do
	local real, plan = nil, F.Moving:FindFirstChild(q[1])
	for _, x in M.map:GetDescendants() do
		if x.Name == q[2] and x:IsA("Model") and x:GetAttribute("Hinge") and x.Parent.Name == q[1] then
			real = x
		end
	end
	if real and plan then
		real:SetAttribute("Flag", q[3])
		real:SetAttribute("Seconds", q[4])
		for _, p in plan:GetDescendants() do
			if p:IsA("BasePart") then
				p.Transparency = 1
			end
		end
	else
		warn("55_map_m5: no " .. q[1])
	end
end

M:start(vec(L.start.at), vec(L.start.look))
M:sky("M1_SkySide", "M1_SkyUp", "M1_SkyDown")
local C = Color3.fromRGB
M:look({ -- a dry still night, clear air. ClockTime 10: the "sun" is the moon, a picture sky goes black at night hours
	ClockTime = 10, Latitude = 75, Brightness = 0.45, Ambient = C(84, 84, 92), OutdoorAmbient = C(104, 114, 134), EnvDiffuse = 0.25, EnvSpecular = 0.7, Exposure = 0.25, ShiftTop = C(206, 218, 255),
	AtmoDensity = 0.2, AtmoOffset = 0, AtmoHaze = 0.8, AtmoColor = C(70, 80, 98), AtmoDecay = C(46, 52, 66),
	CCContrast = 0.04, CCSaturation = -0.03, CCBrightness = 0.01, CCTint = C(252, 252, 255),
	BloomIntensity = 0.45, BloomSize = 18, BloomThreshold = 1.15,
})
M:done()
