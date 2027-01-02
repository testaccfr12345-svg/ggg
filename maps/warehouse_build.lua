local map, F = newMap("Map_Warehouse")
local fGround, fBuild, fProps, fLights, fBounds = F.Ground, F.Buildings, F.Props, F.Lights, F.Bounds

local rng = Random.new(7)
local E, W, N, S = Vector3.new(1, 0, 0), Vector3.new(-1, 0, 0), Vector3.new(0, 0, 1), Vector3.new(0, 0, -1)
local function rotY(d) return CFrame.Angles(0, math.rad(d), 0) end
local NC = { CanCollide = false, CanQuery = false }

local ASPH, FLOOR = C(60, 60, 62), C(92, 92, 90)
local WALL, BAND, STEEL = C(62, 70, 78), C(84, 82, 78), C(34, 36, 40)
local H = 26

P(Vector3.new(200, 1, 190), Vector3.new(0, -0.5, 20), ASPH, M.Asphalt, fGround)
P(Vector3.new(118, 0.2, 88), Vector3.new(0, 0.1, 45), FLOOR, M.Concrete, fGround)
P(Vector3.new(130, 0.3, 10), Vector3.new(0, 0.05, -5), C(78, 78, 76), M.Concrete, fGround)
for _, z in ipairs({ 22, 36, 52, 68 }) do
	P(Vector3.new(60, 0.05, 0.4), Vector3.new(-26, 0.22, z), C(190, 150, 40), M.SmoothPlastic, fGround, NC)
end
P(Vector3.new(0.4, 0.05, 60), Vector3.new(8, 0.22, 40), C(190, 150, 40), M.SmoothPlastic, fGround, NC)
for i = 0, 5 do
	P(Vector3.new(0.4, 0.05, 14), Vector3.new(-90 + i * 10, 0.01, -40), C(160, 160, 155), M.SmoothPlastic, fGround, NC)
end
for i = 1, 7 do
	local x, z = rng:NextNumber(-85, 85), rng:NextNumber(-62, -12)
	P(Vector3.new(0.04, rng:NextNumber(3, 7), rng:NextNumber(2, 5)), CFrame.new(x, 0.03, z) * CFrame.Angles(0, rng:NextNumber(0, 6.28), math.rad(90)), C(78, 84, 96), M.SmoothPlastic, fGround, { Shape = Enum.PartType.Cylinder, CanCollide = false, CanQuery = false, Reflectance = 0.15, Transparency = 0.78 })
end

local hall = Instance.new("Model")
hall.Name = "Warehouse"
hall.Parent = fBuild

local function seg(a0, a1, y0, y1, fixed, alongX, thick, col, mat, opts)
	if a1 - a0 < 0.05 or y1 - y0 < 0.05 then return end
	local c, s = (a0 + a1) / 2, a1 - a0
	if alongX then
		P(Vector3.new(s, y1 - y0, thick), Vector3.new(c, (y0 + y1) / 2, fixed), col, mat, hall, opts)
	else
		P(Vector3.new(thick, y1 - y0, s), Vector3.new(fixed, (y0 + y1) / 2, c), col, mat, hall, opts)
	end
end

