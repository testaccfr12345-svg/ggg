-- BuffaloBrain: ONE client script that runs every Cape buffalo in the game (CollectionService tag "Buffalo").
-- Put it in StarterPlayer > StarterPlayerScripts as a LocalScript. Each buffalo model (SKM_Buffalo_Animations) needs
-- its BuffaloClips folder (baked clips); the server side is BuffaloServer (damage, ragdoll, the Hit event for weapons).
--
-- How the buffalo behave (from Cape buffalo research and videos):
--  * a herd: buffalo within HERD_RANGE of each other are one herd. They graze close together (a body length or so
--    apart), drift over the grass together, copy each other (lie down when the others lie, get up when they do) and
--    one that falls behind walks back. Put more buffalo near each other and they form a herd by themselves.
--  * a lone buffalo (an old bull, a "dagga boy") grazes and rests on its own; it is more irritable: it keeps people
--    further off and warns / charges sooner instead of walking away.
--  * the day: grazing (head down, a bite or two, a slow step ...) most of the time, standing chewing the cud and
--    looking about (head turned left / right, licking its flank), and lying down on its chest to ruminate - most of
--    all in the midday heat (11:00-16:00).
--  * people: inside its flight zone it walks off and the herd moves off with it, then they turn and watch. Crowd it
--    (right in its face, or following after it walked off) and it warns you - squares up, head raised, chin up,
--    staring, tossing its head and breathing hard - then charges (head held high until it reaches you, then the hook)
--    if you don't back off. Sometimes it bluff-charges: a short rush that pulls up a few studs short.
--  * hit it (weapons fire model.Hit on the server): it doesn't run. It squares up, charges, hooks you with its horns
--    (damage + ragdoll, done by the server), and stands its ground staring - and goes again if you stay close or
--    come back (two hooks at most, then it watches you go). Its herd mates come to help: up to GUARD_MAX of them
--    charge you too (mobbing), the rest bunch up facing you.
--  * night (Lighting.ClockTime 20:00-5:30): the herd beds down close together, lying side by side; resting with the
--    head up, dozing with it down, now and then one gets up, stands, and lies down again; up one by one in the
--    morning. Someone who comes up to the sleeping herd is driven off (warning, then the charge) until they've gone.
--  * someone right behind it at its hindquarters (when it's alert, or they're running about it) gets both hind
--    legs: it bucks (weight onto its front legs, rump up) and kicks back (damage + knocked down, by the server), then
--    spins round on them. Close up it pivots fast to face them and hooks sideways at someone beside its head - you
--    can't just run circles round its back end.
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

