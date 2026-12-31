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
local LOOKS = K.data("looks.json") -- made by film/sets/make/register.py: what every mesh wears
local function kit(name, near) -- a model of film/sets, models/house, models/square, models/money with its pictures. near = it comes right in front of the eye
	if not LOOKS[name] then
		K.say("careful: " .. name .. " is missing, its place stays empty (film/sets/make/register.py)")
		return K.new("Model", nil, { Name = name })
	end
	local m = K.model(name, near and "Precise" or nil)
	for _, p in m:GetChildren() do
		local s = LOOKS[name][p.Name]
		if not s then
			K.say("careful: " .. name .. "/" .. p.Name .. " is not in looks.json")
		elseif s.set then
			K.skin(p, s.set, { alpha = s.alpha })
			p.CastShadow = not s.alpha
			if s.alpha then
				p.Transparency = 0.02
			end
		else
			p.Material, p.Color, p.Transparency = Enum.Material[s.mat], Color3.fromRGB(s.col[1], s.col[2], s.col[3]), s.tr
			p.CastShadow = s.tr < 0.1 and s.mat ~= "Neon"
		end
	end
	return m
end
local function add(parent, name, cf, as, scale)
	local m = kit(name)
	if scale then
		m:ScaleTo(scale)
	end
	m:PivotTo(cf)
	m.Name = as or name
	m.Parent = parent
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
	add(m, clean and "Pickup" or "PickupBurnt", CF(2.4, 0, -15.3) * A(0, rad(180), 0), "Truck")
	local TOLEFT, TORIGHT = A(0, rad(90), 0), A(0, rad(-90), 0) -- hangs on the left wall, on the right wall
	local rest = group(m, "Rest")
	if clean then
		local cart = group(m, "Cart")
		put(cart, "RedCart", CF(-3.4, 0, -4.4), "Body")
		put(m, "WorkBench", CF(10.6, 0, -13.5) * TORIGHT, "Bench")
		put(m, "Shelf", CF(0.15, 0, -25.1) * TOLEFT, "Shelf")
		put(m, "RadioRed", CF(10.9, 5.1, -11), "Radio")
		add(rest, "FilmToolBoard", CF(-8.04, 5.6, -7.5) * TOLEFT)
		add(rest, "FilmSwitch", CF(-8.04, 4.4, -1.6) * TOLEFT)
		add(rest, "Calendar", CF(7.585, 5.2, -5.9) * TORIGHT)
		add(rest, "FilmTyres", CF(-8.05, 0, -22.7))
		add(rest, "FilmCabinet", CF(-4.05, 0, -22.7))
		add(rest, "FilmWires", CF(0.6, 9.35, -14)) -- where Vargo looks when he says it
		add(rest, "Hd_ToolBox", CF(5.9, 0, -8.9) * A(0, rad(70), 0))
		add(rest, "OilStain", CF(2.6, 0.012, -11.4))
		add(rest, "OilDrops", CF(-0.6, 0.012, -8.2) * A(0, rad(40), 0))
	else
		put(m, "MarcoBoards", OUT * CF(26.65, 0.05, -59.95), "Boards")
		put(m, "MarcoCandles", OUT * CF(26.7, 0, -58.4), "Candles")
		-- Map_M1 stands a burnt steel cabinet at x -2.3 to -0.2, z -14.2 to -11.2: that place and the way to it stay free
		add(rest, "Hd_BeamPile", CF(-5.3, 0, -16.2) * A(0, rad(90), 0))
		add(rest, "Hd_BeamLong", CFrame.fromMatrix(V(0.45, 2.45, -17.6), V(6.1, 4.8, 6).Unit, V(-0.37, 0.87, -0.32).Unit)) -- fell from the ceiling onto the cab of the truck
		add(rest, "Hd_BeamBroken", CF(5.6, 0, -4.4) * A(0, rad(-38), 0))
		add(rest, "Hd_BurntCabinet", CF(-4.6, 0, -23.6))
		add(rest, "Hd_BurntShelf", CF(1.6, 0, -25))
		for _, p in add(rest, "Hd_MeltedChair", CF(5.9, 0, -8.6) * A(0, rad(-130), 0)):GetChildren() do -- it was white, the smoke has made it brown
			p.SurfaceAppearance.Color = Color3.fromRGB(112, 98, 84)
		end
		add(rest, "Hd_SootWall", CF(-8.03, 0, -9) * TOLEFT)
		add(rest, "Hd_SootWall", CF(-8.03, 0, -18.5) * TOLEFT)
		add(rest, "Hd_SootWall", CF(11.93, 0, -12) * TORIGHT)
		add(rest, "Hd_SootWall", CF(0, 0, -25.98), nil, 1.05)
		add(rest, "Hd_SootBand", CF(0, 9.98, -0.97) * A(0, rad(180), 0))
		add(rest, "Hd_SootCeil", CF(2, 9.98, -13.4))
		add(rest, "Hd_SootFloor", CF(1.8, 0.02, -10.2))
		add(rest, "Hd_SootFloor", CF(-4.6, 0.024, -8.2) * A(0, rad(90), 0))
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
local WALL, OLD = { 132, 128, 122 }, { "Concrete", "Film_Peeled" }
box(room, "Floor", -7, 7, -0.5, 0, -6, 6.4, { 150, 138, 126 }, "WoodPlanks", "Film_Boards")
box(room, "Ceiling", -7.5, 7.5, 9, 9.5, -7, 6.9, { 92, 88, 84 }, "Concrete", "M1_Plaster")
box(room, "WallL", -7.5, -7, 0, 9, -7, 6.9, { 150, 142, 132 }, OLD[1], OLD[2])
box(room, "WallR", 7, 7.5, 0, 9, -7, 6.9, WALL, OLD[1], OLD[2])
box(room, "WallB", -7, 7, 0, 9, 6.4, 6.9, WALL, OLD[1], OLD[2])
box(room, "WindowL", -7, -4.4, 0, 9, -7, -6, WALL, OLD[1], OLD[2]) -- the hole: 8 x 5, its middle at x -0.4
box(room, "WindowR", 3.6, 7, 0, 9, -7, -6, WALL, OLD[1], OLD[2])
box(room, "WindowLow", -4.4, 3.6, 0, 2.5, -7, -6, WALL, OLD[1], OLD[2])
box(room, "WindowOver", -4.4, 3.6, 7.5, 9, -7, -6, WALL, OLD[1], OLD[2])
for _, z in { -1.6, 3 } do -- beams of the floor above
	box(room, "Beam", -7, 7, 8.35, 9, z - 0.3, z + 0.3, { 84, 74, 64 }, "Wood", "HitWood")
