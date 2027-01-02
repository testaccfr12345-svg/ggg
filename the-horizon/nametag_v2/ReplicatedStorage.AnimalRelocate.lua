-- AnimalRelocate (ModuleScript, ReplicatedStorage) - 2026-11-26
-- Shot from far away (user: "when I hit animals from very far away they don't stay still - they run and go to a
-- different place to relax again"; close up they keep attacking as before): the animal scripts ask
--   isFar(animalPos, shooterPos)          -> was the shooter far (FAR_HIT studs or more, flat distance)?
--   pickSpot(animalPos, shooterPos, ignore) -> a new place to settle: dry land, away from the shooter, RUN_MIN..RUN_MAX
--                                            studs off, not much higher or lower, not steep, no water - or nil
-- and run there, and make it their new home (where they rest / graze / patrol from then on).
local M = {}

M.FAR_HIT = 45 -- studs: hit from at least this far = run off and settle elsewhere (closer: as before - attack / flee)
local RUN_MIN, RUN_MAX = 70, 130 -- studs: how far it goes (as far as the dry ground allows)
local MIN_REACH = 25 -- studs: at least this far, or it is no new place
local MAX_RISE = 25 -- studs it may end up higher / lower than it was
local MIN_UP = 0.75 -- the ground's slope there (normal Y)

local function flat(v)
	return Vector3.new(v.X, 0, v.Z)
end

function M.isFar(animalPos, shooterPos)
	return typeof(animalPos) == "Vector3" and typeof(shooterPos) == "Vector3" and flat(animalPos - shooterPos).Magnitude >= M.FAR_HIT
end

local terrainOnly = RaycastParams.new()
terrainOnly.FilterType = Enum.RaycastFilterType.Include
terrainOnly.IgnoreWater = false

function M.pickSpot(animalPos, shooterPos, rng)
	rng = rng or Random.new()
	terrainOnly.FilterDescendantsInstances = { workspace.Terrain }
	local away = flat(animalPos - shooterPos)
	away = away.Magnitude > 0.1 and away.Unit or Vector3.new(1, 0, 0)
	local best, bestScore
	-- (out along each direction in 8-stud steps, as far as the ground stays dry, not steep and not much higher or
	-- lower - the farthest point it gets to there: most of the animals live by the lake, and needing dry ground the
	-- whole 70-130 studs in one straight line failed 2 times in 3)
	for i = 1, 32 do
		local turn = i == 1 and 0 or (rng:NextNumber() - 0.5) * math.rad(i <= 16 and 100 or 230)
		local dir = CFrame.fromAxisAngle(Vector3.yAxis, turn):VectorToWorldSpace(away)
		local want = rng:NextNumber(RUN_MIN, RUN_MAX)
		local last, reach = nil, 0
		local d = 8
		while d <= want do
			local q = animalPos + dir * d
			local h = workspace:Raycast(Vector3.new(q.X, animalPos.Y + 60, q.Z), Vector3.new(0, -140, 0), terrainOnly)
			if not h or h.Material == Enum.Material.Water or h.Normal.Y < 0.6 or math.abs(h.Position.Y - animalPos.Y) > MAX_RISE then
				break
			end
			if h.Normal.Y >= MIN_UP then
				last, reach = h.Position, d
			end
			d += 8
		end
		if last and reach >= MIN_REACH then
			local score = flat(last - shooterPos).Magnitude + reach * 0.5 - math.abs(turn) * 15
			if not bestScore or score > bestScore then
				best, bestScore = last, score
			end
		end
	end
	-- (nowhere on the terrain - on the baseplate, up on the island's top, ringed by water: any dry, level ground then,
	-- parts too - with none it stayed lying there, shot, 2026-11-30)
	if not best then
		local anyGround = RaycastParams.new()
		anyGround.FilterType = Enum.RaycastFilterType.Exclude
		anyGround.IgnoreWater = false
		local skip = {}
		for _, m in ipairs(workspace:GetChildren()) do
			if m:IsA("Model") and (m.Name:sub(1, 4) == "SKM_" or m:FindFirstChildOfClass("Humanoid")) then
				table.insert(skip, m)
			end
		end
		anyGround.FilterDescendantsInstances = skip
		for i = 1, 24 do
			local turn = i == 1 and 0 or (rng:NextNumber() - 0.5) * math.rad(i <= 12 and 120 or 260)
			local dir = CFrame.fromAxisAngle(Vector3.yAxis, turn):VectorToWorldSpace(away)
			local last, reach = nil, 0
			local d = 8
			while d <= RUN_MAX do
				local q = animalPos + dir * d
				local h = workspace:Raycast(Vector3.new(q.X, animalPos.Y + 30, q.Z), Vector3.new(0, -60, 0), anyGround)
				if not h or h.Material == Enum.Material.Water or h.Normal.Y < 0.6 or math.abs(h.Position.Y - animalPos.Y) > MAX_RISE then
					break
				end
				last, reach = h.Position, d
				d += 8
			end
			if last and reach >= 16 then
				local score = flat(last - shooterPos).Magnitude + reach * 0.5 - math.abs(turn) * 15
				if not bestScore or score > bestScore then
					best, bestScore = last, score
				end
			end
		end
	end
	return best
end

-- the shot animal: if the shooter was far, a new place is picked and announced (true) - then it doesn't do its close-
-- range reaction; seed: the hit's own number, so it comes out the same each time this screen sees it
local recent = {}
-- (old shots out of the list - misses only ever added to it, 2026-11-29)
local function prune()
	for i = #recent, 1, -1 do
		if os.clock() - recent[i].t > 10 then
			table.remove(recent, i)
		end
	end
end
function M.farHit(model, animalPos, shooterPos, seed)
	if not M.isFar(animalPos, shooterPos) then
		return false
	end
	local spot = M.pickSpot(animalPos, shooterPos, Random.new(math.floor((tonumber(seed) or os.clock()) * 1000) % 2147483647))
	if not spot then
		return false
	end
	prune()
	table.insert(recent, { species = model.Name, pos = animalPos, spot = spot, from = shooterPos, t = os.clock(), claimed = setmetatable({}, { __mode = "k" }) })
	return true
end
-- (the kind of animal: its model name without _Male / _Female / _Legacy - a herd of elephants is bulls and cows, a
-- pride lions and lionesses: one group (2026-11-27: only the shot one's own model ran off, the herd split up))
local function kindOf(name)
	return (name:gsub("_Female", ""):gsub("_Male", ""):gsub("_Legacy", ""))
end
M.kindOf = kindOf

-- a new spot for one of a group that runs off to spot (picked where the group was at from): keeping its place in the
-- group (a little closer together - at most 15 studs off), on dry ground there
function M.place(spot0, from, position)
	local off = flat(position - from)
	if off.Magnitude > 15 then
		off = off.Unit * 15
	end
	local spot = spot0 + off
	terrainOnly.FilterDescendantsInstances = { workspace.Terrain }
	local hit = workspace:Raycast(Vector3.new(spot.X, spot0.Y + 40, spot.Z), Vector3.new(0, -80, 0), terrainOnly)
	if hit and hit.Material ~= Enum.Material.Water then
		return hit.Position
	end
	return spot0
end

-- every animal of that kind near it (its herd / group, and itself): once, its new home (keeping its place in the group,
-- a little closer together) and where the shooter was - it runs off and settles there
function M.claim(model, position)
	for _, r in ipairs(recent) do
		if os.clock() - r.t < 4 and kindOf(r.species) == kindOf(model.Name) and not r.claimed[model] and flat(position - r.pos).Magnitude < 45 then
			r.claimed[model] = true
			local spot = M.place(r.spot, r.pos, position)
			-- (third: a point just behind it, on the far side from its new spot - for the small animals whose flee is "away
			-- from a threat until it is far enough": the arrow landed by it, the shooter may be far beyond their flee range)
			local back = flat(position - spot)
			if back.Magnitude <= 0.1 then
				back = flat(position - r.from) -- (standing right where the shooter was: any way - not NaN, 2026-11-29)
			end
			back = back.Magnitude > 0.1 and back.Unit or Vector3.new(1, 0, 0)
			return spot, r.from, position + back * 6
		end
	end
	return nil
end

-- a leg shot (BowServer: LimpUntil / LimpLevel): how fast it can still go - the animal scripts' moveToward multiplies
-- its speed by this
function M.limpFactor(model)
	local untilT = model:GetAttribute("LimpUntil")
	if typeof(untilT) == "number" and workspace:GetServerTimeNow() < untilT then
		return ({ 0.7, 0.5, 0.38 })[math.clamp(model:GetAttribute("LimpLevel") or 1, 1, 3)]
	end
	return 1
end

-- an arrow landing near it (a miss): spooked - it and its group run off and settle somewhere new, away from where
-- the shot came from (the same as a hit from far off; no hurt sound - it wasn't hit). BowClient calls this on every
-- screen where the arrow lands (its own animals); once per animal every few seconds
local spookedAt = setmetatable({}, { __mode = "k" })
function M.spook(model, animalPos, fromPos, seed)
	if spookedAt[model] and os.clock() - spookedAt[model] < 6 then
		return false
	end
	spookedAt[model] = os.clock()
	prune()
	-- (its group already has a new place from this shot: it goes there with them - no search of its own, 2026-11-29)
	local kind = kindOf(model.Name)
	for _, r in ipairs(recent) do
		if os.clock() - r.t < 1 and kindOf(r.species) == kind and flat(animalPos - r.pos).Magnitude < 45 then
			return true
		end
	end
	local spot = M.pickSpot(animalPos, fromPos, Random.new(math.floor((tonumber(seed) or os.clock()) * 1000) % 2147483647))
	-- (no new place found - water or steep ground all round: it still runs off, then comes back to where it lives)
	spot = spot or animalPos
	table.insert(recent, { species = model.Name, pos = animalPos, spot = spot, from = fromPos, t = os.clock(), claimed = setmetatable({}, { __mode = "k" }) })
	return true
end

return M