local function wall(fixed, a0, a1, alongX, holes, n)
	table.sort(holes, function(p, q) return p[1] < q[1] end)
	local cur = a0
	local spans = {}
	for _, h in ipairs(holes) do
		local h0, h1 = h[1] - h[2] / 2, h[1] + h[2] / 2
		seg(cur, h0, 0, H, fixed, alongX, 1, WALL, M.Metal)
		table.insert(spans, { cur, h0 })
		seg(h0, h1, h[3], H, fixed, alongX, 1, WALL, M.Metal)
		seg(h0, h1, h[3], h[3] + 0.6, fixed + (alongX and n.Z or n.X) * 0.4, alongX, 0.4, STEEL, M.Metal, NC)
		cur = h1
	end
	seg(cur, a1, 0, H, fixed, alongX, 1, WALL, M.Metal)
	table.insert(spans, { cur, a1 })
	for _, sp in ipairs(spans) do
		seg(sp[1], sp[2], 0, 4, fixed, alongX, 1.4, BAND, M.Concrete)
	end
	seg(a0 - 0.7, a1 + 0.7, H - 1.2, H + 0.4, fixed, alongX, 1.6, STEEL, M.Metal)
	seg(a0, a1, 18, 20.5, fixed + (alongX and n.Z or n.X) * 0.52, alongX, 0.05, C(26, 34, 46), M.Glass, NC)
	seg(a0, a1, 18, 20.5, fixed - (alongX and n.Z or n.X) * 0.52, alongX, 0.05, C(40, 52, 70), M.Glass, NC)
	for a = a0 + 6, a1 - 6, 12 do
		local blocked = false
		for _, h in ipairs(holes) do if math.abs(a - h[1]) < h[2] / 2 + 0.8 then blocked = true end end
		if not blocked then
			local off = (alongX and n.Z or n.X) * 0.8
			if alongX then
				P(Vector3.new(0.8, H, 0.6), Vector3.new(a, H / 2, fixed + off), STEEL, M.Metal, hall, NC)
			else
				P(Vector3.new(0.6, H, 0.8), Vector3.new(fixed + off, H / 2, a), STEEL, M.Metal, hall, NC)
			end
		end
	end
end

wall(0, -60.5, 60.5, true, { { -36, 13, 11.5 }, { 0, 13, 11.5 }, { 36, 13, 11.5 } }, S)
wall(90, -60.5, 60.5, true, {}, N)
wall(-60, 0, 90, false, { { 20.5, 5, 8 } }, W)
wall(60, 0, 90, false, {}, E)

local ROOF = C(48, 50, 54)
local sky = { { 17, 23 }, { 42, 48 } }
local zc = -0.5
for _, s in ipairs(sky) do
	P(Vector3.new(122, 1, s[1] - zc), Vector3.new(0, H + 0.5, (zc + s[1]) / 2), ROOF, M.Metal, hall)
	P(Vector3.new(11, 1, s[2] - s[1]), Vector3.new(-55.5, H + 0.5, (s[1] + s[2]) / 2), ROOF, M.Metal, hall)
	P(Vector3.new(11, 1, s[2] - s[1]), Vector3.new(55.5, H + 0.5, (s[1] + s[2]) / 2), ROOF, M.Metal, hall)
	P(Vector3.new(100, 0.3, s[2] - s[1]), Vector3.new(0, H + 0.6, (s[1] + s[2]) / 2), C(60, 72, 92), M.Glass, hall, { Transparency = 0.45 })
	for x = -45, 45, 10 do
		P(Vector3.new(0.4, 0.5, s[2] - s[1]), Vector3.new(x, H + 0.3, (s[1] + s[2]) / 2), STEEL, M.Metal, hall, NC)
	end
	zc = s[2]
end
P(Vector3.new(122, 1, 90.5 - zc), Vector3.new(0, H + 0.5, (zc + 90.5) / 2), ROOF, M.Metal, hall)
for _, z in ipairs({ 8.5, 30, 55, 80 }) do
	P(Vector3.new(119, 2, 1), Vector3.new(0, H - 1, z), STEEL, M.Metal, hall, NC)
end
for _, x in ipairs({ -40, -20, 0, 20, 40 }) do
	P(Vector3.new(0.8, 0.8, 89), Vector3.new(x, H - 0.4, 45), STEEL, M.Metal, hall, NC)
end
for _, c in ipairs({ { 8, 18 }, { 8, 44 }, { 30, 18 }, { 30, 50 } }) do
	P(Vector3.new(1.6, H, 1.6), Vector3.new(c[1], H / 2, c[2]), STEEL, M.Metal, hall)
	P(Vector3.new(2.4, 0.6, 2.4), Vector3.new(c[1], 0.5, c[2]), C(80, 80, 78), M.Concrete, hall, NC)
end
for i, x in ipairs({ -36, 0, 36 }) do
	if x ~= 36 then put("Shutter", onWall(Vector3.new(x, 0, -0.5), S), fProps) end
	local sg = P(Vector3.new(4, 3, 0.2), Vector3.new(x, 14, -0.75), C(200, 170, 40), M.SmoothPlastic, fProps, NC)
	local g = Instance.new("SurfaceGui")
	g.Face = Enum.NormalId.Front
	g.PixelsPerStud = 30
	g.LightInfluence = 1
	g.Parent = sg
	local t = Instance.new("TextLabel")
	t.Size = UDim2.fromScale(1, 1)
	t.BackgroundTransparency = 1
	t.Text = tostring(i)
	t.TextScaled = true
	t.Font = Enum.Font.Oswald
	t.TextColor3 = C(20, 20, 20)
	t.Parent = g
