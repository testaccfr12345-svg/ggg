-- (keeps its drawn body on the ground once it keeps still: asleep, lying, sitting, standing - AnimalGroundContact)
local GroundContact = require(game:GetService("ReplicatedStorage"):WaitForChild("AnimalGroundContact"))
-- (leg shot: it limps; an arrow landing near it: it runs off and settles somewhere new - AnimalRelocate)
local Relocate = require(game:GetService("ReplicatedStorage"):WaitForChild("AnimalRelocate"))
local RunService = game:GetService("RunService")
local Players = game:GetService("Players")
local Debris = game:GetService("Debris")

local model = script.Parent
local body = model:WaitForChild("Croc")
local terrain = workspace.Terrain

local BODY_UP = 0.94
local SNOUT_LEN = 7.3
local LURK_DEPTH = 0.3
local CRUISE_DEPTH = 1.6
local STALK_DEPTH = 2.1
local HIDE_DEPTH = 3
local PURSUE_DEPTH = 1
local FLOOR_CLEAR = 1
local CRUISE_SPEED = 8
local STALK_SPEED = 6
local PURSUE_SPEED = 28
local LUNGE_SPEED = 36
local WALK_SPEED = 2.2
local RUSH_SPEED = 11
local CHARGE_SPEED = 16
local WANDER_RADIUS = 35
local DEFAULT_TERRITORY = 120
local STALK_RANGE = 40
local SWIMMER_RANGE = 35
local NEAR_WATER = 8
local AMBUSH_GAP = 4.5
local LUNGE_RANGE = 8
local LUNGE_ANGLE = math.rad(60)
local LUNGE_LAND_MAX = 5
local PURSUE_CHANCE = 0.75
local HUNT_COOLDOWN = 1.2
local NOTICE_RANGE = 22
local THREAT_RANGE = 14
local CHARGE_RANGE = 9
local SNAP_RANGE = 4.5
local CROUCH_SPEED = 9
local CROUCH_NOTICE_RANGE = 10
local CROUCH_THREAT_RANGE = 7
local CROUCH_CHARGE_RANGE = 5
local SHORE_LURK_CHANCE = 0.6
local BITE_GAP = 0.9
local HEAD_POINTS = {
	Vector3.new(0, -0.06, -4.96),
	Vector3.new(0, -0.42, -5.53),
	Vector3.new(0, 0.26, -5.81),
	Vector3.new(0, 0.1, -6.6),
	Vector3.new(0, 0.09, -7.34),
}
local NECK_CHAIN = {
	{ Vector3.new(0, 0.38, -3.83), 0.5 },
	{ Vector3.new(0, 0.21, -4.33), 0.3 },
	{ Vector3.new(0, 0.23, -4.88), 0.2 },
}
local BITE_KNOCK = 8
local REST_MIN, REST_MAX = 6.5, 9
local LAND_TIME_MIN, LAND_TIME_MAX = 60, 160
local SWIM_TIME_MIN, SWIM_TIME_MAX = 20, 35
local HAULOUT_CHANCE = 0.3
local NECK_PIVOT = 3.83
local SWIPE_SIDE = 4.2
local SWIPE_SLIDE = 9
local SWIPE_FEET_MAX = 2.2
local HUNT_MARGIN = 60
local WATER_LUNGE_SPEED = 42
local DEBUG_STRIKES = false

local rng = Random.new()

-- ============================================================================================
-- SOUNDS (2026-11-21, made with ElevenLabs - files in "Sounds/Croc"; ids are the uploaded Roblox audio,
-- "rbxassetid://0" = not uploaded yet: skipped). start / stop = the part of the file that is the sound (measured),
-- vol = loudness (vol * 0.5 is used), rate = played faster / slower. The hiss of the threat display, a deep bellow now
-- and then basking / lurking, a growl as it strikes, the jaws' clap on the bite, the burst out of the water, the death
-- roll's thrashing, the splash going into the water, a hissing growl when hit.
-- ============================================================================================
local CROC_SOUNDS = {
	hiss = { { id = "rbxassetid://75059061327643", start = 0.24, stop = 1.1, vol = 2.4 }, { id = "rbxassetid://114987692637297", start = 0.18, stop = 1, vol = 6 } },
	bellow = { { id = "rbxassetid://75059061327643", start = 0.24, stop = 1.56, vol = 2.4 }, { id = "rbxassetid://114987692637297", start = 0.14, stop = 1.62, vol = 6 } },
	growl = { { id = "rbxassetid://75059061327643", start = 0.3, stop = 0.78, vol = 2.6, rate = 1.1 }, { id = "rbxassetid://114987692637297", start = 0.2, stop = 0.68, vol = 6.4, rate = 1.1 } },
	jaws = {  },
	burst = { { id = "rbxassetid://111067710199419", start = 0, stop = 1.2, vol = 3 } },
	thrash = { { id = "rbxassetid://111067710199419", start = 0, stop = 1.7, vol = 3 } },
	slide = { { id = "rbxassetid://87546944217669", start = 0.02, stop = 0.94, vol = 4 } },
	hurt = { { id = "rbxassetid://114987692637297", start = 0.2, stop = 0.9, vol = 7, rate = 0.95 }, { id = "rbxassetid://75059061327643", start = 0.3, stop = 0.95, vol = 2.6, rate = 0.95 } },
}
-- how far each carries (studs): the bellow a long way
local CROC_SOUND_RANGE = { hiss = 60, bellow = 220, growl = 60, jaws = 50, burst = 80, thrash = 80, slide = 50, hurt = 90 }
-- the voice: one at a time (hurt > growl > hiss > bellow); the jaws and the water go alongside
local CROC_VOICE = { hurt = 4, growl = 3, hiss = 2, bellow = 1 }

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
	}
end

local clips = {}
do
	local ok, data = pcall(function()
		return require(model:WaitForChild("CrocClips", 10))
	end)
	if ok and data then
		for clipName, clip in pairs(data.clips) do
			local frames = {}
			for boneName, nums in pairs(clip.data) do
				local list = {}
				for i = 1, #nums, 7 do
					table.insert(list, CFrame.new(nums[i], nums[i + 1], nums[i + 2], nums[i + 3], nums[i + 4], nums[i + 5], nums[i + 6]))
				end
				if clip.loop and #list > 3 then
					local n = #list
					local m = math.max(2, math.floor(n * 0.25))
					local first = list[1]
					for i = n - m + 1, n do
						local w = (i - (n - m)) / m
						list[i] = list[i]:Lerp(first, w * w * (3 - 2 * w))
					end
				end
				frames[boneName] = list
			end
			clips[clipName] = { length = clip.length, loop = clip.loop, count = clip.frames, frames = frames }
		end
	end
end
local hasClips = clips.Idle ~= nil and clips.Walk ~= nil and clips.Swim ~= nil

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
	probe.IgnoreWater = false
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
refreshFilter(0)

local function surfaceAt(x, z, fromY)
	local top = math.floor(fromY / 4) * 4 + 8
	for y = top, top - 64, -4 do
		local materials, occupancy = terrain:ReadVoxels(Region3.new(Vector3.new(math.floor(x / 4) * 4, y, math.floor(z / 4) * 4), Vector3.new(math.floor(x / 4) * 4 + 4, y + 4, math.floor(z / 4) * 4 + 4)), 4)
		if materials[1][1][1] == Enum.Material.Water and occupancy[1][1][1] > 0.5 then
			return y + 4 * occupancy[1][1][1]
		end
	end
	return nil
end

local surfaceY = start.Y
local waterReady = false
local home = start

local function waterAt(x, z)
	return isWater(Vector3.new(x, surfaceY - 1.2, z))
end

local function floorY(x, z)
	local hit = workspace:Raycast(Vector3.new(x, surfaceY + 30, z), Vector3.new(0, -90, 0), solidParams)
	return hit and hit.Position.Y or (surfaceY - 30), hit
end

local function groundY(p, fallback)
	local hit = workspace:Raycast(Vector3.new(p.X, p.Y + 5, p.Z), Vector3.new(0, -14, 0), solidParams)
	if hit then
		return hit.Position.Y, hit
	end
	return fallback, nil
end

local function findWaterNear(anchor)
	if isWater(anchor) or isWater(anchor - Vector3.new(0, 3, 0)) then
		return anchor
	end
	local found
	for r = 4, 160, 4 do
		for a = 0, 23 do
			local angle = a * math.pi / 12
			local p = anchor + Vector3.new(math.cos(angle) * r, 0, math.sin(angle) * r)
			for _, dy in ipairs({ -3, -7, -11 }) do
				if isWater(p + Vector3.new(0, dy, 0)) then
					found = p
					break
				end
			end
			if found then
				break
			end
		end
		if found then
			break
		end
	end
	if not found then
		return nil
	end
	local out = Vector3.new(found.X - anchor.X, 0, found.Z - anchor.Z)
	out = out.Magnitude > 0.1 and out.Unit or Vector3.zAxis
	for push = 28, 0, -2 do
		local p = found + out * push
		for _, dy in ipairs({ -4, -7, -10, -13 }) do
			if isWater(p + Vector3.new(0, dy, 0)) and isWater(p + Vector3.new(0, dy - 4, 0)) then
				return p
			end
		end
	end
	return found
