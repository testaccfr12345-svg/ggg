-- Map_M4: the parking garage of Mission 4. All numbers: maps/Map_M4/make.py -> maps/Map_M4/layout.json. Nothing is measured here.
-- Walls and floors are boxes with own concrete (52_map_m4_materials.lua), paint, dirt and ceiling are few big meshes (maps/Map_M4/make/meshes.py), things are finished models (K.prop, K.finished).
local V, CF = Vector3.new, CFrame.new
local L = K.data("layout.json")
local M = K.map("Map_M4")
local F = M.F
for _, n in { "Moving", "Marks", "Areas", "Uses", "Paths" } do
	F[n] = K.new("Folder", M.map, { Name = n })
end
local LOOK = { -- material, picture, colour
	floor = { "Concrete", "M4_Floor" }, floorwet = { "Concrete", "M4_Floor", { 176, 186, 194 } }, rampwet = { "Concrete", "M4_Ramp" }, slab = { "Concrete", "M1_SlabWet" }, asphalt = { "Asphalt", "M1_AsphaltWet" },
	wall = { "Concrete", "M4_Wall" }, ceil = { "Concrete", "M4_Ceil" }, pillar = { "Concrete", "M4_Wall" }, booth = { "Concrete", "M1_Plaster", { 214, 212, 200 } }, path = { "Concrete", "M4_Floor", { 206, 208, 200 } }, stair = { "Concrete", "M4_Floor", { 232, 232, 224 } }, lino = { "Concrete", "M4_Floor", { 196, 190, 172 } },
	plaster = { "Concrete", "M1_Plaster" }, brick = { "Brick", "M1_BrickGrey" }, dark = { "Concrete", "M4_Wall", { 70, 74, 78 } }, band = { "Concrete", "M4_Band" }, steel = { "Metal", "HitMetal", { 104, 112, 112 } }, paint = { "Concrete", "", { 206, 210, 200 } },
}
local GREEN = { 58, 88, 80 } -- the old paint of the house on rails and doors
local NO = { CanCollide = false, CanQuery = false }
local function ghost(name, o) -- an invisible part that only says a place
	o = o or {}
	o.Name, o.Transparency, o.CanCollide, o.CanQuery = name, 1, false, false
	return o
end
local function say(p, attr)
	for k, v in attr or {} do
		p:SetAttribute(k, v)
	end
	return p
end
local A, rad = CFrame.Angles, math.rad
-- Models whose picture is not there yet keep a fitting plain surface: { material, picture, colour }. As soon as the picture is in the table, it wins
local PLAIN = {
	MN_Concrete = { "Concrete", "M4_Wall", { 236, 238, 234 } }, MN_Garage = { "Metal", "HitMetal", { 122, 128, 124 } }, T_Tech = { "Plastic", "HitPlastic", { 128, 126, 114 } }, T_Screens = { "SmoothPlastic", "", { 14, 18, 18 } },
	ArmA = { "Metal", "", { 196, 194, 184 } }, ArmB = { "Metal", "", { 178, 44, 32 } }, Post = { "Metal", "HitMetal", { 176, 140, 52 } }, Pipe = { "Metal", "HitMetal", { 142, 42, 34 } },
}
local function plain(m, name)
	for _, p in m:GetDescendants() do
		local e = p:IsA("MeshPart") and K.about(name).meshes[p.Name]
		if e and e.set and not K.has((string.gsub(e.set, "^T_", "T_")) .. "_C") then
			local look = PLAIN[p.Name] or PLAIN[e.set]
			if look then
				p:ClearAllChildren()
				p.TextureID, p.Material, p.MaterialVariant, p.Color = "", Enum.Material[look[1]], look[2], Color3.fromRGB(look[3][1], look[3][2], look[3][3])
			end
		end
	end
	return m
end
local function prop(name, cf, o) -- a finished model of any set
	return plain(M:prop(name, cf, o), name)
end
local function thing(name, attr, folder)
	return say(K.new("Model", F[folder or "Moving"], { Name = name }), attr)
end

