-- Map_M4: the parking garage of Mission 4. All numbers: maps/Map_M4/make.py -> maps/Map_M4/layout.json. Nothing is measured here.
-- Grey step: right measures, places, things that move. The van is boxes with the measures of the finished RosaVan (models/docks/models.json).
local V, CF = Vector3.new, CFrame.new
local L = K.data("layout.json")
local M = K.map("Map_M4")
local F = M.F
for _, n in { "Moving", "Marks", "Areas", "Uses", "Paths" } do
	F[n] = K.new("Folder", M.map, { Name = n })
end
local LOOK = { -- material, picture, colour
	floor = { "Concrete", "M1_ConcreteDry", { 176, 182, 180 } }, floorwet = { "Concrete", "M1_ConcreteWet", { 190, 196, 200 } }, slab = { "Concrete", "M1_SlabWet" }, asphalt = { "Asphalt", "M1_AsphaltWet" },
	wall = { "Concrete", "M1_ConcreteDry", { 206, 210, 204 } }, ceil = { "Concrete", "M1_ConcreteDry", { 150, 156, 154 } }, pillar = { "Concrete", "M1_ConcreteDry", { 226, 228, 220 } }, booth = { "Concrete", "M1_Plaster", { 206, 200, 184 } },
	plaster = { "Concrete", "M1_Plaster" }, brick = { "Brick", "M1_BrickGrey" }, dark = { "Concrete", "M1_ConcreteDry", { 70, 74, 78 } }, band = { "Concrete", "M1_ConcreteDry", { 112, 148, 130 } }, steel = { "Metal", "", { 86, 94, 94 } }, paint = { "Concrete", "", { 206, 210, 200 } },
}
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
	if b.kit then
		p:SetAttribute("Kit", b.kit) -- the finished model that stands here later
	end
	if b.number then -- on the two faces one walks towards
		for _, face in { "Front", "Back" } do
			local g = K.new("SurfaceGui", p, { Name = "Number" .. face, Face = Enum.NormalId[face], CanvasSize = Vector2.new(110, 500), LightInfluence = 1 })
			K.new("TextLabel", g, { Size = UDim2.fromScale(1, 0.24), Position = UDim2.fromScale(0, 0.33), BackgroundTransparency = 1, Text = tostring(b.number), TextScaled = true, Font = Enum.Font.Oswald, TextColor3 = Color3.fromRGB(70, 110, 92) })
		end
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
		M:box(s.x0, s.x1, s.base, s.y0 + h * (i + 1), math.min(a, a + d), math.max(a, a + d), LOOK.slab, "Ground", "Step", { CanCollide = false })
	end
	local w = K.new("WedgePart", F.Ground, { Name = "Ramp", Anchored = true, Transparency = 1, Material = Enum.Material.Concrete, CanTouch = false, CastShadow = false })
	w.Size = V(s.x1 - s.x0, s.y1 - s.y0, math.abs(s.zHigh - s.zLow))
	w.CFrame = CF((s.x0 + s.x1) / 2, (s.y0 + s.y1) / 2, (s.zLow + s.zHigh) / 2) * (if s.zHigh > s.zLow then CF() else CFrame.Angles(0, math.pi, 0))
	if s.base < s.y0 then
		M:box(s.x0, s.x1, s.base, s.y0, math.min(s.zLow, s.zHigh), math.max(s.zLow, s.zHigh), LOOK.wall, "Ground", "StairCore")
	end
end
for _, b in L.bars do
	M:bar(V(b[1], b[2], b[3]), V(b[4], b[5], b[6]), 0.18, { 96, 104, 102 }, "Metal")
end
for _, w in L.walls do -- only the player stops here: men come through, so their path finding must look through it
	local p = M:wall(w[1], w[2], w[3], w[4], w[5], w[6])
	K.new("PathfindingModifier", p, { PassThrough = true })
