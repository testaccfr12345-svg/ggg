-- PandaBrain: ONE client script that runs every giant panda in the game (CollectionService tag "Panda").
-- Put it in StarterPlayer > StarterPlayerScripts as a LocalScript. Each panda model (SKM_Panda_Animations) needs its
-- PandaClips folder (baked clips); the server side is PandaServer (the swipe, the knock-down, the Hit event for weapons).
--
-- How a giant panda lives (from panda research and zoo / reserve footage):
--  * it lives alone and does very little but eat and rest: about half its day it sits eating - down on its rump, back
--    upright, hind legs out in front, a stalk held up to its mouth in both forepaws, biting, chewing, reaching down for
--    the next one - then it gets up, shuffles a few steps on and sits down again. There's no bamboo on this island,
--    so it feeds on the grass and leaves where the ground is grassy.
--  * the rest of the time it rests or sleeps, lying on its side, in its bed in cover; all night (Lighting.ClockTime
--    20:00-5:30) it sleeps there. It sits down rear end first (front paws still on the ground), then lifts its front;
--    it gets up front end first. From sitting it rolls over onto its side to lie down.
--  * it moves little and slowly (a rolling amble, head low), now and then rubs its back on a tree trunk (scent marking)
--    and drinks at the water.
--  * senses: fair eyes (someone moving in the open within ~25 studs, still ~8, crouching halves it, cover hides you),
--    good ears (running ~30, walking ~14, crouching ~4; half through a wall), a very good nose by the wind (downwind
--    ~50, across ~15, upwind ~5; workspace.GlobalWind, or a light breeze slowly swinging round).
--  * people: shy. Someone it knows is about but keeping off it watches while it eats; someone coming toward it within
--    LEAVE_RANGE: it gets up and ambles off; close (FLIGHT_ZONE) or rushing it, or running: it gets up and lumbers off
--    at a gallop (a short way - pandas aren't runners), then stops and looks back, wary of them for FEAR_TIME s.
--  * startled right beside it (stumbled on while it sits or lies), cornered, or hit (weapons fire model.Hit on the
--    server): it huffs, champs its jaws and stamps a forepaw, then lunges and swipes with a forepaw (damage + a
--    knock-down, done by the server) - a couple of times if it was hit - then lumbers off.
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

-- speeds (studs/s): a slow rolling amble; a short lumbering gallop when it has to
local WALK_SPEED = 2.6
local BRISK_SPEED = 3.6
local SHUFFLE_SPEED = 1.5
local CHARGE_SPEED = 13
local FLEE_SPEED = 16
-- ground covered per second by each clip at its normal rate (measured on the planted paws), so they don't slide
local WALK_GROUND = 2.1
local RUN_GROUND = 8.5
-- the clips' fastest rates
local WALK_MAX = 2
local RUN_MAX = 1.9
-- turning (radians per second): a big, slow animal
local TURN_WALK = 1.3
local TURN_RUN = 3
-- other pandas: they keep apart (they live alone)
local SPACING = 9
-- its senses (studs, see the top): eyes, ears, nose
local SEE_RANGE = 25
local SEE_STILL = 0.3
local SEE_CROUCH = 0.5
local SEE_BEHIND = 0.5
local HEAR_RUN, HEAR_WALK, HEAR_CROUCH = 30, 14, 4
local HEAR_KNOW = 5
local SMELL_DOWN, SMELL_SIDE, SMELL_UP = 50, 15, 5
-- a player at or below this WalkSpeed is crouching (the game's crouch is 8)
local CROUCH_SPEED = 9
-- once it knows you're there: closer than FLIGHT_ZONE it gets up and runs (more if you come at it fast, run, or scared
-- it before); someone coming toward it within LEAVE_RANGE: it gets up and ambles off; further off it just watches
local FLIGHT_ZONE = 10
local LEAVE_RANGE = 22
-- how far it wanders from where it was put (its bed and rubbing tree are found within this too)
local HOME_RANGE = 70
-- running off: a line this long, worked out with pathfinding; it runs until the person is SAFE_MIN-SAFE_MAX away
local FLEE_DIST = 25
local SAFE_MIN, SAFE_MAX = 35, 50
-- and it remembers them: for FEAR_TIME s it runs from them sooner, and won't settle with them within FEAR_ZONE
local FEAR_TIME = 60
local FEAR_ZONE = 25
-- after trouble it won't lie down while anyone is within WARY_DIST (until they've been off for WARY_CALM s)
local WARY_DIST = 30
local WARY_CALM = 8
-- the fight: the forepaw this close to the player's body is a hit; a rush gives up after CHARGE_GIVE_UP s; hit, it
-- swipes SWIPE_BUDGET times (+1 each time it's hit again) before it goes - startled or cornered, once
local SWIPE_REACH = 1.7
local CHARGE_GIVE_UP = 3
local SWIPE_BUDGET = 2
-- the Attack clip (a rear-up and forepaw swipe): the paw comes down through them between ATK_HIT0 and ATK_HIT1
local ATK_HIT0, ATK_HIT1 = 0.42, 0.75
-- the body: the muzzle and rump this far from its middle
local NOSE = 3.6
local RUMP = 3.9
local rng = Random.new()

-- ============================================================================================
-- SOUNDS (2026-11-21, made with ElevenLabs - files in "Sounds/Panda"; ids are the uploaded Roblox audio,
-- "rbxassetid://0" = not uploaded yet: skipped). start / stop = the part of the file that is the sound (measured),
-- vol = loudness (vol * 0.5 is used), rate = played faster / slower. Huffs and champing jaws when upset, the forepaw
-- stamp, a growl as it charges and swipes, the paw's thud as it lands, a pained growl when hit, a soft bleat now and
-- then, munching as it eats, snoring asleep.
-- ============================================================================================
local PANDA_SOUNDS = {
	huff = { { id = "rbxassetid://76537584745962", start = 0, stop = 0.38, vol = 6 }, { id = "rbxassetid://135319982476722", start = 0.06, stop = 0.4, vol = 6 } },
	champ = { { id = "rbxassetid://137636022806282", start = 0.4, stop = 0.52, vol = 7 } },
	growl = {  },
	swipe = {  },
	stamp = { { id = "rbxassetid://95716238279677", start = 0.26, stop = 0.46, vol = 4.5 }, { id = "rbxassetid://72490816737333", start = 1.1, stop = 1.26, vol = 12 } },
	hurt = { { id = "rbxassetid://140598132871833", start = 0, stop = 0.6, vol = 4.6 }, { id = "rbxassetid://95556426902114", start = 0, stop = 0.62, vol = 8 } },
	bleat = {  },
	munch = {  },
	snore = { { id = "rbxassetid://136879169418933", start = 0.12, stop = 1.9, vol = 20 }, { id = "rbxassetid://99288244779437", start = 0.12, stop = 1.9, vol = 20 } },
}
-- how far each carries (studs)
local PANDA_SOUND_RANGE = { huff = 60, champ = 35, growl = 70, swipe = 45, stamp = 40, hurt = 100, bleat = 70, munch = 22, snore = 22 }
-- the voice: one at a time (hurt > growl > huff > bleat > munch > snore); champing, stamps and the paw go alongside
local PANDA_VOICE = { hurt = 6, growl = 5, huff = 4, bleat = 3, munch = 2, snore = 1 }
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
-- shared between all pandas
-- ============================================================================================
-- baked clips turned into CFrames once
local clipCache = {}
-- every running panda: { model, pos, facing, state, ... }
local herd = {}
-- alarms other pandas hear: { pos = where, threat = from where, t = when, run = it bolted }
local alarms = {}
-- the pandas' own clock (seconds the brain has run)
local now = 0
-- camera shake when a swipe lands on this player (one for all pandas)
local shakeTrauma = 0
if localPlayer and RunService.BindToRenderStep then
	RunService:BindToRenderStep("PandaHitShake", Enum.RenderPriority.Camera.Value + 1, function(dt)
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

-- the ragdoll from a swipe (the server breaks the joints; this client, which owns the character, does the physics)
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

-- the pandas' models and the players' characters, for rays (refreshed every second)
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

-- the neck and head (a head-only layer mask)
local NECK = {
	Chest_M = 0.4, Neck_M = 1, Head_M = 1, Jaw_M = 1, Eye_L = 1, Eye_R = 1, Ear1_L = 1, Ear2_L = 1, Ear3_L = 1,
	Ear1_R = 1, Ear2_R = 1, Ear3_R = 1,
}
-- the legs (stepping round on the spot uses the walk on these only)
local LEGS = {}
for _, side in ipairs({ "L", "R" }) do
	for _, b in ipairs({ "Hip_", "Knee_", "Ankle_", "Toes1_", "Toes_", "Scapula_", "Shoulder_", "Elbow_", "Wrist_" }) do
		LEGS[b .. side] = 1
	end
end

-- ============================================================================================
-- one panda: everything below runs once per panda model; it returns the panda's per-frame update
-- ============================================================================================
local function startPanda(model)
	local root = model:WaitForChild("Panda", 10)
	if not root or not root:IsA("BasePart") then
		return nil
	end
	-- the mesh's middle is this far above its hooves
	local BODY_UP = root.Size.Y / 2
	local folder = model:WaitForChild("PandaClips", 10)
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
	-- each bone's axes (side = the panda's right, up, fwd = toward its tail) in that bone's own space
	local rig = {}
	for name, bone in pairs(allBones) do
		local rest = root.CFrame:ToObjectSpace(bone.WorldCFrame)
		rig[name] = {
			side = rest:VectorToObjectSpace(Vector3.xAxis),
			up = rest:VectorToObjectSpace(Vector3.yAxis),
			fwd = rest:VectorToObjectSpace(Vector3.zAxis),
		}
	end

	-- clips (shared between pandas)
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
	if not (clips.Idle and clips.Walk and clips.Run and clips.Attack and clips.SitDown and clips.SitEat and clips.SitReach and clips.LieDown and clips.Lie) then
		warn("PandaBrain: " .. model:GetFullName() .. " is missing clips in PandaClips")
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

	-- the playing clip (with a crossfade from the last one), and a spare head layer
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

	-- this panda in the shared list
	local me = { model = model, pos = position, facing = facing, state = "eat", root = root, seen = setmetatable({}, { __mode = "k" }), restNeed = rng:NextNumber(0, 0.4), seed = rng:NextNumber(1, 99), sensedAt = setmetatable({}, { __mode = "k" }), sensedPos = setmetatable({}, { __mode = "k" }) }
	table.insert(herd, me)

	-- ============================================================================================
	-- getting about: steps over the ground; it won't wade deeper than its belly, go up walls or off drops
	-- ============================================================================================
	local function tryStep(dir, dist)
		dryParams.FilterDescendantsInstances = rayIgnore
		-- something in front of its chest (a knee-high step it just steps up; chest-high is a wall)
		local wall = workspace:Raycast(position + Vector3.new(0, 2, 0), dir * (dist + NOSE + 0.1), dryParams)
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
		-- another panda right in front: slows down (over a step or two, no sudden stop)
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
							local stand = Vector3.new(hit.Position.X, 0, hit.Position.Z) + n * 1.6
							local gs = dryFlat(stand.X, stand.Z)
							if gs and math.abs(gs.Y - g) < 1.2 then
								local tangent = n:Cross(Vector3.yAxis)
								-- (room for its body along the trunk, both ways, and nothing in the way of its other flank)
								local room = true
								for _, v in ipairs({ tangent * 4.2, -tangent * 4.2, n * 3.2 }) do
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
	local state = "eat"
	local stateTime = 0
	local action = "eat"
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

	-- ---- sounds: a few ready Sound objects on the panda (loaded at the start, reused - they play on the exact frame)
	local snd = { pool = {}, voice = { untilT = 0 }, queue = {}, hitSeen = model:GetAttribute("AttackUntil"), nextMunch = now + rng:NextNumber(2, 5), nextBleat = now + rng:NextNumber(30, 90), nextSnore = 0, nextChamp = 0 }
	do
		local preload = {}
		for kind, list in pairs(PANDA_SOUNDS) do
			snd.pool[kind] = {}
			local range = PANDA_SOUND_RANGE[kind] or 40
			for _, e in ipairs(list) do
				if e.id and e.id ~= "rbxassetid://0" then
					local att = Instance.new("Attachment")
					att.Name = "Sound_" .. kind
					att.Parent = root
					local so = Instance.new("Sound")
					so.SoundId = e.id
					so.RollOffMode = Enum.RollOffMode.LinearSquare
					so.RollOffMinDistance = math.min(16, range * 0.25)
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
		local where = root.Position + facing * 1.5 + Vector3.new(0, 1, 0)
		local cam = workspace.CurrentCamera
		if cam and (cam.CFrame.Position - where).Magnitude > (PANDA_SOUND_RANGE[kind] or 40) then
			return
		end
		local prio = PANDA_VOICE[kind]
		local v = snd.voice
		if prio and now < v.untilT + 0.1 then
			if v.snd and prio > (PANDA_VOICE[v.kind] or 0) then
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
		so.PlaybackSpeed = (e.rate or 1) * rng:NextNumber(0.94, 1.05)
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
	-- once a frame: what's due; the pained growl when hit; champing while it champs; munching as it eats; a bleat now
	-- and then; snoring asleep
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
		if champing and now >= snd.nextChamp then
			snd.nextChamp = now + rng:NextNumber(1.4, 2.4)
			snd.play("champ")
		end
		if anim.name == "SitEat" and now >= snd.nextMunch then
			snd.nextMunch = now + rng:NextNumber(2.5, 5)
			snd.play("munch", 0.9)
		end
		if (state == "eat" or state == "walk" or state == "rest") and action ~= "sleep" and now >= snd.nextBleat then
			snd.nextBleat = now + rng:NextNumber(45, 120)
			snd.play("bleat")
		end
		if action == "sleep" and now >= snd.nextSnore then
			snd.nextSnore = now + rng:NextNumber(3.5, 5)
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
	-- its posture: standing, sitting (on its rump, eating) or lying (on its side). Going from one to another plays the
	-- clips in turn (sitting down: rear first; getting up: front first; lying down: from sitting, over onto its side)
	-- ============================================================================================
	local posture = "stand"
	local trans = { list = nil, i = 1, after = nil }
	local function runTrans(list, after, label)
		setState("trans", label)
		trans.list, trans.i, trans.after = list, 1, after
		local s = list[1]
		playClip(s[1], s[2], 0.3, s[2] < 0 and clips[s[1]].length or 0)
	end
	local function toStand(fast, after)
		if posture == "stand" then
			after()
			return
		end
		local sp = fast and -1.8 or -1
		local list = {}
		if posture == "lie" then
			table.insert(list, { "LieDown", sp, "sit" })
		end
		table.insert(list, { "SitDown", sp, "stand" })
		runTrans(list, after, "up")
	end
	local function toSit(after)
		if posture == "sit" then
			after()
			return
		end
		if posture == "lie" then
			runTrans({ { "LieDown", -1, "sit" } }, after, "situp")
		else
			runTrans({ { "SitDown", 1, "sit" } }, after, "sitdown")
		end
	end
	local function toLie(after)
		if posture == "lie" then
			after()
			return
		end
		local list = {}
		if posture == "stand" then
			table.insert(list, { "SitDown", 1, "sit" })
		end
		table.insert(list, { "LieDown", 1, "lie" })
		runTrans(list, after, "liedown")
	end

	-- ============================================================================================
	-- what it does
	-- ============================================================================================
	local function startStand()
		setState("stand", "look")
		me.activity = "stand"
		boutLeft = rng:NextNumber(4, 10)
		playClip((clips.Idle2 and rng:NextNumber() < 0.6) and "Idle2" or "Idle", 1, 0.5, 0)
	end
	-- something's there (on its feet): stops, head up, ears forward, sniffing the air, turned to it
	local function startAlert(at, how)
		if state ~= "alert" then
			setState("alert", how == "smell" and "sniff" or "listen")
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
	-- eating: down on its rump, a stalk held up to its mouth
	local function sitAndEat(newBout)
		me.activity = "eat"
		if newBout then
			boutLeft = rng:NextNumber(60, 150)
		end
		toSit(function()
			setState("eat", "eat")
			actionLeft = rng:NextNumber(6, 16)
			me.shuffleT = rng:NextNumber(20, 45)
			playClip("SitEat", 1, 0.4, rng:NextNumber(0, 5))
		end)
	end
	-- resting: over onto its side (asleep at night)
	local function lieAndRest()
		if me.wary and (me.nearDist or math.huge) < WARY_DIST then
			-- not with that person still about
			sitAndEat(true)
			return
		end
		me.activity = "rest"
		toLie(function()
			setState("rest", isNight() and "sleep" or "rest")
			playClip("Lie", 1, 0.5)
			boutLeft = rng:NextNumber(90, 240)
			actionLeft = rng:NextNumber(20, 50)
		end)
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
	-- off at a lumbering gallop (up off its rump / side first, quickly)
	local function startFlee(from, huff)
		me.afterFight = nil -- (2026-11-29: left set, it ignored everyone for good)
		threat = from
		me.activity = "flee"
		me.avoidFrom, me.avoidUntil = from, now + 60
		if huff then
			me.snort = 1
			snd.play("huff")
		end
		toStand(true, function()
			local away = flatOf(position - threat)
			fleeGoal = escapeGoal(threat, FLEE_DIST) or (position + away * 15)
			me.safeDist = rng:NextNumber(SAFE_MIN, SAFE_MAX)
			flight.safe = me.safeDist + 6
			flight.path = nil
			me.replanT = 2
			planFlight(threat)
			setState("flee", "run")
			me.activity = "flee"
			if speed < 3 and clips.IdleToRun and anim.name ~= "Run" then
				playClip("IdleToRun", 1, 0.15, 0)
			else
				playClip("Run", 1, 0.25)
			end
		end)
	end
	-- gets up and ambles off, away from them (false if there's nowhere to go)
	local function startLeave(from)
		me.afterFight = nil
		local goal = escapeGoal(from, rng:NextNumber(18, 30))
		if not goal then
			return false
		end
		threat = from
		me.avoidFrom, me.avoidUntil = from, now + 60
		me.activity = "avoid"
		toStand(false, function()
			startWalk(goal, BRISK_SPEED, "avoid", false)
			me.activity = "avoid"
		end)
		return true
	end
	-- a fight starts (or a fresh hit adds to it): hit, it swipes SWIPE_BUDGET times; startled or cornered, once
	local function beginFight(p, angry)
		if not (state == "threat" or state == "charge" or state == "swipe" or (state == "trans" and me.afterFight)) then
			me.landed, me.swipes = 0, 0
			me.budget = angry and SWIPE_BUDGET or 1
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
		me.landed, me.swipes = 0, 0
		me.fearUntil = now + FEAR_TIME
		foe = nil
		me.afterFight = nil
		startFlee(from, false)
	end
	-- the threat: on its feet, squared up, head low, huffing, champing its jaws, stamping a forepaw
	local function startThreat(p)
		foe = p
		me.afterFight = true
		toStand(true, function()
			me.afterFight = nil
			setState("threat", "huff")
			me.activity = "angry"
			me.snortCool = rng:NextNumber(0.1, 0.5)
			me.stampCool = rng:NextNumber(0.2, 0.7)
			if gaitVel < 1 then
				playClip("Idle", 1.4, 0.3, 0)
			end
		end)
	end
	-- a short rush in
	local function startCharge()
		setState("charge", "run")
		snd.play("growl")
		hitSent = false
		if speed < 3 and clips.IdleToRun and anim.name ~= "Run" then
			playClip("IdleToRun", 1, 0.15, 0)
		else
			playClip("Run", 1, 0.25)
		end
	end
	-- the swipe: it rears a little and brings a forepaw down and across
	local function startSwipe()
		hitSent = false
		setState("swipe", "paw")
		if rng:NextNumber() < 0.5 then
			snd.play("growl", 0.9)
		end
		playClip("Attack", 1, 0.2, 0)
	end
	-- the swipe lands (only the player who was hit reports it)
	local function sendSwipe(p)
		if hitSent then
			return
		end
		hitSent = true
		snd.play("swipe")
		me.landed = (me.landed or 0) + 1
		if p.player == localPlayer then
			shakeTrauma = math.min(1, shakeTrauma + 0.8)
			if strikeRemote and strikeRemote:IsA("RemoteEvent") then
				-- (not through a wall / gate someone built - BuildCover, 2026-12-01)
				if require(game:GetService("ReplicatedStorage"):WaitForChild("BuildCover")).clear(position) then
					strikeRemote:FireServer("swipe", facing)
				end
			end
		elseif p.player and p.player:IsA("Player") then
			-- (UPDATE 140: another player's - their own screen sends it, AnimalSync)
			if strikeRemote and strikeRemote:IsA("RemoteEvent") and require(game:GetService("ReplicatedStorage"):WaitForChild("BuildCover")).clear(position) then
				AnimalSync.strike(p.player, strikeRemote, "swipe", facing)
			end
		elseif p.npc then
			NpcThreats.hit(model, p.character, 20, position, 1.5)
		end
	end
	-- after a swipe: again if it's still angry and has swipes left, else off
	local function afterSwipe()
		local tp = foe and foe.root
		local budget = me.budget or 1
		local d = tp and tp.Parent and flatDist(tp.Position, position) or math.huge
		if d < 15 and (me.landed or 0) < budget and (me.swipes or 0) < budget + 1 and (me.angry or d < 6) then
			setState("threat", "huff")
			stateTime = me.angry and 0.3 or 0.8
		else
			endFight(tp and tp.Position or (position - facing * 5))
		end
	end

	-- next thing to do: mostly eating, often resting, now and then a back-rub on its tree, a drink, a look about
	local function nextActivity()
		if isNight() then
			return "rest"
		end
		local w = {
			eat = 0.6,
			rest = 0.22 + me.restNeed * 0.5,
			rub = (sites.rub and now - (me.rubbedAt or -1e9) > 200) and 0.06 or 0,
			drink = (sites.drink and now - (me.drankAt or -1e9) > 300) and 0.06 or 0,
			stand = 0.04,
		}
		local order = { "eat", "rest", "rub", "drink", "stand" }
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
		return "eat"
	end
	-- there (or as near as it got)
	local function onArrive(kind)
		if kind == "bed" then
			lieAndRest()
		elseif kind == "drink" and sites.drink and flatDist(position, sites.drink.stand) < 3.5 then
			setState("drink", "face")
			me.activity = "drink"
		elseif kind == "rub" and sites.rub and flatDist(position, sites.rub.stand) < 3 then
			setState("rub", "line")
			me.activity = "rub"
		elseif kind == "avoid" then
			-- far enough: stops and looks back
			startAlert(threat or (position - facing * 10), "hear")
			actionLeft = rng:NextNumber(3, 6)
		else
			sitAndEat(true)
		end
	end
	-- grassy ground (what it can feed on)?
	local grassParams = RaycastParams.new()
	grassParams.FilterType = Enum.RaycastFilterType.Include
	grassParams.FilterDescendantsInstances = { workspace.Terrain }
	local function grassy(p)
		local hit = workspace:Raycast(p + Vector3.new(0, 4, 0), Vector3.new(0, -10, 0), grassParams)
		return hit and (hit.Material == Enum.Material.Grass or hit.Material == Enum.Material.LeafyGrass or hit.Material == Enum.Material.Mud or hit.Material == Enum.Material.Ground)
	end
	local function begin(kind)
		if isNight() then
			kind = "rest"
		end
		if kind == "eat" then
			-- a fresh patch 8-25 studs on (grassy if it can find one), away from trouble, not too far from home
			local best = nil
			for _ = 1, 4 do
				local dir = rotateFlat(facing, rng:NextNumber(-1.8, 1.8))
				if flatDist(position, home) > HOME_RANGE * 0.6 then
					dir = (dir + flatOf(home - position) * 1.5).Unit
				end
				if me.avoidFrom and now < (me.avoidUntil or 0) then
					dir = (dir + flatOf(position - me.avoidFrom) * 2).Unit
				end
				local goal = findGoal(dir, rng:NextNumber(8, 25), 6)
				if goal and flatDist(goal, position) > 4 then
					best = best or goal
					if grassy(goal) then
						best = goal
						break
					end
				end
			end
			if best then
				toStand(false, function()
					startWalk(best, WALK_SPEED, "patch", false)
				end)
			else
				sitAndEat(true)
			end
		elseif kind == "stand" then
			toStand(false, startStand)
		elseif kind == "rest" then
			if sites.bed and flatDist(position, sites.bed) > 3 and flatDist(position, sites.bed) < HOME_RANGE then
				toStand(false, function()
					startWalk(sites.bed, WALK_SPEED, "bed", true)
				end)
			else
				lieAndRest()
			end
		else
			local s = sites[kind]
			if not s then
				sitAndEat(true)
				return
			end
			toStand(false, function()
				if flatDist(s.stand, position) < 1.5 then
					onArrive(kind)
				else
					startWalk(s.stand, WALK_SPEED, kind, true)
				end
			end)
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
		local chewing, champ, sniffAir = false, false, false
		local near = playersNear(position, 100)
		local closest = near[1]
		me.nearDist = closest and closest.dist or math.huge
		local p = sense(near, dt)

		-- touching it (anywhere along its body), it knows at once
		if closest and not closest.ragdolled then
			local rel = closest.root.Position - position
			local along = math.clamp(rel:Dot(facing), -RUMP, NOSE)
			if flatDist(closest.root.Position, position + facing * along) < 2.2 and math.abs(rel.Y) < 7 then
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
			if false then -- (its startFlee stands it up first itself)
			else
				me.relocFrom = nil
				me.afterFight = nil
				-- (its flee stops at once when the shooter is already far: it runs the whole way to its new home instead)
				toStand(true, function()
					startWalk(home, FLEE_SPEED, "relocate", true)
				end)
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
				if flatDist(aroot.Position, position) < 18 then
					local fighting = state == "threat" or state == "charge" or state == "swipe" or me.afterFight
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
		local engaged = state == "threat" or state == "charge" or state == "swipe" or state == "flee" or me.afterFight or (state == "trans" and (me.activity == "flee" or me.activity == "avoid"))

		-- ----- people -----
		me.watching = nil
		if p and not p.ragdolled and not engaged then
			local knows = p.aware >= 0.6
			local wasKnown = known[p.player]
			known[p.player] = knows or nil
			local from = p.fresh and p.root.Position or p.lastPos
			local scared = now < (me.fearUntil or 0)
			if knows then
				me.wary, me.waryQuiet = true, 0
			end
			if knows and not wasKnown and p.dist < 5.5 and posture ~= "stand" and p.fresh then
				-- stumbled on right beside it while it sits or lies: it rounds on them, or makes off
				if rng:NextNumber() < 0.6 then
					beginFight(p, false)
					startThreat(p)
				else
					startFlee(from, true)
				end
			elseif knows and not p.fresh then
				-- it knows they're about but has lost them: keeps an eye on where they were
				me.watching = from
				if posture == "stand" and (state == "stand" or (state == "walk" and action ~= "avoid")) then
					startAlert(from, "hear")
				end
			elseif knows and state ~= "trans" then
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
				if p.dist < zone or (p.approach > 6 and p.dist < zone * 1.6) then
					-- (pushed about by them again and again, right up close: it turns on them)
					if p.dist < 8 then
						me.pushCount = (me.pushCount or 0) + 1
						me.pushT = clock
					end
					if (me.pushCount or 0) >= 3 and p.dist < 7 then
						me.pushCount = 0
						beginFight(p, false)
						startThreat(p)
					else
						startFlee(from, true)
					end
				elseif (p.dist < LEAVE_RANGE and p.approach > 1) or (scared and p.dist < FEAR_ZONE) then
					if not (state == "walk" and action == "avoid") and not startLeave(from) then
						startFlee(from, true)
					end
				else
					-- far enough off and not coming: it keeps on, keeping an eye on them
					me.watching = from
					if posture == "stand" and (state == "stand" or (state == "walk" and action ~= "avoid")) then
						startAlert(from, p.how)
					end
				end
			elseif p.aware >= 0.15 then
				-- heard or smelled something: looks up / about
				me.watching = p.how == "smell" and (position - windDir() * 12) or from
				if state == "rest" then
					me.listen = 1.5
				elseif posture == "stand" and (state == "stand" or (state == "walk" and action ~= "avoid") or state == "drink" or state == "rub") then
					startAlert(me.watching, p.how)
				end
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

		-- night: to its bed
		if isNight() and ((state == "eat" and action == "eat") or state == "stand" or (state == "walk" and (action == "patch" or action == "go"))) and not (me.wary and me.nearDist < WARY_DIST) then
			begin("rest")
		end

		-- ============================================================================================
		-- states
		-- ============================================================================================
		if state == "trans" then
			-- sitting down / getting up / lying down / sitting up: the clips in turn, then what comes next
			speed = damp(speed, 0, 8, dt)
			if clipDone() then
				local s = trans.list[trans.i]
				posture = s[3]
				trans.i += 1
				local nxt = trans.list[trans.i]
				if nxt then
					playClip(nxt[1], nxt[2], 0.3, nxt[2] < 0 and clips[nxt[1]].length or 0)
				else
					local after = trans.after
					trans.after = nil
					if posture == "stand" then
						playClip("Idle", 1, 0.35)
					end
					after()
				end
			end
		elseif state == "eat" then
			-- sitting eating: bites, chews, reaches down for more now and then, shuffles on every so often
			speed = damp(speed, 0, 8, dt)
			boutLeft -= dt
			if action == "eat" then
				chewing = true
				if anim.name ~= "SitEat" then
					playClip("SitEat", 1, 0.4)
				end
				actionLeft -= dt
				me.shuffleT = (me.shuffleT or 30) - dt
				if boutLeft <= 0 then
					toStand(false, function()
						begin(nextActivity())
					end)
				elseif actionLeft <= 0 then
					action = "reach"
					playClip("SitReach", 1, 0.35, 0)
				elseif me.shuffleT <= 0 and boutLeft > 15 then
					-- gets up, shuffles a few steps on (head low, nosing), and sits down again
					toStand(false, function()
						local dir = rotateFlat(facing, rng:NextNumber(-1, 1))
						if flatDist(position, home) > HOME_RANGE then
							dir = (dir + flatOf(home - position) * 2).Unit
						end
						target = position + dir * rng:NextNumber(2.5, 5)
						setState("eat", "shuffle")
					end)
				end
			elseif action == "reach" then
				if clipDone() then
					action = "eat"
					actionLeft = rng:NextNumber(8, 20)
					playClip("SitEat", 1, 0.4, 0)
				end
			elseif action == "shuffle" then
				local arrived, blocked = moveToward(target, SHUFFLE_SPEED, dt, 1.2)
				lookWGoal = 0.6
				lookPitchGoal = -0.3
				lookYawGoal = 0
				if arrived or blocked or stateTime > 6 then
					me.shuffleT = rng:NextNumber(20, 45)
					sitAndEat(false)
				end
			end
		elseif state == "rest" then
			-- lying on its side: resting (ears flicking, the head turning at a sound) or asleep; at night till morning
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
				if boutLeft <= 0 then
					-- (often it sits up and eats right there when it wakes)
					if rng:NextNumber() < 0.5 then
						sitAndEat(true)
					else
						toStand(false, function()
							begin(nextActivity())
						end)
					end
				end
			end
		elseif state == "stand" then
			speed = damp(speed, 0, 6, dt)
			boutLeft -= dt
			if anim.name ~= "Idle2" then
				lookWGoal = 0.6
				lookYawGoal = math.noise(clock * 0.15, me.seed) * 0.6
				lookPitchGoal = 0.05
				sniffAir = math.noise(clock * 0.2, me.seed + 5) > 0.2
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
			local at = me.watching or me.alertAt
			if p and p.aware >= 0.15 and not p.ragdolled then
				actionLeft = math.max(actionLeft, 1.2)
				me.knowT = (me.knowT or 0) + dt
				if me.knowT > 8 and not (now < (me.fearUntil or 0) and p.dist < FEAR_ZONE) then
					-- they're keeping off: it carries on (and keeps an eye on them from there)
					me.knowT = 0
					-- (the new activity sets its own timers)
					actionLeft = 999
					begin(isNight() and "rest" or "eat")
				end
			else
				me.knowT = 0
			end
			sniffAir = action == "sniff" or math.sin(stateTime * 1.3) > 0.3
			if at then
				local rel = root.CFrame:VectorToObjectSpace(at - (position + Vector3.new(0, 3.5, 0)))
				lookWGoal = 1
				lookYawGoal = yawToward(rel, 0.8)
				lookPitchGoal = math.clamp(math.atan2(rel.Y, Vector3.new(rel.X, 0, rel.Z).Magnitude), -0.3, 0.4)
				if math.abs(signedAngle(facing, flatOf(at - position))) > 0.6 then
					facing = turnToward(facing, flatOf(at - position), 1 * dt)
				end
			end
			actionLeft -= dt
			if actionLeft <= 0 then
				if now < (me.fearUntil or 0) and p and p.dist < SAFE_MAX and p.aware >= 0.3 then
					actionLeft = rng:NextNumber(2, 4)
				else
					begin(rng:NextNumber() < 0.8 and "eat" or nextActivity())
				end
			end
		elseif state == "walk" then
			local spd = me.walkSpeed or WALK_SPEED
			if action == "avoid" and p and not p.ragdolled and p.aware >= 0.6 and p.fresh and (p.dist < 6 or (p.approach > 3 and p.dist < 11)) then
				-- they're following it right up: it runs
				startFlee(p.root.Position, true)
			else
				local goal = target
				local onRoute = false
				if me.useRoute then
					if route.pts then
						local wp = route.pts[route.i]
						while wp and route.i < #route.pts and flatDist(wp, position) < 2.6 do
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
				local arrived, blocked = false, false
				if goal then
					arrived, blocked = moveToward(goal, spd, dt, TURN_WALK, onRoute)
					if goal ~= target then
						arrived = flatDist(target, position) < 1.5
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
					-- head low as it ambles along
					lookWGoal = 0.5
					lookPitchGoal = -0.25
					lookYawGoal = math.noise(clock * 0.2, me.seed) * 0.3
				end
				if blocked and route.pts then
					me.routeBlocked = (me.routeBlocked or 0) + dt
					if me.routeBlocked > 2 then
						route.pts = nil
						me.useRoute = false
					end
				end
				if arrived or (blocked and stateTime > 8) or stateTime > 70 then
					onArrive(action)
				end
			end
		elseif state == "drink" then
			local s = sites.drink
			speed = damp(speed, 0, 6, dt)
			if action == "face" then
				facing = turnToward(facing, s.facing, 1.2 * dt)
				if math.abs(signedAngle(facing, s.facing)) < 0.12 or stateTime > 5 then
					action = "lap"
					stateTime = 0
					actionLeft = rng:NextNumber(5, 10)
				end
			else
				-- head down to the water, lapping
				chewing = true
				lookWGoal = 1
				lookYawGoal = 0
				lookPitchGoal = -0.75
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
				-- lines its side up along the trunk (stepping round), nudging in beside it
				local want = facing:Dot(s.tangent) >= 0 and s.tangent or -s.tangent
				facing = turnToward(facing, want, 1.3 * dt)
				local off = Vector3.new(s.stand.X - position.X, 0, s.stand.Z - position.Z)
				if off.Magnitude > 0.05 and off.Magnitude < 3 then
					position += off.Unit * math.min(off.Magnitude, 1 * dt)
				end
				if (math.abs(signedAngle(facing, want)) < 0.1 and off.Magnitude < 0.3) or stateTime > 6 then
					action = "rub"
					stateTime = 0
					actionLeft = rng:NextNumber(6, 12)
					me.rubSide = facing:Cross(Vector3.yAxis):Dot(-s.normal) >= 0 and 1 or -1
					playClip("Idle", 1, 0.4)
				end
			else
				-- leans into the bark and rubs its back and shoulder up and down it (leaving its scent)
				actionLeft -= dt
				if actionLeft <= 0 then
					me.rubbedAt = now
					begin(nextActivity())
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
				facing = turnToward(facing, flatOf(tp.Position - position), (d < 12 and 2.6 or 1.3) * dt)
				local rel = root.CFrame:VectorToObjectSpace(tp.Position - (position + Vector3.new(0, 3.5, 0)))
				lookWGoal = 1
				lookYawGoal = yawToward(rel, 0.6)
				lookPitchGoal = -0.2
				champ = true
				me.snortCool = (me.snortCool or 1) - dt
				if me.snortCool <= 0 then
					me.snortCool = rng:NextNumber(0.8, 1.8)
					me.snort = 1
					snd.play("huff")
				end
				me.stampCool = (me.stampCool or 1) - dt
				if me.stampCool <= 0 and (me.stampT or 9) >= 0.7 then
					me.stampCool = rng:NextNumber(1.2, 2.4)
					me.stampT = 0
					snd.later(0.36, "stamp")
				end
				local v = tp.AssemblyLinearVelocity
				local coming = Vector3.new(v.X, 0, v.Z):Dot(flatOf(position - tp.Position)) > 1.5
				local pressing = me.angry or d < 7 or (coming and d < 11)
				local squared = math.abs(signedAngle(facing, flatOf(tp.Position - position))) < 0.35
				if (me.landed or 0) >= (me.budget or 1) or (me.swipes or 0) >= (me.budget or 1) + 1 then
					endFight(tp.Position)
				elseif foe.character and foe.character:GetAttribute("Ragdolled") then
					-- they're down: stands its ground huffing; goes again once they're up (if it's still angry)
					stateTime = math.min(stateTime, 0.5)
				elseif not pressing and stateTime > 2.5 then
					-- they've backed off: it ambles off (and remembers them)
					me.fearUntil = now + FEAR_TIME
					foe = nil
					me.angry = false
					if not startLeave(tp.Position) then
						startFlee(tp.Position, false)
					end
				elseif stateTime > (me.angry and 0.6 or 1.4) and pressing and squared then
					if flatDist(position + facing * NOSE, tp.Position) < 2.6 then
						startSwipe()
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
				local rel = root.CFrame:VectorToObjectSpace(tp.Position - (position + Vector3.new(0, 3.5, 0)))
				lookWGoal = 1
				lookYawGoal = yawToward(rel, 0.5)
				lookPitchGoal = -0.15
				local d = flatDist(position, tp.Position)
				if flatDist(position + facing * NOSE, tp.Position) < 2.3 + speed * 0.08 then
					startSwipe()
				elseif stateTime > CHARGE_GIVE_UP or d > 25 or (blocked and stateTime > 1.2) then
					-- (a charge that couldn't get to them counts too - it charged for ever at someone it couldn't reach, 2026-11-29)
					me.swipes = (me.swipes or 0) + 1
					if me.angry and d < 15 and (me.swipes or 0) < (me.budget or 1) + 1 then
						setState("threat", "huff")
						stateTime = 0.4
					else
						endFight(tp.Position)
					end
				end
			end
		elseif state == "swipe" then
			-- the rear and swipe: it keeps pace with them through the wind-up, so a walking target doesn't just step away
			local tp = foe and foe.root
			local at = anim.t
			if tp and tp.Parent and at < ATK_HIT1 then
				facing = turnToward(facing, flatOf(tp.Position - position), 2.5 * dt)
				local v = tp.AssemblyLinearVelocity
				local gap = flatDist(position + facing * NOSE, tp.Position) - 1.8
				local goal = math.clamp(Vector3.new(v.X, 0, v.Z):Dot(facing) + gap * 2.5, 0, CHARGE_SPEED)
				speed = damp(speed, goal, 8, dt)
			else
				speed = damp(speed, 0, 5, dt)
			end
			if speed > 0.05 and not moveFlat(facing, speed * dt) then
				speed = 0
			end
			if tp and tp.Parent and not hitSent and at >= ATK_HIT0 and at <= ATK_HIT1 then
				local reach = math.huge
				for _, name in ipairs({ "Wrist_R", "Toes_R", "Wrist_L", "Head_M" }) do
					local b = allBones[name]
					if b then
						reach = math.min(reach, closestPartDistance(b.TransformedWorldCFrame.Position, foe.character))
					end
				end
				if reach < SWIPE_REACH then
					sendSwipe(foe)
				end
			end
			if at >= clips.Attack.length - 0.03 then
				me.swipes = (me.swipes or 0) + 1
				afterSwipe()
			end
		elseif state == "flee" then
			-- runs until they're SAFE studs away: along its route (or straight away while the route is worked out)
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
					action = "run"
				end
			end
			local far = flatDist(threatPos, position)
			if action == "stop" then
				-- pulling up: gallop, walk, stand
				speed = damp(speed, 0, 2.2, dt)
				if speed < 1.2 or blocked then
					startAlert(threatPos, "hear")
					actionLeft = rng:NextNumber(4, 8)
				end
			elseif far >= (me.safeDist or SAFE_MIN) and stateTime > 1.5 then
				me.fearUntil = now + FEAR_TIME
				flight.path = nil
				action = "stop"
			elseif not flight.path and (arrived or (blocked and stateTime > 0.8) or stateTime > 12) then
				local g = escapeGoal(threatPos, FLEE_DIST)
				if g and flatDist(g, position) > 5 then
					fleeGoal = g
					stateTime = math.min(stateTime, 2)
					planFlight(threatPos)
				elseif p and p.dist < 6 and not p.ragdolled then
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
			local tryingToMove = state == "walk" or state == "flee" or state == "charge" or (state == "eat" and action == "shuffle")
			me.progT = (me.progT or 0) + dt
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
					if state == "eat" then
						sitAndEat(false)
					elseif state == "charge" then
						me.swipes = (me.swipes or 0) + 1
						setState("threat", "huff")
						stateTime = 0.5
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

		-- tired: the need to rest
		if state == "rest" then
			me.restNeed = math.max(0, me.restNeed - dt / 150)
		else
			me.restNeed = math.min(1.2, me.restNeed + dt / 350)
		end

		-- keeps away from other pandas
		if posture == "stand" and state ~= "swipe" and state ~= "rub" then
			for _, o in ipairs(herd) do
				if o ~= me and o.model.Parent then
					local off = Vector3.new(position.X - o.pos.X, 0, position.Z - o.pos.Z)
					if off.Magnitude < SPACING and math.abs(o.pos.Y - position.Y) < 5 then
						local away = off.Magnitude > 0.05 and off.Unit or rotateFlat(Vector3.xAxis, rng:NextNumber(0, 6.28))
						moveFlat(away, math.min(SPACING - off.Magnitude, 1.5 * dt))
					end
				end
			end
		end

		-- ground under it, and the body tipped to the slope (front and hind paws) - less of it sitting / lying
		do
			local g = groundAt(position.X, position.Z, position.Y)
			if g and math.abs(position.Y - g) < 4 then
				position = Vector3.new(position.X, damp(position.Y, g, 12, dt), position.Z)
			end
			local f = position + facing * 2.8
			local b = position - facing * 2.8
			local gf = groundAt(f.X, f.Z, position.Y) or position.Y
			local gb = groundAt(b.X, b.Z, position.Y) or position.Y
			local right = facing:Cross(Vector3.yAxis)
			local l = position - right * 1
			local r = position + right * 1
			local gl = groundAt(l.X, l.Z, position.Y) or position.Y
			local gr = groundAt(r.X, r.Z, position.Y) or position.Y
			local k = posture == "stand" and 1 or 0.5
			local pitch = math.clamp(math.atan2(gf - gb, 5.6), -0.3, 0.3) * k
			local roll = math.clamp(math.atan2(gr - gl, 2), -0.2, 0.2) * 0.6 * k
			local up = CFrame.fromAxisAngle(right, pitch) * CFrame.fromAxisAngle(facing, -roll)
			groundUp = groundUp:Lerp(up:VectorToWorldSpace(Vector3.yAxis), math.min(1, dt * 4)).Unit
		end

		-- the walk/run clip runs with how fast it really goes (no sliding paws)
		local moved = Vector3.new(position.X - lastFootPos.X, 0, position.Z - lastFootPos.Z)
		lastFootPos = position
		gaitVel = damp(gaitVel, moved.Magnitude / math.max(dt, 1e-3), 10, dt)
		if state == "charge" or (state == "flee" and action ~= "stop") then
			if anim.name == "IdleToRun" and not clipDone() then
				-- (the burst start plays out)
			elseif anim.name ~= "Run" then
				playClip("Run", 1, anim.name == "IdleToRun" and 0.1 or 0.25)
			end
			if anim.name == "Run" then
				anim.speed = math.clamp(math.max(gaitVel, 6) / RUN_GROUND, 0.6, RUN_MAX)
			end
		elseif posture == "stand" and state ~= "swipe" and state ~= "trans" then
			local moving = state == "walk" or (state == "eat" and action == "shuffle") or gaitVel > 1 or anim.name == "Walk" or anim.name == "Run"
			if moving then
				local running = anim.name == "Run"
				local walking = anim.name == "Walk"
				if gaitVel > (running and WALK_GROUND * 1.6 or WALK_GROUND * WALK_MAX) then
					if anim.name ~= "Run" then
						playClip("Run", 1, 0.3)
					end
					anim.speed = math.clamp(gaitVel / RUN_GROUND, 0.45, RUN_MAX)
				elseif gaitVel > (walking and 0.15 or 0.4) or (state == "eat" and action == "shuffle") then
					if anim.name ~= "Walk" then
						playClip("Walk", 1, 0.4)
					end
					anim.speed = math.clamp(gaitVel / WALK_GROUND, 0.3, WALK_MAX)
				elseif anim.name == "Walk" or anim.name == "Run" then
					playClip("Idle", state == "threat" and 1.4 or 1, 0.4)
				end
			end
			if state == "threat" and anim.name == "Idle" then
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
		-- leaning on the trunk and rubbing up and down it
		me.rubK = math.clamp((me.rubK or 0) + ((state == "rub" and action == "rub") and 1.2 or -2) * dt, 0, 1)
		local rubW = smooth(me.rubK)
		local roll = rubW * 0.1 * (me.rubSide or 1)
		local scrub = rubW * math.sin(clock * 3.2) * 0.35
		local bob = rubW * math.abs(math.sin(clock * 3.2)) * 0.25
		local inward = rubW * 0.12 * (me.rubSide or 1)
		renderPos = renderPos:Lerp(position, 1 - math.exp(-18 * dt))
		renderRot = renderRot:Lerp(frame.Rotation, 1 - math.exp(-8 * dt))
		local rootCF = (CFrame.new(renderPos) * renderRot * CFrame.new(inward, bob, -scrub) * CFrame.Angles(0, 0, -roll)) + Vector3.yAxis * GroundContact.offset(model)
		local cfs = table.create(#parts)
		for i, part in ipairs(parts) do
			cfs[i] = rootCF * offsets[i]
		end
		workspace:BulkMoveTo(parts, cfs, Enum.BulkMoveMode.FireCFrameChanged)
		local solidNow = posture == "stand" and state ~= "charge" and state ~= "swipe" and state ~= "trans"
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
			-- turning on the spot (standing): the legs step with what you see
			local shown = flatOf(renderRot.LookVector)
			local turn = legLayer.lastFacing and math.abs(signedAngle(legLayer.lastFacing, shown)) / math.max(dt, 1e-3) or 0
			legLayer.lastFacing = shown
			local standing = posture == "stand" and not (anim.name == "Walk" or anim.name == "Run" or anim.name == "IdleToRun" or state == "swipe" or state == "trans")
			local stepping = standing and turn > 0.15
			legLayer.k = math.clamp(legLayer.k + (stepping and 4 or -2.5) * dt, 0, 1)
			legLayer.w = smooth(legLayer.k)
			if legLayer.w > 0.01 then
				legLayer.t += animDt * math.clamp(turn * 1.5, 0.45, 1.3)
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
		-- (turns about a world-space axis - right for any posture: standing, sitting upright, lying on its side)
		local function rotW(name, worldAxis, angle)
			local b = allBones[name]
			if b and math.abs(angle) > 1e-4 then
				add(name, CFrame.fromAxisAngle(b.TransformedWorldCFrame:VectorToObjectSpace(worldAxis), angle))
			end
		end
		-- stamping a forepaw (the threat): the paw lifted, then brought down hard
		if (me.stampT or 9) < 0.7 then
			me.stampT += dt
			local t = me.stampT
			local lift
			if t < 0.3 then
				lift = smooth(t / 0.3)
			elseif t < 0.42 then
				lift = 1 - smooth((t - 0.3) / 0.12)
			else
				lift = 0
			end
			rot("Shoulder_R", "side", 0.25 * lift)
			rot("Elbow_R", "side", -0.55 * lift)
			rot("Wrist_R", "side", 0.35 * lift)
		end
		-- the head: watching someone (while it eats or rests too), looking about, sniffing the air, the huff
		if me.watching and posture ~= "stand" and lookWGoal < 0.8 then
			local rel = root.CFrame:VectorToObjectSpace(me.watching - (position + Vector3.new(0, 4, 0)))
			lookWGoal = posture == "lie" and 0.5 or 0.8
			lookYawGoal = yawToward(rel, 0.9)
			lookPitchGoal = math.clamp(math.atan2(rel.Y, Vector3.new(rel.X, 0, rel.Z).Magnitude), -0.2, 0.3)
		end
		lookW += math.clamp(lookWGoal - lookW, -1.6 * dt, 1.6 * dt)
		lookYaw += math.clamp(damp(lookYaw, lookYawGoal, 3, dt) - lookYaw, -1.6 * dt, 1.6 * dt)
		lookPitch += math.clamp(damp(lookPitch, lookPitchGoal, 3, dt) - lookPitch, -1.2 * dt, 1.2 * dt)
		local yaw, pitch = lookYaw * lookW, lookPitch * lookW
		local jawOpen = 0
		me.sniffK = math.clamp((me.sniffK or 0) + (sniffAir and 1.5 or -1.5) * dt, 0, 1)
		local sniffW = smooth(me.sniffK)
		pitch += sniffW * 0.2 + math.sin(clock * 8) * 0.03 * sniffW
		if (me.snort or 0) > 0 then
			me.snort = math.max(0, me.snort - dt * 2.5)
			local s = math.sin((1 - me.snort) * math.pi)
			pitch -= s * 0.12
			jawOpen += s * 0.1
		end
		yaw += -0.25 * rubW * (me.rubSide or 1)
		pitch += math.sin(clock * 1.6) * 0.1 * rubW
		local right = renderRot.RightVector
		rotW("Neck_M", Vector3.yAxis, yaw * 0.55)
		rotW("Head_M", Vector3.yAxis, yaw * 0.35)
		rotW("Neck_M", right, pitch * 0.55)
		rotW("Head_M", right, pitch * 0.4)
		-- the jaw: chewing (a slow grinding chew, stalks need it), champing when it's angry, open for a huff
		if chewing then
			chew = (chew + dt * 1.5) % 1
		end
		local jaw = (chewing and (math.max(0, math.sin(chew * math.pi * 2)) * 0.09) or 0) + jawOpen
		if champ then
			jaw += (0.5 + 0.5 * math.sin(clock * 18)) * 0.12
		end
		rot("Jaw_M", "side", -jaw)
		-- ears: flicking now and then; laid back when it's angry or running
		local upset = state == "flee" or state == "threat" or state == "charge" or state == "swipe"
		me.earK = damp(me.earK or 0, upset and 1 or 0, 5, dt)
		for side, sign in pairs({ L = -1, R = 1 }) do
			if earFlick[side] <= 0 and rng:NextNumber() < dt * ((state == "rest" and action == "sleep") and 0.04 or 0.2) then
				earFlick[side] = 1
			end
			earFlick[side] = math.max(0, earFlick[side] - dt * 3)
			local e = math.sin(earFlick[side] * math.pi) * 0.3
			rot("joint1_" .. side, "fwd", e * sign)
			rot("joint1_" .. side, "side", 0.4 * me.earK)
		end
		-- breathing slow and deep while it lies resting / asleep
		if state == "rest" then
			local br = math.sin(clock * (action == "sleep" and 1.4 or 1.9)) * 0.025
			rot("Spine2_M", "side", br)
			rot("Chest_M", "side", -br)
		end
		for name, bone in pairs(allBones) do
			bone.Transform = pose[name] or CFrame.new()
		end

		snd.update(champ)
		local doing = state .. ":" .. action .. ":" .. posture
		if me.doing ~= doing then
			me.doing = doing
			model:SetAttribute("Doing", doing)
		end
	end

	-- it starts sitting down to eat where it was put
	sitAndEat(true)
	boutLeft = rng:NextNumber(20, 80)
	return update, root, function()
		local i = table.find(herd, me)
		if i then
			table.remove(herd, i)
		end
	end
end

-- ============================================================================================
-- every panda from one loop: every frame within LOD_NEAR studs of the camera, every 2nd frame within LOD_MID, every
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
		local ok, update, root, stop = pcall(startPanda, m)
		if not ok then
			warn("PandaBrain: " .. m:GetFullName() .. ": " .. tostring(update))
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

local function stopPanda(m)
	local c = running[m]
	running[m] = nil
	if c and c.stop then
		c.stop()
	end
end

for _, m in ipairs(CollectionService:GetTagged("Panda")) do
	tryStart(m)
end
CollectionService:GetInstanceAddedSignal("Panda"):Connect(tryStart)
CollectionService:GetInstanceRemovedSignal("Panda"):Connect(stopPanda)
-- (UPDATE 140: this screen takes the pandas over - each starts again from where it is now, AnimalSync)
AnimalSync.onGain("Panda", function()
	for m in pairs(running) do
		stopPanda(m)
		AnimalSync.cleanLocal(m)
	end
	for _, m in ipairs(CollectionService:GetTagged("Panda")) do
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
		for _, m in ipairs(CollectionService:GetTagged("Panda")) do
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
	local syncOwned = AnimalSync.owns("Panda")
	for m, c in pairs(running) do
		if c.update then
			if not m.Parent or not c.root.Parent then
				stopPanda(m)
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
						warn("PandaBrain: " .. m:GetFullName() .. ": " .. tostring(err))
						stopPanda(m)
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
