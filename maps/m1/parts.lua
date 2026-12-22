-- the pieces of the alley. put, P, onWall, newMap come from lib.lua, PIC = picture ids
local MS = game:GetService("MaterialService")
local V, CF = Vector3.new, CFrame.new
local UP = Vector3.yAxis
for name, d in pairs({
	AsphaltWet = { M.Asphalt, 14 }, SlabWet = { M.Concrete, 6 }, ConcreteWet = { M.Concrete, 10 }, ConcreteDry = { M.Concrete, 10, "ConcreteWet" },
	BrickSoot = { M.Brick, 10 }, BrickGrey = { M.Brick, 10, "BrickSoot", "BrickSoot" }, Plaster = { M.Concrete, 10 },
}) do
	local v = MS:FindFirstChild("M1_" .. name) or Instance.new("MaterialVariant")
	v.Name, v.BaseMaterial, v.StudsPerTile = "M1_" .. name, d[1], d[2]
	v.ColorMap, v.NormalMap, v.RoughnessMap = PIC[name .. "_C"], PIC[(d[3] or name) .. "_N"], PIC[(d[4] or name) .. "_R"]
	v.Parent = MS
end
local map, F = newMap("Map_M1")
F.Fx = Instance.new("Folder") F.Fx.Name = "Fx" F.Fx.Parent = map
local rng = Random.new(7)
local NO = { CanCollide = false, CanQuery = false }
local IRON, DARK, WOOD = C(34, 36, 38), C(16, 18, 21), C(88, 70, 52)

local function B(size, pos, col, mat, variant, parent, name, opts)
	local p = P(size, pos, col, mat, parent, opts)
	p.Name, p.MaterialVariant = name, variant
	if parent == F.Buildings then p:SetAttribute("Surface", true) end
	return p
end
local function wedge(size, cf)
	local w = Instance.new("WedgePart")
	w.Anchored, w.Size, w.CFrame, w.Transparency, w.Material, w.Name, w.Parent = true, size, cf, 1, M.Concrete, "Ramp", F.Ground
end
local function wall(x0, x1, y0, y1, z0, z1)
	local p = P(V(math.max(x1 - x0, 0.3), y1 - y0, math.max(z1 - z0, 0.3)), V((x0 + x1) / 2, (y0 + y1) / 2, (z0 + z1) / 2), DARK, M.SmoothPlastic, F.Bounds, { Transparency = 1, CanQuery = false })
	p.Name = "PlayerWall"
end
local function cyl(a, b, d, col, mat, parent, opts)
	local p = P(V((b - a).Magnitude, d, d), CFrame.lookAt((a + b) / 2, b, math.abs((b - a).Unit.Y) > 0.99 and Vector3.zAxis or UP) * CFrame.Angles(0, math.pi / 2, 0), col, mat, parent or F.Props, opts or NO)
	p.Shape = Enum.PartType.Cylinder
	return p
end
-- a box in front of a wall: right, up, out are measured from the point on the wall
local function onw(base, nrm, r, u, out, size, col, mat, parent, opts)
	local right = V(nrm.Z, 0, -nrm.X)
	return P(size, CFrame.lookAt(base + right * r + UP * u + nrm * out, base + right * r + UP * u + nrm * (out + 1)), col, mat, parent or F.Buildings, opts or NO)
end

-- a house: what you touch is this box, what you see is the front from m1_houses.py
local function house(size, pos, mat, name)
	local p = P(size, pos, C(84, 80, 76), mat, F.Buildings, { Transparency = 1 })
	p.Name = name
	p:SetAttribute("Surface", true)
	p:SetAttribute("House", true)
end
-- ===== small things =====
local function cable(a, b, sag)
	local a0, a1 = Instance.new("Attachment"), Instance.new("Attachment")
	local h = P(V(0.2, 0.2, 0.2), a, DARK, M.SmoothPlastic, F.Fx, { CanCollide = false, CanQuery = false, Transparency = 1 })
	a0.Parent, a1.Parent = h, h
	a1.WorldPosition = b
	local r = Instance.new("RopeConstraint")
	r.Attachment0, r.Attachment1, r.Visible, r.Thickness, r.Color = a0, a1, false, 0.1, BrickColor.new("Black")
	r:Destroy()
	local last = a
	for i = 1, 8 do
		local t = i / 8
		local q = a:Lerp(b, t) - UP * sag * 4 * t * (1 - t)
		cyl(last, q, 0.12, DARK, M.SmoothPlastic, F.Fx)
		last = q
	end
	h:Destroy()
end
local function cloths(a, b)
	for i = 1, 3 do
		local q = a:Lerp(b, i / 4) - UP * 2.1
		P(V(2, 2.6, 0.06), CFrame.lookAt(q, q + (b - a):Cross(UP)), C(96 - i * 12, 98 - i * 10, 104 - i * 8), M.Fabric, F.Props, NO)
	end
