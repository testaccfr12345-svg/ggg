-- (keeps its drawn body on the ground once it keeps still: asleep, lying, sitting, standing - AnimalGroundContact)
local GroundContact = require(game:GetService("ReplicatedStorage"):WaitForChild("AnimalGroundContact"))
-- (leg shot: it limps; an arrow landing near it: it runs off and settles somewhere new - AnimalRelocate)
local Relocate = require(game:GetService("ReplicatedStorage"):WaitForChild("AnimalRelocate"))
local RunService = game:GetService("RunService")
local Players = game:GetService("Players")
local Debris = game:GetService("Debris")

local model = script.Parent
local body = model:WaitForChild("penguin")
local terrain = workspace.Terrain

local BODY_UP = 1.813
local PRONE_UP = 0.85
local WALK_SPEED = 2.2
local RUN_SPEED = 6.5
local SLIDE_SPEED = 11
local SWIM_SPEED = 10
local FOLLOW_SPEED = 22
local FAST_SWIM = 34
local TRAVEL_SWIM = 18
local PORPOISE_SPEED = 15
local GROUP_RANGE = 30
local NEAR_GAP = 4.5
local SPACING = 2.2
local ALARM_RANGE = 14
local ALARM_CHANCE = 0.7
local RUSH_RANGE = 16
local RUSH_SPEED = 19
local RUN_FLEE_CHANCE = 0.8
local WALK_RANGE = 7
local WALK_FLEE_CHANCE = 0.06
local PERSONAL_SPACE = 3.2
local CURIOUS_RANGE = 14
local CURIOUS_CHANCE = 0.35
local LAND_TIME_MIN, LAND_TIME_MAX = 60, 150
local SWIM_TIME_MIN, SWIM_TIME_MAX = 30, 70
local HESITATE_MIN, HESITATE_MAX = 3, 8
local CALM_TIME_MIN, CALM_TIME_MAX = 8, 14
local SAFE_RANGE = 30
local DEFAULT_TERRITORY = 120
local WANDER_RADIUS = 30
local NOSE_LEN = 2
local BODY_CLEAR = 0.7
local FLOOR_CLEAR = 1.1
local SURFACE_DEPTH = 1
local FLOAT_DEPTH = 0.45
local MARGIN = 2
local REST_MIN, REST_MAX = 3, 8
local GRAVITY = 30

local rng = Random.new()

-- ============================================================================================
-- SOUNDS (2026-11-20, made with ElevenLabs - files in "Sounds/Penguin"; ids are the uploaded Roblox audio,
-- "rbxassetid://0" = not uploaded yet: skipped). start / stop = the part of the file that is the sound (measured),
-- vol = loudness (vol * 0.5 is used). The braying call with the head-up display (and the others answering), an alarm
-- squawk as it flees, a rough squawk when hit, splashes diving in / hopping out / porpoising, flaps and the shake-off,
-- the swish of a belly-slide.
-- ============================================================================================
local PENGUIN_SOUNDS = {
	call = { { id = "rbxassetid://74848339215178", start = 0, stop = 1.6, vol = 1.6 }, { id = "rbxassetid://109381564872412", start = 0.04, stop = 1.8, vol = 1.1 }, { id = "rbxassetid://134180600272366", start = 0, stop = 0.9, vol = 1.8 } },
	squawk = { { id = "rbxassetid://125190267685590", start = 0.02, stop = 0.36, vol = 2.6 }, { id = "rbxassetid://100039453716462", start = 0.06, stop = 0.38, vol = 3.2 } },
	hurt = { { id = "rbxassetid://79555362655091", start = 0.04, stop = 0.42, vol = 1.8 }, { id = "rbxassetid://132679759197620", start = 0.02, stop = 0.3, vol = 3.6 } },
	splash = { { id = "rbxassetid://109235120026665", start = 0, stop = 0.84, vol = 1 }, { id = "rbxassetid://132961146346948", start = 0.02, stop = 0.88, vol = 0.9 } },
	flap = { { id = "rbxassetid://129133958149704", start = 0.04, stop = 0.8, vol = 2.8 }, { id = "rbxassetid://95601949049896", start = 0.06, stop = 0.76, vol = 2 } },
	slide = { { id = "rbxassetid://73017724237025", start = 0.18, stop = 1.4, vol = 12 }, { id = "rbxassetid://89988147401280", start = 0.14, stop = 1.42, vol = 13 } },
}
-- how far each carries (studs)
local PENGUIN_SOUND_RANGE = { call = 140, squawk = 60, hurt = 70, splash = 50, flap = 20, slide = 30 }
-- the voice: one at a time (hurt > squawk > call); splashes, flaps and slides go alongside
local PENGUIN_VOICE = { hurt = 3, squawk = 2, call = 1 }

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
		x = rest:VectorToObjectSpace(Vector3.xAxis),
		y = rest:VectorToObjectSpace(Vector3.yAxis),
		z = rest:VectorToObjectSpace(Vector3.zAxis),
	}
end

local function rigCF(name, yaw, lift, pitch)
	local r = rig[name]
	if not r then
		return CFrame.new()
	end
	return CFrame.fromAxisAngle(r.y, yaw) * CFrame.fromAxisAngle(r.z, lift) * CFrame.fromAxisAngle(r.x, pitch)
end

local function radPose(list)
	local out = {}
	for name, a in pairs(list) do
		out[name] = { math.rad(a[1]), math.rad(a[2]), math.rad(a[3]) }
	end
	return out
end

local SWIM_POSE = radPose({ joint8 = { 0, -68, 0 }, joint32 = { 0, 68, 0 }, joint14 = { 0, 0, -90 }, joint24 = { 0, 0, -90 }, joint4 = { 0, 0, 10 }, joint5 = { 0, 0, 75 } })
local FLOAT_POSE = radPose({ joint8 = { 0, -40, 0 }, joint32 = { 0, 40, 0 }, joint14 = { 0, 0, -60 }, joint24 = { 0, 0, -60 }, joint4 = { 0, 0, 40 }, joint5 = { 0, 0, 45 } })
local SLIDE_POSE = radPose({ joint8 = { 15, -75, 0 }, joint32 = { -15, 75, 0 }, joint4 = { 0, 0, 35 }, joint5 = { 0, 0, 50 }, joint14 = { 0, 0, -70 }, joint24 = { 0, 0, -70 } })
local LIE_POSE = radPose({ joint8 = { 0, -12, 0 }, joint32 = { 0, 12, 0 }, joint4 = { 0, 0, 12 }, joint5 = { 0, 0, 60 }, joint14 = { 0, 0, -80 }, joint24 = { 0, 0, -80 } })
local OVERLAYS = {
	preen = radPose({ joint4 = { 70, 0, -35 }, joint5 = { 30, 0, -35 }, joint32 = { 0, 25, 0 } }),
	preenL = radPose({ joint4 = { -70, 0, -35 }, joint5 = { -30, 0, -35 }, joint8 = { 0, -25, 0 } }),
	call = radPose({ joint4 = { 0, 0, 45 }, joint5 = { 0, 0, 35 }, joint8 = { 0, -35, 0 }, joint32 = { 0, 35, 0 } }),
	doze = radPose({ joint4 = { 0, 0, -22 }, joint5 = { 0, 0, -18 } }),
	flap = radPose({ joint8 = { 0, -95, 0 }, joint32 = { 0, 95, 0 } }),
	alert = radPose({ joint4 = { 0, 0, 12 }, joint5 = { 0, 0, 8 }, joint8 = { 0, -18, 0 }, joint32 = { 0, 18, 0 } }),
}
local overlayW = {}
for name in pairs(OVERLAYS) do
	overlayW[name] = 0
end

