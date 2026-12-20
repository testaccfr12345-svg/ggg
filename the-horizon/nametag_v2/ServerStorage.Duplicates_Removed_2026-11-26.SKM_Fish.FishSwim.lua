local RunService = game:GetService("RunService")
local Players = game:GetService("Players")

local model = script.Parent
local body = model:WaitForChild("fish")
local terrain = workspace.Terrain

local WANDER_RADIUS = 20
local SCARE_DISTANCE = 9
local SAFE_DISTANCE = 18
local CRUISE_SPEED = 2.5
local FLEE_SPEED = 13
local CRUISE_TURN = 1.6
local FLEE_TURN = 6
local MARGIN = 1.5
local FACING = CFrame.Angles(0, math.rad(90), 0)

local rng = Random.new()

local function isWater(p)
	local corner = Vector3.new(math.floor(p.X / 4) * 4, math.floor(p.Y / 4) * 4, math.floor(p.Z / 4) * 4)
	local materials = terrain:ReadVoxels(Region3.new(corner, corner + Vector3.new(4, 4, 4)), 4)
	return materials[1][1][1] == Enum.Material.Water
end

local function isSwimmable(p)
	return isWater(p) and isWater(p + Vector3.new(0, MARGIN, 0)) and isWater(p - Vector3.new(0, MARGIN, 0))
end

local home = body.Position
for _ = 1, 24 do
	if isSwimmable(home) then
		break
	end
	home -= Vector3.new(0, 0.5, 0)
end
local position = home
local heading = body.CFrame:VectorToWorldSpace(Vector3.xAxis)
heading = Vector3.new(heading.X, 0, heading.Z)
if heading.Magnitude < 0.01 then
	heading = Vector3.xAxis
end
heading = heading.Unit
local pitch = 0

local bones = {}
local function addBone(name, axis, amount, phase)
	local bone = body:FindFirstChild(name, true)
	if not bone or not bone:IsA("Bone") then
		return
	end
	local rest = body.CFrame:ToObjectSpace(bone.WorldCFrame)
	table.insert(bones, {
		bone = bone,
		axis = rest:VectorToObjectSpace(axis),
		amount = amount,
		phase = phase,
	})
end
addBone("joint3", Vector3.yAxis, 0.12, 0)
addBone("joint4", Vector3.yAxis, 0.25, 0.7)
addBone("joint5", Vector3.yAxis, 0.35, 1.4)
addBone("joint6", Vector3.yAxis, 0.45, 2.1)
addBone("joint7", Vector3.xAxis, 0.35, 0)
addBone("joint9", Vector3.xAxis, -0.35, 0)

local state = "wander"
local target = nil
local speed = CRUISE_SPEED
local desiredSpeed = CRUISE_SPEED
local pauseLeft = 0
local fleeLeft = 0
local zigLeft = 0
local fleeDir = heading
local checkTimer = 0
local wigglePhase = 0

local function pickTarget()
	for _ = 1, 12 do
		local angle = rng:NextNumber(0, math.pi * 2)
		local dist = rng:NextNumber(4, WANDER_RADIUS)
		local p = home + Vector3.new(math.cos(angle) * dist, rng:NextNumber(-3, 2), math.sin(angle) * dist)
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


local function turnToward(dir, rate, dt)
	local flat = Vector3.new(dir.X, 0, dir.Z)
	if flat.Magnitude < 0.01 then
		return
	end
	flat = flat.Unit
	local cross = heading:Cross(flat).Y
	local dot = math.clamp(heading:Dot(flat), -1, 1)
	local angle = math.atan2(cross, dot)
	local step = math.clamp(angle, -rate * dt, rate * dt)
	heading = (CFrame.Angles(0, step, 0) * CFrame.new(Vector3.zero, heading)).LookVector
	heading = Vector3.new(heading.X, 0, heading.Z).Unit
	local wantPitch = math.clamp(math.asin(math.clamp(dir.Unit.Y, -1, 1)), -0.5, 0.5)
	pitch += (wantPitch - pitch) * math.min(1, dt * 3)
