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
	Sounds = { Shot = { "rbxassetid://92548218332516", 1.1 }, Tail = { "rbxassetid://128307833126881", 0.12 }, MagOut = { "rbxassetid://79353004725229", 0.75 }, MagIn = { "rbxassetid://89348317732309", 0.85 } },
	ShotPitch = 1.3,
}

local S = { rp = { p = Vector3.zero, v = Vector3.zero }, rr = { p = Vector3.zero, v = Vector3.zero }, cam = { p = Vector3.zero, v = Vector3.zero }, sw = { p = Vector3.zero, v = Vector3.zero }, bob = 0, bobA = 0, sprint = false, equipped = false, firing = false, reloading = false, ammo = CFG.Mag, reserve = CFG.Reserve, lastShot = 0, heat = 0, smokeAlive = 0, blow = nil, shotsInBurst = 0, reloadStart = 0, lastLook = nil, shake = CFrame.new(), tailToken = 0, played = {}, th = {}, wsm = nil, vk = { p = Vector3.zero, v = Vector3.zero }, vkApplied = nil, burst = 0, lastBurst = 0, drift = 0, holsterAt = nil, drawAt = -10 }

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
	c.CFrame = CFrame.lookAt(at, at - back) -- lies along the barrel, like it sat in the chamber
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
	m.AssemblyLinearVelocity = Vector3.new(fwd.X, 0, fwd.Z) * 1.2 + Vector3.new(0, -3, 0)
	m.AssemblyAngularVelocity = camera.CFrame.RightVector * -2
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
local PIVOT = CFrame.new(0.42, -0.72, -0.5)
local SW_MAX = math.rad(1.5)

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

local function spring(sp, k, dt)
	local c = 2 * math.sqrt(k)
	local n = math.max(1, math.ceil(dt * 240))
	local h = dt / n
	for _ = 1, n do
		sp.v += (-sp.p * k - sp.v * c) * h
		sp.p += sp.v * h
	end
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
local POSE_W = { { 0, 0 }, { 0.3, 1 }, { 2.1, 1 }, { 2.6, 0 } }
local GC0, GC0_INV = motors.Gun.C0, motors.Gun.C0:Inverse()
-- magazine pose: gun comes up, turns its left side to you and rolls so the grip floor points left (mag comes out down-left, clear of the right arm)
-- gun pose during the mag change, keyed like the pistol reload (small tilt, moving hold, push on insert, settle)
-- then chased by springs so it moves with weight instead of a straight tween
local MAG_P, MAG_R = Vector3.new(-0.140, 0.300, -0.100), Vector3.new(10.000, 22.000, -40.000) -- about half the old tilt
local function ease(u, kind)
	u = math.clamp(u, 0, 1)
	if kind == "out" then return 1 - (1 - u) * (1 - u) end
	if kind == "in" then return u * u end
	return u * u * (3 - 2 * u)
