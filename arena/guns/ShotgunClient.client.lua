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
	Shot = "rbxassetid://79686886534175",
	Tail = "rbxassetid://128307833126881",
	PumpBack = "rbxassetid://92722797422899",
	PumpFwd = "rbxassetid://85197641273374",
	ShellIn = "rbxassetid://115301073608375",
	Dry = "rbxassetid://79215911493437",
}

local S = { rp = { p = Vector3.zero, v = Vector3.zero }, rr = { p = Vector3.zero, v = Vector3.zero }, cam = { p = Vector3.zero, v = Vector3.zero }, sw = { p = Vector3.zero, v = Vector3.zero }, vk = { p = Vector3.zero, v = Vector3.zero }, bob = 0, bobA = 0, equipped = false, firing = false, tap = false, reloading = false, rl = nil, ammo = CFG.Mag, reserve = CFG.Reserve, lastShot = 0, heat = 0, smokeAlive = 0, blow = nil, th = {}, wsm = nil, vkApplied = nil, holsterAt = nil, drawAt = -10, shake = CFrame.new(), lastLook = nil, pumpAt = -10, pumpEv = {}, spent = false, clickAt = 0, load = 0 }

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
local glow = emitter(CFG.Glow)
glow.Lifetime = NumberRange.new(0.08)
glow.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.3), NumberSequenceKeypoint.new(1, 1) })
local sparks = emitter(CFG.Spark)
sparks.LockedToPart = false
sparks.Speed = NumberRange.new(16, 30)
sparks.Lifetime = NumberRange.new(0.05, 0.13)
sparks.SpreadAngle = Vector2.new(26, 26)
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
local light = Instance.new("PointLight")
light.Color = Color3.fromRGB(255, 180, 90)
light.Range = 14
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
puff.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.03), NumberSequenceKeypoint.new(1, 0.24) })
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
local handShell, handHead = shellModel(true)
handShell.Transparency, handHead.Transparency = 1, 1
handShell.Parent = vm
local function showHandShell(on)
	local t = on and 0 or 1
	handShell.Transparency, handHead.Transparency = t, t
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
local HOLD = CFrame.new(-0.2425, 0.0635, 0.0678, 0.9988, -0.0328, -0.0366, 0.0346, 0.9983, 0.0475, 0.0350, -0.0487, 0.9982)
local ROLLP = Vector3.new(0.29, -0.54, -0.36)
local TILT = CFrame.new(ROLLP) * CFrame.Angles(math.rad(-1), math.rad(-5), 0) * CFrame.Angles(0, 0, math.rad(-5)) * CFrame.new(-ROLLP)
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
local RSHIFT = CFrame.new(0, (RLEN - rArm.Size.Y) / 2, 0)
local LC0_INV = motors.LeftArm.C0:Inverse()
local GUN_C0 = motors.Gun.C0

local ARM_HALF = lArm.Size.Y / 2
local REST_ARM = CFrame.new(-0.1916, -0.4165, -0.6440, 0.9288, 0.2885, 0.2324, -0.3586, 0.5424, 0.7598, 0.0931, -0.7890, 0.6072)
local SHOULDER_HI = TILT * HOLD * GUN_C0 * (REST_ARM.Position - REST_ARM.UpVector * ARM_HALF)
local SHOULDER_LO = TILT * HOLD * GUN_C0 * Vector3.new(-0.37, -1.24, 0.63)
local PUMP_HAND = pumpAtt.Position + Vector3.new(0, -0.1, 0.02)
local PUMP_AXIS = motors.Pump.C0.ZVector
local TIP_DIR = (muzzleTip.Position - muzzle.Position).Unit
local PORT = loadAtt.Position
local PORT_IN = PORT + Vector3.new(0.03, -0.07, 0.03)
local PORT_DEEP = PORT + Vector3.new(0.01, -0.02, -0.05)
local START = PORT + Vector3.new(-0.22, -0.42, 0.12)
local LOAD_PIV = CFrame.new(PORT)
local LOADPOSE = CFrame.new(-0.12, 0.09, 0.04) * GUN_C0 * LOAD_PIV * CFrame.Angles(math.rad(12), math.rad(6), math.rad(-46)) * LOAD_PIV:Inverse() * GUN_C0:Inverse()

local PUMP = { back0 = 0.16, back1 = 0.27, fwd0 = 0.33, fwd1 = 0.43, T = 0.5, travel = 0.24 }
local RL = { into = 0.3, cycle = 0.56, reach = 0.22, push = 0.3, sound = 0.25, out = 0.3 }

local function spring(sp, k, dt)
	local c = 2 * math.sqrt(k)
	local n = math.max(1, math.ceil(dt * 240))
	local h = dt / n
	for _ = 1, n do
		sp.v += (-sp.p * k - sp.v * c) * h
		sp.p += sp.v * h
	end
