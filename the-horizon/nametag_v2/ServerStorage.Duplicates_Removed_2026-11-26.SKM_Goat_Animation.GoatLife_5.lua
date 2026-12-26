-- (keeps its drawn body on the ground once it keeps still: asleep, lying, sitting, standing - AnimalGroundContact)
local GroundContact = require(game:GetService("ReplicatedStorage"):WaitForChild("AnimalGroundContact"))
-- (shot from far away: it runs off and settles somewhere new - AnimalRelocate)
local Relocate = require(game:GetService("ReplicatedStorage"):WaitForChild("AnimalRelocate"))
local RunService = game:GetService("RunService")
local Players = game:GetService("Players")

local model = script.Parent
local body = model:WaitForChild("Goat")
local terrain = workspace.Terrain

local BODY_UP = 2.12
local HOME_RANGE = 35
local WALK_SPEED = 3.2
local SNEAK_SPEED = 3.8
local TROT_SPEED = 9
local RUN_SPEED = 17
local WALK_STRIDE = 2
local RUN_STRIDE = 7
local PRANK_RANGE = 30
local BUTT_RANGE = 5.4
local LOOK_CONE = 0.57
local FACE_CONE = 0.34
local LOOK_RANGE = 80
local GIVE_UP_STARE = 4
local FIRST_PRANK_MIN, FIRST_PRANK_MAX = 5, 12
local PRANK_COOLDOWN_MIN, PRANK_COOLDOWN_MAX = 10, 20
local HORN_REACH = 1.1
local SHY_RANGE = 7

local rng = Random.new()

-- ============================================================================================
-- SOUNDS (2026-11-20, made with ElevenLabs - files in "Sounds/Goat"; ids are the uploaded Roblox audio,
-- "rbxassetid://0" = not uploaded yet: skipped). start / stop = the part of the file that is the sound (measured),
-- vol = loudness (vol * 0.5 is used). The bleat starts as the Bleat clip opens the mouth (0.33 s in, wide to ~1.75 s);
-- the horns' knock on the frame the butt connects.
-- ============================================================================================
local GOAT_SOUNDS = {
	bleat = { { id = "rbxassetid://112366678808764", start = 0.42, stop = 1.3, vol = 1.8 }, { id = "rbxassetid://108330591376710", start = 0.76, stop = 1.55, vol = 1 }, { id = "rbxassetid://109686842263718", start = 0.34, stop = 1.24, vol = 1.2 }, { id = "rbxassetid://83962381850124", start = 0.52, stop = 1.26, vol = 2.1 } },
	snort = { { id = "rbxassetid://99838465807589", start = 0.24, stop = 0.66, vol = 2.5 }, { id = "rbxassetid://92557652084694", start = 0.18, stop = 0.54, vol = 3.6 } },
	butt = { { id = "rbxassetid://74194676046794", start = 1.38, stop = 1.64, vol = 3 }, { id = "rbxassetid://110004965806277", start = 0.4, stop = 1.08, vol = 3.4 } },
	blow = { { id = "rbxassetid://81320524534066", start = 1.04, stop = 1.82, vol = 3.6 }, { id = "rbxassetid://112425347304467", start = 1.32, stop = 1.74, vol = 3.8 } },
	munch = { { id = "rbxassetid://84315694734009", start = 0.26, stop = 1.1, vol = 0.9 }, { id = "rbxassetid://101470586557998", start = 0.32, stop = 1.32, vol = 2 } },
	cud = { { id = "rbxassetid://95579474638021", start = 0.66, stop = 2.1, vol = 5.5 }, { id = "rbxassetid://95579474638021", start = 2.6, stop = 3.75, vol = 5.5 } },
}
-- how far each carries (studs)
local GOAT_SOUND_RANGE = { bleat = 120, snort = 50, butt = 50, blow = 30, munch = 16, cud = 12 }
-- the voice: one at a time (bleat > snort > blow > munch > cud); the horns' knock goes alongside
local GOAT_VOICE = { bleat = 4, snort = 3, blow = 2, munch = 1, cud = 1 }
local localPlayer = Players.LocalPlayer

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
	local folder = model:WaitForChild("GoatClips", 10)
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

local anim = { name = "Idle", t = 0, speed = 1, prevName = nil, prevT = 0, prevSpeed = 1, fade = 1, fadeTime = 0.3 }

-- a slow step to the next mouthful while grazing: only the legs walk, the head stays down eating (no head-up bob)
local grazeStep = { target = nil, left = 0, w = 0, t = 0 }
local GRAZE_LEGS = { "Hip", "Knee", "Ankle", "Toes", "Scapula", "Shoulder", "Elbow", "Wrist", "Fingers" }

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
	if anim.name ~= "Eat" then
		grazeStep.target = nil
		grazeStep.w = math.max(0, grazeStep.w - dt / 0.2)
	end
	if grazeStep.w > 0.001 and clips.Walk then
		local legs = {}
		sampleClip(clips.Walk, grazeStep.t, legs, 1)
		local w = smooth(grazeStep.w)
		for name, cf in pairs(legs) do
			if out[name] then
				for _, leg in ipairs(GRAZE_LEGS) do
					if name:find(leg) then
						out[name] = out[name]:Lerp(cf, w)
						break
					end
				end
			end
		end
	end
	return out
