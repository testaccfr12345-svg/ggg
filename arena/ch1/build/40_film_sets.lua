-- ReplicatedStorage.Sets: Marco's shop inside and out (ShopClean, ShopBurnt), the room of the film, the black car of the film, small things.
-- Everything in shop space: 0 = middle of the roll door on the sidewalk, +z = street, +x = right seen from the street, y up. Pivot of every set = that 0. In Map_M1: CFrame.new(18.05, 0, -60).
-- The map and the hideout may clone them too. Names inside that others may move: Slats.Slat1 .. Slat20 (1 = lowest), Lamp (pivot = hook), Sign.L01 .. L11, Awning, Front, Cart, Truck, Boards, Candles, Lock, Inside, Things
local V, CF, A = Vector3.new, CFrame.new, CFrame.Angles
local rad = math.rad
local RS = game:GetService("ReplicatedStorage")
local sets = K.fresh(RS, "Folder", "Sets")
local OUT = CF(-18.05, 0, 60) -- map -> shop space
local EDGE, SLAT = 8.6, 0.43 -- the open door ends here, one slat of the roll door

local function part(parent, name, size, cf, color, material, variant, o)
	local p = Instance.new("Part")
	p.Name, p.Size, p.CFrame = name, size, typeof(cf) == "Vector3" and CF(cf) or cf
	p.Color = Color3.fromRGB(color[1], color[2], color[3])
	p.Material, p.MaterialVariant = Enum.Material[material or "SmoothPlastic"], variant or ""
	p.TopSurface, p.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
	p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = true, false, false, false, true
	for k, v in o or {} do
		p[k] = v
	end
	p.Parent = parent
	return p
end
local function box(parent, name, x0, x1, y0, y1, z0, z1, color, material, variant, o)
	return part(parent, name, V(x1 - x0, y1 - y0, z1 - z0), V((x0 + x1) / 2, (y0 + y1) / 2, (z0 + z1) / 2), color, material, variant, o)
end
local function rod(parent, name, a, b, thick, color, material, o)
	local d = b - a
	local p = part(parent, name, V(d.Magnitude, thick, thick), CFrame.lookAt((a + b) / 2, b, math.abs(d.Unit.Y) > 0.99 and Vector3.zAxis or Vector3.yAxis) * A(0, rad(90), 0), color, material or "SmoothPlastic", nil, o)
	p.Shape = Enum.PartType.Cylinder
	return p
end
local function group(parent, name)
	local m = K.new("Model", parent, { Name = name })
	return m
end
local function quiet(m) -- only to look at
	for _, p in m:GetDescendants() do
		if p:IsA("BasePart") then
			p.CanCollide, p.CanQuery, p.CanTouch, p.Anchored = false, false, false, true
		end
	end
	return m
end
local function put(parent, model, cf, name) -- a finished model of the catalog at a place of the shop
	local m = quiet(K.finished(model))
	for _, p in m:GetChildren() do
		if p.Name == "Solid" or p.Name == "Dark" then
			p:Destroy()
		end
	end
	m:PivotTo(cf)
	m.Name = name or model
	m.Parent = parent
	return m
end
local function made(name) -- one of our own models of film/sets: K.model + its pictures
	local m = K.model(name, "Precise")
	for _, p in m:GetChildren() do
		local set = K.has(name .. "_C") and name
		if set then
			K.skin(p, set)
		end
	end
	return m
end

