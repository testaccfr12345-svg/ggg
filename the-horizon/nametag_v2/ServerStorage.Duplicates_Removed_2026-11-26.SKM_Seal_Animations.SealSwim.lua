-- (keeps its drawn body on the ground once it keeps still: asleep, lying, sitting, standing - AnimalGroundContact)
local GroundContact = require(game:GetService("ReplicatedStorage"):WaitForChild("AnimalGroundContact"))
-- (leg shot: it limps; an arrow landing near it: it runs off and settles somewhere new - AnimalRelocate)
local Relocate = require(game:GetService("ReplicatedStorage"):WaitForChild("AnimalRelocate"))
local RunService = game:GetService("RunService")
local Players = game:GetService("Players")
local Debris = game:GetService("Debris")

local model = script.Parent
local body = model:WaitForChild("Seal")
local terrain = workspace.Terrain

local WANDER_RADIUS = 30
local DETECT_RANGE = 40
local ORBIT_RADIUS = 8
local CRUISE_SPEED = 5
local CURIOUS_SPEED = 9
local DART_SPEED = 20
local MARGIN = 3
local INTEREST_CHANCE = 0.85
local PERSONAL_SPACE = 6
local DEFAULT_TERRITORY = 120
local NOSE_LEN = 5.6
local BODY_CLEAR = 1.3
local FLOOR_CLEAR = 2
local REST_DEPTH = 0.9
local GLIDE_DRAG = 0.25
local PIVOT = Vector3.new(0, -1.6, 0.2)
local TRIM = math.rad(-8)
local BODY_SPHERES = {
	{ -4.6, 0.85, 0.7 }, { -3.4, 0.75, 0.8 }, { -2.2, 0.5, 1 }, { -1, 0.1, 1.25 },
	{ 0.3, 0, 1.25 }, { 1.6, -0.1, 1 }, { 2.9, -0.4, 0.7 }, { 4, -0.7, 0.5 },
}
local BODY_UP = 2.6
local WALK_SPEED = 2.2
local RUN_SPEED = 7.5
local ALERT_RANGE = 22
local FLEE_RANGE = 8
local LINGER_RANGE = 14
local LINGER_TIME = 5
local CROUCH_SPEED = 9
local CROUCH_NOTICE_RANGE = 9
local CROUCH_FLEE_RANGE = 5
local CROUCH_WAKE_RANGE = 3
local SLEEP_HEAR_RANGE = 16
local NAP_MIN, NAP_MAX = 15, 35
local TOUCH_BONES = { "Root_M", "Spine1_M", "Chest_M", "Neck1_M", "Head_M" }
local TOUCH_RADIUS = 1.9
local DEFEND_RANGE = 18
local WARY_RANGE = 32
local ATTACK_SWIM_SPEED = 15
local BITE_LUNGE_SPEED = 24
local BITE_COOLDOWN = 1.4
local BITE_KNOCK = 18
local REST_MIN, REST_MAX = 5, 10
local HAULOUT_CHANCE = 0.85
local LAND_TIME_MIN, LAND_TIME_MAX = 60, 150
local SWIM_TIME_MIN, SWIM_TIME_MAX = 25, 50
local CALM_TIME_MIN, CALM_TIME_MAX = 8, 14
local SAFE_RANGE = 40
local WATCH_RANGE = 45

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
	return flat.Magnitude > 0.01 and flat.Unit or Vector3.new(0, 0, -1)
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

local X_AXIS, Y_AXIS, Z_AXIS = Vector3.xAxis, Vector3.yAxis, Vector3.zAxis
local rig = {}
for _, name in ipairs({
	"Spine1_M", "Chest_M", "Neck_M", "Neck1_M", "Head_M", "Jaw_M",
	"Shoulder_L", "Shoulder_R", "Hip_L", "Hip_R",
}) do
	local bone = body:FindFirstChild(name, true)
	if bone and bone:IsA("Bone") then
		local rest = body.CFrame:ToObjectSpace(bone.WorldCFrame)
		rig[name] = {
			bone = bone,
			x = rest:VectorToObjectSpace(X_AXIS),
			y = rest:VectorToObjectSpace(Y_AXIS),
			z = rest:VectorToObjectSpace(Z_AXIS),
		}
	end
end

local function setBone(name, yaw, lift, pitch)
	local r = rig[name]
	if r then
		r.bone.Transform = CFrame.fromAxisAngle(r.y, yaw) * CFrame.fromAxisAngle(r.z, lift) * CFrame.fromAxisAngle(r.x, pitch)
	end
end

local function rigPose(name, yaw, lift, pitch)
	local r = rig[name]
	return CFrame.fromAxisAngle(r.y, yaw) * CFrame.fromAxisAngle(r.z, lift) * CFrame.fromAxisAngle(r.x, pitch)
end

local allBones = {}
for _, bone in ipairs(body:GetDescendants()) do
	if bone:IsA("Bone") then
		allBones[bone.Name] = bone
	end
end

local glidePose = {
	Spine1_M = rigPose("Spine1_M", 0, 0, 0),
	Chest_M = rigPose("Chest_M", 0, 0, math.rad(-30)),
	Neck_M = rigPose("Neck_M", 0, 0, math.rad(-50)),
	Neck1_M = rigPose("Neck1_M", 0, 0, math.rad(-13)),
	Head_M = rigPose("Head_M", 0, 0, math.rad(74)),
	Shoulder_L = rigPose("Shoulder_L", math.rad(80), math.rad(38), 0),
	Shoulder_R = rigPose("Shoulder_R", -math.rad(80), -math.rad(38), 0),
	Hip_L = rigPose("Hip_L", math.rad(77), math.rad(4), 0),
	Hip_R = rigPose("Hip_R", -math.rad(77), -math.rad(4), 0),
}

local clips = {}
do
	local ok, data = pcall(function()
		return require(model:WaitForChild("SealLandClips", 10))
	end)
	if ok and data then
		for clipName, clip in pairs(data.clips) do
			local frames = {}
			for boneName, nums in pairs(clip.data) do
				local list = {}
				for i = 1, #nums, 7 do
					table.insert(list, CFrame.new(nums[i], nums[i + 1], nums[i + 2], nums[i + 3], nums[i + 4], nums[i + 5], nums[i + 6]))
				end
				frames[boneName] = list
			end
			clips[clipName] = { length = clip.length, loop = clip.loop, count = clip.frames, frames = frames }
		end
	end
end
local hasLandClips = clips.Sit ~= nil and clips.Walk ~= nil and clips.Run ~= nil and clips.LieDown ~= nil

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

local anim = { name = "Sit", t = 0, speed = 1, prevName = nil, prevT = 0, prevSpeed = 1, fade = 1, fadeTime = 0.3 }

local function playClip(name, speed, fadeTime, startT)
	if anim.name == name and not startT then
		anim.speed = speed
		return
	end
	anim.prevName, anim.prevT, anim.prevSpeed = anim.name, anim.t, anim.speed
	anim.name, anim.t, anim.speed = name, startT or 0, speed
	anim.fade, anim.fadeTime = 0, math.max(fadeTime, 0.01)
end

local function clipDone()
	local clip = clips[anim.name]
	if not clip or clip.loop then
		return false
	end
	return (anim.speed >= 0 and anim.t >= clip.length) or (anim.speed < 0 and anim.t <= 0)
end

local function landPose(dt)
	anim.t += dt * anim.speed
	anim.prevT += dt * anim.prevSpeed
	anim.fade = math.min(1, anim.fade + dt / anim.fadeTime)
	local out = {}
	if anim.fade < 1 and anim.prevName and clips[anim.prevName] then
		sampleClip(clips[anim.prevName], anim.prevT, out, 1)
		sampleClip(clips[anim.name], anim.t, out, smooth(anim.fade))
	else
		sampleClip(clips[anim.name], anim.t, out, 1)
	end
	return out
end

local function applyBlend(landT, landW)
	for boneName, bone in pairs(allBones) do
		local swimCF = glidePose[boneName] or CFrame.new()
		local landCF = landT[boneName] or CFrame.new()
		if landW >= 1 then
			bone.Transform = landCF
		elseif landW <= 0 then
			bone.Transform = swimCF
		else
			bone.Transform = swimCF:Lerp(landCF, landW)
		end
	end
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

local startOnLand = not isWater(start) and not isWater(start - Vector3.new(0, 3, 0))
local surfaceY = start.Y
local SWIM_TOP = surfaceY - 1.4
local waterReady = false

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

local function territoryRange()
	local value = model:GetAttribute("Territory")
	return typeof(value) == "number" and value > 0 and value or DEFAULT_TERRITORY
end

local home = Vector3.new(start.X, SWIM_TOP - 2, start.Z)

local function flatFromHome(p)
	return math.sqrt((p.X - home.X) ^ 2 + (p.Z - home.Z) ^ 2)
end

local function isSwimmable(p)
	if waterReady and flatFromHome(p) > territoryRange() then
		return false
	end
	return isWater(p) and isWater(p - Vector3.new(0, MARGIN, 0)) and isWater(Vector3.new(p.X, math.min(p.Y, surfaceY - 1), p.Z))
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
	for push = 24, 0, -2 do
		local p = found + out * push
		for _, dy in ipairs({ -3, -6, -9, -12 }) do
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
	SWIM_TOP = surf - 1.4
	local h = Vector3.new(w.X, SWIM_TOP - 2, w.Z)
	for _ = 1, 40 do
		if isWater(h) and isWater(h - Vector3.new(0, MARGIN, 0)) then
			break
		end
		h -= Vector3.new(0, 0.5, 0)
	end
	home = h
	waterReady = true
	return true
end

setupWater(start)
local position = home

local function waterPointNear(p)
	local q = Vector3.new(p.X, math.clamp(p.Y, home.Y - 20, SWIM_TOP - 0.5), p.Z)
	if isSwimmable(q) then
		return q
	end
	for _, depth in ipairs({ 2, 4, 6, 9 }) do
		local d = Vector3.new(p.X, SWIM_TOP - depth, p.Z)
		if isSwimmable(d) then
			return d
		end
	end
	local toHome = home - Vector3.new(p.X, home.Y, p.Z)
	if toHome.Magnitude < 0.1 then
		return nil
	end
	for step = 4, 40, 4 do
		local s = Vector3.new(p.X, home.Y, p.Z) + toHome.Unit * step
		if isSwimmable(s) then
			return s
		end
	end
	return nil
end

