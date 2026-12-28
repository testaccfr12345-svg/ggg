-- Map_M6: Vargo's mansion on the hill, night, storm (Mission 6). All numbers: data/m6_layout.json, made by maps/Map_M6/layout.py (measures, ways, marks) and dress.py (the finished look). Names: maps/Map_M6/README.md
-- The player goes from the hill (z +) to the house (z -). West = x -. Garden and hall y 0, upper floor 12, cellar -12, roof 25, hill 30.
local V, CF = Vector3.new, CFrame.new
local rad = math.rad
local L = K.data("m6_layout.json")
local M = K.map("Map_M6")
local F = M.F
for _, n in { "Moving", "Marks", "Areas", "Uses", "Paths", "Sounds" } do
	F[n] = K.new("Folder", M.map, { Name = n })
end

-- ===== surfaces of the house: pictures of models/house (names in build/manifest.txt behind makes=)
local MS = game:GetService("MaterialService")
for _, s in L.mat do
	K.fresh(MS, "MaterialVariant", s[1], { BaseMaterial = Enum.Material[s[2]], StudsPerTile = s[3], ColorMap = K.url(s[1] .. "_C"), NormalMap = K.url(s[1] .. "_N"), RoughnessMap = K.url(s[1] .. "_R") })
end

local LOOK = { -- { material, variant, colour }
	earth = { "Ground", "M6G_Forest", { 255, 255, 255 } }, mud = { "Mud", "M6G_Mud", { 255, 255, 255 } }, grass = { "Grass", "M6G_Grass", { 255, 255, 255 } }, lawn = { "Grass", "M6G_Grass", { 255, 255, 255 } }, gravel = { "Pebble", "M6G_Gravel", { 255, 255, 255 } },
	rock = { "Rock", "M6G_Rock", { 255, 255, 255 } }, stone = { "Limestone", "", { 124, 128, 128 } }, drywall = { "Rock", "M6G_Rock", { 255, 255, 255 } }, ditch = { "Concrete", "M1_ConcreteWet", { 190, 194, 198 } }, road = { "Asphalt", "M1_AsphaltWet", { 220, 224, 228 } }, log = { "Wood", "HitWood", { 92, 80, 70 } },
	hedge = { "LeafyGrass", "", { 92, 120, 88 } }, lime = { "Plaster", "Hs_T_Lime", { 216, 222, 224 } }, peeled = { "Plaster", "Hs_T_Peeled", { 186, 192, 196 } }, wallpaper = { "Plaster", "Hs_T_Wallpaper", { 176, 192, 200 } }, tilewall = { "Marble", "Hs_T_TileWhite", { 206, 214, 218 } },
	stonefloor = { "Slate", "Hs_T_FloorClay", { 140, 150, 158 } }, claytile = { "Slate", "Hs_T_FloorClay", { 146, 158, 170 } }, check = { "Marble", "Hs_T_FloorCheck", { 220, 226, 230 } }, marble = { "Marble", "", { 206, 204, 198 } }, boards = { "WoodPlanks", "Hs_T_FloorWood", { 226, 226, 230 } },
	carpet = { "Fabric", "HitFabric", { 46, 52, 62 } }, concrete = { "Concrete", "M1_ConcreteDry", { 235, 240, 244 } }, roof = { "Slate", "Hs_T_FloorClay", { 118, 128, 138 } }, tiles = { "Slate", "", { 84, 80, 80 } }, iron = { "Metal", "HitMetal", { 60, 64, 68 } }, glass = { "Glass", "", { 150, 176, 196 } },
}
local OFF = { CanCollide = false, CanQuery = false }
local function attrs(p, t)
	for k, v in t or {} do
		p:SetAttribute(k, v)
	end
	return p
end
local function unseen(p) -- its look stands in front of it: feet, bullets and eyes stop here
	p.Transparency, p.CastShadow = 1, false
	p:SetAttribute("Surface", true)
end

