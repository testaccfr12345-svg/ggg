local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local Debris = game:GetService("Debris")
local SoundService = game:GetService("SoundService")

local player = Players.LocalPlayer
local camera = workspace.CurrentCamera
local remote = ReplicatedStorage:WaitForChild("GunRemote")
local Motion = require(ReplicatedStorage:WaitForChild("GunMotion")) -- springs, hand paths, breathing, sway, arms

local CFG = {
	RPM = 600,
	Mag = 30,
	Reserve = 500,
	Spread = 0.6,
	SpreadPerShot = 0.35,
	SpreadMax = 3.5,
	SpreadMove = 0.7,
	SpreadAir = 3,
	SpreadRecover = 5,
	Range = 1000,
	Fov = 80,
	Skin = Color3.fromRGB(234, 184, 146),
	Flash = { "rbxassetid://129601674159879", "rbxassetid://100601335369827", "rbxassetid://78303964923788", "rbxassetid://106897958959119", "rbxassetid://121086473214481" },
	FlashSide = { "rbxassetid://105351628561684", "rbxassetid://73008001060642", "rbxassetid://71064639702569", "rbxassetid://131209131786921" },
	Glow = "rbxassetid://78615440676567",
	Spark = "rbxassetid://115254309039535",
	Smoke = "rbxassetid://115713613702198",
	Sounds = { Shot = { "rbxassetid://92548218332516", 1.5 }, Tail = { "rbxassetid://128307833126881", 0.15 }, MagOut = { "rbxassetid://79353004725229", 0.8 }, MagIn = { "rbxassetid://89348317732309", 0.9 } },
}

local S = { cam = Motion.vec(), vk = Motion.vec(), vkApplied = nil, shake = CFrame.new(), bob = 0, bobA = 0, equipped = false, firing = false, reloading = false, ammo = CFG.Mag, reserve = CFG.Reserve, lastShot = 0, heat = 0, smokeAlive = 0, blow = nil, reloadStart = 0, tailToken = 0, played = {}, burst = 0, lastBurst = 0, drift = 0, holsterAt = nil, drawAt = -10, boltAt = -1 }

local vm = ReplicatedStorage:WaitForChild("AKM_Viewmodel"):Clone()
vm.Name = "ViewModel"
for _, d in ipairs(vm:GetDescendants()) do
	if d:IsA("AnimationController") or d.Name == "ReviewLight" then d:Destroy() end
end
local saves = vm:FindFirstChild("AnimSaves")
if saves then saves.Parent = nil end
local root = vm:WaitForChild("HumanoidRootPart")
local handle = vm:WaitForChild("Gun")
local muzzle = handle:WaitForChild("Muzzle")
local muzzleTip = handle:WaitForChild("MuzzleTip")
local motors = { Gun = root:WaitForChild("Gun"), Mag = handle:WaitForChild("Mag"), LeftArm = handle:WaitForChild("LeftArm"), RightArm = handle:WaitForChild("RightArm") }
root.Anchored = true

local function emitter(texture)
	local pe = Instance.new("ParticleEmitter")
	pe.Texture = texture
	pe.LightEmission = 1
	pe.LightInfluence = 0
	pe.Rate = 0
	pe.Speed = NumberRange.new(0)
	pe.Lifetime = NumberRange.new(0.04)
	pe.Rotation = NumberRange.new(0, 360)
	pe.LockedToPart = true
	pe.Parent = muzzle
	return pe
end
local core = emitter(CFG.Flash[1])
local glow = emitter(CFG.Glow)
glow.Lifetime = NumberRange.new(0.06)
glow.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.35), NumberSequenceKeypoint.new(1, 1) })
local sparks = emitter(CFG.Spark)
sparks.LockedToPart = false
sparks.Speed = NumberRange.new(14, 26)
sparks.Lifetime = NumberRange.new(0.05, 0.11)
sparks.SpreadAngle = Vector2.new(22, 22)
sparks.Drag = 8
sparks.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.045), NumberSequenceKeypoint.new(1, 0.01) })
sparks.EmissionDirection = Enum.NormalId.Front
local side = Instance.new("Beam")
side.Attachment0 = muzzle
side.Attachment1 = muzzleTip
side.FaceCamera = true
side.LightInfluence = 0
side.LightEmission = 1
side.Segments = 1
side.TextureMode = Enum.TextureMode.Stretch
side.Transparency = NumberSequence.new(0)
side.Enabled = false
side.Parent = handle
local light = Instance.new("PointLight")
light.Color = Color3.fromRGB(255, 180, 90)
light.Range = 12
light.Brightness = 0
light.Shadows = false
light.Parent = muzzle
local barrel = Instance.new("ParticleEmitter")
barrel.Texture = CFG.Smoke
barrel.Color = ColorSequence.new(Color3.fromRGB(205, 206, 210))
barrel.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.15, 0.76), NumberSequenceKeypoint.new(0.6, 0.87), NumberSequenceKeypoint.new(1, 1) })
barrel.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.025), NumberSequenceKeypoint.new(0.5, 0.1), NumberSequenceKeypoint.new(1, 0.2) })
barrel.Lifetime = NumberRange.new(0.6, 0.9)
barrel.Speed = NumberRange.new(0.12, 0.25)
barrel.SpreadAngle = Vector2.new(4, 4)
barrel.Acceleration = Vector3.new(0, 0.5, 0)
barrel.Drag = 2
barrel.Rotation = NumberRange.new(0, 360)
barrel.RotSpeed = NumberRange.new(-15, 15)
barrel.LightInfluence = 0.6
barrel.LightEmission = 0
barrel.EmissionDirection = Enum.NormalId.Top
barrel.Rate = 0
barrel.LockedToPart = true
barrel.Parent = muzzle
local puff = Instance.new("ParticleEmitter")
puff.Texture = CFG.Smoke
puff.Color = ColorSequence.new(Color3.fromRGB(205, 206, 210))
puff.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.02), NumberSequenceKeypoint.new(1, 0.16) })
puff.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.15, 0.8), NumberSequenceKeypoint.new(1, 1) })
puff.Lifetime = NumberRange.new(0.7)
puff.Speed = NumberRange.new(0.12, 0.25)
puff.Acceleration = Vector3.new(0, 0.5, 0)
puff.Rotation = NumberRange.new(0, 360)
puff.LightEmission = 0
puff.LightInfluence = 0.6
puff.Rate = 0
puff.LockedToPart = true
puff.Parent = muzzle

local sounds = {}
for name, d in pairs(CFG.Sounds) do
	local s = Instance.new("Sound")
	s.Name = "AK_" .. name
	s.SoundId = d[1]
	s.Volume = d[2]
	s.Parent = SoundService
	sounds[name] = s
end
local SFX = {
	DryPistol = "rbxassetid://112461196875781",
	DryRifle = "rbxassetid://79215911493437",
	AKMagOut = "rbxassetid://79353004725229",
	AKMagIn = "rbxassetid://89348317732309",
	PistolMagOut = "rbxassetid://124552343108788",
	PistolMagIn = "rbxassetid://116536605285934",
	SlideRelease = "rbxassetid://127004958396188",
	MagFloor = "rbxassetid://83449917197051",
	ShellFloor = "rbxassetid://72854491055619",
	BoltPull = "rbxassetid://125672379880361",
	BoltRelease = "rbxassetid://83017477788592",
}
local function sfx(id, parent, vol, pitch)
	local s = Instance.new("Sound")
	s.SoundId = id
	s.Volume = vol or 0.5
	s.PlaybackSpeed = pitch or 1
	s.RollOffMinDistance = 3
	s.RollOffMaxDistance = 45
	s.Parent = parent or SoundService
	s:Play()
	Debris:AddItem(s, 3)
