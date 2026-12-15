local map, F = newMap("Map_Alley")
local fGround, fBuild, fProps, fLights, fBounds = F.Ground, F.Buildings, F.Props, F.Lights, F.Bounds

local rng = Random.new(42)

local ASPH, CONC, CURB = C(40, 40, 43), C(92, 90, 86), C(110, 108, 104)

P(Vector3.new(160, 1, 30), Vector3.new(0, -1.1, -30), ASPH, M.Asphalt, fGround)
P(Vector3.new(160, 1, 15), Vector3.new(0, -0.5, -7.5), CONC, M.Concrete, fGround)
P(Vector3.new(160, 1, 12), Vector3.new(0, -0.5, -51), CONC, M.Concrete, fGround)
P(Vector3.new(160, 0.7, 0.6), Vector3.new(0, -0.35, -15.2), CURB, M.Concrete, fGround)
P(Vector3.new(160, 0.7, 0.6), Vector3.new(0, -0.35, -44.8), CURB, M.Concrete, fGround)
for x = -76, 76, 12 do
	if x ~= -28 and x ~= -16 then P(Vector3.new(6, 0.05, 0.5), Vector3.new(x, -0.58, -30), C(170, 140, 60), M.SmoothPlastic, fGround, { CanCollide = false, CanQuery = false }) end
end
for i = 0, 10 do
	P(Vector3.new(6, 0.05, 1.3), Vector3.new(-25, -0.58, -42.5 + i * 2.5), C(170, 170, 165), M.SmoothPlastic, fGround, { CanCollide = false, CanQuery = false })
end
P(Vector3.new(0.3, 3.6, 3.6), CFrame.new(18, -0.6, -24) * CFrame.Angles(0, 0, math.rad(90)), C(30, 30, 30), M.DiamondPlate, fGround, { Shape = Enum.PartType.Cylinder, CanCollide = false, CanQuery = false })

P(Vector3.new(24, 1, 160), Vector3.new(0, -0.5, 80), C(46, 46, 49), M.Asphalt, fGround)
P(Vector3.new(1.2, 0.06, 156), Vector3.new(0, 0.01, 80), C(34, 34, 36), M.Concrete, fGround, { CanCollide = false, CanQuery = false })
P(Vector3.new(52, 1, 50), Vector3.new(38, -0.5, 135), C(70, 70, 70), M.Concrete, fGround)
P(Vector3.new(60, 1, 70), Vector3.new(94, -0.5, 135), C(58, 56, 52), M.Concrete, fGround)
for i = 1, 9 do
	local x, z
	if i <= 6 then x, z = rng:NextNumber(-9, 9), rng:NextNumber(8, 150) else x, z = rng:NextNumber(18, 58), rng:NextNumber(115, 155) end
	P(Vector3.new(0.04, rng:NextNumber(3, 7), rng:NextNumber(2, 5)), CFrame.new(x, 0.03, z) * CFrame.Angles(0, rng:NextNumber(0, 6.28), math.rad(90)), C(78, 84, 96), M.SmoothPlastic, fGround, { Shape = Enum.PartType.Cylinder, CanCollide = false, CanQuery = false, Reflectance = 0.15, Transparency = 0.78 })
end

