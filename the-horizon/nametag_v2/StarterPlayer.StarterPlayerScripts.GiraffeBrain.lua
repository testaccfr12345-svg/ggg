-- GiraffeBrain: ONE client script that runs every giraffe in the game (CollectionService tag "Giraffe"). Put it in
-- StarterPlayer > StarterPlayerScripts as a LocalScript. Each giraffe model (SKM_Giraffe_Animations) needs its
-- GiraffeClips folder (baked clips); the server side is GiraffeServer (its kicks, the Hit event for weapons).
--
-- How a giraffe lives here (from giraffe research and footage):
--  * it browses: leaves at its own height (the trees round where it was put are surveyed once - leaves 9-18 studs up -
--    and it stands with its muzzle in them); head in the leaves a while, then up to chew and look round, a slow step
--    along the tree now and then. With no trees to browse, it bends down splay-legged to crop the ground, as giraffes
--    do now and then. It drinks splay-legged at the water's edge (after looking round first).
--  * the rest of the day it stands chewing the cud, head high, ears flicking, tail swishing; now and then it lies down
--    (front knees first, then the rump) and chews lying, neck upright. At night it lies with its herd, and now and then
--    curls its neck back to sleep with its head on its rump for a minute or two.
--  * herds: giraffes near each other (HERD_LINK) are a loose herd - no leader, keeping a body length or two apart,
--    drifting together, following one that walks off, lying near each other at night; when one runs, they all run.
--    Any number of giraffes can be put down; each finds its herd by itself.
--  * people: sharp eyes from up high (SEE_RANGE in the open). Someone it notices it stares at, head high, ears
--    forward; coming close it walks off, looking back; right up close, or rushing it, it gallops off (the herd with it)
--    and stops a good way off to stare back. Crouching makes you much harder to see, and it lets you closer.
--  * it never starts a fight. Hit it (weapons fire model.Hit on the server) and it fights back: a rear-up and front-hoof
--    chop (and a swing of its neck) at anyone in front of it, a back kick at anyone behind it, going after them a little
--    way - a few blows, then it gallops off.
--  * it walks its routes with pathfinding (round trees, rocks and water), its whole body checked each step.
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

