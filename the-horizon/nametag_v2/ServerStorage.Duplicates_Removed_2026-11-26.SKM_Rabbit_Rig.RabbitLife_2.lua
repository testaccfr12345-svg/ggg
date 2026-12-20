-- (keeps its drawn body on the ground once it keeps still: asleep, lying, sitting, standing - AnimalGroundContact)
local GroundContact = require(game:GetService("ReplicatedStorage"):WaitForChild("AnimalGroundContact"))
-- (leg shot: it limps; an arrow landing near it: it runs off and settles somewhere new - AnimalRelocate)
local Relocate = require(game:GetService("ReplicatedStorage"):WaitForChild("AnimalRelocate"))
local RunService = game:GetService("RunService")
local Players = game:GetService("Players")

local model = script.Parent
local body = model:WaitForChild("actor:Rabbit")
local terrain = workspace.Terrain

local BODY_UP = 1.09
local HOME_RANGE = 30
local HOP_RATE = 2
local HOP_DIST = 1.5
local TRAVEL_HOP_DIST = 2.2
local FLEE_SPEED = 30
local FLEE_ACCEL = 40
local ZIG_ANGLE = math.rad(35)
local SAFE_DIST = 38
local ALERT_RANGE = 30
local FLEE_RANGE = 9
local WALK_AT_RANGE = 14
local CROUCH_ALERT_RANGE = 12
local CROUCH_FLEE_RANGE = 5.5
local CROUCH_SPEED = 9
local RUN_AT_RANGE = 24
local TOUCH_RANGE = 3.5
local FREEZE_RANGE = 18
local WARY_TIME = 60
local WARY_SCALE = 1.4
local BINKY_CHANCE = 0.06

local NECK = { { "actor:skin_Neck_M", 0.45 }, { "actor:skin_Neck1_M", 0.35 }, { "actor:skin_Neck2_M", 0.2 } }
local EARS = { "actor:skin_R_Ear_L", "actor:skin_R_Ear_R" }

local rng = Random.new()

-- ============================================================================================
-- SOUNDS (2026-11-20, made with ElevenLabs - files in "Sounds/Rabbit"; ids are the uploaded Roblox audio,
-- "rbxassetid://0" = not uploaded yet: skipped). start / stop = the part of the file that is the sound (measured),
-- vol = loudness (vol * 0.5 is used). A rabbit is a quiet animal: the hind-foot alarm thump as it bolts (a grunt if
-- someone got right up to it), a squeal when hit, soft sniffs at the lookout, a little munching grazing.
-- ============================================================================================
local RABBIT_SOUNDS = {
	thump = { { id = "rbxassetid://98926288280773", start = 0.14, stop = 0.36, vol = 1.5 }, { id = "rbxassetid://109881765882219", start = 0.14, stop = 0.36, vol = 1.5 }, { id = "rbxassetid://118064936182025", start = 0.14, stop = 0.36, vol = 1.6 } },
	squeal = { { id = "rbxassetid://70392831999098", start = 0.02, stop = 0.36, vol = 0.85 }, { id = "rbxassetid://133657957805143", start = 0.02, stop = 0.36, vol = 0.85 }, { id = "rbxassetid://133255202005834", start = 0.02, stop = 0.36, vol = 0.9 } },
	grunt = {  },
	sniff = {  },
	nibble = {  },
}
-- how far each carries (studs)
local RABBIT_SOUND_RANGE = { thump = 45, squeal = 60, grunt = 20, sniff = 14, nibble = 14 }
-- the voice: one at a time (squeal > grunt > sniff > nibble); the thump goes alongside
local RABBIT_VOICE = { squeal = 4, grunt = 3, sniff = 2, nibble = 1 }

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
	}
end

local clips = {}
do
	local folder = model:WaitForChild("RabbitClips", 10)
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
						if clip.loop and #list > 3 and ms.Name ~= "Hop" then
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
					clips[ms.Name] = { length = clip.length, loop = clip.loop, count = clip.frames, frames = frames }
				end
			end
		end
	end
end
local hasClips = clips.Idle ~= nil and clips.Hop ~= nil and clips.Run ~= nil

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

local anim = { name = "Hop", t = 0.3, speed = 0, prevName = nil, prevT = 0, prevSpeed = 0, fade = 1, fadeTime = 0.3 }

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

local SIT_T = 0.3

