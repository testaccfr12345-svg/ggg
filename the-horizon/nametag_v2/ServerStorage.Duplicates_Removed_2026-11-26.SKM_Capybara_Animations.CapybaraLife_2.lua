-- (keeps its drawn body on the ground once it keeps still: asleep, lying, sitting, standing - AnimalGroundContact)
local GroundContact = require(game:GetService("ReplicatedStorage"):WaitForChild("AnimalGroundContact"))
-- (shot from far away: it runs off and settles somewhere new; a leg shot: it limps - AnimalRelocate)
local Relocate = require(game:GetService("ReplicatedStorage"):WaitForChild("AnimalRelocate"))
local RunService = game:GetService("RunService")
local Players = game:GetService("Players")
local Lighting = game:GetService("Lighting")

local model = script.Parent
local body = model:WaitForChild("SKM_Capybara")

local BODY_UP = 1.15
-- swims low: only the eyes, ears and nostrils stay above the water
local FLOAT_DEPTH = 0.65
local DIVE_DEPTH = 2.2
local SWIM_DEPTH = 1.4
local WALK_SPEED = 1.6
local GRAZE_STEP_SPEED = 0.7
local RUN_SPEED = 12
local SWIM_SPEED = 2.2
local DIVE_SPEED = 3.5
local WALK_STRIDE = 1.15
local RUN_STRIDE = 3.6
local SWIM_STRIDE = 1.3
local LAND_RANGE = 40
local CROUCH_SPEED = 9
local BITE_REACH = 1
local WARY_TIME = 60
-- procedural poses (worked out against the ground in Studio)
local LIE_DROP = 0.9
local SIT_PITCH = 0.55
local SIT_PIVOT = Vector3.new(0, 0.03, -0.48)
local GRAZE_PITCH = -0.25
local GRAZE_PIVOT = Vector3.new(0, -1.15, 1.2)

local rng = Random.new()

-- ============================================================================================
-- SOUNDS (2026-11-21, made with ElevenLabs - files in "Sounds/Capybara", measured against real capybaras; ids are the
-- uploaded Roblox audio, "rbxassetid://0" = not uploaded yet: skipped). start / stop = the part of the file that is the
-- sound, vol = loudness (vol * 0.5 is used), rate = played faster / slower. The soft purring clicks capybaras keep up
-- when relaxed, a whistle to the others now and then, a short click noticing someone, the alarm bark as it bolts, teeth
-- chattering when it turns on someone, the bite landing (the chimp's smash), a squeal when hit, munching as it grazes,
-- the splash going into the water (the croc's splash).
-- One voice at a time: a voice that cuts in stops the old one first (never two of its voices at once).
-- ============================================================================================
local CAPY_SOUNDS = {
	purr = { { id = "rbxassetid://0", start = 0.2, stop = 1.85, vol = 5 }, { id = "rbxassetid://0", start = 0.15, stop = 1.85, vol = 6 }, { id = "rbxassetid://0", start = 0.2, stop = 1.85, vol = 6 } },
	whistle = { { id = "rbxassetid://0", start = 0.15, stop = 1.25, vol = 5 }, { id = "rbxassetid://0", start = 0.15, stop = 1.3, vol = 5.5 } },
	alert = { { id = "rbxassetid://137506351532387", start = 0, stop = 0.95, vol = 4.4 } },
	bark = { { id = "rbxassetid://0", start = 0.03, stop = 0.2, vol = 1.85, rate = 1.3 }, { id = "rbxassetid://0", start = 0.33, stop = 0.5, vol = 1.85, rate = 1.3 }, { id = "rbxassetid://0", start = 0.33, stop = 0.55, vol = 1.85, rate = 1.3 } },
	chatter = { { id = "rbxassetid://0", start = 0.15, stop = 1.35, vol = 7 }, { id = "rbxassetid://0", start = 0, stop = 1.4, vol = 19 } },
	bite = { { id = "rbxassetid://117625136831256", start = 0, stop = 0.45, vol = 1.8 }, { id = "rbxassetid://120123033627349", start = 0.25, stop = 0.65, vol = 1.2 } },
	hurt = { { id = "rbxassetid://116564496547646", start = 0.05, stop = 0.9, vol = 5.8 }, { id = "rbxassetid://95689034173045", start = 0.2, stop = 0.95, vol = 12 }, { id = "rbxassetid://77139999746348", start = 0.1, stop = 0.95, vol = 20 } },
	munch = { { id = "rbxassetid://114151129713343", start = 0.1, stop = 1.35, vol = 7.5 }, { id = "rbxassetid://123777778512398", start = 0.1, stop = 1.4, vol = 9 } },
	splash = { { id = "rbxassetid://87546944217669", start = 0.02, stop = 0.94, vol = 3.2 } },
}
-- how far each carries (studs)
local CAPY_SOUND_RANGE = { purr = 30, whistle = 80, alert = 45, bark = 110, chatter = 50, bite = 45, hurt = 90, munch = 22, splash = 60 }
-- the voice: one at a time (hurt > chatter > bark > whistle > alert > purr - cornered, the chattering wins over the bark); the bite, munching and the splash go alongside
local CAPY_VOICE = { hurt = 6, chatter = 5, bark = 4, whistle = 3, alert = 2, purr = 1 }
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
	local folder = model:WaitForChild("CapybaraClips", 10)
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
	local hit = workspace:Raycast(Vector3.new(x, fromY + 2.5, z), Vector3.new(0, -45, 0), dryParams)
	if hit then
		return hit.Position.Y, hit
	end
	return nil, nil
end

local function surfaceAt(x, z, fromY)
	local hit = workspace:Raycast(Vector3.new(x, fromY + 8, z), Vector3.new(0, -50, 0), wetParams)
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

-- shore map: for each direction, the last dry spot and the first swimmable spot
local entries = {}
do
	for a = 0, 31 do
		local dir = Vector3.new(math.cos(a * math.pi / 16), 0, math.sin(a * math.pi / 16))
		local lastDry, lastDeep = nil, nil
		local y = home.Y
		local _, _, s0, depth0 = sampleSpot(home.X, home.Z, start.Y)
		local startWet = depth0 > SWIM_DEPTH
		if startWet then
			y = s0
			lastDeep = Vector3.new(home.X, s0, home.Z)
		end
		for r = 2, 90, 2 do
			local p = home + dir * r
			local g, hit, s, depth = sampleSpot(p.X, p.Z, y + 2)
			if not g then
				break
			end
			if startWet then
				-- starting out in the water: the edge is the first dry ground along the ray
				if depth > SWIM_DEPTH + 0.5 then
					lastDeep = Vector3.new(p.X, s, p.Z)
					y = s
				elseif depth < 0.3 then
					if lastDeep then
						table.insert(entries, { land = Vector3.new(p.X, g, p.Z), water = lastDeep, dir = -dir })
					end
					break
				end
				continue
			end
			if depth > SWIM_DEPTH + 0.5 then
				if lastDry then
					table.insert(entries, { land = lastDry, water = Vector3.new(p.X, s, p.Z), dir = dir })
				end
				break
			end
			if hit.Normal.Y < 0.5 or math.abs(g - y) > 3 then
				break
			end
			if depth < 0.3 then
				lastDry = Vector3.new(p.X, g, p.Z)
			end
			y = g
		end
	end
end

local facing = flatOf(body.CFrame.LookVector)
local speed = 0
local state = "land"
local stateTime = 0
local stateLeft = 0
local clock = 0
local action = "rest"
local actionLeft = rng:NextNumber(1, 3)
local moveTarget = nil
local swimming = false
local diving = false
local mediumTime = 0
local mediumLimit = rng:NextNumber(120, 300)
local threatRoot = nil
local waryUntil = -1000
local entryGoal = nil
local entryTries = 0
local alertTime = 0
local closeTime = 0
local bitSent = false
local defendPause = 0
local shallowTime = 0
local wallowWanted = false
local grazePhase = "crop"
local grazeLeft = 0
local grazeCrops = 0
local lastDoing = nil
local renderPos = position
local renderRot = body.CFrame.Rotation
local groundUp = Vector3.yAxis
local lie, lieGoal = 0, 0
local sit, sitGoal = 0, 0
local graze, grazeGoal = 0, 0
local poseRate = 2.5
local bodyPitch, bodyPitchGoal = 0, 0
local neckPitch, neckPitchGoal = 0, 0
local neckYaw, neckYawGoal = 0, 0
local chewing, chewingGoal = 0, 0
local barkT = -1
local earT, earSide, nextEar = -1, 1, rng:NextNumber(2, 6)
local biteRemote = model:WaitForChild("Bite", 10)

-- splashes (client-only particles in a Terrain attachment)
local fxAttach = Instance.new("Attachment")
fxAttach.Name = "CapybaraFX"
fxAttach.Parent = workspace.Terrain
local splash = Instance.new("ParticleEmitter")
splash.Texture = "rbxasset://textures/particles/smoke_main.dds"
splash.Color = ColorSequence.new(Color3.fromRGB(225, 240, 255))
splash.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.5), NumberSequenceKeypoint.new(1, 0.1) })
splash.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.15), NumberSequenceKeypoint.new(1, 1) })
splash.Lifetime = NumberRange.new(0.4, 0.8)
splash.Speed = NumberRange.new(6, 11)
splash.SpreadAngle = Vector2.new(35, 35)
splash.Acceleration = Vector3.new(0, -35, 0)
splash.EmissionDirection = Enum.NormalId.Top
splash.Rate = 0
splash.Parent = fxAttach
model.AncestryChanged:Connect(function()
	if not model.Parent then
		fxAttach:Destroy()
	end
end)

