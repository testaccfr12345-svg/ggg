-- (keeps its drawn body on the ground once it keeps still: asleep, lying, sitting, standing - AnimalGroundContact)
local GroundContact = require(game:GetService("ReplicatedStorage"):WaitForChild("AnimalGroundContact"))
-- (shot from far away: it runs off and settles somewhere new; a leg shot: it limps - AnimalRelocate)
local Relocate = require(game:GetService("ReplicatedStorage"):WaitForChild("AnimalRelocate"))
local RunService = game:GetService("RunService")
local Players = game:GetService("Players")

local model = script.Parent
local body = model:WaitForChild("Beaver")

local BODY_UP = 1.12
local FLOAT_DEPTH = 0.15
local DIVE_DEPTH = 2.6
local SWIM_DEPTH = 1.25
local WALK_SPEED = 1.9
local RUN_SPEED = 5.5
local SWIM_SPEED = 3
local DIVE_SPEED = 5.5
local WALK_STRIDE = 1.9
local RUN_STRIDE = 5
local LAND_RANGE = 35
local SIT_PITCH = 1
local SIT_PIVOT = Vector3.new(0, -1.12, 0.5)
local CROUCH_SPEED = 9
local BITE_REACH = 1
local WARY_TIME = 40

local rng = Random.new()

-- ============================================================================================
-- SOUNDS (2026-11-21, made with ElevenLabs - files in "Sounds/Beaver", measured against real beaver recordings;
-- ids are the uploaded Roblox audio, "rbxassetid://0" = not uploaded yet: skipped). start / stop = the part of the
-- file that is the sound, vol = loudness (vol * 0.5 is used), rate = played faster / slower. A nervous whiny moan
-- when it notices someone close and as it runs, the tail slap's crack and splash on the water, a hiss when
-- cornered, a pained squealing grunt when hit.
-- ============================================================================================
local BEAVER_SOUNDS = {
	alert = { { id = "rbxassetid://118103953267699", start = 0.25, stop = 1.85, vol = 3.6, rate = 0.92 }, { id = "rbxassetid://92016975741280", start = 0.25, stop = 1.65, vol = 7 } },
	slap = { { id = "rbxassetid://115810253687033", start = 0, stop = 0.6, vol = 2 } },
	hiss = {  },
	hurt = { { id = "rbxassetid://120623778201564", start = 0.05, stop = 0.8, vol = 1.4 }, { id = "rbxassetid://106515318637273", start = 0.1, stop = 0.85, vol = 2.1 } },
}
-- how far each carries (studs): the tail slap a long way (it is the alarm for the whole pond)
local BEAVER_SOUND_RANGE = { alert = 45, slap = 120, hiss = 45, hurt = 80 }
-- the voice: one at a time (hurt > hiss > alert); the slap goes alongside
local BEAVER_VOICE = { hurt = 3, hiss = 2, alert = 1 }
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
	local folder = model:WaitForChild("BeaverClips", 10)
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
	-- not just anything below (the baseplate under the island would count and the beaver would snap into it)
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
local mediumLimit = rng:NextNumber(40, 90)
local threatRoot = nil
local waryUntil = -1000
local entryGoal = nil
local entryTries = 0
local alertTime = 0
local bitSent = false
local defendPause = 0
local shallowTime = 0
local gnawTree = nil
local lastDoing = nil
local renderPos = position
local renderRot = body.CFrame.Rotation
local groundUp = Vector3.yAxis
local sit, sitGoal = 0, 0
local swim = 0
local bodyPitch, bodyPitchGoal = 0, 0
local neckPitch, neckPitchGoal = 0, 0
local neckYaw, neckYawGoal = 0, 0
local armMode = "none"
local arms, armsGoal = 0, 0
local gnawing, gnawingGoal = 0, 0
local slapT = -1
local kickPhase = 0
local nextChips = 0
local biteRemote = model:WaitForChild("Bite", 10)

