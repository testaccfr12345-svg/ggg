-- Map_Hideout: Marco's burnt shop between the missions (H1 to H6): his street, Sal's diner, the shop inside, the lane behind it.
-- Every place and number: arena/ch1/maps/Map_Hideout/data.py (python3 make.py writes layout.json out of it). What is where, and what every flag does: maps/Map_Hideout/README.md
-- The street has the numbers of Map_M1. Road -0.6, sidewalks and floors 0. A model that is not in the asset table yet is a grey box of its size
local V, CF, A = Vector3.new, CFrame.new, CFrame.Angles
local rad = math.rad
local RS = game:GetService("ReplicatedStorage")
local L, CAT = K.data("layout.json"), K.data("catalog.json")
local M = K.map("Map_Hideout")
local F = M.F
for _, n in { "Moving", "Marks", "Areas", "Uses", "Paths", "Cams", "Skies" } do
	F[n] = K.new("Folder", M.map, { Name = n })
end

local LOOK = {
	AsphaltWet = { "Asphalt", "M1_AsphaltWet" }, SlabWet = { "Concrete", "M1_SlabWet" }, ConcreteWet = { "Concrete", "M1_ConcreteWet" }, ConcreteDry = { "Concrete", "M1_ConcreteDry" }, Trim = { "Concrete", "M1_ConcreteWet", { 200, 204, 208 } },
	BrickSoot = { "Brick", "M1_BrickSoot" }, BrickGrey = { "Brick", "M1_BrickGrey" }, Plaster = { "Concrete", "M1_Plaster" }, Plain = { "Plaster", "" }, Tiles = { "CeramicTiles", "" }, Steel = { "Metal", "HitMetal" }, Wood = { "Wood", "HitWood" },
}
local HIDDEN = { CanCollide = false, CanQuery = false, Transparency = 1 }
local GREY = { 128, 130, 132 }
local function v3(t)
	return V(t[1], t[2], t[3])
end
local function attr(o, t)
	for k, v in t or {} do
		o:SetAttribute(k, v)
	end
	return o
end
local function look(name, color)
	local l = LOOK[name] or error("no look " .. tostring(name))
	return { l[1], l[2], color or l[3] }
end
local function body(name, b, material, folder, i) -- an invisible box, b[i ..] = x0, x1, y0, y1, z0, z1
	i = i or 1
	local p = M:part(V(b[i + 1] - b[i], b[i + 3] - b[i + 2], b[i + 5] - b[i + 4]), V((b[i] + b[i + 1]) / 2, (b[i + 2] + b[i + 3]) / 2, (b[i + 4] + b[i + 5]) / 2), { 84, 80, 76 }, material or "Concrete", folder, { Transparency = 1 })
	p.Name = name
	return p
end

-- ===== ground, houses (bodies nobody sees), walls one sees
for _, g in L.ground do
	M:box(g[3], g[4], g[5], g[6], g[7], g[8], look(g[2], g[9]), "Ground", g[1])
end
for _, h in L.houses do
	attr(M:house(h[2], h[3], h[4], h[5], h[6], h[7], LOOK[h[8]][1], h[1]), { Slam = "wall" })
end
for _, w in L.walls do
	attr(M:box(w[3], w[4], w[5], w[6], w[7], w[8], look(w[2], w[9]), "Buildings", w[1]), { Slam = "wall" })
end
for _, b in L.far do
	M:part(v3(b[2]), v3(b[1]), { 40, 44, 50 }, "Concrete", "Buildings", { CanCollide = false, CanQuery = false })
end

