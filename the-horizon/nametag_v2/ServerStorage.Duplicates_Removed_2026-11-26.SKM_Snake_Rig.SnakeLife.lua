-- (keeps its drawn body on the ground once it keeps still: asleep, lying, sitting, standing - AnimalGroundContact)
local GroundContact = require(game:GetService("ReplicatedStorage"):WaitForChild("AnimalGroundContact"))
-- (shot from far away: it runs off and settles somewhere new - AnimalRelocate)
local Relocate = require(game:GetService("ReplicatedStorage"):WaitForChild("AnimalRelocate"))
local RunService = game:GetService("RunService")
local Players = game:GetService("Players")

local model = script.Parent
local body = model:FindFirstChildWhichIsA("MeshPart") or model:WaitForChild("Null:snake")
local terrain = workspace.Terrain

local DS = 0.2
local BODY_Y = 0.16
local CRAWL_SPEED = 2.2
local FLEE_SPEED = 7
local HIT_FLEE_SPEED = 13
local HIT_SAFE_RANGE = 30
local NOTICE_RANGE = 14
local WARN_RANGE = 7
local STRIKE_RANGE = 2.2
local STRIKE_REACH = 1.9
local CROUCH_SPEED = 9
local CROUCH_NOTICE_RANGE = 7
local CROUCH_WARN_RANGE = 4.5
local NECK_LEN = 3.2
local COIL_HEAD_HEIGHT = 1.05
local ESCAPE_MIN, ESCAPE_MAX = 25, 35
local WANDER_RADIUS = 22
local DEFAULT_TERRITORY = 70
local BITE_COOLDOWN = 1.4
local BITE_KNOCK = 5
local STRIKE_CONTACT = 0.15
local BITE_TOUCH = 0.15
local SNOUT_AHEAD = 0.75
local LEAVE_MARGIN = 1.5
local LEAVE_TIME = 0.6
local LOOK_AWAY_TIME = 0.8
local REST_MIN, REST_MAX = 6, 16

local rng = Random.new()

