-- PigeonBrain: ONE client script that runs every pigeon in the game (CollectionService tag "Pigeon").
-- Put it in StarterPlayer > StarterPlayerScripts as a LocalScript. Each pigeon model (SKM_DoveRock_Animations) needs its
-- DoveClips folder (baked Idle, IdleR, ToWalk, Walk, WalkToIdle, ToFly, Fly, FlyToIdle, Peck). The server side is
-- PigeonServer (the Hit event for weapons).
--
-- How pigeons live (sources + footage, 2026-11-20 - a flock on a city plaza feeding, bunching, leaving together):
--  * flocks: they feed on the ground spread loosely over open ground (walking with the head bobbing, pecking, looking
--    about), then the whole flock takes off together and flies off fast in a tight group to another feeding place -
--    sometimes wheeling round once first - and lands together again. One works alone too: more pigeons put near each
--    other (within FLOCK_RANGE) are one flock by themselves.
--  * danger: they escape by flying (most of the time) - when an animal (or someone) comes near, the whole flock goes
--    up at once and flies a long way off before landing.
--  * speed: cruising ~25-55 km/h, fast wingbeats, glides between.
--  * night: up somewhere high to roost, sitting still till morning.

local RunService = game:GetService("RunService")
-- (UPDATE 140, 2026-12-06: one screen runs each species, the others show it - ReplicatedStorage.AnimalSync. What this
-- script makes on an animal is tagged (`Instance`), so a restart can clear it)
local AnimalSync = require(game:GetService("ReplicatedStorage"):WaitForChild("AnimalSync"))
local Instance = AnimalSync.instances
local Players = game:GetService("Players")
local CollectionService = game:GetService("CollectionService")
-- (an arrow landing near it or whooshing past: it is scared - AnimalRelocate)
local Relocate = require(game:GetService("ReplicatedStorage"):WaitForChild("AnimalRelocate"))
local NpcThreats = require(game:GetService("ReplicatedStorage"):WaitForChild("NpcThreats")) -- (zombies / cavemen count as people - 2026-12-03)
local Lighting = game:GetService("Lighting")

