
local RS = game:GetService("ReplicatedStorage")
local SS = game:GetService("ServerStorage")
local kit = workspace:FindFirstChild("THE COMPREHENSIVE GUNK KIT, BIG UPDATE 1") or SS:FindFirstChild("THE COMPREHENSIVE GUNK KIT, BIG UPDATE 1")
kit.Parent = SS
local t = workspace:FindFirstChild("AKM_Test") if t then t:Destroy() end
local src = kit:FindFirstChild("AKM", true)
local bcf = src:GetBoundingBox()
local function byMesh(id)
	for _, p in ipairs(src:GetDescendants()) do
		if p:IsA("MeshPart") and tostring(p.MeshId):find(id) then return p end
		local sm = p:IsA("BasePart") and p:FindFirstChildOfClass("SpecialMesh")
		if sm and tostring(sm.MeshId):find(id) then return p end
	end
end
local pMag, pGrip, pButt, pMuz, pBarrel = byMesh("3953873741"), byMesh("3953256225"), byMesh("3953262154"), byMesh("3953267125"), byMesh("3953446063")
local FWD = (pMuz.Position - pButt.Position).Unit
local upRaw = pBarrel.Position - pMag.Position
local UP = (upRaw - FWD * upRaw:Dot(FWD)).Unit
local RIGHT = FWD:Cross(UP)
local SIDE = -RIGHT
local function ext(p, axis)
	local cf, s = p.CFrame, p.Size / 2
	return cf.Position:Dot(axis), math.abs(cf.RightVector:Dot(axis)) * s.X + math.abs(cf.UpVector:Dot(axis)) * s.Y + math.abs(cf.LookVector:Dot(axis)) * s.Z
end
local model = Instance.new("Model")
model.Name = "AKM"
local gun = src:Clone()
local top, front = -math.huge, -math.huge
for _, p in ipairs(gun:GetDescendants()) do
	if p:IsA("BasePart") then
		local rz = bcf:PointToObjectSpace(p.Position).Z
		if rz > -0.9 and rz < 0.3 then local c, r = ext(p, UP) top = math.max(top, c + r) end
		local c2, r2 = ext(p, FWD) front = math.max(front, c2 + r2)
	end
end
for _, c in ipairs(gun:GetChildren()) do c.Parent = model end
for _, p in ipairs(model:GetDescendants()) do
	local sm = p:IsA("BasePart") and p:FindFirstChildOfClass("SpecialMesh")
	if sm and tostring(sm.MeshId):find("3953873741") then p.Name = "Mag" end
end
local magPos = pMag.Position
local gripPos = pGrip.Position
local handle = Instance.new("Part")
handle.Name = "Handle"
handle.Size = Vector3.new(0.2, 0.2, 0.2)
handle.Transparency = 1
handle.CFrame = CFrame.lookAt(gripPos, gripPos + FWD, UP)
handle.Parent = model
model.PrimaryPart = handle
local function att(name, worldPos)
	local a = Instance.new("Attachment")
	a.Name = name
	a.Parent = handle
	a.WorldCFrame = CFrame.lookAt(worldPos, worldPos + FWD, UP)
	return a
end
local boreBase = pMuz.Position
local muz = att("Muzzle", boreBase + FWD * (front - boreBase:Dot(FWD)))
local tip = Instance.new("Attachment")
tip.Name = "MuzzleTip"
tip.Parent = handle
tip.WorldCFrame = muz.WorldCFrame * CFrame.new(0, 0, -1)
att("Anchor", magPos)
att("LeftGrip", magPos + FWD * 1.15 + UP * 0.36)
att("Bolt", magPos + UP * 0.42 + FWD * 0.2 - SIDE * 0.14)
for _, p in ipairs(model:GetDescendants()) do
	if p:IsA("BasePart") then
		p.Anchored = false
		p.CanCollide = false
		p.Massless = true
		p.CastShadow = false
		if p ~= handle then
			local w = Instance.new("WeldConstraint")
			w.Part0 = handle
			w.Part1 = p
			w.Parent = p
		end
	end
