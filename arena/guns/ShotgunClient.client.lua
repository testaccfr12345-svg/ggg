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

local S = { rp = { p = Vector3.zero, v = Vector3.zero }, rr = { p = Vector3.zero, v = Vector3.zero }, cam = { p = Vector3.zero, v = Vector3.zero }, sw = { p = Vector3.zero, v = Vector3.zero }, vk = { p = Vector3.zero, v = Vector3.zero }, bob = 0, bobA = 0, equipped = false, firing = false, tap = false, reloading = false, rl = nil, ammo = CFG.Mag, reserve = CFG.Reserve, lastShot = 0, heat = 0, smokeAlive = 0, blow = nil, th = {}, wsm = nil, vkApplied = nil, holsterAt = nil, drawAt = -10, shake = CFrame.new(), lastLook = nil, pumpAt = -10, pumpEv = {}, spent = false, clickAt = 0, ld = { p = 0, v = 0 } }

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

local function shellModel(anchored)
	local hull = Instance.new("Part")
	hull.Name = "Casing"
	hull.Shape = Enum.PartType.Cylinder
	hull.Size = Vector3.new(0.24, 0.08, 0.08)
	hull.Color = Color3.fromRGB(176, 32, 30)
	hull.Material = Enum.Material.SmoothPlastic
	local head = Instance.new("Part")
	head.Name = "Casing"
	head.Shape = Enum.PartType.Cylinder
	head.Size = Vector3.new(0.06, 0.086, 0.086)
	head.Color = Color3.fromRGB(196, 158, 72)
	head.Material = Enum.Material.Metal
	for _, p in ipairs({ hull, head }) do
		p.Anchored = anchored
		p.CanCollide = false
		p.CanQuery = false
		p.CanTouch = false
		p.CastShadow = false
		p.Massless = p == head
	end
	head.CFrame = hull.CFrame * CFrame.new(0.14, 0, 0)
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
	hd.CFrame = c.CFrame * CFrame.new(0.14, 0, 0)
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
local PIVOT = CFrame.new(0.42, -0.72, -0.5)
local SW_MAX = math.rad(1.5)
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
local L_HALF = lArm.Size.Y / 2
local HOLD = CFrame.new(-0.2425, 0.0635, 0.0678, 0.9988, -0.0328, -0.0366, 0.0346, 0.9983, 0.0475, 0.0350, -0.0487, 0.9982)
local ROLLP = Vector3.new(0.29, -0.54, -0.36)
local TILT = CFrame.new(ROLLP) * CFrame.Angles(math.rad(-1), math.rad(-5), 0) * CFrame.Angles(0, 0, math.rad(-5)) * CFrame.new(-ROLLP)
local REST_ARM = CFrame.new(-0.1916, -0.4165, -0.6440, 0.9288, 0.2885, 0.2324, -0.3586, 0.5424, 0.7598, 0.0931, -0.7890, 0.6072)
local SH_HI = TILT * HOLD * GUN_C0 * (REST_ARM.Position - REST_ARM.UpVector * L_HALF)
local SH_LO = TILT * HOLD * GUN_C0 * Vector3.new(-0.37, -1.24, 0.63)

