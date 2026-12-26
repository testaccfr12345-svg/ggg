-- WolfBrain: ONE client script that runs every wolf in the game (CollectionService tag "Wolf").
-- Put it in StarterPlayer > StarterPlayerScripts as a LocalScript. Each wolf model (SKM_Wolf_Legacy_Rig - the alpha -
-- or SKM_Wolf_Rig - a pack wolf) needs its WolfClips folder (baked clips); the server side is WolfServer (damage,
-- ragdoll, the Hit event for weapons). (Built from TigerBrain: the same movement, senses, fight and body system.)
--
-- How the wolves live (from wolf research and footage):
--  * a pack: wolves put near each other (within PRIDE_LINK studs) are one pack, led by its alpha (the big wolf; model
--    attribute "Alpha" = true / false changes who is). Where they are put is their home, and their territory is a
--    TERRITORY x TERRITORY square round the pack (model attribute "Territory" changes the size).
--  * by day the alpha takes the pack round its territory - long rounds, spot after spot - and the others come along in
--    single file behind it; at the spots they stop, sniff about, sit or stand looking out, then go on. Between rounds
--    they rest together (lying on the belly, head up, or curled flat on the side).
--  * at night they sleep at home, flat on their sides, side by side. Now and then the alpha gets up and howls and the
--    pack joins in one after another - a chorus - then they lie down again.
--  * wary of people (wolves avoid them; running is what sets them off, standing up to them makes them back off):
--    someone noticed inside the territory gets a stare, then the pack rings them - spread out evenly round them 11-17
--    studs off, slowly going round, heads on them, growling - and tests them: now and then one dashes in from behind or
--    the side, snaps and is away again. The pack's nerve against that person grows the longer they hold off (faster with
--    more wolves, at night, if they're hurt or turn their back on the pack); at full nerve two close in on opposite
--    sides - the one they face holds back snarling while the one behind darts in to bite - and after a bite they back
--    out to the ring again. Running away sets off the chase at once (faster than a sprinting player; bites on the run);
--    stop and stand and they ring you again. Walking at a wolf makes it give ground (the pack less sure); someone with
--    company, or who keeps standing up to them, they give up on and leave be. A lone wolf won't take on someone standing
--    their ground. Bites only hurt - wolves never knock anyone down. Past the edge of the territory each wolf keeps after
--    them its own 40-90 studs more, then stops, stares and goes home.
--  * hit one (weapons fire model.Hit on the server): it bolts off, then looks back - the pack's nerve is knocked; hit
--    them enough and they leave.
-- (keeps its drawn body on the ground once it keeps still: asleep, lying, sitting, standing - AnimalGroundContact)
local GroundContact = require(game:GetService("ReplicatedStorage"):WaitForChild("AnimalGroundContact"))
-- (keeps out of every other animal's body, of any kind - AnimalSpace, 2026-11-29)
local Space = require(game:GetService("ReplicatedStorage"):WaitForChild("AnimalSpace"))
-- (shot from far away: the group runs off and settles somewhere new - AnimalRelocate)
local Relocate = require(game:GetService("ReplicatedStorage"):WaitForChild("AnimalRelocate"))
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
-- the territory: a square this many studs across, centred on the pack (model attribute "Territory" overrides)
local TERRITORY = 300
-- wolves put within this of each other are one pack
local PRIDE_LINK = 40
-- eyesight (studs), each wolf somewhere in this range: someone out in the open it makes out this far off (partly hidden
-- by trees, bushes, leaves - far less: the range goes with how much of them it can see); less for someone crouching /
-- keeping still / behind it / at night, more for a while after a hunt
local SIGHT_MIN, SIGHT_MAX = 70, 80
local CROUCH_SPEED = 9
local CROUCH_SIGHT = 0.5
local STILL_SIGHT = 0.8
local REAR_SIGHT = 0.75
local NIGHT_SIGHT = 0.85
local WARY_SIGHT = 1.25
-- it hears someone running this close, walking, sneaking - through walls and leaves too, but hearing only makes it
-- turn and listen (asleep: lift its head and look): it only knows where they are once it sees them (or right on it,
-- HEAR_KNOW)
local HEAR_RUN, HEAR_WALK, HEAR_CROUCH = 45, 24, 6
local HEAR_KNOW = 8
-- the hunt: it keeps after them until they're this far past the edge (each wolf picks a number in between)
local CHASE_PAST_MIN, CHASE_PAST_MAX = 40, 90
local CHASE_TIME = 75
-- someone who hit a wolf with a weapon is chased this much further past the edge
local HIT_EXTRA = 40
-- walking about (studs/s): an easy walk, the travelling pace on a round, home
local WALK_SPEED = 3.2
local PATROL_SPEED = 4.2
local HOME_SPEED = 4.2
-- back home after a hunt: an easy run (the last RETURN_WALK studs at a walk)
local RETURN_RUN_SPEED = 12
local RETURN_WALK = 12
-- pack mates stop chasing at least this far apart (each picks its own distance past the edge)
local CHASE_PAST_SPREAD = 10
-- at their resting spots mates may come this close (they lie side by side)
local HOME_GAP = 1.2
-- turning (radians per second)
local TURN_WALK, TURN_RUN = 2.0, 5.5
-- the fight: the bite on the run (reach from its middle, the jaws must be this close to them, how long it takes);
-- close up (someone not running) it stands FIGHT_DIST off on its own side of them and darts in to bite every
-- FIGHT_COOL_MIN-MAX s; someone down it bites from MAUL_DIST off every MAUL_COOL_MIN-MAX s
local RUNBITE_REACH = 5
local RUNBITE_RADIUS = 2.2
local RUNBITE_TIME = 0.4
local FIGHT_RANGE = 7
local FIGHT_DIST = 4.6
local MAUL_DIST = 3.6
local SLOT_GAP = 2.0
-- surrounding them: at most MAX_CLOSE wolves at someone at once (on opposite sides); any more circle them RING_DIST off,
-- spread out round them, snarling, and step in when there's room
local MAX_CLOSE = 2
local RING_DIST = 9
-- the whole pack hunts (at most MAX_CHASERS after one person); the rest watch and join if they come within WATCH_JOIN
local MAX_CHASERS = 10
local WATCH_JOIN = 18
-- on its rounds the alpha takes the pack along: at most this many come, in single file behind it
local MAX_FOLLOWERS = 10
-- by day: between rounds the pack rests DAY_REST_MIN-MAX seconds; a round is this many spots
local DAY_REST_MIN, DAY_REST_MAX = 25, 60
local PATROL_POINTS_MIN, PATROL_POINTS_MAX = 3, 5
-- by day it travels its territory: long rounds of LOOP_POINTS_MIN-MAX spots one after another round it (most out toward
-- the edge); mornings (MORNING_START-MORNING_END) and late afternoons (EVENING_START to night) it only stops
-- ACTIVE_PAUSE_MIN-MAX s between rounds, at midday it rests DAY_REST_MIN-MAX s
local MORNING_START, MORNING_END, EVENING_START = 5.5, 10, 16.5
local LOOP_POINTS_MIN, LOOP_POINTS_MAX = 4, 7
local ACTIVE_PAUSE_MIN, ACTIVE_PAUSE_MAX = 6, 14
local FIGHT_COOL_MIN, FIGHT_COOL_MAX = 1.3, 2.3
local MAUL_COOL_MIN, MAUL_COOL_MAX = 1.2, 1.8
local MAUL_TIME = 0.8
local MAUL_RADIUS = 3.0
-- its body for keeping apart from the others: from its head (this far ahead of its middle) to its rump (this far
-- behind), this wide
local BODY_FRONT, BODY_BACK, BODY_GAP = 3.1, 2.8, 1.3
-- someone too close (right on it, at its side, behind it): it whirls round to face them this fast (radians/s) and
-- backs off to strike from this fast (studs/s) - it never lets them stay behind it
local WHIRL_TURN = 10
local BACK_SPEED = 6
local TWIST_AFTER = 0.5
-- (leaps: the wolves have no leap clip - these are not used)
local LEAP_RISE_MIN, LEAP_RISE_MAX, LEAP_DROP_MAX = 2.2, 14, 16
local LEAP_FAR = 16
local LEAP_WAIT = 0.5
local LEAP_GRAVITY = 70
local LEAP_COOL_MIN, LEAP_COOL_MAX = 1.6, 2.8
local LEAP_LAUNCH_T, LEAP_SNAP_T = 0.62, 0.9
local LEAP_JAW_FWD, LEAP_JAW_UP = 3.3, 3.1
local LEAP_RADIUS = 3.5
local HOP_MAX = 4
local RUNUP_MIN, RUNUP = 5.5, 7.5
local HOP_DOWN = 6
-- (stalking: the wolves have no stalk clip - they go straight at them)
local STALK_SPEED = 4.5
local STALK_RUSH = 26
local SEEN_RANGE = 60
local SEEN_CONE = 0.82
local STALK_LOSE = 15
local POUNCE_FROM_MIN, POUNCE_FROM_MAX = 8, 15
-- after a hunt it stays watchful this long (no deep sleep, sharper eyes)
local WARY_TIME = 60
-- the body: the nose this far ahead of the middle, the chest this high (walls)
local NOSE = 3.2
local CHEST = 1.7
-- the ground it walks over: up at most MAX_RISE over a stride, down at most MAX_DROP; no water deeper than MAX_WADE
local MAX_RISE = 1.4
local MAX_DROP = 3
local MAX_WADE = 1.5

-- the wolf rigs (measured; the alpha's rig is the big Legacy one - the leader, the one that marks on the rounds, is
-- whichever is the alpha): the ground each gait clip covers per second at rate 1 (the sprint - the run with 1.35x the
-- stride); up close: the dash-in bite, and the Attack clip (the alpha: a crouch and a pounce that carries it ~4.5 studs
-- - played from the crouch, its forward travel moves the wolf; a pack wolf: a crouch and a snap where it stands); the
-- bones that do the damage
local SEX = {
	alpha = {
		walkGround = 2.3, runGround = 15.5, sprintGround = 21, chaseSpeed = 34,
		close = {
			{ clip = "Attack", start = 0.4, rate = 1.2, impact = 0.78, stop = 1.15, kind = "bite", rootMotion = true, hit = { "Jaw_M", "Head_M" }, radius = 2.4, reach = 7, minReach = 4.2, weight = 0.35 },
			{ lunge = true, kind = "bite", reach = 5.4, weight = 0.65 },
		},
		groom = { 1.0, -0.3, -0.5 },
		ears = { "Ear1_L", "Ear1_R" },
		roars = false,
	},
	wolf = {
		walkGround = 2.2, runGround = 12.5, sprintGround = 17, chaseSpeed = 32,
		close = {
			{ clip = "Attack", start = 0.35, rate = 1.25, impact = 0.68, stop = 1.0, kind = "bite", hit = { "Jaw_M", "JawEnd_M", "Head_M" }, radius = 2.4, reach = 3.8, weight = 0.3 },
			{ lunge = true, kind = "bite", reach = 5.4, weight = 0.7 },
		},
		groom = { 1.0, -0.3, -0.5 },
		ears = { "Ear_L", "Ear_R" },
		roars = false,
	},
}
-- the wolves' own: the chorus at night (the alpha starts one CHORUS_FIRST_MIN-MAX s after dark, then every
-- CHORUS_MIN-MAX s; the others join JOIN_MIN-MAX s after it, each howling 2-4 times, standing or sitting up), the howl
-- and the growl, how they circle their prey (radians/s), the gap in the single file, how keen the pack is to come along
-- on a round
local WOLF = {
	CHORUS_FIRST_MIN = 8, CHORUS_FIRST_MAX = 25,
	CHORUS_MIN = 150, CHORUS_MAX = 300,
	JOIN_MIN = 0.8, JOIN_MAX = 3.2,
	CIRCLE_RATE = 0.35,
	-- (sitting up to howl: the howl clip's neck and head go on the sitting pose this much - its body is tilted up already;
	-- measured, the muzzle then points ~60 degrees up like the standing howl - and its jaw fully)
	HOWL_SIT = { Neck_M = 0.62, Neck1_M = 0.62, Neck2_M = 0.62, Head_M = 0.62, Jaw_M = 1, JawEnd_M = 1 },
	FILE_GAP = 6.5,
	-- the instincts (see the header): the pack's nerve against someone at the start (day / night), how fast it grows a
	-- second with two wolves at them - BOLD_FIRM while they keep an eye on the wolves (one of them in front of them),
	-- BOLD_RATE with their back to them all (x1.5 with three or more; a lone wolf loses LONE_FADE a second); anyone else
	-- within COMPANY studs of them and the pack backs off. In at 1, back out to the ring under FIGHT_LEAVE; a bite from
	-- close in takes BITE_BACKOFF off it, a test bite adds RUSH_GAIN, a test they turn to face takes RUSH_FACED; walking at
	-- a wolf (ADVANCE studs/s or more) takes ADVANCE_FEAR, a hit HIT_FEAR; under 0 they give up and leave them be LEAVE_BE s;
	-- someone who comes straight back up to them after that (within 12 studs, up to 80 s after) - the pack stands its
	-- ground and goes for them, its nerve held at "going in" for COMMIT s
	BOLD_DAY = 0.25, BOLD_NIGHT = 0.45, BOLD_FIRM = 0.012, BOLD_RATE = 0.05, LONE_FADE = 0.01, COMPANY = 30, RUSH_FACED = 0.06,
	FIGHT_LEAVE = 0.7, BITE_BACKOFF = 0.35, RUSH_GAIN = 0.08, ADVANCE = 7, ADVANCE_FEAR = 0.07, HIT_FEAR = 0.25, LEAVE_BE = 40, COMMIT = 25,
	-- moving away faster than FLEE_SPEED sets off the chase (a crouch-walk away doesn't); chasing adds CHASE_BOLD a second;
	-- a runner who stands still STOOD s is ringed again
	FLEE_SPEED = 12, CHASE_BOLD = 0.12, STOOD = 1.2,
	-- the ring: RING_FAR studs off (RING_NEAR with the nerve up), going round at RING_TURN rad/s, walked to at RING_WALK
	-- near / RING_TROT far; giving ground at YIELD_SPEED; the whole encounter at most RING_TIME s
	RING_FAR = 17, RING_NEAR = 11, RING_TURN = 0.12, RING_WALK = 6, RING_TROT = 12, YIELD_SPEED = 11, RING_TIME = 90,
	-- the test rush: once the nerve is over RUSH_BOLD, one wolf every RUSH_GAP_MIN-MAX s, from behind or the side, at
	-- RUSH_SPEED, snapping from RUSH_SNAP studs
	-- (the first test RUSH_FIRST_MIN-MAX s after they ring them)
	RUSH_BOLD = 0.35, RUSH_GAP_MIN = 4, RUSH_GAP_MAX = 8, RUSH_SPEED = 20, RUSH_SNAP = 5, RUSH_FIRST_MIN = 5, RUSH_FIRST_MAX = 9,
	-- hit: it bolts FLEE_MIN-MAX s at FLEE_RUN
	FLEE_MIN = 3.5, FLEE_MAX = 6, FLEE_RUN = 22,
	JOIN = 1,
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
-- the wolf's travelling hours: the morning and the late afternoon
local function activeHours()
	local h = Lighting.ClockTime
	return (h >= MORNING_START and h < MORNING_END) or (h >= EVENING_START and h < 20)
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

-- ============================================================================================
-- SOUNDS (2026-11-20, made with ElevenLabs - files in "Sounds/Wolf"; ids are the uploaded Roblox audio,
-- "rbxassetid://0" = not uploaded yet: skipped). start / stop = the part of the file that is the sound (measured),
-- vol = loudness (vol * 0.5 is used, Roblox caps at 10). Each wolf has its own voice (the alpha deepest). The howl starts
-- as the Howl clip opens the jaw (0.5 s in) and fits the open mouth (~2.8 s).
-- ============================================================================================
local WOLF_SOUNDS = {
	howl = { { id = "rbxassetid://114895715651335", start = 0.25, stop = 3.05, vol = 4.2 }, { id = "rbxassetid://89520615053683", start = 0.45, stop = 3.25, vol = 3.6 }, { id = "rbxassetid://80792717063772", start = 0, stop = 2.7, vol = 0.6 } },
	growl = { { id = "rbxassetid://124052827692920", start = 0.1, stop = 2.8, vol = 1.8 }, { id = "rbxassetid://94622538253122", start = 0.25, stop = 2.8, vol = 1.9 } },
	snarl = { { id = "rbxassetid://77202974846922", start = 0, stop = 0.63, vol = 0.75 }, { id = "rbxassetid://129424792616546", start = 0, stop = 0.42, vol = 0.75 }, { id = "rbxassetid://91787141217415", start = 0, stop = 0.79, vol = 0.85 } },
	hurt = { { id = "rbxassetid://96498535405320", start = 0.09, stop = 0.62, vol = 0.7 }, { id = "rbxassetid://105712256067231", start = 0.06, stop = 0.38, vol = 0.75 } },
	bark = { { id = "rbxassetid://85816784218426", start = 0, stop = 0.9, vol = 0.7 }, { id = "rbxassetid://75600402277146", start = 0.2, stop = 0.92, vol = 0.65 } },
	bite = { { id = "rbxassetid://119562646967128", start = 0.06, stop = 0.3, vol = 1.1 }, { id = "rbxassetid://89922046792569", start = 0, stop = 0.25, vol = 1.2 } },
}
-- how far each carries (studs): the howl carries a long way through the night
local WOLF_SOUND_RANGE = { howl = 500, growl = 60, snarl = 80, hurt = 100, bark = 120, bite = 40 }
-- the voice: one call at a time (hurt > snarl > bark > growl > howl)
local WOLF_VOICE = { hurt = 5, snarl = 4, bark = 3, growl = 2, howl = 1 }
-- camera shake when a lion's attack lands on this player
local shakeTrauma = 0
-- the last time any lion's attack landed on this player (one at a time: no second lion piling in while they're down)
local lastHitOnMe = -math.huge
-- (UPDATE 140: the same for each other player - this screen runs the wolves for everyone, AnimalSync)
local lastHitOnOther = setmetatable({}, { __mode = "k" })
if localPlayer and RunService.BindToRenderStep then
	RunService:BindToRenderStep("WolfHitShake", Enum.RenderPriority.Camera.Value + 1, function(dt)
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
	local folder = model:WaitForChild("WolfClips", 10)
	if not folder then
		return nil
	end
	-- (its rig - the big Legacy rig or the pack wolf's, told by its bones: the clips, the ground each gait covers and the
	-- attack go with the rig)
	local rigName = body:FindFirstChild("Ear1_L", true) and "alpha" or "wolf"
	-- (the alpha - the pack's leader: the big wolf, or whichever the model attribute "Alpha" says)
	local alphaAttr = model:GetAttribute("Alpha")
	local sexName = (alphaAttr == true or (alphaAttr == nil and rigName == "alpha")) and "alpha" or "wolf"
	local S = SEX[rigName]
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
			local key = ok and clip and (rigName .. "|" .. ms.Name .. "|" .. tostring(clip.length) .. "|" .. tostring(clip.frames))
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
			warn("WolfBrain: " .. model:GetFullName() .. " is missing the clip " .. need .. " in WolfClips")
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
		local key = rigName .. "|" .. hold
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
		if anim.name == "Attack" or anim.name == "Attack2" or anim.name == "Roar" or anim.name == "Howl" then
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
		spawnFacing = homeFacing,
		-- (when and where it last saw each player)
		seenAt = {},
		seenPos = {},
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
	local WIDTH = 0.6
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
		-- (calm, up on a block someone built: it hops down off it - never off the island's cliffs)
		local dropMax = (me.onPart and not me.hostile) and HOP_DOWN or MAX_DROP
		-- (calm on the land: no further down than it could climb back up - it never slides into a hollow it can't get
		-- out of; hunting, it goes down steep banks after them)
		if not me.hostile and not me.onPart then
			dropMax = MAX_RISE
		elseif not me.onPart then
			-- (hunting on the land: down steeper banks, but nothing it couldn't scramble back up)
			dropMax = math.min(dropMax, 2.0)
		end
		-- (stuck a few seconds: it scrambles up a steeper bit for a moment)
		local riseMax = (me.scrambleUntil and now < me.scrambleUntil) and 2.6 or MAX_RISE
		-- (scrambling, the climb is judged step by step - up a steep bank in short scrabbles - not over a whole stride)
		if ((me.scrambleUntil and now < me.scrambleUntil) and g or math.max(gs, g)) - position.Y > riseMax or position.Y - math.min(gs, g) > dropMax then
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
		local calm = not (me.state == "fight" or me.state == "maul" or me.state == "attack" or me.state == "leap")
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
		local saved, savedOn = position, me.onPart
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
		position, me.onPart = saved, savedOn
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
		-- (a fresh goal far from the last one: the old route is no good; near it - someone it's after moving about - it
		-- keeps to the old route while the new one is worked out)
		if not route.goal or flatDist(route.goal, goal) > 8 then
			route.path = nil
		end
		route.goal = goal
		route.ask += 1
		if route.busy then
			return
		end
		route.busy = true
		task.spawn(function()
			local ask = route.ask
			local asked = goal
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
			-- (asked again meanwhile: a route to near enough the new goal is still taken; otherwise it's worked out again)
			local near = route.goal ~= nil and flatDist(route.goal, asked) < 8
			if route.ask ~= ask and not (found and near) then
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
	-- getting at someone: round things in the way, over low ones, up onto what they're on, down off what it's on
	-- (one table - this function is near Luau's limit on locals)
	-- ============================================================================================
	local hunt = {}
	-- what someone (or a spot) stands on, below p: its height and the hit
	function hunt.under(p, below)
		dryParams.FilterDescendantsInstances = rayIgnore
		local hit = workspace:Raycast(p + Vector3.new(0, 0.5, 0), Vector3.new(0, -(below + 0.5), 0), dryParams)
		return hit and hit.Position.Y, hit
	end
	-- the highest thing on the way from a to b (a strip the width of its body); math.huge if something is in the way
	-- even "up" above the higher end
	function hunt.topAlong(a, b, up)
		dryParams.FilterDescendantsInstances = rayIgnore
		local fromY = math.max(a.Y, b.Y) + up
		local flat = Vector3.new(b.X - a.X, 0, b.Z - a.Z)
		if flat.Magnitude < 0.1 then
			return math.max(a.Y, b.Y)
		end
		local hi0 = Vector3.new(a.X, fromY, a.Z)
		if workspace:Raycast(hi0, flat, dryParams) then
			return math.huge
		end
		local side = flat.Unit:Cross(Vector3.yAxis)
		local n = math.max(2, math.ceil(flat.Magnitude / 1.2))
		local top = -math.huge
		for i = 1, n - 1 do
			local p = a + flat * (i / n)
			for _, o in ipairs({ 0, 0.9, -0.9 }) do
				local q = p + side * o
				local hit = workspace:Raycast(Vector3.new(q.X, fromY, q.Z), Vector3.new(0, -(fromY - math.min(a.Y, b.Y) + 2), 0), dryParams)
				if hit then
					top = math.max(top, hit.Position.Y)
				end
			end
		end
		return top
	end
	-- a leap from a to b with its top (the paws) at apexY: clear of everything solid (the paws and the back, in pieces)?
	-- and how long it takes
	function hunt.arcClear(a, b, apexY)
		local g = LEAP_GRAVITY
		local t1 = math.sqrt(2 * math.max(apexY - a.Y, 0.05) / g)
		local t2 = math.sqrt(2 * math.max(apexY - b.Y, 0.05) / g)
		local T = t1 + t2
		local vy = g * t1
		dryParams.FilterDescendantsInstances = rayIgnore
		local prev = nil
		for i = 0, 8 do
			local t = T * i / 8
			local p = Vector3.new(a.X + (b.X - a.X) * i / 8, a.Y + vy * t - 0.5 * g * t * t, a.Z + (b.Z - a.Z) * i / 8)
			if prev then
				for _, h in ipairs({ 0.7, CHEST + 1 }) do
					local p0 = prev + Vector3.new(0, h, 0)
					if workspace:Raycast(p0, p + Vector3.new(0, h, 0) - p0, dryParams) then
						return false
					end
				end
			end
			prev = p
		end
		return true, T, vy
	end
	-- where it can land by someone standing at footY: on what they're on - a little short of them on its side, else right
	-- on them, else just past them - with room to stand (nothing over it, its rump not in a wall - it may hang over an
	-- edge) and no deep water. The first few that work, best first
	function hunt.landings(tp, footY, from)
		local dir = flatOf(tp - from)
		local list = {}
		dryParams.FilterDescendantsInstances = rayIgnore
		for _, k in ipairs({ -2.5, -1.5, -3.5, -0.5, 0.5, -4.5, 1.5, 2.5, 3.5, 4.5 }) do
			local x, z = tp.X + dir.X * k, tp.Z + dir.Z * k
			local hit = workspace:Raycast(Vector3.new(x, footY + 3, z), Vector3.new(0, -5, 0), dryParams)
			if hit and hit.Normal.Y > 0.7 and math.abs(hit.Position.Y - footY) < 1.5 then
				local p = hit.Position
				local s = surfaceAt(p.X, p.Z, p.Y)
				local mid = p + Vector3.new(0, 1.5, 0)
				if not workspace:Raycast(p + Vector3.new(0, 0.5, 0), Vector3.new(0, CHEST + 2, 0), dryParams)
					and not workspace:Raycast(mid, -dir * (BODY_BACK + 0.5), dryParams) and not workspace:Raycast(mid, dir * (BODY_FRONT - 1), dryParams)
					and not (s and s - p.Y > MAX_WADE) then
					table.insert(list, p)
					if #list >= 4 then
						break
					end
				end
			end
		end
		return list
	end
	-- a leap from "from" to land by someone: { to, apex, T } or nil
	function hunt.plan(tp, footY, from)
		for _, p in ipairs(hunt.landings(tp, footY, from)) do
			if flatDist(p, from) <= LEAP_FAR + 2 then
				local base = math.max(from.Y, p.Y, hunt.topAlong(from, p, HOP_MAX + 3))
				if base < math.huge then
					-- (never a flat little hop: a pounce arcs ~3 studs up - ~0.6 s in the air, like a real one)
					for _, extra in ipairs({ 3.2, 4.2, 5.4 }) do
						local apex = base + extra
						if apex - from.Y <= LEAP_RISE_MAX + 3 then
							local ok, T = hunt.arcClear(from, p, apex)
							if ok then
								return { to = p, apex = apex, T = T }
							end
						end
					end
				end
			end
		end
		return nil
	end
	-- after someone (or to its place by them): straight there while the way is clear; round whatever is in the way by a
	-- route (asked for again as they move) - never pushing into a wall. Returns blocked
	function hunt.go(goal, spd, dt, turnRate)
		local dist = flatDist(goal, position)
		if now > (hunt.lineAt or 0) or hunt.lineGoal == nil or flatDist(hunt.lineGoal, goal) > 3 then
			hunt.lineAt, hunt.lineGoal = now + 0.25, goal
			local look = math.min(dist - 0.5, 14)
			hunt.lineOk = look <= 0.5 or (pathClear(position, flatOf(goal - position), look))
		end
		if not hunt.lineOk and dist > 3 then
			if (not route.goal or flatDist(route.goal, goal) > 8 or (not route.path and not route.busy)) and now > (hunt.askAt or 0) then
				hunt.askAt = now + 0.6
				planRoute(goal)
			end
			if route.path and route.goal and flatDist(route.goal, goal) < 8 then
				local _, blocked = follow(route.goal, spd, dt, turnRate, true)
				return blocked
			end
		end
		local _, blocked = moveToward(goal, spd, dt, turnRate, true)
		return blocked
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
		-- its travelling hours: only a pause between rounds - standing or sitting, looking about
		if activeHours() then
			if r < 0.65 then
				return "stand", rng:NextNumber(4, 10)
			end
			return "sit", rng:NextNumber(6, 12)
		end
		-- by day only short rests between patrols: lying up watching, sitting, now and then flat out
		local sideP = 0.08
		if r < sideP then
			return "side", rng:NextNumber(20, 45)
		elseif r < sideP + 0.5 then
			return "sphinx", rng:NextNumber(12, 35)
		elseif r < sideP + 0.8 then
			return "sit", rng:NextNumber(8, 20)
		end
		return "stand", rng:NextNumber(4, 10)
	end

	local function startRest()
		setState("rest", "settle")
		restLeft = 0
		me.turnStuck, me.turnTime = 0, 0
		boutLeft = night() and rng:NextNumber(400, 900) or (activeHours() and rng:NextNumber(ACTIVE_PAUSE_MIN, ACTIVE_PAUSE_MAX) or rng:NextNumber(DAY_REST_MIN, DAY_REST_MAX))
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
		local n = rng:NextInteger(PATROL_POINTS_MIN, PATROL_POINTS_MAX)
		local last = position
		-- (by day: a long round of the whole territory - spot after spot round it, one way, mostly out toward the edge, now
		-- and then a spot further in)
		if not night() then
			n = rng:NextInteger(LOOP_POINTS_MIN, LOOP_POINTS_MAX)
			local a0 = math.atan2(position.Z - pr.centre.Z, position.X - pr.centre.X)
			local way = rng:NextNumber() < 0.5 and 1 or -1
			for i = 1, n do
				for try = 1, 12 do
					local a = a0 + way * (i / n) * 2 * math.pi + rng:NextNumber(-0.3, 0.3)
					-- (no good spot out there - water, a cliff, a gap: it looks nearer in)
					local r = pr.half * (rng:NextNumber() < 0.75 and rng:NextNumber(0.55, 0.85) or rng:NextNumber(0.2, 0.5)) * (try <= 4 and 1 or (try <= 8 and 0.55 or 0.3))
					local spot = groundSpot(pr.centre.X + math.cos(a) * r, pr.centre.Z + math.sin(a) * r)
					if spot and outsideBy(pr, spot) < -12 and flatDist(spot, last) > 20 and hunt.okSpot(spot) then
						table.insert(list, spot)
						last = spot
						break
					end
				end
			end
			n = 0
		end
		for _ = 1, n * 6 do
			if #list >= n then
				break
			end
			local x, z
			if me.sex == "alpha" and rng:NextNumber() < 0.6 then
				local a = rng:NextNumber(0, math.pi * 2)
				local r = pr.half * rng:NextNumber(0.6, 0.85) * rng:NextNumber(0.3, 1)
				x, z = pr.centre.X + math.cos(a) * r, pr.centre.Z + math.sin(a) * r
			else
				x = pr.centre.X + rng:NextNumber(-1, 1) * (pr.half - 15)
				z = pr.centre.Z + rng:NextNumber(-1, 1) * (pr.half - 15)
			end
			local spot = groundSpot(x, z)
			if spot and outsideBy(pr, spot) < -12 and flatDist(spot, last) > 25 and hunt.okSpot(spot) then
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
			if joined < MAX_FOLLOWERS and o ~= me and o.state == "rest" and o.join and rng:NextNumber() < WOLF.JOIN then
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

	-- the pack's leader: its alpha (or, with none, its first wolf)
	function hunt.iLead()
		local pr = me.pride
		if not pr then
			return true
		end
		local best = nil
		for _, o in ipairs(pr.members) do
			if o.model.Parent and (not best or (o.sex == "alpha" and best.sex ~= "alpha")) then
				best = o
			end
		end
		return best == me or best == nil
	end
	-- its voice (the alpha's is the deepest)
	me.voice = sexName == "alpha" and 0.88 or rng:NextNumber(0.98, 1.14)
	me.howlSound, me.growlSound = "howl", "growl"
	-- ---- sounds: a few ready Sound objects on the wolf (loaded at the start, reused - they play on the exact frame)
	local snd = { pool = {}, voice = { untilT = 0 }, queue = {}, hitSeen = model:GetAttribute("AttackUntil") }
	do
		local preload = {}
		for kind, takes in pairs(WOLF_SOUNDS) do
			snd.pool[kind] = {}
			local range = WOLF_SOUND_RANGE[kind] or 60
			for _, e in ipairs(takes) do
				if e.id and e.id ~= "rbxassetid://0" then
					local att = Instance.new("Attachment")
					att.Name = "Sound_" .. kind
					att.Parent = body
					local so = Instance.new("Sound")
					so.SoundId = e.id
					so.RollOffMode = Enum.RollOffMode.LinearSquare
					so.RollOffMinDistance = math.min(30, range * 0.12)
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
		local head = allBones.Head_M
		local where = head and head.TransformedWorldCFrame.Position or body.Position
		local cam = workspace.CurrentCamera
		if cam and (cam.CFrame.Position - where).Magnitude > (WOLF_SOUND_RANGE[kind] or 60) then
			return
		end
		local prio = WOLF_VOICE[kind]
		local v = snd.voice
		if prio and now < v.untilT + 0.2 then
			if v.snd and prio > (WOLF_VOICE[v.kind] or 0) then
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
		so.Volume = math.min(10, (e.vol or 1) * (volMul or 1) * 0.5)
		so.PlaybackSpeed = me.voice * rng:NextNumber(0.97, 1.03)
		local length = ((e.stop or 2) - (e.start or 0)) / so.PlaybackSpeed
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
	function snd.later(delay, kind, volMul)
		table.insert(snd.queue, { t = now + delay, kind = kind, vol = volMul })
	end
	-- once a frame: what's due; a yelp when hit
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
	end
	-- (the howl as the jaw opens; growls at once)
	function hunt.sound(kind)
		if kind == "howl" then
			snd.later(0.5, "howl")
		elseif kind then
			snd.play(kind)
		end
	end
	-- the chorus: at night the leader gets up and howls now and then, and the pack joins in one after another
	function hunt.startHowl()
		setState("howl", "rise")
		quickRise = false
		-- (on its feet, or sitting up for it - the pack mates sit more often than the alpha)
		me.howlSit = rng:NextNumber() < (hunt.iLead() and 0.3 or 0.6)
		postureGoal = me.howlSit and "sit" or "stand"
		target = nil
	end
	-- one howl: on its feet the whole howl clip; sitting up, the clip's neck and head (part way - its body is tilted up
	-- already) and jaw over the sitting pose
	function hunt.howlNow()
		if me.howlSit then
			me.sitHowl = { t = 0, rate = rng:NextNumber(0.92, 1.05) }
		else
			playClip("Howl", rng:NextNumber(0.92, 1.05), 0.35, 0)
		end
		hunt.sound(me.howlSound)
	end
	function hunt.howlDone()
		if me.sitHowl then
			return me.sitHowl.t >= clips.Howl.length - 0.3
		end
		return anim.name ~= "Howl" or anim.t >= clips.Howl.length - 0.3
	end
	-- (a good spot on its rounds: on the same kind of ground it was put on - the island's land, never the floor under
	-- the map - and about its own level: not up a cliff or down a gap it can't get to)
	function hunt.okSpot(spot)
		if math.abs(spot.Y - me.spawn.Y) > 16 then
			return false
		end
		local _, h = hunt.under(spot + Vector3.new(0, 1, 0), 3)
		return h ~= nil and h.Instance:IsA("Terrain") == (me.homeOnTerrain == true)
	end
	-- (resting by day while the alpha is off on its round close by - up a moment too late to set off with it: it goes
	-- after it and falls in at the back of the line)
	function hunt.joinTick()
		if state ~= "rest" or night() or now < (me.joinCheck or 0) or not me.pride then
			return
		end
		me.joinCheck = now + rng:NextNumber(1.5, 3)
		for _, o in ipairs(me.pride.members) do
			if o ~= me and o.model.Parent and o.state == "patrol" and o.pos and flatDist(o.pos, position) < 70 then
				local behind = 0
				for _, f in ipairs(me.pride.members) do
					if f.state == "follow" then
						behind += 1
					end
				end
				if behind < MAX_FOLLOWERS then
					me.join(o, behind + 1)
				end
				return
			end
		end
	end
	function hunt.chorusTick()
		local pr = me.pride
		if not pr or not clips.Howl then
			return
		end
		if not night() then
			pr.chorusNext = nil
			me.howlAt = nil
			return
		end
		if hunt.iLead() and state == "rest" then
			if not pr.chorusNext then
				pr.chorusNext = now + rng:NextNumber(WOLF.CHORUS_FIRST_MIN, WOLF.CHORUS_FIRST_MAX)
			elseif now > pr.chorusNext then
				pr.chorusNext = now + rng:NextNumber(WOLF.CHORUS_MIN, WOLF.CHORUS_MAX)
				pr.chorusAt = now
			end
		end
		if pr.chorusAt and pr.chorusAt ~= me.chorusSeen and now - pr.chorusAt < 8 then
			me.chorusSeen = pr.chorusAt
			if state == "rest" then
				me.howlAt = pr.chorusAt + (hunt.iLead() and 0 or rng:NextNumber(WOLF.JOIN_MIN, WOLF.JOIN_MAX))
			end
		end
		if me.howlAt and now >= me.howlAt then
			me.howlAt = nil
			if state == "rest" then
				hunt.startHowl()
			end
		end
	end
	-- (closing in on someone with a mate: the one they're facing holds back - snarling - while the one behind them goes
	-- in; now and then it goes in anyway)
	function hunt.myTurn(t)
		local look = t.root.CFrame.LookVector
		local flatLook = Vector3.new(look.X, 0, look.Z)
		if flatLook.Magnitude < 0.1 then
			return true
		end
		local faced = flatLook.Unit:Dot(flatOf(position - t.root.Position)) > 0.55
		if not faced then
			return true
		end
		local pr = me.pride
		local others = 0
		for _, o in ipairs(pr and pr.members or {}) do
			if o ~= me and o.model.Parent and o.huntKey == t.player and not (o.fleeUntil and now < o.fleeUntil) then
				others += 1
			end
		end
		if others >= 1 then
			if now > (me.feintAt or 0) then
				me.feintAt = now + rng:NextNumber(2.5, 4)
				return rng:NextNumber() < 0.25
			end
			return false
		end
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
			-- (out on a round by day, resting where the pack has got to: near there)
			local c0 = flatDist(home, me.spawn) > 20 and home or me.spawn
			local s = groundSpot(c0.X + math.cos(a) * r, c0.Z + math.sin(a) * r)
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
			if o ~= me and (not o.model.Parent or o.chaseKey ~= player or not (o.state == "alert" or o.state == "chase" or o.state == "attack" or o.state == "fight" or o.state == "maul" or o.state == "leap" or o.state == "stalk")) then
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
		if rng:NextNumber() < 0.4 then
			snd.play("bark")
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
		if rng:NextNumber() < 0.75 then
			snd.play("snarl")
		end
		snd.later(math.max(0, (a.impact - a.start) / a.rate - 0.05), "bite")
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
		if rng:NextNumber() < 0.6 then
			snd.play("snarl", 0.9)
		end
		snd.later(0.2, "bite", 0.9)
		me.lungeLeft = lunge and 0.42 or 0
	end
	-- a bite into someone who's down: the head goes down onto them, the jaws close, a shake
	local function startMaulBite()
		mauT, maulHit = 0, false
		snd.later(0.26, "bite", 0.8)
		if rng:NextNumber() < 0.4 then
			snd.play("growl", 0.8)
		end
	end
	-- the leap at someone it can't get at on foot: it crouches (the lunge's gather), turned to them, then springs
	function hunt.crouch(fromRun)
		me.leapPhase = "crouch"
		action = "crouch"
		-- (coming in at a run it doesn't stop to crouch: it springs off the run)
		local t0 = fromRun and (LEAP_LAUNCH_T - 0.03) or 0.35
		playClip("Attack2", 1.15, fromRun and 0.15 or 0.25, t0)
		-- (the lunge's own forward travel is taken off: the leap moves the wolf)
		rootZ0 = rootBack(clips.Attack2, t0)
		anim.extract = rootZ0
	end
	local function startLeap(plan)
		setState("leap", "crouch")
		me.leapPlanUsed = plan
		hitSent = false
		me.slotDir = nil
		-- (up onto where they are from right under it, standing about: it backs off a few strides first, for a run at it;
		-- on the move it just springs)
		if plan.to and plan.to.Y - position.Y > 1.5 and flatDist(position, plan.to) < RUNUP_MIN and speed < 6 then
			me.leapPhase = "runup"
			action = "back off"
			me.backV = 0
			return
		end
		hunt.crouch(plan.to ~= nil and speed > 8 and facing:Dot(flatOf(plan.to - position)) > 0.85)
	end

	-- the strike lands (only the player who was hit reports it; the server checks it)
	local function sendHit(kind)
		if hunt.landed then
			hunt.landed(kind)
		end
		-- (a zombie / caveman: NpcThreats reports it - what WolfServer takes off a player for that strike; damage only)
		if target and NpcThreats.isNpc(target.character) then
			if require(game:GetService("ReplicatedStorage"):WaitForChild("BuildCover")).clear(position) then
				NpcThreats.hit(model, target.character, kind == "pounce" and 30 or kind == "maul" and 6 or 16, position, kind == "pounce" and 1.6 or nil)
			end
			return
		end
		-- (UPDATE 140: any player, not just this screen's - this screen runs the wolves for everyone, AnimalSync)
		if not target or target.player == nil then
			return
		end
		-- (a knock-down only once they're up again; bites into someone down are their own thing - and so is a wolf
		-- leaping down onto them)
		-- (UPDATE 140: another player's - kept per player, no camera shake here; their own screen sends it, AnimalSync)
		local other = target.player ~= localPlayer and target.player or nil
		if other then
			if not other:IsA("Player") then
				return
			end
			if kind ~= "maul" then
				if now - (lastHitOnOther[other] or -math.huge) < (kind == "pounce" and 1.2 or 2.5) then
					return
				end
				lastHitOnOther[other] = now
			end
			if strikeRemote and strikeRemote:IsA("RemoteEvent") then
				local pr = me.pride
				local out = pr and flatOf(target.root.Position - pr.centre) or facing
				local dir = (out * 0.7 + facing * 0.3)
				if kind == "pounce" then
					dir = me.leapPull or -facing
					if require(game:GetService("ReplicatedStorage"):WaitForChild("BuildCover")).clear(position) then
						AnimalSync.strike(other, strikeRemote, kind, flatOf(dir) * (me.leapKnock or 1), flatOf(target.root.Position - position))
					end
					return
				end
				if require(game:GetService("ReplicatedStorage"):WaitForChild("BuildCover")).clear(position) then
					AnimalSync.strike(other, strikeRemote, kind, flatOf(dir), flatOf(target.root.Position - position))
				end
			end
			return
		end
		if kind ~= "maul" then
			if now - lastHitOnMe < (kind == "pounce" and 1.2 or 2.5) then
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
			-- (the leap: dragged down off where they were - back the way the wolf came up - or knocked on, leapt down on)
			-- (landing on them it just knocks them flat - a short push: the length tells the server how hard)
			if kind == "pounce" then
				dir = me.leapPull or -facing
				-- (not through a wall / gate someone built - BuildCover, 2026-12-01)
				if require(game:GetService("ReplicatedStorage"):WaitForChild("BuildCover")).clear(position) then
					strikeRemote:FireServer(kind, flatOf(dir) * (me.leapKnock or 1), flatOf(target.root.Position - position))
				end
				return
			end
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
			-- (one of the few at them: sides set out evenly round from the first lion's side - fixed, no two the same;
			-- alone at them, its side is whichever side it's on - someone stepping round behind it doesn't send it off
			-- round them to its old side, it just turns to them)
			if not list.base or (#list == 1 and flatDist(position, tp) > 1.5) then
				list.base = flatOf(position - tp)
			end
			-- (wolves circle their prey: the places round them turn slowly, all together)
			if list.turnAt ~= now then
				list.turnDir = list.turnDir or (rng:NextNumber() < 0.5 and -1 or 1)
				list.base = rotateFlat(list.base, list.turnDir * WOLF.CIRCLE_RATE * math.clamp(now - (list.turnAt or now), 0, 0.2))
				list.turnAt = now
			end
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
		pr.alarm = { player = t.player, character = t.character, root = t.root, since = now, from = me, hit = fromHit, stalk = not fromHit }
	end

	-- ============================================================================================
	-- the wolves' instincts: wary of people - they ring them and test them, the chase is set off by running, they back
	-- off from someone who stands up to them, and the pack's nerve decides when they go in
	-- ============================================================================================
	-- the pack's nerve against one person (0 = about to give it up, 1 = going in)
	function hunt.boldOf(player)
		local pr = me.pride
		if not pr or not player then
			return 0, nil
		end
		pr.bold = pr.bold or {}
		local b = pr.bold[player]
		if not b or now - b.seen > 60 then
			b = { v = night() and WOLF.BOLD_NIGHT or WOLF.BOLD_DAY, seen = now }
			pr.bold[player] = b
		end
		b.seen = now
		return b.v, b
	end
	function hunt.boldAdd(player, dv)
		local _, b = hunt.boldOf(player)
		if b then
			b.v = math.clamp(b.v + dv, -0.2, 1.4)
			if b.commitUntil and now < b.commitUntil then
				b.v = math.max(b.v, 1)
			end
		end
	end
	-- someone it gave up on comes straight back at the pack: this time it goes for them (the whole pack - the nerve is the
	-- pack's), and doesn't lose its nerve for COMMIT s
	function hunt.commit(player)
		local _, b = hunt.boldOf(player)
		if b then
			b.v = math.max(b.v, 1.05)
			b.commitUntil = now + WOLF.COMMIT
		end
	end
	-- (once a frame for the pack: grows while they hold off - the bigger the pack the faster, faster at night, faster
	-- still if they're hurt or turn their back on the pack; a lone wolf loses heart; anyone else near them and the pack
	-- backs off)
	function hunt.boldTick(t, dt)
		local pr = me.pride
		if not pr then
			return
		end
		local _, b = hunt.boldOf(t.player)
		if not b or b.tick == now then
			return
		end
		b.tick = now
		-- (how many are at them, and is any of them in front of them - someone keeping an eye on the wolves)
		local look = t.root.CFrame.LookVector
		local flatLook = Vector3.new(look.X, 0, look.Z)
		flatLook = flatLook.Magnitude > 0.1 and flatLook.Unit or nil
		local n, watched = 0, false
		for _, o in ipairs(pr.members) do
			if o.model.Parent and o.huntKey == t.player and o.pos and not (o.fleeUntil and now < o.fleeUntil) then
				n += 1
				if flatLook and flatLook:Dot(flatOf(o.pos - t.root.Position)) > 0.5 then
					watched = true
				end
			end
		end
		-- (standing firm, watching them: the pack only slowly gets surer; back turned on them all: fast)
		local rate = watched and WOLF.BOLD_FIRM or WOLF.BOLD_RATE
		rate = (n >= 3 and rate * 1.5) or (n == 2 and rate) or -WOLF.LONE_FADE
		local hum = t.character:FindFirstChildOfClass("Humanoid")
		local hp = (hum and hum.MaxHealth > 0) and hum.Health / hum.MaxHealth or 1
		if hp < 0.25 then
			rate += 0.06
		elseif hp < 0.5 then
			rate += 0.03
		end
		if night() then
			rate *= 1.3
		end
		for _, p in ipairs(Players:GetPlayers()) do
			local ch = p.Character
			local r = ch and ch:FindFirstChild("HumanoidRootPart")
			if p ~= t.player and r and flatDist(r.Position, t.root.Position) < WOLF.COMPANY then
				rate = -0.04
				break
			end
		end
		b.v = math.clamp(b.v + rate * dt, -0.2, 1.4)
	end
	-- ringing them: round them at a wary distance, the pack spread out evenly, slowly going round, watching
	function hunt.startCircle()
		setState("circle", "close in")
		me.slotDir = nil
		me.rushing = nil
		me.lungeLeft = 0
		quickRise = true
	end
	-- after the first stare: running? the chase is on (running is what sets wolves off). The pack's nerve up? In. Else
	-- they ring them and test them
	function hunt.engage()
		if not target or not targetValid(target) then
			startChase()
			return
		end
		local tv = target.root.AssemblyLinearVelocity
		if Vector3.new(tv.X, 0, tv.Z):Dot(flatOf(target.root.Position - position)) > WOLF.FLEE_SPEED or hunt.boldOf(target.player) >= 1 then
			startChase()
		else
			hunt.startCircle()
		end
	end
	-- its place in the ring: split evenly between the wolves at them (in the order they stand round them - no two cross),
	-- turning slowly; the bolder the pack, the tighter the ring
	function hunt.ringPoint(tp, bold)
		local pr = me.pride
		pr.ring = pr.ring or {}
		local key = target.player
		local r = pr.ring[key]
		if not r or now - r.at > 5 then
			r = { base = flatOf(position - tp), dir = rng:NextNumber() < 0.5 and -1 or 1, at = now, order = {} }
			pr.ring[key] = r
		end
		if r.at ~= now then
			r.base = rotateFlat(r.base, r.dir * WOLF.RING_TURN * math.clamp(now - r.at, 0, 0.2))
			r.at = now
		end
		for i = #r.order, 1, -1 do
			local o = r.order[i]
			if not o.model.Parent or o.huntKey ~= key or not (o.state == "circle" or o.state == "fight" or o.state == "attack" or o.state == "chase") then
				table.remove(r.order, i)
			end
		end
		if not table.find(r.order, me) then
			-- (it fits in where it stands round them)
			local a = signedAngle(r.base, flatOf(position - tp)) % (2 * math.pi)
			local at = #r.order + 1
			for i = 1, #r.order do
				if a < (i - 1) * 2 * math.pi / #r.order then
					at = i
					break
				end
			end
			table.insert(r.order, at, me)
		end
		local k = table.find(r.order, me) or 1
		local dir = rotateFlat(r.base, (k - 1) * 2 * math.pi / #r.order)
		local R = WOLF.RING_FAR - (WOLF.RING_FAR - WOLF.RING_NEAR) * math.clamp(bold, 0, 1)
		return tp + dir * R, R
	end
	-- (the pack lets them be: stares a moment, then home - and leaves them alone a while unless they come close;
	-- scared off, it just goes - and keeps clear of them a while however close they come)
	function hunt.giveUp(t, scared)
		if scared then
			me.fear = me.fear or {}
			me.fear[t.player] = now + WOLF.LEAVE_BE
			startReturn(true)
			return
		end
		me.ignore = me.ignore or {}
		me.ignore[t.player] = now + WOLF.LEAVE_BE
		startWarn()
	end
	-- (a bite landed: from the ring - the test - it's bolder; close in, the pack backs out to the ring again for a
	-- while - in, a bite, out; on the run, it keeps on)
	function hunt.landed(kind)
		if not target or kind == "maul" or kind == "pounce" then
			return
		end
		if state == "circle" then
			hunt.boldAdd(target.player, WOLF.RUSH_GAIN)
		elseif state == "fight" or state == "attack" then
			hunt.boldAdd(target.player, -WOLF.BITE_BACKOFF)
		end
	end
	-- hit by a weapon: it bolts off out of reach (the pack is up and onto them - their nerve knocked)
	function hunt.hurt(p)
		hunt.boldAdd(p.player, -WOLF.HIT_FEAR)
		raiseAlarm(p, true)
		me.fleeUntil = now + rng:NextNumber(WOLF.FLEE_MIN, WOLF.FLEE_MAX)
		me.fleeFrom = p
		biteT, mauT = nil, nil
		setState("flee", "run")
		quickRise = true
		postureGoal = "stand"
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
		for _, p in ipairs(playersNear(position, me.sight * WARY_SIGHT * 1.15 + 10)) do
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
			-- (how much of them it can see: their head, body and legs - trees, bushes and leaves in the way hide them; partly
			-- hidden they have to be much closer to be made out)
			local seen, watching = false, false
			local vis = 0
			if not asleep and p.dist < R * 1.15 then
				local head = p.character:FindFirstChild("Head")
				local pts = { head and head.Position or (p.root.Position + Vector3.new(0, 1.5, 0)), p.root.Position, p.root.Position - Vector3.new(0, 1.8, 0) }
				for _, q in ipairs(pts) do
					if lineClear(eye, q) then
						vis += 1 / 3
					end
				end
				R *= vis ^ 1.5
				seen = vis > 0.1 and p.dist < R
				watching = vis > 0.1 and not seen and p.dist < math.max(R * 1.4, 30)
			end
			p.vis = vis
			local hearR = 0
			if p.speed > 18 then
				hearR = HEAR_RUN
			elseif p.speed > 2.5 then
				hearR = p.crouch and HEAR_CROUCH or HEAR_WALK
			end
			-- (not through a wall / gate someone built - BuildCover, 2026-12-01; sight is already blocked by it)
			local heard = p.dist < hearR and not require(game:GetService("ReplicatedStorage"):WaitForChild("BuildCover")).between(position + Vector3.new(0, 2, 0), p.root.Position)
			-- (a wall between: not heard at all - right against a wall on the other side it noticed you, 2026-11-30)
			if heard and not lineClear(eye, p.root.Position) then
				heard = false
			end
			if seen then
				-- (far off it takes a moment to make them out - ~1 s at 100 studs in the open; close, at once)
				local near = math.clamp(1 - p.dist / math.max(R, 1), 0, 1)
				a += dt * (1.2 + 9 * near * near) * math.max(vis, 0.34)
				-- (where it last saw them)
				me.seenAt[p.player], me.seenPos[p.player] = now, p.root.Position
			elseif watching and a < 0.6 then
				a = math.min(0.6, a + dt * 0.9)
			elseif heard then
				-- (heard, not seen - behind a wall, in the bushes: it turns to the sound and listens; only someone right on
				-- it does it know is there)
				local cap = p.dist < HEAR_KNOW and 1.5 or 0.9
				if a < cap then
					a = math.min(cap, a + dt * (asleep and 2.5 or 1.2))
				end
				if p.dist < HEAR_KNOW then
					me.seenAt[p.player], me.seenPos[p.player] = now, p.root.Position
				end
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
	-- someone up on its back (jumped onto it)
	local function riderOf()
		local side = facing:Cross(Vector3.yAxis)
		for _, p in ipairs(playersNear(position, BODY_FRONT + 2)) do
			local off = p.root.Position - position
			local along = off:Dot(facing)
			if along < BODY_FRONT + 0.5 and along > -BODY_BACK - 1.5 and math.abs(off:Dot(side)) < 2.6 and off.Y > BODY_UP * 1.6 and off.Y < BODY_UP * 2 + 6 then
				return p
			end
		end
		return nil
	end
	-- stalking someone it has spotted: set up as for a charge (its limits), then held back to a stalk
	function hunt.startStalk()
		setState("stalk", "sneak")
		quickRise = false
		me.stalkSeenAt = now
		me.frozen = false
	end
	-- is someone looking its way - and can they see it? (this player: where their camera looks; others: where they face)
	function hunt.watched(t)
		if NpcThreats.isNpc(t.character) then
			return false, false -- (a zombie / caveman never watches out for it)
		end
		local from, look
		if t.player == localPlayer and workspace.CurrentCamera then
			local cf = workspace.CurrentCamera.CFrame
			from, look = cf.Position, cf.LookVector
		else
			local head = t.character:FindFirstChild("Head")
			from, look = head and head.Position or t.root.Position, t.root.CFrame.LookVector
		end
		local mid = position + Vector3.new(0, BODY_UP * 1.3, 0)
		local to = mid - from
		local flatLook, flatTo = Vector3.new(look.X, 0, look.Z), Vector3.new(to.X, 0, to.Z)
		if flatLook.Magnitude < 1e-3 or flatTo.Magnitude < 1e-3 or flatLook.Unit:Dot(flatTo.Unit) < SEEN_CONE then
			return false, false
		end
		-- (looking its way; it's spotted if nothing hides it from them and it's near enough to make out)
		local near = flatDist(t.root.Position, position) < SEEN_RANGE
		return true, near and (lineClear(from, eyePos()) or lineClear(from, mid))
	end

	-- ============================================================================================
	-- the per-frame update
	-- ============================================================================================
	local function update(dt)
		dt = math.min(dt, 0.35)
		clock += dt
		stateTime += dt
		local pr = me.pride
		me.hostile = state == "alert" or state == "chase" or state == "attack" or state == "fight" or state == "maul" or state == "leap" or state == "circle"
		me.huntKey = me.hostile and target and target.player or nil

		-- hit by a weapon: the pride goes for them (whoever they are, wherever they are)
		local provoker = readProvoked()
		-- (shot from far off - AnimalRelocate.FAR_HIT: no going for them; the whole group runs off, away from the shooter,
		-- and settles in a new place - its new home and territory. Up close it is a fight, as before)
		local relocating = pr and pr.relocate and now - pr.relocate.since < 25
		if provoker then
			-- (a fresh hit always counts - for 25 s after any scare a hit from close by was dropped, and the pack lay on;
			-- and it knows where the shooter is now, 2026-11-30)
			me.knownAt = nil
			if pr and Relocate.isFar(position, provoker.root.Position) then
				local spot = Relocate.pickSpot(pr.centre, provoker.root.Position)
				if spot then
					pr.relocate = { spot = spot, from = pr.centre, since = now }
				else
					hunt.hurt(provoker)
				end
			else
				hunt.hurt(provoker)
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
				local ignored = (me.ignore and me.ignore[noticed.player] and now < me.ignore[noticed.player] and noticed.dist > 12) or (me.fear and me.fear[noticed.player] and now < me.fear[noticed.player])
				-- (someone it gave up on - or was scared off by - coming right back up to it within a while: this time it
				-- stands its ground and the pack goes for them)
				local gaveUp = (me.ignore and me.ignore[noticed.player] and now < me.ignore[noticed.player] + 80) or (me.fear and me.fear[noticed.player] and now < me.fear[noticed.player] + 80)
				if gaveUp and noticed.aware >= 1 and noticed.dist <= 12 and inside then
					if me.ignore then
						me.ignore[noticed.player] = nil
					end
					if me.fear then
						me.fear[noticed.player] = nil
					end
					hunt.commit(noticed.player)
					ignored = false
				end
				if noticed.aware >= 1 and inside and not ignored and (state == "rest" or state == "patrol" or state == "follow" or state == "shift" or state == "return" or state == "warn" or state == "howl") then
					raiseAlarm(noticed, false)
				end
			end
			-- someone jumped up on its back: it won't carry them (its body gives under them - they slide off) and it turns
			-- on them as if they'd struck it
			local rider = standing() and riderOf()
			if rider then
				me.riderUntil = now + 0.8
				local onThem = (state == "alert" or state == "chase" or state == "attack" or state == "fight" or state == "maul" or state == "leap") and target and target.player == rider.player
				if pr and not onThem then
					if me.ignore then
						me.ignore[rider.player] = nil
					end
					raiseAlarm(rider, true)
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
		if me.reactTo and now >= me.reactAt and not me.airborne and not (me.fleeUntil and now < me.fleeUntil) then
			local a = me.reactTo
			me.reactTo = nil
			local t = { player = a.player, character = a.character, root = a.root, hit = a.hit }
			local busy = state == "chase" or state == "attack" or state == "fight" or state == "maul" or state == "alert" or state == "leap" or state == "stalk" or state == "circle" or state == "flee"
			if targetValid(t) and pr and outsideBy(pr, t.root.Position) < (CHASE_PAST_MIN - 2 + (a.hit and HIT_EXTRA or 0)) and not (busy and target and target.player == t.player) and not (me.fear and me.fear[t.player] and now < me.fear[t.player]) then
				if joinChase(t.player, a.from == me) then
					startAlert(t)
					-- (spotted from a way off, not struck: it stalks them first)
					if a.stalk and clips.Stalk and flatDist(t.root.Position, position) > STALK_RUSH then
						hunt.startStalk()
					end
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
		hunt.chorusTick()
		hunt.joinTick()
		if state == "rest" then
			-- (night: it goes home - to the spot where it was put - to sleep)
			if night() and flatDist(position, me.spawn) > 3 and trans == nil and now > (me.spawnRetryAt or 0) then
				home, homeFacing = me.spawn, me.spawnFacing
				startReturn()
			-- (back at its spot first)
			elseif flatDist(position, home) > 2.5 and posture == "stand" then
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
					boutLeft = night() and rng:NextNumber(400, 900) or (activeHours() and rng:NextNumber(ACTIVE_PAUSE_MIN, ACTIVE_PAUSE_MAX) or rng:NextNumber(DAY_REST_MIN, DAY_REST_MAX))
					-- (by day the alpha is up and takes the pack round its territory; the others rest on until it calls
					-- them along; at night they stay at home asleep)
					if not night() then
						if not (hunt.iLead() and startPatrol()) then
							startShift()
						end
					end
				end
			end
		elseif state == "howl" then
			-- the chorus: up on its feet or sitting up, head back, two to four long howls with a breath between, then back
			-- down to sleep
			if action == "rise" then
				if (me.howlSit and posture == "sit" and trans == nil) or (not me.howlSit and standing()) then
					action = "howl"
					me.howlsLeft = rng:NextInteger(2, 4)
					hunt.howlNow()
				end
			elseif action == "howl" then
				if me.sitHowl then
					me.sitHowl.t += dt * me.sitHowl.rate
				end
				if hunt.howlDone() then
					me.howlsLeft -= 1
					-- (sitting: the head comes down again as the howl fades out)
					me.sitHowlOut, me.sitHowl = me.sitHowl, nil
					if me.howlsLeft > 0 then
						action = "pause"
						actionLeft = rng:NextNumber(0.8, 2.5)
						if not me.howlSit then
							playClip("Idle", 1, 0.4)
						end
					else
						startRest()
					end
				end
			elseif action == "pause" then
				actionLeft -= dt
				if actionLeft <= 0 then
					action = "howl"
					hunt.howlNow()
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
			if night() then
				-- (night falls: it goes home to sleep)
				home, homeFacing = me.spawn, me.spawnFacing
				startReturn()
			elseif action == "walk" then
				if standing() then
					local goal = waypoints[wpI]
					local arrived, blocked = follow(goal, PATROL_SPEED, dt, TURN_WALK)
					moving = true
					-- (no nearer to it for a good while - no way there it can find: it gives that spot up)
					local gd = flatDist(goal, position)
					if stateTime < 0.1 or gd < (me.wpBest or math.huge) - 1 then
						me.wpBest, me.wpBestAt = gd, now
					end
					-- (or held up right there - an edge it won't go down, a bank too steep - for a few seconds)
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
					if me.sex == "alpha" and rng:NextNumber() < 0.45 then
						action = "mark"
						actionLeft = 1.8
					elseif S.roars and clips.Roar and rng:NextNumber() < (duskDawn() and 0.4 or 0.15) then
						action = "roar"
						actionLeft = clips.Roar.length / 1.0
						playClip("Roar", 1, 0.3, 0)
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
					if night() then
						home, homeFacing = me.spawn, me.spawnFacing
						startReturn()
					else
						-- (by day it rests a little where it has got to, then patrols on)
						home, homeFacing = position, facing
						startRest()
					end
				else
					action = "walk"
					stateTime = 0
					planRoute(waypoints[wpI])
				end
			end
		elseif state == "follow" then
			if not leader or leader.stopped or not leader.model.Parent or (leader.state ~= "patrol" and leader.state ~= "return") then
				-- (the leader has stopped to rest out on its round, by day: it lies down near it, not off home on its own)
				if leader and leader.model.Parent and leader.state == "rest" and not night() and leader.pos and flatDist(leader.pos, position) < 40 then
					for _ = 1, 6 do
						local a = rng:NextNumber(0, math.pi * 2)
						local r = rng:NextNumber(4, 7)
						local sp = groundSpot(leader.pos.X + math.cos(a) * r, leader.pos.Z + math.sin(a) * r)
						if sp and math.abs(sp.Y - leader.pos.Y) < 3 and not me.deepAt(sp) then
							home, homeFacing = sp, leader.facing
							break
						end
					end
					-- (no good spot round it - a slope: it lies down right where it is, beside it)
					if flatDist(home, leader.pos) > 10 then
						home, homeFacing = position, leader.facing
					end
				end
				startReturn()
			elseif standing() then
				action = "walk"
				-- (a few studs behind the leader, a little off to one side)
				local place = me.followPlace or 1
				-- (single file: each a few body lengths behind the one before)
				local back = leader.pos - leader.facing * (1.5 + WOLF.FILE_GAP * place) + leader.facing:Cross(Vector3.yAxis) * (place % 2 == 1 and 0.5 or -0.5)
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
						-- (can't get right into its spot - a mate in the way: it settles where it is, a stride or two off;
						-- tries its spot again a minute later - 2026-11-29: it went back and forth all night)
						me.spawnRetryAt = now + 60
						home = position
						startRest()
					end
				end
			end
		elseif state == "stalk" then
			-- stalking: low and slow straight at them, eyes on them; frozen mid-step while they look its way; the rush once
			-- it's close, or they spot it, or they run
			if not targetValid(target) or not pr then
				startReturn()
			else
				local tp = target.root.Position
				local d = flatDist(tp, position)
				local tv = target.root.AssemblyLinearVelocity
				local tSpeed = Vector3.new(tv.X, 0, tv.Z).Magnitude
				-- (out of its sight - behind a wall, in the bushes: it doesn't know where they are now, only where it last saw
				-- them - it goes there)
				local seenT = math.max(me.seenAt[target.player] or 0, me.stalkSeenAt or 0)
				local hidden = now - seenT > 1.5
				if now > (me.watchAt or 0) then
					me.watchAt = now + 0.2
					me.watchedNow, me.spottedNow = hunt.watched(target)
				end
				if outsideBy(pr, tp) > 0 then
					-- (they're out of its territory: it lets them go)
					startWarn()
				elseif now - seenT > STALK_LOSE then
					-- (lost them: back to its day)
					startReturn()
				elseif (not hidden and (d < STALK_RUSH or (tSpeed > 18 and d < 55))) or me.spottedNow then
					-- the rush
					quickRise = true
					me.frozen = false
					startChase()
				elseif standing() then
					local goal = hidden and me.seenPos[target.player] or tp
					local want = flatOf(goal - position)
					if me.watchedNow and not hidden then
						-- (they're looking its way: it freezes, mid-step, low)
						me.frozen = true
						speed = damp(speed, 0, 12, dt)
					elseif hidden and flatDist(goal, position) < 4 then
						-- (where it last saw them, and they're not there: it stops and looks about)
						me.frozen = true
						speed = damp(speed, 0, 8, dt)
					else
						me.frozen = false
						hunt.go(goal, STALK_SPEED, dt, TURN_WALK * 1.4)
						moving = true
					end
					if me.frozen and speed < 0.5 and not hidden then
						facing = turnSafe(want, 0.4 * dt)
					end
				end
				-- (its eyes: on them while it can see them; on where they were when it can't - looking about once there)
				me.stalkHidden = hidden
				me.lookAbout = hidden and flatDist(me.seenPos[target.player] or position, position) < 4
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
		elseif state == "alert" then
			if not targetValid(target) then
				startReturn()
			else
				local tp = target.root.Position
				lookYawGoal = 0
				if standing() then
					-- swings round to face them, then a moment's stare (head low, snarling) and it goes
					local want = flatOf(tp - position)
					local was = facing
					facing = turnSafe(want, 5 * dt)
					if facing == was and math.abs(signedAngle(facing, want)) > 0.35 then
						-- (no room to swing round - a mate right beside it: it steps out, forward and away from it, first)
						local near, nd = nil, 8
						for _, o in ipairs(lions) do
							if o ~= me and o.model.Parent and o.pos and flatDist(o.pos, position) < nd then
								near, nd = o, flatDist(o.pos, position)
							end
						end
						if near then
							moveFlat(flatOf(flatOf(position - near.pos) + facing * 0.6), 2.5 * dt)
						end
					end
					if math.abs(signedAngle(facing, want)) < 0.35 then
						stareLeft -= dt
						if stareLeft <= 0 then
							hunt.engage()
						end
					end
				end
			end
		elseif state == "circle" then
			-- round them at a wary distance, slowly going round, eyes on them; now and then one tests them - a dash in from
			-- behind or the side, a snap at them, and away again
			if not targetValid(target) or not pr then
				startReturn(true)
			else
				local tp = target.root.Position
				local d = flatDist(tp, position)
				local want = flatOf(tp - position)
				local tv = target.root.AssemblyLinearVelocity
				local flatV = Vector3.new(tv.X, 0, tv.Z)
				hunt.boldTick(target, dt)
				local bold = hunt.boldOf(target.player)
				local look = target.root.CFrame.LookVector
				local flatLook = Vector3.new(look.X, 0, look.Z)
				-- (how squarely they face it: 1 = right at it)
				local faced = flatLook.Magnitude > 0.1 and flatLook.Unit:Dot(flatOf(position - tp)) or 0
				if outsideBy(pr, tp) > me.chasePast or bold < 0 or now - (me.chaseStart or now) > WOLF.RING_TIME then
					-- (out of its land, or the pack's lost its nerve, or nothing doing for a long while: it lets them be)
					hunt.giveUp(target, bold < 0)
				elseif target.character:GetAttribute("Ragdolled") == true then
					startMaul()
				elseif flatV:Dot(flatOf(tp - position)) > WOLF.FLEE_SPEED and d < 45 and not me.rushing then
					-- (they run: the chase is on - running is what sets wolves off)
					startChase()
				elseif bold >= 1 and not me.rushing then
					startFight()
				else
					local spot, R = hunt.ringPoint(tp, bold)
					local toSpot = flatDist(spot, position)
					-- (they come at it: it gives ground - away a few strides - and the pack is a little less sure)
					if flatV:Dot(flatOf(position - tp)) > WOLF.ADVANCE and d < R + 4 and me.rushing ~= "in" then
						if now > (me.yieldAt or 0) then
							me.yieldAt = now + 1.5
							hunt.boldAdd(target.player, -WOLF.ADVANCE_FEAR)
						end
						me.yieldUntil = now + 1.2
						me.rushing = nil
					end
					-- (whose turn to test them: one at a time, from behind or the side, once the pack is a little sure)
					pr.rushAt = pr.rushAt or {}
					if not me.rushing and not (me.yieldUntil and now < me.yieldUntil) and bold > WOLF.RUSH_BOLD and toSpot < 4 and faced < 0.3
						and now > (pr.rushAt[target.player] or math.huge) and not biteT then
						pr.rushAt[target.player] = now + rng:NextNumber(WOLF.RUSH_GAP_MIN, WOLF.RUSH_GAP_MAX) * (1.2 - 0.4 * math.clamp(bold, 0, 1))
						me.rushing, me.rushT = "in", 0
						hunt.sound(me.growlSound)
					elseif pr.rushAt[target.player] == nil then
						-- (the first test only once they've had a good look at them)
						pr.rushAt[target.player] = now + rng:NextNumber(WOLF.RUSH_FIRST_MIN, WOLF.RUSH_FIRST_MAX)
					end
					if me.yieldUntil and now < me.yieldUntil then
						action = "give ground"
						hunt.go(position + flatOf(position - tp) * 10, WOLF.YIELD_SPEED, dt, TURN_RUN)
						moving = true
					elseif me.rushing == "in" then
						action = "test"
						me.rushT += dt
						if me.lungeLeft and me.lungeLeft > 0 then
							-- (the snap: a last quick dash at them)
							me.lungeLeft -= dt
							facing = turnSafe(want, 6 * dt)
							speed = damp(speed, math.clamp((d - 3) * 9, 0, 20), 10, dt)
							moveFlat(facing, math.min(speed * dt, math.max(0, d - 2.5)))
							moving = true
							if me.lungeLeft <= 0 then
								me.rushing = "out"
							end
						elseif faced > 0.5 or me.rushT > 4 then
							-- (they turned to face it - they're on their guard: it breaks off, and the pack is a little less
							-- sure; or it couldn't get at them)
							me.rushing = "out"
							if faced > 0.5 then
								hunt.boldAdd(target.player, -WOLF.RUSH_FACED)
							end
						elseif d < WOLF.RUSH_SNAP and facing:Dot(want) > 0.8 then
							startBite(true)
						else
							hunt.go(tp, WOLF.RUSH_SPEED, dt, TURN_RUN)
							moving = true
						end
					elseif me.rushing == "out" then
						-- (and away again, back to its place in the ring)
						action = "back off"
						me.rushT += dt
						hunt.go(spot, WOLF.RUSH_SPEED * 0.8, dt, TURN_RUN)
						moving = true
						if (toSpot < 3 or me.rushT > 8) and not biteT then
							me.rushing = nil
						end
					elseif toSpot > 3.5 or (me.ringMove and toSpot > 1.2) then
						-- (to its place: a trot from far off, slow and low near them - round them, never across in front of them;
						-- once going it keeps on till it's there - no stop-start)
						action = "close in"
						me.ringMove = true
						local cur = flatOf(position - tp)
						local da = signedAngle(cur, flatOf(spot - tp))
						local goal = spot
						if math.abs(da) > 0.9 and d < R + 8 then
							goal = tp + rotateFlat(cur, (da > 0 and 1 or -1) * 0.8) * math.max(R, d)
						end
						hunt.go(goal, toSpot > 14 and WOLF.RING_TROT or math.clamp(toSpot * 1.2, 2.5, WOLF.RING_WALK), dt, TURN_RUN)
						moving = true
					elseif toSpot > 0.6 then
						-- (in its place as the ring goes slowly round: a slow step or two along with it)
						action = "watch"
						me.ringMove = false
						moveToward(spot, math.clamp(toSpot * 1.5, 0.8, 2.5), dt, TURN_WALK)
						moving = true
					else
						-- (in its place: standing square to them, watching)
						action = "watch"
						me.ringMove = false
						speed = damp(speed, 0, 5, dt)
						facing = turnSafe(want, 3 * dt)
					end
					-- (a growl now and then while it's close)
					if d < 16 and now > (me.growlAt or 0) then
						me.growlAt = now + rng:NextNumber(4, 9)
						hunt.sound(me.growlSound)
					end
				end
			end
		elseif state == "flee" then
			-- hit: it bolts off away from them, then turns to look back from a safe way off and decides - back to the pack
			-- at them, or home
			local f = me.fleeFrom
			if f and targetValid(f) and now < (me.fleeUntil or 0) then
				hunt.go(position + flatOf(position - f.root.Position) * 12, WOLF.FLEE_RUN, dt, TURN_RUN)
				moving = true
			else
				me.fleeUntil, me.reactTo = nil, nil
				if f and targetValid(f) and pr and hunt.boldOf(f.player) > 0.2 and not (me.fear and me.fear[f.player] and now < me.fear[f.player]) then
					startAlert(f)
				else
					startReturn(true)
				end
			end
		elseif state == "chase" or state == "attack" or state == "fight" or state == "maul" or state == "leap" then
			if (not targetValid(target) or not pr) and not me.airborne then
				startReturn(true)
			elseif not targetValid(target) or not pr then
				-- (they're gone mid-leap: it comes down to the ground under it first)
				me.vy = (me.vy or 0) - LEAP_GRAVITY * dt
				local drop = math.min(me.vy * dt, 0)
				dryParams.FilterDescendantsInstances = rayIgnore
				local hit = workspace:Raycast(position + Vector3.new(0, 1, 0), Vector3.new(0, drop - 1.5, 0), dryParams)
				if hit or me.leapT > 4 then
					position = hit and Vector3.new(position.X, hit.Position.Y, position.Z) or me.leapFrom
					me.airborne, me.leapPitch = false, nil
				else
					position += Vector3.new(0, drop, 0)
				end
				me.leapT += dt
			elseif targetValid(target) and pr then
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
				local thState = th and th:GetState()
				local swimming = thState == Enum.HumanoidStateType.Swimming
				-- (can it get at them - nothing solid between its chest and them? strikes only then: never through a wall)
				if now > (me.reachAt or 0) then
					me.reachAt = now + 0.2
					dryParams.FilterDescendantsInstances = rayIgnore
					local from = position + Vector3.new(0, CHEST, 0)
					-- (to them, where they really are - to where it last saw them, a wall between them didn't count)
					local rp = target.root.Position
					me.reachClear = workspace:Raycast(from, Vector3.new(rp.X, math.max(rp.Y, from.Y), rp.Z) - from, dryParams) == nil
				end
				-- what they stand on (a block, a ledge - or the ground)
				local footY = me.footY or (tp.Y - 3)
				local rise = footY - position.Y
				-- (where it can't walk to them - up on a block, a ledge, a rock, a tree's roots or trunk; down below what it's
				-- on; a low wall between them: it leaps - up onto where they are, over the wall, down at them. Not at a jump:
				-- only someone up there a moment, or hanging on. Looked at now and then)
				if now > (me.perchCheck or 0) then
					me.perchCheck = now + 0.3
					me.footY = hunt.under(tp, 7.5) or (tp.Y - 3)
					footY = me.footY
					rise = footY - position.Y
					local plan = nil
					if state ~= "leap" and not swimming and clips.Attack2 and thState ~= Enum.HumanoidStateType.Freefall and thState ~= Enum.HumanoidStateType.Jumping
						and not (me.riderUntil and now < me.riderUntil) and d < LEAP_FAR + 4 and rise < LEAP_RISE_MAX and rise > -LEAP_DROP_MAX
						and (math.abs(rise) > LEAP_RISE_MIN or not me.reachClear) then
						local ok, _, reached = pathClear(position, want, math.max(0, d - 2.5))
						-- (up above them - on a block, a ledge - and close: it doesn't climb down, it leaps down on them)
						if not (ok and math.abs(reached.Y - footY) < 2) or (rise < -LEAP_RISE_MIN and d < 12) then
							local top = hunt.topAlong(position, Vector3.new(tp.X, footY, tp.Z), HOP_MAX + 3)
							if top - position.Y <= math.max(HOP_MAX, rise + 1.5) then
								plan = hunt.plan(tp, footY, position)
							end
							-- (nowhere to land - up a trunk, hanging on: it leaps up at them and the jaws drag them down)
							if not plan and rise > LEAP_RISE_MIN and d < LEAP_FAR and not down then
								local from = position + Vector3.new(0, CHEST + 0.5, 0)
								local hi = Vector3.new(from.X, math.max(from.Y, tp.Y + 0.5), from.Z)
								dryParams.FilterDescendantsInstances = rayIgnore
								if (hi.Y - from.Y < 0.1 or not workspace:Raycast(from, hi - from, dryParams)) and not workspace:Raycast(hi, Vector3.new(tp.X, hi.Y, tp.Z) - hi, dryParams) then
									plan = { reach = true }
								end
							end
						end
					end
					me.leapPlan = plan
				end
				if me.leapPlan then
					me.perchFor = (me.perchFor or 0) + dt
				else
					me.perchFor = 0
				end
				me.leapOk = me.leapPlan ~= nil
				if me.leapPlan and me.perchFor > LEAP_WAIT and (state == "chase" or state == "fight" or state == "maul") and not biteT and not mauT and standing() and now > (me.leapReady or 0) then
					startLeap(me.leapPlan)
					me.leapPlan = nil
				end
				-- (out of its reach - deep water, too high, or no way to them at all, not even round or over: for a good
				-- while, it gives it up)
				local noWay = blockedFor > 0.4 and not route.path and not route.busy
				if ((d > 6 and (swimming or noWay)) or tp.Y - position.Y > 7) and not me.leapOk and state ~= "leap" then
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
				-- (a strike already under way plays out first - and a leap)
				if giveUp and state ~= "attack" and state ~= "leap" and not biteT and not mauT then
					startWarn()
				elseif state == "chase" then
					hunt.boldTick(target, dt)
					hunt.boldAdd(target.player, (tSpeed > WOLF.FLEE_SPEED and WOLF.CHASE_BOLD or 0) * dt)
					me.stoodFor = tSpeed < 4 and (me.stoodFor or 0) + dt or 0
					if down then
						startMaul()
					elseif me.stoodFor > WOLF.STOOD and hunt.boldOf(target.player) < 1 and not biteT then
						hunt.startCircle()
					elseif d < FIGHT_RANGE and (tSpeed < 9 or facing:Dot(want) < 0.3) and not biteT and me.reachClear then
						-- (or someone dodging round it close by: it turns on them where it stands - no wide circles)
						-- (caught up with someone who isn't running: a fight, close - if the pack's nerve is up; else it rings them)
						if hunt.boldOf(target.player) >= 1 then
							startFight()
						else
							hunt.startCircle()
						end
					elseif not biteT and clips.Leap and d >= POUNCE_FROM_MIN and d <= POUNCE_FROM_MAX and math.abs(rise) < 3 and me.reachClear and facing:Dot(want) > 0.9
						and now > (me.leapReady or 0) and now > (me.pounceTry or 0) and (function()
							-- the rush ends in a pounce: it springs off the run and lands on them
							me.pounceTry = now + 0.3
							local plan = hunt.plan(tp, footY, position)
							if plan then
								me.leapReady = now + rng:NextNumber(3, 5)
								startLeap(plan)
								return true
							end
							return false
						end)() then
						-- (sprang)
					elseif tSpeed < 9 and not biteT and d < 9 and facing:Dot(want) > 0.9 and now > me.attackReady and math.abs(rise) < 3.5 and me.reachClear and (function()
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
						if not biteT and now > (me.biteReady or 0) and d < RUNBITE_REACH + math.min(speed, 30) * 0.05 and facing:Dot(want) > 0.86 and math.abs(rise) < 3.5 and me.reachClear then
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
							-- (round things in the way by a route - it follows it, asked for again as they move)
							hunt.go(aim, spd, dt, TURN_RUN)
							moving = true
						end
					end
				elseif state == "fight" or state == "maul" then
					-- its own side of them, a body length off (the head over them when they're down); far off it runs
					-- there, close it steps round, facing them
					-- (a big pride: if it isn't one of the few at them, it circles them a little further off)
					local keep = state == "maul" and MAUL_DIST or FIGHT_DIST
					local spot = slotPoint(tp, me.ringer and RING_DIST or keep)
					local toSpot = flatDist(spot, position)
					-- (too close - right on it, at its side, behind it: it whirls round to face them and backs off to strike
					-- - it never turns its back on them to get round)
					local close = not me.ringer and d < keep - 1.2
					-- (strikes only at someone on its level - not at the air under someone up out of its reach)
					local level = math.abs(tp.Y - 3 - position.Y) < 3.5
					if me.lungeLeft and me.lungeLeft > 0 then
						-- (the lunge: a quick dash in at them for the bite)
						me.lungeLeft -= dt
						facing = turnSafe(want, 6 * dt)
						speed = damp(speed, math.clamp((d - 3) * 9, 0, 20), 10, dt)
						moveFlat(facing, math.min(speed * dt, math.max(0, d - 2.5)))
						moving = true
					elseif (not me.reachClear or not level) and standing() then
						-- (something solid between them - a wall, a block - or they're up above it / down below it: it goes
						-- round to them by a route - or over, up or down to them, the leap)
						hunt.go(tp, math.clamp(tSpeed + 8, 12, 24), dt, TURN_RUN)
						moving = true
					elseif close and standing() and speed > 2 then
						-- (still coming on: it pulls up first - quickly, never into them, but no dead stop)
						speed = damp(speed, 0, 9, dt)
						moveFlat(facing, math.min(speed * dt, math.max(0, d - 2.5)))
					elseif close and standing() then
						speed = damp(speed, 0, 8, dt)
						me.backV = damp((me.backUntil and now < me.backUntil + 0.1) and me.backV or 0, BACK_SPEED, 10, dt)
						moveFlat(flatOf(position - tp), math.min(me.backV * dt, keep - 1 - d))
						me.backUntil = now + 0.15
					elseif toSpot > 1.5 then
						-- (never walks at them: it runs in, keeping up with them, or dashes round to its side)
						-- (braking as it gets there - no dead stop)
						hunt.go(spot, math.min(math.clamp(math.max(tSpeed + 4, toSpot * 4), 12, 24), tSpeed + math.sqrt(70 * toSpot)), dt, TURN_RUN)
						moving = true
					elseif toSpot > 0.5 and standing() and tSpeed < 3 then
						moveToward(spot, math.clamp(toSpot * 2, 1, 3), dt, TURN_RUN * 0.8)
						moving = true
					else
						speed = damp(speed, 0, 6, dt)
					end
					if (toSpot < 3 or close) and standing() and not (me.lungeLeft and me.lungeLeft > 0) then
						facing = turnSafe(want, (facing:Dot(want) < 0.5 and WHIRL_TURN or 5) * dt)
					end
					if state == "fight" then
						hunt.boldTick(target, dt)
					end
					if state == "fight" and hunt.boldOf(target.player) < WOLF.FIGHT_LEAVE and not biteT and not (me.lungeLeft and me.lungeLeft > 0) then
						hunt.startCircle()
					elseif state == "fight" then
						-- (snarling at them as it closes in and circles)
						if now > (me.growlAt or 0) then
							me.growlAt = now + rng:NextNumber(3, 7)
							hunt.sound(me.growlSound)
						end
						-- strikes, with a moment between: paw strikes and bites (the lioness: mostly the paw) - also while it
						-- backs off from someone too close
						local inReach = d <= keep + 0.6 and d >= keep - 2.2
						-- (someone keeping tucked in at its body - dodging round it: the twisting swat)
						me.closeFor = close and (me.closeFor or 0) + dt or math.max(0, (me.closeFor or 0) - dt)
						if not me.ringer and not biteT and now > me.attackReady and level and me.reachClear and me.closeFor > TWIST_AFTER and S.twist and clips[S.twist.clip] then
							me.attackReady = now + rng:NextNumber(FIGHT_COOL_MIN, FIGHT_COOL_MAX)
							me.closeFor = 0
							startAttack(S.twist)
						elseif not me.ringer and not biteT and now > me.attackReady and (toSpot < 2.5 or inReach) and level and me.reachClear and facing:Dot(want) > 0.85 and hunt.myTurn(target) then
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
						if not me.ringer and not mauT and now > (me.maulNext or 0) and (toSpot < 2.2 or (d <= keep + 0.4 and d >= keep - 2.2)) and level and me.reachClear and facing:Dot(want) > 0.8 then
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
				elseif state == "leap" then
					-- the leap: crouched, turned to them, it springs - up at someone out of its reach (the jaws snap on them at
					-- the top and drag them down), or down on someone below - and drops back to the ground by them
					local ph = me.leapPhase
					local function jawsOn()
						for _, bn in ipairs({ "Jaw_M", "Head_M", "Fingers1_R", "Fingers1_L" }) do
							local bone = allBones[bn]
							if bone and closestPartDistance(bone.TransformedWorldCFrame.Position, target.character) < LEAP_RADIUS then
								return true
							end
						end
						return false
					end
					local plan = me.leapPlanUsed or { reach = true }
					-- (where it's going: the landing spot, or them)
					local leapDir = plan.to and flatOf(plan.to - ((ph == "air" and me.leapFrom) or position)) or want
					if ph == "runup" then
						-- backs off a few strides from where it will land, facing them, for a run at it
						facing = turnSafe(want, WHIRL_TURN * dt)
						speed = damp(speed, 0, 8, dt)
						me.backV = damp(me.backV or 0, 8, 8, dt)
						local before = position
						moveFlat(flatOf(position - plan.to), me.backV * dt)
						me.backUntil = now + 0.15
						if flatDist(position, plan.to) >= RUNUP or stateTime > 1.3 or (stateTime > 0.3 and (position - before).Magnitude < 1e-3) then
							-- (from here: the leap worked out afresh - it has moved - then the crouch)
							local again = hunt.plan(tp, me.footY or (tp.Y - 3), position)
							if again then
								me.leapPlanUsed = again
								hunt.crouch()
							else
								me.leapReady = now + 0.6
								startFight()
							end
						end
					elseif ph == "crouch" then
						facing = turnSafe(leapDir, WHIRL_TURN * dt)
						speed = damp(speed, 0, 8, dt)
						if anim.name ~= "Attack2" then
							me.leapReady = now + 1
							startFight()
						elseif anim.t >= LEAP_LAUNCH_T then
							if math.abs(signedAngle(facing, leapDir)) < 0.35 and (plan.to or not down) then
								-- springs
								me.leapFrom = position
								me.leapT = 0
								me.airborne = true
								speed = 0
								action = "spring"
								if plan.to then
									-- a leap that lands: onto where they are, over the wall, down at them - its arc worked out
									-- now (the paws clear everything on the way), landing on them
									local ok, T, vy = hunt.arcClear(position, plan.to, plan.apex)
									if not ok then
										T, vy = plan.T, LEAP_GRAVITY * math.sqrt(2 * math.max(plan.apex - position.Y, 0.05) / LEAP_GRAVITY)
									end
									me.leapTo, me.leapDur, me.leapVy0 = plan.to, T, vy
									me.leapPhase = "air"
									snd.play("snarl")
									-- (knocked flat where they are - along the leap, a short push)
									me.leapPull, me.leapKnock = leapDir, 0.55
									if clips.Leap then
										-- the leap itself (made from wolf footage): push off the hind legs with the forelegs
										-- folded up, stretched out reaching ahead, forelegs reaching down for the landing with
										-- the hind legs swinging under - played along the arc
										playClip("Leap", 0, 0.08, 0)
									else
										anim.speed = math.clamp((LEAP_SNAP_T - anim.t) / (T * 0.85), 0.25, 1.4)
									end
								elseif (tp.Y - 3) - position.Y > 1 then
									-- up at them: the jaws reach them at the top of the leap
									local cx, cz = tp.X - want.X * LEAP_JAW_FWD, tp.Z - want.Z * LEAP_JAW_FWD
									if d < LEAP_JAW_FWD then
										cx, cz = position.X, position.Z
									end
									local cy = math.max(tp.Y - LEAP_JAW_UP, position.Y + 0.5)
									me.leapTo = Vector3.new(cx, cy, cz)
									me.leapDur = math.clamp(math.sqrt(2 * (cy - position.Y) / LEAP_GRAVITY) * 1.15, 0.32, 0.65)
									me.leapPhase = "rise"
									me.leapPull, me.leapKnock = -want, 1
									me.vy = 0
									anim.speed = (LEAP_SNAP_T - anim.t) / me.leapDur
								else
									-- down on them: out and down off the ledge
									me.leapPhase = "fall"
									me.vy = 9
									me.leapPull, me.leapKnock = want, 1
									anim.speed = 0.9
								end
							else
								-- (holds the crouch till it's round to them; too long, it gives it up)
								anim.speed = 0
								if stateTime > 1.4 + (plan.to and 1.3 or 0) or (down and not plan.to) then
									anim.speed = 1.15
									me.leapReady = now + 1
									startFight()
								end
							end
						end
					elseif ph == "air" then
						-- in the air: a true arc (up off its hind legs, over the top, down) onto the landing spot
						me.leapT += dt
						local T = me.leapDur
						-- (the push off the hind legs takes a moment: it gets up to speed over the first LEAP_PUSH s - the
						-- legs straightening - rather than all at once)
						local LEAP_PUSH = 0.12
						local tt = me.leapT
						local t = math.min(tt < LEAP_PUSH and (tt * tt / (2 * LEAP_PUSH)) or (tt - LEAP_PUSH / 2), T)
						local a, b = me.leapFrom, me.leapTo
						local y = a.Y + me.leapVy0 * t - 0.5 * LEAP_GRAVITY * t * t
						local s = t / T
						local p = Vector3.new(a.X + (b.X - a.X) * s, y, a.Z + (b.Z - a.Z) * s)
						me.vy = (p.Y - position.Y) / math.max(dt, 1e-3)
						position = p
						facing = turnSafe(leapDir, 4 * dt)
						if anim.name == "Leap" then
							anim.t, anim.speed = math.min(tt / (T + LEAP_PUSH / 2), 1), 0
						end
						-- (the body follows the arc, like a real wolf's leap: ~35 deg nose up off the hind legs, ~15 over
						-- the top, ~20 nose down onto the forepaws)
						me.leapPitch = math.clamp(math.atan2(me.leapVy0 - LEAP_GRAVITY * t, math.max(flatDist(a, b) / T, 4)) * 0.7, -0.38, 0.6)
						-- (coming down on them: the jaws / paws on them, or it lands right on them - standing or down)
						if not hitSent and s > 0.5 and (jawsOn() or (flatDist(tp, position) < 3.2 and math.abs(footY - position.Y) < 3)) then
							hitSent = true
							sendHit("pounce")
						end
						if s >= 1 then
							-- (is there still something there to land on?)
							local gy, gh = hunt.under(position + Vector3.new(0, 1.5, 0), 3.5)
							anim.speed = anim.name == "Leap" and 1.25 or 1.15
							if gy then
								position = Vector3.new(position.X, gy, position.Z)
								me.onPart = gh ~= nil and not gh.Instance:IsA("Terrain")
								me.airborne = false
								me.leapPhase = "land"
								me.leapT = 0
								me.leapPitch = 0
							else
								me.leapPhase = "fall"
								me.leapT = 0
							end
						end
					elseif ph == "rise" then
						me.leapT += dt
						local s = math.min(me.leapT / me.leapDur, 1)
						local L, C = me.leapFrom, me.leapTo
						-- (the push off the hind legs builds it up; it slows to the top)
						local e = smooth(s)
						local y = L.Y + (C.Y - L.Y) * e
						local flat = Vector3.new(L.X + (C.X - L.X) * e, 0, L.Z + (C.Z - L.Z) * e)
						me.vy = (y - position.Y) / math.max(dt, 1e-3)
						position = Vector3.new(flat.X, y, flat.Z)
						facing = turnSafe(want, 3 * dt)
						me.leapPitch = 0.5 * (1 - 0.6 * s)
						if not hitSent and s > 0.6 and jawsOn() then
							hitSent = true
							sendHit("pounce")
						end
						if s >= 1 then
							me.leapPhase = "fall"
							me.leapT = 0
							me.vy = 0
							anim.speed = 1.15
						end
					elseif ph == "fall" then
						me.leapT += dt
						me.vy -= LEAP_GRAVITY * dt
						-- (it drops onto them, steering a little their way as it comes down)
						local hv = want * math.clamp(d - 3, 0, 8)
						local stepH = hv * dt
						if stepH.Magnitude > 1e-3 and wallAhead(position, stepH.Unit, stepH.Magnitude + 2) then
							stepH = Vector3.zero
						end
						local nx, nz = position.X + stepH.X, position.Z + stepH.Z
						local dy = me.vy * dt
						dryParams.FilterDescendantsInstances = rayIgnore
						local hit = dy < 0 and workspace:Raycast(Vector3.new(nx, position.Y + 1, nz), Vector3.new(0, dy - 1, 0), dryParams)
						if (not hitSent) and me.leapT < 0.35 and jawsOn() then
							hitSent = true
							sendHit(down and "maul" or "pounce")
						end
						-- (nose down a little as it drops, level again for the landing)
						local above = position.Y - (groundAt(nx, nz, position.Y) or (position.Y - 10))
						me.leapPitch = above > 3 and math.max(-0.25, 0.2 - me.leapT * 1.8) or 0
						if hit then
							position = Vector3.new(nx, hit.Position.Y, nz)
							me.onPart = not hit.Instance:IsA("Terrain")
							me.airborne = false
							me.leapPhase = "land"
							me.leapT = 0
							me.leapPitch = 0
						elseif me.leapT > 4 then
							-- (nothing under it all this time: back where it sprang from)
							position = me.leapFrom
							me.airborne = false
							me.leapPhase = "land"
							me.leapT = 0
							me.leapPitch = 0
						else
							position = Vector3.new(nx, position.Y + dy, nz)
						end
					else
						-- landed: it gathers itself (the end of the lunge), turned to them, then goes on at them
						me.leapT += dt
						facing = turnSafe(want, 5 * dt)
						if not hitSent and plan.to and me.leapT < 0.3 and (jawsOn() or (flatDist(tp, position) < 3.2 and math.abs(footY - position.Y) < 3)) then
							hitSent = true
							sendHit("pounce")
						end
						if me.leapT > 0.3 then
							me.leapPitch = nil
						end
						if me.leapT > 0.35 and ((anim.name ~= "Attack2" and anim.name ~= "Leap") or (anim.name == "Attack2" and anim.t >= 1.3) or (anim.name == "Leap" and anim.t >= 1.42)) then
							me.leapPitch = nil
							me.leapReady = now + rng:NextNumber(LEAP_COOL_MIN, LEAP_COOL_MAX)
							me.perchFor = 0
							if down then
								startMaul()
							elseif d < FIGHT_RANGE + 2 then
								startFight()
							else
								startChase()
							end
						end
					end
				elseif state == "attack" then
					local a = curAttack
					-- keeps on them through the strike: turned to them (whirling round to them if they're at its side), moving
					-- with them (never through them)
					facing = turnSafe(want, (facing:Dot(want) < 0.5 and WHIRL_TURN or 6) * dt)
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
						-- (the twisting swat: anyone tucked in at its body)
						if not hitSent and a.near and d < a.near and math.abs(rise) < 3.5 and me.reachClear then
							hitSent = true
							sendHit(down and "maul" or a.kind)
						end
					end
					if anim.name ~= a.clip or anim.t >= a.stop then
						if giveUp then
							startWarn()
						elseif down or target.character:GetAttribute("Ragdolled") == true then
							startMaul()
						elseif d < FIGHT_RANGE + 2 and tSpeed < 9 and hunt.boldOf(target.player) >= WOLF.FIGHT_LEAVE then
							setState("fight", "square up")
						elseif tSpeed < 9 then
							hunt.startCircle()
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
			if S.roars and not me.roared and stateTime > 0.9 and speed < 3 and clips.Roar then
				me.roared = true
				if rng:NextNumber() < 0.5 then
					action = "roar"
					actionLeft = math.max(actionLeft, clips.Roar.length + 0.4)
					playClip("Roar", 1, 0.3, 0)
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
		elseif state == "howl" and me.howlSit then
			postureGoal = "sit"
		elseif state ~= "rest" then
			postureGoal = "stand"
		end
		updatePosture()
		local special = (state == "attack" and curAttack and anim.name == curAttack.clip) or (state == "leap" and (anim.name == "Attack2" or anim.name == "Leap")) or (anim.name == "Roar" and anim.t < clips.Roar.length - 0.25) or (anim.name == "Howl" and anim.t < clips.Howl.length - 0.25)
		if standing() and not special and state == "stalk" and clips.Stalk then
			-- (stalking: the low, slow walk - held still mid-step when it freezes)
			if not moving then
				speed = damp(speed, 0, 6, dt)
			end
			playClip("Stalk", speed > 0.3 and math.clamp(speed / S.walkGround, 0.4, 1.6) or 0, 0.4)
		elseif standing() and not special then
			if not moving then
				speed = damp(speed, 0, 6, dt)
			end
			-- (in a chase it goes straight into the gallop - no walk or trot on the way up to speed)
			if speed > 24 or (anim.name == "Sprint" and speed > 19) or (state == "chase" and speed > 2) then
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
		if me.leapPitch then
			-- (in the leap: nose up as it springs, level at the top, a little down as it drops)
			me.tiltUp = (Vector3.yAxis * math.cos(me.leapPitch) - facing * math.sin(me.leapPitch)).Unit
			me.tiltAt = nil
		elseif not me.tiltAt or (me.tiltAt - position).Magnitude > 0.05 or me.tiltFacing:Dot(facing) < 0.9995 then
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
		-- (never standing on air - 2026-11-21, user: "some of them are flying": a wolf placed a little above the ground, or
		-- with the ground gone from under it, used to stay up there - and a step down to the real ground was more than it
		-- may drop, so it ran along at that height. Now it drops onto the ground, falling; not in a leap; never down onto
		-- the floor under the island)
		if state ~= "leap" and not me.airborne then
			local g, gh = groundAt(position.X, position.Z, position.Y + 0.5)
			if g and position.Y - g > 0.05 and position.Y - g < 10 and not (me.homeOnTerrain and not me.onPart and gh and not gh.Instance:IsA("Terrain") and gh.Instance.Size.X * gh.Instance.Size.Z > 100000) then
				me.fallV = (me.fallV or 0) + LEAP_GRAVITY * dt
				position = Vector3.new(position.X, math.max(g, position.Y - me.fallV * dt), position.Z)
			else
				me.fallV = 0
			end
		end
		groundUp = groundUp:Lerp(me.tiltUp or Vector3.yAxis, 1 - math.exp(-(state == "leap" and 12 or 6) * dt))
		local up = groundUp.Unit
		local fwd = (facing - up * facing:Dot(up)).Unit
		position += Space.step(model, position, facing, dt) -- (not inside another animal - 2026-11-29: they walked into each other)
		-- (2026-12-03) never in anything built: a turn / push into a wall undone, head or horns in one - backs off (BuildCover)
		position, facing = require(game:GetService("ReplicatedStorage"):WaitForChild("BuildCover")).keep(model, position, facing, dt)
		fwd = (facing - up * facing:Dot(up)).Unit
		local frame = CFrame.fromMatrix(position, fwd:Cross(up), up, -fwd)
		-- (the height eases over bumps; along the ground it's exactly where it is - a sprinting lion mustn't trail; in the
		-- air it follows the leap closely, raised as it tips so neither end goes into the ground)
		local lift = 0
		if state == "leap" and (me.leapPitch or me.airborne) then
			lift = math.abs(up:Dot(facing)) * 3.6
		end
		renderPos = Vector3.new(position.X, damp(renderPos.Y, position.Y + lift, me.airborne and 40 or 16, dt), position.Z)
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
		-- (nor with someone up on its back: it gives under them)
		local solidNow = standing() and state ~= "chase" and state ~= "attack" and state ~= "fight" and state ~= "maul" and state ~= "leap" and not (me.riderUntil and now < me.riderUntil)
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
			local still = standing() and not GAITS[anim.name] and anim.name ~= "Attack" and anim.name ~= "Attack2" and anim.name ~= "Leap" and anim.name ~= "Stalk" and anim.name ~= "Swipe" and anim.name ~= "Roar" and anim.name ~= "Howl"
			-- (backing off from someone too close: stepping back)
			local backing = me.backUntil and now < me.backUntil
			local stepping = still and (legLayer.turnS > (legLayer.k > 0 and 0.08 or 0.2) or backing)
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
					legLayer.rate = damp(legLayer.rate or 0.5, backing and 1.15 or math.clamp(legLayer.turnS * 1.2, 0.5, 1.15), 3, dt)
					legLayer.t += dt * legLayer.rate * (backing and -1 or 1)
				end
				sampleClip(clips.Walk, legLayer.t, pose, legLayer.w, LEGS)
			end
		end
		-- the sitting howl: the howl clip's neck, head and jaw over the sitting pose (faded in, and out again as the howl
		-- ends - or if it's got up meanwhile)
		do
			local sh = me.sitHowl or me.sitHowlOut
			if sh then
				local on = me.sitHowl ~= nil and state == "howl" and posture == "sit"
				me.sitHowlW = damp(me.sitHowlW or 0, on and 1 or 0, on and 7 or 6, dt)
				if me.sitHowlW > 0.004 then
					sampleClip(clips.Howl, math.min(sh.t, clips.Howl.length), pose, me.sitHowlW, WOLF.HOWL_SIT)
				elseif not on then
					me.sitHowl, me.sitHowlOut, me.sitHowlW = nil, nil, 0
				end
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
		local agitated = state == "alert" or state == "chase" or state == "attack" or state == "fight" or state == "maul" or state == "warn" or state == "watch" or state == "leap" or state == "circle"
		agitW = damp(agitW, agitated and 1 or 0, agitated and 4 or 0.8, dt)
		local asleep = posture == "side" and not trans and state == "rest"
		local held = trans == nil and posture ~= "stand"

		-- where it looks: at someone it has noticed (or is after); otherwise about, now and then
		local lookAt = nil
		-- (leaping, its eyes stay on them - the head level and steady while the body tips)
		if state == "stalk" and me.stalkHidden and target then
			-- (stalking someone it can't see: its eyes on where they were - or looking about once it's there)
			if not me.lookAbout then
				lookAt = me.seenPos[target.player]
			end
		elseif target and target.root and (state == "alert" or state == "warn" or state == "fight" or state == "maul" or state == "watch" or state == "leap" or state == "stalk" or state == "circle") then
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
		headDownGoal = (state == "patrol" and action == "sniff") and 1 or 0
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
		local snarl = (state == "alert" or state == "fight" or state == "maul" or state == "warn" or (state == "circle" and target and target.root and flatDist(target.root.Position, position) < 14)) and 1 or 0
		snarlW, snarlV = spring(snarlW, snarlV, snarl, 20, 2.5, dt)
		local pant = (now < pantUntil or (midday() and not asleep and state == "rest")) and 1 or 0
		local mouthGoal = math.max(yawnCurve, snarl * 0.3, pant * 0.18, groomW * (0.1 + 0.08 * math.sin(clock * 14)))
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
		pitch += yawnHeadW * 0.35 - headDown * 0.6 - snarlW * 0.12
		pitch -= groomW * 0.3
		yaw -= groomW * 0.25
		rot("Neck_M", "side", pitch * 0.6)
		rot("Head_M", "side", pitch * 0.4 - groomW * (0.15 + 0.05 * math.sin(clock * 7)) + 0.52 * bReach + 0.19 * mReach)
		rot("Neck_M", "up", yaw * 0.6 + liftW * HEAD_LIFT)
		rot("Head_M", "up", yaw * 0.4)
		-- (the leap: jaws wide on the way up, snapped shut at the top)
		me.leapGape = damp(me.leapGape or 0, (state == "leap" and me.leapPhase == "rise") and 1 or 0, 14, dt)
		rot("Jaw_M", "side", math.max(mouthW, bGape * 1.15, mGape * 1.05, me.leapGape * 1.1) * YAWN_JAW)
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
		-- (and leaping: the tail goes up high - its counterbalance in the air)
		tailUpW, tailUpV = spring(tailUpW, tailUpV, ((state == "patrol" and action == "mark") or (state == "leap" and (me.airborne or me.leapPhase == "land"))) and 1 or 0, 16, 2, dt)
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

	-- the start: already resting where it was put (by day lying up, head up; asleep on its side at night)
	posture = night() and "side" or "sphinx"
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
			warn("WolfBrain: " .. m:GetFullName() .. ": " .. tostring(update))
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

for _, m in ipairs(CollectionService:GetTagged("Wolf")) do
	tryStart(m)
end
CollectionService:GetInstanceAddedSignal("Wolf"):Connect(tryStart)
CollectionService:GetInstanceRemovedSignal("Wolf"):Connect(stopLion)
-- (UPDATE 140: this screen takes the wolfs over - each starts again from where it is now, AnimalSync)
AnimalSync.onGain("Wolf", function()
	for m in pairs(running) do
		stopLion(m)
		AnimalSync.cleanLocal(m)
	end
	for _, m in ipairs(CollectionService:GetTagged("Wolf")) do
		tryStart(m)
	end
end)

-- (a wolf whose body streamed out stops; when it streams back in - or comes in late - it starts again)
local rescanAt = 2
local frame = 0
RunService.PreRender:Connect(function(dt)
	frame += 1
	rescanAt -= dt
	if rescanAt <= 0 then
		rescanAt = 2
		for _, m in ipairs(CollectionService:GetTagged("Wolf")) do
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
	local syncOwned = AnimalSync.owns("Wolf")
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
						warn("WolfBrain: " .. m:GetFullName() .. ": " .. tostring(err))
						stopLion(m)
					end
				end
			end
		end
	end
end)
