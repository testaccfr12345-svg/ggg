-- (keeps its drawn body on the ground once it keeps still: asleep, lying, sitting, standing - AnimalGroundContact)
local GroundContact = require(game:GetService("ReplicatedStorage"):WaitForChild("AnimalGroundContact"))
-- (leg shot: it limps; an arrow landing near it: it runs off and settles somewhere new - AnimalRelocate)
local Relocate = require(game:GetService("ReplicatedStorage"):WaitForChild("AnimalRelocate"))
local RunService = game:GetService("RunService")
local Players = game:GetService("Players")

local model = script.Parent
local body = model:WaitForChild("Rat")
local terrain = workspace.Terrain

local FOOT_UP = 0.45
local HOME_RANGE = 20
local WALK_SPEED = 2.6
local SCURRY_SPEED = 7
local FLEE_SPEED = 18
local NOTICE_RANGE = 16
local FLEE_RANGE = 7
local WALK_AT_RANGE = 10
local RUN_AT_RANGE = 16
local CROUCH_SPEED = 9
local CROUCH_NOTICE_RANGE = 7
local CROUCH_FLEE_RANGE = 3.5
local HIDE_TIME_MIN, HIDE_TIME_MAX = 6, 14
local SAFE_DIST = 18
local ALERT_GIVE_UP = 5
local WARY_TIME = 45
local WARY_SCALE = 1.35

local rng = Random.new()

-- ============================================================================================
-- SOUNDS (2026-11-21, made with ElevenLabs - files in "Sounds/Rat", measured against real rats; ids are the uploaded
-- Roblox audio, "rbxassetid://0" = not uploaded yet: skipped). start / stop = the part of the file that is the sound,
-- vol = loudness (vol * 0.5 is used), rate = played faster / slower. Little chirps and squeaks now and then, sniffing as
-- it forages, a sharp squeak as it freezes on alert, a squeal as it bolts with its feet scurrying, a shrill squeal when
-- hit. One voice at a time: a voice that cuts in stops the old one first.
-- ============================================================================================
local RAT_SOUNDS = {
	chirp = { { id = "rbxassetid://0", start = 0.15, stop = 0.85, vol = 10 }, { id = "rbxassetid://0", start = 0.2, stop = 0.6, vol = 8 }, { id = "rbxassetid://0", start = 0.35, stop = 0.7, vol = 6 } },
	sniff = { { id = "rbxassetid://0", start = 0, stop = 0.85, vol = 6 }, { id = "rbxassetid://0", start = 0, stop = 0.85, vol = 4 } },
	alert = { { id = "rbxassetid://109030934437490", start = 0.05, stop = 0.3, vol = 1.4 }, { id = "rbxassetid://117278497841182", start = 0.05, stop = 0.3, vol = 1.4 } },
	squeal = { { id = "rbxassetid://0", start = 0.05, stop = 0.8, vol = 1.75 }, { id = "rbxassetid://118552801553884", start = 0.05, stop = 0.85, vol = 2.5 } },
	scurry = { { id = "rbxassetid://0", start = 0, stop = 1.3, vol = 4.5 }, { id = "rbxassetid://0", start = 0.05, stop = 1.25, vol = 10 } },
	hurt = { { id = "rbxassetid://81737740995258", start = 0.1, stop = 0.85, vol = 2 }, { id = "rbxassetid://127386161285275", start = 0, stop = 0.65, vol = 3 }, { id = "rbxassetid://87990451053896", start = 0.05, stop = 0.9, vol = 2 } },
}
-- how far each carries (studs): a small animal - close
local RAT_SOUND_RANGE = { chirp = 28, sniff = 14, alert = 35, squeal = 45, scurry = 28, hurt = 50 }
-- the voice: one at a time (hurt > squeal > alert > chirp > sniff); the scurrying feet go alongside
local RAT_VOICE = { hurt = 5, squeal = 4, alert = 3, chirp = 2, sniff = 1 }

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
	local folder = model:WaitForChild("RatClips", 10)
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
local hasClips = clips.Idle1 ~= nil and clips.Walk ~= nil and clips.Run ~= nil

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