end
local function landSound(part, id, vol)
	local done = false
	part.CanTouch = true
	part.Touched:Connect(function(hit)
		if done or not part.Parent then return end
		local ch = player.Character
		if ch and hit:IsDescendantOf(ch) then return end
		if hit.Name == "Casing" then return end
		done = true
		sfx(id, part, vol, 0.92 + math.random() * 0.16)
	end)
end
S.bloom, S.clickAt = 0, 0
local dry = Instance.new("Sound")
dry.SoundId = SFX.DryRifle
dry.Volume = 0.6
dry.Parent = SoundService
local function dryClick()
	if os.clock() - S.clickAt < 0.25 then return end
	S.clickAt = os.clock()
	dry.PlaybackSpeed = 0.95 + math.random() * 0.1
	dry.TimePosition = 0
	dry:Play()
end

local casings = {}
local casingTpl = ReplicatedStorage:FindFirstChild("GunFX") and ReplicatedStorage.GunFX:FindFirstChild("Casing762")
local function eject(at, right, up, back)
	local c
	if casingTpl then
		c = casingTpl:Clone()
	else
		c = Instance.new("Part")
		c.Size = Vector3.new(0.046, 0.046, 0.16)
		c.Color = Color3.fromRGB(196, 158, 72)
		c.Material = Enum.Material.Metal
	end
	c.Name = "Casing"
	c.Anchored = false
	c.CanCollide = false
	c.CanQuery = false
	c.CanTouch = false
	c.CastShadow = false
	c.CFrame = CFrame.lookAt(at, at + back) -- base toward the back, mouth toward the muzzle, like it sat in the chamber
	local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
	local base = root and root.AssemblyLinearVelocity or Vector3.zero
	c.AssemblyLinearVelocity = base + right * (12 + math.random() * 4) + up * (9 + math.random() * 3) + back * (2 + math.random() * 1.5)
	c.AssemblyAngularVelocity = up * (18 + math.random() * 10) + right * ((math.random() - 0.5) * 12)
	c.Parent = workspace
	casings[c] = os.clock()
end
RunService.Heartbeat:Connect(function()
	local now = os.clock()
	for c, born in casings do
		local _, onScreen = camera:WorldToViewportPoint(c.Position)
		if not onScreen or now - born > 1.2 or not c.Parent then
			casings[c] = nil
			c:Destroy()
		end
	end
end)

local magVis = motors.Mag.Part1
local function setMagHidden(hidden)
	if magVis then
		magVis.LocalTransparencyModifier = hidden and 1 or 0
		for _, d in ipairs(magVis:GetDescendants()) do
			if d:IsA("BasePart") then d.LocalTransparencyModifier = hidden and 1 or 0 end
		end
	end
end
local function dropMag()
	if not magVis then return end
	local m = magVis:Clone()
	for _, d in ipairs(m:GetDescendants()) do
		if d:IsA("JointInstance") or d:IsA("Constraint") or d:IsA("Attachment") then d:Destroy() end
	end
	m.Anchored = false
	m.CanCollide = true
	m.CanQuery = false
	m.CanTouch = true
	m.Massless = false
	m.LocalTransparencyModifier = 0
	m.CFrame = magVis.CFrame
	pcall(function()
		m.CollisionGroup = "GunDebris"
	end)
	m.Parent = workspace
	landSound(m, SFX.MagFloor, 0.7)
	local fwd = camera.CFrame.LookVector
	local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
	Motion.fall(m, (root and root.AssemblyLinearVelocity or Vector3.zero) + Vector3.new(fwd.X, 0, fwd.Z) * -0.6 + Vector3.new(0, -1.8, 0), camera.CFrame.RightVector * 3.2)
	setMagHidden(true)
	task.delay(5, function()
		if m.Parent then
			TweenService:Create(m, TweenInfo.new(0.8, Enum.EasingStyle.Sine), { Transparency = 1 }):Play()
			task.delay(0.85, function() m:Destroy() end)
		end
	end)
end

local function play(name, pitch)
	local s = sounds[name]
	if not s then return end
	if name == "Shot" then
		local c = s:Clone()
		c.PlaybackSpeed = pitch or 1
		c.Parent = SoundService
		c:Play()
		Debris:AddItem(c, 2.3)
	else
		s.PlaybackSpeed = pitch or 1
		s.TimePosition = 0
		s:Play()
	end
end

local GUN_NAME = "AKM"
local function refreshAmmo()
	if not S.equipped then
		if player:GetAttribute("GunName") == GUN_NAME then
			player:SetAttribute("GunName", nil)
		end
		return
	end
	player:SetAttribute("GunName", GUN_NAME)
	player:SetAttribute("Ammo", S.ammo)
	player:SetAttribute("AmmoReserve", S.reserve)
	player:SetAttribute("AmmoMax", CFG.Mag)
end

local HOLD = CFrame.new(-0.2425,0.0635,0.0678,0.9988,-0.0328,-0.0366,0.0346,0.9983,0.0475,0.0350,-0.0487,0.9982)
local ARM_SCALE = 0.702
local LARM_SCALE = 0.50
local lArm, rArm = motors.LeftArm.Part1, motors.RightArm.Part1
local RLEN = rArm.Size.Y
lArm.Size *= LARM_SCALE
rArm.Size *= ARM_SCALE
for _, a in ipairs({ lArm, rArm }) do
	a.Color = CFG.Skin
	a.Material = Enum.Material.SmoothPlastic
	local m = a:FindFirstChildOfClass("SpecialMesh") or Instance.new("SpecialMesh")
	m.MeshType = Enum.MeshType.FileMesh
	m.MeshId = "rbxasset://fonts/leftarm.mesh"
	m.Scale = a.Size * Vector3.new(1, 0.5, 1)
	m.Parent = a
end