local BRICKS = { C(255, 255, 255), C(236, 230, 224), C(218, 212, 206), C(246, 240, 232), C(226, 222, 218) }
local function building(x0, x1, z0, z1, h, col, faces)
	local b = Instance.new("Model")
	b.Name = "Building"
	b.Parent = fBuild
	local cx, cz, sx, sz = (x0 + x1) / 2, (z0 + z1) / 2, x1 - x0, z1 - z0
	P(Vector3.new(sx, h, sz), Vector3.new(cx, h / 2 - 0.5, cz), col, M.Brick, b)
	for _, x in ipairs({ x0, x1 }) do
		for _, z in ipairs({ z0, z1 }) do
			P(Vector3.new(1.1, h - 0.4, 1.1), Vector3.new(x, h / 2 - 0.7, z), C(96, 94, 90), M.Concrete, b)
		end
	end
	P(Vector3.new(sx + 0.8, 3, sz + 0.8), Vector3.new(cx, 1, cz), C(70, 68, 64), M.Concrete, b)
	P(Vector3.new(sx + 1.2, 1.2, sz + 1.2), Vector3.new(cx, h, cz), C(84, 82, 78), M.Concrete, b)
	P(Vector3.new(sx + 0.6, 2.4, sz + 0.6), Vector3.new(cx, h - 1.6, cz), col:Lerp(C(0, 0, 0), 0.2), M.Brick, b)
	for y = 10, h - 8, 10 do
		P(Vector3.new(sx + 0.5, 0.5, sz + 0.5), Vector3.new(cx, y, cz), C(76, 74, 70), M.Concrete, b, { CanCollide = false, CanQuery = false })
	end
	for _, f in ipairs(faces or {}) do
		local n, a0, a1 = f[1], f[2], f[3]
		local skip = f[4] or {}
		for y = 12, h - 8, 10 do
			for a = a0, a1, f[5] or 9 do
				local blocked = false
				for _, s in ipairs(skip) do if math.abs(a - s[1]) < s[2] and y < (s[3] or 999) then blocked = true end end
				if not blocked then
					local pos
					if n.X ~= 0 then pos = Vector3.new(n.X > 0 and x1 or x0, y, a) else pos = Vector3.new(a, y, n.Z > 0 and z1 or z0) end
					local w = put("Window", onWall(pos + n * 0.2, n), b)
					if rng:NextNumber() < 0.16 then
						w.Glass.Color = C(255, 168, 88)
						w.Glass.Material = M.Neon
						w.Glass.Transparency = 0
						local gl = Instance.new("SurfaceLight")
						gl.Face = Enum.NormalId.Back
						gl.Angle = 120
						gl.Range = 9
						gl.Brightness = 1.4
						gl.Color = C(255, 170, 100)
						gl.Shadows = false
						gl.Parent = w.Glass
					end
				end
			end
		end
	end
	return b
end

local E, W, N, S = Vector3.new(1, 0, 0), Vector3.new(-1, 0, 0), Vector3.new(0, 0, 1), Vector3.new(0, 0, -1)
building(-50, -12, 0, 160, 56, BRICKS[1], { { E, 6, 154, { { 45, 4, 12 }, { 110, 4, 12 } } }, { S, -46, -16 } })
building(12, 64, 0, 110, 40, BRICKS[2], { { W, 6, 104, { { 15, 4, 12 }, { 95, 4, 12 } } }, { S, 16, 60 }, { N, 18, 60, { { 30, 4, 12 }, { 46, 8, 14 } } } })
building(-50, 90, 160, 195, 34, BRICKS[3], { { S, -6, 86, { { -4, 4, 12 } }, 10 } })
building(-80, -50, 0, 60, 30, BRICKS[4], { { S, -76, -54 } })
building(64, 90, 0, 50, 26, BRICKS[5], { { S, 68, 86 } })
building(-90, 90, -95, -57, 30, BRICKS[4]:Lerp(BRICKS[2], 0.5), { { N, -86, 86, { { -50, 8, 14 }, { -20, 8, 14 }, { 25, 8, 14 }, { 55, 8, 14 } }, 10 } })
building(90, 124, 95, 175, 28, BRICKS[5], { { W, 100, 170 } })

for _, x in ipairs({ -50, -20, 25, 55 }) do
	put("Shutter", CFrame.new(x, 0, -56.65), fProps)
end
local sign = P(Vector3.new(18, 3, 0.6), Vector3.new(-20, 15, -56.8), C(20, 20, 22), M.Metal, fProps)
local sg = Instance.new("SurfaceGui")
sg.Face = Enum.NormalId.Back
sg.LightInfluence = 0
sg.Brightness = 1.4
sg.PixelsPerStud = 40
sg.Parent = sign
local tl = Instance.new("TextLabel")
tl.Size = UDim2.fromScale(1, 1)
tl.BackgroundTransparency = 1
tl.Text = "LIQUOR  24H"
tl.TextScaled = true
tl.Font = Enum.Font.Oswald
tl.TextColor3 = C(216, 69, 42)
tl.Parent = sg

