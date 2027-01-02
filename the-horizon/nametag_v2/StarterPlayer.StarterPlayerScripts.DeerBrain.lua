-- DeerBrain: ONE client script that runs every deer in the game (CollectionService tag "Deer").
-- Put it in StarterPlayer > StarterPlayerScripts as a LocalScript. Each deer model (SKM_Deer_Animations) needs its
-- DeerClips folder (baked clips); the server side is DeerServer (damage, ragdoll, the Hit event for weapons).
--
-- How the deer behave (from white-tailed / red deer research and videos):
--  * small loose groups: deer within HERD_RANGE of each other keep together (a few body lengths apart), feed and rest
--    together; a lone one looks about more and keeps people further off. Put more deer near each other and they
--    group up by themselves.
--  * the day: feeding (head bent down into the tall grass / low plants, nibbling, a slow step now and then), standing
--    and looking about (now and then licking its flank), and bedding down (sniffs the spot, lies down with its legs
--    folded under, head up; dozes with it down).
--  * people: very wary. Something coming: head up, ears forward, it stands stock-still and stares - a forefoot raised
--    and stamped - and does the head bob (dips its head as if to feed, then jerks it up to catch you moving). Closer,
--    the white tail goes up and it walks off stiff-legged, or bounds away flagging the tail (the group with it) and
--    stops further off to look back. Someone standing still - crouching even - may be walked up to and sniffed.
--  * hit it (weapons fire model.Hit on the server): close by it turns on them - rears up on its hind legs and strikes
--    down with its front hooves, or lunges with the antlers (damage + ragdoll, done by the server) - then bounds off.
--    Someone touching its rump or sprinting about right behind it gets a hind-leg kick.
--  * cornered (an edge, water, a steep bank and you) it breaks past you to the side, or turns on you.
--  * night (Lighting.ClockTime 20:00-5:30): the group beds down close together; someone coming up wakes them and they
--    bound off, and they won't lie down again while that person is about.
--  * crouching (WalkSpeed 9 or less) makes a person much harder to notice, and it can't see right behind itself -
--    but touching it, or crouching right in front of its face (eyes open), it notices. Running about near it wakes it.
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

-- speeds (studs/s): a deer walks quietly, bounds away very fast (~55 km/h at most) - faster than a sprinting player
local WALK_SPEED = 4
local BRISK_SPEED = 5.5
local GRAZE_STEP_SPEED = 1.2
local TROT_SPEED = 10
local CHARGE_SPEED = 16
local FLEE_SPEED = 30
-- ground covered per second by each clip at its normal rate (so the hooves don't slide)
local WALK_GROUND = 2.8
local RUN_GROUND = 13
-- the clips' fastest rates (the walk sped up; the bounding run: ~3 bounds a second at full speed - faster would look
-- frantic, so at a flat-out bolt the hooves slip a little)
local WALK_MAX = 2
local RUN_MAX = 1.9
-- turning (radians per second)
local TURN_WALK = 1.6
local TURN_RUN = 3.6
-- the group: mates within HERD_RANGE; it walks back to them when the nearest is further than REJOIN, and keeps at
-- least SPACING from any of them (centre to centre; a deer is about 5.6 studs long)
local HERD_RANGE = 40
local REJOIN = 16
local SPACING = 4.5
-- bedding down for the night they lie close: this far apart
local SLEEP_SPACING = 3
-- curled up asleep: the neck pose from this moment of Idle2 (head round on the flank)
local CURL_T = 1.1
-- people: flight zone (studs from its middle) when calm in a group; bigger alone, head-on, or when someone comes at
-- it fast or runs
local FLIGHT_ZONE = 20
local ALERT_RANGE = 32
-- a player at or below this WalkSpeed is crouching (the game's crouch is 8)
local CROUCH_SPEED = 9
-- how far it may wander from where it was put, unless it is following its group or running off
local HOME_RANGE = 70
-- running off: this far
local FLEE_DIST = 40
-- a real scare: it runs until the person is SAFE_MIN-SAFE_MAX studs away (a new pick each time), along a route worked
-- out with Roblox pathfinding (round water, steep banks, cliff edges), re-planned if they cut it off; then it turns and
-- looks back
local SAFE_MIN = 70
local SAFE_MAX = 90
-- and it remembers them: for FEAR_TIME seconds it won't let them closer than FEAR_ZONE (closer, or coming at it -> it
-- runs again), and it stays up watching them instead of going back to feeding as if nothing happened
local FEAR_TIME = 60
local FEAR_ZONE = 50
local RAM_REACH = 1.6
local CHASE_GIVE_UP = 4
-- night: someone this close to an awake deer (asleep: 9, resting head up: 12 - crouching x0.4, at least 3) wakes it /
-- makes it bound off
local GUARD_RANGE = 12
local GUARD_LEAVE = 20
-- (it never defends a spot: these stay for the shared code)
local GUARD_MAX = 0
local DAY_LEAVE = 18
local RAM_BUDGET = 1
-- after trouble, or after someone woke it, it won't lie down again while anyone is within WARY_DIST; it stays up
-- until they've been that far off for WARY_CALM seconds
local WARY_DIST = 65
local WARY_CALM = 6
-- the antler lunge counts when the head / antlers are this close to the player
local HEAD_HIT = 2
-- group mates this close to one that's attacked bound off with it
local MOB_RANGE = 35
-- the rear kick: someone within KICK_ZONE of its rump (and behind its hips) gets kicked; at most every KICK_COOL s
local KICK_ZONE = 2.8
local KICK_COOL = 2.5
-- turning to face someone close by (rad/s; further off it turns at 1.6)
local TURN_CLOSE = 4
-- the body: its nose and rump this far from its middle
local NOSE = 2.6
local RUMP = 2.4

local rng = Random.new()

