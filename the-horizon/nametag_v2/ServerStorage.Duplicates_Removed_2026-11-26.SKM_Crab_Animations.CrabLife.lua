-- (keeps its drawn body on the ground once it keeps still: asleep, lying, sitting, standing - AnimalGroundContact)
local GroundContact = require(game:GetService("ReplicatedStorage"):WaitForChild("AnimalGroundContact"))
-- (leg shot: it limps; an arrow landing near it: it runs off and settles somewhere new - AnimalRelocate)
local Relocate = require(game:GetService("ReplicatedStorage"):WaitForChild("AnimalRelocate"))
local RunService = game:GetService("RunService")
local Players = game:GetService("Players")

local model = script.Parent
local body = model:WaitForChild("Crab")
local terrain = workspace.Terrain

local FOOT_UP = 0.48
local HOME_RANGE = 14
local WALK_SPEED = 2.2
local DASH_SPEED = 5
local FLEE_SPEED = 9
local NOTICE_RANGE = 12
local FREEZE_RANGE = 8
local FLEE_RANGE = 4.5
local WALK_AT_RANGE = 7
local RUN_AT_RANGE = 12
local CROUCH_SPEED = 9
local CROUCH_NOTICE_RANGE = 5
local CROUCH_FLEE_RANGE = 2.5
local CORNER_RANGE = 3
local PINCH_REACH = 0.5
local SAFE_DIST = 14
local BURY_TIME_MIN, BURY_TIME_MAX = 8, 18
local SHORE_TRIP_CHANCE = 0.35
local SHORE_RANGE = 45

local rng = Random.new()

-- ============================================================================================
-- SOUNDS (2026-11-21, made with ElevenLabs - files in "Sounds/Crab", measured against a real crab claw: very short
-- (under 60 ms) bright clicks at ~4-6 kHz; ids are the uploaded Roblox audio, "rbxassetid://0" = not uploaded yet:
-- skipped). start / stop = the part of the file that is the sound, vol = loudness (vol * 0.5 is used), rate = played
-- faster / slower. Crabs have no voice: the claws clacking as it raises them at someone (and now and then while it
-- holds them up), a claw snapping shut on each strike, a louder snap when the pinch lands, the shell knock and legs
-- scrabbling when hit, the legs scuttling as it runs. The clacking and the hurt sound never play together (one cuts in
-- cleanly over the other).
-- ============================================================================================
local CRAB_SOUNDS = {
	clack = { { id = "rbxassetid://0", start = 0.34, stop = 1.58, vol = 6 }, { id = "rbxassetid://0", start = 0.4, stop = 1.12, vol = 9 }, { id = "rbxassetid://0", start = 0.26, stop = 1.36, vol = 20 } },
	snap = { { id = "rbxassetid://95417881040899", start = 0.04, stop = 0.22, vol = 5 }, { id = "rbxassetid://123246716532612", start = 0.1, stop = 0.24, vol = 4 }, { id = "rbxassetid://114460969600155", start = 0, stop = 0.12, vol = 3.4 } },
	hurt = { { id = "rbxassetid://85932703647122", start = 0.06, stop = 0.36, vol = 2.6 }, { id = "rbxassetid://92282234655171", start = 0, stop = 0.45, vol = 2.9 }, { id = "rbxassetid://107859236548052", start = 0, stop = 0.55, vol = 6 } },
	scuttle = {},
}
-- how far each carries (studs): a small animal - close
local CRAB_SOUND_RANGE = { clack = 40, snap = 40, hurt = 50, scuttle = 26 }
-- one at a time: hurt > clack; the snaps and the legs go alongside
local CRAB_VOICE = { hurt = 2, clack = 1 }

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

local function chainTip(name)
	local b = allBones[name]
	while b do
		local nxt
		for _, ch in ipairs(b:GetChildren()) do
			if ch:IsA("Bone") then
				nxt = ch
			end
		end
		if not nxt then
			break
		end
		b = nxt
	end
	return b
end
local clawTips = { chainTip("joint1_R"), chainTip("joint1_L") }

local clips = {}
do
	local folder = model:WaitForChild("CrabClips", 10)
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
	local hit = workspace:Raycast(Vector3.new(x, fromY + 1.2, z), Vector3.new(0, -4, 0), solidParams)
	if hit then
		return hit.Position.Y, hit
	end
	return nil, nil