local anim = { name = "Idle1", t = 0, speed = 1, prevName = nil, prevT = 0, prevSpeed = 1, fade = 1, fadeTime = 0.3 }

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
	local hit = workspace:Raycast(Vector3.new(x, fromY + 1.5, z), Vector3.new(0, -5, 0), solidParams)
	if hit then
		return hit.Position.Y, hit
	end
	return nil, nil
end

local function standable(x, z, fromY)
	local g, hit = groundAt(x, z, fromY)
	if not g or hit.Normal.Y < 0.6 or math.abs(g - fromY) > 1.2 then
		return false
	end
	if isWater(Vector3.new(x, g + 0.3, z)) or isWater(Vector3.new(x, g + 1.6, z)) then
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
	local origin = p + Vector3.new(0, 0.35, 0)
	for _, d in ipairs(COVER_DIRS) do
		local hit = workspace:Raycast(origin, d * 2.5, solidParams)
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
local action = "sniff"
local actionLeft = rng:NextNumber(1, 3)
local moveTarget = nil
local moveSpeed = WALK_SPEED
local neckPitch, neckGoal = 0, 0
local headYaw, headYawGoal = 0, 0
local tailSwish = 0
local threatRoot = nil
local fleeTarget = nil
local zigIn = 0
local zigSide = 1
local waryUntil = -1000
local lastDoing = nil
local renderPos = position
local alertTime = 0

local renderRot = body.CFrame.Rotation

local function setState(newState, duration)
	state = newState
	stateTime = 0
	stateLeft = duration or 0
end

-- ---- sounds: a few ready Sound objects on the rat (loaded at the start, reused - they play on the exact frame)
local snd = { pool = {}, voice = { untilT = 0 }, hitSeen = model:GetAttribute("AttackUntil"), lastState = state, lastAction = action, nextChirp = rng:NextNumber(4, 12), nextSniff = rng:NextNumber(1, 4), nextScurry = 0 }
do
	local preload = {}
	for kind, list in pairs(RAT_SOUNDS) do
		snd.pool[kind] = {}
		local range = RAT_SOUND_RANGE[kind] or 30
		for _, e in ipairs(list) do
			if e.id and e.id ~= "rbxassetid://0" then
				local att = Instance.new("Attachment")
				att.Name = "Sound_" .. kind
				att.Parent = body
				local so = Instance.new("Sound")
				so.SoundId = e.id
				so.RollOffMode = Enum.RollOffMode.LinearSquare
				so.RollOffMinDistance = math.min(8, range * 0.25)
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
	local where = body.Position + facing * 0.3
	local cam = workspace.CurrentCamera
	if cam and (cam.CFrame.Position - where).Magnitude > (RAT_SOUND_RANGE[kind] or 30) then
		return
	end
	local prio = RAT_VOICE[kind]
	local v = snd.voice
	-- (cutting in over its own voice: the old one is gone in 0.06 s and the new one starts right after it)
	local wait = 0
	if prio and clock < v.untilT + 0.1 then
		if v.snd and prio > (RAT_VOICE[v.kind] or 0) then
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
	so.PlaybackSpeed = (e.rate or 1) * rng:NextNumber(0.93, 1.07)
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
-- once a frame: the squeal when hit; a squeak freezing on alert; a squeal bolting with the feet scurrying while it runs;
-- sniffing as it forages; a chirp now and then when calm
function snd.update(level)
	local hb = model:GetAttribute("AttackUntil")
	if hb ~= snd.hitSeen then
		if typeof(hb) == "number" and (typeof(snd.hitSeen) ~= "number" or hb > snd.hitSeen) then
			snd.play("hurt")
		end
		snd.hitSeen = hb
	end
	if state ~= snd.lastState then
		if state == "flee" then
			-- (it dashes from cover to cover: a squeal now and then, not on every dash)
			if clock >= (snd.squealUntil or 0) then
				snd.squealUntil = clock + 3
				snd.play("squeal")
			end
			snd.nextScurry = 0
		end
		snd.lastState = state
	end
	if action ~= snd.lastAction then
		if action == "alert" then
			snd.play("alert")
		end
		snd.lastAction = action
	end
	if state == "flee" and clock >= snd.nextScurry then
		snd.nextScurry = clock + rng:NextNumber(0.9, 1.2)
		snd.play("scurry")
	end
	if state == "forage" and level == 0 then
		if action == "sniff" and clock >= snd.nextSniff then
			snd.nextSniff = clock + rng:NextNumber(3, 7)
			snd.play("sniff")
		end
		if clock >= snd.nextChirp then
			snd.nextChirp = clock + rng:NextNumber(10, 25)
			snd.play("chirp")
		end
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
		if root and humanoid and humanoid.Health > 0 and math.abs(root.Position.Y - position.Y) < 20 then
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