local function sit(fadeTime)
	playClip("Hop", 0, fadeTime or 0.3, SIT_T)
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
	local hit = workspace:Raycast(Vector3.new(x, fromY + 4, z), Vector3.new(0, -16, 0), solidParams)
	if hit then
		return hit.Position.Y, hit
	end
	return nil, nil
end

local function standable(x, z, fromY, maxStep)
	local g, hit = groundAt(x, z, fromY)
	if not g or hit.Normal.Y < 0.55 then
		return false
	end
	if math.abs(g - (fromY - BODY_UP)) > (maxStep or 2.2) then
		return false
	end
	if isWater(Vector3.new(x, g + 0.4, z)) then
		return false
	end
	return true, g, hit
end

local localPlayer = Players.LocalPlayer
local position = start
local facing = flatOf(body.CFrame.LookVector)
local groundNormal = Vector3.yAxis
do
	local g, hit = groundAt(start.X, start.Z, start.Y)
	if g then
		position = Vector3.new(start.X, g + BODY_UP, start.Z)
		groundNormal = hit.Normal
	end
end
local home = position
local speed = 0
local state = "graze"
local stateTime = 0
local stateLeft = rng:NextNumber(6, 14)
local clock = 0
local neckPitch, neckGoal = 0, 0
local headYaw, headYawGoal = 0, 0
local earBack, earGoal = 0, 0
local lower, lowerGoal = 0, 0
local twist = 0
local hopsLeft = 0
local hopDist = HOP_DIST
local hopDir = facing
local hopMoved = 0
local hopCycle = -1
local hopCounted = -1
local scanIn = rng:NextNumber(2, 5)
local scanLeft = 0
local shuffleIn = rng:NextNumber(4, 9)
local lookoutIn = rng:NextNumber(25, 60)
local chewPhase = 0
local threatRoot = nil
local fleeDir = facing
local zigIn = 0
local zigSide = 1
local waryUntil = -1000
local lastDoing = nil
local travelTarget = nil

local function setState(newState, duration)
	state = newState
	stateTime = 0
	stateLeft = duration or 0
end