end
for k = 0, 7 do
	P(Vector3.new(1.55, 11.2, 0.05), Vector3.new(36 - 5.6 + k * 1.6, 5.9, 0), C(150, 160, 165), M.SmoothPlastic, fProps, { Transparency = 0.72, CanCollide = false, CanQuery = false })
end
local bigSign = P(Vector3.new(34, 4, 0.4), Vector3.new(-18, 20.5, -0.95), C(24, 26, 30), M.Metal, fProps, NC)
local bg = Instance.new("SurfaceGui")
bg.Face = Enum.NormalId.Front
bg.PixelsPerStud = 24
bg.LightInfluence = 1
bg.Parent = bigSign
local bt = Instance.new("TextLabel")
bt.Size = UDim2.fromScale(1, 1)
bt.BackgroundTransparency = 1
bt.Text = "HARBOR LINE STORAGE"
bt.TextScaled = true
bt.Font = Enum.Font.Oswald
bt.TextColor3 = C(200, 196, 186)
bt.Parent = bg

P(Vector3.new(0.6, 8.6, 0.6), Vector3.new(-60.4, 4.3, 17.7), STEEL, M.Metal, fProps, NC)
P(Vector3.new(0.6, 8.6, 0.6), Vector3.new(-60.4, 4.3, 23.3), STEEL, M.Metal, fProps, NC)
P(Vector3.new(0.6, 0.6, 6.2), Vector3.new(-60.4, 8.3, 20.5), STEEL, M.Metal, fProps, NC)
P(Vector3.new(4, 0.6, 5), Vector3.new(-62, 0.3, 20.5), C(80, 80, 78), M.Concrete, fGround)

local lampsLit = {}
table.insert(lampsLit, put("WallLamp", onWall(Vector3.new(-60.5, 10.5, 20.5), W), fProps))
table.insert(lampsLit, put("WallLamp", onWall(Vector3.new(36, 13, -0.5), S), fProps))
put("WallLamp", onWall(Vector3.new(-18, 23.5, -0.5), S), fProps)
for _, a in ipairs({ { -60.9, 50, W }, { 60.9, 30, E }, { -50, 90.9, N }, { 46, -0.9, S } }) do
	local pos = a[3].X ~= 0 and Vector3.new(a[1], 0, a[2]) or Vector3.new(a[1], 0, a[2])
	put("Pipe", onWall(pos, a[3]), fProps)
end
put("MeterBox", onWall(Vector3.new(-60.7, 7.5, 28), W), fProps)
put("MeterBox", onWall(Vector3.new(54, 7.5, -0.7), S), fProps)

local function rack(cf)
	local r = put("PalletRack", cf, fProps)
	for _, y in ipairs({ 0, 5.17, 9.57 }) do
		for _, lx in ipairs({ -4, 4 }) do
			local roll = rng:NextNumber()
			local base = cf * CFrame.new(lx + rng:NextNumber(-0.6, 0.6), y, 0)
			if roll < 0.42 then
				put("Pallet", base, fProps)
				put("Crate", base * CFrame.new(0, 0.69, 0) * rotY(rng:NextInteger(0, 3) * 90), fProps)
			elseif roll < 0.72 then
				put("Pallet", base, fProps)
				put("Cardboard", base * CFrame.new(0, 0.69, 0) * rotY(rng:NextNumber(80, 100)), fProps)
			elseif roll < 0.84 then
				put("Barrel", base * rotY(rng:NextNumber(0, 360)), fProps)
			end
		end
	end
	return r
end
for _, zc2 in ipairs({ 28, 44, 60 }) do
	for _, x in ipairs({ -36.6, -20.2, -3.8 }) do
		rack(CFrame.new(x, 0, zc2 - 2.2))
		rack(CFrame.new(x, 0, zc2 + 2.2) * rotY(180))
	end
end