-- ===== rig facts. gun space = inside the invisible "Gun" part, view space = in front of the camera =====
local V3, ZERO, deg = Vector3.new, Vector3.zero, Motion.deg
local GC0, GC0_INV = motors.Gun.C0, motors.Gun.C0:Inverse()
local MC0, MC0_INV = motors.Mag.C0, motors.Mag.C0:Inverse()
local LC0_INV, RC0_INV = motors.LeftArm.C0:Inverse(), motors.RightArm.C0:Inverse()
local PIVOT = V3(0.42, -0.72, -0.5) -- the gun turns around this point (grip / shoulder)
local ROLLP = V3(0.29, -0.54, -0.36)
local TILT = CFrame.new(ROLLP) * CFrame.Angles(math.rad(-1), math.rad(-5), 0) * CFrame.Angles(0, 0, math.rad(-5)) * CFrame.new(-ROLLP)
local L_HALF, R_HALF = lArm.Size.Y / 2 - 0.07, rArm.Size.Y / 2
local L_ARM = CFrame.new(-0.1916, -0.4165, -0.6440, 0.9288, 0.2885, 0.2324, -0.3586, 0.5424, 0.7598, 0.0931, -0.7890, 0.6072) -- left arm on the handguard (gun space)
local R_ARM = motors.RightArm.C0 * CFrame.new(0, (RLEN - rArm.Size.Y) / 2, 0)
local L_HAND, R_HAND = L_ARM * V3(0, L_HALF, 0), R_ARM * V3(0, R_HALF, 0)
local GUN_REST = TILT * HOLD * GC0 -- the gun at the hold (view space)
local L_REST, R_REST = GUN_REST * L_ARM, GUN_REST * R_ARM
local L_SHOULDER, R_SHOULDER = V3(-0.219, -1.403, -0.272), R_REST * V3(0, -R_HALF, 0)
local L_LOW = V3(-0.24, -1.45, -0.95) -- left hand below the picture (view space)
local HOLDS = { -- TEMP hold test
	A = { d = V3(0.0300, 0.0200, -0.1500), r = V3(2.0000, 2.0000, 0.0000), el = V3(-0.9000, -1.6000, -0.3000) },
	B = { d = V3(-0.0500, 0.0800, -0.0600), r = V3(-2.0000, -2.0000, 5.0000), el = V3(-0.9500, -1.6000, -0.3000) },
}
local PIVOT0, TILT0, L_ARM0, L_SHOULDER0 = PIVOT, TILT, L_ARM, L_SHOULDER
local function useHold(name)
	local h = HOLDS[name]
	PIVOT, TILT, L_ARM, L_SHOULDER = PIVOT0, TILT0, L_ARM0, L_SHOULDER0
	if h then
		PIVOT = PIVOT0 + h.d
		TILT = CFrame.new(PIVOT) * CFrame.Angles(math.rad(h.r.X), math.rad(h.r.Y), math.rad(h.r.Z)) * CFrame.new(-PIVOT0) * TILT0
		local G = TILT * HOLD * GC0
		local hand = G * (L_ARM0 * V3(0, L_HALF, 0))
		local dir = (hand - h.el).Unit
		local x = G:VectorToWorldSpace(L_ARM0.RightVector)
		x = (x - dir * x:Dot(dir)).Unit
		L_ARM = G:Inverse() * CFrame.fromMatrix(hand - dir * L_HALF, x, dir)
		L_SHOULDER = h.el
	end
	GUN_REST = TILT * HOLD * GC0
	L_REST, R_REST = GUN_REST * L_ARM, GUN_REST * R_ARM
	R_SHOULDER = R_REST * V3(0, -R_HALF, 0)
end
local boltWeld = vm:WaitForChild("P5"):FindFirstChildOfClass("Weld") -- bolt carrier with the charging handle
local BOLT_C0 = boltWeld.C0
local BOLT_BACK = 0.3

-- ===== magazine change =====
-- One person, two hands: the left hand always moves first, the gun answers a moment later, every touch pushes the gun a little,
-- and while the left hand is away the right arm alone holds a heavy rifle (it sinks and wanders).
local RELOAD = { length = 2.550, refill = 1.700, magOut = 0.460, magIn = 1.680 }
local NEW_MAG = 0.85
local GRAB = V3(-0.085, -0.235, -0.473) -- left hand on the magazine (gun space)
local GRAB_M = MC0_INV * GRAB
local PATH = {}
do
	-- left hand while it is not carrying a magazine (gun space)
	PATH.reach = Motion.path({
		{ 0, L_HAND }, { 0.06, L_HAND + V3(-0.030, -0.018, 0.045) }, { 0.15, V3(-0.112, -0.168, -0.800) }, { 0.225, V3(-0.098, -0.250, -0.515) }, { 0.265, GRAB, "hit" }, { 0.33, GRAB + V3(0, 0.004, -0.002), "rest" },
	})
	-- the magazine: way out of the well and tilt around its own middle
	PATH.magP = Motion.path({
		{ 0.33, ZERO }, { 0.39, V3(0, -0.012, -0.020) }, { 0.45, V3(0, -0.038, -0.062) }, { 0.51, V3(0, -0.062, -0.082) }, { 0.60, V3(-0.004, -0.165, -0.108) }, { 0.71, V3(-0.052, -0.540, -0.145) }, { 0.86, V3(-0.160, -0.965, -0.080), "rest" },
		{ 1.00, V3(-0.150, -0.990, -0.062) }, { 1.13, V3(-0.146, -0.955, -0.045) }, { 1.27, V3(-0.088, -0.600, -0.064) }, { 1.38, V3(-0.030, -0.262, -0.101) }, { 1.46, V3(0.012, -0.152, -0.117) }, { 1.535, V3(-0.002, -0.104, -0.106) },
		{ 1.595, V3(0, -0.087, -0.096), "hit" }, { 1.64, V3(0, -0.074, -0.076) }, { 1.68, ZERO, "hit" },
	})
	PATH.magR = Motion.path({
		{ 0.33, 0 }, { 0.39, 4 }, { 0.45, 12.5 }, { 0.51, 14.5 }, { 0.60, 17 }, { 0.71, 24 }, { 0.86, 34, "rest" },
		{ 1.00, 35 }, { 1.13, 31 }, { 1.27, 26 }, { 1.38, 21.5 }, { 1.46, 18.5 }, { 1.535, 17.6 }, { 1.595, 17, "hit" }, { 1.64, 13.5 }, { 1.68, 0, "hit" },
	})
	-- after the click: palm stays on it, a short pull to check it holds, then back to the handguard
	PATH.back = Motion.path({
		{ 1.68, GRAB }, { 1.73, GRAB + V3(0, 0.010, 0.004) }, { 1.80, GRAB + V3(0, -0.014, -0.005) }, { 1.86, GRAB + V3(0, -0.004, 0), "rest" },
		{ 1.92, V3(-0.112, -0.262, -0.520) }, { 2.01, V3(-0.134, -0.172, -0.830) }, { 2.10, V3(-0.042, -0.078, -1.110) }, { 2.155, L_HAND, "hit" },
	})
	-- the gun: move (view axes) and turn (degrees around the grip)
	PATH.gunP = Motion.path({
		{ 0, ZERO }, { 0.075, V3(0.004, -0.016, 0.002) }, { 0.25, V3(-0.018, 0.042, 0.024) }, { 0.34, V3(-0.022, 0.040, 0.022) }, { 0.42, V3(-0.021, 0.029, 0.014) }, { 0.52, V3(-0.017, 0.057, 0.034) }, { 0.66, V3(-0.022, 0.044, 0.030) },
		{ 0.96, V3(-0.009, 0.028, 0.040) }, { 1.20, V3(-0.024, 0.052, 0.026) }, { 1.40, V3(-0.031, 0.036, 0.038) }, { 1.53, V3(-0.026, 0.040, 0.034) }, { 1.61, V3(-0.023, 0.029, 0.028) }, { 1.69, V3(-0.028, 0.049, 0.036) }, { 1.78, V3(-0.025, 0.034, 0.030) }, { 1.87, V3(-0.024, 0.041, 0.026) },
		{ 1.95, V3(-0.019, 0.033, -0.008) }, { 2.08, V3(-0.007, 0.008, -0.084) }, { 2.14, V3(-0.001, -0.006, -0.076) }, { 2.25, V3(0.003, -0.018, 0.017) }, { 2.36, V3(-0.001, 0.006, -0.007) }, { 2.47, V3(0, -0.001, 0.002) }, { 2.55, ZERO },
	})
	PATH.gunR = Motion.path({
		{ 0, ZERO }, { 0.07, V3(-1.9, -0.3, 0.5) }, { 0.165, V3(1.2, 0.9, -4.6) }, { 0.28, V3(4.5, 2.7, -11.2) }, { 0.36, V3(3.2, 3.0, -9.6) }, { 0.43, V3(1.6, 2.9, -8.6) }, { 0.53, V3(6.2, 1.9, -11.2) }, { 0.67, V3(4.2, 1.8, -9.6) },
		{ 0.96, V3(2.0, 0.4, -7.0) }, { 1.19, V3(5.2, 3.0, -11.0) }, { 1.40, V3(5.4, 3.7, -12.6) }, { 1.53, V3(4.5, 3.0, -10.8) }, { 1.62, V3(3.3, 2.6, -10.2) }, { 1.70, V3(5.9, 3.1, -10.6) }, { 1.78, V3(3.7, 2.5, -9.6) }, { 1.88, V3(4.5, 2.7, -10.1) },
		{ 2.01, V3(2.6, 1.7, -6.4) }, { 2.12, V3(0.5, 0.5, -1.6) }, { 2.24, V3(-1.5, -0.6, 2.0) }, { 2.36, V3(0.8, 0.25, -0.8) }, { 2.47, V3(-0.3, 0, 0.2) }, { 2.55, ZERO },
	})
	-- the head: leans in at once, follows the pull, looks down at the pouch, dips with the push (degrees: pitch, yaw, roll)
	PATH.head = Motion.path({
		{ 0, ZERO }, { 0.10, V3(-0.40, 0, -1.25) }, { 0.27, V3(-0.30, 0, -0.85) }, { 0.42, V3(-0.70, 0, -1.00) }, { 0.55, V3(-0.35, 0, -0.90) }, { 0.75, V3(-0.85, 0, -0.35) }, { 0.95, V3(-1.35, 0, 0.15) }, { 1.20, V3(-1.05, 0, -0.45) },
		{ 1.42, V3(-0.80, 0, -1.10) }, { 1.60, V3(-1.15, 0, -0.95) }, { 1.74, V3(-0.45, 0, -0.85) }, { 1.90, V3(-0.50, 0, -0.75) }, { 2.08, V3(-0.30, 0, -0.10) }, { 2.25, V3(0.16, 0, 0.30) }, { 2.45, ZERO },
	})
	PATH.touch = Motion.path({ { 0, 1 }, { 0.05, 0.9 }, { 0.14, 0.4 }, { 0.24, 1, "rest" }, { 0.47, 1, "rest" }, { 0.64, 0.1 }, { 0.80, 0, "rest" }, { 1.22, 0, "rest" }, { 1.48, 0.7 }, { 1.58, 1, "rest" }, { 1.88, 1, "rest" }, { 2.01, 0.5 }, { 2.14, 1, "rest" } }) -- 1 = the left hand rides on the gun, 0 = it belongs to the body
	PATH.help = Motion.path({ { 0, 1 }, { 0.09, 0.2 }, { 0.27, 0.65 }, { 0.44, 0.6 }, { 0.56, 0, "rest" }, { 1.44, 0, "rest" }, { 1.60, 0.55 }, { 1.70, 0.8 }, { 1.88, 0.5 }, { 1.98, 0.2 }, { 2.15, 1, "rest" } }) -- how much of the weight the left hand carries
