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
local V3, ZERO, deg = Vector3.new, Vector3.zero, Motion.deg

local CFG = {
	RPM = 950,
	Mag = 32,
	Reserve = 500, -- TEST AMMO, set the real value before release
	Spread = 1.1,
	SpreadPerShot = 0.3,
	SpreadMax = 4.5,
	SpreadMove = 0.6,
	SpreadAir = 3,
	SpreadRecover = 6,
	Range = 250,
	Fov = 80,
	Skin = Color3.fromRGB(234, 184, 146),
	Flash = { "rbxassetid://129601674159879", "rbxassetid://100601335369827", "rbxassetid://78303964923788", "rbxassetid://106897958959119", "rbxassetid://121086473214481" },
	FlashSide = { "rbxassetid://105351628561684", "rbxassetid://73008001060642", "rbxassetid://71064639702569", "rbxassetid://131209131786921" },
	Glow = "rbxassetid://78615440676567",
	Spark = "rbxassetid://115254309039535",
	Smoke = "rbxassetid://115713613702198",
	-- TEMP: AK sounds pitched up until the user picks real Uzi recordings
	Sounds = { Shot = { "rbxassetid://92548218332516", 1.1 }, Tail = { "rbxassetid://128307833126881", 0.12 }, MagOut = { "rbxassetid://95331427148600", 0.8 }, MagIn = { "rbxassetid://105392527214989", 0.9 } },
	ShotPitch = 1.3,
}

local S = { cam = Motion.vec(), vk = Motion.vec(), vkApplied = nil, shake = CFrame.new(), bob = 0, bobA = 0, equipped = false, firing = false, reloading = false, ammo = CFG.Mag, reserve = CFG.Reserve, lastShot = 0, heat = 0, smokeAlive = 0, blow = nil, reloadStart = 0, tailToken = 0, played = {}, burst = 0, lastBurst = 0, drift = 0, holsterAt = nil, drawAt = -10, boltAt = -1 }

local vm = ReplicatedStorage:WaitForChild("Uzi_Viewmodel"):Clone()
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
local motors = { Gun = root:WaitForChild("Gun"), Mag = handle:WaitForChild("Mag"), Charge = handle:WaitForChild("Charge"), LeftArm = handle:WaitForChild("LeftArm"), RightArm = handle:WaitForChild("RightArm") }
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
local TIP_DIR = (muzzleTip.Position - muzzle.Position).Unit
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
barrel.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.15, 0.86), NumberSequenceKeypoint.new(0.6, 0.93), NumberSequenceKeypoint.new(1, 1) })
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

local sounds = {}
for name, d in pairs(CFG.Sounds) do
	local s = Instance.new("Sound")
	s.Name = "Uzi_" .. name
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
local casingTpl = ReplicatedStorage:FindFirstChild("GunFX") and ReplicatedStorage.GunFX:FindFirstChild("Casing9mm")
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
	-- 9mm out of the right-side port: kicked right and up, a little back, tumbling end over end
	c.AssemblyLinearVelocity = base + right * (7 + math.random() * 2.5) + up * (5 + math.random() * 2.5) + back * (1 + math.random() * 1.2)
	c.AssemblyAngularVelocity = up * (22 + math.random() * 10) + back * ((math.random() - 0.5) * 10)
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
	Motion.fall(m, (root and root.AssemblyLinearVelocity or Vector3.zero) + Vector3.new(fwd.X, 0, fwd.Z) * 0.6 + Vector3.new(0, -3, 0), camera.CFrame.RightVector * -2)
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

local GUN_NAME = "Mini Uzi"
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

local REST = CFrame.new()
local PIVOT = V3(0.42, -0.72, -0.5) -- recoil turns the gun around this point (elbow side of the grip)

local HOLD = CFrame.new(-0.2425,0.0635,0.0678,0.9988,-0.0328,-0.0366,0.0346,0.9983,0.0475,0.0350,-0.0487,0.9982)
local ARM_SCALE = 0.702
local LARM_SCALE = 0.50
local lArm, rArm = motors.LeftArm.Part1, motors.RightArm.Part1
local LLEN, RLEN = lArm.Size.Y, rArm.Size.Y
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

local RSHIFT = CFrame.new(0, (RLEN - rArm.Size.Y) / 2, 0)
local LC0_INV = motors.LeftArm.C0:Inverse()

