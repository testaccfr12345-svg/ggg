-- StarfishBrain: ONE client script that runs every starfish in the game (CollectionService tag "Starfish").
-- Put it in StarterPlayer > StarterPlayerScripts as a LocalScript. Each starfish model (SKM_Starfish_Rig) needs its
-- StarfishClips folder (the baked Walk). The server side is StarfishServer (the Hit event for weapons).
--
-- How sea stars live (sources + footage, 2026-11-20):
--  * they crawl on hundreds of tube feet under the arms - slowly, a few inches to a foot or two a minute - in any
--    direction, one arm leading with its tip turned up (the eye at the tip looks ahead); the arms themselves hardly
--    move. Most of the time they don't move at all.
--  * most active at dusk, at night and at dawn; by day they mostly sit still (in the shade, in a crevice).
--  * feeding: they hump up over their prey - the middle raised, the arms pressed down round it - and digest it with the
--    stomach turned out, for a long while.
--  * now and then one arm lifts its tip and curls it up, feeling and looking about.
--  * disturbed (touched, someone right over them), they shut the grooves at the arm tips, pull the tube feet in and
--    clamp down - still - for a while. They don't run from people.
--  * out of the water they head back to it (their eyes find the way home); in it they live on the bottom.
-- (the righting somersault after being turned over is left out: nothing in the game turns one over)

local RunService = game:GetService("RunService")
-- (UPDATE 140, 2026-12-06: one screen runs each species, the others show it - ReplicatedStorage.AnimalSync. What this
-- script makes on an animal is tagged (`Instance`), so a restart can clear it)
local AnimalSync = require(game:GetService("ReplicatedStorage"):WaitForChild("AnimalSync"))
local Instance = AnimalSync.instances
local Players = game:GetService("Players")
local CollectionService = game:GetService("CollectionService")
local Lighting = game:GetService("Lighting")
local localPlayer = Players.LocalPlayer

-- ============================================================================================
-- tunables
-- ============================================================================================
-- crawling (studs/s): on the bottom, and out of the water on its way back to it (a big star - 1.2 studs is ~40 cm -
-- doing ~1-1.5 m a minute)
local CRAWL_SPEED = 0.07
local LAND_SPEED = 0.06
-- the walk clip's arm ripple, toned down (real stars crawl on their tube feet, the arms nearly still), and its pace
local WALK_WEIGHT = 0.45
local WALK_RATE = 0.55
-- in the water: crawl bouts (s), rests between them by day / at night, how far it wanders from its home spot
local BOUT_MIN, BOUT_MAX = 8, 20
local REST_DAY_MIN, REST_DAY_MAX = 45, 120
local REST_NIGHT_MIN, REST_NIGHT_MAX = 10, 35
local ROAM = 14
-- water deep enough to count as "in it" (studs over the bottom)
local WET_DEPTH = 0.5
-- out of the water: how far round it looks for water, and how often again if it found none
local WATER_SEARCH = 80
local SEARCH_AGAIN = 25
-- feeding: the chance a rest is spent humped over something on the bottom, and how long (s)
local FEED_CHANCE = 0.3
local FEED_MIN, FEED_MAX = 40, 90
-- an arm tip lifted to feel about: every PROBE_MIN-MAX s, for PROBE_LEN_MIN-MAX s
local PROBE_MIN, PROBE_MAX = 6, 16
local PROBE_LEN_MIN, PROBE_LEN_MAX = 3, 6
-- disturbed: someone within DISTURB_DIST studs (or a hit): clamped down, still, until CLAMP_AFTER s after they've gone
local DISTURB_DIST = 3.5
local CLAMP_AFTER_MIN, CLAMP_AFTER_MAX = 8, 15
local HIT_CLAMP = 30
-- updates: every frame within LOD_NEAR studs of the camera, every 3rd within LOD_MID, every 8th within LOD_FAR,
-- further off it waits where it is
local LOD_NEAR, LOD_MID, LOD_FAR = 80, 160, 300
-- poses on top of the clip (radians; + lifts an arm): humped feeding, clamped down, an arm tip feeling about, the
-- leading arm's tip
local HUMP_RISE, HUMP_BASE, HUMP_TIP = 0.16, -0.5, 0.35
local CLAMP_BASE, CLAMP_TIP = -0.08, -0.3
local PROBE_BASE, PROBE_TIP = 0.25, 0.95
local LEAD_BASE, LEAD_TIP = 0.08, 0.45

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
local function smooth(x)
	x = math.clamp(x, 0, 1)
	return x * x * (3 - 2 * x)
