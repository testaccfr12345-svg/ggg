local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UIS = game:GetService("UserInputService")

local player = Players.LocalPlayer
local camera = workspace.CurrentCamera
local stance = RS:WaitForChild("PlayerStance")
local Control = require(RS:WaitForChild("Control")) -- who has the camera and the legs right now

local WALK, RUN, CROUCH = 12, 20, 6
local JUMP = 4.5
local FOV, RUN_FOV = 70, 70
local CROUCH_DROP = 1.7

player.CameraMode = Enum.CameraMode.LockFirstPerson
player.CameraMaxZoomDistance = 0.5

local S = { sprintKey = false, sprint = false, bob = 0, bobA = 0, drop = 0, fov = FOV, dip = 0, dipV = 0, shake = 0, fallV = 0, hum = nil, root = nil, sent = "", still = 0, moved = false }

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
	player:SetAttribute("Sprint", false)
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
	if gp or not Control.free("move") then return end -- in a menu or a film the same keys mean something else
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

player:GetAttributeChangedSignal("Crouch"):Connect(function()
	if crouching() then player:SetAttribute("Sprint", false) end
end)

UIS.JumpRequest:Connect(function()
	if crouching() and Control.free("move") then setCrouch(false) end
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
RunService:BindToRenderStep("PlayerMove", Enum.RenderPriority.Camera.Value + 2, function(dt) -- behind Control's camera (+ 1): equal numbers run in random order
	local hum, root = S.hum, S.root
	if not hum or not root or not hum.Parent then return end
	local alive = hum.Health > 0
	local look = camera.CFrame.LookVector
	local flat = Vector3.new(look.X, 0, look.Z)
	flat = flat.Magnitude > 0.01 and flat.Unit or Vector3.new(0, 0, -1)
	local md = hum.MoveDirection
	local forward = md.Magnitude > 0.1 and md.Unit:Dot(flat) > 0.5
	local sprintOn = player:GetAttribute("Sprint") == true
	if sprintOn then
		if md.Magnitude >= 0.1 then S.moved = true end
		S.still = md.Magnitude < 0.1 and S.still + dt or 0
		if (S.moved and S.still > 0.4) or not alive then
			player:SetAttribute("Sprint", false)
			sprintOn = false
		end
	else
		S.moved, S.still = false, 0
	end
	local want = alive and Control.mayRun() and forward and (S.sprintKey or sprintOn)
	if want and crouching() then setCrouch(false) end
	S.sprint = want
	local cr = crouching()
	local speed = Control.speed(cr and CROUCH or (S.sprint and RUN or WALK)) -- 0 while somebody else has his legs, never over the pace of a talk or a fight
	if hum.WalkSpeed ~= speed then hum.WalkSpeed = speed end
	local jh = (cr or not Control.mayJump()) and 0 or JUMP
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
	S.bobA += ((moving and bobAmp(planar) or 0) - S.bobA) * math.min(1, dt * 8)
	S.bob += dt * stepRate(planar)
	S.drop += ((cr and CROUCH_DROP or 0) - S.drop) * math.min(1, dt * 10)
	hum.CameraOffset = Vector3.new(0, -S.drop, 0)

	local d = math.min(dt, 1 / 30) -- a long frame would throw the view instead of settling it
	S.dipV += (-S.dip * 160 - S.dipV * 18) * d
	S.dip += S.dipV * d

	if not Control.free("camera") then -- a takedown shows its own picture
		return
	end
	local target = (S.sprint and moving) and RUN_FOV or FOV
	S.fov += (target - S.fov) * math.min(1, dt * 6)
	camera.FieldOfView = S.fov

	S.shake = math.max(0, S.shake - dt * 2.5)
	local sh = S.shake * S.shake
	local t = os.clock()
	local a = S.bobA
	local x = 0 + math.sin(t * 37) * 0.06 * sh
	local y = (math.cos(2 * S.bob) - 1) * 0.5 * 0.03 * a - S.dip * 0.25 + math.sin(t * 43) * 0.05 * sh
	local roll = 0 + math.sin(t * 31) * 2.2 * sh
	camera.CFrame = camera.CFrame * CFrame.new(x, y, 0) * CFrame.Angles(0, 0, math.rad(roll))
end)