-- ---- sounds: a few ready Sound objects on the rabbit (loaded at the start, reused - they play on the exact frame)
local snd = { pool = {}, voice = { untilT = 0 }, queue = {}, hitSeen = model:GetAttribute("AttackUntil"), nextNibble = rng:NextNumber(2, 6) }
do
	local preload = {}
	for kind, list in pairs(RABBIT_SOUNDS) do
		snd.pool[kind] = {}
		local range = RABBIT_SOUND_RANGE[kind] or 20
		for _, e in ipairs(list) do
			if e.id and e.id ~= "rbxassetid://0" then
				local att = Instance.new("Attachment")
				att.Name = "Sound_" .. kind
				att.Parent = body
				local so = Instance.new("Sound")
				so.SoundId = e.id
				so.RollOffMode = Enum.RollOffMode.LinearSquare
				so.RollOffMinDistance = math.min(6, range * 0.15)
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
	local where = body.Position
	local cam = workspace.CurrentCamera
	if cam and (cam.CFrame.Position - where).Magnitude > (RABBIT_SOUND_RANGE[kind] or 20) then
		return
	end
	local prio = RABBIT_VOICE[kind]
	local v = snd.voice
	if prio and clock < v.untilT + 0.1 then
		if v.snd and prio > (RABBIT_VOICE[v.kind] or 0) then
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
	local fadeT = math.min(0.25, length * 0.3)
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
		if root and humanoid and humanoid.Health > 0 and math.abs(root.Position.Y - position.Y) < 25 then
			local toRabbit = Vector3.new(position.X - root.Position.X, 0, position.Z - root.Position.Z)
			local d = toRabbit.Magnitude
			local vel = root.AssemblyLinearVelocity
			local flatVel = Vector3.new(vel.X, 0, vel.Z)
			local info = {
				root = root,
				dist = d,
				approach = d > 0.01 and flatVel:Dot(toRabbit.Unit) or 0,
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

local function pathScore(dir)
	local fromY = position.Y
	local ok = 0
	for _, k in ipairs({ 2.5, 5, 8, 12 }) do
		local p = position + dir * k
		local good, g = standable(p.X, p.Z, fromY, 3.5)
		if not good then
			break
		end
		fromY = g + BODY_UP
		ok += 1
	end
	local wall = workspace:Raycast(position + Vector3.new(0, 0.3, 0), dir * 6, solidParams)
	if wall and wall.Normal.Y < 0.5 then
		ok = math.min(ok, 1)
	end
	return ok
end

local function pickFleeDir(away, threatPos)
	local best, bestScore = nil, -math.huge
	local nowDist = threatPos and flatDist(position, threatPos) or 0
	for _, deg in ipairs({ 0, 25, -25, 50, -50, 75, -75, 105, -105, 140, -140 }) do
		local d = rotateFlat(away, math.rad(deg))
		local s = pathScore(d) * 2 + d:Dot(away) * 1.5
		if threatPos then
			local gain = flatDist(position + d * 8, threatPos) - nowDist
			if gain < 0 then
				s += gain * 0.6
			end
		end
		local fromHome = flatDist(position, home)
		if fromHome > HOME_RANGE then
			s += d:Dot(flatOf(home - position)) * math.min((fromHome - HOME_RANGE) / HOME_RANGE, 1) * 1.2
		end

		if s > bestScore then
			best, bestScore = d, s
		end
	end
	return best or away
end

local function moveFlat(dir, dist)
	dist *= Relocate.limpFactor(model) -- (a leg shot: it limps - slower)
	if dist <= 1e-4 then
		return true
	end
	local wall = workspace:Raycast(position + Vector3.new(0, 0.3, 0), dir * (dist + 1.3), solidParams)
	if wall and wall.Normal.Y < 0.5 then
		return false
	end
	local nextP = position + dir * dist
	local ok, g, hit = standable(nextP.X, nextP.Z, position.Y)
	if not ok then
		return false
	end
	position = Vector3.new(nextP.X, position.Y, nextP.Z)
	groundNormal = hit.Normal
	return true, g
end

local function settleY(dt, sharp)
	local g, hit = groundAt(position.X, position.Z, position.Y)
	if g then
		position = Vector3.new(position.X, damp(position.Y, g + BODY_UP, sharp or 12, dt), position.Z)
		groundNormal = groundNormal:Lerp(hit.Normal, math.min(1, dt * 6))
	end
end

local function startHops(count, dir, dist)
	hopsLeft = count
	hopDir = flatOf(dir)
	hopDist = dist
	hopMoved = 0
	hopCycle = 0
	hopCounted = -1
	playClip("Hop", HOP_RATE, 0.15, SIT_T)
end

local function updateHops(dt)
	if hopsLeft <= 0 then
		return false
	end
	if anim.name ~= "Hop" or anim.speed <= 0 then
		hopsLeft = 0
		return false
	end
	local length = clips.Hop.length
	local cycle = math.floor(anim.t / length)
	local ct = anim.t % length
	if cycle ~= hopCycle then
		hopCycle = cycle
		hopMoved = 0
	end
	facing = turnToward(facing, hopDir, 4 * dt)
	local want = smooth((ct - 0.85) / 0.8) * hopDist
	local delta = want - hopMoved
	if delta > 1e-4 then
		if not moveFlat(facing, delta) then
			hopsLeft = 0
			sit(0.2)
			return false
		end
		hopMoved = want
	end
	if ct >= 1.7 and hopCounted ~= cycle then
		hopCounted = cycle
		hopsLeft -= 1
		if hopsLeft <= 0 then
			sit(0.25)
			return false
		end
	end
	return true
end


local function pickGrazeDir()
	local toHome = home - position
	local d = flatOf(toHome)
	if flatDist(position, home) < HOME_RANGE * 0.6 then
		d = rotateFlat(facing, rng:NextNumber(-1.2, 1.2))
	else
		d = rotateFlat(d, rng:NextNumber(-0.5, 0.5))
	end
	if pathScore(d) < 2 then
		for _ = 1, 6 do
			local alt = rotateFlat(facing, rng:NextNumber(-math.pi, math.pi))
			if pathScore(alt) >= 2 then
				return alt
			end
		end
	end
	return d
end

local function grazeClip(fadeTime)
	playClip("Idle", rng:NextNumber(0.6, 0.9), fadeTime or 0.4)
end

local function startGraze(duration)
	setState("graze", duration or rng:NextNumber(10, 25))
	grazeClip(0.4)
	scanLeft = 0
	scanIn = rng:NextNumber(2, 5)
	shuffleIn = rng:NextNumber(3, 8)
end

local function startFlee(threatPos)
	local away = flatOf(position - threatPos)
	fleeDir = pickFleeDir(away, threatPos)
	zigSide = rng:NextNumber() < 0.5 and -1 or 1
	zigIn = rng:NextNumber(0.15, 0.35)
	hopsLeft = 0
	waryUntil = clock + WARY_TIME
	setState("flee")
	playClip("Run", 2.5, 0.08, 0.05)
	-- (once as it goes - not again every time it glances back and runs on)
	if clock >= (snd.nextThump or 0) then
		snd.nextThump = clock + rng:NextNumber(4, 8)
		if flatDist(position, threatPos) < TOUCH_RANGE + 1.5 and rng:NextNumber() < 0.6 then
			snd.play("grunt")
			snd.later(0.12, "thump")
		elseif rng:NextNumber() < 0.75 then
			snd.play("thump")
		end
	end
end

local function decideCalm()
	local r = rng:NextNumber()
	local threat = senseThreat()
	local alone = not threat or threat.dist > 45
	if alone and clock > waryUntil and r < BINKY_CHANCE and clips.Binky then
		setState("binky", clips.Binky.length)
		playClip("Binky", 1, 0.2, 0)
		twist = 0
	elseif r < 0.16 then
		setState("rest", rng:NextNumber(12, 30))
		playClip("Idle", 0, 0.6, 0.4)
	elseif r < 0.28 then
		setState("groom", rng:NextNumber(4, 8))
		sit(0.3)
	elseif r < 0.48 then
		local dir = pickGrazeDir()
		travelTarget = nil
		setState("travel", 12)
		startHops(rng:NextInteger(3, 7), dir, TRAVEL_HOP_DIST)
	else
		startGraze()
	end
end

body.CanCollide = false
body.CanTouch = false
startGraze(rng:NextNumber(4, 10))

local function updateCalm(dt, threat)
	if state == "graze" then
		if updateHops(dt) then
			neckGoal = 0
			return
		end
		scanIn -= dt
		shuffleIn -= dt
		if scanLeft > 0 then
			scanLeft -= dt
			neckGoal = 0.12
			headYawGoal = math.sin(clock * 0.9) * 0.45
			earGoal = 0
			if anim.name ~= "Hop" then
				sit(0.35)
			end
			if scanLeft <= 0 then
				grazeClip(0.45)
			end
		else
			if anim.name ~= "Idle" then
				grazeClip(0.35)
			end
			neckGoal = 0
			headYawGoal = math.sin(clock * 0.37) * 0.12
			earGoal = 0
			if scanIn <= 0 then
				scanIn = rng:NextNumber(2.5, 6)
				scanLeft = rng:NextNumber(1, 2.5)
			end
			if shuffleIn <= 0 then
				shuffleIn = rng:NextNumber(4, 9)
				startHops(rng:NextInteger(1, 2), rotateFlat(facing, rng:NextNumber(-0.7, 0.7)), HOP_DIST)
			end
		end
		lookoutIn -= dt
		if lookoutIn <= 0 and clips.LookOut then
			lookoutIn = rng:NextNumber(25, 60)
			setState("lookout", clips.LookOut.length)
			playClip("LookOut", 1, 0.25, 0)
			snd.later(rng:NextNumber(0.3, 0.8), "sniff")
			return
		end
		stateLeft -= dt
		if stateLeft <= 0 then
			decideCalm()
		end
	elseif state == "travel" then
		neckGoal = 0
		earGoal = 0
		if not updateHops(dt) then
			startGraze()
		end
	elseif state == "rest" then
		neckGoal = 1.0
		earGoal = 0.9
		lowerGoal = 0.04
		headYawGoal = 0
		stateLeft -= dt
		if stateLeft <= 0 then
			startGraze()
		end
	elseif state == "groom" then
		neckGoal = -0.55 + math.sin(clock * 8) * 0.12
		headYawGoal = math.sin(clock * 2.3) * 0.35
		earGoal = 0.35
		stateLeft -= dt
		if stateLeft <= 0 then
			startGraze()
		end
	elseif state == "lookout" then
		neckGoal = 0.05
		earGoal = 0
		stateLeft -= dt
		if stateLeft <= 0 then
			startGraze(rng:NextNumber(6, 15))
		end
	elseif state == "binky" then
		neckGoal = 0
		earGoal = 0.2
		local t = stateTime
		twist = (t > 1.2 and t < 2.1) and math.sin((t - 1.2) / 0.9 * math.pi) * 0.9 or 0
		stateLeft -= dt
		if stateLeft <= 0 then
			twist = 0
			startGraze()
		end
	end
end

local function threatRanges(threat)
	local wary = clock < waryUntil and WARY_SCALE or 1
	if threat.crouch then
		return CROUCH_ALERT_RANGE * wary, CROUCH_FLEE_RANGE * wary
	end
	return ALERT_RANGE * wary, FLEE_RANGE * wary
end

local function shouldFlee(threat)
	local wary = clock < waryUntil and WARY_SCALE or 1
	local _, fleeR = threatRanges(threat)
	if threat.dist < TOUCH_RANGE or threat.dist < fleeR then
		return true
	end
	if threat.crouch then
		return false
	end
	if threat.approach > 18 and threat.dist < RUN_AT_RANGE * wary then
		return true
	end
	if threat.moving > 19 and threat.dist < RUN_AT_RANGE * 0.8 * wary then
		return true
	end
	if threat.approach > 6 and threat.dist < WALK_AT_RANGE * wary then
		return true
	end
	return false
end


local function faceSideways(threatPos, dt)
	local toThreat = flatOf(threatPos - position)
	local a = rotateFlat(toThreat, math.rad(75))
	local b = rotateFlat(toThreat, math.rad(-75))
	local goal = facing:Dot(a) > facing:Dot(b) and a or b
	facing = turnToward(facing, goal, 2.2 * dt)
	local look = signedAngle(facing, toThreat)
	headYawGoal = math.clamp(look * 0.5, -0.6, 0.6)
end

local function updateFlee(dt, threat)
	local threatPos = threatRoot and threatRoot.Parent and threatRoot.Position or (position - fleeDir * 10)
	zigIn -= dt
	if zigIn <= 0 then
		zigIn = rng:NextNumber(0.35, 0.75)
		zigSide = -zigSide
		local away = flatOf(position - threatPos)
		local base = pickFleeDir(away, threatPos)
		local zig = rotateFlat(base, zigSide * ZIG_ANGLE * rng:NextNumber(0.6, 1.2))
		fleeDir = pathScore(zig) >= 2 and zig or base
	end
	speed = math.min(FLEE_SPEED, speed + FLEE_ACCEL * dt)
	facing = turnToward(facing, fleeDir, 10 * dt)
	local ok = moveFlat(facing, speed * dt)
	if not ok then
		local away = flatOf(position - threatPos)
		fleeDir = pickFleeDir(rotateFlat(away, zigSide * 0.6), threatPos)

		facing = turnToward(facing, fleeDir, 16 * dt)
		speed = speed * 0.6
		moveFlat(facing, speed * dt * 0.5)
	end
	if hasClips then
		anim.speed = math.clamp(speed / 9, 0.8, 3.6)
	end
	neckGoal = 0
	earGoal = 0.5
	lowerGoal = 0
	local gapNow = flatDist(position, threatPos)
	local far = gapNow > SAFE_DIST
	if (far and stateTime > 1.5) or (stateTime > 6 and gapNow > 20) or stateTime > 15 then

		speed = 0
		setState("lookback", clips.LookOut and clips.LookOut.length or 2)
		if clips.LookOut then
			playClip("LookOut", 1.1, 0.2, 0)
		else
			sit(0.2)
		end
	end
end

RunService.PreRender:Connect(function(dt)
	dt = math.min(dt, 0.1)
	clock += dt
	stateTime += dt
	refreshFilter(dt)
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
			snd.hitSeen = hb
			snd.play("squeal")
		end
	end
	if state == "graze" and scanLeft <= 0 and hopsLeft <= 0 then
		snd.nextNibble -= dt
		if snd.nextNibble <= 0 then
			snd.nextNibble = rng:NextNumber(3, 7)
			snd.play("nibble", 0.9)
		end
	end

	local provokedRoot = readProvoked()
	-- (an arrow landed near it, or one of its kind nearby was shot from far off: it bolts, then lives at the new spot)
	local spookSpot, _, spookFrom = Relocate.claim(model, position)
	if spookSpot then
		home = spookSpot
		if state ~= "flee" then
			threatRoot = { Position = spookFrom, Parent = workspace }
			startFlee(spookFrom)
		end
	end
	local threat = senseThreat()
	if provokedRoot and state ~= "flee" and flatDist(provokedRoot.Position, position) < 90 then
		threatRoot = provokedRoot
		startFlee(provokedRoot.Position)
	end

	neckGoal, headYawGoal, earGoal, lowerGoal = 0, 0, 0, 0
	if state == "flee" then

		updateFlee(dt, threat)
	else
		local alertR = threat and threatRanges(threat) or 0
		if threat and shouldFlee(threat) then
			threatRoot = threat.root
			startFlee(threat.root.Position)
			updateFlee(dt, threat)
		elseif state == "lookback" then
			if threatRoot and threatRoot.Parent then
				faceSideways(threatRoot.Position, dt)
			end
			neckGoal = 0.15
			stateLeft -= dt
			if stateLeft <= 0 then
				setState("alert", rng:NextNumber(4, 8))
				sit(0.3)
			end
		elseif threat and threat.dist < alertR then
			threatRoot = threat.root
			hopsLeft = 0
			local creeping = threat.approach > 1.5 and threat.dist < FREEZE_RANGE * (clock < waryUntil and WARY_SCALE or 1)
			if creeping then
				if state ~= "freeze" then
					setState("freeze")
					playClip("Idle", 0, 0.25, 0.4)
				end
				neckGoal = 0.8
				headYawGoal = 0
				earGoal = 1.4
				lowerGoal = 0.12
			else
				if state ~= "alert" and state ~= "freeze" then
					setState("alert", rng:NextNumber(4, 8))
					sit(0.2)
				elseif state == "freeze" and stateTime > 2.5 then
					setState("alert", rng:NextNumber(4, 8))
					sit(0.4)
				end
				if state == "alert" then
					faceSideways(threat.root.Position, dt)
					neckGoal = 0.18
					earGoal = 0
				else
					neckGoal = 0.8
					earGoal = 1.4
					lowerGoal = 0.12
				end
			end
		elseif state == "alert" or state == "freeze" then
			neckGoal = 0.15
			stateLeft -= dt
			if state == "freeze" or stateLeft <= 0 then
				startGraze(rng:NextNumber(5, 12))
				scanLeft = rng:NextNumber(2, 4)
			end
		else
			updateCalm(dt, threat)
		end
	end

	if state ~= "flee" then
		speed = damp(speed, 0, 6, dt)
		if speed > 0.3 then
			moveFlat(facing, speed * dt)
		end
	end
	settleY(dt, state == "flee" and 18 or 10)

	neckPitch = damp(neckPitch, neckGoal, 6, dt)
	headYaw = damp(headYaw, headYawGoal, 5, dt)
	earBack = damp(earBack, earGoal, 7, dt)
	lower = damp(lower, lowerGoal, 6, dt)

	local pose = clipPose(dt)
	local function add(name, cf)
		if allBones[name] then
			pose[name] = (pose[name] or CFrame.new()) * cf
		end
	end
	if math.abs(neckPitch) > 0.002 or math.abs(headYaw) > 0.002 then
		for _, entry in ipairs(NECK) do
			local r = rig[entry[1]]
			if r then
				add(entry[1], CFrame.fromAxisAngle(r.up, headYaw * entry[2]) * CFrame.fromAxisAngle(r.side, neckPitch * entry[2]))
			end
		end
	end
	if earBack > 0.01 then
		for _, name in ipairs(EARS) do
			local r = rig[name]
			if r then
				add(name, CFrame.fromAxisAngle(r.side, earBack))
			end
		end
	end
	for name, bone in pairs(allBones) do
		bone.Transform = pose[name] or CFrame.new()
	end

	local up = groundNormal.Unit
	if up.Y < 0.6 then
		up = Vector3.yAxis
	end
	local fwd = (facing - up * facing:Dot(up))
	fwd = fwd.Magnitude > 0.01 and fwd.Unit or facing
	local right = fwd:Cross(up)
	local cf = CFrame.fromMatrix(position - up * lower, right, up, -fwd)
	if twist ~= 0 then
		cf = cf * CFrame.Angles(0, twist, 0)
	end
	body.CFrame = (cf) + Vector3.yAxis * GroundContact.offset(model)

	local doing = state
	if doing ~= lastDoing then
		lastDoing = doing
		model:SetAttribute("Doing", doing)
	end
end)
