-- EagleBrain: ONE client script that runs every eagle in the game (CollectionService tag "Eagle").
-- Put it in StarterPlayer > StarterPlayerScripts as a LocalScript. Each eagle model (SKM_Eagle_Animations) needs its
-- EagleClips folder (the baked Idle, Walk, Run, FlyStart, Flying, ToGlide, Glide, GlideToFly, Attack, Land). The server
-- side is EagleServer (the Hit event for weapons).
--
-- How bald eagles live (sources + Commons footage, 2026-11-20 - eagles perched high in bare trees, several sharing one
-- tree a branch apart; flying with slow deep wingbeats and long glides, banking steeply into turns; one walking in the
-- shallows tearing at food head-down):
--  * most of the day perched (94% in one study): high, upright, on a tree top / snag / high ground with a view over
--    water, head turning, preening; flight is short but it's what you notice: soaring in rising air (circling, wings
--    flat, hardly a wingbeat), long glides, slow powerful flapping to take off and climb.
--  * cruising ~14-18 m/s, soaring ~13 m/s, a stoop up to ~44 m/s; turns are banked - steeply in a tight turn.
--  * fishing: spots fish from high up, glides down, comes in low over the water, brakes, throws its talons forward and
--    snatches the fish off the surface without landing, flaps hard away and carries it to a perch to eat.
--  * also walks about on shores and shallows, feeding head-down.
--  * pairs for life, perch and roost together; in winter many gather at food and share communal night roosts in big
--    trees. Roost from dusk to dawn.
--  * people: they flush when someone comes too near (tens to over a hundred metres - farther for someone heading
--    straight at them, closer when perched high), fly off to another perch; one leaving often sets off the others.
-- In this game: lives round where it was put; more eagles near each other (within GROUP_RANGE) live as a group.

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
-- the body: its middle BODY_UP above its feet when standing / perched
local BODY_UP = 2.55
-- where it lives: perches, thermals and fishing within HOME_RANGE studs of where it was put; it flies at most
-- MAX_ALT above its home
local HOME_RANGE = 320
local MAX_ALT = 700
-- eagles put within GROUP_RANGE of each other live as one group (pairs / gatherings)
local GROUP_RANGE = 220
-- speeds (studs/s): soaring, gliding / travelling, flapping climb, the stoop's top, the fishing run, fleeing
-- (the user: faster in the air)
local SOAR_SPEED = 85
local GLIDE_SPEED = 120
local CLIMB_SPEED = 60
local STOOP_SPEED = 180
local FISH_SPEED = 95
local FLEE_SPEED = 140
-- lining up to land it slows to these (its turns stay tight enough to get onto the line)
local LINEUP_OUT, LINEUP_IN = 28, 24
-- turning: banked turns (turn rate = TURN_G * tan(bank) / speed); the most it banks (soaring / normal / sharp), how
-- fast it rolls (rad/s); how fast it tips its nose up / down
local TURN_G = 60
local BANK_SOAR, BANK_MAX, BANK_SHARP = 0.5, 0.85, 1.1
-- (the user: turns looked instant - it now rolls into a bank slowly and turns no faster than TURN_MAX rad/s)
local ROLL_RATE = 0.8
local TURN_MAX = 0.85
local PITCH_RATE = 0.9
-- height: it keeps at least MIN_CLEAR above the ground under it and ahead of it while flying about
local MIN_CLEAR = 14
-- soaring in rising air: circles of THERMAL_R studs, rising THERMAL_LIFT studs/s, up to SOAR_ABOVE above where it set off from
-- (the user: up high in the sky - ~200 studs - circling for a few minutes)
-- (the user: 200 studs above the place it set off from - not above whatever ground is under it - circling over it)
local THERMAL_R = { 110, 150 }
local THERMAL_LIFT = 10
local SOAR_ABOVE = { 300, 600 }
local SOAR_TIME = { 120, 240 }
-- perched: how long (s) by day; feeding on a catch; the day's plan (chances)
local PERCH_TIME = { 40, 110 }
local FEED_TIME = { 18, 35 }
-- (lookout: the user - up on the highest ground, staring out over the land a while)
local PLAN = { soar = 0.36, fish = 0.2, perch = 0.16, shore = 0.1, lookout = 0.18 }
local LOOKOUT_TIME = { 35, 80 }
local FISH_SUCCESS = 0.6
-- night (from DUSK to DAWN, hours): it goes to the roost and sleeps
local DUSK, DAWN = 19.4, 5.6
-- people: perched / on the ground it flies off from someone walking within FLUSH_WALK, running at it within FLUSH_RUN,
-- crouching within FLUSH_CROUCH (perched high: 60% of it); group mates within ALARM_RANGE go with it
local FLUSH_WALK, FLUSH_RUN, FLUSH_CROUCH = 45, 75, 20
-- other animals (the user: if any animal is near, it goes): perched / on the ground it flies off from any other animal
-- within ANIMAL_FLUSH + half its size, and from an NPC within NPC_FLUSH; in the air it keeps well off and above them
local ANIMAL_FLUSH = 30
local NPC_FLUSH = 35
local ALARM_RANGE = 90
-- in the air it keeps PLAYER_SPACE from people and SPACING from other eagles
local PLAYER_SPACE = 10
local SPACING = 14
-- hit (weapons fire model.Hit): it flees far and keeps away from that player AVOID_TIME s
local AVOID_TIME = 60
-- clips crossfade over FADE s
local FADE = 0.25
-- updates by camera distance
local LOD_NEAR, LOD_MID, LOD_FAR = 400, 900, 2200

local rng = Random.new()
local now = 0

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
local function ease(a, b, rate, maxRate, dt)
	local nxt = b + (a - b) * math.exp(-rate * dt)
	return a + math.clamp(nxt - a, -maxRate * dt, maxRate * dt)
end
local function smooth(k)
	k = math.clamp(k, 0, 1)
	return k * k * (3 - 2 * k)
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
	return h >= DUSK or h < DAWN
end
local function pick(weights, keys)
	local total = 0
	for _, k in ipairs(keys) do
		total += weights[k] or 0
	end
	local r = rng:NextNumber() * total
	for _, k in ipairs(keys) do
		r -= weights[k] or 0
		if r <= 0 then
			return k
		end
	end
	return keys[#keys]
end
-- rays past every animal and every character
local rayParams = RaycastParams.new()
rayParams.FilterType = Enum.RaycastFilterType.Exclude
rayParams.IgnoreWater = false
local dryParams = RaycastParams.new()
dryParams.FilterType = Enum.RaycastFilterType.Exclude
dryParams.IgnoreWater = true
local ignoreAt = 0
local eagleBodies = {}
local others = {}
local function refreshIgnore()
	if now < ignoreAt then
		return
	end
	ignoreAt = now + 1
	local list = {}
	eagleBodies = {}
	others = {}
	local playerChars = {}
	for _, p in ipairs(Players:GetPlayers()) do
		if p.Character then
			playerChars[p.Character] = true
		end
	end
	for _, m in ipairs(workspace:GetChildren()) do
		if m:IsA("Model") and (m.Name:sub(1, 4) == "SKM_" or m:FindFirstChildOfClass("Humanoid")) then
			table.insert(list, m)
			if not CollectionService:HasTag(m, "Eagle") and not playerChars[m] then
				local hum = m:FindFirstChildOfClass("Humanoid")
				if hum then
					local root = m:FindFirstChild("HumanoidRootPart") or m.PrimaryPart
					if root and hum.Health > 0 then
						table.insert(others, { part = root, r = NPC_FLUSH })
					end
				else
					local b = m:FindFirstChildWhichIsA("MeshPart")
					if b then
						table.insert(others, { part = b, r = ANIMAL_FLUSH + math.max(b.Size.X, b.Size.Z) * 0.5 })
					end
				end
			end
		end
	end
	for _, m in ipairs(CollectionService:GetTagged("Eagle")) do
		table.insert(list, m)
		local b = m:FindFirstChildWhichIsA("MeshPart")
		if b then
			eagleBodies[m] = b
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
	rayParams.FilterDescendantsInstances = list
	dryParams.FilterDescendantsInstances = list
end
-- the ground (or water surface) under a point: its height (nil = nothing), whether it's water
local function groundAt(x, z, fromY)
	local hit = workspace:Raycast(Vector3.new(x, fromY, z), Vector3.new(0, -600, 0), rayParams)
	if not hit then
		return nil, false
	end
	return hit.Position.Y, hit.Material == Enum.Material.Water, hit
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

-- a splash where the talons hit the water
local function splash(parent, at)
	local a = Instance.new("Attachment")
	a.WorldPosition = at
	a.Parent = parent
	local e = Instance.new("ParticleEmitter")
	e.Texture = "rbxasset://textures/particles/smoke_main.dds"
	e.Color = ColorSequence.new(Color3.fromRGB(235, 242, 248))
	e.Lifetime = NumberRange.new(0.5, 1)
	e.Speed = NumberRange.new(8, 16)
	e.SpreadAngle = Vector2.new(45, 45)
	e.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.8), NumberSequenceKeypoint.new(1, 2.5) })
	e.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.2), NumberSequenceKeypoint.new(1, 1) })
	e.Acceleration = Vector3.new(0, -35, 0)
	e.Enabled = false
	e.Parent = a
	e:Emit(25)
	task.delay(2, function()
		a:Destroy()
	end)
end

-- ============================================================================================
-- SOUNDS (2026-11-20, made with ElevenLabs - files in "Sounds/Eagle"; ids are the uploaded Roblox audio,
-- "rbxassetid://0" = not uploaded yet: skipped). start / stop = the part of the file that is the sound (measured),
-- vol = loudness, range = how far it carries (the scream from high in the sky carries a long way)
-- ============================================================================================
local EAGLE_SOUNDS = {
	-- (fade = seconds it fades out over at the end - the user: the screams smoother)
	scream = { { id = "rbxassetid://75903194344230", start = 0.39, stop = 2.6, vol = 3.5, fade = 0.9 }, { id = "rbxassetid://114527217932281", start = 0.47, stop = 2.9, vol = 4.5, fade = 0.9 } },
	chirp = { { id = "rbxassetid://95223925823580", start = 0.38, stop = 3.6, vol = 1.6 } },
	hurt = { { id = "rbxassetid://83614113450341", start = 0.34, stop = 1.3, vol = 2.8 } },
	wings = { { id = "rbxassetid://116223595220755", start = 0.9, stop = 2.8, vol = 0.8 } },
	land = { { id = "rbxassetid://138408814544305", start = 0.87, stop = 1.35, vol = 0.9 } },
	splash = { { id = "rbxassetid://98836173338335", start = 0.44, stop = 1.3, vol = 1.1 } },
}
local EAGLE_SOUND_RANGE = { scream = 850, chirp = 100, hurt = 140, wings = 70, land = 50, splash = 90 }
local EAGLE_POOL = { wings = 2 }
-- the voice: one call at a time (hurt > scream > chirp)
local EAGLE_VOICE = { hurt = 3, scream = 2, chirp = 1 }
-- how often: screams while circling up high (s), now and then in other flight, chirps perched
local SCREAM_SOAR = { 6, 16 }
local SCREAM_FLY = { 25, 50 }
local CHIRP_PERCH = { 18, 45 }