end
local guns = RS:FindFirstChild("Guns") or Instance.new("Folder")
guns.Name = "Guns"
guns.Parent = RS
local og = guns:FindFirstChild("AKM") if og then og:Destroy() end
model.Parent = guns
model:ScaleTo(0.55)
local r = RS:FindFirstChild("GunRemote") or Instance.new("RemoteEvent")
r.Name = "GunRemote"
r.Parent = RS
local tool = game.StarterPack:FindFirstChild("AKM") or Instance.new("Tool")
tool.Name = "AKM"
tool.RequiresHandle = false
tool.CanBeDropped = false
tool.Parent = game.StarterPack
local sps = game.StarterPlayer:FindFirstChildOfClass("StarterPlayerScripts")
local oc = sps:FindFirstChild("GunClient") if oc then oc:Destroy() end
local ls = Instance.new("LocalScript")
ls.Name = "GunClient"
ls.Source = [==[local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local Debris = game:GetService("Debris")
local SoundService = game:GetService("SoundService")

local player = Players.LocalPlayer
local camera = workspace.CurrentCamera
local remote = ReplicatedStorage:WaitForChild("GunRemote")
local gunTemplate = ReplicatedStorage:WaitForChild("Guns"):WaitForChild("AKM")

local CFG = {
	RPM = 600,
	Mag = 30,
	Reserve = 90,
	Spread = 1.4,
	Range = 1000,
	Fov = 80,
	Hip = CFrame.new(0.22, -0.48, -1.0) * CFrame.Angles(math.rad(16), math.rad(36), math.rad(14)),
	Skin = Color3.fromRGB(234, 184, 146),
	TracerSpeed = 750,
	Flash = { "rbxassetid://129601674159879", "rbxassetid://100601335369827", "rbxassetid://78303964923788", "rbxassetid://106897958959119", "rbxassetid://121086473214481" },
	FlashSide = { "rbxassetid://105351628561684", "rbxassetid://73008001060642", "rbxassetid://71064639702569", "rbxassetid://131209131786921" },
	Glow = "rbxassetid://78615440676567",
	Spark = "rbxassetid://115254309039535",
	Smoke = "rbxassetid://115713613702198",
	Sounds = {
		Shot = { "rbxassetid://78205653233197", 0.9 },
		Tail = { "rbxassetid://110573526454858", 0.7 },
		MagOut = { "rbxassetid://81202960080731", 0.9 },
		MagIn = { "rbxassetid://98456286065257", 0.95 },
		Slap = { "rbxassetid://86022032139832", 0.85 },
		BoltPull = { "rbxassetid://90056263674789", 0.9 },
		BoltRelease = { "rbxassetid://98675146601064", 0.95 },
	},
}

local S = { equipped = false, firing = false, reloading = false, ammo = CFG.Mag, reserve = CFG.Reserve, lastShot = 0, shotsInBurst = 0, reloadStart = 0, kickPos = 0, kickVel = 0, kickRot = Vector3.zero, kickRotVel = Vector3.zero, swayX = 0, swayY = 0, bob = 0, idle = 0, lastLook = nil, shake = CFrame.new(), shakeAmt = 0, tailToken = 0, played = {} }

local vm = Instance.new("Model")
vm.Name = "ViewModel"
local gun = gunTemplate:Clone()
gun.Parent = vm
for _, p in ipairs(gun:GetDescendants()) do
	if p:IsA("BasePart") then
		p.Anchored = true
		p.CanCollide = false
		p.CanQuery = false
		p.CastShadow = false
	elseif p:IsA("WeldConstraint") then
		p:Destroy()
	end
end
local handle = gun.PrimaryPart
local mag = gun:FindFirstChild("Mag", true)
local muzzle = handle:WaitForChild("Muzzle")
local muzzleTip = handle:WaitForChild("MuzzleTip")
local A = {
	anchor = handle:WaitForChild("Anchor").CFrame,
	left = CFrame.new(0, -0.18, 0.08) * handle:WaitForChild("LeftGrip").CFrame,
	bolt = handle:WaitForChild("Bolt").CFrame,
	magRest = handle.CFrame:ToObjectSpace(mag.CFrame),
}

local ARM_W, ARM_R = 0.42, 0.1
local function newArm(name)
	local parts = {}
	local function p(shape)
		local x = Instance.new("Part")
		x.Name = name
		x.Shape = shape
		x.Color = CFG.Skin
		x.Material = Enum.Material.SmoothPlastic
		x.TopSurface = Enum.SurfaceType.Smooth
		x.BottomSurface = Enum.SurfaceType.Smooth
		x.Anchored = true
		x.CanCollide = false
		x.CanQuery = false
		x.CastShadow = false
		x.Size = Vector3.new(0.2, 0.2, 0.2)
		x.Parent = vm
		parts[#parts + 1] = x
		return x
	end
	return { a = p(Enum.PartType.Block), b = p(Enum.PartType.Block), c = { p(Enum.PartType.Cylinder), p(Enum.PartType.Cylinder), p(Enum.PartType.Cylinder), p(Enum.PartType.Cylinder) } }
end
local rArm = newArm("RightArm")
local lArm = newArm("LeftArm")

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
local smoke = Instance.new("ParticleEmitter")
smoke.Texture = CFG.Smoke
smoke.Color = ColorSequence.new(Color3.fromRGB(170, 170, 170))
smoke.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.75), NumberSequenceKeypoint.new(1, 1) })
smoke.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.12), NumberSequenceKeypoint.new(1, 0.6) })
smoke.Lifetime = NumberRange.new(0.35, 0.6)
smoke.Speed = NumberRange.new(0.6, 1.4)
smoke.SpreadAngle = Vector2.new(18, 18)
smoke.Acceleration = Vector3.new(0, 1.5, 0)
smoke.Rotation = NumberRange.new(0, 360)
smoke.RotSpeed = NumberRange.new(-40, 40)
smoke.LightInfluence = 0.4
smoke.Rate = 0
smoke.EmissionDirection = Enum.NormalId.Front
smoke.Parent = muzzle