local function threatLevel(threat)
	if not threat then
		return 0
	end
	local wary = clock < waryUntil and WARY_SCALE or 1
	if threat.crouch then
		if threat.dist < CROUCH_FLEE_RANGE * wary then
			return 2
		end
		return threat.dist < CROUCH_NOTICE_RANGE * wary and 1 or 0
	end
	if threat.dist < FLEE_RANGE * wary then
		return 2
	end
	if threat.approach > 18 and threat.dist < RUN_AT_RANGE * wary then
		return 2
	end
	if threat.approach > 5 and threat.dist < WALK_AT_RANGE * wary then
		return 2
	end
	if threat.moving > 19 and threat.dist < RUN_AT_RANGE * 0.8 * wary then
		return 2
	end
	return threat.dist < NOTICE_RANGE * wary and 1 or 0
end

local function moveFlat(dir, dist)
	dist *= Relocate.limpFactor(model) -- (a leg shot: it limps - slower)
	if dist <= 1e-4 then
		return true
	end
	local wall = workspace:Raycast(position + Vector3.new(0, 0.3, 0), dir * (dist + 0.9), solidParams)
	if wall and wall.Normal.Y < 0.6 then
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
	for k = 1, math.max(1, math.floor(len / 1.2)) do
		local p = position + dir * (k * 1.2)
		local ok, g = standable(p.X, p.Z, y)
		if not ok then
			return false
		end
		y = g
	end
	local wall = workspace:Raycast(position + Vector3.new(0, 0.3, 0), dir * (len + 0.9), solidParams)
	return not (wall and wall.Normal.Y < 0.6)
end

local function pickForageTarget()
	local best, bestScore = nil, -math.huge
	for _ = 1, 8 do
		local d
		if flatDist(position, home) > HOME_RANGE * 0.7 then
			d = rotateFlat(flatOf(home - position), rng:NextNumber(-0.8, 0.8))
		else
			d = rotateFlat(facing, rng:NextNumber(-1.8, 1.8))
		end
		local len = rng:NextNumber(1.5, 6.5)
		if pathClear(d, len) then
			local p = position + d * len
			local score = coverScore(p) * 0.6 + rng:NextNumber(0, 1.2) - math.max(0, flatDist(p, home) - HOME_RANGE) * 0.3
			if score > bestScore then
				best, bestScore = p, score
			end
		end
	end
	return best
end

local function pickAction()
	local r = rng:NextNumber()
	if r < 0.58 then
		local target = pickForageTarget()
		if target then
			action = "move"
			moveTarget = target
			local scurry = rng:NextNumber() < 0.6
			moveSpeed = scurry and SCURRY_SPEED or WALK_SPEED
			actionLeft = 4
			playClip(scurry and "Run" or "Walk", scurry and 1.6 or 1.1, 0.12)
			return
		end
	end
	if r < 0.78 then
		action = "sniff"
		actionLeft = rng:NextNumber(1, 3)
		playClip("Idle1", rng:NextNumber(0.8, 1.2), 0.2)
	elseif r < 0.87 and clips.Idle then
		action = "rear"
		actionLeft = clips.Idle.length / 1.15
		playClip("Idle", 1.15, 0.25, 0)
	elseif r < 0.95 then
		action = "groom"

		actionLeft = rng:NextNumber(2, 4)
		playClip("Idle1", 0.5, 0.3)
	else
		action = "freeze"
		actionLeft = rng:NextNumber(0.8, 2)
		playClip("Idle1", 0, 0.15)
	end
end

local function startForage()
	setState("forage")
	action = "sniff"
	actionLeft = rng:NextNumber(0.5, 1.5)
	playClip("Idle1", 1, 0.3)
