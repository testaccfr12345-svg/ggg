-- PigBrain: ONE client script that runs every pig in the game (CollectionService tag "Pig").
-- Put it in StarterPlayer > StarterPlayerScripts as a LocalScript. Each pig model (SKM_Pig_Animations) needs its PigClips
-- folder (baked clips); the server side is PigServer (the bite, the knock-down, the Hit event for weapons).
--
-- How a pig lives (from domestic / free-ranging pig research and footage):
--  * about half its day it rests, the rest it forages: grazing and rooting with its snout in the ground, the head
--    sweeping side to side, working forward a step at a time, the curly tail wagging; then it ambles on to another
--    patch, nose low. Pigs are sociable: several pigs keep together, forage near each other, lie down side by side.
--  * resting: it noses its spot over, kneels on its front legs, lowers its hind end and rolls half onto its side. It
--    has a bed in cover; it sleeps there all night (Lighting.ClockTime 20:00-5:30), next to the others if there are any.
--  * when it's warm it wallows in the shallows / mud at the water's edge, gets up, shakes, rubs on a tree; it drinks.
--  * senses: poor eyes (someone moving in the open within ~25 studs, still only ~8, crouching halves it, cover hides
--    you), good ears (running ~32, walking ~14, crouching ~4; half through a wall), a very good nose by the wind
--    (downwind ~55, across ~16, upwind ~5; workspace.GlobalWind, or a light breeze slowly swinging round).
--  * people: curious more than scared. Someone standing still or crouching nearby may get walked up to and sniffed (it
--    then puts up with them for a while). Someone coming at it, running, or walking right up: it gives an alarm grunt
--    and trots / runs off a short way (pigs don't run far: 28-42 studs, tiring after ~10 s), dodging sideways if
--    they're on its tail, then stops and looks back. It stays wary of them for FEAR_TIME s.
--  * cornered (nowhere to run, pushed about again and again) or hit (weapons fire model.Hit on the server): it stands
--    stiff, champing its jaws and grunting, then rushes in and lunges to bite (damage + a short knock-down, done by
--    the server), a couple of times if it was hit, then runs off.
--  * crouching (WalkSpeed 9 or less) makes you much harder to see and hear - not to smell.
-- (keeps its drawn body on the ground once it keeps still: asleep, lying, sitting, standing - AnimalGroundContact)
local GroundContact = require(game:GetService("ReplicatedStorage"):WaitForChild("AnimalGroundContact"))
-- (keeps out of every other animal's body, of any kind - AnimalSpace, 2026-11-29)
local Space = require(game:GetService("ReplicatedStorage"):WaitForChild("AnimalSpace"))
-- (shot from far away: it and its group run off and settle somewhere new - AnimalRelocate)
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

-- speeds (studs/s): an unhurried amble; a pig's run (~17 km/h) is short-lived - after RUN_STAMINA s it slows down
local WALK_SPEED = 3
local BRISK_SPEED = 4.2
local ROOT_STEP_SPEED = 0.8
local CURIOUS_SPEED = 2.4
local CHARGE_SPEED = 13
local FLEE_SPEED = 17
local TIRED_SPEED = 11
local RUN_STAMINA = 10
-- ground covered per second by each clip at its normal rate (measured on the planted hooves), so they don't slide
local WALK_GROUND = 1.9
local RUN_GROUND = 9.5
-- the clips' fastest rates (faster than this looks frantic: at a flat-out run the hooves slip a little)
local WALK_MAX = 2.2
local RUN_MAX = 1.85
-- turning (radians per second): pigs are nimble
local TURN_WALK = 2
local TURN_RUN = 4.5
-- other pigs: within HERD_RANGE they keep together (back to the nearest if it's further than REJOIN), at least
-- SPACING apart on their feet and SLEEP_SPACING lying side by side
local HERD_RANGE = 45
local REJOIN = 14
local SPACING = 3.5
local SLEEP_SPACING = 2.4
-- its senses (studs, see the top): eyes, ears, nose
local SEE_RANGE = 25
local SEE_STILL = 0.3
local SEE_CROUCH = 0.5
local SEE_BEHIND = 0.5
local HEAR_RUN, HEAR_WALK, HEAR_CROUCH = 32, 14, 4
local HEAR_KNOW = 5
local SMELL_DOWN, SMELL_SIDE, SMELL_UP = 55, 16, 5
-- a player at or below this WalkSpeed is crouching (the game's crouch is 8)
local CROUCH_SPEED = 9
-- once it knows you're there: closer than FLIGHT_ZONE it runs off (more if you come at it fast, run, or scared it
-- before); someone walking up within AVOID_RANGE it walks away from; someone still / crouching within CURIOUS_RANGE
-- it may come and sniff (then it puts up with them for TOLERATE s)
local FLIGHT_ZONE = 8
local AVOID_RANGE = 14
local CURIOUS_RANGE = 25
local TOLERATE = 40
-- someone right on its tail while it runs: a sharp cut to the side (at most every 1.3 s)
local DODGE_RANGE = 6
-- how far it wanders from where it was put (its bed, wallow and rubbing tree are found within this too)
local HOME_RANGE = 70
-- running off: a line this long, worked out with pathfinding; it runs until the person is SAFE_MIN-SAFE_MAX away
local FLEE_DIST = 25
local SAFE_MIN, SAFE_MAX = 28, 42
-- and it remembers them: for FEAR_TIME s it runs from them sooner, and won't settle with them within FEAR_ZONE
local FEAR_TIME = 30
local FEAR_ZONE = 20
-- after trouble it won't lie down while anyone is within WARY_DIST (until they've been off for WARY_CALM s)
local WARY_DIST = 30
local WARY_CALM = 6
-- the fight: the snout this close to the player's body is a bite; a rush gives up after CHARGE_GIVE_UP s; hit, it
-- bites BITE_BUDGET times (+1 each time it's hit again) before it runs off - cornered, once
local BITE_REACH = 1.4
local CHARGE_GIVE_UP = 3
local BITE_BUDGET = 2
-- the Attack clip (a lunge-bite): played from ATK_START; the jaws reach out between ATK_HIT0 and ATK_HIT1
local ATK_START = 0.1
local ATK_HIT0, ATK_HIT1 = 0.62, 0.92
-- the body: the snout and rump this far from its middle; the snout tip in the head bone's space
local NOSE = 2.45
local RUMP = 2.5
local SNOUT = Vector3.new(-0.652, 1.031, 0)
local rng = Random.new()

-- ============================================================================================
-- SOUNDS (2026-11-21, made with ElevenLabs - files in "Sounds/Pig"; ids are the uploaded Roblox audio,
-- "rbxassetid://0" = not uploaded yet: skipped). start / stop = the part of the file that is the sound (measured),
-- vol = loudness (vol * 0.5 is used), rate = played faster / slower. Soft oinks and snuffling while it roots, the
-- warning "woof" grunt, a squeal as it bolts, a scream when hit, champing jaws squared up, the bite, snoring asleep,
-- mud sloshing in its wallow.
-- ============================================================================================
local PIG_SOUNDS = {
	oink = {  },
	snuffle = {  },
	grunt = { { id = "rbxassetid://81933256638230", start = 0, stop = 0.44, vol = 10, rate = 0.9 }, { id = "rbxassetid://105361244163665", start = 0, stop = 0.36, vol = 13, rate = 0.9 } },
	squeal = {  },
	hurt = { { id = "rbxassetid://131955116084923", start = 0, stop = 0.76, vol = 5 }, { id = "rbxassetid://97251985305326", start = 0, stop = 0.44, vol = 4.5 }, { id = "rbxassetid://131260983661670", start = 0, stop = 0.48, vol = 5 } },
	champ = {  },
	bite = {  },
	snore = { { id = "rbxassetid://126387245334456", start = 0.16, stop = 1.82, vol = 10 }, { id = "rbxassetid://108379579231464", start = 0.24, stop = 1.86, vol = 12 } },
	mud = {  },
	inquire = { { id = "rbxassetid://81933256638230", start = 0, stop = 0.44, vol = 7 }, { id = "rbxassetid://105361244163665", start = 0, stop = 0.36, vol = 9 } },
	greet = { { id = "rbxassetid://81933256638230", start = 0, stop = 0.44, vol = 7 }, { id = "rbxassetid://105361244163665", start = 0, stop = 0.36, vol = 9 } },
	contact = { { id = "rbxassetid://81933256638230", start = 0, stop = 0.44, vol = 7, rate = 0.92 }, { id = "rbxassetid://105361244163665", start = 0, stop = 0.36, vol = 9, rate = 0.92 } },
}
-- how far each carries (studs)
local PIG_SOUND_RANGE = { oink = 40, snuffle = 22, grunt = 70, squeal = 110, hurt = 110, champ = 35, bite = 40, snore = 20, mud = 35, inquire = 40, greet = 45, contact = 45 }
-- the voice: one at a time (hurt > squeal > grunt > champ > oink > snuffle > snore); the bite and the mud go alongside
local PIG_VOICE = { hurt = 9, squeal = 8, grunt = 7, greet = 6, contact = 5, inquire = 5, champ = 4, oink = 3, snuffle = 2, snore = 1 }
local localPlayer = Players.LocalPlayer
local NpcThreats = require(game:GetService("ReplicatedStorage"):WaitForChild("NpcThreats")) -- (zombies / cavemen count as people - 2026-12-03)

local function damp(current, goal, sharpness, dt)
	return current + (goal - current) * (1 - math.exp(-sharpness * dt))
end

local function smooth(x)
	x = math.clamp(x, 0, 1)
	return x * x * (3 - 2 * x)
end

local function mix(a, b, k)
	return a + (b - a) * smooth(k)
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

-- night: 20:00 to 5:30 (the same as the other animals)
local function isNight()
	local h = Lighting.ClockTime
	return h >= 20 or h < 5.5
end

-- ============================================================================================
-- shared between all pigs
-- ============================================================================================
-- baked clips turned into CFrames once
local clipCache = {}
-- every running pig: { model, pos, facing, state, ... }
local herd = {}
-- alarm snorts other pigs hear: { pos = where, threat = from where, t = when, run = it bolted }
local alarms = {}
-- the pigs' own clock (seconds the brain has run)
local now = 0
-- camera shake when a bite lands on this player (one for all pigs)
local shakeTrauma = 0
if localPlayer and RunService.BindToRenderStep then
	RunService:BindToRenderStep("PigHitShake", Enum.RenderPriority.Camera.Value + 1, function(dt)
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

-- the knock-down from a bite (the server breaks the joints; this client, which owns the character, does the physics)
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
		local endAt = os.clock() + (typeof(duration) == "number" and duration or 2.5) + 3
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

-- the pigs' models and the players' characters, for rays (refreshed every second)
local rayIgnore = {}
local rayIgnoreAge = math.huge
local function refreshIgnore(dt)
	rayIgnoreAge += dt
	if rayIgnoreAge < 1 then
		return
	end
	rayIgnoreAge = 0
	table.clear(rayIgnore)
	for _, c in ipairs(herd) do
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
-- (seeing: leaves and bushes block the view even where you can walk through them)
local seeParams = RaycastParams.new()
seeParams.FilterType = Enum.RaycastFilterType.Exclude
seeParams.IgnoreWater = true
seeParams.RespectCanCollide = false

local function groundAt(x, z, fromY)
	dryParams.FilterDescendantsInstances = rayIgnore
	local hit = workspace:Raycast(Vector3.new(x, fromY + 3, z), Vector3.new(0, -14, 0), dryParams)
	if hit then
		return hit.Position.Y, hit
	end
	return nil, nil
end

local function waterDepth(x, z, fromY, g)
	wetParams.FilterDescendantsInstances = rayIgnore
	local hit = workspace:Raycast(Vector3.new(x, fromY + 8, z), Vector3.new(0, -18, 0), wetParams)
	if hit and hit.Material == Enum.Material.Water then
		return math.max(0, hit.Position.Y - g)
	end
	return 0
end

-- nothing solid between two points? (glass-clear parts don't count)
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

-- the wind (the way the air moves, flat): workspace.GlobalWind when it's set, else a light breeze slowly swinging round
local function windDir()
	local g = workspace.GlobalWind
	local flat = Vector3.new(g.X, 0, g.Z)
	if flat.Magnitude > 0.5 then
		return flat.Unit
	end
	local a = math.noise(now / 240, 3.7) * 4 + now / 900
	return Vector3.new(math.cos(a), 0, math.sin(a))
end

-- the players near a spot: their root, how fast they're coming at the spot, whether they're crouching / down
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
				local toward = d > 0.1 and flatV:Dot(flatOf(pos - root.Position)) or 0
				table.insert(list, {
					player = player,
					character = character,
					root = root,
					dist = d,
					approach = toward,
					speed = flatV.Magnitude,
					crouch = humanoid.WalkSpeed <= CROUCH_SPEED and flatV.Magnitude < 10,
					ragdolled = character:GetAttribute("Ragdolled") == true,
				})
			end
		end
	end
	-- zombies / cavemen: like a person walking / running at its own speed, never crouching (2026-12-03)
	for _, e in ipairs(NpcThreats.list()) do
		local d = flatDist(e.root.Position, pos)
		if d < range then
			local v = e.root.AssemblyLinearVelocity
			local flatV = Vector3.new(v.X, 0, v.Z)
			table.insert(list, { player = e.model, npc = true, character = e.model, root = e.root, dist = d, approach = d > 0.1 and flatV:Dot(flatOf(pos - e.root.Position)) or 0, speed = flatV.Magnitude, crouch = false, ragdolled = false })
		end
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

-- the neck and head (rooting while stepping takes these from the rooting clip and the legs from the walk)
local NECK = {
	Chest_M = 0.4, Neck_M = 1, Head_M = 1, Jaw_M = 1, Eye_L = 1, Eye_R = 1, Ear1_L = 1, Ear2_L = 1, Ear3_L = 1,
	Ear1_R = 1, Ear2_R = 1, Ear3_R = 1,
}
-- the legs (stepping round on the spot uses the walk on these only)
local LEGS = {}
for _, side in ipairs({ "L", "R" }) do
	for _, b in ipairs({ "Hip_", "Knee_", "Ankle_", "Toes1_", "Toes2_", "Toes3_", "Scapula_", "Shoulder_", "Elbow_", "Wrist_", "Fingers1_", "Fingers2_", "Fingers3_" }) do
		LEGS[b .. side] = 1
	end
end

-- ============================================================================================
-- one pig: everything below runs once per pig model; it returns the pig's per-frame update
-- ============================================================================================
local function startPig(model)
	local root = model:WaitForChild("pig_mesh", 10)
	if not root or not root:IsA("BasePart") then
		return nil
	end
	-- the mesh's middle is this far above its hooves
	local BODY_UP = root.Size.Y / 2
	local folder = model:WaitForChild("PigClips", 10)
	if not folder then
		return nil
	end

	-- every part of the model moves with the body (it's placed from the ground point under its middle). The body
	-- mesh is what players bump into (on its feet only); anything else doesn't collide.
	-- (These changes are made on this client only, nothing is added to the model.)
	local parts, offsets = {}, {}
	local solid = root
	local groundFrame = CFrame.new(root.Position - Vector3.new(0, BODY_UP, 0)) * root.CFrame.Rotation
	for _, p in ipairs(model:GetDescendants()) do
		if p:IsA("BasePart") then
			table.insert(parts, p)
			table.insert(offsets, groundFrame:ToObjectSpace(p.CFrame))
			p.Anchored = true
			if p ~= root then
				p.CanCollide = false
				p.CanTouch = false
				p.CanQuery = false
			end
		end
	end

	local allBones = {}
	for _, bone in ipairs(root:GetDescendants()) do
		if bone:IsA("Bone") then
			bone.Transform = CFrame.new()
			allBones[bone.Name] = bone
		end
	end
	-- each bone's axes (side = the pig's right, up, fwd = toward its tail) in that bone's own space
	local rig = {}
	for name, bone in pairs(allBones) do
		local rest = root.CFrame:ToObjectSpace(bone.WorldCFrame)
		rig[name] = {
			side = rest:VectorToObjectSpace(Vector3.xAxis),
			up = rest:VectorToObjectSpace(Vector3.yAxis),
			fwd = rest:VectorToObjectSpace(Vector3.zAxis),
		}
	end

	-- clips (shared between pigs)
	local clips = {}
	for _, ms in ipairs(folder:GetChildren()) do
		if ms:IsA("ModuleScript") then
			local ok, clip = pcall(require, ms)
			local key = ok and clip and (ms.Name .. "|" .. tostring(clip.length) .. "|" .. tostring(clip.frames))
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
	if not (clips.Idle and clips.Walk and clips.Run and clips.Eat and clips.Sleep and clips.SleepStand and clips.Attack) then
		warn("PigBrain: " .. model:GetFullName() .. " is missing clips in PigClips")
		return nil
	end

	local function sampleClip(clip, t, out, weight, only)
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
				if w >= 1 or not out[boneName] then
					out[boneName] = cf
				else
					out[boneName] = out[boneName]:Lerp(cf, w)
				end
			end
		end
	end

	-- the playing clip (with a crossfade from the last one) and a head layer on top (the rooting head while it steps
	-- or ambles along nose low)
	local anim = { name = "Idle", t = 0, speed = 1, prevName = nil, prevT = 0, prevSpeed = 1, fade = 1, fadeTime = 0.3 }
	local headLayer = { name = "Eat", t = 0, w = 0, k = 0, amt = 0, goal = 0 }
	-- stepping round on the spot: the walk on the legs only, as fast as it's turning
	local legLayer = { t = 0, w = 0, k = 0, lastFacing = nil }
	local function playClip(name, spd, fadeTime, startT)
		if anim.name == name and not startT then
			anim.speed = spd
			return
		end
		-- walk <-> gallop: the new gait starts in step with the old one (front legs matched), so the legs don't
		-- swing across while they blend; from stepping round on the spot into the walk: carries on the same step
		if not startT and (name == "Walk" or name == "Run") then
			if (anim.name == "Walk" or anim.name == "Run") and anim.name ~= name then
				local phase = (anim.t / clips[anim.name].length + (name == "Run" and 0.12 or -0.12)) % 1
				startT = phase * clips[name].length
			elseif name == "Walk" and legLayer.w > 0.05 then
				startT = legLayer.t % clips.Walk.length
			end
		end
		if anim.fade < 1 and anim.lastBase then
			-- still blending: the pose as it is now is what it blends from
			anim.frozen = table.clone(anim.lastBase)
		else
			anim.frozen = nil
		end
		anim.prevName, anim.prevT, anim.prevSpeed = anim.name, anim.t, anim.speed
		anim.name, anim.t, anim.speed = name, startT or 0, spd
		anim.fade, anim.fadeTime = 0, math.max(fadeTime, 0.01)
	end
	local function clipDone()
		local c = clips[anim.name]
		return not c.loop and ((anim.speed >= 0 and anim.t >= c.length) or (anim.speed < 0 and anim.t <= 0))
	end

	-- ============================================================================================
	-- where it starts: on the ground under it (with streaming, the terrain can come in late)
	-- ============================================================================================
	local start = root.Position - Vector3.new(0, BODY_UP, 0)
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
		local deadline = os.clock() + 20
		while os.clock() < deadline do
			local hit = workspace:Raycast(start + Vector3.new(0, 5, 0), Vector3.new(0, -40, 0), probe)
			if hit and hit.Position.Y > start.Y - 6 then
				start = Vector3.new(start.X, hit.Position.Y, start.Z)
				break
			end
			task.wait(0.3)
		end
	end
	local home = AnimalSync.home(model, start) -- (UPDATE 140: its home from its first start, on any screen)
	local position = start
	local facing = flatOf(root.CFrame.LookVector)
	local speed = 0
	local groundUp = Vector3.yAxis

	-- this pig in the shared list
	local me = { model = model, pos = position, facing = facing, state = "root", root = root, seen = setmetatable({}, { __mode = "k" }), restNeed = rng:NextNumber(0, 0.4), seed = rng:NextNumber(1, 99), sensedAt = setmetatable({}, { __mode = "k" }), sensedPos = setmetatable({}, { __mode = "k" }), sniffed = setmetatable({}, { __mode = "k" }) }
	table.insert(herd, me)

	-- ============================================================================================
	-- getting about: steps over the ground; it won't wade deeper than its belly, go up walls or off drops
	-- ============================================================================================
	local function tryStep(dir, dist)
		dryParams.FilterDescendantsInstances = rayIgnore
		-- something in front of its chest (a knee-high step it just steps up; chest-high is a wall)
		local wall = workspace:Raycast(position + Vector3.new(0, 1.5, 0), dir * (dist + NOSE + 0.1), dryParams)
		if wall and wall.Normal.Y < 0.45 then
			return false, wall.Normal
		end
		local nextP = position + dir * dist
		local g = groundAt(nextP.X, nextP.Z, position.Y)
		if not g then
			return false
		end
		local ahead = position + dir * (dist + NOSE - 0.5)
		local ga = groundAt(ahead.X, ahead.Z, position.Y) or g
		-- (wading into its wallow the snout goes on ahead into deeper water)
		if waterDepth(nextP.X, nextP.Z, position.Y, g) > 1 or waterDepth(ahead.X, ahead.Z, position.Y, ga) > (me.wade and 2.5 or 1.4) then
			return false
		end
		-- how steep the way ahead is over a stride (1.5 studs): up or down ~45 degrees (a knee-high step) is fine;
		-- scrambling (only when it's stuck) it takes a steeper bank. And not down off the land it lives on.
		local limit = now < (me.scrambleUntil or 0) and 2.6 or 1.3
		local stride = position + dir * math.max(dist, 1.5)
		local gs = groundAt(stride.X, stride.Z, position.Y) or g
		if math.abs(gs - position.Y) > limit or math.abs(g - position.Y) > limit or g < home.Y - 6 then
			return false
		end
		-- (2026-12-03, user: "no animals interfering") its body clear of anything built (BuildCover)
		do
			local blocked, wallN = require(game:GetService("ReplicatedStorage"):WaitForChild("BuildCover")).step(model, position, dir, nextP, facing)
			if blocked then
				return false, wallN
			end
		end
		position = Vector3.new(nextP.X, math.max(g, position.Y - 0.8), nextP.Z)
		return true
	end

	local function moveFlat(dir, dist)
		if dist <= 1e-4 then
			return true
		end
		local ok, normal = tryStep(dir, dist)
		if ok then
			return true
		end
		if normal then
			local n = Vector3.new(normal.X, 0, normal.Z)
			if n.Magnitude > 0.01 then
				n = n.Unit
				local along = dir - n * dir:Dot(n)
				if along.Magnitude > 0.3 and tryStep(along.Unit, dist * 0.7) then
					return true
				end
			end
		end
		return false
	end

	-- is the way ahead walkable for "dist" studs? (checked every 2.5 studs, so it agrees with real steps)
	local function pathClear(from, dir, dist)
		local saved = position
		position = from
		local ok = true
		local walked = 0
		while walked < dist do
			local step = math.min(2.5, dist - walked)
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

	-- walking toward a point (turning in an arc; on the spot only when it has to). Returns arrived, blocked
	local blockedFor = 0
	local detour, detourLeft = nil, 0
	local function moveToward(target, spd, dt, turnRate, keepPace)
		spd *= Relocate.limpFactor(model) -- (a leg shot: it limps - slower)
		local to = Vector3.new(target.X - position.X, 0, target.Z - position.Z)
		if to.Magnitude < 0.6 then
			if not keepPace then
				speed = damp(speed, 0, 6, dt)
			end
			return true, false
		end
		local want = to.Unit
		if detour and detourLeft > 0 then
			detourLeft -= dt
			want = detour
		end
		facing = turnToward(facing, want, (turnRate or TURN_WALK) * dt)
		local off = math.abs(signedAngle(facing, want))
		local goal
		if keepPace then
			-- running on: only a sharp turn slows it, and not by much
			goal = spd * (off > 1.4 and 0.55 or (off > 0.8 and 0.8 or 1))
			speed = damp(speed, goal, 5, dt)
		else
			goal = spd * (off > 1.2 and 0.25 or (off > 0.6 and 0.6 or 1))
			-- slows down to stop at the point
			goal = math.min(goal, math.max(0.8, to.Magnitude * 1.5))
			speed = damp(speed, goal, spd > 8 and 4 or 3, dt)
		end
		-- another pig right in front: slows down (over a step or two, no sudden stop)
		if not keepPace then
			for _, o in ipairs(herd) do
				if o ~= me and o.model.Parent then
					local rel = Vector3.new(o.pos.X - position.X, 0, o.pos.Z - position.Z)
					if rel.Magnitude < SPACING + 2 and rel.Magnitude > 0.1 and rel.Unit:Dot(facing) > 0.7 then
						speed = math.min(speed, damp(speed, 0.5, 5, dt))
					end
				end
			end
		end
		local stepLen = math.min(speed * dt, to.Magnitude)
		if moveFlat(facing, stepLen) then
			blockedFor = math.max(0, blockedFor - dt)
			return false, false
		end
		blockedFor += dt
		speed = damp(speed, 0, 8, dt)
		if blockedFor > 0.6 and not (detour and detourLeft > 0) then
			-- tries round it: the clearer side
			local best = nil
			for _, a in ipairs({ 0.7, -0.7, 1.3, -1.3, 2, -2 }) do
				local d = rotateFlat(want, a)
				if pathClear(position, d, 8) then
					best = d
					break
				end
			end
			if best then
				detour, detourLeft = best, 1.6
			end
			blockedFor = 0
		end
		return false, true
	end

	-- a spot about "dist" away, as close as it can to "dir", that it can walk to (or nil)
	local function findGoal(dir, dist, minDist)
		local best, bestScore = nil, -math.huge
		for k = 0, 15 do
			local d = rotateFlat(Vector3.xAxis, k * math.pi / 8)
			local _, walked, reached = pathClear(position, d, dist)
			if walked >= (minDist or dist * 0.6) then
				local score = d:Dot(dir) * 2 + walked / dist
				if score > bestScore then
					best, bestScore = reached, score
				end
			end
		end
		return best
	end

	local function escapeGoal(from, dist)
		local away = flatOf(position - from)
		local goal = findGoal(away, dist, math.min(18, dist * 0.6))
		if goal and flatOf(goal - position):Dot(away) > -0.2 then
			return goal
		end
		local best, bestScore = nil, -math.huge
		for k = 0, 15 do
			local d = rotateFlat(Vector3.xAxis, k * math.pi / 8)
			local _, walked, reached = pathClear(position, d, dist)
			if walked >= 6 then
				-- (going past them: well round to the side of them, not into them)
				local toThem = flatDist(position + d * math.min(walked, 8), from)
				local score = walked + d:Dot(away) * 6 + math.min(toThem, 6)
				if score > bestScore then
					best, bestScore = reached, score
				end
			end
		end
		return best
	end

	-- ============================================================================================
	-- its places, found once round where it was put (spread over a few frames): its bed (the most sheltered dry,
	-- flat spot), a wallow (knee-deep shallows, gently sloping) or else a spot to drink at the water's edge, and a
	-- tree trunk it can stand alongside to rub on
	-- ============================================================================================
	local sites = {}
	local surveyParams = RaycastParams.new()
	surveyParams.FilterType = Enum.RaycastFilterType.Exclude
	surveyParams.RespectCanCollide = false
	surveyParams.IgnoreWater = true
	-- (the same, only solid things: ground, and room to stand)
	local surveyDry = RaycastParams.new()
	surveyDry.FilterType = Enum.RaycastFilterType.Exclude
	surveyDry.RespectCanCollide = true
	surveyDry.IgnoreWater = true
	local function isGround(inst)
		return inst and (inst:IsA("Terrain") or (inst:IsA("BasePart") and inst.Size.X >= 30 and inst.Size.Z >= 30))
	end
	-- the ground well above / below its home height (the survey's own long ray)
	local function groundFar(x, z)
		local hit = workspace:Raycast(Vector3.new(x, home.Y + 20, z), Vector3.new(0, -45, 0), surveyDry)
		if hit and isGround(hit.Instance) then
			return hit.Position.Y, hit
		end
		return nil
	end
	local function dryFlat(x, z)
		local g, hit = groundFar(x, z)
		if not g or hit.Normal.Y < 0.85 or math.abs(g - home.Y) > 8 then
			return nil
		end
		for k = 0, 3 do
			local d = rotateFlat(Vector3.xAxis, k * math.pi / 2) * 3
			if waterDepth(x + d.X, z + d.Z, g, g) > 0 then
				return nil
			end
		end
		return Vector3.new(x, g, z)
	end
	local function coverAt(p)
		-- things round it within 9 studs at lying height, and leaves overhead
		local n = 0
		for k = 0, 11 do
			local d = rotateFlat(Vector3.xAxis, k * math.pi / 6)
			if workspace:Raycast(p + Vector3.new(0, 1.2, 0), d * 9, surveyParams) then
				n += 1
			end
		end
		if workspace:Raycast(p + Vector3.new(0, 2, 0), Vector3.new(0, 45, 0), surveyParams) then
			n += 3
		end
		return n
	end
	local function surveySites()
		local ignore = { model }
		for _, player in ipairs(Players:GetPlayers()) do
			if player.Character then
				table.insert(ignore, player.Character)
			end
		end
		for _, c in ipairs(herd) do
			table.insert(ignore, c.model)
		end
		surveyParams.FilterDescendantsInstances = ignore
		surveyDry.FilterDescendantsInstances = ignore
		-- the bed
		local best, bestScore = nil, -math.huge
		for ring = 1, 5 do
			for k = 0, 17 do
				local a = k * math.pi / 9 + ring * 0.41
				local r = ring * 7
				local spot = dryFlat(home.X + math.cos(a) * r, home.Z + math.sin(a) * r)
				if spot then
					local score = coverAt(spot) - r / 20
					if score > bestScore then
						best, bestScore = spot, score
					end
				end
			end
			task.wait() -- (survey)
		end
		sites.bed = best
		-- the water's edge: out from home in 48 directions until the water (stopping at a cliff or a wall)
		local wallow, drink = nil, nil
		local wd, dd = math.huge, math.huge
		for k = 0, 47 do
			local dir = rotateFlat(Vector3.xAxis, k * math.pi / 24)
			local lastY = home.Y
			local lastDry = nil
			for i = 1, 50 do
				local p = home + dir * (i * 1.5)
				local g, hit = groundFar(p.X, p.Z)
				if not g or math.abs(g - lastY) > 1.3 then
					break
				end
				lastY = g
				local depth = waterDepth(p.X, p.Z, g, g)
				if depth <= 0 then
					lastDry = Vector3.new(p.X, g, p.Z)
				else
					local dist = i * 1.5
					if depth <= 0.5 and lastDry and dist < dd and hit.Normal.Y > 0.6 then
						drink, dd = { stand = Vector3.new(p.X, g, p.Z), facing = dir }, dist
					end
					if depth >= 0.3 and depth <= 0.9 and hit.Normal.Y > 0.75 and lastDry and flatDist(lastDry, p) < 7 then
						if dist < wd then
							wallow, wd = { spot = Vector3.new(p.X, g, p.Z), shore = lastDry, facing = dir }, dist
						end
						break
					end
					if depth > 0.9 then
						break
					end
				end
			end
		end
		sites.wallow, sites.drink = wallow, drink
		task.wait() -- (survey)
		-- a trunk to rub on: bark within HOME_RANGE it can stand right alongside (on flat dry ground, room for its body)
		local op = OverlapParams.new()
		op.FilterType = Enum.RaycastFilterType.Exclude
		op.FilterDescendantsInstances = ignore
		local cands = {}
		for _, part in ipairs(workspace:GetPartBoundsInRadius(home, HOME_RANGE, op)) do
			local n = part.Name:lower()
			if (n:find("bark") or n:find("trunk")) and not n:find("liana") and not n:find("vine") then
				table.insert(cands, part)
			end
		end
		table.sort(cands, function(a, b)
			return flatDist(a.Position, home) < flatDist(b.Position, home)
		end)
		local include = RaycastParams.new()
		include.FilterType = Enum.RaycastFilterType.Include
		local rub, rd = nil, math.huge
		for ci = 1, math.min(#cands, 8) do
			local part = cands[ci]
			include.FilterDescendantsInstances = { part }
			local c = part.Position
			local R = math.max(part.Size.X, part.Size.Z) / 2 + 4
			for k = 0, 23 do
				local d = rotateFlat(Vector3.xAxis, k * math.pi / 12)
				for _, side in ipairs({ 0, -3, 3 }) do
					local o = Vector3.new(c.X, 0, c.Z) + d * R + d:Cross(Vector3.yAxis) * side
					local g = groundFar(o.X, o.Z)
					if g then
						local hit = workspace:Raycast(Vector3.new(o.X, g + 1.4, o.Z), -d * R * 1.3, include)
						local n = hit and Vector3.new(hit.Normal.X, 0, hit.Normal.Z)
						if n and n.Magnitude > 0.5 then
							n = n.Unit
							local stand = Vector3.new(hit.Position.X, 0, hit.Position.Z) + n * 1.05
							local gs = dryFlat(stand.X, stand.Z)
							if gs and math.abs(gs.Y - g) < 1.2 then
								local tangent = n:Cross(Vector3.yAxis)
								-- (room for its body along the trunk, both ways, and nothing in the way of its other flank)
								local room = true
								for _, v in ipairs({ tangent * 3.2, -tangent * 3.2, n * 2.2 }) do
									if workspace:Raycast(gs + Vector3.new(0, 1.4, 0), v, surveyDry) then
										room = false
									end
								end
								local dist = flatDist(gs, home)
								if room and dist < rd then
									rub, rd = { stand = gs, tangent = tangent, normal = n, trunk = part }, dist
								end
							end
						end
					end
				end
			end
			task.wait() -- (survey)
		end
		sites.rub = rub
		sites.done = true
	end
	task.spawn(surveySites)

	-- a walk to one of its places: a route worked out with pathfinding in the background (straight there meanwhile, or
	-- if there's none); and the long flight from danger, the same way
	local walkPath = PathfindingService:CreatePath({ AgentRadius = 1.5, AgentHeight = 4, AgentCanJump = false, AgentCanClimb = false, WaypointSpacing = 4, Costs = { Water = math.huge } })
	local route = { pts = nil, i = 1, busy = false, goal = nil, ask = 0 }
	local function planRoute(goal)
		route.goal, route.pts = goal, nil
		route.ask += 1
		if route.busy then
			return
		end
		route.busy = true
		task.spawn(function()
			local ask = route.ask
			local pts = nil
			local ok = pcall(function()
				walkPath:ComputeAsync(position + Vector3.new(0, 1, 0), route.goal + Vector3.new(0, 1, 0))
			end)
			if ok and walkPath.Status == Enum.PathStatus.Success then
				pts = {}
				for i, w in ipairs(walkPath:GetWaypoints()) do
					-- (never down onto the baseplate under the island)
					if w.Position.Y < home.Y - 8 then
						pts = nil
						break
					end
					pts[i] = w.Position
				end
			end
			route.busy = false
			if route.ask == ask then
				route.pts, route.i = pts, 2
			else
				planRoute(route.goal)
			end
		end)
	end
	local flight = { path = nil, i = 1, busy = false, from = nil, safe = 80, ask = 0 }
	local pathAgent = PathfindingService:CreatePath({ AgentRadius = 1.5, AgentHeight = 4, AgentCanJump = false, AgentCanClimb = false, WaypointSpacing = 4, Costs = { Water = math.huge } })

	-- ============================================================================================
	-- state
	-- ============================================================================================
	local state = "root"
	local stateTime = 0
	local action = "dig"
	local actionLeft = rng:NextNumber(2, 5)
	local boutLeft = rng:NextNumber(30, 80)
	local clock = rng:NextNumber(0, 100)
	local target = nil
	local threat = nil
	local foe = nil
	local lastProvoke = model:GetAttribute("AttackUntil")
	local hitSent = false
	local fleeGoal = nil
	-- how sure it is someone's there (0..1.5, per player; 0.6+ = it knows), and who it knew about last frame
	local aware = setmetatable({}, { __mode = "k" })
	local known = setmetatable({}, { __mode = "k" })
	-- the look: where the head turns (yaw/pitch, radians) and how much
	local lookYaw, lookPitch, lookW = 0, 0, 0
	local lookYawGoal, lookPitchGoal, lookWGoal = 0, 0, 0
	local chew = 0
	local earFlick = { L = 0, R = 0 }
	local renderPos = position
	local renderRot = root.CFrame.Rotation
	local lastFootPos = position
	local gaitVel = 0
	local strikeRemote = model:WaitForChild("Strike", 10)
	if strikeRemote and strikeRemote:IsA("RemoteEvent") and localPlayer then
		strikeRemote.OnClientEvent:Connect(onStrikeClient)
	end

	local function setState(s, a)
		state = s
		action = a or ""
		stateTime = 0
	end

	-- ---- sounds: a few ready Sound objects on the pig (loaded at the start, reused - they play on the exact frame)
	local snd = { pool = {}, voice = { untilT = 0 }, queue = {}, hitSeen = model:GetAttribute("AttackUntil"), nextOink = now + rng:NextNumber(2, 8), nextSnuffle = now + rng:NextNumber(4, 10), nextSnore = 0, nextMud = 0, nextChamp = 0, lastDo = "" }
	do
		local preload = {}
		for kind, list in pairs(PIG_SOUNDS) do
			snd.pool[kind] = {}
			local range = PIG_SOUND_RANGE[kind] or 40
			for _, e in ipairs(list) do
				if e.id and e.id ~= "rbxassetid://0" then
					local att = Instance.new("Attachment")
					att.Name = "Sound_" .. kind
					att.Parent = root
					local so = Instance.new("Sound")
					so.SoundId = e.id
					so.RollOffMode = Enum.RollOffMode.LinearSquare
					so.RollOffMinDistance = math.min(15, range * 0.25)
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
		local where = root.Position + facing * 1.5
		local cam = workspace.CurrentCamera
		if cam and (cam.CFrame.Position - where).Magnitude > (PIG_SOUND_RANGE[kind] or 40) then
			return
		end
		local prio = PIG_VOICE[kind]
		local v = snd.voice
		if prio and now < v.untilT + 0.1 then
			if v.snd and prio > (PIG_VOICE[v.kind] or 0) then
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
		so.PlaybackSpeed = (e.rate or 1) * rng:NextNumber(0.93, 1.07)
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
		local fadeT = math.min(0.3, length * 0.3)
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
	-- once a frame: what's due; the scream when hit; oinks and snuffling rooting; champing squared up; snoring asleep;
	-- the mud rolling in its wallow; a snuffle sniffing someone
	function snd.update(champing)
		for i = #snd.queue, 1, -1 do
			local q = snd.queue[i]
			if now >= q.t then
				table.remove(snd.queue, i)
				snd.play(q.kind, q.vol)
			end
		end
		local hb = model:GetAttribute("AttackUntil")
		if hb ~= snd.hitSeen then
			if typeof(hb) == "number" and (typeof(snd.hitSeen) ~= "number" or hb > snd.hitSeen) then
				snd.play("hurt")
			end
			snd.hitSeen = hb
		end
		if state == "root" or state == "stand" or state == "drink" or state == "rub" then
			if now >= snd.nextOink then
				snd.nextOink = now + rng:NextNumber(4, 10)
				snd.play("oink", rng:NextNumber(0.75, 1))
			end
			if state == "root" and now >= snd.nextSnuffle then
				snd.nextSnuffle = now + rng:NextNumber(5, 11)
				snd.play("snuffle", 0.9)
			end
		end
		if champing and now >= snd.nextChamp then
			snd.nextChamp = now + rng:NextNumber(1.4, 2.2)
			snd.play("champ")
		end
		if state == "lie" and action == "sleep" and now >= snd.nextSnore then
			snd.nextSnore = now + rng:NextNumber(3.2, 5)
			snd.play("snore", 0.8)
		end
		if state == "wallow" and action == "roll" and now >= snd.nextMud then
			snd.nextMud = now + rng:NextNumber(2.2, 3.6)
			snd.play("mud")
		end
		local doNow = state .. ":" .. action
		if doNow ~= snd.lastDo then
			-- (someone walking up: what real pigs do in a human-approach test - a short single grunt as it notices and
			-- checks them out, short quick grunts coming over to them, a long low grunt as it moves off)
			if state == "alert" and not snd.lastDo:find("^alert") and now >= (snd.nextInquire or 0) then
				snd.nextInquire = now + 6
				snd.play("inquire")
			elseif state == "curious" and action == "approach" then
				snd.play("greet")
			elseif state == "curious" then
				snd.play("snuffle")
				if rng:NextNumber() < 0.5 then
					snd.later(rng:NextNumber(0.9, 1.6), "greet", 0.85)
				end
			elseif state == "walk" and action == "avoid" then
				snd.play("contact")
			end
			snd.lastDo = doNow
		end
	end
	local function isDown()
		return state == "lie" or state == "lieDown" or state == "getUp"
	end
	-- the head's turn toward something (rel = where it is in the body's space); something right behind it: the head
	-- stays where it is (it can't look behind itself, and the head mustn't snap across)
	local function yawToward(rel, limit)
		local a = math.atan2(-rel.X, -rel.Z)
		if math.abs(a) > 2.3 then
			return math.clamp(lookYaw, -limit, limit)
		end
		return math.clamp(a, -limit, limit)
	end

	-- ============================================================================================
	-- its senses: how sure it is that each player is there, from what it sees, hears and smells. Returns the one it's
	-- most aware of (with .aware and .how = "see" / "hear" / "smell")
	-- ============================================================================================
	local function sense(list, dt)
		local asleep = state == "lie" and action == "sleep"
		local head = allBones.Head_M
		local eye = head and head.TransformedWorldCFrame.Position or (position + Vector3.new(0, BODY_UP * 1.3, 0))
		local wind = windDir()
		local best = nil
		local here = {}
		for _, q in ipairs(list) do
			-- (behind a wall / gate someone built: out of its senses - BuildCover, 2026-12-01)
			if require(game:GetService("ReplicatedStorage"):WaitForChild("BuildCover")).between(position + Vector3.new(0, 2, 0), q.root.Position) then
				continue
			end
			here[q.player] = true
			local a = aware[q.player] or 0
			local how = nil
			-- eyes: it sees movement; someone still or crouching it can barely make out; cover hides them
			local R = SEE_RANGE
			if q.speed < 1.5 then
				R *= SEE_STILL
			elseif q.speed > 18 then
				R *= 1.3
			end
			if q.crouch then
				R *= SEE_CROUCH
			end
			if facing:Dot(flatOf(q.root.Position - position)) < -0.8 then
				R *= SEE_BEHIND
			end
			if isNight() then
				R *= 0.8
			end
			local vis = 0
			if not asleep and q.dist < R then
				local hd = q.character:FindFirstChild("Head")
				for _, pt in ipairs({ hd and hd.Position or (q.root.Position + Vector3.new(0, 1.5, 0)), q.root.Position, q.root.Position - Vector3.new(0, 1.8, 0) }) do
					if lineClear(eye, pt) then
						vis += 1 / 3
					end
				end
			end
			local seen = vis > 0.1 and q.dist < R * vis ^ 1.5
			-- ears: footsteps (half as far through a wall), a bit less asleep
			local H = q.speed > 18 and HEAR_RUN or (q.speed > 2.5 and (q.crouch and HEAR_CROUCH or HEAR_WALK) or 0)
			if H > 0 and q.dist < H and vis < 0.1 and not lineClear(eye, q.root.Position) then
				H *= 0.5
			end
			if asleep then
				H *= 0.7
			end
			local heard = q.dist < H
			-- nose: the scent drifts downwind
			local down = flatOf(position - q.root.Position):Dot(wind)
			local S
			if down > 0 then
				S = SMELL_SIDE + (SMELL_DOWN - SMELL_SIDE) * math.clamp((down - 0.3) / 0.6, 0, 1)
			else
				S = SMELL_SIDE + (SMELL_UP - SMELL_SIDE) * math.clamp(-down / 0.6, 0, 1)
			end
			if asleep then
				S *= 0.6
			end
			local smelt = q.dist < S
			if seen then
				-- (far off it takes a moment to make them out; close, at once)
				local close = math.clamp(1 - q.dist / math.max(R, 1), 0, 1)
				a += dt * (0.8 + 6 * close * close) * math.max(vis, 0.34)
				how = "see"
			end
			if smelt and a < 1.2 then
				-- (a scent takes a few seconds to be sure of at the edge, a moment close by)
				local close = math.clamp(1 - q.dist / S, 0, 1)
				a = math.min(1.2, a + dt * (0.25 + 1.2 * close))
				how = how or "smell"
			end
			if heard then
				-- (a sound only says something's there; right on it, it knows)
				local cap = q.dist < HEAR_KNOW and 1.5 or 0.55
				if a < cap then
					a = math.min(cap, a + dt * (asleep and 1.6 or 1))
				end
				how = how or "hear"
			end
			if seen or smelt or heard then
				me.sensedAt[q.player], me.sensedPos[q.player] = now, q.root.Position
			else
				a -= dt * 0.12
			end
			-- (it only goes by what it's sensing now, or did a moment ago: out of its senses, it goes by where they were)
			q.fresh = now - (me.sensedAt[q.player] or -1e9) < 1.5
			q.lastPos = me.sensedPos[q.player] or q.root.Position
			a = math.clamp(a, 0, 1.5)
			aware[q.player] = a > 0 and a or nil
			q.aware, q.how, q.vis = a, how or "hear", vis
			if a > 0.12 and (not best or a > best.aware) then
				best = q
			end
		end
		for pl, a in pairs(aware) do
			if not here[pl] then
				a -= dt * 0.12
				aware[pl] = a > 0 and a or nil
				if a <= 0 then
					known[pl] = nil
				end
			end
		end
		return best
	end

	-- ============================================================================================
	-- the others: pigs keep together (forage near each other, lie down side by side, run off together)
	-- ============================================================================================
	local mates, nearest, nearestDist, centroid = {}, nil, math.huge, nil
	local herdCheck = 0
	local function readHerd()
		table.clear(mates)
		nearest, nearestDist = nil, math.huge
		local sum, count = Vector3.zero, 0
		for _, o in ipairs(herd) do
			if o ~= me and o.model.Parent then
				local d = flatDist(o.pos, position)
				if d < HERD_RANGE then
					table.insert(mates, o)
					sum += o.pos
					count += 1
				end
				if d < nearestDist then
					nearest, nearestDist = o, d
				end
			end
		end
		centroid = count > 0 and sum / count or nil
		me.alone = count == 0
	end
	-- how many of its mates are doing this
	local function share(what)
		if #mates == 0 then
			return 0
		end
		local n = 0
		for _, o in ipairs(mates) do
			if o.activity == what then
				n += 1
			end
		end
		return n / #mates
	end
	-- a spot beside a pig that's lying (side by side, facing the same way), or nil
	local function bedBeside()
		local spot, spotFacing = nil, nil
		for _, o in ipairs(mates) do
			if o.state == "lie" or o.state == "lieDown" then
				local right = o.facing:Cross(Vector3.yAxis)
				for _, side in ipairs({ 1, -1 }) do
					local sp = o.pos + right * side * SLEEP_SPACING
					local free = true
					for _, q in ipairs(herd) do
						if q ~= me and q ~= o and flatDist(q.pos, sp) < SLEEP_SPACING - 0.4 then
							free = false
						end
					end
					if free and (not spot or flatDist(sp, position) < flatDist(spot, position)) then
						spot, spotFacing = sp, o.facing
					end
				end
			end
		end
		return spot, spotFacing
	end

	-- ============================================================================================
	-- what it does
	-- ============================================================================================
	-- an alarm grunt the other pigs near it hear
	local function raiseAlarm(threatPos, running)
		table.insert(alarms, { pos = position, threat = threatPos, t = now, from = me, run = running })
		if #alarms > 20 then
			table.remove(alarms, 1)
		end
	end
	local function startRoot()
		setState("root", "dig")
		me.activity = "root"
		actionLeft = rng:NextNumber(3, 8)
		boutLeft = rng:NextNumber(40, 100)
		playClip("Eat", 1, 0.6)
	end
	local function startStand()
		setState("stand", "look")
		me.activity = "stand"
		boutLeft = rng:NextNumber(5, 12)
		playClip((clips.IdleLook and rng:NextNumber() < 0.6) and "IdleLook" or "Idle", 1, 0.6, 0)
	end
	-- something's there: stops, head up, ears forward, sniffing the air, turned to it
	local function startAlert(at, how)
		if state ~= "alert" then
			setState("alert", how == "smell" and "sniff" or "listen")
			me.knowT = 0
			actionLeft = rng:NextNumber(2, 5)
			if gaitVel < 1 then
				playClip("Idle", 1, 0.35)
			end
		end
		me.alertAt = at
	end
	local function startWalk(goal, spd, reason, useRoute)
		target = goal
		setState("walk", reason or "go")
		me.walkSpeed = spd
		me.useRoute = useRoute
		me.routeBlocked = 0
		route.pts = nil
		if useRoute then
			planRoute(goal)
		end
	end
	local function startLieDown()
		if me.wary and (me.nearDist or math.huge) < WARY_DIST then
			-- not with that person still about: stays on its feet
			startStand()
			return
		end
		-- noses its spot over first, then kneels on its front legs, lowers its hind end and rolls half onto its side
		setState("lieDown", "nose")
		me.activity = "lie"
		playClip("Eat", 1, 0.5)
	end
	local function startGetUp(fast)
		setState("getUp", "rise")
		playClip("SleepStand", fast and 1.7 or 1, fast and 0.25 or 0.45, 0)
	end
	-- the route for a run: pathfinding to a spot SAFE studs from the threat, tried in a fan of directions away from it;
	-- worked out in the background - meanwhile it runs along the best clear line
	local function planFlight(from)
		flight.from = from
		flight.ask += 1
		if flight.busy then
			return
		end
		flight.busy = true
		task.spawn(function()
			local ask = flight.ask
			local here = position
			local away = flatOf(here - from)
			local found = nil
			for _, a in ipairs({ 0, 0.45, -0.45, 0.9, -0.9, 1.4, -1.4, 2.1, -2.1 }) do
				local d = rotateFlat(away, a)
				local spot = from + d * flight.safe
				wetParams.FilterDescendantsInstances = rayIgnore
				local hit = workspace:Raycast(spot + Vector3.new(0, 80, 0), Vector3.new(0, -200, 0), wetParams)
				if hit and hit.Material ~= Enum.Material.Water and hit.Position.Y > home.Y - 5 and hit.Normal.Y > 0.6 then
					local ok = pcall(function()
						pathAgent:ComputeAsync(here + Vector3.new(0, 1, 0), hit.Position + Vector3.new(0, 1, 0))
					end)
					if ok and pathAgent.Status == Enum.PathStatus.Success then
						local wps = pathAgent:GetWaypoints()
						if #wps >= 2 then
							found = {}
							for i, w in ipairs(wps) do
								found[i] = w.Position
							end
							break
						end
					end
				end
				if flight.ask ~= ask then
					break
				end
			end
			flight.busy = false
			if found and state == "flee" then
				-- it joins the route at the point nearest where it is now and goes on from there
				local best, bestD = 1, math.huge
				for i, w in ipairs(found) do
					local d = flatDist(w, position)
					if d < bestD then
						best, bestD = i, d
					end
				end
				if bestD < 12 and best < #found then
					flight.path, flight.i = found, best + 1
				end
			end
			if flight.ask ~= ask and state == "flee" then
				planFlight(flight.from)
			end
		end)
	end
	-- off at a run (with an alarm grunt as it goes)
	local function startFlee(from, grunt)
		threat = from
		if isDown() then
			if state ~= "getUp" then
				startGetUp(true)
			end
			me.afterUp = "flee"
			return
		end
		-- (and it'll feed away from there for a while)
		me.avoidFrom, me.avoidUntil = from, now + 40
		local away = flatOf(position - from)
		fleeGoal = escapeGoal(from, FLEE_DIST) or (position + away * 15)
		me.safeDist = rng:NextNumber(SAFE_MIN, SAFE_MAX)
		flight.safe = me.safeDist + 6
		flight.path = nil
		me.replanT = 2
		planFlight(from)
		me.wade = false
		setState("flee", "run")
		if rng:NextNumber() < 0.5 then
			snd.later(rng:NextNumber(0.15, 0.4), "squeal")
		end
		me.activity = "flee"
		if grunt then
			me.snort = 1
			snd.play("grunt")
		end
		if speed < 3 and clips.IdleToRun and anim.name ~= "Run" then
			-- (the burst start)
			playClip("IdleToRun", 1, 0.12, 0)
		else
			playClip("Run", 1, 0.2)
		end
		raiseAlarm(from, true)
	end
	-- moves off at a brisk walk (false if there's nowhere to go)
	local function startAvoid(from)
		local goal = escapeGoal(from, rng:NextNumber(14, 24))
		if not goal then
			return false
		end
		threat = from
		me.avoidFrom, me.avoidUntil = from, now + 40
		startWalk(goal, BRISK_SPEED, "avoid", false)
		me.activity = "avoid"
		return true
	end
	-- a fight starts (or a fresh hit adds to it): hit, it bites BITE_BUDGET times; cornered, once
	local function beginFight(p, angry)
		if not (state == "threat" or state == "charge" or state == "bite") then
			me.landed, me.bites = 0, 0
			me.budget = angry and BITE_BUDGET or 1
		elseif angry then
			me.budget = (me.budget or 1) + 1
		end
		foe = p
		if angry then
			me.angry = true
		end
		me.wary, me.waryQuiet = true, 0
	end
	-- the fight's over: off it goes, and it remembers them
	local function endFight(from)
		me.angry = false
		me.landed, me.bites = 0, 0
		me.fearUntil = now + FEAR_TIME
		foe = nil
		startFlee(from, false)
	end
	-- the threat: stands stiff, squared up, head low, jaws champing, grunting
	local function startThreat(p)
		foe = p
		if isDown() then
			if state ~= "getUp" then
				startGetUp(true)
			end
			me.afterUp = "threat"
			return
		end
		setState("threat", "stare")
		me.activity = "angry"
		me.snortCool = rng:NextNumber(0.1, 0.5)
		if gaitVel < 1 then
			playClip("Idle", 1.4, 0.3, 0)
		end
		raiseAlarm(p.root.Position, false)
	end
	-- a short rush in
	local function startCharge()
		setState("charge", "run")
		hitSent = false
		if speed < 3 and clips.IdleToRun and anim.name ~= "Run" then
			playClip("IdleToRun", 1, 0.12, 0)
		else
			playClip("Run", 1, 0.2)
		end
	end
	-- the lunge-bite (the whole body: the head comes up and back, then it lunges forward, jaws open)
	local function startBite()
		hitSent = false
		setState("bite", "lunge")
		playClip("Attack", 1, 0.2, ATK_START)
	end
	-- the bite lands (only the player who was bitten reports it)
	local function sendBite(p)
		if hitSent then
			return
		end
		hitSent = true
		snd.play("bite")
		me.landed = (me.landed or 0) + 1
		if p.player == localPlayer then
			shakeTrauma = math.min(1, shakeTrauma + 0.6)
			if strikeRemote and strikeRemote:IsA("RemoteEvent") then
				-- (not through a wall / gate someone built - BuildCover, 2026-12-01)
				if require(game:GetService("ReplicatedStorage"):WaitForChild("BuildCover")).clear(position) then
					strikeRemote:FireServer("bite", facing)
				end
			end
		elseif p.player and p.player:IsA("Player") then
			-- (UPDATE 140: another player's - their own screen sends it, AnimalSync)
			if strikeRemote and strikeRemote:IsA("RemoteEvent") and require(game:GetService("ReplicatedStorage"):WaitForChild("BuildCover")).clear(position) then
				AnimalSync.strike(p.player, strikeRemote, "bite", facing)
			end
		elseif p.npc then
			NpcThreats.hit(model, p.character, 10, position, 1)
		end
	end
	-- after a bite: again if it's still angry and has bites left, else off
	local function afterBite()
		local tp = foe and foe.root
		local budget = me.budget or 1
		local d = tp and tp.Parent and flatDist(tp.Position, position) or math.huge
		if d < 15 and (me.landed or 0) < budget and (me.bites or 0) < budget + 1 and (me.angry or d < 5) then
			setState("threat", "stare")
			stateTime = me.angry and 0.3 or 0.8
		else
			endFight(tp and tp.Position or (position - facing * 5))
		end
	end
	-- curious: walks up to someone keeping still and sniffs them
	local function startCurious(p)
		foe = p
		setState("curious", "approach")
		me.activity = "curious"
		me.curiousCool = now + rng:NextNumber(40, 90)
	end

	-- next thing to do when a bout is over: mostly more foraging; resting often (in its bed, or beside another pig),
	-- now and then a wallow (then a rub on its tree), a drink, or standing a while. It tends to do what the others do.
	local function nextActivity()
		if isNight() then
			return "rest"
		end
		local w = {
			root = 0.5 + share("root") * 0.3,
			stand = 0.06,
			rest = 0.2 + me.restNeed * 0.5 + share("lie") * 0.4,
			wallow = (sites.wallow and now - (me.wallowedAt or -1e9) > 240) and 0.1 or 0,
			rub = (sites.rub and now - (me.rubbedAt or -1e9) > 150) and (me.muddy and 0.7 or 0.06) or 0,
			drink = (sites.drink and now - (me.drankAt or -1e9) > 240) and 0.07 or 0,
		}
		local order = { "root", "stand", "rest", "wallow", "rub", "drink" }
		local total = 0
		for _, k in ipairs(order) do
			total += w[k]
		end
		local r = rng:NextNumber() * total
		for _, k in ipairs(order) do
			r -= w[k]
			if r <= 0 then
				return k
			end
		end
		return "root"
	end
	-- there (or as near as it got)
	local function onArrive(kind)
		if kind == "bed" then
			local spot, f = bedBeside()
			if spot and flatDist(spot, position) > 1.5 and not me.bedRetry then
				-- (another's lying here already: beside it, the same way)
				me.bedRetry = true
				me.bedFacing = f
				startWalk(spot, WALK_SPEED, "bed", false)
			else
				me.bedRetry = nil
				startLieDown()
			end
		elseif kind == "wallow" and sites.wallow and flatDist(position, sites.wallow.shore) < 4 then
			setState("wallow", "in")
			snd.later(1.2, "mud", 0.8)
			me.activity = "wallow"
			me.wade = true
		elseif kind == "drink" and sites.drink and flatDist(position, sites.drink.stand) < 3 then
			setState("drink", "face")
			me.activity = "drink"
		elseif kind == "rub" and sites.rub and flatDist(position, sites.rub.stand) < 2.5 then
			setState("rub", "line")
			me.activity = "rub"
		elseif kind == "avoid" then
			-- far enough: stops and looks back
			startAlert(threat or (position - facing * 10), "hear")
			actionLeft = rng:NextNumber(2, 4)
		else
			startRoot()
		end
	end
	local function begin(kind)
		if isNight() then
			kind = "rest"
		end
		if kind == "root" then
			-- a fresh patch 10-28 studs on: with the others, away from trouble, not too far from home
			local dir = rotateFlat(facing, rng:NextNumber(-1.5, 1.5))
			if centroid and flatDist(centroid, position) > 5 then
				-- (with the others: toward where they are)
				dir = (dir + flatOf(centroid - position) * 3).Unit
			end
			if flatDist(position, home) > HOME_RANGE * 0.6 then
				dir = (dir + flatOf(home - position) * 1.5).Unit
			end
			if me.avoidFrom and now < (me.avoidUntil or 0) then
				dir = (dir + flatOf(position - me.avoidFrom) * 2).Unit
			end
			local goal = findGoal(dir, me.alone and rng:NextNumber(10, 28) or rng:NextNumber(6, 14), 5)
			if goal and flatDist(goal, position) > 4 then
				startWalk(goal, WALK_SPEED, "patch", false)
			else
				startRoot()
			end
		elseif kind == "stand" then
			startStand()
		elseif kind == "rest" then
			-- beside another pig that's lying down, else its own bed
			local spot, f = bedBeside()
			me.bedFacing = f
			if spot then
				if flatDist(position, spot) > 1.5 then
					startWalk(spot, WALK_SPEED, "bed", true)
				else
					startLieDown()
				end
			elseif not me.alone and nearest and nearestDist < REJOIN then
				-- with the others about (by day or night): lies down right here, near them - they'll come and lie beside it
				startLieDown()
			elseif sites.bed and flatDist(position, sites.bed) > 3 then
				startWalk(sites.bed, WALK_SPEED, "bed", true)
			else
				startLieDown()
			end
		else
			local s = sites[kind]
			if not s then
				startRoot()
				return
			end
			local at = kind == "wallow" and s.shore or s.stand
			if flatDist(at, position) < 1.5 then
				onArrive(kind)
			else
				startWalk(at, WALK_SPEED, kind, true)
			end
		end
	end

	-- ============================================================================================
	-- the per-frame update
	-- ============================================================================================
	local function update(dt)
		dt = math.min(dt, 0.35)
		clock += dt
		stateTime += dt
		local animDt = dt
		lookWGoal = 0
		headLayer.goal = 0
		local chewing, champ, sniffAir = false, false, false
		local near = playersNear(position, 100)
		local closest = near[1]
		me.nearDist = closest and closest.dist or math.huge
		local p = sense(near, dt)
		herdCheck -= dt
		if herdCheck <= 0 then
			herdCheck = 0.5
			readHerd()
		end

		-- touching it (anywhere along its body), it knows at once
		if closest and not closest.ragdolled then
			local rel = closest.root.Position - position
			local along = math.clamp(rel:Dot(facing), -RUMP, NOSE)
			if flatDist(closest.root.Position, position + facing * along) < 1.6 and math.abs(rel.Y) < 5 then
				aware[closest.player] = 1.5
				closest.aware, closest.how, closest.fresh = 1.5, "touch", true
				me.sensedAt[closest.player], me.sensedPos[closest.player] = now, closest.root.Position
				p = closest
			end
		end

		-- ----- hit by a player's weapon: it turns on them (far off: it runs) -----
		local untilNow = model:GetAttribute("AttackUntil")
		-- (shot from far off - this one or one of its group near it: its new home is a new place away from the shooter; it
		-- runs off (getting up first if it lies) and settles there - AnimalRelocate. Up close it reacts as before)
		local relocSpot, relocFrom = Relocate.claim(model, position)
		if relocSpot then
			home = Vector3.new(relocSpot.X, math.min(relocSpot.Y, position.Y), relocSpot.Z) -- (the floor for its steps: the lower of the two - a higher new home froze it, 2026-11-29)
			me.relocFrom = relocFrom
		end
		if me.relocFrom then
			if isDown() then
				if state ~= "getUp" then
					startGetUp(true)
				end
			elseif state ~= "getUp" then
				me.relocFrom = nil
				-- (its flee stops at once when the shooter is already far: it runs the whole way to its new home instead)
				startWalk(home, FLEE_SPEED, "relocate", false) -- (straight: the spot was picked with dry ground all the way)
			end
		end
		if untilNow ~= lastProvoke then
			lastProvoke = untilNow
			local id = model:GetAttribute("AttackTarget")
			local attacker = typeof(id) == "number" and Players:GetPlayerByUserId(id) or nil
			local character = attacker and attacker.Character
			local aroot = character and character:FindFirstChild("HumanoidRootPart")
			local farOff = aroot and typeof(untilNow) == "number" and workspace:GetServerTimeNow() < untilNow and Relocate.farHit(model, position, aroot.Position, untilNow)
			if aroot and typeof(untilNow) == "number" and workspace:GetServerTimeNow() < untilNow and not farOff then
				aware[attacker], known[attacker] = 1.5, true
				me.sniffed[attacker] = nil
				local who = { player = attacker, character = character, root = aroot }
				if flatDist(aroot.Position, position) < 15 then
					local fighting = state == "threat" or state == "charge" or state == "bite"
					beginFight(who, true)
					if not fighting then
						startThreat(who)
					end
				else
					me.fearUntil = now + FEAR_TIME
					startFlee(aroot.Position, true)
				end
			end
		end
		local engaged = state == "threat" or state == "charge" or state == "bite" or state == "flee"

		-- ----- another pig's alarm grunt: it runs with them, or looks up -----
		if not engaged and not (state == "walk" and action == "avoid") then
			for _, al in ipairs(alarms) do
				if al.from ~= me and now - al.t < 1.5 and flatDist(al.pos, position) < 40 and not me.seen[al] then
					me.seen[al] = true
					if al.run then
						startFlee(al.threat, false)
					elseif not isDown() then
						startAlert(al.threat, "hear")
					end
					break
				end
			end
			engaged = state == "flee"
		end

		-- ----- people -----
		if p and not p.ragdolled and not engaged and state ~= "curious" then
			local knows = p.aware >= 0.6
			local wasKnown = known[p.player]
			known[p.player] = knows or nil
			local from = p.fresh and p.root.Position or p.lastPos
			local scared = now < (me.fearUntil or 0)
			-- someone it has sniffed and got used to doesn't bother it - unless they run or come at it
			local tolerated = now < (me.sniffed[p.player] or -1e9) and p.speed < 18 and p.approach < 6
			if knows and not tolerated then
				me.wary, me.waryQuiet = true, 0
			end
			if tolerated then
				-- (carries on)
			elseif knows and not wasKnown and p.dist < 3.5 and not isDown() and p.speed > 4 then
				-- someone barging into it: a startled jump and off
				startFlee(from, true)
			elseif knows and isDown() then
				if state ~= "getUp" then
					-- awake and sure of them: up and off (close), or up to see (further)
					local close = p.dist < FLIGHT_ZONE * 1.5 or p.speed > 18
					startGetUp(close)
					me.afterUp = close and "flee" or "alert"
					threat = from
				end
			elseif knows and not p.fresh then
				-- it knows they're about but has lost them: watches where they were
				if state == "root" or state == "stand" or state == "drink" or state == "rub" or (state == "walk" and action ~= "avoid") then
					startAlert(from, "hear")
				end
			elseif knows and state ~= "wallow" then
				local zone = FLIGHT_ZONE
				if p.approach > 5 then
					zone += 6
				end
				if p.speed > 18 then
					zone += 6
				end
				if scared then
					zone += 8
				end
				if p.crouch then
					zone *= 0.75
				end
				if clock - (me.pushT or -100) > 30 then
					me.pushCount = 0
				end
				local calm = state == "root" or state == "stand" or state == "alert" or (state == "walk" and action ~= "avoid")
				if p.dist < zone or (p.approach > 6 and p.dist < zone * 1.6) then
					-- (pushed about by them again and again, right up close: it turns on them)
					if p.dist < 7 then
						me.pushCount = (me.pushCount or 0) + 1
						me.pushT = clock
					end
					if (me.pushCount or 0) >= 3 and p.dist < 6 then
						me.pushCount = 0
						beginFight(p, false)
						startThreat(p)
					else
						startFlee(from, true)
					end
				elseif (p.dist < AVOID_RANGE and p.approach > 1) or (scared and p.dist < FEAR_ZONE) then
					if not (state == "walk" and action == "avoid") and not startAvoid(from) then
						startFlee(from, true)
					end
				elseif calm and not scared and (p.speed < 3 or p.crouch) and p.dist < CURIOUS_RANGE and now > (me.curiousCool or 0) then
					-- someone keeping still nearby: it may come over and sniff them
					if rng:NextNumber() < 0.7 then
						startCurious(p)
					else
						me.curiousCool = now + rng:NextNumber(8, 15)
					end
				elseif state ~= "alert" and not (state == "walk" and action == "avoid") then
					startAlert(from, p.how)
				end
			elseif p.aware >= 0.15 then
				if state == "lie" then
					-- lifts its head and listens
					me.listen = 1.5
				elseif state == "root" or state == "stand" or state == "drink" or state == "rub" or (state == "walk" and action ~= "avoid") then
					startAlert(p.how == "smell" and (position - windDir() * 12) or from, p.how)
				end
			end
		end
		-- the wallow: someone it knows is about gets it up and out
		if state == "wallow" and p and not p.ragdolled and p.aware >= 0.6 and p.fresh and now > (me.sniffed[p.player] or -1e9) and action ~= "up" and action ~= "shake" then
			if action == "in" then
				me.wade = false
				startFlee(p.root.Position, true)
			else
				action = "up"
				me.rollGoal = 0
				playClip("SleepStand", 1.6, 0.25, 0)
				threat = p.root.Position
				me.afterWallow = "flee"
			end
		end

		-- after trouble: wary (no lying down) until nobody's been near for a while
		if me.wary then
			if closest and closest.dist < WARY_DIST then
				me.waryQuiet = 0
			else
				me.waryQuiet = (me.waryQuiet or 0) + dt
				if me.waryQuiet > WARY_CALM then
					me.wary = false
				end
			end
		end

		-- night: off to bed (beside another pig if one's lying already)
		if isNight() and (state == "root" or state == "stand" or (state == "walk" and (action == "patch" or action == "go" or action == "rejoin"))) and not (me.wary and me.nearDist < WARY_DIST) then
			begin("rest")
		end

		-- ============================================================================================
		-- states
		-- ============================================================================================
		if state == "root" then
			-- snout in the ground, grazing and rooting, the head sweeping; now and then a slow step on (head still down),
			-- or the head comes up a moment to look and listen
			boutLeft -= dt
			actionLeft -= dt
			if action == "dig" then
				chewing = true
				if anim.name ~= "Eat" and anim.name ~= "Walk" then
					playClip("Eat", 1, 0.6)
				end
				speed = damp(speed, 0, 6, dt)
				if actionLeft <= 0 then
					-- (working forward, near the others, near home and away from trouble)
					local dir = facing
					if centroid and flatDist(centroid, position) > 8 then
						dir = (dir + flatOf(centroid - position) * 1.2).Unit
					end
					if flatDist(position, home) > HOME_RANGE then
						dir = (dir + flatOf(home - position) * 2).Unit
					end
					if me.avoidFrom and now < (me.avoidUntil or 0) then
						dir = (dir + flatOf(position - me.avoidFrom) * 1.5).Unit
					end
					dir = rotateFlat(dir, rng:NextNumber(-0.7, 0.7))
					target = position + dir * rng:NextNumber(0.8, 2)
					action = "step"
					actionLeft = 4
				end
				me.liftCool = (me.liftCool or rng:NextNumber(20, 50)) - dt
				if me.liftCool <= 0 and action == "dig" then
					me.liftCool = now < (me.fearUntil or -1e9) + 60 and rng:NextNumber(10, 20) or rng:NextNumber(25, 60)
					action = "lift"
					actionLeft = rng:NextNumber(1.5, 3.5)
				end
			elseif action == "step" then
				headLayer.goal = 1
				local arrived, blocked = moveToward(target, ROOT_STEP_SPEED, dt, 1)
				if arrived or blocked or actionLeft <= 0 then
					action = "dig"
					actionLeft = rng:NextNumber(3, 8)
				end
			else
				speed = damp(speed, 0, 6, dt)
				if anim.name ~= "Idle" and anim.name ~= "Walk" then
					playClip("Idle", 1, 0.5)
				end
				sniffAir = true
				lookWGoal = 0.7
				lookYawGoal = math.noise(clock * 0.3, me.seed) * 0.6
				lookPitchGoal = 0.05
				if actionLeft <= 0 then
					action = "dig"
					actionLeft = rng:NextNumber(3, 8)
				end
			end
			if state == "root" and action == "dig" then
				if nearest and not me.alone and nearestDist > REJOIN then
					-- fallen behind the others: goes back to them
					startWalk(nearest.pos + flatOf(position - nearest.pos) * 5, WALK_SPEED, "rejoin", false)
				elseif boutLeft <= 0 then
					begin(nextActivity())
				elseif stateTime > 15 and share("lie") >= 0.5 and rng:NextNumber() < dt * 0.08 then
					-- the others are settling down: often joins them
					begin("rest")
				end
			end
		elseif state == "stand" then
			-- stands a while looking about, listening, sniffing the air
			speed = damp(speed, 0, 6, dt)
			boutLeft -= dt
			if anim.name ~= "IdleLook" then
				lookWGoal = 0.6
				lookYawGoal = math.noise(clock * 0.15, me.seed) * 0.7
				lookPitchGoal = 0.1
				sniffAir = math.noise(clock * 0.2, me.seed + 5) > 0.15
			end
			if boutLeft <= 0 then
				begin(nextActivity())
			end
		elseif state == "alert" then
			-- stopped, head up, ears forward, sniffing the air; the body comes round to face it
			speed = damp(speed, 0, 6, dt)
			if speed > 0.3 then
				moveFlat(facing, speed * dt)
			end
			local at = me.alertAt
			if p and p.aware >= 0.15 and not p.ragdolled then
				actionLeft = math.max(actionLeft, 1.2)
				at = (p.how == "smell" and p.aware < 0.6) and (position - windDir() * 12) or p.lastPos
				me.alertAt = at
				if p.aware >= 0.6 and p.fresh then
					me.knowT = (me.knowT or 0) + dt
				end
			end
			sniffAir = action == "sniff" or math.sin(stateTime * 1.3) > 0.3
			if at then
				local rel = root.CFrame:VectorToObjectSpace(at - (position + Vector3.new(0, 1.8, 0)))
				lookWGoal = 1
				lookYawGoal = yawToward(rel, 0.8)
				lookPitchGoal = math.clamp(math.atan2(rel.Y, Vector3.new(rel.X, 0, rel.Z).Magnitude), -0.3, 0.45)
				if math.abs(signedAngle(facing, flatOf(at - position))) > 0.5 then
					facing = turnToward(facing, flatOf(at - position), 1.6 * dt)
				end
			end
			actionLeft -= dt
			if (me.knowT or 0) > 6 and p then
				-- watched them a while: curious about them if they keep still, else used to them - back to feeding
				me.knowT = 0
				if (p.speed < 3 or p.crouch) and p.dist < CURIOUS_RANGE and now > (me.curiousCool or 0) and now > (me.fearUntil or 0) then
					startCurious(p)
				else
					me.sniffed[p.player] = now + TOLERATE * 0.5
					startRoot()
				end
			elseif actionLeft <= 0 then
				if now < (me.fearUntil or 0) and p and p.dist < SAFE_MAX and p.aware >= 0.3 then
					-- still wary of them: stays up, watching
					actionLeft = rng:NextNumber(2, 4)
				elseif me.avoidFrom and now < (me.avoidUntil or 0) then
					-- (moves on to feed somewhere else)
					begin("root")
				else
					startRoot()
				end
			end
		elseif state == "curious" then
			-- walks up slowly, nose out, stops a snout away and sniffs at them, then loses interest
			local tp = foe and foe.root
			local fp = foe and foe.player
			local q = nil
			for _, c in ipairs(near) do
				if c.player == fp then
					q = c
				end
			end
			if not tp or not tp.Parent or not q then
				startRoot()
			elseif q.speed > 18 or q.approach > 6 then
				-- they moved at it: a startled jump and off
				startFlee(tp.Position, true)
			else
				local rel = root.CFrame:VectorToObjectSpace(tp.Position - (position + Vector3.new(0, 1.8, 0)))
				lookWGoal = 1
				lookYawGoal = yawToward(rel, 0.8)
				if action == "approach" then
					local to = flatOf(tp.Position - position)
					lookPitchGoal = -0.05
					headLayer.goal = 0.3
					if flatDist(position + facing * NOSE, tp.Position) < 1.9 then
						action = "sniff"
						actionLeft = rng:NextNumber(3, 6)
					else
						moveToward(tp.Position - to * (NOSE + 1.1), CURIOUS_SPEED, dt, TURN_WALK)
					end
					if stateTime > 14 then
						startRoot()
					end
				else
					-- snout up at them, sniffing, ears forward
					speed = damp(speed, 0, 6, dt)
					sniffAir = true
					lookPitchGoal = math.clamp(math.atan2(rel.Y, Vector3.new(rel.X, 0, rel.Z).Magnitude), -0.2, 0.45)
					if math.abs(signedAngle(facing, flatOf(tp.Position - position))) > 0.4 then
						facing = turnToward(facing, flatOf(tp.Position - position), 1.5 * dt)
					end
					actionLeft -= dt
					if actionLeft <= 0 then
						-- (it knows them now: while they behave, being near them doesn't bother it)
						me.sniffed[fp] = now + TOLERATE
						foe = nil
						begin("root")
					end
				end
			end
		elseif state == "walk" then
			local spd = me.walkSpeed or WALK_SPEED
			if action == "avoid" and p and not p.ragdolled and p.aware >= 0.6 and p.fresh and (p.dist < 5 or (p.approach > 3 and p.dist < 9)) then
				-- they're following it right up: it runs
				startFlee(p.root.Position, true)
			else
				local goal = target
				local onRoute = false
				if me.useRoute then
					if route.pts then
						local wp = route.pts[route.i]
						while wp and route.i < #route.pts and flatDist(wp, position) < 2.2 do
							route.i += 1
							wp = route.pts[route.i]
						end
						if wp then
							goal = wp
							onRoute = route.i < #route.pts
						end
					elseif route.busy and stateTime < 3 then
						-- (a moment for its route)
						goal = nil
					end
				end
				local arrived, blocked = false, false
				if goal then
					arrived, blocked = moveToward(goal, spd, dt, TURN_WALK, onRoute)
					if goal ~= target then
						arrived = flatDist(target, position) < 1.2
					end
				else
					speed = damp(speed, 0, 5, dt)
				end
				if action == "avoid" and threat then
					-- glances back at what it's getting away from
					local rel = root.CFrame:VectorToObjectSpace(threat - position)
					lookWGoal = 0.6
					lookYawGoal = yawToward(rel, 0.7)
				else
					-- nose low as it goes
					headLayer.goal = 0.4
				end
				if action == "bed" and me.bedFacing then
					-- going to lie beside another: there once it's beside one that's lying
					for _, o in ipairs(mates) do
						if (o.state == "lie" or o.state == "lieDown") and flatDist(o.pos, position) < SLEEP_SPACING + 1 then
							arrived = true
						end
					end
				end
				if action == "rejoin" and nearest and nearestDist < REJOIN * 0.5 then
					arrived = true
				end
				if blocked and route.pts then
					me.routeBlocked = (me.routeBlocked or 0) + dt
					if me.routeBlocked > 2 then
						-- the route goes somewhere its legs can't: straight on instead (it works round things)
						route.pts = nil
						me.useRoute = false
					end
				end
				if arrived or (blocked and stateTime > 8) or stateTime > 60 then
					onArrive(action)
				end
			end
		elseif state == "wallow" then
			local s = sites.wallow
			if action == "in" then
				-- wades in, nose first
				headLayer.goal = 0.7
				local arrived, blocked = moveToward(s.spot, 1.4, dt, TURN_WALK)
				if arrived or (blocked and stateTime > 2) or stateTime > 10 then
					action = "kneel"
					stateTime = 0
					if clips.Kneel then
						playClip("Kneel", 1, 0.35, 0)
					else
						action = "down"
						playClip("SleepStand", -0.85, 0.4, clips.SleepStand.length)
					end
				end
			elseif action == "kneel" then
				speed = damp(speed, 0, 8, dt)
				if clipDone() then
					action = "down"
					playClip("SleepStand", -0.5, 0.9, 0.25)
				end
			elseif action == "down" then
				speed = damp(speed, 0, 8, dt)
				if clipDone() then
					action = "roll"
					stateTime = 0
					actionLeft = rng:NextNumber(10, 20)
					playClip("Sleep", 1, 0.5)
				end
			elseif action == "roll" then
				-- rolls over onto its side and back in the mud, resting between rolls
				speed = 0
				actionLeft -= dt
				local cyc = math.sin(stateTime * 0.8)
				me.rollGoal = (cyc > 0 and -1 or 0.4) * math.min(1, math.abs(cyc) * 1.6) * 0.45
				if actionLeft <= 0 then
					me.rollGoal = 0
					action = "up"
					playClip("SleepStand", 1, 0.45, 0)
				end
			elseif action == "up" then
				speed = 0
				if clipDone() then
					if me.afterWallow == "flee" then
						-- (disturbed: straight off, no shake)
						me.afterWallow = nil
						me.wade = false
						me.wallowedAt = now
						startFlee(threat or (position - facing * 10), true)
					else
						action = "shake"
						stateTime = 0
						playClip("Idle", 1, 0.3)
					end
				end
			else
				-- shakes the water and mud off, then walks out
				speed = 0
				if stateTime > 1.1 then
					me.wade = false
					me.wallowedAt = now
					me.muddy = true
					startWalk(s.shore, WALK_SPEED, "go", false)
				end
			end
		elseif state == "drink" then
			local s = sites.drink
			speed = damp(speed, 0, 6, dt)
			if action == "face" then
				facing = turnToward(facing, s.facing, 1.5 * dt)
				if math.abs(signedAngle(facing, s.facing)) < 0.12 or stateTime > 4 then
					action = "lap"
					stateTime = 0
					actionLeft = rng:NextNumber(5, 10)
					playClip("Eat", 0.6, 0.6)
				end
			else
				chewing = true
				actionLeft -= dt
				if actionLeft <= 0 then
					me.drankAt = now
					begin(nextActivity())
				end
			end
		elseif state == "rub" then
			local s = sites.rub
			speed = damp(speed, 0, 6, dt)
			if action == "line" then
				-- lines its flank up along the trunk (stepping round), nudging in beside it
				local want = facing:Dot(s.tangent) >= 0 and s.tangent or -s.tangent
				facing = turnToward(facing, want, 1.6 * dt)
				local off = Vector3.new(s.stand.X - position.X, 0, s.stand.Z - position.Z)
				if off.Magnitude > 0.05 and off.Magnitude < 3 then
					position += off.Unit * math.min(off.Magnitude, 1.2 * dt)
				end
				if (math.abs(signedAngle(facing, want)) < 0.1 and off.Magnitude < 0.3) or stateTime > 5 then
					action = "rub"
					stateTime = 0
					actionLeft = rng:NextNumber(6, 12)
					me.rubSide = facing:Cross(Vector3.yAxis):Dot(-s.normal) >= 0 and 1 or -1
					playClip("Idle", 1, 0.4)
				end
			else
				-- leans into the bark and scrubs back and forth along it, neck and head too
				actionLeft -= dt
				if actionLeft <= 0 then
					me.rubbedAt = now
					me.muddy = false
					begin(nextActivity())
				end
			end
		elseif state == "lieDown" then
			speed = damp(speed, 0, 8, dt)
			if action == "nose" then
				-- noses the spot over; beside another pig, turns the same way as it
				local aligned = true
				if me.bedFacing then
					facing = turnToward(facing, me.bedFacing, 1.4 * dt)
					aligned = math.abs(signedAngle(facing, me.bedFacing)) < 0.15
				end
				if stateTime > 2.2 and (aligned or stateTime > 5) then
					if clips.Kneel then
						-- down onto its front knees first
						action = "kneel"
						playClip("Kneel", 1, 0.35, 0)
					else
						action = "fold"
						playClip("SleepStand", -0.85, 0.4, clips.SleepStand.length)
					end
				end
			elseif action == "kneel" then
				if clipDone() then
					-- then the hind end down, and over onto its side (the get-up's start, backwards)
					action = "fold"
					playClip("SleepStand", -0.5, 0.9, 0.25)
				end
			elseif clipDone() then
				setState("lie", isNight() and "sleep" or "rest")
				playClip("Sleep", 1, 0.5)
				actionLeft = rng:NextNumber(20, 50)
				boutLeft = rng:NextNumber(60, 200)
			end
		elseif state == "lie" then
			-- lying half on its side: resting (ears flicking, lifting its head at a sound) or asleep; at night till morning
			speed = 0
			boutLeft -= dt
			actionLeft -= dt
			local night = isNight()
			if actionLeft <= 0 then
				action = (night or rng:NextNumber() < 0.6) and "sleep" or "rest"
				actionLeft = rng:NextNumber(20, 60)
			end
			anim.speed = action == "sleep" and 0.75 or 1
			me.listen = math.max(0, (me.listen or 0) - dt)
			if night then
				me.nightLie = true
				boutLeft = math.max(boutLeft, 5)
			else
				if me.nightLie then
					-- morning
					me.nightLie = false
					boutLeft = rng:NextNumber(3, 30)
				end
				-- (the others up and about: gets up too, after a while)
				local others = share("root") + share("flee")
				if boutLeft <= 0 or (others > 0.5 and stateTime > 40 and rng:NextNumber() < dt * 0.05) then
					startGetUp(false)
				end
			end
		elseif state == "getUp" then
			speed = 0
			if clipDone() then
				local after = me.afterUp
				me.afterUp = nil
				-- (on its feet now)
				setState("stand", "look")
				if after == "threat" and foe and foe.root and foe.root.Parent then
					setState("threat", "stare")
					stateTime = 0.6
					playClip("Idle", 1.4, 0.2)
				elseif after == "flee" then
					startFlee(threat or (position - facing * 10), true)
				elseif after == "alert" then
					startAlert(threat or (position - facing * 10), "hear")
				else
					begin("root")
				end
			end
		elseif state == "threat" then
			local tp = foe and foe.root
			if not tp or not tp.Parent then
				endFight(position - facing * 5)
			else
				speed = damp(speed, 0, 6, dt)
				if speed > 0.3 then
					moveFlat(facing, speed * dt)
				end
				local d = flatDist(tp.Position, position)
				facing = turnToward(facing, flatOf(tp.Position - position), (d < 10 and 3.5 or 1.8) * dt)
				local rel = root.CFrame:VectorToObjectSpace(tp.Position - (position + Vector3.new(0, 1.8, 0)))
				lookWGoal = 1
				lookYawGoal = yawToward(rel, 0.6)
				lookPitchGoal = -0.2
				champ = true
				me.snortCool = (me.snortCool or 1) - dt
				if me.snortCool <= 0 then
					me.snortCool = rng:NextNumber(0.9, 2)
					me.snort = 1
					snd.play("grunt")
				end
				local v = tp.AssemblyLinearVelocity
				local coming = Vector3.new(v.X, 0, v.Z):Dot(flatOf(position - tp.Position)) > 1.5
				local pressing = me.angry or d < 5 or (coming and d < 9)
				local squared = math.abs(signedAngle(facing, flatOf(tp.Position - position))) < 0.35
				if (me.landed or 0) >= (me.budget or 1) or (me.bites or 0) >= (me.budget or 1) + 1 then
					-- it's had its fight: it leaves them
					endFight(tp.Position)
				elseif foe.character and foe.character:GetAttribute("Ragdolled") then
					-- they're down: stands its ground grunting; goes again once they're up (if it's still angry)
					stateTime = math.min(stateTime, 0.5)
				elseif not pressing and stateTime > 2 then
					-- they've backed off: it moves off (and remembers them)
					me.fearUntil = now + FEAR_TIME
					foe = nil
					me.angry = false
					if not startAvoid(tp.Position) then
						startFlee(tp.Position, false)
					end
				elseif stateTime > (me.angry and 0.5 or 1.2) and pressing and squared then
					if flatDist(position + facing * NOSE, tp.Position) < 2.2 then
						startBite()
					else
						startCharge()
					end
				end
			end
		elseif state == "charge" then
			-- a short rush in at them
			local tp = foe and foe.root
			if not tp or not tp.Parent then
				endFight(position - facing * 5)
			else
				local v = tp.AssemblyLinearVelocity
				local aim = tp.Position + Vector3.new(v.X, 0, v.Z) * 0.25
				local _, blocked = moveToward(aim, CHARGE_SPEED, dt, TURN_RUN, true)
				local rel = root.CFrame:VectorToObjectSpace(tp.Position - (position + Vector3.new(0, 1.8, 0)))
				lookWGoal = 1
				lookYawGoal = yawToward(rel, 0.5)
				lookPitchGoal = -0.15
				local d = flatDist(position, tp.Position)
				if flatDist(position + facing * NOSE, tp.Position) < 2 + speed * 0.06 then
					startBite()
				elseif stateTime > CHARGE_GIVE_UP or d > 25 or (blocked and stateTime > 1.2) then
					-- (a charge that couldn't get to them counts too - it charged for ever at someone it couldn't reach, 2026-11-29)
					me.bites = (me.bites or 0) + 1
					if me.angry and d < 15 and (me.bites or 0) < (me.budget or 1) + 1 then
						setState("threat", "stare")
						stateTime = 0.4
					else
						endFight(tp.Position)
					end
				end
			end
		elseif state == "bite" then
			-- the lunge: it keeps pace with them through the wind-up, so a walking target doesn't just step out of reach
			local tp = foe and foe.root
			local at = anim.t
			if tp and tp.Parent and at < ATK_HIT1 then
				facing = turnToward(facing, flatOf(tp.Position - position), 3 * dt)
				-- (their own speed away from it, plus closing the gap)
				local v = tp.AssemblyLinearVelocity
				local gap = flatDist(position + facing * NOSE, tp.Position) - 1.6
				local goal = math.clamp(Vector3.new(v.X, 0, v.Z):Dot(facing) + gap * 3, 0, CHARGE_SPEED)
				speed = damp(speed, goal, 10, dt)
			else
				speed = damp(speed, 0, 5, dt)
			end
			if speed > 0.05 and not moveFlat(facing, speed * dt) then
				speed = 0
			end
			if tp and tp.Parent and not hitSent and at >= ATK_HIT0 and at <= ATK_HIT1 then
				local head = allBones.Head_M
				if head then
					local hc = head.TransformedWorldCFrame
					local reach = math.min(closestPartDistance(hc * SNOUT, foe.character), closestPartDistance(hc * (SNOUT * 0.5), foe.character))
					if reach < BITE_REACH then
						sendBite(foe)
					end
				end
			end
			if at >= clips.Attack.length - 0.03 then
				me.bites = (me.bites or 0) + 1
				afterBite()
			end
		elseif state == "flee" then
			-- runs until they're SAFE studs away: along its route (or straight away while the route is worked out); someone
			-- right on its tail gets dodged; after RUN_STAMINA s it tires
			local threatPos = (p and not p.ragdolled and p.aware >= 0.6 and p.fresh and p.root.Position) or threat or flight.from or (position - facing * 20)
			threat = threatPos
			if p and p.fresh and not p.ragdolled and p.dist < DODGE_RANGE and p.approach > 2 and now > (me.dodgeCool or 0) and action ~= "stop" then
				-- a sharp cut to the side
				me.dodgeCool = now + 1.3
				local away = flatOf(position - p.root.Position)
				local side = rng:NextNumber() < 0.5 and 1 or -1
				for _, s in ipairs({ side, -side }) do
					local _, walked, reached = pathClear(position, rotateFlat(away, 1.1 * s), 10)
					if walked >= 5 then
						fleeGoal = reached
						flight.path = nil
						me.dodgeUntil = now + 0.8
						me.replanT = 0.9
						break
					end
				end
			end
			local goal = fleeGoal
			if flight.path and now > (me.dodgeUntil or 0) then
				local wp = flight.path[flight.i]
				while wp and flatDist(wp, position) < 5 do
					flight.i += 1
					wp = flight.path[flight.i]
				end
				if wp then
					goal = wp
				else
					flight.path = nil
				end
			end
			local arrived, blocked
			if action == "stop" then
				blocked = not moveFlat(facing, speed * dt)
			else
				local spd = (me.runT or 0) > RUN_STAMINA and TIRED_SPEED or FLEE_SPEED
				arrived, blocked = moveToward(goal, spd, dt, TURN_RUN, true)
			end
			if blocked and flight.path then
				-- the route goes somewhere its legs can't: drop it, run the clear way, plan again
				me.routeBlocked = (me.routeBlocked or 0) + dt
				if me.routeBlocked > 0.8 then
					me.routeBlocked = 0
					flight.path = nil
					fleeGoal = escapeGoal(threatPos, FLEE_DIST) or fleeGoal
					planFlight(threatPos)
				end
			elseif not blocked then
				me.routeBlocked = 0
			end
			me.replanT = (me.replanT or 0) - dt
			if p and not p.ragdolled and p.fresh and p.dist < 35 and me.replanT <= 0 and (p.approach > 3 or not flight.path) then
				me.replanT = 2
				fleeGoal = escapeGoal(p.root.Position, FLEE_DIST) or fleeGoal
				planFlight(p.root.Position)
				if action == "stop" and p.approach > 3 then
					-- they're still coming: off again
					action = "run"
				end
			end
			local far = flatDist(threatPos, position)
			if action == "stop" then
				-- pulling up: run, trot, walk, stand
				speed = damp(speed, 0, 2.5, dt)
				if speed < 1.2 or blocked then
					startAlert(threatPos, "hear")
					actionLeft = rng:NextNumber(3, 6)
				end
			elseif far >= (me.safeDist or SAFE_MIN) and stateTime > 1.2 then
				-- far enough: pulls up, turns and looks back - and remembers them
				me.fearUntil = now + FEAR_TIME
				flight.path = nil
				action = "stop"
			elseif not flight.path and (arrived or (blocked and stateTime > 0.8) or stateTime > 12) then
				-- at the end of its line but they're not far enough off yet: on again from here
				local g = escapeGoal(threatPos, FLEE_DIST)
				if g and flatDist(g, position) > 5 then
					fleeGoal = g
					stateTime = math.min(stateTime, 2)
					planFlight(threatPos)
				elseif p and p.dist < 5 and not p.ragdolled then
					-- cornered: it turns on them
					beginFight(p, false)
					startThreat(p)
				else
					me.fearUntil = now + FEAR_TIME
					startAlert(threatPos, "hear")
					actionLeft = rng:NextNumber(3, 6)
				end
			end
		end

		do
			local tryingToMove = state == "walk" or state == "flee" or state == "charge" or (state == "root" and action == "step") or (state == "wallow" and action == "in") or (state == "curious" and action == "approach")
			me.progT = (me.progT or 0) + dt
			-- (only being blocked counts: slowing down to arrive isn't being stuck)
			me.blkMax = math.max(me.blkMax or 0, blockedFor)
			if me.progT >= 1.2 then
				local moved = flatDist(position, me.progPos or position)
				local wasBlocked = me.blkMax > 0.2
				me.progT, me.progPos, me.blkMax = 0, position, 0
				if tryingToMove and moved < 1 and wasBlocked then
					-- stuck twice running at the same spot: it scrambles out (a steeper bank allowed for a moment)
					if me.stuckPos and flatDist(me.stuckPos, position) < 2 then
						me.scrambleUntil = now + 2.5
					end
					me.stuckPos = position
					if state == "root" then
						action = "dig"
						actionLeft = rng:NextNumber(3, 8)
					elseif state == "charge" then
						me.bites = (me.bites or 0) + 1
						setState("threat", "stare")
						stateTime = 0.5
					elseif state == "curious" then
						startRoot()
					elseif state == "wallow" then
						action = "kneel"
						stateTime = 0
						if clips.Kneel then
							playClip("Kneel", 1, 0.35, 0)
						else
							action = "down"
							playClip("SleepStand", -0.85, 0.4, clips.SleepStand.length)
						end
					elseif state == "flee" then
						local from = (p and p.dist < 25) and p.root.Position or (position + facing * 6)
						local g = escapeGoal(from, FLEE_DIST)
						if g then
							fleeGoal = g
							stateTime = 0
						end
					elseif state == "walk" and stateTime > 4 then
						onArrive(action)
					end
				end
			end
		end

		-- tired legs: the need to lie down; the run's stamina comes back walking about
		if state == "lie" then
			me.restNeed = math.max(0, me.restNeed - dt / 150)
		else
			me.restNeed = math.min(1.2, me.restNeed + dt / 300)
		end
		if state == "flee" or state == "charge" then
			me.runT = (me.runT or 0) + dt
		else
			me.runT = math.max(0, (me.runT or 0) - dt * 0.5)
		end

		-- keeps its distance from other pigs (close beside one lying, going to bed)
		local spacing = ((state == "walk" and action == "bed") or isNight()) and SLEEP_SPACING or SPACING
		if state ~= "lie" and state ~= "lieDown" and state ~= "getUp" and state ~= "bite" and state ~= "wallow" and state ~= "rub" then
			for _, o in ipairs(herd) do
				if o ~= me and o.model.Parent then
					local off = Vector3.new(position.X - o.pos.X, 0, position.Z - o.pos.Z)
					if off.Magnitude < spacing and math.abs(o.pos.Y - position.Y) < 5 then
						local away = off.Magnitude > 0.05 and off.Unit or rotateFlat(Vector3.xAxis, rng:NextNumber(0, 6.28))
						moveFlat(away, math.min(spacing - off.Magnitude, 2.5 * dt))
					end
				end
			end
		end

		-- ground under it, and the body tipped to the slope (front and hind hooves)
		do
			local g = groundAt(position.X, position.Z, position.Y)
			if g and math.abs(position.Y - g) < 4 then
				position = Vector3.new(position.X, damp(position.Y, g, 12, dt), position.Z)
			end
			local f = position + facing * 1.8
			local b = position - facing * 1.8
			local gf = groundAt(f.X, f.Z, position.Y) or position.Y
			local gb = groundAt(b.X, b.Z, position.Y) or position.Y
			local right = facing:Cross(Vector3.yAxis)
			local l = position - right * 0.6
			local r = position + right * 0.6
			local gl = groundAt(l.X, l.Z, position.Y) or position.Y
			local gr = groundAt(r.X, r.Z, position.Y) or position.Y
			local pitch = math.clamp(math.atan2(gf - gb, 3.6), -0.35, 0.35)
			local roll = math.clamp(math.atan2(gr - gl, 1.2), -0.2, 0.2) * 0.6
			local up = CFrame.fromAxisAngle(right, pitch) * CFrame.fromAxisAngle(facing, -roll)
			groundUp = groundUp:Lerp(up:VectorToWorldSpace(Vector3.yAxis), math.min(1, dt * 5)).Unit
		end

		-- the walk/run clip runs with how fast it really goes (no sliding hooves)
		local moved = Vector3.new(position.X - lastFootPos.X, 0, position.Z - lastFootPos.Z)
		lastFootPos = position
		gaitVel = damp(gaitVel, moved.Magnitude / math.max(dt, 1e-3), 10, dt)
		if state == "charge" or (state == "flee" and action ~= "stop") then
			if anim.name == "IdleToRun" and not clipDone() then
				-- (the burst start plays out)
			elseif anim.name ~= "Run" then
				playClip("Run", 1, anim.name == "IdleToRun" and 0.08 or 0.2)
			end
			if anim.name == "Run" then
				anim.speed = math.clamp(math.max(gaitVel, 6) / RUN_GROUND, 0.6, RUN_MAX)
			end
		elseif not (state == "bite" or isDown() or (state == "wallow" and action ~= "in" and action ~= "shake")) then
			local moving = state == "walk" or (state == "root" and action == "step") or (state == "wallow" and action == "in") or (state == "curious" and action == "approach") or gaitVel > 1 or anim.name == "Walk" or anim.name == "Run"
			if moving then
				local running = anim.name == "Run"
				local walking = anim.name == "Walk"
				if gaitVel > (running and WALK_GROUND * 1.6 or WALK_GROUND * WALK_MAX) then
					if anim.name ~= "Run" then
						playClip("Run", 1, 0.3)
					end
					anim.speed = math.clamp(gaitVel / RUN_GROUND, 0.45, RUN_MAX)
				elseif (state == "root" and action == "step") or gaitVel > (walking and 0.15 or 0.4) then
					if anim.name ~= "Walk" then
						playClip("Walk", 1, anim.name == "Eat" and 0.6 or 0.4)
					end
					anim.speed = math.clamp(gaitVel / WALK_GROUND, 0.25, WALK_MAX)
				elseif anim.name == "Walk" or anim.name == "Run" then
					local still = ((state == "root" and action ~= "lift") or (state == "drink" and action == "lap")) and "Eat" or "Idle"
					playClip(still, state == "threat" and 1.4 or 1, 0.4)
				end
			end
			if state == "threat" and anim.name == "Idle" then
				-- (squared up: breathing hard)
				anim.speed = 1.4
			end
		end

		-- ============================================================================================
		-- the body
		-- ============================================================================================
		local up = groundUp
		local fwd = (facing - up * facing:Dot(up)).Unit
		position += Space.step(model, position, facing, dt) -- (not inside another animal - 2026-11-29: they walked into each other)
		-- (2026-12-03) never in anything built: a turn / push into a wall undone, head or horns in one - backs off (BuildCover)
		position, facing = require(game:GetService("ReplicatedStorage"):WaitForChild("BuildCover")).keep(model, position, facing, dt)
		fwd = (facing - up * facing:Dot(up)).Unit
		local frame = CFrame.fromMatrix(position, fwd:Cross(up), up, -fwd)
		-- leaning on a trunk and scrubbing along it, rolling in the mud, shaking it off: a roll about its length and a
		-- small shift
		me.rubK = math.clamp((me.rubK or 0) + ((state == "rub" and action == "rub") and 1.5 or -2) * dt, 0, 1)
		local rubW = smooth(me.rubK)
		local shakeW = (state == "wallow" and action == "shake") and math.sin(math.clamp(stateTime / 1.1, 0, 1) * math.pi) or 0
		me.roll = damp(me.roll or 0, (state == "wallow" and action == "roll") and (me.rollGoal or 0) or 0, 2.5, dt)
		local roll = me.roll + rubW * 0.09 * (me.rubSide or 1) + math.sin(clock * 38) * 0.1 * shakeW
		local scrub = rubW * math.sin(clock * 4.2) * 0.28
		local inward = rubW * 0.08 * (me.rubSide or 1)
		renderPos = renderPos:Lerp(position, 1 - math.exp(-18 * dt))
		renderRot = renderRot:Lerp(frame.Rotation, 1 - math.exp(-10 * dt))
		local rootCF = (CFrame.new(renderPos) * renderRot * CFrame.new(inward, 0, -scrub) * CFrame.Angles(0, 0, -roll)) + Vector3.yAxis * GroundContact.offset(model)
		local cfs = table.create(#parts)
		for i, part in ipairs(parts) do
			cfs[i] = rootCF * offsets[i]
		end
		workspace:BulkMoveTo(parts, cfs, Enum.BulkMoveMode.FireCFrameChanged)
		local solidNow = not isDown() and state ~= "wallow" and state ~= "charge" and state ~= "bite"
		if solid and solid.CanCollide ~= solidNow then
			solid.CanCollide = solidNow
		end
		me.pos = position
		me.facing = facing
		me.state = state

		-- ============================================================================================
		-- the pose: clips, then the little things that make it look alive
		-- ============================================================================================
		anim.t += animDt * anim.speed
		anim.prevT += animDt * anim.prevSpeed
		anim.fade = math.min(1, anim.fade + animDt / anim.fadeTime)
		local pose = {}
		if anim.fade < 1 and anim.frozen then
			for k, v in pairs(anim.frozen) do
				pose[k] = v
			end
			sampleClip(clips[anim.name], anim.t, pose, smooth(anim.fade))
		elseif anim.fade < 1 and anim.prevName and clips[anim.prevName] then
			sampleClip(clips[anim.prevName], anim.prevT, pose, 1)
			sampleClip(clips[anim.name], anim.t, pose, smooth(anim.fade))
		else
			sampleClip(clips[anim.name], anim.t, pose, 1)
		end
		anim.lastBase = table.clone(pose)
		do
			-- (how fast the body on screen is turning: the legs step with what you see)
			local shown = flatOf(renderRot.LookVector)
			local turn = legLayer.lastFacing and math.abs(signedAngle(legLayer.lastFacing, shown)) / math.max(dt, 1e-3) or 0
			legLayer.lastFacing = shown
			local standing = not (anim.name == "Walk" or anim.name == "Run" or anim.name == "IdleToRun" or state == "bite" or isDown() or state == "wallow")
			local stepping = standing and turn > 0.2
			legLayer.k = math.clamp(legLayer.k + (stepping and 5 or -2.5) * dt, 0, 1)
			legLayer.w = smooth(legLayer.k)
			if legLayer.w > 0.01 then
				legLayer.t += animDt * math.clamp(turn * 1.3, 0.45, 1.3)
				sampleClip(clips.Walk, legLayer.t, pose, legLayer.w, LEGS)
			end
		end
		do
			-- the rooting head while it steps (all the way) or walks (part way)
			local want = headLayer.goal
			if want > 0 then
				headLayer.amt = damp(headLayer.amt, want, 3, dt)
			end
			-- (a gentle ramp: starts and ends slowly)
			headLayer.k = math.clamp(headLayer.k + (want > 0 and 1 or -1) * 1.4 * dt, 0, 1)
			headLayer.w = smooth(headLayer.k) * headLayer.amt
			headLayer.t += animDt
			if headLayer.w > 0.01 then
				sampleClip(clips.Eat, headLayer.t, pose, headLayer.w, NECK)
			end
		end
		local function add(name, cf)
			if allBones[name] then
				pose[name] = (pose[name] or CFrame.new()) * cf
			end
		end
		local function rot(name, axis, angle)
			local r = rig[name]
			if r and math.abs(angle) > 1e-4 then
				add(name, CFrame.fromAxisAngle(r[axis], angle))
			end
		end
		-- head and neck: looking at things (yaw = left/right, pitch = up/down), the snout up sniffing, the grunt's jerk,
		-- lifted to listen while lying, rubbing on the trunk, shaking off
		lookW += math.clamp(lookWGoal - lookW, -2 * dt, 2 * dt)
		lookYaw += math.clamp(damp(lookYaw, lookYawGoal, 3, dt) - lookYaw, -2 * dt, 2 * dt)
		lookPitch += math.clamp(damp(lookPitch, lookPitchGoal, 3, dt) - lookPitch, -1.5 * dt, 1.5 * dt)
		local yaw, pitch = lookYaw * lookW, lookPitch * lookW
		local jawOpen = 0
		me.sniffK = math.clamp((me.sniffK or 0) + (sniffAir and 1.5 or -1.5) * dt, 0, 1)
		local sniffW = smooth(me.sniffK)
		pitch += sniffW * 0.25 + math.sin(clock * 9) * 0.035 * sniffW
		if (me.snort or 0) > 0 then
			me.snort = math.max(0, me.snort - dt * 3)
			local s = math.sin((1 - me.snort) * math.pi)
			pitch += s * 0.18
			jawOpen += s * 0.1
		end
		yaw += -0.3 * rubW * (me.rubSide or 1) + math.sin(clock * 38 + 1) * 0.35 * shakeW
		pitch += math.sin(clock * 2.1) * 0.12 * rubW
		me.lieUpW = damp(me.lieUpW or 0, (state == "lie" and (me.listen or 0) > 0) and 1 or 0, 2, dt)
		rot("Chest_M", "side", pitch * 0.15)
		rot("Neck_M", "side", pitch * 0.5 + me.lieUpW * 0.4)
		rot("Head_M", "side", pitch * 0.35 + me.lieUpW * 0.15)
		rot("Chest_M", "up", yaw * 0.15)
		rot("Neck_M", "up", yaw * 0.5)
		rot("Head_M", "up", yaw * 0.35)
		-- the jaw: chewing, champing in a threat, open for a grunt
		if chewing then
			chew = (chew + dt * 1.8) % 1
		end
		local jaw = (chewing and (math.max(0, math.sin(chew * math.pi * 2)) * 0.07) or 0) + jawOpen
		if champ then
			jaw += (0.5 + 0.5 * math.sin(clock * 22)) * 0.1
		end
		rot("Jaw_M", "side", -jaw)
		-- the curly tail: uncurls and droops when it's frightened or upset; wags while it's busy and content
		local upset = state == "flee" or state == "threat" or state == "charge" or state == "bite" or (state == "walk" and action == "avoid")
		me.tailK = math.clamp((me.tailK or 0) + (upset and 3 or -1) * dt, 0, 1)
		local droop = smooth(me.tailK)
		rot("Tail0_M", "side", 1.6 * droop)
		rot("Tail1_M", "side", 0.7 * droop)
		rot("Tail2_M", "side", 0.7 * droop)
		me.wagT = (me.wagT or 0) - dt
		if me.wagT <= 0 then
			me.wagOn = not me.wagOn
			me.wagT = me.wagOn and rng:NextNumber(2, 6) or rng:NextNumber(1, 4)
		end
		local busy = state == "root" or state == "walk" or state == "drink" or state == "rub" or state == "stand" or state == "curious"
		me.wagK = damp(me.wagK or 0, (busy and me.wagOn and not upset) and 1 or 0, 4, dt)
		local wag = math.sin(clock * 17) * me.wagK * 0.4
		rot("Tail1_M", "up", wag * 0.6)
		rot("Tail2_M", "up", wag)
		rot("Tail3_M", "up", wag * 0.8)
		-- ears: forward at something, back when it's upset or running, flicking
		local earGoal = (state == "alert" or state == "curious" or me.lieUpW > 0.5) and 1 or (upset and -1 or 0)
		me.earK = damp(me.earK or 0, earGoal, 5, dt)
		for side, sign in pairs({ L = -1, R = 1 }) do
			if earFlick[side] <= 0 and rng:NextNumber() < dt * ((state == "lie" and action == "sleep") and 0.05 or 0.3) then
				earFlick[side] = 1
			end
			earFlick[side] = math.max(0, earFlick[side] - dt * 3)
			local e = math.sin(earFlick[side] * math.pi) * 0.3
			rot("Ear1_" .. side, "side", -0.3 * me.earK)
			rot("Ear1_" .. side, "fwd", e * sign)
		end
		for name, bone in pairs(allBones) do
			bone.Transform = pose[name] or CFrame.new()
		end

		snd.update(champ)
		local doing = state .. ":" .. action
		if me.doing ~= doing then
			me.doing = doing
			model:SetAttribute("Doing", doing)
		end
	end

	startRoot()
	boutLeft = rng:NextNumber(5, 60)
	return update, root, function()
		local i = table.find(herd, me)
		if i then
			table.remove(herd, i)
		end
	end
end
-- ============================================================================================
-- every pig from one loop: every frame within LOD_NEAR studs of the camera, every 2nd frame within LOD_MID, every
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
		local ok, update, root, stop = pcall(startPig, m)
		if not ok then
			warn("PigBrain: " .. m:GetFullName() .. ": " .. tostring(update))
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

local function stopPig(m)
	local c = running[m]
	running[m] = nil
	if c and c.stop then
		c.stop()
	end
end

for _, m in ipairs(CollectionService:GetTagged("Pig")) do
	tryStart(m)
end
CollectionService:GetInstanceAddedSignal("Pig"):Connect(tryStart)
CollectionService:GetInstanceRemovedSignal("Pig"):Connect(stopPig)
-- (UPDATE 140: this screen takes the pigs over - each starts again from where it is now, AnimalSync)
AnimalSync.onGain("Pig", function()
	for m in pairs(running) do
		stopPig(m)
		AnimalSync.cleanLocal(m)
	end
	for _, m in ipairs(CollectionService:GetTagged("Pig")) do
		tryStart(m)
	end
end)

local frame = 0
-- (one stopped by an error, or whose body came in late: started again - 2026-11-29, it stood frozen for good)
local rescanAt = 2
RunService.PreRender:Connect(function(dt)
	rescanAt -= dt
	if rescanAt <= 0 then
		rescanAt = 2
		for _, m in ipairs(CollectionService:GetTagged("Pig")) do
			if not running[m] and m.Parent and m:FindFirstChildWhichIsA("MeshPart") then
				tryStart(m)
			end
		end
	end
	frame += 1
	now += math.min(dt, 0.35)
	refreshIgnore(dt)
	local camera = workspace.CurrentCamera
	local camPos = camera and camera.CFrame.Position or Vector3.zero
	-- (UPDATE 140: only on the screen that runs this species - AnimalSync; the LOD by the nearest player too, not just
	-- this camera: it runs them for everyone)
	local syncOwned = AnimalSync.owns("Pig")
	for m, c in pairs(running) do
		if c.update then
			if not m.Parent or not c.root.Parent then
				stopPig(m)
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
						warn("PigBrain: " .. m:GetFullName() .. ": " .. tostring(err))
						stopPig(m)
					end
				end
			end
		end
	end
	-- old alarms are forgotten
	for i = #alarms, 1, -1 do
		if now - alarms[i].t > 3 then
			table.remove(alarms, i)
		end
	end
end)