local sounds = {}
for name, d in pairs(CFG.Sounds) do
	local s = Instance.new("Sound")
	s.Name = "AK_" .. name
	s.SoundId = d[1]
	s.Volume = d[2]
	s.Parent = SoundService
	sounds[name] = s
end
local function play(name, pitch)
	local s = sounds[name]
	if not s then return end
	if name == "Shot" then
		local c = s:Clone()
		c.PlaybackSpeed = pitch or 1
		c.Parent = SoundService
		c:Play()
		Debris:AddItem(c, 1.5)
	else
		s.PlaybackSpeed = pitch or 1
		s.TimePosition = 0
		s:Play()
	end
end

local gui = Instance.new("ScreenGui")
gui.Name = "GunHUD"
gui.ResetOnSpawn = false
gui.IgnoreGuiInset = true
gui.Enabled = false
gui.Parent = player:WaitForChild("PlayerGui")
local ammoLabel = Instance.new("TextLabel")
ammoLabel.AnchorPoint = Vector2.new(1, 1)
ammoLabel.Position = UDim2.new(1, -24, 1, -18)
ammoLabel.Size = UDim2.fromOffset(200, 40)
ammoLabel.BackgroundTransparency = 1
ammoLabel.Font = Enum.Font.GothamBold
ammoLabel.TextSize = 30
ammoLabel.TextColor3 = Color3.new(1, 1, 1)
ammoLabel.TextXAlignment = Enum.TextXAlignment.Right
ammoLabel.Parent = gui
local dot = Instance.new("Frame")
dot.AnchorPoint = Vector2.new(0.5, 0.5)
dot.Position = UDim2.fromScale(0.5, 0.5)
dot.Size = UDim2.fromOffset(4, 4)
dot.BackgroundColor3 = Color3.new(1, 1, 1)
dot.BorderSizePixel = 0
dot.Parent = gui
local dc = Instance.new("UICorner")
dc.CornerRadius = UDim.new(1, 0)
dc.Parent = dot

local function refreshAmmo()
	ammoLabel.Text = (S.reloading and "RELOADING" or tostring(S.ammo)) .. "  /  " .. S.reserve
end

local function K(x, y, z, rx, ry, rz)
	return CFrame.new(x, y, z) * CFrame.Angles(math.rad(rx), math.rad(ry), math.rad(rz))
end
local REST = CFrame.new()
local HIP_INV = CFG.Hip:Inverse()
local function P(x, y, z, rx, ry, rz)
	return HIP_INV * CFrame.new(x, y, z) * CFrame.fromEulerAnglesYXZ(math.rad(rx), math.rad(ry), math.rad(rz))
