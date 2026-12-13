
local RS = game:GetService("ReplicatedStorage")
local SS = game:GetService("ServerStorage")
local tpl = workspace:FindFirstChild("viewmodel_template")
local va = RS:FindFirstChild("ViewArms") or Instance.new("Folder")
va.Name = "ViewArms"
va.Parent = RS
if tpl then
	va:ClearAllChildren()
	for _, n in ipairs({ "LeftArm", "RightArm" }) do
		local a = tpl:FindFirstChild(n):Clone()
		a:ClearAllChildren()
		a.Parent = va
	end
	tpl:Destroy()
end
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

local CFG = {
	RPM = 600,
	Mag = 30,
	Reserve = 90,
	Spread = 1.4,
	Range = 1000,
	Fov = 80,
	Skin = Color3.fromRGB(234, 184, 146),
	TracerSpeed = 750,
	Flash = { "rbxassetid://129601674159879", "rbxassetid://100601335369827", "rbxassetid://78303964923788", "rbxassetid://106897958959119", "rbxassetid://121086473214481" },
	FlashSide = { "rbxassetid://105351628561684", "rbxassetid://73008001060642", "rbxassetid://71064639702569", "rbxassetid://131209131786921" },
	Glow = "rbxassetid://78615440676567",
	Spark = "rbxassetid://115254309039535",
	Smoke = "rbxassetid://115713613702198",
	Sounds = { Shot = { "rbxassetid://92548218332516", 1.5 }, MagOut = { "rbxassetid://89052914510261", 1 }, MagIn = { "rbxassetid://106549981599993", 1 }, BoltPull = { "rbxassetid://111765940093854", 1 }, BoltRelease = { "rbxassetid://99596060834641", 1 } },
}

local S = { rp = { p = Vector3.zero, v = Vector3.zero }, rr = { p = Vector3.zero, v = Vector3.zero }, cam = { p = Vector3.zero, v = Vector3.zero }, lag = { p = Vector3.zero, v = Vector3.zero }, equipped = false, firing = false, reloading = false, ammo = CFG.Mag, reserve = CFG.Reserve, lastShot = 0, shotsInBurst = 0, reloadStart = 0, lastLook = nil, shake = CFrame.new(), tailToken = 0, played = {} }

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
		Debris:AddItem(c, 2.3)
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

local REST = CFrame.new()
local PIVOT = CFrame.new(0.42, -0.72, -0.5)
local LAG_MAX = math.rad(4)
local function spring(sp, k, dt)
	local c = 2 * math.sqrt(k)
	local n = math.max(1, math.ceil(dt * 240))
	local h = dt / n
	for _ = 1, n do
		sp.v += (-sp.p * k - sp.v * c) * h
		sp.p += sp.v * h
	end
end

local function loadClip(kfs)
	local clip = { length = 0, tracks = {}, markers = {} }
	local frames = kfs:GetKeyframes()
	table.sort(frames, function(a, b) return a.Time < b.Time end)
	for _, kf in ipairs(frames) do
		clip.length = math.max(clip.length, kf.Time)
		for _, pose in ipairs(kf:GetDescendants()) do
			if pose:IsA("Pose") and motors[pose.Name] then
				local tr = clip.tracks[pose.Name] or {}
				clip.tracks[pose.Name] = tr
				table.insert(tr, { t = kf.Time, cf = pose.CFrame, style = pose.EasingStyle, dir = pose.EasingDirection })
			end
		end
		for _, m in ipairs(kf:GetMarkers()) do
			table.insert(clip.markers, { t = kf.Time, name = m.Name })
		end
	end
	return clip
end
local function alpha(a, style, dir)
	if style == Enum.PoseEasingStyle.Constant then return 0 end
	if style == Enum.PoseEasingStyle.Linear then return a end
	local es = Enum.EasingStyle.Cubic
	if style == Enum.PoseEasingStyle.Elastic then es = Enum.EasingStyle.Elastic elseif style == Enum.PoseEasingStyle.Bounce then es = Enum.EasingStyle.Bounce end
	return TweenService:GetValue(a, es, Enum.EasingDirection[dir.Name])
