-- Map_M3: the poor quarter above the square, Sunday 11:45 (Mission 3). All measures: arena/ch1/maps/Map_M3/layout.json, written by layout.py beside it (change them THERE).
-- You stand on LAUNDRY and look to -z over the square, the roofs run to +z, east = +x. The way over the roofs is marked by boards of worn wood (Lip), not by words.
local V, CF = Vector3.new, CFrame.new
local L = K.data("layout.json")
local D = K.data("dress.json") -- the look: written by maps/Map_M3/make/dress.py out of layout.json. The merged meshes are M3_Dress.fbx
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
for k, v in K.m3.LOOK do -- the day surfaces of step 52
	LOOK[k] = v
end
LOOK.Wood, LOOK.Plank = { "Wood", "M3_Wood", { 255, 250, 240 } }, { "Wood", "M3_Wood", { 255, 255, 255 } }
LOOK.PaintGreen, LOOK.Grate = { "Metal", "", { 96, 112, 110 } }, { "DiamondPlate", "", { 118, 122, 122 } }
LOOK.Metal, LOOK.CaseDark = { "Metal", "", { 126, 134, 140 } }, { "SmoothPlastic", "", { 30, 32, 36 } }
local HIDE, DROP = {}, {}
for _, n in D.hide do
	HIDE[n] = true
end
for _, n in D.drop do
	DROP[n] = true
end
local function look(name)
	return LOOK[name] or error("Map_M3: no look " .. tostring(name))
end
local OFF = { CanCollide = false, CanQuery = false }

-- ===== boxes, bars, stairs, the slope of the tin roof
local function ghost(p) -- its body stays, a finished model stands in its place
	p.Transparency, p.CastShadow = 1, false
	p:SetAttribute("Surface", true)
end
for _, b in L.blocks do
	if DROP[b.name] or HIDE[b.name] and b.solid == false then
		continue
	end
	local p = M:box(b.x0, b.x1, b.y0, b.y1, b.z0, b.z1, look(D.paint[b.name] or b.look), b.folder, b.name, if b.solid == false then OFF else nil)
	p.CastShadow = p.Size.Magnitude > 3 and p.Name ~= "Street"
	p:SetAttribute("Look", b.look)
	if HIDE[b.name] then
		ghost(p)
	end
	if b.cloth then
		p:SetAttribute("Cloth", true) -- hangs on a line: the look moves it in the wind
	elseif b.bell then
		local bell = K.mesh("ChurchBell/Bell")
		bell.Material, bell.Color = Enum.Material.Metal, Color3.fromRGB(150, 118, 70)
		bell.Size, bell.CFrame, bell.Name = p.Size, p.CFrame, "Bell"
		bell:SetAttribute("Bell", true)
		bell.Parent = p.Parent
		p:Destroy()
	end
end
for _, b in L.bars do
	local z = b[1][3]
	local stays = b[4] == "Cable" or b[4] == "Rope" or z == 185.2 or z == 234.5 -- all others are thin models now, only their bodies stay
	if not stays and not b[5] then
		continue
	end
	local p = M:bar(V(table.unpack(b[1])), V(table.unpack(b[2])), b[3], look(b[4])[3], look(b[4])[1], "Props", { CanCollide = b[5], CanQuery = b[5] })
	p.Name = if b[4] == "Cable" then "Cable" else "Bar"
	p:SetAttribute("Look", b[4])
	if not stays then
		ghost(p)
	end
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
	p.MaterialVariant = d[2]
	p.Size, p.CFrame = V(w.x1 - w.x0, w.y1 - w.y0, w.z1 - w.z0), CF((w.x0 + w.x1) / 2, (w.y0 + w.y1) / 2, (w.z0 + w.z1) / 2) * CFrame.Angles(0, if w.back then math.pi else 0, 0)
	p:SetAttribute("Look", w.look)
	p.Parent = F.Ground
end
for _, w in L.walls do
	M:wall(table.unpack(w))