-- ===== boxes, slopes, stairs
for _, b in L.boxes do
	local p
	if b.tilt then
		local t = b.tilt
		p = M:part(V(t[4], t[5], t[6]), CF(t[1], t[2], t[3]) * CFrame.Angles(t[7], 0, 0), LOOK[b.look][3] or { 255, 255, 255 }, LOOK[b.look][1], b.folder, { Name = b.name, MaterialVariant = LOOK[b.look][2] })
		p:SetAttribute("Surface", true)
	else
		local a = b.at
		p = M:box(a[1], a[2], a[3], a[4], a[5], a[6], LOOK[b.look], b.folder, b.name, b.solid == false and NO or nil)
	end
	if b.see then -- feet and bullets stop here, the finished model shows
		p.Transparency = 1
		local a = b.at
		local mid = CF((a[1] + a[2]) / 2, 0, (a[5] + a[6]) / 2)
		if b.kit == "GarageWall" then
			prop("GarageWall", mid * CF(0, -0.4, 0), { yaw = if a[2] - a[1] < 2 then 90 else 0, solid = false })
		else
			error("no finished look for " .. b.name)
		end
	end
	if b.number then -- its number stands on a field of green paint (paint: M4_Marks)
		local at = p.Position
		M:part(V(2.36, 2.4, 2.36), V(at.X, 6.35, at.Z), { 255, 255, 255 }, "Concrete", "Props", { Name = "Field", MaterialVariant = "M4_Band", CanCollide = false, CanQuery = false })
	end
	if b.folder == "Buildings" and p.CanCollide and p.Size.Magnitude > 9 then
		p.CastShadow = true
	end
end
for _, s in L.slopes do -- y1 = height at z0
	local w = K.new("WedgePart", F.Ground, { Name = s.name, Anchored = true, CanTouch = false, CastShadow = false, Material = Enum.Material[LOOK[s.look][1]], MaterialVariant = LOOK[s.look][2] })
	w.Size, w.CFrame = V(s.x1 - s.x0, s.y1 - s.y0, s.z1 - s.z0), CF((s.x0 + s.x1) / 2, (s.y0 + s.y1) / 2, (s.z0 + s.z1) / 2) * CFrame.Angles(0, math.pi, 0)
	local c = LOOK[s.look][3]
	w.Color = if c then Color3.fromRGB(c[1], c[2], c[3]) else Color3.new(1, 1, 1)
	w.TopSurface, w.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
end
for _, s in L.stairs do
	local d, h = (s.zHigh - s.zLow) / s.steps, (s.y1 - s.y0) / s.steps
	for i = 0, s.steps - 1 do -- each step goes down to the floor: nobody looks under the stairs
		local a = s.zLow + d * i
		M:box(s.x0, s.x1, s.base, s.y0 + h * (i + 1), math.min(a, a + d), math.max(a, a + d), LOOK.stair, "Ground", "Step", { CanCollide = false })
	end
	local w = K.new("WedgePart", F.Ground, { Name = "Ramp", Anchored = true, Transparency = 1, Material = Enum.Material.Concrete, CanTouch = false, CastShadow = false })
	w.Size = V(s.x1 - s.x0, s.y1 - s.y0, math.abs(s.zHigh - s.zLow))
	w.CFrame = CF((s.x0 + s.x1) / 2, (s.y0 + s.y1) / 2, (s.zLow + s.zHigh) / 2) * (if s.zHigh > s.zLow then CF() else CFrame.Angles(0, math.pi, 0))
	if s.base < s.y0 then
		M:box(s.x0, s.x1, s.base, s.y0, math.min(s.zLow, s.zHigh), math.max(s.zLow, s.zHigh), LOOK.wall, "Ground", "StairCore")
	end
end
for _, b in L.bars do
	M:bar(V(b[1], b[2], b[3]), V(b[4], b[5], b[6]), 0.2, GREEN, "Metal")
end
for _, w in L.walls do -- only the player stops here: men come through, so their path finding must look through it
	local p = M:wall(w[1], w[2], w[3], w[4], w[5], w[6])
	K.new("PathfindingModifier", p, { PassThrough = true })
end
for _, c in L.covers do -- what stands on the deck to hide behind, each once
	if c[1] == "RoadBarrier" then
		M:put(c[1], CF(c[2], 0, c[3]), { yaw = c[4], scale = c[5], folder = "Props" })
	else
		prop(c[1], CF(c[2], 0, c[3]), { yaw = c[4], scale = c[5] })
	end
end
prop("GarLift", CF(L.lift[1], 0, L.lift[2]))
prop("GarLiftUnit", CF(L.lift[1] + 6.9, 0, L.lift[2] - 4.4), { yaw = -90 })
for _, s in L.small do
	local at = CF(s[2], s[3], s[4])
	if s[1] == "Drum" or s[1] == "TrashBag" or s[1] == "TrashCan" then
		M:put(s[1], at, { yaw = s[5], folder = "Props" })
	else
		prop(s[1], at, { yaw = s[5], scale = s[6] })
	end