-- ============================================================================================
-- SOUNDS (2026-11-21, made with ElevenLabs - files in "Sounds/Deer"; ids are the uploaded Roblox audio,
-- "rbxassetid://0" = not uploaded yet: skipped). start / stop = the part of the file that is the sound (measured),
-- vol = loudness (vol * 0.5 is used), rate = played faster (the bleats up to a real deer's pitch, ~450-500 Hz). The alarm snort and the forefoot stamp at the stare, a snort as it bolts, a grunt
-- as it rears / lunges at someone and the hooves' thud as they land, a hoarse bawl when hit, the bleat calling for the
-- herd, a little nibbling grazing.
-- ============================================================================================
local DEER_SOUNDS = {
	snort = { { id = "rbxassetid://79453810488846", start = 0.38, stop = 0.96, vol = 6 }, { id = "rbxassetid://86284165676143", start = 0.2, stop = 0.84, vol = 5.4 }, { id = "rbxassetid://80412653710341", start = 0.3, stop = 0.94, vol = 4.6 } },
	stamp = { { id = "rbxassetid://72281515098876", start = 0.2, stop = 0.4, vol = 5.2 }, { id = "rbxassetid://121922503518643", start = 0.1, stop = 0.3, vol = 4.4 } },
	bleat = { { id = "rbxassetid://108069019801204", start = 0, stop = 0.7, vol = 3.6, rate = 1.3 }, { id = "rbxassetid://73103040765610", start = 0.06, stop = 0.58, vol = 4.6, rate = 1.25 }, { id = "rbxassetid://130562247410480", start = 0.16, stop = 0.78, vol = 3.6, rate = 1.55 } },
	grunt = { { id = "rbxassetid://131456035256882", start = 0, stop = 0.4, vol = 4, rate = 1.5 }, { id = "rbxassetid://131883497983316", start = 0, stop = 0.42, vol = 4, rate = 1.55 } },
	hurt = { { id = "rbxassetid://84513729677605", start = 0, stop = 0.32, vol = 4.2, rate = 1.2 }, { id = "rbxassetid://111010295046320", start = 0, stop = 0.28, vol = 5, rate = 1.3 } },
	strike = { { id = "rbxassetid://126395266807792", start = 0.18, stop = 0.4, vol = 3 }, { id = "rbxassetid://75982540957612", start = 0.04, stop = 0.4, vol = 2.6 } },
	nibble = { { id = "rbxassetid://76593306019133", start = 0.3, stop = 1.2, vol = 7 } },
}
-- how far each carries (studs)
local DEER_SOUND_RANGE = { snort = 90, stamp = 40, bleat = 100, grunt = 60, hurt = 90, strike = 45, nibble = 16 }
-- the voice: one at a time (hurt > grunt > snort > bleat > nibble); the stamps and hoof strikes go alongside
local DEER_VOICE = { hurt = 5, grunt = 4, snort = 3, bleat = 2, nibble = 1 }
local localPlayer = Players.LocalPlayer
local NpcThreats = require(game:GetService("ReplicatedStorage"):WaitForChild("NpcThreats")) -- (zombies / cavemen count as people - 2026-12-03)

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

-- night: 20:00 to 5:30 (the same as the other animals)
local function isNight()
	local h = Lighting.ClockTime
	return h >= 20 or h < 5.5
end

-- ============================================================================================
-- shared between all deer
-- ============================================================================================
-- baked clips turned into CFrames once
local clipCache = {}
-- every running deer: { model, pos, facing, state, activity, alone, ... } (the herd logic reads these)
local herd = {}
-- startles that spread through a herd: { pos = where, threat = from where, t = when }
local alarms = {}
-- the deer's own clock (seconds the brain has run)
local now = 0
-- camera shake when a ram lands on this player (one for all deer)
local shakeTrauma = 0
if localPlayer and RunService.BindToRenderStep then
	RunService:BindToRenderStep("DeerHitShake", Enum.RenderPriority.Camera.Value + 1, function(dt)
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

-- the ragdoll from a ram (the server breaks the joints; this client, which owns the character, does the physics)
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

-- the deer's models and the players' characters, for rays (refreshed every second)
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

-- the players near a spot: their root, how fast they're coming at the spot, whether they're running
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
			table.insert(list, { npc = true, character = e.model, root = e.root, dist = d, approach = d > 0.1 and flatV:Dot(flatOf(pos - e.root.Position)) or 0, speed = flatV.Magnitude, crouch = false, ragdolled = false })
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

-- the neck and head (grazing while stepping takes these from the grazing clip and the legs from the walk)
local NECK = {
	Chest_M = 0.5, Neck_M = 1, Neck1_M = 1, Neck2_M = 1, Head_M = 1, Jaw_M = 1, HeadEnd_M = 1, LipsTopMiddle_M = 1,
	LipsTop_L = 1, LipsTop_R = 1, Eye_L = 1, Eye_R = 1, Ear0_L = 1, Ear1_L = 1, Ear2_L = 1, Ear3_L = 1, Ear0_R = 1,
	Ear1_R = 1, Ear2_R = 1, Ear3_R = 1, Toung1_M = 1,
}

-- the legs (stepping round on the spot uses the walk on these only)
local LEGS = {}
for _, side in ipairs({ "L", "R" }) do
	for _, b in ipairs({ "Hip_", "Knee_", "Ankle_", "Toes1_", "Toes2_", "Toes3_", "Toes4_", "Scapula_", "Shoulder_", "Elbow_", "Wrist_", "Fingers1_", "Fingers2_", "Fingers3_", "Fingers4_" }) do
		LEGS[b .. side] = 1
	end
end

-- ============================================================================================
-- one deer: everything below runs once per deer model; it returns the deer's per-frame update
-- ============================================================================================
local function startDeer(model)
	local root = model:WaitForChild("deer", 10)
	if not root then
		return nil
	end
	-- the mesh's middle is this far above its hooves
	local BODY_UP = root.Size.Y / 2
	local folder = model:WaitForChild("DeerClips", 10)
	if not folder then
		return nil
	end

	-- every part of the model moves with the body (it's placed from the ground point under its middle). The body
	-- mesh is what players bump into (standing only); anything else doesn't collide.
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
				if not solid and p:IsA("MeshPart") and p.Size.Magnitude > 5 then
					solid = p
				end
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
	-- each bone's axes (side = the deer's right, up, fwd = toward its tail) in that bone's own space
	local rig = {}
	for name, bone in pairs(allBones) do
		local rest = root.CFrame:ToObjectSpace(bone.WorldCFrame)
		rig[name] = {
			side = rest:VectorToObjectSpace(Vector3.xAxis),
			up = rest:VectorToObjectSpace(Vector3.yAxis),
			fwd = rest:VectorToObjectSpace(Vector3.zAxis),
		}
	end

	-- clips (shared between deer)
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
	-- (no separate "head goes down" clip in this pack: the feeding loop once through, then looping)
	if clips.Eat and not clips.EatIn then
		clips.EatIn = { length = clips.Eat.length, loop = false, count = clips.Eat.count, frames = clips.Eat.frames }
	end
	if not (clips.Idle1 and clips.Walk and clips.Run and clips.Eat and clips.Sleep and clips.SleepStand and clips.Attack) then
		warn("DeerBrain: " .. model:GetFullName() .. " is missing clips in DeerClips")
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

	-- the playing clip (with a crossfade from the last one) and a head layer on top (the grazing head while it steps)
	local anim = { name = "Idle1", t = 0, speed = 1, prevName = nil, prevT = 0, prevSpeed = 1, fade = 1, fadeTime = 0.3 }
	local headLayer = { name = "Eat", t = 0, w = 0, goal = 0 }
	-- stepping round on the spot: the walk on the legs only, as fast as it's turning
	local legLayer = { t = 0, w = 0, lastFacing = nil }
	local function playClip(name, speed, fadeTime, startT)
		if anim.name == name and not startT then
			anim.speed = speed
			return
		end
		-- walk <-> gallop: the new gait starts in step with the old one (front legs matched), so the legs don't
		-- swing across while they blend; from stepping round on the spot into the walk: carries on the same step
		if not startT and (name == "Walk" or name == "Run") then
			if (anim.name == "Walk" or anim.name == "Run") and anim.name ~= name then
				local phase = (anim.t / clips[anim.name].length + (name == "Run" and 0.1 or -0.1)) % 1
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
		anim.name, anim.t, anim.speed = name, startT or 0, speed
		anim.fade, anim.fadeTime = 0, math.max(fadeTime, 0.01)
	end
	-- (from grazing to anything else with the head up, the head comes up first: EatOut, then that clip)
	local rawPlay = playClip
	playClip = function(name, spd, fadeTime, startT)
		if (anim.name == "Eat" or anim.name == "EatIn") and name ~= "Eat" and name ~= "EatIn" and name ~= "EatOut" and name ~= "Walk" and name ~= "Run" and clips.EatOut then
			anim.after = { name, spd, fadeTime, startT }
			rawPlay("EatOut", 1, 0.25, 0)
			return
		end
		if anim.name == "EatOut" and name ~= "Walk" and name ~= "Run" and name ~= "Eat" and name ~= "EatIn" then
			-- (it's lifting its head: that clip follows)
			anim.after = { name, spd, fadeTime, startT }
			return
		end
		anim.after = nil
		rawPlay(name, spd, fadeTime, startT)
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

	-- this deer in the shared herd list
	local me = { model = model, pos = position, facing = facing, state = "graze", activity = "graze", alone = true, root = root, seen = setmetatable({}, { __mode = "k" }), restNeed = rng:NextNumber(0, 0.6) }
	table.insert(herd, me)

	-- ============================================================================================
	-- getting about: steps over the ground; it won't walk into water deeper than its knees, up walls or off drops
	-- ============================================================================================
	local function tryStep(dir, dist)
		dryParams.FilterDescendantsInstances = rayIgnore
		-- something in front of its chest (a knee-high step it just steps up; chest-high is a wall)
		local wall = workspace:Raycast(position + Vector3.new(0, 1.9, 0), dir * (dist + NOSE + 0.1), dryParams)
		if wall and wall.Normal.Y < 0.45 then
			return false, wall.Normal
		end
		local nextP = position + dir * dist
		local g, hit = groundAt(nextP.X, nextP.Z, position.Y)
		if not g then
			return false
		end
		local ahead = position + dir * (dist + NOSE - 0.5)
		local ga = groundAt(ahead.X, ahead.Z, position.Y) or g
		if waterDepth(nextP.X, nextP.Z, position.Y, g) > 1 or waterDepth(ahead.X, ahead.Z, position.Y, ga) > 1.4 then
			return false
		end
		-- how steep the way ahead is, over a stride (1.5 studs) - the same for a small step as for a big one, so what the
		-- route check calls clear really is. Up or down, up to ~45 degrees (a knee-high step) is fine; steeper it won't
		-- go down either (it couldn't get back up). Scrambling (only when it's trapped) it takes a steeper bank.
		-- And not down off the land it lives on (the island's edge drops to the sea).
		local limit = now < (me.scrambleUntil or 0) and 2.6 or 1.3
		local stride = position + dir * math.max(dist, 1.5)
		local gs = groundAt(stride.X, stride.Z, position.Y) or g
		if math.abs(gs - position.Y) > limit or math.abs(g - position.Y) > limit or g < home.Y - 5 then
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

	-- walking toward a point; turns like a deer (slowly, in an arc; on the spot only when it has to). Returns
	-- arrived, blocked
	local curSpacing = SPACING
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
		-- another deer or a person right in front: waits / goes round
		for _, o in ipairs(herd) do
			if o ~= me and o.model.Parent then
				local rel = Vector3.new(o.pos.X - position.X, 0, o.pos.Z - position.Z)
				-- (a mate that's running too isn't in the way)
				if rel.Magnitude < curSpacing + 2 and rel.Magnitude > 0.1 and rel.Unit:Dot(facing) > 0.7 and not (keepPace and (o.state == "flee" or o.state == "walk")) then
					-- (slows down over a step or two, no sudden stop)
					speed = math.min(speed, damp(speed, 0.5, 5, dt))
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
			local best, bestA = nil, 0
			for _, a in ipairs({ 0.7, -0.7, 1.3, -1.3, 2, -2 }) do
				local d = rotateFlat(want, a)
				if pathClear(position, d, 8) then
					best, bestA = d, a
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
	local escapeGoal
	local function findGoal(dir, dist, minDist)
		local best, bestScore = nil, -math.huge
		for k = 0, 15 do
			local d = rotateFlat(Vector3.xAxis, k * math.pi / 8)
			local ok, walked, reached = pathClear(position, d, dist)
			if walked >= (minDist or dist * 0.6) then
				local score = d:Dot(dir) * 2 + walked / dist
				if score > bestScore then
					best, bestScore = reached, score
				end
			end
		end
		return best
	end

	escapeGoal = function(from, dist)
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
	-- state
	-- ============================================================================================
	local state = "graze"
	local stateTime = 0
	local action = "bite"
	local actionLeft = rng:NextNumber(2, 5)
	local boutLeft = rng:NextNumber(30, 80)
	local clock = rng:NextNumber(0, 100)
	local target = nil
	local threat = nil
	local foe = nil
	local lastProvoke = model:GetAttribute("AttackUntil")
	local rams = 0
	local hitSent = false
	local fleeGoal = nil
	local calmUntil = 0
	local curiousCool = rng:NextNumber(10, 25)
	local stillTime = 0
	local mooLeft = 0
	local mooCool = rng:NextNumber(20, 50)
	local idle2Cool = rng:NextNumber(8, 20)
	-- the look: where the head turns (yaw/pitch, radians) and how much
	local lookYaw, lookPitch, lookW = 0, 0, 0
	local lookYawGoal, lookPitchGoal, lookWGoal = 0, 0, 0
	-- the head's turn toward something (rel = where it is in the body's space); something right behind it: the head
	-- stays where it is (it can't look behind itself, and the head mustn't snap across from one side to the other)
	local function yawToward(rel, limit)
		local a = math.atan2(-rel.X, -rel.Z)
		if math.abs(a) > 2.3 then
			return math.clamp(lookYaw, -limit, limit)
		end
		return math.clamp(a, -limit, limit)
	end
	local headDown = 0
	local headDownGoal = 0
	local chew = 0
	local tailSwish = 0
	local tailNext = rng:NextNumber(2, 6)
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

	-- ---- sounds: a few ready Sound objects on the deer (loaded at the start, reused - they play on the exact frame)
	local snd = { pool = {}, voice = { untilT = 0 }, queue = {}, nextNibble = now + rng:NextNumber(2, 5), nextCall = now + rng:NextNumber(8, 30) }
	do
		local preload = {}
		for kind, list in pairs(DEER_SOUNDS) do
			snd.pool[kind] = {}
			local range = DEER_SOUND_RANGE[kind] or 40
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
		local where = root.Position + facing * 2
		local cam = workspace.CurrentCamera
		if cam and (cam.CFrame.Position - where).Magnitude > (DEER_SOUND_RANGE[kind] or 40) then
			return
		end
		local prio = DEER_VOICE[kind]
		local v = snd.voice
		if prio and now < v.untilT + 0.1 then
			if v.snd and prio > (DEER_VOICE[v.kind] or 0) then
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
		so.PlaybackSpeed = (e.rate or 1) * rng:NextNumber(0.95, 1.05)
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
	function snd.update()
		for i = #snd.queue, 1, -1 do
			local q = snd.queue[i]
			if now >= q.t then
				table.remove(snd.queue, i)
				-- (the stamp belongs to the stare - not once it has bolted)
				if q.kind ~= "stamp" or state == "watch" or state == "startle" then
					snd.play(q.kind, q.vol)
				end
			end
		end
		-- (calm, in a herd too: a bleat to the others now and then)
		if (state == "graze" or state == "stand") and now >= snd.nextCall then
			snd.play("bleat")
			if rng:NextNumber() < 0.5 then
				snd.later(rng:NextNumber(0.9, 1.3), "bleat", 0.9)
			end
			snd.nextCall = now + rng:NextNumber(25, 60)
		end
		-- (head down in the grass: a little nibbling now and then)
		if anim.name == "Eat" then
			if now >= snd.nextNibble then
				snd.nextNibble = now + rng:NextNumber(3, 7)
				snd.play("nibble", 0.85)
			end
		end
	end

	-- the herd around it right now
	local mates, nearest, nearestDist, centroid, heading = {}, nil, math.huge, nil, nil
	local herdCheck = 0
	local function readHerd()
		table.clear(mates)
		nearest, nearestDist = nil, math.huge
		local sum, count = Vector3.zero, 0
		local hsum = Vector3.zero
		for _, o in ipairs(herd) do
			if o ~= me and o.model.Parent then
				local d = flatDist(o.pos, position)
				if d < HERD_RANGE then
					table.insert(mates, o)
					sum += o.pos
					count += 1
					if o.state == "graze" or o.state == "walk" then
						hsum += o.facing
					end
				end
				if d < nearestDist then
					nearest, nearestDist = o, d
				end
			end
		end
		centroid = count > 0 and sum / count or nil
		heading = hsum.Magnitude > 0.5 and hsum.Unit or nil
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

	-- next thing to do when a bout is over: grazing most, standing chewing the cud, lying down; it tends to do what
	-- the others are doing
	local function nextActivity()
		-- (the need to lie down builds up on its feet and wears off lying)
		local w = {
			graze = 0.4 + share("graze") * 0.5,
			stand = 0.2 + share("stand") * 0.4,
			lie = 0.08 + me.restNeed + share("lie") * 0.8,
		}
		local hour = Lighting.ClockTime
		if hour > 11 and hour < 16 then
			-- the midday heat: lying in the shade of each other, chewing the cud
			w.lie += 0.35
			w.graze *= 0.7
		end
		if me.alone then
			-- uneasy on its own: grazes and looks about, seldom lies down
			w.lie *= 0.4
			w.stand *= 1.4
		end
		local total = w.graze + w.stand + w.lie
		local r = rng:NextNumber() * total
		if r < w.graze then
			return "graze"
		elseif r < w.graze + w.stand then
			return "stand"
		end
		return "lie"
	end

	local function startGraze()
		setState("graze", "bite")
		me.activity = "graze"
		actionLeft = rng:NextNumber(2, 6)
		boutLeft = rng:NextNumber(40, 110)
		playClip(anim.name == "Eat" and "Eat" or "EatIn", 1, 0.35, anim.name == "Eat" and nil or 0)
	end
	local function startStand()
		setState("stand", "chew")
		me.activity = "stand"
		boutLeft = rng:NextNumber(15, 40)
		playClip("Idle1", 1, 0.6)
	end
	local function startLieDown()
		if me.wary and (me.nearDist or math.huge) < WARY_DIST then
			-- not with that person still about (after a fight / being woken): stays on its feet
			setState("stand", "chew")
			me.activity = "stand"
			boutLeft = rng:NextNumber(10, 20)
			playClip("Idle1", 1, 0.5)
			return
		end
		-- sniffs the ground first, then folds onto its knees
		me.bedPos = position
		setState("lieDown", "sniff")
		me.activity = "lie"
		boutLeft = rng:NextNumber(40, 100)
		-- (sniffing the spot: its own head-down clip - no head-up clip fighting a head-down layer)
		if anim.name == "Eat" or anim.name == "EatIn" then
			playClip("Eat", 1, 0.4)
		else
			playClip("EatIn", 1, 0.4, 0)
		end
	end
	local function startGetUp(fast)
		setState("getUp", "rise")
		playClip("SleepStand", fast and 1.25 or 1, 0.45, 0)
	end
	local function startWalk(goal, spd, reason)
		target = goal
		setState("walk", reason or "go")
		me.activity = reason == "rejoin" and "graze" or me.activity
		me.walkSpeed = spd
	end
	local function begin(activity)
		if activity == "graze" then
			startGraze()
		elseif activity == "stand" then
			startStand()
		else
			startLieDown()
		end
	end

	local function isDown()
		return state == "lie" or state == "lieDown" or state == "getUp"
	end

	-- a startle that spreads to the group mates near it
	local function raiseAlarm(threatPos, foeP, attacked, running)
		table.insert(alarms, { pos = position, threat = threatPos, t = now, from = me, night = isNight(), foe = foeP, hit = attacked, run = running })
		if #alarms > 20 then
			table.remove(alarms, 1)
		end
	end

	-- hit: squares up and stares them down, then charges
	local function startThreat(p)
		foe = p
		rams = 0
		if state == "getUp" then
			me.provokedAfterUp = true
			return
		end
		if isDown() then
			startGetUp(true)
			me.provokedAfterUp = true
			return
		end
		setState("threat", "stare")
		snd.play("snort")
		me.activity = "angry"
		me.bluffed = false
		playClip("Idle1", 1.3, 0.35, 0)
		raiseAlarm(p.root.Position, p, me.wasHit)
	end
	-- night: someone at the sleeping herd - it drives them off and stays (no running away after a ram)
	local function startDefend(p, leave, budget)
		me.wary, me.waryQuiet = true, 0
		if not me.defending then
			me.landed = 0
		end
		me.defending = true
		me.guardQuiet = 0
		me.budget = budget or RAM_BUDGET
		-- what it's standing its ground for: its bed at night, the spot it's on by day
		me.guardAnchor = isNight() and (me.bedPos or position) or position
		me.guardLeave = leave or (isNight() and GUARD_LEAVE or 14)
		startThreat(p)
	end
	local function startCharge()
		setState("charge", "run")
		playClip("Run", 1, 0.25)
		hitSent = false
	end
	local function startRam()
		hitSent = false
		local tp = foe and foe.root
		if speed <= 6 and tp and flatDist(position + facing * (NOSE - 0.6), tp.Position) < 3.4 and rng:NextNumber() < 0.6 then
			-- right in front of them: rears up on its hind legs and strikes down with its front hooves
			setState("ram", "rear")
			snd.play("grunt")
			me.rearT = 0
			return
		end
		if speed > 6 then
			-- at a run: keeps galloping (legs from the run) and butts with its head and neck (from the attack clip),
			-- slowing down after the toss - no switch of the whole body mid-stride
			setState("ram", "butt")
			snd.play("grunt")
			headLayer.name, headLayer.t = "Attack", 0.6
		else
			-- standing right in front of them: the whole-body lunge
			setState("ram", "toss")
			snd.play("grunt")
			-- from where the head is going down: the toss comes up through the player; it lunges into it
			playClip("Attack", 1, 0.35, 0.6)
			speed = math.max(speed, 7)
		end
	end
	-- both hind legs, backwards, at someone right behind it
	local function startKick(p)
		me.kickFoe = p
		me.kickT = 0
		me.kickHit = false
		me.kickCool = KICK_COOL
		me.wary, me.waryQuiet = true, 0
		setState("kick", "back")
	end
	-- the route for a long flight: pathfinding to a spot SAFE studs from the threat, tried in a fan of directions away from
	-- it (straight away first, then wider, even round past them); worked out in the background - meanwhile it runs along
	-- the best clear line
	local flight = { path = nil, i = 1, busy = false, from = nil, safe = 80, ask = 0 }
	local pathAgent = PathfindingService:CreatePath({ AgentRadius = 1.5, AgentHeight = 5, AgentCanJump = false, AgentCanClimb = false, WaypointSpacing = 4, Costs = { Water = math.huge } })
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
				-- (a finished route is used straight away, even if a newer one was asked for meanwhile) - it joins it
				-- at the point nearest where it is now and goes on from there; it never runs back along it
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
				-- (asked again meanwhile: plan from the newer spot too)
				planFlight(flight.from)
			end
		end)
	end
	local function startFlee(from)
		local away = flatOf(position - from)
		fleeGoal = escapeGoal(from, FLEE_DIST) or (position + away * 20)
		me.safeDist = rng:NextNumber(SAFE_MIN, SAFE_MAX)
		flight.safe = me.safeDist + 6
		flight.path = nil
		me.replanT = 2
		planFlight(from)
		threat = from
		setState("flee", "run")
		snd.play("snort")
		me.activity = "flee"
		playClip("Run", 1, 0.25)
		raiseAlarm(from, nil, nil, true)
		calmUntil = now + 30
	end

	-- the hit lands (only the player who was hit reports it)
	local function sendRam(p)
		if hitSent then
			return
		end
		hitSent = true
		snd.play("strike")
		me.landed = (me.landed or 0) + 1
		if p.player == localPlayer then
			shakeTrauma = math.min(1, shakeTrauma + 0.8)
			if strikeRemote and strikeRemote:IsA("RemoteEvent") then
				-- (not through a wall / gate someone built - BuildCover, 2026-12-01)
				if require(game:GetService("ReplicatedStorage"):WaitForChild("BuildCover")).clear(position) then
					strikeRemote:FireServer("ram", facing)
				end
			end
		elseif p.player and p.player:IsA("Player") then
			-- (UPDATE 140: another player's - their own screen sends it, AnimalSync)
			if strikeRemote and strikeRemote:IsA("RemoteEvent") and require(game:GetService("ReplicatedStorage"):WaitForChild("BuildCover")).clear(position) then
				AnimalSync.strike(p.player, strikeRemote, "ram", facing)
			end
		elseif p.npc then
			NpcThreats.hit(model, p.character, 15, position, 1.5)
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
		herdCheck -= dt
		if herdCheck <= 0 then
			herdCheck = 0.5
			readHerd()
		end
		lookWGoal, headDownGoal = 0, 0
		local chewing = false
		if anim.name == "EatIn" and anim.t >= clips.EatIn.length - 0.02 then
			rawPlay("Eat", 1, 0.15)
		elseif anim.name == "EatOut" and anim.t >= clips.EatOut.length - 0.02 then
			local a = anim.after or { "Idle1", 1, 0.3 }
			anim.after = nil
			rawPlay(a[1], a[2], a[3], a[4])
		end
		local near = playersNear(position, WARY_DIST + 5)
		local p = near[1]
		me.nearDist = p and p.dist or math.huge

		-- ----- hit by a player's weapon: every fresh hit starts a ram -----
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
				me.wasHit = true
				snd.play("hurt")
				me.wary, me.waryQuiet = true, 0
				me.defending = false
				local who = { player = attacker, character = character, root = aroot }
				if flatDist(aroot.Position, position) < 14 then
					-- close: it turns on them
					startThreat(who)
				else
					-- far off: just runs
					startFlee(aroot.Position)
				end
			end
		end

		-- ----- startles from group mates -----
		if state ~= "threat" and state ~= "charge" and state ~= "ram" and state ~= "flee" and state ~= "startle" and state ~= "kick" and not (state == "walk" and action == "avoid") then
			for _, a in ipairs(alarms) do
				if a.from ~= me and now - a.t < 1.5 and flatDist(a.pos, position) < 30 and not me.seen[a] then
					me.seen[a] = true
					threat = a.threat
					if a.hit and a.foe and a.foe.root and a.foe.root.Parent and flatDist(a.pos, position) < MOB_RANGE then
						local busy = 0
						for _, o in ipairs(mates) do
							if o.defending then
								busy += 1
							end
						end
						if not isDown() then
							-- runs off with the others
							me.wary, me.waryQuiet = true, 0
							startFlee(a.threat)
						else
							-- the rest: up, and standing facing them
							if isDown() then
								if state ~= "getUp" then
									startGetUp(true)
								end
								me.fleeAfterUp = a.threat
							end
							me.wary, me.waryQuiet = true, 0
						end
					elseif a.night then
						-- trouble at the sleeping herd: up, and stands facing it
						if isDown() then
							if state ~= "getUp" then
								startGetUp(true)
							end
							me.alertAfterUp = a.threat
							me.wary, me.waryQuiet = true, 0
						elseif not me.defending then
							setState("watch", "look")
							actionLeft = rng:NextNumber(3, 6)
							playClip("Idle1", 1, 0.3)
						end
					elseif isDown() then
						startGetUp(true)
						me.startleAfterUp = a.threat
					elseif a.run then
						-- the herd's running: it goes too (bunched up)
						startFlee(a.threat)
					else
						setState("startle", "look")
						actionLeft = rng:NextNumber(0.3, 0.9)
					end
					break
				end
			end
		end

		-- ----- people -----
		-- touching it anywhere along its body, or right in front of its face, it notices - crouching or not (asleep
		-- with its eyes shut, only a touch)
		local touch, inFace = false, false
		local eyesOpen = not (state == "lie" and (action == "doze" or action == "curl"))
		if p then
			local rel = p.root.Position - position
			local along = math.clamp(rel:Dot(facing), -RUMP, NOSE)
			touch = flatDist(p.root.Position, position + facing * along) < 1.6
			local nose = position + facing * NOSE
			inFace = flatDist(p.root.Position, nose) < 6 and flatOf(p.root.Position - nose):Dot(facing) > 0.3
		end
		local plainSight = touch or (inFace and eyesOpen)

		-- ----- night: guarding the sleeping herd -----
		local guarding = false
		if isNight() and p then
			local range = GUARD_RANGE
			if state == "lie" or state == "lieDown" then
				-- asleep it notices someone walking up a few studs off, a crouching one only right beside it
				range = action == "rest" and 12 or 9
				if p.speed > 17 then
					-- someone running about near it is loud: that wakes it from much further
					range = action == "rest" and 24 or 20
				end
			end
			if p.crouch and not plainSight then
				range = math.max(3, range * 0.4)
			end
			local near = p.dist < range or plainSight
			if me.defending then
				near = flatDist(p.root.Position, me.guardAnchor or position) < (me.guardLeave or GUARD_LEAVE)
			end
			if near then
				guarding = true
				me.guardQuiet = 0
				if not me.defending then
					-- two at most go for them; the others get up and stand facing them
					local busy = 0
					for _, o in ipairs(mates) do
						if o.defending and (o.state == "threat" or o.state == "charge" or o.state == "ram") then
							busy += 1
						end
					end
					-- (right on top of it, it goes for them whatever the others are doing)
					if state ~= "flee" and state ~= "getUp" and not isDown() and state ~= "settle" then
						-- up already: moves off from them (the herd goes too)
						me.wary, me.waryQuiet = true, 0
						startFlee(p.root.Position)
					elseif isDown() then
						if state ~= "getUp" then
							startGetUp(true)
						end
						me.fleeAfterUp = p.root.Position
						me.wary, me.waryQuiet = true, 0
					elseif state ~= "watch" and state ~= "flee" and state ~= "settle" then
						threat = p.root.Position
						setState("watch", "look")
						actionLeft = rng:NextNumber(3, 6)
						playClip("Idle1", 1, 0.3)
					end
				end
			end
		end
		-- by day it stands its ground the same way, around where it was when it started
		if me.defending and not isNight() then
			guarding = p ~= nil and flatDist(p.root.Position, me.guardAnchor or position) < (me.guardLeave or 14)
			if guarding then
				me.guardQuiet = 0
			end
		end
		if me.defending and not guarding then
			me.guardQuiet = (me.guardQuiet or 0) + dt
			if me.guardQuiet > 2 and (state == "threat" or state == "charge") then
				-- they've gone: watches where they went for a bit, then back to bed
				me.defending = false
				foe = nil
				setState("watch", "look")
				actionLeft = rng:NextNumber(4, 8)
				playClip("Idle1", 1, 0.4)
			end
		end

		if p and not isNight() and not me.defending and (state == "graze" or state == "stand" or state == "walk" or state == "lie" or state == "watch") and not p.ragdolled then
			-- how well it notices them: a crouching person is hard to see, it can't see right behind itself, and asleep
			-- it only notices someone very close
			-- it remembers a scare: the same person coming back within FEAR_ZONE (or right up close) -> it runs again
			if now < (me.fearUntil or 0) and state ~= "lie" and (p.dist < FEAR_ZONE * 0.6 or (p.dist < FEAR_ZONE and (p.approach > 1.5 or p.speed > 18))) then
				me.wary, me.waryQuiet = true, 0
				startFlee(p.root.Position)
			end
			local seen = 1
			if p.crouch and not plainSight then
				seen *= 0.4
			end
			if flatOf(p.root.Position - position):Dot(facing) < -0.75 and not touch then
				seen *= 0.6
			end
			if not eyesOpen and not touch then
				-- asleep: it still hears someone walking up; a crouching one it notices only right beside it
				seen *= p.crouch and 0.5 or 0.85
			end
			local zone = FLIGHT_ZONE
			if me.alone then
				zone *= 1.5
			end
			if p.approach > 6 then
				zone += 5
			end
			if p.speed > 18 then
				zone += 4
			end
			local toP = flatOf(p.root.Position - position)
			if toP:Dot(facing) > 0.8 and p.approach > 2 then
				-- coming at it head-on
				zone += 3
			end
			if now < calmUntil then
				zone += 6
			end
			if state == "lie" then
				zone *= 0.7
				if p.speed > 17 then
					-- running about near it wakes it
					zone = math.max(zone, 18)
				end
			end
			zone = math.max(3, zone * seen)
			local alertRange = ALERT_RANGE * seen
			me.avoidCool = (me.avoidCool or 0) - dt
			if (p.dist < zone or plainSight) and not (state == "walk" and action == "avoid") and me.avoidCool <= 0 then
				me.avoidCool = 1
				-- crowded: right in its face, or still on top of it after it has walked off twice -> it stops walking
				-- away, warns them (squares up and stares) and rams them if they don't back off
				if clock - (me.pushT or -100) > 25 then
					me.pushCount = 0
				end
				me.pushCount = (me.pushCount or 0) + 1
				me.pushT = clock
				local faceD = flatDist(p.root.Position, position + facing * NOSE)
				local crowded = state ~= "lie" and now > (me.spentUntil or 0) and ((inFace and faceD < (me.alone and 6 or 4)) or me.pushCount >= (me.alone and 2 or 3))
				if p.speed < 1 and now < (me.sniffedUntil or 0) then
					-- the still person it just sniffed: carries on
					me.pushCount = 0
				elseif crowded or (p.speed > 18 and p.approach > 8 and p.dist < zone) then
					-- crowded, or someone running straight at it: it runs off (the herd with it)
					me.pushCount = 0
					me.wary, me.waryQuiet = true, 0
					startFlee(p.root.Position)
				elseif state == "lie" then
					startGetUp(p.approach > 6)
					me.avoidAfterUp = true
					me.wary, me.waryQuiet = true, 0
				else
					-- too close: it runs - properly, until they're 70-90 studs off (the group with it)
					me.wary, me.waryQuiet = true, 0
					startFlee(p.root.Position)
				end
			elseif p.dist < alertRange and (p.approach > 3 or (me.alone and clock > (me.watchAgain or 0))) and state ~= "walk" and state ~= "watch" and state ~= "lie" then
				me.watchAgain = clock + rng:NextNumber(10, 20)
				-- someone coming: head up, watches them
				setState("watch", "look")
				me.activity = "stand"
				actionLeft = rng:NextNumber(3, 6)
				playClip("Idle1", 1, 0.4)
			end
			-- someone standing still near a calm deer: it may come over and sniff them
			if p.speed < 1 and p.dist < 26 and p.dist > zone + 1 then
				stillTime += dt
			else
				stillTime = 0
			end
			curiousCool -= dt
			if stillTime > 5 and curiousCool <= 0 and (state == "graze" or state == "stand") and now > calmUntil then
				curiousCool = rng:NextNumber(40, 90)
				if rng:NextNumber() < 0.6 then
					foe = p
					setState("curious", "approach")
					me.activity = "stand"
				end
			end
		end

		-- someone right behind it, at its hindquarters: it kicks back with both hind legs (when they touch it, sprint
		-- about right behind it, or come round behind it in a stand-off) - never while it's running off
		me.kickCool = (me.kickCool or 0) - dt
		if p and not p.ragdolled and me.kickCool <= 0 and not isDown() and state ~= "ram" and state ~= "kick" and state ~= "charge" and state ~= "flee" then
			local behind = -(p.root.Position - position):Dot(facing)
			if behind > 2.5 and flatDist(p.root.Position, position - facing * RUMP) < KICK_ZONE and math.abs(p.root.Position.Y - position.Y) < 7 and (touch or p.speed > 18 or state == "threat") then
				startKick(p)
			end
		end

		-- night: walks over to the others and lies down close to them (unless it just got up for a stretch)
		curSpacing = (isNight() or isDown()) and SLEEP_SPACING or SPACING
		if me.wary then
			if p and p.dist < WARY_DIST then
				me.waryQuiet = 0
			else
				me.waryQuiet = (me.waryQuiet or 0) + dt
				if me.waryQuiet > WARY_CALM then
					me.wary = false
				end
			end
		end
		if isNight() and me.wary and p and p.dist < WARY_DIST and state == "graze" then
			startStand()
		end
		if isNight() and (state == "graze" or state == "stand") and now > (me.stirUntil or 0) and not me.defending and not (p and p.dist < (me.wary and WARY_DIST or GUARD_LEAVE)) then
			-- beside one that's already lying, side by side and facing the same way; else where the others are
			local spot, spotFacing = nil, nil
			for _, o in ipairs(mates) do
				if o.state == "lie" or o.state == "lieDown" then
					local right = o.facing:Cross(Vector3.yAxis)
					for _, side in ipairs({ 1, -1 }) do
						local sp = o.pos + right * side * SLEEP_SPACING
						local free = true
						for _, q in ipairs(herd) do
							if q ~= me and q ~= o and flatDist(q.pos, sp) < SLEEP_SPACING - 0.5 then
								free = false
							end
						end
						if free and (not spot or flatDist(sp, position) < flatDist(spot, position)) then
							spot, spotFacing = sp, o.facing
						end
					end
				end
			end
			me.bedFacing = spotFacing
			local first = true
			if not spot and centroid then
				-- nobody down yet: the one nearest the middle lies down first, the others wait for it
				local mine = flatDist(position, centroid)
				for _, o in ipairs(mates) do
					if flatDist(o.pos, centroid) < mine - 0.5 and (o.state == "graze" or o.state == "stand" or (o.state == "walk" and o.doing == "walk:bed")) then
						first = false
					end
				end
			end
			if spot then
				me.activity = "lie"
				if flatDist(position, spot) > 1.5 then
					startWalk(spot, WALK_SPEED, "bed")
				else
					startLieDown()
				end
			elseif first then
				me.activity = "lie"
				if centroid and flatDist(position, centroid) > 6 then
					startWalk(centroid + flatOf(position - centroid) * 2, WALK_SPEED, "bed")
				else
					startLieDown()
				end
			end
		end

		-- ============================================================================================
		-- states
		-- ============================================================================================
		if state == "graze" then
			-- head down: bites, chews, and now and then a slow step or two to fresh grass, drifting with the herd
			chewing = true
			boutLeft -= dt
			actionLeft -= dt
			if action == "bite" then
				if anim.name ~= "EatIn" and anim.name ~= "Eat" then
					playClip("EatIn", 1, 0.3, 0)
				end
				headLayer.goal = 0
				speed = damp(speed, 0, 6, dt)
				if actionLeft <= 0 then
					-- a step or two, mostly the herd's way, staying near the others and not too far from home
					local dir = heading or facing
					if centroid and flatDist(centroid, position) > 16 then
						dir = (dir + flatOf(centroid - position) * 1.5).Unit
					end
					if flatDist(position, home) > HOME_RANGE then
						dir = (dir + flatOf(home - position) * 2).Unit
					end
					dir = rotateFlat(dir, rng:NextNumber(-0.7, 0.7))
					target = position + dir * rng:NextNumber(1.5, 4)
					action = "step"
					actionLeft = 4
				end
			elseif action == "step" then
				-- walks with its head still down (legs from the walk, neck from grazing)
				headLayer.goal = 1
				local arrived, blocked = moveToward(target, GRAZE_STEP_SPEED, dt, 0.9)
				if arrived or blocked or actionLeft <= 0 then
					action = "bite"
					actionLeft = rng:NextNumber(3, 8)
				end
			end
			-- fallen behind the herd: walks back to them
			if nearest and not me.alone and nearestDist > REJOIN and centroid then
				startWalk(centroid + flatOf(position - centroid) * 8, WALK_SPEED, "rejoin")
			elseif me.alone then
				-- on its own: looks up and about more often
				if rng:NextNumber() < dt * 0.06 then
					setState("watch", "look")
					actionLeft = rng:NextNumber(2, 4)
					playClip("Idle1", 1, 0.5)
				end
			end
			if boutLeft <= 0 then
				begin(nextActivity())
			end
			-- the herd's settling down: often joins in
			if state == "graze" and stateTime > 30 and share("lie") > 0.6 and rng:NextNumber() < dt * 0.04 then
				startLieDown()
			end
		elseif state == "stand" then
			-- chewing the cud, looking about; now and then licks its flank / swats flies with its head
			chewing = true
			speed = damp(speed, 0, 6, dt)
			headLayer.goal = 0
			boutLeft -= dt
			idle2Cool -= dt
			if anim.name == "Idle2" or anim.name == "LookL" or anim.name == "LookR" then
				chewing = anim.name ~= "Idle2"
				if clipDone() then
					playClip("Idle1", 1, 0.6)
				end
			elseif idle2Cool <= 0 and clips.Idle2 and not (me.wary and p and p.dist < WARY_DIST) then
				idle2Cool = rng:NextNumber(8, 20)
				local r = rng:NextNumber()
				if r < 0.35 then
					playClip("Idle2", 1, 0.4, 0)
				elseif clips.LookL then
					playClip(r < 0.65 and "LookL" or "LookR", 1, 0.5, 0)
				end
			elseif me.wary and p and p.dist < WARY_DIST then
				-- up and wary after trouble: keeps an eye on them
				local rel = root.CFrame:VectorToObjectSpace(p.root.Position - (position + Vector3.new(0, 4.5, 0)))
				lookWGoal = 0.8
				lookYawGoal = yawToward(rel, 1.1)
				lookPitchGoal = math.clamp(math.atan2(rel.Y, Vector3.new(rel.X, 0, rel.Z).Magnitude), -0.3, 0.3)
			else
				lookWGoal = 0.6
				lookYawGoal = math.noise(clock * 0.15, me.seed) * 1.1
				lookPitchGoal = math.noise(clock * 0.12, 7.7) * 0.25
			end
			if me.alone then
				mooCool -= dt
				if mooCool <= 0 then
					mooCool = rng:NextNumber(25, 60)
					mooLeft = 1.8
					snd.later(0.35, "bleat")
					if rng:NextNumber() < 0.6 then
						snd.later(rng:NextNumber(0.9, 1.3), "bleat", 0.9)
					end
				end
			end
			if nearest and not me.alone and nearestDist > REJOIN and centroid then
				startWalk(centroid + flatOf(position - centroid) * 8, WALK_SPEED, "rejoin")
			elseif me.alone and nearest and nearestDist < 160 and rng:NextNumber() < dt * 0.05 then
				-- other deer about: goes to them
				startWalk(nearest.pos + flatOf(position - nearest.pos) * 9, WALK_SPEED, "rejoin")
			elseif boutLeft <= 0 then
				begin(nextActivity())
			end
		elseif (state == "watch" or state == "startle") and p and not p.ragdolled and p.dist < 7 and p.approach > 1 and now > (me.sniffedUntil or 0) then
			startFlee(p.root.Position)
		elseif state == "watch" or state == "startle" then
			-- head up, ears forward, turned to whatever it's watching; stops chewing (pulling up over a few steps if it
			-- was moving); now and then the head bob - a quick dip as if to feed, then the head jerks back up
			if state == "watch" and p and p.dist < ALERT_RANGE then
				me.bobCool = (me.bobCool or rng:NextNumber(2, 4)) - dt
				if me.bobCool <= 0 and (me.toss or 0) <= 0 then
					me.toss = 1
					me.bobCool = rng:NextNumber(4, 8)
				end
			end
			speed = damp(speed, 0, 6, dt)
			if speed > 0.3 then
				moveFlat(facing, speed * dt)
			end
			local look = (state == "watch" and p and p.root.Position) or threat
			if look then
				local rel = root.CFrame:VectorToObjectSpace(look - (position + Vector3.new(0, 4.5, 0)))
				lookWGoal = 1
				lookYawGoal = yawToward(rel, 1.3)
				lookPitchGoal = math.clamp(math.atan2(rel.Y, Vector3.new(rel.X, 0, rel.Z).Magnitude), -0.4, 0.5)
				-- body comes round if it's looking far to the side
				if math.abs(lookYawGoal) > 0.9 then
					facing = turnToward(facing, flatOf(look - position), 0.8 * dt)
				end
			end
			actionLeft -= dt
			if actionLeft <= 0 then
				if state == "startle" and threat then
					-- the others are off: it runs with them
					startFlee(threat)
				elseif p and p.dist < ALERT_RANGE and p.approach > 1 then
					actionLeft = 1
				elseif now < (me.fearUntil or 0) and p and p.dist < SAFE_MAX + 10 then
					-- still scared of them: stays up, watching them (no going back to feeding with them about)
					actionLeft = rng:NextNumber(2, 4)
				else
					begin(rng:NextNumber() < 0.6 and "graze" or "stand")
				end
			end
		elseif state == "walk" then
			local spd = me.walkSpeed or WALK_SPEED
			if action == "avoid" and p and not p.ragdolled and (p.dist < 6 or (p.approach > 4 and p.dist < 10)) then
				-- they're following it right up: it runs
				startFlee(p.root.Position)
			end
			local arrived, blocked = moveToward(target, spd, dt, spd > 8 and TURN_RUN or TURN_WALK)
			if action == "avoid" and threat then
				-- glances back at what it's getting away from
				local rel = root.CFrame:VectorToObjectSpace(threat - position)
				lookWGoal = 0.5
				lookYawGoal = yawToward(rel, 1)
			end
			if action == "bed" and not me.bedFacing then
				-- going to bed: there once it's beside one that's lying down
				for _, o in ipairs(mates) do
					if (o.state == "lie" or o.state == "lieDown") and flatDist(o.pos, position) < SLEEP_SPACING + 1.2 then
						arrived = true
					end
				end
			end
			if action == "bed" and stateTime > 12 then
				arrived = true
			end
			if arrived or (blocked and stateTime > 3) or stateTime > 30 then
				if action == "avoid" then
					setState("watch", "look")
					actionLeft = rng:NextNumber(2, 5)
					playClip("Idle1", 1, 0.4)
				elseif action == "bed" then
					startLieDown()
				else
					startGraze()
				end
			end
		elseif state == "lieDown" then
			speed = damp(speed, 0, 8, dt)
			if action == "sniff" then
				-- head down, sniffing the spot (the grazing head); lines up with the one beside it
				local aligned = true
				if me.bedFacing and isNight() then
					facing = turnToward(facing, me.bedFacing, 1.2 * dt)
					aligned = math.abs(signedAngle(facing, me.bedFacing)) < 0.15
				end
				if stateTime > 1.6 and (aligned or stateTime > 4) then
					action = "fold"
					-- the get-up played backwards: front knees down first, then the hind end
					playClip("SleepStand", -0.75, 0.35, clips.SleepStand.length)
					headDownGoal = 0
				end
			elseif clipDone() then
				setState("lie", (isNight() and rng:NextNumber() < 0.4) and "curl" or "rest")
				playClip("Sleep", 1, 0.4)
				actionLeft = rng:NextNumber(20, 50)
			end
		elseif state == "lie" then
			-- lying on its chest: chewing the cud with its head up, dozing with its head down on the grass, or asleep
			-- curled up with its head round on its flank. At night mostly asleep, till morning
			speed = 0
			local night = isNight()
			boutLeft -= dt
			actionLeft -= dt
			if action == "rest" then
				chewing = true
				me.lieHeadUp = 1
				lookWGoal = 0.4
				lookYawGoal = math.noise(clock * 0.1, 3.3) * 0.8
			else
				me.lieHeadUp = 0
			end
			if actionLeft <= 0 then
				local r = rng:NextNumber()
				if night then
					action = r < 0.3 and "doze" or (r < 0.55 and "curl" or "rest")
					actionLeft = rng:NextNumber(20, 60)
				else
					action = r < 0.6 and "rest" or (r < 0.85 and "doze" or "curl")
					actionLeft = action == "rest" and rng:NextNumber(20, 50) or rng:NextNumber(8, 25)
				end
			end
			if night then
				boutLeft = math.max(boutLeft, 5)
				me.nightLie = true
				me.stir = (me.stir or rng:NextNumber(240, 480)) - dt
				if me.stir <= 0 then
					-- now and then in the night it gets up, stands a while and lies down again
					me.stir = rng:NextNumber(240, 480)
					me.stirUntil = now + rng:NextNumber(10, 25)
					startGetUp(false)
				end
			else
				if me.nightLie then
					-- morning: they get up one by one
					me.nightLie = false
					boutLeft = rng:NextNumber(2, 25)
				end
				-- the others are up and grazing: gets up too, after a while
				local others = share("graze") + share("flee")
				if boutLeft <= 0 or (others > 0.5 and stateTime > 10 and rng:NextNumber() < dt * 0.15) then
					startGetUp(false)
				end
			end
		elseif state == "getUp" then
			speed = 0
			if clipDone() then
				if me.provokedAfterUp and foe then
					me.provokedAfterUp = nil
					setState("threat", "stare")
					me.activity = "angry"
					playClip("Idle1", 1, 0.2)
				elseif me.startleAfterUp then
					threat = me.startleAfterUp
					me.startleAfterUp = nil
					setState("startle", "look")
					actionLeft = 0.3
					playClip("Idle1", 1, 0.3)
				elseif me.fleeAfterUp then
					local from = me.fleeAfterUp
					me.fleeAfterUp = nil
					startFlee(from)
				elseif me.avoidAfterUp then
					me.avoidAfterUp = nil
					setState("watch", "look")
					actionLeft = 0.5
					playClip("Idle1", 1, 0.3)
				elseif me.alertAfterUp then
					threat = me.alertAfterUp
					me.alertAfterUp = nil
					setState("watch", "look")
					actionLeft = rng:NextNumber(3, 6)
					playClip("Idle1", 1, 0.3)
				else
					begin(rng:NextNumber() < 0.7 and "graze" or "stand")
				end
			end
		elseif state == "curious" then
			-- walks up slowly, stops a step away and sniffs at them, then loses interest
			local tp = foe and foe.root
			if not tp or not tp.Parent then
				startStand()
			elseif action == "approach" then
				local to = flatOf(tp.Position - position)
				local headTo = flatDist(tp.Position, position + facing * (NOSE - 0.3))
				lookWGoal = 1
				local rel = root.CFrame:VectorToObjectSpace(tp.Position - position)
				lookYawGoal = yawToward(rel, 1)
				lookPitchGoal = -0.1
				if headTo < 2.4 then
					action = "sniff"
					actionLeft = rng:NextNumber(2.5, 4.5)
				else
					moveToward(tp.Position - to * (NOSE + 0.6), 2.2, dt, TURN_WALK)
				end
				if stateTime > 15 then
					startGraze()
				end
			else
				speed = damp(speed, 0, 6, dt)
				lookWGoal = 1
				local rel = root.CFrame:VectorToObjectSpace(tp.Position - (position + Vector3.new(0, 3, 0)))
				lookYawGoal = yawToward(rel, 1)
				lookPitchGoal = math.clamp(math.atan2(rel.Y, Vector3.new(rel.X, 0, rel.Z).Magnitude), -0.4, 0.4) + math.sin(clock * 9) * 0.04
				actionLeft -= dt
				if actionLeft <= 0 then
					-- (it knows them now: while they keep still, being near them doesn't bother it)
					me.sniffedUntil = now + 12
					startGraze()
				end
			end
		elseif state == "threat" then
			-- squares up to them and stares them down: still, head up, head and eyes following them; then goes
			local tp = foe and foe.root
			if not tp or not tp.Parent then
				startFlee(position - facing * 5)
			else
				speed = damp(speed, 0, 6, dt)
				if speed > 0.3 then
					moveFlat(facing, speed * dt)
				end
				facing = turnToward(facing, flatOf(tp.Position - position), (flatDist(tp.Position, position) < 10 and TURN_CLOSE or 1.6) * dt)
				local rel = root.CFrame:VectorToObjectSpace(tp.Position - (position + Vector3.new(0, 4.5, 0)))
				lookWGoal = 1
				lookYawGoal = yawToward(rel, 0.8)
				-- head lowered, antlers pointed at them
				lookPitchGoal = math.clamp(math.atan2(rel.Y, Vector3.new(rel.X, 0, rel.Z).Magnitude), -0.35, 0.25) - 0.3
				-- a nod of the antlers now and then
				me.tossCool = (me.tossCool or rng:NextNumber(0.6, 1.4)) - dt
				if me.tossCool <= 0 and (me.toss or 0) <= 0 then
					me.toss = 1
					me.tossCool = rng:NextNumber(1.3, 2.6)
				end
				if foe.character and foe.character:GetAttribute("Ragdolled") then
					-- they're down: stands over them staring, goes again when they're up
					stateTime = math.min(stateTime, 0.6)
				end
				-- after the warning it goes for them if they were the one who hit it, or they're still close, or still
				-- coming; if they back off it keeps warning (and leaves them be once they're gone)
				local faceD = flatDist(position + facing * NOSE, tp.Position)
				local v = tp.AssemblyLinearVelocity
				local coming = Vector3.new(v.X, 0, v.Z):Dot(flatOf(position - tp.Position)) > 1.5
				local pressing = me.wasHit or faceD < 7 or (coming and faceD < 13)
				-- (beside its head it can hook sideways: it swings round into the hook)
				local besideHead = flatDist(position + facing * (NOSE - 0.3), tp.Position) < RAM_REACH + 2.5
				local squared = math.abs(signedAngle(facing, flatOf(tp.Position - position))) < (besideHead and 1.1 or 0.4)
				if not pressing and stateTime > 3 then
					-- they've backed off: it leaves them be and goes
					startFlee(tp.Position)
				elseif (me.landed or 0) >= (me.budget or RAM_BUDGET) then
					-- hooked them enough: lets them go (stares while they leave)
					if not pressing or stateTime > 4 then
						me.defending = false
						-- (it's had its fight: for a while crowding it makes it walk off, not start another)
						me.spentUntil = now + 20
						foe = nil
						setState("watch", "look")
						actionLeft = rng:NextNumber(4, 7)
						playClip("Idle1", 1, 0.5)
					end
				elseif stateTime > 1.1 and pressing and squared then
					me.wasHit = false
					if flatDist(position + facing * (NOSE - 0.3), tp.Position) < RAM_REACH + 3 then
						startRam()
					else
						startCharge()
					end
				end
			end
		elseif state == "charge" then
			-- head down, straight at them; leads a moving target a little
			local tp = foe and foe.root
			if not tp or not tp.Parent then
				startFlee(position - facing * 5)
			else
				local v = tp.AssemblyLinearVelocity
				local aim = tp.Position + Vector3.new(v.X, 0, v.Z) * 0.25
				local _, blocked = moveToward(aim, CHARGE_SPEED, dt, TURN_RUN * 1.3)
				local headPos = position + facing * (NOSE - 0.3)
				if me.bluff and (stateTime > 1.1 or flatDist(headPos, tp.Position) < 5.5 or blocked) then
					-- pulls up short and stares again
					me.bluff = false
					setState("threat", "stare")
					stateTime = 0.3
				elseif flatDist(headPos, tp.Position) < RAM_REACH + 1.3 then
					me.bluff = false
					startRam()
				elseif me.defending and (flatDist(tp.Position, me.guardAnchor or position) > (me.guardLeave or GUARD_LEAVE) + 4 or stateTime > 4 or (blocked and stateTime > 1.5)) then
					setState("threat", "stare")
					stateTime = 0.4
				elseif stateTime > CHASE_GIVE_UP or flatDist(position, tp.Position) > 70 or (blocked and stateTime > 2.5) then
					startFlee(tp.Position)
				end
			end
		elseif state == "ram" and action == "rear" then
			-- up on its hind legs, then the front hooves come down on them (the pose has its own clock: me.rearT)
			speed = damp(speed, 0, 8, dt)
			local tp = foe and foe.root
			if tp and tp.Parent then
				facing = turnToward(facing, flatOf(tp.Position - position), 1.2 * dt)
				if not hitSent and (me.rearT or 0) > 0.62 and me.rearT < 0.92 and flatDist(position + facing * (NOSE - 0.6), tp.Position) < 3.4 then
					sendRam(foe)
				end
			end
			if (me.rearT or 9) >= 1.3 then
				rams += 1
				if not hitSent and rams < 2 and tp and tp.Parent and flatDist(position, tp.Position) < 12 then
					setState("threat", "stare")
					stateTime = 0.7
				else
					startFlee(tp and tp.Position or (position - facing * 5))
				end
			end
		elseif state == "ram" then
			-- the head goes up, drops and thrusts the antlers forward into them, still driving forward
			local at = action == "butt" and headLayer.t or anim.t
			if action == "toss" then
				anim.speed = (at > 0.9 and at < 1.4) and 0.85 or 1.1
			end
			local tp = foe and foe.root
			speed = damp(speed, 0, action == "butt" and 2 or 3, dt)
			moveFlat(facing, speed * dt)
			if action == "toss" and tp and tp.Parent and at < 1.1 then
				-- swings its head round into them while the head is down (a sideways hook)
				facing = turnToward(facing, flatOf(tp.Position - position), 1.5 * dt)
			end
			if tp and tp.Parent and not hitSent and at > 0.9 and at < 1.55 then
				local reach = math.huge
				for _, name in ipairs({ "Head_M", "HeadEnd_M", "joint2_L", "joint2_R" }) do
					local b = allBones[name]
					if b then
						reach = math.min(reach, closestPartDistance(b.TransformedWorldCFrame.Position, foe.character))
					end
				end
				if reach < HEAD_HIT then
					sendRam(foe)
				end
			end
			if at > 1.9 and me.defending then
				-- holds its ground and stares at them again (goes again only if they stay close or keep coming)
				setState("threat", "stare")
				playClip("Idle1", 1.3, 0.45, 0)
				stateTime = 0.2
			elseif at > 1.9 then
				rams += 1
				if not hitSent and rams < 2 and tp and tp.Parent and flatDist(position, tp.Position) < 25 then
					-- missed: one more go
					setState("threat", "stare")
					stateTime = 0.7
				else
					startFlee(tp and tp.Position or (position - facing * 5))
				end
			end
		elseif state == "kick" then
			-- bucks: weight onto the front legs, rump up, both hind legs lash out backwards; then it runs off
			speed = damp(speed, 0, 10, dt)
			local kp = me.kickFoe
			local kroot = kp and kp.root
			if kroot and kroot.Parent and not me.kickHit and me.kickT > 0.2 and me.kickT < 0.45 then
				local behind = -(kroot.Position - position):Dot(facing)
				if behind > 2 and flatDist(kroot.Position, position - facing * RUMP) < KICK_ZONE + 0.8 and math.abs(kroot.Position.Y - position.Y) < 7 then
					me.kickHit = true
					snd.play("strike", 0.8)
					if kp.player == localPlayer then
						shakeTrauma = math.min(1, shakeTrauma + 0.5)
						if strikeRemote and strikeRemote:IsA("RemoteEvent") then
							-- (not through a wall / gate someone built - BuildCover, 2026-12-01)
							if require(game:GetService("ReplicatedStorage"):WaitForChild("BuildCover")).clear(position) then
								strikeRemote:FireServer("kick", -facing)
							end
						end
					elseif kp.player and kp.player:IsA("Player") then
						-- (UPDATE 140: another player's - their own screen sends it, AnimalSync)
						if strikeRemote and strikeRemote:IsA("RemoteEvent") and require(game:GetService("ReplicatedStorage"):WaitForChild("BuildCover")).clear(position) then
							AnimalSync.strike(kp.player, strikeRemote, "kick", -facing)
						end
					elseif kp.npc then
						NpcThreats.hit(model, kp.character, 10, position, 1.5)
					end
				end
			end
			if me.kickT > 0.8 then
				if kroot and kroot.Parent and flatDist(kroot.Position, position) < 25 then
					-- and off it goes
					startFlee(kroot.Position)
				else
					setState("watch", "look")
					actionLeft = rng:NextNumber(2, 4)
				end
			end
		elseif state == "flee" then
			-- runs until they're SAFE studs away: along its route (or straight away while the route is worked out); if they
			-- keep after it, it re-plans from where they are now
			local threatPos = (p and not p.ragdolled and p.root.Position) or flight.from or threat or (position - facing * 20)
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
			local arrived, blocked = moveToward(goal, FLEE_SPEED, dt, TURN_RUN, true)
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
			if p and not p.ragdolled and p.dist < 45 and me.replanT <= 0 and (p.approach > 3 or not flight.path) then
				-- they're still after it: a fresh line and route away from where they are now
				me.replanT = 2
				fleeGoal = escapeGoal(p.root.Position, FLEE_DIST) or fleeGoal
				planFlight(p.root.Position)
			end
			local far = flatDist(threatPos, position)
			if far >= (me.safeDist or SAFE_MIN) and stateTime > 1.5 then
				-- far enough: slows, turns and looks back at them - and remembers them
				setState("watch", "look")
				actionLeft = rng:NextNumber(4, 7)
				me.activity = "stand"
				me.fearUntil = now + FEAR_TIME
				flight.path = nil
			elseif not flight.path and (arrived or (blocked and stateTime > 0.8) or stateTime > 10) then
				-- at the end of its line but they're not far enough off yet: on again from here
				local g = escapeGoal(threatPos, FLEE_DIST)
				if g and flatDist(g, position) > 5 then
					fleeGoal = g
					stateTime = math.min(stateTime, 2)
					planFlight(threatPos)
				elseif p and p.dist < 6 and not p.ragdolled then
					-- cornered: it turns on them
					startThreat(p)
				else
					setState("watch", "look")
					actionLeft = rng:NextNumber(3, 6)
					me.activity = "stand"
					me.fearUntil = now + FEAR_TIME
				end
			end
		elseif state == "settle" then
			local arrived = moveToward(target, WALK_SPEED, dt, TURN_WALK)
			if arrived or stateTime > 4 then
				foe = nil
				startGraze()
			end
		end

		do
			local tryingToMove = state == "walk" or state == "flee" or state == "settle" or state == "charge" or (state == "curious" and action == "approach") or (state == "graze" and action == "step")
			me.progT = (me.progT or 0) + dt
			-- (only being blocked counts: slowing down to arrive, or waiting behind a herd mate, isn't being stuck)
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
					if state == "graze" then
						action = "bite"
						actionLeft = rng:NextNumber(3, 8)
					elseif state == "charge" then
						setState("threat", "stare")
						stateTime = 0.5
					else
						local from = (p and p.dist < 25) and p.root.Position or (position + facing * 6)
						local g = escapeGoal(from, state == "flee" and FLEE_DIST or 16)
						if g and state == "flee" then
							fleeGoal = g
							stateTime = 0
						elseif g then
							startWalk(g, (p and p.dist < 12) and TROT_SPEED or WALK_SPEED, action == "avoid" and "avoid" or "go")
						elseif p and p.dist < 6 and not p.ragdolled then
							startThreat(p)
						else
							startStand()
						end
					end
				end
			end
		end

		-- tired legs: the need to lie down
		if state == "lie" then
			me.restNeed = math.max(0, me.restNeed - dt / 70)
		else
			me.restNeed = math.min(1.2, me.restNeed + dt / 220)
		end

		-- calling for the herd (on its own): head up and out, mouth open
		local mooW = 0
		if mooLeft > 0 then
			mooLeft -= dt
			mooW = math.sin(math.clamp(1 - mooLeft / 1.8, 0, 1) * math.pi)
			chewing = false
		end

		-- keeps its distance from the others (a deer's length or so)
		if state ~= "lie" and state ~= "lieDown" and state ~= "getUp" and state ~= "ram" then
			for _, o in ipairs(herd) do
				if o ~= me and o.model.Parent then
					local off = Vector3.new(position.X - o.pos.X, 0, position.Z - o.pos.Z)
					if off.Magnitude < curSpacing and math.abs(o.pos.Y - position.Y) < 5 then
						local away = off.Magnitude > 0.05 and off.Unit or rotateFlat(Vector3.xAxis, rng:NextNumber(0, 6.28))
						moveFlat(away, math.min(curSpacing - off.Magnitude, 2.5 * dt))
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
			local f = position + facing * 1.9
			local b = position - facing * 1.9
			local gf = groundAt(f.X, f.Z, position.Y) or position.Y
			local gb = groundAt(b.X, b.Z, position.Y) or position.Y
			local right = facing:Cross(Vector3.yAxis)
			local l = position - right * 0.7
			local r = position + right * 0.7
			local gl = groundAt(l.X, l.Z, position.Y) or position.Y
			local gr = groundAt(r.X, r.Z, position.Y) or position.Y
			local pitch = math.clamp(math.atan2(gf - gb, 3.8), -0.35, 0.35)
			local roll = math.clamp(math.atan2(gr - gl, 1.4), -0.2, 0.2) * 0.6
			local up = CFrame.fromAxisAngle(right, pitch) * CFrame.fromAxisAngle(facing, -roll)
			groundUp = groundUp:Lerp(up:VectorToWorldSpace(Vector3.yAxis), math.min(1, dt * 5)).Unit
		end

		-- first noticing someone: it freezes, staring, a forefoot raised (and stamped down after)
		if state ~= me.prevState then
			if state == "watch" and clips.Idle3 and p and p.dist < ALERT_RANGE and anim.name ~= "Walk" and anim.name ~= "Run" then
				playClip("Idle3", 1, 0.4, 1.4)
				snd.later(rng:NextNumber(0.3, 0.8), "snort")
				snd.later(rng:NextNumber(1.6, 2.8), "stamp")
			end
			me.prevState = state
		end

		-- the walk/run clip runs with how fast it really goes (no sliding hooves)
		local moved = Vector3.new(position.X - lastFootPos.X, 0, position.Z - lastFootPos.Z)
		lastFootPos = position
		gaitVel = damp(gaitVel, moved.Magnitude / math.max(dt, 1e-3), 10, dt)
		local moving = state == "walk" or state == "charge" or state == "flee" or state == "settle" or state == "curious" or (state == "graze" and action == "step") or ((state == "threat" or state == "watch" or state == "startle") and (gaitVel > 1 or anim.name == "Run" or anim.name == "Walk"))
		if state == "ram" and action == "butt" then
			if gaitVel > 4 then
				if anim.name ~= "Run" then
					playClip("Run", 1, 0.25)
				end
				anim.speed = math.clamp(gaitVel / RUN_GROUND, 0.45, RUN_MAX)
			elseif anim.name ~= "Idle1" then
				playClip("Idle1", 0, 0.4, 0)
			end
		elseif state == "charge" or state == "flee" then
			-- running from the first step (no flicking back to standing while it gets going)
			if anim.name ~= "Run" then
				playClip("Run", 1, 0.25)
			end
			anim.speed = math.clamp(math.max(gaitVel, 8) / RUN_GROUND, 0.6, RUN_MAX)
		elseif moving then
			local running = anim.name == "Run"
			local walking = anim.name == "Walk"
			if gaitVel > (running and WALK_GROUND * 1.2 or WALK_GROUND * WALK_MAX) then
				if anim.name ~= "Run" then
					playClip("Run", 1, 0.3)
				end
				anim.speed = math.clamp(gaitVel / RUN_GROUND, 0.45, RUN_MAX)
			elseif (state == "graze" and action == "step") or gaitVel > (walking and 0.15 or 0.4) then
				if anim.name ~= "Walk" then
					playClip("Walk", 1, anim.name == "Eat" and 0.7 or 0.4)
				end
				anim.speed = math.clamp(gaitVel / WALK_GROUND, 0.25, WALK_MAX)
			elseif anim.name == "Walk" or anim.name == "Run" then
				playClip(state == "graze" and "Eat" or "Idle1", state == "threat" and 1.3 or 1, 0.4)
			end
		elseif state == "watch" or state == "startle" or state == "threat" then
			if anim.name ~= "Idle1" and anim.name ~= "Idle3" then
				playClip("Idle1", 1, 0.3)
			elseif anim.name == "Idle3" and anim.t >= clips.Idle3.length - 0.05 then
				playClip("Idle1", 1, 0.6)
			end
			-- (warning: breathing hard)
			anim.speed = state == "threat" and 1.3 or 1
		end
		-- the grazing head while it steps
		local curled = state == "lie" and action == "curl"
		local butt = state == "ram" and action == "butt"
		local sniff = state == "lieDown" and action == "sniff" and anim.name ~= "Eat" and anim.name ~= "EatIn"
		local layerRate = (curled or headLayer.name == "Idle2") and 1.2 or (butt and 6 or (sniff and 2.5 or 4))
		-- (a gentle ramp: starts and ends slowly - an exponential ease moves most on its first frame and snaps)
		headLayer.k = math.clamp((headLayer.k or 0) + (((state == "graze" and action == "step") or sniff or curled or butt) and 1 or -1) * layerRate * 0.35 * dt, 0, 1)
		headLayer.w = smooth(headLayer.k)
		if headLayer.w < 0.05 and not butt then
			headLayer.name = curled and "Idle2" or "Eat"
		end
		headLayer.t += animDt * (headLayer.name == "Attack" and ((headLayer.t > 0.9 and headLayer.t < 1.4) and 0.85 or 1.1) or 1)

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
		renderRot = renderRot:Lerp(frame.Rotation, 1 - math.exp(-10 * dt))
		local rootCF = (CFrame.new(renderPos) * renderRot) + Vector3.yAxis * GroundContact.offset(model)
		local cfs = table.create(#parts)
		for i, part in ipairs(parts) do
			cfs[i] = rootCF * offsets[i]
		end
		workspace:BulkMoveTo(parts, cfs, Enum.BulkMoveMode.FireCFrameChanged)
		local lying = state == "lie" or (state == "lieDown" and action ~= "sniff") or state == "getUp"
		local solidNow = not lying and state ~= "ram"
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
			local standing = not (anim.name == "Walk" or anim.name == "Run" or state == "ram" or state == "lie" or state == "getUp" or (state == "lieDown" and action ~= "sniff"))
			local stepping = standing and turn > 0.2
			legLayer.k = math.clamp((legLayer.k or 0) + (stepping and 5 or -2.5) * dt, 0, 1)
			legLayer.w = smooth(legLayer.k)
			if legLayer.w > 0.01 then
				legLayer.t += animDt * math.clamp(turn * 1.3, 0.45, 1.3)
				sampleClip(clips.Walk, legLayer.t, pose, legLayer.w, LEGS)
			end
		end
		if headLayer.w > 0.01 then
			sampleClip(clips[headLayer.name], headLayer.name == "Idle2" and CURL_T or headLayer.t, pose, headLayer.w, NECK)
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
		-- rearing up: rises onto its hind legs (forelegs tucked), holds, then comes down striking forward with the front
		-- hooves, and lands (its own clock - it always plays out smoothly)
		if (me.rearT or 9) < 1.3 then
			me.rearT += dt
			local t = me.rearT
			local up, strike
			if t < 0.45 then
				up, strike = smooth(t / 0.45), -1
			elseif t < 0.6 then
				up, strike = 1, -1
			elseif t < 0.85 then
				local k = smooth((t - 0.6) / 0.25)
				up, strike = 1 - 0.6 * k, -1 + 1.4 * k
			else
				local k = smooth((t - 0.85) / 0.45)
				up, strike = 0.4 * (1 - k), 0.4 * (1 - k)
			end
			-- (lifted a little as it rears, so the hind hooves stay on the ground)
			if rig.Root_M then
				add("Root_M", CFrame.new(rig.Root_M.up * 0.12 * up))
			end
			rot("Root_M", "side", 1.15 * up)
			rot("Hip_L", "side", -1.3 * up)
			rot("Hip_R", "side", -1.3 * up)
			rot("Knee_L", "side", 0.3 * up)
			rot("Knee_R", "side", 0.3 * up)
			rot("Ankle_L", "side", -0.2 * up)
			rot("Ankle_R", "side", -0.2 * up)
			rot("Neck_M", "side", -0.55 * up)
			rot("Neck1_M", "side", -0.25 * up)
			rot("Shoulder_L", "side", (0.5 + 0.5 * strike) * up)
			rot("Shoulder_R", "side", (0.4 + 0.6 * strike) * up)
			rot("Elbow_L", "side", (-0.9 + 0.8 * strike) * up)
			rot("Elbow_R", "side", (-0.8 + 0.8 * strike) * up)
			rot("Wrist_L", "side", (0.6 - 0.4 * strike) * up)
			rot("Wrist_R", "side", (0.5 - 0.4 * strike) * up)
		end
		-- the kick: a little crouch, then the buck (its own clock and curve: it always plays out, starting and ending at
		-- nothing - no snap even if something interrupts it)
		if (me.kickT or 9) < 0.8 then
			me.kickT += dt
			local t = me.kickT
			local kw
			if t < 0.18 then
				kw = -0.25 * smooth(t / 0.18)
			elseif t < 0.32 then
				kw = -0.25 + 1.25 * smooth((t - 0.18) / 0.14)
			elseif t < 0.42 then
				kw = 1
			else
				kw = 1 - smooth((t - 0.42) / 0.38)
			end
			local up = math.max(kw, 0)
			rot("Root_M", "side", -0.25 * up)
			rot("Spine1_M", "side", 0.18 * up)
			rot("Hip_L", "side", -0.55 * kw)
			rot("Hip_R", "side", -0.48 * kw)
			rot("Knee_L", "side", -0.25 * up)
			rot("Knee_R", "side", -0.2 * up)
			rot("Ankle_L", "side", -0.3 * up)
			rot("Ankle_R", "side", -0.25 * up)
			rot("Neck_M", "side", -0.2 * up)
		end
		-- head and neck: looking at things (yaw = left/right, pitch = up/down), lowered (sniffing, threatening),
		-- held up while lying, stretched out calling
		lookW += math.clamp(lookWGoal - lookW, -1.5 * dt, 1.5 * dt)
		lookYaw += math.clamp(damp(lookYaw, lookYawGoal, 3, dt) - lookYaw, -2 * dt, 2 * dt)
		lookPitch += math.clamp(damp(lookPitch, lookPitchGoal, 3, dt) - lookPitch, -1.5 * dt, 1.5 * dt)
		headDown = damp(headDown, headDownGoal, 4, dt)
		local yaw, pitch = lookYaw * lookW, lookPitch * lookW
		pitch -= headDown * 1.1
		if (me.toss or 0) > 0 then
			me.toss = math.max(0, me.toss - dt * 2.2)
			-- up and back down, easing in and out
			pitch -= math.sin((1 - me.toss) * math.pi) ^ 2 * 0.55
		end
		pitch += mooW * 0.35
		local lieUp = (state == "lie" and (me.lieHeadUp or 1) or 0)
		me.lieUpW = damp(me.lieUpW or 0, lieUp, 1.5, dt)
		rot("Chest_M", "side", me.lieUpW * 0.5)
		rot("Neck_M", "side", (pitch * 0.35) + me.lieUpW * 0.15)
		rot("Neck1_M", "side", (pitch * 0.35) + me.lieUpW * 0.75)
		rot("Neck2_M", "side", pitch * 0.3)
		-- (lying with the head up: the muzzle tipped back down, not at the sky)
		rot("Head_M", "side", -me.lieUpW * 1.8)
		rot("Neck_M", "up", yaw * 0.45)
		rot("Neck1_M", "up", yaw * 0.35)
		rot("Head_M", "up", yaw * 0.2)
		-- chewing the cud / grass (about once a second), mouth open when it calls
		if chewing then
			chew = (chew + dt * 1.15) % 1
		end
		local jaw = (chewing and (math.max(0, math.sin(chew * math.pi * 2)) * 0.07) or 0) + mooW * 0.32
		rot("Jaw_M", "side", jaw)
		-- tail swishes at flies now and then; ears flick
		tailNext -= dt
		if tailNext <= 0 then
			tailNext = (state == "lie" and action ~= "rest") and rng:NextNumber(10, 25) or rng:NextNumber(2, 7)
			tailSwish = 1
		end
		tailSwish = math.max(0, tailSwish - dt * 0.7)
		-- (the swish eases in and out: no snap when it starts mid-swing)
		local swish = math.sin(clock * 7) * math.sin(math.pi * (1 - tailSwish)) * 0.5
		rot("Tail1_M", "up", swish * 0.6)
		rot("Tail2_M", "up", swish)
		rot("Tail3_M", "up", swish * 0.8)
		-- the white tail goes up when it's alarmed and flags as it bounds away
		local flagging = state == "flee" or state == "startle" or state == "kick" or state == "ram" or state == "threat" or (state == "walk" and action == "avoid") or (state == "watch" and p ~= nil and p.dist < ALERT_RANGE * 0.6)
		me.flagK = math.clamp((me.flagK or 0) + (flagging and 4 or -1.5) * dt, 0, 1)
		local flag = smooth(me.flagK)
		if flag > 0.001 then
			rot("Tail0_M", "side", -1.2 * flag)
			rot("Tail1_M", "side", -0.4 * flag)
		end
		for side, sign in pairs({ L = -1, R = 1 }) do
			if earFlick[side] <= 0 and rng:NextNumber() < dt * 0.25 then
				earFlick[side] = 1
			end
			earFlick[side] = math.max(0, earFlick[side] - dt * 3)
			local e = math.sin(earFlick[side] * math.pi) * 0.3
			rot("Ear1_" .. side, "fwd", e * sign)
		end
		for name, bone in pairs(allBones) do
			bone.Transform = pose[name] or CFrame.new()
		end

		snd.update()
		local doing = state .. ":" .. action
		if me.doing ~= doing then
			me.doing = doing
			model:SetAttribute("Doing", doing)
		end
	end

	me.seed = rng:NextNumber(1, 99)
	startGraze()
	boutLeft = rng:NextNumber(5, 60)
	return update, root, function()
		local i = table.find(herd, me)
		if i then
			table.remove(herd, i)
		end
	end
end

-- ============================================================================================
-- every deer from one loop: every frame within LOD_NEAR studs of the camera, every 2nd frame within LOD_MID, every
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
		local ok, update, root, stop = pcall(startDeer, m)
		if not ok then
			warn("DeerBrain: " .. m:GetFullName() .. ": " .. tostring(update))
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

local function stopDeer(m)
	local c = running[m]
	running[m] = nil
	if c and c.stop then
		c.stop()
	end
end

for _, m in ipairs(CollectionService:GetTagged("Deer")) do
	tryStart(m)
end
CollectionService:GetInstanceAddedSignal("Deer"):Connect(tryStart)
CollectionService:GetInstanceRemovedSignal("Deer"):Connect(stopDeer)
-- (UPDATE 140: this screen takes the deers over - each starts again from where it is now, AnimalSync)
AnimalSync.onGain("Deer", function()
	for m in pairs(running) do
		stopDeer(m)
		AnimalSync.cleanLocal(m)
	end
	for _, m in ipairs(CollectionService:GetTagged("Deer")) do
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
		for _, m in ipairs(CollectionService:GetTagged("Deer")) do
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
	local syncOwned = AnimalSync.owns("Deer")
	for m, c in pairs(running) do
		if c.update then
			if not m.Parent or not c.root.Parent then
				stopDeer(m)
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
						warn("DeerBrain: " .. m:GetFullName() .. ": " .. tostring(err))
						stopDeer(m)
					end
				end
			end
		end
	end
	-- old startles are forgotten
	for i = #alarms, 1, -1 do
		if now - alarms[i].t > 3 then
			table.remove(alarms, i)
		end
	end
end)