end

local function pickFleeTarget(threatPos)
	local away = flatOf(position - threatPos)
	local best, bestScore = nil, -math.huge
	for _, deg in ipairs({ 0, 30, -30, 60, -60, 90, -90, 130, -130 }) do
		local d = rotateFlat(away, math.rad(deg))
		for _, len in ipairs({ 12, 8, 5 }) do
			if pathClear(d, len) then
				local p = position + d * len
				local score = coverScore(p) * 1.5 + d:Dot(away) * 3 + len * 0.1 - math.max(0, flatDist(p, home) - HOME_RANGE * 1.5) * 0.2
				if score > bestScore then
					best, bestScore = p, score
				end
				break
			end
		end
	end
	return best
end

local function startFlee(threatRoot_)
	threatRoot = threatRoot_
	fleeTarget = pickFleeTarget(threatRoot_.Position)
	zigIn = rng:NextNumber(0.15, 0.3)
	zigSide = rng:NextNumber() < 0.5 and -1 or 1
	waryUntil = clock + WARY_TIME
	setState("flee")
	playClip("Run", 2.6, 0.08)
end

body.CanCollide = false
body.CanTouch = false
body.CanQuery = false
startForage()

local function updateForage(dt, threat, level)
	if level == 1 then
		speed = damp(speed, 0, 12, dt)
		alertTime += dt
		if alertTime > ALERT_GIVE_UP then
			alertTime = 0
			startFlee(threat.root)
			return
		end
		if action ~= "alert" then
			action = "alert"
			if clips.Idle then
				playClip("Idle", 0.9, 0.2, 0.9)
			end
		end
		if anim.name == "Idle" and anim.t > 2.6 then
			anim.speed = 0
		end
		facing = turnToward(facing, flatOf(threat.root.Position - position), 3 * dt)
		neckGoal = 0.1
		actionLeft = 0.5
		return
	elseif action == "alert" then
		alertTime = 0
		action = "freeze"
		actionLeft = rng:NextNumber(0.5, 1.5)
		playClip("Idle1", 0, 0.3)
	end
	actionLeft -= dt
	if action == "move" and moveTarget then
		local to = Vector3.new(moveTarget.X - position.X, 0, moveTarget.Z - position.Z)
		if to.Magnitude < 0.15 then
			actionLeft = 0
		else
			facing = turnToward(facing, to.Unit, 9 * dt)
			speed = damp(speed, moveSpeed, 12, dt)
			local stepLen = math.min(speed * dt, to.Magnitude)
			if math.abs(signedAngle(facing, to.Unit)) > 0.8 then
				stepLen *= 0.3
			end
			if not moveFlat(facing, stepLen) then
				actionLeft = 0
			end
		end
		if hasClips and anim.name == "Walk" then
			anim.speed = math.clamp(speed / WALK_SPEED, 0.4, 1.4)
		elseif hasClips and anim.name == "Run" then
			anim.speed = math.clamp(speed / 4.5, 0.5, 2.2)
		end
		tailSwish = 1
	else
		speed = damp(speed, 0, 14, dt)
		if action == "sniff" then
			headYawGoal = math.sin(clock * 1.6) * 0.35
			neckGoal = -0.15
		elseif action == "groom" then
			neckGoal = -0.35 + math.sin(clock * 11) * 0.08
			headYawGoal = math.sin(clock * 3) * 0.25
		elseif action == "freeze" then
			neckGoal = 0.05
		end
	end
	if actionLeft <= 0 then
		pickAction()
	end
end

