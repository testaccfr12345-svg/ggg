-- OrcaBrain: ONE client script that runs every orca in the game (CollectionService tag "Orca").
-- Put it in StarterPlayer > StarterPlayerScripts as a LocalScript. Each orca model (SKM_Orca_Rig) needs its OrcaClips
-- folder (the baked Idle, Swim, Attack, Eat). The server side is OrcaServer (the strikes' damage, the anger, the Hit
-- event for weapons, the U test key).
--
-- How orcas live (sources + footage, 2026-11-20 - wild orcas round a snorkeller, wild orcas looking over a camera,
-- a breach in slow motion):
--  * pods: family groups that travel, forage, rest and play together. Travelling side by side, the fins rolling up
--    together to breathe; resting in a tight line, fin to fin, slow, surfacing in sync; foraging spread out, diving,
--    quick bursts after fish; playing: milling round each other, rolling belly-up, breaching, spyhopping, tail slaps,
--    pectoral slaps. Time (wild): travelling 24-70%, foraging 21-47%, resting 6-16%, socialising 1-15%; active day and
--    night, slower and resting more at night.
--  * breathing: one breath per surfacing, the back and the tall dorsal fin rolling out; travelling ~1.5-1.8 breaths a
--    minute, resting ~1.2; most dives under a minute.
--  * speed: cruising ~2 m/s (3-4 knots), "fast travel" over 5 knots with porpoising leaps, bursts to ~15 m/s.
--  * people: curious, not dangerous - no wild orca has ever been known to kill a person. They come over to boats and
--    swimmers, pass close (often rolled on their side, belly and eye toward you), swim under, spyhop to look at a boat,
--    escort a moving boat - then lose interest and go.
--  * hunting (what they do to prey - and here, to someone who attacks them): the pod works together, taking turns:
--    ramming, biting, "karate chop" tail strikes; they toss and drown prey. Huge, very fast, very strong.
-- In this game: friendly and curious until someone attacks them (a weapon hit - or the U test key): then the whole pod
-- turns on that player and kills them fast.