-- ============================================================================================
-- tunables
-- ============================================================================================
-- on the ground (studs/s, for the full-size island pigeon - a smaller model scales these down): walking (the head
-- bobbing), the ground the walk clip covers per second at its normal rate
local WALK_SPEED = 1.4
local WALK_GROUND = 0.85
local TURN = 5
-- the ground: steepest slope it lands / walks on (normal Y), biggest step
local MIN_NORMAL_Y = 0.75
local STEP_UP = 0.6
-- flying (studs/s): cruising, fleeing, the most it speeds up / turns; how high over the ground it cruises; take-off
-- climb; landing glide
local FLY_SPEED = 32
local FLEE_SPEED = 42
local FLY_ACCEL = 30
local CRUISE_ALT = { 22, 34 }
local TAKEOFF_TIME = 1.2
local TAKEOFF_CLIMB = 14
local LAND_SPEED = 9
-- natural flight (the user: it flew "on a rail" - one height, a straight line, then straight down): each trip its own
-- height (TRIP_ALT over the ground), the height rising and dipping as it goes (UNDULATE studs), the way curving (WANDER
-- radians) while it's far off; flapping stretches and glides (sinking a little); coming in, a long glide down from
-- APPROACH studs out, slowing, then a flare - nose up, wings beating - onto its feet
local TRIP_ALT = { 10, 55 }
local UNDULATE = 8
local WANDER = 0.45
local FLAP_TIME = { 1.5, 4 }
local GLIDE_TIME = { 0.8, 2.5 }
local APPROACH = 70
-- coming in high (more than SPIRAL_ABOVE over the spot): it circles down round it (radius SPIRAL_R) first
local SPIRAL_ABOVE = 14
local SPIRAL_R = 22
-- the flock: pigeons within FLOCK_RANGE of each other at the start are one flock (the first leads where they go);
-- flying, each keeps its own place within FLY_SPREAD of the leader, at least FLY_GAP from the others; on the ground
-- they spread out within FEED_SPREAD, at least FEED_GAP apart
local FLOCK_RANGE = 60
local FLY_SPREAD = 7
local FLY_GAP = 3
local FEED_SPREAD = 9
local FEED_GAP = 1.5
-- feeding on the ground FEED_TIME s, then off to another feeding place within TRAVEL_RANGE of home (at least
-- TRAVEL_MIN away); sometimes (WHEEL_CHANCE) a turn round over the old place first
local FEED_TIME = { 25, 70 }
local TRAVEL_RANGE = 260
local TRAVEL_MIN = 50
local WHEEL_CHANCE = 0.35
-- danger: an animal within SCARE_ANIMAL (+ half its size) of a pigeon on the ground (or an NPC within SCARE_NPC, a
-- player within SCARE_PLAYER - running at it, SCARE_RUNNER) - the whole flock goes up and flies at least FLEE_DIST
-- away; landing spots are never within LAND_CLEAR of an animal
local SCARE_ANIMAL = 18
local SCARE_NPC = 14
local SCARE_PLAYER = 7
local SCARE_RUNNER = 15
local RUNNER_SPEED = 18
local FLEE_DIST = 140
local LAND_CLEAR = 35
-- (all the way in, the landing spot is watched: an animal / NPC within LAND_CLEAR of it, or a player within
-- LAND_CLEAR_PLAYER - the flock picks another spot away from them and doesn't come down there)
local LAND_CLEAR_PLAYER = 20
-- night (20:00-5:30): a roost - the highest dry spot round home they find
local ROOST_SEARCH = 140
-- updates by camera distance
local LOD_NEAR, LOD_MID, LOD_FAR = 250, 500, 900

local rng = Random.new()
local now = 0

-- ============================================================================================
-- SOUNDS (2026-11-20, made with ElevenLabs - files in "Sounds/Pigeon"; ids are the uploaded Roblox audio,
-- "rbxassetid://0" = not uploaded yet: skipped). start / stop = the part of the file that is the sound (measured),
-- vol = loudness (vol * 0.5 is used). Soft cooing on the ground, the clatter of wings taking off, a flutter landing, a
-- startled grunt with a flap when hit.
-- ============================================================================================
local PIGEON_SOUNDS = {
	coo = { { id = "rbxassetid://98421145878894", start = 0.06, stop = 1.4, vol = 3.2 }, { id = "rbxassetid://75135288815166", start = 0.3, stop = 1.4, vol = 3 } },
	takeoff = { { id = "rbxassetid://125071573408747", start = 0.08, stop = 1.36, vol = 1.9 } },
	land = {  },
	hurt = { { id = "rbxassetid://79234963180365", start = 0, stop = 0.4, vol = 2.1 } },
}
-- how far each carries (studs)
local PIGEON_SOUND_RANGE = { coo = 30, takeoff = 70, land = 30, hurt = 50 }
-- the voice: one at a time (hurt > coo); the wings go alongside
local PIGEON_VOICE = { hurt = 2, coo = 1 }

-- ============================================================================================
-- shared helpers
-- ============================================================================================
local function flatOf(v)
	local f = Vector3.new(v.X, 0, v.Z)
	return f.Magnitude > 1e-3 and f.Unit or Vector3.new(0, 0, -1)
end
local function flatDist(a, b)
	return Vector3.new(a.X - b.X, 0, a.Z - b.Z).Magnitude
end
local function damp(a, b, rate, dt)
	return b + (a - b) * math.exp(-rate * dt)
end
local function signedAngle(from, to)
	return math.atan2(from:Cross(to).Y, from:Dot(to))
end
local function rotateFlat(v, a)
	return CFrame.Angles(0, a, 0):VectorToWorldSpace(v)
end
local function between(r)
	return rng:NextNumber(r[1], r[2])
end
local function night()
	local h = Lighting.ClockTime
	return h >= 20 or h < 5.5
end
-- rays past every pigeon and every character
local params = RaycastParams.new()
params.FilterType = Enum.RaycastFilterType.Exclude
params.IgnoreWater = false
local ignoreAt = 0
local function refreshIgnore()
	if now < ignoreAt then
		return
	end
	ignoreAt = now + 1
	local list = {}
	for _, m in ipairs(CollectionService:GetTagged("Pigeon")) do
		table.insert(list, m)
	end
	for _, p in ipairs(Players:GetPlayers()) do
		if p.Character then
			table.insert(list, p.Character)
		end
	end
	for _, e in ipairs(NpcThreats.list()) do
		table.insert(list, e.model)
	end
	params.FilterDescendantsInstances = list
end
-- the ground under x, z (from high up): its height and normal, whether it's water
local function groundBelow(x, z, fromY)
	local r = workspace:Raycast(Vector3.new(x, fromY, z), Vector3.new(0, -400, 0), params)
	if not r then
		return nil
	end
	return r.Position.Y, r.Normal, r.Material == Enum.Material.Water, r.Instance
end
-- the ground near a height (walking)
local function groundNear(x, z, nearY)
	local r = workspace:Raycast(Vector3.new(x, nearY + 2, z), Vector3.new(0, -6, 0), params)
	if not r or r.Material == Enum.Material.Water then
		return nil
	end
	return r.Position.Y, r.Normal
end

-- the other animals and NPCs about (bodies, refreshed every couple of seconds): every animal model ("SKM_..." with
-- a mesh body) that isn't a pigeon, and every humanoid that isn't a player
local others = {}
local othersAt = 0
local function refreshOthers()
	if now < othersAt then
		return
	end
	othersAt = now + 2
	local list = {}
	local playerChars = {}
	for _, p in ipairs(Players:GetPlayers()) do
		if p.Character then
			playerChars[p.Character] = true
		end
	end
	for _, m in ipairs(workspace:GetChildren()) do
		if m:IsA("Model") and not CollectionService:HasTag(m, "Pigeon") and not m.Name:find("DoveRock") and not playerChars[m] then
			if m.Name:sub(1, 4) == "SKM_" then
				local b = m:FindFirstChildWhichIsA("MeshPart")
				if b then
					table.insert(list, { part = b, size = math.max(b.Size.X, b.Size.Y, b.Size.Z), npc = false })
				end
			elseif m:FindFirstChildOfClass("Humanoid") then
				local root = m:FindFirstChild("HumanoidRootPart") or m.PrimaryPart
				if root then
					table.insert(list, { part = root, size = 3, npc = true })
				end
			end
		end
	end
	others = list
end

-- the baked clips (one cache per clip module - the two pigeons are different sizes)
local clipCache = {}
local function loadClip(ms)
	if clipCache[ms] then
		return clipCache[ms]
	end
	local ok, data = pcall(require, ms)
	if not ok or not data then
		return nil
	end
	local frames = {}
	for bn, nums in pairs(data.data) do
		local list = {}
		for i = 1, #nums, 7 do
			table.insert(list, CFrame.new(nums[i], nums[i + 1], nums[i + 2], nums[i + 3], nums[i + 4], nums[i + 5], nums[i + 6]))
		end
		frames[bn] = list
	end
	local clip = { length = data.length, count = data.frames, loop = data.loop, frames = frames }
	clipCache[ms] = clip
	return clip
end
local function sample(clip, t, bn)
	local list = clip.frames[bn]
	if not list then
		return CFrame.identity
	end
	if #list == 1 then
		return list[1]
	end
	t = clip.loop and (t % clip.length) or math.clamp(t, 0, clip.length)
	local f = t / clip.length * (clip.count - 1)
	local i0 = math.floor(f)
	return list[math.clamp(i0 + 1, 1, #list)]:Lerp(list[math.clamp(i0 + 2, 1, #list)], f - i0)
end

-- the flocks
local flocks = {}

-- ============================================================================================
-- one pigeon
-- ============================================================================================
local function startPigeon(model)
	local body = model:FindFirstChildWhichIsA("MeshPart")
	while not body and model.Parent do
		task.wait(0.5)
		body = model:FindFirstChildWhichIsA("MeshPart")
	end
	if not body then
		return nil
	end
	local folder = model:WaitForChild("DoveClips", 20)
	local clips = {}
	for _, n in ipairs({ "Idle", "IdleR", "ToWalk", "Walk", "WalkToIdle", "ToFly", "Fly", "FlyToIdle", "Peck" }) do
		clips[n] = folder and folder:FindFirstChild(n) and loadClip(folder[n])
		if not clips[n] then
			warn("PigeonBrain: " .. model:GetFullName() .. " is missing DoveClips." .. n)
			return nil
		end
	end
	body.Anchored = true
	body.CanCollide = false
	local bones, boneList = {}, {}
	for _, b in ipairs(body:GetDescendants()) do
		if b:IsA("Bone") then
			b.Transform = CFrame.identity
			bones[b.Name] = b
			table.insert(boneList, b)
		end
	end
	-- its size: the island pigeon is the full size (wingspan ~5.4 studs); a smaller one walks / flies a bit slower
	local scale = body.Size.X / 5.415
	local toes = bones.Toes_R or bones.Toes_L
	local bodyUp = toes and (body.Position.Y - toes.WorldPosition.Y) or body.Size.Y * 0.48

	refreshIgnore()
	-- where it was put: the ground under it (waits for it - streaming brings the terrain in late)
	local start = body.Position
	local gy = groundNear(start.X, start.Z, start.Y - bodyUp)
	while (not gy or gy < start.Y - bodyUp - 8) and model.Parent do
		task.wait(1)
		refreshIgnore()
		gy = groundNear(start.X, start.Z, start.Y - bodyUp)
	end
	if not gy then
		return nil
	end
	local position = Vector3.new(start.X, gy, start.Z)
	local home = position
	local heading = flatOf(body.CFrame.LookVector)
	local vel = Vector3.zero
	local roll, pitch = 0, 0

	local flock
	for _, f in ipairs(flocks) do
		if flatDist(f.home, home) < FLOCK_RANGE then
			flock = f
			break
		end
	end
	if not flock then
		flock = { members = {}, home = home, mode = "feed", left = between(FEED_TIME), goal = home }
		table.insert(flocks, flock)
	end
	local me = {
		model = model, pos = position, flock = flock, state = "ground", sub = "idle", left = 0,
		clip = "Idle", clipT = rng:NextNumber(0, 3), prevClip = nil, prevT = 0, fade = 1, rate = 1,
		offset = Vector3.new(rng:NextNumber(-1, 1), rng:NextNumber(-0.4, 0.4), rng:NextNumber(-1, 1)) * FLY_SPREAD,
		lastHit = model:GetAttribute("HitAt"), alt = between(CRUISE_ALT), seedN = rng:NextNumber(0, 1000),
	}
	table.insert(flock.members, me)
	local function leader()
		return flock.members[1] or me
	end

	local function play(name, rate)
		if me.clip == name then
			me.rate = rate or me.rate
			return
		end
		me.prevClip, me.prevT = me.clip, me.clipT
		me.clip, me.clipT, me.rate, me.fade = name, 0, rate or 1, 0
	end
	local function clipDone()
		local c = clips[me.clip]
		return not c.loop and me.clipT >= c.length - 0.02
	end

	-- ---- sounds: a few ready Sound objects on the pigeon (loaded at the start, reused - they play on the exact frame)
	local snd = { pool = {}, voice = { untilT = 0 }, nextCoo = now + rng:NextNumber(4, 20), lastClip = me.clip }
	do
		local preload = {}
		for kind, list in pairs(PIGEON_SOUNDS) do
			snd.pool[kind] = {}
			local range = PIGEON_SOUND_RANGE[kind] or 30
			for _, e in ipairs(list) do
				if e.id and e.id ~= "rbxassetid://0" then
					local att = Instance.new("Attachment")
					att.Name = "Sound_" .. kind
					att.Parent = body
					local so = Instance.new("Sound")
					so.SoundId = e.id
					so.RollOffMode = Enum.RollOffMode.LinearSquare
					so.RollOffMinDistance = math.min(8, range * 0.15)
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
		if cam and (cam.CFrame.Position - where).Magnitude > (PIGEON_SOUND_RANGE[kind] or 30) then
			return
		end
		local prio = PIGEON_VOICE[kind]
		local v = snd.voice
		if prio and now < v.untilT + 0.1 then
			if v.snd and prio > (PIGEON_VOICE[v.kind] or 0) then
				-- (the one it cuts in over fades out quickly under it - never a hard stop)
				game:GetService("TweenService"):Create(v.snd, TweenInfo.new(0.2, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Volume = 0 }):Play()
			else
				return
			end
		end
		local free = {}
		for _, p in ipairs(list) do
			if now >= p.busyUntil and p.snd.IsLoaded then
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
		so.PlaybackSpeed = rng:NextNumber(0.94, 1.08)
		local length = ((e.stop or 1) - (e.start or 0)) / so.PlaybackSpeed
		p.busyUntil = now + length
		p.token = (p.token or 0) + 1
		local token = p.token
		so.TimePosition = e.start or 0
		so:Play()
		if prio then
			v.snd, v.kind, v.untilT = so, kind, now + length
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
	-- once a frame: cooing now and then on the ground (not roosting); the wings as it takes off and lands
	function snd.update()
		if me.state == "ground" and not flock.roosting then
			if now >= snd.nextCoo then
				snd.nextCoo = now + rng:NextNumber(8, 22)
				snd.play("coo", rng:NextNumber(0.75, 1))
			end
		end
		if me.clip ~= snd.lastClip then
			if me.clip == "ToFly" then
				snd.play("takeoff", flock.fast and 1 or 0.8)
			elseif me.clip == "FlyToIdle" then
				snd.play("land", 0.9)
			end
			snd.lastClip = me.clip
		end
	end

	-- ---- places: a landing spot (dry, flat enough, open, no animal near), a feeding place far enough away, a roost
	local function animalNear(p, r)
		for _, o in ipairs(others) do
			if o.part.Parent and flatDist(o.part.Position, p) < r + o.size * 0.5 then
				return o
			end
		end
		return nil
	end
	-- (it lands only on the kind of ground it lives on: never on the baseplate under the island)
	local _, _, _, homeGround = groundBelow(home.X, home.Z, home.Y + 3)
	local homeOnBaseplate = homeGround and homeGround.Name == "Baseplate"
	local function landOk(p)
		local y, n, water, inst = groundBelow(p.X, p.Z, p.Y + 120)
		if not y or water or n.Y < MIN_NORMAL_Y then
			return nil
		end
		if inst and inst.Name == "Baseplate" and not homeOnBaseplate then
			return nil
		end
		return y
	end
	local function findPlace(from, minD, maxD, awayFrom)
		for _ = 1, 30 do
			local a = rng:NextNumber(0, 2 * math.pi)
			local d = rng:NextNumber(minD, maxD)
			local p = from + Vector3.new(math.cos(a), 0, math.sin(a)) * d
			if awayFrom then
				p = from + (flatOf(from - awayFrom) * 0.7 + Vector3.new(math.cos(a), 0, math.sin(a)) * 0.5).Unit * d
			end
			if flatDist(p, home) <= TRAVEL_RANGE then
				local y = landOk(p + Vector3.new(0, 0, 0))
				if y and not animalNear(p, LAND_CLEAR) and (not awayFrom or flatDist(p, awayFrom) >= minD) then
					return Vector3.new(p.X, y, p.Z)
				end
			end
		end
		return nil
	end
	-- someone / something at a spot: an animal or NPC within LAND_CLEAR, a player within LAND_CLEAR_PLAYER (their place)
	local function spotThreat(p)
		local o = animalNear(p, LAND_CLEAR)
		if o then
			return o.part.Position
		end
		local folks = Players:GetPlayers() -- (and the zombies / cavemen, like people - 2026-12-03)
		for _, e in ipairs(NpcThreats.list()) do
			table.insert(folks, { Character = e.model })
		end
		for _, pl in ipairs(folks) do
			local root = pl.Character and pl.Character:FindFirstChild("HumanoidRootPart")
			if root and flatDist(root.Position, p) < LAND_CLEAR_PLAYER and math.abs(root.Position.Y - p.Y) < 30 then
				return root.Position
			end
		end
		return nil
	end
	local function findRoost()
		local best, by = nil, -math.huge
		for _ = 1, 40 do
			local a = rng:NextNumber(0, 2 * math.pi)
			local p = home + Vector3.new(math.cos(a), 0, math.sin(a)) * rng:NextNumber(0, ROOST_SEARCH)
			local y = landOk(Vector3.new(p.X, home.Y + 100, p.Z))
			if y and y > by and not animalNear(p, LAND_CLEAR) then
				best, by = Vector3.new(p.X, y, p.Z), y
			end
		end
		return best or home
	end

	-- (its own spot where the flock comes down: its place round the leader's spot - or nearer it - on ground it can land
	-- on, not far above / below that spot; else the leader's spot itself. 2026-11-27: by the shore its place was out over
	-- the water, never checked, and it landed standing on the surface)
	local function mySpot()
		local goal = flock.goal
		if me.spotFor == goal and me.spot then
			return me.spot
		end
		local spot = goal
		for _, k in ipairs({ 0.8, 0.55, 0.3 }) do
			local p = goal + Vector3.new(me.offset.X, 0, me.offset.Z) * k
			local y = landOk(Vector3.new(p.X, goal.Y, p.Z))
			if y and math.abs(y - goal.Y) < 6 then
				spot = Vector3.new(p.X, y, p.Z)
				break
			end
		end
		me.spotFor, me.spot = goal, spot
		return spot
	end

	-- ---- the flock's choices (the leader): feed a while, then travel; a scare - everyone up and far away; night - roost
	local function flockGo(goal, wheel, fast)
		flock.mode, flock.goal, flock.wheel, flock.fast = "travel", goal, wheel, fast
		flock.alt = (fast and rng:NextNumber(25, 55) or between(TRIP_ALT)) * math.clamp(flatDist(goal, leader().pos) / 120, 0.5, 1.2)
		flock.wheelLeft = wheel and (2 * math.pi) or 0
		flock.wheelCenter = leader().pos
		for i, o in ipairs(flock.members) do
			if o.state ~= "fly" then
				o.state, o.sub = "fly", "takeoff"
				o.takeoffAt = now + (i - 1) * rng:NextNumber(0.05, 0.25)
				o.takeT = 0
			end
		end
	end
	local function flockThink(dt)
		flock.left = (flock.left or 0) - dt
		if flock.mode == "feed" then
			if night() and not flock.roosting then
				local r = findRoost()
				flock.roosting = true
				flockGo(r, false, false)
			elseif not night() and flock.roosting then
				-- (morning: off from the roost to feed)
				flock.roosting = false
				local p = findPlace(leader().pos, TRAVEL_MIN, TRAVEL_RANGE * 0.6)
				if p then
					flockGo(p, false, false)
				end
			elseif not night() and flock.left <= 0 then
				local p = findPlace(leader().pos, TRAVEL_MIN, TRAVEL_RANGE * 0.6)
				if p then
					flockGo(p, rng:NextNumber() < WHEEL_CHANCE, false)
				else
					flock.left = 10
				end
			end
		end
	end
	local function scare(from)
		if flock.mode == "travel" and flock.fast then
			return
		end
		-- (far off - or, with water all round, as far as there's land)
		local p = findPlace(leader().pos, FLEE_DIST, FLEE_DIST + 120, from) or findPlace(leader().pos, FLEE_DIST * 0.6, TRAVEL_RANGE, from)
			or findPlace(leader().pos, 50, TRAVEL_RANGE, from) or findPlace(leader().pos, 40, TRAVEL_RANGE)
		if p then
			flockGo(p, false, true)
			flock.scaredFrom = from
		end
	end

	-- ---- walking on the ground
	local function walkTo(goal, speed, dt)
		local to = Vector3.new(goal.X - position.X, 0, goal.Z - position.Z)
		local d = to.Magnitude
		if d < 0.25 then
			return true
		end
		local ang = signedAngle(heading, to.Unit)
		heading = rotateFlat(heading, math.clamp(ang, -TURN * dt, TURN * dt))
		if math.abs(ang) > 1.2 then
			return false
		end
		local step = math.min(d, speed * dt)
		local p = position + heading * step
		local y, n = groundNear(p.X, p.Z, position.Y)
		if not y or math.abs(y - position.Y) > STEP_UP or n.Y < MIN_NORMAL_Y or workspace:Raycast(position + Vector3.new(0, 0.5, 0), heading * 0.8, params) then
			return true
		end
		-- (2026-12-03, user: "no animals interfering") walking: its body clear of anything built (BuildCover)
		if require(game:GetService("ReplicatedStorage"):WaitForChild("BuildCover")).step(model, position, heading, p, heading) then
			return true
		end
		position = Vector3.new(p.X, damp(position.Y, y, 12, dt), p.Z)
		me.moved = step / math.max(dt, 1e-3)
		return d - step < 0.25
	end
	local function feedSpot()
		local c = flock.goal or home
		for _ = 1, 10 do
			local p = position + Vector3.new(rng:NextNumber(-1, 1), 0, rng:NextNumber(-1, 1)).Unit * rng:NextNumber(1, 3)
			if flatDist(p, c) > FEED_SPREAD then
				p = position + flatOf(c - position) * rng:NextNumber(1, 3)
			end
			local y = groundNear(p.X, p.Z, position.Y)
			local ok = y ~= nil
			for _, o in ipairs(flock.members) do
				if o ~= me and flatDist(o.pos, p) < FEED_GAP then
					ok = false
				end
			end
			if ok then
				return Vector3.new(p.X, y, p.Z)
			end
		end
		return position
	end

	local function update(dt)
		refreshIgnore()
		refreshOthers()
		me.moved = 0
		if leader() == me then
			flockThink(dt)
		end
		-- hit: the flock goes
		local hitAt = model:GetAttribute("HitAt")
		if hitAt ~= me.lastHit then
			if typeof(hitAt) == "number" then
				snd.play("hurt")
			end
			me.lastHit = hitAt
			-- (away from the shooter - from a spot behind itself it could fly toward them, 2026-11-30)
			local id = model:GetAttribute("HitBy")
			local who = typeof(id) == "number" and Players:GetPlayerByUserId(id)
			local wr = who and who.Character and who.Character:FindFirstChild("HumanoidRootPart")
			scare(wr and wr.Position or (position - heading * 4))
		end
		-- (an arrow landing near it or whooshing past: the flock goes up and flies off, away from the shooter)
		do
			local spookSpot, spookFrom = Relocate.claim(model, position)
			if spookSpot then
				scare(spookFrom)
			end
		end
		-- danger seen from the ground: an animal, an NPC, a player close (or running at it)
		if me.state == "ground" and now >= (me.lookAt or 0) then
			me.lookAt = now + 0.3
			for _, o in ipairs(others) do
				if o.part.Parent then
					local r = o.npc and SCARE_NPC or (SCARE_ANIMAL + o.size * 0.5)
					if flatDist(o.part.Position, position) < r and math.abs(o.part.Position.Y - position.Y) < 25 then
						scare(o.part.Position)
						break
					end
				end
			end
			local folks = Players:GetPlayers() -- (and the zombies / cavemen, like people - 2026-12-03)
			for _, e in ipairs(NpcThreats.list()) do
				table.insert(folks, { Character = e.model })
			end
			for _, pl in ipairs(folks) do
				local root = pl.Character and pl.Character:FindFirstChild("HumanoidRootPart")
				if root then
					local d = flatDist(root.Position, position)
					local v = root.AssemblyLinearVelocity
					local running = Vector3.new(v.X, 0, v.Z).Magnitude > RUNNER_SPEED
					if (d < SCARE_PLAYER or (running and d < SCARE_RUNNER)) and math.abs(root.Position.Y - position.Y) < 10 then
						scare(root.Position)
						break
					end
				end
			end
		end

		if me.state == "ground" then
			-- ======== feeding: a few steps (head bobbing), pecks, a look about; sitting still at the roost at night
			local roosting = flock.roosting and night()
			vel = Vector3.zero
			pitch = damp(pitch, 0, 6, dt)
			roll = damp(roll, 0, 6, dt)
			me.left -= dt
			if roosting then
				play("Idle", 0.25)
			elseif me.sub == "walk" then
				if walkTo(me.goal, WALK_SPEED * scale, dt) then
					me.sub, me.left = "peck", 0
					play("WalkToIdle")
				else
					if me.clip ~= "Walk" and me.clip ~= "ToWalk" then
						play("ToWalk")
					elseif me.clip == "ToWalk" and clipDone() then
						play("Walk")
					end
					if me.clip == "Walk" then
						me.rate = math.max(0.6, (me.moved or 0) / (WALK_GROUND * scale))
					end
				end
			elseif me.sub == "peck" then
				if me.clip == "WalkToIdle" and not clipDone() then
					-- (stopping)
				elseif me.clip ~= "Peck" then
					play("Peck", rng:NextNumber(0.9, 1.2))
				elseif clipDone() then
					local r = rng:NextNumber()
					if r < 0.45 then
						play("Peck", rng:NextNumber(0.9, 1.2))
						me.clipT = 0
					elseif r < 0.7 then
						me.sub, me.left = "look", rng:NextNumber(1.5, 4)
						play(rng:NextNumber() < 0.5 and "Idle" or "IdleR")
					else
						me.sub, me.goal = "walk", feedSpot()
					end
				end
			elseif me.sub == "look" then
				if me.left <= 0 then
					me.sub, me.goal = "walk", feedSpot()
				end
			else
				me.sub, me.goal = "walk", feedSpot()
			end
			local gy2 = groundNear(position.X, position.Z, position.Y)
			if gy2 then
				position = Vector3.new(position.X, damp(position.Y, gy2, 10, dt), position.Z)
			end
		else
			-- ======== flying
			local L = leader()
			if me.sub == "takeoff" then
				-- (up: wings out, a steep climb away)
				if now < (me.takeoffAt or 0) then
					play("Idle")
				else
					me.takeT += dt
					if me.clip ~= "ToFly" and me.clip ~= "Fly" then
						play("ToFly", 1.2)
					elseif me.clip == "ToFly" and clipDone() then
						play("Fly", 1.3)
					end
					local away = flatOf(flock.goal - position)
					heading = rotateFlat(heading, math.clamp(signedAngle(heading, away), -TURN * dt, TURN * dt))
					vel = vel:Lerp(heading * 10 * scale + Vector3.new(0, TAKEOFF_CLIMB * scale, 0), math.min(1, dt * 4))
					-- (2026-12-03, user: "no animals interfering") a wall / roof right ahead: straight up, wings clear of it (BuildCover)
					if require(game:GetService("ReplicatedStorage"):WaitForChild("BuildCover")).pointIn(position + vel * dt, math.max(1.2 * scale, body.Size.X)) then
						vel = Vector3.new(0, math.max(vel.Y, TAKEOFF_CLIMB * scale), 0)
					end
					position += vel * dt
					if me.takeT >= TAKEOFF_TIME then
						me.sub = "cruise"
					end
				end
			elseif me.sub == "cruise" or me.sub == "land" then
				if now >= (flock.goalCheckAt or 0) and flock.goal then
					flock.goalCheckAt = now + 0.3
					local th = spotThreat(flock.goal)
					if th then
						-- (someone's there: another spot, away from them - the flock flies on)
						local p = findPlace(flock.goal, 50, TRAVEL_RANGE * 0.6, th) or findPlace(position, 40, TRAVEL_RANGE)
						if p then
							flock.goal = p
							flock.wheel, flock.wheelLeft = false, 0
						end
						for _, o in ipairs(flock.members) do
							if o.state == "fly" and o.sub == "land" then
								o.sub = "cruise"
								o.spiraling = false
							end
						end
					end
				end
			end
			if me.state ~= "fly" then
				-- (nothing)
			elseif me.sub == "cruise" then
				-- (to the goal with the flock: each in its place round the leader; the leader wheels round first sometimes)
				local target
				local speed = (flock.fast and FLEE_SPEED or FLY_SPEED) * scale
				if L == me then
					if flock.wheel and flock.wheelLeft > 0 then
						local c = flock.wheelCenter
						local rel = flatOf(position - c)
						target = c + rotateFlat(rel, 0.5) * 40
						local before = me.prevRel or rel
						flock.wheelLeft -= math.abs(signedAngle(before, rel))
						me.prevRel = rel
					else
						target = flock.goal
					end
				elseif L.state ~= "fly" or flatDist(flock.goal, position) < 30 then
					-- (the leader's down / nearly there: to its own landing spot)
					target = mySpot()
				else
					local lh = flatOf(L.vel or L.heading)
					local right = lh:Cross(Vector3.yAxis)
					target = L.pos + right * me.offset.X + lh * (me.offset.Z - FLY_SPREAD) + Vector3.new(0, me.offset.Y, 0)
					local dl = flatDist(target, position)
					speed = math.clamp(L.speedNow or speed, 0, speed * 1.4) + math.clamp(dl - 2, -6, 14)
				end
				-- (height: this trip's height over the ground, rising and dipping; flapping climbs a little, gliding sinks a
				-- little; the way curving while far off. Nearing the goal, a long glide down, slowing)
				local gyB = groundBelow(position.X, position.Z, position.Y + 60) or (position.Y - me.alt)
				local dGoal = flatDist(flock.goal, position)
				me.flapLeft = (me.flapLeft or between(FLAP_TIME)) - dt
				if me.flapLeft <= 0 then
					me.gliding = not me.gliding
					me.flapLeft = me.gliding and between(GLIDE_TIME) or between(FLAP_TIME)
				end
				local trip = (flock.alt or me.alt) + (me.alt - 28) * 0.15
				local undulate = UNDULATE * math.noise(now * 0.18, me.seedN) + 2.5 * math.sin(now * 0.8 + me.seedN)
				local cruiseH = math.max(6, (trip + undulate) * scale + (me.gliding and -2 or 1.5))
				local wantY = gyB + cruiseH
				if L == me and dGoal > 70 and flock.wheelLeft <= 0 then
					local bend = WANDER * math.noise(now * 0.12, me.seedN + 50)
					target = position + rotateFlat(flatOf(target - position), bend) * math.min(dGoal, 60)
				end
				local approaching = dGoal < APPROACH and (L == me and flock.wheelLeft <= 0 or L ~= me)
				if approaching then
					local goalGround = math.max(flock.goal.Y, gyB)
					local above = position.Y - goalGround
					local myGoal0 = (L == me) and flock.goal or mySpot()
					if (me.spiraling or (above > SPIRAL_ABOVE + 4 and dGoal < APPROACH * 0.6)) and above > SPIRAL_ABOVE then
						-- (high over it: circling down round it, wings out)
						me.spiraling = true
						local rel = flatOf(position - myGoal0)
						target = myGoal0 + rotateFlat(rel, (me.seedN % 2 < 1) and 0.7 or -0.7) * SPIRAL_R
						wantY = position.Y - 5
						speed = speed * 0.7
						me.gliding = true
					else
						-- (low enough: the glide in - holding its height a while, then down more steeply near the spot)
						me.spiraling = false
						local k = math.clamp(dGoal / APPROACH, 0, 1)
						wantY = goalGround + 2.5 + (math.min(cruiseH, above + 2) - 2.5) * k ^ 0.6
						speed = speed * (0.45 + 0.55 * k)
					end
				else
					me.spiraling = false
				end
				-- (the terrain ahead: up over it)
				local ahead = workspace:Raycast(position, flatOf(vel.Magnitude > 1 and vel or heading) * 40, params)
				if ahead then
					wantY = math.max(wantY, ahead.Position.Y + 12)
				end
				local to = Vector3.new(target.X - position.X, 0, target.Z - position.Z)
				local flatV = to.Magnitude > 0.5 and to.Unit * speed or Vector3.zero
				-- (keeping off the others)
				for _, o in ipairs(flock.members) do
					if o ~= me and o.state == "fly" then
						local rel = position - o.pos
						if rel.Magnitude < FLY_GAP and rel.Magnitude > 0.01 then
							flatV += flatOf(rel) * (FLY_GAP - rel.Magnitude) * 4
						end
					end
				end
				local want = flatV + Vector3.new(0, math.clamp((wantY - position.Y) * 1.0, -12, 10), 0)
				local dv = want - vel
				local maxDv = FLY_ACCEL * dt
				if dv.Magnitude > maxDv then
					dv = dv.Unit * maxDv
				end
				local oldH = heading
				vel += dv
				position += vel * dt
				if Vector3.new(vel.X, 0, vel.Z).Magnitude > 1 then
					heading = flatOf(vel)
				end
				local turn = signedAngle(oldH, heading) / math.max(dt, 1e-3)
				roll = damp(roll, math.clamp(-turn * 0.35, -0.8, 0.8), 4, dt)
				pitch = damp(pitch, math.clamp(math.atan2(vel.Y, math.max(Vector3.new(vel.X, 0, vel.Z).Magnitude, 4)), -0.5, 0.5), 4, dt)
				-- (wings: beating - faster climbing - or held out in a glide, sinking / coming down)
				if (me.gliding and vel.Y < 4) or vel.Y < -5 then
					play("Fly", 0)
					me.clipT = 0.2
				else
					play("Fly", 1 + vel.Magnitude / (FLY_SPEED * scale) * 0.3 + math.max(0, vel.Y) * 0.05)
				end
				-- (landing: down at the spot, wings back)
				local myGoal = (L == me) and flock.goal or mySpot()
				local hNow = position.Y - (groundBelow(myGoal.X, myGoal.Z, position.Y + 5) or myGoal.Y)
				if flatDist(myGoal, position) < 9 and hNow < 7 then
					-- (just short of its spot, low: the flare onto it)
					me.sub = "land"
					me.landAt = myGoal
				end
			elseif me.sub == "land" then
				-- (the flare: nose up, wings beating hard, slowing to a stop over its spot, then down onto its feet)
				local spot = me.landAt or position
				local gyL = groundBelow(spot.X, spot.Z, math.max(position.Y, spot.Y) + 5) or spot.Y
				local to = Vector3.new(spot.X - position.X, 0, spot.Z - position.Z)
				local flatSpeed = math.min(Vector3.new(vel.X, 0, vel.Z).Magnitude, to.Magnitude * 1.8)
				local flatV = to.Magnitude > 0.2 and to.Unit * flatSpeed or Vector3.zero
				local h = position.Y - gyL
				vel = vel:Lerp(flatV + Vector3.new(0, math.clamp(-h * 1.2, -4, -0.8), 0), math.min(1, dt * 3))
				position += vel * dt
				pitch = damp(pitch, h > 1 and 0.45 or 0, 6, dt)
				roll = damp(roll, 0, 6, dt)
				if to.Magnitude > 0.5 then
					heading = heading:Lerp(to.Unit, math.min(1, dt * 2)).Unit
				end
				if h < 1.2 then
					play("FlyToIdle")
				else
					play("Fly", 2)
				end
				if position.Y <= gyL + 0.05 then
					position = Vector3.new(position.X, gyL, position.Z)
					vel = Vector3.zero
					me.state, me.sub, me.left = "ground", "look", rng:NextNumber(0.5, 1.5)
					-- (all down: the flock feeds here a while)
					local allDown = true
					for _, o in ipairs(flock.members) do
						if o.state ~= "ground" then
							allDown = false
						end
					end
					if allDown then
						flock.mode, flock.left, flock.fast = "feed", between(FEED_TIME), false
					end
				end
			end
		end

		-- ---- the body
		me.pos, me.vel = position, vel
		me.speedNow = Vector3.new(vel.X, 0, vel.Z).Magnitude
		local look = heading * math.cos(pitch) + Vector3.new(0, math.sin(pitch), 0)
		local base = position + Vector3.new(0, bodyUp, 0)
		body.CFrame = CFrame.lookAt(base, base + look) * CFrame.Angles(0, 0, roll)

		-- ---- the bones (crossfading clips)
		me.clipT += dt * me.rate
		me.prevT += dt
		me.fade = math.min(1, me.fade + dt / 0.2)
		local cur, prev = clips[me.clip], me.prevClip and clips[me.prevClip]
		local k = me.fade * me.fade * (3 - 2 * me.fade)
		for _, bn in ipairs(boneList) do
			local cf = sample(cur, me.clipT, bn.Name)
			if prev and k < 1 then
				cf = sample(prev, me.prevT, bn.Name):Lerp(cf, k)
			end
			bn.Transform = cf
		end
		snd.update()
		local doing = me.state .. "/" .. tostring(me.sub) .. (flock.fast and " (fleeing)" or "") .. (flock.roosting and " (roost)" or "")
		if me.doing ~= doing then
			me.doing = doing
			model:SetAttribute("Doing", doing)
		end
	end

	local function stop()
		local i = table.find(flock.members, me)
		if i then
			table.remove(flock.members, i)
		end
		for _, bn in ipairs(boneList) do
			if bn.Parent then
				bn.Transform = CFrame.identity
			end
		end
	end
	return update, body, stop
end

-- ============================================================================================
-- every pigeon from one loop
-- ============================================================================================
local running = {}
local function tryStart(m)
	if running[m] or not m:IsA("Model") then
		return
	end
	-- (its own start: put back while still starting, the newer start owns it - two ran for one animal, 2026-11-29)
	local token = { starting = true }
	running[m] = token
	task.spawn(function()
		local ok, update, root, stop = pcall(startPigeon, m)
		if not ok then
			warn("PigeonBrain: " .. m:GetFullName() .. ": " .. tostring(update))
		end
		if ok and update and m.Parent and running[m] == token then
			running[m] = { update = update, root = root, stop = stop, acc = 0, stagger = rng:NextInteger(0, 3) }
		else
			if ok and stop then
				stop()
			end
			if running[m] == token then
				running[m] = nil
			end
		end
	end)
end
local function stopPigeon(m)
	local c = running[m]
	running[m] = nil
	if c and c.stop then
		c.stop()
	end
end
for _, m in ipairs(CollectionService:GetTagged("Pigeon")) do
	tryStart(m)
end
CollectionService:GetInstanceAddedSignal("Pigeon"):Connect(tryStart)
CollectionService:GetInstanceRemovedSignal("Pigeon"):Connect(stopPigeon)
-- (UPDATE 140: this screen takes the pigeons over - each starts again from where it is now, AnimalSync)
AnimalSync.onGain("Pigeon", function()
	for m in pairs(running) do
		stopPigeon(m)
		AnimalSync.cleanLocal(m)
	end
	for _, m in ipairs(CollectionService:GetTagged("Pigeon")) do
		tryStart(m)
	end
end)

local rescanAt = 2
local frame = 0
RunService.PreRender:Connect(function(dt)
	frame += 1
	now += math.min(dt, 0.35)
	rescanAt -= dt
	if rescanAt <= 0 then
		rescanAt = 2
		for _, m in ipairs(CollectionService:GetTagged("Pigeon")) do
			if not running[m] and m:FindFirstChildWhichIsA("MeshPart") then
				tryStart(m)
			end
		end
	end
	local camera = workspace.CurrentCamera
	local camPos = camera and camera.CFrame.Position or Vector3.zero
	-- (UPDATE 140: only on the screen that runs this species - AnimalSync; the LOD by the nearest player too, not just
	-- this camera: it runs them for everyone)
	local syncOwned = AnimalSync.owns("Pigeon")
	for m, c in pairs(running) do
		if c.update then
			if not m.Parent or not c.root.Parent then
				stopPigeon(m)
			elseif syncOwned then
				local d = AnimalSync.near(c.root.Position, camPos)
				local every = d < LOD_NEAR and 1 or (d < LOD_MID and 2 or (d < LOD_FAR and 4 or 0))
				c.acc += dt
				if every == 0 then
					c.acc = 0
				elseif (frame + c.stagger) % every == 0 then
					local ok, err = pcall(c.update, math.min(c.acc, 0.35))
					c.acc = 0
					if not ok then
						warn("PigeonBrain: " .. m:GetFullName() .. ": " .. tostring(err))
						stopPigeon(m)
					end
				end
			end
		end
	end
end)