-- splashes and wood chips (client-only particles in a Terrain attachment)
local fxAttach = Instance.new("Attachment")
fxAttach.Name = "BeaverFX"
fxAttach.Parent = workspace.Terrain
local splash = Instance.new("ParticleEmitter")
splash.Texture = "rbxasset://textures/particles/smoke_main.dds"
splash.Color = ColorSequence.new(Color3.fromRGB(225, 240, 255))
splash.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.5), NumberSequenceKeypoint.new(1, 0.1) })
splash.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.15), NumberSequenceKeypoint.new(1, 1) })
splash.Lifetime = NumberRange.new(0.4, 0.8)
splash.Speed = NumberRange.new(7, 13)
splash.SpreadAngle = Vector2.new(35, 35)
splash.Acceleration = Vector3.new(0, -35, 0)
splash.EmissionDirection = Enum.NormalId.Top
splash.Rate = 0
splash.Parent = fxAttach
local chips = Instance.new("ParticleEmitter")
chips.Texture = "rbxasset://textures/particles/smoke_main.dds"
chips.Color = ColorSequence.new(Color3.fromRGB(196, 160, 110))
chips.Size = NumberSequence.new(0.12)
chips.Lifetime = NumberRange.new(0.5, 0.9)
chips.Speed = NumberRange.new(2, 4)
chips.SpreadAngle = Vector2.new(60, 60)
chips.Acceleration = Vector3.new(0, -25, 0)
chips.Rate = 0
chips.Parent = fxAttach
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

-- ---- sounds: a few ready Sound objects on the beaver (loaded at the start, reused - they play on the exact frame)
local snd = { pool = {}, voice = { untilT = 0 }, hitSeen = model:GetAttribute("AttackUntil"), lastLevel = 0, nextAlert = 0, lastState = "" }
do
	local preload = {}
	for kind, list in pairs(BEAVER_SOUNDS) do
		snd.pool[kind] = {}
		local range = BEAVER_SOUND_RANGE[kind] or 40
		for _, e in ipairs(list) do
			if e.id and e.id ~= "rbxassetid://0" then
				local att = Instance.new("Attachment")
				att.Name = "Sound_" .. kind
				att.Parent = body
				local so = Instance.new("Sound")
				so.SoundId = e.id
				so.RollOffMode = Enum.RollOffMode.LinearSquare
				so.RollOffMinDistance = math.min(12, range * 0.25)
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
function snd.play(kind, volMul, where)
	local list = snd.pool[kind]
	if not list or #list == 0 then
		return
	end
	where = where or (body.Position + facing * 0.8)
	local cam = workspace.CurrentCamera
	if cam and (cam.CFrame.Position - where).Magnitude > (BEAVER_SOUND_RANGE[kind] or 40) then
		return
	end
	local prio = BEAVER_VOICE[kind]
	local v = snd.voice
	if prio and clock < v.untilT + 0.1 then
		if v.snd and prio > (BEAVER_VOICE[v.kind] or 0) then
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
	so.PlaybackSpeed = (e.rate or 1) * rng:NextNumber(0.94, 1.06)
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
-- once a frame: the pained grunt when hit; the nervous moan as it notices someone close (not too often) and as it
-- runs for the water; the hiss when it turns on someone
function snd.update(level)
	local hb = model:GetAttribute("AttackUntil")
	if hb ~= snd.hitSeen then
		if typeof(hb) == "number" and (typeof(snd.hitSeen) ~= "number" or hb > snd.hitSeen) then
			snd.play("hurt")
		end
		snd.hitSeen = hb
	end
	if level >= 1 and snd.lastLevel == 0 and (state == "land" or state == "water") and clock >= snd.nextAlert then
		snd.nextAlert = clock + rng:NextNumber(6, 10)
		snd.play("alert", 0.85)
	end
	snd.lastLevel = level
	if state ~= snd.lastState then
		if state == "flee" then
			snd.play("alert")
		elseif state == "defend" then
			snd.play("hiss")
		end
		snd.lastState = state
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

