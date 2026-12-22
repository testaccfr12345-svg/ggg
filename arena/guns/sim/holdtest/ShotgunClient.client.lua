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

local TOOL_NAME = "Remington 870"
local GUN_NAME = "R870"
local CFG = {
	Mag = 6,
	Reserve = 500,
	Pellets = 8,
	Spread = 3.4,
	SpreadMove = 1.2,
	SpreadAir = 3,
	Range = 300,
	Skin = Color3.fromRGB(234, 184, 146),
	Flash = { "rbxassetid://129601674159879", "rbxassetid://100601335369827", "rbxassetid://78303964923788", "rbxassetid://106897958959119", "rbxassetid://121086473214481" },
	FlashSide = { "rbxassetid://105351628561684", "rbxassetid://73008001060642", "rbxassetid://71064639702569", "rbxassetid://131209131786921" },
	Glow = "rbxassetid://78615440676567",
	Spark = "rbxassetid://115254309039535",
	Smoke = "rbxassetid://115713613702198",
}
local SFX = {
	Shot = "rbxassetid://132910718554322", -- SPAS-12 (old pick Saiga-12: 107337274148741)
	Tail = "rbxassetid://128307833126881",
	PumpBack = "rbxassetid://93253659271157", -- R1 (user pick): real Remington 870 rack, freesound 755495, back stroke
	PumpFwd = "rbxassetid://119322001360049", -- R1 forward stroke
	ShellIn = "rbxassetid://115301073608375", -- our original shell insert (user: keep it)
	Dry = "rbxassetid://79215911493437",
}

local S = { cam = Motion.vec(), vk = Motion.vec(), vkApplied = nil, shake = CFrame.new(), bob = 0, bobA = 0, equipped = false, firing = false, tap = false, reloading = false, rl = nil, ammo = CFG.Mag, reserve = CFG.Reserve, lastShot = 0, heat = 0, smokeAlive = 0, blow = nil, holsterAt = nil, drawAt = -10, pumpAt = -10, pumpEv = {}, spent = false, clickAt = 0, lift = 0 }

local vm = ReplicatedStorage:WaitForChild("R870_Viewmodel"):Clone()
vm.Name = "ShotgunVM"
for _, d in ipairs(vm:GetDescendants()) do
	if d:IsA("AnimationController") or d.Name == "ReviewLight" then d:Destroy() end
end
local root = vm:WaitForChild("HumanoidRootPart")
local handle = vm:WaitForChild("Gun")
local muzzle = handle:WaitForChild("Muzzle")
local muzzleTip = handle:WaitForChild("MuzzleTip")
local portAtt = handle:WaitForChild("Bolt")
local loadAtt = handle:WaitForChild("LoadPort")
local pumpAtt = handle:WaitForChild("PumpGrip")
local motors = { Gun = root:WaitForChild("Gun"), Pump = handle:WaitForChild("Pump"), LeftArm = handle:WaitForChild("LeftArm"), RightArm = handle:WaitForChild("RightArm") }
root.Anchored = true

local function emitter(texture)
	local pe = Instance.new("ParticleEmitter")
	pe.Texture = texture
	pe.LightEmission = 1
	pe.LightInfluence = 0
	pe.Rate = 0
	pe.Speed = NumberRange.new(0)
	pe.Lifetime = NumberRange.new(0.05)
	pe.Rotation = NumberRange.new(0, 360)
	pe.LockedToPart = true
	pe.Parent = muzzle
	return pe
end
local core = emitter(CFG.Flash[1])
core.Color = ColorSequence.new(Color3.fromRGB(255, 236, 190), Color3.fromRGB(255, 170, 80))
local fire = emitter(CFG.Flash[2]) -- big orange 12-gauge fireball behind the core
fire.Lifetime = NumberRange.new(0.045, 0.06)
fire.Color = ColorSequence.new(Color3.fromRGB(255, 160, 60), Color3.fromRGB(230, 90, 30))
fire.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.15), NumberSequenceKeypoint.new(1, 0.9) })
local glow = emitter(CFG.Glow)
glow.Lifetime = NumberRange.new(0.09)
glow.Color = ColorSequence.new(Color3.fromRGB(255, 170, 90))
glow.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.3), NumberSequenceKeypoint.new(1, 1) })
local sparks = emitter(CFG.Spark)
sparks.LockedToPart = false
sparks.Speed = NumberRange.new(20, 40)
sparks.Lifetime = NumberRange.new(0.06, 0.18)
sparks.SpreadAngle = Vector2.new(20, 20)
sparks.Color = ColorSequence.new(Color3.fromRGB(255, 210, 120), Color3.fromRGB(255, 120, 40))
sparks.Drag = 8
sparks.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.05), NumberSequenceKeypoint.new(1, 0.01) })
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
local side2 = side:Clone() -- second, shorter and wider flame layer so the side view is full, not a thin streak
side2.Color = ColorSequence.new(Color3.fromRGB(255, 170, 80))
side2.Parent = handle
local light = Instance.new("PointLight")
light.Color = Color3.fromRGB(255, 180, 90)
light.Range = 18
light.Brightness = 0
light.Shadows = false
light.Parent = muzzle
local barrel = Instance.new("ParticleEmitter")
barrel.Texture = CFG.Smoke
barrel.Color = ColorSequence.new(Color3.fromRGB(205, 206, 210))
barrel.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.15, 0.74), NumberSequenceKeypoint.new(0.6, 0.86), NumberSequenceKeypoint.new(1, 1) })
barrel.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.03), NumberSequenceKeypoint.new(0.5, 0.12), NumberSequenceKeypoint.new(1, 0.24) })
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
puff.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.05), NumberSequenceKeypoint.new(1, 0.36) })
puff.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.15, 0.76), NumberSequenceKeypoint.new(1, 1) })
puff.Lifetime = NumberRange.new(0.8)
puff.Speed = NumberRange.new(0.15, 0.35)
puff.SpreadAngle = Vector2.new(10, 10)
puff.Acceleration = Vector3.new(0, 0.5, 0)
puff.Rotation = NumberRange.new(0, 360)
puff.LightEmission = 0
puff.LightInfluence = 0.6
puff.Rate = 0
puff.LockedToPart = true
puff.Parent = muzzle

