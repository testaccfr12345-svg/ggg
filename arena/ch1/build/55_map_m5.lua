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
	Asphalt = { "Asphalt", "M1_AsphaltWet", { 210, 212, 216 } }, Slab = { "Concrete", "M1_SlabWet" }, Concrete = { "Concrete", "M1_ConcreteDry" }, Dark = { "Concrete", "M1_ConcreteDry", { 120, 124, 130 } },
	White = { "Concrete", "M1_Plaster", { 255, 255, 255 } }, Plaster = { "Concrete", "M1_Plaster", { 214, 216, 214 } }, Brick = { "Brick", "M1_BrickGrey" }, Trim = { "Concrete", "M1_ConcreteDry", { 200, 202, 204 } },
	Lino = { "Concrete", "HitConcrete", { 112, 122, 116 } }, Tile = { "Concrete", "M1_SlabWet", { 142, 146, 144 } }, Boards = { "Wood", "HitWood", { 104, 92, 80 } }, Roof = { "Concrete", "M1_ConcreteWet", { 74, 78, 84 } },
	Wood = { "Wood", "HitWood", { 124, 106, 88 } }, Metal = { "Metal", "HitMetal", { 104, 112, 118 } }, Black = { "SmoothPlastic", "", { 38, 40, 44 } }, Paper = { "Cardboard", "HitCardboard", { 188, 186, 176 } }, Paint = { "SmoothPlastic", "", { 232, 234, 230 } },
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
local function finish(text, lo, hi, yaw, parent)
	local twice = string.find(text, " x2") ~= nil
	local done = false
	for piece in string.gmatch(string.gsub(text, " x2", ""), "[^+]+") do
		local name = string.match(piece, "^%s*m5:(%a%w*)") or string.match(piece, "^%s*(%u%w*)")
		if not name then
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
				local y = if string.find(text, "+", 1, true) and name == "MoneyCounter" then hi.Y else lo.Y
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

M:start(vec(L.start.at), vec(L.start.look))
M:sky("M1_SkySide", "M1_SkyUp", "M1_SkyDown")
local C = Color3.fromRGB
M:look({ -- a dry still night, clear air. ClockTime 10: the "sun" is the moon, a picture sky goes black at night hours
	ClockTime = 10, Latitude = 75, Brightness = 0.45, Ambient = C(92, 98, 110), OutdoorAmbient = C(104, 114, 134), EnvDiffuse = 0.25, EnvSpecular = 0.7, Exposure = 0.25, ShiftTop = C(206, 218, 255),
	AtmoDensity = 0.2, AtmoOffset = 0, AtmoHaze = 0.8, AtmoColor = C(70, 80, 98), AtmoDecay = C(46, 52, 66),
	CCContrast = 0.04, CCSaturation = -0.03, CCBrightness = 0.01, CCTint = C(252, 252, 255),
	BloomIntensity = 0.45, BloomSize = 18, BloomThreshold = 1.15,
})
M:done()