-- 0 calm, 1 noticed, 2 leave now
local function threatLevel(threat)
	if not threat then
		return 0
	end
	local wary = clock < waryUntil and 1.3 or 1
	local d = threat.dist
	if d < 2.5 then
		return 2
	end
	if swimming then
		if threat.swimming and d < 14 * wary then
			return 2
		end
		if (threat.moving > 2 and d < 10 * wary) or (threat.approach > 4 and d < 14 * wary) then
			return 2
		end
		return d < 22 and 1 or 0
	end
	if threat.crouch then
		if (threat.moving > 1 and d < 4 * wary) or (threat.approach > 2 and d < 6 * wary) then
			return 2
		end
		return d < 8 and 1 or 0
	end
	if (threat.moving > 2 and d < 8 * wary) or (threat.approach > 4 and d < 13 * wary) or (threat.moving > 19 and d < 18 * wary) then
		return 2
	end
	return d < 16 and 1 or 0
end

-- one step of movement over land or water; walls are slid along; deep water only when allowed
local function tryStep(dir, dist, allowWater)
	local wall = workspace:Raycast(position + Vector3.new(0, 0.8, 0), dir * (dist + 2.4), dryParams)
	if wall and wall.Normal.Y < 0.5 then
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
		-- steep banks are fine going down into the water (it slides or plunges in), not for climbing
		local steep = hit.Normal.Y < 0.5 and not (allowWater and g - position.Y <= 0.3)
		if steep or g - position.Y > 1.9 or position.Y - g > 2.5 then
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

-- trees to gnaw: models with tree-like names (or tag "BeaverTree") close to the water
local function findTrees()
	local list = {}
	for _, inst in ipairs(workspace:GetChildren()) do
		local n = inst.Name:lower()
		if inst:IsA("Model") and (inst:HasTag("BeaverTree") or n:find("tree") or n:find("birch") or n:find("aspen") or n:find("willow") or n:find("maple") or n:find("pine") or n:find("oak") or n:find("poplar")) then
			local pivot = inst:GetPivot().Position
			if flatDist(pivot, home) < LAND_RANGE + 15 then
				local g = groundAt(pivot.X, pivot.Z, pivot.Y + 10)
				if g then
					local probe = RaycastParams.new()
					probe.FilterType = Enum.RaycastFilterType.Include
					probe.FilterDescendantsInstances = { inst }
					for k = 0, 7 do
						local dir = Vector3.new(math.cos(k * math.pi / 4), 0, math.sin(k * math.pi / 4))
						local from = Vector3.new(pivot.X, g + 1.6, pivot.Z) + dir * 8
						local hit = workspace:Raycast(from, -dir * 8, probe)
						if hit then
							table.insert(list, { tree = inst, bark = hit.Position, out = dir })
						end
					end
				end
			end
		end
	end
	return list
end
local gnawSpots = findTrees()
-- how far in front of the hind feet the mouth is when sitting up
local GNAW_STANDOFF = 1.3

local function pickLandTarget(avoidPos)
	local best, bestScore = nil, -math.huge
	for _ = 1, 8 do
		local d = rotateFlat(facing, rng:NextNumber(-2.2, 2.2))
		local len = rng:NextNumber(3, 9)
		if pathClear(d, len, false) then
			local p = position + d * len
			local e = nearestEntry()
			local wd = e and flatDist(p, e.land) or 0
			local score = rng:NextNumber(0, 2) - math.max(0, wd - LAND_RANGE) * 0.5
			if avoidPos then
				score += math.clamp(flatDist(p, avoidPos) - flatDist(position, avoidPos), -4, 4)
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
		local len = rng:NextNumber(6, 18)
		if pathClear(d, len, true) then
			local p = position + d * len
			local g, _, s, depth = sampleSpot(p.X, p.Z, position.Y)
			if g and depth > SWIM_DEPTH + 0.5 then
				local score = rng:NextNumber(0, 2) - math.max(0, flatDist(p, home) - 60) * 0.3 + math.min(depth, 6) * 0.25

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
		-- still turning away from whatever is in front of it (a tree it was gnawing, a bank): not stuck yet
		if math.abs(signedAngle(facing, to.Unit)) > 0.4 then
			speed = damp(speed, 0, 8, dt)
			return false
		end
		return true, true
	end
	return false