end

local function clipDone()
	local c = clips[anim.name]
	if not c then
		return true
	end
	if anim.speed >= 0 then
		return anim.t >= c.length - 0.02
	end
	return anim.t <= 0.02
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
	local hit = workspace:Raycast(Vector3.new(x, fromY + 2, z), Vector3.new(0, -5, 0), solidParams)
	if hit then
		return hit.Position.Y, hit
	end
	return nil, nil
end

-- goats are sure-footed: steep slopes and ledges up to 2 studs are fine (they hop up), water is not
local function standable(x, z, fromY)
	local g, hit = groundAt(x, z, fromY)
	if not g or hit.Normal.Y < 0.5 or math.abs(g - fromY) > 2 then
		return false
	end
	if isWater(Vector3.new(x, g + 0.5, z)) or isWater(Vector3.new(x, g + 1.5, z)) then
		return false
	end
	return true, g, hit
end

local position = start - Vector3.new(0, BODY_UP, 0)
do
	local g = groundAt(start.X, start.Z, start.Y - BODY_UP)
	if g then
		position = Vector3.new(start.X, g, start.Z)
	end
end
local home = position
local facing = flatOf(body.CFrame.LookVector)
local speed = 0
local state = "life"
local stateTime = 0
local stateLeft = 0
local clock = 0
local action = "stand"
local actionLeft = rng:NextNumber(1, 3)
local moveTarget = nil
local moveSpeed = WALK_SPEED
local moveClip = "Walk"
local nextPrank = rng:NextNumber(FIRST_PRANK_MIN, FIRST_PRANK_MAX)
local backTurned = 0
local staredAt = 0
local pretendStyle = "graze"
local buttHit = false
local charging = false
local lungeLeft = 0
local recoverLeft = 0
local fleeFrom = nil
local lastHitAt = nil -- (shot: BowServer sets the model's HitAt / HitBy)
local lastDoing = nil
local renderPos = position
local renderRot = body.CFrame.Rotation
local bodyUp = Vector3.yAxis
local neckYaw, neckYawGoal = 0, 0
local neckPitch, neckPitchGoal = 0, 0
local chew, chewGoal = 0, 0
local tailUp, tailUpGoal = 0, 0
local tailFlick = 0
local nextTailFlick = rng:NextNumber(1, 4)
local earFlick = { L = 0, R = 0 }
local nextEarFlick = rng:NextNumber(1, 3)

local buttRemote = model:WaitForChild("Butt", 10)

local function setState(newState, duration)
	state = newState
	stateTime = 0
	stateLeft = duration or 0
end

-- ---- sounds: a few ready Sound objects on the goat (loaded at the start, reused - they play on the exact frame)
local snd = { pool = {}, voice = { untilT = 0 }, queue = {}, nextMunch = rng:NextNumber(1, 3), nextCud = rng:NextNumber(3, 8) }
do
	local preload = {}
	for kind, list in pairs(GOAT_SOUNDS) do
		snd.pool[kind] = {}
		local range = GOAT_SOUND_RANGE[kind] or 30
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
function snd.play(kind, volMul)
	local list = snd.pool[kind]
	if not list or #list == 0 then
		return
	end
	local head = allBones.Head_M
	local where = head and head.TransformedWorldCFrame.Position or body.Position
	local cam = workspace.CurrentCamera
	if cam and (cam.CFrame.Position - where).Magnitude > (GOAT_SOUND_RANGE[kind] or 30) then
		return
	end
	local prio = GOAT_VOICE[kind]
	local v = snd.voice
	if prio and clock < v.untilT + 0.1 then
		if v.snd and prio > (GOAT_VOICE[v.kind] or 0) then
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
	so.PlaybackSpeed = rng:NextNumber(0.95, 1.05)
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

-- local player's character info, plus whether their camera is pointed at the goat
local function playerInfo()
	local character = localPlayer and localPlayer.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if not root or not humanoid or humanoid.Health <= 0 then
		return nil
	end
	-- "looking" = the player's character faces the goat, or they swung the camera round onto it.
	-- A goat behind the character is not counted just because the third-person camera sees past them.
	local cam = workspace.CurrentCamera
	local looking = false
	local headPos = position + Vector3.new(0, BODY_UP + 0.6, 0)
	local fromPlayer = Vector3.new(headPos.X - root.Position.X, 0, headPos.Z - root.Position.Z)
	if fromPlayer.Magnitude < LOOK_RANGE then
		local towardGoat = fromPlayer.Magnitude > 0.01 and fromPlayer.Unit or Vector3.zero
		if flatOf(root.CFrame.LookVector):Dot(towardGoat) > FACE_CONE then
			looking = true
		elseif cam then
			local toGoat = headPos - cam.CFrame.Position
			local camLook = cam.CFrame.LookVector
			if toGoat.Magnitude > 0.01 and toGoat.Unit:Dot(camLook) > LOOK_CONE and flatOf(camLook):Dot(towardGoat) > 0.5 then
				looking = true
			end
		end
	end
	local vel = root.AssemblyLinearVelocity
	local flatVel = Vector3.new(vel.X, 0, vel.Z)
	local toMe = Vector3.new(position.X - root.Position.X, 0, position.Z - root.Position.Z)
	local d = toMe.Magnitude
	return {
		character = character,
		root = root,
		humanoid = humanoid,
		dist = d,
		looking = looking,
		approach = d > 0.01 and flatVel:Dot(toMe.Unit) or 0,
		moving = flatVel.Magnitude,
		grounded = humanoid.FloorMaterial ~= Enum.Material.Air,
		ragdolled = character:GetAttribute("Ragdolled") == true,
		swimming = humanoid:GetState() == Enum.HumanoidStateType.Swimming,
	}
end

local function tryStep(dir, dist)
	local wall = workspace:Raycast(position + Vector3.new(0, 2.4, 0), dir * (dist + 2.9), solidParams)
	if wall and wall.Normal.Y < 0.5 then
		return false, wall.Normal
	end
	local nextP = position + dir * dist
	local ok, g = standable(nextP.X, nextP.Z, position.Y)
	if not ok then
		return false, nil
	end
	position = Vector3.new(nextP.X, g, nextP.Z)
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
	local y = position.Y
	for k = 1, math.max(1, math.floor(len / 1.5)) do
		local p = position + dir * (k * 1.5)
		local ok, g = standable(p.X, p.Z, y)
		if not ok then
			return false
		end
		y = g
	end
	local wall = workspace:Raycast(position + Vector3.new(0, 2.4, 0), dir * (len + 2.9), solidParams)
	return not (wall and wall.Normal.Y < 0.5)
end

-- wander targets: goats like to work their way up onto higher ground and look out from it
local function pickWalkTarget(avoidPos)
	local best, bestScore = nil, -math.huge
	for _ = 1, 8 do
		local d
		if flatDist(position, home) > HOME_RANGE * 0.75 then
			d = rotateFlat(flatOf(home - position), rng:NextNumber(-0.8, 0.8))
		else
			d = rotateFlat(facing, rng:NextNumber(-2, 2))
		end
		local len = rng:NextNumber(3, 10)
		if pathClear(d, len) then
			local p = position + d * len
			local g = groundAt(p.X, p.Z, position.Y + 3)
			local score = rng:NextNumber(0, 2) + ((g or position.Y) - position.Y) * 0.8 - math.max(0, flatDist(p, home) - HOME_RANGE) * 0.3
			if avoidPos then
				score += math.clamp(flatDist(p, avoidPos) - flatDist(position, avoidPos), -4, 4)
			end
			if score > bestScore then
				best, bestScore = (g and Vector3.new(p.X, g, p.Z) or p), score
			end
		end
	end
	return best
end

local function startWalk(target, spd, clipName)
	action = "walk"
	moveTarget = target
	moveSpeed = spd
	moveClip = clipName
	actionLeft = 15
	playClip(clipName, 1, 0.3)
end

local function startStand(duration)
	action = "stand"
	actionLeft = duration or rng:NextNumber(2, 6)
	playClip("Idle", 1, 0.4)
end

local function startLife()
	setState("life")
	startStand(rng:NextNumber(1, 3))
end

local function pickAction(info)
	local r = rng:NextNumber()
	if r < 0.42 then
		action = "graze"
		actionLeft = rng:NextNumber(4, 10)
		playClip("Eat", rng:NextNumber(0.85, 1.1), 0.5)
	elseif r < 0.74 then
		local target = pickWalkTarget()
		if target then
			startWalk(target, WALK_SPEED * rng:NextNumber(0.85, 1.15), "Walk")
		else
			action = "graze"
			actionLeft = rng:NextNumber(3, 6)
			playClip("Eat", 1, 0.5)
		end
	elseif r < 0.84 then
		startStand(rng:NextNumber(1.5, 4))
	elseif r < 0.89 and info and info.dist < 22 and info.dist > 6 and info.moving < 4 then
		-- curious: wander over to see what the player is doing
		action = "curious"
		moveTarget = info.root.Position
		moveSpeed = WALK_SPEED
		actionLeft = 8
		playClip("Walk", 1, 0.3)
	elseif r < 0.96 and (not info or info.dist > 12) then
		action = "lieDown"
		actionLeft = 30
		playClip("StandUp", -1, 0.4, clips.StandUp and clips.StandUp.length or 0)
	else
		action = "bleat"
		actionLeft = 5
		playClip("Bleat", 1, 0.25, 0)
		snd.later(0.33, "bleat")
	end
end

-- (far: shot - it panics and runs a long way)
local function startShy(fromPos, far)
	fleeFrom = fromPos
	local away = flatOf(position - fromPos)
	local best = nil
	for _, deg in ipairs({ 0, 35, -35, 70, -70, 110, -110 }) do
		local d = rotateFlat(away, math.rad(deg))
		if pathClear(d, far and 14 or 8) then
			best = position + d * (far and rng:NextNumber(22, 32) or rng:NextNumber(8, 13))
			break
		end
	end
	setState("shy")
	snd.play("snort")
	moveTarget = best or (position + away * (far and 14 or 6))
	playClip("Run", far and 1.15 or 1, 0.15)
end

local function startStalk()
	setState("stalk")
	staredAt = 0
	tailUpGoal = 1
	playClip("Walk", 1, 0.3)
end

local function endPrank(cooldownMin, cooldownMax)
	nextPrank = clock + rng:NextNumber(cooldownMin, cooldownMax)
	tailUpGoal = 0
	startLife()
end

local function startButt(charge)
	setState("butt")
	charging = charge
	buttHit = false
	lungeLeft = 0
	recoverLeft = 1.5
	if charge then
		playClip("Attack", 0.55, 0.1, 0.8)
		snd.play("blow")
	else
		playClip("Attack", 1, 0.15, 0)
		snd.later(0.35, "blow")
	end
end


-- nearest distance from a point to a character's body parts (boxes)
local function distToCharacter(character, p)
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

body.CanCollide = false
body.CanTouch = false
body.CanQuery = false

-- the skinned mesh only collides in its standing bind pose, so a box collider follows the animated body instead
-- (it sinks when the goat lies down and moves with the head butt)
local COLLIDER_TOP, COLLIDER_BOTTOM, COLLIDER_Z = 2.95, 0.6, 0.25
local collider = Instance.new("Part")
collider.Name = "GoatCollider"
collider.Anchored = true
collider.CanCollide = true
collider.CanTouch = false
collider.CanQuery = true
collider.Transparency = 1
collider.CastShadow = false
collider.Massless = true
collider.Size = Vector3.new(1.3, COLLIDER_TOP - COLLIDER_BOTTOM, 3.3)
collider.CFrame = body.CFrame * CFrame.new(0, (COLLIDER_TOP + COLLIDER_BOTTOM) / 2 - BODY_UP, COLLIDER_Z)
collider.Parent = model
local colliderRoot = allBones.Root_M
local colliderRootRest = colliderRoot and body.CFrame:PointToObjectSpace(colliderRoot.WorldPosition)
startLife()

local function moveToward(target, spd, dt, turnRate)
	spd *= Relocate.limpFactor(model) -- (a leg shot: it limps - slower)
	local to = Vector3.new(target.X - position.X, 0, target.Z - position.Z)
	if to.Magnitude < 0.3 then
		speed = damp(speed, 0, 8, dt)
		return true, to.Magnitude
	end
	facing = turnToward(facing, to.Unit, (turnRate or 2.5) * dt)
	speed = damp(speed, spd, 4, dt)
	local stepLen = math.min(speed * dt, to.Magnitude)
	if math.abs(signedAngle(facing, to.Unit)) > 0.9 then
		stepLen *= 0.25
	end
	if not moveFlat(facing, stepLen) then
		return true, to.Magnitude
	end
	return false, to.Magnitude
end

local function setGaitRate()
	if not hasClips then
		return
	end
	if anim.name == "Walk" then
		anim.speed = math.clamp(speed / WALK_STRIDE, 0.5, 2.3)
	elseif anim.name == "Run" then
		anim.speed = math.clamp(speed / RUN_STRIDE, 0.7, 3.2)

	end
end

local function updateLife(dt, info)
	-- run off a short way if a player charges straight at it
	if info and info.dist < SHY_RANGE and info.approach > 20 and action ~= "lie" and action ~= "lieDown" and action ~= "getUp" then
		startShy(info.root.Position)
		return
	end
	-- a goat chewing the cud stays down unless someone walks right up to it or runs at it
	if info and (action == "lie" or action == "lieDown") and (info.dist < 3.5 or (info.dist < 8 and info.approach > 18)) then
		action = "getUp"
		playClip("StandUp", 1, 0.3, 0)
	end
	actionLeft -= dt
	if action == "walk" then
		local arrived = moveToward(moveTarget, moveSpeed, dt)
		setGaitRate()
		neckPitchGoal = -0.05
		if arrived or actionLeft <= 0 then
			if rng:NextNumber() < 0.75 then
				action = "graze"
				actionLeft = rng:NextNumber(4, 10)
				playClip("Eat", 1, 0.5)
			else
				startStand()
			end
		end
		return
	elseif action == "curious" then
		if not info then
			startStand()
			return
		end
		local stopAt = 4
		if info.dist > stopAt then
			moveToward(info.root.Position, WALK_SPEED, dt)
			setGaitRate()
		else
			speed = damp(speed, 0, 6, dt)
			if anim.name ~= "Idle" then
				playClip("Idle", 1, 0.4)
			end
			facing = turnToward(facing, flatOf(info.root.Position - position), 2 * dt)
			-- a good sniff, then it loses interest
			actionLeft = math.min(actionLeft, rng:NextNumber(2, 3.5))
		end
		local toP = flatOf(info.root.Position - position)
		neckYawGoal = math.clamp(signedAngle(facing, toP), -0.8, 0.8)
		neckPitchGoal = 0.12
		if actionLeft <= 0 or info.dist > 30 then
			action = "graze"
			actionLeft = rng:NextNumber(3, 7)
			playClip("Eat", 1, 0.5)
		end
		return
	end
	if action == "graze" and grazeStep.target then
		-- (stepping to the next mouthful, head still down: legs walk, the eating goes on)
		chewGoal = 0
		local arrived = moveToward(grazeStep.target, 1.1, dt, 1.5)
		grazeStep.t += dt * math.clamp(speed / WALK_STRIDE, 0.35, 1)
		grazeStep.w = math.min(1, grazeStep.w + dt / 0.3)
		grazeStep.left -= dt
		if arrived or grazeStep.left <= 0 then
			grazeStep.target = nil
		end
		return
	end
	speed = damp(speed, 0, 6, dt)
	if action == "graze" then
		chewGoal = 0
		grazeStep.w = math.max(0, grazeStep.w - dt / 0.35)
		-- take a step to the next mouthful now and then
		if grazeStep.w <= 0 and rng:NextNumber() < dt * 0.25 then
			local target = position + rotateFlat(facing, rng:NextNumber(-0.6, 0.6)) * rng:NextNumber(1, 2.2)
			if pathClear(flatOf(target - position), 1.5) then
				grazeStep.target, grazeStep.left = target, 3
			end
		end
	elseif action == "stand" then
		chewGoal = 1
		neckYawGoal = math.noise(clock * 0.25, 7.7) * 1.4
		neckPitchGoal = math.noise(clock * 0.2, 1.3) * 0.25
	elseif action == "lieDown" then
		if clipDone() then
			action = "lie"
			actionLeft = rng:NextNumber(20, 45)
			playClip("Lie", 1, 0.3)
		end
		return
	elseif action == "lie" then
		chewGoal = 1
		neckYawGoal = math.noise(clock * 0.15, 4.2) * 0.9
		if actionLeft <= 0 then
			action = "getUp"
			playClip("StandUp", 1, 0.3, 0)
		end
		return
	elseif action == "getUp" then
		if clipDone() then
			startStand(rng:NextNumber(1, 3))
		end
		return
	elseif action == "bleat" then
		neckPitchGoal = 0.25
		if clipDone() then
			startStand(rng:NextNumber(1, 3))
		end
		return
	end
	if actionLeft <= 0 then
		pickAction(info)
	end
end

local function updateStalk(dt, info)
	if not info or info.ragdolled or info.swimming or info.dist > PRANK_RANGE + 10 then
		endPrank(8, 15)
		return
	end
	tailUpGoal = 1
	if info.looking then
		-- caught: stop dead and act innocent
		setState("pretend")
		speed = 0
		pretendStyle = rng:NextNumber() < 0.8 and "graze" or "lookAway"
		if pretendStyle == "graze" then
			playClip("Eat", 1, 0.25)
		else
			playClip("Idle", 1, 0.25)
		end
		return
	end
	local behind = info.root.Position - flatOf(info.root.CFrame.LookVector) * 1.2
	local hurry = info.dist > 14 or info.moving > 3
	local spd = SNEAK_SPEED
	if hurry then
		spd = info.moving > 3 and math.clamp(info.moving + 5, TROT_SPEED, RUN_SPEED + 4) or TROT_SPEED
	end
	local clipName = hurry and "Run" or "Walk"

	if anim.name ~= clipName then
		playClip(clipName, 1, 0.25)
	end
	moveToward(behind, spd, dt, 3)
	setGaitRate()
	local toP = flatOf(info.root.Position - position)
	neckYawGoal = math.clamp(signedAngle(facing, toP), -0.6, 0.6)
	neckPitchGoal = -0.1
	-- a player standing about gets the full rear-up-and-drop; one walking off gets a running head-down ram
	local charge = info.moving > 3
	if info.dist < (charge and 5.5 or BUTT_RANGE) and info.grounded and math.abs(signedAngle(facing, toP)) < 0.6 then
		startButt(charge)
	end
end

local function updatePretend(dt, info)
	speed = damp(speed, 0, 10, dt)
	if not info or info.dist > PRANK_RANGE + 10 then
		endPrank(8, 15)
		return
	end
	if pretendStyle == "lookAway" then
		local toP = flatOf(info.root.Position - position)
		local a = signedAngle(facing, toP)
		neckYawGoal = a > 0 and -0.9 or 0.9
		chewGoal = 1
	end
	if info.looking then
		staredAt += dt
		backTurned = 0
		if staredAt > GIVE_UP_STARE then
			-- caught for good: forget the prank for now and get on with grazing
			endPrank(6, 12)
			action = "graze"
			actionLeft = rng:NextNumber(3, 7)
			playClip("Eat", 1, 0.4)
		end
	else
		backTurned += dt
		if backTurned > rng:NextNumber(0.4, 1.2) then
			backTurned = 0
			setState("stalk")
			playClip("Walk", 1, 0.25)
		end
	end
end

local function updateButt(dt, info)
	local t = anim.t
	local character = info and info.character
	if charging and (buttHit or t >= 1.25) and anim.speed < 1 then
		anim.speed = 1
	end
	if charging and info and t < 1.25 and not buttHit then
		-- running ram: keeps running at the player, head down, until the horns connect
		facing = turnToward(facing, flatOf(info.root.Position - position), 6 * dt)
		if info.dist > 2.6 then
			moveFlat(facing, math.min(info.dist - 2.6, (math.max(info.moving, 0) + 10) * dt))
		end
	elseif info and t < 0.85 then

		-- lines up on the player through the crouch and the rear-up
		facing = turnToward(facing, flatOf(info.root.Position - position), (t < 0.5 and 4 or 2) * dt)
	end
	if charging then
		-- no lunge or recovery shuffle for the running version
	elseif t >= 0.85 and t < 1.12 then
		if info then

			facing = turnToward(facing, flatOf(info.root.Position - position), 3 * dt)
		end
		-- the drop: throws its weight forward into the hit
		if lungeLeft == 0 and info then
			-- aim at where the player will be when the head lands (they may be walking off)
			lungeLeft = math.clamp(info.dist - 3.7 - math.min(info.approach, 0) * 0.3, 0.3, 4.5)
		end
		local step = math.min(lungeLeft, (lungeLeft / 0.27 + 2) * dt)
		if step > 0 and moveFlat(facing, step) then
			lungeLeft -= step
		end
		lungeLeft = math.max(lungeLeft, 1e-4)
	elseif t >= 1.12 and t < 2.1 then
		-- the clip pulls the body back while the legs catch up; keep the body where it landed
		local step = math.min(recoverLeft, 1.55 * dt)
		if step > 0 and moveFlat(facing, step) then
			recoverLeft -= step
		end
	end
	if not buttHit and character and t > 0.88 and t < 1.3 then
		local head = allBones.Head_M
		if head then
			local hornPoint = head.TransformedWorldCFrame.Position + facing * 0.5
			if distToCharacter(character, hornPoint) < HORN_REACH then
				buttHit = true
				snd.play("butt")
				if buttRemote then
					buttRemote:FireServer(facing)
				end
			end
		end
	end
	if clipDone() then
		if buttHit then
			setState("gloat")
			playClip("Bleat", 1, 0.25, 0)
			snd.later(0.33, "bleat")
		else
			endPrank(10, 20)
		end
	end
end

local function updateGloat(dt, info)
	speed = damp(speed, 0, 8, dt)
	neckPitchGoal = 0.3
	if stateTime < 0.2 then
		return
	end
	if anim.name == "Bleat" and clipDone() then
		-- trots off a little way, pleased with itself
		local target = pickWalkTarget(info and info.root.Position)
		if target then
			moveTarget = target
			playClip("Run", 1, 0.25)
		else
			endPrank(PRANK_COOLDOWN_MIN, PRANK_COOLDOWN_MAX)
		end
	elseif anim.name == "Run" and moveTarget then
		local arrived = moveToward(moveTarget, TROT_SPEED, dt)
		setGaitRate()
		if arrived or stateTime > 6 then
			endPrank(PRANK_COOLDOWN_MIN, PRANK_COOLDOWN_MAX)
		end
	end
end

local function updateShy(dt)
	local arrived = moveToward(moveTarget, RUN_SPEED * 0.75, dt, 4)
	setGaitRate()
	tailUpGoal = 1
	if arrived or stateTime > 4 then
		tailUpGoal = 0
		startLife()
		action = "stand"
		actionLeft = rng:NextNumber(3, 6)
		playClip("Idle", 1, 0.3)
		if fleeFrom then
			facing = flatOf(fleeFrom - position)
		end
	end
end

-- ragdoll from a butt: the server breaks the joints, this client (the owner of the character) does the physics
do
	local ragdollConn = nil
	local function setLimbCollide(character, on)
		for _, part in ipairs(character:GetChildren()) do
			if part:IsA("BasePart") and part.Name ~= "HumanoidRootPart" and part.Name ~= "Torso" and part.Name ~= "UpperTorso" and part.Name ~= "LowerTorso" and part.Name ~= "Head" then
				local isLimb = part.Name:find("Arm") or part.Name:find("Leg") or part.Name:find("Hand") or part.Name:find("Foot")
				if isLimb then
					part.CanCollide = on
				end
			end
		end
	end
	local function getUp()
		if ragdollConn then
			ragdollConn:Disconnect()
			ragdollConn = nil
		end
		local character = localPlayer and localPlayer.Character
		local humanoid = character and character:FindFirstChildOfClass("Humanoid")
		if character then
			setLimbCollide(character, false)
		end
		if humanoid and humanoid.Health > 0 then
			humanoid:ChangeState(Enum.HumanoidStateType.GettingUp)
		end
	end
	if buttRemote and localPlayer then
		buttRemote.OnClientEvent:Connect(function(kind, velocity, duration)
			local character = localPlayer.Character
			local humanoid = character and character:FindFirstChildOfClass("Humanoid")
			local root = character and character:FindFirstChild("HumanoidRootPart")
			if not humanoid or not root then
				return
			end
			if kind == "ragdoll" and typeof(velocity) == "Vector3" then
				humanoid:ChangeState(Enum.HumanoidStateType.Physics)
				for _, part in ipairs(character:GetDescendants()) do
					if part:IsA("BasePart") then
						part.AssemblyLinearVelocity = velocity
					end
				end
				local flat = Vector3.new(velocity.X, 0, velocity.Z)
				if flat.Magnitude > 0.01 then
					root.AssemblyAngularVelocity = flat.Unit:Cross(Vector3.yAxis) * -5
				end
				if ragdollConn then
					ragdollConn:Disconnect()
				end
				local endAt = os.clock() + (typeof(duration) == "number" and duration or 3) + 3
				ragdollConn = RunService.Stepped:Connect(function()
					if not character.Parent or os.clock() > endAt then
						getUp()
						return
					end
					setLimbCollide(character, true)
					if humanoid:GetState() ~= Enum.HumanoidStateType.Physics and humanoid:GetState() ~= Enum.HumanoidStateType.Dead then
						humanoid:ChangeState(Enum.HumanoidStateType.Physics)
					end
				end)
			elseif kind == "getup" then
				getUp()
			end
		end)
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
	if state == "life" and action == "graze" and anim.name == "Eat" then
		snd.nextMunch -= dt
		if snd.nextMunch <= 0 then
			snd.nextMunch = rng:NextNumber(2.5, 5)
			snd.play("munch", 0.9)
		end
	elseif state == "life" and action == "lie" then
		snd.nextCud -= dt
		if snd.nextCud <= 0 then
			snd.nextCud = rng:NextNumber(6, 12)
			snd.play("cud", 0.8)
		end
	end

	neckYawGoal, neckPitchGoal = 0, 0
	chewGoal = 0
	local info = playerInfo()

	-- shot (BowServer sets HitAt / HitBy): it panics and runs off, away from the shooter
	local hitAt = model:GetAttribute("HitAt")
	if hitAt ~= lastHitAt then
		lastHitAt = hitAt
		if typeof(hitAt) == "number" and workspace:GetServerTimeNow() - hitAt < 3 then
			local shooter = Players:GetPlayerByUserId(model:GetAttribute("HitBy") or 0)
			local shooterRoot = shooter and shooter.Character and shooter.Character:FindFirstChild("HumanoidRootPart")
			-- (lying / asleep when hit: knocked back a little first)
			if action == "lie" or action == "lieDown" or anim.name == "Lie" then
				local away = position - (shooterRoot and shooterRoot.Position or (position - facing * 3))
				away = Vector3.new(away.X, 0, away.Z)
				if away.Magnitude > 0.01 then
					position += away.Unit * 0.7
				end
			end
			-- (shot from far off: its home moves to a new place away from the shooter - it runs off and settles there)
			if shooterRoot and Relocate.isFar(position, shooterRoot.Position) then
				local spot = Relocate.pickSpot(position, shooterRoot.Position, Random.new(math.floor(hitAt * 1000) % 2147483647))
				if spot then
					home = spot
				end
			end
			startShy(shooterRoot and shooterRoot.Position or (position - facing * 3), true)
			snd.play("bleat", 1.4) -- (its cry when hurt)
		end
	end

	-- (an arrow landed near it, or one of its kind nearby was shot from far off: it shies away, then lives at the new spot)
	do
		local spookSpot, _, spookFrom = Relocate.claim(model, position)
		if spookSpot then
			home = spookSpot
			startShy(spookFrom, true)
		end
	end

	if state == "life" and info and clock > nextPrank and info.dist < PRANK_RANGE and not info.ragdolled and not info.swimming then
		if not info.looking then
			backTurned += dt
		else
			backTurned = 0
		end
		local busy = action == "lie" or action == "lieDown" or action == "getUp" or action == "bleat"
		if backTurned > 1 and not busy then
			backTurned = 0
			startStalk()
		end
	end

	if state == "life" then
		updateLife(dt, info)
	elseif state == "stalk" then
		updateStalk(dt, info)
	elseif state == "pretend" then
		updatePretend(dt, info)
	elseif state == "butt" then
		updateButt(dt, info)
	elseif state == "gloat" then
		updateGloat(dt, info)
	elseif state == "shy" then
		updateShy(dt)
	end

	-- body follows the ground: pitch from the front and back hooves, roll from the slope under it
	local fwdP = position + facing * 1.6
	local backP = position - facing * 1.6
	local gF = groundAt(fwdP.X, fwdP.Z, position.Y + 0.5)
	local gB = groundAt(backP.X, backP.Z, position.Y + 0.5)
	local g, hit = groundAt(position.X, position.Z, position.Y + 0.5)
	if g then
		position = Vector3.new(position.X, damp(position.Y, g, 14, dt), position.Z)
	end
	local up = Vector3.yAxis
	if hit then
		up = hit.Normal
		if gF and gB then
			local along = (Vector3.new(fwdP.X, gF, fwdP.Z) - Vector3.new(backP.X, gB, backP.Z)).Unit
			local side = along:Cross(up)
			if side.Magnitude > 0.01 then
				up = side.Unit:Cross(along).Unit
			end
		end
		if up.Y < 0.5 then
			up = Vector3.yAxis
		end
	end
	bodyUp = bodyUp:Lerp(up, 1 - math.exp(-6 * dt)).Unit

	neckYaw = damp(neckYaw, neckYawGoal, 3, dt)
	neckPitch = damp(neckPitch, neckPitchGoal, 3, dt)
	chew = damp(chew, chewGoal, 3, dt)
	tailUp = damp(tailUp, tailUpGoal, 4, dt)

	nextTailFlick -= dt
	if nextTailFlick <= 0 then
		nextTailFlick = rng:NextNumber(1.5, 6)
		tailFlick = 1
	end
	tailFlick = math.max(0, tailFlick - dt * 2.5)
	nextEarFlick -= dt
	if nextEarFlick <= 0 then
		nextEarFlick = rng:NextNumber(1, 5)
		earFlick[rng:NextNumber() < 0.5 and "L" or "R"] = 1
	end
	earFlick.L = math.max(0, earFlick.L - dt * 4)
	earFlick.R = math.max(0, earFlick.R - dt * 4)

	local pose = clipPose(dt)
	local function add(name, cf)
		if allBones[name] then
			pose[name] = (pose[name] or CFrame.new()) * cf
		end
	end
	local headFree = state ~= "butt" and anim.name ~= "Eat" and anim.name ~= "StandUp"
	if headFree and (math.abs(neckYaw) > 0.002 or math.abs(neckPitch) > 0.002) then
		for _, entry in ipairs({ { "Neck_M", 0.45 }, { "Neck1_M", 0.35 }, { "Head_M", 0.2 } }) do
			local r = rig[entry[1]]
			if r then
				add(entry[1], CFrame.fromAxisAngle(r.up, neckYaw * entry[2]) * CFrame.fromAxisAngle(r.side, neckPitch * entry[2]))
			end
		end
	end
	if chew > 0.01 and rig.Jaw1_M then
		-- chewing the cud: a sideways grinding jaw, about once a second
		local c = math.sin(clock * 7.5)
		add("Jaw1_M", CFrame.fromAxisAngle(rig.Jaw1_M.up, c * 0.09 * chew) * CFrame.fromAxisAngle(rig.Jaw1_M.side, (0.5 + 0.5 * math.sin(clock * 7.5 + 1)) * 0.06 * chew))
	end
	local wag = math.sin(clock * 22) * tailFlick * 0.5
	for i, name in ipairs({ "Tail0_M", "Tail1_M", "Tail2_M" }) do
		local r = rig[name]
		if r then
			add(name, CFrame.fromAxisAngle(r.up, wag / i) * CFrame.fromAxisAngle(r.side, -tailUp * 0.35 / i))

		end
	end
	for key, sign in pairs({ L = 1, R = -1 }) do
		local r = rig["Ear_" .. key]
		if r and earFlick[key] > 0 then
			add("Ear_" .. key, CFrame.fromAxisAngle(r.fwd, sign * math.sin(earFlick[key] * math.pi) * 0.5))
		end
	end
	for name, bone in pairs(allBones) do
		bone.Transform = pose[name] or CFrame.new()
	end

	local f = facing - bodyUp * facing:Dot(bodyUp)
	f = f.Magnitude > 0.01 and f.Unit or facing
	local right = f:Cross(bodyUp)
	local targetRot = CFrame.fromMatrix(Vector3.zero, right, bodyUp, -f)
	renderRot = renderRot:Lerp(targetRot, 1 - math.exp(-10 * dt))
	renderPos = renderPos:Lerp(position, 1 - math.exp(-20 * dt))
	body.CFrame = (CFrame.new(renderPos) * renderRot * CFrame.new(0, BODY_UP, 0)) + Vector3.yAxis * GroundContact.offset(model)
	if colliderRoot then
		local d = body.CFrame:PointToObjectSpace(colliderRoot.TransformedWorldCFrame.Position) - colliderRootRest
		local top = COLLIDER_TOP + d.Y
		local bottom = math.max(0.15, COLLIDER_BOTTOM + d.Y * 0.5)
		local h = math.max(0.8, top - bottom)
		if math.abs(collider.Size.Y - h) > 0.03 then
			collider.Size = Vector3.new(1.3, h, 3.3)
		end
		collider.CFrame = body.CFrame * CFrame.new(d.X, (top + bottom) / 2 - BODY_UP, COLLIDER_Z + d.Z)
	end


	local doing = state .. ":" .. action
	if doing ~= lastDoing then
		lastDoing = doing
		model:SetAttribute("Doing", doing)
	end
end)