local INV = C(0, 0, 0)
local GRATE, RAIL = C(52, 52, 55), C(34, 34, 36)
local function ghost(m)
	for _, p in ipairs(m:GetDescendants()) do
		if p:IsA("BasePart") then p.CanCollide = false p.CanQuery = false end
	end
	return m
end
local function walkStairs(cf)
	ghost(put("Stairs", cf, fProps))
	local th, L = math.atan2(12, 14), math.sqrt(14 * 14 + 12 * 12)
	P(Vector3.new(L, 0.4, 3.6), cf * CFrame.new(-7, 5.9, 0) * CFrame.Angles(0, 0, -th), INV, M.SmoothPlastic, fBounds, { Transparency = 1 })
	for _, z in ipairs({ -1.95, 1.95 }) do
		P(Vector3.new(L, 4, 0.2), cf * CFrame.new(-7, 8, z) * CFrame.Angles(0, 0, -th), INV, M.SmoothPlastic, fBounds, { Transparency = 1, CanQuery = false })
	end
end
local function walkCat(x)
	local cf = onWall(Vector3.new(x, 12 - 0.075, 89.5), S)
	ghost(put("Catwalk", cf, fProps))
	P(Vector3.new(16, 0.3, 3.6), cf * CFrame.new(0, -0.15, 1.8), INV, M.SmoothPlastic, fBounds, { Transparency = 1 })
	P(Vector3.new(16, 4, 0.2), cf * CFrame.new(0, 2, 3.55), INV, M.SmoothPlastic, fBounds, { Transparency = 1, CanQuery = false })
end
for _, x in ipairs({ -47.9, -31.9, -15.9, 0.1, 16.1 }) do walkCat(x) end
P(Vector3.new(1.9, 0.15, 3.6), Vector3.new(25.05, 12 - 0.075, 87.7), GRATE, M.DiamondPlate, fProps)
P(Vector3.new(1.9, 4, 0.2), Vector3.new(25.05, 14, 85.95), INV, M.SmoothPlastic, fBounds, { Transparency = 1, CanQuery = false })
P(Vector3.new(1.9, 0.12, 0.12), Vector3.new(25.05, 15.6, 85.95), RAIL, M.Metal, fProps, NC)
walkStairs(CFrame.new(-57.5, 0, 60) * rotY(90))
P(Vector3.new(3.6, 0.15, 15.5), Vector3.new(-57.7, 12 - 0.075, 81.75), GRATE, M.DiamondPlate, fProps)
P(Vector3.new(0.2, 4, 11.9), Vector3.new(-55.95, 14, 79.95), INV, M.SmoothPlastic, fBounds, { Transparency = 1, CanQuery = false })
for _, y in ipairs({ 13.8, 15.6 }) do
	P(Vector3.new(0.12, 0.12, 11.9), Vector3.new(-55.95, y, 79.95), RAIL, M.Metal, fProps, NC)
end
for z = 74.2, 85.9, 3.9 do
	P(Vector3.new(0.12, 3.6, 0.12), Vector3.new(-55.95, 13.8, z), RAIL, M.Metal, fProps, NC)
end

local OFF = C(86, 82, 76)
local office = Instance.new("Model")
office.Name = "Office"
office.Parent = fBuild
local function O(size, pos, col, mat, opts) return P(size, pos, col, mat, office, opts) end
O(Vector3.new(33.5, 0.5, 23.5), Vector3.new(42.75, 11.75, 77.75), C(70, 70, 72), M.DiamondPlate)
O(Vector3.new(33.5, 1.2, 0.6), Vector3.new(42.75, 10.9, 66.3), STEEL, M.Metal)
for _, c in ipairs({ { 26.6, 66.6 }, { 26.6, 88.9 }, { 42, 66.6 }, { 58.9, 66.6 } }) do
	O(Vector3.new(1.2, 11.5, 1.2), Vector3.new(c[1], 5.75, c[2]), STEEL, M.Metal)