local function burst(emitter, worldPos, count)
	fxAttach.WorldPosition = worldPos
	emitter:Emit(count)
end

local function setState(newState, duration)
	state = newState
	stateTime = 0
	stateLeft = duration or 0
end

-- ---- sounds: a few ready Sound objects on the capybara (loaded at the start, reused - they play on the exact frame)
local snd = { pool = {}, voice = { untilT = 0 }, hitSeen = model:GetAttribute("AttackUntil"), lastLevel = 0, nextPurr = rng:NextNumber(2, 8), nextWhistle = rng:NextNumber(20, 60), nextMunch = 0, nextAlert = 0, wasSwim = swimming }
do
	local preload = {}
	for kind, list in pairs(CAPY_SOUNDS) do
		snd.pool[kind] = {}
		local range = CAPY_SOUND_RANGE[kind] or 40
		for _, e in ipairs(list) do
			if e.id and e.id ~= "rbxassetid://0" then
				local att = Instance.new("Attachment")
				att.Name = "Sound_" .. kind
				att.Parent = body
				local so = Instance.new("Sound")
				so.SoundId = e.id
				so.RollOffMode = Enum.RollOffMode.LinearSquare
				so.RollOffMinDistance = math.min(16, range * 0.25)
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
	local where = body.Position + facing * 1.2
	local cam = workspace.CurrentCamera
	if cam and (cam.CFrame.Position - where).Magnitude > (CAPY_SOUND_RANGE[kind] or 40) then
		return
	end
	local prio = CAPY_VOICE[kind]
	local v = snd.voice
	-- (cutting in over its own voice: the old one is gone in 0.06 s and the new one starts right after it)
	local wait = 0
	if prio and clock < v.untilT + 0.1 then
		if v.snd and prio > (CAPY_VOICE[v.kind] or 0) then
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
	so.PlaybackSpeed = (e.rate or 1) * rng:NextNumber(0.94, 1.06)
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
-- once a frame: the squeal when hit; a click noticing someone; purring and whistles when calm; munching as it chews;
-- the splash going into the water
function snd.update(level)
	local hb = model:GetAttribute("AttackUntil")
	if hb ~= snd.hitSeen then
		if typeof(hb) == "number" and (typeof(snd.hitSeen) ~= "number" or hb > snd.hitSeen) then
			snd.play("hurt")
		end
		snd.hitSeen = hb
	end
	if level >= 1 and snd.lastLevel == 0 and (state == "land" or state == "water") and clock >= snd.nextAlert then
		snd.nextAlert = clock + rng:NextNumber(6, 12)
		snd.play("alert")
	end
	snd.lastLevel = level
	if (state == "land" or state == "water") and level == 0 then
		if clock >= snd.nextPurr then
			snd.nextPurr = clock + rng:NextNumber(5, 12)
			snd.play("purr", rng:NextNumber(0.8, 1))
		end
		if clock >= snd.nextWhistle then
			snd.nextWhistle = clock + rng:NextNumber(30, 70)
			snd.play("whistle")
		end
	end
	if chewingGoal > 0.5 and clock >= snd.nextMunch then
		snd.nextMunch = clock + rng:NextNumber(3, 6)
		snd.play("munch")
	end
	-- (going into the water: the splash - a bolt for the water louder than wading in calmly; not at the very start)
	if swimming ~= snd.wasSwim then
		if swimming and clock > 1 then
			snd.play("splash", (state == "flee" or diving) and 1 or 0.7)
		end
		snd.wasSwim = swimming
	end
