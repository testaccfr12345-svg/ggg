-- BearBrain: ONE client script that runs every brown bear in the game (CollectionService tag "Bear").
-- Put it in StarterPlayer > StarterPlayerScripts as a LocalScript. Each bear model (SKM_Bear_Animations) needs its
-- BearClips folder (baked clips); the server side is BearServer (swipes, bites, mauling, the Hit event for weapons).
--
-- How a brown bear lives here (from brown / grizzly bear research and footage, and the user's design):
--  * where it was put is its house: its day bed, where it rests and sleeps. Round it is its territory, a TERRITORY x
--    TERRITORY square (50 x 50; model attribute "Territory" = another size), which it patrols: slow rounds out along the
--    edges, stopping to sniff, to graze (head down cropping the grass, a slow step now and then), to stand up on its
--    hind legs and look round, and to rub its back up and down a tree (scent marking). It rests on its belly at the
--    house by day and sleeps on its side there all night (Lighting.ClockTime 20:00-5:30).
--  * senses: eyes like the tiger's - someone out in the open with nothing in the way it can make out ~80 studs off
--    (behind trees, bushes, leaves far less) - good ears, and a superb nose by the wind (downwind ~90).
--    Something it can't make out: it stands up on its hind legs to look and sniff.
--  * it protects its territory: someone inside it gets a warning - it faces them, huffs, pops its jaws and slaps the
--    ground with its forepaws - then it charges. Some charges are bluffs (head up, it stops short, huffs, goes again);
--    the real one comes head down, ears back, flat out - far faster than a running player - and ends in a swipe that
--    knocks them down; then it mauls them where they lie (bites), and leaves them only when they lie still... or not.
--    Anyone right next to it, even outside the territory, gets the same; leave the territory and it stops at the edge
--    and watches you go.
--  * crouch and freeze when it charges (WalkSpeed 9 or less, standing still): it's a coin toss - half the time it pulls
--    up, comes and sniffs you, huffs and walks off (and leaves you be while you keep still); the other half it attacks
--    anyway.
--  * hit it (weapons fire model.Hit on the server): it goes for you, again and again, and chases further.
--  * crouching makes you harder to see and hear (not to smell); come from downwind.
-- (keeps its drawn body on the ground once it keeps still: asleep, lying, sitting, standing - AnimalGroundContact)
local GroundContact = require(game:GetService("ReplicatedStorage"):WaitForChild("AnimalGroundContact"))
-- (keeps out of every other animal's body, of any kind - AnimalSpace, 2026-11-29)
local Space = require(game:GetService("ReplicatedStorage"):WaitForChild("AnimalSpace"))
-- (shot from far away: it (and its group) runs off and settles somewhere new - AnimalRelocate)
local Relocate = require(game:GetService("ReplicatedStorage"):WaitForChild("AnimalRelocate"))
-- (the zombies and cavemen: treated like a person walking / running, never crouching or down - NpcThreats, 2026-12-03;
-- in the lists they come with player = their model, so they key every table like a player; strikes go through
-- NpcThreats.hit)
local NpcThreats = require(game:GetService("ReplicatedStorage"):WaitForChild("NpcThreats"))
local RunService = game:GetService("RunService")
-- (UPDATE 140, 2026-12-06: one screen runs each species, the others show it - ReplicatedStorage.AnimalSync. What this
-- script makes on an animal is tagged (`Instance`), so a restart can clear it)
local AnimalSync = require(game:GetService("ReplicatedStorage"):WaitForChild("AnimalSync"))
local Instance = AnimalSync.instances
local Players = game:GetService("Players")
local CollectionService = game:GetService("CollectionService")
local Lighting = game:GetService("Lighting")
local PathfindingService = game:GetService("PathfindingService")

-- speeds (studs/s): a heavy rolling walk; the charge is faster than a sprinting player (24), and after someone who
-- hit it or ran from it, it goes flat out (CHASE_SPEED)
local WALK_SPEED = 3.6
local BRISK_SPEED = 6
local GRAZE_STEP = 1
local BLUFF_SPEED = 24
local CHARGE_SPEED = 30
local CHASE_SPEED = 38
-- ground covered per second by each clip at its normal rate (measured on the planted paws), so they don't slide
local WALK_GROUND = 3.2
local RUN_GROUND = 23
-- the clips' fastest rates
local WALK_MAX = 2.1
local RUN_MAX = 1.7
-- turning (radians per second)
local TURN_WALK = 1.5
local TURN_RUN = 4
-- close in (CLOSE_RANGE studs) it pivots round on the spot to face them this fast: no wide arcs to dodge round
local TURN_CLOSE = 7
local CLOSE_RANGE = 11
-- other bears: they keep apart
local SPACING = 12
-- its territory: a TERRITORY x TERRITORY square round its house (the spawn point); it chases intruders out to
-- CHASE_PAST studs beyond the edge (RUN_PAST if they ran from it, ANGRY_PAST once it's been hit), and anyone within
-- PERSONAL studs of it counts too
local TERRITORY = 50
local CHASE_PAST = 8
local RUN_PAST = 20
local ANGRY_PAST = 60
local PERSONAL = 9
-- its senses (studs): eyes - SEE_RANGE in the open with nothing in the way (like the tiger), less for someone keeping
-- still / crouching / right behind it / at night, further up on its hind legs; partly hidden, they must be much closer -
-- then ears and nose
local SEE_RANGE = 80
local SEE_STILL = 0.9
local SEE_CROUCH = 0.5
local SEE_BEHIND = 0.5
local HEAR_RUN, HEAR_WALK, HEAR_CROUCH = 35, 16, 5
local HEAR_KNOW = 6
local SMELL_DOWN, SMELL_SIDE, SMELL_UP = 90, 28, 8
-- a player at or below this WalkSpeed is crouching (the game's crouch is 8)
local CROUCH_SPEED = 9
-- the warning before a charge (huffing, jaw-popping, slapping the ground): this long; someone closer than RUSH_CLOSE
-- gets charged at once
local WARN_TIME = 2.2
local RUSH_CLOSE = 10
-- the first charge is a bluff this often (it stops BLUFF_STOP studs short); later ones are real
local BLUFF_CHANCE = 0.45
-- crouching and keeping still while it charges: the chance it lets you be (FORGET_TIME s, while you keep still)
local FORGET_CHANCE = 0.5
local FORGET_TIME = 45
-- the attack: a swipe that knocks them down (the paw within SWIPE_REACH of their body), then bites into them where
-- they lie (MAUL_BITES of them, each within BITE_REACH)
local SWIPE_REACH = 1.8
local BITE_REACH = 1.6
local MAUL_BITES = 3
-- one bite of the mauling (up, down into them, a shake) takes this long
local MAUL_CYCLE = 0.95
-- the Swipe clip: the paw comes down through them between SWIPE_HIT0 and SWIPE_HIT1; the Bite clip's jaws between
-- BITE_HIT0 and BITE_HIT1
local SWIPE_HIT0, SWIPE_HIT1 = 0.66, 1.1
local BITE_HIT0, BITE_HIT1 = 0.4, 0.8
-- the body: the muzzle and rump this far from its middle
local NOSE = 5.2
local RUMP = 4.4
local rng = Random.new()
local localPlayer = Players.LocalPlayer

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
-- shared between all bears
-- ============================================================================================
-- baked clips turned into CFrames once
local clipCache = {}
-- every running bear: { model, pos, facing, state, ... }
local herd = {}
-- the bears' own clock (seconds the brain has run)
local now = 0

-- ============================================================================================
-- SOUNDS (2026-11-20, made with ElevenLabs - files in "Sounds/Bear"; ids are the uploaded Roblox audio,
-- "rbxassetid://0" = not uploaded yet: skipped). start / stop = the part of the file that is the sound (measured),
-- vol = loudness (vol * 0.5 is used, Roblox caps at 10). The warning's own beats carry the sounds: each huff, the jaw
-- popping, the forepaws slamming the ground; the roar on a real charge and a strike; the paw / jaws on the impact.
-- ============================================================================================
local BEAR_SOUNDS = {
	roar = { { id = "rbxassetid://84022265327428", start = 0.06, stop = 1.36, vol = 3 }, { id = "rbxassetid://123061665290438", start = 0.03, stop = 1.32, vol = 2.8 }, { id = "rbxassetid://97834793138984", start = 0.06, stop = 1.4, vol = 2.6 } },
	growl = { { id = "rbxassetid://119581105932504", start = 0.06, stop = 1.9, vol = 1.6 }, { id = "rbxassetid://92830970571417", start = 0.1, stop = 1.9, vol = 1.7 }, { id = "rbxassetid://127601887849300", start = 0.1, stop = 1.88, vol = 1.7 } },
	huff = { { id = "rbxassetid://88858758609902", start = 0.02, stop = 0.32, vol = 1.5 }, { id = "rbxassetid://96178402655286", start = 0, stop = 0.28, vol = 1.5 } },
	pop = { { id = "rbxassetid://122422756161299", start = 0, stop = 1.33, vol = 1.8 }, { id = "rbxassetid://117041271565163", start = 0, stop = 1.42, vol = 1.9 } },
	slap = { { id = "rbxassetid://126323638499964", start = 2.3, stop = 2.5, vol = 1.3 }, { id = "rbxassetid://115541069366643", start = 1.03, stop = 1.25, vol = 1.3 }, { id = "rbxassetid://104191700065570", start = 0.2, stop = 0.42, vol = 1.3 } },
	hurt = { { id = "rbxassetid://100724115421242", start = 0, stop = 0.86, vol = 1.2 }, { id = "rbxassetid://110301954930365", start = 0, stop = 0.62, vol = 1 } },
	strike = { { id = "rbxassetid://85588280826456", start = 0.05, stop = 0.3, vol = 1 }, { id = "rbxassetid://136833869508671", start = 0.18, stop = 0.48, vol = 1 } },
	sniff = { { id = "rbxassetid://90542389892360", start = 0.2, stop = 1.3, vol = 5 }, { id = "rbxassetid://71326565851610", start = 0.14, stop = 1.34, vol = 2.6 } },
}
-- how far each carries (studs)
local BEAR_SOUND_RANGE = { roar = 300, growl = 60, huff = 70, pop = 45, slap = 50, hurt = 120, strike = 45, sniff = 25 }
-- the voice: one call at a time (hurt > roar > growl > huff > sniff); the jaw pops, slaps and strikes go alongside
local BEAR_VOICE = { hurt = 5, roar = 4, growl = 3, huff = 2, sniff = 1 }
-- camera shake when a swipe or a bite lands on this player (one for all bears)
local shakeTrauma = 0
if localPlayer and RunService.BindToRenderStep then
	RunService:BindToRenderStep("BearHitShake", Enum.RenderPriority.Camera.Value + 1, function(dt)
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

-- the bears' models and the players' characters, for rays (refreshed every second)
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
	for _, e in ipairs(NpcThreats.near(pos, range)) do
		local v = e.root.AssemblyLinearVelocity
		local flatV = Vector3.new(v.X, 0, v.Z)
		e.player, e.speed, e.crouch, e.ragdolled = e.model, flatV.Magnitude, false, false
		e.approach = e.dist > 0.1 and flatV:Dot(flatOf(pos - e.root.Position)) or 0
		table.insert(list, e)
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
-- one bear: everything below runs once per bear model; it returns the bear's per-frame update
-- ============================================================================================
local function startBear(model)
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
	local folder = model:WaitForChild("BearClips", 10)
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
	-- each bone's axes (side = the bear's right, up, fwd = toward its tail) in that bone's own space
	local rig = {}
	for name, bone in pairs(allBones) do
		local rest = root.CFrame:ToObjectSpace(bone.WorldCFrame)
		rig[name] = {
			side = rest:VectorToObjectSpace(Vector3.xAxis),
			up = rest:VectorToObjectSpace(Vector3.yAxis),
			fwd = rest:VectorToObjectSpace(Vector3.zAxis),
		}
	end

	-- clips (shared between bears)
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
	if not (clips.Idle and clips.Walk and clips.Run and clips.Bite and clips.Swipe and clips.Rear and clips.RearHold and clips.LieDown and clips.Lie and clips.RollSide and clips.Side and clips.Graze and clips.Rub) then
		warn("BearBrain: " .. model:GetFullName() .. " is missing clips in BearClips")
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

	-- this bear in the shared list
	local me = { model = model, pos = position, facing = facing, state = "stand", root = root, ignore = setmetatable({}, { __mode = "k" }), seen = setmetatable({}, { __mode = "k" }), restNeed = rng:NextNumber(0, 0.4), seed = rng:NextNumber(1, 99), sensedAt = setmetatable({}, { __mode = "k" }), sensedPos = setmetatable({}, { __mode = "k" }) }
	table.insert(herd, me)

	-- ============================================================================================
	-- getting about: steps over the ground; it wades in up to its chest, but won't go up walls or off drops
	-- ============================================================================================
	local function tryStep(dir, dist)
		dryParams.FilterDescendantsInstances = rayIgnore
		-- something in front of its chest (a knee-high step it just steps up; chest-high is a wall)
		local wall = workspace:Raycast(position + Vector3.new(0, 2.5, 0), dir * (dist + NOSE + 0.1), dryParams)
		if wall and wall.Normal.Y < 0.45 then
			return false, wall.Normal
		end
		-- (and its whole body: nothing steep against its flanks either - a trunk, a rock)
		local mid = position + dir * 0.4 + Vector3.new(0, 2.6, 0)
		local sweep = workspace:Blockcast(CFrame.lookAt(mid, mid + dir), Vector3.new(3.2, 3, 8.6), dir * (dist + 0.1), dryParams)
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
		-- (where its snout is, no deeper than its chest either)
		if waterDepth(nextP.X, nextP.Z, position.Y, g) > 2 or waterDepth(ahead.X, ahead.Z, position.Y, ga) > 2.4 then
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
		-- another bear right in front: slows down (over a step or two, no sudden stop)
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
	-- its places, found once round where it was put (spread over a few frames): its house is where it was put; and a
	-- tree trunk in its territory it can stand with its back to and rub on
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
		sites.bed = home
		-- a trunk to rub on: bark in its territory it can stand with its back to (on flat dry ground, room for its body)
		local op = OverlapParams.new()
		op.FilterType = Enum.RaycastFilterType.Exclude
		op.FilterDescendantsInstances = ignore
		local cands = {}
		for _, part in ipairs(workspace:GetPartBoundsInRadius(home, TERRITORY * 0.6, op)) do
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
							-- (standing up, its back comes 5.1 studs back from where its middle stands)
							local stand = Vector3.new(hit.Position.X, 0, hit.Position.Z) + n * 5.1
							local gs = dryFlat(stand.X, stand.Z)
							if gs and math.abs(gs.Y - g) < 1.2 then
								local tangent = n:Cross(Vector3.yAxis)
								-- (room for its body out from the trunk, and both sides of it)
								local room = true
								for _, v in ipairs({ tangent * 2.6, -tangent * 2.6, n * 6 }) do
									if workspace:Raycast(gs + Vector3.new(0, 1.4, 0), v, surveyDry) then
										room = false
									end
								end
								local dist = flatDist(gs, home)
								if room and dist < rd then
									rub, rd = { stand = gs, tangent = tangent, normal = n, facing = n, trunk = part }, dist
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
	-- if there's none)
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

	-- ============================================================================================
	-- state
	-- ============================================================================================
	local state = "stand"
	local stateTime = 0
	local action = "look"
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

	-- ---- sounds: a few ready Sound objects on the bear (loaded at the start, reused - they play on the exact frame)
	local snd = { pool = {}, voice = { untilT = 0 }, queue = {}, hitSeen = model:GetAttribute("AttackUntil"), popOn = false, maulPrev = 0 }
	do
		local preload = {}
		for kind, list in pairs(BEAR_SOUNDS) do
			snd.pool[kind] = {}
			local range = BEAR_SOUND_RANGE[kind] or 60
			for _, e in ipairs(list) do
				if e.id and e.id ~= "rbxassetid://0" then
					for _ = 1, (kind == "strike" or kind == "slap" or kind == "huff") and 2 or 1 do
						local att = Instance.new("Attachment")
						att.Name = "Sound_" .. kind
						att.Parent = root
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
		local where = at or (head and head.TransformedWorldCFrame.Position) or root.Position
		local cam = workspace.CurrentCamera
		if cam and (cam.CFrame.Position - where).Magnitude > (BEAR_SOUND_RANGE[kind] or 60) then
			return
		end
		local prio = BEAR_VOICE[kind]
		local v = snd.voice
		if prio and now < v.untilT + 0.15 then
			if v.snd and prio > (BEAR_VOICE[v.kind] or 0) then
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
		so.PlaybackSpeed = rng:NextNumber(0.95, 1.04)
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
	-- (the roar: not on every lunge - at most one every 5-8 s, a growl now and then in between)
	function snd.roar(volMul)
		if now >= (snd.nextRoar or 0) then
			snd.nextRoar = now + rng:NextNumber(5, 8)
			snd.play("roar", volMul)
		elseif rng:NextNumber() < 0.35 then
			snd.play("growl", 0.85)
		end
	end
	function snd.later(delay, kind, volMul)
		table.insert(snd.queue, { t = now + delay, kind = kind, vol = volMul })
	end
	-- once a frame: what's due; a cry when hit; the jaw popping in the warning; each maul bite's crunch
	function snd.update(dt, champ)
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
		-- (the jaw clacks: each burst of popping the jaw does in the warning)
		local popping = champ and math.sin(clock * 1.9 + me.seed) > 0.2
		if popping and not snd.popOn then
			snd.play("pop", 0.9)
		end
		snd.popOn = popping
		-- (mauling: the jaws come down into them each cycle)
		if state == "attack" and action == "maul" then
			local m = me.maulT or 0
			if m >= MAUL_CYCLE * 0.45 and snd.maulPrev < MAUL_CYCLE * 0.45 then
				snd.play("strike", 0.8)
				if rng:NextNumber() < 0.35 then
					snd.play("growl", 0.8)
				end
			end
			snd.maulPrev = m
		else
			snd.maulPrev = 0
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
	-- (on someone's trail - chasing, fighting: it knows where they are only while it can see them (head or body) or
	-- they're right on it; else where it last saw them - me.lostFor: how long ago. 2026-11-30, user: "they mustn't see
	-- me behind a wall / in my base")
	me.known = function(t)
		local tp = t.root.Position
		local who = t.root.Parent
		if now - (me.knownAt or -1e9) > 1 or me.knownWho ~= who then
			me.knownWho, me.knownSeen, me.knownPos = who, now, tp
		end
		me.knownAt = now
		local eye = allBones.Head_M and allBones.Head_M.TransformedWorldCFrame.Position or (position + Vector3.new(0, BODY_UP * 1.3, 0))
		local head = t.root.Parent and t.root.Parent:FindFirstChild("Head")
		if lineClear(eye, tp) or (head and lineClear(eye, head.Position)) then
			me.knownSeen, me.knownPos, me.lostFor = now, tp, 0
			return tp
		end
		me.lostFor = now - me.knownSeen
		return me.knownPos
	end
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
				H = 0 -- (a wall between: not heard at all - right against a wall on the other side it noticed you, 2026-11-30)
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

	-- players bump into its body (on its feet): a box round it, on this client only
	do
		local box = Instance.new("Part")
		box.Name = "BearCollider"
		box.Size = Vector3.new(3.4, 4.4, 9)
		box.Transparency = 1
		box.Anchored = true
		box.CanQuery = false
		box.CanTouch = false
		box.CastShadow = false
		box.CFrame = groundFrame * CFrame.new(0, 2.6, -0.4)
		box.Parent = model
		table.insert(parts, box)
		table.insert(offsets, CFrame.new(0, 2.6, -0.4))
		root.CanCollide = false
		solid = box
		me.boxSlot = #parts
	end
	-- (its shape in each pose, measured from the skeleton: size, centre - +Z is its back end)
	local BEAR_BOX = {
		stand = { Vector3.new(3.4, 4.4, 9), CFrame.new(0, 2.6, -0.4) },
		lie = { Vector3.new(3.6, 2.8, 8.4), CFrame.new(0, 1.4, -0.4) },
		side = { Vector3.new(4.6, 2.4, 8), CFrame.new(1.1, 1.1, -0.9) },
		rear = { Vector3.new(3.4, 9, 4), CFrame.new(0, 4.5, 1.6) },
	}
	-- the tip of its muzzle (in the jaw's space)
	local MUZZLE = Vector3.new(-1.236, -0.376, 0)

	-- ============================================================================================
	-- its posture: standing, up on its hind legs ("rear"), lying on its belly ("lie") or asleep on its side ("side").
	-- Going from one to another plays the clips in turn, then what comes next runs
	-- ============================================================================================
	local posture = "stand"
	local trans = { list = nil, i = 1, after = nil }
	local function runTrans(list, after, label, startT)
		setState("trans", label)
		trans.list, trans.i, trans.after = list, 1, after
		local s = list[1]
		playClip(s[1], s[2], 0.3, startT or (s[2] < 0 and clips[s[1]].length or 0))
	end
	local function toStand(fast, after)
		if state == "trans" and trans.list and trans.list[trans.i] then
			local s = trans.list[trans.i]
			if s[3] == "stand" then
				-- (already on its way up)
				trans.list, trans.i, trans.after = { s }, 1, after
				return
			elseif posture == "side" and s[3] == "lie" then
				-- (rolling back onto its belly: then up)
				trans.list, trans.i, trans.after = { s, { "LieDown", fast and -1.6 or -1, "stand" } }, 1, after
				return
			end
			-- (on its way down, or up onto its hind legs: back from where it's got to, then on up)
			local list = { { s[1], -s[2] * (fast and 2 or 1.2), posture } }
			if posture == "side" then
				table.insert(list, { "RollSide", fast and -2 or -1, "lie" })
			end
			if posture == "side" or posture == "lie" then
				table.insert(list, { "LieDown", fast and -1.6 or -1, "stand" })
			end
			runTrans(list, after, "up", anim.t)
			return
		end
		if posture == "stand" then
			after()
			return
		end
		local sp = fast and -2 or -1
		local list = {}
		if posture == "side" then
			table.insert(list, { "RollSide", sp, "lie" })
		end
		if posture == "side" or posture == "lie" then
			table.insert(list, { "LieDown", fast and -1.6 or -1, "stand" })
		else
			table.insert(list, { "Rear", fast and -1.8 or -1.1, "stand" })
		end
		runTrans(list, after, "up")
	end
	local function toRear(after)
		if posture == "rear" then
			after()
			return
		end
		toStand(true, function()
			runTrans({ { "Rear", 1, "rear" } }, function()
				playClip("RearHold", 1, 0.3)
				after()
			end, "rear")
		end)
	end
	local function toLie(after)
		if posture == "lie" then
			after()
			return
		end
		if posture == "side" then
			runTrans({ { "RollSide", -1, "lie" } }, after, "roll")
			return
		end
		toStand(false, function()
			runTrans({ { "LieDown", 1, "lie" } }, after, "liedown")
		end)
	end
	local function toSide(after)
		if posture == "side" then
			after()
			return
		end
		toLie(function()
			runTrans({ { "RollSide", 1, "side" } }, after, "roll")
		end)
	end

	-- ============================================================================================
	-- its territory: the square round its house
	-- ============================================================================================
	local half = (typeof(model:GetAttribute("Territory")) == "number" and model:GetAttribute("Territory") > 4 and model:GetAttribute("Territory") or TERRITORY) / 2
	local function inside(p, margin)
		margin = margin or 0
		return math.abs(p.X - home.X) <= half + margin and math.abs(p.Z - home.Z) <= half + margin
	end
	-- the patrol: round the territory, a point near the edge at a time (corners and middles of the sides, in turn)
	local round = {}
	-- (made again round a new home when it moves - 2026-11-29: it kept patrolling round the old one)
	local function buildRound()
		table.clear(round)
		for k = 0, 7 do
			local a = k * math.pi / 4
			local d = Vector3.new(math.cos(a), 0, math.sin(a))
			local m = math.max(math.abs(d.X), math.abs(d.Z))
			table.insert(round, home + d / m * (half - 4))
		end
	end
	buildRound()
	me.roundI = rng:NextInteger(1, #round)
	me.roundDir = rng:NextNumber() < 0.5 and 1 or -1

	-- ============================================================================================
	-- what it does
	-- ============================================================================================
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
	-- stops and looks round, sniffing the air (on its feet)
	local function startStand(t)
		toStand(false, function()
			setState("stand", "look")
			actionLeft = t or rng:NextNumber(4, 9)
			playClip("Idle", 1, 0.5, rng:NextNumber(0, 6))
		end)
	end
	-- up on its hind legs to see and smell what it is (it turns to it on all fours first)
	local function startLook(at)
		me.lookAt = at
		toStand(true, function()
			setState("look", "turn")
			playClip("Idle", 1, 0.4)
		end)
	end
	-- (short = a few mouthfuls on its round)
	local function startGraze(short)
		toStand(false, function()
			setState("graze", "crop")
			if not short then
				me.activity = "graze"
			end
			boutLeft = short and rng:NextNumber(8, 20) or rng:NextNumber(30, 80)
			actionLeft = rng:NextNumber(4, 9)
			playClip("Graze", 1, 0.7)
		end)
	end
	local function startRest()
		me.activity = "rest"
		toLie(function()
			-- (on its belly a while, chin down; at night soon over onto its side to sleep)
			setState("rest", "rest")
			boutLeft = rng:NextNumber(50, 140)
			actionLeft = isNight() and rng:NextNumber(4, 12) or rng:NextNumber(20, 50)
			playClip("Lie", 1, 0.5)
		end)
	end
	-- a fight with someone: the warning, the charges, the swipe and the mauling. angry = it was hit by them
	local function engage(p, angry)
		if not me.fight or me.fight.player ~= p.player then
			me.fight = { player = p.player, character = p.character, root = p.root, charges = 0, bites = 0, rolled = false, angry = false, t = 0 }
		end
		if angry then
			me.fight.angry = true
			me.ignore[p.player] = nil
		end
		me.fight.root = p.root
		me.fight.character = p.character
	end
	-- (squared up for the warning it stands still - the Idle clip's first frame - and the huffs, jaw pops and ground
	-- slaps go on top)
	local function startWarn()
		toStand(true, function()
			setState("warn", "huff")
			if rng:NextNumber() < 0.5 then
				snd.play("growl", 0.9)
			end
			me.activity = "fight"
			me.fight.warnT = 0
			me.snortCool = rng:NextNumber(0.1, 0.4)
			me.poundCool = rng:NextNumber(0.3, 0.9)
			playClip("Idle", 0, 0.45, 0)
		end)
	end
	local function startCharge(real)
		toStand(true, function()
			setState("charge", real and "real" or "bluff")
			if real then
				snd.roar()
			else
				snd.play("huff")
			end
			me.activity = "fight"
			me.fight.charges += 1
			me.bluffStop = rng:NextNumber(4, 7)
			playClip("Run", 1, 0.2)
		end)
	end
	local function startAttack(kind)
		hitSent = false
		setState("attack", kind)
		if kind == "maul" then
			-- (stood over them, head right down: the grazing stance)
			me.maulT = 0
			playClip("Graze", 1, 0.35)
		else
			playClip(kind == "swipe" and "Swipe" or "Bite", 1, 0.2, 0)
			if rng:NextNumber() < 0.5 then
				snd.roar(0.8)
			end
			snd.later(kind == "swipe" and 0.72 or 0.48, "strike")
		end
	end
	-- the fight's over: back to its rounds (with an eye on them)
	local function endFight()
		me.fight = nil
		me.activity = "patrol"
		setState("watch", "look")
		actionLeft = rng:NextNumber(3, 6)
		playClip("Idle", 1, 0.4)
	end
	-- it lets them be (the coin toss on a crouching, frozen person; or they lie still after the mauling)
	local function letGo(p)
		me.ignore[p.player] = now + FORGET_TIME
		me.fight = nil
		-- (it pulls up first, if it was coming at them)
		setState("sniff", speed > 3 and "halt" or "approach")
		snd.later(rng:NextNumber(0.6, 1.2), "sniff")
		me.sniffWho = p.player
		me.sniffRoot = p.root
	end
	-- the hit lands (only the player who was hit reports it)
	local function sendHit(kind)
		if hitSent then
			return
		end
		hitSent = true
		local f = me.fight
		-- (a zombie / caveman: just the damage BearServer gives a player for that strike - bite 45 / swipe 50 capped at 40)
		if f and NpcThreats.isNpc(f.character) then
			NpcThreats.hit(model, f.character, kind == "maul" and 18 or 40, position, kind ~= "maul" and 1.1 or nil)
			return
		end
		if f and f.player == localPlayer then
			shakeTrauma = math.min(1, shakeTrauma + (kind == "maul" and 0.5 or 0.9))
			if strikeRemote and strikeRemote:IsA("RemoteEvent") then
				-- (not through a wall / gate someone built - BuildCover, 2026-12-01)
				if require(game:GetService("ReplicatedStorage"):WaitForChild("BuildCover")).clear(position) then
					strikeRemote:FireServer(kind, facing)
				end
			end
		elseif f and f.player and f.player:IsA("Player") then
			-- (UPDATE 140: another player's - their own screen sends it, AnimalSync)
			if strikeRemote and strikeRemote:IsA("RemoteEvent") and require(game:GetService("ReplicatedStorage"):WaitForChild("BuildCover")).clear(position) then
				AnimalSync.strike(f.player, strikeRemote, kind, facing)
			end
		end
	end

	-- next thing to do: patrolling, grazing on the way, resting at its house, rubbing on a tree, standing to look
	local function nextActivity()
		if isNight() then
			return "rest"
		end
		local w = {
			patrol = 0.4,
			graze = 0.3,
			rest = now - (me.restedAt or -1e9) < 120 and 0 or (0.08 + me.restNeed * 0.45),
			rub = (sites.rub and now - (me.rubbedAt or -1e9) > 150) and 0.15 or 0,
			stand = 0.06,
		}
		local order = { "patrol", "graze", "rest", "rub", "stand" }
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
		return "patrol"
	end
	-- its round: a walk from one point to the next round the edge of its territory
	local function nextLeg()
		me.roundI = ((me.roundI - 1 + me.roundDir) % #round) + 1
		local goal = round[me.roundI]
		toStand(false, function()
			startWalk(goal, WALK_SPEED, "patrol", true)
		end)
	end
	-- after a stop: on round its territory if it's on its round, else the next thing
	local begin
	local function carryOn()
		if me.activity == "patrol" and (me.legs or 0) > 0 then
			nextLeg()
		else
			begin(nextActivity())
		end
	end
	local function onArrive(kind)
		if kind == "house" then
			startRest()
		elseif kind == "rub" and sites.rub and flatDist(position, sites.rub.stand) < 3.5 then
			setState("rub", "face")
			me.activity = "rub"
		elseif kind == "patrol" then
			-- at a point on its round: a sniff about, now and then up on its hind legs to look round or a few
			-- mouthfuls of grass; then on to the next
			me.legs = (me.legs or 1) - 1
			local r = rng:NextNumber()
			if sites.rub and flatDist(position, sites.rub.stand) < 16 and now - (me.rubbedAt or -1e9) > 150 and r < 0.35 then
				-- (its rubbing tree is by here: over to it)
				me.activity = "rub"
				startWalk(sites.rub.stand, WALK_SPEED, "rub", true)
			elseif r < 0.18 then
				startLook(position + facing * 20)
			elseif r < 0.36 then
				startGraze(true)
			else
				startStand(rng:NextNumber(1.5, 4))
			end
		else
			startStand()
		end
	end
	function begin(kind)
		if isNight() then
			kind = "rest"
		end
		if kind == "patrol" then
			-- (a round of its territory: three to six points)
			me.activity = "patrol"
			me.legs = rng:NextInteger(3, 6)
			nextLeg()
		elseif kind == "graze" then
			startGraze()
		elseif kind == "rest" then
			me.activity = "rest"
			if flatDist(position, home) > 3 then
				toStand(false, function()
					startWalk(home, WALK_SPEED, "house", true)
				end)
			else
				startRest()
			end
		elseif kind == "rub" and sites.rub then
			me.activity = "rub"
			toStand(false, function()
				startWalk(sites.rub.stand, WALK_SPEED, "rub", true)
			end)
		else
			startStand()
		end
	end

	-- slowing to a stop where it is going (from a run it takes a few strides)
	local function coast(dt)
		speed = damp(speed, 0, speed > 8 and 4 or 6, dt)
		if speed > 0.15 and not moveFlat(facing, speed * dt) then
			speed = 0
		end
	end

	-- where a point is against its body: how far in front of its middle, how far out to the side, how high
	local function bodyRel(pos)
		local rel = pos - position
		return rel:Dot(facing), math.abs(rel:Dot(facing:Cross(Vector3.yAxis))), rel.Y
	end
	-- in reach of its forepaws and jaws: in front of its shoulders, beside its head or just ahead of it
	local function inStrike(pos)
		local fwd, side, dy = bodyRel(pos)
		return fwd > 0.5 and fwd < NOSE + 1.8 and side < 3 and math.abs(dy) < 5
	end
	-- after someone: close in (CLOSE_RANGE) it pivots round to face them - up on its hind feet, no wide arcs - and only
	-- comes on as it squares up; further off, straight at them while the way is clear, else round by a route (asked for
	-- again as they move). Returns blocked
	local function chaseGo(goal, spd, dt)
		local d = flatDist(goal, position)
		if d < CLOSE_RANGE then
			local want = flatOf(goal - position)
			facing = turnToward(facing, want, TURN_CLOSE * dt)
			local off = math.abs(signedAngle(facing, want))
			local k = math.max(0, math.cos(math.min(off * 1.3, math.pi / 2)))
			speed = damp(speed, spd * k * math.clamp((d - 2) / 7, 0.25, 1), 9, dt)
			if speed > 0.05 and not moveFlat(facing, speed * dt) then
				speed = damp(speed, 0, 8, dt)
				return true
			end
			return false
		end
		if now > (me.lineAt or 0) or not me.lineGoal or flatDist(me.lineGoal, goal) > 3 then
			me.lineAt, me.lineGoal = now + 0.25, goal
			me.lineOk = pathClear(position, flatOf(goal - position), math.min(d - 1, 14))
		end
		if not me.lineOk then
			if (not route.goal or flatDist(route.goal, goal) > 8 or (not route.pts and not route.busy)) and now > (me.routeAskAt or 0) then
				me.routeAskAt = now + 0.6
				planRoute(goal)
			end
			if route.pts and route.goal and flatDist(route.goal, goal) < 8 then
				local wp = route.pts[route.i]
				while wp and route.i < #route.pts and flatDist(wp, position) < 3 do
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
		local chewing, champ, sniffAir = false, false, false
		local near = playersNear(position, 110)
		local closest = near[1]
		me.nearDist = closest and closest.dist or math.huge
		local p = sense(near, dt)

		-- touching it (anywhere along its body), it knows at once
		if closest and not closest.ragdolled then
			local rel = closest.root.Position - position
			local along = math.clamp(rel:Dot(facing), -RUMP, NOSE)
			if flatDist(closest.root.Position, position + facing * along) < 3 and math.abs(rel.Y) < 9 then
				aware[closest.player] = 1.5
				closest.aware, closest.how, closest.fresh = 1.5, "touch", true
				me.sensedAt[closest.player], me.sensedPos[closest.player] = now, closest.root.Position
				p = closest
			end
		end

		-- ----- hit by a player's weapon: it goes for them -----
		local untilNow = model:GetAttribute("AttackUntil")
		-- (shot from far off - this one or one of its kind near it: no charge - its new home is a new place away from the
		-- shooter, and it gets up and runs there, then carries on as usual - AnimalRelocate. Up close: as before)
		-- (not mid-fight: it walked off with the fight still set and then ignored everyone - 2026-11-29)
		local relocSpot = (not me.fight) and Relocate.claim(model, position) or nil
		if relocSpot then
			home = Vector3.new(relocSpot.X, math.min(relocSpot.Y, position.Y), relocSpot.Z) -- (the floor for its steps: the lower of the two - a higher new home froze it, 2026-11-29)
			buildRound()
			sites.rub = nil
			task.spawn(surveySites)
			toStand(true, function()
				startWalk(home, BLUFF_SPEED, "relocate", true)
			end)
		end
		if untilNow ~= lastProvoke then
			lastProvoke = untilNow
			local id = model:GetAttribute("AttackTarget")
			local attacker = typeof(id) == "number" and Players:GetPlayerByUserId(id) or nil
			local character = attacker and attacker.Character
			local aroot = character and character:FindFirstChild("HumanoidRootPart")
			local farOff = aroot and typeof(untilNow) == "number" and workspace:GetServerTimeNow() < untilNow and Relocate.farHit(model, position, aroot.Position, untilNow)
			-- (a far hit mid-fight counts too - it was thrown away; and it knows where the shooter is now: shot from
			-- cover, it called the fight off 4 s on, 2026-11-30)
			if aroot and typeof(untilNow) == "number" and workspace:GetServerTimeNow() < untilNow and (not farOff or me.fight ~= nil) then
				me.knownAt = nil
				aware[attacker], known[attacker] = 1.5, true
				local fighting = me.fight ~= nil
				engage({ player = attacker, character = character, root = aroot }, true)
				if not fighting then
					startCharge(true)
				end
			end
		end

		-- ----- the fight: who it is, where they are -----
		local f = me.fight
		local fp = nil
		if f then
			for _, c in ipairs(near) do
				if c.player == f.player then
					fp = c
				end
			end
			if not fp or not f.root.Parent then
				-- (gone: left the game, died, out of range)
				endFight()
				f = nil
			end
		end

		-- ----- someone up on its back: up onto its hind legs - they come off - and down on them with a swipe -----
		if posture == "stand" and state ~= "trans" and state ~= "attack" then
			local rider = nil
			for _, c in ipairs(near) do
				if not c.ragdolled and c.dist < 7 then
					local fwd, side, dy = bodyRel(c.root.Position)
					if dy > 3.4 and dy < 10 and fwd > -RUMP - 0.6 and fwd < NOSE - 1 and side < 2.6 then
						rider = c
					end
				end
			end
			me.riderT = rider and (me.riderT or 0) + dt or 0
			if rider and me.riderT > 0.2 then
				me.riderT = 0
				aware[rider.player], known[rider.player] = 1.5, true
				me.ignore[rider.player] = nil
				engage(rider, false)
				f, fp = me.fight, rider
				f.mustReal = true
				me.activity = "fight"
				runTrans({ { "Rear", 2.2, "rear" }, { "Rear", -2.2, "stand" } }, function()
					startAttack("swipe")
				end, "buck")
			end
		end

		-- ----- people: someone in its territory, or right beside it -----
		if not f and p and not p.ragdolled and state ~= "sniff" then
			local knows = p.aware >= 0.6 and p.fresh
			-- (one it's let be: left alone while they keep still close by, or go off quietly - not coming at it, not
			-- moving about right beside it, not running past it)
			local ignored = now < (me.ignore[p.player] or -1e9) and not (p.approach > 3 and p.dist < 18) and not (p.speed > 18 and p.dist < 15) and not (p.dist < PERSONAL and p.speed > 3)
			local intruder = inside(p.root.Position) or p.dist < PERSONAL
			if knows and intruder and not ignored then
				engage(p, false)
				f = me.fight
				fp = p
				if p.dist < RUSH_CLOSE or p.how == "touch" then
					-- right on it: straight into a charge (a real one, mostly)
					startCharge(rng:NextNumber() < 0.7)
				else
					startWarn()
				end
			elseif (knows or now < (me.ignore[p.player] or -1e9)) and p.dist < SEE_RANGE then
				-- someone outside, keeping off (or one it's let be): it keeps an eye on them
				me.watching, me.watchT = p.root.Position, now
			elseif p.aware >= 0.15 and (inside(p.lastPos, 10) or p.dist < 30) and (state == "walk" or state == "graze" or state == "stand") and now > (me.lookCool or 0) then
				-- something it can't make out: up on its hind legs to look and sniff
				me.lookCool = now + rng:NextNumber(8, 15)
				startLook(p.how == "smell" and (position - windDir() * 15) or p.lastPos)
			elseif p.aware >= 0.15 and state == "rest" then
				me.listen = 1.5
				me.listenAt = p.lastPos
			end
		end

		-- ----- the coin toss (once a fight): crouched and frozen while it comes for them -----
		if f and fp and not fp.ragdolled and (state == "charge" or state == "warn") and not f.rolled then
			if fp.crouch and fp.speed < 0.8 then
				f.stillT = (f.stillT or 0) + dt
			else
				f.stillT = 0
			end
			if f.stillT > 0.4 then
				f.rolled = true
				if rng:NextNumber() < FORGET_CHANCE then
					letGo(fp)
					f = nil
				else
					-- (it comes on anyway: for real)
					f.mustReal = true
					if state == "charge" then
						action = "real"
					end
				end
			end
		end

		-- night: to its house
		if isNight() and not f and (state == "graze" or state == "stand" or (state == "walk" and action == "patrol") or state == "watch") then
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
		elseif state == "stand" then
			coast(dt)
			actionLeft -= dt
			sniffAir = math.noise(clock * 0.3, me.seed) > 0.1
			if actionLeft <= 0 then
				carryOn()
			end
		elseif state == "look" then
			local at = me.lookAt or (position + facing * 10)
			local rel = root.CFrame:VectorToObjectSpace(at - position)
			lookWGoal = 1
			lookYawGoal = yawToward(rel, 0.9)
			if action == "turn" then
				-- turns to face it on all fours, then up
				speed = damp(speed, 0, 6, dt)
				local want = flatOf(at - position)
				facing = turnToward(facing, want, 1.6 * dt)
				lookPitchGoal = 0
				if math.abs(signedAngle(facing, want)) < 0.35 or stateTime > 3 then
					toRear(function()
						setState("look", "rear")
						actionLeft = rng:NextNumber(2.5, 5)
					end)
				end
			else
				-- up on its hind legs, head up, sniffing the air
				speed = 0
				sniffAir = true
				lookPitchGoal = 0.1
				actionLeft -= dt
				if actionLeft <= 0 then
					toStand(false, carryOn)
				end
			end
		elseif state == "graze" then
			-- head down cropping the grass, a slow step on now and then
			boutLeft -= dt
			actionLeft -= dt
			if action == "crop" then
				chewing = true
				speed = damp(speed, 0, 6, dt)
				if anim.name ~= "Graze" and anim.name ~= "Walk" then
					playClip("Graze", 1, 0.6)
				end
				if actionLeft <= 0 then
					local dir = rotateFlat(facing, rng:NextNumber(-0.8, 0.8))
					if not inside(position + dir * 3, -3) then
						dir = (dir + flatOf(home - position) * 2).Unit
					end
					target = position + dir * rng:NextNumber(1.2, 3)
					action = "step"
					actionLeft = 5
				end
			else
				local arrived, blocked = moveToward(target, GRAZE_STEP, dt, 1)
				lookWGoal = 0.8
				lookPitchGoal = -0.6
				lookYawGoal = 0
				if arrived or blocked or actionLeft <= 0 then
					action = "crop"
					actionLeft = rng:NextNumber(4, 10)
				end
			end
			if boutLeft <= 0 and action == "crop" then
				carryOn()
			end
		elseif state == "rest" then
			-- on its belly at its house (chin down), or asleep on its side; at night till morning
			speed = 0
			boutLeft -= dt
			actionLeft -= dt
			local night = isNight()
			me.listen = math.max(0, (me.listen or 0) - dt)
			if (me.listen or 0) > 0 and posture == "lie" and me.listenAt then
				-- (a sound: head up, listening)
				local rel = root.CFrame:VectorToObjectSpace(me.listenAt - position)
				lookWGoal = 0.8
				lookPitchGoal = 0.25
				lookYawGoal = yawToward(rel, 0.8)
			end
			if action == "rest" and (night or boutLeft < 40) and actionLeft <= 0 and posture == "lie" and (night or rng:NextNumber() < 0.6) then
				-- dozing off: over onto its side
				toSide(function()
					setState("rest", "sleep")
					playClip("Side", 1, 0.5)
					actionLeft = rng:NextNumber(30, 80)
					boutLeft = math.max(boutLeft, 20)
				end)
			elseif actionLeft <= 0 then
				actionLeft = rng:NextNumber(20, 50)
			end
			if state == "rest" then
				if night then
					me.nightLie = true
					boutLeft = math.max(boutLeft, 5)
				else
					if me.nightLie then
						me.nightLie = false
						boutLeft = rng:NextNumber(3, 30)
					end
					if boutLeft <= 0 then
						me.restedAt = now
						toStand(false, function()
							begin(nextActivity())
						end)
					end
				end
			end
		elseif state == "walk" then
			local spd = me.walkSpeed or WALK_SPEED
			local goal = target
			local onRoute = false
			if me.useRoute then
				if route.pts then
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
			local arrived, blocked = false, false
			if goal then
				arrived, blocked = moveToward(goal, spd, dt, TURN_WALK, onRoute)
				if goal ~= target then
					arrived = flatDist(target, position) < 1.8
				end
			else
				speed = damp(speed, 0, 5, dt)
			end
			-- head low, nose to the ground as it walks its round, now and then up
			lookWGoal = 0.6
			lookPitchGoal = math.noise(clock * 0.25, me.seed) > 0.25 and 0.1 or -0.35
			lookYawGoal = math.noise(clock * 0.2, me.seed + 3) * 0.4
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
		elseif state == "rub" then
			local s = sites.rub
			speed = damp(speed, 0, 6, dt)
			if action == "face" then
				-- turns its back to the trunk, then stands up against it
				facing = turnToward(facing, s.facing, 1.4 * dt)
				local off = Vector3.new(s.stand.X - position.X, 0, s.stand.Z - position.Z)
				if off.Magnitude > 0.05 and off.Magnitude < 3 then
					position += off.Unit * math.min(off.Magnitude, 1 * dt)
				end
				if (math.abs(signedAngle(facing, s.facing)) < 0.1 and off.Magnitude < 0.3) or stateTime > 6 then
					toRear(function()
						setState("rub", "rub")
						actionLeft = rng:NextNumber(7, 13)
						playClip("Rub", 1, 0.6, 0)
					end)
				end
			else
				-- rubbing its back up and down the bark, head swinging
				actionLeft -= dt
				if actionLeft <= 0 then
					me.rubbedAt = now
					toStand(false, function()
						begin(nextActivity())
					end)
				end
			end
		elseif state == "watch" then
			-- after a fight, or someone at the edge: stands facing them a while
			coast(dt)
			local at = (fp and fp.root.Position) or me.watching
			if at then
				local rel = root.CFrame:VectorToObjectSpace(at - position)
				lookWGoal = 1
				lookYawGoal = yawToward(rel, 0.8)
				facing = turnToward(facing, flatOf(at - position), 1.2 * dt)
			end
			sniffAir = true
			actionLeft -= dt
			if actionLeft <= 0 then
				begin("patrol")
			end
		elseif state == "sniff" then
			-- it's let them be: comes up slowly, sniffs at them where they crouch, huffs, and walks off
			local tr = me.sniffRoot
			if not tr or not tr.Parent then
				begin("patrol")
			elseif action == "halt" then
				-- pulls up hard (never into them)
				local room = flatDist(position + facing * NOSE, tr.Position) - 1.8
				speed = math.min(damp(speed, 0, 9, dt), math.max(0, room) / math.max(dt, 1e-3))
				if speed > 0.05 then
					moveFlat(facing, speed * dt)
				end
				if speed < 0.6 then
					speed = 0
					action = room < 0.6 and "smell" or "approach"
					actionLeft = rng:NextNumber(2.5, 4)
				end
			elseif action == "approach" then
				local to = flatOf(tr.Position - position)
				lookWGoal = 1
				lookPitchGoal = -0.35
				local rel = root.CFrame:VectorToObjectSpace(tr.Position - position)
				lookYawGoal = yawToward(rel, 0.8)
				if flatDist(position + facing * NOSE, tr.Position) < 2.4 or stateTime > 8 then
					action = "smell"
					actionLeft = rng:NextNumber(2.5, 4)
				else
					moveToward(tr.Position - to * (NOSE + 1.5), 2.2, dt, TURN_WALK)
				end
			elseif action == "smell" then
				speed = damp(speed, 0, 6, dt)
				sniffAir = true
				lookWGoal = 1
				lookPitchGoal = -0.45
				actionLeft -= dt
				if actionLeft <= 0 then
					me.snort = 1
					snd.play("huff")
					-- turns away and goes about its business
					local goal = escapeGoal(tr.Position, rng:NextNumber(10, 18)) or (position - facing * 10)
					startWalk(goal, WALK_SPEED, "go", false)
				end
			end
			-- (they move while it's right there sniffing them, or run at it: that's a fight again)
			if state == "sniff" then
				for _, c in ipairs(near) do
					if c.player == me.sniffWho and not c.ragdolled and ((c.speed > 3 and c.dist < 9) or c.speed > 18 or (c.approach > 5 and c.dist < 12)) then
						me.ignore[c.player] = nil
						engage(c, false)
						startCharge(true)
						break
					end
				end
			end
		elseif state == "warn" then
			-- the warning: squared up to them, huffing, popping its jaws, slapping the ground; then it charges
			local tp = f and f.root
			if not tp then
				endFight()
			else
				local d = flatDist(tp.Position, position)
				local stillIn = inside(tp.Position, f.angry and ANGRY_PAST or 2) or d < PERSONAL
				local retreating = fp and fp.approach < -2 and fp.speed < 18
				if d > 22 and not f.angry and inside(tp.Position) and not retreating then
					-- (still a way off in its territory: it comes at them, head low, huffing; the warning starts closer)
					moveToward(tp.Position, BRISK_SPEED, dt, TURN_WALK)
				else
					coast(dt)
					-- (the warning runs on while they stand there or come on; backing off, they're let go)
					if not retreating then
						f.warnT = (f.warnT or 0) + dt
					end
				end
				facing = turnToward(facing, flatOf(tp.Position - position), (d < 15 and 3 or 1.6) * dt)
				-- (out of its reach - up on a rock or a ledge, down in a gully: it gives up on them after a while)
				local gaveUp = false
				if math.abs(tp.Position.Y - position.Y) > 7 then
					f.highT = (f.highT or 0) + dt
					if f.highT > 8 then
						me.ignore[f.player] = now + 20
						me.watching, me.watchT = tp.Position, now
						endFight()
						gaveUp = true
					end
				end
				local rel = root.CFrame:VectorToObjectSpace(tp.Position - position)
				lookWGoal = 1
				lookYawGoal = yawToward(rel, 0.6)
				lookPitchGoal = -0.15
				champ = true
				me.snortCool = (me.snortCool or 1) - dt
				if me.snortCool <= 0 then
					me.snortCool = rng:NextNumber(0.7, 1.4)
					me.snort = 1
					snd.play("huff")
				end
				me.poundCool = (me.poundCool or 1) - dt
				if me.poundCool <= 0 and (me.poundT or 9) >= 0.7 then
					me.poundCool = rng:NextNumber(1.3, 2.4)
					me.poundT = 0
					snd.later(0.4, "slap")
				end
				local squared = math.abs(signedAngle(facing, flatOf(tp.Position - position))) < 0.4
				-- (straight below or above it - a gully, a ledge - it can't get at them: it stands at the edge and warns)
				local reachable = math.abs(tp.Position.Y - position.Y) <= 7 or d > 16
				if gaveUp then
					-- (watching them up there)
				elseif fp and fp.ragdolled then
					-- (down: it goes to them)
					startCharge(true)
				elseif not stillIn and stateTime > 0.5 then
					-- they've gone out of its territory: it watches them go
					me.watching, me.watchT = tp.Position, now
					endFight()
				elseif not reachable then
					-- (huffing down at them)
				elseif fp and fp.speed > 18 and d < 22 then
					-- (running from it: that sets it off - it runs them down, and further out past its territory)
					f.ran = true
					startCharge(true)
				elseif inStrike(tp.Position) and math.abs(tp.Position.Y - position.Y) < 5 then
					-- (right in front of its paws: it lashes out)
					startAttack(rng:NextNumber() < 0.75 and "swipe" or "bite")
				elseif d < RUSH_CLOSE and not retreating then
					-- (close: at them - it pivots round to them, however they move)
					startCharge(true)
				elseif ((f.warnT or 0) > WARN_TIME or (fp and fp.approach > 4)) and squared then
					-- the first charge may be a bluff; then they're real
					startCharge(f.angry or f.mustReal or (f.charges >= 1 and rng:NextNumber() < 0.8) or rng:NextNumber() > BLUFF_CHANCE)
				end
			end
		elseif state == "charge" then
			local tp = f and f.root
			if not tp then
				endFight()
			else
				local v = tp.AssemblyLinearVelocity
				local real = action == "real"
				-- (where it knows they are: in sight or right on it - else where it last saw them; lost 4 s, it gives up below)
				local aim = me.known(f) + Vector3.new(v.X, 0, v.Z) * ((me.lostFor or 0) > 0 and 0 or (real and 0.3 or 0.15))
				local d = flatDist(position, tp.Position)
				local snoutD = flatDist(position + facing * NOSE, tp.Position)
				local stopAt = real and 0 or me.bluffStop
				local spd = real and ((f.angry or f.ran) and CHASE_SPEED or CHARGE_SPEED) or BLUFF_SPEED
				if not real and snoutD < stopAt + 6 then
					-- (the bluff pulls up short)
					spd = math.max(0, (snoutD - stopAt) * 3)
				end
				local blocked
				if real then
					blocked = chaseGo(aim, spd, dt)
				else
					local _
					_, blocked = moveToward(aim, spd, dt, TURN_RUN, false)
				end
				-- (can't get at them - up a ledge, down a gully, no way round: back to the warning, and it gives up there)
				if math.abs(tp.Position.Y - position.Y) > 7 and (blocked or (not route.pts and not route.busy)) then
					f.stuckT = (f.stuckT or 0) + dt
				else
					f.stuckT = 0
				end
				local rel = root.CFrame:VectorToObjectSpace(tp.Position - position)
				lookWGoal = 1
				lookYawGoal = yawToward(rel, 0.5)
				-- (real: head down, ears back; a bluff: head up)
				lookPitchGoal = real and -0.3 or 0.12
				local outOfRange = not (inside(tp.Position, f.angry and ANGRY_PAST or (f.ran and RUN_PAST or CHASE_PAST)) or d < PERSONAL)
				if outOfRange or (me.lostFor or 0) > 4 then
					-- out past its territory: it pulls up and watches them go
					me.watching, me.watchT = tp.Position, now
					endFight()
				elseif real and fp and fp.ragdolled and d < NOSE + 2.5 then
					startAttack("maul")
				elseif real and math.abs(tp.Position.Y - position.Y) < 5 and (snoutD < 2.4 + speed * 0.1 or inStrike(tp.Position)) then
					startAttack(rng:NextNumber() < 0.75 and "swipe" or "bite")
				elseif f.stuckT > 1.5 then
					f.stuckT = 0
					setState("warn", "huff")
					f.warnT = 0
					playClip("Idle", 0, 0.5, 0)
				elseif not real and (snoutD < stopAt + 0.5 or (speed < 2 and stateTime > 1)) then
					-- pulled up: huffs and slaps the ground at them again
					setState("warn", "huff")
					f.warnT = 0.8
					playClip("Idle", 0, 0.5, 0)
				elseif blocked and stateTime > 2 then
					setState("warn", "huff")
					f.warnT = 0.5
				elseif stateTime > 20 then
					endFight()
				end
			end
		elseif state == "attack" and action == "maul" then
			-- mauling them where they lie: stood over them, head down - up with its jaws open, down into them, a shake;
			-- again and again
			local tp = f and f.root
			me.maulT = (me.maulT or 0) + dt
			local ph = me.maulT / MAUL_CYCLE
			local jaw = allBones.Jaw_M
			local muzzle = jaw and (jaw.TransformedWorldCFrame * MUZZLE) or (position + facing * NOSE)
			if tp then
				-- (its muzzle kept over them)
				facing = turnToward(facing, flatOf(tp.Position - position), 2 * dt)
				local gap = flatDist(muzzle, tp.Position) * (flatOf(tp.Position - muzzle):Dot(facing) >= 0 and 1 or -1)
				speed = damp(speed, math.clamp(gap * 2.5, -3, 10), 6, dt)
			else
				speed = damp(speed, 0, 6, dt)
			end
			if speed > 0.05 and not moveFlat(facing, speed * dt) then
				speed = 0
			elseif speed < -0.05 and not moveFlat(-facing, -speed * dt) then
				speed = 0
			end
			local down = fp and fp.ragdolled
			if tp and down and not hitSent and ph % 1 >= 0.42 and ph % 1 <= 0.66 then
				local reach = closestPartDistance(muzzle, f.character)
				if allBones.Head_M then
					reach = math.min(reach, closestPartDistance(allBones.Head_M.TransformedWorldCFrame.Position, f.character))
				end
				if reach < BITE_REACH + 0.6 then
					sendHit("maul")
					f.bites += 1
				end
			end
			if ph >= 1 then
				-- (one bite done)
				me.maulT = 0
				hitSent = false
				f.cycles = (f.cycles or 0) + 1
				local enough = f.angry and MAUL_BITES + 2 or MAUL_BITES
				if not tp then
					endFight()
				elseif not down then
					-- (up again: at them again)
					if inStrike(tp.Position) then
						startAttack("swipe")
					else
						startCharge(true)
					end
				elseif (f.bites >= enough or f.cycles >= enough + 2) and rng:NextNumber() < 0.6 then
					-- it's done with them: they lie still - it sniffs them and goes
					letGo(fp)
				elseif flatDist(muzzle, tp.Position) > 4 then
					-- (they're away from it: it goes after them)
					startCharge(true)
				end
			end
		elseif state == "attack" then
			-- the swipe (rears a little and brings a forepaw down through them) or the bite (head up, then down into them);
			-- it keeps pace through the wind-up so they can't just step out of it
			local tp = f and f.root
			local swipe = action == "swipe"
			local at = anim.t
			local hit0, hit1 = swipe and SWIPE_HIT0 or BITE_HIT0, swipe and SWIPE_HIT1 or BITE_HIT1
			if tp and at < hit1 then
				facing = turnToward(facing, flatOf(tp.Position - position), TURN_CLOSE * 0.8 * dt)
				local v = tp.AssemblyLinearVelocity
				local gap = flatDist(position + facing * NOSE, tp.Position) - (swipe and 2 or 1.2)
				local goal = math.clamp(Vector3.new(v.X, 0, v.Z):Dot(facing) + gap * 2.5, 0, CHASE_SPEED)
				speed = damp(speed, goal, 8, dt)
			else
				speed = damp(speed, 0, 5, dt)
			end
			if speed > 0.05 and not moveFlat(facing, speed * dt) then
				speed = 0
			end
			if tp and not hitSent and at >= hit0 and at <= hit1 then
				local reach = math.huge
				local list = swipe and { "Wrist_R", "Wrist_L", "Head_M" } or { "Head_M", "Jaw_M" }
				for _, name in ipairs(list) do
					local b = allBones[name]
					if b then
						reach = math.min(reach, closestPartDistance(b.TransformedWorldCFrame.Position, f.character))
					end
				end
				if not swipe and allBones.Jaw_M then
					reach = math.min(reach, closestPartDistance(allBones.Jaw_M.TransformedWorldCFrame * MUZZLE, f.character))
				end
				-- (and nothing solid between - a paw through a thin wall hit, 2026-11-30)
				if reach < (swipe and SWIPE_REACH or BITE_REACH) and lineClear(position + Vector3.new(0, 1.5, 0), tp.Position) then
					sendHit(action)
				end
			end
			local downNow = tp and fp and fp.ragdolled and at > hit1 + 0.1
			if downNow or at >= clips[swipe and "Swipe" or "Bite"].length - 0.03 then
				if not tp then
					endFight()
				elseif fp and fp.ragdolled then
					-- knocked down: it goes on into them where they lie (after them first if they were thrown away)
					if flatDist(position + facing * NOSE, tp.Position) > 4 then
						startCharge(true)
					else
						startAttack("maul")
					end
				else
					-- missed: at them again - another blow if they're in reach, else after them
					local d = flatDist(position, tp.Position)
					if inStrike(tp.Position) then
						startAttack(rng:NextNumber() < 0.5 and "swipe" or "bite")
					elseif d < CLOSE_RANGE + 4 or f.angry or f.charges >= 2 then
						startCharge(true)
					else
						setState("warn", "huff")
						f.warnT = 1.4
						playClip("Idle", 0, 0.5, 0)
					end
				end
			end
		end

		do
			local tryingToMove = state == "walk" or state == "charge" or (state == "graze" and action == "step") or (state == "sniff" and action == "approach")
			me.progT = (me.progT or 0) + dt
			me.blkMax = math.max(me.blkMax or 0, blockedFor)
			if me.progT >= 1.2 then
				local moved = flatDist(position, me.progPos or position)
				local wasBlocked = me.blkMax > 0.2
				me.progT, me.progPos, me.blkMax = 0, position, 0
				if tryingToMove and moved < 1 and wasBlocked then
					if me.stuckPos and flatDist(me.stuckPos, position) < 2 then
						me.scrambleUntil = now + 2.5
					end
					me.stuckPos = position
					if state == "graze" then
						action = "crop"
						actionLeft = rng:NextNumber(4, 10)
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
			me.restNeed = math.min(1.2, me.restNeed + dt / 400)
		end

		-- keeps away from other bears
		if posture == "stand" and state ~= "attack" and state ~= "charge" then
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

		-- ground under it, and the body tipped to the slope (less of it up on its hind legs or lying)
		do
			local g = groundAt(position.X, position.Z, position.Y)
			if g and math.abs(position.Y - g) < 4 then
				position = Vector3.new(position.X, damp(position.Y, g, 12, dt), position.Z)
			end
			local fr = position + facing * 3.5
			local b = position - facing * 3.5
			local gf = groundAt(fr.X, fr.Z, position.Y) or position.Y
			local gb = groundAt(b.X, b.Z, position.Y) or position.Y
			local right = facing:Cross(Vector3.yAxis)
			local l = position - right * 1.2
			local r = position + right * 1.2
			local gl = groundAt(l.X, l.Z, position.Y) or position.Y
			local gr = groundAt(r.X, r.Z, position.Y) or position.Y
			local k = posture == "stand" and 1 or 0.4
			local pitch = math.clamp(math.atan2(gf - gb, 7), -0.3, 0.3) * k
			local roll = math.clamp(math.atan2(gr - gl, 2.4), -0.2, 0.2) * 0.6 * k
			local up = CFrame.fromAxisAngle(right, pitch) * CFrame.fromAxisAngle(facing, -roll)
			groundUp = groundUp:Lerp(up:VectorToWorldSpace(Vector3.yAxis), math.min(1, dt * 4)).Unit
		end

		-- the walk/run clip runs with how fast it really goes (no sliding paws)
		local moved = Vector3.new(position.X - lastFootPos.X, 0, position.Z - lastFootPos.Z)
		lastFootPos = position
		gaitVel = damp(gaitVel, moved.Magnitude / math.max(dt, 1e-3), 10, dt)
		if state == "charge" then
			if anim.name ~= "Run" and gaitVel > 4 then
				playClip("Run", 1, 0.25)
			end
			if anim.name == "Run" then
				if gaitVel < 3 and action == "bluff" then
					playClip("Idle", 0, 0.35, 0)
				else
					anim.speed = math.clamp(math.max(gaitVel, 8) / RUN_GROUND, 0.5, RUN_MAX)
				end
			end
		elseif posture == "stand" and state ~= "attack" and state ~= "trans" and state ~= "rub" then
			local moving = state == "walk" or (state == "graze" and action == "step") or (state == "sniff" and action == "approach") or gaitVel > 1 or anim.name == "Walk" or anim.name == "Run"
			if moving then
				local running = anim.name == "Run"
				local walking = anim.name == "Walk"
				if gaitVel > (running and WALK_GROUND * 1.6 or WALK_GROUND * WALK_MAX) then
					if anim.name ~= "Run" then
						playClip("Run", 1, 0.3)
					end
					anim.speed = math.clamp(gaitVel / RUN_GROUND, 0.45, RUN_MAX)
				elseif gaitVel > (walking and 0.15 or 0.4) or (state == "graze" and action == "step") then
					if anim.name ~= "Walk" then
						playClip("Walk", 1, anim.name == "Graze" and 0.6 or 0.4)
					end
					anim.speed = math.clamp(gaitVel / WALK_GROUND, 0.3, WALK_MAX)
				elseif anim.name == "Walk" or anim.name == "Run" then
					if state == "warn" then
						playClip("Idle", 0, 0.5, 0)
					else
						playClip(state == "graze" and "Graze" or "Idle", 1, 0.4)
					end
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
		-- (always solid - players can't walk into it - except mauling someone down under it)
		local solidNow = not (state == "attack" and action == "maul")
		local shape = BEAR_BOX[posture] or BEAR_BOX.stand
		if solid and solid ~= root and me.boxShape ~= shape then
			me.boxShape = shape
			solid.Size = shape[1]
			offsets[me.boxSlot] = shape[2]
		end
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
			local standing = posture == "stand" and not (anim.name == "Walk" or anim.name == "Run" or state == "attack" or state == "trans")
			local stepping = standing and turn > 0.15
			legLayer.k = math.clamp(legLayer.k + (stepping and 2.2 or -2) * dt, 0, 1)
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
		local function rotW(name, worldAxis, angle)
			local b = allBones[name]
			if b and math.abs(angle) > 1e-4 then
				add(name, CFrame.fromAxisAngle(b.TransformedWorldCFrame:VectorToObjectSpace(worldAxis), angle))
			end
		end
		-- slapping the ground (the warning): the forequarters rock up and the forepaws come down hard
		if (me.poundT or 9) < 0.7 then
			me.poundT += dt
			local t = me.poundT
			local lift
			if t < 0.35 then
				lift = smooth(t / 0.35)
			elseif t < 0.47 then
				lift = 1 - smooth((t - 0.35) / 0.12)
			else
				lift = 0
			end
			rot("Spine1_M", "side", 0.22 * lift)
			rot("Shoulder_R", "side", 0.3 * lift)
			rot("Shoulder_L", "side", 0.3 * lift)
			rot("Elbow_R", "side", -0.45 * lift)
			rot("Elbow_L", "side", -0.45 * lift)
		end
		-- the head: watching someone, sniffing the air, the huff, mouth down to someone lying there
		if me.watching and now - (me.watchT or -1e9) > 8 then
			me.watching = nil
		end
		if me.watching and lookWGoal < 0.8 then
			local rel = root.CFrame:VectorToObjectSpace(me.watching - position)
			if Vector3.new(rel.X, 0, rel.Z).Magnitude < SEE_RANGE + 5 then
				lookWGoal = posture == "side" and 0.3 or 0.7
				lookYawGoal = yawToward(rel, 0.9)
				lookPitchGoal = 0
			end
		end
		lookW += math.clamp(lookWGoal - lookW, -1.8 * dt, 1.8 * dt)
		lookYaw += math.clamp(damp(lookYaw, lookYawGoal, 3, dt) - lookYaw, -1.8 * dt, 1.8 * dt)
		lookPitch += math.clamp(damp(lookPitch, lookPitchGoal, 3, dt) - lookPitch, -1.4 * dt, 1.4 * dt)
		local yaw, pitch = lookYaw * lookW, lookPitch * lookW
		local jawOpen = 0
		me.sniffK = math.clamp((me.sniffK or 0) + (sniffAir and 1.5 or -1.5) * dt, 0, 1)
		local sniffW = smooth(me.sniffK)
		pitch += sniffW * 0.22 + math.sin(clock * 8) * 0.03 * sniffW
		if state == "attack" and action == "maul" then
			-- (up with its jaws open, down into them, a shake of the head)
			local ph = ((me.maulT or 0) / MAUL_CYCLE) % 1
			local up = ph < 0.4 and smooth(ph / 0.4) or (ph < 0.55 and 1 - smooth((ph - 0.4) / 0.15) or 0)
			local shake = (ph > 0.55 and ph < 0.92) and math.sin((ph - 0.55) * 34) * (1 - (ph - 0.55) / 0.37) or 0
			pitch += 0.4 * up - 0.1 * (1 - up) * ((ph > 0.45 and ph < 0.85) and 1 or 0)
			yaw += shake * 0.22
			jawOpen += 0.45 * up
		end
		if (me.snort or 0) > 0 then
			me.snort = math.max(0, me.snort - dt * 2.5)
			local s = math.sin((1 - me.snort) * math.pi)
			pitch -= s * 0.12
			jawOpen += s * 0.15
		end
		local right = renderRot.RightVector
		rotW("Neck_M", Vector3.yAxis, yaw * 0.4)
		rotW("Neck1_M", Vector3.yAxis, yaw * 0.25)
		rotW("Head_M", Vector3.yAxis, yaw * 0.3)
		rotW("Neck_M", right, pitch * 0.45)
		rotW("Neck1_M", right, pitch * 0.25)
		rotW("Head_M", right, pitch * 0.35)
		-- the jaw: chewing grass, popping its jaws in a warning, open for a huff
		if chewing then
			chew = (chew + dt * 1.6) % 1
		end
		local jaw = (chewing and (math.max(0, math.sin(chew * math.pi * 2)) * 0.08) or 0) + jawOpen
		if champ and math.sin(clock * 1.9 + me.seed) > 0.2 then
			jaw += math.max(0, math.sin(clock * 22)) * 0.15
		end
		rot("Jaw_M", "side", -jaw)
		-- ears: laid back in a real charge or attack, pricked at something, flicking
		local earGoal = ((state == "charge" and action == "real") or state == "attack" or state == "warn") and -1 or ((state == "look" or (state == "charge" and action == "bluff")) and 1 or 0)
		me.earK = damp(me.earK or 0, earGoal, 6, dt)
		for side, sign in pairs({ L = -1, R = 1 }) do
			if earFlick[side] <= 0 and rng:NextNumber() < dt * ((state == "rest" and action == "sleep") and 0.04 or 0.2) then
				earFlick[side] = 1
			end
			earFlick[side] = math.max(0, earFlick[side] - dt * 3)
			local e = math.sin(earFlick[side] * math.pi) * 0.3
			rot("Ear_" .. side, "fwd", e * sign)
			rot("Ear_" .. side, "side", -0.4 * me.earK)
		end
		-- huffing breaths in the warning; slow deep breathing lying down
		if state == "warn" then
			local br = math.sin(clock * 5) * 0.025
			rot("Spine2_M", "side", br)
			rot("Chest_M", "side", -br)
		elseif state == "rest" then
			local br = math.sin(clock * (action == "sleep" and 1.3 or 1.8)) * 0.02
			rot("Spine2_M", "side", br)
			rot("Chest_M", "side", -br)
		end
		for name, bone in pairs(allBones) do
			bone.Transform = pose[name] or CFrame.new()
		end

		snd.update(dt, champ)
		local doing = state .. ":" .. action .. ":" .. posture
		if me.doing ~= doing then
			me.doing = doing
			model:SetAttribute("Doing", doing)
		end
	end

	-- it starts at its house, looking about, then off on its round
	startStand(rng:NextNumber(2, 6))
	return update, root, function()
		local i = table.find(herd, me)
		if i then
			table.remove(herd, i)
		end
		if solid and solid ~= root then
			solid:Destroy()
		end
	end
end

-- ============================================================================================
-- every bear from one loop: every frame within LOD_NEAR studs of the camera, every 2nd frame within LOD_MID, every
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
		local ok, update, root, stop = pcall(startBear, m)
		if not ok then
			warn("BearBrain: " .. m:GetFullName() .. ": " .. tostring(update))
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

local function stopBear(m)
	local c = running[m]
	running[m] = nil
	if c and c.stop then
		c.stop()
	end
end

for _, m in ipairs(CollectionService:GetTagged("Bear")) do
	tryStart(m)
end
CollectionService:GetInstanceAddedSignal("Bear"):Connect(tryStart)
CollectionService:GetInstanceRemovedSignal("Bear"):Connect(stopBear)
-- (UPDATE 140: this screen takes the bears over - each starts again from where it is now, AnimalSync)
AnimalSync.onGain("Bear", function()
	for m in pairs(running) do
		stopBear(m)
		AnimalSync.cleanLocal(m)
	end
	for _, m in ipairs(CollectionService:GetTagged("Bear")) do
		tryStart(m)
	end
end)

-- (a bear whose body streamed out stops; when it streams back in - or comes in late - it starts again)
local rescanAt = 2
local frame = 0
RunService.PreRender:Connect(function(dt)
	frame += 1
	rescanAt -= dt
	if rescanAt <= 0 then
		rescanAt = 2
		for _, m in ipairs(CollectionService:GetTagged("Bear")) do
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
	local syncOwned = AnimalSync.owns("Bear")
	for m, c in pairs(running) do
		if c.update then
			if not m.Parent or not c.root.Parent then
				stopBear(m)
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
						warn("BearBrain: " .. m:GetFullName() .. ": " .. tostring(err))
						stopBear(m)
					end
				end
			end
		end
	end
end)