-- speeds (studs/s): a buffalo walks steadily, grazing steps are slower; it gallops and charges very fast (a real one
-- reaches ~55 km/h): the charge outruns a sprinting player (24)
local WALK_SPEED = 5
local BRISK_SPEED = 6.5
local GRAZE_STEP_SPEED = 1.6
local TROT_SPEED = 12
local CHARGE_SPEED = 26
local FLEE_SPEED = 22
-- ground covered per second by each clip at its normal rate (so the hooves don't slide)
local WALK_GROUND = 3.5
local RUN_GROUND = 10.2
-- the gallop clip's fastest rate (the charge)
local RUN_MAX = 2.5
-- turning (radians per second)
local TURN_WALK = 1.1
local TURN_RUN = 2.2
-- the herd: mates within HERD_RANGE; it walks back to them when the nearest is further than REJOIN, and keeps at
-- least SPACING from any of them (centre to centre; a buffalo is about 10.5 studs long, 3.8 wide)
local HERD_RANGE = 50
local REJOIN = 22
local SPACING = 7
-- lying down for the night they bunch up: this close
local SLEEP_SPACING = 4.6
-- curled up asleep: the neck pose from this moment of Idle2 (head round on the flank)
local CURL_T = 1.1
-- people: flight zone (studs from its middle) when calm in a herd; bigger alone, head-on, or when someone comes at
-- it fast or runs
local FLIGHT_ZONE = 10
local ALERT_RANGE = 26
-- a player at or below this WalkSpeed is crouching (the game's crouch is 8)
local CROUCH_SPEED = 9
-- how far it may wander from where it was put, unless it is following its herd or running off
local HOME_RANGE = 70
-- (running off after trouble: a startled herd moves off this far)
local FLEE_DIST = 40
local RAM_REACH = 2.4
local CHASE_GIVE_UP = 7
-- night guard: someone within GUARD_RANGE of an awake buffalo (asleep: 9, resting 12 - they sleep lightly;
-- crouching x0.4, at least 3) is
-- driven off until they're GUARD_LEAVE away; at most GUARD_MAX go for them at once (the others stand facing them)
local GUARD_RANGE = 12
local GUARD_LEAVE = 20
local GUARD_MAX = 2
-- hit by day: it stands its ground and goes for them while they're within DAY_LEAVE of where it was
local DAY_LEAVE = 24
-- hooks it lands before it lets them go (the one that was hit; a mate helping it: one)
local RAM_BUDGET = 2
-- after a fight, or after someone woke it, it won't lie down again while anyone is within WARY_DIST; it stays up
-- (grazing / standing, watching them) until they've been that far off for WARY_CALM seconds
local WARY_DIST = 65
local WARY_CALM = 6
-- the hook counts when the head / horns are this close to the player
local HEAD_HIT = 2.6
-- herd mates this close to one that's attacked come to help
local MOB_RANGE = 35
-- the rear kick: someone within KICK_ZONE of its rump (and behind its hips) gets kicked; at most every KICK_COOL s
local KICK_ZONE = 4.2
local KICK_COOL = 1.6
-- turning to face someone close by (rad/s; further off it turns at 1.6)
local TURN_CLOSE = 3.4

local rng = Random.new()

-- ============================================================================================
-- SOUNDS (2026-11-21, made with ElevenLabs - files in "Sounds/Buffalo", measured against a real Cape buffalo; ids are the uploaded
-- Roblox audio, "rbxassetid://0" = not uploaded yet: skipped). start / stop = the part of the file that is the sound,
-- vol = loudness (vol * 0.5 is used), rate = played faster / slower. A real Cape buffalo's call is a deep rough moo-grunt,
-- ~0.8-1.2 s at ~90-110 Hz (deeper than a cow); the alarm a loud breathy snort. The call (with its mouth: a lone one
-- calling, now and then in the herd, at someone it notices), the snort (startled, squaring up, bolting), a deep bellow as
-- it squares up / charges, a grunt as it rams and the thud as horns / hind hooves land (the chimp's smash), a pained bawl
-- when hit, chewing the cud (the cow's), tearing grass grazing.
-- ============================================================================================
local BUFFALO_SOUNDS = {
	moo = { { id = "rbxassetid://96918354645375", start = 0.45, stop = 1.6, vol = 9 }, { id = "rbxassetid://117790307915406", start = 0.45, stop = 1.65, vol = 9 }, { id = "rbxassetid://103376227708421", start = 0.65, stop = 1.75, vol = 10 } },
	blow = { { id = "rbxassetid://0", start = 0.05, stop = 0.5, vol = 2 }, { id = "rbxassetid://0", start = 0.05, stop = 0.7, vol = 18 } },
	bellow = { { id = "rbxassetid://0", start = 0, stop = 1.05, vol = 3 }, { id = "rbxassetid://96039957145926", start = 0.05, stop = 1.25, vol = 5.8 }, { id = "rbxassetid://99518196746519", start = 0.1, stop = 1.3, vol = 6.8 } },
	grunt = { { id = "rbxassetid://96039957145926", start = 0.05, stop = 0.5, vol = 5.8, rate = 0.9 } },
	hurt = { { id = "rbxassetid://133557785823159", start = 0, stop = 0.7, vol = 4.5 }, { id = "rbxassetid://125354683395400", start = 0.05, stop = 0.8, vol = 7 }, { id = "rbxassetid://116878508790727", start = 0, stop = 0.6, vol = 6 } },
	strike = { { id = "rbxassetid://117625136831256", start = 0, stop = 0.45, vol = 1.8 }, { id = "rbxassetid://120123033627349", start = 0.25, stop = 0.65, vol = 1.2 } },
	chew = { { id = "rbxassetid://92567926428169", start = 0.2, stop = 1.85, vol = 10 }, { id = "rbxassetid://93303808087161", start = 0.25, stop = 1.85, vol = 8 } },
	graze = { { id = "rbxassetid://0", start = 0.65, stop = 1.15, vol = 4.5 }, { id = "rbxassetid://0", start = 0.55, stop = 1.25, vol = 6 } },
}
-- how far each carries (studs): the moo a long way
local BUFFALO_SOUND_RANGE = { moo = 140, blow = 90, bellow = 120, grunt = 70, hurt = 110, strike = 50, chew = 22, graze = 26 }
-- the voice: one at a time (hurt > bellow > grunt > moo > blow > chew > graze); the thud goes alongside
local BUFFALO_VOICE = { hurt = 7, bellow = 6, grunt = 5, moo = 4, blow = 3, chew = 2, graze = 1 }
local localPlayer = Players.LocalPlayer
local NpcThreats = require(game:GetService("ReplicatedStorage"):WaitForChild("NpcThreats")) -- zombies / cavemen (2026-12-03)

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
-- shared between all buffalo
-- ============================================================================================
-- baked clips turned into CFrames once
local clipCache = {}
-- every running buffalo: { model, pos, facing, state, activity, alone, ... } (the herd logic reads these)
local herd = {}
-- startles that spread through a herd: { pos = where, threat = from where, t = when }
local alarms = {}
-- the buffalo's own clock (seconds the brain has run)
local now = 0
-- camera shake when a ram lands on this player (one for all buffalo)
local shakeTrauma = 0
if localPlayer and RunService.BindToRenderStep then
	RunService:BindToRenderStep("BuffaloHitShake", Enum.RenderPriority.Camera.Value + 1, function(dt)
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

-- the buffalo's models and the players' characters, for rays (refreshed every second)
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
	-- (zombies / cavemen - NpcThreats, 2026-12-03: like a person walking / running at its own speed, never crouching)
	for _, e in ipairs(NpcThreats.near(pos, range)) do
		local v = e.root.AssemblyLinearVelocity
		local flatV = Vector3.new(v.X, 0, v.Z)
		table.insert(list, {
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
-- one buffalo: everything below runs once per buffalo model; it returns the buffalo's per-frame update
-- ============================================================================================
local function startBuffalo(model)
	local root = model:WaitForChild("Buffalo-cape", 10)
	if not root then
		return nil
	end
	-- the mesh's middle is this far above its hooves
	local BODY_UP = root.Size.Y / 2
	local folder = model:WaitForChild("BuffaloClips", 10)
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
	-- each bone's axes (side = the buffalo's right, up, fwd = toward its tail) in that bone's own space
	local rig = {}
	for name, bone in pairs(allBones) do
		local rest = root.CFrame:ToObjectSpace(bone.WorldCFrame)
		rig[name] = {
			side = rest:VectorToObjectSpace(Vector3.xAxis),
			up = rest:VectorToObjectSpace(Vector3.yAxis),
			fwd = rest:VectorToObjectSpace(Vector3.zAxis),
		}
	end

	-- clips (shared between buffalo)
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
	if not (clips.Idle1 and clips.Walk and clips.Run and clips.Eat and clips.Sleep and clips.SleepStand and clips.Attack) then
		warn("BuffaloBrain: " .. model:GetFullName() .. " is missing clips in BuffaloClips")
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

	-- this buffalo in the shared herd list
	local me = { model = model, pos = position, facing = facing, state = "graze", activity = "graze", alone = true, root = root, seen = setmetatable({}, { __mode = "k" }), restNeed = rng:NextNumber(0, 0.6) }
	table.insert(herd, me)

	-- ============================================================================================
	-- getting about: steps over the ground; it won't walk into water deeper than its knees, up walls or off drops
	-- ============================================================================================
	local function tryStep(dir, dist)
		dryParams.FilterDescendantsInstances = rayIgnore
		-- something in front of its chest (the body reaches about 5 studs ahead of its middle)
		local wall = workspace:Raycast(position + Vector3.new(0, 1.4, 0), dir * (dist + 5.2), dryParams)
		if wall and wall.Normal.Y < 0.45 then
			return false, wall.Normal
		end
		local nextP = position + dir * dist
		local g, hit = groundAt(nextP.X, nextP.Z, position.Y)
		if not g then
			return false
		end
		local ahead = position + dir * (dist + 4.5)
		local ga = groundAt(ahead.X, ahead.Z, position.Y) or g
		if waterDepth(nextP.X, nextP.Z, position.Y, g) > 1 or waterDepth(ahead.X, ahead.Z, position.Y, ga) > 1.4 then
			return false
		end
		-- no steep banks up or down, and not down off the land it lives on (the island's edge drops to the sea)
		if hit.Normal.Y < 0.55 or g - position.Y > 1.6 or position.Y - g > 3 or g < home.Y - 5 then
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

	-- is the way ahead walkable for "dist" studs? (checked every 4 studs)
	local function pathClear(from, dir, dist)
		local saved = position
		position = from
		local ok = true
		local walked = 0
		while walked < dist do
			local step = math.min(4, dist - walked)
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

	-- walking toward a point; turns like a buffalo (slowly, in an arc; on the spot only when it has to). Returns
	-- arrived, blocked
	local curSpacing = SPACING
	local blockedFor = 0
	local detour, detourLeft = nil, 0
	local function moveToward(target, spd, dt, turnRate)
		spd *= Relocate.limpFactor(model) -- (a leg shot: it limps - slower)
		local to = Vector3.new(target.X - position.X, 0, target.Z - position.Z)
		if to.Magnitude < 0.6 then
			speed = damp(speed, 0, 6, dt)
			return true, false
		end
		local want = to.Unit
		if detour and detourLeft > 0 then
			detourLeft -= dt
			want = detour
		end
		facing = turnToward(facing, want, (turnRate or TURN_WALK) * dt)
		local off = math.abs(signedAngle(facing, want))
		local goal = spd * (off > 1.2 and 0.25 or (off > 0.6 and 0.6 or 1))
		-- slows down to stop at the point
		goal = math.min(goal, math.max(0.8, to.Magnitude * 1.5))
		speed = damp(speed, goal, spd > 8 and 4 or 3, dt)
		-- another buffalo or a person right in front: waits / goes round
		for _, o in ipairs(herd) do
			if o ~= me and o.model.Parent then
				local rel = Vector3.new(o.pos.X - position.X, 0, o.pos.Z - position.Z)
				if rel.Magnitude < curSpacing + 2 and rel.Magnitude > 0.1 and rel.Unit:Dot(facing) > 0.7 then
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

	-- ---- sounds: a few ready Sound objects on the buffalo (loaded at the start, reused - they play on the exact frame)
	local snd = { pool = {}, voice = { untilT = 0 }, queue = {}, hitSeen = model:GetAttribute("AttackUntil"), lastState = state, nextMoo = now + rng:NextNumber(3, 12), nextChew = 0, nextGraze = now + rng:NextNumber(1, 4) }
	do
		local preload = {}
		for kind, list in pairs(BUFFALO_SOUNDS) do
			snd.pool[kind] = {}
			local range = BUFFALO_SOUND_RANGE[kind] or 40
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
		-- (one blow at a time: it can flip between bolting and standing its ground)
		if kind == "blow" then
			if now < (snd.blowUntil or 0) then
				return
			end
			snd.blowUntil = now + 2.5
		end
		local where = root.Position + facing * 2.5 + Vector3.new(0, 1, 0)
		local cam = workspace.CurrentCamera
		if cam and (cam.CFrame.Position - where).Magnitude > (BUFFALO_SOUND_RANGE[kind] or 40) then
			return
		end
		local prio = BUFFALO_VOICE[kind]
		local v = snd.voice
		-- (cutting in over its own voice - the moo when it squares up / is hit: the old one is gone in 0.06 s and the
		-- new one starts after it - never two of its voices at once)
		local wait = 0
		if prio and now < v.untilT + 0.1 then
			if v.snd and prio > (BUFFALO_VOICE[v.kind] or 0) then
				local old, oldP = v.snd, v.p
				if oldP then
					oldP.token = (oldP.token or 0) + 1
					oldP.busyUntil = now
				end
				game:GetService("TweenService"):Create(old, TweenInfo.new(0.06, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Volume = 0 }):Play()
				task.delay(0.06, function()
					if not oldP or oldP.snd ~= old or oldP.busyUntil <= now then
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
	function snd.later(delay, kind, volMul)
		table.insert(snd.queue, { t = now + delay, kind = kind, vol = volMul })
	end
	-- once a frame: what's due; what each new state sounds like (the blow startled / squaring up / bolting, the
	-- bellow charging, the grunt ramming); a moo now and then in the herd (the mouth opens with it); chewing the cud;
	-- tearing grass
	function snd.update()
		local hb = model:GetAttribute("AttackUntil")
		if hb ~= snd.hitSeen then
			if typeof(hb) == "number" and (typeof(snd.hitSeen) ~= "number" or hb > snd.hitSeen) then
				snd.play("hurt")
			end
			snd.hitSeen = hb
		end
		for i = #snd.queue, 1, -1 do
			local q = snd.queue[i]
			if now >= q.t then
				table.remove(snd.queue, i)
				-- (a moo still waiting when it has turned on someone / bolted is dropped - the bellow / hurt is its voice now)
				local agitated = state == "threat" or state == "charge" or state == "ram" or state == "flee" or state == "startle"
				if q.kind ~= "moo" or not agitated then
					snd.play(q.kind, q.vol)
				end
			end
		end
		if state ~= snd.lastState then
			if state == "startle" or state == "threat" or state == "flee" then
				snd.play("blow")
				-- (squaring up: the deep bellow too)
				if state == "threat" then
					snd.later(0.4, "bellow", 0.9)
				end
			elseif state == "charge" then
				snd.play("bellow")
			elseif state == "ram" then
				snd.play("grunt")
			elseif state == "watch" and snd.lastState ~= "watch" and rng:NextNumber() < 0.6 and mooLeft <= 0 then
				-- (noticing someone: often a moo at them, the mouth opening with it)
				mooLeft = 1.8
				snd.later(0.3, "moo")
				snd.nextMoo = math.max(snd.nextMoo, now + 8)
			end
			snd.lastState = state
		end
		if (state == "graze" or state == "stand") and now >= snd.nextMoo then
			snd.nextMoo = now + rng:NextNumber(15, 35)
			if mooLeft <= 0 then
				mooLeft = 1.8
				snd.later(0.3, "moo")
			end
		end
		-- (chewing the cud: lying with the head up, or standing chewing)
		if (state == "lie" and action == "rest") or (state == "stand" and action == "chew") then
			if now >= snd.nextChew then
				snd.nextChew = now + rng:NextNumber(2.2, 3)
				snd.play("chew")
			end
		end
		-- (head down in the grass: tearing it now and then)
		if anim.name == "Eat" and now >= snd.nextGraze then
			snd.nextGraze = now + rng:NextNumber(3, 6)
			snd.play("graze")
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
		playClip("Eat", 1, 0.6)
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
		playClip("Idle1", 1, 0.5)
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

	-- a startle that spreads to the herd mates near it
	local function raiseAlarm(threatPos, foeP, attacked)
		table.insert(alarms, { pos = position, threat = threatPos, t = now, from = me, night = isNight(), foe = foeP, hit = attacked })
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
		if speed > 6 then
			-- at a run: keeps galloping (legs from the run) and butts with its head and neck (from the attack clip),
			-- slowing down after the toss - no switch of the whole body mid-stride
			setState("ram", "butt")
			headLayer.name, headLayer.t = "Attack", 0.3
		else
			-- standing right in front of them: the whole-body lunge
			setState("ram", "toss")
			-- from where the head is going down: the toss comes up through the player; it lunges into it
			playClip("Attack", 1, 0.35, 0.3)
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
	local function startFlee(from)
		-- (running off ends its defending - it stayed set and the buffalo ignored everyone for good, 2026-11-29)
		me.defending = false
		me.provokedAfterUp = nil
		local away = flatOf(position - from)
		fleeGoal = findGoal(away, FLEE_DIST, 18) or (position + away * 20)
		setState("flee", "run")
		me.activity = "flee"
		playClip("Run", 1, 0.25)
		raiseAlarm(from)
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
		elseif p.npc and require(game:GetService("ReplicatedStorage"):WaitForChild("BuildCover")).clear(position) then
			-- (a zombie / caveman: NpcThreats reports it - BuffaloServer RAM_DAMAGE)
			NpcThreats.hit(model, p.character, 30, position, 3)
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
				me.wary, me.waryQuiet = true, 0
				-- a fresh hit: a fresh go at them
				me.defending = false
				startDefend({ player = attacker, character = character, root = aroot }, isNight() and GUARD_LEAVE or DAY_LEAVE)
			end
		end

		-- ----- startles from herd mates -----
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
						if busy < GUARD_MAX + 1 and not me.defending then
							-- comes to its mate's help: goes for them (one hook)
							me.wasHit = true
							startDefend(a.foe, isNight() and GUARD_LEAVE or DAY_LEAVE, 1)
						else
							-- the rest: up, and standing facing them
							if isDown() then
								if state ~= "getUp" then
									startGetUp(true)
								end
								me.alertAfterUp = a.threat
							else
								setState("watch", "look")
								actionLeft = rng:NextNumber(4, 7)
								playClip("Idle1", 1, 0.3)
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
			local along = math.clamp(rel:Dot(facing), -4.2, 5.6)
			touch = flatDist(p.root.Position, position + facing * along) < 2.6
			local nose = position + facing * 5.2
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
					if busy < GUARD_MAX or touch or (inFace and flatDist(p.root.Position, position + facing * 5.2) < 4) then
						startDefend(p)
					elseif isDown() then
						if state ~= "getUp" then
							startGetUp(true)
						end
						me.alertAfterUp = p.root.Position
						me.wary, me.waryQuiet = true, 0
					elseif state ~= "watch" then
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
				local faceD = flatDist(p.root.Position, position + facing * 5.2)
				local crowded = state ~= "lie" and now > (me.spentUntil or 0) and ((inFace and faceD < (me.alone and 6 or 4)) or me.pushCount >= (me.alone and 2 or 3))
				if crowded then
					me.pushCount = 0
					startDefend(p)
				elseif state == "lie" then
					startGetUp(p.approach > 6)
					me.avoidAfterUp = true
					me.wary, me.waryQuiet = true, 0
				else
					-- walks off (trots if they're running at it), then turns and watches
					local away = flatOf(position - p.root.Position)
					local goal = findGoal(away, zone + 10 - p.dist, 4)
					if goal then
						startWalk(goal, (p.approach > 6 or p.speed > 18 or p.dist < 5) and TROT_SPEED or BRISK_SPEED, "avoid")
						threat = p.root.Position
						me.activity = "stand"
						if not me.alone then
							raiseAlarm(p.root.Position)
						end
					end
				end
			elseif p.dist < alertRange and (p.approach > 3 or (me.alone and clock > (me.watchAgain or 0))) and state ~= "walk" and state ~= "watch" and state ~= "lie" then
				me.watchAgain = clock + rng:NextNumber(10, 20)
				-- someone coming: head up, watches them
				setState("watch", "look")
				me.activity = "stand"
				actionLeft = rng:NextNumber(3, 6)
				playClip("Idle1", 1, 0.4)
			end
			-- someone standing still near a calm buffalo: it may come over and sniff them
			if p.speed < 1 and p.dist < 26 and p.dist > zone + 1 then
				stillTime += dt
			else
				stillTime = 0
			end
			curiousCool -= dt
			if stillTime > 5 and curiousCool <= 0 and (state == "graze" or state == "stand") and now > calmUntil then
				curiousCool = rng:NextNumber(40, 90)
				if rng:NextNumber() < 0.3 then
					foe = p
					setState("curious", "approach")
					me.activity = "stand"
				end
			end
		end

		-- someone right behind it, at its hindquarters: it kicks back with both hind legs (when it's alert to them -
		-- fighting, wary, being touched - or they're running about right behind it)
		me.kickCool = (me.kickCool or 0) - dt
		if p and not p.ragdolled and me.kickCool <= 0 and not isDown() and state ~= "ram" and state ~= "kick" and state ~= "charge" then
			local behind = -(p.root.Position - position):Dot(facing)
			if behind > 2.5 and flatDist(p.root.Position, position - facing * 4.6) < KICK_ZONE and math.abs(p.root.Position.Y - position.Y) < 7 and (me.defending or me.wary or touch or p.speed > 12 or state == "threat") then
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
				playClip("Eat", 1, 0.5)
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
				if r < 0.3 or not clips.LookL then
					playClip("Idle2", 1, 0.4, 0)
				else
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
					snd.later(0.3, "moo")
				end
			end
			if nearest and not me.alone and nearestDist > REJOIN and centroid then
				startWalk(centroid + flatOf(position - centroid) * 8, WALK_SPEED, "rejoin")
			elseif me.alone and nearest and nearestDist < 160 and rng:NextNumber() < dt * 0.05 then
				-- other buffalo about: goes to them
				startWalk(nearest.pos + flatOf(position - nearest.pos) * 9, WALK_SPEED, "rejoin")
			elseif boutLeft <= 0 then
				begin(nextActivity())
			end
		elseif state == "watch" or state == "startle" then
			-- head up, ears forward, turned to whatever it's watching; stops chewing (pulling up over a few steps if it
			-- was moving)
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
					-- moves off with the others, away from it
					local away = flatOf(position - threat)
					if centroid then
						away = (away * 2 + flatOf(centroid - position)).Unit
					end
					local goal = findGoal(away, rng:NextNumber(14, 22), 6)
					if goal then
						startWalk(goal, TROT_SPEED, "avoid")
					else
						startStand()
					end
				elseif p and p.dist < ALERT_RANGE and p.approach > 1 then
					actionLeft = 1
				else
					begin(rng:NextNumber() < 0.6 and "graze" or "stand")
				end
			end
		elseif state == "walk" then
			local spd = me.walkSpeed or WALK_SPEED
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
				local headTo = flatDist(tp.Position, position + facing * 4.8)
				lookWGoal = 1
				local rel = root.CFrame:VectorToObjectSpace(tp.Position - position)
				lookYawGoal = yawToward(rel, 1)
				lookPitchGoal = -0.1
				if headTo < 2.4 then
					action = "sniff"
					actionLeft = rng:NextNumber(2.5, 4.5)
				else
					moveToward(tp.Position - to * 5.6, 2.2, dt, TURN_WALK)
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
				-- head raised, chin up, staring down its nose at them
				lookPitchGoal = math.clamp(math.atan2(rel.Y, Vector3.new(rel.X, 0, rel.Z).Magnitude), -0.35, 0.25) + 0.22
				-- a toss of the head now and then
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
				local faceD = flatDist(position + facing * 5.2, tp.Position)
				local v = tp.AssemblyLinearVelocity
				local coming = Vector3.new(v.X, 0, v.Z):Dot(flatOf(position - tp.Position)) > 1.5
				local pressing = me.wasHit or faceD < 7 or (coming and faceD < 13)
				-- (beside its head it can hook sideways: it swings round into the hook)
				local besideHead = flatDist(position + facing * 4.8, tp.Position) < RAM_REACH + 2.5
				local squared = math.abs(signedAngle(facing, flatOf(tp.Position - position))) < (besideHead and 1.1 or 0.4)
				if (me.landed or 0) >= (me.budget or RAM_BUDGET) then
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
					if flatDist(position + facing * 4.8, tp.Position) < RAM_REACH + 3 then
						startRam()
					else
						startCharge()
					end
				elseif stateTime > 3 and squared and not me.bluffed and faceD < 16 and faceD > 7 and rng:NextNumber() < dt * 0.6 then
					-- a bluff: a short rush at them that pulls up short
					me.bluffed = true
					me.bluff = true
					startCharge()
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
				local headPos = position + facing * 4.8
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
		elseif state == "ram" then
			-- the head drops and tosses up through them, still driving forward
			local at = action == "butt" and headLayer.t or anim.t
			if action == "toss" then
				anim.speed = (at > 0.6 and at < 1.05) and 0.85 or 1
			end
			local tp = foe and foe.root
			speed = damp(speed, 0, action == "butt" and 2 or 3, dt)
			moveFlat(facing, speed * dt)
			if action == "toss" and tp and tp.Parent and at < 0.8 then
				-- swings its head round into them while the head is down (a sideways hook)
				facing = turnToward(facing, flatOf(tp.Position - position), 1.5 * dt)
			end
			if tp and tp.Parent and not hitSent and at > 0.5 and at < 1.15 then
				local reach = math.huge
				for _, name in ipairs({ "Head_M", "Jaw_M", "Ear2_L", "Ear2_R" }) do
					local b = allBones[name]
					if b then
						reach = math.min(reach, closestPartDistance(b.TransformedWorldCFrame.Position, foe.character))
					end
				end
				if reach < HEAD_HIT then
					sendRam(foe)
				end
			end
			if at > 1.45 and me.defending then
				-- holds its ground and stares at them again (goes again only if they stay close or keep coming)
				setState("threat", "stare")
				playClip("Idle1", 1.3, 0.45, 0)
				stateTime = 0.2
			elseif at > 1.45 then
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
			-- bucks: weight onto the front legs, rump up, both hind legs lash out backwards; then it turns on them
			speed = damp(speed, 0, 10, dt)
			local kp = me.kickFoe
			local kroot = kp and kp.root
			if kroot and kroot.Parent and not me.kickHit and me.kickT > 0.2 and me.kickT < 0.45 then
				local behind = -(kroot.Position - position):Dot(facing)
				if behind > 2 and flatDist(kroot.Position, position - facing * 4.6) < KICK_ZONE + 0.8 and math.abs(kroot.Position.Y - position.Y) < 7 then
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
					elseif kp.npc and require(game:GetService("ReplicatedStorage"):WaitForChild("BuildCover")).clear(position) then
						-- (a zombie / caveman: NpcThreats reports it - BuffaloServer KICK_DAMAGE)
						NpcThreats.hit(model, kp.character, 15, position, 2)
					end
				end
			end
			if me.kickT > 0.8 then
				if kroot and kroot.Parent and flatDist(kroot.Position, position) < 25 then
					if me.defending then
						foe = kp
						setState("threat", "stare")
						stateTime = 0.6
					elseif now > (me.spentUntil or 0) then
						-- turns on them
						startDefend(kp, isNight() and GUARD_LEAVE or 14)
					else
						threat = kroot.Position
						setState("watch", "look")
						actionLeft = rng:NextNumber(2, 4)
					end
				else
					setState("watch", "look")
					actionLeft = rng:NextNumber(2, 4)
				end
			end
		elseif state == "flee" then
			-- gallops off, then slows to a walk and settles
			local arrived, blocked = moveToward(fleeGoal, FLEE_SPEED, dt, TURN_RUN)
			if arrived or (blocked and stateTime > 1.5) or stateTime > 8 then
				setState("settle", "walk")
				target = position + facing * 6
			end
		elseif state == "settle" then
			local arrived = moveToward(target, WALK_SPEED, dt, TURN_WALK)
			if arrived or stateTime > 4 then
				foe = nil
				startGraze()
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

		-- keeps its distance from the others (a buffalo's length or so)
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
			local f = position + facing * 3.2
			local b = position - facing * 2.8
			local gf = groundAt(f.X, f.Z, position.Y) or position.Y
			local gb = groundAt(b.X, b.Z, position.Y) or position.Y
			local right = facing:Cross(Vector3.yAxis)
			local l = position - right * 1.2
			local r = position + right * 1.2
			local gl = groundAt(l.X, l.Z, position.Y) or position.Y
			local gr = groundAt(r.X, r.Z, position.Y) or position.Y
			local pitch = math.clamp(math.atan2(gf - gb, 6), -0.35, 0.35)
			local roll = math.clamp(math.atan2(gr - gl, 2.4), -0.2, 0.2) * 0.6
			local up = CFrame.fromAxisAngle(right, pitch) * CFrame.fromAxisAngle(facing, -roll)
			groundUp = groundUp:Lerp(up:VectorToWorldSpace(Vector3.yAxis), math.min(1, dt * 5)).Unit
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
			if gaitVel > (running and 5.2 or 6.6) then
				if anim.name ~= "Run" then
					playClip("Run", 1, 0.3)
				end
				anim.speed = math.clamp(gaitVel / RUN_GROUND, 0.5, RUN_MAX)
			elseif (state == "graze" and action == "step") or gaitVel > (walking and 0.15 or 0.4) then
				if anim.name ~= "Walk" then
					playClip("Walk", 1, anim.name == "Eat" and 0.7 or 0.4)
				end
				anim.speed = math.clamp(gaitVel / WALK_GROUND, 0.35, 1.9)
			elseif anim.name == "Walk" or anim.name == "Run" then
				playClip(state == "graze" and "Eat" or "Idle1", state == "threat" and 1.3 or 1, 0.4)
			end
		elseif state == "watch" or state == "startle" or state == "threat" then
			if anim.name ~= "Idle1" then
				playClip("Idle1", 1, 0.3)
			end
			-- (warning: breathing hard)
			anim.speed = state == "threat" and 1.3 or 1
		end
		-- the grazing head while it steps
		local curled = state == "lie" and action == "curl"
		local butt = state == "ram" and action == "butt"
		local sniff = state == "lieDown" and action == "sniff"
		local layerRate = (curled or headLayer.name == "Idle2") and 1.2 or (butt and 6 or (sniff and 2.5 or 4))
		-- (a gentle ramp: starts and ends slowly - an exponential ease moves most on its first frame and snaps)
		headLayer.k = math.clamp((headLayer.k or 0) + (((state == "graze" and action == "step") or sniff or curled or butt) and 1 or -1) * layerRate * 0.35 * dt, 0, 1)
		headLayer.w = smooth(headLayer.k)
		if headLayer.w < 0.05 and not butt then
			headLayer.name = curled and "Idle2" or "Eat"
		end
		headLayer.t += animDt * (headLayer.name == "Attack" and ((headLayer.t > 0.6 and headLayer.t < 1.05) and 0.85 or 1) or 1)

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
			rot("Root_M", "side", -0.2 * up)
			rot("Spine1_M", "side", 0.15 * up)
			rot("Hip_L", "side", -0.62 * kw)
			rot("Hip_R", "side", -0.52 * kw)
			rot("Knee_L", "side", -0.15 * up)
			rot("Knee_R", "side", -0.12 * up)
			rot("Ankle_L", "side", -0.35 * up)
			rot("Ankle_R", "side", -0.3 * up)
			rot("Neck_M", "side", -0.25 * up)
			rot("Tail1_M", "side", 0.6 * up)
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
			me.toss = math.max(0, me.toss - dt * 1.8)
			-- up and back down, easing in and out
			pitch += math.sin((1 - me.toss) * math.pi) ^ 2 * 0.45
		end
		pitch += mooW * 0.35
		local lieUp = (state == "lie" and (me.lieHeadUp or 1) or 0)
		me.lieUpW = damp(me.lieUpW or 0, lieUp, 1.5, dt)
		rot("Neck_M", "side", (pitch * 0.35) + me.lieUpW * 1.0)
		rot("Neck1_M", "side", (pitch * 0.35) + me.lieUpW * 0.7)
		rot("Neck2_M", "side", pitch * 0.3)
		-- (lying with the head up: the muzzle tipped back down, not at the sky)
		rot("Head_M", "side", -me.lieUpW * 1.55)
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
-- every buffalo from one loop: every frame within LOD_NEAR studs of the camera, every 2nd frame within LOD_MID, every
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
		local ok, update, root, stop = pcall(startBuffalo, m)
		if not ok then
			warn("BuffaloBrain: " .. m:GetFullName() .. ": " .. tostring(update))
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

local function stopBuffalo(m)
	local c = running[m]
	running[m] = nil
	if c and c.stop then
		c.stop()
	end
end

for _, m in ipairs(CollectionService:GetTagged("Buffalo")) do
	tryStart(m)
end
CollectionService:GetInstanceAddedSignal("Buffalo"):Connect(tryStart)
CollectionService:GetInstanceRemovedSignal("Buffalo"):Connect(stopBuffalo)
-- (UPDATE 140: this screen takes the buffalos over - each starts again from where it is now, AnimalSync)
AnimalSync.onGain("Buffalo", function()
	for m in pairs(running) do
		stopBuffalo(m)
		AnimalSync.cleanLocal(m)
	end
	for _, m in ipairs(CollectionService:GetTagged("Buffalo")) do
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
		for _, m in ipairs(CollectionService:GetTagged("Buffalo")) do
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
	local syncOwned = AnimalSync.owns("Buffalo")
	for m, c in pairs(running) do
		if c.update then
			if not m.Parent or not c.root.Parent then
				stopBuffalo(m)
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
						warn("BuffaloBrain: " .. m:GetFullName() .. ": " .. tostring(err))
						stopBuffalo(m)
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