end

target = pickTarget()

RunService.Heartbeat:Connect(function(dt)
	dt = math.min(dt, 0.1)

	local threat, threatDist = nearestThreat()
	if threat and threatDist <= SCARE_DISTANCE then
		if state ~= "flee" then
			fleeDir = position - threat.Position
			fleeDir = Vector3.new(fleeDir.X, rng:NextNumber(-0.3, 0.2), fleeDir.Z)
			zigLeft = 0
		end
		state = "flee"
		fleeLeft = rng:NextNumber(1.2, 2)
	end

	if state == "flee" then
		fleeLeft -= dt
		zigLeft -= dt
		if zigLeft <= 0 then
			zigLeft = rng:NextNumber(0.25, 0.6)
			local away = threat and (position - threat.Position) or fleeDir
			away = Vector3.new(away.X, 0, away.Z)
			if away.Magnitude < 0.01 then
				away = heading
			end
			fleeDir = CFrame.Angles(0, rng:NextNumber(-0.9, 0.9), 0):VectorToWorldSpace(away.Unit) + Vector3.new(0, rng:NextNumber(-0.3, 0.15), 0)
		end
		desiredSpeed = FLEE_SPEED
		turnToward(fleeDir, FLEE_TURN, dt)
		if fleeLeft <= 0 and (not threat or threatDist >= SAFE_DISTANCE) then
			state = "wander"
			target = pickTarget()
			pauseLeft = rng:NextNumber(0.5, 1.5)
		end
	else
		if pauseLeft > 0 then
			pauseLeft -= dt
			desiredSpeed = 0.4
		else
			desiredSpeed = CRUISE_SPEED * (0.8 + 0.4 * math.sin(os.clock() * 0.7))
			local toTarget = target - position
			if toTarget.Magnitude < 1.5 then
				target = pickTarget()
				if rng:NextNumber() < 0.4 then
					pauseLeft = rng:NextNumber(0.8, 3)
				end
			else
				turnToward(toTarget, CRUISE_TURN, dt)
			end
		end
	end

	speed += (desiredSpeed - speed) * math.min(1, dt * (state == "flee" and 6 or 1.5))

	local forward = (heading * math.cos(pitch) + Vector3.new(0, math.sin(pitch), 0)).Unit
	local nextPosition = position + forward * speed * dt

	checkTimer -= dt
	if checkTimer <= 0 then
		checkTimer = 0.1
		local ahead = position + forward * math.max(1.5, speed * 0.25)
		if not isSwimmable(position) then
			local back = home - position
			heading = Vector3.new(back.X, 0, back.Z).Magnitude > 0.01 and Vector3.new(back.X, 0, back.Z).Unit or heading
			pitch = -0.4
			target = home
		elseif not isSwimmable(ahead) then
			heading = -heading
			pitch = 0
			fleeDir = heading
			zigLeft = rng:NextNumber(0.3, 0.6)
			target = pickTarget()
			speed *= 0.3
			nextPosition = position
		end
	end
	position = nextPosition

	wigglePhase += dt * (3 + speed * 1.1)
	local strength = 0.5 + math.min(speed / FLEE_SPEED, 1) * 0.7
	for _, info in ipairs(bones) do
		local angle = math.sin(wigglePhase - info.phase) * info.amount * strength
		info.bone.Transform = CFrame.fromAxisAngle(info.axis, angle)
	end

	local bob = math.sin(os.clock() * 1.3) * 0.08
	local roll = math.sin(wigglePhase) * 0.05
	body.CFrame = CFrame.lookAt(position + Vector3.new(0, bob, 0), position + bob * Vector3.yAxis + forward) * FACING * CFrame.Angles(roll, 0, 0)
end)