end

-- ===== paint, dirt, ceiling: few big meshes
do
	local marks = K.model("M4_Marks")
	marks.Name = "Marks" -- (the folder of the places is another one)
	for _, p in marks:GetChildren() do
		K.off(p)
		K.skin(p, if string.sub(p.Name, -1) == "P" then "M4_Paint" else "M4_Dirt", { alpha = true })
		p.Material, p.Transparency = Enum.Material.Concrete, 0.02
		p.RenderFidelity = Enum.RenderFidelity.Precise
	end
	marks.Name = "Paint"
	marks.Parent = F.Ground
	local STEEL = { Tray = { 128, 136, 136 }, TrayB = { 128, 136, 136 }, Red = { 132, 40, 32 }, RedB = { 132, 40, 32 }, Duct = { 142, 150, 150 }, Black = { 58, 62, 64 }, Wire = { 40, 42, 44 }, Guard = { 150, 122, 58 } }
	local ceil = K.model("M4_Ceil")
	for _, p in ceil:GetChildren() do
		K.off(p)
		p.Material = if p.Name == "Wire" then Enum.Material.Plastic else Enum.Material.Metal
		p.MaterialVariant = if p.Name == "Wire" then "HitPlastic" else "HitMetal"
		p.Color = Color3.fromRGB(table.unpack(STEEL[p.Name]))
	end
	ceil.Name = "Ceiling"
	ceil.Parent = F.Props
end

-- ===== things that move: barrier, stair door, service door
local b = L.barrier -- the arm goes to +x. Its long end falls when the van comes: flag barrier
local y = L.numbers.street
do
	local m = prop("BarrierArm", CF(b.x, y, b.z), { scale = 0.9, solid = false })
	local arm = thing("ArmB", { Kind = "drop", Flag = "barrier", Fall = 2.5, Sound = "gate_creak" })
	local long = m:FindFirstChild("ArmB", true)
	arm.WorldPivot = CF(long.Position)
	long.Parent = arm
	for i = -3, 3 do -- red and white, painted by hand
		M:part(V(0.62, 0.4, 0.22), V(long.Position.X + i * 1.1, long.Position.Y, long.Position.Z), { 196, 194, 184 }, "Metal", arm, { Name = "Arm", CanCollide = false })
	end
	M:part(V(1.2, 3.3, 1), V(b.x, y + 1.65, b.z), { 150, 154, 146 }, "Metal", "Props", { Name = "BarrierPost", Transparency = 1 }):SetAttribute("Surface", true)
end
local function door(name, model, cf, flag, seconds, sound, shut)
	local m = prop(model, cf, { flag = flag, folder = "Moving", name = name })
	for _, g in m:GetDescendants() do
		if g:GetAttribute("Flag") == flag then
			say(g, { Seconds = seconds, Sound = sound, SoundShut = shut })
		end
	end
	return m
end
door("ExitDoor", "StairDoor", CF(36.75, y, 84.3) * A(0, 0, 0), "stair_door", 0.7, "door_open", "door_shut")
door("ServiceDoor", "StairDoor", CF(48.75, 0, 18.5), "service_door", 0.6, "door_open", "door_shut")
door("SmallGate", "SmallGate", CF(b.x - 0.55, y, b.z), "small_gate", 0.9, "gate_creak") -- beside the arm, opens only with key 2
-- roll grille at the foot of the ramp: up as long as the flag grille is not set. grille_torn = what the van leaves of it
do
	local m = prop("RollGrille", CF(-18, 0, -0.6), { solid = false })
	local d = thing("Grille", { Kind = "shutter", Flag = "!grille", Open = 10.3, Top = 99, Seconds = 2.2, Sound = "shutter_up", SoundShut = "shutter_up" })
	d.WorldPivot = CF(-18, 0, -0.6)
	m:FindFirstChild("Bars", true).Parent = d
	for _, p in d:GetChildren() do
		for k in p:GetAttributes() do
			p:SetAttribute(k, nil)
		end
	end
	say(M:part(V(20, 11, 0.4), V(-18, 5.5, -0.6), { 92, 100, 98 }, "Metal", "Moving", { Name = "GrilleStop", Transparency = 1, CanQuery = false }), { Flag = "grille", On = "solid" }) -- bullets and eyes go through
	say(prop("GrilleTorn", CF(-18, 0, -0.6), { solid = false, folder = "Moving" }), { Kind = "show", Flag = "grille_torn" })
	say(prop("StairGate", CF(36.35, 0, 89.7), { folder = "Moving" }), { Kind = "show", Flag = "stair_gate" }) -- shut behind the hat: nobody runs after him