end
-- roof edges where a fall makes no sense: nothing is seen, only the player is stopped. Jumps, landings, walkways, cable, plank and the grab edge stay open
for _, e in ipairs({ -- { x = edge, z from, to, roof top } or { z = edge, x from, to, roof top }
	{ "x", -25, 0, 40, 40 }, -- LAUNDRY west (north, south and the piece before the walkway stand in layout.json)
	{ "x", 65, 8, 44, 37 }, { "z", 8, 33, 65, 37 }, { "z", 44, 33, 45, 37 }, { "z", 44, 62, 65, 37 }, -- R1
	{ "x", 40, 51, 73, 36 }, { "x", 68, 51, 73, 36 }, { "z", 51, 40, 45, 36 }, { "z", 51, 62, 68, 36 }, { "z", 73, 62, 68, 36 }, -- R2
	{ "x", 32, 82, 114, 31 }, { "x", 62, 82, 114, 31 }, { "z", 82, 32, 40, 31 }, { "z", 114, 32, 44, 31 }, -- R3, the tin
	{ "x", 36, 124, 150, 33 }, { "x", 66, 124, 150, 33 }, { "z", 124, 36, 44, 33 }, { "z", 124, 62, 66, 33 }, { "z", 150, 58, 66, 33 }, -- R4
	{ "x", 30, 158, 186, 38 }, { "x", 62, 158, 186, 38 }, { "z", 158, 30, 37, 38 }, { "z", 158, 58, 62, 38 }, { "z", 186, 30, 40, 38 }, { "z", 186, 59, 62, 38 }, -- R5
	{ "x", 28, 224, 240, 39 }, { "x", 58, 224, 240, 39 }, { "z", 224, 28, 36, 39 }, { "z", 224, 52, 58, 39 }, { "z", 240, 28, 37, 39 }, -- R6
	{ "x", 30, 247, 264, 38 }, { "z", 247, 30, 37, 38 }, { "z", 247, 58, 62, 38 }, -- R7
	{ "x", 84, 104, 187, 42 }, { "z", 104, 84, 104, 42 }, { "x", 84, 187, 229, 28 }, { "x", 104, 187, 229, 28 }, -- R8
	{ "x", 112, 131, 206, 40 }, { "x", 138, 104, 206, 40 }, { "z", 104, 112, 138, 40 }, { "z", 206, 112, 113, 40 }, { "z", 206, 136, 138, 40 }, -- R9
	{ "x", 112, 213, 278, 38 }, { "x", 138, 213, 298, 38 }, { "z", 213, 112, 113, 38 }, { "z", 213, 136, 138, 38 }, { "z", 298, 112, 138, 38 }, -- R10
	{ "z", 278, 80, 105, 38 }, { "z", 300, 80, 105, 38 }, { "x", 80, 278, 283.5, 38 }, -- R11
	{ "x", 34, 283, 311, 38 }, { "z", 283, 34, 68, 38 }, { "x", 68, 300.5, 311, 38 }, { "z", 311, 34, 36, 38 }, { "z", 311, 60, 68, 38 }, -- R12
}) do
	local at, a, b, top = e[2], e[3], e[4], e[5]
	if e[1] == "x" then
		M:wall(at - 0.2, at + 0.2, top, top + 22, a, b)
	else
		M:wall(a, b, top, top + 22, at - 0.2, at + 0.2)
	end
end

-- ===== what moves with a flag (Props, Maps)
local TURN = { S = 0, E = math.pi / 2, N = math.pi, W = -math.pi / 2 }
local LEAF = {}
for _, l in D.leaves do
	LEAF[l.thing] = l
end
LEAF.AwningDoor = { name = "DoorWood", d = "S", w = 4, h = 7 }
local function dressed(m, p) -- a finished door leaf (or the cap) instead of the plain one
	local l = LEAF[m.Name]
	local new
	if l then
		new = K.mesh(l.name .. "/Leaf")
		K.skin(new, "Hs_Doors", if l.name == "DoorSteel" then { color = Color3.fromRGB(196, 206, 204) } else nil)
		new.Size, new.CFrame = V(l.w, l.h, if l.name == "DoorSteel" then 0.4 else 0.2), CF(p.Position) * CFrame.Angles(0, TURN[l.d], 0)
	elseif m.Name == "CapOnBags" then
		new = K.mesh("FilmCap/Cap")
		K.skin(new, "FilmBits")
		new.CFrame = p.CFrame * CFrame.Angles(0.1, 0.8, 0)
	else
		return
	end
	new.Name, new.Parent = "Seen", m
	ghost(p)
end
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
	dressed(m, p)
	if t.ajar then -- stands open in the map, its flag shuts it
		m:PivotTo(m.WorldPivot * CFrame.Angles(0, math.rad(t.ajar), 0))
	end
end

-- the long case: it lies on its stand only once he has put it there (flag casedown)
do
	local m = Instance.new("Model")
	m.Name, m.Parent = "LongCase", F.Moving
	m:SetAttribute("Kind", "show")
	m:SetAttribute("Flag", "casedown")
	m:SetAttribute("Thin", true)
	local body = M:box(-14.4, -10.6, 43.2, 43.7, .5, 1.7, look("CaseDark"), m, "Leaf")
	m.WorldPivot = body.CFrame
	for _, x in { -13.6, -11.4 } do
		M:box(x, x + .3, 43.3, 43.55, 1.7, 1.76, look("Metal"), m, "Leaf")
	end
end