end
local function damp(a, b, rate, dt)
	return b + (a - b) * math.exp(-rate * dt)
end
local function night()
	local h = Lighting.ClockTime
	return h >= 19 or h < 6.5
end
-- rays: past every starfish and every character (refreshed now and then)
local rayIgnore = {}
local ignoreAt = 0
local dryParams = RaycastParams.new()
dryParams.FilterType = Enum.RaycastFilterType.Exclude
dryParams.IgnoreWater = true
local wetParams = RaycastParams.new()
wetParams.FilterType = Enum.RaycastFilterType.Exclude
wetParams.IgnoreWater = false
local function refreshIgnore()
	if now < ignoreAt then
		return
	end
	ignoreAt = now + 1
	local list = {}
	for _, m in ipairs(CollectionService:GetTagged("Starfish")) do
		table.insert(list, m)
	end
	for _, p in ipairs(Players:GetPlayers()) do
		if p.Character then
			table.insert(list, p.Character)
		end
	end
	rayIgnore = list
	dryParams.FilterDescendantsInstances = list
	wetParams.FilterDescendantsInstances = list
end
-- the ground (the bottom, under water) at x, z, looking down from fromY + 4
local function groundAt(x, z, fromY)
	local hit = workspace:Raycast(Vector3.new(x, fromY + 4, z), Vector3.new(0, -16, 0), dryParams)
	if hit then
		return hit.Position.Y, hit.Normal, hit
	end
	return nil
end
-- the water surface over a spot (the ray starts well above: one started under the surface misses the water)
local function surfaceAt(x, z, fromY)
	local hit = workspace:Raycast(Vector3.new(x, fromY + 40, z), Vector3.new(0, -80, 0), wetParams)
	if hit and hit.Material == Enum.Material.Water then
		return hit.Position.Y
	end
	return nil
end
local function depthAt(p)
	local s = surfaceAt(p.X, p.Z, p.Y)
	return s and (s - p.Y) or 0
