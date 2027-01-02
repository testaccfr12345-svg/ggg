-- ElephantBrain: ONE client script that runs every elephant in the game (CollectionService tag "Elephant"). Put it in
-- StarterPlayer > StarterPlayerScripts as a LocalScript. Each elephant model (SKM_Elephant_Animations - the bull - or
-- SKM_Elephant_Female_Animations - a cow) needs its ElephantClips folder; the server side is ElephantServer (the damage,
-- the knock-downs, the Hit event for weapons).
--
-- How elephants live here (from elephant research and footage):
--  * a herd lives in a RANGE x RANGE square round where it was put (model attribute "Range"; elephants within
--    HERD_LINK of each other when put down are one herd). The lead cow (the matriarch - else the bull) decides where it
--    goes: they walk from place to place across it in single file, following her trail a body length or two apart.
--  * most of the day they feed (the trunk wraps the grass, pulls it, puts it in the mouth; a slow step on now and then),
--    spread out a little; they stand resting together (head low, trunk hanging, ears flapping to cool), throw dust over
--    their backs, and now and then go to the water near them and drink side by side along the shore (trunk in, up to the
--    mouth). At night they rest standing, and now and then one lies down flat on its side for a while.
--  * people: elephants smell you from far downwind and see you moderately. Someone they notice they face, trunk up,
--    ears out. Come closer and they warn you (ears spread wide, head high, a trumpet, head shaking, kicking dust); closer
--    still and they MOCK CHARGE (ears out, head high, stopping short). Stand still and it usually gets scared off - it
--    shakes its head, backs off and takes the herd away; rarely (more often a bull) it comes on for real. Run and it
--    chases you down (you can't outrun an elephant); come on at it and it charges for real.
--  * the real charge: silent, ears pinned back, head low, trunk curled up under: its head rams you (knocked flying); up
--    close in front it butts you with its head, and it swings round on anyone who gets beside or behind it. Its head is
--    all it hits with. Very deadly. Hit one (weapons fire model.Hit on the server) and the whole herd comes for you.
--  * bulls are behind most attacks on people (they warn from further, follow through more often, and charge at once if
--    you come right up to them); cows mock charge more, together, and defend the herd.
-- (keeps its drawn body on the ground once it keeps still: asleep, lying, sitting, standing - AnimalGroundContact)
local GroundContact = require(game:GetService("ReplicatedStorage"):WaitForChild("AnimalGroundContact"))
-- (keeps out of every other animal's body, of any kind - AnimalSpace, 2026-11-29)
local Space = require(game:GetService("ReplicatedStorage"):WaitForChild("AnimalSpace"))
-- (shot from far away: it (and its group) runs off and settles somewhere new - AnimalRelocate)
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

-- speeds (studs/s): a steady walk (~1.5 m/s), a slow feeding step, brisk going off, the mock charge, the real charge
-- and chasing a runner (faster than a sprinting player)
local WALK_SPEED = 5.5
local FEED_SPEED = 1.6
local BRISK_SPEED = 8.5
local MOCK_SPEED = 17
local CHARGE_SPEED = 30
local CHASE_SPEED = 32
-- turning (radians per second at most): a heavy body turns slowly walking; it swings round faster facing trouble.
-- It eases into a turn and out of it (TURN_ACCEL radians per second, per second), its head leading
local TURN_WALK = 0.6
local TURN_RUN = 1.2
local TURN_CLOSE = 1.8
local TURN_ACCEL = 2.4
-- above this speed (studs/s) the walk becomes the run (a brisk walk stays a walk)
local RUN_FROM = 10.5
-- herds: elephants this close when put down are one herd, living in a RANGE x RANGE square round where they were put;
-- in a line each walks FILE_GAP studs (plus their half lengths) behind the one in front; feeding they keep SPACING apart
local HERD_LINK = 70
local RANGE = 150
local FILE_GAP = 6
local SPACING = 12
-- its senses (studs): eyes (moderate: SEE_RANGE in the open; less for someone still / crouching / behind it), ears,
-- and a very good nose (the scent drifts downwind)
local SEE_RANGE = 60
local SEE_STILL = 0.6
local SEE_CROUCH = 0.5
local SEE_BEHIND = 0.6
local HEAR_RUN, HEAR_WALK, HEAR_CROUCH = 38, 16, 5
local HEAR_KNOW = 6
local SMELL_DOWN, SMELL_SIDE, SMELL_UP = 110, 32, 9
-- a player at or below this WalkSpeed is crouching (the game's crouch is 8)
local CROUCH_SPEED = 9
-- people (distances from the front of its chest; bulls x BULL_ZONE): within ALERT it faces them, trunk up, ears out; within WARN the threat display (WARN_TIME
-- seconds of it before a mock charge); within MOCK (or coming at it fast) the mock charge, stopping MOCK_STOP short.
-- (the mock charge stops with its head MOCK_STOP short of them.) Standing still through a mock charge (moving slower than STILL): it's scared off, except REAL_COW / REAL_BULL of the
-- time it charges for real. Running (faster than RUN_AWAY) = chased. Crouching shrinks the zones (x CROUCH_ZONE)
local ALERT = 55
local WARN = 36
local MOCK = 26
local BULL_ZONE = 1.2
local CROUCH_ZONE = 0.65
local WARN_TIME = 3.2
local MOCK_STOP = 8
local STILL = 2.5
local RUN_AWAY = 14
local REAL_COW = 0.1
local REAL_BULL = 0.22
-- right up close (CLOSE from its chest): a bull charges for real at once (BULL_CLOSE_REAL of the time), a cow mock charges at once
local CLOSE = 10
local BULL_CLOSE_REAL = 0.6
-- scared off, it leaves that player be this long (unless they come within CLOSE or hit it)
local LEAVE_BE = 40
-- the real charge: its head is all it hits with - a hit counts when its head comes within REACH of your body, you in
-- front of it; it keeps at you CHARGE_TIME seconds at most (more if you hit it), and gives up PURSUE studs past the
-- edge of its range. Someone beside or behind it up close: it swings round on them at up to WHIRL radians per second
-- (getting up to that at WHIRL_ACCEL per second per second) - no slow turning while they circle it
local REACH = 2.4
local CHARGE_TIME = 14
local PURSUE = 120
local WHIRL = 3.2
local WHIRL_ACCEL = 9
-- shared between all elephants on this client: the places surveyed round each herd (drinking spots), the walk maps,
-- and the herd alarms (one hit: the herd comes)
local placeCache = {}
local alarms = {}

-- an elephant's body measured on its rig (mesh space, the head toward -Z, from the bones' rest places): its middle
-- between its forefeet and hindfeet, how far its chest reaches in front of that and its rump behind, its width and height;
-- bull (the bull's rig has Trunk1_M .. Trunk5_M) or cow
local function bodyOf(model, mesh)
	local function at(name)
		local b = mesh:FindFirstChild(name, true)
		if not b or not b:IsA("Bone") then
			return nil
		end
		local cf = b.CFrame
		local p = b.Parent
		while p and p:IsA("Bone") do
			cf = p.CFrame * cf
			p = p.Parent
		end
		return cf.Position
	end
	local front = at("Wrist_L") or Vector3.new(0, 0, -3)
	local hind = at("Ankle_L") or Vector3.new(0, 0, 4)
	local chest = at("Chest_M") or front
	local tail = at("Tail0_M") or hind
	local shoulder = at("Shoulder_L") or Vector3.new(1.6, 0, 0)
	local rootB = at("Root_M") or Vector3.new(0, 3, 0)
	local trunkBase = at("Trunk1_M") or at("Trunk_M") or chest
	local midZ = (front.Z + hind.Z) / 2
	local ground = -mesh.Size.Y / 2
	local body = {
		midZ = midZ,
		nose = midZ - chest.Z + 2,
		rump = tail.Z - midZ + 0.5,
		w = (math.abs(shoulder.X) + 1.6) * 2,
		h = (rootB.Y - ground) * 1.2,
		female = mesh:FindFirstChild("Trunk1_M", true) == nil,
		-- (how far its head - trunk, tusks - reaches in front of its middle)
		headFwd = midZ - trunkBase.Z + 1.5,
	}
	body.len = body.nose + body.rump
	return body
end
local rng = Random.new()

-- ============================================================================================
-- SOUNDS (2026-11-21, made with ElevenLabs - files in "Sounds/Elephant", measured against a real African elephant: the
-- trumpet is a 0.5-1.5 s brassy blast, base pitch ~700-800 Hz, brightest at ~1-2.5 kHz; the rumble a long low call,
-- brightest at ~250-450 Hz; ids are the uploaded Roblox audio, "rbxassetid://0" = not uploaded yet: skipped).
-- start / stop = the part of the file that is the sound, vol = loudness (vol * 0.5 is used), rate = played faster /
-- slower. Low rumbles to the herd now and then; a rumble as it notices someone and turns to face them; the trumpet as it
-- warns (with the trunk up, in time with its Trumpet clip), as it mock charges and over them after; a blast of air
-- through the trunk with the head shakes and as it backs off; heavy footfalls charging; the ram landing (the chimp's
-- smash); a roaring scream when hit. The real charge is silent but for its feet, like a real one.
-- One voice at a time: a voice that cuts in stops the old one first (never two of its voices at once).
-- ============================================================================================
local ELEPHANT_SOUNDS = {
	rumble = { { id = "rbxassetid://117990879759817", start = 0.4, stop = 2.25, vol = 12, rate = 1.1 }, { id = "rbxassetid://95638934505791", start = 0.3, stop = 1.98, vol = 12, rate = 1.1 }, { id = "rbxassetid://89925657189626", start = 0.3, stop = 2.05, vol = 11, rate = 1.1 } },
	trumpet = { { id = "rbxassetid://82674839776595", start = 0.15, stop = 1.35, vol = 4 }, { id = "rbxassetid://122438809712348", start = 0.22, stop = 1.05, vol = 4.4 }, { id = "rbxassetid://76639056536824", start = 0.15, stop = 1.22, vol = 2 } },
	snort = { { id = "rbxassetid://0", start = 0.35, stop = 1.42, vol = 3 }, { id = "rbxassetid://0", start = 1.55, stop = 2.05, vol = 3.6 } },
	hurt = { { id = "rbxassetid://75628170299718", start = 0.25, stop = 0.85, vol = 5 }, { id = "rbxassetid://90845517146718", start = 0.65, stop = 1.98, vol = 3.6 }, { id = "rbxassetid://106822986195597", start = 0.35, stop = 1.82, vol = 2.4 } },
	stomp = { { id = "rbxassetid://103144795682738", start = 0.15, stop = 0.5, vol = 3 }, { id = "rbxassetid://86376987522564", start = 0.15, stop = 0.45, vol = 3.5 } },
	strike = { { id = "rbxassetid://117625136831256", start = 0, stop = 0.45, vol = 1.8 }, { id = "rbxassetid://120123033627349", start = 0.25, stop = 0.65, vol = 1.2 } },
}
-- how far each carries (studs): the trumpet a very long way
local ELEPHANT_SOUND_RANGE = { rumble = 130, trumpet = 260, snort = 100, hurt = 220, stomp = 80, strike = 70 }
-- the voice: one at a time (hurt > trumpet > snort > rumble); the feet and the ram go alongside
local ELEPHANT_VOICE = { hurt = 4, trumpet = 3, snort = 2, rumble = 1 }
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
-- shared between all elephants
-- ============================================================================================
-- baked clips turned into CFrames once
local clipCache = {}
-- every running elephant: { model, pos, facing, state, ... }
local herd = {}
-- the elephants' own clock (seconds the brain has run)
local now = 0
-- camera shake when a swipe or a bite lands on this player (one for all elephants)
local shakeTrauma = 0
if localPlayer and RunService.BindToRenderStep then
	RunService:BindToRenderStep("ElephantHitShake", Enum.RenderPriority.Camera.Value + 1, function(dt)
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

-- the elephants' models and the players' characters, for rays (refreshed every second)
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

-- the legs (stepping round on the spot uses the walk on these only)
local LEGS = {}
for _, side in ipairs({ "L", "R" }) do
	for _, b in ipairs({ "Hip_", "Knee_", "Ankle_", "Scapula_", "Shoulder_", "Elbow_", "Wrist_" }) do
		LEGS[b .. side] = 1
	end
end

-- ============================================================================================
-- one elephant: everything below runs once per elephant model; it returns the elephant's per-frame update
-- ============================================================================================
local function startElephant(model)
	-- (with streaming on, the model is there at once but its body only comes in as you get near: it waits for it)
	local root = model:FindFirstChildWhichIsA("MeshPart")
	while not root and model.Parent do
		task.wait(0.5)
		root = model:FindFirstChildWhichIsA("MeshPart")
	end
	if not root then
		return nil
	end
	-- (the body mesh: its middle is BODY_UP above the ground)
	local BODY_UP = root.Size.Y / 2
	-- its body, measured on the rig: where its middle is (between its forefeet and hindfeet), how far its chest and rump
	-- reach, how wide and tall it is; bull or cow
	local BODY = bodyOf(model, root)
	local NOSE = BODY.nose
	local folder = model:WaitForChild("ElephantClips", 10)
	if not folder then
		return nil
	end

	-- every part of the model moves with the body (it's placed from the ground point under its middle). None of them
	-- collide: players bump into a box round its body instead (on its feet only; made below).
	-- (These changes are made on this client only, nothing is added to the model.)
	local parts, offsets = {}, {}
	local solid = root
	local groundFrame = CFrame.new(root.Position - Vector3.new(0, BODY_UP, 0)) * root.CFrame.Rotation * CFrame.new(0, 0, BODY.midZ)
	-- (2026-12-03, user's video: it pushed its head and trunk through a house's walls to get at someone inside) its
	-- whole body as a box, from knee height up, kept out of anything built (BuildCover): walking, turning, being pushed
	-- by the herd. The mesh's bounds plus how far its bones reach past them in its clips (measured in a sim over every
	-- state: the trumpet throws the trunk 4.2 past the bull's nose, 5.4 past the cow's; the tail swings 1.5 behind; the
	-- cow's ears and trunk 1.9 out to the side) - as parts of its length, so it fits any size of elephant
	BODY.cover = require(game:GetService("ReplicatedStorage"):WaitForChild("BuildCover"))
	do
		local c = groundFrame:ToObjectSpace(root.CFrame).Position
		local hs = root.Size / 2
		local front = root.Size.Z * (BODY.female and 0.32 or 0.19)
		local back = root.Size.Z * (BODY.female and 0.06 or 0.07)
		local side = root.Size.Z * (BODY.female and 0.12 or 0.04)
		local top = c.Y + hs.Y + 0.8
		local fz, bz = c.Z - hs.Z - front, c.Z + hs.Z + back
		BODY.boxC = Vector3.new(c.X, (top + 0.6) / 2, (fz + bz) / 2)
		BODY.boxSize = Vector3.new(root.Size.X + side * 2, top - 0.6, bz - fz)
	end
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
	-- each bone's axes (side = the elephant's right, up, fwd = toward its tail) in that bone's own space
	local rig = {}
	for name, bone in pairs(allBones) do
		local rest = root.CFrame:ToObjectSpace(bone.WorldCFrame)
		rig[name] = {
			side = rest:VectorToObjectSpace(Vector3.xAxis),
			up = rest:VectorToObjectSpace(Vector3.yAxis),
			fwd = rest:VectorToObjectSpace(Vector3.zAxis),
		}
	end

	-- clips (shared between elephants)
	local clips = {}
	for _, ms in ipairs(folder:GetChildren()) do
		if ms:IsA("ModuleScript") then
			local ok, clip = pcall(require, ms)
			local key = ok and clip and (ms.Name .. "|" .. tostring(clip.length) .. "|" .. tostring(clip.frames) .. "|" .. (BODY.female and "cow" or "bull"))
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
				local own = {}
				for name in pairs(frames) do
					own[name] = 1
				end
				-- (a bone the clip leaves out is held at rest, so blending to or from it never snaps)
				for name in pairs(allBones) do
					if not frames[name] then
						frames[name] = { CFrame.new() }
					end
				end
				clips[ms.Name] = { length = clip.length, loop = clip.loop, count = clip.frames, frames = frames, own = own }
				clipCache[key] = clips[ms.Name]
				task.wait() -- (one clip a frame: every brain doing all its clips at once made the first seconds after joining stutter - 2026-11-29)
			end
		end
	end
	if not (clips.Idle and clips.Walk and clips.Run and clips.Attack and clips.Feed and clips.Drink and clips.Dust and clips.Trumpet and clips.Display and clips.Tuck and clips.Stomp and clips.LieDown and clips.Lie) then
		warn("ElephantBrain: " .. model:GetFullName() .. " is missing clips in ElephantClips")
		return nil
	end

	local function sampleClip(clip, t, out, weight, only)
		local length = math.max(clip.length, 1e-3)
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
	local start = groundFrame.Position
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

	-- this elephant in the shared list
	local me = { model = model, pos = position, facing = facing, state = "stand", root = root, ignore = setmetatable({}, { __mode = "k" }), seen = setmetatable({}, { __mode = "k" }), restNeed = rng:NextNumber(0, 0.4), seed = rng:NextNumber(1, 99), sensedAt = setmetatable({}, { __mode = "k" }), sensedPos = setmetatable({}, { __mode = "k" }) }
	table.insert(herd, me)
	-- turning: it has a turning speed of its own (me.turnVel) that eases up to what the turn needs and down again as it
	-- comes round, at most maxAngle a frame (every turn in the brain goes through this)
	me.turnVel = 0
	-- the body box standing at "pos" heading "fwd", and whether it is in anything built
	function me.boxAt(pos, fwd)
		fwd = flatOf(fwd)
		return CFrame.fromMatrix(pos, fwd:Cross(Vector3.yAxis), Vector3.yAxis, -fwd) * CFrame.new(BODY.boxC)
	end
	function me.inBuild(pos, fwd)
		return BODY.cover.boxHits(me.boxAt(pos, fwd), BODY.boxSize)
	end
	local function turnToward(current, desired, maxAngle)
		local fdt = me.frameDt or 1 / 60
		local maxRate = maxAngle / math.max(fdt, 1e-3)
		local angle = signedAngle(current, desired)
		local want = math.clamp(angle * (me.turnGain or 2.2), -maxRate, maxRate)
		local accel = (me.turnAccel or TURN_ACCEL) * fdt
		me.turnVel += math.clamp(want - me.turnVel, -accel, accel)
		me.turnedLast = true
		local step = me.turnVel * fdt
		if (step > 0 and angle > 0 and step > angle) or (step < 0 and angle < 0 and step < angle) then
			step = angle
			me.turnVel *= 0.5
		end
		return CFrame.Angles(0, step, 0):VectorToWorldSpace(current)
	end

	-- ============================================================================================
	-- getting about: steps over the ground; it wades in up to its belly, and won't go up walls or off drops
	-- ============================================================================================
	local function tryStep(dir, dist)
		dryParams.FilterDescendantsInstances = rayIgnore
		-- something in front of its chest (a knee-high step it just steps up; chest-high is a wall)
		local wall = workspace:Raycast(position + Vector3.new(0, now < (me.scrambleUntil or 0) and 6 or 3.6, 0), dir * (dist + NOSE + 0.1), dryParams)
		if wall and wall.Normal.Y < 0.45 then
			return false, wall.Normal
		end
		-- (and its whole body: nothing steep against its flanks either - a trunk, a rock)
		local mid = position + dir * 0.2 + Vector3.new(0, 3 + (BODY.h - 3) / 2, 0)
		sweepParams.FilterDescendantsInstances = sweepIgnore
		local sweep = workspace:Blockcast(CFrame.lookAt(mid, mid + dir), Vector3.new(BODY.w * 0.8, BODY.h - 3, BODY.len * 0.85), dir * (dist + 0.1), sweepParams)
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
		if waterDepth(nextP.X, nextP.Z, position.Y, g) > 3.5 or waterDepth(ahead.X, ahead.Z, position.Y, ga) > 4.5 then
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
		-- (2026-12-03) its whole body clear of anything built, along the step and where it ends up (heading the way it
		-- goes, or as it is when it backs up)
		if BODY.cover.any() then
			local look = dir:Dot(facing) < -0.3 and facing or dir
			local from = me.boxAt(position, look)
			if not BODY.cover.boxHits(from, BODY.boxSize) then
				local hit = BODY.cover.sweep(from, BODY.boxSize, Vector3.new(nextP.X - position.X, 0, nextP.Z - position.Z))
				if hit then
					return false, hit.Normal
				end
				if me.inBuild(Vector3.new(nextP.X, math.max(g, position.Y - 0.8), nextP.Z), look) then
					return false
				end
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
			goal = spd * math.clamp(1.2 - off * 0.45, 0.5, 1)
			speed = damp(speed, goal, 5, dt)
		else
			goal = spd * math.clamp(1.15 - off * 0.65, 0.25, 1)
			-- slows down to stop at the point
			goal = math.min(goal, math.max(0.8, to.Magnitude * 1.5))
			speed = damp(speed, goal, spd > 8 and 4 or 3, dt)
		end
		-- another elephant right in front: slows down (over a step or two, no sudden stop)
		if not keepPace then
			for _, o in ipairs(herd) do
				if o ~= me and o.model.Parent then
					local rel = Vector3.new(o.pos.X - position.X, 0, o.pos.Z - position.Z)
					if rel.Magnitude < (me.len + (o.len or me.len)) * 0.5 + 3 and rel.Magnitude > 0.1 and rel.Unit:Dot(facing) > 0.6 then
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
	local walkPath = PathfindingService:CreatePath({ AgentRadius = 3.6, AgentHeight = 13, AgentCanJump = false, AgentCanClimb = false, WaypointSpacing = 4, Costs = { Water = math.huge } })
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

	-- ---- sounds: a few ready Sound objects on the elephant (loaded at the start, reused - they play on the exact frame)
	local snd = { pool = {}, voice = { untilT = 0 }, queue = {}, hitSeen = model:GetAttribute("AttackUntil"), nextRumble = now + rng:NextNumber(8, 40), nextStomp = 0 }
	do
		local preload = {}
		for kind, list in pairs(ELEPHANT_SOUNDS) do
			snd.pool[kind] = {}
			local range = ELEPHANT_SOUND_RANGE[kind] or 60
			for _, e in ipairs(list) do
				if e.id and e.id ~= "rbxassetid://0" then
					local att = Instance.new("Attachment")
					att.Name = "Sound_" .. kind
					att.Parent = root
					local so = Instance.new("Sound")
					so.SoundId = e.id
					so.RollOffMode = Enum.RollOffMode.LinearSquare
					so.RollOffMinDistance = math.min(30, range * 0.25)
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
		-- (one blast through the trunk at a time: it shakes its head again and again)
		if kind == "snort" then
			if now < (snd.snortUntil or 0) then
				return
			end
			snd.snortUntil = now + 4
		end
		-- (one trumpet at a time: the warning, a mock charge or two and the victory can come close together)
		if kind == "trumpet" then
			if now < (snd.trumpetUntil or 0) then
				return
			end
			snd.trumpetUntil = now + 4
		end
		-- (the voice from its head; the feet from the ground)
		local head = allBones.Head_M
		local where = (kind ~= "stomp" and head) and head.TransformedWorldCFrame.Position or root.Position
		local cam = workspace.CurrentCamera
		if cam and (cam.CFrame.Position - where).Magnitude > (ELEPHANT_SOUND_RANGE[kind] or 60) then
			return
		end
		local prio = ELEPHANT_VOICE[kind]
		local v = snd.voice
		-- (cutting in over its own voice: the old one is gone in 0.06 s and the new one starts right after it)
		local wait = 0
		if prio and now < v.untilT + 0.1 then
			if v.snd and prio > (ELEPHANT_VOICE[v.kind] or 0) then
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
	function snd.later(delay, kind, volMul)
		table.insert(snd.queue, { t = now + delay, kind = kind, vol = volMul })
	end
	-- once a frame: what's due; the scream when hit; rumbles to the herd now and then; heavy feet charging
	snd.CALM = { stand = true, feed = true, walk = true, drink = true, line = true, dust = true, rest = true }
	function snd.update()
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
		if snd.CALM[state] and action ~= "sleep" and now >= snd.nextRumble then
			snd.nextRumble = now + rng:NextNumber(25, 60)
			snd.play("rumble", rng:NextNumber(0.8, 1))
		end
		if (state == "charge" or state == "mock") and action == "run" and speed > 3 and now >= snd.nextStomp then
			snd.nextStomp = now + math.clamp(3.2 / speed, 0.32, 0.8)
			snd.play("stomp", state == "charge" and 1 or 0.8)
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

	-- ============================================================================================
	-- bull or cow: its gaits (ground covered by each clip at rate 1, measured on the planted feet) and its bones
	-- ============================================================================================
	local BULL = not BODY.female
	local WALK_GROUND = BULL and 4.0 or 5.6
	local RUN_GROUND = BULL and 20.1 or 20.7
	local WALK_MAX = BULL and 2.4 or 1.75
	local RUN_MAX = 1.65
	local BONES = BULL and {
		trunk = { "Trunk1_M", "Trunk2_M", "Trunk3_M", "Trunk4_M" },
		ears = { L = "Ear1_L", R = "Ear1_R" },
		neck = { "Neck_M" },
		hitHead = { "Head_M", "Jaw_M", "Trunk1_M", "Trunk2_M", "Trunk3_M" },
	} or {
		trunk = { "Trunk_M", "Trunk_1_M", "Trunk_2_M", "Trunk_3_M", "Trunk_4_M", "Trunk_5_M" },
		ears = { L = "Ear_L", R = "Ear_R" },
		neck = { "Neck_M", "Neck1_M", "Neck2_M", "Neck3_M", "Neck4_M" },
		hitHead = { "Head_M", "JawEnd_M", "Trunk_M", "Trunk_2_M", "Trunk_3_M" },
	}
	-- its trunk kept natural whatever is layered on it (the clip, the display / tuck, the sniff, the sway): no joint turned
	-- about its own length (the turn is passed on down, so it keeps its shape) and none bent further than its skin takes -
	-- past that the trunk pinched thin at one joint
	do
		local lims = BULL and { Trunk1_M = 40, Trunk2_M = 50, Trunk3_M = 60, Trunk4_M = 55 }
			or { Trunk_M = 15, Trunk_1_M = 25, Trunk_2_M = 40, Trunk_3_M = 80, Trunk_4_M = 85, Trunk_5_M = 75 }
		local chain = {}
		local list = BONES.trunk
		for i, n in ipairs(list) do
			local nx = list[i + 1] or (BULL and "Trunk5_M" or "Trunk_8_M")
			if allBones[n] and allBones[nx] then
				local c = allBones[nx].CFrame
				table.insert(chain, { n, nx, c.Position.Unit, c.Rotation, math.rad(lims[n] or 60) })
			end
		end
		local last = chain[#chain]
		local tipAxis = last and (last[4]:Inverse() * allBones[last[2]].CFrame.Position.Unit)
		local function split(T, d)
			local ax, ang = T:ToAxisAngle()
			local s = math.sin(ang / 2)
			local x, y, z, w = ax.X * s, ax.Y * s, ax.Z * s, math.cos(ang / 2)
			local p = x * d.X + y * d.Y + z * d.Z
			local m = math.sqrt(p * p + w * w)
			if m < 1e-6 then
				return T.Rotation, CFrame.new()
			end
			local tw = CFrame.new(0, 0, 0, d.X * p / m, d.Y * p / m, d.Z * p / m, w / m)
			return T.Rotation * tw:Inverse(), tw
		end
		function BONES.shapeTrunk(pose)
			for _, j in ipairs(chain) do
				local T = pose[j[1]]
				if T then
					local swing, tw = split(T, j[3])
					local sax, sang = swing:ToAxisAngle()
					if sang > math.pi then
						sang = 2 * math.pi - sang
						sax = -sax
					end
					if sang > j[5] then
						swing = CFrame.fromAxisAngle(sax, j[5])
					end
					pose[j[1]] = CFrame.new(T.Position) * swing
					pose[j[2]] = (j[4]:Inverse() * tw * j[4]) * (pose[j[2]] or CFrame.new())
				end
			end
			-- (the tip end: its turn dropped)
			if last and pose[last[2]] then
				local T = pose[last[2]]
				pose[last[2]] = CFrame.new(T.Position) * (split(T, tipAxis))
			end
		end
	end
	me.bull = BULL
	me.len = BODY.len
	me.w = BODY.w
	me.home0 = home
	local zoneK = BULL and BULL_ZONE or 1

	-- players bump into its body (on its feet: its rump to its chest, as wide as its body, from below the ground - BODY.sink
	-- studs, so no edge is ever off the ground - to its back; its head stays free to walk under, as you see it; lying on
	-- its side: its body along the ground): a box, this client only, always solid, standing upright
	BODY.boxLen = BODY.len
	BODY.boxZ = (BODY.rump - BODY.nose) / 2
	BODY.sink = 4.5
	local colIndex
	do
		local box = Instance.new("Part")
		box.Name = "ElephantCollider"
		box.Size = Vector3.new(BODY.w, BODY.h + BODY.sink, BODY.boxLen)
		box.Transparency = 1
		box.Anchored = true
		box.CanQuery = false
		box.CanTouch = false
		box.CastShadow = false
		box.CFrame = groundFrame * CFrame.new(0, (BODY.h - BODY.sink) / 2, BODY.boxZ)
		box.Parent = model
		table.insert(parts, box)
		table.insert(offsets, CFrame.new(0, (BODY.h - BODY.sink) / 2, BODY.boxZ))
		colIndex = #parts
		root.CanCollide = false
		solid = box
	end
	local function setCollider(lying)
		if lying then
			solid.Size = Vector3.new(BODY.h * 0.55, BODY.w * 0.9, BODY.len)
			offsets[colIndex] = CFrame.new(BODY.h * 0.05, BODY.w * 0.45, 0)
		else
			solid.Size = Vector3.new(BODY.w, BODY.h + BODY.sink, BODY.boxLen)
			offsets[colIndex] = CFrame.new(0, (BODY.h - BODY.sink) / 2, BODY.boxZ)
		end
	end

	-- ============================================================================================
	-- its posture: standing, or lying flat on its side. Lying down: its hind end down first (kneeling on its hind knees),
	-- then its front (kneeling on its front knees), then it rolls onto its side; getting up is the same backwards (rolls up
	-- onto its knees, front end up first, then its hind end)
	-- ============================================================================================
	local posture = "stand"
	local trans = { list = nil, i = 1, after = nil }
	local function runTrans(list, after, label, startT)
		setState("trans", label)
		trans.list, trans.i, trans.after = list, 1, after
		local s = list[1]
		playClip(s[1], s[2], 0.4, startT or (s[2] < 0 and clips[s[1]].length or 0))
	end
	local function toStand(fast, after)
		if state == "trans" and trans.list and trans.list[trans.i] then
			local s = trans.list[trans.i]
			if s[3] == "stand" then
				trans.list, trans.i, trans.after = { s }, 1, after
				return
			end
			-- (on its way down: back up from where it's got to)
			runTrans({ { s[1], -math.abs(s[2]) * (fast and 1.8 or 1.1), "stand" } }, after, "up", anim.t)
			return
		end
		if posture == "stand" then
			after()
			return
		end
		runTrans({ { "LieDown", fast and -1.8 or -1, "stand" } }, after, "up")
	end
	local function toLie(after)
		if posture == "lie" then
			after()
			return
		end
		toStand(false, function()
			runTrans({ { "LieDown", 1, "lie" } }, after, "liedown")
		end)
	end

	-- ============================================================================================
	-- its herd: the elephants put down within HERD_LINK of it (the same on every elephant of it). The lead cow (the first
	-- cow; with no cow, the first bull) decides where the herd goes. Their range: a RANGE x RANGE square round the middle
	-- of where they were put
	-- ============================================================================================
	local H = {}
	function H.list()
		local list = {}
		for _, o in ipairs(herd) do
			if o.model.Parent and o.home0 and flatDist(o.home0, me.home0) < HERD_LINK then
				table.insert(list, o)
			end
		end
		return list
	end
	function H.leader()
		local list = H.list()
		for _, o in ipairs(list) do
			if not o.bull then
				return o
			end
		end
		return list[1] or me
	end
	local rangeAttr = model:GetAttribute("Range")
	H.half = ((typeof(rangeAttr) == "number" and rangeAttr > 20) and rangeAttr or RANGE) / 2
	function H.centre()
		local c, n = Vector3.zero, 0
		for _, o in ipairs(H.list()) do
			c += o.home0
			n += 1
		end
		return n > 0 and c / n or home
	end
	-- (how far a point is outside the range square: 0 inside)
	function H.outside(p)
		local c = H.centre()
		local dx = math.max(0, math.abs(p.X - c.X) - H.half)
		local dz = math.max(0, math.abs(p.Z - c.Z) - H.half)
		return math.sqrt(dx * dx + dz * dz)
	end
	function H.inside(p, margin)
		local c = H.centre()
		return math.abs(p.X - c.X) <= H.half - (margin or 0) and math.abs(p.Z - c.Z) <= H.half - (margin or 0)
	end
	-- the herd's alarm: one of them hit (or one charging for real) - the others that know of it come too
	local function raiseAlarm(player, kind)
		table.insert(alarms, { pos = position, player = player, t = now, by = me, herdC = H.centre(), kind = kind })
	end

	-- ============================================================================================
	-- its walk map (shared by the herd): a NAV.STEP grid of firm, dry, not-too-steep ground over its range and a margin
	-- round it - not the lake, not the drop to the baseplate under the island, not where a trunk or a rock stands within
	-- its body's reach - and A* over it. Its walks follow it; its goals (where the herd goes next, where it goes off to)
	-- are picked from the ground it can reach on it
	-- ============================================================================================
	local NAV = { STEP = 4 }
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
	NAV.over = OverlapParams.new()
	NAV.over.FilterType = Enum.RaycastFilterType.Exclude
	NAV.over.RespectCanCollide = true
	NAV.CHUNK = 100
	function NAV.shared()
		local c = H.centre()
		local key = "nav" .. math.floor(c.X / 20) .. "," .. math.floor(c.Z / 20)
		local s = placeCache[key]
		if not s then
			s = { origin = c, R = math.floor((H.half + 40) / NAV.STEP) }
			placeCache[key] = s
		end
		return s
	end
	function NAV.key(ix, iz)
		return ix * 4096 + iz
	end
	function NAV.cell(p)
		local o = NAV.shared().origin
		return math.floor((p.X - o.X) / NAV.STEP + 0.5), math.floor((p.Z - o.Z) / NAV.STEP + 0.5)
	end
	function NAV.pos(ix, iz, y)
		local o = NAV.shared().origin
		return Vector3.new(o.X + ix * NAV.STEP, y or 0, o.Z + iz * NAV.STEP)
	end
	function NAV.wetAt(x, z, gy)
		local o = NAV.shared().origin
		local w = workspace:Raycast(Vector3.new(x, o.Y + 60, z), Vector3.new(0, -100, 0), NAV.wet)
		return w and w.Material == Enum.Material.Water and w.Position.Y - gy > 1.5
	end
	-- (a trunk, a rock within its body's reach of the cell - level rays across it at its knees and its body, only where
	-- something stands near at all; the ground not counted)
	function NAV.solidAt(x, y, z)
		if #workspace:GetPartBoundsInBox(CFrame.new(x, y + 6, z), Vector3.new(8, 8, 8), NAV.over) == 0 then
			return false
		end
		for _, h in ipairs({ 3, 8 }) do
			for k = 0, 7 do
				local d = rotateFlat(Vector3.xAxis, k * math.pi / 4)
				if workspace:Raycast(Vector3.new(x, y + h, z) - d * 4, d * 8, NAV.solid) then
					return true
				end
			end
		end
		return false
	end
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
	function NAV.build(s)
		local grid = {}
		local ignore = { workspace.Terrain }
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
		local o = s.origin
		local count = 0
		for ix = -s.R, s.R do
			for iz = -s.R, s.R do
				local p = Vector3.new(o.X + ix * NAV.STEP, 0, o.Z + iz * NAV.STEP)
				local g = workspace:Raycast(Vector3.new(p.X, o.Y + 60, p.Z), Vector3.new(0, -100, 0), NAV.dry)
				if g and g.Normal.Y > 0.55 and g.Position.Y > o.Y - 14 then
					local y = g.Position.Y
					if not (NAV.wetAt(p.X, p.Z, y) or NAV.wetAt(p.X + 3, p.Z, y) or NAV.wetAt(p.X - 3, p.Z, y) or NAV.wetAt(p.X, p.Z + 3, y) or NAV.wetAt(p.X, p.Z - 3, y)) and not NAV.roughAt(p.X, y, p.Z) and not NAV.solidAt(p.X, y, p.Z) then
						grid[NAV.key(ix, iz)] = y
					end
				end
				count += 1
				if count % NAV.CHUNK == 0 then
					task.wait() -- (survey)
				end
			end
		end
		s.grid = grid
	end
	function NAV.ready()
		local s = NAV.shared()
		if s.grid then
			return s.grid
		end
		if not s.building then
			s.building = true
			task.spawn(NAV.build, s)
		end
		return nil
	end
	function NAV.snap(p)
		local grid = NAV.ready()
		if not grid then
			return nil
		end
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
		local grid = NAV.shared().grid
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
	function NAV.path(came, cellOf, k)
		local grid = NAV.shared().grid
		local pts = {}
		while k do
			local c = cellOf[k]
			table.insert(pts, 1, NAV.pos(c[1], c[2], grid[k]))
			k = came[k]
		end
		return pts
	end
	-- straight from a to b over good ground on the map (no gap, no step bigger than its stride)
	function NAV.lineOk(a, b)
		local grid = NAV.shared().grid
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
		local came, cellOf = NAV.spread(sx, sz, 600, function(k)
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
	-- the best ground it can reach within maxCost cells, by score(point, cost) (nil: none / no map)
	function NAV.pick(maxCost, score)
		if not NAV.ready() then
			return nil
		end
		local sx, sz = NAV.snap(position)
		if not sx then
			return nil
		end
		local grid = NAV.shared().grid
		local best, bestScore = nil, -math.huge
		NAV.spread(sx, sz, maxCost, function(k, ix, iz, c)
			local s = score(NAV.pos(ix, iz, grid[k]), c * NAV.STEP)
			if s and s > bestScore then
				best, bestScore = NAV.pos(ix, iz, grid[k]), s
			end
		end)
		return best
	end
	-- its routes: over its walk map when it has one; pathfinding otherwise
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
	task.delay(rng:NextNumber(1.5, 2.5), NAV.ready)

	-- ============================================================================================
	-- its drinking places: along the water's edge in (or near) its range, found once for the herd - a dry, level spot a
	-- step back from the edge, facing the water, a body width or so apart (so they drink side by side)
	-- ============================================================================================
	local function surveyWater()
		local c = H.centre()
		local key = "water" .. math.floor(c.X / 20) .. "," .. math.floor(c.Z / 20)
		local shared = placeCache[key]
		if shared then
			while not shared.done do
				task.wait(0.5)
			end
			sites.water = shared.list
			return
		end
		shared = { list = {} }
		placeCache[key] = shared
		local R = H.half + 40
		local cells = {}
		local count = 0
		for x = -R, R, 4 do
			for z = -R, R, 4 do
				local p = Vector3.new(c.X + x, 0, c.Z + z)
				local w = workspace:Raycast(Vector3.new(p.X, c.Y + 50, p.Z), Vector3.new(0, -100, 0), NAV.wet)
				if w then
					if w.Material == Enum.Material.Water then
						local bottom = workspace:Raycast(Vector3.new(p.X, w.Position.Y, p.Z), Vector3.new(0, -40, 0), NAV.dry)
						if w.Position.Y > c.Y - 14 and (not bottom or w.Position.Y - bottom.Position.Y > 0.4) then
							cells[x .. "," .. z] = { wet = true, y = w.Position.Y }
						end
					elseif w.Normal.Y > 0.8 then
						cells[x .. "," .. z] = { wet = false, y = w.Position.Y }
					end
				end
				count += 1
				if count % 150 == 0 then
					task.wait() -- (survey)
				end
			end
		end
		local list = {}
		for x = -R, R, 4 do
			for z = -R, R, 4 do
				local cw = cells[x .. "," .. z]
				if cw and cw.wet then
					for _, d in ipairs({ { 4, 0 }, { -4, 0 }, { 0, 4 }, { 0, -4 } }) do
						local cd = cells[(x + d[1]) .. "," .. (z + d[2])]
						-- (dry, level ground right at the water: the bank it drinks from)
						if cd and not cd.wet and math.abs(cd.y - cw.y) < 2.5 then
							local out = Vector3.new(d[1], 0, d[2]).Unit
							local stand = Vector3.new(c.X + x + d[1], cd.y, c.Z + z + d[2]) + out * 2.5
							local g = workspace:Raycast(stand + Vector3.new(0, 10, 0), Vector3.new(0, -20, 0), NAV.wet)
							if g and g.Material ~= Enum.Material.Water and g.Normal.Y > 0.75 and H.outside(stand) < 40 then
								local free = true
								for _, s in ipairs(list) do
									if flatDist(s.stand, stand) < 9 then
										free = false
										break
									end
								end
								if free and #list < 30 then
									table.insert(list, { stand = Vector3.new(stand.X, g.Position.Y, stand.Z), facing = -out, water = Vector3.new(c.X + x, cw.y, c.Z + z) })
								end
							end
						end
					end
				end
			end
		end
		shared.list = list
		shared.done = true
		sites.water = list
	end
	task.delay(rng:NextNumber(1.5, 2.5), surveyWater)
	-- a drinking spot: near it, free (each one claims its own)
	local function claim(s)
		if me.spot and me.spot.by == me then
			me.spot.by = nil
		end
		me.spot = s
		if s then
			s.by = me
		end
	end
	local function pickWater(near)
		local best, bestD = nil, math.huge
		for _, s in ipairs(sites.water or {}) do
			if not s.by or s.by == me or not s.by.model.Parent or s.by.spot ~= s then
				local d = flatDist(s.stand, near or position)
				if d < bestD then
					best, bestD = s, d
				end
			end
		end
		return best
	end

	-- ============================================================================================
	-- the line: the leader's trail (where it has walked, every couple of studs); the others follow it, each a body length
	-- and a bit behind the one in front
	-- ============================================================================================
	local LINE = { gapK = FILE_GAP }
	function LINE.record()
		local tr = me.trail
		if not tr then
			return
		end
		local last = tr.pts[#tr.pts]
		local d = flatDist(position, last)
		if d > 2 then
			table.insert(tr.pts, position)
			table.insert(tr.len, tr.len[#tr.len] + d)
		end
	end
	-- the point on a trail at distance s along it
	function LINE.at(tr, s)
		if s <= 0 then
			return tr.pts[1]
		end
		for i = 2, #tr.pts do
			if tr.len[i] >= s then
				local a, b = tr.len[i - 1], tr.len[i]
				return tr.pts[i - 1]:Lerp(tr.pts[i], (s - a) / math.max(b - a, 1e-3))
			end
		end
		return tr.pts[#tr.pts]
	end
	-- the leader sets off: its trail starts here; the others take their places behind it, nearest first
	function LINE.start(goal)
		me.trail = { pts = { position }, len = { 0 }, goal = goal, t = now, id = rng:NextInteger(1, 1e9) }
		local others = {}
		for _, o in ipairs(H.list()) do
			if o ~= me then
				table.insert(others, o)
			end
		end
		table.sort(others, function(a, b)
			return flatDist(a.pos, position) < flatDist(b.pos, position)
		end)
		local back = 0
		local prev = me
		for i, o in ipairs(others) do
			back += prev.len / 2 + o.len / 2 + FILE_GAP
			o.lineCall = { by = me, trail = me.trail, back = back, rank = i, t = now + 0.5 + i * rng:NextNumber(0.6, 1.2) }
			prev = o
		end
	end

	-- ============================================================================================
	-- what it does
	-- ============================================================================================
	local T = {}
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
	end
	local function startStand(t)
		setState("stand", "look")
		actionLeft = t or rng:NextNumber(4, 10)
		me.idleClip = "Idle"
		playClip("Idle", 1, 0.5)
	end
	-- feeding: the trunk at the grass, a slow step on now and then
	local function startFeed(t)
		setState("feed", "eat")
		boutLeft = t or rng:NextNumber(40, 100)
		actionLeft = rng:NextNumber(8, 20)
		me.idleClip = "Feed"
		playClip("Feed", rng:NextNumber(0.85, 1.1), 0.6, rng:NextNumber(0, 4))
	end
	-- resting on its feet: head low, trunk hanging, ears going slowly
	local function startRest(t)
		setState("rest", isNight() and "sleep" or "doze")
		boutLeft = t or rng:NextNumber(30, 70)
		me.idleClip = "Idle"
		playClip("Idle", 0.7, 0.8)
	end
	local function startDust()
		setState("dust", "throw")
		boutLeft = rng:NextNumber(8, 16)
		me.idleClip = "Dust"
		playClip("Dust", 1, 0.5)
	end
	local function startDrink(s)
		setState("drink", "look")
		actionLeft = rng:NextNumber(1.5, 3)
		boutLeft = rng:NextNumber(20, 45)
		me.idleClip = "Idle"
		playClip("Idle", 1, 0.5)
	end
	local function startLie()
		toLie(function()
			setState("lie", "sleep")
			boutLeft = rng:NextNumber(150, 300)
			playClip("Lie", 1, 0.5)
		end)
	end

	-- where the herd goes next (the leader): somewhere else in its range it can reach - a good way off, not hard by the
	-- edge; to the water when they're thirsty; away from someone it's been scared off by
	function H.trip(kind, from)
		local c = H.centre()
		local goal
		if kind == "water" then
			local s = pickWater(position)
			if s then
				goal = s.stand + s.facing * -(me.len * 0.4)
			end
		elseif kind == "away" and from then
			goal = NAV.pick(H.half * 1.2 / NAV.STEP, function(p, cost)
				local out = H.outside(p)
				if out > 10 then
					return nil
				end
				return math.min(flatDist(p, from), 90) - cost * 0.15 - out * 3
			end)
		else
			local want = rng:NextNumber(35, H.half * 1.2)
			local dir = rotateFlat(Vector3.xAxis, rng:NextNumber(0, 6.28))
			goal = NAV.pick(H.half * 2 / NAV.STEP, function(p, cost)
				if not H.inside(p, 12) then
					return nil
				end
				local d = flatDist(p, position)
				return -math.abs(d - want) + flatOf(p - position):Dot(dir) * 15 + rng:NextNumber(0, 6)
			end)
		end
		if not goal then
			-- (no map yet: a straight way it can walk)
			local toward = H.inside(position, 20) and rotateFlat(Vector3.xAxis, rng:NextNumber(0, 6.28)) or flatOf(c - position)
			if kind == "away" and from then
				toward = flatOf(position - from)
			end
			goal = findGoal(toward, rng:NextNumber(30, 60), 12)
		end
		return goal
	end

	-- next thing to do: the leader - travel, feed, rest, dust, drink; the others - mostly what the leader's doing, near it
	local function nextActivity()
		if isNight() then
			-- (night: they sleep - lying flat on their side most of it, now and then up on their feet dozing a while; the
			-- herd lies down together - one of them lying, the others mostly too)
			local others = false
			for _, o in ipairs(H.list()) do
				if o ~= me and (o.state == "lie" or (o.state == "trans" and o.activity == "lie")) then
					others = true
				end
			end
			return (rng:NextNumber() < (others and 0.9 or 0.65) and now - (me.upT or -1e9) > 40) and "lie" or "rest"
		end
		local lead = H.leader()
		local thirsty = (me.thirst or 0) > 1 and sites.water and #sites.water > 0
		if lead == me then
			-- (not off somewhere while one of the herd is busy with someone or got left behind: it waits for them)
			local waiting = false
			for _, o in ipairs(H.list()) do
				if o ~= me and (o.state == "alert" or o.state == "warn" or o.state == "mock" or o.state == "charge" or o.state == "scared" or o.state == "victory" or (o.pos and flatDist(o.pos, position) > SPACING + 30)) then
					waiting = true
				end
			end
			local w = {
				travel = (me.activity == "travel" or waiting) and 0 or 0.45,
				feed = (me.activity == "feed") and 0.12 or 0.35,
				rest = (me.activity == "rest") and 0 or 0.14,
				dust = (now - (me.dustT or -1e9) < 240) and 0 or 0.07,
				water = (thirsty and not waiting) and 0.9 or 0,
			}
			local order = { "travel", "feed", "rest", "dust", "water" }
			local total = 0
			for _, k in ipairs(order) do
				total += w[k]
			end
			local r = rng:NextNumber(0, total)
			for _, k in ipairs(order) do
				r -= w[k]
				if r <= 0 then
					return k
				end
			end
			return "feed"
		end
		-- (a follower: along with the leader)
		if lead.state == "drink" or (lead.state == "walk" and lead.activity == "water") then
			return "drinkToo"
		end
		if lead.state == "rest" then
			return rng:NextNumber() < 0.8 and "restNear" or "feedNear"
		end
		if (now - (me.dustT or -1e9) > 300) and rng:NextNumber() < 0.08 then
			return "dust"
		end
		return rng:NextNumber() < 0.85 and "feedNear" or "restNear"
	end
	-- a spot near the leader for it (keeping its distance from the others)
	local function nearLeaderSpot()
		local lead = H.leader()
		if lead == me then
			return nil
		end
		for _ = 1, 10 do
			local far = math.max(SPACING, (me.len + lead.len) * 0.5 + 2)
			local off = rotateFlat(Vector3.xAxis, rng:NextNumber(0, 6.28)) * rng:NextNumber(far, far + 14)
			local p = lead.pos + off
			local ok = H.inside(p, 4)
			for _, o in ipairs(H.list()) do
				if o ~= me and flatDist(o.pos, p) < math.max(SPACING, (me.len + (o.len or me.len)) * 0.5 + 2) then
					ok = false
				end
			end
			if ok then
				local g = groundAt(p.X, p.Z, lead.pos.Y)
				if g then
					return Vector3.new(p.X, g, p.Z)
				end
			end
		end
		return nil
	end
	local function begin(kind)
		me.activity = kind
		if kind == "lie" then
			me.layT = now
			startLie()
		elseif kind == "rest" then
			toStand(false, function()
				startRest()
			end)
		elseif kind == "dust" then
			me.dustT = now
			toStand(false, startDust)
		elseif kind == "feed" then
			toStand(false, function()
				startFeed()
			end)
		elseif kind == "travel" or kind == "water" then
			local goal = H.trip(kind)
			if not goal then
				toStand(false, function()
					startFeed(rng:NextNumber(20, 40))
				end)
				return
			end
			me.activity = kind == "water" and "water" or "travel"
			toStand(false, function()
				LINE.start(goal)
				startWalk(goal, WALK_SPEED, "trip", true)
			end)
		elseif kind == "drinkToo" then
			local s = pickWater(H.leader().pos)
			if s then
				claim(s)
				me.activity = "water"
				toStand(false, function()
					startWalk(s.stand, WALK_SPEED, "water", true)
				end)
			else
				begin("feedNear")
			end
		elseif kind == "feedNear" or kind == "restNear" then
			local spot = nearLeaderSpot()
			local lead = H.leader()
			if spot and flatDist(spot, position) > 6 and (lead == me or flatDist(lead.pos, position) > SPACING + 16) then
				me.activity = kind
				toStand(false, function()
					startWalk(spot, WALK_SPEED, kind, true)
				end)
			else
				toStand(false, function()
					if kind == "restNear" then
						startRest()
					else
						startFeed()
					end
				end)
			end
		else
			startStand()
		end
	end
	-- at the end of a walk
	local function onArrive(kind)
		if kind == "trip" then
			me.trail = nil
			if me.activity == "water" then
				local s = pickWater(position)
				if s and flatDist(s.stand, position) < 30 then
					claim(s)
					startWalk(s.stand, WALK_SPEED, "water", true)
					return
				end
			end
			startFeed()
		elseif kind == "water" then
			local s = me.spot
			if s and flatDist(s.stand, position) < 6 then
				startDrink(s)
			else
				claim(nil)
				startFeed(rng:NextNumber(20, 50))
			end
		elseif kind == "line" then
			-- (led to the water: it drinks too)
			if H.leader().activity == "water" then
				begin("drinkToo")
			else
				startFeed()
			end
		elseif kind == "restNear" then
			startRest()
		elseif kind == "feedNear" then
			startFeed()
		elseif kind == "back" then
			startFeed(rng:NextNumber(30, 70))
		else
			startStand()
		end
	end

	-- ============================================================================================
	-- people: alert -> warning -> mock charge -> (scared off | the real charge); chased if you run. T.p = the player it's
	-- dealing with
	-- ============================================================================================
	me.leaveBe = setmetatable({}, { __mode = "k" })
	-- (someone it faced who kept their distance: how far off they were when it went back to what it was doing)
	me.calm = setmetatable({}, { __mode = "k" })
	function T.reachable(pos)
		-- (not up on a rock out of its reach, not out in deep water)
		local g = groundAt(pos.X, pos.Z, pos.Y)
		if not g or pos.Y - g > 6 then
			return false
		end
		if math.abs(g - position.Y) > 8 then
			return false
		end
		return waterDepth(pos.X, pos.Z, pos.Y, g) < 3.5
	end
	function T.begin(p, stage)
		me.idleClip = "Idle"
		T.player, T.root, T.character = p.player, p.root, p.character
		T.stage = stage
		T.t0 = now
		T.spdHist = {}
		claim(nil)
		me.activity = "threat"
		me.trail = nil
	end
	function T.clear()
		T.lastPlayer = T.player
		T.player, T.root, T.character, T.stage = nil, nil, nil, nil
		me.threatOf = nil
	end
	local function startAlert(p)
		T.begin(p, "alert")
		toStand(true, function()
			setState("alert", "face")
			snd.play("rumble", 1.2)
			me.idleClip = "Idle"
			playClip("Idle", 1, 0.5)
		end)
	end
	local function startWarn(p)
		T.begin(p, "warn")
		T.warnT = 0
		toStand(true, function()
			-- (a trumpet - not every time it squares up again)
			if now - (T.trumpetT or -1e9) > 12 then
				T.trumpetT = now
				setState("warn", "trumpet")
				playClip("Trumpet", 1, 0.5, 0)
				snd.later(0.45, "trumpet")
			else
				setState("warn", "display")
				snd.play("snort")
				actionLeft = rng:NextNumber(0.5, 1.2)
				playClip("Idle", 1, 0.4)
			end
		end)
	end
	local function startMock(p)
		T.begin(p, "mock")
		T.mockFrom = position
		T.maxSpd, T.maxApp = 0, -99
		raiseAlarm(p.player, "mock")
		toStand(true, function()
			setState("mock", "run")
			snd.play("trumpet", 1.15)
			playClip("Run", 1, 0.25)
		end)
	end
	local function startCharge(p, why)
		local again = T.stage == "charge" and T.player == p.player
		T.begin(p, "charge")
		if not again then
			T.chargeT0 = now
			T.rams = 0
		end
		T.why = why
		hitSent = false
		raiseAlarm(p.player, "charge")
		toStand(true, function()
			setState("charge", "run")
			playClip("Run", 1, 0.2)
		end)
	end
	-- scared off (stood up to): shakes its head, backs off a few steps, then goes - taking the herd away from them
	local function startScared(p)
		me.leaveBe[p.player] = now + LEAVE_BE
		T.stage = "scared"
		me.shake = 1.2
		snd.play("snort")
		setState("scared", "back")
		actionLeft = rng:NextNumber(2, 3.2)
		playClip("Walk", -0.6, 0.4)
		me.scaredFrom = p.root.Position
	end
	-- done with them: back to the herd (a little way off, looking back)
	local function endThreat(trumpet)
		local from = T.root and T.root.Position
		if not trumpet and T.player and T.stage == "alert" and from then
			me.calm[T.player] = { t = now, d = flatDist(from, position) }
		end
		T.clear()
		me.activity = "back"
		if trumpet then
			if T.lastPlayer then
				me.leaveBe[T.lastPlayer] = now + LEAVE_BE * 0.5
			end
			setState("victory", "trumpet")
			playClip("Trumpet", 1, 0.5, 0)
			snd.later(0.45, "trumpet")
			me.victoryFrom = from
			return
		end
		local lead = H.leader()
		if lead ~= me and flatDist(lead.pos, position) > SPACING + 26 then
			local spot = nearLeaderSpot()
			if spot then
				startWalk(spot, WALK_SPEED, "back", true)
				return
			end
		end
		startFeed(rng:NextNumber(30, 70))
	end
	-- a hit: only the player it's attacking, and only from the client that player plays on
	local function sendHit(kind, dir)
		if hitSent then
			return
		end
		hitSent = true
		snd.play("strike", 1.3)
		if T.player == localPlayer then
			shakeTrauma = math.min(1, shakeTrauma + 1)
			if strikeRemote and strikeRemote:IsA("RemoteEvent") then
				-- (not through a wall / gate someone built - BuildCover, 2026-12-01)
				if require(game:GetService("ReplicatedStorage"):WaitForChild("BuildCover")).clear(position) then
					strikeRemote:FireServer(kind, dir)
				end
			end
		elseif T.player and T.player:IsA("Player") then
			-- (UPDATE 140: another player's - their own screen sends it, AnimalSync)
			if strikeRemote and strikeRemote:IsA("RemoteEvent") and require(game:GetService("ReplicatedStorage"):WaitForChild("BuildCover")).clear(position) then
				AnimalSync.strike(T.player, strikeRemote, kind, dir)
			end
		elseif T.character and NpcThreats.isNpc(T.character) and require(game:GetService("ReplicatedStorage"):WaitForChild("BuildCover")).clear(position) then
			-- (a zombie / caveman: NpcThreats reports it - ElephantServer ram 55, capped 40)
			NpcThreats.hit(model, T.character, 40, position, 1.6)
		end
	end
	-- how close any of these bones come to the character's body
	local function reachOf(names, character)
		local r = math.huge
		for _, n in ipairs(names) do
			local b = allBones[n]
			if b then
				r = math.min(r, closestPartDistance(b.TransformedWorldCFrame.Position, character))
			end
		end
		return r
	end
	-- where something is against its body: in front of its middle, out to the side (signed: + = its right), height
	local function bodyRel(pos)
		local rel = pos - position
		return rel:Dot(facing), rel:Dot(facing:Cross(Vector3.yAxis)), rel.Y
	end
	local function coast(dt)
		speed = damp(speed, 0, speed > 8 and 2.5 or 5, dt)
		if speed > 0.15 and not moveFlat(facing, speed * dt) then
			speed = 0
		end
	end
	-- on the run: straight while the way is clear, else round by a route (asked again as it goes)
	local function runGo(goal, spd, dt)
		if route.nav and route.pts and route.goal and flatDist(route.goal, goal) < 8 then
			local wp = NAV.aim()
			if wp then
				local off = math.abs(signedAngle(facing, flatOf(wp - position)))
				local _, blocked = moveToward(wp, spd * math.clamp(1.2 - off * 0.75, 0.3, 1), dt, speed < 8 and TURN_CLOSE or TURN_RUN, true)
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
			if route.pts and route.goal and flatDist(route.goal, goal) < 8 and not route.nav then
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
		local _, blocked = moveToward(goal, spd, dt, speed < 8 and TURN_CLOSE or TURN_RUN, true)
		return blocked
	end

	-- ============================================================================================
	-- the per-frame update
	-- ============================================================================================
	local function update(dt)
		dt = math.min(dt, 0.35)
		me.frameDt = dt
		if not me.turnedLast then
			me.turnVel = damp(me.turnVel, 0, 5, dt)
		end
		me.turnedLast = false
		clock += dt
		stateTime += dt
		local animDt = dt
		lookWGoal = 0
		local near = playersNear(position, SMELL_DOWN + 10)
		local closest = near[1]
		local p = sense(near, dt)
		me.thirst = (me.thirst or rng:NextNumber(0, 0.8)) + dt / 600
		local dispGoal, tuckGoal = 0, 0

		-- touching its legs or body (anywhere along it), it knows at once - them walking into it, or into it standing
		-- (not it brushing past someone as it turns away)
		if closest and not closest.ragdolled and ((closest.speed > 1.5 and closest.approach > 0.5) or (math.abs(speed) < 0.5 and (state == "feed" or state == "rest" or state == "stand" or state == "drink" or state == "dust" or state == "lie"))) then
			local rel = closest.root.Position - position
			local along = math.clamp(rel:Dot(facing), -BODY.rump, BODY.nose)
			if flatDist(closest.root.Position, position + facing * along) < BODY.w / 2 + 1.5 and rel.Y < BODY.h + 2 and rel.Y > -4 then
				aware[closest.player] = 1.5
				closest.aware, closest.how, closest.fresh = 1.5, "touch", true
				me.sensedAt[closest.player], me.sensedPos[closest.player] = now, closest.root.Position
				p = closest
			end
		end
		-- (the one it's dealing with, as they are now)
		local tp = nil
		if T.player then
			for _, c in ipairs(near) do
				if c.player == T.player then
					tp = c
				end
			end
		end

		-- ----- hit by a player's weapon: it charges them for real, and its herd comes too -----
		local untilNow = model:GetAttribute("AttackUntil")
		-- (shot from far off - this one or one of its kind near it: no charge - its new home is a new place away from the
		-- shooter, and it gets up and runs there, then carries on as usual - AnimalRelocate. Up close: as before)
		local relocSpot = Relocate.claim(model, position)
		if relocSpot then
			home = Vector3.new(relocSpot.X, math.min(relocSpot.Y, position.Y), relocSpot.Z) -- (the floor for its steps: the lower of the two - a higher new home froze it, 2026-11-29)
			me.reloc = { spot = relocSpot, from = position, at = now }
			T.clear() -- (no old charge carried into the next - 2026-11-29)
			toStand(true, function()
				startWalk(home, MOCK_SPEED, "relocate", false) -- (straight: the spot was picked with dry ground all the way)
			end)
		elseif not (me.reloc and now - me.reloc.at < 6) then
			-- (one of its herd set off for a new place and it didn't take it up itself - farther off than that, or not
			-- told: the herd never splits up - it goes too, keeping its place in the herd. 2026-11-27: one was shot, the
			-- others stayed)
			for _, o in ipairs(H.list()) do
				local r = o ~= me and o.reloc
				if r and not r.copy and now - r.at < 4 then
					home = Relocate.place(r.spot, r.from, position)
					me.reloc = { spot = home, from = position, at = now, copy = true }
					T.clear()
					toStand(true, function()
						startWalk(home, MOCK_SPEED, "relocate", false)
					end)
					break
				end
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
				me.leaveBe[attacker] = nil
				T.angry = now
				startCharge({ player = attacker, character = character, root = aroot }, "hit")
				tp = nil
				for _, c in ipairs(near) do
					if c.player == attacker then
						tp = c
					end
				end
			end
		end
		-- ----- the herd: one charging someone for real (or hit) - the others that are near come too; a cow's mock charge
		-- brings the other cows along -----
		if state ~= "charge" and posture == "stand" or state == "trans" then
			for _, a in ipairs(alarms) do
				if a.by ~= me and now - a.t < 3 and flatDist(a.herdC, H.centre()) < 1 and flatDist(a.pos, position) < HERD_LINK and not me.alarmSeen then
					local who = nil
					for _, c in ipairs(near) do
						if c.player == a.player then
							who = c
						end
					end
					if who and not who.ragdolled and T.reachable(who.root.Position) then
						if a.kind == "charge" and (a.by.state == "charge") and (T.angry and now - T.angry < 30 or a.by.angryHit) then
							me.alarmSeen = a
							startCharge(who, "herd")
						elseif a.kind == "mock" and not BULL and not a.by.bull and state ~= "mock" and flatDist(who.root.Position, position) < 45 then
							me.alarmSeen = a
							me.mockDelay = now + rng:NextNumber(0.4, 1.2)
							me.mockWho = who
						end
					end
				end
			end
		end
		for i = #alarms, 1, -1 do
			if now - alarms[i].t > 5 then
				table.remove(alarms, i)
			end
		end
		if me.alarmSeen and now - me.alarmSeen.t > 5 then
			me.alarmSeen = nil
		end
		if me.mockDelay and now > me.mockDelay then
			local who = me.mockWho
			me.mockDelay, me.mockWho = nil, nil
			if who and who.root.Parent and state ~= "mock" and state ~= "charge" then
				startMock(who)
			end
		end
		me.angryHit = T.angry ~= nil and now - T.angry < 30

		-- ----- people -----
		local engaged = state == "alert" or state == "warn" or state == "mock" or state == "charge" or state == "scared" or state == "victory"
		if not engaged and p and not p.ragdolled and p.fresh and p.aware >= 0.6 then
			local z = zoneK * (p.crouch and CROUCH_ZONE or 1)
			local d = math.max(0, p.dist - BODY.nose * 0.8)
			local be = me.leaveBe[p.player]
			-- (scared off them a while ago: it lets them be, unless they come right at it)
			local lettingBe = be and now < be and not (d < 4 and p.approach > 2)
			local reach = T.reachable(p.root.Position)
			if not lettingBe then
				if d < CLOSE and reach then
					-- (right up close - taken by surprise: a bull often goes for them at once, a cow mock charges)
					if BULL and rng:NextNumber() < BULL_CLOSE_REAL then
						startCharge(p, "close")
					else
						startMock(p)
					end
				elseif d < WARN * z then
					startWarn(p)
				elseif d < ALERT * z then
					-- (faced them a little while ago and they kept their distance: it keeps an eye on them and gets on with
					-- what it's doing - it squares up to them again only if they come on closer)
					local c = me.calm[p.player]
					if c and now - c.t < 60 and p.dist > c.d - 8 and p.approach < 4 then
						me.watching, me.watchT = p.root.Position, now
					else
						startAlert(p)
					end
				end
			end
		elseif not engaged and p and p.aware >= 0.2 and p.aware < 0.6 then
			-- (something it can't make out yet: it lifts its trunk that way to smell)
			me.watching, me.watchT = p.lastPos, now
			me.sniff = 1
		end
		-- (someone it's only just started on: as they are now)
		if T.player and (not tp or tp.player ~= T.player) then
			tp = nil
			for _, c in ipairs(near) do
				if c.player == T.player then
					tp = c
				end
			end
		end
		-- (the rest of the herd while one deals with someone: they bunch up, face it, ears out)
		if not engaged and posture == "stand" and state ~= "trans" then
			for _, o in ipairs(H.list()) do
				if o ~= me and (o.state == "warn" or o.state == "mock" or o.state == "charge") and o.threatPos and flatDist(o.pos, position) < HERD_LINK then
					me.watching, me.watchT = o.threatPos, now
					dispGoal = math.max(dispGoal, 0.5)
				end
			end
		end

		-- (left behind - after a chase, or it missed the herd moving off: it goes back to them, at a brisk walk)
		if not engaged and posture == "stand" and (state == "feed" or state == "rest" or state == "stand" or state == "dust") and now > (me.regroupAt or 0) then
			me.regroupAt = now + 2
			local lead = H.leader()
			if lead ~= me and flatDist(lead.pos, position) > SPACING + 30 then
				local spot = nearLeaderSpot()
				if spot then
					me.activity = "back"
					claim(nil)
					startWalk(spot, BRISK_SPEED * 0.8, "back", true)
				end
			end
		end

		-- ----- following the leader in a line -----
		local call = me.lineCall
		if call and now > call.t and not engaged and state ~= "trans" and posture == "stand" then
			if call.by.trail == call.trail and call.by.model.Parent then
				me.lineCall = nil
				me.line = call
				me.activity = "travel"
				claim(nil)
				setState("line", "follow")
				me.idleClip = "Idle"
			else
				me.lineCall = nil
			end
		end

		-- night: rest
		if isNight() and (state == "feed" or state == "dust" or state == "stand") then
			begin(nextActivity())
		end

		-- ============================================================================================
		-- states
		-- ============================================================================================
		if state == "trans" then
			speed = damp(speed, 0, 6, dt)
			if clipDone() then
				local s = trans.list[trans.i]
				posture = s[3]
				setCollider(posture == "lie")
				trans.i += 1
				local nxt = trans.list[trans.i]
				if nxt then
					playClip(nxt[1], nxt[2], 0.3, nxt[2] < 0 and clips[nxt[1]].length or 0)
				else
					local after = trans.after
					trans.after = nil
					if posture == "stand" then
						playClip("Idle", 1, 0.4)
					end
					after()
				end
			end
		elseif state == "stand" then
			coast(dt)
			actionLeft -= dt
			if math.noise(clock * 0.1, me.seed) > 0.3 then
				lookWGoal = 0.5
				lookYawGoal = math.noise(clock * 0.06, me.seed + 5) * 0.6
				lookPitchGoal = 0
			end
			if actionLeft <= 0 then
				begin(nextActivity())
			end
		elseif state == "feed" then
			boutLeft -= dt
			if action == "eat" then
				coast(dt)
				actionLeft -= dt
				if actionLeft <= 0 then
					-- (a few slow steps on to fresh grass, mostly the way it faces, keeping in its range and off the others)
					local dir = rotateFlat(facing, rng:NextNumber(-0.9, 0.9))
					if not H.inside(position + dir * 8, 6) then
						dir = flatOf(H.centre() - position)
					end
					local goal = findGoal(dir, rng:NextNumber(3, 7), 2)
					if goal then
						action = "step"
						target = goal
						stateTime = 0
					else
						actionLeft = rng:NextNumber(6, 14)
					end
				end
			else
				local arrived, blocked = moveToward(target, FEED_SPEED, dt, TURN_WALK, false)
				if arrived or (blocked and stateTime > 2.5) or stateTime > 8 then
					action = "eat"
					actionLeft = rng:NextNumber(8, 20)
					playClip("Feed", rng:NextNumber(0.85, 1.1), 0.6)
				end
			end
			if boutLeft <= 0 then
				begin(nextActivity())
			end
		elseif state == "rest" then
			coast(dt)
			boutLeft -= dt
			if boutLeft <= 0 then
				begin(nextActivity())
			elseif not isNight() and action == "sleep" then
				action = "doze"
			elseif isNight() and action == "doze" then
				action = "sleep"
			end
		elseif state == "dust" then
			coast(dt)
			boutLeft -= dt
			if boutLeft <= 0 then
				begin(nextActivity())
			end
		elseif state == "drink" then
			local s = me.spot
			speed = damp(speed, 0, 6, dt)
			if s then
				facing = turnToward(facing, s.facing, TURN_WALK * dt)
				local off = Vector3.new(s.stand.X - position.X, 0, s.stand.Z - position.Z)
				if off.Magnitude > 0.05 and off.Magnitude < 3 then
					moveFlat(off.Unit, math.min(off.Magnitude, dt))
				end
			end
			if action == "look" then
				actionLeft -= dt
				lookWGoal = 0.6
				lookYawGoal = math.sin(clock * 0.8) * 0.5
				if actionLeft <= 0 then
					action = "sip"
					me.idleClip = "Drink"
					playClip("Drink", rng:NextNumber(0.9, 1.1), 0.7)
				end
			else
				boutLeft -= dt
				me.thirst = math.max(0, me.thirst - dt / 25)
				if boutLeft <= 0 then
					claim(nil)
					me.thirst = 0
					-- (sometimes a shower after: water over its back)
					if rng:NextNumber() < 0.35 then
						me.dustT = now
						startDust()
					else
						begin(nextActivity())
					end
				end
			end
		elseif state == "lie" then
			speed = 0
			boutLeft -= dt
			if boutLeft <= 0 or not isNight() then
				me.upT = now
				toStand(false, function()
					startRest(rng:NextNumber(30, 80))
				end)
			end
		elseif state == "line" then
			-- following the trail: its place on it is "back" studs behind the leader
			local L = me.line
			local tr = L and L.trail
			if not L or not tr or not L.by.model.Parent then
				me.line = nil
				startFeed()
			else
				local lead = L.by
				local s = tr.len[#tr.len] + flatDist(lead.pos, tr.pts[#tr.pts]) - L.back
				local goal = LINE.at(tr, s)
				local d = flatDist(goal, position)
				me.lineLag = d
				local spd = math.clamp(WALK_SPEED + (d - 2) * 0.5, 0, WALK_SPEED * 1.3)
				if d > 1.2 then
					moveToward(goal, spd, dt, TURN_WALK, true)
				else
					speed = damp(speed, lead.trail == tr and math.min(speed, lead.speed or 0) or 0, 4, dt)
					if speed > 0.1 then
						moveFlat(facing, speed * dt)
					end
				end
				-- (the leader's there: it walks on to its own place, then stops)
				if lead.trail ~= tr and d < 2.5 then
					me.line = nil
					onArrive("line")
				elseif stateTime > 120 then
					me.line = nil
					onArrive("line")
				end
			end
		elseif state == "walk" then
			local spd = me.walkSpeed or WALK_SPEED
			if action == "trip" and me.trail then
				local lag = 0
				for _, o in ipairs(H.list()) do
					if o ~= me and o.lineCall and o.lineCall.trail == me.trail then
						-- (not in the line yet)
						lag = math.max(lag, 20)
					elseif o ~= me and o.line and o.line.trail == me.trail and o.lineLag then
						lag = math.max(lag, o.lineLag)
					end
				end
				spd *= math.clamp(1.15 - (lag - 6) / 22, 0.2, 1)
			end
			local goal = target
			local arrived, blocked = false, false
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
			if action == "trip" then
				LINE.record()
			end
			if action == "back" and me.victoryFrom then
				local rel = root.CFrame:VectorToObjectSpace(me.victoryFrom - position)
				lookWGoal = 0.6
				lookYawGoal = yawToward(rel, 0.6)
			end
			if blocked and route.pts then
				me.routeBlocked = (me.routeBlocked or 0) + dt
				if me.routeBlocked > 2.5 then
					route.pts = nil
					me.useRoute = false
				end
			end
			local left = flatDist(target, position)
			if left < me.walkBest - 0.5 then
				me.walkBest, me.walkBestT = left, now
			end
			if arrived or left < 2 or (blocked and stateTime > 8) or stateTime > 120 or now - me.walkBestT > 10 then
				onArrive(action)
			end
		elseif state == "alert" or state == "warn" then
			-- facing them: trunk up to smell, ears out; the warning: ears wide, head high, a trumpet, head shaking, kicking
			-- dust - then, if they don't go, the mock charge
			coast(dt)
			if not tp or not tp.root.Parent or (not tp.fresh and now - T.t0 > 6) then
				endThreat(false)
			else
				local z = zoneK * (tp.crouch and CROUCH_ZONE or 1)
				local d = math.max(0, tp.dist - BODY.nose * 0.8)
				local want = flatOf(tp.root.Position - position)
				facing = turnToward(facing, want, TURN_CLOSE * 0.6 * dt)
				me.threatPos = tp.root.Position
				me.watching, me.watchT = tp.root.Position, now
				local reach = T.reachable(tp.root.Position)
				local running = tp.speed > RUN_AWAY and tp.approach < -RUN_AWAY * 0.6
				local rushing = tp.approach > 12
				-- (scared off them, or done with them, a moment ago: it watches, unless they come right at it)
				local be = me.leaveBe[tp.player]
				if be and now < be and not (d < 4 and tp.approach > 2) then
					reach = false
				end
				-- (going away from it, a moment: it eases off)
				if tp.approach < -1.5 then
					T.awayT = (T.awayT or 0) + dt
				else
					T.awayT = 0
				end
				if d > ALERT * z * 1.15 then
					endThreat(false)
				elseif running and d < WARN * z * 1.2 and reach then
					-- (running from it: it chases)
					startCharge(tp, "run")
				elseif reach and ((d < MOCK * z * 0.75 and (state == "warn" and T.warnT > 1.3)) or d < CLOSE * 0.8 or (rushing and d < MOCK * z * 1.3) or tp.how == "touch") then
					if BULL and d < CLOSE and rng:NextNumber() < BULL_CLOSE_REAL then
						startCharge(tp, "close")
					else
						startMock(tp)
					end
				elseif state == "alert" then
					dispGoal = 0.55
					me.sniff = 1
					if ((d < WARN * z * 0.92 and stateTime > 1.2) or d < WARN * z * 0.7) and (T.awayT or 0) < 0.5 and reach then
						startWarn(tp)
					end
				else
					dispGoal = 1
					T.warnT += dt
					if action == "trumpet" and clipDone() then
						action = "display"
						actionLeft = rng:NextNumber(0.8, 1.6)
						playClip("Idle", 1, 0.4)
					elseif action == "display" then
						actionLeft -= dt
						if actionLeft <= 0 then
							-- (a shake of its head - no feet at them)
							me.shake = 1
							snd.play("snort", 0.85)
							actionLeft = rng:NextNumber(1, 2)
						end
					end
					if (T.awayT > 1.2 and d > MOCK * z) or d > WARN * z * 1.15 then
						-- (they're going: it watches them go)
						setState("alert", "face")
						T.stage = "alert"
						playClip("Idle", 1, 0.5)
					elseif reach and tp.approach > -1 and ((T.warnT > WARN_TIME * (BULL and 0.8 or 1) and d < MOCK * z * 1.25) or (T.warnT > WARN_TIME * 2.2 and d < WARN * z * 0.85) or (T.warnT > 14 and d < WARN * z)) then
						-- (they don't back off - coming on, or staying put close by: at them)
						startMock(tp)
					elseif T.warnT > 20 then
						-- (somewhere it can't get at them - out in the water, up on a rock - or it's let them be: it's had enough of
						-- them, and goes back to its herd)
						me.leaveBe[tp.player] = now + LEAVE_BE * 0.75
						endThreat(false)
					end
				end
			end
		elseif state == "mock" then
			-- the mock charge: at them, ears out, head high - stopping short; what they did meanwhile decides what's next
			dispGoal = 1
			if not tp or not tp.root.Parent then
				endThreat(false)
			else
				local d = tp.dist
				me.threatPos = tp.root.Position
				T.maxSpd = math.max(T.maxSpd * math.exp(-dt / 1.2), tp.speed)
				T.maxApp = math.max(T.maxApp * math.exp(-dt / 1.2), tp.approach)
				local stopAt = BODY.headFwd + MOCK_STOP * (BULL and 0.8 or 1)
				if action == "run" then
					runGo(tp.root.Position, MOCK_SPEED, dt)
					if d < stopAt + speed * 0.15 or flatDist(position, T.mockFrom) > 34 or stateTime > 4.5 then
						action = "stop"
						stateTime = 0
						-- (stopped short, head high, ears out - its feet stay down)
						playClip("Idle", 1, 0.3)
					end
					-- (running from it now: the real thing)
					if tp.speed > RUN_AWAY and tp.approach < -RUN_AWAY * 0.6 then
						startCharge(tp, "run")
					end
				else
					-- (it digs its feet in: stopped within a couple of strides, dust flying)
					speed = damp(speed, 0, 7, dt)
					if speed > 0.15 and not moveFlat(facing, speed * dt) then
						speed = 0
					end
					facing = turnToward(facing, flatOf(tp.root.Position - position), TURN_CLOSE * 0.5 * dt)
					if stateTime > 1.1 then
						local still = T.maxSpd < STILL and T.maxApp < 1.5
						local ran = tp.speed > RUN_AWAY * 0.85 and tp.approach < -RUN_AWAY * 0.5
						local came = T.maxApp > 4 and d < stopAt + 3
						if came or ran then
							startCharge(tp, ran and "run" or "came")
						elseif still then
							-- (stood up to: mostly it's scared off; rarely it comes on for real)
							if rng:NextNumber() < (BULL and REAL_BULL or REAL_COW) then
								startCharge(tp, "stood")
							else
								startScared(tp)
							end
						else
							-- (going away: it lets them go, watching them)
							me.leaveBe[tp.player] = now + LEAVE_BE * 0.5
							setState("alert", "face")
							T.stage = "alert"
							playClip("Idle", 1, 0.5)
						end
					end
				end
			end
		elseif state == "scared" then
			-- backing off, then off to its herd - the herd moves away
			dispGoal = 0
			if action == "back" then
				speed = damp(speed, -2.8, 4, dt)
				if not moveFlat(-facing, -speed * dt) then
					speed = 0
				end
				actionLeft -= dt
				if actionLeft <= 0 then
					local from = me.scaredFrom or position - facing * 10
					T.clear()
					local lead = H.leader()
					if lead == me then
						local goal = H.trip("away", from)
						if goal then
							me.activity = "travel"
							LINE.start(goal)
							startWalk(goal, BRISK_SPEED * 0.75, "trip", true)
						else
							startWalk(position + flatOf(position - from) * 25, BRISK_SPEED, "back", true)
						end
					else
						-- (the leader takes them away)
						lead.scaredBy = from
						lead.scaredAt = now
						local goal = escapeGoal(from, 25) or (position + flatOf(position - from) * 20)
						startWalk(goal, BRISK_SPEED, "back", true)
					end
					me.victoryFrom = from
				end
			end
		elseif state == "victory" then
			-- (a trumpet over them, then back to the herd)
			coast(dt)
			if clipDone() then
				me.activity = "back"
				startFeed(rng:NextNumber(30, 60))
			end
		elseif state == "charge" then
			-- the real charge: silent, ears pinned back, head low, trunk curled up under. Its head is all it hits with: running
			-- into them (the ram knocks them flying), a butt of its head when they're right in front of it, and its head swung
			-- round on anyone who gets beside or behind it
			tuckGoal = 1
			local victim = tp
			local limit = CHARGE_TIME + ((T.angry and now - T.angry < 30) and 10 or 0)
			if not victim or not victim.root.Parent or (not victim.fresh and now - (me.sensedAt[T.player] or -1e9) > 4) then
				endThreat(true)
			elseif now - T.chargeT0 > limit or H.outside(victim.root.Position) > PURSUE then
				endThreat(true)
			else
				local vpos = victim.root.Position
				me.threatPos = vpos
				local fwd, side, dy = bodyRel(vpos)
				local d = flatDist(vpos, position)
				local down = victim.ragdolled
				-- (its head on them: they're up against the head end of its body - from its neck to the front of its head,
				-- about as wide as its body - not beside its body, not behind it, not a step away)
				local function headOn(extra)
					extra = extra or 0
					return fwd > BODY.nose * 0.7 and fwd < BODY.headFwd + 1.5 + extra and math.abs(side) < BODY.w * 0.5 + 1.2 + extra
				end
				-- (up close with them a while and no hit - they keep going round it: it strides off and comes back at them)
				local function closeQuarters(isNear)
					if isNear then
						T.closeT = (T.closeT or 0) + dt
					else
						T.closeT = math.max(0, (T.closeT or 0) - dt)
					end
					if T.closeT > 4 then
						T.closeT = 0
						T.strideUntil = now + 2
					end
				end
				if action == "run" then
					local reach = T.reachable(vpos)
					if not reach then
						-- (out of its reach: it stops at the edge and threatens)
						coast(dt)
						facing = turnToward(facing, flatOf(vpos - position), TURN_CLOSE * dt)
						dispGoal, tuckGoal = 1, 0
						if stateTime > 6 then
							me.leaveBe[victim.player] = now + 20
							endThreat(true)
						end
					elseif down then
						-- (they're down: it doesn't go on at someone down - it stands off a step, head low, facing them, and comes
						-- on again when they're up; done with them after a few rams)
						if T.rams >= (BULL and 3 or 2) then
							endThreat(true)
						else
							if d < BODY.headFwd + 5 then
								speed = damp(speed, -2.5, 5, dt)
								if not moveFlat(-facing, -speed * dt) then
									speed = 0
								end
							else
								coast(dt)
							end
							facing = turnToward(facing, flatOf(vpos - position), TURN_CLOSE * dt)
						end
					else
						local off = signedAngle(facing, flatOf(vpos - position))
						local near = d < BODY.headFwd + 7
						if now < (T.strideUntil or 0) then
							-- (it's been at them up close a while and they keep going round it: it strides off a few steps, to
							-- come back at them from further off - its head still bumps anyone who steps in front of it)
							moveToward(position + flatOf(position - vpos) * 6 + facing * 6, BRISK_SPEED, dt, TURN_CLOSE, true)
							if now - (T.ramT or -1e9) > 1.2 and headOn() then
								hitSent = false
								sendHit("ram", facing)
								T.ramT = now
								T.rams += 1
							end
						elseif near and math.abs(off) > 0.45 then
							-- (close and not in front of it: it swings round on them fast, on the spot - its head leading - and its
							-- head catches them as it comes round)
							coast(dt)
							me.turnAccel, me.turnGain = WHIRL_ACCEL, 7
							facing = turnToward(facing, flatOf(vpos - position), WHIRL * dt)
							me.turnAccel, me.turnGain = nil, nil
							closeQuarters(true)
							if now - (T.ramT or -1e9) > 1.2 and math.abs(me.turnVel) > 1 and off * me.turnVel > 0 and headOn(0.6) then
								hitSent = false
								local right = facing:Cross(Vector3.yAxis)
								sendHit("ram", (facing * 0.5 + (me.turnVel > 0 and -right or right)).Unit)
								T.ramT = now
								T.rams += 1
								T.closeT = 0
							end
						elseif near and fwd < BODY.headFwd + 3.5 and speed < 10 then
							-- (up, right in front of its head, and it's not at speed: a butt of its head)
							closeQuarters(true)
							action = "butt"
							stateTime = 0
							hitSent = false
							playClip("Attack", 1.1, 0.15, 0)
						else
							closeQuarters(near)
							local spd = T.why == "run" and CHASE_SPEED or CHARGE_SPEED
							-- (it doesn't slow down to hit - its head runs into them)
							runGo(vpos + flatOf(vpos - position) * 4, spd, dt)
							if speed > 9 and now - (T.ramT or -1e9) > 1.5 and headOn() then
								hitSent = false
								sendHit("ram", facing)
								T.ramT = now
								T.rams += 1
								T.closeT = 0
							end
						end
					end
				elseif action == "butt" then
					-- (its head down and forward into them - the head only: back on its feet before the clip's trunk swing)
					-- (a lean into them, not a glide: the butt clip's feet stay put - 2026-11-29)
					speed = damp(speed, math.clamp((fwd - BODY.headFwd + 1) * 2, -1.5, 1.5), 12, dt)
					if math.abs(speed) > 0.05 then
						moveFlat(speed > 0 and facing or -facing, math.abs(speed) * dt)
					end
					facing = turnToward(facing, flatOf(vpos - position), TURN_CLOSE * 0.6 * dt)
					local t = anim.t
					if not hitSent and t > 0.3 and t < 0.8 and headOn(0.5) then
						sendHit("ram", facing)
						T.ramT = now
						T.rams += 1
						T.closeT = 0
					end
					if t > 0.82 or clipDone() then
						action = "run"
						playClip("Run", 1, 0.35)
					end
				end
			end
		end

		-- the leader, told its herd's been scared off someone: takes them away
		if H.leader() == me and me.scaredBy and now - (me.scaredAt or -1e9) < 3 and not engaged and posture == "stand" and state ~= "trans" and not (state == "walk" and action == "trip") then
			local from = me.scaredBy
			me.scaredBy = nil
			local goal = H.trip("away", from)
			if goal then
				me.activity = "travel"
				LINE.start(goal)
				startWalk(goal, BRISK_SPEED * 0.75, "trip", true)
			end
		end

		-- (getting nowhere: a new way)
		do
			local tryingToMove = state == "walk" or state == "line" or state == "charge" or state == "mock"
			me.progT = (me.progT or 0) + dt
			me.blkMax = math.max(me.blkMax or 0, blockedFor)
			if me.progT >= 1.2 then
				local moved = flatDist(position, me.progPos or position)
				local wasBlocked = me.blkMax > 0.2
				me.progT, me.progPos, me.blkMax = 0, position, 0
				if tryingToMove and moved < 1 and wasBlocked then
					if me.stuckPos and flatDist(me.stuckPos, position) < 2 then
						me.scrambleUntil = now + 2.5
						route.pts = nil
						if state == "walk" and stateTime > 4 then
							onArrive(action)
						end
					end
					me.stuckPos = position
				end
			end
		end

		-- keeps its distance from the others (on its feet, not charging; not in the line behind the one in front)
		if posture == "stand" and state ~= "charge" and state ~= "mock" and state ~= "trans" then
			for _, o in ipairs(herd) do
				if o ~= me and o.model.Parent then
					local off = Vector3.new(position.X - o.pos.X, 0, position.Z - o.pos.Z)
					local away = off.Magnitude > 0.05 and off.Unit or rotateFlat(Vector3.xAxis, rng:NextNumber(0, 6.28))
					-- (bodies are long: how far apart their middles must be along the line between them, each body a box)
					local f2 = o.facing or facing
					local gap = math.abs(away:Dot(facing)) * me.len * 0.5 + math.abs(away.X * facing.Z - away.Z * facing.X) * (me.w or 6) * 0.5
						+ math.abs(away:Dot(f2)) * (o.len or me.len) * 0.5 + math.abs(away.X * f2.Z - away.Z * f2.X) * (o.w or me.w or 6) * 0.5 + 1.5
					if off.Magnitude < gap and math.abs(o.pos.Y - position.Y) < 8 then
						moveFlat(away, math.min(gap - off.Magnitude, math.clamp((gap - off.Magnitude) * 0.8, 0.8, 3.5) * dt))
					end
				end
			end
		end

		-- ground under it, and the body tipped to the slope (by where its feet stand)
		do
			local g = groundAt(position.X, position.Z, position.Y)
			if g and math.abs(position.Y - g) < 4 then
				position = Vector3.new(position.X, damp(position.Y, g, 12, dt), position.Z)
			end
			local half = BODY.len * 0.35
			local fr = position + facing * half
			local b = position - facing * half
			local gf = groundAt(fr.X, fr.Z, position.Y) or position.Y
			local gb = groundAt(b.X, b.Z, position.Y) or position.Y
			local right = facing:Cross(Vector3.yAxis)
			local l = position - right * (BODY.w * 0.3)
			local r = position + right * (BODY.w * 0.3)
			local gl = groundAt(l.X, l.Z, position.Y) or position.Y
			local gr = groundAt(r.X, r.Z, position.Y) or position.Y
			local k = posture == "lie" and 0.5 or 1
			local pitch = math.clamp(math.atan2(gf - gb, half * 2), -0.22, 0.22) * k
			local roll = math.clamp(math.atan2(gr - gl, BODY.w * 0.6), -0.12, 0.12) * 0.5 * k
			local up = CFrame.fromAxisAngle(right, pitch) * CFrame.fromAxisAngle(facing, -roll)
			groundUp = groundUp:Lerp(up:VectorToWorldSpace(Vector3.yAxis), math.min(1, dt * 4)).Unit
		end

		-- the walk / the run with how fast it really goes (no sliding feet)
		local moved = Vector3.new(position.X - lastFootPos.X, 0, position.Z - lastFootPos.Z)
		lastFootPos = position
		gaitVel = damp(gaitVel, moved.Magnitude / math.max(dt, 1e-3), 10, dt)
		local busyClip = state == "trans" or (state == "charge" and action ~= "run") or (state == "mock" and action == "stop") or (state == "warn" and action ~= "display") or state == "victory" or state == "lie" or (state == "scared" and action == "back")
		if posture == "stand" and not busyClip then
			-- (running at someone: the run from the first stride - it bursts into it)
			local rushing = (state == "charge" or state == "mock") and action == "run"
			-- (on its way somewhere: it keeps walking, slower or faster - never back to its standing clip for a frame or
			-- two in between)
			local going = state == "walk" or state == "line" or (state == "feed" and action == "step")
			-- (turning on the spot: it shuffles its feet round - it swung round on still feet, 2026-11-29)
			local turning = math.abs(me.turnVel) > (anim.name == "Walk" and 0.25 or 0.4) and (anim.name == "Walk" or anim.name == (me.idleClip or "Idle"))
			if rushing then
				if anim.name ~= "Run" then
					playClip("Run", 1, 0.3)
				end
				anim.speed = math.clamp(math.max(gaitVel, 8) / RUN_GROUND, 0.45, RUN_MAX)
			elseif going or turning or gaitVel > 0.8 or anim.name == "Walk" or anim.name == "Run" then
				local running = anim.name == "Run"
				if gaitVel > (running and RUN_FROM * 0.8 or RUN_FROM) then
					if anim.name ~= "Run" then
						playClip("Run", 1, 0.4)
					end
					anim.speed = math.clamp(gaitVel / RUN_GROUND, 0.5, RUN_MAX)
				elseif going or turning or gaitVel > (anim.name == "Walk" and 0.15 or 0.4) then
					if anim.name ~= "Walk" then
						playClip("Walk", 1, turning and 0.3 or 0.5)
					end
					anim.speed = math.clamp(math.max(gaitVel, turning and WALK_GROUND * 0.4 or 0) / WALK_GROUND, 0.3, WALK_MAX)
				else
					playClip(me.idleClip or "Idle", 1, 0.6)
				end
			end
		end

		-- ============================================================================================
		-- the body
		-- ============================================================================================
		local up = groundUp
		local fwd = (facing - up * facing:Dot(up)).Unit
		position += Space.step(model, position, facing, dt) -- (not inside another animal - 2026-11-29: they walked into each other)
		-- (2026-12-03) never in anything built: a turn or a push from the herd that swung its body into a wall - a little
		-- back from it with the new heading, else as it last stood clear; built round it - it walks out the shortest way
		if BODY.cover.any() then
			-- (and its trunk / head / tusks as they were posed last frame: in something built after all - it backs off)
			if not me.reachBones then
				me.reachBones = {}
				for name, b in pairs(allBones) do
					if string.find(name, "^Trunk") or string.find(name, "^Head") or string.find(name, "^Tusk") or string.find(name, "^Jaw") then
						table.insert(me.reachBones, b)
					end
				end
			end
			for _, b in ipairs(me.reachBones) do
				if BODY.cover.pointIn(b.TransformedWorldCFrame.Position, 0.2) then
					local back = position - facing * math.min(0.5, 5 * dt)
					if not me.inBuild(back, facing) then
						position = Vector3.new(back.X, position.Y, back.Z)
					end
					break
				end
			end
			if me.inBuild(position, facing) then
				local fixed = false
				for _, c in ipairs({ { position - facing * 0.35, facing }, { me.safePos, facing }, { me.safePos, me.safeFacing } }) do
					if c[1] and c[2] and flatDist(c[1], position) < 2 and not me.inBuild(c[1], c[2]) then
						position, facing = Vector3.new(c[1].X, position.Y, c[1].Z), c[2]
						fixed = true
						break
					end
				end
				if not fixed then
					if not me.exitTo or now > (me.exitAt or 0) then
						me.exitTo, me.exitAt = nil, now + 1
						for r = 1.5, 18, 1.5 do
							for k = 0, 15 do
								local p = position + rotateFlat(Vector3.xAxis, k * math.pi / 8) * r
								if not me.inBuild(p, facing) then
									me.exitTo = p
									break
								end
							end
							if me.exitTo then
								break
							end
						end
					end
					if me.exitTo then
						local d = flatDist(me.exitTo, position)
						position += flatOf(me.exitTo - position) * math.min(d, 4 * dt)
					end
				end
			end
			if not me.inBuild(position, facing) then
				me.safePos, me.safeFacing, me.exitTo = position, facing, nil
			end
			fwd = (facing - up * facing:Dot(up)).Unit
		end
		local frame = CFrame.fromMatrix(position, fwd:Cross(up), up, -fwd)
		renderPos = renderPos:Lerp(position, 1 - math.exp(-18 * dt))
		renderRot = renderRot:Lerp(frame.Rotation, 1 - math.exp(-7 * dt))
		local rootCF = (CFrame.new(renderPos) * renderRot) + Vector3.yAxis * GroundContact.offset(model)
		-- (its collision box stands upright - turned with it, never tipped with the slope, so no edge of it lifts off the
		-- ground to catch someone walking up)
		local look = renderRot.LookVector
		local upright = CFrame.lookAt(renderPos, renderPos + Vector3.new(look.X, 0, look.Z))
		local cfs = table.create(#parts)
		for i, part in ipairs(parts) do
			cfs[i] = (i == colIndex and upright or rootCF) * offsets[i]
		end
		workspace:BulkMoveTo(parts, cfs, Enum.BulkMoveMode.FireCFrameChanged)
		-- (its body is always solid: nobody walks into it - its head is what hits them when it runs at them)
		local solidNow = true
		if solid and solid.CanCollide ~= solidNow then
			solid.CanCollide = solidNow
		end
		me.pos = position
		me.facing = facing
		me.state = state
		me.posture = posture
		me.speed = speed
		if not engaged then
			me.threatPos = nil
		end

		-- ============================================================================================
		-- the pose: clips, the head layers (the display, the charge's tuck), then the little things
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
			local standing = posture == "stand" and not (anim.name == "Walk" or anim.name == "Run" or state == "trans" or anim.name == "Stomp" or anim.name == "Attack")
			legLayer.turnS = damp(legLayer.turnS or 0, turn, 6, dt)
			local stepping = standing and legLayer.turnS > ((legLayer.k > 0.5) and 0.06 or 0.12)
			legLayer.k = math.clamp(legLayer.k + (stepping and 2 or -2) * dt, 0, 1)
			legLayer.w = smooth(legLayer.k)
			if legLayer.w > 0.01 then
				legLayer.t += animDt * math.clamp(legLayer.turnS * 1.5, 0.4, 0.9)
				sampleClip(clips.Walk, legLayer.t, pose, legLayer.w, LEGS)
			end
		end
		-- (the head layers)
		if anim.name == "Trumpet" or anim.name == "Stomp" or anim.name == "Attack" or posture ~= "stand" then
			dispGoal, tuckGoal = 0, 0
		end
		me.dispK = damp(me.dispK or 0, dispGoal, 4, dt)
		me.tuckK = damp(me.tuckK or 0, tuckGoal, 5, dt)
		if me.dispK > 0.01 then
			sampleClip(clips.Display, 0, pose, smooth(me.dispK), clips.Display.own)
		end
		if me.tuckK > 0.01 then
			sampleClip(clips.Tuck, 0, pose, smooth(me.tuckK), clips.Tuck.own)
		end
		local function add(name, cf)
			if allBones[name] then
				pose[name] = (pose[name] or CFrame.new()) * cf
			end
		end
		local function rotW(name, worldAxis, angle)
			local b = allBones[name]
			if b and math.abs(angle) > 1e-4 then
				add(name, CFrame.fromAxisAngle(b.TransformedWorldCFrame:VectorToObjectSpace(worldAxis), angle))
			end
		end
		-- the head: turned to what it's watching; low resting; shaking (the warning, being scared off)
		if me.watching and now - (me.watchT or -1e9) > 10 then
			me.watching = nil
		end
		if me.watching and lookWGoal < 0.7 and posture == "stand" then
			local rel = root.CFrame:VectorToObjectSpace(me.watching - position)
			lookWGoal = 0.8
			lookYawGoal = yawToward(rel, 0.5)
			lookPitchGoal = 0.04
		end
		if state == "rest" then
			lookWGoal = math.max(lookWGoal, 0.8)
			lookYawGoal = 0
			lookPitchGoal = action == "sleep" and -0.16 or -0.09
		end
		-- (turning, its head goes round first)
		if math.abs(me.turnVel) > 0.1 and lookWGoal < 0.5 and posture == "stand" then
			lookWGoal = 0.7
			lookYawGoal = math.clamp(me.turnVel * 0.7, -0.4, 0.4)
			lookPitchGoal = 0
		end
		if posture ~= "stand" or state == "trans" or anim.name == "Feed" or anim.name == "Drink" or anim.name == "Dust" or anim.name == "Trumpet" or anim.name == "Attack" or anim.name == "Stomp" then
			lookWGoal = 0
		end
		lookW += math.clamp(lookWGoal - lookW, -1.2 * dt, 1.2 * dt)
		lookYaw += math.clamp(damp(lookYaw, lookYawGoal, 2.5, dt) - lookYaw, -0.9 * dt, 0.9 * dt)
		lookPitch += math.clamp(damp(lookPitch, lookPitchGoal, 2.5, dt) - lookPitch, -0.6 * dt, 0.6 * dt)
		local yaw, pitch = lookYaw * lookW, lookPitch * lookW
		if (me.shake or 0) > 0 then
			me.shake = math.max(0, me.shake - dt * 0.9)
			yaw += math.sin(clock * 11) * 0.22 * math.min(1, me.shake * 2)
		end
		local right = renderRot.RightVector
		local n = #BONES.neck + 1
		for _, b in ipairs(BONES.neck) do
			rotW(b, Vector3.yAxis, yaw / n)
		end
		rotW("Head_M", Vector3.yAxis, yaw / n)
		for _, b in ipairs(BONES.neck) do
			rotW(b, right, pitch / n)
		end
		rotW("Head_M", right, pitch / n)
		-- (asleep: still)
		me.sleepK = damp(me.sleepK or 0, action == "sleep" and 1 or 0, 0.8, dt)
		-- the trunk: hanging and swinging gently; lifted to smell something it can't make out
		local trunkFree = anim.name == "Idle" or anim.name == "Walk" or anim.name == "Run"
		me.sniff = math.max(0, (me.sniff or 0) - dt * 0.5)
		me.sniffK = damp(me.sniffK or 0, (me.sniff > 0 and trunkFree and me.tuckK < 0.2) and 1 or 0, 2.5, dt)
		if trunkFree then
			local nb = #BONES.trunk
			for i, b in ipairs(BONES.trunk) do
				local sway = math.sin(clock * 0.9 + i * 0.6 + me.seed) * 0.05 * (1 - me.tuckK) * (1 - 0.85 * me.sleepK)
				rotW(b, renderRot.LookVector, sway)
				-- (the sniff: the trunk raised, curling up at the end)
				rotW(b, right, me.sniffK * (0.12 + 0.3 * i / nb))
			end
		end
		-- ears: flapping slowly to cool (it's hot), held out in the display, pinned in the charge (the layers)
		local calm = me.dispK < 0.3 and me.tuckK < 0.3 and me.sleepK < 0.5
		me.flapK = damp(me.flapK or 0, (calm and math.noise(clock * 0.15, me.seed + 9) > -0.2) and 1 or 0, 1.5, dt)
		for side, sign in pairs({ L = -1, R = 1 }) do
			local f = math.sin(clock * 2.2 + (side == "L" and 0 or 0.4)) * 0.28 * me.flapK
			rotW(BONES.ears[side], Vector3.yAxis, sign * (f - 0.1 * me.flapK))
		end
		-- the tail swishing
		me.swishK = damp(me.swishK or 0, (math.noise(clock * 0.3, me.seed + 2) > 0.1 and posture == "stand") and 1 or 0, 2, dt)
		local sw = math.sin(clock * 2.6 + me.seed) * 0.3 * me.swishK
		rotW("Tail0_M", Vector3.yAxis, sw)
		rotW("Tail1_M", Vector3.yAxis, sw * 0.6)
		-- slow breathing lying down
		if posture == "lie" then
			local br = math.sin(clock * 1.1) * 0.012
			rotW("Chest_M", right, br)
		end
		BONES.shapeTrunk(pose)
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

	-- it starts where it was put, feeding a moment
	startFeed(rng:NextNumber(10, 30))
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
-- every elephant from one loop: every frame within LOD_NEAR studs of the camera, every 2nd frame within LOD_MID, every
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
		local ok, update, root, stop = pcall(startElephant, m)
		if not ok then
			warn("ElephantBrain: " .. m:GetFullName() .. ": " .. tostring(update))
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

local function stopElephant(m)
	local c = running[m]
	running[m] = nil
	if c and c.stop then
		c.stop()
	end
end

for _, m in ipairs(CollectionService:GetTagged("Elephant")) do
	tryStart(m)
end
CollectionService:GetInstanceAddedSignal("Elephant"):Connect(tryStart)
CollectionService:GetInstanceRemovedSignal("Elephant"):Connect(stopElephant)
-- (UPDATE 140: this screen takes the elephants over - each starts again from where it is now, AnimalSync)
AnimalSync.onGain("Elephant", function()
	for m in pairs(running) do
		stopElephant(m)
		AnimalSync.cleanLocal(m)
	end
	for _, m in ipairs(CollectionService:GetTagged("Elephant")) do
		tryStart(m)
	end
end)

-- (an elephant whose body streamed out stops; when it streams back in - or comes in late - it starts again)
local rescanAt = 2
local frame = 0
RunService.PreRender:Connect(function(dt)
	frame += 1
	rescanAt -= dt
	if rescanAt <= 0 then
		rescanAt = 2
		for _, m in ipairs(CollectionService:GetTagged("Elephant")) do
			if not running[m] and m:FindFirstChildWhichIsA("MeshPart") then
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
	local syncOwned = AnimalSync.owns("Elephant")
	for m, c in pairs(running) do
		if c.update then
			if not m.Parent or not c.root.Parent then
				stopElephant(m)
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
						warn("ElephantBrain: " .. m:GetFullName() .. ": " .. tostring(err))
						stopElephant(m)
					end
				end
			end
		end
	end
end)