end

local function standable(x, z, fromY)
	local g, hit = groundAt(x, z, fromY)
	if not g or hit.Normal.Y < 0.55 or math.abs(g - fromY) > 1 then
		return false
	end
	if isWater(Vector3.new(x, g + 0.3, z)) or isWater(Vector3.new(x, g + 1.4, z)) then
		return false
	end
	return true, g, hit
end

local COVER_DIRS = {}
for i = 0, 7 do
	local a = i * math.pi / 4
	table.insert(COVER_DIRS, Vector3.new(math.cos(a), 0, math.sin(a)))
end

local function coverScore(p)
	local n = 0
	local origin = p + Vector3.new(0, 0.3, 0)
	for _, d in ipairs(COVER_DIRS) do
		local hit = workspace:Raycast(origin, d * 2, solidParams)
		if hit and hit.Normal.Y < 0.6 then
			n += 1
		end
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
local speed = 0
local state = "forage"
local stateTime = 0
local stateLeft = 0
local clock = 0
local action = "feed"
local actionLeft = rng:NextNumber(1, 3)
local moveDir = nil
local moveLeft = 0
local moveSpeed = WALK_SPEED
local threatRoot = nil
local fleeDir = nil
local fleeTime = 0
local lower, lowerGoal = 0, 0
local pinched = false
local shoreSpot = nil
local nextShore = rng:NextNumber(40, 90)
local waryUntil = -1000
local lastDoing = nil
local renderPos = position
local renderRot = body.CFrame.Rotation
local pinchRemote = model:FindFirstChild("Pinch")
local escapeTried = false
local defendPause = 0
local holdTime = 0
local noEscapeUntil = -1

local holdLimit = 2.5
local lunging = false
local holding = false



local function setState(newState, duration)
	state = newState
	stateTime = 0
	stateLeft = duration or 0
end