local ANIM = require(ReplicatedStorage:WaitForChild("R870_AnimData"))
local NT = #ANIM.Tracks
local CLIP = {}
for name, rows in pairs(ANIM.Clips) do
	local list = {}
	for i, row in ipairs(rows) do
		local cfs = table.create(NT)
		for t = 1, NT do
			local o = (t - 1) * 7
			cfs[t] = CFrame.new(row[o + 1], row[o + 2], row[o + 3], row[o + 4], row[o + 5], row[o + 6], row[o + 7])
		end
		list[i] = { cf = cfs, pump = row[NT * 7 + 1], vis = row[NT * 7 + 2] == 1 }
	end
	CLIP[name] = { f = list, len = (#list - 1) / ANIM.Fps }
end
local FPS = ANIM.Fps
-- pump clip (30 fps): moves back frames 3-7, hits the rear stop at 7, comes forward 9-12, hits the front stop at 12.
-- the sounds start early by their own lead so the clack in each recording lands exactly on the stop (back 0.1 s, forward 0.105 s)
local PUMP_EV = { back = 7 - 0.1 * 30, eject = 6, fwd = 12 - 0.105 * 30, home = 12 }
local SHELL_IN_LEAD = 0 -- original insert sound plays right as the shell goes in
local LOOP_EV = { insert = 11.5, release = 16 }
local pieces = {}
local SHELL_T = {}
do
	local src = ReplicatedStorage:WaitForChild("R870_Arms")
	for t, n in ipairs(ANIM.Tracks) do
		if t > 1 and not n:find("HandEnd") then
			local p = src:WaitForChild(n):Clone()
			p.Anchored = true
			p.CanCollide = false
			p.CanQuery = false
			p.CanTouch = false
			p.CastShadow = false
			p.Parent = vm
			pieces[t] = p
			if n == "Shell" or n == "ShellHead" then SHELL_T[t] = true end
		end
	end
end
local lifterMotor = handle:FindFirstChild("Lifter")
local pose = { cf = table.create(NT), pump = 0, vis = false }
local function sample(name, t)
	local c = CLIP[name]
	local x = math.clamp(t * FPS, 0, #c.f - 1)
	local i = math.floor(x)
	local a, b = c.f[i + 1], c.f[math.min(i + 2, #c.f)]
	local u = x - i
	for k = 1, NT do
		pose.cf[k] = a.cf[k]:Lerp(b.cf[k], u)
	end
	pose.pump = a.pump + (b.pump - a.pump) * u
	pose.vis = u < 0.5 and a.vis or b.vis
end
local fade = { from = table.create(NT), t0 = -10, dur = 0.12 }
local lastOut = table.create(NT)
local function startFade()
	if not lastOut[1] then return end
	for k = 1, NT do fade.from[k] = lastOut[k] end
	fade.t0 = os.clock()
end

local function spring(sp, k, dt)
	local c = 2 * math.sqrt(k)
	local n = math.max(1, math.ceil(dt * 240))
	local h = dt / n
	for _ = 1, n do
		sp.v += (-sp.p * k - sp.v * c) * h
		sp.p += sp.v * h
	end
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
local PUMP_DELAY = 0.4
local function pumping()
	return os.clock() - S.pumpAt < CLIP.Pump.len
end

local function reload()
	if S.reloading or S.ammo >= CFG.Mag or S.reserve <= 0 or not S.equipped or drawing() or pumping() then return end
	S.reloading = true
	S.rl = { stage = "in", t0 = os.clock(), rack = S.ammo <= 0, stop = false, n = 0, ev = {} }
	startFade()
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
	S.rp.v += Vector3.new((math.random() - 0.5) * 0.4, 1.1, 12)
	S.rr.v += Vector3.new(10, (math.random() - 0.5) * 2.4, (math.random() - 0.5) * 3)
	S.heat = math.min(S.heat + 4, 14)
	if os.clock() < S.smokeAlive then
		barrel.TimeScale = 5
		barrel.Acceleration = camera.CFrame.LookVector * 30 + Vector3.new(0, 3, 0)
		S.blow = os.clock() + 0.16
		S.smokeAlive = 0
	end
	S.cam.v += Vector3.new(math.rad(75), math.rad((math.random() - 0.5) * 30), 0)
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

local function rnd(a)
	return (math.random() - 0.5) * 2 * a
end
local PORT_G = loadAtt.Position
local LOAD_PIV = CFrame.new(PORT_G)
local LOAD_ROT = CFrame.Angles(math.rad(24), math.rad(16), math.rad(-42))
local POUCH = Vector3.new(-0.34, -0.72, -0.22)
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
local function cubic(u)
	u = math.clamp(u, 0, 1)
	return u < 0.5 and 4 * u * u * u or 1 - (-2 * u + 2) ^ 3 / 2
end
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
local function rnd(a)
	return (math.random() - 0.5) * 2 * a
end
local IDLE_HAND
local function animStep(now)
	local r = S.rl
	if S.reloading and r then
		sample("Pump", 0)
		if not IDLE_HAND then
			IDLE_HAND = (pose.cf[1]:Inverse() * pose.cf[2]).Position
		end
		local IH = IDLE_HAND + TUNE.lpos
		local t = now - r.t0
		S.loadTarget = 1
		if r.stage == "in" then
			if r.stop then
				r.stage, r.t0, r.from = "out", now, S.rlHand or IH
				return animStep(now)
			end
			if t >= IN_T then
				r.stage, r.t0, r.ev = "shell", r.t0 + IN_T, {}
				return animStep(now)
			end
			local u = t / IN_T
			local k1 = TUNE.keys[1][2]
			local mid = Vector3.new(IH.X, k1.Y, (IH.Z + k1.Z) / 2) -- drop straight down first, swing to the pouch off screen
			local a = cubic(u)
			S.rlHand = IH:Lerp(mid, a):Lerp(mid:Lerp(TUNE.keys[1][2], a), a)
			S.rlMode, S.rlA = "in", a
			S.rlShow = u > 0.75
		elseif r.stage == "shell" then
			S.rlMode = nil
			local CYCLE = TUNE.keys[#TUNE.keys][1]
			t *= TUNE.speed
			if TUNE.freeze then
				t, r.t0 = TUNE.freeze, now - TUNE.freeze / TUNE.speed
			end
			if t >= TUNE.insertT - SHELL_IN_LEAD * TUNE.speed and not r.ev.snd and not TUNE.freeze then
				r.ev.snd = true
				sfx(SFX.ShellIn, 0.85) -- starts a bit early so its click lands when the shell goes in
			end
			if t >= TUNE.insertT and not r.ev.s and not TUNE.freeze then
				r.ev.s = true
				S.ammo += 1
				S.reserve -= 1
				r.n += 1
				refreshAmmo()
				table.insert(S.th, { now, 0.05, Vector3.new(0, 0.008, -0.006), Vector3.new(1.4, rnd(0.4), -1.2 + rnd(0.4)) })
				S.cam.v += Vector3.new(math.rad(3), math.rad(rnd(1.2)), 0)
				r.last = S.ammo >= CFG.Mag or S.reserve <= 0
			end
			if t >= TUNE.keys[5][1] and (r.last or r.stop) and not TUNE.freeze then
				r.stage, r.t0, r.from = "out", now, S.rlHand
				return animStep(now)
			end
			if t >= CYCLE then
				r.t0, r.ev = r.t0 + CYCLE / TUNE.speed, {}
				return animStep(now)
			end
			TUNE.keys[#TUNE.keys][2] = TUNE.keys[1][2]
			TUNE.t = t
			S.rlHand = keyPath(TUNE.keys, t)
			S.rlShow = t < TUNE.goneT
			S.rlPush = math.clamp((t - TUNE.keys[3][1]) / math.max(0.01, TUNE.keys[4][1] - TUNE.keys[3][1]), 0, 1)
			local k3, k4 = TUNE.keys[3][1], TUNE.keys[4][1]
			local open = t < k3 - 0.03 and 0 or t < k3 + 0.03 and (t - (k3 - 0.03)) / 0.06 or t < k4 and 1 or 1 - (t - k4) / 0.04
			S.lift = math.clamp(open, 0, 1)
		else
			S.loadTarget = 0
			if t >= OUT_T then
				S.reloading = false
				S.rl = nil
				S.rlHand = nil
				if r.rack or not r.stop then
					S.pumpAt = now
					S.pumpEv = {}
					S.spent = false
				end
				refreshAmmo()
				return animStep(now)
			end
			local u = t / OUT_T
			local from = r.from or TUNE.keys[1][2]
			local mid = Vector3.new(IH.X, from.Y, (from.Z + IH.Z) / 2) -- move across low, then rise straight up to the pump
			local a = cubic(u)
			S.rlHand = from:Lerp(mid, a):Lerp(mid:Lerp(IH, a), a)
			S.rlMode, S.rlA = "out", a
			S.rlShow = false
		end
		return
	end
	S.loadTarget = 0
	S.rlHand = nil
	S.rlMode = nil
	local pu = now - S.pumpAt
	if pu < 0 then
		S.armW = 0
		sample("Pump", 0)
	elseif pu < CLIP.Pump.len then
		local f = pu * FPS
		local ev = S.pumpEv
		if f >= PUMP_EV.back and not ev.b then
			ev.b = true
			sfx(SFX.PumpBack, 0.9)
		end
		if f >= PUMP_EV.eject and not ev.e then
			ev.e = true
			if S.spent then eject() end
			S.spent = false
		end
		if f >= PUMP_EV.fwd and not ev.f then
			ev.f = true
			sfx(SFX.PumpFwd, 0.9)
		end
		if f >= PUMP_EV.home and not ev.h then
			ev.h = true
			table.insert(S.th, { now, 0.04, Vector3.new(0, 0, -0.006), Vector3.new(-0.9, rnd(0.25), rnd(0.4)) })
		end
		S.armW = 0
		sample("Pump", pu)
	else
		S.armW = 0
		sample("Pump", 0)
	end
end

RunService:BindToRenderStep("ShotgunViewModel", Enum.RenderPriority.Camera.Value + 1, function(dt)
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
	if S.lastLook then
		local d = camera.CFrame:VectorToObjectSpace(S.lastLook)
		S.sw.p += Vector3.new(d.Y * 0.15, -d.X * 0.15, 0)
		S.sw.p = Vector3.new(math.clamp(S.sw.p.X, -SW_MAX, SW_MAX), math.clamp(S.sw.p.Y, -SW_MAX, SW_MAX), 0)
	end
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
		if S.tap then dryClick() end
		reload()
	end
	S.tap = false
	if ready and S.ammo <= 0 then S.queued = false end
	S.lastLook = camera.CFrame.LookVector
	spring(S.rp, 520, dt)
	spring(S.rr, 400, dt)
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
	spring(S.cam, 200, dt)
	spring(S.vk, 140, dt)
	spring(S.sw, 120, dt)
	local rootP = ch:FindFirstChild("HumanoidRootPart")
	local rv = rootP and rootP.AssemblyLinearVelocity or Vector3.zero
	local planar = Vector3.new(rv.X, 0, rv.Z).Magnitude
	local moving = (hum.MoveDirection.Magnitude > 0.1 or planar > 1) and hum.FloorMaterial ~= Enum.Material.Air
	S.bobA += ((moving and not S.reloading and bobAmp(planar) or 0) - S.bobA) * math.min(1, dt * 8)
	S.bob += dt * stepRate(planar)
	local bob = CFrame.new(math.sin(S.bob) * 0.0009 * S.bobA, (math.cos(2 * S.bob) - 1) * 0.0022 * S.bobA, 0)

	animStep(now)
	local fu = (now - fade.t0) / fade.dur
	if fu < 1 then
		local w = fu * fu * (3 - 2 * fu)
		for k = 1, NT do
			pose.cf[k] = fade.from[k]:Lerp(pose.cf[k], w)
		end
	end
	for k = 1, NT do lastOut[k] = pose.cf[k] end
	local W = pose.cf[1] * GUN_C0_INV
	local ld = S.ld
	ld.v += ((S.loadTarget or 0) - ld.p) * 260 * dt - ld.v * 2 * 0.62 * math.sqrt(260) * dt
	ld.p += ld.v * dt
	if math.abs(ld.p) > 0.0005 then
		local w = ld.p
		W = CFrame.new(TUNE.move * w) * W * GUN_C0 * LOAD_PIV * CFrame.new():Lerp(CFrame.Angles(math.rad(TUNE.rot.X), math.rad(TUNE.rot.Y), math.rad(TUNE.rot.Z)), math.clamp(w, -0.2, 1.2)) * LOAD_PIV:Inverse() * GUN_C0_INV
	end
	if #S.th > 0 then
		local tp, tr = Vector3.zero, Vector3.zero
		for i = #S.th, 1, -1 do
			local h = S.th[i]
			local e = now - h[1]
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
	root.CFrame = (TUNE.viewCF or camera.CFrame) * CFrame.new(TUNE.hpos) * PIVOT * CFrame.Angles(math.rad(TUNE.hrot.X), math.rad(TUNE.hrot.Y), math.rad(TUNE.hrot.Z)) * PIVOT:Inverse() * CFrame.new(OUT_POS * drawA) * bob * W * PIVOT * drawRot(drawA) * CFrame.Angles(S.sw.p.X, S.sw.p.Y, 0) * CFrame.Angles(S.rr.p.X, S.rr.p.Y, S.rr.p.Z) * PIVOT:Inverse() * CFrame.new(S.rp.p)
	motors.Gun.Transform = REST
	motors.Pump.Transform = CFrame.new(0, 0, pose.pump)
	local base = root.CFrame * W:Inverse()
	local gunW = root.CFrame * GUN_C0
	local armW = math.clamp(ld.p, 0, 1)
	local idleW = (base * pose.cf[2]).Position + gunW:VectorToWorldSpace(TUNE.lpos)
	local camCF = TUNE.viewCF or camera.CFrame
	local endW
	if S.rlMode and S.rl then
		-- going to / from the pouch: path in SCREEN space so the gun's roll does not swing the hand sideways
		if S.rlP0Mode ~= S.rlMode then
			S.rlP0Mode, S.rlP0 = S.rlMode, S.rlLastC or camCF:PointToObjectSpace(idleW)
		end
		local P0 = S.rlP0
		local P1 = camCF:PointToObjectSpace(S.rlMode == "in" and gunW * TUNE.keys[1][2] or idleW)
		local ctrl = S.rlMode == "in" and Vector3.new(P0.X, P1.Y, (P0.Z + P1.Z) / 2) or Vector3.new(P1.X, P0.Y, (P0.Z + P1.Z) / 2)
		local a = S.rlA
		endW = camCF * P0:Lerp(ctrl, a):Lerp(ctrl:Lerp(P1, a), a)
		S.rlHand = gunW:PointToObjectSpace(endW)
	else
		S.rlP0Mode = nil
		endW = S.rlHand and gunW * S.rlHand or idleW
	end
	S.rlLastC = camCF:PointToObjectSpace(endW)
	local shW = base * SH_HI:Lerp(SH_LO, armW)
	local dir = (endW - shW).Unit
	local x = gunW:VectorToWorldSpace(REST_ARM.RightVector)
	x = (x - dir * x:Dot(dir)).Unit
	lArm.CFrame = CFrame.fromMatrix(endW - dir * (L_HALF - 0.07), x, dir)
	local lo = (S.rl and S.rl.stage == "shell") and S.lift or 0
	S.liftA = (S.liftA or 0) + (lo - (S.liftA or 0)) * math.min(1, dt * 40)
	if lifterMotor then
		lifterMotor.Transform = CFrame.Angles(math.rad(TUNE.lift * S.liftA), 0, 0)
	end
	rArm.CFrame = gunW * RIGHT_C0 * RSHIFT * CFrame.new(TUNE.rpos) * CFrame.Angles(math.rad(TUNE.rrot.X), math.rad(TUNE.rrot.Y), math.rad(TUNE.rrot.Z))
	local shellP, headP = pieces[4], pieces[5]
	if S.rlHand and S.rlShow then
		local push = S.rl and S.rl.stage == "shell" and (S.rlPush or 0) or 0
		local c = S.rlHand + TUNE.shell + TUNE.push * push
		local tt, K = TUNE.t or 0, TUNE.keys
		if S.rl and S.rl.stage == "shell" and tt > K[2][1] and tt < K[6][1] then
			local startC = K[2][2] + TUNE.shell
			local inC, deepC = TUNE.inC, TUNE.deepC
			if tt < K[3][1] then
				local u = (tt - K[2][1]) / (K[3][1] - K[2][1])
				c = startC:Lerp(inC, u * u * (3 - 2 * u))
			else
				local u = math.clamp((tt - K[3][1]) / math.max(0.01, K[4][1] - K[3][1]), 0, 1)
				c = inC:Lerp(deepC, u * u * (3 - 2 * u))
			end
		end
		shellP.CFrame = gunW * CFrame.new(c) * CFrame.Angles(0, math.pi, 0)
		headP.CFrame = shellP.CFrame * CFrame.new(0, 0, -0.0825)
		shellP.Transparency, headP.Transparency = 0, 0
	else
		shellP.Transparency, headP.Transparency = 1, 1
	end
	local vkNow, vkLast = S.vk.p, S.vkApplied or Vector3.zero
	S.vkApplied = vkNow
	if not TUNE.viewCF then
		camera.CFrame *= CFrame.Angles(math.rad(vkNow.X - vkLast.X), math.rad(vkNow.Y - vkLast.Y), 0)
		S.shake = CFrame.Angles(S.cam.p.X, S.cam.p.Y, 0)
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
		S.firing = false
		if (S.rl and S.rl.rack and S.rl.n > 0) or (os.clock() - S.pumpAt) * FPS < PUMP_EV.home then
			S.needRack = true
		end
		S.queued = false
		S.reloading = false
		S.rl = nil
		S.rlHand = nil
		S.ld.p, S.ld.v = 0, 0
		S.pumpAt = -10
		for _, m in pairs(motors) do m.Transform = REST end
		S.wsm = nil
		table.clear(S.th)
		camera.CFrame = camera.CFrame * S.shake:Inverse()
		S.shake = CFrame.new()
		S.vk.p, S.vk.v, S.vkApplied = Vector3.zero, Vector3.zero, nil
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
