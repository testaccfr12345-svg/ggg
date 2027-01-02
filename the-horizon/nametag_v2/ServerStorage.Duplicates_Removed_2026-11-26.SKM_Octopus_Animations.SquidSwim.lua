local RunService = game:GetService("RunService")
local Players = game:GetService("Players")
local Debris = game:GetService("Debris")

local model = script.Parent
local body = model:WaitForChild("Octopus")
local terrain = workspace.Terrain

local WANDER_RADIUS = 18
local SCARE_DISTANCE = 10
local SAFE_DISTANCE = 22
local CRUISE_PULSE = 1.6
local FLEE_PULSE = 0.6
local CRUISE_THRUST = 4
local FLEE_THRUST = 80
local DRAG = 2.2
local MARGIN = 2.5
local INK = true
local INK_COOLDOWN = 6
local FOLD_SHARE = { 0.55, 0.25, 0.12, 0.08 }
local FOLD_OPEN = -0.2
local FOLD_CLOSED = 1.4

local rng = Random.new()

local function isWater(p)
	local corner = Vector3.new(math.floor(p.X / 4) * 4, math.floor(p.Y / 4) * 4, math.floor(p.Z / 4) * 4)
	local materials = terrain:ReadVoxels(Region3.new(corner, corner + Vector3.new(4, 4, 4)), 4)
	return materials[1][1][1] == Enum.Material.Water
end

local function isSwimmable(p)
	return isWater(p) and isWater(p + Vector3.new(0, MARGIN, 0)) and isWater(p - Vector3.new(0, MARGIN, 0))
end

local function smoothstep(x)
	x = math.clamp(x, 0, 1)
	return x * x * (3 - 2 * x)
end

local function damp(current, goal, sharpness, dt)
	return current + (goal - current) * (1 - math.exp(-sharpness * dt))
end

local function rotateToward(v, desired, maxAngle)
	local angle = math.acos(math.clamp(v:Dot(desired), -1, 1))
	if angle < 1e-4 then
		return desired
	end
	local axis = v:Cross(desired)
	axis = axis.Magnitude > 1e-4 and axis.Unit or Vector3.yAxis
	return CFrame.fromAxisAngle(axis, math.min(angle, maxAngle)):VectorToWorldSpace(v).Unit
end

local home = body.Position
for _ = 1, 30 do
	if isSwimmable(home) then
		break
	end
	home -= Vector3.new(0, 0.5, 0)
end
local position = home

local look = body.CFrame.LookVector
local heading = Vector3.new(look.X, 0, look.Z)
heading = heading.Magnitude > 0.01 and heading.Unit or Vector3.new(0, 0, -1)
local moveDir = heading
local tilt = 0

local arms = {}
local armIndex = 0
local others = {}
for _, bone in ipairs(body:GetDescendants()) do
	if bone:IsA("Bone") then
		local rest = body.CFrame:ToObjectSpace(bone.WorldCFrame)
		local segment = tonumber(bone.Name:match("^Tentacles%w+_(%d)_"))
		if segment and segment <= 4 then
			local root = bone
			while root.Parent:IsA("Bone") and root.Parent.Name:match("^Tentacles") do
				root = root.Parent
			end
			local tip = root
			while true do
				local nextBone = tip:FindFirstChildWhichIsA("Bone")
				if not nextBone then
					break
				end
				tip = nextBone
			end
			local a = body.CFrame:PointToObjectSpace(root.WorldPosition)
			local b = body.CFrame:PointToObjectSpace(tip.WorldPosition)
			local dir = Vector3.new(b.X - a.X, 0, b.Z - a.Z)
			dir = dir.Magnitude > 0.01 and dir.Unit or Vector3.xAxis
			local key = root.Name
			if not arms[key] then
				armIndex += 1
				arms[key] = armIndex
			end
			table.insert(others, {
				bone = bone,
				segment = segment,
				arm = arms[key],
				fold = rest:VectorToObjectSpace(Vector3.yAxis:Cross(dir).Unit),
				wave = rest:VectorToObjectSpace(Vector3.yAxis),
			})
		end
	end
end

local mantle = {}
for _, name in ipairs({ "Headextra1_M", "Headextra2_M", "Headextra3_M" }) do
	local bone = body:FindFirstChild(name, true)
	if bone then
		local rest = body.CFrame:ToObjectSpace(bone.WorldCFrame)
		table.insert(mantle, { bone = bone, axis = rest:VectorToObjectSpace(Vector3.xAxis) })
	end
end