end
-- the nearest water deep enough round p (on the island's land - terrain - never down on the baseplate under it):
-- a point on its bottom a little way past the water's edge
local function findWater(p, onTerrain)
	for r = 3, WATER_SEARCH, 3 do
		local best, bestD = nil, math.huge
		local n = math.max(12, math.floor(r * 0.8))
		for i = 1, n do
			local a = (i / n) * math.pi * 2
			local q = p + Vector3.new(math.cos(a) * r, 0, math.sin(a) * r)
			local s = surfaceAt(q.X, q.Z, p.Y)
			if s then
				local bottom = workspace:Raycast(Vector3.new(q.X, s + 0.5, q.Z), Vector3.new(0, -30, 0), dryParams)
				if bottom and s - bottom.Position.Y >= WET_DEPTH + 0.3 and (not onTerrain or bottom.Instance:IsA("Terrain")) and math.abs(bottom.Position.Y - p.Y) < 25 then
					local d = (q - p).Magnitude
					if d < bestD then
						best, bestD = bottom.Position, d
					end
				end
			end
		end
		if best then
			-- (a little way past the edge, so it's really in)
			local dir = flatOf(best - p)
			local further = best + dir * 2.5
			local g = groundAt(further.X, further.Z, best.Y + 2)
			if g and depthAt(Vector3.new(further.X, g, further.Z)) >= WET_DEPTH then
				return Vector3.new(further.X, g, further.Z)
			end
			return best
		end
	end
	return nil
end
-- someone right by it (characters' root parts, horizontally and a little up or down)
local function someoneNear(p, dist)
	for _, pl in ipairs(Players:GetPlayers()) do
		local ch = pl.Character
		local root = ch and ch:FindFirstChild("HumanoidRootPart")
		if root and flatDist(root.Position, p) < dist and math.abs(root.Position.Y - p.Y) < 5 then
			return pl
		end
	end
	return nil
end

-- the baked clip (shared by every starfish)
local clipCache = {}
local function loadClip(ms)
	local key -- (a client may not read a script's Source: the clip is told apart by its length and frame count)
	local ok, data = pcall(require, ms)
	if not ok or not data then
		return nil
	end
	key = tostring(data.length) .. "|" .. tostring(data.frames)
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
	local clip = { length = data.length, count = data.frames, frames = frames }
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
	t = t % clip.length
	local f = t / clip.length * (clip.count - 1)
	local i0 = math.floor(f)
	return list[math.clamp(i0 + 1, 1, #list)]:Lerp(list[math.clamp(i0 + 2, 1, #list)], f - i0)
end

-- ============================================================================================
-- one starfish: returns its per-frame update, its body, its stop
-- ============================================================================================
local function startStar(model)
	-- (with streaming on, the model is there at once but its body only comes in as you get near: it waits for it)
	local body = model:FindFirstChildWhichIsA("MeshPart")
	while not body and model.Parent do
		task.wait(0.5)
		body = model:FindFirstChildWhichIsA("MeshPart")
	end
	if not body then
		return nil
	end
	local folder = model:WaitForChild("StarfishClips", 20)
	local walk = folder and folder:FindFirstChild("Walk") and loadClip(folder.Walk)
	if not walk then
		warn("StarfishBrain: " .. model:GetFullName() .. " is missing StarfishClips.Walk")
		return nil
	end
	-- its body sits this far above the ground; it never knocks players about (it's tiny and anchored)
	local BODY_UP = body.Size.Y / 2
	body.Anchored = true
	body.CanCollide = false
	-- the arms: each base bone and tip bone, the way the arm points, and the axis (in each bone's own space) that lifts it
	local arms = {}
	local restOf = {}
	for _, b in ipairs(body:GetDescendants()) do
		if b:IsA("Bone") then
			b.Transform = CFrame.identity
		end
	end
	for _, base in ipairs(body:GetChildren()) do
		if base:IsA("Bone") then
			local tip = base:FindFirstChildWhichIsA("Bone")
			if tip then
				local bp = body.CFrame:PointToObjectSpace(base.WorldPosition)
				local tp = body.CFrame:PointToObjectSpace(tip.WorldPosition)
				local dir = Vector3.new(tp.X, 0, tp.Z).Unit
				local axis = dir:Cross(Vector3.yAxis)
				local baseRest = body.CFrame:ToObjectSpace(base.WorldCFrame)
				local tipRest = body.CFrame:ToObjectSpace(tip.WorldCFrame)
				table.insert(arms, {
					base = base, tip = tip, dir = dir,
					baseAxis = baseRest:VectorToObjectSpace(axis),
					tipAxis = tipRest:VectorToObjectSpace(axis),
					lift = 0, liftV = 0,
				})
				restOf[base] = true
			end
		end
	end
	local allBones = {}
	for _, b in ipairs(body:GetDescendants()) do
		if b:IsA("Bone") then
			table.insert(allBones, b)
		end
	end

	-- where it was put: the ground under it (streaming: terrain comes in late - it waits for ground at its feet, not the
	-- baseplate far under the island)
	local start = body.Position - Vector3.new(0, BODY_UP, 0)
	do
		local deadline = os.clock() + 20
		while os.clock() < deadline do
			refreshIgnore()
			local hit = workspace:Raycast(start + Vector3.new(0, 3, 0), Vector3.new(0, -10, 0), dryParams)
			if hit and hit.Position.Y > start.Y - 4 then
				start = hit.Position
				break
			end
			task.wait(0.3)
		end
	end
	local yaw = body.CFrame - body.Position
	local position = start
	local up = Vector3.yAxis
	local tp = RaycastParams.new()
	tp.FilterType = Enum.RaycastFilterType.Include
	tp.FilterDescendantsInstances = { workspace.Terrain }
	local onTerrain = workspace:Raycast(start + Vector3.new(0, 2, 0), Vector3.new(0, -4, 0), tp) ~= nil

	local me = {
		state = "rest", left = rng:NextNumber(3, 12), home = nil, goal = nil, moveDir = nil,
		walkT = rng:NextNumber(0, walk.length), walkW = 0,
		hump = 0, clamp = 0, rise = 0,
		probeArm = nil, probeT = 0, probeLen = 0, probeNext = rng:NextNumber(PROBE_MIN, PROBE_MAX),
		clampUntil = 0, lastHit = model:GetAttribute("HitAt"),
		searchAt = 0, stuck = 0,
	}
	local function setState(s, left)
		me.state = s
		me.left = left or 0
	end
	local function wet()
		return depthAt(position) >= WET_DEPTH
	end
	-- a spot on the bottom near its home, under water
	local function wanderGoal()
		for _ = 1, 10 do
			local a = rng:NextNumber(0, math.pi * 2)
			local r = rng:NextNumber(2, ROAM)
			local c = me.home or position
			local q = c + Vector3.new(math.cos(a) * r, 0, math.sin(a) * r)
			local g = groundAt(q.X, q.Z, c.Y + 3)
			if g and depthAt(Vector3.new(q.X, g, q.Z)) >= WET_DEPTH and math.abs(g - c.Y) < 4 then
				return Vector3.new(q.X, g, q.Z)
			end
		end
		return nil
	end
	-- one step over the bottom / the ground: any slope a starfish can grip (it climbs rocks), not off a drop, not up a
	-- wall taller than itself in one go; in the water it keeps to the water
	local function step(dir, dist, keepWet)
		local nextP = position + dir * dist
		local g, n = groundAt(nextP.X, nextP.Z, position.Y + 1)
		if not g or n.Y < 0.2 or math.abs(g - position.Y) > math.max(0.6, dist * 3) then
			return false
		end
		local p = Vector3.new(nextP.X, g, nextP.Z)
		if keepWet and depthAt(p) < WET_DEPTH then
			return false
		end
		position = p
		return true
	end
	-- crawl toward the goal: the leading arm is the one pointing nearest the way it goes (no turning - a star has no
	-- front); held up, it tries a little to either side
	local function crawl(goal, speed, dt, keepWet)
		local to = Vector3.new(goal.X - position.X, 0, goal.Z - position.Z)
		if to.Magnitude < 0.25 then
			return true
		end
		local dir = to.Unit
		local dist = math.min(speed * dt, to.Magnitude)
		local moved = step(dir, dist, keepWet)
		if not moved then
			for _, a in ipairs({ 0.6, -0.6, 1.2, -1.2, 1.9, -1.9 }) do
				local d = CFrame.Angles(0, a, 0):VectorToWorldSpace(dir)
				if step(d, dist, keepWet) then
					moved, dir = true, d
					break
				end
			end
		end
		me.moveDir = moved and dir or nil
		me.stuck = moved and 0 or me.stuck + dt
		return false
	end

	local function update(dt)
		refreshIgnore()
		local hitAt = model:GetAttribute("HitAt")
		if hitAt ~= me.lastHit then
			me.lastHit = hitAt
			me.clampUntil = math.max(me.clampUntil, now + HIT_CLAMP)
		end
		-- disturbed: clamps down and keeps still
		if someoneNear(position, DISTURB_DIST) then
			me.clampUntil = math.max(me.clampUntil, now + rng:NextNumber(CLAMP_AFTER_MIN, CLAMP_AFTER_MAX))
		end
		local clamped = now < me.clampUntil
		local moving = false
		me.moveDir = nil
		local isWet = wet()
		if isWet and not me.home and me.state ~= "toWater" then
			me.home = position
		end

		if clamped then
			-- (clamped down it does nothing - it carries on with what it was doing once it lets go)
			me.state = me.state == "crawl" and "rest" or me.state
		elseif not isWet then
			-- out of the water: back to it (or, with none in reach, it stays put - still, waiting)
			if me.state ~= "toWater" then
				if now >= me.searchAt then
					me.searchAt = now + SEARCH_AGAIN
					me.goal = findWater(position, onTerrain)
					if me.goal then
						setState("toWater")
					end
				end
			end
			if me.state == "toWater" and me.goal then
				local arrived = crawl(me.goal, LAND_SPEED, dt, false)
				moving = me.moveDir ~= nil
				if arrived or me.stuck > 20 then
					me.goal = nil
					setState("rest", rng:NextNumber(5, 15))
				end
			end
		else
			me.left -= dt
			if me.state == "toWater" then
				-- (back in the water: on in to the spot it was making for, a little way past the edge - that's home)
				local arrived = not me.goal or crawl(me.goal, CRAWL_SPEED, dt, false)
				moving = me.moveDir ~= nil
				if arrived or me.stuck > 10 then
					me.home = position
					me.goal = nil
					setState("rest", rng:NextNumber(10, 25))
				end
			elseif me.state == "rest" then
				if me.left <= 0 then
					-- by day it mostly sits; at dusk and at night it's about
					local busy = night() and 0.85 or 0.35
					if rng:NextNumber() < busy then
						me.goal = wanderGoal()
						if me.goal then
							setState("crawl", rng:NextNumber(BOUT_MIN, BOUT_MAX))
						else
							setState("rest", 10)
						end
					elseif rng:NextNumber() < FEED_CHANCE then
						setState("feed", rng:NextNumber(FEED_MIN, FEED_MAX))
					else
						local lo, hi = REST_DAY_MIN, REST_DAY_MAX
						if night() then
							lo, hi = REST_NIGHT_MIN, REST_NIGHT_MAX
						end
						setState("rest", rng:NextNumber(lo, hi))
					end
				end
			elseif me.state == "crawl" then
				local arrived = crawl(me.goal, CRAWL_SPEED, dt, true)
				moving = me.moveDir ~= nil
				if arrived or me.left <= 0 or me.stuck > 6 then
					-- (it stops where it got to; often it feeds there)
					if rng:NextNumber() < FEED_CHANCE then
						setState("feed", rng:NextNumber(FEED_MIN, FEED_MAX))
					else
						local lo, hi = REST_DAY_MIN, REST_DAY_MAX
						if night() then
							lo, hi = REST_NIGHT_MIN, REST_NIGHT_MAX
						end
						setState("rest", rng:NextNumber(lo, hi))
					end
				end
			elseif me.state == "feed" then
				if me.left <= 0 then
					setState("rest", rng:NextNumber(REST_NIGHT_MIN, REST_NIGHT_MAX))
				end
			end
		end

		-- ---- the pose
		-- (the ground's tilt under it, eased)
		do
			local g, n = groundAt(position.X, position.Z, position.Y + 1)
			if g then
				up = up:Lerp(n, 1 - math.exp(-4 * dt))
			end
		end
		me.walkW = damp(me.walkW, moving and 1 or 0, moving and 2.5 or 2, dt)
		if me.walkW > 0.01 then
			me.walkT += dt * WALK_RATE * me.walkW
		end
		me.hump = damp(me.hump, me.state == "feed" and not clamped and 1 or 0, 0.8, dt)
		me.clamp = damp(me.clamp, clamped and 1 or 0, clamped and 6 or 1.5, dt)
		-- (an arm tip feeling about, now and then - not while clamped, humped or on the move)
		me.probeNext -= dt
		if not me.probeArm and me.probeNext <= 0 and not clamped and me.state ~= "feed" and not moving then
			me.probeArm = arms[rng:NextInteger(1, #arms)]
			me.probeT, me.probeLen = 0, rng:NextNumber(PROBE_LEN_MIN, PROBE_LEN_MAX)
			me.probeNext = rng:NextNumber(PROBE_MIN, PROBE_MAX)
		end
		local probeK = 0
		if me.probeArm then
			me.probeT += dt
			probeK = smooth(me.probeT / 1.2) * (1 - smooth((me.probeT - me.probeLen) / 1.2))
			if clamped or moving or me.state == "feed" then
				me.probeLen = math.min(me.probeLen, me.probeT)
			end
			if me.probeT > me.probeLen + 1.2 then
				me.probeArm = nil
			end
		end
		-- (the leading arm while it crawls: the one pointing nearest the way it goes, tip up)
		local lead = nil
		if me.moveDir then
			local localDir = yaw:VectorToObjectSpace(me.moveDir)
			local best = -2
			for _, a in ipairs(arms) do
				local dot = a.dir:Dot(Vector3.new(localDir.X, 0, localDir.Z).Unit)
				if dot > best then
					best, lead = dot, a
				end
			end
		end
		for _, a in ipairs(arms) do
			local goal = (a == lead and 1 or 0)
			a.lift = damp(a.lift, goal, 3, dt)
		end
		-- the bones: the walk (toned down, eased in and out), then the poses on top
		local w = me.walkW * WALK_WEIGHT
		for _, b in ipairs(allBones) do
			b.Transform = w > 0.001 and CFrame.identity:Lerp(sample(walk, me.walkT, b.Name), w) or CFrame.identity
		end
		for _, a in ipairs(arms) do
			local sway = (a == me.probeArm) and math.sin(me.probeT * 2.2) * 0.12 or 0
			local baseA = me.hump * HUMP_BASE + me.clamp * CLAMP_BASE + (a == me.probeArm and probeK * PROBE_BASE or 0) + a.lift * LEAD_BASE
			local tipA = me.hump * HUMP_TIP + me.clamp * CLAMP_TIP + (a == me.probeArm and probeK * (PROBE_TIP + sway) or 0) + a.lift * LEAD_TIP
			a.base.Transform = CFrame.fromAxisAngle(a.baseAxis, baseA) * a.base.Transform
			a.tip.Transform = CFrame.fromAxisAngle(a.tipAxis, tipA) * a.tip.Transform
		end
		-- the body: on the ground (raised in the middle when humped over its food, pressed down when clamped), tilted
		-- with the ground, never turned
		local u = up.Magnitude > 1e-3 and up.Unit or Vector3.yAxis
		local look = yaw.LookVector
		local fwd = (look - u * look:Dot(u))
		fwd = fwd.Magnitude > 1e-3 and fwd.Unit or Vector3.new(0, 0, -1)
		local lift = BODY_UP + me.hump * HUMP_RISE - me.clamp * 0.02
		body.CFrame = CFrame.lookAt(position + u * lift, position + u * lift + fwd, u)
		local doing = (clamped and "clamped" or me.state) .. (isWet and "" or ":dry")
		if me.doing ~= doing then
			me.doing = doing
			model:SetAttribute("Doing", doing)
		end
	end

	local function stop()
		for _, b in ipairs(allBones) do
			if b.Parent then
				b.Transform = CFrame.identity
			end
		end
	end
	return update, body, stop
end

-- ============================================================================================
-- every starfish from one loop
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
		local ok, update, root, stop = pcall(startStar, m)
		if not ok then
			warn("StarfishBrain: " .. m:GetFullName() .. ": " .. tostring(update))
		end
		if ok and update and m.Parent and running[m] == token then
			running[m] = { update = update, root = root, stop = stop, acc = 0, stagger = rng:NextInteger(0, 7) }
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
local function stopStar(m)
	local c = running[m]
	running[m] = nil
	if c and c.stop then
		c.stop()
	end
end
for _, m in ipairs(CollectionService:GetTagged("Starfish")) do
	tryStart(m)
end
CollectionService:GetInstanceAddedSignal("Starfish"):Connect(tryStart)
CollectionService:GetInstanceRemovedSignal("Starfish"):Connect(stopStar)
-- (UPDATE 140: this screen takes the starfishs over - each starts again from where it is now, AnimalSync)
AnimalSync.onGain("Starfish", function()
	for m in pairs(running) do
		stopStar(m)
		AnimalSync.cleanLocal(m)
	end
	for _, m in ipairs(CollectionService:GetTagged("Starfish")) do
		tryStart(m)
	end
end)

-- (a starfish whose body streamed out stops; when it streams back in - or comes in late - it starts again)
local rescanAt = 2
local frame = 0
RunService.PreRender:Connect(function(dt)
	frame += 1
	now += math.min(dt, 0.5)
	rescanAt -= dt
	if rescanAt <= 0 then
		rescanAt = 2
		for _, m in ipairs(CollectionService:GetTagged("Starfish")) do
			if not running[m] and m:FindFirstChildWhichIsA("MeshPart") then
				tryStart(m)
			end
		end
	end
	local camera = workspace.CurrentCamera
	local camPos = camera and camera.CFrame.Position or Vector3.zero
	-- (UPDATE 140: only on the screen that runs this species - AnimalSync; the LOD by the nearest player too, not just
	-- this camera: it runs them for everyone)
	local syncOwned = AnimalSync.owns("Starfish")
	for m, c in pairs(running) do
		if c.update then
			if not m.Parent or not c.root.Parent then
				stopStar(m)
			elseif syncOwned then
				local d = AnimalSync.near(c.root.Position, camPos)
				local every = d < LOD_NEAR and 1 or (d < LOD_MID and 3 or (d < LOD_FAR and 8 or 0))
				c.acc += dt
				if every == 0 then
					c.acc = 0
				elseif (frame + c.stagger) % every == 0 then
					local ok, err = pcall(c.update, math.min(c.acc, 0.5))
					c.acc = 0
					if not ok then
						warn("StarfishBrain: " .. m:GetFullName() .. ": " .. tostring(err))
						stopStar(m)
					end
				end
			end
		end
	end
end)