end
local T_UP = P(0.1, -0.7, -1.6, 45, 70, 0)
local T_ROCK = P(0.1, -0.68, -1.6, 47, 70, -3)
local T_PULL = P(0.12, -0.66, -1.58, 48, 69, -1)
local T_WAIT = P(0.08, -0.72, -1.62, 44, 71, 1)
local T_HOOK = P(0.1, -0.73, -1.6, 43, 70, 0)
local T_SEAT = P(0.1, -0.65, -1.57, 49, 70, -3)
local B_RACK = P(0, -0.8, -1.15, 25, 5, 70)
local B_BACK = P(0.01, -0.78, -1.09, 22, 5, 73)
local B_REL = P(-0.01, -0.82, -1.21, 29, 5, 67)
local SWING = P(0.05, -0.62, -1.4, 55, 20, 20)
local MAG_ROCK = K(0, -0.04, -0.03, -14, 0, 0)
local MAG_OUT = K(-0.05, -0.42, 0.04, -20, 0, 10)
local MAG_AWAY = K(-0.4, -1.8, 0.45, -45, 0, 30)
local MAG_LOW = K(-0.25, -1.0, 0.25, -32, 0, 18)
local MAG_HOOK = K(0, -0.18, -0.07, -26, 0, 0)
local INSERT = {
	{ t = 0, gun = REST, mag = REST, hand = "grip" },
	{ t = 0.18, gun = T_UP, mag = REST, hand = "grip", e = "o" },
	{ t = 0.3, gun = T_UP, mag = REST, hand = "mag", e = "o" },
	{ t = 0.36, gun = T_ROCK, mag = MAG_ROCK, hand = "mag", e = "o" },
	{ t = 0.5, gun = T_PULL, mag = MAG_OUT, hand = "mag", e = "o" },
	{ t = 0.66, gun = T_WAIT, mag = MAG_AWAY, hand = "mag", e = "i" },
	{ t = 1.0, gun = T_UP, mag = MAG_AWAY, hand = "mag", e = "io" },
	{ t = 1.16, gun = T_UP, mag = MAG_LOW, hand = "mag", e = "o" },
	{ t = 1.3, gun = T_HOOK, mag = MAG_HOOK, hand = "mag", e = "o" },
	{ t = 1.4, gun = T_SEAT, mag = REST, hand = "mag", e = "b" },
	{ t = 1.55, gun = T_UP, mag = REST, hand = "mag", e = "o" },
}
local function keys(extra)
	local out = {}
	for _, k in ipairs(INSERT) do out[#out + 1] = k end
	for _, k in ipairs(extra) do out[#out + 1] = k end
	return out
end
local RELOADS = {
	tactical = {
		length = 1.95,
		refillAt = 1.4,
		events = { { 0.33, "MagOut", 0.35 }, { 1.38, "MagIn", 0.8 } },
		keys = keys({
			{ t = 1.95, gun = REST, mag = REST, hand = "grip", e = "o" },
		}),
	},
	empty = {
		length = 2.6,
		refillAt = 1.4,
		events = { { 0.33, "MagOut", 0.35 }, { 1.38, "MagIn", 0.8 }, { 1.78, "BoltPull", 0.3 }, { 1.95, "BoltRelease", 1.0 } },
		keys = keys({
			{ t = 1.74, gun = B_RACK, mag = REST, hand = "bolt", e = "io" },
			{ t = 1.86, gun = B_BACK, mag = REST, hand = "boltBack", e = "i" },
			{ t = 1.96, gun = B_REL, mag = REST, hand = "bolt", e = "o" },
			{ t = 2.2, gun = SWING, mag = REST, hand = "grip", e = "io" },
			{ t = 2.6, gun = REST, mag = REST, hand = "grip", e = "o" },
		}),
	},
}
local RELOAD = RELOADS.tactical

local EASE = {
	io = function(a) return a * a * (3 - 2 * a) end,
	o = function(a) return 1 - (1 - a) ^ 3 end,
	i = function(a) return a ^ 3 end,
	b = function(a) local c1 = 1.2 return 1 + (c1 + 1) * (a - 1) ^ 3 + c1 * (a - 1) ^ 2 end,
}

local function handTarget(mode, magCF)
	if mode == "grip" then
		return A.left
	elseif mode == "mag" then
		return CFrame.new(magCF.Position + Vector3.new(0, -0.2, 0.02)) * (A.left - A.left.Position)
	elseif mode == "bolt" then
		return A.bolt * CFrame.Angles(0, math.rad(-90), 0)
	elseif mode == "slap" then
		return CFrame.new(magCF.Position + Vector3.new(0, -0.34, 0.02)) * (A.left - A.left.Position)
	elseif mode == "down" then
		return A.left * CFrame.new(-0.25, -1.4, 0.4)
	elseif mode == "boltBack" then
		return A.bolt * CFrame.new(0, 0, 0.16) * CFrame.Angles(0, math.rad(-90), 0)
	end
	return A.left
end

local SHOULDER = { bolt = Vector3.new(0.3, 0.4, 0), boltBack = Vector3.new(0.3, 0.4, 0.1) }
local function sampleReload(t)
	local keys = RELOAD.keys
	local a, b = keys[1], keys[#keys]
	for i = 1, #keys - 1 do
		if t >= keys[i].t and t <= keys[i + 1].t then
			a, b = keys[i], keys[i + 1]
			break
		end
	end
	local f = b.t > a.t and EASE[b.e or "io"](math.clamp((t - a.t) / (b.t - a.t), 0, 1)) or 1
	local magA = CFrame.new(A.magRest.Position) * a.mag * (A.magRest - A.magRest.Position)
	local magB = CFrame.new(A.magRest.Position) * b.mag * (A.magRest - A.magRest.Position)
	local magCF = magA:Lerp(magB, f)
	local hA = handTarget(a.hand, magA)
	local hB = handTarget(b.hand, magB)
	return a.gun:Lerp(b.gun, f), magCF, hA:Lerp(hB, f), (SHOULDER[a.hand] or Vector3.zero):Lerp(SHOULDER[b.hand] or Vector3.zero, f)
end

local function reload()
	if S.reloading or S.ammo >= CFG.Mag or S.reserve <= 0 or not S.equipped then return end
	S.reloading = true
	RELOAD = S.ammo <= 0 and RELOADS.empty or RELOADS.tactical
	S.firing = false
	S.reloadStart = os.clock()
	S.played = {}
	S.refilled = false
	S.dropped = false
	refreshAmmo()
end

local touch = UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled
if touch then
	local function btn(name, text, pos, size)
		local b = Instance.new("TextButton")
		b.Name = name
		b.AnchorPoint = Vector2.new(0.5, 0.5)
		b.Position = pos
		b.Size = UDim2.fromOffset(size, size)
		b.BackgroundColor3 = Color3.fromRGB(16, 21, 19)
		b.BackgroundTransparency = 0.45
		b.Text = text
		b.Font = Enum.Font.GothamBold
		b.TextSize = 16
		b.TextColor3 = Color3.fromRGB(237, 232, 220)
		b.AutoButtonColor = false
		b.Parent = gui
		local c = Instance.new("UICorner")
		c.CornerRadius = UDim.new(1, 0)
		c.Parent = b
		local s = Instance.new("UIStroke")
		s.Color = Color3.fromRGB(237, 232, 220)
		s.Transparency = 0.7
		s.Thickness = 1.5
		s.Parent = b
		return b
	end
	for _, b in ipairs({ btn("Fire", "FIRE", UDim2.new(1, -110, 1, -150), 84), btn("Fire2", "FIRE", UDim2.new(0, 110, 0.5, -10), 70) }) do
		b.InputBegan:Connect(function(i)
			if i.UserInputType == Enum.UserInputType.Touch then S.firing = true end
		end)
		b.InputEnded:Connect(function(i)
			if i.UserInputType == Enum.UserInputType.Touch then S.firing = false end
		end)
	end
	btn("Reload", "R", UDim2.new(1, -60, 1, -250), 52).Activated:Connect(reload)
end

local params = RaycastParams.new()
params.FilterType = Enum.RaycastFilterType.Exclude

local function tracer(from, to)
	local dist = (to - from).Magnitude
	if dist < 3 then return end
	local len = math.min(3, dist * 0.4)
	local t = Instance.new("Part")
	t.Anchored = true
	t.CanCollide = false
	t.CanQuery = false
	t.CanTouch = false
	t.CastShadow = false
	t.Material = Enum.Material.Neon
	t.Color = Color3.fromRGB(255, 205, 140)
	t.Size = Vector3.new(0.035, 0.035, len)
	t.Transparency = 0.05
	local dir = (to - from).Unit
	t.CFrame = CFrame.lookAt(from + dir * len / 2, to)
	t.Parent = workspace
	local time = dist / CFG.TracerSpeed
	TweenService:Create(t, TweenInfo.new(time, Enum.EasingStyle.Linear), { CFrame = CFrame.lookAt(to - dir * len / 2, to + dir) }):Play()
	task.delay(time, function()
		TweenService:Create(t, TweenInfo.new(0.05), { Transparency = 1 }):Play()
	end)
	Debris:AddItem(t, time + 0.1)
end

local function impact(pos, normal)
	local p = Instance.new("Part")
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.Size = Vector3.new(0.15, 0.15, 0.02)
	p.Color = Color3.fromRGB(30, 28, 26)
	p.Material = Enum.Material.SmoothPlastic
	p.CFrame = CFrame.lookAt(pos + normal * 0.01, pos + normal)
	p.Parent = workspace
	Debris:AddItem(p, 6)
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
	muzzleTip.Position = Vector3.new(0, 0, -(0.3 + math.random() * 0.25))
	side.Enabled = math.random() > 0.15
	light.Brightness = 2 + math.random() * 1.5
	smoke:Emit(math.random(1, 2))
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
	local char = player.Character
	params.FilterDescendantsInstances = { char, vm }
	local spread = math.rad(CFG.Spread)
	local cf = camera.CFrame * CFrame.Angles((math.random() - 0.5) * spread, (math.random() - 0.5) * spread, 0)
	local dir = cf.LookVector * CFG.Range
	local hit = workspace:Raycast(cf.Position, dir, params)
	local endPos = hit and hit.Position or (cf.Position + dir)
	tracer(muzzle.WorldPosition, endPos)
	if hit then
		local model = hit.Instance:FindFirstAncestorOfClass("Model")
		local hum = model and model:FindFirstChildOfClass("Humanoid")
		if hum then
			remote:FireServer("hit", model, hit.Instance.Name == "Head", cf.Position, endPos)
		else
			impact(hit.Position, hit.Normal)
		end
	end
	play("Shot", 0.96 + math.random() * 0.08)
	muzzleFlash()
	S.kickVel += 0.9
	S.kickRotVel += Vector3.new(math.rad(3.2), math.rad((math.random() - 0.5) * 2.2), math.rad((math.random() - 0.5) * 3))
	camera.CFrame *= CFrame.Angles(math.rad(0.42), math.rad((math.random() - 0.5) * 0.3), 0)
	S.shakeAmt = math.min(S.shakeAmt + 0.55, 1)
	scheduleTail()
end

UserInputService.InputBegan:Connect(function(i, gp)
	if not S.equipped then return end
	if i.UserInputType == Enum.UserInputType.MouseButton1 and not gp then S.firing = true end
	if i.KeyCode == Enum.KeyCode.R and not gp then reload() end
end)
UserInputService.InputEnded:Connect(function(i)
	if i.UserInputType == Enum.UserInputType.MouseButton1 then S.firing = false end
end)

local CORNERS = { Vector2.new(1, 1), Vector2.new(-1, 1), Vector2.new(1, -1), Vector2.new(-1, -1) }
local function placeArm(arm, handCF, shoulder)
	local to = (handCF * CFrame.new(0, 0, -0.08)).Position
	local len = (to - shoulder).Magnitude
	local cf = CFrame.lookAt(shoulder, to) * CFrame.new(0, 0, -len / 2)
	local w, r = ARM_W, ARM_R
	arm.a.Size = Vector3.new(w, w - 2 * r, len)
	arm.a.CFrame = cf
	arm.b.Size = Vector3.new(w - 2 * r, w, len)
	arm.b.CFrame = cf
	for i, k in ipairs(CORNERS) do
		local cyl = arm.c[i]
		cyl.Size = Vector3.new(len, 2 * r, 2 * r)
		cyl.CFrame = cf * CFrame.new(k.X * (w / 2 - r), k.Y * (w / 2 - r), 0) * CFrame.Angles(0, math.rad(90), 0)
	end
end

RunService:BindToRenderStep("GunViewModel", Enum.RenderPriority.Camera.Value + 1, function(dt)
	if not S.equipped then return end
	camera.CFrame = camera.CFrame * S.shake:Inverse()
	local char = player.Character
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	local now = os.clock()
	if S.firing and not S.reloading and S.ammo > 0 and now - S.lastShot >= 60 / CFG.RPM then
		shoot()
	elseif S.firing and S.ammo <= 0 and not S.reloading and now - S.lastShot > 0.2 then
		reload()
	end
	local kspring = 1 - math.exp(-dt * 26)
	S.kickPos += S.kickVel * kspring * 0.12
	S.kickVel *= (1 - kspring)
	S.kickPos *= math.exp(-dt * 14)
	S.kickRot += S.kickRotVel * kspring
	S.kickRotVel *= (1 - kspring)
	S.kickRot *= math.exp(-dt * 12)
	local look = camera.CFrame.LookVector
	if S.lastLook then
		local d = camera.CFrame:VectorToObjectSpace(S.lastLook)
		S.swayX += (math.clamp(d.X * 5, -0.09, 0.09) - S.swayX) * math.min(1, dt * 8)
		S.swayY += (math.clamp(d.Y * 5, -0.09, 0.09) - S.swayY) * math.min(1, dt * 8)
	end
	S.lastLook = look
	local speed = hum and hum.MoveDirection.Magnitude * hum.WalkSpeed or 0
	S.bob += dt * speed * 0.6
	S.idle += dt
	local move = math.clamp(speed / 16, 0, 1.6)
	local bobCF = CFrame.new(math.sin(S.bob) * 0.035 * move, -math.abs(math.cos(S.bob)) * 0.03 * move, 0) * CFrame.Angles(0, 0, math.sin(S.bob) * math.rad(1.6) * move)
	local idleCF = CFrame.new(math.sin(S.idle * 0.9) * 0.006, math.sin(S.idle * 1.3) * 0.008, 0) * CFrame.Angles(math.sin(S.idle * 1.1) * math.rad(0.5), math.sin(S.idle * 0.7) * math.rad(0.5), 0)
	local swayCF = CFrame.Angles(S.swayY, S.swayX, S.swayX * 0.7)
	local kickCF = CFrame.new(0, 0, S.kickPos) * CFrame.Angles(S.kickRot.X, S.kickRot.Y, S.kickRot.Z)
	local reloadCF, magCF, leftCF, shoulderOff = REST, A.magRest, A.left, Vector3.zero
	if S.reloading then
		local t = now - S.reloadStart
		for i, e in ipairs(RELOAD.events) do
			if t >= e[1] and not S.played[i] then
				S.played[i] = true
				play(e[2], 0.97 + math.random() * 0.06)
				if e[3] > 0 then
					S.kickVel += 0.35 * e[3]
					S.kickRotVel += Vector3.new(math.rad(1.6 * e[3]), math.rad((math.random() - 0.5) * 1.2 * e[3]), math.rad((math.random() - 0.5) * 2.4 * e[3]))
					S.shakeAmt = math.min(S.shakeAmt + 0.3 * e[3], 1)
				end
			end
		end
		if RELOAD.drop and t >= RELOAD.drop and not S.dropped then
			S.dropped = true
			local d = mag:Clone()
			d.Parent = workspace
			local vel = camera.CFrame:VectorToWorldSpace(Vector3.new(-1.5, -2, 0.5))
			local spin = Vector3.new(math.random() * 6 - 3, math.random() * 4 - 2, math.random() * 6 - 3)
			local born = os.clock()
			local conn
			conn = RunService.RenderStepped:Connect(function(step)
				local age = os.clock() - born
				if age > 0.7 or not d.Parent then
					conn:Disconnect()
					d:Destroy()
					return
				end
				vel += Vector3.new(0, -40, 0) * step
				d.CFrame = (d.CFrame + vel * step) * CFrame.Angles(spin.X * step, spin.Y * step, spin.Z * step)
			end)
		end
		mag.LocalTransparencyModifier = (RELOAD.hide and t >= RELOAD.hide[1] and t < RELOAD.hide[2]) and 1 or 0
		if t >= RELOAD.refillAt and not S.refilled then
			S.refilled = true
			local take = math.min(CFG.Mag - S.ammo, S.reserve)
			S.ammo += take
			S.reserve -= take
		end
		if t >= RELOAD.length then
			S.reloading = false
			mag.LocalTransparencyModifier = 0
			refreshAmmo()
		else
			reloadCF, magCF, leftCF, shoulderOff = sampleReload(t)
		end
	end
	S.rcf = (S.rcf or REST):Lerp(reloadCF, 1 - math.exp(-dt * 22))
	local gunCF = camera.CFrame * swayCF * CFG.Hip * bobCF * idleCF * kickCF * S.rcf * A.anchor:Inverse()
	gun:PivotTo(gunCF)
	mag.CFrame = handle.CFrame * magCF
	S.shakeAmt *= math.exp(-dt * 16)
	local a = S.shakeAmt
	S.shake = CFrame.Angles(math.rad((math.random() - 0.5) * 0.9 * a), math.rad((math.random() - 0.5) * 0.9 * a), math.rad((math.random() - 0.5) * 1.2 * a))
	camera.CFrame = camera.CFrame * S.shake
	camera.FieldOfView = CFG.Fov
	local camCF = camera.CFrame
	placeArm(rArm, handle.CFrame * CFrame.Angles(math.rad(-15), 0, 0), camCF:PointToWorldSpace(Vector3.new(1.3, -2.0, 0.3)))
	placeArm(lArm, handle.CFrame * leftCF, camCF:PointToWorldSpace(Vector3.new(-2.0, -1.6, 0.1) + shoulderOff))
end)

local function equip(on)
	S.equipped = on
	gui.Enabled = on
	vm.Parent = on and camera or nil
	if not on then
		S.firing = false
		S.reloading = false
		camera.CFrame = camera.CFrame * S.shake:Inverse()
		S.shake = CFrame.new()
		S.shakeAmt = 0
	end
	refreshAmmo()
end

local function hookTool(tool)
	if tool:IsA("Tool") and tool.Name == "AKM" then
		tool.Equipped:Connect(function() equip(true) end)
		tool.Unequipped:Connect(function() equip(false) end)
	end
end
local function hookChar(char)
	S.ammo, S.reserve, S.reloading = CFG.Mag, CFG.Reserve, false
	char.ChildAdded:Connect(hookTool)
	for _, c in ipairs(char:GetChildren()) do hookTool(c) end
	if char:FindFirstChild("AKM") then equip(true) end
end
player.CharacterAdded:Connect(hookChar)
if player.Character then hookChar(player.Character) end
player.CameraMode = Enum.CameraMode.LockFirstPerson

]==]
ls.Parent = sps
local os_ = game.ServerScriptService:FindFirstChild("GunServer") if os_ then os_:Destroy() end
local ss = Instance.new("Script")
ss.Name = "GunServer"
ss.Source = [==[local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local remote = ReplicatedStorage:WaitForChild("GunRemote")
local DAMAGE, HEAD = 30, 90
local last = {}
remote.OnServerEvent:Connect(function(player, kind, model, head, from, to)
	if kind ~= "hit" or typeof(model) ~= "Instance" or not model:IsA("Model") then return end
	local now = os.clock()
	if last[player] and now - last[player] < 0.085 then return end
	last[player] = now
	local char = player.Character
	local root = char and char:FindFirstChild("HumanoidRootPart")
	local hum = model:FindFirstChildOfClass("Humanoid")
	if not root or not hum or hum.Health <= 0 or model == char then return end
	if typeof(from) ~= "Vector3" or (from - root.Position).Magnitude > 8 then return end
	local tr = model:FindFirstChild("HumanoidRootPart") or model:FindFirstChild("Torso")
	if not tr or (tr.Position - root.Position).Magnitude > 1000 then return end
	hum:TakeDamage(head == true and HEAD or DAMAGE)
end)
Players.PlayerRemoving:Connect(function(p) last[p] = nil end)
]==]
ss.Parent = game.ServerScriptService
game.StarterPlayer.CameraMode = Enum.CameraMode.LockFirstPerson
local od = workspace:FindFirstChild("Dummy") if od then od:Destroy() end
local d = Instance.new("Model")
d.Name = "Dummy"
local function bp(n, s, cf, c)
	local p = Instance.new("Part") p.Name = n p.Size = s p.CFrame = cf p.Color = c p.Parent = d return p
end
local base = CFrame.new(0, 3, -40)
local hrp = bp("HumanoidRootPart", Vector3.new(2, 2, 1), base, Color3.new(1, 1, 1)) hrp.Transparency = 1 hrp.Anchored = true
local torso = bp("Torso", Vector3.new(2, 2, 1), base, Color3.fromRGB(70, 110, 170))
local head = bp("Head", Vector3.new(2, 1, 1), base * CFrame.new(0, 1.5, 0), Color3.fromRGB(234, 184, 146))
local m = Instance.new("SpecialMesh") m.MeshType = Enum.MeshType.Head m.Scale = Vector3.new(1.25, 1.25, 1.25) m.Parent = head
bp("Left Arm", Vector3.new(1, 2, 1), base * CFrame.new(-1.5, 0, 0), Color3.fromRGB(234, 184, 146))
bp("Right Arm", Vector3.new(1, 2, 1), base * CFrame.new(1.5, 0, 0), Color3.fromRGB(234, 184, 146))
bp("Left Leg", Vector3.new(1, 2, 1), base * CFrame.new(-0.5, -2, 0), Color3.fromRGB(50, 50, 60))
bp("Right Leg", Vector3.new(1, 2, 1), base * CFrame.new(0.5, -2, 0), Color3.fromRGB(50, 50, 60))
for _, p in ipairs(d:GetChildren()) do if p:IsA("BasePart") and p ~= hrp then p.Anchored = true end end
local h = Instance.new("Humanoid") h.Parent = d
d.PrimaryPart = hrp
d.Parent = workspace
local mp = workspace:FindFirstChild("MagProbe") if mp then mp:Destroy() end
return "built", #model:GetDescendants(), model:FindFirstChild("Mag") ~= nil