end
local function owall(alongX, fixed, a0, a1, holes)
	local cur = a0
	table.sort(holes, function(p, q) return p[1] < q[1] end)
	local function piece(b0, b1, y0, y1, col, mat, opts)
		if b1 - b0 < 0.05 then return end
		if alongX then O(Vector3.new(b1 - b0, y1 - y0, 0.5), Vector3.new((b0 + b1) / 2, (y0 + y1) / 2, fixed), col, mat, opts)
		else O(Vector3.new(0.5, y1 - y0, b1 - b0), Vector3.new(fixed, (y0 + y1) / 2, (b0 + b1) / 2), col, mat, opts) end
	end
	for _, h in ipairs(holes) do
		local h0, h1 = h[1] - h[2] / 2, h[1] + h[2] / 2
		piece(cur, h0, 12, 21, OFF, M.Concrete)
		if h[3] == "door" then
			piece(h0, h1, 19.5, 21, OFF, M.Concrete)
		else
			piece(h0, h1, 12, 15.5, OFF, M.Concrete)
			piece(h0, h1, 19, 21, OFF, M.Concrete)
			piece(h0, h1, 15.5, 19, C(30, 40, 52), M.Glass, { Transparency = 0.55 })
		end
		cur = h1
	end
	piece(cur, a1, 12, 21, OFF, M.Concrete)
end
owall(false, 26.25, 66, 89.5, { { 77, 16, "win" }, { 87.95, 3.1, "door" } })
owall(true, 66.25, 26, 59.5, { { 37, 18, "win" }, { 50, 3.6, "door" } })
O(Vector3.new(33.5, 0.5, 23.5), Vector3.new(42.75, 21.25, 77.75), C(60, 60, 62), M.Concrete)
walkStairs(CFrame.new(50, 0, 50) * rotY(90))
O(Vector3.new(3.8, 0.5, 2.2), Vector3.new(50, 11.75, 65), C(70, 70, 72), M.DiamondPlate)

put("Desk", CFrame.new(42, 12, 80) * rotY(180), fProps)
put("OfficeChair", CFrame.new(42, 12, 83.2), fProps)
put("FilingCabinet", CFrame.new(31, 12, 88.3), fProps)
put("FilingCabinet", CFrame.new(32.8, 12, 88.3), fProps)
put("Locker", CFrame.new(58.6, 12, 72) * rotY(90), fProps)
put("GunRack", onWall(Vector3.new(59.25, 17, 80), W), fProps)
put("Cardboard", CFrame.new(54, 12, 87) * rotY(20), fProps)
put("AmmoCrate", CFrame.new(28.5, 12, 70) * rotY(80), fProps)
put("Bottles", CFrame.new(44, 15.2, 79.4), fProps)
local ceil = O(Vector3.new(3, 0.2, 3), Vector3.new(42, 20.9, 78), C(255, 236, 200), M.Neon, NC)
local ol = Instance.new("SpotLight")
ol.Face = Enum.NormalId.Bottom
ol.Angle = 120
ol.Range = 22
ol.Brightness = 1.5
ol.Color = C(255, 226, 180)
ol.Shadows = true
ol.Parent = ceil

put("Locker", CFrame.new(32, 0, 88.4), fProps)
put("Locker", CFrame.new(35.4, 0, 88.4), fProps)
put("Locker", CFrame.new(38.8, 0, 88.4), fProps)
put("Desk", CFrame.new(46, 0, 78) * rotY(90), fProps)
put("Chair", CFrame.new(43, 0, 77) * rotY(-90), fProps)
put("Chair", CFrame.new(49.2, 0, 79) * rotY(90), fProps)
put("Cooler", CFrame.new(54, 0, 86) * rotY(15), fProps)
put("Boombox", CFrame.new(46, 3.3, 77), fProps)
put("Bottles", CFrame.new(46.2, 3.3, 79.4), fProps)
put("Generator", CFrame.new(56, 0, 72) * rotY(90), fProps)
put("TireStack", CFrame.new(29, 0, 72), fProps)

local cage = { { -48.8, 70, 0 }, { -38.4, 70, 0 }, { -54, 75.2, 90 }, { -54, 84.4, 90 }, { -28, 75.2, 90 }, { -28, 84.4, 90 } }
for _, c in ipairs(cage) do
	put("Fence", CFrame.new(c[1], 0, c[2]) * rotY(c[3]), fProps)
end
local RED = C(150, 30, 24)
for _, b in ipairs({ { -50, 80 }, { -47.6, 80.4 }, { -48.8, 82.4 }, { -50.4, 76.6 } }) do
	put("Barrel", CFrame.new(b[1], 0, b[2]) * rotY(rng:NextNumber(0, 360)), fProps, { Body = RED })