end
for _, b in L.barriers do
	M:put("RoadBarrier", CF(b[1], 0, b[2]), { yaw = b[3], scale = 0.86, folder = "Props" })
end

-- ===== things that move: barrier, stair door, service door
local b = L.barrier -- the arm goes to +x. Its long end falls when the van comes: flag barrier
M:part(V(1.15, 3.5, 0.95), V(b.x, L.numbers.street + 1.75, b.z), { 150, 154, 146 }, "Metal", "Props", { Name = "BarrierPost" })
local y = L.numbers.street + 2.95
M:part(V(3, 0.36, 0.16), V(b.x + 1.7, y, b.z + 0.7), { 190, 190, 182 }, "Metal", "Moving", { Name = "ArmA" })
local arm = thing("ArmB", { Kind = "drop", Flag = "barrier", Fall = 2.8, Sound = "gate_creak" })
for i = 0, 5 do -- the finished arm is 2 studs too long for this lane: it gets scaled
	M:part(V(1, 0.36, 0.16), V(b.x + 3.7 + i, y, b.z + 0.7), if i % 2 == 0 then { 178, 44, 32 } else { 190, 190, 182 }, "Metal", arm, { Name = "Arm" })
end
arm.WorldPivot = CF(b.x + 6.2, y, b.z + 0.7)
local d = thing("ExitDoor", { Kind = "door", Flag = "stair_door", Open = CFrame.Angles(0, math.rad(-104), 0), Seconds = 0.7, Sound = "door_open", SoundShut = "door_shut" })
M:part(V(5, 7.5, 0.3), V(39, L.numbers.street + 3.75, 84.3), { 92, 108, 100 }, "Metal", d, { Name = "Leaf" })
d.WorldPivot = CF(36.5, L.numbers.street, 84.3)
d = thing("ServiceDoor", { Kind = "door", Flag = "service_door", Open = CFrame.Angles(0, math.rad(-104), 0), Seconds = 0.6, Sound = "door_open", SoundShut = "door_shut" })
M:part(V(5, 7.6, 0.3), V(51, 3.8, 18.5), { 92, 108, 100 }, "Metal", d, { Name = "Leaf" })
d.WorldPivot = CF(48.5, 0, 18.5)
d = thing("SmallGate", { Kind = "door", Flag = "small_gate", Open = CFrame.Angles(0, math.rad(96), 0), Seconds = 0.9, Sound = "gate_creak" }) -- beside the arm, opens only with key 2
for i = 0, 8 do
	M:part(V(0.12, 5, 0.12), V(b.x - 0.75 - i * 0.39, L.numbers.street + 2.8, b.z), { 104, 112, 110 }, "Metal", d, { Name = "Rod", CanCollide = false })
end
for _, h in { 0.4, 5.2 } do
	M:part(V(3.25, 0.16, 0.16), V(b.x - 2.3, L.numbers.street + h, b.z), { 104, 112, 110 }, "Metal", d, { Name = "Frame", CanCollide = false })
end
M:part(V(3.25, 5.2, 0.2), V(b.x - 2.3, L.numbers.street + 2.8, b.z), { 104, 112, 110 }, "Metal", d, { Name = "Body", Transparency = 1, CanQuery = false })
d.WorldPivot = CF(b.x - 0.6, L.numbers.street, b.z)
-- roll grille at the foot of the ramp: up as long as the flag grille is not set. grille_torn = what the van leaves of it
d = thing("Grille", { Kind = "shutter", Flag = "!grille", Open = L.numbers.beam + 1, Top = L.numbers.ceiling - 0.2, Seconds = 2.2, Sound = "shutter_up", SoundShut = "shutter_up" })
for i = 0, 21 do
	M:part(V(20, if i == 0 then 0.36 else 0.14, 0.14), V(-18, 0.2 + i * 0.5, -0.6), { 92, 100, 98 }, "Metal", d, { Name = "Bar", CanCollide = false })