end

local function setupWater(anchor)
	local w = findWaterNear(anchor)
	if not w then
		return false
	end
	local surf = surfaceAt(w.X, w.Z, anchor.Y)
	if not surf then
		return false
	end
	surfaceY = surf
	home = Vector3.new(w.X, surf - CRUISE_DEPTH, w.Z)
	waterReady = true
	return true
end

setupWater(start)

local function territoryRange()
	local value = model:GetAttribute("Territory")
	return typeof(value) == "number" and value > 0 and value or DEFAULT_TERRITORY
end

local territoryBonus = 0
local function inTerritory(p)
	return not waterReady or flatDist(p, home) <= territoryRange() + territoryBonus
end

local function depthAt(x, z)
	return surfaceY - floorY(x, z)
end

local spots = {}

local function scanSpots(yieldEvery)
	if not waterReady then
		return
	end
	local found = {}
	for step = 0, 71 do
		if yieldEvery and step > 0 and step % yieldEvery == 0 then
			task.wait()
		end
		local angle = step * math.pi * 2 / 72
		local dir = Vector3.new(math.cos(angle), 0, math.sin(angle))
		local edge
		for d = 2, territoryRange(), 2 do
			local p = home + dir * d
			if not waterAt(p.X, p.Z) then
				edge = d
				break
			end
		end
		if edge then
			local ok = true
			local hits = {}
			for _, extra in ipairs({ 1.5, REST_MIN, (REST_MIN + REST_MAX) / 2, REST_MAX, REST_MAX + 5 }) do
				local p = home + dir * (edge + extra)
				local hit = workspace:Raycast(Vector3.new(p.X, surfaceY + 30, p.Z), Vector3.new(0, -60, 0), solidParams)
				if not hit or hit.Normal.Y < 0.82 or hit.Position.Y < surfaceY - 1.5 or hit.Position.Y > surfaceY + 3.5 or isWater(hit.Position + Vector3.new(0, 0.6, 0)) then
					ok = false
					break
				end
				table.insert(hits, hit.Position)
			end
			if ok and math.abs(hits[2].Y - hits[5].Y) > 2 then
				ok = false
			end
			if ok and workspace:Spherecast(hits[3] + Vector3.new(0, 2.5, 0), 2, Vector3.new(0, 0.1, 0), solidParams) then
				ok = false
			end
			if ok and flatDist(hits[3], home) <= territoryRange() + 10 then
				local water
				for back = 8, 20, 2 do
					local p = home + dir * (edge - back)
					if waterAt(p.X, p.Z) and depthAt(p.X, p.Z) > 2.2 then
						water = Vector3.new(p.X, surfaceY - CRUISE_DEPTH, p.Z)
						break
					end
				end
				if water then
					table.insert(found, { dir = dir, water = water, edge = hits[1], rest = hits[rng:NextInteger(2, 4)] })
				end
			end
		end
	end
	spots = found
end

local function makeSpotFrom(pos)
	if not waterReady then
		return nil
	end
	local toWater = flatOf(home - pos)
	local edgeD
	for d = 1, 160 do
		local p = pos + toWater * d
		if waterAt(p.X, p.Z) then
			edgeD = d
			break
		end
	end
	if not edgeD then
		return nil
	end
	local edgeP = pos + toWater * math.max(edgeD - 1.5, 0)
	local edgeHit = workspace:Raycast(Vector3.new(edgeP.X, surfaceY + 30, edgeP.Z), Vector3.new(0, -60, 0), solidParams)
	local water
	for extra = 8, 26, 2 do
		local p = pos + toWater * (edgeD + extra)
		if waterAt(p.X, p.Z) and depthAt(p.X, p.Z) > 2.2 then
			water = Vector3.new(p.X, surfaceY - CRUISE_DEPTH, p.Z)
			break
		end
	end
	if not edgeHit or not water then
		return nil
	end
	return { dir = -toWater, water = water, edge = edgeHit.Position, rest = Vector3.new(pos.X, pos.Y - BODY_UP, pos.Z) }
end

scanSpots()

local localPlayer = Players.LocalPlayer
local clock = 0
local position = start
local facing = flatOf(body.CFrame.LookVector)
local speed = 0
local pitch = 0
local roll = 0
local medium = "land"
local state = "bask"
local stateTime = 0
local retreatDir = nil
local lastBlock = ""
local strikeGap = 99
local strikeInfo = ""
local stuckT = 0
local stuckPos = position
local unstickLeft = 0
local target = nil
local spot = nil
local prey = nil
local preyId = nil
local landTotal = 0
local restGoal = rng:NextNumber(LAND_TIME_MIN, LAND_TIME_MAX)
local swimTotal = 0
local swimGoal = rng:NextNumber(SWIM_TIME_MIN, SWIM_TIME_MAX)
local stateLeft = 0
local huntCooldown = 3
local nextPreyCheck = 0
local rolledFor = {}
local lungeDir = Vector3.new(0, 0, -1)
local lungeTravel = 0
local lungeMax = 8
local lungeLand = 0
local bitten = false
local biteKind = "lunge"
local jawOpen = 0
local jawGoal = 0
local neckRaise = 0
local neckGoal = 0
local headYaw = 0
local headYawGoal = 0
local gapeLeft = 0
local gapeIn = rng:NextNumber(10, 25)
local threatLeft = 0
local chargeAgain = 0
local rollAngle = 0
local rollT = -1
local lastDoing = nil
local debugAge = 0
local biteRemote = model:FindFirstChild("Bite")
local settleFacing = nil
local lookIn = 2
local idleYaw = 0
local blockedTime = 0
local shiftIn = 10
local shiftLeft = 0
local shoreLurk = false
local waterLunge = false
local lungeDepth = PURSUE_DEPTH
local lastPitchY = start.Y

local function readProvoked()
	local id = model:GetAttribute("AttackTarget")
	local untilTime = model:GetAttribute("AttackUntil")
	if typeof(id) ~= "number" or typeof(untilTime) ~= "number" or workspace:GetServerTimeNow() >= untilTime then
		return nil, nil
	end
	local attacker = Players:GetPlayerByUserId(id)
	local character = attacker and attacker.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if not root or not humanoid or humanoid.Health <= 0 then
		return nil, nil
	end
	if waterReady and flatDist(root.Position, home) > territoryRange() + 40 then
		return nil, nil
	end
	return root, id
end

local function myCharacter()
	local character = localPlayer and localPlayer.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if root and humanoid and humanoid.Health > 0 and not root.Anchored then
		return root, humanoid
	end
end

local function gapToCharacter(p, character)
	local best = math.huge
	for _, part in ipairs(character:GetChildren()) do
		if part:IsA("BasePart") and part.Name ~= "HumanoidRootPart" then
			local rel = part.CFrame:PointToObjectSpace(p)
			local half = part.Size / 2
			local c = Vector3.new(math.clamp(rel.X, -half.X, half.X), math.clamp(rel.Y, -half.Y, half.Y), math.clamp(rel.Z, -half.Z, half.Z))
			best = math.min(best, (rel - c).Magnitude)
		end
	end
	return best
end

local function snoutPoint()
	return position + facing * SNOUT_LEN
end

local function playerInWater(root, humanoid)
	if waterReady and root.Position.Y < surfaceY - 0.5 and waterAt(root.Position.X, root.Position.Z) then
		return true
	end
	return isWater(root.Position) or isWater(root.Position - Vector3.new(0, 2.5, 0)) or (humanoid ~= nil and humanoid:GetState() == Enum.HumanoidStateType.Swimming)

end

local nearWaterCache = {}

local function playerNearWater(root)
	local cached = nearWaterCache[root]
	if cached and clock - cached.t < 0.5 then
		return cached.v
	end
	local p = root.Position
	local result = false
	if waterAt(p.X, p.Z) then
		result = true
	else
		for d = 2, NEAR_WATER, 2 do
			for a = 0, 7 do
				local angle = a * math.pi / 4
				if waterAt(p.X + math.cos(angle) * d, p.Z + math.sin(angle) * d) then
					result = true
					break
				end
			end
			if result then
				break
			end
		end
	end
	nearWaterCache[root] = { t = clock, v = result }
	return result
end