local function door(pos, n)
	put("Door", onWall(pos + n * 0.35, n), fProps)
	return put("WallLamp", onWall(pos + Vector3.new(0, 9.2, 0), n), fProps)
end
local lampsLit = {}
table.insert(lampsLit, door(Vector3.new(-12, 0, 45), E))
table.insert(lampsLit, door(Vector3.new(-12, 0, 110), E))
table.insert(lampsLit, door(Vector3.new(12, 0, 15), W))
table.insert(lampsLit, door(Vector3.new(12, 0, 95), W))
table.insert(lampsLit, door(Vector3.new(30, 0, 110), N))
table.insert(lampsLit, door(Vector3.new(-4, 0, 160), S))

put("Shutter", onWall(Vector3.new(46, 0, 110.35), N), fProps)
P(Vector3.new(16, 1.4, 4), Vector3.new(46, 0.2, 112), C(80, 78, 74), M.Concrete, fGround)

for _, z in ipairs({ 30, 80 }) do
	for _, y in ipairs({ 12, 22, 32 }) do
		put("FireEscape", onWall(Vector3.new(12, y, z), W), fProps)
	end
end
for _, y in ipairs({ 22, 32, 42 }) do
	put("FireEscape", onWall(Vector3.new(-12, y, 128), E), fProps)
end

for _, a in ipairs({ { -12, 2, 22, 69, E }, { -12, 2, 32, 96, E }, { 12, 2, 12, 51, W }, { 12, 2, 22, 96, W }, { -12, 2, 42, 24, E }, { 36, 110, 22, 0, N } }) do
	local pos = a[5].X ~= 0 and Vector3.new(a[1], a[3] - 1.2, a[4]) or Vector3.new(a[1], a[3] - 1.2, a[2])
	put("ACUnit", onWall(pos, a[5]), fProps)
end

for _, a in ipairs({ { -12, 62, E }, { -12, 152, E }, { 12, 66, W }, { 12, 4, W } }) do
	put("Pipe", onWall(Vector3.new(a[1], 0, a[2]) + a[3] * 0.4, a[3]), fProps)
	put("Pipe", onWall(Vector3.new(a[1], 28, a[2]) + a[3] * 0.4, a[3]), fProps)
end
put("MeterBox", onWall(Vector3.new(-12, 7.5, 52) + E * 0.45, E), fProps)
put("MeterBox", onWall(Vector3.new(12, 7.5, 22) + W * 0.45, W), fProps)

local R90 = CFrame.Angles(0, math.rad(90), 0)
put("Dumpster", CFrame.new(-9.6, 0, 22) * R90, fProps)
put("Dumpster", CFrame.new(9.6, 0, 60) * CFrame.Angles(0, math.rad(-90), 0), fProps)
put("Dumpster", CFrame.new(60, 0, 150) * CFrame.Angles(0, math.rad(180), 0), fProps)
put("TrashPile", CFrame.new(-10, 0, 28) * CFrame.Angles(0, 1.2, 0), fProps)
put("TrashBag", CFrame.new(-9.5, 0, 16), fProps)
put("TrashBag", CFrame.new(9.8, 0, 66) * CFrame.Angles(0, 2, 0), fProps)
put("TrashPile", CFrame.new(8.5, 0, 52) * CFrame.Angles(0, 3.5, 0), fProps)
put("TrashPile", CFrame.new(-9, 0, 98), fProps)
put("TrashBag", CFrame.new(55, 0, 156), fProps)
put("Cardboard", CFrame.new(-10, 0, 33) * CFrame.Angles(0, 0.3, 0), fProps)
put("Cardboard", CFrame.new(-10.3, 0, 35.2) * CFrame.Angles(0, -0.2, 0), fProps)
put("Cardboard", CFrame.new(-10.1, 1.6, 34) * CFrame.Angles(0, 0.8, 0), fProps)
put("Cardboard", CFrame.new(9.6, 0, 74) * CFrame.Angles(0, 1.7, 0), fProps)
put("Pallet", CFrame.new(-11.3, 2.1, 76) * CFrame.Angles(0, 0, math.rad(-80)), fProps)
put("Pallet", CFrame.new(-11.1, 2.1, 80.5) * CFrame.Angles(0, 0.05, math.rad(-82)), fProps)
put("Pallet", CFrame.new(9, 0, 105), fProps)
put("Pallet", CFrame.new(9, 0.72, 105) * CFrame.Angles(0, 0.12, 0), fProps)
put("Barrel", CFrame.new(10, 0, 88), fProps)
put("Barrel", CFrame.new(-10, 0, 120), fProps)
put("Barrel", CFrame.new(-7.8, 0, 121.4), fProps)