-- the body behind the gun. One hand only: it wanders more than the two-handed guns
local life = Motion.life({ seed = 9, breathY = 0.0065, breathRot = V3(0.0055, 0.0012, 0.0030), drift = V3(0.0055, 0.0048, 0.0045), driftRot = V3(0.0085, 0.0095, 0.0085), lagHz = 1.9, lagZ = 0.66, inertia = 0.0030 })
local kick = Motion.kick({ posHz = 3.9, posZ = 0.74, rotHz = 3.45, rotZ = 0.74 })
local knock = Motion.kick({ posHz = 5.8, posZ = 0.42, rotHz = 5.2, rotZ = 0.40 })
local gunP, gunR, drop = Motion.vec(), Motion.vec(), Motion.num()
local magMove, magTurn = Motion.vec(), Motion.vec() -- tuner offsets of the magazine
local handover, magover = Motion.blend(3.6), Motion.blend(4.5)
local head = Motion.head() -- the camera leans with the work and feels the knocks
local function wob(a) -- small random part, so no two are the same
	return (math.random() - 0.5) * 2 * a
end

-- ===== procedural Mini Uzi reload (all positions in Gun/handle space) =====
local function smooth(u)
	u = math.clamp(u, 0, 1)
	return u * u * (3 - 2 * u)
end
-- smooth spline through timed keys (no stop at every key); zero tangent where two keys sit on the same spot
local function keyTangent(keys, i)
	if i == 1 or i == #keys then
		return Vector3.zero
	end
	local a, b, p = keys[i - 1], keys[i + 1], keys[i][2]
	if (b[2] - p).Magnitude < 0.015 or (p - a[2]).Magnitude < 0.015 then
		return Vector3.zero
	end
	return (b[2] - a[2]) / math.max(0.01, b[1] - a[1]) * 0.8