-- ===== the shop, clean = before the fire
local function shop(clean)
	local m = Instance.new("Model")
	m.Name = clean and "ShopClean" or "ShopBurnt"
	local inside = group(m, "Inside")
	local wall = clean and { 198, 190, 174 } or { 66, 62, 60 }
	local low = clean and { 96, 128, 126 } or { 48, 48, 49 }
	local floor = clean and { 176, 172, 164 } or { 92, 88, 84 }
	local top = clean and { 120, 114, 106 } or { 44, 42, 41 }
	local W = { "Concrete", "M1_Plaster" }
	box(inside, "Floor", -8.05, 11.95, -1, 0, -26, 0, floor, "Concrete", "M1_ConcreteDry")
	box(inside, "Ceiling", -8.55, 12.45, 10, 10.8, -26.5, 0.2, top, W[1], W[2])
	local function both(name, x0, x1, z0, z1, y0, y1) -- a wall: sea green up to 3, dirty cream above, a dark line between
		y0, y1 = y0 or 0, y1 or 10
		if y0 < 3 then
			box(inside, name .. "Low", x0, x1, y0, math.min(3, y1), z0, z1, low, W[1], W[2])
		end
		if y1 > 3 then
			box(inside, name, x0, x1, math.max(3, y0), y1, z0, z1, wall, W[1], W[2])
		end
	end
	both("WallLeft", -8.55, -8.05, -26, 0)
	both("WallRight", 11.95, 12.45, -26, 0)
	both("WallBack", -8.55, 12.45, -26.5, -26)
	both("FrontL", -8.05, -6.55, -0.95, -0.6)
	both("FrontM", 6.55, 6.85, -0.95, -0.6)
	both("FrontR", 10.35, 11.95, -0.95, -0.6)
	both("FrontOver", -8.05, 11.95, -0.95, -0.6, EDGE, 10)
	both("FrontDoorOver", 6.85, 10.35, -0.95, -0.6, 7.25, EDGE)
	for _, x in { -8.05, 11.95 } do -- the painted line between the two colours
		box(inside, "Line", x - 0.02, x + 0.02, 2.96, 3.06, -26, -0.95, clean and { 52, 70, 70 } or { 34, 34, 35 }, "SmoothPlastic")
	end
	box(inside, "Line", -8.05, 11.95, 2.96, 3.06, -26.02, -25.98, clean and { 52, 70, 70 } or { 34, 34, 35 }, "SmoothPlastic")
	local steel = clean and { 104, 106, 104 } or { 58, 50, 46 }
	for _, z in { -5.9, -14, -21 } do -- steel beams
		box(inside, "Beam", -8.05, 11.95, 9.35, 9.45, z - 0.35, z + 0.35, steel, "Metal", "HitMetal")
		box(inside, "Beam", -8.05, 11.95, 9.9, 10, z - 0.35, z + 0.35, steel, "Metal", "HitMetal")
		box(inside, "Beam", -8.05, 11.95, 9.45, 9.9, z - 0.06, z + 0.06, steel, "Metal", "HitMetal")
	end
	box(inside, "RollBox", -6.85, 6.85, 8.7, 9.95, -2.15, -0.95, clean and { 118, 122, 124 } or { 62, 56, 54 }, "Metal", "HitMetal")
	both("Pillar", 7.6, 9.2, -6.7, -5.1)
	if clean then
		box(inside, "FloorLine", -6.4, 6.4, 0, 0.012, -2.9, -2.6, { 196, 160, 60 }, "Concrete", "M1_ConcreteDry")
	end

	-- outside
	local front = put(m, "House_Marco", OUT, "Front")
	if clean then
		local soot = front:FindFirstChild("F_Marco_Soot")
		if soot then
			soot:Destroy()
		end
	end
	put(m, clean and "AwningClean" or "Awning", CF(1.95, 10.25, 3.75), "Awning")
	put(m, clean and "MarcoSignClean" or "MarcoSign", CF(1.95, 11.5, 7.4) * A(0, 0, rad(-2.5)), "Sign")
	local slats = group(m, "Slats")
	for i = 1, 20 do
		local s = quiet(K.finished("House_Slat"))
		local p = s:FindFirstChildWhichIsA("MeshPart")
		p.Name, p.CFrame = "Slat" .. i, CF(0, 0.215 + (i - 1) * SLAT, -0.75)
		p.CastShadow = true
		p.Parent = slats
		s:Destroy()
	end

	-- things
	put(m, "CageBulbShop", CF(-3.4, 9.6, -5.2), "Lamp")
	if clean then
		local cart = group(m, "Cart")
		put(cart, "RedCart", CF(-3.4, 0, -4.4), "Body")
		put(m, "WorkBench", CF(10.6, 0, -13.5) * A(0, rad(-90), 0), "Bench")
		put(m, "Shelf", CF(0.15, 0, -25.1) * A(0, rad(90), 0), "Shelf")
		put(m, "RadioRed", CF(10.9, 5.1, -11), "Radio")
	else
		put(m, "MarcoBoards", OUT * CF(26.65, 0.05, -59.95), "Boards")
		put(m, "MarcoCandles", OUT * CF(26.7, 0, -58.4), "Candles")
	end
	if K.has(clean and "Pickup" or "PickupBurnt") then
		local t = made(clean and "Pickup" or "PickupBurnt")
		t.Name = "Truck"
		t:PivotTo(CF(2.4, 0, -15.3) * A(0, rad(180), 0))
		t.Parent = m
	end
	m.WorldPivot = CF()
	m.Parent = sets
	return m
end
shop(true)
shop(false)

-- ===== the black car that brings them (front -z, like the one of the map, but with its own doors and windows)
local car = quiet(K.finished("BlackCar"))
for _, p in car:GetChildren() do
	if p.Name == "Solid" or p.Name == "Dark" then
		p:Destroy()
	end
end
car.Name, car.WorldPivot = "FilmCar", CF()
car.Parent = sets

-- ===== the room: 0 = middle of the floor, window at -z
local room = Instance.new("Model")
room.Name = "FilmRoom"
local WALL = { 124, 112, 100 }
box(room, "Floor", -7, 7, -0.5, 0, -6, 6.4, { 120, 98, 78 }, "Wood", "HitWood")
box(room, "Ceiling", -7.5, 7.5, 9, 9.5, -6.5, 6.5, { 92, 86, 80 }, "Concrete", "M1_Plaster")
box(room, "WallL", -7.5, -7, 0, 9, -6.5, 6.5, WALL, "Concrete", "M1_Plaster")
box(room, "WallR", 7, 7.5, 0, 9, -6.5, 6.5, WALL, "Concrete", "M1_Plaster")
box(room, "WallB", -7.5, 7.5, 0, 9, 6.4, 6.9, WALL, "Concrete", "M1_Plaster")
box(room, "WindowL", -7, -2.2, 0, 9, -6.5, -6, WALL, "Concrete", "M1_Plaster")
box(room, "WindowR", 3, 7, 0, 9, -6.5, -6, WALL, "Concrete", "M1_Plaster")
box(room, "WindowLow", -2.2, 3, 0, 2.8, -6.5, -6, WALL, "Concrete", "M1_Plaster")
box(room, "WindowOver", -2.2, 3, 7, 9, -6.5, -6, WALL, "Concrete", "M1_Plaster")
for _, x in { -2.1, 0.4, 2.9 } do
	box(room, "Frame", x - 0.09, x + 0.09, 2.8, 7, -6.35, -6.12, { 62, 56, 50 }, "Wood", "HitWood")
end
for _, y in { 2.88, 4.9, 6.92 } do
	box(room, "Frame", -2.2, 3, y - 0.09, y + 0.09, -6.35, -6.12, { 62, 56, 50 }, "Wood", "HitWood")
end
room.WorldPivot = CF()
room.Parent = sets
K.say("Sets: " .. #sets:GetChildren())