local function newSound(id, vol)
	local s = Instance.new("Sound")
	s.SoundId = id
	s.Volume = vol
	s.Parent = SoundService
	return s
end
local shotSound = newSound(SFX.Shot, 1.6)
local tailSound = newSound(SFX.Tail, 0.2)
local dry = newSound(SFX.Dry, 0.6)
local function sfx(id, vol, pitch)
	local s = Instance.new("Sound")
	s.SoundId = id
	s.Volume = vol
	s.PlaybackSpeed = pitch or (0.97 + math.random() * 0.06)
	s.Parent = SoundService
	s:Play()
	Debris:AddItem(s, 2)
end
local function dryClick()
	if os.clock() - S.clickAt < 0.25 then return end
	S.clickAt = os.clock()
	dry.PlaybackSpeed = 0.95 + math.random() * 0.1
	dry.TimePosition = 0
	dry:Play()
end

local FXF = ReplicatedStorage:WaitForChild("GunFX")
local function shellModel(anchored)
	-- Blender-made fired 12 gauge shell: red hull with the opened star crimp + brass head (length along X, head on +X)
	local hull = FXF.Shell12Hull:Clone()
	local head = FXF.Shell12Head:Clone()
	hull.Name, head.Name = "Casing", "Casing"
	for _, p in ipairs({ hull, head }) do
		p.Anchored = anchored
		p.CanCollide = false
		p.CanQuery = false
		p.CanTouch = false
		p.CastShadow = false
		p.Massless = p == head
	end
	head.CFrame = hull.CFrame * CFrame.new(0.1397, 0, 0)
	if not anchored then
		local w = Instance.new("WeldConstraint")
		w.Part0 = hull
		w.Part1 = head
		w.Parent = hull
	end
	head.Parent = hull
	return hull, head
end
local casings = {}
local function eject()
	local cam = camera.CFrame
	local at = portAtt.WorldPosition + cam.RightVector * 0.03
	local c, hd = shellModel(false)
	c.CFrame = CFrame.lookAt(at, at + cam.RightVector) * CFrame.Angles(0, math.rad(90), 0)
	hd.CFrame = c.CFrame * CFrame.new(0.1397, 0, 0)
	local rootP = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
	local base = rootP and rootP.AssemblyLinearVelocity or Vector3.zero
	c.Parent = workspace
	c.AssemblyLinearVelocity = base + cam.RightVector * (8 + math.random() * 3) + cam.UpVector * (6 + math.random() * 2.5) - cam.LookVector * (1 + math.random())
	c.AssemblyAngularVelocity = cam.UpVector * (10 + math.random() * 8) + cam.LookVector * ((math.random() - 0.5) * 10)
	casings[c] = os.clock()
end
RunService.Heartbeat:Connect(function()
	local now = os.clock()
	for c, born in casings do
		local _, onScreen = camera:WorldToViewportPoint(c.Position)
		if not onScreen or now - born > 1.4 or not c.Parent then
			casings[c] = nil
			c:Destroy()
		end
	end
end)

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
local GUN_C0 = motors.Gun.C0
local GUN_C0_INV = GUN_C0:Inverse()
local TIP_DIR = (muzzleTip.Position - muzzle.Position).Unit
local lArm, rArm = motors.LeftArm.Part1, motors.RightArm.Part1
local RIGHT_C0 = motors.RightArm.C0
local RLEN = rArm.Size.Y
lArm.Size *= 0.5
rArm.Size *= 0.702
for _, a in ipairs({ lArm, rArm }) do
	a.Color = CFG.Skin
	a.Material = Enum.Material.SmoothPlastic
	a.Anchored = true
	local m = a:FindFirstChildOfClass("SpecialMesh") or Instance.new("SpecialMesh")
	m.MeshType = Enum.MeshType.FileMesh
	m.MeshId = "rbxasset://fonts/leftarm.mesh"
	m.Scale = a.Size * Vector3.new(1, 0.5, 1)
	m.Parent = a
end
motors.LeftArm:Destroy()
motors.RightArm:Destroy()
motors.LeftArm, motors.RightArm = nil, nil
local RSHIFT = CFrame.new(0, (RLEN - rArm.Size.Y) / 2, 0)
local L_HALF, R_HALF = lArm.Size.Y / 2, rArm.Size.Y / 2
-- ===== rig facts. gun space = inside the invisible "Gun" part, view space = in front of the camera =====
local HOLD = CFrame.new(-0.2425, 0.0635, 0.0678, 0.9988, -0.0328, -0.0366, 0.0346, 0.9983, 0.0475, 0.0350, -0.0487, 0.9982)
local ROLLP = V3(0.29, -0.54, -0.36)
local TILT = CFrame.new(ROLLP) * CFrame.Angles(math.rad(-1), math.rad(-5), 0) * CFrame.Angles(0, 0, math.rad(-5)) * CFrame.new(-ROLLP)
local PIVOT = V3(0.42, -0.72, -0.5) -- the gun turns around this point (grip / shoulder)
local GUN_REST = CFrame.new(0.29, -0.5401, -0.36, -0.00455, 0.00833, -0.04351, 0.99901) -- the gun at the hold (view space)
local PUMP_HAND = V3(0.040, 0.056, -1.178) -- left hand on the pump (gun space)
local L_LEN = L_HALF - 0.07
local L_LOW = V3(-0.24, -1.45, -0.95) -- left hand below the picture (view space)
local SH_HI, SH_LO, L_REST -- left elbow at the pump, left elbow while loading, left arm at the hold (view space)
do
	local restArm = CFrame.new(-0.1916, -0.4165, -0.6440, 0.9288, 0.2885, 0.2324, -0.3586, 0.5424, 0.7598, 0.0931, -0.7890, 0.6072)
	SH_HI = TILT * HOLD * GUN_C0 * (restArm.Position - restArm.UpVector * L_HALF)
	SH_LO = TILT * HOLD * GUN_C0 * V3(-0.37, -1.24, 0.63)
	local hand = GUN_REST * (PUMP_HAND + V3(-0.030, -0.050, -0.020))
	local dir = (hand - SH_HI).Unit
	local x = GUN_REST:VectorToWorldSpace(restArm.RightVector)
	x = (x - dir * x:Dot(dir)).Unit
	L_REST = CFrame.fromMatrix(hand - dir * L_LEN, x, dir)