-- ===== floors, walls
for _, b in L.boxes do
	local r = b.b
	local p = M:box(r[1], r[2], r[3], r[4], r[5], r[6], LOOK[b.look], b.f or "Ground", b.n, b.solid == false and OFF or nil)
	if b.noise then
		p:SetAttribute("Noise", b.noise)
	end
	if b.look == "glass" then -- a closed window: feet and shoulders stop, light and looks go through
		p.Transparency, p.CanCollide, p.CanQuery = 1, true, false
	elseif b.see == false then
		unseen(p)
	elseif b.f == "Buildings" or p.Size.Magnitude > 20 then
		p.CastShadow = true
	end
end

-- ===== slopes and stairs: the ramp carries the feet, the steps are to look at
local TURN = { ["+z"] = 0, ["-z"] = 180, ["+x"] = 90, ["-x"] = -90 }
for _, w in L.wedges do
	local r = w.b
	local l = LOOK[w.look]
	local long = string.sub(w.up, 2) == "x"
	local size = if long then V(r[6] - r[5], r[4] - r[3], r[2] - r[1]) else V(r[2] - r[1], r[4] - r[3], r[6] - r[5])
	local p = K.new("WedgePart", nil, { Name = w.n, Anchored = true, CanTouch = false, CastShadow = not w.hidden, Size = size, Transparency = if w.hidden then 1 else 0, Material = Enum.Material[l[1]], MaterialVariant = l[2], Color = Color3.fromRGB(table.unpack(l[3])) })
	p.CFrame = CF((r[1] + r[2]) / 2, (r[3] + r[4]) / 2, (r[5] + r[6]) / 2) * CFrame.Angles(0, rad(TURN[w.up]), 0)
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

-- ===== finished models
local LOOKS = L.models
local KIND = { Wood = "WoodPlanks", Metal = "Metal", Stone = "Limestone", stone = "Limestone", Cloth = "Fabric", Ceramic = "Marble", Plastic = "Plastic", Glass = "Glass", Paper = "Cardboard", Plant = "LeafyGrass" } -- what a bullet hits
local function dress(p, d, tint, double)
	if d.C then
		p.Material = Enum.Material.SmoothPlastic
		p.TextureID = K.url(d.C)
		local a = Instance.new("SurfaceAppearance")
		a.ColorMap = K.url(d.C)
		a.NormalMap = if d.N then K.url(d.N) else ""
		a.RoughnessMap = if d.R then K.url(d.R) else ""
		if d.alpha then
			a.AlphaMode = Enum.AlphaMode.Transparency
			p.Transparency = 0.02
		end
		if tint then
			a.Color = Color3.fromRGB(table.unpack(tint))
		end
		a.Parent = p
	else
		p.Material, p.Color = Enum.Material[d.mat], Color3.fromRGB(table.unpack(tint or d.col))
	end
	if d.tr then
		p.Transparency = d.tr
	end
	p.DoubleSided = double == true
end
local function meshes(name, only, hide, scale) -- the chosen meshes of a model at its own zero, dressed. Returns { mesh name = part }
	local look, out = LOOKS[name], {}
	for mesh, d in look.m do
		if (not only or table.find(only, mesh)) and not (hide and table.find(hide, mesh)) then
			local p = K.mesh(name .. "/" .. mesh)
			p.Name = mesh
			local at = K.ids[name .. "/" .. mesh].at
			if scale then
				p.Size *= V(scale[1], scale[2], scale[3])
				at = { at[1] * scale[1], at[2] * scale[2], at[3] * scale[3] }
			end
			p.CFrame = CF(at[1], at[2], at[3])
			out[mesh] = p
		end
	end
	return out
