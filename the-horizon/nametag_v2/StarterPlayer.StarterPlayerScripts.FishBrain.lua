-- FishBrain (LocalScript, StarterPlayerScripts) - 2026-11-26
-- ONE script for every fish (SKM_Fish models - they carry no scripts; their old per-fish FishSwim is switched off).
-- Fish that start near each other form a SCHOOL and swim as one, the way real fish shoal: each keeps a little room from
-- its neighbours (SPACE), swims the way they swim (alignment) and stays with them (cohesion), all heading for the
-- school's next spot; a lone fish wanders on its own. Something close (a player, an arrow landing / whooshing by, a
-- hit) makes the whole school bolt together, away from it, zig-zagging as one, then settle and regroup.
-- They never swim through things: each looks ahead along its way (terrain rock, rocks, walls, any solid part - rays
-- that see through the water; and seaweed, solid or not - see WEED_WORDS) and through the water itself (it must stay
-- water, with room above and below), and turns to the nearest way that's clear.
-- The tail / fins wiggle on the mesh's own bones as before (faster when fleeing). Far from the camera they're updated
-- less often.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local terrain = workspace.Terrain
-- (UPDATE 140, 2026-12-06: runs only on the screen that runs the fish for everyone - AnimalSyncClient switches it on /
-- off; the others are shown its fish by ReplicatedStorage.AnimalSync. So near any player = near, not only the camera)
local AnimalSync = require(ReplicatedStorage:WaitForChild("AnimalSync"))