local function groundAt(p)
	local hit = workspace:Raycast(Vector3.new(p.X, p.Y + 6, p.Z), Vector3.new(0, -14, 0), solidParams)
	if hit and not isWater(hit.Position + Vector3.new(0, 0.6, 0)) then
		return hit
	end
	return nil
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
			if not isWater(Vector3.new(p.X, surfaceY - 1.5, p.Z)) then
				edge = d
				break
			end
		end
		if edge then
			local ok = true
			local restHits = {}
			for _, extra in ipairs({ REST_MIN, (REST_MIN + REST_MAX) / 2, REST_MAX }) do
				local p = home + dir * (edge + extra)
				local hit = workspace:Raycast(Vector3.new(p.X, surfaceY + 30, p.Z), Vector3.new(0, -60, 0), solidParams)
				if not hit or hit.Normal.Y < 0.85 or hit.Position.Y < surfaceY - 1 or hit.Position.Y > surfaceY + 3.5 or isWater(hit.Position + Vector3.new(0, 0.6, 0)) then
					ok = false
					break
				end
				table.insert(restHits, hit.Position)
			end
			if ok and math.abs(restHits[1].Y - restHits[3].Y) > 1.2 then
				ok = false
			end
			local edgeHit
			if ok then
				local p = home + dir * (edge + 1.5)
				edgeHit = workspace:Raycast(Vector3.new(p.X, surfaceY + 30, p.Z), Vector3.new(0, -60, 0), solidParams)
				if not edgeHit or edgeHit.Position.Y < surfaceY - 2.5 or edgeHit.Position.Y > surfaceY + 3 then
					ok = false
				end
			end
			if ok and workspace:Spherecast(restHits[2] + Vector3.new(0, 3.2, 0), 2, Vector3.new(0, 0.1, 0), solidParams) then
				ok = false
			end
			if ok and flatFromHome(restHits[3]) <= territoryRange() + 10 then
				local water
				for back = 4, 16, 2 do
					local p = home + dir * (edge - back)
					local q = Vector3.new(p.X, SWIM_TOP - 0.8, p.Z)
					if isWater(q) and isWater(q - Vector3.new(0, 2, 0)) then
						water = q
						break
					end
				end
				if water then
					table.insert(found, {
						dir = dir,
						water = water,
						edge = edgeHit.Position,
						rest = restHits[rng:NextInteger(1, 3)] + Vector3.new(rng:NextNumber(-1, 1), 0, rng:NextNumber(-1, 1)),
					})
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
		if isWater(Vector3.new(p.X, surfaceY - 1.5, p.Z)) then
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
	for extra = 4, 20, 2 do
		local p = pos + toWater * (edgeD + extra)
		local q = Vector3.new(p.X, SWIM_TOP - 0.8, p.Z)
		if isWater(q) and isWater(q - Vector3.new(0, 2, 0)) then
			water = q
			break
		end
	end
	if not edgeHit or not water then
		return nil
	end
	local rest = pos
	local restDist = rng:NextNumber(REST_MIN, REST_MAX)
	if edgeD > restDist + 1 then
		local side = Vector3.new(-toWater.Z, 0, toWater.X) * rng:NextNumber(-2, 2)
		local rp = pos + toWater * (edgeD - restDist) + side
		local restHit = workspace:Raycast(Vector3.new(rp.X, surfaceY + 30, rp.Z), Vector3.new(0, -60, 0), solidParams)
		if restHit and restHit.Normal.Y > 0.7 and not isWater(restHit.Position + Vector3.new(0, 0.6, 0)) then
			rest = restHit.Position
		end
	end
	return { dir = -toWater, water = water, edge = edgeHit.Position, rest = rest }
end

scanSpots()

local moveDir = flatOf(body.CFrame.LookVector)
local speed = 0
local roll = 0

local state = "cruise"
local stateTime = 0
local target = home
local friend = nil
local interestLeft = 0
local boredLeft = 0
local orbitSide = 1
local breathLeft = rng:NextNumber(12, 25)
local surfacePhase = "rise"
local restLeft = 0
local restFor = 5
local diveLeft = 0
local lookTarget = nil
local returnTo = "cruise"
local avoidLeft = 0
local avoidDir = Vector3.new(0, 0, -1)
local dartLeft = 0
local shyLeft = 0
local curiousMode = "orbit"
local modeLeft = 0
local stareIn = rng:NextNumber(5, 10)
local rollIn = rng:NextNumber(6, 12)
local spinLeft = 0
local shoreWait = 0
local upright = 0
local scull = 0
local extraPitch = 0
local headTilt = 0
local look = 0
local flipYaw = math.rad(80)
local flipDown = math.rad(38)
local strokeU = 0
local stroking = false
local glideLeft = 0
local turnSmooth = 0
local checkTimer = 0
local wallHits = 0
local dartFrom = nil
local spinSide = 1
local clock = 0
local jawOpen = 0
local barkLeft = rng:NextNumber(2, 4)
local localPlayer = Players.LocalPlayer

local mode = "water"
local spot = nil
local landPos = home
local landUp = Vector3.yAxis
local facing = moveDir
local landState = "walkin"
local landTimer = 0
local landTotal = 0
local lingerTime = 0
local fleeFrom = nil
local transT, transDur = 0, 1
local transFrom, transTo = CFrame.new(), CFrame.new()
local landW = 0
local pendingWatch = nil
local haulTimer = rng:NextNumber(20, 40)
local wantShore = false
local calmTime = 0
local calmNeed = 10
local fledFrom = nil
local nextRescan = 0
local rescanning = false
local lastPick = "none"
local breathePhase = 0
local restGoal = 90
local slideFleeing = false
local lastDoing = nil
local headLook, headLookGoal, headLookIn = 0, 0, 1
local provoked = nil
local debugAge = 0
local provokedId = nil
local attackPhase = "approach"
local attackTime = 0
local nextBite = 0
local biteRecoil = Vector3.new(0, 0, -1)
local biteRemote = model:FindFirstChild("Bite")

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
	if waterReady and flatFromHome(root.Position) > territoryRange() + 30 then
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

local function bodyParts(character)
	local parts = {}
	for _, part in ipairs(character:GetChildren()) do
		if part:IsA("BasePart") and part.Name ~= "HumanoidRootPart" and part.Transparency < 1 then
			table.insert(parts, part)
		end
	end
	return parts
end

local function sphereVsPart(center, radius, part)
	local rel = part.CFrame:PointToObjectSpace(center)
	local half = part.Size / 2
	local clamped = Vector3.new(math.clamp(rel.X, -half.X, half.X), math.clamp(rel.Y, -half.Y, half.Y), math.clamp(rel.Z, -half.Z, half.Z))
	local gap = rel - clamped
	local dist = gap.Magnitude
	if dist >= radius then
		return 0
	end
	local normal
	if dist > 1e-3 then
		normal = part.CFrame:VectorToWorldSpace(gap / dist)
	else
		normal = (part.Position - center).Magnitude > 1e-3 and (part.Position - center).Unit or Vector3.yAxis
		normal = -normal
	end
	return radius - dist, -normal
end

local function pushPlayer(base, velocity)
	local root = myCharacter()
	if not root then
		return
	end
	if (root.Position - position).Magnitude > 11 then
		return
	end
	local deepest, normal = 0, nil
	local parts = bodyParts(root.Parent)
	for _, sphere in ipairs(BODY_SPHERES) do
		local center = base:PointToWorldSpace(Vector3.new(0, sphere[2], sphere[1]))
		for _, part in ipairs(parts) do
			local pen, n = sphereVsPart(center, sphere[3], part)
			if pen > deepest then
				deepest, normal = pen, n
			end
		end
	end
	if normal then
		if not workspace:Raycast(root.Position, normal * (deepest + 3.2), solidParams) then
			root.CFrame += normal * deepest
		end
		local v = root.AssemblyLinearVelocity
		local along = v:Dot(normal)
		local want = math.max(velocity:Dot(normal), 0) + 3
		if along < want then
			root.AssemblyLinearVelocity = v + normal * (want - along)
		end
	end
end