-- tree crowns: their leaves can't be hit by rays (CanQuery off), so each crown is kept as a box it flies over / round
local canopies = {}
local canopyParts = {}
local function addCanopies(home)
	local count = 0
	for _, p in ipairs(workspace:GetDescendants()) do
		if p:IsA("BasePart") and not p.CanQuery and p.Transparency < 0.9 and not canopyParts[p] and math.max(p.Size.X, p.Size.Y, p.Size.Z) >= 4 then
			local m = p:FindFirstAncestorOfClass("Model")
			if not (m and (m.Name:sub(1, 4) == "SKM_" or m:FindFirstChildOfClass("Humanoid"))) and flatDist(p.Position, home) < HOME_RANGE + 120 then
				canopyParts[p] = true
				local cf, half = p.CFrame, p.Size / 2
				local ext = Vector3.new(
					math.abs(cf.RightVector.X) * half.X + math.abs(cf.UpVector.X) * half.Y + math.abs(cf.LookVector.X) * half.Z,
					math.abs(cf.RightVector.Y) * half.X + math.abs(cf.UpVector.Y) * half.Y + math.abs(cf.LookVector.Y) * half.Z,
					math.abs(cf.RightVector.Z) * half.X + math.abs(cf.UpVector.Z) * half.Y + math.abs(cf.LookVector.Z) * half.Z
				)
				table.insert(canopies, { min = cf.Position - ext, max = cf.Position + ext, part = p })
			end
		end
		count += 1
		if count % 3000 == 0 then
			task.wait()
		end
	end
end
-- the first crown box a segment passes through (grown by margin): the box, or nil
local AXES = { "X", "Y", "Z" } -- (one table - not a new one for every box tested: 2026-11-29)
local function canopyOnSegment(a, b, margin, except)
	local d = b - a
	for _, bx in ipairs(canopies) do
		if bx ~= except then
			local lo, hi = bx.min - Vector3.one * margin, bx.max + Vector3.one * margin
			local t0, t1 = 0, 1
			local ok = true
			for _, ax in ipairs(AXES) do
				local da, aa = d[ax], a[ax]
				if math.abs(da) < 1e-6 then
					if aa < lo[ax] or aa > hi[ax] then
						ok = false
						break
					end
				else
					local u, v = (lo[ax] - aa) / da, (hi[ax] - aa) / da
					if u > v then
						u, v = v, u
					end
					t0, t1 = math.max(t0, u), math.min(t1, v)
					if t0 > t1 then
						ok = false
						break
					end
				end
			end
			if ok then
				return bx
			end
		end
	end
	return nil
end
-- the top of any crown over x, z (nil = none)
local function canopyTop(x, z, margin)
	local top
	for _, bx in ipairs(canopies) do
		if x >= bx.min.X - margin and x <= bx.max.X + margin and z >= bx.min.Z - margin and z <= bx.max.Z + margin then
			top = math.max(top or -math.huge, bx.max.Y)
		end
	end
	return top
end
local function insideCanopy(p)
	for _, bx in ipairs(canopies) do
		if p.X > bx.min.X and p.X < bx.max.X and p.Z > bx.min.Z and p.Z < bx.max.Z and p.Y > bx.min.Y and p.Y < bx.max.Y - 2 then
			return bx
		end
	end
	return nil
end