end

-- ===== the cars
local cars = {}
for _, c in L.cars do
	local own = string.find(c.model, "^[HDS]e?[rlt][CiaV]") or c.model == "HerCar" or string.find(c.model, "Parked$")
	local m = if own then prop(c.model, CF(c.x, 0, c.z), { yaw = c.yaw, name = c.id, flag = if c.her then { DoorFR = "car_open" } else nil }) else M:put(c.model, CF(c.x, 0, c.z), { yaw = c.yaw, name = c.id, folder = "Props" })
	cars[c.id] = m
	local kind = if own then nil else m:GetAttribute("Kind")
	m:SetAttribute("Kind", kind)
	if c.bay then
		say(m, { Key = c.bay, Uses = 2, Wait = 12, Flash = "flash" .. c.bay })
		local blink = m:FindFirstChild("Blink")
		if blink then -- all four orange lamps, there while the lights flash
			local on = blink:Clone()
			on:ClearAllChildren()
			on.Name, on.TextureID, on.Material, on.Color, on.Size = "BlinkOn", "", Enum.Material.Neon, Color3.fromRGB(255, 150, 44), blink.Size * 1.004
			on.Parent = m
			say(on, { Kind = "show", Flag = "flash" .. c.bay })
		end
	elseif c.id ~= "HatCar" then
		say(m, { Kind = "alarm", Id = c.id }) -- a bullet wakes it
	end
end
local PAINT = { CarW2 = { 150, 176, 160 }, CarE1 = { 214, 196, 150 }, CarW3 = { 132, 158, 190 }, Car8 = { 206, 210, 214 } } -- one paint each
for id, c in PAINT do
	for _, p in cars[id]:GetChildren() do
		local a = p:IsA("MeshPart") and p.Name == "Body" and p:FindFirstChildOfClass("SurfaceAppearance")
		if a then
			a.Color = Color3.fromRGB(c[1], c[2], c[3])
		end
	end
end
local her = cars.HerCar
do -- the door to the cap: shut until car_open
	local d = her:FindFirstChild("DoorFR")
	d.Name = "HerDoor"
	say(d, { Seconds = 0.8, Sound = "car_doors" })
	d.Parent = F.Moving
end
for _, n in { "HeadL", "HeadR" } do
	cars.HatCar[n].Color = Color3.fromRGB(70, 76, 80)
end
cars.HatCar.WinRR.CFrame *= CF(0, -0.32, 0) -- open a finger
local inside = her:GetPivot()
local cap = thing("Cap", { Kind = "item", Id = "cap" }, "Props")
do
	local m = prop("MarcoCap", inside * CF(1.08, 2.02, 0.15) * A(0, rad(205), 0))
	for _, p in m:GetDescendants() do
		if p:IsA("BasePart") then
			p.Parent = cap
		end
	end
	m:Destroy()
	prop("ParkingTicket", inside * CF(0.95, 2.9, -2.68) * A(rad(-35), rad(180), 0)).Name = "Ticket"
end
local seat = M:part(V(1, 0.2, 1), cars.HatCar:GetPivot() * CF(1.2, 1, 1.7), { 40, 40, 42 }, "Fabric", cars.HatCar, ghost("SeatRR"))
seat = M:part(V(1, 0.2, 1), cars.HatCar:GetPivot() * CF(-1.2, 1, -0.7), { 40, 40, 42 }, "Fabric", cars.HatCar, ghost("SeatFL")) -- the bodyguard
for _, w in L.beams do -- the light of the keys: ends of both lenses, and the box of floor it reaches
	local m = cars[w.car]
	for _, n in { "HeadL", "HeadR" } do
		local h = m[n]
		local at = h.Position + V(w.dir[1], 0, w.dir[3]) * 0.3
		K.new("Attachment", h, { Name = "Beam", CFrame = h.CFrame:ToObjectSpace(CFrame.lookAt(at, at + V(w.dir[1], -0.03, w.dir[3]))) })
	end
	local from, dir = V(w.at[1], 4.5, w.at[3]), V(w.dir[1], 0, w.dir[3])
	local wide = math.tan(math.rad(w.half)) * w.reach * 1.1
	local box = M:part(V(wide, 9, w.reach), CFrame.lookAt(from + dir * w.reach / 2, from + dir * w.reach), { 240, 240, 200 }, "SmoothPlastic", "Areas", ghost(w.name))
	say(box, { Key = w.key, Car = w.car, From = V(w.at[1], w.at[2], w.at[3]), Dir = dir, Reach = w.reach, Half = w.half, Blind = nil, Seconds = 3, Seen = 5 })