put("Crate", CFrame.new(57, 0, 116), fProps)
put("Crate", CFrame.new(60.5, 0, 116.3) * CFrame.Angles(0, 0.15, 0), fProps)
put("Crate", CFrame.new(58.5, 3.03, 116.2) * CFrame.Angles(0, -0.2, 0), fProps)
put("Crate", CFrame.new(16, 0, 156), fProps)
put("Pallet", CFrame.new(22, 0, 156), fProps)
put("Pallet", CFrame.new(22, 0.72, 156.2) * CFrame.Angles(0, 0.1, 0), fProps)
put("Pallet", CFrame.new(22.2, 1.44, 155.9) * CFrame.Angles(0, -0.08, 0), fProps)
local fire = put("Barrel", CFrame.new(38, 0, 138), fProps)
put("Chair", CFrame.new(33, 0, 141) * CFrame.Angles(0, math.rad(-130), 0), fProps)
put("Chair", CFrame.new(42.5, 0, 141.5) * CFrame.Angles(0, math.rad(140), 0), fProps)
put("Chair", CFrame.new(36, 0, 132.5) * CFrame.Angles(0, math.rad(-10), 0), fProps)
put("Cardboard", CFrame.new(44, 0, 133) * CFrame.Angles(0, 0.6, 0), fProps)

for z = 115, 155, 10 do
	put("Fence", CFrame.new(64, 0, z) * R90, fProps)
end
put("Car", CFrame.new(78, 0, 128) * CFrame.Angles(0, math.rad(70), 0), fProps, { Body = C(70, 30, 26) })
put("Barrel", CFrame.new(70, 0, 150), fProps)
put("Barrel", CFrame.new(72.6, 0, 151), fProps)
put("TrashPile", CFrame.new(86, 0, 108), fProps)

put("Car", CFrame.new(-52, -0.6, -24), fProps, { Body = C(28, 32, 40) })
put("Car", CFrame.new(32, -0.6, -37) * CFrame.Angles(0, math.rad(180), 0), fProps, { Body = C(96, 96, 100) })
put("Car", CFrame.new(-62, -0.6, -37) * CFrame.Angles(0, math.rad(180), 0), fProps, { Body = C(40, 24, 24) })
local lamps = {}
table.insert(lamps, put("StreetLamp", CFrame.new(-38, 0, -13) * CFrame.Angles(0, math.rad(-90), 0), fProps))
table.insert(lamps, put("StreetLamp", CFrame.new(36, 0, -13) * CFrame.Angles(0, math.rad(-90), 0), fProps))
table.insert(lamps, put("StreetLamp", CFrame.new(0, 0, -47) * CFrame.Angles(0, math.rad(90), 0), fProps))
put("TrashBag", CFrame.new(-16, 0, -2), fProps)
put("Cardboard", CFrame.new(14.5, 0, -1.8) * CFrame.Angles(0, 0.4, 0), fProps)

