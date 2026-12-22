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
local Motion = require(ReplicatedStorage:WaitForChild("GunMotion")) -- springs, hand paths, breathing, sway, arms

-- Desert Eagle .357 client: same system as PistolClient (USP), its own gun model and stats. The gold one (Vargo) only changes the paint.
local TOOL_NAMES = { ["Desert Eagle"] = false, ["Gold Desert Eagle"] = false } -- no silencer for the Deagle
local GOLD_TOOL = "Gold Desert Eagle"
local G = Guns.DesertEagle
local V = G.View
local K = G.Kick
local SC = V.Scale
local V3, ZERO, deg = Vector3.new, Vector3.zero, Motion.deg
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
		group[p] = p.Name == G.Groups.Slide and "slide" or (p.Name == "Magazine" and "mag") or (p.Name == "Hammer" and "hammer") or nil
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
	anim = nil, animT = 0, events = {}, reloading = false, slideLock = false, slideAt = -1,
	vk = Motion.vec(), cam = Motion.vec(), shake = CFrame.new(), vkApplied = nil, bob = 0, bobA = 0, crouch = 0, holsterAt = nil, drawAt = -10,
}

-- ===== rig facts. gun space = the model pivot, view space = in front of the camera =====
local HALF = LEN / 2
local function handEnd(cf) -- which end of an arm block holds the gun
	return (cf * V3(0, HALF, 0)).Magnitude < (cf * V3(0, -HALF, 0)).Magnitude and HALF or -HALF
end
local HIP = V.HipCF
local R_ARM, L_ARM = V.RightArmCF, V.LeftArmCF
local R_HALF, L_HALF = handEnd(R_ARM), handEnd(L_ARM)
local R_HAND, L_HAND = R_ARM * V3(0, R_HALF, 0), L_ARM * V3(0, L_HALF, 0) -- where the hands touch the gun
local L_LOW = V3(-0.30, -1.50, -0.85) -- left hand below the picture
local M = G.Motion
local K_HZ, K_Z = math.sqrt(K.Stiff) / (2 * math.pi), K.Damp / (2 * math.sqrt(K.Stiff))
local life = Motion.life(M.Life)
local Q = M.Kick
local kick = Motion.kick({ posHz = Q.wristHz, posZ = Q.wristZ, rotHz = Q.wristHz, rotZ = Q.wristZ, armHz = Q.armHz, armZ = Q.armZ })
local KICK_FAR = 1 / Motion.push(1, K_HZ, K_Z) -- how far the tuned recoil goes for its strength
local knock = Motion.kick({ posHz = M.KnockHz, posZ = 0.42, rotHz = M.KnockHz * 0.9, rotZ = 0.42 })
local draw = Motion.draw(V3(0.1, -0.80, 0.22), deg(-44, 10, -20), M.Draw)
local grip = Motion.glide(0) -- left hand: 0 = below the picture, 1 = on the gun
local handover = Motion.blend(3.8)
local head = Motion.head() -- the camera leans with the work and feels the knocks
local gunP, gunR, pose = Motion.vec(), Motion.vec(), Motion.num()
local function wob(a) -- small random part, so no two are the same
	return (math.random() - 0.5) * 2 * a
end
local function sample(track, t, zero)
	if not track or #track == 0 then
		return zero
	end
	return Motion.at(track, t)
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
	local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
	Motion.fall(m, (root and root.AssemblyLinearVelocity or Vector3.zero) + (dir and dir.Unit or -camera.CFrame.UpVector) * 7, camera.CFrame.RightVector * -1.5)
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
		knock:hit(V3(wob(0.002), 0.020, 0.003) * M.Seat, deg(-1.9, 0.6 + wob(0.4), -1.1 + wob(0.6)) * M.Seat) -- palm drives it home from below
		head:hit(0.42 * M.Head, 0, -0.26 * M.Head)
	elseif name == "MagDrop" then
		S.dropMag = true
	elseif name == "MagRelease" then
		knock:hit(V3(-0.002, 0.004, 0.005), deg(1.6, -0.5, -1.5 + wob(0.3))) -- thumb on the button, the wrist flicks
		head:hit(0.14 * M.Head, 0, -0.10 * M.Head)
		sfx(SFX.PistolMagOut, nil, 0.7, 0.97 + math.random() * 0.06)
	elseif name == "SlideHome" then
		sfx(SFX.SlideRelease, nil, 0.75, 0.97 + math.random() * 0.06)
		knock:hit(V3(0, -0.002, -0.010) * M.Slam, deg(-1.6, wob(0.2), 0.4 + wob(0.3)) * M.Slam) -- the slide slams home and drags the muzzle down
		head:hit(-0.30 * M.Head, 0, 0.16 * M.Head)
	elseif name == "Regrip" then
		knock:hit(V3(0.004, 0.003, 0.002), deg(0.3, 0.5, 0.5)) -- left palm closes around the right hand
		head:hit(0.10 * M.Head, 0, 0.06 * M.Head)
	elseif name == "SlideRelease" then
		S.slideLock = false
		S.slideAt = os.clock() - G.SlideTime.Back
	end