end
local function whole(p) -- one thing of L.put
	local look = LOOKS[p.m]
	local s = p.s
	local at = CF(table.unpack(p.at)) * CFrame.Angles(0, rad(p.yaw), rad(p.roll or 0))
	local o = K.new("Model", nil, { Name = p.name or p.m })
	local big = 0
	for mesh, x in meshes(p.m, p.only, p.hide, s) do
		dress(x, look.m[mesh], p.tint, look.ds)
		local t = p.turn and p.turn[mesh]
		if t then -- a wing or drawer that stands open: hinge, axis, degrees (or studs when it slides)
			local axis, hinge = V(t[4], t[5], t[6]), CF(t[1], t[2], t[3])
			x.CFrame = if t[8] == "slide" then CF(axis * t[7]) * x.CFrame else hinge * CFrame.fromAxisAngle(axis, rad(t[7])) * hinge:Inverse() * x.CFrame
		end
		x.CFrame = at * x.CFrame
		if p.neon and table.find(p.neon, mesh) then
			x:FindFirstChildOfClass("SurfaceAppearance"):Destroy()
			x.TextureID, x.Material, x.Color, x.Name = "", Enum.Material.Neon, Color3.fromRGB(236, 224, 200), "Glass"
		end
		big = math.max(big, x.Size.Magnitude)
		x.CastShadow = x.Size.Magnitude > 2.4 and x.Transparency < 0.2 and x.Material ~= Enum.Material.Neon and not p.far
		if p.far and p.f ~= "Houses" and x.Size.Magnitude > 8 then
			x.CastShadow = false
		end
		x.Parent = o
	end
	o.WorldPivot = at
	local function solid(b)
		local k = s or { 1, 1, 1 }
		local w = M:part(V(b[4] * k[1], b[5] * k[2], b[6] * k[3]), at * CF(b[1] * k[1], b[2] * k[2], b[3] * k[3]) * CFrame.Angles(0, rad(b[7]), 0), { 90, 84, 78 }, KIND[look.kind] or "Metal", o, { Name = "Solid", Transparency = 1 })
		w:SetAttribute("Surface", true)
	end
	local one = p.solid and #look.col == 1 and #o:GetChildren() == 1 and o:FindFirstChildWhichIsA("MeshPart")
	if one then
		local b, k = look.col[1], s or { 1, 1, 1 }
		local want, have = V(b[4] * k[1], b[5] * k[2], b[6] * k[3]), one.Size
		one = b[7] == 0 and (want - have):Abs().X < 0.7 and (want - have):Abs().Y < 0.7 and (want - have):Abs().Z < 0.7 and one
	end
	if one then -- a body that is about one box: the mesh itself stops feet and bullets
		one.CanCollide, one.CanQuery, one.Material = true, true, Enum.Material[KIND[look.kind] or "Metal"]
	elseif p.solid then
		for _, b in look.col do
			solid(b)
		end
	elseif p.body then -- small thing that breaks: a bullet needs something to meet
		local cf, size = o:GetBoundingBox()
		M:part(size, cf, { 90, 84, 78 }, "Glass", o, { Name = "Solid", Transparency = 1, CanCollide = false })
	end
	for n, q in p.seats or {} do -- a vehicle: looks along -Z, with the places to sit
		M:part(V(1.6, 0.2, 1.6), at * CF(table.unpack(q)), { 40, 42, 46 }, "Fabric", o, { Name = n, CanCollide = false, CanQuery = false, Transparency = 1 })
	end
	attrs(o, p.attr)
	if p.id then
		o:SetAttribute("Id", p.id)
	end
	M.meshes += 1
	return o
end
local bodies = {} -- lamp id -> its bodies
local Tags = game:GetService("CollectionService")
for _, p in L.put do
	local o = whole(p)
	if p.lamp then
		bodies[p.lamp] = bodies[p.lamp] or {}
		table.insert(bodies[p.lamp], o)
	else
		o.Parent = F[p.f or "Things"]
		if p.dark then -- its small light dies with the house
			for _, x in o:GetChildren() do
				if x:IsA("BasePart") and x.Material == Enum.Material.Neon then
					x.Color = Color3.fromRGB(226, 208, 176)
					attrs(x, { Flag = "dark_house", Kind = "dark", Delay = 0.1 })
				end
			end
		end
		if p.q then
			Tags:AddTag(o, "Q" .. p.q)
		end
	end
end