local function updateFlee(dt)
	local threatPos = threatRoot and threatRoot.Parent and threatRoot.Position or (position - facing * 10)
	if not fleeTarget then
		fleeTarget = pickFleeTarget(threatPos)
	end
	local goal = fleeTarget or (position + flatOf(position - threatPos) * 5)
	local to = Vector3.new(goal.X - position.X, 0, goal.Z - position.Z)
	zigIn -= dt
	local dir = to.Magnitude > 0.05 and to.Unit or facing
	if zigIn <= 0 then
		zigIn = rng:NextNumber(0.25, 0.5)
		zigSide = -zigSide
	end
	dir = rotateFlat(dir, zigSide * 0.25)
	facing = turnToward(facing, dir, 14 * dt)
	speed = damp(speed, FLEE_SPEED, 14, dt)
	if not moveFlat(facing, speed * dt) then
		fleeTarget = pickFleeTarget(threatPos)
		facing = turnToward(facing, fleeTarget and flatOf(fleeTarget - position) or rotateFlat(facing, 1.2), 1)
		speed *= 0.5
	end
	if hasClips then
		anim.speed = math.clamp(speed / 6, 1, 3.2)
	end
	tailSwish = 1
	local far = flatDist(position, threatPos)
	if far >= SAFE_DIST and stateTime > 1.2 then
		speed = 0
		setState("hide", rng:NextNumber(HIDE_TIME_MIN, HIDE_TIME_MAX))
		playClip("Idle1", 0, 0.15)
	elseif to.Magnitude < 0.8 then
		fleeTarget = pickFleeTarget(threatPos)
	end
end

local function updateHide(dt, threat, level)
	speed = damp(speed, 0, 14, dt)
	neckGoal = 0
	if threat and threat.dist < 22 then
		local toT = flatOf(threat.root.Position - position)
		headYawGoal = math.clamp(signedAngle(facing, toT) * 0.6, -0.7, 0.7)
		stateLeft = math.max(stateLeft, 2)
	end
	if stateTime > 2.5 and anim.name == "Idle1" and anim.speed == 0 then
		anim.speed = 0.6
	end
	stateLeft -= dt
	if stateLeft <= 0 then
		startForage()
	end
end

RunService.PreRender:Connect(function(dt)
	dt = math.min(dt, 0.1)
	clock += dt
	stateTime += dt
	refreshFilter(dt)

	neckGoal, headYawGoal = 0, 0
	tailSwish = 0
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
		elseif level >= 2 and not (state == "hide" and stateTime < 0.6) then
			startFlee(threat.root)

		end
	end

	if state == "flee" then
		updateFlee(dt)
	elseif state == "hide" then
		updateHide(dt, threat, level)
	else
		updateForage(dt, threat, level)
	end

	local g, hit = groundAt(position.X, position.Z, position.Y + 0.3)
	if g then
		position = Vector3.new(position.X, damp(position.Y, g, 18, dt), position.Z)
		groundNormal = groundNormal:Lerp(hit.Normal, math.min(1, dt * 8)).Unit
	end

	neckPitch = damp(neckPitch, neckGoal, 7, dt)
	headYaw = damp(headYaw, headYawGoal, 6, dt)

	local pose = clipPose(dt)
	local function add(name, cf)
		if allBones[name] then
			pose[name] = (pose[name] or CFrame.new()) * cf
		end
	end
	if math.abs(neckPitch) > 0.002 or math.abs(headYaw) > 0.002 then
		for _, entry in ipairs({ { "Spine2_M", 0.4 }, { "Head_M", 0.6 } }) do
			local r = rig[entry[1]]
			if r then
				add(entry[1], CFrame.fromAxisAngle(r.up, headYaw * entry[2]) * CFrame.fromAxisAngle(r.side, neckPitch * entry[2]))
			end
		end
	end
	local sway = math.sin(clock * (tailSwish > 0 and 9 or 1.3)) * (tailSwish > 0 and 0.12 or 0.06)
	for i, name in ipairs({ "Tail1_M", "Tail2_M", "Tail3_M", "Tail4_M", "Tail5_M", "Tail6_M" }) do
		local r = rig[name]
		if r then
			add(name, CFrame.fromAxisAngle(r.up, sway * (i / 6)))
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
	renderRot = renderRot:Lerp(targetRot, 1 - math.exp(-16 * dt))
	renderPos = renderPos:Lerp(position, 1 - math.exp(-30 * dt))
	body.CFrame = (CFrame.new(renderPos) * renderRot * CFrame.new(0, FOOT_UP, 0)) + Vector3.yAxis * GroundContact.offset(model)

	snd.update(level)
	local doing = state .. ":" .. action
	if doing ~= lastDoing then
		lastDoing = doing
		model:SetAttribute("Doing", doing)
	end
end)
