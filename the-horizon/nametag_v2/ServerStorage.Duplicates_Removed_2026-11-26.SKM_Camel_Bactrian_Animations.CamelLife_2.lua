-- (keeps its drawn body on the ground once it keeps still: asleep, lying, sitting, standing - AnimalGroundContact)
local GroundContact = require(game:GetService("ReplicatedStorage"):WaitForChild("AnimalGroundContact"))
-- (shot from far away: it runs off and settles somewhere new - AnimalRelocate)
local Relocate = require(game:GetService("ReplicatedStorage"):WaitForChild("AnimalRelocate"))
local RunService = game:GetService("RunService")
local Players = game:GetService("Players")
local Lighting = game:GetService("Lighting")

local model = script.Parent
local body = model:WaitForChild("Camel_Bactrian")

local BODY_UP = 3.35
local WALK_SPEED = 3.4
local GRAZE_STEP_SPEED = 1.1
local TROT_SPEED = 8
local RUN_SPEED = 15
-- distance covered per second by each clip played at normal rate (keeps the feet from sliding)
local WALK_STRIDE = 3.7
local RUN_STRIDE = 16
local HOME_RANGE = 50
local CROUCH_SPEED = 9
local KICK_REACH = 1.7
local BITE_REACH = 1.5
local WARY_TIME = 90
-- lying down the camel way: front knees first (body tipped forward over the hind feet), then the hind legs fold
local KNEEL_PITCH = -0.45
local HIND_PIVOT = Vector3.new(0, -3.35, 2.72)
local LIE_DROP = 2.4
local KNEEL_TIME = 1.1
local FOLD_TIME = 1.5

local rng = Random.new()
local localPlayer = Players.LocalPlayer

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
	local folder = model:WaitForChild("CamelClips", 10)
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

-- the Idle clip is the camel grazing, head down in the grass
local anim = { name = "Idle", t = 0, speed = 1, prevName = nil, prevT = 0, prevSpeed = 1, fade = 1, fadeTime = 0.3 }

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
	if localPlayer then
		task.spawn(function()
			pcall(function()
				localPlayer:RequestStreamAroundAsync(start, 10)
			end)
		end)
	end
	local probe = RaycastParams.new()
	probe.FilterType = Enum.RaycastFilterType.Exclude
	probe.FilterDescendantsInstances = { model }
	-- with streaming the terrain can arrive after this script starts; wait for the ground right under the feet,
	-- not just anything below (the baseplate under the island would count and it would snap into the island)
	local deadline = os.clock() + 20
	while os.clock() < deadline do
		local hit = workspace:Raycast(start + Vector3.new(0, 5, 0), Vector3.new(0, -60, 0), probe)
		if hit and hit.Position.Y > start.Y - BODY_UP - 3 then
			break
		end
		task.wait(0.3)
	end
end

local dryParams = RaycastParams.new()
dryParams.FilterType = Enum.RaycastFilterType.Exclude
dryParams.IgnoreWater = true
dryParams.RespectCanCollide = true
local wetParams = RaycastParams.new()
wetParams.FilterType = Enum.RaycastFilterType.Exclude
wetParams.IgnoreWater = false
wetParams.RespectCanCollide = true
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
	dryParams.FilterDescendantsInstances = ignore
	wetParams.FilterDescendantsInstances = ignore
end
refreshFilter(1)

local function groundAt(x, z, fromY)
	local hit = workspace:Raycast(Vector3.new(x, fromY + 2.5, z), Vector3.new(0, -12, 0), dryParams)
	if hit then
		return hit.Position.Y, hit
	end
	return nil, nil
end

local function surfaceAt(x, z, fromY)
	local hit = workspace:Raycast(Vector3.new(x, fromY + 8, z), Vector3.new(0, -20, 0), wetParams)
	if hit and hit.Material == Enum.Material.Water then
		return hit.Position.Y
	end
	return nil
end

-- ground height, water surface (or nil) and water depth at a spot
local function sampleSpot(x, z, fromY)
	local g, hit = groundAt(x, z, fromY)
	if not g then
		return nil
	end
	local s = surfaceAt(x, z, math.max(fromY, g))
	return g, hit, s, s and math.max(0, s - g) or 0
end

local position = start - Vector3.new(0, BODY_UP, 0)
do
	local g = groundAt(start.X, start.Z, start.Y - BODY_UP)
	if g and g > start.Y - BODY_UP - 4 then
		position = Vector3.new(start.X, g, start.Z)
	end
end
local home = position

-- places to drink: the last dry spot before the water, for each direction
local drinkSpots = {}
do
	for a = 0, 23 do
		local dir = Vector3.new(math.cos(a * math.pi / 12), 0, math.sin(a * math.pi / 12))
		local lastDry = nil
		local y = home.Y
		for r = 2, 60, 2 do
			local p = home + dir * r
			local g, hit, _, depth = sampleSpot(p.X, p.Z, y + 2)
			if not g or hit.Normal.Y < 0.55 or math.abs(g - y) > 3 then
				break
			end
			if depth > 0.4 then
				if lastDry then
					table.insert(drinkSpots, { stand = lastDry, water = Vector3.new(p.X, g, p.Z) })
				end
				break
			end
			lastDry = Vector3.new(p.X, g, p.Z)
			y = g
		end
	end
end

local facing = flatOf(body.CFrame.LookVector)
local speed = 0
local state = "life"
local stateTime = 0
local clock = 0
local action = "graze"
local actionLeft = rng:NextNumber(4, 10)
local moveTarget = nil
local grazePhase = "crop"
local grazeLeft = rng:NextNumber(2, 5)
local grazeCrops = 0
local drinkSpot = nil
local curiousTarget = nil
local curiousAfter = rng:NextNumber(10, 30)
local startleCool = 0
local lastDoing = nil
local renderPos = position
local renderRot = body.CFrame.Rotation
local groundUp = Vector3.yAxis
-- pose blends
local standW, standGoal = 0, 0
local kneel, fold, lieGoal = 0, 0, 0
local riseRate = 1
local neckPitch, neckPitchGoal = 0, 0
local neckYaw, neckYawGoal = 0, 0
local chewing, chewingGoal = 0, 0
-- grazing on the move: the walking legs carry on while the neck stays down in the grass
local grazeHead = 0
local GRAZE_UPPER = { "Spine3_M", "Chest_M", "Neck_M", "Neck1_M", "Neck2_M", "joint3_M", "joint4_M", "joint7_M", "Neck3_M", "Neck4_M", "joint1_M", "joint2_M", "Head_M", "Jaw_M" }
local earsBack, earsGoal = 0, 0
local tailT, nextTail = -1, rng:NextNumber(3, 8)
local earT, earSide, nextEar = -1, 1, rng:NextNumber(2, 6)
-- trouble with players
local foeRoot = nil
local lastUntil = nil
local hits = 0
local lastHitAt = -1000
local waryOf = {}
local strikeCool = 0
-- how many times it still means to hit back before it has made its point and walks off
local strikesLeft = 0
local kick = { t = -1, side = "R", hit = false }
local biteSent = false
local fleeTarget = nil
local strikeRemote = model:WaitForChild("Strike", 10)