end
local DRAW_T, HOLSTER_T, FIST_LEAD = 0.5, 0.24, 0.07
local draw = Motion.draw(V3(0.1, -0.72, 0.22), deg(-44, 10, -20))
local function drawing()
	return S.holsterAt ~= nil or os.clock() - (S.drawAt or -10) < DRAW_T * 0.8
end
-- the body behind the gun: breathing, lag, inertia / recoil / knocks from hands and magazines
local life = Motion.life({ seed = 3 })
local kick = Motion.kick({ posHz = 6.0, posZ = 0.70, rotHz = 3.1, rotZ = 0.50, armHz = 2.8, armZ = 0.70 }) -- the push lands after 2 frames, the muzzle is up after 4, both sink back at their own pace
local knock = Motion.kick({ posHz = 6.0, posZ = 0.42, rotHz = 5.4, rotZ = 0.42 })
local head = Motion.head() -- the camera leans with the work and feels the knocks
local gunP, gunR = Motion.vec(), Motion.vec()
local function wob(a) -- small random turn in degrees, so no two are the same
	return (math.random() - 0.5) * 2 * a
end
local function holsterDone()
	S.holsterAt = nil
	S.poseT = nil
	local ch = player.Character
	if not (ch and ch:FindFirstChildOfClass("Tool")) then
		player:SetAttribute("Holding", nil)
	end
end
local function reload()
	if S.reloading or S.ammo >= CFG.Mag or S.reserve <= 0 or not S.equipped or drawing() then return end
	if S.ammo > 0 and math.min(CFG.Mag, S.reserve) <= S.ammo - 1 then return end
	S.chambered = S.ammo > 0
	S.empty = S.ammo <= 0
	S.poseEmpty, S.poseT, S.reloadT = S.empty, nil, 0
	S.vary = V3(wob(1.3), wob(1.1), wob(2.0)) -- nobody holds it the same way twice
	S.reloading = true
	S.firing = false
	S.reloadStart = os.clock()
	S.played = {}
	S.magHidden = nil
	refreshAmmo()
end

local function hookHUD()
	local hud = player:WaitForChild("PlayerGui"):WaitForChild("HitHUD", 60)
	if not hud then return end
	hud:WaitForChild("FireDown").Event:Connect(function()
		if S.equipped then S.firing, S.tap = true, true end
	end)
	hud:WaitForChild("FireUp").Event:Connect(function()
		S.firing = false
	end)
	hud:WaitForChild("ReloadPressed").Event:Connect(function()
		if S.equipped then reload() end
	end)
end

local params = RaycastParams.new()
params.FilterType = Enum.RaycastFilterType.Exclude

local HOLE_ID = "rbxassetid://106772930517072"
local function hole(hit)
	local inst = hit.Instance
	if not inst or (inst:IsA("BasePart") and (inst.Transparency > 0.6 or inst.Size.Magnitude < 0.6)) then
		return
	end
	local folder = workspace:FindFirstChild("BulletHoles")
	if not folder then
		folder = Instance.new("Folder")
		folder.Name = "BulletHoles"
		folder.Parent = workspace
	end
	local kids = folder:GetChildren()
	if #kids >= 40 then
		local old = kids[1]
		old.Parent = nil
		old:Destroy()
	end
	local n = hit.Normal
	local up = math.abs(n.Y) > 0.95 and Vector3.xAxis or Vector3.yAxis
	local size = 0.26 + math.random() * 0.1
	local p = Instance.new("Part")
	p.Name = "Hole"
	p.Size = Vector3.new(size, size, 0.02)
	p.Transparency = 1
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.CastShadow = false
	p.Massless = true
	p.CFrame = CFrame.lookAt(hit.Position + n * 0.012, hit.Position + n * 2, up) * CFrame.Angles(0, 0, math.random() * math.pi * 2)
	local d = Instance.new("Decal")
	d.Texture = HOLE_ID
	d.Face = Enum.NormalId.Front
	local base
	if inst:IsA("Terrain") then
		local ok, c = pcall(function()
			return workspace.Terrain:GetMaterialColor(hit.Material)
		end)
		base = ok and c or Color3.fromRGB(130, 130, 125)
	else
		base = inst.Color
	end
	d.Color3 = base:Lerp(Color3.new(1, 1, 1), 0.45)
	d.Parent = p
	if inst:IsA("BasePart") and not inst.Anchored then
		p.Anchored = false
		local w = Instance.new("WeldConstraint")
		w.Part0 = p
		w.Part1 = inst
		w.Parent = p
	else
		p.Anchored = true
	end
	p.Parent = folder
	task.delay(60, function()
		if p.Parent then
			TweenService:Create(d, TweenInfo.new(1, Enum.EasingStyle.Sine), { Transparency = 1 }):Play()
			task.delay(1.05, function()
				p:Destroy()
			end)
		end
	end)
