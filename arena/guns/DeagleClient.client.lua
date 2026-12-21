local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UIS = game:GetService("UserInputService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local SoundService = game:GetService("SoundService")
local Debris = game:GetService("Debris")
local TweenService = game:GetService("TweenService")

local player = Players.LocalPlayer
local camera = workspace.CurrentCamera
local Guns = require(ReplicatedStorage:WaitForChild("GunConfig"))
local remote = ReplicatedStorage:WaitForChild("GunRemote")

-- Desert Eagle .357 client: same system as PistolClient (USP), its own gun model and stats. The gold one (Vargo) only changes the paint.
local TOOL_NAMES = { ["Desert Eagle"] = false, ["Gold Desert Eagle"] = false } -- no silencer for the Deagle
local GOLD_TOOL = "Gold Desert Eagle"
local G = Guns.DesertEagle
local V = G.View
local K = G.Kick
local SC = V.Scale
local SKIN = Color3.fromRGB(234, 184, 146)
local ARM = Vector3.new(0.348, 2.157, 0.361)
local LEN = ARM.Y
local FX = {
	Flash = { "rbxassetid://129601674159879", "rbxassetid://100601335369827", "rbxassetid://78303964923788" },
	Glow = "rbxassetid://78615440676567",
	Spark = "rbxassetid://115254309039535",
	Smoke = "rbxassetid://115713613702198",
	Shot = { "rbxassetid://127983700182255", 1.3, 1 }, -- heavy real recording (freesound 876006, CC0), picked for the Deagle
	Tail = { "rbxassetid://71845278316159", 0.08 },
	ShotSD = { "rbxassetid://108031286274628", 0.7, 1 }, -- SIG P226 suppressed (real recording, user pick)
}

local function rad(v)
	return CFrame.Angles(math.rad(v.X), math.rad(v.Y), math.rad(v.Z))
end

local folder = Instance.new("Folder")
folder.Name = "DeagleView"

local function makeArm(name)
	local p = Instance.new("Part")
	p.Name = name
	p.Size = ARM
	p.Color = SKIN
	p.Material = Enum.Material.SmoothPlastic
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.CastShadow = false
	local m = Instance.new("SpecialMesh")
	m.MeshType = Enum.MeshType.FileMesh
	m.MeshId = "rbxasset://fonts/leftarm.mesh"
	m.Scale = Vector3.new(ARM.X, ARM.Y / 2, ARM.Z)
	m.Parent = p
	p.Parent = folder
	return p
end
local armR, armL = makeArm("RightArm"), makeArm("LeftArm")

local gun = ReplicatedStorage:WaitForChild("Guns"):WaitForChild(G.Model):Clone()
gun:ScaleTo(SC)
gun.Parent = folder
local pivot = gun:GetPivot()
local parts, rel, group = {}, {}, {}
for _, p in ipairs(gun:GetDescendants()) do
	if p:IsA("BasePart") then
		p.Anchored = true
		p.CanCollide = false
		p.CanQuery = false
		p.CanTouch = false
		p.CastShadow = false
		table.insert(parts, p)
		rel[p] = pivot:ToObjectSpace(p.CFrame)
		group[p] = p.Name == G.Groups.Slide and "slide" or (p.Name == "Magazine" and "mag") or nil
	end
end
local magPart = gun:FindFirstChild("Magazine", true)
-- gold copy: same parts, colours taken from ReplicatedStorage.Guns.DesertEagle357_Gold
local paint = {}
do
	local goldSrc = ReplicatedStorage.Guns:FindFirstChild("DesertEagle357_Gold")
	for _, p in ipairs(parts) do
		local g = goldSrc and goldSrc:FindFirstChild(p.Name, true)
		paint[p] = { p.Color, p.Material, g and g.Color or p.Color, g and g.Material or p.Material }
	end
end
local function setGold(on)
	for p, c in pairs(paint) do
		p.Color = on and c[3] or c[1]
		p.Material = on and c[4] or c[2]
	end
end
local slidePart
for _, p in ipairs(parts) do
	if group[p] == "slide" and (not slidePart or p.Size.Magnitude > slidePart.Size.Magnitude) then
		slidePart = p
	end
end

local SFX = {
	DryPistol = "rbxassetid://112461196875781",
	DryRifle = "rbxassetid://79215911493437",
	AKMagOut = "rbxassetid://79353004725229",
	AKMagIn = "rbxassetid://79828491543713",
	PistolMagOut = "rbxassetid://124552343108788",
	PistolMagIn = "rbxassetid://116536605285934",
	SlideRelease = "rbxassetid://127004958396188",
	MagFloor = "rbxassetid://83449917197051",
	ShellFloor = "rbxassetid://72854491055619",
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
local dry = Instance.new("Sound")
dry.SoundId = SFX.DryPistol
dry.Volume = 0.6
dry.Parent = SoundService
local clickAt = 0
local function dryClick()
	if os.clock() - clickAt < 0.25 then
		return
	end
	clickAt = os.clock()
	dry.PlaybackSpeed = 1.05 + math.random() * 0.1
	dry.TimePosition = 0
	dry:Play()
end

local casings = {}
local casingTpl = ReplicatedStorage:FindFirstChild("GunFX") and ReplicatedStorage.GunFX:FindFirstChild("Casing357")
local function eject(at, right, up, back)
	local c
	if casingTpl then
		c = casingTpl:Clone()
	else
		c = Instance.new("Part")
		c.Size = Vector3.new(0.042, 0.042, 0.08)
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
	c.AssemblyLinearVelocity = base + right * (10 + math.random() * 3) + up * (8 + math.random() * 3) + back * (1.5 + math.random())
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

local muzzleAtt = Instance.new("Attachment")
local muzzlePart = Instance.new("Part")
muzzlePart.Name = "Muzzle"
muzzlePart.Size = Vector3.new(0.05, 0.05, 0.05)
muzzlePart.Transparency = 1
muzzlePart.Anchored = true
muzzlePart.CanCollide = false
muzzlePart.CanQuery = false
muzzlePart.CanTouch = false
muzzlePart.Parent = folder
muzzleAtt.Parent = muzzlePart

-- SIG SRD silencer (from the gun kit), screwed onto the muzzle; the muzzle effects move to its front end
local silencer
do
	local src = ReplicatedStorage:FindFirstChild("Suppressors")
	src = src and src:FindFirstChild("SIG SRD")
	local part = src and src:FindFirstChildWhichIsA("BasePart", true)
	if part then
		silencer = part:Clone()
		silencer.Name = "Silencer"
		silencer.Anchored = true
		silencer.CanCollide = false
		silencer.CanQuery = false
		silencer.CanTouch = false
		silencer.CastShadow = false
		silencer.Size *= SC
		local m = silencer:FindFirstChildOfClass("SpecialMesh")
		if m then m.Scale *= SC end
		silencer.Transparency = 1
		silencer.Parent = folder
	end
end
local SIL_INSET = 0.045 -- muzzle point is 0.032 ahead of the barrel/slide face; can overlaps the barrel 0.013 (no gap)
local function setSilencer(on)
	if silencer then
		silencer.Transparency = on and 0 or 1
		muzzleAtt.Position = on and Vector3.new(0, 0, -(silencer.Size.Z - SIL_INSET)) or Vector3.zero
	end
end

local function emitter(texture, life)
	local pe = Instance.new("ParticleEmitter")
	pe.Texture = texture
	pe.LightEmission = 1
	pe.LightInfluence = 0
	pe.Rate = 0
	pe.Speed = NumberRange.new(0)
	pe.Lifetime = NumberRange.new(life)
	pe.Rotation = NumberRange.new(0, 360)
	pe.LockedToPart = true
	pe.Parent = muzzleAtt
	return pe
end
local flash = emitter(FX.Flash[1], 0.035)
flash.Size = NumberSequence.new(0.32)
local glow = emitter(FX.Glow, 0.05)
glow.Size = NumberSequence.new(0.55)
glow.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.45), NumberSequenceKeypoint.new(1, 1) })
local smoke = emitter(FX.Smoke, 0.7)
smoke.LightEmission = 0
smoke.LightInfluence = 0.6
smoke.Color = ColorSequence.new(Color3.fromRGB(205, 206, 210))
smoke.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.02), NumberSequenceKeypoint.new(1, 0.16) })
smoke.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.15, 0.8), NumberSequenceKeypoint.new(1, 1) })
smoke.Speed = NumberRange.new(0.12, 0.25)
smoke.Acceleration = Vector3.new(0, 0.5, 0)
local light = Instance.new("PointLight")
light.Color = Color3.fromRGB(255, 180, 90)
light.Range = 10
light.Brightness = 0
light.Shadows = false
light.Parent = muzzleAtt