body.CanCollide = false
body.CanTouch = false
body.CanQuery = false

-- the skinned mesh only collides in its standing bind pose, so a box follows the animated body instead
-- (players walk into the camel instead of through it; it sinks with the body when it lies down)
local collider = Instance.new("Part")
collider.Name = "CamelCollider"
collider.Anchored = true
collider.CanCollide = true
collider.CanTouch = false
collider.CanQuery = false
collider.Transparency = 1
collider.CastShadow = false
collider.Massless = true
collider.Size = Vector3.new(2, 2.6, 6.2)
collider.CFrame = body.CFrame * CFrame.new(0, 0.75, 0.6)
collider.Parent = model

local function setState(newState)
	state = newState
	stateTime = 0
end

local function isNight()
	local h = Lighting.ClockTime
	return h >= 20 or h < 5.5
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
	return root, id, untilTime
end

local function senseThreat()
	local best = nil
	for _, player in ipairs(Players:GetPlayers()) do
		local character = player.Character
		local root = character and character:FindFirstChild("HumanoidRootPart")
		local humanoid = character and character:FindFirstChildOfClass("Humanoid")
		if root and humanoid and humanoid.Health > 0 and math.abs(root.Position.Y - position.Y) < 20 then
			local toMe = Vector3.new(position.X - root.Position.X, 0, position.Z - root.Position.Z)
			local d = toMe.Magnitude
			local vel = root.AssemblyLinearVelocity
			local flatVel = Vector3.new(vel.X, 0, vel.Z)
			local info = {
				player = player,
				character = character,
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

-- where a point is relative to the camel: x to its left/right, z behind (+) or in front (-)
local function relative(p)
	local f = facing
	local right = Vector3.new(-f.Z, 0, f.X)
	local d = Vector3.new(p.X - position.X, 0, p.Z - position.Z)
	return d:Dot(right), -d:Dot(f)
end

-- one step on land; camels keep out of the water and won't climb steep ground
local function tryStep(dir, dist)
	local wall = workspace:Raycast(position + Vector3.new(0, 1.6, 0), dir * (dist + 4.4), dryParams)
	if wall and wall.Normal.Y < 0.5 then
		return false, wall.Normal
	end
	local nextP = position + dir * dist
	local g, hit, _, depth = sampleSpot(nextP.X, nextP.Z, position.Y)
	if not g or depth > 0.6 then
		return false
	end
	if hit.Normal.Y < 0.5 and g > position.Y + 0.05 or g - position.Y > 1.5 or position.Y - g > 2.5 then
		return false
	end
	position = Vector3.new(nextP.X, math.max(g, position.Y - 0.6), nextP.Z)
	return true
end

local function moveFlat(dir, dist)
	if dist <= 1e-4 then
		return true
	end
	local ok, normal = tryStep(dir, dist)
	if ok then
		return true
	end
	if normal then
		local n = Vector3.new(normal.X, 0, normal.Z)
		if n.Magnitude > 0.01 then
			n = n.Unit
			local along = dir - n * dir:Dot(n)
			if along.Magnitude > 0.3 and tryStep(along.Unit, dist * 0.8) then
				return true
			end
		end
	end
	return false
end

local function pathClear(dir, len)
	local saved = position
	local ok = true
	for _ = 1, math.max(1, math.floor(len / 2)) do
		if not tryStep(dir, 2) then
			ok = false
			break
		end
		local g = groundAt(position.X, position.Z, position.Y)
		if g then
			position = Vector3.new(position.X, g, position.Z)
		end
	end
	position = saved
	return ok
end

local function pickLandTarget(avoidPos, minLen, maxLen, spread)
	local best, bestScore = nil, -math.huge
	for _ = 1, 10 do
		local d = rotateFlat(facing, rng:NextNumber(-(spread or 2.2), spread or 2.2))
		local len = rng:NextNumber(minLen or 4, maxLen or 12)
		if pathClear(d, len) then
			local p = position + d * len
			local score = rng:NextNumber(0, 2) - math.max(0, flatDist(p, home) - HOME_RANGE) * 0.4
			if avoidPos then
				score += math.clamp(flatDist(p, avoidPos) - flatDist(position, avoidPos), -12, 12) * 1.5
			end
			if score > bestScore then
				best, bestScore = p, score
			end
		end
	end
	return best
end

local function moveToward(target, spd, dt, turnRate)
	spd *= Relocate.limpFactor(model) -- (a leg shot: it limps - slower)
	local to = Vector3.new(target.X - position.X, 0, target.Z - position.Z)
	if to.Magnitude < 0.5 then
		speed = damp(speed, 0, 6, dt)
		return true
	end
	facing = turnToward(facing, to.Unit, (turnRate or 1.6) * dt)
	speed = damp(speed, spd, 3, dt)
	local stepLen = math.min(speed * dt, to.Magnitude)
	if math.abs(signedAngle(facing, to.Unit)) > 1 then
		-- a big animal turns on the spot more than it walks round in a circle
		stepLen *= 0.25
	end
	if not moveFlat(facing, stepLen) then
		if math.abs(signedAngle(facing, to.Unit)) > 0.4 then
			speed = damp(speed, 0, 6, dt)
			return false
		end
		return true, true
	end
	return false
end

local function upright()
	return kneel <= 0.001
end

local function startAction(name, duration)
	action = name
	actionLeft = duration
end

local function pickAction(threat)
	local night = isNight()
	local w = {
		graze = night and 0.2 or 0.37,
		chew = night and 0.15 or 0.24,
		lie = night and 0.45 or 0.14,
		look = 0.07,
		walk = night and 0.03 or 0.12,
		drink = #drinkSpots > 0 and 0.03 or 0,
	}
	-- won't settle down to lie with someone who just hit it still close by
	if threat and waryOf[threat.player] and clock < waryOf[threat.player] and threat.dist < 15 then
		w.lie = 0
	end
	local total = 0
	for _, v in pairs(w) do
		total += v
	end
	local r = rng:NextNumber() * total
	local pick = "chew"
	for _, name in ipairs({ "graze", "chew", "lie", "look", "walk", "drink" }) do
		r -= w[name]
		if r <= 0 then
			pick = name
			break
		end
	end
	lieGoal = 0
	if pick == "walk" then
		local target = pickLandTarget(nil, 6, 16)
		if target then
			moveTarget = target
			startAction("walk", 20)
			return
		end
		pick = "chew"
	end
	if pick == "drink" then
		local best, bestD = nil, math.huge
		for _, spot in ipairs(drinkSpots) do
			local d = flatDist(position, spot.stand)
			if d < bestD then
				best, bestD = spot, d
			end
		end
		if best and bestD < 45 then
			drinkSpot = best
			startAction("toDrink", 30)
			return
		end
		pick = "graze"
	end
	if pick == "graze" then
		startAction("graze", rng:NextNumber(25, 70))
		grazePhase = "crop"
		grazeLeft = rng:NextNumber(4, 8)
		grazeCrops = 0
	elseif pick == "lie" then
		-- couched: chews the cud for a long while, sometimes dozes
		startAction("lie", night and rng:NextNumber(60, 150) or rng:NextNumber(25, 70))
		lieGoal = 1
		riseRate = 1
	elseif pick == "chew" then
		-- standing, chewing the cud
		startAction("chew", rng:NextNumber(10, 30))
	else
		startAction("look", rng:NextNumber(4, 8))
	end
end

local function updateGraze(dt)
	-- tears off a mouthful, chews, takes a step on, and every few mouthfuls lifts its head to look around
	grazeLeft -= dt
	if grazePhase == "crop" then
		speed = damp(speed, 0, 6, dt)
		standGoal = 0
		chewingGoal = 0.6
		if grazeLeft <= 0 then
			grazeCrops += 1
			if grazeCrops >= rng:NextInteger(3, 5) then
				grazeCrops = 0
				grazePhase = "scan"
				grazeLeft = rng:NextNumber(2, 4)
			else
				grazePhase = "step"
				grazeLeft = rng:NextNumber(1.5, 3)
				moveTarget = position + rotateFlat(facing, rng:NextNumber(-0.5, 0.5)) * rng:NextNumber(1.2, 2.5)
			end
		end
	elseif grazePhase == "step" then
		standGoal = 0
		chewingGoal = 1
		local arrived, blocked = moveToward(moveTarget, GRAZE_STEP_SPEED, dt, 1)
		if arrived or blocked or grazeLeft <= 0 then
			grazePhase = "crop"
			grazeLeft = rng:NextNumber(4, 9)
		end
	else
		speed = damp(speed, 0, 6, dt)
		standGoal = 1
		chewingGoal = 1
		neckYawGoal = math.noise(clock * 0.4, 4.1) * 1.1
		if grazeLeft <= 0 then
			grazePhase = "crop"
			grazeLeft = rng:NextNumber(4, 9)
		end
	end
end

local function updateLife(dt, threat)
	-- an unhurried player close by is interesting: it ambles over and has a sniff
	curiousAfter -= dt
	local calmPlayer = threat
		and threat.moving < 19
		and threat.approach < 10
		and not (waryOf[threat.player] and clock < waryOf[threat.player])
	if calmPlayer and curiousAfter <= 0 and upright() and threat.dist > 6 and threat.dist < 16
		and (action == "graze" or action == "chew" or action == "look") and rng:NextNumber() < dt * 0.15 then
		curiousTarget = threat.root
		startAction("curious", 15)
	end
	-- still getting up off its knees: nothing else until it is on its feet
	if lieGoal == 0 and not upright() then
		speed = damp(speed, 0, 6, dt)
		return
	end
	actionLeft -= dt
	if action == "curious" or action == "sniff" then
		local root = curiousTarget
		if not root or not root.Parent or flatDist(position, root.Position) > 20 or not calmPlayer or (threat and threat.root ~= root) then
			curiousAfter = rng:NextNumber(40, 90)
			curiousTarget = nil
			pickAction(threat)
			return
		end
		local d = flatDist(position, root.Position)
		if action == "curious" then
			standGoal = 1
			neckPitchGoal = 0.1
			local arrived = d < 4.4
			if not arrived then
				local _, blocked = moveToward(root.Position, WALK_SPEED * 0.8, dt, 1.4)
				if blocked then
					arrived = true
				end
			end
			if arrived or actionLeft <= 0 then
				startAction("sniff", rng:NextNumber(3, 6))
			end
		else
			-- head lowered and stretched out towards them, nostrils working
			speed = damp(speed, 0, 6, dt)
			facing = turnToward(facing, flatOf(root.Position - position), 1.5 * dt)
			standGoal = 1
			local headHeight = root.Position.Y + 1.2 - (position.Y + 5)
			neckPitchGoal = math.clamp(headHeight * 0.25, -0.5, 0.15) + math.sin(clock * 5) * 0.03
			local x = relative(root.Position)
			neckYawGoal = math.clamp(-x * 0.2, -0.6, 0.6)
			if actionLeft <= 0 then
				curiousAfter = rng:NextNumber(40, 90)
				curiousTarget = nil
				pickAction(threat)
			end
		end
		return
	end
	if action == "walkOff" then
		standGoal = 0
		earsGoal = 1
		local arrived, blocked = moveToward(moveTarget, WALK_SPEED * 1.3, dt, 2)
		if arrived or blocked or actionLeft <= 0 then
			earsGoal = 0
			startAction("look", rng:NextNumber(3, 6))
		end
		return
	end
	if action == "startle" then
		-- shies away a few steps, head high, then settles
		standGoal = 1
		neckPitchGoal = 0.35
		local arrived, blocked = moveToward(moveTarget, 5, dt, 2.5)
		if arrived or blocked or actionLeft <= 0 then
			startAction("look", rng:NextNumber(3, 6))
		end
		return
	end
	if action == "walk" then
		standGoal = 0
		local arrived, blocked = moveToward(moveTarget, WALK_SPEED, dt)
		if arrived or blocked or actionLeft <= 0 then
			pickAction(threat)
		end
		return
	end
	if action == "toDrink" then
		standGoal = 0
		local arrived, blocked = moveToward(drinkSpot.stand, WALK_SPEED, dt)
		if arrived or blocked or actionLeft <= 0 then
			startAction("drink", rng:NextNumber(8, 15))
		end
		return
	end
	if action == "drink" then
		-- faces the water and drinks, head down at the edge
		speed = damp(speed, 0, 6, dt)
		facing = turnToward(facing, flatOf(drinkSpot.water - position), 1.5 * dt)
		standGoal = 0
		chewingGoal = 0.4
		if actionLeft <= 0 then
			pickAction(threat)
		end
		return
	end
	speed = damp(speed, 0, 6, dt)
	if action == "graze" then
		updateGraze(dt)
	elseif action == "lie" then
		standGoal = 1
		-- chewing the cud lying down; now and then the head sinks and it dozes
		local dozing = math.noise(clock * 0.05, 9.1) > 0.3
		chewingGoal = dozing and 0 or 1
		neckPitchGoal = dozing and -0.35 or 0
		neckYawGoal = dozing and 0 or math.noise(clock * 0.2, 1.3) * 0.5
	elseif action == "chew" then
		standGoal = 1
		chewingGoal = 1
		neckYawGoal = math.noise(clock * 0.15, 2.7) * 0.5
	elseif action == "look" then
		standGoal = 1
		neckPitchGoal = 0.15
		neckYawGoal = math.noise(clock * 0.5, 3.3) * 1.2
	end
	if actionLeft <= 0 then
		pickAction(threat)
	end
end

local function startKick(side)
	kick.t = 0
	kick.side = side
	kick.hit = false
	strikeCool = rng:NextNumber(1.2, 2)
end

local function startBite()
	biteSent = false
	playClip("Attack", 1.1, 0.12, 0)
	strikeCool = rng:NextNumber(1.5, 2.5)
end

local function hitsCharacter(worldPos, character, reach)
	local best = math.huge
	for _, part in ipairs(character:GetChildren()) do
		if part:IsA("BasePart") and part.Name ~= "HumanoidRootPart" then
			local rel = part.CFrame:PointToObjectSpace(worldPos)
			local half = part.Size / 2
			local c = Vector3.new(math.clamp(rel.X, -half.X, half.X), math.clamp(rel.Y, -half.Y, half.Y), math.clamp(rel.Z, -half.Z, half.Z))
			best = math.min(best, (rel - c).Magnitude)
		end
	end
	return best < reach
end

-- kicks and bites run through here in any state (a fleeing camel still lashes out at whoever is behind it)
local function updateStrike(dt, threat)
	if kick.t >= 0 then
		kick.t += dt
		if not kick.hit and kick.t > 0.34 and kick.t < 0.62 and threat and threat.player == localPlayer then
			local hoof = allBones["Toes1_" .. kick.side]
			if hoof and hitsCharacter(hoof.TransformedWorldCFrame.Position, threat.character, KICK_REACH) then
				kick.hit = true
				if strikeRemote then
					strikeRemote:FireServer("kick")
				end
				-- the kick sends them flying a little
				local humanoid = threat.character:FindFirstChildOfClass("Humanoid")
				if humanoid then
					humanoid:ChangeState(Enum.HumanoidStateType.Jumping)
				end
				local push = flatOf(threat.root.Position - hoof.TransformedWorldCFrame.Position)
				threat.root.AssemblyLinearVelocity = push * 42 + Vector3.new(0, 26, 0)
			end
		end
		if kick.t > 1 then
			kick.t = -1
		end
		return true
	end
	if anim.name == "Attack" then
		local t = anim.t
		if t > 0.55 and t < 1.0 and threat and threat.dist > 3.6 then
			-- lunges into the bite
			moveFlat(facing, math.min(threat.dist - 3.6, 3 * dt))
		end
		if not biteSent and threat and threat.player == localPlayer and t > 0.75 and t < 1.15 then
			local jaw = allBones.Jaw_M
			if jaw and hitsCharacter(jaw.TransformedWorldCFrame.Position, threat.character, BITE_REACH) then
				biteSent = true
				if strikeRemote then
					strikeRemote:FireServer("bite")
				end
			end
		end
		if t >= clips.Attack.length - 0.05 then
			playClip("Idle", 1, 0.3)
		end
		return true
	end
	return false
end

-- decides how to hit back at the player right now; returns true if it struck
local function strikeAt(root, kickOnly)
	if strikeCool > 0 or not upright() then
		return false
	end
	local x, z = relative(root.Position)
	local d = flatDist(position, root.Position)
	if z > 1 and d < (kickOnly and 4.5 or 7) and math.abs(x) < 3.2 then
		-- behind it: a hind leg lashes out backwards
		startKick(x < 0 and "L" or "R")
		return true
	end
	if not kickOnly and z < 0 and d < 5.8 and math.abs(signedAngle(facing, flatOf(root.Position - position))) < 0.6 then
		startBite()
		return true
	end
	return false
end

local function startAngry(root)
	foeRoot = root
	setState("angry")
	action = "fight"
	strikesLeft = 2 + math.min(hits, 3)
	lieGoal = 0
	riseRate = 2.2
end

local function startFlee(root)
	foeRoot = root
	setState("flee")
	action = "run"
	lieGoal = 0
	riseRate = 2.2
	fleeTarget = nil
end

local function calmDown(threat)
	setState("life")
	foeRoot = nil
	earsGoal = 0
	pickAction(threat)
end

local function updateAngry(dt, threat, provoked)
	-- ears flat, head stretched out, goes for whoever hit it
	earsGoal = 1
	standGoal = 1
	neckPitchGoal = -0.1
	local root = foeRoot
	if not provoked or not root or not root.Parent then
		calmDown(threat)
		return
	end
	if not upright() then
		speed = 0
		return
	end
	local d = flatDist(position, root.Position)
	if d > 30 then
		calmDown(threat)
		return
	end
	local x, z = relative(root.Position)
	if strikesLeft <= 0 then
		-- made its point: stalks off, ears still back
		local target = pickLandTarget(root.Position, 8, 14, 2.8)
		setState("life")
		foeRoot = nil
		if target then
			moveTarget = target
			startAction("walkOff", 10)
		else
			startAction("look", 4)
		end
		return
	end
	if strikeAt(root) then
		strikesLeft -= 1
		speed = 0
		return
	end
	if z > 1 and d < 7 then
		-- they're behind it and the leg isn't ready yet: shifts its weight, keeps them in view
		speed = damp(speed, 0, 6, dt)
		neckYawGoal = math.clamp(math.atan2(-x, -z), -1.2, 1.2) * 0.8
		return
	end
	-- turns to face them and closes in: trots if they're far, walks if close
	local to = flatOf(root.Position - position)
	if d > 4.2 then
		moveToward(root.Position, d > 10 and TROT_SPEED or WALK_SPEED, dt, 2.2)
	else
		speed = damp(speed, 0, 6, dt)
		facing = turnToward(facing, to, 2.2 * dt)
	end
end

local function updateFlee(dt, threat, provoked)
	local root = foeRoot
	if not root or not root.Parent then
		calmDown(threat)
		return
	end
	earsGoal = 0.6
	standGoal = 1
	neckPitchGoal = 0.3
	if not upright() then
		speed = 0
		return
	end
	local d = flatDist(position, root.Position)
	-- someone right on its heels while it runs gets the odd kick
	if stateTime > 1.5 and strikeAt(root, true) then
		strikeCool = rng:NextNumber(3, 5)
		return
	end
	if d < 14 or (fleeTarget and flatDist(position, fleeTarget) > 1.5) then
		if not fleeTarget or flatDist(position, fleeTarget) < 1.5 or d < 6 and stateTime % 2 < dt then
			fleeTarget = pickLandTarget(root.Position, 14, 26, 2.8)
		end
		if fleeTarget then
			local _, blocked = moveToward(fleeTarget, RUN_SPEED, dt, 3)
			if blocked then
				fleeTarget = nil
			end
		end
		return
	end
	-- far enough: stops and watches them, keeping its distance
	fleeTarget = nil
	speed = damp(speed, 0, 4, dt)
	facing = turnToward(facing, flatOf(root.Position - position), 1.2 * dt)
	if not provoked and (d > 18 or (d > 12 and stateTime > 30 and (not threat or threat.approach < 2))) then
		calmDown(threat)
	end
end

-- ============================================================================================
-- SOUNDS AND SAND (2026-11-20). Sounds made with ElevenLabs (files in "Sounds/Camel": groan_2, groan_3, grunt_1, angry_2,
-- snort_3, step_3, run_2, kneel_2, chew_3), uploaded as Roblox audio ("rbxassetid://0" = a sound that is skipped). start = where the sound really
-- begins in its file (s), vol = loudness (the files differ a lot), range = how far it carries (studs)
-- ============================================================================================
-- start / stop: the part of the file that is the sound (s); hit: where the impact is (footsteps); the kneel file holds
-- two thuds (front knees at 0.95, hind end at 2.81) - each is played on its own, right as it happens
local SOUNDS = {
	groan = { { id = "rbxassetid://120033995385986", start = 0.55, stop = 5.3, vol = 1.0 }, { id = "rbxassetid://115900239531990", start = 0.2, stop = 5.55, vol = 1.1 } },
	grunt = { { id = "rbxassetid://95971605344980", start = 0.24, stop = 2.8, vol = 2.6 } },
	angry = { { id = "rbxassetid://101896517999697", start = 0.09, stop = 4.4, vol = 1.0 } },
	snort = { { id = "rbxassetid://110875196557858", start = 0.5, stop = 0.75, vol = 1.4 } },
	step = { { id = "rbxassetid://138601326472680", start = 0.84, stop = 1.25, vol = 1.1 } },
	run = { { id = "rbxassetid://95239786878658", start = 0.57, stop = 1.6, vol = 3.5 } },
	kneelFront = { { id = "rbxassetid://129185297678014", start = 0.9, stop = 1.7, vol = 6 } },
	kneelHind = { { id = "rbxassetid://129185297678014", start = 2.76, stop = 3.15, vol = 6 } },
	chew = { { id = "rbxassetid://132697567215960", start = 0.42, stop = 3.2, vol = 1.2 } },
	-- (hit: a cry of pain)
	hurt = { { id = "rbxassetid://115312287965980", start = 0.35, stop = 2.8, vol = 1.8 } },
}
-- the voice: one call at a time (a stronger one cuts in: angry > snort > groan / grunt), and a breath between calls
local VOICE_PRIO = { hurt = 4, angry = 3, snort = 2, groan = 1, grunt = 1 }
local VOICE_GAP = 1.2
-- (the user: they carried too far - each is silent beyond its range)
local SOUND_RANGE = { groan = 50, grunt = 35, angry = 65, snort = 35, step = 20, run = 32, kneelFront = 25, kneelHind = 25, chew = 12, hurt = 55 }
-- sand: puffs where a running foot lands (left behind as it runs on), and soft ones as it kneels / lies / gets up
local SAND_COLOR = Color3.fromRGB(196, 172, 124)
local SAND_RUN = 8
local SAND_WALK = 3
local SAND_KNEEL = 7
local FX_RANGE = 160

local fxRoot = Instance.new("Attachment")
fxRoot.Name = "CamelFX"
fxRoot.Parent = workspace.Terrain
local sandEmitter = Instance.new("ParticleEmitter")
sandEmitter.Name = "Sand"
sandEmitter.Texture = "rbxasset://textures/particles/smoke_main.dds"
sandEmitter.Enabled = false
sandEmitter.Rate = 0
sandEmitter.LightEmission = 0
sandEmitter.LightInfluence = 1
sandEmitter.Drag = 2.2
sandEmitter.Acceleration = Vector3.new(0, -5, 0)
sandEmitter.Rotation = NumberRange.new(0, 360)
sandEmitter.RotSpeed = NumberRange.new(-40, 40)
sandEmitter.EmissionDirection = Enum.NormalId.Top
sandEmitter.Parent = fxRoot

local function sandColorAt(hit)
	if not hit then
		return SAND_COLOR, 1
	end
	local c, k = SAND_COLOR, 1
	if hit.Instance:IsA("Terrain") then
		local ok, mc = pcall(function()
			return workspace.Terrain:GetMaterialColor(hit.Material)
		end)
		if ok and mc then
			c = mc:Lerp(SAND_COLOR, 0.45)
		end
		local m = hit.Material
		if m == Enum.Material.Grass or m == Enum.Material.LeafyGrass then
			-- (on grass only a little dust comes up)
			k = 0.5
		elseif m == Enum.Material.Water then
			k = 0
		end
	else
		c = hit.Instance.Color:Lerp(SAND_COLOR, 0.45)
	end
	-- (a shade darker than the ground itself, so it shows against it)
	return Color3.new(c.R * 0.86, c.G * 0.83, c.B * 0.78), k
end
-- a puff of sand at a point: count particles, thrown up (and back, along back) at speed
local function sandPuff(at, count, speed, size, back, spread, life)
	local cam = workspace.CurrentCamera
	if not cam or (cam.CFrame.Position - at).Magnitude > FX_RANGE then
		return
	end
	local _, hit = groundAt(at.X, at.Z, at.Y + 1)
	local color, k = sandColorAt(hit)
	local n = math.floor(count * k + 0.5)
	if n <= 0 then
		return
	end
	local dir = Vector3.yAxis
	if back then
		dir = (Vector3.yAxis * 0.75 + back * 0.65).Unit
	end
	fxRoot.WorldCFrame = CFrame.lookAt(at, at + dir) * CFrame.Angles(-math.pi / 2, 0, 0)
	sandEmitter.Color = ColorSequence.new(color)
	sandEmitter.Speed = NumberRange.new(speed * 0.6, speed)
	sandEmitter.SpreadAngle = Vector2.new(spread or 35, spread or 35)
	sandEmitter.Lifetime = NumberRange.new(life or 0.7, (life or 0.7) * 1.7)
	sandEmitter.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, size * 0.4), NumberSequenceKeypoint.new(1, size) })
	sandEmitter.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.3), NumberSequenceKeypoint.new(0.6, 0.62), NumberSequenceKeypoint.new(1, 1) })
	sandEmitter:Emit(n)