end

-- ===== the key board
prop("KeyBoard12", CF(L.board[1], L.board[2], -76.5), { yaw = 180 })
for _, k in L.keys do
	local m = prop("GarageKey" .. k.n, CF(k.hook[1], k.hook[2], -76.74), { yaw = 180, name = "Key" .. k.n, near = true })
	say(m, { Kind = "item", Id = "key" .. k.n })
end

-- ===== the fan: the pulse of the place. fan_off stops it
do
	local m = prop("GarageFan", CF(-36, 6.6, 110) * A(0, rad(180), 0), { scale = 1.15 })
	local fan = thing("Fan", { Kind = "spin", Spin = 300, Flag = "!fan_off" }) -- Props turns around the x of the pivot
	local blades = m:FindFirstChild("Blades", true)
	fan.WorldPivot = CF(-36, 6.6, blades.Position.Z) * A(0, rad(90), 0)
	for k in blades:GetAttributes() do
		blades:SetAttribute(k, nil)
	end
	blades.Parent = fan
end
for _, q in L.dead do -- tubes that never burn
	local t = M:put("TubeLampCeil", CF(q[1], L.numbers.lampY, q[2]), { folder = "Props" })
	t:SetAttribute("Kind", nil)
	t.Glass.Material, t.Glass.Color = Enum.Material.Glass, Color3.fromRGB(70, 78, 74)
end
prop("FuseCabinet", CF(45, 19.5, 77), { yaw = -90, name = "FuseBox", flag = { Row1 = "dark_row1", Row2 = "dark_row2", Row3 = "dark_row3", Row4 = "dark_row4" }, pose = { Door = 1 } })

-- ===== the booth: somebody lives here half of his nights
do
	local y = L.numbers.street + 0.06
	for _, w in { { "BoothWindow6", -9, 20.6, -87.75, 180 }, { "BoothWindow7", -13.75, 20.6, -82.5, -90 }, { "BoothWindow6", -7.3, 20.6, -76.25, 0 } } do
		prop(w[1], CF(w[2], w[3], w[4]), { yaw = w[5] })
	end
	prop("BoothCounter", CF(-12.38, y, -83), { yaw = -90, solid = true })
	prop("BoothStool", CF(-10.2, y, -83.4), { yaw = 70 })
	prop("BoothHeater", CF(-7.4, y, -77.3), { yaw = 180 })
	prop("BoothClock", CF(-3, 21.4, -76.5), { yaw = 180 })
	prop("BoothNote", CF(-6.7, 20.9, -87.45), { yaw = 0 })
	prop("BoothNote", CF(-13.46, 21.6, -79.6), { yaw = 90, scale = 1 })
	local chair = prop("ArmchairOld", CF(-2.5, y, -78.9), { yaw = 205 }) -- for the night
	for _, p in chair:GetDescendants() do
		if p:IsA("SurfaceAppearance") then
			p.Color = Color3.fromRGB(112, 128, 138)
		end
	end
	prop("Locker", CF(-0.95, y, -82.6), { yaw = -90, scale = 0.95 }).Name = "BoothCabinet"
	prop("DoorMat", CF(-2.6, y, -84), { yaw = 90 })
	M:put("RadioGrey", CF(-12.9, 18.27, -84.9), { yaw = 80, folder = "Props" })
	local desk = y + 3.205
	for _, s in { { "It_Mug", -11.9, -83.6, 30 }, { "It_Clipboard", -12.2, -82.2, 100 }, { "It_Torch", -12.9, -81.2, 200 }, { "It_Keys", -11.8, -84.7, 10 } } do
		prop(s[1], CF(s[2], desk, s[3]), { yaw = s[4] })
	end
		prop("CartonB", CF(-5.2, y, -79.6), { yaw = 20 })
	prop("It_Flask", CF(-5.5, y + 0.97, -79.6), {})
	prop("It_Notebook", CF(-4.7, y + 0.97, -79.4), { yaw = 40 })
	prop("LevelSign", CF(-2.6, 23.24, -88.02), { yaw = 180, scale = 0.95 })
	for _, w in { { -14, -12, 15, 18.2, -88.05, -88 }, { -12, -6, 15, 18.0, -88.05, -88 }, { -6, -5, 15, 18.2, -88.05, -88 }, { -14.05, -14, 15, 18.0, -88, -76 }, { -14, 0, 15, 18.0, -76, -75.95 }, { -14, 0, 23.98, 24.55, -88.12, -88 }, { -14.12, -14, 23.98, 24.55, -88, -76 } } do -- green paint outside, like the whole house
		M:box(w[1], w[2], w[3], w[4], w[5], w[6], LOOK.band, "Props", "BoothPaint", NO)
	end
	prop("LevelSign", CF(-28, 21.4, -83.2), { yaw = 90 })