local RunService = game:GetService("RunService")
-- (UPDATE 140, 2026-12-06: one screen runs each species, the others show it - ReplicatedStorage.AnimalSync. What this
-- script makes on an animal is tagged (`Instance`), so a restart can clear it)
local AnimalSync = require(game:GetService("ReplicatedStorage"):WaitForChild("AnimalSync"))
local Instance = AnimalSync.instances
-- (keeps out of every other animal's body, of any kind - AnimalSpace, 2026-11-29)
local Space = require(game:GetService("ReplicatedStorage"):WaitForChild("AnimalSpace"))
local Players = game:GetService("Players")
local CollectionService = game:GetService("CollectionService")
local Lighting = game:GetService("Lighting")
local UserInputService = game:GetService("UserInputService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local StarterGui = game:GetService("StarterGui")
local localPlayer = Players.LocalPlayer

-- ============================================================================================
-- tunables
-- ============================================================================================
-- TEST: press U to turn the orcas' attack mode on / off against yourself (OrcaServer must allow it too). Set false
-- (here and in OrcaServer) once weapons hit orcas for real.
local TEST_U_KEY = false -- (off 2026-11-29: weapons hit orcas now)
-- the body (the 29-stud model is a ~7.5 m orca): positions here are its spine (the body's axis); the mesh's centre is
-- SPINE_UP above it. Its back is BACK_UP above the spine, the dorsal fin's tip FIN_UP, the belly BELLY below, the snout
-- and the flukes HALF_LEN ahead / behind
local SPINE_UP = 2.2
local BACK_UP, FIN_UP, BELLY = 3, 7.3, 3
local HALF_LEN = 14.7
-- two orcas' spines never closer than this (their bodies would be inside each other): pushed apart
local BODY_GAP = 6.5
-- pathfinding: its water mapped in 8-stud cells, each with its distance from the shore; it picks spots to go to only in
-- open water (OPEN_CLEAR cells from the shore), plans routes round the banks (cells next to the shore cost more), and
-- keeps what it's heading for (a spot beside someone, its place round them) where there's room
local OPEN_CLEAR = 3
-- points of the body kept clear of the bottom / the banks: {studs ahead of the middle (+ = snout), studs to the side, how
-- far its underside is below the spine there}
local BODY_PROBES = { { 14, 0, 1.6 }, { 7, 0, 2.8 }, { -7, 0, 2.6 }, { -14, 0, 1.4 }, { 6, 6, 3 }, { 6, -6, 3 } }
-- not angry, it never touches a player: its spine kept at least PLAYER_GAP from them (steering off from PLAYER_SPACE)
local PLAYER_GAP, PLAYER_SPACE = 7, 12
-- speeds (studs/s): cruising (each bout picks a pace in between), fast travel (porpoising), foraging and its bursts,
-- resting, milling about, curious (coming over / passing by), angry (circling / the charge of an attack)
local CRUISE_MIN, CRUISE_MAX = 13, 16
local FAST_MIN, FAST_MAX = 24, 28
local FORAGE_SPEED = 11
local BURST_SPEED = 32
local REST_SPEED = 4
local SOCIAL_SPEED = 9
local CURIOUS_APPROACH, CURIOUS_PASS = 15, 9
local RING_SPEED = 24
local CHARGE_SPEED = 48
local TAIL_PASS_SPEED = 30
-- turning (radians/s): cruising, milling / looking something over, fast (an attack); banking (roll per rad/s of
-- turn) and the most it banks
local TURN_CRUISE, TURN_SOCIAL, TURN_FAST = 0.45, 0.8, 1.4
-- smoothness (the user: tipping up / down and turning looked like teleporting): turns build up and ease off (YAW_ACCEL,
-- faster on an attack), and the body never tips (pitch) or rolls faster than these (radians/s) - normal / attacking or
-- in the air
local YAW_ACCEL, YAW_ACCEL_FAST = 2.2, 9
local PITCH_RATE, PITCH_RATE_FAST = 0.5, 2.2
local ROLL_RATE, ROLL_RATE_FAST = 0.9, 2.2
local BANK, BANK_MAX = 0.7, 0.5
-- depth (the spine this far under the surface): rolling up to breathe (the back and fin out), logging at the surface,
-- just under between breaths (the fin hidden); the bottom kept clear; climbing / sinking speed
local SURFACE_Y = 2.4
local LOG_Y = 2.2
local SHALLOW_Y = 8.5
local BOTTOM_CLEAR = 4.5
local CLIMB = 5
-- breathing: a breath every this many s (travelling / foraging / resting), the roll at the surface taking BREATH_TIME
local BREATH_TRAVEL = { 12, 22 }
local BREATH_FORAGE = { 18, 32 }
local BREATH_REST = { 16, 26 }
local BREATH_TIME = 3
-- what the pod does (chances by day / at night) and for how long (s)
local MODES_DAY = { travel = 0.35, forage = 0.28, rest = 0.12, social = 0.25 }
local MODES_NIGHT = { travel = 0.25, forage = 0.15, rest = 0.5, social = 0.1 }
local MODE_TIME = { travel = { 40, 80 }, forage = { 40, 80 }, rest = { 50, 100 }, social = { 40, 70 } }
local FAST_CHANCE = 0.3
-- the pod's spacing: side by side travelling / resting (studs between neighbours)
local GAP_TRAVEL, GAP_REST = 16, 12
-- playing: a display every this many s each (breach / spyhop / tail slaps / pectoral slaps / belly-up roll)
local DISPLAY_GAP = { 6, 14 }
local DISPLAYS = { breach = 0.3, spyhop = 0.27, pecslap = 0.23, roll = 0.2 }
-- leaps: gravity (studs/s/s); a breach (launch speed, angle); porpoising when travelling fast (rise speed, every s)
local GRAVITY = 35
-- a spyhop: head-up at this angle (the lake's ~20 deep: steeper and its flukes would hit the bottom), the eyes this
-- far out of the water
local SPY_ANGLE, SPY_EYES = 0.8, 0.8
local BREACH_SPEED, BREACH_ANGLE = 45, 0.75
local PORPOISE_RISE = 16
local PORPOISE_GAP = { 2.5, 4 }
-- people: it notices someone in or on the water within NOTICE studs (a crouching one - WalkSpeed <= 9 - at 60% of it)
local NOTICE = 110
-- curious: the pod comes over and each one passes by them (on its side, looking) CURIOUS_PASSES times at PASS_OFFSET
-- studs, maybe under them, maybe a spyhop by a boat; then they lose interest for CURIOUS_BORED s
local CURIOUS_TIME = { 40, 70 }
local CURIOUS_PASSES = { 1, 3 }
local PASS_OFFSET = 11
local CURIOUS_BORED = { 70, 150 }
-- angry (someone who attacked them - their anger is the server's "Angry_<UserId>" attribute): the pod circles them at
-- RING_R and takes turns attacking - a bite, a ram, a tail strike, a lunge up at someone on a boat; the next one
-- STRIKE_GAP s after the last; afterwards (calm again) it leaves them be CALM_LEAVE s
local ANGRY_RANGE = 260
local RING_R = 21
local STRIKE_GAP = { 0.4, 1.4 }
local STRIKE_OUT = 36
local BITE_REACH = 7.5
local RAM_REACH = 6
local TAIL_REACH = 6
local CALM_LEAVE = 30
-- the swim clip's pace (rate 1 = one tail beat in 1.4 s) and its size, both by speed: slow, small strokes when it's
-- slow (the user: the tail beating fast while the orca was slow looked wrong); near the surface the strokes stay small
-- so the flukes don't flap up out of the water
local SWIM_RATE_BASE, SWIM_RATE_PER_SPEED, SWIM_RATE_MAX = 0.12, 0.07, 3.2
local STROKE_MIN, STROKE_FULL_SPEED, STROKE_SURFACE = 0.3, 20, 0.5
-- the body bending into a turn
local BEND = 0.45
-- updates by camera distance
local LOD_NEAR, LOD_MID, LOD_FAR = 220, 450, 800

local rng = Random.new()
local now = 0

-- ============================================================================================
-- shared helpers
-- ============================================================================================
local function flatOf(v)
	local f = Vector3.new(v.X, 0, v.Z)
	return f.Magnitude > 1e-3 and f.Unit or Vector3.new(0, 0, -1)
end
local function flatDist(a, b)
	return Vector3.new(a.X - b.X, 0, a.Z - b.Z).Magnitude
end
local function damp(a, b, rate, dt)
	return b + (a - b) * math.exp(-rate * dt)
end
-- eased toward the goal, but never faster than maxRate per second
local function ease(a, b, rate, maxRate, dt)
	local nxt = b + (a - b) * math.exp(-rate * dt)
	return a + math.clamp(nxt - a, -maxRate * dt, maxRate * dt)
end
local function signedAngle(from, to)
	return math.atan2(from:Cross(to).Y, from:Dot(to))
end
local function rotateFlat(v, a)
	return CFrame.Angles(0, a, 0):VectorToWorldSpace(v)
end
local function between(r)
	return rng:NextNumber(r[1], r[2])
end
local function night()
	local h = Lighting.ClockTime
	return h >= 20 or h < 5.5
end
local function serverNow()
	return workspace:GetServerTimeNow()
end
-- the closest points of two segments (two orcas' spines, snout to flukes)
local function segClosest(p1, q1, p2, q2)
	local d1, d2, r = q1 - p1, q2 - p2, p1 - p2
	local a, e = d1:Dot(d1), d2:Dot(d2)
	local f, c, bb = d2:Dot(r), d1:Dot(r), d1:Dot(d2)
	local denom = a * e - bb * bb
	local sp = denom > 1e-6 and math.clamp((bb * f - c * e) / denom, 0, 1) or 0
	local tp = (bb * sp + f) / e
	if tp < 0 then
		tp = 0
		sp = math.clamp(-c / a, 0, 1)
	elseif tp > 1 then
		tp = 1
		sp = math.clamp((bb - c) / a, 0, 1)
	end
	return p1 + d1 * sp, p2 + d2 * tp
end
-- one on its run at someone (an attack under way): the others give way to it
local function attacking(o)
	return o.strike ~= nil and o.strike.phase ~= "set"
end
local function spineOf(o)
	local look = o.look or o.heading
	return o.pos + look * HALF_LEN, o.pos - look * HALF_LEN
end
local function pick(weights)
	local total = 0
	for _, w in pairs(weights) do
		total += w
	end
	local r = rng:NextNumber() * total
	local last
	for k, w in pairs(weights) do
		last = k
		r -= w
		if r <= 0 then
			return k
		end
	end
	return last
end
-- rays past every orca and every character
local dryParams = RaycastParams.new()
dryParams.FilterType = Enum.RaycastFilterType.Exclude
dryParams.IgnoreWater = true
local wetParams = RaycastParams.new()
wetParams.FilterType = Enum.RaycastFilterType.Exclude
wetParams.IgnoreWater = false
local floorParams = RaycastParams.new() -- (the bottom under the surface: as dryParams, the raft seen through)
floorParams.FilterType = Enum.RaycastFilterType.Exclude
floorParams.IgnoreWater = true
local ignoreAt = 0
local function refreshIgnore()
	if now < ignoreAt then
		return
	end
	ignoreAt = now + 1
	local list = {}
	for _, m in ipairs(CollectionService:GetTagged("Orca")) do
		table.insert(list, m)
	end
	-- (and the sharks sharing its water: their bodies aren't the bottom, the surface or a wall)
	for _, m in ipairs(CollectionService:GetTagged("Shark")) do
		table.insert(list, m)
	end
	for _, p in ipairs(Players:GetPlayers()) do
		if p.Character then
			table.insert(list, p.Character)
		end
	end
	dryParams.FilterDescendantsInstances = list
	-- (2026-12-05, user: "lag when im near raft": the raft and what's built on it are neither the surface nor the bottom -
	-- the surface ray stopped on them (no water here) and the bottom ray on its logs (shallow), so beside the raft every
	-- way looked blocked and the way round it was searched again each frame, dozens of rays. They're seen through for
	-- those two now; walls are still walls)
	local raftsToo = table.clone(list)
	for _, r in ipairs(CollectionService:GetTagged("Raft")) do
		table.insert(raftsToo, r)
	end
	local builds = workspace:FindFirstChild("Buildings")
	if builds then
		table.insert(raftsToo, builds)
	end
	floorParams.FilterDescendantsInstances = raftsToo
	wetParams.FilterDescendantsInstances = raftsToo
end
-- the water over x, z: its surface (nil = no water) and the bottom under it. (A boat or a raft over the water: it looks
-- under it - orcas swim under boats.)
local function waterAt(x, z, nearY)
	local from = Vector3.new(x, nearY + 60, z)
	local top
	for _ = 1, 4 do
		top = workspace:Raycast(from, Vector3.new(0, -140, 0), wetParams)
		if not top then
			return nil
		end
		if top.Material == Enum.Material.Water then
			break
		end
		if top.Instance:IsA("Terrain") then
			return nil
		end
		from = top.Position - Vector3.new(0, 0.05, 0)
		top = nil
	end
	if not top then
		return nil
	end
	local s = top.Position.Y
	local bottom = workspace:Raycast(Vector3.new(x, s - 0.2, z), Vector3.new(0, -200, 0), floorParams)
	return s, bottom and bottom.Position.Y or (s - 200)
end
-- someone in the water / on a boat
local function swimming(ch)
	local hum = ch:FindFirstChildOfClass("Humanoid")
	return hum ~= nil and hum:GetState() == Enum.HumanoidStateType.Swimming
end
local function onBoat(ch, surfaceY)
	local hum = ch:FindFirstChildOfClass("Humanoid")
	local root = ch:FindFirstChild("HumanoidRootPart")
	if not hum or not root or hum.Health <= 0 then
		return false
	end
	if hum.SeatPart then
		return true
	end
	-- (standing on something - a raft, a boat - floating at the surface out on the water)
	local h = root.Position.Y - surfaceY
	return h > 0 and h < 9 and hum.FloorMaterial ~= Enum.Material.Air and hum.FloorMaterial ~= Enum.Material.Water and hum:GetState() ~= Enum.HumanoidStateType.Swimming
end
local function playerRoots(near, within)
	local list = {}
	for _, p in ipairs(Players:GetPlayers()) do
		local ch = p.Character
		local root = ch and ch:FindFirstChild("HumanoidRootPart")
		if root and (root.Position - near).Magnitude < within then
			table.insert(list, root.Position)
		end
	end
	return list
end
local function crouching(ch)
	local hum = ch:FindFirstChildOfClass("Humanoid")
	return hum ~= nil and hum.WalkSpeed <= 9
end
local function angryAt(model, player)
	local v = model:GetAttribute("Angry_" .. player.UserId)
	return typeof(v) == "number" and v > serverNow()
end

-- the baked clips (shared)
local clipCache = {}
local function loadClip(ms)
	local ok, data = pcall(require, ms)
	if not ok or not data then
		return nil
	end
	local key = ms.Name .. "|" .. tostring(data.length) .. "|" .. tostring(data.frames)
	if clipCache[key] then
		return clipCache[key]
	end
	local frames = {}
	for bn, nums in pairs(data.data) do
		local list = {}
		for i = 1, #nums, 7 do
			table.insert(list, CFrame.new(nums[i], nums[i + 1], nums[i + 2], nums[i + 3], nums[i + 4], nums[i + 5], nums[i + 6]))
		end
		frames[bn] = list
	end
	local clip = { length = data.length, count = data.frames, loop = data.loop, frames = frames }
	clipCache[key] = clip
	return clip
end
local function sample(clip, t, bn)
	local list = clip.frames[bn]
	if not list then
		return CFrame.identity
	end
	if #list == 1 then
		return list[1]
	end
	t = clip.loop and (t % clip.length) or math.clamp(t, 0, clip.length)
	local f = t / clip.length * (clip.count - 1)
	local i0 = math.floor(f)
	return list[math.clamp(i0 + 1, 1, #list)]:Lerp(list[math.clamp(i0 + 2, 1, #list)], f - i0)
end

-- a strike landing on the local player: reported by their own client (the server checks it, does the damage) - and a
-- shake of the camera
local shake = 0
-- (UPDATE 140: player = whom it lands on; another player's goes to their own screen, which sends it - AnimalSync, no
-- shake here)
local function sendStrike(model, kind, player)
	local remote = model:FindFirstChild("Strike")
	local body = model:FindFirstChildWhichIsA("MeshPart")
	local other = player and player ~= game:GetService("Players").LocalPlayer and player or nil
	-- (a shield facing it takes it - ShieldRule: no shake; the server is told which way it came)
	local okRule, rule = pcall(require, game:GetService("ReplicatedStorage"):FindFirstChild("ShieldRule"))
	local shielded, way = false, nil
	if okRule and body then
		shielded, way = rule.check((other or game:GetService("Players").LocalPlayer).Character, body.Position)
	end
	if other then
		if remote and remote:IsA("RemoteEvent") then
			AnimalSync.strike(other, remote, kind, way)
		end
		return
	end
	if not shielded then
		shake = 1.3
	end
	if remote and remote:IsA("RemoteEvent") then
		remote:FireServer(kind, way)
	end
end
pcall(function()
	RunService:BindToRenderStep("OrcaStrikeShake", Enum.RenderPriority.Camera.Value + 1, function(dt)
		if shake <= 0 then
			return
		end
		local cam = workspace.CurrentCamera
		local k = math.min(1, shake) ^ 2
		local t = os.clock() * 30
		cam.CFrame *= CFrame.Angles(math.noise(t, 0) * k * 0.07, math.noise(0, t) * k * 0.07, math.noise(t, t) * k * 0.04)
		shake = math.max(0, shake - dt * 2)
	end)
end)

-- TEST: the U key - attack mode on / off (the server answers with the new state: a note on screen)
if TEST_U_KEY then
	UserInputService.InputBegan:Connect(function(input, processed)
		if processed or input.KeyCode ~= Enum.KeyCode.U then
			return
		end
		local remote = ReplicatedStorage:FindFirstChild("OrcaTestAnger")
		if remote and remote:IsA("RemoteEvent") then
			remote:FireServer()
		end
	end)
	task.spawn(function()
		local remote = ReplicatedStorage:WaitForChild("OrcaTestAnger", 60)
		if remote and remote:IsA("RemoteEvent") then
			remote.OnClientEvent:Connect(function(on)
				pcall(function()
					StarterGui:SetCore("SendNotification", { Title = "Orcas", Text = on and "Attack mode ON - they're coming for you" or "Attack mode OFF - they calm down", Duration = 3 })
				end)
			end)
		end
	end)
end

-- the pods: orcas put in the same water (homes within POD_RANGE) live as one pod; the first one leads
local POD_RANGE = 300
local pods = {}
local function gridKey(ix, iz)
	return (ix + 500) * 1000 + (iz + 500)
end

-- ============================================================================================
-- one orca
-- ============================================================================================
local function startOrca(model)
	-- (with streaming on, the model is there at once but its body only comes in as you get near: it waits for it)
	local body = model:FindFirstChildWhichIsA("MeshPart")
	while not body and model.Parent do
		task.wait(0.5)
		body = model:FindFirstChildWhichIsA("MeshPart")
	end
	if not body then
		return nil
	end
	local folder = model:WaitForChild("OrcaClips", 20)
	local clips = {}
	for _, n in ipairs({ "Idle", "Swim", "Attack", "Eat" }) do
		clips[n] = folder and folder:FindFirstChild(n) and loadClip(folder[n])
		if not clips[n] then
			warn("OrcaBrain: " .. model:GetFullName() .. " is missing OrcaClips." .. n)
			return nil
		end
	end
	body.Anchored = true
	-- (solid: players can't swim into it - its hitbox is the mesh's own shape, PreciseConvexDecomposition)
	body.CanCollide = true
	local bones, boneList = {}, {}
	for _, b in ipairs(body:GetDescendants()) do
		if b:IsA("Bone") then
			b.Transform = CFrame.identity
			bones[b.Name] = b
			table.insert(boneList, b)
		end
	end
	-- the back (head to tail), each with its axes (in its own space) for bending sideways and up / down; the pectoral
	-- fins with the axis that flaps them
	local back = {}
	for i, n in ipairs({ "BackA_M", "BackB_M", "BackC_M", "BackD_M", "BackE_M", "BackF_M" }) do
		local b = bones[n]
		if b then
			local rest = body.CFrame:ToObjectSpace(b.WorldCFrame)
			table.insert(back, { bone = b, side = rest:VectorToObjectSpace(Vector3.yAxis), lift = rest:VectorToObjectSpace(Vector3.xAxis), share = i / 6 })
		end
	end
	local pecs = { L = {}, R = {} }
	for _, side in ipairs({ "L", "R" }) do
		for i = 1, 3 do
			local b = bones["BodyFinSide" .. i .. "_" .. side]
			if b then
				local rest = body.CFrame:ToObjectSpace(b.WorldCFrame)
				table.insert(pecs[side], { bone = b, axis = rest:VectorToObjectSpace(Vector3.zAxis) })
			end
		end
	end
	local snout = bones.JawEnd_M or bones.HeadEnd_M or bones.Head_M
	local rootBone = bones.Root_M
	local flukes = { bones.joint3_L, bones.joint3_R, bones.BackF_M }

	refreshIgnore()
	-- where it was put: in water? (one put on dry land - the test baseplate - just lies there, the tail moving now and
	-- then: it can't go anywhere)
	local start = body.Position - Vector3.new(0, SPINE_UP, 0)
	local surfaceY, bottomY = waterAt(start.X, start.Z, start.Y)
	local inWater = surfaceY ~= nil and surfaceY - bottomY >= BOTTOM_CLEAR + SURFACE_Y + 3
	local home = AnimalSync.home(model, start) -- (UPDATE 140: its home from its first start, on any screen)

	-- its pod (the orcas in the same water); the first one leads; a map of the pod's water (cells deep enough), once
	local pod
	for _, p in ipairs(pods) do
		if inWater and p.surface and math.abs(p.surface - surfaceY) < 3 and flatDist(p.home, start) < POD_RANGE then
			pod = p
			break
		end
	end
	if not pod then
		pod = { members = {}, home = start, surface = surfaceY, cells = {}, open = {}, grid = {}, bored = {}, left = 0 }
		if inWater then
			-- (in the list at once, still being mapped - another orca starting meanwhile waits for it; the map is made a few
			-- hundred cells a frame: ~6,000 rays in one frame was a stall at join - 2026-11-29)
			pod.mapping = true
			table.insert(pods, pod)
			local count = 0
			for dx = -220, 220, 8 do
				for dz = -220, 220, 8 do
					count += 1
					if count % 300 == 0 then
						task.wait()
					end
					local s, b = waterAt(start.X + dx, start.Z + dz, surfaceY)
					if s and math.abs(s - surfaceY) < 3 and s - b >= BOTTOM_CLEAR + SURFACE_Y + 6 then
						local c = Vector3.new(start.X + dx, s, start.Z + dz)
						table.insert(pod.cells, c)
						pod.grid[gridKey(dx / 8, dz / 8)] = { p = c, ix = dx / 8, iz = dz / 8 }
					end
				end
			end
			-- (each cell's distance from the edge of the water: 1 = at the edge; spread inward)
			local queue = {}
			for _, cell in pairs(pod.grid) do
				for ox = -1, 1 do
					for oz = -1, 1 do
						if not cell.clear and not pod.grid[gridKey(cell.ix + ox, cell.iz + oz)] then
							cell.clear = 1
							table.insert(queue, cell)
						end
					end
				end
			end
			local qi = 1
			while qi <= #queue do
				local cell = queue[qi]
				qi += 1
				for ox = -1, 1 do
					for oz = -1, 1 do
						local n = pod.grid[gridKey(cell.ix + ox, cell.iz + oz)]
						if n and not n.clear then
							n.clear = cell.clear + 1
							table.insert(queue, n)
						end
					end
				end
			end
			for _, cell in pairs(pod.grid) do
				cell.clear = cell.clear or 99
				if cell.clear >= OPEN_CLEAR then
					table.insert(pod.open, cell.p)
				end
			end
			if #pod.open == 0 then
				pod.open = pod.cells
			end
			pod.mapping = nil
		end
	elseif pod.mapping then
		local giveUp = os.clock() + 30
		while pod.mapping and model.Parent and os.clock() < giveUp do
			task.wait(0.2)
		end
	end
	local cells = pod.cells

	local position = inWater and Vector3.new(start.X, math.clamp(start.Y, bottomY + BOTTOM_CLEAR, surfaceY - SURFACE_Y), start.Z) or start
	local heading = flatOf(body.CFrame.LookVector)
	local speed = CRUISE_MIN
	local vy = 0
	local roll, pitch, turnRate = 0, 0, 0

	local me = {
		model = model, pos = position, heading = heading, speed = speed, pod = pod,
		swimT = rng:NextNumber(0, clips.Swim.length), idleT = 0, attackT = nil, attackW = 0, eatT = nil, eatW = 0,
		breathAt = now + rng:NextNumber(2, 10), breathT = nil, logT = nil, rollGoal = 0, pace = CRUISE_MIN,
		leap = nil, spy = nil, lob = nil, pec = nil, belly = nil, tailT = nil, tailSign = 1, shakeT = nil,
		displayAt = now + between(DISPLAY_GAP), porpoiseAt = 0, cur = nil, strike = nil, fgoal = nil, chase = nil,
	}
	if inWater then
		table.insert(pod.members, me)
	end

	-- spots in its water
	local open = pod.open
	local function farCell(from, minD)
		for _ = 1, 25 do
			local c = open[rng:NextInteger(1, math.max(1, #open))]
			if c and flatDist(c, from) >= minD then
				return c
			end
		end
		return open[rng:NextInteger(1, math.max(1, #open))] or home
	end
	local function nearCell(from, maxD)
		for _ = 1, 25 do
			local c = open[rng:NextInteger(1, math.max(1, #open))]
			if c and flatDist(c, from) <= maxD then
				return c
			end
		end
		return from
	end
	-- the map: the cell at a point; the nearest cell at least minClear from the shore; a route (A*) between two points
	local function cellAt(p)
		local ix = math.floor((p.X - pod.home.X) / 8 + 0.5)
		local iz = math.floor((p.Z - pod.home.Z) / 8 + 0.5)
		return pod.grid[gridKey(ix, iz)], ix, iz
	end
	local function nearestNav(p, minClear)
		local c, ix, iz = cellAt(p)
		if c and c.clear >= minClear then
			return c
		end
		for r = 1, 14 do
			local best, bd = nil, math.huge
			for ox = -r, r do
				for oz = -r, r do
					if math.max(math.abs(ox), math.abs(oz)) == r then
						local n = pod.grid[gridKey(ix + ox, iz + oz)]
						if n and n.clear >= minClear then
							local d = flatDist(n.p, p)
							if d < bd then
								best, bd = n, d
							end
						end
					end
				end
			end
			if best then
				return best
			end
		end
		return nil
	end
	-- a point moved to where there's room for it (the nearest spot minClear cells from the shore), kept at its height
	local function roomy(p, minClear)
		local c = nearestNav(p, minClear or 2)
		return c and Vector3.new(c.p.X, p.Y, c.p.Z) or p
	end
	local function hasRoom(p, minClear)
		local c = cellAt(p)
		return c ~= nil and c.clear >= (minClear or 2)
	end
	local function findPath(fromP, toP)
		local a = nearestNav(fromP, 1)
		local z = nearestNav(toP, 2) or nearestNav(toP, 1)
		if not a or not z then
			return nil
		end
		local openList, g, came, closed, fs = { a }, { [a] = 0 }, {}, {}, { [a] = flatDist(a.p, z.p) }
		local iter = 0
		while #openList > 0 and iter < 3000 do
			iter += 1
			local bi, bf = 1, fs[openList[1]]
			for i = 2, #openList do
				if fs[openList[i]] < bf then
					bi, bf = i, fs[openList[i]]
				end
			end
			local cur = table.remove(openList, bi)
			if cur == z then
				local path = {}
				while cur do
					table.insert(path, 1, cur.p)
					cur = came[cur]
				end
				return path
			end
			closed[cur] = true
			for ox = -1, 1 do
				for oz = -1, 1 do
					if ox ~= 0 or oz ~= 0 then
						local n = pod.grid[gridKey(cur.ix + ox, cur.iz + oz)]
						if n and not closed[n] then
							local step = (ox ~= 0 and oz ~= 0) and 11.3 or 8
							local cost = step * (n.clear == 1 and 4 or (n.clear == 2 and 1.5 or 1))
							local ng = g[cur] + cost
							if not g[n] or ng < g[n] then
								if not g[n] then
									table.insert(openList, n)
								end
								g[n], came[n], fs[n] = ng, cur, ng + flatDist(n.p, z.p)
							end
						end
					end
				end
			end
		end
		return nil
	end
	local function closestCell(to)
		local best, bd = nil, math.huge
		for _, c in ipairs(cells) do
			local d = flatDist(c, to)
			if d < bd then
				best, bd = c, d
			end
		end
		return best, bd
	end
	local function myIndex()
		return table.find(pod.members, me) or 1
	end
	local function leader()
		return pod.members[1] or me
	end
	-- the water along a straight line ahead deep enough (a leap / a breach lands in it)
	local function laneClear(dir, dist, need)
		for k = 1, 4 do
			local p = position + dir * (dist * k / 4)
			local s, b = waterAt(p.X, p.Z, position.Y)
			if not s or s - b < need then
				return false
			end
		end
		return not workspace:Raycast(position, dir * dist, dryParams)
	end

	-- ---- the pod's choices (made by the leader)
	local function newMode()
		local w = night() and MODES_NIGHT or MODES_DAY
		local m = pick(w)
		pod.mode = m
		pod.left = between(MODE_TIME[m]) * (night() and m == "rest" and 1.6 or 1)
		pod.fast = m == "travel" and rng:NextNumber() < FAST_CHANCE
		pod.pace = m == "travel" and (pod.fast and between({ FAST_MIN, FAST_MAX }) or between({ CRUISE_MIN, CRUISE_MAX })) * (night() and 0.85 or 1) or REST_SPEED
		local L = leader()
		pod.goal = farCell(L.pos, m == "rest" and 40 or 70)
		pod.center = nearCell(L.pos, 30)
		pod.target = nil
		for _, o in ipairs(pod.members) do
			o.cur, o.strike, o.chase, o.fgoal = nil, nil, nil, nil
			o.socR = rng:NextNumber(12, 26)
			local cc = cellAt(pod.center or L.pos)
			if cc then
				o.socR = math.min(o.socR, math.max(10, cc.clear * 8 - 8))
			end
			o.socDir = rng:NextNumber() < 0.5 and -1 or 1
		end
	end
	-- someone about in or on its water, nearest first (not those it's left be)
	local function personAbout(s)
		local L = leader()
		local best, bestD = nil, math.huge
		for _, p in ipairs(Players:GetPlayers()) do
			local ch = p.Character
			local root = ch and ch:FindFirstChild("HumanoidRootPart")
			local hum = ch and ch:FindFirstChildOfClass("Humanoid")
			if root and hum and hum.Health > 0 and not (pod.bored[p] and now < pod.bored[p]) then
				local d = flatDist(root.Position, L.pos)
				if d < NOTICE * (crouching(ch) and 0.6 or 1) and d < bestD then
					local ws = waterAt(root.Position.X, root.Position.Z, root.Position.Y)
					if ws and math.abs(ws - s) < 4 then
						local kind = swimming(ch) and "swimmer" or (onBoat(ch, ws) and "boat" or nil)
						if kind then
							best, bestD = { player = p, character = ch, root = root, kind = kind }, d
						end
					end
				end
			end
		end
		return best
	end
	-- someone the pod is angry at, near its water: in it (a swimmer), on a boat, or on the shore
	local function angryTarget(s)
		local L = leader()
		local best, bestD = nil, ANGRY_RANGE
		for _, p in ipairs(Players:GetPlayers()) do
			local ch = p.Character
			local root = ch and ch:FindFirstChild("HumanoidRootPart")
			local hum = ch and ch:FindFirstChildOfClass("Humanoid")
			if root and hum and hum.Health > 0 and angryAt(model, p) then
				local d = flatDist(root.Position, L.pos)
				if d < bestD then
					local ws, wb = waterAt(root.Position.X, root.Position.Z, root.Position.Y)
					local kind = "shore"
					if ws and math.abs(ws - s) < 4 then
						if swimming(ch) then
							kind = ws - wb >= BOTTOM_CLEAR + SURFACE_Y + 2 and "swimmer" or "shallows"
						elseif onBoat(ch, ws) then
							kind = root.Position.Y - ws <= 6 and "boat" or "high"
						end
					end
					best, bestD = { player = p, character = ch, root = root, kind = kind }, d
				end
			end
		end
		return best
	end
	local function podThink(s, dt)
		pod.left -= dt
		-- angry at someone: the hunt (until the anger's over, they're dead or gone)
		local a = angryTarget(s)
		if a then
			if pod.mode ~= "hunt" or not pod.target or pod.target.player ~= a.player then
				pod.mode = "hunt"
				pod.nextStrikeAt = now + rng:NextNumber(0.8, 1.6)
				pod.strikeBy = nil
				pod.ringAngle = rng:NextNumber(0, 2 * math.pi)
				pod.ringDir = rng:NextNumber() < 0.5 and -1 or 1
				for _, o in ipairs(pod.members) do
					o.strike, o.cur, o.chase, o.spy, o.lob, o.pec, o.belly, o.logT = nil, nil, nil, nil, nil, nil, nil, nil
				end
			end
			pod.target = a
			return
		elseif pod.mode == "hunt" then
			-- (calm again)
			if pod.target then
				pod.bored[pod.target.player] = now + CALM_LEAVE
			end
			newMode()
			return
		end
		-- curious about someone: until it's done, they've gone, or the time's up
		if pod.mode == "curious" then
			local t = pod.target
			local ok = t and t.player.Parent == Players and t.character.Parent and t.root.Parent
			local ws = ok and waterAt(t.root.Position.X, t.root.Position.Z, t.root.Position.Y)
			local still = ok and ws and (swimming(t.character) and "swimmer" or (onBoat(t.character, ws) and "boat" or nil))
			local allDone = true
			for _, o in ipairs(pod.members) do
				if not o.cur or o.cur.phase ~= "done" then
					allDone = false
				end
			end
			if not still or now > pod.curiousUntil or allDone then
				if t then
					pod.bored[t.player] = now + between(CURIOUS_BORED)
				end
				newMode()
			else
				t.kind = still
			end
			return
		end
		if now >= (pod.scanAt or 0) then
			pod.scanAt = now + 0.5
			local p = personAbout(s)
			if p then
				pod.mode = "curious"
				pod.target = p
				pod.curiousUntil = now + between(CURIOUS_TIME)
				for i, o in ipairs(pod.members) do
					o.chase, o.spy, o.lob, o.pec, o.belly, o.logT = nil, nil, nil, nil, nil, nil
					o.cur = {
						phase = "approach", passes = rng:NextInteger(CURIOUS_PASSES[1], CURIOUS_PASSES[2]),
						side = (i % 2 == 0) and -1 or 1, wait = (i - 1) * rng:NextNumber(1.5, 3.5),
					}
				end
				return
			end
		end
		if not pod.mode or pod.left <= 0 then
			newMode()
		end
	end

	-- ---- steering: head for the goal, turning no faster than turnMax; the water ahead looked at (its body is long:
	-- it looks past its own snout) - shallow water, the shore, anything solid at its depth: it bends away early, to the
	-- side with more room. (maxLook: going at someone, it looks no further than them.) Podmates: it keeps off them.
	local function steer(goal, turnMax, dt, maxLook)
		local want = flatOf(goal - position)
		local look = math.min(HALF_LEN + 6 + speed * 1.2, math.max(HALF_LEN + 4, maxLook or math.huge))
		local function clear(dir, dist)
			for _, k in ipairs({ 0.5, 1 }) do
				local p = position + dir * (dist * k)
				local s, b = waterAt(p.X, p.Z, position.Y)
				if not s or s - b < BOTTOM_CLEAR + SURFACE_Y + 3 then
					return false
				end
			end
			return not workspace:Raycast(position, dir * dist, dryParams)
		end
		if not clear(want, look) then
			local best, bestScore = nil, -math.huge
			for _, a in ipairs({ 0.4, -0.4, 0.8, -0.8, 1.3, -1.3, 1.9, -1.9, 2.6, -2.6 }) do
				local d = rotateFlat(want, a)
				if clear(d, look) then
					local score = -math.abs(a) + d:Dot(heading) * 0.5
					if score > bestScore then
						best, bestScore = d, score
					end
				end
			end
			want = best or -heading
		end
		-- (podmates: away from one whose body is close to its own - the closest points of the two bodies; on a run at
		-- someone it holds its line)
		local h1, t1 = spineOf(me)
		for _, o in ipairs(pod.members) do
			if o ~= me and not attacking(me) then
				local h2, t2 = spineOf(o)
				local p, q = segClosest(h1, t1, h2, t2)
				local rel = q - p
				local d = Vector3.new(rel.X, 0, rel.Z).Magnitude
				if d < 13 and math.abs(rel.Y) < 7 then
					local away = d > 0.1 and flatOf(-rel) or heading:Cross(Vector3.yAxis)
					want = flatOf(want + away * (13 - d) / 13 * 1.8)
				end
			end
		end
		-- (friendly: off players its body would come near - the closest point of its body to them)
		if pod.mode ~= "hunt" then
			for _, rp in ipairs(playerRoots(position, HALF_LEN + PLAYER_SPACE + 6)) do
				local ab = t1 - h1
				local k = math.clamp((rp - h1):Dot(ab) / ab:Dot(ab), 0, 1)
				local rel = rp - (h1 + ab * k)
				local d = Vector3.new(rel.X, 0, rel.Z).Magnitude
				if d < PLAYER_SPACE and math.abs(rel.Y) < PLAYER_GAP then
					want = flatOf(want - flatOf(rel) * (PLAYER_SPACE - d) / PLAYER_SPACE * 2)
				end
			end
		end
		me.want = want
		local angle = signedAngle(heading, want)
		local wantRate = math.clamp(angle * (attacking(me) and 5 or 1.5), -turnMax, turnMax)
		me.yawRate = damp(me.yawRate or 0, wantRate, attacking(me) and YAW_ACCEL_FAST or YAW_ACCEL, dt)
		turnRate = me.yawRate
		heading = rotateFlat(heading, me.yawRate * dt)
	end
	-- going somewhere: near (or straight in the clear), straight at it; else along a route round the banks
	local function navSteer(goal, turnMax, dt, maxLook)
		local d = flatDist(goal, position)
		if d > 24 then
			if not me.pathGoal or flatDist(me.pathGoal, goal) > 20 or now > (me.pathAt or 0) then
				me.path = findPath(position, goal)
				me.pathI, me.pathGoal, me.pathAt = 1, goal, now + 4
			end
			local path = me.path
			if path and #path > 1 then
				while me.pathI < #path and flatDist(path[me.pathI], position) < 18 do
					me.pathI += 1
				end
				if me.pathI < #path then
					local wp = path[me.pathI]
					steer(Vector3.new(wp.X, position.Y, wp.Z), turnMax, dt)
					return
				end
			end
		end
		steer(goal, turnMax, dt, maxLook)
	end
	-- how far the body there (at that heading and angle) is into the bottom, the banks or anything solid (0 = clear)
	local function bodyScore(p, dir, pch)
		local lk = dir * math.cos(pch) + Vector3.new(0, math.sin(pch), 0)
		local right = dir:Cross(Vector3.yAxis)
		local score = 0
		for _, pr in ipairs(BODY_PROBES) do
			local e = p + lk * pr[1] + right * pr[2]
			local es, eb = waterAt(e.X, e.Z, e.Y)
			if not es then
				score += 3
			else
				score += math.max(0, eb + pr[3] + 0.3 - e.Y)
				if e.Y > es then
					-- (above the water: anything solid round it?)
					if workspace:Raycast(e + Vector3.new(0, 2, 0), Vector3.new(0, -2 - pr[3], 0), dryParams) then
						score += 1
					end
				end
			end
		end
		local hit = workspace:Raycast(p - lk * HALF_LEN, lk * (2 * HALF_LEN), dryParams)
		if hit then
			score += 2 + (HALF_LEN * 2 - (hit.Position - (p - lk * HALF_LEN)).Magnitude) * 0.2
		end
		return score
	end
	-- one step: where it gets to (kept between the bottom and the surface - easing down, never lifted more than a little
	-- in one step), or nil: no water there, or the bottom rising there like a wall
	local function stepTo(p, topY, dt)
		local ns, nb = waterAt(p.X, p.Z, p.Y)
		if not ns then
			return nil
		end
		local maxY = ns - topY
		local floor = nb + BOTTOM_CLEAR
		local allow = math.max(0.3, flatDist(p, position) * 0.45)
		if floor > maxY or floor - p.Y > allow then
			return nil
		end
		local q = Vector3.new(p.X, math.clamp(p.Y, floor, math.max(maxY, p.Y - 4 * dt)), p.Z)
		-- the whole body, not just its middle (the user: parts of them went into the terrain): no step that puts any of it
		-- further into the bottom, a bank or anything solid than it is now
		local dir = flatDist(p, position) > 0.01 and flatOf(p - position) or heading
		-- (stuck 2 s or more: any way out goes - a brief graze beats being frozen)
		if bodyScore(q, dir, pitch) > (me.score or 0) + ((me.blockT or 0) > 2 and 0.15 or 0.02) then
			return nil
		end
		return q
	end
	-- places in the pod's line (the leader sorts them every few seconds): side by side with the leader, each follower on
	-- the side it's already on - never cutting across the leader - the nearer one closer in
	local function assignSlots()
		local L = leader()
		local right = L.heading:Cross(Vector3.yAxis)
		local left, rightSide = {}, {}
		for i = 2, #pod.members do
			local o = pod.members[i]
			local lat = (o.pos - L.pos):Dot(right)
			table.insert(lat < 0 and left or rightSide, { o = o, lat = math.abs(lat) })
		end
		table.sort(left, function(a, b) return a.lat < b.lat end)
		table.sort(rightSide, function(a, b) return a.lat < b.lat end)
		for k, e in ipairs(left) do
			e.o.slot = -k
		end
		for k, e in ipairs(rightSide) do
			e.o.slot = k
		end
		pod.slotsAt = now + 2
	end
	-- a place in the pod's line: side by side with the leader, a little behind
	local function slotPoint(gap)
		local L = leader()
		if not me.slot or now >= (pod.slotsAt or 0) then
			assignSlots()
		end
		local slot = me.slot or 1
		local right = L.heading:Cross(Vector3.yAxis)
		return L.pos + right * slot * gap - L.heading * (3 * math.abs(slot)) + L.heading * 14
	end
	-- following the leader in its line: steering to its place, the pace matched (catching up if behind)
	local function followLine(gap, dt)
		local L = leader()
		local p = slotPoint(gap)
		local single = not hasRoom(p, 1)
		if single then
			-- (no room beside the leader - a bank: in single file behind it, keeping a body length back)
			p = L.pos - L.heading * (2 * HALF_LEN + 6) * math.abs(me.slot or 1)
		end
		local right = L.heading:Cross(Vector3.yAxis)
		local rel = position - L.pos
		local lat, along = rel:Dot(right), rel:Dot(L.heading)
		local inLine = single or math.abs(lat) >= gap * 0.6
		if single then
			steer(p, TURN_SOCIAL, dt)
			return math.clamp(L.speed + ((p - position):Dot(L.heading)) * 0.4, 2, L.speed + 6)
		end
		if not inLine and along < 8 and along > -2 * HALF_LEN - 8 then
			-- (right behind / beside the leader: out to its side first - never into its tail)
			p = L.pos + right * (me.slot or 1) * gap + L.heading * (along + 8)
		end
		steer(p, TURN_SOCIAL, dt)
		local behind = (p - position):Dot(L.heading) - 14
		local pace = math.clamp(L.speed + behind * 0.5, 2, math.max(L.speed + 10, 18))
		return inLine and pace or math.min(pace, L.speed + 2)
	end
	-- a leap: launched along its heading (horizontal speed, rise speed) - only into deep enough water
	local function startLeap(hSpeed, rise, rollTo, kind)
		local flight = 2 * rise / GRAVITY
		if not laneClear(heading, hSpeed * flight + HALF_LEN, BOTTOM_CLEAR + SURFACE_Y + 8) then
			return false
		end
		me.leap = { v = heading * hSpeed, vy = rise, rollTo = rollTo or 0, kind = kind }
		return true
	end

	-- ---- what it does, by the pod's mode: sets the speed, the steering, the depth (the spine's height), the roll
	local function act(dt, s, b)
		-- (got stuck against the bank: back to open water first, slowly, whatever else it was doing)
		if me.escape then
			if now < me.escape.untilT and flatDist(me.escape.goal, position) > 10 then
				steer(me.escape.goal, TURN_SOCIAL, dt)
				return 5, s - SHALLOW_Y, 0, SURFACE_Y
			end
			me.escape = nil
			me.blockT = 0
		end
		local mode = pod.mode
		local L = leader()
		local isLeader = L == me
		local tSpeed, depth, rollTo = CRUISE_MIN, s - SHALLOW_Y, 0
		local topY = SURFACE_Y
		local breathGap = BREATH_TRAVEL
		local t = pod.target

		if mode == "hunt" and t and t.root.Parent then
			-- ======== angry: the pod circles them, taking turns to attack
			local tp = t.root.Position
			local v = t.root.AssemblyLinearVelocity
			local d = flatDist(tp, position)
			local reachable = t.kind == "swimmer" or t.kind == "boat"
			local center = tp
			if not reachable then
				-- (can't get at them - on the shore, in the shallows: patrolling the water nearest them, fins up)
				center = closestCell(tp) or tp
			end
			local st = me.strike
			if not st and reachable and pod.strikeBy == nil and now >= (pod.nextStrikeAt or 0) then
				-- (my turn? the one best placed - not too close, not too far - goes)
				local bestO, bestS = nil, -math.huge
				for _, o in ipairs(pod.members) do
					local od = flatDist(o.pos, tp)
					local sc = (o.strike and -1000 or 0) - math.abs(od - 22) + rng:NextNumber(0, 6)
					if sc > bestS then
						bestO, bestS = o, sc
					end
				end
				if bestO == me then
					local kind
					local fleeing = Vector3.new(v.X, 0, v.Z).Magnitude > 8
					if t.kind == "boat" then
						kind = "lunge"
					elseif fleeing then
						kind = rng:NextNumber() < 0.6 and "bite" or "ram"
					elseif tp.Y > s - 5 then
						local r = rng:NextNumber()
						kind = r < 0.35 and "tail" or (r < 0.75 and "bite" or "ram")
					else
						kind = rng:NextNumber() < 0.55 and "bite" or "ram"
					end
					me.strike = { kind = kind, phase = (fleeing or d >= STRIKE_OUT * 0.75) and "turn" or "set", t = 0, side = rng:NextNumber() < 0.5 and -1 or 1 }
					pod.strikeBy = me
					st = me.strike
				end
			end
			if st and not reachable then
				me.strike, st = nil, nil
				pod.strikeBy = nil
			end
			if st then
				st.t += dt
				local aim = tp
				local reach
				if st.kind == "tail" then
					-- (it passes beside them, rolled on its side, and swings its flukes into them: on its run, along a line
					-- fixed when it set off - straight past them)
					if st.phase == "charge" then
						st.dir = st.dir or flatOf(tp - position)
						aim = tp + st.dir:Cross(Vector3.yAxis) * st.side * 7 + st.dir * ((position - tp):Dot(st.dir) + 25)
					else
						aim = tp + flatOf(tp - position):Cross(Vector3.yAxis) * st.side * 7
					end
				end
				if st.phase == "set" then
					-- (out to a run at them, dropping under them for a bite / a lunge)
					steer(roomy(tp + rotateFlat(flatOf(position - tp), st.side * 0.6) * (STRIKE_OUT + 8), 2), TURN_FAST, dt)
					tSpeed = 26
					depth = (st.kind == "bite" or st.kind == "lunge") and (tp.Y - 9) or (st.kind == "tail" and (s - SURFACE_Y - 0.5) or tp.Y - 1)
					if d >= STRIKE_OUT or st.t > 3 then
						st.phase, st.t = "turn", 0
					end
				elseif st.phase == "turn" then
					steer(aim + Vector3.new(v.X, 0, v.Z) * 0.6, TURN_FAST * 1.6, dt, d + 4)
					tSpeed = Vector3.new(v.X, 0, v.Z).Magnitude > 8 and 26 or 14
					depth = st.kind == "lunge" and (s - SHALLOW_Y) or (st.kind == "tail" and (s - SURFACE_Y - 0.5) or (tp.Y - 3))
					local fleeing = Vector3.new(v.X, 0, v.Z).Magnitude > 8
					-- (on its run only once lined up AND at their height - from deep water it rises first)
					if ((heading:Dot(flatOf(aim - position)) > (fleeing and 0.6 or 0.93) or (fleeing and d < 24 and heading:Dot(flatOf(aim - position)) > 0.3)) and math.abs(position.Y - math.clamp(depth, b + BOTTOM_CLEAR, s - SURFACE_Y)) < (fleeing and 9 or 4)) or st.t > 4 then
						st.phase, st.t = "charge", 0
					end
				elseif st.phase == "charge" then
					-- (aimed where it'll meet them: their swim and its own speed - the intercept; from far out flat out, closing
					-- in a little slower, so it can turn with them; hard turns on the run)
					local vv = Vector3.new(v.X, 0, v.Z)
					local relT = Vector3.new(aim.X - position.X, 0, aim.Z - position.Z)
					local sp = math.max(speed, 20)
					local qa, qb, qc = vv:Dot(vv) - sp * sp, 2 * relT:Dot(vv), relT:Dot(relT)
					local disc = qb * qb - 4 * qa * qc
					local tI = (qa < -1e-3 and disc >= 0) and (-qb - math.sqrt(disc)) / (2 * qa) or d / sp
					local lead = vv * math.clamp(tI, 0, 1.2)
					steer(aim + lead, TURN_FAST * 2, dt, d + 4)
					tSpeed = st.kind == "tail" and TAIL_PASS_SPEED or math.clamp(18 + d * 1.2, 28, CHARGE_SPEED)
					if math.abs(signedAngle(heading, flatOf(aim + lead - position))) > 0.5 then
						-- (well off its line: slower, to turn in on them)
						tSpeed = math.min(tSpeed, 22)
					end
					if st.kind ~= "tail" then
						me.aimY, me.aimD = tp.Y - 0.5, d
					end
					local snoutP = snout.TransformedWorldCFrame.Position
					local lookNow = heading * math.cos(pitch) + Vector3.new(0, math.sin(pitch), 0)
					local function gapTo(a, b)
						local ab = b - a
						local k = math.clamp((tp - a):Dot(ab) / math.max(ab:Dot(ab), 1e-3), 0, 1)
						return (a + ab * k - tp).Magnitude
					end
					if st.kind == "bite" or st.kind == "lunge" then
						depth = st.kind == "lunge" and (s + 1) or (tp.Y - 1)
						topY = st.kind == "lunge" and -2 or 0.8
						reach = math.min((snoutP - tp).Magnitude, gapTo(snoutP, position + lookNow * HALF_LEN * 0.55) + 1.5)
						if not me.attackT and reach < BITE_REACH + speed * 0.3 then
							me.attackT = 0
						end
						if me.attackT and me.attackT > 0.05 and reach < BITE_REACH then
							st.phase, st.t, st.hit = "off", 0, true
							me.shakeT = 0
							speed = math.min(speed, 16)
							if t.player then -- (UPDATE 140: any player - sendStrike relays another's, AnimalSync)
								sendStrike(model, "bite", t.player)
							end
						end
					elseif st.kind == "ram" then
						depth = tp.Y - 1
						topY = 1
						reach = math.min((snoutP - tp).Magnitude, gapTo(snoutP, position) + 1)
						if reach < RAM_REACH + 1 then
							st.phase, st.t, st.hit = "off", 0, true
							speed = math.min(speed, 30)
							if t.player then -- (UPDATE 140: any player - sendStrike relays another's, AnimalSync)
								sendStrike(model, "ram", t.player)
							end
						end
					else
						-- (the tail strike: rolled on its side toward them; the flukes swing when they're at its tail)
						depth = s - SURFACE_Y - 0.5
						local right = heading:Cross(Vector3.yAxis)
						local rel = tp - position
						local sideNow = rel:Dot(right) >= 0 and 1 or -1
						rollTo = -sideNow * 1.5
						me.tailSign = 1
						local along = rel:Dot(heading)
						-- (the swing timed so the flukes come round as they reach them)
						if not me.tailT and along < -(HALF_LEN - speed * 0.3) and along > -HALF_LEN - 4 and math.abs(rel:Dot(right)) < 10 then
							me.tailT = 0
						end
						if me.tailT and me.tailT > 0.12 and me.tailT < 0.45 then
							for _, f in ipairs(flukes) do
								if f and (f.TransformedWorldCFrame.Position - tp).Magnitude < TAIL_REACH then
									st.phase, st.t, st.hit = "off", 0, true
									if t.player then -- (UPDATE 140: any player - sendStrike relays another's, AnimalSync)
										sendStrike(model, "tail", t.player)
									end
									break
								end
							end
						end
						if (me.tailT and me.tailT >= 0.6 and st.phase == "charge") or (not me.tailT and along < -HALF_LEN - 6) then
							st.phase, st.t = "off", 0
						end
					end
					-- (missed - gone past them: away and round again)
					if st.phase == "charge" and (st.t > 4.5 or (d > 10 and heading:Dot(flatOf(tp - position)) < -0.3 and st.kind ~= "tail")) then
						st.phase, st.t = "off", 0
					end
					if st.phase == "off" then
						-- (done: the next one may go now, while this one swims off - quickly, if they're fleeing)
						st.offDir = rotateFlat(heading, st.side * rng:NextNumber(0.6, 1.1))
						st.offTime = Vector3.new(v.X, 0, v.Z).Magnitude > 8 and rng:NextNumber(0.3, 0.6) or rng:NextNumber(0.9, 1.5)
						if pod.strikeBy == me then
							pod.strikeBy = nil
							pod.nextStrikeAt = now + between(STRIKE_GAP)
						end
					end
				else
					-- ("off": a bite holds on a moment, the head shaking; letting go, swimming off and round - then the next
					-- one's turn)
					if st.hit and (st.kind == "bite" or st.kind == "lunge") and st.t < 0.5 then
						steer(tp, TURN_FAST, dt, d + 4)
						tSpeed = 3
						depth = position.Y
						topY = st.kind == "lunge" and -2 or 0.8
					else
						steer(position + (st.offDir or heading) * 40, TURN_FAST, dt)
						tSpeed = 30
						depth = s - SHALLOW_Y
					end
					if st.t >= (st.offTime or 1.2) + (st.hit and 0.5 or 0) then
						me.strike = nil
					end
				end
			else
				-- (circling them, spaced round the ring, fins out at the surface - waiting for its turn)
				pod.ringAngle = (pod.ringAngle or 0) + (pod.ringDir or 1) * dt * 0.5 / math.max(1, #pod.members)
				local n = #pod.members
				local a = pod.ringAngle + (myIndex() - 1) * 2 * math.pi / math.max(1, n)
				local R = reachable and RING_R or 18
				local slot = center + Vector3.new(math.cos(a), 0, math.sin(a)) * R
				local rel = flatOf(position - center)
				local ahead = center + rotateFlat(rel, -(pod.ringDir or 1) * 0.5) * R
				local dd = flatDist(position, center)
				navSteer(roomy(dd > R + 15 and slot or ahead, 1), TURN_SOCIAL * 1.5, dt, dd + 6)
				tSpeed = dd > R + 15 and 30 or RING_SPEED
				depth = (not reachable or tp.Y > s - 6) and (s - SURFACE_Y - 0.3) or tp.Y
			end
			breathGap = nil
		elseif mode == "curious" and t and t.root.Parent and me.cur then
			-- ======== curious: coming over, passing by them (rolled toward them, looking), under them, a spyhop by a
			-- boat; escorting a boat that's moving
			local c = me.cur
			local tp = t.root.Position
			local tv = t.root.AssemblyLinearVelocity
			local d = flatDist(tp, position)
			local moving = Vector3.new(tv.X, 0, tv.Z).Magnitude > 8
			if c.wait and c.wait > 0 then
				c.wait -= dt
				navSteer(roomy(tp, 2), TURN_SOCIAL, dt, d + 6)
				tSpeed = CURIOUS_APPROACH * 0.7
				depth = s - SHALLOW_Y
			elseif moving and c.phase ~= "done" then
				-- (escorting: alongside, keeping pace, porpoising if it's fast)
				local dir = flatOf(tv)
				local spot = tp + dir:Cross(Vector3.yAxis) * c.side * 13 + dir * 4
				spot = roomy(spot, 1)
				navSteer(spot, TURN_SOCIAL * 1.4, dt)
				tSpeed = math.clamp(tv.Magnitude + (spot - position):Dot(dir) * 0.6, 6, 32)
				depth = s - SURFACE_Y - 1
				if tSpeed > 20 and now >= me.porpoiseAt then
					me.porpoiseAt = now + between(PORPOISE_GAP)
					startLeap(speed, PORPOISE_RISE, 0, "porpoise")
				end
			elseif c.phase == "approach" then
				navSteer(roomy(tp + flatOf(position - tp):Cross(Vector3.yAxis) * c.side * 14, 2), TURN_SOCIAL, dt, d + 6)
				tSpeed = CURIOUS_APPROACH
				depth = s - SHALLOW_Y
				if c.under == nil then
					c.under = t.kind == "swimmer" and rng:NextNumber() < 0.3
				end
				if c.under then
					depth = math.min(tp.Y - 11, s - SHALLOW_Y - 3)
				end
				if d < 45 then
					c.dir = flatOf(tp - position)
					local perp = c.dir:Cross(Vector3.yAxis)
					local function room(side)
						return hasRoom(tp + perp * side * PASS_OFFSET, 2) and hasRoom(tp + perp * side * PASS_OFFSET + c.dir * 25, 1)
					end
					if not c.under and not room(c.side) then
						c.side = -c.side
					end
					if c.under or room(c.side) then
						c.phase = "pass"
					elseif hasRoom(tp, 2) and t.kind == "swimmer" then
						c.under = true
						c.phase = "pass"
					else
						-- (no room to pass them here - by the bank: a look from where there's room, then done)
						c.phase = "done"
					end
				end
			elseif c.phase == "pass" then
				-- (by them on one side - or right under them - slowly, rolled so its belly and eye face them)
				local off = c.under and 0 or PASS_OFFSET
				local spot = tp + c.dir:Cross(Vector3.yAxis) * c.side * off + c.dir * ((position - tp):Dot(c.dir) + 25)
				navSteer(roomy(spot, 1), TURN_SOCIAL, dt, flatDist(spot, position) + 6)
				tSpeed = CURIOUS_PASS
				if c.under then
					depth = math.min(tp.Y - 11, s - SHALLOW_Y - 3)
				else
					depth = t.kind == "boat" and (s - SURFACE_Y - 0.5) or (tp.Y - 4)
					if d < 25 then
						local right = heading:Cross(Vector3.yAxis)
						rollTo = ((tp - position):Dot(right) >= 0 and 1 or -1) * 1.0
					end
				end
				if (tp - position):Dot(c.dir) < -18 then
					c.phase, c.away = "away", rng:NextNumber(2, 3.5)
					c.turnSide = rng:NextNumber() < 0.5 and -1 or 1
				end
			elseif c.phase == "away" then
				-- (on past, then round for another look)
				c.away -= dt
				navSteer(roomy(position + rotateFlat(heading, c.turnSide * 0.9) * 30, 2), TURN_SOCIAL, dt)
				tSpeed = CURIOUS_APPROACH * 0.8
				depth = s - SHALLOW_Y
				if c.away <= 0 then
					c.passes -= 1
					if c.passes > 0 then
						c.phase = "approach"
						c.under = nil
						c.side = rng:NextNumber() < 0.6 and -c.side or c.side
					elseif (t.kind == "boat" or rng:NextNumber() < 0.3) and s - b >= 19 and hasRoom(tp, 2) then
						c.phase = "spyApproach"
					else
						c.phase = "done"
					end
				end
			elseif c.phase == "spyApproach" then
				-- (up close to have a look: it stops beside them and rises head-up out of the water)
				navSteer(roomy(tp, 2), TURN_SOCIAL, dt, d + 4)
				tSpeed = d > 30 and 10 or 3
				depth = s - SHALLOW_Y
				if not hasRoom(position, 2) and d < 40 then
					c.phase = "done"
				elseif d < 26 or (d < 30 and speed < 4) then
					me.spy = { t = 0, hold = rng:NextNumber(4, 6), face = flatOf(tp - position) }
					c.phase = "spying"
				end
			elseif c.phase == "spying" then
				tSpeed = 0
				if not me.spy then
					c.phase = "done"
				end
			else
				-- ("done": hanging about near them a little, then off with the pod)
				local spot = roomy(tp + flatOf(position - tp) * 45, OPEN_CLEAR)
				navSteer(spot, TURN_SOCIAL, dt)
				tSpeed = 7
				depth = s - SHALLOW_Y
			end
			breathGap = BREATH_TRAVEL
		elseif mode == "travel" or mode == "rest" then
			-- ======== travelling / resting: in a line, side by side, the leader picking the way
			local gap = mode == "rest" and GAP_REST or GAP_TRAVEL
			if isLeader then
				if not pod.goal or flatDist(pod.goal, position) < 25 then
					pod.goal = farCell(position, mode == "rest" and 40 or 70)
				end
				navSteer(pod.goal, mode == "rest" and TURN_CRUISE * 0.7 or TURN_CRUISE, dt)
				tSpeed = pod.pace or CRUISE_MIN
			else
				tSpeed = followLine(gap, dt)
			end
			depth = s - (mode == "rest" and 6 or SHALLOW_Y)
			breathGap = mode == "rest" and BREATH_REST or BREATH_TRAVEL
			if mode == "travel" and pod.fast then
				-- (fast travel: porpoising - leaping along)
				depth = s - SURFACE_Y - 1
				breathGap = nil
				if now >= me.porpoiseAt and speed > 20 then
					me.porpoiseAt = now + between(PORPOISE_GAP)
					startLeap(speed, PORPOISE_RISE, 0, "porpoise")
				end
			end
			if mode == "rest" and me.logT then
				-- (logging: lying at the surface after a breath, barely moving)
				me.logT -= dt
				depth = s - LOG_Y
				topY = LOG_Y
				tSpeed = math.min(tSpeed, 2)
				if me.logT <= 0 then
					me.logT = nil
				end
			end
		elseif mode == "forage" then
			-- ======== foraging: spread out, each on its own, diving, bursts after fish, a catch - then up to eat it
			if not me.fgoal or flatDist(me.fgoal, position) < 14 then
				me.fgoal = nearCell(pod.center or position, 55)
			end
			if me.chase then
				me.chase.t += dt
				if me.chase.t > (me.chase.jinkAt or 0) then
					me.chase.jinkAt = me.chase.t + rng:NextNumber(0.3, 0.6)
					me.chase.dir = rotateFlat(heading, rng:NextNumber(-0.8, 0.8))
				end
				steer(position + (me.chase.dir or heading) * 30, TURN_FAST * 1.4, dt)
				tSpeed = BURST_SPEED
				depth = math.max(b + BOTTOM_CLEAR + 1, s - 13)
				if me.chase.t > me.chase.dur then
					-- (the catch)
					me.chase = nil
					me.attackT = 0
					me.eatSoon = now + 0.8
				end
			else
				navSteer(me.fgoal, TURN_SOCIAL, dt)
				tSpeed = FORAGE_SPEED
				depth = math.max(b + BOTTOM_CLEAR + 1, s - 12)
				if now >= (me.chaseAt or 0) then
					me.chaseAt = now + rng:NextNumber(7, 14)
					me.chase = { t = 0, dur = rng:NextNumber(1, 2) }
				end
			end
			if me.eatSoon and now >= me.eatSoon then
				-- (up to the surface with it, chewing)
				me.eatSoon = nil
				me.eatT = 0
				me.breathAt = now
			end
			if me.eatT then
				tSpeed = 4
			end
			breathGap = BREATH_FORAGE
		elseif mode == "social" then
			-- ======== playing: milling round each other near the surface, rolling, displays
			local C = pod.center or position
			local rel = flatOf(position - C)
			local R = me.socR or 18
			navSteer(roomy(C + rotateFlat(rel, -(me.socDir or 1) * 0.5) * R, 2), TURN_SOCIAL, dt)
			tSpeed = SOCIAL_SPEED
			depth = s - 4
			breathGap = BREATH_TRAVEL
			if now >= me.displayAt and not me.leap and not me.spy and not me.lob and not me.pec and not me.belly then
				me.displayAt = now + between(DISPLAY_GAP)
				local kind = pick(DISPLAYS)
				if kind == "breach" then
					me.breachRun = { t = 0 }
				elseif kind == "spyhop" and s - b >= 19 then
					me.spy = { t = 0, hold = rng:NextNumber(3, 5), face = rotateFlat(heading, rng:NextNumber(-1, 1)) }
				elseif kind == "lobtail" then
					me.lob = { t = 0, n = rng:NextInteger(2, 5) }
				elseif kind == "pecslap" then
					me.pec = { t = 0, n = rng:NextInteger(3, 6), side = rng:NextNumber() < 0.5 and -1 or 1 }
				else
					me.belly = { t = 0, dur = rng:NextNumber(5, 9), dir = rng:NextNumber() < 0.5 and -1 or 1 }
				end
			end
			if me.breachRun then
				-- (the run-up: deep, then flat out and up through the surface)
				local br = me.breachRun
				br.t += dt
				tSpeed = BREACH_SPEED
				depth = s - 9
				breathGap = nil
				if speed > BREACH_SPEED - 6 and math.abs(position.Y - (s - 9)) < 2.5 then
					me.breachRun = nil
					if not startLeap(speed * math.cos(BREACH_ANGLE), speed * math.sin(BREACH_ANGLE), (rng:NextNumber() < 0.5 and -1 or 1) * 1.7, "breach") then
						me.displayAt = now + 2
					end
				elseif br.t > 5 then
					me.breachRun = nil
				end
			end
			if me.belly then
				me.belly.t += dt
				rollTo = me.belly.dir * math.pi * math.clamp(math.min(me.belly.t, me.belly.dur - me.belly.t) / 1.5, 0, 1)
				if me.belly.t >= me.belly.dur then
					me.belly = nil
				end
			end
		else
			-- (nothing of its own to do: with the leader)
			if not isLeader then
				tSpeed = followLine(GAP_TRAVEL, dt)
			end
		end

		-- crossing a podmate's path: the later one in the pod goes under it (over it, if there's no room under); one on its
		-- run at someone never gives way - the others do
		local h1, t1 = spineOf(me)
		local mine = myIndex()
		for i, o in ipairs(pod.members) do
			if o ~= me and (i < mine or attacking(o)) and not me.leap and not attacking(me) then
				local h2, t2 = spineOf(o)
				local p, q = segClosest(h1, t1, h2, t2)
				if (q - p).Magnitude < 9 then
					me.dodge, me.dodgeUntil = o, now + 1.5
				end
			end
		end
		-- (a podmate's body just ahead: no running into it from behind)
		for _, o in ipairs(pod.members) do
			if o ~= me and not me.leap and not attacking(me) then
				local h2, t2 = spineOf(o)
				local p, q = segClosest(h1, t1, h2, t2)
				if (q - p).Magnitude < 10 and (q - position):Dot(heading) > HALF_LEN * 0.5 then
					tSpeed = math.min(tSpeed, math.max(2, o.speed * 0.8))
				end
			end
		end
		if me.dodge and me.dodgeUntil and now < me.dodgeUntil then
			local under = me.dodge.pos.Y - 8
			depth = under >= b + BOTTOM_CLEAR and math.min(depth, under) or math.max(depth, me.dodge.pos.Y + 8)
		else
			me.dodge = nil
		end

		-- the displays that hold it still (a spyhop, tail slaps, pectoral slaps)
		if me.lob then
			tSpeed = 1
			depth = s - 3.2
			topY = 2.8
			breathGap = nil
		end
		if me.pec then
			tSpeed = 3
			depth = s - SURFACE_Y - 0.6
			rollTo = me.pec.side * 1.45
			breathGap = nil
		end
		if me.spy then
			tSpeed = 0
			breathGap = nil
		end
		-- breathing: up to roll at the surface now and then (in a line, together with the leader)
		if breathGap then
			if not isLeader and (mode == "travel" or mode == "rest") and L.breathT and L.breathT < 0.3 and (me.breathAt - now) > 1.2 then
				me.breathAt = now + rng:NextNumber(0.1, 1)
			end
			if not me.breathT and now >= me.breathAt then
				me.breathT = 0
				me.breathAt = now + between(breathGap)
			end
		end
		if me.breathT then
			depth = s - SURFACE_Y
			me.breathT += dt
			if me.breathT >= BREATH_TIME then
				me.breathT = nil
				if mode == "rest" then
					me.logT = rng:NextNumber(5, 10)
				end
			end
		end
		return tSpeed, depth, rollTo, topY
	end

	local function update(dt)
		refreshIgnore()
		me.pos, me.heading, me.speed = position, heading, speed
		if not inWater then
			-- (out of the water: it lies there; now and then a slow sweep of the tail)
			me.idleT += dt * 0.25
			for _, bn in ipairs(boneList) do
				bn.Transform = CFrame.identity:Lerp(sample(clips.Swim, me.idleT, bn.Name), 0.25)
			end
			return
		end
		local s, b = waterAt(position.X, position.Z, position.Y)
		if not s then
			s, b = surfaceY, bottomY
			pod.goal = home
		end
		local wasPos, wasHeading, wasPitch = position, heading, pitch
		me.score = bodyScore(position, heading, pitch)
		me.trail = me.trail or {}
		if me.score <= 0.05 and not me.retrace and not me.leap then
			local last = me.trail[#me.trail]
			if not last or (last.p - position).Magnitude > 0.5 then
				table.insert(me.trail, { p = position, h = heading, pc = pitch })
				if #me.trail > 80 then
					table.remove(me.trail, 1)
				end
			end
		end
		if leader() == me then
			podThink(s, dt)
		end
		if not pod.mode then
			return
		end
		local tSpeed, depth, rollTo, topY = act(dt, s, b)

		-- ---- moving
		local charging = me.strike and (me.strike.phase == "charge")
		if not charging then
			me.aimY = nil
		end
		if me.leap then
			-- (in the air: falling; it banks / twists for a breach; back in, the water slows it)
			local lp = me.leap
			lp.vy -= GRAVITY * dt
			local nextP = position + lp.v * dt + Vector3.new(0, lp.vy * dt, 0)
			local ns = waterAt(nextP.X, nextP.Z, nextP.Y)
			if not ns then
				lp.v = -lp.v * 0.2
				nextP = position + Vector3.new(0, lp.vy * dt, 0)
			end
			position = nextP
			heading = flatOf(lp.v)
			speed = lp.v.Magnitude
			vy = lp.vy
			roll = ease(roll, lp.rollTo, 3, ROLL_RATE_FAST, dt)
			pitch = ease(pitch, math.clamp(math.atan2(lp.vy, math.max(lp.v.Magnitude, 1)), -1.2, 1.2), 6, ROLL_RATE_FAST, dt)
			if lp.vy < 0 and position.Y < s - SURFACE_Y - 1 then
				me.leap = nil
				vy = lp.vy * 0.25
				speed = lp.v.Magnitude * 0.7
			end
		elseif me.retrace then
			local rt = me.retrace
			local goalPose = me.trail[#me.trail]
			if not goalPose or rt.left <= 0 then
				-- (backed off: now round for open water)
				me.retrace = nil
				me.trail = {}
				me.blockT, me.stuckT = 0, 0
				local c = nearestNav(position, OPEN_CLEAR) or nearestNav(position, 2)
				if c then
					me.escape = { untilT = now + 5, goal = Vector3.new(c.p.X, position.Y, c.p.Z) }
				end
			else
				local step = 4 * dt
				local to = goalPose.p - position
				if to.Magnitude <= step then
					position = goalPose.p
					rt.left -= to.Magnitude
					table.remove(me.trail)
				else
					position += to.Unit * step
					rt.left -= step
				end
				heading = rotateFlat(heading, math.clamp(signedAngle(heading, goalPose.h), -0.6 * dt, 0.6 * dt))
				pitch = ease(pitch, goalPose.pc, 3, PITCH_RATE, dt)
				roll = ease(roll, 0, 2, ROLL_RATE, dt)
				speed = damp(speed, 1.5, 3, dt)
				vy = 0
				me.yawRate, turnRate = 0, 0
			end
		elseif me.spy then
			-- (a spyhop: up head-first until its eyes are out, a look round, back down)
			local sp = me.spy
			sp.t += dt
			local up = math.clamp(sp.t / 2, 0, 1)
			local down = math.clamp((sp.t - 2 - sp.hold) / 1.6, 0, 1)
			local k = up * (1 - down)
			k = k * k * (3 - 2 * k)
			local ang = SPY_ANGLE * k
			heading = rotateFlat(heading, math.clamp(signedAngle(heading, sp.face), -0.5 * dt, 0.5 * dt))
			local yGoal = (s - SHALLOW_Y) + ((s + SPY_EYES - 11 * math.sin(SPY_ANGLE) - 0.8 * math.cos(SPY_ANGLE)) - (s - SHALLOW_Y)) * k
			yGoal = math.max(yGoal, b + BOTTOM_CLEAR + HALF_LEN * math.sin(ang) - 2)
			position = Vector3.new(position.X, position.Y + math.clamp(yGoal - position.Y, -CLIMB * dt, CLIMB * dt), position.Z)
			speed = damp(speed, 0.4, 3, dt)
			position += heading * speed * dt * (1 - k)
			pitch = ease(pitch, ang, 4, PITCH_RATE * 1.4, dt)
			roll = ease(roll, 0, 3, ROLL_RATE, dt)
			vy = 0
			if sp.t >= 3.6 + sp.hold then
				me.spy = nil
			end
		else
			local accel = tSpeed > speed and ((tSpeed > 18 or charging) and 8 or 1.5) or ((me.strike and (me.strike.hit or charging)) and 6 or 1.6)
			speed = math.max(me.spy and 0 or 0.5, damp(speed, tSpeed, accel * 0.6, dt))
			local y = math.clamp(depth, math.min(b + BOTTOM_CLEAR, s - topY), s - topY)
			local fast = me.strike ~= nil or me.breachRun ~= nil
			local vyGoal = math.clamp((y - position.Y) * (charging and 3 or (fast and 2 or 1)), -CLIMB * (fast and 3 or 1.4), CLIMB * (fast and 3.5 or 1))
			vy = damp(vy, vyGoal, fast and 5 or 2, dt)
			local rise = Vector3.new(0, vy * dt, 0)
			local moved = stepTo(position + heading * speed * dt + rise, topY, dt)
			if not moved then
				local side = turnRate >= 0 and 1 or -1
				for _, a in ipairs({ 0.6 * side, -0.6 * side, 1.2 * side, -1.2 * side }) do
					moved = stepTo(position + rotateFlat(heading, a) * speed * dt * 0.6 + rise, topY, dt)
					if moved then
						heading = rotateFlat(heading, math.clamp(a, -0.9 * dt, 0.9 * dt))
						break
					end
				end
				if not moved then
					heading = rotateFlat(heading, 0.9 * dt * side)
					local ws, wb = waterAt(position.X, position.Z, position.Y)
					if ws and wb + BOTTOM_CLEAR > position.Y then
						moved = position + Vector3.new(0, math.min(6 * dt, wb + BOTTOM_CLEAR - position.Y), 0)
					end
				end
				vy = math.max(vy, 1)
			end
			if moved then
				position = moved
			end
			-- the body's angle: nose up / down with its climb (a lunge steeper; tail slaps head-down); kept so its head and
			-- tail stay off the bottom
			local pGoal = math.clamp(math.atan2(vy, math.max(speed, 8)), -0.4, (me.strike and me.strike.kind == "lunge") and 0.8 or 0.45)
			if charging and me.aimY then
				pGoal = math.clamp(math.atan2(me.aimY - position.Y, math.max(me.aimD or 10, 6)), -0.6, 0.8)
			end
			if me.breathT then
				pGoal += me.breathT < BREATH_TIME * 0.45 and 0.1 or -0.05
			end
			if me.lob then
				pGoal = -0.45
			end
			local lim = math.clamp((position.Y - (b + 2)) / HALF_LEN, 0, 1)
			pGoal = math.clamp(pGoal, -math.asin(lim), math.asin(lim))
			pitch = ease(pitch, pGoal, 2, charging and PITCH_RATE_FAST or PITCH_RATE, dt)
			local bankRoll = math.clamp(turnRate * BANK, -BANK_MAX, BANK_MAX)
			roll = ease(roll, rollTo ~= 0 and rollTo or bankRoll, 2, attacking(me) and ROLL_RATE_FAST or ROLL_RATE, dt)
		end

		-- bodies never inside each other: a podmate's spine closer than BODY_GAP - pushed apart (half each, kept in the water)
		if not me.leap then
			local lk = heading * math.cos(pitch) + Vector3.new(0, math.sin(pitch), 0)
			for _, o in ipairs(pod.members) do
				if o ~= me then
					local h2, t2 = spineOf(o)
					local p, q = segClosest(position + lk * HALF_LEN, position - lk * HALF_LEN, h2, t2)
					local dv = p - q
					local dist = dv.Magnitude
					local share = attacking(me) and 0 or (attacking(o) and 1 or 0.5)
					if dist < BODY_GAP and share > 0 then
						local dir = dist > 0.05 and dv / dist or heading:Cross(Vector3.yAxis)
						local np = position + dir * (BODY_GAP - dist) * share * math.min(1, dt * 12)
						local ws, wb = waterAt(np.X, np.Z, np.Y)
						if ws and np.Y >= wb + BOTTOM_CLEAR - 0.5 and np.Y <= ws - 0.5 then
							position = np
						end
					end
				end
			end
		end

		if pod.mode ~= "hunt" and not me.leap then
			local lk = heading * math.cos(pitch) + Vector3.new(0, math.sin(pitch), 0)
			local h1, t1 = position + lk * HALF_LEN, position - lk * HALF_LEN
			for _, rp in ipairs(playerRoots(position, HALF_LEN + PLAYER_GAP + 4)) do
				local ab = t1 - h1
				local k = math.clamp((rp - h1):Dot(ab) / ab:Dot(ab), 0, 1)
				local dv = (h1 + ab * k) - rp
				local dist = dv.Magnitude
				if dist < PLAYER_GAP then
					local dir = dist > 0.05 and dv / dist or Vector3.new(0, -1, 0)
					local np = position + dir * (PLAYER_GAP - dist) * math.min(1, dt * 10)
					local ws, wb = waterAt(np.X, np.Z, np.Y)
					if ws and np.Y >= wb + BOTTOM_CLEAR - 0.5 and np.Y <= ws - 0.5 then
						position = np
					end
				end
			end
		end

		-- a turn, a tip or a push that would put part of it into the terrain doesn't happen (it was fine as it was:
		-- it stays as it was - unless it was already stuck in, then any way out goes)
		if not me.leap and not me.spy and not me.retrace and bodyScore(position, heading, pitch) > me.score + ((me.blockT or 0) > 2 and 0.15 or 0.02) then
			if bodyScore(position, wasHeading, wasPitch) <= me.score + 0.02 then
				heading, pitch = wasHeading, wasPitch
				me.yawRate, turnRate = 0, 0
			else
				position, heading, pitch = wasPos, wasHeading, wasPitch
				me.yawRate, turnRate = 0, 0
			end
		end
		-- (touching the terrain: it works its way off - backing away, levelling its nose, edging aside, up or down -
		-- whichever frees it most)
		if not me.leap and not me.spy and not me.retrace then
			local now0 = bodyScore(position, heading, pitch)
			if now0 > 0.05 then
				local right = heading:Cross(Vector3.yAxis)
				local best, bestScore = nil, now0 - 0.01
				for _, c in ipairs({
					{ position - heading * 0.5, heading, pitch },
					{ position, heading, pitch * 0.8 },
					{ position + right * 0.4, heading, pitch },
					{ position - right * 0.4, heading, pitch },
					{ position + Vector3.new(0, -0.4, 0), heading, pitch },
					{ position + Vector3.new(0, position.Y < s - SURFACE_Y - 0.4 and 0.4 or -0.4, 0), heading, pitch },
					{ position, rotateFlat(heading, 0.05), pitch },
					{ position, rotateFlat(heading, -0.05), pitch },
				}) do
					local sc = bodyScore(c[1], c[2], c[3])
					if sc < bestScore then
						best, bestScore = c, sc
					end
				end
				if best then
					position, heading, pitch = best[1], best[2], best[3]
				end
			end
			-- (wedged - it wants to swim but hasn't moved for a while: it backs out, turning toward where it wants to go a
			-- little at a time, by any move that doesn't put it further into the terrain)
			if (position - wasPos).Magnitude < 0.05 and speed > 2 then
				me.stuckT = (me.stuckT or 0) + dt
			else
				me.stuckT = 0
			end
			me.blockT = math.max(0, (me.blockT or 0) + (me.stuckT > 0.3 and dt or -dt * 0.4))
			if me.blockT > 1 and not me.escape and not me.retrace and #me.trail > 2 then
				me.retrace = { left = 15 }
			end
			if me.stuckT > 0.5 then
				me.pathAt = 0
				local want = me.want or -heading
				local side = signedAngle(heading, want) >= 0 and 1 or -1
				local limit = bodyScore(position, heading, pitch) + 0.02
				for _, c in ipairs({
					{ position - heading * 3 * dt, rotateFlat(heading, side * 0.6 * dt), pitch * 0.9 },
					{ position - heading * 3 * dt, heading, pitch * 0.9 },
					{ position, rotateFlat(heading, side * 0.6 * dt), pitch * 0.9 },
					{ position - heading * 3 * dt, rotateFlat(heading, -side * 0.6 * dt), pitch * 0.9 },
					{ position + Vector3.new(0, -2 * dt, 0), heading, pitch * 0.9 },
					{ position + Vector3.new(0, (position.Y < s - SURFACE_Y - 0.5 and 2 or -2) * dt, 0), rotateFlat(heading, side * 0.6 * dt), pitch * 0.9 },
				}) do
					local ws = waterAt(c[1].X, c[1].Z, c[1].Y)
					if ws and c[1].Y <= math.max(ws - LOG_Y, position.Y) and bodyScore(c[1], c[2], c[3]) <= limit then
						position, heading, pitch = c[1], c[2], c[3]
						break
					end
				end
			end
		end

		-- the body: along its heading, nose up / down, rolled; a bite's head shake
		local shakeYaw = 0
		if me.shakeT then
			me.shakeT += dt
			if me.shakeT >= 0.7 then
				me.shakeT = nil
			else
				shakeYaw = math.sin(me.shakeT * 22) * 0.2 * math.sin(math.pi * me.shakeT / 0.7)
			end
		end
		position += Space.step(model, position, heading, dt) -- (not inside another one - 2026-11-29: they swam through each other)
		local look = (heading * math.cos(pitch) + Vector3.new(0, math.sin(pitch), 0)).Unit
		body.CFrame = CFrame.lookAt(position, position + look) * CFrame.Angles(0, shakeYaw, roll) * CFrame.new(0, SPINE_UP, 0)
		me.pos, me.heading, me.speed, me.look = position, heading, speed, look

		-- ---- the bones: the swim (its pace with the speed; nearly still, the idle), a bite / a catch / chewing on top,
		-- the back bent into a turn, the tail's slaps and strikes, the pectoral fin slapping
		local gliding = me.leap ~= nil or me.spy ~= nil
		local rate = math.min(SWIM_RATE_MAX, SWIM_RATE_BASE + speed * SWIM_RATE_PER_SPEED) * (gliding and 0.25 or 1)
		local stroke = math.clamp(STROKE_MIN + (1 - STROKE_MIN) * speed / STROKE_FULL_SPEED, STROKE_MIN, 1)
		if not me.leap and position.Y > s - 5 then
			stroke *= STROKE_SURFACE
		end
		me.stroke = damp(me.stroke or stroke, stroke, 3, dt)
		me.swimT += dt * rate
		me.idleT += dt
		local idleW = math.clamp((3 - speed) / 3, 0, 1) * (me.leap and 0 or 1)
		if me.attackT then
			me.attackT += dt
			if me.attackT >= clips.Attack.length then
				me.attackT = nil
			end
		end
		if me.eatT then
			me.eatT += dt
			if me.eatT >= clips.Eat.length * 2 then
				me.eatT = nil
			end
		end
		me.attackW = damp(me.attackW, me.attackT and 1 or 0, me.attackT and 12 or 5, dt)
		me.eatW = damp(me.eatW, me.eatT and 1 or 0, 6, dt)
		for _, bn in ipairs(boneList) do
			local cfB = CFrame.identity:Lerp(sample(clips.Swim, me.swimT, bn.Name), me.stroke)
			if idleW > 0.01 then
				cfB = cfB:Lerp(sample(clips.Idle, me.idleT, bn.Name), idleW)
			end
			if me.eatW > 0.01 then
				cfB = cfB:Lerp(sample(clips.Eat, (me.eatT or 0) % clips.Eat.length, bn.Name), me.eatW)
			end
			if me.attackW > 0.01 then
				cfB = cfB:Lerp(sample(clips.Attack, me.attackT or clips.Attack.length, bn.Name), me.attackW)
			end
			if bn == rootBone then
				-- (the clips move the whole body: kept where the body is)
				cfB = cfB.Rotation
			end
			bn.Transform = cfB
		end
		-- the tail: lifted / slapped (tail slaps at the surface), swung (a tail strike), bent into a turn
		local lift = 0
		if me.lob then
			local lb = me.lob
			lb.t += dt
			local k = (lb.t % 1.2) / 1.2
			lift = k < 0.6 and 0.55 * (k / 0.6) or 0.55 - 0.9 * math.min(1, (k - 0.6) / 0.12)
			if lb.t >= lb.n * 1.2 then
				me.lob = nil
			end
		end
		if me.tailT then
			me.tailT += dt
			local k = me.tailT
			lift = k < 0.15 and (-0.35 * k / 0.15) or (k < 0.4 and (-0.35 + 1.3 * (k - 0.15) / 0.25) or 0.95 * math.max(0, 1 - (k - 0.4) / 0.4))
			if me.tailT >= 0.8 then
				me.tailT = nil
			end
		end
		for _, sb in ipairs(back) do
			local cfB = sb.bone.Transform
			if lift ~= 0 then
				cfB = CFrame.fromAxisAngle(sb.lift, -lift * sb.share * 0.25) * cfB
			end
			sb.bone.Transform = CFrame.fromAxisAngle(sb.side, turnRate * BEND * sb.share * 0.4) * cfB
		end
		if me.pec then
			local pc = me.pec
			pc.t += dt
			local up = pc.side > 0 and pecs.R or pecs.L
			local a = math.sin(pc.t * 7) * 0.7 * math.clamp(pc.t / 0.5, 0, 1)
			for _, f in ipairs(up) do
				f.bone.Transform = CFrame.fromAxisAngle(f.axis, a * pc.side) * f.bone.Transform
			end
			if pc.t >= pc.n * (2 * math.pi / 7) then
				me.pec = nil
			end
		end

		local doing = pod.mode .. (pod.target and (":" .. pod.target.kind) or "") .. (me.strike and ("/" .. me.strike.kind .. "." .. me.strike.phase) or "") .. (me.cur and ("/" .. me.cur.phase) or "") .. (me.leap and ("/" .. me.leap.kind) or "") .. (me.spy and "/spyhop" or "") .. (me.lob and "/lobtail" or "") .. (me.pec and "/pecslap" or "") .. (me.belly and "/belly-up" or "")
		if me.doing ~= doing then
			me.doing = doing
			model:SetAttribute("Doing", doing)
		end
	end

	local function stop()
		local i = table.find(pod.members, me)
		if i then
			table.remove(pod.members, i)
		end
		if pod.strikeBy == me then
			pod.strikeBy = nil
		end
		for _, bn in ipairs(boneList) do
			if bn.Parent then
				bn.Transform = CFrame.identity
			end
		end
	end
	return update, body, stop
end

-- ============================================================================================
-- every orca from one loop
-- ============================================================================================
local running = {}
local function tryStart(m)
	if running[m] or not m:IsA("Model") then
		return
	end
	-- (its own start: put back while still starting, the newer start owns it - two ran for one animal, 2026-11-29)
	local token = { starting = true }
	running[m] = token
	task.spawn(function()
		local ok, update, root, stop = pcall(startOrca, m)
		if not ok then
			warn("OrcaBrain: " .. m:GetFullName() .. ": " .. tostring(update))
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
local function stopOrca(m)
	local c = running[m]
	running[m] = nil
	if c and c.stop then
		c.stop()
	end
end
for _, m in ipairs(CollectionService:GetTagged("Orca")) do
	tryStart(m)
end
CollectionService:GetInstanceAddedSignal("Orca"):Connect(tryStart)
CollectionService:GetInstanceRemovedSignal("Orca"):Connect(stopOrca)
-- (UPDATE 140: this screen takes the orcas over - each starts again from where it is now, AnimalSync)
AnimalSync.onGain("Orca", function()
	for m in pairs(running) do
		stopOrca(m)
		AnimalSync.cleanLocal(m)
	end
	for _, m in ipairs(CollectionService:GetTagged("Orca")) do
		tryStart(m)
	end
end)

-- (an orca whose body streamed out stops; when it streams back in - or comes in late - it starts again)
local rescanAt = 2
local frame = 0
RunService.PreRender:Connect(function(dt)
	frame += 1
	now += math.min(dt, 0.35)
	rescanAt -= dt
	if rescanAt <= 0 then
		rescanAt = 2
		for _, m in ipairs(CollectionService:GetTagged("Orca")) do
			if not running[m] and m:FindFirstChildWhichIsA("MeshPart") then
				tryStart(m)
			end
		end
	end
	local camera = workspace.CurrentCamera
	local camPos = camera and camera.CFrame.Position or Vector3.zero
	-- (UPDATE 140: only on the screen that runs this species - AnimalSync; the LOD by the nearest player too, not just
	-- this camera: it runs them for everyone)
	local syncOwned = AnimalSync.owns("Orca")
	for m, c in pairs(running) do
		if c.update then
			if not m.Parent or not c.root.Parent then
				stopOrca(m)
			elseif syncOwned then
				local d = AnimalSync.near(c.root.Position, camPos)
				local every = d < LOD_NEAR and 1 or (d < LOD_MID and 2 or (d < LOD_FAR and 4 or 0))
				c.acc += dt
				if every == 0 then
					c.acc = 0
				elseif (frame + c.stagger) % every == 0 then
					local ok, err = pcall(c.update, math.min(c.acc, 0.35))
					c.acc = 0
					if not ok then
						warn("OrcaBrain: " .. m:GetFullName() .. ": " .. tostring(err))
						stopOrca(m)
					end
				end
			end
		end
	end
end)