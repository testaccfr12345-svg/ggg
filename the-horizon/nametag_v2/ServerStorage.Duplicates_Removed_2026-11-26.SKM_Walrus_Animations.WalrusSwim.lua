-- (keeps its drawn body on the ground once it keeps still: asleep, lying, sitting, standing - AnimalGroundContact)
local GroundContact = require(game:GetService("ReplicatedStorage"):WaitForChild("AnimalGroundContact"))
-- (leg shot: it limps; an arrow landing near it: it runs off and settles somewhere new - AnimalRelocate)
local Relocate = require(game:GetService("ReplicatedStorage"):WaitForChild("AnimalRelocate"))
local RunService = game:GetService("RunService")
local Players = game:GetService("Players")
local Debris = game:GetService("Debris")

local model = script.Parent
local body = model:WaitForChild("Walrus")
local terrain = workspace.Terrain

local WANDER_RADIUS = 35
local DETECT_RANGE = 35
local ORBIT_RADIUS = 12
local CRUISE_SPEED = 4
local CURIOUS_SPEED = 6.5
local DART_SPEED = 14
local MARGIN = 3
local INTEREST_CHANCE = 0.6
local PERSONAL_SPACE = 9
local DEFAULT_TERRITORY = 120
local NOSE_LEN = 8
local BODY_CLEAR = 2.2
local FLOOR_CLEAR = 3
local SURFACE_DEPTH = 2.4
local HEAD_OUT = 1.3
local PIVOT = Vector3.new(0, -0.6, 0.5)
local BOTTLE_PITCH = math.rad(70)
local FORAGE_CHANCE = 0.45
local FORAGE_SPEED = 1.4
local FORAGE_PITCH = math.rad(-24)
local TUSK_CLEAR = 0.5
local SLEEP_FLOAT_CHANCE = 0.35
local BODY_SPHERES = {
	{ -7.1, 0, 1.3 }, { -5.3, 0.6, 1.8 }, { -3.1, 0.6, 2.3 }, { -0.7, 0.3, 2.4 },
	{ 1.7, 0, 2.2 }, { 3.8, -0.5, 1.7 }, { 5.7, -1.6, 1 },
}
local BODY_UP = 3.3
local WALK_SPEED = 1.6
local RUN_SPEED = 5.5
local ALERT_RANGE = 25
local FLEE_RANGE = 7
local LINGER_RANGE = 13
local LINGER_TIME = 5
local CROUCH_SPEED = 9
local CROUCH_NOTICE_RANGE = 9
local CROUCH_FLEE_RANGE = 5
local CROUCH_WAKE_RANGE = 3.5
local SLEEP_HEAR_RANGE = 14
local NAP_MIN, NAP_MAX = 30, 70
local TOUCH_BONES = { { "Root_M", 2.3 }, { "Spine1_M", 2.6 }, { "Chest_M", 2.6 }, { "Neck1_M", 1.8 }, { "Head_M", 1.5 } }
local DEFEND_RANGE = 20
local WARY_RANGE = 34
local ATTACK_SWIM_SPEED = 13
local CHARGE_SPEED = 20
local STRIKE_COOLDOWN = 1.8
local STRIKE_KNOCK = 22
local LAND_STRIKE_RANGE = 9
local REST_MIN, REST_MAX = 5, 10
local HAULOUT_CHANCE = 0.85
local LAND_TIME_MIN, LAND_TIME_MAX = 80, 180
local SWIM_TIME_MIN, SWIM_TIME_MAX = 40, 80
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
local RIG_BONES = {
	"Spine1_M", "Chest_M", "Neck_M", "Neck1_M", "Head_M", "Jaw_M",
	"Shoulder_L", "Shoulder_R", "Elbow_L", "Elbow_R", "Hip_L", "Hip_R", "Ankle_L", "Ankle_R",
}
local rig = {}
for _, name in ipairs(RIG_BONES) do
	local bone = body:FindFirstChild(name, true)
	if bone and bone:IsA("Bone") then
		local rest = body.CFrame:ToObjectSpace(bone.WorldCFrame)
		rig[name] = {
			bone = bone,
			rest = rest,
			x = rest:VectorToObjectSpace(X_AXIS),
			y = rest:VectorToObjectSpace(Y_AXIS),
			z = rest:VectorToObjectSpace(Z_AXIS),
		}
	end
end

local function rigPose(name, yaw, lift, pitch)
	local r = rig[name]
	return CFrame.fromAxisAngle(r.y, yaw) * CFrame.fromAxisAngle(r.z, lift) * CFrame.fromAxisAngle(r.x, pitch)
end

local function setBone(name, yaw, lift, pitch)
	local r = rig[name]
	if r then
		r.bone.Transform = rigPose(name, yaw, lift, pitch)
	end
end

local allBones = {}
for _, bone in ipairs(body:GetDescendants()) do
	if bone:IsA("Bone") then
		allBones[bone.Name] = bone
	end
end

local SWIM_ANGLES = {
	Spine1_M = { 0, 0, 0 }, Chest_M = { 0, 0, -8 }, Neck_M = { 0, 0, -38 }, Neck1_M = { 0, 0, -12 }, Head_M = { 0, 0, 8 }, Jaw_M = { 0, 0, 0 },
	Shoulder_R = { 0, 18, -50 }, Shoulder_L = { 0, -18, -50 }, Elbow_R = { -50, 0, 0 }, Elbow_L = { 50, 0, 0 },
	Hip_R = { 0, 0, 0 }, Hip_L = { 0, 0, 0 }, Ankle_R = { 0, -60, 0 }, Ankle_L = { 0, 60, 0 },
}
local BOTTLE_ANGLES = {
	Spine1_M = { 0, 0, 0 }, Chest_M = { 0, 0, -10 }, Neck_M = { 0, 0, -50 }, Neck1_M = { 0, 0, -20 }, Head_M = { 0, 0, -5 }, Jaw_M = { 0, 0, 0 },
	Shoulder_R = { 0, 35, -20 }, Shoulder_L = { 0, -35, -20 }, Elbow_R = { -20, 0, 0 }, Elbow_L = { 20, 0, 0 },
	Hip_R = { 0, 0, 25 }, Hip_L = { 0, 0, 25 }, Ankle_R = { 0, -40, 0 }, Ankle_L = { 0, 40, 0 },
}
for _, list in ipairs({ SWIM_ANGLES, BOTTLE_ANGLES }) do
	for name, a in pairs(list) do
		list[name] = { math.rad(a[1]), math.rad(a[2]), math.rad(a[3]) }
	end
end

local glidePose = {}
for name, a in pairs(SWIM_ANGLES) do
	if rig[name] then
		glidePose[name] = rigPose(name, a[1], a[2], a[3])
	end
end

local tuskLocal = rig.Jaw_M and rig.Jaw_M.rest:PointToObjectSpace(Vector3.new(0, -1.25, -6.85)) or Vector3.zero