end

local DRAW_T, HOLSTER_T, FIST_LEAD = 0.5, 0.24, 0.12
local function drawing()
	return S.holsterAt ~= nil or os.clock() - (S.drawAt or -10) < DRAW_T * 0.8
end
local function holsterDone()
	S.holsterAt = nil
	S.anim = nil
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
	S.vary = V3(wob(1.4), wob(1.6), wob(1.8)) -- nobody holds it the same way twice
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
	local cam = S.aim or camera.CFrame -- where the player looks, without the lean and the shake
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
	-- the tuned strength, in the shape of a real shot: wrists snap up, the arms rise later and hold it for a moment, then all of it sinks back
	local back, rise, twist, roll = K.Back * 28 * KICK_FAR, K.Rise * 28 * KICK_FAR, side * K.Twist * 20 * KICK_FAR, side * K.Roll * 20 * KICK_FAR
	kick:hit(V3(0, 0, back * Q.wrist), deg(rise * Q.wrist, twist, 0), V3(0, Q.lift, back * Q.arms), deg(rise * Q.arms, -twist * 0.3, roll))
	head:shot(Q.shiver.X, 0, side * Q.shiver.Z)
	S.vk.v += Vector3.new(K.Pitch * 12.0, side * K.Yaw * 12.0, 0)
	S.slideAt = os.clock()
	if S.ammo <= 0 then
		S.slideLock = true
	end
end

local function canFire()
	return S.equipped and not drawing() and not S.reloading and not S.anim and os.clock() - S.last >= G.FireGap
end

local function trigger()
	if not canFire() then
		return
	end
	if S.ammo > 0 then
		shoot()
	else
		dryClick()
		knock:hit(V3(0, -0.003, 0.003), deg(-0.5, wob(0.2), 0.5))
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

local function dress()
	setSilencer(false)
	setGold(S.gold)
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
local function restPose() -- everything back in place while nobody can see it
	level()
	S.anim = nil
	gunP.p, gunP.v, gunR.p, gunR.v, pose.p, pose.v = ZERO, ZERO, ZERO, ZERO, 0, 0
	kick:reset()
	knock:reset()
	life:reset()
	handover:reset()
	draw:hide()
	grip:set(0)
end
local function comeUp() -- from below, dressed as the tool that is held now
	restPose()
	S.gripped = false
	dress()
	draw:up(S.drawAt)
	grip:to(1, M.Join, M.JoinWait) -- counts from the moment the gun starts to rise
