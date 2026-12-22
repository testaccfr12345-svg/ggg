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
local Fx = require(ReplicatedStorage:WaitForChild("GunFx")) -- flash, smoke, shells, bullet marks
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

local fx = Fx.new("R870")
local PORT = CFrame.new(0.057, 0.260, -0.522) -- the real ejection port on this model (gun space)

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

local clip = Motion.clip() -- looking at the gun
local lookP, lookR = Motion.vec(), Motion.vec()
local function dropClip(fast) -- something more important happens: the gun comes back to the hold
	if clip.def then
		clip:stop()
		S.rush = fast and os.clock() + 0.25 or 0
	end
end
local function look()
	if clip.def then
		dropClip()
	elseif S.equipped and not drawing() and not S.reloading and not S.firing and not pumping() then
		clip:play(Motion.LOOK.long)
	end
end
local function reload()
	if S.reloading or S.ammo >= CFG.Mag or S.reserve <= 0 or not S.equipped or drawing() or pumping() then return end
	dropClip()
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
	hud:WaitForChild("InspectPressed").Event:Connect(look)
end

local params = RaycastParams.new()
params.FilterType = Enum.RaycastFilterType.Exclude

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
				Fx.hit(hit, marks > 1)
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
	fx:shot()
	local side = math.random() < 0.5 and -1 or 1
	-- a shove through the whole body: gun back, muzzle up, shoulders roll to one side, the head goes with it
	kick:hit(V3(wob(0.004), -0.002, 0.125), V3(0.120, wob(0.020), side * 0.012), V3(side * 0.012, 0.010, 0.175), V3(0.172, side * -0.012 + wob(0.012), side * 0.050 + wob(0.014)))
	head:shot(0.90, 0, side * 0.90)
	head:hit(1.00, 0, side * 1.60)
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
	if i.KeyCode == Enum.KeyCode.F then look() end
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
			if S.spent then fx:eject() end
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
		dropClip(true)
		shoot()
	elseif (S.firing or S.tap) and ready and S.ammo <= 0 then
		if S.tap then dryClick() knock:hit(V3(0, -0.003, 0.003), deg(-0.5, wob(0.2), 0.5)) end
		reload()
	end
	S.tap = false
	if ready and S.ammo <= 0 then S.queued = false end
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

	local c, ct = clip:step(now)
	local rush = now < (S.rush or 0) and 1.8 or 1
	Motion.spring(lookP, c and c.pos:at(ct) or ZERO, 4.8 * rush, 0.8, dt)
	Motion.spring(lookR, c and c.rot:at(ct) or ZERO, 4.4 * rush, 0.74, dt)

	-- the gun: hold > pump > loading pose > look > draw > body > recoil and knocks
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
	local far = Motion.smooth(lookP.p.Z / -0.5) -- looking at the gun: this one sits right next to the eye, so it has to go further out
	local base = Motion.around(PIVOT, dp, dr) * Motion.around(PIVOT, lookP.p + V3(0.02, -0.36, -0.36) * far, lookR.p * math.rad(1)) * ref
	local kp, kr = kick:step(dt)
	local np, nr = knock:step(dt)
	local gun = Motion.around(PIVOT, lp + bob, lr) * base * GUN_C0_INV * Motion.around(PIVOT, kp + np, kr + nr) * GUN_C0
	root.CFrame = cam * gun * GUN_C0_INV
	fx:place(cam * gun * muzzle.CFrame, cam * gun * PORT, rv)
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
	local rHand, rElbow = gun * (rGun * V3(0, R_HALF, 0)), rRef * V3(0, -R_HALF * 1.4, 0)
	local low = (rHand + V3(0.30, -1.35, 0.70) - rElbow) * far -- the elbow hangs below the hand
	rArm.CFrame = cam * Motion.arm(rRef, R_HALF, rElbow, lp * 0.35 + low, rHand)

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
	if c then
		lean = c.head:at(ct)
	elseif S.load == 1 then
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
	lookP.p, lookP.v, lookR.p, lookR.v = ZERO, ZERO, ZERO, ZERO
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
		if not S.known and S.ammo > 0 then S.needRack = true end -- just picked up: it gets pumped once
		S.known = true
		draw:up(S.drawAt)
		grip:to(1, 0.30, 0.06) -- counts from the moment the gun starts to rise
		vm.Parent = camera
	else
		S.holsterAt = now
		dropClip()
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