-- ===== small things made of parts
for i, b in L.bits do
	local p = M:part(V(table.unpack(b.size)), CF(table.unpack(b.at)) * CFrame.Angles(0, rad(b.ry or 0), 0) * CFrame.Angles(0, 0, rad(b.rz or 0)) * CFrame.Angles(rad(b.rx or 0), 0, 0), b.col, b.mat, b.f or "Props", { CanCollide = b.solid == true, CanQuery = b.solid == true, Transparency = b.tr or 0, MaterialVariant = b.var or "" })
	if b.shape then
		p.Shape = Enum.PartType[b.shape]
	end
	if b.tr == 1 then
		unseen(p)
	end
	p.CastShadow = p.Size.Magnitude > 5 and b.tr ~= 1 and b.size[2] > 0.3
	if b.q then
		Tags:AddTag(p, "Q" .. b.q)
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
	local still = m.attr.Kind == nil or #m.attr > 0
	local o = K.new("Model", if still then F.Houses else F.Moving, { Name = m.n })
	o.WorldPivot = CF(table.unpack(m.pivot))
	for _, q in m.parts do
		local soft = q.solid == false
		M:part(V(table.unpack(q.size)), V(table.unpack(q.at)), q.col, q.mat, o, { Name = q.n, CanCollide = not soft, CanQuery = not soft, Transparency = q.tr or 0, CastShadow = m.attr.Kind == "door" })
	end
	if m.quad then -- a pane seen from outside only: from inside you look through its back
		local p = K.mesh(m.quad.m .. "/" .. m.quad.mesh)
		p.Size = V(m.quad.w, m.quad.h, p.Size.Z)
		p.CFrame = CF(table.unpack(m.pivot)) * CFrame.Angles(0, rad(m.quad.yaw), 0)
		p.Material, p.Color = if m.quad.mesh == "Lit" then Enum.Material.Neon else Enum.Material.Glass, Color3.fromRGB(table.unpack(m.quad.col))
		p.Parent = o
	end
	if m.fin then
		local f = m.fin
		local at = CF(table.unpack(f.at)) * CFrame.Angles(0, rad(f.yaw), 0)
		for mesh, p in meshes(f.m, f.only) do
			dress(p, LOOKS[f.m].m[mesh], nil, LOOKS[f.m].ds)
			p.CFrame = at * p.CFrame
			p.CastShadow = m.attr.Kind == "door" and p.Transparency < 0.2
			p.Parent = o
		end
		if f.solid then
			local b = f.solid
			local w = M:part(V(b[4], b[5], b[6]), at * CF(b[1], b[2], b[3]), { 90, 72, 58 }, if string.find(f.m, "Gate") or f.m == "DoorSteel" then "Metal" else "WoodPlanks", o, { Name = "Solid", Transparency = 1 })
			w:SetAttribute("Surface", true)
		end
		o.WorldPivot = at * CF(table.unpack(f.hinge))
	end
	local a = table.clone(m.attr)
	if a.Tilt then
		a.Open = CFrame.Angles(rad(a.Tilt[1]), rad(a.Tilt[2]), rad(a.Tilt[3]))
		a.Tilt, a.Angle = nil, nil
	end
	attrs(o, a)
end

-- ===== lamps. zone "house" dies at the main switch, "battery" burns when its flag is set, "sky" always
for _, l in L.lamps do
	local h = M:lamp(l.id, l.pos, l.color, l.brightness, l.range, l.angle, if l.aim then V(table.unpack(l.aim)) else nil, l.zone, l.flicker, l.shadow)
	local light = h:FindFirstChildWhichIsA("Light", true)
	attrs(light, { Kind = l.kind, Lit = l.lit })
	if l.flag then
		light:SetAttribute("Flag", l.flag)
		light.Enabled = false
	end
	for _, o in bodies[l.id] or {} do
		for _, x in o:GetDescendants() do
			if x:IsA("BasePart") then
				x.CastShadow = false -- the light hangs inside of it
			end
		end
		o.Parent = h
	end
	if not l.finished and l.kind ~= "moon" then
		M:part(V(0.3, 0.3, 1.1), V(table.unpack(l.pos)) + V(0, 0.2, 0), l.color, if l.flag then "Glass" else "Neon", h, { Name = "Glass", CanCollide = false, CanQuery = false })
	end
end

-- ===== marks, areas, uses, ways of cars, sounds: invisible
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
for _, u in L.sounds do
	hint(V(0.4, 0.4, 0.4), CF(table.unpack(u.at)), "Sounds", u.n, u.attr)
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