local function tuskPoints()
	local jaw = allBones.Jaw_M
	if not jaw then
		return nil, nil
	end
	local cf = jaw.TransformedWorldCFrame
	return cf:PointToWorldSpace(tuskLocal), cf.Position
end

local clips = {}
do
	local ok, data = pcall(function()
		return require(model:WaitForChild("WalrusLandClips", 10))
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
			clips[clipName] = { length = clip.length, loop = clip.loop, count = clip.frames, frames = frames, lift = clip.lift }
		end
	end
end
local hasLandClips = clips.Sit ~= nil and clips.Walk ~= nil and clips.Run ~= nil and clips.LieDown ~= nil
local hasAttackClip = clips.Attack ~= nil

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

local function clipLift(name, t)
	local clip = clips[name]
	if not clip or not clip.lift then
		return 0
	end
	local length = clip.length
	if clip.loop then
		t = t % length
	else
		t = math.clamp(t, 0, length)
	end
	local f = (t / length) * (clip.count - 1)
	local i0 = math.floor(f)
	local k = f - i0
	local list = clip.lift
	local a = list[math.clamp(i0 + 1, 1, #list)]
	local b = list[math.clamp(i0 + 2, 1, #list)]
	return a + (b - a) * k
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

local function currentLift()
	local now = clipLift(anim.name, anim.t)
	if anim.fade < 1 and anim.prevName then
		local before = clipLift(anim.prevName, anim.prevT)
		return before + (now - before) * smooth(anim.fade)
	end
	return now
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
local SWIM_TOP = surfaceY - SURFACE_DEPTH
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
	SWIM_TOP = surf - SURFACE_DEPTH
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

local function deepWater(q)
	return isWater(q) and isWater(q - Vector3.new(0, 2, 0)) and isWater(q - Vector3.new(0, 4, 0))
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
			if ok and workspace:Spherecast(restHits[2] + Vector3.new(0, 3.8, 0), 2.6, Vector3.new(0, 0.1, 0), solidParams) then
				ok = false
			end
			if ok and flatFromHome(restHits[3]) <= territoryRange() + 10 then
				local water
				for back = 5, 18, 2 do
					local p = home + dir * (edge - back)
					local q = Vector3.new(p.X, SWIM_TOP - 0.8, p.Z)
					if deepWater(q) then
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
	for extra = 5, 22, 2 do
		local p = pos + toWater * (edgeD + extra)
		local q = Vector3.new(p.X, SWIM_TOP - 0.8, p.Z)
		if deepWater(q) then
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
local breathLeft = rng:NextNumber(20, 35)
local surfacePhase = "rise"
local restLeft = 0
local restFor = 5
local restSleep = false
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
local shoreWait = 0
local upright = 0
local scull = 0
local extraPitch = 0
local headTilt = 0
local look = 0
local neckRaise = 0
local phase = 0
local turnSmooth = 0
local checkTimer = 0
local wallHits = 0
local dartFrom = nil
local clock = 0
local jawOpen = 0
local barkLeft = rng:NextNumber(2, 4)
local localPlayer = Players.LocalPlayer
local forageIn = rng:NextNumber(8, 20)
local forageLeft = 0
local foragePhase = "descend"
local forageTurn = 0
local forageTurnGoal = 0
local forageTurnIn = 0
local siltIn = 0
local restY = surfaceY - 3.5
local forageY = nil
local uprightCap = 1
local hauloutPhase = "swim"
local hauloutTime = 0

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
local haulTimer = rng:NextNumber(25, 45)
local wantShore = false
local calmTime = 0
local calmNeed = 10
local fledFrom = nil
local nextRescan = 0
local rescanning = false
local lastPick = "none"
local breathePhase = 0
local restGoal = 120
local slideFleeing = false
local lastDoing = nil
local headLook, headLookGoal, headLookIn = 0, 0, 1
local display = 0
local struck = false
local nextLandStrike = 0
local provoked = nil
local debugAge = 0
local provokedId = nil
local attackPhase = "approach"
local attackTime = 0
local nextStrike = 0
local strikeRecoil = Vector3.new(0, 0, -1)
local strikeRemote = model:FindFirstChild("Strike")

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

local function tuskHits(character)
	if not character then
		return false
	end
	local tip, jaw = tuskPoints()
	if not tip then
		return false
	end
	local head = allBones.Head_M and allBones.Head_M.TransformedWorldCFrame.Position or jaw
	for _, part in ipairs(bodyParts(character)) do
		if sphereVsPart(tip, 1.4, part) > 0 or sphereVsPart((tip + jaw) / 2, 1.3, part) > 0 or sphereVsPart(jaw, 1.5, part) > 0 or sphereVsPart(head, 1.4, part) > 0 then
			return true
		end
	end
	return false
end

local function pushPlayer(base, velocity)
	local root = myCharacter()
	if not root then
		return
	end
	if (root.Position - position).Magnitude > 15 then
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
-- WATER EFFECTS (2026-11-20, same look as the hippo's): one set of particle emitters for this walrus (moved to where each puff is wanted and
-- emitted there): spray droplets, mist / foam, flat ripple rings on the surface, drips off a wet hide. Only within
-- HFX_RANGE of the camera.
-- ============================================================================================
local HFX_RANGE = 160
local HFX = {}
do
	local function make(name, props)
		local att = Instance.new("Attachment")
		att.Name = "WalrusFx_" .. name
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
	att.Name = "WalrusFx_Dust"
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

local function puff(at, count, size, up, color)
	local attachment = Instance.new("Attachment")
	attachment.WorldPosition = at
	attachment.Parent = terrain
	local emitter = Instance.new("ParticleEmitter")
	emitter.Texture = "rbxasset://textures/particles/smoke_main.dds"
	emitter.Color = ColorSequence.new(color or Color3.fromRGB(240, 248, 255))
	emitter.LightEmission = color and 0 or 0.2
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
	restSleep = false
	surfacePhase = "rise"
	setState("surface")
end

local function pushOnLand()
	local root = myCharacter()
	if not root or (root.Position - body.Position).Magnitude > 14 then
		return
	end
	local deepest, normal = 0, nil
	local parts = bodyParts(root.Parent)
	for _, info in ipairs(TOUCH_BONES) do
		local bone = allBones[info[1]]
		if bone then
			local center = bone.TransformedWorldCFrame.Position
			for _, part in ipairs(parts) do
				local pen, n = sphereVsPart(center, info[2] - 0.2, part)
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

local function landCFrame(groundPoint, up, look, lift)
	local forward = look - up * look:Dot(up)
	forward = forward.Magnitude > 0.01 and forward.Unit or flatOf(look)
	local right = forward:Cross(up).Unit
	return CFrame.fromMatrix(groundPoint + up * (BODY_UP + (lift or 0)), right, up, -forward)
end

local function waterCFrame(pivot, dir)
	return CFrame.lookAt(pivot, pivot + dir) * CFrame.new(-PIVOT)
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
			if d < 14 then
				local parts = bodyParts(character)
				for _, info in ipairs(TOUCH_BONES) do
					local bone = allBones[info[1]]
					if bone then
						local center = bone.TransformedWorldCFrame.Position
						for _, part in ipairs(parts) do
							if sphereVsPart(center, info[2], part) > 0 then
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
-- SOUNDS (2026-11-20, made with ElevenLabs - files in "Sounds/Walrus"; ids are the uploaded Roblox audio,
-- "rbxassetid://0" = not uploaded yet: skipped). start / stop = the part of the file that is the sound (measured),
-- vol = loudness (Roblox caps a Sound at 10: vol * 0.5 is used). The calls go with the jaw: every time the script
-- opens its mouth (jawOpen = 1) - alarmed on land, watching someone from the surface, startled - it bellows ("bark");
-- lunging at someone who hit it, or the tusk strike on land, it roars ("growl"). "snort" is the blow surfacing.
-- ============================================================================================
local WALRUS_SOUNDS = {
	bark = { { id = "rbxassetid://122983345562334", start = 0.14, stop = 2.2, vol = 1.8 }, { id = "rbxassetid://102062358807017", start = 0.22, stop = 1.1, vol = 1.3 } },
	grunt = { { id = "rbxassetid://116502338577205", start = 0.18, stop = 1.72, vol = 4 }, { id = "rbxassetid://86549660601989", start = 0, stop = 0.85, vol = 4 } },
	growl = { { id = "rbxassetid://131245414434695", start = 0.12, stop = 1.15, vol = 0.75 }, { id = "rbxassetid://111413994226160", start = 0.04, stop = 1.15, vol = 0.75 } },
	hurt = { { id = "rbxassetid://114688512443277", start = 0, stop = 0.85, vol = 0.7 }, { id = "rbxassetid://128773613004864", start = 0, stop = 0.78, vol = 0.65 } },
	splash = { { id = "rbxassetid://119822154184288", start = 0, stop = 0.8, vol = 1.2 }, { id = "rbxassetid://73353856022678", start = 0, stop = 0.76, vol = 1.6 } },
	flop = { { id = "rbxassetid://76657150111545", start = 1.97, stop = 2.12, vol = 1.0 }, { id = "rbxassetid://86555595777650", start = 1.45, stop = 1.7, vol = 1.2 } },
	snort = { { id = "rbxassetid://118856384545921", start = 0, stop = 0.9, vol = 0.9 }, { id = "rbxassetid://85579023311029", start = 0, stop = 1.0, vol = 1.2 } },
	snore = { { id = "rbxassetid://84129513963672", start = 0.17, stop = 2.45, vol = 2 }, { id = "rbxassetid://98644394780393", start = 0.17, stop = 2.37, vol = 4 } },
}
-- how far each carries (studs): the bellow carries a long way; flops and snoring only up close
local WALRUS_SOUND_RANGE = { bark = 180, grunt = 35, growl = 90, hurt = 100, splash = 80, flop = 28, snort = 50, snore = 25 }
-- the voice: one call at a time (hurt > roar > bellow > grunt / snore)
local WALRUS_VOICE = { hurt = 5, growl = 4, bark = 3, grunt = 1, snore = 1 }
local snd = { pool = {}, voice = { untilT = 0 }, prevJaw = 0, hitSeen = model:GetAttribute("AttackUntil"), nextSnore = 0, nextGrunt = rng:NextNumber(12, 35), feet = {}, flopAt = 0 }
do
	local preload = {}
	for kind, takes in pairs(WALRUS_SOUNDS) do
		snd.pool[kind] = {}
		local range = WALRUS_SOUND_RANGE[kind] or 60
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
	HFX.emit("foam", Vector3.new(at.X, at.Y + 0.08, at.Z), 3 + 3 * k, 0.8 + 0.5 * k)
	HFX.emit("ring", Vector3.new(at.X, at.Y + 0.06, at.Z), 1, 1.1 + 0.7 * k)
	HFX.emit("sheet", at + Vector3.new(0, 0.3, 0), 14 + 30 * k, 0.8 + 0.5 * k, 9 + 6 * k, 14 + 12 * k)
	HFX.emit("jet", at + Vector3.new(0, 0.4, 0), 35 + 100 * k, 1 + 0.3 * k, 13 + 7 * k, 22 + 16 * k)
	HFX.emit("drop", at + Vector3.new(0, 0.4, 0), 30 + 80 * k, 1.2, 7 + 3 * k, 16 + 13 * k)
	HFX.emit("mist", at + Vector3.new(0, 1.1, 0), 3 + 5 * k, 0.9 + 0.4 * k, 2, 6)
	table.insert(snd.fxQ, { t = clock + 0.3, at = at, ring = 0.8 + 0.5 * k })
end
function snd.blowAt(at)
	HFX.emit("drop", at + Vector3.new(0, 0.4, 0), 16, 0.9, 8, 13)
	HFX.emit("jet", at + Vector3.new(0, 0.4, 0), 10, 0.6, 7, 11)
	HFX.emit("mist", at + Vector3.new(0, 1, 0), 4, 0.8, 3, 6)
	HFX.emit("foam", Vector3.new(at.X, at.Y + 0.08, at.Z), 1, 0.45)
	HFX.emit("ring", Vector3.new(at.X, at.Y + 0.06, at.Z), 1, 0.9)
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
			HFX.emit("drip", p, 2, 1.4)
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
				snd.splashAt(at, slideFleeing and 1.3 or 1)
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
		HFX.emit("ring", Vector3.new(head.X, surfaceY + 0.06, head.Z), 1, 1)
		HFX.emit("drop", Vector3.new(head.X, surfaceY + 0.2, head.Z), 8, 0.8, 4, 8)
		HFX.emit("foam", Vector3.new(head.X, surfaceY + 0.08, head.Z), 1, 0.4)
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
			HFX.emit("drop", bow + Vector3.new(0, 0.2, 0), 6, 0.9, 7, 12, (flat * 0.7 + Vector3.yAxis).Unit)
			HFX.emit("jet", bow + Vector3.new(0, 0.2, 0), 5, 0.8, 9, 14, (flat * 0.6 + Vector3.yAxis).Unit)
			HFX.emit("mist", bow + Vector3.new(0, 0.3, 0), 1, 0.6, 1, 2)
			HFX.emit("foam", bow + Vector3.new(0, 0.08, 0), 1, 0.35)
		end
		if clock >= snd.nextRing then
			snd.nextRing = clock + 0.3
			HFX.emit("ring", bow + Vector3.new(0, 0.06, 0), 1, 0.7)
		end
	elseif speed > 1.5 then
		-- swimming along at the surface: a small bow wave, rings spreading behind
		if clock >= snd.nextWake then
			snd.nextWake = clock + 0.5
			HFX.emit("mist", bow + Vector3.new(0, 0.2, 0), 1, 0.5, 1, 1.5)
			HFX.emit("drop", bow + Vector3.new(0, 0.2, 0), 2, 0.7, 2, 4)
		end
		if clock >= snd.nextRing then
			snd.nextRing = clock + math.max(0.45, 1.1 - speed * 0.08)
			HFX.emit("ring", bow + Vector3.new(0, 0.06, 0), 1, 0.65)
		end
	elseif not headUnder and clock >= snd.nextRing then
		-- floating, head up: a ripple now and then
		snd.nextRing = clock + rng:NextNumber(2.5, 4.5)
		HFX.emit("ring", Vector3.new(head.X, surfaceY + 0.06, head.Z), 1, 0.55)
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
	if cam and (cam.CFrame.Position - where).Magnitude > (WALRUS_SOUND_RANGE[kind] or 60) then
		return
	end
	local prio = WALRUS_VOICE[kind]
	local v = snd.voice
	if prio and clock < v.untilT + 0.2 then
		if v.snd and prio > (WALRUS_VOICE[v.kind] or 0) then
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
		if (provoked and attackPhase ~= "idle" and mode == "water") or (mode == "land" and landState == "strike") then
			-- (a roar now and then - not on every lunge)
			if clock > (snd.roarAt or -9) + 5 then
				snd.roarAt = clock
				snd.play("growl")
			end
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
							HFX.emit("dust", g.Position, anim.name == "Run" and 7 or 4, 1.5, 1.5, 3.5)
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
	if (mode == "land" and landState == "sleep") or (mode == "water" and state == "surface" and restSleep) then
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
	transFrom = body.CFrame
	local hit = groundAt(spot.edge) or { Position = spot.edge, Normal = Vector3.yAxis }
	landPos = hit.Position
	landUp = hit.Normal
	facing = flatOf(spot.dir)
	transTo = landCFrame(landPos, landUp, facing)
	transT, transDur = 0, math.clamp((transTo.Position - transFrom.Position).Magnitude / 3.5, 1.2, 3.5)
	playClip("Walk", 0.9, 0.4, 0)
	snd.splashAt(Vector3.new(position.X, surfaceY, position.Z) + flatOf(moveDir) * 4, 0.7)
	snd.play("splash", 0.5, Vector3.new(position.X, surfaceY, position.Z))
end

local function startSlide(fleeing)
	mode = "slide"
	transFrom = body.CFrame
	local outDir = (-spot.dir + Vector3.new(0, -0.3, 0)).Unit
	transTo = waterCFrame(spot.water, outDir)
	transT, transDur = 0, math.clamp((transTo.Position - transFrom.Position).Magnitude / (fleeing and 9 or 4.5), 0.8, 3)
	moveDir = outDir
	position = spot.water
	slideFleeing = fleeing
	playClip(fleeing and "Run" or "Walk", fleeing and 1.3 or 0.9, 0.2)
end

local function finishSlide()
	mode = "water"
	landW = 0
	upright = 0
	for _, bone in pairs(allBones) do
		bone.Transform = glidePose[bone.Name] or CFrame.new()
	end
	-- (the splash came already, as the head went in - only if it somehow didn't)
	if not snd.slideSplashed then
		snd.splashAt(Vector3.new(position.X, surfaceY, position.Z), slideFleeing and 1.3 or 1)
		snd.play("splash", slideFleeing and 1.2 or 0.9, Vector3.new(position.X, surfaceY, position.Z))
	end
	snd.slideSplashed = false
	haulTimer = rng:NextNumber(SWIM_TIME_MIN, SWIM_TIME_MAX)
	breathLeft = rng:NextNumber(15, 25)
	if fleeFrom and fleeFrom.Parent and slideFleeing then
		speed = DART_SPEED * 0.8
		dartLeft = rng:NextNumber(1.8, 2.6)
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
	local wall = workspace:Spherecast(landPos + Vector3.new(0, 3, 0), 1.8, facing * (moveSpeed * dt + 3.5), solidParams)
	if wall and wall.Normal.Y < 0.6 then
		return dist < 4
	end
	local hit = workspace:Raycast(nextPos + Vector3.new(0, 6, 0), Vector3.new(0, -14, 0), solidParams)
	if hit and math.abs(hit.Position.Y - landPos.Y) < 1.6 then
		landPos = hit.Position
		landUp = landUp:Lerp(hit.Normal, math.min(1, dt * 5)).Unit
	else
		return dist < 3.5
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
		if hit and hit.Normal.Y > 0.8 and math.abs(hit.Position.Y - landPos.Y) < 3 and not workspace:Raycast(landPos + Vector3.new(0, 3, 0), hit.Position - landPos, solidParams) then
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

local function startStrike()
	landState = "strike"
	struck = false
	nextLandStrike = clock + STRIKE_COOLDOWN
	jawOpen = 1
	playClip("Attack", 1, 0.15, 0)
end

local function goToWater(threat, running)
	fleeFrom = threat
	if routeToWater() then
		landState = running and "runout" or "walkout"
		playClip(running and "Run" or "Walk", running and 1.3 or 1.1, running and 0.2 or 0.4)
		return true
	end
	strollTarget = pickStroll(threat)
	if strollTarget then
		landState = running and "flee" or "stroll"
		playClip(running and "Run" or "Walk", running and 1.3 or 1.1, running and 0.2 or 0.4)
		return true
	end
	return false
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

	local busy = landState == "runout" or landState == "walkout" or landState == "flee" or landState == "strike"
	if not busy and threat then
		if provoked and hasAttackClip and dist < LAND_STRIKE_RANGE and clock >= nextLandStrike then
			startStrike()
		elseif rank >= 3 then
			jawOpen = 1
			goToWater(threat, true)
		elseif rank == 2 then
			lingerTime += dt
			if lingerTime > LINGER_TIME then
				lingerTime = 0
				goToWater(threat, false)
			end
		else
			lingerTime = math.max(0, lingerTime - dt)
		end
	end

	local alert = threat ~= nil and rank >= 1
	local displayGoal = 0
	if landState == "walkin" then
		if walkToward(spot.rest, WALK_SPEED, 1.2, dt) then
			goSit(5, 9)
			settleFacing = CFrame.Angles(0, rng:NextNumber(-1.8, 1.8), 0):VectorToWorldSpace(flatOf(spot.edge - landPos))
		end
	elseif landState == "stroll" or landState == "flee" then
		local running = landState == "flee"
		if not strollTarget or walkToward(strollTarget, running and RUN_SPEED or WALK_SPEED, running and 2.5 or 1.2, dt) then
			strollTarget = nil
			goSit(running and 3 or 4, running and 6 or 8)
		end
	elseif landState == "strike" then
		if threat and anim.t < 0.65 then
			facing = flatOf(rotateToward(facing, flatOf(threat.Position - landPos), 2.2 * dt))
		end
		if not struck and anim.t >= 0.7 and anim.t <= 1.2 and provoked then
			if tuskHits(provoked.Parent) then
				struck = true
				if localPlayer and localPlayer.UserId == provokedId then
					if strikeRemote then
						strikeRemote:FireServer()
					end
					local root = myCharacter()
					if root then
						root.AssemblyLinearVelocity += facing * STRIKE_KNOCK + Vector3.new(0, 10, 0)
					end
				end
			end
		end
		if clipDone() then
			if provoked and dist < LAND_STRIKE_RANGE then
				if clock >= nextLandStrike then
					startStrike()
				end
			elseif provoked then
				if not goToWater(provoked, true) then
					goSit(1, 2)
				end
			else
				goSit(2, 4)
			end
		end
	elseif landState == "sit" or landState == "look" then
		if not alert and settleFacing then
			facing = flatOf(rotateToward(facing, flatOf(settleFacing), 0.4 * dt))
			if facing:Dot(flatOf(settleFacing)) > 0.995 then
				settleFacing = nil
			end
		end
		if alert then
			local toThreat = flatOf(threat.Position - landPos)
			facing = flatOf(rotateToward(facing, toThreat, 0.7 * dt))
			if landState == "look" then
				landState = "sit"
				playClip("Sit", 1, 0.4)
			end
			if rank >= 2 then
				displayGoal = 1
			end
			barkLeft -= dt
			if barkLeft <= 0 then
				barkLeft = rank >= 2 and rng:NextNumber(1, 2) or rng:NextNumber(2, 4)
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
		if anim.name == "LieDown" or anim.name == "Attack" then
			playClip(running and "Run" or "Walk", running and 1.3 or 1, 0.25)
		end
		local arrived = walkToward(spot.edge, running and RUN_SPEED or WALK_SPEED, running and 2.5 or 1.4, dt)
		local nearWater = (Vector3.new(landPos.X, 0, landPos.Z) - Vector3.new(spot.edge.X, 0, spot.edge.Z)).Magnitude < (running and 3 or 1.5)
		if arrived or nearWater then
			startSlide(running)
			return
		end
	end

	local pose = landPose(dt)
	if landState == "sleep" then
		local breath = math.sin(breathePhase * 1.1)
		if pose.Chest_M then
			pose.Chest_M = pose.Chest_M * CFrame.new(0, breath * 0.07, 0) * CFrame.fromAxisAngle(rig.Chest_M.x, breath * 0.03)
		end
	end
	if landState == "sit" and displayGoal == 0 then
		headLookIn -= dt
		if headLookIn <= 0 then
			headLookIn = rng:NextNumber(1.5, 4)
			headLookGoal = rng:NextNumber() < 0.3 and 0 or rng:NextNumber(-0.6, 0.6)
		end
	else
		headLookGoal = 0
	end
	headLook = damp(headLook, headLookGoal, 3, dt)
	display = damp(display, displayGoal, 3, dt)
	if pose.Neck_M and math.abs(headLook) > 0.001 then
		pose.Neck_M = pose.Neck_M * CFrame.fromAxisAngle(rig.Neck_M.y, headLook * 0.6)
		if pose.Neck1_M then
			pose.Neck1_M = pose.Neck1_M * CFrame.fromAxisAngle(rig.Neck1_M.y, headLook * 0.4)
		end
	end
	if display > 0.01 and pose.Neck_M and pose.Head_M then
		pose.Neck_M = pose.Neck_M * CFrame.fromAxisAngle(rig.Neck_M.x, 0.3 * display)
		pose.Head_M = pose.Head_M * CFrame.fromAxisAngle(rig.Head_M.x, -0.3 * display)
	end
	if jawOpen > 0.01 and pose.Jaw_M then
		pose.Jaw_M = pose.Jaw_M * CFrame.fromAxisAngle(rig.Jaw_M.x, -0.4 * math.clamp(jawOpen, 0, 1))
	end
	jawOpen = damp(jawOpen, 0, 2.2, dt)
	applyBlend(pose, 1)
	body.CFrame = (landCFrame(landPos, landUp, facing, currentLift())) + Vector3.yAxis * GroundContact.offset(model)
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
	local lift = math.sin(k * math.pi) * (mode == "climb" and 1 or 0.5)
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

local function poseBone(name, addYaw, addLift, addPitch)
	local a, b = SWIM_ANGLES[name], BOTTLE_ANGLES[name]
	local u = upright
	setBone(name, a[1] + (b[1] - a[1]) * u + addYaw, a[2] + (b[2] - a[2]) * u + addLift, a[3] + (b[3] - a[3]) * u + addPitch)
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
	if not strikeRemote then
		strikeRemote = model:FindFirstChild("Strike")
	end
	snd.update(dt)
	snd.fx(dt)

	local doing = mode == "land" and landState or (mode == "water" and (attackPhase ~= "idle" and provoked and "defend" or (state == "surface" and restSleep and "sleepfloat" or state)) or mode)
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
				hauloutPhase = "swim"
				hauloutTime = 0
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
					hauloutPhase = "swim"
					hauloutTime = 0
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
				interestLeft = rng:NextNumber(20, 35)
				orbitSide = rng:NextNumber() < 0.5 and -1 or 1
				curiousMode = "orbit"
				stareIn = rng:NextNumber(4, 8)
				shoreWait = 0
				setState("curious")
			else
				boredLeft = rng:NextNumber(15, 30)
			end
		end
	end
	boredLeft -= dt
	shyLeft -= dt

	if friend then
		interestLeft -= dt
		if interestLeft <= 0 and state == "curious" then
			friend = nil
			boredLeft = rng:NextNumber(20, 40)
			setState("cruise")
			target = pickWander()
		end
	end

	local desiredSpeed = CRUISE_SPEED
	local desiredDir = nil
	local turnRate = 0.9
	local burst = false
	local resting = false
	local grazing = false
	local wantUpright = 0
	local wantScull = 0
	local wantPitch = 0
	local wantTilt = 0
	local wantLook = 0
	local wantRaise = 0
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
			if dist < 11 and dist > 0.1 and root.AssemblyLinearVelocity:Dot(toMe.Unit) > 13 then
				threat = root
				break
			end
		end
	end
	if threat and dartLeft <= 0 and not provoked then
		dartLeft = rng:NextNumber(1.6, 2.4)
		dartFrom = threat
		shyLeft = rng:NextNumber(6, 10)
		curiousMode = "orbit"
		if state == "surface" and surfacePhase ~= "dive" then
			surfacePhase = "dive"
			diveLeft = 0.8
		end
		if state == "haulout" or state == "forage" then
			setState("cruise")
			target = pickWander()
			haulTimer = math.max(haulTimer, rng:NextNumber(30, 50))
		end
	end

	local nearSpot = false
	if state == "haulout" and spot and hauloutPhase == "swim" then
		local toWater = spot.water - position
		local flatDist = Vector3.new(toWater.X, 0, toWater.Z).Magnitude
		nearSpot = flatDist < 16
		if flatDist < 4 then
			hauloutPhase = "edge"
			hauloutTime = 0
		elseif stateTime > 30 then
			setState("cruise")
			target = pickWander()
		else
			local goal = spot.water
			if flatDist < 12 then
				goal = Vector3.new(goal.X, SWIM_TOP - 0.3, goal.Z)
			end
			desiredDir = (goal - position).Unit
			desiredSpeed = CRUISE_SPEED * 1.1
			turnRate = 1.3
		end
	end
	if state == "haulout" and spot and hauloutPhase == "edge" then
		nearSpot = true
		hauloutTime += dt
		local edgeGoal = Vector3.new(spot.edge.X, SWIM_TOP - 0.3, spot.edge.Z)
		local toEdge = Vector3.new(edgeGoal.X - position.X, 0, edgeGoal.Z - position.Z)
		if toEdge.Magnitude < NOSE_LEN - 1 or hauloutTime > 8 then
			startClimb()
			return
		end
		desiredDir = (edgeGoal - position).Unit
		desiredSpeed = CRUISE_SPEED * 0.8
		turnRate = 1.3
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
				if toSpot.Magnitude > 5 then
					desiredDir = toSpot.Unit
					desiredSpeed = CURIOUS_SPEED * 0.8
					turnRate = 1.5
				elseif shoreWait <= 0 then
					shoreWait = rng:NextNumber(5, 8)
					beginSurface(rng:NextNumber(6, 10), friend, "curious")
				else
					desiredDir = CFrame.Angles(0, orbitSide * 0.8, 0):VectorToWorldSpace(flatOf(moveDir))
					desiredSpeed = CRUISE_SPEED * 0.6
					turnRate = 1
				end
			else
				local offset = Vector3.new(position.X - friendWater.X, 0, position.Z - friendWater.Z)
				local dist = offset.Magnitude
				local radius = ORBIT_RADIUS * (shyLeft > 0 and 1.6 or 1)
				if curiousMode == "stare" then
					modeLeft -= dt
					local toFriend = friend.Position - position
					desiredDir = flatOf(toFriend)
					desiredSpeed = dist > PERSONAL_SPACE + 2 and 1.2 or 0.2
					turnRate = 1.8
					wantUpright = 0.35
					wantScull = 1
					wantTilt = math.sin(clock * 1.1) * 0.25
					wantLook = math.sin(clock * 0.9) * 0.2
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
						turnRate = 1.6
					else
						local radial = dist > 0.1 and offset.Unit or Vector3.xAxis
						local tangent = Vector3.yAxis:Cross(radial) * orbitSide
						local correction = radial * math.clamp((radius - dist) * 0.25, -1, 1)
						local depthGoal = math.min(friendWater.Y, SWIM_TOP) + math.sin(clock * 0.5) * 1.5
						local depthFix = Vector3.new(0, math.clamp((depthGoal - position.Y) * 0.2, -0.45, 0.45), 0)
						desiredDir = (tangent + correction + depthFix).Unit
						desiredSpeed = CURIOUS_SPEED * 0.75
						turnRate = 1.8
						if rng:NextNumber() < dt * 0.08 then
							orbitSide = -orbitSide
						end
						stareIn -= dt
						if stareIn <= 0 and shyLeft <= 0 and dist < radius * 1.4 then
							curiousMode = "stare"
							modeLeft = rng:NextNumber(3, 5)
						end
					end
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
		desiredSpeed = CRUISE_SPEED * (0.85 + 0.2 * math.sin(clock * 0.3))
		turnRate = 0.9
		if not friend and not provoked and dartLeft <= 0 then
			forageIn -= dt
			if forageIn <= 0 then
				forageIn = rng:NextNumber(15, 30)
				if rng:NextNumber() < FORAGE_CHANCE then
					local floor = workspace:Raycast(position, Vector3.new(0, -40, 0), solidParams)
					if floor and floor.Normal.Y > 0.7 and position.Y - floor.Position.Y > 5 then
						forageLeft = rng:NextNumber(14, 26)
						foragePhase = "descend"
						forageTurn = 0
						forageTurnGoal = 0
						siltIn = 0.5
						forageY = nil
						setState("forage")
					end
				end
			end
		end
	end

	if state == "forage" then
		forageLeft -= dt
		local flat = flatOf(moveDir)
		local floor = workspace:Raycast(position + Vector3.new(0, 1, 0), Vector3.new(0, -45, 0), solidParams)
		if not floor or floor.Normal.Y < 0.6 or forageLeft <= 0 or stateTime > 45 then
			beginSurface(rng:NextNumber(5, 9), nil, "cruise")
			breathLeft = 0
		else
			local tip, jaw = tuskPoints()
			local low = tip and math.min(tip.Y, jaw.Y - 0.6) or (position.Y - 4.5)
			local lowXZ = tip or (position + flat * 7)
			local under = workspace:Raycast(Vector3.new(lowXZ.X, low + 3, lowXZ.Z), Vector3.new(0, -12, 0), solidParams)
			local floorUnder = under and under.Position.Y or floor.Position.Y
			if foragePhase == "descend" then
				desiredDir = (flat + Vector3.new(0, -0.7, 0)).Unit
				desiredSpeed = CRUISE_SPEED * 0.8
				turnRate = 1
				wantPitch = FORAGE_PITCH * 0.5
				if low - floorUnder < 2.5 or position.Y - floor.Position.Y < FLOOR_CLEAR + 2.2 then
					foragePhase = "graze"
					forageY = position.Y
				end
			else
				grazing = true
				forageTurnIn -= dt
				if forageTurnIn <= 0 then
					forageTurnIn = rng:NextNumber(2, 4)
					forageTurnGoal = rng:NextNumber(-0.35, 0.35)
				end
				forageTurn = damp(forageTurn, forageTurnGoal, 1, dt)
				desiredDir = CFrame.Angles(0, forageTurn, 0):VectorToWorldSpace(flat)
				desiredSpeed = FORAGE_SPEED
				turnRate = 0.8
				wantPitch = FORAGE_PITCH
				wantLook = math.sin(clock * 1.7) * 0.5
				forageY = math.max(position.Y + (floorUnder + TUSK_CLEAR - low), floor.Position.Y + FLOOR_CLEAR)
				forageY = math.min(forageY, SWIM_TOP)
				siltIn -= dt
				if siltIn <= 0 and tip then
					siltIn = rng:NextNumber(0.8, 1.6)
					puff(Vector3.new(tip.X, floorUnder + 0.4, tip.Z), 6, 2.2, 1.5, Color3.fromRGB(132, 116, 92))
				end
			end
		end
	end

	breathLeft -= dt
	if breathLeft <= 0 and dartLeft <= 0 and not provoked and (state == "cruise" or (state == "curious" and curiousMode == "orbit")) then
		if state == "cruise" then
			beginSurface(rng:NextNumber(5, 9), nil, "cruise")
			if rng:NextNumber() < SLEEP_FLOAT_CHANCE then
				restSleep = true
				restFor = rng:NextNumber(20, 40)
			end
		else
			beginSurface(rng:NextNumber(3, 5), friend, "curious")
		end
	end

	if state == "surface" then
		local flat = flatOf(moveDir)
		if surfacePhase == "rise" then
			desiredDir = (flat + Vector3.new(0, 0.6, 0)).Unit
			desiredSpeed = CRUISE_SPEED
			turnRate = 1.2
			if position.Y >= SWIM_TOP - 0.6 then
				surfacePhase = "rest"
				restLeft = restFor
				barkLeft = rng:NextNumber(1.5, 3)
				snd.blowAt(Vector3.new(position.X, surfaceY, position.Z) + flat * 4)
				snd.play("snort")
			elseif stateTime > 10 then
				breathLeft = rng:NextNumber(10, 18)
				setState((returnTo == "curious" and friend) and "curious" or "cruise")
			end
		elseif surfacePhase == "rest" then
			resting = true
			restLeft -= dt
			wantUpright = 1
			wantScull = restSleep and 0.25 or 1
			desiredSpeed = 0.25
			turnRate = 0.8
			if lookTarget and (not lookTarget.Parent or (lookTarget.Position - position).Magnitude > WATCH_RANGE) then
				lookTarget = nil
			end
			if lookTarget then
				desiredDir = flatOf(lookTarget.Position - position)
				wantLook = math.sin(clock * 0.7) * 0.12
				wantTilt = math.sin(clock * 0.6) * 0.15
				barkLeft -= dt
				if barkLeft <= 0 then
					barkLeft = rng:NextNumber(3, 6)
					jawOpen = 1
				end
			elseif restSleep then
				desiredDir = flat
				wantLook = 0
				wantTilt = 0.12
			else
				desiredDir = flat
				wantLook = math.sin(clock * 0.6) * 0.6
			end
			if restLeft <= 0 then
				surfacePhase = "dive"
				diveLeft = 1.4
				restSleep = false
			end
		else
			diveLeft -= dt
			desiredDir = (flat + Vector3.new(0, -0.55, 0)).Unit
			desiredSpeed = CRUISE_SPEED
			turnRate = 1.4
			if diveLeft <= 0 then
				breathLeft = rng:NextNumber(20, 35)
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
			turnRate = 2.6
			burst = true
			resting = false
			grazing = false
			wantUpright = 0
			wantScull = 0
			wantPitch = 0
			wantTilt = 0
		end
	end

	if provoked then
		friend = nil
		if state == "curious" or state == "haulout" or state == "forage" then
			setState("cruise")
			target = pickWander()
		end
		local character = provoked.Parent
		local humanoid = character and character:FindFirstChildOfClass("Humanoid")
		local rootPos = provoked.Position
		local aimPos = Vector3.new(rootPos.X, math.min(rootPos.Y - 1, surfaceY - 1.2), rootPos.Z)
		local targetWet = isWater(rootPos) or isWater(rootPos - Vector3.new(0, 2.5, 0)) or (humanoid ~= nil and humanoid:GetState() == Enum.HumanoidStateType.Swimming)
		local toTarget = aimPos - position
		local d = toTarget.Magnitude
		if state == "surface" and surfacePhase ~= "dive" and d < WARY_RANGE then
			surfacePhase = "dive"
			diveLeft = 0.8
		end
		resting = false
		grazing = false
		wantUpright, wantScull, wantPitch, wantTilt = 0, 0, 0, 0
		if targetWet and d < DEFEND_RANGE then
			dartLeft = 0
			attackingNow = true
			goalReach = d + 0.5
			avoidLeft = 0
			burst = true
			attackTime += dt
			local flatTo = flatOf(toTarget)
			if attackPhase == "recoil" then
				desiredDir = strikeRecoil
				desiredSpeed = CURIOUS_SPEED
				turnRate = 2.2
				if attackTime > 1.3 then
					attackPhase = "approach"
					attackTime = 0
				end
			elseif attackPhase == "lunge" then
				desiredDir = d > 0.1 and toTarget.Unit or moveDir
				desiredSpeed = CHARGE_SPEED
				turnRate = 2.4
				wantRaise = attackTime < 0.3 and 1 or -1
				local hitIt = attackTime >= 0.15 and tuskHits(character)
				if hitIt then
					nextStrike = clock + STRIKE_COOLDOWN
					if localPlayer and localPlayer.UserId == provokedId then
						if strikeRemote then
							strikeRemote:FireServer()
						end
						local root = myCharacter()
						if root then
							root.AssemblyLinearVelocity += moveDir * STRIKE_KNOCK + Vector3.new(0, 8, 0)
						end
					end
					local side = Vector3.new(-flatTo.Z, 0, flatTo.X) * (rng:NextNumber() < 0.5 and -1 or 1)
					strikeRecoil = (-flatTo * 0.6 + side + Vector3.new(0, -0.3, 0)).Unit
					attackPhase = "recoil"
					attackTime = 0
				elseif attackTime > 1.1 then
					nextStrike = clock + 0.6
					strikeRecoil = (moveDir + Vector3.new(0, -0.2, 0)).Unit
					attackPhase = "recoil"
					attackTime = 0
				end
			else
				attackPhase = "approach"
				desiredDir = d > 0.1 and toTarget.Unit or moveDir
				desiredSpeed = ATTACK_SWIM_SPEED
				turnRate = 2.6
				if d < 11 and clock >= nextStrike and moveDir:Dot(toTarget.Unit) > 0.5 then
					attackPhase = "lunge"
					attackTime = 0
					jawOpen = 1
				end
			end
		elseif d < WARY_RANGE then
			attackPhase = "approach"
			local away = Vector3.new(position.X - rootPos.X, 0, position.Z - rootPos.Z)
			away = away.Magnitude > 0.1 and away.Unit or flatOf(moveDir)
			local down = position.Y > SWIM_TOP - 7 and -0.4 or 0
			desiredDir = (away + Vector3.new(0, down, 0)).Unit
			desiredSpeed = CURIOUS_SPEED
			turnRate = 2
			burst = true
		end
	else
		attackPhase = "idle"
	end

	if avoidLeft > 0 then
		avoidLeft -= dt
		desiredDir = avoidDir
		turnRate = math.max(turnRate, 2)
	end

	if friend and desiredDir and not resting then
		local away = position - friend.Position
		local gap = away.Magnitude
		if gap < PERSONAL_SPACE and gap > 0.01 then
			desiredDir = (desiredDir + away.Unit * (PERSONAL_SPACE - gap) * 0.5).Unit
			turnRate = math.max(turnRate, 2)
		end
	end

	if desiredDir then
		if resting or grazing then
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
	speed = damp(speed, desiredSpeed, burst and 2.2 or (hover and 1.5 or 0.9), dt)
	local freq = hover and 0.35 or (0.45 + speed * 0.075)
	phase = (phase + dt * freq * math.pi * 2) % (math.pi * 2)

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
		avoidLeft = 1.5
		target = pickWander()
		if state == "forage" then
			forageTurnGoal = 0
		end
	end

	local slow = resting or (hover and not grazing)
	local noseLen = NOSE_LEN - 4 * upright

	checkTimer -= dt
	if checkTimer <= 0 and not slow and not nearSpot and not attackingNow then
		checkTimer = 0.1
		local reach = math.min(NOSE_LEN + math.max(4, speed * 0.5), goalReach)
		local wall = workspace:Raycast(position, moveDir * reach, solidParams)
		if wall and not (state == "forage" and wall.Normal.Y > 0.6) then
			steerOff(wall.Normal, 0.6)
			if state == "cruise" then
				wallHits += 1
				if wallHits >= 6 then
					target = pickWander()
				end
			end
		elseif avoidLeft <= 0 then
			local ahead = position + flatDir * reach
			local aheadOk
			if state == "forage" then
				aheadOk = isWater(ahead) and (not waterReady or flatFromHome(ahead) <= territoryRange())
			else
				aheadOk = isSwimmable(Vector3.new(ahead.X, math.min(ahead.Y, SWIM_TOP), ahead.Z))
			end
			if not aheadOk then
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
			speed = math.min(speed, 2.5)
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
			steerOff(blockNormal, 0.7)
		end
	end

	local nextPosition = slideMove and (position + slideMove) or (position + moveDir * allowed)
	local floorBelow = workspace:Raycast(position + Vector3.new(0, 1, 0), Vector3.new(0, -16, 0), solidParams)
	local floorGap = floorBelow and (position.Y - floorBelow.Position.Y) or 99
	uprightCap = math.clamp((floorGap - 2.5) / 6, 0, 1)

	local top = attackingNow and (surfaceY - 1.2) or SWIM_TOP
	if resting then
		local goalY = math.clamp(restY, (floorBelow and floorBelow.Position.Y + FLOOR_CLEAR) or -math.huge, surfaceY - 0.8)
		nextPosition = Vector3.new(nextPosition.X, damp(position.Y, goalY, 2, dt), nextPosition.Z)
	elseif grazing and forageY then
		nextPosition = Vector3.new(nextPosition.X, damp(position.Y, forageY, 3, dt), nextPosition.Z)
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
	elseif slow or grazing then
		position = Vector3.new(position.X, nextPosition.Y, position.Z)
		speed = damp(speed, 0, 4, dt)
		if grazing and avoidLeft <= 0 then
			turnHome()
		end
	elseif nearSpot then
		startClimb()
		return
	else
		speed = damp(speed, 0.5, 4, dt)
		if avoidLeft <= 0 then
			turnHome()
		end
	end

	upright = damp(upright, math.min(wantUpright, uprightCap), 2, dt)
	scull = damp(scull, wantScull, 3, dt)
	extraPitch = damp(extraPitch, wantPitch, 2, dt)
	headTilt = damp(headTilt, wantTilt, 4, dt)
	look = damp(look, wantLook, 3, dt)
	neckRaise = damp(neckRaise, wantRaise * 0.45, 9, dt)
	roll = damp(roll, math.clamp(turnSmooth * 0.25, -0.5, 0.5) * (1 - upright), 3, dt)

	local swim = 1 - upright
	local sweep = math.sin(phase)
	local bend = math.clamp(turnSmooth * 0.09, -0.22, 0.22) * swim
	local hipAmp = (hover and 0.12 or (burst and 0.42 or 0.32)) * swim
	local steer = math.clamp(turnSmooth * 0.3, -0.6, 0.6) * swim


	poseBone("Spine1_M", bend * 0.5 - sweep * 0.08 * swim, 0, 0)
	poseBone("Chest_M", bend * 0.6 + sweep * 0.03 * swim, 0, math.abs(sweep) * 0.03 * swim)
	poseBone("Neck_M", bend * 0.8 + look * 0.5, 0, neckRaise)
	poseBone("Neck1_M", bend * 0.4 + look * 0.3, 0, neckRaise * 0.4)
	poseBone("Head_M", look * 0.3, headTilt, -neckRaise * 0.3)

	jawOpen = damp(jawOpen, 0, 2, dt)
	setBone("Jaw_M", 0, 0, -0.4 * math.clamp(jawOpen, 0, 1) * (0.6 + 0.4 * math.sin(clock * 9)))

	local scullWave = math.sin(clock * 2.2) * scull
	local extendR = math.max(-steer, 0) * 0.9 + scull * 0.5
	local extendL = math.max(steer, 0) * 0.9 + scull * 0.5
	poseBone("Shoulder_R", 0, scullWave * 0.15, scullWave * 0.3)
	poseBone("Shoulder_L", 0, -scullWave * 0.15, scullWave * 0.3)
	poseBone("Elbow_R", extendR, 0, 0)
	poseBone("Elbow_L", -extendL, 0, 0)

	local hipYaw = sweep * hipAmp + bend * 0.6
	local hang = math.sin(clock * 0.8) * 0.06 * upright
	poseBone("Hip_R", hipYaw, 0, hang)
	poseBone("Hip_L", hipYaw, 0, hang)
	local spreadR = math.max(-sweep, 0) * 0.45 * swim
	local spreadL = math.max(sweep, 0) * 0.45 * swim
	poseBone("Ankle_R", 0, -spreadR, 0)
	poseBone("Ankle_L", 0, spreadL, 0)

	local forward = moveDir
	if math.abs(forward.Y) > 0.97 then
		forward = Vector3.new(forward.X + 0.01, math.sign(forward.Y) * 0.97, forward.Z).Unit
	end
	local bob = math.sin(clock * 0.6) * (0.05 + 0.1 * upright)
	local wobble = sweep * 0.035 * swim
	local base = CFrame.lookAt(position, position + forward) * CFrame.Angles(0, wobble, roll) * CFrame.Angles(extraPitch + BOTTLE_PITCH * upright, 0, 0)
	body.CFrame = base * CFrame.new(-PIVOT) + Vector3.new(0, bob, 0)

	local head = allBones.Head_M
	if head then
		restY = position.Y + (surfaceY + HEAD_OUT - head.TransformedWorldCFrame.Y)
	end

	pushPlayer(base, moveDir * speed)
end)
