-- LionBrain: ONE client script that runs every lion in the game (CollectionService tag "Lion").
-- Put it in StarterPlayer > StarterPlayerScripts as a LocalScript. Each lion model (SKM_Lion_Male_Animations /
-- SKM_Lion_Female_Animations) needs its LionClips folder (baked clips); the server side is LionServer (damage,
-- ragdoll, the Hit event for weapons).
--
-- How the lions live (from lion research and videos):
--  * a pride: lions put near each other (spawns within PRIDE_LINK studs) are one pride. Where they are put is their
--    territory - a TERRITORY x TERRITORY square round the pride (model attribute "Territory" changes the size).
--  * they rest most of the day and the night (18-21 h a day): lying on the belly ("sphinx", head up, watching), flat
--    on the side asleep, sitting up now and then; yawning, licking a paw, looking about, ears and tail flicking. At
--    night the pride sleeps. Each lion rests on the spot where it was put, facing the way it was put.
--  * lying down: the hind end goes down first (it sits), the front paws walk forward and the chest goes down, then it
--    rolls onto its side hips first, the head last. Getting up is the other way round, front first.
--  * now and then (mostly at dusk and dawn) one gets up and patrols its territory - walks out to a few spots, sniffs,
--    the male marks and roars - sometimes a pride mate goes along; then they come back and lie down again.
--  * people: a lion sees someone ~28-34 studs off when nothing is in the way (watching them from further off; much less
--    if they crouch, keep still or are behind it; a sleeping lion only hears - footsteps - and lifts its head). Anyone
--    it spots INSIDE the territory is WARNED first (lions avoid a fight they don't need): the male gets up, takes a few
--    slow steps toward them, head low, stares and growls, then roars at them; if they stay (or come on) he mock-charges -
--    a burst at them that stops short, a snarl - and stands his ground growling; still there, or closer: the real charge.
--    A lioness stops and watches them (lying low if she was lying), tail flicking, growling if they come near; she goes
--    for them if they come close or the pride attacks. Running from a lion close by, or walking right up to one, sets it
--    off at once; backing away, it watches them go and settles, wary. The charge: the whole pride, up in a moment, runs
--    them down (far faster than a person) and bites them on the run - no paw strikes at a gallop. Caught up with someone who stands
--    and faces them, it's a close fight: paw strikes and bites, each lion on its own side. Someone knocked down gets
--    bitten where they lie, from different sides. Past the edge each lion keeps after them for its own 20-60 studs
--    more (so they don't all stop together); then it stops, stares (the male may roar), runs back and lies down -
--    watchful for a while. Someone just outside is watched, not chased. The lions never walk through each other.
--  * hit it (weapons fire model.Hit on the server): the pride goes for that player the same way.
-- (keeps its drawn body on the ground once it keeps still: asleep, lying, sitting, standing - AnimalGroundContact)
local GroundContact = require(game:GetService("ReplicatedStorage"):WaitForChild("AnimalGroundContact"))
-- (keeps out of every other animal's body, of any kind - AnimalSpace, 2026-11-29)
local Space = require(game:GetService("ReplicatedStorage"):WaitForChild("AnimalSpace"))
-- (shot from far away: the group runs off and settles somewhere new - AnimalRelocate)
local Relocate = require(game:GetService("ReplicatedStorage"):WaitForChild("AnimalRelocate"))
-- asleep on its side: the pack's pose (end of RollOver) is only partly rolled - the lion lay on its paws and a
-- tucked-down head with its trunk ~0.6 up. A little more roll about its spine and the head lifted at the neck lay it
-- flat (measured on the skin, trunk on the ground: head / hips / paws / tail within ~0.1-0.25 of it). Axes are in
-- each bone's own frame, measured on the rigs; AnimalGroundContact then sets the trunk on the ground.
local SIDE_FLAT = {
	female = { rootAxis = Vector3.new(-0.9975, -0.0649, 0.0269), roll = -0.25, neckAxis = Vector3.new(-0.1648, 0.9801, 0.1103), lift = 0.5 },
	male = { rootAxis = Vector3.new(-0.9944, -0.1060, -0.0002), roll = -0.2, neckAxis = Vector3.new(-0.0897, 0.9941, 0.0618), lift = 0.5 },
}
local RunService = game:GetService("RunService")
-- (UPDATE 140, 2026-12-06: one screen runs each species, the others show it - ReplicatedStorage.AnimalSync. What this
-- script makes on an animal is tagged (`Instance`), so a restart can clear it)
local AnimalSync = require(game:GetService("ReplicatedStorage"):WaitForChild("AnimalSync"))
local Instance = AnimalSync.instances
local Players = game:GetService("Players")
local CollectionService = game:GetService("CollectionService")
local Lighting = game:GetService("Lighting")
local PathfindingService = game:GetService("PathfindingService")

-- ============================================================================================
-- tunables
-- ============================================================================================
-- the territory: a square this many studs across, centred on the pride (model attribute "Territory" overrides)
local TERRITORY = 200
-- lions put within this of each other are one pride (more lions = more pride)
local PRIDE_LINK = 40
-- eyesight (studs), each lion somewhere in this range (someone walking in is spotted ~20-28 off - it takes a moment);
-- less for someone crouching / keeping still / behind it / at night, more for a while after a chase
local SIGHT_MIN, SIGHT_MAX = 28, 34
local CROUCH_SPEED = 9
local CROUCH_SIGHT = 0.5
local STILL_SIGHT = 0.75
local REAR_SIGHT = 0.7
local NIGHT_SIGHT = 0.85
local WARY_SIGHT = 1.25
-- asleep it only hears: someone running this close, walking, sneaking (awake: a third as far again); once it hears
-- something it lifts its head and looks
local HEAR_RUN, HEAR_WALK, HEAR_CROUCH = 40, 32, 6
-- the chase: it keeps after them until they're this far past the edge (each chase picks a number in between)
local CHASE_PAST_MIN, CHASE_PAST_MAX = 20, 60
-- (top speed in a chase, per rig: the lioness is the quicker; the male is heavier - see SEX below)
local CHASE_TIME = 60
-- someone who hit a lion with a weapon is chased this much further past the edge
local HIT_EXTRA = 40
-- walking about (studs/s): an unhurried lion's walk (the clips at about their own pace)
local WALK_SPEED = 3.0
local PATROL_SPEED = 3.2
local HOME_SPEED = 3.6
-- back home after a chase: an easy run (the last RETURN_WALK studs at a walk)
local RETURN_RUN_SPEED = 15
local RETURN_WALK = 14
-- getting into its spot: it comes round to this far behind the spot and walks forward into it (so it ends up facing
-- the way it was put, without turning round on the spot next to a mate lying beside it)
-- pride mates stop chasing at least this far apart (each picks its own distance past the edge; less in a big pride)
local CHASE_PAST_SPREAD = 12
-- at their resting spots mates may come this close (they lie side by side)
local HOME_GAP = 2.0
-- turning (radians per second)
local TURN_WALK, TURN_RUN = 1.6, 4.6
-- the fight: the bite on the run (reach from its middle, the jaws must be this close to them, how long it takes);
-- close up (someone not running) it stands FIGHT_DIST off on its own side of them (SLOT_GAP radians round from any
-- other lion) and strikes every FIGHT_COOL_MIN-MAX s; someone down it bites from MAUL_DIST off every MAUL_COOL_MIN-MAX s
local RUNBITE_REACH = 8
local RUNBITE_RADIUS = 3.2
local RUNBITE_TIME = 0.46
local FIGHT_RANGE = 7
local FIGHT_DIST = 6.0
local MAUL_DIST = 6.0
local SLOT_GAP = 2.0
-- a big pride: at most MAX_CLOSE lions at someone at once (each on its own side, set out evenly); any more circle them
-- RING_DIST off, spread out, snarling, and step in when there's room
local MAX_CLOSE = 3
local RING_DIST = 13
-- a big pride doesn't all charge: at most MAX_CHASERS go after one intruder; the others get up (or sit up) where they
-- are and watch them, tails lashing - and join in if the intruder comes within WATCH_JOIN of them
local MAX_CHASERS = 4
local WATCH_JOIN = 15
-- patrols: at most this many pride mates come along (in a line behind)
local MAX_FOLLOWERS = 2
local FIGHT_COOL_MIN, FIGHT_COOL_MAX = 0.8, 1.3
local MAUL_COOL_MIN, MAUL_COOL_MAX = 1.1, 1.6
local MAUL_TIME = 0.85
local MAUL_RADIUS = 4.2
-- its body for keeping apart from the others: from its head (this far ahead of its middle) to its rump (this far
-- behind), this wide
local BODY_FRONT, BODY_BACK, BODY_GAP = 4.4, 3.4, 2.4
-- (2026-12-03, user: "he can go through me, 0 collision") a person standing is solid to it too: its body line (head to
-- rump) is kept PLAYER_GAP from their middle - with FIGHT_DIST that's its nose just at them
local PLAYER_GAP = 1.6
-- the warning display (studs / s): how far the male steps toward them (never nearer than THREAT_STOP); this close it
-- goes at once (male / lioness); they're gone this far off; the mock charge stops this far short of them; still within
-- THREAT_STAY after it (or inside the territory this long), the real charge
local THREAT_STEP_MIN, THREAT_STEP_MAX = 3, 7
local THREAT_STOP = 16
local THREAT_CLOSE_M, THREAT_CLOSE_F = 7, 9
local THREAT_GONE = 42
local MOCK_SHORT_MIN, MOCK_SHORT_MAX = 5, 8
local MOCK_STOP = 12
local THREAT_STAY = 24
local THREAT_LONG = 40
-- after a chase it stays watchful this long (no deep sleep, sharper eyes)
local WARY_TIME = 60
-- the body: the nose this far ahead of the middle, the chest this high (walls)
local NOSE = 5
local CHEST = 2.6
-- the ground it walks over: up at most MAX_RISE over a stride, down at most MAX_DROP; no water deeper than MAX_WADE
local MAX_RISE = 1.8
local MAX_DROP = 4
local MAX_WADE = 2.2

-- per rig (measured): the ground each gait clip covers per second at rate 1; the attack (male: crouch, lunge, bite -
-- played from the lunge; female: rear up and swipe); the bones that do the damage
-- ============================================================================================
-- SOUNDS (2026-11-20, made with ElevenLabs - files in "Sounds/Lion"; ids are the uploaded Roblox audio,
-- "rbxassetid://0" = not uploaded yet: skipped). start / stop = the part of the file that is the sound (measured),
-- vol = loudness. The male's roar is timed to his Roar clip (the jaw opens 0.55 s in, wide to 2.0 s); a lioness has no
-- Roar clip: her roar opens her mouth and lifts her head on top of what she's doing.
-- ============================================================================================
local LION_SOUNDS = {
	roarM = { { id = "rbxassetid://130787251626199", start = 0.88, stop = 2.5, vol = 3.2 }, { id = "rbxassetid://126955629611637", start = 1.75, stop = 3.55, vol = 3.2 } },
	roarF = { { id = "rbxassetid://85086259630178", start = 0.42, stop = 2.3, vol = 1.6 }, { id = "rbxassetid://101308437665168", start = 0.85, stop = 2.25, vol = 1.6 } },
	growl = { { id = "rbxassetid://112627256518502", start = 0.17, stop = 2.85, vol = 3.0 }, { id = "rbxassetid://86589310220540", start = 0.32, stop = 2.5, vol = 1.6 } },
	snarl = { { id = "rbxassetid://110900572308956", start = 0, stop = 1.3, vol = 1.3 }, { id = "rbxassetid://90278238337315", start = 0, stop = 1.2, vol = 1.3 } },
	hurt = { { id = "rbxassetid://107125200900353", start = 0, stop = 0.7, vol = 1.6 }, { id = "rbxassetid://109677348855406", start = 0, stop = 0.7, vol = 2.6 } },
	grunt = { { id = "rbxassetid://125214283213662", start = 0.53, stop = 1.75, vol = 7 }, { id = "rbxassetid://89604421199760", start = 0.37, stop = 1.55, vol = 7 } },
	strike = { { id = "rbxassetid://75556890464952", start = 0.04, stop = 0.56, vol = 1.2 }, { id = "rbxassetid://92496437706597", start = 0.17, stop = 0.64, vol = 1.2 }, { id = "rbxassetid://129355235635390", start = 0.06, stop = 0.35, vol = 1.5 } },
}
-- how far each carries (studs): a roar carries a long way
local LION_SOUND_RANGE = { roarM = 600, roarF = 420, growl = 60, snarl = 100, hurt = 120, grunt = 30, strike = 45 }
-- the voice: one call at a time (a stronger one cuts in: hurt > roar > snarl > growl > grunt)
local LION_VOICE = { hurt = 5, roarM = 4, roarF = 4, snarl = 3, growl = 2, grunt = 1 }

local SEX = {
	male = {
		walkGround = 2.7, runGround = 16, sprintGround = 21.3, chaseSpeed = 42,
		-- up close: the crouching lunge-bite (played from the lunge), the paw strike, now and then a dash-in bite
		close = {
			{ clip = "Attack", start = 0.55, rate = 1.15, impact = 0.88, stop = 1.32, kind = "bite", rootMotion = true, hit = { "Jaw_M", "Head_M" }, radius = 3.0, reach = 9, minReach = 6.5, weight = 0.4 },
			{ clip = "Swipe", start = 0.05, rate = 1.1, impact = 0.56, stop = 1.12, kind = "swipe", hit = { "Fingers1_R" }, radius = 2.7, reach = 5.6, weight = 0.4 },
			{ lunge = true, kind = "bite", reach = 7, weight = 0.2 },
		},
		groom = { -1.09, 1.61, -1.5 },
		ears = { "Ear1_R" },
	},
	female = {
		walkGround = 3.5, runGround = 20, sprintGround = 28.5, chaseSpeed = 46,
		-- up close: the rear-up paw strike, or a dash-in bite
		close = {
			{ clip = "Attack", start = 0.05, rate = 1.1, impact = 0.55, stop = 1.12, kind = "swipe", hit = { "Fingers1_R", "Fingers1_L" }, radius = 2.7, reach = 5.6, weight = 0.62 },
			{ lunge = true, kind = "bite", reach = 7, weight = 0.38 },
		},
		groom = { 0.13, 0.70, -1.5 },
		ears = { "Ear1_L", "Ear1_R" },
	},
}
-- poses on top of the clips (measured on the rigs): the jaw opens with a negative turn; asleep on its side the neck
-- turned by HEAD_LIFT lifts the head off the ground
local HEAD_LIFT = -0.6
local YAWN_JAW = -0.8

local rng = Random.new()
local localPlayer = Players.LocalPlayer
-- the zombies / cavemen (ReplicatedStorage.NpcThreats, 2026-12-03): treated like someone walking / running about
local NpcThreats = require(game:GetService("ReplicatedStorage"):WaitForChild("NpcThreats"))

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

-- night: the pride sleeps (20:00-5:30); dusk and dawn are when lions are up and about
local function night()
	local h = Lighting.ClockTime
	return h >= 20 or h < 5.5
end
local function duskDawn()
	local h = Lighting.ClockTime
	return (h >= 17.5 and h < 20) or (h >= 5.5 and h < 8)
end
local function midday()
	local h = Lighting.ClockTime
	return h >= 11 and h < 16
end

-- the closest points of two segments (for keeping bodies apart)
local function closestOnSegments(p1, q1, p2, q2)
	local d1, d2, r = q1 - p1, q2 - p2, p1 - p2
	local a, e, f = d1:Dot(d1), d2:Dot(d2), d2:Dot(r)
	local s, t
	if a <= 1e-6 and e <= 1e-6 then
		return p1, p2
	end
	if a <= 1e-6 then
		s, t = 0, math.clamp(f / e, 0, 1)
	else
		local c = d1:Dot(r)
		if e <= 1e-6 then
			t, s = 0, math.clamp(-c / a, 0, 1)
		else
			local bb = d1:Dot(d2)
			local denom = a * e - bb * bb
			s = denom > 1e-9 and math.clamp((bb * f - c * e) / denom, 0, 1) or 0
			t = (bb * s + f) / e
			if t < 0 then
				t, s = 0, math.clamp(-c / a, 0, 1)
			elseif t > 1 then
				t, s = 1, math.clamp((bb - c) / a, 0, 1)
			end
		end
	end
	return p1 + d1 * s, p2 + d2 * t
end

-- a spring: eases into a move and out of it, never faster than maxV (no snaps, whatever comes next)
local function spring(x, v, goal, stiff, maxV, dt)
	local sub = math.max(1, math.ceil(dt / (1 / 60)))
	local h = dt / sub
	for _ = 1, sub do
		v += (stiff * (goal - x) - 2 * math.sqrt(stiff) * v) * h
		v = math.clamp(v, -maxV, maxV)
		x += v * h
	end
	return x, v
end

-- ============================================================================================
-- shared between all lions
-- ============================================================================================
local clipCache = {}
-- every running lion, and the prides they make up
local lions = {}
local prides = {}
local prideDirty = true
local now = 0
-- camera shake when a lion's attack lands on this player
local shakeTrauma = 0
-- the last time any lion's attack landed on this player (one at a time: no second lion piling in while they're down)
local lastHitOnMe = -math.huge
-- (UPDATE 140: the same for each other player - this screen runs the lions for everyone, AnimalSync)
local lastHitOnOther = setmetatable({}, { __mode = "k" })
if localPlayer and RunService.BindToRenderStep then
	RunService:BindToRenderStep("LionHitShake", Enum.RenderPriority.Camera.Value + 1, function(dt)
		if shakeTrauma <= 0 then
			return
		end
		local shake = shakeTrauma * shakeTrauma
		local t = os.clock() * 25
		local camera = workspace.CurrentCamera
		camera.CFrame *= CFrame.Angles(math.noise(t, 0) * shake * math.rad(3), math.noise(0, t) * shake * math.rad(3), math.noise(t, t) * shake * math.rad(1.5))
		shakeTrauma = math.max(0, shakeTrauma - dt * 2.2)
	end)
end

-- the ragdoll from an attack (the server breaks the joints; this client, which owns the character, does the physics)
local ragdollConn = nil
local function setLimbCollide(character, on)
	for _, part in ipairs(character:GetChildren()) do
		if part:IsA("BasePart") then
			if part.Name:find("Arm") or part.Name:find("Leg") or part.Name:find("Hand") or part.Name:find("Foot") then
				part.CanCollide = on
			end
		end
	end
end
local function getUp()
	if ragdollConn then
		ragdollConn:Disconnect()
		ragdollConn = nil
	end
	local character = localPlayer and localPlayer.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if character then
		setLimbCollide(character, false)
	end
	if humanoid and humanoid.Health > 0 then
		humanoid:ChangeState(Enum.HumanoidStateType.GettingUp)
	end
end
local function onStrikeClient(kind, velocity, duration)
	local character = localPlayer and localPlayer.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if not humanoid or not root then
		return
	end
	if kind == "ragdoll" and typeof(velocity) == "Vector3" then
		humanoid:ChangeState(Enum.HumanoidStateType.Physics)
		for _, part in ipairs(character:GetDescendants()) do
			if part:IsA("BasePart") then
				part.AssemblyLinearVelocity = velocity
			end
		end
		local flat = Vector3.new(velocity.X, 0, velocity.Z)
		if flat.Magnitude > 0.01 then
			root.AssemblyAngularVelocity = flat.Unit:Cross(Vector3.yAxis) * -6
		end
		if ragdollConn then
			ragdollConn:Disconnect()
		end
		local endAt = os.clock() + (typeof(duration) == "number" and duration or 2) + 3
		ragdollConn = RunService.Stepped:Connect(function()
			if not character.Parent or os.clock() > endAt then
				getUp()
				return
			end
			setLimbCollide(character, true)
			if humanoid:GetState() ~= Enum.HumanoidStateType.Physics and humanoid:GetState() ~= Enum.HumanoidStateType.Dead then
				humanoid:ChangeState(Enum.HumanoidStateType.Physics)
			end
		end)
	elseif kind == "getup" then
		getUp()
	end
end

-- the lions' models and the players' characters, for rays (refreshed every second)
local rayIgnore = {}
local rayIgnoreAge = math.huge
local function refreshIgnore(dt)
	rayIgnoreAge += dt
	if rayIgnoreAge < 1 then
		return
	end
	rayIgnoreAge = 0
	table.clear(rayIgnore)
	for _, c in ipairs(lions) do
		table.insert(rayIgnore, c.model)
	end
	for _, player in ipairs(Players:GetPlayers()) do
		if player.Character then
			table.insert(rayIgnore, player.Character)
		end
	end
	for _, e in ipairs(NpcThreats.list()) do
		table.insert(rayIgnore, e.model)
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
-- sight lines: anything solid-looking blocks the view (bushes and leaves too, collidable or not); see-through parts
-- don't
local seeParams = RaycastParams.new()
seeParams.FilterType = Enum.RaycastFilterType.Exclude
seeParams.IgnoreWater = true
seeParams.RespectCanCollide = false

-- the ground near a height
local function groundAt(x, z, fromY)
	dryParams.FilterDescendantsInstances = rayIgnore
	local hit = workspace:Raycast(Vector3.new(x, fromY + 4, z), Vector3.new(0, -16, 0), dryParams)
	if hit then
		return hit.Position.Y, hit
	end
	return nil, nil
end

-- the water surface over a spot (the ray starts well above it: a ray started under the surface misses the water)
local function surfaceAt(x, z, fromY)
	wetParams.FilterDescendantsInstances = rayIgnore
	local hit = workspace:Raycast(Vector3.new(x, fromY + 12, z), Vector3.new(0, -24, 0), wetParams)
	if hit and hit.Material == Enum.Material.Water then
		return hit.Position.Y
	end
	return nil
end

-- can it see from a to b?
local function lineClear(a, b)
	local list = rayIgnore
	for _ = 1, 4 do
		seeParams.FilterDescendantsInstances = list
		local hit = workspace:Raycast(a, b - a, seeParams)
		if not hit then
			return true
		end
		local inst = hit.Instance
		if inst:IsA("BasePart") and inst.Transparency > 0.85 then
			if list == rayIgnore then
				list = table.clone(rayIgnore)
			end
			table.insert(list, inst)
		else
			return false
		end
	end
	return false
end

-- the players near a spot: their root, how fast they're moving, crouching, down
local function playersNear(pos, range)
	local list = {}
	for _, player in ipairs(Players:GetPlayers()) do
		local character = player.Character
		local root = character and character:FindFirstChild("HumanoidRootPart")
		local humanoid = character and character:FindFirstChildOfClass("Humanoid")
		if root and humanoid and humanoid.Health > 0 then
			local d = flatDist(root.Position, pos)
			if d < range then
				local v = root.AssemblyLinearVelocity
				local flatV = Vector3.new(v.X, 0, v.Z)
				table.insert(list, {
					player = player,
					character = character,
					root = root,
					humanoid = humanoid,
					dist = d,
					speed = flatV.Magnitude,
					crouch = humanoid.WalkSpeed <= CROUCH_SPEED and flatV.Magnitude < 10,
				})
			end
		end
	end
	-- (the zombies / cavemen too - NpcThreats, 2026-12-03: like someone walking / running at their own speed, never
	-- crouching; their model stands in for the player as the key - .player, never == localPlayer)
	for _, e in ipairs(NpcThreats.near(pos, range)) do
		local v = e.root.AssemblyLinearVelocity
		table.insert(list, { player = e.model, character = e.model, root = e.root, humanoid = e.humanoid, dist = e.dist, speed = Vector3.new(v.X, 0, v.Z).Magnitude, crouch = false, npc = true })
	end
	table.sort(list, function(a, b)
		return a.dist < b.dist
	end)
	return list
end

local function closestPartDistance(worldPos, character)
	local best = math.huge
	for _, part in ipairs(character:GetChildren()) do
		if part:IsA("BasePart") then
			local rel = part.CFrame:PointToObjectSpace(worldPos)
			local half = part.Size / 2
			local c = Vector3.new(math.clamp(rel.X, -half.X, half.X), math.clamp(rel.Y, -half.Y, half.Y), math.clamp(rel.Z, -half.Z, half.Z))
			best = math.min(best, (rel - c).Magnitude)
		end
	end
	return best
end

-- the legs (stepping round on the spot uses the walk on these only)
local LEGS = {}
for _, side in ipairs({ "L", "R" }) do
	for _, b in ipairs({ "Hip_", "Knee_", "Ankle_", "Toes1_", "Scapula_", "Shoulder_", "Elbow_", "Wrist_", "Fingers1_", "IndexToe1_", "MiddleToe1_", "RingToe1_", "PinkyToe1_", "IndexToe2_", "MiddleToe2_", "RingToe2_", "PinkyToe2_" }) do
		LEGS[b .. side] = 1
	end
end

-- ============================================================================================
-- prides and territories
-- ============================================================================================
local function rebuildPrides()
	prideDirty = false
	local groups = {}
	local mark = {}
	for _, a in ipairs(lions) do
		if not mark[a] then
			local g = { members = {} }
			local stack = { a }
			mark[a] = g
			while #stack > 0 do
				local x = table.remove(stack)
				table.insert(g.members, x)
				for _, b in ipairs(lions) do
					if not mark[b] and flatDist(x.home, b.home) <= PRIDE_LINK then
						mark[b] = g
						table.insert(stack, b)
					end
				end
			end
			table.insert(groups, g)
		end
	end
	for _, g in ipairs(groups) do
		local c, size = Vector3.zero, 0
		for _, m in ipairs(g.members) do
			c += m.home
			size = math.max(size, m.territory)
		end
		g.centre = c / #g.members
		g.half = size / 2
		-- (an alarm already running carries over)
		for _, m in ipairs(g.members) do
			-- (only a fresh one: an old alarm replayed on a mate back from the dead / streamed in - 2026-11-29)
			if m.pride and m.pride.alarm and now - m.pride.alarm.since < 5 then
				g.alarm = m.pride.alarm
			end
			-- (and what the pride has made of the people about: kept, not wiped each time it's counted again - 2026-11-29)
			if m.pride then
				for _, k in ipairs({ "bold", "ring", "rushAt", "close", "chasers", "chorusNext", "chorusAt", "threat" }) do
					if g[k] == nil and m.pride[k] ~= nil then
						g[k] = m.pride[k]
					end
				end
			end
			if m.pride and m.pride.relocate then
				g.relocate = m.pride.relocate
			end
		end
	end
	for _, g in ipairs(groups) do
		for _, m in ipairs(g.members) do
			m.pride = g
		end
	end
	prides = groups
end

-- how far outside the pride's square a spot is (negative = inside, that far from the edge)
local function outsideBy(pride, p)
	return math.max(math.abs(p.X - pride.centre.X) - pride.half, math.abs(p.Z - pride.centre.Z) - pride.half)
end

-- ============================================================================================
-- one lion: everything below runs once per lion model; it returns the lion's per-frame update
-- ============================================================================================
local function startLion(model)
	-- (with streaming on, the model is there at once but its body only comes in as you get near: it waits for it)
	local body = model:FindFirstChildWhichIsA("MeshPart")
	while not body and model.Parent do
		task.wait(0.5)
		body = model:FindFirstChildWhichIsA("MeshPart")
	end
	if not body then
		return nil
	end
	local folder = model:WaitForChild("LionClips", 10)
	if not folder then
		return nil
	end
	local sexName = body.Name:lower():find("female") and "female" or "male"
	local S = SEX[sexName]
	-- the mesh's middle is this far above its feet
	local BODY_UP = body.Size.Y / 2

	-- every part of the model moves with the body; the body mesh is what players bump into (only while it stands or
	-- walks - not lying down, not in a chase)
	local parts, offsets = {}, {}
	local groundFrame = CFrame.new(body.Position - Vector3.new(0, BODY_UP, 0)) * body.CFrame.Rotation
	for _, p in ipairs(model:GetDescendants()) do
		if p:IsA("BasePart") then
			table.insert(parts, p)
			table.insert(offsets, groundFrame:ToObjectSpace(p.CFrame))
			p.Anchored = true
			if p ~= body then
				p.CanCollide = false
				p.CanTouch = false
				p.CanQuery = false
			end
		end
	end

	local allBones = {}
	for _, bone in ipairs(body:GetDescendants()) do
		if bone:IsA("Bone") then
			bone.Transform = CFrame.new()
			allBones[bone.Name] = bone
		end
	end
	-- each bone's axes (side = the lion's right, up, fwd = toward its tail) in that bone's own space
	local rig = {}
	for name, bone in pairs(allBones) do
		local rest = body.CFrame:ToObjectSpace(bone.WorldCFrame)
		rig[name] = {
			side = rest:VectorToObjectSpace(Vector3.xAxis),
			up = rest:VectorToObjectSpace(Vector3.yAxis),
			fwd = rest:VectorToObjectSpace(Vector3.zAxis),
		}
	end

	-- clips (shared between lions of the same rig)
	local clips = {}
	for _, ms in ipairs(folder:GetChildren()) do
		if ms:IsA("ModuleScript") then
			local ok, clip = pcall(require, ms)
			local key = ok and clip and (sexName .. "|" .. ms.Name .. "|" .. tostring(clip.length) .. "|" .. tostring(clip.frames))
			if key and clipCache[key] then
				clips[ms.Name] = clipCache[key]
			elseif ok and clip then
				local frames = {}
				for boneName, nums in pairs(clip.data) do
					local list = {}
					for i = 1, #nums, 7 do
						table.insert(list, CFrame.new(nums[i], nums[i + 1], nums[i + 2], nums[i + 3], nums[i + 4], nums[i + 5], nums[i + 6]))
					end
					frames[boneName] = list
				end
				clips[ms.Name] = { length = clip.length, loop = clip.loop, count = clip.frames, frames = frames }
				clipCache[key] = clips[ms.Name]
				task.wait() -- (one clip a frame: every brain doing all its clips at once made the first seconds after joining stutter - 2026-11-29)
			end
		end
	end
	for _, need in ipairs({ "Idle", "Walk", "Run", "Sprint", "Attack", "SitDown", "LieDown", "RollOver", "QuickUp" }) do
		if not clips[need] then
			warn("LionBrain: " .. model:GetFullName() .. " is missing the clip " .. need .. " in LionClips")
			return nil
		end
	end
	-- the held resting poses: the last frame of each lying-down step
	local function holdOf(name)
		local c = clips[name]
		local frames = {}
		for bn, list in pairs(c.frames) do
			frames[bn] = { list[#list] }
		end
		return { length = 1, loop = true, count = 1, frames = frames }
	end
	for hold, from in pairs({ HoldSit = "SitDown", HoldSphinx = "LieDown", HoldSide = "RollOver" }) do
		local key = sexName .. "|" .. hold
		clipCache[key] = clipCache[key] or holdOf(from)
		clips[hold] = clipCache[key]
	end

	local function sampleClip(clip, t, out, weight, only, rootAdj)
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
			local w = weight * (only and (only[boneName] or 0) or 1)
			if w > 0 then
				local cf
				if #list == 1 then
					cf = list[1]
				else
					cf = list[math.clamp(i0 + 1, 1, #list)]:Lerp(list[math.clamp(i0 + 2, 1, #list)], k)
				end
				if rootAdj and boneName == "Root_M" then
					cf = rootAdj * cf
				end
				if w >= 1 or not out[boneName] then
					out[boneName] = cf
				else
					out[boneName] = out[boneName]:Lerp(cf, w)
				end
			end
		end
	end
	-- how far back (body +Z) the root is in a clip at time t
	local function rootBack(clip, t)
		local list = clip.frames.Root_M
		if not list or not rig.Root_M then
			return 0
		end
		local length = clip.length
		t = clip.loop and (t % length) or math.clamp(t, 0, length)
		local f = (t / length) * (clip.count - 1)
		local i0 = math.floor(f)
		local cf = #list == 1 and list[1] or list[math.clamp(i0 + 1, 1, #list)]:Lerp(list[math.clamp(i0 + 2, 1, #list)], f - i0)
		return cf.Position:Dot(rig.Root_M.fwd)
	end
	-- the quick get-up ends a little forward of the stand (its hind feet stay planted): that much is handed to the
	-- position when it ends, so nothing slides
	local QUICK_SHIFT = rootBack(clips.QuickUp, clips.QuickUp.length) - rootBack(clips.Idle, 0)

	-- the clips playing: layers, newest on top. A new clip fades in over the others while they all keep moving (a fade
	-- never freezes a leg mid-stride); old ones drop off once faded out. "anim" is the top one.
	local layers = { { name = "Idle", t = rng:NextNumber(0, 3), speed = 1, fade = 1, fadeTime = 0.3, w = 1 } }
	local anim = layers[1]
	local legLayer = { t = 0, w = 0, k = 0, lastFacing = nil }
	local GAITS = { Walk = true, Run = true, Sprint = true }
	local function playClip(name, spd, fadeTime, startT)
		if anim.name == name and not startT then
			anim.speed = spd
			return
		end
		-- gait changes: the new gait starts in step with the old one
		if not startT and GAITS[name] then
			if GAITS[anim.name] and anim.name ~= name then
				startT = (anim.t / clips[anim.name].length % 1) * clips[name].length
			elseif name == "Walk" and legLayer.w > 0.05 then
				startT = legLayer.t % clips.Walk.length
			else
				-- (the same gait again while the last one is still fading out: it carries on in step with it, not from
				-- the start of the stride - two strides out of step blended on the legs jerk)
				for i = #layers, 1, -1 do
					local l = layers[i]
					if l.name == name and l.w > 0.02 then
						startT = l.t % clips[name].length
						break
					end
				end
			end
		end
		-- (out of the attack or the roar - big whole-body moves - it eases out a little slower)
		if anim.name == "Attack" or anim.name == "Roar" then
			fadeTime = math.max(fadeTime, 0.3)
		end
		anim = { name = name, t = startT or 0, speed = spd, fade = 0, fadeTime = math.max(fadeTime, 0.01), w = 0 }
		table.insert(layers, anim)
		-- (a long run of quick changes: the faintest old layer goes - by then next to nothing)
		while #layers > 8 do
			local weakest, wi = math.huge, 1
			for i = 1, #layers - 1 do
				if layers[i].w < weakest then
					weakest, wi = layers[i].w, i
				end
			end
			table.remove(layers, wi)
		end
	end

	-- ============================================================================================
	-- where it starts: on the ground under it (with streaming, the terrain can come in late)
	-- ============================================================================================
	local start = body.Position - Vector3.new(0, BODY_UP, 0)
	if localPlayer then
		task.spawn(function()
			pcall(function()
				local near = localPlayer.Character and localPlayer.Character.PrimaryPart -- (only one near the player: every animal asking at join was a stall - 2026-11-29)
				if near and (near.Position - start).Magnitude < 300 then
					localPlayer:RequestStreamAroundAsync(start, 10)
				end
			end)
		end)
	end
	do
		local probe = RaycastParams.new()
		probe.FilterType = Enum.RaycastFilterType.Exclude
		probe.FilterDescendantsInstances = { model }
		probe.IgnoreWater = true
		local deadline = os.clock() + 20
		while os.clock() < deadline do
			local hit = workspace:Raycast(start + Vector3.new(0, 5, 0), Vector3.new(0, -40, 0), probe)
			if hit and hit.Position.Y > start.Y - 8 then
				start = Vector3.new(start.X, hit.Position.Y, start.Z)
				break
			end
			task.wait(0.3)
		end
	end
	local home = AnimalSync.home(model, start) -- (UPDATE 140: its home from its first start, on any screen)
	local homeFacing = flatOf(body.CFrame.LookVector)
	local position = start
	local facing = homeFacing
	local speed = 0
	local groundUp = Vector3.yAxis
	local territorySize = model:GetAttribute("Territory")
	if typeof(territorySize) ~= "number" or territorySize < 40 then
		territorySize = TERRITORY
	end

	local me = {
		model = model,
		root = body,
		pos = position,
		facing = facing,
		home = home,
		spawn = home,
		territory = territorySize,
		sex = sexName,
		state = "rest",
		sight = rng:NextNumber(SIGHT_MIN, SIGHT_MAX),
		waryUntil = 0,
		attackReady = 0,
		flank = 0,
	}
	table.insert(lions, me)
	-- (put on the island's land - terrain - or on a part, the test baseplate say: terrain right under its feet)
	do
		local tp = RaycastParams.new()
		tp.FilterType = Enum.RaycastFilterType.Include
		tp.FilterDescendantsInstances = { workspace.Terrain }
		local h = workspace:Raycast(position + Vector3.new(0, 3, 0), Vector3.new(0, -6, 0), tp)
		me.homeOnTerrain = h ~= nil
	end
	-- (deep water a little way ahead - a lake: it keeps round it, along the shore, like round a wall)
	me.deepAt = function(p)
		local g = groundAt(p.X, p.Z, position.Y + 2)
		local sf = g and surfaceAt(p.X, p.Z, g)
		return sf ~= nil and sf - g > MAX_WADE
	end
	prideDirty = true

	-- ============================================================================================
	-- getting about: over the ground, round walls, not up cliffs, off drops or into deep water
	-- ============================================================================================
	-- (the whole width of the body: a ray from the middle of the chest and one from each shoulder)
	local WIDTH = 1.1
	local function wallAhead(from, dir, dist, sheer)
		dryParams.FilterDescendantsInstances = rayIgnore
		local side = dir:Cross(Vector3.yAxis)
		local best = nil
		for _, off in ipairs({ 0, WIDTH, -WIDTH }) do
			local hit = workspace:Raycast(from + Vector3.new(0, CHEST, 0) + side * off, dir * dist, dryParams)
			if hit and hit.Normal.Y < (sheer or 0.5) and (not best or hit.Distance < best.Distance) then
				best = hit
			end
		end
		return best
	end
	-- (a way it won't take: a wall - only a sheer one while it scrambles up a bank - deep water, or a little way along
	-- it nothing to stand on, the top of a cliff)
	me.badWay = function(dir, dist)
		local scr = me.scrambleUntil and now < me.scrambleUntil
		if wallAhead(position + (scr and Vector3.new(0, 1.5, 0) or Vector3.zero), dir, dist, scr and 0.2 or nil) then
			return true
		end
		local p = position + dir * math.min(dist, 3)
		local g = groundAt(p.X, p.Z, position.Y + 2)
		if not g or position.Y - g > MAX_DROP then
			return true
		end
		return me.deepAt(p)
	end
	local function tryStep(dir, dist)
		local scr = me.scrambleUntil and now < me.scrambleUntil
		local wall = wallAhead(position + (scr and Vector3.new(0, 1.5, 0) or Vector3.zero), dir, dist + NOSE, scr and 0.2 or nil)
		if wall then
			return false, wall.Normal
		end
		local nextP = position + dir * dist
		local g, gHit = groundAt(nextP.X, nextP.Z, position.Y + 2)
		if not g then
			return false
		end
		-- (out on the island's land it never goes down off it onto the floor under the map - a huge flat part, the
		-- baseplate - through a gap in the ground)
		if me.homeOnTerrain and not me.onPart and gHit and not gHit.Instance:IsA("Terrain") and gHit.Instance.Size.X * gHit.Instance.Size.Z > 100000 then
			return false
		end
		local stride = position + dir * math.max(dist, 1.5)
		local gs = groundAt(stride.X, stride.Z, position.Y + 2) or g
		-- (calm on the land: no further down than it could climb back up - it never slides into a hollow it can't get
		-- out of; hunting, down steeper banks, but nothing it couldn't scramble back up)
		local hunting = me.state == "chase" or me.state == "attack" or me.state == "fight" or me.state == "maul"
		local dropMax = MAX_DROP
		if not me.onPart then
			dropMax = hunting and math.min(MAX_DROP, 2.0) or MAX_RISE
		end
		-- (stuck a few seconds: it scrambles up a steeper bit for a moment, the climb judged step by step)
		local riseMax = scr and 2.6 or MAX_RISE
		if (scr and g or math.max(gs, g)) - position.Y > riseMax or position.Y - math.min(gs, g) > dropMax then
			return false
		end
		-- (the top of a cliff: going down, and a little further on the ground falls away more than it could ever drop -
		-- it doesn't go down onto the brink, hunting or not)
		if position.Y - math.min(gs, g) > 0.6 then
			local fp = position + dir * 3.5
			local fg = groundAt(fp.X, fp.Z, math.min(gs, g) + 2)
			if not fg or math.min(gs, g) - fg > MAX_DROP then
				return false
			end
		end
		local s = surfaceAt(nextP.X, nextP.Z, g)
		if s and s - g > MAX_WADE then
			return false
		end
		-- (2026-12-03, user: "no animals interfering") its body clear of anything built (BuildCover)
		do
			local blocked, wallN = require(game:GetService("ReplicatedStorage"):WaitForChild("BuildCover")).step(model, position, dir, nextP, facing)
			if blocked then
				return false, wallN
			end
		end
		position = Vector3.new(nextP.X, g, nextP.Z)
		me.onPart = gHit ~= nil and not gHit.Instance:IsA("Terrain")
		return true
	end

	-- how close another lion's body (head to rump) would be with it standing at p; and the way out (from the other to it)
	local function bodyGap(p, o, f)
		f = f or facing
		local myA, myB = p + f * BODY_FRONT, p - f * BODY_BACK
		local oA, oB = o.pos + o.facing * BODY_FRONT, o.pos - o.facing * BODY_BACK
		local c1, c2 = closestOnSegments(Vector3.new(myA.X, 0, myA.Z), Vector3.new(myB.X, 0, myB.Z), Vector3.new(oA.X, 0, oA.Z), Vector3.new(oB.X, 0, oB.Z))
		local gap = (c1 - c2).Magnitude
		return gap, gap > 1e-3 and (c1 - c2) / gap or facing:Cross(Vector3.yAxis)
	end
	local function gapNeed(o)
		local homeStep = (me.state == "rest" or me.state == "return") and flatDist(position, home) < 14 and (o.state == "rest" or o.state == "return")
		return homeStep and HOME_GAP or BODY_GAP
	end
	-- turning on the spot: never swinging its head or rump into another lion (it turns as far as there's room)
	local function turnClear(cand)
		-- (only calm, at home or on the way there: then it may brush a mate a little as it turns round)
		local tol = (speed < 1 and (me.state == "rest" or me.state == "return" or me.state == "shift" or me.state == "patrol")) and 0.6 or 0
		for _, o in ipairs(lions) do
			if o ~= me and o.model.Parent and o.pos and o.facing and flatDist(o.pos, position) < 12 then
				local need = gapNeed(o) - tol
				local g1 = bodyGap(position, o, cand)
				if g1 < need and g1 < bodyGap(position, o) - 1e-3 then
					return false
				end
			end
		end
		return true
	end
	local function turnSafe(dir, maxAngle)
		local angle = signedAngle(facing, dir)
		-- (not when it's at someone - fighting, it never spins away from them)
		local calm = not (me.state == "fight" or me.state == "maul" or me.state == "attack")
		-- (turning the long way round, away from the mate beside it: once begun, it keeps to it until it's round)
		if me.turnLong and (not calm or speed > 1.5 or now - me.turnLongAt > 3 or math.abs(angle) < 0.35) then
			me.turnLong = nil
		end
		local sign = me.turnLong or (angle >= 0 and 1 or -1)
		for _, part in ipairs({ 1, 0.5, 0.25 }) do
			local stepA = maxAngle * part
			if sign == (angle >= 0 and 1 or -1) then
				stepA = math.min(stepA, math.abs(angle))
			end
			local cand = rotateFlat(facing, sign * stepA)
			if turnClear(cand) then
				return cand
			end
		end
		-- (no room to swing its head round that way: it turns round the other way instead)
		if calm and not me.turnLong and math.abs(angle) > 0.5 and speed < 1 then
			for _, part in ipairs({ 1, 0.5, 0.25 }) do
				local cand = rotateFlat(facing, -sign * maxAngle * part)
				if turnClear(cand) then
					me.turnLong, me.turnLongAt = -sign, now
					return cand
				end
			end
		end
		return facing
	end
	local function moveFlat(dir, dist)
		if dist <= 1e-4 then
			return true
		end
		-- (other lions are solid to it: a step that would take it into one slides round it instead, like along a wall)
		do
			local step = dir * dist
			for _, o in ipairs(lions) do
				if o ~= me and o.model.Parent and o.pos and o.facing and flatDist(o.pos, position) < 14 then
					local need = gapNeed(o)
					local g1 = bodyGap(position + step, o)
					if g1 < need then
						local g0, n0 = bodyGap(position, o)
						if g1 < g0 then
							local into = step:Dot(n0)
							if into < 0 then
								step = step - n0 * into
							end
							-- (still closing in after the slide: it doesn't take that step)
							if bodyGap(position + step, o) < math.min(need, g0) - 1e-3 then
								step = Vector3.zero
							end
						end
					end
				end
			end
			-- (people too - not someone down: it stands over them to bite)
			-- (and the zombies / cavemen - NpcThreats entries carry .character)
			local everyone = Players:GetPlayers()
			for _, e in ipairs(NpcThreats.list()) do
				table.insert(everyone, e)
			end
			for _, pl in ipairs(everyone) do
				local ch = if typeof(pl) == "Instance" then pl.Character else pl.character
				local pRoot = ch and ch:FindFirstChild("HumanoidRootPart")
				if pRoot and ch:GetAttribute("Ragdolled") ~= true and flatDist(pRoot.Position, position) < 12 then
					local o = { pos = pRoot.Position, facing = Vector3.zero }
					local g1 = bodyGap(position + step, o)
					if g1 < PLAYER_GAP then
						local g0, n0 = bodyGap(position, o)
						if g1 < g0 then
							local into = step:Dot(n0)
							if into < 0 then
								step = step - n0 * into
							end
							if bodyGap(position + step, o) < math.min(PLAYER_GAP, g0) - 1e-3 then
								step = Vector3.zero
							end
						end
					end
				end
			end
			me.stepKept = math.min(me.stepKept or 1, step.Magnitude / dist)
			if step.Magnitude <= 1e-4 then
				return true
			end
			dir, dist = step.Unit, step.Magnitude
		end
		-- (long steps - a sprint on a slow frame - go in pieces so nothing is jumped over)
		local pieces = math.max(1, math.ceil(dist / 1.2))
		for _ = 1, pieces do
			local step = dist / pieces
			local ok, normal = tryStep(dir, step)
			if not ok then
				if normal then
					local n = Vector3.new(normal.X, 0, normal.Z)
					if n.Magnitude > 0.01 then
						n = n.Unit
						local along = dir - n * dir:Dot(n)
						if along.Magnitude > 0.3 and tryStep(along.Unit, step * 0.7) then
							continue
						end
					end
				end
				return false
			end
		end
		return true
	end

	local function pathClear(from, dir, dist)
		local saved = position
		position = from
		local ok = true
		local walked = 0
		while walked < dist do
			-- (in hops of a stud - each one looks 1.5 ahead, like a real step does: longer hops jumped over a low narrow
			-- thing - a tail - that every real step then refused)
			local step = math.min(1.0, dist - walked)
			if not tryStep(dir, step) then
				ok = false
				break
			end
			walked += step
		end
		local reached = position
		position = saved
		return ok, walked, reached
	end

	-- the way it's going, bent away from any other lion's body (head to rump) it would come too close to
	local function steerOff(want)
		local myA, myB = position + want * BODY_FRONT, position - want * BODY_BACK
		for _, o in ipairs(lions) do
			if o ~= me and o.model.Parent and o.pos and o.facing then
				local oA, oB = o.pos + o.facing * BODY_FRONT, o.pos - o.facing * BODY_BACK
				local c1, c2 = closestOnSegments(Vector3.new(myA.X, 0, myA.Z), Vector3.new(myB.X, 0, myB.Z), Vector3.new(oA.X, 0, oA.Z), Vector3.new(oB.X, 0, oB.Z))
				local gap = (c1 - c2).Magnitude
				local homeStep = (me.state == "rest" or me.state == "return") and flatDist(position, home) < 14 and (o.state == "rest" or o.state == "return")
				local need = homeStep and HOME_GAP or BODY_GAP
				if gap < need + 2.5 and gap > 1e-3 then
					local away = (c1 - c2) / gap
					local push = math.clamp(1 - (gap - need) / 2.5, 0, 1.5)
					want = want + away * push * 1.3
					if want.Magnitude > 1e-3 then
						want = want.Unit
					end
				end
			end
		end
		return want
	end

	-- toward a point (turning in an arc). Returns arrived, blocked
	local blockedFor = 0
	local detour, detourLeft = nil, 0
	local function moveToward(target, spd, dt, turnRate, keepPace)
		spd *= Relocate.limpFactor(model) -- (a leg shot: it limps - slower)
		local to = Vector3.new(target.X - position.X, 0, target.Z - position.Z)
		if to.Magnitude < 0.8 then
			if not keepPace then
				speed = damp(speed, 0, 5, dt)
			end
			return true, false
		end
		local want = to.Unit
		if detour and detourLeft > 0 then
			detourLeft -= dt
			want = detour
		end
		-- something in the way ahead (a tree, a rock): it bends its course round it early - the faster it's going, the
		-- further ahead it looks - instead of running into it (it keeps to the side it picked, so it doesn't waver)
		do
			local look = NOSE + 1 + math.max(speed, keepPace and spd * 0.5 or 0) * 0.4
			if me.badWay(want, math.min(look, to.Magnitude + NOSE)) then
				local s = me.steerSide or (rng:NextNumber() < 0.5 and 1 or -1)
				local found = nil
				for _, a in ipairs({ 0.35, 0.7, 1.05, 1.4, 1.75 }) do
					for _, sg in ipairs({ s, -s }) do
						local d = rotateFlat(want, a * sg)
						if not me.badWay(d, look) then
							found, me.steerSide = d, sg
							break
						end
					end
					if found then
						break
					end
				end
				if found then
					want = found
				end
			else
				me.steerSide = nil
			end
		end
		-- other lions: it steers round their bodies (nose to rump), never into them
		want = steerOff(want)
		local wasFacing = facing
		facing = turnSafe(want, (turnRate or TURN_WALK) * dt)
		local off = math.abs(signedAngle(facing, want))
		if off > 1.0 and math.abs(signedAngle(wasFacing, facing)) < 1e-4 then
			me.turnBlocked = (me.turnBlocked or 0) + dt
		else
			me.turnBlocked = math.max(0, (me.turnBlocked or 0) - dt * 2)
		end
		local goal
		if keepPace then
			goal = spd * (off > 1.4 and 0.35 or (off > 0.7 and 0.7 or 1))
			if me.turnBlocked > 0.25 and me.turnBlocked < 3 then
				goal = 0
			end
			speed = damp(speed, goal, goal > speed and 3.2 or 5, dt)
		else
			goal = spd * (off > 1.2 and 0.15 or (off > 0.6 and 0.5 or 1))
			goal = math.min(goal, math.max(0.8, to.Magnitude * 1.2))
			if me.turnBlocked > 0.25 and me.turnBlocked < 3 then
				goal = 0
			end
			speed = damp(speed, goal, 2.5, dt)
		end
		-- another lion right in front: it waits (not in a chase)
		if not keepPace then
			for _, o in ipairs(lions) do
				if o ~= me and o.model.Parent then
					local rel = Vector3.new(o.pos.X - position.X, 0, o.pos.Z - position.Z)
					if rel.Magnitude < 7 and rel.Magnitude > 0.1 and rel.Unit:Dot(facing) > 0.8 then
						speed = math.min(speed, damp(speed, 0.3, 4, dt))
					end
				end
			end
		end
		-- (about to come up against another lion a moment from now: it eases off already, rather than bumping)
		local lionAhead = false
		do
			local probe = position + facing * math.max(speed, 4) * 0.25
			for _, o in ipairs(lions) do
				if o ~= me and o.model.Parent and o.pos and o.facing and flatDist(o.pos, position) < 14 then
					local gp = bodyGap(probe, o)
					if gp < gapNeed(o) and gp < bodyGap(position, o) then
						speed = damp(speed, math.min(speed, 6), 6, dt)
						lionAhead = true
						break
					end
				end
			end
		end
		-- (getting nowhere for a few seconds though it's trying - stuck, or creeping to and fro on a ledge: a moment's
		-- scramble, straight for where it's going, up anything not too steep)
		if not me.lastMoveP or now - (me.moveCallAt or 0) > 0.5 then
			me.lastMoveP, me.lastMoveAt = position, now
		elseif now - me.lastMoveAt > 4 then
			if (position - me.lastMoveP).Magnitude < 1.5 and to.Magnitude > 2 then
				me.scrambleUntil = now + 2
			end
			me.lastMoveP, me.lastMoveAt = position, now
		end
		me.moveCallAt = now
		local stepLen = math.min(speed * dt, to.Magnitude)
		me.stepKept = 1
		local okStep = moveFlat(facing, stepLen)
		if me.stepKept < 0.95 then
			-- (held up by another lion: it eases off, and picks up again smoothly once it's past)
			speed = damp(speed, speed * me.stepKept, 10, dt)
		end
		-- (held up by other lions a while - mates lying in the way: it finds a clear way round them)
		if goal > 0.3 and to.Magnitude > 1 and (me.stepKept < 0.3 or (lionAhead and speed < 1)) then
			me.lionBlocked = (me.lionBlocked or 0) + dt
		else
			me.lionBlocked = math.max(0, (me.lionBlocked or 0) - dt)
		end
		if me.lionBlocked > 0.6 and not (detour and detourLeft > 0) then
			for _, a in ipairs({ 0.8, -0.8, 1.5, -1.5, 2.3, -2.3 }) do
				local dd = rotateFlat(want, a)
				local free = true
				for _, o in ipairs(lions) do
					if o ~= me and o.model.Parent and o.pos and o.facing and flatDist(o.pos, position) < 16 and bodyGap(position + dd * 3, o, dd) < gapNeed(o) then
						free = false
						break
					end
				end
				if free and pathClear(position, dd, 4) then
					detour, detourLeft = dd, 1.0
					break
				end
			end
			me.lionBlocked = 0
		end
		if okStep then
			blockedFor = math.max(0, blockedFor - dt)
			return false, false
		end
		blockedFor += dt
		speed = damp(speed, 0, 8, dt)
		if blockedFor > 0.5 and not (detour and detourLeft > 0) then
			local best = nil
			-- (and, boxed in - deep water ahead and to the sides - straight back out the way it came)
			for _, a in ipairs({ 0.6, -0.6, 1.2, -1.2, 1.9, -1.9, 2.6, -2.6, math.pi }) do
				local d = rotateFlat(want, a)
				if pathClear(position, d, 8) then
					best = d
					break
				end
			end
			if best then
				detour, detourLeft = best, 1.2
			end
			blockedFor = 0
		end
		return false, true
	end

	-- longer trips (patrols, back home): a route worked out with Roblox pathfinding in the background; meanwhile (or if
	-- there's none) it heads straight there
	local route = { path = nil, i = 1, busy = false, goal = nil, ask = 0 }
	local pathAgent = PathfindingService:CreatePath({ AgentRadius = 2.5, AgentHeight = 5, AgentCanJump = false, AgentCanClimb = false, WaypointSpacing = 5 })
	local function planRoute(goal)
		route.goal = goal
		route.path = nil
		route.ask += 1
		if route.busy then
			return
		end
		route.busy = true
		task.spawn(function()
			local ask = route.ask
			local found = nil
			local ok = pcall(function()
				pathAgent:ComputeAsync(position + Vector3.new(0, 1, 0), goal + Vector3.new(0, 1, 0))
			end)
			if ok and pathAgent.Status == Enum.PathStatus.Success then
				local wps = pathAgent:GetWaypoints()
				if #wps >= 2 then
					found = {}
					for i, w in ipairs(wps) do
						found[i] = w.Position
					end
				end
			end
			route.busy = false
			if route.ask ~= ask then
				if route.goal then
					planRoute(route.goal)
				end
				return
			end
			if found then
				-- joins it at the point nearest where it is now (it has moved on meanwhile)
				local best, bestD = 1, math.huge
				for i, w in ipairs(found) do
					local d = flatDist(w, position)
					if d < bestD then
						best, bestD = i, d
					end
				end
				if bestD < 12 and best < #found then
					route.path, route.i, route.wpI = found, best + 1, nil
				end
			end
		end)
	end
	-- one step along the route to "goal" (or straight at it). Returns arrived, blocked
	-- (a waypoint lying on another lion - the route finder doesn't know about them - can't be reached: it's skipped)
	local function onLion(p)
		local fp = Vector3.new(p.X, 0, p.Z)
		for _, o in ipairs(lions) do
			if o ~= me and o.model.Parent and o.pos and o.facing and flatDist(o.pos, p) < 12 then
				local oA, oB = o.pos + o.facing * BODY_FRONT, o.pos - o.facing * BODY_BACK
				local c1, c2 = closestOnSegments(fp, fp, Vector3.new(oA.X, 0, oA.Z), Vector3.new(oB.X, 0, oB.Z))
				if (c1 - c2).Magnitude < BODY_GAP + 1.5 then
					return true
				end
			end
		end
		return false
	end
	local function follow(goal, spd, dt, turnRate, keepPace)
		local aim = goal
		if route.path and route.goal and flatDist(route.goal, goal) < 3 and not (me.scrambleUntil and now < me.scrambleUntil) then
			local wp = route.path[route.i]
			-- (and so is one it gets no nearer to for a while - something in the way)
			if wp then
				local d = flatDist(wp, position)
				if route.wpI ~= route.i or d < route.wpBest - 0.5 then
					route.wpI, route.wpBest, route.wpAt = route.i, d, now
				elseif now - route.wpAt > 2.5 then
					route.i += 1
					wp = route.path[route.i]
				end
			end
			while wp and (flatDist(wp, position) < 3.5 or onLion(wp)) do
				route.i += 1
				wp = route.path[route.i]
			end
			if wp then
				aim = wp
			else
				route.path = nil
			end
		end
		local arrived, blocked = moveToward(aim, spd, dt, turnRate, keepPace or aim ~= goal)
		if aim ~= goal then
			return false, blocked
		end
		return arrived and flatDist(goal, position) < 1.2, blocked
	end
	-- a spot on the ground at (x, z) it can stand on, or nil
	local function groundSpot(x, z)
		dryParams.FilterDescendantsInstances = rayIgnore
		local hit = workspace:Raycast(Vector3.new(x, position.Y + 60, z), Vector3.new(0, -140, 0), dryParams)
		if not hit or hit.Normal.Y < 0.75 then
			return nil
		end
		local s = surfaceAt(x, z, hit.Position.Y)
		if s and s - hit.Position.Y > 0.5 then
			return nil
		end
		return hit.Position
	end

	-- ============================================================================================
	-- the resting postures: stand -> sit -> lying (sphinx) -> on its side, through the baked steps between them
	-- ============================================================================================
	local LEVEL = { stand = 1, sit = 2, sphinx = 3, side = 4 }
	local NAMES = { "stand", "sit", "sphinx", "side" }
	local DOWN = { "SitDown", "LieDown", "RollOver" }
	local HOLD = { sit = "HoldSit", sphinx = "HoldSphinx", side = "HoldSide" }
	local posture, postureGoal = "stand", "stand"
	local trans = nil
	local quickRise = false
	local function startTrans()
		local a, b = LEVEL[posture], LEVEL[postureGoal]
		if a == b then
			return
		end
		if b > a then
			trans = { clip = DOWN[a], dir = 1, to = NAMES[a + 1] }
			playClip(DOWN[a], 1, 0.2, 0)
		elseif quickRise and posture == "sphinx" and postureGoal == "stand" then
			trans = { clip = "QuickUp", dir = 1, to = "stand" }
			playClip("QuickUp", 1.5, 0.08, 0)
		else
			local name = DOWN[a - 1]
			trans = { clip = name, dir = -1, to = NAMES[a - 1] }
			local rate = quickRise and (name == "RollOver" and 3.6 or 3.2) or (name == "RollOver" and 1.25 or 1.1)
			playClip(name, -rate, quickRise and 0.08 or 0.15, clips[name].length)
		end
	end
	local function updatePosture()
		-- (changed its mind half way - lying down when it's alarmed: the step runs back the way it came, from where it
		-- has got to)
		if trans and trans.clip ~= "QuickUp" and anim.name == trans.clip then
			local i = table.find(DOWN, trans.clip)
			if i then
				local wantDown = LEVEL[postureGoal] > i
				-- (the clip's direction turns round over a moment - eased, not flipped)
				if trans.dir > 0 and not wantDown then
					trans.dir, trans.to = -1, NAMES[i]
					anim.speedGoal = quickRise and -3.2 or -1.1
				elseif trans.dir < 0 and wantDown then
					trans.dir, trans.to = 1, NAMES[i + 1]
					anim.speedGoal = 1
				end
			end
		end
		if trans then
			local c = clips[trans.clip]
			local done = anim.name ~= trans.clip or (trans.dir > 0 and anim.t >= c.length) or (trans.dir < 0 and anim.t <= 0)
			if not done then
				return
			end
			local wasQuick = trans.clip == "QuickUp" and anim.name == "QuickUp"
			posture = trans.to
			trans = nil
			if posture ~= postureGoal then
				startTrans()
				return
			end
			if posture == "stand" then
				local old = anim
				playClip("Idle", 1, 0.25, rng:NextNumber(0, 1))
				-- (the quick get-up ends a little forward: the position takes that over, so nothing slides back)
				if wasQuick and math.abs(QUICK_SHIFT) > 0.01 then
					position = position - facing * QUICK_SHIFT
					old.shift = (old.shift or 0) - QUICK_SHIFT
				end
			else
				playClip(HOLD[posture], 0, 0.12, 0)
			end
		elseif posture ~= postureGoal then
			startTrans()
		end
	end
	local function standing()
		return trans == nil and posture == "stand"
	end
	local function lyingish()
		return posture ~= "stand" or trans ~= nil
	end

	-- ============================================================================================
	-- state
	-- ============================================================================================
	local state = "rest"
	local action = "settle"
	local restPosture = "sphinx"
	local stateTime = 0
	local actionLeft = 0
	local clock = rng:NextNumber(0, 100)
	local restLeft = 0
	local boutLeft = rng:NextNumber(120, 300)
	local target = nil
	local stareLeft = 0
	local waypoints, wpI = nil, 1
	local leader = nil
	local hitSent = false
	local rootZ0, rootZPrev = 0, 0
	local lastProvoke = model:GetAttribute("AttackUntil")
	local upAt = nil
	local curAttack = nil
	local biteT, biteHit = nil, false
	local mauT, maulHit = nil, false
	local aware = {}
	local senseLeft = rng:NextNumber(0, 0.2)
	local noticed = nil
	-- the look: where the head turns (yaw / pitch) and how much
	local lookYaw, lookPitch, lookW = 0, 0, 0
	local lookYawGoal, lookPitchGoal, lookWGoal = 0, 0, 0
	local lookNext = rng:NextNumber(2, 5)
	local headDown, headDownGoal = 0, 0
	-- the slow moves on top (each a spring: no snaps, ever)
	local mouthW, mouthV = 0, 0
	local yawnHeadW, yawnHeadV = 0, 0
	local yawnT, yawnNext = 99, rng:NextNumber(30, 90)
	local groomW, groomV, groomLeft, groomNext = 0, 0, 0, rng:NextNumber(25, 80)
	local liftW, liftV, liftLeft, liftNext = 0, 0, 0, rng:NextNumber(40, 110)
	local snarlW, snarlV = 0, 0
	local tailUpW, tailUpV = 0, 0
	local agitW = 0
	local pantUntil = 0
	local tailNext = rng:NextNumber(3, 8)
	local tailFlick = 0
	local earFlick = {}
	local earVal = {}
	local renderPos = position
	local renderRot = body.CFrame.Rotation
	local strikeRemote = model:WaitForChild("Strike", 10)
	if strikeRemote and strikeRemote:IsA("RemoteEvent") and localPlayer then
		strikeRemote.OnClientEvent:Connect(onStrikeClient)
	end

	local joinChase, startWatch
	local function setState(s, a)
		state = s
		action = a or ""
		stateTime = 0
	end

	-- ---- sounds: a few ready Sound objects on the lion (loaded at the start, reused - they play on the exact frame,
	-- from the right point in the file)
	local snd = { pool = {}, voice = { untilT = 0 }, queue = {}, hitSeen = model:GetAttribute("AttackUntil"), nextGrunt = now + rng:NextNumber(15, 50), nextGrowl = 0 }
	do
		local preload = {}
		for kind, takes in pairs(LION_SOUNDS) do
			snd.pool[kind] = {}
			local range = LION_SOUND_RANGE[kind] or 60
			for _, e in ipairs(takes) do
				if e.id and e.id ~= "rbxassetid://0" then
					for _ = 1, kind == "strike" and 2 or 1 do
						local att = Instance.new("Attachment")
						att.Name = "Sound_" .. kind
						att.Parent = body
						local so = Instance.new("Sound")
						so.SoundId = e.id
						so.RollOffMode = Enum.RollOffMode.LinearSquare
						so.RollOffMinDistance = math.min(40, range * 0.12)
						so.RollOffMaxDistance = range
						so.Parent = att
						table.insert(snd.pool[kind], { snd = so, att = att, e = e, busyUntil = 0 })
						table.insert(preload, so)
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
	function snd.play(kind, volMul, at)
		local list = snd.pool[kind]
		if not list or #list == 0 then
			return
		end
		local head = allBones.Head_M
		local where = at or (head and head.TransformedWorldCFrame.Position) or body.Position
		local cam = workspace.CurrentCamera
		if cam and (cam.CFrame.Position - where).Magnitude > (LION_SOUND_RANGE[kind] or 60) then
			return
		end
		local prio = LION_VOICE[kind]
		local v = snd.voice
		if prio and now < v.untilT + 0.3 then
			if v.snd and prio > (LION_VOICE[v.kind] or 0) then
				-- (the call it cuts in over fades out quickly under it - never a hard stop)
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
		so.Volume = (e.vol or 1) * (volMul or 1) * 0.5
		so.PlaybackSpeed = rng:NextNumber(0.95, 1.05) * (sexName == "female" and kind ~= "roarF" and kind ~= "strike" and 1.06 or 1)
		local length = ((e.stop or 3) - (e.start or 0)) / so.PlaybackSpeed
		p.busyUntil = now + length
		p.token = (p.token or 0) + 1
		local token = p.token
		so.TimePosition = e.start or 0
		so:Play()
		if prio then
			v.snd, v.kind, v.untilT = so, kind, now + length
		end
		-- (a short fade at the end of the sound - no hard cut)
		local fadeT = math.min(0.35, length * 0.3)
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
	-- (a sound a moment from now: the roar as the jaw opens, the paw / jaws as they land)
	function snd.later(delay, kind, volMul)
		table.insert(snd.queue, { t = now + delay, kind = kind, vol = volMul })
	end
	function snd.roar()
		snd.later(0.5, "roarM")
	end
	-- a lioness's roar: her mouth opens wide and her head comes up as she calls
	function snd.call()
		me.callT = 0
		snd.later(0.3, "roarF")
	end
	function snd.callCurve(dt)
		local t = me.callT
		local w = 0
		if t then
			t += dt
			me.callT = t
			w = t < 0.35 and smooth(t / 0.35) or (t < 2.05 and 1 or 1 - smooth(math.min(1, (t - 2.05) / 0.4)))
			if t > 2.45 then
				me.callT = nil
				w = 0
			end
		end
		me.callW = w
		return w
	end
	-- once a frame: what's due, a cry when hit, growls squaring up, a soft grunt now and then lying up
	function snd.update(dt)
		for i = #snd.queue, 1, -1 do
			local q = snd.queue[i]
			if now >= q.t then
				table.remove(snd.queue, i)
				snd.play(q.kind, q.vol)
			end
		end
		local hb = model:GetAttribute("AttackUntil")
		-- (only a new hit - not the anger running out / the attacker leaving: 2026-11-29)
		if typeof(hb) == "number" and (typeof(snd.hitSeen) ~= "number" or hb > snd.hitSeen) then
			snd.play("hurt")
		end
		snd.hitSeen = hb
		if (state == "fight" or state == "maul") and now >= snd.nextGrowl then
			snd.nextGrowl = now + rng:NextNumber(3, 7)
			snd.play("growl", 0.8)
		end
		if state == "rest" and not trans and posture ~= "side" and now >= snd.nextGrunt then
			snd.nextGrunt = now + rng:NextNumber(25, 70)
			snd.play("grunt")
		elseif state ~= "rest" then
			snd.nextGrunt = math.max(snd.nextGrunt, now + rng:NextNumber(10, 30))
		end
	end

	-- someone it's after: a fresh look at them (character can change when they respawn)
	local function targetValid(t)
		-- (a zombie / caveman - NpcThreats: its model is its key; still there and alive)
		if t and t.player and t.player:IsA("Model") then
			local hum = t.player:FindFirstChildOfClass("Humanoid")
			local root = t.player:FindFirstChild("HumanoidRootPart")
			if not t.player.Parent or not hum or hum.Health <= 0 or not root or t.player:GetAttribute("ZState") == "dead" then
				return false
			end
			t.root, t.character, t.npc = root, t.player, true
			return true
		end
		if not t or not t.player or t.player.Parent ~= Players then
			return false
		end
		local character = t.player.Character
		local humanoid = character and character:FindFirstChildOfClass("Humanoid")
		local root = character and character:FindFirstChild("HumanoidRootPart")
		if not humanoid or humanoid.Health <= 0 or not root or character ~= t.character then
			return false
		end
		t.root = root
		return true
	end

	-- ============================================================================================
	-- what it does
	-- ============================================================================================
	-- resting at its spot: how it lies next (and for how long)
	local function pickRest()
		local wary = now < me.waryUntil
		local r = rng:NextNumber()
		if night() then
			if wary then
				return r < 0.75 and "sphinx" or "sit", rng:NextNumber(30, 70)
			end
			if r < 0.78 then
				return "side", rng:NextNumber(150, 420)
			end
			return r < 0.95 and "sphinx" or "sit", rng:NextNumber(30, 90)
		end
		if wary then
			if r < 0.55 then
				return "sphinx", rng:NextNumber(25, 60)
			end
			return r < 0.9 and "sit" or "stand", r < 0.9 and rng:NextNumber(10, 25) or rng:NextNumber(5, 10)
		end
		-- by day: lying up watching, flat out asleep (more in the midday heat), sitting up now and then
		local sideP = midday() and 0.48 or 0.34
		if r < sideP then
			return "side", rng:NextNumber(60, 200)
		elseif r < sideP + 0.44 then
			return "sphinx", rng:NextNumber(30, 110)
		elseif r < sideP + 0.58 then
			return "sit", rng:NextNumber(10, 25)
		end
		return "stand", rng:NextNumber(5, 12)
	end

	local function startRest()
		setState("rest", "settle")
		restLeft = 0
		me.turnStuck, me.turnTime = 0, 0
		boutLeft = night() and rng:NextNumber(400, 900) or rng:NextNumber(150, 420)
		quickRise = false
		target = nil
	end

	local function startReturn(run)
		me.chaseKey = nil
		me.homeRetried = false
		setState("return", run and "run" or "walk")
		quickRise = false
		postureGoal = "stand"
		me.homeBestD, me.homeBestAt = math.huge, now
		if flatDist(position, home) > 12 then
			planRoute(home)
		end
	end

	-- a patrol round its territory: a few spots (the male out toward the edge), sniffing and marking at each
	local function startPatrol()
		local pr = me.pride
		if not pr then
			return false
		end
		local list = {}
		local n = rng:NextInteger(2, 4)
		local last = position
		for _ = 1, n * 6 do
			if #list >= n then
				break
			end
			local x, z
			if sexName == "male" and rng:NextNumber() < 0.6 then
				local a = rng:NextNumber(0, math.pi * 2)
				local r = pr.half * rng:NextNumber(0.6, 0.85)
				x, z = pr.centre.X + math.cos(a) * r, pr.centre.Z + math.sin(a) * r
			else
				x = pr.centre.X + rng:NextNumber(-1, 1) * (pr.half - 15)
				z = pr.centre.Z + rng:NextNumber(-1, 1) * (pr.half - 15)
			end
			local spot = groundSpot(x, z)
			if spot and outsideBy(pr, spot) < -12 and flatDist(spot, last) > 25 and math.abs(spot.Y - position.Y) < 40 then
				table.insert(list, spot)
				last = spot
			end
		end
		if #list == 0 then
			return false
		end
		waypoints, wpI = list, 1
		setState("patrol", "walk")
		postureGoal = "stand"
		planRoute(waypoints[1])
		-- a pride mate or two may come along (in a line behind)
		local joined = 0
		for _, o in ipairs(pr.members) do
			if joined < MAX_FOLLOWERS and o ~= me and o.state == "rest" and o.join and rng:NextNumber() < 0.35 then
				if o.join(me, joined + 1) then
					joined += 1
				end
			end
		end
		return true
	end

	-- following a pride mate on its patrol
	me.join = function(who, place)
		if state ~= "rest" or posture == "side" and not trans and night() then
			return false
		end
		leader = who
		me.followPlace = place or 1
		setState("follow", "rise")
		postureGoal = "stand"
		return true
	end

	-- a small move: gets up, steps a few studs, turns and lies down again (near its spot)
	local function startShift()
		-- (always near where it was put - it never wanders off bit by bit)
		-- (and never onto another lion, or where one lies)
		local spot = nil
		for _ = 1, 8 do
			local a = rng:NextNumber(0, math.pi * 2)
			local r = rng:NextNumber(1.5, 4.5)
			local s = groundSpot(me.spawn.X + math.cos(a) * r, me.spawn.Z + math.sin(a) * r)
			if s and flatDist(s, position) >= 2 then
				local clear = true
				for _, o in ipairs(lions) do
					if o ~= me and o.pos and (flatDist(o.pos, s) < 4.5 or flatDist(o.home, s) < 4.5) then
						clear = false
						break
					end
				end
				if clear then
					spot = s
					break
				end
			end
		end
		if not spot then
			return false
		end
		target = nil
		waypoints, wpI = { spot }, 1
		setState("shift", "rise")
		postureGoal = "stand"
		return true
	end

	-- the pride's chasers after one intruder (at most MAX_CHASERS; the one who saw them always goes)
	local function chasersOf(player)
		local pr = me.pride
		if not pr then
			return {}
		end
		pr.chasers = pr.chasers or {}
		local list = pr.chasers[player]
		if not list then
			list = {}
			pr.chasers[player] = list
		end
		for i = #list, 1, -1 do
			local o = list[i]
			if o ~= me and (not o.model.Parent or o.chaseKey ~= player or not (o.state == "alert" or o.state == "chase" or o.state == "attack" or o.state == "fight" or o.state == "maul")) then
				table.remove(list, i)
			end
		end
		return list
	end
	joinChase = function(player, always)
		local list = chasersOf(player)
		if table.find(list, me) then
			return true
		end
		if #list < MAX_CHASERS or always then
			table.insert(list, me)
			return true
		end
		return false
	end
	-- backing the others up: up (or sitting up) where it lies, watching the intruder
	startWatch = function(t)
		target = t
		quickRise = false
		setState("watch", "up")
		me.watchPosture = rng:NextNumber() < 0.5 and "sit" or "stand"
		me.chaseKey = nil
	end

	-- the chase
	local function startAlert(t)
		target = t
		me.chaseKey = t.player
		joinChase(t.player, true)
		quickRise = true
		postureGoal = "stand"
		setState("alert", "rise")
		if rng:NextNumber() < 0.5 then
			snd.play("growl")
		end
		-- (a moment's stare only when they're still well off - close by, it just goes)
		stareLeft = flatDist(t.root.Position, position) > 18 and rng:NextNumber(0.1, 0.22) or 0
		-- (each lion its own distance past the edge - pride mates at least CHASE_PAST_SPREAD apart, so they don't all stop
		-- together; someone who hit it with a weapon it follows further out)
		local base = rng:NextNumber(CHASE_PAST_MIN, CHASE_PAST_MAX)
		local mates = me.pride and #me.pride.members - 1 or 0
		local spread = math.clamp((CHASE_PAST_MAX - CHASE_PAST_MIN) / math.max(1, mates), 4, CHASE_PAST_SPREAD)
		for _ = 1, 10 do
			local clash = false
			for _, o in ipairs(me.pride and me.pride.members or {}) do
				if o ~= me and o.chasePastBase and o.state ~= "rest" and math.abs(o.chasePastBase - base) < spread then
					clash = true
				end
			end
			if not clash then
				break
			end
			base = rng:NextNumber(CHASE_PAST_MIN, CHASE_PAST_MAX)
		end
		me.chasePastBase = base
		me.chasePast = base + (t.hit and HIT_EXTRA or 0)
		me.chaseStart = now
		me.outOfReach = 0
		me.slotDir = nil
	end
	local function startChase()
		if state ~= "chase" and rng:NextNumber() < 0.35 then
			snd.play("snarl", 0.9)
		end
		setState("chase", "run")
		quickRise = true
		me.slotDir = nil
		-- (the others fan out a little to either side while they're still far off)
		local pr = me.pride
		if pr and pr.alarm and pr.alarm.from ~= me then
			me.flank = (rng:NextNumber() < 0.5 and -1 or 1) * rng:NextNumber(3, 6)
		else
			me.flank = 0
		end
	end
	-- up close, on its feet: it squares up on its own side of them and strikes - paw and bite
	local function startFight()
		setState("fight", "square up")
		me.slotDir = nil
		me.attackReady = math.max(me.attackReady, now + rng:NextNumber(0.05, 0.3))
	end
	-- they're down: it goes in on its own side of them and bites
	local function startMaul()
		setState("maul", "close in")
		me.slotDir = nil
		me.maulNext = now + rng:NextNumber(0.05, 0.35)
		upAt = nil
	end
	local function startWarn()
		setState("warn", "stare")
		if rng:NextNumber() < 0.6 then
			snd.later(rng:NextNumber(0.2, 0.6), "growl")
		end
		actionLeft = rng:NextNumber(1.5, 4)
		me.roared = false
		me.waryUntil = now + WARY_TIME
		pantUntil = now + 25
		me.slotDir = nil
	end
	-- a strike from the clips (the male's crouching lunge-bite, the paw strike)
	local function startAttack(a)
		hitSent = false
		me.strikeFree, me.strikeKept = 1, 1
		curAttack = a
		setState("attack", a.kind)
		if rng:NextNumber() < 0.8 then
			snd.play("snarl")
		end
		snd.later(math.max(0, (a.impact - a.start) / a.rate - 0.05), "strike")
		-- (the legs keep going in the layer below while the strike comes in - no sudden stop)
		playClip(a.clip, a.rate, 0.22, a.start)
		if a.rootMotion then
			rootZ0 = rootBack(clips[a.clip], a.start)
			rootZPrev = rootZ0
			-- (the lunge's forward travel goes into the position, so this layer's root stays put)
			anim.extract = rootZ0
		end
	end
	-- the bite on the run (or, from close, a short lunge and a bite): head forward, jaws wide, snapped shut on them
	local function startBite(lunge)
		biteT, biteHit = 0, false
		if rng:NextNumber() < 0.7 then
			snd.play("snarl")
		end
		snd.later(0.2, "strike", 0.9)
		me.lungeLeft = lunge and 0.42 or 0
	end
	-- a bite into someone who's down: the head goes down onto them, the jaws close, a shake
	local function startMaulBite()
		mauT, maulHit = 0, false
		snd.later(0.26, "strike", 0.8)
	end

	-- the strike lands (only the player who was hit reports it; the server checks it)
	local function sendHit(kind)
		-- (a zombie / caveman too - reported through NpcThreats below)
		-- (UPDATE 140: any player, not just this screen's - this screen runs the lions for everyone, AnimalSync)
		if not target or (target.player == nil and not NpcThreats.isNpc(target.character)) then
			return
		end
		-- (nothing solid between its chest and them: never through a wall - 2026-11-29, the lion bit through them)
		do
			local tp = target.root and target.root.Position
			dryParams.FilterDescendantsInstances = rayIgnore
			local from = position + Vector3.new(0, CHEST, 0)
			if tp and workspace:Raycast(from, Vector3.new(tp.X, math.max(tp.Y, from.Y), tp.Z) - from, dryParams) then
				return
			end
		end
		-- (a zombie / caveman: NpcThreats reports it - what LionServer takes off a player for that strike; damage only)
		if NpcThreats.isNpc(target.character) then
			if require(game:GetService("ReplicatedStorage"):WaitForChild("BuildCover")).clear(position) then
				NpcThreats.hit(model, target.character, kind == "bite" and 35 or kind == "maul" and 8 or 25, position, kind ~= "maul" and 2 or nil)
			end
			return
		end
		-- (a knock-down only once they're up again; bites into someone down are their own thing)
		-- (UPDATE 140: another player's - kept per player, no camera shake here; their own screen sends it, AnimalSync)
		local other = target.player ~= localPlayer and target.player or nil
		if other then
			if not other:IsA("Player") then
				return
			end
			if kind ~= "maul" then
				if now - (lastHitOnOther[other] or -math.huge) < 2.5 then
					return
				end
				lastHitOnOther[other] = now
			end
			if strikeRemote and strikeRemote:IsA("RemoteEvent") then
				local pr = me.pride
				local out = pr and flatOf(target.root.Position - pr.centre) or facing
				local dir = (out * 0.7 + facing * 0.3)
				if require(game:GetService("ReplicatedStorage"):WaitForChild("BuildCover")).clear(position) then
					AnimalSync.strike(other, strikeRemote, kind, flatOf(dir), flatOf(target.root.Position - position))
				end
			end
			return
		end
		if kind ~= "maul" then
			if now - lastHitOnMe < 2.5 then
				return
			end
			lastHitOnMe = now
		end
		shakeTrauma = math.min(1, shakeTrauma + (kind == "maul" and 0.45 or 0.85))
		if strikeRemote and strikeRemote:IsA("RemoteEvent") then
			-- (flung outward - away from the middle of the territory - and a bit along the way the lion is going)
			local pr = me.pride
			local out = pr and flatOf(target.root.Position - pr.centre) or facing
			local dir = (out * 0.7 + facing * 0.3)
			-- (and which way it came at them - for the shield)
			-- (not through a wall / gate someone built - BuildCover, 2026-12-01)
			if require(game:GetService("ReplicatedStorage"):WaitForChild("BuildCover")).clear(position) then
				strikeRemote:FireServer(kind, flatOf(dir), flatOf(target.root.Position - position))
			end
		end
	end

	-- where it stands to fight or bite: its own side of them, well round from the others' (no two lions in one place)
	local function slotPoint(tp, dist)
		local pr = me.pride
		local list = pr and pr.close and target and pr.close[target.player]
		local i = list and table.find(list, me)
		if list and i then
			-- (one of the few at them: sides set out evenly round from the first lion's side - fixed, no two the same)
			list.base = list.base or flatOf(position - tp)
			local dir = rotateFlat(list.base, (i - 1) * (2 * math.pi / MAX_CLOSE))
			me.slotDir, me.slotTarget = dir, target.player
			return tp + dir * dist
		end
		if not me.ringer then
			-- (not on the list yet - this frame only)
			return tp + flatOf(position - tp) * dist
		end
		-- (circling: spread round between the ones at them, in a fixed order)
		local ring = {}
		for _, o in ipairs(pr and pr.members or {}) do
			if o.ringer and o.closeKey == (target and target.player) then
				table.insert(ring, o)
			end
		end
		table.sort(ring, function(a, c)
			return a.spawn.X + a.spawn.Z * 0.001 < c.spawn.X + c.spawn.Z * 0.001
		end)
		local k = table.find(ring, me) or 1
		local base = (list and list.base) or flatOf(position - tp)
		local dir = rotateFlat(base, math.pi / MAX_CLOSE + (k - 1) * (2 * math.pi / math.max(#ring, 1)))
		me.slotDir, me.slotTarget = dir, target and target.player
		return tp + dir * RING_DIST
	end

	-- the way ahead clear of the other lions for a spring (the male's lunge carries it ~5 studs)
	local function lungeClear()
		for _, o in ipairs(lions) do
			if o ~= me and o.model.Parent and o.pos and o.facing and flatDist(o.pos, position) < 16 then
				for _, k in ipairs({ 2, 4, 6 }) do
					if bodyGap(position + facing * k, o) < BODY_GAP then
						return false
					end
				end
			end
		end
		return true
	end
	-- which strike from close (the ones that reach), picked at random by weight
	local function pickClose(d)
		local total, list = 0, {}
		for _, a in ipairs(S.close) do
			if d <= a.reach + 0.5 and d >= (a.minReach or 0) and (not a.clip or clips[a.clip]) and not (a.rootMotion and not lungeClear()) then
				table.insert(list, a)
				total += a.weight
			end
		end
		local r = rng:NextNumber() * total
		for _, a in ipairs(list) do
			r -= a.weight
			if r <= 0 then
				return a
			end
		end
		return list[#list]
	end

	-- weapons: the server sets AttackTarget / AttackUntil on the model when someone hits it
	local function readProvoked()
		local untilNow = model:GetAttribute("AttackUntil")
		if untilNow == lastProvoke then
			return nil
		end
		lastProvoke = untilNow
		local id = model:GetAttribute("AttackTarget")
		local attacker = typeof(id) == "number" and Players:GetPlayerByUserId(id) or nil
		local character = attacker and attacker.Character
		local aroot = character and character:FindFirstChild("HumanoidRootPart")
		if aroot and typeof(untilNow) == "number" and workspace:GetServerTimeNow() < untilNow then
			return { player = attacker, character = character, root = aroot }
		end
		return nil
	end

	local function raiseAlarm(t, fromHit)
		local pr = me.pride
		if not pr then
			return
		end
		local a = pr.alarm
		if a and a.player == t.player and now - a.since < 3 then
			return
		end
		pr.alarm = { player = t.player, character = t.character, root = t.root, since = now, from = me, hit = fromHit }
	end

	-- ============================================================================================
	-- eyes and ears
	-- ============================================================================================
	local function eyePos()
		local head = allBones.Head_M
		return head and head.TransformedWorldCFrame.Position or (position + Vector3.new(0, BODY_UP * 1.4, 0))
	end
	-- (on someone's trail - chasing, fighting: it knows where they are only while it can see them (head or body) or
	-- they're right on it; else where it last saw them - me.lostFor: how long ago. 2026-11-30, user: "they mustn't see
	-- me behind a wall / in my base")
	me.known = function(t)
		local tp = t.root.Position
		local who = t.player
		if now - (me.knownAt or -1e9) > 1 or me.knownWho ~= who then
			me.knownWho, me.knownSeen, me.knownPos = who, now, tp
		end
		me.knownAt = now
		local eye = eyePos()
		local head = t.root.Parent and t.root.Parent:FindFirstChild("Head")
		if lineClear(eye, tp) or (head and lineClear(eye, head.Position)) then
			me.knownSeen, me.knownPos, me.lostFor = now, tp, 0
			return tp
		end
		me.lostFor = now - me.knownSeen
		return me.knownPos
	end
	local function sense(dt)
		local asleep = posture == "side" and not trans and state == "rest" and liftW < 0.5
		local eye = eyePos()
		local best = nil
		local seenNow = {}
		for _, p in ipairs(playersNear(position, 48)) do
			local a = aware[p.player] or 0
			local R = me.sight
			if p.crouch then
				R *= CROUCH_SIGHT
			end
			if p.speed < 1.5 then
				R *= STILL_SIGHT
			end
			if facing:Dot(flatOf(p.root.Position - position)) < -0.4 then
				R *= REAR_SIGHT
			end
			if night() then
				R *= NIGHT_SIGHT
			end
			if now < me.waryUntil then
				R *= WARY_SIGHT
			end
			-- (in view a little further off than it can make them out: it watches them, head up)
			local seen, watching = false, false
			if not asleep and p.dist < R * 1.4 then
				local head = p.character:FindFirstChild("Head")
				local clear = (head and lineClear(eye, head.Position)) or lineClear(eye, p.root.Position)
				seen = clear and p.dist < R
				watching = clear and not seen
			end
			local hearR = 0
			if p.speed > 18 then
				hearR = HEAR_RUN
			elseif p.speed > 2.5 then
				hearR = p.crouch and HEAR_CROUCH or HEAR_WALK
			end
			if not asleep then
				hearR *= 1.3
			end
			-- (not through a wall / gate someone built - BuildCover, 2026-12-01; sight is already blocked by it)
			local heard = p.dist < hearR and not require(game:GetService("ReplicatedStorage"):WaitForChild("BuildCover")).between(position + Vector3.new(0, 2, 0), p.root.Position)
			-- (a wall between: not heard at all - right against a wall on the other side it noticed you, 2026-11-30)
			if heard and not lineClear(eye, p.root.Position) then
				heard = false
			end
			if seen then
				a += dt * (6 + 6 * math.clamp(1 - p.dist / R, 0, 1))
			elseif watching and a < 0.6 then
				a = math.min(0.6, a + dt * 0.9)
			elseif heard then
				a += dt * (asleep and 4 or 1.6)
			else
				a -= dt * 0.25
			end
			a = math.clamp(a, 0, 1.5)
			aware[p.player] = a
			seenNow[p.player] = true
			p.aware = a
			if a >= 0.12 and (not best or a > best.aware) then
				best = p
			end
		end
		for pl, a in pairs(aware) do
			if not seenNow[pl] then
				a -= dt * 0.25
				aware[pl] = a > 0 and a or nil
			end
		end
		return best
	end

	-- ============================================================================================
	-- the per-frame update
	-- ============================================================================================
	-- ============================================================================================
	-- the warning display: someone it spotted (not someone who hit it)
	-- ============================================================================================
	me.startThreat = function(t, delay)
		target = t
		me.chaseKey = nil
		local lying = posture ~= "stand" or trans ~= nil
		local pr = me.pride
		local hasMale = false
		for _, o in ipairs(pr and pr.members or {}) do
			if o.sex == "male" and o.model.Parent then
				hasMale = true
			end
		end
		-- (the male makes the display; a lioness only if there's no male)
		local displayer = sexName == "male" or not hasMale
		setState("threat", "notice")
		actionLeft = (delay or 0) + rng:NextNumber(0.4, 1.0)
		-- (already stirred up - after a chase, or at night - it skips the bluff)
		local edgy = now < me.waryUntil or night()
		me.thr = { displayer = displayer, from = position, ref = flatDist(t.root.Position, position), start = now, mocked = edgy, roared = false, nextGrowl = now + rng:NextNumber(1.5, 3), goneFor = 0 }
		me.threatPosture = (displayer or not lying) and "stand" or "sphinx"
		quickRise = false
		if pr and (not pr.threat or pr.threat.player ~= t.player or now - pr.threat.since > 30) then
			pr.threat = { player = t.player, character = t.character, root = t.root, since = now, from = me }
		end
	end
	-- the real charge (the whole pride)
	me.threatAttack = function()
		local t = target
		me.thr = nil
		raiseAlarm(t, false)
		joinChase(t.player, true)
		startAlert(t)
		stareLeft = 0
	end
	-- they've gone: it watches them a moment longer and settles, wary
	me.threatCalm = function()
		me.thr = nil
		me.waryUntil = now + WARY_TIME
		target = nil
		if flatDist(position, home) > 2.5 then
			startReturn()
		else
			startRest()
		end
	end
	-- once a frame in the display; true if it moved
	me.threatStep = function(dt)
		local th = me.thr
		local pr = me.pride
		if not th or not targetValid(target) or not pr then
			me.threatCalm()
			return false
		end
		local tp = target.root.Position
		local d = flatDist(tp, position)
		local want = flatOf(tp - position)
		local tv = target.root.AssemblyLinearVelocity
		local tFlat = Vector3.new(tv.X, 0, tv.Z)
		-- (their speed away from it: + going, - coming)
		local away = tFlat:Dot(want)
		local moved = false
		-- right up to it, or running from it close by: it goes at once
		if d < (th.displayer and THREAT_CLOSE_M or THREAT_CLOSE_F) or (tFlat.Magnitude > 18 and away > 10 and d < 30) then
			me.threatAttack()
			return false
		end
		-- gone: well away, or out of the territory
		if d > THREAT_GONE or outsideBy(pr, tp) > 6 then
			th.goneFor += dt
		else
			th.goneFor = 0
		end
		if th.goneFor > 2.5 and action ~= "roar" and action ~= "mock" then
			me.threatCalm()
			return false
		end
		-- (coming on at it after the last warning)
		local closing = d < th.ref - 5
		if standing() and action ~= "mock" then
			facing = turnSafe(want, (th.displayer and 2.2 or 1.4) * dt)
		end
		actionLeft -= dt
		if not th.displayer then
			-- a lioness: she watches them, tail flicking; a low growl if they're near; they come on at her - she goes
			if action == "notice" and actionLeft <= 0 then
				action = "watch"
			end
			if d < 20 and now >= th.nextGrowl then
				th.nextGrowl = now + rng:NextNumber(3.5, 6)
				snd.play("growl", 0.9)
			end
			if d < 12 and closing then
				me.threatAttack()
			elseif now - th.start > 45 then
				me.threatCalm()
			end
			return false
		end
		if action == "notice" then
			-- (up, turned to them)
			if actionLeft <= 0 and standing() then
				action = "approach"
				actionLeft = rng:NextNumber(2.5, 4.5)
				th.walkTo = rng:NextNumber(THREAT_STEP_MIN, THREAT_STEP_MAX)
				th.from = position
			end
		elseif action == "approach" then
			-- a few slow, stiff steps toward them, head low
			if flatDist(position, th.from) < th.walkTo and d > THREAT_STOP and actionLeft > 0 then
				local _, blocked = moveToward(tp, WALK_SPEED * 0.9, dt, TURN_WALK)
				moved = true
				if blocked then
					actionLeft = 0
				end
			else
				action = "stare"
				actionLeft = rng:NextNumber(1.2, 2.2)
				th.ref = d
				snd.play("growl")
			end
		elseif action == "stare" then
			-- the stare and the growl, then the roar right at them
			if actionLeft <= 0 and math.abs(signedAngle(facing, want)) < 0.3 then
				th.roared = true
				action = "roar"
				if clips.Roar then
					actionLeft = clips.Roar.length
					playClip("Roar", 1, 0.3, 0)
					snd.roar()
				else
					actionLeft = 2.6
					snd.call()
				end
			end
		elseif action == "roar" then
			if actionLeft <= 0.25 then
				action = "hold"
				actionLeft = rng:NextNumber(4, 7)
				th.ref = math.min(th.ref, d)
				th.nextGrowl = now + rng:NextNumber(2, 3.5)
			end
		elseif action == "hold" then
			-- it stands its ground, staring, growling; they stay or come on - it comes at them
			if now >= th.nextGrowl then
				th.nextGrowl = now + rng:NextNumber(3, 5)
				snd.play("growl", 0.9)
			end
			-- (backing off: moving away, or already well back from where they stood)
			local leaving = (away > 2 and d > th.ref + 3) or d > th.ref + 6
			if leaving then
				actionLeft = math.max(actionLeft, 2)
			end
			if closing or (actionLeft <= 0 and not leaving and d < 30) then
				if not th.mocked then
					-- the bluff: a burst at them that stops short
					th.mocked = true
					action = "mock"
					actionLeft = 1.3
					th.mockStop = math.max(MOCK_STOP, d - rng:NextNumber(MOCK_SHORT_MIN, MOCK_SHORT_MAX))
					snd.play("snarl")
				elseif closing or d < THREAT_STAY or now - th.start > THREAT_LONG then
					me.threatAttack()
					return false
				else
					actionLeft = rng:NextNumber(3, 5)
				end
			elseif actionLeft <= 0 then
				actionLeft = rng:NextNumber(2, 4)
			end
		elseif action == "mock" then
			-- (it brakes in time: the stop is well short of them)
			if d > th.mockStop + speed * 0.25 and actionLeft > 0 then
				moveToward(tp, 16, dt, TURN_RUN, true)
				moved = true
			else
				-- (stopped short: stands there, growling at them)
				action = "hold"
				actionLeft = rng:NextNumber(2.5, 4)
				th.ref = d
				th.nextGrowl = now + 0.4
			end
		end
		return moved
	end

	local function update(dt)
		dt = math.min(dt, 0.35)
		clock += dt
		stateTime += dt
		local pr = me.pride

		-- hit by a weapon: the pride goes for them (whoever they are, wherever they are)
		local provoker = readProvoked()
		-- (shot from far off - AnimalRelocate.FAR_HIT: no going for them; the whole group runs off, away from the shooter,
		-- and settles in a new place - its new home and territory. Up close it is a fight, as before)
		local relocating = pr and pr.relocate and now - pr.relocate.since < 25
		if provoker then
			-- (a fresh hit always counts - for 25 s after any scare a hit from close by was dropped, and the pride lay
			-- on; and it knows where the shooter is now, 2026-11-30)
			me.knownAt = nil
			if pr and Relocate.isFar(position, provoker.root.Position) then
				local spot = Relocate.pickSpot(pr.centre, provoker.root.Position)
				if spot then
					pr.relocate = { spot = spot, from = pr.centre, since = now }
				else
					raiseAlarm(provoker, true)
				end
			else
				raiseAlarm(provoker, true)
			end
		end
		-- (spooked by a miss landing near one of them - AnimalRelocate.spook: the whole group moves, the same way)
		local spookSpot = Relocate.claim(model, position)
		if spookSpot and pr and not relocating then
			pr.relocate = { spot = spookSpot, from = pr.centre, since = now }
		end
		if pr and pr.relocate and me.relocSeen ~= pr.relocate.since and (state == "rest" or state == "patrol" or state == "follow" or state == "shift" or state == "return" or state == "watch" or state == "warn" or state == "alert") then
			me.relocSeen = pr.relocate.since
			-- (each keeps its place in the group, a little closer together)
			local off = home - pr.relocate.from
			off = Vector3.new(off.X, 0, off.Z)
			if off.Magnitude > 15 then
				off = off.Unit * 15
			end
			local p = pr.relocate.spot + off
			home = groundSpot(p.X, p.Z) or pr.relocate.spot
			me.home, me.spawn = home, home
			target = nil
			startReturn(true)
			quickRise = true -- (startled: up at once, not the slow way)
			prideDirty = true
		end

		-- the eyes and ears (a few times a second)
		senseLeft -= dt
		if senseLeft <= 0 then
			local sdt = 0.15 - senseLeft
			senseLeft = 0.15
			noticed = sense(sdt)
			if noticed and pr then
				local inside = outsideBy(pr, noticed.root.Position) <= 0
				-- (someone it gave up on as out of reach: left be a while, unless they come close)
				local ignored = me.ignore and me.ignore[noticed.player] and now < me.ignore[noticed.player] and noticed.dist > 12
				if noticed.aware >= 1 and inside and not ignored and state == "warn" then
					raiseAlarm(noticed, false)
				elseif noticed.aware >= 1 and inside and not ignored and (state == "rest" or state == "patrol" or state == "follow" or state == "shift" or state == "return") then
					me.startThreat(noticed)
				end
			end
		end

		-- the pride's alarm: everyone reacts, each in its own time (the one who saw them first is quickest; a sleeper
		-- takes a moment longer)
		if pr and pr.alarm and pr.alarm.since ~= me.alarmSeen and now - pr.alarm.since < 5 then
			me.alarmSeen = pr.alarm.since
			local asleep = posture == "side" and not trans
			me.reactAt = now + (pr.alarm.from == me and 0.05 or rng:NextNumber(0.1, 0.4)) + (asleep and 0.15 or 0)
			me.reactTo = pr.alarm
		end
		local pth = pr and pr.threat
		if pth and pth.from ~= me and now - pth.since < 8 and me.threatSeen ~= pth.since and (state == "rest" or state == "patrol" or state == "follow" or state == "shift" or state == "return") then
			me.threatSeen = pth.since
			local t = { player = pth.player, character = pth.character, root = pth.root }
			if not (posture == "side" and not trans and night()) and targetValid(t) and outsideBy(pr, t.root.Position) < 0 then
				me.startThreat(t, rng:NextNumber(0.2, 1.0))
			end
		end
		if me.reactTo and now >= me.reactAt then
			local a = me.reactTo
			me.reactTo = nil
			local t = { player = a.player, character = a.character, root = a.root, hit = a.hit }
			local busy = state == "chase" or state == "attack" or state == "fight" or state == "maul" or state == "alert"
			if targetValid(t) and pr and outsideBy(pr, t.root.Position) < (CHASE_PAST_MIN - 2 + (a.hit and HIT_EXTRA or 0)) and not (busy and target and target.player == t.player) then
				if joinChase(t.player, a.from == me) then
					startAlert(t)
				elseif state ~= "watch" then
					startWatch(t)
				end
			end
		end

		-- ============================================================================================
		-- the states
		-- ============================================================================================
		local moving = false
		local posAtStart = position
		if state == "rest" then
			-- (back at its spot first)
			if flatDist(position, home) > 2.5 and posture == "stand" then
				startReturn()
			else
				restLeft -= dt
				boutLeft -= dt
				if restLeft <= 0 then
					restPosture, restLeft = pickRest()
				end
				-- (turned the way it was put before it lies down: it stays up until it faces that way)
				postureGoal = restPosture
				if standing() and restPosture ~= "stand" and math.abs(signedAngle(facing, homeFacing)) > 0.1 then
					postureGoal = "stand"
					local before = facing
					facing = turnSafe(homeFacing, 0.9 * dt)
					me.turnTime = (me.turnTime or 0) + dt
					if math.abs(signedAngle(before, facing)) < 1e-4 then
						me.turnStuck = (me.turnStuck or 0) + dt
					else
						me.turnStuck = 0
					end
					if me.turnStuck > 2 or me.turnTime > 7 then
						homeFacing = facing
					end
				end
				-- time for something else
				if boutLeft <= 0 and trans == nil then
					boutLeft = rng:NextNumber(60, 140)
					local r = rng:NextNumber()
					local patrolP = night() and 0.06 or (duskDawn() and 0.55 or (midday() and 0.1 or 0.25))
					if now > me.waryUntil and r < patrolP then
						startPatrol()
					elseif r < patrolP + 0.3 then
						startShift()
					end
				end
			end
		elseif state == "shift" then
			if action == "rise" then
				if standing() then
					action = "walk"
				end
			elseif action == "walk" then
				local arrived = follow(waypoints[1], WALK_SPEED * 0.8, dt, TURN_WALK)
				moving = true
				if arrived or stateTime > 15 then
					-- (it turns round on the new spot - and that becomes its spot for now)
					home = position
					homeFacing = rotateFlat(facing, rng:NextNumber(-2.2, 2.2))
					startRest()
				end
			end
		elseif state == "patrol" then
			if action == "walk" then
				if standing() then
					local goal = waypoints[wpI]
					local arrived, blocked = follow(goal, PATROL_SPEED, dt, TURN_WALK)
					moving = true
					-- (no nearer to it for a good while, or held up right there - an edge it won't go down, a bank too
					-- steep: it gives that spot up)
					local gd = flatDist(goal, position)
					if stateTime < 0.1 or gd < (me.wpBest or math.huge) - 1 then
						me.wpBest, me.wpBestAt = gd, now
					end
					me.wpStuck = (stateTime < 0.1 and 0) or (blocked and (me.wpStuck or 0) + dt) or math.max(0, (me.wpStuck or 0) - dt)
					if arrived or (blocked and stateTime > 40) or stateTime > 70 or now - (me.wpBestAt or now) > 10 or me.wpStuck > 3 then
						action = "sniff"
						actionLeft = rng:NextNumber(2, 4)
						stateTime = 0
					end
				end
			elseif action == "sniff" then
				actionLeft -= dt
				if actionLeft <= 0 then
					if sexName == "male" and rng:NextNumber() < 0.45 then
						action = "mark"
						actionLeft = 1.8
					elseif sexName == "male" and clips.Roar and rng:NextNumber() < (duskDawn() and 0.4 or 0.15) then
						action = "roar"
						actionLeft = clips.Roar.length / 1.0
						playClip("Roar", 1, 0.3, 0)
						snd.roar()
					elseif sexName == "female" and rng:NextNumber() < (duskDawn() and 0.3 or 0.08) then
						action = "roar"
						actionLeft = 2.6
						snd.call()
					else
						action = "next"
					end
				end
			elseif action == "mark" then
				actionLeft -= dt
				if actionLeft <= 0 then
					if clips.Roar and rng:NextNumber() < (duskDawn() and 0.4 or 0.15) then
						action = "roar"
						actionLeft = clips.Roar.length
						playClip("Roar", 1, 0.3, 0)
						snd.roar()
					else
						action = "next"
					end
				end
			elseif action == "roar" then
				actionLeft -= dt
				if actionLeft <= 0.3 then
					action = "next"
				end
			end
			if action == "next" then
				wpI += 1
				if wpI > #waypoints then
					startReturn()
				else
					action = "walk"
					stateTime = 0
					planRoute(waypoints[wpI])
				end
			end
		elseif state == "follow" then
			if not leader or leader.stopped or not leader.model.Parent or (leader.state ~= "patrol" and leader.state ~= "return") then
				startReturn()
			elseif standing() then
				action = "walk"
				-- (a few studs behind the leader, a little off to one side)
				local place = me.followPlace or 1
				local back = leader.pos - leader.facing * (1 + 7 * place) + leader.facing:Cross(Vector3.yAxis) * (place % 2 == 1 and 2.5 or -2.5)
				local d = flatDist(back, position)
				if d > 2 then
					follow(back, math.clamp(d * 0.9, 1.5, PATROL_SPEED * 1.15), dt, TURN_WALK)
					moving = true
				else
					speed = damp(speed, 0, 4, dt)
					facing = turnSafe(leader.facing, 1 * dt)
				end
				if leader.state == "return" then
					startReturn()
				end
			end
		elseif state == "return" then
			if standing() then
				local far = flatDist(position, home)
				-- (back from a chase it runs home, and walks the last bit)
				local running = action == "run" and far > RETURN_WALK
				-- (straight to its spot; on it, it turns round the way it was put - see rest)
				local arrived = follow(home, running and RETURN_RUN_SPEED or HOME_SPEED, dt, running and TURN_RUN or TURN_WALK, running)
				moving = true
				if far < (me.homeBestD or math.huge) - 0.5 then
					me.homeBestD, me.homeBestAt = far, now
				end
				local stale = now - (me.homeBestAt or now)
				if arrived or far < 1.0 then
					startRest()
				elseif (far < 4 and stale > 2.5) or (far < 8 and stale > 6) or stale > 12 or (stateTime > 90 and far <= 20) then
					if (far > 20 and stateTime < 60) or (far > 8 and not me.homeRetried) then
						-- (no nearer for a long while: it tries a fresh way back)
						me.homeRetried = true
						if far > 12 then
							planRoute(home)
						else
							route.path = nil
						end
						me.homeBestD, me.homeBestAt = math.huge, now
					else
						-- (can't get right into its spot - a mate in the way: it settles where it is, a stride or two off)
						home = position
						startRest()
					end
				end
			end
		elseif state == "watch" then
			-- backing the others up: it stays where it is, up, turned to the intruder, watching; close by, it goes too
			if not targetValid(target) or not pr then
				startRest()
			else
				local tp = target.root.Position
				local d = flatDist(tp, position)
				if standing() then
					facing = turnSafe(flatOf(tp - position), 1.5 * dt)
				end
				if d < WATCH_JOIN and outsideBy(pr, tp) < 0 and #chasersOf(target.player) < MAX_CHASERS then
					startAlert(target)
				elseif outsideBy(pr, tp) > 10 or (stateTime > 5 and #chasersOf(target.player) == 0) then
					startRest()
				end
			end
		elseif state == "threat" then
			if me.threatStep(dt) then
				moving = true
			end
		elseif state == "alert" then
			if not targetValid(target) then
				startReturn()
			else
				local tp = target.root.Position
				lookYawGoal = 0
				if standing() then
					-- swings round to face them, then a moment's stare (head low, snarling) and it goes
					local want = flatOf(tp - position)
					facing = turnSafe(want, 5 * dt)
					if math.abs(signedAngle(facing, want)) < 0.35 then
						stareLeft -= dt
						if stareLeft <= 0 then
							startChase()
						end
					end
				end
			end
		elseif state == "chase" or state == "attack" or state == "fight" or state == "maul" then
			if not targetValid(target) or not pr then
				startReturn(true)
			else
				local tp = me.known(target) -- (where it knows they are)
				local d = flatDist(tp, position)
				local want = flatOf(tp - position)
				local tv = target.root.AssemblyLinearVelocity
				local tSpeed = Vector3.new(tv.X, 0, tv.Z).Magnitude
				local past = outsideBy(pr, tp)
				local down = target.character:GetAttribute("Ragdolled") == true
				-- (out of its reach - out in deep water, up on top of something, or it's stuck against something - for a
				-- good while: it gives it up)
				local th = target.character:FindFirstChildOfClass("Humanoid")
				local swimming = th and th:GetState() == Enum.HumanoidStateType.Swimming
				if d > 6 and (swimming or tp.Y - position.Y > 7 or blockedFor > 0.4) then
					me.outOfReach = (me.outOfReach or 0) + dt
				else
					me.outOfReach = math.max(0, (me.outOfReach or 0) - dt * 2)
				end
				local unreachable = me.outOfReach > 4
				-- (or lost them - out of its sight, behind a wall, in a base - for 4 s)
				local giveUp = past > me.chasePast or now - (me.chaseStart or now) > CHASE_TIME or unreachable or (me.lostFor or 0) > 4
				if giveUp and unreachable then
					me.ignore = me.ignore or {}
					me.ignore[target.player] = now + 15
				end
				-- (a strike already under way plays out first)
				if giveUp and state ~= "attack" and not biteT and not mauT then
					startWarn()
				elseif state == "chase" then
					if down then
						startMaul()
					elseif d < FIGHT_RANGE and tSpeed < 9 and not biteT then
						-- (caught up with someone who isn't running: a fight, close)
						startFight()
					elseif d < FIGHT_RANGE + 3 and not biteT and tv:Dot(flatOf(position - tp)) > 6 then
						-- (2026-12-03, user video: someone running AT it - it meets them head-on, a fight; it used to run on
						-- at where they'd be, through them, and gallop round in a loop)
						startFight()
					elseif tSpeed < 9 and not biteT and d < 9 and facing:Dot(want) > 0.9 and now > me.attackReady and (function()
						for _, a in ipairs(S.close) do
							if a.minReach and d >= a.minReach and d <= a.reach and clips[a.clip] and lungeClear() then
								me.attackReady = now + rng:NextNumber(FIGHT_COOL_MIN, FIGHT_COOL_MAX)
								startAttack(a)
								return true
							end
						end
						return false
					end)() then
						-- (the male sprang at them from a few strides off)
					else
						-- runs them down: aims a little ahead of them, the others fanning out while far off; close enough, it
						-- bites on the run (no paw strikes at a gallop - the paws are for close fights)
						if not biteT and now > (me.biteReady or 0) and d < RUNBITE_REACH + math.min(speed, 30) * 0.05 and facing:Dot(want) > 0.86 then
							startBite(false)
						end
						local lead = math.clamp(d / S.chaseSpeed, 0, 0.5)
						local aim = tp + Vector3.new(tv.X, 0, tv.Z) * lead
						if me.flank ~= 0 then
							local side = want:Cross(Vector3.yAxis)
							aim += side * me.flank * math.clamp((d - 12) / 20, 0, 1)
						end
						-- (right on them it matches their pace - it doesn't run through them)
						local spd = S.chaseSpeed * math.clamp(d / 9, 0.5, 1)
						if d < 6 then
							spd = math.max(tSpeed + 2, 6)
						end
						if standing() then
							local _, blocked = moveToward(aim, spd, dt, TURN_RUN, true)
							moving = true
							-- (round things in the way: a route, asked for again now and then)
							if blocked and (not route.goal or flatDist(route.goal, tp) > 6 or not route.path) and now > (me.routeAsk or 0) then
								me.routeAsk = now + 0.8
								planRoute(tp)
							end
						end
					end
				elseif state == "fight" or state == "maul" then
					-- its own side of them, a body length off (the head over them when they're down); far off it runs
					-- there, close it steps round, facing them
					-- (a big pride: if it isn't one of the few at them, it circles them a little further off)
					local spot = slotPoint(tp, me.ringer and RING_DIST or (state == "maul" and MAUL_DIST or FIGHT_DIST))
					local toSpot = flatDist(spot, position)
					-- (2026-12-03, user video: running at it mid-fight sent it off at a gallop - its spot, a body length off them,
					-- was suddenly behind it / round the far side, and it ran there through them) they're on it, at its fighting
					-- distance or closer: it holds its ground, turned to them, and fights - no running off to its spot
					if state == "fight" and not me.ringer and standing() and (d < FIGHT_DIST + 0.5 or (d < FIGHT_DIST + 2 and tv:Dot(flatOf(position - tp)) > 4)) then
						toSpot = 0
					end
					if me.lungeLeft and me.lungeLeft > 0 then
						-- (the lunge: a quick dash in at them for the bite)
						me.lungeLeft -= dt
						facing = turnSafe(want, 6 * dt)
						speed = damp(speed, math.clamp((d - 3) * 9, 0, 20), 10, dt)
						moveFlat(facing, math.min(speed * dt, math.max(0, d - 2.5)))
						moving = true
					elseif toSpot > 1.5 then
						-- (never walks at them: it runs in, keeping up with them, or dashes round to its side)
						-- (braking as it gets there - no dead stop)
						moveToward(spot, math.min(math.clamp(math.max(tSpeed + 4, toSpot * 4), 12, 24), tSpeed + math.sqrt(70 * toSpot)), dt, TURN_RUN, true)
						moving = true
					elseif toSpot > 0.5 and standing() and tSpeed < 3 then
						moveToward(spot, math.clamp(toSpot * 2, 1, 3), dt, TURN_RUN * 0.8)
						moving = true
					else
						speed = damp(speed, 0, 6, dt)
					end
					if toSpot < 3 and standing() and not (me.lungeLeft and me.lungeLeft > 0) then
						facing = turnSafe(want, 5 * dt)
					end
					if state == "fight" then
						-- strikes, with a moment between: paw strikes and bites (the lioness: mostly the paw)
						if not me.ringer and not biteT and now > me.attackReady and toSpot < 2.5 and facing:Dot(want) > 0.85 then
							local a = pickClose(d)
							if a then
								me.attackReady = now + rng:NextNumber(FIGHT_COOL_MIN, FIGHT_COOL_MAX)
								if a.lunge then
									startBite(true)
								else
									startAttack(a)
								end
							end
						end
						if down then
							startMaul()
						elseif d > FIGHT_RANGE + 3 and tSpeed > 8 and not biteT then
							-- (they've broken away: after them)
							startChase()
						end
					else
						-- bites into them while they're down, one after another (the pride from different sides)
						if not me.ringer and not mauT and now > (me.maulNext or 0) and toSpot < 2.2 and facing:Dot(want) > 0.8 then
							startMaulBite()
							me.maulNext = now + rng:NextNumber(MAUL_COOL_MIN, MAUL_COOL_MAX)
						end
						if not down then
							upAt = upAt or now
							if now - upAt > 0.2 and not mauT then
								if d < FIGHT_RANGE + 2 then
									startFight()
								else
									startChase()
								end
							end
						else
							upAt = nil
						end
					end
				elseif state == "attack" then
					local a = curAttack
					-- keeps on them through the strike: turned to them, moving with them (never through them)
					facing = turnSafe(want, 6 * dt)
					local goal = math.clamp((d - (a.rootMotion and 6 or FIGHT_DIST)) * 4, 0, S.chaseSpeed)
					speed = damp(speed, goal, 5, dt)
					local move = speed * dt
					if a.rootMotion then
						-- (the lunge carries it forward: the clip's own forward travel moves the lion)
						local rz = rootBack(clips[a.clip], anim.t)
						local fwdMove = rootZPrev - rz
						rootZPrev = rz
						-- (easing off as it gets right on them - no dead stop at the end of the spring)
						if fwdMove > 0 then
							move += fwdMove * math.clamp((d - 3) / 3, 0, 1)
						end
					end
					-- (a mate in the way of the strike: it eases off a moment before reaching them and picks up again
					-- smoothly once past - never stopped dead and then lurching on)
					local free = 1
					do
						local probe = position + facing * math.max(move / math.max(dt, 1e-3), 4) * 0.2
						for _, o in ipairs(lions) do
							if o ~= me and o.model.Parent and o.pos and o.facing and flatDist(o.pos, position) < 14 then
								local gp = bodyGap(probe, o)
								if gp < gapNeed(o) and gp < bodyGap(position, o) then
									free = 0.3
									break
								end
							end
						end
					end
					me.strikeFree = damp(me.strikeFree or 1, math.min(free, me.strikeKept or 1), 10, dt)
					me.stepKept = 1
					moveFlat(facing, math.min(move * me.strikeFree, math.max(0, d - 2.5)))
					me.strikeKept = me.stepKept
					moving = true
					-- the moment it lands: the jaws / the paw on them?
					if not hitSent and anim.name == a.clip and anim.t >= a.impact - 0.06 and anim.t <= a.impact + 0.12 then
						for _, bn in ipairs(a.hit) do
							local bone = allBones[bn]
							if bone and closestPartDistance(bone.TransformedWorldCFrame.Position, target.character) < a.radius then
								hitSent = true
								sendHit(down and "maul" or a.kind)
								break
							end
						end
					end
					if anim.name ~= a.clip or anim.t >= a.stop then
						if giveUp then
							startWarn()
						elseif down or target.character:GetAttribute("Ragdolled") == true then
							startMaul()
						elseif d < FIGHT_RANGE + 2 and tSpeed < 9 then
							setState("fight", "square up")
						else
							startChase()
						end
					end
				end
			end
		elseif state == "warn" then
			-- stops at the edge of what it will chase: stares after them (tail lashing; the male may roar), then home
			speed = damp(speed, 0, 3.5, dt)
			if speed > 0.5 then
				local dir = steerOff(facing)
				facing = turnSafe(dir, TURN_RUN * dt)
				moveFlat(dir, speed * dt)
			end
			if targetValid(target) and standing() then
				local want = flatOf(target.root.Position - position)
				facing = turnSafe(want, 2.5 * dt)
				-- (they've come back in: after them again - unless it gave them up as out of reach)
				local ign = me.ignore and me.ignore[target.player] and now < me.ignore[target.player]
				if pr and not ign and outsideBy(pr, target.root.Position) < 0 and stateTime > 0.6 then
					raiseAlarm(target, false)
				end
			end
			actionLeft -= dt
			if sexName == "male" and not me.roared and stateTime > 0.9 and speed < 3 and clips.Roar then
				me.roared = true
				if rng:NextNumber() < 0.5 then
					action = "roar"
					actionLeft = math.max(actionLeft, clips.Roar.length + 0.4)
					playClip("Roar", 1, 0.3, 0)
					snd.roar()
				end
			end
			if sexName == "female" and not me.roared and stateTime > 0.9 and speed < 3 then
				me.roared = true
				if rng:NextNumber() < 0.35 then
					action = "roar"
					actionLeft = math.max(actionLeft, 2.9)
					snd.call()
				end
			end
			if actionLeft <= 0 then
				startReturn(true)
			end
		end

		-- ============================================================================================
		-- the posture and the clip
		-- ============================================================================================
		-- (a big pride: only MAX_CLOSE lions at someone at once - first come; the others circle and step in when there's
		-- room)
		do
			local closeNow = (state == "fight" or state == "maul" or state == "attack") and target and pr
			if closeNow then
				pr.close = pr.close or {}
				local key = target.player
				local list = pr.close[key]
				if not list then
					list = {}
					pr.close[key] = list
				end
				for i = #list, 1, -1 do
					local o = list[i]
					if o ~= me and (not o.model.Parent or o.closeKey ~= key or not (o.state == "fight" or o.state == "maul" or o.state == "attack")) then
						table.remove(list, i)
					end
				end
				if #list == 0 then
					list.base = nil
				end
				local inList = table.find(list, me) ~= nil
				if not inList and #list < MAX_CLOSE then
					table.insert(list, me)
					inList = true
				end
				if me.ringer ~= (not inList) then
					me.slotDir = nil
				end
				me.ringer = not inList
				me.closeKey = key
			else
				if me.closeKey and pr and pr.close and pr.close[me.closeKey] then
					local list = pr.close[me.closeKey]
					local i = table.find(list, me)
					if i then
						table.remove(list, i)
					end
					if #list == 0 then
						list.base = nil
					end
				end
				me.ringer = false
				me.closeKey = nil
			end
		end
		-- (did the state move it this frame? - before any nudge to keep apart)
		local movedByState = (position - posAtStart).Magnitude > 1e-4
		-- the bite on the run / the lunge, and the bites into someone down: their timing, and whether the jaws found them
		if biteT then
			biteT += dt
			if not biteHit and biteT >= 0.15 and biteT <= 0.36 and target and targetValid(target) then
				local jaw = allBones.Jaw_M
				if jaw and closestPartDistance(jaw.TransformedWorldCFrame.Position, target.character) < RUNBITE_RADIUS then
					biteHit = true
					sendHit(target.character:GetAttribute("Ragdolled") == true and "maul" or "bite")
				end
			end
			if biteT >= RUNBITE_TIME then
				biteT = nil
				me.biteReady = now + (biteHit and 1.0 or 0.45)
			end
		end
		if mauT then
			mauT += dt
			if not maulHit and mauT >= 0.24 and mauT <= 0.44 and target and targetValid(target) then
				local jaw = allBones.Jaw_M
				if jaw and closestPartDistance(jaw.TransformedWorldCFrame.Position, target.character) < MAUL_RADIUS then
					maulHit = true
					sendHit("maul")
				end
			end
			if mauT >= MAUL_TIME then
				mauT = nil
			end
		end
		-- never inside another lion: bodies (nose to rump) kept apart - each gives way half (lying ones are left be)
		if standing() then
			local homely = (state == "rest" or state == "return") and flatDist(position, home) < 14
			local myA, myB = position + facing * BODY_FRONT, position - facing * BODY_BACK
			for _, o in ipairs(lions) do
				if o ~= me and o.model.Parent and o.pos and o.facing then
					local oA, oB = o.pos + o.facing * BODY_FRONT, o.pos - o.facing * BODY_BACK
					local c1, c2 = closestOnSegments(Vector3.new(myA.X, 0, myA.Z), Vector3.new(myB.X, 0, myB.Z), Vector3.new(oA.X, 0, oA.Z), Vector3.new(oB.X, 0, oB.Z))
					local gap = (c1 - c2).Magnitude
					local need = (homely and (o.state == "rest" or o.state == "return")) and HOME_GAP or BODY_GAP
					if gap < need then
						local dir = gap > 1e-3 and (c1 - c2) / gap or facing:Cross(Vector3.yAxis)
						moveFlat(dir, math.min(need - gap, 8 * dt))
					end
				end
			end
		end
		me.upright = standing()
		-- (no step taken this frame but still going - a state just changed mid-stride: it carries on and slows, never
		-- stopping dead in one frame)
		if standing() and (state ~= "attack" or stateTime < 1e-6) and speed > 3 and not movedByState then
			speed = damp(speed, 0, 4, dt)
			moveFlat(facing, speed * dt)
			moving = true
		end
		-- (it only lies down where it rests; anything else, it's up)
		if state == "watch" then
			postureGoal = me.watchPosture or "stand"
		elseif state == "threat" then
			postureGoal = me.threatPosture or "stand"
		elseif state ~= "rest" then
			postureGoal = "stand"
		end
		updatePosture()
		me.gaitPrev, me.gaitNow = me.gaitNow, position -- (where it was last frame: the gait goes by how it really moves)
		local special = (state == "attack" and curAttack and anim.name == curAttack.clip) or (anim.name == "Roar" and anim.t < clips.Roar.length - 0.25)
		if standing() and not special then
			if not moving then
				speed = damp(speed, 0, 6, dt)
			end
			-- (going backwards - pulled along, stepping back while turned to someone: 2026-12-03, user video "the lion moon
			-- walk") the walk played backwards at the pace it really goes, never a forward stride sliding the other way
			local back = 0
			if me.gaitPrev and dt > 0 then
				local mv = Vector3.new(me.gaitNow.X - me.gaitPrev.X, 0, me.gaitNow.Z - me.gaitPrev.Z)
				if mv.Magnitude < 3 then
					back = -mv:Dot(facing) / dt
				end
			end
			-- (in a chase it goes straight into the gallop - no walk or trot on the way up to speed)
			if back > 0.8 then
				playClip("Walk", -math.clamp(back / S.walkGround, 0.45, 1.6), 0.25)
			elseif speed > 24 or (anim.name == "Sprint" and speed > 19) or (state == "chase" and speed > 2) then
				playClip("Sprint", math.clamp(speed / S.sprintGround, 0.75, 2.6), 0.25)
			elseif speed > 5.5 or (anim.name == "Run" and speed > 4.6) then
				playClip("Run", math.clamp(speed / S.runGround, 0.55, 1.7), 0.3)
			elseif speed > 0.45 or (anim.name == "Walk" and speed > 0.25) then
				playClip("Walk", math.clamp(speed / S.walkGround, 0.45, 1.6), 0.3)
			else
				playClip("Idle", 1, 0.35)
			end
		elseif not standing() then
			speed = damp(speed, 0, 8, dt)
		end

		-- ============================================================================================
		-- the body
		-- ============================================================================================
		if not me.tiltAt or (me.tiltAt - position).Magnitude > 0.05 or me.tiltFacing:Dot(facing) < 0.9995 then
			me.tiltAt, me.tiltFacing = position, facing
			local fwd = flatOf(facing)
			local side = fwd:Cross(Vector3.yAxis)
			local gf = groundAt(position.X + fwd.X * 3.5, position.Z + fwd.Z * 3.5, position.Y)
			local gb = groundAt(position.X - fwd.X * 3.5, position.Z - fwd.Z * 3.5, position.Y)
			local gl = groundAt(position.X + side.X * 1.5, position.Z + side.Z * 1.5, position.Y)
			local gr = groundAt(position.X - side.X * 1.5, position.Z - side.Z * 1.5, position.Y)
			local up = Vector3.yAxis
			if gf and gb and gl and gr then
				local a = Vector3.new(fwd.X * 7, gf - gb, fwd.Z * 7)
				local b = Vector3.new(side.X * 3, gl - gr, side.Z * 3)
				local n = b:Cross(a)
				if n.Y < 0 then
					n = -n
				end
				if n.Magnitude > 0.01 then
					up = n.Unit
				end
			end
			-- (a steep slope: it leans with it, but no more than ~20 degrees)
			if up.Y < math.cos(0.35) then
				local h = Vector3.new(up.X, 0, up.Z)
				if h.Magnitude > 1e-3 then
					up = h.Unit * math.sin(0.35) + Vector3.yAxis * math.cos(0.35)
				end
			end
			me.tiltUp = up
		end
		groundUp = groundUp:Lerp(me.tiltUp or Vector3.yAxis, 1 - math.exp(-6 * dt))
		local up = groundUp.Unit
		local fwd = (facing - up * facing:Dot(up)).Unit
		position += Space.step(model, position, facing, dt) -- (not inside another animal - 2026-11-29: they walked into each other)
		-- (2026-12-03) never in anything built: a turn / push into a wall undone, head or horns in one - backs off (BuildCover)
		position, facing = require(game:GetService("ReplicatedStorage"):WaitForChild("BuildCover")).keep(model, position, facing, dt)
		fwd = (facing - up * facing:Dot(up)).Unit
		local frame = CFrame.fromMatrix(position, fwd:Cross(up), up, -fwd)
		-- (the height eases over bumps; along the ground it's exactly where it is - a sprinting lion mustn't trail)
		renderPos = Vector3.new(position.X, damp(renderPos.Y, position.Y, 16, dt), position.Z)
		renderRot = renderRot:Lerp(frame.Rotation, 1 - math.exp(-(speed > 15 and 14 or 9) * dt))
		local rootCF = (CFrame.new(renderPos) * renderRot) + Vector3.yAxis * GroundContact.offset(model)
		local last = me.lastRootCF
		if not last or (last.Position - rootCF.Position).Magnitude > 1e-4 or last.LookVector:Dot(rootCF.LookVector) < 0.999999 or last.UpVector:Dot(rootCF.UpVector) < 0.999999 then
			me.lastRootCF = rootCF
			local cfs = table.create(#parts)
			for i = 1, #parts do
				cfs[i] = rootCF * offsets[i]
			end
			workspace:BulkMoveTo(parts, cfs, Enum.BulkMoveMode.FireCFrameChanged)
		end
		-- (solid in a fight too - 2026-12-03, user: "he can go through me"; it keeps PLAYER_GAP off people itself; not while
		-- it's over someone down, biting)
		local solidNow = standing() and state ~= "maul"
		if body.CanCollide ~= solidNow then
			body.CanCollide = solidNow
		end
		me.pos = position
		me.facing = facing
		me.state = state

		-- ============================================================================================
		-- the pose: the clip, then the slow moves on top
		-- ============================================================================================
		-- the layers: each moves on at its own rate; the top one fades in, the ones below share what's left (in
		-- proportion), and drop off once they're gone
		for _, l in ipairs(layers) do
			if l.speedGoal then
				l.speed = damp(l.speed, l.speedGoal, 22, dt)
				if math.abs(l.speed - l.speedGoal) < 0.02 then
					l.speed, l.speedGoal = l.speedGoal, nil
				end
			end
			l.t += dt * l.speed
		end
		anim.fade = math.min(1, anim.fade + dt / anim.fadeTime)
		anim.w = smooth(anim.fade)
		local below = 0
		for i = 1, #layers - 1 do
			below += layers[i].w
		end
		for i = 1, #layers - 1 do
			layers[i].w = below > 1e-6 and layers[i].w / below * (1 - anim.w) or 0
		end
		for i = #layers - 1, 1, -1 do
			if layers[i].w < 0.002 then
				table.remove(layers, i)
			end
		end
		local pose = {}
		local acc = 0
		for i, l in ipairs(layers) do
			if l.w > 0 or i == 1 then
				acc += l.w
				local rootAdj = nil
				if rig.Root_M and (l.shift or l.extract) then
					local z = l.shift or 0
					-- (the lunge's forward travel went into the position: taken off this layer's root)
					if l.extract then
						z += l.extract - rootBack(clips[l.name], l.t)
					end
					rootAdj = CFrame.new(rig.Root_M.fwd * z)
				end
				sampleClip(clips[l.name], l.t, pose, (i == 1 or acc <= 1e-6) and 1 or l.w / acc, nil, rootAdj)
			end
		end
		-- stepping round on the spot: the walk on the legs, as fast as it's turning
		do
			local shown = flatOf(renderRot.LookVector)
			local turn = legLayer.lastFacing and math.abs(signedAngle(legLayer.lastFacing, shown)) / math.max(dt, 1e-3) or 0
			legLayer.lastFacing = shown
			-- (the turn smoothed, and it takes a clear turn to start stepping but only a slight one to keep on: a turn
			-- that comes and goes frame to frame - creeping round a mate - doesn't start and stop the legs)
			legLayer.turnS = damp(legLayer.turnS or 0, turn, 6, dt)
			local still = standing() and not GAITS[anim.name] and anim.name ~= "Attack" and anim.name ~= "Swipe" and anim.name ~= "Roar"
			local stepping = still and legLayer.turnS > (legLayer.k > 0 and 0.08 or 0.2)
			-- (a walk still showing underneath: the stepping keeps in step with it - one stride on the legs, not two)
			local walkL = nil
			for i = #layers, 1, -1 do
				if layers[i].name == "Walk" and layers[i].w > 0.02 then
					walkL = layers[i]
					break
				end
			end
			if walkL then
				legLayer.t, legLayer.rate = walkL.t, walkL.speed
			end
			-- (the legs ease into the stepping and out of it - 0.4 s in, 0.5 s out)
			legLayer.k = math.clamp(legLayer.k + (stepping and 2.5 or -2) * dt, 0, 1)
			legLayer.w = smooth(legLayer.k)
			if legLayer.w > 0.01 then
				if not walkL then
					legLayer.rate = damp(legLayer.rate or 0.5, math.clamp(legLayer.turnS * 1.2, 0.5, 1.15), 3, dt)
					legLayer.t += dt * legLayer.rate
				end
				sampleClip(clips.Walk, legLayer.t, pose, legLayer.w, LEGS)
			end
		end
		-- (turned about the bone's resting axes - in front of the clip's own turn, as everything was measured)
		local function add(name, cf)
			if allBones[name] then
				pose[name] = cf * (pose[name] or CFrame.new())
			end
		end
		local function rot(name, axis, angle)
			local r = rig[name]
			if r and math.abs(angle) > 1e-4 then
				add(name, CFrame.fromAxisAngle(r[axis], angle))
			end
		end

		-- the moods: agitated (after someone: ears back, tail lashing, snarling), asleep
		local agitated = state == "alert" or state == "chase" or state == "attack" or state == "fight" or state == "maul" or state == "warn" or state == "watch" or state == "threat"
		agitW = damp(agitW, agitated and 1 or 0, agitated and 4 or 0.8, dt)
		local asleep = posture == "side" and not trans and state == "rest"
		local held = trans == nil and posture ~= "stand"

		-- where it looks: at someone it has noticed (or is after); otherwise about, now and then
		local lookAt = nil
		if target and target.root and (state == "alert" or state == "warn" or state == "fight" or state == "maul" or state == "watch" or state == "threat") then
			lookAt = target.root.Position
		elseif noticed and noticed.root and noticed.root.Parent and (noticed.aware or 0) >= 0.12 and not asleep then
			lookAt = noticed.root.Position
		end
		if lookAt then
			local rel = renderRot:Inverse() * (lookAt - renderPos)
			lookYawGoal = math.clamp(math.atan2(-rel.X, -rel.Z), -1.2, 1.2)
			lookPitchGoal = math.clamp(math.atan2(rel.Y - BODY_UP * 1.2, Vector2.new(rel.X, rel.Z).Magnitude), -0.4, 0.3)
			lookWGoal = 1
		else
			lookNext -= dt
			if lookNext <= 0 then
				lookNext = rng:NextNumber(2.5, 7)
				if rng:NextNumber() < 0.35 then
					lookYawGoal, lookPitchGoal = 0, 0
				else
					lookYawGoal = rng:NextNumber(-0.9, 0.9)
					lookPitchGoal = rng:NextNumber(-0.12, 0.12)
				end
			end
			lookWGoal = (state == "chase" or state == "attack" or asleep or GAITS[anim.name] and speed > 6) and 0 or (state == "patrol" and 0.5 or 1)
		end
		lookW += math.clamp(lookWGoal - lookW, -1.2 * dt, 1.2 * dt)
		lookYaw += math.clamp(damp(lookYaw, lookYawGoal, 3, dt) - lookYaw, -1.6 * dt, 1.6 * dt)
		lookPitch += math.clamp(damp(lookPitch, lookPitchGoal, 3, dt) - lookPitch, -1.2 * dt, 1.2 * dt)

		-- sniffing the ground on patrol
		headDownGoal = (state == "patrol" and action == "sniff") and 1 or ((state == "threat" and (action == "approach" or action == "hold")) and 0.4 or 0)
		headDown = damp(headDown, headDownGoal, 2.2, dt)

		-- the yawn (awake and resting: now and then; asleep on its side it lifts its head first)
		yawnT += dt
		if state == "rest" and trans == nil and not asleep and now > yawnNext and groomLeft <= 0 then
			yawnNext = now + rng:NextNumber(45, 140)
			yawnT = 0
		end
		local yawnCurve = 0
		if yawnT < 0.8 then
			yawnCurve = smooth(yawnT / 0.8)
		elseif yawnT < 2.0 then
			yawnCurve = 1
		elseif yawnT < 3.0 then
			yawnCurve = 1 - smooth((yawnT - 2.0) / 1.0)
		end
		-- grooming: lying up (sphinx), it licks a front paw now and then
		if state == "rest" and held and posture == "sphinx" and groomLeft <= 0 and now > groomNext and yawnT > 3 and not noticed then
			groomNext = now + rng:NextNumber(40, 120)
			groomLeft = rng:NextNumber(4, 8)
		end
		if groomLeft > 0 then
			groomLeft -= dt
			if not (held and posture == "sphinx" and state == "rest") or noticed then
				groomLeft = 0
			end
		end
		groomW, groomV = spring(groomW, groomV, groomLeft > 0 and 1 or 0, 14, 1.4, dt)
		-- asleep on its side: now and then it lifts its head a while, then lays it down again
		if asleep and liftLeft <= 0 and now > liftNext then
			liftNext = now + rng:NextNumber(50, 150)
			liftLeft = rng:NextNumber(3, 6)
		end
		if liftLeft > 0 then
			liftLeft -= dt
			if not (held and posture == "side") then
				liftLeft = 0
			end
		end
		-- (someone heard while it sleeps: the head comes up)
		local liftGoal = (liftLeft > 0 or (posture == "side" and noticed ~= nil)) and 1 or 0
		liftW, liftV = spring(liftW, liftV, liftGoal, 12, 1.5, dt)
		-- the mouth: the yawn, the attack's snap comes with the clip; snarling while it's after someone; panting in the
		-- heat or after a chase
		local snarl = (state == "alert" or state == "fight" or state == "maul" or state == "warn" or (state == "threat" and action ~= "notice" and me.thr ~= nil and me.thr.displayer)) and 1 or 0
		snarlW, snarlV = spring(snarlW, snarlV, snarl, 20, 2.5, dt)
		local pant = (now < pantUntil or (midday() and not asleep and state == "rest")) and 1 or 0
		local mouthGoal = math.max(yawnCurve, snd.callCurve(dt) * 0.85, snarl * 0.3, pant * 0.18, groomW * (0.1 + 0.08 * math.sin(clock * 14)))
		mouthW, mouthV = spring(mouthW, mouthV, mouthGoal, 40, mouthGoal > mouthW and 2.4 or 1.6, dt)
		yawnHeadW, yawnHeadV = spring(yawnHeadW, yawnHeadV, yawnCurve, 25, 1.6, dt)

		-- breathing on the held poses (slow and deep asleep; quick when panting)
		if held then
			local rate = asleep and 1.3 or 1.8
			local amp = asleep and 0.018 or 0.012
			if pant > 0 then
				rate, amp = 11, 0.01
			end
			me.breath = ((me.breath or 0) + dt * rate) % (math.pi * 2)
			rot("Chest_M", "side", math.sin(me.breath) * amp)
			rot("Spine1_M", "side", math.sin(me.breath) * amp * 0.5)
		end
		-- (on its side: flat on the ground - eased in once it has rolled over, out as it gets up)
		me.sideFlatW = damp(me.sideFlatW or 0, (posture == "side" and not trans) and 1 or 0, 2.5, dt)
		if me.sideFlatW > 0.001 then
			local f = SIDE_FLAT[sexName] or SIDE_FLAT.female
			add("Root_M", CFrame.fromAxisAngle(f.rootAxis.Unit, f.roll * me.sideFlatW))
			add("Neck_M", CFrame.fromAxisAngle(f.neckAxis.Unit, f.lift * me.sideFlatW))
		end

		-- the bite (on the run / the dash-in): the head shoots forward, the jaws gape and snap shut
		local bReach, bGape = 0, 0
		if biteT then
			local t = biteT
			bReach = t < 0.24 and smooth(t / 0.24) or 1 - smooth((t - 0.24) / (RUNBITE_TIME - 0.24))
			bGape = t < 0.14 and smooth(t / 0.14) or (t < 0.26 and 1 - smooth((t - 0.14) / 0.12) or 0)
		end
		-- a bite into someone down: the head goes down onto them, the jaws close, it shakes
		local mReach, mGape, mShake = 0, 0, 0
		if mauT then
			local t = mauT
			mReach = t < 0.28 and smooth(t / 0.28) or (t < 0.62 and 1 or 1 - smooth((t - 0.62) / (MAUL_TIME - 0.62)))
			mGape = t < 0.19 and smooth(t / 0.19) or (t < 0.31 and 1 - smooth((t - 0.19) / 0.12) or 0)
			mShake = (t > 0.3 and t < 0.62) and math.sin((t - 0.3) * 40) * math.sin(math.pi * (t - 0.3) / 0.32) or 0
		end
		if rig.Root_M and (bReach > 0.001 or mReach > 0.001) then
			add("Root_M", CFrame.new(rig.Root_M.fwd * -(0.6 * bReach + 0.3 * mReach) + rig.Root_M.up * -(0.3 * mReach)))
		end
		-- the head: looking about, the yawn, sniffing, licking the paw, lifting it in its sleep, low when snarling
		local yaw, pitch = lookYaw * lookW, lookPitch * lookW
		pitch -= 0.6 * bReach + 0.85 * mReach
		yaw += mShake * 0.22
		pitch += yawnHeadW * 0.35 - headDown * 0.6 - snarlW * 0.12 + (me.callW or 0) * 0.3
		pitch -= groomW * 0.3
		yaw -= groomW * 0.25
		rot("Neck_M", "side", pitch * 0.6)
		rot("Head_M", "side", pitch * 0.4 - groomW * (0.15 + 0.05 * math.sin(clock * 7)) + 0.52 * bReach + 0.19 * mReach)
		rot("Neck_M", "up", yaw * 0.6 + liftW * HEAD_LIFT)
		rot("Head_M", "up", yaw * 0.4)
		rot("Jaw_M", "side", math.max(mouthW, bGape * 1.15, mGape * 1.05) * YAWN_JAW)
		-- the paw it licks
		if groomW > 0.001 then
			rot("Shoulder_R", "side", S.groom[1] * groomW)
			rot("Elbow_R", "side", S.groom[2] * groomW)
			rot("Wrist_R", "side", S.groom[3] * groomW)
		end
		-- the tail: a slow sway standing about, a flick now and then, lashing when it's worked up; lying, just the tip
		tailNext -= dt
		if tailNext <= 0 then
			tailNext = rng:NextNumber(3, 9)
			tailFlick = 1
		end
		tailFlick = math.max(0, tailFlick - dt * 1.4)
		local flick = math.sin(clock * 8) * math.sin(math.pi * (1 - tailFlick)) * 0.35
		local lash = math.sin(clock * 7.5) * 0.45 * agitW
		local sway = math.sin(clock * 1.1) * 0.12 * (1 - agitW) * (posture == "stand" and 1 or 0.3)
		-- (marking on patrol: the tail goes up)
		tailUpW, tailUpV = spring(tailUpW, tailUpV, (state == "patrol" and action == "mark") and 1 or 0, 16, 2, dt)
		if tailUpW > 0.001 then
			rot("Tail0_M", "side", -0.5 * tailUpW)
			rot("Tail1_M", "side", -0.45 * tailUpW)
		end
		if posture == "stand" and not trans then
			rot("Tail1_M", "up", sway * 0.6 + lash * 0.5)
			rot("Tail2_M", "up", sway + lash * 0.8 + flick * 0.3)
			rot("Tail3_M", "up", sway + lash + flick * 0.6)
			rot("Tail4_M", "up", flick)
		else
			rot("Tail4_M", "up", flick * 0.8 + lash * 0.3)
			rot("Tail5_M", "up", flick + lash * 0.4)
		end
		-- the ears: a flick now and then; laid back when it's worked up
		for i, ear in ipairs(S.ears) do
			if (earFlick[i] or 0) <= 0 and rng:NextNumber() < dt * 0.15 then
				earFlick[i] = 1
			end
			earFlick[i] = math.max(0, (earFlick[i] or 0) - dt * 3)
			earVal[i] = damp(earVal[i] or 0, math.sin((earFlick[i] or 0) * math.pi) * 0.4 + agitW * 0.5, 18, dt)
			rot(ear, "side", earVal[i])
		end
		for name, bone in pairs(allBones) do
			bone.Transform = pose[name] or CFrame.new()
		end

		snd.update(dt)
		local doing = state .. ":" .. action .. ":" .. posture .. (trans and ">" or "")
		if me.doing ~= doing then
			me.doing = doing
			model:SetAttribute("Doing", doing)
		end
	end

	-- the start: already resting where it was put (lying up, or asleep on its side at night)
	posture = night() and "side" or (rng:NextNumber() < 0.6 and "sphinx" or "side")
	postureGoal = posture
	playClip(HOLD[posture], 0, 0.01, 0)
	anim.fade = 1
	startRest()
	restPosture = posture
	restLeft = rng:NextNumber(20, 80)
	postureGoal = posture
	return update, body, function()
		me.stopped = true -- (its followers let it go - 2026-11-29)
		local i = table.find(lions, me)
		if i then
			table.remove(lions, i)
		end
		prideDirty = true
	end
end

-- ============================================================================================
-- every lion from one loop: every frame within LOD_NEAR studs of the camera, every 2nd frame within LOD_MID, every
-- 4th within LOD_FAR; further away it waits where it is
-- ============================================================================================
local LOD_NEAR, LOD_MID, LOD_FAR = 120, 260, 450
local running = {}

local function tryStart(m)
	if running[m] or not m:IsA("Model") then
		return
	end
	-- (its own start: put back while still starting, the newer start owns it - two ran for one animal, 2026-11-29)
	local token = { starting = true }
	running[m] = token
	task.spawn(function()
		local ok, update, root, stop = pcall(startLion, m)
		if not ok then
			warn("LionBrain: " .. m:GetFullName() .. ": " .. tostring(update))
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

local function stopLion(m)
	local c = running[m]
	running[m] = nil
	if c and c.stop then
		c.stop()
	end
end

for _, m in ipairs(CollectionService:GetTagged("Lion")) do
	tryStart(m)
end
CollectionService:GetInstanceAddedSignal("Lion"):Connect(tryStart)
CollectionService:GetInstanceRemovedSignal("Lion"):Connect(stopLion)
-- (UPDATE 140: this screen takes the lions over - each starts again from where it is now, AnimalSync)
AnimalSync.onGain("Lion", function()
	for m in pairs(running) do
		stopLion(m)
		AnimalSync.cleanLocal(m)
	end
	for _, m in ipairs(CollectionService:GetTagged("Lion")) do
		tryStart(m)
	end
end)

-- (an animal whose body streamed out stops; when it streams back in - or comes in late - it starts again)
local rescanAt = 2
local frame = 0
RunService.PreRender:Connect(function(dt)
	frame += 1
	rescanAt -= dt
	if rescanAt <= 0 then
		rescanAt = 2
		for _, m in ipairs(CollectionService:GetTagged("Lion")) do
			if not running[m] and m:FindFirstChildWhichIsA("MeshPart") then
				tryStart(m)
			end
		end
	end
	now += math.min(dt, 0.35)
	refreshIgnore(dt)
	if prideDirty then
		rebuildPrides()
	end
	local camera = workspace.CurrentCamera
	local camPos = camera and camera.CFrame.Position or Vector3.zero
	-- (UPDATE 140: only on the screen that runs this species - AnimalSync; the LOD by the nearest player too, not just
	-- this camera: it runs them for everyone)
	local syncOwned = AnimalSync.owns("Lion")
	for m, c in pairs(running) do
		if c.update then
			if not m.Parent or not c.root.Parent then
				stopLion(m)
			elseif syncOwned then
				local d = AnimalSync.near(c.root.Position, camPos)
				local every = d < LOD_NEAR and 1 or (d < LOD_MID and 2 or (d < LOD_FAR and 4 or 0))
				c.acc += dt
				if every == 0 then
					c.acc = 0
				elseif (frame + c.stagger) % every == 0 then
					local ok, err = pcall(c.update, c.acc)
					c.acc = 0
					if not ok then
						warn("LionBrain: " .. m:GetFullName() .. ": " .. tostring(err))
						stopLion(m)
					end
				end
			end
		end
	end
end)