-- ============================================================================================
-- SOUNDS (2026-11-21, made with ElevenLabs - files in "Sounds/Snake", measured against a real snake: the hiss is one
-- steady breathed exhale, rising in over ~1 s, then holding bright at ~6.5-7.2 kHz with under 10% of it below 2 kHz;
-- ids are the uploaded Roblox audio, "rbxassetid://0" = not uploaded yet: skipped). start / stop = the part of the file
-- that is the sound, vol = loudness (vol * 0.5 is used), rate = played faster / slower. The warning hiss while it is
-- coiled up at someone, a sharp hiss-whoosh as it strikes, the bite landing (the chimp's smash), a sudden explosive
-- hiss when hit, the body rustling through the grass as it flees. One voice at a time: a voice that cuts in stops
-- the old one first (the strike cuts the warning hiss short).
-- ============================================================================================
local SNAKE_SOUNDS = {
	hiss = { { id = "rbxassetid://106909338950061", start = 0.12, stop = 1.85, vol = 18, rate = 1.1 }, { id = "rbxassetid://121467682601380", start = 0.12, stop = 1.75, vol = 13 }, { id = "rbxassetid://105743316702735", start = 0.18, stop = 1.85, vol = 15 } },
	strike = { { id = "rbxassetid://117602651126766", start = 0.1, stop = 0.32, vol = 2.5 }, { id = "rbxassetid://83188400059217", start = 0.02, stop = 0.22, vol = 2.1 }, { id = "rbxassetid://0", start = 0.08, stop = 0.32, vol = 2.4 } },
	bite = { { id = "rbxassetid://117625136831256", start = 0, stop = 0.45, vol = 1.8 }, { id = "rbxassetid://120123033627349", start = 0.25, stop = 0.65, vol = 1.2 } },
	hurt = { { id = "rbxassetid://84583293559014", start = 0.08, stop = 0.38, vol = 3.3, rate = 1.15 }, { id = "rbxassetid://76330874488150", start = 0.02, stop = 0.35, vol = 4.2, rate = 1.15 }, { id = "rbxassetid://112788950394627", start = 0.02, stop = 0.38, vol = 2.8, rate = 1.15 } },
	slither = { { id = "rbxassetid://0", start = 0.2, stop = 1.75, vol = 20 }, { id = "rbxassetid://0", start = 0.2, stop = 1.75, vol = 20 } },
}
-- how far each carries (studs)
local SNAKE_SOUND_RANGE = { hiss = 45, strike = 40, bite = 45, hurt = 55, slither = 28 }
-- the voice: one at a time (hurt > strike > hiss); the bite and the rustling go alongside
local SNAKE_VOICE = { hurt = 3, strike = 2, hiss = 1 }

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

local function rotateFlat(v, angle)
	return CFrame.Angles(0, angle, 0):VectorToWorldSpace(v)
end

local function turnToward(current, desired, maxAngle)
	local angle = math.atan2(current:Cross(desired).Y, current:Dot(desired))
	return rotateFlat(current, math.clamp(angle, -maxAngle, maxAngle))
end

local bones = {}
for _, bone in ipairs(body:GetDescendants()) do
	if bone:IsA("Bone") then
		bones[bone.Name] = bone
	end
end
local rootBone = bones.joint2_2
local headBone = bones.joint25
local jawBone = bones.joint27
local tongueBone = bones.joint30

local rootRest = body.CFrame:ToObjectSpace(rootBone.WorldCFrame)
local spine = {}
local function collectSpine(bone)
	local rest = body.CFrame:ToObjectSpace(bone.WorldCFrame)
	table.insert(spine, {
		bone = bone,
		s = rest.Z - rootRest.Z,
		offset = CFrame.new(rest.X, rest.Y, 0) * rest.Rotation,
	})
	for _, child in ipairs(bone:GetChildren()) do
		if child:IsA("Bone") and child ~= headBone then
			collectSpine(child)
		end
	end
end
collectSpine(rootBone)
local spineIndex = {}
for i, entry in ipairs(spine) do
	spineIndex[entry.bone] = i
end
local headRest = body.CFrame:ToObjectSpace(headBone.WorldCFrame)
local headS = headRest.Z - rootRest.Z
local headOffset = CFrame.new(headRest.X, headRest.Y, 0) * headRest.Rotation
local bodyS = -rootRest.Z

local length = 0
for _, entry in ipairs(spine) do
	length = math.max(length, entry.s)
end
local K = math.ceil(length / DS) + 1
local L = (K - 1) * DS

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

do
	local start = rootBone.WorldPosition
	local player = Players.LocalPlayer
	if player then
		task.spawn(function()
			pcall(function()
				player:RequestStreamAroundAsync(start, 10)
			end)
		end)
	end
	-- with streaming the terrain can arrive after this script starts; wait for the ground right under the body,
	-- not just anything below (the baseplate under the island would count and the animal would map an empty world)
	local deadline = os.clock() + 20
	while os.clock() < deadline do
		local hit = workspace:Raycast(start + Vector3.new(0, 4, 0), Vector3.new(0, -30, 0), solidParams)
		if hit and hit.Position.Y > start.Y - 8 then
			break
		end
		task.wait(0.3)
	end
end

local function groundY(p, fallback)
	local hit = workspace:Raycast(Vector3.new(p.X, p.Y + 2.5, p.Z), Vector3.new(0, -8, 0), solidParams)
	if hit then
		return hit.Position.Y, hit
	end
	return fallback, nil
end

local home = rootBone.WorldPosition
local localPlayer = Players.LocalPlayer
local clock = 0

local pts = {}
do
	local back = flatOf(body.CFrame.LookVector * -1)
	local side = back:Cross(Vector3.yAxis).Unit
	local headPos = rootBone.WorldPosition
	local lastY = headPos.Y - BODY_Y
	local bendSign = Random.new():NextNumber() < 0.5 and -1 or 1
	local prev = headPos
	local dir = back
	pts[1] = headPos
	for k = 2, K do
		local s = (k - 1) * DS
		local turn = bendSign * math.rad(7.5) * math.cos(s * math.pi * 2 / 6.5)
		dir = CFrame.Angles(0, turn, 0):VectorToWorldSpace(dir)
		local p = prev + dir * DS
		local y = groundY(p, lastY)
		lastY = y
		p = Vector3.new(p.X, y + BODY_Y, p.Z)
		pts[k] = p
		prev = p
	end
end

local history = {}
local headOdo = 0

local function setHistoryFromShape(flatten)
	history = {}
	headOdo = 0
	for k = K, 1, -1 do
		local p = pts[k]
		if flatten then
			p = Vector3.new(p.X, groundY(p, p.Y - BODY_Y) + BODY_Y, p.Z)
		end
		if #history > 0 then
			headOdo += (p - history[#history].p).Magnitude
		end
		table.insert(history, { p = p, odo = headOdo })
	end
end
setHistoryFromShape(true)

local function pushHead(p)
	local last = history[#history]
	local d = (p - last.p).Magnitude
	if d < 0.005 then
		return
	end
	headOdo += d
	table.insert(history, { p = p, odo = headOdo })
	while #history > 3 and headOdo - history[2].odo > L + 1 do
		table.remove(history, 1)
	end
end

local function sampleTrail(out)
	local idx = #history
	for k = 1, K do
		local want = headOdo - (k - 1) * DS
		while idx > 1 and history[idx - 1].odo >= want do
			idx -= 1
		end
		local a = history[idx]
		local b = history[idx - 1]
		if not b then
			local prev = history[idx + 1]
			local dir = prev and (a.p - prev.p) or Vector3.new(0, 0, 1)
			dir = dir.Magnitude > 0.001 and dir.Unit or Vector3.new(0, 0, 1)
			out[k] = a.p + dir * math.max(0, a.odo - want)
		else
			local span = a.odo - b.odo
			local f = span > 1e-4 and (a.odo - want) / span or 0
			out[k] = a.p:Lerp(b.p, math.clamp(f, 0, 1))
		end
	end
end

local function bezier(p0, p1, p2, p3, t)
	local u = 1 - t
	return p0 * (u * u * u) + p1 * (3 * u * u * t) + p2 * (3 * u * t * t) + p3 * (t * t * t)
end

local coil = nil

local COIL_R0, COIL_R1 = 1.15, 1.7

local function buildSpiral(base, aim, side)
	local right = aim:Cross(Vector3.yAxis).Unit * side
	local center = base - right * COIL_R0
	local spiral = {}
	local angle = math.pi / 2
	local s = NECK_LEN
	local cy = groundY(base, base.Y - BODY_Y)
	while s <= L + DS do
		local r = COIL_R0 + (COIL_R1 - COIL_R0) * math.clamp((s - NECK_LEN) / (L - NECK_LEN), 0, 1)
		local p = center + (aim * math.cos(angle) + right * math.sin(angle)) * r
		local y = groundY(Vector3.new(p.X, cy, p.Z), cy)
		if math.abs(y - cy) > 1.2 then
			y = cy
		end
		table.insert(spiral, Vector3.new(p.X, y + BODY_Y, p.Z))
		angle += DS / r
		s += DS
	end
	return spiral, cy, center, right
end

local MAX_SEG_BEND = math.rad(10)

local function limitBends(list, maxAngle, snapGround)
	local n = #list
	local lens = {}
	for k = 1, n - 1 do
		lens[k] = (list[k + 1] - list[k]).Magnitude
	end
	for k = 2, n - 1 do
		local prev = list[k] - list[k - 1]
		local seg = list[k + 1] - list[k]
		local len = lens[k]
		if prev.Magnitude > 1e-4 and len > 1e-4 then
			local a = prev.Unit
			local b = seg.Magnitude > 1e-4 and seg.Unit or a
			local angle = math.acos(math.clamp(a:Dot(b), -1, 1))
			if angle <= maxAngle and math.abs(seg.Magnitude - len) > 1e-3 then
				list[k + 1] = list[k] + b * len
			elseif angle > maxAngle then
				local axis = a:Cross(b)
				if axis.Magnitude < 1e-4 then
					axis = Vector3.yAxis
				end
				local dir = CFrame.fromAxisAngle(axis.Unit, maxAngle):VectorToWorldSpace(a)
				local p = list[k] + dir * len
				if snapGround then
					local y = groundY(p, p.Y - BODY_Y)
					if math.abs((y + BODY_Y) - p.Y) < 1.2 then
						p = Vector3.new(p.X, y + BODY_Y, p.Z)
					end
				end
				list[k + 1] = p
			end
		end
	end
end

local function resample(list)
	local n = #list
	local cum = { 0 }
	for k = 2, n do
		cum[k] = cum[k - 1] + (list[k] - list[k - 1]).Magnitude
	end
	local total = cum[n]
	if total < 1e-3 then
		return
	end
	local out = {}
	local j = 1
	for k = 1, n do
		local want = (k - 1) * DS
		if want >= total then
			local last = list[n] - list[n - 1]
			local dir = last.Magnitude > 1e-4 and last.Unit or Vector3.new(0, 0, 1)
			out[k] = list[n] + dir * (want - total)
		else
			while j < n - 1 and cum[j + 1] < want do
				j += 1
			end
			local span = cum[j + 1] - cum[j]
			local f = span > 1e-6 and (want - cum[j]) / span or 0
			out[k] = list[j]:Lerp(list[j + 1], math.clamp(f, 0, 1))
		end
	end
	for k = 1, n do
		list[k] = out[k]
	end
end

local function smoothPoints(list, passes, keepHead)
	local n = #list
	for _ = 1, passes do
		local copy = table.clone(list)
		for k = keepHead + 1, n - 1 do
			list[k] = copy[k - 1] * 0.25 + copy[k] * 0.5 + copy[k + 1] * 0.25
		end
	end
end

local function neckPoints(base, baseDir, headPos, headDir, raise)
	local function curve(h)
		local p1 = headPos - headDir * h * 0.9 + Vector3.new(0, -0.25 * h * raise, 0)
		local p2 = base + baseDir * h * 0.45 + Vector3.new(0, h * 0.95 * raise, 0)
		return p1, p2
	end
	local function lengthFor(h)
		local p1, p2 = curve(h)
		local total, prev = 0, headPos
		for i = 1, 24 do
			local q = bezier(headPos, p1, p2, base, i / 24)
			total += (q - prev).Magnitude
			prev = q
		end
		return total
	end
	local lo, hi = 0.05, 4
	for _ = 1, 14 do
		local mid = (lo + hi) / 2
		if lengthFor(mid) < NECK_LEN then
			lo = mid
		else
			hi = mid
		end
	end
	local h = (lo + hi) / 2
	local p1, p2 = curve(h)
	local samples, dists = {}, {}
	local total, prev = 0, headPos
	for i = 0, 48 do
		local q = bezier(headPos, p1, p2, base, i / 48)
		if i > 0 then
			total += (q - prev).Magnitude
		end
		samples[i + 1] = q
		dists[i + 1] = total
		prev = q
	end
	local scale = total > 1e-3 and total / NECK_LEN or 1
	local out = {}
	local j = 1
	local count = math.floor(NECK_LEN / DS + 0.5)
	for k = 0, count do
		local want = k * DS * scale
		while j < #dists - 1 and dists[j + 1] < want do
			j += 1
		end
		local span = dists[j + 1] - dists[j]
		local f = span > 1e-5 and (want - dists[j]) / span or 0
		out[k + 1] = samples[j]:Lerp(samples[j + 1], math.clamp(f, 0, 1))
	end
	return out
end

local NECK_STEPS = math.floor(NECK_LEN / DS + 0.5)
local NECK_SPLIT = 0.38

local function neckProfile(peak, endPitch, u)
	local u1 = NECK_SPLIT * NECK_LEN
	if u < u1 then
		return peak * (u / u1)
	end
	return peak + (endPitch - peak) * ((u - u1) / (NECK_LEN - u1))
end

local function neckHeight(peak)
	local h = 0
	for i = 1, NECK_STEPS do
		h += math.sin(neckProfile(peak, math.rad(-10), (i - 0.5) * DS)) * DS
	end
	return h
end

local function neckForward(peak, endPitch)
	local f = 0
	for i = 1, NECK_STEPS do
		f += math.cos(neckProfile(peak, endPitch, (i - 0.5) * DS)) * DS
	end
	return f
end

local NECK_PEAK
do
	local lo, hi = 0, math.rad(120)
	for _ = 1, 30 do
		local mid = (lo + hi) / 2
		if neckHeight(mid) < COIL_HEAD_HEIGHT then
			lo = mid
		else
			hi = mid
		end
	end
	NECK_PEAK = (lo + hi) / 2
end
local NECK_FWD_POISED = neckForward(NECK_PEAK, math.rad(-10))
local NECK_FWD_FULL = neckForward(0, math.rad(-12))

local function buildCoilShape(out)
	local spiral = coil.spiral
	local base = spiral[1]
	local raise = coil.raise
	local strikeK = coil.reach * (coil.reach > 0 and (coil.reachMax or 1) or 1)
	local vert = raise * (1 - math.clamp(strikeK, 0, 1)) * (strikeK < 0 and (1 - strikeK) or 1)
	local curl = 1 - raise
	local facing = coil.facing
	local yawToAim = math.atan2(facing:Cross(coil.aim).Y, facing:Dot(coil.aim))
	local toCenter = -coil.right
	local curlSign = facing:Cross(toCenter).Y >= 0 and 1 or -1
	local peak = NECK_PEAK * vert
	local endPitch = math.rad(-10) * vert - math.rad(12) * math.clamp(strikeK, 0, 1)
	local floorY = coil.groundY + BODY_Y
	local neck = { base }
	local p = base
	for i = 1, NECK_STEPS do
		local u = (i - 0.5) * DS
		local th = neckProfile(peak, endPitch, u)
		local yaw = yawToAim * smooth(u / (NECK_LEN * 0.6)) + curlSign * math.rad(150) * curl * (u / NECK_LEN)
		local h = rotateFlat(facing, yaw)
		p = p + (h * math.cos(th) + Vector3.yAxis * math.sin(th)) * DS
		if p.Y < floorY then
			p = Vector3.new(p.X, floorY, p.Z)
		end
		neck[i + 1] = p
	end
	local n = #neck
	for k = 1, K do
		if k <= n then
			out[k] = neck[n + 1 - k]
		else
			out[k] = spiral[math.min(k - n + 1, #spiral)]
		end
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

local function snoutOf(list)
	local d = list[1] - list[2]
	d = d.Magnitude > 1e-4 and d.Unit or Vector3.new(0, 0, -1)
	return list[1] + d * SNOUT_AHEAD
end

local function planStrike(character)
	local tmp = {}
	local savedReach, savedMax = coil.reach, coil.reachMax
	coil.reach = 1
	local best, bestGap = 1, math.huge
	for i = 0, 14 do
		local k = i / 14
		coil.reachMax = k
		buildCoilShape(tmp)
		local g = gapToCharacter(snoutOf(tmp), character)
		if g < bestGap - 1e-3 then
			best, bestGap = k, g
		end
	end
	coil.reach, coil.reachMax = savedReach, savedMax
	return best, bestGap
end

local frames = {}
local tangents = {}

local function computeFrames()
	for k = 1, K do
		local a = pts[math.max(k - 1, 1)]
		local b = pts[math.min(k + 1, K)]
		local t = a - b
		if t.Magnitude < 1e-4 then
			t = tangents[k] or Vector3.new(0, 0, -1)
		else
			t = t.Unit
		end
		tangents[k] = t
	end
	local up = Vector3.yAxis
	for k = K, 1, -1 do
		local t = tangents[k]
		local u = up - t * t:Dot(up)
		if u.Magnitude < 0.05 then
			u = Vector3.yAxis - t * t.Y
			if u.Magnitude < 0.05 then
				u = Vector3.xAxis
			end
		end
		up = u.Unit
		frames[k] = CFrame.lookAt(pts[k], pts[k] + t, up)
	end
end

local function frameAt(s)
	if s <= 0 then
		local f = frames[1]
		return f + f.LookVector * (-s)
	end
	local x = s / DS + 1
	local i = math.floor(x)
	if i >= K then
		local f = frames[K]
		return f - f.LookVector * ((x - K) * DS)
	end
	return frames[i]:Lerp(frames[i + 1], x - i)
end

local mode = "rest"
local restLeft = rng:NextNumber(2, 5)
local restCoiled = false
local freezeLeft = 0
local calmTime = 0
local target = nil
local moveSpeed = CRAWL_SPEED
local heading = flatOf(body.CFrame.LookVector)
local wavePhase = 0
local blockedCount = 0
local scaredFlee = false
local scaredRetarget = 0
local scaredFailUntil = 0
local morphFrom = nil
local morphT, morphDur = 1, 0.5
local shapeKind = "trail"
local threat = nil
local leaveTime = 0
local lookAwayTime = 0
local strikeT = -1
local strikeCooldown = 0
local tooCloseTime = 0
local bitten = false
local tongueT = -1
local tongueIn = rng:NextNumber(2, 5)
local hissIn = 0
local jawAngle = 0
local headYaw, headYawGoal, headYawIn = 0, 0, 2
local headPitch = 0
local lastDoing = nil
local debugAge = 0
local biteRemote = model:FindFirstChild("Bite")
local hiss = body:FindFirstChild("Hiss") or model:FindFirstChild("Hiss", true)
local strikeSound = body:FindFirstChild("StrikeSound") or model:FindFirstChild("StrikeSound", true)
local provokedId = nil

-- ---- sounds: a few ready Sound objects on the snake (loaded at the start, reused - they play on the exact frame)
local snd = { pool = {}, voice = { untilT = 0 }, hitSeen = model:GetAttribute("AttackUntil"), nextSlither = 0 }
do
	local preload = {}
	for kind, list in pairs(SNAKE_SOUNDS) do
		snd.pool[kind] = {}
		local range = SNAKE_SOUND_RANGE[kind] or 30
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
	-- (the sound comes from the head)
	local where = pts[1] or body.Position
	local cam = workspace.CurrentCamera
	if cam and (cam.CFrame.Position - where).Magnitude > (SNAKE_SOUND_RANGE[kind] or 30) then
		return
	end
	local prio = SNAKE_VOICE[kind]
	local v = snd.voice
	-- (cutting in over its own voice: the old one is gone in 0.06 s and the new one starts right after it)
	local wait = 0
	if prio and clock < v.untilT + 0.1 then
		if v.snd and prio > (SNAKE_VOICE[v.kind] or 0) then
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
-- once a frame: the explosive hiss when hit; the body rustling through the grass while it flees (louder fleeing
-- from someone who hit it)
function snd.update()
	local hb = model:GetAttribute("AttackUntil")
	if hb ~= snd.hitSeen then
		if typeof(hb) == "number" and (typeof(snd.hitSeen) ~= "number" or hb > snd.hitSeen) then
			snd.play("hurt")
		end
		snd.hitSeen = hb
	end
	-- (not restarted when it flicks between fleeing and freezing: the rustle runs its own pace)
	if mode == "escape" and clock >= snd.nextSlither then
		snd.nextSlither = clock + rng:NextNumber(1.3, 1.6)
		snd.play("slither", scaredFlee and 1 or 0.75)
	end
end

heading = flatOf(body.CFrame.LookVector)

local function territoryRange()
	local value = model:GetAttribute("Territory")
	return typeof(value) == "number" and value > 0 and value or DEFAULT_TERRITORY
end

local function startMorph(duration)
	morphFrom = table.clone(pts)
	morphT = 0
	morphDur = duration
end

local function playHiss()
	if hiss and hiss:IsA("Sound") and hiss.SoundId ~= "" then
		hiss.PlaybackSpeed = rng:NextNumber(0.9, 1.12)
		local len = hiss.TimeLength > 0 and hiss.TimeLength or 2
		hiss.TimePosition = rng:NextNumber(0, math.max(0, len - 1.8))
		hiss:Play()
		local playing = hiss
		task.delay(rng:NextNumber(1.1, 1.7), function()
			if playing.IsPlaying then
				playing:Stop()
			end
		end)
	end
end

local function myCharacter()
	local character = localPlayer and localPlayer.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if root and humanoid and humanoid.Health > 0 then
		return root, humanoid
	end
end

local function bodyParts(character)
	local parts = {}
	for _, part in ipairs(character:GetChildren()) do
		if part:IsA("BasePart") and part.Name ~= "HumanoidRootPart" then
			table.insert(parts, part)
		end
	end
	return parts
end

local function sphereTouches(center, radius, part)
	local rel = part.CFrame:PointToObjectSpace(center)
	local half = part.Size / 2
	local clamped = Vector3.new(math.clamp(rel.X, -half.X, half.X), math.clamp(rel.Y, -half.Y, half.Y), math.clamp(rel.Z, -half.Z, half.Z))
	return (rel - clamped).Magnitude < radius
end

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
	return root, id
end

local function senseClosest(headPos)
	local best = nil
	for _, player in ipairs(Players:GetPlayers()) do
		local character = player.Character
		local root = character and character:FindFirstChild("HumanoidRootPart")
		local humanoid = character and character:FindFirstChildOfClass("Humanoid")
		if root and humanoid and humanoid.Health > 0 then
			local flat = Vector3.new(root.Position.X - headPos.X, 0, root.Position.Z - headPos.Z)
			local d = flat.Magnitude
			local height = root.Position.Y - headPos.Y
			if height > -4 and height < 8 and (not best or d < best.dist) then
				local vel = root.AssemblyLinearVelocity
				local flatVel = Vector3.new(vel.X, 0, vel.Z)
				local toSnake = d > 0.01 and -flat.Unit or Vector3.zero
				local look = root.CFrame.LookVector
				if player == localPlayer and workspace.CurrentCamera then
					look = workspace.CurrentCamera.CFrame.LookVector
				end
				local lookFlat = flatOf(look)
				best = {
					player = player,
					root = root,
					character = character,
					dist = d,
					speed = flatVel.Magnitude,
					approach = flatVel:Dot(toSnake),
					crouch = humanoid.WalkSpeed <= CROUCH_SPEED,
					lookingAway = d > 0.01 and lookFlat:Dot(toSnake) < 0.2,
				}
			end
		end
	end
	return best
end

local function validGround(p, fromY)
	local y, hit = groundY(p, nil)
	if not y or not hit then
		return nil
	end
	if hit.Normal.Y < 0.6 or math.abs(y - fromY) > 2.5 then
		return nil
	end
	if isWater(Vector3.new(p.X, y + 0.6, p.Z)) then
		return nil
	end
	return Vector3.new(p.X, y, p.Z)
end

local function pathClear(from, to)
	local flat = Vector3.new(to.X - from.X, 0, to.Z - from.Z)
	if flat.Magnitude < 0.1 then
		return true
	end
	local reach = math.min(flat.Magnitude, 8)
	local hit = workspace:Raycast(from + Vector3.new(0, 0.6, 0), flat.Unit * reach, solidParams)
	return not hit or hit.Normal.Y > 0.6
end

local function pickTarget(awayFrom, minD, maxD)
	local head = pts[1]
	local baseDir = awayFrom and flatOf(head - awayFrom) or flatOf(heading)
	local farFromHome = not awayFrom and Vector3.new(head.X - home.X, 0, head.Z - home.Z).Magnitude > WANDER_RADIUS
	if farFromHome then
		baseDir = flatOf(home - head)
	end
	for attempt = 1, 18 do
		local spread = awayFrom and (attempt <= 9 and 0.6 or 1.3) or (farFromHome and 0.8 or math.pi)
		local dir = rotateFlat(baseDir, rng:NextNumber(-spread, spread))
		local dist = attempt <= 12 and rng:NextNumber(minD, maxD) or rng:NextNumber(minD * 0.5, minD)
		local p = head + dir * dist
		local g = validGround(p, head.Y - BODY_Y)
		local fromHome = Vector3.new(p.X - home.X, 0, p.Z - home.Z).Magnitude
		local limit = (awayFrom or farFromHome) and territoryRange() or WANDER_RADIUS
		if g and fromHome <= limit and pathClear(head, Vector3.new(g.X, g.Y + BODY_Y, g.Z)) then
			return Vector3.new(g.X, g.Y + BODY_Y, g.Z)
		end
	end
	return nil
end

local function goTrail(fromCoil)
	if shapeKind ~= "trail" then
		setHistoryFromShape(true)
		shapeKind = "trail"
		startMorph(fromCoil and 0.45 or 0.3)
	end
end

local function startCoil(towardPos, urgent, raise, fromHead)
	local head = fromHead or pts[1]
	local aim = flatOf((towardPos or (head + heading)) - head)
	if shapeKind ~= "coil" or not coil then
		local side = rng:NextNumber() < 0.5 and -1 or 1
		local base = head - aim * 1.2
		local g = validGround(base, head.Y - BODY_Y)
		if g then
			base = Vector3.new(g.X, g.Y + BODY_Y, g.Z)
		else
			base = Vector3.new(head.X, head.Y, head.Z)
		end
		local spiral, cy, center, right = buildSpiral(base, aim, side)
		coil = { center = center, right = right, facing = aim, aim = aim, spiral = spiral, groundY = cy, raise = 0, raiseGoal = raise, reach = 0, reachDrop = 0, behind = 0 }
		shapeKind = "coil"
		startMorph(urgent and 0.4 or 0.75)
	else
		coil.raiseGoal = raise
	end
end

local function startEscape(fromPos)
	local t = pickTarget(fromPos, ESCAPE_MIN, ESCAPE_MAX)
	if not t then
		return false
	end
	target = t
	moveSpeed = FLEE_SPEED
	mode = "escape"
	scaredFlee = false
	blockedCount = 0
	heading = flatOf(t - pts[1])
	goTrail(true)
	return true
end

local function startScaredEscape(fromPos)
	local head = pts[1]
	local d = Vector3.new(fromPos.X - head.X, 0, fromPos.Z - head.Z).Magnitude
	local need = math.clamp(HIT_SAFE_RANGE + 6 - d, 10, 40)
	local t = pickTarget(fromPos, need, need + 8) or pickTarget(fromPos, 12, 18) or pickTarget(fromPos, 5, 9)
	if not t then
		return false
	end
	target = t
	moveSpeed = HIT_FLEE_SPEED
	mode = "escape"
	scaredFlee = true
	scaredRetarget = 0.8
	blockedCount = 0
	heading = flatOf(t - head)
	goTrail(true)
	return true
end

local function startWander()
	local t = pickTarget(nil, 6, 15)
	if t then
		target = t
		moveSpeed = CRAWL_SPEED
		mode = "wander"
		blockedCount = 0
		goTrail(false)
		return true
	end
	return false
end

local function startRest()
	mode = "rest"
	target = nil
	restLeft = rng:NextNumber(REST_MIN, REST_MAX)
	if shapeKind == "coil" and coil then
		coil.raiseGoal = 0
		restCoiled = true
		return
	end
	restCoiled = rng:NextNumber() < 0.55
	if restCoiled then
		startCoil(pts[1] + heading, false, 0)
	end
end

local function enterWarn(info, urgent)
	mode = "warn"
	threat = info.root
	leaveTime = 0
	lookAwayTime = 0
	hissIn = 0
	startCoil(info.root.Position, urgent, 1)
end

local function crawl(dt)
	local head = pts[1]
	if not target then
		return true
	end
	local toTarget = Vector3.new(target.X - head.X, 0, target.Z - head.Z)
	if toTarget.Magnitude < 0.8 then
		return true
	end
	heading = turnToward(heading, toTarget.Unit, 1.8 * dt)
	local wavelength = mode == "escape" and 4.2 or 3.4
	local amplitude = mode == "escape" and 0.42 or 0.55
	local stepLen = moveSpeed * dt
	wavePhase += stepLen * math.pi * 2 / wavelength
	local dir = rotateFlat(heading, amplitude * math.sin(wavePhase))
	local nextXZ = head + dir * stepLen
	local wall = workspace:Raycast(head + Vector3.new(0, 0.35, 0), dir * (stepLen + 0.6), solidParams)
	local g = validGround(nextXZ, head.Y - BODY_Y)
	if wall and wall.Normal.Y < 0.6 or not g or math.abs(g.Y - (head.Y - BODY_Y)) > 0.9 then
		blockedCount += 1
		if blockedCount > 12 then
			return true
		end
		heading = rotateFlat(heading, (rng:NextNumber() < 0.5 and -1 or 1) * 0.6)
		return false
	end
	local fromHome = Vector3.new(g.X - home.X, 0, g.Z - home.Z).Magnitude
	if fromHome > territoryRange() + 5 then
		return true
	end
	local newHead = Vector3.new(g.X, g.Y + BODY_Y, g.Z)
	pushHead(newHead)
	return false
end

local function updateTongue(dt, alertLevel)
	if tongueT >= 0 then
		tongueT += dt
		if tongueT > 0.45 then
			tongueT = -1
		end
	elseif mode ~= "freeze" then
		tongueIn -= dt
		if tongueIn <= 0 then
			tongueT = 0
			if alertLevel >= 2 then
				tongueIn = rng:NextNumber(0.6, 1.4)
			elseif alertLevel == 1 then
				tongueIn = rng:NextNumber(1, 2.5)
			else
				tongueIn = rng:NextNumber(3, 7)
			end
		end
	end
	local k = 0
	if tongueT >= 0 then
		if tongueT < 0.07 then
			k = tongueT / 0.07
		elseif tongueT < 0.38 then
			k = 1
		else
			k = 1 - (tongueT - 0.38) / 0.07
		end
	end
	k = math.clamp(k, 0, 1)
	local wiggle = k > 0.5 and math.sin(tongueT * 95) * math.rad(18) or 0
	return k, wiggle
end

local function applyBones(dt, alertLevel)
	computeFrames()
	local desired = {}
	for _, entry in ipairs(spine) do
		desired[entry.bone] = frameAt(entry.s) * entry.offset
	end
	local headFrame = frameAt(headS)
	headFrame = headFrame * CFrame.Angles(headPitch, headYaw, 0)
	local headDesired = headFrame * headOffset
	body.CFrame = (frameAt(bodyS)) + Vector3.yAxis * GroundContact.offset(model)
	for _, entry in ipairs(spine) do
		local bone = entry.bone
		local parentCF
		if bone.Parent == body then
			parentCF = body.CFrame
		else
			parentCF = desired[bone.Parent]
		end
		if parentCF then
			bone.Transform = (parentCF * bone.CFrame):Inverse() * desired[bone]
		end
	end
	headBone.Transform = (desired[rootBone] * headBone.CFrame):Inverse() * headDesired
	if jawBone then
		jawBone.Transform = CFrame.fromAxisAngle(Vector3.zAxis, jawAngle)
	end
	if tongueBone then
		local k, wiggle = updateTongue(dt, alertLevel)
		tongueBone.Transform = CFrame.new(-0.066 * k, 0.056 * k, 0) * CFrame.fromAxisAngle(Vector3.new(0, 0, -1), math.rad(40) * k + wiggle)
	end
	return headDesired, headFrame
end

body.CanCollide = false
body.CanTouch = false
body.CanQuery = false

local target2 = {}
local lastHeadCF = nil
local lastHeadFrame = nil

RunService.PreRender:Connect(function(dt)
	dt = math.min(dt, 0.1)
	clock += dt
	refreshFilter(dt)
	if not biteRemote then
		biteRemote = model:FindFirstChild("Bite")
	end

	local provoked, pid = readProvoked()
	provokedId = pid
	local head = pts[1]
	local info = senseClosest(head)
	local alertLevel = 0
	strikeCooldown -= dt

	local warnRange = WARN_RANGE
	local noticeRange = NOTICE_RANGE
	if info and info.crouch then
		warnRange = CROUCH_WARN_RANGE
		noticeRange = CROUCH_NOTICE_RANGE
	end
	if provoked and info and info.root == provoked then
		warnRange = math.max(warnRange, 9)
	end

	-- (shot from far off - out of its striking range: it slithers off, scared, away from the shooter, and settles at a
	-- new home there)
	local hitTime = model:GetAttribute("AttackUntil")
	if provoked and hitTime ~= snd.relocSeen then
		snd.relocSeen = hitTime
		if Relocate.isFar(head, provoked.Position) then
			local spot = Relocate.pickSpot(head, provoked.Position, Random.new(math.floor((tonumber(hitTime) or 0) * 1000) % 2147483647))
			if spot then
				-- (its own escape is sized to get out of striking range - with the shooter already far that is a few studs: it
				-- slithers off 25-35 studs, then its wandering takes it on to its new home; picked before home moves - the
				-- escape target must be inside its territory round the old one)
				local t = pickTarget(provoked.Position, 25, 35) or pickTarget(provoked.Position, 12, 18)
				home = spot
				if t and strikeT < 0 then
					target = t
					moveSpeed = HIT_FLEE_SPEED
					mode = "escape"
					scaredFlee = false
					blockedCount = 0
					heading = flatOf(t - head)
					goTrail(true)
				end
			end
		end
	end
	-- (an arrow landed near it: it slithers off, scared, and settles at the new spot)
	do
		local spookSpot, _, spookFrom = Relocate.claim(model, head)
		if spookSpot then
			home = spookSpot
			if not provoked and strikeT < 0 then
				startScaredEscape(spookFrom)
			end
		end
	end
	local scaredDist = provoked and Vector3.new(provoked.Position.X - head.X, 0, provoked.Position.Z - head.Z).Magnitude or math.huge
	if provoked and scaredDist < HIT_SAFE_RANGE and strikeT < 0 then
		if (mode ~= "escape" or not scaredFlee) and clock >= scaredFailUntil then
			local fled = startScaredEscape(provoked.Position)
			if not fled then
				scaredFailUntil = clock + 1
			end
			if not fled and mode ~= "warn" then
				local closest = senseClosest(head)
				if closest and closest.root == provoked then
					enterWarn(closest, true)
				end
			end
		elseif mode == "escape" and scaredFlee then
			scaredRetarget -= dt
			if scaredRetarget <= 0 then
				scaredRetarget = 0.8
				local toTarget = flatOf(target - head)
				local toThreat = flatOf(provoked.Position - head)
				local targetFromThreat = Vector3.new(target.X - provoked.Position.X, 0, target.Z - provoked.Position.Z).Magnitude
				if toTarget:Dot(toThreat) > 0.3 or targetFromThreat < HIT_SAFE_RANGE * 0.6 then
					startScaredEscape(provoked.Position)
				end
			end
		end
	elseif mode == "escape" and scaredFlee and (not provoked or scaredDist >= HIT_SAFE_RANGE) then
		scaredFlee = false
		startRest()
		mode = "freeze"
		freezeLeft = 4
	end

	if mode == "rest" or mode == "wander" or mode == "freeze" then
		if provoked and scaredDist >= HIT_SAFE_RANGE then
			-- hiding from the attacker: stay put
		elseif info and info.dist <= STRIKE_RANGE then
			enterWarn(info, true)
		elseif info and info.dist <= warnRange then
			enterWarn(info, false)
		elseif info and info.dist <= noticeRange and (info.speed > 1.5 or mode == "freeze") then
			if mode ~= "freeze" then
				mode = "freeze"
				tongueT = -1
			end
			freezeLeft = 3
		end
	end

	if mode == "freeze" then
		alertLevel = 1
		if not info or info.dist > noticeRange or info.speed <= 1.5 then
			freezeLeft -= dt
		else
			freezeLeft = 3
		end
		if freezeLeft <= 0 then
			startRest()
		end
	elseif mode == "rest" then
		restLeft -= dt
		headYawIn -= dt
		if headYawIn <= 0 then
			headYawIn = rng:NextNumber(2, 6)
			headYawGoal = rng:NextNumber() < 0.5 and 0 or rng:NextNumber(-0.5, 0.5)
		end
		if restLeft <= 0 then
			if not startWander() then
				restLeft = rng:NextNumber(5, 10)
			end
		end
	elseif mode == "wander" then
		alertLevel = 1
		headYawGoal = 0
		if crawl(dt) then
			startRest()
		end
	elseif mode == "escape" then
		alertLevel = 2
		headYawGoal = 0
		if not scaredFlee and info and info.dist < 3 and info.approach > 4 then
			enterWarn(info, true)
		elseif crawl(dt) then
			if scaredFlee and provoked and scaredDist < HIT_SAFE_RANGE then
				if not startScaredEscape(provoked.Position) then
					scaredFlee = false
					local closest = senseClosest(head)
					if closest then
						enterWarn(closest, true)
					else
						startRest()
					end
				end
			else
				scaredFlee = false
				startRest()
				mode = "freeze"
				freezeLeft = 4
			end
		end
	elseif mode == "warn" then
		alertLevel = 2
		headYawGoal = 0
		local threatRoot = threat
		if info and (not threatRoot or not threatRoot.Parent or info.dist < (threatRoot.Position - head).Magnitude - 1) then
			threatRoot = info.root
			threat = threatRoot
		end
		local current = info and info.root == threatRoot and info or nil
		if not threatRoot or not threatRoot.Parent or not current then
			if not startEscape(threatRoot and threatRoot.Position or head + heading * 3) then
				startRest()
			end
		else
			if coil then
				local toThreat = flatOf(threatRoot.Position - coil.spiral[1])
				local off = math.atan2(coil.facing:Cross(toThreat).Y, coil.facing:Dot(toThreat))
				local want = rotateFlat(coil.facing, math.clamp(off, -1.25, 1.25))
				coil.aim = turnToward(coil.aim, want, (strikeT >= 0 and 0 or 2.5) * dt)
				if math.abs(off) > 1.9 and strikeT < 0 then
					coil.behind += dt
					if coil.behind > 0.9 and morphT >= 1 then
						local raiseNow = coil.raise
						shapeKind = "recoil"
						startCoil(threatRoot.Position, true, 1)
						coil.raise = raiseNow
					end
				else
					coil.behind = 0
				end
			end
			hissIn -= dt
			if hissIn <= 0 and strikeT < 0 then
				hissIn = rng:NextNumber(1.8, 3.2)
				snd.play("hiss")
				playHiss()
			end
			if current.dist > warnRange + LEAVE_MARGIN then
				leaveTime += dt
			else
				leaveTime = 0
			end
			if current.lookingAway and current.dist > STRIKE_RANGE + 0.6 then
				lookAwayTime += dt
			else
				lookAwayTime = 0
			end
			if coil and strikeT < 0 and morphT >= 1 then
				local base = coil.spiral[1]
				local fromBase = Vector3.new(threatRoot.Position.X - base.X, 0, threatRoot.Position.Z - base.Z)
				if fromBase.Magnitude < NECK_FWD_POISED + SNOUT_AHEAD + 0.6 then
					tooCloseTime += dt
					if tooCloseTime > 0.25 then
						tooCloseTime = 0
						local away = fromBase.Magnitude > 0.05 and -fromBase.Unit or -coil.facing
						local need = (NECK_FWD_POISED + SNOUT_AHEAD + 0.6) - fromBase.Magnitude + 0.25
						local newHead = validGround(base + away * (need - 1.2), base.Y - BODY_Y)
						if newHead then
							local raiseNow = coil.raise
							shapeKind = "recoil"
							startCoil(threatRoot.Position, true, 1, Vector3.new(newHead.X, newHead.Y + BODY_Y, newHead.Z))
							coil.raise = raiseNow
						end
					end
				else
					tooCloseTime = 0
				end
			end
			local strikeRange = STRIKE_RANGE + ((provoked and current.root == provoked) and 0.4 or 0)
			if strikeT < 0 and current.dist <= strikeRange and strikeCooldown <= 0 and morphT >= 1 and coil and coil.raise > 0.8 then
				local base = coil.spiral[1]
				local toPlayer = Vector3.new(threatRoot.Position.X - base.X, 0, threatRoot.Position.Z - base.Z)
				local off = math.atan2(coil.facing:Cross(toPlayer).Y, coil.facing:Dot(toPlayer))
				local savedAim = coil.aim
				coil.aim = rotateFlat(coil.facing, math.clamp(off, -1.25, 1.25))
				local k, gap = planStrike(threatRoot.Parent)
				if gap <= STRIKE_CONTACT then
					strikeT = 0
					bitten = false
					coil.reachMax = k
					snd.play("strike")
					if strikeSound and strikeSound:IsA("Sound") and strikeSound.SoundId ~= "" then
						strikeSound:Play()
					end
				else
					coil.aim = savedAim
					strikeCooldown = 0.25
				end
			end
			if strikeT < 0 and (leaveTime > LEAVE_TIME or lookAwayTime > LOOK_AWAY_TIME) then
				if not startEscape(threatRoot.Position) then
					leaveTime = 0
					lookAwayTime = 0
				end
			end
		end
	end

	if coil then
		coil.raise = damp(coil.raise, coil.raiseGoal or 0, 5, dt)
	end

	if strikeT >= 0 and coil then
		strikeT += dt
		local t = strikeT
		local reachK
		if t < 0.07 then
			reachK = -0.15 * (t / 0.07)
		elseif t < 0.17 then
			reachK = -0.15 + 1.15 * smooth((t - 0.07) / 0.1)
		elseif t < 0.24 then
			reachK = 1
		elseif t < 0.55 then
			reachK = 1 - smooth((t - 0.24) / 0.31)
		else
			reachK = 0
			strikeT = -1
			strikeCooldown = BITE_COOLDOWN
		end
		coil.reach = math.max(reachK, -0.15)
		jawAngle = (t > 0.05 and t < 0.32) and math.rad(62) or damp(jawAngle, 0, 14, dt)
		if not bitten and t > 0.1 and t < 0.32 and threat and threat.Parent and lastHeadFrame then
			local character = threat.Parent
			if gapToCharacter(snoutOf(pts), character) <= BITE_TOUCH then
				bitten = true
				snd.play("bite")
			end
			if bitten then
				local player = Players:GetPlayerFromCharacter(character)
				if player and player == localPlayer then
					if biteRemote then
						biteRemote:FireServer()
					end
					local root = myCharacter()
					if root then
						root.AssemblyLinearVelocity += flatOf(threat.Position - coil.spiral[1]) * BITE_KNOCK + Vector3.new(0, 2, 0)
					end
				end
			end
		end
	else
		if coil then
			coil.reach = 0
		end
		jawAngle = damp(jawAngle, 0, 10, dt)
	end

	if shapeKind == "coil" and coil then
		buildCoilShape(target2)
	else
		sampleTrail(target2)
	end
	if morphT < 1 and morphFrom then
		morphT = math.min(1, morphT + dt / morphDur)
		local w = smooth(morphT)
		for k = 1, K do
			pts[k] = morphFrom[k]:Lerp(target2[k], w)
		end
	else
		for k = 1, K do
			pts[k] = target2[k]
		end
	end
	resample(pts)
	limitBends(pts, MAX_SEG_BEND, shapeKind ~= "coil")
	if shapeKind ~= "coil" and mode ~= "rest" and mode ~= "freeze" and coil then
		coil = nil
	end

	headYaw = damp(headYaw, headYawGoal, 2.5, dt)
	local pitchGoal = 0
	if mode == "warn" then
		pitchGoal = 0.05 + math.sin(clock * 2.2) * 0.05
	elseif mode == "freeze" then
		pitchGoal = 0
	end
	headPitch = damp(headPitch, pitchGoal, 4, dt)
	lastHeadCF, lastHeadFrame = applyBones(dt, alertLevel)

	snd.update()
	local doing = mode
	if mode == "warn" and strikeT >= 0 then
		doing = "strike"
	elseif mode == "rest" and shapeKind == "coil" then
		doing = "rest:coiled"
	end
	if doing ~= lastDoing then
		lastDoing = doing
		model:SetAttribute("Doing", doing)
	end
	debugAge += dt
	if debugAge > 0.5 then
		debugAge = 0
		model:SetAttribute("Brain", string.format("closest=%s shape=%s hissSound=%s", info and string.format("%.1f", info.dist) or "none", shapeKind, tostring(hiss ~= nil)))
	end
end)
