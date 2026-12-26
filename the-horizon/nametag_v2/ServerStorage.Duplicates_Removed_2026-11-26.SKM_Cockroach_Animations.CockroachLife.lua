-- (keeps its drawn body on the ground once it keeps still: asleep, lying, sitting, standing - AnimalGroundContact)
local GroundContact = require(game:GetService("ReplicatedStorage"):WaitForChild("AnimalGroundContact"))
-- (leg shot: it limps; an arrow landing near it: it runs off and settles somewhere new - AnimalRelocate)
local Relocate = require(game:GetService("ReplicatedStorage"):WaitForChild("AnimalRelocate"))
local RunService = game:GetService("RunService")
local Players = game:GetService("Players")
local Lighting = game:GetService("Lighting")

local model = script.Parent
local body = model:WaitForChild("Cockroach")
local terrain = workspace.Terrain

local FOOT_UP = 0.128
local HOME_RANGE_NIGHT = 22
local HOME_RANGE_DAY = 9
local WALK_SPEED = 2.4
local DART_SPEED = 7
local FLEE_SPEED = 15
local WALK_STRIDE = 0.7
local RUN_STRIDE = 1.3
local MAX_LEG_RATE = 6
local CROUCH_SPEED = 9
local SAFE_DIST = 13
local HIDE_MIN, HIDE_MAX = 5, 12
local FREEZE_MIN, FREEZE_MAX = 1.5, 3.5
local WARY_TIME = 30
local WARY_SCALE = 1.3

local rng = Random.new()

local function isWater(p)
	local corner = Vector3.new(math.floor(p.X / 4) * 4, math.floor(p.Y / 4) * 4, math.floor(p.Z / 4) * 4)
	local materials = terrain:ReadVoxels(Region3.new(corner, corner + Vector3.new(4, 4, 4)), 4)
	return materials[1][1][1] == Enum.Material.Water
end

local function damp(current, goal, sharpness, dt)
	return current + (goal - current) * (1 - math.exp(-sharpness * dt))
end

local function smooth(x)
	x = math.clamp(x, 0, 1)
	return x * x * (3 - 2 * x)
end

local function flatOf(v)
	local flat = Vector3.new(v.X, 0, v.Z)
	return flat.Magnitude > 0.001 and flat.Unit or Vector3.new(0, 0, -1)
end

local function flatDist(a, b)
	return Vector3.new(a.X - b.X, 0, a.Z - b.Z).Magnitude
end

local function signedAngle(from, to)
	return math.atan2(from:Cross(to).Y, from:Dot(to))
end

local function turnToward(current, desired, maxAngle)
	local angle = signedAngle(current, desired)
	return CFrame.Angles(0, math.clamp(angle, -maxAngle, maxAngle), 0):VectorToWorldSpace(current)
end

local function rotateFlat(v, angle)
	return CFrame.Angles(0, angle, 0):VectorToWorldSpace(v)
end

local allBones = {}
for _, bone in ipairs(body:GetDescendants()) do
	if bone:IsA("Bone") then
		allBones[bone.Name] = bone
	end
end

local rig = {}
for name, bone in pairs(allBones) do
	local rest = body.CFrame:ToObjectSpace(bone.WorldCFrame)
	rig[name] = {
		side = rest:VectorToObjectSpace(Vector3.xAxis),
		up = rest:VectorToObjectSpace(Vector3.yAxis),
		fwd = rest:VectorToObjectSpace(Vector3.zAxis),
	}
end

local clips = {}
do
	local folder = model:WaitForChild("RoachClips", 10)
	if folder then
		for _, ms in ipairs(folder:GetChildren()) do
			if ms:IsA("ModuleScript") then
				local ok, clip = pcall(require, ms)
				if ok and clip then
					local frames = {}
					for boneName, nums in pairs(clip.data) do
						local list = {}
						for i = 1, #nums, 7 do
							table.insert(list, CFrame.new(nums[i], nums[i + 1], nums[i + 2], nums[i + 3], nums[i + 4], nums[i + 5], nums[i + 6]))
						end
						frames[boneName] = list
					end
					clips[ms.Name] = { length = clip.length, loop = clip.loop, count = clip.frames, frames = frames }
				end
			end
		end
	end