end

-- time of day: capybaras rest and soak through the midday heat and graze most around dawn and dusk
local function dayPart()
	local h = Lighting.ClockTime
	if h >= 11 and h < 16 then
		return "midday"
	elseif (h >= 5 and h < 9) or (h >= 16 and h < 20) then
		return "dusk"
	end
	if h >= 20 or h < 5 then
		return "night"
	end
	return "day"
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
				player = player,
				character = character,
				root = root,
				dist = d,
				approach = d > 0.01 and flatVel:Dot(toMe.Unit) or 0,
				moving = flatVel.Magnitude,
				crouch = humanoid.WalkSpeed <= CROUCH_SPEED and flatVel.Magnitude < 10,
				swimming = humanoid:GetState() == Enum.HumanoidStateType.Swimming,
			}
			if not best or d < best.dist then
				best = info
			end
		end
	end
	return best
end

-- 0 calm, 1 noticed (stops and watches, moves off if crowded), 2 alarm (barks and bolts for the water)
-- capybaras are famously tolerant: a slow, calm player can get quite close; running at them is what spooks them
local function threatLevel(threat)
	if not threat then
		return 0
	end
	local wary = clock < waryUntil and 1.4 or 1
	local d = threat.dist
	if d < 1.8 then
		return 2
	end
	if swimming then
		if (threat.swimming and d < 8 * wary) or (threat.approach > 4 and d < 8 * wary) or d < 3.5 then
			return 2
		end
		return d < 14 and 1 or 0
	end
	if threat.crouch then
		if threat.approach > 3 and d < 3 * wary then
			return 2
		end
		return d < 5 and 1 or 0
	end
	-- default walking is 16 studs/s; above 19 is running
	if (threat.moving > 19 and d < 9 * wary) or (threat.approach > 12 and d < 4 * wary) or (threat.approach > 20 and d < 12 * wary) then
		return 2
	end
	return (d < 11 * wary or (threat.moving > 19 and d < 20)) and 1 or 0
end

-- one step of movement over land or water; walls are slid along; deep water only when allowed
local function tryStep(dir, dist, allowWater)
	-- swimming, it looks just over the water so a low bank lip isn't a wall (the step check limits the climb)
	local wall = workspace:Raycast(position + Vector3.new(0, swimming and BODY_UP + 0.9 or 0.8, 0), dir * (dist + 2.2), dryParams)
	-- going down to or up out of the water, a steep shore slope is still something it can scramble over
	if wall and wall.Normal.Y < (allowWater and 0.38 or 0.5) then
		return false, wall.Normal
	end
	local nextP = position + dir * dist
	local g, hit, s, depth = sampleSpot(nextP.X, nextP.Z, position.Y)
	if not g then
		return false
	end
	if depth > SWIM_DEPTH then
		if not allowWater then
			return false
		end
	else
		-- steep banks are fine going down into the water (it slides or plunges in); out of the water it can
		-- clamber up a steep bank edge, but on land it won't climb steep ground
		local steep = hit.Normal.Y < 0.5 and not (allowWater and g - position.Y <= (swimming and 1.2 or 0.3))
		if steep or g - position.Y > 1.4 or position.Y - g > 2.5 then
			return false
		end
	end
	-- on land the feet go straight onto the new ground height (climbing out of the water onto the bank)
	position = Vector3.new(nextP.X, depth > SWIM_DEPTH and position.Y or math.max(g, position.Y - 0.5), nextP.Z)
	return true
end

local function moveFlat(dir, dist, allowWater)
	if dist <= 1e-4 then
		return true
	end
	local ok, normal = tryStep(dir, dist, allowWater)
	if ok then
		return true
	end
	if normal then
		local n = Vector3.new(normal.X, 0, normal.Z)
		if n.Magnitude > 0.01 then
			n = n.Unit
			local along = dir - n * dir:Dot(n)
			if along.Magnitude > 0.3 and tryStep(along.Unit, dist * 0.8, allowWater) then
				return true
			end
		end
	end
	return false
end

local function pathClear(dir, len, allowWater)
	local saved = position
	local ok = true
	for _ = 1, math.max(1, math.floor(len / 1.5)) do
		if not tryStep(dir, 1.5, allowWater) then
			ok = false
			break
		end
		local g = groundAt(position.X, position.Z, position.Y)
		if g and not swimming then
			position = Vector3.new(position.X, g, position.Z)
		end
	end
	position = saved
	return ok
end

local function nearestEntry(avoidPos)
	local best, bestScore = nil, math.huge
	for _, e in ipairs(entries) do
		local score = flatDist(position, e.land)
		if avoidPos then
			-- don't run past the player to reach the water
			local toE = flatOf(e.land - position)
			local toT = flatOf(avoidPos - position)
			if toE:Dot(toT) > 0.6 and flatDist(position, avoidPos) < score then
				score += 40
			end
		end
		if score < bestScore then
			best, bestScore = e, score
		end
	end
	return best and { land = best.land, water = best.water, dir = best.dir } or nil
end

local function distToWater()
	local e = nearestEntry()
	return e and flatDist(position, e.land) or math.huge
end

local function pickLandTarget(avoidPos, minLen, maxLen)
	local best, bestScore = nil, -math.huge
	for _ = 1, 8 do
		local d = rotateFlat(facing, rng:NextNumber(-2.2, 2.2))
		local len = rng:NextNumber(minLen or 3, maxLen or 9)
		if pathClear(d, len, false) then
			local p = position + d * len
			local e = nearestEntry()
			local wd = e and flatDist(p, e.land) or 0
			-- capybaras never stray far from the water
			local score = rng:NextNumber(0, 2) - math.max(0, wd - LAND_RANGE) * 0.5
			if avoidPos then
				score += math.clamp(flatDist(p, avoidPos) - flatDist(position, avoidPos), -4, 4) * 2
			end
			if score > bestScore then
				best, bestScore = p, score
			end
		end
	end
	return best