local shotSound = Instance.new("Sound")
shotSound.SoundId = FX.Shot[1]
shotSound.Volume = FX.Shot[2]
shotSound.PlaybackSpeed = FX.Shot[3]
shotSound.Parent = SoundService

local shotSoundSD = Instance.new("Sound")
shotSoundSD.SoundId = FX.ShotSD[1]
shotSoundSD.Volume = FX.ShotSD[2]
shotSoundSD.Parent = SoundService
local tailSound = Instance.new("Sound")
tailSound.SoundId = FX.Tail[1]
tailSound.Volume = FX.Tail[2]
tailSound.Parent = SoundService

local S = {
	equipped = false, tool = nil, ammo = G.MagSize, reserve = G.Reserve, last = 0, heat = 0,
	anim = nil, animT = 0, events = {}, reloading = false, slide = 0, slideLock = false, slideAt = -1,
	rp = { p = Vector3.zero, v = Vector3.zero }, pw = { p = 0, v = 0 }, th = {}, gp = { p = Vector3.zero, v = Vector3.zero }, go = { p = Vector3.zero, v = Vector3.zero }, rr = { p = Vector3.zero, v = Vector3.zero }, vk = { p = Vector3.zero, v = Vector3.zero },
	t = 0, bob = 0, bobA = 0, run = 0, crouch = 0, swX = 0, swY = 0, sX = 0, sY = 0, lastCam = nil, held = false, tap = false, holsterAt = nil, drawAt = -10,
}