end
local function path(keys, t)
	if t <= keys[1][1] then
		return keys[1][2]
	end
	for i = 1, #keys - 1 do
		local a, b = keys[i], keys[i + 1]
		if t <= b[1] then
			local dt = b[1] - a[1]
			local u = math.clamp((t - a[1]) / dt, 0, 1)
			local u2, u3 = u * u, u * u * u
			local m0, m1 = keyTangent(keys, i) * dt, keyTangent(keys, i + 1) * dt
			return a[2] * (2 * u3 - 3 * u2 + 1) + m0 * (u3 - 2 * u2 + u) + b[2] * (-2 * u3 + 3 * u2) + m1 * (u3 - u2)
		end
	end
	return keys[#keys][2]
end
local function weightAt(keys, t)
	if t <= keys[1][1] then
		return keys[1][2]
	end
	for i = 1, #keys - 1 do
		local a, b = keys[i], keys[i + 1]
		if t <= b[1] then
			return a[2] + (b[2] - a[2]) * smooth((t - a[1]) / (b[1] - a[1]))
		end
	end
	return keys[#keys][2]
end

local MAG_C0 = motors.Mag.C0
local MAG_C0_INV = MAG_C0:Inverse()
local UP = MAG_C0.UpVector -- along the magazine, up into the grip
local DN = -UP
local FWD = MAG_C0.LookVector -- toward the muzzle
local BACK = -FWD
local LFT = -MAG_C0.RightVector -- toward the shooter's left
local MAG_BOT = MAG_C0.Position + DN * (motors.Mag.Part1.Size.Y / 2)
local GRAB = MAG_BOT + DN * 0.09 + BACK * 0.03 -- palm under the floor plate, low enough that the mag itself stays in view
local SUP = handle:WaitForChild("Support").Position
-- one-handed hold: the left hand waits off screen (bottom left) and only comes in for the mag swap
local PARK = SUP + DN * 1.4 + LFT * 0.9 + BACK * 0.4

local RL = { magOut = 0.440, drop = 0.800, newMag = 1.050, magIn = 1.960, refill = 1.970, slap = 1.970, done = 2.600 }
-- Real Uzi mag change (operation manual: tilt the gun right, LEFT THUMB presses the knurled catch on the heel of the grip,
-- withdraw the mag, insert a full one and push it fully home until the catch clicks), timed like real hands:
-- reach and ease in, thumb press, slow first pull (friction) then fast, drop, dwell at the pouch, rise in an arc,
-- slow down and find the well, slide in, firm palm push, tug test, let go.
local HAND_T = {
	{ 0, PARK },
	{ 0.18, Vector3.new(-0.050, -0.587, 0.095) },
	{ 0.3, Vector3.new(0.012, -0.419, 0.026) },
	{ 0.36, Vector3.new(0.026, -0.369, 0.023) },
	{ 0.42, Vector3.new(0.026, -0.363, 0.023) },
	{ 0.46, Vector3.new(0.026, -0.379, 0.024) },
	{ 0.56, Vector3.new(0.028, -0.489, 0.030) },
	{ 0.66, Vector3.new(0.034, -0.728, 0.043) },
	{ 0.86, Vector3.new(0.051, -1.509, 0.234) },
	{ 1.05, Vector3.new(0.054, -1.677, 0.273) },
	{ 1.3, Vector3.new(0.052, -1.580, 0.208) },
	{ 1.52, Vector3.new(0.039, -0.986, 0.096) },
	{ 1.66, Vector3.new(0.023, -0.808, 0.047) },
	{ 1.74, Vector3.new(0.034, -0.738, 0.043) },
	{ 1.88, Vector3.new(0.028, -0.489, 0.030) },
	{ 1.97, Vector3.new(0.026, -0.363, 0.023) },
	{ 2.06, Vector3.new(0.026, -0.389, 0.025) },
	{ 2.12, Vector3.new(0.026, -0.369, 0.023) },
	{ 2.22, Vector3.new(-0.002, -0.469, 0.029) },
	{ 2.6, PARK },
}
local POSE_W = { { 0, 0 }, { 0.3, 1 }, { 2.08, 1 }, { 2.5, 0 } }
local GC0, GC0_INV = motors.Gun.C0, motors.Gun.C0:Inverse()
-- magazine pose: gun comes up, turns its left side to you and rolls so the grip floor points left (mag comes out down-left, clear of the right arm)
-- gun pose during the mag change, keyed like the pistol reload (small tilt, moving hold, push on insert, settle)
-- then chased by springs so it moves with weight instead of a straight tween
local MAG_P, MAG_R = Vector3.new(-0.140, 0.300, -0.100), Vector3.new(10.000, 22.000, -40.000) -- about half the old tilt
local function poseKeys()
	local P, R = MAG_P, MAG_R
	-- the wrist loads, brings the gun up past its place and settles; the thumb press nudges it up, the pull drags it down, it springs back when
	-- the magazine leaves; alone in one hand it sinks and wanders; it goes down to meet the new one, the palm knocks it up, the tug pulls it
	-- down; then the wrist turns it back, a little too far, and it settles
	return {
		{ 0, ZERO }, { 0.05, V3(0.002, -0.010, 0.003) }, { 0.18, P * 0.55 + V3(0, -0.004, 0) }, { 0.31, P + V3(-0.004, 0.012, 0) }, { 0.41, P + V3(0, -0.002, 0) }, { 0.45, P + V3(0.002, 0.006, -0.002) },
		{ 0.54, P + V3(-0.012, -0.044, 0.008) }, { 0.66, P + V3(0.016, 0.026, -0.006) }, { 0.86, P + V3(0.012, -0.004, 0.004) }, { 1.10, P + V3(0.022, -0.030, 0.012) }, { 1.36, P + V3(0.003, 0.008, 0.003) },
		{ 1.60, P + V3(0.009, -0.026, 0) }, { 1.78, P + V3(0.007, -0.036, -0.002) }, { 1.88, P + V3(0.005, -0.028, 0) }, { 1.97, P + V3(-0.001, 0.018, -0.005) }, { 2.06, P + V3(0.006, -0.022, 0.002) }, { 2.14, P + V3(0.003, 0.002, 0) },
		{ 2.25, P * 0.62 }, { 2.40, V3(0.006, -0.027, 0.004) }, { 2.50, V3(0, 0.007, 0) }, { 2.6, ZERO },
	}, {
		{ 0, ZERO }, { 0.05, V3(-2.2, -1.5, 2.5) }, { 0.17, R * 0.45 }, { 0.30, R + V3(2.5, 2.0, -4.0) }, { 0.41, R }, { 0.45, R + V3(2.0, -0.5, 1.0) },
		{ 0.55, R + V3(-8.0, 3.0, 4.0) }, { 0.67, R + V3(6.0, -3.5, 3.0) }, { 0.86, R + V3(1.0, -1.5, 3.5) }, { 1.10, R + V3(-5.5, -4.5, 7.5) }, { 1.36, R + V3(2.0, 2.0, -2.0) },
		{ 1.60, R + V3(-4.5, 3.5, -3.0) }, { 1.78, R + V3(-5.0, 3.5, -2.0) }, { 1.89, R + V3(-3.0, 3.0, -1.0) }, { 1.97, R + V3(3.0, 1.5, 1.5) }, { 2.06, R + V3(-2.5, 2.5, -1.5) }, { 2.14, R + V3(0, 1.0, 0) },
		{ 2.26, R * 0.56 }, { 2.41, V3(-2.8, -1.6, 3.6) }, { 2.51, V3(0.9, 0.4, -1.0) }, { 2.6, ZERO },
	}
end
local POS_K, ORI_K = poseKeys()
local MAG_OFF, MAG_ROT = Vector3.new(0.000, 0.000, 0.000), Vector3.new(0.000, 0.000, 0.000) -- mag in the left hand: extra offset (handle space) + turn (degrees)
local RL_SPEED = 1
local function magOffset(t, hand)
	-- mag CFrame in handle space while it is in the left hand; nil = seated in the grip
	local attached = (t >= 0.36 and t < RL.drop) or (t >= RL.newMag and t < RL.slap)
	if not attached then
		return nil
	end
	local off = hand - GRAB
	-- while the top of the mag is still in the grip (first ~0.34 studs down) it slides straight along the well:
	-- no sideways drift and no tilt, so it never cuts through the grip; once clear it follows the hand and tilts
	local dd = off:Dot(DN)
	local lat = off - DN * dd
	off = DN * dd + lat * math.clamp((dd - 0.34) / 0.06, 0, 1)
	local far = math.clamp((dd - 0.4) / 0.5, 0, 1)
	return CFrame.new(off + MAG_OFF) * MAG_C0 * CFrame.Angles(0, 0, math.rad(-10) * far) * CFrame.Angles(math.rad(5) * far, 0, 0) * CFrame.fromOrientation(math.rad(MAG_ROT.X), math.rad(MAG_ROT.Y), math.rad(MAG_ROT.Z))
end

local DRAW_T, HOLSTER_T, FIST_LEAD = 0.5, 0.24, 0.07
local draw = Motion.draw(V3(0.1, -0.72, 0.22), deg(-44, 10, -20))
local function drawing()
	return S.holsterAt ~= nil or os.clock() - (S.drawAt or -10) < DRAW_T * 0.8
end
local function holsterDone()
	S.holsterAt, S.poseT = nil, nil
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
	S.reloading = true
	S.firing = false
	S.reloadStart = os.clock()
	S.played = {}
	S.poseT, S.reloadT = nil, 0
	S.vary = V3(wob(1.3), wob(1.2), wob(2.2)) -- nobody holds it the same way twice
	magMove.p, magMove.v, magTurn.p, magTurn.v = ZERO, ZERO, ZERO, ZERO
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
	local s = 0.26 + math.random() * 0.18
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
	local w = 0.11 + math.random() * 0.08
	side.Width0 = w
	side.Width1 = w * (0.4 + math.random() * 0.4)
	muzzleTip.Position = muzzle.Position + TIP_DIR * (0.22 + math.random() * 0.18)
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
			play("Tail", 1.12 + math.random() * 0.06)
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
	play("Shot", CFG.ShotPitch * (0.96 + math.random() * 0.08))
	muzzleFlash()
	-- the bolt kicks back, and the empty case flies out of the ejection port (right side, above the mag) as it does
	S.boltAt = os.clock()
	task.delay(0.016, function()
		local bolt = handle:FindFirstChild("Bolt")
		local kit = handle.CFrame * motors.Charge.C0.Rotation
		eject(bolt and bolt.WorldPosition or handle.Position, kit.RightVector, kit.UpVector, kit.LookVector * -1)
	end)
	S.burst = (os.clock() - S.lastBurst < 0.16) and math.min(S.burst + 1, 12) or 0
	S.lastBurst = os.clock()
	local first = S.burst == 0 and 1.3 or 1
	S.drift = math.clamp(S.drift + (math.random() - 0.45) * 0.7, -1, 1)
	local hard = S.burst == 0 and 1.06 or 0.97 -- same peaks as before
	kick:hit(V3(wob(0.003), 0.0010, 0.066 * hard), V3(0.0655 * hard, S.drift * 0.0255 + wob(0.0136), wob(0.0238)))
	S.heat = math.min(S.heat + 1, 14)
	if os.clock() < S.smokeAlive then
		barrel.TimeScale = 5
		barrel.Acceleration = camera.CFrame.LookVector * 30 + Vector3.new(0, 3, 0)
		S.blow = os.clock() + 0.16
		S.smokeAlive = 0
	end
	S.cam.v += Vector3.new(math.rad(14.8 * (S.burst == 0 and 1.08 or 1)), math.rad(wob(8.1)), 0)
	S.vk.v += Vector3.new(11 * first, S.drift * 6 + (math.random() - 0.5) * 6.5, 0)
	camera.CFrame *= CFrame.Angles(math.rad(0.17 + S.burst * 0.012), math.rad(S.drift * 0.14 + (math.random() - 0.5) * 0.16), 0)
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

-- one-handed Uzi hold: right hand only, gun right of centre and a bit low, barrel level and straight into the screen
local KIT_R = motors.Charge.C0.Rotation -- Uzi axes (-Z barrel, +Y up) inside the Gun part
-- TUNE is read every frame so the GunTuner (TEMP) can edit it live; grip = right hand on the pistol grip, camera space
local TUNE = {
	grip = Vector3.new(0.350, -0.550, -0.900),
	rot = Vector3.new(0.000, -4.000, 0.000), -- degrees: barrel straight, turned a hair so you see the back
	sh = Vector3.new(0.600, -0.500, 1.950), -- right shoulder from the grip: arm goes straight up from the bottom of the screen
	shRl = Vector3.new(0.550, -2.200, 0.350), -- right shoulder during the mag change (from the grip): arm hangs down-right so the grip and mag stay in view
	goff = Vector3.new(0.002, -0.000, -0.052), -- moves only the gun, the hand stays where it is
	arot = Vector3.new(-16.000, -19.000, 10.000), -- degrees: X/Y tilt the arm around the hand, Z twists it
	hand = Vector3.new(0.080, -0.010, -0.120), -- hand higher on the grip so it wraps it
}
TUNE.start = function() -- TEMP tuner hook: play a reload even with a full mag
	if S.ammo >= CFG.Mag then S.ammo = CFG.Mag - 1 end
	reload()
end
TUNE.keys, TUNE.magP, TUNE.magR = HAND_T, MAG_P, MAG_R -- reload: left hand path + gun pose (TEMP tuner)
TUNE.rl = RL
TUNE.magOff, TUNE.magRot, TUNE.speed = MAG_OFF, MAG_ROT, RL_SPEED
TUNE.trk = { hand = { }, mag = { { 1.750, Vector3.new(-0.000, 0.000, 0.000) } }, magR = { { 1.733, Vector3.new(-0.500, -0.500, 3.000) }, { 1.738, Vector3.new(-0.241, -0.500, 4.000) }, { 1.742, Vector3.new(-0.370, -0.500, 3.000) }, { 1.746, Vector3.new(1.500, 1.500, 3.000) }, { 1.750, Vector3.new(3.500, 4.500, 2.500) }, { 1.754, Vector3.new(3.875, 4.499, 2.733) }, { 1.758, Vector3.new(3.870, 4.498, 3.060) }, { 1.762, Vector3.new(3.935, 4.496, 3.527) }, { 1.767, Vector3.new(4.000, 4.495, 3.994) }, { 1.879, Vector3.new(0.500, 4.271, 3.796) }, { 1.887, Vector3.new(1.000, 4.270, 3.794) }, { 1.892, Vector3.new(0.500, 4.269, 3.794) }, { 1.896, Vector3.new(-0.000, 4.269, 3.793) }, { 1.917, Vector3.new(0.500, 4.258, 3.784) }, { 1.933, Vector3.new(2.999, 4.250, 3.777) } }, gun = { }, gunR = { } } -- BAKE: keys set in the tuner at a moment of the reload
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
_G.UziTune = TUNE -- TEMP tuner hook, remove with GunTuner before release
local function holdU()
	return CFrame.new(TUNE.grip + TUNE.goff) * CFrame.fromOrientation(math.rad(TUNE.rot.X), math.rad(TUNE.rot.Y), math.rad(TUNE.rot.Z)) * KIT_R:Inverse() * GC0_INV
end
local L_SHOULDER_TILT = CFrame.new(0.29, -0.54, -0.36) * CFrame.Angles(math.rad(-1), math.rad(-5), 0) * CFrame.Angles(0, 0, math.rad(-5)) * CFrame.new(-0.29, 0.54, 0.36)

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
local ARM_HALF = lArm.Size.Y / 2
local REST_ARM = CFrame.new(-0.1916, -0.4165, -0.6440, 0.9288, 0.2885, 0.2324, -0.3586, 0.5424, 0.7598, 0.0931, -0.7890, 0.6072)
local SHOULDER_C = L_SHOULDER_TILT * HOLD * motors.Gun.C0 * Vector3.new(-0.37, -1.24, 0.63)
local RIGHT_C0 = motors.RightArm.C0
local RC0_INV = RIGHT_C0:Inverse()
local R_REST = RIGHT_C0 * RSHIFT -- right arm at rest, handle space
local R_HALF = rArm.Size.Y / 2
local R_HAND, R_FAR
do
	local e1, e2 = R_REST.Position + R_REST.UpVector * R_HALF, R_REST.Position - R_REST.UpVector * R_HALF
	if e1.Magnitude < e2.Magnitude then R_HAND, R_FAR = e1, e2 else R_HAND, R_FAR = e2, e1 end
end
local R_SIGN = (R_HAND - R_REST.Position):Dot(R_REST.UpVector) > 0 and 1 or -1
local R_UPGRIP = Vector3.new(0, 0.14, 0.08) -- during the mag change the right hand rides up to the top of the grip so the mag well shows
local function rightArm(W, drop)
	drop = drop or 0
	local hand = R_HAND + TUNE.hand + R_UPGRIP * drop - (W * motors.Gun.C0):VectorToObjectSpace(TUNE.goff)
	local sh = (W * motors.Gun.C0):PointToObjectSpace(TUNE.grip + (CFrame.fromOrientation(math.rad(TUNE.arot.X), math.rad(TUNE.arot.Y), 0) * TUNE.sh):Lerp(TUNE.shRl, drop))
	local dir = (hand - sh).Unit * R_SIGN
	local x = R_REST.RightVector
	x = CFrame.fromAxisAngle(dir, math.rad(TUNE.arot.Z)) * (x - dir * x:Dot(dir)).Unit
	return CFrame.fromMatrix(hand - dir * R_SIGN * R_HALF, x, dir)
end
local function armTo(handG, W)
	local sh = (W * motors.Gun.C0):PointToObjectSpace(SHOULDER_C)
	local dir = (handG - sh).Unit
	local x = REST_ARM.RightVector
	x = (x - dir * x:Dot(dir)).Unit
	return CFrame.fromMatrix(handG - dir * (ARM_HALF - 0.07), x, dir)
end

local GRIP_V = TUNE.grip -- the body turns the gun around the hand on the grip (view space)
local L_REST_V = holdU() * GC0 * armTo(PARK, holdU()) -- left arm waiting below the picture (view space)
local L_LEN = ARM_HALF - 0.07
local L_PARK_V = CFrame.new(L_REST_V * V3(0, L_LEN, 0)) -- and where its hand is then
local HOLDS = { -- TEMP hold test
	NOW = { sh = TUNE.sh, arot = TUNE.arot, grip = TUNE.grip },
	A = { sh = V3(1.2000, -1.2000, 1.3000), arot = V3(0.0000, 0.0000, 0.0000), grip = V3(0.3600, -0.4800, -1.0000) },
	B = { sh = V3(0.8000, -1.3000, 1.4000), arot = V3(0.0000, 0.0000, 0.0000), grip = V3(0.3500, -0.4800, -1.0500) },
}
local function useHold(name)
	local h = HOLDS[name] or HOLDS.NOW
	TUNE.sh, TUNE.arot, TUNE.grip = h.sh, h.arot, h.grip
	GRIP_V = TUNE.grip
	L_REST_V = holdU() * GC0 * armTo(PARK, holdU())
	L_PARK_V = CFrame.new(L_REST_V * V3(0, L_LEN, 0))
end
local function level() -- take the rest of the shake off the view, the aim stays where the player left it
	if not TUNE.viewCF then
		camera.CFrame *= S.shake:Inverse()
	end
	S.shake = CFrame.new()
	S.cam.p, S.cam.v = ZERO, ZERO
	S.vk.p, S.vk.v, S.vkApplied = ZERO, ZERO, nil
	head:reset()
end

local HEAD_K = { -- degrees: pitch, yaw, roll
	{ 0, ZERO }, { 0.10, V3(-0.30, 0, -1.10) }, { 0.30, V3(0.15, 0, -0.75) }, { 0.46, V3(0.05, 0, -0.80) }, { 0.57, V3(-0.35, 0, -0.60) }, { 0.70, V3(0.30, 0, -0.45) }, { 0.95, V3(-0.45, 0, 0.05) }, { 1.25, V3(-0.35, 0, -0.15) },
	{ 1.55, V3(0.05, 0, -0.80) }, { 1.80, V3(-0.25, 0, -0.90) }, { 1.98, V3(0.40, 0, -0.70) }, { 2.10, V3(-0.10, 0, -0.60) }, { 2.28, V3(0, 0, -0.15) }, { 2.42, V3(0.10, 0, 0.25) }, { 2.58, ZERO },
}
local function reloadEvents(t)
	local function once(key, at)
		if t >= at and not S.played[key] then
			S.played[key] = true
			return true
		end
		return false
	end
	if once("grab", 0.33) then
		knock:hit(V3(0.003, 0.005, 0.002), deg(0.8, 0.3, 0.8)) -- fingers close around the magazine
		head:hit(0.10, 0, 0.08)
	end
	if once("mo", RL.magOut) then
		play("MagOut", 0.97 + math.random() * 0.06)
		knock:hit(V3(-0.005, -0.017, 0.006), deg(-2.8 + wob(0.4), 0.8 + wob(0.4), 1.4 + wob(0.4))) -- the catch lets go, the pull drags the light gun with it
		head:hit(-0.24, 0, 0.12)
	end
	if once("clear", 0.63) then
		knock:hit(V3(0.007, 0.013, -0.004), deg(2.6 + wob(0.4), -1.0, 1.2)) -- magazine out of the grip: the hand on the gun has nothing to pull against any more, it flies up
	end
	if once("drop", RL.drop) then
		dropMag()
	end
	if once("new", RL.newMag) then
		setMagHidden(false)
	end
	if once("touch", 1.74) then
		knock:hit(V3(0.001, 0.004, 0.001), deg(0.8, wob(0.2), 0.5)) -- the new one finds the well
		head:hit(0.10, 0, -0.06)
	end
	if once("mi", RL.magIn) then
		play("MagIn", 0.97 + math.random() * 0.06)
	end
	if once("rf", RL.refill) then
		local take = math.min(CFG.Mag, S.reserve)
		S.ammo = (S.chambered and 1 or 0) + take
		S.reserve -= take
		refreshAmmo()
	end
	if once("slap", RL.slap) then
		knock:hit(V3(-0.004, 0.017, 0.004), deg(2.0 + wob(0.3), wob(0.5), -0.9 + wob(0.5))) -- palm drives it home
		head:hit(0.42, 0, -0.26)
	end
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
	local gap = 60 / CFG.RPM
	if (S.firing or S.tap) and S.equipped and not drawing() and not S.reloading and S.ammo > 0 and now >= (S.nextShot or 0) then
		S.nextShot = (now - (S.nextShot or 0) < gap) and S.nextShot + gap or now + gap
		shoot()
	elseif S.firing and S.ammo <= 0 and not S.reloading and now - S.lastShot > 0.2 then
		if S.tap and S.equipped and not drawing() then dryClick() knock:hit(V3(0, -0.003, 0.003), deg(-0.5, wob(0.2), 0.5)) end
		reload()
	end
	S.tap = false
	local since = now - S.lastShot
	local dur = 0.25 + math.min(S.heat, 14) * 0.02
	if S.blow and now >= S.blow then
		barrel:Clear()
		barrel.TimeScale = 1
		barrel.Acceleration = Vector3.new(0, 0.5, 0)
		S.blow = nil
	end
	-- barrel smoke only after a real burst (5+ shots in a row), 0.5 s after you stop, and only a light wisp
	if S.heat >= 5 and not S.blow and since >= 0.5 and since < 0.5 + dur then
		local u = (since - 0.5) / dur
		barrel.Rate = (1.2 + S.heat * 0.12) * math.sin(u * math.pi)
		S.smokeAlive = now + 0.9
	else
		barrel.Rate = 0
		if since >= 0.5 + dur then S.heat = 0 end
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
	local gp, gr, handG, away, lean = ZERO, ZERO, nil, 0, ZERO
	local t = S.poseT -- reload cut short: the hand runs out of speed where it is while the gun goes down
	if t and S.holsterAt then
		local before = t
		t += dt * math.max(0, 1 - (now - S.holsterAt) / 0.16)
		if before < RL.drop then t = math.min(t, RL.drop - 0.001) end -- the magazine stays in the hand
		S.poseT = t
	end
	if S.reloading then
		MAG_OFF, MAG_ROT, RL_SPEED = TUNE.magOff, TUNE.magRot, TUNE.speed
		t = (now - S.reloadStart) * RL_SPEED
		if TUNE.freeze then -- TEMP tuner: hold the reload at one moment
			t = TUNE.freeze
			S.reloadStart = now - t / RL_SPEED
		end
		TUNE.t, S.reloadT = t, t
		if TUNE.magP ~= MAG_P or TUNE.magR ~= MAG_R then
			MAG_P, MAG_R = TUNE.magP, TUNE.magR
			POS_K, ORI_K = poseKeys()
		end
		reloadEvents(t)
		if TUNE.freeze then setMagHidden(t >= RL.drop and t < RL.newMag) end
		if t >= RL.done then
			S.reloading = false
			S.empty = false
			t = nil
			refreshAmmo()
		end
	end
	if t then
		local K = TUNE.trk
		gp, gr = Motion.at(POS_K, t) + offAt(K.gun, t, RL.done), Motion.at(ORI_K, t) + offAt(K.gunR, t, RL.done)
		if not TUNE.freeze then gr += S.vary * (Motion.smooth(t / 0.4) * (1 - Motion.smooth((t - 2.0) / 0.3))) end
		handG = path(HAND_T, t)
		away, lean = weightAt(POSE_W, t), Motion.at(HEAD_K, t)
	end
	Motion.spring(gunP, gp, 4.6, 0.80, dt)
	Motion.spring(gunR, gr, 4.2, 0.74, dt)
	Motion.spring(drop, away, 4.4, 0.85, dt)

	-- the gun: hold > hands > draw > body > recoil and knocks
	local cam = TUNE.viewCF or camera.CFrame
	local quiet = TUNE.freeze ~= nil or TUNE.viewCF ~= nil
	local lp, lr = life:step(dt, camera.CFrame, rootP, hum, 1, quiet)
	local dp, dr = draw:step(now, dt)
	local W = holdU() * CFrame.new(gunP.p) * GC0 * Motion.euler(gunR.p * math.rad(1)) * GC0_INV
	local ref = W * GC0
	local base = Motion.around(GRIP_V, dp, dr) * ref
	local kp, kr = kick:step(dt)
	local np, nr = knock:step(dt)
	local gun = Motion.around(GRIP_V, lp + bob, lr) * base * GC0_INV * Motion.around(PIVOT, kp, kr) * GC0 * Motion.around(R_HAND, np, nr)
	root.CFrame = cam * gun * GC0_INV
	for _, m in pairs(motors) do
		m.Transform = REST
	end
	local be = now - S.boltAt
	local bk = be < 0.022 and be / 0.022 or (be < 0.052 and 1 - (be - 0.022) / 0.03 or 0)
	motors.Charge.Transform = CFrame.new(0, 0, 0.05 * bk) -- cocking knob rides back with the bolt on every shot
	local inv = gun:Inverse()

	-- right arm: the hand stays on the grip, the elbow with the body, the forearm gives with every shot
	local arm = rightArm(W, math.clamp(drop.p, -0.05, 1.05))
	local handR = R_SIGN * R_HALF
	local armV = Motion.around(GRIP_V, dp, dr * 0.25) * ref * arm
	motors.RightArm.Transform = RC0_INV * inv * Motion.arm(armV, handR, armV * V3(0, -handR * 1.5, 0), lp * 0.35, gun * (arm * V3(0, handR, 0)))

	-- left hand and magazine: on the gun they ride with it, away from it they belong to the body
	if handG then
		-- tuner keys for the left hand and the mag are in SCREEN axes (X = left/right, Y = up/down, Z = in/out)
		local turn, K = ref.Rotation, TUNE.trk
		handG += turn:VectorToObjectSpace(offAt(K.hand, t, RL.done))
		local magG = magOffset(t, handG)
		local inHand = magG ~= nil
		local mo, mr = Motion.spring(magMove, offAt(K.mag, t, RL.done), 9, 1, dt), Motion.spring(magTurn, offAt(K.magR, t, RL.done), 9, 1, dt) -- the tuned keys, spread over a few frames
		if magG or mo.Magnitude > 1e-4 or mr.Magnitude > 1e-3 then
			local b = magG or MAG_C0
			local rc = turn:Inverse() * CFrame.fromOrientation(math.rad(mr.X), math.rad(mr.Y), math.rad(mr.Z)) * turn
			magG = CFrame.new(b.Position + turn:VectorToObjectSpace(mo)) * rc * b.Rotation
		end
		local near = 1 - math.clamp(((handG - GRAB):Dot(DN) - 0.3) / 0.14, 0, 1)
		if t < 0.34 or t > 2.12 then near = math.min(near, 1 - math.clamp((handG - GRAB).Magnitude / 0.35, 0, 1)) end
		local held = base:Lerp(gun, near)
		local handV = handover:step(CFrame.new(held * handG), dt).Position
		motors.LeftArm.Transform = LC0_INV * inv * Motion.arm(L_REST_V, L_LEN, SHOULDER_C, lp * 0.35, handV)
		motors.Mag.Transform = magover:step(MAG_C0_INV * inv * (magG and (inHand and held or gun) * magG or gun * MAG_C0), dt)
		lArm.LocalTransparencyModifier = 0
	else
		local out = handover:step(L_PARK_V, dt).Position
		motors.LeftArm.Transform = LC0_INV * inv * (handover.live and Motion.arm(L_REST_V, L_LEN, SHOULDER_C, ZERO, out) or L_REST_V)
		motors.Mag.Transform = magover:step(REST, dt)
		lArm.LocalTransparencyModifier = handover.live and 0 or 1 -- the left hand waits below the picture
	end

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
	S.poseT = nil
	setMagHidden(false)
	gunP.p, gunP.v, gunR.p, gunR.v, drop.p, drop.v = ZERO, ZERO, ZERO, ZERO, 0, 0
	magMove.p, magMove.v, magTurn.p, magTurn.v = ZERO, ZERO, ZERO, ZERO
	kick:reset()
	knock:reset()
	life:reset()
	handover:reset()
	magover:reset()
	draw:hide()
end
local function equip(on)
	if on == S.equipped then return end
	S.equipped = on
	local now = os.clock()
	if on then
		local lead = player:GetAttribute("Holding") and 0 or FIST_LEAD
		player:SetAttribute("Holding", true)
		if S.holsterAt and now - S.holsterAt < HOLSTER_T then
			S.drawAt = now -- same gun again while it is still going down: turn around from here
			if S.poseT then
				handover:cut()
				if magVis and magVis.LocalTransparencyModifier > 0.5 then magover.last = CFrame.new(0, -1.2, 0) end -- it was dropped already: the new one comes from below
				magover:cut()
				S.poseT = nil
				setMagHidden(false)
			end
		else
			restPose()
			S.drawAt = math.max(now + lead, player:GetAttribute("GunHolsterUntil") or 0)
		end
		S.holsterAt = nil
		draw:up(S.drawAt)
		vm.Parent = camera
	else
		S.holsterAt = now
		player:SetAttribute("GunHolsterUntil", now + HOLSTER_T)
		draw:down(now, HOLSTER_T, S.reloading and 1.3 or 1)
		S.poseT = S.reloading and S.reloadT or nil
		S.firing = false
		S.reloading = false
		S.empty = false
	end
	refreshAmmo()
end

local function hookTool(tool)
	if tool:IsA("Tool") and tool.Name == "Mini Uzi" and not tool:GetAttribute("UziHooked") then
		tool:SetAttribute("UziHooked", true)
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
	if char:FindFirstChild("Mini Uzi") then equip(true) end
end
player.CharacterAdded:Connect(hookChar)
if player.Character then hookChar(player.Character) end
task.spawn(hookHUD)