end
for i = 0, 10 do
	M:part(V(0.1, L.numbers.ceiling - 0.4, 0.1), V(-27 + i * 1.8, L.numbers.ceiling / 2, -0.6), { 92, 100, 98 }, "Metal", d, { Name = "Rod", CanCollide = false })
end
d.WorldPivot = CF(-18, 0, -0.6)
say(M:part(V(20, 11, 0.4), V(-18, 5.5, -0.6), { 92, 100, 98 }, "Metal", "Moving", { Name = "GrilleStop", Transparency = 1, CanQuery = false }), { Flag = "grille", On = "solid" }) -- bullets and eyes go through
d = thing("GrilleTorn", { Kind = "show", Flag = "grille_torn" })
for i, q in { { -26.6, 0.2, 3.2, 40, 5 }, { -9.4, 0.2, 2.6, -34, -7 }, { -25.8, 5.4, 0.6, 24, 62 }, { -10.2, 5.8, 0.4, -20, -58 }, { -26.3, 8.4, 0.2, 12, 74 }, { -9.6, 8.2, 0.3, -10, -72 } } do
	for k = 0, 3 do
		M:part(V(3.6 + k * 0.5, 0.14, 0.14), CF(q[1], q[2], q[3]) * CFrame.Angles(0, math.rad(q[4] + k * 6), math.rad(q[5])) * CF(0, k * 0.42, 0), { 92, 100, 98 }, "Metal", d, { Name = "Bent", CanCollide = false, CanQuery = false })
	end
end
local gate = M:part(V(5.7, 9.4, 0.3), V(36.35, 4.7, 89.7), { 104, 112, 110 }, "DiamondPlate", "Moving", { Name = "StairGate" }) -- shut behind the hat: nobody runs after him
say(gate, { Kind = "show", Flag = "stair_gate" })

-- ===== the cars
local cars = {}
for _, c in L.cars do
	local m = M:put(c.model, CF(c.x, 0, c.z), { yaw = c.yaw, name = c.id, folder = "Props" })
	cars[c.id] = m
	if c.bay then
		say(m, { Key = c.bay, Uses = 2, Wait = 12, Flash = "flash" .. c.bay })
	elseif c.id ~= "HatCar" then
		say(m, { Kind = "alarm", Id = c.id }) -- a bullet wakes it
	end
end
local her = cars.HerCar
for _, p in her:GetChildren() do -- grey step: its own colour, its picture comes with the look
	if p:IsA("MeshPart") and (p.Name == "Body" or string.find(p.Name, "^Door")) then
		p:ClearAllChildren()
		p.TextureID, p.Material, p.Color = "", Enum.Material.Metal, Color3.fromRGB(104, 110, 112)
	end
end
local herDoor = thing("HerDoor", { Kind = "door", Flag = "car_open", Open = CFrame.Angles(0, math.rad(68), 0), Seconds = 0.8, Sound = "car_doors" }) -- the door to the cap: shut until car_open
herDoor.WorldPivot = her:GetPivot() * CF(2.75, 0, -2.57)
for _, n in { "DoorFR", "WinFR" } do
	her[n].Parent = herDoor
