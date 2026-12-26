local RunService = game:GetService("RunService")
local Players = game:GetService("Players")
local Debris = game:GetService("Debris")

local model = script.Parent
local body = model:WaitForChild("Dolphin")
local terrain = workspace.Terrain

local WANDER_RADIUS = 60
local DETECT_RANGE = 45
local ORBIT_RADIUS = 9
local CRUISE_SPEED = 6
local CURIOUS_SPEED = 9
local DART_SPEED = 26
local LEAP_SPEED = 22
local GRAVITY = 40
local MARGIN = 3
local INTEREST_CHANCE = 0.8
local PERSONAL_SPACE = 7
local NOSE_LOCAL = Vector3.new(0, -0.2, -5.9)
local NOSE_RADIUS = 0.6
local FLUKE_RADIUS = 0.9
local CHASE_SPEED = 22
local RECOIL_SPEED = 14
local LUNGE_RANGE = 14
local LUNGE_SPEED = 34
local LUNGE_MAX = 0.8
local WINDUP_TIME = 0.3
local TAIL_PASS = 3.5
local IMPACT_TIME = { Ram = 0.3, Bite = 0.5, Tail = 0.4 }
local RAM_KNOCK = 30
local TAIL_KNOCK = 28
local BODY_SPHERES = {
	{ -5.4, 0.45 }, { -4.5, 0.8 }, { -3.5, 1.1 }, { -2.3, 1.35 }, { -1, 1.45 },
	{ 0.3, 1.4 }, { 1.6, 1.2 }, { 2.8, 0.95 }, { 3.9, 0.7 }, { 4.9, 0.5 },
}
local DEFAULT_TERRITORY = 150
local NOSE_LEN = 5.9
local BODY_CLEAR = 1.4
local FLOOR_CLEAR = 1.9

local rng = Random.new()

