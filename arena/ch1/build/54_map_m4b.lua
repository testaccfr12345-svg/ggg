-- Map_M4b: the ride of Mission 4. Rosa's van stands still at 0,0,0 (front to -z), StreetLoop moves the street, the bridge and three cars behind its open doors.
-- All numbers: maps/Map_M4b/layout.json (written by make_layout.py). Shapes: M4b_* (make_meshes.py), van: models/docks. What everything is for: maps/Map_M4b/README.md
local V, CF = Vector3.new, CFrame.new
local D, SHOP = K.data("layout.json"), K.data("models.json")
local Loop = K.require("StreetLoop.lua")
local M = K.map("Map_M4b")
for _, n in { "Moving", "Loop", "Marks", "Areas", "Uses", "Paths" } do
	M.F[n] = K.new("Folder", M.map, { Name = n })
end
local NO = { CanCollide = false, CanQuery = false }
local function rgb(c)
	return Color3.fromRGB(c[1], c[2], c[3])
end
local LOOK = { -- material, picture, colour
	BrickSoot = { "Brick", "M1_BrickSoot" }, BrickGrey = { "Brick", "M1_BrickGrey" }, Plaster = { "Concrete", "M1_Plaster" }, Concrete = { "Concrete", "M1_ConcreteWet" }, Dirt = { "Concrete", "M1_ConcreteWet", { 116, 112, 106 } },
	Tin = { "CorrodedMetal", "HitRust", { 128, 136, 142 } }, Rust = { "CorrodedMetal", "HitRust", { 142, 104, 88 } }, Steel = { "Metal", "HitMetal", { 74, 88, 92 } }, Dark = { "Metal", "HitMetal", { 34, 37, 40 } }, Wire = { "SmoothPlastic", "", { 22, 24, 27 } },
	TarpA = { "Fabric", "HitFabric", { 74, 98, 112 } }, TarpB = { "Fabric", "HitFabric", { 128, 74, 62 } }, Mesh = { "Metal", "HitMetal", { 108, 116, 120 }, 0.62 },
	Yellow = { "Fabric", "HitFabric", { 206, 164, 62 } }, Asphalt = { "Asphalt", "M1_AsphaltWet" },
	WarmWindow = { "Neon", "", { 214, 164, 104 } }, ColdWindow = { "Neon", "", { 126, 154, 168 } }, Bulb = { "Neon", "", { 255, 214, 150 } }, TubeLight = { "Neon", "", { 204, 255, 226 } }, ColdLamp = { "Neon", "", { 214, 228, 255 } }, RedNeon = { "Neon", "", { 232, 66, 52 } },
}
local SKIN = { Road = "M1_AsphaltWet", Deck = "M1_AsphaltWet", Walk = "M1_SlabWet", Land = { "Concrete", { 74, 76, 78 } }, Paint = { "SmoothPlastic", { 150, 150, 142 } }, Steel = { "Metal", { 70, 88, 90 } }, Rail = { "Metal", { 96, 110, 112 } }, HeapA = { "Salt", { 196, 200, 204 } }, HeapB = { "Salt", { 186, 191, 196 } } }
local function dress(p)
	local s = SKIN[p.Name]
	if type(s) == "string" then
		p.Material = Enum.Material[if s == "M1_SlabWet" then "Concrete" else "Asphalt"]
		K.skin(p, s)
	else
		p.Material, p.Color = Enum.Material[s[1]], rgb(s[2])
	end
	return p
end
-- a box only for bullets: 0.9 see-through = sparks and dust, but no hole that would hang in the air while the thing drives on. StreetLoop does not draw it at all
local function hit(size, cf, material, folder, name)
	local p = M:part(size, cf, { 90, 92, 94 }, material, folder, { Name = name or "Hit", Transparency = 0.9, CanCollide = false, CanQuery = true })
	p:SetAttribute("Hit", true)
	return p
end
local function pin(model, at) -- the part that says where the whole thing is
	model.PrimaryPart = M:part(V(0.2, 0.2, 0.2), at, { 0, 0, 0 }, "SmoothPlastic", model, { Name = "Root", Transparency = 1, CanCollide = false, CanQuery = false })
	return model
end