local clips = {}
do
	local ok, data = pcall(function()
		return require(model:WaitForChild("PenguinLandClips", 10))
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
			if clip.loop then
				for _, list in pairs(frames) do
					local n = #list
					if n > 3 then
						local m = math.max(2, math.floor(n * 0.25))
						local first = list[1]
						for i = n - m + 1, n do
							local w = (i - (n - m)) / m
							list[i] = list[i]:Lerp(first, w * w * (3 - 2 * w))
						end
					end
				end
			end
			clips[clipName] = { length = clip.length, loop = clip.loop, count = clip.frames, frames = frames }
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

local anim = { name = "Idle", t = 0, speed = 1, prevName = nil, prevT = 0, prevSpeed = 1, fade = 1, fadeTime = 0.3 }

local function playClip(name, speed, fadeTime, startT)
	if not clips[name] then
		name = "Idle"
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

local startOnLand = not isWater(start) and not isWater(start - Vector3.new(0, 2, 0))
local surfaceY = start.Y
local SWIM_TOP = surfaceY - SURFACE_DEPTH
local waterReady = false

local solidParams = RaycastParams.new()
solidParams.FilterType = Enum.RaycastFilterType.Exclude
solidParams.IgnoreWater = true
solidParams.RespectCanCollide = true
local filterAge = 1

local flock = shared.PenguinFlock
if type(flock) ~= "table" or type(flock.list) ~= "table" then
	flock = { list = {}, nextId = 0 }
	shared.PenguinFlock = flock
end
flock.nextId += 1
local me = { id = flock.nextId, model = model, pos = start, mode = "land", dir = Vector3.new(0, 0, -1), fleeId = 0, threatPos = nil, intent = nil, porpoising = false, callId = 0, speed = 0 }
table.insert(flock.list, me)
model.AncestryChanged:Connect(function()
	if not model:IsDescendantOf(workspace) then
		local index = table.find(flock.list, me)
		if index then
			table.remove(flock.list, index)
		end
		if me.intent and me.intent.leader == me then
			me.intent.cancelled = true
		end
	end
end)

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
	for _, other in ipairs(flock.list) do
		if other ~= me and other.model.Parent then
			table.insert(ignore, other.model)
		end
	end
	solidParams.FilterDescendantsInstances = ignore
end
refreshFilter(0)

local function territoryRange()
	local value = model:GetAttribute("Territory")
	return typeof(value) == "number" and value > 0 and value or DEFAULT_TERRITORY
end

local home = Vector3.new(start.X, SWIM_TOP - 1.5, start.Z)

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
	if isWater(anchor) or isWater(anchor - Vector3.new(0, 2, 0)) then
		return anchor
	end
	local found
	for r = 4, 160, 4 do
		for a = 0, 23 do
			local angle = a * math.pi / 12
			local p = anchor + Vector3.new(math.cos(angle) * r, 0, math.sin(angle) * r)
			for _, dy in ipairs({ -2, -5, -9 }) do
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
	for push = 20, 0, -2 do
		local p = found + out * push
		for _, dy in ipairs({ -3, -6, -9 }) do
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
	local h = Vector3.new(w.X, SWIM_TOP - 1.5, w.Z)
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

local function groundAt(p)
	local hit = workspace:Raycast(Vector3.new(p.X, p.Y + 5, p.Z), Vector3.new(0, -12, 0), solidParams)
	if hit and not isWater(hit.Position + Vector3.new(0, 0.5, 0)) then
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
			if not isWater(Vector3.new(p.X, surfaceY - 1.2, p.Z)) then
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
				if not hit or hit.Normal.Y < 0.85 or hit.Position.Y < surfaceY - 1 or hit.Position.Y > surfaceY + 3 or isWater(hit.Position + Vector3.new(0, 0.5, 0)) then
					ok = false
					break
				end
				table.insert(restHits, hit.Position)
			end
			local edgeHit
			if ok then
				local p = home + dir * (edge + 1.2)
				edgeHit = workspace:Raycast(Vector3.new(p.X, surfaceY + 30, p.Z), Vector3.new(0, -60, 0), solidParams)
				if not edgeHit or edgeHit.Normal.Y < 0.7 or edgeHit.Position.Y < surfaceY - 1.5 or edgeHit.Position.Y > surfaceY + 2.5 then
					ok = false
				end
			end
			if ok and workspace:Spherecast(restHits[2] + Vector3.new(0, 2, 0), 1.2, Vector3.new(0, 0.1, 0), solidParams) then
				ok = false
			end
			if ok and flatFromHome(restHits[3]) <= territoryRange() + 10 then
				local water
				for back = 3, 14, 1 do
					local p = home + dir * (edge - back)
					local q = Vector3.new(p.X, surfaceY - 1.3, p.Z)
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
						rest = restHits[rng:NextInteger(1, 3)],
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
		if isWater(Vector3.new(p.X, surfaceY - 1.2, p.Z)) then
			edgeD = d
			break
		end
	end
	if not edgeD then
		return nil
	end
	local edgeP = pos + toWater * math.max(edgeD - 1.2, 0)
	local edgeHit = workspace:Raycast(Vector3.new(edgeP.X, surfaceY + 30, edgeP.Z), Vector3.new(0, -60, 0), solidParams)
	local water
	for extra = 3, 16 do
		local p = pos + toWater * (edgeD + extra)
		local q = Vector3.new(p.X, surfaceY - 1.3, p.Z)
		if isWater(q) and isWater(q - Vector3.new(0, 2, 0)) then
			water = q
			break
		end
	end
	if not edgeHit or not water or edgeHit.Position.Y > surfaceY + 4 then
		return nil
	end
	return { dir = -toWater, water = water, edge = edgeHit.Position, rest = pos }
end

scanSpots()

local localPlayer = Players.LocalPlayer
local clock = 0
local mode = "water"
local landPos = home
local landUp = Vector3.yAxis
local facing = flatOf(body.CFrame.LookVector)
local landState = "idle"
local goal = nil
local goalKind = nil
local goalSpeed = WALK_SPEED
local proneK = 0
local proneWant = 0
local action = nil
local actionLeft = 0
local actTimer = rng:NextNumber(1, 3)
local lookYaw, lookGoal, lookIn = 0, 0, 1
local tilt = 0
local landTotal = 0
local restGoal = rng:NextNumber(LAND_TIME_MIN, LAND_TIME_MAX)
local spot = nil
local fleeLeft = 0
local fleeFrom = nil
local alertLeft = 0
local alertTarget = nil
local cohesionIn = 0
local curiousCooldown = rng:NextNumber(5, 15)
local curiousTarget = nil
local curiousLeft = 0
local seenFleeId = {}
local seenCallId = {}
local episodes = {}
local stillTime = {}
local intentWait = 0
local diveDelay = nil
local lieLeft = 0
local shakeLeft = 0
local slideKick = 0

-- ---- sounds: a few ready Sound objects on the penguin (loaded at the start, reused - they play on the exact frame)
local snd = { pool = {}, voice = { untilT = 0 }, queue = {}, hitSeen = model:GetAttribute("AttackUntil") }
do
	local preload = {}
	for kind, list in pairs(PENGUIN_SOUNDS) do
		snd.pool[kind] = {}
		local range = PENGUIN_SOUND_RANGE[kind] or 30
		for _, e in ipairs(list) do
			if e.id and e.id ~= "rbxassetid://0" then
				local att = Instance.new("Attachment")
				att.Name = "Sound_" .. kind
				att.Parent = body
				local so = Instance.new("Sound")
				so.SoundId = e.id
				so.RollOffMode = Enum.RollOffMode.LinearSquare
				so.RollOffMinDistance = math.min(10, range * 0.15)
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
function snd.play(kind, volMul, at)
	local list = snd.pool[kind]
	if not list or #list == 0 then
		return
	end
	local where = at or body.Position
	local cam = workspace.CurrentCamera
	if cam and (cam.CFrame.Position - where).Magnitude > (PENGUIN_SOUND_RANGE[kind] or 30) then
		return
	end
	local prio = PENGUIN_VOICE[kind]
	local v = snd.voice
	if prio and clock < v.untilT + 0.1 then
		if v.snd and prio > (PENGUIN_VOICE[v.kind] or 0) then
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
	so.PlaybackSpeed = rng:NextNumber(0.95, 1.06)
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
local stuckTime = 0
local lastStepPos = Vector3.zero
local waterRollIn = 0
local dartRoot = nil
local lastShake = -100
local travelFast = false

local moveDir = Vector3.new(facing.X, 0, facing.Z)
local speed = 0
local roll = 0
local turnSmooth = 0
local state = "swim"
local stateTime = 0
local target = home
local swimTotal = 0
local swimGoal = rng:NextNumber(SWIM_TIME_MIN, SWIM_TIME_MAX)
local floatIn = rng:NextNumber(10, 25)
local floatLeft = 0
local floatK = 0
local airborne = false
local vy = 0
local porpoiseIn = 0
local dartLeft = 0
local dartFrom = nil
local flapPhase = 0
local flapAmp = 0
local avoidLeft = 0
local avoidDir = Vector3.new(0, 0, -1)
local checkTimer = 0
local hauloutPhase = "swim"
local hauloutTime = 0
local wantShore = false
local calmTime = 0
local calmNeed = 10
local fledFrom = nil
local nextRescan = 0
local rescanning = false
local exitOffset = Vector3.zero

local transT, transDur = 0, 1
local transFrom, transTo = CFrame.new(), CFrame.new()
local transKind = nil
local transHop = 0
local lastDoing = nil
local debugAge = 0
local provoked = nil
local provokedId = nil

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

local function bodySpheres()
	local cf = body.CFrame
	return {
		{ cf:PointToWorldSpace(Vector3.new(0, -0.6, 0)), 0.95 },
		{ cf:PointToWorldSpace(Vector3.new(0, 0.5, 0)), 0.85 },
		{ cf:PointToWorldSpace(Vector3.new(0, 1.4, -0.2)), 0.6 },
	}
end

local function pushPlayer()
	local root = myCharacter()
	if not root or (root.Position - body.Position).Magnitude > 7 then
		return false
	end
	local deepest, normal = 0, nil
	local parts = bodyParts(root.Parent)
	for _, sphere in ipairs(bodySpheres()) do
		for _, part in ipairs(parts) do
			local pen, n = sphereVsPart(sphere[1], sphere[2], part)
			if pen > deepest then
				deepest, normal = pen, n
			end
		end
	end
	if normal then
		normal = Vector3.new(normal.X, math.max(normal.Y, 0), normal.Z)
		normal = normal.Magnitude > 0.01 and normal.Unit or Vector3.yAxis
		if not workspace:Raycast(root.Position, normal * (deepest + 2), solidParams) then
			root.CFrame += normal * deepest
		end
		return true
	end
	return false
end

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
	emitter.Lifetime = NumberRange.new(0.4, 0.8)
	emitter.Speed = NumberRange.new(up * 0.6, up)
	emitter.SpreadAngle = Vector2.new(35, 35)
	emitter.EmissionDirection = Enum.NormalId.Top
	emitter.Acceleration = Vector3.new(0, -up * 0.8, 0)
	emitter.Drag = 1
	emitter.Enabled = false
	emitter.Parent = attachment
	emitter:Emit(count)
	Debris:AddItem(attachment, 2)
end

local function neighbors(range, sameMode)
	local list = {}
	for _, other in ipairs(flock.list) do
		if other ~= me and other.model.Parent and (not sameMode or other.mode == me.mode) then
			local d = (other.pos - me.pos).Magnitude
			if d < range then
				table.insert(list, { entry = other, dist = d })
			end
		end
	end
	return list
end

local function standCFrame(ground, up, look)
	local forward = look - up * look:Dot(up)
	forward = forward.Magnitude > 0.01 and forward.Unit or flatOf(look)
	local right = forward:Cross(up).Unit
	return CFrame.fromMatrix(ground + up * BODY_UP, right, up, -forward)
end

local function proneCFrame(ground, up, look)
	local forward = look - up * look:Dot(up)
	forward = forward.Magnitude > 0.01 and forward.Unit or flatOf(look)
	local right = forward:Cross(up).Unit
	return CFrame.fromMatrix(ground + up * PRONE_UP, right, forward, up)
end

local function swimCFrame(pos, dir, bank, tiltUp)
	local f = dir
	if tiltUp ~= 0 then
		local flat = flatOf(dir)
		local side = flat:Cross(Vector3.yAxis)
		f = CFrame.fromAxisAngle(side, tiltUp):VectorToWorldSpace(dir).Unit
	end
	local dorsal = Vector3.yAxis - f * f.Y
	if dorsal.Magnitude < 0.05 then
		dorsal = -flatOf(body.CFrame.LookVector)
	end
	dorsal = dorsal.Unit
	local right = f:Cross(dorsal).Unit
	return CFrame.fromMatrix(pos, right, f, dorsal) * CFrame.fromAxisAngle(Vector3.yAxis, bank)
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
			if root and (root.Position - s.rest).Magnitude < 20 then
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
	if spot and (Vector3.new(spot.edge.X, 0, spot.edge.Z) - Vector3.new(landPos.X, 0, landPos.Z)).Magnitude < 25 then
		return true
	end
	local best, bestD = nil, 40
	for _, s in ipairs(spots) do
		local d = (Vector3.new(s.edge.X, 0, s.edge.Z) - Vector3.new(landPos.X, 0, landPos.Z)).Magnitude
		if d < bestD then
			best, bestD = s, d
		end
	end
	best = best or makeSpotFrom(landPos)
	if best then
		spot = best
		return true
	end
	return false
end

local function walkToward(goalPos, moveSpeed, turn, dt)
	moveSpeed *= Relocate.limpFactor(model) -- (a leg shot: it limps - slower)
	local toGoal = Vector3.new(goalPos.X - landPos.X, 0, goalPos.Z - landPos.Z)
	local dist = toGoal.Magnitude
	if dist > 0.05 then
		facing = flatOf(rotateToward(facing, toGoal.Unit, turn * dt))
	end
	if dist < 0.35 then
		return true
	end
	local along = math.max(facing:Dot(toGoal.Unit), 0)
	local nextPos = landPos + facing * math.min(moveSpeed * along * dt, dist)
	local wall = workspace:Spherecast(landPos + Vector3.new(0, 1.2, 0), 0.6, facing * (moveSpeed * dt + 0.9), solidParams)
	if wall and wall.Normal.Y < 0.6 then
		return dist < 2
	end
	local hit = workspace:Raycast(nextPos + Vector3.new(0, 4, 0), Vector3.new(0, -9, 0), solidParams)
	if hit and math.abs(hit.Position.Y - landPos.Y) < 1.2 and not isWater(hit.Position + Vector3.new(0, 0.5, 0)) then
		landPos = hit.Position
		landUp = landUp:Lerp(hit.Normal, math.min(1, dt * 6)).Unit
	else
		return dist < 2
	end
	return false
end

local function groundPoint(p)
	local hit = groundAt(p)
	if hit and hit.Normal.Y > 0.7 and math.abs(hit.Position.Y - landPos.Y) < 3 then
		return hit.Position
	end
	return nil
end

local function goTo(pos, kind, moveSpeed)
	goal = pos
	goalKind = kind
	goalSpeed = moveSpeed
	if moveSpeed >= SLIDE_SPEED - 0.1 then
		if landState ~= "slide" then
			snd.play("slide")
		end
		landState = "slide"
		proneWant = 1
	elseif moveSpeed >= RUN_SPEED - 0.1 then
		landState = "run"
		proneWant = 0
		playClip("Run", 1.1, 0.2)
	else
		landState = "walk"
		proneWant = 0
		playClip("Walk", moveSpeed / WALK_SPEED, 0.3)
	end
	action = nil
end

local function goIdle()
	landState = "idle"
	goal = nil
	goalKind = nil
	proneWant = 0
	playClip("Idle", 1, 0.35)
	actTimer = rng:NextNumber(0.8, 2.5)
end

local function startDive(fromGround, waterPoint)
	mode = "dive"
	me.mode = "water"
	transKind = "dive"
	transFrom = body.CFrame
	local dir = flatOf(waterPoint - fromGround)
	moveDir = (dir + Vector3.new(0, -0.35, 0)).Unit
	transTo = swimCFrame(waterPoint, moveDir, 0, 0)
	position = waterPoint
	transT = 0
	local diveDist = (waterPoint - body.Position).Magnitude
	transDur = math.clamp(diveDist / 6, 0.55, 2.4)
	transHop = diveDist < 7 and 1.1 or 0.6
	speed = SWIM_SPEED
	if me.intent then
		me.intent = nil
	end
end

local function startLeap(edgeGround, look)
	mode = "leap"
	me.mode = "land"
	transKind = "leap"
	transFrom = body.CFrame
	landPos = edgeGround
	landUp = Vector3.yAxis
	facing = flatOf(look)
	transTo = standCFrame(landPos, landUp, facing)
	transT = 0
	transDur = math.clamp((transTo.Position - transFrom.Position).Magnitude / 6, 0.5, 0.9)
	transHop = 1.3
	puff(Vector3.new(position.X, surfaceY, position.Z), 10, 1.4, 5)
	snd.play("splash", 0.6, Vector3.new(position.X, surfaceY, position.Z))
end

local function nearestPlayers()
	local list = {}
	for _, player in ipairs(Players:GetPlayers()) do
		local character = player.Character
		local root = character and character:FindFirstChild("HumanoidRootPart")
		local humanoid = character and character:FindFirstChildOfClass("Humanoid")
		if root and humanoid and humanoid.Health > 0 then
			table.insert(list, { player = player, root = root, humanoid = humanoid })
		end
	end
	return list
end

local function senseOnLand(dt)
	local result = { flee = nil, alert = nil, space = nil, curious = nil }
	for _, info in ipairs(nearestPlayers()) do
		local root = info.root
		local toMe = Vector3.new(landPos.X - root.Position.X, 0, landPos.Z - root.Position.Z)
		local d = toMe.Magnitude
		local vel = root.AssemblyLinearVelocity
		local flatVel = Vector3.new(vel.X, 0, vel.Z)
		local approach = d > 0.1 and flatVel:Dot(toMe.Unit) or 0
		local ep = episodes[info.player]
		if d > 20 then
			episodes[info.player] = nil
			ep = nil
		end
		if d < RUSH_RANGE and approach > RUSH_SPEED then
			if not ep or not ep.rushRolled then
				ep = ep or {}
				ep.rushRolled = true
				ep.flee = ep.flee or rng:NextNumber() < RUN_FLEE_CHANCE
				episodes[info.player] = ep
			end
			ep.calm = 0
			if ep.flee or d < 6 then
				ep.flee = true
				result.flee = root
			else
				result.alert = result.alert or root
			end
		elseif ep and ep.flee and (d < 6 or (d < 12 and approach > 3)) then
			ep.calm = 0
			result.flee = result.flee or root
		elseif d < WALK_RANGE and approach > 3 then
			if not ep or not ep.walkRolled then
				ep = ep or {}
				ep.walkRolled = true
				ep.calm = 0
				episodes[info.player] = ep
				if rng:NextNumber() < WALK_FLEE_CHANCE then
					result.flee = result.flee or root
				else
					result.alert = result.alert or root
				end
			end
		elseif ep then
			ep.calm = (ep.calm or 0) + dt
			if ep.calm > 3 then
				episodes[info.player] = nil
			end
		end
		if d < PERSONAL_SPACE then
			result.space = result.space or root
		end
		if d < CURIOUS_RANGE and flatVel.Magnitude < 3 then
			stillTime[info.player] = (stillTime[info.player] or 0) + dt
			if stillTime[info.player] > 4 then
				result.curious = result.curious or root
			end
		else
			stillTime[info.player] = 0
		end
	end
	return result
end

local function firstSeen(seenTable, other, value)
	local seen = seenTable[other]
	if seen == nil then
		seenTable[other] = value
		return false
	end
	if seen ~= value then
		seenTable[other] = value
		return true
	end
	return false
end

local function joinIntents()
	if me.intent or fleeLeft > 0 or landState == "slide" or landState == "run" then
		return
	end
	for _, nb in ipairs(neighbors(GROUP_RANGE, true)) do
		local intent = nb.entry.intent
		if intent and intent.leader == nb.entry and intent.kind == "water" and not intent.jumped and not intent.cancelled and not intent.decided[me] then
			intent.decided[me] = true
			if rng:NextNumber() < 0.9 then
				table.insert(intent.members, me)
				me.intent = intent
				spot = intent.spot
				lieLeft = 0
				return
			end
		end
	end
end

local function slotOffset(intent)
	local index = table.find(intent.members, me) or 1
	if intent.leader == me then
		return Vector3.zero, 0
	end
	local s = intent.spot
	local side = Vector3.new(-s.dir.Z, 0, s.dir.X)
	local k = index - 1
	local lateral = ((k % 2 == 1) and 1 or -1) * math.ceil(k / 2) * 2.2
	return side * lateral + s.dir * (0.6 * math.floor(k / 5)), k
end

local function waterPointOut(fromGround, dir)
	for out = 3, 16 do
		local p = fromGround - dir * out
		local q = Vector3.new(p.X, surfaceY - 1.3, p.Z)
		if isWater(q) and isWater(q - Vector3.new(0, 1.5, 0)) then
			return q
		end
	end
	return nil
end

local function canDiveFrom(fromGround, s)
	if not s then
		return nil
	end
	local flat = Vector3.new(s.edge.X - fromGround.X, 0, s.edge.Z - fromGround.Z).Magnitude
	if flat > 5 then
		return nil
	end
	local w = waterPointOut(fromGround, s.dir)
	if w then
		return w
	end
	local toWater = Vector3.new(s.water.X - fromGround.X, 0, s.water.Z - fromGround.Z).Magnitude
	if toWater < 18 then
		return s.water
	end
	return nil
end

local function faceWithHead(targetPos, turnRate, dt)
	local to = flatOf(targetPos - landPos)
	local angle = math.atan2(facing:Cross(to).Y, facing:Dot(to))
	lookGoal = math.clamp(angle, -0.9, 0.9)
	if math.abs(angle) > 0.9 then
		facing = flatOf(rotateToward(facing, to, turnRate * dt))
	end
end

local function bestWaterSpot(threatPos)
	if not routeToWater() then
		return nil
	end
	local candidates = {}
	for _, s in ipairs(spots) do
		table.insert(candidates, s)
	end
	if spot then
		table.insert(candidates, spot)
	end
	local toThreat = Vector3.new(threatPos.X - landPos.X, 0, threatPos.Z - landPos.Z)
	local best, bestScore = nil, math.huge
	for _, s in ipairs(candidates) do
		local toEdge = Vector3.new(s.edge.X - landPos.X, 0, s.edge.Z - landPos.Z)
		local dist = toEdge.Magnitude
		if dist < 45 then
			local towards = (dist > 0.1 and toThreat.Magnitude > 0.1) and toEdge.Unit:Dot(toThreat.Unit) or 0
			if not (towards > 0.75 and toThreat.Magnitude < dist) then
				local score = dist * (1 + math.max(0, towards) * 1.5)
				if score < bestScore then
					best, bestScore = s, score
				end
			end
		end
	end
	return best
end

local fleeRetry = 0

local function startFlee(threatPos, noWater, force)
	if fleeLeft > 0 and not force then
		return
	end
	if force and clock < fleeRetry then
		return
	end
	fleeRetry = clock + 0.6
	fleeLeft = rng:NextNumber(6, 10)
	if rng:NextNumber() < 0.5 then
		snd.play("squawk")
	end
	fleeFrom = threatPos
	me.fleeId += 1
	me.threatPos = threatPos
	seenFleeId[me] = me.fleeId
	lieLeft = 0
	if me.intent and me.intent.leader == me then
		me.intent.cancelled = true
	end
	me.intent = nil
	diveDelay = nil
	if not noWater then
		local s = bestWaterSpot(threatPos)
		if s then
			spot = s
			local w = canDiveFrom(landPos, s)
			if w then
				startDive(landPos, w)
				return
			end
			goTo(s.edge, "flee-water", rng:NextNumber() < 0.55 and SLIDE_SPEED or RUN_SPEED)
			return
		end
	end
	local away = flatOf(landPos - threatPos)
	for attempt = 1, 12 do
		local spread = attempt <= 6 and 0.6 or 1.3
		local dir = CFrame.Angles(0, rng:NextNumber(-spread, spread), 0):VectorToWorldSpace(away)
		local p = groundPoint(landPos + dir * rng:NextNumber(attempt <= 6 and 10 or 6, 18))
		if p and not workspace:Raycast(landPos + Vector3.new(0, 1.2, 0), p - landPos, solidParams) then
			goTo(p, "flee", rng:NextNumber() < 0.65 and SLIDE_SPEED or RUN_SPEED)
			return
		end
	end
	if not noWater and spot then
		local w = canDiveFrom(landPos, spot)
		if w then
			startDive(landPos, w)
			return
		end
		local toEdge = Vector3.new(spot.edge.X - landPos.X, 0, spot.edge.Z - landPos.Z)
		if toEdge.Magnitude < 30 then
			goTo(spot.edge, "flee-water", RUN_SPEED)
			return
		end
	end
	alertLeft = 4
	landState = "alert"
end


local function updateLand(dt)
	landTotal += dt
	fleeLeft = math.max(0, fleeLeft - dt)
	me.mode = "land"

	if provoked then
		if fleeLeft <= 0 then
			startFlee(provoked.Position)
		end
		fleeFrom = provoked.Position
	end

	for _, nb in ipairs(neighbors(ALARM_RANGE, false)) do
		local other = nb.entry
		if firstSeen(seenFleeId, other, other.fleeId) then
			if fleeLeft <= 0 and other.threatPos and rng:NextNumber() < ALARM_CHANCE then
				startFlee(other.threatPos)
			end
		end
	end

	local sense = senseOnLand(dt)
	if sense.flee and landState ~= "slide" and landState ~= "run" then
		startFlee(sense.flee.Position, false, true)
	end
	if fleeLeft <= 0 and landState ~= "dive" then
		if sense.flee then
			startFlee(sense.flee.Position)
		elseif sense.alert and landState ~= "slide" and landState ~= "run" then
			alertTarget = sense.alert
			if landState ~= "alert" then
				alertLeft = rng:NextNumber(1.5, 2.5)
			end
			if landState == "idle" or landState == "lie" then
				landState = "alert"
				lieLeft = 0
				proneWant = 0
				playClip("Idle", 1, 0.3)
			end
		end
		if sense.space and landState ~= "slide" and landState ~= "run" and goalKind ~= "away" and not (me.intent and me.intent.jumped) then
			local away = flatOf(landPos - sense.space.Position)
			local p = groundPoint(landPos + away * 3)
			if p then
				goTo(p, "away", WALK_SPEED * 1.2)
			end
		end
	end

	if mode ~= "land" then
		return
	end

	joinIntents()
	local intent = me.intent
	if intent and (intent.cancelled or (intent.leader ~= me and not intent.leader.model.Parent)) then
		me.intent = nil
		intent = nil
		diveDelay = nil
		if landState == "edge" then
			goIdle()
		end
	end

	if not intent and landTotal > restGoal and fleeLeft <= 0 and (landState == "idle" or landState == "lie") and routeToWater() then
		me.intent = { kind = "water", leader = me, spot = spot, members = { me }, decided = {}, jumped = false, cancelled = false }
		intent = me.intent
		lieLeft = 0
	end

	if intent and landState ~= "edge" and fleeLeft <= 0 and goalKind ~= "edge" and goalKind ~= "away" then
		local offset = slotOffset(intent)
		local p = groundPoint(intent.spot.edge + offset) or intent.spot.edge
		goTo(p, "edge", WALK_SPEED)
	end

	if landState == "walk" or landState == "run" or landState == "slide" then
		local turn = landState == "walk" and 2.6 or 6
		local before = landPos
		local s = goalSpeed
		if landState == "slide" then
			slideKick += dt * 2.2
			s = goalSpeed * (0.75 + 0.35 * math.max(0, math.sin(slideKick * math.pi * 2)))
			if proneK < 0.8 then
				s = goalSpeed * 0.3
			end
		end
		if landState == "walk" then
			for _, nb in ipairs(neighbors(2.4, true)) do
				local rel = nb.entry.pos - landPos
				rel = Vector3.new(rel.X, 0, rel.Z)
				if rel.Magnitude > 0.01 and rel.Magnitude < 2.1 and facing:Dot(rel.Unit) > 0.35 then
					s = 0
				end
			end
		end
		local arrived = walkToward(goal, s, turn, dt)
		local moved = (landPos - before).Magnitude / math.max(dt, 1e-3)
		if landState == "walk" and anim.name == "Walk" then
			anim.speed = damp(anim.speed, math.clamp(moved / WALK_SPEED, 0.35, 1.6), 8, dt)
		elseif landState == "run" and anim.name == "Run" then
			anim.speed = damp(anim.speed, math.clamp(moved / RUN_SPEED * 1.1, 0.35, 1.4), 8, dt)
		end
		if (landPos - lastStepPos).Magnitude > 0.05 * dt * 30 then
			lastStepPos = landPos
			stuckTime = 0
		else
			stuckTime += dt
			if stuckTime > 3 then
				stuckTime = 0
				arrived = true
			end
		end
		if arrived then
			stuckTime = 0
			if goalKind == "edge" then
				landState = "edge"
				proneWant = 0
				playClip("Idle", 1, 0.3)
				intentWait = 0
				if intent and intent.leader == me then
					intent.hesitate = rng:NextNumber(HESITATE_MIN, HESITATE_MAX)
				end
			elseif goalKind == "flee-water" then
				local w = canDiveFrom(landPos, spot)
				if w then
					startDive(landPos, w)
					return
				end
				goIdle()
				alertLeft = rng:NextNumber(3, 5)
				landState = "alert"
			elseif goalKind == "curious" then
				goIdle()
				curiousLeft = rng:NextNumber(4, 8)
				action = "look"
				actionLeft = curiousLeft
			elseif goalKind == "flee" then
				goIdle()
				alertLeft = rng:NextNumber(3, 5)
				landState = "alert"
			else
				goIdle()
			end
		end
	elseif landState == "edge" then
		intentWait += dt
		if intent and not canDiveFrom(landPos, intent.spot) then
			if intent.leader == me then
				intent.cancelled = true
			end
			me.intent = nil
			intent = nil
			if spot and not canDiveFrom(landPos, spot) then
				spot = nil
			end
			goIdle()
		elseif intent and spot then
			facing = flatOf(rotateToward(facing, -intent.spot.dir, 2 * dt))
			if intent.leader == me then
				local allHere = true
				for _, m in ipairs(intent.members) do
					if m ~= me and m.model.Parent and m.mode == "land" and m.edgeReady ~= intent then
						allHere = false
					end
				end
				if intentWait > (intent.hesitate or 4) and (allHere or intentWait > 14) then
					intent.jumped = true
					startDive(landPos, canDiveFrom(landPos, intent.spot))
					return
				end
			else
				me.edgeReady = intent
				if intent.jumped then
					if not diveDelay then
						local _, k = slotOffset(intent)
						diveDelay = rng:NextNumber(0.3, 0.9) + k * rng:NextNumber(0.25, 0.6)
					end
					diveDelay -= dt
					if diveDelay <= 0 then
						diveDelay = nil
						startDive(landPos, canDiveFrom(landPos, intent.spot))
						return
					end
				end
			end
		else
			goIdle()
		end
		if rng:NextNumber() < dt * 0.4 then
			lookGoal = rng:NextNumber(-0.5, 0.5)
		end
	elseif landState == "alert" then
		alertLeft -= dt
		if alertTarget and alertTarget.Parent then
			faceWithHead(alertTarget.Position, 1.4, dt)
		end
		if alertLeft <= 0 then
			alertTarget = nil
			goIdle()
		end
	elseif landState == "lie" then
		lieLeft -= dt
		if lieLeft <= 0 or sense.alert or sense.space then
			lieLeft = 0
			goIdle()
		end
	elseif landState == "shake" then
		shakeLeft -= dt
		if shakeLeft <= 0 then
			goIdle()
		end
	elseif landState == "idle" then
		curiousCooldown -= dt
		cohesionIn -= dt
		if cohesionIn <= 0 then
			cohesionIn = rng:NextNumber(0.8, 1.6)
			local near = neighbors(GROUP_RANGE, true)
			local nearest, nd = nil, math.huge
			for _, nb in ipairs(near) do
				if nb.dist < nd then
					nearest, nd = nb.entry, nb.dist
				end
			end
			if nearest and nd > NEAR_GAP and curiousLeft <= 0 then
				local dir = flatOf(landPos - nearest.pos)
				local p = groundPoint(nearest.pos + dir * SPACING + Vector3.new(rng:NextNumber(-0.6, 0.6), 0, rng:NextNumber(-0.6, 0.6)))
				if p then
					goTo(p, "group", nd > 15 and WALK_SPEED * 1.3 or WALK_SPEED)
				end
			elseif nearest and nd < 1.7 then
				local p = groundPoint(landPos + flatOf(landPos - nearest.pos) * 1.2)
				if p then
					goTo(p, "group", WALK_SPEED)
				end
			end
		end
		if landState == "idle" and sense.curious and curiousCooldown <= 0 and not intent then
			curiousCooldown = rng:NextNumber(15, 30)
			if rng:NextNumber() < CURIOUS_CHANCE then
				local root = sense.curious
				local dir = flatOf(landPos - root.Position)
				local p = groundPoint(root.Position + dir * rng:NextNumber(4.2, 5.5))
				if p then
					curiousTarget = root
					goTo(p, "curious", WALK_SPEED)
				end
			end
		end
		if landState == "idle" then
			if curiousLeft > 0 then
				curiousLeft -= dt
				if curiousTarget and curiousTarget.Parent then
					faceWithHead(curiousTarget.Position, 1.2, dt)
				end
			end
			actTimer -= dt
			if action then
				actionLeft -= dt
				if actionLeft <= 0 then
					action = nil
					actTimer = rng:NextNumber(1, 3.5)
				end
			elseif actTimer <= 0 then
				local nbCount = #neighbors(GROUP_RANGE, true)
				local roll = rng:NextNumber()
				if roll < 0.3 then
					action, actionLeft = "doze", rng:NextNumber(2, 6)
				elseif roll < 0.52 then
					action, actionLeft = (rng:NextNumber() < 0.5) and "preen" or "preenL", rng:NextNumber(3, 6)
				elseif roll < 0.7 then
					action, actionLeft = "look", rng:NextNumber(2, 4)
				elseif roll < 0.77 then
					action, actionLeft = "flap", 1.4
					snd.later(0.15, "flap", 0.8)
				elseif roll < 0.81 then
					action, actionLeft = "call", 2.6
					snd.later(0.3, "call")
					me.callId += 1
				elseif roll < 0.85 and clips.Shake and clock - lastShake > 30 then
					lastShake = clock
					landState = "shake"
					shakeLeft = clips.Shake.length
					playClip("Shake", 1, 0.25, 0)
					snd.later(0.1, "flap")
				elseif roll < 0.92 then
					landState = "lie"
					lieLeft = rng:NextNumber(15, 40)
					proneWant = 1
					action = nil
				else
					local angle = rng:NextNumber(0, math.pi * 2)
					local p = groundPoint(landPos + Vector3.new(math.cos(angle), 0, math.sin(angle)) * rng:NextNumber(2, 5))
					if p and (nbCount == 0 or rng:NextNumber() < 0.6) then
						goTo(p, "wander", WALK_SPEED)
					else
						actTimer = 1
					end
				end
			end
			for _, nb in ipairs(neighbors(GROUP_RANGE, true)) do
				local other = nb.entry
				if firstSeen(seenCallId, other, other.callId) then
					if not action and rng:NextNumber() < 0.3 then
						action, actionLeft = "call", 2.6
						snd.later(0.3, "call")
						me.callId += 1
						seenCallId[me] = me.callId
					end
				end
			end
		end
	end

	if mode ~= "land" then
		return
	end

	proneK = damp(proneK, proneWant, landState == "slide" and 7 or 3, dt)
	if landState ~= "lie" and landState ~= "slide" and proneWant == 0 and proneK < 0.02 then
		proneK = 0
	end

	if landState == "idle" and action == "look" or landState == "edge" then
		lookIn -= dt
		if lookIn <= 0 then
			lookIn = rng:NextNumber(0.7, 1.8)
			lookGoal = rng:NextNumber(-0.9, 0.9)
		end
	elseif landState ~= "edge" and landState ~= "alert" and not (landState == "idle" and curiousLeft > 0) then
		lookGoal = 0
	end
	lookYaw = damp(lookYaw, lookGoal, 5, dt)
	tilt = damp(tilt, (landState == "idle" and curiousLeft > 0) and math.sin(clock * 1.7) * 0.35 or 0, 4, dt)

	for name in pairs(OVERLAYS) do
		local want = 0
		if name == action then
			want = 1
		elseif name == "alert" and landState == "alert" then
			want = 1
		end
		overlayW[name] = damp(overlayW[name], want, name == "flap" and 10 or 5, dt)
	end

	local pose = clipPose(dt)
	local adds = {}
	for name, list in pairs(OVERLAYS) do
		local w = overlayW[name]
		if w > 0.005 then
			for bone, a in pairs(list) do
				local acc = adds[bone] or { 0, 0, 0 }
				acc[1] += a[1] * w
				acc[2] += a[2] * w
				acc[3] += a[3] * w
				adds[bone] = acc
			end
		end
	end
	local flapW = overlayW.flap
	if flapW > 0.01 then
		local wave = math.sin(clock * 22) * 0.35 * flapW
		local l = adds.joint8 or { 0, 0, 0 }
		local r = adds.joint32 or { 0, 0, 0 }
		l[2] -= wave
		r[2] += wave
		adds.joint8, adds.joint32 = l, r
	end
	local neck = adds.joint4 or { 0, 0, 0 }
	neck[1] += lookYaw * 0.7
	adds.joint4 = neck
	local head = adds.joint5 or { 0, 0, 0 }
	head[1] += lookYaw * 0.4
	head[2] += tilt
	adds.joint5 = head

	local pronePose = landState == "slide" and SLIDE_POSE or LIE_POSE
	local paddle = landState == "slide" and math.sin(slideKick * math.pi * 2) or 0
	for name, bone in pairs(allBones) do
		local cf = pose[name] or CFrame.new()
		local a = adds[name]
		if a then
			cf = cf * rigCF(name, a[1], a[2], a[3])
		end
		if proneK > 0.001 then
			local p = pronePose[name]
			local pcf
			if p then
				pcf = rigCF(name, p[1], p[2], p[3])
			else
				pcf = CFrame.new()
			end
			if landState == "slide" then
				if name == "joint8" then
					pcf = pcf * rigCF(name, paddle * 0.35, 0, 0)
				elseif name == "joint32" then
					pcf = pcf * rigCF(name, paddle * 0.35, 0, 0)
				elseif name == "joint12" then
					pcf = rigCF(name, 0, 0, paddle * 0.4)
				elseif name == "joint22" then
					pcf = rigCF(name, 0, 0, -paddle * 0.4)
				end
			elseif landState == "lie" and name == "joint3" then
				pcf = rigCF(name, 0, 0, math.sin(clock * 1.4) * 0.03)
			end
			cf = cf:Lerp(pcf, smooth(proneK))
		end
		bone.Transform = cf
	end

	local stand = standCFrame(landPos, landUp, facing)
	if proneK > 0.001 then
		body.CFrame = (stand:Lerp(proneCFrame(landPos, landUp, facing), smooth(proneK))) + Vector3.yAxis * GroundContact.offset(model)
	else
		body.CFrame = (stand) + Vector3.yAxis * GroundContact.offset(model)
	end
	position = body.Position
	if pushPlayer() and fleeLeft <= 0 and landState ~= "slide" and landState ~= "run" and goalKind ~= "away" then
		local root = myCharacter()
		if root then
			local p = groundPoint(landPos + flatOf(landPos - root.Position) * 2.5)
			if p then
				goTo(p, "away", WALK_SPEED * 1.3)
			end
		end
	end
end

local function pickWander()
	for _ = 1, 15 do
		local angle = rng:NextNumber(0, math.pi * 2)
		local dist = rng:NextNumber(8, WANDER_RADIUS)
		local p = home + Vector3.new(math.cos(angle) * dist, rng:NextNumber(-4, 0.5), math.sin(angle) * dist)
		if p.Y <= SWIM_TOP and isSwimmable(p) and isSwimmable((p + position) / 2) and not workspace:Raycast(position, p - position, solidParams) then
			return p
		end
	end
	return home
end

local function updateTransition(dt)
	transT += dt
	local k = smooth(transT / transDur)
	local pose = clipPose(dt)
	for name, bone in pairs(allBones) do
		local landCF = pose[name] or CFrame.new()
		local s = SWIM_POSE[name]
		local swimCF = s and rigCF(name, s[1], s[2], s[3]) or CFrame.new()
		if transKind == "dive" then
			bone.Transform = landCF:Lerp(swimCF, math.min(1, k * 1.6))
		else
			bone.Transform = swimCF:Lerp(landCF, math.min(1, k * 1.4))
		end
	end
	local hop = math.sin(k * math.pi) * transHop
	body.CFrame = transFrom:Lerp(transTo, k) + Vector3.new(0, hop, 0)
	if transT >= transDur then
		if transKind == "dive" then
			mode = "water"
			state = "swim"
			stateTime = 0
			swimTotal = 0
			swimGoal = rng:NextNumber(SWIM_TIME_MIN, SWIM_TIME_MAX)
			floatIn = rng:NextNumber(10, 25)
			airborne = false
			puff(Vector3.new(position.X, surfaceY, position.Z), 14, 1.6, 6)
			snd.play("splash", 1, Vector3.new(position.X, surfaceY, position.Z))
			if fleeLeft > 0 and fleeFrom then
				dartLeft = rng:NextNumber(1.5, 2.5)
				dartFrom = fleeFrom
				dartRoot = nil
				wantShore = true
				calmTime = 0
				calmNeed = rng:NextNumber(CALM_TIME_MIN, CALM_TIME_MAX)
				fledFrom = spot and spot.rest or landPos
			end
			fleeLeft = 0
			target = pickWander()
		else
			mode = "land"
			landTotal = 0
			restGoal = rng:NextNumber(LAND_TIME_MIN, LAND_TIME_MAX)
			fleeLeft = 0
			if clips.Shake then
				lastShake = clock
				landState = "shake"
				shakeLeft = clips.Shake.length
				playClip("Shake", 1, 0.2, 0)
				snd.later(0.1, "flap")
			else
				goIdle()
			end
			proneK = 0
			proneWant = 0
			me.intent = nil
		end
	end
end

local function waterLeader()
	if me.intent and me.intent.kind == "land" and me.intent.leader ~= me and me.intent.leader.model.Parent and me.intent.leader.mode == "water" then
		return me.intent.leader
	end
	local best = nil
	for _, nb in ipairs(neighbors(GROUP_RANGE, true)) do
		if nb.entry.id < me.id and (not best or nb.entry.id < best.id) then
			best = nb.entry
		end
	end
	return best
end

local function updateWater(dt)
	me.mode = "water"
	swimTotal += dt
	stateTime += dt
	porpoiseIn -= dt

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

	if provoked then
		wantShore = true
		calmTime = 0
		fledFrom = fledFrom or (spot and spot.rest) or position
		if dartLeft <= 0 and (provoked.Position - position).Magnitude < 20 then
			dartLeft = rng:NextNumber(1.5, 2.5)
			dartFrom = provoked.Position
			dartRoot = provoked
			me.fleeId += 1
			me.threatPos = provoked.Position
		end
	end

	waterRollIn -= dt
	for _, info in ipairs(nearestPlayers()) do
		local toMe = position - info.root.Position
		local d = toMe.Magnitude
		local approach = d > 0.1 and info.root.AssemblyLinearVelocity:Dot(toMe.Unit) or 0
		local inWaterPlayer = isWater(info.root.Position) or isWater(info.root.Position - Vector3.new(0, 2, 0))
		if d < (wantShore and 26 or 16) and inWaterPlayer and (approach > (wantShore and 3 or 6) or d < 6) and waterRollIn <= 0 then
			waterRollIn = 1
			local chance = (wantShore or dartLeft > 0 or approach > 12 or d < 6) and 0.95 or 0.5
			if rng:NextNumber() < chance then
				dartLeft = math.max(dartLeft, rng:NextNumber(2.5, 4))
				dartRoot = info.root
				dartFrom = info.root.Position
				if not wantShore then
					wantShore = true
					calmTime = 0
					calmNeed = rng:NextNumber(CALM_TIME_MIN, CALM_TIME_MAX)
					fledFrom = fledFrom or (spot and spot.rest) or position
				end
				me.fleeId += 1
				me.threatPos = info.root.Position
			end
		end
	end
	for _, nb in ipairs(neighbors(ALARM_RANGE, false)) do
		local other = nb.entry
		if firstSeen(seenFleeId, other, other.fleeId) then
			if dartLeft <= 0 and other.threatPos and rng:NextNumber() < ALARM_CHANCE then
				dartLeft = rng:NextNumber(1.2, 2)
				dartFrom = other.threatPos
				dartRoot = nil
			end
		end
	end

	if wantShore and not provoked then
		local near = false
		for _, info in ipairs(nearestPlayers()) do
			if (info.root.Position - position).Magnitude < SAFE_RANGE then
				near = true
				break
			end
		end
		calmTime = near and 0 or calmTime + dt
		if calmTime >= calmNeed and state == "swim" and dartLeft <= 0 then
			wantShore = false
			swimTotal = swimGoal + 1
		end
	end

	local leader = waterLeader()
	if state == "swim" and not wantShore and dartLeft <= 0 and not provoked then
		local follow = me.intent and me.intent.kind == "land" and me.intent.leader ~= me
		if not follow and not leader and swimTotal > swimGoal then
			local s = pickSpot(fledFrom)
			if s then
				spot = s
				fledFrom = nil
				me.intent = { kind = "land", leader = me, spot = s, members = { me }, decided = {}, cancelled = false }
				hauloutPhase = "swim"
				hauloutTime = 0
				exitOffset = Vector3.zero
				state = "haulout"
				stateTime = 0
			else
				swimGoal = swimTotal + 10
			end
		elseif leader and leader.intent and leader.intent.kind == "land" and leader.intent.leader == leader and not leader.intent.cancelled and not (leader.intent.decided[me]) then
			leader.intent.decided[me] = true
			table.insert(leader.intent.members, me)
			me.intent = leader.intent
			spot = leader.intent.spot
			local k = #leader.intent.members - 1
			local side = Vector3.new(-spot.dir.Z, 0, spot.dir.X)
			exitOffset = side * (((k % 2 == 1) and 1 or -1) * math.ceil(k / 2) * 2.2)
			hauloutPhase = "swim"
			hauloutTime = 0
			state = "haulout"
			stateTime = 0
		end
	end

	if state == "swim" and floatIn > 0 and not leader then
		floatIn -= dt
		if floatIn <= 0 then
			state = "float"
			floatLeft = rng:NextNumber(5, 14)
			stateTime = 0
		end
	end
	if state == "float" and leader then
		state = "swim"
	end

	local desiredDir = moveDir
	local desiredSpeed = SWIM_SPEED
	local turnRate = 2.4
	local wantFloat = 0
	local nearSpot = false
	local resting = false

	if state == "swim" then
		if leader and leader.mode == "water" then
			local ldir = flatOf(leader.dir)
			local side = Vector3.new(-ldir.Z, 0, ldir.X)
			local row = (me.id // 2) % 3
			local slot = leader.pos - ldir * (2.2 + row * 1.4) + side * (((me.id % 2 == 0) and 1 or -1) * (1.5 + row * 0.8))
			local toSlot = slot - position
			local gap = toSlot.Magnitude
			if gap > 2 then
				desiredDir = toSlot.Unit
				desiredSpeed = math.clamp(leader.speed + gap * 0.6, SWIM_SPEED, FAST_SWIM)
			else
				desiredDir = leader.dir.Magnitude > 0.1 and leader.dir.Unit or moveDir
				desiredSpeed = math.max(leader.speed, 2)
			end
			turnRate = 3.5
			if leader.state == "float" then
				desiredSpeed = math.min(desiredSpeed, gap > 2.5 and SWIM_SPEED or 0.5)
				wantFloat = gap < 3 and 1 or 0
			end
		else
			if (target - position).Magnitude < 3 or stateTime > 25 then
				target = pickWander()
				stateTime = 0
				travelFast = rng:NextNumber() < 0.35
				porpoiseIn = 0
			end
			local toTarget = target - position
			desiredDir = toTarget.Magnitude > 0.1 and toTarget.Unit or moveDir
			if travelFast and toTarget.Magnitude > 6 then
				desiredSpeed = TRAVEL_SWIM
			else
				desiredSpeed = SWIM_SPEED * (1 + 0.4 * math.max(0, math.sin(clock * 0.21 + me.id)))
			end
		end
	elseif state == "float" then
		floatLeft -= dt
		wantFloat = 1
		resting = true
		desiredSpeed = 0.4
		desiredDir = flatOf(moveDir)
		turnRate = 0.8
		if floatLeft <= 0 then
			state = "swim"
			floatIn = rng:NextNumber(15, 35)
			target = pickWander()
		end
	elseif state == "haulout" then
		local s = spot
		if not s or (me.intent and me.intent.cancelled) then
			state = "swim"
			me.intent = nil
		elseif hauloutPhase == "swim" then
			local goalW = s.water + exitOffset
			local toW = Vector3.new(goalW.X - position.X, 0, goalW.Z - position.Z)
			nearSpot = toW.Magnitude < 12
			if toW.Magnitude < 2.5 then
				hauloutPhase = "edge"
				hauloutTime = 0
			elseif stateTime > 35 then
				state = "swim"
				me.intent = nil
			else
				local g = Vector3.new(goalW.X, toW.Magnitude < 10 and SWIM_TOP + 0.3 or goalW.Y, goalW.Z)
				desiredDir = (g - position).Unit
				desiredSpeed = SWIM_SPEED * 1.3
				turnRate = 3
			end
		else
			nearSpot = true
			hauloutTime += dt
			local edge = s.edge + exitOffset
			local toEdge = Vector3.new(edge.X - position.X, 0, edge.Z - position.Z)
			if toEdge.Magnitude < 3.5 or hauloutTime > 6 then
				local g = groundAt(edge) or groundAt(s.edge)
				startLeap(g and g.Position or s.edge, -s.dir)
				return
			end
			desiredDir = (Vector3.new(edge.X, SWIM_TOP + 0.3, edge.Z) - position).Unit
			desiredSpeed = SWIM_SPEED
			turnRate = 3
		end
	end

	if dartLeft > 0 then
		dartLeft -= dt
		if dartRoot and dartRoot.Parent then
			dartFrom = dartRoot.Position
		end
		if dartFrom then
			local away = position - dartFrom
			local flatAway = Vector3.new(away.X, 0, away.Z)
			local depthFix = math.clamp((surfaceY - 1.6) - position.Y, -1, 1) * 0.35
			away = flatAway.Magnitude > 0.01 and (flatAway.Unit + Vector3.new(0, depthFix, 0)) or moveDir
			desiredDir = away.Unit
			desiredSpeed = FAST_SWIM
			turnRate = 5
			resting = false
			wantFloat = 0
			if state == "float" then
				state = "swim"
			end
		end
	end

	if avoidLeft > 0 then
		avoidLeft -= dt
		desiredDir = avoidDir
		turnRate = math.max(turnRate, 3)
	end

	if not airborne and not resting then
		local push = Vector3.zero
		for _, nb in ipairs(neighbors(1.8, true)) do
			local away = position - nb.entry.pos
			if away.Magnitude > 0.01 then
				push += away.Unit * (1.8 - nb.dist)
			end
		end
		if push.Magnitude > 0.01 then
			desiredDir = (desiredDir + push).Unit
		end
	end

	if not airborne then
		if resting then
			desiredDir = flatOf(desiredDir)
		else
			desiredDir = Vector3.new(desiredDir.X, math.clamp(desiredDir.Y, -0.6, 0.6), desiredDir.Z).Unit
		end
		local before = moveDir
		moveDir = rotateToward(moveDir, desiredDir, turnRate * dt)
		local turn = Vector3.new(before.X, 0, before.Z):Cross(Vector3.new(moveDir.X, 0, moveDir.Z)).Y / math.max(dt, 1e-3)
		turnSmooth = damp(turnSmooth, turn, 5, dt)
		speed = damp(speed, desiredSpeed, desiredSpeed > speed and (dartLeft > 0 and 4 or 2.2) or 1.4, dt)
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
		avoidLeft = 1
		target = pickWander()
	end

	if airborne then
		vy -= GRAVITY * dt
		local nextPosition = position + flatDir * math.min(speed, 24) * dt + Vector3.new(0, vy * dt, 0)
		local hit = workspace:Raycast(position, nextPosition - position + flatDir * 1.5, solidParams)
		if hit then
			nextPosition = Vector3.new(position.X, nextPosition.Y, position.Z)
		end
		position = nextPosition
		if vy < 0 and position.Y < surfaceY - 0.4 then
			airborne = false
			me.porpoising = false
			moveDir = (flatDir + Vector3.new(0, -0.25, 0)).Unit
			puff(Vector3.new(position.X, surfaceY, position.Z), 6, 1, 4)
			snd.play("splash", 0.45, Vector3.new(position.X, surfaceY, position.Z))
		end
	else
		local slow = resting or desiredSpeed < 1
		checkTimer -= dt
		if checkTimer <= 0 and not slow and not nearSpot then
			checkTimer = 0.1
			local reach = NOSE_LEN + math.max(2.5, speed * 0.4)
			local wall = workspace:Raycast(position, moveDir * reach, solidParams)
			if wall then
				steerOff(wall.Normal, 0.5)
			elseif avoidLeft <= 0 then
				local ahead = position + flatDir * reach
				if not isSwimmable(Vector3.new(ahead.X, math.min(ahead.Y, SWIM_TOP), ahead.Z)) then
					turnHome()
				end
			end
		end

		local step = speed * dt
		local allowed = step
		local blockNormal = nil
		local noseHit = workspace:Raycast(position, moveDir * (NOSE_LEN + step + 0.3), solidParams)
		if noseHit then
			allowed = math.min(allowed, noseHit.Distance - NOSE_LEN - 0.3)
			blockNormal = noseHit.Normal
		end
		local bodyHit = workspace:Spherecast(position, BODY_CLEAR, moveDir * (step + 0.2), solidParams)
		if bodyHit and bodyHit.Distance - 0.2 < allowed then
			allowed = bodyHit.Distance - 0.2
			blockNormal = bodyHit.Normal
		end
		if allowed < step then
			allowed = math.max(allowed, -1.5 * dt)
			speed = math.min(speed, 2.5)
			if nearSpot and state == "haulout" and spot then
				local g = groundAt(spot.edge + exitOffset) or groundAt(spot.edge)
				startLeap(g and g.Position or spot.edge, -spot.dir)
				return
			end
			if blockNormal and avoidLeft <= 0.2 and not slow then
				steerOff(blockNormal, 0.6)
			end
		end

		local nextPosition = position + moveDir * allowed
		floatK = damp(floatK, wantFloat, 2.5, dt)
		local top = SWIM_TOP
		if floatK > 0.05 then
			local fy = surfaceY - FLOAT_DEPTH
			nextPosition = Vector3.new(nextPosition.X, damp(position.Y, fy, 2.5, dt), nextPosition.Z)
		elseif nextPosition.Y > top then
			local y = position.Y > top and math.max(top, position.Y - 3 * dt) or top
			nextPosition = Vector3.new(nextPosition.X, y, nextPosition.Z)
			if moveDir.Y > 0 then
				moveDir = rotateToward(moveDir, flatDir, 2 * dt)
			end
		end
		local floorHit = workspace:Raycast(nextPosition + Vector3.new(0, 1, 0), Vector3.new(0, -(FLOOR_CLEAR + 3), 0), solidParams)
		if floorHit then
			local minY = floorHit.Position.Y + FLOOR_CLEAR
			if nextPosition.Y < minY then
				nextPosition = Vector3.new(nextPosition.X, math.min(minY, nextPosition.Y + 12 * dt), nextPosition.Z)
				if moveDir.Y < 0 then
					moveDir = rotateToward(moveDir, flatDir, 4 * dt)
				end
			end
		end

		local nosePoint = nextPosition + moveDir * NOSE_LEN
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
		elseif nearSpot and state == "haulout" and spot then
			local g = groundAt(spot.edge + exitOffset) or groundAt(spot.edge)
			startLeap(g and g.Position or spot.edge, -spot.dir)
			return
		else
			position = Vector3.new(position.X, nextPosition.Y, position.Z)
			speed = damp(speed, 0.5, 4, dt)
			if avoidLeft <= 0 then
				turnHome()
			end
		end

		local porpoiseWanted = speed > PORPOISE_SPEED and floatK < 0.1 and not nearSpot and state ~= "haulout"
		if leader and leader.porpoising and speed > PORPOISE_SPEED * 0.8 then
			porpoiseWanted = true
		end
		if porpoiseWanted and position.Y <= surfaceY - 1.15 then
			moveDir = rotateToward(moveDir, (flatDir + Vector3.new(0, 0.35, 0)).Unit, 2 * dt)
		end
		if porpoiseWanted and porpoiseIn <= 0 and position.Y > surfaceY - 1.15 then
			local leapSpeed = math.min(speed, 24)
			local land = position + flatDir * leapSpeed * 0.7
			local clearAir = not workspace:Raycast(position + Vector3.new(0, 0.5, 0), flatDir * leapSpeed * 0.75 + Vector3.new(0, 1.8, 0), solidParams)
			if clearAir and isSwimmable(Vector3.new(land.X, SWIM_TOP - 0.5, land.Z)) then
				airborne = true
				me.porpoising = true
				vy = 10
				porpoiseIn = dartLeft > 0 and rng:NextNumber(1.8, 3) or rng:NextNumber(0.9, 1.6)
				puff(Vector3.new(position.X, surfaceY, position.Z), 5, 0.9, 4)
				snd.play("splash", 0.4, Vector3.new(position.X, surfaceY, position.Z))
			end
		end
	end

	roll = damp(roll, math.clamp(-turnSmooth * 0.3, -0.7, 0.7) * (1 - floatK), 4, dt)
	local flapRate = airborne and 0 or (speed > 20 and 4.2 or (speed > 9 and 3.2 or (speed > 3 and 2.2 or 0.9)))
	flapPhase += dt * flapRate * math.pi * 2
	flapAmp = damp(flapAmp, airborne and 0.05 or (resting and 0.18 or (speed > 3 and 0.55 or 0.3)), 4, dt)
	local flap = math.sin(flapPhase) * flapAmp
	for name, bone in pairs(allBones) do
		local s = SWIM_POSE[name]
		local f = FLOAT_POSE[name]
		local yaw, lift, pitch = 0, 0, 0
		if s or f then
			s = s or { 0, 0, 0 }
			f = f or { 0, 0, 0 }
			yaw = s[1] + (f[1] - s[1]) * floatK
			lift = s[2] + (f[2] - s[2]) * floatK
			pitch = s[3] + (f[3] - s[3]) * floatK
		end
		if name == "joint8" then
			yaw += flap
		elseif name == "joint32" then
			yaw -= flap
		elseif name == "joint4" then
			yaw += math.clamp(turnSmooth * 0.15, -0.4, 0.4)
			if floatK > 0.5 then
				yaw += math.sin(clock * 0.8 + me.id) * 0.6 * floatK
			end
		elseif name == "joint12" or name == "joint22" then
			pitch += math.sin(clock * 2 + (name == "joint12" and 0 or math.pi)) * 0.15 * (floatK + 0.3)
		end
		if yaw ~= 0 or lift ~= 0 or pitch ~= 0 then
			bone.Transform = rigCF(name, yaw, lift, pitch)
		else
			bone.Transform = CFrame.new()
		end
	end
	local dir = moveDir
	if airborne then
		dir = (flatDir * math.max(speed, 1) + Vector3.new(0, vy, 0)).Unit
	end
	body.CFrame = swimCFrame(position, dir, roll, math.rad(32) * floatK)
	me.dir = moveDir
	me.speed = speed
	me.state = state
	if (myCharacter() and (myCharacter().Position - position).Magnitude < 6) then
		pushPlayer()
	end
end

body.CanCollide = false
body.CanTouch = false
target = pickWander()

if startOnLand or not waterReady then
	local ground = workspace:Raycast(start + Vector3.new(0, 3, 0), Vector3.new(0, -15, 0), solidParams)
	mode = "land"
	landPos = ground and ground.Position or (start - Vector3.new(0, BODY_UP, 0))
	landUp = Vector3.yAxis
	facing = flatOf(body.CFrame.LookVector)
	landState = "idle"
	playClip("Idle", 1, 0.01, rng:NextNumber(0, 3))
	spot = makeSpotFrom(landPos)
	if spot then
		local exists = false
		for _, s in ipairs(spots) do
			if (s.edge - spot.edge).Magnitude < 3 then
				exists = true
			end
		end
		if not exists then
			table.insert(spots, spot)
		end
	end
end
me.mode = mode == "water" and "water" or "land"
if mode == "water" and isWater(start) then
	position = start
end

RunService.PreRender:Connect(function(dt)
	dt = math.min(dt, 0.1)
	clock += dt
	refreshFilter(dt)
	provoked, provokedId = readProvoked()
	do -- (an arrow landed near it: it flees, the colony with it)
		local spookSpot, _, spookFrom = Relocate.claim(model, mode == "land" and landPos or position)
		if spookSpot then
			startFlee(spookFrom, false, true)
		end
	end
	for i = #snd.queue, 1, -1 do
		local q = snd.queue[i]
		if clock >= q.t then
			table.remove(snd.queue, i)
			snd.play(q.kind, q.vol)
		end
	end
	do
		local hb = model:GetAttribute("AttackUntil")
		if hb ~= snd.hitSeen then
			if typeof(hb) == "number" and (typeof(snd.hitSeen) ~= "number" or hb > snd.hitSeen) then
				snd.play("hurt")
			end
			snd.hitSeen = hb
		end
	end

	local doing
	if mode == "land" then
		doing = landState .. ((landState == "idle" and action) and (":" .. action) or "")
	elseif mode == "water" then
		doing = (airborne and "porpoise") or (dartLeft > 0 and "dart") or state
	else
		doing = mode
	end
	if doing ~= lastDoing then
		lastDoing = doing
		model:SetAttribute("Doing", (mode == "land" and "land:" or (mode == "water" and "water:" or "")) .. doing)
	end
	debugAge += dt
	if debugAge > 0.5 then
		debugAge = 0
		local n = 0
		for _, other in ipairs(flock.list) do
			if other ~= me and other.model.Parent and (other.pos - me.pos).Magnitude < GROUP_RANGE then
				n += 1
			end
		end
		model:SetAttribute("Brain", string.format("water=%s spots=%d flockNear=%d intent=%s scared=%s", tostring(waterReady), #spots, n, me.intent and (me.intent.kind .. (me.intent.leader == me and "(leader)" or "")) or "none", tostring(provoked ~= nil or fleeLeft > 0 or dartLeft > 0)))
	end

	if mode == "land" then
		updateLand(dt)
		me.pos = landPos
		me.dir = facing
		me.state = landState
	elseif mode == "water" then
		updateWater(dt)
		me.pos = position
	else
		updateTransition(dt)
		me.pos = body.Position
	end
end)