end
local function equip(on, tool)
	if on == S.equipped then
		return
	end
	S.equipped = on
	S.tool = on and tool or nil
	if on then
		S.sd = false
		S.gold = tool.Name == GOLD_TOOL
	end
	local now = os.clock()
	if on then
		local lead = player:GetAttribute("Holding") and 0 or FIST_LEAD
		player:SetAttribute("Holding", true)
		local down = S.holsterAt and now - S.holsterAt < HOLSTER_T
		if down and tool == S.lastTool and not S.anim then
			-- same gun again while it is still going down: turn around from here
			S.drawAt, S.holsterAt, S.gripped = now, nil, false
			handover:cut()
			draw:up(now)
			grip:to(1, M.Join, M.JoinWait)
		elseif down then
			S.drawAt, S.next = S.holsterAt + HOLSTER_T, true -- the other version of it, or a reload was cut: this one goes down first
		else
			S.drawAt, S.holsterAt = math.max(now + lead, player:GetAttribute("GunHolsterUntil") or 0), nil
			comeUp()
		end
		S.lastTool = tool
		refreshAmmo()
		folder.Parent = camera
	else
		if S.next then
			S.next = nil -- away again before the next one came up: the old one just keeps going down
		else
			S.holsterAt = now
			draw:down(now, HOLSTER_T, S.anim and (S.sd and 1.6 or 1.32) or 1)
			grip:to(0, 0.22)
		end
		player:SetAttribute("GunHolsterUntil", now + HOLSTER_T)
		for i = #S.events, 1, -1 do -- a reload that is cut short keeps its pose while the gun goes down; only a magazine that is already loose still falls out
			if S.events[i][2] ~= "MagDrop" then table.remove(S.events, i) end
		end
		clearAmmo()
	end
	S.reloading = false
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
local HAND_V = HIP * R_HAND -- right hand at the hold (view space): the point the body turns the gun around
local KICK_AT = V3(0, 0, 0.08)
local L_REST = HIP * L_ARM
local L_ELBOW = L_REST * V3(0, -L_HALF * 1.3, 0)
local HOLDS = { -- TEMP hold test: gun, right arm, left arm
	NOW = { HIP, R_ARM, L_ARM },
	A = { CFrame.new(0.4132, -0.4613, -1.3383, 0.9969, 0.0701, 0.0360, -0.0693, 0.9974, -0.0203, -0.0373, 0.0178, 0.9991), CFrame.new(0.3946, -0.6147, 1.0800, 0.9451, 0.3269, 0.0006, 0.1655, -0.4769, -0.8632, -0.2819, 0.8159, -0.5048), CFrame.new(-0.4537, -0.6879, 0.7587, 0.7038, -0.5196, 0.4845, 0.1775, -0.5318, -0.8280, 0.6879, 0.6688, -0.2821) },
	B = { CFrame.new(0.4332, -0.3813, -1.2983, 0.9791, 0.1915, 0.0682, -0.1916, 0.9814, -0.0050, -0.0679, -0.0081, 0.9976), CFrame.new(0.4315, -0.6276, 1.0565, 0.9325, 0.3611, -0.0012, 0.1882, -0.4888, -0.8518, -0.3082, 0.7941, -0.5238), CFrame.new(-0.3900, -0.8004, 0.7051, 0.7237, -0.4605, 0.5140, 0.1348, -0.6361, -0.7597, 0.6768, 0.6191, -0.3983) },
}
local function useHold(name)
	HIP, R_ARM, L_ARM = unpack(HOLDS[name] or HOLDS.NOW)
	R_HAND, L_HAND = R_ARM * V3(0, R_HALF, 0), L_ARM * V3(0, L_HALF, 0)
	HAND_V, L_REST = HIP * R_HAND, HIP * L_ARM
	L_ELBOW = L_REST * V3(0, -L_HALF * 1.3, 0)
end
local VK_HZ, VK_Z = math.sqrt(K.ViewStiff) / (2 * math.pi), K.ViewDamp / (2 * math.sqrt(K.ViewStiff))
local hammer = gun:FindFirstChild("Hammer", true)
local function timeOf(a, name)
	for _, e in ipairs(a.events) do
		if e[2] == name then return e[1] end
	end
	return a.Time
end
local hammerAt = hammer and (rel[hammer] * V3(0, -hammer.Size.Y * 0.4, 0)) or ZERO