local function sensePlayers()
	local list = {}
	local snout = snoutPoint()
	for _, player in ipairs(Players:GetPlayers()) do
		local character = player.Character
		local root = character and character:FindFirstChild("HumanoidRootPart")
		local humanoid = character and character:FindFirstChildOfClass("Humanoid")
		if root and humanoid and humanoid.Health > 0 then
			local toPlayer = Vector3.new(root.Position.X - position.X, 0, root.Position.Z - position.Z)
			local vel = root.AssemblyLinearVelocity
			local dir = toPlayer.Magnitude > 0.01 and toPlayer.Unit or facing
			table.insert(list, {
				player = player,
				root = root,
				humanoid = humanoid,
				character = character,
				snoutDist = flatDist(root.Position, snout),
				snout3 = (root.Position - Vector3.new(snout.X, position.Y, snout.Z)).Magnitude,
				dy = root.Position.Y - position.Y,
				bodyDist = toPlayer.Magnitude,
				angle = math.abs(signedAngle(facing, dir)),
				approach = Vector3.new(vel.X, 0, vel.Z):Dot(-dir),
				crouch = humanoid.WalkSpeed <= CROUCH_SPEED,
				inWater = playerInWater(root, humanoid),
				height = root.Position.Y - surfaceY,
			})
		end
	end
	return list
end

local function closestByDistance(list, field)
	local best = nil
	for _, info in ipairs(list) do
		if not best or info[field] < best[field] then
			best = info
		end
	end
	return best
end

local function pickWander()
	for _ = 1, 15 do
		local angle = rng:NextNumber(0, math.pi * 2)
		local dist = rng:NextNumber(8, WANDER_RADIUS)
		local p = home + Vector3.new(math.cos(angle) * dist, 0, math.sin(angle) * dist)
		if waterAt(p.X, p.Z) and depthAt(p.X, p.Z) > 2.5 and inTerritory(p) then
			return Vector3.new(p.X, surfaceY - CRUISE_DEPTH, p.Z)
		end
	end
	return home
end