local SCHOOL_RADIUS = 30 -- studs: fish whose homes are this close can be one school
local SCHOOL_SIZE = 8 -- at most this many in a school (the pond's 22 = three schools)
local SCHOOL_WANDER = 28 -- studs: how far from its home a school roams
local LONE_WANDER = 20
local NEIGHBOUR = 7 -- studs: who a fish swims with
local SPACE = 1.8 -- studs: the room each keeps from the next
local SCARE_DISTANCE = 9
local SAFE_DISTANCE = 18
local CRUISE_SPEED = 2.5
local FLEE_SPEED = 13
local CRUISE_TURN = 1.8 -- rad/s
local FLEE_TURN = 6
local MARGIN = 1.5 -- studs of water it wants above and below
local MAX_CLIMB = 0.45 -- how steeply it swims up / down (sin)
local FACING = CFrame.Angles(0, math.rad(90), 0) -- (the mesh's nose is along its +X)

local rng = Random.new()
local Relocate = require(ReplicatedStorage:WaitForChild("AnimalRelocate"))

-- (2026-12-05, user: "when i look in water ... i lag": every fish read the terrain several times a frame - and up to 81
-- times on a blocked way. The water doesn't change: each 4-stud cell is read once and remembered)
-- (2026-12-06, UPDATE 136b: with StreamingEnabled a cell read before its terrain streamed in reads "no water" - kept, that
-- fish would think it's dry there for good. Kept / used only where the terrain is surely loaded: within 48 studs of your
-- character (StreamingMinRadius is 64) and the game not paused for streaming; anywhere else read every time)
local waterCells, waterCount = {}, 0
local function surelyLoaded(at)
	local me = Players.LocalPlayer
	local root = me and me.Character and me.Character:FindFirstChild("HumanoidRootPart")
	return root ~= nil and not me.GameplayPaused and (at - root.Position).Magnitude < 48
end
local function isWater(p)
	local cx, cy, cz = math.floor(p.X / 4), math.floor(p.Y / 4), math.floor(p.Z / 4)
	local corner = Vector3.new(cx * 4, cy * 4, cz * 4)
	local near = surelyLoaded(corner + Vector3.new(2, 2, 2))
	local key = near and (cx .. "," .. cy .. "," .. cz)
	if key then
		local known = waterCells[key]
		if known ~= nil then
			return known
		end
	end
	local ok, materials = pcall(terrain.ReadVoxels, terrain, Region3.new(corner, corner + Vector3.new(4, 4, 4)), 4)
	local wet = ok and materials[1][1][1] == Enum.Material.Water
	if ok and key then
		if waterCount > 30000 then
			table.clear(waterCells)
			waterCount = 0
		end
		waterCells[key] = wet
		waterCount += 1
	end
	return wet
end
local function isSwimmable(p)
	return isWater(p) and isWater(p + Vector3.new(0, MARGIN, 0)) and isWater(p - Vector3.new(0, MARGIN, 0))
end

-- (rays for "is something solid in the way": everything but fish, people, effects - and they see through water)
local blockParams = RaycastParams.new()
blockParams.FilterType = Enum.RaycastFilterType.Exclude
blockParams.IgnoreWater = true
blockParams.RespectCanCollide = true
local blockRefresh = 0
local function refreshBlockFilter()
	local list = { workspace.CurrentCamera }
	for _, name in ipairs({ "BowFx", "StuckArrows", "AnimalCorpses" }) do
		local f = workspace:FindFirstChild(name)
		if f then
			table.insert(list, f)
		end
	end
	for _, p in ipairs(Players:GetPlayers()) do
		if p.Character then
			table.insert(list, p.Character)
		end
	end
	for _, m in ipairs(workspace:GetChildren()) do
		if m:IsA("Model") and m.Name:sub(1, 4) == "SKM_" then
			table.insert(list, m) -- (animals: they're moved on screens - a fish swims round them by its own room)
		end
	end
	blockParams.FilterDescendantsInstances = list
end
-- seaweed: its parts usually don't collide (or even take rays), so it's found by name - the part, or any model / folder
-- it's in, called something with one of WEED_WORDS (any case), or tagged WEED_TAG - and each piece is a box the fish
-- keeps WEED_ROOM from. Added / streamed in / removed any time.
local CollectionService = game:GetService("CollectionService")
local WEED_WORDS = { "seaweed", "kelp", "algae" }
local WEED_TAG = "Seaweed"
local WEED_ROOM = 0.6
local WEED_CELL = 8
local weeds = { cells = {}, keys = {} }
function weeds.isWeed(part)
	local x = part
	while x and x ~= workspace do
		if CollectionService:HasTag(x, WEED_TAG) then
			return true
		end
		local name = x.Name:lower()
		for _, w in ipairs(WEED_WORDS) do
			if name:find(w, 1, true) then
				return true
			end
		end
		x = x.Parent
	end
	return false
end
function weeds.add(part)
	if weeds.keys[part] or not part:IsA("BasePart") or not weeds.isWeed(part) then
		return
	end
	-- (in every ground cell its footprint (plus a little sway) covers)
	local r = part.Size.Magnitude / 2 + WEED_ROOM + 2
	local p = part.Position
	local keys = {}
	for cx = math.floor((p.X - r) / WEED_CELL), math.floor((p.X + r) / WEED_CELL) do
		for cz = math.floor((p.Z - r) / WEED_CELL), math.floor((p.Z + r) / WEED_CELL) do
			local key = cx .. "," .. cz
			weeds.cells[key] = weeds.cells[key] or {}
			weeds.cells[key][part] = true
			table.insert(keys, key)
		end
	end
	weeds.keys[part] = keys
end
function weeds.remove(part)
	local keys = weeds.keys[part]
	if keys then
		weeds.keys[part] = nil
		for _, key in ipairs(keys) do
			local cell = weeds.cells[key]
			if cell then
				cell[part] = nil
				if next(cell) == nil then
					weeds.cells[key] = nil
				end
			end
		end
	end
end
-- (does the way from `from`, `dir` x `dist`, go into this piece (with its room round it)? starting inside the room it
-- only counts the piece itself, starting inside that it lets the fish out)
function weeds.hits(part, from, move)
	local cf = part.CFrame
	local o = cf:PointToObjectSpace(from)
	local d = cf:VectorToObjectSpace(move)
	local half = part.Size / 2
	for _, room in ipairs({ WEED_ROOM, 0 }) do
		local h = half + Vector3.new(room, room, room)
		local inside = math.abs(o.X) < h.X and math.abs(o.Y) < h.Y and math.abs(o.Z) < h.Z
		if not inside then
			local enter, exit = 0, 1
			for _, axis in ipairs({ "X", "Y", "Z" }) do
				local oa, da, ha = o[axis], d[axis], h[axis]
				if math.abs(da) < 1e-6 then
					if math.abs(oa) > ha then
						return false
					end
				else
					local t1, t2 = (-ha - oa) / da, (ha - oa) / da
					enter = math.max(enter, math.min(t1, t2))
					exit = math.min(exit, math.max(t1, t2))
					if enter > exit then
						return false
					end
				end
			end
			return true
		end
	end
	return false
end
function weeds.blocked(from, dir, dist)
	if next(weeds.keys) == nil then
		return false
	end
	local to = from + dir * dist
	local seen = {}
	for cx = math.floor((math.min(from.X, to.X) - 1) / WEED_CELL), math.floor((math.max(from.X, to.X) + 1) / WEED_CELL) do
		for cz = math.floor((math.min(from.Z, to.Z) - 1) / WEED_CELL), math.floor((math.max(from.Z, to.Z) + 1) / WEED_CELL) do
			local cell = weeds.cells[cx .. "," .. cz]
			if cell then
				for part in pairs(cell) do
					if not seen[part] then
						seen[part] = true
						if part.Parent and weeds.hits(part, from, dir * dist) then
							return true
						end
					end
				end
			end
		end
	end
	return false
end
workspace.DescendantAdded:Connect(function(d)
	if d:IsA("BasePart") then
		task.defer(weeds.add, d) -- (its name / folder settled)
	end
end)
workspace.DescendantRemoving:Connect(weeds.remove)
CollectionService:GetInstanceAddedSignal(WEED_TAG):Connect(function(x)
	if x:IsA("BasePart") then
		weeds.add(x)
	end
	for _, d in ipairs(x:GetDescendants()) do
		weeds.add(d)
	end
end)
task.spawn(function()
	for i, d in ipairs(workspace:GetDescendants()) do
		if d:IsA("BasePart") then
			weeds.add(d)
		end
		if i % 3000 == 0 then
			task.wait()
		end
	end
end)

local function blocked(from, dir, dist)
	return workspace:Raycast(from, dir * dist, blockParams) ~= nil or weeds.blocked(from, dir, dist)
end
local function clearWay(p, dir, look)
	return isSwimmable(p + dir * look) and not blocked(p, dir, look)
end

local fishes = {} -- [model] = fish
local schools = {} -- { members = { fish }, home, goal, nextGoal, flee }

local function addBone(f, name, axis, amount, phase)
	local bone = f.body:FindFirstChild(name, true)
	if bone and bone:IsA("Bone") then
		local rest = f.body.CFrame:ToObjectSpace(bone.WorldCFrame)
		table.insert(f.bones, { bone = bone, axis = rest:VectorToObjectSpace(axis), amount = amount, phase = phase })
	end
end

local function pickSpot(around, radius, from)
	for _ = 1, 12 do
		local angle = rng:NextNumber(0, math.pi * 2)
		local dist = rng:NextNumber(3, radius)
		local p = around + Vector3.new(math.cos(angle) * dist, rng:NextNumber(-3, 2), math.sin(angle) * dist)
		if isSwimmable(p) and isSwimmable((p + from) / 2) then
			return p
		end
	end
	return around
end

-- (schools: a fish and its nearest neighbours OF ITS OWN KIND (homes within SCHOOL_RADIUS), up to SCHOOL_SIZE together -
-- kind = the model's FishName attribute: Clownfish with clownfish, Blue Tang with blue tang, plain fish with plain)
local function regroup()
	local list = {}
	for _, f in pairs(fishes) do
		table.insert(list, f)
		f.school = nil
	end
	-- (the same schools every time: by where they live, west to east)
	table.sort(list, function(a, b)
		return a.home.X < b.home.X or (a.home.X == b.home.X and a.home.Z < b.home.Z)
	end)
	schools = {}
	for _, f in ipairs(list) do
		if not f.school then
			local s = { members = { f } }
			f.school = s
			local near = {}
			for _, b in ipairs(list) do
				local d = (b.home - f.home).Magnitude
				if not b.school and d <= SCHOOL_RADIUS and b.kind == f.kind then
					table.insert(near, { fish = b, d = d })
				end
			end
			table.sort(near, function(a, b)
				return a.d < b.d
			end)
			for i = 1, math.min(#near, SCHOOL_SIZE - 1) do
				near[i].fish.school = s
				table.insert(s.members, near[i].fish)
			end
			local sum = Vector3.zero
			for _, m in ipairs(s.members) do
				sum += m.home
			end
			s.home = sum / #s.members
			if not isSwimmable(s.home) then
				s.home = s.members[1].home
			end
			s.goal = pickSpot(s.home, #s.members > 1 and SCHOOL_WANDER or LONE_WANDER, s.home)
			s.nextGoal = os.clock() + rng:NextNumber(4, 9)
			table.insert(schools, s)
		end
	end
end

local regroupQueued = false
local function queueRegroup()
	if not regroupQueued then
		regroupQueued = true
		task.delay(0.2, function()
			regroupQueued = false
			regroup()
		end)
	end
end

local function setup(model, tries)
	if fishes[model] or model.Parent ~= workspace then
		return
	end
	-- (streaming: its mesh / the water round it can arrive a moment later - it looks again a few times)
	tries = tries or 0
	local function later()
		-- (then on, slower: water that streamed in later than ~36 s left its fish hanging still for good, 2026-11-30)
		task.delay(tries < 12 and 3 or 15, setup, model, tries + 1)
	end
	local body = model:FindFirstChild("fish") or model:FindFirstChildWhichIsA("MeshPart")
	if not body then
		return later()
	end
	-- (where it lives: in the water there - a fish that isn't in water (a display copy) is left alone)
	local home = body.Position
	for _ = 1, 24 do
		if isSwimmable(home) then
			break
		end
		home -= Vector3.new(0, 0.5, 0)
	end
	if not isWater(home) then
		return later()
	end
	local look = body.CFrame:VectorToWorldSpace(Vector3.xAxis)
	look = Vector3.new(look.X, 0, look.Z)
	local f = {
		model = model, body = body, home = home, pos = home, kind = tostring(model:GetAttribute("FishName") or ""),
		dir = look.Magnitude > 0.01 and look.Unit or Vector3.xAxis,
		speed = CRUISE_SPEED, pace = rng:NextNumber(0.88, 1.12), bones = {}, wiggle = rng:NextNumber(0, 6),
		checkIn = rng:NextNumber(0, 0.1), acc = 0, spooked = {},
	}
	addBone(f, "joint3", Vector3.yAxis, 0.12, 0)
	addBone(f, "joint4", Vector3.yAxis, 0.25, 0.7)
	addBone(f, "joint5", Vector3.yAxis, 0.35, 1.4)
	addBone(f, "joint6", Vector3.yAxis, 0.45, 2.1)
	addBone(f, "joint7", Vector3.xAxis, 0.35, 0)
	addBone(f, "joint9", Vector3.xAxis, -0.35, 0)
	fishes[model] = f
	model.AncestryChanged:Connect(function()
		if model.Parent ~= workspace and fishes[model] then
			fishes[model] = nil
			queueRegroup()
		end
	end)
	queueRegroup()
end

-- what scares it: a player close, an arrow landing / whooshing by it (AnimalRelocate), being hit (HitAt / HitBy)
local function threatOf(f, now)
	local spot, from = Relocate.claim(f.model, f.pos)
	if spot then
		f.spooked.from, f.spooked.untilT = from, now + 2.5
	end
	if f.spooked.untilT and now < f.spooked.untilT then
		return f.spooked.from, 0
	end
	local hitAt = f.model:GetAttribute("HitAt")
	if typeof(hitAt) == "number" and workspace:GetServerTimeNow() - hitAt < 4 then
		local shooter = Players:GetPlayerByUserId(f.model:GetAttribute("HitBy") or 0)
		local r = shooter and shooter.Character and shooter.Character:FindFirstChild("HumanoidRootPart")
		if r then
			return r.Position, 0
		end
	end
	local best, bestD = nil, math.huge
	for _, p in ipairs(Players:GetPlayers()) do
		local r = p.Character and p.Character:FindFirstChild("HumanoidRootPart")
		if r then
			local d = (r.Position - f.pos).Magnitude
			if d < bestD then
				best, bestD = r.Position, d
			end
		end
	end
	return best, bestD
end

-- turn `dir` toward `want` at most `rate` rad/s; never steeper than MAX_CLIMB
local function turn(dir, want, rate, dt)
	if want.Magnitude < 1e-3 then
		return dir
	end
	want = want.Unit
	local angle = math.acos(math.clamp(dir:Dot(want), -1, 1))
	local out
	if angle < 1e-3 then
		out = want
	else
		local axis = dir:Cross(want)
		if axis.Magnitude < 1e-4 then
			axis = Vector3.yAxis
		end
		out = CFrame.fromAxisAngle(axis.Unit, math.min(angle, rate * dt)) * dir
	end
	local y = math.clamp(out.Y, -MAX_CLIMB, MAX_CLIMB)
	local flat = Vector3.new(out.X, 0, out.Z)
	if flat.Magnitude < 1e-3 then
		flat = Vector3.new(dir.X, 0, dir.Z)
	end
	return (flat.Unit * math.sqrt(1 - y * y) + Vector3.new(0, y, 0)).Unit
end

local function stepFish(f, dt, now)
	local s = f.school
	-- (scared: the whole school bolts, away from it, together)
	local threat, threatDist = threatOf(f, now)
	if threat and threatDist <= SCARE_DISTANCE and s then
		if not s.flee or now > s.flee.untilT - 1 then
			s.flee = s.flee or { zig = 0, zigAt = 0 }
			s.flee.from = threat
			s.flee.untilT = now + rng:NextNumber(1.4, 2.1)
		end
	end
	local fleeing = s and s.flee and now < s.flee.untilT
	if s and s.flee and not fleeing then
		-- (calm again only once nothing is close; then a new spot to settle at)
		if not threat or threatDist >= SAFE_DISTANCE then
			s.flee = nil
			s.goal = pickSpot(s.home, #s.members > 1 and SCHOOL_WANDER or LONE_WANDER, f.pos)
			s.nextGoal = now + rng:NextNumber(4, 9)
		else
			fleeing = true
		end
	end
	-- the school's way: its next spot, or away from the scare (zig-zagging as one)
	local want
	if fleeing then
		if now > s.flee.zigAt then
			s.flee.zigAt = now + rng:NextNumber(0.3, 0.6)
			s.flee.zig = rng:NextNumber(-0.8, 0.8)
		end
		-- (one way for the whole school: away from it as seen from the school's middle - each fish only a little its own way)
		local function flat(v)
			v = Vector3.new(v.X, 0, v.Z)
			return v.Magnitude > 0.01 and v.Unit or Vector3.zero
		end
		local away = flat(flat((s.centre or f.pos) - s.flee.from) * 0.8 + flat(f.pos - s.flee.from) * 0.2)
		if away.Magnitude < 0.01 then
			away = f.dir
		end
		want = CFrame.Angles(0, s.flee.zig, 0):VectorToWorldSpace(away.Unit) * 3
	else
		if now > s.nextGoal or (s.goal - f.pos).Magnitude < 2 then
			s.goal = pickSpot(s.home, #s.members > 1 and SCHOOL_WANDER or LONE_WANDER, f.pos)
			s.nextGoal = now + rng:NextNumber(5, 10)
		end
		local toGoal = s.goal - f.pos
		want = toGoal.Magnitude > 0.01 and toGoal.Unit or f.dir
	end
	-- (with the others: room from each, their way, their middle)
	local sep, mid, way, n = Vector3.zero, Vector3.zero, Vector3.zero, 0
	for _, o in ipairs(s.members) do
		if o ~= f then
			local d = f.pos - o.pos
			local dist = d.Magnitude
			if dist < NEIGHBOUR then
				mid += o.pos
				way += o.dir
				n += 1
				if dist < SPACE and dist > 1e-3 then
					sep += d.Unit * ((SPACE - dist) / SPACE)
				end
			end
		end
	end
	if n > 0 then
		mid = mid / n - f.pos
		want += (way.Magnitude > 0.01 and way.Unit * (fleeing and 0.6 or 1.1) or Vector3.zero) + (mid.Magnitude > 0.01 and mid.Unit * math.min(mid.Magnitude / 3, 1) * 0.9 or Vector3.zero)
	end
	want += sep * 3
	-- (with its school: a fish away from the rest swims back in to them, a little faster)
	local toCentre = s.centre and s.centre - f.pos or Vector3.zero
	if #s.members > 1 and toCentre.Magnitude > 3 then
		want += toCentre.Unit * math.min((toCentre.Magnitude - 3) / 6, 1.4) * (fleeing and 2 or 1)
	end
	-- (strayed too far from home: back toward it)
	local fromHome = f.pos - s.home
	if fromHome.Magnitude > SCHOOL_WANDER + 10 then
		want += -fromHome.Unit * 1.5
	end
	-- (in the way: rock, a wall, a part, the shore / the bottom / the surface - find the nearest clear way, and hold it a
	-- moment)
	f.checkIn -= dt
	if f.checkIn <= 0 then
		f.checkIn = 0.1
		local look = math.max(2, f.speed * 0.45)
		if not isWater(f.pos) then
			-- (right at home, home itself dry: back the way it came - .Unit of nothing was NaN, the fish vanished)
			local back = f.home - f.pos
			f.avoid, f.avoidUntil = back.Magnitude > 0.01 and back.Unit or -f.dir, now + 0.8
		elseif not clearWay(f.pos, f.dir, look) then
			local flat = Vector3.new(f.dir.X, 0, f.dir.Z)
			flat = flat.Magnitude > 0.01 and flat.Unit or Vector3.xAxis
			local found
			for _, a in ipairs({ 35, -35, 70, -70, 110, -110, 150, -150, 180 }) do
				for _, y in ipairs({ 0, 0.3, -0.3 }) do
					local d = (CFrame.Angles(0, math.rad(a), 0):VectorToWorldSpace(flat) + Vector3.new(0, y, 0)).Unit
					if clearWay(f.pos, d, look) then
						found = d
						break
					end
				end
				if found then
					break
				end
			end
			f.avoid, f.avoidUntil = found or -f.dir, now + 0.6
			if not found then
				f.speed *= 0.4
			end
		end
	end
	if f.avoid and now < f.avoidUntil then
		want = f.avoid * 4 + want * 0.25
	end
	local rate = (fleeing and FLEE_TURN or CRUISE_TURN) * (f.avoid and now < f.avoidUntil and 1.8 or 1)
	f.dir = turn(f.dir, want, rate, dt)
	-- (speed: cruising, each a touch different; fleeing all fast)
	local target = fleeing and FLEE_SPEED or CRUISE_SPEED * f.pace * (0.85 + 0.3 * math.sin(now * 0.7 + f.wiggle))
		* (1 + math.clamp((toCentre.Magnitude - 4) / 8, 0, 1.2))
	f.speed += (target - f.speed) * math.min(1, dt * (fleeing and 6 or 1.5))
	local nextPos = f.pos + f.dir * f.speed * dt
	-- (never into something: a step that would go into a part / out of the water doesn't happen)
	if isWater(nextPos) and not blocked(f.pos, f.dir, f.speed * dt + 0.6) then
		f.pos = nextPos
	else
		f.speed *= 0.5
	end
end

local function pose(f, dt, now)
	f.wiggle += dt * (3 + f.speed * 1.1)
	local strength = 0.5 + math.min(f.speed / FLEE_SPEED, 1) * 0.7
	for _, info in ipairs(f.bones) do
		info.bone.Transform = CFrame.fromAxisAngle(info.axis, math.sin(f.wiggle - info.phase) * info.amount * strength)
	end
	local bob = math.sin(now * 1.3 + f.pace * 7) * 0.08
	local roll = math.sin(f.wiggle) * 0.05
	local at = f.pos + Vector3.new(0, bob, 0)
	f.body.CFrame = CFrame.lookAt(at, at + f.dir) * FACING * CFrame.Angles(roll, 0, 0)
end

for _, m in ipairs(workspace:GetChildren()) do
	if m:IsA("Model") and m.Name == "SKM_Fish" then
		task.spawn(setup, m)
	end
end
workspace.ChildAdded:Connect(function(m)
	if m:IsA("Model") and m.Name == "SKM_Fish" then
		task.defer(setup, m)
	end
end)

RunService.Heartbeat:Connect(function(dt)
	dt = math.min(dt, 0.1)
	local now = os.clock()
	blockRefresh -= dt
	if blockRefresh <= 0 then
		blockRefresh = 1
		refreshBlockFilter()
	end
	local camera = workspace.CurrentCamera
	local camPos = camera and camera.CFrame.Position or Vector3.zero
	-- (each school's middle, for the ones that have strayed from it)
	for _, s in ipairs(schools) do
		local sum = Vector3.zero
		for _, m in ipairs(s.members) do
			sum += m.pos
		end
		s.centre = sum / math.max(#s.members, 1)
	end
	for _, f in pairs(fishes) do
		if f.school then
			-- (far away: updated less often - the same swim, in bigger steps)
			local d = AnimalSync.near(f.pos, camPos) -- (UPDATE 140: nearest player or the camera)
			-- (2026-12-05: every frame only within 60 studs - was 150 - and the tail / fins only bent on one that's on
			-- the screen; one behind you or out of view just swims)
			local every = d > 350 and 0.3 or d > 150 and 0.1 or d > 60 and 0.05 or 0
			f.acc += dt
			if f.acc >= every then
				local step = math.min(f.acc, 0.3)
				f.acc = 0
				stepFish(f, step, now)
				local seen = false
				if d < 250 and camera then
					local _, onScreen = camera:WorldToViewportPoint(f.pos)
					seen = onScreen or d < 8
				end
				if not seen and d < 120 and AnimalSync.otherNear(f.pos) < 120 then
					seen = true -- (UPDATE 140: another player near it sees its tail too - sent to them)
				end
				if seen then
					pose(f, step, now)
				else
					f.body.CFrame = CFrame.lookAt(f.pos, f.pos + f.dir) * FACING
				end
			end
		end
	end
end)