-- speeds (studs/s): a slow pacing walk (~1.4 m/s), brisk when moving off, a trot after an attacker, a gallop away
local WALK_SPEED = 4.2
local BRISK_SPEED = 7
local TROT_SPEED = 11
local FLEE_SPEED = 30
-- ground covered per second by each clip at its normal rate (measured on the planted hooves), so they don't slide
local WALK_GROUND = 9.5
local RUN_GROUND = 24
-- the clips' fastest rates
local WALK_MAX = 0.95
local RUN_MAX = 1.45
-- turning (radians per second): a long body turns slowly; up close to an attacker it pivots round faster
local TURN_WALK = 1.1
local TURN_RUN = 2.2
local TURN_CLOSE = 3.5
-- herds: giraffes this close are one herd; they keep SPACING apart (middles), and one further than HERD_FAR from the
-- nearest of its herd goes back to them. ROAM: how far from where it was put it wanders (model attribute "Territory")
local HERD_LINK = 70
local SPACING = 9
local HERD_FAR = 45
local ROAM = 120
-- its senses (studs): eyes (from up high: SEE_RANGE in the open; less for someone still / crouching / behind it / at
-- night; partly hidden, they must be much closer), ears, nose
local SEE_RANGE = 90
local SEE_STILL = 0.6
local SEE_CROUCH = 0.5
local SEE_BEHIND = 0.6
local HEAR_RUN, HEAR_WALK, HEAR_CROUCH = 30, 14, 4
local HEAR_KNOW = 5
local SMELL_DOWN, SMELL_SIDE, SMELL_UP = 40, 14, 5
-- a player at or below this WalkSpeed is crouching (the game's crouch is 8)
local CROUCH_SPEED = 9
-- people: within WARY it stops feeding to stare; within MOVE_OFF it walks off; within FLIGHT (or rushed at - coming at
-- it faster than RUSH) it gallops off FLEE_DIST studs. Crouching: these x CROUCH_ZONE
local WARY = 32
local MOVE_OFF = 20
local FLIGHT = 11
local RUSH = 19
local CROUCH_ZONE = 0.5
local FLEE_DIST = 80
-- fighting back (only once it's been hit): STRIKES blows (more for each new hit), each counting when the hooves / head
-- come within reach of the body; it goes after its attacker at most DEFEND_RANGE studs
local STRIKES = 3
local CHOP_REACH = 2.2
local NECK_REACH = 2.4
-- (2026-12-03, user: "no animals interfering") where the "Attack" clip swings the head (RootPart space, measured):
-- up over its right, then slammed down ~6 studs out to its left - no swing when a build is anywhere on that path
local NECK_SWING = {
	Vector3.new(-0.1, 7.1, -5), Vector3.new(3.2, 10, 0.4), Vector3.new(2.9, 6.8, -1.2), Vector3.new(1.6, 3.6, -5.7),
	Vector3.new(-1.8, 1.8, -5.2), Vector3.new(-5.1, 0, -4.7), Vector3.new(-6.6, 0, -3.1), Vector3.new(-5, 1.5, -3.6), Vector3.new(0, 4, -7.5),
}
local KICK_REACH = 2.2
local CHOP_T0, CHOP_T1 = 0.78, 1.06
local NECK_T0, NECK_T1 = 1.12, 1.5
local KICK_T0, KICK_T1 = 0.36, 0.64
local DEFEND_RANGE = 26
-- the body: the front of its chest and its rump this far from its middle at leg height; its muzzle reaches HEAD_FWD
local NOSE = 4.2
local RUMP = 4.4
local HEAD_FWD = 9.6
-- shared between all giraffes on this client: the places surveyed round each spot (browse and drinking spots), and
-- the alarm when one gallops off
local placeCache = {}
local alarms = {}
local rng = Random.new()

-- ============================================================================================
-- SOUNDS (2026-11-21, made with ElevenLabs - files in "Sounds/Giraffe", measured against real giraffes; ids are the
-- uploaded Roblox audio, "rbxassetid://0" = not uploaded yet: skipped). start / stop = the part of the file that is the
-- sound, vol = loudness (vol * 0.5 is used), rate = played faster / slower. Giraffes are quiet animals: the loud alarm
-- snort (staring at someone, bolting), a deep warning grunt-moan in the hurt sound's voice as it turns to stare at someone
-- coming close and as it bolts, the very low hum at night in the herd, a grunt / hiss squaring up to someone, the
-- kick / hoof chop / neck swing landing (the chimp's smash), a bellow-grunt when hit, leaves being stripped as it browses,
-- chewing the cud (the cow's).
-- One voice at a time: a voice that cuts in stops the old one first (never two of its voices at once).
-- ============================================================================================
local GIRAFFE_SOUNDS = {
	snort = { { id = "rbxassetid://0", start = 0, stop = 0.85, vol = 2.1 }, { id = "rbxassetid://0", start = 0.05, stop = 0.8, vol = 2.1 }, { id = "rbxassetid://0", start = 0.05, stop = 0.75, vol = 3 } },
	alert = { { id = "rbxassetid://90813418881282", start = 0.05, stop = 0.9, vol = 6.5, rate = 0.9 } },
	hum = { { id = "rbxassetid://0", start = 0.1, stop = 0.8, vol = 3.2 }, { id = "rbxassetid://0", start = 0.8, stop = 1.5, vol = 3.2 }, { id = "rbxassetid://0", start = 0.1, stop = 0.9, vol = 9 } },
	grunt = { { id = "rbxassetid://0", start = 0.1, stop = 1.3, vol = 3.4 }, { id = "rbxassetid://0", start = 0.1, stop = 1.3, vol = 2.6 } },
	hurt = { { id = "rbxassetid://126881840904091", start = 0.1, stop = 0.6, vol = 2 }, { id = "rbxassetid://127496880238150", start = 0, stop = 0.75, vol = 10 } },
	strike = { { id = "rbxassetid://117625136831256", start = 0, stop = 0.45, vol = 1.8 }, { id = "rbxassetid://120123033627349", start = 0.25, stop = 0.65, vol = 1.2 } },
	browse = { { id = "rbxassetid://119740190144468", start = 0.1, stop = 1.2, vol = 7 }, { id = "rbxassetid://81606402992427", start = 0.15, stop = 1.15, vol = 11 } },
	chew = { { id = "rbxassetid://92567926428169", start = 0.2, stop = 1.85, vol = 10 }, { id = "rbxassetid://93303808087161", start = 0.25, stop = 1.85, vol = 8 } },
}
-- how far each carries (studs): the snort a long way (it's the herd's alarm)
local GIRAFFE_SOUND_RANGE = { snort = 140, alert = 120, hum = 70, grunt = 80, hurt = 120, strike = 55, browse = 30, chew = 24 }
-- the voice: one at a time (hurt > grunt > alert > snort > hum > chew); the hits and the leaves go alongside
local GIRAFFE_VOICE = { hurt = 6, grunt = 5, alert = 4, snort = 3, hum = 2, chew = 1 }
local localPlayer = Players.LocalPlayer
local NpcThreats = require(game:GetService("ReplicatedStorage"):WaitForChild("NpcThreats")) -- zombies / cavemen (2026-12-03)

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
-- shared between all giraffes
-- ============================================================================================
-- baked clips turned into CFrames once
local clipCache = {}
-- every running giraffe: { model, pos, facing, state, ... }
local herd = {}
-- the giraffes' own clock (seconds the brain has run)
local now = 0
-- camera shake when a swipe or a bite lands on this player (one for all giraffes)
local shakeTrauma = 0
if localPlayer and RunService.BindToRenderStep then
	RunService:BindToRenderStep("GiraffeHitShake", Enum.RenderPriority.Camera.Value + 1, function(dt)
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

-- the knock-down from a swipe or a bite (the server breaks the joints; this client, which owns the character, does the physics)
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
		local endAt = os.clock() + (typeof(duration) == "number" and duration or 2) + 1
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

-- the giraffes' models and the players' characters, for rays (refreshed every second)
local rayIgnore = {}
local rayIgnoreAge = math.huge
-- (the body sweep: the same, and the ground)
local sweepIgnore = {}
local sweepParams = RaycastParams.new()
sweepParams.FilterType = Enum.RaycastFilterType.Exclude
sweepParams.IgnoreWater = true
sweepParams.RespectCanCollide = true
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
	table.clear(sweepIgnore)
	for _, x in ipairs(rayIgnore) do
		table.insert(sweepIgnore, x)
	end
	table.insert(sweepIgnore, workspace.Terrain)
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
	-- (the side of a trunk leaning over it isn't ground: the ground is under it)
	if hit and hit.Normal.Y < 0.35 then
		local below = hit.Position.Y - 0.05
		hit = workspace:Raycast(Vector3.new(x, below, z), Vector3.new(0, -math.max(1, below - (fromY - 11)), 0), dryParams)
	end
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
	-- (zombies / cavemen - NpcThreats, 2026-12-03: like a person walking / running at its own speed, never crouching)
	for _, e in ipairs(NpcThreats.near(pos, range)) do
		local v = e.root.AssemblyLinearVelocity
		local flatV = Vector3.new(v.X, 0, v.Z)
		table.insert(list, {
			player = e.model, -- (only as who they are - never a Player, never localPlayer)
			npc = true,
			character = e.character,
			root = e.root,
			dist = e.dist,
			approach = e.dist > 0.1 and flatV:Dot(flatOf(pos - e.root.Position)) or 0,
			speed = flatV.Magnitude,
			crouch = false,
			ragdolled = false,
		})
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

-- the neck and head (a head-only layer mask)
local NECK = {
	Chest_M = 0.4, Neck_M = 1, Neck1_M = 1, Neck2_M = 1, Head_M = 1, Jaw_M = 1, Eye_L = 1, Eye_R = 1, Ear_L = 1, Ear2_L = 1,
	Ear3_L = 1, Ear_R = 1, Ear2_R = 1, Ear3_R = 1,
}
-- the legs (stepping round on the spot uses the walk on these only)
local LEGS = {}
for _, side in ipairs({ "L", "R" }) do
	for _, b in ipairs({ "Hip_", "Knee_", "Ankle_", "Scapula_", "Shoulder_", "Elbow_", "Wrist_" }) do
		LEGS[b .. side] = 1
	end
end

-- ============================================================================================
-- one giraffe: everything below runs once per giraffe model; it returns the giraffe's per-frame update
-- ============================================================================================
local function startGiraffe(model)
	-- (with streaming on, the model is there at once but its body only comes in as you get near: it waits for it)
	local root = model:FindFirstChild("RootPart")
	while not root and model.Parent do
		task.wait(0.5)
		root = model:FindFirstChild("RootPart")
	end
	if not root or not root:IsA("BasePart") then
		return nil
	end
	-- (its RootPart sits on the ground under its middle)
	local BODY_UP = root.Size.Y / 2
	local folder = model:WaitForChild("GiraffeClips", 10)
	if not folder then
		return nil
	end

	-- every part of the model moves with the body (it's placed from the ground point under its middle). None of them
	-- collide: players bump into a box round its body instead (on its feet only; made below).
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
	-- each bone's axes (side = the giraffe's right, up, fwd = toward its tail) in that bone's own space
	local rig = {}
	for name, bone in pairs(allBones) do
		local rest = root.CFrame:ToObjectSpace(bone.WorldCFrame)
		rig[name] = {
			side = rest:VectorToObjectSpace(Vector3.xAxis),
			up = rest:VectorToObjectSpace(Vector3.yAxis),
			fwd = rest:VectorToObjectSpace(Vector3.zAxis),
		}
	end

	-- clips (shared between giraffes)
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
				-- (a bone the clip leaves out is held at rest, so blending to or from it never snaps)
				for name in pairs(allBones) do
					if not frames[name] then
						frames[name] = { CFrame.new() }
					end
				end
				clips[ms.Name] = { length = clip.length, loop = clip.loop, count = clip.frames, frames = frames }
				clipCache[key] = clips[ms.Name]
				task.wait() -- (one clip a frame: every brain doing all its clips at once made the first seconds after joining stutter - 2026-11-29)
			end
		end
	end
	if not (clips.Stand and clips.Walk and clips.Run and clips.Eat and clips.DrinkTo and clips.Drink and clips.Attack and clips.KickL and clips.KickR and clips.LieDown and clips.Lie and clips.ToSleep and clips.Sleep) then
		warn("GiraffeBrain: " .. model:GetFullName() .. " is missing clips in GiraffeClips")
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
				if w >= 1 then
					out[boneName] = cf
				else
					out[boneName] = (out[boneName] or CFrame.identity):Lerp(cf, w)
				end
			end
		end
	end

	-- the playing clip (with a crossfade from the last one)
	local anim = { name = "Idle", t = 0, speed = 1, prevName = nil, prevT = 0, prevSpeed = 1, fade = 1, fadeTime = 0.3 }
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

	-- this giraffe in the shared list
	local me = { model = model, pos = position, facing = facing, state = "stand", root = root, ignore = setmetatable({}, { __mode = "k" }), seen = setmetatable({}, { __mode = "k" }), restNeed = rng:NextNumber(0, 0.4), seed = rng:NextNumber(1, 99), sensedAt = setmetatable({}, { __mode = "k" }), sensedPos = setmetatable({}, { __mode = "k" }) }
	table.insert(herd, me)

	-- ============================================================================================
	-- getting about: steps over the ground; it wades in only shallow water, and won't go up walls or off drops
	-- ============================================================================================
	local function tryStep(dir, dist)
		dryParams.FilterDescendantsInstances = rayIgnore
		-- something in front of its chest (a knee-high step it just steps up; chest-high is a wall)
		local wall = workspace:Raycast(position + Vector3.new(0, now < (me.scrambleUntil or 0) and 6 or 3.6, 0), dir * (dist + NOSE + 0.1), dryParams)
		if wall and wall.Normal.Y < 0.45 then
			return false, wall.Normal
		end
		-- (and its whole body: nothing steep against its flanks either - a trunk, a rock)
		local mid = position + dir * 0.2 + Vector3.new(0, 6, 0)
		sweepParams.FilterDescendantsInstances = sweepIgnore
		local sweep = workspace:Blockcast(CFrame.lookAt(mid, mid + dir), Vector3.new(2.6, 8.4, 8), dir * (dist + 0.1), sweepParams)
		if sweep and sweep.Normal.Y < 0.45 then
			return false, sweep.Normal
		end
		local nextP = position + dir * dist
		local g, gHit = groundAt(nextP.X, nextP.Z, position.Y)
		if not g then
			return false
		end
		if g > position.Y + 0.6 and gHit and not gHit.Instance:IsA("Terrain") and math.min(gHit.Instance.Size.X, gHit.Instance.Size.Z) < 8 then
			return false
		end
		local ahead = position + dir * (dist + NOSE - 0.5)
		local ga = groundAt(ahead.X, ahead.Z, position.Y) or g
		-- (where its forelegs go, no deeper either)
		if waterDepth(nextP.X, nextP.Z, position.Y, g) > 2.5 or waterDepth(ahead.X, ahead.Z, position.Y, ga) > 3 then
			return false
		end
		-- how steep the way ahead is over a stride (1.5 studs): up or down 2 studs (the long legs step over the bumps) is fine;
		-- scrambling (only when it's stuck) it takes a steeper bank. And not down off the land it lives on.
		local limit = now < (me.scrambleUntil or 0) and 5 or 2
		local stride = position + dir * math.max(dist, 1.5)
		local gs = groundAt(stride.X, stride.Z, position.Y) or g
		if math.abs(gs - position.Y) > limit or math.abs(g - position.Y) > limit or g < home.Y - 14 then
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
		-- another giraffe right in front: slows down (over a step or two, no sudden stop)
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
		local goal = findGoal(away, dist, math.min(40, dist * 0.6))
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
	-- its places, found once round where it was put (spread over a few frames, shared with herd mates nearby): browse
	-- spots and drinking spots (the survey is with its life, below); here the ground tests it uses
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
		if not g or hit.Normal.Y < 0.85 or math.abs(g - home.Y) > 14 then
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

	-- a walk to one of its places: a route worked out with pathfinding in the background (straight there meanwhile, or
	-- if there's none)
	local walkPath = PathfindingService:CreatePath({ AgentRadius = 2.6, AgentHeight = 14, AgentCanJump = false, AgentCanClimb = false, WaypointSpacing = 4, Costs = { Water = math.huge } })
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
					if w.Position.Y < home.Y - 16 then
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

	-- ============================================================================================
	-- state
	-- ============================================================================================
	local state = "stand"
	local stateTime = 0
	local action = "chew"
	local actionLeft = rng:NextNumber(2, 5)
	local boutLeft = rng:NextNumber(30, 80)
	local clock = rng:NextNumber(0, 100)
	local target = nil
	local lastProvoke = model:GetAttribute("AttackUntil")
	local hitSent = false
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

	-- ---- sounds: a few ready Sound objects on the giraffe (loaded at the start, reused - they play on the exact frame)
	local snd = { pool = {}, voice = { untilT = 0 }, hitSeen = model:GetAttribute("AttackUntil"), lastState = state, nextHum = now + rng:NextNumber(10, 40), nextBrowse = now + rng:NextNumber(1, 4), nextChew = 0 }
	do
		local preload = {}
		for kind, list in pairs(GIRAFFE_SOUNDS) do
			snd.pool[kind] = {}
			local range = GIRAFFE_SOUND_RANGE[kind] or 40
			for _, e in ipairs(list) do
				if e.id and e.id ~= "rbxassetid://0" then
					local att = Instance.new("Attachment")
					att.Name = "Sound_" .. kind
					att.Parent = root
					local so = Instance.new("Sound")
					so.SoundId = e.id
					so.RollOffMode = Enum.RollOffMode.LinearSquare
					so.RollOffMinDistance = math.min(20, range * 0.25)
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
		-- (one warning grunt at a time: it can turn to stare again and again as someone comes on)
		if kind == "alert" then
			if now < (snd.alertUntil or 0) then
				return
			end
			snd.alertUntil = now + 6
		end
		-- (one snort at a time: it can flip between watching and bolting)
		if kind == "snort" then
			if now < (snd.snortUntil or 0) then
				return
			end
			snd.snortUntil = now + 2.5
		end
		-- (the head is way up: the voice comes from there)
		local where = root.Position + facing * 2 + Vector3.new(0, 7, 0)
		local cam = workspace.CurrentCamera
		if cam and (cam.CFrame.Position - where).Magnitude > (GIRAFFE_SOUND_RANGE[kind] or 40) then
			return
		end
		local prio = GIRAFFE_VOICE[kind]
		local v = snd.voice
		-- (cutting in over its own voice: the old one is gone in 0.06 s and the new one starts right after it)
		local wait = 0
		if prio and now < v.untilT + 0.1 then
			if v.snd and prio > (GIRAFFE_VOICE[v.kind] or 0) then
				local old, oldP = v.snd, v.p
				if oldP then
					oldP.token = (oldP.token or 0) + 1
					oldP.busyUntil = now
				end
				game:GetService("TweenService"):Create(old, TweenInfo.new(0.06, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Volume = 0 }):Play()
				task.delay(0.06, function()
					if not oldP or oldP.busyUntil <= now then
						old:Stop()
					end
				end)
				wait = 0.06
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
		so.PlaybackSpeed = (e.rate or 1) * rng:NextNumber(0.95, 1.05)
		local length = ((e.stop or 1) - (e.start or 0)) / so.PlaybackSpeed
		p.busyUntil = now + wait + length
		p.token = (p.token or 0) + 1
		local token = p.token
		so.TimePosition = e.start or 0
		if wait > 0 then
			local volume = so.Volume
			so.Volume = 0
			task.delay(wait, function()
				if p.token == token then
					so.Volume = volume
					so.TimePosition = e.start or 0
					so:Play()
				end
			end)
		else
			so:Play()
		end
		if prio then
			v.snd, v.p, v.kind, v.untilT = so, p, kind, now + wait + length
		end
		-- (a short fade at the end of the sound - no hard cut)
		local fadeT = math.min(0.3, length * 0.3)
		task.delay(wait + length - fadeT, function()
			if p.token == token then
				game:GetService("TweenService"):Create(so, TweenInfo.new(fadeT, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { Volume = 0 }):Play()
			end
		end)
		task.delay(wait + length, function()
			if p.token == token then
				so:Stop()
			end
		end)
	end
	-- once a frame: the bellow-grunt when hit; the snort bolting, the grunt squaring up; the hum at night resting /
	-- standing with the herd; leaves stripped browsing; chewing the cud
	function snd.update()
		local hb = model:GetAttribute("AttackUntil")
		if hb ~= snd.hitSeen then
			if typeof(hb) == "number" and (typeof(snd.hitSeen) ~= "number" or hb > snd.hitSeen) then
				snd.play("hurt")
			end
			snd.hitSeen = hb
		end
		if state ~= snd.lastState then
			if state == "flee" then
				snd.play("alert")
				snd.play("snort")
			elseif state == "defend" and now >= (snd.gruntUntil or 0) then
				-- (once squaring up - not before every chop)
				snd.gruntUntil = now + 6
				snd.play("grunt")
			end
			snd.lastState = state
		end
		if isNight() and (state == "rest" or state == "stand" or state == "browse") and now >= snd.nextHum then
			snd.nextHum = now + rng:NextNumber(25, 60)
			snd.play("hum")
		end
		if state == "browse" and action ~= "chew" and now >= snd.nextBrowse then
			snd.nextBrowse = now + rng:NextNumber(3, 6)
			snd.play("browse")
		end
		if action == "chew" and (state == "rest" or state == "stand" or state == "browse") and now >= snd.nextChew then
			snd.nextChew = now + rng:NextNumber(5, 9)
			snd.play("chew", 0.8)
		end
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
		local asleep = (state == "lie" or state == "rest") and action == "sleep"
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
			if me.posture == "rear" then
				R *= 1.25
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
				-- (far off it takes a moment to make them out - about half a second at the edge of its sight in the open; close,
				-- at once)
				local close = math.clamp(1 - q.dist / math.max(R, 1), 0, 1)
				a += dt * (1.2 + 9 * close * close) * math.max(vis, 0.34)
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

	-- players bump into its body (on its feet: ground to back; lying: its body on the ground): a box, this client only
	local colIndex
	do
		local box = Instance.new("Part")
		box.Name = "GiraffeCollider"
		box.Size = Vector3.new(2.8, 11.5, 8)
		box.Transparency = 1
		box.Anchored = true
		box.CanQuery = false
		box.CanTouch = false
		box.CastShadow = false
		box.CFrame = groundFrame * CFrame.new(0, 5.75, 0.2)
		box.Parent = model
		table.insert(parts, box)
		table.insert(offsets, CFrame.new(0, 5.75, 0.2))
		colIndex = #parts
		root.CanCollide = false
		solid = box
	end
	local function setCollider(lying)
		if lying then
			solid.Size = Vector3.new(3.2, 4.6, 9)
			offsets[colIndex] = CFrame.new(0, 2.3, 0.6)
		else
			solid.Size = Vector3.new(2.8, 11.5, 8)
			offsets[colIndex] = CFrame.new(0, 5.75, 0.2)
		end
	end
	local roamR = (typeof(model:GetAttribute("Territory")) == "number" and model:GetAttribute("Territory") > 10) and model:GetAttribute("Territory") or ROAM

	-- ============================================================================================
	-- its posture: standing, lying (legs folded, neck up), asleep (neck curled back, head on its rump) or splayed (forelegs
	-- wide, head down: drinking, cropping the ground). Changes play the clips in turn, then what comes next runs.
	-- Lying down: front knees first, then the rump, then down on its chest; getting up is the same backwards (up onto the
	-- front knees, rump up, forelegs straight), as giraffes do
	-- ============================================================================================
	local posture = "stand"
	local trans = { list = nil, i = 1, after = nil }
	local function runTrans(list, after, label, startT)
		setState("trans", label)
		trans.list, trans.i, trans.after = list, 1, after
		local s = list[1]
		playClip(s[1], s[2], 0.3, startT or (s[2] < 0 and clips[s[1]].length or 0))
	end
	-- the steps from a posture up onto its feet
	local function upList(from, fast)
		local list = {}
		if from == "sleep" then
			table.insert(list, { "ToSleep", fast and -2.5 or -1, "lie" })
		end
		if from == "sleep" or from == "lie" then
			table.insert(list, { "LieDown", fast and -1.7 or -1, "stand" })
		elseif from == "splay" then
			table.insert(list, { "DrinkTo", fast and -2.2 or -1.3, "stand" })
		end
		return list
	end
	local function toStand(fast, after)
		if state == "trans" and trans.list and trans.list[trans.i] then
			local s = trans.list[trans.i]
			if s[3] == "stand" then
				trans.list, trans.i, trans.after = { s }, 1, after
				return
			end
			-- (on its way down: back up from where it's got to, then on up)
			local list = { { s[1], -s[2] * (fast and 2 or 1.2), posture } }
			for _, x in ipairs(upList(posture, fast)) do
				table.insert(list, x)
			end
			runTrans(list, after, "up", anim.t)
			return
		end
		if posture == "stand" then
			after()
			return
		end
		runTrans(upList(posture, fast), after, "up")
	end
	local function toLie(after)
		if posture == "lie" then
			after()
			return
		end
		if posture == "sleep" then
			runTrans({ { "ToSleep", -1, "lie" } }, after, "wake")
			return
		end
		toStand(false, function()
			runTrans({ { "LieDown", 1, "lie" } }, after, "liedown")
		end)
	end
	local function toSleep(after)
		if posture == "sleep" then
			after()
			return
		end
		toLie(function()
			runTrans({ { "ToSleep", 1, "sleep" } }, after, "curl")
		end)
	end
	local function toSplay(after)
		if posture == "splay" then
			after()
			return
		end
		toStand(false, function()
			runTrans({ { "DrinkTo", 1, "splay" } }, after, "splay")
		end)
	end

	-- ============================================================================================
	-- its herd: the other giraffes within HERD_LINK (it changes as they come and go)
	-- ============================================================================================
	local function mates(range)
		local list = {}
		for _, o in ipairs(herd) do
			if o ~= me and o.model.Parent and flatDist(o.pos, position) < (range or HERD_LINK) and math.abs(o.pos.Y - position.Y) < 20 then
				table.insert(list, o)
			end
		end
		return list
	end
	local function herdCentre()
		local list = mates()
		if #list == 0 then
			return nil, 0, math.huge
		end
		local c = position
		local nearest = math.huge
		for _, o in ipairs(list) do
			c += o.pos
			nearest = math.min(nearest, flatDist(o.pos, position))
		end
		return c / (#list + 1), #list, nearest
	end
	-- the alarm: one galloping off - every giraffe that sees it runs too (shared by all the giraffes on this client)
	local function raiseAlarm(from)
		table.insert(alarms, { pos = position, from = from, t = now, by = me })
	end

	-- ============================================================================================
	-- its places, found once round where it was put (shared with herd mates nearby): browse spots - leaves 9-18 studs up
	-- it can reach with its muzzle, standing on open, dry ground - and drinking spots at the water's edge
	-- ============================================================================================
	local function surveyGiraffe()
		local key = math.floor(home.X / 40) .. "," .. math.floor(home.Z / 40)
		local shared = placeCache[key]
		if shared then
			while not shared.done do
				task.wait(0.5)
			end
			sites.browse, sites.water = shared.browse, shared.water
			return
		end
		shared = { done = false, browse = {}, water = {} }
		placeCache[key] = shared
		local ignore = { model }
		for _, player in ipairs(Players:GetPlayers()) do
			if player.Character then
				table.insert(ignore, player.Character)
			end
		end
		for _, o in ipairs(herd) do
			table.insert(ignore, o.model)
		end
		surveyParams.FilterDescendantsInstances = ignore
		surveyDry.FilterDescendantsInstances = ignore
		-- the leaves (unqueryable parts don't show up in space queries: one look through everything, once per client)
		if not placeCache.leaves then
			local list = {}
			for i, part in ipairs(workspace:GetDescendants()) do
				if part:IsA("BasePart") then
					local n = part.Name:lower()
					if n:find("leaf") or n:find("leaves") or n:find("frond") or n:find("canopy") or n:find("foliage") or n:find("bush") or n:find("shrub") or n:find("acacia") then
						table.insert(list, part)
					end
				end
				if i % 4000 == 0 then
					task.wait() -- (survey)
				end
			end
			placeCache.leaves = list
		end
		local cands = {}
		for _, part in ipairs(placeCache.leaves) do
			if part.Parent and flatDist(part.Position, home) < roamR + math.max(part.Size.X, part.Size.Z) / 2 then
				table.insert(cands, part)
			end
		end
		table.sort(cands, function(a, b)
			return flatDist(a.Position, home) < flatDist(b.Position, home)
		end)
		local include = RaycastParams.new()
		include.FilterType = Enum.RaycastFilterType.Include
		include.RespectCanCollide = false
		local browse = shared.browse
		for ci = 1, math.min(#cands, 14) do
			local part = cands[ci]
			include.FilterDescendantsInstances = { part }
			-- (leaves are usually made unqueryable: on this client, only while it looks, rays may hit them)
			local wasQuery = part.CanQuery
			part.CanQuery = true
			local c = part.Position
			local R = math.max(part.Size.X, part.Size.Z) / 2 + 3
			for k = 0, 23 do
				local d = rotateFlat(Vector3.xAxis, k * math.pi / 12 + ci * 0.37)
				local o = Vector3.new(c.X, 0, c.Z) + d * R
				local g = groundFar(o.X, o.Z)
				if g then
					for _, h in ipairs({ 11, 13, 15, 16.5 }) do
						local hit = workspace:Raycast(Vector3.new(o.X, g + h, o.Z), -d * R * 1.4, include)
						if hit then
							local stand = Vector3.new(hit.Position.X, 0, hit.Position.Z) + d * (HEAD_FWD - 0.9)
							local gs = dryFlat(stand.X, stand.Z)
							if gs and flatDist(gs, home) < roamR and math.abs(hit.Position.Y - gs.Y - h) < 3 then
								-- (room for the body: nothing solid round where it stands, up to its back)
								local room = true
								for _, v in ipairs({ d * 5, -d * 2.5, d:Cross(Vector3.yAxis) * 2.2, -d:Cross(Vector3.yAxis) * 2.2 }) do
									if workspace:Raycast(gs + Vector3.new(0, 3, 0), v, surveyDry) or workspace:Raycast(gs + Vector3.new(0, 9, 0), v, surveyDry) then
										room = false
									end
								end
								-- (real leaves, not a trunk: a leaf mesh's rough shape can wrap the trunk - nothing solid where its
								-- muzzle goes, or just past it)
								if workspace:Raycast(gs + Vector3.new(0, h, 0), -d * (HEAD_FWD + 3), surveyDry) or workspace:Raycast(gs + Vector3.new(0, h - 2, 0), -d * (HEAD_FWD + 3), surveyDry) then
									room = false
								end
								local apart = true
								for _, s in ipairs(browse) do
									if flatDist(s.stand, gs) < 9 then
										apart = false
									end
								end
								if room and apart then
									table.insert(browse, { stand = gs, facing = -d, h = hit.Position.Y - gs.Y, tree = part })
								end
								break
							end
						end
					end
				end
				if #browse >= 24 then
					break
				end
			end
			part.CanQuery = wasQuery
			task.wait() -- (survey)
		end
		-- the water's edge: out from home until the water (stopping at a cliff or a wall); it stands back from the edge so its
		-- muzzle reaches the water when it splays down
		local water = shared.water
		for k = 0, 23 do
			local dir = rotateFlat(Vector3.xAxis, k * math.pi / 12)
			local lastY = home.Y
			local lastDry = nil
			for i = 1, 60 do
				local p = home + dir * (i * 2)
				local g, hit = groundFar(p.X, p.Z)
				if not g or math.abs(g - lastY) > 1.6 then
					break
				end
				lastY = g
				local depth = waterDepth(p.X, p.Z, g, g)
				if depth <= 0 then
					lastDry = Vector3.new(p.X, g, p.Z)
				else
					if lastDry and depth < 2 and hit.Normal.Y > 0.6 then
						local stand = lastDry - dir * 3.5
						local gs = dryFlat(stand.X, stand.Z)
						if gs then
							table.insert(water, { stand = gs, facing = dir })
						end
					end
					break
				end
			end
			if k % 6 == 5 then
				task.wait() -- (survey)
			end
		end
		sites.browse, sites.water = browse, water
		shared.done = true
	end
	task.spawn(surveyGiraffe)
	-- ============================================================================================
	-- its walk map (shared with herd mates nearby): a NAV.STEP grid of firm, dry, not-too-steep ground round where it
	-- was put - not the lake, not the drop to the baseplate under the island, not where a trunk or a rock stands - and
	-- A* over it. Its walks follow it cell by cell; running off, it looks over the map for the ground it can reach
	-- that's furthest from the threat (so never into a dead end at a gully's rim or the shore)
	-- ============================================================================================
	local NAV = { STEP = 4 }
	NAV.R = math.floor((roamR + 80) / NAV.STEP)
	NAV.dry = RaycastParams.new()
	NAV.dry.FilterType = Enum.RaycastFilterType.Include
	NAV.dry.FilterDescendantsInstances = { workspace.Terrain }
	NAV.dry.IgnoreWater = true
	NAV.wet = RaycastParams.new()
	NAV.wet.FilterType = Enum.RaycastFilterType.Include
	NAV.wet.FilterDescendantsInstances = { workspace.Terrain }
	NAV.wet.IgnoreWater = false
	NAV.solid = RaycastParams.new()
	NAV.solid.FilterType = Enum.RaycastFilterType.Exclude
	NAV.solid.RespectCanCollide = true
	NAV.solid.IgnoreWater = true
	NAV.shared = placeCache["nav" .. math.floor(home.X / 40) .. "," .. math.floor(home.Z / 40)]
	if not NAV.shared then
		NAV.shared = { origin = home }
		placeCache["nav" .. math.floor(home.X / 40) .. "," .. math.floor(home.Z / 40)] = NAV.shared
	end
	NAV.o = NAV.shared.origin
	function NAV.key(ix, iz)
		return ix * 4096 + iz
	end
	function NAV.cell(p)
		return math.floor((p.X - NAV.o.X) / NAV.STEP + 0.5), math.floor((p.Z - NAV.o.Z) / NAV.STEP + 0.5)
	end
	function NAV.pos(ix, iz, y)
		return Vector3.new(NAV.o.X + ix * NAV.STEP, y or 0, NAV.o.Z + iz * NAV.STEP)
	end
	-- (water standing here deeper than a step)
	function NAV.wetAt(x, z, gy)
		local w = workspace:Raycast(Vector3.new(x, NAV.o.Y + 60, z), Vector3.new(0, -100, 0), NAV.wet)
		return w and w.Material == Enum.Material.Water and w.Position.Y - gy > 1
	end
	NAV.over = OverlapParams.new()
	NAV.over.FilterType = Enum.RaycastFilterType.Exclude
	NAV.over.RespectCanCollide = true
	-- (a trunk, a rock, a root within its body's reach of the cell, at its legs or its body: level rays across it every
	-- way - only where something stands near at all - the ground not counted)
	function NAV.solidAt(x, y, z)
		if #workspace:GetPartBoundsInBox(CFrame.new(x, y + 4.5, z), Vector3.new(6.4, 6, 6.4), NAV.over) == 0 then
			return false
		end
		for _, h in ipairs({ 2.5, 6 }) do
			for k = 0, 7 do
				local d = rotateFlat(Vector3.xAxis, k * math.pi / 4)
				if workspace:Raycast(Vector3.new(x, y + h, z) - d * 3.2, d * 6.4, NAV.solid) then
					return true
				end
			end
		end
		return false
	end
	-- (rough ground: a bank, a ledge, a hole inside the cell - more than a stride's step from its middle, or too steep)
	NAV.RING = { Vector3.new(2, 0, 0), Vector3.new(-2, 0, 0), Vector3.new(0, 0, 2), Vector3.new(0, 0, -2), Vector3.new(1.4, 0, 1.4), Vector3.new(-1.4, 0, 1.4), Vector3.new(1.4, 0, -1.4), Vector3.new(-1.4, 0, -1.4) }
	function NAV.roughAt(x, y, z)
		for _, o in ipairs(NAV.RING) do
			local g = workspace:Raycast(Vector3.new(x + o.X, y + 8, z + o.Z), Vector3.new(0, -16, 0), NAV.dry)
			if not g or g.Normal.Y < 0.5 or math.abs(g.Position.Y - y) > 1.8 then
				return true
			end
		end
		return false
	end
	NAV.CHUNK = 100
	function NAV.build()
		local grid = {}
		local ignore = { model, workspace.Terrain }
		for _, o in ipairs(herd) do
			table.insert(ignore, o.model)
		end
		for _, player in ipairs(Players:GetPlayers()) do
			if player.Character then
				table.insert(ignore, player.Character)
			end
		end
		NAV.solid.FilterDescendantsInstances = ignore
		NAV.over.FilterDescendantsInstances = ignore
		local count = 0
		for ix = -NAV.R, NAV.R do
			for iz = -NAV.R, NAV.R do
				local p = NAV.pos(ix, iz)
				local g = workspace:Raycast(Vector3.new(p.X, NAV.o.Y + 60, p.Z), Vector3.new(0, -100, 0), NAV.dry)
				if g and g.Normal.Y > 0.55 and g.Position.Y > NAV.o.Y - 14 then
					local y = g.Position.Y
					if not (NAV.wetAt(p.X, p.Z, y) or NAV.wetAt(p.X + 2.5, p.Z, y) or NAV.wetAt(p.X - 2.5, p.Z, y) or NAV.wetAt(p.X, p.Z + 2.5, y) or NAV.wetAt(p.X, p.Z - 2.5, y)) and not NAV.roughAt(p.X, y, p.Z) and not NAV.solidAt(p.X, y, p.Z) then
						grid[NAV.key(ix, iz)] = y
					end
				end
				count += 1
				if count % NAV.CHUNK == 0 then
					task.wait() -- (survey)
				end
			end
		end
		NAV.shared.grid = grid
	end
	function NAV.ready()
		if NAV.shared.grid then
			return NAV.shared.grid
		end
		if not NAV.shared.building then
			NAV.shared.building = true
			task.spawn(NAV.build)
		end
		return nil
	end
	-- the nearest cell on the map to a point (within a few cells)
	function NAV.snap(p)
		local grid = NAV.shared.grid
		local cx, cz = NAV.cell(p)
		for r = 0, 4 do
			for dx = -r, r do
				for dz = -r, r do
					if (math.abs(dx) == r or math.abs(dz) == r) and grid[NAV.key(cx + dx, cz + dz)] then
						return cx + dx, cz + dz
					end
				end
			end
		end
		return nil
	end
	-- from a cell out over the map (cheapest first; toward gx, gz first if given): visit(key, ix, iz, cost, cameFrom) for
	-- each, true stops; returns the came-from table
	function NAV.spread(sx, sz, maxCost, visit, gx, gz)
		local grid = NAV.shared.grid
		local startK = NAV.key(sx, sz)
		local heap, cost, came, cellOf, closed = { { startK, 0 } }, { [startK] = 0 }, {}, { [startK] = { sx, sz } }, {}
		local function push(k, f)
			table.insert(heap, { k, f })
			local i = #heap
			while i > 1 do
				local pi = i // 2
				if heap[pi][2] <= heap[i][2] then
					break
				end
				heap[pi], heap[i] = heap[i], heap[pi]
				i = pi
			end
		end
		local function pop()
			local top = heap[1]
			local last = table.remove(heap)
			if #heap > 0 then
				heap[1] = last
				local i = 1
				while true do
					local l, r, m = i * 2, i * 2 + 1, i
					if heap[l] and heap[l][2] < heap[m][2] then
						m = l
					end
					if heap[r] and heap[r][2] < heap[m][2] then
						m = r
					end
					if m == i then
						break
					end
					heap[m], heap[i] = heap[i], heap[m]
					i = m
				end
			end
			return top
		end
		local steps = 0
		while #heap > 0 and steps < 12000 do
			steps += 1
			local k = pop()[1]
			if not closed[k] then
				closed[k] = true
				local c = cellOf[k]
				if visit(k, c[1], c[2], cost[k], came[k]) then
					break
				end
				local h0 = grid[k]
				for dx = -1, 1 do
					for dz = -1, 1 do
						if dx ~= 0 or dz ~= 0 then
							local nx, nz = c[1] + dx, c[2] + dz
							local nk = NAV.key(nx, nz)
							local h1 = grid[nk]
							-- (a step it takes in its stride; corners only where both sides are ground too)
							if h1 and not closed[nk] and math.abs(h1 - h0) < 2.6 and (dx == 0 or dz == 0 or (grid[NAV.key(c[1] + dx, c[2])] and grid[NAV.key(c[1], c[2] + dz)])) then
								local nc = cost[k] + ((dx ~= 0 and dz ~= 0) and 1.414 or 1) + math.abs(h1 - h0) * 0.3
								if nc <= maxCost and (not cost[nk] or nc < cost[nk]) then
									cost[nk], came[nk], cellOf[nk] = nc, k, { nx, nz }
									push(nk, nc + (gx and math.sqrt((nx - gx) ^ 2 + (nz - gz) ^ 2) or 0))
								end
							end
						end
					end
				end
			end
		end
		return came, cellOf
	end
	-- straight from a to b over good ground on the map (no gap, no step bigger than its stride)
	function NAV.lineOk(a, b)
		local grid = NAV.shared.grid
		if not grid then
			return false
		end
		local d = flatDist(a, b)
		local n = math.max(1, math.ceil(d / 2))
		local lastK, lastH = nil, nil
		for i = 0, n do
			local q = a:Lerp(b, i / n)
			local ix, iz = NAV.cell(q)
			local k = NAV.key(ix, iz)
			if k ~= lastK then
				local h = grid[k]
				if not h or (lastH and math.abs(h - lastH) > 2.6) then
					return false
				end
				lastK, lastH = k, h
			end
		end
		return true
	end
	-- following a route on the map: on from the nearest point of it it has got to, to the furthest one ahead it can go
	-- straight to (nil: at the end)
	function NAV.aim()
		local pts = route.pts
		local bestI, bestD = route.i, math.huge
		for j = route.i, math.min(#pts, route.i + 12) do
			local dj = flatDist(pts[j], position)
			if dj < bestD then
				bestI, bestD = j, dj
			end
		end
		route.i = bestI
		if bestI == #pts then
			return bestD > 1.5 and pts[bestI] or nil
		end
		local aim = bestI + 1
		for j = math.min(#pts, bestI + 8), bestI + 2, -1 do
			if NAV.lineOk(position, pts[j]) then
				aim = j
				break
			end
		end
		return pts[aim]
	end
	-- the cell path back to the start, as points
	function NAV.path(came, cellOf, k)
		local grid = NAV.shared.grid
		local pts = {}
		while k do
			local c = cellOf[k]
			table.insert(pts, 1, NAV.pos(c[1], c[2], grid[k]))
			k = came[k]
		end
		return pts
	end
	-- a route over the map to a goal (nil: no map yet, or no way there)
	function NAV.route(from, to)
		if not NAV.ready() then
			return nil
		end
		local sx, sz = NAV.snap(from)
		local gx, gz = NAV.snap(to)
		if not sx or not gx then
			return nil
		end
		local goalK = NAV.key(gx, gz)
		local found = false
		local came, cellOf = NAV.spread(sx, sz, 400, function(k)
			if k == goalK then
				found = true
				return true
			end
		end, gx, gz)
		if not found then
			return nil
		end
		local pts = NAV.path(came, cellOf, goalK)
		table.insert(pts, to)
		return pts
	end
	-- running off from a threat. Over its walk map it works out how far THEY would have to go to each place (round by the
	-- land, as they'd have to), and how far it would: it runs only to ground it gets to well before them (never back past
	-- them), as far for them as it can, and to where it can keep going on away from them after - not a corner of land at
	-- the shore or a gully's rim it would have to come back out of. Cornered, it takes the least bad way (past them, as
	-- wide as it can)
	function NAV.escape(from, want)
		if not NAV.ready() then
			return nil
		end
		local sx, sz = NAV.snap(position)
		if not sx then
			return nil
		end
		local grid = NAV.shared.grid
		local maxC = want / NAV.STEP * 3
		local dT, order = {}, {}
		local tx, tz = NAV.snap(from)
		if tx then
			NAV.spread(tx, tz, maxC * 2, function(k, ix, iz, c)
				dT[k] = c
				table.insert(order, k)
			end)
		end
		-- (room to run on from each place: how much further from them it could still get, never turning back toward them)
		local depth = {}
		for i = #order, 1, -1 do
			local k = order[i]
			local kx, kz = k // 4096, k % 4096
			if kz > 2048 then
				kx, kz = kx + 1, kz - 4096
			end
			local h0, best = grid[k], 0
			for dx = -1, 1 do
				for dz = -1, 1 do
					local nk = NAV.key(kx + dx, kz + dz)
					if nk ~= k and dT[nk] and dT[nk] > dT[k] and math.abs(grid[nk] - h0) < 2.6 then
						best = math.max(best, (depth[nk] or 0) + dT[nk] - dT[k])
					end
				end
			end
			depth[k] = best
		end
		local startAway = flatDist(position, from)
		local startTheirs = tx and dT[NAV.key(sx, sz)] or startAway / NAV.STEP
		local near = {}
		local best, bestScore, least, leastScore = nil, -math.huge, nil, -math.huge
		local came, cellOf = NAV.spread(sx, sz, maxC, function(k, ix, iz, c, parent)
			local here = NAV.pos(ix, iz)
			local away = flatDist(here, from)
			-- (how close the way there goes to them)
			near[k] = math.min(parent and near[parent] or startAway, away)
			local theirs = tx and (dT[k] or maxC * 2) or away / NAV.STEP
			-- (open ground round it)
			local open = 0
			for ox = -2, 2 do
				for oz = -2, 2 do
					if grid[NAV.key(ix + ox, iz + oz)] then
						open += 1
					end
				end
			end
			local room = tx and math.min((depth[k] or maxC) * NAV.STEP, 80) or 0
			local clear = math.min(near[k], 20) * 1.5 - math.max(0, 10 - near[k]) * 6
			-- (a good run, not a few steps; and not far off the land it knows)
			local score = math.min(theirs * NAV.STEP, want * 1.5) + room * 0.6 + clear + open / 25 * 14 - c * NAV.STEP * 0.2 - math.max(0, flatDist(here, home) - roamR - 40) * 0.5 - (c < 5 and 40 or 0)
			if theirs > startTheirs + 3 and c * 0.8 < theirs - 3 then
				if score > bestScore then
					best, bestScore = k, score
				end
			elseif theirs > startTheirs or away > startAway then
				-- (cornered: one dash out past them, as wide of them as it can, and well on beyond)
				if score + clear > leastScore then
					least, leastScore = k, score + clear
				end
			end
		end)
		best = best or least
		if not best then
			return nil
		end
		return NAV.path(came, cellOf, best)
	end
	-- its routes: over its walk map when it has one; pathfinding otherwise (no map yet, off the map)
	NAV.pf = planRoute
	planRoute = function(goal)
		local pts = NAV.route(position, goal)
		if pts then
			route.ask += 1
			route.goal, route.pts, route.i, route.nav = goal, pts, 2, true
			return
		end
		route.nav = false
		NAV.pf(goal)
	end
	-- a route it has already worked out
	function NAV.use(pts)
		route.ask += 1
		route.goal, route.pts, route.i, route.nav = pts[#pts], pts, 2, true
	end
	task.delay(rng:NextNumber(0.5, 2), NAV.ready)

	-- the best free browse spot: near it, near its herd, not taken
	local function pickBrowse(nearPos)
		if not sites.browse then
			return nil
		end
		local centre = herdCentre()
		local best, bestScore = nil, math.huge
		for _, s in ipairs(sites.browse) do
			local takenBy = s.claim
			local bad = me.badSpots and me.badSpots[s] and now - me.badSpots[s] < 240
			if (not takenBy or takenBy == me or not takenBy.model.Parent or takenBy.claimed ~= s) and s ~= me.lastSpot and not bad then
				local score = flatDist(s.stand, nearPos or position) + (centre and flatDist(s.stand, centre) * 0.6 or 0) + rng:NextNumber(0, 12)
				if score < bestScore then
					best, bestScore = s, score
				end
			end
		end
		return best
	end
	local function claim(s)
		if me.claimed and me.claimed ~= s and me.claimed.claim == me then
			me.claimed.claim = nil
		end
		me.claimed = s
		if s then
			s.claim = me
		end
	end

	-- ============================================================================================
	-- what it does
	-- ============================================================================================
	local function startWalk(goal, spd, reason, useRoute)
		target = goal
		setState("walk", reason or "go")
		me.walkSpeed = spd
		me.useRoute = useRoute
		me.routeBlocked = 0
		me.walkBest, me.walkBestT = math.huge, now
		route.pts = nil
		if useRoute then
			planRoute(goal)
		end
		-- (herd mates may follow one that sets off somewhere a good way off)
		if (reason == "browse" or reason == "wander" or reason == "water") and flatDist(goal, position) > 22 then
			me.leaving = { goal = goal, t = now }
		end
	end
	-- standing chewing the cud, looking round
	local function startStand(t)
		toStand(false, function()
			setState("stand", "chew")
			me.activity = "stand"
			actionLeft = t or rng:NextNumber(30, 90)
			playClip("Stand", 1, 0.6)
		end)
	end
	local function startRest()
		me.activity = "rest"
		toLie(function()
			setState("rest", "chew")
			boutLeft = isNight() and rng:NextNumber(200, 400) or rng:NextNumber(60, 180)
			actionLeft = rng:NextNumber(40, 120)
			playClip("Lie", 1, 0.5)
		end)
	end
	local function startBrowse(s)
		me.activity = "browse"
		claim(s)
		me.spot = s
		toStand(false, function()
			setState("browse", "face")
			boutLeft = rng:NextNumber(40, 110)
		end)
	end
	local function startGraze()
		me.activity = "graze"
		toSplay(function()
			setState("graze", "crop")
			boutLeft = rng:NextNumber(25, 55)
			playClip("Drink", 1, 0.4)
		end)
	end
	local function startDrink(s)
		me.activity = "drink"
		me.spot = s
		toStand(false, function()
			setState("drink", "look")
			actionLeft = rng:NextNumber(2, 4)
			playClip("Stand", 1, 0.5)
		end)
	end
	-- staring at someone: head high, ears forward
	local function startWatch(at, t)
		me.watching, me.watchT = at, now
		toStand(true, function()
			setState("watch", "stare")
			snd.play("alert")
			actionLeft = t or rng:NextNumber(3, 8)
			playClip("Stand", 1, 0.5)
			if rng:NextNumber() < 0.4 then
				me.snort = 1
				snd.play("snort")
			end
		end)
	end
	-- moving off from someone: a brisk walk away, looking back at them
	local function startMoveOff(from)
		me.fearFrom = from
		claim(nil)
		toStand(true, function()
			local dist = rng:NextNumber(26, 40)
			local pts = NAV.escape(from, dist)
			local goal = (pts and #pts >= 2 and pts[#pts]) or escapeGoal(from, dist) or (position + flatOf(position - from) * 20)
			startWalk(goal, BRISK_SPEED, "off", true)
			me.activity = "off"
		end)
	end
	-- the gallop away (its herd with it)
	local function startFlee(from, alarmed)
		me.fight = nil -- (running off ends a fight - it stayed set and the giraffe went passive, 2026-11-29)
		me.fearFrom = from
		me.fearT = now
		claim(nil)
		if not alarmed then
			raiseAlarm(from)
		end
		toStand(true, function()
			-- (over its walk map: the furthest good ground it can reach; else the clearest long run away)
			local dist = rng:NextNumber(FLEE_DIST * 0.8, FLEE_DIST * 1.15)
			local pts = NAV.escape(from, dist)
			local goal = (pts and #pts >= 2 and pts[#pts]) or escapeGoal(from, dist) or (position + flatOf(position - from) * 40)
			setState("flee", "run")
			me.activity = "flee"
			target = goal
			if pts and #pts >= 2 then
				NAV.use(pts)
			else
				route.pts = nil
				planRoute(goal)
			end
			me.walkSpeed = FLEE_SPEED * rng:NextNumber(0.92, 1.08)
			playClip("Run", 1, 0.25)
		end)
	end

	-- next thing to do (day): browse (else crop the ground), stand chewing the cud, lie down a while, drink, wander on
	local function nextActivity()
		if isNight() then
			return "rest"
		end
		local centre, n, nearest = herdCentre()
		if n > 0 and nearest > HERD_FAR then
			return "join"
		end
		local hasBrowse = sites.browse and #sites.browse > 0
		local hasWater = sites.water and #sites.water > 0
		local w = {
			browse = hasBrowse and (me.activity == "browse" and 0.2 or 0.42) or 0,
			graze = hasBrowse and 0.04 or (me.activity == "graze" and 0.22 or 0.42),
			stand = me.activity == "stand" and 0.08 or 0.3,
			rest = (now - (me.restedAt or -1e9) < 180 or now - (me.watchT or -1e9) < 20) and 0 or (0.03 + me.restNeed * 0.2),
			wander = me.activity == "wander" and 0.05 or 0.14,
			drink = (hasWater and me.thirst > 1) and 0.25 * me.thirst or 0,
		}
		local order = { "browse", "graze", "stand", "rest", "wander", "drink" }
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
		return "stand"
	end
	-- a spot to lie: beside a herd mate that's lying (side by side, the same way, ~7 studs apart), else where it is
	local function bedSpot()
		local best, bestD = nil, math.huge
		for _, o in ipairs(mates(45)) do
			if o.posture == "lie" or o.posture == "sleep" then
				local right = o.facing:Cross(Vector3.yAxis)
				for _, side in ipairs({ 1, -1 }) do
					local spot = o.pos + right * side * 7.5
					local free = true
					for _, q in ipairs(herd) do
						if q ~= me and q ~= o and q.model.Parent and flatDist(q.pos, spot) < 7 then
							free = false
						end
						if q ~= me and q.bed and flatDist(q.bed, spot) < 7 then
							free = false
						end
					end
					local d = flatDist(spot, position)
					if free and d < bestD and dryFlat(spot.X, spot.Z) then
						best, bestD, me.bedFacing = spot, d, o.facing
					end
				end
			end
		end
		return best
	end
	local begin
	local function onArrive(kind)
		if (kind == "browse" or kind == "water") and me.spot and flatDist(position, me.spot.stand) > 3.5 then
			-- (couldn't get there - a bank too steep, something in the way: not that spot for a while)
			me.badSpots = me.badSpots or {}
			me.badSpots[me.spot] = now
			claim(nil)
			me.spot = nil
			begin(nextActivity())
		elseif kind == "browse" and me.spot then
			startBrowse(me.spot)
		elseif kind == "water" and me.spot then
			startDrink(me.spot)
		elseif kind == "graze" then
			startGraze()
		elseif kind == "bed" then
			setState("bedturn", "turn")
		elseif kind == "off" then
			startWatch(me.fearFrom or (position - facing * 10), rng:NextNumber(4, 8))
		else
			begin(nextActivity())
		end
	end
	function begin(kind)
		if isNight() and kind ~= "rest" then
			kind = "rest"
		end
		me.leaving = nil
		if kind == "browse" then
			local s = pickBrowse()
			if s then
				claim(s)
				me.spot = s
				me.activity = "browse"
				if flatDist(position, s.stand) < 2 then
					startBrowse(s)
				else
					toStand(false, function()
						startWalk(s.stand, WALK_SPEED, "browse", true)
					end)
				end
				return
			end
			kind = "graze"
		end
		if kind == "graze" then
			startGraze()
		elseif kind == "drink" and sites.water and #sites.water > 0 then
			local best, bestD = nil, math.huge
			for _, s in ipairs(sites.water) do
				local d = flatDist(s.stand, position)
				local bad = me.badSpots and me.badSpots[s] and now - me.badSpots[s] < 240
				if d < bestD and not bad then
					best, bestD = s, d
				end
			end
			if not best then
				startStand()
				return
			end
			me.spot = best
			me.activity = "drink"
			toStand(false, function()
				startWalk(best.stand, WALK_SPEED, "water", true)
			end)
		elseif kind == "rest" then
			claim(nil)
			local spot = bedSpot()
			if spot and flatDist(spot, position) > 3 then
				me.bed = spot
				me.activity = "rest"
				toStand(false, function()
					startWalk(spot, WALK_SPEED, "bed", true)
				end)
			else
				me.bed = position
				startRest()
			end
		elseif kind == "join" then
			-- back to its herd: to a spot near the nearest of them
			local near, nd = nil, math.huge
			for _, o in ipairs(mates()) do
				local d = flatDist(o.pos, position)
				if d < nd then
					near, nd = o, d
				end
			end
			if near then
				local goal = findGoal(flatOf(near.pos - position), math.max(8, nd - 14), 6) or near.pos
				me.activity = "join"
				toStand(false, function()
					startWalk(goal, WALK_SPEED * 1.2, "join", true)
				end)
			else
				startStand()
			end
		elseif kind == "wander" then
			-- a walk somewhere new in its range, toward its herd
			local centre = herdCentre() or home
			local toward = flatDist(position, home) > roamR * 0.75 and flatOf(home - position) or flatOf(centre - position + rotateFlat(Vector3.xAxis, rng:NextNumber(0, 6.28)) * 25)
			local goal = findGoal(toward, rng:NextNumber(20, 45), 10)
			if goal then
				me.activity = "wander"
				toStand(false, function()
					startWalk(goal, WALK_SPEED, "wander", true)
				end)
			else
				startStand()
			end
		else
			startStand()
		end
	end

	-- the fight (only after being hit): f = { player, root, character, strikes, budget }
	local function startStrike(kind)
		hitSent = false
		setState("strike", kind)
		playClip(kind, kind == "Attack" and 1.15 or 1, 0.15, 0)
	end
	local function startDefend(p)
		local f = me.fight
		if not f or f.player ~= p.player then
			f = { player = p.player, root = p.root, character = p.character, strikes = 0, budget = STRIKES, from = position }
			me.fight = f
		else
			f.budget += 2
			f.root, f.character = p.root, p.character
		end
		claim(nil)
		me.activity = "fight"
		toStand(true, function()
			setState("defend", "face")
			playClip("Stand", 1, 0.3)
		end)
	end
	local function endFight(flee)
		local f = me.fight
		me.fight = nil
		if flee and f and f.root and f.root.Parent then
			startFlee(f.root.Position)
		else
			startStand(rng:NextNumber(6, 14))
		end
	end
	local function sendHit(kind, dir)
		if hitSent then
			return
		end
		hitSent = true
		snd.play("strike")
		local f = me.fight
		if f and f.player == localPlayer then
			shakeTrauma = math.min(1, shakeTrauma + 0.9)
			if strikeRemote and strikeRemote:IsA("RemoteEvent") then
				-- (not through a wall / gate someone built - BuildCover, 2026-12-01)
				if require(game:GetService("ReplicatedStorage"):WaitForChild("BuildCover")).clear(position) then
					strikeRemote:FireServer(kind, dir)
				end
			end
		elseif f and f.player and f.player:IsA("Player") then
			-- (UPDATE 140: another player's - their own screen sends it, AnimalSync)
			if strikeRemote and strikeRemote:IsA("RemoteEvent") and require(game:GetService("ReplicatedStorage"):WaitForChild("BuildCover")).clear(position) then
				AnimalSync.strike(f.player, strikeRemote, kind, dir)
			end
		end
	end
	-- where something is against its body: in front of its middle, out to the side (signed: + = its right), height
	local function bodyRel(pos)
		local rel = pos - position
		return rel:Dot(facing), rel:Dot(facing:Cross(Vector3.yAxis)), rel.Y
	end
	-- slowing to a stop (from a run it takes a few strides)
	local function coast(dt)
		speed = damp(speed, 0, speed > 8 and 3 or 6, dt)
		if speed > 0.15 and not moveFlat(facing, speed * dt) then
			speed = 0
		end
	end
	-- on the run: straight while the way is clear, else round by a route (asked again as it goes)
	local function runGo(goal, spd, dt)
		-- (on its walk map: along its route, cutting corners only over good ground)
		if route.nav and route.pts and route.goal and flatDist(route.goal, goal) < 8 then
			local wp = NAV.aim()
			if wp then
				local off = math.abs(signedAngle(facing, flatOf(wp - position)))
				-- (bolting from a standstill it spins round quickly; at a gallop it slows into a bend)
				local _, blocked = moveToward(wp, spd * math.clamp(1.2 - off * 0.75, 0.3, 1), dt, speed < 10 and TURN_CLOSE or TURN_RUN, true)
				return blocked
			end
		end
		local d = flatDist(goal, position)
		if now > (me.lineAt or 0) or not me.lineGoal or flatDist(me.lineGoal, goal) > 3 then
			me.lineAt, me.lineGoal = now + 0.3, goal
			me.lineOk = pathClear(position, flatOf(goal - position), math.min(d - 1, 16))
		end
		if not me.lineOk then
			if (not route.goal or flatDist(route.goal, goal) > 8 or (not route.pts and not route.busy)) and now > (me.routeAskAt or 0) then
				me.routeAskAt = now + 0.8
				planRoute(goal)
			end
			if route.pts and route.goal and flatDist(route.goal, goal) < 8 then
				local wp = route.pts[route.i]
				while wp and route.i < #route.pts and flatDist(wp, position) < 5 do
					route.i += 1
					wp = route.pts[route.i]
				end
				if wp then
					local _, blocked = moveToward(wp, spd, dt, TURN_RUN, true)
					return blocked
				end
			end
		end
		local _, blocked = moveToward(goal, spd, dt, TURN_RUN, true)
		return blocked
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
		local chewing = false
		local near = playersNear(position, SEE_RANGE * 1.15 + 10)
		local closest = near[1]
		local p = sense(near, dt)
		me.thirst = (me.thirst or rng:NextNumber(0, 1.2)) + dt / 900

		-- touching its legs or body (anywhere along it), it knows at once
		if closest and not closest.ragdolled then
			local rel = closest.root.Position - position
			local along = math.clamp(rel:Dot(facing), -RUMP, NOSE)
			if flatDist(closest.root.Position, position + facing * along) < 2.6 and rel.Y < 12 and rel.Y > -4 then
				aware[closest.player] = 1.5
				closest.aware, closest.how, closest.fresh = 1.5, "touch", true
				me.sensedAt[closest.player], me.sensedPos[closest.player] = now, closest.root.Position
				p = closest
			end
		end

		-- ----- hit by a player's weapon: it fights back -----
		local untilNow = model:GetAttribute("AttackUntil")
		-- (shot from far off - this one or one of its group near it: its new home is a new place away from the shooter; it
		-- runs off (getting up first if it lies) and settles there - AnimalRelocate. Up close it reacts as before)
		local relocSpot, relocFrom = Relocate.claim(model, position)
		if relocSpot then
			home = Vector3.new(relocSpot.X, math.min(relocSpot.Y, position.Y), relocSpot.Z) -- (the floor for its steps: the lower of the two - a higher new home froze it, 2026-11-29)
			me.relocFrom = relocFrom
		end
		if me.relocFrom then
			if false then
			elseif state ~= "getUp" then
				local from = me.relocFrom
				me.relocFrom = nil
				startFlee(from)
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
				startDefend({ player = attacker, character = character, root = aroot })
			end
		end
		local f = me.fight
		local fp = nil
		if f then
			for _, c in ipairs(near) do
				if c.player == f.player then
					fp = c
				end
			end
			if (not fp or not f.root.Parent) and state ~= "strike" then
				endFight(false)
				f = nil
			end
		end

		-- ----- people (it never starts a fight): stare, walk off, gallop off -----
		local fighting = f ~= nil
		if not fighting and p and not p.ragdolled and p.fresh and p.aware >= 0.6 then
			-- (chased off in the last minute, it's warier: it keeps further off)
			local z = (p.crouch and CROUCH_ZONE or 1) * ((me.fearT and now - me.fearT < 60) and 1.7 or 1)
			local d = p.dist
			local rushing = p.approach > RUSH and d < 30
			local fleeing = state == "flee"
			local pressing = state == "walk" and action == "off" and p.approach > 8 and d < math.max(6, 16 * z)
			if not fleeing and (d < math.max(4, FLIGHT * z) or rushing or pressing or p.how == "touch" or (p.speed > 18 and d < 16 and p.approach > 4)) then
				startFlee(p.root.Position)
			elseif not fleeing and state ~= "trans" and d < math.max(5, MOVE_OFF * z) and p.approach > -1 and not (state == "walk" and action == "off") then
				if posture ~= "stand" then
					-- (lying, drinking: up first, quickly)
					me.fearFrom = p.root.Position
				end
				startMoveOff(p.root.Position)
			elseif not fleeing then
				me.watching, me.watchT = p.root.Position, now
				if d < WARY * z and (state == "browse" or state == "graze" or state == "stand" or (state == "rest" and d < 22)) and now > (me.watchCool or 0) then
					me.watchCool = now + rng:NextNumber(10, 20)
					startWatch(p.root.Position)
				end
			end
		elseif not fighting and p and p.aware >= 0.2 and p.aware < 0.6 and state ~= "flee" then
			-- (something it can't make out yet: it looks that way)
			me.watching, me.watchT = p.lastPos, now
		end
		-- ----- the herd's alarm: one galloping off, the others go too -----
		if not fighting and state ~= "flee" then
			for _, a in ipairs(alarms) do
				if a.by ~= me and now - a.t < 2.5 and flatDist(a.pos, position) < HERD_LINK and lineClear(position + Vector3.new(0, 14, 0), a.pos + Vector3.new(0, 10, 0)) then
					startFlee(a.from, true)
					break
				end
			end
		end
		for i = #alarms, 1, -1 do
			if now - alarms[i].t > 4 then
				table.remove(alarms, i)
			end
		end
		-- ----- following: a herd mate setting off somewhere, it may tag along -----
		if not fighting and (state == "stand" or (state == "browse" and action == "chew") or state == "graze") and posture ~= "lie" then
			for _, o in ipairs(mates()) do
				local l = o.leaving
				if l and now - l.t < 4 and me.followed ~= l then
					me.followed = l
					if rng:NextNumber() < 0.45 and flatDist(l.goal, position) > 18 then
						local off = rotateFlat(Vector3.xAxis, rng:NextNumber(0, 6.28)) * rng:NextNumber(9, 15)
						local goal = findGoal(flatOf(l.goal + off - position), math.min(flatDist(l.goal + off, position), 50), 8)
						if goal then
							me.followDelay = now + rng:NextNumber(1, 4)
							me.followGoal = goal
						end
					end
				end
			end
			if me.followGoal and now > (me.followDelay or 0) then
				local goal = me.followGoal
				me.followGoal = nil
				claim(nil)
				me.activity = "wander"
				toStand(false, function()
					startWalk(goal, WALK_SPEED, "follow", true)
				end)
			end
		end

		-- night: with its herd, lying down
		if isNight() and not fighting and (state == "browse" or state == "graze" or state == "stand" or (state == "walk" and (action == "browse" or action == "wander" or action == "follow" or action == "water" or action == "graze"))) then
			begin("rest")
		end

		-- ============================================================================================
		-- states
		-- ============================================================================================
		if state == "trans" then
			speed = damp(speed, 0, 8, dt)
			if clipDone() then
				local s = trans.list[trans.i]
				posture = s[3]
				setCollider(posture == "lie" or posture == "sleep")
				trans.i += 1
				local nxt = trans.list[trans.i]
				if nxt then
					playClip(nxt[1], nxt[2], 0.3, nxt[2] < 0 and clips[nxt[1]].length or 0)
				else
					local after = trans.after
					trans.after = nil
					if posture == "stand" then
						playClip("Stand", 1, 0.35)
					end
					after()
				end
			end
		elseif state == "stand" then
			-- chewing the cud, head slowly round, ears and tail going
			coast(dt)
			chewing = true
			actionLeft -= dt
			if math.noise(clock * 0.12, me.seed) > 0.35 then
				lookWGoal = 0.6
				lookYawGoal = math.noise(clock * 0.07, me.seed + 5) * 1.1
				lookPitchGoal = 0.05
			end
			if actionLeft <= 0 then
				begin(nextActivity())
			end
		elseif state == "watch" then
			-- staring: head high, ears forward, turned to them
			coast(dt)
			local at = me.watching or me.fearFrom
			if at then
				local rel = root.CFrame:VectorToObjectSpace(at - position)
				lookWGoal = 1
				lookYawGoal = yawToward(rel, 0.9)
				lookPitchGoal = 0.12
				if math.abs(math.atan2(-rel.X, -rel.Z)) > 0.9 then
					facing = turnToward(facing, flatOf(at - position), 0.7 * dt)
				end
			end
			actionLeft -= dt
			if actionLeft <= 0 then
				begin(nextActivity())
			end
		elseif state == "walk" or state == "flee" then
			local fleeing = state == "flee"
			local spd = me.walkSpeed or WALK_SPEED
			local goal = target
			local arrived, blocked = false, false
			if fleeing then
				-- (someone on its heels: flat out)
				if p and p.fresh and p.dist < 25 then
					spd *= 1.15
				end
				local before = position
				blocked = runGo(goal, spd, dt)
				arrived = flatDist(goal, position) < 6
				-- (no headway - a drop, a bank, the water's edge: another way, at once, scrambling if it must)
				if flatDist(position, before) < 0.01 then
					me.fleeStuck = (me.fleeStuck or 0) + dt
				else
					me.fleeStuck = 0
				end
				if me.fleeStuck > 1.2 then
					me.fleeStuck = 0
					me.scrambleUntil = now + 3
					startFlee((p and p.fresh and p.root.Position) or me.fearFrom or (position - facing * 10), true)
				end
			else
				local onRoute = false
				if me.useRoute then
					if route.pts and route.nav then
						local wp = NAV.aim()
						if wp then
							goal = wp
							onRoute = route.i < #route.pts - 1
						end
					elseif route.pts then
						local wp = route.pts[route.i]
						while wp and route.i < #route.pts and flatDist(wp, position) < 3 do
							route.i += 1
							wp = route.pts[route.i]
						end
						if wp then
							goal = wp
							onRoute = route.i < #route.pts
						end
					elseif route.busy and stateTime < 3 then
						goal = nil
					end
				end
				if goal then
					arrived, blocked = moveToward(goal, spd, dt, TURN_WALK, onRoute)
					if goal ~= target then
						arrived = flatDist(target, position) < 2
					end
				else
					speed = damp(speed, 0, 5, dt)
				end
			end
			-- head: carried forward walking; moving off, it keeps looking back at them
			if action == "off" and me.fearFrom then
				local rel = root.CFrame:VectorToObjectSpace(me.fearFrom - position)
				lookWGoal = 0.8
				lookYawGoal = yawToward(rel, 1.0)
			end
			if blocked and route.pts then
				me.routeBlocked = (me.routeBlocked or 0) + dt
				if me.routeBlocked > 2.5 then
					route.pts = nil
					me.useRoute = false
				end
			end
			if fleeing then
				if arrived or stateTime > 14 or (blocked and stateTime > 6) then
					if p and p.fresh and p.aware >= 0.6 and not p.ragdolled and (p.dist < 25 or (p.dist < 45 and p.approach > 2)) then
						-- (still after it: on it runs)
						startFlee(p.root.Position, true)
					else
						-- far enough: pulls up, turns and stares back
						startWatch(me.fearFrom or position, rng:NextNumber(6, 12))
					end
				end
			else
				-- (there, or as near as it'll get: a mate standing on the spot, no headway for a while)
				local left = flatDist(target, position)
				if left < me.walkBest - 0.5 then
					me.walkBest, me.walkBestT = left, now
				end
				if arrived or left < 2 or (blocked and stateTime > 8) or stateTime > 90 or now - me.walkBestT > 8 then
					onArrive(action)
				end
			end
		elseif state == "bedturn" then
			-- beside a mate that's lying: turns the same way, then lies down
			coast(dt)
			local want = me.bedFacing or facing
			facing = turnToward(facing, want, TURN_WALK * dt)
			if math.abs(signedAngle(facing, want)) < 0.12 or stateTime > 5 then
				startRest()
			end
		elseif state == "browse" then
			local s = me.spot
			if not s then
				begin(nextActivity())
			elseif action == "face" then
				-- turns to the leaves and steps up to its spot
				speed = damp(speed, 0, 6, dt)
				facing = turnToward(facing, s.facing, TURN_WALK * dt)
				local off = Vector3.new(s.stand.X - position.X, 0, s.stand.Z - position.Z)
				if off.Magnitude > 0.05 and off.Magnitude < 3 then
					position += off.Unit * math.min(off.Magnitude, 1 * dt)
				end
				if (math.abs(signedAngle(facing, s.facing)) < 0.12 and off.Magnitude < 0.4) or stateTime > 6 then
					action = "in"
					actionLeft = rng:NextNumber(6, 12)
					playClip("Eat", 1, 0.6, rng:NextNumber(0, 2))
				end
			else
				speed = damp(speed, 0, 6, dt)
				boutLeft -= dt
				actionLeft -= dt
				if action == "in" then
					-- muzzle in the leaves: the neck reaches to their height
					lookWGoal = 1
					lookYawGoal = math.sin(clock * 0.4 + me.seed) * 0.12
					lookPitchGoal = math.clamp((s.h - 14.8) / 7, -0.6, 0.25)
					if actionLeft <= 0 then
						action = "chew"
						actionLeft = rng:NextNumber(3, 6)
						playClip("Stand", 1, 0.8)
					end
				else
					-- head up out of the leaves, chewing, looking round
					chewing = true
					lookWGoal = 0.6
					lookYawGoal = math.noise(clock * 0.2, me.seed) * 1.0
					lookPitchGoal = 0.08
					if actionLeft <= 0 then
						action = "in"
						actionLeft = rng:NextNumber(6, 12)
						playClip("Eat", 1, 0.8, rng:NextNumber(0, 2))
					end
				end
				if boutLeft <= 0 then
					me.lastSpot = s
					claim(nil)
					me.restNeed = me.restNeed + 0.05
					begin(nextActivity())
				end
			end
		elseif state == "graze" then
			-- splayed, head down cropping the ground; it lifts its head to look round now and then
			speed = 0
			chewing = true
			boutLeft -= dt
			if boutLeft <= 0 then
				-- (up, and a few steps on to fresh ground, or on to something else)
				toStand(false, function()
					local goal = rng:NextNumber() < 0.55 and findGoal(rotateFlat(facing, rng:NextNumber(-1.2, 1.2)), rng:NextNumber(5, 12), 4)
					if goal then
						me.activity = "graze"
						startWalk(goal, WALK_SPEED, "graze", true)
					else
						begin(nextActivity())
					end
				end)
			end
		elseif state == "drink" then
			local s = me.spot
			speed = damp(speed, 0, 6, dt)
			if action == "look" then
				-- a good look round first
				lookWGoal = 0.9
				lookYawGoal = math.sin(stateTime * 1.4) * 0.9
				lookPitchGoal = 0.1
				if s then
					facing = turnToward(facing, s.facing, TURN_WALK * dt)
				end
				actionLeft -= dt
				if actionLeft <= 0 then
					toSplay(function()
						setState("drink", "sip")
						actionLeft = rng:NextNumber(8, 16)
						playClip("Drink", 1, 0.4)
					end)
				end
			else
				actionLeft -= dt
				if actionLeft <= 0 then
					me.thirst = 0
					toStand(false, function()
						begin(nextActivity())
					end)
				end
			end
		elseif state == "rest" then
			-- lying, chewing the cud, neck up; at night now and then the neck curls back to sleep a minute or two
			speed = 0
			boutLeft -= dt
			actionLeft -= dt
			local night = isNight()
			if action == "chew" then
				chewing = true
				if math.noise(clock * 0.1, me.seed) > 0.3 then
					lookWGoal = 0.5
					lookYawGoal = math.noise(clock * 0.06, me.seed + 9) * 0.9
				end
				if actionLeft <= 0 then
					if night and rng:NextNumber() < 0.5 then
						toSleep(function()
							setState("rest", "sleep")
							actionLeft = rng:NextNumber(40, 110)
							playClip("Sleep", 1, 0.5)
						end)
					else
						actionLeft = rng:NextNumber(40, 120)
					end
				end
			elseif action == "sleep" and actionLeft <= 0 then
				toLie(function()
					setState("rest", "chew")
					actionLeft = rng:NextNumber(60, 160)
					playClip("Lie", 1, 0.5)
				end)
			end
			if state == "rest" then
				if night then
					boutLeft = math.max(boutLeft, 10)
					me.nightRest = true
				else
					if me.nightRest then
						me.nightRest = false
						boutLeft = rng:NextNumber(5, 40)
					end
					if boutLeft <= 0 then
						me.restedAt = now
						me.bed = nil
						toStand(false, function()
							begin(nextActivity())
						end)
					end
				end
			end
		elseif state == "defend" then
			-- squared up to its attacker: a hoof chop at them in front, a kick at them behind; after them a little way
			local tp = f and f.root
			if not tp then
				endFight(false)
			else
				local fwd, side, dy = bodyRel(tp.Position)
				local d = flatDist(tp.Position, position)
				local gone = flatDist(tp.Position, f.from) > DEFEND_RANGE + 12 or d > 34
				if f.strikes >= f.budget then
					endFight(true)
				elseif gone then
					me.watching, me.watchT = tp.Position, now
					endFight(false)
				elseif fwd < -1.5 and math.abs(side) < 4 and d < RUMP + 6.5 and dy < 6 then
					startStrike(side > 0 and "KickR" or "KickL")
				elseif fwd > 1.5 and fwd < 8.5 and math.abs(side) < 3.5 and dy < 6 and math.abs(signedAngle(facing, flatOf(tp.Position - position))) < 0.6 and require(game:GetService("ReplicatedStorage"):WaitForChild("BuildCover")).reachClear(root, NECK_SWING) then
					startStrike("Attack")
				else
					-- turning to them, coming at them (not further than DEFEND_RANGE from where it was hit)
					local want = flatOf(tp.Position - position)
					local off = math.abs(signedAngle(facing, want))
					facing = turnToward(facing, want, TURN_CLOSE * dt)
					local room = flatDist(position + want * 2, f.from) < DEFEND_RANGE
					local goalSpd = (off < 0.8 and d > 5.5 and room) and TROT_SPEED * math.clamp((d - 4) / 6, 0.3, 1) or 0
					speed = damp(speed, goalSpd, 5, dt)
					if speed > 0.1 and not moveFlat(facing, speed * dt) then
						speed = 0
					end
				end
				local rel = root.CFrame:VectorToObjectSpace(tp.Position - position)
				lookWGoal = 1
				lookYawGoal = yawToward(rel, 0.8)
				lookPitchGoal = -0.05
			end
		elseif state == "strike" then
			-- the blow: it keeps them where the hooves come down (in front: ~4.5 studs ahead; behind: ~7.5 back)
			local tp = f and f.root
			local kick = action ~= "Attack"
			local at = anim.t
			local t1 = kick and KICK_T1 or CHOP_T1
			if tp and at < t1 then
				local fwd = bodyRel(tp.Position)
				if kick then
					local want = flatOf(position - tp.Position)
					facing = turnToward(facing, want, TURN_CLOSE * 0.6 * dt)
					local gap = -fwd - 7.4
					speed = damp(speed, math.clamp(-gap * 2, -4, 4), 6, dt)
				else
					facing = turnToward(facing, flatOf(tp.Position - position), TURN_CLOSE * 0.6 * dt)
					local gap = fwd - 4.6
					speed = damp(speed, math.clamp(gap * 2.2, -4, TROT_SPEED), 6, dt)
				end
			else
				speed = damp(speed, 0, 6, dt)
			end
			if speed > 0.05 and not moveFlat(facing, speed * dt) then
				speed = 0
			elseif speed < -0.05 and not moveFlat(-facing, -speed * dt) then
				speed = 0
			end
			if tp and f and not hitSent then
				local function reachOf(names)
					local r = math.huge
					for _, n in ipairs(names) do
						local b = allBones[n]
						if b then
							r = math.min(r, closestPartDistance(b.TransformedWorldCFrame.Position, f.character))
						end
					end
					return r
				end
				if kick and at >= KICK_T0 and at <= KICK_T1 then
					local s = action == "KickL" and "L" or "R"
					if reachOf({ "Toes4_" .. s, "Toes2_" .. s, "Ankle_" .. s }) < KICK_REACH then
						sendHit("kick", -facing)
					end
				elseif not kick and at >= CHOP_T0 and at <= CHOP_T1 then
					if reachOf({ "Fingers4_L", "Fingers4_R", "Fingers2_L", "Fingers2_R", "Wrist_L", "Wrist_R" }) < CHOP_REACH then
						sendHit("chop", facing)
					end
				elseif not kick and at >= NECK_T0 and at <= NECK_T1 then
					if reachOf({ "Head_M", "JawEnd_M", "Neck4_M" }) < NECK_REACH then
						sendHit("neck", facing)
					end
				end
			end
			local done = kick and clipDone() or (not kick and at >= 2.1)
			if done then
				if f then
					f.strikes += 1
				end
				if f then
					setState("defend", "face")
					playClip("Stand", 1, 0.45)
				else
					startStand(rng:NextNumber(4, 10))
				end
			end
		end

		do
			local tryingToMove = state == "walk" or state == "flee" or (state == "defend" and speed > 1)
			me.progT = (me.progT or 0) + dt
			me.blkMax = math.max(me.blkMax or 0, blockedFor)
			if me.progT >= 1.2 then
				local moved = flatDist(position, me.progPos or position)
				local wasBlocked = me.blkMax > 0.2
				me.progT, me.progPos, me.blkMax = 0, position, 0
				if tryingToMove and moved < 1 and wasBlocked then
					if me.stuckPos and flatDist(me.stuckPos, position) < 2 then
						me.scrambleUntil = now + 2.5
						-- (stuck twice in the same place: a new way)
						route.pts = nil
						if state == "walk" and stateTime > 4 then
							onArrive(action)
						end
					end
					me.stuckPos = position
				end
			end
		end

		-- tired: the need to lie down a while
		if state == "rest" then
			me.restNeed = math.max(0, me.restNeed - dt / 120)
		else
			me.restNeed = math.min(1.5, me.restNeed + dt / 600)
		end

		-- keeps a body length or so from its herd mates (on its feet; not fleeing, not fighting)
		if posture == "stand" and state ~= "strike" and state ~= "flee" and state ~= "defend" then
			for _, o in ipairs(herd) do
				if o ~= me and o.model.Parent then
					local off = Vector3.new(position.X - o.pos.X, 0, position.Z - o.pos.Z)
					if off.Magnitude < SPACING and math.abs(o.pos.Y - position.Y) < 8 then
						local away = off.Magnitude > 0.05 and off.Unit or rotateFlat(Vector3.xAxis, rng:NextNumber(0, 6.28))
						moveFlat(away, math.min(SPACING - off.Magnitude, 1.2 * dt))
					end
				end
			end
		end

		-- ground under it, and the body tipped to the slope (by where its hooves stand; less lying)
		do
			local g = groundAt(position.X, position.Z, position.Y)
			if g and math.abs(position.Y - g) < 4 then
				position = Vector3.new(position.X, damp(position.Y, g, 12, dt), position.Z)
			end
			local fr = position + facing * 3
			local b = position - facing * 2.7
			local gf = groundAt(fr.X, fr.Z, position.Y) or position.Y
			local gb = groundAt(b.X, b.Z, position.Y) or position.Y
			local right = facing:Cross(Vector3.yAxis)
			local l = position - right * 0.9
			local r = position + right * 0.9
			local gl = groundAt(l.X, l.Z, position.Y) or position.Y
			local gr = groundAt(r.X, r.Z, position.Y) or position.Y
			local k = posture == "lie" and 0.5 or (posture == "sleep" and 0.5 or 1)
			local pitch = math.clamp(math.atan2(gf - gb, 5.7), -0.25, 0.25) * k
			local roll = math.clamp(math.atan2(gr - gl, 1.8), -0.15, 0.15) * 0.5 * k
			local up = CFrame.fromAxisAngle(right, pitch) * CFrame.fromAxisAngle(facing, -roll)
			groundUp = groundUp:Lerp(up:VectorToWorldSpace(Vector3.yAxis), math.min(1, dt * 4)).Unit
		end

		-- the walk / gallop clip runs with how fast it really goes (no sliding hooves)
		local moved = Vector3.new(position.X - lastFootPos.X, 0, position.Z - lastFootPos.Z)
		lastFootPos = position
		gaitVel = damp(gaitVel, moved.Magnitude / math.max(dt, 1e-3), 10, dt)
		if state == "flee" then
			if anim.name ~= "Run" and gaitVel > 4 then
				playClip("Run", 1, 0.25)
			end
			if anim.name == "Run" then
				anim.speed = math.clamp(math.max(gaitVel, 10) / RUN_GROUND, 0.5, RUN_MAX)
			end
		elseif posture == "stand" and state ~= "strike" and state ~= "trans" and not (state == "browse" and action ~= "face") then
			local moving = state == "walk" or state == "defend" or gaitVel > 0.8 or anim.name == "Walk" or anim.name == "Run"
			if moving then
				local running = anim.name == "Run"
				local walking = anim.name == "Walk"
				if gaitVel > (running and WALK_GROUND * 0.75 or WALK_GROUND * WALK_MAX) then
					if anim.name ~= "Run" then
						playClip("Run", 1, 0.35)
					end
					anim.speed = math.clamp(gaitVel / RUN_GROUND, 0.45, RUN_MAX)
				elseif gaitVel > (walking and 0.15 or 0.4) then
					if anim.name ~= "Walk" then
						playClip("Walk", 1, 0.45)
					end
					anim.speed = math.clamp(gaitVel / WALK_GROUND, 0.25, WALK_MAX)
				elseif anim.name == "Walk" or anim.name == "Run" then
					playClip("Stand", 1, 0.5)
				end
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
		renderPos = renderPos:Lerp(position, 1 - math.exp(-18 * dt))
		renderRot = renderRot:Lerp(frame.Rotation, 1 - math.exp(-8 * dt))
		local rootCF = (CFrame.new(renderPos) * renderRot) + Vector3.yAxis * GroundContact.offset(model)
		local cfs = table.create(#parts)
		for i, part in ipairs(parts) do
			cfs[i] = rootCF * offsets[i]
		end
		workspace:BulkMoveTo(parts, cfs, Enum.BulkMoveMode.FireCFrameChanged)
		local solidNow = (posture == "stand" and state ~= "flee" and state ~= "strike") or posture == "lie" or posture == "sleep"
		if solid and solid.CanCollide ~= solidNow then
			solid.CanCollide = solidNow
		end
		me.pos = position
		me.facing = facing
		me.state = state
		me.posture = posture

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
			-- turning on the spot (on its feet): the legs step with what you see
			local shown = flatOf(renderRot.LookVector)
			local turn = legLayer.lastFacing and math.abs(signedAngle(legLayer.lastFacing, shown)) / math.max(dt, 1e-3) or 0
			legLayer.lastFacing = shown
			local standing = posture == "stand" and not (anim.name == "Walk" or anim.name == "Run" or state == "strike" or state == "trans")
			legLayer.turnS = damp(legLayer.turnS or 0, turn, 6, dt)
			local stepping = standing and legLayer.turnS > ((legLayer.k > 0.5) and 0.08 or 0.14)
			legLayer.k = math.clamp(legLayer.k + (stepping and 2 or -2) * dt, 0, 1)
			legLayer.w = smooth(legLayer.k)
			if legLayer.w > 0.01 then
				legLayer.t += animDt * math.clamp(legLayer.turnS * 1.2, 0.35, 0.8)
				sampleClip(clips.Walk, legLayer.t, pose, legLayer.w, LEGS)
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
		local function rotW(name, worldAxis, angle)
			local b = allBones[name]
			if b and math.abs(angle) > 1e-4 then
				add(name, CFrame.fromAxisAngle(b.TransformedWorldCFrame:VectorToObjectSpace(worldAxis), angle))
			end
		end
		-- the head: watching someone (looking round from up high), reaching into the leaves, the snort
		if me.watching and now - (me.watchT or -1e9) > 10 then
			me.watching = nil
		end
		if me.watching and lookWGoal < 0.7 then
			local rel = root.CFrame:VectorToObjectSpace(me.watching - position)
			if Vector3.new(rel.X, 0, rel.Z).Magnitude < SEE_RANGE + 10 then
				lookWGoal = (posture == "lie") and 0.6 or 0.8
				lookYawGoal = yawToward(rel, 0.9)
				lookPitchGoal = 0.06
			end
		end
		if posture == "sleep" or posture == "splay" or state == "trans" or state == "strike" then
			lookWGoal = 0
		end
		lookW += math.clamp(lookWGoal - lookW, -1.2 * dt, 1.2 * dt)
		lookYaw += math.clamp(damp(lookYaw, lookYawGoal, 2.5, dt) - lookYaw, -1.2 * dt, 1.2 * dt)
		lookPitch += math.clamp(damp(lookPitch, lookPitchGoal, 2.5, dt) - lookPitch, -0.9 * dt, 0.9 * dt)
		local yaw, pitch = lookYaw * lookW, lookPitch * lookW
		local jawOpen = 0
		if (me.snort or 0) > 0 then
			me.snort = math.max(0, me.snort - dt * 2.5)
			local s = math.sin((1 - me.snort) * math.pi)
			pitch -= s * 0.06
			jawOpen += s * 0.08
		end
		-- (the long neck turns along its length; the head a little more)
		local right = renderRot.RightVector
		local NECKW = { { "Neck_M", 0.26, 0.4 }, { "Neck1_M", 0.2, 0.2 }, { "Neck2_M", 0.16, 0.15 }, { "Neck3_M", 0.14, 0.1 }, { "Head_M", 0.24, 0.15 } }
		for _, nw in ipairs(NECKW) do
			rotW(nw[1], Vector3.yAxis, yaw * nw[2])
		end
		for _, nw in ipairs(NECKW) do
			rotW(nw[1], right, pitch * nw[3])
		end
		-- the jaw: chewing (the cud, leaves), open for a snort
		if chewing then
			chew = (chew + dt * 1.25) % 1
		end
		me.chewK = damp(me.chewK or 0, chewing and 1 or 0, 4, dt)
		local jaw = math.max(0, math.sin(chew * math.pi * 2)) * 0.07 * me.chewK + jawOpen
		rot("Jaw_M", "side", -jaw)
		-- ears: pricked forward staring, back in a fight, flicking at flies
		local earGoal = (state == "watch" or (state == "walk" and action == "off")) and 1 or ((state == "defend" or state == "strike" or state == "flee") and -1 or 0)
		me.earK = damp(me.earK or 0, earGoal, 5, dt)
		for side, sign in pairs({ L = -1, R = 1 }) do
			if earFlick[side] <= 0 and rng:NextNumber() < dt * ((posture == "sleep") and 0.05 or 0.25) then
				earFlick[side] = 1
			end
			earFlick[side] = math.max(0, earFlick[side] - dt * 3)
			local e = math.sin(earFlick[side] * math.pi) * 0.35
			rot("Ear_" .. side, "fwd", e * sign)
			rot("Ear_" .. side, "side", 0.35 * me.earK)
		end
		-- the tail: swishing at flies standing; up off its rump at a gallop
		me.swishK = damp(me.swishK or 0, (math.noise(clock * 0.3, me.seed + 2) > 0.1 and posture ~= "sleep") and 1 or 0, 2, dt)
		local sw = math.sin(clock * 3.1 + me.seed) * 0.35 * me.swishK
		rotW("Tail0_M", Vector3.yAxis, sw)
		rotW("Tail1_M", Vector3.yAxis, sw * 0.6)
		me.tailUp = damp(me.tailUp or 0, (state == "flee" or (anim.name == "Run")) and 1 or 0, 3, dt)
		rot("Tail0_M", "side", 0.9 * me.tailUp)
		rot("Tail7_M", "side", -0.4 * me.tailUp)
		-- slow breathing lying down
		if posture == "lie" or posture == "sleep" then
			local br = math.sin(clock * (posture == "sleep" and 1.2 or 1.6)) * 0.015
			rot("Spine1Part1_M", "side", br)
			rot("Chest_M", "side", -br)
		end
		for name, bone in pairs(allBones) do
			bone.Transform = pose[name] or CFrame.new()
		end

		snd.update()
		local doing = state .. ":" .. action .. ":" .. posture
		if me.doing ~= doing then
			me.doing = doing
			model:SetAttribute("Doing", doing)
		end
	end

	-- it starts where it was put, standing chewing a moment
	startStand(rng:NextNumber(3, 10))
	return update, root, function()
		local i = table.find(herd, me)
		if i then
			table.remove(herd, i)
		end
		claim(nil)
		if solid and solid ~= root then
			solid:Destroy()
		end
	end
end

-- ============================================================================================
-- every giraffe from one loop: every frame within LOD_NEAR studs of the camera, every 2nd frame within LOD_MID, every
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
		local ok, update, root, stop = pcall(startGiraffe, m)
		if not ok then
			warn("GiraffeBrain: " .. m:GetFullName() .. ": " .. tostring(update))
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

local function stopGiraffe(m)
	local c = running[m]
	running[m] = nil
	if c and c.stop then
		c.stop()
	end
end

for _, m in ipairs(CollectionService:GetTagged("Giraffe")) do
	tryStart(m)
end
CollectionService:GetInstanceAddedSignal("Giraffe"):Connect(tryStart)
CollectionService:GetInstanceRemovedSignal("Giraffe"):Connect(stopGiraffe)
-- (UPDATE 140: this screen takes the giraffes over - each starts again from where it is now, AnimalSync)
AnimalSync.onGain("Giraffe", function()
	for m in pairs(running) do
		stopGiraffe(m)
		AnimalSync.cleanLocal(m)
	end
	for _, m in ipairs(CollectionService:GetTagged("Giraffe")) do
		tryStart(m)
	end
end)

-- (a giraffe whose body streamed out stops; when it streams back in - or comes in late - it starts again)
local rescanAt = 2
local frame = 0
RunService.PreRender:Connect(function(dt)
	frame += 1
	rescanAt -= dt
	if rescanAt <= 0 then
		rescanAt = 2
		for _, m in ipairs(CollectionService:GetTagged("Giraffe")) do
			if not running[m] and m:FindFirstChild("RootPart") then
				tryStart(m)
			end
		end
	end
	now += math.min(dt, 0.35)
	refreshIgnore(dt)
	local camera = workspace.CurrentCamera
	local camPos = camera and camera.CFrame.Position or Vector3.zero
	-- (UPDATE 140: only on the screen that runs this species - AnimalSync; the LOD by the nearest player too, not just
	-- this camera: it runs them for everyone)
	local syncOwned = AnimalSync.owns("Giraffe")
	for m, c in pairs(running) do
		if c.update then
			if not m.Parent or not c.root.Parent then
				stopGiraffe(m)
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
						warn("GiraffeBrain: " .. m:GetFullName() .. ": " .. tostring(err))
						stopGiraffe(m)
					end
				end
			end
		end
	end
end)