-- ============================================================================================
-- SOUNDS (2026-11-21, made with ElevenLabs - files in "Sounds/Dolphin", checked against real bottlenose dolphins:
-- whistles are clean tonal sweeps of ~0.1-4 s at ~4-20 kHz (the takes came out at ~1.3-3 kHz, so they play ~2x faster
-- to sit at ~2.6-6 kHz); clicks are broadband trains; aggression is harsh burst pulses with jaw claps; ids are the
-- uploaded Roblox audio, "rbxassetid://0" = not uploaded yet: skipped). start / stop = the part of the file that is
-- the sound, vol = loudness (vol * 0.5 is used), rate = played faster / slower. Whistles, click trains and chatter
-- around a swimmer it's curious about (when its jaw opens), clicks as it comes to check someone out, a whistle now and
-- then on its own, the blow at the surface, splashes leaping and slapping away spooked, a harsh buzz as it winds up an
-- attack, the hit landing (the chimp's smash), a squeal when hit.
-- One voice at a time: a voice that cuts in stops the old one first (never two of its voices at once).
-- ============================================================================================
local DOLPHIN_SOUNDS = {
	whistle = { { id = "rbxassetid://110847994940577", start = 0.08, stop = 0.9, vol = 5.4, rate = 2.2 }, { id = "rbxassetid://89217093172799", start = 0.12, stop = 0.72, vol = 3.4, rate = 2 }, { id = "rbxassetid://112868856618518", start = 0.03, stop = 0.67, vol = 2.2, rate = 2 } },
	clicks = { { id = "rbxassetid://0", start = 0.02, stop = 1, vol = 2.4, rate = 1.3 }, { id = "rbxassetid://0", start = 0.02, stop = 0.85, vol = 3.6, rate = 1.3 } },
	chatter = { { id = "rbxassetid://0", start = 0.12, stop = 1.25, vol = 2, rate = 1.4 }, { id = "rbxassetid://128982012106515", start = 0.02, stop = 1.38, vol = 2.8, rate = 1.4 } },
	buzz = { { id = "rbxassetid://0", start = 0.02, stop = 0.38, vol = 2.4 }, { id = "rbxassetid://0", start = 0.05, stop = 0.72, vol = 1.6 } },
	hurt = { { id = "rbxassetid://131631077706147", start = 0.03, stop = 0.4, vol = 2.4, rate = 1.3 }, { id = "rbxassetid://81029236361085", start = 0.05, stop = 0.42, vol = 2.2, rate = 1.3 }, { id = "rbxassetid://0", start = 0.05, stop = 0.43, vol = 2.8, rate = 1.3 } },
	blow = { { id = "rbxassetid://0", start = 0.25, stop = 0.62, vol = 2.4 }, { id = "rbxassetid://0", start = 0.05, stop = 1.55, vol = 6 } },
	splash = { { id = "rbxassetid://72413795717647", start = 0.02, stop = 0.62, vol = 4.4 }, { id = "rbxassetid://138482513950785", start = 0.02, stop = 0.62, vol = 2.8 } },
	strike = { { id = "rbxassetid://117625136831256", start = 0, stop = 0.45, vol = 1.8 }, { id = "rbxassetid://120123033627349", start = 0.25, stop = 0.65, vol = 1.2 } },
}
-- how far each carries (studs)
local DOLPHIN_SOUND_RANGE = { whistle = 90, clicks = 45, chatter = 70, buzz = 60, hurt = 90, blow = 60, splash = 90, strike = 50 }
-- the voice: one at a time (hurt > buzz > chatter > whistle > clicks); the blow, splashes and the hit go alongside
local DOLPHIN_VOICE = { hurt = 5, buzz = 4, chatter = 3, whistle = 2, clicks = 1 }

local function isWater(p)
	local corner = Vector3.new(math.floor(p.X / 4) * 4, math.floor(p.Y / 4) * 4, math.floor(p.Z / 4) * 4)
	local materials = terrain:ReadVoxels(Region3.new(corner, corner + Vector3.new(4, 4, 4)), 4)
	return materials[1][1][1] == Enum.Material.Water
end

local function damp(current, goal, sharpness, dt)
	return current + (goal - current) * (1 - math.exp(-sharpness * dt))
end

local function rotateToward(v, desired, maxAngle)
	local angle = math.acos(math.clamp(v:Dot(desired), -1, 1))
	if angle < 1e-4 then
		return desired
	end
	local axis = v:Cross(desired)
	axis = axis.Magnitude > 1e-4 and axis.Unit or Vector3.yAxis
	return CFrame.fromAxisAngle(axis, math.min(angle, maxAngle)):VectorToWorldSpace(v).Unit
end

local start = body.Position
local surfaceY = start.Y
for y = math.floor(start.Y) + 8, math.floor(start.Y) - 60, -1 do
	if isWater(Vector3.new(start.X, y, start.Z)) then
		surfaceY = math.floor(y / 4) * 4 + 4
		break
	end
end
local SWIM_TOP = surfaceY - 1.8

local solidParams = RaycastParams.new()
solidParams.FilterType = Enum.RaycastFilterType.Exclude
solidParams.IgnoreWater = true
solidParams.RespectCanCollide = true
local filterAge = 1

local function refreshFilter(dt)
	filterAge += dt
	if filterAge < 1 then
		return
	end
	filterAge = 0
	local ignore = { model }
	for _, player in ipairs(Players:GetPlayers()) do
		if player.Character then
			table.insert(ignore, player.Character)
		end
	end
	solidParams.FilterDescendantsInstances = ignore
end
refreshFilter(0)

local function territoryRange()
	local value = model:GetAttribute("Territory")
	return typeof(value) == "number" and value > 0 and value or DEFAULT_TERRITORY
end

local home = nil

local function flatFromHome(p)
	return math.sqrt((p.X - home.X) ^ 2 + (p.Z - home.Z) ^ 2)
end

local function isSwimmable(p)
	if home and flatFromHome(p) > territoryRange() then
		return false
	end
	return isWater(p) and isWater(p - Vector3.new(0, MARGIN, 0)) and isWater(Vector3.new(p.X, math.min(p.Y, surfaceY - 1), p.Z))
end

home = Vector3.new(start.X, SWIM_TOP - 2, start.Z)
for _ = 1, 40 do
	if isSwimmable(home) then
		break
	end
	home -= Vector3.new(0, 0.5, 0)
end
local position = home

local function waterPointNear(p)
	local q = Vector3.new(p.X, math.clamp(p.Y, home.Y - 20, SWIM_TOP - 0.5), p.Z)
	if isSwimmable(q) then
		return q
	end
	for _, depth in ipairs({ 2, 4, 6, 9 }) do
		local d = Vector3.new(p.X, SWIM_TOP - depth, p.Z)
		if isSwimmable(d) then
			return d
		end
	end
	local toHome = home - Vector3.new(p.X, home.Y, p.Z)
	for step = 4, 40, 4 do
		local s = Vector3.new(p.X, home.Y, p.Z) + toHome.Unit * step
		if isSwimmable(s) then
			return s
		end
	end
	return nil
end

local look = body.CFrame.LookVector
local moveDir = Vector3.new(look.X, 0, look.Z)
moveDir = moveDir.Magnitude > 0.01 and moveDir.Unit or Vector3.new(0, 0, -1)
local speed = CRUISE_SPEED
local roll = 0
local verticalVelocity = 0

local spine = {}
local SPINE = {
	{ "BackA_M", 0, 0 },
	{ "BackB_M", 0.015, 0, 0.6 },
	{ "BackC_M", 0.035, 0.45, 0.8 },
	{ "BackD_M", 0.06, 0.9, 1 },
	{ "BackE_M", 0.09, 1.35, 1 },
	{ "BackF_M", 0.12, 1.8, 0.8 },
	{ "TailFinUpper_M", 0.16, 2.3, 0.4 },
	{ "TailFinUpper_1_M", 0, 0 },
}
local spinePoints = {}
for i, info in ipairs(SPINE) do
	local bone = body:FindFirstChild(info[1], true)
	spinePoints[i] = bone and body.CFrame:PointToObjectSpace(bone.WorldPosition)
end
local function segmentPitch(i)
	local a, b = spinePoints[i], spinePoints[i + 1]
	return math.atan2(b.Y - a.Y, b.Z - a.Z)
end
for i = 2, #SPINE - 1 do
	local bone = body:FindFirstChild(SPINE[i][1], true)
	if bone and spinePoints[i - 1] and spinePoints[i] and spinePoints[i + 1] then
		local rest = body.CFrame:ToObjectSpace(bone.WorldCFrame)
		table.insert(spine, {
			bone = bone,
			axis = rest:VectorToObjectSpace(Vector3.xAxis),
			yaw = rest:VectorToObjectSpace(Vector3.yAxis),
			straighten = segmentPitch(i) - segmentPitch(i - 1),
			amount = SPINE[i][2],
			phase = SPINE[i][3],
			bendWeight = SPINE[i][4],
		})
	end
end

local front = {}
for _, info in ipairs({ { "Spine_1_M", 0.012, -0.4 }, { "BackA_M", 0.01, -0.2 } }) do
	local bone = body:FindFirstChild(info[1], true)
	if bone then
		local rest = body.CFrame:ToObjectSpace(bone.WorldCFrame)
		table.insert(front, { bone = bone, axis = rest:VectorToObjectSpace(Vector3.xAxis), amount = info[2], phase = info[3] })
	end
end

local head = body:FindFirstChild("Head_M", true)
local headRest = head and body.CFrame:ToObjectSpace(head.WorldCFrame)
local headAxis = headRest and headRest:VectorToObjectSpace(Vector3.xAxis)
local headYaw = headRest and headRest:VectorToObjectSpace(Vector3.yAxis)

local fins = {}
for _, info in ipairs({ { "BodyFinSide1_L", 1 }, { "BodyFinSide1_R", -1 } }) do
	local bone = body:FindFirstChild(info[1], true)
	if bone then
		local rest = body.CFrame:ToObjectSpace(bone.WorldCFrame)
		table.insert(fins, { bone = bone, axis = rest:VectorToObjectSpace(Vector3.zAxis), side = info[2] })
	end
end

local jaw = body:FindFirstChild("Jaw_M", true)
local jawAxis = jaw and body.CFrame:ToObjectSpace(jaw.WorldCFrame):VectorToObjectSpace(Vector3.xAxis)
local blowholeOffset = Vector3.new(0, 2.2, -2.4)

local state = "cruise"
local stateTime = 0
local target = home
local friend = nil
local interestLeft = 0
local boredLeft = 0
local orbitSide = 1
local nextLeap = rng:NextNumber(8, 15)
local breathLeft = rng:NextNumber(15, 30)
local breathing = false
local diveLeft = 0
local avoidLeft = 0
local avoidDir = Vector3.new(0, 0, -1)
local airborne = false
local dartLeft = 0
local inspectRoll = 0
local jawOpen = 0
local chatterLeft = rng:NextNumber(4, 9)
local strokePhase = 0
local strokeAmp = 1
local strokeTarget = 1
local strokesLeft = 3
local gliding = false
local turnSmooth = 0
local checkTimer = 0
local lastFriendPos = nil
local friendVelocity = Vector3.zero
local clock = 0
local biteRemote = model:WaitForChild("Bite", 10)
local recoilLeft = 0
local recoilDir = Vector3.new(0, 0, -1)
local tailSnapLeft = 0
local strikePhase = "approach"
local strikeTime = 0
local strikeMove = "Ram"
local strikeSide = 1
local struck = false
local jawHold = 0
local coil = 0
local headPitch = 0
local headShake = 0
local tailTip = body:FindFirstChild("TailFinUpper_2_M", true)
local coilTarget = 0
local headPitchTarget = 0
local headShakeTarget = 0
local strokeBoost = 0
local wallHits = 0
local leapFrom = home
local localPlayer = Players.LocalPlayer

local function myCharacter()
	local character = localPlayer and localPlayer.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if root and humanoid and humanoid.Health > 0 and not root.Anchored then
		return root, humanoid
	end
end

local function knock(velocity, tumbleTime)
	local root, humanoid = myCharacter()
	if not root then
		return
	end
	humanoid.PlatformStand = true
	humanoid:ChangeState(Enum.HumanoidStateType.Physics)
	root.AssemblyLinearVelocity = velocity
	task.delay(tumbleTime, function()
		if humanoid.Parent and humanoid.Health > 0 then
			humanoid.PlatformStand = false
			humanoid:ChangeState(Enum.HumanoidStateType.Freefall)
		end
	end)
end

local function bodyParts(character)
	local parts = {}
	for _, part in ipairs(character:GetChildren()) do
		if part:IsA("BasePart") and part.Name ~= "HumanoidRootPart" and part.Transparency < 1 then
			table.insert(parts, part)
		end
	end
	return parts
end

local function sphereVsPart(center, radius, part)
	local rel = part.CFrame:PointToObjectSpace(center)
	local half = part.Size / 2
	local clamped = Vector3.new(math.clamp(rel.X, -half.X, half.X), math.clamp(rel.Y, -half.Y, half.Y), math.clamp(rel.Z, -half.Z, half.Z))
	local gap = rel - clamped
	local dist = gap.Magnitude
	if dist >= radius then
		return 0
	end
	local normal
	if dist > 1e-3 then
		normal = part.CFrame:VectorToWorldSpace(gap / dist)
	else
		normal = (part.Position - center).Magnitude > 1e-3 and (part.Position - center).Unit or Vector3.yAxis
		normal = -normal
	end
	return radius - dist, -normal
end

local function touchingCharacter(center, radius, character)
	if not character then
		return false
	end
	for _, part in ipairs(bodyParts(character)) do
		if sphereVsPart(center, radius, part) > 0 then
			return true
		end
	end
	return false
end

local function pushPlayer(dolphinVelocity)
	local root = myCharacter()
	if not root then
		return
	end
	if (root.Position - body.Position).Magnitude > 12 then
		return
	end
	local deepest, normal = 0, nil
	local parts = bodyParts(root.Parent)
	for _, sphere in ipairs(BODY_SPHERES) do
		local center = body.CFrame:PointToWorldSpace(Vector3.new(0, 0.2, sphere[1]))
		for _, part in ipairs(parts) do
			local pen, n = sphereVsPart(center, sphere[2], part)
			if pen > deepest then
				deepest, normal = pen, n
			end
		end
	end
	if normal then
		if not workspace:Raycast(root.Position, normal * (deepest + 3.2), solidParams) then
			root.CFrame += normal * deepest
		end
		local v = root.AssemblyLinearVelocity
		local along = v:Dot(normal)
		local want = math.max(dolphinVelocity:Dot(normal), 0) + 4
		if along < want then
			root.AssemblyLinearVelocity = v + normal * (want - along)
		end
	end
end

local function puff(at, color, count, size, up)
	local attachment = Instance.new("Attachment")
	attachment.WorldPosition = at
	attachment.Parent = terrain
	local emitter = Instance.new("ParticleEmitter")
	emitter.Texture = "rbxasset://textures/particles/smoke_main.dds"
	emitter.Color = ColorSequence.new(color)
	emitter.LightEmission = 0.2
	emitter.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, size * 0.4), NumberSequenceKeypoint.new(1, size) })
	emitter.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.2), NumberSequenceKeypoint.new(1, 1) })
	emitter.Lifetime = NumberRange.new(0.6, 1.2)
	emitter.Speed = NumberRange.new(up * 0.6, up)
	emitter.SpreadAngle = Vector2.new(25, 25)
	emitter.EmissionDirection = Enum.NormalId.Top
	emitter.Acceleration = Vector3.new(0, -up * 0.8, 0)
	emitter.Drag = 1
	emitter.Enabled = false
	emitter.Parent = attachment
	emitter:Emit(count)
	Debris:AddItem(attachment, 2)