end
local function sampleTrack(tr, t)
	if t <= tr[1].t then return tr[1].cf end
	for i = 1, #tr - 1 do
		local a, b = tr[i], tr[i + 1]
		if t <= b.t then
			return a.cf:Lerp(b.cf, alpha((t - a.t) / (b.t - a.t), a.style, a.dir))
		end
	end
	return tr[#tr].cf
end
local CLIPS = {}
if saves then
	for _, k in ipairs(saves:GetChildren()) do
		if k:IsA("KeyframeSequence") then CLIPS[k.Name] = loadClip(k) end
	end
end
local JOLT = { MagOut = 0.35, MagIn = 0.8, BoltPull = 0.3, BoltRelease = 1.0 }

local function reload()
	if S.reloading or S.ammo >= CFG.Mag or S.reserve <= 0 or not S.equipped then return end
	S.clip = S.ammo <= 0 and CLIPS.ReloadEmpty or CLIPS.ReloadTactical
	if not S.clip then return end
	S.reloading = true
	S.firing = false
	S.reloadStart = os.clock()
	S.played = {}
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
	S.rp.v += Vector3.new((math.random() - 0.5) * 0.25, 0.3, 3.2)
	S.rr.v += Vector3.new(math.rad(125 + math.random() * 30), math.rad((math.random() - 0.5) * 40), math.rad((math.random() - 0.5) * 70))
	S.cam.v += Vector3.new(math.rad(22), math.rad((math.random() - 0.5) * 12), 0)
	camera.CFrame *= CFrame.Angles(math.rad(0.3), math.rad((math.random() - 0.5) * 0.25), 0)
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

RunService:BindToRenderStep("GunViewModel", Enum.RenderPriority.Camera.Value + 1, function(dt)
	if not S.equipped then return end
	camera.CFrame = camera.CFrame * S.shake:Inverse()
	local now = os.clock()
	if S.lastLook then
		local d = camera.CFrame:VectorToObjectSpace(S.lastLook)
		S.lag.p += Vector3.new(d.Y * 0.35, -d.X * 0.35, 0)
		S.lag.p = Vector3.new(math.clamp(S.lag.p.X, -LAG_MAX, LAG_MAX), math.clamp(S.lag.p.Y, -LAG_MAX, LAG_MAX), 0)
	end
	if S.firing and not S.reloading and S.ammo > 0 and now - S.lastShot >= 60 / CFG.RPM then
		shoot()
	elseif S.firing and S.ammo <= 0 and not S.reloading and now - S.lastShot > 0.2 then
		reload()
	end
	S.lastLook = camera.CFrame.LookVector
	spring(S.rp, 420, dt)
	spring(S.rr, 330, dt)
	spring(S.cam, 220, dt)
	spring(S.lag, 90, dt)
	local pose = nil
	if S.reloading then
		local t = now - S.reloadStart
		local clip = S.clip
		for i, m in ipairs(clip.markers) do
			if t >= m.t and not S.played[i] then
				S.played[i] = true
				if m.name == "Refill" then
					local take = math.min(CFG.Mag - S.ammo, S.reserve)
					S.ammo += take
					S.reserve -= take
				else
					play(m.name, 0.97 + math.random() * 0.06)
				end
				local e = JOLT[m.name] or 0
				if e > 0 then
					S.rp.v += Vector3.new(0, 0.2 * e, 1.0 * e)
					S.rr.v += Vector3.new(math.rad(50 * e), math.rad((math.random() - 0.5) * 20 * e), math.rad((math.random() - 0.5) * 30 * e))
					S.cam.v += Vector3.new(math.rad(6 * e), 0, 0)
				end
			end
		end
		if t >= clip.length then
			S.reloading = false
			refreshAmmo()
		else
			pose = {}
			for name, tr in pairs(clip.tracks) do pose[name] = sampleTrack(tr, t) end
		end
	end
	root.CFrame = camera.CFrame * CFrame.Angles(S.lag.p.X, S.lag.p.Y, 0) * PIVOT * CFrame.Angles(S.rr.p.X, S.rr.p.Y, S.rr.p.Z) * PIVOT:Inverse() * CFrame.new(S.rp.p)
	for name, m in pairs(motors) do
		m.Transform = pose and pose[name] or REST
	end
	S.shake = CFrame.Angles(S.cam.p.X, S.cam.p.Y, 0)
	camera.CFrame = camera.CFrame * S.shake
	camera.FieldOfView = CFG.Fov
end)

local function equip(on)
	S.equipped = on
	gui.Enabled = on
	vm.Parent = on and camera or nil
	if not on then
		S.firing = false
		S.reloading = false
		for _, m in pairs(motors) do m.Transform = REST end
		camera.CFrame = camera.CFrame * S.shake:Inverse()
		S.shake = CFrame.new()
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