end

local function pickSwimTarget(avoidPos)
	local best, bestScore = nil, -math.huge
	for _ = 1, 10 do
		local d = rotateFlat(facing, rng:NextNumber(-2.4, 2.4))
		local len = rng:NextNumber(5, 14)
		if pathClear(d, len, true) then
			local p = position + d * len
			local g, _, s, depth = sampleSpot(p.X, p.Z, position.Y)
			if g and depth > SWIM_DEPTH + 0.5 then
				local score = rng:NextNumber(0, 2) - math.max(0, flatDist(p, home) - 50) * 0.3 + math.min(depth, 6) * 0.2
				if avoidPos then
					score += math.clamp(flatDist(p, avoidPos) - flatDist(position, avoidPos), -6, 6) * 0.8
				end
				if score > bestScore then
					best, bestScore = p, score
				end
			end
		end
	end
	return best
end

local function moveToward(target, spd, dt, allowWater, turnRate)
	spd *= Relocate.limpFactor(model) -- (a leg shot: it limps - slower)
	local to = Vector3.new(target.X - position.X, 0, target.Z - position.Z)
	if to.Magnitude < 0.4 then
		speed = damp(speed, 0, 8, dt)
		return true
	end
	facing = turnToward(facing, to.Unit, (turnRate or 2.5) * dt)
	speed = damp(speed, spd, 5, dt)
	local stepLen = math.min(speed * dt, to.Magnitude)
	if math.abs(signedAngle(facing, to.Unit)) > 1 then
		stepLen *= 0.3
	end
	if not moveFlat(facing, stepLen, allowWater) then
		-- still turning away from whatever is in front of it: not stuck yet
		if math.abs(signedAngle(facing, to.Unit)) > 0.4 then
			speed = damp(speed, 0, 8, dt)
			return false
		end
		return true, true
	end
	return false
end

-- wedged on a steep bank right at the water's edge: slides on in rather than standing there
local wedged = 0
local function slideIntoWater(target, before, spd, dt)
	if (position - before).Magnitude < 0.01 then
		wedged += dt
	else
		wedged = 0
	end
	if wedged > 1 then
		local to = flatOf(target - position)
		facing = turnToward(facing, to, 4 * dt)
		position += to * spd * dt
		return true
	end
	return false
end

local function setGaitRate()
	if anim.name == "Walk" then
		anim.speed = math.clamp(speed / (swimming and SWIM_STRIDE or WALK_STRIDE), 0.3, 1.9)
	elseif anim.name == "Run" then
		anim.speed = math.clamp(speed / RUN_STRIDE, 0.6, 2.2)
	end
end

-- lying down or sitting takes a moment to get out of before it can walk off
local function upright()
	return lie < 0.3 and sit < 0.35
end

local function settle(newLie, newSit, newGraze)
	lieGoal, sitGoal, grazeGoal = newLie or 0, newSit or 0, newGraze or 0
end

local function startLand()
	setState("land")
	action = "rest"
	actionLeft = rng:NextNumber(1, 3)
	settle()
	playClip("Idle", 1, 0.3)
end

local function startWater()
	setState("water")
	action = "cruise"
	moveTarget = pickSwimTarget()
	actionLeft = rng:NextNumber(8, 16)
	diving = false
	settle()
end

local function pickLandAction(threat)
	if mediumTime > mediumLimit and #entries == 0 then
		-- no water anywhere near: it just carries on with life on land
		mediumTime = 0
	end
	local part = dayPart()
	if mediumTime > mediumLimit then
		-- off to the water to cool down; on hot days often just to lie in the shallows
		action = "toWater"
		entryGoal = nearestEntry()
		entryTries = 0
		actionLeft = 50
		wallowWanted = rng:NextNumber() < (part == "midday" and 0.55 or 0.25)
		settle()
		playClip("Walk", 1, 0.4)
		return
	end
	-- time budget of wild capybaras: mostly resting, about a third grazing, a little walking
	local w = {
		graze = part == "dusk" and 0.5 or part == "midday" and 0.18 or 0.36,
		lie = part == "midday" and 0.3 or part == "night" and 0.26 or 0.16,
		doze = 0.14,
		sit = 0.1,
		walk = 0.08,
		look = 0.05,
	}
	local total = 0
	for _, v in pairs(w) do
		total += v
	end
	local r = rng:NextNumber() * total
	local pick = "doze"
	for _, name in ipairs({ "graze", "lie", "doze", "sit", "walk", "look" }) do
		r -= w[name]
		if r <= 0 then
			pick = name
			break
		end
	end
	if pick == "walk" then
		local target = pickLandTarget(threat and threat.root.Position)
		if not target then
			pick = "doze"
		else
			action = "walk"
			moveTarget = target
			actionLeft = 15
			settle()
			playClip("Walk", 1, 0.4)
			return
		end
	end
	action = pick
	if pick == "graze" then
		actionLeft = rng:NextNumber(20, 60)
		grazePhase = "crop"
		grazeLeft = rng:NextNumber(2, 5)
		grazeCrops = 0
		settle(0, 0, 1)
	elseif pick == "lie" then
		actionLeft = rng:NextNumber(30, 90)
		settle(1, 0, 0)
	elseif pick == "sit" then
		actionLeft = rng:NextNumber(10, 30)
		settle(0, 1, 0)
	elseif pick == "doze" then
		actionLeft = rng:NextNumber(8, 20)
		settle()
	else
		actionLeft = rng:NextNumber(3, 6)
		settle()
	end
	playClip("Idle", 1, 0.4)
end

