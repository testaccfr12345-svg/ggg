-- HenBrain: ONE client script that runs every hen in the game (CollectionService tag "Hen").
-- Put it in StarterPlayer > StarterPlayerScripts as a LocalScript. Each hen model (SKM_Hen_Animations) needs its
-- HenClips folder (the baked Idle, Look, Idle2, Shake, Walk, Run, Fly, Eat, Sleep, SleepStand). The server side is
-- HenServer (the Hit event for weapons).
--
-- How hens live (sources + footage, 2026-11-20 - a hen and a rooster foraging, tame hens pecking round a person's feet):
--  * a flock: they forage close together (a body length or two apart), drift over the ground as a group, roost
--    together. One works alone too; more hens put near each other (within FLOCK_RANGE) are one flock by themselves.
--  * the day: mostly foraging - head down pecking, a step or two, peck again, the head coming up now and then to look
--    round; standing about, preening, a ruffle and shake of the feathers; now and then a dust bath (lying down, wings
--    flapping dust into the feathers, then up and a big shake). Most active morning and evening.
--  * night: at dusk they gather where they roost and settle down close together, sitting, head tucked, till dawn.
--  * people: tame - they don't run from you (they peck round your feet). Stepped on, they just walk out of the way.
--  * hit: a squawking run with the wings flapping, zigzagging away; the rest of the flock scatters a few steps too;
--    then a while head-up and watchful before they go back to pecking.

-- (keeps its drawn body on the ground once it keeps still: asleep, lying, sitting, standing - AnimalGroundContact)
local GroundContact = require(game:GetService("ReplicatedStorage"):WaitForChild("AnimalGroundContact"))
-- (shot from far away: it runs off and settles somewhere new - AnimalRelocate)
local Relocate = require(game:GetService("ReplicatedStorage"):WaitForChild("AnimalRelocate"))
local NpcThreats = require(game:GetService("ReplicatedStorage"):WaitForChild("NpcThreats")) -- (zombies / cavemen count as people - 2026-12-03)
local RunService = game:GetService("RunService")
-- (UPDATE 140, 2026-12-06: one screen runs each species, the others show it - ReplicatedStorage.AnimalSync. What this
-- script makes on an animal is tagged (`Instance`), so a restart can clear it)
local AnimalSync = require(game:GetService("ReplicatedStorage"):WaitForChild("AnimalSync"))
local Instance = AnimalSync.instances
local Players = game:GetService("Players")
local CollectionService = game:GetService("CollectionService")
local Lighting = game:GetService("Lighting")

-- ============================================================================================
-- tunables
-- ============================================================================================
-- the body: the mesh's middle is BODY_UP above the ground under its feet (the hen is ~2.9 studs tall)
local BODY_UP = 1.45
-- speeds (studs/s): walking, the little steps between pecks, running off when hit; the ground each clip covers per
-- second at its normal rate (so the feet don't slide)
local WALK_SPEED = 2.2
local FORAGE_STEP = 1.1
local RUN_SPEED = 9
local WALK_GROUND = 1.18
local RUN_GROUND = 3.4
-- turning (radians/s)
local TURN = 4
local TURN_RUN = 7
-- the ground: the most it steps up / down in one stride, the steepest slope it walks (surface normal's Y), how far it
-- looks ahead for a wall
local STEP_UP = 0.9
local MIN_NORMAL_Y = 0.55
local WALL_LOOK = 1
-- the flock: hens within FLOCK_RANGE of each other at the start are one flock (the first one leads where they
-- forage); each forages within FORAGE_RADIUS (+ a little per hen) of the flock's spot, at least SPACING from the
-- others; the spot drifts on every DRIFT s; the flock stays within HOME_RANGE of where they were put
local FLOCK_RANGE = 40
local FORAGE_RADIUS = 5
local SPACING = 1.6
local DRIFT = { 40, 90 }
local HOME_RANGE = 45
-- the day (each "bout" picks one): pecking 4-9 pecks of the Eat clip with steps between, standing (preening / looking
-- about), a dust bath; the chances by day and when
local DAY_BOUTS = { forage = 0.74, stand = 0.23, dust = 0.03 }
local FORAGE_PECKS = { 2, 5 }
local STAND_TIME = { 4, 10 }
local DUST_TIME = { 12, 20 }
-- night: sleeping 20:00 to 5:30; at dusk (from DUSK) they gather at the roost and settle; sitting this far apart
local DUSK = 19.3
local ROOST_SPACING = 1.4
-- someone right on top of it (stepped on): it walks out of the way
local NUDGE = 1.6
-- hit: it runs this long (s), the flock mates within ALARM_RANGE scatter for ALARM_RUN s; then watchful WARY s
local FLEE_TIME = { 3, 5 }
local ALARM_RANGE = 18
local ALARM_RUN = { 1.2, 2.2 }
local WARY = { 8, 15 }
-- crossfade between clips (s)
local FADE = 0.25
-- updates by camera distance
local LOD_NEAR, LOD_MID, LOD_FAR = 120, 250, 400

local rng = Random.new()
local now = 0

-- ============================================================================================
-- SOUNDS (2026-11-20, made with ElevenLabs - files in "Sounds/Hen"; ids are the uploaded Roblox audio,
-- "rbxassetid://0" = not uploaded yet: skipped). start / stop = the part of the file that is the sound (measured),
-- vol = loudness (vol * 0.5 is used). Soft clucks foraging, a cackle now and then, a panicked squawk with wing flaps when
-- hit (the flock mates' alarm clucks as they scatter), the ruffle of a shake, flaps dust-bathing, a sleepy purr at the
-- roost.
-- ============================================================================================
local HEN_SOUNDS = {
	cluck = { { id = "rbxassetid://83415919579858", start = 0.9, stop = 2.5, vol = 4 }, { id = "rbxassetid://137051143323671", start = 0.3, stop = 1.7, vol = 3 }, { id = "rbxassetid://134931766381260", start = 0.15, stop = 1.55, vol = 3 } },
	cackle = { { id = "rbxassetid://97003027704717", start = 0.08, stop = 1.8, vol = 1.2 }, { id = "rbxassetid://118021068693355", start = 0.06, stop = 1.7, vol = 1.1 } },
	squawk = { { id = "rbxassetid://119912792749355", start = 0.1, stop = 0.82, vol = 1.3 }, { id = "rbxassetid://111499411593932", start = 0.08, stop = 0.72, vol = 1 } },
	alarm = { { id = "rbxassetid://129356404348565", start = 0.02, stop = 0.34, vol = 2 }, { id = "rbxassetid://75885615164803", start = 0.08, stop = 0.4, vol = 1.6 } },
	flap = { { id = "rbxassetid://100751179062206", start = 0.4, stop = 1.2, vol = 5 }, { id = "rbxassetid://129439173139951", start = 0.7, stop = 1.5, vol = 5 } },
	ruffle = { { id = "rbxassetid://139617588257432", start = 0.08, stop = 0.86, vol = 4.5 }, { id = "rbxassetid://100027137121990", start = 0.1, stop = 0.84, vol = 4 } },
	purr = { { id = "rbxassetid://91587009120010", start = 0.06, stop = 1.4, vol = 6 }, { id = "rbxassetid://115600349128672", start = 0.3, stop = 1.42, vol = 8 } },
}
-- how far each carries (studs)
local HEN_SOUND_RANGE = { cluck = 22, cackle = 90, squawk = 80, alarm = 50, flap = 30, ruffle = 14, purr = 12 }
-- the voice: one at a time (squawk > alarm > cackle > cluck > purr); flaps and ruffles go alongside
local HEN_VOICE = { squawk = 5, alarm = 4, cackle = 3, cluck = 2, purr = 1 }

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
local function pick(weights)
	local total = 0
	for _, w in pairs(weights) do
		total += w
	end
	local r = rng:NextNumber() * total
	local last
	for k, w in pairs(weights) do
		last = k
		r -= w
		if r <= 0 then
			return k
		end
	end
	return last
end
local function clock()
	return Lighting.ClockTime
end
local function night()
	local h = clock()
	return h >= 20 or h < 5.5
end
local function dusk()
	local h = clock()
	return h >= DUSK and h < 20
end
-- rays past every hen and every character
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
	for _, m in ipairs(CollectionService:GetTagged("Hen")) do
		table.insert(list, m)
	end
	-- (and every other animal, dead bodies, arrows: not ground to stand on - 2026-11-29)
	for _, m in ipairs(workspace:GetChildren()) do
		if (m:IsA("Model") and m.Name:sub(1, 4) == "SKM_") or m.Name == "AnimalCorpses" or m.Name == "BowFx" or m.Name == "StuckArrows" or m.Name == "AnimalGhost" then
			table.insert(list, m)
		end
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
-- the ground at x, z near a height: its height and normal - nil if there's none, or it's water
local function groundAt(x, z, nearY)
	local r = workspace:Raycast(Vector3.new(x, nearY + 3, z), Vector3.new(0, -9, 0), params)
	if not r or r.Material == Enum.Material.Water then
		return nil
	end
	return r.Position.Y, r.Normal
end

-- the baked clips (shared)
local clipCache = {}
local function loadClip(ms)
	local ok, data = pcall(require, ms)
	if not ok or not data then
		return nil
	end
	local key = ms.Name .. "|" .. tostring(data.length) .. "|" .. tostring(data.frames)
	if clipCache[key] then
		return clipCache[key]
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
	clipCache[key] = clip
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

-- the flocks: hens put within FLOCK_RANGE of each other
local flocks = {}

-- ============================================================================================
-- one hen
-- ============================================================================================
local function startHen(model)
	-- (with streaming on, the model is there at once but its body only comes in as you get near: it waits for it)
	local body = model:FindFirstChildWhichIsA("MeshPart")
	while not body and model.Parent do
		task.wait(0.5)
		body = model:FindFirstChildWhichIsA("MeshPart")
	end
	if not body then
		return nil
	end
	local folder = model:WaitForChild("HenClips", 20)
	local clips = {}
	for _, n in ipairs({ "Idle", "Look", "Idle2", "Shake", "Walk", "Run", "Fly", "Eat", "Sleep", "SleepStand" }) do
		clips[n] = folder and folder:FindFirstChild(n) and loadClip(folder[n])
		if not clips[n] then
			warn("HenBrain: " .. model:GetFullName() .. " is missing HenClips." .. n)
			return nil
		end
	end
	body.Anchored = true
	-- (tiny: players walk through it rather than tripping on it; it steps out of their way)
	body.CanCollide = false
	local bones, boneList, wingBones = {}, {}, {}
	for _, b in ipairs(body:GetDescendants()) do
		if b:IsA("Bone") then
			b.Transform = CFrame.identity
			bones[b.Name] = b
			table.insert(boneList, b)
			if b.Name:find("Wing") or b.Name:find("Elbow") or b.Name:find("Wrist") or b.Name:find("Shoulder") or b.Name:find("Scapula") then
				wingBones[b] = true
			end
		end
	end

	refreshIgnore()
	-- where it was put: the ground under its feet - wait for it (with streaming the terrain comes in late, and a ray
	-- that finds the baseplate under the island would put it inside the island)
	local start = body.Position
	local gy = groundAt(start.X, start.Z, start.Y - BODY_UP)
	while (not gy or gy < start.Y - BODY_UP - 8) and model.Parent do
		task.wait(1)
		refreshIgnore()
		gy = groundAt(start.X, start.Z, start.Y - BODY_UP)
	end
	if not gy then
		return nil
	end
	local position = Vector3.new(start.X, gy, start.Z)
	local home = position
	local heading = flatOf(body.CFrame.LookVector)

	-- its flock
	local flock
	for _, f in ipairs(flocks) do
		if flatDist(f.home, home) < FLOCK_RANGE then
			flock = f
			break
		end
	end
	if not flock then
		flock = { members = {}, home = home, spot = home, driftAt = 0 }
		table.insert(flocks, flock)
	end
	local me = {
		model = model, pos = position, flock = flock, state = "forage", left = 0, goal = nil,
		clip = "Idle", clipT = 0, prevClip = nil, prevT = 0, fade = 1, rate = 1, reverse = false,
		pecks = 0, sitting = false, wingFlap = 0, roostSpot = nil, lastHit = model:GetAttribute("HitAt"),
	}
	table.insert(flock.members, me)
	local function leader()
		return flock.members[1] or me
	end
	local function myIndex()
		return table.find(flock.members, me) or 1
	end

	-- ---- clips: change to another (crossfading); one-shot clips hold their last frame; played backwards for sitting
	local function play(name, rate, reverse)
		if me.clip == name and me.reverse == (reverse or false) then
			me.rate = rate or me.rate
			return
		end
		me.prevClip, me.prevT, me.prevReverse = me.clip, me.clipT, me.reverse
		me.clip, me.clipT, me.rate, me.reverse, me.fade = name, 0, rate or 1, reverse or false, 0
	end
	local function clipDone()
		local c = clips[me.clip]
		return not c.loop and me.clipT >= c.length - 0.02
	end
	local function clipTime(name, t, reverse)
		local c = clips[name]
		if reverse then
			return c.length - math.min(t, c.length)
		end
		return t
	end

	-- ---- the ground and walking: a step toward a point, if the ground there is fine (not water, not a wall, not a
	-- drop or climb too big, not too steep); returns true once there
	local function stepOk(p, dir)
		local y, n = groundAt(p.X, p.Z, position.Y)
		if not y or math.abs(y - position.Y) > STEP_UP or n.Y < MIN_NORMAL_Y then
			return nil
		end
		if workspace:Raycast(position + Vector3.new(0, 0.9, 0), dir * WALL_LOOK, params) then
			return nil
		end
		return y
	end
	local function walkTo(goal, speed, turnRate, dt)
		speed *= Relocate.limpFactor(model) -- (a leg shot: it limps - slower)
		local to = Vector3.new(goal.X - position.X, 0, goal.Z - position.Z)
		local d = to.Magnitude
		if d < 0.3 then
			return true
		end
		local want = to.Unit
		local ang = signedAngle(heading, want)
		heading = rotateFlat(heading, math.clamp(ang, -turnRate * dt, turnRate * dt))
		if math.abs(ang) > 1.2 then
			-- (turning round on the spot first)
			me.moved = 0
			return false
		end
		local step = math.min(d, speed * dt)
		for _, a in ipairs({ 0, 0.5, -0.5, 1, -1 }) do
			local dir = rotateFlat(heading, a)
			local p = position + dir * step
			local y = stepOk(p, dir)
			-- (2026-12-03, user: "no animals interfering") its body clear of anything built (BuildCover)
			if y and require(game:GetService("ReplicatedStorage"):WaitForChild("BuildCover")).step(model, position, dir, p, heading) then
				y = nil
			end
			if y then
				position = Vector3.new(p.X, damp(position.Y, y, 12, dt), p.Z)
				if a ~= 0 then
					heading = rotateFlat(heading, math.clamp(a, -turnRate * dt, turnRate * dt))
				end
				me.moved = step / math.max(dt, 1e-3)
				return d - step < 0.3
			end
		end
		-- (blocked: give up on this goal)
		me.moved = 0
		me.blocked = true
		return true
	end
	-- a spot to forage at: near the flock's spot, on good ground, not too near the other hens
	local function forageSpot()
		local n = #flock.members
		local R = FORAGE_RADIUS + n * 0.8
		for _ = 1, 12 do
			local a = rng:NextNumber(0, 2 * math.pi)
			local r = rng:NextNumber(0, R)
			local p = flock.spot + Vector3.new(math.cos(a) * r, 0, math.sin(a) * r)
			-- (a short way from where it is, mostly)
			if flatDist(p, position) > 4 then
				p = position + flatOf(p - position) * rng:NextNumber(1.5, 4)
			end
			local y = groundAt(p.X, p.Z, position.Y)
			if y and math.abs(y - position.Y) < 3 then
				local ok = true
				for _, o in ipairs(flock.members) do
					if o ~= me and flatDist(o.pos, p) < SPACING then
						ok = false
					end
				end
				if ok then
					return Vector3.new(p.X, y, p.Z)
				end
			end
		end
		return position + rotateFlat(heading, rng:NextNumber(-1.5, 1.5)) * 1.5
	end
	-- the leader moves the flock's spot on now and then (within HOME_RANGE of home)
	local function flockThink()
		if now < flock.driftAt then
			return
		end
		flock.driftAt = now + between(DRIFT)
		for _ = 1, 12 do
			local a = rng:NextNumber(0, 2 * math.pi)
			local p = flock.spot + Vector3.new(math.cos(a), 0, math.sin(a)) * rng:NextNumber(6, 14)
			if flatDist(p, home) <= HOME_RANGE then
				local y = groundAt(p.X, p.Z, position.Y)
				if y and math.abs(y - position.Y) < 4 then
					flock.spot = Vector3.new(p.X, y, p.Z)
					return
				end
			end
		end
	end
	-- the roost: the flock settles round where it lives (home), each in its own place, close together
	local function roostSpot()
		local i = myIndex()
		if i == 1 then
			return flock.home
		end
		local ring = math.ceil((i - 1) / 6)
		local a = (i - 2) * (2 * math.pi / 6) + ring * 0.5
		local p = flock.home + Vector3.new(math.cos(a), 0, math.sin(a)) * ROOST_SPACING * ring
		local y = groundAt(p.X, p.Z, flock.home.Y)
		return y and Vector3.new(p.X, y, p.Z) or flock.home
	end

	-- ---- what it does
	local function newBout()
		me.blocked = false
		local k = pick(DAY_BOUTS)
		if k == "forage" then
			me.state, me.pecks, me.goal = "forage", rng:NextInteger(FORAGE_PECKS[1], FORAGE_PECKS[2]), forageSpot()
			me.sub = "walk"
		elseif k == "stand" then
			me.state, me.left = "stand", between(STAND_TIME)
			me.sub = nil
		else
			me.state, me.left = "dust", between(DUST_TIME)
			me.sub = "down"
		end
	end
	local function sitDown()
		play("SleepStand", 1, true)
		me.sitting = true
	end
	local function standUp()
		play("SleepStand", 1, false)
		me.sitting = false
	end

	-- ---- sounds: a few ready Sound objects on the hen (loaded at the start, reused - they play on the exact frame)
	local snd = { pool = {}, voice = { untilT = 0 }, queue = {}, nextCluck = now + rng:NextNumber(2, 8), nextCackle = now + rng:NextNumber(60, 200), lastClip = nil }
	do
		local preload = {}
		for kind, list in pairs(HEN_SOUNDS) do
			snd.pool[kind] = {}
			local range = HEN_SOUND_RANGE[kind] or 20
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
		if cam and (cam.CFrame.Position - where).Magnitude > (HEN_SOUND_RANGE[kind] or 20) then
			return
		end
		local prio = HEN_VOICE[kind]
		local v = snd.voice
		if prio and now < v.untilT + 0.1 then
			if v.snd and prio > (HEN_VOICE[v.kind] or 0) then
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
	function snd.later(delay, kind, volMul)
		table.insert(snd.queue, { t = now + delay, kind = kind, vol = volMul })
	end
	-- once a frame: what's due; soft clucks foraging / standing about by day, a cackle now and then; the ruffle of a
	-- shake; wing flaps running off and dust-bathing
	function snd.update(dt)
		for i = #snd.queue, 1, -1 do
			local q = snd.queue[i]
			if now >= q.t then
				table.remove(snd.queue, i)
				snd.play(q.kind, q.vol)
			end
		end
		local st = me.state
		if (st == "forage" or st == "stand") and not me.sitting then
			if now >= snd.nextCluck then
				snd.nextCluck = now + rng:NextNumber(4, 11)
				snd.play("cluck", rng:NextNumber(0.7, 1))
			end
			if now >= snd.nextCackle then
				snd.nextCackle = now + rng:NextNumber(90, 240)
				snd.play("cackle")
			end
		end
		if me.clip == "Shake" and snd.lastClip ~= "Shake" then
			snd.later(0.1, "ruffle")
		end
		snd.lastClip = me.clip
		if (st == "flee" or (st == "dust" and me.sub == "bathe")) and now >= (snd.nextFlap or 0) then
			snd.nextFlap = now + (st == "flee" and rng:NextNumber(0.7, 1.1) or rng:NextNumber(1.5, 2.6))
			snd.play("flap", st == "flee" and 1 or 0.7)
		end
	end

	local function update(dt)
		refreshIgnore()
		me.pos = position
		me.moved = 0
		if leader() == me then
			flockThink()
		end
		-- hit: it runs off squawking, wings flapping; its flock mates nearby scatter a little
		local hitAt = model:GetAttribute("HitAt")
		if hitAt ~= me.lastHit then
			me.lastHit = hitAt
			local id = model:GetAttribute("HitBy")
			local p = typeof(id) == "number" and Players:GetPlayerByUserId(id) or nil
			local from = p and p.Character and p.Character:FindFirstChild("HumanoidRootPart")
			local fromPos = from and from.Position or (position - heading * 3)
			-- (shot from far off: the flock's home and spot move to a new place away from the shooter - they run off as
			-- always, then go and forage there)
			if from and Relocate.isFar(position, fromPos) then
				local spot = Relocate.pickSpot(position, fromPos, Random.new(math.floor((tonumber(hitAt) or 0) * 1000) % 2147483647))
				if spot then
					flock.home, flock.spot, flock.relocAt = spot, spot, now
				end
			end
			me.state, me.left, me.fleeFrom, me.sitting = "flee", between(FLEE_TIME), fromPos, false
			me.zigAt = 0
			snd.play("squawk")
			snd.nextFlap = now + 0.05
			for _, o in ipairs(flock.members) do
				if o ~= me and flatDist(o.pos, position) < ALARM_RANGE and o.state ~= "flee" then
					o.alarm = { from = fromPos, left = between(ALARM_RUN) }
				end
			end
		end
		-- (an arrow landed near it: it runs off squawking, and the flock moves to the new spot)
		do
			local spookSpot, _, spookFrom = Relocate.claim(model, position)
			if spookSpot then
				flock.home, flock.spot, flock.relocAt = spookSpot, spookSpot, now
				if me.state ~= "flee" then
					me.state, me.left, me.fleeFrom, me.sitting = "flee", between(FLEE_TIME), spookFrom, false
					me.zigAt = 0
					snd.play("squawk")
					snd.nextFlap = now + 0.05
				end
			end
		end
		if flock.relocAt and me.relocSeen ~= flock.relocAt then
			me.relocSeen = flock.relocAt
			home = flock.home
		end
		if me.alarm and me.state ~= "flee" then
			me.state, me.left, me.fleeFrom, me.sitting = "flee", me.alarm.left, me.alarm.from, false
			me.zigAt = 0
			if rng:NextNumber() < 0.6 then
				snd.later(rng:NextNumber(0.1, 0.5), "alarm")
			end
			me.alarm = nil
		end
		-- night: to the roost at dusk, asleep till dawn
		if me.state ~= "flee" and me.state ~= "wary" then
			if (night() or dusk()) and me.state ~= "roost" then
				me.state, me.sub, me.roostSpot = "roost", "go", roostSpot()
			elseif not night() and not dusk() and me.state == "roost" then
				-- (morning: up - one by one)
				me.wakeAt = me.wakeAt or (now + rng:NextNumber(0, 6))
				if now >= me.wakeAt then
					me.wakeAt = nil
					if me.sitting then
						standUp()
					end
					me.state, me.left, me.sub = "stand", rng:NextNumber(2, 4), "shake"
				end
			end
		end
		-- someone right on top of it (by day, awake): it walks out of the way
		if (me.state == "forage" or me.state == "stand") and not me.sitting then
			local folks = Players:GetPlayers() -- (and the zombies / cavemen, like people - 2026-12-03)
			for _, e in ipairs(NpcThreats.list()) do
				table.insert(folks, { Character = e.model })
			end
			for _, pl in ipairs(folks) do
				local root = pl.Character and pl.Character:FindFirstChild("HumanoidRootPart")
				if root and flatDist(root.Position, position) < NUDGE and math.abs(root.Position.Y - position.Y) < 4 then
					local away = flatOf(position - root.Position)
					me.state, me.goal, me.sub = "forage", position + rotateFlat(away, rng:NextNumber(-0.6, 0.6)) * 2.5, "walk"
					me.pecks = math.max(me.pecks or 1, 1)
				end
			end
		end

		me.left = (me.left or 0) - dt
		local st = me.state
		if st == "flee" then
			-- (running off, zigzagging, wings flapping)
			if now >= (me.zigAt or 0) then
				me.zigAt = now + rng:NextNumber(0.4, 0.8)
				me.fleeDir = rotateFlat(flatOf(position - me.fleeFrom), rng:NextNumber(-0.7, 0.7))
			end
			if me.sitting then
				me.sitting = false
			end
			me.blocked = false
			walkTo(position + (me.fleeDir or heading) * 5, RUN_SPEED, TURN_RUN, dt)
			-- (run into a wall / the water: another way at once, and no running on the spot meanwhile - 2026-11-29)
			if me.blocked then
				me.zigAt = 0
				me.stuckRun = (me.stuckRun or 0) + dt
			else
				me.stuckRun = 0
			end
			if me.stuckRun > 0.3 then
				play("Look")
			else
				play("Run", math.max(1, (me.moved or 0) / RUN_GROUND))
			end
			me.wingFlap = damp(me.wingFlap, 1, 10, dt)
			if me.left <= 0 then
				me.state, me.left = "wary", between(WARY)
			end
		elseif st == "wary" then
			-- (standing, head up, watchful; now and then a look round)
			me.wingFlap = damp(me.wingFlap, 0, 4, dt)
			if me.clip ~= "Look" or clipDone() then
				play(rng:NextNumber() < 0.6 and "Look" or "Idle")
				if me.clip == "Look" then
					me.clipT = 0
				end
			end
			if me.left <= 0 then
				newBout()
			end
		elseif st == "roost" then
			me.wingFlap = damp(me.wingFlap, 0, 4, dt)
			if me.sub == "go" then
				if walkTo(me.roostSpot, WALK_SPEED, TURN, dt) then
					me.sub = "settle"
					heading = rotateFlat(heading, rng:NextNumber(-0.5, 0.5))
					sitDown()
				else
					play("Walk", math.max(0.6, (me.moved or 0) / WALK_GROUND))
				end
			elseif me.sub == "settle" then
				if clipDone() then
					me.sub = "sleep"
					play("Sleep", 1)
					if rng:NextNumber() < 0.7 then
						snd.later(rng:NextNumber(0.3, 2), "purr")
					end
				end
			end
		elseif st == "forage" then
			me.wingFlap = damp(me.wingFlap, 0, 4, dt)
			if me.sitting then
				standUp()
			end
			if me.clip == "SleepStand" and not clipDone() then
				-- (getting up first)
			elseif me.sub == "walk" then
				if walkTo(me.goal, me.pecks > 0 and FORAGE_STEP * 1.6 or WALK_SPEED, TURN, dt) then
					me.sub = "peck"
					play("Eat", rng:NextNumber(0.9, 1.15))
					me.clipT = rng:NextNumber(0, 1.5)
				else
					play("Walk", math.max(0.5, (me.moved or 0) / WALK_GROUND))
				end
			elseif me.sub == "peck" then
				if clipDone() then
					me.pecks -= 1
					if me.pecks <= 0 then
						newBout()
					elseif rng:NextNumber() < 0.2 then
						-- (head up, a look round)
						me.sub = "look"
						play("Look")
					else
						me.sub, me.goal = "walk", forageSpot()
					end
				end
			elseif me.sub == "look" then
				if clipDone() then
					me.sub, me.goal = "walk", forageSpot()
				end
			end
		elseif st == "stand" then
			me.wingFlap = damp(me.wingFlap, 0, 4, dt)
			if me.sitting then
				standUp()
			end
			if me.clip == "SleepStand" and not clipDone() then
				-- (getting up)
			elseif me.sub == "shake" then
				-- (a ruffle and shake of the feathers)
				if me.clip ~= "Shake" then
					play("Shake")
				elseif clipDone() then
					me.sub = nil
				end
			else
				-- (standing about: preening, looking round, a shake, or just standing a moment)
				local idleOver = me.clip == "Idle" and now >= (me.idleUntil or 0)
				local oneShotOver = me.clip ~= "Idle" and clipDone()
				local other = me.clip ~= "Idle" and me.clip ~= "Idle2" and me.clip ~= "Look" and me.clip ~= "Shake"
				if idleOver or oneShotOver or other then
					local r = rng:NextNumber()
					play(r < 0.4 and "Idle2" or (r < 0.7 and "Look" or (r < 0.8 and "Shake" or "Idle")))
					me.clipT = 0
					if me.clip == "Idle" then
						me.idleUntil = now + rng:NextNumber(1.5, 3)
					end
				end
			end
			-- (too far from the flock: back to it)
			if flatDist(position, flock.spot) > FORAGE_RADIUS + #flock.members * 0.8 + 6 then
				me.state, me.sub, me.goal, me.pecks = "forage", "walk", forageSpot(), 1
			elseif me.left <= 0 then
				newBout()
			end
		elseif st == "dust" then
			-- (a dust bath: down, wings flapping dust in, up, a big shake)
			if me.sub == "down" then
				sitDown()
				me.sub = "sinking"
			elseif me.sub == "sinking" then
				if clipDone() then
					me.sub = "bathe"
					play("Sleep", 1)
				end
			elseif me.sub == "bathe" then
				me.wingFlap = damp(me.wingFlap, 0.7 + 0.3 * math.sin(now * 5), 6, dt)
				if me.left <= 0 then
					me.wingFlap = 0
					standUp()
					me.sub = "up"
				end
			elseif me.sub == "up" then
				if clipDone() then
					me.state, me.left, me.sub = "stand", rng:NextNumber(1.5, 3), "shake"
				end
			end
		end

		-- ---- never inside a flock mate: nudged apart (not sitting at the roost - they huddle there)
		if not me.sitting then
			for _, o in ipairs(flock.members) do
				if o ~= me then
					local d = flatDist(o.pos, position)
					local minGap = (me.state == "roost" and o.state == "roost") and ROOST_SPACING * 0.8 or SPACING * 0.8
					if d < minGap then
						local away = d > 0.01 and flatOf(position - o.pos) or rotateFlat(heading, math.pi / 2)
						local p = position + away * math.min(minGap - d, 2 * dt)
						local y = groundAt(p.X, p.Z, position.Y)
						if y and math.abs(y - position.Y) < STEP_UP then
							position = Vector3.new(p.X, position.Y, p.Z)
						end
					end
				end
			end
		end

		-- (2026-12-03) never in anything built: a turn / push into a wall undone (BuildCover)
		position, heading = require(game:GetService("ReplicatedStorage"):WaitForChild("BuildCover")).keep(model, position, heading, dt)
		-- ---- the body: on the ground, facing its heading
		me.pos = position
		local gy2 = groundAt(position.X, position.Z, position.Y)
		if gy2 and math.abs(gy2 - position.Y) < STEP_UP * 2 then
			position = Vector3.new(position.X, damp(position.Y, gy2, 10, dt), position.Z)
		end
		body.CFrame = (CFrame.lookAt(position + Vector3.new(0, BODY_UP, 0), position + Vector3.new(0, BODY_UP, 0) + heading)) + Vector3.yAxis * GroundContact.offset(model)

		-- ---- the bones: the clip (crossfading from the last), the wings flapping (the Fly clip's wings) when it runs
		-- off or dust-bathes
		me.clipT += dt * me.rate
		me.prevT += dt
		me.fade = math.min(1, me.fade + dt / FADE)
		local cur, prev = clips[me.clip], me.prevClip and clips[me.prevClip]
		local tc = clipTime(me.clip, me.clipT, me.reverse)
		local tp = prev and clipTime(me.prevClip, me.prevT, me.prevReverse) or 0
		local k = me.fade * me.fade * (3 - 2 * me.fade)
		local flyT = now * 1.2
		for _, bn in ipairs(boneList) do
			local cf = sample(cur, tc, bn.Name)
			if prev and k < 1 then
				cf = sample(prev, tp, bn.Name):Lerp(cf, k)
			end
			if me.wingFlap > 0.02 and wingBones[bn] then
				cf = cf:Lerp(sample(clips.Fly, flyT, bn.Name), me.wingFlap)
			end
			bn.Transform = cf
		end

		snd.update(dt)
		local doing = me.state .. (me.sub and ("/" .. me.sub) or "")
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
	newBout()
	return update, body, stop
end

-- ============================================================================================
-- every hen from one loop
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
		local ok, update, root, stop = pcall(startHen, m)
		if not ok then
			warn("HenBrain: " .. m:GetFullName() .. ": " .. tostring(update))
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
local function stopHen(m)
	local c = running[m]
	running[m] = nil
	if c and c.stop then
		c.stop()
	end
end
for _, m in ipairs(CollectionService:GetTagged("Hen")) do
	tryStart(m)
end
CollectionService:GetInstanceAddedSignal("Hen"):Connect(tryStart)
CollectionService:GetInstanceRemovedSignal("Hen"):Connect(stopHen)
-- (UPDATE 140: this screen takes the hens over - each starts again from where it is now, AnimalSync)
AnimalSync.onGain("Hen", function()
	for m in pairs(running) do
		stopHen(m)
		AnimalSync.cleanLocal(m)
	end
	for _, m in ipairs(CollectionService:GetTagged("Hen")) do
		tryStart(m)
	end
end)

-- (a hen whose body streamed out stops; when it streams back in - or comes in late - it starts again)
local rescanAt = 2
local frame = 0
RunService.PreRender:Connect(function(dt)
	frame += 1
	now += math.min(dt, 0.35)
	rescanAt -= dt
	if rescanAt <= 0 then
		rescanAt = 2
		for _, m in ipairs(CollectionService:GetTagged("Hen")) do
			if not running[m] and m:FindFirstChildWhichIsA("MeshPart") then
				tryStart(m)
			end
		end
	end
	local camera = workspace.CurrentCamera
	local camPos = camera and camera.CFrame.Position or Vector3.zero
	-- (UPDATE 140: only on the screen that runs this species - AnimalSync; the LOD by the nearest player too, not just
	-- this camera: it runs them for everyone)
	local syncOwned = AnimalSync.owns("Hen")
	for m, c in pairs(running) do
		if c.update then
			if not m.Parent or not c.root.Parent then
				stopHen(m)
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
						warn("HenBrain: " .. m:GetFullName() .. ": " .. tostring(err))
						stopHen(m)
					end
				end
			end
		end
	end
end)