put("Van", CFrame.new(22, -0.6, -20.5), fProps)
put("Cooler", CFrame.new(40.5, 0, 143) * CFrame.Angles(0, 0.4, 0), fProps)
put("Boombox", CFrame.new(58.5, 6.06, 116.2) * CFrame.Angles(0, math.rad(180) - 0.2, 0), fProps)
put("Bottles", CFrame.new(39.6, 0, 134.6), fProps)
put("Bottles", CFrame.new(-9.5, 0, 31) * CFrame.Angles(0, 2, 0), fProps)
put("TireStack", CFrame.new(16.5, 0, 114.5), fProps)
put("TireStack", CFrame.new(19.4, 0, 115.2) * CFrame.Angles(0, 1, 0), fProps)
put("TireStack", CFrame.new(10, 0, 40) * CFrame.Angles(0, 0.5, 0), fProps)

local POSTER = { C(150, 132, 104), C(120, 58, 48), C(88, 98, 112), C(170, 160, 140), C(60, 70, 60) }
for _, ps in ipairs({ { -11.95, 6.2, 6, E }, { -11.95, 5.8, 8.6, E }, { -11.95, 6.6, 58, E }, { 11.95, 6, 34, W }, { 11.95, 6.4, 36.4, W }, { -20, 6.5, -0.05, S }, { 22, 6, 110.05, N }, { 52, 5.8, 159.95, S } }) do
	local n = ps[4]
	local pos = Vector3.new(ps[1], ps[2], ps[3]) + n * 0.03
	P(Vector3.new(rng:NextNumber(1.8, 2.6), rng:NextNumber(2.6, 3.4), 0.05), CFrame.lookAt(pos, pos - n) * CFrame.Angles(0, 0, rng:NextNumber(-0.06, 0.06)), POSTER[rng:NextInteger(1, #POSTER)], M.Fabric, fProps, { CanCollide = false, CanQuery = false })
end
for i = 1, 14 do
	local side = i % 2 == 0
	local z = rng:NextNumber(6, 150)
	local y = rng:NextNumber(4, 30)
	local x = side and -11.97 or 11.97
	if side or z < 108 then
		P(Vector3.new(0.06, rng:NextNumber(1.5, 4), rng:NextNumber(2, 6)), Vector3.new(x, y, z), C(170, 160, 154), M.Brick, fBuild, { CanCollide = false, CanQuery = false })
	end
end

local WARM = C(255, 170, 96)
for _, l in ipairs(lamps) do
	local b = l.Bulb
	local s = Instance.new("SpotLight")
	s.Face = Enum.NormalId.Bottom
	s.Angle = 110
	s.Range = 38
	s.Brightness = 2.2
	s.Color = WARM
	s.Shadows = false
	s.Parent = b
end
for _, l in ipairs(lampsLit) do
	local s = Instance.new("SpotLight")
	s.Face = Enum.NormalId.Bottom
	s.Angle = 140
	s.Range = 32
	s.Brightness = 5
	s.Color = C(255, 180, 110)
	s.Shadows = false
	s.Parent = l.Bulb
end
local fb = P(Vector3.new(1.2, 0.1, 1.2), Vector3.new(38, 3.72, 138), C(20, 12, 8), M.Slate, fLights, { CanCollide = false, CanQuery = false, CanTouch = false, Transparency = 1 })
local function emit(props)
	local e = Instance.new("ParticleEmitter")
	for k, v in pairs(props) do e[k] = v end
	e.Parent = fb
	return e
end
local NS, CS = NumberSequence.new, ColorSequence.new
local NK, CK = NumberSequenceKeypoint.new, ColorSequenceKeypoint.new
local FX_FLAME, FX_SMOKE, FX_SPARK = "rbxassetid://85020191391538", "rbxassetid://139030602362158", "rbxassetid://94836116648287"
emit({ Name = "Flame", Texture = FX_FLAME, FlipbookLayout = Enum.ParticleFlipbookLayout.Grid4x4, FlipbookMode = Enum.ParticleFlipbookMode.Loop, FlipbookFramerate = NumberRange.new(20, 26), FlipbookStartRandom = true, EmissionDirection = Enum.NormalId.Top, Rate = 14, Lifetime = NumberRange.new(0.6, 0.95), Speed = NumberRange.new(1.4, 2.4), SpreadAngle = Vector2.new(6, 6), Acceleration = Vector3.new(0, 2, 0), LightEmission = 0.85, LightInfluence = 0, ZOffset = 0.3, Rotation = NumberRange.new(-8, 8), Size = NS({ NK(0, 1.4), NK(0.35, 2.1), NK(1, 0.7) }), Transparency = NS({ NK(0, 0.5), NK(0.12, 0.05), NK(0.7, 0.3), NK(1, 1) }), Color = CS(C(255, 255, 255)) })
emit({ Name = "Core", Texture = FX_FLAME, FlipbookLayout = Enum.ParticleFlipbookLayout.Grid4x4, FlipbookMode = Enum.ParticleFlipbookMode.Loop, FlipbookFramerate = NumberRange.new(24, 30), FlipbookStartRandom = true, EmissionDirection = Enum.NormalId.Top, Rate = 10, Lifetime = NumberRange.new(0.35, 0.55), Speed = NumberRange.new(0.8, 1.4), SpreadAngle = Vector2.new(4, 4), LightEmission = 1, LightInfluence = 0, ZOffset = 0.45, Rotation = NumberRange.new(-5, 5), Size = NS({ NK(0, 1.1), NK(1, 0.5) }), Transparency = NS({ NK(0, 0.35), NK(1, 1) }), Color = CS(C(255, 240, 210)) })
emit({ Name = "Sparks", Texture = FX_SPARK, EmissionDirection = Enum.NormalId.Top, Rate = 9, Lifetime = NumberRange.new(0.9, 1.9), Speed = NumberRange.new(5, 9), SpreadAngle = Vector2.new(28, 28), Acceleration = Vector3.new(0.4, 1, 0), Drag = 2, LightEmission = 1, LightInfluence = 0, Size = NS({ NK(0, 0.16), NK(1, 0) }), Transparency = NS({ NK(0, 0), NK(0.8, 0.2), NK(1, 1) }), Color = CS(C(255, 190, 110)) })
emit({ Name = "Smoke", Texture = FX_SMOKE, EmissionDirection = Enum.NormalId.Top, Rate = 4, Lifetime = NumberRange.new(2.5, 4), Speed = NumberRange.new(2.5, 3.5), SpreadAngle = Vector2.new(10, 10), Acceleration = Vector3.new(0.6, 0.6, 0), Drag = 0.5, LightInfluence = 0.6, Rotation = NumberRange.new(0, 360), RotSpeed = NumberRange.new(-20, 20), Size = NS({ NK(0, 1.6), NK(1, 5.5) }), Transparency = NS({ NK(0, 1), NK(0.2, 0.78), NK(1, 1) }), Color = CS(C(46, 42, 40)) })
local fl = Instance.new("PointLight")
fl.Name = "FireLight"
fl.Range = 26
fl.Brightness = 2.2
fl.Color = C(255, 130, 60)
fl.Shadows = true
fl.Parent = fb

local vent = P(Vector3.new(3, 0.2, 2), Vector3.new(4, 0.05, 92), C(40, 40, 40), M.DiamondPlate, fGround, { CanCollide = false, CanQuery = false })
local pe = Instance.new("ParticleEmitter")
pe.Texture = FX_SMOKE
pe.Rate = 5
pe.Lifetime = NumberRange.new(3, 5)
pe.Speed = NumberRange.new(2, 4)
pe.SpreadAngle = Vector2.new(15, 15)
pe.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 2), NumberSequenceKeypoint.new(1, 8) })
pe.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.85), NumberSequenceKeypoint.new(1, 1) })
pe.Color = ColorSequence.new(C(170, 170, 175))
pe.LightInfluence = 1
pe.Rotation = NumberRange.new(0, 360)
pe.RotSpeed = NumberRange.new(-20, 20)
pe.EmissionDirection = Enum.NormalId.Top
pe.Parent = vent