end
local function puddle(at, hx, hz)
	local p = P(V(0.03, hx * 2, hz * 2), CF(at) * CFrame.Angles(0, 0, math.pi / 2), C(20, 24, 31), M.Glass, F.Ground, { CanCollide = false, CanQuery = false, Transparency = 0.72, Reflectance = 0.12 })
	p.Size = V(0.03, math.min(hx, hz) * 2, math.min(hx, hz) * 2)
	p.Shape = Enum.PartType.Cylinder
	p.Name = "Puddle"
	p:SetAttribute("Kind", "puddle")
	local mesh = Instance.new("SpecialMesh") -- an oval
	mesh.MeshType, mesh.Scale, mesh.Parent = Enum.MeshType.Cylinder, V(1, hx / math.min(hx, hz), hz / math.min(hx, hz)), p
end
local function label(p, face, text, col, font, stroke)
	local g = Instance.new("SurfaceGui")
	g.Face, g.SizingMode, g.PixelsPerStud, g.LightInfluence, g.Parent = face, Enum.SurfaceGuiSizingMode.PixelsPerStud, 50, 1, p
	local t = Instance.new("TextLabel")
	t.Size, t.BackgroundTransparency, t.Text, t.TextColor3, t.TextScaled, t.Font, t.Parent = UDim2.fromScale(0.94, 0.9), 1, text, col, true, font or Enum.Font.Oswald, g
	t.Position, t.AnchorPoint = UDim2.fromScale(0.5, 0.5), Vector2.new(0.5, 0.5)
	return g, t
end
local function poster(text, at, nrm, wide, high, tilt, col)
	local p = P(V(wide, high, 0.04), CFrame.lookAt(at + nrm * 0.12, at + nrm) * CFrame.Angles(0, 0, math.rad(tilt)), col, M.SmoothPlastic, F.Props, NO)
	p.Name = "Poster"
	label(p, Enum.NormalId.Front, text, C(30, 30, 32), Enum.Font.Bangers)
end
local function board(text, at, nrm, wide, high, back, front_, font, roll)
	local p = P(V(wide, high, 0.3), CFrame.lookAt(at + nrm * 0.25, at + nrm * 2) * CFrame.Angles(0, 0, math.rad(roll or 0)), back, M.Metal, F.Props, NO)
	p.Name = "Sign"
	label(p, Enum.NormalId.Front, text, front_, font)
	return p
end
local function thing(name, cf, parts)
	local m = Instance.new("Model")
	m.Name = name
	for _, d in ipairs(parts) do -- size, place, colour, material, shape, solid
		local p = P(d[1], cf * d[2], d[3], d[4], m, { CanCollide = d[6] == true, CanQuery = d[6] == true })
		if d[5] then p.Shape = d[5] end
	end
	m.Parent = F.Props
	return m
end
local CY = Enum.PartType.Cylinder
local LAY = CFrame.Angles(0, 0, math.pi / 2)
local MAKE = {}
function MAKE.covered_car(cf)
	local m = put("Car", cf * CFrame.Angles(0, -math.pi / 2, 0), F.Props)
	m.Name = "Car"
	P(V(6.9, 1.7, 8.2), cf * CF(0, 3.9, 0.4), C(66, 69, 73), M.Fabric, m, NO)
	P(V(7.1, 1.9, 15.8), cf * CF(0, 2.35, 0), C(60, 63, 67), M.Fabric, m, NO)
end
function MAKE.fire_hydrant(cf)
	thing("Hydrant", cf, { { V(2.2, 0.8, 0.8), CF(0, 1.1, 0) * LAY, C(120, 34, 26), M.Metal, CY, true }, { V(0.6, 1, 1), CF(0, 2.3, 0) * LAY, C(120, 34, 26), M.Metal, CY }, { V(1.5, 0.4, 0.4), CF(0, 1.5, 0), C(110, 30, 24), M.Metal, CY } })
end
function MAKE.water_manhole_cover(cf)
	thing("Manhole", cf, { { V(0.06, 3.4, 3.4), LAY, C(52, 50, 48), M.DiamondPlate, CY } })
end
function MAKE.metal_trash_can(cf)
	thing("TrashCan", cf, { { V(2.8, 2, 2), CF(0, 1.4, 0) * LAY, C(98, 102, 104), M.Metal, CY, true }, { V(0.25, 2.2, 2.2), CF(0, 2.9, 0) * LAY, C(84, 88, 90), M.Metal, CY } })
end
function MAKE.trashbag(cf) put("TrashBag", cf, F.Props) end
function MAKE.cardboard_box_01(cf) put("Cardboard", cf, F.Props) end
MAKE.WetBox = MAKE.cardboard_box_01
function MAKE.plastic_monobloc_chair_01(cf) put("Chair", cf, F.Props) end
local function crate(cf, col)
	thing("BottleCrate", cf, { { V(1.65, 0.82, 1.35), CF(0, 0.42, 0), col, M.Plastic, nil, true }, { V(1.45, 0.06, 1.15), CF(0, 0.83, 0), DARK, M.SmoothPlastic }, { V(0.6, 0.2, 1.38), CF(0, 0.6, 0), DARK, M.SmoothPlastic } })
end
function MAKE.plastic_crate_02(cf) crate(cf, C(62, 74, 86)) end
function MAKE.Crate(cf) crate(cf, C(92, 58, 44)) end
function MAKE.utility_box_02(cf)
	thing("UtilityBox", cf, { { V(2.6, 4.6, 1.5), CF(0, 2.5, 0), C(72, 80, 76), M.Metal, nil, true }, { V(2.8, 0.2, 1.8), CF(0, 4.9, 0), C(60, 66, 64), M.Metal }, { V(2.9, 0.4, 1.8), CF(0, 0.2, 0), C(110, 110, 108), M.Concrete }, { V(0.05, 4.2, 0.05), CF(0, 2.5, -0.78), DARK, M.Metal } })