end
local function impact(pos, normal)
	local a = Instance.new("Attachment")
	a.WorldCFrame = CFrame.lookAt(pos, pos + normal)
	a.Parent = workspace.Terrain
	local pe = Instance.new("ParticleEmitter")
	pe.Texture = CFG.Spark
	pe.LightEmission = 1
	pe.Speed = NumberRange.new(6, 14)
	pe.Lifetime = NumberRange.new(0.06, 0.14)
	pe.SpreadAngle = Vector2.new(40, 40)
	pe.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.06), NumberSequenceKeypoint.new(1, 0.01) })
	pe.EmissionDirection = Enum.NormalId.Front
	pe.Rate = 0
	pe.Parent = a
	pe:Emit(6)
	local dust = Instance.new("ParticleEmitter")
	dust.Texture = CFG.Smoke
	dust.Color = ColorSequence.new(Color3.fromRGB(190, 186, 176))
	dust.Speed = NumberRange.new(0.6, 1.4)
	dust.Lifetime = NumberRange.new(0.4, 0.7)
	dust.SpreadAngle = Vector2.new(25, 25)
	dust.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.12), NumberSequenceKeypoint.new(1, 0.45) })
	dust.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.6), NumberSequenceKeypoint.new(1, 1) })
	dust.EmissionDirection = Enum.NormalId.Front
	dust.Rate = 0
	dust.Parent = a
	dust:Emit(3)
	Debris:AddItem(a, 1)
end