RunService:BindToRenderStep("DeagleView", Enum.RenderPriority.Camera.Value + 1, function(dt)
	if _G.HoldPick and _G.HoldPick ~= S.holdName then
		S.holdName = _G.HoldPick
		useHold(S.holdName)
	end
	local real = math.min(dt, 0.5) -- the draw keeps up with the clock, the rest takes long frames in small steps
	dt = math.min(dt, 1 / 20)
	S.heat = math.max(0, S.heat - G.Spread.Recover * dt)
	light.Brightness = math.max(0, light.Brightness - dt * 40)
	Motion.spring(S.vk, ZERO, VK_HZ, VK_Z, dt)
	Motion.spring(S.cam, ZERO, S.holsterAt and 4.5 or 2.4, S.holsterAt and 1 or 0.6, dt)
	local c = player.Character
	local hum = c and c:FindFirstChildOfClass("Humanoid")
	local root = c and c:FindFirstChild("HumanoidRootPart")
	local now = os.clock()
	local gone = (not S.equipped and not S.holsterAt) or not hum or not root or hum.Health <= 0 or (S.holsterAt ~= nil and now - S.holsterAt >= HOLSTER_T)
	if gone or (not S.holsterAt and now < S.drawAt) then
		if folder.Parent then
			level()
			folder.Parent = nil
		end
		if gone and S.holsterAt then
			holsterDone()
			if S.next and S.equipped then
				S.next = nil
				comeUp()
			end
		end
		return
	end
	folder.Parent = camera
	if not TUNE.viewCF then camera.CFrame *= S.shake:Inverse() end
	local kickNow = S.vk.p
	local kickLast = S.vkApplied or ZERO
	S.vkApplied = kickNow
	if not TUNE.viewCF then camera.CFrame *= CFrame.Angles(math.rad(kickNow.X - kickLast.X), math.rad(kickNow.Y - kickLast.Y), 0) end
	local cam = TUNE.viewCF or camera.CFrame

	-- walking: the small up and down the user approved
	local vel = root.AssemblyLinearVelocity
	local planar = V3(vel.X, 0, vel.Z).Magnitude
	local moving = hum.FloorMaterial ~= Enum.Material.Air and planar > 1
	S.bobA += ((moving and bobAmp(planar) or 0) - S.bobA) * (1 - math.exp(-dt * 8))
	S.bob += dt * stepRate(planar)
	S.crouch += ((player:GetAttribute("Crouch") and 1 or 0) - S.crouch) * (1 - math.exp(-dt * 8))
	local bob = V3(math.sin(S.bob) * 0.002 * S.bobA, (math.cos(2 * S.bob) - 1) * 0.5 * 0.01 * S.bobA - 0.05 * S.crouch, 0)

	-- what the hands want at this moment of the reload
	local gp, gr, pw, left, out, off, show, slide, lean = ZERO, ZERO, 0, 0, 0, ZERO, 1, nil, ZERO
	local a, t = S.anim, 0
	if a then
		S.animT += S.holsterAt and dt * math.max(0, 1 - (now - S.holsterAt) / 0.16) or dt
		if TUNE.freeze then S.animT = TUNE.freeze end
		t = S.animT
		TUNE.t = t
		gp, gr, pw = sample(a.gpos, t, ZERO) + sample(M.AddPos, t, ZERO), sample(a.ori, t, ZERO) + sample(M.AddRot, t, ZERO), sample(a.pose, t, 0)
		if S.vary and not TUNE.freeze then gr += S.vary * (Motion.smooth(t / 0.3) * (1 - Motion.smooth((t - 0.85) / 0.2))) end
		left, slide, lean = sample(a.left, t, 0), sample(a.slide, t, 0), sample(a.head, t, ZERO) * M.Head
		out, off, show = sample(a.magOut, t, 0), sample(a.magOff, t, ZERO), t < timeOf(a, "MagDrop") and 1 or t < a.New and 0 or 1
		for i = #S.events, 1, -1 do
			if t >= S.events[i][1] then
				onEvent(S.events[i][2])
				table.remove(S.events, i)
			end
		end
		if t >= a.Time and not S.holsterAt then
			local done = S.animDone
			S.anim = nil
			if done then
				done()
			end
		end
	end
	Motion.spring(gunP, gp, M.GunHz, 0.80, dt)
	Motion.spring(gunR, gr, M.GunHz * 0.92, 0.74, dt)
	Motion.spring(pose, pw, M.GunHz, 0.82, dt)

	-- hold > hands: the gun turns in the right hand, the right arm makes room
	local ra = G.Anims.ReloadTactical
	local w = pose.p
	local hand = CFrame.new(TUNE.hpos) * HIP * rad(TUNE.hrot) * CFrame.new(gunP.p)
	local ref = hand * CFrame.new(R_HAND) * Motion.euler(gunR.p * math.rad(1)) * CFrame.new(-R_HAND)
	ref = (ref + hand:VectorToWorldSpace(ra.GunOnlyPos * w)) * Motion.euler(ra.GunOnlyRot * (w * math.rad(1)))
	TUNE.gunRot = ref.Rotation -- TEMP tuner: lets it edit reload keys in screen axes
	local at = hand * R_HAND
	local spin = hand.Rotation * Motion.euler(ra.RightArmRot * (w * math.rad(1))) * hand.Rotation:Inverse()
	local armRef = CFrame.new(at) * spin * CFrame.new(-at) * (hand * R_ARM) + hand:VectorToWorldSpace(ra.RightArmPos * w)

	-- draw > body > recoil and knocks
	local quiet = TUNE.freeze ~= nil or TUNE.viewCF ~= nil
	local up = grip:step(real)
	local lp, lr = life:step(dt, camera.CFrame, root, hum, (1 - math.clamp(left, 0, 1)) * math.clamp(up, 0, 1), quiet)
	local dp, dr = draw:step(now, real)
	local base = Motion.around(HAND_V, dp, dr) * ref
	local held = ref:Inverse() * (armRef * V3(0, R_HALF, 0)) -- where the right hand sits on the gun right now
	armRef = Motion.around(HAND_V, dp, dr * 0.2) * armRef -- drawing: the wrist bends, the forearm comes up from below
	local kp, kr = kick:step(dt)
	local np, nr = knock:step(dt)
	local gunV = Motion.around(HAND_V, lp + bob, lr) * base * Motion.around(KICK_AT, kp, kr) * Motion.around(R_HAND, np, nr)
	local gunCF = cam * gunV

	-- slide and hammer
	local back = 0
	if slide then
		back = slide
	elseif S.slideLock then
		back = 1
	else
		local e = now - S.slideAt
		local sb, sf = G.SlideTime.Back, G.SlideTime.Forward
		if e < sb then
			local u = 1 - e / sb
			back = 1 - u * u
		elseif e < sb + sf then
			local u = (e - sb) / sf
			back = 1 - u * u
		end
	end
	local slideCF = CFrame.new(0, 0, V.SlideTravel * SC * back)
	local magCF = CFrame.new(V.MagAxis * (out * SC) + off * SC)
	local inWell = 1 - math.clamp((out - 0.3) / 0.12, 0, 1) -- in the grip it rides with the gun, out of it with the hand
	local magV = base:Lerp(gunV, a and inWell or 1) * magCF

	table.clear(moveParts)
	table.clear(moveCFs)
	for _, p in ipairs(parts) do
		local g = group[p]
		local cf = gunCF * rel[p]
		if g == "slide" then
			cf = gunCF * slideCF * rel[p]
		elseif g == "mag" then
			cf = cam * magV * rel[p]
			p.LocalTransparencyModifier = show < 0.5 and 1 or 0
		elseif g == "hammer" and back > 0.02 then -- the slide pushes the hammer down on its way back
			cf = gunCF * CFrame.new(hammerAt) * CFrame.Angles(math.rad(-38 * math.min(1, back * 1.6)), 0, 0) * CFrame.new(-hammerAt) * rel[p]
		end
		table.insert(moveParts, p)
		table.insert(moveCFs, cf)
	end
	workspace:BulkMoveTo(moveParts, moveCFs, Enum.BulkMoveMode.FireCFrameChanged)
	muzzlePart.CFrame = gunCF * CFrame.new(V.Muzzle * SC)
	if silencer and silencer.Transparency < 1 then
		silencer.CFrame = muzzlePart.CFrame * CFrame.new(0, 0, -(silencer.Size.Z / 2 - SIL_INSET))
	end
	if S.dropMag then
		S.dropMag = nil
		dropMag(cam * magV * rel[magPart], (cam * magV):VectorToWorldSpace(V.MagAxis))
	end

	-- right arm: the hand stays on the grip, the elbow stays with the body, so the forearm gives a little with every kick
	armR.CFrame = cam * Motion.arm(armRef, R_HALF, armRef * V3(0, -R_HALF * 1.5, 0), lp * 0.35, gunV * held)

	-- left arm: gun > pouch > new magazine > gun
	local l = math.clamp(left, 0, 1)
	local handL = gunV * L_HAND
	if l > 0 then
		local tm = math.max(t, ra.New)
		local carry = t >= ra.New and magV or base * CFrame.new(V.MagAxis * (sample(ra.magOut, tm, 0) * SC) + sample(ra.magOff, tm, ZERO) * SC)
		handL = handL:Lerp(carry * (V.MagGrip * SC), left) + (t < 0.6 and V.LeftAway * 0.3 or V3(-0.05, -0.05, 0.06)) * math.sin(math.pi * l)
	end
	if up < 1 then
		handL = L_LOW:Lerp(handL, up) + V3(-0.08, 0.02, 0) * math.sin(math.pi * math.clamp(up, 0, 1))
	elseif not S.gripped and not S.holsterAt then
		S.gripped = true
		onEvent("Regrip")
	end
	handL = handover:step(CFrame.new(handL), dt).Position
	local elbow = (V.LeftReloadShoulder - L_ELBOW) * Motion.smooth(l) + lp * 0.35
	armL.CFrame = cam * Motion.arm(L_REST, L_HALF * (1 - (V.LeftInset / HALF) * Motion.smooth(l)), L_ELBOW, elbow, handL)

	local shake = S.cam.p + head:step(lean, dt, S.holsterAt)
	S.shake = CFrame.Angles(shake.X, shake.Y, 0) -- taken off again next frame; the roll goes away by itself (the camera script rebuilds it level)
	if not TUNE.viewCF then
		S.aim = camera.CFrame
		camera.CFrame *= S.shake * CFrame.Angles(0, 0, shake.Z)
	end
end)