-- ---- sounds: a few ready Sound objects on the crab (loaded at the start, reused - they play on the exact frame)
local snd = { pool = {}, voice = { untilT = 0 }, hitSeen = model:GetAttribute("AttackUntil"), lastState = state, attackT = 0, nextClack = 0, nextScuttle = 0 }
do
	local preload = {}
	for kind, list in pairs(CRAB_SOUNDS) do
		snd.pool[kind] = {}
		local range = CRAB_SOUND_RANGE[kind] or 30
		for _, e in ipairs(list) do
			if e.id and e.id ~= "rbxassetid://0" then
				local att = Instance.new("Attachment")
				att.Name = "Sound_" .. kind
				att.Parent = body
				local so = Instance.new("Sound")
				so.SoundId = e.id
				so.RollOffMode = Enum.RollOffMode.LinearSquare
				so.RollOffMinDistance = math.min(6, range * 0.25)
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
	local where = body.Position + facing * 0.4
	local cam = workspace.CurrentCamera
	if cam and (cam.CFrame.Position - where).Magnitude > (CRAB_SOUND_RANGE[kind] or 30) then
		return
	end
	local prio = CRAB_VOICE[kind]
	local v = snd.voice
	-- (cutting in: the old one is gone in 0.06 s and the new one starts right after it)
	local wait = 0
	if prio and clock < v.untilT + 0.1 then
		if v.snd and prio > (CRAB_VOICE[v.kind] or 0) then
			local old, oldP = v.snd, v.p
			if oldP then
				oldP.token = (oldP.token or 0) + 1
				oldP.busyUntil = clock
			end
			game:GetService("TweenService"):Create(old, TweenInfo.new(0.06, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Volume = 0 }):Play()
			task.delay(0.06, function()
				if not oldP or oldP.busyUntil <= clock then
					old:Stop()
				end
			end)
			wait = 0.06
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
	so.PlaybackSpeed = (e.rate or 1) * rng:NextNumber(0.92, 1.08)
	local length = ((e.stop or 1) - (e.start or 0)) / so.PlaybackSpeed
	p.busyUntil = clock + wait + length
	p.token = (p.token or 0) + 1
	local token = p.token
	so.TimePosition = e.start or 0
	if wait > 0 then
		local volume = so.Volume
		so.Volume = 0
		task.delay(wait, function()
			if p.token == token then
				so.Volume = volume
				so.TimePosition = e.start or 0
				so:Play()
			end
		end)
	else
		so:Play()
	end
	if prio then
		v.snd, v.p, v.kind, v.untilT = so, p, kind, clock + wait + length
	end
	-- (a short fade at the end of the sound - no hard cut)
	local fadeT = math.min(0.3, length * 0.3)
	task.delay(wait + length - fadeT, function()
		if p.token == token then
			game:GetService("TweenService"):Create(so, TweenInfo.new(fadeT, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { Volume = 0 }):Play()
		end
	end)
	task.delay(wait + length, function()
		if p.token == token then
			so:Stop()
		end
	end)
end
-- once a frame: the knock when hit; clacking raising the claws at someone (and now and then holding them up); a snap as
-- the claw shuts on each strike; the legs scuttling while it runs
function snd.update()
	local hb = model:GetAttribute("AttackUntil")
	if hb ~= snd.hitSeen then
		if typeof(hb) == "number" and (typeof(snd.hitSeen) ~= "number" or hb > snd.hitSeen) then
			snd.play("hurt")
		end
		snd.hitSeen = hb
	end
	if state ~= snd.lastState then
		if state == "defend" and clock >= snd.nextClack then
			snd.nextClack = clock + rng:NextNumber(1.5, 3)
			snd.play("clack")
		elseif state == "flee" then
			snd.nextScuttle = 0
		end
		snd.lastState = state
	end
	if state == "defend" and holding and clock >= snd.nextClack then
		snd.nextClack = clock + rng:NextNumber(1.8, 3.2)
		snd.play("clack", 0.8)
	end
	-- (the claw shuts at ~0.8 s into the strike - a snap, unless the pinch already landed with its own)
	local t = anim.name == "Attack" and anim.t or 0
	if t >= 0.8 and snd.attackT < 0.8 and anim.name == "Attack" and not pinched then
		snd.play("snap")
	end
	snd.attackT = t
	if state == "flee" and clock >= snd.nextScuttle then
		snd.nextScuttle = clock + rng:NextNumber(0.45, 0.6)
		snd.play("scuttle")
	end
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
		if root and humanoid and humanoid.Health > 0 and math.abs(root.Position.Y - position.Y) < 15 then
			local toMe = Vector3.new(position.X - root.Position.X, 0, position.Z - root.Position.Z)
			local d = toMe.Magnitude
			local vel = root.AssemblyLinearVelocity
			local flatVel = Vector3.new(vel.X, 0, vel.Z)
			local info = {
				player = player,
				root = root,
				character = character,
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

local function threatLevel(threat)
	if not threat then
		return 0
	end
	local wary = clock < waryUntil and 1.3 or 1
	if threat.crouch then
		if threat.dist < CROUCH_FLEE_RANGE * wary then
			return 3
		end
		return threat.dist < CROUCH_NOTICE_RANGE * wary and 1 or 0
	end
	if threat.dist < FLEE_RANGE * wary or (threat.approach > 5 and threat.dist < WALK_AT_RANGE * wary) or (threat.approach > 16 and threat.dist < RUN_AT_RANGE * wary) then
		return 3
	end
	if threat.dist < FREEZE_RANGE * wary then
		return 2
	end
	return threat.dist < NOTICE_RANGE * wary and 1 or 0
end

local function sideOf(dir)
	-- crabs move sideways: pick the body facing perpendicular to dir that is closest to the current facing
	local a = rotateFlat(dir, math.pi / 2)
	local b = rotateFlat(dir, -math.pi / 2)
	return facing:Dot(a) >= facing:Dot(b) and a or b
end

local function moveFlat(dir, dist)
	dist *= Relocate.limpFactor(model) -- (a leg shot: it limps - slower)
	if dist <= 1e-4 then
		return true
	end
	local wall = workspace:Raycast(position + Vector3.new(0, 0.25, 0), dir * (dist + 0.7), solidParams)
	if wall and wall.Normal.Y < 0.55 then
		return false
	end
	local nextP = position + dir * dist
	local ok, g, hit = standable(nextP.X, nextP.Z, position.Y)
	if not ok then
		return false
	end
	position = Vector3.new(nextP.X, g, nextP.Z)
	groundNormal = groundNormal:Lerp(hit.Normal, 0.3).Unit
	return true
end

local function pathClear(dir, len)
	local y = position.Y
	for k = 1, math.max(1, math.floor(len / 1)) do
		local p = position + dir * k
		local ok, g = standable(p.X, p.Z, y)
		if not ok then
			return false
		end
		y = g
	end
	local wall = workspace:Raycast(position + Vector3.new(0, 0.25, 0), dir * (len + 0.7), solidParams)
	return not (wall and wall.Normal.Y < 0.55)
end

local function findShoreSpot()
	local best, bestD = nil, math.huge
	for a = 0, 23 do
		local dir = Vector3.new(math.cos(a * math.pi / 12), 0, math.sin(a * math.pi / 12))
		local lastDry = nil
		local y = home.Y
		for r = 2, SHORE_RANGE, 2 do
			local p = home + dir * r
			local hit = workspace:Raycast(Vector3.new(p.X, y + 4, p.Z), Vector3.new(0, -9, 0), solidParams)
			if not hit or hit.Normal.Y < 0.55 or math.abs(hit.Position.Y - y) > 2.5 then
				break
			end
			local g = hit.Position.Y
			y = g

			if isWater(Vector3.new(p.X, g + 0.3, p.Z)) or isWater(Vector3.new(p.X, g + 1.4, p.Z)) then
				if lastDry and r < bestD then
					best, bestD = lastDry, r
				end
				break
			end
			lastDry = Vector3.new(p.X, g, p.Z)
		end
	end
	return best
end

local function startForage()
	setState("forage")
	action = "feed"
	actionLeft = rng:NextNumber(1.5, 4)
	moveDir = nil
	lowerGoal = 0
	playClip("Idle", 1, 0.3)
end

local function pickAction()
	local r = rng:NextNumber()
	if r < 0.5 then
		for _ = 1, 8 do
			local d
			if flatDist(position, home) > HOME_RANGE * 0.7 then
				d = rotateFlat(flatOf(home - position), rng:NextNumber(-0.7, 0.7))
			else
				d = rotateFlat(flatOf(facing), rng:NextNumber(-math.pi, math.pi))
			end
			local len = rng:NextNumber(1, 4)
			if pathClear(d, len) then
				local p = position + d * len
				if coverScore(p) >= coverScore(position) or rng:NextNumber() < 0.6 then
					action = "move"
					moveDir = d
					moveLeft = len
					local dash = rng:NextNumber() < 0.3
					moveSpeed = dash and DASH_SPEED or WALK_SPEED
					actionLeft = 6
					playClip(dash and "Run" or "Walk", dash and 1.3 or 1, 0.15)
					return
				end
			end
		end
	end
	if r < 0.82 then
		action = "feed"
		actionLeft = rng:NextNumber(2, 6)
		playClip("Idle", rng:NextNumber(0.9, 1.3), 0.3)
	elseif r < 0.94 then
		action = "rest"
		actionLeft = rng:NextNumber(3, 8)
		playClip("Idle", 0.25, 0.4)
	else
		action = "turn"
		actionLeft = 1.2
		moveDir = rotateFlat(facing, rng:NextNumber(-1.5, 1.5))
		playClip("Walk", 0.7, 0.2)
	end
end

local function startFlee(root)
	threatRoot = root
	local away = flatOf(position - root.Position)
	local best, bestScore = nil, -math.huge
	for _, deg in ipairs({ 0, 30, -30, 60, -60, 90, -90 }) do
		local d = rotateFlat(away, math.rad(deg))
		if pathClear(d, 4) then
			local score = d:Dot(away) * 2 + coverScore(position + d * 4) * 0.5
			if score > bestScore then
				best, bestScore = d, score
			end
		end
	end
	if not best then
		threatRoot = root
		if flatDist(root.Position, position) > CORNER_RANGE + 1.5 then
			noEscapeUntil = clock + 3
			startForage()
			action = "freeze"
			playClip("Idle", 0, 0.15)
			return
		end
		setState("defend")
		pinched = false
		playClip("Attack", 0.9, 0.12, 0)
		return
	end
	fleeDir = best
	fleeTime = 0
	waryUntil = clock + 40
	setState("flee")
	playClip("Run", 2.2, 0.08)
end

local function sendPinch(threat)
	if pinched then
		return
	end
	local character = threat.character
	local best = math.huge
	for _, tip in ipairs(clawTips) do
		if tip then
			local p = tip.TransformedWorldCFrame.Position
			for _, part in ipairs(character:GetChildren()) do
				if part:IsA("BasePart") and part.Name ~= "HumanoidRootPart" then
					local rel = part.CFrame:PointToObjectSpace(p)
					local half = part.Size / 2
					local c = Vector3.new(math.clamp(rel.X, -half.X, half.X), math.clamp(rel.Y, -half.Y, half.Y), math.clamp(rel.Z, -half.Z, half.Z))
					best = math.min(best, (rel - c).Magnitude)
				end
			end
		end
	end
	if best <= PINCH_REACH then
		pinched = true
		snd.play("snap", 1.5)
		if threat.player == localPlayer then
			if not pinchRemote then
				pinchRemote = model:FindFirstChild("Pinch")
			end
			if pinchRemote then
				pinchRemote:FireServer()
			end
		end
	end
end

body.CanCollide = false
body.CanTouch = false
body.CanQuery = false
startForage()

local function updateForage(dt, threat, level)
	if level >= 1 then
		speed = damp(speed, 0, 12, dt)
		if level == 2 then
			if action ~= "freeze" then
				action = "freeze"
				playClip("Idle", 0, 0.15)
			end
			lowerGoal = 0.12
		else
			if action ~= "watch" and action ~= "freeze" then
				action = "watch"
				playClip("Idle", 0.4, 0.25)
			end
			local toT = flatOf(threat.root.Position - position)
			facing = turnToward(facing, toT, 1.5 * dt)
		end
		actionLeft = 1
		return
	elseif action == "freeze" or action == "watch" then
		lowerGoal = 0
		action = "feed"
		actionLeft = rng:NextNumber(1, 2.5)
		playClip("Idle", 1, 0.3)
	end
	actionLeft -= dt
	nextShore -= dt
	if action == "move" or action == "turn" then
		if action == "turn" then
			facing = turnToward(facing, moveDir, 2.5 * dt)
		else
			local side = sideOf(moveDir)
			facing = turnToward(facing, side, 3 * dt)
			speed = damp(speed, moveSpeed, 10, dt)
			local stepLen = math.min(speed * dt, moveLeft)
			if math.abs(facing:Dot(moveDir)) > 0.5 then
				stepLen *= 0.25
			end
			if moveFlat(moveDir, stepLen) then
				moveLeft -= stepLen
			else
				moveLeft = 0
			end
			if moveLeft <= 0.02 then
				actionLeft = 0
			end
			if hasClips and anim.name == "Walk" then
				anim.speed = math.clamp(speed / WALK_SPEED, 0.4, 1.4)
			elseif hasClips and anim.name == "Run" then
				anim.speed = math.clamp(speed / 3.5, 0.6, 2)
			end
		end
	else
		speed = damp(speed, 0, 14, dt)
	end
	if actionLeft <= 0 then
		if nextShore <= 0 then
			nextShore = rng:NextNumber(60, 140)
			if rng:NextNumber() < SHORE_TRIP_CHANCE then
				shoreSpot = findShoreSpot()
				if shoreSpot and flatDist(shoreSpot, position) > 2 then
					setState("toShore", 40)
					playClip("Walk", 1.2, 0.2)
					return
				end
			end
		end
		pickAction()
	end
end

local function updateTravel(dt, goal, onArrive)
	local to = Vector3.new(goal.X - position.X, 0, goal.Z - position.Z)
	if to.Magnitude < 0.6 then
		onArrive()
		return
	end
	local dir = to.Unit
	facing = turnToward(facing, sideOf(dir), 3 * dt)
	speed = damp(speed, WALK_SPEED * 1.2, 8, dt)
	local stepLen = speed * dt
	if math.abs(facing:Dot(dir)) > 0.5 then
		stepLen *= 0.25
	end
	if not moveFlat(dir, math.min(stepLen, to.Magnitude)) then
		local alt = rotateFlat(dir, (rng:NextNumber() < 0.5 and 1 or -1) * 0.9)
		if not moveFlat(alt, stepLen * 0.5) then
			stateLeft = 0
		end
	end
	if hasClips and anim.name == "Walk" then
		anim.speed = math.clamp(speed / WALK_SPEED, 0.4, 1.4)
	end
	stateLeft -= dt
	if stateLeft <= 0 then
		startForage()
	end
end

local function updateFlee(dt, threat)
	fleeTime += dt
	local threatPos = threatRoot and threatRoot.Parent and threatRoot.Position or (position - fleeDir * 10)
	local away = flatOf(position - threatPos)
	if fleeTime > 0.35 and not pathClear(fleeDir, 1.5) then
		local best, bestScore = nil, -math.huge
		for _, deg in ipairs({ 30, -30, 60, -60, 90, -90, 120, -120 }) do
			local d = rotateFlat(away, math.rad(deg))
			if pathClear(d, 2) then
				local score = d:Dot(away)
				if score > bestScore then
					best, bestScore = d, score
				end
			end
		end
		if best then
			fleeDir = best
		elseif flatDist(position, threatPos) < CORNER_RANGE + 2 then
			setState("defend")
			pinched = false
			playClip("Attack", 0.9, 0.12, 0)
			return
		end
	end
	local toThreat = flatOf(threatPos - position)
	local a = rotateFlat(fleeDir, math.pi / 2)
	local b = rotateFlat(fleeDir, -math.pi / 2)
	local face = toThreat:Dot(a) >= toThreat:Dot(b) and a or b
	facing = turnToward(facing, face, 9 * dt)
	speed = damp(speed, FLEE_SPEED, 12, dt)
	local stepLen = speed * dt
	if math.abs(facing:Dot(fleeDir)) > 0.6 then
		stepLen *= 0.4
	end
	moveFlat(fleeDir, stepLen)
	if hasClips then
		anim.speed = math.clamp(speed / 3.5, 1, 3)
	end
	local far = flatDist(position, threatPos)
	if threat and threat.root == threatRoot and far < CORNER_RANGE and fleeTime > 2.5 then
		setState("defend")
		pinched = false
		playClip("Attack", 0.9, 0.12, 0)
		return
	end
	if far > SAFE_DIST or fleeTime > 6 then
		speed = 0
		setState("bury", rng:NextNumber(BURY_TIME_MIN, BURY_TIME_MAX))
		playClip("Idle", 0, 0.2)
	end
end

local function updateDefend(dt, threat)
	speed = damp(speed, 0, 14, dt)
	if threat then
		facing = turnToward(facing, flatOf(threat.root.Position - position), 6 * dt)
	end
	local t = anim.t
	if anim.name == "Attack" then
		if holding and anim.speed ~= 0 then
			holding = false
		end
		if holding then
			holdTime += dt
			if not threat or threat.dist <= 1.9 then
				holding = false
				anim.speed = 0.9
			elseif holdTime > holdLimit then
				holdTime = 0
				holdLimit = rng:NextNumber(2, 3.5)
				if threat.dist < 3.5 then
					holding = false
					lunging = true
					anim.speed = 0.9
				else
					local away = flatOf(position - threat.root.Position)
					local side = rotateFlat(away, rng:NextNumber() < 0.5 and 1.2 or -1.2)
					if pathClear(side, 3) or pathClear(away, 3) then
						holding = false
						startFlee(threat.root)
						return
					end
					if threat.dist > CORNER_RANGE + 1.5 then
						holding = false
						startForage()
						return
					end
				end
			end
		elseif t > 0.6 and t < 0.75 and threat and threat.dist > 1.9 and not lunging then
			holding = true
			anim.speed = 0
		end
		if lunging and threat and t > 0.6 and t < 0.9 then
			local toT = flatOf(threat.root.Position - position)
			if threat.dist > 1.3 then
				moveFlat(toT, math.min(6 * dt, threat.dist - 1.3))
			end
		end
		if t > 0.62 and t < 1.1 and threat and not holding then
			sendPinch(threat)

		end
		if t >= 1.1 then
			lunging = false
		end
		if t >= clips.Attack.length - 0.05 then
			local didPinch = pinched
			pinched = false
			if not threat or threat.dist > CORNER_RANGE + 1.5 then
				if threat and threat.dist < 9 then
					startFlee(threat.root)
				else
					startForage()
				end
			elseif didPinch and not escapeTried then
				escapeTried = true
				startFlee(threat.root)
			else
				escapeTried = false
				defendPause = rng:NextNumber(0.8, 1.6)
				playClip("Attack", 0.9, 0.2, 0.45)
				anim.speed = 0
			end
		end
		if anim.speed == 0 and not holding then
			defendPause -= dt

			if defendPause <= 0 then
				anim.speed = 0.9
			end
		end
	else
		startForage()
	end
end

local function updateBury(dt, threat)
	speed = damp(speed, 0, 14, dt)
	lowerGoal = 0.32
	if threat and threat.dist < 6 then
		stateLeft = math.max(stateLeft, 3)
	end
	if stateTime > 1.5 then
		anim.speed = damp(anim.speed, (threat and threat.dist < 6) and 0 or 1, 3, dt)
	end

	stateLeft -= dt
	if stateLeft <= 0 then
		lowerGoal = 0
		startForage()
	end
end

RunService.PreRender:Connect(function(dt)
	dt = math.min(dt, 0.1)
	clock += dt
	stateTime += dt
	refreshFilter(dt)

	local threat = senseThreat()
	local level = threatLevel(threat)
	local provokedRoot = readProvoked()
	-- (an arrow landed near it, or one of its kind nearby was shot from far off: it runs, then lives at the new spot)
	local spookSpot, _, spookFrom = Relocate.claim(model, position)
	if spookSpot then
		home = spookSpot
		if state ~= "flee" and state ~= "defend" then
			startFlee({ Position = spookFrom, Parent = workspace })
		end
	end

	if state ~= "flee" and state ~= "defend" then
		if provokedRoot then
			startFlee(provokedRoot)
		elseif level >= 3 and not (state == "bury" and threat.dist > 2) and not (clock < noEscapeUntil and threat.dist > CORNER_RANGE + 1.5) then
			startFlee(threat.root)
		end
	end

	if state == "flee" then
		updateFlee(dt, threat)
	elseif state == "defend" then
		updateDefend(dt, threat)
	elseif state == "bury" then
		updateBury(dt, threat)
	elseif state == "toShore" then
		if level >= 1 then
			startForage()
		else
			updateTravel(dt, shoreSpot, function()
				setState("shore", rng:NextNumber(8, 16))
				playClip("Idle", 0.6, 0.3)
			end)
		end
	elseif state == "shore" then
		speed = damp(speed, 0, 12, dt)
		stateLeft -= dt
		if level >= 1 or stateLeft <= 0 then
			setState("toHome", 40)
			playClip("Walk", 1.1, 0.2)
		end
	elseif state == "toHome" then
		updateTravel(dt, home, function()
			startForage()
		end)
	else
		updateForage(dt, threat, level)
	end

	local g, hit = groundAt(position.X, position.Z, position.Y + 0.3)
	if g then
		position = Vector3.new(position.X, damp(position.Y, g, 18, dt), position.Z)
		groundNormal = groundNormal:Lerp(hit.Normal, math.min(1, dt * 8)).Unit
	end
	lower = damp(lower, lowerGoal, 3, dt)

	local pose = clipPose(dt)
	for name, bone in pairs(allBones) do
		bone.Transform = pose[name] or CFrame.new()
	end

	local up = groundNormal.Y > 0.55 and groundNormal.Unit or Vector3.yAxis
	local f = facing - up * facing:Dot(up)
	f = f.Magnitude > 0.01 and f.Unit or facing
	local right = f:Cross(up)
	local targetRot = CFrame.fromMatrix(Vector3.zero, right, up, -f)
	renderRot = renderRot:Lerp(targetRot, 1 - math.exp(-14 * dt))
	renderPos = renderPos:Lerp(position - up * lower, 1 - math.exp(-30 * dt))
	body.CFrame = (CFrame.new(renderPos) * renderRot * CFrame.new(0, FOOT_UP, 0)) + Vector3.yAxis * GroundContact.offset(model)

	snd.update()
	local doing = state .. ":" .. action
	if doing ~= lastDoing then
		lastDoing = doing
		model:SetAttribute("Doing", doing)
	end
end)