-- the way off LAUNDRY to the east: shut until the chase begins (flag eastopen). Who jumped down to R1 before that could never come back up to the rifle
do
	for _, e in { { "EastGateA", 11, 1, 95 }, { "EastGateB", 25, -1, -95 } } do -- two wings of boards, each hangs on its end of the low wall and swings out over the lane
		local m = K.new("Model", F.Moving, { Name = e[1] })
		m:SetAttribute("Kind", "door")
		m:SetAttribute("Flag", "eastopen")
		m:SetAttribute("Angle", e[4])
		m:SetAttribute("Seconds", 0.45)
		if e[3] > 0 then -- one bang for both
			m:SetAttribute("Sound", "door_bang")
		end
		local function piece(a, b, y0, y1, x0, x1, name) -- a, b = studs from the hinge
			local z0, z1 = e[2] + e[3] * a, e[2] + e[3] * b
			M:box(x0, x1, y0, y1, math.min(z0, z1), math.max(z0, z1), look(name), m, "Leaf"):SetAttribute("Look", name)
		end
		for i = 0, 5 do
			piece(0.08 + i * 1.15, 0.08 + i * 1.15 + 1.07, 40.2, 45.2 + (i * 7 % 3) * 0.12, 24.55, 24.72, "Plank")
		end
		for _, y in { 41, 44 } do
			piece(0.05, 6.93, y, y + 0.45, 24.4, 24.55, "Wood")
		end
		m.WorldPivot = CF(24.64, 40, e[2])
	end
	local stop = M:part(V(0.3, 30, 29.2), CF(25.05, 55, 25.4), { 255, 0, 0 }, "SmoothPlastic", "Moving", { Name = "EastStop", Transparency = 1, CanQuery = false }) -- and nobody climbs over the wall beside it
	stop:SetAttribute("Flag", "eastopen")
	stop:SetAttribute("On", "open")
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

-- ===== the look: merged meshes (one part = one picture set of one quarter), washing, small things that move, bodies
local far = K.new("Folder", M.map, { Name = "Dress" })
local list = K.ids["M3_Dress"] and D.meshes or error("M3_Dress.fbx is not in the table (tools/assets.py add)")
for _, d in list do
	local name = "M3_Dress/" .. d.mesh
	local e = K.ids[name] or error("dress.json and M3_Dress.fbx do not fit: " .. name)
	local p = K.mesh(name, { Name = d.mesh }, "Precise")
	p.CFrame = CF(e.at[1], e.at[2], e.at[3])
	local set, c = string.match(d.set, "^([^#]+)#?(.*)$")
	local r, g, b = string.match(c, "(%d+),(%d+),(%d+)")
	if string.sub(set, 1, 1) == "!" then
		local q = string.split(string.sub(set, 2), ",")
		p.Color, p.Material, p.Transparency = Color3.fromRGB(tonumber(q[1]), tonumber(q[2]), tonumber(q[3])), Enum.Material[q[4]], tonumber(q[5] or 0)
		p.CastShadow = q[4] ~= "Glass" and set ~= "!34,36,40,SmoothPlastic"
	else
		local pics = string.gsub(set, "@a$", "")
		local alpha = pics ~= set
		K.skin(p, pics, { alpha = alpha, color = if r then Color3.fromRGB(tonumber(r), tonumber(g), tonumber(b)) else nil })
		p.CastShadow = pics ~= "M3_Grime"
		p.DoubleSided = alpha and pics ~= "M3_Grime"
		if alpha then
			p.Transparency = 0.02
		end
	end
	p.Parent = far
end
for _, s in D.sheets do
	K.m3.sheet(s.kind, CF(V(table.unpack(s.at))) * CFrame.Angles(0, math.rad(s.yaw), 0), F.Moving, s.color)
end
for _, d in D.props do -- the heads of the wind vents: Props turns them (attribute Spin)
	local m = K.prop(d.name, { solid = false, scale = d.scale })
	m:PivotTo(CF(V(table.unpack(d.at))))
	local h = m:FindFirstChild(d.only, true)
	h.Parent = F.Moving
	m:Destroy()
end
for _, d in D.swings do
	local m = M:prop(d.name, CF(V(table.unpack(d.at))), { yaw = d.yaw, scale = d.scale, solid = false, folder = "Moving" })
	m:SetAttribute("Gust", "swing")
	m:SetAttribute("Sway", d.sway)
end
for _, b in D.solids do
	local p = M:part(V(b[2] - b[1], b[4] - b[3], b[6] - b[5]), V((b[1] + b[2]) / 2, (b[3] + b[4]) / 2, (b[5] + b[6]) / 2), { 90, 92, 94 }, b[7], "Bounds", { Name = "Solid", Transparency = 1 })
	p:SetAttribute("Surface", true)
end
for _, b in D.blows do
	K.m3.blow(b[1], CF(b[2], b[3], b[4]), b[5], b[6], F.Fx)
end
for _, n in D.noises do
	local p = M:part(V(0.4, 0.4, 0.4), V(n[2], n[3], n[4]), { 90, 92, 94 }, "SmoothPlastic", "Fx", { Name = "Noise", Transparency = 1, CanCollide = false, CanQuery = false })
	p:SetAttribute("Noise", n[1])
	p:SetAttribute("Loud", n[5])
end
local q = D.frame -- Marco's frame on the table of the stall: the two of them on a roof with a sign
local photo = M:prop("It_Photo3", CF((q.x0 + q.x1) / 2, q.y0 - 0.1, q.z + 0.1), { solid = false, near = true, scale = 1 })
photo.Name = "MarcoFrame"

K.m3.light(M)
M:done()