end

-- ===== entrance and ramp
do
	local y = L.numbers.street
	prop("HeightBar", CF(-21.4, 23.2, -94.6), {})
	M:bar(V(-26.2, 25.2, -94.6), V(-26.2, 26, -94.6), 0.08, { 90, 96, 96 }, "Metal")
	M:bar(V(-16.6, 25.2, -94.6), V(-16.6, 26, -94.6), 0.08, { 90, 96, 96 }, "Metal")
	prop("TicketMachine", CF(-15.2, y, -90.2), { yaw = -90 })
	M:part(V(2.6, 0.3, 4.4), V(-15.2, y + 0.15, -90.6), { 255, 255, 255 }, "Concrete", "Ground", { MaterialVariant = "M4_Wall", Name = "Island" })
	prop("RampMirror", CF(-28, 9.2, -6), { yaw = 90 })
	prop("RampMirror", CF(-28, 23.4, -70.5), { yaw = 130 })
	prop("PipeDrop", CF(-8.02, 0, -1.2), { yaw = -90 })
	prop("PipeDrop", CF(-0.05, 15, -73), { yaw = -90 })
	for _, z in { -68, -58, -48, -38, -28, -18 } do -- a hand rail for those who walk
		local h = 15 * (-10 - z) / 60
		M:bar(V(-8.35, h + 3.1, z), V(-8.35, h + 0.6, z + 10), 0.16, GREEN, "Metal")
	end
	-- sign over the way in. It hung here before the men came, one letter has died
	local at = CF(-14, 28.6, -96.5)
	M:part(V(19, 3.6, 0.6), at, { 36, 44, 44 }, "Metal", "Props", { Name = "SignBox" })
	for _, q in { { 0, 1.72, 18.8, 0.1 }, { 0, -1.72, 18.8, 0.1 } } do
		M:part(V(q[3], q[4], 0.7), at * CF(q[1], q[2], 0), { 116, 120, 112 }, "Metal", "Props", { Name = "SignEdge", CanCollide = false })
	end
	local word = "GARAGE"
	for i = 1, #word do
		local p = M:part(V(2.2, 2.7, 0.05), at * CF((3.5 - i) * -2.75 * -1, 0, -0.32), { 200, 214, 206 }, "SmoothPlastic", "Props", { Name = "Letter", CanCollide = false, CanQuery = false, Transparency = 1 })
		local dead = i == 4
		local g = K.new("SurfaceGui", p, { Face = Enum.NormalId.Front, CanvasSize = Vector2.new(220, 270), LightInfluence = if dead then 1 else 0, Brightness = if dead then 1 else 1.6 })
		K.new("TextLabel", g, { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Text = string.sub(word, i, i), TextScaled = true, Font = Enum.Font.Oswald, TextColor3 = if dead then Color3.fromRGB(92, 98, 94) else Color3.fromRGB(206, 246, 224) })
	end
end

-- ===== the street: finished house fronts
do
	local function front(name, x, z, dx, dz, dy)
		local m = M:put(name, CF(), { folder = "Houses" })
		m:PivotTo(CF(dx, dy or 15, dz))
		return m
	end
	front("House_Far_a", 0, 0, 18, -80)
	front("House_Far_b", 0, 0, 18, -80)
	front("House_L2_street", 0, 0, -105.2, -96)
	front("House_R2_street", 0, 0, 8.8, -96)
	front("House_L1_street", 0, 0, -6.4, -96)
	M:put("StreetLamp", CF(20, 14.4, -106.6), { yaw = 180, folder = "Props" })
	prop("Sq_Bollard", CF(-29.4, 15, -97.4), {})
	prop("Sq_Bollard", CF(-12.6, 15, -97.4), {})
	M:put("TrashBag", CF(3.4, 15, -97.6), { yaw = 20, folder = "Props" })
	M:put("TrashBag", CF(4.9, 15, -97.2), { yaw = 100, folder = "Props" })
	M:put("Manhole", CF(-8, 14.4, -114), { folder = "Props" })