local function pickSpot()
	if #spots == 0 then
		return nil
	end
	for _ = 1, 12 do
		local s = spots[rng:NextInteger(1, #spots)]
		local clear = true
		for _, player in ipairs(Players:GetPlayers()) do
			local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
			if root and flatDist(root.Position, s.rest) < NOTICE_RANGE + 6 then
				clear = false
			end
		end
		if clear then
			return s
		end
	end
	return nil
end

local function nearestSpot(fromPos)
	local best, bestD = nil, math.huge
	for _, s in ipairs(spots) do
		local d = flatDist(s.edge, fromPos)
		if d < bestD then
			best, bestD = s, d
		end
	end
	if not best or bestD > 30 then
		local made = makeSpotFrom(fromPos)
		if made then
			table.insert(spots, made)
			return made
		end
	end
	return best
end

local nextWaterTry = 0

local function ensureWater()
	if waterReady then
		return true
	end
	if clock < nextWaterTry then
		return false
	end
	nextWaterTry = clock + 4
	if setupWater(position) then
		scanSpots()
		return true
	end
	return false
end

local function setState(newState, duration)
	state = newState
	stateTime = 0
	stateLeft = duration or 0
	retreatDir = nil
end

-- ---- sounds: a few ready Sound objects on the croc (loaded at the start, reused - they play on the exact frame)
local snd = { pool = {}, voice = { untilT = 0 }, queue = {}, hitSeen = model:GetAttribute("AttackUntil"), nextBellow = rng:NextNumber(40, 120), lastState = state, lastMedium = medium }
do
	local preload = {}
	for kind, list in pairs(CROC_SOUNDS) do
		snd.pool[kind] = {}
		local range = CROC_SOUND_RANGE[kind] or 50
		for _, e in ipairs(list) do
			if e.id and e.id ~= "rbxassetid://0" then
				local att = Instance.new("Attachment")
				att.Name = "Sound_" .. kind
				att.Parent = body
				local so = Instance.new("Sound")
				so.SoundId = e.id
				so.RollOffMode = Enum.RollOffMode.LinearSquare
				so.RollOffMinDistance = math.min(20, range * 0.25)
				so.RollOffMaxDistance = range
				so.Parent = att
				table.insert(snd.pool[kind], { snd = so, att = att, e = e, busyUntil = 0 })
				table.insert(preload, so)
			end
		end
	end
	task.spawn(function()
		pcall(function()
			game:GetService("ContentProvider"):PreloadAsync(preload)
		end)
	end)
end
function snd.play(kind, volMul)
	local list = snd.pool[kind]
	if not list or #list == 0 then
		return
	end
	local where = body.Position + facing * 2.5
	local cam = workspace.CurrentCamera
	if cam and (cam.CFrame.Position - where).Magnitude > (CROC_SOUND_RANGE[kind] or 50) then
		return
	end
	local prio = CROC_VOICE[kind]
	local v = snd.voice
	if prio and clock < v.untilT + 0.1 then
		if v.snd and prio > (CROC_VOICE[v.kind] or 0) then
			-- (the one it cuts in over fades out quickly under it - never a hard stop)
			game:GetService("TweenService"):Create(v.snd, TweenInfo.new(0.2, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Volume = 0 }):Play()
		else
			return
		end
	end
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
	local e, so = p.e, p.snd
	p.att.WorldPosition = where
	so.Volume = math.min(10, (e.vol or 1) * (volMul or 1) * 0.5)
	so.PlaybackSpeed = (e.rate or 1) * rng:NextNumber(0.94, 1.05)
	local length = ((e.stop or 1) - (e.start or 0)) / so.PlaybackSpeed
	p.busyUntil = clock + length
	p.token = (p.token or 0) + 1
	local token = p.token
	so.TimePosition = e.start or 0
	so:Play()
	if prio then
		v.snd, v.kind, v.untilT = so, kind, clock + length
	end
	-- (a short fade at the end of the sound - no hard cut)
	local fadeT = math.min(0.3, length * 0.3)
	task.delay(length - fadeT, function()
		if p.token == token then
			game:GetService("TweenService"):Create(so, TweenInfo.new(fadeT, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { Volume = 0 }):Play()
		end
	end)
	task.delay(length, function()
		if p.token == token then
			so:Stop()
		end
	end)
end
function snd.later(delay, kind, volMul)
	table.insert(snd.queue, { t = clock + delay, kind = kind, vol = volMul })
end
-- once a frame: what's due; the hissing growl when hit; what each new state sounds like (the threat's hiss, the
-- strike's growl, the burst out of the water, the death roll); the splash going into the water; a bellow now and then
function snd.update()
	for i = #snd.queue, 1, -1 do
		local q = snd.queue[i]
		if clock >= q.t then
			table.remove(snd.queue, i)
			snd.play(q.kind, q.vol)
		end
	end
	local hb = model:GetAttribute("AttackUntil")
	if hb ~= snd.hitSeen then
		if typeof(hb) == "number" and (typeof(snd.hitSeen) ~= "number" or hb > snd.hitSeen) then
			snd.play("hurt")
		end
		snd.hitSeen = hb
	end
	if state ~= snd.lastState then
		if state == "threat" then
			snd.play("hiss")
		elseif state == "charge" or state == "snap" then
			snd.play("growl")
		elseif state == "lunge" then
			if medium == "water" then
				snd.play("burst")
			end
			snd.play("growl", 0.9)
		elseif state == "swipe" then
			if rng:NextNumber() < 0.6 then
				snd.play("growl", 0.8)
			end
			if medium == "water" then
				snd.play("burst", 0.55)
			end
		elseif state == "roll" then
			snd.play("thrash")
		end
		snd.lastState = state
	end
	if medium ~= snd.lastMedium then
		-- (into the water: the splash, unless it went in bursting at someone)
		if medium == "water" and state ~= "lunge" and state ~= "swipe" then
			snd.play("slide", (state == "walkin" or state == "cruise" or state == "lurk") and 0.7 or 1)
		end
		snd.lastMedium = medium
	end
	if (state == "bask" or state == "lurk" or state == "hide") and clock >= snd.nextBellow then
		snd.nextBellow = clock + rng:NextNumber(70, 180)
		snd.play("bellow")
	end
end

local function ambushPoint(root)
	local p = root.Position
	local fromPlayer = flatOf(position - p)
	for extra = 0, 14, 1 do
		local c = Vector3.new(p.X, 0, p.Z) + fromPlayer * (AMBUSH_GAP + SNOUT_LEN + extra)
		if waterAt(c.X, c.Z) and inTerritory(c) and depthAt(c.X, c.Z) > 1.6 then
			return Vector3.new(c.X, surfaceY - STALK_DEPTH, c.Z)
		end
	end
	return nil
end

local function bodyCFrame()
	local cf = CFrame.lookAt(position, position + facing) * CFrame.Angles(pitch, 0, 0)
	if rollAngle ~= 0 then
		cf = cf * CFrame.Angles(0, 0, rollAngle)
	end
	return cf
end

local function moveStep(dt, wantDir, wantSpeed, turnRate, depthGoal, allowLand, wallReach)
	wantSpeed *= Relocate.limpFactor(model) -- (a leg shot: it limps - slower)
	local flatWant = flatOf(wantDir)
	if medium == "water" and state ~= "lunge" and math.abs(signedAngle(facing, flatWant)) > 1.2 then
		turnRate = math.max(turnRate, 3)
		wantSpeed = math.min(wantSpeed, 2)
	end
	facing = turnToward(facing, flatWant, turnRate * dt)
	speed = damp(speed, wantSpeed, wantSpeed > speed and 4 or 3, dt)
	local stepLen = speed * dt
	if stepLen < 1e-4 then
		return "still"
	end
	local nextXZ = position + facing * stepLen
	local wall = workspace:Spherecast(position + Vector3.new(0, 1.3, 0), 0.6, facing * ((wallReach or SNOUT_LEN - 1) + stepLen), solidParams)
	if wall and wall.Normal.Y < 0.45 then
		speed = math.min(speed, 1)
		lastBlock = "wall"
		return "blocked"
	end
	if allowLand then
		local baseG = math.max(groundY(Vector3.new(position.X, position.Y + 2, position.Z), position.Y - BODY_UP), position.Y - BODY_UP)
		for _, k in ipairs({ 2.5, 5 }) do
			local q = nextXZ + facing * k
			local gq = groundY(Vector3.new(q.X, math.max(position.Y, surfaceY) + 3, q.Z), nil)
			if gq and gq - baseG > k * 0.9 + 0.8 then
				speed = math.min(speed, 1)
				lastBlock = "slope"
				return "blocked"
			end
		end
	end
	local wet = waterAt(nextXZ.X, nextXZ.Z)
	local snout = nextXZ + facing * (SNOUT_LEN - 1)
	local snoutWet = waterAt(snout.X, snout.Z)
	local y
	if wet then
		if not inTerritory(nextXZ) and flatDist(nextXZ, home) > flatDist(position, home) then
			speed = math.min(speed, 1)
			lastBlock = "territory"
			return "blocked"
		end
		if not allowLand and not snoutWet and unstickLeft <= 0 then
			local g = groundY(Vector3.new(snout.X, surfaceY, snout.Z), surfaceY - 3)
			if g > surfaceY - 0.6 then
				speed = math.min(speed, 1)
				lastBlock = "shallow"
				return "blocked"
			end
		end
		local fy = floorY(nextXZ.X, nextXZ.Z)
		y = math.max(surfaceY - depthGoal, fy + FLOOR_CLEAR)
	else
		if not allowLand then
			speed = math.min(speed, 1)
			lastBlock = "dry"
			return "blocked"
		end
		local g, hit = groundY(Vector3.new(nextXZ.X, position.Y + 2, nextXZ.Z), nil)
		local ahead = nextXZ + facing * 2.5
		local below = not g or g < position.Y - BODY_UP + 0.5
		local dropIn = below and (not g or not hit or hit.Normal.Y < 0.6 or g < position.Y - BODY_UP - 0.3) and waterAt(ahead.X, ahead.Z)
		if dropIn or (unstickLeft > 0 and below) then
			y = math.max(surfaceY - depthGoal, (g or surfaceY - depthGoal - BODY_UP) + BODY_UP * 0.5)
		elseif not g or not hit or hit.Normal.Y < 0.6 or g > surfaceY + 4.5 then
			speed = math.min(speed, 1)
			lastBlock = "steep"
			return "blocked"
		else
			y = g + BODY_UP
		end
	end
	local riseRate = wet and 5 or 6
	position = Vector3.new(nextXZ.X, damp(position.Y, y, riseRate, dt), nextXZ.Z)
	return wet and "water" or "land"
end

local function hold(dt, depthGoal)
	speed = damp(speed, 0, 3, dt)
	if speed > 0.05 then
		local nextXZ = position + facing * speed * dt
		if waterAt(nextXZ.X, nextXZ.Z) or medium == "land" then
			local g = medium == "land" and groundY(Vector3.new(nextXZ.X, position.Y + 2, nextXZ.Z), nil)
			if medium ~= "land" or g then
				position = Vector3.new(nextXZ.X, position.Y, nextXZ.Z)
			end
		end
	end
	if medium == "water" then
		local fy = floorY(position.X, position.Z)
		local y = math.max(surfaceY - depthGoal, fy + FLOOR_CLEAR)
		position = Vector3.new(position.X, damp(position.Y, y, 2, dt), position.Z)
	else
		local g = groundY(position, position.Y - BODY_UP)
		position = Vector3.new(position.X, damp(position.Y, g + BODY_UP, 6, dt), position.Z)
	end
end

local function updateMedium()
	if waterAt(position.X, position.Z) and position.Y < surfaceY + 0.2 then
		medium = "water"
	else
		medium = "land"
	end
end

local function sendBite(info, kind)
	if bitten then
		return
	end
	bitten = true
	snd.play("jaws")
	rolledFor[info.player] = { t = clock, go = true }
	if info.player == localPlayer then
		if biteRemote then
			biteRemote:FireServer(kind)
		end
		local root = myCharacter()
		if root then
			local pull = flatOf(position - root.Position)
			if kind == "lunge" then
				root.AssemblyLinearVelocity += pull * BITE_KNOCK + Vector3.new(0, 4, 0)
			else
				root.AssemblyLinearVelocity += -pull * BITE_KNOCK + Vector3.new(0, 5, 0)
			end
		end
	end
end

local function headPointsNow()
	local cf = bodyCFrame()
	local list = {}
	for i, p in ipairs(HEAD_POINTS) do
		local q = p
		for j = #NECK_CHAIN, 1, -1 do
			local pivot, share = NECK_CHAIN[j][1], NECK_CHAIN[j][2]
			local rot = CFrame.Angles(0, headYaw * share, 0) * CFrame.Angles(neckRaise * share, 0, 0)
			q = pivot + rot:VectorToWorldSpace(q - pivot)
		end
		list[i] = cf:PointToWorldSpace(q)
	end
	return list
end

local function checkBite(info, kind)
	if bitten or not info then
		return false
	end
	local tip = allBones.Neck4_M and allBones.Neck4_M.TransformedWorldCFrame.Position or snoutPoint()
	local jaw = allBones.joint2_M and allBones.joint2_M.TransformedWorldCFrame.Position or tip
	local mid = allBones.Neck3_M and allBones.Neck3_M.TransformedWorldCFrame.Position or tip
	local g = math.min(gapToCharacter(tip, info.character), gapToCharacter(jaw, info.character), gapToCharacter(mid, info.character))
	for _, q in ipairs(headPointsNow()) do
		g = math.min(g, gapToCharacter(q, info.character))
	end
	strikeGap = math.min(strikeGap, g)
	if g <= BITE_GAP then
		sendBite(info, kind)
		return true
	end
	return false
end

local function bodySpheres()
	local cf = bodyCFrame()
	local list = {}
	for _, z in ipairs({ -6.4, -5, -3.4, -1.8, -0.2, 1.5, 3.2, 4.8 }) do
		local r = z < -5.5 and 0.55 or (z > 3 and 0.55 or 0.95)
		table.insert(list, { cf:PointToWorldSpace(Vector3.new(0, 0, z)), r })
	end
	return list
end

local function pushPlayer()
	local root = myCharacter()
	if not root or (root.Position - position).Magnitude > 12 then
		return
	end
	local deepest, normal = 0, nil
	for _, sphere in ipairs(bodySpheres()) do
		for _, part in ipairs(root.Parent:GetChildren()) do
			if part:IsA("BasePart") and part.Name ~= "HumanoidRootPart" then
				local rel = part.CFrame:PointToObjectSpace(sphere[1])
				local half = part.Size / 2
				local c = Vector3.new(math.clamp(rel.X, -half.X, half.X), math.clamp(rel.Y, -half.Y, half.Y), math.clamp(rel.Z, -half.Z, half.Z))
				local gap = rel - c
				local d = gap.Magnitude
				if d < sphere[2] and sphere[2] - d > deepest then
					deepest = sphere[2] - d
					normal = d > 1e-3 and -part.CFrame:VectorToWorldSpace(gap / d) or flatOf(root.Position - position)
				end
			end
		end
	end
	if normal then
		normal = Vector3.new(normal.X, math.max(normal.Y, 0), normal.Z)
		normal = normal.Magnitude > 0.01 and normal.Unit or Vector3.yAxis
		if not workspace:Raycast(root.Position, normal * (deepest + 2), solidParams) then
			root.CFrame += normal * deepest
		end
	end
end

local function goWater(rushing)
	if not ensureWater() then
		return false
	end
	spot = nearestSpot(position)
	if not spot then
		return false
	end
	target = spot.water
	setState(rushing and "rush" or "towater")
	if hasClips then
		playClip("Walk", rushing and 2.6 or 1, rushing and 0.15 or 0.4)
	end
	return true
end

local function startCharge(info)
	prey = info.root
	lungeDir = flatOf(info.root.Position - position)
	lungeTravel = 0
	lungeMax = math.max(0.5, info.snoutDist - 0.6)
	bitten = false
	biteKind = "snap"
	setState("charge")
	if hasClips and clips.Gape then
		playClip("Gape", 1.6, 0.1, 0.6)
	end
end

local function startSnap(info)
	prey = info.root
	lungeDir = flatOf(info.root.Position - position)
	lungeTravel = 0
	lungeMax = 0
	bitten = false
	biteKind = "snap"
	setState("snap")
	if hasClips and clips.Gape then
		playClip("Gape", 1.8, 0.1, 0.72)
	end
end

local function swimDepthFor(info)
	return math.max(PURSUE_DEPTH, surfaceY - (info.root.Position.Y - 0.3))
end

local function startLunge(info)
	prey = info.root
	strikeGap, lastBlock = 99, ""
	strikeInfo = string.format("snout %.1f angle %.0f dy %.1f inWater %s speed %.1f", info.snout3, math.deg(info.angle), info.dy, tostring(info.inWater), speed)
	lungeDir = flatOf(info.root.Position - position)
	lungeTravel = 0
	lungeLand = 0
	bitten = false
	biteKind = "lunge"
	waterLunge = info.inWater
	setState("lunge")
	if waterLunge then
		lungeMax = math.max(1, info.snout3 + 0.4)
		lungeDepth = swimDepthFor(info)
		if hasClips then
			playClip("Swim", 3, 0.1)
		end
	else
		lungeMax = math.max(1, info.snoutDist + 0.2)
		lungeDepth = PURSUE_DEPTH
		if hasClips and clips.Lunge then
			playClip("Lunge", 1.35, 0.08, 1.05)
		end
	end
end

local function inSwipeZone(info)
	local p = info.root.Position
	if p.Y - 3 - position.Y > SWIPE_FEET_MAX or p.Y - position.Y < -4 then
		return false
	end
	local rel = Vector3.new(p.X - position.X, 0, p.Z - position.Z)
	local ahead = facing:Dot(rel)
	local side = (rel - facing * ahead).Magnitude
	return ahead > -1.5 and ahead < SNOUT_LEN - 0.5 and side < SWIPE_SIDE
end

local swipeMisses = 0
local giveUp = false

local function noteMiss()
	swipeMisses += 1
	if swipeMisses < 3 then
		return false
	end
	swipeMisses = 0
	giveUp = true
	huntCooldown = 4
	setState("retreat", 1.5)
	if hasClips then
		playClip(medium == "water" and "Swim" or "Walk", medium == "water" and 1.4 or 2.2, 0.2)
	end
	return true
end

local function startSwipe(info)
	prey = info.root
	bitten = false
	strikeGap, lastBlock = 99, ""
	strikeInfo = string.format("dist %.1f angle %.0f dy %.1f inWater %s", info.bodyDist, math.deg(info.angle), info.dy, tostring(info.inWater))
	biteKind = "snap"
	setState("swipe")
	if hasClips then
		playClip("Swim", 0.3, 0.15)
	end
end

local function findInfo(list, root)
	for _, info in ipairs(list) do
		if info.root == root then
			return info
		end
	end
	return nil
end

local function startHide(duration)
	setState("hide", duration or rng:NextNumber(8, 14))
	if hasClips then
		playClip("Swim", 0.25, 0.4)
	end
end

local function startLurk(duration)
	setState("lurk", duration or rng:NextNumber(15, 40))
	if hasClips then
		playClip("Swim", 0.05, 0.6)
	end
end

local function startCruise()
	target = pickWander()
	setState("cruise")
	if hasClips then
		playClip("Swim", 0.6, 0.5)
	end
end

local function settleOnLand()
	setState("bask")
	landTotal = 0
	restGoal = rng:NextNumber(LAND_TIME_MIN, LAND_TIME_MAX)
	if spot then
		settleFacing = CFrame.Angles(0, rng:NextNumber(-0.7, 0.7), 0):VectorToWorldSpace(flatOf(spot.water - position))
	end
	if hasClips then
		playClip("Idle", 1, 0.5)
	end
end

body.CanCollide = false
body.CanTouch = false

updateMedium()
if medium == "water" then
	startLurk(rng:NextNumber(5, 12))
else
	local g = groundY(position, position.Y - BODY_UP)
	position = Vector3.new(position.X, g + BODY_UP, position.Z)
	setState("bask")
	if hasClips then
		playClip("Idle", 1, 0.01, rng:NextNumber(0, 4))
	end
	spot = makeSpotFrom(position)
	if spot then
		table.insert(spots, spot)
	end
end

local function updateLand(dt, players, provoked)
	landTotal += dt
	local closest = closestByDistance(players, "snoutDist")
	local threatInfo = provoked and findInfo(players, provoked) or closest
	local noticeR, threatR, chargeR = NOTICE_RANGE, THREAT_RANGE, CHARGE_RANGE
	if threatInfo and threatInfo.crouch and not provoked then
		noticeR, threatR, chargeR = CROUCH_NOTICE_RANGE, CROUCH_THREAT_RANGE, CROUCH_CHARGE_RANGE
	end
	local busy = state == "charge" or state == "snap" or state == "rush"
	neckGoal = 0
	headYawGoal = 0
	jawGoal = 0

	if not busy and threatInfo then
		local d = threatInfo.snoutDist
		local runningAtMe = threatInfo.approach > 12 and threatInfo.bodyDist < 14
		if (d < SNAP_RANGE or threatInfo.bodyDist < SNAP_RANGE + 1.5) and threatInfo.angle < math.rad(120) and chargeAgain <= 0 then
			startSnap(threatInfo)
		elseif provoked and d < 14 and chargeAgain <= 0 then
			startCharge(threatInfo)
		elseif chargeAgain <= 0 and ((d < chargeR and threatInfo.angle < math.rad(80)) or (runningAtMe and threatInfo.angle < math.rad(85) and d < 12)) then
			startCharge(threatInfo)
		elseif provoked and d >= 14 then
			goWater(true)
		elseif d < threatR then
			if state ~= "threat" then
				setState("threat")
				threatLeft = rng:NextNumber(2, 3.5)
				if hasClips then
					playClip("Idle", 0.5, 0.3)
				end
			end
		elseif d < noticeR and state == "bask" then
			neckGoal = 0.22
			headYawGoal = math.clamp(signedAngle(facing, flatOf(threatInfo.root.Position - position)), -0.6, 0.6)
			gapeLeft = 0
		end
	end

	if state == "bask" then
		if hasClips and anim.name ~= "Idle" then
			playClip("Idle", 0, 0.5)
		end
		if hasClips and anim.name == "Idle" then
			shiftIn -= dt
			if shiftLeft > 0 then
				shiftLeft -= dt
				anim.speed = 0.45
			elseif shiftIn <= 0 then
				shiftIn = rng:NextNumber(25, 60)
				shiftLeft = rng:NextNumber(2.5, 4)
			else
				anim.speed = 0
			end
		end
		if settleFacing then
			facing = turnToward(facing, flatOf(settleFacing), 0.35 * dt)
			if math.abs(signedAngle(facing, flatOf(settleFacing))) < 0.02 then
				settleFacing = nil
			end
		end
		if neckGoal == 0 then
			gapeIn -= dt
			if gapeLeft > 0 then
				gapeLeft -= dt
				jawGoal = math.rad(48)
				neckGoal = 0.08
			elseif gapeIn <= 0 then
				gapeIn = rng:NextNumber(20, 45)
				gapeLeft = rng:NextNumber(10, 30)
			end
			lookIn -= dt
			if lookIn <= 0 then
				lookIn = rng:NextNumber(12, 30)
				idleYaw = rng:NextNumber() < 0.6 and 0 or rng:NextNumber(-0.2, 0.2)
			end
			headYawGoal = idleYaw
		end
		hold(dt, 0)
		if landTotal > restGoal and not (closest and closest.snoutDist < NOTICE_RANGE) then
			goWater(false)
		end
	elseif state == "threat" then
		threatLeft -= dt
		jawGoal = math.rad(55)
		neckGoal = 0.28
		if threatInfo then
			local toward = flatOf(threatInfo.root.Position - position)
			facing = turnToward(facing, toward, 0.9 * dt)
			headYawGoal = math.clamp(signedAngle(facing, toward), -0.5, 0.5)
		end
		hold(dt, 0)
		if hasClips and anim.name == "Idle" then
			anim.speed = 0.15
		end
		if not threatInfo or threatInfo.snoutDist > THREAT_RANGE + 3 then
			setState("bask")
		elseif threatLeft <= 0 then
			local roll = rng:NextNumber()
			if threatInfo.snoutDist < 12 and roll < 0.5 and chargeAgain <= 0 then
				startCharge(threatInfo)
			elseif roll < 0.8 then
				if not goWater(true) then
					threatLeft = 2
				end
			else
				threatLeft = rng:NextNumber(2.5, 4)
			end
		end
	elseif state == "walkin" then
		if hasClips and anim.name ~= "Walk" then
			playClip("Walk", 1, 0.3)
		end
		local toRest = Vector3.new(spot.rest.X - position.X, 0, spot.rest.Z - position.Z)
		if toRest.Magnitude < 1.2 then
			settleOnLand()
		else
			local r = moveStep(dt, toRest, WALK_SPEED, 1.2, 0.2, true)
			if hasClips then
				anim.speed = math.clamp(speed / WALK_SPEED, 0.3, 1.4)
			end
			if r == "blocked" then
				blockedTime += dt
			else
				blockedTime = 0
			end
			if blockedTime > 2 then
				blockedTime = 0
				if medium == "water" then
					for i, s in ipairs(spots) do
						if s == spot then
							table.remove(spots, i)
							break
						end
					end
					swimTotal = swimGoal - 20
					startCruise()
				else
					settleOnLand()
				end
			end
		end
	elseif state == "towater" or state == "rush" then
		local rushing = state == "rush"
		local r = moveStep(dt, target - position, rushing and RUSH_SPEED or WALK_SPEED, rushing and 2.5 or 1.2, CRUISE_DEPTH, true)
		if hasClips and anim.name == "Walk" then
			anim.speed = math.clamp(speed / WALK_SPEED, 0.3, 3.6)
		end
		if r == "blocked" and stateTime > 4 then
			spot = makeSpotFrom(position) or spot
			target = spot and spot.water or target
			stateTime = 0
		end
	elseif state == "charge" or state == "snap" then
		local info = prey and findInfo(players, prey)
		local t = stateTime
		if state == "charge" and lungeTravel < lungeMax and t > 0.05 then
			local want = info and flatOf(info.root.Position - position) or lungeDir
			local before = position
			moveStep(dt, want, CHARGE_SPEED, 3, CRUISE_DEPTH, true)
			lungeTravel += flatDist(position, before)
		elseif state == "snap" and info and t > 0.03 and t < 0.55 then
			local toTarget = flatOf(info.root.Position - position)
			facing = turnToward(facing, toTarget, 7 * dt)
			local targetXZ = Vector3.new(info.root.Position.X, position.Y, info.root.Position.Z)
			local goal = targetXZ - facing * (SNOUT_LEN - 0.5)
			local delta = Vector3.new(goal.X - position.X, 0, goal.Z - position.Z)
			local stepLen = math.min(delta.Magnitude, 10 * dt)
			if stepLen > 0.01 then
				local nextXZ = position + delta.Unit * stepLen
				local g, hit = groundY(Vector3.new(nextXZ.X, position.Y + 2, nextXZ.Z), nil)
				local wet = waterAt(nextXZ.X, nextXZ.Z)
				if g and hit and hit.Normal.Y > 0.6 and math.abs((g + BODY_UP) - position.Y) < 1.5 and not wet then
					position = Vector3.new(nextXZ.X, damp(position.Y, g + BODY_UP, 8, dt), nextXZ.Z)
				end
			end
			local side = math.clamp(signedAngle(facing, toTarget), -1.1, 1.1)
			headYawGoal = side
		else
			if info then
				facing = turnToward(facing, flatOf(info.root.Position - position), 6 * dt)
			end
			hold(dt, 0)
		end
		if t > 0.08 and t < 0.75 and info then
			checkBite(info, "snap")
		end
		if t > 1.05 then
			chargeAgain = 2.5
			if provoked and info and info.snoutDist < 14 then
				setState("threat")
				threatLeft = 1.5
			elseif not goWater(true) then
				setState("threat")
				threatLeft = 2
			end
		end
	elseif medium == "land" then
		if not goWater(false) then
			settleOnLand()
		end
	else
		startLurk(rng:NextNumber(5, 10))
	end
end

local function updateWater(dt, players, provoked)
	swimTotal += dt
	jawGoal = 0
	neckGoal = 0
	headYawGoal = 0

	if huntCooldown <= 0 and (state == "cruise" or state == "shoreswim" or state == "lurk" or state == "hide" or state == "stalk" or state == "wait" or state == "pursue") then
		for _, info in ipairs(players) do
			if info.height < 7 and (info.inWater or playerNearWater(info.root)) and inSwipeZone(info) then
				startSwipe(info)
				return
			end
		end
	end

	if clock >= nextPreyCheck and (state == "cruise" or state == "shoreswim" or state == "lurk" or state == "hide" or state == "stalk" or state == "wait") and huntCooldown <= 0 then
		nextPreyCheck = clock + 0.5
		territoryBonus = HUNT_MARGIN
		local best, bestScore = nil, math.huge
		for _, info in ipairs(players) do
			local isProvoker = provoked ~= nil and info.root == provoked
			local inReach = info.height < 8 and info.bodyDist < (isProvoker and 55 or STALK_RANGE) and flatDist(info.root.Position, home) <= territoryRange() + HUNT_MARGIN
			if inReach and (info.inWater or playerNearWater(info.root)) then
				local score = info.bodyDist - (isProvoker and 100 or 0)
				if score < bestScore then
					best, bestScore = info, score
				end
			end
		end
		if best then
			local isProvoker = provoked ~= nil and best.root == provoked
			if best.inWater and best.bodyDist < SWIMMER_RANGE and state ~= "pursue" then
				local key = best.player
				local roll = rolledFor[key]
				if roll == nil or clock - roll.t > 20 then
					roll = { t = clock, go = isProvoker or rng:NextNumber() < PURSUE_CHANCE }
					rolledFor[key] = roll
				end
				if roll.go or isProvoker or best.bodyDist < 15 then

					prey = best.root
					setState("pursue", 15)
					if hasClips then
						playClip("Swim", 1.6, 0.25)
					end
				end
			elseif not best.inWater and state ~= "stalk" and state ~= "wait" then
				prey = best.root
				target = ambushPoint(best.root)
				if target then
					setState("stalk")
					if hasClips then
						playClip("Swim", 0.45, 0.5)
					end
				end
			end
		end
		for key in pairs(rolledFor) do
			local still = false
			for _, info in ipairs(players) do
				if info.player == key and info.inWater and info.bodyDist < SWIMMER_RANGE + 10 then
					still = true
				end
			end
			if not still then
				rolledFor[key] = nil
			end
		end
	end

	if swimTotal > swimGoal and not provoked and huntCooldown <= 0 and (state == "cruise" or state == "lurk" or state == "shoreswim" or state == "hide") then
		swimTotal = 0
		swimGoal = rng:NextNumber(SWIM_TIME_MIN, SWIM_TIME_MAX)
		local s = rng:NextNumber() < HAULOUT_CHANCE and pickSpot()
		if s then
			spot = s
			target = s.water
			setState("haulout")
			if hasClips then
				playClip("Swim", 0.9, 0.5)
			end
			return
		end
	end

	if state == "cruise" then
		if hasClips and anim.name ~= "Swim" then

			playClip("Swim", 0.6, 0.5)
		end
		if not target or flatDist(target, position) < 5 then
			target = pickWander()
		end
		local r = moveStep(dt, target - position, CRUISE_SPEED, 0.8, CRUISE_DEPTH, false)
		if r == "blocked" then
			target = pickWander()
		end
		if hasClips then
			anim.speed = math.clamp(speed * 0.15, 0.15, 1.2)
		end
		if stateTime > rng:NextNumber(25, 60) then
			startLurk()
		end
	elseif state == "lurk" then
		local watch = closestByDistance(players, "bodyDist")
		if watch and watch.bodyDist < 45 then
			facing = turnToward(facing, flatOf(watch.root.Position - position), 0.35 * dt)
		end
		hold(dt, LURK_DEPTH)
		stateLeft -= dt
		if stateLeft <= 0 then
			startCruise()
		end
	elseif state == "shoreswim" then
		if not target then
			local ahead = position + facing * rng:NextNumber(6, 10)
			if waterAt(ahead.X, ahead.Z) and depthAt(ahead.X, ahead.Z) > 1.4 and inTerritory(ahead) then
				target = Vector3.new(ahead.X, surfaceY - LURK_DEPTH, ahead.Z)
			else
				target = position
			end
		end
		local toT = Vector3.new(target.X - position.X, 0, target.Z - position.Z)
		if toT.Magnitude < 1.5 or stateTime > 8 then
			startLurk(rng:NextNumber(30, 90))
		else
			moveStep(dt, toT, 2.5, 1, LURK_DEPTH + 0.4, false)
		end
	elseif state == "hide" then
		hold(dt, HIDE_DEPTH)
		stateLeft -= dt
		if stateLeft <= 0 then
			startLurk(rng:NextNumber(10, 25))
		end
	elseif state == "stalk" then
		local info = prey and findInfo(players, prey)
		if not info or info.bodyDist > STALK_RANGE + 15 or (not info.inWater and not playerNearWater(info.root)) then
			startLurk(rng:NextNumber(8, 15))
		else
			if stateTime % 1 < dt then
				target = ambushPoint(info.root) or target
			end
			if not target then
				startLurk(8)
			else
				local toGoal = Vector3.new(target.X - position.X, 0, target.Z - position.Z)
				if toGoal.Magnitude < 2.2 or info.snoutDist < LUNGE_RANGE + 1 then
					setState("wait", rng:NextNumber(18, 30))
					if hasClips then
						playClip("Swim", 0.05, 0.6)
					end
				else
					local r = moveStep(dt, toGoal, STALK_SPEED, 1, STALK_DEPTH, false)
					if hasClips then
						anim.speed = math.clamp(speed * 0.15, 0.12, 0.9)
					end
					if r == "blocked" and stateTime > 6 then
						setState("wait", rng:NextNumber(10, 20))
					end
				end
			end
		end
	elseif state == "wait" then
		local info = prey and findInfo(players, prey)
		stateLeft -= dt
		if not info or info.bodyDist > STALK_RANGE + 15 then
			startLurk(rng:NextNumber(10, 20))
		else
			local toward = flatOf(info.root.Position - position)
			facing = turnToward(facing, toward, 1.2 * dt)
			hold(dt, LURK_DEPTH)
			local reach = LUNGE_RANGE + ((provoked and info.root == provoked) and 1.5 or 0)
			if info.snoutDist <= reach and info.angle <= LUNGE_ANGLE and info.height < 7 and not inSwipeZone(info) then
				startLunge(info)
			elseif info.inWater and info.bodyDist < 16 then
				setState("pursue", 8)
				if hasClips then
					playClip("Swim", 1.6, 0.25)
				end
			elseif info.snoutDist > LUNGE_RANGE + 9 and stateTime > 3 then
				target = ambushPoint(info.root)
				if target then
					setState("stalk")
				end
			elseif stateLeft <= 0 then
				startLurk(rng:NextNumber(8, 15))
			end
		end
	elseif state == "pursue" then
		local info = prey and findInfo(players, prey)
		stateLeft -= dt
		if not info or stateLeft <= 0 then
			huntCooldown = 2
			startHide(rng:NextNumber(4, 7))
		elseif not info.inWater then
			target = ambushPoint(info.root)
			if target then
				setState("stalk")
			else
				startLurk(10)
			end
		else
			local aim = Vector3.new(info.root.Position.X, 0, info.root.Position.Z)
			moveStep(dt, aim - Vector3.new(position.X, 0, position.Z), PURSUE_SPEED, 2.6, swimDepthFor(info), false)
			if hasClips then
				anim.speed = math.clamp(speed * 0.15, 0.4, 4.2)
			end
			if info.snout3 <= LUNGE_RANGE - 1 and info.angle <= LUNGE_ANGLE and not inSwipeZone(info) then
				startLunge(info)
			end
		end
	end
end

local function updateLunge(dt, players)
	local info = prey and findInfo(players, prey)
	local t = stateTime
	local want = 0
	local aimAlign = 1
	if waterLunge and info then
		aimAlign = facing:Dot(flatOf(info.root.Position - position))
	end
	if waterLunge then
		if t < 0.75 and not bitten then
			want = WATER_LUNGE_SPEED * math.clamp((aimAlign - 0.2) / 0.7, 0.15, 1)
			if aimAlign > 0.85 then
				speed = math.max(speed, want * 0.8)
			end
		end
	elseif t >= 0.1 and t < 0.45 then
		want = LUNGE_SPEED
	end
	if info and t < 0.4 and not waterLunge then
		lungeDir = turnToward(lungeDir, flatOf(info.root.Position - position), 2.5 * dt)
	elseif info and t < 0.72 and waterLunge and not bitten then
		local vel = info.root.AssemblyLinearVelocity
		local lead = math.clamp(info.snout3 / WATER_LUNGE_SPEED, 0, 0.3)
		local aim = info.root.Position + Vector3.new(vel.X, 0, vel.Z) * lead
		lungeDir = turnToward(lungeDir, flatOf(aim - position), 9 * dt)
		if info.inWater then
			lungeDepth = swimDepthFor(info)
		end
		if aimAlign > 0.3 then
			lungeMax = math.min(math.max(lungeMax, lungeTravel + info.snout3 + 0.6), 22)
		end
	end
	if waterLunge then
		jawGoal = (t > 0.02 and t < 0.8 and not bitten) and math.rad(60) or 0
	end
	if lungeTravel < lungeMax and (waterLunge or t >= 0.1) then
		local before = position
		local wasLand = medium == "land"
		local r = moveStep(dt, lungeDir, want, waterLunge and 9 or 6, lungeDepth, lungeLand < LUNGE_LAND_MAX, SNOUT_LEN - 0.3)


		if waterLunge and medium == "water" then
			local fy = floorY(position.X, position.Z)
			local goalY = math.max(surfaceY - lungeDepth, fy + FLOOR_CLEAR)
			position = Vector3.new(position.X, damp(position.Y, goalY, 9, dt), position.Z)
		end
		local moved = (position - before).Magnitude
		lungeTravel += moved
		if r == "land" then
			lungeLand += moved
		end
		if r == "blocked" then
			lungeTravel = lungeMax
		end
		local _ = wasLand
	else
		speed = damp(speed, 0, 6, dt)
	end
	if t > (waterLunge and 0.02 or 0.12) and t < (waterLunge and 0.85 or 0.75) and info then
		checkBite(info, "lunge")
	end
	if t > 0.95 or (waterLunge and bitten and t > 0.15) then
		if DEBUG_STRIKES then
			print(string.format("[Croc] %s lunge: %s | travel %.1f/%.1f closest jaw gap %.2f blocked=%s bit=%s", waterLunge and "water" or "land", strikeInfo, lungeTravel, lungeMax, strikeGap, lastBlock ~= "" and lastBlock or "no", tostring(bitten)))
		end
		if bitten then
			swipeMisses = 0
			huntCooldown = HUNT_COOLDOWN
			if medium == "water" then
				rollT = 0
				setState("roll")
			else
				setState("retreat", 1.6)
				if hasClips then
					playClip("Walk", 2.2, 0.2)
				end
			end
		elseif not noteMiss() then
			huntCooldown = 1
			setState("retreat", 0.8)
			if hasClips then
				playClip(medium == "water" and "Swim" or "Walk", medium == "water" and 1.4 or 2.2, 0.2)
			end
		end
	end
end

local function updateSwipe(dt, players)
	local info = prey and findInfo(players, prey)
	local t = stateTime
	speed = damp(speed, 0, 4, dt)
	if info and t < 0.5 then
		local p = info.root.Position
		local pivot = position + facing * NECK_PIVOT
		facing = turnToward(facing, flatOf(p - position), 7 * dt)
		headYawGoal = math.clamp(signedAngle(facing, flatOf(p - pivot)), -1.1, 1.1)
		neckGoal = math.clamp(math.atan2(p.Y - 1.5 - position.Y, math.max(flatDist(p, pivot), 1)), -0.2, 0.5)
		local goal = Vector3.new(p.X, position.Y, p.Z) - facing * (SNOUT_LEN - 1)
		local delta = Vector3.new(goal.X - position.X, 0, goal.Z - position.Z)
		local stepLen = math.min(delta.Magnitude, SWIPE_SLIDE * dt)
		if stepLen > 0.01 then
			local nextXZ = position + delta.Unit * stepLen
			local reach = stepLen + (delta.Unit:Dot(facing) < -0.3 and SNOUT_LEN - 1 or 2)
			if workspace:Raycast(position + Vector3.new(0, 0.6, 0), delta.Unit * reach, solidParams) then
				nextXZ = position
			elseif waterAt(nextXZ.X, nextXZ.Z) then
				if inTerritory(nextXZ) then
					position = Vector3.new(nextXZ.X, position.Y, nextXZ.Z)
				end
			else
				local g, hit = groundY(Vector3.new(nextXZ.X, position.Y + 2, nextXZ.Z), nil)
				if g and hit and hit.Normal.Y > 0.6 and math.abs((g + BODY_UP) - position.Y) < 1.6 then
					position = Vector3.new(nextXZ.X, damp(position.Y, g + BODY_UP, 8, dt), nextXZ.Z)
				end
			end
		end
	end
	if medium == "water" then
		local depth = (info and info.inWater) and swimDepthFor(info) or LURK_DEPTH
		local goalY = math.max(surfaceY - depth, floorY(position.X, position.Z) + FLOOR_CLEAR)
		position = Vector3.new(position.X, damp(position.Y, goalY, 4, dt), position.Z)
	end
	jawGoal = (t > 0.02 and t < 0.42 and not bitten) and math.rad(55) or 0
	if t > 0.05 and t < 0.6 and info then
		checkBite(info, "snap")
	end
	if t > 0.8 then
		if DEBUG_STRIKES then
			print(string.format("[Croc] swipe: %s | closest jaw gap %.2f bit=%s", strikeInfo, strikeGap, tostring(bitten)))
		end
		if bitten then
			swipeMisses = 0

			huntCooldown = HUNT_COOLDOWN
			if medium == "water" and info and info.inWater then
				rollT = 0
				setState("roll")
			else
				setState("retreat", 1)
				if hasClips then
					playClip("Swim", 1.4, 0.2)
				end
			end
		elseif not noteMiss() then
			huntCooldown = 0.6
			setState("wait", rng:NextNumber(10, 18))
			if hasClips then
				playClip("Swim", 0.05, 0.4)
			end
		end
	end
end

local function updateRoll(dt)
	rollT += dt
	local k = smooth(rollT / 1.1)
	rollAngle = k * math.pi * 4
	hold(dt, math.max(PURSUE_DEPTH, surfaceY - position.Y))
	jawGoal = math.rad(20)
	if rollT >= 1.1 then
		rollT = -1
		rollAngle = 0
		setState("retreat", 0.5)
		if hasClips then
			playClip("Swim", 1.4, 0.2)
		end
	end
end

local function updateRetreat(dt, players)
	local away = retreatDir or facing * -1
	local info = prey and findInfo(players, prey)
	if info and not retreatDir then
		away = flatOf(position - info.root.Position)
	end
	if medium == "land" then
		local s = nearestSpot(position)
		local goal = s and s.water or home
		moveStep(dt, goal - position, RUSH_SPEED, 3, HIDE_DEPTH, true)
	else
		local r = moveStep(dt, away, 12, 3, HIDE_DEPTH, false)
		if r == "blocked" and math.abs(signedAngle(facing, away)) < 0.4 then
			retreatDir = flatOf(pickWander() - position)
		end
	end
	stateLeft -= dt
	if stateLeft <= 0 and medium == "water" then
		local wasGiveUp = giveUp
		giveUp = false
		if not wasGiveUp and info and info.inWater and info.bodyDist < SWIMMER_RANGE then

			setState("pursue", 15)
			if hasClips then
				playClip("Swim", 1.6, 0.25)
			end
		else
			startHide(wasGiveUp and rng:NextNumber(2.5, 4) or rng:NextNumber(6, 12))
		end
	end
end


local function updateHaulout(dt, players)
	if not spot then
		startCruise()
		return
	end
	for _, info in ipairs(players) do
		if flatDist(info.root.Position, spot.rest) < NOTICE_RANGE then
			startLurk(rng:NextNumber(10, 20))
			return
		end
	end
	local goal = state == "haulout" and spot.water or spot.rest
	local toGoal = Vector3.new(goal.X - position.X, 0, goal.Z - position.Z)
	if state == "haulout" then
		if hasClips and anim.name ~= "Swim" then
			playClip("Swim", 0.6, 0.4)
		end
		if toGoal.Magnitude < 3 then
			setState("walkin")
			return
		end
		local r = moveStep(dt, toGoal, CRUISE_SPEED, 1, toGoal.Magnitude < 10 and LURK_DEPTH or 1.2, false)

		if r == "blocked" and stateTime > 20 then
			startCruise()
		end
		if stateTime > 45 then
			startCruise()
		end
	end
end

local function applyPose(dt)
	local pose = clipPose(dt)
	local striking = state == "swipe" or state == "snap"
	jawOpen = damp(jawOpen, jawGoal, striking and 14 or 8, dt)
	neckRaise = damp(neckRaise, neckGoal, striking and 10 or 4, dt)
	headYaw = damp(headYaw, headYawGoal, striking and 14 or 3, dt)
	local function add(name, cf)
		if allBones[name] then
			pose[name] = (pose[name] or CFrame.new()) * cf
		end
	end
	if jawOpen > 0.005 then
		add("joint1_M", CFrame.fromAxisAngle(Vector3.new(0, 0, -1), jawOpen))
	end
	if math.abs(neckRaise) > 0.002 or math.abs(headYaw) > 0.002 then
		for name, share in pairs({ Neck_M = 0.5, Neck1_M = 0.3, Neck2_M = 0.2 }) do
			local r = rig[name]
			if r then
				add(name, CFrame.fromAxisAngle(r.up, headYaw * share) * CFrame.fromAxisAngle(r.side, neckRaise * share))
			end
		end
	end
	for name, bone in pairs(allBones) do
		bone.Transform = pose[name] or CFrame.new()
	end
end

local function updatePitch(dt)
	local goal = 0
	if medium == "land" then
		local front = groundY(position + facing * 5, position.Y - BODY_UP)
		local back = groundY(position - facing * 5, position.Y - BODY_UP)
		goal = math.clamp(math.atan2(front - back, 10), -0.45, 0.45)
		local avg = (front + back) / 2 + BODY_UP
		if position.Y < avg then
			position = Vector3.new(position.X, damp(position.Y, avg, 8, dt), position.Z)
		end
	elseif state == "lunge" and not waterLunge then
		goal = 0.12
	else
		local vy = (position.Y - lastPitchY) / math.max(dt, 1e-3)
		goal = math.clamp(math.atan2(vy, math.max(speed, 2)), -0.5, 0.5)
	end
	lastPitchY = position.Y
	pitch = damp(pitch, goal, 5, dt)
end

RunService.PreRender:Connect(function(dt)
	dt = math.min(dt, 0.1)
	clock += dt
	stateTime += dt
	refreshFilter(dt)
	chargeAgain -= dt
	huntCooldown -= dt
	if not biteRemote then
		biteRemote = model:FindFirstChild("Bite")
	end
	local provoked, provokedId = readProvoked()
	local _ = provokedId
	do -- (an arrow landed near it on land: it rushes into the water)
		local spookSpot = Relocate.claim(model, position)
		if spookSpot and not provoked and medium == "land" and state == "bask" then
			goWater(true)
		end
	end
	local players = sensePlayers()
	territoryBonus = (state == "pursue" or state == "lunge" or state == "swipe" or state == "roll" or state == "stalk" or state == "wait" or state == "retreat") and HUNT_MARGIN or 0

	ensureWater()
	updateMedium()
	jawGoal, neckGoal, headYawGoal = 0, 0, 0

	if state == "lunge" then
		updateLunge(dt, players)
	elseif state == "roll" then
		updateRoll(dt)
	elseif state == "retreat" then
		updateRetreat(dt, players)
	elseif state == "haulout" then
		updateHaulout(dt, players)
	elseif state == "swipe" then
		updateSwipe(dt, players)
	elseif medium == "land" or state == "walkin" or state == "towater" or state == "rush" or state == "charge" or state == "snap" or state == "bask" or state == "threat" then
		updateLand(dt, players, provoked)
		updateMedium()
		if medium == "water" and (state == "towater" or state == "rush") then
			local waterDepth = surfaceY - position.Y
			if waterDepth > 0.2 or flatDist(position, target) < 4 then
				swimTotal = 0
				swimGoal = rng:NextNumber(SWIM_TIME_MIN, SWIM_TIME_MAX)
				if state == "rush" then
					huntCooldown = 1.5
					setState("retreat", 1.2)
					retreatDir = facing
					giveUp = true
					if hasClips then
						playClip("Swim", 1.4, 0.3)
					end


				elseif rng:NextNumber() < SHORE_LURK_CHANCE then
					target = nil
					shoreLurk = true
					setState("shoreswim")
				else
					startCruise()
				end
			end
		end
	else
		updateWater(dt, players, provoked)
	end
	local moving = state == "retreat" or state == "towater" or state == "rush" or state == "pursue" or state == "stalk" or state == "cruise" or state == "haulout" or state == "walkin" or state == "shoreswim"
	unstickLeft -= dt
	if moving and (position - stuckPos).Magnitude < 0.3 then
		stuckT += dt
		if stuckT > 2.5 then
			stuckT = 0
			unstickLeft = 2
			if medium == "water" then
				huntCooldown = math.max(huntCooldown, 1.5)
				startCruise()
			end
		end
	else
		stuckT = 0
		stuckPos = position
	end
	updateMedium()

	if hasClips then
		local landClip
 = anim.name == "Walk" or anim.name == "Idle"
		local special = state == "lunge" or state == "charge" or state == "snap" or state == "roll" or state == "swipe"

		if not special then
			if medium == "water" and landClip and (surfaceY - position.Y) > 0.15 then
				playClip("Swim", math.max(0.3, speed * 0.15), 0.35)
			elseif medium == "land" and anim.name == "Swim" then
				playClip(speed > 0.6 and "Walk" or "Idle", speed > 0.6 and math.max(0.4, speed / WALK_SPEED) or 0, 0.35)
			end
		end
	end
	updatePitch(dt)
	applyPose(dt)
	body.CFrame = (bodyCFrame()) + Vector3.yAxis * GroundContact.offset(model)
	pushPlayer()

	snd.update()
	local doing = medium .. ":" .. state
	if doing ~= lastDoing then
		lastDoing = doing
		model:SetAttribute("Doing", doing)
	end
	debugAge += dt
	if debugAge > 0.5 then
		debugAge = 0
		model:SetAttribute("Brain", string.format("water=%s spots=%d prey=%s provoked=%s cooldown=%.0f", tostring(waterReady), #spots, prey and prey.Parent and prey.Parent.Name or "none", tostring(provoked ~= nil), math.max(huntCooldown, 0)))
	end
end)
