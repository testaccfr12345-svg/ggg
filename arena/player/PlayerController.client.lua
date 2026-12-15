local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UIS = game:GetService("UserInputService")

local player = Players.LocalPlayer
local camera = workspace.CurrentCamera
local controls = require(player:WaitForChild("PlayerScripts"):WaitForChild("PlayerModule")):GetControls()
local stance = RS:WaitForChild("PlayerStance")

local WALK, RUN, CROUCH = 16, 24, 8
local JUMP = 4.5
local FOV, RUN_FOV = 70, 78
local CROUCH_DROP = 1.7
local PULL = 1.45

player.CameraMode = Enum.CameraMode.LockFirstPerson
player.CameraMaxZoomDistance = 0.5

local S = { sprintKey = false, sprint = false, bob = 0, bobA = 0, drop = 0, fov = FOV, dip = 0, dipV = 0, shake = 0, fallV = 0, hum = nil, root = nil, sent = "", stick = nil, stickFrom = nil, ring = nil }

local function crouching()
	return player:GetAttribute("Crouch") == true
end

local function setCrouch(v)
	player:SetAttribute("Crouch", v)
end

local function bind(c)
	local hum = c:WaitForChild("Humanoid")
	local root = c:WaitForChild("HumanoidRootPart")
	S.hum, S.root = hum, root
	setCrouch(false)
	S.sprintKey = false
	S.shake, S.dip, S.dipV, S.fallV = 0, 0, 0, 0
	local last = hum.Health
	hum.HealthChanged:Connect(function(h)
		if h < last then S.shake = math.min(1, S.shake + (last - h) / 30) end
		last = h
	end)
	hum.StateChanged:Connect(function(_, new)
		if new == Enum.HumanoidStateType.Landed then
			S.dipV += math.clamp(S.fallV / 60, 0.05, 0.6) * 6
			S.fallV = 0
		end
	end)
end

if player.Character then task.spawn(bind, player.Character) end
player.CharacterAdded:Connect(bind)

UIS.InputBegan:Connect(function(input, gp)
	if gp then return end
	local k = input.KeyCode
	if k == Enum.KeyCode.LeftShift or k == Enum.KeyCode.RightShift then
		S.sprintKey = true
	elseif k == Enum.KeyCode.C or k == Enum.KeyCode.LeftControl or k == Enum.KeyCode.ButtonB then
		setCrouch(not crouching())
	elseif k == Enum.KeyCode.ButtonL3 then
		S.sprintKey = not S.sprintKey
	end
end)

UIS.InputEnded:Connect(function(input)
	local k = input.KeyCode
	if k == Enum.KeyCode.LeftShift or k == Enum.KeyCode.RightShift then
		S.sprintKey = false
	end
end)

UIS.TouchStarted:Connect(function(input)
	if S.stick then return end
	local p = input.Position
	local vp = camera.ViewportSize
	if p.X < vp.X * 0.45 and p.Y > vp.Y * 0.3 then
		S.stick, S.stickFrom = input, Vector2.new(p.X, p.Y)
	end
end)

UIS.TouchEnded:Connect(function(input)
	if input == S.stick then S.stick, S.stickFrom = nil, nil end
end)

local function stickPulled()
	if not S.stick then return false end
	local p = S.stick.Position
	local d = (Vector2.new(p.X, p.Y) - S.stickFrom).Magnitude
	local mv = controls:GetMoveVector()
	local m = mv.Magnitude
	if m > 0.98 and d > 5 and (not S.ring or d < S.ring) then S.ring = d end
	return S.ring ~= nil and m > 0.98 and d > S.ring * PULL and -mv.Z / m > 0.8
end

UIS.JumpRequest:Connect(function()
	if crouching() then setCrouch(false) end
end)

RunService:BindToRenderStep("PlayerMove", Enum.RenderPriority.Camera.Value + 1, function(dt)
	local hum, root = S.hum, S.root
	if not hum or not root or not hum.Parent then return end
	local alive = hum.Health > 0
	local look = camera.CFrame.LookVector
	local flat = Vector3.new(look.X, 0, look.Z)
	flat = flat.Magnitude > 0.01 and flat.Unit or Vector3.new(0, 0, -1)
	local md = hum.MoveDirection
	local forward = md.Magnitude > 0.1 and md.Unit:Dot(flat) > 0.5
	local stickRun = UIS.TouchEnabled and stickPulled()
	local want = alive and forward and (S.sprintKey or player:GetAttribute("Sprint") == true or stickRun)
	if want and crouching() then setCrouch(false) end
	S.sprint = want
	local cr = crouching()
	local speed = cr and CROUCH or (S.sprint and RUN or WALK)
	if hum.WalkSpeed ~= speed then hum.WalkSpeed = speed end
	local jh = cr and 0 or JUMP
	if hum.JumpHeight ~= jh then hum.JumpHeight = jh end
	local key = (cr and "1" or "0") .. (S.sprint and "1" or "0")
	if key ~= S.sent then
		S.sent = key
		stance:FireServer(cr, S.sprint)
	end

	local vel = root.AssemblyLinearVelocity
	if hum:GetState() == Enum.HumanoidStateType.Freefall then S.fallV = math.max(S.fallV, -vel.Y) end
	local grounded = hum.FloorMaterial ~= Enum.Material.Air
	local planar = Vector3.new(vel.X, 0, vel.Z).Magnitude
	local moving = grounded and planar > 1
	S.bobA += ((moving and math.min(planar / WALK, 1.5) or 0) - S.bobA) * math.min(1, dt * 8)
	S.bob += dt * planar * 0.55
	S.drop += ((cr and CROUCH_DROP or 0) - S.drop) * math.min(1, dt * 10)
	hum.CameraOffset = Vector3.new(0, -S.drop, 0)

	S.dipV += (-S.dip * 160 - S.dipV * 18) * dt
	S.dip += S.dipV * dt

	local target = (S.sprint and moving) and RUN_FOV or FOV
	S.fov += (target - S.fov) * math.min(1, dt * 6)
	camera.FieldOfView = S.fov

	S.shake = math.max(0, S.shake - dt * 2.5)
	local sh = S.shake * S.shake
	local t = os.clock()
	local a = S.bobA
	local x = math.sin(S.bob) * 0.04 * a + math.sin(t * 37) * 0.06 * sh
	local y = -math.abs(math.cos(S.bob)) * 0.06 * a - S.dip * 0.25 + math.sin(t * 43) * 0.05 * sh
	local roll = math.sin(S.bob) * 0.35 * a + math.sin(t * 31) * 2.2 * sh
	camera.CFrame = camera.CFrame * CFrame.new(x, y, 0) * CFrame.Angles(0, 0, math.rad(roll))
end)