-- the shop inside looks like RS.Sets.ShopBurnt (job STAGE, 40_film_sets.lua). Where a part of the set has the name of a wall here, the set is what one sees and the wall is its body
local HOME = CF(L.shopOrigin[1], L.shopOrigin[2], L.shopOrigin[3])
local set = RS:FindFirstChild("Sets") and RS.Sets:FindFirstChild("ShopBurnt")
local inside = set and set:FindFirstChild("Inside")
local shown = {}
if inside then
	local m = K.new("Model", F.Things, { Name = "ShopInside" })
	local want = {}
	for _, w in L.shop do
		want[w[1]] = look(w[2], w[9])
	end
	for _, p in inside:GetChildren() do
		if want[p.Name] and p:IsA("BasePart") then
			local c = K.off(p:Clone())
			c.CFrame, c.Anchored, c.CastShadow = HOME * p.CFrame, true, true
			local l = want[p.Name]
			c.Material, c.MaterialVariant = Enum.Material[l[1]], l[2]
			if l[3] then
				c.Color = Color3.fromRGB(l[3][1], l[3][2], l[3][3])
			end
			c.Parent = m
			shown[p.Name] = true
		end
	end
end
for _, w in L.shop do
	local p = attr(M:box(w[3], w[4], w[5], w[6], w[7], w[8], look(w[2], w[9]), "Buildings", w[1]), { Slam = "wall" })
	p.Transparency = if shown[w[1]] then 1 else 0
end

-- ===== the edge
for _, e in L.edge do
	attr(M:wall(e[2], e[3], e[4], e[5], e[6], e[7]), { Edge = e[1] })
end
for _, e in L.edgeflag do -- an edge that goes away with a flag
	attr(M:wall(e[2], e[3], e[4], e[5], e[6], e[7]), e[8]).Name = "Edge" .. e[1]
end

-- ===== lamps, then the finished fronts and things (a lamp body hangs itself into its lamp)
for _, l in L.lamps do
	local h = M:lamp(l.id, v3(l.pos), l.color, l.brightness, l.range, l.angle, if l.aim then v3(l.aim) else nil, l.zone, l.flicker, l.shadow)
	attr(h:FindFirstChildWhichIsA("Light", true), { Kind = l.kind, Flag = l.flag })
end
local function dress(p, s) -- s: set (pictures) | col, mat, tr | neon
	if s.neon then
		p.Material, p.Color = Enum.Material.Neon, Color3.fromRGB(s.neon[1], s.neon[2], s.neon[3])
		p:SetAttribute("LitOrder", s.order or 0)
	elseif s.set and K.has(s.set .. "_C") then
		p.Material = Enum.Material[s.mat or "Concrete"]
		K.skin(p, s.set, { alpha = s.alpha })
		if s.alpha then
			p.Transparency = s.tr or 0.02
		end
	else
		local c = s.col or GREY
		p.Material, p.Color, p.Transparency = Enum.Material[s.mat or "SmoothPlastic"], Color3.fromRGB(c[1], c[2], c[3]), s.tr or 0
	end
end
local function front(t) -- S = left lower corner seen from outside, n = where it looks: { x, z, nx, nz }
	return CFrame.lookAt(V(t[1], 0, t[2]), V(t[1] + t[3], 0, t[2] + t[4]))
end
for _, f in L.fronts do
	local at = if f.from then CF(0, f.y or 0, 0) * front(f.to) * front(f.from):Inverse() else CF()
	if f.look then -- a front of our own with the pictures of a finished one
		if K.has(f.model) then
			local m = K.model(f.model)
			for _, p in m:GetChildren() do
				dress(p, CAT[f.look].meshes[p.Name] or {})
				p.CastShadow = false
				M.meshes += 1
			end
			m.Name = f.name or string.gsub(f.look, "^House_", "")
			m.Parent = F.Houses
		end
	else
		M:put(f.model, at, { folder = "Houses", name = f.name })
	end
end
-- a finished front brings a dark body behind its windows: it must not stand in a room of ours. What is over, beside and behind the room stays
for _, m in F.Houses:GetChildren() do
	local d = m:FindFirstChild("Dark")
	for _, r in d and d:IsA("BasePart") and L.rooms or {} do
		local w, h = d.CFrame, d.Size / 2
		local ext = V(math.abs(w.RightVector.X) * h.X + math.abs(w.LookVector.X) * h.Z, h.Y, math.abs(w.RightVector.Z) * h.X + math.abs(w.LookVector.Z) * h.Z)
		local lo, hi, a, b = d.Position - ext, d.Position + ext, V(r[1], r[3], r[5]), V(r[2], r[4], r[6])
		if math.min(hi.X - a.X, b.X - lo.X, hi.Y - a.Y, b.Y - lo.Y, hi.Z - a.Z, b.Z - lo.Z) < 0.05 then
			continue
		end
		local function piece(p, q)
			local c = d:Clone()
			c.Size, c.CFrame, c.Parent = q - p, CF((p + q) / 2), m
		end
		if hi.Y > b.Y then
			piece(V(lo.X, b.Y, lo.Z), hi)
			hi = V(hi.X, b.Y, hi.Z)
		end
		if hi.Z > b.Z then
			piece(V(lo.X, lo.Y, b.Z), hi)
		end
		if lo.Z < a.Z then
			piece(lo, V(hi.X, hi.Y, a.Z))
		end
		d:Destroy()
		break
	end