end
for _, g in ipairs({ { -40, 86.6, 0, 0 }, { -40, 86.6, 1.45, 8 }, { -34, 86.6, 0, 0 }, { -34, 86.6, 1.45, -6 }, { -34, 86.6, 2.9, 3 }, { -42, 74, 0, 90 } }) do
	put("GunCrate", CFrame.new(g[1], g[3], g[2]) * rotY(g[4]), fProps)
end
for _, a in ipairs({ { -31, 82, 0 }, { -31, 79.5, 0 }, { -31, 82, 1.35 }, { -36.5, 77, 0 } }) do
	put("AmmoCrate", CFrame.new(a[1], a[3], a[2]) * rotY(90), fProps)
end
put("Tarp", CFrame.new(-45, 0, 75.5) * rotY(30), fProps)
put("Workbench", CFrame.new(-46, 0, 87.6) * rotY(180), fProps)
put("GunRack", onWall(Vector3.new(-46, 6.2, 89.3), S), fProps)
local mark = Instance.new("Part")
mark.Name = "StashMarker"
mark.Anchored = true
mark.CanCollide = false
mark.CanQuery = false
mark.CanTouch = false
mark.Transparency = 1
mark.Size = Vector3.new(1, 1, 1)
mark.Position = Vector3.new(-42, 2, 80)
mark.Parent = map

put("Container", CFrame.new(44, 0, 34) * rotY(90), fProps, { Body = C(40, 70, 110) })
put("Forklift", CFrame.new(20, 0, 26) * rotY(150), fProps)
put("Workbench", CFrame.new(57.6, 0, 52) * rotY(90), fProps)
put("Generator", CFrame.new(57.4, 0, 22) * rotY(90), fProps)
put("Tarp", CFrame.new(22, 0, 56) * rotY(-40), fProps)
put("TireStack", CFrame.new(54, 0, 6), fProps)
put("TireStack", CFrame.new(56.5, 0, 9) * rotY(60), fProps)
local function stack(x, z, rot, h)
	local cf = CFrame.new(x, 0, z) * rotY(rot)
	put("Pallet", cf, fProps)
	put("Crate", cf * CFrame.new(0, 0.69, 0), fProps)
	if h then put("Cardboard", cf * CFrame.new(0, 3.72, 0) * rotY(25), fProps) end
end
stack(-46, 8, 5, true)
stack(-41.5, 9, -10, false)
stack(-14, 10, 20, true)
stack(14, 6, 0, false)
stack(18.2, 7, 12, true)
stack(26, 40, 30, true)
stack(18, 44, -15, false)
for _, p in ipairs({ { -54, 0, 12 }, { -54, 0.69, 12 }, { -54, 1.38, 12 }, { -54, 2.07, 12 }, { 3, 0, 14 }, { 3, 0.69, 14 } }) do
	put("Pallet", CFrame.new(p[1], p[2], p[3]) * rotY(rng:NextNumber(-6, 6)), fProps)
end
put("Cardboard", CFrame.new(-8, 0, 6) * rotY(70), fProps)
put("Cardboard", CFrame.new(-6.4, 0, 7) * rotY(100), fProps)
put("Barrel", CFrame.new(-56.5, 0, 40), fProps)
put("Barrel", CFrame.new(-56.8, 0, 43) * rotY(50), fProps)
put("TrashBag", CFrame.new(57, 0, 64), fProps)

local lamps = {}
for _, l in ipairs({ { -28.4, 36, true }, { -12, 36, false }, { -28.4, 52, false }, { -12, 52, true }, { -20, 12, true }, { 20, 12, true }, { 40, 52, true }, { -42, 79, true }, { 0, 66, false }, { 16, 34, false } }) do
	local lamp = put("HangingLamp", CFrame.new(l[1], H, l[2]), fProps)
	if l[3] then table.insert(lamps, lamp) end
end
local WARM = C(255, 196, 130)
for _, l in ipairs(lamps) do
	local s = Instance.new("SpotLight")
	s.Face = Enum.NormalId.Bottom
	s.Angle = 100
	s.Range = 30
	s.Brightness = 2.2
	s.Color = WARM
	s.Shadows = false
	s.Parent = l.Bulb