-- ===== the street: every piece is a Model, its pivot is where it begins, it runs along -z =====
local function piece(name, d)
	local m = K.new("Model", M.F.Loop, { Name = name })
	for k, v in { Length = d.length, Turn = d.turn, Kind = d.kind, SideU = d.side and d.side[1], SideX = d.side and d.side[2] } do
		m:SetAttribute(k, v)
	end
	m.WorldPivot = CF()
	local shape = K.model(d.mesh)
	for _, p in shape:GetChildren() do
		dress(p).Parent = m
	end
	local function at(u, x, y, yaw)
		return Loop.pose(d.length, d.turn, u) * CF(x, y, 0) * CFrame.Angles(0, math.rad(yaw or 0), 0)
	end
	for _, b in d.boxes do
		local kind, u, x, y, w, h, l, look, yaw = table.unpack(b)
		local s = LOOK[look]
		local p = M:part(V(w, h, l), at(u, x, y + h / 2, yaw), s[3] or { 255, 255, 255 }, s[1], m, { Name = kind, MaterialVariant = s[2], Transparency = s[4] or 0, CanCollide = false, CanQuery = false })
		p.CastShadow = false
	end
	for _, t in d.models do
		local cf = at(t.u, t.x, t.y, t.yaw)
		if t.model == "StreetLamp" then
			for _, p in K.finished("StreetLamp"):GetChildren() do
				if p:IsA("MeshPart") then
					p.CFrame, p.CastShadow = cf * p.CFrame, false
					K.off(p).Parent = m
				end
			end
		else
			local p = dress(K.mesh(t.model))
			p.CFrame = cf * CF(0, p.Size.Y / 2 - 0.6, 0)
			p.Parent = m
		end
	end
	for _, l in d.lamps do -- StreetLoop has five real lights and hands them from lamp to lamp
		local cf = at(l.u, l.x, l.y)
		local aim = l.aim and cf:VectorToWorldSpace(V(table.unpack(l.aim))) or -Vector3.yAxis
		local p = M:part(V(0.2, 0.2, 0.2), CFrame.lookAt(cf.Position, cf.Position + aim, if math.abs(aim.Unit.Y) > 0.99 then Vector3.zAxis else Vector3.yAxis), l.color, "SmoothPlastic", m, { Name = "Light", Transparency = 1, CanCollide = false, CanQuery = false })
		for k, v in { U = l.u, Color = rgb(l.color), Bright = l.bright, Range = l.range, Angle = l.angle } do
			p:SetAttribute(k, v)
		end
	end
	for _, h in d.hits do
		hit(V(h[5], h[6], h[7]), at(h[2], h[3], h[4] + h[6] / 2), h[1], m)
	end
	return m
end
for name, d in D.pieces do
	piece(name, d)
