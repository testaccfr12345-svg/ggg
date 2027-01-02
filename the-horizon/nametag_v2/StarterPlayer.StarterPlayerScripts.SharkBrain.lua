-- SharkBrain: ONE client script that runs every shark in the game (CollectionService tag "Shark").
-- Put it in StarterPlayer > StarterPlayerScripts as a LocalScript. Each shark model (SKM_Shark_Rig) needs its SharkClips
-- folder (the baked Swim and Attack). The server side is SharkServer (the bite's damage, the Hit event for weapons).
--
-- How sharks live (sources + footage, 2026-11-20 - white sharks from a police helicopter, from a cage-diving boat, from
-- below at a bait):
--  * they never stop swimming: a slow cruise (a white shark ~1 m/s, a lazy tail beat ~0.4 a second), long smooth
--    banked curves, the body bending into a turn head first; often "yo-yo" diving - gliding down without beating the
--    tail, then swimming back up.
--  * "knifing": cruising right at the surface with the dorsal fin (and the tip of the tail) cutting the water - most
--    at dawn and dusk, when prey is silhouetted against the surface.
--  * circling: they look things over by going round them, passing close, again and again - boats, people, anything new
--    - then mostly lose interest and leave. Unknown things get mouthed: a test bite.
--  * hunting: from below and behind, a burst of speed (~7 m/s, the tail beating fast), a bite - then off, waiting.
--  * most active at dawn, dusk and night.
--  * hurt (hit on the snout), they bolt.
-- The user's call (after a playtest, 2026-11-20): quicker than a real one's lazy cruise (it has to look fast next to
-- players), the fin out at the surface most of the time, and it really hunts swimmers - circling, then attack after
-- attack while they stay in its water. Boats it still only circles, then loses interest.
-- Then (2nd playtest): solid (players can't swim into it), faster still, a harder bite, and bite after bite - it lets go,
-- pulls back, comes again - until they die or get out of the water.

local RunService = game:GetService("RunService")
-- (UPDATE 140, 2026-12-06: one screen runs each species, the others show it - ReplicatedStorage.AnimalSync. What this
-- script makes on an animal is tagged (`Instance`), so a restart can clear it)
local AnimalSync = require(game:GetService("ReplicatedStorage"):WaitForChild("AnimalSync"))
local Instance = AnimalSync.instances
-- (keeps out of every other animal's body, of any kind - AnimalSpace, 2026-11-29)
local Space = require(game:GetService("ReplicatedStorage"):WaitForChild("AnimalSpace"))
local Players = game:GetService("Players")
local CollectionService = game:GetService("CollectionService")
local Lighting = game:GetService("Lighting")
local localPlayer = Players.LocalPlayer

-- ============================================================================================
-- tunables
-- ============================================================================================
-- swimming (studs/s - the 16-stud model is a ~4.5 m white shark). Quicker than a real one's lazy ~1 m/s, so it looks
-- like the fast fish it is next to players (who swim at 16): the cruise (each stretch picks a pace in between), going
-- round someone / a boat, closing in on someone, the burst of an attack, bolting after being hit
local CRUISE_MIN, CRUISE_MAX = 12, 15
local INVESTIGATE_SPEED = 17
local BOAT_SPEED = 13
local CHASE_SPEED = 27
local RUSH_SPEED = 48
local BOLT_SPEED = 32
-- the slowest it ever goes (it never stops - it has to keep swimming)
local MIN_SPEED = 6
-- turning (radians/s): cruising, going round something, an attack; banking into a turn (radians of roll per rad/s
-- of turn) and the most it banks
local TURN_CRUISE, TURN_INVESTIGATE, TURN_RUSH = 0.85, 1.5, 2.3
local BANK = 0.9
local BANK_MAX = 0.6
-- climbing and sinking (studs/s): swimming up, the glide down of a yo-yo dive (no tail beats)
local CLIMB_SPEED = 4
local GLIDE_SINK = 2.5
-- depth: its middle at least this far above the bottom, at least this far under the surface swimming normally; knifing,
-- its middle this far under the surface (the dorsal fin's triangle ~1.3 studs out of the water, the back just under)
local BOTTOM_CLEAR = 4
local SURFACE_CLEAR = 3.5
local KNIFE_DEPTH = 1.5
-- what it does on its own: the chance (per new stretch) of knifing at the surface with the fin out (by day / at dawn
-- and dusk / at night) and for how long (s); of swimming in circles (laps, radius studs; this often at the surface, fin
-- out); of a yo-yo dive
local KNIFE_DAY, KNIFE_TWILIGHT, KNIFE_NIGHT = 0.5, 0.8, 0.5
local KNIFE_MIN, KNIFE_MAX = 25, 60
local CIRCLE_CHANCE = 0.2
local CIRCLE_LAPS_MIN, CIRCLE_LAPS_MAX = 1, 3
local CIRCLE_R_MIN, CIRCLE_R_MAX = 14, 24
local CIRCLE_SURFACE = 0.6
local YOYO_CHANCE = 0.35
-- people: it notices someone in or on the water within NOTICE studs (further at night)
local NOTICE = 100
-- someone on a boat (standing on something floating at the surface, or sitting in a seat): it comes over and circles
-- them BOAT_LAPS_MIN-MAX times, the circle tightening from BOAT_R_FAR to BOAT_R_NEAR, mostly at the surface with the fin
-- out - then it loses interest and leaves them be BOAT_BORED_MIN-MAX s
local BOAT_LAPS_MIN, BOAT_LAPS_MAX = 2, 4
local BOAT_R_FAR, BOAT_R_NEAR = 22, 12
local BOAT_BORED_MIN, BOAT_BORED_MAX = 90, 180
-- someone swimming: it hunts them. It closes in and goes round them (the circle tightening from SWIM_R_FAR to
-- SWIM_R_NEAR; at the surface with the fin out if they're up there) ATTACK_FIRST s, then attacks: too close for a run at
-- them, it first peels off to RUSH_OUT studs away and drops RUSH_BELOW under them; it turns, and comes at them in a
-- burst - the bite (the snout within BITE_REACH; the damage is SharkServer's), the head shaking SHAKE_TIME s - lets go,
-- pulls back, and comes round again, the next attack ATTACK_AGAIN s later: bite after bite until they die or get out of
-- its water (sooner if they splash about, if they're hurt, at night)
local SWIM_R_FAR, SWIM_R_NEAR = 16, 9
local ATTACK_FIRST_MIN, ATTACK_FIRST_MAX = 2, 4
local ATTACK_AGAIN_MIN, ATTACK_AGAIN_MAX = 0.8, 2
local RUSH_OUT = 28
local RUSH_BELOW = 6
local BITE_REACH = 4.5
local SHAKE_TIME = 0.8
-- hit by a weapon: it bolts away this long (s) and leaves that player be a while
local BOLT_TIME = 4
local HIT_BORED = 30
-- the swim clip's pace: the tail-beat rate goes with speed (rate 1 = one beat in 3.6 s)
local SWIM_RATE_BASE, SWIM_RATE_PER_SPEED, SWIM_RATE_MAX = 0.4, 0.22, 8
-- the body bending into a turn (radians of bend per rad/s of turn, head to tail)
local BEND = 0.5
-- updates by camera distance
local LOD_NEAR, LOD_MID, LOD_FAR = 200, 400, 700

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
local function signedAngle(from, to)
	return math.atan2(from:Cross(to).Y, from:Dot(to))
end
local function rotateFlat(v, a)
	return CFrame.Angles(0, a, 0):VectorToWorldSpace(v)
end
local function hour()
	return Lighting.ClockTime
end
local function twilight()
	local h = hour()
	return (h >= 5 and h < 8) or (h >= 17.5 and h < 20.5)
end
local function night()
	local h = hour()
	return h >= 20.5 or h < 5
end
-- rays past every shark and every character
local dryParams = RaycastParams.new()
dryParams.FilterType = Enum.RaycastFilterType.Exclude
dryParams.IgnoreWater = true
local wetParams = RaycastParams.new()
wetParams.FilterType = Enum.RaycastFilterType.Exclude
wetParams.IgnoreWater = false
local floorParams = RaycastParams.new() -- (the bottom under the surface: as dryParams, the raft seen through)
floorParams.FilterType = Enum.RaycastFilterType.Exclude
floorParams.IgnoreWater = true
local ignoreAt = 0
local function refreshIgnore()
	if now < ignoreAt then
		return
	end
	ignoreAt = now + 1
	local list = {}
	for _, m in ipairs(CollectionService:GetTagged("Shark")) do
		table.insert(list, m)
	end
	-- (and the orcas sharing its water: their bodies aren't the bottom, the surface or a wall)
	for _, m in ipairs(CollectionService:GetTagged("Orca")) do
		table.insert(list, m)
	end
	for _, p in ipairs(Players:GetPlayers()) do
		if p.Character then
			table.insert(list, p.Character)
		end
	end
	dryParams.FilterDescendantsInstances = list
	-- (2026-12-05, user: "lag when im near raft": the raft and what's built on it are neither the surface nor the bottom -
	-- the surface ray stopped on them (no water here) and the bottom ray on its logs (shallow), so beside the raft every
	-- way looked blocked and the way round it was searched again each frame, dozens of rays. They're seen through for
	-- those two now; walls are still walls)
	local raftsToo = table.clone(list)
	for _, r in ipairs(CollectionService:GetTagged("Raft")) do
		table.insert(raftsToo, r)
	end
	local builds = workspace:FindFirstChild("Buildings")
	if builds then
		table.insert(raftsToo, builds)
	end
	floorParams.FilterDescendantsInstances = raftsToo
	wetParams.FilterDescendantsInstances = raftsToo
end
-- the water over x, z: its surface (nil = no water) and the bottom under it (the first solid thing)
local function waterAt(x, z, nearY)
	local top = workspace:Raycast(Vector3.new(x, nearY + 60, z), Vector3.new(0, -120, 0), wetParams)
	if not top or top.Material ~= Enum.Material.Water then
		return nil
	end
	local s = top.Position.Y
	local bottom = workspace:Raycast(Vector3.new(x, s - 0.2, z), Vector3.new(0, -200, 0), floorParams)
	return s, bottom and bottom.Position.Y or (s - 200)
end
-- someone in the water / on a boat
local function swimming(ch)
	local hum = ch:FindFirstChildOfClass("Humanoid")
	return hum ~= nil and hum:GetState() == Enum.HumanoidStateType.Swimming
end
local function onBoat(ch, surfaceY)
	local hum = ch:FindFirstChildOfClass("Humanoid")
	local root = ch:FindFirstChild("HumanoidRootPart")
	if not hum or not root or hum.Health <= 0 then
		return false
	end
	if hum.SeatPart then
		return true
	end
	-- (standing on something - a raft, a boat - floating at the surface out on the water)
	local h = root.Position.Y - surfaceY
	return h > 0 and h < 9 and hum.FloorMaterial ~= Enum.Material.Air and hum.FloorMaterial ~= Enum.Material.Water and hum:GetState() ~= Enum.HumanoidStateType.Swimming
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

-- the bite: reported by the bitten player's own client (the server checks it) - and a short shake of the camera
local shake = 0
-- (UPDATE 140: player = who's bitten; another player's goes to their own screen, which sends it - AnimalSync, no
-- shake here)
local function sendBite(model, player)
	local remote = model:FindFirstChild("Strike")
	local body = model:FindFirstChildWhichIsA("MeshPart")
	local other = player and player ~= game:GetService("Players").LocalPlayer and player or nil
	-- (a shield facing it takes it - ShieldRule: no shake; the server is told which way it came)
	local okRule, rule = pcall(require, game:GetService("ReplicatedStorage"):FindFirstChild("ShieldRule"))
	local shielded, way = false, nil
	if okRule and body then
		shielded, way = rule.check((other or game:GetService("Players").LocalPlayer).Character, body.Position)
	end
	if other then
		if remote and remote:IsA("RemoteEvent") then
			AnimalSync.strike(other, remote, "bite", way)
		end
		return
	end
	if not shielded then
		shake = 1
	end
	if remote and remote:IsA("RemoteEvent") then
		remote:FireServer("bite", way)
	end
end
pcall(function()
	RunService:BindToRenderStep("SharkBiteShake", Enum.RenderPriority.Camera.Value + 1, function(dt)
		if shake <= 0 then
			return
		end
		local cam = workspace.CurrentCamera
		local k = shake * shake
		local t = os.clock() * 30
		cam.CFrame *= CFrame.Angles(math.noise(t, 0) * k * 0.05, math.noise(0, t) * k * 0.05, math.noise(t, t) * k * 0.03)
		shake = math.max(0, shake - dt * 2.2)
	end)
end)

-- ============================================================================================
-- one shark
-- ============================================================================================
local function startShark(model)
	-- (with streaming on, the model is there at once but its body only comes in as you get near: it waits for it)
	local body = model:FindFirstChildWhichIsA("MeshPart")
	while not body and model.Parent do
		task.wait(0.5)
		body = model:FindFirstChildWhichIsA("MeshPart")
	end
	if not body then
		return nil
	end
	local folder = model:WaitForChild("SharkClips", 20)
	local swim = folder and folder:FindFirstChild("Swim") and loadClip(folder.Swim)
	local attack = folder and folder:FindFirstChild("Attack") and loadClip(folder.Attack)
	if not swim or not attack then
		warn("SharkBrain: " .. model:GetFullName() .. " is missing SharkClips.Swim / Attack")
		return nil
	end
	body.Anchored = true
	-- (solid: players can't swim into it - its hitbox is the mesh's own shape, PreciseConvexDecomposition)
	body.CanCollide = true
	local bones, boneList = {}, {}
	for _, b in ipairs(body:GetDescendants()) do
		if b:IsA("Bone") then
			b.Transform = CFrame.identity
			bones[b.Name] = b
			table.insert(boneList, b)
		end
	end
	-- the spine (head to tail) and, for each spine bone, the axis (in its own space) that bends it sideways
	local spine = {}
	for i, n in ipairs({ "joint2", "joint3", "joint4", "joint5", "joint6", "joint7", "joint8" }) do
		local b = bones[n]
		if b then
			local rest = body.CFrame:ToObjectSpace(b.WorldCFrame)
			table.insert(spine, { bone = b, axis = rest:VectorToObjectSpace(Vector3.yAxis), share = i / 7 })
		end
	end
	local snout = bones.joint29 or bones.joint1
	local rootBone = bones.joint1

	refreshIgnore()
	-- where it was put: in water? (one put on dry land - the test baseplate - just stays where it is, tail moving now and
	-- then: it can't go anywhere)
	local start = body.Position
	local surfaceY, bottomY = waterAt(start.X, start.Z, start.Y)
	local inWater = surfaceY ~= nil and surfaceY - bottomY > BOTTOM_CLEAR + SURFACE_CLEAR - 2
	local home = AnimalSync.home(model, start) -- (UPDATE 140: its home from its first start, on any screen)
	-- its water: a coarse map of the water round where it was put (cells deep enough for it), worked out once
	local cells = {}
	if inWater then
		local count = 0
		for dx = -200, 200, 8 do
			for dz = -200, 200, 8 do
				-- (a few hundred cells a frame: ~5,000 rays in one frame was a stall at join - 2026-11-29)
				count += 1
				if count % 300 == 0 then
					task.wait()
				end
				local s, b = waterAt(start.X + dx, start.Z + dz, surfaceY)
				if s and math.abs(s - surfaceY) < 3 and s - b >= BOTTOM_CLEAR + SURFACE_CLEAR + 1 then
					table.insert(cells, Vector3.new(start.X + dx, s, start.Z + dz))
				end
			end
		end
	end
	local position = inWater and Vector3.new(start.X, math.clamp(start.Y, bottomY + BOTTOM_CLEAR, surfaceY - KNIFE_DEPTH), start.Z) or start
	local heading = flatOf(body.CFrame.LookVector)
	local speed = CRUISE_MIN
	local vy = 0
	local roll, pitch, turnRate = 0, 0, 0

	local me = {
		state = "cruise", left = rng:NextNumber(10, 25), goal = nil, depthGoal = nil, pace = CRUISE_MIN,
		swimT = rng:NextNumber(0, swim.length), attackT = nil, attackW = 0, glide = 0,
		target = nil, laps = 0, lapAngle = 0, circleC = nil, circleR = 15, circleDir = 1,
		attackIn = 0, bored = {}, lastHit = model:GetAttribute("HitAt"), bitten = false,
	}
	-- a spot somewhere out in its water, well away from where it is
	local function farCell(minD)
		for _ = 1, 20 do
			local c = cells[rng:NextInteger(1, math.max(1, #cells))]
			if c and flatDist(c, position) >= minD then
				return c
			end
		end
		return cells[rng:NextInteger(1, math.max(1, #cells))]
	end
	-- a new stretch of its own: a cruise to somewhere (at some depth - or knifing at the surface), a yo-yo dive, circles
	local function newStretch()
		local knife = night() and KNIFE_NIGHT or (twilight() and KNIFE_TWILIGHT or KNIFE_DAY)
		me.pace = rng:NextNumber(CRUISE_MIN, CRUISE_MAX) * ((night() or twilight()) and 1.15 or 1)
		local r = rng:NextNumber()
		if r < CIRCLE_CHANCE then
			me.state = "circle"
			me.laps = rng:NextInteger(CIRCLE_LAPS_MIN, CIRCLE_LAPS_MAX)
			me.circleR = rng:NextNumber(CIRCLE_R_MIN, CIRCLE_R_MAX)
			me.circleDir = rng:NextNumber() < 0.5 and -1 or 1
			-- (round a spot off to its side, so it swings straight into the circle)
			me.circleC = position + rotateFlat(heading, me.circleDir * math.pi / 2) * me.circleR
			me.lapAngle = 0
			me.prevRel = nil
			me.depthGoal = rng:NextNumber() < CIRCLE_SURFACE and "surface" or "mid"
		elseif rng:NextNumber() < knife then
			me.state = "knife"
			me.left = rng:NextNumber(KNIFE_MIN, KNIFE_MAX)
			me.goal = farCell(40)
			me.depthGoal = "surface"
		else
			me.state = "cruise"
			me.left = rng:NextNumber(20, 45)
			me.goal = farCell(35)
			me.depthGoal = rng:NextNumber() < YOYO_CHANCE and "yoyo" or (rng:NextNumber() < 0.5 and "mid" or "deep")
			me.yoyoDown = true
		end
	end
	newStretch()

	-- the depth (its middle's height) it wants right now
	local function wantY(s, b)
		local top = s - SURFACE_CLEAR
		local low = b + BOTTOM_CLEAR
		if low > top then
			return (low + top) / 2
		end
		local g = me.depthGoal
		if g == "surface" then
			return s - KNIFE_DEPTH
		elseif g == "deep" then
			return low + 1
		elseif g == "yoyo" then
			-- (glides down to near the bottom, then swims back up near the surface, and again)
			if me.yoyoDown and position.Y <= low + 1.5 then
				me.yoyoDown = false
			elseif not me.yoyoDown and position.Y >= top - 0.5 then
				me.yoyoDown = true
			end
			return me.yoyoDown and low or top
		elseif typeof(g) == "number" then
			return math.clamp(g, low, s - KNIFE_DEPTH)
		end
		return (low + top) / 2
	end
	-- steering: head for the goal, turning no faster than the turn rate; the water ahead looked at - shallow water,
	-- the shore, anything solid at its depth: it bends away early (to the side with more room). (maxLook: going at
	-- someone, it looks no further than them - the shore behind them isn't in its way)
	local function steer(goal, turnMax, dt, maxLook)
		local want = flatOf(goal - position)
		local look = math.min(6 + speed * 1.6, math.max(8, maxLook or math.huge))
		local function clear(dir, dist)
			local p = position + dir * dist
			local s, b = waterAt(p.X, p.Z, position.Y)
			if not s or s - b < BOTTOM_CLEAR + 2.5 then
				return false
			end
			if workspace:Raycast(position, dir * dist, dryParams) then
				return false
			end
			return true
		end
		if not clear(want, look) then
			local best, bestScore = nil, -math.huge
			for _, a in ipairs({ 0.4, -0.4, 0.8, -0.8, 1.3, -1.3, 1.9, -1.9, 2.6, -2.6 }) do
				local d = rotateFlat(want, a)
				if clear(d, look) then
					local score = -math.abs(a) + d:Dot(heading) * 0.5
					if score > bestScore then
						best, bestScore = d, score
					end
				end
			end
			want = best or -heading
		end
		local angle = signedAngle(heading, want)
		local step = math.clamp(angle, -turnMax * dt, turnMax * dt)
		turnRate = damp(turnRate, step / math.max(dt, 1e-3), 4, dt)
		heading = rotateFlat(heading, step)
	end
	-- interest in the people about: who's in or on its water, nearest first (not those it's left be)
	local function personAbout(s)
		local best, bestD = nil, NOTICE * (night() and 1.2 or 1)
		for _, p in ipairs(Players:GetPlayers()) do
			local ch = p.Character
			local root = ch and ch:FindFirstChild("HumanoidRootPart")
			local hum = ch and ch:FindFirstChildOfClass("Humanoid")
			if root and hum and hum.Health > 0 and not (me.bored[p] and now < me.bored[p]) then
				local d = (root.Position - position).Magnitude
				if d < bestD then
					local ws = waterAt(root.Position.X, root.Position.Z, root.Position.Y)
					if ws and math.abs(ws - s) < 4 then
						local kind = swimming(ch) and "swimmer" or (onBoat(ch, ws) and "boat" or nil)
						if kind then
							best, bestD = { player = p, character = ch, root = root, kind = kind }, d
						end
					end
				end
			end
		end
		return best
	end
	local function leaveBe(p, s)
		me.bored[p] = now + s
		me.target = nil
		newStretch()
		me.goal = farCell(50)
		me.state = "cruise"
		me.left = rng:NextNumber(25, 45)
	end

	-- one step: where it gets to (kept between the bottom and the surface - easing down, never lifted more than a little
	-- in one step), or nil: no water there, or the bottom rising there like a wall
	local function stepTo(p, rushing, dt)
		local ns, nb = waterAt(p.X, p.Z, p.Y)
		if not ns then
			return nil
		end
		local maxY = me.depthGoal == "surface" and (ns - KNIFE_DEPTH) or (ns - (rushing and 0.8 or 1.2))
		local floor = nb + BOTTOM_CLEAR * 0.8
		if floor > maxY or floor - p.Y > math.max(0.3, flatDist(p, position) * 0.45) then
			return nil
		end
		return Vector3.new(p.X, math.clamp(p.Y, floor, math.max(maxY, p.Y - 3 * dt)), p.Z)
	end

	local function update(dt)
		refreshIgnore()
		if not inWater then
			-- (out of the water: it lies there; now and then a slow sweep of the tail)
			me.swimT += dt * 0.15
			for _, b in ipairs(boneList) do
				b.Transform = CFrame.identity:Lerp(sample(swim, me.swimT, b.Name), 0.3)
			end
			return
		end
		local s, b = waterAt(position.X, position.Z, position.Y)
		if not s then
			-- (somehow over no water: back toward home)
			s, b = surfaceY, bottomY
			me.goal = home
		end
		-- hit by a weapon: it bolts
		local hitAt = model:GetAttribute("HitAt")
		if hitAt ~= me.lastHit then
			me.lastHit = hitAt
			local id = model:GetAttribute("HitBy")
			local p = typeof(id) == "number" and Players:GetPlayerByUserId(id) or nil
			if p then
				me.bored[p] = now + HIT_BORED
			end
			me.state = "bolt"
			me.left = BOLT_TIME
			me.target = nil
			me.goal = farCell(60)
			me.depthGoal = "deep"
		end
		-- someone about in or on its water
		if me.state ~= "bolt" and me.state ~= "rush" and not me.target and now >= (me.scanAt or 0) then
			me.scanAt = now + 0.4
			local p = personAbout(s)
			if p then
				me.target = p
				me.state = p.kind == "boat" and "boat" or "investigate"
				me.laps = p.kind == "boat" and rng:NextInteger(BOAT_LAPS_MIN, BOAT_LAPS_MAX) or rng:NextInteger(1, 3)
				me.lapAngle = 0
				me.prevRel = nil
				me.circleDir = rng:NextNumber() < 0.5 and -1 or 1
				me.attackIn = rng:NextNumber(ATTACK_FIRST_MIN, ATTACK_FIRST_MAX)
			end
		end

		-- ---- the states
		local targetSpeed, turnMax = me.pace, TURN_CRUISE
		me.left -= dt
		if me.target then
			local t = me.target
			local ok = t.player.Parent == Players and t.character.Parent and t.root.Parent and t.character:FindFirstChildOfClass("Humanoid") and t.character:FindFirstChildOfClass("Humanoid").Health > 0
			local tp = ok and t.root.Position
			local ws = ok and waterAt(tp.X, tp.Z, tp.Y)
			local still = ok and ws and (swimming(t.character) and "swimmer" or (onBoat(t.character, ws) and "boat" or nil))
			if not still or (tp - position).Magnitude > NOTICE * 1.6 then
				-- (they've left the water / gone: it loses interest)
				me.target = nil
				newStretch()
			else
				t.kind = still
				if me.state ~= "rush" or still == "boat" then
					me.state = still == "boat" and "boat" or "investigate"
				end
			end
		end
		local t = me.target
		if t and me.state == "boat" then
			-- round a boat: the circle tightening lap by lap, at the surface with the fin out, a pass under now and then -
			-- then it loses interest
			local tp = t.root.Position
			local lapsTotal = math.max(1, me.laps)
			local progress = math.clamp(me.lapAngle / (2 * math.pi * lapsTotal), 0, 1)
			local R = BOAT_R_FAR + (BOAT_R_NEAR - BOAT_R_FAR) * progress
			local d = flatDist(tp, position)
			local rel = flatOf(position - tp)
			if d > R + 12 then
				-- (still coming over: straight for them, swinging wide as it arrives)
				steer(tp + rotateFlat(rel, me.circleDir * 0.9) * R, TURN_INVESTIGATE, dt, d + 6)
				targetSpeed = INVESTIGATE_SPEED
			else
				-- (going round: aims at a point a little ahead round the circle)
				steer(tp + rotateFlat(rel, me.circleDir * -0.45) * R, TURN_INVESTIGATE * 1.3, dt, d + 6)
				targetSpeed = BOAT_SPEED
				me.lapAngle += math.abs(signedAngle(me.prevRel or rel, rel))
			end
			me.prevRel = rel
			me.depthGoal = (math.floor(me.lapAngle / math.pi) % 3 == 2) and (s - SURFACE_CLEAR - 2) or "surface"
			if me.lapAngle >= 2 * math.pi * lapsTotal then
				-- (looked it over: not food - it loses interest)
				leaveBe(t.player, rng:NextNumber(BOAT_BORED_MIN, BOAT_BORED_MAX))
			end
		elseif t and me.state == "investigate" then
			-- a swimmer: it closes in fast, then goes round them - at the surface with the fin out if they're up there, at
			-- their depth if they're down - sizing them up a few seconds; then it attacks
			local tp = t.root.Position
			local d = flatDist(tp, position)
			local rel = flatOf(position - tp)
			local R = SWIM_R_FAR + (SWIM_R_NEAR - SWIM_R_FAR) * math.clamp(me.lapAngle / math.pi, 0, 1)
			if d > R + 10 then
				steer(tp + rotateFlat(rel, me.circleDir * 0.9) * R, TURN_INVESTIGATE, dt, d + 6)
				targetSpeed = CHASE_SPEED
			else
				steer(tp + rotateFlat(rel, me.circleDir * -0.45) * R, TURN_INVESTIGATE * 1.4, dt, d + 6)
				targetSpeed = INVESTIGATE_SPEED
				me.lapAngle += math.abs(signedAngle(me.prevRel or rel, rel))
			end
			me.prevRel = rel
			me.depthGoal = tp.Y > s - 5 and "surface" or tp.Y
			local hum = t.character:FindFirstChildOfClass("Humanoid")
			local hp = hum and hum.MaxHealth > 0 and hum.Health / hum.MaxHealth or 1
			local v = t.root.AssemblyLinearVelocity
			local splash = math.clamp(Vector3.new(v.X, 0, v.Z).Magnitude / 12, 0, 1.5)
			me.attackIn -= dt * (1 + splash * 0.5 + (hp < 0.5 and 0.5 or 0) + (night() and 0.3 or 0))
			if me.attackIn <= 0 and d < R + 8 then
				me.state = "rush"
				me.rushPhase = d >= RUSH_OUT * 0.6 and "turn" or "out"
				me.bitten = false
				me.left = 4
			end
		elseif t and me.state == "rush" then
			-- the attack: it peels off and drops below them, turns, and comes at them in a burst (from below if there's
			-- room); the jaws open as it closes, it bites and shakes its head, lets go and swims on past - then round again
			local tp = t.root.Position
			local v = t.root.AssemblyLinearVelocity
			local d = flatDist(tp, position)
			local reach = (snout.TransformedWorldCFrame.Position - tp).Magnitude
			local low = b + BOTTOM_CLEAR
			local phase = me.rushPhase
			if phase == "out" then
				-- (away from them and down, for room to come at them)
				steer(tp + rotateFlat(flatOf(position - tp), me.circleDir * 0.5) * (RUSH_OUT + 8), TURN_INVESTIGATE * 1.4, dt)
				targetSpeed = INVESTIGATE_SPEED
				me.depthGoal = math.max(low, tp.Y - RUSH_BELOW)
				if d >= RUSH_OUT or me.left <= 0 then
					me.rushPhase = "turn"
					me.left = 3
				end
			elseif phase == "turn" then
				-- (round to face them, slowing for the turn)
				steer(tp, TURN_RUSH * 1.5, dt, d + 4)
				targetSpeed = 12
				me.depthGoal = math.max(low, tp.Y - RUSH_BELOW)
				if heading:Dot(flatOf(tp - position)) > 0.92 or me.left <= 0 then
					me.rushPhase = "charge"
					me.left = 3
				end
			elseif phase == "charge" then
				-- (the burst, leading them a little; up at them; the jaws open as it closes)
				local aim = tp + Vector3.new(v.X, 0, v.Z) * math.clamp(d / math.max(speed, 8), 0, 0.5)
				steer(aim, reach < 10 and TURN_RUSH * 2.5 or TURN_RUSH, dt, d + 4)
				targetSpeed = RUSH_SPEED
				me.depthGoal = tp.Y - 0.5
				if not me.attackT and reach < BITE_REACH + speed * 0.3 then
					me.attackT = 0
				end
				if me.attackT and me.attackT > 0.05 and reach < BITE_REACH then
					-- the bite: the hit stops it short; the head shakes
					me.bitten = true
					me.rushPhase = "bite"
					me.shakeT = 0
					speed = math.min(speed, 12)
					targetSpeed = 0
					if t.player then -- (UPDATE 140: any player - sendBite relays another's, AnimalSync)
						sendBite(model, t.player)
					end
				elseif (me.attackT and me.attackT > 0.7) or me.left <= 0 or (d > 6 and heading:Dot(flatOf(tp - position)) < -0.2) then
					-- (missed: on past them, and round again)
					me.rushPhase = "off"
					me.left = rng:NextNumber(0.8, 1.3)
					me.offDir = heading
				end
			elseif phase == "bite" then
				-- (on them: stopped short by the hit, the head shaking - then it lets go and turns off down and away)
				steer(tp, TURN_RUSH, dt, d + 4)
				targetSpeed = 0
				me.depthGoal = math.max(low, position.Y - 1)
				if not me.attackT or me.attackT >= 0.95 then
					me.rushPhase = "off"
					me.left = rng:NextNumber(1, 1.6)
					me.offDir = rotateFlat(heading, (rng:NextNumber() < 0.5 and -1 or 1) * rng:NextNumber(1, 1.4))
				end
			else
				-- (swimming off a little way, down a bit - then back round them)
				steer(position + (me.offDir or heading) * 30, TURN_RUSH, dt)
				targetSpeed = 22
				me.depthGoal = math.max(low, tp.Y - 7)
				if me.left <= 0 then
					me.state = "investigate"
					me.attackIn = rng:NextNumber(ATTACK_AGAIN_MIN, ATTACK_AGAIN_MAX)
					me.lapAngle = math.pi * 0.5
					me.prevRel = nil
				end
			end
		elseif me.state == "bolt" then
			steer(me.goal or home, TURN_RUSH, dt)
			targetSpeed = BOLT_SPEED
			if me.left <= 0 then
				newStretch()
			end
		elseif me.state == "circle" then
			-- circling on its own: round a spot, a lap or a few
			local rel = flatOf(position - me.circleC)
			local ahead = me.circleC + rotateFlat(rel, me.circleDir * -0.45) * me.circleR
			steer(ahead, TURN_INVESTIGATE, dt)
			local before = me.prevRel or rel
			me.lapAngle += math.abs(signedAngle(before, rel))
			me.prevRel = rel
			if me.lapAngle >= 2 * math.pi * me.laps then
				newStretch()
			end
		else
			-- cruising / knifing to somewhere out in its water; a new stretch when it gets there or after a while (knifing,
			-- it goes on to another spot until its time is up)
			if not me.goal or me.left <= 0 then
				newStretch()
			elseif flatDist(me.goal, position) < 12 then
				if me.state == "knife" then
					me.goal = farCell(40)
				else
					newStretch()
				end
			end
			if me.goal then
				steer(me.goal, TURN_CRUISE, dt)
			end
		end

		-- ---- moving: speed eased (fast bursts, slow easing off), never below MIN_SPEED; the depth followed at a climb
		-- / glide rate; the shore and the bottom kept clear
		local rushing = me.state == "rush"
		local biting = rushing and me.rushPhase == "bite"
		local accel = targetSpeed > speed and (targetSpeed > 10 and 10 or 1.2) or (biting and 8 or 2)
		speed = math.max(biting and 1.5 or MIN_SPEED, damp(speed, targetSpeed, accel * 0.6, dt))
		local y = wantY(s, b)
		local gliding = me.depthGoal == "yoyo" and me.yoyoDown and me.state == "cruise"
		local vyGoal = math.clamp((y - position.Y) * (rushing and 2 or 0.8), -(gliding and GLIDE_SINK or (rushing and 8 or CLIMB_SPEED * 1.2)), rushing and 14 or CLIMB_SPEED)
		vy = damp(vy, vyGoal, rushing and 5 or 1.5, dt)
		me.glide = damp(me.glide, gliding and 1 or 0, 0.8, dt)
		local rise = Vector3.new(0, vy * dt, 0)
		local moved = stepTo(position + heading * speed * dt + rise, rushing, dt)
		if not moved then
			-- (no water ahead / the bottom rising like a wall: it swings off to the side with room, climbing)
			local side = turnRate >= 0 and 1 or -1
			for _, a in ipairs({ 0.6 * side, -0.6 * side, 1.2 * side, -1.2 * side }) do
				moved = stepTo(position + rotateFlat(heading, a) * speed * dt * 0.6 + rise, rushing, dt)
				if moved then
					heading = rotateFlat(heading, math.clamp(a, -2.5 * dt, 2.5 * dt))
					break
				end
			end
			if not moved then
				heading = rotateFlat(heading, 1.2 * dt * side)
				-- (wedged, the bottom higher than it is right here: straight up out of it)
				local ws, wb = waterAt(position.X, position.Z, position.Y)
				if ws and wb + BOTTOM_CLEAR * 0.8 > position.Y then
					moved = position + Vector3.new(0, math.min(6 * dt, wb + BOTTOM_CLEAR * 0.8 - position.Y), 0)
				end
			end
			vy = math.max(vy, 1)
		end
		if moved then
			position = moved
		end
		-- the body: along its heading, nose up / down with its climb, banked into its turn; biting, the head shaking
		local pitchMax = rushing and 0.7 or 0.45
		pitch = damp(pitch, math.clamp(math.atan2(vy, math.max(speed, 1)), -pitchMax, pitchMax), 3, dt)
		roll = damp(roll, math.clamp(turnRate * BANK, -BANK_MAX, BANK_MAX), 2.5, dt)
		local shakeYaw = 0
		if me.shakeT then
			me.shakeT += dt
			if me.shakeT >= SHAKE_TIME then
				me.shakeT = nil
			else
				shakeYaw = math.sin(me.shakeT * 24) * 0.25 * math.sin(math.pi * me.shakeT / SHAKE_TIME)
			end
		end
		position += Space.step(model, position, heading, dt) -- (not inside another animal - 2026-11-29: sharks swam through each other / orcas)
		local look = (heading * math.cos(pitch) + Vector3.new(0, math.sin(pitch), 0)).Unit
		local cf = CFrame.lookAt(position, position + look) * CFrame.Angles(0, shakeYaw, roll + shakeYaw * 0.6)
		body.CFrame = cf

		-- ---- the bones: the swim (its pace with the speed; gliding, the tail nearly still), the bite on top, the body bent
		-- into the turn
		local rate = math.min(SWIM_RATE_MAX, SWIM_RATE_BASE + speed * SWIM_RATE_PER_SPEED) * (1 - 0.8 * me.glide)
		me.swimT += dt * rate
		if me.attackT then
			me.attackT += dt
			if me.attackT >= attack.length then
				me.attackT = nil
			end
		end
		me.attackW = damp(me.attackW, me.attackT and 1 or 0, me.attackT and 14 or 5, dt)
		local swimW = 1 - 0.55 * me.glide
		for _, bone in ipairs(boneList) do
			local cfB = CFrame.identity:Lerp(sample(swim, me.swimT, bone.Name), swimW)
			if me.attackW > 0.01 then
				cfB = cfB:Lerp(sample(attack, me.attackT or attack.length, bone.Name), me.attackW)
			end
			if bone == rootBone then
				-- (the clip drops the whole body a stud: kept where the body is)
				cfB = cfB.Rotation
			end
			bone.Transform = cfB
		end
		for _, sb in ipairs(spine) do
			sb.bone.Transform = CFrame.fromAxisAngle(sb.axis, turnRate * BEND * sb.share * 0.4) * sb.bone.Transform
		end
		local doing = me.state .. (me.target and (":" .. me.target.kind) or "")
		if me.doing ~= doing then
			me.doing = doing
			model:SetAttribute("Doing", doing)
		end
	end

	local function stop()
		for _, bone in ipairs(boneList) do
			if bone.Parent then
				bone.Transform = CFrame.identity
			end
		end
	end
	return update, body, stop
end

-- ============================================================================================
-- every shark from one loop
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
		local ok, update, root, stop = pcall(startShark, m)
		if not ok then
			warn("SharkBrain: " .. m:GetFullName() .. ": " .. tostring(update))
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
local function stopShark(m)
	local c = running[m]
	running[m] = nil
	if c and c.stop then
		c.stop()
	end
end
for _, m in ipairs(CollectionService:GetTagged("Shark")) do
	tryStart(m)
end
CollectionService:GetInstanceAddedSignal("Shark"):Connect(tryStart)
CollectionService:GetInstanceRemovedSignal("Shark"):Connect(stopShark)
-- (UPDATE 140: this screen takes the sharks over - each starts again from where it is now, AnimalSync)
AnimalSync.onGain("Shark", function()
	for m in pairs(running) do
		stopShark(m)
		AnimalSync.cleanLocal(m)
	end
	for _, m in ipairs(CollectionService:GetTagged("Shark")) do
		tryStart(m)
	end
end)

-- (a shark whose body streamed out stops; when it streams back in - or comes in late - it starts again)
local rescanAt = 2
local frame = 0
RunService.PreRender:Connect(function(dt)
	frame += 1
	now += math.min(dt, 0.35)
	rescanAt -= dt
	if rescanAt <= 0 then
		rescanAt = 2
		for _, m in ipairs(CollectionService:GetTagged("Shark")) do
			if not running[m] and m:FindFirstChildWhichIsA("MeshPart") then
				tryStart(m)
			end
		end
	end
	local camera = workspace.CurrentCamera
	local camPos = camera and camera.CFrame.Position or Vector3.zero
	-- (UPDATE 140: only on the screen that runs this species - AnimalSync; the LOD by the nearest player too, not just
	-- this camera: it runs them for everyone)
	local syncOwned = AnimalSync.owns("Shark")
	for m, c in pairs(running) do
		if c.update then
			if not m.Parent or not c.root.Parent then
				stopShark(m)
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
						warn("SharkBrain: " .. m:GetFullName() .. ": " .. tostring(err))
						stopShark(m)
					end
				end
			end
		end
	end
end)