-- ============================================================================================
-- the groups and their places (perches, shore spots, fishing water), surveyed once per group
-- ============================================================================================
local groups = {}
local function surveyPlaces(g)
	local home = g.home
	addCanopies(home)
	local perches, shores, waters = {}, {}, {}
	local samples = {}
	local count = 0
	local function topAt(x, z)
		local y, wet, hit = groundAt(x, z, home.Y + 300)
		return y, wet, hit
	end
	for dx = -HOME_RANGE, HOME_RANGE, 10 do
		for dz = -HOME_RANGE, HOME_RANGE, 10 do
			if dx * dx + dz * dz <= HOME_RANGE * HOME_RANGE then
				local x, z = home.X + dx, home.Z + dz
				local y, wet, hit = topAt(x, z)
				if y then
					if wet then
						-- (water deep enough to hold fish, open above)
						local under = workspace:Raycast(Vector3.new(x, y - 0.2, z), Vector3.new(0, -30, 0), dryParams)
						if (not under or y - under.Position.Y > 3) and not workspace:Raycast(Vector3.new(x, y + 2, z), Vector3.new(0, 80, 0), rayParams) then
							table.insert(waters, Vector3.new(x, y, z))
						end
					elseif hit.Normal.Y > 0.72 and math.abs(y - home.Y) < 160 then
						table.insert(samples, { p = Vector3.new(x, y, z), hit = hit })
					end
				end
			end
			count += 1
			if count % 300 == 0 then
				task.wait()
			end
		end
	end
	-- (high spots: higher than round them - a tree top, a hill top, a ridge edge; open above, room for the wings)
	for i, s in ipairs(samples) do
		local p = s.p
		local around, n, minAround = 0, 0, math.huge
		for k = 0, 5 do
			local a = k * math.pi / 3
			local y = topAt(p.X + math.cos(a) * 14, p.Z + math.sin(a) * 14)
			if y then
				around += y
				n += 1
				minAround = math.min(minAround, y)
			end
		end
		local prom = n > 0 and (p.Y - around / n) or 0
		local terrainHit = s.hit.Instance:IsA("Terrain")
		-- (only high spots - or open ground by the water - are worth the closer look)
		local nearWater = false
		if prom < 3 and terrainHit then
			for k = 0, 5 do
				local a = k * math.pi / 3
				local y, wet = topAt(p.X + math.cos(a) * 16, p.Z + math.sin(a) * 16)
				if y and wet and math.abs(y - p.Y) < 4 then
					nearWater = true
					break
				end
			end
		end
		local open = (prom >= 3 or not terrainHit or nearWater) and not insideCanopy(p) and not canopyTop(p.X, p.Z, 3) and not workspace:Raycast(p + Vector3.new(0, 1, 0), Vector3.new(0, 45, 0), rayParams)
		if open then
			-- (the side it comes in from: the most open one at its height)
			local bestDir, bestFree = nil, 0
			for k = 0, 7 do
				local d = Vector3.new(math.cos(k * math.pi / 4), 0, math.sin(k * math.pi / 4))
				local hit = workspace:Raycast(p + Vector3.new(0, 4, 0), d * 60 + Vector3.new(0, 10, 0), rayParams)
				local free = hit and (hit.Position - p).Magnitude or 61
				if free > bestFree then
					bestDir, bestFree = d, free
				end
			end
			local wings = 0
			for k = 0, 3 do
				local d = Vector3.new(math.cos(k * math.pi / 2), 0, math.sin(k * math.pi / 2))
				if not workspace:Raycast(p + Vector3.new(0, BODY_UP, 0), d * 6, rayParams) then
					wings += 1
				end
			end
			if bestFree >= 45 and wings >= 3 then
				local entry = { p = p, dir = bestDir, prom = prom, score = prom + (p.Y - home.Y) * 0.25 + (terrainHit and 0 or 6) }
				if prom >= 3 or not terrainHit then
					table.insert(perches, entry)
				else
					-- (open ground near water: a shore spot to walk / feed on)
					table.insert(shores, entry)
				end
			end
		end
		if i % 12 == 0 then -- (12, not 60: up to ~25 long rays each - 2026-11-29)
			task.wait()
		end
	end
	-- (the tops of big tree crowns: found with a ray at the leaves themselves - made hittable for just that moment)
	-- (a few crowns a frame: every crown in one frame was a stall at join - 2026-11-29)
	for ci, bx in ipairs(table.clone(canopies)) do
		if ci % 6 == 0 then
			task.wait()
		end
		local size = bx.max - bx.min
		local under = groundAt((bx.min.X + bx.max.X) / 2, (bx.min.Z + bx.max.Z) / 2, bx.min.Y)
		if size.X >= 10 and size.Z >= 10 and under and bx.max.Y - under > 15 then
			local only = RaycastParams.new()
			only.FilterType = Enum.RaycastFilterType.Include
			only.FilterDescendantsInstances = { bx.part }
			local was = bx.part.CanQuery
			bx.part.CanQuery = true
			local best
			for _, off in ipairs({ Vector3.zero, Vector3.new(size.X * 0.15, 0, 0), Vector3.new(-size.X * 0.15, 0, 0), Vector3.new(0, 0, size.Z * 0.15), Vector3.new(0, 0, -size.Z * 0.15) }) do
				local c = (bx.min + bx.max) / 2 + off
				local hit = workspace:Raycast(Vector3.new(c.X, bx.max.Y + 5, c.Z), Vector3.new(0, -size.Y - 10, 0), only)
				if hit and hit.Normal.Y > 0.5 and (not best or hit.Position.Y > best.Position.Y) then
					best = hit
				end
			end
			bx.part.CanQuery = was
			if best and not canopyOnSegment(best.Position + Vector3.new(0, 1, 0), best.Position + Vector3.new(0, 40, 0), 0, bx) then
				local p = best.Position
				local bestDir, bestFree = Vector3.new(1, 0, 0), 0
				for k = 0, 7 do
					local d = Vector3.new(math.cos(k * math.pi / 4), 0, math.sin(k * math.pi / 4))
					local hit = workspace:Raycast(p + Vector3.new(0, 4, 0), d * 60 + Vector3.new(0, 10, 0), rayParams)
					local free = hit and (hit.Position - p).Magnitude or 61
					if canopyOnSegment(p + Vector3.new(0, 4, 0), p + Vector3.new(0, 14, 0) + d * 60, 2, bx) then
						free = math.min(free, 20)
					end
					if free > bestFree then
						bestDir, bestFree = d, free
					end
				end
				table.insert(perches, { p = p, dir = bestDir, prom = 20, score = 25 + (p.Y - home.Y) * 0.25, canopy = bx })
			end
		end
	end
	-- (the best perches, spread out; a few high ones if there's no real high spot)
	table.sort(perches, function(a, b)
		return a.score > b.score
	end)
	local kept = {}
	for _, e in ipairs(perches) do
		local ok = true
		for _, k in ipairs(kept) do
			if (k.p - e.p).Magnitude < 9 then
				ok = false
				break
			end
		end
		if ok then
			table.insert(kept, e)
			if #kept >= 40 then
				break
			end
		end
	end
	if #kept < 3 then
		table.sort(samples, function(a, b)
			return a.p.Y > b.p.Y
		end)
		for i = 1, math.min(6, #samples) do
			table.insert(kept, { p = samples[i].p, dir = Vector3.new(1, 0, 0), prom = 0, score = 0 })
		end
	end
	local keptShores = {}
	for i = 1, #shores, math.max(1, math.floor(#shores / 20)) do
		table.insert(keptShores, shores[i])
	end
	local keptWater = {}
	for i = 1, #waters, math.max(1, math.floor(#waters / 60)) do
		table.insert(keptWater, waters[i])
	end
	-- (the roost: the best perch; the others near it for the rest of the group)
	g.perches, g.shores, g.waters = kept, keptShores, keptWater
	g.roost = kept[1]
	g.ready = true
end

-- ============================================================================================
-- one eagle
-- ============================================================================================
local CLIP_NAMES = { "Idle", "Walk", "Run", "FlyStart", "Flying", "ToGlide", "Glide", "GlideToFly", "Attack", "Land" }

local function startEagle(model)
	local body = model:FindFirstChildWhichIsA("MeshPart")
	while not body and model.Parent do
		task.wait(0.5)
		body = model:FindFirstChildWhichIsA("MeshPart")
	end
	if not body then
		return nil
	end
	local folder = model:WaitForChild("EagleClips", 20)
	local clips = {}
	for _, n in ipairs(CLIP_NAMES) do
		clips[n] = folder and folder:FindFirstChild(n) and loadClip(folder[n])
		if not clips[n] then
			warn("EagleBrain: " .. model:GetFullName() .. " is missing EagleClips." .. n)
			return nil
		end
	end
	body.Anchored = true
	body.CanCollide = false
	body.CanTouch = false
	local bones, boneList = {}, {}
	for _, b in ipairs(body:GetDescendants()) do
		if b:IsA("Bone") then
			local rest = b:GetAttribute("Rest")
			if typeof(rest) == "CFrame" then
				b.CFrame = rest
			end
			bones[b.Name] = b
			table.insert(boneList, b)
		end
	end
	-- (sitting in its idle pose from the very first frame - while it looks round its area)
	for _, b in ipairs(boneList) do
		b.Transform = sample(clips.Idle, 0, b.Name)
	end
	-- bones turned by hand: the neck and head (looking about, feeding, kept level in a bank), the tail (twisting in turns)
	local function axesOf(b)
		if not b then
			return nil
		end
		local rest = body.CFrame:ToObjectSpace(b.WorldCFrame)
		return { bone = b, up = rest:VectorToObjectSpace(Vector3.yAxis), side = rest:VectorToObjectSpace(Vector3.xAxis), fwd = rest:VectorToObjectSpace(Vector3.zAxis) }
	end
	local neck = axesOf(bones.Neck_M)
	local head = axesOf(bones.Head_M)
	local tail = axesOf(bones.Tail1_M)
	local feet = { bones.Ankle_L, bones.Ankle_R }

	refreshIgnore()
	-- streaming: wait for the ground under it (not the baseplate under the island)
	local start = body.Position
	local groundY
	for _ = 1, 40 do
		local y = groundAt(start.X, start.Z, start.Y + 6)
		if y and y > start.Y - 30 then
			groundY = y
			break
		end
		task.wait(0.5)
	end
	groundY = groundY or (start.Y - BODY_UP)
	local home = Vector3.new(start.X, groundY, start.Z)

	-- its group (eagles put near each other) and their places
	local group
	for _, g in ipairs(groups) do
		if flatDist(g.home, home) < GROUP_RANGE then
			group = g
			break
		end
	end
	if not group then
		group = { home = home, members = {}, claims = {}, ready = false }
		table.insert(groups, group)
		surveyPlaces(group)
	else
		while not group.ready and model.Parent do
			task.wait(0.3)
		end
	end

	local me = {
		model = model, body = body, state = "ground", sub = nil, phaseOff = rng:NextNumber(0, 9),
		pos = Vector3.new(start.X, groundY + BODY_UP, start.Z), heading = flatOf(body.CFrame.LookVector), speed = 0,
		pitch = 0, roll = 0, flap = false, perchUntil = now + rng:NextNumber(4, 14), perch = { p = home, dir = flatOf(body.CFrame.LookVector), ground = true },
		lookYaw = 0, lookGoal = 0, lookAt = now + 2, feedUntil = 0, carrying = false, avoid = {},
	}
	table.insert(group.members, me)
	local function leader()
		return group.members[1] or me
	end

	-- clip player: the current clip and the one fading out
	local cur = { name = "Idle", t = rng:NextNumber(0, clips.Idle.length), rate = 1 }
	local prev = nil
	local fadeK = 1
	-- (the pose last shown, before the hand-made touches: where a blend starts from if the clip changes mid-blend)
	local lastPose = {}
	local fadeDur = FADE
	local BLEND = { FlyStart = 0.55, Flying = 0.45, Land = 0.55, Idle = 0.6, Walk = 0.35, ToGlide = 0.4, Glide = 0.4, GlideToFly = 0.4, Attack = 0.4 }
	local function play(name, rate, fromT, fade)
		rate = rate or 1
		if cur.name == name then
			cur.rate = rate
			return
		end
		-- (a change in the middle of a blend starts from the pose it's showing right now - frozen - not a jump)
		if prev and fadeK < 1 and lastPose then
			prev = { frozen = table.clone(lastPose), t = 0, rate = 0 }
		else
			prev = cur
		end
		cur = { name = name, t = fromT or 0, rate = rate }
		fadeK = 0
		fadeDur = fade or BLEND[name] or FADE
	end
	local function clipDone()
		local c = clips[cur.name]
		return not c.loop and cur.t >= c.length
	end

	-- ---- places
	local function claimFree(p, r)
		for other, cp in pairs(group.claims) do
			if other ~= me and (cp - p).Magnitude < r then
				return false
			end
		end
		return true
	end
	local function avoidOk(p)
		for pl, untilT in pairs(me.avoid) do
			if now < untilT then
				local ch = pl.Character
				local root = ch and ch:FindFirstChild("HumanoidRootPart")
				if root and flatDist(root.Position, p) < 120 then
					return false
				end
			end
		end
		-- (and no one standing near it - no person, no other animal)
		local folks = Players:GetPlayers() -- (and the zombies / cavemen, like people - 2026-12-03)
		for _, e in ipairs(NpcThreats.list()) do
			table.insert(folks, { Character = e.model })
		end
		for _, pl in ipairs(folks) do
			local root = pl.Character and pl.Character:FindFirstChild("HumanoidRootPart")
			if root and flatDist(root.Position, p) < FLUSH_WALK + 10 then
				return false
			end
		end
		for _, o in ipairs(others) do
			if o.part.Parent and (o.part.Position - p).Magnitude < o.r + 10 then
				return false
			end
		end
		return true
	end
	-- a perch: a free one, not where it is, (in a group) often near the leader's; away from people
	local function choosePerch(near, list)
		list = list or group.perches
		local best, bestScore = nil, -math.huge
		for _ = 1, 25 do
			local e = list[rng:NextInteger(1, math.max(1, #list))]
			if e and claimFree(e.p, 7) and (e.p - me.perch.p).Magnitude > 20 and avoidOk(e.p) and now >= (e.badUntil or 0) then
				local sc = e.score + rng:NextNumber(0, 12) - flatDist(e.p, me.pos) * 0.04
				if near then
					sc -= flatDist(e.p, near) * 0.08
				end
				if sc > bestScore then
					best, bestScore = e, sc
				end
			end
		end
		return best
	end
	-- a spot to soar over: open air within its range, often over water / the lowlands
	local function thermalSpot()
		local p
		if #group.waters > 0 and rng:NextNumber() < 0.5 then
			p = group.waters[rng:NextInteger(1, #group.waters)]
		elseif #group.perches > 0 then
			p = group.perches[rng:NextInteger(1, #group.perches)].p
		else
			p = home
		end
		local a = rng:NextNumber(0, 2 * math.pi)
		local q = p + Vector3.new(math.cos(a), 0, math.sin(a)) * rng:NextNumber(0, 50)
		if flatDist(q, home) > HOME_RANGE then
			q = home + flatOf(q - home) * HOME_RANGE * 0.8
		end
		return q
	end

	-- ---- the air: what's below / ahead
	local function groundBelow(p)
		local y = groundAt(p.X, p.Z, p.Y + 4) or (home.Y - 200)
		local c = canopyTop(p.X, p.Z, 5)
		if c and c < p.Y + 30 then
			y = math.max(y, c)
		end
		return y
	end
	-- the highest ground along the way it's flying (now and the next few seconds)
	local function groundAhead(p, dir, spd)
		local top = groundBelow(p)
		for _, s in ipairs({ 0.6, 1.2, 2, 3 }) do
			local q = p + dir * spd * s
			local y = groundAt(q.X, q.Z, math.max(p.Y, top) + 120)
			if y then
				top = math.max(top, y)
			end
			local c = canopyTop(q.X, q.Z, 6)
			if c then
				top = math.max(top, c)
			end
		end
		return top
	end
	local function flightClear(a, b, except)
		return not workspace:Raycast(a, b - a, rayParams) and not canopyOnSegment(a, b, 3, except)
	end

	-- ---- flying: steer for a point (banked turns), hold a height, a speed; the wings flap when it needs the power
	local function fly(dt, aim, altGoal, spdGoal, maxBank, opts)
		opts = opts or {}
		local spd = math.max(me.speed, 6)
		-- (the way it wants: to the aim; off people and other eagles; round anything ahead)
		local want = flatOf(aim - me.pos)
		for other, b in pairs(eagleBodies) do
			if other ~= model and b.Parent then
				local rel = b.Position - me.pos
				local d = rel.Magnitude
				local keep = math.max(SPACING * 2, spd * 0.7)
				if d < keep and d > 0.1 then
					want = flatOf(want - flatOf(rel) * (keep - d) / keep * 1.5)
					-- (and apart in height: the lower one keeps below)
					if math.abs(rel.Y) < 12 then
						altGoal = altGoal + (rel.Y > 0 and -10 or 10)
					end
				end
			end
		end
		for _, o in ipairs(others) do
			if o.part.Parent and not opts.noPlayers then
				local rel = o.part.Position - me.pos
				if flatDist(o.part.Position, me.pos) < o.r and rel.Y > -25 then
					want = flatOf(want - flatOf(rel) * 1.2)
					altGoal = math.max(altGoal, o.part.Position.Y + o.part.Size.Y * 0.5 + 18)
				end
			end
		end
		local folks = Players:GetPlayers() -- (and the zombies / cavemen, like people - 2026-12-03)
		for _, e in ipairs(NpcThreats.list()) do
			table.insert(folks, { Character = e.model })
		end
		for _, pl in ipairs(folks) do
			local root = pl.Character and pl.Character:FindFirstChild("HumanoidRootPart")
			if root and not opts.noPlayers then
				local rel = root.Position - me.pos
				if rel.Magnitude < PLAYER_SPACE * 2.5 then
					want = flatOf(want - flatOf(rel) * 1.2)
					altGoal = math.max(altGoal, root.Position.Y + PLAYER_SPACE)
				end
			end
		end
		local fwd = flatOf(me.heading)
		local look = spd * 1.4 + 12
		local fdir = (fwd * math.cos(me.pitch) + Vector3.new(0, math.sin(me.pitch), 0)) * look
		local hitF = workspace:Raycast(me.pos, fdir, rayParams)
		if not hitF and not opts.landing then
			local bx = canopyOnSegment(me.pos, me.pos + fdir, 6)
			if bx then
				hitF = { Position = Vector3.new(me.pos.X, bx.max.Y, me.pos.Z) }
			end
		end
		if hitF and not opts.landing then
			-- (something ahead - a hill, a tree: up and round it, to the side with more room)
			local best, bestFree = nil, -1
			for _, a in ipairs({ 0.6, -0.6, 1.2, -1.2 }) do
				local d = rotateFlat(fwd, a)
				local h = workspace:Raycast(me.pos, d * look, rayParams)
				local free = h and (h.Position - me.pos).Magnitude or look * 2
				if canopyOnSegment(me.pos, me.pos + d * look, 6) then
					free = math.min(free, look * 0.5)
				end
				if free > bestFree then
					best, bestFree = d, free
				end
			end
			want = best or -fwd
			altGoal = math.max(altGoal, hitF.Position.Y + MIN_CLEAR + 6)
			maxBank = math.max(maxBank, BANK_SHARP)
			me.dodge = now + 1
		end
		-- (height: never lower than the ground ahead allows, never above its ceiling)
		if not opts.low then
			local gTop = groundAhead(me.pos, fwd, spd)
			altGoal = math.max(altGoal, gTop + MIN_CLEAR)
		end
		altGoal = math.min(altGoal, home.Y + MAX_ALT)
		-- (keeping to its range)
		if flatDist(me.pos, home) > HOME_RANGE + (opts.wide and 180 or 60) then
			want = flatOf(want + flatOf(home - me.pos) * 1.5)
		end
		me.want = want
		-- banked turn toward it
		local err = signedAngle(fwd, want)
		local bankGoal = math.clamp(err * 1.3, -maxBank, maxBank)
		if opts.bankGoal then
			bankGoal = opts.bankGoal
		end
		me.roll = ease(me.roll, bankGoal, 3, ROLL_RATE, dt)
		-- (a big bird: never spinning round faster than this however hard it banks)
		-- (something close ahead: a harder turn than usual - still eased in through the bank)
		local turnCap = (me.dodge and now < me.dodge) and TURN_MAX * 1.4 or TURN_MAX
		local yawRate = math.clamp(TURN_G * math.tan(me.roll) / spd, -turnCap, turnCap)
		me.heading = rotateFlat(fwd, yawRate * dt)
		me.yawRate = yawRate
		-- climb / sink toward the height it wants (it points where it goes)
		local dy = altGoal - me.pos.Y
		local climb = math.clamp(dy * 0.45, -(opts.sinkMax or math.max(9, spd * 0.25)), opts.climbMax or math.max(7, spd * 0.3))
		local pitchGoal = math.asin(math.clamp(climb / spd, -0.55, 0.45))
		me.pitch = ease(me.pitch, pitchGoal, 2.5, PITCH_RATE, dt)
		-- speed: toward what it wants; a dive speeds it up, a climb slows it
		local lift = opts.lift or 0
		-- (much too fast for where it's going - lining up to land: it brakes hard, wings spread)
		local rate = me.flap and 0.9 or (me.speed > spdGoal + 15 and 1.2 or 0.35)
		me.speed = math.max(5, me.speed + ((spdGoal - me.speed) * rate - 18 * math.sin(me.pitch) * 0.6) * dt)
		-- the wings: flapping when it needs power (slow, climbing without rising air, short of speed), else gliding
		-- (gliding / soaring: every few seconds a short bout of strong wingbeats keeps its momentum up)
		if not me.flap and not opts.noBurst then
			me.glideRun = (me.glideRun or 0) + dt
			me.burstGap = me.burstGap or rng:NextNumber(3, 7)
			if me.glideRun > me.burstGap then
				me.burstUntil = now + rng:NextNumber(1.1, 2.2)
				me.burstGap = rng:NextNumber(3.5, 7.5)
				me.glideRun = 0
			end
		elseif me.flap then
			me.glideRun = 0
		end
		local burst = now < (me.burstUntil or 0) and not opts.noBurst
		if burst then
			-- (the beats add speed)
			me.speed = math.min(me.speed + 6 * dt, spdGoal + 6)
		end
		local need = (me.speed < spdGoal - 3) or (climb > 2 and lift < 1) or me.speed < 14 or opts.forceFlap or burst
		if need then
			me.flapNeedT = (me.flapNeedT or 0) + dt
			me.glideNeedT = 0
		else
			me.glideNeedT = (me.glideNeedT or 0) + dt
			me.flapNeedT = 0
		end
		if not me.flap and me.flapNeedT > 0.3 then
			me.flap = true
		elseif me.flap and me.glideNeedT > 1.2 and not opts.forceFlap then
			me.flap = false
		end
		-- move
		local dir = me.heading * math.cos(me.pitch) + Vector3.new(0, math.sin(me.pitch), 0)
		local nextP = me.pos + dir * me.speed * dt + Vector3.new(0, lift * dt, 0)
		-- (never through anything solid: deflect up)
		local seg = workspace:Raycast(me.pos, nextP - me.pos + (nextP - me.pos).Unit * 3, rayParams) or canopyOnSegment(me.pos, nextP, 1.5)
		if seg and not opts.landing then
			nextP = me.pos + Vector3.new(0, math.max(2, me.speed * 0.3) * dt * 3, 0)
			me.pitch = ease(me.pitch, 0.35, 4, 1.4, dt)
		end
		-- (and never below the ground's clearance - the body kept off the ground)
		if not opts.low then
			local g = groundAt(nextP.X, nextP.Z, nextP.Y + 4)
			if g and nextP.Y < g + 4 then
				-- (lifted - never popped up)
				nextP = Vector3.new(nextP.X, math.min(g + 4, math.max(nextP.Y, me.pos.Y) + 12 * dt), nextP.Z)
			end
		end
		-- (never wing to wing: another eagle closer than 8 - eased apart)
		for other, b in pairs(eagleBodies) do
			if other ~= model and b.Parent then
				local rel = nextP - b.Position
				local d = rel.Magnitude
				if d < 12 and d > 0.05 then
					nextP += rel.Unit * (12 - d) * math.min(1, dt * 6)
				end
			end
		end
		me.pos = nextP
	end

	-- ---- coming down from high up: wide gliding circles over a point, sinking, the same way round each time
	local function spiralDown(dt, over, toY)
		local toC = over - me.pos
		local dC = flatDist(over, me.pos)
		me.spiralSign = me.spiralSign or (rng:NextNumber() < 0.5 and 1 or -1)
		local radial = flatOf(-toC)
		local tangent = Vector3.new(-radial.Z, 0, radial.X) * me.spiralSign
		local aim = me.pos + tangent * 40 + flatOf(toC) * math.max(0, dC - 70) * 0.8
		fly(dt, dC > 160 and over or aim, toY, GLIDE_SPEED * 0.6, BANK_SOAR + 0.15, { sinkMax = 24 })
	end

	-- the point it lines up from before landing at spot: out on an open side, low enough to fly at (its clearance over
	-- the ground and crowns there is under it) and a clear straight way in - found once per spot (false = none)
	local function stageFor(spot)
		if spot.stage ~= nil then
			return spot.stage
		end
		spot.stage = false
		local base = spot.dir or Vector3.new(1, 0, 0)
		for _, a in ipairs({ 0, 0.4, -0.4, 0.8, -0.8, 1.2, -1.2, 1.6, -1.6, 2.2, -2.2, math.pi }) do
			for _, dist in ipairs({ 55, 45, 70 }) do
				local d = rotateFlat(base, a)
				local st = spot.p + d * dist + Vector3.new(0, 16, 0)
				local top = groundAt(st.X, st.Z, st.Y + 200) or (home.Y - 200)
				local ct = canopyTop(st.X, st.Z, 6)
				if ct then
					top = math.max(top, ct)
				end
				local goalP = spot.p + Vector3.new(0, BODY_UP + 0.6, 0)
				if top + MIN_CLEAR <= st.Y + 2 and flatDist(st + d * 55, home) < HOME_RANGE + 150 and not workspace:Raycast(st, goalP - st, rayParams) and not canopyOnSegment(st, goalP, 2, spot.canopy) then
					spot.stage = st
					spot.dir = d
					return st
				end
			end
		end
		return false
	end

	-- a place to circle down over before landing at spot: out on its open side, where the whole circle is clear of
	-- anything tall (hills, crowns) down to just above the line-up height - nil if there's none
	local function spiralSpotFor(spot, lineY)
		local dir = spot.dir or Vector3.new(1, 0, 0)
		for _, dist in ipairs({ 60, 90, 120, 150 }) do
			for _, a in ipairs({ 0, 0.5, -0.5, 1, -1 }) do
				local c = spot.p + rotateFlat(dir, a) * dist
				local ok = true
				for k = 0, 7 do
					local q = c + Vector3.new(math.cos(k * math.pi / 4), 0, math.sin(k * math.pi / 4)) * 50
					local top = groundAt(q.X, q.Z, lineY + 300) or (home.Y - 200)
					local ct = canopyTop(q.X, q.Z, 6)
					if ct then
						top = math.max(top, ct)
					end
					if top + MIN_CLEAR > lineY + 25 then
						ok = false
						break
					end
				end
				if ok then
					return Vector3.new(c.X, lineY, c.Z)
				end
			end
		end
		return nil
	end

	-- ---- the wings' clips: flapping (the beat with the effort) / gliding, with their in-between clips
	local function wingClips()
		if cur.name == "Attack" and not clipDone() then
			return
		end
		if me.flap then
			if cur.name == "Glide" or cur.name == "ToGlide" then
				play("GlideToFly", 1)
			elseif cur.name == "GlideToFly" and clipDone() then
				play("Flying", 1)
			elseif cur.name ~= "GlideToFly" and cur.name ~= "Flying" then
				play("Flying", 1)
			end
			if cur.name == "Flying" then
				-- (slow deep beats cruising, faster climbing / short of speed)
				cur.rate = math.clamp(1 + (me.pitch > 0.1 and 0.3 or 0) + (me.speed < 20 and 0.25 or 0), 0.9, 1.5)
			end
		else
			if cur.name == "Flying" or cur.name == "GlideToFly" or cur.name == "FlyStart" then
				play("ToGlide", 1)
			elseif cur.name == "ToGlide" and clipDone() then
				play("Glide", 1)
			elseif cur.name ~= "ToGlide" and cur.name ~= "Glide" then
				play("Glide", 1)
			end
		end
	end

	-- ---- leaving the ground / a perch: crouch, spring off into the open side, a few hard wingbeats
	local function takeOff(dir, why)
		group.claims[me] = nil
		me.staring, me.faceTurn = false, nil
		me.state, me.sub = "takeoff", why
		me.takeT = 0
		me.takeDir = flatOf(dir or me.perch.dir or me.heading)
		if why == "flush" then
			-- (startled: no time to turn round - off roughly the way it faces, turned away from the danger as far as it
			-- can in the crouch; the rest of the turn it makes in the air)
			local a = signedAngle(flatOf(me.heading), me.takeDir)
			me.takeDir = rotateFlat(flatOf(me.heading), math.clamp(a, -0.9, 0.9))
			me.turnFirst = false
			play("FlyStart", 1.35)
		else
			me.turnFirst = math.abs(signedAngle(flatOf(me.heading), me.takeDir)) > 0.3
			if not me.turnFirst then
				play("FlyStart", 1)
			end
		end
		me.turnRate = 0
	end
	-- ---- picking what to do next in the air (or to stay)
	local function nextPlan(fromAir)
		if night() then
			me.plan = "roost"
			return
		end
		local L = leader()
		-- (called up by the group: off to join the leader soaring)
		if me.joinSoar then
			me.joinSoar = nil
			me.plan = "soar"
			me.withLeader = true
			return
		end
		-- (in a group: often the same as the leader - soaring together, perching near each other)
		if L ~= me and L.plan and rng:NextNumber() < 0.55 and (L.plan == "soar" or L.plan == "perch") then
			me.plan = L.plan
			me.withLeader = true
		else
			local keys = { "soar", "fish", "perch", "shore", "lookout" }
			local w = table.clone(PLAN)
			if #group.waters == 0 then
				w.fish = 0
			end
			if #group.shores == 0 then
				w.shore = 0
			end
			if not fromAir then
				w.perch = 0
			end
			me.plan = pick(w, keys)
			me.withLeader = false
		end
		-- (the leader going up to soar: the others perched near often follow it up a few seconds later - pairs and
		-- groups soar together)
		if L == me and me.plan == "soar" then
			for _, o in ipairs(group.members) do
				if o ~= me and (o.state == "perch" or o.state == "ground") and not o.feeding and (o.pos - me.pos).Magnitude < GROUP_RANGE and rng:NextNumber() < 0.65 then
					o.joinSoar = true
					o.perchUntil = math.min(o.perchUntil, now + rng:NextNumber(2, 9))
				end
			end
		end
	end

	-- ---- danger: someone too near (perched / on the ground)
	local function threatened()
		local hb = model:GetAttribute("HitAt")
		if hb and hb ~= me.hitSeen then
			me.hitSeen = hb
			local pl = Players:GetPlayerByUserId(model:GetAttribute("HitBy") or 0)
			if pl then
				me.avoid[pl] = now + AVOID_TIME
			end
			local root = pl and pl.Character and pl.Character:FindFirstChild("HumanoidRootPart")
			return root and root.Position or (me.pos - me.heading * 10), true
		end
		local high = me.perch and not me.perch.ground and (me.pos.Y - groundBelow(me.pos - Vector3.new(0, BODY_UP + 1, 0)) > 6)
		local folks = Players:GetPlayers() -- (and the zombies / cavemen, like people - 2026-12-03)
		for _, e in ipairs(NpcThreats.list()) do
			table.insert(folks, { Character = e.model })
		end
		for _, pl in ipairs(folks) do
			local ch = pl.Character
			local root = ch and ch:FindFirstChild("HumanoidRootPart")
			local hum = ch and ch:FindFirstChildOfClass("Humanoid")
			if root and hum and hum.Health > 0 then
				local rel = me.pos - root.Position
				local d = rel.Magnitude
				local v = root.AssemblyLinearVelocity
				local flatV = Vector3.new(v.X, 0, v.Z)
				local toward = flatV.Magnitude > 1 and flatV.Unit:Dot(flatOf(rel)) or 0
				local range
				if hum.WalkSpeed <= 9 and flatV.Magnitude < 10 and not NpcThreats.isNpc(ch) then
					range = FLUSH_CROUCH
				elseif flatV.Magnitude > 18 and toward > 0.5 then
					range = FLUSH_RUN
				else
					range = FLUSH_WALK * (toward > 0.6 and 1.2 or 1)
				end
				if high then
					range *= 0.6
				end
				if d < range then
					return root.Position, false
				end
			end
		end
		for _, o in ipairs(others) do
			if o.part.Parent and (o.part.Position - me.pos).Magnitude < o.r * (high and 0.75 or 1) then
				return o.part.Position, false
			end
		end
		return nil
	end
	local function flush(from, hit)
		local away = flatOf(me.pos - from)
		me.fleeFrom = from
		me.fleeUntil = now + (hit and 14 or 6)
		takeOff(away, "flush")
		-- (the group goes with it - one after another)
		for _, o in ipairs(group.members) do
			if o ~= me and (o.state == "perch" or o.state == "ground") and (o.pos - me.pos).Magnitude < ALARM_RANGE then
				o.alarmAt = now + rng:NextNumber(0.3, 1.4)
				o.alarmFrom = from
			end
		end
	end

	-- ---- arriving: a curve from where it is to the spot, slowing, the landing clip timed so its feet come down there
	local function startApproach(spot)
		local goalP = spot.p + Vector3.new(0, BODY_UP, 0)
		local p0 = me.pos
		local dist = (goalP - p0).Magnitude
		if dist > 95 or dist < 12 then
			return false
		end
		-- (its time matched to its speed, the curve's pull at each end never longer than the way there: no overshoot)
		local T = math.clamp(1.15 * dist / math.max(me.speed, 8), 2.4, 5.5)
		local dir0 = me.heading * math.cos(me.pitch) + Vector3.new(0, math.sin(me.pitch), 0)
		local m0 = math.min(me.speed * T, dist * 1.2)
		local arrive = flatOf(goalP - p0)
		local m1 = dist * 0.3
		-- (the curve clear of everything?)
		local function at(s)
			local s2, s3 = s * s, s * s * s
			return goalP * (-2 * s3 + 3 * s2) + p0 * (2 * s3 - 3 * s2 + 1) + dir0 * m0 * (s3 - 2 * s2 + s) + arrive * m1 * (s3 - s2)
		end
		-- (never dipping below where it lands, never swinging far off the straight line)
		for i = 1, 9 do
			local q = at(i / 10)
			local k = i / 10
			local onLine = p0:Lerp(goalP, k)
			if q.Y < goalP.Y - 1 or (q - onLine).Magnitude > dist * 0.5 then
				return false
			end
		end
		local last = p0
		for i = 1, 10 do
			local q = at(i / 10)
			-- (the last stretch checked to just over where its feet go)
			local qq = i == 10 and (q + Vector3.new(0, 0.6, 0)) or q
			if not flightClear(last, qq, i >= 5 and spot.canopy or nil) then
				return false
			end
			-- (and the body's underside kept off the ground on the way in)
			if i <= 6 and (workspace:Raycast(q, Vector3.new(0, -BODY_UP - 1.5, 0), rayParams) or canopyOnSegment(q, q - Vector3.new(0, BODY_UP + 1.5, 0), 0, i >= 5 and spot.canopy or nil)) then
				return false
			end
			last = q
		end
		me.app = { spot = spot, T = T, t = 0, at = at, from = p0, goalP = goalP }
		me.state = "approach"
		group.claims[me] = spot.p
		return true
	end

	-- ============================================================================================
	-- the update
	-- ============================================================================================
	-- ---- sounds: a few ready Sound objects on the eagle (loaded at the start, reused - they play on the exact frame)
	local sndPool = {}
	do
		local preload = {}
		for kind, takes in pairs(EAGLE_SOUNDS) do
			sndPool[kind] = {}
			local range = EAGLE_SOUND_RANGE[kind] or 80
			for _, e in ipairs(takes) do
				if e.id and e.id ~= "rbxassetid://0" then
					for _ = 1, EAGLE_POOL[kind] or 1 do
						local att = Instance.new("Attachment")
						att.Name = "Sound_" .. kind
						att.Parent = body
						local snd = Instance.new("Sound")
						snd.SoundId = e.id
						snd.RollOffMode = Enum.RollOffMode.LinearSquare
						snd.RollOffMinDistance = math.min(60, range * 0.12)
						snd.RollOffMaxDistance = range
						snd.Parent = att
						table.insert(sndPool[kind], { snd = snd, att = att, e = e, busyUntil = 0 })
						table.insert(preload, snd)
					end
				end
			end
		end
		task.spawn(function()
			pcall(function()
				game:GetService("ContentProvider"):PreloadAsync(preload)
			end)
		end)
	end
	local voice = { snd = nil, kind = nil, untilT = 0 }
	local function playSound(kind, at, volMul)
		local list = sndPool[kind]
		if not list or #list == 0 then
			return
		end
		local where = at or body.Position
		local cam = workspace.CurrentCamera
		local range = EAGLE_SOUND_RANGE[kind] or 80
		if cam and (cam.CFrame.Position - where).Magnitude > range then
			return
		end
		local prio = EAGLE_VOICE[kind]
		if prio and now < voice.untilT + 0.8 then
			if voice.snd and prio > (EAGLE_VOICE[voice.kind] or 0) then
				-- (the call it cuts in over fades out quickly under it - never a hard stop)
				game:GetService("TweenService"):Create(voice.snd, TweenInfo.new(0.2, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Volume = 0 }):Play()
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
		local e, snd = p.e, p.snd
		p.att.WorldPosition = where
		snd.Volume = (e.vol or 1) * (volMul or 1) * 0.5
		snd.PlaybackSpeed = rng:NextNumber(0.95, 1.05)
		local length = ((e.stop or 6) - (e.start or 0)) / snd.PlaybackSpeed
		p.busyUntil = now + length
		p.token = (p.token or 0) + 1
		local token = p.token
		snd.TimePosition = e.start or 0
		snd:Play()
		if prio then
			voice.snd, voice.kind, voice.untilT = snd, kind, now + length
		end
		-- (fading out over its last part, then stopped)
		local fade = (e.fade or 0) / snd.PlaybackSpeed
		if fade > 0 then
			local full = snd.Volume
			task.delay(math.max(0, length - fade), function()
				if p.token ~= token then
					return
				end
				local t0 = os.clock()
				while p.token == token and os.clock() - t0 < fade do
					local k = (os.clock() - t0) / fade
					-- (eased: falls away gently, no sudden drop)
					snd.Volume = full * (1 - k) * (1 - k)
					task.wait()
				end
			end)
		end
		task.delay(length, function()
			if p.token == token then
				snd:Stop()
			end
		end)
	end
	-- the moments: a scream every few seconds while circling up high (now and then in other flight; one as it flees),
	-- chirping calls perched (and answering a mate that lands near), a cry when hit, wingbeats taking off and when it
	-- starts flapping, the rush of the landing flare, the splash of the snatch
	local sndState = { nextScream = now + between(SCREAM_SOAR), nextChirp = now + between(CHIRP_PERCH), hitSeen = model:GetAttribute("HitAt"), plan = nil, flap = false, wingsAt = -10, heardLanding = 0 }
	local function updateSounds(dt)
		local st = sndState
		-- (hit)
		local hb = model:GetAttribute("HitAt")
		if hb and hb ~= st.hitSeen then
			st.hitSeen = hb
			playSound("hurt", nil, 1)
		end
		if me.state == "air" then
			if me.plan == "flee" and st.plan ~= "flee" and rng:NextNumber() < 0.8 then
				st.nextScream = now + 0.6
			end
			if now >= st.nextScream then
				local soaring = me.plan == "soar"
				st.nextScream = now + (soaring and between(SCREAM_SOAR) or between(SCREAM_FLY))
				if soaring or me.plan == "flee" or rng:NextNumber() < 0.5 then
					playSound("scream")
				end
			end
			-- (it starts beating its wings: the heavy wingbeats, now and then)
			if me.flap and not st.flap and now - st.wingsAt > 2.5 then
				st.wingsAt = now
				playSound("wings", nil, 0.8)
			end
		elseif (me.state == "perch" or me.state == "ground") and not me.sleeping then
			if now >= st.nextChirp then
				st.nextChirp = now + between(CHIRP_PERCH)
				playSound("chirp")
			end
			-- (a mate landing near: an answering call)
			local ll = group.lastLanding
			if ll and ll.by ~= me and ll.t > st.heardLanding and (ll.pos - me.pos).Magnitude < 90 then
				st.heardLanding = ll.t
				if rng:NextNumber() < 0.5 then
					st.nextChirp = now + rng:NextNumber(0.5, 1.5)
				end
			end
		end
		st.plan, st.flap = me.plan, me.flap
	end

	local function update(dt)
		refreshIgnore()
		local dusk = night()

		-- ---------------- perched / on the ground
		if me.state == "perch" or me.state == "ground" then
			-- (feeding: the whole body leans forward over the food)
			me.speed, me.roll, me.pitch = 0, ease(me.roll, 0, 4, 2, dt), ease(me.pitch, me.feeding and -0.4 or 0, 3, 0.8, dt)
			local from, hit = threatened()
			-- (an arrow landing near it or whooshing past: it takes off, away from the shooter)
			do
				local spookSpot, spookFrom = Relocate.claim(model, me.pos)
				if spookSpot and not from then
					from = spookFrom
				end
			end
			if not from and me.alarmAt and now >= me.alarmAt then
				from = me.alarmFrom or (me.pos - me.heading * 10)
				me.alarmAt = nil
			end
			if from and not (dusk and me.sleeping and not hit and (from - me.pos).Magnitude > FLUSH_CROUCH) then
				flush(from, hit)
			else
				-- (sitting: looking about, feeding on a catch, asleep at night)
				if me.carrying and now < me.feedUntil then
					me.feeding = true
				else
					me.feeding, me.carrying = false, false
				end
				me.sleeping = dusk and me.plan == "roost"
				if me.state == "ground" then
					-- (on a shore: a few steps now and then, feeding head down)
					me.walkLeft = me.walkLeft or 0
					if me.walkTurn then
						local a = signedAngle(flatOf(me.heading), me.walkTurn)
						me.turnRate = damp(me.turnRate or 0, math.clamp(a * 1.5, -1.1, 1.1), 4, dt)
						me.heading = rotateFlat(me.heading, me.turnRate * dt)
						play("Walk", 0.5)
						if math.abs(a) < 0.08 then
							me.walkTurn = nil
						end
					elseif me.walkLeft > 0 then
						local step = 2.2 * dt
						local nextP = me.pos + me.heading * step
						local y = groundAt(nextP.X, nextP.Z, nextP.Y + 3)
						-- (2026-12-03, user: "no animals interfering") not walking into anything built (BuildCover)
						if y and require(game:GetService("ReplicatedStorage"):WaitForChild("BuildCover")).pointIn(nextP, 0.3) then
							y = nil
						end
						if y and math.abs(y + BODY_UP - me.pos.Y) < 1.2 and flatDist(nextP, me.perch.p) < 10 then
							me.pos = Vector3.new(nextP.X, y + BODY_UP, nextP.Z)
							me.walkLeft -= step
							play("Walk", 1)
						else
							me.walkLeft = 0
						end
					else
						play("Idle", 1)
						if rng:NextNumber() < dt * 0.15 then
							me.walkLeft = rng:NextNumber(2, 6)
							me.walkTurn = rotateFlat(flatOf(me.heading), rng:NextNumber(-1.5, 1.5))
						end
						me.feeding = me.feeding or ((now + me.phaseOff) % 9 < 3.5)
					end
				else
					if me.faceTurn and not me.sleeping and not me.feeding then
						local a = signedAngle(flatOf(me.heading), me.faceTurn)
						me.turnRate = damp(me.turnRate or 0, math.clamp(a * 1.5, -1, 1), 4, dt)
						me.heading = rotateFlat(me.heading, me.turnRate * dt)
						play("Walk", 0.45)
						if math.abs(a) < 0.08 then
							me.faceTurn = nil
						end
					else
						play("Idle", me.sleeping and 0.25 or 1)
						-- (checking all round: now and then it shuffles round to face another way)
						if not me.staring and not me.sleeping and not me.feeding and now >= (me.faceAt or 0) then
							me.faceAt = now + rng:NextNumber(14, 32)
							me.faceTurn = rotateFlat(flatOf(me.heading), (rng:NextNumber() < 0.5 and -1 or 1) * rng:NextNumber(0.6, 1.4))
						end
					end
				end
				-- (time to go)
				local leave = now >= me.perchUntil and not me.feeding
				if dusk and me.plan == "roost" and group.roostSpot and me.perch == group.roostSpot[me] then
					leave = false
				elseif dusk and me.plan ~= "roost" then
					leave = true
				elseif not dusk and me.plan == "roost" then
					-- (morning: off the roost one by one)
					me.wakeAt = me.wakeAt or (now + rng:NextNumber(4, 40))
					leave = now >= me.wakeAt
				end
				if leave then
					me.wakeAt = nil
					nextPlan(false)
					takeOff(me.perch.dir or me.heading, "leave")
				end
			end
		-- ---------------- taking off
		elseif me.state == "takeoff" then
			if me.turnFirst then
				-- (turning round on its feet to face the open side - small steps, the turn easing in and out)
				local a = signedAngle(flatOf(me.heading), me.takeDir)
				local want = math.clamp(a * 1.5, -1.2, 1.2)
				me.turnRate = damp(me.turnRate or 0, want, 4, dt)
				me.heading = rotateFlat(me.heading, me.turnRate * dt)
				play("Walk", 0.6)
				if math.abs(a) < 0.12 then
					me.turnFirst = false
					play("FlyStart", 1)
				end
				me.lookGoal = 0
			else
			me.takeT += dt * (cur.rate or 1)
			local launch = 0.85
			if me.takeT < launch then
				-- (the crouch: the last bit of turning, gently)
				local a = signedAngle(flatOf(me.heading), me.takeDir)
				me.turnRate = damp(me.turnRate or 0, math.clamp(a * 2, -1.1, 1.1), 5, dt)
				me.heading = rotateFlat(me.heading, me.turnRate * dt)
			else
				if not me.launched then
					me.launched = true
					playSound("wings", nil, 1)
					sndState.wingsAt = now
					-- (where it set off from: a soar from here goes up 200 above it)
					me.launchP, me.launchT = me.pos, now
					me.speed = 11
					me.flap = true
				end
				local spd = me.speed
				me.speed = math.min(spd + 30 * dt, CLIMB_SPEED)
				me.pitch = ease(me.pitch, 0.35, 3, 1.2, dt)
				local nextP = me.pos + (me.heading * math.cos(me.pitch) + Vector3.new(0, math.sin(me.pitch), 0)) * me.speed * dt
				if workspace:Raycast(me.pos, nextP - me.pos, rayParams) then
					nextP = me.pos + Vector3.new(0, 6 * dt, 0)
				end
				me.pos = nextP
			end
			end
			if not me.turnFirst and cur.name == "FlyStart" and clipDone() then
				me.launched = false
				me.state = "air"
				me.climbUntil = now + rng:NextNumber(2, 4)
				play("Flying", 1.1)
				if me.sub == "flush" then
					me.plan = "flee"
				elseif not me.plan then
					nextPlan(true)
				end
				me.planStart = nil
			end
		-- ---------------- the landing curve
		elseif me.state == "approach" then
			local ap = me.app
			ap.t += dt
			local s = math.clamp(ap.t / ap.T, 0, 1)
			local p = ap.at(s)
			local dp = ap.at(math.min(1, s + 0.02)) - p
			local moved = p - me.pos
			me.pos = p
			if dp.Magnitude > 0.01 then
				local fl = flatOf(dp)
				local turn = signedAngle(me.heading, fl)
				me.heading = rotateFlat(me.heading, math.clamp(turn, -1.1 * dt, 1.1 * dt))
				me.roll = ease(me.roll, math.clamp(turn * 4, -0.5, 0.5), 3, ROLL_RATE, dt)
			end
			me.speed = moved.Magnitude / math.max(dt, 1e-3)
			-- (the flare: nose up, wings braking, feet forward)
			me.pitch = ease(me.pitch, s > 0.6 and 0.45 or 0.05, 3, 1.2, dt)
			local left = ap.T - ap.t
			if left <= 0.35 and not ap.landSound then
				ap.landSound = true
				playSound("land", nil, 1)
			end
			if left <= clips.Land.length and cur.name ~= "Land" then
				play("Land", 1, clips.Land.length - left)
			elseif cur.name ~= "Land" then
				me.flap = false
				wingClips()
			end
			-- (someone's there now - or it's been hit: go round again)
			local hitNow = model:GetAttribute("HitAt") ~= nil and model:GetAttribute("HitAt") ~= me.hitSeen
			if (hitNow or not avoidOk(ap.spot.p)) and s < 0.8 then
				group.claims[me] = nil
				me.state = "air"
				me.flap = true
				me.speed = math.max(me.speed, 14)
				me.app = nil
				if me.planData then
					me.planData.goal = nil
				end
			elseif s >= 1 then
				me.pos = ap.goalP
				me.perch = ap.spot
				group.lastLanding = { by = me, t = now, pos = ap.goalP }
				-- (settled first, then a call)
				sndState.nextChirp = math.max(sndState.nextChirp, now + rng:NextNumber(3, 9))
				me.app = nil
				me.state = ap.spot.ground and "ground" or "perch"
				me.perchUntil = now + (me.plan == "roost" and 1e9 or between(PERCH_TIME))
				-- (a lookout: it turns to face out over the land and stares a while)
				me.staring = me.plan == "lookout"
				if me.staring then
					me.perchUntil = now + between(LOOKOUT_TIME)
					me.faceTurn = flatOf(ap.spot.dir or me.heading)
				end
				me.faceAt = now + rng:NextNumber(12, 30)
				if me.carrying then
					me.feedUntil = now + between(FEED_TIME)
					me.perchUntil = math.max(me.perchUntil, me.feedUntil + 5)
				end
				me.walkLeft = 0
			end
		-- ---------------- in the air
		elseif me.state == "air" then
			local hb = model:GetAttribute("HitAt")
			if hb and hb ~= me.hitSeen then
				me.hitSeen = hb
				local pl = Players:GetPlayerByUserId(model:GetAttribute("HitBy") or 0)
				local root = pl and pl.Character and pl.Character:FindFirstChild("HumanoidRootPart")
				if pl then
					me.avoid[pl] = now + AVOID_TIME
				end
				me.fleeFrom = root and root.Position or (me.pos - me.heading * 10)
				me.fleeUntil = now + 14
				me.plan = "flee"
				me.planStart = nil
				group.claims[me] = nil
			end
			if not me.plan or (dusk and me.plan ~= "roost" and me.plan ~= "flee") then
				nextPlan(true)
				me.planStart = nil
			end
			local plan = me.plan
			local ground = groundBelow(me.pos)
			if not me.planStart then
				me.planStart = now
				me.planData = {}
			end
			local pd = me.planData
			-- (just off a perch: a few hard wingbeats climbing first)
			if now < (me.climbUntil or 0) then
				fly(dt, me.pos + me.heading * 60, me.pos.Y + 12, CLIMB_SPEED, BANK_MAX, { forceFlap = true, climbMax = 6 })
			elseif plan == "flee" then
				-- (away from the danger, fast and climbing, then on to a perch far from it)
				local from = me.fleeFrom or home
				if now < (me.fleeUntil or 0) then
					local away = flatOf(me.pos - from)
					fly(dt, me.pos + away * 100, math.max(me.pos.Y, ground + 40) + 10, FLEE_SPEED, BANK_MAX, { forceFlap = now < (me.fleeUntil or 0) - 3 })
				else
					me.plan = "perch"
					me.planStart = nil
					pd.goalPerch = nil
					me.fleeFrom = nil
				end
			elseif plan == "soar" then
				-- (circling in rising air - a slow drift with the wind, rising to the top, then gliding off)
				if not pd.center then
					local L = leader()
					if me.withLeader and L ~= me and L.plan == "soar" then
						-- (with the leader: the same rising air, a wider circle, the same way round)
						local lp = L.planData or {}
						pd.followL = L
						pd.center = lp.center or L.pos
						pd.r = (lp.r or between(THERMAL_R)) + rng:NextNumber(6, 12)
						pd.topY = (lp.topY or (me.pos.Y + between(SOAR_ABOVE))) + rng:NextNumber(-12, 12)
						pd.dirSign = lp.dirSign or 1
						pd.untilT = now + between(SOAR_TIME)
					else
						-- (over the place it set off from - or where it is, if it's been flying a while)
						local base = (me.launchP and now - (me.launchT or 0) < 25) and me.launchP or me.pos
						local a = rng:NextNumber(0, 2 * math.pi)
						pd.center = base + Vector3.new(math.cos(a), 0, math.sin(a)) * rng:NextNumber(0, 20)
						if flatDist(pd.center, home) > HOME_RANGE then
							pd.center = home + flatOf(pd.center - home) * HOME_RANGE
						end
						pd.r = between(THERMAL_R)
						pd.topY = base.Y + between(SOAR_ABOVE)
						pd.dirSign = rng:NextNumber() < 0.5 and 1 or -1
						pd.untilT = now + between(SOAR_TIME)
					end
					pd.drift = rotateFlat(Vector3.new(1, 0, 0), rng:NextNumber(0, 2 * math.pi)) * rng:NextNumber(0.15, 0.5)
				end
				local fl = pd.followL
				if fl and fl.plan == "soar" and fl.state == "air" and fl.planData and fl.planData.center then
					pd.center = fl.planData.center
					pd.dirSign = fl.planData.dirSign or pd.dirSign
				else
					pd.center += pd.drift * dt
					-- (the rising air drifts, but it stays over its own area)
					if flatDist(pd.center, home) > HOME_RANGE * 0.8 then
						pd.drift = flatOf(home - pd.center) * pd.drift.Magnitude
					end
				end
				local toC = pd.center - me.pos
				local dC = flatDist(pd.center, me.pos)
				local topY = math.min(pd.topY, home.Y + MAX_ALT - 5)
				if dC > pd.r * 1.6 then
					-- (gliding over to it)
					fly(dt, pd.center, math.max(me.pos.Y - 2, ground + MIN_CLEAR + 8), GLIDE_SPEED, BANK_MAX)
				else
					-- (in it: round and round - the bank held, the circle kept to its radius - rising without a wingbeat)
					local radial = flatOf(-toC)
					local tangent = Vector3.new(-radial.Z, 0, radial.X) * pd.dirSign
					local aim = me.pos + tangent * 30 + flatOf(toC) * (dC - pd.r) * 0.8
					local rising = me.pos.Y < topY
					local lift = rising and math.min(THERMAL_LIFT, (topY - me.pos.Y) * 0.3 + 0.5) or 0
					fly(dt, aim, me.pos.Y + (rising and 1 or 0), SOAR_SPEED, BANK_SOAR, { lift = lift })
				end
				if now > pd.untilT or (me.pos.Y >= topY - 2 and now > pd.untilT - 12) then
					nextPlan(true)
					if me.plan == "soar" then
						me.plan = rng:NextNumber() < 0.5 and "perch" or "fish"
						if #group.waters == 0 then
							me.plan = "perch"
						end
					end
					me.planStart = nil
				end
			elseif plan == "fish" then
				-- (over the water: picks a spot, glides down, runs in low, brakes, talons forward, snatches, flaps away)
				if not pd.spot then
					pd.spot = group.waters[rng:NextInteger(1, math.max(1, #group.waters))]
					if not pd.spot then
						me.plan = "perch"
						me.planStart = nil
						return
					end
					pd.phase = "spot"
					pd.runDir = flatOf(pd.spot - me.pos)
				end
				local spot = pd.spot
				if pd.phase == "spot" then
					-- (circling high over it, looking)
					local start = spot - pd.runDir * 70
					if me.pos.Y > spot.Y + 70 then
						-- (high up: circling down over the water, looking)
						spiralDown(dt, start, spot.Y + 35)
						me.planStart = now
					else
						fly(dt, start, spot.Y + 35, flatDist(start, me.pos) < 130 and LINEUP_OUT or GLIDE_SPEED, BANK_MAX)
					end
					if flatDist(start, me.pos) < 40 and me.pos.Y <= spot.Y + 70 then
						pd.phase = "run"
						pd.runDir = flatOf(spot - me.pos)
					end
					if now - me.planStart > 60 then
						me.plan = rng:NextNumber() < 0.5 and "perch" or "soar"
						me.planStart = nil
					end
				elseif pd.phase == "run" then
					-- (a long shallow dive down to just over the water, straight at the fish)
					local d = flatDist(spot, me.pos)
					local alt = spot.Y + math.clamp(d * 0.35, 3.2, 40)
					-- (low only over the water; over land it keeps its clearance)
					local _, overWater = groundAt(me.pos.X, me.pos.Z, me.pos.Y + 2)
					fly(dt, spot, alt, FISH_SPEED, BANK_MAX, { low = overWater, sinkMax = 14, noPlayers = true, noBurst = cur.name == "Attack" })
					if d < FISH_SPEED * 1.35 and cur.name ~= "Attack" then
						play("Attack", 1, 0)
						pd.strikeT = 0
					end
					if pd.strikeT then
						pd.strikeT += dt
					end
					-- (no water there any more / way off line: give up)
					if d > 140 or (d < 30 and math.abs(signedAngle(flatOf(me.heading), flatOf(spot - me.pos))) > 1.2) then
						pd.phase = "up"
						pd.upT = 0
					end
					if d < 4 or (pd.strikeT and pd.strikeT > 1.6) then
						-- (the snatch)
						if math.abs(me.pos.Y - BODY_UP * 0.5 - spot.Y) < 3 then
							splash(workspace.Terrain, Vector3.new(me.pos.X, spot.Y, me.pos.Z))
							playSound("splash", Vector3.new(me.pos.X, spot.Y, me.pos.Z), 1)
						end
						me.carrying = rng:NextNumber() < FISH_SUCCESS
						pd.phase = "up"
						pd.upT = 0
					end
				else
					-- (away up, hard wingbeats - heavier with a fish)
					pd.upT += dt
					fly(dt, me.pos + flatOf(me.heading) * 60, spot.Y + 30, me.carrying and 18 or 24, BANK_MAX, { forceFlap = pd.upT < 3.5, low = pd.upT < 1 })
					if pd.upT > 4 then
						me.plan = me.carrying and "perch" or (rng:NextNumber() < 0.5 and "fish" or "soar")
						me.planStart = nil
					end
				end
			elseif plan == "perch" or plan == "shore" or plan == "roost" or plan == "lookout" then
				-- (to a perch / a shore spot / the roost: over to a point out from it on its open side, then the landing curve)
				if not pd.goal then
					local spot
					if plan == "roost" then
						group.roostSpot = group.roostSpot or {}
						spot = group.roostSpot[me]
						if not spot then
							local r = group.roost and group.roost.p or home
							spot = (claimFree(r, 7) and group.roost) or choosePerch(r)
							group.roostSpot[me] = spot
						end
					elseif plan == "shore" then
						spot = choosePerch(nil, group.shores)
						if spot then
							spot.ground = true
						end
					elseif plan == "lookout" then
						-- (the highest ground about: the few highest perches - hill tops, the tallest crowns)
						if not group.highs then
							local sorted = table.clone(group.perches)
							table.sort(sorted, function(a, b)
								return a.p.Y > b.p.Y
							end)
							group.highs = {}
							for i = 1, math.min(6, #sorted) do
								table.insert(group.highs, sorted[i])
							end
						end
						spot = choosePerch(nil, group.highs) or choosePerch()
					else
						local L = leader()
						spot = choosePerch((me.withLeader and L ~= me and L.perch and L.perch.p) or nil)
					end
					if not spot then
						me.plan = "soar"
						me.planStart = nil
						return
					end
					pd.goal = spot
					pd.spiralC = nil
					pd.lineMode = nil
					group.claims[me] = spot.p
				end
				local spot = pd.goal
				local stage = stageFor(spot)
				if not stage then
					-- (no way to come in to it: that one is never used again)
					spot.badUntil = math.huge
					pd.goal = nil
					group.claims[me] = nil
					return
				end
				-- (lined up by distance over the ground: the height it keeps over a crown may sit above the line-up point)
				local dStage = flatDist(stage, me.pos)
				local toSpot = flatOf(spot.p - me.pos)
				if me.pos.Y > stage.Y + 35 and not pd.spiralC then
					pd.spiralC = spiralSpotFor(spot, stage.Y)
					if not pd.spiralC then
						-- (no clear way down to it from up here: another place)
						spot.badUntil = now + 300
						pd.goal = nil
						group.claims[me] = nil
						return
					end
				end
				if me.pos.Y > stage.Y + 35 then
					-- (still high up: down in wide circles over the open side first - not counted against its time)
					spiralDown(dt, pd.spiralC, stage.Y)
					pd.spiralT = (pd.spiralT or 0) + dt
					me.planStart = now
					dStage = math.huge
					if pd.spiralT > 100 then
						spot.badUntil = now + 300
						pd.goal, pd.spiralT = nil, 0
						group.claims[me] = nil
						return
					end
				end
				-- (the final approach line: out from the spot along its open side. Too close / on the wrong side: out along
				-- it to its far end first; on its outer part: join it and glide in along it - then the landing curve)
				local out = flatOf(stage - spot.p)
				local stageDist = flatDist(stage, spot.p)
				local rel = Vector3.new(me.pos.X - spot.p.X, 0, me.pos.Z - spot.p.Z)
				local along = rel:Dot(out)
				local lat = (rel - out * along).Magnitude
				local onLine = false
				if dStage ~= math.huge then
					-- (out first, well past the line-up point - then round and in: a turn it can make)
					local far = stage + out * 55
					if workspace:Raycast(stage, far - stage, rayParams) or canopyOnSegment(stage, far, 4) then
						far = stage + out * 20
					end
					if pd.lineMode == "in" and (along < stageDist * 0.4 or lat > 70) then
						pd.lineMode = "out"
					elseif pd.lineMode ~= "in" and (along > stageDist + 40 or flatDist(far, me.pos) < 15) then
						pd.lineMode = "in"
					end
					if pd.lineMode ~= "in" then
						fly(dt, far, stage.Y, LINEUP_OUT, BANK_MAX, { wide = true })
					else
						local aimP = spot.p + out * math.max(stageDist * 0.6, along - 45)
						fly(dt, Vector3.new(aimP.X, stage.Y, aimP.Z), stage.Y, LINEUP_IN, BANK_MAX, { wide = true })
						onLine = lat < 24 and along < stageDist + 30
					end
				end
				if onLine and math.abs(signedAngle(flatOf(me.heading), toSpot)) < 0.6 then
					if not startApproach(spot) then
						-- (no clear way in from here: round again, or another spot)
						pd.tries = (pd.tries or 0) + 1
						if pd.tries > 45 then
							spot.badUntil = now + 120
							if group.roostSpot and group.roostSpot[me] == spot then
								group.roostSpot[me] = nil
							end
							pd.goal = nil
							pd.tries = 0
							pd.fails = (pd.fails or 0) + 1
							group.claims[me] = nil
							if pd.fails >= 2 and me.plan ~= "roost" then
								me.plan = "soar"
								me.planStart = nil
							end
						end
					end
				end
				-- (its time counts only once it's near the place)
				if flatDist(spot.p, me.pos) > 200 then
					me.planStart = now
				end
				if me.planStart and now - me.planStart > 100 and me.state == "air" then
					-- (a minute and still not down: that spot is left a while; twice and it soars instead)
					if pd.goal then
						pd.goal.badUntil = now + 120
						if group.roostSpot and group.roostSpot[me] == pd.goal then
							group.roostSpot[me] = nil
						end
					end
					pd.goal = nil
					me.planStart = now
					pd.fails = (pd.fails or 0) + 1
					group.claims[me] = nil
					if pd.fails >= 2 and me.plan ~= "roost" then
						me.plan = "soar"
						me.planStart = nil
					end
				end
			end
			if me.state == "air" then
				wingClips()
			end
		end

		-- ---------------- the clips and the hand-made touches
		local c = clips[cur.name]
		cur.t += dt * (cur.rate or 1)
		if prev then
			prev.t += dt * (prev.rate or 1)
			fadeK = math.min(1, fadeK + dt / fadeDur)
			if fadeK >= 1 then
				prev = nil
			end
		end
		local pc = prev and not prev.frozen and clips[prev.name]
		local k = smooth(fadeK)
		for _, bn in ipairs(boneList) do
			local cf = sample(c, cur.t, bn.Name)
			if prev then
				local from = prev.frozen and (prev.frozen[bn] or CFrame.identity) or sample(pc, prev.t, bn.Name)
				cf = from:Lerp(cf, k)
			end
			lastPose[bn] = cf
			bn.Transform = cf
		end
		-- (looking about on a perch; the head kept level in a bank, the tail twisting into turns)
		local perched = me.state == "perch" or me.state == "ground"
		me.lookPitchGoal = me.lookPitchGoal or 0
		local headRate = 5
		if perched and not me.sleeping and now >= me.lookAt then
			if me.staring then
				-- (staring out: head still, now and then a slow sweep across the view and back)
				me.lookAt = now + rng:NextNumber(5, 11)
				me.lookGoal = rng:NextNumber() < 0.5 and 0 or rng:NextNumber(-0.7, 0.7)
				me.lookPitchGoal = -0.18
			else
				-- (checking round: quick glances one way and the other, up at the sky, down at the ground)
				me.lookAt = now + rng:NextNumber(0.6, 2.6)
				local r = rng:NextNumber()
				me.lookGoal = r < 0.2 and 0 or rng:NextNumber(-1.4, 1.4)
				me.lookPitchGoal = r > 0.85 and 0.35 or (r > 0.7 and -0.3 or 0)
			end
		end
		if perched and me.staring then
			headRate = 1.1
		end
		if not perched then
			-- (in the air: glances about when flying straight, the head into a turn, looking down over the land)
			if now >= me.lookAt then
				me.lookAt = now + rng:NextNumber(1.5, 4.5)
				me.airGlance = rng:NextNumber() < 0.6 and rng:NextNumber(-0.7, 0.7) or 0
				me.lookPitchGoal = rng:NextNumber() < 0.6 and -0.3 or -0.1
			end
			local turnLook = math.clamp((me.yawRate or 0) * 0.5, -0.5, 0.5)
			me.lookGoal = math.abs(me.roll) < 0.3 and (me.airGlance or 0) or turnLook
			headRate = 3
		end
		if me.sleeping or me.feeding then
			me.lookPitchGoal = 0
		end
		me.lookYaw = ease(me.lookYaw, me.lookGoal, 10, headRate, dt)
		me.lookPitch = ease(me.lookPitch or 0, me.lookPitchGoal, 8, headRate * 0.6, dt)
		-- (tearing: head down, a pull up, down again - always running, faded in and out by feedW, so no jump)
		local feedK = 0.75 + 0.25 * math.sin(((now * 1.1) % 1) * 2 * math.pi)
		me.feedW = damp(me.feedW or 0, me.feeding and 1 or 0, 3, dt)
		me.sleepW = damp(me.sleepW or 0, me.sleeping and 1 or 0, 1, dt)
		if neck then
			local cf = neck.bone.Transform
			cf = CFrame.fromAxisAngle(neck.up, me.lookYaw * 0.55) * cf
			cf = CFrame.fromAxisAngle(neck.side, -(me.feedW * feedK * 0.9 + me.sleepW * 0.35) + me.lookPitch * 0.6) * cf
			if not perched then
				cf = CFrame.fromAxisAngle(neck.fwd, me.roll * 0.45) * cf
			end
			neck.bone.Transform = cf
		end
		if head then
			local cf = head.bone.Transform
			cf = CFrame.fromAxisAngle(head.up, me.lookYaw * 0.45) * cf
			cf = CFrame.fromAxisAngle(head.side, -(me.feedW * feedK * 0.5) + me.lookPitch * 0.4) * cf
			if not perched then
				cf = CFrame.fromAxisAngle(head.fwd, me.roll * 0.35) * cf
			end
			head.bone.Transform = cf
		end
		if tail and not perched then
			tail.bone.Transform = CFrame.fromAxisAngle(tail.fwd, -me.roll * 0.35) * tail.bone.Transform
		end

		-- ---------------- the body
		local fwd = flatOf(me.heading)
		local look = (fwd * math.cos(me.pitch) + Vector3.new(0, math.sin(me.pitch), 0)).Unit
		local rot = CFrame.lookAt(Vector3.zero, look) * CFrame.Angles(0, 0, me.roll)
		if perched then
			-- (sitting, it leans about its feet - they stay where they grip)
			local feetP = me.pos - Vector3.new(0, BODY_UP, 0)
			body.CFrame = CFrame.new(feetP) * rot * CFrame.new(0, BODY_UP, 0)
		else
			body.CFrame = rot + me.pos
		end

		updateSounds(dt)
		local doing = me.state .. (me.plan and (":" .. me.plan) or "") .. (me.state == "air" and (me.flap and "/flap" or "/glide") or "") .. (me.feeding and "/feeding" or "") .. (me.sleeping and "/asleep" or "") .. (me.staring and "/staring" or "") .. (me.carrying and "/fish" or "")
		if me.doing ~= doing then
			me.doing = doing
			model:SetAttribute("Doing", doing)
		end
	end

	local function stop()
		local i = table.find(group.members, me)
		if i then
			table.remove(group.members, i)
		end
		group.claims[me] = nil
		-- (left sitting in its idle pose)
		for _, bn in ipairs(boneList) do
			if bn.Parent then
				bn.Transform = sample(clips.Idle, 0, bn.Name)
			end
		end
	end
	return update, body, stop
end

-- ============================================================================================
-- every eagle from one loop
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
		local ok, update, root, stop = pcall(startEagle, m)
		if not ok then
			warn("EagleBrain: " .. m:GetFullName() .. ": " .. tostring(update))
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
local function stopEagle(m)
	local c = running[m]
	running[m] = nil
	if c and c.stop then
		c.stop()
	end
end
for _, m in ipairs(CollectionService:GetTagged("Eagle")) do
	tryStart(m)
end
CollectionService:GetInstanceAddedSignal("Eagle"):Connect(tryStart)
CollectionService:GetInstanceRemovedSignal("Eagle"):Connect(stopEagle)
-- (UPDATE 140: this screen takes the eagles over - each starts again from where it is now, AnimalSync)
AnimalSync.onGain("Eagle", function()
	for m in pairs(running) do
		stopEagle(m)
		AnimalSync.cleanLocal(m)
	end
	for _, m in ipairs(CollectionService:GetTagged("Eagle")) do
		tryStart(m)
	end
end)

-- (an eagle whose body streamed out stops; when it streams back in - or comes in late - it starts again)
local rescanAt = 2
local frame = 0
RunService.PreRender:Connect(function(dt)
	frame += 1
	now += math.min(dt, 0.35)
	rescanAt -= dt
	if rescanAt <= 0 then
		rescanAt = 2
		for _, m in ipairs(CollectionService:GetTagged("Eagle")) do
			if not running[m] and m:FindFirstChildWhichIsA("MeshPart") then
				tryStart(m)
			end
		end
	end
	local camera = workspace.CurrentCamera
	local camPos = camera and camera.CFrame.Position or Vector3.zero
	-- (UPDATE 140: only on the screen that runs this species - AnimalSync; the LOD by the nearest player too, not just
	-- this camera: it runs them for everyone)
	local syncOwned = AnimalSync.owns("Eagle")
	for m, c in pairs(running) do
		if c.update then
			if not m.Parent or not c.root.Parent then
				stopEagle(m)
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
						warn("EagleBrain: " .. m:GetFullName() .. ": " .. tostring(err))
						stopEagle(m)
					end
				end
			end
		end
	end
end)