local function pickWaterAction(threat)
	if mediumTime > mediumLimit and #entries > 0 then
		action = "haulOut"
		local e = entries[rng:NextInteger(1, #entries)]
		entryGoal = { land = e.land, water = e.water, dir = e.dir }
		local closest = nearestEntry()
		if closest and flatDist(position, entryGoal.water) > 50 then
			entryGoal = closest
		end
		actionLeft = 60
		diving = false
		return
	end
	local r = rng:NextNumber()
	if r < 0.5 then
		action = "cruise"
		moveTarget = pickSwimTarget(threat and threat.root.Position)
		actionLeft = rng:NextNumber(8, 16)
		diving = false
	else
		-- just floating, nose and eyes above the surface
		action = "float"
		actionLeft = rng:NextNumber(6, 18)
		diving = false
	end
end

local function startFlee(root)
	threatRoot = root
	snd.fleeTurn = nil
	waryUntil = clock + WARY_TIME
	settle()
	poseRate = 7
	-- the alarm bark: head snaps up, a short sharp call, then it bolts
	barkT = 0
	snd.play("bark")
	if swimming then
		diving = true
		moveTarget = pickSwimTarget(root.Position)
		setState("hideDive", rng:NextNumber(15, 40))
		action = "underwater"
		return
	end
	entryGoal = nearestEntry(root.Position)
	setState("flee")
	action = "bolt"
	-- explodes into a gallop from a standstill
	if upright() then
		speed = math.max(speed, RUN_SPEED * 0.6)
	end
	playClip("Run", 1, 0.15)
end

local function startDefend(root)
	threatRoot = root
	waryUntil = clock + WARY_TIME
	settle()
	poseRate = 7
	bitSent = false
	setState("defend")
	action = "bite"
	snd.play("chatter")
	playClip("Attack", 1, 0.12, 0)
end

body.CanCollide = false
body.CanTouch = false
body.CanQuery = false
do
	local _, _, s, depth = sampleSpot(position.X, position.Z, start.Y)
	if depth and depth > SWIM_DEPTH then
		swimming = true
		position = Vector3.new(position.X, s - FLOAT_DEPTH - BODY_UP, position.Z)
		renderPos = position
		startWater()
	else
		startLand()
	end
end

local function updateGraze(dt, threat)
	-- crops a mouthful, chews, shuffles a step on, and every so often lifts the head to look around
	grazeLeft -= dt
	if grazePhase == "crop" then
		speed = damp(speed, 0, 8, dt)
		grazeGoal = 1
		chewingGoal = 1
		neckYawGoal = math.sin(clock * 0.9) * 0.15
		if anim.name ~= "Idle" then
			playClip("Idle", 1, 0.4)
		end
		if grazeLeft <= 0 then
			grazeCrops += 1
			if grazeCrops >= rng:NextInteger(2, 4) then
				grazeCrops = 0
				grazePhase = "scan"
				grazeLeft = rng:NextNumber(1.5, 3.5)
			else
				grazePhase = "step"
				grazeLeft = rng:NextNumber(1, 2.5)
				moveTarget = position + rotateFlat(facing, rng:NextNumber(-0.6, 0.6)) * rng:NextNumber(0.8, 1.8)
				playClip("Walk", 0.5, 0.4)
			end
		end
	elseif grazePhase == "step" then
		grazeGoal = 0.7
		chewingGoal = 0.6
		local arrived, blocked = moveToward(moveTarget, GRAZE_STEP_SPEED, dt, false, 1.5)
		setGaitRate()
		if arrived or blocked or grazeLeft <= 0 then
			grazePhase = "crop"
			grazeLeft = rng:NextNumber(2, 6)
		end
	else
		-- vigilance: head up, chewing, ears turning
		speed = damp(speed, 0, 8, dt)
		grazeGoal = 0
		chewingGoal = 1
		neckPitchGoal = 0.2
		neckYawGoal = math.noise(clock * 0.6, 4.1) * 1.2
		if anim.name ~= "Idle" then
			playClip("Idle", 1, 0.4)
		end
		if grazeLeft <= 0 then
			grazePhase = "crop"
			grazeLeft = rng:NextNumber(2, 6)
		end
	end
end

local function updateLand(dt, threat, level)
	mediumTime += dt
	if level == 1 and action ~= "toWater" and action ~= "walkAway" then
		-- stops what it's doing, lifts its head and watches; lying ones stay down unless the player gets close
		alertTime += dt
		speed = damp(speed, 0, 8, dt)
		if action ~= "alert" then
			action = "alert"
			grazeGoal = 0
			if lie > 0.5 and threat.dist > 5 then
				lieGoal = 1
			else
				settle()
			end
			playClip("Idle", 1, 0.3)
		end
		if threat.dist < 5 or threat.approach > 4 then
			lieGoal, sitGoal = 0, 0
		end
		local toT = flatOf(threat.root.Position - position)
		if lie < 0.5 then
			facing = turnToward(facing, toT, 1.5 * dt)
		end
		neckPitchGoal = 0.3
		neckYawGoal = math.clamp(signedAngle(facing, toT), -0.8, 0.8)
		-- too close for comfort for a while: ambles away, not in a hurry
		if threat.dist < 4.5 and not threat.crouch then
			closeTime += dt
		else
			closeTime = math.max(0, closeTime - dt)
		end
		if closeTime > 2.5 or alertTime > 25 then
			closeTime = 0
			alertTime = 0
			local target = pickLandTarget(threat.root.Position, 6, 10)
			if target then
				action = "walkAway"
				moveTarget = target
				actionLeft = 12
				settle()
				playClip("Walk", 1, 0.3)
			end
		end
		return
	elseif action == "alert" then
		alertTime = 0
		closeTime = 0
		action = "doze"
		actionLeft = rng:NextNumber(2, 4)
		settle()
	end
	actionLeft -= dt
	if action == "walk" or action == "walkAway" then
		if not upright() then
			speed = 0
			return
		end
		local arrived, blocked = moveToward(moveTarget, WALK_SPEED, dt, false)
		setGaitRate()
		if arrived or blocked or actionLeft <= 0 then
			pickLandAction(threat)
		end
		return
	elseif action == "toWater" then
		if not upright() then
			speed = 0
			return
		end
		if not entryGoal then
			entryGoal = nearestEntry()
		end
		if not entryGoal then
			pickLandAction(threat)
			return
		end
		-- already down the bank below the shore point (or at it): carry straight on into the water
		if flatDist(position, entryGoal.land) < 1 or position.Y < entryGoal.land.Y - 0.4 then
			entryGoal.reached = true
		end
		-- aims past the edge into properly deep water (the edge itself can be a ledge just too shallow to swim)
		local target = entryGoal.reached and (entryGoal.water + entryGoal.dir * 2.5) or entryGoal.land
		local before = position
		local _, blocked = moveToward(target, WALK_SPEED, dt, true)
		if entryGoal.reached and slideIntoWater(target, before, WALK_SPEED, dt) then
			blocked = false
		end
		setGaitRate()
		if wallowWanted and entryGoal.reached then
			-- lies down where the water comes up to its belly
			local _, wetHit, _, depth = sampleSpot(position.X, position.Z, position.Y)
			if depth and depth > 0.45 and depth < SWIM_DEPTH - 0.1 and wetHit.Normal.Y > 0.6 then
				action = "wallow"
				actionLeft = rng:NextNumber(30, 70)
				speed = 0
				settle(1, 0, 0)
				playClip("Idle", 1, 0.5)
				return
			end
		end
		if swimming then
			entryTries = 0
			burst(splash, position + Vector3.new(0, BODY_UP, 0) + facing * 1.2, 8)
			mediumTime = 0
			mediumLimit = rng:NextNumber(30, 90)
			startWater()
		elseif blocked or actionLeft <= 0 then
			-- that way is blocked: try another way down to the water
			entryTries += 1
			if entryTries < 4 and actionLeft > 0 then
				local sorted = table.clone(entries)
				table.sort(sorted, function(a, b)
					return flatDist(position, a.land) < flatDist(position, b.land)
				end)
				local e = sorted[math.min(#sorted, entryTries + 1)]
				entryGoal = e and { land = e.land, water = e.water, dir = e.dir } or nil
			else
				-- can't get down to the water from here: try again in a while instead of straight away
				entryTries = 0
				entryGoal = nil
				mediumTime = 0
				mediumLimit = rng:NextNumber(60, 120)
				pickLandAction(threat)
			end
		end
		return
	elseif action == "toLand" then
		-- wading back out of the shallows onto the bank
		if not entryGoal then
			pickLandAction(threat)
			return
		end
		if not upright() then
			speed = 0
			return
		end
		local arrived, blocked = moveToward(entryGoal.land, WALK_SPEED, dt, true)
		if swimming then
			startWater()
		elseif arrived or blocked or actionLeft <= 0 then
			pickLandAction(threat)
		end
		return
	elseif action == "graze" then
		updateGraze(dt, threat)
		if actionLeft <= 0 and grazePhase ~= "step" then
			pickLandAction(threat)
		end
		return
	end
	speed = damp(speed, 0, 8, dt)
	if action == "lie" or action == "wallow" then
		-- dozing with the chin sinking, now and then chewing
		neckPitchGoal = -0.25
		chewingGoal = math.noise(clock * 0.15, 7.3) > 0.25 and 0.7 or 0
	elseif action == "doze" then
		neckPitchGoal = -0.15
	elseif action == "sit" then
		neckPitchGoal = 0.1
		neckYawGoal = math.noise(clock * 0.25, 1.7) * 0.6
	elseif action == "look" then
		neckPitchGoal = 0.3
		neckYawGoal = math.noise(clock * 0.7, 3.3) * 1.3
	end
	if actionLeft <= 0 then
		if action == "wallow" then
			-- gets up and wades back out onto the bank
			mediumTime = 0
			mediumLimit = rng:NextNumber(120, 300)
			entryGoal = nearestEntry()
			if entryGoal then
				action = "toLand"
				actionLeft = 30
				settle()
				return
			end
		end
		pickLandAction(threat)
	end
end

local function updateWater(dt, threat, level)
	mediumTime += dt
	if level == 1 and not diving then
		-- floats facing the player, eyes and nose just above the water, watching
		speed = damp(speed, 0, 3, dt)
		facing = turnToward(facing, flatOf(threat.root.Position - position), 1.2 * dt)
		neckPitchGoal = 0.2
		return
	end
	actionLeft -= dt
	if action == "cruise" then
		if not moveTarget then
			moveTarget = pickSwimTarget()
		end
		if moveTarget then
			local arrived, blocked = moveToward(moveTarget, SWIM_SPEED, dt, true, 1.4)
			if arrived or blocked then
				moveTarget = pickSwimTarget()
			end
		end
		if actionLeft <= 0 then
			pickWaterAction(threat)
		end
	elseif action == "float" then
		speed = damp(speed, 0, 2, dt)
		neckYawGoal = math.noise(clock * 0.3, 2.2) * 0.7
		if actionLeft <= 0 then
			pickWaterAction(threat)
		end
	elseif action == "haulOut" then
		if not entryGoal then
			pickWaterAction(threat)
			return
		end
		if flatDist(position, entryGoal.water) < 1.5 then
			entryGoal.reached = true
		end
		local target = entryGoal.reached and entryGoal.land or entryGoal.water
		local arrived, blocked = moveToward(target, SWIM_SPEED, dt, true, 1.6)
		if not swimming then
			mediumTime = 0
			mediumLimit = rng:NextNumber(120, 300)
			startLand()
			-- out of the water it walks on up onto the bank before settling down
			action = "toLand"
			actionLeft = 15
		elseif blocked or actionLeft <= 0 or (arrived and target == entryGoal.land) then
			entryGoal = nil
			pickWaterAction(threat)
		end
	end
end

local function updateFlee(dt, threat)
	local threatPos = threatRoot and threatRoot.Parent and threatRoot.Position or (position - facing * 10)
	if swimming then
		-- plunges in and goes under
		burst(splash, position + Vector3.new(0, BODY_UP, 0) + facing * 1.2, 22)
		diving = true
		moveTarget = pickSwimTarget(threatPos)
		setState("hideDive", rng:NextNumber(15, 40))
		action = "underwater"
		return
	end
	if not upright() then
		speed = 0
		return
	end
	if not entryGoal then
		entryGoal = nearestEntry(threatPos)
	end
	if not entryGoal then
		-- no water to escape to: gallops off, and only turns on the player if caught
		if flatDist(position, threatPos) < 2 then
			startDefend(threatRoot)
			return
		end
		-- (a steep bank straight ahead: it veers off to the side instead of pushing into it forever)
		local _, stuck = moveToward(position + rotateFlat(flatOf(position - threatPos), snd.fleeTurn or 0) * 6, RUN_SPEED, dt, false, 5)
		if stuck then
			snd.fleeTurn = (snd.fleeTurn or 0) + math.rad(rng:NextNumber() < 0.5 and 55 or -55)
		end
		if anim.name ~= "Run" then
			playClip("Run", 1, 0.15)
		end
		setGaitRate()
		if (stateTime > 4 and flatDist(position, threatPos) > 16) or stateTime > 8 then
			startLand()
			action = "look"
			actionLeft = rng:NextNumber(4, 8)
		end
		return
	end
	if flatDist(position, entryGoal.land) < 1.2 or position.Y < entryGoal.land.Y - 0.4 then
		entryGoal.reached = true
	end
	local target = entryGoal.reached and (entryGoal.water + entryGoal.dir * 2.5) or entryGoal.land
	-- cornered: the player is right on top of it and in the way it has to run
	local toT = flatOf(threatPos - position)
	local toE = flatOf(target - position)
	local dT = flatDist(position, threatPos)
	if dT < 2.2 and dT > 0.9 and toT:Dot(toE) > 0.5 then
		startDefend(threatRoot)
		return
	end
	local before = position
	local _, blocked = moveToward(target, RUN_SPEED, dt, true, 5)
	if entryGoal.reached and slideIntoWater(target, before, RUN_SPEED * 0.5, dt) then
		blocked = false
	end
	if anim.name ~= "Run" then
		playClip("Run", 1, 0.15)
	end
	setGaitRate()
	if blocked and stateTime > 0.5 then
		entryGoal = nearestEntry(threatPos)
		if flatDist(position, threatPos) < 2.5 then
			startDefend(threatRoot)
		end
	end
end

local function updateHideDive(dt, threat)
	-- stays under (they can hold their breath for minutes), then surfaces with just the head showing
	local threatPos = threatRoot and threatRoot.Parent and threatRoot.Position or (position - facing * 10)
	diving = true
	if not moveTarget or flatDist(position, moveTarget) < 1.5 then
		moveTarget = pickSwimTarget(threatPos)
	end
	if moveTarget then
		local arrived, blocked = moveToward(moveTarget, stateTime < 6 and DIVE_SPEED or SWIM_SPEED * 0.6, dt, true, 2.2)
		if arrived or blocked then
			moveTarget = pickSwimTarget(threatPos)
		end
	end
	if not swimming then
		-- washed into the shallows: keep heading for deep water a moment before giving up
		shallowTime += dt
		if shallowTime > 2.5 then
			shallowTime = 0
			diving = false
			startLand()
			return
		end
	else
		shallowTime = 0
	end
	stateLeft -= dt
	if stateLeft <= 0 and (not threat or threat.dist > 10) then
		diving = false
		setState("water")
		action = "float"
		actionLeft = rng:NextNumber(6, 12)
	end
end

local function updateDefend(dt, threat)
	speed = damp(speed, 0, 10, dt)
	local threatPos = threatRoot and threatRoot.Parent and threatRoot.Position
	if threatPos then
		facing = turnToward(facing, flatOf(threatPos - position), 5 * dt)
	end
	if anim.name ~= "Attack" then
		startLand()
		return
	end
	local t = anim.t
	if anim.speed == 0 then
		-- after a bite it doesn't hang about: runs for it as soon as there's room
		defendPause -= dt
		neckPitchGoal = 0.2
		if defendPause <= 0 then
			if threat and threat.dist < 2 then
				bitSent = false
				playClip("Attack", 1, 0.12, 0)
			else
				threatRoot = threat and threat.root or threatRoot
				if threatRoot then
					startFlee(threatRoot)
				else
					startLand()
				end
			end
		end
		return
	end
	if t > 0.55 and t < 0.95 and threat and threat.dist > 1.8 then
		-- lunges into the bite
		moveFlat(facing, math.min(threat.dist - 1.8, 3 * dt), false)
	end
	if not bitSent and threat and threat.player == localPlayer and t > 0.65 and t < 1.05 then
		local jaw = allBones.Jaw_M
		if jaw then
			local p = jaw.TransformedWorldCFrame.Position
			local best = math.huge
			for _, part in ipairs(threat.character:GetChildren()) do
				if part:IsA("BasePart") and part.Name ~= "HumanoidRootPart" then
					local rel = part.CFrame:PointToObjectSpace(p)
					local half = part.Size / 2
					local c = Vector3.new(math.clamp(rel.X, -half.X, half.X), math.clamp(rel.Y, -half.Y, half.Y), math.clamp(rel.Z, -half.Z, half.Z))
					best = math.min(best, (rel - c).Magnitude)
				end
			end
			if best < BITE_REACH then
				bitSent = true
				snd.play("bite")
				if biteRemote then
					biteRemote:FireServer()
				end
			end
		end
	end
	if t >= clips.Attack.length - 0.03 then
		defendPause = rng:NextNumber(0.6, 1.2)
		playClip("Attack", 0, 0.2, 0.35)
		anim.speed = 0
	end
end

local function pivotTurn(pivot, angle)
	if math.abs(angle) < 1e-4 then
		return CFrame.new()
	end
	return CFrame.new(pivot) * CFrame.Angles(angle, 0, 0) * CFrame.new(-pivot)
end

RunService.PreRender:Connect(function(dt)
	dt = math.min(dt, 0.1)
	clock += dt
	stateTime += dt
	refreshFilter(dt)

	neckPitchGoal, neckYawGoal = 0, 0
	chewingGoal = 0
	local threat = senseThreat()
	local level = threatLevel(threat)
	local provokedRoot = readProvoked()
	-- (an arrow landed near it: it runs for the water)
	local spookSpot, _, spookFrom = Relocate.claim(model, position)
	if spookSpot and not provokedRoot and state ~= "defend" and state ~= "flee" and state ~= "hideDive" then
		startFlee({ Position = spookFrom, Parent = workspace })
	end

	if provokedRoot and state ~= "defend" and state ~= "flee" and state ~= "hideDive" then
		if not swimming and flatDist(position, provokedRoot.Position) < 2.2 then
			startDefend(provokedRoot)
		else
			startFlee(provokedRoot)
		end
	elseif level >= 2 and (state == "land" or state == "water") then
		if not swimming and threat.dist < 1.8 and distToWater() > 8 and lie > 0.5 then
			-- caught lying down with nowhere to go
			startDefend(threat.root)
		else
			startFlee(threat.root)
		end
	end
	if state == "land" and action ~= "alert" then
		poseRate = 2.5
	end

	if state == "land" then
		updateLand(dt, threat, level)
	elseif state == "water" then
		updateWater(dt, threat, level)
	elseif state == "flee" then
		updateFlee(dt, threat)
	elseif state == "hideDive" then
		updateHideDive(dt, threat)
	elseif state == "defend" then
		updateDefend(dt, threat)
	end

	-- height: walking on the ground, or swimming with just the head out / diving below
	local g, hit, s, depth = sampleSpot(position.X, position.Z, position.Y)
	local wasSwimming = swimming
	-- no ground under it at all (streamed out while nobody is near): keep what it was doing
	if g then
		-- a little hysteresis so a ledge right at swimming depth doesn't flip it between wading and swimming
		swimming = depth > (swimming and SWIM_DEPTH - 0.3 or SWIM_DEPTH)
	end
	-- a sudden drop of several studs means the ground there isn't loaded (streaming), not a real hole
	if g and (swimming or position.Y - g < 4) then
		if swimming then
			local centre = s - (diving and DIVE_DEPTH or FLOAT_DEPTH)
			centre = math.max(centre, g + 0.9)
			position = Vector3.new(position.X, damp(position.Y, centre - BODY_UP, diving and 3 or 6, dt), position.Z)
		else
			position = Vector3.new(position.X, damp(position.Y, g, wasSwimming and 8 or 16, dt), position.Z)
			groundUp = groundUp:Lerp(hit.Normal.Y > 0.5 and hit.Normal or Vector3.yAxis, math.min(1, dt * 6)).Unit
		end
	end
	if swimming then
		groundUp = groundUp:Lerp(Vector3.yAxis, math.min(1, dt * 4)).Unit
		settle()
	end

	lie = damp(lie, lieGoal, poseRate * 0.8, dt)
	sit = damp(sit, sitGoal, poseRate, dt)
	graze = damp(graze, grazeGoal, poseRate * 1.2, dt)
	chewing = damp(chewing, chewingGoal, 5, dt)
	bodyPitchGoal = 0
	if swimming and diving then
		bodyPitchGoal = -0.1
	end
	bodyPitch = damp(bodyPitch, bodyPitchGoal, 5, dt)
	if swimming and not diving then
		-- chin up so the nostrils clear the water
		neckPitchGoal = math.max(neckPitchGoal, 0.25)
	end
	if barkT >= 0 then
		barkT += dt
		neckPitchGoal = math.max(neckPitchGoal, 0.55)
		if barkT > 0.5 then
			barkT = -1
		end
	end
	neckPitch = damp(neckPitch, neckPitchGoal, 5, dt)
	neckYaw = damp(neckYaw, neckYawGoal, 3, dt)

	-- gait: walking clip paddles the legs in the water too; resting in the water uses the idle
	if state ~= "defend" then
		if swimming then
			if speed > 0.4 then
				playClip("Walk", 1, 0.4)
			elseif anim.name ~= "Idle" then
				playClip("Idle", 0.6, 0.5)
			end
			setGaitRate()
		elseif state == "land" then
			if speed > 0.25 and anim.name ~= "Walk" and anim.name ~= "Run" then
				playClip("Walk", 1, 0.3)
			elseif speed < 0.12 and anim.name == "Walk" then
				playClip("Idle", 1, 0.4)
			end
			setGaitRate()
		end
	end

	-- ear flicks now and then
	nextEar -= dt
	if nextEar <= 0 then
		nextEar = rng:NextNumber(2, 7)
		earT = 0
		earSide = rng:NextNumber() < 0.5 and 1 or -1
	end
	if earT >= 0 then
		earT += dt
		if earT > 0.3 then
			earT = -1
		end
	end

	local pose = clipPose(dt)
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

	-- lying on the belly: hind legs folded under, forearms resting on the ground in front
	if lie > 0.01 then
		both("Hip", "side", 0.9 * lie)
		both("Knee", "side", -1.6 * lie)
		both("Ankle", "side", 1 * lie)
		both("Shoulder", "side", -0.5 * lie)
		both("Elbow", "side", 1.8 * lie)
		both("Wrist", "side", -0.8 * lie)
	end
	-- sitting like a dog: rump on the ground, chest up on straight front legs
	if sit > 0.01 then
		both("Shoulder", "side", -SIT_PITCH * sit)
		both("Hip", "side", 0.5 * sit)
		both("Knee", "side", -1.4 * sit)
		both("Ankle", "side", 0.8 * sit)
	end
	-- grazing: nose down in the grass, front legs bent a little
	if graze > 0.01 then
		rot("Neck_M", "side", -1.2 * graze)
		rot("Head_M", "side", 0.4 * graze)
		both("Shoulder", "side", -0.4 * graze)
		both("Elbow", "side", 1.4 * graze)
		both("Wrist", "side", -0.7 * graze)
		both("Hip", "side", -GRAZE_PITCH * graze)
	end
	if chewing > 0.01 then
		rot("Jaw_M", "side", (0.05 + 0.05 * math.sin(clock * 9)) * chewing)
	end
	if barkT >= 0 and barkT > 0.1 and barkT < 0.35 then
		rot("Jaw_M", "side", 0.3)
	end
	if earT >= 0 then
		rot(earSide > 0 and "Ear1_L" or "Ear1_R", "fwd", math.sin(earT / 0.3 * math.pi) * 0.5 * earSide)
	end
	if math.abs(neckPitch) > 0.002 or math.abs(neckYaw) > 0.002 then
		rot("Neck_M", "side", neckPitch * 0.6)
		rot("Head_M", "side", neckPitch * 0.4)
		rot("Neck_M", "up", neckYaw * 0.6)
		rot("Head_M", "up", neckYaw * 0.4)
	end
	for name, bone in pairs(allBones) do
		bone.Transform = pose[name] or CFrame.new()
	end

	local up = groundUp
	local f = facing - up * facing:Dot(up)
	f = f.Magnitude > 0.01 and f.Unit or facing
	local right = f:Cross(up)
	local targetRot = CFrame.fromMatrix(Vector3.zero, right, up, -f)
	renderRot = renderRot:Lerp(targetRot, 1 - math.exp(-8 * dt))
	renderPos = renderPos:Lerp(position, 1 - math.exp(-18 * dt))
	local stance = CFrame.new(0, -LIE_DROP * lie, 0) * pivotTurn(SIT_PIVOT, SIT_PITCH * sit) * pivotTurn(GRAZE_PIVOT, GRAZE_PITCH * graze + bodyPitch)
	body.CFrame = (CFrame.new(renderPos) * renderRot * CFrame.new(0, BODY_UP, 0) * stance) + Vector3.yAxis * GroundContact.offset(model)

	snd.update(level)
	local doing = state .. ":" .. action
	if doing ~= lastDoing then
		lastDoing = doing
		model:SetAttribute("Doing", doing)
	end
end)