end

-- sounds: a 3D sound at a point (or on the body), a little variation in pitch each time
local voiceAtt = Instance.new("Attachment")
voiceAtt.Name = "Voice"
voiceAtt.Parent = body
do
	local head = allBones.Head_M
	if head then
		voiceAtt.WorldPosition = head.WorldPosition
	end
end
-- every sound is a few ready-made Sound objects on the camel, loaded at the start and reused: they play on the exact
-- frame they're asked for, from the right point in the file (a new Sound isn't loaded yet when it's made - it plays late
-- or from the start of its file)
local POOL_SIZE = { step = 4, run = 4 }
local pool = {}
do
	local preload = {}
	for kind, takes in pairs(SOUNDS) do
		pool[kind] = {}
		local range = SOUND_RANGE[kind] or 60
		for ti, e in ipairs(takes) do
			if e.id and e.id ~= "rbxassetid://0" then
				for _ = 1, POOL_SIZE[kind] or 2 do
					local att = Instance.new("Attachment")
					att.Name = "Sound_" .. kind
					att.Parent = body
					local snd = Instance.new("Sound")
					snd.SoundId = e.id
					snd.RollOffMode = Enum.RollOffMode.LinearSquare
					snd.RollOffMinDistance = math.min(8, range * 0.2)
					snd.RollOffMaxDistance = range
					snd.Parent = att
					table.insert(pool[kind], { snd = snd, att = att, e = e, busyUntil = 0 })
					table.insert(preload, snd)
				end
			end
		end
	end
	task.spawn(function()
		pcall(function()
			game:GetService("ContentProvider"):PreloadAsync(preload)
		end)
	end)