end

-- ============================================================================================
-- WATER EFFECTS (2026-11-21, the walrus's "fresh splash" look: thin white jets, a white core thrown up, fine drops, foam
-- on the water, mist, ripple rings - built-in textures, no images): one set of particle emitters for this dolphin, moved
-- to where each splash is wanted and emitted there. Only within HFX_RANGE of the camera.
-- ============================================================================================
local HFX_RANGE = 160
local HFX = {}
do
	local function make(name, props)
		local att = Instance.new("Attachment")
		att.Name = "DolphinFx_" .. name
		local e = Instance.new("ParticleEmitter")
		e.Enabled = false
		for k, v in pairs(props) do
			e[k] = v
		end
		e.Parent = att
		att.Parent = workspace.Terrain
		return { att = att, e = e, size = props.Size }
	end
	local NS, NK = NumberSequence.new, NumberSequenceKeypoint.new
	local SMOKE = "rbxasset://textures/particles/smoke_main.dds"
	-- jets: thin white streaks shooting up and out (drawn along their flight)
	HFX.jet = make("Jet", {
		Texture = SMOKE,
		Color = ColorSequence.new(Color3.fromRGB(240, 247, 252)),
		LightEmission = 0.15,
		Orientation = Enum.ParticleOrientation.VelocityParallel,
		Squash = NS(-2),
		Size = NS({ NK(0, 0.38), NK(1, 0.16) }),
		Transparency = NS({ NK(0, 0), NK(0.7, 0.15), NK(1, 1) }),
		Lifetime = NumberRange.new(0.45, 0.8),
		SpreadAngle = Vector2.new(38, 38),
		Acceleration = Vector3.new(0, -60, 0),
		Drag = 0.3,
	})
	-- fine droplets: small round specks flung out
	HFX.drop = make("Drop", {
		Texture = SMOKE,
		Color = ColorSequence.new(Color3.fromRGB(255, 255, 255)),
		LightEmission = 0.15,
		Size = NS({ NK(0, 0.16), NK(1, 0.1) }),
		Transparency = NS({ NK(0, 0), NK(0.8, 0.2), NK(1, 1) }),
		Lifetime = NumberRange.new(0.6, 1.1),
		SpreadAngle = Vector2.new(60, 60),
		Acceleration = Vector3.new(0, -50, 0),
		Drag = 0.4,
	})
	-- the core: dense white water thrown up in a column that collapses back
	HFX.sheet = make("Sheet", {
		Texture = SMOKE,
		Color = ColorSequence.new(Color3.fromRGB(255, 255, 255)),
		LightEmission = 0.05,
		Size = NS({ NK(0, 1.4), NK(0.4, 2.8), NK(1, 3.6) }),
		Transparency = NS({ NK(0, 0), NK(0.6, 0.1), NK(1, 1) }),
		Lifetime = NumberRange.new(0.75, 1.05),
		SpreadAngle = Vector2.new(18, 18),
		Acceleration = Vector3.new(0, -36, 0),
		Drag = 0.2,
		Rotation = NumberRange.new(0, 360),
		RotSpeed = NumberRange.new(-40, 40),
	})
	-- foam: a white patch lying on the water, spreading and thinning out
	HFX.foam = make("Foam", {
		Texture = SMOKE,
		Color = ColorSequence.new(Color3.fromRGB(245, 250, 252)),
		LightEmission = 0.1,
		Orientation = Enum.ParticleOrientation.VelocityPerpendicular,
		Size = NS({ NK(0, 3), NK(1, 10) }),
		Transparency = NS({ NK(0, 0.15), NK(0.5, 0.45), NK(1, 1) }),
		Lifetime = NumberRange.new(1.4, 2),
		Speed = NumberRange.new(0.01),
		SpreadAngle = Vector2.new(0, 0),
		Rotation = NumberRange.new(0, 360),
	})
	-- mist: a soft cloud that hangs a moment
	HFX.mist = make("Mist", {
		Texture = SMOKE,
		Color = ColorSequence.new(Color3.fromRGB(235, 242, 247)),
		LightEmission = 0,
		Size = NS({ NK(0, 2), NK(1, 5.5) }),
		Transparency = NS({ NK(0, 0.6), NK(0.5, 0.8), NK(1, 1) }),
		Lifetime = NumberRange.new(1, 1.6),
		SpreadAngle = Vector2.new(70, 70),
		Acceleration = Vector3.new(0, -1, 0),
		Drag = 2.5,
		Rotation = NumberRange.new(0, 360),
		RotSpeed = NumberRange.new(-30, 30),
	})
	-- ripple rings: flat on the water, spreading out and fading
	HFX.ring = make("Ring", {
		Texture = "rbxasset://textures/particles/explosion01_shockwave_main.dds",
		-- (the shockwave texture is drawn for glow blending - black is see-through - so it's fully light-emitting, in a
		-- soft blue-grey so it shows as a pale ring on the water, not a glow)
		Color = ColorSequence.new(Color3.fromRGB(125, 145, 160)),
		LightEmission = 1,
		Orientation = Enum.ParticleOrientation.VelocityPerpendicular,
		Size = NS({ NK(0, 1.2), NK(1, 8) }),
		Transparency = NS({ NK(0, 0.15), NK(0.55, 0.55), NK(1, 1) }),
		Lifetime = NumberRange.new(1.4, 2.0),
		Speed = NumberRange.new(0.01),
		SpreadAngle = Vector2.new(0, 0),
		Rotation = NumberRange.new(0, 360),
	})
	-- drips running off a wet hide
	HFX.drip = make("Drip", {
		Texture = SMOKE,
		Color = ColorSequence.new(Color3.fromRGB(235, 245, 252)),
		LightEmission = 0.1,
		Size = NS({ NK(0, 0.14), NK(1, 0.09) }),
		Transparency = NS({ NK(0, 0.1), NK(1, 0.9) }),
		Lifetime = NumberRange.new(0.35, 0.6),
		Speed = NumberRange.new(0, 1),
		EmissionDirection = Enum.NormalId.Bottom,
		SpreadAngle = Vector2.new(15, 15),
		Acceleration = Vector3.new(0, -40, 0),
	})
	local function scaled(seq, k)
		local kp = {}
		for _, p in ipairs(seq.Keypoints) do
			table.insert(kp, NumberSequenceKeypoint.new(p.Time, p.Value * k, p.Envelope * k))
		end
		return NumberSequence.new(kp)
	end
	-- emit n particles of a kind at a spot (scale: size; speed: min, max; dir: the way they're thrown, default up)
	function HFX.emit(kind, at, n, scale, smin, smax, dir)
		local f = HFX[kind]
		local cam = workspace.CurrentCamera
		if not f or n <= 0 or (cam and (cam.CFrame.Position - at).Magnitude > HFX_RANGE) then
			return
		end
		f.att.WorldCFrame = dir and CFrame.lookAt(at, at + dir) * CFrame.Angles(-math.pi / 2, 0, 0) or CFrame.new(at)
		f.e.Size = scale and scale ~= 1 and scaled(f.size, scale) or f.size
		if smin then
			f.e.Speed = NumberRange.new(smin, smax or smin)
		end
		f.e:Emit(math.floor(n + 0.5))
	end
end
local function pickWander()
	for _ = 1, 15 do
		local angle = rng:NextNumber(0, math.pi * 2)
		local dist = rng:NextNumber(15, WANDER_RADIUS)
		local p = home + Vector3.new(math.cos(angle) * dist, rng:NextNumber(-6, 1), math.sin(angle) * dist)
		if p.Y <= SWIM_TOP and isSwimmable(p) and isSwimmable((p + position) / 2) and not workspace:Raycast(position, p - position, solidParams) then
			wallHits = 0
			return p
		end
	end
	wallHits = 0
	return home
end

local function findFriend()
	local best, bestDist = nil, DETECT_RANGE
	for _, player in ipairs(Players:GetPlayers()) do
		local character = player.Character
		local root = character and character:FindFirstChild("HumanoidRootPart")
		local humanoid = character and character:FindFirstChildOfClass("Humanoid")
		if root and humanoid and humanoid.Health > 0 then
			local d = (root.Position - position).Magnitude
			if d < bestDist then
				best, bestDist = root, d
			end
		end
	end
	return best, bestDist
end

local function setState(newState)
	state = newState
	stateTime = 0
end

-- ---- sounds: a few ready Sound objects on the dolphin (loaded at the start, reused - they play on the exact frame)
local snd = { pool = {}, voice = { untilT = 0 }, hitSeen = model:GetAttribute("AttackUntil"), nextWhistle = rng:NextNumber(10, 40) }
do
	local preload = {}
	for kind, list in pairs(DOLPHIN_SOUNDS) do
		snd.pool[kind] = {}
		local range = DOLPHIN_SOUND_RANGE[kind] or 50
		for _, e in ipairs(list) do
			if e.id and e.id ~= "rbxassetid://0" then
				local att = Instance.new("Attachment")
				att.Name = "Sound_" .. kind
				att.Parent = body
				local so = Instance.new("Sound")
				so.SoundId = e.id
				so.RollOffMode = Enum.RollOffMode.LinearSquare
				so.RollOffMinDistance = math.min(14, range * 0.25)
				so.RollOffMaxDistance = range
				so.Parent = att
				table.insert(snd.pool[kind], { snd = so, att = att, e = e, busyUntil = 0 })
				table.insert(preload, so)
			end
		end
	end
	task.spawn(function()
		pcall(function()
			game:GetService("ContentProvider"):PreloadAsync(preload)
		end)
	end)
end
function snd.play(kind, volMul, at)
	local list = snd.pool[kind]
	if not list or #list == 0 then
		return
	end
	-- (one buzz per wind-up run: it can wind up again and again)
	if kind == "buzz" then
		if clock < (snd.buzzUntil or 0) then
			return
		end
		snd.buzzUntil = clock + 2
	end
	local where = at or (position + moveDir * 3)
	local cam = workspace.CurrentCamera
	if cam and (cam.CFrame.Position - where).Magnitude > (DOLPHIN_SOUND_RANGE[kind] or 50) then
		return
	end
	local prio = DOLPHIN_VOICE[kind]
	local v = snd.voice
	-- (cutting in over its own voice: the old one is gone in 0.06 s and the new one starts right after it)
	local wait = 0
	if prio and clock < v.untilT + 0.1 then
		if v.snd and prio > (DOLPHIN_VOICE[v.kind] or 0) then
			local old, oldP = v.snd, v.p
			if oldP then
				oldP.token = (oldP.token or 0) + 1
				oldP.busyUntil = clock
			end
			game:GetService("TweenService"):Create(old, TweenInfo.new(0.06, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Volume = 0 }):Play()
			task.delay(0.06, function()
				if not oldP or oldP.busyUntil <= clock then
					old:Stop()
				end
			end)
			wait = 0.06
		else
			return
		end
	end
	local free = {}
	for _, p in ipairs(list) do
		if clock >= p.busyUntil and p.snd.IsLoaded then
			table.insert(free, p)
		end
	end
	local p = free[rng:NextInteger(1, math.max(1, #free))]
	if not p then
		return
	end
	local e, so = p.e, p.snd
	p.att.WorldPosition = where
	so.Volume = math.min(10, (e.vol or 1) * (volMul or 1) * 0.5)
	so.PlaybackSpeed = (e.rate or 1) * rng:NextNumber(0.93, 1.07)
	local length = ((e.stop or 1) - (e.start or 0)) / so.PlaybackSpeed
	p.busyUntil = clock + wait + length
	p.token = (p.token or 0) + 1
	local token = p.token
	so.TimePosition = e.start or 0
	if wait > 0 then
		local volume = so.Volume
		so.Volume = 0
		task.delay(wait, function()
			if p.token == token then
				so.Volume = volume
				so.TimePosition = e.start or 0
				so:Play()
			end
		end)
	else
		so:Play()
	end
	if prio then
		v.snd, v.p, v.kind, v.untilT = so, p, kind, clock + wait + length
	end
	-- (a short fade at the end of the sound - no hard cut)
	local fadeT = math.min(0.3, length * 0.3)
	task.delay(wait + length - fadeT, function()
		if p.token == token then
			game:GetService("TweenService"):Create(so, TweenInfo.new(fadeT, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { Volume = 0 }):Play()
		end
	end)
	task.delay(wait + length, function()
		if p.token == token then
			so:Stop()
		end
	end)
end
-- ---- the effects: a splash leaping out and a bigger one coming back down, a slap of the tail bolting, a burst of
-- spray from the blowhole, water streaming off it in the air, a ring as its nose breaks the surface or goes under, spray
-- off its nose and rings spreading behind it speeding along the top
snd.fxQ = {}
snd.nextWake, snd.nextRing, snd.nextDrip = 0, 0, 0
function snd.splashAt(at, k, dir)
	HFX.emit("foam", Vector3.new(at.X, at.Y + 0.08, at.Z), 3 + 3 * k, 0.8 + 0.5 * k)
	HFX.emit("ring", Vector3.new(at.X, at.Y + 0.06, at.Z), 1, 1.1 + 0.7 * k)
	HFX.emit("sheet", at + Vector3.new(0, 0.3, 0), 14 + 30 * k, 0.8 + 0.5 * k, 9 + 6 * k, 14 + 12 * k)
	HFX.emit("jet", at + Vector3.new(0, 0.4, 0), 35 + 100 * k, 1 + 0.3 * k, 13 + 7 * k, 22 + 16 * k, dir)
	HFX.emit("drop", at + Vector3.new(0, 0.4, 0), 30 + 80 * k, 1.2, 7 + 3 * k, 16 + 13 * k)
	HFX.emit("mist", at + Vector3.new(0, 1.1, 0), 3 + 5 * k, 0.9 + 0.4 * k, 2, 6)
	table.insert(snd.fxQ, { t = clock + 0.3, at = at, ring = 0.8 + 0.5 * k })
end
function snd.blowAt(at)
	HFX.emit("drop", at + Vector3.new(0, 0.4, 0), 16, 0.9, 8, 13)
	HFX.emit("jet", at + Vector3.new(0, 0.4, 0), 10, 0.6, 7, 11)
	HFX.emit("mist", at + Vector3.new(0, 1, 0), 4, 0.8, 3, 6)
	HFX.emit("foam", Vector3.new(at.X, surfaceY + 0.08, at.Z), 1, 0.45)
	HFX.emit("ring", Vector3.new(at.X, surfaceY + 0.06, at.Z), 1, 0.9)
end
function snd.fx()
	for i = #snd.fxQ, 1, -1 do
		local q = snd.fxQ[i]
		if clock >= q.t then
			table.remove(snd.fxQ, i)
			HFX.emit("ring", Vector3.new(q.at.X, q.at.Y + 0.06, q.at.Z), 1, q.ring)
		end
	end
	if airborne then
		-- (in the air: water streaming off its body and flukes)
		if clock >= snd.nextDrip then
			snd.nextDrip = clock + 0.05
			HFX.emit("drip", body.CFrame:PointToWorldSpace(Vector3.new(rng:NextNumber(-0.6, 0.6), rng:NextNumber(-0.8, 0.2), rng:NextNumber(-4.5, 4.5))), 3, 1.8)
		end
		snd.wasUnder = nil
		return
	end
	local nose = body.CFrame:PointToWorldSpace(NOSE_LOCAL)
	local noseUnder = nose.Y < surfaceY - 0.3
	local nearTop = position.Y > SWIM_TOP - 1.5
	-- (its nose breaking the surface, or going back under: a ring and a few drops)
	if snd.wasUnder ~= nil and noseUnder ~= snd.wasUnder and nearTop then
		HFX.emit("ring", Vector3.new(nose.X, surfaceY + 0.06, nose.Z), 1, 1)
		HFX.emit("drop", Vector3.new(nose.X, surfaceY + 0.2, nose.Z), 8, 0.8, 4, 8)
		HFX.emit("foam", Vector3.new(nose.X, surfaceY + 0.08, nose.Z), 1, 0.4)
	end
	snd.wasUnder = noseUnder
	if not nearTop then
		return
	end
	local flat = Vector3.new(moveDir.X, 0, moveDir.Z)
	flat = flat.Magnitude > 0.01 and flat.Unit or Vector3.new(0, 0, -1)
	local bow = Vector3.new(nose.X, surfaceY, nose.Z)
	if speed > 10 then
		-- racing along the top (bow riding, darting, charging): spray off its nose, rings behind
		if clock >= snd.nextWake then
			snd.nextWake = clock + 0.12
			HFX.emit("drop", bow + Vector3.new(0, 0.2, 0), 6, 0.9, 7, 12, (flat * 0.7 + Vector3.yAxis).Unit)
			HFX.emit("jet", bow + Vector3.new(0, 0.2, 0), 5, 0.8, 9, 14, (flat * 0.6 + Vector3.yAxis).Unit)
			HFX.emit("mist", bow + Vector3.new(0, 0.3, 0), 1, 0.6, 1, 2)
			HFX.emit("foam", bow + Vector3.new(0, 0.08, 0), 1, 0.35)
		end
		if clock >= snd.nextRing then
			snd.nextRing = clock + 0.3
			HFX.emit("ring", bow + Vector3.new(0, 0.06, 0), 1, 0.7)
		end
	elseif speed > 1.5 then
		-- cruising at the top: a small bow wave, rings spreading behind
		if clock >= snd.nextWake then
			snd.nextWake = clock + 0.5
			HFX.emit("mist", bow + Vector3.new(0, 0.2, 0), 1, 0.5, 1, 1.5)
			HFX.emit("drop", bow + Vector3.new(0, 0.2, 0), 2, 0.7, 2, 4)
		end
		if clock >= snd.nextRing then
			snd.nextRing = clock + math.max(0.45, 1.1 - speed * 0.08)
			HFX.emit("ring", bow + Vector3.new(0, 0.06, 0), 1, 0.65)
		end
	end
end
-- once a frame: the squeal when hit; a whistle now and then swimming on its own
function snd.update()
	snd.fx()
	local hb = model:GetAttribute("AttackUntil")
	if hb ~= snd.hitSeen then
		if typeof(hb) == "number" and (typeof(snd.hitSeen) ~= "number" or hb > snd.hitSeen) then
			snd.play("hurt")
		end
		snd.hitSeen = hb
	end
	if state == "cruise" and not airborne and clock >= snd.nextWhistle then
		snd.nextWhistle = clock + rng:NextNumber(25, 60)
		snd.play("whistle", 0.85)
	end
end

body.CanCollide = false
body.CanTouch = false
target = pickWander()

-- ============================================================================================
-- THE OTHER DOLPHINS (2026-11-21, user: "make them collide with each other so they don't join when they're curious
-- following me"): each dolphin's body is a capsule along its spine (POD.FRONT ahead of the centre to POD.BACK behind,
-- POD.RADIUS thick - the BODY_SPHERES). It steers away from another dolphin's body that comes within POD.STEER studs,
-- and if the two bodies still touch it is pushed out (half each - the other dolphin pushes itself the other half), so
-- they can't swim through each other. Each dolphin tags its model on this client so the others can find it.
-- ============================================================================================
local POD = { FRONT = 5.2, BACK = 4.7, RADIUS = 1.4, STEER = 7, list = {}, nextScan = 0 }
game:GetService("CollectionService"):AddTag(model, "DolphinBody")
-- the closest points of two segments (a0-a1, b0-b1): the distance between them and the direction from b to a
function POD.gap(a0, a1, b0, b1)
	local d1, d2, r = a1 - a0, b1 - b0, a0 - b0
	local aa, ee, ff = d1:Dot(d1), d2:Dot(d2), d2:Dot(r)
	local sA, tB
	local c = d1:Dot(r)
	local bb = d1:Dot(d2)
	local den = aa * ee - bb * bb
	sA = den > 1e-6 and math.clamp((bb * ff - c * ee) / den, 0, 1) or 0
	tB = (bb * sA + ff) / ee
	if tB < 0 then
		tB = 0
		sA = math.clamp(-c / aa, 0, 1)
	elseif tB > 1 then
		tB = 1
		sA = math.clamp((bb - c) / aa, 0, 1)
	end
	local pa, pb = a0 + d1 * sA, b0 + d2 * tB
	local v = pa - pb
	return v.Magnitude, v
end
-- the nearest other dolphin body: its gap to mine and the way out from it
function POD.nearest()
	if clock >= POD.nextScan then
		POD.nextScan = clock + 1
		POD.list = {}
		for _, m in ipairs(game:GetService("CollectionService"):GetTagged("DolphinBody")) do
			local ob = m ~= model and m:FindFirstChild("Dolphin")
			if ob and ob:IsA("BasePart") then
				table.insert(POD.list, ob)
			end
		end
	end
	local best, bestV = math.huge, nil
	local a0, a1 = position + moveDir * POD.FRONT, position - moveDir * POD.BACK
	for _, ob in ipairs(POD.list) do
		if ob.Parent and (ob.Position - position).Magnitude < POD.FRONT + POD.BACK + POD.STEER then
			local cf = ob.CFrame
			local d, v = POD.gap(a0, a1, cf.Position + cf.LookVector * POD.FRONT, cf.Position - cf.LookVector * POD.BACK)
			if d < best then
				best, bestV = d, v
			end
		end
	end
	return best, bestV
end
-- steer away from another dolphin's body coming close (stronger the closer it is)
function POD.steer(dir)
	if not dir or airborne then
		return dir
	end
	local d, v = POD.nearest()
	if not v or d > POD.STEER then
		return dir
	end
	local away = v.Magnitude > 0.01 and v.Unit or moveDir:Cross(Vector3.yAxis)
	local k = (POD.STEER - d) / POD.STEER
	local out = dir + Vector3.new(away.X, away.Y * 0.4, away.Z) * k * 1.6
	return out.Magnitude > 0.01 and out.Unit or dir
end
-- the bodies touching: pushed out (half each)
function POD.separate(dt)
	if airborne then
		return
	end
	local d, v = POD.nearest()
	local touch = POD.RADIUS * 2 + 0.2
	if not v or d >= touch then
		return
	end
	local away = v.Magnitude > 0.01 and v.Unit or moveDir:Cross(Vector3.yAxis)
	local push = away * math.min((touch - d) * 0.5, 12 * dt + (touch - d) * 0.25)
	if isWater(position + push) and isWater(position + moveDir * POD.FRONT + push) then
		position += push
	end
end

RunService.PreRender:Connect(function(dt)
	dt = math.min(dt, 0.1)
	clock += dt
	stateTime += dt
	refreshFilter(dt)

	local aggroRoot = nil
	local aggroId = model:GetAttribute("AttackTarget")
	local aggroUntil = model:GetAttribute("AttackUntil")
	local mood = model:GetAttribute("Mood")
	if typeof(aggroId) == "number" and typeof(aggroUntil) == "number" and workspace:GetServerTimeNow() < aggroUntil then
		local attacker = Players:GetPlayerByUserId(aggroId)
		local character = attacker and attacker.Character
		local humanoid = character and character:FindFirstChildOfClass("Humanoid")
		local root = character and character:FindFirstChild("HumanoidRootPart")
		if root and humanoid and humanoid.Health > 0 and flatFromHome(root.Position) <= territoryRange() + (state == "attack" and 12 or 0) then
			aggroRoot = root
		end
	end
	local wantState = aggroRoot and (mood == "Flee" and "spooked" or "attack") or nil
	if wantState and state ~= wantState and not airborne then
		friend = nil
		lastFriendPos = nil
		breathing = false
		recoilLeft = 0
		strikePhase = "approach"
		strikeTime = 0
		if wantState == "spooked" then
			tailSnapLeft = 0.6
			if position.Y > SWIM_TOP - 3 then
				snd.splashAt(Vector3.new(position.X, surfaceY, position.Z) - moveDir * 5, 0.9)
				snd.play("splash", 0.85, Vector3.new(position.X, surfaceY, position.Z) - moveDir * 5)
			end
		end
		setState(wantState)
	elseif not wantState and (state == "attack" or state == "spooked") then
		boredLeft = state == "spooked" and rng:NextNumber(25, 40) or rng:NextNumber(8, 15)
		setState("cruise")
		target = pickWander()
	end

	if friend and (not friend.Parent or (friend.Position - position).Magnitude > DETECT_RANGE * 1.4) then
		friend = nil
		lastFriendPos = nil
		if state == "curious" or state == "bowride" then
			setState("cruise")
			target = pickWander()
		end
	end

	if not friend and boredLeft <= 0 and not airborne and state ~= "attack" and state ~= "spooked" then
		local candidate = findFriend()
		if candidate then
			if rng:NextNumber() < INTEREST_CHANCE then
				friend = candidate
				friendVelocity = Vector3.zero
				interestLeft = rng:NextNumber(20, 40)
				orbitSide = rng:NextNumber() < 0.5 and -1 or 1
				setState("curious")
				snd.play("clicks")
			else
				boredLeft = rng:NextNumber(10, 20)
			end
		end
	end
	boredLeft -= dt

	if friend then
		local p = friend.Position
		if lastFriendPos then
			friendVelocity = friendVelocity:Lerp((p - lastFriendPos) / math.max(dt, 1e-3), math.min(1, dt * 6))
		end
		lastFriendPos = p
		interestLeft -= dt
		if interestLeft <= 0 and not airborne then
			friend = nil
			lastFriendPos = nil
			boredLeft = rng:NextNumber(15, 30)
			setState("cruise")
			target = pickWander()
		end
	end

	local desiredSpeed = CRUISE_SPEED
	local desiredDir = nil
	local turnRate = 1.4
	local wantInspect = 0
	local accelSharp = nil
	local goalReach = math.huge
	coilTarget = 0
	headPitchTarget = 0
	headShakeTarget = 0
	strokeBoost = 0
	jawHold = 0

	if airborne then
		verticalVelocity -= GRAVITY * dt
		local horizontal = Vector3.new(moveDir.X, 0, moveDir.Z)
		horizontal = horizontal.Magnitude > 0.01 and horizontal.Unit or Vector3.new(0, 0, -1)
		if speed > 0.5 and workspace:Raycast(position, horizontal * (NOSE_LEN + speed * dt + 0.5), solidParams) then
			speed = 0.5
		end
		local vel = horizontal * speed + Vector3.new(0, verticalVelocity, 0)
		position += vel * dt
		moveDir = vel.Unit
		if position.Y < surfaceY - 0.5 and verticalVelocity < 0 then
			airborne = false
			if not isWater(Vector3.new(position.X, surfaceY - 2, position.Z)) then
				position = leapFrom
			end
			snd.splashAt(Vector3.new(position.X, surfaceY, position.Z), 1.3)
			snd.play("splash", 1, Vector3.new(position.X, surfaceY, position.Z))
			speed = math.max(CRUISE_SPEED, speed * 0.6)
			setState(friend and "curious" or "cruise")
		end
	else
		if friend and state ~= "leap" then
			local friendWater = waterPointNear(friend.Position)
			local flatVel = Vector3.new(friendVelocity.X, 0, friendVelocity.Z)
			local toMe = position - friend.Position
			local closing = toMe.Magnitude > 0.1 and -friendVelocity:Dot(toMe.Unit) or 0
			if dartLeft <= 0 and toMe.Magnitude < 12 and closing > 14 then
				dartLeft = rng:NextNumber(1.5, 2.5)
			end
			if dartLeft > 0 then
				dartLeft -= dt
				desiredSpeed = DART_SPEED
				local away = Vector3.new(toMe.X, -2, toMe.Z)
				desiredDir = away.Magnitude > 0.01 and away.Unit or moveDir
				turnRate = 3.5
			elseif flatVel.Magnitude > 12 and friendWater and (friendWater - friend.Position).Magnitude < 6 then
				state = "bowride"
				local ahead = friendWater + flatVel.Unit * 7 + flatVel.Unit:Cross(Vector3.yAxis) * 3 * orbitSide
				local goal = waterPointNear(ahead) or friendWater
				local toGoal = goal - position
				desiredDir = toGoal.Magnitude > 0.5 and toGoal.Unit or flatVel.Unit
				desiredSpeed = math.clamp(flatVel.Magnitude + toGoal.Magnitude * 0.8, CRUISE_SPEED, DART_SPEED + 4)
				turnRate = 3
			elseif friendWater then
				state = "curious"
				local offset = Vector3.new(position.X - friendWater.X, 0, position.Z - friendWater.Z)
				local dist = offset.Magnitude
				if dist > ORBIT_RADIUS * 1.8 then
					local entry = friendWater + offset.Unit * ORBIT_RADIUS
					local toEntry = entry - position
					desiredDir = toEntry.Magnitude > 0.1 and toEntry.Unit or moveDir
					desiredSpeed = CURIOUS_SPEED
					turnRate = 1.8
				else
					local radial = dist > 0.1 and offset.Unit or Vector3.xAxis
					local tangent = Vector3.yAxis:Cross(radial) * orbitSide
					local correction = radial * math.clamp((ORBIT_RADIUS - dist) * 0.25, -1, 1)
					local depthFix = Vector3.new(0, math.clamp((friendWater.Y - position.Y) * 0.15, -0.4, 0.4), 0)
					desiredDir = (tangent + correction + depthFix).Unit
					desiredSpeed = CURIOUS_SPEED * 0.65
					turnRate = 2.2
					wantInspect = -orbitSide * 1.15
					if rng:NextNumber() < dt * 0.08 then
						orbitSide = -orbitSide
					end
				end
				nextLeap -= dt
				if nextLeap <= 0 and dist < ORBIT_RADIUS * 2.2 and position.Y > SWIM_TOP - 10 then
					local flat = Vector3.new(moveDir.X, 0, moveDir.Z)
					flat = flat.Magnitude > 0.01 and flat.Unit or Vector3.new(0, 0, -1)
					local under = Vector3.new(position.X, SWIM_TOP - 2, position.Z)
					local over = Vector3.new(position.X, surfaceY + 2, position.Z)
					local clear = isSwimmable(under + flat * 14)
						and isSwimmable(under + flat * 28)
						and not workspace:Raycast(position, flat * 32, solidParams)
						and not workspace:Raycast(over, flat * 32, solidParams)
					if clear then
						nextLeap = rng:NextNumber(10, 18)
						setState("leap")
					else
						nextLeap = rng:NextNumber(2, 4)
					end
				end
			else
				state = "cruise"
			end
		end

		if state == "spooked" and aggroRoot then
			local away = position - aggroRoot.Position
			away = Vector3.new(away.X, -0.15 * away.Magnitude, away.Z)
			desiredDir = away.Magnitude > 0.1 and away.Unit or moveDir
			desiredSpeed = DART_SPEED
			turnRate = 3.5
		end

		if state == "attack" and aggroRoot then
			strikeTime += dt
			local isTarget = Players.LocalPlayer ~= nil and Players.LocalPlayer.UserId == aggroId
			local side = moveDir:Cross(Vector3.yAxis)
			side = side.Magnitude > 0.01 and side.Unit or Vector3.xAxis
			local aim = Vector3.new(aggroRoot.Position.X, math.min(aggroRoot.Position.Y, surfaceY - 0.6), aggroRoot.Position.Z)
			local toAim = aim - position
			local flatToAim = Vector3.new(toAim.X, 0, toAim.Z)
			goalReach = toAim.Magnitude + 1
			local nose = body.CFrame:PointToWorldSpace(NOSE_LOCAL)
			local function goalFor(move)
				if move == "Tail" and flatToAim.Magnitude > 0.1 then
					local across = Vector3.yAxis:Cross(flatToAim.Unit) * strikeSide
					return aim + across * TAIL_PASS
				end
				return aim - (toAim.Magnitude > 0.1 and toAim.Unit or moveDir) * (NOSE_LOCAL.Magnitude - 0.5)
			end
			local function landStrike()
				if struck then
					return false
				end
				struck = true
				snd.play("strike")
				if isTarget and biteRemote then
					biteRemote:FireServer()
				end
				return true
			end
			local function beginRecoil()
				local flat = Vector3.new(moveDir.X, 0, moveDir.Z)
				flat = flat.Magnitude > 0.01 and flat.Unit or Vector3.new(0, 0, -1)
				local lift = workspace:Raycast(position, Vector3.new(0, -6, 0), solidParams) and 0.25 or -0.25
				recoilDir = (flat * 0.6 + side * strikeSide + Vector3.new(0, lift, 0)).Unit
				recoilLeft = rng:NextNumber(0.8, 1.2)
				strikePhase = "recoil"
				strikeTime = 0
			end

			if strikePhase == "recoil" then
				recoilLeft -= dt
				desiredDir = recoilDir
				desiredSpeed = RECOIL_SPEED
				turnRate = 2.5
				if recoilLeft <= 0 then
					strikePhase = "approach"
					strikeTime = 0
				end
			elseif strikePhase == "approach" then
				strikeMove = model:GetAttribute("NextMove") or "Ram"
				struck = false
				local toGoal = goalFor(strikeMove) - position
				desiredDir = toGoal.Magnitude > 0.1 and toGoal.Unit or moveDir
				desiredSpeed = CHASE_SPEED
				accelSharp = 4
				turnRate = 3.2
				local facing = toAim.Magnitude > 0.1 and moveDir:Dot(toAim.Unit) or 0
				if toAim.Magnitude < LUNGE_RANGE and facing > 0.75 then
					strikePhase = "windup"
					snd.play("buzz")
					strikeTime = 0
					strikeSide = side:Dot(toAim) > 0 and -1 or 1
				elseif strikeTime > 8 then
					beginRecoil()
				end
			elseif strikePhase == "windup" then
				local toGoal = goalFor(strikeMove) - position
				desiredDir = toGoal.Magnitude > 0.1 and toGoal.Unit or moveDir
				desiredSpeed = 6
				turnRate = 4.5
				coilTarget = 1
				headPitchTarget = -0.22
				if strikeMove == "Bite" then
					jawHold = 0.8
				end
				if strikeTime >= WINDUP_TIME then
					strikePhase = "lunge"
					strikeTime = 0
					speed = math.max(speed, 16)
				end
			elseif strikePhase == "lunge" then
				local toGoal = goalFor(strikeMove) - position
				desiredDir = toGoal.Magnitude > 0.1 and toGoal.Unit or moveDir
				desiredSpeed = LUNGE_SPEED
				accelSharp = 8
				turnRate = 3
				strokeBoost = 1
				if strikeMove == "Bite" then
					jawHold = 1
				end
				local character = aggroRoot.Parent
				if strikeMove == "Tail" then
					local passed = toAim:Dot(moveDir) < 0
					if passed or touchingCharacter(nose, NOSE_RADIUS, character) then
						strikePhase = "impact"
						strikeTime = 0
						tailSnapLeft = 0.5
					end
				elseif touchingCharacter(nose, NOSE_RADIUS, character) then
					strikePhase = "impact"
					strikeTime = 0
					landStrike()
					if strikeMove == "Bite" then
						jawHold = 0
						jawOpen = 0
					elseif strikeMove == "Ram" and isTarget then
						knock(moveDir * RAM_KNOCK + Vector3.new(0, 8, 0), 0.7)
					end
				end
				if strikePhase == "lunge" and strikeTime > LUNGE_MAX then
					beginRecoil()
				end
			elseif strikePhase == "impact" then
				local flat = Vector3.new(moveDir.X, 0, moveDir.Z)
				flat = flat.Magnitude > 0.01 and flat.Unit or Vector3.new(0, 0, -1)
				if strikeMove == "Ram" then
					desiredDir = moveDir
					desiredSpeed = 3
					headPitchTarget = strikeTime < 0.12 and 0.35 or 0
				elseif strikeMove == "Bite" then
					desiredDir = moveDir
					desiredSpeed = 4
					headShakeTarget = 1
				elseif strikeMove == "Tail" then
					desiredDir = flat
					desiredSpeed = 9
					wantInspect = strikeSide * 1.35
					if tailTip and touchingCharacter(tailTip.WorldPosition, FLUKE_RADIUS, aggroRoot.Parent) and landStrike() and isTarget then
						local away = aggroRoot.Position - position
						away = Vector3.new(away.X, 0, away.Z)
						away = away.Magnitude > 0.1 and away.Unit or side
						knock(away * TAIL_KNOCK + Vector3.new(0, 14, 0), 0.9)
					end
				end
				if strikeTime >= (IMPACT_TIME[strikeMove] or 0.3) then
					beginRecoil()
				end
			end
		end

		if state == "cruise" then
			local toTarget = target - position
			if toTarget.Magnitude < 4 then
				target = pickWander()
			end
			desiredDir = toTarget.Unit
			desiredSpeed = CRUISE_SPEED * (0.85 + 0.25 * math.sin(clock * 0.3))
			turnRate = 1
		end

		breathLeft -= dt
		if breathLeft <= 0 and state ~= "leap" and state ~= "attack" and state ~= "spooked" and dartLeft <= 0 then
			breathing = true
		end
		if breathing then
			local flat = Vector3.new(moveDir.X, 0, moveDir.Z)
			flat = flat.Magnitude > 0.01 and flat.Unit or Vector3.new(0, 0, -1)
			desiredDir = (flat + Vector3.new(0, 0.45, 0)).Unit
			turnRate = math.max(turnRate, 1.5)
			if position.Y >= surfaceY - 1.2 then
				snd.play("blow", 1, position + body.CFrame:VectorToWorldSpace(blowholeOffset))
				snd.blowAt(position + body.CFrame:VectorToWorldSpace(blowholeOffset))
				breathing = false
				breathLeft = rng:NextNumber(20, 40)
				diveLeft = 1.2
			end
		elseif diveLeft > 0 then
			diveLeft -= dt
			local flat = Vector3.new(moveDir.X, 0, moveDir.Z)
			flat = flat.Magnitude > 0.01 and flat.Unit or Vector3.new(0, 0, -1)
			desiredDir = (flat + Vector3.new(0, -0.35, 0)).Unit
			turnRate = math.max(turnRate, 1.5)
		end
		if avoidLeft > 0 then
			avoidLeft -= dt
			desiredDir = avoidDir
			turnRate = 2.5
		end

		if state == "leap" then
			local flat = Vector3.new(moveDir.X, 0, moveDir.Z)
			flat = flat.Magnitude > 0.01 and flat.Unit or Vector3.new(0, 0, -1)
			desiredDir = (flat + Vector3.new(0, 1, 0)).Unit
			desiredSpeed = LEAP_SPEED
			turnRate = 2.5
			if position.Y >= surfaceY - 0.6 and moveDir.Y > 0.25 then
				airborne = true
				leapFrom = Vector3.new(position.X, SWIM_TOP - 1, position.Z)
				speed = LEAP_SPEED * 0.75
				verticalVelocity = LEAP_SPEED * 0.85
				do
					-- (leaping out: water thrown up and forward with it)
					local fl = Vector3.new(moveDir.X, 0, moveDir.Z)
					fl = fl.Magnitude > 0.01 and fl.Unit or Vector3.new(0, 0, -1)
					snd.splashAt(Vector3.new(position.X, surfaceY, position.Z), 0.7, (fl * 0.5 + Vector3.yAxis).Unit)
				end
				snd.play("splash", 0.6, Vector3.new(position.X, surfaceY, position.Z))
				if friend then
					snd.play("chatter")
				end
			elseif stateTime > 4 then
				setState(friend and "curious" or "cruise")
			end
		end

		desiredDir = POD.steer(desiredDir)
		if friend and desiredDir then
			local away = position - friend.Position
			local gap = away.Magnitude
			if gap < PERSONAL_SPACE and gap > 0.01 then
				desiredDir = (desiredDir + away.Unit * (PERSONAL_SPACE - gap) * 0.5).Unit
				turnRate = math.max(turnRate, 2.5)
			end
		end

		if desiredDir then
			local maxUp = (state == "leap" or breathing) and 0.9 or 0.5
			desiredDir = Vector3.new(desiredDir.X, math.clamp(desiredDir.Y, -0.5, maxUp), desiredDir.Z).Unit
			local before = moveDir
			moveDir = rotateToward(moveDir, desiredDir, turnRate * dt)
			local turn = Vector3.new(before.X, 0, before.Z):Cross(Vector3.new(moveDir.X, 0, moveDir.Z)).Y / math.max(dt, 1e-3)
			turnSmooth = damp(turnSmooth, turn, 5, dt)
			roll = damp(roll, math.clamp(turnSmooth * 0.35, -0.6, 0.6), 4, dt)
		else
			turnSmooth = damp(turnSmooth, 0, 5, dt)
		end

		local burst = state == "leap" or state == "bowride" or state == "attack" or state == "spooked" or dartLeft > 0
		if burst then
			gliding = false
			strokeTarget = 1.3
			speed = damp(speed, desiredSpeed, accelSharp or (state == "leap" and 3 or 2), dt)
		else
			if gliding then
				strokeTarget = 0.05
				if speed < desiredSpeed * 0.85 then
					gliding = false
					strokesLeft = rng:NextInteger(2, 4)
				end
			else
				strokeTarget = 1
				if strokesLeft <= 0 and speed >= desiredSpeed * 1.05 then
					gliding = true
				end
			end
			local drag = 0.25 + 0.2 * strokeAmp
			speed += (strokeAmp * 0.45 * desiredSpeed * 1.2 - drag * speed) * dt
		end
		strokeAmp = damp(strokeAmp, strokeTarget, 3, dt)

		local flatDir = Vector3.new(moveDir.X, 0, moveDir.Z)
		flatDir = flatDir.Magnitude > 0.01 and flatDir.Unit or Vector3.new(0, 0, -1)
		local function steerOff(normal, seconds)
			local slide = moveDir - normal * moveDir:Dot(normal)
			local dir = (slide.Magnitude > 0.2 and slide.Unit or Vector3.zero) + normal * 0.8
			avoidDir = dir.Magnitude > 0.01 and dir.Unit or normal
			avoidLeft = seconds
		end
		local function turnHome()
			local back = home - position
			back = Vector3.new(back.X, 0, back.Z)
			avoidDir = back.Magnitude > 0.1 and back.Unit or -flatDir
			avoidLeft = 1.2
			target = pickWander()
		end

		checkTimer -= dt
		if checkTimer <= 0 and state ~= "leap" then
			checkTimer = 0.1
			local reach = math.min(NOSE_LEN + math.max(4, speed * 0.5), goalReach)
			local wall = workspace:Raycast(position, moveDir * reach, solidParams)
			if wall then
				steerOff(wall.Normal, 0.5)
				if state == "cruise" then
					wallHits += 1
					if wallHits >= 6 then
						target = pickWander()
					end
				end
			elseif avoidLeft <= 0 then
				local ahead = position + flatDir * reach
				if not isSwimmable(Vector3.new(ahead.X, math.min(ahead.Y, SWIM_TOP), ahead.Z)) then
					turnHome()
					if state == "curious" and friend then
						orbitSide = -orbitSide
					end
				end
			end
		end

		local step = speed * dt
		local allowed = step
		local blockNormal = nil
		local noseHit = workspace:Raycast(position, moveDir * (NOSE_LEN + step + 0.4), solidParams)
		if noseHit then
			allowed = math.min(allowed, noseHit.Distance - NOSE_LEN - 0.4)
			blockNormal = noseHit.Normal
		end
		local bodyHit = workspace:Spherecast(position, BODY_CLEAR, moveDir * (step + 0.3), solidParams)
		if bodyHit and bodyHit.Distance - 0.3 < allowed then
			allowed = bodyHit.Distance - 0.3
			blockNormal = bodyHit.Normal
		end
		if allowed < step then
			allowed = math.max(allowed, -2 * dt)
			speed = math.min(speed, 4)
			if blockNormal and avoidLeft <= 0.2 then
				steerOff(blockNormal, 0.6)
			end
		end

		local nextPosition = position + moveDir * allowed
		local top = (state == "leap" or breathing) and surfaceY or SWIM_TOP
		if nextPosition.Y > top then
			nextPosition = Vector3.new(nextPosition.X, top, nextPosition.Z)
			if not breathing and state ~= "leap" and moveDir.Y > 0 then
				moveDir = rotateToward(moveDir, flatDir, 2 * dt)
			end
		end
		local floorHit = workspace:Raycast(nextPosition + Vector3.new(0, 1, 0), Vector3.new(0, -(FLOOR_CLEAR + 4), 0), solidParams)
		if floorHit then
			local minY = floorHit.Position.Y + FLOOR_CLEAR
			if nextPosition.Y < minY then
				nextPosition = Vector3.new(nextPosition.X, math.min(minY, nextPosition.Y + 20 * dt), nextPosition.Z)
				if moveDir.Y < 0 then
					moveDir = rotateToward(moveDir, flatDir, 4 * dt)
				end
			end
		end

		local nosePoint = nextPosition + moveDir * NOSE_LEN
		local inWater = isWater(Vector3.new(nextPosition.X, math.min(nextPosition.Y, surfaceY - 1), nextPosition.Z))
			and isWater(Vector3.new(nosePoint.X, math.min(nosePoint.Y, surfaceY - 1), nosePoint.Z))
			and (floorHit ~= nil or isWater(nextPosition - Vector3.new(0, MARGIN, 0)))
		local leaving = false
		if inWater then
			local nextFlat = flatFromHome(nextPosition)
			leaving = nextFlat > territoryRange() and nextFlat > flatFromHome(position)
		end
		if inWater and not leaving then
			position = nextPosition
		else
			speed = damp(speed, 1, 4, dt)
			if avoidLeft <= 0 then
				turnHome()
			end
		end
	end

	POD.separate(dt)
	inspectRoll = damp(inspectRoll, airborne and 0 or wantInspect, state == "attack" and 8 or 2, dt)
	coil = damp(coil, coilTarget, 8, dt)
	headPitch = damp(headPitch, headPitchTarget, 14, dt)
	headShake = damp(headShake, headShakeTarget, 10, dt)

	if airborne then
		strokeAmp = damp(strokeAmp, 0, 4, dt)
	end
	local snap = 0
	if tailSnapLeft > 0 then
		tailSnapLeft -= dt
		snap = math.sin(math.clamp(tailSnapLeft / 0.5, 0, 1) * math.pi)
	end
	local cycleBefore = math.floor(strokePhase / (math.pi * 2))
	strokePhase += dt * math.pi * 2 * (0.9 + speed * 0.07) * (1 + snap * 2)
	if math.floor(strokePhase / (math.pi * 2)) > cycleBefore and not gliding then
		strokesLeft -= 1
	end
	local strength = strokeAmp * (0.9 + math.min(speed / DART_SPEED, 1) * 0.4) + snap * 1.6 + strokeBoost * 0.5
	local arch = airborne and math.clamp(-verticalVelocity / LEAP_SPEED, -1, 1) * 0.04 or 0
	local bend = math.clamp(turnSmooth * 0.045, -0.06, 0.06)
	for _, info in ipairs(spine) do
		local angle = info.straighten + math.sin(strokePhase - info.phase) * info.amount * strength + arch - coil * info.amount * 1.8
		info.bone.Transform = CFrame.fromAxisAngle(info.axis, angle) * CFrame.fromAxisAngle(info.yaw, bend * info.bendWeight)
	end
	for _, info in ipairs(front) do
		info.bone.Transform = CFrame.fromAxisAngle(info.axis, -math.sin(strokePhase - info.phase) * info.amount * strength)
	end
	if head then
		head.Transform = CFrame.fromAxisAngle(headAxis, 0.12 + headPitch) * CFrame.fromAxisAngle(headYaw, bend * 0.8 + headShake * math.sin(clock * 35) * 0.22)
	end
	for _, info in ipairs(fins) do
		local angle = math.sin(clock * 1.7) * 0.06 + roll * 0.4 * info.side
		info.bone.Transform = CFrame.fromAxisAngle(info.axis, angle)
	end

	chatterLeft -= dt
	if friend and chatterLeft <= 0 then
		chatterLeft = rng:NextNumber(4, 9)
		do
			local r = rng:NextNumber()
			snd.play(r < 0.45 and "whistle" or (r < 0.75 and "chatter" or "clicks"))
		end
		jawOpen = 1
	end
	jawOpen = damp(jawOpen, 0, 2.5, dt)
	if jawHold > 0 then
		jawOpen = math.max(jawOpen, jawHold)
	end
	if jaw then
		jaw.Transform = CFrame.fromAxisAngle(jawAxis, -0.35 * math.clamp(jawOpen, 0, 1) * (0.6 + 0.4 * math.sin(clock * 18)))
	end

	local forward = moveDir
	if math.abs(forward.Y) > 0.97 then
		forward = Vector3.new(forward.X + 0.01, math.sign(forward.Y) * 0.97, forward.Z).Unit
	end
	local bob = airborne and 0 or math.sin(clock * 0.6) * 0.08
	body.CFrame = CFrame.lookAt(position, position + forward) * CFrame.Angles(0, 0, roll + inspectRoll) + Vector3.new(0, bob, 0)

	snd.update()
	pushPlayer(airborne and Vector3.zero or moveDir * speed)
end)