local state = "wander"
local target = position
local speed = 0
local pulseTime = 0
local pulsing = true
local restLeft = 0
local fleeLeft = 0
local fleeDir = heading
local avoidDir = heading
local avoidLeft = 0
local lastInk = -math.huge
local checkTimer = 0
local clock = 0
local fold = FOLD_OPEN
local breathePhase = 0
local breatheAmount = 0.04
local period = CRUISE_PULSE

local function pickTarget()
	for _ = 1, 12 do
		local angle = rng:NextNumber(0, math.pi * 2)
		local dist = rng:NextNumber(5, WANDER_RADIUS)
		local p = home + Vector3.new(math.cos(angle) * dist, rng:NextNumber(-4, 2), math.sin(angle) * dist)
		if isSwimmable(p) and isSwimmable((p + position) / 2) then
			return p
		end
	end
	return home
end

-- (an arrow landing near it or whooshing past: where it came from counts as right here for a moment - it bolts)
local Relocate = require(game:GetService("ReplicatedStorage"):WaitForChild("AnimalRelocate"))
local spooked = {}
local function nearestThreat()
	do
		local spookSpot, spookFrom = Relocate.claim(model, position)
		if spookSpot then
			spooked.root, spooked.untilT = { Position = spookFrom }, os.clock() + 2.5
		end
		if spooked.untilT and os.clock() < spooked.untilT then
			return spooked.root, 0
		end
	end
	local closest, closestDist = nil, math.huge
	for _, player in ipairs(Players:GetPlayers()) do
		local character = player.Character
		local root = character and character:FindFirstChild("HumanoidRootPart")
		if root then
			local d = (root.Position - position).Magnitude
			if d < closestDist then
				closest, closestDist = root, d
			end
		end
	end
	-- (shot - BowServer sets HitAt / HitBy: for a few seconds the shooter counts as right here, so it bolts)
	local hitAt = model:GetAttribute("HitAt")
	if typeof(hitAt) == "number" and workspace:GetServerTimeNow() - hitAt < 4 then
		local shooter = Players:GetPlayerByUserId(model:GetAttribute("HitBy") or 0)
		local shooterRoot = shooter and shooter.Character and shooter.Character:FindFirstChild("HumanoidRootPart")
		if shooterRoot then
			return shooterRoot, 0
		end
	end
	return closest, closestDist
end


local function squirtInk(at)
	if not INK or clock - lastInk < INK_COOLDOWN then
		return
	end
	lastInk = clock
	local attachment = Instance.new("Attachment")
	attachment.WorldPosition = at
	attachment.Parent = terrain
	local emitter = Instance.new("ParticleEmitter")
	emitter.Texture = "rbxasset://textures/particles/smoke_main.dds"
	emitter.Color = ColorSequence.new(Color3.fromRGB(12, 10, 18))
	emitter.LightEmission = 0
	emitter.LightInfluence = 1
	emitter.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1.5), NumberSequenceKeypoint.new(1, 7) })
	emitter.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.15), NumberSequenceKeypoint.new(0.6, 0.4), NumberSequenceKeypoint.new(1, 1) })
	emitter.Lifetime = NumberRange.new(2.5, 4)
	emitter.Speed = NumberRange.new(0.5, 2.5)
	emitter.SpreadAngle = Vector2.new(180, 180)
	emitter.Drag = 1.5
	emitter.Rotation = NumberRange.new(0, 360)
	emitter.RotSpeed = NumberRange.new(-20, 20)
	emitter.Enabled = false
	emitter.Parent = attachment
	emitter:Emit(35)
	Debris:AddItem(attachment, 5)
end

local function steer(desired, rate, dt)
	if desired.Magnitude < 0.01 then
		return
	end
	desired = desired.Unit
	desired = Vector3.new(desired.X, math.clamp(desired.Y, -0.5, 0.5), desired.Z).Unit
	moveDir = rotateToward(moveDir, desired, rate * dt)
end

target = pickTarget()