end
local function smooth(u)
	u = math.clamp(u, 0, 1)
	return u * u * (3 - 2 * u)
end
local function easeOut(u)
	u = math.clamp(u, 0, 1)
	return 1 - (1 - u) * (1 - u)
end
local function easeIn(u)
	u = math.clamp(u, 0, 1)
	return u * u
end
local function pumpPos(u)
	if u < PUMP.back0 then return 0 end
	if u < PUMP.back1 then return easeOut((u - PUMP.back0) / (PUMP.back1 - PUMP.back0)) end
	if u < PUMP.fwd0 then return 1 end
	if u < PUMP.fwd1 then return 1 - easeIn((u - PUMP.fwd0) / (PUMP.fwd1 - PUMP.fwd0)) end
	return 0
end
local function armTo(handG, W, shoulderCam, twist)
	local sh = (W * GUN_C0):PointToObjectSpace(shoulderCam)
	local dir = (handG - sh).Unit
	local x = REST_ARM.RightVector
	x = (x - dir * x:Dot(dir)).Unit
	return CFrame.fromMatrix(handG - dir * (ARM_HALF - 0.07), x, dir) * CFrame.Angles(0, math.rad(twist or 0), 0)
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
local function pumping()
	return os.clock() - S.pumpAt < PUMP.T
end

local function reload()
	if S.reloading or S.ammo >= CFG.Mag or S.reserve <= 0 or not S.equipped or drawing() or pumping() then return end
	S.reloading = true
	S.rl = { stage = "in", t0 = os.clock(), rack = S.ammo <= 0, stop = false, n = 0, ev = {} }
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