end
-- as the map stands before anybody drives: the first pieces behind and before the van, the others far under it
local function stand(list, back)
	local frame, all = CF(), {}
	local s = 0
	for _, name in list do
		local d = D.pieces[name]
		table.insert(all, { name, frame })
		s += d.length
		frame *= Loop.pose(d.length, d.turn, d.length)
	end
	local last = D.pieces[list[#list - 1]]
	local here = all[#all - 1][2] * Loop.pose(last.length, last.turn, back)
	for _, e in all do
		M.F.Loop[e[1]]:PivotTo(here:Inverse() * e[2])
	end
end
for name in D.pieces do
	M.F.Loop[name]:PivotTo(CF(0, -600, 0))
end
stand({ "BendB", "Salt", "Market", "BendA" }, D.loop.StartAt)
for k, v in D.loop do
	M.map:SetAttribute(k, v)
end

-- ===== the van =====
local info
for _, e in SHOP.models do
	info = e.name == "RosaVan" and e or info
end
local vanModel = K.new("Model", M.F.Moving, { Name = "Van" })
local shell = K.model("RosaVan", "Precise")
for _, p in shell:GetChildren() do
	local h = info.meshes[p.Name]
	if h.set then
		p.Material = Enum.Material.Metal
		K.skin(p, h.set)
	else
		p.Material, p.Color, p.Transparency = Enum.Material.Glass, rgb(h.color), h.transparency
	end
	p.CastShadow = p.Name == "Body" or p.Name == "Cargo"
	p.Parent = vanModel
end
for _, c in info.colliders do -- floor, walls, benches: they carry and stop the player. The doors only stop bullets, StreetLoop turns them
	local size, cf = V(table.unpack(c.size)), CF(table.unpack(c.at)) * CFrame.Angles(0, math.rad(c.yaw or 0), 0)
	if c.part == "DoorRL" or c.part == "DoorRR" then
		hit(size, cf, "Metal", vanModel, "Solid" .. c.part)
	else
		local w = M:part(size, cf, { 70, 72, 74 }, "Metal", vanModel, { Name = "Solid", Transparency = 1 })
		w:SetAttribute("Surface", true)
	end
end
for name, at in { SeatD = info.attributes.Seats.Driver, SeatP = info.attributes.Seats.Passenger } do -- where Rosa sits
	M:part(V(1.6, 0.2, 1.6), CF(at[1], at[2] - 0.1, at[3]), { 40, 42, 46 }, "Fabric", vanModel, { Name = name, Transparency = 1, CanCollide = false, CanQuery = false })
end
local strap = K.new("Model", M.F.Moving, { Name = "Strap" }) -- the loop you hang on when he rams
M:part(V(0.08, 1.5, 0.3), V(2.62, 7.25, 5.8), { 96, 84, 58 }, "Fabric", strap, { Name = "Band", CanCollide = false, CanQuery = false })
M:bar(V(2.5, 6.5, 5.5), V(2.5, 6.5, 6.1), 0.17, { 40, 42, 44 }, "Metal", strap)
local cap = K.new("Model", M.F.Moving, { Name = "CapFloor" }) -- Marco's cap in the salt: there once the flag capfloor is set, until he picks it up
cap:SetAttribute("Kind", "show")
cap:SetAttribute("Flag", "capfloor")
M:part(V(0.95, 0.5, 0.95), V(1.3, 2.62, 2.0), { 142, 38, 34 }, "Fabric", cap, { Name = "Crown", CanCollide = false, CanQuery = false })
M:part(V(0.8, 0.08, 0.6), V(1.3, 2.42, 1.35), { 118, 32, 30 }, "Fabric", cap, { Name = "Peak", CanCollide = false, CanQuery = false })
local tower = K.new("Model", M.F.Moving, { Name = "ChurchTower" }) -- arrival: through the wet windshield stands the tower with the bell. Set `tower` when the van is slow
tower:SetAttribute("Kind", "show")
tower:SetAttribute("Flag", "tower")
M:part(V(13, 44, 13), V(9, 22, -128), { 104, 104, 100 }, "Concrete", tower, { Name = "Shaft", CanCollide = false, CanQuery = false })
M:part(V(5, 8, 13.4), V(9, 34, -128), { 214, 164, 104 }, "Neon", tower, { Name = "BellWindow", CanCollide = false, CanQuery = false })
M:part(V(34, 20, 30), V(-14, 10, -140), { 96, 96, 94 }, "Concrete", tower, { Name = "Nave", CanCollide = false, CanQuery = false })
pin(vanModel, CF())
M:lamp("V1", V(0, 7.9, 1.75), { 255, 218, 164 }, 0.9, 15, 0, nil, "VAN", "no", 0)
for _, w in { { -3, 3, 2, 8.4, 8.7, 9 } } do -- nobody falls out of the back
	M:wall(table.unpack(w))
end

-- ===== the hunters =====
for name, c in D.cars do
	local m = K.finished(c.model)
	m.Name = name
	for _, p in m:GetChildren() do
		if p.Name == "Solid" or p.Name == "Dark" then
			p:Destroy()
		elseif p:IsA("MeshPart") then
			K.off(p)
			local s = p:FindFirstChildOfClass("SurfaceAppearance")
			if c.tint and s and p.Name == "Body" then
				s.Color = rgb(c.tint)
			end
		end
	end
	for k in m:GetAttributes() do -- it is no parked car that howls when it is hit
		m:SetAttribute(k, nil)
	end
	local n = c.nose
	hit(V(6.2, 1.9, 2 * n - 1.4), V(0, 1.75, 0.2), "Metal", m, "Shell") -- sparks, no harm
	hit(V(5, 1.5, 7), V(0, 3.45, 1.2), "Glass", m, "Cabin") -- before the men: nobody in there is ever hit
	hit(V(3.9, 2.1, 2.6), V(0, 1.95, -n + 1.0), "Metal", m, "Radiator")
	hit(V(1.4, 1.9, 1.6), V(-2.75, 0.98, -n + 0.6), "Plastic", m, "TireL") -- as he sits in it. From the front one sees little of them, so the box stands before the wheel
	hit(V(1.4, 1.9, 1.6), V(2.75, 0.98, -n + 0.6), "Plastic", m, "TireR")
	M:part(V(1, 0.2, 1), V(-5.4, 1.4, -1.2), { 0, 0, 0 }, "SmoothPlastic", m, { Name = "Stand", Transparency = 1, CanCollide = false, CanQuery = false }) -- he got out and stands beside his door
	for _, x in { -1.7, 1.7 } do
		M:part(V(1.1, 0.34, 0.12), V(x, 1.9, -n - 0.02), { 236, 222, 190 }, "Neon", m, { Name = "Eye", CanCollide = false, CanQuery = false })
	end
	for seat, x in { SeatD = -1.25, SeatP = 1.25 } do
		M:part(V(1.4, 0.2, 1.4), V(x, 1.5, 0), { 30, 30, 32 }, "Fabric", m, { Name = seat, Transparency = 1, CanCollide = false, CanQuery = false })
	end
	pin(m, CF())
	for k, v in { Chase = true, Nose = n, Lane = c.lane, Near = c.near, Far = c.far, Dark = c.dark == true } do
		m:SetAttribute(k, v)
	end
	m.Parent = M.F.Moving
	m:PivotTo(CF(table.unpack(c.park)))
end

-- ===== under and around =====
local ground = M:part(V(150, 1, 330), V(0, -0.6, 175), { 60, 62, 66 }, "Asphalt", "Ground", { Name = "Under", Transparency = 0.9 }) -- stands still under the road: dust of bullets
ground:SetAttribute("Hit", true)
M:part(V(1600, 1, 1600), V(0, -15, 0), { 18, 26, 32 }, "SmoothPlastic", "Ground", { Name = "Water", CanCollide = false, CanQuery = false })

-- ===== places =====
for n, m in D.marks do
	if n ~= "PlayerStart" then
		M:part(V(1, 0.4, 1), CFrame.lookAt(V(m[1], m[2] + 0.2, m[3]), V(m[4], m[2] + 0.2, m[5])), { 255, 200, 60 }, "Neon", "Marks", { Name = n, Transparency = 1, CanCollide = false, CanQuery = false })
	end
end
local s = D.marks.PlayerStart
M:start(V(s[1], s[2] + 0.1, s[3]), V(s[4], 0, s[5]))
for n, a in D.areas do
	M:part(V(a[2] - a[1], a[4] - a[3], a[6] - a[5]), V((a[1] + a[2]) / 2, (a[3] + a[4]) / 2, (a[5] + a[6]) / 2), { 80, 200, 120 }, "ForceField", "Areas", { Name = n, Transparency = 1, CanCollide = false, CanQuery = false })
end
for n, u in D.uses do
	local p = M:part(V(0.4, 0.4, 0.4), V(table.unpack(u.at)), { 230, 90, 60 }, "Neon", "Uses", { Name = n, Transparency = 1, CanCollide = false, CanQuery = false })
	for k, v in u do
		if k ~= "at" then
			p:SetAttribute(k, v)
		end
	end
end
for n, list in D.paths do
	local f = K.new("Folder", M.F.Paths, { Name = n })
	for i, p in list do
		M:part(V(1, 0.4, 1), V(p[1], p[2] + 0.2, p[3]), { 60, 120, 230 }, "Neon", f, { Name = tostring(i), Transparency = 1, CanCollide = false, CanQuery = false })
	end
end
-- sound: a tin room on wheels, rain on its roof
local room = M:part(V(6, 5.8, 11), V(0, 5.3, 3.2), { 0, 0, 0 }, "SmoothPlastic", "Fx", { Name = "RoomVan", Transparency = 1, CanCollide = false, CanQuery = false })
room:SetAttribute("Room", "van")
local roof = M:part(V(0.2, 0.2, 0.2), V(0, 8.3, 3), { 0, 0, 0 }, "SmoothPlastic", "Fx", { Name = "RainOnRoof", Transparency = 1, CanCollide = false, CanQuery = false })
roof:SetAttribute("Noise", "spot_metal")
roof:SetAttribute("Rain", true)

-- ===== light and the one line that starts the ride =====
local look = {}
for k, v in D.look do
	look[k] = if type(v) == "table" then rgb(v) else v
end
M:look(look)
M:sky("M1_SkySide", "M1_SkyUp", "M1_SkyDown")
K.new("Script", M.F.Fx, { Name = "StartLoop", RunContext = Enum.RunContext.Client, Source = [[
-- the street belongs to this map: it begins when the map stands in the world and ends with it
local map = script:FindFirstAncestorOfClass("Model")
if map and map:IsDescendantOf(workspace) then
	local Loop = require(game:GetService("ReplicatedStorage"):WaitForChild("StreetLoop"))
	while map.Parent and #map:GetDescendants() < (map:GetAttribute("Count") or 0) do -- all of it has to be here
		task.wait()
	end
	if map.Parent then
		Loop.start(map)
		map.AncestryChanged:Connect(function()
			if not map:IsDescendantOf(workspace) then
				Loop.stop()
			end
		end)
	end
end
]] })
M:done()
