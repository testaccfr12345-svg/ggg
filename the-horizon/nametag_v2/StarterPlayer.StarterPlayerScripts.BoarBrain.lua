-- BoarBrain: ONE client script that runs every wild boar in the game (CollectionService tag "Boar").
-- Put it in StarterPlayer > StarterPlayerScripts as a LocalScript. Each boar model (SKM_Boar_Animations) needs its
-- BoarClips folder (baked clips); the server side is BoarServer (damage, ragdoll, the Hit event for weapons).
--
-- How a wild boar lives (from Sus scrofa research and footage):
--  * a grown boar (the tusked male) lives on its own. Most of its waking day it roots: snout pushed into the soil,
--    shoving and chewing, working slowly forward a step at a time; then it walks on to another patch, head low, nose to
--    the ground. Every so often the head comes up to listen and test the air (more often after a scare).
--  * it has a bed in thick cover (the most sheltered dry spot near where it was put): it noses it over, lies down half
--    on its side, and rests there in the day now and then and sleeps all night (Lighting.ClockTime 20:00-5:30).
--  * it wallows in the shallows at the water's edge (lies down and rolls), gets up and shakes the mud off, and then
--    rubs its flank up and down a tree trunk; it drinks at the edge too.
--  * senses: poor eyes (a person moving in the open within ~30 studs, a still one only within ~9, crouching halves it,
--    trees and bushes hide you), sharp ears (running ~38 studs, walking ~16, crouching ~5, half through a wall - a
--    sound only puts it on alert unless you're right on it), and a superb nose: downwind of you it smells you from
--    ~70 studs, across the wind ~20, upwind only ~6. The wind is workspace.GlobalWind, or a light breeze that slowly
--    swings round when that's zero.
--  * people: it notices something -> freezes, head up, ears forward, snout up sniffing, turning to face it. Sure it's
--    a person -> far off it watches, then slips away at a brisk walk, glancing back; close (or you come at it, or run)
--    it snorts and bolts at a gallop with its tail straight up until it's 60-85 studs off, then stops to listen - and
--    it remembers you for FEAR_TIME s (it runs sooner from you).
--  * pushed about (followed up again and again, cornered with nowhere to go): a threat display - squares up, head low,
--    champing its jaws, snorting, pawing the ground - then a charge with an upward slash of the tusks (damage + a toss
--    into a ragdoll, done by the server), and off it goes. Stumbled on at arm's length, or woken right beside its bed,
--    it may charge at once.
--  * hit (weapons fire model.Hit on the server): it turns on you and charges, carries on past, wheels round and charges
--    again (a couple of times, more if you keep hitting it), then runs off.
--  * crouching (WalkSpeed 9 or less) makes you much harder to see and hear - but not to smell: come from downwind.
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

-- speeds (studs/s): it walks with quick short steps; it gallops off very fast (~40 km/h) - faster than a sprinting player
local WALK_SPEED = 3.6
local BRISK_SPEED = 5.2
local ROOT_STEP_SPEED = 0.9
local CHARGE_SPEED = 22
local FLEE_SPEED = 25
-- ground covered per second by each clip at its normal rate (measured on the planted hooves), so they don't slide
local WALK_GROUND = 2.35
local RUN_GROUND = 13.5
-- the clips' fastest rates (faster than this looks frantic: at a flat-out bolt the hooves slip a little)
local WALK_MAX = 2.3
local RUN_MAX = 1.85
-- turning (radians per second)
local TURN_WALK = 1.8
local TURN_RUN = 4
-- other boars: at least this far apart (centre to centre; a boar is ~6.4 studs long)
local SPACING = 4.5
-- its senses (studs, see the top): eyes, ears, nose
local SEE_RANGE = 30
local SEE_STILL = 0.3
local SEE_CROUCH = 0.5
local SEE_BEHIND = 0.45
local HEAR_RUN, HEAR_WALK, HEAR_CROUCH = 38, 16, 5
local HEAR_KNOW = 6
local SMELL_DOWN, SMELL_SIDE, SMELL_UP = 70, 20, 6
-- a player at or below this WalkSpeed is crouching (the game's crouch is 8)
local CROUCH_SPEED = 9
-- once it knows you're there: closer than FLIGHT_ZONE it bolts (more if you come at it fast, run, or scared it before);
-- within AVOID_RANGE it walks off
local FLIGHT_ZONE = 14
local AVOID_RANGE = 40
-- how far it wanders from where it was put (its bed, wallow and rubbing tree are found within this too)
local HOME_RANGE = 80
-- running off: a line this long, worked out with pathfinding; it runs until the person is SAFE_MIN-SAFE_MAX away
local FLEE_DIST = 40
local SAFE_MIN, SAFE_MAX = 60, 85
-- and it remembers them: for FEAR_TIME s it runs from them sooner, and won't settle with them within FEAR_ZONE
local FEAR_TIME = 90
local FEAR_ZONE = 45
-- after trouble it won't lie down while anyone is within WARY_DIST (until they've been off for WARY_CALM s)
local WARY_DIST = 60
local WARY_CALM = 8
-- the fight: the tusks (snout tip) this close to the player's body is a hit; a charge gives up after CHARGE_GIVE_UP s;
-- hit, it charges SLASH_BUDGET times (+1 each time it's hit again) before it runs off - pushed into it, once
local SLASH_REACH = 1.6
local CHARGE_GIVE_UP = 5
local SLASH_BUDGET = 2
-- the Attack clip: the head down by ATK_LOW, the upward tusk toss from ATK_HIT0 to ATK_HIT1
local ATK_LOW = 0.4
local ATK_HIT0, ATK_HIT1 = 0.5, 0.8
-- the body: the snout and rump this far from its middle; the snout tip in the head bone's space
local NOSE = 3
local RUMP = 3
local SNOUT = Vector3.new(-0.244, 2.194, 0)

local rng = Random.new()

-- ============================================================================================
-- SOUNDS (2026-11-21, made with ElevenLabs - files in "Sounds/Boar", measured against a real wild boar; ids are the
-- uploaded Roblox audio, "rbxassetid://0" = not uploaded yet: skipped). start / stop = the part of the file that is the
-- sound, vol = loudness (vol * 0.5 is used), rate = played faster / slower. A real wild boar is far deeper than a farm
-- pig: grunts ~0.3-0.8 s at ~75-105 Hz; the alarm a short noisy "whoof". Deep grunts and snuffling as it roots, a grunt
-- as it notices someone, the alarm whoof (bolting, squaring up), champing jaws squared up, a growling roar as it
-- charges, the tusks' slash landing, a pained scream-grunt when hit, snoring asleep.
-- One voice at a time: a voice that cuts in stops the old one first (never two boar voices at once).
-- ============================================================================================
local BOAR_SOUNDS = {
	grunt = { { id = "rbxassetid://96422128122549", start = 0.1, stop = 0.65, vol = 7.5, rate = 0.85 }, { id = "rbxassetid://108822680570890", start = 1.05, stop = 1.55, vol = 7, rate = 0.75 }, { id = "rbxassetid://127072419954882", start = 0.7, stop = 1.2, vol = 7, rate = 0.75 } },
	snuffle = { { id = "rbxassetid://99539504328957", start = 0.1, stop = 0.9, vol = 2.5 }, { id = "rbxassetid://137586162918902", start = 0.3, stop = 1.5, vol = 6 } },
	woof = { { id = "rbxassetid://0", start = 0.05, stop = 0.4, vol = 2.3 }, { id = "rbxassetid://0", start = 0.1, stop = 0.4, vol = 2 } },
	champ = { { id = "rbxassetid://0", start = 0.05, stop = 1.25, vol = 3 }, { id = "rbxassetid://0", start = 0.05, stop = 1.35, vol = 3.5 } },
	growl = { { id = "rbxassetid://77723138548657", start = 0, stop = 1.1, vol = 1.6, rate = 0.8 }, { id = "rbxassetid://134896115011180", start = 0.05, stop = 1.2, vol = 1.5, rate = 0.8 } },
	hurt = { { id = "rbxassetid://0", start = 0.05, stop = 0.85, vol = 2.8 }, { id = "rbxassetid://109885006106505", start = 0, stop = 0.85, vol = 3 }, { id = "rbxassetid://134525678778370", start = 0, stop = 0.75, vol = 1.9 } },
	slash = { { id = "rbxassetid://117625136831256", start = 0, stop = 0.45, vol = 1.8 }, { id = "rbxassetid://120123033627349", start = 0.25, stop = 0.65, vol = 1.2 } },
	snore = { { id = "rbxassetid://83193580076338", start = 0.15, stop = 2.2, vol = 5 }, { id = "rbxassetid://127055053620521", start = 0.15, stop = 2.2, vol = 6 } },
}
-- how far each carries (studs)
local BOAR_SOUND_RANGE = { grunt = 60, snuffle = 30, woof = 110, champ = 45, growl = 110, hurt = 120, slash = 50, snore = 25 }
-- the voice: one at a time (hurt > growl > woof > champ > grunt > snuffle > snore); the slash goes alongside
local BOAR_VOICE = { hurt = 7, growl = 6, woof = 5, champ = 4, grunt = 3, snuffle = 2, snore = 1 }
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
-- shared between all boars
-- ============================================================================================
-- baked clips turned into CFrames once
local clipCache = {}
-- every running boar: { model, pos, facing, state, ... }
local herd = {}
-- alarm snorts other boars hear: { pos = where, threat = from where, t = when, run = it bolted }
local alarms = {}
-- the boars' own clock (seconds the brain has run)
local now = 0
-- camera shake when a slash lands on this player (one for all boars)
local shakeTrauma = 0
if localPlayer and RunService.BindToRenderStep then
	RunService:BindToRenderStep("BoarHitShake", Enum.RenderPriority.Camera.Value + 1, function(dt)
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

-- the ragdoll from a slash (the server breaks the joints; this client, which owns the character, does the physics)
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

-- the boars' models and the players' characters, for rays (refreshed every second)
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

-- the neck and head (rooting while stepping takes these from the rooting clip and the legs from the walk)
local NECK = {
	Chest_M = 0.4, Neck_M = 1, Head_M = 1, Jaw_M = 1, Eye_L = 1, Eye_R = 1, Ear1_L = 1, Ear2_L = 1, Ear3_L = 1,
	Ear1_R = 1, Ear2_R = 1, Ear3_R = 1,
}
-- the tusk slash at a gallop: the attack's head, neck and forequarters on the gallop's legs
local SLASH = {
	Spine1_M = 0.5, Chest_M = 1, Neck_M = 1, Head_M = 1, Jaw_M = 1, Eye_L = 1, Eye_R = 1, Ear1_L = 1, Ear2_L = 1,
	Ear3_L = 1, Ear1_R = 1, Ear2_R = 1, Ear3_R = 1,
}
-- the legs (stepping round on the spot uses the walk on these only)
local LEGS = {}
for _, side in ipairs({ "L", "R" }) do
	for _, b in ipairs({ "Hip_", "Knee_", "Ankle_", "Toes1_", "Toes2_", "Toes3_", "Scapula_", "Shoulder_", "Elbow_", "Wrist_", "Fingers1_", "Fingers2_", "Fingers3_" }) do
		LEGS[b .. side] = 1
	end
end

-- ============================================================================================
-- one boar: everything below runs once per boar model; it returns the boar's per-frame update
-- ============================================================================================
local function startBoar(model)
	local root = model:WaitForChild("Boar", 10)
	if not root or not root:IsA("BasePart") then
		return nil
	end
	-- the mesh's middle is this far above its hooves
	local BODY_UP = root.Size.Y / 2
	local folder = model:WaitForChild("BoarClips", 10)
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
	-- each bone's axes (side = the boar's right, up, fwd = toward its tail) in that bone's own space
	local rig = {}
	for name, bone in pairs(allBones) do
		local rest = root.CFrame:ToObjectSpace(bone.WorldCFrame)
		rig[name] = {
			side = rest:VectorToObjectSpace(Vector3.xAxis),
			up = rest:VectorToObjectSpace(Vector3.yAxis),
			fwd = rest:VectorToObjectSpace(Vector3.zAxis),
		}
	end

	-- clips (shared between boars)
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
		warn("BoarBrain: " .. model:GetFullName() .. " is missing clips in BoarClips")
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
	-- or sniffs along; the tusk toss at a gallop)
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

	-- this boar in the shared list
	local me = { model = model, pos = position, facing = facing, state = "root", root = root, seen = setmetatable({}, { __mode = "k" }), restNeed = rng:NextNumber(0, 0.4), seed = rng:NextNumber(1, 99), sensedAt = setmetatable({}, { __mode = "k" }), sensedPos = setmetatable({}, { __mode = "k" }) }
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
		-- another boar right in front: slows down (over a step or two, no sudden stop)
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
		-- the water's edge: out from home in 24 directions until the water (stopping at a cliff or a wall)
		local wallow, drink = nil, nil
		local wd, dd = math.huge, math.huge
		for k = 0, 23 do
			local dir = rotateFlat(Vector3.xAxis, k * math.pi / 12)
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

	-- ---- sounds: a few ready Sound objects on the boar (loaded at the start, reused - they play on the exact frame)
	local snd = { pool = {}, voice = { untilT = 0 }, queue = {}, hitSeen = model:GetAttribute("AttackUntil"), nextGrunt = now + rng:NextNumber(2, 6), nextSnuffle = now + rng:NextNumber(3, 8), nextSnore = 0, nextChamp = 0, lastState = state }
	do
		local preload = {}
		for kind, list in pairs(BOAR_SOUNDS) do
			snd.pool[kind] = {}
			local range = BOAR_SOUND_RANGE[kind] or 40
			for _, e in ipairs(list) do
				if e.id and e.id ~= "rbxassetid://0" then
					local att = Instance.new("Attachment")
					att.Name = "Sound_" .. kind
					att.Parent = root
					local so = Instance.new("Sound")
					so.SoundId = e.id
					so.RollOffMode = Enum.RollOffMode.LinearSquare
					so.RollOffMinDistance = math.min(18, range * 0.25)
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
		-- (one whoof at a time: it can flip between bolting and squaring up)
		if kind == "woof" then
			if now < (snd.woofUntil or 0) then
				return
			end
			snd.woofUntil = now + 2.5
		end
		local where = root.Position + facing * 1.5
		local cam = workspace.CurrentCamera
		if cam and (cam.CFrame.Position - where).Magnitude > (BOAR_SOUND_RANGE[kind] or 40) then
			return
		end
		local prio = BOAR_VOICE[kind]
		local v = snd.voice
		-- (cutting in over its own voice: the old one is gone in 0.06 s and the new one starts right after it)
		local wait = 0
		if prio and now < v.untilT + 0.1 then
			if v.snd and prio > (BOAR_VOICE[v.kind] or 0) then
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
		so.PlaybackSpeed = (e.rate or 1) * rng:NextNumber(0.94, 1.06)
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
	function snd.later(delay, kind, volMul)
		table.insert(snd.queue, { t = now + delay, kind = kind, vol = volMul })
	end
	-- once a frame: what's due; the scream when hit; a grunt noticing someone, the growl charging; grunts and
	-- snuffling rooting; champing squared up; snoring asleep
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
		if state ~= snd.lastState then
			if state == "alert" then
				snd.play("grunt")
			elseif state == "charge" then
				snd.play("growl")
			end
			snd.lastState = state
		end
		if state == "root" or state == "stand" or state == "drink" or state == "rub" then
			if now >= snd.nextGrunt then
				snd.nextGrunt = now + rng:NextNumber(4, 10)
				snd.play("grunt", rng:NextNumber(0.75, 1))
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
	-- what it does
	-- ============================================================================================
	-- an alarm snort the other boars near it hear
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
		boutLeft = rng:NextNumber(40, 120)
		playClip("Eat", 1, 0.6)
	end
	local function startStand()
		setState("stand", "look")
		me.activity = "stand"
		boutLeft = rng:NextNumber(5, 14)
		playClip((clips.IdleLook and rng:NextNumber() < 0.6) and "IdleLook" or "Idle", 1, 0.6, 0)
	end
	-- something's there: freezes, head up, turned to it, listening and sniffing the air
	local function startAlert(at, how)
		if state ~= "alert" then
			setState("alert", how == "smell" and "sniff" or "listen")
			me.activity = "alert"
			me.knowT = 0
			actionLeft = rng:NextNumber(3, 6)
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
		-- noses the bed over first (rooting out a hollow), then lies down
		setState("lieDown", "nose")
		me.activity = "lie"
		playClip("Eat", 1, 0.5)
	end
	local function startGetUp(fast)
		setState("getUp", "rise")
		playClip("SleepStand", fast and 1.7 or 1, fast and 0.25 or 0.45, 0)
	end
	-- the route for a long flight: pathfinding to a spot SAFE studs from the threat, tried in a fan of directions away from
	-- it (straight away first, then wider, even round past them); worked out in the background - meanwhile it runs along
	-- the best clear line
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
				-- (a finished route is used straight away) - it joins it at the point nearest where it is now and goes on
				-- from there; it never runs back along it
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
	-- off at a gallop, tail up (with an alarm snort as it goes)
	local function startFlee(from, snort)
		threat = from
		if isDown() then
			if state ~= "getUp" then
				startGetUp(true)
			end
			me.afterUp = "flee"
			return
		end
		local away = flatOf(position - from)
		fleeGoal = escapeGoal(from, FLEE_DIST) or (position + away * 20)
		me.safeDist = rng:NextNumber(SAFE_MIN, SAFE_MAX)
		flight.safe = me.safeDist + 6
		flight.path = nil
		me.replanT = 2
		planFlight(from)
		me.wade = false
		setState("flee", "run")
		me.activity = "flee"
		if snort then
			me.snort = 1
			snd.play("woof")
		end
		if speed < 3 and clips.IdleToRun and anim.name ~= "Run" then
			-- (the burst start)
			playClip("IdleToRun", 1, 0.12, 0)
		else
			playClip("Run", 1, 0.2)
		end
		raiseAlarm(from, true)
	end
	-- slips away at a brisk walk (false if there's nowhere to go)
	local function startAvoid(from)
		local goal = escapeGoal(from, rng:NextNumber(25, 40))
		if not goal then
			return false
		end
		threat = from
		startWalk(goal, BRISK_SPEED, "avoid", false)
		me.activity = "avoid"
		return true
	end
	-- a fight starts (or a fresh hit adds to it): hit, it goes SLASH_BUDGET times; pushed into it, once
	local function beginFight(p, angry)
		if not (state == "threat" or state == "charge" or state == "slash") then
			me.landed, me.slashes = 0, 0
			me.budget = angry and SLASH_BUDGET or 1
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
		me.landed, me.slashes = 0, 0
		me.fearUntil = now + FEAR_TIME
		foe = nil
		startFlee(from, false)
	end
	-- the threat display: squares up, head low, jaws champing, snorting, pawing the ground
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
		me.pawCool = rng:NextNumber(0.2, 0.8)
		me.snortCool = rng:NextNumber(0.1, 0.5)
		if gaitVel < 1 then
			playClip("Idle", 1.4, 0.3, 0)
		end
		raiseAlarm(p.root.Position, false)
	end
	local function startCharge()
		setState("charge", "run")
		hitSent = false
		if speed < 3 and clips.IdleToRun and anim.name ~= "Run" then
			playClip("IdleToRun", 1, 0.12, 0)
		else
			playClip("Run", 1, 0.2)
		end
	end
	-- the tusk slash: head down, then tossed up through them
	local function startSlash()
		hitSent = false
		if speed > 6 then
			-- at a gallop: the legs keep running, the head and forequarters do the toss
			setState("slash", "run")
			headLayer.name, headLayer.t = "Attack", ATK_LOW - 0.14
		else
			-- close and slow: the whole-body lunge
			setState("slash", "stand")
			playClip("Attack", 1, 0.2, 0.18)
			speed = math.max(speed, 5)
		end
	end
	-- the slash lands (only the player who was hit reports it)
	local function sendSlash(p)
		if hitSent then
			return
		end
		hitSent = true
		snd.play("slash")
		me.landed = (me.landed or 0) + 1
		if p.player == localPlayer then
			shakeTrauma = math.min(1, shakeTrauma + 0.8)
			if strikeRemote and strikeRemote:IsA("RemoteEvent") then
				-- (not through a wall / gate someone built - BuildCover, 2026-12-01)
				if require(game:GetService("ReplicatedStorage"):WaitForChild("BuildCover")).clear(position) then
					strikeRemote:FireServer("slash", facing)
				end
			end
		elseif p.player and p.player:IsA("Player") then
			-- (UPDATE 140: another player's - their own screen sends it, AnimalSync)
			if strikeRemote and strikeRemote:IsA("RemoteEvent") and require(game:GetService("ReplicatedStorage"):WaitForChild("BuildCover")).clear(position) then
				AnimalSync.strike(p.player, strikeRemote, "slash", facing)
			end
		elseif p.npc and require(game:GetService("ReplicatedStorage"):WaitForChild("BuildCover")).clear(position) then
			-- (a zombie / caveman: NpcThreats reports it - BoarServer SLASH_DAMAGE)
			NpcThreats.hit(model, p.character, 18, position, 1.6)
		end
	end
	-- after a slash: round again if it's still angry and has charges left, else off
	local function afterSlash()
		local tp = foe and foe.root
		local budget = me.budget or 1
		local d = tp and tp.Parent and flatDist(tp.Position, position) or math.huge
		if d < 30 and (me.landed or 0) < budget and (me.slashes or 0) < budget + 1 and (me.angry or d < 8) then
			-- wheels round to face them
			setState("threat", "stare")
			stateTime = me.angry and 0.3 or 0.8
		else
			endFight(tp and tp.Position or (position - facing * 5))
		end
	end

	-- next thing to do when a bout of rooting is over: mostly another patch; now and then a rest in its bed, a wallow
	-- (then a rub on its tree), a drink, or standing a while
	local function nextActivity()
		if isNight() then
			return "rest"
		end
		local w = {
			root = 0.55,
			stand = 0.08,
			rest = 0.06 + me.restNeed * 0.45,
			wallow = (sites.wallow and now - (me.wallowedAt or -1e9) > 300) and 0.09 or 0,
			rub = (sites.rub and now - (me.rubbedAt or -1e9) > 150) and (me.muddy and 0.8 or 0.06) or 0,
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
			startLieDown()
		elseif kind == "wallow" and sites.wallow and flatDist(position, sites.wallow.shore) < 4 then
			setState("wallow", "in")
			me.activity = "wallow"
			me.wade = true
		elseif kind == "drink" and sites.drink and flatDist(position, sites.drink.stand) < 3 then
			setState("drink", "face")
			me.activity = "drink"
		elseif kind == "rub" and sites.rub and flatDist(position, sites.rub.stand) < 2.5 then
			setState("rub", "line")
			me.activity = "rub"
		elseif kind == "avoid" then
			-- far enough: stops and looks back, listening
			startAlert(threat or (position - facing * 10), "hear")
			actionLeft = rng:NextNumber(3, 6)
		else
			startRoot()
		end
	end
	local function begin(kind)
		if isNight() then
			kind = "rest"
		end
		if kind == "root" then
			-- a fresh patch 14-36 studs on, away from trouble, not too far from home
			local dir = rotateFlat(facing, rng:NextNumber(-1.5, 1.5))
			if flatDist(position, home) > HOME_RANGE * 0.6 then
				dir = (dir + flatOf(home - position) * 1.5).Unit
			end
			if me.avoidFrom and now < (me.avoidUntil or 0) then
				dir = (dir + flatOf(position - me.avoidFrom) * 2).Unit
			end
			local goal = findGoal(dir, rng:NextNumber(14, 36), 10)
			if goal and flatDist(goal, position) > 6 then
				startWalk(goal, WALK_SPEED, "patch", false)
			else
				startRoot()
			end
		elseif kind == "stand" then
			startStand()
		elseif kind == "rest" then
			if sites.bed and flatDist(position, sites.bed) > 3 then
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

		-- touching it (anywhere along its body), it knows at once
		if closest and not closest.ragdolled then
			local rel = closest.root.Position - position
			local along = math.clamp(rel:Dot(facing), -RUMP, NOSE)
			if flatDist(closest.root.Position, position + facing * along) < 1.8 and math.abs(rel.Y) < 6 then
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
				local who = { player = attacker, character = character, root = aroot }
				if flatDist(aroot.Position, position) < 25 then
					local fighting = state == "threat" or state == "charge" or state == "slash"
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
		local engaged = state == "threat" or state == "charge" or state == "slash" or state == "flee"

		-- ----- another boar's alarm snort -----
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
		if p and not p.ragdolled and not engaged then
			local knows = p.aware >= 0.6
			local wasKnown = known[p.player]
			known[p.player] = knows or nil
			local from = p.fresh and p.root.Position or p.lastPos
			if knows then
				me.wary, me.waryQuiet = true, 0
				me.avoidFrom, me.avoidUntil = from, now + 60
			end
			if knows and not wasKnown and p.dist < 4.5 then
				-- stumbled on at arm's length (or woken right beside it): it goes for them, or bolts
				local fight = rng:NextNumber() < (isDown() and 0.55 or 0.4)
				if fight then
					beginFight(p, false)
					if isDown() then
						startThreat(p)
					else
						startCharge()
					end
				else
					startFlee(from, true)
				end
			elseif knows and isDown() then
				if state ~= "getUp" then
					-- awake and sure of them: up and off (close), or up to see (further)
					local close = p.dist < FLIGHT_ZONE * 1.3
					startGetUp(close)
					me.afterUp = close and "flee" or "alert"
					threat = from
				end
			elseif knows and not p.fresh then
				-- it knows they're about but has lost them: stays watching where they were
				if state == "root" or state == "stand" or state == "drink" or state == "rub" or (state == "walk" and action ~= "avoid") then
					startAlert(from, "hear")
				end
			elseif knows and state ~= "wallow" then
				local zone = FLIGHT_ZONE
				if p.approach > 5 then
					zone += 6
				end
				if p.speed > 18 then
					zone += 5
				end
				local scared = now < (me.fearUntil or 0)
				if scared then
					zone += 12
				end
				if flatOf(from - position):Dot(facing) > 0.8 and p.approach > 2 then
					-- coming at it head-on
					zone += 3
				end
				if p.crouch then
					zone *= 0.75
				end
				if clock - (me.pushT or -100) > 30 then
					me.pushCount = 0
				end
				if p.dist < zone or (p.approach > 6 and p.dist < zone * 1.7) then
					-- (pushed about by them again and again, right up close: it turns on them)
					if p.dist < 10 then
						me.pushCount = (me.pushCount or 0) + 1
						me.pushT = clock
					end
					if (me.pushCount or 0) >= 3 and p.dist < 9 then
						me.pushCount = 0
						beginFight(p, false)
						startThreat(p)
					else
						startFlee(from, true)
					end
				elseif p.dist < AVOID_RANGE or (scared and p.dist < FEAR_ZONE) then
					if not (state == "walk" and action == "avoid") and not startAvoid(from) then
						startFlee(from, true)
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
		if state == "wallow" and p and not p.ragdolled and p.aware >= 0.6 and action ~= "up" and action ~= "shake" then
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

		-- night: off to its bed
		if isNight() and (state == "root" or state == "stand" or (state == "walk" and (action == "patch" or action == "go"))) and not (me.wary and me.nearDist < WARY_DIST) then
			if sites.bed and flatDist(position, sites.bed) > 3 then
				startWalk(sites.bed, WALK_SPEED, "bed", true)
			else
				startLieDown()
			end
		end

		-- ============================================================================================
		-- states
		-- ============================================================================================
		if state == "root" then
			-- snout in the soil, shoving and chewing; now and then a slow step on (head still down), or the head comes up
			-- a moment to listen and sniff the air
			boutLeft -= dt
			actionLeft -= dt
			if action == "dig" then
				chewing = true
				if anim.name ~= "Eat" and anim.name ~= "Walk" then
					playClip("Eat", 1, 0.6)
				end
				speed = damp(speed, 0, 6, dt)
				if actionLeft <= 0 then
					-- (rooting works along a line, more or less, staying near home and away from trouble)
					local dir = facing
					if flatDist(position, home) > HOME_RANGE then
						dir = (dir + flatOf(home - position) * 2).Unit
					end
					if me.avoidFrom and now < (me.avoidUntil or 0) then
						dir = (dir + flatOf(position - me.avoidFrom) * 1.5).Unit
					end
					dir = rotateFlat(dir, rng:NextNumber(-0.6, 0.6))
					target = position + dir * rng:NextNumber(0.8, 2.2)
					action = "step"
					actionLeft = 4
				end
				me.liftCool = (me.liftCool or rng:NextNumber(12, 35)) - dt
				if me.liftCool <= 0 and action == "dig" then
					-- (more watchful after a scare)
					me.liftCool = now < (me.fearUntil or -1e9) + 180 and rng:NextNumber(6, 14) or rng:NextNumber(16, 45)
					action = "lift"
					actionLeft = rng:NextNumber(2, 4)
				end
			elseif action == "step" then
				headLayer.goal = 1
				local arrived, blocked = moveToward(target, ROOT_STEP_SPEED, dt, 0.9)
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
			if boutLeft <= 0 and action == "dig" then
				begin(nextActivity())
			end
		elseif state == "stand" then
			-- stands a while looking about, listening, testing the air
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
			-- frozen, head up, ears forward, snout up sniffing; the body comes round to face it (a short thick neck)
			speed = damp(speed, 0, 6, dt)
			if speed > 0.3 then
				moveFlat(facing, speed * dt)
			end
			local at = me.alertAt
			if p and p.aware >= 0.15 and not p.ragdolled then
				actionLeft = math.max(actionLeft, 1.5)
				at = (p.how == "smell" and p.aware < 0.6) and (position - windDir() * 12) or p.lastPos
				me.alertAt = at
				if p.aware >= 0.6 and p.fresh then
					me.knowT = (me.knowT or 0) + dt
				end
			end
			sniffAir = action == "sniff" or math.sin(stateTime * 1.3) > 0.3
			if at then
				local rel = root.CFrame:VectorToObjectSpace(at - (position + Vector3.new(0, 2.5, 0)))
				lookWGoal = 1
				lookYawGoal = yawToward(rel, 0.8)
				lookPitchGoal = math.clamp(math.atan2(rel.Y, Vector3.new(rel.X, 0, rel.Z).Magnitude), -0.3, 0.4)
				if math.abs(signedAngle(facing, flatOf(at - position))) > 0.5 then
					facing = turnToward(facing, flatOf(at - position), 1.4 * dt)
				end
			end
			actionLeft -= dt
			if (me.knowT or 0) > 8 and p then
				-- watched them long enough: it moves off, away from them
				me.knowT = 0
				if not startAvoid(p.lastPos) then
					actionLeft = 2
				end
			elseif actionLeft <= 0 then
				if now < (me.fearUntil or 0) and p and p.dist < SAFE_MAX and p.aware >= 0.3 then
					-- still scared of them: stays up, listening
					actionLeft = rng:NextNumber(2, 4)
				elseif me.avoidFrom and now < (me.avoidUntil or 0) then
					-- (moves on to feed somewhere else)
					begin("root")
				else
					startRoot()
				end
			end
		elseif state == "walk" then
			local spd = me.walkSpeed or WALK_SPEED
			if action == "avoid" and p and not p.ragdolled and p.aware >= 0.6 and p.fresh and (p.dist < 7 or (p.approach > 3 and p.dist < 12)) then
				-- they're following it right up: it bolts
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
					-- head low, nose to the ground as it goes
					headLayer.goal = 0.45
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
				local arrived, blocked = moveToward(s.spot, 1.6, dt, TURN_WALK)
				if arrived or (blocked and stateTime > 2) or stateTime > 10 then
					action = "down"
					stateTime = 0
					playClip("SleepStand", -0.85, 0.4, clips.SleepStand.length)
				end
			elseif action == "down" then
				speed = damp(speed, 0, 8, dt)
				if clipDone() then
					action = "roll"
					stateTime = 0
					actionLeft = rng:NextNumber(8, 16)
					playClip("Sleep", 1, 0.5)
				end
			elseif action == "roll" then
				-- rolls over onto its side and back in the mud, resting between rolls
				speed = 0
				actionLeft -= dt
				local cyc = math.sin(stateTime * 0.9)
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
				if stateTime > 2.5 then
					action = "fold"
					-- the get-up played backwards
					playClip("SleepStand", -0.85, 0.4, clips.SleepStand.length)
				end
			elseif clipDone() then
				setState("lie", isNight() and "sleep" or "rest")
				playClip("Sleep", 1, 0.5)
				actionLeft = rng:NextNumber(20, 50)
				boutLeft = rng:NextNumber(60, 180)
			end
		elseif state == "lie" then
			-- lying half on its side: resting (ears flicking, lifting its head at a sound) or asleep; at night till morning
			speed = 0
			boutLeft -= dt
			actionLeft -= dt
			local night = isNight()
			if actionLeft <= 0 then
				action = (night or rng:NextNumber() < 0.5) and "sleep" or "rest"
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
				if boutLeft <= 0 then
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
				facing = turnToward(facing, flatOf(tp.Position - position), (d < 12 and 3.2 or 1.6) * dt)
				local rel = root.CFrame:VectorToObjectSpace(tp.Position - (position + Vector3.new(0, 2.5, 0)))
				lookWGoal = 1
				lookYawGoal = yawToward(rel, 0.6)
				lookPitchGoal = -0.28
				champ = true
				me.snortCool = (me.snortCool or 1) - dt
				if me.snortCool <= 0 then
					me.snortCool = rng:NextNumber(1.2, 2.6)
					me.snort = 1
					snd.play("woof")
				end
				me.pawCool = (me.pawCool or 1) - dt
				if me.pawCool <= 0 and (me.pawT or 9) >= 0.8 then
					me.pawCool = rng:NextNumber(1.4, 2.8)
					me.pawT = 0
				end
				local v = tp.AssemblyLinearVelocity
				local coming = Vector3.new(v.X, 0, v.Z):Dot(flatOf(position - tp.Position)) > 1.5
				local pressing = me.angry or d < 7 or (coming and d < 13)
				local squared = math.abs(signedAngle(facing, flatOf(tp.Position - position))) < 0.35
				if (me.landed or 0) >= (me.budget or 1) or (me.slashes or 0) >= (me.budget or 1) + 1 then
					-- it's had its fight: it leaves them
					endFight(tp.Position)
				elseif foe.character and foe.character:GetAttribute("Ragdolled") then
					-- they're down: stands over them snorting; goes again once they're up (if it's still angry)
					stateTime = math.min(stateTime, 0.6)
				elseif not pressing and stateTime > 2.5 then
					-- they've backed off: it moves off (and remembers them)
					me.fearUntil = now + FEAR_TIME
					foe = nil
					me.angry = false
					if not startAvoid(tp.Position) then
						startFlee(tp.Position, false)
					end
				elseif stateTime > (me.angry and 0.6 or 1.5) and pressing and squared then
					if flatDist(position + facing * NOSE, tp.Position) < 2.6 then
						startSlash()
					else
						startCharge()
					end
				end
			end
		elseif state == "charge" then
			-- head low, straight at them, leading a moving target a little
			local tp = foe and foe.root
			if not tp or not tp.Parent then
				endFight(position - facing * 5)
			else
				local v = tp.AssemblyLinearVelocity
				local aim = tp.Position + Vector3.new(v.X, 0, v.Z) * 0.3
				local _, blocked = moveToward(aim, CHARGE_SPEED, dt, TURN_RUN, true)
				local rel = root.CFrame:VectorToObjectSpace(tp.Position - (position + Vector3.new(0, 2, 0)))
				lookWGoal = 1
				lookYawGoal = yawToward(rel, 0.5)
				lookPitchGoal = -0.3
				local d = flatDist(position, tp.Position)
				-- (the head goes down a few strides out, so the toss comes up through them)
				if flatDist(position + facing * NOSE, tp.Position) < 1.6 + speed * 0.2 then
					startSlash()
				elseif stateTime > CHARGE_GIVE_UP or d > 45 or (blocked and stateTime > 1.5) then
					-- (a charge that couldn't get to them counts too - it charged for ever at someone it couldn't reach, 2026-11-29)
					me.slashes = (me.slashes or 0) + 1
					if me.angry and d < 25 and (me.slashes or 0) < (me.budget or 1) + 1 then
						setState("threat", "stare")
						stateTime = 0.4
					else
						endFight(tp.Position)
					end
				end
			end
		elseif state == "slash" then
			local tp = foe and foe.root
			local at = action == "stand" and anim.t or headLayer.t
			if action == "run" then
				-- drives on through them, slowing a little
				speed = damp(speed, 11, 2, dt)
				if tp and tp.Parent and at < ATK_HIT0 then
					facing = turnToward(facing, flatOf(tp.Position - position), 2.2 * dt)
				end
				if not moveFlat(facing, speed * dt) then
					speed = damp(speed, 0, 8, dt)
				end
			elseif action == "stand" then
				speed = damp(speed, 0, 3, dt)
				if tp and tp.Parent and at < ATK_HIT0 + 0.05 then
					facing = turnToward(facing, flatOf(tp.Position - position), 2.5 * dt)
				end
				moveFlat(facing, speed * dt)
			else
				-- carries on past them, then wheels round
				speed = damp(speed, 9, 2, dt)
				if not moveFlat(facing, speed * dt) then
					speed = damp(speed, 0, 8, dt)
				end
			end
			if action ~= "through" and tp and tp.Parent and not hitSent and at >= ATK_HIT0 and at <= ATK_HIT1 then
				local head = allBones.Head_M
				if head then
					local hc = head.TransformedWorldCFrame
					local reach = math.min(closestPartDistance(hc * SNOUT, foe.character), closestPartDistance(hc * (SNOUT * 0.55), foe.character))
					if reach < SLASH_REACH then
						sendSlash(foe)
					end
				end
			end
			if action ~= "through" and at >= 1.02 then
				me.slashes = (me.slashes or 0) + 1
				if action == "run" then
					setState("slash", "through")
					me.throughT = rng:NextNumber(0.5, 0.9)
				else
					afterSlash()
				end
			elseif action == "through" and stateTime > (me.throughT or 0.7) then
				afterSlash()
			end
		elseif state == "flee" then
			-- runs until they're SAFE studs away: along its route (or straight away while the route is worked out); if they
			-- keep after it, it re-plans from where they are now
			local threatPos = (p and not p.ragdolled and p.aware >= 0.6 and p.fresh and p.root.Position) or threat or flight.from or (position - facing * 20)
			threat = threatPos
			local goal = fleeGoal
			if flight.path then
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
				arrived, blocked = moveToward(goal, FLEE_SPEED, dt, TURN_RUN, true)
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
			if p and not p.ragdolled and p.fresh and p.dist < 45 and me.replanT <= 0 and (p.approach > 3 or not flight.path) then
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
				-- pulling up: gallop, trot, walk, stand
				speed = damp(speed, 0, 2.2, dt)
				if speed < 1.2 or blocked then
					startAlert(threatPos, "hear")
					actionLeft = rng:NextNumber(5, 9)
				end
			elseif far >= (me.safeDist or SAFE_MIN) and stateTime > 1.5 then
				-- far enough: pulls up, turns and listens - and remembers them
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
				elseif p and p.dist < 7 and not p.ragdolled then
					-- cornered: it turns on them
					beginFight(p, false)
					startThreat(p)
				else
					me.fearUntil = now + FEAR_TIME
					startAlert(threatPos, "hear")
					actionLeft = rng:NextNumber(4, 7)
				end
			end
		end

		do
			local tryingToMove = state == "walk" or state == "flee" or state == "charge" or (state == "root" and action == "step") or (state == "wallow" and action == "in")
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
						me.slashes = (me.slashes or 0) + 1
						setState("threat", "stare")
						stateTime = 0.5
					elseif state == "wallow" then
						action = "down"
						stateTime = 0
						playClip("SleepStand", -0.85, 0.4, clips.SleepStand.length)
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

		-- tired legs: the need to lie down
		if state == "lie" then
			me.restNeed = math.max(0, me.restNeed - dt / 120)
		else
			me.restNeed = math.min(1.2, me.restNeed + dt / 400)
		end

		-- keeps its distance from other boars
		if state ~= "lie" and state ~= "lieDown" and state ~= "getUp" and state ~= "slash" and state ~= "wallow" and state ~= "rub" then
			for _, o in ipairs(herd) do
				if o ~= me and o.model.Parent then
					local off = Vector3.new(position.X - o.pos.X, 0, position.Z - o.pos.Z)
					if off.Magnitude < SPACING and math.abs(o.pos.Y - position.Y) < 5 then
						local away = off.Magnitude > 0.05 and off.Unit or rotateFlat(Vector3.xAxis, rng:NextNumber(0, 6.28))
						moveFlat(away, math.min(SPACING - off.Magnitude, 2.5 * dt))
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
			local f = position + facing * 2.2
			local b = position - facing * 2.2
			local gf = groundAt(f.X, f.Z, position.Y) or position.Y
			local gb = groundAt(b.X, b.Z, position.Y) or position.Y
			local right = facing:Cross(Vector3.yAxis)
			local l = position - right * 0.7
			local r = position + right * 0.7
			local gl = groundAt(l.X, l.Z, position.Y) or position.Y
			local gr = groundAt(r.X, r.Z, position.Y) or position.Y
			local pitch = math.clamp(math.atan2(gf - gb, 4.4), -0.35, 0.35)
			local roll = math.clamp(math.atan2(gr - gl, 1.4), -0.2, 0.2) * 0.6
			local up = CFrame.fromAxisAngle(right, pitch) * CFrame.fromAxisAngle(facing, -roll)
			groundUp = groundUp:Lerp(up:VectorToWorldSpace(Vector3.yAxis), math.min(1, dt * 5)).Unit
		end

		-- the walk/run clip runs with how fast it really goes (no sliding hooves)
		local moved = Vector3.new(position.X - lastFootPos.X, 0, position.Z - lastFootPos.Z)
		lastFootPos = position
		gaitVel = damp(gaitVel, moved.Magnitude / math.max(dt, 1e-3), 10, dt)
		if state == "charge" or (state == "flee" and action ~= "stop") or (state == "slash" and action ~= "stand") then
			if anim.name == "IdleToRun" and not clipDone() then
				-- (the burst start plays out)
			elseif anim.name ~= "Run" then
				playClip("Run", 1, anim.name == "IdleToRun" and 0.08 or 0.2)
			end
			if anim.name == "Run" then
				anim.speed = math.clamp(math.max(gaitVel, 8) / RUN_GROUND, 0.6, RUN_MAX)
			end
		elseif not (state == "slash" or isDown() or (state == "wallow" and action ~= "in" and action ~= "shake")) then
			local moving = state == "walk" or (state == "root" and action == "step") or (state == "wallow" and action == "in") or gaitVel > 1 or anim.name == "Walk" or anim.name == "Run"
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
		local scrub = rubW * math.sin(clock * 4.2) * 0.32
		local inward = rubW * 0.1 * (me.rubSide or 1)
		renderPos = renderPos:Lerp(position, 1 - math.exp(-18 * dt))
		renderRot = renderRot:Lerp(frame.Rotation, 1 - math.exp(-10 * dt))
		local rootCF = (CFrame.new(renderPos) * renderRot * CFrame.new(inward, 0, -scrub) * CFrame.Angles(0, 0, -roll)) + Vector3.yAxis * GroundContact.offset(model)
		local cfs = table.create(#parts)
		for i, part in ipairs(parts) do
			cfs[i] = rootCF * offsets[i]
		end
		workspace:BulkMoveTo(parts, cfs, Enum.BulkMoveMode.FireCFrameChanged)
		local solidNow = not isDown() and state ~= "wallow" and state ~= "charge" and state ~= "slash"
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
			local standing = not (anim.name == "Walk" or anim.name == "Run" or anim.name == "IdleToRun" or state == "slash" or isDown() or state == "wallow")
			local stepping = standing and turn > 0.2
			legLayer.k = math.clamp(legLayer.k + (stepping and 5 or -2.5) * dt, 0, 1)
			legLayer.w = smooth(legLayer.k)
			if legLayer.w > 0.01 then
				legLayer.t += animDt * math.clamp(turn * 1.3, 0.45, 1.3)
				sampleClip(clips.Walk, legLayer.t, pose, legLayer.w, LEGS)
			end
		end
		do
			-- the head layer: the rooting head while it steps (all the way) or walks (part way), the tusk toss at a gallop
			local tossing = state == "slash" and action == "run"
			local want = tossing and 1 or headLayer.goal
			if want > 0 then
				headLayer.amt = tossing and 1 or damp(headLayer.amt, want, 3, dt)
			end
			-- (a gentle ramp: starts and ends slowly)
			local rate = tossing and 8 or (headLayer.name == "Attack" and 3 or 1.4)
			headLayer.k = math.clamp(headLayer.k + (want > 0 and 1 or -1) * rate * dt, 0, 1)
			headLayer.w = smooth(headLayer.k) * headLayer.amt
			if headLayer.w < 0.02 and not tossing then
				headLayer.name = "Eat"
			end
			headLayer.t += animDt
			if headLayer.w > 0.01 then
				sampleClip(clips[headLayer.name], headLayer.t, pose, headLayer.w, headLayer.name == "Attack" and SLASH or NECK)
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
		-- pawing the ground (the threat display): the forefoot lifts (knee bent), strikes forward and scrapes back
		if (me.pawT or 9) < 0.8 then
			me.pawT += dt
			local t = me.pawT
			local sh, el, wr
			if t < 0.25 then
				local k = t / 0.25
				sh, el, wr = mix(0, 0.3, k), mix(0, 0.2, k), mix(0, -1.6, k)
			elseif t < 0.38 then
				local k = (t - 0.25) / 0.13
				sh, el, wr = mix(0.3, 0, k), mix(0.2, 0.3, k), mix(-1.6, -0.1, k)
			elseif t < 0.62 then
				local k = (t - 0.38) / 0.24
				sh, el, wr = mix(0, -0.05, k), mix(0.3, -0.3, k), mix(-0.1, 0, k)
			else
				local k = (t - 0.62) / 0.18
				sh, el, wr = mix(-0.05, 0, k), mix(-0.3, 0, k), 0
			end
			rot("Shoulder_R", "side", sh)
			rot("Elbow_R", "side", el)
			rot("Wrist_R", "side", wr)
		end
		-- head and neck: looking at things (yaw = left/right, pitch = up/down), the snout up testing the air, the snort's
		-- jerk, lifted to listen while lying, rubbing on the trunk, shaking off
		lookW += math.clamp(lookWGoal - lookW, -2 * dt, 2 * dt)
		lookYaw += math.clamp(damp(lookYaw, lookYawGoal, 3, dt) - lookYaw, -2 * dt, 2 * dt)
		lookPitch += math.clamp(damp(lookPitch, lookPitchGoal, 3, dt) - lookPitch, -1.5 * dt, 1.5 * dt)
		local yaw, pitch = lookYaw * lookW, lookPitch * lookW
		local jawOpen = 0
		me.sniffK = math.clamp((me.sniffK or 0) + (sniffAir and 1.5 or -1.5) * dt, 0, 1)
		local sniffW = smooth(me.sniffK)
		pitch += sniffW * 0.3 + math.sin(clock * 9) * 0.035 * sniffW
		if (me.snort or 0) > 0 then
			me.snort = math.max(0, me.snort - dt * 3)
			local s = math.sin((1 - me.snort) * math.pi)
			pitch += s * 0.22
			jawOpen += s * 0.12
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
		-- the jaw: chewing what it roots up, champing in a threat, open for a snort
		if chewing then
			chew = (chew + dt * 1.8) % 1
		end
		local jaw = (chewing and (math.max(0, math.sin(chew * math.pi * 2)) * 0.07) or 0) + jawOpen
		if champ then
			jaw += math.max(0, math.sin(clock * 30)) * 0.13
		end
		rot("Jaw_M", "side", -jaw)
		-- the tail: straight up when it's alarmed (the tuft flicking), swinging side to side while it's busy
		local alarmed = state == "flee" or state == "charge" or state == "slash" or state == "threat" or state == "alert" or (state == "walk" and action == "avoid")
		me.tailK = math.clamp((me.tailK or 0) + (alarmed and 3.5 or -1.2) * dt, 0, 1)
		local tailUp = smooth(me.tailK)
		rot("Tail0_M", "side", -2 * tailUp)
		rot("Tail1_M", "side", -0.35 * tailUp)
		me.wagT = (me.wagT or 0) - dt
		if me.wagT <= 0 then
			me.wagOn = not me.wagOn
			me.wagT = me.wagOn and rng:NextNumber(2, 6) or rng:NextNumber(0.8, 3)
		end
		local busy = state == "root" or state == "walk" or state == "drink" or state == "rub" or state == "stand"
		me.wagK = damp(me.wagK or 0, ((busy and me.wagOn) and 1 or 0) + tailUp * 0.5, 4, dt)
		local wag = math.sin(clock * 17) * me.wagK * 0.4
		rot("Tail1_M", "up", wag * 0.5)
		rot("Tail2_M", "up", wag)
		rot("Tail3_M", "up", wag * 0.8)
		-- ears: pricked forward at something, laid back running and fighting, flicking
		local earGoal = (state == "alert" or state == "threat" or state == "charge" or me.lieUpW > 0.5) and 1 or ((state == "flee" or state == "slash") and -0.8 or 0)
		me.earK = damp(me.earK or 0, earGoal, 5, dt)
		for side, sign in pairs({ L = -1, R = 1 }) do
			if earFlick[side] <= 0 and rng:NextNumber() < dt * ((state == "lie" and action == "sleep") and 0.05 or 0.3) then
				earFlick[side] = 1
			end
			earFlick[side] = math.max(0, earFlick[side] - dt * 3)
			local e = math.sin(earFlick[side] * math.pi) * 0.3
			rot("Ear1_" .. side, "side", -0.35 * me.earK)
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
-- every boar from one loop: every frame within LOD_NEAR studs of the camera, every 2nd frame within LOD_MID, every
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
		local ok, update, root, stop = pcall(startBoar, m)
		if not ok then
			warn("BoarBrain: " .. m:GetFullName() .. ": " .. tostring(update))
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

local function stopBoar(m)
	local c = running[m]
	running[m] = nil
	if c and c.stop then
		c.stop()
	end
end

for _, m in ipairs(CollectionService:GetTagged("Boar")) do
	tryStart(m)
end
CollectionService:GetInstanceAddedSignal("Boar"):Connect(tryStart)
CollectionService:GetInstanceRemovedSignal("Boar"):Connect(stopBoar)
-- (UPDATE 140: this screen takes the boars over - each starts again from where it is now, AnimalSync)
AnimalSync.onGain("Boar", function()
	for m in pairs(running) do
		stopBoar(m)
		AnimalSync.cleanLocal(m)
	end
	for _, m in ipairs(CollectionService:GetTagged("Boar")) do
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
		for _, m in ipairs(CollectionService:GetTagged("Boar")) do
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
	local syncOwned = AnimalSync.owns("Boar")
	for m, c in pairs(running) do
		if c.update then
			if not m.Parent or not c.root.Parent then
				stopBoar(m)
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
						warn("BoarBrain: " .. m:GetFullName() .. ": " .. tostring(err))
						stopBoar(m)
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