end
local HOLDS = { -- TEMP hold test
	A = { d = V3(0.0300, 0.0200, -0.1500), r = V3(2.0000, 2.0000, 0.0000), el = V3(-0.9000, -1.6000, -0.5500) },
	B = { d = V3(-0.0500, 0.0800, -0.0600), r = V3(-2.0000, -2.0000, 5.0000), el = V3(-0.9500, -1.6000, -0.5500) },
}
local PIVOT0, REST0, SH_HI0 = PIVOT, GUN_REST, SH_HI
local function useHold(name)
	local h = HOLDS[name]
	PIVOT, GUN_REST, SH_HI = PIVOT0, REST0, SH_HI0
	if h then
		PIVOT = PIVOT0 + h.d
		GUN_REST = CFrame.new(PIVOT) * CFrame.Angles(math.rad(h.r.X), math.rad(h.r.Y), math.rad(h.r.Z)) * CFrame.new(-PIVOT0) * REST0
		SH_HI = h.el
	end
	local hand = GUN_REST * (PUMP_HAND + V3(-0.030, -0.050, -0.020))
	local dir = (hand - SH_HI).Unit
	local x = GUN_REST:VectorToWorldSpace(V3(0.9288, -0.3586, 0.0931))
	x = (x - dir * x:Dot(dir)).Unit
	L_REST = CFrame.fromMatrix(hand - dir * L_LEN, x, dir)
end

-- ===== pump =====
-- measured on 7 shooters: the stroke takes 0.09 s back and 0.07 s forward at almost constant speed with a hard stop and a small bounce,
-- in between the hand holds it for 0.1 s. The clacks of the recordings land exactly on the stops: back stop 0.233 s, front stop 0.400 s
-- (the sounds start earlier by their own lead)
local PUMP_LEN, PUMP_BUSY = 0.70, 16 / 30 -- how long the hands move, how long the next shot has to wait (as before)
local PUMP_EV = { back = 0.133, eject = 0.2, fwd = 0.295, home = 0.4 }
local SHELL_IN_LEAD = 0 -- original insert sound plays right as the shell goes in
local PUMP = {
	slide = Motion.path({ { 0, 0 }, { 0.138, 0, "rest" }, { 0.165, 0.040 }, { 0.215, 0.195 }, { 0.233, 0.240, "hit" }, { 0.248, 0.230 }, { 0.268, 0.239 }, { 0.312, 0.240 }, { 0.330, 0.247 }, { 0.348, 0.205 }, { 0.386, 0.055 }, { 0.400, 0, "hit" }, { 0.424, 0.024 }, { 0.458, 0, "rest" } }),
	-- the whole gun answers every stroke: dragged back, right and down at the rear stop, thrown forward and left at the front stop, then it sinks
	-- into the hand and settles (times are a bit early, the springs behind it are late by the same amount)
	pos = Motion.path({ { 0, ZERO }, { 0.09, V3(0, 0.003, -0.006) }, { 0.150, V3(0.002, -0.002, 0.008) }, { 0.215, V3(0.015, -0.014, 0.046) }, { 0.245, V3(0.021, -0.026, 0.060) }, { 0.285, V3(0.014, -0.018, 0.044) }, { 0.322, V3(0.013, -0.017, 0.048) }, { 0.372, V3(-0.006, 0.002, 0.002) }, { 0.402, V3(-0.020, 0.005, -0.026) }, { 0.445, V3(-0.010, -0.017, -0.010) }, { 0.520, V3(-0.002, -0.007, 0.002) }, { 0.620, ZERO }, { 0.700, ZERO } }),
	rot = Motion.path({ { 0, ZERO }, { 0.08, V3(-0.4, 0.1, 0.7) }, { 0.150, V3(1.0, -0.5, -2.0) }, { 0.235, V3(3.0, -1.8, -6.6) }, { 0.285, V3(2.0, -1.2, -4.6) }, { 0.322, V3(2.2, -1.4, -5.2) }, { 0.380, V3(-0.4, 0.3, 0.6) }, { 0.412, V3(-1.8, 0.8, 2.6) }, { 0.460, V3(0.6, 0.1, -0.4) }, { 0.540, V3(-0.2, 0, 0.2) }, { 0.640, ZERO }, { 0.700, ZERO } }),
	head = Motion.path({ { 0, ZERO }, { 0.12, V3(0.10, 0, -0.35) }, { 0.233, V3(0.45, 0, -0.75) }, { 0.300, V3(0.20, 0, -0.50) }, { 0.400, V3(-0.40, 0, 0.20) }, { 0.470, V3(-0.15, 0, 0.22) }, { 0.600, ZERO }, { 0.700, ZERO } }),
}
local pieces = {}
do
	local src = ReplicatedStorage:WaitForChild("R870_Arms")
	for _, n in ipairs({ "Shell", "ShellHead" }) do
		local p = src:WaitForChild(n):Clone()
		p.Anchored = true
		p.CanCollide = false
		p.CanQuery = false
		p.CanTouch = false
		p.CastShadow = false
		p.Transparency = 1
		p.Parent = vm
		pieces[n] = p
	end
end
local lifterMotor = handle:FindFirstChild("Lifter")
-- the body behind the gun: breathing, lag, inertia / recoil / knocks from hands, pump stops and shells
local life = Motion.life({ seed = 5 })
local kick = Motion.kick({ posHz = 5.75, posZ = 0.50, rotHz = 5.75, rotZ = 0.50, armHz = 1.48, armZ = 0.67 }) -- up at once, floats high for a moment, sinks back
local knock = Motion.kick({ posHz = 6.0, posZ = 0.42, rotHz = 5.4, rotZ = 0.42 })
local loadP, loadR, loadZ = Motion.num(), Motion.num(), Motion.num() -- gun into the loading pose: place, turn, roll (each a bit later)
local pressP, pressR = Motion.vec(), Motion.vec() -- how the shells push the gun around
local strokeP, strokeR = Motion.vec(), Motion.vec() -- how the pump throws it around
local grip = Motion.glide(0) -- left hand: 0 = below the picture, 1 = on the gun
local elbow = Motion.glide(0) -- left elbow: 0 = pumping, 1 = loading
local wrist = Motion.num() -- twist of the left forearm
local handover = Motion.blend(3.6)
local head = Motion.head() -- the camera leans with the work and feels the knocks
local function wob(a) -- small random part, so no two are the same
	return (math.random() - 0.5) * 2 * a