end
for _, l in ipairs(lampsLit) do
	local s = Instance.new("PointLight")
	s.Range = 22
	s.Brightness = 1.6
	s.Color = C(255, 180, 110)
	s.Shadows = false
	s.Parent = l.Bulb
end

put("Container", CFrame.new(72, 0, -22), fProps)
put("Container", CFrame.new(72, 0, -32), fProps, { Body = C(40, 70, 110) })
put("Container", CFrame.new(72, 8.68, -27) * rotY(4), fProps, { Body = C(60, 90, 60) })
put("Container", CFrame.new(-76, 0, -18) * rotY(90), fProps, { Body = C(60, 90, 60) })
put("Container", CFrame.new(-76, 8.68, -18) * rotY(88), fProps)
put("Container", CFrame.new(-40, 0, -48) * rotY(12), fProps, { Body = C(140, 110, 40) })
put("Van", CFrame.new(14, 0, -16), fProps)
put("Car", CFrame.new(-14, 0, -40) * rotY(90), fProps, { Body = C(28, 32, 40) })
put("Dumpster", CFrame.new(-66, 0, 70) * rotY(90), fProps)
put("Dumpster", CFrame.new(66, 0, 40) * rotY(-90), fProps)
put("TrashPile", CFrame.new(-65.5, 0, 76), fProps)
put("TrashBag", CFrame.new(65, 0, 46) * rotY(2), fProps)
stack(50, -20, 10, true)
stack(46, -24, -5, false)
stack(-56, -40, 30, true)
put("Forklift", CFrame.new(-56, 0, -28) * rotY(-60), fProps)
put("TireStack", CFrame.new(84, 0, -58), fProps)
put("Barrel", CFrame.new(-88, 0, -60), fProps)
put("Barrel", CFrame.new(-85.6, 0, -61) * rotY(70), fProps)
put("Pallet", CFrame.new(30, 0, -62) * rotY(15), fProps)
put("Pallet", CFrame.new(30, 0.69, -62) * rotY(30), fProps)

local streets = {}
for _, s in ipairs({ { -30, -32, 0 }, { 40, -44, 180 }, { -84, 40, 180 }, { 84, 70, 0 } }) do
	table.insert(streets, put("StreetLamp", CFrame.new(s[1], 0, s[2]) * rotY(s[3]), fProps))
end
for _, l in ipairs(streets) do
	local s = Instance.new("SpotLight")
	s.Face = Enum.NormalId.Bottom
	s.Angle = 110
	s.Range = 40
	s.Brightness = 2.2
	s.Color = C(255, 170, 96)
	s.Shadows = false
	s.Parent = l.Bulb
end

for x = -89.8, 89.8, 10.36 do
	put("Fence", CFrame.new(x, 0, -70), fProps)
end
for _, x in ipairs({ -95, 95 }) do
	P(Vector3.new(1.2, 10, 180), Vector3.new(x, 5, 20), C(84, 82, 78), M.Concrete, fBuild)
	P(Vector3.new(1.6, 0.6, 180), Vector3.new(x, 10.2, 20), C(70, 68, 64), M.Concrete, fBuild, NC)
end
local BR = { C(72, 62, 56), C(86, 50, 40), C(66, 66, 70) }
for _, b in ipairs({ { 0, 125, 220, 30, 40 }, { -150, 20, 80, 200, 34 }, { 150, 30, 80, 200, 30 }, { -60, -110, 120, 50, 26 }, { 70, -112, 110, 50, 36 } }) do
	P(Vector3.new(b[3], b[5], b[4]), Vector3.new(b[1], b[5] / 2 - 0.5, b[2]), BR[rng:NextInteger(1, 3)], M.Brick, fBuild)