local function chase(sp, target, w, zeta, dt)
	local n = math.max(1, math.ceil(dt * 240))
	local h = dt / n
	for _ = 1, n do
		sp.v += ((target - sp.p) * (w * w) - sp.v * (2 * zeta * w)) * h
		sp.p += sp.v * h
	end
end

local function spring(sp, k, damp, dt)
	local n = math.max(1, math.ceil(dt * 240))
	local h = dt / n
	for _ = 1, n do
		sp.v += (-sp.p * k - sp.v * damp) * h
		sp.p += sp.v * h
	end
end

local function ease(u, kind)
	if kind == "out" then
		return 1 - (1 - u) * (1 - u)
	elseif kind == "in" then
		return u * u
	end
	return u * u * (3 - 2 * u)
end

local function sample(track, t, zero)
	if not track or #track == 0 then
		return zero
	end
	if t <= track[1][1] then
		return track[1][2]
	end
	for i = 2, #track do
		local b = track[i]
		if t <= b[1] then
			local a = track[i - 1]
			local u = ease((t - a[1]) / math.max(1e-4, b[1] - a[1]), b[3])
			return a[2] + (b[2] - a[2]) * u
		end
	end
	return track[#track][2]
end

local GUN_NAME = "Desert Eagle"
local function refreshAmmo()
	if not S.equipped then
		return
	end
	GUN_NAME = S.gold and "Gold Desert Eagle" or "Desert Eagle"
	player:SetAttribute("GunName", GUN_NAME)
	player:SetAttribute("Ammo", S.ammo)
	player:SetAttribute("AmmoReserve", S.reserve)
	player:SetAttribute("AmmoMax", G.MagSize)
end
local function clearAmmo()
	if player:GetAttribute("GunName") == GUN_NAME then
		player:SetAttribute("GunName", nil)
	end
end

local function play(name, onDone)
	local a = G.Anims[name]
	S.anim, S.animT, S.animDone = a, 0, onDone
	S.events = {}
	for _, e in ipairs(a.events or {}) do
		table.insert(S.events, { e[1], e[2] })
	end
end

local function dropMag(at, dir)
	if not magPart then
		return
	end
	local m = magPart:Clone()
	m.Anchored = false
	m.CanCollide = true
	m.CanQuery = false
	m.CanTouch = true
	m.LocalTransparencyModifier = 0
	m.CFrame = at
	pcall(function()
		m.CollisionGroup = "GunDebris"
	end)
	m.Parent = workspace
	m.AssemblyLinearVelocity = dir and dir.Unit * 4 or camera.CFrame.UpVector * -2
	task.delay(5, function()
		if m.Parent then
			game:GetService("TweenService"):Create(m, TweenInfo.new(0.8, Enum.EasingStyle.Sine), { Transparency = 1 }):Play()
			task.delay(0.85, function()
				m:Destroy()
			end)
		end
	end)
end

local function onEvent(name)
	if name == "MagIn" then
		local take = math.min(G.MagSize, S.reserve)
		S.ammo = (S.chambered and 1 or 0) + take
		S.reserve -= take
		refreshAmmo()
		sfx(SFX.PistolMagIn, nil, 0.8, 0.97 + math.random() * 0.06)
		table.insert(S.th, { os.clock(), 0.05, Vector3.new(0, 0.017, 0), Vector3.new(-1.45, (math.random() - 0.5) * 0.8, (math.random() - 0.5) * 1.2) })
	elseif name == "MagDrop" then
		S.dropMag = true
	elseif name == "MagRelease" then
		S.go.v += Vector3.new(10, 0, -12)
		sfx(SFX.PistolMagOut, nil, 0.7, 0.97 + math.random() * 0.06)
	elseif name == "SlideHome" then
		sfx(SFX.SlideRelease, nil, 0.75, 0.97 + math.random() * 0.06)
		table.insert(S.th, { os.clock(), 0.016, Vector3.new(0, 0, -0.006), Vector3.new(-0.8, 0, (math.random() - 0.5) * 0.4) })
	elseif name == "SlideRelease" then
		S.gp.v += Vector3.new(0, 0.1, 0.2)
		S.go.v += Vector3.new(24, 0, 5)
		S.slideLock = false
		S.slideAt = os.clock() - G.SlideTime.Back
	end
end

local DRAW_T, HOLSTER_T, FIST_LEAD = 0.5, 0.24, 0.12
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
	if not S.equipped or drawing() or S.reloading or S.anim or S.ammo >= G.MagSize or S.reserve <= 0 then
		return
	end
	local empty = S.ammo == 0
	if not empty and math.min(G.MagSize, S.reserve) <= S.ammo - 1 then
		return
	end
	S.reloading = true
	S.chambered = not empty
	S.slideLock = false
	play(empty and "ReloadEmpty" or "ReloadTactical", function()
		S.reloading = false
	end)
end
-- TEMP tuner hooks (GunTuner): hold offset + live access to the View and the reload keys. Remove with the GunTuner before release.
local TUNE = { hpos = Vector3.new(0.000, 0.000, 0.000), hrot = Vector3.new(0.000, 0.000, 0.000) }
TUNE.V, TUNE.anims, TUNE.sample = V, G.Anims, sample
TUNE.start = function()
	if S.ammo >= G.MagSize then S.ammo = G.MagSize - 1 end
	reload()
end
_G.DeagleTune = TUNE

local rayParams = RaycastParams.new()
rayParams.FilterType = Enum.RaycastFilterType.Exclude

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
	pe.Texture = FX.Spark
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
	dust.Texture = FX.Smoke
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

local function shoot()
	S.ammo -= 1
	S.last = os.clock()
	refreshAmmo()
	remote:FireServer("shot")
	local char = player.Character
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	local moving = hum and hum.MoveDirection.Magnitude > 0.1
	local air = hum and hum.FloorMaterial == Enum.Material.Air
	local spread = G.Spread.Hip + S.heat + (moving and G.Spread.Move or 0) + (air and G.Spread.Air or 0)
	S.heat = math.min(G.Spread.Max, S.heat + G.Spread.PerShot)
	local cam = camera.CFrame
	local r = math.rad(spread) * math.sqrt(math.random())
	local a = math.random() * math.pi * 2
	local dir = (cam * CFrame.Angles(math.sin(a) * r, math.cos(a) * r, 0)).LookVector
	rayParams.FilterDescendantsInstances = { char, folder }
	local hit = workspace:Raycast(cam.Position, dir * G.Range, rayParams)
	if hit then
		local model = hit.Instance:FindFirstAncestorOfClass("Model")
		local h = model and model:FindFirstChildOfClass("Humanoid")
		if h and model ~= char then
			remote:FireServer("hit", model, hit.Instance.Name == "Head", cam.Position, hit.Position, hit.Instance, hit.Normal)
		else
			impact(hit.Position, hit.Normal)
			hole(hit)
		end
	end
	if S.sd then
		smoke:Emit(1)
	else
		flash.Texture = FX.Flash[math.random(1, #FX.Flash)]
		flash:Emit(1)
		glow:Emit(1)
		smoke:Emit(2)
	end
	if slidePart then
		local cam = camera.CFrame
		eject(slidePart.Position + cam.RightVector * 0.03 + cam.UpVector * 0.02, cam.RightVector, cam.UpVector, -cam.LookVector)
	end
	light.Brightness = S.sd and 0 or 3
	local c = (S.sd and shotSoundSD or shotSound):Clone()
	c.PlaybackSpeed = (S.sd and FX.ShotSD[3] or FX.Shot[3]) * (0.96 + math.random() * 0.08)
	c.Parent = SoundService
	c:Play()
	Debris:AddItem(c, 2)
	if not S.sd then
		task.delay(0.05, function()
			tailSound.PlaybackSpeed = 0.97 + math.random() * 0.06
			tailSound.TimePosition = 0
			tailSound:Play()
		end)
	end
	local side = math.random() < 0.5 and -1 or 1
	S.rp.v += Vector3.new(0, 0.04, K.Back * 30)
	S.rr.v += Vector3.new(K.Rise * 30, side * K.Twist * 20, side * K.Roll * 20)
	S.vk.v += Vector3.new(K.Pitch * 14, side * K.Yaw * 14, 0)
	S.slideAt = os.clock()
	if S.ammo <= 0 then
		S.slideLock = true
	end
end

local function canFire()
	return S.equipped and not drawing() and not S.reloading and not S.anim and os.clock() - S.last >= G.FireGap and S.run < 0.3
end

local function trigger()
	if not canFire() then
		return
	end
	if S.ammo > 0 then
		shoot()
	else
		dryClick()
		if S.reserve > 0 then
			reload()
		end
	end
end

local function hookHUD()
	local hud = player:WaitForChild("PlayerGui"):WaitForChild("HitHUD", 60)
	if not hud then
		return
	end
	hud:WaitForChild("FireDown").Event:Connect(function()
		if S.equipped then
			trigger()
		end
	end)
	hud:WaitForChild("ReloadPressed").Event:Connect(function()
		if S.equipped then
			reload()
		end
	end)
end

UIS.InputBegan:Connect(function(input, processed)
	if processed or not S.equipped then
		return
	end
	if input.UserInputType == Enum.UserInputType.MouseButton1 then
		trigger()
	elseif input.KeyCode == Enum.KeyCode.R then
		reload()
	end
end)

local function equip(on, tool)
	if on == S.equipped then
		return
	end
	S.equipped = on
	S.tool = on and tool or nil
	if on then
		S.sd = false
		setSilencer(false)
		S.gold = tool.Name == GOLD_TOOL
		setGold(S.gold)
	end
	if on then
		local lead = player:GetAttribute("Holding") and 0 or FIST_LEAD
		player:SetAttribute("Holding", true)
		local until_ = player:GetAttribute("GunHolsterUntil") or 0
		S.holsterAt = nil
		S.drawAt = math.max(os.clock() + lead, until_)
	else
		S.holsterAt = os.clock()
		player:SetAttribute("GunHolsterUntil", os.clock() + HOLSTER_T)
	end
	if on then
		refreshAmmo()
	else
		clearAmmo()
	end
	S.gp.p, S.gp.v, S.go.p, S.go.v = Vector3.zero, Vector3.zero, Vector3.zero, Vector3.zero
	S.pw.p, S.pw.v = 0, 0
	table.clear(S.th)
	S.anim = nil
	S.reloading = false
	if on then
		folder.Parent = camera
	end
end

local function hookTool(tool)
	if tool:IsA("Tool") and TOOL_NAMES[tool.Name] ~= nil and not tool:GetAttribute("DeagleHooked") then
		tool:SetAttribute("DeagleHooked", true)
		tool.Equipped:Connect(function()
			equip(true, tool)
		end)
		tool.Unequipped:Connect(function()
			equip(false)
		end)
	end
end

local function hookChar(char)
	S.ammo, S.reserve = G.MagSize, G.Reserve
	S.slideLock = false
	refreshAmmo()
	equip(false)
	char.ChildAdded:Connect(hookTool)
	local bp = player:WaitForChild("Backpack")
	bp.ChildAdded:Connect(hookTool)
	for _, t in ipairs(bp:GetChildren()) do
		hookTool(t)
	end
	for _, t in ipairs(char:GetChildren()) do
		hookTool(t)
	end
end
player.CharacterAdded:Connect(hookChar)
if player.Character then
	task.spawn(hookChar, player.Character)
end
task.spawn(hookHUD)

local function placeArm(part, hand, shoulder, inset)
	local dir = (shoulder - hand).Unit
	local center = hand + dir * (LEN / 2 - inset)
	local right = camera.CFrame.RightVector
	right = (right - dir * right:Dot(dir))
	if right.Magnitude < 1e-3 then
		right = Vector3.xAxis
	end
	part.CFrame = CFrame.fromMatrix(center, right.Unit, dir)
end

local moveParts, moveCFs = {}, {}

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
RunService:BindToRenderStep("DeagleView", Enum.RenderPriority.Camera.Value + 1, function(dt)
	dt = math.min(dt, 1 / 20)
	S.heat = math.max(0, S.heat - G.Spread.Recover * dt)
	light.Brightness = math.max(0, light.Brightness - dt * 40)
	spring(S.rp, K.Stiff, K.Damp, dt)
	spring(S.rr, K.Stiff, K.Damp, dt)
	spring(S.vk, K.ViewStiff, K.ViewDamp, dt)
	local c = player.Character
	local hum = c and c:FindFirstChildOfClass("Humanoid")
	local root = c and c:FindFirstChild("HumanoidRootPart")
	if (not S.equipped and not S.holsterAt) or not hum or not root or hum.Health <= 0 then
		if S.holsterAt then
			holsterDone()
		end
		folder.Parent = nil
		S.vkApplied = nil
		return
	end
	local drawA, holstered = drawAmount(os.clock())
	if holstered or (not S.holsterAt and os.clock() < S.drawAt) then
		if holstered then
			holsterDone()
		end
		folder.Parent = nil
		S.vkApplied = nil
		return
	end
	folder.Parent = camera
	local kickNow = S.vk.p
	local kickLast = S.vkApplied or Vector3.zero
	S.vkApplied = kickNow
	if not TUNE.viewCF then camera.CFrame *= CFrame.Angles(math.rad(kickNow.X - kickLast.X), math.rad(kickNow.Y - kickLast.Y), 0) end
	local cam = TUNE.viewCF or camera.CFrame
	S.t += dt

	local vel = root.AssemblyLinearVelocity
	local planar = Vector3.new(vel.X, 0, vel.Z).Magnitude
	local grounded = hum.FloorMaterial ~= Enum.Material.Air
	local moving = grounded and planar > 1

	S.bobA += ((moving and bobAmp(planar) or 0) - S.bobA) * math.min(1, dt * 8)
	S.bob += dt * stepRate(planar)
	S.run = 0
	S.crouch += ((player:GetAttribute("Crouch") and 1 or 0) - S.crouch) * math.min(1, dt * 8)
	if S.lastCam then
		local d = S.lastCam:ToObjectSpace(cam)
		local rx, ry = d:ToEulerAnglesYXZ()
		S.swX = math.clamp(S.swX + ry * 0.1, -0.04, 0.04)
		S.swY = math.clamp(S.swY - rx * 0.1, -0.04, 0.04)
	end
	S.lastCam = cam
	S.swX += (-S.swX) * math.min(1, dt * 6)
	S.swY += (-S.swY) * math.min(1, dt * 6)
	S.sX += (S.swX - S.sX) * math.min(1, dt * 10)
	S.sY += (S.swY - S.sY) * math.min(1, dt * 10)

	local animPos, animRot, left, magOut, magOff, magShow, away, rik, gTarget, oTarget, pTarget = Vector3.zero, Vector3.zero, 0, 0, Vector3.zero, 1, 0, 0, Vector3.zero, Vector3.zero, 0
	if S.anim then
		S.animT += dt
		if TUNE.freeze then S.animT = TUNE.freeze end
		TUNE.t = S.animT
		local a, t = S.anim, S.animT
		animPos = sample(a.pos, t, Vector3.zero)
		animRot = sample(a.rot, t, Vector3.zero)
		left = sample(a.left, t, 0)
		magOut = sample(a.magOut, t, 0)
		magOff = sample(a.magOff, t, Vector3.zero)
		magShow = sample(a.magShow, t, 1)
		away = sample(a.away, t, 0)
		rik = sample(a.rik, t, 0)
		gTarget = sample(a.gpos, t, Vector3.zero)
		oTarget = sample(a.ori, t, Vector3.zero)
		pTarget = sample(a.pose, t, 0)
		for i = #S.events, 1, -1 do
			if t >= S.events[i][1] then
				onEvent(S.events[i][2])
				table.remove(S.events, i)
			end
		end
		if t >= a.Time then
			local done = S.animDone
			S.anim = nil
			if done then
				done()
			end
		end
	end

	chase(S.gp, gTarget, 21, 0.85, dt)
	chase(S.go, oTarget, 18, 0.82, dt)
	chase(S.pw, pTarget, 16, 1, dt)
	local animOri = S.go.p
	local rc = V.RightArmCF or CFrame.new()
	local pe1, pe2 = rc.Position + rc.UpVector * (LEN / 2), rc.Position - rc.UpVector * (LEN / 2)
	local pivot = pe1.Magnitude < pe2.Magnitude and pe1 or pe2
	animPos += S.gp.p
	local hip = CFrame.new(TUNE.hpos) * (V.HipCF or CFrame.new(V.Hip.Pos) * rad(V.Hip.Rot)) * rad(TUNE.hrot)
	local spr = CFrame.new(V.Sprint.Pos) * rad(V.Sprint.Rot)
	local base = hip:Lerp(spr, S.run)
	local breathe = math.sin(S.t * 1.7) * 0.008
	local a = S.bobA
	local bob = Vector3.new(math.sin(S.bob) * 0.002 * a - S.sX, (math.cos(2 * S.bob) - 1) * 0.5 * 0.01 * a + breathe + S.sY - 0.05 * S.crouch, 0)
	local rp, rr = S.rp.p, S.rr.p
	local gunCF = cam * CFrame.new(OUT_POS * drawA) * CFrame.new(bob) * base * drawRot(drawA) * CFrame.new(rp * Vector3.new(0, 1, 1)) * CFrame.Angles(math.rad(rr.X), math.rad(rr.Y), math.rad(rr.Z)) * CFrame.new(animPos) * rad(animRot)
	local handCF = gunCF
	gunCF = gunCF * CFrame.new(pivot) * CFrame.fromOrientation(math.rad(animOri.X), math.rad(animOri.Y), math.rad(animOri.Z)) * CFrame.new(-pivot)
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
		local gpt = V.MagGrip * SC
		gunCF = gunCF * CFrame.new(gpt + tp) * CFrame.Angles(math.rad(tr.X), math.rad(tr.Y), math.rad(tr.Z)) * CFrame.new(-gpt)
	end
	local ra = G.Anims.ReloadTactical
	local gw = math.clamp(S.pw.p, 0, 1)
	if gw > 0 and ra.GunOnlyPos then
		local gr = ra.GunOnlyRot * gw
		gunCF = (gunCF + handCF:VectorToWorldSpace(ra.GunOnlyPos * gw)) * CFrame.fromOrientation(math.rad(gr.X), math.rad(gr.Y), math.rad(gr.Z))
	end
	TUNE.gunRot = cam:ToObjectSpace(gunCF).Rotation -- TEMP tuner: lets it edit reload keys in screen axes

	local now = os.clock()
	local back
	if S.slideLock then
		back = 1
	else
		local e = now - S.slideAt
		local sb, sf = G.SlideTime.Back, G.SlideTime.Forward
		if e < sb then
			back = e / sb
		elseif e < sb + sf then
			back = 1 - (e - sb) / sf
		else
			back = 0
		end
	end
	if S.anim and S.anim.slide then
		back = sample(S.anim.slide, S.animT, 0)
	end
	local slideCF = CFrame.new(0, 0, V.SlideTravel * SC * back)
	local magCF = CFrame.new(V.MagAxis * (magOut * SC) + magOff * SC)

	table.clear(moveParts)
	table.clear(moveCFs)
	for _, p in ipairs(parts) do
		local g = group[p]
		local cf = gunCF * rel[p]
		if g == "slide" then
			cf = gunCF * slideCF * rel[p]
		elseif g == "mag" then
			cf = gunCF * magCF * rel[p]
			p.LocalTransparencyModifier = magShow < 0.5 and 1 or 0
		end
		table.insert(moveParts, p)
		table.insert(moveCFs, cf)
	end
	workspace:BulkMoveTo(moveParts, moveCFs, Enum.BulkMoveMode.FireCFrameChanged)
	muzzlePart.CFrame = gunCF * CFrame.new(V.Muzzle * SC)
	if silencer and S.sd then
		silencer.CFrame = muzzlePart.CFrame * CFrame.new(0, 0, -(silencer.Size.Z / 2 - SIL_INSET))
	end

	if S.dropMag then
		S.dropMag = nil
		dropMag(gunCF * magCF * rel[magPart], (gunCF * magCF):VectorToWorldSpace(V.MagAxis))
	end

	if V.RightArmCF then
		armR.CFrame = handCF * V.RightArmCF
		if gw > 0 and ra.RightArmPos then
			local hw = (handCF * pivot)
			local rr2 = ra.RightArmRot * gw
			local spin = handCF.Rotation * CFrame.fromOrientation(math.rad(rr2.X), math.rad(rr2.Y), math.rad(rr2.Z)) * handCF.Rotation:Inverse()
			armR.CFrame = (CFrame.new(hw) * spin * CFrame.new(-hw) * armR.CFrame) + handCF:VectorToWorldSpace(ra.RightArmPos * gw)
		end
		if rik > 0.001 then
			local rc = V.RightArmCF
			local e1, e2 = rc.Position + rc.UpVector * (LEN / 2), rc.Position - rc.UpVector * (LEN / 2)
			local hand, far = e1, e2
			if e2.Magnitude < e1.Magnitude then
				hand, far = e2, e1
			end
			local rigid = armR.CFrame
			placeArm(armR, gunCF * (V.RightReloadHand and V.RightReloadHand * SC or hand), cam * (V.RightReloadShoulder or hip * far), 0)
			armR.CFrame = rigid:Lerp(armR.CFrame, rik)
		end
		local rest = gunCF * V.LeftArmCF
		if left > 0.001 then
			local magGrip = (gunCF * magCF * CFrame.new(V.MagGrip * SC)).Position
			placeArm(armL, magGrip, cam * (V.LeftReloadShoulder or V.LeftShoulderCam), V.LeftInset)
			armL.CFrame = rest:Lerp(armL.CFrame, left)
		else
			armL.CFrame = rest
		end
	else
		local rHand = (gunCF * CFrame.new(V.RightHand * SC)).Position
		local rShoulder = (cam * CFrame.new(V.RightShoulder)).Position
		placeArm(armR, rHand, rShoulder, V.RightInset)
		local gripL = (gunCF * CFrame.new(V.LeftHand * SC)).Position
		local magGrip = (gunCF * magCF * CFrame.new(V.MagGrip * SC)).Position
		local lHand = gripL:Lerp(magGrip, left)
		local lShoulder = (cam * CFrame.new(V.LeftShoulder)).Position
		placeArm(armL, lHand, lShoulder, V.LeftInset)
	end
	if away > 0.001 and V.LeftAway then
		armL.CFrame = armL.CFrame + cam:VectorToWorldSpace(V.LeftAway) * away
	end
end)