local function anchorAt(pos, parent)
	local a = Instance.new("Attachment")
	a.WorldPosition = pos
	a.Parent = parent
	return a
end
local cableHost = P(Vector3.new(1, 1, 1), Vector3.new(0, -20, 0), C(0, 0, 0), M.SmoothPlastic, fLights, { Transparency = 1, CanCollide = false, CanQuery = false })
for _, c in ipairs({
	{ Vector3.new(-12, 34, 18), Vector3.new(12, 31, 26) },
	{ Vector3.new(-12, 38, 50), Vector3.new(12, 30, 58) },
	{ Vector3.new(-12, 30, 72), Vector3.new(12, 33, 64) },
	{ Vector3.new(-12, 44, 104), Vector3.new(12, 30, 100) },
	{ Vector3.new(20, 33, 110), Vector3.new(26, 28, 160) },
	{ Vector3.new(-12, 40, 146), Vector3.new(4, 30, 160) },
}) do
	local a0 = anchorAt(c[1], cableHost)
	local a1 = anchorAt(c[2], cableHost)
	local bm = Instance.new("Beam")
	bm.Attachment0 = a0
	bm.Attachment1 = a1
	bm.Width0 = 0.14
	bm.Width1 = 0.14
	bm.Color = ColorSequence.new(C(10, 10, 10))
	bm.Transparency = NumberSequence.new(0)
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
bound(Vector3.new(2, 60, 60), Vector3.new(-79, 30, -27))
bound(Vector3.new(2, 60, 60), Vector3.new(79, 30, -27))
bound(Vector3.new(2, 60, 50), Vector3.new(64, 30, 135))
bound(Vector3.new(200, 2, 300), Vector3.new(0, 70, 60))