end
local DRAW_T, HOLSTER_T, FIST_LEAD = 0.5, 0.24, 0.07
local draw = Motion.draw(V3(0.1, -0.72, 0.22), deg(-44, 10, -20))
local function drawing()
	return S.holsterAt ~= nil or os.clock() - (S.drawAt or -10) < DRAW_T * 0.8
end
local function holsterDone()
	S.holsterAt, S.held = nil, nil
	S.pumpAt = -10
	local ch = player.Character
	if not (ch and ch:FindFirstChildOfClass("Tool")) then
		player:SetAttribute("Holding", nil)
	end
end
local PUMP_DELAY = 0.4
local function pumping()
	return os.clock() - S.pumpAt < PUMP_BUSY
end

local function reload()
	if S.reloading or S.ammo >= CFG.Mag or S.reserve <= 0 or not S.equipped or drawing() or pumping() then return end
	S.reloading = true
	S.rl = { stage = "in", t0 = os.clock(), rack = S.ammo <= 0, stop = false, n = 0, ev = {}, pace = 1, side = ZERO }
	elbow:to(1, 0.34, 0.02)
	refreshAmmo()
end

local function hookHUD()
	local hud = player:WaitForChild("PlayerGui"):WaitForChild("HitHUD", 60)
	if not hud then return end
	hud:WaitForChild("FireDown").Event:Connect(function()
		if S.equipped then
			S.firing, S.tap = true, true
			if S.rl and S.ammo > 0 then
				S.rl.stop = true
				S.queued = true
			end
		end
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
		kids[1]:Destroy()
	end
	local n = hit.Normal
	local up = math.abs(n.Y) > 0.95 and Vector3.xAxis or Vector3.yAxis
	local size = 0.2 + math.random() * 0.08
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
local function impact(pos, normal, n)
	local a = Instance.new("Attachment")
	a.WorldCFrame = CFrame.lookAt(pos, pos + normal)
	a.Parent = workspace.Terrain
	local pe = Instance.new("ParticleEmitter")
	pe.Texture = CFG.Spark
	pe.LightEmission = 1
	pe.Speed = NumberRange.new(6, 14)
	pe.Lifetime = NumberRange.new(0.06, 0.14)
	pe.SpreadAngle = Vector2.new(40, 40)
	pe.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.05), NumberSequenceKeypoint.new(1, 0.01) })
	pe.EmissionDirection = Enum.NormalId.Front
	pe.Rate = 0
	pe.Parent = a
	pe:Emit(n)
	local dust = Instance.new("ParticleEmitter")
	dust.Texture = CFG.Smoke
	dust.Color = ColorSequence.new(Color3.fromRGB(190, 186, 176))
	dust.Speed = NumberRange.new(0.6, 1.4)
	dust.Lifetime = NumberRange.new(0.4, 0.7)
	dust.SpreadAngle = Vector2.new(25, 25)
	dust.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.1), NumberSequenceKeypoint.new(1, 0.4) })
	dust.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.6), NumberSequenceKeypoint.new(1, 1) })
	dust.EmissionDirection = Enum.NormalId.Front
	dust.Rate = 0
	dust.Parent = a
	dust:Emit(2)
	Debris:AddItem(a, 1)
end