local HOLE_ID = "rbxassetid://134931750297274"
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
	local s = 0.5 + math.random() * 0.25
	core.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, s), NumberSequenceKeypoint.new(1, s * 1.2) })
	core:Emit(1)
	core.Texture = CFG.Flash[math.random(1, #CFG.Flash)]
	core.Size = NumberSequence.new(s * (0.6 + math.random() * 0.3))
	core:Emit(1)
	local g = 1 + math.random() * 0.4
	glow.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, g), NumberSequenceKeypoint.new(1, g * 1.3) })
	glow:Emit(1)
	sparks:Emit(math.random(4, 9))
	side.Texture = CFG.FlashSide[math.random(1, #CFG.FlashSide)]
	local w = 0.2 + math.random() * 0.1
	side.Width0 = w
	side.Width1 = w * (0.5 + math.random() * 0.4)
	muzzleTip.Position = muzzle.Position + TIP_DIR * (0.4 + math.random() * 0.3)
	side.Enabled = true
	light.Brightness = 4 + math.random() * 1.5
	task.delay(1 / 30, function()
		side.Enabled = false
		light.Brightness = 0
	end)
end

local function shoot()
	S.ammo -= 1
	S.lastShot = os.clock()
	S.pumpAt = os.clock()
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
	puff:Emit(5)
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

local PORT_PUSH = PORT_DEEP + Vector3.new(0, 0.01, -0.04)
local function bez(a, c, b, u)
	local v = 1 - u
	return a * (v * v) + c * (2 * v * u) + b * (u * u)
end
local function outCubic(u)
	u = math.clamp(u, 0, 1)
	return 1 - (1 - u) ^ 3
end
local function inOutCubic(u)
	u = math.clamp(u, 0, 1)
	return u < 0.5 and 4 * u * u * u or 1 - (-2 * u + 2) ^ 3 / 2
end
local function rnd(a)
	return (math.random() - 0.5) * 2 * a
end
local function newVar()
	return {
		dur = RL.cycle * (0.92 + math.random() * 0.16),
		pouch = START + Vector3.new(rnd(0.05), rnd(0.04), rnd(0.05)),
		swing = Vector3.new(-0.05 - math.random() * 0.06, -0.02 - math.random() * 0.05, 0.07 + math.random() * 0.07),
		drop = Vector3.new(rnd(0.03), -0.14 - math.random() * 0.06, 0.04 + math.random() * 0.05),
		roll = rnd(2.6),
		pitch = rnd(1.6),
		yaw = rnd(1.2),
		sy = 50 + math.random() * 25,
		sp = 12 + math.random() * 14,
	}
end
local function gunOff(now, roll, pitch, yaw)
	local h = math.sin(now * 1.7) * 0.5
	local h2 = math.sin(now * 1.13 + 1) * 0.4
	return PIVOT * CFrame.Angles(math.rad(pitch + h2), math.rad(yaw + h * 0.6), math.rad(roll + h)) * PIVOT:Inverse()
end
local function reloadStep(now)
	local r = S.rl
	local t = now - r.t0
	r.var = r.var or newVar()
	local v = r.var
	if r.stage == "in" then
		local a = math.clamp(t / RL.into, 0, 1)
		local w = smooth(a)
		local bump = math.sin(math.pi * math.clamp((a - 0.45) / 0.55, 0, 1))
		local hand = bez(PUMP_HAND, PUMP_HAND:Lerp(v.pouch, 0.5) + Vector3.new(-0.06, -0.15, 0.05), v.pouch, inOutCubic(a))
		local g = gunOff(now, v.roll * w - 3 * bump, -2.2 * math.sin(math.pi * a) + v.pitch * w, v.yaw * w)
		if r.stop then
			r.stage, r.t0, r.from = "out", now, hand
			r.w0 = w
		elseif a >= 1 then
			r.stage, r.t0, r.ev = "shell", now, {}
		end
		return w, hand, a > 0.72, { g = g, twist = -22 * w, fetch = w, sy = v.sy, sp = v.sp, push = 0 }
	elseif r.stage == "shell" then
		local u = t / v.dur
		local prev = r.prev or v
		local blend = smooth(u / 0.35)
		local roll = prev.roll + (v.roll - prev.roll) * blend
		local pitch = prev.pitch + (v.pitch - prev.pitch) * blend
		local yaw = prev.yaw + (v.yaw - prev.yaw) * blend
		local meet = math.sin(math.pi * math.clamp((u - 0.18) / 0.22, 0, 1))
		local hand, show, twist, fetch, push, sy, sp
		if u < 0.32 then
			local a = outCubic(u / 0.32)
			hand = bez(v.pouch, v.pouch:Lerp(PORT_IN, 0.5) + v.swing, PORT_IN, a)
			show, twist, fetch, push = true, -22 + 22 * a, 1 - a, 0
			sy, sp = v.sy * (1 - smooth(a)), v.sp * (1 - a)
		elseif u < 0.42 then
			local a = inOutCubic((u - 0.32) / 0.1)
			hand = PORT_IN:Lerp(PORT_PUSH, a)
			show, twist, fetch, push, sy, sp = a < 0.92, 14 * a, 0, a, 0, 0
		elseif u < 0.5 then
			local a = (u - 0.42) / 0.08
			hand = PORT_PUSH + Vector3.new(0, -0.006 * a, 0.005 * a)
			show, twist, fetch, push, sy, sp = false, 14, 0, 1, 0, 0
		else
			local a = inOutCubic((u - 0.5) / 0.5)
			r.nextVar = r.nextVar or newVar()
			local nv = r.nextVar
			hand = bez(PORT_PUSH, PORT_PUSH + v.drop, nv.pouch, a)
			local more = not r.last
			show, twist, fetch, push = more and a > 0.78, 14 - 36 * a, a, 0
			sy, sp = nv.sy, nv.sp
		end
		if u >= 0.37 and not r.ev.s then
			r.ev.s = true
			sfx(SFX.ShellIn, 0.85)
			S.ammo += 1
			S.reserve -= 1
			r.n += 1
			refreshAmmo()
			table.insert(S.th, { now, 0.045, Vector3.new(0, 0.009, -0.007), Vector3.new(1.7, rnd(0.6), -1.6 + rnd(0.6)) })
			S.cam.v += Vector3.new(math.rad(5), math.rad(rnd(2)), 0)
			r.last = S.ammo >= CFG.Mag or S.reserve <= 0 or r.stop
		end
		local g = gunOff(now, roll - 1.4 * meet, pitch - 0.8 * meet, yaw)
		if (u >= 0.47 and r.last) or (u >= 0.5 and r.stop) then
			r.stage, r.t0, r.from = "out", now, hand
			r.w0 = 1
		elseif u >= 1 then
			r.prev, r.var, r.nextVar, r.t0, r.ev = v, r.nextVar or newVar(), nil, now, {}
		end
		return 1, hand, show, { g = g, twist = twist, fetch = fetch, sy = sy, sp = sp, push = push }
	else
		local a = math.clamp(t / RL.out, 0, 1)
		local e = inOutCubic(a)
		local w = (r.w0 or 1) * (1 - e)
		local from = r.from or v.pouch
		local hand = bez(from, from:Lerp(PUMP_HAND, 0.5) + Vector3.new(-0.04, -0.13, 0.05), PUMP_HAND, e)
		local settle = math.sin(math.pi * math.clamp((a - 0.55) / 0.45, 0, 1))
		local g = gunOff(now, v.roll * w + 2.2 * settle, v.pitch * w - 1.2 * settle, v.yaw * w)
		if a >= 1 then
			S.reloading = false
			S.rl = nil
			table.insert(S.th, { now, 0.04, Vector3.new(0, -0.004, 0.004), Vector3.new(-0.8, rnd(0.4), rnd(0.6)) })
			if r.rack then
				S.pumpAt = now - PUMP.back0 + 0.02
				S.pumpEv = {}
				S.spent = false
			end
			refreshAmmo()
		end
		return w, hand, false, { g = g, twist = -22 * w, fetch = w * 0.5, sy = 0, sp = 0, push = 0 }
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
	camera.CFrame = camera.CFrame * S.shake:Inverse()
	local now = os.clock()
	if S.lastLook then
		local d = camera.CFrame:VectorToObjectSpace(S.lastLook)
		S.sw.p += Vector3.new(d.Y * 0.15, -d.X * 0.15, 0)
		S.sw.p = Vector3.new(math.clamp(S.sw.p.X, -SW_MAX, SW_MAX), math.clamp(S.sw.p.Y, -SW_MAX, SW_MAX), 0)
	end
	local ready = S.equipped and not drawing() and not S.reloading and not pumping()
	if ready and S.needRack then
		S.needRack = false
		S.pumpAt = now - PUMP.back0 + 0.02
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

	local pu = now - S.pumpAt
	local pump = pu < PUMP.T and pumpPos(pu) or 0
	if pu < PUMP.T + 0.1 then
		local ev = S.pumpEv
		if pu >= PUMP.back0 and not ev.b then
			ev.b = true
			sfx(SFX.PumpBack, 0.9)
		end
		if pu >= PUMP.back1 - 0.02 and not ev.e then
			ev.e = true
			if S.spent then eject() end
			S.spent = false
		end
		if pu >= PUMP.fwd0 and not ev.f then
			ev.f = true
			sfx(SFX.PumpFwd, 0.9)
		end
		if pu >= PUMP.fwd1 and not ev.h then
			ev.h = true
			table.insert(S.th, { now, 0.04, Vector3.new(0, 0, -0.006), Vector3.new(-0.9, (math.random() - 0.5) * 0.5, (math.random() - 0.5) * 0.8) })
		end
	end

	local loadW, hand, show, ex = 0, nil, false, nil
	if S.reloading and S.rl then
		loadW, hand, show, ex = reloadStep(now)
	end
	S.load = loadW
	local pumpPose = CFrame.new(0, -0.01 * pump, 0.025 * pump) * CFrame.Angles(math.rad(2 * pump), math.rad(-2 * pump), math.rad(-5 * pump))
	local target = TILT * HOLD * pumpPose * CFrame.new():Lerp(LOADPOSE, loadW) * (ex and ex.g or REST)
	S.wsm = S.wsm and S.wsm:Lerp(target, 1 - math.exp(-dt * 22)) or target
	local W = S.wsm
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
	root.CFrame = camera.CFrame * CFrame.new(OUT_POS * drawA) * bob * W * PIVOT * drawRot(drawA) * CFrame.Angles(S.sw.p.X, S.sw.p.Y, 0) * CFrame.Angles(S.rr.p.X, S.rr.p.Y, S.rr.p.Z) * PIVOT:Inverse() * CFrame.new(S.rp.p)
	motors.Gun.Transform = REST
	motors.Pump.Transform = CFrame.new(0, 0, PUMP.travel * pump)
	motors.RightArm.Transform = RSHIFT
	local handG = hand or (PUMP_HAND + PUMP_AXIS * (PUMP.travel * pump))
	local shoulder = SHOULDER_HI:Lerp(SHOULDER_LO, loadW) + Vector3.new(0, -0.07, 0.05) * (ex and ex.fetch or 0)
	motors.LeftArm.Transform = LC0_INV * armTo(handG, W, shoulder, ex and ex.twist)
	showHandShell(show)
	if show then
		local push = ex and ex.push or 0
		local tilt = ex and CFrame.Angles(math.rad(ex.sp), math.rad(ex.sy), 0) or REST
		handShell.CFrame = root.CFrame * GUN_C0 * CFrame.new(handG + Vector3.new(0.01, 0.13 + 0.03 * push, -0.02 - 0.12 * push)) * tilt * CFrame.Angles(0, math.rad(-90), 0)
		handHead.CFrame = handShell.CFrame * CFrame.new(0.14, 0, 0)
	end
	local vkNow, vkLast = S.vk.p, S.vkApplied or Vector3.zero
	S.vkApplied = vkNow
	camera.CFrame *= CFrame.Angles(math.rad(vkNow.X - vkLast.X), math.rad(vkNow.Y - vkLast.Y), 0)
	S.shake = CFrame.Angles(S.cam.p.X, S.cam.p.Y, 0)
	camera.CFrame = camera.CFrame * S.shake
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
		if (S.rl and S.rl.rack and S.rl.n > 0) or os.clock() - S.pumpAt < PUMP.fwd1 then
			S.needRack = true
		end
		S.queued = false
		S.reloading = false
		S.rl = nil
		S.pumpAt = -10
		showHandShell(false)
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