end
local function sampleK(track, t)
	if t <= track[1][1] then return track[1][2] end
	for i = 2, #track do
		local b = track[i]
		if t <= b[1] then
			local a = track[i - 1]
			return a[2]:Lerp(b[2], ease((t - a[1]) / math.max(1e-4, b[1] - a[1]), b[3]))
		end
	end
	return track[#track][2]
end
local function poseKeys()
	local P, R, V3 = MAG_P, MAG_R, Vector3.new
	-- small dip before the cant, thumb press nudges the gun up, the pull drags it down, it springs back on release,
	-- it lowers to meet the new mag, the push home knocks it up, the tug pulls it down, then it settles with a small overshoot
	return {
		{ 0, Vector3.zero }, { 0.06, V3(0.004, -0.01, 0.004), "out" }, { 0.34, P }, { 0.44, P + V3(0, 0.004, 0) },
		{ 0.6, P + V3(0.003, -0.012, 0) }, { 0.72, P + V3(0.002, 0.004, 0), "out" }, { 1.3, P + V3(0.004, -0.004, 0) },
		{ 1.7, P + V3(0.006, -0.02, 0) }, { 1.92, P + V3(0.004, -0.026, 0) }, { 1.99, P + V3(0.002, 0.01, 0), "out" },
		{ 2.07, P + V3(0.004, -0.012, 0) }, { 2.16, P + V3(0.003, 0, 0) }, { 2.42, V3(0, 0.002, 0) }, { 2.6, Vector3.zero },
	}, {
		{ 0, Vector3.zero }, { 0.06, V3(-2, -2, 2), "out" }, { 0.34, R }, { 0.44, R + V3(1, 0, 0) },
		{ 0.6, R + V3(-2, 1, 1) }, { 0.72, R + V3(1, 0, 0), "out" }, { 1.3, R + V3(-1, 2, 1) },
		{ 1.7, R + V3(-4, 3, -2) }, { 1.92, R + V3(-5, 3, -2) }, { 1.99, R + V3(2, 2, 0), "out" },
		{ 2.07, R + V3(-2, 2, -1) }, { 2.16, R + V3(0, 1, 0) }, { 2.42, V3(1.5, -1, 0.5) }, { 2.6, Vector3.zero },
	}
end
local POS_K, ORI_K = poseKeys()
local function chase(sp, target, w, z, dt)
	local n = math.max(1, math.ceil(dt * 240))
	local h = dt / n
	for _ = 1, n do
		sp.v += ((target - sp.p) * w * w - sp.v * 2 * z * w) * h
		sp.p += sp.v * h
	end
end
S.ugp, S.ugo = { p = Vector3.zero, v = Vector3.zero }, { p = Vector3.zero, v = Vector3.zero }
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
local OUT_POS, OUT_ROT = Vector3.new(0.1, -0.72, 0.22), Vector3.new(-44, 10, -20)
local function backOut(u)
	local s = 1.1
	u -= 1
	return 1 + u * u * ((s + 1) * u + s)
end
local function drawAmount(now)
	if S.holsterAt then
		local u = math.clamp((now - S.holsterAt) / HOLSTER_T, 0, 1)
		return u * u, u >= 1
	end
	local u = math.clamp((now - (S.drawAt or -10)) / DRAW_T, 0, 1)
	return 1 - backOut(u), false
end
local function drawRot(a)
	return CFrame.Angles(math.rad(OUT_ROT.X * a), math.rad(OUT_ROT.Y * a), math.rad(OUT_ROT.Z * a))
end
local function drawing()
	return S.holsterAt ~= nil or os.clock() - (S.drawAt or -10) < DRAW_T * 0.8
end
local function holsterDone()
	S.holsterAt = nil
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
	puff:Emit(2)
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
	S.rp.v += Vector3.new((math.random() - 0.5) * 0.4, 0.5, 4.4 * first)
	S.rr.v += Vector3.new(3.9 * first, S.drift * 1.5 + (math.random() - 0.5) * 1.6, (math.random() - 0.5) * 2.8) -- one hand: a bit snappier
	S.heat = math.min(S.heat + 1, 14)
	if os.clock() < S.smokeAlive then
		barrel.TimeScale = 5
		barrel.Acceleration = camera.CFrame.LookVector * 30 + Vector3.new(0, 3, 0)
		S.blow = os.clock() + 0.16
		S.smokeAlive = 0
	end
	S.cam.v += Vector3.new(math.rad(20 * first), math.rad((math.random() - 0.5) * 22), 0)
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

RunService:BindToRenderStep("GunViewModel", Enum.RenderPriority.Camera.Value + 1, function(dt)
	if not S.equipped and not S.holsterAt then return end
	local ch = player.Character
	local hum = ch and ch:FindFirstChildOfClass("Humanoid")
	if not hum or hum.Health <= 0 then
		vm.Parent = nil
		return
	end
	local drawA, holstered = drawAmount(os.clock())
	if holstered or (not S.holsterAt and os.clock() < S.drawAt) then
		if holstered then
			holsterDone()
		end
		vm.Parent = nil
		return
	end
	if vm.Parent ~= camera then
		vm.Parent = camera
	end
	if not TUNE.viewCF then camera.CFrame = camera.CFrame * S.shake:Inverse() end
	local now = os.clock()
	S.bloom = math.max(0, S.bloom - CFG.SpreadRecover * dt)
	if S.lastLook then
		local d = camera.CFrame:VectorToObjectSpace(S.lastLook)
		S.sw.p += Vector3.new(d.Y * 0.15, -d.X * 0.15, 0)
		S.sw.p = Vector3.new(math.clamp(S.sw.p.X, -SW_MAX, SW_MAX), math.clamp(S.sw.p.Y, -SW_MAX, SW_MAX), 0)
	end
	local gap = 60 / CFG.RPM
	if (S.firing or S.tap) and S.equipped and not drawing() and not S.reloading and S.ammo > 0 and now >= (S.nextShot or 0) then
		S.nextShot = (now - (S.nextShot or 0) < gap) and S.nextShot + gap or now + gap
		shoot()
	elseif S.firing and S.ammo <= 0 and not S.reloading and now - S.lastShot > 0.2 then
		if S.tap and S.equipped and not drawing() then dryClick() end
		reload()
	end
	S.tap = false
	S.lastLook = camera.CFrame.LookVector
	spring(S.rp, 600, dt)
	spring(S.rr, 470, dt)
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
	spring(S.cam, 220, dt)
	spring(S.vk, 150, dt)
	spring(S.sw, 120, dt)
	local hum = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
	local rootP = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
	local rv = rootP and rootP.AssemblyLinearVelocity or Vector3.zero
	local planar = Vector3.new(rv.X, 0, rv.Z).Magnitude
	local moving = hum and (hum.MoveDirection.Magnitude > 0.1 or planar > 1) and hum.FloorMaterial ~= Enum.Material.Air
	S.sprint = player:GetAttribute("Sprint") == true
	S.bobA += ((moving and not S.reloading and bobAmp(planar) or 0) - S.bobA) * math.min(1, dt * 8)
	S.bob += dt * stepRate(planar)
	local bob = CFrame.new(math.sin(S.bob) * 0.0009 * S.bobA, (math.cos(2 * S.bob) - 1) * 0.0022 * S.bobA, 0)
	local RW, handG, magCF, magT
	S.rdrop = 0
	if S.reloading then
		MAG_OFF, MAG_ROT, RL_SPEED = TUNE.magOff, TUNE.magRot, TUNE.speed
		local t = (now - S.reloadStart) * RL_SPEED
		if TUNE.freeze then -- TEMP tuner: hold the reload at one moment
			t = TUNE.freeze
			S.reloadStart = now - t / RL_SPEED
		end
		TUNE.t = t
		if TUNE.magP ~= MAG_P or TUNE.magR ~= MAG_R then
			MAG_P, MAG_R = TUNE.magP, TUNE.magR
			POS_K, ORI_K = poseKeys()
		end
		local function once(key, at)
			if t >= at and not S.played[key] then
				S.played[key] = true
				return true
			end
			return false
		end
		if once("mo", RL.magOut) then
			play("MagOut", 0.97 + math.random() * 0.06)
			table.insert(S.th, { os.clock(), 0.04, Vector3.new(0, -0.006, 0), Vector3.new(-0.7, 0, (math.random() - 0.5) * 0.5) })
		end
		if once("drop", RL.drop) then
			dropMag()
		end
		if once("new", RL.newMag) then
			setMagHidden(false)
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
			table.insert(S.th, { os.clock(), 0.05, Vector3.new(-0.006, 0.02, 0.006), Vector3.new(2.4, (math.random() - 0.5) * 0.8, (math.random() - 0.5) * 1.0) })
		end
		if TUNE.freeze then setMagHidden(t >= RL.drop and t < RL.newMag) end
		if t >= RL.done then
			S.reloading = false
			S.empty = false
			refreshAmmo()
		else
			local K = TUNE.trk
			S.gpT, S.goT = sampleK(POS_K, t) + offAt(K.gun, t, RL.done), sampleK(ORI_K, t) + offAt(K.gunR, t, RL.done)
			handG = path(HAND_T, t)
			S.rdrop = weightAt(POSE_W, t)
			magT = t
		end
	end
	local HOLD_U = holdU()
	chase(S.ugp, S.reloading and S.gpT or Vector3.zero, 21, 0.85, dt)
	chase(S.ugo, S.reloading and S.goT or Vector3.zero, 18, 0.82, dt)
	if S.ugp.p.Magnitude > 1e-4 or S.ugo.p.Magnitude > 1e-3 then
		local o = S.ugo.p
		RW = (RW or HOLD_U) * CFrame.new(S.ugp.p) * GC0 * CFrame.fromOrientation(math.rad(o.X), math.rad(o.Y), math.rad(o.Z)) * GC0_INV
	end
	local target = RW or HOLD_U
	S.wsm = S.wsm and S.wsm:Lerp(target, 1 - math.exp(-dt * 22)) or target
	local W = S.wsm
	if #S.th > 0 then
		local tp, tr = Vector3.zero, Vector3.zero
		local nowT = os.clock()
		for i = #S.th, 1, -1 do
			local h = S.th[i]
			local e = nowT - h[1]
			if e > h[2] * 8 then
				table.remove(S.th, i)
			else
				local k = (e / h[2]) * math.exp(1 - e / h[2])
				tp += h[3] * k
				tr += h[4] * k
			end
		end
		W = W * CFrame.new(tp) * PIVOT * CFrame.Angles(math.rad(tr.X), math.rad(tr.Y), math.rad(tr.Z)) * PIVOT:Inverse()
	end
	root.CFrame = (TUNE.viewCF or camera.CFrame) * CFrame.new(OUT_POS * drawA) * bob * W * PIVOT * drawRot(drawA) * CFrame.Angles(S.sw.p.X, S.sw.p.Y, 0) * CFrame.Angles(S.rr.p.X, S.rr.p.Y, S.rr.p.Z) * PIVOT:Inverse() * CFrame.new(S.rp.p)
	for _, m in pairs(motors) do
		m.Transform = REST
	end
	local be = os.clock() - (S.boltAt or -1)
	local bk = be < 0.022 and be / 0.022 or (be < 0.052 and 1 - (be - 0.022) / 0.03 or 0)
	motors.Charge.Transform = CFrame.new(0, 0, 0.05 * bk) -- cocking knob rides back with the bolt on every shot
	motors.RightArm.Transform = RC0_INV * rightArm(W, S.rdrop)
	if magT then
		-- tuner keys for the left hand and the mag are in SCREEN axes (X = left/right, Y = up/down, Z = in/out)
		local gr, K = (W * GC0).Rotation, TUNE.trk
		handG += gr:VectorToObjectSpace(offAt(K.hand, magT, RL.done))
		magCF = magOffset(magT, handG)
		local mo, mr = offAt(K.mag, magT, RL.done), offAt(K.magR, magT, RL.done)
		if magCF or mo.Magnitude > 1e-4 or mr.Magnitude > 1e-3 then
			local base = magCF or MAG_C0
			local rc = gr:Inverse() * CFrame.fromOrientation(math.rad(mr.X), math.rad(mr.Y), math.rad(mr.Z)) * gr
			magCF = CFrame.new(base.Position + gr:VectorToObjectSpace(mo)) * rc * base.Rotation
		end
	end
	motors.LeftArm.Transform = LC0_INV * armTo(handG or PARK, W)
	lArm.LocalTransparencyModifier = handG and 0 or 1
	if magCF then motors.Mag.Transform = MAG_C0_INV * magCF end
	local vkNow, vkLast = S.vk.p, S.vkApplied or Vector3.zero
	S.vkApplied = vkNow
	S.shake = CFrame.Angles(S.cam.p.X, S.cam.p.Y, 0)
	if not TUNE.viewCF then
		camera.CFrame *= CFrame.Angles(math.rad(vkNow.X - vkLast.X), math.rad(vkNow.Y - vkLast.Y), 0)
		camera.CFrame = camera.CFrame * S.shake
	end
end)

local function equip(on)
	if on == S.equipped then return end
	S.equipped = on
	if on then
		local lead = player:GetAttribute("Holding") and 0 or FIST_LEAD
		player:SetAttribute("Holding", true)
		local until_ = player:GetAttribute("GunHolsterUntil") or 0
		S.holsterAt = nil
		S.drawAt = math.max(os.clock() + lead, until_)
		vm.Parent = camera
	else
		S.holsterAt = os.clock()
		player:SetAttribute("GunHolsterUntil", os.clock() + HOLSTER_T)
	end
	if not on then
		S.firing = false
		S.reloading = false
		S.empty = false
		S.magHidden = nil
		setMagHidden(false)
		for _, m in pairs(motors) do m.Transform = REST end
		S.wsm = nil
		S.ugp.p, S.ugp.v, S.ugo.p, S.ugo.v = Vector3.zero, Vector3.zero, Vector3.zero, Vector3.zero
		table.clear(S.th)
		camera.CFrame = camera.CFrame * S.shake:Inverse()
		S.shake = CFrame.new()
		S.vk.p, S.vk.v, S.vkApplied = Vector3.zero, Vector3.zero, nil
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
