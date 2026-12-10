-- ZombieAI: ONE server script (Script in ServerScriptService) for every zombie (2026-11-22).
-- A zombie = a model in Workspace named "Zombie..." with an R6 Humanoid (or tagged "Zombie"). Its spot when the game
-- starts is its home.
--   wandering  - shambles slowly to a spot near home (within WANDER_RADIUS), stands there swaying a while, moves on
--   spotting   - a player it can see within SIGHT (half that if they're crouching), or anyone within HEAR: it snarls
--                (the alert) and goes for them
--   chasing    - walks fast at them (a little slower than a player's walk: you can get away; a runner - attribute
--                ZRunner - faster than a walk, as fast as a sprint), round walls with pathfinding when the straight
--                way is blocked, jumps when stuck
--   moving     - it walks the way it faces, turning in a curve as it goes (turning on the spot when the way is behind
--                it); zombies don't collide with each other and keep apart, spreading round whoever they're after
--   attacking  - within reach: a swipe every ATTACK_EVERY s, the damage lands at the end of the swing if they're still
--                in reach
--   giving up  - too far from home (LEASH), or the player lost (unseen, unheard) for SEARCH s - it goes where it last
--                knew they were and looks about first - or dead: back to wandering (LOSE_AFTER / CHASE_TRACK: no longer used)
-- The look and the sounds (arms up when it's after someone, the swipes, groans, snarls, hurt, death) are done on each
-- player's computer by ZombieClient, from the attributes set here: ZState, ZAlert, ZAttack, ZAttackSide.
-- Cavemen (2026-12-03): models tagged "Zombie" with the attribute Caveman = true - all of the above (and the zombies'
-- ragdoll, hits, staggers), with their own numbers and a dumber head - CAVE below.
-- Zombies vs cavemen (2026-12-03): a zombie goes for cavemen as well as players, a caveman for zombies; hit by one of
-- the other side, it turns on that one; a caveman outnumbered by FLEE.outnumber+ zombies close panics and runs (state "flee").

local Players = game:GetService("Players")
-- (the shield - 2026-11-27: an attack it meets doesn't land - ShieldBlock)
local ShieldModule = game:GetService("ServerStorage"):WaitForChild("ShieldBlock", 10)
local Shield = ShieldModule and require(ShieldModule) or { blocked = function() return false end }
local RunService = game:GetService("RunService")
local CollectionService = game:GetService("CollectionService")
local PathfindingService = game:GetService("PathfindingService")
local PhysicsService = game:GetService("PhysicsService")

pcall(function()
	PhysicsService:RegisterCollisionGroup("Zombies")
end)
pcall(function()
	PhysicsService:CollisionGroupSetCollidable("Zombies", "Zombies", false)
end)

local Z = {
	WANDER_RADIUS = 18, WANDER_SPEED = 4.5, CHASE_SPEED = 15, -- (15: just under a walk - walking straight off still gets away)
	-- a runner (model attribute ZRunner = true) chases at RUN_SPEED: a player's sprint speed (24) - it runs like they do
	-- (ZombieClient plays the players' own run animation on it)
	RUN_SPEED = 24,
	-- turning (radians a second): it walks the way it faces and turns while it walks - round in a curve, not
	-- sideways; something behind it, it turns on the spot first
	TURN = { wander = 2.4, chase = 5, run = 7, close = 14 },
	-- in a pack: zombies don't bump into each other (their own collision group) and keep SPACE apart, spreading round
	-- whoever they're after instead of piling onto one spot
	SPACE = 4,
	SIGHT = 60, HEAR = 14, CROUCH_SPEED = 9,
	-- its senses (2026-11-30, user: "they mustn't see me behind a wall / in my base - a smart AI"):
	--   eyes: only in front (FOV degrees across), and anything right by it (NEAR_SENSE studs) any way; walls, terrain,
	--   trees hide you - glass, leaves (see-through / not solid) don't; your head or your body showing is enough
	--   ears: your steps - walking HEAR, sprinting HEAR_SPRINT, crouching HEAR_CROUCH, standing still nothing; through
	--   a wall x HEAR_WALL
	--   memory: lost (out of sight and unheard), it goes where it last knew you were - a little on the way you were going -
	--   and looks about there; nothing for SEARCH s: it gives up (no more knowing where you are through walls)
	FOV = 130, NEAR_SENSE = 6, HEAR_SPRINT = 24, HEAR_CROUCH = 4, HEAR_WALL = 0.35, SEARCH = 6,
	REACH = 4.6, HIT_REACH = 5.6, ATTACK_EVERY = 1.2, WINDUP = 0.35, DAMAGE = 15,
	-- long chases: it follows someone up to LEASH studs from its home, and only gives up when they've got OUTRUN away
	-- from it, or it has lost them for LOSE_AFTER s
	LEASH = 300, LOSE_AFTER = 10, OUTRUN = 140,
	-- (no going back and forth: chasing, it keeps track of someone within CHASE_TRACK even when a rise or a tree hides
	-- them; it only gives up on someone it has lost AND who is further off than that; having given up on someone it
	-- leaves them be for GIVE_UP_FOR s unless they come within HEAR; and it won't start after anyone already past
	-- LEASH - LEASH_MARGIN from its home, where it would only turn back again)
	CHASE_TRACK = 60, GIVE_UP_FOR = 10, LEASH_MARGIN = 20,
	-- giving up, it stops and stands a moment (GIVE_UP_PAUSE s) before it shambles back home
	GIVE_UP_PAUSE = 3,
	-- a player under the water (head under - user 2026-12-03: "not interested much in me underwater"): not noticed
	-- beyond WATER_NOTICE studs (seen or heard); chasing, a dive loses them, and WATER_SEARCH s later it gives up
	-- (GIVE_UP_FOR) - no circling over them at the surface (it can't dive, it can't reach them)
	WATER_NOTICE = 4, WATER_SEARCH = 1.5,
	-- keeping out of the water (user 2026-12-03: "they don't usually go in water, and don't chase the player long
	-- distances in water - so they don't go into the seas later"): wandering / running away it never heads into
	-- water; it gives up on someone out in the water further than WATER_FOLLOW studs (it only wades / swims after you
	-- close to it), and once swimming it turns back WATER_SWIM studs from where it went in
	WATER_FOLLOW = 12, WATER_SWIM = 15,
	THINK = 0.1,
	-- smarter up close (2026-11-29, user: "I can run behind them in circles and hit them"):
	CLOSE = 10, -- within this it steps straight at you (any way, not only the way it faces) and turns to face you fast
	LEAD = 0.6, -- s: it goes for where you'll be (your speed x up to this) - it cuts across a circle / a zigzag
	-- a lunge-swipe from a few steps off: LUNGE_SPEED for LUNGE_TIME, at most every LUNGE_EVERY s
	LUNGE_RANGE = 9, LUNGE_MIN = 4.2, LUNGE_SPEED = 27, LUNGE_TIME = 0.32, LUNGE_EVERY = 2.6,
	-- hit by someone it hadn't seen (from behind / an arrow from far): it turns on the nearest player within this (an arrow
	-- from 100+ studs got no reaction at 90, user 2026-11-30)
	HURT_ALERT = 250,
}

-- the cavemen (2026-12-03, user: "these are cavemen, they are dumb and stupid") - anything not given here is the
-- zombies' number:
--   slow on the uptake: spotting you (or hit by you) it stands and stares a moment (DAZE_SPOT s) before it comes
--   no cunning: it goes at where you are, not where you'll be (LEAD 0), no lunges, never finds a way round a wall (it
--   walks into it, jumps, gives up), turns slowly up close (circle it, hit it from behind), sees less, forgets you fast
--   a lumbering charge, a bit slower than the zombies'
--   heavy, slow swings (WINDUP: easy to see coming - step back and it hits air) that hurt (DAMAGE); a miss throws it
--   off balance and it stands there confused, scratching its head (DAZE_MISS s)
--   now and then, chasing you, it stops to beat its chest (CHEST: every s, chance, how long)
local CAVE = setmetatable({
	WANDER_SPEED = 5, CHASE_SPEED = 13.5,
	-- (turning: user 2026-12-03 "they turn around very poorly" - quicker now, still a bit slower than a zombie up close)
	TURN = { wander = 2.6, chase = 5.5, run = 5.5, close = 10 },
	SIGHT = 40, HEAR = 10, FOV = 100, NEAR_SENSE = 4, HEAR_SPRINT = 18, SEARCH = 2.5,
	REACH = 4.8, HIT_REACH = 5.4, ATTACK_EVERY = 2.1, WINDUP = 0.6, DAMAGE = 20,
	LEASH = 160, OUTRUN = 70, GIVE_UP_FOR = 6, CLOSE = 6, LEAD = 0, LUNGE_RANGE = 0, HURT_ALERT = 60,
	DAZE_SPOT = { 0.7, 1.5 }, DAZE_MISS = { 0.9, 1.6 }, CHEST = { every = 5, chance = 0.25, time = 1.6 },
	-- running from zombies: outnumbered - zombies within near (keep, once running) at least outnumber more than the
	-- cavemen there (itself too; user 2026-12-03: "run if outnumbered by 1": 1 v 1 / 2 v 2 it fights, 2 v 1 / 3 v 2 it
	-- runs) - it runs at speed (a zombie walks 15), its
	-- line wandering up to wobble radians either way, veering off walls; every lookEvery s a lookChance it stops to look
	-- back (look s); calm s after the last of them is out of range it settles and wanders home
	FLEE = { outnumber = 1, near = 22, keep = 34, calm = 3, speed = 17, wobble = 0.7, lookEvery = 3, lookChance = 0.35, look = { 0.5, 0.8 } },
	-- warning a player off (state "warn", user 2026-12-03: "far off where they can see, they stare at the player and warn,
	-- an obvious arm sway; when I run from them they stare at me"): seeing a player further than close, it stands and
	-- stares, arms waving over its head (ZombieClient); it charges if they come within close, or stay within near for
	-- patience s; a player it gave up chasing it stares after too (no charging then unless they come close); out of
	-- sight lose s, or past SIGHT + 15: it stops
	WARN = { close = 14, near = 25, patience = 8, lose = 3 },
}, { __index = Z })

local zombies = {}

local sightParams = RaycastParams.new()
sightParams.FilterType = Enum.RaycastFilterType.Exclude
sightParams.IgnoreWater = true

-- ---- setting a zombie up: its look-only mesh parts welded to the R6 parts they cover, everything unanchored
-- (t: a caveman's hair)
local COVERS = { Body = "Torso", R_Arm = "Right Arm", L_Arm = "Left Arm", R_Leg = "Right Leg", L_Leg = "Left Leg", Hat = "Head", t = "Head" }

local function setup(model)
	if zombies[model] then
		return
	end
	-- (a player's own character is never a zombie, whatever the player's name - 2026-11-29 bug hunt: a player called
	-- "Zombie..." was turned into one and clawed itself to death)
	if Players:GetPlayerFromCharacter(model) then
		return
	end
	local hum = model:FindFirstChildOfClass("Humanoid")
	local root = model:FindFirstChild("HumanoidRootPart")
	if not hum or not root or hum.RigType ~= Enum.HumanoidRigType.R6 then
		return
	end
	for name, under in pairs(COVERS) do
		local p, base = model:FindFirstChild(name), model:FindFirstChild(under)
		if p and base and p:IsA("BasePart") and not p:FindFirstChild("ZombieWeld") then
			local w = Instance.new("WeldConstraint")
			w.Name = "ZombieWeld"
			w.Part0, w.Part1 = base, p
			w.Parent = p
			p.Massless = true
			p.CanCollide = false
			p.CanQuery = false
		end
	end
	for _, p in ipairs(model:GetDescendants()) do
		if p:IsA("BasePart") then
			p.Anchored = false
			p.CollisionGroup = "Zombies"
		end
	end
	-- (turning: not snapped round by the Humanoid - held to the way it's heading by an AlignOrientation)
	hum.AutoRotate = false
	local att = root:FindFirstChild("ZombieTurnAtt") or Instance.new("Attachment")
	att.Name = "ZombieTurnAtt"
	att.Parent = root
	local align = root:FindFirstChild("ZombieTurn") or Instance.new("AlignOrientation")
	align.Name = "ZombieTurn"
	align.Mode = Enum.OrientationAlignmentMode.OneAttachment
	align.Attachment0 = att
	align.RigidityEnabled = false
	align.MaxTorque = math.huge
	align.MaxAngularVelocity = 20 -- (14 rad/s turning up close)
	align.Responsiveness = 30
	local look = Vector3.new(root.CFrame.LookVector.X, 0, root.CFrame.LookVector.Z)
	align.CFrame = CFrame.lookAt(Vector3.zero, look.Magnitude > 0.01 and look or Vector3.new(0, 0, -1))
	align.Parent = root
	hum.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
	hum.HealthDisplayType = Enum.HumanoidHealthDisplayType.AlwaysOff
	hum.WalkSpeed = Z.WANDER_SPEED
	pcall(function()
		root:SetNetworkOwner(nil)
	end)
	CollectionService:AddTag(model, "Zombie")
	model:SetAttribute("ZState", "idle")
	-- (swimming - 2026-12-03: in water the humanoid swims by itself; ZombieClient draws the paddle from ZSwim)
	model:SetAttribute("ZSwim", false)
	hum.StateChanged:Connect(function(_, new)
		model:SetAttribute("ZSwim", new == Enum.HumanoidStateType.Swimming)
	end)
	local me = {
		model = model, hum = hum, root = root, home = root.Position,
		state = "idle", nextThink = 0, nextMove = 0, idleUntil = os.clock() + math.random() * 3,
		target = nil, lastSeen = 0, nextAttack = 0, attackSide = 1,
		path = nil, pathIndex = 0, nextPath = 0, stuckSince = nil, lastPos = root.Position,
		align = align, runner = model:GetAttribute("ZRunner") == true, ignore = setmetatable({}, { __mode = "k" }),
	}
	-- (a caveman: its own numbers - CAVE)
	me.caveman = model:GetAttribute("Caveman") == true
	me.Z = me.caveman and CAVE or Z
	me.chaseSpeed = me.runner and me.Z.RUN_SPEED or me.Z.CHASE_SPEED
	zombies[model] = me
	hum.Died:Connect(function()
		me.state = "dead"
		model:SetAttribute("ZState", "dead")
	end)
	-- (hurt: think() turns it on whoever is near, if it wasn't after anyone)
	local lastHp = hum.Health
	hum.HealthChanged:Connect(function(hp)
		if hp < lastHp and hp > 0 then
			me.hurtAt = os.clock()
		end
		lastHp = hp
	end)
	model.AncestryChanged:Connect(function(_, parent)
		if not parent then
			zombies[model] = nil
		end
	end)
end

-- ---- moving: think() only says where to go (a goal and a speed); steer() walks it there every frame
local function move(me, pos, speed)
	me.goal, me.goalSpeed = pos, speed
end
local function stop(me)
	me.goal = nil
end

local function flat(v)
	return Vector3.new(v.X, 0, v.Z)
end

-- every frame: toward the goal, away from zombies too close, turning at its turn rate - walking only the way it
-- faces (slower while still turning, standing to turn round when the way is behind it)
local function steer(me, dt)
	local Z = me.Z -- (a caveman: its own numbers - CAVE)
	if me.state == "dead" or me.hum.Health <= 0 then
		return
	end
	-- (knocked down by an animal - ZombieRagdoll's ZombieKnock, 2026-12-03: it lies there, no steering till it's up)
	if me.model:GetAttribute("Ragdolled") == true then
		me.hum:Move(Vector3.zero)
		return
	end
	-- (staggered by a spear - BowServer sets StaggerUntil / StaggerDir / StaggerPower: it stumbles back about half a
	-- step along the blow, still facing the way it was, slowing to a stop - 2026-11-26)
	local staggerLeft = (me.model:GetAttribute("StaggerUntil") or 0) - workspace:GetServerTimeNow()
	if staggerLeft > 0 then
		local dir = me.model:GetAttribute("StaggerDir")
		local k = math.clamp(staggerLeft / 0.35, 0, 1)
		me.hum.WalkSpeed = 9 * (me.model:GetAttribute("StaggerPower") or 1) * k
		me.hum:Move(typeof(dir) == "Vector3" and dir or Vector3.zero)
		return
	end
	local pos = me.root.Position
	-- (a lunge: a burst straight at them)
	if me.lungeUntil and os.clock() < me.lungeUntil and me.lungeDir then
		me.heading = me.lungeDir
		me.turnErr = 0
		me.hum.WalkSpeed = Z.LUNGE_SPEED
		me.hum:Move(me.lungeDir)
		me.align.CFrame = CFrame.lookAt(Vector3.zero, me.heading)
		return
	end
	local want
	if me.goal then
		local d = flat(me.goal - pos)
		if d.Magnitude > (me.state == "attack" and 0.4 or 1) then
			want = d.Unit
		end
	end
	local push = Vector3.zero
	for _, other in pairs(zombies) do
		if other ~= me and other.state ~= "dead" and other.caveman == me.caveman then -- (not from the other side: they fight)
			local dv = flat(pos - other.root.Position)
			local dist = dv.Magnitude
			if dist < Z.SPACE and dist > 0.01 then
				local k = (Z.SPACE - dist) / Z.SPACE
				push += dv.Unit * (k + k * k * 2)
			end
		end
	end
	if push.Magnitude > 0.01 then
		local w = (want or Vector3.zero) + push * 2.4
		want = w.Magnitude > 0.1 and w.Unit or nil
	end
	if not me.heading then
		local look = flat(me.root.CFrame.LookVector)
		me.heading = look.Magnitude > 0.01 and look.Unit or Vector3.new(0, 0, -1)
	end
	local rate = (me.state == "chase" or me.state == "attack" or me.state == "flee") and (me.runner and Z.TURN.run or Z.TURN.chase) or Z.TURN.wander
	me.turnErr = 0
	if me.direct and me.faceDir then
		-- (close: it steps straight at them - sideways / back too - and turns to face them fast)
		local face = me.faceDir
		local cross = me.heading.X * face.Z - me.heading.Z * face.X
		local angle = math.atan2(-cross, me.heading:Dot(face))
		local step = math.clamp(angle, -Z.TURN.close * dt, Z.TURN.close * dt)
		local c, s = math.cos(step), math.sin(step)
		me.heading = Vector3.new(me.heading.X * c + me.heading.Z * s, 0, -me.heading.X * s + me.heading.Z * c).Unit
		me.hum.WalkSpeed = me.goalSpeed or Z.CHASE_SPEED
		me.hum:Move(want or Vector3.zero)
	elseif want then
		local cross = me.heading.X * want.Z - me.heading.Z * want.X
		local angle = math.atan2(-cross, me.heading:Dot(want))
		local step = math.clamp(angle, -rate * dt, rate * dt)
		local c, s = math.cos(step), math.sin(step)
		me.heading = Vector3.new(me.heading.X * c + me.heading.Z * s, 0, -me.heading.X * s + me.heading.Z * c).Unit
		me.turnErr = math.abs(angle - step)
		local k = me.turnErr > 1.6 and 0 or math.clamp(math.cos(me.turnErr), 0, 1)
		me.hum.WalkSpeed = (me.goalSpeed or Z.WANDER_SPEED) * k
		me.hum:Move(k > 0 and me.heading or Vector3.zero)
	else
		me.hum:Move(Vector3.zero)
	end
	me.align.CFrame = CFrame.lookAt(Vector3.zero, me.heading)
end

-- a clear line from a to b? walls, terrain, trees block it; glass, leaves - see-through or not solid - don't (not
-- other zombies, not the player's own body)
-- solid: a glass pane / an invisible wall that's solid blocks it too (a swipe through a window hit, 2026-11-30)
local function clearLine(from, to, char, solid)
	local list = { char }
	for m in pairs(zombies) do
		table.insert(list, m)
	end
	for _ = 1, 4 do
		sightParams.FilterDescendantsInstances = list
		local hit = workspace:Raycast(from, to - from, sightParams)
		if not hit then
			return true
		end
		local p = hit.Instance
		-- (a built wall / floor: its look is a mesh rays go through, its solid part an invisible "Collider" - that hides you
		-- like any wall: they saw and hit people through built walls, user video 2026-12-03)
		if p ~= workspace.Terrain and p:IsA("BasePart") and p.Name ~= "Collider" and ((p.Transparency >= 0.5 and not solid) or not p.CanCollide) then
			table.insert(list, p)
		else
			return false
		end
	end
	return false
end
-- can it see this spot from its eyes?
local function canSee(me, char, at)
	local head = me.model:FindFirstChild("Head") or me.root
	return clearLine(head.Position, at, char)
end
-- can it see them? their body or their head showing (a low wall doesn't hide a head); fov: only in front of it, or
-- right by it
local function sees(me, char, fov)
	local Z = me.Z -- (a caveman: its own numbers - CAVE)
	local troot = char:FindFirstChild("HumanoidRootPart")
	if not troot then
		return false
	end
	local from = (me.model:FindFirstChild("Head") or me.root).Position
	local to = troot.Position - from
	if fov and to.Magnitude > Z.NEAR_SENSE then
		local look, f = flat(me.root.CFrame.LookVector), flat(to)
		if look.Magnitude > 0.1 and f.Magnitude > 0.1 and look.Unit:Dot(f.Unit) < math.cos(math.rad(Z.FOV / 2)) then
			return false
		end
	end
	local th = char:FindFirstChild("Head")
	return clearLine(from, troot.Position, char) or (th ~= nil and clearLine(from, th.Position, char))
end
-- can it hear them? their steps: a sprint carries far, a walk less, a crouch hardly; standing still nothing; through a
-- wall much less
local function hears(me, char, hum, root, d)
	local Z = me.Z -- (a caveman: its own numbers - CAVE)
	local speed = flat(root.AssemblyLinearVelocity).Magnitude
	-- (a wall between: not heard at all - right up against a wall on the other side it noticed you, user 2026-11-30;
	-- HEAR_WALL no longer used)
	if speed < 1 then
		return d <= 2.5 and clearLine(me.root.Position, root.Position, char)
	end
	local crouch = hum.WalkSpeed <= Z.CROUCH_SPEED and speed <= Z.CROUCH_SPEED + 1
	local range = crouch and Z.HEAR_CROUCH or (speed > 18 and Z.HEAR_SPRINT or Z.HEAR)
	if d > range then
		return false
	end
	return clearLine(me.root.Position, root.Position, char)
end

-- the player it notices: the nearest one it can see / hear
-- (terrain water at this point?)
local function waterAt(p)
	local ok, m = pcall(function()
		return workspace.Terrain:ReadVoxels(Region3.new(p - Vector3.new(0.5, 0.5, 0.5), p + Vector3.new(0.5, 0.5, 0.5)):ExpandToGrid(4), 4)
	end)
	return ok and m[1] and m[1][1] and m[1][1][1] == Enum.Material.Water or false
end
-- (a player with the head under the water - WATER_NOTICE)
local function underwater(char)
	local head = Players:GetPlayerFromCharacter(char) and char:FindFirstChild("Head")
	if not head then
		return false
	end
	return waterAt(head.Position)
end

local function findTarget(me, now)
	local Z = me.Z -- (a caveman: its own numbers - CAVE)
	local best, bestD
	-- (whom: the players - and the other side: a zombie goes for cavemen too, a caveman for zombies)
	local cands = {}
	for _, player in ipairs(Players:GetPlayers()) do
		if player.Character then
			table.insert(cands, player.Character)
		end
	end
	for m, other in pairs(zombies) do
		if other.caveman ~= me.caveman and other.state ~= "dead" then
			table.insert(cands, m)
		end
	end
	for _, char in ipairs(cands) do
		local hum = char and char:FindFirstChildOfClass("Humanoid")
		local root = char and char:FindFirstChild("HumanoidRootPart")
		local d = root and (root.Position - me.root.Position).Magnitude
		local leftAlone = d and d > Z.HEAR and (me.ignore[char] or 0) > now
		local outside = root and (flat(root.Position) - flat(me.home)).Magnitude > Z.LEASH - Z.LEASH_MARGIN
		if hum and root and hum.Health > 0 and not leftAlone and not (outside and d > Z.HEAR) then
			-- (crouching: asked for (WalkSpeed) AND really moving that slowly - the client sets its own speed)
			local crouch = hum.WalkSpeed <= Z.CROUCH_SPEED and flat(root.AssemblyLinearVelocity).Magnitude <= Z.CROUCH_SPEED + 1
			local sight = crouch and Z.SIGHT * 0.5 or Z.SIGHT
			if ((d <= sight and sees(me, char, true)) or hears(me, char, hum, root, d)) and (d <= Z.WATER_NOTICE or not underwater(char)) and (d <= Z.WATER_FOLLOW or not waterAt(root.Position)) then
				if not bestD or d < bestD then
					best, bestD = char, d
				end
			end
		end
	end
	return best
end

local function setState(me, state)
	if me.state ~= state then
		me.state = state
		me.model:SetAttribute("ZState", state)
	end
end

-- ---- wandering: a spot near home with ground under it and nothing in the way
local groundParams = RaycastParams.new()
groundParams.FilterType = Enum.RaycastFilterType.Exclude
groundParams.IgnoreWater = false
-- (water on the ground between a and b - a third and two thirds of the way: wandering, it won't go that way)
local function crossesWater(a, b)
	-- (already in the water: any way out will do)
	if waterAt(a) then
		return false
	end
	for _, f in ipairs({ 0.33, 0.66 }) do
		local p = a:Lerp(b, f)
		local down = workspace:Raycast(p + Vector3.new(0, 8, 0), Vector3.new(0, -20, 0), groundParams)
		if down and down.Material == Enum.Material.Water then
			return true
		end
	end
	return false
end

local function wanderSpot(me)
	local Z = me.Z -- (a caveman: its own numbers - CAVE)
	groundParams.FilterDescendantsInstances = { me.model }
	for _ = 1, 10 do
		local a = math.random() * math.pi * 2
		local r = math.sqrt(math.random()) * Z.WANDER_RADIUS
		local p = me.home + Vector3.new(math.cos(a) * r, 0, math.sin(a) * r)
		if (flat(p) - flat(me.root.Position)).Magnitude > 5 then
			local down = workspace:Raycast(p + Vector3.new(0, 8, 0), Vector3.new(0, -20, 0), groundParams)
			if down and down.Material ~= Enum.Material.Water and not crossesWater(me.root.Position, down.Position) then
				local from = me.root.Position
				local to = down.Position + Vector3.new(0, 3, 0)
				if not workspace:Raycast(from, to - from, groundParams) then
					return down.Position
				end
			end
		end
	end
	return nil
end

-- ---- chasing: straight at them when the way is clear, else along a path (worked out at most once a second)
local function chaseTo(me, goal, real)
	groundParams.FilterDescendantsInstances = { me.model, me.target }
	local from = me.root.Position
	local clear = not workspace:Raycast(from, goal - from, groundParams)
	-- (a caveman: never a way round - straight at them, into the wall if there is one)
	if clear or me.caveman then
		me.path = nil
		move(me, goal, me.chaseSpeed)
		return
	end
	-- (at most once a second, one at a time - a path that can't be found isn't asked for again every think)
	if os.clock() >= me.nextPath and not me.pathBusy then
		me.nextPath = os.clock() + 1
		me.pathBusy = true
		local path = PathfindingService:CreatePath({ AgentRadius = 2, AgentHeight = 5, AgentCanJump = true })
		local ok = pcall(function()
			path:ComputeAsync(from, real or goal)
		end)
		if ok and path.Status == Enum.PathStatus.Success then
			me.path, me.pathIndex = path:GetWaypoints(), 2
		else
			me.path = nil
		end
		me.pathBusy = false
	end
	local wp = me.path and me.path[me.pathIndex]
	if wp then
		if (flat(wp.Position) - flat(from)).Magnitude < 2.5 then
			me.pathIndex += 1
			wp = me.path[me.pathIndex]
		end
	end
	if wp then
		if wp.Action == Enum.PathWaypointAction.Jump then
			me.hum.Jump = true
		end
		move(me, wp.Position, me.chaseSpeed)
	else
		move(me, goal, me.chaseSpeed)
	end
end

-- ---- a swipe at them: the damage lands after `windup` if they're still in reach (a wall / a shield in the way stops it)
-- ---- a caveman dazed a moment (kind: "stare" / "miss" / "chest" - ZombieClient draws it from CaveDaze*)
local function daze(me, now, kind, range)
	local t = range[1] + math.random() * (range[2] - range[1])
	me.dazeUntil, me.dazeKind = now + t, kind
	me.model:SetAttribute("CaveDazeKind", kind)
	me.model:SetAttribute("CaveDazeFor", t)
	me.model:SetAttribute("CaveDaze", workspace:GetServerTimeNow())
end

local function strike(me, char, thum, troot, windup, now)
	local Z = me.Z -- (a caveman: its own numbers - CAVE)
	me.nextAttack = now + Z.ATTACK_EVERY
	me.attackSide = -me.attackSide
	me.model:SetAttribute("ZAttackSide", me.attackSide)
	me.model:SetAttribute("ZAttack", workspace:GetServerTimeNow())
	task.delay(windup, function()
		if me.hum.Health > 0 and thum.Health > 0 and troot.Parent
			and (me.model:GetAttribute("StaggerUntil") or 0) <= workspace:GetServerTimeNow() then
			local dd = (troot.Position - me.root.Position).Magnitude
			if dd <= Z.HIT_REACH and clearLine((me.model:FindFirstChild("Head") or me.root).Position, troot.Position, char, true)
				and not Shield.blocked(char, troot.Position - me.root.Position, me.model) then
				-- (a zombie / caveman hit: it knows who did it - think() turns it on that one)
				local victim = zombies[char]
				if victim then
					victim.hurtBy, victim.hurtByAt = me.model, os.clock()
				end
				thum:TakeDamage(Z.DAMAGE)
			elseif me.caveman then
				-- (a caveman that hit air: thrown off balance by its own swing, it stands there confused)
				daze(me, os.clock(), "miss", Z.DAZE_MISS)
			end
		end
	end)
end

-- ---- giving up on someone: stops and stands a moment, then (from idle, being far from home) walks all the way back
local function goHome(me, now)
	local Z = me.Z -- (a caveman: its own numbers - CAVE)
	-- (a caveman giving up on a player still about: it stands and stares after them - "warn")
	local troot = me.caveman and me.state ~= "warn" and me.target and Players:GetPlayerFromCharacter(me.target)
		and me.target:FindFirstChild("HumanoidRootPart")
	local thum = troot and me.target:FindFirstChildOfClass("Humanoid")
	if thum and thum.Health > 0 and (troot.Position - me.root.Position).Magnitude < Z.SIGHT + 15 then
		me.path = nil
		stop(me)
		me.warnSince, me.warnCalm, me.lastSeen = now, true, now
		setState(me, "warn")
		return
	end
	me.direct, me.faceDir, me.tPrev, me.tVel = false, nil, nil, nil
	me.target = nil
	me.path = nil
	stop(me)
	setState(me, "idle")
	me.idleUntil = now + Z.GIVE_UP_PAUSE
end

-- ---- one think
local function think(me, now)
	local Z = me.Z -- (a caveman: its own numbers - CAVE)
	if me.hum.Health <= 0 then
		setState(me, "dead")
		return
	end
	if me.state == "dead" then
		return
	end
	-- (knocked down by an animal: no swipe till it's up, and a moment after)
	if me.model:GetAttribute("Ragdolled") == true then
		me.nextAttack = math.max(me.nextAttack, now + 0.8)
		return
	end
	-- (staggering: no swipe until it has its feet again)
	if (me.model:GetAttribute("StaggerUntil") or 0) > workspace:GetServerTimeNow() then
		me.nextAttack = math.max(me.nextAttack, now + 0.4)
		return
	end
	-- (a caveman dazed - it has just seen you, missed you, or is beating its chest: nothing else till that's over;
	-- staring, it slowly turns to face you)
	if me.dazeUntil then
		if now < me.dazeUntil then
			stop(me)
			me.stuckSince = nil
			local troot = me.dazeKind == "stare" and me.target and me.target:FindFirstChild("HumanoidRootPart")
			local to = troot and flat(troot.Position - me.root.Position) or nil
			me.direct = to ~= nil and to.Magnitude > 0.1
			me.faceDir = me.direct and to.Unit or nil
			me.nextAttack = math.max(me.nextAttack, now + 0.3)
			return
		end
		me.dazeUntil = nil
		me.lastSeen = now
	end
	local rootPos = me.root.Position
	-- (swimming: where it went in - WATER_SWIM)
	if me.hum:GetState() == Enum.HumanoidStateType.Swimming then
		me.waterFrom = me.waterFrom or rootPos
	else
		me.waterFrom = nil
	end

	-- (stuck: trying to move but not getting anywhere for a moment - jump)
	if (me.state == "chase" or me.state == "wander") and (me.turnErr or 0) < 0.5 then
		if (rootPos - me.lastPos).Magnitude < 0.3 then
			me.stuckSince = me.stuckSince or now
			if now - me.stuckSince > 1.2 then
				me.hum.Jump = true
				me.stuckSince = nil
				if me.state == "wander" then
					setState(me, "idle")
					me.idleUntil = now + 1
				end
			end
		else
			me.stuckSince = nil
		end
	end
	me.lastPos = rootPos

	-- (hit by someone - from behind, unseen: it turns on the nearest player close by)
	if me.hurtAt and now - me.hurtAt < 0.5 and me.state ~= "chase" and me.state ~= "attack" then
		local best, bd
		-- (hurt by one of the other side's swings: it turns on that one, not on a player)
		local by = me.hurtBy and now - (me.hurtByAt or 0) < 1 and zombies[me.hurtBy]
		if by and by.state ~= "dead" then
			best, bd = me.hurtBy, (by.root.Position - rootPos).Magnitude
		end
		for _, player in ipairs(by and {} or Players:GetPlayers()) do
			local c = player.Character
			local r = c and c:FindFirstChild("HumanoidRootPart")
			local h = c and c:FindFirstChildOfClass("Humanoid")
			local dd = r and (r.Position - rootPos).Magnitude
			if r and h and h.Health > 0 and dd < Z.HURT_ALERT and (not bd or dd < bd) then
				best, bd = c, dd
			end
		end
		if best then
			me.target = best
			me.lastSeen = now
			-- (it knows where the hit came from, not where they go after: it heads there and looks)
			me.lastKnown, me.lastVel = best.HumanoidRootPart.Position, Vector3.zero
			-- (shot from far: it doesn't count them "outrun" before it has come that far)
			me.outrun = math.max(Z.OUTRUN, bd + 40)
			me.ignore[best] = nil
			me.model:SetAttribute("ZAlert", workspace:GetServerTimeNow())
			setState(me, "chase")
			if me.caveman then
				daze(me, now, "stare", Z.DAZE_SPOT)
				me.nextChest = now + Z.CHEST.every
			end
		end
		me.hurtAt = nil
	end

	-- (a caveman outnumbered by zombies close - FLEE.outnumber: it panics and runs - away from them, not very well: its line wanders, it
	-- veers off walls, now and then it stops to look back; FLEE.calm s after they're out of range it settles down)
	if me.caveman then
		local n, centre, nearest, nd = 0, Vector3.zero, nil, nil
		local near = me.state == "flee" and Z.FLEE.keep or Z.FLEE.near
		for m, other in pairs(zombies) do
			if not other.caveman and other.state ~= "dead" and other.hum.Health > 0 then
				local dd = (other.root.Position - rootPos).Magnitude
				if dd < near then
					n += 1
					centre += other.root.Position
					if not nd or dd < nd then
						nearest, nd = m, dd
					end
				end
			end
		end
		-- (its side there: the cavemen close by, itself too)
		local allies = 1
		for _, other in pairs(zombies) do
			if other ~= me and other.caveman and other.state ~= "dead" and other.hum.Health > 0
				and (other.root.Position - rootPos).Magnitude < near then
				allies += 1
			end
		end
		if n > 0 and n >= allies + Z.FLEE.outnumber then
			me.fleeFrom, me.fleeUntil, me.target = centre / n, now + Z.FLEE.calm, nearest
		end
		if me.fleeUntil and now < me.fleeUntil then
			if me.state ~= "flee" then
				setState(me, "flee")
				me.nextLook = now + 2
			end
			me.direct, me.faceDir, me.path = false, nil, nil
			if now >= (me.nextWobble or 0) then
				me.nextWobble = now + 1.5 + math.random() * 1.5
				me.wobble = (math.random() * 2 - 1) * Z.FLEE.wobble
			end
			local away = flat(rootPos - me.fleeFrom)
			if away.Magnitude < 0.1 then
				away = flat(me.root.CFrame.LookVector)
			end
			away = away.Unit
			local a = me.wobble or 0
			local dir = Vector3.new(away.X * math.cos(a) - away.Z * math.sin(a), 0, away.X * math.sin(a) + away.Z * math.cos(a))
			-- (a wall ahead: it veers off)
			groundParams.FilterDescendantsInstances = { me.model }
			-- (or water ahead: it veers off that too - KEEPING OUT OF THE WATER)
			local ahead = workspace:Raycast(rootPos + dir * 6 + Vector3.new(0, 6, 0), Vector3.new(0, -14, 0), groundParams)
			if workspace:Raycast(rootPos, dir * 6, groundParams) or (ahead and ahead.Material == Enum.Material.Water) then
				me.wobble = -(me.wobble or 0) + (math.random() < 0.5 and 1.2 or -1.2)
				me.nextWobble = now + 1
			end
			if now >= (me.nextLook or 0) then
				me.nextLook = now + Z.FLEE.lookEvery
				if math.random() < Z.FLEE.lookChance then
					stop(me)
					daze(me, now, "stare", Z.FLEE.look)
					return
				end
			end
			move(me, rootPos + dir * 12, Z.FLEE.speed)
			return
		elseif me.state == "flee" then
			me.fleeUntil = nil
			goHome(me, now)
			return
		end
	end

	-- someone to go for?
	if me.state ~= "chase" and me.state ~= "attack" and me.state ~= "warn" then
		local char = findTarget(me, now)
		-- (a caveman seeing a player not yet close: it stands its ground and warns them off first - "warn" below)
		if char and me.caveman and Players:GetPlayerFromCharacter(char)
			and (char.HumanoidRootPart.Position - rootPos).Magnitude > Z.WARN.close then
			me.target, me.lastSeen, me.warnSince, me.warnCalm = char, now, now, false
			stop(me)
			setState(me, "warn")
			return
		end
		if char then
			me.target = char
			me.lastSeen = now
			me.lastKnown, me.lastVel = char.HumanoidRootPart.Position, Vector3.zero
			me.outrun = Z.OUTRUN
			me.model:SetAttribute("ZAlert", workspace:GetServerTimeNow())
			setState(me, "chase")
			if me.caveman then
				-- (a caveman: slow on the uptake - it stands and stares at you a moment first)
				daze(me, now, "stare", Z.DAZE_SPOT)
				me.nextChest = now + Z.CHEST.every
			end
		end
	end

	-- (a caveman warning a player off: stands facing them, staring - the arm waving is ZombieClient's; too close, or
	-- hanging about too long, it charges; out of sight / far off, it stops)
	if me.state == "warn" then
		local char = me.target
		local troot = char and char.Parent and char:FindFirstChild("HumanoidRootPart")
		local thum = troot and char:FindFirstChildOfClass("Humanoid")
		if not thum or thum.Health <= 0 then
			goHome(me, now)
			return
		end
		local d = (troot.Position - rootPos).Magnitude
		local visible = sees(me, char, false) and (d <= Z.WATER_NOTICE or not underwater(char))
		if visible then
			me.lastSeen = now
		end
		if now - me.lastSeen > Z.WARN.lose or d > Z.SIGHT + 15 then
			goHome(me, now)
			return
		end
		stop(me)
		me.stuckSince = nil
		local to = flat(troot.Position - rootPos)
		me.direct = to.Magnitude > 0.1
		me.faceDir = me.direct and to.Unit or nil
		if visible and (d <= Z.WARN.close or (not me.warnCalm and d <= Z.WARN.near and now - (me.warnSince or now) > Z.WARN.patience)) then
			me.lastKnown, me.lastVel, me.outrun = troot.Position, Vector3.zero, Z.OUTRUN
			me.ignore[char] = nil
			me.model:SetAttribute("ZAlert", workspace:GetServerTimeNow())
			setState(me, "chase")
		end
		return
	end

	if me.state == "chase" or me.state == "attack" then
		local char = me.target
		local thum = char and char.Parent and char:FindFirstChildOfClass("Humanoid")
		local troot = char and char:FindFirstChild("HumanoidRootPart")
		-- (past its leash it gives up - unless it has them right there: then it keeps at them, no turning back and forth
		-- at the edge)
		local tooFar = troot and ((flat(rootPos) - flat(me.home)).Magnitude > Z.LEASH and (troot.Position - rootPos).Magnitude > Z.HEAR
			or (troot.Position - rootPos).Magnitude > (me.outrun or Z.OUTRUN))
		-- (out in the water: someone further than WATER_FOLLOW off in it, or itself WATER_SWIM out from the shore - it
		-- turns back)
		local wetFar = troot ~= nil and ((troot.Position - rootPos).Magnitude > Z.WATER_FOLLOW and waterAt(troot.Position)
			or (me.waterFrom ~= nil and (flat(rootPos) - flat(me.waterFrom)).Magnitude > Z.WATER_SWIM))
		if not thum or not troot or thum.Health <= 0 or tooFar or wetFar then
			if char then
				me.ignore[char] = now + Z.GIVE_UP_FOR
			end
			goHome(me, now)
			return
		end
		-- (does it know where they are? in sight, heard, or right on it - else it goes on what it last knew)
		local real = troot.Position
		local d3 = (real - rootPos).Magnitude
		-- (dived under the water out of reach: lost - and soon given up on, WATER_SEARCH)
		local wet = d3 > Z.WATER_NOTICE and underwater(char)
		local visible = not wet and (sees(me, char, false) or hears(me, char, thum, troot, d3))
		if visible then
			-- (their speed, from where they were last think - it goes for where they'll be)
			if me.tPrev and now > me.tPrevT then
				local v = flat(real - me.tPrev) / (now - me.tPrevT)
				if v.Magnitude > 40 then
					v = Vector3.zero -- (a teleport / a respawn)
				end
				me.tVel = (me.tVel or Vector3.zero):Lerp(v, 0.5)
			end
			me.tPrev, me.tPrevT = real, now
			me.lastSeen, me.lastKnown, me.lastVel = now, real, me.tVel or Vector3.zero
		else
			-- (lost them - behind a wall, in a base: to where it last knew they were, a little on the way they were going,
			-- and it looks about there; nothing for SEARCH s - it gives up)
			me.tPrev = nil
			if now - me.lastSeen > (wet and Z.WATER_SEARCH or Z.SEARCH) then
				me.ignore[char] = now + Z.GIVE_UP_FOR
				goHome(me, now)
				return
			end
		end
		local tp = visible and real
			or (me.lastKnown or real) + (me.lastVel or Vector3.zero) * math.min(now - me.lastSeen, 1.2)
		local d = (flat(tp) - flat(rootPos)).Magnitude
		-- (close: straight at them, facing them; aimed where they're going - a circle / a zigzag is cut across)
		me.direct = visible and d < Z.CLOSE
		local toThem = flat(tp - rootPos)
		me.faceDir = toThem.Magnitude > 0.1 and toThem.Unit or nil
		-- (a caveman: LEAD 0 - where you are, not where you'll be)
		local aim = visible and tp + (me.tVel or Vector3.zero) * math.clamp(d / me.chaseSpeed, math.min(0.15, Z.LEAD), Z.LEAD) or tp
		if not visible and d < 3 then
			-- (where it last knew they were - nobody: it stands and looks about - standing on purpose, not stuck: no
			-- hops, 2026-11-30)
			stop(me)
			me.stuckSince = nil
			me.direct = false
			setState(me, "chase")
			return
		end
		if visible and d <= Z.REACH and math.abs(tp.Y - rootPos.Y) < 4 then
			setState(me, "attack")
			-- (keep on them, pressing in - it follows them round)
			local off = flat(rootPos - tp)
			move(me, aim + (off.Magnitude > 0.1 and off.Unit or Vector3.zero) * 2.2, me.chaseSpeed * 0.9)
			if now >= me.nextAttack then
				strike(me, char, thum, troot, Z.WINDUP, now)
			end
		else
			setState(me, "chase")
			-- (a few steps off, in sight: a lunge-swipe at them)
			if d <= Z.LUNGE_RANGE and d >= Z.LUNGE_MIN and now >= (me.nextLunge or 0) and now >= me.nextAttack - Z.ATTACK_EVERY + 0.6
				and math.abs(tp.Y - rootPos.Y) < 4 and canSee(me, char, troot.Position) then
				local dir = flat(aim - rootPos)
				-- (the way clear, and ground where it lands - no lunging into a rock / off a drop)
				local reach = dir.Magnitude > 0.1 and dir.Unit * Z.LUNGE_SPEED * Z.LUNGE_TIME or Vector3.zero
				groundParams.FilterDescendantsInstances = { me.model, char }
				local land = rootPos + reach
				local safe = dir.Magnitude > 0.1 and not workspace:Raycast(rootPos, reach, groundParams)
					and workspace:Raycast(land + Vector3.new(0, 2, 0), Vector3.new(0, -8, 0), groundParams) ~= nil
				if safe then
					me.nextLunge = now + Z.LUNGE_EVERY
					me.lungeDir = dir.Unit
					me.lungeUntil = now + Z.LUNGE_TIME
					me.model:SetAttribute("ZLunge", workspace:GetServerTimeNow()) -- (ZombieClient: the lunge's own pose)
					strike(me, char, thum, troot, Z.LUNGE_TIME + 0.05, now)
				end
			end
			-- (a caveman, now and then chasing: it stops to beat its chest)
			if me.caveman and visible and d > 8 and now >= (me.nextChest or 0) then
				me.nextChest = now + Z.CHEST.every
				if math.random() < Z.CHEST.chance then
					daze(me, now, "chest", { Z.CHEST.time, Z.CHEST.time })
					stop(me)
					return
				end
			end
			chaseTo(me, aim, tp)
		end
		return
	end

	-- wandering / standing about
	if me.state == "idle" then
		if now >= me.idleUntil then
			local far = (flat(rootPos) - flat(me.home)).Magnitude
			local spot = far > Z.WANDER_RADIUS + 6 and me.home or wanderSpot(me)
			if spot then
				me.wanderTo = spot
				-- (time enough to walk all the way back from a long chase)
				me.wanderUntil = now + math.max(10, far / Z.WANDER_SPEED + 4)
				setState(me, "wander")
				move(me, spot, Z.WANDER_SPEED)
			else
				me.idleUntil = now + 2
			end
		end
	elseif me.state == "wander" then
		local to = me.wanderTo or me.home
		if (flat(to) - flat(rootPos)).Magnitude < 2 or now > (me.wanderUntil or 0) then
			stop(me)
			setState(me, "idle")
			me.idleUntil = now + 3 + math.random() * 6
		else
			move(me, to, Z.WANDER_SPEED)
		end
	end
end

-- ---- finding the zombies (now and any added later)
local function consider(inst)
	if inst:IsA("Model") and (inst.Name:sub(1, 6) == "Zombie" or CollectionService:HasTag(inst, "Zombie")) then
		task.defer(setup, inst)
	end
end
for _, inst in ipairs(workspace:GetChildren()) do
	consider(inst)
end
workspace.ChildAdded:Connect(consider)

RunService.Heartbeat:Connect(function(dt)
	for _, me in pairs(zombies) do
		local ok, err = pcall(steer, me, dt)
		if not ok then
			warn("ZombieAI steer: " .. tostring(err))
		end
	end
	local now = os.clock()
	for _, me in pairs(zombies) do
		if now >= me.nextThink then
			me.nextThink = now + Z.THINK
			local ok, err = pcall(think, me, now)
			if not ok then
				warn("ZombieAI: " .. tostring(err))
			end
		end
	end
end)