end
cars.HatCar.WinRR.CFrame *= CF(0, -0.32, 0) -- open a finger
local inside = her:GetPivot()
local cap = thing("Cap", { Kind = "item", Id = "cap" }, "Props")
M:part(V(0.95, 0.42, 0.95), inside * CF(1.15, 2.05, 0.1), { 158, 34, 30 }, "Fabric", cap, { Name = "Crown", CanCollide = false })
M:part(V(0.85, 0.07, 0.6), inside * CF(1.15, 1.9, -0.6), { 140, 30, 28 }, "Fabric", cap, { Name = "Peak", CanCollide = false })
M:part(V(0.7, 0.02, 1), inside * CF(0.9, 2.98, -3.1) * CFrame.Angles(math.rad(-20), 0, 0), { 222, 220, 206 }, "SmoothPlastic", "Props", { Name = "Ticket", CanCollide = false })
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
for _, k in L.keys do
	local m = thing("Key" .. k.n, { Kind = "item", Id = "key" .. k.n }, "Props")
	local x, h, z = k.hook[1], k.hook[2], -76.72
	M:part(V(0.12, 0.42, 0.05), V(x, h - 0.2, z), { 176, 178, 172 }, "Metal", m, { Name = "Key", CanCollide = false })
	local tag = M:part(V(0.4, 0.5, 0.04), V(x, h - 0.62, z), if k.n == 2 then { 176, 214, 190 } else { 214, 210, 196 }, "SmoothPlastic", m, { Name = "Tag", CanCollide = false })
	local g = K.new("SurfaceGui", tag, { Face = Enum.NormalId.Front, CanvasSize = Vector2.new(80, 100), LightInfluence = 1 })
	K.new("TextLabel", g, { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Text = tostring(k.n), TextScaled = true, Font = Enum.Font.Oswald, TextColor3 = Color3.fromRGB(26, 28, 28) })
end
for _, c in L.cars do -- the same number lies on the floor in front of the nose
	if c.bay then
		local p = M:part(V(2.4, 0.04, 2.8), CF(c.x, 0.02, c.z) * CFrame.Angles(0, math.rad(c.yaw), 0) * CF(0, 0, -9.8) * CFrame.Angles(0, math.pi, 0), { 176, 182, 180 }, "Concrete", "Props", { Name = "BayNumber", CanCollide = false, CanQuery = false, Transparency = 1 })
		local g = K.new("SurfaceGui", p, { Face = Enum.NormalId.Top, CanvasSize = Vector2.new(120, 140), LightInfluence = 1 })
		K.new("TextLabel", g, { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Text = tostring(c.bay), TextScaled = true, Font = Enum.Font.Oswald, TextColor3 = Color3.fromRGB(206, 210, 200) })
	end
end

-- ===== the fan: the pulse of the place. fan_off stops it
local fan = thing("Fan", { Spin = 300, Flag = "!fan_off" }) -- turns around z
local hub = CF(-36, 7, 109.2)
for i = 0, 2 do
	M:part(V(6.2, 1.1, 0.12), hub * CFrame.Angles(0, 0, math.rad(60 * i)) * CFrame.Angles(math.rad(24), 0, 0), { 128, 136, 132 }, "Metal", fan, { Name = "Blade", CanCollide = false })
end
fan.WorldPivot = hub
for i = -3, 3 do -- the cage in front of it
	M:part(V(0.14, 6.8, 0.14), hub * CF(i, 0, -0.75), { 96, 104, 102 }, "Metal", "Props", { Name = "Cage", CanCollide = false })
end
local plate = M:part(V(2.1, 1.1, 0.06), V(-12.95, 21.9, -76.55), { 214, 210, 196 }, "SmoothPlastic", "Props", { Name = "BoardSign", CanCollide = false })
K.new("TextLabel", K.new("SurfaceGui", plate, { Face = Enum.NormalId.Front, CanvasSize = Vector2.new(420, 220), LightInfluence = 1 }), { Size = UDim2.fromScale(0.92, 0.9), Position = UDim2.fromScale(0.04, 0.05), BackgroundTransparency = 1, Text = "LEAVE THE KEY.\nWE MOVE THE CARS.", TextScaled = true, Font = Enum.Font.Oswald, TextColor3 = Color3.fromRGB(26, 28, 28) })
for _, q in L.dead do -- tubes that never burn
	local t = M:put("TubeLampCeil", CF(q[1], L.numbers.lampY, q[2]), { folder = "Props" })
	t:SetAttribute("Kind", nil)
	t.Glass.Material, t.Glass.Color = Enum.Material.Glass, Color3.fromRGB(70, 78, 74)