end
add(room, "WindowSteel", CF(-0.4, 2.5, -6), "Window")
add(room, "Cot", CF(-3.35, -0.22, -0.45) * A(0, rad(-90), 0)) -- its long side to the window, the pillow left
add(room, "Nightstand", CF(2.2, 0, -2.6) * A(0, rad(180), 0))
add(room, "ChairWood", CF(5.3, 0, -3.6) * A(0, rad(-62), 0))
add(room, "It_Backpack", CF(5.25, 1.78, -3.55) * A(0, rad(-70), 0))
add(room, "News", CF(-6.985, 5.5, -0.6) * A(0, rad(90), 0))
add(room, "CalendarRoom", CF(-6.985, 5.6, 1.8) * A(0, rad(90), 0))
-- what one sees through the window: the house across the yard, two windows with somebody still awake, a red sign
local view = group(room, "View")
box(view, "House", -26, 26, -14, 17, -31, -30, { 40, 42, 48 }, "Brick", "M1_BrickSoot", { CastShadow = false })
for i, x in { -15, -9.5, -4, 1.5, 7, 12.5 } do
	for j, y in { -2.6, 4.2, 11 } do
		local lit = (i == 2 and j == 2) or (i == 5 and j == 3)
		box(view, "Pane", x, x + 2.3, y, y + 3.4, -29.98, -29.9, lit and { 226, 170, 112 } or { 16, 18, 24 }, lit and "Neon" or "Glass", nil, { CastShadow = false })
		if lit then -- a cross in the window
			box(view, "Bar", x + 1.05, x + 1.25, y, y + 3.4, -29.9, -29.8, { 24, 22, 22 })
			box(view, "Bar", x, x + 2.3, y + 1.9, y + 2.1, -29.9, -29.8, { 24, 22, 22 })
		end
	end
end
box(view, "Neon", 5.2, 5.42, 1.5, 8.2, -21, -20.8, { 255, 52, 38 }, "Neon", nil, { CastShadow = false })
box(view, "NeonArm", 5.2, 5.42, 7.4, 7.6, -30, -21, { 20, 20, 22 }, "Metal", "HitMetal", { CastShadow = false })
room.WorldPivot = CF()
room.Parent = sets

-- ===== small things. Every model stands with its 0 where the film takes hold of it
local bits = group(sets, "Bits")
local function bit(as, name, near)
	local m = quiet(kit(name, near))
	m.Name, m.WorldPivot = as, CF()
	m.Parent = bits
	return m
end
for as, name in { Torch = "FilmTorch", Wrench = "FilmWrench", Nut = "FilmNut", Strand = "FilmStrand", ChainLying = "FilmChainLying", Envelope = "FilmEnvelope", Sockets = "FilmSockets", Keys = "FilmKeys", Rag = "FilmRag", HandNear = "FilmHandNear", Cap = "FilmCap" } do
	bit(as, name, true)
end
do -- the envelope had FRI written on it. The talk is about his money now (user, 31 Dec 2026), so the bill lies on it: 12,000
	local slip = part(bits.Envelope, "Slip", V(1.07, 0.64, 0.012), CFrame.fromMatrix(V(0, 0.068, 0), V(-1, 0, 0), V(0, 0, -1), V(0, -1, 0)), { 226, 216, 188 }, "SmoothPlastic", nil, { CastShadow = false })
	local g = K.new("SurfaceGui", nil, { Name = "Gui", Face = Enum.NormalId.Front, SizingMode = Enum.SurfaceGuiSizingMode.FixedSize, CanvasSize = Vector2.new(428, 256), LightInfluence = 1 })
	K.new("TextLabel", g, { Name = "Sum", Text = "12,000", FontFace = Font.new("rbxasset://fonts/families/PermanentMarker.json"), TextSize = 118, Size = UDim2.fromScale(1, 1), TextColor3 = Color3.fromRGB(38, 34, 32), BackgroundTransparency = 1, Rotation = -3 })
	g.Parent = slip