end
local voice = { snd = nil, kind = nil, untilT = 0 }
local function playSound(kind, at, volMul)
	local list = pool[kind]
	if not list or #list == 0 then
		return
	end
	local cam = workspace.CurrentCamera
	local where = at or voiceAtt.WorldPosition
	local range = SOUND_RANGE[kind] or 80
	if cam and (cam.CFrame.Position - where).Magnitude > range then
		return
	end
	-- (the voice: one call at a time - a stronger one cuts in)
	local prio = VOICE_PRIO[kind]
	if prio and clock < voice.untilT + VOICE_GAP then
		if voice.snd and prio > (VOICE_PRIO[voice.kind] or 0) then
			-- (the call it cuts in over fades out quickly under it - never a hard stop)
			game:GetService("TweenService"):Create(voice.snd, TweenInfo.new(0.2, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Volume = 0 }):Play()
		else
			if prio >= 2 then
				voice.pending = { kind = kind, vol = volMul, expire = clock + 4 }
			end
			return
		end
	end
	-- (a free one - a random take; all busy: the one that finishes first)
	local free = {}
	for _, p in ipairs(list) do
		if clock >= p.busyUntil and p.snd.IsLoaded then
			table.insert(free, p)
		end
	end
	local p = free[rng:NextInteger(1, math.max(1, #free))]
	if not p then
		return
	end
	local e = p.e
	local snd = p.snd
	p.att.WorldPosition = where
	snd.Volume = (e.vol or 1) * (volMul or 1) * 0.5
	snd.PlaybackSpeed = rng:NextNumber(0.94, 1.06)
	local length = ((e.stop or 8) - (e.start or 0)) / snd.PlaybackSpeed
	p.busyUntil = clock + length
	p.token = (p.token or 0) + 1
	local token = p.token
	snd.TimePosition = e.start or 0
	snd:Play()
	if prio then
		voice.snd, voice.kind, voice.untilT = snd, kind, clock + length
	end
	-- (cut at the end of the sound - nothing trailing after it)
	-- (a short fade at the end of the sound - no hard cut)
	local fadeT = math.min(0.35, length * 0.3)
	task.delay(length - fadeT, function()
		if p.token == token then
			game:GetService("TweenService"):Create(snd, TweenInfo.new(fadeT, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { Volume = 0 }):Play()
		end
	end)
	task.delay(length, function()
		if p.token == token then
			snd:Stop()
		end
	end)
end

-- the feet: each one's height in the body's frame; touching down = a footfall (a step sound; running, a kick of sand)
local feet = {}
for _, n in ipairs({ "Fingers3_L", "Fingers3_R", "Toes3_L", "Toes3_R" }) do
	if allBones[n] then
		table.insert(feet, { bone = allBones[n], base = nil, prev = nil, up = true })
	end
end
local fxNextVocal = rng:NextNumber(8, 20)
local fxNextChew = rng:NextNumber(3, 8)
local fxPrev = { state = state, action = action, kneel = 0, fold = 0, anim = "Idle", kick = -1 }

local function updateFeet(dt)
	local cam = workspace.CurrentCamera
	if not cam or (cam.CFrame.Position - body.Position).Magnitude > FX_RANGE then
		return
	end
	local moving = speed > 0.8 and kneel <= 0.001
	for _, ft in ipairs(feet) do
		local wp = ft.bone.TransformedWorldCFrame.Position
		local y = body.CFrame:PointToObjectSpace(wp).Y
		ft.base = ft.base and math.min(ft.base + dt * 0.3, y) or y
		local low = y < ft.base + 0.12
		if moving and low and ft.up then
			ft.up = false
			local quiet = clock - (fxPrev.stepAt or -1) < 0.09
			fxPrev.stepAt = clock
			if quiet then
				-- (two feet landing together: one sound)
			elseif speed > 7 then
				playSound("run", wp, 0.7 + math.min(0.6, (speed - 7) / 12))
			else
				playSound("step", wp, 0.5 + speed * 0.12)
			end
			if speed > 7 then
				-- (left behind: thrown up and back as the foot pushes off)
				sandPuff(wp, SAND_RUN, 7 + speed * 0.2, 3.4, -facing, 40, 0.9)
			elseif speed > 1.5 then
				-- (walking: a little puff off each hoof)
				sandPuff(wp, SAND_WALK, 2.6, 2.2, -facing, 50, 0.75)
			end
		elseif y > ft.base + 0.3 then
			ft.up = true
		end
	end
end

local function updateSoundsAndSand(dt)
	updateFeet(dt)
	-- (a call that had to wait: now, once the voice is free)
	local pend = voice.pending
	if pend and clock >= voice.untilT + 0.25 then
		voice.pending = nil
		if clock < pend.expire then
			playSound(pend.kind, nil, pend.vol)
		end
	end
	local night = isNight()
	-- what just changed
	if state ~= fxPrev.state then
		if state == "angry" then
			playSound("angry")
		elseif state == "flee" then
			playSound("snort")
		end
	end
	if action ~= fxPrev.action then
		if action == "startle" then
			playSound("snort", nil, 0.9)
		elseif action == "sniff" then
			playSound("snort", nil, 0.45)
		end
	end
	if anim.name == "Attack" and fxPrev.anim ~= "Attack" and rng:NextNumber() < 0.7 then
		playSound("angry", nil, 0.8)
	end
	if kick.t >= 0 and fxPrev.kick < 0 then
		playSound("grunt", nil, 1.2)
	end
	-- lying down: a groan as it starts, the knees thud into the sand (a soft puff), then the hind end settles (another)
	if kneel > 0.02 and fxPrev.kneel <= 0.02 and lieGoal > 0 and rng:NextNumber() < 0.7 then
		playSound("groan")
	end
	local front = body.CFrame:PointToWorldSpace(Vector3.new(0, -BODY_UP + 0.2, -0.6))
	local hind = body.CFrame:PointToWorldSpace(Vector3.new(0, -BODY_UP + 0.2, 2.4))
	if kneel >= 0.97 and fxPrev.kneel < 0.97 and lieGoal > 0 then
		playSound("kneelFront", front)
		sandPuff(front, SAND_KNEEL, 3, 3.2, nil, 80, 1.1)
	end
	if fold >= 0.97 and fxPrev.fold < 0.97 then
		playSound("kneelHind", hind, 0.9)
		sandPuff(hind, SAND_KNEEL, 2.5, 3.4, nil, 85, 1.2)
	end
	-- getting up: hind end first (a grunt, a little sand), then the front
	if fold <= 0.92 and fxPrev.fold > 0.92 and lieGoal == 0 then
		-- (the effort of heaving the hind end up)
		if rng:NextNumber() < 0.6 then
			playSound(rng:NextNumber() < 0.6 and "grunt" or "groan", nil, 0.8)
		end
	end
	if fold <= 0.4 and fxPrev.fold > 0.4 then
		sandPuff(hind, math.ceil(SAND_KNEEL * 0.6), 2.5, 2.8, nil, 80, 1)
	end
	if kneel <= 0.1 and fxPrev.kneel > 0.1 and lieGoal == 0 then
		-- (up on its front feet: they come down on the sand)
		playSound("step", front, 1.1)
		sandPuff(front, math.ceil(SAND_KNEEL * 0.5), 2.5, 2.6, nil, 80, 0.9)
	end
	-- now and then a groan or a grunt (less at night); chewing the cud audibly up close
	fxNextVocal -= dt * (night and 0.5 or 1)
	if fxNextVocal <= 0 and clock >= voice.untilT + VOICE_GAP then
		fxNextVocal = rng:NextNumber(16, 42)
		if state == "life" then
			if action == "lie" then
				playSound(rng:NextNumber() < 0.6 and "groan" or "grunt", nil, 0.8)
			elseif rng:NextNumber() < 0.75 then
				playSound(rng:NextNumber() < 0.7 and "grunt" or "groan", nil, 0.75)
			end
		end
	end
	if chewing > 0.6 then
		fxNextChew -= dt
		if fxNextChew <= 0 and clock >= voice.untilT then
			fxNextChew = rng:NextNumber(6, 12)
			playSound("chew", allBones.Jaw_M and allBones.Jaw_M.TransformedWorldCFrame.Position or nil, 0.8)
		end
	end
	fxPrev.state, fxPrev.action, fxPrev.kneel, fxPrev.fold, fxPrev.anim, fxPrev.kick = state, action, kneel, fold, anim.name, kick.t
end

RunService.PreRender:Connect(function(dt)
	dt = math.min(dt, 0.1)
	clock += dt
	stateTime += dt
	refreshFilter(dt)

	neckPitchGoal, neckYawGoal = 0, 0
	chewingGoal = 0
	strikeCool = math.max(0, strikeCool - dt)
	startleCool = math.max(0, startleCool - dt)
	local threat = senseThreat()
	local provokedRoot, provokerId, untilTime = readProvoked()

	-- (an arrow landed near it, or one of its herd was shot from far off: it bolts, then lives at the new spot)
	do
		local spookSpot, _, spookFrom = Relocate.claim(model, position)
		if spookSpot and state ~= "angry" then
			home = spookSpot
			if state ~= "flee" then
				startFlee({ Position = spookFrom, Parent = workspace })
			end
		end
	end

	-- a new hit: it either turns on the player or bolts (the more it's hit, the more likely it fights)
	if provokedRoot and untilTime ~= lastUntil then
		lastUntil = untilTime
		-- (hurt: a cry of pain, dust knocked off its coat)
		playSound("hurt")
		sandPuff(body.Position + Vector3.new(0, 0.8, 0), 5, 4, 2.2, nil, 120, 0.6)
		if clock - lastHitAt > 60 then
			hits = 0
		end
		hits += 1
		lastHitAt = clock
		local attacker = Players:GetPlayerByUserId(provokerId)
		if attacker then
			waryOf[attacker] = clock + WARY_TIME
		end
		-- (shot from far off: no fight - it bolts, and its home moves to a new place away from the shooter, where it settles)
		local relocSpot = state ~= "angry" and Relocate.isFar(position, provokedRoot.Position)
			and Relocate.pickSpot(position, provokedRoot.Position, Random.new(math.floor(untilTime * 1000) % 2147483647))
		if relocSpot then
			home = relocSpot
			startFlee(provokedRoot)
		elseif state == "angry" then
			foeRoot = provokedRoot
		elseif rng:NextNumber() < 0.5 + 0.15 * (hits - 1) or flatDist(position, provokedRoot.Position) < 3 then
			startAngry(provokedRoot)
		else
			startFlee(provokedRoot)
		end
	end

	-- a player sprinting right past or rushing at it makes it shy away a few steps (it doesn't panic)
	if state == "life" and threat and startleCool <= 0 and upright() and action ~= "startle"
		and ((threat.moving > 19 and threat.dist < 6) or (threat.approach > 14 and threat.dist < 5)) then
		local target = pickLandTarget(threat.root.Position, 4, 7, 2.8)
		if target then
			moveTarget = target
			startAction("startle", 4)
			lieGoal = 0
			startleCool = 6
		end
	end

	local striking = updateStrike(dt, threat)
	if not striking then
		if state == "life" then
			updateLife(dt, threat)
		elseif state == "angry" then
			updateAngry(dt, threat, provokedRoot ~= nil)
		elseif state == "flee" then
			updateFlee(dt, threat, provokedRoot ~= nil)
		end
	else
		speed = damp(speed, 0, 6, dt)
		earsGoal = 1
		if kick.t >= 0 and threat then
			-- looks back over its shoulder at the target
			local x, z = relative(threat.root.Position)
			neckYawGoal = math.clamp(math.atan2(-x, -z), -1.3, 1.3) * 0.7
		end
	end

	-- height: walking on the ground
	local g, hit = groundAt(position.X, position.Z, position.Y)
	-- a sudden drop of several studs means the ground there isn't loaded (streaming), not a real hole
	if g and position.Y - g < 4 then
		position = Vector3.new(position.X, damp(position.Y, g, 12, dt), position.Z)
		local n = hit.Normal.Y > 0.6 and hit.Normal or Vector3.yAxis
		groundUp = groundUp:Lerp(Vector3.yAxis:Lerp(n, 0.6), math.min(1, dt * 4)).Unit
	end

	-- lying down: front knees first, then the hind end; getting up: hind end first, then the front
	if lieGoal > 0 then
		if kneel < 1 then
			kneel = math.min(1, kneel + dt / KNEEL_TIME)
		else
			fold = math.min(1, fold + dt / FOLD_TIME)
		end
	else
		if fold > 0 then
			fold = math.max(0, fold - dt * riseRate / FOLD_TIME)
		else
			kneel = math.max(0, kneel - dt * riseRate / KNEEL_TIME)
		end
	end
	if kneel > 0 then
		standGoal = 1
	end

	-- clips: walking/running when moving, the bite, otherwise the grazing clip (head lifted by the stand blend)
	if anim.name ~= "Attack" then
		if speed > 0.25 and upright() then
			if speed > 7 then
				if anim.name ~= "Run" then
					playClip("Run", 1, 0.25)
				end
				anim.speed = math.clamp(speed / RUN_STRIDE, 0.5, 1.4)
			else
				if anim.name ~= "Walk" then
					playClip("Walk", 1, 0.35)
				end
				anim.speed = math.clamp(speed / WALK_STRIDE, 0.3, 2)
			end
			if action ~= "graze" then
				standGoal = 0
			end
		elseif anim.name ~= "Idle" then
			playClip("Idle", 1, 0.45)
		end
	else
		standGoal = 0
	end
	if kick.t >= 0 then
		standGoal = 1
	end

	standW = damp(standW, standGoal, 3, dt)
	chewing = damp(chewing, chewingGoal, 4, dt)
	earsBack = damp(earsBack, earsGoal, 6, dt)
	neckPitch = damp(neckPitch, neckPitchGoal, 3, dt)
	neckYaw = damp(neckYaw, neckYawGoal, 2.5, dt)

	-- tail swishes and ear flicks now and then
	nextTail -= dt
	if nextTail <= 0 then
		nextTail = rng:NextNumber(3, 9)
		tailT = 0
	end
	if tailT >= 0 then
		tailT += dt
		if tailT > 1.6 then
			tailT = -1
		end
	end
	nextEar -= dt
	if nextEar <= 0 then
		nextEar = rng:NextNumber(2, 7)
		earT = 0
		earSide = rng:NextNumber() < 0.5 and 1 or -1
	end
	if earT >= 0 then
		earT += dt
		if earT > 0.35 then
			earT = -1
		end
	end

	local pose = clipPose(dt)
	grazeHead = damp(grazeHead, (state == "life" and action == "graze" and grazePhase == "step") and 1 or 0, 4, dt)
	if grazeHead > 0.01 and clips.Idle then
		local grazing = {}
		sampleClip(clips.Idle, clock, grazing, 1)
		for _, name in ipairs(GRAZE_UPPER) do
			local cf = grazing[name]
			if cf then
				pose[name] = (pose[name] or CFrame.new()):Lerp(cf, grazeHead)
			end
		end
	end
	if standW > 0.01 then
		-- standing at rest: back toward the bind pose (legs square, neck up)
		local identity = CFrame.new()
		for name in pairs(allBones) do
			local cf = pose[name]
			if cf then
				pose[name] = cf:Lerp(identity, standW)
			end
		end
	end
	local function add(name, cf)
		if allBones[name] then
			pose[name] = (pose[name] or CFrame.new()) * cf
		end
	end
	local function rot(name, axis, angle)
		local r = rig[name]
		if r and math.abs(angle) > 1e-4 then
			add(name, CFrame.fromAxisAngle(r[axis], angle))
		end
	end
	local function both(name, axis, angle)
		rot(name .. "_L", axis, angle)
		rot(name .. "_R", axis, angle)
	end

	local sk, sf = smooth(kneel), smooth(fold)
	if sk > 0.001 then
		-- front legs: kneeling on the knees with the lower legs folded back, then settling into the couched pose
		both("Shoulder", "side", (1.1 + (0.1 - 1.1) * sf) * sk)
		both("Elbow", "side", (0.6 + (1 - 0.6) * sf) * sk)
		both("Wrist", "side", (-2.8 + (-2.6 + 2.8) * sf) * sk)
	end
	if sf > 0.001 then
		-- hind legs folded under
		both("Hip", "side", 0.45 * sf)
		both("Knee", "side", -1 * sf)
		both("Ankle", "side", 1.6 * sf)
	end
	if kick.t >= 0 then
		-- wind up (leg drawn in), lash out backwards, hold, put it back down
		local t = kick.t
		local hip, knee, ankle
		if t < 0.3 then
			local k = smooth(t / 0.3)
			hip, knee, ankle = 0.6 * k, -0.6 * k, 0
		elseif t < 0.42 then
			local k = smooth((t - 0.3) / 0.12)
			hip, knee, ankle = 0.6 + (-1.4 - 0.6) * k, -0.6 + (1.2 + 0.6) * k, -1.2 * k
		elseif t < 0.55 then
			hip, knee, ankle = -1.4, 1.2, -1.2
		else
			local k = 1 - smooth((t - 0.55) / 0.45)
			hip, knee, ankle = -1.4 * k, 1.2 * k, -1.2 * k
		end
		rot("Hip_" .. kick.side, "side", hip)
		rot("Knee_" .. kick.side, "side", knee)
		rot("Ankle_" .. kick.side, "side", ankle)
	end
	if chewing > 0.01 then
		-- chewing the cud: the jaw grinds side to side
		rot("Jaw_M", "up", math.sin(clock * 7) * 0.09 * chewing)
		rot("Jaw_M", "side", (-0.03 - 0.03 * math.sin(clock * 14)) * chewing)
	end
	if math.abs(neckPitch) > 0.002 or math.abs(neckYaw) > 0.002 then
		rot("Neck_M", "side", neckPitch * 0.7)
		rot("Head_M", "side", -neckPitch * 0.5)
		rot("Neck_M", "up", neckYaw * 0.35)
		rot("Neck2_M", "up", neckYaw * 0.3)
		rot("Neck4_M", "up", neckYaw * 0.35)
	end
	if earsBack > 0.01 then
		-- ears pinned back flat: annoyed
		both("Ear", "side", 0.9 * earsBack)
	end
	if earT >= 0 then
		rot(earSide > 0 and "Ear_L" or "Ear_R", "fwd", math.sin(earT / 0.35 * math.pi) * 0.5 * earSide)
	end
	if tailT >= 0 then
		local swing = math.sin(tailT / 1.6 * math.pi * 4) * math.sin(tailT / 1.6 * math.pi)
		rot("Tail0_M", "up", swing * 0.45)
		rot("Tail2_M", "up", swing * 0.25)
	end
	for name, bone in pairs(allBones) do
		bone.Transform = pose[name] or CFrame.new()
	end

	local up = groundUp
	local f = facing - up * facing:Dot(up)
	f = f.Magnitude > 0.01 and f.Unit or facing
	local right = f:Cross(up)
	local targetRot = CFrame.fromMatrix(Vector3.zero, right, up, -f)
	renderRot = renderRot:Lerp(targetRot, 1 - math.exp(-6 * dt))
	renderPos = renderPos:Lerp(position, 1 - math.exp(-16 * dt))
	local pitch = KNEEL_PITCH * sk * (1 - sf)
	local stance = CFrame.new(0, -LIE_DROP * sf, 0) * CFrame.new(HIND_PIVOT) * CFrame.Angles(pitch, 0, 0) * CFrame.new(-HIND_PIVOT)
	body.CFrame = (CFrame.new(renderPos) * renderRot * CFrame.new(0, BODY_UP, 0) * stance) + Vector3.yAxis * GroundContact.offset(model)
	collider.CFrame = body.CFrame * CFrame.new(0, 0.75, 0.6)
	updateSoundsAndSand(dt)

	local doing = state .. ":" .. (kick.t >= 0 and "kick" or anim.name == "Attack" and "bite" or action)
	if doing ~= lastDoing then
		lastDoing = doing
		model:SetAttribute("Doing", doing)
	end
end)