local start = Instance.new("Part")
start.Name = "PlayerStart"
start.Anchored = true
start.CanCollide = false
start.CanQuery = false
start.CanTouch = false
start.Transparency = 1
start.Size = Vector3.new(2, 1, 2)
start.CFrame = CFrame.lookAt(Vector3.new(0, 0.5, -8), Vector3.new(0, 0.5, 10))
start.Parent = map
local rk = start:Clone()
rk.Name = "RookieSpawn"
rk.CFrame = CFrame.lookAt(Vector3.new(36, 0.5, 136), Vector3.new(20, 0.5, 136))
rk.Parent = map

local LOOK = {
	ClockTime = 0.3, Brightness = 2, Ambient = C(70, 72, 90), OutdoorAmbient = C(112, 120, 152),
	EnvDiffuse = 0.4, EnvSpecular = 0.35, Exposure = 0.45,
	AtmoDensity = 0.42, AtmoOffset = 0.1, AtmoColor = C(44, 46, 58), AtmoDecay = C(24, 24, 32), AtmoHaze = 1.6,
	CCContrast = 0.12, CCSaturation = -0.12, CCTint = C(255, 246, 236),
	BloomIntensity = 0.7, BloomSize = 24, BloomThreshold = 1.4,
}
for k, v in pairs(LOOK) do map:SetAttribute(k, v) end
map.Parent = workspace

local bp = workspace:FindFirstChild("Baseplate")
if bp then bp:Destroy() end
local sp = workspace:FindFirstChildOfClass("SpawnLocation")
if sp then
	sp.Anchored = true
	sp.Size = Vector3.new(4, 0.2, 4)
	sp.CFrame = CFrame.lookAt(Vector3.new(0, 0.1, -8), Vector3.new(0, 0.1, 10))
	sp.Transparency = 1
	sp.CanCollide = false
	sp.CanQuery = false
	local d = sp:FindFirstChildOfClass("Decal") if d then d:Destroy() end
end

texMap(map)
applyLook(map)

return mapStats(map)
