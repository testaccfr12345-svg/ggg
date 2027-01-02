local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UIS = game:GetService("UserInputService")

local player = Players.LocalPlayer
local camera = workspace.CurrentCamera
local punchRemote = RS:WaitForChild("Punch")
local swingRemote = RS:WaitForChild("PunchSwing")
local playerHit = RS:WaitForChild("PlayerHit")
local SoundService = game:GetService("SoundService")

local SFX = {
	swing = "rbxassetid://130364919729356",
	impact = { "rbxassetid://123541905993597", "rbxassetid://118341878370597" },
	block = "rbxassetid://70835360829842",
}

local function play(id, vol, pitch)
	local snd = Instance.new("Sound")
	snd.SoundId = typeof(id) == "table" and id[math.random(#id)] or id
	snd.Volume = vol
	snd.PlaybackSpeed = pitch
	snd.Parent = SoundService
	snd:Play()
	snd.Ended:Connect(function() snd:Destroy() end)
	task.delay(3, function() if snd.Parent then snd:Destroy() end end)
end

local SKIN = Color3.fromRGB(234, 184, 146)
local SIZE = Vector3.new(0.348, 2.157, 0.361)
local LEN = SIZE.Y

local GUARD = {
	R = { fist = Vector3.new(0.6, -0.62, -1.5), dir = Vector3.new(0.42, -0.95, 1.15).Unit, roll = -18 },
	L = { fist = Vector3.new(-0.56, -0.56, -1.62), dir = Vector3.new(-0.45, -0.95, 1.1).Unit, roll = 18 },
}
local HIT = {
	R = { fist = Vector3.new(0.14, -0.33, -2.36), dir = Vector3.new(0.7, -0.82, 2.5).Unit, roll = -26 },
	L = { fist = Vector3.new(-0.12, -0.31, -2.28), dir = Vector3.new(-0.68, -0.8, 2.5).Unit, roll = 26 },
}
local WIND = { R = Vector3.new(0.03, -0.06, 0.08), L = Vector3.new(-0.01, -0.03, 0.03) }
local TUCK = { R = Vector3.new(-0.08, 0.07, 0.08), L = Vector3.new(0.08, 0.07, 0.08) }

local TIME = {
	R = { load = 0.12, out = 0.13, hold = 0.05, back = 0.29, turn = 1 },
	L = { load = 0.08, out = 0.11, hold = 0.05, back = 0.23, turn = 0.45 },
}
for _, c in pairs(TIME) do
	c.a = c.load
	c.b = c.a + c.out
	c.c = c.b + c.hold
	c.e = c.c + c.back
end
local GAP, RESET, REACH, RADIUS = 0.4, 1.1, 4.6, 0.7

local function makeArm(name)
	local p = Instance.new("Part")
	p.Name = name
	p.Size = SIZE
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
	m.Scale = Vector3.new(SIZE.X, SIZE.Y / 2, SIZE.Z)
	m.Parent = p
	return p
end

local folder = Instance.new("Folder")
folder.Name = "AKM_Fists"
local arms = { R = makeArm("AKM_RightArm"), L = makeArm("AKM_LeftArm") }
arms.R.Parent, arms.L.Parent = folder, folder
folder.Parent = camera

local S = { kx = 0, ky = 0, kz = 0, kvx = 0, kvy = 0, kvz = 0, t = 0, bob = 0, bobA = 0, run = 0, crouch = 0, raise = 1, swX = 0, swY = 0, last = nil, shake = 0, jy = 0, jv = 0, air = false, fall = 0 }
local P = { lock = 0, R = nil, L = nil, side = "L", lastStart = -10, queued = -10, held = false, mouse = false, stop = 0, now = 0 }

local function smooth(u)
	return u * u * (3 - 2 * u)
end

local function curve(t, c)
	if t == nil or t >= c.e then return 0, 0 end
	if t < c.a then
		return 0, math.sin(t / c.a * math.pi / 2)
	elseif t < c.b then
		local u = (t - c.a) / c.out
		return u ^ 1.5, 1 - smooth(u)
	elseif t < c.c then
		return 1 + 0.03 * math.sin((t - c.b) / c.hold * math.pi), 0
	end
	local u = (t - c.c) / c.back
	return (1 - u) ^ 3, 0
end

local function body(t, c)
	if t == nil or t >= c.e then return 0 end
	local rise = c.a + c.out * 0.6
	if t < rise then return smooth(t / rise) * c.turn end
	if t < c.c then return c.turn end
	return (1 - smooth((t - c.c) / c.back)) * c.turn
end

local function place(part, cf, fist, dir, roll)
	local f = cf * CFrame.new(fist)
	local d = cf:VectorToWorldSpace(dir.Unit)
	local center = f.Position + d * (LEN / 2)
	local right = cf.RightVector
	right = (right - d * right:Dot(d)).Unit
	part.CFrame = CFrame.fromMatrix(center, right, d) * CFrame.Angles(0, math.rad(roll), 0)
end

local function hitCheck(side)
	local c = player.Character
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = { c, camera }
	local cf = camera.CFrame
	local ok, res = pcall(function()
		return workspace:Spherecast(cf.Position, RADIUS, cf.LookVector * REACH, params)
	end)
	if not ok then res = workspace:Raycast(cf.Position, cf.LookVector * REACH, params) end
	if not res then return end
	local model = res.Instance:FindFirstAncestorOfClass("Model")
	local hum = model and model:FindFirstChildOfClass("Humanoid")
	if hum and hum.Health > 0 then
		local blocked = model:GetAttribute("Blocking") == true
		punchRemote:FireServer(model, side)
		if blocked then
			play(SFX.block, 0.7, 0.95 + math.random() * 0.1)
			P.stop = 0.04
			S.shake = 0.6
		else
			play(SFX.impact, 0.8, (side == "R" and 0.9 or 1.02) + math.random() * 0.08)
			P.stop = 0.07
			S.shake = 1
		end
	else
		P.stop = 0.035
		S.shake = 0.5
	end
end

local function canPunch(c, hum)
	return c.Parent ~= nil and hum.Health > 0 and not player:GetAttribute("Holding")
end

local function tryPunch()
	local want = (P.now - P.queued < 0.3) or P.held or P.mouse
	if not want or P.now - P.lastStart < GAP or P.now < P.lock then return end
	local side = (P.now - P.lastStart > RESET) and "L" or (P.side == "R" and "L" or "R")
	local busy = P[side]
	if busy and busy < TIME[side].e then return end
	P[side] = 0
	P.side = side
	P.lastStart = P.now
	P.queued = -10
	swingRemote:FireServer(side)
	play(SFX.swing, 0.35, (side == "R" and 0.92 or 1.05) + math.random() * 0.08)
end

playerHit.OnClientEvent:Connect(function(fromPos)
	local cf = camera.CFrame
	local rel = typeof(fromPos) == "Vector3" and cf:PointToObjectSpace(fromPos) or Vector3.new(0, 0, -1)
	local sideSign = rel.X >= 0 and 1 or -1
	S.kvx += -sideSign * 3.2
	S.kvy += 1.6
	S.kvz += 3.4
	for _, side in ipairs({ "R", "L" }) do
		local t = P[side]
		if t and t < TIME[side].c then P[side] = TIME[side].c end
	end
	P.lock = P.now + 0.35
	P.stop = 0.05
	play(SFX.impact, 0.75, 0.82 + math.random() * 0.08)
end)

player:GetAttributeChangedSignal("PunchHeld"):Connect(function()
	P.held = player:GetAttribute("PunchHeld") == true
	if P.held then P.queued = P.now end
end)

UIS.InputBegan:Connect(function(input, gp)
	if gp then return end
	if input.UserInputType == Enum.UserInputType.MouseButton1 or input.KeyCode == Enum.KeyCode.ButtonR2 or input.KeyCode == Enum.KeyCode.ButtonX then
		P.mouse = true
		P.queued = P.now
	end
end)

UIS.InputEnded:Connect(function(input)
	if input.UserInputType == Enum.UserInputType.MouseButton1 or input.KeyCode == Enum.KeyCode.ButtonR2 or input.KeyCode == Enum.KeyCode.ButtonX then
		P.mouse = false
	end
end)

player.CharacterAdded:Connect(function()
	S.raise = 1
	P.R, P.L = nil, nil
end)

RunService:BindToRenderStep("AKM_Fists", Enum.RenderPriority.Camera.Value + 2, function(dt)
	local c = player.Character
	local hum = c and c:FindFirstChildOfClass("Humanoid")
	local root = c and c:FindFirstChild("HumanoidRootPart")
	local show = hum and root and hum.Health > 0 and not player:GetAttribute("Holding")
	if not show then
		folder.Parent = nil
		return
	end
	folder.Parent = camera
	S.t += dt
	P.now += dt

	if canPunch(c, hum) then tryPunch() end
	if P.stop > 0 then
		P.stop = math.max(0, P.stop - dt)
	else
		for _, side in ipairs({ "R", "L" }) do
			local t = P[side]
			if t then
				local nt = t + dt
				local c = TIME[side]
				if t < c.b and nt >= c.b then hitCheck(side) end
				P[side] = nt < c.e and nt or nil
			end
		end
	end

	local vel = root.AssemblyLinearVelocity
	local planar = Vector3.new(vel.X, 0, vel.Z).Magnitude
	local grounded = hum.FloorMaterial ~= Enum.Material.Air
	local moving = grounded and planar > 1
	local sprint = c:GetAttribute("Sprinting") == true or hum.WalkSpeed >= 22
	S.bobA += ((moving and math.min(planar / 16, 1.5) or 0) - S.bobA) * math.min(1, dt * 8)
	S.bob += dt * planar * 0.55
	S.run += (((sprint and moving) and 1 or 0) - S.run) * math.min(1, dt * 7)
	S.crouch += ((player:GetAttribute("Crouch") and 1 or 0) - S.crouch) * math.min(1, dt * 8)
	S.raise = math.max(0, S.raise - dt * 2.2)
	S.shake = math.max(0, S.shake - dt * 9)
	local kd = math.min(dt, 1 / 30)
	S.kvx += (-S.kx * 170 - S.kvx * 15) * kd
	S.kvy += (-S.ky * 170 - S.kvy * 15) * kd
	S.kvz += (-S.kz * 170 - S.kvz * 15) * kd
	S.kx += S.kvx * kd
	S.ky += S.kvy * kd
	S.kz += S.kvz * kd

	if not grounded then
		S.air = true
		S.fall = math.max(S.fall, -vel.Y)
	elseif S.air then
		S.air = false
		S.jv -= math.clamp(S.fall / 40, 0.25, 1.6) * 0.4
		S.fall = 0
	end
	local jt = grounded and 0 or math.clamp(-vel.Y * 0.0015, -0.022, 0.03)
	S.jv += ((jt - S.jy) * 140 - S.jv * 13) * math.min(dt, 1 / 30)
	S.jy += S.jv * math.min(dt, 1 / 30)

	local kR, wR = curve(P.R, TIME.R)
	local kL, wL = curve(P.L, TIME.L)
	local bR, bL = body(P.R, TIME.R), body(P.L, TIME.L)
	local twist = bR - bL
	local push = math.max(bR, bL, math.clamp(kR, 0, 1) * 0.5, math.clamp(kL, 0, 1) * 0.5)
	local jolt = S.shake * S.shake
	camera.CFrame = camera.CFrame
		* CFrame.new(-0.01 * twist + math.sin(S.t * 90) * 0.006 * jolt, -0.008 * push + math.cos(S.t * 77) * 0.006 * jolt, -0.02 * push)
		* CFrame.Angles(0, 0, math.rad(0.2 * twist + math.sin(S.t * 70) * 0.2 * jolt))
	local cam = camera.CFrame

	if S.last then
		local d = S.last:ToObjectSpace(cam)
		local rx, ry = d:ToEulerAnglesYXZ()
		S.swX = math.clamp(S.swX + ry * 0.35, -0.12, 0.12)
		S.swY = math.clamp(S.swY - rx * 0.35, -0.12, 0.12)
	end
	S.last = cam
	S.swX += (-S.swX) * math.min(1, dt * 9)
	S.swY += (-S.swY) * math.min(1, dt * 9)

	local breathe = math.sin(S.t * 1.7) * 0.012
	local a = S.bobA * (1 - 0.6 * push)
	local bx = math.sin(S.bob) * 0.03 * a
	local by = -math.abs(math.cos(S.bob)) * 0.035 * a
	local drop = -0.18 * S.run * (1 - push) - 0.06 * S.crouch - 1.4 * (S.raise * S.raise)
	local common = Vector3.new(S.kx, S.ky, S.kz) + Vector3.new(bx - S.swX - 0.07 * twist, by + breathe + drop + S.swY + S.jy - 0.02 * push, 0.12 * S.run * (1 - push) - S.jy * 0.4 - 0.05 * push)

	local k = { R = kR, L = kL }
	local w = { R = wR, L = wL }
	local other = { R = "L", L = "R" }
	for _, side in ipairs({ "R", "L" }) do
		local g, h = GUARD[side], HIT[side]
		local ks = k[side]
		local tuck = math.clamp(k[other[side]], 0, 1)
		local fist = g.fist:Lerp(h.fist, ks) + WIND[side] * w[side] + TUCK[side] * tuck + common
		if side == "L" then fist += Vector3.new(0, math.sin(S.t * 1.7 + 1) * 0.006, 0) end
		local dir = g.dir:Lerp(h.dir, smooth(math.clamp((ks - 0.25) / 0.75, 0, 1)))
		local roll = g.roll + (h.roll - g.roll) * smooth(math.clamp((ks - 0.5) / 0.5, 0, 1))
		place(arms[side], cam, fist, dir, roll)
	end
end)