end


local function gaitClip(spd)
	if spd > 3.5 then
		playClip("Run", 1, 0.2)
	else
		playClip("Walk", 1, 0.25)
	end
end

local function setGaitRate()
	if anim.name == "Walk" then
		anim.speed = math.clamp(speed / WALK_STRIDE, 0.4, 1.8)
	elseif anim.name == "Run" then
		anim.speed = math.clamp(speed / RUN_STRIDE, 0.6, 1.8)
	end
end

local function startLand()
	setState("land")
	action = "rest"
	actionLeft = rng:NextNumber(1, 3)
	sitGoal = 0
	playClip("Idle", 1, 0.3)
end

local function startWater()
	setState("water")
	action = "cruise"
	moveTarget = pickSwimTarget()
	actionLeft = 12
	diving = false
end

local function pickLandAction(threat)
	if mediumTime > mediumLimit and #entries == 0 then
		-- no water anywhere near: it just carries on with life on land
		mediumTime = 0
	end
	if mediumTime > mediumLimit then


		action = "toWater"
		entryGoal = nearestEntry()
		actionLeft = 40
		sitGoal = 0
		playClip("Walk", 1, 0.3)
		return
	end
	local r = rng:NextNumber()
	sitGoal = 0
	armMode = "none"
	if r < 0.3 and #gnawSpots > 0 then
		-- head for a tree near the water to gnaw on
		local spot = gnawSpots[rng:NextInteger(1, #gnawSpots)]
		action = "toTree"
		gnawTree = spot
		moveTarget = spot.bark + spot.out * GNAW_STANDOFF
		actionLeft = 40
		playClip("Walk", 1, 0.3)
	elseif r < 0.52 then
		action = "eat"
		actionLeft = rng:NextNumber(6, 14)
		sitGoal = 1
		armMode = "eat"
		playClip("Idle", 1, 0.4)
	elseif r < 0.66 then
		action = "groom"
		actionLeft = rng:NextNumber(4, 9)
		sitGoal = 1
		armMode = "groom"
		playClip("Idle", 1, 0.4)
	elseif r < 0.88 then
		local target = pickLandTarget(threat and threat.root.Position)
		if target then
			action = "walk"
			moveTarget = target
			actionLeft = 15
			playClip("Walk", 1, 0.3)
		else
			action = "rest"
			actionLeft = rng:NextNumber(2, 5)
			playClip("Idle", 1, 0.3)
		end
	else
		action = "rest"
		actionLeft = rng:NextNumber(3, 7)
		playClip("Idle", 1, 0.3)
	end
end

local function pickWaterAction(threat)
	if mediumTime > mediumLimit and #entries > 0 then
		action = "haulOut"
		local e = entries[rng:NextInteger(1, #entries)]
		entryGoal = { land = e.land, water = e.water, dir = e.dir }

		local closest = nearestEntry()
		if closest and flatDist(position, entryGoal.water) > 60 then
			entryGoal = closest
		end
		actionLeft = 60
		diving = false
		return
	end
	local r = rng:NextNumber()
	if r < 0.55 then
		action = "cruise"
		moveTarget = pickSwimTarget(threat and threat.root.Position)
		actionLeft = 14
		diving = false
	elseif r < 0.8 then
		action = "float"
		actionLeft = rng:NextNumber(3, 8)
		diving = false
	else
		-- a feeding dive: down for a while, then back up
		action = "dive"
		moveTarget = pickSwimTarget(threat and threat.root.Position)
		actionLeft = rng:NextNumber(6, 14)
		diving = true
	end
end

local function startFlee(root)
	threatRoot = root
	waryUntil = clock + WARY_TIME
	sitGoal = 0
	armMode = "none"
	if swimming then
		setState("slap")
		slapT = 0
		speed = 0
		return
	end
	entryGoal = nearestEntry(root.Position)
	setState("flee")
	playClip("Run", 1, 0.15)
end

local function startDefend(root)
	threatRoot = root
	waryUntil = clock + WARY_TIME
	sitGoal = 0
	armMode = "none"
	bitSent = false
	setState("defend")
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

local function updateLand(dt, threat, level)
	mediumTime += dt
	if level == 1 and action ~= "toWater" then
		-- stops, rises a little and sniffs the air toward the player; if it keeps bothering it, heads for the water
		alertTime += dt
		speed = damp(speed, 0, 8, dt)
		if action ~= "alert" then
			action = "alert"
			playClip("Idle", 1, 0.3)
		end
		sitGoal = 0.55
		armMode = "none"
		local toT = flatOf(threat.root.Position - position)
		facing = turnToward(facing, toT, 2 * dt)
		neckPitchGoal = 0.35
		if alertTime > rng:NextNumber(3, 5) then
			alertTime = 0
			action = "toWater"
			actionLeft = 40
			entryTries = 0
			entryGoal = nearestEntry(threat.root.Position)
			sitGoal = 0
			playClip("Walk", 1, 0.3)
		end
		return
	elseif action == "alert" then
		alertTime = 0
		action = "rest"
		actionLeft = rng:NextNumber(1, 2)
		sitGoal = 0
	end
	actionLeft -= dt
	if action == "walk" or action == "toTree" then
		local arrived, blocked = moveToward(moveTarget, WALK_SPEED, dt, false)
		setGaitRate()
		if action == "toTree" and (arrived or blocked) and flatDist(position, moveTarget) < 1.5 then
			action = "gnaw"
			actionLeft = rng:NextNumber(8, 20)
			sitGoal = 1
			armMode = "gnaw"
			speed = 0
			playClip("Idle", 1, 0.4)
		elseif arrived or blocked or actionLeft <= 0 then
			pickLandAction(threat)
		end
		return
	elseif action == "toWater" then
		if not entryGoal then
			entryGoal = nearestEntry()
		end
		if not entryGoal then
			pickLandAction(threat)
			return
		end
		if flatDist(position, entryGoal.land) < 1 then
			entryGoal.reached = true
		end
		local target = entryGoal.reached and entryGoal.water or entryGoal.land
		local _, blocked = moveToward(target, WALK_SPEED * 1.2, dt, true)
		setGaitRate()
		if swimming then
			entryTries = 0
			burst(splash, position + Vector3.new(0, BODY_UP + 0.3, 0) + facing * 1.5, 12)
			mediumTime = 0
			mediumLimit = rng:NextNumber(40, 90)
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
				entryTries = 0
				entryGoal = nil
				pickLandAction(threat)
			end
		end
		return
	end
	speed = damp(speed, 0, 8, dt)
	if action == "gnaw" and gnawTree then
		facing = turnToward(facing, flatOf(gnawTree.bark - position), 3 * dt)
		gnawingGoal = 1
		neckYawGoal = math.sin(clock * 2.3) * 0.25
		nextChips -= dt
		if nextChips <= 0 then
			nextChips = rng:NextNumber(0.3, 0.8)
			burst(chips, gnawTree.bark + Vector3.new(0, -0.2, 0), rng:NextInteger(2, 5))
		end
	elseif action == "eat" then
		gnawingGoal = 0.6
	elseif action == "groom" then
		neckPitchGoal = -0.35
	end
	if actionLeft <= 0 then
		gnawTree = nil
		pickLandAction(threat)
	end
end

local function updateWater(dt, threat, level)
	mediumTime += dt
	if level == 1 and not diving then
		-- floats facing the player, head up, watching
		speed = damp(speed, 0, 3, dt)
		facing = turnToward(facing, flatOf(threat.root.Position - position), 1.5 * dt)
		neckPitchGoal = 0.5
		return
	end
	actionLeft -= dt
	if action == "cruise" or action == "dive" then
		if not moveTarget then
			moveTarget = pickSwimTarget()
		end
		if moveTarget then
			local arrived, blocked = moveToward(moveTarget, diving and DIVE_SPEED * 0.6 or SWIM_SPEED, dt, true, 1.6)
			if arrived or blocked then
				moveTarget = pickSwimTarget()
			end
		end
		if actionLeft <= 0 then
			diving = false
			pickWaterAction(threat)
		end
	elseif action == "float" then
		speed = damp(speed, 0, 2, dt)
		neckPitchGoal = 0.3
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
		local arrived, blocked = moveToward(target, SWIM_SPEED, dt, true, 1.8)
		if not swimming then
			mediumTime = 0
			mediumLimit = rng:NextNumber(40, 90)
			startLand()
			action = "groom"
			actionLeft = rng:NextNumber(3, 6)
			sitGoal = 1
			armMode = "groom"
		elseif blocked or actionLeft <= 0 or (arrived and target == entryGoal.land) then
			entryGoal = nil
			pickWaterAction(threat)
		end
	end
end

local function updateFlee(dt, threat)
	local threatPos = threatRoot and threatRoot.Parent and threatRoot.Position or (position - facing * 10)
	if swimming then
		burst(splash, position + Vector3.new(0, BODY_UP + 0.3, 0) + facing * 1.5, 16)
		setState("slap")
		slapT = 0
		return
	end
	if not entryGoal then
		entryGoal = nearestEntry(threatPos)
	end
	if not entryGoal then
		-- no water to escape to: shuffles off on land, and only stands its ground if caught
		if flatDist(position, threatPos) < 3 then
			startDefend(threatRoot)
			return
		end
		moveToward(position + flatOf(position - threatPos) * 6, RUN_SPEED, dt, false, 6)
		if anim.name ~= "Run" then
			playClip("Run", 1, 0.15)
		end
		setGaitRate()
		if stateTime > 4 and flatDist(position, threatPos) > 10 then
			startLand()
		end
		return
	end

	if flatDist(position, entryGoal.land) < 1.2 then
		entryGoal.reached = true
	end
	local target = entryGoal.reached and entryGoal.water or entryGoal.land
	-- cornered: the player stands in the way it has to run (measured toward where it's heading next, and not
	-- when the player is overlapping it - then their direction means nothing)
	local toT = flatOf(threatPos - position)
	local toE = flatOf(target - position)
	local dT = flatDist(position, threatPos)
	if dT < 3.5 and dT > 0.9 and toT:Dot(toE) > 0.5 then
		startDefend(threatRoot)
		return
	end
	local _, blocked = moveToward(target, RUN_SPEED, dt, true, 6)

	if anim.name ~= "Run" then
		playClip("Run", 1, 0.15)
	end
	setGaitRate()
	if blocked and stateTime > 0.5 then
		entryGoal = nearestEntry(threatPos)
		if flatDist(position, threatPos) < 4 then
			startDefend(threatRoot)
		end
	end
end

local function updateSlap(dt, threat)
	-- tail slap on the water, then dive and swim off underwater
	speed = damp(speed, 0, 6, dt)
	slapT += dt
	if slapT >= 0.32 and slapT - dt < 0.32 then
		burst(splash, position + Vector3.new(0, BODY_UP, 0) - facing * 2.2, 30)
		snd.play("slap", 1, position + Vector3.new(0, BODY_UP, 0) - facing * 2.2)
	end
	if slapT > 0.55 then
		local threatPos = threatRoot and threatRoot.Parent and threatRoot.Position or (position - facing * 10)
		slapT = -1
		diving = true
		moveTarget = pickSwimTarget(threatPos)
		setState("hideDive", rng:NextNumber(6, 12))
	end
end

local function updateHideDive(dt, threat)
	local threatPos = threatRoot and threatRoot.Parent and threatRoot.Position or (position - facing * 10)
	diving = true
	if not moveTarget or flatDist(position, moveTarget) < 1.5 then
		moveTarget = pickSwimTarget(threatPos)
	end
	if moveTarget then
		local arrived, blocked = moveToward(moveTarget, DIVE_SPEED, dt, true, 2.5)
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
	if stateLeft <= 0 and (not threat or threat.dist > 12) then
		diving = false
		setState("water")
		action = "float"
		actionLeft = rng:NextNumber(3, 6)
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
		-- between bites: holds its ground, teeth bared
		defendPause -= dt
		neckPitchGoal = 0.2
		if defendPause <= 0 then
			if threat and threat.dist < 3.5 then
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
	if t > 0.5 and t < 0.95 and threat and threat.dist > 1.8 then
		-- lunges into the bite
		moveFlat(facing, math.min(threat.dist - 1.8, 4 * dt), false)
	end
	if not bitSent and threat and threat.player == localPlayer and t > 0.55 and t < 1.05 then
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
				if biteRemote then
					biteRemote:FireServer()
				end
			end
		end
	end
	if t >= clips.Attack.length - 0.03 then
		defendPause = rng:NextNumber(2, 3.5)

		playClip("Attack", 0, 0.2, 0.35)
		anim.speed = 0
	end
end

RunService.PreRender:Connect(function(dt)
	dt = math.min(dt, 0.1)
	clock += dt
	stateTime += dt
	refreshFilter(dt)

	neckPitchGoal, neckYawGoal = 0, 0
	gnawingGoal = 0
	local threat = senseThreat()
	local level = threatLevel(threat)
	local provokedRoot = readProvoked()
	-- (an arrow landed near it: it runs for the water)
	local spookSpot, _, spookFrom = Relocate.claim(model, position)
	if spookSpot and not provokedRoot and state ~= "defend" and state ~= "flee" and state ~= "slap" and state ~= "hideDive" then
		startFlee({ Position = spookFrom, Parent = workspace })
	end

	if provokedRoot and state ~= "defend" and state ~= "flee" and state ~= "slap" and state ~= "hideDive" then
		if not swimming and flatDist(position, provokedRoot.Position) < 4 then
			startDefend(provokedRoot)
		else
			startFlee(provokedRoot)
		end
	elseif level >= 2 and (state == "land" or state == "water") then
		if not swimming and threat.dist < 3 and distToWater() > 6 then
			startDefend(threat.root)
		else
			startFlee(threat.root)
		end
	end

	snd.update(level)
	if state == "land" then
		updateLand(dt, threat, level)
	elseif state == "water" then
		updateWater(dt, threat, level)
	elseif state == "flee" then
		updateFlee(dt, threat)
	elseif state == "slap" then
		updateSlap(dt, threat)
	elseif state == "hideDive" then
		updateHideDive(dt, threat)
	elseif state == "defend" then
		updateDefend(dt, threat)
	end

	-- height: walking on the ground, or floating with the back awash / diving below
	local g, hit, s, depth = sampleSpot(position.X, position.Z, position.Y)
	local wasSwimming = swimming
	-- no ground under it at all (streamed out while nobody is near): keep what it was doing
	if g then
		swimming = depth > SWIM_DEPTH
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
	end
	if swimming then
		sitGoal = 0
	end

	swim = damp(swim, swimming and 1 or 0, 5, dt)
	sit = damp(sit, sitGoal, 3, dt)
	local armTarget = (armMode ~= "none" and sit > 0.5) and 1 or 0
	arms = damp(arms, armTarget, 4, dt)
	gnawing = damp(gnawing, gnawingGoal, 5, dt)
	bodyPitchGoal = 0
	if swimming and diving then
		bodyPitchGoal = -0.12
	end
	if state == "slap" then
		bodyPitchGoal = slapT > 0.25 and -0.6 or 0.1
	end
	bodyPitch = damp(bodyPitch, bodyPitchGoal, 5, dt)
	if swimming and not diving then
		neckPitchGoal = math.max(neckPitchGoal, 0.3)
	end
	neckPitch = damp(neckPitch, neckPitchGoal, 4, dt)
	neckYaw = damp(neckYaw, neckYawGoal, 3, dt)
	if speed > 0.3 and swimming then
		kickPhase += dt * (3 + speed * 1.2)
	end

	-- the beaver is never in a swim pose while walking, so the clips handle land and the code handles water
	if swimming and anim.name ~= "Idle" and state ~= "defend" then
		playClip("Idle", 0.5, 0.3)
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

	-- sitting up on the tail: body tipped back over the hind feet, legs and tail kept on the ground
	if sit > 0.01 then
		local a = SIT_PITCH * sit
		rot("Hip_L", "side", -a)
		rot("Hip_R", "side", -a)
		rot("Tail0_M", "side", -1.75 * sit)
		rot("Tail1_M", "side", 0.15 * sit)
		rot("Neck_M", "side", -0.45 * sit)
	end
	if arms > 0.01 then
		local sh, el = 2 * arms, -0.75 * arms
		if armMode == "groom" then
			-- combing the belly and chest fur with the front claws
			local stroke = 0.5 + 0.5 * math.sin(clock * 5)
			sh = (1.2 + 0.8 * stroke) * arms
			el = -0.4 * arms
			rot("Neck_M", "side", -0.3 * arms)
		elseif armMode == "eat" then
			-- turning a stick in the paws like corn on the cob
			sh += math.sin(clock * 1.7) * 0.12 * arms
		end
		rot("Shoulder_L", "side", sh)
		rot("Shoulder_R", "side", sh)
		rot("Elbow_L", "side", el)
		rot("Elbow_R", "side", el)
	end
	if gnawing > 0.01 then
		local chew = math.sin(clock * 22)
		rot("Jaw_M", "side", (0.08 + 0.08 * chew) * gnawing)
		rot("Head_M", "side", math.sin(clock * 11) * 0.06 * gnawing)
	end
	-- swimming: front paws tucked to the chest, webbed hind feet kicking in turn, tail trailing as a rudder
	if swim > 0.01 then
		local k = math.sin(kickPhase)
		rot("Hip_L", "side", (-0.9 + 0.45 * k) * swim)
		rot("Hip_R", "side", (-0.9 - 0.45 * k) * swim)
		rot("Knee_L", "side", 0.35 * math.max(0, -k) * swim)
		rot("Knee_R", "side", 0.35 * math.max(0, k) * swim)
		rot("Shoulder_L", "side", -1.1 * swim)
		rot("Shoulder_R", "side", -1.1 * swim)
		rot("Elbow_L", "side", 0.8 * swim)
		rot("Elbow_R", "side", 0.8 * swim)
		rot("Tail0_M", "side", (-0.35 + math.sin(kickPhase * 0.5) * 0.06) * swim)
	end
	if slapT >= 0 then
		-- tail lifted high, then brought down hard on the water
		local lift = slapT < 0.28 and smooth(slapT / 0.28) or math.max(0, 1 - (slapT - 0.28) / 0.06)
		rot("Tail0_M", "side", -1.3 * lift + (slapT > 0.32 and 0.3 or 0))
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
	local tilt = CFrame.new(SIT_PIVOT) * CFrame.Angles(SIT_PITCH * sit + bodyPitch, 0, 0) * CFrame.new(-SIT_PIVOT)
	body.CFrame = (CFrame.new(renderPos) * renderRot * CFrame.new(0, BODY_UP, 0) * tilt) + Vector3.yAxis * GroundContact.offset(model)

	local doing = state .. ":" .. action
	if doing ~= lastDoing then
		lastDoing = doing
		model:SetAttribute("Doing", doing)
	end
end)