end
function MAKE.metal_tool_chest(cf)
	local d = { { V(3.6, 3.9, 1.9), CF(0, 2.3, 0), C(112, 34, 28), M.Metal, nil, true } }
	for i = 0, 4 do d[#d + 1] = { V(3.3, 0.6, 0.06), CF(0, 0.9 + i * 0.72, -0.97), C(96, 28, 24), M.Metal } d[#d + 1] = { V(2.4, 0.08, 0.12), CF(0, 1.1 + i * 0.72, -1.04), C(150, 150, 150), M.Metal } end
	thing("ToolChest", cf, d)
end
function MAKE.Barrel_02(cf) put("Barrel", cf, F.Props) end
function MAKE.barrel_stove(cf)
	local b = put("Barrel", cf, F.Props)
	b.Name = "FireBarrel"
	local f = P(V(0.2, 1.9, 1.9), cf * CF(0, 3.3, 0) * LAY, C(255, 120, 40), M.Neon, b, NO)
	f.Shape = CY
	local fl = Instance.new("ParticleEmitter")
	fl.Name, fl.Texture, fl.FlipbookLayout, fl.FlipbookMode = "Flame", PIC.Flame, Enum.ParticleFlipbookLayout.Grid2x2, Enum.ParticleFlipbookMode.Random
	fl.Rate, fl.Lifetime, fl.Speed, fl.LightEmission, fl.LightInfluence = 14, NumberRange.new(0.45, 0.7), NumberRange.new(3, 5), 1, 0
	fl.Size = NumberSequence.new(2, 0.3)
	fl.Color = ColorSequence.new({ ColorSequenceKeypoint.new(0, C(255, 214, 120)), ColorSequenceKeypoint.new(0.5, C(255, 110, 30)), ColorSequenceKeypoint.new(1, C(120, 30, 10)) })
	fl.Transparency = NumberSequence.new(0.35, 1)
	fl.Parent = f
	fl.EmissionDirection = Enum.NormalId.Right
end
function MAKE.concrete_road_barrier_02(cf)
	thing("RoadBarrier", cf, { { V(5.4, 1, 2), CF(0, 0.5, 0), C(134, 134, 130), M.Concrete, nil, true }, { V(5.4, 2.4, 1), CF(0, 2, 0), C(140, 140, 136), M.Concrete, nil, true }, { V(5.42, 0.5, 1.03), CF(0, 2.6, 0), C(140, 74, 44), M.SmoothPlastic } })
end
function MAKE.Umbrella(cf) thing("Umbrella", cf, { { V(3, 0.14, 0.14), CF(0, 0.5, 0) * CFrame.Angles(0, 0, 0.3), DARK, M.Metal, CY }, { V(0.5, 2.6, 2.6), CF(-0.9, 0.9, 0) * CFrame.Angles(0, 0, 0.5), C(24, 26, 30), M.Fabric, CY } }) end
function MAKE.Bollard(cf) thing("Bollard", cf, { { V(3.2, 0.8, 0.8), CF(0, 1.6, 0) * LAY, C(150, 116, 40), M.Metal, CY, true }, { V(0.4, 0.82, 0.82), CF(0, 2.4, 0) * LAY, DARK, M.Metal, CY } }) end
function MAKE.ParkMeter(cf) thing("ParkMeter", cf, { { V(3.6, 0.25, 0.25), CF(0, 1.8, 0) * LAY, C(70, 74, 76), M.Metal, CY, true }, { V(0.7, 1.1, 0.5), CF(0, 4.1, 0), C(82, 88, 92), M.Metal } }) end
function MAKE.LaundryCart(cf) thing("LaundryCart", cf, { { V(2.6, 1.8, 1.8), CF(0, 2, 0), C(92, 100, 108), M.Fabric, nil, true }, { V(2.8, 0.12, 2), CF(0, 2.95, 0), C(150, 152, 154), M.Metal }, { V(2.6, 0.12, 1.8), CF(0, 0.6, 0), C(150, 152, 154), M.Metal } }) end
function MAKE.old_tyre(cf) thing("Tyre", cf, { { V(0.62, 2.2, 2.2), CF(0, 0.31, 0) * LAY, C(20, 20, 21), M.Rubber, CY, true }, { V(0.64, 1.1, 1.1), CF(0, 0.32, 0) * LAY, C(8, 8, 9), M.SmoothPlastic, CY } }) end
function MAKE.Bicycle(cf)
	local d = { { V(2.4, 0.12, 0.12), CF(0, 1.9, 0), C(90, 40, 36), M.Metal, CY }, { V(1.6, 0.12, 0.12), CF(-0.6, 1.4, 0) * CFrame.Angles(0, 0, 0.9), C(90, 40, 36), M.Metal, CY }, { V(0.5, 0.15, 0.3), CF(-0.8, 2.6, 0), DARK, M.Plastic }, { V(0.1, 0.1, 1.5), CF(1.2, 2.7, 0), C(120, 122, 124), M.Metal } }
	for _, x in ipairs({ -1.5, 1.5 }) do d[#d + 1] = { V(0.12, 2, 2), CF(x, 1, 0) * CFrame.Angles(0, math.pi / 2, 0), C(26, 26, 28), M.Rubber, CY } end
	thing("Bicycle", cf * CFrame.Angles(0.12, 0, 0), d)
end
function MAKE.Bucket(cf) thing("Bucket", cf, { { V(1.1, 1, 1), CF(0, 0.55, 0) * LAY, C(74, 82, 92), M.Plastic, CY } }) end
function MAKE.Mop(cf) thing("Mop", cf * CFrame.Angles(0, 0, 0.12), { { V(4.6, 0.12, 0.12), CF(0, 2.5, 0) * LAY, WOOD, M.Wood, CY }, { V(0.9, 0.4, 0.5), CF(0, 0.2, 0), C(130, 128, 120), M.Fabric } }) end
function MAKE.ShopCart(cf)
	thing("ShopCart", cf, { { V(2.8, 1.5, 1.7), CF(0, 2.2, 0), C(120, 124, 128), M.DiamondPlate, nil, true }, { V(2.8, 0.1, 1.7), CF(0, 0.7, 0), C(110, 114, 118), M.Metal }, { V(0.15, 0.15, 1.8), CF(-1.6, 3.2, 0), C(120, 40, 34), M.Plastic } })
end
function MAKE.CableCoil(cf) thing("CableCoil", cf, { { V(0.3, 1.8, 1.8), CF(0, 0.16, 0) * LAY, C(22, 22, 24), M.Rubber, CY } }) end
function MAKE.PaperStack(cf) thing("PaperStack", cf, { { V(1.4, 0.9, 1.1), CF(0, 0.45, 0), C(150, 146, 134), M.Cardboard } }) end
function MAKE.PaintCan(cf) thing("PaintCan", cf, { { V(0.8, 0.75, 0.75), CF(0, 0.4, 0) * LAY, C(140, 142, 144), M.Metal, CY }, { V(0.4, 0.77, 0.77), CF(0, 0.4, 0) * LAY, C(70, 84, 96), M.SmoothPlastic, CY } }) end
function MAKE.SteelSheet(cf) thing("SteelSheet", cf, { { V(4, 0.1, 8), CF(0, 0, 0), C(84, 82, 80), M.DiamondPlate } }) end
function MAKE.Pallet(cf) put("Pallet", cf, F.Props) end
function MAKE.Cone(cf) thing("Cone", cf, { { V(1.3, 0.12, 1.3), CF(0, 0.06, 0), DARK, M.Rubber }, { V(1.8, 0.7, 0.7), CF(0, 0.9, 0) * LAY, C(190, 84, 40), M.Plastic, CY }, { V(0.35, 0.74, 0.74), CF(0, 1.1, 0) * LAY, C(200, 200, 196), M.Plastic, CY } }) end
local function prop(name, at, yaw, scale)
	local f = MAKE[name]
	if f then f(CF(at) * CFrame.Angles(0, math.rad(yaw), 0)) end
end
local function wallthing(name, at, nrm, lean)
	if name == "Pallet" or name == "Ladder" then
		local d = lean == "+Z" and V(0, 0, 1) or V(1, 0, 0)
		local cf = CFrame.lookAt(at, at + d) * CFrame.Angles(-0.16, 0, 0)
		if name == "Pallet" then
			put("Pallet", cf * CF(0, 2, 0) * CFrame.Angles(math.pi / 2, 0, 0), F.Props)
		else
			local t = { { V(0.2, 9, 0.25), CF(-0.7, 4.5, 0), WOOD, M.Wood }, { V(0.2, 9, 0.25), CF(0.7, 4.5, 0), WOOD, M.Wood } }
			for i = 1, 8 do t[#t + 1] = { V(1.4, 0.15, 0.2), CF(0, i, 0), WOOD, M.Wood } end
			thing("Ladder", cf, t)
		end
		return
	end
	local cf = CFrame.lookAt(at, at + nrm)
	local G = C(88, 94, 96)
	if name == "Vent" then
		local t = { { V(2.2, 1.6, 0.25), CF(0, 0, -0.1), G, M.Metal } }
		for i = -2, 2 do t[#t + 1] = { V(1.9, 0.12, 0.3), CF(0, i * 0.28, -0.18), DARK, M.Metal } end
		thing(name, cf, t)
	elseif name == "Meter" then
		thing(name, cf, { { V(0.9, 1.2, 0.5), CF(0, 0, -0.25), G, M.Metal }, { V(0.5, 0.7, 0.7), CF(0, 0.15, -0.5) * CFrame.Angles(0, math.pi / 2, 0), C(120, 130, 134), M.Glass, CY } })
	elseif name == "Junction" then
		thing(name, cf, { { V(1.4, 1.8, 0.5), CF(0, 0, -0.25), C(70, 76, 74), M.Metal } })
	elseif name == "Valve" then
		thing(name, cf, { { V(0.2, 1, 1), CF(0, 0, -0.4) * CFrame.Angles(0, math.pi / 2, 0), C(120, 40, 32), M.Metal, CY } })
	elseif name == "FanHood" then
		thing(name, cf, { { V(3, 2.6, 1.4), CF(0, 0, -0.5), G, M.Metal }, { V(0.2, 2, 2), CF(0, 0, -1.22) * CFrame.Angles(0, math.pi / 2, 0), DARK, M.DiamondPlate, CY } })
	elseif name == "HoseReel" then
		thing(name, cf, { { V(0.8, 2, 2), CF(0, 0, -0.5) * CFrame.Angles(0, math.pi / 2, 0), C(56, 78, 60), M.Rubber, CY }, { V(0.9, 0.7, 0.7), CF(0, 0, -0.5) * CFrame.Angles(0, math.pi / 2, 0), C(130, 40, 34), M.Metal, CY } })
	end
end
local function stretch(name, cf, sx)
	local m = put(name, CF(), F.Props)
	for _, p in ipairs(m:GetDescendants()) do
		if p:IsA("BasePart") then
			local c = p.CFrame
			p.Size = V(p.Size.X * sx, p.Size.Y, p.Size.Z)
			p.CFrame = cf * CF(c.X * sx, c.Y, c.Z) * c.Rotation
		end
	end
	return m
end

-- ===== lamps =====
local function lamp(id, kind, at, col, bright, range, angle, aim, zone, flicker, shadow)
	local h = Instance.new("Model")
	h.Name = "Lamp_" .. id
	local function part(size, cf, c, mat, shape)
		local p = P(size, cf, c, mat, h, { CanCollide = false, CanQuery = false })
		if shape then p.Shape = shape end
		return p
	end
	local bulb
	if THINGS and kind ~= "candle" and id ~= "L1" and id ~= "M1" then
		kind = "model"
	end
	if kind == "model" then
		bulb = nil
	elseif kind == "cobra" then
		local toRoad = at.Z > -30 and -1 or 1
		local foot = V(at.X, at.Z > -30 and 0 or 0, at.Z - toRoad * 7)
		local top = V(at.X, at.Y + 0.6, foot.Z)
		cyl(foot, top, 0.6, C(48, 52, 54), M.Metal, h, { CanCollide = true, CanQuery = true })
		cyl(foot, foot + UP * 1.6, 1.1, C(48, 52, 54), M.Metal, h, { CanCollide = true, CanQuery = true })
		cyl(top, V(at.X, at.Y + 0.9, at.Z), 0.35, C(48, 52, 54), M.Metal, h)
		part(V(1.1, 0.5, 2.8), CF(at + UP * 0.45), C(60, 64, 66), M.Metal)
		bulb = part(V(0.9, 0.14, 2), CF(at + UP * 0.14), col, M.Neon)
	elseif kind == "barn" then
		local out = aim and V(aim.X, 0, aim.Z) or V(0, 0, 1)
		out = out.Magnitude > 0.01 and out.Unit or V(0, 0, -1)
		cyl(at + UP * 0.6, at + UP * 0.8 - out * 1.9, 0.18, IRON, M.Metal, h)
		local s = part(V(0.5, 1.9, 1.9), CF(at + UP * 0.25) * LAY, C(46, 58, 54), M.Metal, CY)
		s.Name = "Shade"
		bulb = part(V(0.6, 0.6, 0.6), CF(at), col, M.Neon, Enum.PartType.Ball)
	elseif kind == "tube" then
		bulb = part(V(id == "W1" and 5 or 0.3, 0.3, id == "W1" and 0.3 or 3.4), CF(at), col, M.Neon)
		part(bulb.Size + V(0.35, 0, 0.35), CF(at + UP * 0.25), C(90, 94, 96), M.Metal)
	elseif kind == "flood" then
		cyl(V(at.X, 0, at.Z), at, 1, C(48, 52, 54), M.Metal, h, { CanCollide = true, CanQuery = true })
		bulb = part(V(3, 2, 0.3), CFrame.lookAt(at, at + aim), col, M.Neon)
		part(V(3.4, 2.4, 0.5), CFrame.lookAt(at, at + aim) * CF(0, 0, 0.35), IRON, M.Metal)
	elseif kind == "bulb" then
		cyl(at, at + UP * 2, 0.06, DARK, M.SmoothPlastic, h)
		bulb = part(V(0.5, 0.5, 0.5), CF(at), col, M.Neon, Enum.PartType.Ball)
	elseif kind == "candle" and not THINGS then
		for i, d in ipairs({ { 25.6, -58.3, 0.7 }, { 26.0, -58.5, 0.45 }, { 27.3, -58.3, 0.6 }, { 27.8, -58.5, 0.35 } }) do
			part(V(d[3], 0.3, 0.3), CF(d[1], d[3] / 2, d[2]) * LAY, C(214, 204, 184), M.SmoothPlastic, CY)
			bulb = part(V(0.09, 0.2, 0.09), CF(d[1], d[3] + 0.12, d[2]), C(255, 190, 110), M.Neon)
		end
	end
	local host = part(V(0.2, 0.2, 0.2), CF(at), col, M.SmoothPlastic)
	host.Transparency, host.Name = 1, "Source"
	local a = Instance.new("Attachment")
	a.Name = "Light"
	if aim then a.CFrame = CFrame.lookAt(Vector3.zero, aim, math.abs(aim.Unit.Y) > 0.99 and Vector3.zAxis or UP) end
	a.Parent = host
	local l = Instance.new(angle > 0 and "SpotLight" or "PointLight")
	l.Brightness, l.Range, l.Color, l.Shadows = bright, math.min(range, 60), col, shadow == 1
	if angle > 0 then l.Angle, l.Face = angle, Enum.NormalId.Front end
	l:SetAttribute("Id", id) l:SetAttribute("B0", bright) l:SetAttribute("Zone", zone) l:SetAttribute("Flicker", flicker) l:SetAttribute("Shadow", shadow)
	l.Parent = a
	h:SetAttribute("Id", id)
	h.Parent = F.Lights
	if bulb then bulb.Name = "Bulb" end
end

local function buildAll()
--@BUILD@
end
buildAll()

-- ===== single places =====
if not THINGS then -- stand-ins until the finished models are there
-- neon: DINER downwards, SAL'S on top
local back = P(V(3.2, 15.4, 0.5), CF(-5, 17.4, 2.2), C(26, 14, 14), M.Metal, F.Props, NO)
back.Name = "NeonDiner"
P(V(3.4, 15.6, 0.3), CF(-5, 17.4, 2.2), C(60, 22, 20), M.Metal, F.Props, NO)
P(V(0.3, 0.3, 2), CF(-5.6, 22, 1), IRON, M.Metal, F.Props, NO)
P(V(0.3, 0.3, 2), CF(-5.6, 12, 1), IRON, M.Metal, F.Props, NO)
for _, face in ipairs({ Enum.NormalId.Front, Enum.NormalId.Back }) do
	local g = Instance.new("SurfaceGui")
	g.Name, g.Face, g.SizingMode, g.PixelsPerStud, g.LightInfluence, g.Brightness, g.Parent = "Neon", face, Enum.SurfaceGuiSizingMode.PixelsPerStud, 40, 0, 3, back
	for i, s in ipairs({ "D", "I", "N", "E", "R" }) do
		local t = Instance.new("TextLabel")
		t.Name, t.Size, t.Position, t.BackgroundTransparency, t.Text, t.TextColor3, t.TextScaled, t.Font, t.Parent = s, UDim2.fromScale(1, 0.18), UDim2.fromScale(0, 0.09 + (i - 1) * 0.182), 1, s, C(255, 58, 44), true, Enum.Font.GothamBlack, g
	end
	local t = Instance.new("TextLabel")
	t.Name, t.Size, t.BackgroundTransparency, t.Text, t.TextColor3, t.TextScaled, t.Font, t.Parent = "SALS", UDim2.fromScale(1, 0.085), 1, "SAL'S", C(196, 222, 255), true, Enum.Font.GothamBold, g
end
local ZN, ZP, XP, XN = V(0, 0, -1), V(0, 0, 1), V(1, 0, 0), V(-1, 0, 0)
board("SAL'S DINER     COFFEE   EGGS   PIE", V(-22, 9.9, -0.2), ZN, 24, 1.5, C(28, 52, 42), C(226, 214, 178), Enum.Font.Antique)
board("HOLLIS RADIO & TV", V(40, 9.7, -60), ZP, 18, 1.2, C(18, 18, 20), C(206, 164, 84), Enum.Font.Antique)
board("ALDER STREET LAUNDRY", V(32, 9.6, -0.1), ZN, 12, 1.2, C(60, 78, 90), C(224, 226, 224), Enum.Font.Oswald)
board("SHOE REPAIR", V(-52, 9.9, -0.2), ZN, 9, 1.3, C(66, 44, 32), C(222, 208, 170), Enum.Font.Antique)
board("PHONES FIXED WHILE YOU WAIT", V(-55, 9.9, -59.8), ZP, 9, 1.4, C(176, 174, 164), C(48, 50, 54), Enum.Font.Oswald)
board("RAMOS PRINT", V(65, 9.9, -59.8), ZP, 9, 1.3, C(196, 186, 154), C(26, 26, 28), Enum.Font.Antique)
board("NO DUMPING", V(-6.9, 6.4, 49), XP, 2, 1.3, C(196, 190, 180), C(170, 40, 32), Enum.Font.Oswald, 2)
board("CLEARANCE 11 FT", V(20, 15.7, 73.5), ZN, 7, 0.9, C(74, 76, 76), C(200, 170, 70), Enum.Font.Oswald)
board("LOADING ZONE", V(53, 9.4, 159.9), ZN, 6, 0.9, C(74, 76, 76), C(200, 170, 70), Enum.Font.Oswald)
-- Marco's: awning, burnt sign, boards on the side door, lock
P(V(21, 0.4, 7), CF(20, 10.6, -56.5) * CFrame.Angles(0.06, 0, 0), C(34, 38, 42), M.Metal, F.Buildings, { CanCollide = true })
P(V(21, 1.1, 0.25), CF(20, 10.1, -53), C(28, 32, 36), M.Metal, F.Buildings, NO)
board("MARCO'S AUTO", V(20, 11.7, -53.1), ZP, 16.5, 2, C(30, 44, 62), C(212, 200, 166), Enum.Font.Antique, 2.5)
P(V(5.6, 2.02, 0.06), CF(14.4, 11.5, -52.6) * CFrame.Angles(0, 0, math.rad(2.5)), C(12, 12, 13), M.Slate, F.Props, { CanCollide = false, CanQuery = false, Transparency = 0.15 })
for i = 0, 4 do P(V(4.4, 0.8, 0.2), CF(26.7, 1.4 + i * 1.5, -59.5) * CFrame.Angles(0, 0, math.rad(({ 4, -7, 3, 9, -4 })[i + 1])), C(112, 84, 56), M.WoodPlanks, F.Props, NO) end
P(V(0.6, 0.7, 0.3), CF(18, 0.95, -59.5), C(196, 176, 110), M.Metal, F.Props, NO)
-- yard: tin roof over the fire, truck, brick pallet, cable drum, open skip
P(V(17.4, 0.25, 13.6), CF(38, 9.3, 152.6) * CFrame.Angles(math.rad(-4), 0, 0), C(96, 98, 98), M.Metal, F.Buildings, { CanCollide = true })
for _, x in ipairs({ 29.9, 46.1 }) do P(V(0.6, 8.8, 0.6), CF(x, 4.4, 146.4), WOOD, M.Wood, F.Buildings, { CanCollide = true }) end
P(V(17.4, 0.5, 0.5), CF(38, 8.7, 146.4), WOOD, M.Wood, F.Buildings, NO)
put("Van", CF(47.5, 0, 121.2) * CFrame.Angles(0, math.pi, 0), F.Props)
put("Car", CF(34, -0.6, -19.4), F.Props)
put("Pallet", CF(23, 0, 153.4), F.Props)
P(V(3.6, 2.4, 3.6), CF(23, 1.9, 153.4), C(255, 255, 255), M.Brick, F.Props, { CanCollide = true })
thing("CableDrum", CF(49.4, 0, 151.4) * CFrame.Angles(0, 0.35, 0), { { V(0.4, 4.4, 4.4), CF(-1.5, 2.2, 0), WOOD, M.WoodPlanks, CY, true }, { V(0.4, 4.4, 4.4), CF(1.5, 2.2, 0), WOOD, M.WoodPlanks, CY, true }, { V(3, 2.4, 2.4), CF(0, 2.2, 0), C(24, 24, 26), M.Rubber, CY, true } })
thing("Skip", CF(-3.7, 0, 53.3), { { V(0.3, 4.2, 12), CF(-2.7, 2.1, 0), C(98, 78, 44), M.Metal, nil, true }, { V(0.3, 4.2, 12), CF(2.7, 2.1, 0), C(98, 78, 44), M.Metal, nil, true }, { V(5.6, 4.2, 0.3), CF(0, 2.1, -6), C(98, 78, 44), M.Metal, nil, true }, { V(5.6, 4.2, 0.3), CF(0, 2.1, 6), C(98, 78, 44), M.Metal, nil, true }, { V(5.4, 0.3, 11.8), CF(0, 2.6, 0), C(92, 84, 76), M.Pebble, nil, true } })
-- lock-up
put("Workbench", CF(3.5, 0, 76.2) * CFrame.Angles(0, math.pi, 0), F.Props)
thing("Shelf", CF(11.2, 0, 72.6), { { V(1.5, 0.2, 9.6), CF(0, 2, 0), C(96, 100, 104), M.Metal, nil, true }, { V(1.5, 0.2, 9.6), CF(0, 4.4, 0), C(96, 100, 104), M.Metal, nil, true }, { V(1.5, 0.2, 9.6), CF(0, 6.8, 0), C(96, 100, 104), M.Metal, nil, true }, { V(1.4, 7.4, 0.2), CF(0, 3.7, 4.8), C(70, 74, 78), M.Metal }, { V(1.4, 7.4, 0.2), CF(0, 3.7, -4.8), C(70, 74, 78), M.Metal }, { V(1.2, 1.4, 2.4), CF(0, 2.8, 2.6), C(130, 98, 64), M.Cardboard }, { V(1.2, 1.2, 1.8), CF(0, 5.1, -2), C(120, 90, 60), M.Cardboard }, { V(1, 0.8, 1.4), CF(0, 2.5, -2.4), C(96, 34, 28), M.Metal } })
for _, d in ipairs({ { 5.0, 0.5 }, { 11.0, -0.5 } }) do P(V(3, 7.3, 0.2), CF(d[1], 3.7, 58.7) * CFrame.Angles(0, math.rad(90) + d[2], 0), C(66, 74, 70), M.Metal, F.Props, { CanCollide = true }) end
-- fences. The rope gate stands open until the mission closes it
stretch("Fence", CF(-5.25, 0, 39.6), 0.337)
stretch("Fence", CF(5.25, 0, 39.6), 0.337)
stretch("Fence", CF(-3.5, 0, 41.2) * CFrame.Angles(0, math.rad(80), 0), 0.337)
stretch("Fence", CF(3.5, 0, 41.2) * CFrame.Angles(0, math.rad(-80), 0), 0.337)
for i = 0, 1 do stretch("Fence", CF(63, 0, 115.5 + i * 11) * CFrame.Angles(0, math.pi / 2, 0), 1.06) end
stretch("Fence", CF(63, 0, 154) * CFrame.Angles(0, math.pi / 2, 0), 1.15)
end
-- iron rail on the steps and wood along the lot
for _, x in ipairs({ 13.5, 26.5 }) do cyl(V(x, 3.2, 62), V(x, 7.2, 70), 0.2, IRON, M.Metal) cyl(V(x, 0, 62.2), V(x, 3.2, 62.2), 0.2, IRON, M.Metal) cyl(V(x, 4, 69.8), V(x, 7.2, 69.8), 0.2, IRON, M.Metal) end
if not THINGS then
-- ends of the street
for _, z in ipairs({ -16, -44 }) do P(V(3, 15, 1.2), CF(-75.5, 7.5, z), C(58, 62, 64), M.Metal, F.Buildings, { CanCollide = true }) end
P(V(17, 4.5, 60), CF(-75.5, 17.25, -30), C(62, 58, 54), M.CorrodedMetal, F.Buildings, { CanCollide = true })
for z = -58, -2, 4 do P(V(17.4, 4, 0.4), CF(-75.5, 17.2, z), C(52, 50, 48), M.Metal, F.Buildings, NO) end
for i = 0, 3 do -- road works
	thing("RoadWorks", CF(61 + i * 4, -0.6, -33.5), { { V(3.6, 0.8, 0.2), CF(0, 3, 0), C(190, 84, 40), M.SmoothPlastic, nil, true }, { V(3.6, 0.8, 0.2), CF(0, 1.6, 0), C(200, 200, 196), M.SmoothPlastic, nil, true }, { V(0.2, 3.6, 0.8), CF(-1.6, 1.8, 0), IRON, M.Metal }, { V(0.2, 3.6, 0.8), CF(1.6, 1.8, 0), IRON, M.Metal } })
end
for x = 58, 76, 6 do for _, z in ipairs({ -7.6, -1 }) do cyl(V(x, 0, z), V(x, 24, z), 0.25, C(96, 100, 104), M.Metal) end end
for y = 7, 23, 8 do P(V(18, 0.3, 6.6), CF(67, y, -4.3), WOOD, M.WoodPlanks, F.Props, { CanCollide = true }) cyl(V(58, y + 3, -7.6), V(76, y + 3, -7.6), 0.2, C(96, 100, 104), M.Metal) end
-- road paint
for x = -86, 86, 10 do P(V(4.5, 0.03, 0.4), CF(x, -0.585, -30), C(150, 134, 84), M.SmoothPlastic, F.Ground, { CanCollide = false, CanQuery = false, Transparency = 0.35 }) end
end
for _, d in ipairs({ { V(10, 34, 100), V(-117, 17, -30) }, { V(10, 34, 100), V(117, 17, -30) }, { V(12, 26, 80), V(124, 13, 135) } }) do P(d[1], d[2], C(40, 44, 50), M.Concrete, F.Buildings, { CanCollide = true }) end
-- nobody leaves
for _, b in ipairs({ { -72, -71, 0, 40, -62, 2 }, { 78, 79, 0, 40, -62, 2 }, { 62.8, 63.2, 0, 40, 132, 148 } }) do wall(unpack(b)) end

local start = P(V(4, 0.2, 4), CFrame.lookAt(V(13.5, 0.1, -52), V(-3.5, 0.1, 8)), DARK, M.SmoothPlastic, map, { CanCollide = false, CanQuery = false, Transparency = 1 })
start.Name = "PlayerStart"
for _, l in ipairs(F.Buildings:GetDescendants()) do if l:IsA("BasePart") and l.Transparency == 0 and not l:GetAttribute("House") and l.Size.Magnitude > 14 then l.CastShadow = true end end
local sky = Instance.new("Sky")
sky.SkyboxBk, sky.SkyboxFt, sky.SkyboxLf, sky.SkyboxRt, sky.SkyboxUp, sky.SkyboxDn = PIC.SkySide, PIC.SkySide, PIC.SkySide, PIC.SkySide, PIC.SkyUp, PIC.SkyDown
sky.CelestialBodiesShown, sky.StarCount, sky.Parent = false, 0, map
for k, v in pairs({
	ClockTime = 10, Latitude = 75, Brightness = 0.3, Ambient = C(66, 75, 93), OutdoorAmbient = C(80, 92, 114), EnvDiffuse = 0.2, EnvSpecular = 1, Exposure = 0.2, ShiftTop = C(200, 215, 255),
	AtmoDensity = 0.3, AtmoOffset = 0, AtmoHaze = 1.4, AtmoColor = C(62, 72, 90), AtmoDecay = C(44, 50, 64), CCContrast = 0.03, CCSaturation = -0.06, CCBrightness = 0.01, CCTint = C(250, 252, 255),
	BloomIntensity = 0.55, BloomSize = 20, BloomThreshold = 1.1,
}) do map:SetAttribute(k, v) end
texMap(map)
map.Parent = SS.Maps
for _, c in ipairs(SS.Maps:GetChildren()) do
	if c.Name == "Map_M1" and c ~= map then
		for _, n in ipairs({ "Houses", "Things" }) do
			local f = c:FindFirstChild(n)
			if f then f.Parent = map end
		end
		for _, l in ipairs(c.Lights:GetChildren()) do -- the finished lamp bodies hang in their lamps
			local to = F.Lights:FindFirstChild(l.Name)
			for _, b in ipairs(l:GetChildren()) do
				if to and b:GetAttribute("Finished") then b.Parent = to end
			end
		end
		c:Destroy()
	end
end
local a, b = mapStats(map)
return "Map_M1: " .. a .. " parts, " .. b .. " meshes"