end
for _, n in L.baked do
	M:put(n, CF())
end
for _, t in L.things do
	local at = if type(t[4]) == "table" then CF(t[3][1], t[3][2], t[3][3], table.unpack(t[4])) else CF(v3(t[3])) * A(0, rad(t[4]), 0)
	local m = M:put(t[1], at, { id = t[2] })
	if m:GetAttribute("Kind") then
		m:SetAttribute("Id", t[2])
	end
end

-- ===== our own things: a finished model (models/*, film/sets, or the catalog), or parts
local function parts(m, at, list)
	for _, q in list do
		local p = M:part(V(q[2], q[3], q[4]), at * CF(q[5], q[6], q[7]) * A(rad(q[8]), rad(q[9]), rad(q[10])), q[11], q[12], m, { Name = "Part", CanCollide = false, CanQuery = false, MaterialVariant = q[13] or "", Transparency = q[14] or 0 })
		if q[1] ~= "b" then
			p.Shape = if q[1] == "c" then Enum.PartType.Cylinder else Enum.PartType.Ball
		end
		local pic = q[15] -- { picture, columns, rows, column, row }: one field of a picture on the side that looks away from the wall
		if pic then
			K.new("Texture", p, { Name = "Print", Face = Enum.NormalId.Back, Texture = K.url(pic[1]), StudsPerTileU = q[2] * pic[2], StudsPerTileV = q[3] * pic[3], OffsetStudsU = q[2] * pic[4], OffsetStudsV = q[3] * pic[5] })
		end
	end
end
local function solid(m, at, list)
	for _, b in list do
		local p = M:part(V(b[4], b[5], b[6]), at * CF(b[1], b[2], b[3]) * A(0, rad(b[7] or 0), 0), { 84, 80, 76 }, "Metal", m, { Name = "Solid", Transparency = 1 })
		attr(p, { Surface = true, Solid = true })
	end
end
local function standin(m, e, at) -- grey boxes of the right size, a frame stays open
	local lk = L.looks[e.model]
	if not lk then
		local s = if type(e.stand) == "table" then e.stand else { 1, 1, 1 }
		parts(m, at, { { "b", s[1], s[2], s[3], 0, if #s > 2 and s[3] > 1 then s[2] / 2 else 0, 0, 0, 0, 0, GREY, "SmoothPlastic", "" } })
		return
	end
	for name, s in lk do
		if s.alpha then
			continue
		end
		local x, y, z, sx, sy, sz = s.at[1], s.at[2], s.at[3], math.max(s.size[1], 0.05), math.max(s.size[2], 0.05), math.max(s.size[3], 0.05)
		if name == "Frame" then
			parts(m, at, { { "b", 0.3, sy, sz, x - sx / 2 + 0.15, y, z, 0, 0, 0, GREY, "SmoothPlastic", "" }, { "b", 0.3, sy, sz, x + sx / 2 - 0.15, y, z, 0, 0, 0, GREY, "SmoothPlastic", "" }, { "b", sx, 0.3, sz, x, y + sy / 2 - 0.15, z, 0, 0, 0, GREY, "SmoothPlastic", "" } })
		elseif e.stand == "frame" then
			parts(m, at, { { "b", 0.7, 0.4, sz, x - sx / 2, 0.2, z, 0, 0, 0, GREY, "SmoothPlastic", "" }, { "b", 0.7, 0.4, sz, x + sx / 2, 0.2, z, 0, 0, 0, GREY, "SmoothPlastic", "" } })
		else
			parts(m, at, { { "b", sx, sy, sz, x, y, z, 0, 0, 0, s.col or GREY, "SmoothPlastic", "", s.tr } })
			m:GetChildren()[#m:GetChildren()].Name = name
		end
	end
end
local MADE = {}
function MADE.slats(m, at, e) -- 20 slats of the finished front, lowest first
	for i = 1, 20 do
		local s = K.finished("House_Slat"):FindFirstChildWhichIsA("MeshPart"):Clone()
		s.Name, s.CastShadow = "Slat" .. i, true
		s.CFrame += V(0, 0.215 + (i - 1) * 0.43, 0)
		s.Parent = m
		M.meshes += 1
		if i == e.bent then -- a piece of 2.2 studs is bent: he looks through the gap
			local cf = s.CFrame
			s:Destroy()
			local gap = V(L.shopOrigin[1] - 3, cf.Position.Y, cf.Position.Z)
			local x0, x1 = cf.Position.X - 6.55, cf.Position.X + 6.55
			for _, r in { { x0, gap.X - 1.1 }, { gap.X + 1.1, x1 } } do
				M:part(V(r[2] - r[1], 0.43, 0.1), V((r[1] + r[2]) / 2, gap.Y, gap.Z), { 74, 78, 80 }, "Metal", m, { Name = "Slat" .. i, CanCollide = false, CanQuery = false, CastShadow = true, MaterialVariant = "HitMetal" })
			end
			M:part(V(2.2, 0.4, 0.08), CF(gap.X, gap.Y - 0.36, gap.Z + 0.14) * A(rad(-62), 0, rad(3)), { 70, 72, 74 }, "Metal", m, { Name = "Slat" .. i, CanCollide = false, CanQuery = false, MaterialVariant = "HitMetal" })
		end
	end
	local p = M:part(V(13.1, 8.6, 0.3), at * CF(0, 4.3, 0), { 84, 80, 76 }, "Metal", m, { Name = "Solid", Transparency = 1 })
	attr(p, { Surface = true, Slam = "metal" })
end

local function build(e, m, at) -- fills the model m
	if e.made then
		MADE[e.made](m, at, e)
	end
	local own
	if e.model and CAT[e.model] then
		own = K.finished(e.model)
		for k in own:GetAttributes() do
			own:SetAttribute(k, nil)
		end
		if e.solid then
			for _, p in own:GetChildren() do
				if p.Name == "Solid" then
					p:Destroy()
				end
			end
		end
	elseif e.model and K.has(e.model) and K.prop then -- any set of models/*, dressed by build/propkit.lua
		local h = e.hinge or {}
		own = K.prop(e.model, { near = e.near, scale = e.scale, solid = e.solid == nil, flag = h.flag, sound = h.sound })
	elseif e.model and K.has(e.model) then
		own = K.model(e.model, if e.near then "Precise" else nil)
		for _, p in own:GetChildren() do
			dress(p, L.looks[e.model] and L.looks[e.model][p.Name] or {})
			p.CastShadow = not e.soot and p.Transparency < 0.1
		end
	end
	local props = own and own:GetAttribute("Made") ~= nil -- from K.prop: scale, bodies and seats are done
	if own then
		if e.scale and not props then
			own:ScaleTo(e.scale)
		end
		own:PivotTo(at)
		for _, p in own:GetChildren() do
			if e.colour and p:IsA("MeshPart") then
				p.Color = Color3.fromRGB(e.colour[1], e.colour[2], e.colour[3])
				local a = p:FindFirstChildOfClass("SurfaceAppearance")
				if a then
					a.Color = p.Color
				end
			end
			p.Parent = m
			M.meshes += if p:IsA("MeshPart") then 1 else 0
		end
	elseif e.model then
		standin(m, e, at)
	end
	local real = e.show and (if e.show[1] == "Knife" then RS.Things:FindFirstChild("Knife") else RS:FindFirstChild("GunShow") and RS.GunShow:FindFirstChild(e.show[1]))
	if real then -- the real gun in its outline: muzzle to the door, its left side to the room (24_men_guns.lua: 0 = the grip, -Z along the barrel. The knife: tip +Y, edge -Z)
		local g, k = real:Clone(), e.show[2]
		if g:IsA("Model") then
			g:ScaleTo(k)
			g:PivotTo(at * CF(-e.show[3] * k, -e.show[4] * k, 0) * A(0, rad(90), 0))
		else
			g.Size *= k
			g.CFrame = at * CFrame.fromMatrix(V(0, 0, 0), V(0, 0, -1), V(-1, 0, 0))
		end
		for _, p in if g:IsA("Model") then g:GetDescendants() else { g } do
			if p:IsA("BasePart") then
				p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch = true, false, false, false
				p.Parent = m
				M.meshes += 1
			elseif p:IsA("JointInstance") or p:IsA("WeldConstraint") then
				p:Destroy()
			end
		end
		parts(m, at, e.more or {})
	elseif e.parts then
		parts(m, at, e.parts)
	end
	if not (props and e.solid == nil) then
		solid(m, at, e.solid or (e.model and not CAT[e.model] and e.stand ~= "door" and L.solid[e.model]) or {})
	end
	for _, r in e.ramp or {} do -- x at the top, x at the foot, y foot, y top, z0, z1
		local w = K.new("WedgePart", nil, { Name = "Ramp", Anchored = true, Transparency = 1, Material = Enum.Material.Metal, CanTouch = false, CastShadow = false })
		w.Size = V(r[6] - r[5], r[4] - r[3], math.abs(r[2] - r[1]))
		w.CFrame = at * CF((r[1] + r[2]) / 2, (r[3] + r[4]) / 2, (r[5] + r[6]) / 2) * A(0, rad(if r[1] > r[2] then 90 else -90), 0)
		w.Parent = m
	end
	for _, r in e.rail or {} do -- only he feels it
		local w = M:part(V(r[4], r[5], r[6]), at * CF(r[1], r[2], r[3]), { 16, 18, 21 }, "SmoothPlastic", m, { Name = "PlayerWall", Transparency = 1, CanQuery = false })
		w.CollisionGroup = "PlayerWall"
	end
	if e.glow then -- a small light that belongs to it: colour, brightness, range
		local h = m:FindFirstChildWhichIsA("BasePart")
		K.new("PointLight", h, { Name = "Glow", Color = Color3.fromRGB(e.glow[1][1], e.glow[1][2], e.glow[1][3]), Brightness = e.glow[2], Range = e.glow[3], Shadows = false })
	end
	if e.cab then -- the roof light of a cab: it drives with the car (without it the driver's face was black at night)
		local root = m.PrimaryPart or m:FindFirstChildWhichIsA("BasePart")
		local a = K.new("Attachment", root, { Name = "Cab" })
		a.CFrame = root.CFrame:ToObjectSpace(at * CF(e.cab[1], e.cab[2], e.cab[3]))
		K.new("PointLight", a, { Name = "Glow", Color = Color3.fromRGB(255, 208, 160), Brightness = 1.4, Range = 7, Shadows = false })
	end
	for name, s in not props and e.seats or {} do
		M:part(V(1.6, 0.3, 1.6), at * CF(s[1], s[2] - 0.15, s[3]), { 40, 42, 46 }, "Fabric", m, { Name = name, Transparency = 1, CanCollide = false, CanQuery = false })
	end
end
local function words(o, e, at) -- attributes; Open and To become a CFrame in its own space
	for k, v in e.attr or {} do
		if k == "Open" and type(v) == "table" then
			v = A(rad(v.rot[1]), rad(v.rot[2]), rad(v.rot[3]))
		elseif k == "To" then
			k, v = "Open", at:Inverse() * CF(v[1], v[2], v[3]) * A(0, rad(v[4]), 0)
		elseif k == "Move" then
			v = V(v[1], v[2], v[3])
		end
		o:SetAttribute(k, v)
	end
end
for _, e in L.own do
	local at = CF()
	if e.at then
		at = CF(e.at[1], e.at[2], e.at[3])
		if e.mat then
			at = CF(e.at[1], e.at[2], e.at[3], table.unpack(e.mat))
		end
		at *= A(0, rad(e.yaw or 0), 0) * A(rad(e.pitch or 0), 0, 0)
		if e.rot then
			at *= A(rad(e.rot[1]), rad(e.rot[2]), rad(e.rot[3]))
		end
	end
	if e.box then -- a single invisible box
		words(body(e.name, e.box, "Metal", "Moving"), e, at)
		continue
	end
	local m = K.new("Model", nil, { Name = e.name })
	build(e, m, at)
	m.WorldPivot = at
	words(m, e, at)
	if e.split then -- parts of it hang on flags of their own
		for flag, list in e.split do
			local g = K.new("Model", nil, { Name = e.name .. "_" .. flag })
			for _, n in list do
				local p = m:FindFirstChild(n)
				if p then
					p.Parent = g
				end
			end
			if flag == "never" or #g:GetChildren() == 0 then
				g:Destroy()
			else
				g.WorldPivot = at
				attr(g, { Kind = "show", Flag = flag })
				g.Parent = F.Moving
			end
		end
	end
	local top = m
	if e.v then -- only there in some visits
		if e.attr and (e.attr.Kind or e.attr.Flag) then
			top = K.new("Model", nil, { Name = e.name .. "_v" .. e.v })
			top.WorldPivot = at
			m.Parent = top
		end
		attr(top, { Kind = "show", Flag = "v" .. e.v })
	end
	top.Parent = F[e.folder or "Moving"]
end
local head = F.Moving:FindFirstChild("StreetCamera") and F.Moving.StreetCamera:FindFirstChild("Head")
if head then
	head.PivotOffset = CF(0, 0, -0.255) -- the joint at its foot
end

-- ===== places: invisible parts, the name counts (src/shared/Places.lua)
for _, m in L.marks do
	local at = V(m[2], m[3] + 0.2, m[4])
	local p = M:part(V(1, 0.4, 1), CFrame.lookAt(at, V(m[5], at.Y, m[6])), { 255, 200, 60 }, "Neon", "Marks", HIDDEN)
	p.Name = m[1]
	attr(p, m[7])
end
for _, a in L.areas do
	local p = body(a[1], a, "ForceField", "Areas", 2)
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
for _, c in L.cams do -- eyes for pictures and scenes: CFrame = camera
	M:part(V(0.4, 0.4, 0.8), CFrame.lookAt(v3(c[2]), v3(c[3])), { 180, 80, 220 }, "Neon", "Cams", HIDDEN).Name = c[1]
end

for _, p in F.Buildings:GetChildren() do -- big walls one sees throw a shadow
	if p.Size.Magnitude > 9 and (p.Transparency == 0 or p:GetAttribute("House")) then
		p.CastShadow = true
	end
end
local start = L.marks[1]
M:start(V(start[2], 0.1, start[4]), V(start[5], 0.1, start[6]))

-- ===== light of the first visit. The other times of day: RS.Look.Map_Hideout.times
local T = K.require("Map_Hideout.lua").times.h1_morning
local air = {}
for k, v in T do
	air[k] = if type(v) == "table" then Color3.fromRGB(v[1], v[2], v[3]) else v
end
M:look(air)
K.new("Sky", F.Skies, { Name = "day", CelestialBodiesShown = false }) -- Roblox's own clouds
K.new("Sky", F.Skies, { Name = "night", SkyboxBk = K.url("M1_SkySide"), SkyboxFt = K.url("M1_SkySide"), SkyboxLf = K.url("M1_SkySide"), SkyboxRt = K.url("M1_SkySide"), SkyboxUp = K.url("M1_SkyUp"), SkyboxDn = K.url("M1_SkyDown"), CelestialBodiesShown = false, StarCount = 0 })
local sky = F.Skies[T.Sky]:Clone()
sky.Name = "Sky"
sky.Parent = M.map
K.say(#L.marks .. " marks, " .. #L.areas .. " areas, " .. #L.uses .. " uses, " .. #L.own .. " things of our own" .. (if set then "" else ", without RS.Sets.ShopBurnt: plain walls"))
M:done()