-- ============================================================================================
-- WATER EFFECTS (2026-11-20, same look as the hippo's): one set of particle emitters for this seal (moved to where each puff is wanted and
-- emitted there): spray droplets, mist / foam, flat ripple rings on the surface, drips off a wet hide. Only within
-- HFX_RANGE of the camera.
-- ============================================================================================
local HFX_RANGE = 160
local HFX = {}
do
	local function make(name, props)
		local att = Instance.new("Attachment")
		att.Name = "SealFx_" .. name
		local e = Instance.new("ParticleEmitter")
		e.Enabled = false
		for k, v in pairs(props) do
			e[k] = v
		end
		e.Parent = att
		att.Parent = workspace.Terrain
		return { att = att, e = e, size = props.Size }
	end
	local NS, NK = NumberSequence.new, NumberSequenceKeypoint.new
	local SMOKE = "rbxasset://textures/particles/smoke_main.dds"
	-- jets: thin white streaks shooting up and out (drawn along their flight)
	HFX.jet = make("Jet", {
		Texture = SMOKE,
		Color = ColorSequence.new(Color3.fromRGB(240, 247, 252)),
		LightEmission = 0.15,
		Orientation = Enum.ParticleOrientation.VelocityParallel,
		Squash = NS(-2),
		Size = NS({ NK(0, 0.38), NK(1, 0.16) }),
		Transparency = NS({ NK(0, 0), NK(0.7, 0.15), NK(1, 1) }),
		Lifetime = NumberRange.new(0.45, 0.8),
		SpreadAngle = Vector2.new(38, 38),
		Acceleration = Vector3.new(0, -60, 0),
		Drag = 0.3,
	})
	-- fine droplets: small round specks flung out
	HFX.drop = make("Drop", {
		Texture = SMOKE,
		Color = ColorSequence.new(Color3.fromRGB(255, 255, 255)),
		LightEmission = 0.15,
		Size = NS({ NK(0, 0.16), NK(1, 0.1) }),
		Transparency = NS({ NK(0, 0), NK(0.8, 0.2), NK(1, 1) }),
		Lifetime = NumberRange.new(0.6, 1.1),
		SpreadAngle = Vector2.new(60, 60),
		Acceleration = Vector3.new(0, -50, 0),
		Drag = 0.4,
	})
	-- the core: dense white water thrown up in a column that collapses back
	HFX.sheet = make("Sheet", {
		Texture = SMOKE,
		Color = ColorSequence.new(Color3.fromRGB(255, 255, 255)),
		LightEmission = 0.05,
		Size = NS({ NK(0, 1.4), NK(0.4, 2.8), NK(1, 3.6) }),
		Transparency = NS({ NK(0, 0), NK(0.6, 0.1), NK(1, 1) }),
		Lifetime = NumberRange.new(0.75, 1.05),
		SpreadAngle = Vector2.new(18, 18),
		Acceleration = Vector3.new(0, -36, 0),
		Drag = 0.2,
		Rotation = NumberRange.new(0, 360),
		RotSpeed = NumberRange.new(-40, 40),
	})
	-- foam: a white patch lying on the water, spreading and thinning out
	HFX.foam = make("Foam", {
		Texture = SMOKE,
		Color = ColorSequence.new(Color3.fromRGB(245, 250, 252)),
		LightEmission = 0.1,
		Orientation = Enum.ParticleOrientation.VelocityPerpendicular,
		Size = NS({ NK(0, 3), NK(1, 10) }),
		Transparency = NS({ NK(0, 0.15), NK(0.5, 0.45), NK(1, 1) }),
		Lifetime = NumberRange.new(1.4, 2),
		Speed = NumberRange.new(0.01),
		SpreadAngle = Vector2.new(0, 0),
		Rotation = NumberRange.new(0, 360),
	})
	-- mist: a soft cloud that hangs a moment
	HFX.mist = make("Mist", {
		Texture = SMOKE,
		Color = ColorSequence.new(Color3.fromRGB(235, 242, 247)),
		LightEmission = 0,
		Size = NS({ NK(0, 2), NK(1, 5.5) }),
		Transparency = NS({ NK(0, 0.6), NK(0.5, 0.8), NK(1, 1) }),
		Lifetime = NumberRange.new(1, 1.6),
		SpreadAngle = Vector2.new(70, 70),
		Acceleration = Vector3.new(0, -1, 0),
		Drag = 2.5,
		Rotation = NumberRange.new(0, 360),
		RotSpeed = NumberRange.new(-30, 30),
	})
	-- ripple rings: flat on the water, spreading out and fading
	HFX.ring = make("Ring", {
		Texture = "rbxasset://textures/particles/explosion01_shockwave_main.dds",
		-- (the shockwave texture is drawn for glow blending - black is see-through - so it's fully light-emitting, in a
		-- soft blue-grey so it shows as a pale ring on the water, not a glow)
		Color = ColorSequence.new(Color3.fromRGB(125, 145, 160)),
		LightEmission = 1,
		Orientation = Enum.ParticleOrientation.VelocityPerpendicular,
		Size = NS({ NK(0, 1.2), NK(1, 8) }),
		Transparency = NS({ NK(0, 0.15), NK(0.55, 0.55), NK(1, 1) }),
		Lifetime = NumberRange.new(1.4, 2.0),
		Speed = NumberRange.new(0.01),
		SpreadAngle = Vector2.new(0, 0),
		Rotation = NumberRange.new(0, 360),
	})
	-- drips running off a wet hide
	HFX.drip = make("Drip", {
		Texture = SMOKE,
		Color = ColorSequence.new(Color3.fromRGB(235, 245, 252)),
		LightEmission = 0.1,
		Size = NS({ NK(0, 0.14), NK(1, 0.09) }),
		Transparency = NS({ NK(0, 0.1), NK(1, 0.9) }),
		Lifetime = NumberRange.new(0.35, 0.6),
		Speed = NumberRange.new(0, 1),
		EmissionDirection = Enum.NormalId.Bottom,
		SpreadAngle = Vector2.new(15, 15),
		Acceleration = Vector3.new(0, -40, 0),
	})
	local function scaled(seq, k)
		local kp = {}
		for _, p in ipairs(seq.Keypoints) do
			table.insert(kp, NumberSequenceKeypoint.new(p.Time, p.Value * k, p.Envelope * k))
		end
		return NumberSequence.new(kp)
	end
	-- emit n particles of a kind at a spot (scale: size; speed: min, max; dir: the way they're thrown, default up)
	function HFX.emit(kind, at, n, scale, smin, smax, dir)
		local f = HFX[kind]
		local cam = workspace.CurrentCamera
		if not f or n <= 0 or (cam and (cam.CFrame.Position - at).Magnitude > HFX_RANGE) then
			return
		end
		f.att.WorldCFrame = dir and CFrame.lookAt(at, at + dir) * CFrame.Angles(-math.pi / 2, 0, 0) or CFrame.new(at)
		f.e.Size = scale and scale ~= 1 and scaled(f.size, scale) or f.size
		if smin then
			f.e.Speed = NumberRange.new(smin, smax or smin)
		end
		f.e:Emit(math.floor(n + 0.5))
	end
end
-- the ground's own colour for a flick of sand / dirt off a flipper (nothing off grass or rock)
local SAND_FLICK = { [Enum.Material.Sand] = true, [Enum.Material.Ground] = true, [Enum.Material.Mud] = true, [Enum.Material.Salt] = true, [Enum.Material.Sandstone] = true }
HFX.dust = (function()
	local att = Instance.new("Attachment")
	att.Name = "SealFx_Dust"
	local e = Instance.new("ParticleEmitter")
	e.Enabled = false
	e.Texture = "rbxasset://textures/particles/smoke_main.dds"
	e.LightEmission = 0
	e.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.35), NumberSequenceKeypoint.new(1, 1.1) })
	e.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.35), NumberSequenceKeypoint.new(1, 1) })
	e.Lifetime = NumberRange.new(0.4, 0.7)
	e.SpreadAngle = Vector2.new(50, 50)
	e.Acceleration = Vector3.new(0, -8, 0)
	e.Drag = 2
	e.Parent = att
	att.Parent = workspace.Terrain
	return { att = att, e = e, size = e.Size }
end)()

local function puff(at, count, size, up)
	local attachment = Instance.new("Attachment")
	attachment.WorldPosition = at
	attachment.Parent = terrain
	local emitter = Instance.new("ParticleEmitter")
	emitter.Texture = "rbxasset://textures/particles/smoke_main.dds"
	emitter.Color = ColorSequence.new(Color3.fromRGB(240, 248, 255))
	emitter.LightEmission = 0.2
	emitter.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, size * 0.4), NumberSequenceKeypoint.new(1, size) })
	emitter.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.3), NumberSequenceKeypoint.new(1, 1) })
	emitter.Lifetime = NumberRange.new(0.5, 1)
	emitter.Speed = NumberRange.new(up * 0.6, up)
	emitter.SpreadAngle = Vector2.new(30, 30)
	emitter.EmissionDirection = Enum.NormalId.Top
	emitter.Acceleration = Vector3.new(0, -up * 0.8, 0)
	emitter.Drag = 1
	emitter.Enabled = false
	emitter.Parent = attachment
	emitter:Emit(count)
	Debris:AddItem(attachment, 2)
end

local function pickWander()
	for _ = 1, 15 do
		local angle = rng:NextNumber(0, math.pi * 2)
		local dist = rng:NextNumber(10, WANDER_RADIUS)
		local p = home + Vector3.new(math.cos(angle) * dist, rng:NextNumber(-6, 0), math.sin(angle) * dist)
		if p.Y <= SWIM_TOP and isSwimmable(p) and isSwimmable((p + position) / 2) and not workspace:Raycast(position, p - position, solidParams) then
			wallHits = 0
			return p
		end
	end
	wallHits = 0
	return home
end

local function findFriend()
	local best, bestDist = nil, DETECT_RANGE
	for _, player in ipairs(Players:GetPlayers()) do
		local character = player.Character
		local root = character and character:FindFirstChild("HumanoidRootPart")
		local humanoid = character and character:FindFirstChildOfClass("Humanoid")
		if root and humanoid and humanoid.Health > 0 then
			local d = (root.Position - position).Magnitude
			if d < bestDist then
				best, bestDist = root, d
			end
		end
	end
	return best
end

local function setState(newState)
	state = newState
	stateTime = 0
end

local function beginSurface(duration, lookAt, after)
	restFor = duration
	lookTarget = lookAt
	returnTo = after
	surfacePhase = "rise"
	setState("surface")
end

local function strokePose(u)
	if u < 0.3 then
		local k = smooth(u / 0.3)
		return 80 - 100 * k, 38 - 68 * k
	elseif u < 0.62 then
		local k = smooth((u - 0.3) / 0.32)
		return -20 + 35 * k, -30 + 85 * k
	elseif u < 0.85 then
		local k = smooth((u - 0.62) / 0.23)
		return 15 + 65 * k, 55 - 17 * k
	end
	return 80, 38
end

local function pushOnLand()
	local root = myCharacter()
	if not root or (root.Position - body.Position).Magnitude > 10 then
		return
	end
	local deepest, normal = 0, nil
	local parts = bodyParts(root.Parent)
	for _, info in ipairs({ { "Root_M", 1.2 }, { "Spine1_M", 1.3 }, { "Chest_M", 1.2 }, { "Neck1_M", 0.8 }, { "Head_M", 0.7 } }) do
		local bone = allBones[info[1]]
		if bone then
			local center = bone.TransformedWorldCFrame.Position
			for _, part in ipairs(parts) do
				local pen, n = sphereVsPart(center, info[2], part)
				if pen > deepest then
					deepest, normal = pen, n
				end
			end
		end
	end
	if normal then
		normal = Vector3.new(normal.X, math.max(normal.Y, 0), normal.Z)
		normal = normal.Magnitude > 0.01 and normal.Unit or Vector3.yAxis
		root.CFrame += normal * deepest
	end
end

local function landCFrame(groundPoint, up, look)
	local forward = look - up * look:Dot(up)
	forward = forward.Magnitude > 0.01 and forward.Unit or flatOf(look)
	local right = forward:Cross(up).Unit
	return CFrame.fromMatrix(groundPoint + up * BODY_UP, right, up, -forward)
end

local function waterCFrame(pivot, dir)
	return CFrame.lookAt(pivot, pivot + dir) * CFrame.Angles(TRIM, 0, 0) * CFrame.new(-PIVOT)
end

local function senseThreat(asleep)
	local best, bestDist, bestRank, bestCrouch = nil, math.huge, 0, false
	for _, player in ipairs(Players:GetPlayers()) do
		local character = player.Character
		local root = character and character:FindFirstChild("HumanoidRootPart")
		local humanoid = character and character:FindFirstChildOfClass("Humanoid")
		if root and humanoid and humanoid.Health > 0 then
			local toMe = landPos - root.Position
			local d = toMe.Magnitude
			local approach = d > 0.1 and root.AssemblyLinearVelocity:Dot(toMe.Unit) or 0
			local crouch = humanoid.WalkSpeed <= CROUCH_SPEED
			if d < 10 then
				local parts = bodyParts(character)
				for _, boneName in ipairs(TOUCH_BONES) do
					local bone = allBones[boneName]
					if bone then
						local center = bone.TransformedWorldCFrame.Position
						for _, part in ipairs(parts) do
							if sphereVsPart(center, TOUCH_RADIUS, part) > 0 then
								d = 0
								break
							end
						end
					end
					if d == 0 then
						break
					end
				end
			end
			local noticeRange, fleeRange
			if crouch then
				noticeRange = asleep and CROUCH_WAKE_RANGE or CROUCH_NOTICE_RANGE
				fleeRange = asleep and CROUCH_WAKE_RANGE or CROUCH_FLEE_RANGE
			else
				noticeRange = asleep and SLEEP_HEAR_RANGE or ALERT_RANGE
				fleeRange = FLEE_RANGE
			end
			local rank = 0
			if d < fleeRange or (not crouch and d < LINGER_RANGE and approach > 8) then
				rank = 3
			elseif d < noticeRange and d < LINGER_RANGE then
				rank = 2
			elseif d < noticeRange then
				rank = 1
			end
			if rank > bestRank or (rank == bestRank and rank > 0 and d < bestDist) then
				best, bestDist, bestRank, bestCrouch = root, d, rank, crouch
			end
		end
	end
	return best, bestDist, bestRank, bestCrouch
end