end

-- ===== the passage of the service people: the machine that feeds the fan, shelves
do
	M:put("Shelf", CF(55.1, 0, 28.5), { folder = "Props" })
	prop("Cartons", CF(48.4, 0, 27.6), { yaw = 90 })
	prop("NoticeBoard", CF(46, 5.2, 24), { yaw = 90 })
	for i = 0, 6 do
		M:part(V(0.12, 5.6, 1.2), V(51.14, 4, 49.2 + i * 1.9), if i % 3 == 2 then GREEN else { 70, 78, 78 }, "DiamondPlate", "Props", { Name = "Louvre", CanCollide = false, CanQuery = false })
	end
	M:bar(V(53.6, 8.4, 50), V(53.6, 11.2, 50), 1.6, { 128, 134, 134 }, "Metal")
	M:bar(V(53.6, 8.4, 59), V(53.6, 11.2, 59), 1.6, { 128, 134, 134 }, "Metal")
	for _, x in { 47, 47.6 } do
		M:bar(V(x, 10.6, 3), V(x, 10.6, 77), 0.36, if x == 47 then { 132, 40, 32 } else { 90, 96, 98 }, "Metal")
	end
end
for _, n in L.noises do
	say(say(M:part(V(0.4, 0.4, 0.4), V(n[2], n[3], n[4]), { 0, 0, 0 }, "SmoothPlastic", "Fx", ghost("Sound")), n[5]), { Noise = n[1] })
end
for _, r in L.rooms do
	say(M:part(V(r[3] - r[2], r[7] - r[6], r[5] - r[4]), V((r[2] + r[3]) / 2, (r[6] + r[7]) / 2, (r[4] + r[5]) / 2), { 0, 0, 0 }, "SmoothPlastic", "Fx", ghost("Room_" .. r[1])), { Room = r[1] })
end

do -- the running man over the first steps
	local m = prop("ExitSign", CF(35.8, 9.2, 88), {})
	for _, n in { "FaceA", "FaceB" } do
		local p = m:FindFirstChild(n, true)
		if not p:FindFirstChildOfClass("SurfaceAppearance") or not K.has("MN_Garage_C") then
			p:ClearAllChildren()
			p.TextureID, p.Material, p.Color = "", Enum.Material.Neon, Color3.fromRGB(52, 150, 92)
		end
	end
end

-- ===== lamps. Zone row1 .. row4 and main go dark with the flag dark_<zone> (word power), headlights burn with their flag flash<n>
for _, l in L.lamps do
	local at = V(l.pos[1], l.pos[2], l.pos[3])
	local h = M:lamp(l.id, at, l.color, l.brightness, l.range, l.angle, if l.aim then V(l.aim[1], l.aim[2], l.aim[3]) else nil, l.zone, l.flicker, l.shadow)
	local light = h:FindFirstChildWhichIsA("Light", true)
	light.Shadows = false
	if l.model then
		local body = K.finished(l.model)
		body:PivotTo(CF(at) * CFrame.Angles(0, math.rad(l.yaw), 0) * CF(0, l.up, -(l.back or 0)))
		body:SetAttribute("Place", l.id)
		if body:GetAttribute("Kind") == "lamp" then
			body:SetAttribute("Id", l.id)
		end
		body.Parent = h
		h:SetAttribute("Finished", true)
	elseif l.box then
		M:part(V(l.box[1], l.box[2], l.box[3]), at, l.color, "Neon", h, { Name = "Glass", CanCollide = false })
	end
	if l.flag then -- there only while the flag is set
		light:SetAttribute("Flag", l.flag)
		say(h, { Kind = "show", Flag = l.flag })
		for _, n in if l.car then { "HeadL", "HeadR" } else {} do
			local a = cars[l.car][n].Beam
			local lens = cars[l.car][n].Size
			M:part(V(math.min(lens.X, lens.Z) < 0.4 and math.max(lens.X, lens.Z) * 0.92 or 1.3, math.min(lens.Y * 0.9, 0.6), 0.06), a.WorldCFrame, { 244, 248, 255 }, "Neon", h, { Name = "Glass", CanCollide = false })
		end
	elseif l.delay then -- a tube that can lose its net
		say(h.Source, { Kind = "hide", Flag = "dark_" .. l.zone, Delay = l.delay })
		local tube = h:FindFirstChild("Glass", true)
		if tube then
			say(tube, { Kind = "dark", Flag = "dark_" .. l.zone, Delay = l.delay })
		end
	end