RunService.PreRender:Connect(function(dt)
	dt = math.min(dt, 0.1)
	clock += dt

	local threat, threatDist = nearestThreat()
	if threat and threatDist <= SCARE_DISTANCE then
		if state ~= "flee" then
			squirtInk(position)
			if pulseTime < 0.25 or pulseTime > 0.65 then
				pulseTime = 0.25
			end
		end
		state = "flee"
		fleeLeft = rng:NextNumber(1.5, 2.5)
		local away = position - threat.Position
		fleeDir = Vector3.new(away.X, rng:NextNumber(-0.2, 0.1) * away.Magnitude, away.Z)
	end

	local thrust = CRUISE_THRUST
	local wantPeriod = CRUISE_PULSE
	if state == "flee" then
		wantPeriod = FLEE_PULSE
		thrust = FLEE_THRUST
		pulsing = true
		fleeLeft -= dt
		if avoidLeft <= 0 then
			steer(fleeDir, 4, dt)
		end
		if fleeLeft <= 0 and (not threat or threatDist >= SAFE_DISTANCE) then
			state = "wander"
			target = pickTarget()
			restLeft = rng:NextNumber(1, 3)
		end
	else
		if restLeft > 0 then
			restLeft -= dt
			pulsing = false
			if restLeft <= 0 then
				target = pickTarget()
				pulseTime = 0
			end
		else
			pulsing = true
			local toTarget = target - position
			if avoidLeft <= 0 then
				steer(toTarget, 1.2, dt)
			end
			if toTarget.Magnitude < 2.5 then
				restLeft = rng:NextNumber(2, 6)
			end
		end
	end
	period = damp(period, wantPeriod, 6, dt)

	local wantFold
	if pulsing then
		pulseTime = (pulseTime + dt / period) % 1
		local s = pulseTime
		if s < 0.45 then
			wantFold = FOLD_CLOSED + (FOLD_OPEN - FOLD_CLOSED) * smoothstep(s / 0.45)
		elseif s < 0.65 then
			local k = (s - 0.45) / 0.2
			wantFold = FOLD_OPEN + (FOLD_CLOSED - FOLD_OPEN) * smoothstep(k)
			speed += thrust * dt * 2.5 * math.sin(k * math.pi)
		else
			wantFold = FOLD_CLOSED
		end
	else
		wantFold = -0.1 + math.sin(clock * 0.8) * 0.08
	end
	fold = damp(fold, wantFold, pulsing and 14 or 3, dt)

	if avoidLeft > 0 then
		avoidLeft -= dt
		steer(avoidDir, 3.5, dt)
		speed *= math.exp(-3 * dt)
	end
	speed *= math.exp(-DRAG * dt)

	checkTimer -= dt
	if checkTimer <= 0 then
		checkTimer = 0.1
		if not isSwimmable(position) then
			local back = home - position
			avoidDir = back.Magnitude > 0.01 and back.Unit or Vector3.new(0, -1, 0)
			avoidLeft = 0.5
			target = home
			fleeDir = avoidDir
		elseif avoidLeft <= 0 and not isSwimmable(position + moveDir * math.max(3, speed * 0.4)) then
			local back = Vector3.new(-moveDir.X, -moveDir.Y * 0.5, -moveDir.Z)
			avoidDir = CFrame.Angles(0, rng:NextNumber(-0.8, 0.8), 0):VectorToWorldSpace(back).Unit
			avoidLeft = 0.8
			fleeDir = avoidDir
			target = pickTarget()
		end
	end

	local nextPosition = position + moveDir * speed * dt
	if not pulsing and isSwimmable(position - Vector3.new(0, 0.6, 0)) then
		nextPosition -= Vector3.new(0, 0.25 * dt, 0)
	end
	if isSwimmable(nextPosition) or not isSwimmable(position) then
		position = nextPosition
	end

	local flat = Vector3.new(moveDir.X, 0, moveDir.Z)
	if flat.Magnitude > 0.05 then
		heading = rotateToward(heading, flat.Unit, (state == "flee" and 4 or 2) * dt)
		heading = Vector3.new(heading.X, 0, heading.Z).Unit
	end

	tilt = damp(tilt, math.clamp(speed / 7, 0, 1) * 1.3, 3, dt)

	local open = 1 - math.clamp(fold, 0, 1) * 0.6
	for _, info in ipairs(others) do
		local w = math.sin(clock * 2.2 - info.segment * 0.8 + info.arm * 0.9) * (0.08 + info.segment * 0.03)
		local f = fold * FOLD_SHARE[info.segment] + (info.segment == 1 and tilt * 0.3 or 0)
		info.bone.Transform = CFrame.fromAxisAngle(info.fold, f) * CFrame.fromAxisAngle(info.wave, w * open)
	end

	breathePhase += dt * (pulsing and (math.pi * 2 / period) or 2)
	breatheAmount = damp(breatheAmount, pulsing and 0.12 or 0.04, 3, dt)
	local breathe = math.sin(breathePhase) * breatheAmount
	for i, info in ipairs(mantle) do
		info.bone.Transform = CFrame.fromAxisAngle(info.axis, breathe * i * 0.5 - tilt * 0.3)
	end

	local bob = math.sin(clock * 1.1) * 0.1
	body.CFrame = CFrame.lookAt(position, position + heading) * CFrame.Angles(-tilt, 0, 0) + Vector3.new(0, bob, 0)
end)