end
M:box(44.4, 45, 18, 21, 75.6, 78.2, LOOK.steel, "Props", "FuseBox")
for _, n in L.noises do
	say(say(M:part(V(0.4, 0.4, 0.4), V(n[2], n[3], n[4]), { 0, 0, 0 }, "SmoothPlastic", "Fx", ghost("Sound")), n[5]), { Noise = n[1] })
end
for _, r in L.rooms do
	say(M:part(V(r[3] - r[2], r[7] - r[6], r[5] - r[4]), V((r[2] + r[3]) / 2, (r[6] + r[7]) / 2, (r[4] + r[5]) / 2), { 0, 0, 0 }, "SmoothPlastic", "Fx", ghost("Room_" .. r[1])), { Room = r[1] })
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
			M:part(V(1.3, 0.36, 0.06), a.WorldCFrame, { 244, 248, 255 }, "Neon", h, { Name = "Glass", CanCollide = false })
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
local D
for _, u in K.data("models.json").models do
	if u.name == "RosaVan" then
		D = u
	end
end
local function van(name, at, back)
	local m = thing(name, { Kind = "car" })
	for _, c in D.colliders do
		if not c.part or c.part == "SideDoor" then
			M:part(V(c.size[1], c.size[2], c.size[3]), at * CF(c.at[1], c.at[2], c.at[3]), { 206, 208, 204 }, "Metal", m, { Name = "Body" })
		end
	end
	for n, e in D.meshes do
		if string.find(n, "^Door") or string.find(n, "^Wheel") or string.find(n, "^Head") or string.find(n, "^Tail") or string.find(n, "^Glass[FR]") then
			local p = M:part(V(e.size[1], e.size[2], e.size[3]), at * CF(e.offset[1], e.offset[2], e.offset[3]), if string.find(n, "^Door") then { 196, 198, 194 } elseif string.find(n, "^Tail") then { 120, 24, 20 } elseif string.find(n, "^Head") then { 236, 236, 224 } else { 26, 28, 30 },
				if string.find(n, "^Glass") then "Glass" else "Metal", m, { Name = n, CanCollide = false })
			if string.find(n, "^GlassR") then
				p:SetAttribute("Door", "RL")
			elseif string.find(n, "^GlassF[LR]") then
				p:SetAttribute("Door", string.sub(n, 6, 7))
			end
		end
	end
	for _, h in D.hinges do
		local p = not h.slide and not h.spin and string.find(h.mesh, "^Door") and m:FindFirstChild(h.mesh)
		if p then
			p.PivotOffset = p.CFrame:ToObjectSpace(at * CF(h.at[1], h.at[2], h.at[3]))
		end
	end
	M:part(V(1.4, 0.2, 1.4), at * CF(-1.6, 3.1, -4.6), { 40, 42, 44 }, "Fabric", m, ghost("SeatRosa"))
	M:part(V(1, 0.1, 1), at * CF(0, 2.3, 5.4) * CFrame.Angles(0, math.pi, 0), { 40, 42, 44 }, "Fabric", m, ghost("StandBack")) -- looks out of the open end
	local floor = m:FindFirstChild("Body") -- the pivot hangs on the floor of the van: Drive moves only the parts, and a seat is asked for from the pivot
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
	ClockTime = 10, Latitude = 75, Brightness = 0.25, Ambient = C(88, 101, 98), OutdoorAmbient = C(70, 82, 104), EnvDiffuse = 0.15, EnvSpecular = 0.6, Exposure = 0.2, ShiftTop = C(200, 215, 255),
	AtmoDensity = 0.26, AtmoOffset = 0, AtmoHaze = 1.4, AtmoColor = C(60, 72, 78), AtmoDecay = C(42, 50, 56),
	CCContrast = 0.04, CCSaturation = -0.05, CCBrightness = 0.01, CCTint = C(248, 253, 250),
	BloomIntensity = 0.5, BloomSize = 18, BloomThreshold = 1.15,
})
M:done()