local function pickSpot(avoid)
	if #spots == 0 then
		return nil
	end
	local fallback = nil
	for _ = 1, 16 do
		local s = spots[rng:NextInteger(1, #spots)]
		local clear = true
		for _, player in ipairs(Players:GetPlayers()) do
			local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
			if root and (root.Position - s.rest).Magnitude < ALERT_RANGE + 6 then
				clear = false
			end
		end
		if clear then
			if not avoid or (s.rest - avoid).Magnitude > 20 then
				return s
			end
			fallback = fallback or s
		end
	end
	return fallback
end

-- ============================================================================================
-- SOUNDS (2026-11-20, made with ElevenLabs - files in "Sounds/Seal"; ids are the uploaded Roblox audio,
-- "rbxassetid://0" = not uploaded yet: skipped). start / stop = the part of the file that is the sound (measured),
-- vol = loudness (Roblox caps a Sound at 10: vol * 0.5 is used). The barks and growls go with the jaw: every time
-- the script opens its mouth (jawOpen = 1) - alarmed on land, watching someone from the surface, startled - it barks;
-- lunging at someone who hit it, it growls.
-- ============================================================================================
local SEAL_SOUNDS = {
	bark = { { id = "rbxassetid://102804054303861", start = 0.58, stop = 1.15, vol = 2.0 }, { id = "rbxassetid://100907182636534", start = 0.04, stop = 1.95, vol = 0.8 } },
	grunt = { { id = "rbxassetid://72612080819807", start = 0.55, stop = 1.68, vol = 3.2 }, { id = "rbxassetid://129434917238650", start = 0.6, stop = 1.83, vol = 5.4 } },
	growl = { { id = "rbxassetid://127730294504880", start = 0.22, stop = 1.72, vol = 1.0 }, { id = "rbxassetid://136939588649394", start = 0.17, stop = 1.8, vol = 1.2 } },
	hurt = { { id = "rbxassetid://71886991574605", start = 0, stop = 0.76, vol = 1.4 }, { id = "rbxassetid://71932555823152", start = 0, stop = 0.34, vol = 2.2 } },
	splash = { { id = "rbxassetid://90029105855610", start = 0, stop = 0.76, vol = 2.5 }, { id = "rbxassetid://111819703038856", start = 0, stop = 0.75, vol = 4.5 } },
	flop = { { id = "rbxassetid://125606239014471", start = 0.85, stop = 1.05, vol = 2.0 }, { id = "rbxassetid://127338790883060", start = 0.52, stop = 0.8, vol = 2.0 } },
	snort = { { id = "rbxassetid://93940979297072", start = 0, stop = 0.25, vol = 1.3 }, { id = "rbxassetid://123670882069579", start = 0, stop = 0.41, vol = 2.0 } },
	snore = { { id = "rbxassetid://90167861593848", start = 0.47, stop = 2.48, vol = 12 }, { id = "rbxassetid://89748740181052", start = 0.33, stop = 2.33, vol = 14 } },
}
-- how far each carries (studs): the bark carries; flipper slaps and snoring only up close
local SEAL_SOUND_RANGE = { bark = 140, grunt = 30, growl = 70, hurt = 90, splash = 60, flop = 22, snort = 35, snore = 18 }
-- the voice: one call at a time (hurt > growl > bark > grunt / snore)
local SEAL_VOICE = { hurt = 5, growl = 4, bark = 3, grunt = 1, snore = 1 }
local snd = { pool = {}, voice = { untilT = 0 }, prevJaw = 0, hitSeen = model:GetAttribute("AttackUntil"), nextSnore = 0, nextGrunt = rng:NextNumber(12, 35), feet = {}, flopAt = 0 }
do
	local preload = {}
	for kind, takes in pairs(SEAL_SOUNDS) do
		snd.pool[kind] = {}
		local range = SEAL_SOUND_RANGE[kind] or 60
		for _, e in ipairs(takes) do
			if e.id and e.id ~= "rbxassetid://0" then
				for _ = 1, kind == "flop" and 3 or 1 do
					local att = Instance.new("Attachment")
					att.Name = "Sound_" .. kind
					att.Parent = body
					local so = Instance.new("Sound")
					so.SoundId = e.id
					so.RollOffMode = Enum.RollOffMode.LinearSquare
					so.RollOffMinDistance = math.min(15, range * 0.15)
					so.RollOffMaxDistance = range
					so.Parent = att
					table.insert(snd.pool[kind], { snd = so, att = att, e = e, busyUntil = 0 })
					table.insert(preload, so)
				end
			end
		end
	end
	task.spawn(function()
		pcall(function()
			game:GetService("ContentProvider"):PreloadAsync(preload)
		end)
	end)
	for _, n in ipairs({ "Wrist_L", "Wrist_R", "Ankle_L", "Ankle_R" }) do
		if allBones[n] then
			table.insert(snd.feet, { bone = allBones[n], desc = 0 })
		end
	end
end
-- ---- the effects: splashes in and out, a breath of spray surfacing, a wake and ripples at the surface (spray off the
-- nose darting along it), a ring going under, ripples floating, drips running off its coat after it hauls out, a
-- flick of sand off a flipper
snd.fxQ = {}
snd.dripUntil, snd.nextWake, snd.nextRing = 0, 0, rng:NextNumber(2, 4)
function snd.splashAt(at, k)
	HFX.emit("foam", Vector3.new(at.X, at.Y + 0.08, at.Z), 2 + 2 * k, 0.4 + 0.35 * k)
	HFX.emit("ring", Vector3.new(at.X, at.Y + 0.06, at.Z), 1, 0.6 + 0.5 * k)
	HFX.emit("sheet", at + Vector3.new(0, 0.3, 0), 6 + 18 * k, 0.4 + 0.35 * k, 6 + 5 * k, 9 + 9 * k)
	HFX.emit("jet", at + Vector3.new(0, 0.4, 0), 18 + 60 * k, 0.6 + 0.2 * k, 9 + 6 * k, 15 + 12 * k)
	HFX.emit("drop", at + Vector3.new(0, 0.4, 0), 14 + 50 * k, 0.9, 5 + 2 * k, 11 + 10 * k)
	HFX.emit("mist", at + Vector3.new(0, 0.8, 0), 1 + 3 * k, 0.5 + 0.3 * k, 2, 4)
	table.insert(snd.fxQ, { t = clock + 0.3, at = at, ring = 0.45 + 0.35 * k })
end
function snd.blowAt(at)
	HFX.emit("drop", at + Vector3.new(0, 0.4, 0), 7, 0.55, 6, 9)
	HFX.emit("mist", at + Vector3.new(0, 0.8, 0), 2, 0.45, 2, 4)
	HFX.emit("ring", Vector3.new(at.X, at.Y + 0.06, at.Z), 1, 0.5)
end
function snd.fx(dt)
	for i = #snd.fxQ, 1, -1 do
		local q = snd.fxQ[i]
		if clock >= q.t then
			table.remove(snd.fxQ, i)
			HFX.emit("ring", Vector3.new(q.at.X, q.at.Y + 0.06, q.at.Z), 1, q.ring)
		end
	end
	if mode == "land" or mode == "climb" then
		if snd.wasWater then
			snd.dripUntil = clock + 4
		end
		snd.wasWater = false
		if clock < snd.dripUntil and rng:NextNumber() < 0.7 * (snd.dripUntil - clock) / 4 then
			local half = body.Size * 0.5
			local p = body.CFrame:PointToWorldSpace(Vector3.new(rng:NextNumber(-half.X, half.X) * 0.8, rng:NextNumber(-half.Y * 0.5, 0), rng:NextNumber(-half.Z, half.Z) * 0.8))
			HFX.emit("drip", p, 1)
		end
		return
	end
	-- (sliding in: the splash right as its head goes into the water, not when the slide ends)
	if mode == "slide" then
		if not snd.slideSplashed then
			local h = snd.head()
			if h.Y < surfaceY + 0.4 and isWater(Vector3.new(h.X, surfaceY - 0.8, h.Z)) then
				snd.slideSplashed = true
				local at = Vector3.new(h.X, surfaceY, h.Z)
				snd.splashAt(at, slideFleeing and 0.8 or 0.55)
				snd.play("splash", slideFleeing and 1.2 or 0.9, at)
			end
		end
		return
	end
	if mode ~= "water" then
		return
	end
	snd.wasWater = true
	local head = snd.head()
	local headUnder = head.Y < surfaceY - 0.3
	local nearTop = position.Y > SWIM_TOP - 1.2
	if headUnder and snd.wasUnder == false and nearTop then
		HFX.emit("ring", Vector3.new(head.X, surfaceY + 0.06, head.Z), 1, 0.7)
		HFX.emit("drop", Vector3.new(head.X, surfaceY + 0.2, head.Z), 4, 0.5, 3, 6)
	end
	snd.wasUnder = headUnder
	if not nearTop then
		return
	end
	local flat = flatOf(moveDir)
	local bow = position + flat * (NOSE_LEN * 0.8)
	bow = Vector3.new(bow.X, surfaceY, bow.Z)
	if speed > 10 then
		-- darting along the top: spray off its nose, rings behind
		if clock >= snd.nextWake then
			snd.nextWake = clock + 0.12
			HFX.emit("drop", bow + Vector3.new(0, 0.2, 0), 3, 0.6, 6, 10, (flat * 0.7 + Vector3.yAxis).Unit)
			HFX.emit("jet", bow + Vector3.new(0, 0.2, 0), 2, 0.5, 8, 12, (flat * 0.6 + Vector3.yAxis).Unit)
			HFX.emit("mist", bow + Vector3.new(0, 0.3, 0), 1, 0.4, 1, 2)
		end
		if clock >= snd.nextRing then
			snd.nextRing = clock + 0.3
			HFX.emit("ring", bow + Vector3.new(0, 0.06, 0), 1, 0.45)
		end
	elseif speed > 1.5 then
		-- swimming along at the surface: a small bow wave, rings spreading behind
		if clock >= snd.nextWake then
			snd.nextWake = clock + 0.5
			HFX.emit("mist", bow + Vector3.new(0, 0.2, 0), 1, 0.3, 1, 1.5)
		end
		if clock >= snd.nextRing then
			snd.nextRing = clock + math.max(0.45, 1.1 - speed * 0.08)
			HFX.emit("ring", bow + Vector3.new(0, 0.06, 0), 1, 0.4)
		end
	elseif not headUnder and clock >= snd.nextRing then
		-- floating, head up: a ripple now and then
		snd.nextRing = clock + rng:NextNumber(2.5, 4.5)
		HFX.emit("ring", Vector3.new(head.X, surfaceY + 0.06, head.Z), 1, 0.35)
	end
end
function snd.head()
	local h = allBones.Head_M
	return h and h.TransformedWorldCFrame.Position or body.Position
end
function snd.play(kind, volMul, at)
	local list = snd.pool[kind]
	if not list or #list == 0 then
		return
	end
	local where = at or snd.head()
	local cam = workspace.CurrentCamera
	if cam and (cam.CFrame.Position - where).Magnitude > (SEAL_SOUND_RANGE[kind] or 60) then
		return
	end
	local prio = SEAL_VOICE[kind]
	local v = snd.voice
	if prio and clock < v.untilT + 0.2 then
		if v.snd and prio > (SEAL_VOICE[v.kind] or 0) then
			-- (the call it cuts in over fades out quickly under it - never a hard stop)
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
	so.PlaybackSpeed = rng:NextNumber(0.94, 1.06)
	local length = ((e.stop or 2) - (e.start or 0)) / so.PlaybackSpeed
	p.busyUntil = clock + length
	p.token = (p.token or 0) + 1
	local token = p.token
	so.TimePosition = e.start or 0
	so:Play()
	if prio then
		v.snd, v.kind, v.untilT = so, kind, clock + length
	end
	-- (a short fade at the end of the sound - no hard cut)
	local fadeT = math.min(0.35, length * 0.3)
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
-- once a frame: a cry when hit; the bark / growl with the open mouth; flipper slaps on land (each flipper as it
-- comes down, from the animation itself); snoring asleep; a lazy grunt now and then resting
function snd.update(dt)
	local hb = model:GetAttribute("AttackUntil")
	if hb ~= snd.hitSeen then
		snd.hitSeen = hb
		snd.play("hurt")
	end
	local head = snd.head()
	local under = mode == "water" and head.Y < surfaceY - 0.3
	if jawOpen > 0.9 and snd.prevJaw < 0.85 then
		if provoked and attackPhase ~= "idle" and mode == "water" then
			snd.play("growl")
		elseif not under then
			snd.play("bark")
		end
	end
	snd.prevJaw = jawOpen
	if mode == "land" and (anim.name == "Walk" or anim.name == "Run") then
		for _, ft in ipairs(snd.feet) do
			local wp = ft.bone.TransformedWorldCFrame.Position
			local rel = wp.Y - landPos.Y
			if ft.prevY and dt > 0 then
				local vy = (rel - ft.prevY) / dt
				if vy > 0.3 then
					ft.desc = 0
				elseif vy < -0.3 then
					ft.desc += ft.prevY - rel
				elseif ft.desc > 0.15 then
					ft.desc = 0
					if clock - snd.flopAt > 0.06 then
						snd.flopAt = clock
						snd.play("flop", anim.name == "Run" and 1.2 or 0.8, wp)
						local g = workspace:Raycast(wp + Vector3.new(0, 1, 0), Vector3.new(0, -3, 0), solidParams)
						if g and g.Instance == workspace.Terrain and SAND_FLICK[g.Material] then
							HFX.dust.e.Color = ColorSequence.new(workspace.Terrain:GetMaterialColor(g.Material):Lerp(Color3.new(0.55, 0.47, 0.36), 0.3))
							HFX.emit("dust", g.Position, anim.name == "Run" and 4 or 2, 1, 1.5, 3)
						end
					end
				end
			end
			ft.prevY = rel
		end
	else
		for _, ft in ipairs(snd.feet) do
			ft.prevY, ft.desc = nil, 0
		end
	end
	if mode == "land" and landState == "sleep" then
		if clock >= snd.nextSnore then
			snd.nextSnore = clock + rng:NextNumber(3.5, 5.5)
			snd.play("snore")
		end
	elseif clock >= snd.nextGrunt then
		snd.nextGrunt = clock + rng:NextNumber(15, 40)
		local resting = (mode == "land" and (landState == "sit" or landState == "look" or landState == "lying")) or (mode == "water" and state == "surface" and surfacePhase == "rest")
		if resting and not provoked and clock > snd.voice.untilT + 4 then
			snd.play("grunt")
		end
	end
end

local function startClimb()
	mode = "climb"
	transT, transDur = 0, 1.1
	transFrom = body.CFrame
	local hit = groundAt(spot.edge) or { Position = spot.edge, Normal = Vector3.yAxis }
	landPos = hit.Position
	landUp = hit.Normal
	facing = flatOf(spot.dir)
	transTo = landCFrame(landPos, landUp, facing)
	playClip("Walk", 1, 0.4, 0)
	snd.splashAt(Vector3.new(position.X, surfaceY, position.Z) + flatOf(moveDir) * 3, 0.35)
	snd.play("splash", 0.5, Vector3.new(position.X, surfaceY, position.Z))
end

local function startSlide(fleeing)
	mode = "slide"
	transT, transDur = 0, fleeing and 0.5 or 0.85
	transFrom = body.CFrame
	local outDir = (-spot.dir + Vector3.new(0, -0.3, 0)).Unit
	transTo = waterCFrame(spot.water, outDir)
	moveDir = outDir
	position = spot.water
	slideFleeing = fleeing
	playClip(fleeing and "Run" or "Walk", fleeing and 1.4 or 1, 0.2)
end

local function finishSlide()
	mode = "water"
	landW = 0
	for _, bone in pairs(allBones) do
		bone.Transform = glidePose[bone.Name] or CFrame.new()
	end
	-- (the splash came already, as the head went in - only if it somehow didn't)
	if not snd.slideSplashed then
		snd.splashAt(Vector3.new(position.X, surfaceY, position.Z), slideFleeing and 0.8 or 0.55)
		snd.play("splash", slideFleeing and 1.2 or 0.9, Vector3.new(position.X, surfaceY, position.Z))
	end
	snd.slideSplashed = false
	haulTimer = rng:NextNumber(SWIM_TIME_MIN, SWIM_TIME_MAX)
	breathLeft = rng:NextNumber(10, 20)
	if fleeFrom and fleeFrom.Parent and slideFleeing then
		speed = DART_SPEED * 0.8
		dartLeft = rng:NextNumber(1.6, 2.4)
		dartFrom = fleeFrom
		shyLeft = rng:NextNumber(10, 16)
		boredLeft = rng:NextNumber(20, 35)
		pendingWatch = fleeFrom
	elseif fleeFrom and fleeFrom.Parent then
		speed = CRUISE_SPEED
		boredLeft = rng:NextNumber(15, 25)
		pendingWatch = fleeFrom
	else
		speed = CRUISE_SPEED
	end
	if fleeFrom then
		wantShore = true
		calmTime = 0
		calmNeed = rng:NextNumber(CALM_TIME_MIN, CALM_TIME_MAX)
		fledFrom = spot and spot.rest or landPos
	end
	fleeFrom = nil
	state = "cruise"
	stateTime = 0
	target = pickWander()
end

local function walkToward(goal, moveSpeed, turn, dt)
	moveSpeed *= Relocate.limpFactor(model) -- (a leg shot: it limps - slower)
	local toGoal = Vector3.new(goal.X - landPos.X, 0, goal.Z - landPos.Z)
	local dist = toGoal.Magnitude
	if dist > 0.05 then
		facing = rotateToward(facing, toGoal.Unit, turn * dt)
		facing = flatOf(facing)
	end
	if dist < 0.6 then
		return true
	end
	local along = math.max(facing:Dot(toGoal.Unit), 0)
	local nextPos = landPos + facing * math.min(moveSpeed * along * dt, dist)
	local wall = workspace:Spherecast(landPos + Vector3.new(0, 2.2, 0), 1, facing * (moveSpeed * dt + 1.2), solidParams)
	if wall and wall.Normal.Y < 0.6 then
		return dist < 2.5
	end
	local hit = workspace:Raycast(nextPos + Vector3.new(0, 6, 0), Vector3.new(0, -14, 0), solidParams)
	if hit and math.abs(hit.Position.Y - landPos.Y) < 1.6 then
		landPos = hit.Position
		landUp = landUp:Lerp(hit.Normal, math.min(1, dt * 6)).Unit
	else
		return dist < 3
	end
	return false
end

local nextWaterTry = 0

local function routeToWater()
	if not waterReady then
		if clock < nextWaterTry then
			return false
		end
		nextWaterTry = clock + 4
		if not setupWater(landPos) then
			return false
		end
		scanSpots()
	end
	if spot and (Vector3.new(spot.rest.X, 0, spot.rest.Z) - Vector3.new(landPos.X, 0, landPos.Z)).Magnitude < 12 then
		return true
	end
	local s = makeSpotFrom(landPos)
	if s then
		table.insert(spots, s)
		spot = s
		return true
	end
	return false
end

local strollTarget = nil
local settleFacing = nil

local function pickStroll(awayFrom)
	for _ = 1, 10 do
		local dir
		if awayFrom then
			dir = flatOf(landPos - awayFrom.Position)
			dir = CFrame.Angles(0, rng:NextNumber(-0.6, 0.6), 0):VectorToWorldSpace(dir)
		else
			local angle = rng:NextNumber(0, math.pi * 2)
			dir = Vector3.new(math.cos(angle), 0, math.sin(angle))
		end
		local p = landPos + dir * rng:NextNumber(awayFrom and 10 or 4, awayFrom and 16 or 10)
		local hit = groundAt(p)
		if hit and hit.Normal.Y > 0.8 and math.abs(hit.Position.Y - landPos.Y) < 3 and not workspace:Raycast(landPos + Vector3.new(0, 2.2, 0), (hit.Position - landPos) + Vector3.new(0, 0, 0), solidParams) then
			return hit.Position
		end
	end
	return nil
end

local function goSit(timeMin, timeMax)
	landState = "sit"
	landTimer = rng:NextNumber(timeMin, timeMax)
	playClip("Sit", 1, 0.4)
end

local function updateLand(dt)
	landTimer -= dt
	landTotal += dt
	local asleep = landState == "sleep" or landState == "lying"
	local threat, dist, rank = senseThreat(asleep)
	if provoked then
		threat, dist, rank = provoked, (provoked.Position - landPos).Magnitude, 3
	elseif snd.spookUntil and clock < snd.spookUntil then
		threat, dist, rank = snd.spook, (snd.spook.Position - landPos).Magnitude, 3
	end

	if landState ~= "runout" and landState ~= "walkout" and landState ~= "flee" and threat then
		if rank >= 3 then
			fleeFrom = threat
			jawOpen = 1
			if routeToWater() then
				landState = "runout"
				playClip("Run", 1.4, 0.2)
			else
				strollTarget = pickStroll(threat)
				if strollTarget then
					landState = "flee"
					playClip("Run", 1.4, 0.2)
				end
			end
		elseif rank == 2 then
			lingerTime += dt
			if lingerTime > LINGER_TIME then
				lingerTime = 0
				fleeFrom = threat
				if routeToWater() then
					landState = "walkout"
					playClip("Walk", 1.2, 0.4)
				else
					strollTarget = pickStroll(threat)
					if strollTarget then
						landState = "stroll"
						playClip("Walk", 1.2, 0.4)
					end
				end
			end
		else
			lingerTime = math.max(0, lingerTime - dt)
		end
	end

	local alert = threat ~= nil and rank >= 1
	if landState == "walkin" then
		if walkToward(spot.rest, WALK_SPEED, 1.6, dt) then
			goSit(5, 9)
			settleFacing = CFrame.Angles(0, rng:NextNumber(-1.8, 1.8), 0):VectorToWorldSpace(flatOf(spot.edge - landPos))
		end
	elseif landState == "stroll" or landState == "flee" then
		local running = landState == "flee"
		if not strollTarget or walkToward(strollTarget, running and RUN_SPEED or WALK_SPEED, running and 4 or 1.6, dt) then
			strollTarget = nil
			goSit(running and 3 or 4, running and 6 or 8)
		end
	elseif landState == "sit" or landState == "look" then
		if not alert and settleFacing then
			facing = flatOf(rotateToward(facing, flatOf(settleFacing), 0.5 * dt))
			if facing:Dot(flatOf(settleFacing)) > 0.995 then
				settleFacing = nil
			end
		end
		if alert then
			local toThreat = flatOf(threat.Position - landPos)
			facing = flatOf(rotateToward(facing, toThreat, 0.9 * dt))
			if landState == "look" then
				landState = "sit"
				playClip("Sit", 1, 0.4)
			end
			barkLeft -= dt
			if barkLeft <= 0 then
				barkLeft = rng:NextNumber(1.5, 3.5)
				jawOpen = 1
			end
			landTimer = math.max(landTimer, 2)
		elseif landTimer <= 0 then
			local nearSea = spot and (Vector3.new(spot.rest.X, 0, spot.rest.Z) - Vector3.new(landPos.X, 0, landPos.Z)).Magnitude < 4
			if landTotal > restGoal and routeToWater() then
				landState = "walkout"
				fleeFrom = nil
				playClip("Walk", 1, 0.5)
			elseif not nearSea and routeToWater() and (Vector3.new(spot.rest.X, 0, spot.rest.Z) - Vector3.new(landPos.X, 0, landPos.Z)).Magnitude >= 4 then
				landState = "walkin"
				playClip("Walk", 1, 0.5)
			elseif landState == "sit" then
				landState = "look"
				landTimer = clips.Look and clips.Look.length or 6
				playClip(clips.Look and "Look" or "Sit", 1, 0.5, 0)
			else
				landState = "lying"
				playClip("LieDown", 0.6, 0.4, 0)
			end
		end
	elseif landState == "lying" then
		if alert then
			landState = "getup"
			playClip("LieDown", -1.2, 0.2, anim.t)
		elseif clipDone() then
			landState = "sleep"
			landTimer = rng:NextNumber(NAP_MIN, NAP_MAX)
		end
	elseif landState == "sleep" then
		breathePhase += dt
		if alert then
			landState = "getup"
			playClip("LieDown", -1.4, 0.15, clips.LieDown.length)
		elseif landTimer <= 0 then
			landState = "getup"
			playClip("LieDown", -0.6, 0.2, clips.LieDown.length)
		end
	elseif landState == "getup" then
		if clipDone() then
			goSit(1.5, 3)
		end
	elseif landState == "walkout" or landState == "runout" then
		local running = landState == "runout"
		if anim.name == "LieDown" then
			playClip(running and "Run" or "Walk", running and 1.4 or 1, 0.25)
		end
		local arrived = walkToward(spot.edge, running and RUN_SPEED or WALK_SPEED, running and 4 or 1.8, dt)
		local nearWater = (Vector3.new(landPos.X, 0, landPos.Z) - Vector3.new(spot.edge.X, 0, spot.edge.Z)).Magnitude < (running and 3 or 1.5)
		if arrived or nearWater then
			startSlide(running)
			return
		end
	end

	local pose = landPose(dt)
	if landState == "sleep" then
		local breath = math.sin(breathePhase * 1.3)
		if pose.Chest_M then
			pose.Chest_M = pose.Chest_M * CFrame.new(0, breath * 0.06, 0) * CFrame.fromAxisAngle(rig.Chest_M.x, breath * 0.04)
		end
	end
	if landState == "sit" then
		headLookIn -= dt
		if headLookIn <= 0 then
			headLookIn = rng:NextNumber(1.5, 4)
			headLookGoal = rng:NextNumber() < 0.3 and 0 or rng:NextNumber(-0.6, 0.6)
		end
	else
		headLookGoal = 0
	end
	headLook = damp(headLook, headLookGoal, 3, dt)
	if pose.Neck_M and math.abs(headLook) > 0.001 then
		pose.Neck_M = pose.Neck_M * CFrame.fromAxisAngle(rig.Neck_M.y, headLook * 0.6)
		if pose.Neck1_M then
			pose.Neck1_M = pose.Neck1_M * CFrame.fromAxisAngle(rig.Neck1_M.y, headLook * 0.4)
		end
	end
	if jawOpen > 0.01 and pose.Jaw_M then
		pose.Jaw_M = pose.Jaw_M * CFrame.fromAxisAngle(rig.Jaw_M.x, -0.4 * math.clamp(jawOpen, 0, 1))
	end
	jawOpen = damp(jawOpen, 0, 2.2, dt)
	applyBlend(pose, 1)
	body.CFrame = (landCFrame(landPos, landUp, facing)) + Vector3.yAxis * GroundContact.offset(model)
	position = body.CFrame:PointToWorldSpace(PIVOT)
	pushOnLand()
end

local function updateTransition(dt)
	transT += dt
	local k = smooth(transT / transDur)
	local pose = landPose(dt)
	if mode == "climb" then
		landW = k
	else
		landW = 1 - k
	end
	applyBlend(pose, landW)
	local lift = math.sin(k * math.pi) * (mode == "climb" and 0.8 or 0.4)
	body.CFrame = transFrom:Lerp(transTo, k) + Vector3.new(0, lift, 0)
	if transT >= transDur then
		if mode == "climb" then
			mode = "land"
			landW = 1
			landState = "walkin"
			landTotal = 0
			lingerTime = 0
			restGoal = rng:NextNumber(LAND_TIME_MIN, LAND_TIME_MAX)
		else
			finishSlide()
		end
	end
end

body.CanCollide = false
body.CanTouch = false
target = pickWander()

if startOnLand and hasLandClips then
	local ground = workspace:Raycast(start + Vector3.new(0, 4, 0), Vector3.new(0, -20, 0), solidParams)
	mode = "land"
	landW = 1
	landPos = ground and ground.Position or (start - Vector3.new(0, BODY_UP, 0))
	landUp = ground and ground.Normal or Vector3.yAxis
	facing = flatOf(body.CFrame.LookVector)
	landState = "sit"
	landTimer = rng:NextNumber(2, 4)
	landTotal = 0
	restGoal = rng:NextNumber(LAND_TIME_MIN, LAND_TIME_MAX)
	playClip("Sit", 1, 0.01, 0)
	spot = makeSpotFrom(landPos)
	if spot then
		table.insert(spots, spot)
	end
end

RunService.PreRender:Connect(function(dt)
	dt = math.min(dt, 0.1)
	clock += dt
	stateTime += dt
	refreshFilter(dt)

	provoked, provokedId = readProvoked()
	do -- (an arrow landed near it: on land it makes for the water, as from a player rushing it)
		local spookSpot, _, spookFrom = Relocate.claim(model, mode == "land" and landPos or position)
		if spookSpot then
			snd.spook, snd.spookUntil = { Position = spookFrom, Parent = workspace }, clock + 3
		end
	end
	if not biteRemote then
		biteRemote = model:FindFirstChild("Bite")
	end
	snd.update(dt)
	snd.fx(dt)

	local doing = mode == "land" and landState or (mode == "water" and (attackPhase ~= "idle" and provoked and "defend" or state) or mode)
	if doing ~= lastDoing then
		lastDoing = doing
		model:SetAttribute("Doing", mode .. ":" .. tostring(doing))
	end
	debugAge += dt
	if debugAge > 0.5 then
		debugAge = 0
		model:SetAttribute("Brain", string.format("water=%s spot=%s provoked=%s spots=%d shore=%s calm=%.0f lastPick=%s", tostring(waterReady), tostring(spot ~= nil), tostring(provoked ~= nil), #spots, tostring(wantShore), calmTime, lastPick))
	end

	if mode == "land" then
		updateLand(dt)
		return
	elseif mode == "climb" or mode == "slide" then
		updateTransition(dt)
		return
	end

	if pendingWatch and dartLeft <= 0 then
		if pendingWatch.Parent and (pendingWatch.Position - position).Magnitude < WATCH_RANGE then
			beginSurface(rng:NextNumber(6, 10), pendingWatch, "cruise")
		end
		pendingWatch = nil
	end

	if provoked then
		if not wantShore then
			fledFrom = spot and spot.rest or position
		end
		wantShore = true
		calmTime = 0
		calmNeed = rng:NextNumber(CALM_TIME_MIN, CALM_TIME_MAX)
	end

	if waterReady and #spots < 4 and clock >= nextRescan and not rescanning then
		nextRescan = clock + 15
		rescanning = true
		task.spawn(function()
			local old = spots
			scanSpots(8)
			if #spots < #old then
				spots = old
			end
			rescanning = false
		end)
	end

	if hasLandClips and wantShore and not provoked then
		local near = false
		for _, player in ipairs(Players:GetPlayers()) do
			local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
			if root and (root.Position - position).Magnitude < SAFE_RANGE then
				near = true
				break
			end
		end
		if near then
			calmTime = 0
		else
			calmTime += dt
		end
		if calmTime >= calmNeed and state == "cruise" and dartLeft <= 0 and not pendingWatch then
			local s = pickSpot(fledFrom)
			if s then
				lastPick = string.format("%.0f studs from fled spot", fledFrom and (s.rest - fledFrom).Magnitude or -1)
				spot = s
				wantShore = false
				setState("haulout")
			else
				calmTime = calmNeed - 3
			end
		end
	end

	if hasLandClips and not wantShore and state == "cruise" and not friend and dartLeft <= 0 and not provoked then
		haulTimer -= dt
		if haulTimer <= 0 then
			haulTimer = rng:NextNumber(8, 15)
			if rng:NextNumber() < HAULOUT_CHANCE then
				spot = pickSpot()
				if spot then
					setState("haulout")
				end
			end
		end
	end

	if friend and (not friend.Parent or (friend.Position - position).Magnitude > DETECT_RANGE * 1.5) then
		friend = nil
		if state == "curious" then
			setState("cruise")
			target = pickWander()
		end
	end

	if not friend and boredLeft <= 0 and state == "cruise" and not provoked then
		local candidate = findFriend()
		if candidate then
			if rng:NextNumber() < INTEREST_CHANCE then
				friend = candidate
				interestLeft = rng:NextNumber(25, 45)
				orbitSide = rng:NextNumber() < 0.5 and -1 or 1
				curiousMode = "orbit"
				stareIn = rng:NextNumber(4, 8)
				shoreWait = 0
				setState("curious")
			else
				boredLeft = rng:NextNumber(10, 20)
			end
		end
	end
	boredLeft -= dt
	shyLeft -= dt

	if friend then
		interestLeft -= dt
		if interestLeft <= 0 and state == "curious" then
			friend = nil
			boredLeft = rng:NextNumber(15, 30)
			setState("cruise")
			target = pickWander()
		end
	end

	local desiredSpeed = CRUISE_SPEED
	local desiredDir = nil
	local turnRate = 1.2
	local burst = false
	local resting = false
	local wantUpright = 0
	local wantScull = 0
	local wantPitch = 0
	local wantTilt = 0
	local wantLook = 0
	local strokePeriod = 1.2
	local glideMin, glideMax = 0.9, 1.6
	local goalReach = math.huge
	local attackingNow = false

	local threat = nil
	for _, player in ipairs(Players:GetPlayers()) do
		local character = player.Character
		local root = character and character:FindFirstChild("HumanoidRootPart")
		local humanoid = character and character:FindFirstChildOfClass("Humanoid")
		if root and humanoid and humanoid.Health > 0 then
			local toMe = position - root.Position
			local dist = toMe.Magnitude
			if dist < 9 and dist > 0.1 and root.AssemblyLinearVelocity:Dot(toMe.Unit) > 13 then
				threat = root
				break
			end
		end
	end
	if threat and dartLeft <= 0 then
		dartLeft = rng:NextNumber(1.4, 2.2)
		dartFrom = threat
		shyLeft = rng:NextNumber(6, 10)
		curiousMode = "orbit"
		if state == "surface" and surfacePhase ~= "dive" then
			surfacePhase = "dive"
			diveLeft = 0.6
		end
		if state == "haulout" then
			setState("cruise")
			target = pickWander()
			haulTimer = rng:NextNumber(30, 50)
		end
	end

	local nearSpot = false
	if state == "haulout" and spot then
		local toWater = spot.water - position
		local flatDist = Vector3.new(toWater.X, 0, toWater.Z).Magnitude
		nearSpot = flatDist < 14
		if flatDist < 4 or (stateTime > 25) then
			if flatDist < 6 then
				startClimb()
				return
			end
			setState("cruise")
			target = pickWander()
		else
			local goal = spot.water
			if flatDist < 10 then
				goal = Vector3.new(goal.X, SWIM_TOP - 0.3, goal.Z)
			end
			desiredDir = (goal - position).Unit
			desiredSpeed = CRUISE_SPEED * 1.1
			turnRate = 1.6
		end
	end

	if state == "curious" and friend then
		local friendWater = waterPointNear(friend.Position)
		if not friendWater then
			setState("cruise")
			target = pickWander()
		else
			local flatGap = (Vector3.new(friendWater.X, 0, friendWater.Z) - Vector3.new(friend.Position.X, 0, friend.Position.Z)).Magnitude
			local onLand = flatGap > 5 or friend.Position.Y > surfaceY + 2.5
			if onLand then
				shoreWait -= dt
				local toSpot = friendWater - position
				if toSpot.Magnitude > 4 then
					desiredDir = toSpot.Unit
					desiredSpeed = CURIOUS_SPEED * 0.8
					turnRate = 2
					strokePeriod = 1
					glideMin, glideMax = 0.4, 0.9
				elseif shoreWait <= 0 then
					shoreWait = rng:NextNumber(4, 7)
					beginSurface(rng:NextNumber(5, 9), friend, "curious")
				else
					desiredDir = CFrame.Angles(0, orbitSide * 0.8, 0):VectorToWorldSpace(flatOf(moveDir))
					desiredSpeed = CRUISE_SPEED * 0.6
					turnRate = 1.2
				end
			else
				local offset = Vector3.new(position.X - friendWater.X, 0, position.Z - friendWater.Z)
				local dist = offset.Magnitude
				local radius = ORBIT_RADIUS * (shyLeft > 0 and 1.8 or 1)
				if curiousMode == "stare" then
					modeLeft -= dt
					local toFriend = friend.Position - position
					desiredDir = flatOf(toFriend)
					desiredSpeed = 0.3
					turnRate = 2.5
					wantUpright = 0.45
					wantScull = 1
					wantPitch = 0.5
					wantTilt = math.sin(clock * 1.3) * 0.3
					if modeLeft <= 0 or shyLeft > 0 then
						curiousMode = "orbit"
						stareIn = rng:NextNumber(6, 12)
					end
				else
					if dist > radius * 1.8 then
						local entry = friendWater + offset.Unit * radius
						local toEntry = entry - position
						desiredDir = toEntry.Magnitude > 0.1 and toEntry.Unit or moveDir
						desiredSpeed = CURIOUS_SPEED
						turnRate = 2.2
					else
						local radial = dist > 0.1 and offset.Unit or Vector3.xAxis
						local tangent = Vector3.yAxis:Cross(radial) * orbitSide
						local correction = radial * math.clamp((radius - dist) * 0.25, -1, 1)
						local depthGoal = friendWater.Y + math.sin(clock * 0.6) * 2
						local depthFix = Vector3.new(0, math.clamp((depthGoal - position.Y) * 0.2, -0.45, 0.45), 0)
						desiredDir = (tangent + correction + depthFix).Unit
						desiredSpeed = CURIOUS_SPEED * 0.8
						turnRate = 2.6
						if rng:NextNumber() < dt * 0.12 then
							orbitSide = -orbitSide
						end
						stareIn -= dt
						rollIn -= dt
						if stareIn <= 0 and shyLeft <= 0 and dist < radius * 1.4 then
							curiousMode = "stare"
							modeLeft = rng:NextNumber(2, 3.5)
						elseif rollIn <= 0 and spinLeft <= 0 then
							rollIn = rng:NextNumber(7, 14)
							spinLeft = 1.1
							spinSide = orbitSide
						end
					end
					strokePeriod = 0.95
					glideMin, glideMax = 0.3, 0.8
				end
			end
		end
	end

	if state == "cruise" then
		local toTarget = target - position
		if toTarget.Magnitude < 4 then
			target = pickWander()
			toTarget = target - position
		end
		desiredDir = toTarget.Magnitude > 0.1 and toTarget.Unit or moveDir
		desiredSpeed = CRUISE_SPEED * (0.85 + 0.25 * math.sin(clock * 0.3))
		turnRate = 1.2
	end

	breathLeft -= dt
	if breathLeft <= 0 and dartLeft <= 0 and not provoked and (state == "cruise" or (state == "curious" and curiousMode == "orbit")) then
		if state == "cruise" then
			beginSurface(rng:NextNumber(4, 8), nil, "cruise")
		else
			beginSurface(rng:NextNumber(2, 3.5), friend, "curious")
		end
	end

	if state == "surface" then
		local flat = flatOf(moveDir)
		if surfacePhase == "rise" then
			desiredDir = (flat + Vector3.new(0, 0.6, 0)).Unit
			desiredSpeed = CRUISE_SPEED
			turnRate = 1.6
			if position.Y >= SWIM_TOP - 0.5 then
				surfacePhase = "rest"
				restLeft = restFor
				barkLeft = rng:NextNumber(1.5, 3)
				snd.blowAt(Vector3.new(position.X, surfaceY, position.Z) + flat * 2.5)
				snd.play("snort")
			elseif stateTime > 6 then
				breathLeft = rng:NextNumber(8, 14)
				setState((returnTo == "curious" and friend) and "curious" or "cruise")
			end
		elseif surfacePhase == "rest" then
			resting = true
			restLeft -= dt
			wantUpright = 1
			wantScull = 1
			desiredSpeed = 0.4
			turnRate = 1.2
			if lookTarget and (not lookTarget.Parent or (lookTarget.Position - position).Magnitude > WATCH_RANGE) then
				lookTarget = nil
			end
			if lookTarget then
				desiredDir = flatOf(lookTarget.Position - position)
				wantLook = math.sin(clock * 0.9) * 0.15
				wantTilt = math.sin(clock * 0.7) * 0.2
				barkLeft -= dt
				if barkLeft <= 0 then
					barkLeft = rng:NextNumber(2.5, 5)
					jawOpen = 1
				end
			else
				desiredDir = flat
				wantLook = math.sin(clock * 0.8) * 0.7
			end
			if restLeft <= 0 then
				surfacePhase = "dive"
				diveLeft = 1.1
			end
		else
			diveLeft -= dt
			desiredDir = (flat + Vector3.new(0, -0.55, 0)).Unit
			desiredSpeed = CRUISE_SPEED
			turnRate = 2
			if diveLeft <= 0 then
				breathLeft = rng:NextNumber(12, 25)
				if returnTo == "curious" and friend then
					setState("curious")
				else
					setState("cruise")
					target = pickWander()
				end
			end
		end
	end

	if dartLeft > 0 then
		dartLeft -= dt
		if dartFrom and dartFrom.Parent and not (state == "surface" and surfacePhase ~= "dive") then
			local away = position - dartFrom.Position
			away = Vector3.new(away.X, -0.2 * away.Magnitude, away.Z)
			desiredDir = away.Magnitude > 0.01 and away.Unit or moveDir
			desiredSpeed = DART_SPEED
			turnRate = 4
			burst = true
			resting = false
			strokePeriod = 0.55
			wantUpright = 0
			wantScull = 0
			wantPitch = 0
			wantTilt = 0
		end
	end

	if provoked then
		friend = nil
		if state == "curious" or state == "haulout" then
			setState("cruise")
			target = pickWander()
		end
		local character = provoked.Parent
		local humanoid = character and character:FindFirstChildOfClass("Humanoid")
		local rootPos = provoked.Position
		local aimPos = Vector3.new(rootPos.X, math.min(rootPos.Y - 0.8, SWIM_TOP), rootPos.Z)
		local targetWet = isWater(rootPos) or isWater(rootPos - Vector3.new(0, 2.5, 0)) or (humanoid ~= nil and humanoid:GetState() == Enum.HumanoidStateType.Swimming)
		local toTarget = aimPos - position
		local d = toTarget.Magnitude
		if state == "surface" and surfacePhase ~= "dive" and d < WARY_RANGE then
			surfacePhase = "dive"
			diveLeft = 0.6
		end
		resting = false
		wantUpright, wantScull, wantPitch, wantTilt = 0, 0, 0, 0
		if targetWet and d < DEFEND_RANGE then
			dartLeft = 0
			attackingNow = true
			goalReach = d + 0.5
			avoidLeft = 0
			burst = true
			strokePeriod = 0.5
			attackTime += dt
			local flatTo = flatOf(toTarget)
			if attackPhase == "recoil" then
				desiredDir = biteRecoil
				desiredSpeed = CURIOUS_SPEED
				turnRate = 3
				if attackTime > 1.1 then
					attackPhase = "approach"
					attackTime = 0
				end
			elseif attackPhase == "lunge" then
				desiredDir = d > 0.1 and toTarget.Unit or moveDir
				desiredSpeed = BITE_LUNGE_SPEED
				turnRate = 3
				jawOpen = 1
				local nose = position + moveDir * NOSE_LEN
				local snout = position + moveDir * (NOSE_LEN - 1.4)
				local hitIt = false
				if character then
					for _, part in ipairs(bodyParts(character)) do
						if sphereVsPart(nose, 1.4, part) > 0 or sphereVsPart(snout, 1.4, part) > 0 then
							hitIt = true
							break
						end
					end
				end
				if hitIt then
					jawOpen = 0
					nextBite = clock + BITE_COOLDOWN
					if localPlayer and localPlayer.UserId == provokedId then
						if biteRemote then
							biteRemote:FireServer()
						end
						local root = myCharacter()
						if root then
							root.AssemblyLinearVelocity += moveDir * BITE_KNOCK + Vector3.new(0, 6, 0)
						end
					end
					local side = Vector3.new(-flatTo.Z, 0, flatTo.X) * (rng:NextNumber() < 0.5 and -1 or 1)
					biteRecoil = (-flatTo * 0.6 + side + Vector3.new(0, -0.3, 0)).Unit
					attackPhase = "recoil"
					attackTime = 0
				elseif attackTime > 0.9 then
					biteRecoil = (moveDir + Vector3.new(0, -0.2, 0)).Unit
					attackPhase = "recoil"
					attackTime = 0
				end
			else
				attackPhase = "approach"
				desiredDir = d > 0.1 and toTarget.Unit or moveDir
				desiredSpeed = ATTACK_SWIM_SPEED
				turnRate = 3.5
				if d < 9 and clock >= nextBite and moveDir:Dot(toTarget.Unit) > 0.5 then
					attackPhase = "lunge"
					attackTime = 0
				end
			end
		elseif d < WARY_RANGE then
			attackPhase = "approach"
			local away = Vector3.new(position.X - rootPos.X, 0, position.Z - rootPos.Z)
			away = away.Magnitude > 0.1 and away.Unit or flatOf(moveDir)
			local down = position.Y > SWIM_TOP - 7 and -0.4 or 0
			desiredDir = (away + Vector3.new(0, down, 0)).Unit
			desiredSpeed = CURIOUS_SPEED
			turnRate = 2.5
			burst = true
			strokePeriod = 0.8
		end
	else
		attackPhase = "idle"
	end

	if avoidLeft > 0 then
		avoidLeft -= dt
		desiredDir = avoidDir
		turnRate = math.max(turnRate, 2.5)
	end

	if friend and desiredDir and not resting then
		local away = position - friend.Position
		local gap = away.Magnitude
		if gap < PERSONAL_SPACE and gap > 0.01 then
			desiredDir = (desiredDir + away.Unit * (PERSONAL_SPACE - gap) * 0.5).Unit
			turnRate = math.max(turnRate, 2.5)
		end
	end

	if desiredDir then
		if resting then
			desiredDir = flatOf(desiredDir)
		else
			desiredDir = Vector3.new(desiredDir.X, math.clamp(desiredDir.Y, -0.6, 0.6), desiredDir.Z).Unit
		end
		local before = moveDir
		moveDir = rotateToward(moveDir, desiredDir, turnRate * dt)
		local turn = Vector3.new(before.X, 0, before.Z):Cross(Vector3.new(moveDir.X, 0, moveDir.Z)).Y / math.max(dt, 1e-3)
		turnSmooth = damp(turnSmooth, turn, 5, dt)
	else
		turnSmooth = damp(turnSmooth, 0, 5, dt)
	end

	local hover = desiredSpeed < 1.5
	local thrustShape = 0
	if stroking then
		strokeU += dt / strokePeriod
		if strokeU >= 1 then
			if burst then
				strokeU -= 1
			else
				stroking = false
				strokeU = 0
				glideLeft = rng:NextNumber(glideMin, glideMax)
			end
		end
		if stroking and strokeU >= 0.3 and strokeU < 0.85 then
			thrustShape = math.sin((strokeU - 0.3) / 0.55 * math.pi)
		end
	elseif burst then
		stroking = true
		strokeU = 0.2
	elseif not hover then
		glideLeft -= dt
		if glideLeft <= 0 then
			stroking = true
			strokeU = 0
		end
	end
	if burst then
		speed = damp(speed, desiredSpeed, 2.5, dt)
	elseif hover then
		speed = damp(speed, desiredSpeed, 2, dt)
	else
		local cycle = strokePeriod + (glideMin + glideMax) / 2
		local thrust = thrustShape * GLIDE_DRAG * desiredSpeed * cycle / (0.35 * strokePeriod)
		speed += (thrust - GLIDE_DRAG * speed) * dt
	end

	local flatDir = flatOf(moveDir)
	local function steerOff(normal, seconds)
		local slide = moveDir - normal * moveDir:Dot(normal)
		local dir = (slide.Magnitude > 0.2 and slide.Unit or Vector3.zero) + normal * 0.8
		avoidDir = dir.Magnitude > 0.01 and dir.Unit or normal
		avoidLeft = seconds
	end
	local function turnHome()
		local back = home - position
		back = Vector3.new(back.X, 0, back.Z)
		avoidDir = back.Magnitude > 0.1 and back.Unit or -flatDir
		avoidLeft = 1.2
		target = pickWander()
	end

	local slow = resting or hover
	local noseLen = NOSE_LEN - 2.4 * upright

	checkTimer -= dt
	if checkTimer <= 0 and not slow and not nearSpot and not attackingNow then
		checkTimer = 0.1
		local reach = math.min(NOSE_LEN + math.max(4, speed * 0.5), goalReach)
		local wall = workspace:Raycast(position, moveDir * reach, solidParams)
		if wall then
			steerOff(wall.Normal, 0.5)
			if state == "cruise" then
				wallHits += 1
				if wallHits >= 6 then
					target = pickWander()
				end
			end
		elseif avoidLeft <= 0 then
			local ahead = position + flatDir * reach
			if not isSwimmable(Vector3.new(ahead.X, math.min(ahead.Y, SWIM_TOP), ahead.Z)) then
				turnHome()
				if state == "curious" then
					orbitSide = -orbitSide
				end
			end
		end
	end

	local step = speed * dt
	local allowed = step
	local slideMove = nil
	local blockNormal = nil
	local noseHit = workspace:Raycast(position, moveDir * (noseLen + step + 0.4), solidParams)
	if noseHit then
		allowed = math.min(allowed, noseHit.Distance - noseLen - 0.4)
		blockNormal = noseHit.Normal
	end
	local bodyHit = workspace:Spherecast(position, BODY_CLEAR, moveDir * (step + 0.3), solidParams)
	if bodyHit and bodyHit.Distance - 0.3 < allowed then
		allowed = bodyHit.Distance - 0.3
		blockNormal = bodyHit.Normal
	end
	if allowed < step then
		allowed = math.max(allowed, -2 * dt)
		if not attackingNow then
			speed = math.min(speed, 3)
		end
		if nearSpot then
			startClimb()
			return
		end
		if attackingNow and blockNormal then
			local slide = moveDir - blockNormal * moveDir:Dot(blockNormal) + blockNormal * 0.05
			if slide.Magnitude > 0.15 then
				local slideDir = slide.Unit
				if not workspace:Spherecast(position, BODY_CLEAR, slideDir * (step + 0.3), solidParams) then
					slideMove = slideDir * step * math.min(slide.Magnitude, 1)
				end
			end
		elseif blockNormal and avoidLeft <= 0.2 and not slow then
			steerOff(blockNormal, 0.6)
		end
	end

	local nextPosition = slideMove and (position + slideMove) or (position + moveDir * allowed)
	local top = resting and (surfaceY - REST_DEPTH) or SWIM_TOP
	if resting then
		nextPosition = Vector3.new(nextPosition.X, damp(position.Y, top, 2.5, dt), nextPosition.Z)
	elseif nextPosition.Y > top then
		local y = position.Y > top and math.max(top, position.Y - 3 * dt) or top
		nextPosition = Vector3.new(nextPosition.X, y, nextPosition.Z)
		if moveDir.Y > 0 then
			moveDir = rotateToward(moveDir, flatDir, 2 * dt)
		end
	end
	local floorHit = workspace:Raycast(nextPosition + Vector3.new(0, 1, 0), Vector3.new(0, -(FLOOR_CLEAR + 4), 0), solidParams)
	if floorHit then
		local minY = floorHit.Position.Y + FLOOR_CLEAR
		if nextPosition.Y < minY then
			nextPosition = Vector3.new(nextPosition.X, math.min(minY, nextPosition.Y + 20 * dt), nextPosition.Z)
			if moveDir.Y < 0 then
				moveDir = rotateToward(moveDir, flatDir, 4 * dt)
			end
		end
	end

	local nosePoint = nextPosition + moveDir * noseLen
	local inWater = isWater(Vector3.new(nextPosition.X, math.min(nextPosition.Y, surfaceY - 1), nextPosition.Z))
		and isWater(Vector3.new(nosePoint.X, math.min(nosePoint.Y, surfaceY - 1), nosePoint.Z))
		and (floorHit ~= nil or isWater(nextPosition - Vector3.new(0, MARGIN, 0)))
	local leaving = false
	if inWater then
		local nextFlat = flatFromHome(nextPosition)
		leaving = nextFlat > territoryRange() and nextFlat > flatFromHome(position)
	end
	if inWater and not leaving then
		position = nextPosition
	elseif slow then
		position = Vector3.new(position.X, nextPosition.Y, position.Z)
		speed = damp(speed, 0, 4, dt)
	elseif nearSpot then
		startClimb()
		return
	else
		speed = damp(speed, 0.5, 4, dt)
		if avoidLeft <= 0 then
			turnHome()
		end
	end

	upright = damp(upright, wantUpright, 3, dt)
	scull = damp(scull, wantScull, 4, dt)
	extraPitch = damp(extraPitch, wantPitch, 3, dt)
	headTilt = damp(headTilt, wantTilt, 5, dt)
	look = damp(look, wantLook, 4, dt)
	roll = damp(roll, math.clamp(turnSmooth * 0.4, -0.75, 0.75) * (1 - upright), 4, dt)

	local spin = 0
	if spinLeft > 0 then
		spinLeft -= dt
		spin = smooth(1 - math.max(spinLeft, 0) / 1.1) * math.pi * 2 * spinSide
	end

	local swim = 1 - upright
	local bend = math.clamp(turnSmooth * 0.09, -0.22, 0.22) * swim
	local heave = thrustShape * math.rad(4)
	setBone("Spine1_M", bend * 0.6, 0, 0)
	setBone("Chest_M", bend * 0.7, 0, math.rad(-30) * swim + heave)
	setBone("Neck_M", bend * 0.9 + look * 0.45, 0, math.rad(-50) * swim)
	setBone("Neck1_M", bend * 0.6 + look * 0.3, 0, math.rad(-13) * swim)
	setBone("Head_M", look * 0.35, headTilt, math.rad(74) * swim)

	jawOpen = damp(jawOpen, 0, 2.2, dt)
	setBone("Jaw_M", 0, 0, -0.45 * math.clamp(jawOpen, 0, 1) * (0.5 + 0.5 * math.sin(clock * 16)))

	local strokeYaw, strokeDown = strokePose(stroking and strokeU or 1)
	local scullYaw = 22 + 12 * math.sin(clock * 2.4)
	local scullDown = 44 + 10 * math.sin(clock * 2.4 + 1.3)
	flipYaw = damp(flipYaw, math.rad(strokeYaw + (scullYaw - strokeYaw) * scull), 18, dt)
	flipDown = damp(flipDown, math.rad(strokeDown + (scullDown - strokeDown) * scull), 18, dt)
	local steer = math.clamp(turnSmooth * 0.3, -0.6, 0.6) * swim * (stroking and 0.3 or 1)
	setBone("Shoulder_L", flipYaw - math.max(steer, 0), flipDown, 0)
	setBone("Shoulder_R", -(flipYaw - math.max(-steer, 0)), -flipDown, 0)

	local spread = math.rad(8 + 22 * math.max(scull, upright))
	local hipYaw = math.rad(85) - spread
	local hindDown = math.rad(4 + 22 * upright) + math.sin(clock * 2.1) * 0.05 - thrustShape * 0.12
	setBone("Hip_L", hipYaw + bend * 0.7, hindDown, 0)
	setBone("Hip_R", -hipYaw + bend * 0.7, -hindDown, 0)

	local forward = moveDir
	if math.abs(forward.Y) > 0.97 then
		forward = Vector3.new(forward.X + 0.01, math.sign(forward.Y) * 0.97, forward.Z).Unit
	end
	local bob = math.sin(clock * 0.7) * (0.05 + 0.08 * upright)
	local base = CFrame.lookAt(position, position + forward) * CFrame.Angles(0, 0, roll + spin) * CFrame.Angles(TRIM * swim + extraPitch, 0, 0)
	body.CFrame = base * CFrame.new(-PIVOT) + Vector3.new(0, bob, 0)

	pushPlayer(base, moveDir * speed)
end)