end
bit("Bag", "FilmBag")
bit("Can", "FilmCan")
bit("Cup", "It_Mug")
local phone = bit("Phone", "It_Phone")
if phone:FindFirstChild("Cracks") then -- that crack belongs to Tito
	phone.Cracks:Destroy()
end
local knife = quiet(K.model("Knife", "Precise")) -- the knife of the game: tip +Y, edge -Z
knife:ScaleTo(1.35)
knife.Name = "Knife"
knife.Parent = bits

-- his phone from near: the same phone 2.18 times as big, upright, glass to +z, and what stands on it
local near = Instance.new("Model")
near.Name = "PhoneNear"
local body = quiet(kit("It_Phone", true))
body:ScaleTo(2.18)
for _, p in body:GetChildren() do
	if p.Name == "Cracks" then
		p:Destroy()
		continue
	end
	p.CFrame = A(rad(90), 0, 0) * CF(0, -0.06, 0) * p.CFrame
	p.Parent = near
end
local glass = part(near, "Display", V(0.71, 1.39, 0.01), CF(0, 0, 0.068), { 8, 9, 12 }, "SmoothPlastic", nil, { CastShadow = false })
local gui = K.new("SurfaceGui", nil, { Name = "Gui", Face = Enum.NormalId.Back, SizingMode = Enum.SurfaceGuiSizingMode.FixedSize, CanvasSize = Vector2.new(360, 705), LightInfluence = 0, Brightness = 1.15, ClipsDescendants = true, ResetOnSpawn = false })
local function word(name, text, font, size, x, y, w, h, color, align)
	return K.new("TextLabel", gui, { Name = name, Text = text, FontFace = font, TextSize = size, Position = UDim2.fromOffset(x, y), Size = UDim2.fromOffset(w, h), TextColor3 = Color3.fromRGB(color[1], color[2], color[3]), BackgroundTransparency = 1, TextXAlignment = Enum.TextXAlignment[align or "Center"], TextYAlignment = Enum.TextYAlignment.Center, TextWrapped = true })
end
local SANS = Font.new("rbxasset://fonts/families/BuilderSans.json", Enum.FontWeight.Medium)
local BOLD = Font.new("rbxasset://fonts/families/BuilderSans.json", Enum.FontWeight.Bold)
K.new("Frame", gui, { Name = "Back", Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.fromRGB(14, 15, 19), BorderSizePixel = 0, ZIndex = 0 })
word("Clock", "22:41", BOLD, 30, 24, 16, 120, 36, { 230, 232, 238 }, "Left")
word("Bars", "4G", SANS, 24, 236, 16, 100, 36, { 150, 154, 164 }, "Right")
word("Who", "FRIEND?", BOLD, 34, 20, 78, 320, 44, { 236, 236, 240 })
K.new("Frame", gui, { Name = "Line", Position = UDim2.fromOffset(0, 140), Size = UDim2.new(1, 0, 0, 2), BackgroundColor3 = Color3.fromRGB(46, 48, 56), BorderSizePixel = 0 })
local function bubble(name, text, y, h)
	local f = K.new("Frame", gui, { Name = name, Position = UDim2.fromOffset(18, y), Size = UDim2.fromOffset(300, h), BackgroundColor3 = Color3.fromRGB(52, 55, 64), BorderSizePixel = 0, Visible = false })
	K.new("UICorner", f, { CornerRadius = UDim.new(0, 24) })
	K.new("TextLabel", f, { Name = "Text", Text = text, FontFace = SANS, TextSize = 36, Position = UDim2.fromOffset(20, 8), Size = UDim2.new(1, -36, 1, -16), TextColor3 = Color3.fromRGB(240, 240, 243), BackgroundTransparency = 1, TextXAlignment = Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Center, TextWrapped = true })
	return f
end
bubble("One", "I know who killed Marco.", 164, 148) -- three lines of 36 and air around them: the message was cut off at the edge (30 Dec 2026)
bubble("Two", "I can help you get him.", 326, 148)
local dots = bubble("Dots", "", 326, 56)
dots.Size = UDim2.fromOffset(110, 56)
dots.Text:Destroy()
for i = 1, 3 do
	local d = K.new("Frame", dots, { Name = "Dot" .. i, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(30 + (i - 1) * 25, 28), Size = UDim2.fromOffset(13, 13), BackgroundColor3 = Color3.fromRGB(190, 194, 204), BorderSizePixel = 0 })
	K.new("UICorner", d, { CornerRadius = UDim.new(1, 0) })
end
gui.Parent = glass
near.WorldPivot = CF()
near.Parent = bits
K.say("Sets: " .. #sets:GetChildren() .. ", small things: " .. #bits:GetChildren())