end

-- ===== the van, twice: one drives backwards in (its pivot is turned round, Drive knows only forwards), the other one drives out
local function van(name, at, back)
	local m = prop("RosaVan", at, { folder = "Moving", name = name })
	for k in m:GetAttributes() do
		m:SetAttribute(k, nil)
	end
	m:SetAttribute("Kind", "car")
	local floor
	for _, p in m:GetChildren() do
		if p.Name == "Solid" then
			p.Name = "Body"
			floor = floor or p
		end
	end
	M:part(V(1.4, 0.2, 1.4), at * CF(-1.6, 3.1, -4.6), { 40, 42, 44 }, "Fabric", m, ghost("SeatRosa"))
	M:part(V(1, 0.1, 1), at * CF(0, 2.3, 5.4) * CFrame.Angles(0, math.pi, 0), { 40, 42, 44 }, "Fabric", m, ghost("StandBack")) -- looks out of the open end
	-- the pivot hangs on one hard part of the van: Drive moves only the parts, and a seat is asked for from the pivot
	floor.PivotOffset = floor.CFrame:ToObjectSpace(if back then at * CFrame.Angles(0, math.pi, 0) else at)
	m.PrimaryPart = floor
end
van("RosaVan", CF(-21, 14.4, -175), true)
van("RosaVanOut", CF(-5, 14.4, -175), false) -- also the one that brings him: van_stand, van_away
for name, p in L.paths do
	local f = say(K.new("Folder", F.Paths, { Name = name }), p.attr)
	for i, q in p.pts do
		M:part(V(1, 0.4, 1), V(q[1], q[2] + 0.2, q[3]), { 60, 120, 230 }, "Neon", f, ghost(tostring(i)))
	end
end

-- ===== places
for n, m in L.marks do -- the lower side of a mark is the ground, it looks along -Z
	local a = m.at
	local p = say(M:part(V(1, 0.4, 1), CFrame.lookAt(V(a[1], a[2] + 0.2, a[3]), V(m.look[1], a[2] + 0.2, m.look[2])), { 255, 200, 60 }, "Neon", "Marks", ghost(n)), m.attr)
	if p:GetAttribute("Camera") then
		p.Position = V(a[1], a[2] + 0.2, a[3])
	end
end
for _, a in L.areas do
	local q = a.at
	say(M:part(V(q[2] - q[1], q[6] - q[5], q[4] - q[3]), V((q[1] + q[2]) / 2, (q[5] + q[6]) / 2, (q[3] + q[4]) / 2), { 80, 200, 120 }, "SmoothPlastic", "Areas", ghost(a.name)), a.attr)
end
for _, u in L.uses do
	say(M:part(V(0.4, 0.4, 0.4), V(u.at[1], u.at[2], u.at[3]), { 230, 90, 60 }, "Neon", "Uses", ghost(u.id)), u.attr)
end
M:start(V(table.unpack(L.start.at)), V(table.unpack(L.start.look)))
M:sky("M1_SkySide", "M1_SkyUp", "M1_SkyDown")
local C = Color3.fromRGB
M:look({ -- midnight under the ground: the tubes make the light, the rest is cold and low. ClockTime 10: the "sun" is the moon
	ClockTime = 10, Latitude = 75, Brightness = 0.25, Ambient = C(68, 80, 84), OutdoorAmbient = C(70, 82, 104), EnvDiffuse = 0.15, EnvSpecular = 0.6, Exposure = 0.2, ShiftTop = C(200, 215, 255),
	AtmoDensity = 0.26, AtmoOffset = 0, AtmoHaze = 1.4, AtmoColor = C(60, 72, 78), AtmoDecay = C(42, 50, 56),
	CCContrast = 0.1, CCSaturation = -0.08, CCBrightness = 0.01, CCTint = C(248, 253, 250),
	BloomIntensity = 0.5, BloomSize = 18, BloomThreshold = 1.15,
})
M:done()