end
for i = 1, 26 do
	local side = rng:NextInteger(1, 3)
	local p
	if side == 1 then p = Vector3.new(rng:NextNumber(-100, 100), rng:NextNumber(10, 34), 109.9)
	elseif side == 2 then p = Vector3.new(-109.9, rng:NextNumber(10, 30), rng:NextNumber(-70, 110))
	else p = Vector3.new(109.9, rng:NextNumber(10, 26), rng:NextNumber(-70, 110)) end
	local lit = rng:NextNumber() < 0.35
	local sz = side == 1 and Vector3.new(3.4, 5, 0.2) or Vector3.new(0.2, 5, 3.4)
	P(sz, p, lit and C(150, 104, 58) or C(16, 18, 22), lit and M.Neon or M.Glass, fBuild, { CanCollide = false, CanQuery = false, Transparency = lit and 0.15 or 0 })
end

local function anchorAt(pos, parent)
	local a = Instance.new("Attachment")
	a.WorldPosition = pos
	a.Parent = parent
	return a
end
local cableHost = P(Vector3.new(1, 1, 1), Vector3.new(0, -20, 0), C(0, 0, 0), M.SmoothPlastic, fLights, { Transparency = 1, CanCollide = false, CanQuery = false })
for _, c in ipairs({
	{ Vector3.new(-30, 17.5, -32), Vector3.new(40, 17.5, -44) },
	{ Vector3.new(-30, 17.5, -32), Vector3.new(-60.6, 22, 10) },
	{ Vector3.new(80, 17.5, 70), Vector3.new(60.6, 22, 60) },
}) do
	local bm = Instance.new("Beam")
	bm.Attachment0 = anchorAt(c[1], cableHost)
	bm.Attachment1 = anchorAt(c[2], cableHost)
	bm.Width0 = 0.14
	bm.Width1 = 0.14
	bm.Color = ColorSequence.new(C(10, 10, 10))
	bm.LightInfluence = 1
	bm.FaceCamera = true
	bm.Segments = 12
	bm.CurveSize0 = -3
	bm.CurveSize1 = 3
	bm.Parent = cableHost
end

local function bound(size, pos)
	P(size, pos, C(0, 0, 0), M.SmoothPlastic, fBounds, { Transparency = 1, CanQuery = false })
end
bound(Vector3.new(200, 60, 2), Vector3.new(0, 30, -71))
bound(Vector3.new(2, 60, 190), Vector3.new(-96, 30, 20))
bound(Vector3.new(2, 60, 190), Vector3.new(96, 30, 20))
bound(Vector3.new(200, 60, 2), Vector3.new(0, 30, 111))
bound(Vector3.new(200, 2, 190), Vector3.new(0, 60, 20))

local start = Instance.new("Part")
start.Name = "PlayerStart"
start.Anchored = true
start.CanCollide = false
start.CanQuery = false
start.CanTouch = false
start.Transparency = 1
start.Size = Vector3.new(2, 1, 2)
start.CFrame = CFrame.lookAt(Vector3.new(-84, 0.5, -60), Vector3.new(-40, 0.5, -10))
start.Parent = map
local dl = start:Clone()
dl.Name = "DealerSpawn"
dl.CFrame = CFrame.lookAt(Vector3.new(42, 12.5, 83), Vector3.new(42, 12.5, 70))
dl.Parent = map

for _, d in ipairs(map:GetDescendants()) do
	if d:IsA("BasePart") and d.Parent:IsA("Model") then
		local m = d.Parent.Name
		if (m == "Container" or m == "Barrel") and d.Name == "Body" then d.Material = M.Metal end
		if m == "PalletRack" and d.Name == "Beam" then d.Color = C(140, 72, 34) end
		if m == "PalletRack" and d.Name == "Frame" then d.Color = C(34, 56, 96) end
	end
end

local LOOK = {
	ClockTime = 0.3, Brightness = 2, Ambient = C(66, 70, 92), OutdoorAmbient = C(124, 132, 164),
	EnvDiffuse = 0.4, EnvSpecular = 0.35, Exposure = 0.5,
	AtmoDensity = 0.38, AtmoOffset = 0.1, AtmoColor = C(42, 46, 60), AtmoDecay = C(24, 26, 34), AtmoHaze = 1.4,
	CCContrast = 0.12, CCSaturation = -0.1, CCTint = C(246, 248, 255),
	BloomIntensity = 0.7, BloomSize = 24, BloomThreshold = 1.4,
}
for k, v in pairs(LOOK) do map:SetAttribute(k, v) end
map.Parent = workspace
texMap(map)
applyLook(map)
return mapStats(map)