end
local hasClips = clips.Idle ~= nil and clips.Walk ~= nil and clips.Run ~= nil

local function sampleClip(clip, t, out, weight)
	local length = clip.length
	if clip.loop then
		t = t % length
	else
		t = math.clamp(t, 0, length)
	end
	local f = (t / length) * (clip.count - 1)
	local i0 = math.floor(f)
	local k = f - i0
	for boneName, list in pairs(clip.frames) do
		local cf
		if #list == 1 then
			cf = list[1]
		else
			local a = list[math.clamp(i0 + 1, 1, #list)]
			local b = list[math.clamp(i0 + 2, 1, #list)]
			cf = a:Lerp(b, k)
		end
		if weight >= 1 or not out[boneName] then
			out[boneName] = cf
		else
			out[boneName] = out[boneName]:Lerp(cf, weight)
		end
	end
end

local anim = { name = "Idle", t = 0, speed = 1, prevName = nil, prevT = 0, prevSpeed = 1, fade = 1, fadeTime = 0.2 }

local function playClip(name, speed, fadeTime, startT)
	if not clips[name] then
		return
	end
	if anim.name == name and not startT then
		anim.speed = speed
		return
	end
	anim.prevName, anim.prevT, anim.prevSpeed = anim.name, anim.t, anim.speed
	anim.name, anim.t, anim.speed = name, startT or 0, speed
	anim.fade, anim.fadeTime = 0, math.max(fadeTime, 0.01)
end

local function clipPose(dt)
	anim.t += dt * anim.speed
	anim.prevT += dt * anim.prevSpeed
	anim.fade = math.min(1, anim.fade + dt / anim.fadeTime)
	local out = {}
	if not hasClips then
		return out
	end
	if anim.fade < 1 and anim.prevName and clips[anim.prevName] then
		sampleClip(clips[anim.prevName], anim.prevT, out, 1)
		sampleClip(clips[anim.name], anim.t, out, smooth(anim.fade))
	else
		sampleClip(clips[anim.name], anim.t, out, 1)
	end
	return out
end

local start = body.Position

do
	local player = Players.LocalPlayer
	if player then
		task.spawn(function()
			pcall(function()
				player:RequestStreamAroundAsync(start, 10)
			end)
		end)
	end
	local probe = RaycastParams.new()
	probe.FilterType = Enum.RaycastFilterType.Exclude
	probe.FilterDescendantsInstances = { model }
	-- with streaming the terrain can arrive after this script starts; wait for the ground right under the body,
	-- not just anything below (the baseplate under the island would count and the animal would map an empty world)
	local deadline = os.clock() + 20
	while os.clock() < deadline do
		local hit = workspace:Raycast(start + Vector3.new(0, 5, 0), Vector3.new(0, -60, 0), probe)
		if hit and hit.Position.Y > start.Y - 8 then
			break
		end
		task.wait(0.3)
	end
end

local solidParams = RaycastParams.new()
solidParams.FilterType = Enum.RaycastFilterType.Exclude
solidParams.IgnoreWater = true
solidParams.RespectCanCollide = true
local filterAge = 1

local function refreshFilter(dt)
	filterAge += dt
	if filterAge < 1 then
		return
	end
	filterAge = 0
	local ignore = { model }
	for _, player in ipairs(Players:GetPlayers()) do
		if player.Character then
			table.insert(ignore, player.Character)
		end
	end
	solidParams.FilterDescendantsInstances = ignore
end
refreshFilter(1)

local function groundAt(x, z, fromY)
	local hit = workspace:Raycast(Vector3.new(x, fromY + 0.8, z), Vector3.new(0, -2.5, 0), solidParams)
	if hit then
		return hit.Position.Y, hit
	end
	return nil, nil
end

local function standable(x, z, fromY)
	local g, hit = groundAt(x, z, fromY)
	if not g or hit.Normal.Y < 0.6 or math.abs(g - fromY) > 0.6 then
		return false
	end
	if isWater(Vector3.new(x, g + 0.15, z)) then
		return false
	end
	return true, g, hit
end

local COVER_DIRS = {}
for i = 0, 7 do
	local a = i * math.pi / 4
	table.insert(COVER_DIRS, Vector3.new(math.cos(a), 0, math.sin(a)))
end

-- Roaches are thigmotactic (they like a wall or edge against their body) and avoid light: a spot with walls
-- around it, or something over it (under a log, rock or plank), counts as shelter.
local function coverScore(p)
	local n = 0
	local origin = p + Vector3.new(0, 0.15, 0)
	for _, d in ipairs(COVER_DIRS) do
		local hit = workspace:Raycast(origin, d * 1.6, solidParams)
		if hit and hit.Normal.Y < 0.6 then
			n += 1
		end
	end
	if workspace:Raycast(origin, Vector3.new(0, 3, 0), solidParams) then
		n += 3
	end
	return n
end

local localPlayer = Players.LocalPlayer
local position = start - Vector3.new(0, FOOT_UP, 0)
local groundNormal = Vector3.yAxis
do
	local g, hit = groundAt(start.X, start.Z, start.Y)
	if g then
		position = Vector3.new(start.X, g, start.Z)
		groundNormal = hit.Normal
	end
end
local home = position
local facing = flatOf(body.CFrame.LookVector)
local heading = facing
local speed = 0
local state = "forage"
local stateTime = 0
local stateLeft = 0
local clock = 0
local action = "pause"
local actionLeft = rng:NextNumber(0.5, 2)
local moveTarget = nil
local moveSpeed = WALK_SPEED
local fleeDir = facing
local fleeTurnIn = 0
local threatRoot = nil
local waryUntil = -1000
local freezeLeft = 0
local freezeCooldown = 0
local isNight = false
local nightCheck = 0
local lastDoing = nil
local renderPos = position
local renderRot = body.CFrame.Rotation
local headPitch, headPitchGoal = 0, 0
local headYaw, headYawGoal = 0, 0
local groomSide = 1
local groomLift, groomLiftGoal = 0, 0
local antMode = "rest"
local antTarget = nil

local antennae = {
	{ base = "joint1_L", tip = "joint2_L", side = 1, yaw = 0.2, pitch = 0, yawGoal = 0.2, pitchGoal = 0, nextPick = 0 },
	{ base = "joint1_R", tip = "joint2_R", side = -1, yaw = -0.2, pitch = 0, yawGoal = -0.2, pitchGoal = 0, nextPick = 0 },
}

local function setState(newState, duration)
	state = newState
	stateTime = 0
	stateLeft = duration or 0
end

local function homeRange()
	return isNight and HOME_RANGE_NIGHT or HOME_RANGE_DAY
end

local function readProvoked()
	local id = model:GetAttribute("AttackTarget")
	local untilTime = model:GetAttribute("AttackUntil")
	if typeof(id) ~= "number" or typeof(untilTime) ~= "number" or workspace:GetServerTimeNow() >= untilTime then
		return nil
	end
	local attacker = Players:GetPlayerByUserId(id)
	local character = attacker and attacker.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if not root or not humanoid or humanoid.Health <= 0 then
		return nil
	end
	return root
end

local function senseThreat()
	local best = nil
	for _, player in ipairs(Players:GetPlayers()) do
		local character = player.Character
		local root = character and character:FindFirstChild("HumanoidRootPart")
		local humanoid = character and character:FindFirstChildOfClass("Humanoid")
		if root and humanoid and humanoid.Health > 0 and math.abs(root.Position.Y - position.Y) < 10 then
			local toMe = Vector3.new(position.X - root.Position.X, 0, position.Z - root.Position.Z)
			local d = toMe.Magnitude
			local vel = root.AssemblyLinearVelocity
			local flatVel = Vector3.new(vel.X, 0, vel.Z)
			local info = {
				root = root,
				dist = d,
				approach = d > 0.01 and flatVel:Dot(toMe.Unit) or 0,
				moving = flatVel.Magnitude,
				crouch = humanoid.WalkSpeed <= CROUCH_SPEED and flatVel.Magnitude < 10,
			}
			if not best or d < best.dist then
				best = info
			end
		end
	end
	return best
end

-- Roaches feel the air pushed ahead of a moving animal (wind hairs on the cerci) and floor vibration,
-- so movement matters far more than distance. A still player is mostly ignored unless almost touching.
local function threatLevel(threat)
	if not threat then
		return 0
	end
	local wary = clock < waryUntil and WARY_SCALE or 1
	local d = threat.dist
	if d < 1.6 then
		return 2
	end
	if threat.crouch then
		if threat.moving > 1 and d < 3 * wary then
			return 2
		end
		if threat.approach > 2 and d < 4.5 * wary then
			return 2
		end
		if (threat.moving > 1 and d < 5 * wary) or d < 2.5 then
			return 1
		end
		return 0
	end
	if threat.moving > 2 and d < 5.5 * wary then
		return 2
	end
	if threat.approach > 4 and d < 9 * wary then
		return 2
	end
	if threat.moving > 19 and d < 11 * wary then
		return 2
	end
	if (threat.moving > 2 and d < 10 * wary) or d < 4 then
		return 1
	end
	return 0
end

local function tryStep(dir, dist)
	local wall = workspace:Raycast(position + Vector3.new(0, 0.12, 0), dir * (dist + 0.45), solidParams)
	if wall and wall.Normal.Y < 0.6 then
		return false, wall.Normal
	end
	local nextP = position + dir * dist
	local ok, g, hit = standable(nextP.X, nextP.Z, position.Y)
	if not ok then
		return false, nil
	end
	position = Vector3.new(nextP.X, g, nextP.Z)
	groundNormal = groundNormal:Lerp(hit.Normal, 0.3).Unit
	return true
end

-- Steps forward; if a wall is in the way the roach slides along it (antennal wall following)
-- and the new direction is returned so the caller can keep running along the wall.
local function moveFlat(dir, dist)
	dist *= Relocate.limpFactor(model) -- (a leg shot: it limps - slower)
	if dist <= 1e-4 then
		return true, dir
	end
	local ok, normal = tryStep(dir, dist)
	if ok then
		return true, dir
	end
	if normal then
		local n = Vector3.new(normal.X, 0, normal.Z)
		if n.Magnitude > 0.01 then
			n = n.Unit
			local along = dir - n * dir:Dot(n)
			if along.Magnitude > 0.15 then
				along = along.Unit
				if tryStep(along, dist * 0.9) then
					-- keep the body against the wall, not inside it
					local side = workspace:Raycast(position + Vector3.new(0, 0.12, 0), -n * 0.6, solidParams)
					if side and side.Normal.Y < 0.6 then
						local gap = (position - side.Position):Dot(n)
						if gap < 0.36 then
							local pushed = position + n * (0.36 - gap)
							local ok2, g2 = standable(pushed.X, pushed.Z, position.Y)
							if ok2 then
								position = Vector3.new(pushed.X, g2, pushed.Z)
							end
						end
					end
					return true, along
				end
			end
		end
	end
	return false, dir
end

local function pathClear(dir, len)
	local y = position.Y
	for k = 1, math.max(1, math.floor(len / 0.6)) do
		local p = position + dir * (k * 0.6)
		local ok, g = standable(p.X, p.Z, y)
		if not ok then
			return false
		end
		y = g
	end
	local wall = workspace:Raycast(position + Vector3.new(0, 0.12, 0), dir * (len + 0.45), solidParams)
	return not (wall and wall.Normal.Y < 0.6)
end

local function legRate(clipName, groundSpeed)
	if clipName == "Run" then
		return math.clamp(groundSpeed / RUN_STRIDE, 1, MAX_LEG_RATE)
	end
	return math.clamp(groundSpeed / WALK_STRIDE, 0.6, MAX_LEG_RATE)
end

local function pickWalkTarget(avoidPos)
	local range = homeRange()
	local best, bestScore = nil, -math.huge
	for _ = 1, 8 do
		local d
		if flatDist(position, home) > range * 0.75 then
			d = rotateFlat(flatOf(home - position), rng:NextNumber(-0.9, 0.9))
		else
			d = rotateFlat(facing, rng:NextNumber(-2.2, 2.2))
		end
		local len = rng:NextNumber(1, isNight and 5 or 4)
		if pathClear(d, len) then
			local p = position + d * len
			local score = coverScore(p) * (isNight and 0.35 or 0.8) + rng:NextNumber(0, 1.5) - math.max(0, flatDist(p, home) - range) * 0.4
			if avoidPos then
				score += math.clamp(flatDist(p, avoidPos) - flatDist(position, avoidPos), -3, 3)
			end
			if score > bestScore then
				best, bestScore = p, score
			end
		end
	end
	return best
end

local function startMove(dart, avoidPos)
	local target = pickWalkTarget(avoidPos)
	if not target then
		return false
	end
	action = dart and "dart" or "walk"
	moveTarget = target
	moveSpeed = dart and DART_SPEED or WALK_SPEED * rng:NextNumber(0.8, 1.2)
	heading = flatOf(target - position)
	actionLeft = dart and rng:NextNumber(0.25, 0.7) or rng:NextNumber(0.8, 3)
	playClip(dart and "Run" or "Walk", 1, 0.06)
	return true
end

local function pickAction()
	local r = rng:NextNumber()
	local walkW, dartW, pauseW, feedW, groomW
	if isNight then
		walkW, dartW, pauseW, feedW, groomW = 0.38, 0.14, 0.22, 0.16, 0.06
	else
		walkW, dartW, pauseW, feedW, groomW = 0.36, 0.1, 0.24, 0.12, 0.1
	end
	if r < walkW + dartW then
		if startMove(r < dartW) then
			return
		end
		r = walkW + dartW
	end
	r -= walkW + dartW
	if r < pauseW then
		action = "pause"
		actionLeft = rng:NextNumber(0.4, isNight and 2.2 or 3.5)
		playClip("Idle", 0, 0.08)
	elseif r < pauseW + feedW then
		action = "feed"
		actionLeft = rng:NextNumber(2, 6)
		playClip("Idle", rng:NextNumber(0.8, 1.2), 0.2)
	elseif r < pauseW + feedW + groomW then
		action = "groom"
		groomSide = rng:NextNumber() < 0.5 and 1 or -1
		actionLeft = rng:NextNumber(2, 4.5)
		playClip("Idle", 0, 0.2)
	else
		action = "rest"
		actionLeft = rng:NextNumber(3, isNight and 6 or 9)

		playClip("Idle", 0, 0.3)
	end
end

local function startForage()
	setState("forage")
	action = "pause"
	actionLeft = rng:NextNumber(0.3, 1.2)
	playClip("Idle", 0, 0.15)
end

-- Escape direction: mostly away from the threat but at one of several angles, picked partly at random,
-- so the run is hard to predict (real roaches use a set of preferred escape angles).
local function pickEscape(threatPos)
	local away = flatOf(position - threatPos)
	local best, bestScore = nil, -math.huge
	for _, deg in ipairs({ 0, 30, -30, 60, -60, 90, -90, 120, -120 }) do
		local d = rotateFlat(away, math.rad(deg))
		if pathClear(d, 2.4) then
			local score = d:Dot(away) * 2 + coverScore(position + d * 4) * 0.5 + rng:NextNumber(0, 1.6)
			if score > bestScore then
				best, bestScore = d, score
			end
		end
	end
	return best or rotateFlat(away, rng:NextNumber(-1, 1))
end

local function startFlee(root)
	threatRoot = root
	fleeDir = pickEscape(root.Position)
	fleeTurnIn = rng:NextNumber(0.5, 1)
	waryUntil = clock + WARY_TIME
	setState("flee")
	action = "run"
	playClip("Run", MAX_LEG_RATE, 0.04)
end

body.CanCollide = false
body.CanTouch = false
body.CanQuery = false
startForage()

local function updateForage(dt, threat, level)
	freezeCooldown -= dt
	if level == 1 and freezeCooldown <= 0 and action ~= "freeze" then
		action = "freeze"
		freezeLeft = rng:NextNumber(FREEZE_MIN, FREEZE_MAX)
		speed = 0
		playClip("Idle", 0, 0.05)
	end
	if action == "freeze" then
		speed = 0
		antMode = "alert"
		antTarget = threat and threat.root.Position or nil
		freezeLeft -= dt
		if level == 0 or freezeLeft <= 0 then
			-- done listening: carry on, but drift away from the player rather than toward it
			freezeCooldown = rng:NextNumber(4, 8)
			if not startMove(false, threat and threat.root.Position) then
				startForage()
			end
		end
		return
	end
	actionLeft -= dt
	if action == "walk" or action == "dart" then
		antMode = "explore"
		local to = moveTarget and Vector3.new(moveTarget.X - position.X, 0, moveTarget.Z - position.Z) or Vector3.zero
		if to.Magnitude < 0.2 then
			actionLeft = 0
		else
			heading = turnToward(heading, to.Unit, 2.5 * dt)
			heading = rotateFlat(heading, math.noise(clock * 0.9, 3.1) * 2.2 * dt)
			facing = turnToward(facing, heading, 12 * dt)
			speed = damp(speed, moveSpeed, action == "dart" and 25 or 12, dt)
			local stepLen = math.min(speed * dt, to.Magnitude)
			if math.abs(signedAngle(facing, heading)) > 0.7 then
				stepLen *= 0.3
			end
			local ok, dir = moveFlat(facing, stepLen)
			if ok then
				if dir ~= facing then
					heading = dir
					facing = turnToward(facing, dir, 12 * dt)
				end
			else
				actionLeft = 0
			end
		end
		if hasClips then
			anim.speed = legRate(anim.name, math.max(speed, 0.6))
		end
		if actionLeft <= 0 then
			-- roaches stop dead between bursts
			speed = 0
			action = "pause"
			actionLeft = rng:NextNumber(0.3, isNight and 1.5 or 2.5)
			playClip("Idle", 0, 0.06)
		end

	else
		speed = damp(speed, 0, 25, dt)
		if action == "feed" then
			antMode = "explore"
			headPitchGoal = -0.22 + math.sin(clock * 9) * 0.07
			headYawGoal = math.sin(clock * 1.7) * 0.15
		elseif action == "groom" then
			antMode = "groom"
			headPitchGoal = -0.3
			headYawGoal = groomSide * 0.25
			groomLiftGoal = 1
		elseif action == "rest" then
			antMode = "rest"
		else
			antMode = "explore"
		end
	end
	if actionLeft <= 0 then
		pickAction()
	end
end

local function updateFlee(dt, threat)
	antMode = "run"
	local threatPos = threatRoot and threatRoot.Parent and threatRoot.Position or (position - fleeDir * 10)
	fleeTurnIn -= dt
	if fleeTurnIn <= 0 then
		fleeTurnIn = rng:NextNumber(0.4, 0.9)
		local away = flatOf(position - threatPos)
		local newDir = pickEscape(threatPos)
		if newDir:Dot(away) > -0.2 then
			fleeDir = fleeDir:Lerp(newDir, 0.6).Unit
		end
	end
	local angle = math.abs(signedAngle(facing, fleeDir))
	facing = turnToward(facing, fleeDir, 22 * dt)
	if angle > 0.9 then
		-- the escape starts with a fast turn on the spot, then the sprint
		speed = damp(speed, 2, 20, dt)
	else
		speed = damp(speed, FLEE_SPEED, 18, dt)
	end
	local ok, dir = moveFlat(facing, speed * dt)
	if ok then
		if dir ~= facing then
			fleeDir = dir
			facing = turnToward(facing, dir, 22 * dt)
		end
	else
		fleeDir = pickEscape(threatPos)
		speed *= 0.4
	end
	if hasClips then
		anim.speed = legRate("Run", speed)
	end
	local far = flatDist(position, threatPos)
	local wary = clock < waryUntil and WARY_SCALE or 1
	local sheltered = far > 6 and coverScore(position) >= 3
	if (far > SAFE_DIST * wary and stateTime > 0.8) or (sheltered and stateTime > 0.6) or stateTime > 5 then
		speed = 0
		setState("hide", rng:NextNumber(HIDE_MIN, HIDE_MAX))
		action = "hide"
		playClip("Idle", 0, 0.05)

	end
end

local function updateHide(dt, threat)
	speed = damp(speed, 0, 25, dt)
	if threat and threat.dist < 12 then
		antMode = "alert"
		antTarget = threat.root.Position
		if threat.moving > 2 and threat.dist < 8 then
			stateLeft = math.max(stateLeft, 3)
		end
	else
		antMode = "rest"
	end
	stateLeft -= dt
	if stateLeft <= 0 then
		startForage()
	end
end

local function updateAntennae(dt)
	local threatAngle = nil
	if antTarget then
		threatAngle = signedAngle(facing, flatOf(antTarget - position))
	end
	for _, a in ipairs(antennae) do
		a.nextPick -= dt
		local rate = 4
		if antMode == "alert" and threatAngle then
			if a.nextPick <= 0 then
				a.nextPick = rng:NextNumber(0.15, 0.45)
				a.yawGoal = math.clamp(threatAngle, -1, 1) + a.side * rng:NextNumber(0.05, 0.3)
				a.pitchGoal = rng:NextNumber(0.05, 0.3)
			end
			rate = 12
		elseif antMode == "run" then
			a.yawGoal = a.side * 0.12
			a.pitchGoal = 0.05
			rate = 16
		elseif antMode == "groom" and a.side == groomSide then
			a.yawGoal = -a.side * 0.5
			a.pitchGoal = -0.85 + math.sin(clock * 7) * 0.08
			rate = 6
		elseif antMode == "explore" then
			if a.nextPick <= 0 then
				a.nextPick = rng:NextNumber(0.15, 0.6)
				a.yawGoal = a.side * rng:NextNumber(-0.25, 0.8)
				a.pitchGoal = rng:NextNumber(-0.45, 0.3)
			end
			rate = 10
		else
			if a.nextPick <= 0 then
				a.nextPick = rng:NextNumber(0.8, 2.5)
				a.yawGoal = a.side * rng:NextNumber(0, 0.5)
				a.pitchGoal = rng:NextNumber(-0.2, 0.2)
			end
			rate = 4
		end
		a.yaw = damp(a.yaw, a.yawGoal, rate, dt)
		a.pitch = damp(a.pitch, a.pitchGoal, rate, dt)
	end
end

RunService.PreRender:Connect(function(dt)
	dt = math.min(dt, 0.1)
	clock += dt
	stateTime += dt
	refreshFilter(dt)

	nightCheck -= dt
	if nightCheck <= 0 then
		nightCheck = 5
		local ct = Lighting.ClockTime
		isNight = ct < 6.3 or ct > 18.2
	end

	headPitchGoal, headYawGoal = 0, 0
	groomLiftGoal = 0
	antTarget = nil
	local threat = senseThreat()
	local level = threatLevel(threat)
	local provokedRoot = readProvoked()
	-- (an arrow landed near it, or one of its kind nearby was shot from far off: it runs, then lives at the new spot)
	local spookSpot, _, spookFrom = Relocate.claim(model, position)
	if spookSpot then
		home = spookSpot
		if state ~= "flee" then
			startFlee({ Position = spookFrom, Parent = workspace })
		end
	end

	if state ~= "flee" then
		if provokedRoot then
			startFlee(provokedRoot)
		elseif level >= 2 and not (state == "hide" and stateTime < 0.5 and threat.dist > 1.6) then
			startFlee(threat.root)
		end
	end

	if state == "flee" then
		updateFlee(dt, threat)
	elseif state == "hide" then
		updateHide(dt, threat)
	else
		updateForage(dt, threat, level)
	end

	local g, hit = groundAt(position.X, position.Z, position.Y + 0.2)
	if g then
		position = Vector3.new(position.X, damp(position.Y, g, 25, dt), position.Z)
		groundNormal = groundNormal:Lerp(hit.Normal, math.min(1, dt * 10)).Unit
	end

	headPitch = damp(headPitch, headPitchGoal, 10, dt)
	headYaw = damp(headYaw, headYawGoal, 8, dt)
	groomLift = damp(groomLift, groomLiftGoal, 6, dt)
	updateAntennae(dt)

	local pose = clipPose(dt)
	local function add(name, cf)
		if allBones[name] then
			pose[name] = (pose[name] or CFrame.new()) * cf
		end
	end
	local headRig = rig.HeadEnd_M
	if headRig and (math.abs(headPitch) > 0.002 or math.abs(headYaw) > 0.002) then
		add("HeadEnd_M", CFrame.fromAxisAngle(headRig.up, headYaw) * CFrame.fromAxisAngle(headRig.side, headPitch))
	end
	for _, a in ipairs(antennae) do
		local r1, r2 = rig[a.base], rig[a.tip]
		if r1 then
			add(a.base, CFrame.fromAxisAngle(r1.up, a.yaw) * CFrame.fromAxisAngle(r1.side, a.pitch))
		end
		if r2 then
			local flutter = antMode == "run" and 0 or math.sin(clock * 13 + a.side) * 0.04
			add(a.tip, CFrame.fromAxisAngle(r2.side, a.pitch * 0.35 + flutter) * CFrame.fromAxisAngle(r2.up, a.yaw * 0.25))
		end
	end
	if groomLift > 0.01 then
		-- front leg lifted up to the head to draw the antenna through the mouthparts
		local legName = groomSide == 1 and "Leg03_L" or "Leg03_R"
		local r = rig[legName]
		if r then
			local stroke = 0.85 + math.sin(clock * 6) * 0.15
			add(legName, CFrame.fromAxisAngle(r.fwd, groomSide * 0.9 * groomLift * stroke) * CFrame.fromAxisAngle(r.up, -groomSide * 0.5 * groomLift))
		end
	end
	for name, bone in pairs(allBones) do
		bone.Transform = pose[name] or CFrame.new()
	end

	local up = groundNormal.Y > 0.6 and groundNormal.Unit or Vector3.yAxis
	local f = facing - up * facing:Dot(up)
	f = f.Magnitude > 0.01 and f.Unit or facing
	local right = f:Cross(up)
	local targetRot = CFrame.fromMatrix(Vector3.zero, right, up, -f)
	renderRot = renderRot:Lerp(targetRot, 1 - math.exp(-28 * dt))
	renderPos = renderPos:Lerp(position, 1 - math.exp(-40 * dt))
	body.CFrame = (CFrame.new(renderPos) * renderRot * CFrame.new(0, FOOT_UP, 0)) + Vector3.yAxis * GroundContact.offset(model)

	local doing = state .. ":" .. action
	if doing ~= lastDoing then
		lastDoing = doing
		model:SetAttribute("Doing", doing)
	end
end)