local function muzzleFlash()
	core.Texture = CFG.Flash[math.random(1, #CFG.Flash)]
	local s = 0.32 + math.random() * 0.22
	core.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, s), NumberSequenceKeypoint.new(1, s * 1.15) })
	core:Emit(1)
	if math.random() < 0.6 then
		core.Texture = CFG.Flash[math.random(1, #CFG.Flash)]
		core.Size = NumberSequence.new(s * (0.55 + math.random() * 0.3))
		core:Emit(1)
	end
	local g = 0.7 + math.random() * 0.3
	glow.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, g), NumberSequenceKeypoint.new(1, g * 1.3) })
	glow:Emit(1)
	sparks:Emit(math.random(0, 4))
	side.Texture = CFG.FlashSide[math.random(1, #CFG.FlashSide)]
	local w = 0.14 + math.random() * 0.1
	side.Width0 = w
	side.Width1 = w * (0.4 + math.random() * 0.4)
	muzzleTip.Position = muzzle.Position + Vector3.new(0, 0, -(0.3 + math.random() * 0.25))
	side.Enabled = math.random() > 0.15
	light.Brightness = 2 + math.random() * 1.5
	task.delay(1 / 40, function()
		side.Enabled = false
		light.Brightness = 0
	end)
end

local function scheduleTail()
	S.tailToken += 1
	local my = S.tailToken
	task.delay(60 / CFG.RPM + 0.03, function()
		if my == S.tailToken and not S.firing then
			play("Tail", 0.97 + math.random() * 0.06)
		end
	end)
end

local function shoot()
	S.ammo -= 1
	S.lastShot = os.clock()
	refreshAmmo()
	remote:FireServer("shot")
	local char = player.Character
	params.FilterDescendantsInstances = { char, vm }
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	local moving = hum and hum.MoveDirection.Magnitude > 0.1
	local air = hum and hum.FloorMaterial == Enum.Material.Air
	local spread = math.rad(CFG.Spread + S.bloom + (moving and CFG.SpreadMove or 0) + (air and CFG.SpreadAir or 0))
	S.bloom = math.min(S.bloom + CFG.SpreadPerShot, CFG.SpreadMax)
	local cf = camera.CFrame * CFrame.Angles((math.random() - 0.5) * spread, (math.random() - 0.5) * spread, 0)
	local dir = cf.LookVector * CFG.Range
	local hit = workspace:Raycast(cf.Position, dir, params)
	local endPos = hit and hit.Position or (cf.Position + dir)
	if hit then
		local model = hit.Instance:FindFirstAncestorOfClass("Model")
		local hum = model and model:FindFirstChildOfClass("Humanoid")
		if hum then
			remote:FireServer("hit", model, hit.Instance.Name == "Head" or hit.Instance.Name == "HeadHitbox", cf.Position, endPos, hit.Instance, hit.Normal)
		else
			impact(hit.Position, hit.Normal)
			hole(hit)
		end
	end
	play("Shot", 0.96 + math.random() * 0.08)
	muzzleFlash()
	puff:Emit(2)
	local bolt = handle:FindFirstChild("Bolt")
	local cam = camera.CFrame
	eject((bolt and bolt.WorldPosition or handle.Position) + cam.RightVector * 0.04, cam.RightVector, cam.UpVector, -cam.LookVector)
	S.burst = (os.clock() - S.lastBurst < 0.16) and math.min(S.burst + 1, 12) or 0
	S.lastBurst = os.clock()
	local first = S.burst == 0 and 1.25 or 1
	S.drift = math.clamp(S.drift + (math.random() - 0.45) * 0.5, -1, 1)
	S.boltAt = os.clock()
	kick:hit(V3(wob(0.0018), 0.0071, 0.0850), V3(0.083, S.drift * 0.019 + wob(0.0072), wob(0.0153)), V3(wob(0.0008), 0.0030, 0.0230)) -- same peaks as the tuned recoil
	head:shot(0, 0, wob(0.24))
	S.heat = math.min(S.heat + 1, 14)
	if os.clock() < S.smokeAlive then
		barrel.TimeScale = 5
		barrel.Acceleration = camera.CFrame.LookVector * 30 + Vector3.new(0, 3, 0)
		S.blow = os.clock() + 0.16
		S.smokeAlive = 0
	end
	S.cam.v += Vector3.new(math.rad(24.5 * (S.burst == 0 and 1.11 or 1)), math.rad(wob(6.7)), 0)
	S.vk.v += Vector3.new(18 * first, S.drift * 6.75 + (math.random() - 0.5) * 5.4, 0)
	camera.CFrame *= CFrame.Angles(math.rad(0.26 + S.burst * 0.0135), math.rad(S.drift * 0.15 + (math.random() - 0.5) * 0.13), 0)
	scheduleTail()
end

UserInputService.InputBegan:Connect(function(i, gp)
	if not S.equipped then return end
	if i.UserInputType == Enum.UserInputType.MouseButton1 and not gp then S.firing, S.tap = true, true end
	if i.KeyCode == Enum.KeyCode.R and not gp then reload() end
end)
UserInputService.InputEnded:Connect(function(i)
	if i.UserInputType == Enum.UserInputType.MouseButton1 then S.firing = false end
end)

local function bobAmp(v)
	if v <= 12 then
		return v / 12
	end
	return math.max(0.7, 1 - (v - 12) / 8 * 0.3)
end
local function stepRate(v)
	local st = v <= 6 and 1.4 * v / 6 or (v <= 12 and 1.4 + (v - 6) / 12 or 1.9 + (v - 12) * 0.1)
	return st * math.pi
end
local BOLT_AT = 1.900 -- empty gun: from here the hand goes from the new magazine straight to the bolt (BOLT times count from here)
local BOLT = { T = 1.050, pull = 0.335, release = 0.470, slam = 0.510 }
RELOAD.lengthEmpty = BOLT_AT + BOLT.T
-- TEMP tuner hooks (GunTuner): live hold + offsets on top of the baked reload. Remove with the GunTuner before release.
local TUNE = {
	hpos = Vector3.new(0.000, 0.000, 0.000), hrot = Vector3.new(0.000, 0.000, 0.000), -- whole gun on screen
	speed = 1,
}
TUNE.rl, TUNE.bolt = RELOAD, BOLT
TUNE.start = function()
	if S.ammo >= CFG.Mag then S.ammo = CFG.Mag - 1 end
	reload()
end
TUNE.trk = { gun = { }, gunR = { }, hand = { }, mag = { }, rhand = { } } -- BAKE: keys set in the tuner at a moment of the reload
local function offAt(track, t, len) -- TEMP tuner keys: smooth between keys, zero at the start and the end
	local pt, pv = 0, Vector3.zero
	for _, k in ipairs(track) do
		if t <= k[1] then
			local u = math.clamp((t - pt) / math.max(1e-4, k[1] - pt), 0, 1)
			return pv:Lerp(k[2], u * u * (3 - 2 * u))
		end
		pt, pv = k[1], k[2]
	end
	local u = math.clamp((t - pt) / math.max(1e-4, len - pt), 0, 1)
	return pv:Lerp(Vector3.zero, u * u * (3 - 2 * u))
end
TUNE.offAt = offAt
_G.AKTune = TUNE
local function reloadEvents(t)
	local function once(key, at)
		if t >= at and not S.played[key] then
			S.played[key] = true
			return true
		end
		return false
	end
	if once("grab", 0.265) then
		knock:hit(V3(0.004, 0.007, 0), deg(0.6, 0.3, 1.1))
		head:hit(0.12, 0, 0.10)
	end
	if once("out", RELOAD.magOut) then
		play("MagOut", 0.97 + math.random() * 0.06)
		knock:hit(V3(0, 0.006, 0.010), deg(1.4, wob(0.3), -1.8 + wob(0.4))) -- magazine rocks out: the hand twists the gun with it
		head:hit(0.30, 0, -0.20)
		dropMag()
		S.magHidden = true
	end
	if once("new", NEW_MAG) then
		S.magHidden = false
		setMagHidden(false)
	end
	if once("hook", 1.595) then
		knock:hit(V3(0.001, 0.007, 0.005), deg(0.8, -0.3, 0.6))
		head:hit(0.12, 0, 0.08)
	end
	if once("in", RELOAD.magIn) then
		play("MagIn", 0.97 + math.random() * 0.06)
		knock:hit(V3(-0.005, -0.007, 0.009), deg(1.7 + wob(0.3), 0.4, 1.4 + wob(0.4))) -- the click: grip goes down and back, front up, springs back in 0.1 s
		head:hit(0.45, 0, -0.30)
		head:shot(0.10, 0, 0.22)
	end
	if once("refill", RELOAD.refill) then
		local take = math.min(CFG.Mag, S.reserve)
		S.ammo = (S.chambered and 1 or 0) + take
		S.reserve -= take
	end
	if once("home", S.empty and BOLT_AT + 0.89 or 2.155) then
		knock:hit(V3(0.002, 0.006, 0.002), deg(0.6, 0, 0.6)) -- palm lands on the handguard
		head:hit(0.12, 0, 0.08)
	end
	if not S.empty then
		return
	end
	if once("bp", BOLT_AT + BOLT.pull) then
		sfx(SFX.BoltPull, nil, 0.8, 0.97 + math.random() * 0.06)
		head:hit(0.25, 0, -0.25)
	end
	if once("br", BOLT_AT + BOLT.release) then
		sfx(SFX.BoltRelease, nil, 0.85, 0.97 + math.random() * 0.06)
	end
	if once("bs", BOLT_AT + BOLT.slam) then
		knock:hit(V3(0.002, -0.005, -0.024), deg(-1.4, wob(0.4), -1.7 + wob(0.5))) -- the carrier slams shut and throws the gun forward
		head:hit(-0.38, 0, 0.22)
		head:shot(-0.18, 0, 0.55)
	end
end

local BOLT_P = handle:FindFirstChild("Bolt") and handle.Bolt.Position or V3(0.07, 0.145, -0.587)
do
	-- empty gun, from 1.86 on (same clock): the hand drops off the magazine, dives under the gun behind the magazine, hooks the
	-- charging handle on the far side, rips it back, lets it fly, and comes back the same way to the handguard
	local B = BOLT_AT
	local BP = BOLT_P + V3(0.170, -0.075, 0.070) -- hand block beside the gun, not inside it and never in front of the magazine
	PATH.bolt = Motion.path({
		{ 1.86, GRAB + V3(0, -0.004, 0) }, { 1.93, V3(-0.105, -0.360, -0.430) }, { 2.02, V3(0.040, -0.520, -0.270) }, { 2.11, V3(0.230, -0.360, -0.330) }, { B + 0.31, BP, "hit" }, { B + BOLT.pull, BP + V3(0, 0.004, 0.006), "rest" },
		{ B + 0.455, BP + V3(0, 0.002, 0.225), "hit" }, { B + 0.48, BP + V3(0.004, -0.004, 0.235) }, { B + 0.57, V3(0.200, -0.300, -0.250) }, { B + 0.66, V3(0.010, -0.480, -0.360) }, { B + 0.75, V3(-0.170, -0.300, -0.740) }, { B + 0.84, V3(-0.060, -0.090, -1.090) }, { B + 0.89, L_HAND, "hit" },
	})
	PATH.elbow = Motion.path({ { 1.86, ZERO }, { 2.06, V3(0.40, -0.10, 0.10) }, { B + 0.31, V3(0.62, -0.05, 0.16), "rest" }, { B + 0.48, V3(0.62, -0.05, 0.24), "rest" }, { B + 0.66, V3(0.30, -0.10, 0.08) }, { B + 0.89, ZERO, "rest" } }) -- the elbow swings under the gun with the hand
	PATH.carrier = Motion.path({ { 1.86, 0 }, { B + BOLT.pull, 0, "rest" }, { B + 0.455, 1, "hit" }, { B + BOLT.release, 1, "rest" }, { B + BOLT.slam, 0, "hit" } })
	PATH.gunP2 = Motion.path({
		{ 1.86, V3(-0.025, 0.041, 0.032) }, { 1.94, V3(-0.027, 0.036, 0.031) }, { 2.12, V3(-0.040, 0.064, 0.030) }, { B + BOLT.pull, V3(-0.044, 0.068, 0.020) }, { B + 0.44, V3(-0.038, 0.048, 0.060) }, { B + 0.53, V3(-0.040, 0.060, -0.010) },
		{ B + 0.64, V3(-0.032, 0.046, -0.034) }, { B + 0.80, V3(-0.010, 0.012, -0.086) }, { B + 0.87, V3(-0.002, -0.004, -0.078) }, { B + 0.98, V3(0.003, -0.018, 0.018) }, { B + 1.05, V3(0, 0.003, 0.002) },
	})
	PATH.gunR2 = Motion.path({
		{ 1.86, V3(4.3, 2.7, -9.9) }, { 1.94, V3(4.0, 2.9, -11.8) }, { 2.10, V3(6.6, 3.4, -26.0) }, { B + BOLT.pull, V3(7.6, 3.8, -28.5) }, { B + 0.44, V3(5.6, 2.8, -32.5) }, { B + 0.53, V3(6.8, 3.6, -27.0) },
		{ B + 0.66, V3(4.8, 2.7, -18.0) }, { B + 0.80, V3(1.6, 1.0, -5.5) }, { B + 0.97, V3(-1.6, -0.6, 2.2) }, { B + 1.05, V3(0.4, 0.1, -0.4) },
	})
	PATH.head2 = Motion.path({
		{ 1.86, V3(-0.50, 0, -0.78) }, { 2.04, V3(-0.75, -0.20, -1.30) }, { B + BOLT.pull, V3(-0.55, -0.45, -1.60) }, { B + 0.44, V3(-0.10, -0.60, -1.30) }, { B + 0.55, V3(-0.75, -0.35, -1.20) }, { B + 0.70, V3(-0.35, -0.10, -0.50) }, { B + 0.92, V3(0.16, 0, 0.30) }, { B + 1.05, ZERO },
	})
	PATH.touch2 = Motion.path({ { 1.86, 1 }, { 1.98, 0.4 }, { 2.14, 0.8 }, { B + 0.31, 1, "rest" }, { B + 0.48, 1, "rest" }, { B + 0.68, 0.4 }, { B + 0.88, 1, "rest" } })
	PATH.help2 = Motion.path({ { 1.86, 0.5 }, { 1.96, 0, "rest" }, { B + 0.31, 0.1 }, { B + 0.40, 0.35 }, { B + 0.50, 0, "rest" }, { B + 0.72, 0.1 }, { B + 0.89, 1, "rest" } })
end
local function magPose(t)
	return CFrame.new(MC0.Position + PATH.magP:at(t)) * MC0.Rotation * CFrame.Angles(math.rad(PATH.magR:at(t)), 0, 0)
end
-- everything the reload wants at time t: gun move, gun turn, left hand (gun space), magazine (gun space or nil), touch, help, head, bolt, elbow
local function reloadAt(t, empty)
	local hand, mag
	if t < 0.33 then
		hand = PATH.reach:at(t)
	elseif t < 1.68 then
		mag = magPose(t)
		hand = mag * GRAB_M
	elseif empty and t > 1.86 then
		return PATH.gunP2:at(t), PATH.gunR2:at(t), PATH.bolt:at(t), nil, PATH.touch2:at(t), PATH.help2:at(t), PATH.head2:at(t), PATH.carrier:at(t), PATH.elbow:at(t)
	else
		hand = PATH.back:at(t)
	end
	return PATH.gunP:at(t), PATH.gunR:at(t), hand, mag, PATH.touch:at(t), PATH.help:at(t), PATH.head:at(t), 0, ZERO
end

local lastBolt = 0
local function setBolt(b) -- 0 = closed, 1 = all the way back
	if math.abs(b - lastBolt) > 1e-3 then
		lastBolt = b
		boltWeld.C0 = BOLT_C0 * CFrame.new(0, 0, b * BOLT_BACK)
	end
end
local handover, magover = Motion.blend(3.6), Motion.blend(4.5)
local grip = Motion.glide(0) -- left hand: 0 = below the picture, 1 = on the gun

local function level() -- take the rest of the shake off the view, the aim stays where the player left it
	if not TUNE.viewCF then
		camera.CFrame *= S.shake:Inverse()
	end
	S.shake = CFrame.new()
	S.cam.p, S.cam.v = ZERO, ZERO
	S.vk.p, S.vk.v, S.vkApplied = ZERO, ZERO, nil
	head:reset()
end

RunService:BindToRenderStep("GunViewModel", Enum.RenderPriority.Camera.Value + 1, function(dt)
	if not S.equipped and not S.holsterAt then return end
	if _G.HoldPick and _G.HoldPick ~= S.holdName then
		S.holdName = _G.HoldPick
		useHold(S.holdName)
	end
	local ch = player.Character
	local hum = ch and ch:FindFirstChildOfClass("Humanoid")
	if not hum or hum.Health <= 0 then
		if vm.Parent then
			level()
			vm.Parent = nil
		end
		return
	end
	local now = os.clock()
	local holstered = S.holsterAt ~= nil and now - S.holsterAt >= HOLSTER_T
	if holstered or (not S.holsterAt and now < S.drawAt) then
		if holstered then
			level()
			holsterDone()
		end
		vm.Parent = nil
		return
	end
	if vm.Parent ~= camera then
		vm.Parent = camera
	end
	if not TUNE.viewCF then camera.CFrame = camera.CFrame * S.shake:Inverse() end
	S.bloom = math.max(0, S.bloom - CFG.SpreadRecover * dt)
	if (S.firing or S.tap) and S.equipped and not drawing() and not S.reloading and S.ammo > 0 and now - S.lastShot >= 60 / CFG.RPM then
		shoot()
	elseif S.firing and S.ammo <= 0 and not S.reloading and now - S.lastShot > 0.2 then
		if S.tap and S.equipped and not drawing() then dryClick() knock:hit(V3(0, -0.003, 0.003), deg(-0.5, wob(0.2), 0.5)) end
		reload()
	end
	S.tap = false
	local since = now - S.lastShot
	local dur = 0.3 + math.min(S.heat, 14) * 0.035
	if S.blow and now >= S.blow then
		barrel:Clear()
		barrel.TimeScale = 1
		barrel.Acceleration = Vector3.new(0, 0.5, 0)
		S.blow = nil
	end
	if S.heat > 0 and not S.blow and since >= 0.3 and since < 0.3 + dur then
		local u = (since - 0.3) / dur
		barrel.Rate = (5 + S.heat * 0.45) * math.sin(u * math.pi)
		S.smokeAlive = now + 0.9
	else
		barrel.Rate = 0
		if since >= 0.3 + dur then S.heat = 0 end
	end
	Motion.spring(S.cam, ZERO, S.holsterAt and 4.5 or 2.36, S.holsterAt and 1 or 0.6, dt)
	Motion.spring(S.vk, ZERO, 1.95, 1, dt)

	-- walking: the small up and down the user approved
	local rootP = ch:FindFirstChild("HumanoidRootPart")
	local rv = rootP and rootP.AssemblyLinearVelocity or ZERO
	local planar = V3(rv.X, 0, rv.Z).Magnitude
	local moving = (hum.MoveDirection.Magnitude > 0.1 or planar > 1) and hum.FloorMaterial ~= Enum.Material.Air
	S.bobA += ((moving and not S.reloading and bobAmp(planar) or 0) - S.bobA) * (1 - math.exp(-dt * 8))
	S.bob += dt * stepRate(planar)
	local bob = V3(math.sin(S.bob) * 0.0009 * S.bobA, (math.cos(2 * S.bob) - 1) * 0.0022 * S.bobA, 0)

	-- what the hands are doing
	local gp, gr, hand, mag, touch, help = ZERO, ZERO, L_HAND, nil, 1, 1
	local lean, bolt, elbow = ZERO, 0, ZERO
	local since = now - S.boltAt
	if since < 0.075 then -- the bolt flies back and forward with every shot
		bolt = since < 0.025 and since / 0.025 or 1 - (since - 0.025) / 0.05
	end
	local t = S.poseT -- reload cut short: the hands run out of speed where they are while the gun goes down
	if t and S.holsterAt then
		t += dt * math.max(0, 1 - (now - S.holsterAt) / 0.16)
		S.poseT = t
	end
	if S.reloading then
		t = (now - S.reloadStart) * TUNE.speed
		if TUNE.freeze then
			t = TUNE.freeze
			S.reloadStart = now - t / TUNE.speed
		end
		TUNE.t, S.reloadT = t, t
		reloadEvents(t)
		if t >= (S.empty and RELOAD.lengthEmpty or RELOAD.length) then
			S.reloading = false
			S.empty = false
			t = nil
			refreshAmmo()
		end
	end
	if t then
		gp, gr, hand, mag, touch, help, lean, bolt, elbow = reloadAt(t, S.poseEmpty)
		local K, L = TUNE.trk, RELOAD.length
		gp, gr = gp + offAt(K.gun, t, L), gr + offAt(K.gunR, t, L)
		hand += offAt(K.hand, t, L)
		if not TUNE.freeze then
			local stop = S.poseEmpty and RELOAD.lengthEmpty or L
			gr += S.vary * (Motion.smooth(t / 0.4) * (1 - Motion.smooth((t - stop + 0.80) / 0.35)))
		end
		mag = mag and mag + offAt(K.mag, t, L)
	end
	Motion.spring(gunP, gp, 4.8, 0.8, dt)
	Motion.spring(gunR, gr, 4.4, 0.74, dt)

	-- the gun: hold > hands > draw > body > recoil and knocks
	local cam = TUNE.viewCF or camera.CFrame
	local quiet = TUNE.freeze ~= nil or TUNE.viewCF ~= nil
	local lp, lr = life:step(dt, camera.CFrame, rootP, hum, help, quiet)
	local dp, dr = draw:step(now, dt)
	local ref = Motion.around(PIVOT, TUNE.hpos, deg(TUNE.hrot.X, TUNE.hrot.Y, TUNE.hrot.Z)) * TILT * CFrame.new(gunP.p) * HOLD * GC0 * Motion.euler(gunR.p * math.rad(1))
	TUNE.gunRot = ref.Rotation -- TEMP tuner: lets it edit reload keys in screen axes
	local base = Motion.around(PIVOT, dp, dr) * ref
	local kp, kr = kick:step(dt)
	local np, nr = knock:step(dt)
	local gun = Motion.around(PIVOT, lp + bob, lr) * base * GC0_INV * Motion.around(PIVOT, kp + np, kr + nr) * GC0
	root.CFrame = cam * gun * GC0_INV
	setBolt(bolt)

	-- the left hand and the magazine: on the gun they ride with it, away from the gun they belong to the body
	local held = base:Lerp(gun, math.clamp(touch, 0, 1))
	local handV = held * hand
	local up = grip:step(dt)
	if up < 1 then
		handV = L_LOW:Lerp(handV, up) + V3(-0.07, 0.05, 0.02) * math.sin(math.pi * math.clamp(up, 0, 1))
	end
	if up >= 1 and not S.grabbed and not S.holsterAt then
		S.grabbed = true
		knock:hit(V3(0.002, -0.011, 0.003), deg(-0.9, 0, 0.9)) -- the weight drops into the left palm
		head:hit(0.12, 0, 0.08)
	end
	handV = handover:step(CFrame.new(handV), dt).Position
	local lArmV = Motion.arm(L_REST, L_HALF, L_SHOULDER, lp * 0.35 + elbow, handV)
	local rArmV = Motion.arm(R_REST, R_HALF, R_SHOULDER, lp * 0.35, gun * (R_HAND + (t and offAt(TUNE.trk.rhand, t, RELOAD.length) or ZERO)))
	local inv = gun:Inverse()
	motors.LeftArm.Transform = LC0_INV * inv * lArmV
	motors.RightArm.Transform = RC0_INV * inv * rArmV
	motors.Mag.Transform = magover:step(MC0_INV * inv * (mag and held * mag or gun * MC0), dt)

	local vkNow, vkLast = S.vk.p, S.vkApplied or ZERO
	S.vkApplied = vkNow
	local shake = S.cam.p + head:step(lean, dt, S.holsterAt)
	S.shake = CFrame.Angles(shake.X, shake.Y, 0) -- taken off again next frame; the roll goes away by itself (the camera script rebuilds it level)
	if not TUNE.viewCF then
		camera.CFrame *= CFrame.Angles(math.rad(vkNow.X - vkLast.X), math.rad(vkNow.Y - vkLast.Y), 0) * S.shake * CFrame.Angles(0, 0, shake.Z)
	end
end)

local function restPose() -- everything back in place while nobody can see it
	level()
	S.poseT, S.magHidden = nil, nil
	setMagHidden(false)
	setBolt(0)
	gunP.p, gunP.v, gunR.p, gunR.v = ZERO, ZERO, ZERO, ZERO
	kick:reset()
	knock:reset()
	life:reset()
	handover:reset()
	magover:reset()
	draw:hide()
	grip:set(0)
end
local function equip(on)
	if on == S.equipped then return end
	S.equipped = on
	local now = os.clock()
	if on then
		local lead = player:GetAttribute("Holding") and 0 or FIST_LEAD
		player:SetAttribute("Holding", true)
		if S.holsterAt and now - S.holsterAt < HOLSTER_T then
			-- same gun again while it is still going down: turn around from here
			S.drawAt = now
			handover:cut()
			if S.poseT then
				magover:cut()
				S.poseT, S.magHidden = nil, nil
				setMagHidden(false)
			end
		else
			restPose()
			S.drawAt = math.max(now + lead, player:GetAttribute("GunHolsterUntil") or 0)
		end
		S.holsterAt = nil
		S.grabbed = false
		draw:up(S.drawAt)
		grip:to(1, 0.30, 0.06) -- counts from the moment the gun starts to rise
		vm.Parent = camera
	else
		S.holsterAt = now
		player:SetAttribute("GunHolsterUntil", now + HOLSTER_T)
		draw:down(now, HOLSTER_T, S.reloading and 1.12 or 1)
		grip:to(0, 0.22)
		S.poseT = S.reloading and S.reloadT or nil
		S.firing = false
		S.reloading = false
		S.empty = false
	end
	refreshAmmo()
end

local function hookTool(tool)
	if tool:IsA("Tool") and tool.Name == "AKM" and not tool:GetAttribute("AKHooked") then
		tool:SetAttribute("AKHooked", true)
		tool.Equipped:Connect(function() equip(true) end)
		tool.Unequipped:Connect(function() equip(false) end)
	end
end
local function hookChar(char)
	if S.equipped or S.holsterAt then
		equip(false)
		level()
		holsterDone()
		vm.Parent = nil
	end
	S.ammo, S.reserve, S.reloading = CFG.Mag, CFG.Reserve, false
	refreshAmmo()
	char.ChildAdded:Connect(hookTool)
	for _, c in ipairs(char:GetChildren()) do hookTool(c) end
	if char:FindFirstChild("AKM") then equip(true) end
end
player.CharacterAdded:Connect(hookChar)
if player.Character then hookChar(player.Character) end
task.spawn(hookHUD)