local function muzzleFlash()
	core.Texture = CFG.Flash[math.random(1, #CFG.Flash)]
	local s = 0.8 + math.random() * 0.3
	core.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, s), NumberSequenceKeypoint.new(1, s * 1.25) })
	core:Emit(1)
	core.Texture = CFG.Flash[math.random(1, #CFG.Flash)]
	core.Size = NumberSequence.new(s * (0.55 + math.random() * 0.25))
	core:Emit(1)
	fire.Texture = CFG.Flash[math.random(1, #CFG.Flash)]
	local f = s * (1.35 + math.random() * 0.3)
	fire.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, f * 0.8), NumberSequenceKeypoint.new(1, f * 1.2) })
	fire:Emit(1)
	local g = 1.7 + math.random() * 0.5
	glow.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, g), NumberSequenceKeypoint.new(1, g * 1.3) })
	glow:Emit(1)
	sparks:Emit(math.random(10, 18))
	side.Texture = CFG.FlashSide[math.random(1, #CFG.FlashSide)]
	side2.Texture = CFG.FlashSide[math.random(1, #CFG.FlashSide)]
	local w = 0.3 + math.random() * 0.12
	side.Width0 = w
	side.Width1 = w * (0.55 + math.random() * 0.35)
	side2.Width0 = w * 1.35
	side2.Width1 = w * 0.9
	muzzleTip.Position = muzzle.Position + TIP_DIR * (0.75 + math.random() * 0.35)
	side.Enabled, side2.Enabled = true, true
	light.Brightness = 8 + math.random() * 2
	task.delay(1 / 40, function()
		side2.Enabled = false
	end)
	task.delay(1 / 25, function()
		side.Enabled = false
		light.Brightness = 2
	end)
	task.delay(1 / 15, function()
		light.Brightness = 0
	end)
end

local function shoot()
	S.ammo -= 1
	S.lastShot = os.clock()
	S.pumpAt = os.clock() + PUMP_DELAY -- let the shot ring out before racking
	S.pumpEv = {}
	S.spent = true
	refreshAmmo()
	remote:FireServer("shot")
	local char = player.Character
	params.FilterDescendantsInstances = { char, vm }
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	local moving = hum and hum.MoveDirection.Magnitude > 0.1
	local air = hum and hum.FloorMaterial == Enum.Material.Air
	local cone = math.rad(CFG.Spread + (moving and CFG.SpreadMove or 0) + (air and CFG.SpreadAir or 0))
	local cf = camera.CFrame
	local hits, marks = {}, 0
	for _ = 1, CFG.Pellets do
		local a = math.random() * math.pi * 2
		local d = math.sqrt(math.random()) * cone
		local dir = (cf * CFrame.Angles(math.sin(a) * d, math.cos(a) * d, 0)).LookVector * CFG.Range
		local hit = workspace:Raycast(cf.Position, dir, params)
		if hit then
			local model = hit.Instance:FindFirstAncestorOfClass("Model")
			local h = model and model:FindFirstChildOfClass("Humanoid")
			if h then
				local e = hits[model] or { n = 0, head = 0, hit = hit }
				e.n += 1
				if hit.Instance.Name == "Head" or hit.Instance.Name == "HeadHitbox" then e.head += 1 end
				hits[model] = e
			elseif marks < 5 then
				marks += 1
				impact(hit.Position, hit.Normal, 3)
				hole(hit)
			end
		end
	end
	for model, e in pairs(hits) do
		remote:FireServer("hit", model, e.head > 0, cf.Position, e.hit.Position, e.hit.Instance, e.hit.Normal, e.n, e.head)
	end
	local c = shotSound:Clone()
	c.PlaybackSpeed = 0.96 + math.random() * 0.08
	c.Parent = SoundService
	c:Play()
	Debris:AddItem(c, 2)
	task.delay(0.06, function()
		tailSound.PlaybackSpeed = 0.84 + math.random() * 0.05
		tailSound.TimePosition = 0
		tailSound:Play()
	end)
	muzzleFlash()
	puff:Emit(9)
	local side = math.random() < 0.5 and -1 or 1
	kick:hit(V3(wob(0.0032), -0.0015, 0.0896), V3(0.0880, wob(0.018), 0), V3(0, 0.0040, 0.1168), V3(0.1146, wob(0.010), side * 0.016 + wob(0.014))) -- same peaks as the tuned recoil
	head:shot(0.45, 0, side * 0.55)
	head:hit(0, 0, side * 0.9)
	S.heat = math.min(S.heat + 4, 14)
	if os.clock() < S.smokeAlive then
		barrel.TimeScale = 5
		barrel.Acceleration = camera.CFrame.LookVector * 30 + Vector3.new(0, 3, 0)
		S.blow = os.clock() + 0.16
		S.smokeAlive = 0
	end
	S.cam.v += Vector3.new(math.rad(48), math.rad(wob(11)), 0)
	S.vk.v += Vector3.new(36, (math.random() - 0.5) * 12, 0)
	camera.CFrame *= CFrame.Angles(math.rad(0.9), math.rad((math.random() - 0.5) * 0.4), 0)
end

UserInputService.InputBegan:Connect(function(i, gp)
	if not S.equipped or gp then return end
	if i.UserInputType == Enum.UserInputType.MouseButton1 then
		S.firing, S.tap = true, true
		if S.rl and S.ammo > 0 then
			S.rl.stop = true
			S.queued = true
		end
	end
	if i.KeyCode == Enum.KeyCode.R then reload() end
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

local PORT_G = loadAtt.Position
local LOAD_PIV = CFrame.new(PORT_G)
local SHELL_KEYS = {
	{ 0, Vector3.new(-0.530, -0.930, -0.290) },
	{ 0.200, Vector3.new(-0.020, -0.260, -0.340) },
	{ 0.290, Vector3.new(0.000, 0.060, -0.400) },
	{ 0.410, Vector3.new(0.000, 0.060, -0.560) },
	{ 0.460, Vector3.new(0.000, 0.055, -0.560) },
	{ 0.580, Vector3.new(-0.070, -0.280, -0.440) },
	{ 0.700, Vector3.new(-0.530, -0.930, -0.290) },
}
local TUNE = {
	keys = SHELL_KEYS,
	shell = Vector3.new(0.330, 0.110, -0.060),
	push = Vector3.new(0.000, 0.030, -0.060),
	rot = Vector3.new(26.000, 18.000, -54.000),
	move = Vector3.new(-0.120, 0.170, 0.060),
	speed = 0.95,
	insertT = 0.38,
	goneT = 0.41,
	freeze = nil,
	rpos = Vector3.new(0.350, 0.200, 0.650),
	rrot = Vector3.new(1.500, 0.500, 0.000),
	lift = 22,
	inC = Vector3.new(0.006, 0.200, -0.470),
	deepC = Vector3.new(0.006, 0.170, -0.600),
	hpos = Vector3.new(0.000, 0.000, 0.000),
	hrot = Vector3.new(0.000, 0.000, 0.000),
	lpos = Vector3.new(-0.030, -0.050, -0.020),
}
_G.SGTune = TUNE
TUNE.start = function()
	if not S.reloading and S.equipped then
		S.ammo = 0
		S.pumpAt = -10
		reload()
	end
end

local IN_T, OUT_T = 0.36, 0.36
-- smooth spline through the keys (no stop at every key); holds where two keys are at the same spot
local function keyTangent(keys, i)
	local n = #keys
	local p = keys[i][2]
	local prev = keys[i > 1 and i - 1 or n - 1]
	local nxt = keys[i < n and i + 1 or 2]
	local tp = i > 1 and prev[1] or prev[1] - keys[n][1]
	local tn = i < n and nxt[1] or nxt[1] + keys[n][1]
	if (nxt[2] - p).Magnitude < 0.03 or (p - prev[2]).Magnitude < 0.03 then
		return Vector3.zero
	end
	return (nxt[2] - prev[2]) / math.max(0.01, tn - tp) * 0.8
end
local function keyPath(keys, t)
	for i = 1, #keys - 1 do
		local a, b = keys[i], keys[i + 1]
		if t <= b[1] or i == #keys - 1 then
			local dt = b[1] - a[1]
			local u = math.clamp((t - a[1]) / dt, 0, 1)
			local u2, u3 = u * u, u * u * u
			local m0, m1 = keyTangent(keys, i) * dt, keyTangent(keys, i + 1) * dt
			return a[2] * (2 * u3 - 3 * u2 + 1) + m0 * (u3 - 2 * u2 + u) + b[2] * (-2 * u3 + 3 * u2) + m1 * (u3 - u2)
		end
	end
	return keys[#keys][2]
end
-- one step of the hands: decides where the left hand goes (gun space), what the gun should answer and when things happen.
-- returns hand mode "in" / "shell" / "out" / nil and its progress
local PRESS_P, PRESS_R = V3(0.002, 0.019, -0.024), V3(2.1, -0.8, -3.0)
local MEET_P, MEET_R = V3(-0.004, -0.013, 0.004), V3(-1.7, 0.7, 2.0)
local function nextShell(r, t0)
	r.stage, r.t0, r.ev = "shell", t0, {}
	-- no two shells are loaded the same way: pace and the way the gun is held change a little
	r.pace = TUNE.freeze and 1 or 1 + wob(0.05)
	r.side = V3(wob(1.2), wob(1.0), wob(1.6))
end
local function animStep(now)
	local r = S.rl
	if S.reloading and r then
		local t = now - r.t0
		S.load = 1
		if r.stage == "in" then
			if r.stop then
				r.stage, r.t0 = "out", now
				elbow:to(0, 0.34)
				return animStep(now)
			end
			if t >= IN_T then
				nextShell(r, r.t0 + IN_T)
				return animStep(now)
			end
			S.rlShow = t / IN_T > 0.75
			return "in", Motion.reach(t / IN_T)
		elseif r.stage == "shell" then
			local K = TUNE.keys
			local CYCLE = K[#K][1]
			local pace = TUNE.speed * r.pace
			t *= pace
			if TUNE.freeze then
				t, r.t0 = TUNE.freeze, now - TUNE.freeze / pace
			end
			if t >= TUNE.insertT - SHELL_IN_LEAD * pace and not r.ev.snd and not TUNE.freeze then
				r.ev.snd = true
				sfx(SFX.ShellIn, 0.85) -- starts a bit early so its click lands when the shell goes in
			end
			if t >= TUNE.insertT and not r.ev.s and not TUNE.freeze then
				r.ev.s = true
				S.ammo += 1
				S.reserve -= 1
				r.n += 1
				refreshAmmo()
				knock:hit(V3(0.001, 0.010, -0.012), deg(1.8 + wob(0.4), wob(0.5), -1.7 + wob(0.5))) -- the shell snaps past the catch
				head:hit(0.34 + wob(0.07), 0, -0.50 + wob(0.12))
				r.last = S.ammo >= CFG.Mag or S.reserve <= 0
			end
			if t >= K[5][1] and (r.last or r.stop) and not TUNE.freeze then
				r.stage, r.t0, r.from = "out", now, S.rlHand
				elbow:to(0, 0.34)
				return animStep(now)
			end
			if t >= CYCLE then
				nextShell(r, r.t0 + CYCLE / pace)
				return animStep(now)
			end
			K[#K][2] = K[1][2]
			TUNE.t = t
			S.rlHand = keyPath(K, t)
			S.rlShow = t < TUNE.goneT
			S.rlPush = math.clamp((t - K[3][1]) / math.max(0.01, K[4][1] - K[3][1]), 0, 1)
			local k3, k4 = K[3][1], K[4][1]
			local open = t < k3 - 0.03 and 0 or t < k3 + 0.03 and (t - (k3 - 0.03)) / 0.06 or t < k4 and 1 or 1 - (t - k4) / 0.04
			S.lift = math.clamp(open, 0, 1)
			-- the gun leans toward the hand that comes, gives way while the thumb pushes, comes back when the hand leaves
			S.meet = Motion.smooth((t - (k3 - 0.16)) / 0.12) * (1 - Motion.smooth((t - k3) / 0.05))
			S.press = Motion.smooth((t - k3) / (k4 - k3)) * (1 - Motion.smooth((t - K[5][1]) / 0.09))
			return "shell", t
		else
			S.load = 0
			S.rlShow, S.meet, S.press = false, 0, 0
			if t >= OUT_T then
				S.reloading = false
				S.rl = nil
				knock:hit(V3(0.002, 0.006, 0.002), deg(0.6, 0, 0.6)) -- palm lands on the pump
				head:hit(0.12, 0, 0.08)
				if r.rack or not r.stop then
					S.pumpAt = now
					S.pumpEv = {}
					S.spent = false
				end
				refreshAmmo()
				return animStep(now)
			end
			return "out", Motion.reach(t / OUT_T)
		end
	end
	S.load, S.rlShow, S.meet, S.press, S.lift = 0, false, 0, 0, 0
	local pu = now - S.pumpAt
	if pu >= 0 and pu < PUMP_LEN then
		local ev = S.pumpEv
		if pu >= PUMP_EV.back and not ev.b then
			ev.b = true
			sfx(SFX.PumpBack, 0.9)
		end
		if pu >= PUMP_EV.eject and not ev.e then
			ev.e = true
			if S.spent then eject() end
			S.spent = false
		end
		if pu >= 0.233 and not ev.s then
			ev.s = true
			knock:hit(V3(0.003, -0.004, 0.012), deg(1.0, wob(0.2), -1.1 + wob(0.3))) -- back stop
			head:hit(0.28, 0, -0.30)
		end
		if pu >= PUMP_EV.fwd and not ev.f then
			ev.f = true
			sfx(SFX.PumpFwd, 0.9)
		end
		if pu >= PUMP_EV.home and not ev.h then
			ev.h = true
			knock:hit(V3(-0.004, 0.002, -0.013), deg(-1.6, wob(0.25), 1.0 + wob(0.4))) -- front stop, bolt locks
			head:hit(-0.40, 0, 0.32)
		end
	end
	return nil, pu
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

RunService:BindToRenderStep("ShotgunViewModel", Enum.RenderPriority.Camera.Value + 1, function(dt)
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
	local ready = S.equipped and not drawing() and not S.reloading and not pumping()
	if ready and S.needRack then
		S.needRack = false
		S.pumpAt = now
		S.pumpEv = {}
		ready = false
	end
	if (S.firing or S.tap or S.queued) and ready and S.ammo > 0 then
		S.queued = false
		shoot()
	elseif (S.firing or S.tap) and ready and S.ammo <= 0 then
		if S.tap then dryClick() knock:hit(V3(0, -0.003, 0.003), deg(-0.5, wob(0.2), 0.5)) end
		reload()
	end
	S.tap = false
	if ready and S.ammo <= 0 then S.queued = false end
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
		barrel.Rate = (6 + S.heat * 0.5) * math.sin(u * math.pi)
		S.smokeAlive = now + 0.9
	else
		barrel.Rate = 0
		if since >= 0.3 + dur then S.heat = 0 end
	end
	Motion.spring(S.cam, ZERO, S.holsterAt and 4.5 or 2.25, S.holsterAt and 1 or 0.6, dt)
	Motion.spring(S.vk, ZERO, 1.88, 1, dt)

	-- walking: the small up and down the user approved
	local rootP = ch:FindFirstChild("HumanoidRootPart")
	local rv = rootP and rootP.AssemblyLinearVelocity or ZERO
	local planar = V3(rv.X, 0, rv.Z).Magnitude
	local moving = (hum.MoveDirection.Magnitude > 0.1 or planar > 1) and hum.FloorMaterial ~= Enum.Material.Air
	S.bobA += ((moving and not S.reloading and bobAmp(planar) or 0) - S.bobA) * (1 - math.exp(-dt * 8))
	S.bob += dt * stepRate(planar)
	local bob = V3(math.sin(S.bob) * 0.0009 * S.bobA, (math.cos(2 * S.bob) - 1) * 0.0022 * S.bobA, 0)

	-- what the hands are doing
	local mode, u
	if S.holsterAt then
		u = now - S.pumpAt -- a stroke that is cut short runs out on the way down
	else
		mode, u = animStep(now)
	end
	local pumpT = mode == nil and u or -1
	local pump = pumpT > 0 and PUMP.slide:at(pumpT) or 0
	local side = not TUNE.freeze and S.rl and S.rl.stage == "shell" and S.rl.side or ZERO
	local wait = S.load == 1 and 0.05 or 0.03 -- the hand leaves first, the gun answers
	S.loadFor = (S.load == S.loadGoal) and (S.loadFor or 0) + dt or 0
	S.loadGoal = S.load
	local function answer(sp, after, hz, z)
		Motion.spring(sp, S.loadFor >= wait + after and S.load or sp.goal or 0, hz, z, dt)
		if S.loadFor >= wait + after then sp.goal = S.load end
	end
	answer(loadP, 0, 2.5, 0.68)
	answer(loadR, 0.02, 2.55, 0.64)
	answer(loadZ, 0.05, 2.35, 0.60)
	local meet, press = S.meet or 0, S.press or 0
	Motion.spring(pressP, PRESS_P * press + MEET_P * meet, 4.6, 0.50, dt)
	Motion.spring(pressR, PRESS_R * press + MEET_R * meet + side, 4.2, 0.50, dt)

	-- the gun: hold > pump > loading pose > draw > body > recoil and knocks
	local cam = TUNE.viewCF or camera.CFrame
	local quiet = TUNE.freeze ~= nil or TUNE.viewCF ~= nil
	local up = grip:step(dt)
	local el = elbow:step(dt)
	local lp, lr = life:step(dt, camera.CFrame, rootP, hum, math.min(up, 1 - el), quiet)
	local dp, dr = draw:step(now, dt)
	local P = Motion.spring(strokeP, pumpT > 0 and PUMP.pos:at(pumpT) or ZERO, 8.5, 0.6, dt)
	local R = Motion.spring(strokeR, pumpT > 0 and PUMP.rot:at(pumpT) or ZERO, 7.5, 0.55, dt)
	local L = TUNE.rot
	local ref = Motion.around(PIVOT, TUNE.hpos, deg(TUNE.hrot.X, TUNE.hrot.Y, TUNE.hrot.Z)) * CFrame.new(TUNE.move * loadP.p + P + pressP.p) * GUN_REST
		* LOAD_PIV * CFrame.Angles(math.rad(L.X * loadR.p), math.rad(L.Y * loadR.p), math.rad(L.Z * loadZ.p)) * Motion.euler((R + pressR.p) * math.rad(1)) * LOAD_PIV:Inverse()
	local base = Motion.around(PIVOT, dp, dr) * ref
	local kp, kr = kick:step(dt)
	local np, nr = knock:step(dt)
	local gun = Motion.around(PIVOT, lp + bob, lr) * base * GUN_C0_INV * Motion.around(PIVOT, kp + np, kr + nr) * GUN_C0
	root.CFrame = cam * gun * GUN_C0_INV
	motors.Gun.Transform = REST
	motors.Pump.Transform = CFrame.new(0, 0, pump)
	S.liftA = (S.liftA or 0) + ((mode == "shell" and S.lift or 0) - (S.liftA or 0)) * (1 - math.exp(-dt * 40))
	if lifterMotor then
		lifterMotor.Transform = CFrame.Angles(math.rad(TUNE.lift * S.liftA), 0, 0)
	end

	-- the left hand: on the pump it rides with the gun, on the way to the pouch it belongs to the body
	local onPump = gun * (PUMP_HAND + TUNE.lpos + V3(0, 0, pump))
	local handV = onPump
	if mode == "in" or mode == "out" then
		-- path in SCREEN space so the roll of the gun does not swing the hand sideways: straight down first, then over (and back the same way)
		if S.rlMode ~= mode then
			S.rlP0 = S.rlLast or onPump
		end
		local P0 = S.rlP0
		local P1 = mode == "in" and base * TUNE.keys[1][2] or onPump
		local ctrl = mode == "in" and V3(P0.X, P1.Y, (P0.Z + P1.Z) / 2) or V3(P1.X, P0.Y, (P0.Z + P1.Z) / 2)
		handV = P0:Lerp(ctrl, u):Lerp(ctrl:Lerp(P1, u), u)
	elseif mode == "shell" then
		local K = TUNE.keys
		local touch = Motion.smooth((u - K[2][1]) / 0.07) * (1 - Motion.smooth((u - K[5][1]) / 0.08))
		handV = base:Lerp(gun, touch) * S.rlHand
	elseif S.held then
		handV = gun * S.held -- cut short: the hand goes down with the gun
	end
	S.rlMode = mode
	S.rlHand = gun:PointToObjectSpace(handV)
	S.rlLast = handV
	if up < 1 then
		handV = L_LOW:Lerp(handV, up) + V3(-0.07, 0.05, 0.02) * math.sin(math.pi * math.clamp(up, 0, 1))
	elseif not S.gripped and not S.holsterAt then
		S.gripped = true
		knock:hit(V3(0.002, -0.012, 0.003), deg(-1.0, 0, 0.9)) -- the weight drops into the left palm
		head:hit(0.12, 0, 0.08)
	end
	handV = handover:step(CFrame.new(handV), dt).Position
	-- the wrist turns while it works: palm up under the gun, flat for the push
	local twist = 0
	if mode == "shell" then
		local K = TUNE.keys
		twist = math.rad(26) * Motion.smooth(u / K[2][1]) * (1 - Motion.smooth((u - K[2][1]) / (K[4][1] - K[2][1]))) - math.rad(14) * Motion.smooth((u - K[4][1]) / 0.05) * (1 - Motion.smooth((u - K[5][1]) / 0.16))
	end
	lArm.CFrame = cam * Motion.arm(L_REST, L_LEN, SH_HI, (SH_LO - SH_HI) * el + lp * 0.35, handV, Motion.spring(wrist, twist, 4.6, 0.8, dt))

	-- the right arm: hand on the grip, elbow with the body
	local rTune = CFrame.new(TUNE.rpos) * CFrame.Angles(math.rad(TUNE.rrot.X), math.rad(TUNE.rrot.Y), math.rad(TUNE.rrot.Z))
	local rGun = RIGHT_C0 * RSHIFT * rTune
	local rRef = Motion.around(PIVOT, dp, dr) * ref * rGun
	rArm.CFrame = cam * Motion.arm(rRef, R_HALF, rRef * V3(0, -R_HALF * 1.4, 0), lp * 0.35, gun * (rGun * V3(0, R_HALF, 0)))

	local gunW = cam * gun
	local shellP, headP = pieces.Shell, pieces.ShellHead
	if S.rlShow and (mode == "in" or mode == "shell") then
		local push = mode == "shell" and (S.rlPush or 0) or 0
		local c = S.rlHand + TUNE.shell + TUNE.push * push
		local tt, K = TUNE.t or 0, TUNE.keys
		local slant = 1
		if mode == "shell" and tt > K[2][1] and tt < K[6][1] then
			local startC = K[2][2] + TUNE.shell
			local inC, deepC = TUNE.inC, TUNE.deepC
			if tt < K[3][1] then
				local q = (tt - K[2][1]) / (K[3][1] - K[2][1])
				c = (S.rlHand + TUNE.shell):Lerp(startC:Lerp(inC, Motion.reach(q)), Motion.smooth(q * 2.5))
				slant = 1 - Motion.smooth(q * 1.25)
			else
				c = inC:Lerp(deepC, Motion.smooth((tt - K[3][1]) / math.max(0.01, K[4][1] - K[3][1])))
				slant = 0
			end
		end
		-- it comes up at an angle and is lined up with the tube before it goes in
		shellP.CFrame = gunW * CFrame.new(c) * CFrame.Angles(math.rad(-16 * slant), math.pi + math.rad(12 * slant), 0)
		headP.CFrame = shellP.CFrame * CFrame.new(0, 0, -0.0825)
		shellP.Transparency, headP.Transparency = 0, 0
	else
		shellP.Transparency, headP.Transparency = 1, 1
	end

	local vkNow, vkLast = S.vk.p, S.vkApplied or ZERO
	S.vkApplied = vkNow
	-- the head: rolls into the loading pose with the gun, looks down at the pouch between the shells, nods with every push and pump stroke
	local lean = pumpT > 0 and PUMP.head:at(pumpT) or ZERO
	if S.load == 1 then
		lean = V3(0.15, 0, -1.25) + V3(-0.40, 0, 0.45) * (1 - math.clamp(meet + press, 0, 1)) + V3(-0.20, 0, 0.05) * meet + V3(0.40, 0, -0.20) * press
	end
	local shake = S.cam.p + head:step(lean, dt, S.holsterAt)
	S.shake = CFrame.Angles(shake.X, shake.Y, 0) -- taken off again next frame; the roll goes away by itself (the camera script rebuilds it level)
	if not TUNE.viewCF then
		camera.CFrame *= CFrame.Angles(math.rad(vkNow.X - vkLast.X), math.rad(vkNow.Y - vkLast.Y), 0) * S.shake * CFrame.Angles(0, 0, shake.Z)
	end
end)

local function restPose() -- everything back in place while nobody can see it
	level()
	S.held, S.rlMode, S.rlLast, S.rlHand, S.rlShow = nil, nil, nil, nil, false
	S.load, S.loadGoal, S.meet, S.press, S.lift = 0, 0, 0, 0, 0
	for _, s in ipairs({ loadP, loadR, loadZ }) do
		s.p, s.v, s.goal = 0, 0, 0
	end
	pressP.p, pressP.v, pressR.p, pressR.v = ZERO, ZERO, ZERO, ZERO
	strokeP.p, strokeP.v, strokeR.p, strokeR.v = ZERO, ZERO, ZERO, ZERO
	wrist.p, wrist.v = 0, 0
	kick:reset()
	knock:reset()
	life:reset()
	handover:reset()
	draw:hide()
	grip:set(0)
	elbow:set(0)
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
			S.held = nil
			handover:cut()
			elbow:to(0, 0.3)
		else
			restPose()
			S.drawAt = math.max(now + lead, player:GetAttribute("GunHolsterUntil") or 0)
		end
		S.holsterAt = nil
		S.gripped = false
		draw:up(S.drawAt)
		grip:to(1, 0.30, 0.06) -- counts from the moment the gun starts to rise
		vm.Parent = camera
	else
		S.holsterAt = now
		player:SetAttribute("GunHolsterUntil", now + HOLSTER_T)
		draw:down(now, HOLSTER_T, S.reloading and 1.25 or 1)
		grip:to(0, 0.22)
		S.firing = false
		if (S.rl and S.rl.rack and S.rl.n > 0) or now - S.pumpAt < PUMP_EV.home then
			S.needRack = true
		end
		S.held = S.reloading and S.rlHand or nil
		S.queued = false
		S.reloading = false
		S.rl = nil
		S.pumpEv = { b = true, e = true, s = true, f = true, h = true } -- a stroke that is cut short runs out silently on the way down
	end
	refreshAmmo()
end

local function hookTool(tool)
	if tool:IsA("Tool") and tool.Name == TOOL_NAME and not tool:GetAttribute("SGHooked") then
		tool:SetAttribute("SGHooked", true)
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
	S.ammo, S.reserve, S.reloading, S.rl, S.needRack, S.queued = CFG.Mag, CFG.Reserve, false, nil, false, false
	refreshAmmo()
	char.ChildAdded:Connect(hookTool)
	for _, c in ipairs(char:GetChildren()) do hookTool(c) end
	if char:FindFirstChild(TOOL_NAME) then equip(true) end
end
player.CharacterAdded:Connect(hookChar)
if player.Character then hookChar(player.Character) end
task.spawn(hookHUD)
